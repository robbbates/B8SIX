# The SD card: two things that Fable's idea 5 was missing

Thinking only, 1 January 2027. No card has been tried. Robb has not decided whether he wants a card at all.

Idea 5 in [`fable-ideas.md`](fable-ideas.md): clock from segment bit B11, data in from TX, data out into the ALU's free pin (13). This is for the second hardware, which has three segment bits, B10 to B12.

**The terminal shows no garbage** (Robb asked whether a diode could do it). TX goes to the terminal through about 1k, and B10 goes to the terminal's side of it through a Schottky diode. With B10 on, the terminal's line is held high, whatever TX does. The card code stands in segments 1 and 3, where B10 is 1. `EMIT` has to be in an even segment. All other code can be anywhere, for TX rests high when nothing is printed.

**The select need not be tied to ground.** B12 is the select, through two resistors down to 3.3 V. Segments 1 and 3 have it low: there the card is talked to. Segments 5 and 7 have it high, with the same B11 between them: the clocks for start-up, and for getting back in step. In segments 0 to 3 the card is selected while other code runs, and B11 clocks it now and then, but its data input is high then, and it ignores that.

**Where the code goes:** a ROM bank of its own. RAM survives RESET, so that ROM bank can load a program, and after the toggles are moved and RESET is pressed, B8Script finds it there.

**Costs:** a socket, a 3.3 V regulator, a diode, about nine resistors, a ROM bank. **Recommended:** no card on the board, but a header with TX, B10, B11, B12, the ALU's pin 13, 5 V and ground.
