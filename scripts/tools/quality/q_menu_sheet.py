#!/usr/bin/env python3
"""Before/after sheet for the menu screen pass: baseline frames (docs/quality/baseline/screens) next to
docs/quality/after/menu. Run with the qshot venv (Pillow): ~/.venvs/qshot/bin/python scripts/tools/quality/q_menu_sheet.py"""
import os
from PIL import Image, ImageDraw
ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "../../.."))
B = os.path.join(ROOT, "docs/quality/baseline/screens")
A = os.path.join(ROOT, "docs/quality/after/menu")
PAIRS = [("splash", "01_boot_splash_mascot", "01_boot_splash"), ("loader", "03_boot_loader_title", "02_boot_loader"),
         ("first launch", "04_start_first_launch", "03_start_new_player"), ("saved run", "80_start_with_continue", "07_start_with_continue"),
         ("settings", "09_settings", "09_settings"), ("languages", "11_language_list", "10_language_list"),
         ("iOS", "82_start_ios_layout", "15_start_ios")]
H = 620
def find(d, stem):
    for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if f.startswith(stem) or f[3:].startswith(stem[3:]) and f.endswith(".jpg") and stem[3:] in f:
            return os.path.join(d, f)
    return None
for size in ["small", "tall", "tablet"]:
    cells = []
    for label, b, a in PAIRS:
        for tag, path in (("before", find(os.path.join(B, size), b)), ("after", find(os.path.join(A, size), a))):
            if path:
                im = Image.open(path); im = im.resize((int(im.width * H / im.height), H))
                cells.append((f"{label} {tag}", im))
    w = max(c[1].width for c in cells)
    S = Image.new("RGB", (len(cells) * (w + 8), H + 30), "white"); d = ImageDraw.Draw(S)
    for i, (t, im) in enumerate(cells):
        S.paste(im, (i * (w + 8), 30)); d.text((i * (w + 8) + 4, 8), t, fill="black")
    out = os.path.join(A, f"before_after_{size}.jpg"); S.save(out, quality=85); print(out)
