#!/bin/bash
# Maintainer tool: rewrites the captured block of manifest/full.txt from the plugins and skills installed on this machine.
# Keeps only user-scope installs from public GitHub repos that are not in core.txt or extras.txt, and drops anything
# matching manifest/exclude.txt or your private terms file. Then runs scan.sh over the repo and its history.
set -uo pipefail

KIT=$(cd "$(dirname "$0")" && pwd)
export MP_KIT="$KIT"
. "$KIT/lib/common.sh"

MANIFEST_DIR=${MP_MANIFEST_DIR:-$KIT/manifest}
TERMS=${MP_PRIVATE_TERMS:-$HOME/.config/memory-palace/private-terms.txt}
PLUGINS_JSON="$(mp_claude_dir)/plugins/installed_plugins.json"
MARKETS_JSON="$(mp_claude_dir)/plugins/known_marketplaces.json"
SKILL_LOCK="$HOME/.agents/.skill-lock.json"
# A source with this many skills installed is captured as "all skills from the repo".
STAR_THRESHOLD=3

if [ ! -s "$TERMS" ]; then
  echo "capture.sh needs your private terms file at $TERMS: one name, company word or identifier per line." >&2
  echo "It keeps those out of the public manifest. Create it, then re-run." >&2
  exit 2
fi
[ -f "$PLUGINS_JSON" ] || mp_die "no Claude plugin registry at $PLUGINS_JSON"

terms=$(mktemp); excl=$(mktemp); have=$(mktemp); out=$(mktemp)
grep -v '^[[:space:]]*#' "$TERMS" | sed '/^[[:space:]]*$/d' > "$terms"
grep -v '^[[:space:]]*#' "$MANIFEST_DIR/exclude.txt" 2>/dev/null | sed '/^[[:space:]]*$/d' > "$excl"
( cd "$MANIFEST_DIR" && { mp_manifest core.txt; mp_manifest extras.txt; } ) > "$have"

# keep LINE: 0 when the line may go into the public manifest.
keep() {
  [ -s "$excl" ] && printf '%s\n' "$1" | grep -qEf "$excl" && return 1
  printf '%s\n' "$1" | grep -qiFf "$terms" && return 1
  return 0
}

public_repo() {
  local answer
  mp_has gh || { mp_warn "gh not found: cannot confirm $1 is public, leaving it out"; return 1; }
  answer=$(gh api "repos/$1" --jq .private 2>/dev/null)
  [ "$answer" = false ]
}

# Marketplaces: GitHub-sourced, public, not already declared in core or extras.
markets=""
while IFS="$(printf '\t')" read -r name repo; do
  [ -n "$repo" ] || continue
  line="marketplace $name $repo"
  if awk -v n="$name" '$1 == "marketplace" && $2 == n { f = 1 } END { exit !f }' "$have"; then markets="$markets $name"; continue; fi
  keep "$line" && public_repo "$repo" || continue
  echo "$line" >> "$out"; markets="$markets $name"
done <<EOF
$(jq -r 'to_entries[] | select(.value.source.source == "github") | "\(.key)\t\(.value.source.repo)"' "$MARKETS_JSON" 2>/dev/null)
EOF

# Plugins: user scope, from a kept marketplace, not in core or extras.
while IFS="$(printf '\t')" read -r id version; do
  case " $markets " in *" ${id#*@} "*) ;; *) continue ;; esac
  awk -v i="$id" '$1 == "plugin" && $2 == i { f = 1 } END { exit !f }' "$have" && continue
  # Some marketplaces report a commit hash as the version; only real version numbers are worth showing.
  printf '%s' "$version" | grep -qE '^[0-9]+\.[0-9]+' || version=""
  line="plugin $id${version:+ $version}"
  keep "$line" && echo "$line" >> "$out"
done <<EOF
$(jq -r '.plugins | to_entries[] | . as $e | .value[] | select(.scope == "user") | "\($e.key)\t\(.version // "" | select(. != "unknown") // "")"' "$PLUGINS_JSON" | sort -u)
EOF

# Skills from the skills CLI lock: owner/repo sources only, public, not in core or extras.
if [ -f "$SKILL_LOCK" ]; then
  while IFS="$(printf '\t')" read -r source count names; do
    printf '%s' "$source" | grep -qE '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' || continue
    if [ "$count" -ge "$STAR_THRESHOLD" ]; then
      lines="skill $source *"
    else
      lines=$(printf '%s\n' $names | sed "s#^#skill $source #")
    fi
    printf '%s\n' "$lines" | while read -r line; do
      awk -v l="$line" '$0 == l { f = 1 } END { exit !f }' "$have" && continue
      keep "$line" || continue
      public_repo "$source" && echo "$line"
    done >> "$out"
  done <<EOF
$(jq -r '.skills | to_entries | group_by(.value.source)[] | "\(.[0].value.source)\t\(length)\t\(map(.key) | join(" "))"' "$SKILL_LOCK")
EOF
fi

# Marketplaces first, then plugins, then skills, each sorted, so re-captures diff cleanly.
block=$( { grep '^marketplace ' "$out" | sort; grep '^plugin ' "$out" | sort; grep '^skill ' "$out" | sort; } )
full="$MANIFEST_DIR/full.txt"
MP_BLOCK="$block" awk '
  /^# >>> captured/ { print; if (ENVIRON["MP_BLOCK"] != "") print ENVIRON["MP_BLOCK"]; skip = 1; next }
  /^# <<< captured/ { skip = 0 }
  !skip
' "$full" > "$full.tmp" || mp_die "could not rewrite $full"
mv "$full.tmp" "$full"
rm -f "$terms" "$excl" "$have" "$out"

echo "Captured $(printf '%s' "$block" | grep -c . ) lines into $full"
MP_PRIVATE_TERMS="$TERMS" bash "$KIT/scan.sh" --history
