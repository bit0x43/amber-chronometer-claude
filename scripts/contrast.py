#!/usr/bin/env python3
"""Contrast and saturation gate for the Soft variant. Python 3.9+, standard library only.

Reads palette/soft.json and the theme files generated from it. Exits 1 on any failure.
The classic variant is not gated.

    scripts/contrast.py          summary and failures
    scripts/contrast.py --table  every pair, as Markdown
"""
import colorsys
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MIN_RATIO = 4.5
LC_RANGE = (75.0, 85.0)
MAX_SATURATION = 60.0
# Owner-approved base colours above the saturation cap. Nothing else is exempt.
SATURATION_EXEMPT = ("#d69a55", "#e2b67c")

# Every key of the Claude Code theme belongs to exactly one of these groups.
TEXT_KEYS = """
claude claudeShimmer claudeBlue_FOR_SYSTEM_SPINNER claudeBlueShimmer_FOR_SYSTEM_SPINNER
briefLabelClaude briefLabelYou text inactive inactiveShimmer subtle background bashBorder
permission permissionShimmer suggestion remember skill planMode autoAccept autoAcceptShimmer
ide fastMode fastModeShimmer effortUltra success error warning warningShimmer merged
chromeYellow professionalBlue
""".split()
TEXT_PATTERN = re.compile(r"(_FOR_SUBAGENTS_ONLY$|^rainbow_)")
BACKGROUND_KEYS = """
clawd_background diffAdded diffRemoved diffAddedDimmed diffRemovedDimmed diffAddedWord
diffRemovedWord userMessageBackground userMessageBackgroundHover bashMessageBackgroundColor
memoryBackgroundColor composerSidebarBackground selectionBg
""".split()
# Borders, bars and art: reported, not gated.
DECORATIVE_KEYS = "clawd_body promptBorder promptBorderShimmer rate_limit_fill rate_limit_empty".split()


def channels(colour):
    return [int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5)]


def ratio(a, b):
    """WCAG 2 contrast ratio."""
    def luminance(colour):
        r, g, bl = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels(colour)]
        return 0.2126 * r + 0.7152 * g + 0.0722 * bl
    high, low = sorted((luminance(a), luminance(b)), reverse=True)
    return (high + 0.05) / (low + 0.05)


def apca(text, back):
    """APCA-W3 0.0.98G-4g lightness contrast. Negative for light text on dark."""
    def y(colour):
        r, g, b = [c ** 2.4 for c in channels(colour)]
        value = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b
        return value if value > 0.022 else value + (0.022 - value) ** 1.414
    yt, yb = y(text), y(back)
    if abs(yb - yt) < 0.0005:
        return 0.0
    if yb > yt:
        c = (yb ** 0.56 - yt ** 0.57) * 1.14
        return 0.0 if c < 0.1 else (c - 0.027) * 100
    c = (yb ** 0.65 - yt ** 0.62) * 1.14
    return 0.0 if c > -0.1 else (c + 0.027) * 100


def saturation(colour):
    return colorsys.rgb_to_hls(*channels(colour))[2] * 100


