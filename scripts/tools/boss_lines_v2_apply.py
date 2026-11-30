"""Apply the emotion pass (docs/art/bosses/lines/emotion_v2/<lang>.json) to the game:
BossComm.gd LINES (English keys), i18n/keys_q_boss.txt, i18n/tr/<lang>.json, docs/art/bosses/lines/<lang>.json.
Sound tags like [gasp] are voice directions only: they are stripped from every caption.
Run from the repo root, then: python3 scripts/tools/i18n_build.py"""
import json, re, sys
from pathlib import Path
R = Path(__file__).resolve().parents[2]
V2 = R / 'docs/art/bosses/lines/emotion_v2'
DRIVERS = ['ZUZU', 'BOLO', 'MIMI', 'LUMI', 'DUSTY', 'ARCHON', 'TUBA', 'SKYBREAKER']
LANGS = ['ar', 'de', 'es', 'fr', 'he', 'hi', 'id', 'it', 'ja', 'ko', 'nl', 'pl', 'pt_BR', 'ru', 'th', 'tr', 'vi', 'zh_CN', 'zh_TW']

def strip(t):
    t = re.sub(r'\[[a-z_ ]+\]', ' ', t)
    t = re.sub(r'\s+([,.!?…،。！？、])', r'\1', t)
    return re.sub(r'\s{2,}', ' ', t).strip()

def load(lang):
    d = json.load(open(V2 / ('en_draft.json' if lang == 'en' else f'{lang}.json'), encoding='utf-8'))
    out = {}
    for k in DRIVERS:
        rows = d[k]; assert len(rows) == 8, (lang, k)
        out[k] = [strip(r[0]) for r in rows]
    return out

old_en = json.load(open(R / 'docs/art/bosses/lines/en.json', encoding='utf-8'))
new_en = load('en')
pairs = [(old_en[k][i], new_en[k][i]) for k in DRIVERS for i in range(8)]
assert len({n for _, n in pairs}) == 64, 'new English lines must be unique (they are translation keys)'

# keys file
kf = R / 'i18n/keys_q_boss.txt'; txt = kf.read_text(encoding='utf-8').split('\n')
m = dict(pairs); hit = 0
for i, line in enumerate(txt):
    k, tab, ctx = line.partition('\t')
    if k in m: txt[i] = m[k] + tab + ctx; hit += 1
assert hit == 64, f'keys file: replaced {hit} of 64'
kf.write_text('\n'.join(txt), encoding='utf-8')

# BossComm.gd LINES block
bc = R / 'scripts/BossComm.gd'; g = bc.read_text(encoding='utf-8')
def gd(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
body = 'const LINES := {\n' + ',\n'.join(f'\t"{k}": [' + ',\n\t\t'.join(gd(s) for s in new_en[k]) + ']' for k in DRIVERS) + '}\n'
g2, n = re.subn(r'const LINES := \{.*?\]\}\n', body, g, flags=re.S)
assert n == 1, 'LINES block not found'
bc.write_text(g2, encoding='utf-8')

# per-language translations + caption/voice source files
(R / 'docs/art/bosses/lines/en.json').write_text(json.dumps(new_en, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
for L in LANGS:
    new_l = load(L)
    tf = R / f'i18n/tr/{L}.json'; tr = json.load(open(tf, encoding='utf-8'))
    for o, _ in pairs: tr.pop(o, None)
    for k in DRIVERS:
        for i in range(8): tr[new_en[k][i]] = new_l[k][i]
    tf.write_text(json.dumps(tr, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    (R / f'docs/art/bosses/lines/{L}.json').write_text(json.dumps(new_l, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print('applied: 64 lines x', 1 + len(LANGS), 'languages')
