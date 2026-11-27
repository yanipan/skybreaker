#!/usr/bin/env python3
"""Contact sheets + SCREENS_INDEX.md for the quality-pass capture.

    qshot_sheets.py <out_dir> [baseline_dir]

baseline_dir (default: env QSHOT_BASELINE, else docs/quality/baseline next to this repo) adds
  <out_dir>/sheets/pairs_<run>_<k>.jpg   BEFORE (baseline) | AFTER (this capture) per state, 8 pairs per sheet
and the removed / new state lists to the index.

Reads <out_dir>/screens/<run>/manifest.json + capture.log written by
qshot_director.gd and writes:
  <out_dir>/sheets/<run>_<k>.jpg      max 12 labelled cells per sheet
  <out_dir>/sheets/compare_<state>.jpg three sizes side by side for key screens
  <out_dir>/sheets/compare_lang_<state>.jpg  tall phone en/de/he/ja side by side
  <out_dir>/SCREENS_INDEX.md          table + log errors; text below "<!-- manual -->"
                                      in an existing index is kept.
"""
import json
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

SIZES = ["small", "tall", "tablet"]
LABEL_H = 56
CELL_H = 1000          # phones: cells must be >= 900 px tall to keep text readable
PAD = 12
COLS = 4
PER_SHEET = 12
KEY_STATES = {
    "start": ["start_with_continue"],
    "settings": ["settings"],
    "shop": ["shop_top"],
    "hud": ["hud_midfight_pickups"],
    "game_over": ["game_over"],
}
LANG_KEY = ["start", "settings", "language_list", "shop_top", "pause_menu", "game_over"]


def font(sz):
    for f in ["/System/Library/Fonts/Supplemental/Arial Bold.ttf", "/System/Library/Fonts/Helvetica.ttc",
              "/Library/Fonts/Arial.ttf"]:
        if os.path.exists(f):
            try:
                return ImageFont.truetype(f, sz)
            except OSError:
                pass
    return ImageFont.load_default()


def load_runs(out):
    runs = {}
    sdir = os.path.join(out, "screens")
    if not os.path.isdir(sdir):
        return runs
    for name in sorted(os.listdir(sdir)):
        mf = os.path.join(sdir, name, "manifest.json")
        if os.path.exists(mf):
            with open(mf) as f:
                runs[name] = json.load(f)
    return runs


def cell(path, label, h=CELL_H, flag=""):
    im = Image.open(path).convert("RGB")
    w = round(im.width * h / im.height)
    im = im.resize((w, h), Image.LANCZOS)
    c = Image.new("RGB", (w, h + LABEL_H), (20, 20, 26))
    c.paste(im, (0, LABEL_H))
    d = ImageDraw.Draw(c)
    d.text((10, 10), label + flag, fill=(255, 230, 90), font=font(30))
    return c


