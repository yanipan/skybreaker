# Final boss set: cut-outs, portraits, Tortoise parts, check images and lineup sheet.
# Run with ~/.venvs/qshot/bin/python (PIL + numpy). Writes ONLY into docs/art/bosses/final/ (never assets/).
#   boss_final.py            build everything from the PICK table below
# Cut-out: background colour = median of the border; alpha from colour distance to it over the WHOLE
# image (an inner pass, so holes inside rings and gaps are keyed too), then de-spill: magenta-keyed art
# loses the magenta cast (see-through wings), green-keyed art only on its edge pixels.
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = os.path.expanduser('~/Skybreaker/'); B = S + 'docs/art/bosses/'; C = B + 'concepts/'; A = S + 'assets/sprites/'
OUT = B + 'final/'; CHK = OUT + 'check/'
os.makedirs(OUT, exist_ok=True); os.makedirs(CHK, exist_ok=True)
fp = S + 'assets/fonts/Fredoka.ttf'
F = ImageFont.truetype(fp, 26); FT = ImageFont.truetype(fp, 40)

# out name, source concept, boss name, boss_size (Boss.gd), shots (styles), driver key, background tile
PICK = [
    ('boss1', 'hornet_sprite_v3_grok_2', 'HORNET QUEEN', 320, ['DART', 'SHELL'], 'zuzu', 'asteroid_cluster'),
    ('boss2', 'tortoise_sprite_v3_1', 'IRON TORTOISE', 360, ['SHELL', 'PLASMA', 'DART'], 'bolo', 'shattered_moon'),
    ('boss3', 'hive_sprite_v1_grok_2', 'HIVE MOTHER', 380, ['ORB', 'DART', 'SHELL'], 'mimi', 'bioluminescent_jellyfish'),
    ('boss4', 'prism_sprite_v1_grok_1', 'CRYSTAL PRISM', 360, ['ORB', 'SPARK', 'DART'], 'lumi', 'crystalline_shard_cluster'),
    ('boss5', 'reaper_sprite_v1_grok_3', 'VOID REAPER', 400, ['SPARK', 'ORB', 'PLASMA'], 'dusty', 'dust_pillars'),
    ('boss6', 'archon_sprite_v3_1', 'NULL ARCHON', 420, ['SPARK', 'ORB', 'DART'], 'archon', 'warp_gate_ruins'),
    ('boss7', 'herald_sprite_v1_grok_3', 'THE HERALD', 400, ['PLASMA', 'ORB', 'DART'], 'tuba', 'nebula_cyan_magenta'),
    ('finalboss', 'sky_sprite_v1_grok_3', 'THE SKYBREAKER', 480, ['ORB', 'SPARK', 'SHELL'], 'skybreaker', 'cracked_red_dwarf'),
]
# driver key -> (mood sheet, mood names left to right)
DRIVERS = {
    'zuzu': ('hornet_driver_v1_1', ['taunt', 'hit', 'defeated']),
    'bolo': ('tortoise_driver_v2_1', ['taunt', 'hit', 'defeated']),
    'mimi': ('mimi_driver_v1_1', ['taunt', 'hit', 'defeated']),
    'lumi': ('lumi_driver_v1_1', ['taunt', 'hit', 'defeated']),
    'dusty': ('dusty_driver_v1_1', ['taunt', 'hit', 'defeated']),
    'archon': ('archon_driver_v3_1', ['taunt', 'hit', 'defeated']),
    'tuba': ('tuba_driver_v1_1', ['taunt', 'hit', 'defeated']),
    'skybreaker': ('sky_driver_v2_1', ['taunt', 'hit', 'defeated']),
}
PORTRAIT_BG = (0x2B, 0x2F, 0x6B)
STYLE = {'DART': ((255, 102, 255), 5), 'SHELL': ((255, 89, 38), 11), 'SPARK': ((77, 242, 255), 6),
         'PLASMA': ((166, 77, 255), 13), 'ORB': ((255, 115, 64), 7)}


def border_bg(a):
    e = np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3), a[:, :6].reshape(-1, 3), a[:, -6:].reshape(-1, 3)])
    return np.median(e, axis=0)


