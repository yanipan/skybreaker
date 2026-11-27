#!/usr/bin/env python3
"""TIMELINE.md for a quality walkthrough, numbers side by side with the baseline walkthrough.

    qwalk_timeline.py <walkthrough_dir> [baseline_walkthrough_dir]

Reads events.jsonl / texts.jsonl of both runs (written by qwalk_driver.gd) and writes
<walkthrough_dir>/TIMELINE.md. Text below "<!-- manual -->" in an existing TIMELINE.md is kept.
Plain record, no advice.
"""
import json
import os
import re
import sys

CONTROL_WORDS = re.compile(r"\b(DRAG|HOLD|TAP|SLIDE|FIRE WHEEL|FLY HERE|TOUCH|SKIP|SWIPE|THUMB|STICK|JOYSTICK|WHEEL)\b", re.I)


def load(d, name):
    p = os.path.join(d, name)
    if not os.path.exists(p):
        return []
    return [json.loads(l) for l in open(p, errors="replace") if l.strip()]


def first(ev, run, key):
    for e in ev:
        if e.get("run") == run and e["ev"] == key:
            return e
    return None


def f1(x):
    return "" if x is None else ("%.1f" % x)


def play_start(ev, run):
    e = first(ev, run, "first_play_screen")
    return e["t"] if e else None


def sector_reached(ev, tx, run):
    """From the game over card ("SECTOR n REACHED"), else the highest "Sector n:" banner first seen in the run."""
    for e in ev:
        if e.get("run") == run and e["ev"] == "game_over_card":
            for t in e.get("texts", []):
                m = re.search(r"SECTOR (\d+) REACHED", t)
                if m:
                    return m.group(1) + " (card)"
    best = 0
    for t in tx:
        if t.get("run") == run:
            for m in re.finditer(r"(?:SECTOR|Sector) (\d+)(?: REACHED|:)", str(t.get("text", ""))):
                best = max(best, int(m.group(1)))
    return "%d (banners)" % max(best, 1)


def run_metrics(ev, run, tx=()):
    t0 = play_start(ev, run)
    m = {}
    m["gameplay starts at t (s)"] = f1(t0)
    for k, lab in [("enemy_on_screen", "first enemy on screen"), ("shot_fired", "first shot"), ("kill", "first kill"),
                   ("damage", "first damage"), ("death", "first death"), ("pickup_collected", "first pickup collected"),
                   ("starbase_on_screen", "first starbase on screen"), ("boss_on_screen", "first boss on screen")]:
        e = first(ev, run, "first_" + k)
        m[lab + " (game s)"] = f1(e["run_t"]) if e else "never"
    st = first(ev, run, "run_stats") or {}
    end = first(ev, run, "run_end") or first(ev, run, "run_cap_reached") or {}
    m["run length (game s)"] = f1(st.get("run_t"))
    m["ended by"] = "game over" if first(ev, run, "run_end") else ("8 min cap" if first(ev, run, "run_cap_reached") else "?")
    m["score"] = str(st.get("score", ""))
    m["sector reached"] = sector_reached(ev, tx, run)
    for k in ["deaths", "kills", "pickups", "damage_events"]:
        m[k.replace("_", " ")] = str(st.get(k, ""))
    m["shop visits"] = str(len([e for e in ev if e.get("run") == run and e["ev"] == "shop_open"]))
    m["purchases tried"] = str(len([e for e in ev if e.get("run") == run and e["ev"] == "shop_buy_attempt"]))
    m["guides shown"] = str(len([e for e in ev if e.get("run") == run and e["ev"] == "guide_shown"]))
    m["frames identical to the previous one under a new label (window not drawing, or a still paused screen)"] = str(len([e for e in ev if e.get("run") == run and e["ev"] == "stale_frame"]))
    m["focus pauses (test noise)"] = str(len([e for e in ev if e.get("run") == run and e["ev"] == "unrequested_pause_focus_loss"]))
    return m


