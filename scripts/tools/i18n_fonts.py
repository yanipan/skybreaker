#!/usr/bin/env python3
"""Trim the Noto fallback fonts to the letters the translations use (22/11/2026).

  ~/.venvs/fonttools/bin/python scripts/tools/i18n_fonts.py

Full fonts: i18n/fonts_src/ (ignored by Godot, OFL). Output: assets/fonts/noto/<name>.ttf,
one weight (600) instanced from the variable font, all OpenType layout features kept
(Arabic joining, Thai/Devanagari marks need them). Re-run after any translation change.
"""
import json, os, string
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools import subset

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, 'i18n', 'fonts_src')
OUT = os.path.join(ROOT, 'assets', 'fonts', 'noto')
TR = os.path.join(ROOT, 'i18n', 'tr')
# font -> languages whose text it must cover
PLAN = {
    'NotoSans': ['es', 'pt_BR', 'fr', 'de', 'it', 'ru', 'tr', 'pl', 'nl', 'id', 'vi'],
    'NotoSansArabic': ['ar'],
    'NotoSansHebrew': ['he'],
    'NotoSansThai': ['th'],
    'NotoSansDevanagari': ['hi'],
    'NotoSansJP': ['ja'],
    'NotoSansKR': ['ko'],
    'NotoSansSC': ['zh_CN'],
    'NotoSansTC': ['zh_TW'],
}
EXTRA = string.printable + '★·»«✕…–—“”‘’„¿¡°×'


def chars_for(langs):
    cs = set(EXTRA)
    for l in langs:
        p = os.path.join(TR, l + '.json')
        if os.path.exists(p):
            for v in json.load(open(p, encoding='utf-8')).values():
                cs.update(v)
    if 'ru' in langs:   # language names in the picker + a full alphabet for typed names
        cs.update('АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя')
    return cs


def main():
    os.makedirs(OUT, exist_ok=True)
    names = json.load(open(os.path.join(ROOT, 'i18n', 'native_names.json'), encoding='utf-8')) \
        if os.path.exists(os.path.join(ROOT, 'i18n', 'native_names.json')) else []
    total = 0
    for name, langs in PLAN.items():
        f = TTFont(os.path.join(SRC, name + '.ttf'))
        if 'fvar' in f:
            axes = {a.axisTag: a for a in f['fvar'].axes}
            loc = {}
            if 'wght' in axes:
                loc['wght'] = 600
            if 'wdth' in axes:
                loc['wdth'] = 100
            f = instancer.instantiateVariableFont(f, loc)
        cs = chars_for(langs) | set(''.join(names))
        opts = subset.Options()
        opts.layout_features = ['*']
        opts.name_IDs = ['*']
        opts.notdef_outline = True
        opts.glyph_names = False
        sub = subset.Subsetter(opts)
        sub.populate(unicodes=[ord(c) for c in cs])
        sub.subset(f)
        out = os.path.join(OUT, name + '.ttf')
        f.save(out)
        sz = os.path.getsize(out)
        total += sz
        print(f'{name:20s} {len(cs):5d} chars  {sz/1024:7.1f} KB')
    print(f'total {total/1024/1024:.2f} MB')


if __name__ == '__main__':
    main()
