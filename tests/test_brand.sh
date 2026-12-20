ASSETS="$REPO/docs/assets"

png_size() { od -An -tu1 -j16 -N8 "$1" | tr '\n' ' ' | awk '{print $1*16777216+$2*65536+$3*256+$4 "x" $5*16777216+$6*65536+$7*256+$8}'; }

test_brand_svgs_are_monochrome() {
  ls "$ASSETS"/*.svg > /dev/null 2>&1 || fail "no SVGs in $ASSETS"
  for f in "$ASSETS"/*.svg; do
    grep -oE '(fill|stroke|stop-color)="[^"]*"|(fill|stroke|color):[^;"]*' "$f" | sed -E 's/^[a-z-]+[=:]"?//; s/"$//' | while read -r v; do
      case "$v" in
        none|white|black|currentColor|transparent|url\(*) continue ;;
      esac
      hex=$(printf '%s' "$v" | tr 'A-F' 'a-f' | sed -nE 's/^#([0-9a-f])([0-9a-f])([0-9a-f])$/#\1\1\2\2\3\3/p; s/^#([0-9a-f]{6})$/#\1/p')
      [ -n "$hex" ] || fail "$f: unexpected colour value $v"
      r=${hex:1:2}; g=${hex:3:2}; b=${hex:5:2}
      [ "$r" = "$g" ] && [ "$g" = "$b" ] || fail "$f: colour $v is not grey"
    done || exit 1
  done
}

test_brand_pngs_have_expected_sizes() {
  assert_eq "$(png_size "$ASSETS/favicon-32.png")" 32x32 "favicon-32.png"
  assert_eq "$(png_size "$ASSETS/apple-touch-icon.png")" 180x180 "apple-touch-icon.png"
  assert_eq "$(png_size "$ASSETS/social-preview.png")" 1280x640 "social-preview.png"
}
