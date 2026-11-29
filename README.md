# Amber Chronometer for Claude Code

A retro amber-CRT theme and status line for [Claude Code](https://code.claude.com): warm
phosphor on dark brown, cream text and brass accents.

Using Orca? See [amber-chronometer-orca](https://github.com/bit0x43/amber-chronometer-orca).

     AMB  ~/Code/my-project ─┬ main [?!]
    Opus 5.5 · CONTEXT ━━━━━━┄┄┄┄ 62% HIGH

## What is inside

| Path | What it is |
| --- | --- |
| `amber-chronometer.json` | Claude Code theme |
| `statusline.sh` | Claude Code status line |
| `ghostty/amber-chronometer` | Ghostty terminal colors |

## Install

```sh
git clone https://github.com/bit0x43/amber-chronometer-claude.git
cd amber-chronometer-claude
```

### Claude Code

```sh
./install.sh
```

Run `/theme` and pick **Amber Chronometer**. For the status line, add this to
`~/.claude/settings.json`, using the full path of your clone:

```json
"statusLine": { "type": "command", "command": "/path/to/amber-chronometer-claude/statusline.sh" }
```

To revert, pick your previous theme in `/theme` and restore your previous `statusLine`.

### Ghostty

Add `theme = /path/to/amber-chronometer-claude/ghostty/amber-chronometer` to your Ghostty config.
Claude Code themes do not set the terminal background, so use this, the Orca theme, or set the background to `#140B04` yourself.

## Status line

- Needs `bash` (3.2 or later), `jq`, `git` and `awk`. Developed on macOS.
- Flags: `?` untracked, `!` modified, `+` added or renamed, `x` deleted.
- Context: below 50% `OK`, from 50% `HIGH`, from 80% `FULL`.
- Narrow terminals shorten the path, then drop the badge, labels and bar.
- `NO_COLOR` works. Double-width characters (CJK, emoji) in paths can overflow.
- If `~/.orca/agent-hooks/claude-statusline.sh` exists, it runs first with the same
  input and its output is shown above the status line.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