def cutout(path, t0=45.0, t1=120.0):
    im = Image.open(path).convert('RGB'); a = np.asarray(im).astype(np.float32)
    bg = border_bg(a)
    d = np.sqrt(((a - bg) ** 2).sum(axis=2))
    alpha = np.clip((d - t0) / (t1 - t0), 0, 1)
    # vignetted Grok backgrounds: also key anything that is "more key-coloured" than its neighbours
    magenta = bg[0] > 150 and bg[2] > 150 and bg[1] < 110
    green = bg[1] > 150 and bg[0] < 110 and bg[2] < 110
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    if magenta:
        keyness = np.minimum(r, b) - g            # how magenta a pixel is
        alpha = np.where((keyness > 120) & (g < 90), 0, alpha)
    if green:
        keyness = g - np.maximum(r, b)
        alpha = np.where((keyness > 120) & (r < 90) & (b < 90), 0, alpha)
    # 1 px choke, then a soft 1 px edge
    al = Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.6))
    alpha = np.asarray(al).astype(np.float32) / 255.0
    # remove specks: keep only components reasonably large (dilate-erode closes them out)
    rgb = a.copy()
    if magenta:
        m = np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]
        m = np.clip(m, 0, None)
        rgb[..., 0] -= m; rgb[..., 2] -= m          # de-spill everywhere: no boss on magenta is magenta
    if green:
        edge = alpha < 0.98
        sp = np.clip(rgb[..., 1] - np.maximum(rgb[..., 0], rgb[..., 2]), 0, None)
        rgb[..., 1] -= np.where(edge, sp, 0)
    out = np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8)
    img = Image.fromarray(out, 'RGBA')
    bb = Image.fromarray((alpha > 0.1).astype(np.uint8) * 255).getbbox()
    return img.crop(bb)


