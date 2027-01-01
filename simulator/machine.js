// The six-chip machine, one cycle at a time. It is the instruction set from docs/instruction-set.md in plain code, and the serial line.
// tools/test_gals.py holds the same rules, written in Python, against the fuses of the four GALs, and tools/test_model.py holds this file against that.
'use strict';
const MHZ = 1.8432, BIT = 48;           // cycles for one bit on the serial line: 38,400 a second

class Machine {
  constructor(rom) {
    this.rom = rom;                     // 4096 bytes: four ROM banks of 1K
    this.ram = new Uint8Array(16384);   // a nibble each: column * 1024 + row
    for (let i = 0; i < 16384; i++) this.ram[i] = Math.random() * 16;       // RAM wakes up with anything in it
    this.cycles = 0;
    this.onchar = () => {};             // called with each character that the machine sends
    this.line = [];                     // characters on their way in
    this.inBits = null; this.inAt = 0; this.gap = 0; this.inBit = BIT;       // inBit: the sender's bit, in cycles of ours. gap: cycles between two characters, for a slow typist
    this.outAt = -1; this.out = 0; this.outBits = 0;
    this.a = 0; this.cy = 0; this.mar = 0;
    this.reset();
  }
  reset() { this.pc = 0; this.bank = 0; this.tx = 1; this.outAt = -1; }
  send(byte) { this.line.push(byte & 255); }
  // what the machine sees on RX in this cycle
  get rx() {
    if (this.inBits === null) {
      if (!this.line.length) return 1;
      this.inBits = this.line.shift() << 1 | 0x200; this.inAt = this.cycles;
    }
    const n = Math.floor((this.cycles - this.inAt) / this.inBit);
    if (n < 10) return this.inBits >> n & 1;
    if (this.cycles - this.inAt >= 10 * this.inBit + this.gap) this.inBits = null;
    return 1;
  }
  // the terminal: it looks at the middle of each bit, as a real one does
  listen() {
    if (this.outAt < 0) { if (!this.tx) { this.outAt = this.cycles; this.out = 0; this.outBits = 0; } return; }
    if (this.cycles - this.outAt >= BIT / 2 + this.outBits * BIT) {
      if (this.outBits && this.outBits < 9) this.out |= this.tx << this.outBits - 1;
      if (++this.outBits === 10) { this.outAt = -1; this.framing = this.tx; this.onchar(this.out); }
    }
  }
  fetch() { const b = this.rom[this.bank << 10 | this.pc]; this.pc = this.pc + 1 & 1023; return b; }
  tick() { this.cycles++; this.listen(); }
  // One instruction. A jump takes two cycles and everything else one
  step() {
    const i = this.fetch();
    if (i >> 5 !== 7) { this.run(i); this.tick(); return; }
    const c = i >> 2 & 3, b = i & 16, a = this.a;
    const go = b ? [this.cy, !this.cy, c === 2 && this.rx, c === 3 && !this.rx][c] : [true, !a, a, true][c];
    this.tick();
    if (i >> 2 === 0x3B) {              // JMX: the second byte is an instruction, and the nibble it reads is part of the address
      const bank = this.bank, pc = this.pc, j = this.fetch(), d = this.run(j);
      this.pc = (i & 3) << 8 | d << 4 | j >> 4;
    } else {
      const j = this.fetch();
      if (go) this.pc = (i & 3) << 8 | (j & 15) << 4 | j >> 4;
    }
    this.tick();
  }
  // Everything but the jumps. It gives back what was on the data bus
  run(i) {
    const op = i >> 4, n = i & 15, at = n << 10 | (op & 1 ? 1023 : this.mar);
    let s;
    switch (op) {
      case 0: case 1: return this.a = this.ram[at];                                 // LDA [c], LDA r
      case 2: return this.a = n;                                                    // LDA #n
      case 3: this.a &= this.ram[at]; return this.ram[at];                          // AND r
      case 4: case 5: return this.ram[at] = this.a;                                 // STA [c], STA r
      case 6: this.misc(n); return n;
      case 7: this.mar = (this.mar << 4 | this.ram[at]) & 1023; return this.ram[at];  // LDM r
      case 8: case 9: case 10:                                                      // ADC
        s = this.a + (op === 10 ? n : this.ram[at]) + this.cy; this.a = s & 15; this.cy = s >> 4; return op === 10 ? n : this.ram[at];
      case 11: this.a ^= this.ram[at]; this.cy = 0; return this.ram[at];            // XOR r
      case 12: case 13:                                                             // SBC
        s = this.a - this.ram[at] - this.cy; this.a = s & 15; this.cy = s < 0 ? 1 : 0; return this.ram[at];
    }
    return n;
  }
  misc(n) {
    const f = n >> 1, cy = this.cy;
    if (n & 1) this.mar = this.mar + 1 & 1023;                                      // INM
    if (f & 4) this.bank = f & 3;                                                   // BNK
    else if (f === 2) this.cy = 0;                                                  // CLC
    else if (f & 1) {                                                               // ROR, and OUT, which is ROR and more
      if (f === 3) this.tx = cy;
      this.cy = this.a & 1; this.a = this.a >> 1 | cy << 3;
    }
  }
}
if (typeof module !== 'undefined') module.exports = { Machine, MHZ, BIT };
