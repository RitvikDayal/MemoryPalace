# Skills from the chosen profile: third-party ones through the skills CLI, ours copied from power-user-guide/skills.

# Installed means present in this Claude config's skills folder. The shared skills-CLI lock only says which skills
# a "*" line covers; it is shared by every agent and config, so it can't prove the skill is here.
skill_installed() {
  local repo=$1 name=$2 lock="$HOME/.agents/.skill-lock.json" dir n names
  dir="$(mp_claude_dir)/skills"
  if [ "$name" != "*" ]; then [ -d "$dir/$name" ]; return; fi
  [ -f "$lock" ] || return 1
  names=$(jq -r --arg r "$repo" '.skills | to_entries[] | select(.value.source == $r) | .key' "$lock" 2>/dev/null)
  [ -n "$names" ] || return 1
  for n in $names; do [ -d "$dir/$n" ] || return 1; done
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
        if [ -e "$dest" ]; then
          if mp_ledger_has created "$dest"; then mp_info "skill $a already installed"; else mp_warn "$dest already exists; kept yours"; fi
          continue
        fi
        mp_run mkdir -p "$(dirname "$dest")"
        mp_run cp -R "$MP_KIT/power-user-guide/skills/$a" "$dest" && mp_ledger created "$dest" && mp_info "installed skill $a"
        ;;
    esac
  done <<MANIFEST
$(mp_manifest "$MP_KIT/manifest/$MP_PROFILE.txt")
MANIFEST
  rm -f "$log"
}
