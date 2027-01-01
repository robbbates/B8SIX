// The BASIC of docs/basic.md, in the plainest way: what test_basic.js compares the ROM with. It was written from that page and not from the
// ROM, and it works in another way: it goes down through an expression, one function for each strength. Where the page doesn't say
// what happens, neither does this.
'use strict';
const WORDS = ['PRINT', 'INPUT', 'LET', 'IF', 'GOTO', 'GOSUB', 'RETURN', 'FOR', 'NEXT', 'END', 'REM', 'LIST', 'RUN', 'NEW', 'DIM', 'ON', 'THEN', 'TO', 'STEP', 'TAB',
  'AND', 'OR', 'STOP', 'ELSE', 'RND', 'ABS', 'INT', 'CHR$', 'INKEY', 'LEN', 'ASC', 'LEFT$', 'DATA', 'READ', 'RESTORE', 'MID$'];

class Away extends Error {}                  // INPUT asks, and nobody is there
class Stop extends Error {}                             // an error of the program's: its two letters
const no = letters => { throw new Stop(letters); };
const whole = n => (n + 32768 & 65535) - 32768;         // what is too big comes round at the other end
const num = n => ({ t: 'n', v: whole(n) }), frac = f => ({ t: 'f', v: f }), str = s => s.length > 31 ? no('OM') : { t: 's', v: s };

// A line as a list: {w: a word} {s: a text in quotes} {n: digits} {c: any other character}
function split(line) {
  const out = []; let i = 0;
  while (i < line.length) {
    if (line[i] === ' ') { i++; continue; }
    if (line[i] === '"') { let j = line.indexOf('"', i + 1); if (j < 0) j = line.length; out.push({ s: line.slice(i + 1, j) }); i = j + 1; continue; }
    const rest = line.slice(i).toUpperCase(), word = WORDS.find(w => rest.startsWith(w));
    if (word) {
      i += word.length;
      out.push({ w: word });
      if (word === 'REM') return out;
      if (word === 'DATA') { out.push({ data: line.slice(i) }); return out; }
      continue;
    }
    if (/\d/.test(line[i])) { let d = ''; for (; i < line.length && /[\d ]/.test(line[i]); i++) d += line[i].trim(); out.push({ n: d }); continue; }
    out.push({ c: line[i++].toUpperCase() });
  }
  return out;
}

class Basic {
  // ask: gives the next line that is typed. seed: where RND goes on from
  constructor(ask = () => no('no more answers'), seed = 0) { this.lines = new Map(); this.ask = ask; this.seed = seed; this.out = ''; this.col = 0; this.steps = 0; }
  put(s) { this.out += s; this.col += s.length; }
  newline() { this.out += '\r\n'; this.col = 0; }

  load(text) { for (const l of text.split(/\r\n|\r|\n/)) { const m = l.match(/^\s*(\d+)(.*)$/); if (m) this.lines.set(+m[1], split(m[2])); } return this; }

  run(limit = 1e6) {
    this.order = [...this.lines.keys()].sort((a, b) => a - b);
    this.vars = new Map(); this.arrays = new Map(); this.loops = new Map(); this.calls = []; this.data = null;
    this.at = 0; this.k = 0;
    try {
      while (this.at < this.order.length) { if (++this.steps > limit) throw Error('it takes too long'); if (this.statement()) break; }
    } catch (e) {
      if (e instanceof Away) return this.out;
      if (!(e instanceof Stop)) throw e;
      this.newline(); this.put(`${e.message} ${this.order[this.at]}`);
    }
    if (this.col) this.newline();
    return this.out + '>';
  }

  // ---- where we are: this.at is the line, and this.k the place in it
  get line() { return this.lines.get(this.order[this.at]); }
  get now() { return this.line[this.k] || {}; }
  is(c) { return this.now.c === c; }
  word(w) { return this.now.w === w; }
  eat(c) { if (!this.is(c)) no('SN'); this.k++; }
  next() { this.at++; this.k = 0; }
  go(n) { const i = this.order.indexOf(n); if (i < 0) no('UL'); this.at = i; this.k = 0; }

  over() {                                              // a statement is over
    if (this.k >= this.line.length || this.word('ELSE')) this.next();
    else if (this.is(':')) this.k++;
    else no('SN');
  }

