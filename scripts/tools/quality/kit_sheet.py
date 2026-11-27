#!/usr/bin/env python3
"""Contact sheet for the UI kit gallery capture.   kit_sheet.py <out_dir>

Reads <out_dir>/<size>_<lang>_<page>.jpg and writes <out_dir>/kit_contact_sheet.jpg: one row per
size + language, one column per page (buttons, parts, popup, coach, fly), labelled. Also writes
<out_dir>/sheet_<size>.jpg (one size, 4 languages) for a closer look.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

SIZES = ["small", "tall", "tablet"]
LANGS = ["en", "de", "he", "ja"]
PAGES = ["buttons", "more", "parts", "popup", "coach", "fly"]


def font(sz):
    for f in ["/System/Library/Fonts/Supplemental/Arial Bold.ttf", "/System/Library/Fonts/Helvetica.ttc"]:
        if os.path.exists(f):
            return ImageFont.truetype(f, sz)
    return ImageFont.load_default()


def sheet(out, sizes, cell_h, name):
    rows = [(s, l) for s in sizes for l in LANGS]
    cells = {}
    cell_w = 0
    for s, l in rows:
        for p in PAGES:
            path = os.path.join(out, "%s_%s_%s.jpg" % (s, l, p))
            if os.path.exists(path):
                im = Image.open(path).convert("RGB")
                w = int(im.width * cell_h / im.height)
                cells[(s, l, p)] = im.resize((w, cell_h), Image.LANCZOS)
                cell_w = max(cell_w, w)
    if not cells:
        return None
    pad, lab, left = 10, 34, 150
    W = left + len(PAGES) * (cell_w + pad) + pad
    H = lab + len(rows) * (cell_h + pad) + pad
    img = Image.new("RGB", (W, H), (24, 24, 30))
    d = ImageDraw.Draw(img)
    f = font(24)
    for j, p in enumerate(PAGES):
        d.text((left + j * (cell_w + pad) + 4, 4), p, fill=(255, 255, 255), font=f)
    for i, (s, l) in enumerate(rows):
        y = lab + i * (cell_h + pad)
        d.text((8, y + cell_h // 2 - 26), s, fill=(255, 210, 60), font=f)
        d.text((8, y + cell_h // 2 + 4), l, fill=(255, 255, 255), font=f)
        for j, p in enumerate(PAGES):
            c = cells.get((s, l, p))
            if c is not None:
                img.paste(c, (left + j * (cell_w + pad), y))
    path = os.path.join(out, name)
    img.save(path, quality=85)
    return path


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "docs/quality/kit"
    print("sheet", sheet(out, SIZES, 420, "kit_contact_sheet.jpg"))
    for s in SIZES:
        print("sheet", sheet(out, [s], 900, "sheet_%s.jpg" % s))


if __name__ == "__main__":
    main()
