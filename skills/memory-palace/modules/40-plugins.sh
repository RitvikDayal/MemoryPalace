# Claude Code plugins and their marketplaces from the chosen profile. Installed at user scope.

mod_plugins() {
  local kind a b rest markets installed log
  if ! mp_has claude; then mp_failed "plugins (Claude Code is not installed)"; return 0; fi
  markets=$(claude plugin marketplace list --json 2>/dev/null | jq -r '.[].name' 2>/dev/null || true)
  installed=$(claude plugin list --json 2>/dev/null | jq -r '.[] | select(.scope == "user") | .id' 2>/dev/null || true)
  log=$(mktemp)
  while read -r kind a b rest; do
    case "$kind" in
      marketplace)
        printf '%s\n' "$markets" | grep -qxF "$a" && continue
        if mp_run claude plugin marketplace add "$b" > "$log" 2>&1; then
          mp_ledger marketplace "$a"; mp_info "added marketplace $a ($b)"
        else
          sed 's/^/    /' "$log" >&2; mp_failed "marketplace $a ($b)"
        fi ;;
      plugin)
        if printf '%s\n' "$installed" | grep -qxF "$a"; then mp_info "$a already installed"; continue; fi
        if mp_run claude plugin install "$a" --scope user > "$log" 2>&1; then
          mp_ledger plugin "$a"; mp_info "installed $a"
        else
          sed 's/^/    /' "$log" >&2; mp_failed "plugin $a"
        fi ;;
    esac
  done <<MANIFEST
$(mp_manifest "$MP_KIT/manifest/$MP_PROFILE.txt")
MANIFEST
  rm -f "$log"
}
