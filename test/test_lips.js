// Lips in ROM bank 2, on the model of the machine. Everything here runs twice, on the ROM and in rom/lips/model.js, and both have to print the same, to the character:
// the nine programs, each of the 22 characters, the errors, and expressions that nobody has thought of. Then what the model can't say: the editor, Ctrl-C, RESET, and
// what happens when the memory is full. A few seconds, on all the processors there are.
//     node test/test_lips.js [words]           only the cases that have these words in their name
//     node test/test_lips.js --long            also a whole game of tic-tac-toe with one of its longest thoughts, and the collector at every moment of two of the programs: a minute
'use strict';
const path = require('path'), at = f => path.join(__dirname, '..', 'rom', 'lips', f);
process.env.ROM = at('lips.bin'); process.env.LST = at('lips.lst');
const fs = require('fs'), { fork } = require('child_process');
const { Session, labels } = require('../tools/run.js'), { Lips } = require('../rom/lips/model.js');
const L = labels(), HZ = 1843200, LONG = process.argv.includes('--long');
const program = name => fs.readFileSync(at('programs/' + name + '.lips'), 'utf8');

// ---- what is typed at the >, a line at a time. Each line may have more than one thing in it
const TYPED = {
  'first steps': ['(+ 1 2)', '5', '-5', '(! a 5)', 'a (+ a 1)', '(* (+ 1 2) (- 10 4))', '1 2 3', '', '   ', '; nothing', '(+ 1 2) ; three', '"a text"', "'(a list)"],
  'numbers': ['0 1 -1 007 16383 -16384 -0', '(+ 16383 1) (- -16384 1) 16384 32768 99999', '-', "'(- -5 - 5 -5a 5a a5)"],
  'plus minus': ['(+ 3 4) (+ -3 4) (+ 3 -4) (+ 16000 16000)', '(- 3 4) (- -3 -4) (- 5) (- -5) (- 0) (- -16384) (- 100 1)'],
  'times': ['(* 3 4) (* -3 4) (* 3 -4) (* -3 -4) (* 0 5) (* 127 129) (* 200 200) (* -16384 1) (* 1 -16384) (* 255 64) (* 181 90)'],
  'divide': ['(/ 7 2) (/ -7 2) (/ 7 -2) (/ -7 -2) (/ 0 5) (/ 16383 1) (/ -16384 1) (/ 5 7) (/ -16384 -1) (/ 16383 16383) (/ 16383 127)', '(% 7 2) (% -7 2) (% 7 -2) (% -7 -2) (% 0 5) (% 16383 10) (% 5 7) (% -16384 1000)'],
  'less': ['(< 1 2) (< 2 1) (< 2 2) (< -1 1) (< 1 -1) (< -2 -1) (< -1 -2) (< -16384 16383) (< 16383 -16384) (< 255 256) (< 256 255) (< 0 0)'],
  'equal': ['(= 1 1) (= 1 2) (= () ()) (= () 0) (= \'a \'a) (= \'a \'b) (= "x" "x") (= \'(1) \'(1)) (= + +) (= + -)', "(! l '(1 2)) (= l l) (= _l _l) (= ^l 1)"],
  'quote': ["'a", "'(a b)", "''a", "'(' a)", "'(' a b)", "(' a)", "(' a b)", "'()", "'", "(')", "' 5", "('5)"],
  'pairs': ["(: 1 2)", "(: 1 '(2 3))", '(: 1 ())', "(: '(1) '(2))", "'(1 : 2)", "(: 1 (: 2 3))", "(: () ())", "^'(1 2 3)", "_'(1 2 3)", "^_'(1 2 3)", "__'(1 2 3)", "___'(1 2 3)", "(^ '(1))", '^"ab"', '(_ "abc")'],
  'asking': ["@5 @'(1) @() @'a @\"a\" @+ @(\\ (x) x)", "#5 #'(1) #() #'a #\"a\" #+ #(\\ (x) x)", "(@ 5) (# 5)"],
  'if': ['(? 1 2 3)', '(? () 2 3)', '(? 0 2 3)', '(? () 1 () 2 3)', '(? () 1 7 2 3)', '(? () 1 () 2)', '(? 5)', '(? ())', '(?)', '(? 1)', "(? (< 1 2) 'yes 'no)", '(? () 1 () 2 () 3 4)', '(? 1 ())'],
  'and then': ['(& 1 2 3)', '(& 1)', '(&)', '(& (. "a") (. "b") 5)', '(& (! q 7) q)'],
  'set': ['(! a 1) a', '(! a (+ a 1)) a', '(! b) b', '(! a \'a) a', '(! long1Name2 5) long1Name2', '(! a (! b 5)) a b', '((\\ (x) (! x 5) x) 1)', '((\\ (x) (! x 5)) 1)', '((\\ (x) (! glob x)) 9) glob', '((\\ (x y) (! x y)) 9 8)', '(! s 1) (! r (\\ () (! s (+ s 1)))) (+ 10 (r)) (: (r) (r)) s', '(+ 1 (! s 5))', '(? (! s ()) 1 2)', '(! h (\\ () (! s 7) s)) (h)'],
  'functions': ['((\\ (x) (* x x)) 12)', '(! sq (\\ (x) (* x x))) (sq 7) (sq (sq 3))', 'sq', "((\\ () 5))", "((\\ (x)) 5)", '((\\ (x y) (: x y)) 1)', '((\\ (x y) (: x y)))', "((\\ (a b c d e) (: a (: b (: c (: d e))))) 1 2 3 4 5)", '((\\ (x) 1 2 x) 3)', '(! p +) (p 1 2)', '(\\ (x) ^x _x \'x (@x))', '(\\ ())', "((? 1 + -) 5 3)", "('5)", '(\\ x)', '(! m (\\ (x) (\\ (y) (+ x y)))) ((m 3) 4) (m 3)'],
  'its own names': ['(! x 1) (! f (\\ (x) (g))) (! g (\\ () x)) (f 2) x', '(! mk (\\ (n) (\\ () (! n (+ n 1)) n))) (! c (mk 5)) (! d (mk 50)) (c) (c) (d) (c) (d)', '((\\ (a) ((\\ (b) ((\\ (a) (: a b)) 3)) a)) 7)'],
  'fold': ["(! fold (\\ (f l so) (? @l so (fold f _l (f so ^l)))))", "(fold + '(1 2 3 4) 0) (fold * '(1 2 3 4) 1)", "(! back (\\ (l) (fold (\\ (so x) (: x so)) l ()))) (back '(1 2 3))", "(! list (\\ (a b) (: a (: b ())))) (list 1 2)"],
  'print': ['(. 5)', '(.)', '(. "a text" 5 \'a () + "")', "(. '(1 \"two\" three))", '(. 1) (. 2)', '(. 1) 5', '(& (. "x") (.) (. "y"))', '(. (+ 1 2) (. "in"))', '(. "x" (.) "y")', '(.) (.)', '(. "ab") (.) 7'],
  'characters': ['(, 65)', '(, 65) (, 66)', '(& (, 65) (, 10) (, 66) (.))', '(, 32)', "(, (+ 65 1))", '(, 10)', '(, 126)'],
  'work out': ["`'(+ 1 2)", "(! e '(* a 2)) (! a 21) `e", "`5", "`'a", "(` e)", "((\\ (a) `e) 5)", "((\\ (a) `'a) 5) "],
  'texts': ['""', '"a" "ab" "abc" "abcd"', '(! t "hello there") t (. t)', '_t', '#^t', '"with (brackets) and ; and \' in it"', '"no end', '(. "no end)\n)', '@"x"', '(: "a" "b")'],
  'showing': ["'(1 (2 (3 ())) ())", "'^a '_a '@a '#a '`a '(^ a b) '(^) '(^ (a b))", "'(^_a 'b)", '+', "'(+ - * / % . , $ ~ : = < ? \\ ! & ' ^ _ @ # `)", "(: 1 (: 2 \"x\"))", "(: ' 5)", "(: ' (: 5 6))", "'(\\ (x) (+ x 1))", '(: 1 (\\ (x) x))', "(: '(a) 'b)"],
  'reading': ["(+ 1\n2)", "(! f (\\ (n)\n  (? (= n 0) 1\n   (* n (f (- n 1))))))", '(f 7)', "'(a\n\n b ; a note )\n c)", "'(a(b)c\"d\"e)", "(+ 1 2)(+ 3 4)", "'(a b)c", "'a'b", "^'((1))", "^^'((1))", "'aB 'Ab 'AB", "'(a1 b2c a1b2c3d4e5)", "'abcdefghijklmnopqrstuvwxyz", "'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", "(+ 1 2);"],
  'many names': ["'(a q A Q b r ab aq ba qa aa abc abd abcd abce)", "(! ab 1) (! aq 2) (! abc 3) (! q 4) (! a 5)", "ab aq abc q a", "(: a (: q (: ab (: aq abc))))"],
  'error U': ['nope', '(+ 1 nope)', '(nope 1)', '5 nope 6', '(. "a") nope', '(! x y)', '`\'nope', '(. "a" nope)'],
  'error F': ['(5 1)', "('a)", "('(1 2) 3)", '(())', '("x" 1)', '((+ 1 2))', '(. "ab") (1 2)'],
  'error N': ["(+ 1 'a)", "(+ 'a 1)", "(+ 'a 'b)", '(+ 1)', '(+)', "(- 'a)", '(-)', '(* () 1)', '(* 1 ())', '(/ 1 "x")', "(% 'a 5)", "(% 5 'a)", "(< 1 '(1 2))", "(< '(1 2) 1)", "(, 'a)", '(,)', '(/ "x" 0)'],
  'error L': ['^5', "^'a", '^()', '_()', '_5', '_"x"', '^+', '(^)', '(\\)', '(\\ 5)', '(\\ 5 6)', "(\\ 'a)", "(+ : 5)", "`'(+ 1 : 2)", "`(: + 5)", "`(: + (: 1 5))", "`(: ' 5)", "`(: (\\ (x) x) 5)", '(\\ "x" 1)', "`(: \\ (: () 5))"],
  'error !': ['(! 5 6)', '(!)', '(! (a) 5)', '(! + 1)', "(! 'a 1)", '(! "a" 1)', '(! () nope)'],
  'error Z': ['(/ 1 0)', '(% 1 0)', '(/ 0 0)', '(. "a" (/ 5 0))'],
  'error A': ['((\\ () 5) 1)', '((\\ (x) x) 1 2)', '((\\ (x) x) 1 2 3)', '(! f (\\ (x) x)) (f 1 (. "never"))'],
  'error B': [')', '(+ 1 2))', '5 )', ') 5'],
  'error C': ['[', ']', '{', '}', '|', '>', "'(a > b)", '(+ 1 {', '1 [ 2'],
  'error D': ['(! f (\\ (n) (+ 1 (f n))))', '(f 1)', '(! g (\\ (n) (? (= n 0) 0 (+ 1 (g (- n 1))))))', '(g 100) (g 200)', '(+ 1 2)', '(! l (\\ (n) (? (= n 0) () (: n (l (- n 1)))))) ^(l 150)'],
  'after an error': ['(! a 5)', '(+ a (nope))', 'a', '((\\ (x) (+ x nope)) 1)', 'a', '(! b (+ a nope))', 'b', '(! b 6) b'],
  'dollar': [["($)", 'A'], ["(: ($) ($))", 'x y'.replace(' ', '')], ["(& (! k ($)) (, k) k)", 'q'], ["(+ 1 ($))", ' ']],
  'tilde': [["(~)", '(+ 1 2)\n'], ["`(~)", '(+ 1 2)\n'], ["(: (~) 5)", 'word more\n'], ["(~)", '\n'], ["(~)", '"a text"\n'], ["(: (~) (~))", '(a\nb)\n7\n'], ['(. "name? ") (~)', 'robin\n'], ["(~)", '; hm\n'], ["(~) 5", ')\n']],
};

