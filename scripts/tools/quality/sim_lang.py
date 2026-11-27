#!/usr/bin/env python3
"""Switch language through SETTINGS > LANGUAGE and screenshot menu + settings. usage: sim_lang.py <dev> <code> [code...]
Row positions are in 2x-point JPEG px for the iPhone 17e popup; scale is applied per device from the popup width."""
import sys, time, sim_qa as q
TOP = {'de': 926}
END = {'ja': 462, 'ko': 580, 'zh': 700, 'zh_TW': 816, 'ar': 932, 'he': 1050, 'hi': 1166, 'th': 1400, 'vi': 1520}
d = sys.argv[1]
W = q.DEV[d][1] * 2; Hh = q.DEV[d][2] * 2
def P(x, y):   # map 17e coordinates (780x1688) to this device, popup is centred
    return (W / 2 + (x - 390) * 1.0, Hh / 2 + (y - 844) * 1.0)
GEAR = (W - 70, 160)
for code in sys.argv[2:]:
    q.tapx(d, *GEAR); time.sleep(1.0)
    q.tapx(d, *P(390, 360)); time.sleep(1.0)
    if code in END:
        for _ in range(3): q.dragx(d, *P(390, 1300), *P(390, 400), 1.0, 40)
        time.sleep(0.8); y = END[code]
    else:
        y = TOP[code]
    q.tapx(d, *P(390, y)); time.sleep(3.0)
    q.shot(d, f'{d}_B20_{code}_menu')
    q.tapx(d, *GEAR); time.sleep(1.0)
    q.shot(d, f'{d}_B21_{code}_settings')
    q.tapx(d, *P(665, 215)); time.sleep(1.0)
