# Amber Chronometer for Claude Code

A retro amber-CRT theme and status line for [Claude Code](https://code.claude.com): warm
phosphor on dark brown, cream text and brass accents.

It comes in two variants:

- **Amber Chronometer**: the original, bright amber on a near-black brown (`#140B04`).
- **Amber Chronometer Soft**: the same hues with less saturation and gentler contrast on a
  lighter brown (`#1C1814`), for long sessions.

Using Orca? See [amber-chronometer-orca](https://github.com/bit0x43/amber-chronometer-orca).

     AMB  ~/Code/my-project ─┬ main [?!]
    Opus 5.5 · CONTEXT ━━━━━━┄┄┄┄ 62% HIGH

## What is inside

| Path | What it is |
| --- | --- |
| `amber-chronometer.json`, `amber-chronometer-soft.json` | Claude Code themes |
| `statusline.sh` | Claude Code status line, both variants |
| `ghostty/amber-chronometer`, `ghostty/amber-chronometer-soft` | Ghostty terminal colors |
| `palette/` | The colors of each variant and the file templates |
| `scripts/` | Generator and checks |

## Install

```sh
git clone https://github.com/bit0x43/amber-chronometer-claude.git
cd amber-chronometer-claude
```

### Claude Code

```sh
./install.sh
```

This copies both themes into `~/.claude/themes`. A theme file there that differs from this
one is left alone unless you run `./install.sh --force`.

Run `/theme` and pick **Amber Chronometer** or **Amber Chronometer Soft**. For the status line, add this to
`~/.claude/settings.json`, using the full path of your clone:

```json
"statusLine": { "type": "command", "command": "/path/to/amber-chronometer-claude/statusline.sh" }
```

The status line uses the original colors. For the Soft ones, set `AMBER_VARIANT=soft`:

```json
"statusLine": { "type": "command", "command": "AMBER_VARIANT=soft /path/to/amber-chronometer-claude/statusline.sh" }
```

Choosing a theme in `/theme` does not change the status line colors.

To revert, pick your previous theme in `/theme` and restore your previous `statusLine`.

### Ghostty

Add `theme = /path/to/amber-chronometer-claude/ghostty/amber-chronometer` to your Ghostty config.
For Soft, use `ghostty/amber-chronometer-soft` instead.
Claude Code themes do not set the terminal background, so use this, the matching Orca theme, or set the background yourself:
`#140B04` for the original, `#1C1814` for Soft.

## Status line

- Needs `bash` (3.2 or later), `jq`, `git` and `awk`. Developed on macOS.
- Flags: `?` untracked, `!` modified, `+` added or renamed, `x` deleted.
- Context: below 50% `OK`, from 50% `HIGH`, from 80% `FULL`.
- Narrow terminals shorten the path, then drop the badge, labels and bar.
- `NO_COLOR` works. Double-width characters (CJK, emoji) in paths can overflow.
- If `~/.orca/agent-hooks/claude-statusline.sh` exists, it runs first with the same
  input and its output is shown above the status line.

## Changing colors

The theme files and the status line colors are generated. Edit `palette/classic.json` or
`palette/soft.json`, then run (Python 3.9 or later, no packages):

```sh
./scripts/generate.py
./scripts/check.sh
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
