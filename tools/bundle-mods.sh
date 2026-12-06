#!/bin/bash
# Build step: copies the mods in app/files/mods.list into the app (Content/mods/<name>) and writes their data=/content=
# lines into the app's openmw.cfg, right after the base game's content lines.
# usage: bundle-mods.sh <app Content dir> [mods.list] [mods source root]
set -euo pipefail
CONTENT=$1; LIST=${2:-$(dirname "$0")/../app/files/mods.list}; ROOT=${3:-$(dirname "$0")/../mods}
CFG="$CONTENT/openmw.cfg"; LINES=$(mktemp); EARLY=$(mktemp); trap 'rm -f "$LINES" "$EARLY"' EXIT
mkdir -p "$CONTENT/mods"
data=(); content=(); early=()
while IFS='|' read -r name src plugins; do
  [[ -z "$name" || "$name" == \#* ]] && continue
  [ -d "$ROOT/$src" ] || { echo "bundle-mods: missing $ROOT/$src" >&2; exit 1; }
  if [[ "$name" == etc2-* ]]; then ex=(); else ex=(--exclude Textures --exclude textures --exclude MWSE --exclude fomod --exclude '*.txt' --exclude '*.toml'); fi
  rsync -a --delete --exclude .DS_Store ${ex[@]+"${ex[@]}"} "$ROOT/$src/" "$CONTENT/mods/$name/"
  data+=("data=\"mods/$name\"")
  if [ -n "$plugins" ]; then IFS=',' read -ra ps <<< "$plugins"; for p in "${ps[@]}"; do if [[ "$p" == \<* ]]; then early+=("content=${p#<}"); elif [ -n "$p" ]; then content+=("content=$p"); fi; done; fi
done < "$LIST"
# folders no longer listed are removed from the app
for d in "$CONTENT/mods"/*/; do n=$(basename "$d"); grep -q "^$n|" "$LIST" || rm -rf "$d"; done
{ echo "# mods (generated from mods.list by tools/bundle-mods.sh)"; for l in ${data[@]+"${data[@]}"} ${content[@]+"${content[@]}"}; do echo "$l"; done; } > "$LINES"
grep -q '^content=Bloodmoon.esm$' "$CFG" || { echo "bundle-mods: no content=Bloodmoon.esm line in $CFG" >&2; exit 1; }
for l in ${early[@]+"${early[@]}"}; do echo "$l"; done > "$EARLY"
awk -v f="$LINES" -v e="$EARLY" '/^content=Bloodmoon.esm$/{while((getline l < e) > 0) print l} {print} /^content=Bloodmoon.esm$/{while((getline l < f) > 0) print l}' "$CFG" > "$CFG.new" && mv "$CFG.new" "$CFG"
echo "bundle-mods: ${#data[@]} folders, $(( ${#content[@]} + ${#early[@]} )) plugins (${#early[@]} before Bloodmoon)"
