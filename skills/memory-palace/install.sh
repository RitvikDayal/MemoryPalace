#!/bin/bash
# MemoryPalace installer: sets up the vault, Claude Code, plugins and skills, and optionally the terminal and status line.
# Run with --help for options. Safe to re-run; every replaced file is backed up and recorded for uninstall.sh.
set -uo pipefail

KIT=$(cd "$(dirname "$0")" && pwd)
export MP_KIT="$KIT"
. "$KIT/lib/common.sh"
MODULES_DIR="${MP_MODULES_DIR:-$KIT/modules}"

usage() {
  cat <<'USAGE'
Usage: install.sh [options]

  --profile core|full   plugin and skill set (default: core)
  --vault PATH          where to create the vault (default: ~/MemoryPalace)
  --name NAME           your name, written into the vault
  --role ROLE           one line about your work (optional)
  --timezone TZ         for example Europe/Berlin (default: this machine's)
  --with a,b            also set up optional parts without asking: shell, statusline
  --only a,b            run only these parts
  --skip a,b            skip these parts
  --dry-run             print what would change, change nothing
  --yes                 accept defaults without prompting (optional parts stay off)
  -h, --help            this help

Parts, in order: prereqs, shell*, claude, plugins, skills, statusline*, vault  (* optional)
USAGE
}

bad() { printf 'error: %s\n\n' "$1" >&2; usage >&2; exit 2; }

detect_tz() {
  local link
  if [ -n "${TZ:-}" ]; then echo "$TZ"; return; fi
  link=$(readlink /etc/localtime 2>/dev/null || true)
  case "$link" in *zoneinfo/*) echo "${link#*zoneinfo/}"; return ;; esac
  [ -f /etc/timezone ] && { cat /etc/timezone; return; }
  echo UTC
}

MP_PROFILE=core MP_VAULT="$HOME/MemoryPalace" MP_NAME="" MP_ROLE="" MP_TZ=""
WITH="" ONLY="" SKIP=""
while [ $# -gt 0 ]; do
  opt=$1; val=""
  case "$opt" in
    --*=*) val=${opt#*=}; opt=${opt%%=*} ;;
    --profile|--vault|--name|--role|--timezone|--with|--only|--skip)
      [ $# -ge 2 ] || bad "$opt needs a value"; val=$2; shift ;;
  esac
  case "$opt" in
    --profile) MP_PROFILE=$val ;;
    --vault) MP_VAULT=$val ;;
    --name) MP_NAME=$val ;;
    --role) MP_ROLE=$val ;;
    --timezone) MP_TZ=$val ;;
    --with) WITH=$val ;;
    --only) ONLY=$val ;;
    --skip) SKIP=$val ;;
    --dry-run) MP_DRY_RUN=1 ;;
    --yes) MP_YES=1 ;;
    -h|--help) usage; exit 0 ;;
    *) bad "unknown option: $opt" ;;
  esac
  shift
done
case "$MP_PROFILE" in core|full) ;; *) bad "profile must be core or full" ;; esac
[ -n "$MP_TZ" ] || MP_TZ=$(detect_tz)
case "$MP_VAULT" in "~"/*) MP_VAULT="$HOME/${MP_VAULT#\~/}" ;; esac
export MP_PROFILE MP_VAULT MP_NAME MP_ROLE MP_TZ MP_DRY_RUN MP_YES

in_list() { case ",$2," in *",$1,"*) return 0 ;; esac; return 1; }
describe_optional() {
  case "$1" in
    shell) echo "Set up the zsh terminal (Oh My Zsh, prompt, font; replaces ~/.zshrc after a backup)?" ;;
    statusline) echo "Install the status line (reads your Claude login token to show usage limits)?" ;;
  esac
}

mp_banner
[ "$MP_DRY_RUN" = 1 ] && mp_info "dry run: nothing will be changed"
for file in "$MODULES_DIR"/[0-9][0-9]-*.sh; do
  [ -f "$file" ] || continue
  name=$(basename "$file" .sh); name=${name#*-}
  if [ -n "$ONLY" ] && ! in_list "$name" "$ONLY"; then continue; fi
  in_list "$name" "$SKIP" && continue
  case "$name" in
    shell|statusline)
      if ! in_list "$name" "$WITH" && ! in_list "$name" "$ONLY"; then
        mp_confirm "$(describe_optional "$name")" n || { mp_info "skipped $name (add --with $name to include it)"; continue; }
      fi ;;
  esac
  mp_step "$name"
  . "$file"
  "mod_$name" || mp_failed "module $name"
done

if [ "$MP_DRY_RUN" = 0 ]; then
  mkdir -p "$MP_STATE"
  printf 'profile=%s\nvault=%s\n' "$MP_PROFILE" "$MP_VAULT" > "$MP_STATE/last-run"
fi

if [ -n "$(mp_failures)" ]; then
  printf '\nFinished with problems:\n%s\n' "$(mp_failures | sed 's/^/  - /')"
  printf 'Fix the cause and re-run; finished parts are skipped. Check everything with: bash "%s/doctor.sh"\n' "$KIT"
  exit 1
fi
printf '\nDone. Check everything with: bash "%s/doctor.sh"\n' "$KIT"