def xterm(index):
    """RGB of an xterm-256 index in the colour cube or the grey ramp."""
    if index >= 232:
        v = 8 + 10 * (index - 232)
        return "#%02x%02x%02x" % (v, v, v)
    steps = (0, 95, 135, 175, 215, 255)
    n = index - 16
    return "#%02x%02x%02x" % (steps[n // 36], steps[n // 6 % 6], steps[n % 6])


def main(args):
    for text, back, want in (("#888888", "#ffffff", 63.056), ("#ffffff", "#888888", -68.541)):
        if abs(apca(text, back) - want) > 0.01:
            sys.exit("APCA self-test failed: %s on %s gave %.3f" % (text, back, apca(text, back)))

    palette = json.loads((ROOT / "palette" / "soft.json").read_text(encoding="utf-8"))
    c, slug = palette["colors"], palette["slug"]
    theme = json.loads((ROOT / (slug + ".json")).read_text(encoding="utf-8"))["overrides"]
    ghostty_text = (ROOT / "ghostty" / slug).read_text(encoding="utf-8")
    failures, rows, decorative = [], [], []

    def check(where, fg_name, fg, bg_name, bg):
        value = ratio(fg, bg)
        rows.append((where, fg_name, fg, bg_name, bg, value))
        if value < MIN_RATIO:
            failures.append("%s: %s %s on %s %s is %.2f:1" % (where, fg_name, fg, bg_name, bg, value))

    # Base palette.
    for surface in ("bg", "sidebar", "card", "popover"):
        for role in ("text", "muted"):
            check("palette", role, c[role], surface, c[surface])
    check("palette", "primary-foreground", c["bg"], "primary", c["amber"])

    # Claude Code theme.
    text_keys = [k for k in theme if k in TEXT_KEYS or TEXT_PATTERN.search(k)]
    for key in theme:
        groups = (key in text_keys) + (key in BACKGROUND_KEYS) + (key in DECORATIVE_KEYS) + (key == "inverseText")
        if groups != 1:
            failures.append("claude: key %r must be classified exactly once in scripts/contrast.py" % key)
    for key in text_keys:
        check("claude", key, theme[key], "bg", c["bg"])
    on = {
        "userMessageBackground": "text inactive subtle briefLabelYou briefLabelClaude claude suggestion "
                                 "permission success error warning",
        "userMessageBackgroundHover": "text inactive briefLabelYou",
        "composerSidebarBackground": "text inactive subtle claude suggestion permission success error warning",
        "bashMessageBackgroundColor": "text inactive bashBorder",
        "memoryBackgroundColor": "text inactive remember",
        "selectionBg": "text",
        "diffAdded": "text", "diffRemoved": "text", "diffAddedDimmed": "text", "diffRemovedDimmed": "text",
        "diffAddedWord": "text", "diffRemovedWord": "text",
    }
    for back, keys in on.items():
        for key in keys.split():
            check("claude", key, theme[key], back, theme[back])
    check("claude", "subtle", theme["subtle"], "sidebar", c["sidebar"])
    for fill in "text claude permission success error warning remember bashBorder".split():
        check("claude", "inverseText", theme["inverseText"], fill, theme[fill])
    for key in DECORATIVE_KEYS:
        decorative.append(("claude " + key, theme[key], ratio(theme[key], c["bg"])))

    # Ghostty. ANSI 0 is the black used as a fill, so it is not gated as text.
    g = {k: v.lower() for k, v in re.findall(r"^([a-z-]+) = (#\w{6})$", ghostty_text, re.M)}
    ansi = {int(i): v.lower() for i, v in re.findall(r"^palette = (\d+)=(#\w{6})$", ghostty_text, re.M)}
    if len(g) != 6 or sorted(ansi) != list(range(16)):
        sys.exit("ghostty/%s: unexpected contents" % slug)
    check("ghostty", "foreground", g["foreground"], "background", g["background"])
    check("ghostty", "selection-foreground", g["selection-foreground"], "selection-background",
          g["selection-background"])
    check("ghostty", "cursor-text", g["cursor-text"], "cursor-color", g["cursor-color"])
    for i in range(1, 16):
        check("ghostty", "ansi %d" % i, ansi[i], "background", g["background"])
    decorative.append(("ghostty ansi 0", ansi[0], ratio(ansi[0], g["background"])))

    # Status line. The 256-colour pairs assume the Soft terminal background.
    indexed = {role: xterm(i) for role, i in palette["statusline_256"].items()}
    for role in ("amber", "amber_bright", "text", "muted", "red", "olive", "subtle"):
        check("statusline", role, c[role], "bg", c["bg"])
        check("statusline 256", role, indexed[role], "bg", c["bg"])
    check("statusline", "badge_text", c["bg"], "amber", c["amber"])
    check("statusline 256", "badge_text", indexed["badge_text"], "amber", indexed["amber"])

    lc = abs(apca(c["text"], c["bg"]))
    if not LC_RANGE[0] <= lc <= LC_RANGE[1]:
        failures.append("APCA foreground on background is Lc %.1f, outside %g-%g" % ((lc,) + LC_RANGE))

    used = set(c.values()) | set(indexed.values()) | set(theme.values())
    used |= set(g.values()) | set(ansi.values())
    exempt = []
    for colour in sorted(used):
        s = saturation(colour)
        if s <= MAX_SATURATION + 1e-6:
            continue
        if colour in SATURATION_EXEMPT:
            exempt.append("%s (%.2f%%)" % (colour, s))
        else:
            failures.append("saturation of %s is %.2f%%, above %g%%" % (colour, s, MAX_SATURATION))

    if "--table" in args:
        print("| area | text | background | WCAG 2 | APCA Lc |\n| --- | --- | --- | --- | --- |")
        for where, fg_name, fg, bg_name, bg, value in rows:
            print("| %s | %s `%s` | %s `%s` | %.2f | %.1f |"
                  % (where, fg_name, fg, bg_name, bg, value, abs(apca(fg, bg))))
        print("\nNot gated (decorative), ratio on the background:")
        for name, colour, value in decorative:
            print("- %s `%s` %.2f" % (name, colour, value))
        print()
    lowest = min(rows, key=lambda row: row[5])
    print("%d text pairs, lowest %.2f:1 (%s %s on %s), minimum %g:1"
          % (len(rows), lowest[5], lowest[0], lowest[1], lowest[3], MIN_RATIO))
    print("APCA foreground on background: Lc %.2f (allowed %g-%g)" % ((lc,) + LC_RANGE))
    others = max(saturation(x) for x in used if x not in SATURATION_EXEMPT)
    print("Highest saturation outside the exemptions: %.2f%% (cap %g%%)" % (others, MAX_SATURATION))
    print("Saturation exemptions (approved base colours): %s" % (", ".join(exempt) or "none used"))
    for failure in failures:
        print("FAIL " + failure, file=sys.stderr)
    if failures:
        sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[1:])
