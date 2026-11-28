#!/usr/bin/env python3
"""Display round 2 (28/11) sheets. `grid <phase> <sub>`: all frames of one run on one sheet.
`compare <sub>`: before | after per state, two states per row. Output in docs/quality/after/clarity2/.
Needs Pillow (~/.venvs/qshot/bin/python)."""
import os, sys, glob
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
BASE = os.path.join(ROOT, "docs/quality/after/clarity2")
H = 760

def thumb(p):
    im = Image.open(p).convert("RGB")
    w = int(im.width * H / im.height)
    return im.resize((w, H))

def grid(phase, sub, cols=7):
    fs = sorted(glob.glob(os.path.join(BASE, phase, sub, "*.jpg")))
    ims = [thumb(f) for f in fs]
    w = ims[0].width
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGB", (w * cols, (H + 30) * rows), (20, 20, 20))
    d = ImageDraw.Draw(sheet)
    for i, (f, im) in enumerate(zip(fs, ims)):
        x, y = (i % cols) * w, (i // cols) * (H + 30)
        sheet.paste(im, (x, y + 30))
        d.text((x + 6, y + 8), os.path.basename(f)[:-4], fill=(255, 255, 0))
    out = os.path.join(BASE, "grid_%s_%s.jpg" % (phase, sub))
    sheet.save(out, quality=82)
    print(out)

def compare(sub):
    fs = sorted(glob.glob(os.path.join(BASE, "after", sub, "*.jpg")))
    pairs = []
    for f in fs:
        b = os.path.join(BASE, "before", sub, os.path.basename(f))
        pairs.append((os.path.basename(f)[:-4], b if os.path.exists(b) else None, f))
    a0 = thumb(fs[0])
    w = a0.width
    per = 2
    rows = (len(pairs) + per - 1) // per
    sheet = Image.new("RGB", (w * 2 * per + 20 * (per - 1), (H + 30) * rows), (20, 20, 20))
    d = ImageDraw.Draw(sheet)
    for i, (name, b, a) in enumerate(pairs):
        x0, y = (i % per) * (w * 2 + 20), (i // per) * (H + 30)
        if b:
            sheet.paste(thumb(b), (x0, y + 30))
        sheet.paste(thumb(a), (x0 + w, y + 30))
        d.text((x0 + 6, y + 8), name + "   BEFORE | AFTER", fill=(255, 255, 0))
    out = os.path.join(BASE, "compare_%s.jpg" % sub)
    sheet.save(out, quality=82)
    print(out)

if __name__ == "__main__":
    if sys.argv[1] == "grid":
        grid(sys.argv[2], sys.argv[3])
    else:
        compare(sys.argv[2])
