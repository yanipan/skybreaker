#!/usr/bin/env python3
"""Labelled contact sheet of the title splash frames written by QSplashView (one sheet per folder).
    ~/.venvs/qshot/bin/python -I scripts/tools/quality/q_splash_sheet.py <frames_dir> <out.jpg> "<title>" [cols] [thumb_w]
Labels come from the file names: NN_<mode>_<time>s_<label>.jpg."""
import sys, os, re
from PIL import Image, ImageDraw, ImageFont

src, out, title = sys.argv[1], sys.argv[2], sys.argv[3]
cols = int(sys.argv[4]) if len(sys.argv) > 4 else 6
tw = int(sys.argv[5]) if len(sys.argv) > 5 else 300
files = sorted(f for f in os.listdir(src) if f.endswith('.jpg'))
ims = [Image.open(os.path.join(src, f)).convert('RGB') for f in files]
th = int(tw * ims[0].height / ims[0].width)
rows = (len(ims) + cols - 1) // cols
pad, lab, head = 12, 46, 70
W = cols * (tw + pad) + pad
H = head + rows * (th + lab + pad) + pad
sheet = Image.new('RGB', (W, H), (11, 20, 51))
d = ImageDraw.Draw(sheet)
def font(n):
    for p in ('/System/Library/Fonts/Supplemental/Arial Bold.ttf', '/System/Library/Fonts/Helvetica.ttc'):
        if os.path.exists(p):
            return ImageFont.truetype(p, n)
    return ImageFont.load_default()
d.text((pad, 18), title, fill=(255, 210, 59), font=font(30))
for i, (f, im) in enumerate(zip(files, ims)):
    r, c = divmod(i, cols)
    x = pad + c * (tw + pad)
    y = head + r * (th + lab + pad)
    sheet.paste(im.resize((tw, th), Image.LANCZOS), (x, y))
    m = re.match(r'\d+_([a-z]+)_(.*)\.jpg', f)
    text = m.group(2).replace('-', ' ').replace('_', ' ') if m else f
    tm = re.match(r'([\d.]+)s (.*)', text)
    if tm:
        d.text((x, y + th + 4), tm.group(1) + ' s', fill=(255, 210, 59), font=font(18))
        d.text((x, y + th + 24), tm.group(2), fill=(255, 255, 255), font=font(17))
    else:
        d.text((x, y + th + 8), text, fill=(255, 255, 255), font=font(18))
sheet.save(out, quality=88)
print(out, sheet.size)
