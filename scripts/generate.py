#!/usr/bin/env python3
"""Builds the theme files from palette/*.json. Python 3.9+, standard library only.

    scripts/generate.py          write the theme files and the status line colours
    scripts/generate.py --check  fail if a committed file differs from the palette
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VARIANTS = ("classic", "soft")
BEGIN = "# >>> generated colours: edit palette/*.json, then run scripts/generate.py\n"
END = "# <<< generated colours\n"

# Status line shell variable -> palette role.
STATUS_ROLES = (
    ("AMBER", "amber"),
    ("BRIGHT", "amber_bright"),
    ("CREAM", "text"),
    ("MUTED", "muted"),
    ("RED", "red"),
    ("OLIVE", "olive"),
    ("TRACK", "subtle"),
)
# The badge is badge_text on amber. Its truecolor text is the background colour;
# the 256-colour palettes name their own index for it.


def load():
    palettes = {}
    for variant in VARIANTS:
        path = ROOT / "palette" / (variant + ".json")
        palettes[variant] = json.loads(path.read_text(encoding="utf-8"))
    first = palettes[VARIANTS[0]]
    for variant, palette in palettes.items():
        for section in ("colors", "statusline_256"):
            odd = set(first[section]) ^ set(palette[section])
            if odd:
                sys.exit("palette/%s.json: %s keys differ: %s" % (variant, section, ", ".join(sorted(odd))))
        for name, value in palette["colors"].items():
            if not re.fullmatch(r"#[0-9a-f]{6}", value):
                sys.exit("palette/%s.json: %s must be lowercase #rrggbb, got %r" % (variant, name, value))
    return palettes


def render(template, palette, upper):
    def value(match):
        key = match.group(1)
        if key == "@name":
            return palette["name"]
        if key not in palette["colors"]:
            sys.exit("%s: unknown colour %r" % (template, key))
        colour = palette["colors"][key]
        return colour.upper() if upper else colour

    text = (ROOT / "palette" / "templates" / template).read_bytes().decode("utf-8")
    return re.sub(r"\{\{(@?\w+)\}\}", value, text)


def rgb(colour):
    return ";".join(str(int(colour[i:i + 2], 16)) for i in (1, 3, 5))


def status_colours(palette, truecolor, indent):
    colours, indexed = palette["colors"], palette["statusline_256"]

    def code(layer, role):
        if truecolor:
            return "%d;2;%s" % (layer, rgb(colours["bg" if role == "badge_text" else role]))
        return "%d;5;%d" % (layer, indexed[role])

    words = ["%s=$'\\033[%sm'" % (name, code(38, role)) for name, role in STATUS_ROLES]
    words.append("BADGE=$'\\033[%sm\\033[%sm'" % (code(48, "amber"), code(38, "badge_text")))
    return "".join(indent + " ".join(words[i:i + 2]) + "\n" for i in range(0, len(words), 2))


def status_case(palette, indent):
    inner = indent + "    "
    return (
        indent + 'case "${COLORTERM:-}" in\n'
        + inner + "truecolor|24bit)\n"
        + status_colours(palette, True, inner + "    ").rstrip("\n") + " ;;\n"
        + inner + "*)\n"
        + status_colours(palette, False, inner + "    ").rstrip("\n") + " ;;\n"
        + indent + "esac"
    )


def status_line(palettes):
    path = ROOT / "statusline.sh"
    text = path.read_bytes().decode("utf-8")
    if text.count(BEGIN) != 1 or text.count(END) != 1:
        sys.exit("statusline.sh: expected exactly one generated colours block")
    head, rest = text.split(BEGIN)
    tail = rest.split(END)[1]
    block = (
        'case "${AMBER_VARIANT:-}" in\n'
        "    soft)\n"
        + status_case(palettes["soft"], " " * 8) + " ;;\n"
        "    *)\n"
        + status_case(palettes["classic"], " " * 8) + " ;;\n"
        "esac\n"
    )
    return head + BEGIN + block + END + tail


def outputs():
    palettes = load()
    files = {}
    for palette in palettes.values():
        slug = palette["slug"]
        files[slug + ".json"] = render("claude.json.in", palette, upper=False)
        files["ghostty/" + slug] = render("ghostty.in", palette, upper=True)
    files["statusline.sh"] = status_line(palettes)
    return files


def main(args):
    if args not in ([], ["--check"]):
        sys.exit("usage: generate.py [--check]")
    stale = []
    for name, text in outputs().items():
        path, data = ROOT / name, text.encode("utf-8")
        if path.exists() and path.read_bytes() == data:
            continue
        stale.append(name)
        if not args:
            path.write_bytes(data)
            print("wrote " + name)
    if args and stale:
        sys.exit("Out of date, run scripts/generate.py: " + ", ".join(stale))


if __name__ == "__main__":
    main(sys.argv[1:])
