#!/usr/bin/env python3
"""Try to die: steer the ship into the enemy entry lane without firing; shot every N s. usage: sim_ram.py <dev> <prefix> <seconds> [every]"""
import sys, time, random, sim_qa as q
d, prefix, secs = sys.argv[1], sys.argv[2], float(sys.argv[3]); every = float(sys.argv[4]) if len(sys.argv) > 4 else 15
W, H = q.DEV[d][1], q.DEV[d][2]; rnd = random.Random(5); t0 = time.time(); last = -99; i = 1
x, y = W * 0.5, H * 0.62
while time.time() - t0 < secs:
    if time.time() - t0 - last >= every:
        q.shot(d, f'{prefix}_{i:02d}_t{int(time.time()-t0):03d}s'); last = time.time() - t0; i += 1
    nx, ny = rnd.uniform(W * 0.2, W * 0.8), rnd.uniform(H * 0.2, H * 0.45)
    q.drag(d, W * 0.5, H * 0.6, W * 0.5 + (nx - x) * 0.6, H * 0.6 + (ny - y) * 0.6, 1.5, 30)
