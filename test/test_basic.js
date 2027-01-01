// BASIC in ROM bank 1, on the model. Every program here is typed in, run, and compared with what test/ref_basic.js prints, to the character:
// that one was written from docs/basic.md. Then the editor, the errors, and Ctrl-C. A few seconds, on all the processors there are.
//     node test/test_basic.js [words]          only the cases that have these words in their name
'use strict';
process.env.ROM = require('path').join(__dirname, '..', 'rom', 'basic', 'basic.bin');
const fs = require('fs'), path = require('path'), { fork } = require('child_process');
const { Session } = require('../tools/run.js'), { Basic } = require('./ref_basic.js');

// name: [program, answers that are typed]
const SMALL = {
  'hello': ['10 PRINT "HELLO"'],
  'numbers': ['10 PRINT 0;1;-1;32767;-32767;100;007;10000\n20 PRINT 32767+1;-32767-2;200*200;300*-300'],
  'arithmetic': ['10 PRINT 1+2*3;(1+2)*3;10-4-3;100/7/2;-7/2;7/-2;-7/-2;7/2;0/5;2*3+4*5;-(3-5);--4;+5;3-+2;3--2\n20 PRINT 32767/10;-32767/1000;5/10;12345/123;30000/30000;1/2*2'],
  'multiply': ['10 FOR I=-4 TO 4:FOR J=-3 TO 3:PRINT I*J;:NEXT J:PRINT:NEXT I'],
  'divide': ['10 FOR I=-100 TO 100 STEP 37:FOR J=-7 TO 7 STEP 2:PRINT I/J;:NEXT J,I'],
  'relations': ['10 FOR A=-1 TO 1:FOR B=-1 TO 1:PRINT A=B;A<B;A>B;A<=B;A>=B;A<>B:NEXT B,A\n20 PRINT -32767<32767;32767>-32767;300<200;-300<-200;1<2<3;5=5=-1'],
  'and or': ['10 PRINT 12 AND 10;12 OR 10;-1 AND 255;0 OR 0;1=1 AND 2=2;1=1 AND 2=3;1=2 OR 2=2;1 OR 2 AND 4;-32767 AND 3855'],
  'strength': ['10 PRINT 1+2=3;1+1<1*3;2*3+1=7 AND 4>3;-2*-3;-2+5;10-2*3;(10-2)*3;((((7))));2*(3+4*(5-2))'],
  'brackets deep': ['10 PRINT (1+(2+(3+(4+(5+(6+(7+(8+9))))))))'],
  'names': ['10 A=1:B7=2:Z9=3:A0=4:LET Q=5\n20 PRINT A;B7;Z9;A0;Q;X;X1\n30 A$="ONE":A0$="TWO":A3$="THREE":PRINT A$;A0$;A3$;Z$;"."'],
  'names apart': ['10 A=5:A(0)=6:A(1)=7:A$="S":A$(0)="T":FOR A=1 TO 2:A(A)=A*9:NEXT A\n20 PRINT A;A(0);A(1);A(2);A$;A$(0)'],
  'columns': ['10 PRINT 1,2,3\n20 PRINT "ABCDEFGHIJKLMNOPQ","X"\n30 PRINT TAB(5);"A";TAB(3);"B";TAB(10);"C"\n40 PRINT ,"Y"\n50 PRINT "A";\n60 PRINT "B",\n70 PRINT "C"\n80 PRINT\n90 PRINT "N"5"M"7;;"E"'],
  'columns far': ['10 PRINT TAB(70);"*";TAB(20);"+"\n20 FOR I=0 TO 30 STEP 5:PRINT TAB(I);I:NEXT I'],
  'if': ['10 IF 1=1 THEN PRINT "A":PRINT "B"\n20 IF 1=2 THEN PRINT "C":PRINT "D"\n30 IF 1=2 THEN PRINT "E" ELSE PRINT "F":PRINT "G"\n40 IF 1=1 THEN PRINT "H" ELSE PRINT "I"\n50 IF 5 THEN 70\n60 PRINT "J"\n70 IF 0 THEN 80 ELSE 90\n80 PRINT "K"\n90 IF 1=1 PRINT "L"\n100 IF 1 GOTO 120\n110 PRINT "M"\n120 IF 0 PRINT "N" ELSE PRINT "O"\n130 PRINT "ELSE";:IF 0 THEN PRINT "ELSE" ELSE PRINT "!"'],
  'for': ['10 FOR I=1 TO 5:PRINT I;:NEXT I:PRINT I\n20 FOR I=5 TO 1 STEP -2:PRINT I;:NEXT I:PRINT I\n30 FOR I=1 TO 0:PRINT "ONCE":NEXT I\n40 FOR I=-3 TO 3 STEP 3:PRINT I;:NEXT I\n50 FOR I=1 TO 3:FOR J=I TO 3:PRINT I*10+J;:NEXT J,I:PRINT\n60 FOR I=32000 TO 32700 STEP 300:PRINT I;:NEXT I'],
  'for, and out of it': ['10 FOR I=1 TO 100:IF I*I>50 THEN 30\n20 NEXT I\n30 PRINT I:FOR I=1 TO 2:PRINT I:NEXT I\n40 A=3:FOR I=A TO A*2 STEP A-2:PRINT I;:NEXT I'],
  'gosub and else': ['10 FOR I=0 TO 2:IF I=1 THEN GOSUB 100 ELSE PRINT "NO";I\n20 NEXT I:ON 0 GOSUB 100:PRINT "REST":ON 2 GOSUB 100,110,120:PRINT "END":END\n100 PRINT "SUB"\n110 RETURN\n120 PRINT "NEVER"'],
  'gosub': ['10 GOSUB 100:PRINT "B":GOSUB 100:GOTO 40\n20 PRINT "NEVER"\n40 N=5:GOSUB 200:PRINT F:END\n100 PRINT "A";:RETURN\n200 IF N=0 THEN F=1:RETURN\n210 N=N-1:GOSUB 200:N=N+1:F=F*N:RETURN'],
  'on': ['10 FOR I=0 TO 4:ON I GOSUB 100,200,300:PRINT I:NEXT I\n20 ON 2 GOTO 100,40\n30 PRINT "NO"\n40 ON 9 GOTO 100:PRINT "ON":END\n100 PRINT "A";:RETURN\n200 PRINT "B";:RETURN\n300 PRINT "C";:RETURN'],
  'arrays': ['10 DIM A(20),B(3,4),C$(5)\n20 FOR I=0 TO 20:A(I)=I*I:NEXT I\n30 FOR I=0 TO 3:FOR J=0 TO 4:B(I,J)=I*10+J:NEXT J,I\n40 FOR I=0 TO 5:C$(I)=CHR$(65+I):NEXT I\n50 PRINT A(20);A(A(3));B(3,4);B(0,4);B(3,0);C$(0);C$(5)\n60 FOR I=3 TO 0 STEP -1:PRINT B(I,I);A(I+B(0,1));:NEXT I'],
  'arrays without DIM': ['10 A(10)=5:B(10,10)=6:B(0,1)=7:B$(3)="X":PRINT A(10);A(9);B(10,10);B(0,1);B(1,0);B$(3);B$(4);"."\n20 A(3)=A(10)+A(A(0)):PRINT A(3)'],
  'strings': ['10 A$="HELLO":B$="WORLD":C$=A$+", "+B$+"!":PRINT C$;LEN(C$)\n20 PRINT LEFT$(C$,5);"/";MID$(C$,8,5);"/";MID$(C$,13,9);"/";LEFT$(C$,0);"/";LEFT$(C$,31);"/"\n30 FOR I=1 TO LEN(A$):PRINT MID$(A$,I,1);"-";:NEXT I:PRINT\n40 PRINT ASC("A");ASC(B$);ASC("");CHR$(72)+CHR$(73);LEN("")\n50 D$=C$:C$="":PRINT D$;C$;LEN(C$)'],
  'strings compared': ['10 A$="ABC":B$="ABD"\n20 PRINT A$<B$;A$>B$;A$=B$;A$<>B$;A$="ABC";A$<="ABC";"AB"<A$;LEFT$(A$,2)=LEFT$(B$,2)\n30 PRINT MID$(A$,3,1)<MID$(B$,3,1);A$+"D"="A"+"BCD";A$="";Z$=""'.replace('"AB"<A$', '(A$>"AB")')],
  'strings of 31': ['10 A$="":FOR I=1 TO 31:A$=A$+CHR$(64+I):NEXT I:PRINT A$;LEN(A$)\n20 B$=A$:A$=LEFT$(A$,30)+"*":PRINT B$:PRINT A$\n30 C$="0123456789012345678901234567890123456789":PRINT LEN(C$);C$'],
  'many strings': ['10 DIM A$(39):FOR I=0 TO 39:A$(I)=CHR$(65+I/2)+"-"+CHR$(97+I/2):NEXT I\n20 FOR I=39 TO 0 STEP -3:PRINT A$(I);" ";:NEXT I:PRINT'],
  'fractions': ['10 PRINT INT(5+.5);INT(7/2+.5);10*.5;1000*.4567;10*.05;7*.9999;INT(7-.5);.25*100;100*(.5*.5)\n15 PRINT 100*(.25+.5);100*(.9-.15)\n20 PRINT .5<.6;.5=.50;.9999>.9;.1<.01;30000*.5'],
  'random': ['10 FOR I=1 TO 40:PRINT INT(6*RND(1)+1);:NEXT I:PRINT\n20 FOR I=1 TO 300:A=INT(RND(1)*10):C(A)=C(A)+1:IF RND(1)<.25 THEN Q=Q+1\n30 NEXT I:FOR I=0 TO 9:PRINT C(I);:NEXT I:PRINT Q'],
  'data': ['10 READ A,B$,C:PRINT A;B$;C\n20 READ A$,B$:PRINT A$;B$\n30 RESTORE:READ Z:PRINT Z\n40 DATA 5, "TWO, 2",-3\n50 REM BETWEEN\n60 DATA HELLO\n70 DATA THE END\n80 FOR I=1 TO 4:READ X$:PRINT X$;"/";:NEXT I:PRINT:READ X$'],
  'input': ['10 INPUT A:INPUT "NAME";N$:INPUT B,C$,D\n20 PRINT A;N$;B;C$;D\n30 INPUT "MORE";X,Y:PRINT X;Y', ['5', 'ROBIN HOOD', '-7,"A, B",3*4', '1', '2']],
  'input, nothing': ['10 INPUT A$,B:PRINT A$;".";B', ['', '']],
  'input, small letters': ['10 INPUT A$,A:PRINT A$;A:INPUT B', ['abc,12', 'y']],
  'input, spaces': ['10 INPUT A,B:PRINT A;B', [' 12, 30']],
  'packing': ['10 forI=1to3:printi;:nexti:print"Small Letters"\n20 PRINT 1 2 3:ifi=4thenprint"ok"elseprint"no"\n30 rem Print is not done:print 5'],
  'order of lines': ['30 PRINT "C"\n10 PRINT "A"\n20 PRINT "X"\n20 PRINT "B"\n5 PRINT "START"\n40 PRINT "D"'],
  'error SN': ['10 PRINT "A"\n20 FOO=5'], 'error SN 2': ['10 X=(1+2'], 'error SN 3': ['10 X=5 6:X=5*'], 'error SN 4': ['10 A==5:PRINT A\n20 X=>5'], 'error SN 5': ['10 X=.12345'],
  'error UL': ['10 GOTO 50'], 'error UL 2': ['10 GOSUB 15\n20 PRINT 1'], 'error SI': ['10 DIM A(5):A(5)=1:PRINT A(5)\n20 A(6)=1'], 'error SI 2': ['10 DIM A(5):I=-1\n20 PRINT A(I)'],
  'error ZD': ['10 PRINT 5/0'], 'error RG': ['10 PRINT "X";\n20 RETURN'], 'error OD': ['10 READ A\n20 DATA 5\n30 READ A'],
  'error TM': ['10 A="X"'], 'error TM 2': ['10 A$=5'], 'error TM 3': ['10 X=RND(1)'], 'error TM 4': ['10 IF "A"=65 THEN PRINT 1'], 'error TM 5': ['10 PRINT .5'], 'error TM 6': ['10 X=5+"A"'], 'error TM 7': ['10 X=100*(.9+.9)'], 'error TM 8': ['10 PRINT 5;.5-3'],
  'error OM': ['10 A$="0123456789ABCDEF"\n20 A$=A$+A$'],
  'sieve': ['10 DIM F(200)\n20 FOR I=2 TO 200:IF F(I) THEN 40\n30 PRINT I;:FOR J=I TO 200 STEP I:F(J)=1:NEXT J\n40 NEXT I'],
  'sort': ['10 DIM A(30):FOR I=1 TO 30:A(I)=INT(RND(1)*1000):NEXT I\n20 FOR I=1 TO 29:FOR J=I+1 TO 30:IF A(J)<A(I) THEN T=A(I):A(I)=A(J):A(J)=T\n30 NEXT J,I:FOR I=1 TO 30:PRINT A(I);:NEXT I'],
  // over the edge of each page of text, and into the second pair of columns
  'long': [Array.from({ length: 150 }, (_, i) => `${i + 1} S=S+${i}:IF S=${i * 7} THEN PRINT S`).join('\n') + '\n200 PRINT S'],
  'many lines': [Array.from({ length: 250 }, (_, i) => `${i + 1} A=A+1`).join('\n') + '\n300 PRINT A'],
};
const programs = path.join(__dirname, '..', 'rom', 'basic', 'programs.json');
const cases = Object.entries(SMALL).map(([name, [text, answers]]) => ({ name, text, answers: answers || [] }));
if (fs.existsSync(programs)) for (const p of JSON.parse(fs.readFileSync(programs))) (p.test || []).forEach((answers, i) => cases.push({ name: `${p.name} ${i + 1}`, text: fs.readFileSync(path.join(path.dirname(programs), p.file), 'utf8'), answers, seed: 1000 * i + 7 }));
// David Ahl's games, two rounds of each. rom/basic/ahl/README.md says how these answers came about
const ahl = path.join(path.dirname(programs), 'ahl');
for (const { game, seed, answers } of JSON.parse(fs.readFileSync(path.join(ahl, 'answers.json')))) cases.push({ name: `ahl ${game} ${seed}`, text: fs.readFileSync(path.join(ahl, game + '.BAS'), 'latin1'), answers, seed });

