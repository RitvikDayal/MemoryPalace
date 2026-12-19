#!/bin/bash
# MemoryPalace one-line installer:
#   curl -fsSL https://raw.githubusercontent.com/RitvikDayal/MemoryPalace/main/install.sh | bash
# Pass options after "bash -s --", for example: ... | bash -s -- --profile full --with shell,statusline
set -euo pipefail

here=""
[ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ] && here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
if [ -n "$here" ] && [ -f "$here/skills/memory-palace/install.sh" ]; then
  exec bash "$here/skills/memory-palace/install.sh" "$@"
fi

ref=${MP_REF:-main}
src="${MP_STATE:-$HOME/.memory-palace}/src"
url="https://github.com/RitvikDayal/MemoryPalace/archive/${ref}.tar.gz"
echo "Downloading MemoryPalace ($ref)..."
tmp=$(mktemp -d)
curl -fsSL "$url" | tar -xz -C "$tmp"
# A dry run works from the temporary copy and leaves the installed one alone.
for arg in "$@"; do
  if [ "$arg" = --dry-run ]; then exec bash "$(echo "$tmp"/*/)skills/memory-palace/install.sh" "$@"; fi
done
# ~/.memory-palace/src is the installer's own download, replaced on every run; doctor.sh and uninstall.sh live there.
rm -rf "$src"
mkdir -p "$(dirname "$src")"
mv "$tmp"/*/ "$src"
rmdir "$tmp" 2>/dev/null || true
exec bash "$src/skills/memory-palace/install.sh" "$@"
