// Run a program on the model as a person would: switch on, N, type it, ESC, G, and then the keys.
//     node tools/run_lite.js PROGRAM.B8S [keys] [seconds]
'use strict';
const fs = require('fs'), path = require('path');
const { Machine, MHZ } = require('../simulator/machine.js');
const ROM = fs.readFileSync(path.join(__dirname, '..', 'rom', 'lite.bin'));

class Session {
  constructor() {
    this.m = new Machine(ROM); this.text = '';
    this.m.onchar = c => { this.text += String.fromCharCode(c); if (!this.m.framing) throw Error('a character without its last bit'); };
  }
  until(words, cycles = 4e6, from = this.text.length) {          // run until this has been printed
    const end = this.m.cycles + cycles;
    while (!this.text.slice(from).endsWith(words)) { this.m.step(); if (this.m.cycles > end) throw Error(`waited for ${JSON.stringify(words)} and saw ${JSON.stringify(this.text.slice(-200))}`); }
  }
  rest(cycles = 4000) { const end = this.m.cycles + cycles; while (this.m.cycles < end) this.m.step(); }
  type(s) { this.rest(); for (const c of s)          // two milliseconds first: nobody is as quick as the prompt
    this.m.send(c.charCodeAt(0)); }
  load(program) {
    this.until('\r\n>'); this.type('N'); this.until('N\r\n');
    this.type(program + '\x1b'); this.until('\r\n>', 2e6 + program.length * 2000);
  }
}
module.exports = { Session };
if (require.main === module) {
  const s = new Session(), program = fs.readFileSync(process.argv[2], 'latin1');
  s.load(program);
  const from = s.text.length;
  s.type('G'); s.until('G\r\n');
  const at = s.text.length, t0 = s.m.cycles;
  s.type(process.argv[3] || '');
  const end = s.m.cycles + (+process.argv[4] || 10) * MHZ * 1e6;
  while (s.m.cycles < end && !(s.text.length > at + 2 && s.text.endsWith('\r\n>') && !s.m.line.length)) s.m.step();
  process.stdout.write(s.text.slice(at) + '\n');
  console.log(`[${((s.m.cycles - t0) / MHZ / 1000).toFixed(1)} ms]`);
}
