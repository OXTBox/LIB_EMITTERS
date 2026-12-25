# Scenes

Stick figures and their things act out a **cue sheet**: a plain text file, one cue a line. In the Energy
Editor it is the **SCENE** tab beside POWERS. The first scene is `meet_cute.scene.txt`: two people looking
at their phones bump into each other, swap phones by mistake, and find out who they are.

![The beats of Meet cute](meet_cute.png)

The columns are those of the `.seq` files of LIB_GAMES (`when | who | does | settings | what`):

```
when      | who          | does | settings                    | what
0         | PROMPT       | place| x=16; face=right            | from the left
with      | GLAZE        | place| x=624; face=left            | from the right
+0.5      | PROMPT,GLAZE | walk | to=300; dur=4; arms=phone   | half a second later
with +0.8 | PROMPT       | say  | text=ha!; dur=1.1           | while walking
```

**when:** `3.5` seconds from the start; `+0.5` after everything above has ended; `with` together with the
line above, `with +0.8` a bit after it. **what** is a note for people; the editor shows it at the bottom while the scene plays.

| Who | Does | Settings |
|---|---|---|
| a figure (`PROMPT,GLAZE`: both) | `place` | `x` (0 to 640), `face=left` or `right`, `pose`, `color`. First of all for every figure |
| | `walk` | `to`, `dur` or `speed`, `arms=` a pose for the arms and head, `face=keep` (walks backwards) |
| | `slide` | `to`, `dur`, `ease` |
| | `turn` | `face`; without it, the other way |
| | `pose` | `pose`, `dur`, `ease` |
| | `leap` | `to`, `height`, `dur`, `spin` (degrees; minus is backwards), `pose` in the air, `land` |
| | `bounce` | `low` = the pose at the bottom, `rate` a second, `amount` 0 to 1, `dur` |
| | `say` | `text`, `dur` |
| a thing (any name) | `hold` | `by`, `hand=front` or `back`, `color` |
| | `fall` | `to` = where it lands, `dur` |
| | `take` | `by`, `hand`, `dur` |
| `stage` | `title` | `text`, `dur` |
| | `fx` | `power` (any power of the editor), `at` = a figure, `middle` or an x, `up`, `to`, `toup`; `shape=heart; size=5` |
| | `wait` | `dur` |

`ease`: smooth (the usual), linear, in, out, over (too far and back), bounce. A text cannot hold `|` or `;`.

- **Poses** are ten angles in `poses.txt`. In the tab: click one, move its sliders, and the first figure shows it.
- **Saves** go to Documents/Data/Emitters/Scenes (scenes and poses); yours win over the shipped ones.
- `*.power.txt` here are powers the scenes use. They are there only while the SCENE tab is open.
- The code is `livecode/lib_scene.livecodescript` (prefix `Act.`): everything is worked out from the time alone, so
  stopping, one frame and dragging through a scene work. Effects (`fx`) start only while it plays.
