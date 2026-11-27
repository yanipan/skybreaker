#!/usr/bin/env python3
"""Contact sheet per device (every <dev>_*.jpg except film strips), labelled, 6 per row, pages of 36."""
import os, glob, subprocess, sim_qa as q
for dev, label in [('e17', 'iPhone17e'), ('pmx', 'iPhone17ProMax'), ('ipad', 'iPadMini')]:
    files = sorted(f for f in glob.glob(os.path.join(q.OUT, f'{dev}_*.jpg')) if '_A01_' not in f)
    for old in glob.glob(os.path.join(q.OUT, f'CONTACT_{label}_*.jpg')): os.remove(old)
    pages = [files[i:i + 36] for i in range(0, len(files), 36)]
    for pi, page in enumerate(pages, 1):
        out = os.path.join(q.OUT, f'CONTACT_{label}_{pi}of{len(pages)}.jpg')
        subprocess.run(['magick', 'montage', '-label', '%t', '-font', '/System/Library/Fonts/Supplemental/Arial.ttf', '-pointsize', '11',
                        '-fill', 'white', '-background', '#1c1c1c', *page, '-resize', '260x', '-tile', '6x', '-geometry', '+3+3',
                        '-quality', '80', out], check=True)
        print(out, len(page))
