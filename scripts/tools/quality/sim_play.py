#!/usr/bin/env python3
"""Play a solo run with real touches: fire hold on the wheel (background touch) + steering drags.
usage: sim_play.py <dev> <prefix> <seconds> [every]"""
import sys, time, random, subprocess, sim_qa as q
d, prefix, secs = sys.argv[1], sys.argv[2], float(sys.argv[3]); every = float(sys.argv[4]) if len(sys.argv) > 4 else 5
W, H = q.DEV[d][1], q.DEV[d][2]           # points
wheel = (W * 0.17, H - 115)                # fire wheel centre (bottom-left pocket)
rnd = random.Random(3); t0 = time.time(); last = -99; i = 1
while time.time() - t0 < secs:
    if time.time() - t0 - last >= every:
        q.shot(d, f'{prefix}_{i:02d}_t{int(time.time()-t0):03d}s'); last = time.time() - t0; i += 1
    hold = subprocess.Popen(['axe', 'touch', '-x', f'{wheel[0]:.0f}', '-y', f'{wheel[1]:.0f}', '--down', '--up', '--delay', '2.5', '--udid', q.U(d)],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    sx, sy = rnd.uniform(W * 0.35, W * 0.65), rnd.uniform(H * 0.55, H * 0.7)
    q.drag(d, sx, sy, min(max(sx + rnd.uniform(-120, 120), 30), W - 30), sy + rnd.uniform(-80, 60), 1.2, 30)
    try: hold.wait(timeout=8)
    except Exception: hold.kill()
