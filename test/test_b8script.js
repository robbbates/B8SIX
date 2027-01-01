// Each program of test/cases.json on the model, with its keys, against what B8Script's reference interpreter prints.
//     node test/test_b8script.js [part of a name]
// What a program does can depend on how long a key took to come. The reference has noted for every ? what came of it, and here the same key
// comes at the same ?, with the same time left. So we have to know when the ROM begins to wait: rom/b8script/b8script.lst has the addresses.
'use strict';
const fs = require('fs'), path = require('path');
const { Session, labels } = require('../tools/run.js');
const at = labels(), REG = r => r << 11 | 2047;
const cases = JSON.parse(fs.readFileSync(path.join(__dirname, 'cases.json'), 'utf8')).filter(c => c.name.includes(process.argv[2] || ''));
let bad = 0, runs = 0;
for (const c of cases) {
  let ms = 0, chars = 0, deepD = 0, deepR = 0, wrong = null;
  for (const run of c.runs) {
    const s = new Session(), m = s.m, keys = run.keys.slice();
    s.load(c.text); s.type('\x07', 0); s.until('\r\n');
    const from = s.text.length, t0 = m.cycles;
    let line = null, over = false;
    const setT = n => [0, 1, 2, 14].forEach((r, i) => { m.ram[REG(r)] = n >> 4 * i & 15; });
    while (!over) {
      const p = m.segment << 10 | m.pc;
      if (p === at.KEYMS) {                                             // n?
        const k = keys.shift();
        if (!k) break;
        if (k[0] !== 1) { wrong = `a n? where the reference has ${k}`; break; }
        if (k[1]) { setT(k[2]); m.send(k[1]); } else setT(1);           // (the time runs out: one millisecond does for all)
      } else if (p === at.KEYFOR) {                                     // 0?
        const k = keys.shift();
        if (!k) break;
        if (k[0] !== 0) { wrong = `a 0? where the reference has ${k}`; break; }
        if (k[1]) m.send(k[1]);
      } else if (p === at.EDIT && m.inBits === null && !m.line.length) {        // n~?, or the prompt
        if (s.text.endsWith('\r\n>')) { over = true; break; }
        if (line === null) { const k = keys.shift(); if (!k) break; if (k[0] !== 2) { wrong = `a line where the reference has ${k}`; break; } line = k[1] + '\r'; }
        m.send(line.charCodeAt(0)); line = line.slice(1) || null;
      } else if (p === at.NEXT) {
        deepD = Math.max(deepD, m.ram[REG(9)] << 4 | m.ram[REG(8)]); deepR = Math.max(deepR, m.ram[REG(15)] << 4 | m.ram[REG(11)]);
      }
      m.step();
      if (m.cycles - t0 > 4e10) { wrong = 'too long'; break; }
      if (s.text.length - from > run.want.length + 30) break;
    }
    const got = s.text.slice(from).replace(over ? /\r\n>$/ : /$^/, '');
    runs++; ms += (m.cycles - t0) / 1843.2; chars += got.length;
    if (got !== run.want && !wrong) {
      let i = 0; while (i < got.length && got[i] === run.want[i]) i++;
      wrong = `at ${i} of ${run.want.length}: got ${JSON.stringify(got.slice(Math.max(0, i - 20), i + 30))}, wanted ${JSON.stringify(run.want.slice(Math.max(0, i - 20), i + 30))}`;
    }
    if (wrong) { wrong = `run ${c.runs.indexOf(run) + 1}: ${wrong}`; break; }
  }
  if (wrong) bad++;
  console.log(`${wrong ? 'BAD' : 'ok '} ${c.name.padEnd(28)} ${String(c.text.length).padStart(4)} characters, ${c.runs.length} runs, ${chars} printed, ${(ms / 1000).toFixed(1)} s on the machine, stacks ${deepD - 16} and ${deepR - 16}${wrong ? '\n     ' + wrong : ''}`);
}
console.log(`${cases.length} programs, ${runs} runs, bad: ${bad}`);
process.exit(bad ? 1 : 0);
