# The twelve scripts of Christmas

Twelve small scenes for the Energy Editor: gifts, healing, a hug and happiness, instead of energy weapons.
Every power in them has no splat, no knockback, and costs 0.

![All twelve, in order from the top left](twelve_scripts.png)

| Script | File | What happens |
|---|---|---|
| A gift | `01_the_gift.txt` | Prompt throws a wrapped box; it opens in gold light, and Glaze jumps for joy. |
| Confetti | `02_confetti.txt` | Four colours of paper pop in the air and drift down over both of them. |
| The big hug | `03_the_big_hug.txt` | Glaze comes close, Prompt opens both arms, and warm rings close round the two of them. |
| Healing light | `04_healing_light.txt` | A soft green light comes down on Glaze; small lights rise, and Glaze shines. |
| Kind words | `05_kind_words.txt` | Small pink words wander over, one after another, and each lands as a little puff. |
| A heart of lights | `06_a_heart_of_lights.txt` | Fourteen pink lights rise together in the shape of a heart. |
| First snow | `07_first_snow.txt` | Six-pointed flakes open high up and the snow drifts down. |
| The star | `08_the_star.txt` | A gold star climbs slowly over them, then its light touches both. |
| The carol | `09_the_carol.txt` | They sing to each other: gold rings from one, green rings from the other. |
| Candle light | `10_candle_light.txt` | A small flame is carried across the dark, and its warmth spreads round Glaze. |
| A garland of friends | `11_a_garland_of_friends.txt` | One string of lights goes from friend to friend, and each one lights up. |
| Joy to everyone | `12_joy_to_everyone.txt` | Gifts, confetti and a heart, all at once, for everybody. |

## Play them

1. Open the Energy Editor and turn on Help > AI port.
2. In WSL: `christmas/play_all.sh` plays all twelve (about 75 seconds); `christmas/play_all.sh 6` plays one.
   Or ask your AI to send a file's text to `POST /run`.

## Good to know

- The healing is a look (green light, a glow, rising lights): the editor has no health to give back.
- The 22 powers of these scenes are in the editor's list from the start (`powers/`), so you can fire and change them without the scripts.
  A script makes its powers anew, over your unsaved changes to them. `put_away.txt`, sent the same way, takes all 22 out of the list
  until the editor starts again.
- Big hug, heart light, mending rings and warmth are short: fired with Space they glow round Prompt and do not reach Glaze.
- Space fires the picked power the usual way, and there Glaze still flinches at a hit. In the scenes the
  light lands on a second target in Glaze's place, so nobody flinches.
- A script may be started while another still plays: the old scene stops first.
