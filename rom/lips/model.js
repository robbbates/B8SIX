// Lips in JavaScript, made the way the ROM is: the same four nibbles for a value, the same pairs, one row for each thing that waits, and the same
// collector. test/test_lips.js holds the ROM against it. Where rom/lips/*.asm is hard to follow, look here first.
//
//    node rom/lips/model.js file.lips ...            runs the files, and then takes what you type
//    node rom/lips/model.js --count file.lips        runs it and says what it took
'use strict';
const PAIRS = 2797, ROWS = 494, FULL = 2720;          // room for so many pairs, and for so many rows of what waits. With more than FULL pairs in use the collector gives up

// A value has 16 bits. The top bit says "a number", and then the other 15 are the number. If not, the top nibble is the kind, and the rest an address, or
// for a built-in its character
const KIND = { EMPTY: 0, PAIR: 1, NAME: 2, FUNCTION: 4, TEXT: 5, NOTHING: 6 };
const isNumber = v => (v & 0x8000) !== 0, number = n => 0x8000 | (n & 0x7fff), valueOf = v => ((v & 0x7fff) ^ 0x4000) - 0x4000;
const kind = v => isNumber(v) ? 'number' : v >> 12, at = v => v & 0xfff, make = (k, a) => k << 12 | a;
const EMPTY = 0, TRUE = number(1), NOTHING = make(KIND.NOTHING, 0);
const BUILTINS = "':^_@#=<?\\!&+-*/%.,$~`", isBuiltin = v => v > 0 && v < 128, builtin = c => c.charCodeAt(0);
const BEFORE = "'^_@#`";                               // these take one thing, and can stand right before it: ^l is (^ l)
const ONE = '^_@#`,', TWO = ':=<-+*/%';                // these work out one argument, or two. The others have their own ways

class Stop extends Error { constructor(letter, thing = NOTHING) { super(letter); this.letter = letter; this.thing = thing; } }
const WAITS = { waits: 'for a key' };                  // thrown by $ and ~ if nothing was typed yet. Nothing is lost by it: everything is in the registers and the rows, so go() just goes on

class Lips {
  constructor(print, input) {
    this.write = print; this.input = input || (() => null); this.line = false;           // line: something stands in this line already
    this.car = new Uint16Array(4096); this.cdr = new Uint16Array(4096);
    this.names = Array(16).fill(EMPTY); this.program = EMPTY;
    this.stack = []; this.seed = 1; this.now = null;                                      // now: the row that the program is busy with
    this.free = []; for (let i = 1; i <= PAIRS; i++) this.free.push(i);
    this.count = { evals: 0, looks: 0, pairs: 0, collections: 0, marked: 0, rows: 0, live: 0, calls: 0, chars: 0 };
    this.r = { x: EMPTY, env: EMPTY, value: EMPTY }; this.most = Infinity;
  }
  print(s) { this.count.chars += s.length; if (s) { this.write(s); this.line = !s.endsWith('\n'); } }
  newLine() { if (this.line) this.print('\n'); }

  // ---- pairs and the collector
  pair(a, d, k = KIND.PAIR) {
    if (!this.free.length) this.collect([a, d]);
    const p = this.free.pop(); this.car[p] = a; this.cdr[p] = d; this.count.pairs++;
    return make(k, p);
  }
  collect(more) {
    const marked = new Uint8Array(4096); let live = 0;
    const todo = [...this.names, this.program, this.r.x, this.r.env, this.r.value, ...more];
    for (const row of [...this.stack, this.now || []]) todo.push(...row.slice(1).filter(v => typeof v === 'number'));
    while (todo.length) { const v = todo.pop(), p = at(v); if (isNumber(v) || v >> 12 === 0 || v === NOTHING || marked[p]) continue; marked[p] = 1; live++; todo.push(this.car[p], this.cdr[p]); }
    this.free = []; for (let i = 1; i <= PAIRS; i++) if (!marked[i]) this.free.push(i);
    this.count.collections++; this.count.marked += live; this.count.live = Math.max(this.count.live, live);
    if (live >= FULL) throw new Stop('M');
  }