// ---- programs, by Ctrl-R and Ctrl-G: [the text, what is typed while it runs]
const PROGRAMS = {
  'a long loop': ['(! loop (\\ (n so) (? (= n 0) so (loop (- n 1) (% (+ so n) 1000)))))\n(. (loop 16000 0) " " (loop 4000 7))'],
  'a list of 400': ['(! count (\\ (a b so) (? (< b a) so (count a (- b 1) (: b so)))))\n(! l (count 1 400 ()))\n(. l)\n(! sum (\\ (l so) (? @l so (sum _l (+ so ^l)))))\n(. (sum l -16000))'],
  'deep in first halves': ['(! deep (\\ (n so) (? (= n 0) so (deep (- n 1) (: so ())))))\n(! d (deep 180 7))\n(! up (\\ (d n) (? @d (: d n) (up ^d (+ n 1)))))\n(. (up d 0))\n(! loop (\\ (n) (? (= n 0) 0 (loop (- n 1)))))(loop 1500)(. (up d 0))'],
  // 900 deep is more than there are free rows. So the collector leaves things out, and has to look for them again
  'deeper than the rows': ['(! deep (\\ (n so) (? (= n 0) so (deep (- n 1) (: so (: n ()))))))\n(! d (deep 650 7))\n(! up (\\ (d n) (? @d (: d n) (up ^d (+ n ^_d)))))\n(. (up d -16000))\n(! loop (\\ (n) (? (= n 0) 0 (loop (- n 1)))))(loop 1500)(. (up d -16000))'],
  'the memory is full': ['(! more (\\ (l) (more (: l l))))\n(! fill (\\ (l n) (fill (: n l) (+ n 1))))\n(. "begin")\n(fill () 0)', '', 'M'],
  'a program of words': ["(! w '(alpha beta gamma delta alphabet betas gam de a b g d ALPHA Beta x1 x10 x100 x01))\n(. w)(.)\n(! count (\\ (l) (? @l 0 (+ 1 (count _l)))))\n(. (count w) (= ^w 'alpha) (= ^w ^_w))"],
  'nobody knows': ['(! many (\\ (n) (? (= n 0) () (& (. (%) " ") (many (- n 1))))))\n(many 200)'],
  'a mistake in it': ['(. 1)\n(. 2)\n(+ 1 nope)\n(. 3)'],
  'notes and blanks': ['; nothing here\n\n   ; nor here (((\n(. 1) ; one "\n\t(. "; no note")\n;'],
  'nothing': [''],
};
for (const p of ['lists', 'factorial', 'hanoi', 'queens', 'sort', 'derive', 'lips']) PROGRAMS['program ' + p] = [program(p)];
PROGRAMS['program animal'] = [program('animal'), ['y', 'n', '"frog"\n', '"Does it jump"\n', 'y', 'y', 'y', 'y', 'y', 'n', 'n', '"cat"\n', '"Does it say miaow"\n', 'n']];
PROGRAMS['program animal once'] = [program('animal'), ['n', 'y', 'n']];
PROGRAMS['program tictactoe'] = [program('tictactoe'), LONG ? ['7', '6', '3'] : ['5', '5', '2'], LONG ? undefined : 'part'];

