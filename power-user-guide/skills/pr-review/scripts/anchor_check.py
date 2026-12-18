"""Say whether each path:line at HEAD is inside the PR's diff hunks (only those lines can take an inline comment).
Usage, from the repo root: python3 anchor_check.py <base> <head> path:line [path:line ...]"""
import re, subprocess, sys

base, head = sys.argv[1], sys.argv[2]
for spec in sys.argv[3:]:
    path, line = spec.rsplit(":", 1)
    line = int(line)
    diff = subprocess.run(["git", "diff", "-U3", base, head, "--", path], capture_output=True, text=True).stdout
    hunks = re.findall(r"^@@ -\S+ \+(\d+)(?:,(\d+))? @@", diff, re.M)
    inside = any(int(s) <= line < int(s) + int(c or 1) for s, c in hunks)
    src = subprocess.run(["git", "show", f"{head}:{path}"], capture_output=True, text=True).stdout.split("\n")
    text = src[line - 1].strip()[:110] if line <= len(src) else "<past end of file>"
    print("IN " if inside else "OUT", spec, "|", text)
