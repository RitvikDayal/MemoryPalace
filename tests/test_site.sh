SITE="$REPO/docs"

site_text() { sed 's/<[^>]*>//g' "$SITE/index.html"; }
graph_block() { awk '/<svg id="graph"/,/<\/svg>/' "$SITE/index.html"; }

test_site_no_external_requests() {
  assert_file "$SITE/index.html"; assert_file "$SITE/style.css"; assert_file "$SITE/graph.js"
  grep -nE '<(script|link|img|source|iframe|video|audio)[^>]*(src|href)="(https?:)?//' "$SITE/index.html" && fail "external request in index.html"
  grep -nE 'url\(["'"'"']?(https?:)?//|@import' "$SITE/style.css" && fail "external request in style.css"
  grep -nE 'https?://|fetch\(|XMLHttpRequest|import\(' "$SITE/graph.js" && fail "network call in graph.js"
  return 0
}

test_site_graph_complete_without_js() {
  [ -n "$(graph_block)" ] || fail "no <svg id=\"graph\">"
  for label in you skills reviews notes rules; do
    graph_block | grep -qE "<text[^>]*>$label</text>" || fail "graph label missing: $label"
  done
  graph_block | grep -nE 'display: ?none|opacity: ?0[;"]|class="[^"]*(hidden|collapsed)' && fail "graph hidden in served markup"
  return 0
}

test_site_has_reduced_motion_and_alt() {
  grep -q 'prefers-reduced-motion: reduce' "$SITE/style.css" || fail "style.css ignores reduced motion"
  grep -q 'prefers-reduced-motion' "$SITE/graph.js" || fail "graph.js ignores reduced motion"
  graph_block | grep -q '<title id="graph-title">' || fail "graph has no title"
  graph_block | grep -q '<desc id="graph-desc">' || fail "graph has no desc"
  grep -o '<img[^>]*>' "$SITE/index.html" | grep -vE 'alt="[^"]*"' && fail "img without alt"
  return 0
}

test_site_install_line_matches_readme() {
  readme=$(grep -m1 '^curl -fsSL https://raw.githubusercontent.com/' "$REPO/README.md")
  site=$(sed -nE 's#.*<code id="install-line">([^<]*)</code>.*#\1#p' "$SITE/index.html" | head -1)
  assert_eq "$site" "$readme" "install line"
}

test_site_copy_is_verbatim() {
  grep -q '<h1>Infinite memory for your Claude Code.</h1>' "$SITE/index.html" || fail "tagline is not the <h1>"
  site_text | grep -qF 'Your notes never fill up. Claude reads the ones it needs and picks up where you stopped.' || fail "second line missing"
  site_text | grep -qF 'Made by Ritvik Dayal' || fail "author line missing"
}

test_site_assets_exist() {
  assert_file "$SITE/index.html"
  grep -oE '(src|href)="[^"]+"' "$SITE/index.html" | sed -E 's/^(src|href)="//; s/"$//' | grep -vE '^(https?:|mailto:|#)' | while read -r p; do
    [ -e "$SITE/${p%%[?#]*}" ] || fail "missing asset: $p"
  done || exit 1
}

test_site_claims_match_the_kit() {
  site_text | grep -qF 'Core adds the Superpowers, Ponytail and Codex plugins plus review and writing skills' || fail "core profile line does not match manifest/core.txt"
  site_text | grep -qF 'shows every step without doing it' || fail "dry-run line implies it runs the steps"
  ! site_text | grep -qF 'test-first' || fail "site credits test-first to pr-cycle/pr-review"
}

test_readme_images_exist() {
  grep -oE '(src|srcset)="[^"]+"|!\[[^]]*\]\([^)]+\)' "$REPO/README.md" | sed -E 's/^(src|srcset)="//; s/"$//; s/^!\[[^]]*\]\(//; s/\)$//' \
    | grep -vE '^https?:' > "$SANDBOX/imgs"
  grep -q 'docs/assets/graph.svg' "$SANDBOX/imgs" || fail "README does not show the graph"
  while read -r p; do [ -e "$REPO/$p" ] || fail "README image missing: $p"; done < "$SANDBOX/imgs"
}

test_site_room_links_exist_in_repo() {
  grep -oE 'MemoryPalace/(tree|blob)/main/[^"#]+' "$SITE/index.html" | sed -E 's#MemoryPalace/(tree|blob)/main/##' > "$SANDBOX/links"
  [ "$(wc -l < "$SANDBOX/links")" -ge 5 ] || fail "expected a repo link in each of the five rooms"
  while read -r p; do [ -e "$REPO/$p" ] || fail "room links to a missing path: $p"; done < "$SANDBOX/links"
}

test_site_room_names_are_real() {
  # Every name listed in a room is a file, folder, plugin, skill or command the kit ships.
  sed -nE 's#.*<li>([^<]+)</li>.*#\1#p' "$SITE/index.html" > "$SANDBOX/names"
  [ "$(wc -l < "$SANDBOX/names")" -ge 20 ] || fail "rooms list too few names"
  find "$K" | sed -E 's#.*/##; s#\.md$##; s#^[0-9]+-##' > "$SANDBOX/kit"
  sed -nE 's/^(plugin|skill|ownskill) (.*)/\2/p' "$K/manifest/core.txt" | tr ' @/' '\n\n\n' >> "$SANDBOX/kit"
  while read -r n; do grep -qxF -- "${n#/}" "$SANDBOX/kit" || fail "room names something the kit does not ship: $n"; done < "$SANDBOX/names"
}

test_site_tells_people_to_scroll() {
  [ "$(grep -c 'data-next="Scroll to ' "$SITE/index.html")" -eq 3 ] || fail "each scene but the last needs a scroll cue"
  grep -q 'id="cue"' "$SITE/index.html" || fail "no scroll cue"
}

test_site_fonts_ship_with_licence() {
  grep -oE 'assets/fonts/[a-z-]+\.woff2' "$SITE/style.css" | sort -u > "$SANDBOX/fonts"
  [ -s "$SANDBOX/fonts" ] || fail "no bundled fonts"
  while read -r f; do assert_file "$SITE/$f"; assert_file "$SITE/${f%.woff2}-OFL.txt"; done < "$SANDBOX/fonts"
}

test_site_falls_back_to_plain_page() {
  # The tour's styles overlap every scene, so a script that fails to load or start must switch them off.
  grep -q '<script src="graph.js" onerror="plain()">' "$SITE/index.html" || fail "no fallback when graph.js does not load"
  grep -q "addEventListener('error', plain)" "$SITE/index.html" || fail "no fallback when graph.js throws"
  grep -q '\.catch(plain)' "$SITE/graph.js" || fail "no fallback when the tour fails to start"
}
