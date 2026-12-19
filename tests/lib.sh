# Test helpers: each test runs in a throwaway HOME with fake system commands first on PATH.
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
K="$REPO/skills/memory-palace"
ORIG_PATH=${ORIG_PATH:-$PATH}

sandbox() {
  SANDBOX=$(mktemp -d "${TMPDIR:-/tmp}/mp-test.XXXXXX")
  export HOME="$SANDBOX/home"
  mkdir -p "$HOME" "$SANDBOX/bin"
  export MP_STUB_LOG="$SANDBOX/stub.log"
  : > "$MP_STUB_LOG"
  local c
  for c in brew apt-get dnf sudo claude npx curl xcode-select chsh fc-cache open gh; do stub "$c"; done
  export PATH="$SANDBOX/bin:$ORIG_PATH"
  unset CLAUDE_CONFIG_DIR MP_STATE MP_RUN_ID MP_KIT
  export MP_DRY_RUN=0 MP_YES=1 MP_NO_TTY=1
}

# stub NAME [BODY]: a fake command that logs "NAME args" to $MP_STUB_LOG, then runs BODY.
stub() {
  {
    echo '#!/bin/bash'
    echo "echo \"$1 \$*\" >> \"\$MP_STUB_LOG\""
    printf '%s\n' "${2:-exit 0}"
  } > "$SANDBOX/bin/$1"
  chmod +x "$SANDBOX/bin/$1"
}

fail() { echo "FAIL: $*" >&2; exit 1; }
assert_eq() { [ "$1" = "$2" ] || fail "${3:-values differ}: expected [$2], got [$1]"; }
assert_file() { [ -e "$1" ] || fail "missing file: $1"; }
assert_no_file() { [ ! -e "$1" ] || fail "unexpected file: $1"; }
assert_contains() { grep -qF -- "$2" "$1" 2>/dev/null || fail "$1 does not contain [$2]"; }
assert_not_contains() { ! grep -qF -- "$2" "$1" 2>/dev/null || fail "$1 contains [$2]"; }
count_lines() { if [ -f "$1" ]; then grep -c -- "${2:-}" "$1" || true; else echo 0; fi; }
