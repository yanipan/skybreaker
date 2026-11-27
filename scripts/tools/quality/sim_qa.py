#!/usr/bin/env python3
"""Skybreaker simulator QA helper (portrait). Screenshots are saved at 2 px per point, so a
coordinate read off a saved JPEG divided by 2 is the AXe point. tapx/dragx take JPEG px.
usage: sim_qa.py shot <dev> <name> | tap <dev> x y [hold] | drag <dev> x1 y1 x2 y2 [dur] | launch <dev> | kill <dev> | log <dev> <minutes> <file>"""
import subprocess, time, os, sys
H = os.path.expanduser
ENV = dict(l.strip().split('=', 1) for l in open(H('~/Skybreaker/builds/sim_r1/env.sh')) if '=' in l)
OUT, RAW, BID = ENV['OUT'], ENV['RAW'], ENV['BID']
DEV = {'e17': (ENV['E17'], 390, 844), 'pmx': (ENV['PMX'], 440, 956), 'ipad': (ENV['IPAD'], 744, 1133)}

def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)

def U(d): return DEV[d][0]

def shot(d, name):
    raw = os.path.join(RAW, name + '.png')
    r = run(['xcrun', 'simctl', 'io', U(d), 'screenshot', raw])
    if r.returncode: print('SHOT FAIL', r.stderr); return None
    out = os.path.join(OUT, name + '.jpg')
    run(['magick', raw, '-resize', f'{DEV[d][1]*2}x', '-quality', '82', out]); os.remove(raw)
    return out

def tap(d, x, y, hold=0.08):
    return run(['axe', 'touch', '-x', f'{x:.1f}', '-y', f'{y:.1f}', '--down', '--up', '--delay', str(hold), '--udid', U(d)])

def tapx(d, x, y, hold=0.08): return tap(d, x / 2, y / 2, hold)

def drag(d, x1, y1, x2, y2, dur=0.6, steps=30, bg=False):
    cmd = ['axe', 'drag', '--start-x', f'{x1:.1f}', '--start-y', f'{y1:.1f}', '--end-x', f'{x2:.1f}', '--end-y', f'{y2:.1f}',
           '--duration', str(dur), '--steps', str(steps), '--udid', U(d)]
    if bg: return subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return run(cmd)

def dragx(d, x1, y1, x2, y2, dur=0.6, steps=30, bg=False): return drag(d, x1/2, y1/2, x2/2, y2/2, dur, steps, bg)

def launch(d): return run(['xcrun', 'simctl', 'launch', '--terminate-running-process', U(d), BID]).stdout.strip()
def kill(d): return run(['xcrun', 'simctl', 'terminate', U(d), BID])

def log(d, minutes, f):
    r = run(['xcrun', 'simctl', 'spawn', U(d), 'log', 'show', '--last', f'{minutes}m', '--style', 'compact',
             '--predicate', 'process == "skybreaker"'])
    open(f, 'w').write(r.stdout); return f

def seq(d, steps):
    for st in steps:
        op = st[0]
        if op == 'tap': tapx(d, *st[1:])
        elif op == 'wait': time.sleep(st[1])
        elif op == 'shot': shot(d, st[1])
        elif op == 'drag': dragx(d, *st[1:])

def sheet(names, out, cols=3, width=440):
    files = [os.path.join(OUT, n + '.jpg') for n in names]
    run(['magick', 'montage', '-label', '%t', '-font', '/System/Library/Fonts/Supplemental/Arial.ttf', '-pointsize', '14', '-fill', 'white',
         '-background', '#222', *files, '-resize', f'{width}x', '-tile', f'{cols}x', '-geometry', '+3+3', out])
    return out

if __name__ == '__main__':
    a = sys.argv[1:]
    if a[0] == 'shot': print(shot(a[1], a[2]))
    elif a[0] == 'tap': tapx(a[1], float(a[2]), float(a[3]), float(a[4]) if len(a) > 4 else 0.08)
    elif a[0] == 'drag': dragx(a[1], *map(float, a[2:6]), dur=float(a[6]) if len(a) > 6 else 0.6)
    elif a[0] == 'launch': print(launch(a[1]))
    elif a[0] == 'kill': kill(a[1])
    elif a[0] == 'log': print(log(a[1], a[2], a[3]))
