#!/usr/bin/env python3
"""Before / after sheets for the online screens (dev only).

    ~/.venvs/qshot/bin/python scripts/tools/quality/q_online_sheet.py [size]

Pairs docs/quality/baseline/screens/<size>/NN_<state>.jpg with
docs/quality/after/online/<size>/NN_<state>.jpg by state name and writes
docs/quality/after/online/sheets/before_after_<size>_<k>.jpg (6 pairs per sheet),
plus lang_<state>.jpg (tall en / de / he / ja side by side) for a few key states.
"""
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
BASE = os.path.join(ROOT, "docs/quality/baseline/screens")
AFTER = os.path.join(ROOT, "docs/quality/after/online")
OUT = os.path.join(AFTER, "sheets")
CELL_H = 900
LABEL_H = 44
PAD = 10
PER = 6
LANG_STATES = ["16_leaderboard_populated", "25_coop_menu", "34_coop_friend_room_code_qr", "05_first_launch_name_prompt", "96_act1_story_beat_2", "26_coop_play_now_searching"]


def font(px):
    for p in ["/System/Library/Fonts/Supplemental/Arial Bold.ttf", "/System/Library/Fonts/Helvetica.ttc"]:
        if os.path.exists(p):
            return ImageFont.truetype(p, px)
    return ImageFont.load_default()


def state_of(fname):
    return re.sub(r"^\d+b?_", "", os.path.splitext(fname)[0])


def fit(img):
    w = int(img.width * CELL_H / img.height)
    return img.resize((w, CELL_H))


def cell(path, label):
    img = fit(Image.open(path).convert("RGB")) if path else Image.new("RGB", (int(CELL_H * 0.56), CELL_H), (40, 40, 40))
    c = Image.new("RGB", (img.width, img.height + LABEL_H), (24, 24, 28))
    c.paste(img, (0, LABEL_H))
    ImageDraw.Draw(c).text((8, 8), label, fill=(255, 215, 80), font=font(24))
    return c


def sheet(cells, cols, path):
    w = max(x.width for x in cells)
    h = max(x.height for x in cells)
    rows = (len(cells) + cols - 1) // cols
    out = Image.new("RGB", (cols * (w + PAD) + PAD, rows * (h + PAD) + PAD), (12, 12, 14))
    for i, c in enumerate(cells):
        out.paste(c, (PAD + (i % cols) * (w + PAD), PAD + (i // cols) * (h + PAD)))
    out.save(path, quality=84)
    print("wrote", path)


def main():
    size = sys.argv[1] if len(sys.argv) > 1 else "tall"
    os.makedirs(OUT, exist_ok=True)
    before = {state_of(f): os.path.join(BASE, size, f) for f in os.listdir(os.path.join(BASE, size)) if f.endswith(".jpg")}
    afters = sorted((f for f in os.listdir(os.path.join(AFTER, size)) if f.endswith(".jpg")), key=lambda f: (int(re.match(r"\d+", f).group()), f))
    cells = []
    for f in afters:
        st = state_of(f)
        cells.append(cell(before.get(st), "BEFORE " + st[:26]))
        cells.append(cell(os.path.join(AFTER, size, f), "AFTER " + st[:27]))
    for k in range(0, len(cells), PER * 2):
        sheet(cells[k:k + PER * 2], 4, os.path.join(OUT, "before_after_%s_%d.jpg" % (size, k // (PER * 2) + 1)))
    for st in LANG_STATES:
        row = []
        for lang in ["tall", "tall-de", "tall-he", "tall-ja"]:
            p = os.path.join(AFTER, lang, st + ".jpg")
            row.append(cell(p if os.path.exists(p) else None, lang + " " + st[:22]))
        sheet(row, 4, os.path.join(OUT, "lang_%s.jpg" % st))


if __name__ == "__main__":
    main()
