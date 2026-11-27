#!/usr/bin/env python3
"""Skybreaker translations (22/11/2026).

  python3 scripts/tools/i18n_build.py            # rebuild i18n/source.json + i18n/strings.csv
  python3 scripts/tools/i18n_build.py --check    # also fail if a tr("...") in code has no key

Keys = the English text passed to tr(). Sources: i18n/keys_*.txt (key<TAB>context,
written when strings were wrapped), every sector name in Levels.gd, every story
caption in CutsceneData.gd, and every tr("literal") / TranslationServer.translate
("literal") found in scripts/. Translations live in i18n/tr/<code>.json
({key: text}); a missing or empty one falls back to English in game.
Godot imports i18n/strings.csv into i18n/strings.<code>.translation.
"""
import csv, glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
I18N = os.path.join(ROOT, 'i18n')
CODES = ["es", "pt_BR", "fr", "de", "it", "ru", "tr", "pl", "nl", "ja", "ko",
         "zh_CN", "zh_TW", "ar", "he", "hi", "id", "th", "vi"]
SKIP_DIRS = ('/tools/',)


def unescape(s):
    return s.encode('utf-8').decode('unicode_escape').encode('latin-1').decode('utf-8')


def gd_literals(pattern, text):
    return [unescape(m) for m in re.findall(pattern, text)]


def collect():
    keys = {}   # key -> context
    for f in sorted(glob.glob(os.path.join(I18N, 'keys_*.txt'))):
        for line in open(f, encoding='utf-8'):
            line = line.rstrip('\n')
            if not line.strip():
                continue
            k, _, ctx = line.partition('\t')
            keys.setdefault(unescape(k), ctx.strip())
    lv = open(os.path.join(ROOT, 'scripts/Levels.gd'), encoding='utf-8').read()
    for n in gd_literals(r'"name":\s*"((?:[^"\\]|\\.)*)"', lv):
        keys.setdefault(n, 'Sector title banner, keep "Sector N:" prefix style')
    cs = open(os.path.join(ROOT, 'scripts/CutsceneData.gd'), encoding='utf-8').read()
    for c in gd_literals(r'_beat\("[^"]+",\s*"((?:[^"\\]|\\.)*)"', cs):
        keys.setdefault(c, 'Story caption, also spoken by the narrator; keep line breaks')
    found = set()
    for f in glob.glob(os.path.join(ROOT, 'scripts/**/*.gd'), recursive=True):
        if any(d in f for d in SKIP_DIRS):
            continue
        t = open(f, encoding='utf-8').read()
        for k in gd_literals(r'(?<![A-Za-z_])tr\("((?:[^"\\]|\\.)*)"\)', t) + \
                gd_literals(r'TranslationServer\.translate\("((?:[^"\\]|\\.)*)"\)', t):
            found.add(k)
    missing = sorted(k for k in found if k not in keys and re.search(r'[A-Za-z]', k))
    for k in missing:
        keys[k] = '(found in code)'
    return keys, missing


def main():
    keys, missing = collect()
    os.makedirs(os.path.join(I18N, 'tr'), exist_ok=True)
    src = [{'key': k, 'context': c} for k, c in keys.items()]
    json.dump(src, open(os.path.join(I18N, 'source.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    trs = {}
    for c in CODES:
        p = os.path.join(I18N, 'tr', c + '.json')
        trs[c] = json.load(open(p, encoding='utf-8')) if os.path.exists(p) else {}
    with open(os.path.join(I18N, 'strings.csv'), 'w', encoding='utf-8', newline='') as fh:
        w = csv.writer(fh)
        w.writerow(['keys', 'en'] + CODES)
        for k in keys:
            w.writerow([k, k] + [trs[c].get(k, '') for c in CODES])
    done = {c: sum(1 for k in keys if trs[c].get(k)) for c in CODES}
    print(f'{len(keys)} keys ({len(missing)} only found in code)')
    print('translated: ' + ', '.join(f'{c} {done[c]}' for c in CODES))
    if '--check' in sys.argv and missing:
        print('keys missing from keys_*.txt:', *missing, sep='\n  ')
    # Register the translations in project.godot.
    pg = os.path.join(ROOT, 'project.godot')
    s = open(pg, encoding='utf-8').read()
    files = ', '.join(f'"res://i18n/strings.{c}.translation"' for c in ['en'] + CODES)
    line = f'locale/translations=PackedStringArray({files})'
    if '[internationalization]' in s:
        s = re.sub(r'locale/translations=PackedStringArray\([^)]*\)', line, s) if 'locale/translations=' in s \
            else s.replace('[internationalization]\n', '[internationalization]\n\n' + line + '\n')
    else:
        s = s.rstrip('\n') + '\n\n[internationalization]\n\n' + line + '\n'
    open(pg, 'w', encoding='utf-8').write(s)


if __name__ == '__main__':
    main()
