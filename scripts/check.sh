#!/bin/bash
# Checks JSON files, shell syntax, generated files, Soft contrast, and a status line smoke test.
set -eu
cd "$(dirname "$0")/.."
for f in *.json palette/*.json; do
    jq empty "$f"
done
for f in *.sh scripts/*.sh; do
    /bin/bash -n "$f"
done
python3 scripts/generate.py --check
python3 scripts/contrast.py
run() { printf '%s' "$1" | NO_COLOR=1 COLUMNS=100 /bin/bash statusline.sh; }
for case in 42:OK 62:HIGH 84:FULL; do
    out="$(run "{\"model\":{\"display_name\":\"Test\"},\"context_window\":{\"used_percentage\":${case%:*}}}")"
    case "$out" in
        *"${case%:*}% ${case#*:}"*) ;;
        *) echo "status line: expected ${case}, got: $out" >&2; exit 1 ;;
    esac
done
# AMBER_VARIANT=soft switches the colours; unset keeps the classic ones.
colour() { printf '%s' '{"model":{"display_name":"Test"}}' |
    env -u NO_COLOR COLORTERM=truecolor AMBER_VARIANT="$1" /bin/bash statusline.sh; }
case "$(colour '')" in *"38;2;255;158;44m"*) ;; *) echo "status line: classic colours missing" >&2; exit 1 ;; esac
case "$(colour soft)" in *"38;2;214;154;85m"*) ;; *) echo "status line: soft colours missing" >&2; exit 1 ;; esac
run '{}' >/dev/null
run 'not json' >/dev/null
echo "All checks passed."
