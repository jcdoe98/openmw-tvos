#!/usr/bin/env python3
"""Extract files from Morrowind (TES3) .bsa archives.
usage: bsa_extract.py <archive.bsa> <out dir> [prefix filter, e.g. textures/]
Format: header (version 0x100, hash table offset, file count), then per file (size, offset), name offsets, the names,
the name hashes, and the file data starting at 12 + hash table offset + 8 * file count. Names are lowercased on output."""
import struct, sys, os
bsa, out = sys.argv[1], sys.argv[2]
prefix = sys.argv[3].lower() if len(sys.argv) > 3 else ''
with open(bsa, 'rb') as f:
    data = f.read()
version, hash_off, count = struct.unpack_from('<III', data, 0)
assert version == 0x100, 'not a TES3 BSA'
sizes = [struct.unpack_from('<II', data, 12 + 8 * i) for i in range(count)]
name_offs = [struct.unpack_from('<I', data, 12 + 8 * count + 4 * i)[0] for i in range(count)]
names_base = 12 + 12 * count
data_base = 12 + hash_off + 8 * count
n = 0
for i in range(count):
    o = names_base + name_offs[i]
    name = data[o:data.index(b'\0', o)].decode('latin-1').replace('\\', '/').lower()
    if not name.startswith(prefix):
        continue
    size, off = sizes[i]
    dst = os.path.join(out, name)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, 'wb') as g:
        g.write(data[data_base + off:data_base + off + size])
    n += 1
print(f'{os.path.basename(bsa)}: {count} files, extracted {n}')
