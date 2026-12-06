#!/usr/bin/env python3
"""Cap DDS textures from a zip at a maximum size by dropping their top mipmap levels (byte slicing, no re-encode).
usage: cap_dds.py <zip> <prefix inside zip> <out dir> <max side>
Files whose layout doesn't check out, or that lack enough mip levels to reach the cap, are copied unchanged and listed."""
import sys, os, zipfile, struct
zp, prefix, out, cap = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
z = zipfile.ZipFile(zp)
stats = dict(capped=0, kept=0, copied_bad=0, short_mips=0, other=0)
problems = []
def level_size(w, h, kind, bpp):
    if kind in (b'DXT1',):
        return max(1, (w + 3) // 4) * max(1, (h + 3) // 4) * 8
    if kind in (b'DXT3', b'DXT5'):
        return max(1, (w + 3) // 4) * max(1, (h + 3) // 4) * 16
    return w * h * bpp // 8
for info in z.infolist():
    name = info.filename
    if info.is_dir() or not name.startswith(prefix):
        continue
    rel = name[len(prefix):]
    dst = os.path.join(out, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    data = z.read(info)
    if not name.lower().endswith('.dds') or data[:4] != b'DDS ':
        open(dst, 'wb').write(data); stats['other'] += 1; continue
    h, w = struct.unpack_from('<II', data, 12)
    mips = max(1, struct.unpack_from('<I', data, 28)[0])
    pf_flags = struct.unpack_from('<I', data, 80)[0]
    fourcc = data[84:88]
    bpp = struct.unpack_from('<I', data, 88)[0]
    caps2 = struct.unpack_from('<I', data, 112)[0]
    kind = fourcc if pf_flags & 0x4 else b'RAW'
    if kind not in (b'DXT1', b'DXT3', b'DXT5', b'RAW') or caps2 & 0x200 or caps2 & 0x200000 or (kind == b'RAW' and bpp % 8):
        open(dst, 'wb').write(data); stats['copied_bad'] += 1; problems.append(('unsupported', rel)); continue
    sizes = []; lw, lh = w, h
    for i in range(mips):
        sizes.append((lw, lh, level_size(lw, lh, kind, bpp))); lw, lh = max(1, lw // 2), max(1, lh // 2)
    if 128 + sum(s for _, _, s in sizes) > len(data):
        open(dst, 'wb').write(data); stats['copied_bad'] += 1; problems.append(('layout mismatch', rel)); continue
    if max(w, h) <= cap:
        open(dst, 'wb').write(data); stats['kept'] += 1; continue
    drop = 0
    while drop < mips and max(sizes[drop][0], sizes[drop][1]) > cap:
        drop += 1
    if drop >= mips:
        drop = mips - 1; stats['short_mips'] += 1; problems.append(('not enough mips, smallest level %dx%d' % sizes[drop][:2], rel))
    off = 128 + sum(s for _, _, s in sizes[:drop])
    nw, nh, ns = sizes[drop]
    hdr = bytearray(data[:128])
    struct.pack_into('<IIII', hdr, 12, nh, nw, ns if kind != b'RAW' else nw * bpp // 8, 0)
    struct.pack_into('<I', hdr, 28, mips - drop)
    body = data[off:128 + sum(s for _, _, s in sizes)]
    open(dst, 'wb').write(bytes(hdr) + body); stats['capped'] += 1
print(stats)
for p in problems[:40]: print(*p)
if len(problems) > 40: print('...', len(problems) - 40, 'more')