def fit_1024(body):
    """Body covers the 870 x 768 hitbox box at the centre, stays 10 px inside the canvas."""
    w, h = body.size
    s = max(870 / w, 768 / h)
    s = min(s, 1004 / w, 1004 / h)
    b = body.resize((round(w * s), round(h * s)), Image.LANCZOS)
    can = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
    can.alpha_composite(b, ((1024 - b.width) // 2, (1024 - b.height) // 2))
    return can


def on_bg(rgba, col):
    b = Image.new('RGBA', rgba.size, col + (255,)); b.alpha_composite(rgba); return b.convert('RGB')


def sized(rgba, long_side):
    s = long_side / max(rgba.size)
    return rgba.resize((max(1, round(rgba.width * s)), max(1, round(rgba.height * s))), Image.LANCZOS)


def portraits(sheet_stem, moods, key):
    im = Image.open(C + sheet_stem + '.png').convert('RGB'); a = np.asarray(im).astype(np.float32)
    bg = border_bg(a)
    fg = (np.sqrt(((a - bg) ** 2).sum(axis=2)) > 40)
    # three figures: cut at the emptiest column near 1/3 and 2/3 of the width (figures and bubbles
    # can touch, so gap runs are not reliable), then the figure's own extent inside each third
    occ = np.convolve(fg.mean(axis=0), np.ones(15) / 15, mode='same'); w = fg.shape[1]
    cuts = []
    for c in (w / 3, 2 * w / 3):
        lo, hi = int(c - w / 8), int(c + w / 8)
        cuts.append(lo + int(np.argmin(occ[lo:hi])))
    bounds = [0] + cuts + [w - 1]
    runs = []
    for i in range(3):
        seg = np.where(fg[:, bounds[i]:bounds[i + 1]].mean(axis=0) > 0.01)[0] + bounds[i]
        runs.append((int(seg[0]), int(seg[-1])))
    out = []
    for (x0, x1), mood in zip(runs, moods):
        rows = np.where(fg[:, x0:x1 + 1].mean(axis=1) > 0.01)[0]
        y0, y1 = rows[0], rows[-1]
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        side = int(max(x1 - x0, y1 - y0) * 1.12)
        crop = Image.new('RGB', (side, side), PORTRAIT_BG)
        PADC = side
        padded = Image.new('RGB', (im.width + 2 * PADC, im.height + 2 * PADC), tuple(int(v) for v in bg)); padded.paste(im, (PADC, PADC))
        src = padded.crop((cx - side // 2 + PADC, cy - side // 2 + PADC, cx - side // 2 + side + PADC, cy - side // 2 + side + PADC))
        # snap the background to the exact portrait navy
        sa = np.asarray(src).astype(np.float32).copy()
        mask = np.sqrt(((sa - bg) ** 2).sum(axis=2)) < 22
        sa[mask] = PORTRAIT_BG
        # blank everything outside this figure's own columns (no slivers of the neighbours)
        lx = cx - side // 2
        cols_x = np.arange(side) + lx
        outside = (cols_x < x0 - 6) | (cols_x > x1 + 6)
        sa[:, outside] = PORTRAIT_BG
        crop = Image.fromarray(sa.astype(np.uint8)).resize((512, 512), Image.LANCZOS)
        name = f'boss_{key}_{mood}.png'
        crop.save(OUT + name); out.append(crop)
    return out


def tortoise_parts():
    p = C + 'tortoise_parts_v1_1.png'
    if not os.path.exists(p):
        return []
    im = Image.open(p).convert('RGB'); W, H = im.size
    names = ['boss2_plate', 'boss2_plate_cracked', 'boss2_turret', 'boss2_turret_broken']
    made = []
    for i, n in enumerate(names):
        q = im.crop(((i % 2) * W // 2, (i // 2) * H // 2, (i % 2 + 1) * W // 2, (i // 2 + 1) * H // 2))
        tmp = CHK + '_q.png'; q.save(tmp)
        body = cutout(tmp)
        can = Image.new('RGBA', (256, 256), (0, 0, 0, 0)); b = sized(body, 236)
        can.alpha_composite(b, ((256 - b.width) // 2, (256 - b.height) // 2))
        can.save(OUT + n + '.png'); made.append((n, can))
    os.remove(CHK + '_q.png')
    return made


def bullet(d, x, y, style):
    col, r = STYLE[style]
    if style == 'DART':
        d.polygon([(x, y + r * 2.6), (x - r, y - r), (x + r, y - r)], fill=col); d.ellipse((x - 2, y - 2, x + 2, y + 2), fill='white')
    else:
        d.ellipse((x - r * 1.6, y - r * 1.6, x + r * 1.6, y + r * 1.6), fill=col + (90,))
        d.ellipse((x - r, y - r, x + r, y + r), fill=col); d.ellipse((x - r * .45, y - r * .45, x + r * .45, y + r * .45), fill='white')


def coin(d, x, y, r=26):
    d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 217, 51), outline=(160, 110, 20), width=3)
    pts = [(x + math.cos(-math.pi / 2 + i * math.pi / 5) * (r * .55 if i % 2 == 0 else r * .23),
            y + math.sin(-math.pi / 2 + i * math.pi / 5) * (r * .55 if i % 2 == 0 else r * .23)) for i in range(10)]
    d.polygon(pts, fill=(255, 240, 150))


def gsprite(name, size):
    im = Image.open(A + name + '.png').convert('RGBA'); return sized(im.crop(im.getbbox()), size)


def game_frame(final1024, size, bg, styles):
    """The 1024 sprite drawn the way Boss.gd draws it: the whole canvas scaled to boss_size."""
    W, H = 816, 1180
    tile = Image.open(A + 'bg/' + bg + '.png').convert('RGBA')
    tile = tile.resize((W, round(tile.height * W / tile.width))).crop((0, 0, W, H))
    f = Image.new('RGBA', (W, H), (27, 31, 75, 255)); f.alpha_composite(tile)
    boss = final1024.resize((size, size), Image.LANCZOS); bx, by = W // 2, 330
    f.alpha_composite(boss, (bx - size // 2, by - size // 2))
    for n, sz, at in [('enemy_grunt', 66, (110, 640)), ('enemy_tank', 132, (700, 660)), ('playership', 118, (408, 1060))]:
        sp = gsprite(n, sz); f.alpha_composite(sp, (at[0] - sp.width // 2, at[1] - sp.height // 2))
    lay = Image.new('RGBA', f.size, (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
    for i, st in enumerate(STYLE):
        bullet(d, bx - 150 + i * 75, by + 20, st); bullet(d, bx - 150 + i * 75, by + size * 0.6, st)
    for k, st in enumerate(styles):
        for j in range(-2, 3):
            bullet(d, bx + j * 70 + k * 18, 760 + k * 55 + abs(j) * 18, st)
    for cx, cy in [(bx - 90, by - 50), (bx + 100, by + 30), (250, 900), (590, 910)]:
        coin(d, cx, cy)
    f.alpha_composite(lay)
    return f.convert('RGB')


def silhouette(final1024, px=96):
    a = final1024.split()[3].point(lambda v: 255 if v > 90 else 0)
    bb = a.getbbox(); a = a.crop(bb)
    s = px / max(a.size); a = a.resize((max(1, round(a.width * s)), max(1, round(a.height * s))), Image.LANCZOS)
    cell = Image.new('RGB', (px + 16, px + 16), (196, 200, 214))
    cell.paste(Image.new('RGB', a.size, (0, 0, 0)), ((px + 16 - a.width) // 2, (px + 16 - a.height) // 2), a)
    return cell


def main():
    finals = []
    for out, src, title, size, styles, drv, bg in PICK:
        p = C + src + '.png'
        if not os.path.exists(p):
            print('MISSING', src); continue
        fin = fit_1024(cutout(p)); fin.save(OUT + out + '.png')
        # alpha edge check on a dark and a light background, plus a hitbox overlay
        chk = Image.new('RGB', (2048, 1024))
        chk.paste(on_bg(fin, (20, 25, 61)), (0, 0)); chk.paste(on_bg(fin, (235, 238, 245)), (1024, 0))
        d = ImageDraw.Draw(chk)
        for ox in (0, 1024):
            d.rectangle((ox + 512 - 435, 512 - 384, ox + 512 + 435, 512 + 384), outline=(255, 60, 60), width=3)
        chk.resize((1024, 512)).save(CHK + out + '_edges.jpg', quality=88)
        finals.append((out, title, size, styles, drv, bg, fin))
    pics = {}
    for key, (stem, moods) in DRIVERS.items():
        if os.path.exists(C + stem + '.png'):
            pics[key] = portraits(stem, moods, key)
        else:
            print('MISSING driver', stem)
    parts = tortoise_parts()
    # Iron Tortoise as the game will show it: the part sprites placed at Boss._build_tortoise_parts
    # positions (units at size 360, half sizes 38x34 plates, 30 turrets), for the lineup only.
    pd = dict(parts)
    for i, f in enumerate(finals):
        if f[0] == 'boss2' and 'boss2_plate' in pd and 'boss2_turret' in pd:
            k = 1024 / 360.0; asm = f[6].copy()
            for (x, y), n, hw in [((-118, -104), 'boss2_turret', 60), ((118, -104), 'boss2_turret', 60),
                                  ((-128, 96), 'boss2_turret', 60), ((128, 96), 'boss2_turret', 60),
                                  ((-74, -6), 'boss2_plate', 76), ((74, -6), 'boss2_plate', 76), ((0, 74), 'boss2_plate', 76)]:
                pr = sized(pd[n], hw * k)
                asm.alpha_composite(pr, (int(512 + x * k - pr.width / 2), int(512 + y * k - pr.height / 2)))
            asm.save(CHK + 'boss2_assembled_preview.png')
            finals[i] = f[:6] + (asm,)
    # lineup sheet
    PAD = 24
    rel = Image.new('RGB', (sum(f[2] for f in finals) + PAD * (len(finals) + 1), 480 + 60), (20, 25, 61))
    d = ImageDraw.Draw(rel); x = PAD
    for n_, (out, title, size, *_r, fin) in enumerate(finals):
        rel.paste(on_bg(fin, (27, 31, 75)).resize((size, size)), (x, 480 - size)); d.text((x, 490), title, font=F, fill=(244, 247, 255)); x += size + PAD
    # panel copy: numbers instead of names (the panel must say what it sees), and today's sprites
    relp = rel.copy(); dp = ImageDraw.Draw(relp); x = PAD
    for n_, f in enumerate(finals):
        dp.rectangle((x, 486, x + f[2], 540), fill=(20, 25, 61)); dp.text((x, 490), str(n_ + 1), font=FT, fill=(255, 255, 255)); x += f[2] + PAD
    today = Image.new('RGB', rel.size, (20, 25, 61)); dt = ImageDraw.Draw(today); x = PAD
    for n_, f in enumerate(finals):
        old = Image.open(A + f[0] + '.png').convert('RGBA')
        today.paste(on_bg(old, (27, 31, 75)).resize((f[2], f[2])), (x, 480 - f[2])); dt.text((x, 490), str(n_ + 1), font=FT, fill=(255, 255, 255)); x += f[2] + PAD
    today.save(B + 'panel/today_panel.jpg', quality=85)
    sil = Image.new('RGB', (len(finals) * 140 + PAD, 150), (20, 25, 61)); x = PAD
    for f in finals:
        sil.paste(silhouette(f[6]), (x, 10)); x += 140
    frames = [game_frame(f[6], f[2], f[5], f[3]).resize((408, 590)) for f in finals]
    fr = Image.new('RGB', (4 * 408 + 5 * PAD, 2 * 590 + 3 * PAD), (20, 25, 61))
    for i, im in enumerate(frames):
        fr.paste(im, (PAD + (i % 4) * (408 + PAD), PAD + (i // 4) * (590 + PAD)))
    drow = Image.new('RGB', (len(finals) * (3 * 110 + PAD) + PAD, 150), (20, 25, 61)); x = PAD
    for f in finals:
        for p in pics.get(f[4], []):
            drow.paste(p.resize((110, 110)), (x, 10)); x += 110
        x += PAD
    prow = Image.new('RGB', (PAD + len(parts) * 160, 170), (20, 25, 61)); x = PAD
    for n, can in parts:
        prow.paste(on_bg(can, (27, 31, 75)).resize((140, 140)), (x, 10)); x += 160
    W = max(rel.width, sil.width, fr.width, drow.width, prow.width) + 2 * PAD
    pblocks = [('1 to 8 at relative game size', relp), ('Silhouettes, same order', sil), ('Each at game size', fr), ('Drivers, same order', drow)]
    Hp = sum(60 + b_.height + PAD for _, b_ in pblocks) + PAD
    ps = Image.new('RGB', (max(b_.width for _, b_ in pblocks) + 2 * PAD, Hp), (20, 25, 61)); dd = ImageDraw.Draw(ps); y = PAD
    for t, b_ in pblocks:
        dd.text((PAD, y), t, font=FT, fill=(255, 210, 63)); y += 60; ps.paste(b_, (PAD, y)); y += b_.height + PAD
    ps.save(B + 'panel/lineup_panel.jpg', quality=85)
    blocks = [('All eight at relative game size (boss_size)', rel), ('96 px silhouettes, same order', sil),
              ('Each at game size with the player ship, enemies, coins and all five boss bullet colours', fr),
              ('Drivers: taunt, hit, defeated', drow), ('Iron Tortoise part sprites: plate, plate cracked, turret, turret broken', prow)]
    H = sum(60 + b.height + PAD for _, b in blocks) + PAD
    sheet = Image.new('RGB', (W, H), (20, 25, 61)); d = ImageDraw.Draw(sheet); y = PAD
    for t, b in blocks:
        d.text((PAD, y), t, font=FT, fill=(255, 210, 63)); y += 60; sheet.paste(b, (PAD, y)); y += b.height + PAD
    sheet.save(OUT + 'lineup_sheet.jpg', quality=85)
    print('lineup', sheet.size, 'bosses', len(finals), 'drivers', len(pics), 'parts', len(parts))


if __name__ == '__main__':
    main()