// And expressions that nobody has thought of: whatever comes out of a random choice. Lines that the reference calls an error are left out
function nobodys(seed) {
  const start = seed, any = n => { seed = seed * 1103515245 + 12345 & 0x7fffffff; return (seed >> 8) % n; }, one = list => list[any(list.length)], pick = (...list) => one(list)();
  const RELATION = ['=', '<', '>', '<=', '>=', '<>'];
  const fraction = () => pick(() => '.' + any(10000), () => '.' + any(10), () => 'RND(1)', () => `(.${any(100)}*.${any(1000)})`);
  const number = d => d <= 0 ? pick(() => '' + any(10), () => '' + any(300), () => '' + any(32768), () => one(['A', 'B', 'C1', 'D', 'E9', 'L(1)', 'L(2)', 'M(1,2)', 'L(A)'])) :
    pick(() => number(d - 1) + one(['+', '-', '*', '/']) + number(d - 1), () => `(${number(d - 1)})`, () => `-(${number(d - 1)})`, () => `ABS(${number(d - 1)})`, () => number(d - 1) + one(RELATION) + number(d - 1),
      () => number(d - 1) + one([' AND ', ' OR ']) + number(d - 1), () => `LEN(${string(d - 1)})`, () => `ASC(${string(d - 1)})`, () => `(${string(d - 1)}${one(RELATION)}${string(d - 1)})`, () => `(${any(500)}*${fraction()})`,
      () => `INT(${any(900)}${one(['+', '-'])}${fraction()})`, () => `(${fraction()}${one(RELATION)}${fraction()})`);
  const string = d => d <= 0 ? one(['""', '"A"', '"AB"', '"HELLO"', '"ZZ TOP"', 'A$', 'B$', 'C1$', 'S$(1)', 'S$(2)']) :
    pick(() => string(d - 1) + '+' + string(0), () => `LEFT$(${string(d - 1)},${any(9)})`, () => `MID$(${string(d - 1)},${1 + any(7)},${any(6)})`, () => `CHR$(${33 + any(80)})`);
  let lines = ['10 A=5:B=-77:C1=1234:D=-20000:L(1)=3:L(2)=-8:L(5)=99:M(1,2)=17:A$="HELLO":B$="AB":S$(1)="ZZ"'];
  while (lines.length < 40) { const l = (lines.length + 1) * 10 + (any(3) ? ' X=' + number(1 + any(3)) + ':PRINT X' : ' X$=' + string(1 + any(2)) + ':PRINT X$'); if (l.length < 110) lines.push(l); }
  for (let bad; (bad = new Basic(undefined, start).load(lines.join('\n')).run().match(/\r\n\w\w (\d+)\r\n>$/));) lines = lines.filter(l => !l.startsWith(bad[1] + ' '));
  return { name: `nobody's expressions ${start}`, text: lines.join('\n'), answers: [], seed: start };
}
for (let i = 1; i <= 60; i++) cases.push(nobodys(i));

