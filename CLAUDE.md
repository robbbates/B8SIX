# For a Claude session in this repository

B8SIX is Robb Bates's 4-bit computer on six chips, and B8S Lite is the program in its ROM. `README.md` says what is where, and how to make and check everything.

- **Six chips is the design.** PC, MAR, ALU, CTL, ROM, RAM. The oscillator and the reset chip don't count.
- Everything about it is in this repository. Do not leave a result only in a chat or on claude.ai.
- `simulator/index.html`, `rom/lite.bin`, `rom/lite.lst`, `gal/*.jed`, `kicad/` and the two pictures in `docs/` are made by programs. Change the source, and build again.
- `test/cases.json` is made from a clone of robbbates/B8Script by `test/make_cases.py`.
- The drawing code in `tools/build_kicad.py`, and `tools/gal.py`, are VMH11's.

How Robb works:

- He wants to understand everything. Write code plainly, comment the why, and explain a trick where it is used. "If you don't understand the code, you don't own it."
- Start from what is fundamentally needed, then show the choices with what each costs and gains. Say which you recommend, and leave the choice to him.
- A question is a question. Answer it. Do not build anything because of it.
- One thing at a time on hardware, and short replies.
- Be right before being nice. Say what was not tested.
- Say "ROM bank", not "bank" alone. Write "B8S", never "B8" alone.
- Run only the tests that prove the change.
