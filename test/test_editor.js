// The four commands and the keys of the editor, as a person would use them.      node test/test_editor.js
'use strict';
const { Session } = require('../tools/run_lite.js');
let bad = 0;
const show = s => JSON.stringify(s);
function check(what, got, want) { const ok = got === want; if (!ok) bad++; console.log(`${ok ? 'ok ' : 'BAD'} ${what}${ok ? '' : `: got ${show(got)}, wanted ${show(want)}`}`); }
// a terminal's screen, as far as this needs one: CR, LF and BS
function screen(s) {
  const rows = ['']; let x = 0;
  for (const c of s.replaceAll('\x1b\\', '')) {          // (ESC \ is nothing to a terminal)
    if (c === '\r') x = 0; else if (c === '\n') rows.push('' ); else if (c === '\b') x = Math.max(0, x - 1);
    else if (c !== '\x7f' ) { const r = rows[rows.length - 1].padEnd(x); rows[rows.length - 1] = r.slice(0, x) + c + r.slice(x + 1); x++; }
  }
  return rows.map(r => r.trimEnd()).join('|');
}
const s = new Session();
function does(keys, wait = '\r\n>') { const from = s.text.length; s.type(keys); s.until(wait, 2e7); return s.text.slice(from); }
const slow = (keys, wait) => { const from = s.text.length; for (const k of keys) { s.type(k); s.rest(4000); } if (wait) s.until(wait, 4e6, from); return s.text.slice(from); };

s.until('\r\n>');
check('switched on, there is no program', screen(does('L')), 'L||>');
check('and G does nothing', screen(does('G')), 'G||>');
check('N, a program, ESC', screen(does('N1 2+#\x1b')), 'N|1 2+#|>');
check('G', screen(does('G')), 'G|3|>');
check('L', screen(does('L')), 'L|1 2+#|>');
check('small letters do too', screen(does('g')), 'g|3|>');
check('A: the program is listed, and more can be typed', screen(slow('A', '#') + slow('"!"$\x1b', '\r\n>')), 'A|1 2+#"!"$|>');
check('G', screen(does('G')), 'G|3!|>');
check('08 takes a character back', screen(slow('N12\b3#\x1b', '\r\n>')) + ' ' + screen(does('G')), 'N|13#|> G|13|>');
check('7F does too', screen(slow('N12\x7f3#\x1b', '\r\n>')) + ' ' + screen(does('G')), 'N|13#|> G|13|>');
check('with nothing to take back, it does nothing', screen(slow('N\b\x7f5#\x1b', '\r\n>')) + ' ' + screen(does('G')), 'N| 5#|> G|5|>');
check('08 on the end of a program', screen(slow('A', '#') + slow('\b\b6#\x1b', '\r\n>')) + ' ' + screen(does('G')), 'A|6#|> G|6|>');
check('two lines', screen(slow('N1#\r2#\x1b', '\r\n>')), 'N|1#|2#|>');
check('L', screen(does('L')), 'L|1#|2#|>');
check('G', screen(does('G')), 'G|12|>');
does('N"?"$0 9-?$7#\x1b');
{ const from = s.text.length; s.type('G'); s.until('?'); slow('abX\bc"\r', '\r\n>'); check('a program reads a line, with the backspace key', screen(s.text.slice(from)), 'G|?abc"|abc7|>'); }
does('N1(1)\x1b'); s.type('G'); s.rest(200000); s.m.reset(); s.until('\r\n>');
check('RESET ends a program that never would', screen(does('L')), 'L|1(1)|>');
does('N0?;7#\x1b'); s.type('G'); s.until('G\r\n'); check('Ctrl-C ends one that waits for a key', screen(does('\x03')), '|>');
does('N' + '1 '.repeat(600), '\r\n>'); s.rest(600000);
check('a program stops growing at 1,008 characters', String(does('L').replace(/[^1 ]/g, '').length), '1008');
console.log(`bad: ${bad}`);
process.exit(bad ? 1 : 0);
