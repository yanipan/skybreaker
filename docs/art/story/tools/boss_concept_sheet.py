# Builds docs/art/bosses/concept_sheet.jpg: per boss, today's sprite, the new top-down concept,
# its 96 px black silhouette (background keyed out by colour distance) and the driver mood sheet.
# Run with ~/.venvs/qshot/bin/python (has PIL). Usage: boss_concept_sheet.py [version suffix, default v1]
import os, sys, glob
from PIL import Image, ImageDraw, ImageFont
S = os.path.expanduser('~/Skybreaker/'); B = S + 'docs/art/bosses/'; C = B + 'concepts/'; A = S + 'assets/sprites/'
BG = (20, 25, 61); H = 420; PAD = 24; LAB = 40
fp = S + 'assets/fonts/Fredoka.ttf'
if not os.path.exists(fp):
    fp = glob.glob(S + 'assets/fonts/*.ttf')[0]
F = ImageFont.truetype(fp, 24); FT = ImageFont.truetype(fp, 36)
pick = dict(a.split('=') for a in sys.argv[1:] if '=' in a)  # e.g. hornet_sprite=v2

def newest(stem):
    v = pick.get(stem)
    fs = sorted(f for f in glob.glob(C + stem + '_' + (v or 'v*') + '*.png') if not f.endswith('_page.png'))
    return fs[-1] if fs else None

def load(p, h):
    im = Image.open(p).convert('RGBA'); b = Image.new('RGBA', im.size, (27, 31, 75, 255)); b.alpha_composite(im)
    return b.convert('RGB').resize((round(im.width * h / im.height), h), Image.LANCZOS)

def silhouette(p, px=96, box=H):
    im = Image.open(p).convert('RGB'); w, h = im.size
    # background = only what is connected to the border (the navy outline is close to the
    # background colour, so a plain colour key punches holes inside the boss)
    work = im.copy()
    for c in [(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)]:
        ImageDraw.floodfill(work, c, (255, 0, 255), thresh=40)
    m = Image.new('L', im.size, 0); mp = m.load(); wp = work.load()
    for y in range(h):
        for x in range(w):
            if wp[x, y] != (255, 0, 255):
                mp[x, y] = 255
    small = m.resize((px, round(px * h / w)), Image.LANCZOS)
    cell = Image.new('RGB', (px + 40, box), (190, 194, 210))
    sil = Image.new('RGB', small.size, (0, 0, 0))
    cell.paste(sil, (20, (box - small.height) // 2), small)
    return cell

rows = [('HORNET QUEEN', 'boss1', 'hornet'), ('IRON TORTOISE', 'boss2', 'tortoise'), ('NULL ARCHON', 'boss6', 'archon')]
built = []
for title, cur, key in rows:
    cells = [(load(A + cur + '.png', H), 'today: ' + cur + '.png')]
    sp = newest(key + '_sprite'); dr = newest(key + '_driver')
    if sp:
        cells.append((load(sp, H), 'new: ' + os.path.basename(sp)))
        cells.append((silhouette(sp), '96 px'))
    if dr:
        cells.append((load(dr, H), 'driver: ' + os.path.basename(dr)))
    built.append((title, cells))
W = max(sum(max(c[0].width, int(F.getlength(c[1])) + 8) for c in cells) + PAD * (len(cells) + 1) for _, cells in built)
sheet = Image.new('RGB', (W, len(built) * (56 + H + LAB + PAD) + PAD), BG); d = ImageDraw.Draw(sheet); y = PAD
for title, cells in built:
    d.text((PAD, y), title, font=FT, fill=(255, 210, 63)); y += 56; x = PAD
    for im, l in cells:
        sheet.paste(im, (x, y)); d.text((x, y + H + 6), l, font=F, fill=(244, 247, 255))
        x += max(im.width, int(F.getlength(l)) + 8) + PAD
    y += H + LAB + PAD
sheet.save(B + 'concept_sheet.jpg', quality=86); print(sheet.size)