const setSeed = (m, seed) => { for (let i = 0; i < 4; i++) m.ram[i << 11 | 3] = seed >> 4 * i & 15; };

function onTheRom({ text, answers, seed = 1 }) {
  const s = new Session(), left = [...answers];
  s.load(text.replace(/\n/g, '\r'));
  if (s.text.trim().replace(/\W/g, '')) throw Error('it did not load: ' + JSON.stringify(s.text));
  setSeed(s.m, seed);
  s.type('\x07', 0); s.until('\r\n');
  const from = s.text.length, end = s.m.cycles + 150 * 1843200;
  let seen = from;
  for (;;) {
    for (let i = 0; i < 1000; i++) s.m.step();
    if (s.m.line.length) continue;
    const now = s.text.slice(from);
    if (s.text.length > seen && now.endsWith('? ')) {      // it may be a text with a ? in it: does it wait?
      const n = s.text.length; s.rest(20000); if (s.text.length !== n) continue;
      if (!left.length) return now;                                       // nobody answers any more, so this is the end of the test
      s.type(left.shift() + '\r', 3000); seen = s.text.length; continue;
    }
    if (now.endsWith('\r\n>') || now === '>') { const n = s.text.length; s.rest(20000); if (s.text.length === n) return now; }
    if (s.m.cycles > end) return now + ' ... and it goes on';
  }
}
function inTheReference({ text, answers, seed = 1 }) { const left = [...answers]; return new Basic(() => left.length ? left.shift() : null, seed).load(text).run(); }

