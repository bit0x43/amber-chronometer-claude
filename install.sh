#!/bin/bash
# Copies the theme into ~/.claude/themes. Never touches settings.json,
# other themes, or the existing status line script.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
dest="$HOME/.claude/themes/amber-chronometer.json"
mkdir -p "$HOME/.claude/themes"
if [ -f "$dest" ] && ! cmp -s "$here/amber-chronometer.json" "$dest" && [ "${1:-}" != "--force" ]; then
    echo "$dest exists and differs. Re-run with --force to overwrite." >&2
    exit 1
fi
cp "$here/amber-chronometer.json" "$dest"
chmod +x "$here/statusline.sh"
echo "Theme installed: $dest"
echo "Status line: set statusLine.command in ~/.claude/settings.json to $here/statusline.sh"