  // ---- letters. Two of them make a number, a nibble for each half of a letter. So a text, and the spelling of a name, is a list of numbers
  spell(s) { let l = EMPTY; for (let i = s.length - 1 & ~1; i >= 0 && s.length; i -= 2) l = this.pair(number(s.charCodeAt(i) | (s.charCodeAt(i + 1) || 0) << 8), l); return l; }
  spelled(l) { let s = ''; for (; l; l = this.cdr[at(l)]) { const n = this.car[at(l)] & 0x7fff; s += String.fromCharCode(n & 127) + (n >> 8 ? String.fromCharCode(n >> 8) : ''); } return s; }
  name(s) {                                                        // there are sixteen lists of names. The first letter says which
    const k = s.charCodeAt(0) & 15;
    for (let l = this.names[k]; l; l = this.cdr[at(l)]) if (this.spelled(this.car[at(this.car[at(l)])]) === s) return this.car[at(l)];
    const n = this.pair(this.spell(s), NOTHING, KIND.NAME); this.names[k] = this.pair(n, this.names[k]); return n;
  }

  // ---- reading. A name is letters and digits, and every other character stands for itself. So (^l) is the same as (^ l)
  // All of a text is read at once, as if there were brackets around it. A row for each ( and for each thing that is complete
  read(text) {
    let i = 0, open = 0; const wait = (...row) => this.wait(...row);
    wait('top');
    const complete = v => {
      while (this.stack[this.stack.length - 1][0] === 'before') { this.now = this.stack.pop(); v = this.pair(v, EMPTY); v = this.pair(this.now[1], v); }
      wait('item', v);
    };
    const close = from => {
      let l = EMPTY;
      for (;;) { const row = this.now = this.stack.pop(); if (row[0] === 'item') l = this.pair(row[1], l); else if (row[0] === from) return l; else throw new Stop('B'); }
    };
    while (i < text.length) {
      const c = text[i], m = /^(-?[0-9]+|[A-Za-z][A-Za-z0-9]*)/.exec(text.slice(i, i + 300));
      if (c <= ' ') { i++; continue; }
      if (c === ';') { while (i < text.length && !/[\r\n]/.test(text[i])) i++; continue; }
      if (m) { i += m[0].length; complete(/[0-9]/.test(m[0].slice(-1)) && !/[A-Za-z]/.test(m[0]) ? number([...m[0].replace('-', '')].reduce((n, d) => n * 10 + +d & 0xffff, 0) * (c === '-' ? -1 : 1)) : this.name(m[0])); continue; }
      i++;
      if (c === '"') { const s = /^[^"\x00-\x0f]*/.exec(text.slice(i))[0], l = this.spell(s); i += s.length; if (text[i] === '"') i++; complete(l ? make(KIND.TEXT, at(l)) : EMPTY); }
      else if (c === '(') { open++; wait('open'); }
      else if (c === ')') { open--; complete(close('open')); }
      else if (!BUILTINS.includes(c)) throw new Stop('C', builtin(c));
      else if (BEFORE.includes(c) && /[^\s)]/.test(text[i] || ' ')) wait('before', builtin(c));
      else complete(builtin(c));
    }
    return close('top');
  }
  static isOpen(text) {                                            // is there a ( without its )? Then the line goes on
    let n = 0; for (const m of text.match(/"[^"\x00-\x0f]*"?|;[^\r\n]*|[()]/g) || []) n += m === '(' ? 1 : m === ')' ? -1 : 0; return n > 0;
  }

  // ---- writing
  show(v) {
    const k = kind(v), p = at(v);
    if (k === 'number') return String(valueOf(v));
    if (v === EMPTY) return '()';
    if (isBuiltin(v)) return String.fromCharCode(v);
    if (k === KIND.NOTHING) return '';
    if (k === KIND.NAME) return this.spelled(this.car[p]);
    if (k === KIND.TEXT) return '"' + this.spelled(v) + '"';
    const rest = r => { let s = ''; for (; kind(r) === KIND.PAIR; r = this.cdr[at(r)]) s += ' ' + this.show(this.car[at(r)]); return s + (r ? ' : ' + this.show(r) : '') + ')'; };      // (a pair whose second half is no list)
    if (k === KIND.FUNCTION) return '(\\' + rest(this.car[p]);
    const a = this.car[p], d = this.cdr[p];
    if (isBuiltin(a) && BEFORE.includes(String.fromCharCode(a)) && kind(d) === KIND.PAIR && !this.cdr[at(d)]) return String.fromCharCode(a) + this.show(this.car[at(d)]);
    return '(' + this.show(a) + rest(d);
  }

  // ---- working it out. What has to wait goes into a row: [what to do then, and up to five addresses or values]
  wait(...row) { if (this.stack.length >= ROWS) throw new Stop('D'); this.stack.push(row); this.count.rows = Math.max(this.count.rows, this.stack.length); }
  next(l) {                                                        // the first thing of a list, and the rest. () gives () and (): so what is missing is () everywhere
    if (l < 128) return [EMPTY, EMPTY];                            // (a built-in at the end of a list is as good as a ())
    if (kind(l) !== KIND.PAIR) throw new Stop('L', l);
    return [this.car[at(l)], this.cdr[at(l)]];
  }
  place(name, env) {                                               // the pair whose second half is this name's value: one of the function's own, or the name itself
    for (let e = env; e; e = this.cdr[at(e)]) { this.count.looks++; const b = at(this.car[at(e)]); if (this.car[b] === name) return b; }
    return at(name);
  }
  look(name) {
    const p = this.place(name, this.r.env), v = this.cdr[p]; if (v === NOTHING && p === at(name)) throw new Stop('U', name); return v;
  }
  go() {                                                           // works out r.x, and gives back its value when the rows are as they were
    const r = this.r, ground = this.stack.length; let evaluate = true;
    const value = v => { r.value = v; evaluate = false; }, work = (x, env = r.env) => { r.x = x; r.env = env; evaluate = true; };
    const sequence = (l, env) => { const [x, rest] = this.next(l); if (rest) this.wait('body', rest, env); work(x, env); };
    const test = (l, env) => { const [x, rest] = this.next(l); if (rest) this.wait('if', rest, env); work(x, env); };
    this.resume = this.resume || null;
    for (;;) {
      if (evaluate) {
        if (++this.count.evals > this.most) throw new Stop('enough');
        const k = kind(r.x);
        if (k === KIND.NAME) { value(this.look(r.x)); continue; }
        if (k !== KIND.PAIR) { value(r.x); continue; }
        const [head, rest] = this.next(r.x);
        if (isBuiltin(head)) this.builtin(head, rest, { value, work, sequence, test });
        else { this.wait('function', rest, r.env); work(head); }
        continue;
      }
      if (this.stack.length === ground) return r.value;
      const row = this.now = this.stack.pop();
      switch (row[0]) {
        case 'if': {                                               // (? test this  test this ... otherwise)
          const [it, next] = this.next(row[1]); if (r.value !== EMPTY) work(it, row[2]); else if (next === EMPTY) value(EMPTY); else test(next, row[2]); break;
        }
        case 'set': this.cdr[this.place(row[2], row[3])] = r.value; if (row[3] === EMPTY && this.stack.length === ground) value(row[2]); break;      // (typed at the >, it shows the name)
        case 'print':
          this.print(kind(r.value) === KIND.TEXT ? this.spelled(r.value) : this.show(r.value));
          if (row[1]) { const [x, rest] = this.next(row[1]); this.wait('print', rest, row[2]); work(x, row[2]); } else value(NOTHING); break;
        case 'one': if (row[1] === builtin('`')) work(r.value, EMPTY); else value(this.apply(String.fromCharCode(row[1]), EMPTY, r.value, row[2])); break;      // ` works out what came out
        case 'left': { const [x] = this.next(row[2]); this.wait('right', row[1], r.value); work(x, row[3]); break; }
        case 'right': value(this.apply(String.fromCharCode(row[1]), row[2], r.value)); break;
        case 'function': {
          const f = r.value, [, rest, env] = row;
          if (isBuiltin(f)) { r.env = env; this.builtin(f, rest, { value, work, sequence, test }); break; }      // (a name for a built-in)
          if (kind(f) !== KIND.FUNCTION) throw new Stop('F', f);
          if (isNumber(rest) || rest >> 12 > 1) throw new Stop('F', f);
          this.count.calls++; const [params, body] = this.next(this.car[at(f)]); this.bind([rest, env, params, this.cdr[at(f)], body], work, sequence); break;
        }
        case 'argument': { this.cdr[at(this.car[at(row[4])])] = r.value; this.bind(row.slice(1), work, sequence); break; }
        case 'body': sequence(row[1], row[2]); break;
      }
    }
  }
  // The next name of a function gets a pair (name : ()), and that goes in front of what the function will know. If there is an argument for it, that is worked out, and its value
  // takes the place of the (). If no names are left, the function's body is next. Nothing is left waiting for the last part of it: so a function may call itself for ever
  bind([rest, env, params, inner, body], work, sequence) {
    while (params !== EMPTY) {
      let name; [name, params] = this.next(params);
      this.now = ['argument', rest, env, params, inner, body];
      inner = this.pair(this.pair(name, EMPTY), inner);
      if (rest >= 128) { let x; [x, rest] = this.next(rest); if (isNumber(rest) || rest >> 12 > 1) throw new Stop('L', rest); this.wait('argument', rest, env, params, inner, body); work(x, env); return; }
    }
    if (rest >= 128) throw new Stop('A');
    sequence(body, inner);
  }
  builtin(head, rest, { value, work, sequence, test }) {
    const r = this.r, b = String.fromCharCode(head);
    if (b === "'") value(this.next(rest)[0]);
    else if (b === '?') test(rest, r.env);
    else if (b === '&') sequence(rest, r.env);
    else if (b === '\\') {
      if (rest === EMPTY) throw new Stop('L', head);
      const [params, body] = this.next(rest); if (isNumber(params) || params >> 12 > 1 || isNumber(body) || body >> 12 > 1) throw new Stop('L', params);
      value(this.pair(rest, r.env, KIND.FUNCTION));
    } else if (b === '!') {
      const [name, more] = this.next(rest); if (kind(name) !== KIND.NAME) throw new Stop('!', name);
      const [x] = this.next(more); this.wait('set', this.next(more)[1], name, r.env); work(x);
    } else if (b === '.') {
      if (rest === EMPTY) { this.print('\n'); value(NOTHING); } else { const [x, more] = this.next(rest); this.wait('print', more, r.env); work(x); }
    } else if (b === '$') { const k = this.input(false); if (k === null) throw WAITS; value(number(k.charCodeAt(0))); }
    else if (b === '~') {
      const l = this.input(true); if (l === null) throw WAITS;
      value(this.next(this.read(l))[0]);
    } else if (b === '%' && rest === EMPTY) {                      // (%): nobody knows which. The ROM counts while it waits for a key. The low bits of such a number are not good, so its nibbles are turned round
      const s = this.seed = Math.imul(this.seed, 25173) + 13849 & 0xffff; value(number(s >> 12 | (s >> 8 & 15) << 4 | (s >> 4 & 15) << 8 | (s & 3) << 12));
    } else if (ONE.includes(b)) { const [x] = this.next(rest); this.wait('one', head, false); work(x); }
    else if (TWO.includes(b)) {
      const [x, more] = this.next(rest);
      if (b === '-' && more === EMPTY) this.wait('one', head, true); else this.wait('left', head, more, r.env);
      work(x);
    } else throw new Stop('C', head);
  }
  apply(b, x, y, single) {                                         // y is the only argument, or the second one
    const n = v => { if (!isNumber(v)) throw new Stop('N', v); return valueOf(v); }, yes = t => t ? TRUE : EMPTY;
    if (single) return number(-n(y));
    if ('-<+*/%'.includes(b)) { n(y); n(x); }                      // (the ROM looks at the second one first)
    switch (b) {
      case ':': return this.pair(x, y);
      case '^': case '_': if (kind(y) !== KIND.PAIR) throw new Stop('L', y); return this.next(y)[b === '_' ? 1 : 0];
      case '@': return yes(kind(y) !== KIND.PAIR);
      case '#': return yes(isNumber(y));
      case '=': return yes(x === y);
      case '-': return number(n(x) - n(y));
      case '<': return yes(n(x) < n(y));
      case '+': return number(n(x) + n(y));
      case '*': return number(Math.imul(n(x), n(y)));
      case '/': if (!n(y)) throw new Stop('Z'); return number(Math.trunc(n(x) / n(y)));
      case '%': if (!n(y)) throw new Stop('Z'); return number(n(x) % n(y));
      case ',': this.print(String.fromCharCode(n(y) & 255)); return y;
    }
  }
  // Each thing of a list is worked out. each: what is done with its value. Gives 'done', 'stopped' by an error, or 'waits' for a key. Then input() has to have one,
  // and more() goes on
  run(text, each, most = Infinity) {
    this.each = each || (() => {}); this.most = this.count.evals + most; this.stack.length = 0; this.inside = false;
    try { this.program = EMPTY; this.todo = this.read(text); } catch (e) { return this.stopped(e); }
    return this.more();
  }
  more() {
    try {
      for (;; this.inside = false) {
        if (!this.inside) {
          if (this.todo === EMPTY) { this.stack.length = 0; return 'done'; }
          this.stack.length = 0; let x; [x, this.todo] = this.next(this.todo); this.wait('each', this.todo); this.r.x = x; this.r.env = EMPTY; this.inside = true;
        }
        this.each(this.go());
      }
    } catch (e) { return this.stopped(e); }
  }
  stopped(e) {
    if (e === WAITS) return 'waits';
    if (!(e instanceof Stop)) throw e;
    this.stack.length = 0; this.now = null; this.r.x = this.r.value = this.r.env = EMPTY;
    this.newLine(); this.print('?' + e.letter + (e.thing === NOTHING ? '' : ' ' + this.show(e.thing)) + '\n'); return 'stopped';
  }
  // what the ROM prints for a line that is typed at the >
  typed(text, most) { return this.run(text, v => { if (v !== NOTHING) { this.newLine(); this.print(this.show(v) + '\n'); } }, most); }
  // about how long B8SIX takes, in seconds. The ROM was measured with the nine programs and ten others, and these are the numbers that fit best: within 15% for
  // all that takes longer than a second
  seconds() { const c = this.count; return (c.evals * 234 + c.looks * 14 + c.pairs * 18 + c.marked * 163 + c.collections * 15000 + c.chars * 550) / 1843200; }
}
if (typeof module !== 'undefined') module.exports = { Lips, PAIRS, ROWS, BUILTINS };

if (typeof require !== 'undefined' && require.main === module) {
  const fs = require('fs'), files = process.argv.slice(2).filter(a => a !== '--count'), l = new Lips(s => process.stdout.write(s));
  for (const f of files) l.run(fs.readFileSync(f, 'utf8'));
  if (process.argv.includes('--count')) console.log('\n', l.count, l.seconds().toFixed(1) + ' s');
  else {
    let part = ''; const rl = require('readline').createInterface({ input: process.stdin, output: process.stdout, prompt: '>' }); rl.prompt();
    rl.on('line', t => { part += t + '\n'; if (!Lips.isOpen(part)) { l.typed(part); part = ''; } l.newLine(); rl.prompt(); });
  }
}
