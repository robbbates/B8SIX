// The editor's keys, as a person would use them, on a terminal's screen. And what happens when something goes wrong.
//     node test/test_editor.js
'use strict';
const { Session } = require('../tools/run.js');
let bad = 0;
function check(what, got, want) { const ok = got === want; if (!ok) bad++; console.log(`${ok ? 'ok ' : 'BAD'} ${what}${ok ? '' : `: got ${JSON.stringify(got)}, wanted ${JSON.stringify(want)}`}`); }
// a terminal's screen, as far as this needs one: CR, LF, BS, and ESC [ K
function screen(text) {
  const rows = ['']; let x = 0;
  for (let i = 0; i < text.length; i++) {
    const c = text[i], y = rows.length - 1;
    if (c === '\r') x = 0; else if (c === '\n') { rows.push(''); rows[y + 1] = ' '.repeat(0); }
    else if (c === '\b') x = Math.max(0, x - 1);
    else if (text.startsWith('\x1b[K', i)) { rows[y] = rows[y].slice(0, x); i += 2; }
    else if (c === '\x07') rows[y] += '(beep)';
    else { const r = rows[y].padEnd(x); rows[y] = r.slice(0, x) + c + r.slice(x + 1); x++; }
  }
  return rows.map(r => r.trimEnd()).join('|');
}
const s = new Session();
// type these keys, wait until nothing happens any more, and give what the screen shows of it
function does(keys) {
  s.rest(6000); const from = s.text.length;
  for (const k of keys.match(/\x1b\[[A-Z]|\x1b\[3~|[^]/g)) { s.paste(k); s.rest(60000); }         // (a terminal sends the three of an arrow key at once)
  for (let n = s.text.length; ; n = s.text.length) { s.rest(400000); if (s.text.length === n) break; }
  return screen(s.text.slice(from));
}
const UP = '\x1b[A', DOWN = '\x1b[B', RIGHT = '\x1b[C', LEFT = '\x1b[D', HOME = '\x1b[H', END = '\x1b[F', DEL = '\x1b[3~';
const ENTER = '\r', LIST = '\x0c', EDIT = '\x05', GO = '\x07', NEW = '\x0e', WRITE = '\x17', READ = '\x12', Z = '\x1a', CTRLC = '\x03';

s.until('\r\n>'); s.rest(20000);
check('there is no program', does(LIST), '||>');
check('a line is run at once', does(' 1 2+#' + ENTER), ' 1 2+#|3|>');
check('and leaves its numbers on the stack', does(' 7 8' + ENTER) + does('##' + ENTER), ' 7 8||>##|87|>');
check('Enter alone', does(ENTER), '||>');
check('a number and a text: a line of the program', does('1 "a"$' + ENTER), '1 "a"$||>');
check('another', does('2 "c"$' + ENTER), '2 "c"$||>');
check('one between them', does('2 "b"$' + ENTER), '2 "b"$||>');
check('one behind them all, by any high number', does('99 7#' + ENTER), '99 7#||>');
check('Ctrl-L', does(LIST), '|1 "a"$|2 "b"$|3 "c"$|4 7#||>');
check('Ctrl-L from a line on', does('3' + LIST), '3|3 "c"$|4 7#||>');
check('Ctrl-G', does(GO), '|abc7|>');
check('a number alone: that line goes', does('2' + ENTER) + does(LIST), '2||>|1 "a"$|2 "c"$|3 7#||>');
check('a number that is too high', does('9' + ENTER) + does(LIST), '9||>|1 "a"$|2 "c"$|3 7#||>');
check('Ctrl-E, and a change at the end', does('2' + EDIT + '8#' + ENTER), '2|2 "c"$8#||>');
check('Ctrl-E without a number takes the next one', does(EDIT + HOME + '6#' + ENTER), '|3 6#7#||>');
check('the program now', does(LIST), '|1 "a"$|2 "c"$8#|3 6#7#||>');
check('Ctrl-E, and Ctrl-C: nothing has changed', does('1' + EDIT + 'xyz' + CTRLC) + does('1' + LIST).slice(0, 9), '1|1 "a"$xyz|>1|1 "a"$|');
check('the backspace key', does(' 12\b3#' + ENTER), ' 13#|13|>');
check('7F is one too', does(' 12\x7f3#' + ENTER), ' 13#|13|>');
check('at the beginning it does nothing', does('\b\b 5#' + ENTER), ' 5#|5|>');
check('left, and a character goes in', does(' 13#' + LEFT + LEFT + '2' + ENTER), ' 123#|123|>');
check('the key Delete', does(' 1993#' + HOME + RIGHT + RIGHT + DEL + DEL + ENTER), ' 13#|13|>');
check('End', does(' 13' + HOME + END + '#' + ENTER), ' 13#|13|>');
check('left and right at the ends', does(LEFT + ' 4' + RIGHT + RIGHT + '#' + ENTER), ' 4#|4|>');
check('Ctrl-K', does(' 4#5#' + LEFT + LEFT + '\x0b' + ENTER), ' 4#|4|>');
check('Esc', does(' 4#5#\x1b 6#' + ENTER), ' 6#|6|>');
check('up: the last line again', does(UP + ENTER), ' 6#|6|>');
check('up, and change it', does(UP + '7#' + ENTER), ' 6#7#|67|>');
check('down takes it away', does(UP + DOWN + ' 1#' + ENTER), ' 1#|1|>');
check('Ctrl-N', does(NEW) + does(LIST), '||>||>');
{ const from = s.text.length; s.type(READ); s.rest(9000); s.paste('1#\r\n2#\n\n3#\r4#' + Z); s.until('\r\n>'); s.rest(9000);
  check('Ctrl-R takes any line end, and shows nothing', screen(s.text.slice(from)), '||>'); }
check('Ctrl-L', does(LIST), '|1 1#|2 2#|3|4 3#|5 4#||>');
{ const from = s.text.length; does(WRITE); check('Ctrl-W', JSON.stringify(s.text.slice(from)), JSON.stringify('\r\n1#\r\n2#\r\n\r\n3#\r\n4#\r\n\r\n>')); }
check('Ctrl-G', does(GO), '|1234|>');
s.load('1(1)'); s.type(GO); s.rest(300000); s.m.reset(); s.rest(40000);
check('RESET ends a program that never would', does(LIST), '|1 1(1)||>');
s.load('0?;7#'); s.type(GO); s.rest(50000); check('Ctrl-C ends one that waits for a key', does(CTRLC), '|B1|>');
s.load('"?"$9~?$7#'); { const from = s.text.length; s.type(GO); s.rest(9000); s.type('abX\bc"' + ENTER, 60000); s.rest(90000); check('a program reads a line', screen(s.text.slice(from)), '|?abc"abc7|>'); }
// Ctrl-C while a program computes: a person holds the key, and the terminal repeats it
s.load('1(1;1;1)'); s.type(GO); s.rest(300000);
{ let n = 0; const from = s.text.length; while (!/B\d+\r\n>$/.test(s.text.slice(from)) && n++ < 200) s.type(CTRLC, 61440); check('Ctrl-C ends one that computes', String(n < 200), 'true'); console.log(`     (after ${n} of them, 30 a second)`); }
s.rest(900000);
// errors: the letter, and how far it is from the program's first character
const fails = (program, want) => { s.load(program); check(`${program}   ${want}`, does(GO).split('|')[2], want); };
fails('1 0/', 'Z3'); fails('1;;', 's2'); fails('AB', 'U0'); fails('[A 1(1:1-)B]A', 'U10'); fails('0(', 'N1'); fails('0(1]', 'N1'); fails('"abc', 'Q0');
fails('[! ]', 'W1'); fails('}', 'r0'); fails('1:1(:1)', 'S5'); fails('[F F]F', 'R3'); fails('5000_', 'H4'); fails('1 8192!', 'O6');
s.load('[0#" "$#]12 0/'); check('the error event gets the letter (Z is 90), and the address of the character', does(GO), '|90 14|>');
s.load('[1 1]0?#'); s.type(GO); s.rest(50000); check('the break event, and the ? is done again', does(CTRLC) + does('A'), '65|>');
s.load('[1 0]0?#'); s.type(GO); s.rest(50000); check('or the program ends', does(CTRLC), '|>');
s.load('[2"bye"$]1 0/'); check('the end event runs after an error, too', does(GO), '||Z12bye|>');
console.log(`bad: ${bad}`);
process.exit(bad ? 1 : 0);
