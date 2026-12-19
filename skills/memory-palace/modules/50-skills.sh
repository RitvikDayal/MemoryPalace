# Skills from the chosen profile: third-party ones through the skills CLI, ours copied from power-user-guide/skills.

skill_installed() {
  local repo=$1 name=$2 lock="$HOME/.agents/.skill-lock.json"
  if [ "$name" != "*" ] && [ -d "$(mp_claude_dir)/skills/$name" ]; then return 0; fi
  [ -f "$lock" ] || return 1
  if [ "$name" = "*" ]; then
    jq -e --arg r "$repo" '[.skills[] | select(.source == $r)] | length > 0' "$lock" >/dev/null 2>&1
  else
    jq -e --arg r "$repo" --arg n "$name" '.skills[$n].source == $r' "$lock" >/dev/null 2>&1
  fi
}

mod_skills() {
  local kind a b rest dest log
  log=$(mktemp)
  while read -r kind a b rest; do
    case "$kind" in
      skill)
        if skill_installed "$a" "$b"; then mp_info "skill $b from $a already installed"; continue; fi
        if ! mp_has npx; then mp_failed "skill $b ($a): npx not found, install Node.js 18+"; continue; fi
        if mp_run npx -y skills add "$a" --skill "$b" -g -a claude-code -y > "$log" 2>&1; then
          mp_ledger skill "$a" "$b"; mp_info "installed skill $b from $a"
        else
          tail -5 "$log" | sed 's/^/    /' >&2; mp_failed "skill $b ($a)"
        fi ;;
      ownskill)
        dest="$(mp_claude_dir)/skills/$a"
        if [ -e "$dest" ]; then mp_warn "$dest already exists; kept yours"; continue; fi
        mp_run mkdir -p "$(dirname "$dest")"
        mp_run cp -R "$MP_KIT/power-user-guide/skills/$a" "$dest" && mp_ledger created "$dest" && mp_info "installed skill $a"
        ;;
    esac
  done <<MANIFEST
$(mp_manifest "$MP_KIT/manifest/$MP_PROFILE.txt")
MANIFEST
  rm -f "$log"
}