def launch_metrics(ev):
    m = {}
    for lab, key in [("splash on screen", "splash"), ("title / loader", "title_loader"), ("start screen", "start")]:
        e = next((x for x in ev if x["ev"] == "screen" and x.get("to") == key), None)
        m[lab + " (t s)"] = f1(e["t"] if e else None)
    e = next((x for x in ev if x["ev"] == "start_screen_interactive"), None)
    m["start screen interactive (t s)"] = f1(e["t"] if e else None)
    e = next((x for x in ev if x["ev"] == "tap"), None)
    m["first tap (t s)"] = "%s (%s)" % (f1(e["t"]), e.get("what", "")) if e else ""
    e = next((x for x in ev if x["ev"] == "screen" and x.get("to") == "cutscene"), None)
    m["intro cutscene starts (t s)"] = f1(e["t"] if e else None)
    t0 = play_start(ev, 1)
    m["first gameplay frame (t s)"] = f1(t0)
    if e and t0:
        m["intro length (s)"] = f1(t0 - e["t"])
    e = next((x for x in ev if x["ev"] == "taps_launch_to_gameplay"), None)
    m["taps from launch to gameplay"] = str(e["taps"]) if e else ""
    return m


def side_by_side(title, a, b, la="baseline", lb="after_r1"):
    keys = list(a.keys()) + [k for k in b.keys() if k not in a]
    L = ["| %s | %s | %s |" % (title, la, lb), "|---|---|---|"]
    for k in keys:
        L.append("| %s | %s | %s |" % (k, a.get(k, "-"), b.get(k, "-")))
    return L


INTERESTING = {"first_enemy_on_screen", "first_shot_fired", "first_kill", "first_damage", "first_death", "first_pickup_collected",
               "first_fire_control_pressed", "first_starbase_on_screen", "first_boss_on_screen", "death", "shop_open",
               "shop_buy_attempt", "shop_after_buy", "shop_nothing_affordable", "guide_shown", "guide_closed", "naive_reaction",
               "unrequested_pause_focus_loss", "run_end", "run_cap_reached", "game_over_card", "tap", "tap_target_missing"}


def event_line(e):
    d = {k: v for k, v in e.items() if k not in ("t", "run", "run_t", "screen", "ev")}
    ev = e["ev"]
    if ev == "tap":
        return "tap: %s" % d.get("what", "")
    if ev == "guide_shown":
        return "guide shown: \"%s\" (%s)" % (d.get("text", ""), d.get("id", ""))
    if ev == "guide_closed":
        return "guide closed: %s after %s s" % (d.get("id", ""), d.get("up_secs", ""))
    if ev == "naive_reaction":
        return "naive reaction: %s. Reason: %s" % (d.get("action", ""), d.get("reason", ""))
    if ev == "unrequested_pause_focus_loss":
        return "focus pause (Mac window lost focus: test noise), RESUME tapped"
    if ev == "game_over_card":
        return "game over card: " + " / ".join('"%s"' % t.replace("\n", " ") for t in d.get("texts", []))
    if ev == "death":
        return "death (lives before: %s)" % d.get("lives_before", "")
    return ev.replace("_", " ") + ((" " + json.dumps(d, ensure_ascii=False)) if d else "")


def run_table(ev, run):
    L = ["| t (s) | game (s) | screen | event |", "|---|---|---|---|"]
    for e in ev:
        if e.get("run") != run or e["ev"] not in INTERESTING:
            continue
        L.append("| %.2f | %.1f | %s | %s |" % (e["t"], e.get("run_t", 0.0), e.get("screen", ""), event_line(e).replace("|", "/")))
    return L


def control_texts(tx):
    seen = []
    for t in tx:
        txt = str(t.get("text", ""))
        if CONTROL_WORDS.search(txt) and txt not in [s["text"] for s in seen]:
            seen.append(t)
    return seen


