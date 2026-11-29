#!/bin/bash
# Checks JSON files, shell syntax, and a status line smoke test.
set -eu
cd "$(dirname "$0")/.."
for f in *.json; do
    jq empty "$f"
done
for f in *.sh scripts/*.sh; do
    /bin/bash -n "$f"
done
run() { printf '%s' "$1" | NO_COLOR=1 COLUMNS=100 /bin/bash statusline.sh; }
for case in 42:OK 62:HIGH 84:FULL; do
    out="$(run "{\"model\":{\"display_name\":\"Test\"},\"context_window\":{\"used_percentage\":${case%:*}}}")"
    case "$out" in
        *"${case%:*}% ${case#*:}"*) ;;
        *) echo "status line: expected ${case}, got: $out" >&2; exit 1 ;;
    esac
done
run '{}' >/dev/null
run 'not json' >/dev/null
echo "All checks passed."
