#!/usr/bin/env python3
"""Quality baseline: what takes the space in the newest .aab (read only).
Usage: python3 scripts/tools/quality/qmeasure_size.py builds/<file>.aab"""
import sys, zipfile, os, re, collections, glob, json
aab = sys.argv[1]
root = os.path.dirname(os.path.abspath(__file__)) + "/../../.."
root = os.path.normpath(root)
# imported file -> source path, via the .import sidecars
imp2src = {}
for f in glob.glob(root + "/**/*.import", recursive=True):
    if "/.godot/" in f or "/builds/" in f:
        continue
    try:
        txt = open(f, encoding="utf-8", errors="ignore").read()
    except Exception:
        continue
    for m in re.finditer(r'path(?:\.[a-z0-9_]+)?="res://(\.godot/imported/[^"]+)"', txt):
        imp2src[m.group(1)] = os.path.relpath(f[:-7], root)
z = zipfile.ZipFile(aab)
rows = []
for i in z.infolist():
    n = i.filename
    src = n
    m = re.match(r'^assetPackInstallTime/assets/(.*)$', n)
    if m:
        inner = m.group(1)
        src = imp2src.get(inner, inner)
    rows.append((n, src, i.file_size, i.compress_size))
tot_u = sum(r[2] for r in rows); tot_c = sum(r[3] for r in rows)
print(f"AAB {aab}: {os.path.getsize(aab)} bytes on disk, {len(rows)} entries, {tot_u} uncompressed, {tot_c} compressed")
def folder(src):
    if src.startswith("base/lib/"): return "native lib " + src.split("/")[2]
    if src.startswith("base/"): return "base (" + src.split("/")[1] + ")"
    parts = src.split("/")
    if parts[0] == "assets" and len(parts) > 2:
        return "/".join(parts[:3]) if parts[1] in ("sprites", "audio") and len(parts) > 3 else "/".join(parts[:2])
    if parts[0].startswith(".godot"): return ".godot (other)"
    return parts[0] if len(parts) > 1 else "(root files)"
def kind(src):
    ext = os.path.splitext(src)[1].lower()
    return ext or "(none)"
byf = collections.Counter(); byk = collections.Counter(); byfc = collections.Counter(); bykc = collections.Counter(); nf = collections.Counter(); nk = collections.Counter()
for n, src, u, c in rows:
    byf[folder(src)] += u; byfc[folder(src)] += c; nf[folder(src)] += 1
    byk[kind(src)] += u; bykc[kind(src)] += c; nk[kind(src)] += 1
print("\nBY FOLDER (uncompressed MB / compressed MB / files)")
for k, v in byf.most_common(30):
    print(f"  {k:45s} {v/1e6:8.2f} {byfc[k]/1e6:8.2f} {nf[k]:5d}")
print("\nBY SOURCE TYPE")
for k, v in byk.most_common(20):
    print(f"  {k:12s} {v/1e6:8.2f} {bykc[k]/1e6:8.2f} {nk[k]:5d}")
print("\nTOP 20 FILES (uncompressed MB, compressed MB, source)")
for n, src, u, c in sorted(rows, key=lambda r: -r[2])[:20]:
    print(f"  {u/1e6:7.2f} {c/1e6:7.2f}  {src}")