def main():
    d = os.path.abspath(sys.argv[1])
    here = os.path.dirname(os.path.abspath(__file__))
    b = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, "../../../docs/quality/baseline/walkthrough"))
    ev, tx = load(d, "events.jsonl"), load(d, "texts.jsonl")
    bev, btx = load(b, "events.jsonl"), load(b, "texts.jsonl")
    manual = ""
    tp = os.path.join(d, "TIMELINE.md")
    if os.path.exists(tp) and "<!-- manual -->" in open(tp).read():
        manual = open(tp).read().split("<!-- manual -->", 1)[1]
    ready = next((e for e in ev if e["ev"] == "driver_ready"), {})
    L = ["# First-session walkthrough: timeline (after_r1, generated)\n",
         "Plain record of one first session on the current working tree, numbers beside the baseline walkthrough "
         "(`%s`). No design advice. Generated by `scripts/tools/quality/qwalk_timeline.py` from `events.jsonl` / `texts.jsonl`.\n" % os.path.relpath(b, d),
         "- Window: %s; user data dir: `%s`" % (ready.get("window", "?"), ready.get("user_data_dir", "?")),
         "- `t` = seconds on the engine clock since the process started; `game` = seconds of unpaused play in the run.",
         "- Personas: run 1 naive (drags only; answers an on-screen guide about %s s after it appears, doing what it says), "
         "run 2 clumsy (holds the P wedge 3.5 s on / 1.2 s off, re-aims every 0.75 s), run 3 competent autopilot "
         "(fires all the time, dodges, collects, shops the cheapest affordable item)." % "2.0",
         "- Focus pauses: the game pauses itself when the Mac window loses focus; the driver taps RESUME. Test noise, not player actions.\n",
         "## Launch to first gameplay\n"]
    L += side_by_side("launch", launch_metrics(bev), launch_metrics(ev))
    L.append("")
    names = {1: "Run 1: naive (drag only)", 2: "Run 2: clumsy with fire", 3: "Run 3: competent autopilot"}
    L.append("## Runs side by side\n")
    for r in (1, 2, 3):
        L.append("### %s\n" % names[r])
        L += side_by_side("metric", run_metrics(bev, r, btx), run_metrics(ev, r, tx))
        L.append("")
    L.append("## Texts shown that explain a control\n")
    L.append("First time each text containing a control word (drag, hold, tap, slide, fire wheel, fly here, touch, skip, stick...) was on screen.\n")
    for lab, src in (("baseline", btx), ("after_r1", tx)):
        ct = control_texts(src)
        L.append("**%s** (%d):\n" % (lab, len(ct)))
        if not ct:
            L.append("none\n")
            continue
        L.append("| t (s) | run | game (s) | screen | text |")
        L.append("|---|---|---|---|---|")
        for t in ct:
            L.append("| %.2f | %s | %.1f | %s | %s |" % (t["t"], t["run"], t.get("run_t", 0.0), t.get("screen", ""), str(t["text"]).replace("\n", " ").replace("|", "/")))
        L.append("")
    L.append("## Guides and the naive pilot's reactions (after_r1)\n")
    g = [e for e in ev if e["ev"] in ("guide_shown", "guide_closed", "naive_reaction")]
    if g:
        L.append("| t (s) | run | game (s) | event |")
        L.append("|---|---|---|---|")
        for e in g:
            L.append("| %.2f | %s | %.1f | %s |" % (e["t"], e["run"], e.get("run_t", 0.0), event_line(e).replace("|", "/")))
    else:
        L.append("no guide was shown")
    L.append("")
    L.append("## Game over cards\n")
    L.append("| run | baseline (run end) | after_r1 card texts |")
    L.append("|---|---|---|")
    for r in (1, 2, 3):
        be = first(bev, r, "run_end")
        ae = [e for e in ev if e.get("run") == r and e["ev"] == "game_over_card"]
        L.append("| %d | %s | %s |" % (r, ("score %s, sector %s" % (be["score"], be["sector"])) if be else "-",
                                     " / ".join('"%s"' % t.replace("\n", " ") for t in ae[0]["texts"]) if ae else "no card (run did not end in game over)"))
    L.append("")
    for r in (1, 2, 3):
        L.append("## %s: events (after_r1)\n" % names[r])
        L += run_table(ev, r)
        L.append("")
    L.append("## Raw data\n")
    nf = len(os.listdir(os.path.join(d, "frames"))) if os.path.isdir(os.path.join(d, "frames")) else 0
    L.append("`events.jsonl` (every event), `texts.jsonl` (first time each text was on screen, digits folded), "
             "`frames.jsonl` + `frames/` (%d JPEG frames), `sheets/` (contact sheets, `qwalk_sheets.py`).\n" % nf)
    L.append("<!-- manual -->" + (manual if manual else "\n"))
    open(tp, "w").write("\n".join(L))
    print(tp)


if __name__ == "__main__":
    main()
