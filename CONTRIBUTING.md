# Contributing

Fixes and new ideas are welcome. Open an issue first for larger changes.

1. Fork, branch, and make your change.
2. Run `./scripts/check.sh`.
3. Open a pull request. For visual changes, attach a screenshot of your own screen.

## Rules

- Original work only. Add no names, characters, logos, artwork, fonts, quotes or audio
  from films, shows, games or brands, in files, commit messages or screenshots.
- The status line must run on macOS `/bin/bash` 3.2 and stay fast.
- Keep the Claude Code and Ghostty colors consistent.

## Palette

Colors live in `palette/classic.json` and `palette/soft.json`. Do not edit the generated
files: `amber-chronometer*.json`, `ghostty/amber-chronometer*`, and the marked colour block
in `statusline.sh`.

1. Change a color in a palette file. Both files must have the same keys.
2. To change which color a theme entry uses, edit `palette/templates/` (the status line
   mapping is in `scripts/generate.py`).
3. Run `./scripts/generate.py`, then `./scripts/check.sh`.

| Role | Key | Classic | Soft |
| --- | --- | --- | --- |
| Background | `bg` | `#140B04` | `#1C1814` |
| Card / raised | `card` / `popover` | `#1F1208` / `#2B1A0B` | `#231E19` / `#2A241E` |
| Border (decorative only) | `border` | `#5C3A17` | `#433A30` |
| Amber / bright amber | `amber` / `amber_bright` | `#FF9E2C` / `#FFC15A` | `#D69A55` / `#E2B67C` |
| Cream text | `text` | `#F2DFB6` | `#E2D5BB` |
| Muted / comment | `muted` / `comment` | `#B09068` / `#98794F` | `#A29279` / `#9D8A72` |
| Red / olive | `red` / `olive` | `#E5482F` / `#A9B665` | `#CF7D68` / `#A4AB7A` |
| Teal / steel blue / rose | `teal` / `blue` / `rose` | `#5FA8A0` / `#6F93B5` / `#C9779A` | `#7FA79E` / `#869CB1` / `#B98A9B` |

`./scripts/contrast.py` gates the Soft variant (`--table` lists every pair): text at least
4.5:1 (WCAG 2), foreground on background between APCA Lc 75 and 85, and HSL saturation at
most 60%. The two approved base colors `#D69A55` and `#E2B67C` are the only saturation
exemptions. A new theme key must be classified in that script.

The sibling repository shares these palettes. If you change a color, say so in the pull
request so both can be updated.

## Ideas

- A light "ledger paper" variant
- An original animated clock companion
- Linux testing for the status line
