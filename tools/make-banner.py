#!/usr/bin/env python3
"""Writes skills/memory-palace/banner.txt, the installer's midnight-palace banner.

The template stores 256-colour codes as {N}, bold as {b} and reset as {0};
mp_banner in lib/common.sh turns them into escape sequences. Edit the drawing
here and re-run: python3 tools/make-banner.py
"""
import os

W, C = 66, 32
XS = [C - 22, C - 11, C, C + 11, C + 22]
LABELS = ["skills", "reviews", "you", "notes", "rules"]
ROOF = [230, 229, 228, 221, 220, 214, 214]  # gold, pale at the apex to deep at the eaves

ch = [[" "] * W for _ in range(22)]
col = [[0] * W for _ in range(22)]
bold = [[False] * W for _ in range(22)]


def put(x, y, text, colour, b=False):
    for i, c in enumerate(text):
        ch[y][x + i], col[y][x + i], bold[y][x + i] = c, colour, b


def centre(y, text, colour, x=C, b=False):
    put(x - len(text) // 2, y, text, colour, b)


for x, y, s in [(3, 0, "✦"), (12, 2, "·"), (21, 0, "˙"), (44, 2, "✦"), (58, 0, "·"), (62, 2, "˙"),
                (7, 3, "·"), (30, 0, "·"), (50, 3, "·"), (38, 1, "˙"), (16, 1, "·")]:
    put(x, y, s, 195 if s == "✦" else 60)
put(54, 1, "☾", 230)

y = 3
centre(y, "◆", 229)
for i in range(6):
    h, r = 2 + 5 * i, y + 1 + i
    put(C - h - 1, r, "▟", ROOF[i]); put(C + h + 1, r, "▙", ROOF[i])
    put(C - h, r, "█" * (2 * h + 1), ROOF[i])
centre(y + 3, "  M E M O R Y  ", 15, b=True)
centre(y + 4, "  P A L A C E  ", 15, b=True)
y += 7
centre(y, "▀" * 61, 178)
centre(y + 1, " ".join(["▪"] * 30), 229)
y += 2
for x in XS:
    put(x - 1, y, "▄█▄", 220)
for r in range(1, 5):
    for x in XS:
        put(x - 1, y + r, "▐", 255); put(x, y + r, "█", 252); put(x + 1, y + r, "▌", 246)
for x in XS[:-1]:  # lit doorways between the columns
    put(x + 4, y + 2, "▄▄▄", 214)
    for r in (3, 4):
        put(x + 4, y + r, "███", 208 if r == 4 else 214)
y += 5
centre(y, "▄" * 57, 172)
centre(y + 1, "▀" * 61, 136)
for x, w in zip(XS, LABELS):
    centre(y + 2, w, 123, x)
y += 4
put(5, y, "Infinite memory for your Claude Code.", 15, True)
put(45, y, "by Ritvik Dayal", 244)

lines = []
for row in range(y + 1):
    out, cur = [], None
    for x in range(W):
        c = ch[row][x]
        if c != " " and (col[row][x], bold[row][x]) != cur:
            out.append("{0}" if cur and cur[1] and not bold[row][x] else "")
            out.append(("{b}" if bold[row][x] else "") + "{%d}" % col[row][x])
            cur = (col[row][x], bold[row][x])
        out.append(c)
    text = "".join(out).rstrip()
    lines.append(text + ("{0}" if cur else ""))

path = os.path.join(os.path.dirname(__file__), "..", "skills", "memory-palace", "banner.txt")
with open(path, "w", encoding="utf-8") as f:
    f.write("\n" + "\n".join(lines) + "\n\n")
