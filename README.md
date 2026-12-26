# LIB_EMITTERS

The Energy Editor, where you make and tune energy weapons drawn as lines (lightning, fire, plasma, sound), and SPELL SPLAT, a duel that uses them (0.9, early access).

![The Energy Editor: chain lightning hits the dummy, with the sliders on the right](screens/energy_editor.png)

**You need:** an xTalk IDE such as OXT-Beyond, and [LIB_POWERBAR](https://github.com/OXTBox/LIB_POWERBAR) in the same folder as this repo. Optional: [LIB_DATA](https://github.com/OXTBox/LIB_DATA) beside them, to keep your own powers in Documents; [LIB_ig3d](https://github.com/OXTBox/LIB_ig3d) for the console (F4); [LIB_MCP](https://github.com/OXTBox/LIB_MCP) for Help > AI port. No 3D engine needed.

**Start it:**

**Players**
1. Get the two parts side by side (from zips, take `-main` off the folder names):
   ```
   git clone https://github.com/OXTBox/LIB_EMITTERS
   git clone https://github.com/OXTBox/LIB_POWERBAR
   ```
2. In the IDE, File > Open Stack > `LIB_EMITTERS/energy_editor.livecodescript`. It builds its own window.
3. Space fires, 1-9 picks a power, H shows the keys, and the **DUEL** button starts SPELL SPLAT.

**Developers**
1. Get and open it as above: every slider is a number in the plain text files in `powers/`.
2. Read the top of `livecode/lib_emitters.livecodescript`: it is the library the editor draws with, and it needs no 3D engine.
3. Load it in your own script with `start using stack "C:/you/LIB_EMITTERS/livecode/lib_emitters.livecodescript"`; `energy_editor.livecodescript` shows how to use it.

**Ask or report:** [Issues](https://github.com/OXTBox/LIB_EMITTERS/issues) for bugs, [Discussions](https://github.com/orgs/OXTBox/discussions) for questions.

---

## More about this project

Energy weapons drawn as vector lines made of math: lightning, fire, plasma, photon, sound and
heat, built as **element x form** (fire + ball = fire ball). A library, an editor stack to tune
the powers around two stick figures, and (later) a cute food-fight duel for PROMPT & GLAZE.
The plan, with every element, form, parameter limit and function: `PLAN.md`.

Plain LiveCode graphics on a card: not Vibecode3D (Engine 1), not xRay (Engine 2). The math
layer has no objects in it, so both engines can use it later.

## Open the editor

Open `energy_editor.livecodescript` in OXT-Beyond or LiveCode 9.6.3 (it is a script-only stack;
it builds its own window). Space fires the selected power at the GLAZE dummy, 1-9 picks a
power, H shows the keys. Its About card says the rest.

- **Console:** F4 or View > Console. `Power.` and Tab lists the calls (`powers/console_words.txt`); Return runs the line inside the editor.
- **AI port:** Help > AI port lets an AI on this computer use the editor, on port 8773. Off until you turn it on; while it is on, a program
  with the password in its token file can run any script. Help > Copy how to connect gives the text for your AI.

## Files

| File | What |
|---|---|
| `energy_editor.livecodescript` | the editor stack |
| `livecode/lib_emitters.livecodescript` | the library: math (`Emit.*`, `Sphere.*`, `Fig.*`), data (`Power.*`), effects (`Emit.Fire/Step/Hits`), drawing (`Draw.*`) |
| `livecode/lib_scene.livecodescript`, `scenes/` | the SCENE tab: figures act out a cue sheet, with poses as numbers (`scenes/README.md`) |
| `powers/params.tsv` | every parameter: tab, kind, limits, default, label (the editor's rows come from it) |
| `powers/elements.txt`, `powers/forms.txt` | the defaults of the 7 elements and 9 forms |
| `powers/console_words.txt` | the calls the console offers, with their meaning (also for an AI) |
| `powers/*.power.txt` | the 40 shipped powers: 18 to fight with, and the 22 gentle ones of the Christmas scenes (the user's own go to Documents/Data/Emitters/Powers) |
| `tests/run_tests.py` | tests without LiveCode: the library runs in xtalk_py's interpreter |

## Status (22 Nov 2026, night)

- Seen working in OXT-Beyond 0.2.7: the editor (every power fired, worst frame 9 ms) and the
  SPELL SPLAT duel (DUEL button; bots, rounds, banter; 29-46 fps).
- Library tests: 59 of 59 in xtalk_py (`python3 -I tests/run_tests.py`).
- Not yet tried by a person: playing PROMPT yourself in the duel. See `NEXT.md`.

| More files | What |
|---|---|
| `livecode/lib_duel.livecodescript` | SPELL SPLAT: the duel on the Duel card |
| `powers/duel_banter.txt` | the duel's lines (who, moment, line) |

Licence: GPL-3.0.
