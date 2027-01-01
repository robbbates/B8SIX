// A model of Lips, to write programs in before there is a ROM. It is made the way the ROM would be: the same four nibbles for a value, the same
// pairs in an array, one row of RAM for each thing that is waiting, and the same collector. So it can count what a program would need.
//
//    node rom/lips/model.js file.lips ...            runs the files, and then takes what you type
//    node rom/lips/model.js --count file.lips        runs it and says what it took
'use strict';
const PAIRS = 2900, ROWS = 512;                       // room for so many pairs, and for so many rows of waiting work

// A value has 16 bits. The top bit says "a number", and then the other 15 are the number. If not, the top nibble is the kind, and the rest an address
const KIND = { EMPTY: 0, PAIR: 1, NAME: 2, BUILTIN: 3, FUNCTION: 4, TEXT: 5, NOTHING: 6 };
const isNumber = v => (v & 0x8000) !== 0, number = n => 0x8000 | (n & 0x7fff), valueOf = v => ((v & 0x7fff) ^ 0x4000) - 0x4000;
const kind = v => isNumber(v) ? 'number' : v >> 12, at = v => v & 0xfff, make = (k, a) => k << 12 | a;
const EMPTY = 0, TRUE = number(1), NOTHING = make(KIND.NOTHING, 0);
const BUILTINS = "':^_@#=<?\\!&+-*/%.,$~`";
const BEFORE = "'^_@#`";                               // these take one thing, and can stand right before it: ^l is (^ l)

class Stop extends Error {}
const WAITS = { waits: 'for a key' };                 // thrown by $ and ~ if nothing was typed yet. Nothing is lost by it: everything is in the registers and the rows, so go() just goes on

class Lips {
  constructor(print, input) {
    this.print = print; this.input = input || (() => null);
    this.car = new Uint16Array(PAIRS + 1); this.cdr = new Uint16Array(PAIRS + 1);       // pair 0 is never used, so that address 0 is nobody's
    this.names = EMPTY; this.stack = []; this.safe = [];                                // safe: what the reader is busy with
    this.free = EMPTY; for (let i = PAIRS; i > 0; i--) { this.cdr[i] = this.free; this.free = i; }
    this.count = { evals: 0, looks: 0, pairs: 0, collections: 0, marked: 0, rows: 0, live: 0 };
    this.r = { x: EMPTY, env: EMPTY, value: EMPTY, name: EMPTY };
  }

  // ---- pairs and the collector
  pair(a, d, k = KIND.PAIR) {
    if (!this.free) { this.collect([a, d]); if (!this.free) throw new Stop('no pairs left'); }
    const p = this.free; this.free = this.cdr[p]; this.car[p] = a; this.cdr[p] = d; this.count.pairs++;
    return make(k, p);
  }
  collect(more) {
    const marked = new Uint8Array(PAIRS + 1); let live = 0;
    const todo = [this.names, this.r.x, this.r.env, this.r.value, this.r.name, ...this.safe, ...more]; for (const row of this.stack) todo.push(...row.slice(1));
    while (todo.length) { const v = todo.pop(), p = at(v); if (isNumber(v) || [KIND.EMPTY, KIND.BUILTIN, KIND.NOTHING].includes(v >> 12) || marked[p]) continue; marked[p] = 1; live++; todo.push(this.car[p], this.cdr[p]); }
    this.free = EMPTY; for (let i = PAIRS; i > 0; i--) if (!marked[i]) { this.cdr[i] = this.free; this.free = i; }
    this.count.collections++; this.count.marked += live; this.count.live = Math.max(this.count.live, live);
  }

  // ---- letters. Two of them make 14 bits, and that is a number. So a text, and the spelling of a name, is a list of numbers
  spell(s) { let l = EMPTY; for (let i = (s.length - 1) & ~1; i >= 0 && s.length; i -= 2) l = this.pair(number(s.charCodeAt(i) << 7 | (s.charCodeAt(i + 1) || 0)), l); return l; }
  spelled(l) { let s = ''; for (; kind(l) === KIND.PAIR; l = this.cdr[at(l)]) { const n = this.car[at(l)] & 0x7fff; s += String.fromCharCode(n >> 7) + (n & 127 ? String.fromCharCode(n & 127) : ''); } return s; }
  name(s) {
    for (let l = this.names; l; l = this.cdr[at(l)]) if (this.spelled(this.car[at(this.car[at(l)])]) === s) return this.car[at(l)];
    const spelling = this.spell(s), n = this.pair(spelling, NOTHING, KIND.NAME); this.names = this.pair(n, this.names); return n;
  }

