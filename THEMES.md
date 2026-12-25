# Make your own theme

A theme is one picture and five colours. The bars, control center, launcher, terminal, notifications, lock screen, window borders and Discord follow it.

## The quick way

```sh
moonware-theme new sunset ~/Pictures/sunset.jpg
moonware-theme set sunset
```

The name may have `a-z`, `0-9` and `-`, 24 characters at most. The colours are picked from the picture. That is a starting point, so expect to adjust them.

## Change the colours

Open `~/.config/moonware-themes/sunset/theme.json`:

```json
{
  "accent": "#f5c26e",
  "dim": "#40331d",
  "hot": "#fa5f99",
  "pop": "#f7e5c6",
  "night": "#14110a",
  "calm": false,
  "effect": "fog"
}
```

| Key | What it is for | Tip |
| --- | --- | --- |
| `accent` | Main colour: borders, active buttons, icons | Bright, it sits on near-black |
| `dim` | Quiet fills behind the accent | The accent, but very dark |
| `hot` | Second colour: highlights, the other end of the window border | Clearly different from the accent |
| `pop` | Small details | Light |
| `night` | Terminal background | Almost black, or text gets hard to read |
| `calm` | `true` turns off the glitches and swaps rain for petals | For quiet themes |
| `effect` | What moves on the empty desktop, see below | Optional. Without it: rain, or petals when `calm` |

Colours are always `#` and six digits. Red for warnings stays red in every theme.

Save, then run `moonware-theme set sunset` again. If the theme does not show up, `moonware-theme check` says what is wrong.

## Effects

Each built-in theme has its own. Your theme can use any of them, in your colours.

| `effect` | Comes from | What you see |
| --- | --- | --- |
| `rain` | Night City | Neon rain |
| `fog` | Pacifica | Fog banks drifting in, light on the water |
| `steam` | Kabuki | Steam rising from the street. Kabuki's signs also flicker more |
| `searchlights` | Dogtown | Three searchlights, and the rain |
| `sparks` | Watson | Welding sparks |
| `lanterns` | Westbrook | Paper lanterns floating up |
| `traffic` | City Center | Flying cars in lanes |
| `confetti` | Heywood | Slow confetti and fireflies |
| `smoke` | Santo Domingo | Smoke and embers |
| `dust` | Badlands | Wind, sand and a tumbleweed now and then |
| `stars` | Your themes only | Twinkling stars, and one falls now and then |
| `petals` | Shizuka | Falling petals |
| `none` | | Nothing moves. Glitches stay, `calm` turns those off |

On the built-in pictures the sparks sit on the cranes, the smoke comes out of the chimneys, and so on. On yours they start at the edges of the screen, because MoonWare does not know what is in your picture.

Effects need **Live rain** on (control center, Display), a charger and an empty workspace. That one switch turns off all of them.

## Do it by hand

Make a folder in `~/.config/moonware-themes` with two files:

```
~/.config/moonware-themes/sunset/
    wall.png      the picture, it must be a PNG. 2560 x 1440 or larger looks best
    theme.json    the five colours
```

To share a theme, send someone that folder. They put it in the same place.

## Hide or remove

| Command | What happens |
| --- | --- |
| `moonware-theme hide NAME` | Gone from the picker and the cycle, still installed |
| `moonware-theme show NAME` | Visible again |
| `moonware-theme remove NAME` | A built-in theme is deleted from the desktop, and the installer can bring it back. Your own theme goes to the trash. |

One theme always has to stay. Updates keep your own themes and what you have hidden. A normal update installs all built-in themes again, so use `hide`, or `--themes`, to keep one away.

## Good to know

- The login screen only knows the built-in themes. With your own theme it shows Night City.
- The flickering building signs are drawn for the built-in pictures, so your own themes do not have them. Effects and glitches work.
- Shizuka's moving moon reflection belongs to its picture. `calm` gives you the petals, not the moon.
- Super + Z only works while Shizuka is installed.