// ---- the editor, and what is not a program: [what is typed, what has to be there at the end]
const say = (s, ...lines) => { for (const l of lines) s.type(l + '\r', 3000), s.rest(100000); };
const BY_HAND = {
  'edit: at once': s => { say(s, 'PRINT 2+3'); return s.text.endsWith('PRINT 2+3\r\n 5 \r\n>'); },
  'edit: backspace': s => { say(s, 'PRINT 77\b\b5\x7f6'); return s.text.endsWith('\r\n 6 \r\n>'); },
  'edit: Ctrl-E': s => { say(s, 'PRANT "ABC"'); s.type('PRI'); s.type('\x05', 20000); say(s, ''); return s.text.endsWith('PRINT "ABC"\r\nABC\r\n>'); },
  'edit: Ctrl-C lets go': s => { s.type('PRINT 5\x03'); say(s, 'PRINT 6'); return s.text.endsWith('PRINT 5\r\n>PRINT 6\r\n 6 \r\n>'); },
  'edit: lines come and go': s => { say(s, '20 PRINT 2', '10 PRINT 1', '30 PRINT 3', '20', '30 PRINT 4', '99', 'LIST'); return s.text.endsWith('LIST\r\n10 PRINT 1\r\n30 PRINT 4\r\n>'); },
  'edit: LIST': s => { say(s, '10 if a$="if"then print 5;:goto 10 else a=b and c', '20 for i=1 to 9 step 2:x=int(rnd(1)*6)', '30 DATA 1,"to"', 'LIST');
    return s.text.endsWith('10 IF A$="if" THEN PRINT 5;:GOTO 10 ELSE A=B AND C\r\n20 FOR I=1 TO 9 STEP 2:X=INT(RND(1)*6)\r\n30 DATA 1,"to"\r\n>'); },
  'edit: NEW': s => { say(s, '10 PRINT 1', 'NEW', 'LIST'); return s.text.endsWith('LIST\r\n>'); },
  'edit: 112 characters': s => { say(s, 'PRINT "' + 'X'.repeat(130)); return s.text.endsWith('X'.repeat(105) + '\r\n' + 'X'.repeat(105) + '\r\n>'); },
  'edit: a variable stays after RUN': s => { say(s, '10 A=7', 'RUN', 'PRINT A'); return s.text.endsWith(' 7 \r\n>'); },
  'keys: INKEY': s => { say(s, '10 K=INKEY(30):IF K=0 THEN 10', '20 PRINT K:GOTO 10', 'RUN'); for (const k of 'aZ 5') s.type(k, 50000); return s.text.endsWith('RUN\r\n 97 \r\n 90 \r\n 32 \r\n 53 \r\n'); },
  'keys: INKEY waits': s => { const t = s.m.cycles; say(s, 'PRINT INKEY(500)'); s.until(' 0 \r\n>', 2e6, 0); return s.m.cycles - t > 500 * 1843; },
  'keys: Ctrl-C': s => {                                // in four loops. A key may be lost, so it is pressed again, and not at regular times
    let most = 0;
    for (const loop of ['10 GOTO 10', '10 A=A+1:GOTO 10', '10 A=A*7/3+1:GOTO 10', '10 PRINT "X";:GOTO 10', '10 IF INKEY(20)=0 THEN 10']) {
      say(s, 'NEW', loop, 'RUN');
      for (let n = 1; ; n++) { const from = s.text.length; s.type('\x03', 100000 + n * 7919 % 50000); if (s.text.slice(from).includes('^C 10')) { most = Math.max(most, n); break; } if (n > 25) return false; }
    }
    return most;
  },
  'memory: too many lines': s => { s.load(Array.from({ length: 260 }, (_, i) => `${i + 1} A=1`).join('\r')); s.rest(400000); return s.text.endsWith('OM\r\n>'); },
  'memory: too much text': s => { s.load(Array.from({ length: 60 }, (_, i) => `${i + 1} PRINT "${'x'.repeat(70)}"`).join('\r')); s.rest(400000); return s.text.endsWith('OM\r\n>'); },
  'memory: too many strings': s => { say(s, '10 DIM A$(99):FOR I=0 TO 99:A$(I)="A":NEXT I', 'RUN'); s.rest(1e6); say(s, 'PRINT I'); return s.text.endsWith('OM 10\r\n>PRINT I\r\n 40 \r\n>'); },
  'memory: GOSUB without end': s => { say(s, '10 A=A+1:GOSUB 10', 'RUN'); s.rest(2e6); say(s, 'PRINT A>200'); return s.text.endsWith('OM 10\r\n>PRINT A>200\r\n-1 \r\n>'); },
  'memory: arrays': s => { say(s, 'DIM A(500),B(500):A(500)=5:B(500)=6:PRINT A(500);B(500)', 'DIM C(10)'); return s.text.endsWith(' 5  6 \r\n>DIM C(10)\r\n\r\nOM\r\n>'); },
  'read: a bad line': s => { s.load('10 PRINT 1\r20 PRINT 2\rNONSENSE\r30 PRINT 3'); s.rest(400000); say(s, 'LIST'); return s.text.endsWith('SN\r\n>LIST\r\n10 PRINT 1\r\n20 PRINT 2\r\n>'); },
  'read: CR LF': s => { s.load('10 PRINT 1\r\n20 PRINT 2\r\n'); s.rest(200000); say(s, 'RUN'); return s.text.endsWith('RUN\r\n 1 \r\n 2 \r\n>'); },
};
const wanted = process.argv[2] && process.argv[2] !== 'part' ? process.argv[2] : '';
const all = [...cases.map(c => ({ ...c, kind: 'program' })), ...Object.keys(BY_HAND).map(name => ({ name, kind: 'by hand' }))];
const queue = all.map((c, i) => i).filter(i => all[i].name.includes(wanted));

