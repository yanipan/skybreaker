#!/usr/bin/env python3
"""Store screenshots for Skybreaker 1.1.2 (co-op, talking bosses, the Sky Race story, new logo).

Reuses the layout of compose_store_shots.py (headline band, gold brand line) on new masters
captured by ShotDirector at the current store sizes:
  Godot --path . --position 0,0 -- --shots=phone69 --shotsize=1320x2868
  Godot --path . --position 0,0 -- --shots=tablet13 --shotsize=2064x2752
  Godot --path . --position 0,0 -- --shots=tablet_android_v2 --shotsize=1600x2560
(each with HOME=<scratch> so the real save is never touched).

Writes assets/store/screenshots/v1_1_2/<device>/0N_<slug>.png (RGB, no alpha).
Run with Pillow: ~/.venvs/qshot/bin/python scripts/tools/compose_store_shots_v1_1_2.py
Every caption must stay TRUE for the shipped build (no "offline", no "no tracking", no "fly alone").
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose_store_shots as base  # noqa: E402

OUT = os.path.join(base.SHOTS, "v1_1_2")

base.DEVICES = [
    {"folder": "ios_phone", "w": 1320, "h": 2868, "master": "phone69"},
    {"folder": "ios_tablet", "w": 2064, "h": 2752, "master": "tablet13"},
    {"folder": "android_phone", "w": 1080, "h": 2340, "master": "phone69"},
    {"folder": "android_tablet", "w": 1600, "h": 2560, "master": "tablet_android_v2"},
]

base.BEATS = [
    {"slug": "01_sky_race", "pick": "01_title", "shift": 0.15, "brand": False,
     "head": "A HAND-PAINTED SPACE SHOOTER", "sub": "24 sectors. 8 bosses. One big sky race."},
    {"slug": "02_coop", "pick": "09_coop_c", "shift": 0.0,
     "head": "FLY TOGETHER IN CO-OP", "sub": "Team up with a friend, or tap Play now."},
    {"slug": "03_bosses", "pick": "06_boss_b", "shift": 0.0,
     "head": "BOSSES THAT TALK BACK", "sub": "Every boss ship has its own pilot."},
    {"slug": "04_story", "pick": "08_story_c", "shift": 0.0, "brand": False,
     "head": "THE GREAT SKY RACE", "sub": "A painted story in 20 languages."},
    {"slug": "05_weapons", "pick": "03_chaos_b", "shift": 0.0,
     "head": "THREE WEAPONS. ONE THUMB.", "sub": "Phaser. Plasma Beam. Homing Missiles."},
    {"slug": "06_beam", "pick": "04_beam_b", "shift": 0.0,
     "head": "POWER UP TO LEVEL 30", "sub": "Every weapon grows as you fly."},
    {"slug": "07_shop", "pick": "07_shop", "shift": 0.17, "brand": False,
     "head": "UPGRADE AT THE STARBASE", "sub": "Coins come from flying. No ads, no purchases."},
    {"slug": "08_join_a_friend", "pick": "10_coop_menu", "shift": 0.06,
     "head": "PLAY NOW OR JOIN A FRIEND", "sub": "Send a code or a link. No chat."},
]

base.PICK_OVERRIDES = {}


def main():
    outs = []
    for dev in base.DEVICES:
        os.makedirs(os.path.join(OUT, dev["folder"]), exist_ok=True)
        for beat in base.BEATS:
            img = base.compose(dev, beat)
            assert img.size == (dev["w"], dev["h"]) and img.mode == "RGB"
            p = os.path.join(OUT, dev["folder"], beat["slug"] + ".png")
            img.save(p, optimize=True)
            outs.append(p)
            print("wrote", os.path.relpath(p, base.ROOT), img.size)
    if len(sys.argv) > 1:
        os.makedirs(sys.argv[1], exist_ok=True)
        base.contact_sheet(outs, os.path.join(sys.argv[1], "v1_1_2_all.png"), thumb_w=240, cols=8)


if __name__ == "__main__":
    main()
