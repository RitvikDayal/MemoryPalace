# The vault: copy the template, fill in the owner's details, download the Obsidian plugins, start git.

vault_personalise() {
  local f
  grep -rl -e '{{NAME}}' -e '{{ROLE}}' -e '{{TIMEZONE}}' "$MP_VAULT" --include='*.md' 2>/dev/null | while IFS= read -r f; do
    # Literal replacement (index/substr), so names with / & \ or quotes land verbatim.
    MPV_NAME="$MP_NAME" MPV_ROLE="$MP_ROLE" MPV_TZ="$MP_TZ" awk '
      function repl(s, t, r,   i, out) {
        out = ""
        while ((i = index(s, t)) > 0) { out = out substr(s, 1, i - 1) r; s = substr(s, i + length(t)) }
        return out s
      }
      ENVIRON["MPV_ROLE"] == "" && index($0, "{{ROLE}}") { next }
      { l = repl($0, "{{NAME}}", ENVIRON["MPV_NAME"]); l = repl(l, "{{ROLE}}", ENVIRON["MPV_ROLE"]); print repl(l, "{{TIMEZONE}}", ENVIRON["MPV_TZ"]) }
    ' "$f" > "$f.mp-tmp" && mv "$f.mp-tmp" "$f"
  done
}

vault_plugins() {
  local id repo version dir file tmp ok=0
  while read -r id repo version; do
    dir="$MP_VAULT/.obsidian/plugins/$id"
    # Obsidian needs both files; a half-finished download is fetched again.
    [ -f "$dir/main.js" ] && [ -f "$dir/manifest.json" ] && continue
    mp_run mkdir -p "$dir"
    for file in main.js manifest.json styles.css; do
      if [ "$MP_DRY_RUN" = 1 ]; then mp_run curl -fsSL -o "$dir/$file" "https://github.com/$repo/releases/download/$version/$file"; continue; fi
      tmp=$(mktemp)
      # Not every plugin ships styles.css, so its 404 is expected and kept quiet.
      if curl -fsSL -o "$tmp" "https://github.com/$repo/releases/download/$version/$file" 2>"$tmp.err"; then
        mv "$tmp" "$dir/$file"; rm -f "$tmp.err"
      else
        [ "$file" = styles.css ] || cat "$tmp.err" >&2
        rm -f "$tmp" "$tmp.err"
        [ "$file" = styles.css ] || { mp_failed "Obsidian plugin $id: could not download $file"; ok=1; }
      fi
    done
    [ -f "$dir/main.js" ] && mp_info "Obsidian plugin $id $version installed"
  done <<PLUGINS
$(mp_manifest "$MP_KIT/manifest/obsidian-plugins.txt")
PLUGINS
  return $ok
}

vault_git() {
  local who=()
  mp_run git -C "$MP_VAULT" init -q -b main || return 1
  mp_run git -C "$MP_VAULT" add -A || return 1
  # Fresh machines often have no git identity; use the owner's name locally rather than touching global config.
  if [ -z "$(git config user.email 2>/dev/null)" ]; then
    who=(-c "user.name=${MP_NAME:-MemoryPalace}" -c "user.email=vault@memory-palace.local")
  fi
  if ! mp_run git -C "$MP_VAULT" "${who[@]+"${who[@]}"}" commit -q -m "vault: initial scaffold" >/dev/null 2>&1; then
    mp_warn "the first git commit failed (often commit signing with no unlocked key); the files are staged, commit when ready: git -C \"$MP_VAULT\" commit -m 'vault: initial scaffold'"
  fi
  return 0
}

mod_vault() {
  local src="$MP_KIT/vault-template" d
  [ -n "$MP_NAME" ] || MP_NAME=$(mp_ask "Your name, for the vault" "${USER:-friend}")
  if [ -e "$MP_VAULT/.memory-palace" ]; then
    mp_info "vault already exists at $MP_VAULT; leaving its notes alone"
    vault_plugins
    return
  fi
  if [ -d "$MP_VAULT" ] && [ -n "$(ls -A "$MP_VAULT" 2>/dev/null)" ]; then
    mp_warn "$MP_VAULT exists and is not empty; choose another folder with --vault PATH"
    return 1
  fi
  if [ "$MP_DRY_RUN" = 1 ]; then
    mp_run cp -R "$src/." "$MP_VAULT/"
    vault_plugins
    return 0
  fi
  mkdir -p "$MP_VAULT"
  cp -R "$src/." "$MP_VAULT/"
  for d in claude obsidian gitignore trash; do mv "$MP_VAULT/dot-$d" "$MP_VAULT/.$d"; done
  vault_personalise
  : > "$MP_VAULT/.memory-palace"
  mp_ledger vault "$MP_VAULT"
  vault_plugins || true
  vault_git
  mp_info "vault ready at $MP_VAULT"
  if [ "$(mp_os)" = darwin ] && [ -d /Applications/Obsidian.app ] && [ -t 1 ] && [ -z "${CI:-}" ]; then
    open -a Obsidian "$MP_VAULT" || true
  fi
}