if (process.argv[2] === 'part') {
  process.on('message', i => {
    const c = all[i]; let wrong = null, note = '';
    const seen = t => t.replace(/[\0\x07]/g, '');           // without the characters that print nothing: some of Ahl's games have them
    try {
      if (c.kind === 'program') { const got = seen(onTheRom(c)), want = seen(inTheReference(c)); if (got !== want) { let k = 0; while (got[k] === want[k]) k++; wrong = `at character ${k}\n  the ROM:       ${JSON.stringify(got.slice(Math.max(0, k - 60), k + 60))}\n  the reference: ${JSON.stringify(want.slice(Math.max(0, k - 60), k + 60))}`; } }
      else { const s = new Session(); s.until('>'); const ok = BY_HAND[c.name](s); if (!ok) wrong = JSON.stringify(s.text.slice(-300)); else if (ok > 1) note = ` (at most ${ok} times)`; }
    } catch (e) { wrong = e.stack.slice(0, 600); }
    process.send({ i, wrong, note });
  });
  process.send({});
} else {
  let next = 0, bad = 0, done = 0; const t = Date.now();
  for (let n = Math.min(require('os').cpus().length, queue.length); n > 0; n--) {
    const child = fork(__filename, ['part']);
    child.on('message', m => {
      if (m.i !== undefined) { done++; if (m.wrong) { bad++; console.log(`WRONG  ${all[m.i].name}: ${m.wrong}`); } else if (m.note) console.log(all[m.i].name + m.note); }
      if (next < queue.length) child.send(queue[next++]); else child.disconnect();
      if (done === queue.length && m.i !== undefined) { console.log(`${done - bad} of ${done} are right, in ${((Date.now() - t) / 1000).toFixed(0)} s`); process.exitCode = bad ? 1 : 0; }
    });
  }
}