// ---- expressions that nobody has thought of. They are typed, and so an error ends only its own line
function nobodys(seed) {
  const start = seed, any = n => { seed = Math.imul(seed, 1103515245) + 12345 & 0x7fffffff; return (seed >> 8) % n; }, one = list => list[any(list.length)];
  const names = ['a', 'b', 'n', 'l', 'f', 'g', 'x', 'y'];
  const thing = d => d <= 0 ? one(['a', 'b', 'x', "'a", "'b", '1', '2', '-3', '100', '16000', '()', '"text"', 'l', 'n', '' + any(40000), "'x", 'y']) : '(' + Array.from({ length: any(4) }, () => data(d - 1)).join(' ') + ')';
  const data = d => d <= 0 ? one(['a', 'b', '1', '-7', '()', '"t"', "'a", '^l', '+', '(1 2)', '(a (b) 3)']) : '(' + Array.from({ length: 1 + any(3) }, () => data(d - 1)).join(' ') + ')';
  const num = d => d <= 0 ? one(['1', '2', '-3', 'n', 'x', '100', '16000', '' + any(300), '' + any(40000), 'a', '-' + any(20000)]) :
    one([() => `(${one('+-*/%')} ${num(d - 1)} ${num(d - 1)})`, () => `(${one('+-*')} ${num(d - 1)} ${num(d - 1)})`, () => `(- ${num(d - 1)})`, () => `(? ${test(d - 1)} ${num(d - 1)} ${num(d - 1)})`, () => `^${list(d - 1)}`, () => `((\\ (x) ${num(d - 1)}) ${num(d - 1)})`,
      () => `(f ${num(d - 1)})`, () => `(g ${num(d - 1)} ${num(d - 1)})`, () => `(& ${expr(d - 1)} ${num(d - 1)})`, () => "`'" + num(d - 1), () => `(len ${list(d - 1)})`, () => `((\\ (x y) (! x ${num(d - 1)}) ${num(d - 1)}) ${num(d - 1)})`])();
  const test = d => one([() => `(= ${num(d)} ${num(d)})`, () => `(< ${num(d)} ${num(d)})`, () => `@${list(d)}`, () => `#${expr(d)}`, () => `(= ${expr(d - 1)} ${expr(d - 1)})`])();
  const list = d => d <= 0 ? one(['l', "'(1 2 3)", "'(4 (5) 6)", "'(a b)", 'l', "'(7)", '()']) :
    one([() => `(: ${expr(d - 1)} ${list(d - 1)})`, () => `_${list(d - 1)}`, () => "'(" + data(d) + ' ' + data(d - 1) + ')', () => `(map f ${list(d - 1)})`, () => `(map (\\ (y) ${num(d - 1)}) ${list(d - 1)})`, () => `(? ${test(d - 1)} ${list(d - 1)} ${test(d - 1)} ${list(d - 1)})`])();
  const expr = d => d <= 0 ? thing(0) : one([num, num, list, list, test, thing, d => `(. ${expr(d - 1)} ${expr(d - 1)})`, d => `(! ${one(names.slice(0, 4))} ${expr(d - 1)})`, d => `(${one("'+-*/%<:=^_@#?&.`\\!")} ${expr(d - 1)} ${expr(d - 1)})`, d => `(${expr(d - 1)} ${expr(d - 1)})`])(d - 1);
  const lines = ["(! a 5) (! b 'b) (! n -77) (! l '(3 1 2)) (! x 9) (! y \"why\")", '(! f (\\ (x) (+ (* x x) 1))) (! g (\\ (a b) (- (* a 3) b)))', '(! len (\\ (l) (? @l 0 (+ 1 (len _l))))) (! map (\\ (f l) (? @l () (: (f ^l) (map f _l)))))'];
  while (lines.length < 45) { const l = expr(2 + any(3)); if (l.length < 200) lines.push(l); }
  return { name: `nobody's expressions ${start}`, typed: lines };
}

// docs/lips.md teaches Lips with what one types and what comes back. That has to be true, and so all of it is typed here, one after the other
const MANUAL = fs.readFileSync(path.join(__dirname, '..', 'docs', 'lips.md'), 'utf8').match(/```\n>[^]*?```/g).map(b => b.slice(4, -3)).join('');
function theManual(s) {
  let want = '\n';
  for (const part of MANUAL.split(/^>/m).slice(1)) {                    // what is typed goes on until the brackets are closed
    const lines = part.split('\n'); let n = 1; while (Lips.isOpen(lines.slice(0, n).join('\n'))) n++;
    typeLine(s, lines.slice(0, n).join('\n') + '\n'); want += '>' + part;
  }
  return both(clean(s.text), want + '>');
}

const cases = [...Object.entries(TYPED).map(([name, typed]) => ({ name, typed })),
  ...Object.entries(PROGRAMS).map(([name, [text, keys = [], how]]) => ({ name, text, keys: [...keys], how })),
  ...Array.from({ length: 60 }, (_, i) => nobodys(i + 1))];

// ---- on the ROM
const setSeed = (m, seed) => { for (let i = 0; i < 4; i++) m.ram[i + 6 << 11 | 3] = seed >> 4 * i & 15; };
const waits = s => { const at = s.m.segment << 10 | s.m.pc; return at >= L.WK1 && at <= L.WK1 + 13 && !s.m.line.length && s.m.inBits === null; };   // does it wait for a key?
function untilItWaits(s, seconds = 100) {
  const end = s.m.cycles + seconds * HZ;
  s.rest(600);
  for (;;) { if (waits(s)) { s.rest(100); if (waits(s)) return; } s.m.step(); if (s.m.cycles > end) throw Error('it goes on and on: ' + JSON.stringify(s.text.slice(-100))); }
}
const clean = t => t.replace(/\r\n/g, '\n');
function typeLine(s, line) { for (const c of line) { s.m.send(c === '\n' ? 13 : c.charCodeAt(0)); s.rest(500); untilItWaits(s); } }
const fresh = () => { const s = new Session(); untilItWaits(s); if (clean(s.text) !== '\n>') throw Error('after a reset: ' + JSON.stringify(s.text)); return s; };
const load = (s, text) => { const from = s.text.length; s.type('\x12'); s.paste(text.replace(/\n/g, '\r') + '\x1a'); untilItWaits(s); const t = clean(s.text.slice(from)); if (t !== '\n>') throw Error('it did not load: ' + JSON.stringify(t)); };
const both = (rom, model) => { if (rom === model) return true; let i = 0; while (rom[i] === model[i]) i++; return `the ROM   ${JSON.stringify(rom.slice(Math.max(0, i - 60), i + 60))}\n       the model ${JSON.stringify(model.slice(Math.max(0, i - 60), i + 60))}`; };

// the model with a terminal: what is typed can be seen
function terminal(keys) {
  const t = { text: '' }; keys = [...keys];
  t.l = new Lips(x => { t.text += x; }, whole => {
    if (!whole) { const k = keys.shift(); return k === undefined ? null : k; }
    let line = ''; for (;;) { const k = keys.shift(); if (k === undefined) return null; line += k; if (k.endsWith('\n') && !Lips.isOpen(line)) { t.text += line; t.l.line = false; return line; } }
  });
  return t;
}
function runTyped({ typed }) {
  const s = fresh(), t = terminal([]); t.text = '\n>';
  for (const line of typed) {
    const [words, keys = ''] = Array.isArray(line) ? line : [line];
    typeLine(s, words + '\n'); typeLine(s, keys);
    const answers = keys.endsWith('\n') ? keys.match(/[^\n]*\n/g) : [...keys]; t.l.input = terminal(answers).l.input;
    t.l.input = (() => { const inner = terminal(answers); return whole => { inner.text = ''; const k = inner.l.input(whole); t.text += inner.text; if (inner.text) t.l.line = false; return k; }; })();
    t.text += words + '\n'; t.l.line = false; t.l.typed(words + '\n'); t.l.newLine(); t.text += '>';
  }
  return both(clean(s.text), t.text);
}
function runProgram({ text, keys, how }) {
  const s = fresh(); load(s, text);
  s.type('\x07', 0); s.until('\r\n'); setSeed(s.m, 1);
  const from = s.text.length, t0 = s.m.cycles;
  untilItWaits(s, LONG ? 1000 : 100);
  for (const k of keys) for (const c of k) { s.m.send(c === '\n' ? 13 : c.charCodeAt(0)); s.rest(500); untilItWaits(s, LONG ? 1000 : 100); }
  const t = terminal(keys); t.l.run(text + '\n'); if (how !== 'part') { t.l.newLine(); t.text += '>'; }
  s.note = `   ${((s.m.cycles - t0) / HZ).toFixed(1)} s, and the model says ${t.l.seconds().toFixed(1)} s`;
  if (process.env.COUNT) s.note += '\n@' + JSON.stringify({ cycles: s.m.cycles - t0, ...t.l.count });
  const r = both(clean(s.text.slice(from)), t.text); return r === true ? { note: s.note } : r;
}

// ---- what the model can't say
const say = (s, ...lines) => { for (const l of lines) typeLine(s, l + '\n'); };
const ends = (s, want) => { const t = clean(s.text); return t.endsWith(want) || `it ends with ${JSON.stringify(t.slice(-want.length - 60))}`; };
const reset = s => { s.m.reset(); s.rest(3000); untilItWaits(s); };
const force = m => { m.ram[6 << 11 | 1] = m.ram[7 << 11 | 1] = 0; m.ram[8 << 11 | 1] = 3; };                // P is at 300, so the next pair needs the collector
const inUse = m => [0, 1, 2].reduce((n, c) => { for (let r = 0; r < 256; r++) for (let b = m.ram[c << 11 | r]; b; b >>= 1) n += b & 1; return n; }, 0);
const BY_HAND = {
  'all that docs/lips.md says': theManual,
  'the program in docs/lips.md': () => { const doc = fs.readFileSync(path.join(__dirname, '..', 'docs', 'lips.md'), 'utf8').match(/```lips\n[^]*?```/g).map(b => b.slice(8, -3)).join(''), bare = t => t.replace(/;.*/g, '').replace(/\s+/g, ' ').trim(); return both(bare(doc), bare(program('animal'))); },
  'edit: backspace': s => { say(s, '(+ 1 3\b\x7f 2)'); return ends(s, '\n3\n>'); },
  'edit: backspace at the beginning': s => { say(s, '\b\b\x7f5'); return ends(s, '>5\n5\n>'); },
  'edit: Ctrl-C lets go': s => { typeLine(s, '(+ 1 2\x03'); say(s, '6'); return ends(s, '>(+ 1 2\n>6\n6\n>'); },
  'edit: Ctrl-C in an open line': s => { say(s, '(+ 1'); typeLine(s, '2\x03'); say(s, '6'); return ends(s, '>(+ 1\n2\n>6\n6\n>'); },
  'edit: Ctrl-E': s => { say(s, '(+ 1 2)'); typeLine(s, '(*\x05'); say(s, ''); return ends(s, '>(* 1 2)\n2\n>'); },
  'edit: 239 characters': s => { say(s, '"' + 'x'.repeat(300)); return ends(s, '"' + 'x'.repeat(238) + '\n"' + 'x'.repeat(238) + '"\n>'); },
  'RESET keeps what was made': s => { say(s, "(! a '(1 2))", '(! f (\\ (x) (* x 2)))'); reset(s); say(s, 'a (f 21)'); return ends(s, '(1 2)\n42\n>'); },
  'RESET in the middle of something': s => {
    say(s, "(! a '(1 2 3))", '(! loop (\\ (n) (loop (: n n))))');
    for (let i = 0; i < 40; i++) { for (const c of '(loop 1)') { s.m.send(c.charCodeAt(0)); s.rest(500); untilItWaits(s); } s.m.send(13); s.rest(20000 + i * 9973); reset(s); }
    say(s, 'a', "(! b '(x y))", 'b a'); return ends(s, '(x y)\n(1 2 3)\n>');
  },
  'Ctrl-G once more': s => { load(s, '(! a 5)\n(. a)'); typeLine(s, '\x07'); say(s, '(! a 6)'); typeLine(s, '\x07'); return ends(s, '>\n5\n>(! a 6)\na\n>\n5\n>'); },
  'Ctrl-G after RESET': s => { load(s, '(! a 5)\n(. a)'); reset(s); typeLine(s, '\x07'); return ends(s, '>\n5\n>'); },
  'Ctrl-G and no program': s => { typeLine(s, '\x07'); say(s, '5'); return ends(s, '>\n>5\n5\n>'); },
  'Ctrl-R forgets what was made': s => { say(s, '(! a 5)'); load(s, '(. 1)'); say(s, 'a'); return ends(s, '?U a\n>'); },
  'Ctrl-R: LF and CR LF': s => { s.type('\x12'); s.paste('(! a\r\n 5) ; note\r\n\n(. a)\n\x1a'); untilItWaits(s); typeLine(s, '\x07'); return ends(s, '>\n5\n>'); },
  'Ctrl-R: all of 5,055 characters': s => { load(s, '(! a 1)' + '\n'.repeat(5055 - 7 - 5) + '(. a)'); typeLine(s, '\x07'); return ends(s, '>\n1\n>'); },
  'Ctrl-R: a full 5,000 characters of a program': s => { let t = ''; for (let i = 0; t.length < 4950; i++) t += `(! variable${i % 50}  (+ 1 ${i}))  ; note\n`; load(s, t + '(. variable0 " " variable49)'); typeLine(s, '\x07'); return /\n\d+ \d+\n>$/.test(clean(s.text)) || ends(s, 'two numbers'); },
  'Ctrl-R: too long': s => { s.type('\x12'); s.paste('(. 1)' + ' '.repeat(5300) + '\x1a'); untilItWaits(s); if (ends(s, '?M\n>') !== true) return ends(s, '?M\n>'); say(s, '(+ 1 2)'); return ends(s, '\n3\n>'); },
  'Ctrl-R: a bracket is open': s => { s.type('\x12'); s.paste('(. 1)\n(. (+ 1 2)\x1a'); untilItWaits(s); return ends(s, '>\n?B\n>'); },
  'Ctrl-R: a mistake': s => { s.type('\x12'); s.paste('(. 1))\x1a'); untilItWaits(s); if (ends(s, '?B\n>') !== true) return ends(s, '?B\n>'); say(s, '(+ 1 2)'); typeLine(s, '\x07'); return ends(s, '\n3\n>\n>'); },
  'Ctrl-L': s => {
    say(s, '(! a 5)', "(! b '(1 (x) \"t\"))", "(! c 'word)", '(! d +)', '(! e ())', '(! f (\\ (x) (. "hi" ^x)))', '(! g "text")', "(! q ')", "'(other names)");
    const from = s.text.length; typeLine(s, '\x0c'); const t = clean(s.text.slice(from)).replace(/^\n/, '').replace(/>$/, '');
    const want = ['(! a 5)', "(! b '(1 (x) \"t\"))", "(! c 'word)", '(! d +)', '(! e ())', '(! f (\\ (x) (. "hi" ^x)))', '(! g "text")', "(! q ')"];
    if (t.trim().split('\n').sort().join('\n') !== want.sort().join('\n')) return JSON.stringify(t);
    const n = fresh(); load(n, t); typeLine(n, '\x07'); say(n, 'b c e g d', "(f '(1 2))"); return ends(n, '(1 (x) "t")\nword\n()\n"text"\n+\n>(f \'(1 2))\nhi1\n>');      // and it can be read again
  },
  'Ctrl-C while it computes': s => {                       // at many moments, for it may come in the middle of anything
    say(s, '(! a 5)', "(! loop (\\ (n l) (loop (+ n 1) (: n ()))))");
    for (let i = 0; i < 60; i++) {
      typeLine(s, '(loop 0'); s.m.send(41); s.rest(600); untilItWaits(s); s.m.send(13); s.rest(30000 + i * 7919); const from = s.text.length; let n = 0;
      do { s.m.send(3); s.rest(60000); if (++n > 3) return `it needs more than 3 Ctrl-C: ${i}`; } while (s.text.length === from);
      untilItWaits(s); if (!clean(s.text).endsWith('^C\n>')) return ends(s, '^C\n>');
    }
    say(s, 'a'); return ends(s, '\n5\n>');
  },
  'Ctrl-C while it prints': s => { say(s, '(! loop (\\ (n) (. "ab") (loop n)))'); typeLine(s, '(loop 0'); s.m.send(41); s.rest(600); s.m.send(13); s.rest(200000); s.m.send(3); s.rest(60000); s.m.send(3); untilItWaits(s, 2); return /\^C\n>(\n>)?$/.test(clean(s.text)) || ends(s, '^C\n>'); },
  'Ctrl-C while it waits for a key': s => { say(s, '(+ 1 ($))'); typeLine(s, '\x03'); return ends(s, '^C\n>'); },
  'Ctrl-C while it waits for a line': s => { say(s, '(+ 1 (~))'); typeLine(s, '5\x03'); say(s, '6'); return ends(s, '\n>6\n6\n>'); },
  'a key while it prints': s => { say(s, '(! loop (\\ (n) (? (= n 0) ($) (& (. "abcdefgh") (loop (- n 1))))))'); typeLine(s, '(loop 20'); s.m.send(41); s.rest(600); s.m.send(13); for (let i = 0; i < 4; i++) { s.rest(5000 + i * 77); s.m.send(113); } s.rest(3e6);      /* (two of three are heard) */ return ends(s, '\n113\n>'); },
  'rows full, and then all is well': s => { say(s, '(! f (\\ (n) (+ 1 (f n))))', '(f 1)', '(+ 1 2)', '(f 1)'); return ends(s, '?D\n>(+ 1 2)\n3\n>(f 1)\n?D\n>'); },
  'brackets too deep': s => { for (let i = 0; i < 3; i++) say(s, '('.repeat(200)); say(s, '5'); return /\?D\n>/.test(clean(s.text)) && ends(s, '\n5\n>'); },
  'memory full, and then all is well': s => { say(s, '(! l ())', '(! fill (\\ (n) (! l (: n l)) (fill (+ n 1))))', '(fill 0)', '^l'); const n = +clean(s.text).match(/\n(\d+)\n>$/)[1];
    if (n < 2500) return `only ${n} things in the list`; say(s, '(! l ())', '(+ 1 2)', '(! k (\\ (n) (? (= n 0) "ok" (k (- n 1)))))', '(k 3000)'); return ends(s, '\n"ok"\n>'); },
  // The collector, at each pair that a small program makes. P is moved to its end before the n-th pair, for all n. And when it is done, what is in use has to be what the model says
  'the collector at every moment': s => { const t = ['(! back (\\ (l so) (? @l so (back _l (: ^l so)))))', "(! l '(1 (2 \"three\") x y1))", '(! f (\\ (a b) (\\ (c) (: a (: b c)))))', "(. (back l ()) ((f 1 ^_l) '(z)) `'(+ 1 (* 2 3)) (% 7 4))"]; return everyMoment(t.join('\n')); },
  ...(LONG ? { 'the collector at every moment of lists.lips': () => everyMoment(program('lists')), 'the collector at every moment of derive.lips': () => everyMoment(program('derive')) } : {}),
  'the collector while it reads': s => {
    let all = 0, want;
    for (let n = 0; n < 400; n++) {
      const r = new Session(); untilItWaits(r); let k = 0; spy(r, () => { if (k++ === n) { force(r.m); return true; } });
      say(r, "(! f (\\ (x) (: ^x '(a bc \"def\" 5))))", "(f '(1 2))"); const t = clean(r.text); want = want || t; if (!t.endsWith('(1 a bc "def" 5)\n>')) return `at pair ${n}: ${JSON.stringify(t.slice(-100))}`;
      if (k <= n) return true; all++;
    }
    return 'too many pairs';
  },
};
// calls each() whenever NEWPAIR begins
function spy(s, each) { const step = s.m.step.bind(s.m), at = L.NEWPAIR; s.m.step = () => { if ((s.m.segment << 10 | s.m.pc) === at) each(); step(); }; }
function everyMoment(text) {
  const want = (() => { const t = terminal([]); t.l.run(text); return t.text; })(), start = fresh(); load(start, text);
  const keep = { ram: start.m.ram.slice(), a: start.m.a, cy: start.m.cy, mar: start.m.mar, pc: start.m.pc, segment: start.m.segment };
  for (let n = 0; n < 3000; n++) {
    const s = new Session(); Object.assign(s.m, { ...keep, ram: keep.ram.slice() }); s.m.tx = 1;
    let k = 0; spy(s, () => { if (k++ === n) force(s.m); });
    s.type('\x07', 0); untilItWaits(s); const t = clean(s.text).slice(1);
    if (!t.startsWith(want) || !t.endsWith('\n>')) return `at pair ${n}: ${JSON.stringify(t)} and not ${JSON.stringify(want)}`;
    if (k <= n) return { note: `   ${n} moments` };
  }
  return 'too many pairs';
}

const all = [...cases, ...Object.keys(BY_HAND).map(name => ({ name, hand: true }))];
const words = process.argv.slice(2).filter(w => w !== 'part' && !w.startsWith('--')).join(' ');
const queue = all.map((c, i) => i).filter(i => all[i].name.includes(words));
// (the longest ones first, so that no processor is left with one of them in the end)
const first = ['tictactoe', 'lips', 'moment', 'queens', 'while it reads', 'list of 400', 'long loop', 'deep', 'full', 'factorial'], rank = i => { const n = first.findIndex(w => all[i].name.includes(w)); return n < 0 ? 99 : n; };
queue.sort((a, b) => rank(a) - rank(b));
if (process.send) {
  process.on('message', i => {
    const c = all[i]; let r;
    try { r = c.hand ? BY_HAND[c.name](fresh()) : c.typed ? runTyped(c) : runProgram(c); } catch (e) { r = e.message + (e.message.length < 30 ? e.stack : ''); }
    process.send(r === true ? { i } : r && r.note ? { i, note: r.note } : { i, wrong: r || 'no' });
  });
  process.send({});
} else {
  let next = 0, bad = 0, done = 0; const t = Date.now();
  for (let n = Math.min(require('os').cpus().length, queue.length); n > 0; n--) {
    const child = fork(__filename, ['part', ...(LONG ? ['--long'] : [])]);
    child.on('message', m => {
      if (m.i !== undefined) { done++; if (m.wrong) { bad++; console.log(`WRONG  ${all[m.i].name}: ${m.wrong}`); } else if (m.note) console.log(all[m.i].name + m.note); }
      if (next < queue.length) child.send(queue[next++]); else child.disconnect();
      if (done === queue.length && m.i !== undefined) { console.log(`${done - bad} of ${done} are right, in ${((Date.now() - t) / 1000).toFixed(0)} s`); process.exitCode = bad ? 1 : 0; }
    });
  }
}