  statement() {
    const { w } = this.now;
    if (w === undefined) { if (this.k < this.line.length && !this.is(':')) { this.let(); } this.over(); return; }
    this.k++;
    switch (w) {
      case 'PRINT': this.print(); break;
      case 'INPUT': this.input(); break;
      case 'LET': this.let(); break;
      case 'IF': {
        const v = this.int();
        if (!v) {
          while (this.k < this.line.length && !this.word('ELSE')) this.k++;
          if (this.k >= this.line.length) { this.next(); return; }
          this.k++;
        } else if (this.word('THEN')) this.k++; else return;
        if (this.now.n !== undefined) this.go(this.int());
        return;
      }
      case 'GOTO': this.go(this.int()); return;
      case 'GOSUB': { const n = this.int(); this.calls.push([this.at, this.k]); this.go(n); return; }
      case 'RETURN': if (!this.calls.length) no('RG'); [this.at, this.k] = this.calls.pop(); break;
      case 'ON': {
        const n = this.int(), how = this.now.w; if (how !== 'GOTO' && how !== 'GOSUB') no('SN');
        const list = []; do { this.k++; list.push(this.int()); } while (this.is(','));
        if (n < 1 || n > list.length) break;
        if (how === 'GOSUB') this.calls.push([this.at, this.k]);
        this.go(list[n - 1]); return;
      }
      case 'FOR': {
        const p = this.place(); this.eat('='); this.store(p, this.expression());
        if (!this.word('TO')) no('SN'); this.k++;
        const to = this.int(); let step = 1; if (this.word('STEP')) { this.k++; step = this.int(); }
        this.loops.set(p.key, { to, step, at: this.at, k: this.k }); break;
      }
      case 'NEXT':
        for (;;) {
          const p = this.place(), f = this.loops.get(p.key), v = whole(this.fetch(p).v + f.step); this.store(p, num(v));
          if (f.step < 0 ? v >= f.to : v <= f.to) { this.at = f.at; this.k = f.k; break; }
          if (!this.is(',')) break;
          this.k++;
        }
        break;
      case 'DIM':
        for (;;) {
          const name = this.name(); this.eat('('); const a = this.int(); let b = 0, two = false;
          if (this.is(',')) { this.k++; b = this.int(); two = true; }
          this.eat(')'); this.arrays.set(name, { size: (a + 1) * (b + 1), row: two ? b + 1 : 1, has: new Map() });
          if (!this.is(',')) break;
          this.k++;
        }
        break;
      case 'READ': for (;;) { const p = this.place(); this.store(p, this.read(p.string)); if (!this.is(',')) break; this.k++; } break;
      case 'RESTORE': this.data = null; break;
      case 'REM': case 'DATA': this.next(); return;
      case 'END': case 'STOP': return true;
      default: no('SN');
    }
    this.over();
  }

  print() {
    let end = true;
    for (;;) {
      if (this.k >= this.line.length || this.is(':') || this.word('ELSE')) break;
      if (this.is(';')) { this.k++; end = false; continue; }
      if (this.is(',')) { do this.put(' '); while (this.col % 16); this.k++; end = false; continue; }
      end = true;
      if (this.word('TAB')) { this.k++; const n = this.int(); while (this.col < n) this.put(' '); continue; }
      if (this.now.s !== undefined) { this.put(this.now.s); this.k++; continue; }
      const v = this.expression();
      if (v.t === 'f') no('TM');
      this.put(v.t === 's' ? v.v : (v.v < 0 ? '' : ' ') + v.v + ' ');
    }
    if (end) this.newline();
  }

  let() { const p = this.place(); this.eat('='); this.store(p, this.expression()); }

