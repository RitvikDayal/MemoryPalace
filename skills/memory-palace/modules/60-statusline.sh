# Status line: three lines under Claude Code's prompt (context use, usage limits, reset times).

mod_statusline() {
  local dir script cmd rc
  dir=$(mp_claude_dir)
  script="$dir/statusline-command.sh"
  mp_info "note: the status line reads your Claude login token to call a usage endpoint Anthropic has not documented"
  mp_install_file "$MP_KIT/power-user-guide/statusline/statusline-command.sh" "$script"
  cmd=$(jq -n --arg c "bash \"$script\"" '{type: "command", command: $c}')
  mp_settings_set_if_absent statusLine "$cmd"; rc=$?
  [ "$rc" = 3 ] && mp_info "kept your existing status line; ours is at $script if you want to switch"
  [ "$rc" = 0 ] || [ "$rc" = 3 ]
}
