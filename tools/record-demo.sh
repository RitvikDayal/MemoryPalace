#!/bin/bash
# Records the README/site demo: the real one-line install in a fresh Ubuntu container, then doctor.
# Writes docs/assets/demo.cast (source) and docs/assets/demo.gif. Needs Docker; nothing is installed on this machine.
# Usage: tools/record-demo.sh [--branch NAME]   (default: main, the branch the one-liner downloads)
set -euo pipefail
BRANCH=main
case "${1:-}" in
  --branch) BRANCH=${2:?--branch needs a name} ;;
  "") ;;
  *) echo "usage: record-demo.sh [--branch NAME]" >&2; exit 2 ;;
esac
OUT="$(cd "$(dirname "$0")/.." && pwd)/docs/assets"
command -v docker > /dev/null || { echo "record-demo: needs Docker" >&2; exit 1; }

# Black, white and greys only: background, foreground, then the 16 ANSI colours.
THEME=0d0d0d,e6e6e6,1a1a1a,bdbdbd,d0d0d0,e6e6e6,bdbdbd,d0d0d0,bdbdbd,e6e6e6,4d4d4d,bdbdbd,d0d0d0,ffffff,bdbdbd,d0d0d0,bdbdbd,ffffff

TOOLS="$(cd "$(dirname "$0")" && pwd)"
docker run --rm -t -e LANG=C.UTF-8 -e TERM=xterm-256color -e BRANCH="$BRANCH" -e THEME="$THEME" -v "$OUT":/out -v "$TOOLS":/tools:ro ubuntu:24.04 bash -c '
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq asciinema curl ca-certificates > /dev/null
case "$(uname -m)" in aarch64|arm64) a=aarch64 ;; *) a=x86_64 ;; esac
curl -fsSL -o /usr/local/bin/agg "https://github.com/asciinema/agg/releases/download/v1.5.0/agg-$a-unknown-linux-gnu"
chmod +x /usr/local/bin/agg
cd /root
asciinema rec -q --overwrite --idle-time-limit 2 --cols 100 --rows 30 -c "bash /tools/demo-session.sh" /out/demo.cast
python3 /tools/trim-demo.py /out/demo.cast
agg --theme "$THEME" --idle-time-limit 5 --speed 2 --font-size 14 /out/demo.cast /out/demo.gif
'
ls -l "$OUT/demo.cast" "$OUT/demo.gif"
