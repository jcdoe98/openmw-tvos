#!/bin/bash
# Builds tools/dds2ktx (DDS -> ETC2 KTX converter) against etcpak's compressor core.
# usage: build-dds2ktx.sh [out binary]   (etcpak source: ~/Projects/openmw-deps/etcpak)
set -euo pipefail
T=$(cd "$(dirname "$0")" && pwd); E=$HOME/Projects/openmw-deps/etcpak
OUT=${1:-$T/dds2ktx}; O=$(mktemp -d)
for f in ProcessRGB Tables Dither Decode; do clang++ -std=c++20 -O2 -I$E -c $E/$f.cpp -o $O/$f.o; done
clang++ -std=c++20 -O2 -I$E -c $T/etc2/etc2shim.cpp -o $O/etc2shim.o
clang -O2 -I$E -c $E/bcdec.c -o $O/bcdec.o  # Decode.cpp references the BC7 decoder
swiftc -O -import-objc-header $T/etc2/etc2shim.h $T/dds2ktx.swift $O/*.o -lc++ -o "$OUT"
rm -rf $O
echo "built $OUT"
