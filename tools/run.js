// Run a B8Script program on the model as a person would: switch on, Ctrl-R, the program, Ctrl-Z, Ctrl-G, and then the keys.
//     node tools/run.js PROGRAM.B8S [keys] [seconds]
'use strict';
const fs = require('fs'), path = require('path');
const { Machine, MHZ } = require('../simulator/machine.js');
const at = f => path.join(__dirname, '..', 'rom', 'b8script', f);
const ROM = fs.readFileSync(process.env.ROM || at('b8script.bin'));

class Session {
  constructor(rom = ROM) {
    this.m = new Machine(rom); this.text = '';
    this.m.onchar = c => { this.text += String.fromCharCode(c); if (!this.m.framing) throw Error('a character without its last bit'); };
  }
  until(words, cycles = 4e6, from = this.text.length) {          // run until this has been printed
    const end = this.m.cycles + cycles;
    while (!this.text.slice(from).endsWith(words)) { this.m.step(); if (this.m.cycles > end) throw Error(`waited for ${JSON.stringify(words)} and saw ${JSON.stringify(this.text.slice(-200))}`); }
  }
  rest(cycles = 4000) { const end = this.m.cycles + cycles; while (this.m.cycles < end) this.m.step(); }
  // as a person types: nobody is as quick as the prompt, and the next key comes when the last one has been dealt with
  type(s, gap = 20000) { this.rest(6000); for (const c of s) { this.m.send(c.charCodeAt(0)); this.rest(gap); } }
  // as a terminal sends a file: no gaps
  paste(s) { for (const c of s) this.m.send(c.charCodeAt(0)); while (this.m.line.length || this.m.inBits !== null) this.m.step(); }
  load(program) {
    if (!this.text) this.until('>');
    this.type('\x12'); this.rest(6000);
    const from = this.text.length; this.paste(program + '\x1a'); this.until('>', 4e6, from);
  }
}
// where the labels of the listing are: segment * 1024 + address
function labels(file = process.env.LST || at('b8script.lst')) {
  const where = {}; let names = [];
  for (const l of fs.readFileSync(file, 'utf8').split('\n')) {
    const m = l.match(/^([\w.]+):$/), a = l.match(/^(\d):([0-9A-F]{3})/);
    if (m) names.push(m[1]);
    if (a) { for (const n of names) where[n] = a[1] * 1024 + parseInt(a[2], 16); names = []; }
  }
  return where;
}
module.exports = { Session, labels };
if (require.main === module) {
  const s = new Session(), program = fs.readFileSync(process.argv[2], 'latin1');
  s.load(program);
  s.type('\x07', 0); s.until('\r\n');
  const from = s.text.length, t0 = s.m.cycles;
  s.type(process.argv[3] || '');
  const end = s.m.cycles + (+process.argv[4] || 10) * MHZ * 1e6;
  while (s.m.cycles < end && !(s.text.length > from && s.text.endsWith('\r\n>') && !s.m.line.length)) s.m.step();
  process.stdout.write(s.text.slice(from) + '\n');
  console.log(`[${((s.m.cycles - t0) / MHZ / 1000).toFixed(1)} ms]`);
}
