#!/usr/bin/env python3
"""Contact sheets for the quality baseline walkthrough (Pillow).
Usage: <python with Pillow> scripts/tools/quality/qwalk_sheets.py [walkthrough_dir]
Per run: one sheet of screen/overlay changes, then play sheets (<= 15 cells each,
cell height 800 px, every cell labelled with run, game time and label)."""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

D = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "../../../docs/quality/baseline/walkthrough")
D = os.path.normpath(D)
FR, SH = D + "/frames", D + "/sheets"
os.makedirs(SH, exist_ok=True)
CELL_H, COLS, MAXC, BAND = 800, 5, 15, 64
try:
    FONT = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 26)
except Exception:
    FONT = ImageFont.load_default()

frames = [json.loads(l) for l in open(D + "/frames.jsonl") if l.strip()]
frames = [f for f in frames if os.path.getsize(os.path.join(FR, f["file"])) > 0]
frames.sort(key=lambda f: f["t"])
prev = None
for f in frames:
    lab = f["label"]
    f["periodic"] = prev is not None and lab == prev and not lab.endswith("_settled")
    if not lab.endswith("_settled"):
        prev = lab

def mmss(s):
    s = int(s); return "%d:%02d" % (s // 60, s % 60)

def sheet(cells, name, title):
    if not cells: return None
    im0 = Image.open(os.path.join(FR, cells[0]["file"]))
    cw = int(im0.width * CELL_H / im0.height)
    rows = (len(cells) + COLS - 1) // COLS
    W, H = COLS * cw + (COLS + 1) * 8, rows * (CELL_H + BAND + 8) + 8 + 50
    out = Image.new("RGB", (W, H), (24, 24, 28))
    dr = ImageDraw.Draw(out)
    dr.text((10, 12), title, fill=(255, 255, 255), font=FONT)
    for i, c in enumerate(cells):
        im = Image.open(os.path.join(FR, c["file"])).convert("RGB").resize((cw, CELL_H), Image.LANCZOS)
        x = 8 + (i % COLS) * (cw + 8); y = 50 + (i // COLS) * (CELL_H + BAND + 8)
        out.paste(im, (x, y))
        dr.text((x + 4, y + CELL_H + 4), "run %d  game %s  launch %ss" % (c["run"], mmss(c["run_t"]), int(c["t"])), fill=(255, 230, 120), font=FONT)
        dr.text((x + 4, y + CELL_H + 34), c["label"][:24], fill=(200, 230, 255), font=FONT)
    p = os.path.join(SH, name)
    out.save(p, quality=85)
    return p

made = []
for run in sorted(set(f["run"] for f in frames)):
    fr = [f for f in frames if f["run"] == run]
    scr = [f for f in fr if not f["periodic"]]
    # prefer settled frames: drop an immediate frame when its settled twin exists
    settled = {f["label"][:-8] for f in scr if f["label"].endswith("_settled")}
    scr = [f for f in scr if f["label"] in ("start_screen_idle",) or f["label"].endswith("_settled") or f["label"] not in settled]
    for k in range(0, len(scr), MAXC):
        made.append(sheet(scr[k:k + MAXC], "run%d_screens_%d.jpg" % (run, k // MAXC + 1), "Run %d: screen and overlay changes (%d/%d)" % (run, k // MAXC + 1, (len(scr) - 1) // MAXC + 1)))
    per = [f for f in fr if f["periodic"] and f["label"] == "play"]
    if per:
        n_sheets = max(1, min(4, (len(per) + 29) // 30))
        step = len(per) / float(n_sheets * MAXC)
        pick = [per[int(i * step)] for i in range(min(len(per), n_sheets * MAXC))]
        for k in range(0, len(pick), MAXC):
            made.append(sheet(pick[k:k + MAXC], "run%d_play_%d.jpg" % (run, k // MAXC + 1), "Run %d: play, sampled from %d frames taken every 2 s (%d/%d)" % (run, len(per), k // MAXC + 1, n_sheets)))
for m in made:
    if m: print(m)
