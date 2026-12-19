#!/bin/bash
# The session tools/record-demo.sh records inside the container: the real one-liner, then doctor.
cmd="curl -fsSL https://raw.githubusercontent.com/RitvikDayal/MemoryPalace/${BRANCH:-main}/install.sh | bash -s -- --profile core --name You --timezone UTC --yes"
printf '$ %s\n' "$cmd"; sleep 1
eval "$cmd"
export PATH="$HOME/.local/bin:$PATH"
# shellcheck disable=SC1091
[ -s "$HOME/.nvm/nvm.sh" ] && . "$HOME/.nvm/nvm.sh"
printf '\n$ bash ~/.memory-palace/src/skills/memory-palace/doctor.sh\n'; sleep 1
bash "$HOME/.memory-palace/src/skills/memory-palace/doctor.sh" || true
printf '\nMemoryPalace by Ritvik Dayal - github.com/RitvikDayal/MemoryPalace\n'; sleep 3
