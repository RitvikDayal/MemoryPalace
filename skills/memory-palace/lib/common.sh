# Shared helpers for the MemoryPalace installer. Sourced by install.sh, modules, doctor and uninstall.
# Written for bash 3.2 (macOS /bin/bash): no associative arrays, mapfile or ${var,,}.

MP_STATE="${MP_STATE:-$HOME/.memory-palace}"
MP_RUN_ID="${MP_RUN_ID:-$(date +%Y%m%d-%H%M%S)}"
MP_DRY_RUN="${MP_DRY_RUN:-0}"
MP_YES="${MP_YES:-0}"
MP_KIT="${MP_KIT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
MP_FAILURES=""

if [ -t 1 ]; then MP_BOLD=$(printf '\033[1m'); MP_DIM=$(printf '\033[2m'); MP_OFF=$(printf '\033[0m'); else MP_BOLD=""; MP_DIM=""; MP_OFF=""; fi

mp_step() { printf '\n%s== %s%s\n' "$MP_BOLD" "$*" "$MP_OFF"; }
mp_info() { printf '  %s\n' "$*"; }
mp_warn() { printf '  warning: %s\n' "$*" >&2; }
mp_die() { printf 'error: %s\n' "$*" >&2; exit 1; }
mp_has() { command -v "$1" >/dev/null 2>&1; }

mp_os() {
  if [ -n "${MP_OS:-}" ]; then echo "$MP_OS"; return; fi
  case "$(uname -s)" in
    Darwin) echo darwin ;;
    Linux) echo linux ;;
    *) mp_die "unsupported operating system: $(uname -s)" ;;
  esac
}

mp_pkg() {
  if [ -n "${MP_PKG:-}" ]; then echo "$MP_PKG"; return; fi
  if [ "$(mp_os)" = darwin ]; then echo brew
  elif mp_has apt-get; then echo apt
  elif mp_has dnf; then echo dnf
  else mp_die "unsupported package manager (MemoryPalace supports Homebrew, apt and dnf)"
  fi
}

# Runs a command, or only prints it under --dry-run.
mp_run() {
  if [ "$MP_DRY_RUN" = 1 ]; then printf '%s[dry-run]%s %s\n' "$MP_DIM" "$MP_OFF" "$*"; return 0; fi
  # No stdin: modules call this inside `while read` loops over the manifest, and tools like npx would swallow it.
  "$@" < /dev/null
}

# mp_ledger ACTION TARGET [EXTRA]: one line per change, read backwards by uninstall.sh.
mp_ledger() {
  [ "$MP_DRY_RUN" = 1 ] && return 0
  mkdir -p "$MP_STATE"
  printf '%s\t%s\t%s\n' "$1" "$2" "${3:-}" >> "$MP_STATE/ledger.tsv"
}

# mp_ledger_has ACTION TARGET: true when an earlier run recorded this change.
mp_ledger_has() { [ -f "$MP_STATE/ledger.tsv" ] && grep -qF "$(printf '%s\t%s\t' "$1" "$2")" "$MP_STATE/ledger.tsv"; }

# mp_backup PATH: copies an existing file aside once per run and echoes where it went.
mp_backup() {
  local path=$1 dest
  [ -e "$path" ] || return 0
  dest="$MP_STATE/backups/$MP_RUN_ID$path"
  [ -e "$dest" ] && { echo "$dest"; return 0; }
  if [ "$MP_DRY_RUN" = 1 ]; then mp_run cp -p "$path" "$dest"; return 0; fi
  mkdir -p "$(dirname "$dest")"
  cp -p "$path" "$dest"
  mp_ledger replaced "$path" "$dest"
  echo "$dest"
}

# cksum is in coreutils everywhere; cmp needs diffutils, which minimal Linux images leave out.
mp_same_file() { [ "$(cksum < "$1")" = "$(cksum < "$2")" ]; }

# mp_install_file SRC DEST [MODE]: copies SRC over DEST unless identical, backing up what it replaces.
mp_install_file() {
  local src=$1 dest=$2 mode=${3:-} existed=0
  if [ -e "$dest" ] && mp_same_file "$src" "$dest"; then return 0; fi
  [ -e "$dest" ] && existed=1
  [ "$existed" = 1 ] && mp_backup "$dest" >/dev/null
  mp_run mkdir -p "$(dirname "$dest")"
  mp_run cp "$src" "$dest"
  [ -n "$mode" ] && mp_run chmod "$mode" "$dest"
  [ "$existed" = 0 ] && mp_ledger created "$dest"
  mp_info "installed $dest"
}

