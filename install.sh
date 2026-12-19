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
rm -rf "$src"
mkdir -p "$(dirname "$src")"
mv "$tmp"/*/ "$src"
rmdir "$tmp" 2>/dev/null || true
exec bash "$src/skills/memory-palace/install.sh" "$@"
