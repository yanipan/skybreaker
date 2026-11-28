# split a 3x2 icon sheet on magenta into 256 px transparent icons
import sys, subprocess, os
from PIL import Image
src=sys.argv[1]; names=sys.argv[2].split(','); outdir=sys.argv[3]
im=Image.open(src).convert('RGB'); W,H=im.size; cw,ch=W//3,H//2
os.makedirs('work/cells',exist_ok=True)
for i,n in enumerate(names):
    c,r=i%3,i//3
    im.crop((c*cw,r*ch,(c+1)*cw,(r+1)*ch)).save(f'work/cells/{n}.png')
    subprocess.run([sys.executable,'work/cutout_magenta.py',f'work/cells/{n}.png',f'{outdir}/{n}.png','--square','--pad','14','--size','256','--hole-min','30'],check=True)
