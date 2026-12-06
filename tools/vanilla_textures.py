#!/usr/bin/env python3
"""Assemble the vanilla textures the game actually shows, for conversion to ETC2.
usage: vanilla_textures.py <Data Files dir> <bsa extract dir (with Morrowind/Tribunal/Bloodmoon subdirs)> <out dir>
OpenMW asks for every texture as .dds first (meshes name .tga/.bmp, Bethesda converted the archives to .dds), loose files
win over archives, and later archives over earlier ones. So per name: a loose .dds, else the last archive's .dds, else the
loose original (.tga/.bmp). Output: <out>/textures/<lowercase path>, keeping the chosen file's extension."""
import os, sys, shutil
data, bsadir, out = sys.argv[1:4]
chosen = {}  # base name (lowercase, no extension) -> (source path, extension)
for arc in ('Morrowind', 'Tribunal', 'Bloodmoon'):
    root = os.path.join(bsadir, arc, 'textures')
    for r, _, fs in os.walk(root):
        for f in fs:
            rel = os.path.relpath(os.path.join(r, f), root).lower()
            base, ext = os.path.splitext(rel)
            chosen[base] = (os.path.join(r, f), ext)
loose_root = os.path.join(data, 'Textures')
counts = {'loose dds': 0, 'archive dds': 0, 'loose original': 0}
loose = {}
for r, _, fs in os.walk(loose_root):
    for f in fs:
        rel = os.path.relpath(os.path.join(r, f), loose_root).lower()
        base, ext = os.path.splitext(rel)
        if ext not in ('.dds', '.tga', '.bmp'):
            continue
        loose.setdefault(base, {})[ext] = os.path.join(r, f)
for base, exts in loose.items():
    if '.dds' in exts:
        chosen[base] = (exts['.dds'], '.dds')
    elif base not in chosen:
        ext = '.tga' if '.tga' in exts else '.bmp'
        chosen[base] = (exts[ext], ext)
for base, (src, ext) in chosen.items():
    if src.startswith(loose_root):
        counts['loose dds' if ext == '.dds' else 'loose original'] += 1
    else:
        counts['archive dds'] += 1
    dst = os.path.join(out, 'textures', base + ext)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(src, dst)
print(len(chosen), 'textures:', counts)
