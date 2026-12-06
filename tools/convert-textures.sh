#!/bin/bash
# Converts textures to ETC2 (KTX) for the Apple TV, which reads ETC2 natively; gl4es unpacks DDS/TGA/BMP to 4 bytes per pixel.
# Run it on your own copy of the game and on every texture mod before building the app; the app loads a .ktx in preference
# to any .dds/.tga, so every texture in a converted folder gets one. Textures that convert badly (round-trip error over
# 5/255) and the menu frame pieces are stored uncompressed (lossless) instead of as ETC2.
#
# usage:
#   convert-textures.sh vanilla "<Morrowind Data Files>" <out dir>     # the textures the game uses, from the BSAs and loose files
#   convert-textures.sh mod <mod textures dir> <out dir> [max side]   # a texture mod; optional cap (e.g. 512) by dropping mip levels (DDS)
# The out dir gets textures/*.ktx (add it as a data= line right after the source in openmw.cfg, in the same order as the
# sources), plus <out>-check.tsv (per-file error).
set -euo pipefail
T=$(cd "$(dirname "$0")" && pwd)
MODE=$1; SRC=$2; OUT=$3; CAP=${4:-}
[ -x "$T/dds2ktx" ] || "$T/build-dds2ktx.sh"
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
case "$MODE" in
  vanilla)
    for b in Morrowind Tribunal Bloodmoon; do
      [ -f "$SRC/$b.bsa" ] && { mkdir -p "$WORK/bsa/$b"; python3 -I "$T/bsa_extract.py" "$SRC/$b.bsa" "$WORK/bsa/$b" textures/; }
    done
    python3 -I "$T/vanilla_textures.py" "$SRC" "$WORK/bsa" "$WORK/in"
    IN="$WORK/in/textures" ;;
  mod)
    if [ -n "$CAP" ]; then
      # cap_dds.py reads a zip: pack the folder first
      (cd "$SRC" && zip -qr "$WORK/mod.zip" .) && python3 -I "$T/cap_dds.py" "$WORK/mod.zip" "" "$WORK/capped" "$CAP" && IN="$WORK/capped"
    else IN="$SRC"; fi ;;
  *) echo "usage: see the top of $0"; exit 1 ;;
esac
rm -rf "$OUT"; "$T/dds2ktx" "$IN" "$OUT/textures" --check | grep -v '^\.\.\.'
mv "$OUT/textures-check.tsv" "$OUT-check.tsv"
echo "$(find "$OUT/textures" -name '*.ktx' | wc -l | tr -d ' ') textures in $OUT"
