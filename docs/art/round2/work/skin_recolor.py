# Recolour Kai's skin in an image to the bible tone (#A86B45) by a per-channel ratio, keeping cel steps.
# usage: skin_recolor.py in.png out.png [ymin]
import sys, numpy as np
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
ymin = int(sys.argv[3]) if len(sys.argv) > 3 else 0
im = Image.open(src).convert('RGB'); a = np.asarray(im).astype(np.float32)/255
mx = a.max(2); mn = a.min(2); d = mx-mn+1e-6
r,g,b = a[...,0],a[...,1],a[...,2]
h = np.where(mx==r, ((g-b)/d)%6, np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60
s = d/(mx+1e-6); v = mx
skin = (h>8)&(h<38)&(s>0.38)&(s<0.86)&(v>0.45)
skin[:ymin] = False
# measure current base: median of bright skin
vv=a[skin]; lum=vv.mean(1); base=np.median(vv[lum>np.percentile(lum,40)],axis=0)
target = np.array([0xA8,0x6B,0x45])/255
ratio = target/base
print('base', '#%02X%02X%02X' % tuple((base*255).astype(int)), 'ratio', ratio.round(3), 'px', skin.sum())
m = skin.astype(np.float32)
from PIL import ImageFilter
mi = Image.fromarray((m*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
m = np.asarray(mi).astype(np.float32)/255
# only extend soft edge into pixels that are warm-ish or dark (antialias with navy outline)
out = a*(1-m[...,None]) + np.clip(a*ratio,0,1)*m[...,None]
Image.fromarray((out*255).round().astype(np.uint8)).save(dst)
