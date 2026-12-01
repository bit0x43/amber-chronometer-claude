#!/bin/bash
# Copies both themes into ~/.claude/themes. Never touches settings.json,
# other themes, or the existing status line script.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$HOME/.claude/themes"
status=0
for theme in amber-chronometer.json amber-chronometer-soft.json; do
    dest="$HOME/.claude/themes/$theme"
    if [ -f "$dest" ] && ! cmp -s "$here/$theme" "$dest" && [ "${1:-}" != "--force" ]; then
        echo "$dest exists and differs. Re-run with --force to overwrite." >&2
        status=1
        continue
    fi
    cp "$here/$theme" "$dest"
    echo "Theme installed: $dest"
done
chmod +x "$here/statusline.sh"
echo "Status line: set statusLine.command in ~/.claude/settings.json to $here/statusline.sh"
echo "For the Soft colours, put AMBER_VARIANT=soft in front of that command."
exit "$status"
