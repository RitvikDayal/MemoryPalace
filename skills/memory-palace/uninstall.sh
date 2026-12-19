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

# Absent from a list that came back as valid JSON counts as undone; a failed list proves nothing.
absent_from() { local out; out=$(claude plugin "$@" --json 2>/dev/null) || return 1; jq -e --arg v "$ABSENT_VALUE" --arg k "$ABSENT_KEY" 'type == "array" and (any(.[]; .[$k] == $v) | not)' >/dev/null <<< "$out"; }
plugin_gone() { ABSENT_KEY=id ABSENT_VALUE=$1 absent_from list; }
marketplace_gone() { ABSENT_KEY=name ABSENT_VALUE=$1 absent_from marketplace list; }
undo_plugin() {
  mp_has claude || { mp_warn "claude not found; cannot uninstall plugin $1"; return 1; }
  if mp_run claude plugin uninstall "$1" >/dev/null 2>&1 || plugin_gone "$1"; then mp_info "uninstalled plugin $1"; return 0; fi
  mp_warn "could not uninstall plugin $1"; return 1
}
undo_marketplace() {
  mp_has claude || { mp_warn "claude not found; cannot remove marketplace $1"; return 1; }
  if mp_run claude plugin marketplace remove "$1" >/dev/null 2>&1 || marketplace_gone "$1"; then
    mp_info "removed marketplace $1"; return 0
  fi
  mp_warn "could not remove marketplace $1"; return 1
}

remove_skill() {
  local repo=$1 name=$2 names
  mp_has npx || { mp_warn "npx not found; cannot remove skill $name"; return 1; }
  if [ "$name" = "*" ]; then
    names=$(jq -r --arg r "$repo" '.skills | to_entries[] | select(.value.source == $r) | .key' "$HOME/.agents/.skill-lock.json" 2>/dev/null)
  else
    names=$name
  fi
  [ -n "$names" ] || return 0
  # shellcheck disable=SC2086
  if mp_run npx -y skills remove $names -g -y >/dev/null 2>&1; then mp_info "removed skills: $(echo $names)"; return 0; fi
  mp_warn "could not remove skills: $(echo $names)"; return 1
}

restore() {
  [ -e "$2" ] || { mp_warn "backup of $1 is missing ($2)"; return 1; }
  mp_run cp -p "$2" "$1" && mp_info "restored $1"
}

vault=""
kept=$(mktemp)
while IFS="$(printf '\t')" read -r action target extra; do
  case "$action" in
    replaced) restore "$target" "$extra" ;;
    created) move_aside "$target" ;;
    setkey) remove_key "$target" "$extra" ;;
    block) remove_block "$target" ;;
    plugin) undo_plugin "$target" ;;
    marketplace) undo_marketplace "$target" ;;
    skill) remove_skill "$target" "$extra" ;;
    vault) vault=$target ;;
  esac || printf '%s\t%s\t%s\n' "$action" "$target" "$extra" >> "$kept"
done <<LEDGER_REVERSED
$(awk '{ line[NR] = $0 } END { for (i = NR; i > 0; i--) print line[i] }' "$LEDGER")
LEDGER_REVERSED

failed=$(grep -c . "$kept")
if [ "$MP_DRY_RUN" = 0 ]; then
  mv "$LEDGER" "$MP_STATE/ledger-undone-$MP_RUN_ID.tsv"
  # Whatever could not be undone stays in the ledger, in install order, so the next run retries it.
  [ "$failed" -gt 0 ] && awk '{ line[NR] = $0 } END { for (i = NR; i > 0; i--) print line[i] }' "$kept" > "$LEDGER"
fi
rm -f "$kept"
echo
[ -n "$vault" ] && echo "Your vault is untouched at: $vault"
echo "Left installed: system packages (Homebrew, apt or dnf), Claude Code and Obsidian."
[ -d "$REMOVED" ] && echo "Files the installer had created are in: $REMOVED"
if [ "$failed" -gt 0 ]; then echo "$failed changes could not be undone (see the warnings above). Fix the cause and run uninstall.sh again."; exit 1; fi
exit 0
