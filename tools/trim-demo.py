#!/usr/bin/env python3
"""Sets the pace in a demo.cast, in place: python3 tools/trim-demo.py demo.cast

Every line of output stays. Only time changes: download counters that redraw one line
move fast, so a slow connection does not make a long demo, and the banner stays long enough to read.
"""
import json
import sys

PAUSE, COUNTER = 2.0, 0.05  # longest wait, in seconds, before new output and before a counter redraw
BANNER = 5.0  # wait after the banner; the GIF plays at double speed

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    header, *events = f.read().splitlines()
now = last = 0.0
banner = False
out = [header]
for at, kind, text in map(json.loads, events):
    counter = "\r" in text.replace("\r\n", "")
    now += BANNER if banner else min(at - last, COUNTER if counter else PAUSE)
    last, banner = at, "by Ritvik Dayal" in text
    out.append(json.dumps([round(now, 6), kind, text], ensure_ascii=False))
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(out) + "\n")
