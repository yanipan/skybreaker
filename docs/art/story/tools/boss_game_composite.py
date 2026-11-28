# Boss concept at real game size, and the v1 / v2 comparison sheet.
# Run with ~/.venvs/qshot/bin/python (has PIL). Reads concepts, writes docs/art/bosses/concept_sheet_v2.jpg
# plus one composite per boss in docs/art/bosses/game_size/. Never touches assets/sprites.
# Field 816 wide (project viewport). Sizes from the code: boss_size (Boss.gd), player drawn at 118,
# grunt 66, tank 132 (Enemy.gd ranges), gold coin radius 26 (Pickup 19 x 1.375), bullet colours and
# radii from EnemyBullet._apply_style_defaults (ORB default 7, colour (1, .45, .25)).
import os, glob, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
S = os.path.expanduser('~/Skybreaker/'); B = S + 'docs/art/bosses/'; C = B + 'concepts/'; A = S + 'assets/sprites/'
OUT = B + 'game_size/'; os.makedirs(OUT, exist_ok=True)
fp = S + 'assets/fonts/Fredoka.ttf'
if not os.path.exists(fp):
    fp = glob.glob(S + 'assets/fonts/*.ttf')[0]
F = ImageFont.truetype(fp, 24); FT = ImageFont.truetype(fp, 36)

BOSSES = [  # title, key, boss_size, old sprite, background tile, bullets the boss fires (style names)
    ('HORNET QUEEN', 'hornet', 320, 'boss1', 'asteroid_cluster', ['DART', 'SHELL']),
    ('IRON TORTOISE', 'tortoise', 360, 'boss2', 'shattered_moon', ['SHELL', 'PLASMA', 'DART']),
    ('NULL ARCHON', 'archon', 420, 'boss6', 'warp_gate_ruins', ['SPARK', 'ORB', 'DART']),
]
STYLE = {'DART': ((255, 102, 255), 5), 'SHELL': ((255, 89, 38), 11), 'SPARK': ((77, 242, 255), 6),
         'PLASMA': ((166, 77, 255), 13), 'ORB': ((255, 115, 64), 7)}


# Candidates shown per boss, in order (files in concepts/). Grok returns 4 variants; the 2 best are listed.
PICKS = {
    'hornet': ['hornet_sprite_v1_1', 'hornet_sprite_v2_1', 'hornet_sprite_v2_grok_1', 'hornet_sprite_v2_grok_3'],
    'tortoise': ['tortoise_sprite_v1_1', 'tortoise_sprite_v2_1'],
    'archon': ['archon_sprite_v1_1', 'archon_sprite_v2_1', 'archon_sprite_v2_grok_2', 'archon_sprite_v2_grok_4'],
}


def label(stem):
    v = stem.split('_sprite_')[1]
    if 'grok' in v:
        return 'Grok v2 #' + v.split('_')[-1]
    return 'ChatGPT ' + v.split('_')[0]


def files(stem):
    key, kind = stem.split('_')
    if kind == 'sprite':
        return [C + n + '.png' for n in PICKS[key] if os.path.exists(C + n + '.png')]
    return sorted(f for f in glob.glob(C + stem + '_v*.png') if not f.endswith('_page.png'))


def cutout(p):
    """Background = what is connected to the border (magenta for v2, navy for v1)."""
    im = Image.open(p).convert('RGB'); w, h = im.size
    work = im.copy()
    for c in [(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)]:
        ImageDraw.floodfill(work, c, (1, 2, 3), thresh=70)
    m = Image.new('L', im.size, 0); mp = m.load(); wp = work.load()
    for y in range(h):
        for x in range(w):
            if wp[x, y] != (1, 2, 3):
                mp[x, y] = 255
    m = m.filter(ImageFilter.MinFilter(3))
    out = im.convert('RGBA'); out.putalpha(m)
    return out.crop(m.getbbox())


def sized(rgba, long_side):
    s = long_side / max(rgba.size)
    return rgba.resize((max(1, round(rgba.width * s)), max(1, round(rgba.height * s))), Image.LANCZOS)


def sprite(name, size):
    im = Image.open(A + name + '.png').convert('RGBA')
    return sized(im.crop(im.getbbox()), size)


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


