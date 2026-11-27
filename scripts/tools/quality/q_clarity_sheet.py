#!/usr/bin/env python3
"""Clarity pass (27/11) before/after sheets: one sheet per size / language, each row = one fixed point,
before (docs/quality/after_r2/screens) on the left, after (docs/quality/after/clarity) on the right.
Output: docs/quality/after/clarity/compare_<sub>.jpg. Needs Pillow (~/.venvs/qshot/bin/python)."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
BEFORE = os.path.join(ROOT, "docs/quality/after_r2/screens")
AFTER = os.path.join(ROOT, "docs/quality/after/clarity")
# (label, before frame, after frame)
EN = [
    ("1-2 HUD words, wheel LV, torpedo pips", "55_hud_sector1_start", "01_hud_sector1_start"),
    ("6 fire guide off ship and buttons", "119_guide_hold_to_fire", "03_guide_hold_to_fire_ship_low"),
    ("3+6 torpedo guide", "121_guide_torpedo", "04_guide_torpedo_ship_low"),
    ("4 pickups face the camera", "57_hud_midfight_pickups", "05_pickups_on_field"),
    ("4 collect word", "59_hud_pickup_popup", "06_pickup_taken_beam"),
    ("5 stick", "64_joystick_active", "01_hud_sector1_start"),
    ("7 starbase one message", "71_starbase_arrival", "08_starbase_one_message"),
    ("8 cannot afford", "76_shop_cannot_afford", "09_shop_cannot_afford"),
    ("8 gain chip", "73_shop_just_bought", "10_shop_gain_chip"),
    ("9 boss hint + score", "89_boss_shell_plates", "11_boss_entry_hint_and_name"),
    ("9 beam hint", "83_boss_entry", "13_boss_beam_gift_hint"),
    ("10 leaderboard", "16_leaderboard_populated", "14_leaderboard_your_row_goal"),
]
LANG = [
    ("HUD", "06_hud", "01_hud_sector1_start"),
    ("guide", "15_guide_in_play", "03_guide_hold_to_fire_ship_low"),
    ("starbase", "07_starbase_arrival", "08_starbase_one_message"),
    ("cannot afford", "17_shop_cannot_afford", "09_shop_cannot_afford"),
    ("collect word", None, "06_pickup_taken_torpedo"),
    ("boss", None, "11_boss_entry_hint_and_name"),
]
H = 900


def load(path):
    if path is None or not os.path.exists(path):
        im = Image.new("RGB", (415, H), (40, 40, 40))
        ImageDraw.Draw(im).text((20, H // 2), "no before frame", fill=(200, 200, 200))
        return im
    im = Image.open(path).convert("RGB")
    return im.resize((int(im.width * H / im.height), H))


def sheet(sub, before_dir, rows, chunk):
    for part in range(0, len(rows), chunk):
        pairs = []
        for label, b, a in rows[part:part + chunk]:
            bi = load(os.path.join(before_dir, b + ".jpg") if b else None)
            ai = load(os.path.join(AFTER, sub, a + ".jpg"))
            pairs.append((label, bi, ai))
        w = max(p[1].width + p[2].width for p in pairs) + 30
        out = Image.new("RGB", (w * len(pairs), H + 50), (12, 18, 40))
        d = ImageDraw.Draw(out)
        try:
            f = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 26)
        except OSError:
            f = ImageFont.load_default()
        for i, (label, bi, ai) in enumerate(pairs):
            x = i * w
            d.text((x + 10, 10), label + "   (before | after)", fill=(255, 210, 60), font=f)
            out.paste(bi, (x + 5, 48))
            out.paste(ai, (x + 10 + bi.width, 48))
        name = "compare_%s_%d.jpg" % (sub, part // chunk + 1)
        out.save(os.path.join(AFTER, name), quality=82)
        print(name)


for size, bdir in [("tall", "tall"), ("small", "small"), ("tablet", "tablet")]:
    if os.path.isdir(os.path.join(AFTER, size)):
        sheet(size, os.path.join(BEFORE, bdir), EN, 4)
for lang in ["he", "ja"]:
    sub = "tall-" + lang
    if os.path.isdir(os.path.join(AFTER, sub)):
        sheet(sub, os.path.join(BEFORE, sub), LANG, 3)
