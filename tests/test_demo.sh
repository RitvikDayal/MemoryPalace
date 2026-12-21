#!/bin/bash
# Tests for the demo recording scripts; docker and the network are stubbed out.

test_demo_session_shows_setup_and_passes_branch() {
  local bin="$SANDBOX/demo-bin" home="$SANDBOX/demo-home"
  mkdir -p "$bin" "$home/.memory-palace/src/skills/memory-palace"
  # The fake bootstrap prints the ref the real one would download the installer from.
  printf '#!/bin/sh\necho "echo ref=\\$MP_REF"\n' > "$bin/curl"
  printf '#!/bin/sh\nexit 0\n' > "$bin/sleep"
  chmod +x "$bin/curl" "$bin/sleep"
  echo 'echo doctor-ran' > "$home/.memory-palace/src/skills/memory-palace/doctor.sh"
  HOME="$home" PATH="$bin:$PATH" BRANCH=feature/x bash "$REPO/tools/demo-session.sh" > "$SANDBOX/demo.out" 2>&1
  assert_contains "$SANDBOX/demo.out" "ref=feature/x"
  assert_contains "$SANDBOX/demo.out" '$ export PATH="$HOME/.local/bin:$PATH"'
  assert_contains "$SANDBOX/demo.out" '$ . ~/.nvm/nvm.sh'
  assert_contains "$SANDBOX/demo.out" "doctor-ran"
}

test_record_demo_can_replace_recording() {
  grep -q 'asciinema rec .*--overwrite' "$REPO/tools/record-demo.sh" || fail "asciinema rec cannot replace the checked-in demo.cast"
}

test_record_demo_shows_the_palace_banner() {
  # The installer draws the palace only in a UTF-8 locale; a bare Ubuntu container has none.
  grep -q 'docker run .*-e LANG=C.UTF-8' "$REPO/tools/record-demo.sh" || fail "recording container has no UTF-8 locale"
  grep -q 'docker run .*-e TERM=xterm-256color' "$REPO/tools/record-demo.sh" || fail "recording container has no colour terminal"
  grep -q '▟█████▙' "$REPO/docs/assets/demo.cast" || fail "demo.cast does not show the palace banner"
  grep -q 'Infinite memory for your Claude Code' "$REPO/docs/assets/demo.cast" || fail "demo.cast shows an old tagline"
}

test_trim_demo_sets_the_pace_and_keeps_every_line() {
  printf '%s\n' '{"version": 2}' '[1.0, "o", "start\r\n"]' '[61.0, "o", "10%\r"]' '[121.0, "o", "\r20%"]' '[421.0, "o", "▟ by Ritvik Dayal\r\n"]' '[421.1, "o", "next\r\n"]' > "$SANDBOX/d.cast"
  python3 "$REPO/tools/trim-demo.py" "$SANDBOX/d.cast" || fail "trim failed"
  assert_eq "$(cat "$SANDBOX/d.cast")" "$(printf '%s\n' '{"version": 2}' '[1.0, "o", "start\r\n"]' '[1.05, "o", "10%\r"]' '[1.1, "o", "\r20%"]' '[3.1, "o", "▟ by Ritvik Dayal\r\n"]' '[8.1, "o", "next\r\n"]')" "trimmed recording"
}