def composite(body, size, bg, styles):
    W, H = 816, 1180
    tile = Image.open(A + 'bg/' + bg + '.png').convert('RGBA')   # bg tiles are overlays with alpha
    tile = tile.resize((W, round(tile.height * W / tile.width))).crop((0, 0, W, H))
    field = Image.new('RGBA', (W, H), (27, 31, 75, 255)); field.alpha_composite(tile)
    boss = sized(body, size * 0.88)
    bx, by = W // 2, 330
    field.alpha_composite(boss, (bx - boss.width // 2, by - boss.height // 2))
    for name, sz, at in [('enemy_grunt', 66, (120, 620)), ('enemy_tank', 132, (690, 640)), ('playership', 118, (408, 1060))]:
        sp = sprite(name, sz); field.alpha_composite(sp, (at[0] - sp.width // 2, at[1] - sp.height // 2))
    lay = Image.new('RGBA', field.size, (0, 0, 0, 0)); d = ImageDraw.Draw(lay)
    # every bullet colour the game has, in a row over the boss body and in a row in open space
    allst = list(STYLE)
    for i, st in enumerate(allst):
        bullet(d, bx - 150 + i * 75, by + 10, st)
        bullet(d, bx - 150 + i * 75, by + size * 0.62, st)
    # the boss's own shots fanned toward the ship
    for k, st in enumerate(styles):
        for j in range(-2, 3):
            bullet(d, bx + j * 70 + k * 18, 720 + k * 60 + abs(j) * 20, st)
    for cx, cy in [(bx - 60, by - 60), (bx + 80, by + 40), (bx, by + 120), (230, 860), (600, 880)]:
        coin(d, cx, cy)
    field.alpha_composite(lay)
    return field.convert('RGB')


def silhouette(body, px=96):
    a = body.split()[3].point(lambda v: 255 if v > 60 else 0)
    small = a.resize((px, max(1, round(px * body.height / body.width))) if body.width >= body.height
                     else (max(1, round(px * body.width / body.height)), px), Image.LANCZOS)
    cell = Image.new('RGB', (px + 20, px + 20), (190, 194, 210))
    cell.paste(Image.new('RGB', small.size, (0, 0, 0)), ((px + 20 - small.width) // 2, (px + 20 - small.height) // 2), small)
    return cell


def fit(im, h):
    return im.resize((round(im.width * h / im.height), h), Image.LANCZOS)


H = 360; PAD = 20
rows = []
for title, key, size, old, bg, styles in BOSSES:
    og = Image.open(A + old + '.png').convert('RGBA'); ogb = Image.new('RGBA', og.size, (27, 31, 75, 255)); ogb.alpha_composite(og)
    cells = [(fit(ogb.convert('RGB'), H), 'today ' + old)]
    sils = [silhouette(cutout_old) for cutout_old in [sized(Image.open(A + old + '.png').convert('RGBA').crop(Image.open(A + old + '.png').getbbox()), 400)]]
    v = files(key + '_sprite'); comps = []
    for f in v:
        body = cutout(f)
        stem = os.path.basename(f)[:-4]; tag = label(stem)
        cells.append((fit(Image.open(f).convert('RGB'), H), tag))
        sils.append(silhouette(body))
        comp = composite(body, size, bg, styles)
        comp.save(OUT + stem.replace('_sprite', '') + '_game.jpg', quality=88)
        if 'v1' not in stem:
            comps.append((fit(comp, H + 160), tag + ' at game size'))
    cells += comps
    drv = files(key + '_driver')
    if drv:
        cells.append((fit(Image.open(drv[-1]).convert('RGB'), H), 'driver ' + os.path.basename(drv[-1]).split('_')[2]))
    strip = Image.new('RGB', (sum(s.width for s in sils) + 8 * len(sils), sils[0].height), (20, 25, 61))
    x = 0
    for s in sils:
        strip.paste(s, (x, 0)); x += s.width + 8
    cells.append((strip, '96 px: today, then the same order'))
    rows.append((title, cells))
W = max(sum(c[0].width for c in cells) + PAD * (len(cells) + 1) for _, cells in rows)
Ht = sum(50 + max(c[0].height for c in cells) + 40 + PAD for _, cells in rows) + PAD
sheet = Image.new('RGB', (W, Ht), (20, 25, 61)); d = ImageDraw.Draw(sheet); y = PAD
for title, cells in rows:
    d.text((PAD, y), title, font=FT, fill=(255, 210, 63)); y += 50; x = PAD; rh = max(c[0].height for c in cells)
    for im, l in cells:
        sheet.paste(im, (x, y)); d.text((x, y + im.height + 6), l, font=F, fill=(244, 247, 255)); x += im.width + PAD
    y += rh + 40 + PAD
sheet.save(B + 'concept_sheet_v2.jpg', quality=85); print(sheet.size)