  // what comes from outside the program: an answer or a DATA line. Gives the value, and what is left behind the comma or null
  outside(text, string) {
    let v, m;
    if (string) {
      m = text.match(/^"([^"]*)"?(.*)$/) || text.match(/^([^,]*)(.*)$/); v = str(m[1].slice(0, 31));
    } else if (!text.trim()) { v = num(0); m = ['', '', '']; } else {
      const saved = [this.lines, this.order, this.at, this.k];
      if (/[a-z]/.test(text.split(',')[0])) no('SN');          // an answer's small letters don't become capitals
      this.lines = new Map([[0, split(text)]]); this.order = [0]; this.at = this.k = 0;
      try { v = this.expression(); m = ['', '', this.is(',') ? ',' + text.split(',').slice(1).join(',') : '']; } finally { [this.lines, this.order, this.at, this.k] = saved; }
    }
    return [v, m[2][0] === ',' ? m[2].slice(1) : null];
  }
  input() {
    if (this.now.s !== undefined) { this.put(this.now.s); this.k++; if (!this.is(';') && !this.is(',')) no('SN'); this.k++; }
    let left = null;
    for (;;) {
      const p = this.place();
      if (left === null) { this.put('? '); left = this.ask(); if (left === null) throw new Away(); this.put(left); this.newline(); }
      let v; [v, left] = this.outside(left, p.string); this.store(p, v);
      if (!this.is(',')) break;
      this.k++;
    }
  }
  read(string) {
    if (!this.data) this.data = { at: -1, left: null };
    const d = this.data;
    while (d.left === null) { if (++d.at >= this.order.length) no('OD'); const l = this.lines.get(this.order[d.at]); if (l[0] && l[0].w === 'DATA') d.left = l[1].data.replace(/"[^"]*"?| /g, s => s === ' ' ? '' : s); }
    let v; [v, d.left] = this.outside(d.left, string); return v;
  }

  // ---- names
  name() {
    let s = this.now.c || ''; if (!/^[A-Z]$/.test(s)) no('SN'); this.k++;
    let digit = ''; if (this.now.n !== undefined) { if (this.now.n.length > 1) no('SN'); digit = this.now.n; this.k++; }
    s += digit; if (this.is('$')) { if (digit > '3') no('SN'); s += '$'; this.k++; }
    return s;
  }
  place() {
    const name = this.name(), string = name.endsWith('$'); if (!this.is('(')) return { key: name, string, in: this.vars };
    this.k++; const i = this.int(); let j = null; if (this.is(',')) { this.k++; j = this.int(); } this.eat(')');
    if (!this.arrays.has(name)) this.arrays.set(name, { size: 121, row: 11, has: new Map() });
    const a = this.arrays.get(name), n = j === null ? i : i * a.row + j;
    if (n < 0 || n >= a.size) no('SI');
    return { key: n, string, in: a.has };
  }
  fetch(p) { return p.in.get(p.key) || (p.string ? str('') : num(0)); }
  store(p, v) { if (v.t !== (p.string ? 's' : 'n')) no('TM'); p.in.set(p.key, v); }

  // ---- expressions, the weakest first
  int() { const v = this.expression(); if (v.t !== 'n') no('TM'); return v.v; }
  expression() { let a = this.and(); while (this.word('OR')) { this.k++; a = num(a.v | this.and().v); } return a; }
  and() { let a = this.relation(); while (this.word('AND')) { this.k++; a = num(a.v & this.relation().v); } return a; }
  relation() {
    let a = this.sum();
    while (this.is('<') || this.is('=') || this.is('>')) {
      let which = ''; while (this.is('<') || this.is('=') || this.is('>')) { which += this.now.c; this.k++; }
      const b = this.sum(); if (a.t !== b.t) no('TM');
      a = num(which.includes(a.v < b.v ? '<' : a.v > b.v ? '>' : '=') ? -1 : 0);
    }
    return a;
  }
  sum() {
    let a = this.product();
    while (this.is('+') || this.is('-')) {
      const minus = this.is('-'); this.k++; const b = this.product(), both = a.t + b.t;
      if (both === 'nn') a = num(minus ? a.v - b.v : a.v + b.v);
      else if (both === 'ss' && !minus) a = str(a.v + b.v);
      else if (both === 'ff') { const f = minus ? a.v - b.v : a.v + b.v; if (f < 0 || f > 65535) no('TM'); a = frac(f); }
      else if (both === 'nf') a = minus ? num(a.v - 1) : a;
      else if (both === 'fn' && !minus) a = b;
      else no('TM');
    }
    return a;
  }
  product() {
    let a = this.sign();
    while (this.is('*') || this.is('/')) {
      const over = this.is('/'); this.k++; const b = this.sign(), both = a.t + b.t;
      if (over) { if (both !== 'nn') no('TM'); if (!b.v) no('ZD'); a = num(Math.trunc(a.v / b.v)); }
      else if (both === 'nn') a = num(Number(BigInt(a.v) * BigInt(b.v) & 65535n));
      else if (both === 'ff') a = frac(Math.floor(a.v * b.v / 65536));
      else if (both === 'nf' || both === 'fn') a = num(Math.floor(a.v * b.v / 65536));
      else no('TM');
    }
    return a;
  }
  sign() { if (this.is('-')) { this.k++; const a = this.sign(); if (a.t !== 'n') no('TM'); return num(-a.v); } if (this.is('+')) { this.k++; return this.sign(); } return this.value(); }
  value() {
    const { n, s, c, w } = this.now;
    if (n !== undefined) { this.k++; return num(+n); }
    if (s !== undefined) { this.k++; return str(s.slice(0, 31)); }
    if (c === '.') { this.k++; const d = this.now.n || ''; if (d.length > 4) no('SN'); if (d) this.k++; return frac(Math.floor(+d.padEnd(4, '0') * 65536 / 10000)); }
    if (c === '(') { this.k++; const v = this.expression(); this.eat(')'); return v; }
    if (c !== undefined) return this.fetch(this.place());
    if (w === undefined) no('SN');
    this.k++; this.eat('(');
    const a = this.expression(), more = () => { this.eat(','); return this.int(); }; let v;
    switch (w) {
      case 'RND': this.seed = this.seed * 25173 + 13849 & 65535; v = frac(this.seed); break;
      case 'INT': v = a; break;
      case 'ABS': v = num(Math.abs(a.v)); break;
      case 'LEN': v = num(a.v.length); break;
      case 'ASC': v = num(a.v ? a.v.charCodeAt(0) : 0); break;
      case 'CHR$': v = str(String.fromCharCode(a.v & 255)); break;
      case 'LEFT$': v = str(a.v.slice(0, more())); break;
      case 'MID$': { const i = more(), l = more(); v = str(a.v.substr(i - 1, l)); break; }
      case 'INKEY': v = num(0); break;
      default: no('SN');
    }
    this.eat(')'); return v;
  }
}
module.exports = { Basic };
if (require.main === module) {
  const fs = require('fs'), typed = fs.existsSync('/dev/stdin') && process.argv[3] ? process.argv[3].split('|') : [];
  process.stdout.write(new Basic(() => typed.length ? typed.shift() : no('no more answers')).load(fs.readFileSync(process.argv[2], 'latin1')).run() + '\n');
}