  // ---- reading. A name is letters and digits, and every other character stands for itself. So (^l) is the same as (^ l)
  read(src) {                                                      // src: { text, i }. Gives undefined if nothing is left
    const t = src.text;
    for (;;) { while (/\s/.test(t[src.i] || '')) src.i++; if (t[src.i] !== ';') break; while (src.i < t.length && t[src.i] !== '\n') src.i++; }
    if (src.i >= t.length) return undefined;
    const c = t[src.i], m = /^(-?\d+|[A-Za-z][A-Za-z0-9]*)/.exec(t.slice(src.i, src.i + 40));
    if (m) { src.i += m[0].length; return /\d$/.test(m[0]) && !/[A-Za-z]/.test(m[0]) ? number(+m[0]) : this.name(m[0]); }
    src.i++;
    const b = BUILTINS.indexOf(c);
    if (BEFORE.includes(c) && /[^\s)]/.test(t[src.i] || ' ')) return this.safely(this.inside(src), v => this.pair(make(KIND.BUILTIN, b), this.pair(v, EMPTY)));
    if (c === '"') { const e = t.indexOf('"', src.i); if (e < 0) throw new Stop('a " without its partner'); const l = this.spell(t.slice(src.i, e)); src.i = e + 1; return l ? make(KIND.TEXT, at(l)) : EMPTY; }
    if (c === '(') {
      const items = this.safe.length;
      for (;;) { const v = this.read(src); if (v === undefined) throw new Stop('a ( without its partner'); if (v === CLOSE) break; this.safe.push(v); }
      let l = EMPTY; while (this.safe.length > items) { l = this.pair(this.safe[this.safe.length - 1], l); this.safe.pop(); }
      return l;
    }
    if (c === ')') return CLOSE;
    if (b < 0) throw new Stop('what is ' + c);
    return make(KIND.BUILTIN, b);
  }
  inside(src) { const v = this.read(src); if (v === undefined || v === CLOSE) throw new Stop('nothing to take'); return v; }
  safely(v, f) { this.safe.push(v); const w = f(v); this.safe.pop(); return w; }

  // ---- writing
  show(v) {
    const k = kind(v), p = at(v);
    if (k === 'number') return String(valueOf(v));
    if (k === KIND.EMPTY) return '()';
    if (k === KIND.NAME) return this.spelled(this.car[p]);
    if (k === KIND.BUILTIN) return BUILTINS[p];
    if (k === KIND.TEXT) return '"' + this.spelled(make(KIND.PAIR, p)) + '"';
    if (k === KIND.FUNCTION) return '(\\ ' + this.show(make(KIND.PAIR, at(this.car[p]))).slice(1);
    if (kind(this.car[p]) === KIND.BUILTIN && BEFORE.includes(BUILTINS[at(this.car[p])]) && kind(this.cdr[p]) === KIND.PAIR && !this.cdr[at(this.cdr[p])]) return BUILTINS[at(this.car[p])] + this.show(this.car[at(this.cdr[p])]);
    let s = '(' + this.show(this.car[p]), r = this.cdr[p];
    for (; kind(r) === KIND.PAIR; r = this.cdr[at(r)]) s += ' ' + this.show(this.car[at(r)]);
    return s + (r ? ' : ' + this.show(r) : '') + ')';              // a pair whose second half is no list
  }

  // ---- working it out. What has to wait goes into a row: [what to do then, and up to five addresses or values]
  wait(...row) { if (this.stack.length >= ROWS) throw new Stop('too deep'); this.stack.push(row); this.count.rows = Math.max(this.count.rows, this.stack.length); }
  first(v) { if (kind(v) !== KIND.PAIR) throw new Stop('^ of ' + this.show(v)); return this.car[at(v)]; }
  rest(v) { if (kind(v) !== KIND.PAIR) throw new Stop('_ of ' + this.show(v)); return this.cdr[at(v)]; }
  place(name, env) {                                               // the pair whose second half is this name's value: one of the function's own, or the name itself
    for (let e = env; e; e = this.cdr[at(e)]) { this.count.looks++; const b = at(this.car[at(e)]); if (this.car[b] === name) return b; }
    return at(name);
  }
  look(name) {
    const v = this.cdr[this.place(name, this.r.env)]; if (v === NOTHING) throw new Stop('nobody knows ' + this.show(name)); return v;
  }
  go() {
    const r = this.r; let evaluate = true;
    for (;;) {
      if (evaluate) {
        if (++this.count.evals > this.most) throw new Stop('enough');
        const k = kind(r.x);
        if (k === KIND.NAME) { r.value = this.look(r.x); evaluate = false; continue; }
        if (k !== KIND.PAIR) { r.value = r.x; evaluate = false; continue; }
        const head = this.first(r.x), rest = this.rest(r.x);
        if (kind(head) === KIND.BUILTIN) {
          const b = BUILTINS[at(head)];
          if (b === "'") { r.value = this.first(rest); evaluate = false; }
          else if (b === '\\') { r.value = this.pair(rest, r.env, KIND.FUNCTION); evaluate = false; }
          else if (b === '?') { if (this.rest(rest)) this.wait('if', this.rest(rest), r.env); r.x = this.first(rest); }
          else if (b === '!') { this.wait('set', this.first(rest), r.env); r.x = this.first(this.rest(rest)); }
          else if (b === '&') { if (rest === EMPTY) { r.value = EMPTY; evaluate = false; } else { if (this.rest(rest)) this.wait('body', this.rest(rest), r.env); r.x = this.first(rest); } }
          else if (b === '.' && rest !== EMPTY) { this.wait('print', this.rest(rest), r.env); r.x = this.first(rest); }
          else if (rest === EMPTY) { r.value = this.builtin(b, EMPTY, EMPTY); evaluate = false; }
          else if (this.rest(rest) === EMPTY) { this.wait('one', head); r.x = this.first(rest); }
          else { this.wait('left', head, this.first(this.rest(rest)), r.env); r.x = this.first(rest); }
        } else { this.wait('function', rest, r.env); r.x = head; }
        continue;
      }
      if (!this.stack.length) return r.value;
      const row = this.stack.pop();
      switch (row[0]) {
        case 'if': {                                               // (? test this  test this ... otherwise)
          const [, rest, env] = row; r.env = env;
          if (r.value !== EMPTY) { r.x = this.first(rest); evaluate = true; break; }
          const next = this.rest(rest); if (next === EMPTY) { r.value = EMPTY; break; }
          if (this.rest(next)) this.wait('if', this.rest(next), env);
          r.x = this.first(next); evaluate = true; break;
        }
        case 'set': if (kind(row[1]) !== KIND.NAME) throw new Stop('! wants a name'); this.cdr[this.place(row[1], row[2])] = r.value; if (row[2] === EMPTY) r.value = row[1]; break;      // (typed at the >, it says the name)
        case 'print': this.print(kind(r.value) === KIND.TEXT ? this.spelled(make(KIND.PAIR, at(r.value))) : this.show(r.value)); if (row[1]) { this.wait('print', this.rest(row[1]), row[2]); r.x = this.first(row[1]); r.env = row[2]; evaluate = true; } break;
        case 'one': if (BUILTINS[at(row[1])] === '`') { r.x = r.value; r.env = EMPTY; evaluate = true; break; }      // work out what came out
          r.value = this.builtin(BUILTINS[at(row[1])], r.value, EMPTY, true); break;
        case 'left': this.wait('right', row[1], r.value); r.x = row[2]; r.env = row[3]; evaluate = true; break;
        case 'right': r.value = this.builtin(BUILTINS[at(row[1])], row[2], r.value); break;
        case 'function': {
          const f = r.value, [, rest, env] = row;
          if (kind(f) === KIND.BUILTIN) { r.x = this.safely(f, f => this.pair(f, rest)); r.env = env; evaluate = true; break; }      // (a name for a built-in)
          if (kind(f) !== KIND.FUNCTION) throw new Stop(this.show(f) + ' is no function');
          this.bind(rest, env, this.car[at(this.car[at(f)])], this.cdr[at(f)], this.cdr[at(this.car[at(f)])]); evaluate = true; break;
        }
        case 'argument': {                                         // one more argument is there: it gets its name
          const [, rest, env, params, inner, body] = row;
          this.safe.push(rest, env, params, inner, body); const b = this.pair(this.first(params), r.value), e = this.pair(b, inner); this.safe.length -= 5;
          this.bind(rest, env, this.rest(params), e, body); evaluate = true; break;
        }
        case 'body': { const [, rest, env] = row; r.env = env; if (this.rest(rest)) this.wait('body', this.rest(rest), env); r.x = this.first(rest); evaluate = true; break; }
      }
    }
  }
  bind(rest, env, params, inner, body) {                           // the next argument, or if there is none, the function's body. Nothing is left waiting for the last part of it: so a function may call itself for ever
    const r = this.r;
    if (rest !== EMPTY && params === EMPTY) throw new Stop('too many arguments');
    for (; rest === EMPTY && params !== EMPTY; params = this.rest(params)) {       // a name that gets nothing is (), and free for the function to use
      this.safe.push(params, inner, body); const b = this.pair(this.first(params), EMPTY); inner = this.pair(b, inner); this.safe.length -= 3;
    }
    if (rest !== EMPTY) { this.wait('argument', this.rest(rest), env, params, inner, body); r.x = this.first(rest); r.env = env; return; }
    r.env = inner; if (this.rest(body)) this.wait('body', this.rest(body), inner); r.x = this.first(body);
  }
  builtin(b, x, y, single) {
    const n = v => { if (!isNumber(v)) throw new Stop(b + ' of ' + this.show(v)); return valueOf(v); }, yes = t => t ? TRUE : EMPTY;
    switch (b) {
      case ':': return this.pair(x, y);
      case '^': return this.first(x);
      case '_': return this.rest(x);
      case '@': return yes(kind(x) !== KIND.PAIR);
      case '#': return yes(isNumber(x));
      case '=': return yes(x === y);
      case '-': return single ? number(-n(x)) : number(n(x) - n(y));
      case '<': return yes(n(x) < n(y));
      case '+': return number(n(x) + n(y));
      case '*': return number(Math.imul(n(x), n(y)));
      case '/': if (!n(y)) throw new Stop('/ by 0'); return number(Math.trunc(n(x) / n(y)));
      case '%': if (single === undefined && x === EMPTY && y === EMPTY) { this.seed = Math.imul(this.seed || 1, 25173) + 13849 & 0xffff; return number(this.seed >> 2); }      // (%): nobody knows which. The ROM has counted while it waited for a key
        if (!n(y)) throw new Stop('% by 0'); return number(n(x) % n(y));
      case '.': this.print('\n'); return EMPTY;
      case ',': this.print(String.fromCharCode(n(x) & 127)); return x;
      case '$': { const k = this.input(); if (k === null) throw WAITS; return number(k.charCodeAt(0)); }
      case '~': { const l = this.input(true); if (l === null) throw WAITS; return this.read({ text: l, i: 0 }); }
    }
    throw new Stop(b + ' can\'t stand there');
  }
  // run gives 'done', 'stopped' by an error, or 'waits' for a key. Then input() has to have one, and more() goes on
  run(text, each, most = 2e9) { this.source = { text, i: 0 }; this.each = each || (() => {}); this.most = this.count.evals + most; return this.more(false); }
  more(inside = true) {
    try {
      for (;; inside = false) {
        if (!inside) { const x = this.read(this.source); if (x === undefined) return 'done'; if (x === CLOSE) throw new Stop('a ) too many'); this.r.x = x; this.r.env = EMPTY; }
        this.each(this.show(this.go()));
      }
    } catch (e) {
      if (e === WAITS) return 'waits';
      if (!(e instanceof Stop)) throw e;
      this.stack.length = this.safe.length = 0; this.print('\n?? ' + e.message + '\n'); return 'stopped';
    }
  }
  // about how long B8SIX would take, in seconds: a guess, from counting what each of these would need in cycles. Nothing has been measured
  seconds() { const c = this.count; return (c.evals * 170 + c.looks * 55 + c.pairs * 60 + c.marked * 120 + c.collections * PAIRS * 12) / 1843200; }
}
const CLOSE = -1;
if (typeof module !== 'undefined') module.exports = { Lips, PAIRS, ROWS };

if (typeof require !== 'undefined' && require.main === module) {
  const fs = require('fs'), files = process.argv.slice(2).filter(a => a !== '--count'), l = new Lips(s => process.stdout.write(s));
  for (const f of files) l.run(fs.readFileSync(f, 'utf8'));
  if (process.argv.includes('--count')) console.log('\n', l.count);
  else { const rl = require('readline').createInterface({ input: process.stdin, output: process.stdout, prompt: '> ' }); rl.prompt(); rl.on('line', t => { l.run(t, v => console.log(v)); rl.prompt(); }); }
}
