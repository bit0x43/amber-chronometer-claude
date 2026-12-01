#!/bin/bash
# Amber Chronometer status line for Claude Code. Works with macOS /bin/bash 3.2.
#
#   (Orca hook output, passed through, if the Orca script exists)
#    AMB  <directory> ─┬ <branch> [?!+x]
#   <model> · CONTEXT ━━━━━━┄┄┄┄ 62% HIGH
#
# Flags: ? untracked   ! modified   + added/renamed   x deleted
export GIT_OPTIONAL_LOCKS=0
input="$(cat)"

# Orca's script runs first, with the caller's environment; its output stays on top.
orca="$HOME/.orca/agent-hooks/claude-statusline.sh"
orca_out=""
if [ -x "$orca" ]; then
    orca_out="$(printf '%s' "$input" | "$orca" 2>/dev/null)"
elif [ -f "$orca" ]; then
    orca_out="$(printf '%s' "$input" | bash "$orca" 2>/dev/null)"
fi

# ${#var} must count characters, not bytes.
unset LC_ALL
export LC_CTYPE=en_US.UTF-8

# One jq call, one value per line (empty lines keep their position).
jq_bin=/usr/bin/jq
[ -x "$jq_bin" ] || jq_bin=jq
cwd="" model="" used=""
{
    IFS= read -r cwd
    IFS= read -r model
    IFS= read -r used
} < <(printf '%s' "$input" | "$jq_bin" -r '
    def clean: if type == "string" then gsub("[[:cntrl:]]"; "") else "" end;
    ((.workspace.current_dir? // .cwd? // "") | clean),
    ((.model.display_name? // "") | clean),
    (first((.context_window.used_percentage? | tonumber? | . + 0.5 | floor
            | if . < 0 then 0 elif . > 100 then 100 else . end), ""))
' 2>/dev/null)
[ -n "$cwd" ] || cwd="$PWD"

# Width: Claude Code sets COLUMNS; keep 4 columns free for its own spacing.
cols="${COLUMNS:-80}"
case "$cols" in ''|*[!0-9]*) cols=80 ;; esac
max=$(( cols - 4 ))
[ "$max" -ge 4 ] || max=4

# Colours: 24-bit where advertised, 256-colour otherwise, none with NO_COLOR.
# AMBER_VARIANT=soft selects the softer palette.
R=$'\033[0m' B=$'\033[1m'
# >>> generated colours: edit palette/*.json, then run scripts/generate.py
case "${AMBER_VARIANT:-}" in
    soft)
        case "${COLORTERM:-}" in
            truecolor|24bit)
                AMBER=$'\033[38;2;214;154;85m' BRIGHT=$'\033[38;2;226;182;124m'
                CREAM=$'\033[38;2;226;213;187m' MUTED=$'\033[38;2;162;146;121m'
                RED=$'\033[38;2;207;125;104m' OLIVE=$'\033[38;2;164;171;122m'
                TRACK=$'\033[38;2;156;136;112m' BADGE=$'\033[48;2;214;154;85m\033[38;2;28;24;20m' ;;
            *)
                AMBER=$'\033[38;5;179m' BRIGHT=$'\033[38;5;180m'
                CREAM=$'\033[38;5;187m' MUTED=$'\033[38;5;137m'
                RED=$'\033[38;5;174m' OLIVE=$'\033[38;5;144m'
                TRACK=$'\033[38;5;101m' BADGE=$'\033[48;5;179m\033[38;5;234m' ;;
        esac ;;
    *)
        case "${COLORTERM:-}" in
            truecolor|24bit)
                AMBER=$'\033[38;2;255;158;44m' BRIGHT=$'\033[38;2;255;193;90m'
                CREAM=$'\033[38;2;242;223;182m' MUTED=$'\033[38;2;176;144;104m'
                RED=$'\033[38;2;229;72;47m' OLIVE=$'\033[38;2;169;182;101m'
                TRACK=$'\033[38;2;138;101;56m' BADGE=$'\033[48;2;255;158;44m\033[38;2;20;11;4m' ;;
            *)
                AMBER=$'\033[38;5;214m' BRIGHT=$'\033[38;5;215m'
                CREAM=$'\033[38;5;223m' MUTED=$'\033[38;5;137m'
                RED=$'\033[38;5;166m' OLIVE=$'\033[38;5;143m'
                TRACK=$'\033[38;5;95m' BADGE=$'\033[48;5;214m\033[38;5;232m' ;;
        esac ;;
esac
# <<< generated colours
if [ -n "${NO_COLOR:-}" ]; then
    R="" B="" AMBER="" BRIGHT="" CREAM="" MUTED="" RED="" OLIVE="" TRACK="" BADGE=""
fi

# Shorten $1 to at most $2 characters. $3 = "left" keeps the end, otherwise the start.
fit() {
    FIT="$1"
    [ "${#FIT}" -le "$2" ] && return
    if [ "$2" -le 1 ]; then FIT="…"
    elif [ "$3" = left ]; then FIT="…${1:$(( ${#1} - $2 + 1 ))}"
    else FIT="${1:0:$(( $2 - 1 ))}…"
    fi
}

