# Kai skin recolour (round2 skin_recolor.py) applied only inside a box around Kai, so Vex/Pepper keep their skin.
# usage: python kaifix.py in.png out.png x0 y0 x1 y1   (fractions)
import sys, subprocess, tempfile, os
from PIL import Image
src,dst=sys.argv[1],sys.argv[2]; x0,y0,x1,y1=map(float,sys.argv[3:7])
im=Image.open(src).convert('RGB'); W,H=im.size; box=(int(x0*W),int(y0*H),int(x1*W),int(y1*H))
d=tempfile.mkdtemp(); a=os.path.join(d,'a.png'); b=os.path.join(d,'b.png'); im.crop(box).save(a)
out=subprocess.run([sys.executable,os.path.expanduser('~/Skybreaker/docs/art/round2/work/skin_recolor.py'),a,b],capture_output=True,text=True).stdout.strip()
im.paste(Image.open(b).convert('RGB'),box[:2]); im.save(dst); print(out.splitlines()[-1] if out else 'no output', '->', dst)