def grid(cells, cols):
    cw = max(c.width for c in cells)
    ch = max(c.height for c in cells)
    rows = (len(cells) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cw + (cols + 1) * PAD, rows * ch + (rows + 1) * PAD), (8, 8, 12))
    for i, c in enumerate(cells):
        sheet.paste(c, (PAD + (i % cols) * (cw + PAD), PAD + (i // cols) * (ch + PAD)))
    return sheet


PAIRS_PER_SHEET = 8
PAIR_COLS = 4
PAIR_H = 1000


def pair_cell(before, after, state, run):
    """BEFORE | AFTER side by side, labelled; a missing side is a grey box saying why."""
    ims = [None, None]
    tags = ["BEFORE", "AFTER"]
    for i, path in enumerate((before, after)):
        if path and os.path.exists(path):
            ims[i] = cell(path, "%s  %s" % (tags[i], os.path.basename(path)[:-4]), h=PAIR_H)
    for i in range(2):
        if ims[i] is None:
            other = ims[1 - i]
            c = Image.new("RGB", (other.width if other else 560, PAIR_H + LABEL_H), (40, 40, 48))
            ImageDraw.Draw(c).text((10, 10), "%s: %s" % (tags[i], "not in baseline (new)" if i == 0 else "not captured (removed)"),
                                   fill=(255, 140, 120), font=font(26))
            ims[i] = c
    W = ims[0].width + ims[1].width + 6
    H = ims[0].height + 52
    out = Image.new("RGB", (W, H), (60, 60, 70))
    d = ImageDraw.Draw(out)
    d.text((10, 8), "%s  /  %s" % (run, state), fill=(255, 255, 255), font=font(34))
    out.paste(ims[0], (0, 52))
    out.paste(ims[1], (ims[0].width + 6, 52))
    return out


def make_pairs(out, runs, base, base_runs):
    shdir = os.path.join(out, "sheets")
    made = []
    for name, m in runs.items():
        bm = base_runs.get(name)
        if not bm:
            continue
        bframes = {x["state"]: x for x in bm["frames"] if x.get("file")}
        aframes = [x for x in m["frames"] if x.get("file")]
        astates = {x["state"] for x in aframes}
        items = []
        for x in aframes:
            b = bframes.get(x["state"])
            items.append((os.path.join(base, "screens", name, b["file"]) if b else None,
                          os.path.join(out, "screens", name, x["file"]), x["state"]))
        for st, b in bframes.items():
            if st not in astates:
                items.append((os.path.join(base, "screens", name, b["file"]), None, st))
        for k in range(0, len(items), PAIRS_PER_SHEET):
            cells = [pair_cell(bp, ap, st, name) for bp, ap, st in items[k:k + PAIRS_PER_SHEET]]
            fn = "pairs_%s_%d.jpg" % (name, k // PAIRS_PER_SHEET + 1)
            grid(cells, min(PAIR_COLS, len(cells))).save(os.path.join(shdir, fn), quality=82)
            made.append(fn)
    return made


def make_sheets(out, runs):
    shdir = os.path.join(out, "sheets")
    os.makedirs(shdir, exist_ok=True)
    for f in os.listdir(shdir):
        if f.endswith(".jpg"):
            os.remove(os.path.join(shdir, f))
    made = []
    for name, m in runs.items():
        frames = [fr for fr in m["frames"] if fr.get("file")]
        for k in range(0, len(frames), PER_SHEET):
            chunk = frames[k:k + PER_SHEET]
            cells = []
            for fr in chunk:
                p = os.path.join(out, "screens", name, fr["file"])
                if os.path.exists(p):
                    flag = "  [forced]" if fr["how"] == "forced" else ""
                    cells.append(cell(p, fr["file"][:-4], flag=flag))
            if cells:
                fn = "%s_%d.jpg" % (name, k // PER_SHEET + 1)
                grid(cells, COLS).save(os.path.join(shdir, fn), quality=85)
                made.append(fn)
    for key, states in KEY_STATES.items():
        cells = []
        for size in SIZES:
            fr = find(runs.get(size), states)
            if fr:
                cells.append(cell(os.path.join(out, "screens", size, fr["file"]), "%s  %s" % (size, fr["file"][:-4]), h=1400))
        if cells:
            fn = "compare_%s.jpg" % key
            grid(cells, len(cells)).save(os.path.join(shdir, fn), quality=85)
            made.append(fn)
    lang_runs = ["tall"] + [r for r in runs if r.startswith("tall-")]
    for state in LANG_KEY:
        cells = []
        for r in lang_runs:
            fr = find(runs.get(r), [state])
            if fr:
                cells.append(cell(os.path.join(out, "screens", r, fr["file"]), "%s  %s" % (r, fr["file"][:-4]), h=1400))
        if len(cells) > 1:
            fn = "compare_lang_%s.jpg" % state
            grid(cells, len(cells)).save(os.path.join(shdir, fn), quality=85)
            made.append(fn)
    return made


def find(m, states):
    if not m:
        return None
    for st in states:
        for fr in m["frames"]:
            if fr["state"] == st and fr.get("file"):
                return fr
    return None


def log_errors(path):
    """Error lines grouped under the state that was being captured when they appeared."""
    out = []
    if not os.path.exists(path):
        return out
    where = "startup"
    with open(path, errors="replace") as f:
        for line in f:
            line = line.rstrip()
            if line.startswith("QSHOT_SECTION "):
                where = "section " + line.split(" ", 1)[1]
            elif line.startswith("QSHOT_SNAP "):
                where = "after " + line.split(" ")[1]
            elif re.match(r"^(SCRIPT ERROR|ERROR|WARNING):", line):
                out.append((where, line))
    return out


def md_index(out, runs, sheets, base=None, base_runs=None):
    old_manual = ""
    ip = os.path.join(out, "SCREENS_INDEX.md")
    if os.path.exists(ip):
        txt = open(ip).read()
        if "<!-- manual -->" in txt:
            old_manual = txt.split("<!-- manual -->", 1)[1]
    L = []
    L.append("# Skybreaker screens index (quality pass)\n")
    L.append("Generated by `scripts/tools/quality/capture_screens.sh` + `qshot_sheets.py`. "
             "Frames: `screens/<run>/NN_<state>.jpg` (JPEG q88, full size). Sheets: `sheets/`.\n")
    L.append("## Runs\n")
    L.append("| run | size wanted | frames | all frames at that size | canvas (visible rect) | log errors |")
    L.append("|---|---|---|---|---|---|")
    for name, m in runs.items():
        fr = [x for x in m["frames"] if x.get("file")]
        ok = all(x["ok"] for x in fr)
        vis = sorted(set(x.get("visible", "") for x in fr))
        errs = len(log_errors(os.path.join(out, "screens", name, "capture.log")))
        L.append("| %s | %dx%d | %d | %s | %s | %d |" % (name, m["want"][0], m["want"][1], len(fr), "yes" if ok else "NO",
                                                     ", ".join(vis), errs))
        for n in m.get("notes", []):
            L.append("|  | note: %s | | | | |" % n)
    L.append("")
    L.append("How column: **real** = reached with real touch / key / wheel input events only (from the previous state). "
             "**forced** = the tool called a function or set a value (the note says what); anything after that point is the game's own. "
             "In every gameplay frame the touch layer (fire wheel, torpedo, joystick, pause) is forced visible, because desktop builds "
             "hide it; Main lays the HUD out around the touch layer's pause button by itself (the tool only relayouts it once). "
             "No notch / safe-area insets are simulated (desktop safe area = full window).\n")
    # state table (main runs)
    order = []
    seen = set()
    for size in SIZES:
        for x in runs.get(size, {}).get("frames", []):
            if x["state"] not in seen:
                seen.add(x["state"])
                order.append(x)
    if base_runs:
        rel = os.path.relpath(base, out)
        bstates = []
        for size in SIZES:
            for x in base_runs.get(size, {}).get("frames", []):
                if x.get("file") and x["state"] not in bstates:
                    bstates.append(x["state"])
        astates = [x["state"] for x in order if x.get("file")]
        removed = [st for st in bstates if st not in astates]
        new = [x for x in order if x["state"] not in bstates]
        L.append("## Before / after\n")
        L.append("Baseline: `%s`. A state that exists in both keeps its baseline file name (`NN_<state>.jpg`), "
                 "so `%s/screens/<run>/<file>` and `screens/<run>/<file>` are the before / after pair. "
                 "Pair sheets: `sheets/pairs_<run>_<k>.jpg` (BEFORE left, AFTER right).\n" % (rel, rel))
        L.append("- States in both: %d" % len([st for st in bstates if st in astates]))
        L.append("- Removed (in the baseline, not reachable now): %s" % (", ".join("`%s`" % r for r in removed) if removed else "none"))
        L.append("- New (not in the baseline): %d\n" % len(new))
        if new:
            L.append("| new state | how | what it shows / what was forced |")
            L.append("|---|---|---|")
            for x in new:
                L.append("| %s | %s | %s |" % (x["state"], x["how"], x["note"].replace("|", "/")))
            L.append("")
        lang_b = [r for r in base_runs if r.startswith("tall-")]
        if lang_b:
            bl = {x["state"] for r in lang_b for x in base_runs[r]["frames"] if x.get("file")}
            al = {x["state"] for r in runs if r.startswith("tall-") for x in runs[r]["frames"] if x.get("file")}
            L.append("Language runs: removed %s; new %s.\n" % (", ".join(sorted(bl - al)) or "none", ", ".join(sorted(al - bl)) or "none"))
    L.append("## States (main runs)\n")
    L.append("| # | state | how | how it was reached / what was forced | " + " | ".join(SIZES) + " | tool notes |")
    L.append("|---|---|---|---|" + "---|" * len(SIZES) + "---|")
    for i, x in enumerate(order, 1):
        files = []
        issues = set()
        for size in SIZES:
            fr = None
            for y in runs.get(size, {}).get("frames", []):
                if y["state"] == x["state"]:
                    fr = y
            if fr and fr.get("file"):
                files.append("[%s](screens/%s/%s)%s" % (fr["file"].split("_")[0], size, fr["file"], "" if fr["ok"] else " SIZE!"))
                issues.update(fr.get("issues", []))
            elif fr:
                files.append("not reached")
            else:
                files.append("-")
        L.append("| %d | %s | %s | %s | %s | %s |" % (i, x["state"], x["how"], x["note"].replace("|", "/"), " | ".join(files),
                                                   "; ".join(sorted(issues))))
    L.append("")
    lang_runs = [r for r in runs if r.startswith("tall-")]
    if lang_runs:
        L.append("## Language runs (tall phone, 1290x2796)\n")
        L.append("| run | language | frames |")
        L.append("|---|---|---|")
        for r in lang_runs:
            m = runs[r]
            L.append("| %s | %s | %s |" % (r, m.get("lang", ""), ", ".join("[%s](screens/%s/%s)" % (x["file"][:-4], r, x["file"])
                                                                           for x in m["frames"] if x.get("file"))))
        L.append("")
    L.append("## Sheets\n")
    for s in sheets:
        L.append("- [%s](sheets/%s)" % (s, s))
    L.append("")
    L.append("## Errors and warnings in the capture logs\n")
    L.append("Grouped by the last capture step before the line appeared (`screens/<run>/capture.log` has the full text). "
             "Lines starting `ERROR: QSHOT` come from the capture tool itself, not the game.\n")
    for name in runs:
        errs = log_errors(os.path.join(out, "screens", name, "capture.log"))
        L.append("### %s (%d)\n" % (name, len(errs)))
        if not errs:
            L.append("none\n")
            continue
        L.append("```")
        for where, line in errs:
            L.append("[%s] %s" % (where, line[:220]))
        L.append("```\n")
    L.append("## Re-run\n")
    L.append("```")
    L.append("scripts/tools/quality/capture_screens.sh <out_dir>            # all: small tall tablet + de/he/ja at tall")
    L.append("scripts/tools/quality/capture_screens.sh <out_dir> tall lang  # only some runs, then sheets + index")
    L.append("~/.venvs/qshot/bin/python scripts/tools/quality/qshot_sheets.py <out_dir>   # sheets + index only")
    L.append("```\n")
    L.append("<!-- manual -->" + (old_manual if old_manual else "\n"))
    with open(ip, "w") as f:
        f.write("\n".join(L))


def main():
    out = os.path.abspath(sys.argv[1])
    here = os.path.dirname(os.path.abspath(__file__))
    base = sys.argv[2] if len(sys.argv) > 2 else os.environ.get("QSHOT_BASELINE", os.path.join(here, "../../../docs/quality/baseline"))
    base = os.path.abspath(base)
    runs = load_runs(out)
    base_runs = load_runs(base) if base != out and os.path.isdir(base) else {}
    sheets = make_sheets(out, runs)
    if base_runs:
        sheets += make_pairs(out, runs, base, base_runs)
    md_index(out, runs, sheets, base, base_runs)
    print("sheets: %d, runs: %s" % (len(sheets), ", ".join("%s=%d" % (k, len(v["frames"])) for k, v in runs.items())))


if __name__ == "__main__":
    main()
