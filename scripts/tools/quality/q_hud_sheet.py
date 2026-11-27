#!/usr/bin/env python3
"""Before / after sheet for the hud screen pass: baseline frame (docs/quality/baseline/screens/<size>) next to
the new frame (docs/quality/after/hud/<size>), one row per state, per size.
Run: ~/.venvs/qshot/bin/python scripts/tools/quality/q_hud_sheet.py"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
BASE = os.path.join(ROOT, "docs/quality/baseline/screens")
AFTER = os.path.join(ROOT, "docs/quality/after/hud")
PAIRS = [
    ("55_hud_sector1_start", "01_hud_sector1_start"),
    ("60_wheel_beam_held", "03_guide_hold_to_fire"),
    ("58_hud_combo_callout", "04_hud_midfight_callout_popups"),
    ("65_hud_low_health", "05_low_hull"),
    ("66_pause_menu", "06_pause"),
    ("99_ship_destroyed_lives_left", "07_death_lives_left"),
    ("68_warp_sector_complete", "08_warp_tally"),
    ("81_continue_countdown", "11_countdown"),
    ("103_game_over", "13_game_over"),
    ("109_victory_card", "14_victory"),
]
H = 560


def load(path):
    if not os.path.exists(path):
        return None
    im = Image.open(path).convert("RGB")
    return im.resize((int(im.width * H / im.height), H))


for size in ["small", "tall", "tablet", "tall-de", "tall-he", "tall-ja"]:
    rows = []
    for b, a in PAIRS:
        bi = load(os.path.join(BASE, size, b + ".jpg"))
        ai = load(os.path.join(AFTER, size, a + ".jpg"))
        if ai is None:
            continue
        rows.append((b, a, bi, ai))
    if not rows:
        continue
    w1 = max((r[2].width if r[2] else r[3].width) for r in rows)
    w2 = max(r[3].width for r in rows)
    sheet = Image.new("RGB", (w1 + w2 + 60, len(rows) * (H + 40) + 20), (20, 24, 40))
    d = ImageDraw.Draw(sheet)
    y = 10
    for b, a, bi, ai in rows:
        d.text((20, y), "BEFORE " + b, fill=(200, 200, 220))
        d.text((w1 + 40, y), "AFTER " + a, fill=(255, 220, 90))
        if bi:
            sheet.paste(bi, (20, y + 20))
        else:
            d.text((20, y + 60), "(no baseline frame)", fill=(160, 160, 160))
        sheet.paste(ai, (w1 + 40, y + 20))
        y += H + 40
    out = os.path.join(AFTER, "before_after_%s.jpg" % size)
    sheet.save(out, quality=82)
    print(out, sheet.size)