# mp_confirm QUESTION DEFAULT(y|n): --yes and missing TTYs take the default, so piped runs never block.
mp_confirm() {
  local question=$1 default=$2 hint answer
  if [ "$MP_YES" = 1 ] || [ "${MP_NO_TTY:-0}" = 1 ] || ! { : < /dev/tty; } 2>/dev/null; then
    [ "$default" = y ]; return
  fi
  if [ "$default" = y ]; then hint="[Y/n]"; else hint="[y/N]"; fi
  printf '  %s %s ' "$question" "$hint" > /dev/tty
  read -r answer < /dev/tty || answer=""
  case "${answer:-$default}" in y|Y|yes|YES|Yes) return 0 ;; *) return 1 ;; esac
}

# nvm installs into ~/.nvm on both platforms (Homebrew's nvm lives elsewhere and the zshrc expects ~/.nvm).
mp_install_nvm() {
  [ -s "$HOME/.nvm/nvm.sh" ] && return 0
  mp_run bash -c 'curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | PROFILE=/dev/null bash' || return 1
  mp_ledger created "$HOME/.nvm"
}

# mp_settings_set_if_absent KEY JSON: adds a top-level key to Claude's settings.json, never replacing one the user set.
# Returns 3 when the key already exists. Claude rewrites this file itself, so uninstall removes the key, not the file.
mp_settings_set_if_absent() {
  local key=$1 value=$2 file tmp
  file="$(mp_claude_dir)/settings.json"
  if [ -f "$file" ] && jq -e --arg k "$key" --argjson v "$value" '.[$k] == $v' "$file" >/dev/null 2>&1; then
    mp_info "$key already set in $file"
    return 0
  fi
  if [ -f "$file" ] && jq -e --arg k "$key" 'has($k)' "$file" >/dev/null 2>&1; then
    mp_warn "$key is already set in $file; left as it is"
    return 3
  fi
  if [ "$MP_DRY_RUN" = 1 ]; then mp_run jq --arg k "$key" --argjson v "$value" '.[$k] = $v' "$file"; return 0; fi
  mkdir -p "$(dirname "$file")"
  if [ -f "$file" ]; then
    mkdir -p "$MP_STATE/backups/$MP_RUN_ID$(dirname "$file")"
    cp -p "$file" "$MP_STATE/backups/$MP_RUN_ID$file"
  else
    echo '{}' > "$file"
  fi
  tmp=$(mktemp)
  # cat, not mv, so a symlinked settings.json (dotfiles repos) stays a symlink.
  if ! jq --arg k "$key" --argjson v "$value" '.[$k] = $v' "$file" > "$tmp" || ! cat "$tmp" > "$file"; then
    rm -f "$tmp"
    mp_warn "could not update $file (is it valid JSON?); $key not set"
    return 1
  fi
  rm -f "$tmp"
  mp_ledger setkey "$file" "$key|$(printf '%s' "$value" | jq -c .)"
  mp_info "set $key in $file"
}

# mp_ask QUESTION DEFAULT: echoes the typed answer, or DEFAULT under --yes or without a TTY.
mp_ask() {
  local answer=""
  if [ "$MP_YES" = 1 ] || [ "${MP_NO_TTY:-0}" = 1 ] || ! { : < /dev/tty; } 2>/dev/null; then echo "$2"; return; fi
  printf '  %s [%s] ' "$1" "$2" > /dev/tty
  read -r answer < /dev/tty || answer=""
  echo "${answer:-$2}"
}

mp_claude_dir() { echo "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; }

# mp_manifest FILE: entries without comments or blank lines, with "include OTHER" expanded.
mp_manifest() {
  local file=$1 dir line
  dir=$(dirname "$file")
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%%#*}
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [ -z "$line" ] && continue
    case "$line" in
      include\ *) mp_manifest "$dir/${line#include }" ;;
      *) printf '%s\n' "$line" ;;
    esac
  done < "$file"
}

mp_failed() { MP_FAILURES="$MP_FAILURES$1
"; mp_warn "failed: $1"; }
mp_failures() { printf '%s' "${MP_FAILURES%
}"; }

# Start banner. MP_BANNER=palace|plain|off overrides; auto draws the palace only on a colour UTF-8 terminal.
mp_banner() {
  local mode=${MP_BANNER:-auto} loc=${LC_ALL:-${LC_CTYPE:-${LANG:-}}} e
  if [ "$mode" = auto ]; then
    mode=plain
    if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
      case "$loc" in *[Uu][Tt][Ff]-8* | *[Uu][Tt][Ff]8*) mode=palace ;; esac
    fi
  fi
  case "$mode" in
    off) ;;
    palace)
      e=$(printf '\033')
      sed -e "s/{b}/${e}[1m/g" -e "s/{0}/${e}[0m/g" -e "s/{\([0-9][0-9]*\)}/${e}[38;5;\1m/g" "$MP_KIT/banner.txt" ;;
    *) printf '\n  MemoryPalace - Infinite memory for your Claude Code.\n\n' ;;
  esac
}
