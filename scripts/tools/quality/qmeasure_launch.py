#!/usr/bin/env python3
"""Launch time, N cold runs (fresh user dir each time). Mac numbers only.
  qmeasure_launch.py editor [N]   editor binary, real Boot flow via QWalk.tscn --qwalk=launch
  qmeasure_launch.py release [N]  release template + pck (QLAUNCHREL probe through Boot's smoke hook)
Env: QHOME (private home), REL_BIN (release template binary with <bin>.pck next to it)."""
import os, subprocess, sys, time, json, shutil, statistics
ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "../../.."))
QHOME = os.environ.get("QHOME", "/private/tmp/claude-501/-Users-yanivshimoy/61f99658-ad46-4c67-8b5e-4915b4f050e6/scratchpad/qa_home_B")
GODOT = "/Applications/Godot.app/Contents/MacOS/Godot"
mode = sys.argv[1]; n = int(sys.argv[2]) if len(sys.argv) > 2 else 5
res = []
for i in range(n):
    shutil.rmtree(QHOME, ignore_errors=True); os.makedirs(QHOME)
    env = dict(os.environ, HOME=QHOME)
    if mode == "editor":
        cmd = [GODOT, "--path", ROOT, "res://scenes/tools/quality/QWalk.tscn", "--", "--qwalk=launch", "--qnosize"]
        key = "QLAUNCH "
    else:
        cmd = [os.environ["REL_BIN"], "--", "--smoke=quality/QMeasureLaunch"]
        key = "QLAUNCHREL "
    t0 = time.time()
    p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env, text=True)
    rec = None; errs = []
    for line in p.stdout:
        if line.startswith(key):
            rec = json.loads(line[len(key):])
        if "SCRIPT ERROR" in line or line.startswith("ERROR"):
            errs.append(line.strip())
    p.wait(timeout=120)
    if rec is None:
        print("run", i + 1, "no result", errs[:3]); continue
    if mode == "editor":
        r = {"to_boot_first_frame_s": rec["boot_first_frame_unix"] - t0, "to_start_interactive_s": rec["start_interactive_unix"] - t0}
    else:
        r = {"to_first_frame_s": rec["first_frame_unix"] - t0, "to_startscreen_drawn_s": rec["start_drawn_unix"] - t0,
             "startscreen_load_ms": rec["startscreen_load_ms"]}
    r["errors"] = len(errs)
    print("run", i + 1, json.dumps({k: round(v, 3) if isinstance(v, float) else v for k, v in r.items()}))
    res.append(r)
    time.sleep(2)
for k in (res[0].keys() if res else []):
    if k == "errors": continue
    v = [r[k] for r in res]
    print("%-26s min %.3f  median %.3f  max %.3f" % (k, min(v), statistics.median(v), max(v)))
