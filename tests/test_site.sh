SITE="$REPO/docs"

site_text() { sed 's/<[^>]*>//g' "$SITE/index.html"; }
graph_block() { awk '/<svg id="graph"/,/<\/svg>/' "$SITE/index.html"; }

test_site_no_external_requests() {
  assert_file "$SITE/index.html"; assert_file "$SITE/style.css"; assert_file "$SITE/graph.js"
  grep -nE '<(script|link|img|source|iframe|video|audio)[^>]*(src|href)="(https?:)?//' "$SITE/index.html" && fail "external request in index.html"
  grep -nE 'url\((https?:)?//|@import' "$SITE/style.css" && fail "external request in style.css"
  grep -nE 'fetch\(|XMLHttpRequest|import\(' "$SITE/graph.js" && fail "network call in graph.js"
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
  grep -q '<h1>Give Claude Code a memory palace.</h1>' "$SITE/index.html" || fail "tagline is not the <h1>"
  site_text | grep -qF 'Skills, a review workflow, a status line and an Obsidian vault, in one command.' || fail "second line missing"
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