# ---- line 1: badge, directory, git -----------------------------------------
case "$cwd" in
    "$HOME") dir="~" ;;
    "$HOME"/*) dir="~${cwd#"$HOME"}" ;;
    *) dir="$cwd" ;;
esac

branch="" flags=""
if git -C "$cwd" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    # A single status call gives branch, commit and flags.
    {
        IFS= read -r branch
        IFS= read -r flags
    } < <(git -C "$cwd" status --porcelain=v2 --branch 2>/dev/null | awk '
        $1 == "#" && $2 == "branch.oid"  { oid = $3 }
        $1 == "#" && $2 == "branch.head" { head = $3 }
        $1 == "?" { u = 1 }
        $1 == "1" || $1 == "2" || $1 == "u" {
            x = substr($2, 1, 1); y = substr($2, 2, 1)
            if (x == "M" || (y == "M" && (x == "." || x == "A"))) m = 1
            if (x == "A" || x == "R") a = 1
            if (x == "D" || (x == "." && y == "D")) d = 1
        }
        END {
            if (head == "(detached)") head = substr(oid, 1, 7)
            print head
            print (u ? "?" : "") (m ? "!" : "") (a ? "+" : "") (d ? "x" : "")
        }')
    # status fails inside .git itself; still name the branch there.
    [ -n "$branch" ] || branch="$(git -C "$cwd" symbolic-ref --short HEAD 2>/dev/null ||
                                  git -C "$cwd" rev-parse --short HEAD 2>/dev/null)"
fi

flagtxt=""
[ -n "$flags" ] && flagtxt=" [$flags]"
gitw=0
[ -n "$branch" ] && gitw=$(( 4 + ${#branch} + ${#flagtxt} ))   # " ─┬ " + name + flags

# When narrow: shorten the leading path first, then drop the badge, then cut names.
base="${dir##*/}"
[ -n "$base" ] || base="$dir"
badge=1
[ $(( 6 + ${#base} + 1 + gitw )) -le "$max" ] || badge=0
avail=$(( max - badge * 6 ))
if [ $(( ${#dir} + gitw )) -gt "$avail" ]; then
    room=$(( avail - gitw ))
    if [ "$room" -lt "${#base}" ]; then
        # Share the line: the directory keeps up to 40%, the branch gets the rest.
        room=$(( avail * 2 / 5 ))
        [ "${#base}" -lt "$room" ] && room=${#base}
        [ -n "$branch" ] || room=$avail
        fit "$base" "$room"; dir="$FIT"
    else
        fit "$dir" "$room" left; dir="$FIT"
    fi
    if [ -n "$branch" ]; then
        broom=$(( avail - ${#dir} - 4 - ${#flagtxt} ))
        if [ "$broom" -ge 2 ]; then
            fit "$branch" "$broom"; branch="$FIT"
        else
            branch=""
            [ $(( ${#dir} + ${#flagtxt} )) -le "$avail" ] || flagtxt=""
        fi
    else
        flagtxt=""
    fi
fi

line1=""
[ "$badge" -eq 1 ] && line1="${BADGE}${B} AMB ${R} "
line1="${line1}${CREAM}${dir}${R}"
if [ -n "$branch" ]; then
    line1="${line1} ${TRACK}─┬${R} ${BRIGHT}${branch}${R}"
fi
[ -n "$flagtxt" ] && line1="${line1}${AMBER}${flagtxt}${R}"

# ---- line 2: model and context bar ------------------------------------
# The context segment is left out until the first API response (null percentage).
pct="" bar_on="" bar_off="" state="" color=""
if [ -n "$used" ]; then
    pct="${used}%"
    if [ "$used" -ge 80 ]; then color="$RED"; state="FULL"
    elif [ "$used" -ge 50 ]; then color="$AMBER"; state="HIGH"
    else color="$OLIVE"; state="OK"
    fi
    filled=$(( (used + 5) / 10 ))
    for ((i = 0; i < 10; i++)); do
        if [ "$i" -lt "$filled" ]; then bar_on="${bar_on}━"; else bar_off="${bar_off}┄"; fi
    done
fi

show_label=0 show_state=0 show_bar=0 show_model=0
[ -n "$pct" ] && show_label=1 show_state=1 show_bar=1
[ -n "$model" ] && show_model=1

width2() {
    W=0
    [ "$show_model" -eq 1 ] && W=${#model}
    if [ -n "$pct" ]; then
        [ "$show_model" -eq 1 ] && W=$(( W + 3 ))          # " · "
        [ "$show_label" -eq 1 ] && W=$(( W + 8 ))          # "CONTEXT "
        [ "$show_bar" -eq 1 ] && W=$(( W + 11 ))           # bar + space
        W=$(( W + ${#pct} ))
        [ "$show_state" -eq 1 ] && W=$(( W + 1 + ${#state} ))
    fi
}
# Drop order when narrow: label, state word, model, bar. The percentage stays.
width2; [ "$W" -le "$max" ] || show_label=0
width2; [ "$W" -le "$max" ] || show_state=0
width2; [ "$W" -le "$max" ] || { [ -n "$pct" ] && show_model=0; }
width2; [ "$W" -le "$max" ] || show_bar=0
# A lone model name (no context data yet) is shortened instead.
if [ -z "$pct" ] && [ "$show_model" -eq 1 ]; then fit "$model" "$max"; model="$FIT"; fi

line2=""
[ "$show_model" -eq 1 ] && line2="${AMBER}${model}${R}"
if [ -n "$pct" ]; then
    [ "$show_model" -eq 1 ] && line2="${line2} ${TRACK}·${R} "
    [ "$show_label" -eq 1 ] && line2="${line2}${MUTED}CONTEXT${R} "
    [ "$show_bar" -eq 1 ] && line2="${line2}${color}${bar_on}${TRACK}${bar_off}${R} "
    line2="${line2}${color}${B}${pct}${R}"
    [ "$show_state" -eq 1 ] && line2="${line2} ${color}${state}${R}"
fi

[ -n "$orca_out" ] && printf '%s\n' "$orca_out"
printf '%s' "$line1"
[ -n "$line2" ] && printf '\n%s' "$line2"
exit 0
