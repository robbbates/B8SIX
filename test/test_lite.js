// Each program of test/cases.json on the model, with its keys, against what B8Script's reference interpreter prints.
//     node test/test_lite.js [part of a name]        a minute or two for all
// The reference counts looks at the keyboard, one each thousandth of a second, and a key can come with a certain one. So the keys
// are given here as the ROM comes to the places where it looks: their addresses are in rom/lite.lst.
'use strict';
const fs = require('fs'), path = require('path');
const { Session } = require('../tools/run_lite.js');
const here = f => path.join(__dirname, f);
const at = {};
let label = [];
for (const l of fs.readFileSync(here('../rom/lite.lst'), 'utf8').split('\n')) {
  const m = l.match(/^([\w.]+):$/), a = l.match(/^(\d):([0-9A-F]{3})/);
  if (m) label.push(m[1]);
  if (a) { for (const n of label) at[n] = a[1] * 1024 + parseInt(a[2], 16); label = []; }
}
const cases = JSON.parse(fs.readFileSync(here('cases.json'), 'utf8')).filter(c => c.name.includes(process.argv[2] || ''));
let bad = 0, runs = 0;
for (const c of cases) {
  let ms = 0, chars = 0, deepD = 0, deepR = 0, wrong = null;
  for (const run of c.runs) {
    const s = new Session(), m = s.m, keys = run.keys.map(k => k.slice());
    s.load(c.text); s.type('G'); s.until('G\r\n');
    const from = s.text.length, t0 = m.cycles;
    let quiet = 0;
    const idle = () => m.inBits === null && !m.line.length;
    for (;;) {
      const p = m.bank << 10 | m.pc;
      if (p === at.MS0 && keys.length && keys[0][0] > 1 && idle()) {        // many looks that find nothing: count them, and don't wait
        const T = [0, 1, 2, 3].map(i => i << 10 | 1023), t = T.reduce((v, a, i) => v | m.ram[a] << 4 * i, 0), n = Math.min(t - 1, keys[0][0] - 1);
        T.forEach((a, i) => { m.ram[a] = t - n >> 4 * i & 15; });
        keys[0][0] -= n; m.cycles += n * 1805;
      }
      if (p === at.MS0 && !keys.length && idle()) quiet += 2;
      if (p === at.MS0 && keys.length && idle()) { if (keys[0][0]) keys[0][0]--; else m.send(keys.shift()[1]); }
      else if (p === at.GK0 && idle()) { if (keys.length) m.send(keys.shift()[1]); else quiet++; }
      else if (p === at.EDIT && idle()) { if (keys.length) m.send(keys.shift()[1]); else quiet++; }
      else if (p === at.NEXT) { deepD = Math.max(deepD, m.ram[8 << 10 | 1023]); deepR = Math.max(deepR, m.ram[9 << 10 | 1023]); }
      m.step();
      const n = s.text.length - from;
      if (n > run.want.length + 2 || quiet > (n < run.want.length ? 60000 : 50) || n >= run.want.length && !keys.length && idle() && s.text.endsWith('\r\n>')) break;
      if (m.cycles - t0 > 3e10) { wrong = 'too long'; break; }
    }
    const got = s.text.slice(from, from + run.want.length);
    runs++; ms += (m.cycles - t0) / 1843.2; chars += got.length;
    if (got !== run.want && !wrong) {
      let i = 0; while (got[i] === run.want[i]) i++;
      wrong = `at ${i} of ${run.want.length}: got ${JSON.stringify(got.slice(Math.max(0, i - 20), i + 30))}, wanted ${JSON.stringify(run.want.slice(Math.max(0, i - 20), i + 30))}`;
    }
    if (wrong) break;
  }
  if (wrong) bad++;
  console.log(`${wrong ? 'BAD' : 'ok '} ${c.name.padEnd(30)} ${String(c.text.length).padStart(4)} characters, ${c.runs.length} runs, ${chars} printed, ${(ms / 1000).toFixed(1)} s on the machine, stacks ${deepD - 1} and ${deepR - 1}${wrong ? '\n     ' + wrong : ''}`);
}
console.log(`${cases.length} programs, ${runs} runs, bad: ${bad}`);
process.exit(bad ? 1 : 0);
