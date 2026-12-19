#!/bin/bash
# Undoes what the MemoryPalace installer recorded in ~/.memory-palace/ledger.tsv, newest change first.
# Replaced files get their backups back; files it created are moved to ~/.memory-palace/removed-<time>/, never deleted.
# Your vault and system packages (Homebrew, apt, dnf, Claude Code, Obsidian) are left alone.
set -uo pipefail

KIT=$(cd "$(dirname "$0")" && pwd)
export MP_KIT="$KIT"
. "$KIT/lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) MP_DRY_RUN=1 ;;
    --yes) MP_YES=1 ;;
    -h|--help) echo "Usage: uninstall.sh [--dry-run] [--yes]"; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

LEDGER="$MP_STATE/ledger.tsv"
[ -s "$LEDGER" ] || { echo "Nothing to undo: no changes recorded in $LEDGER"; exit 0; }
REMOVED="$MP_STATE/removed-$MP_RUN_ID"
count=$(wc -l < "$LEDGER" | tr -d ' ')
[ "$MP_YES" = 1 ] || mp_confirm "Undo $count changes recorded by MemoryPalace?" n || { echo "Nothing changed. Re-run with --yes to undo."; exit 1; }

move_aside() {
  local path=$1
  [ -e "$path" ] || return 0
  mp_run mkdir -p "$(dirname "$REMOVED$path")"
  mp_run mv "$path" "$REMOVED$path" && mp_info "moved aside $path"
}

remove_key() {
  local file=$1 key=${2%%|*} value=${2#*|} tmp
  [ -f "$file" ] || return 0
  if ! jq -e --arg k "$key" --argjson v "$value" '.[$k] == $v' "$file" >/dev/null 2>&1; then
    mp_info "kept $key in $file: it was changed after install"
    return 0
  fi
  if [ "$MP_DRY_RUN" = 1 ]; then mp_run jq "del(.$key)" "$file"; return 0; fi
  tmp=$(mktemp)
  jq --arg k "$key" 'del(.[$k])' "$file" > "$tmp" && cat "$tmp" > "$file"
  rm -f "$tmp"
  mp_info "removed $key from $file"
}

remove_block() {
  local file=$1 tmp
  [ -f "$file" ] && grep -qF '<!-- memory-palace -->' "$file" || return 0
  if [ "$MP_DRY_RUN" = 1 ]; then mp_run "remove the memory-palace block from $file"; return 0; fi
  tmp=$(mktemp)
  awk '/<!-- memory-palace -->/ { skip = 1; next } /<!-- \/memory-palace -->/ { skip = 0; next } !skip' "$file" > "$tmp"
  cat "$tmp" > "$file"; rm -f "$tmp"
  mp_info "removed the precedence line from $file"
}

remove_skill() {
  local repo=$1 name=$2 names
  mp_has npx || { mp_warn "npx not found; remove skill $name by hand"; return 0; }
  if [ "$name" = "*" ]; then
    names=$(jq -r --arg r "$repo" '.skills | to_entries[] | select(.value.source == $r) | .key' "$HOME/.agents/.skill-lock.json" 2>/dev/null)
  else
    names=$name
  fi
  [ -n "$names" ] || return 0
  # shellcheck disable=SC2086
  mp_run npx -y skills remove $names -g -y >/dev/null 2>&1 && mp_info "removed skills: $(echo $names)"
}

vault=""
while IFS="$(printf '\t')" read -r action target extra; do
  case "$action" in
    replaced) [ -e "$extra" ] && mp_run cp -p "$extra" "$target" && mp_info "restored $target" ;;
    created) move_aside "$target" ;;
    setkey) remove_key "$target" "$extra" ;;
    block) remove_block "$target" ;;
    plugin) mp_has claude && mp_run claude plugin uninstall "$target" >/dev/null 2>&1 && mp_info "uninstalled plugin $target" ;;
    marketplace) mp_has claude && mp_run claude plugin marketplace remove "$target" >/dev/null 2>&1 && mp_info "removed marketplace $target" ;;
    skill) remove_skill "$target" "$extra" ;;
    vault) vault=$target ;;
  esac
done <<LEDGER_REVERSED
$(awk '{ line[NR] = $0 } END { for (i = NR; i > 0; i--) print line[i] }' "$LEDGER")
LEDGER_REVERSED

if [ "$MP_DRY_RUN" = 0 ]; then mv "$LEDGER" "$MP_STATE/ledger-undone-$MP_RUN_ID.tsv"; fi
echo
[ -n "$vault" ] && echo "Your vault is untouched at: $vault"
echo "Left installed: system packages (Homebrew, apt or dnf), Claude Code and Obsidian."
[ -d "$REMOVED" ] && echo "Files the installer had created are in: $REMOVED"
exit 0
