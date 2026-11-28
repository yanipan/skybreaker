import sys, numpy as np
from PIL import Image
for f in sys.argv[1:]:
    a=np.asarray(Image.open(f).convert('RGB')).astype(np.float32)/255
    mx=a.max(2);mn=a.min(2);d=mx-mn+1e-6;r,g,b=a[...,0],a[...,1],a[...,2]
    h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60;s=d/(mx+1e-6)
    sk=(h>10)&(h<35)&(s>0.3)&(s<0.8)&(mx>0.5)
    v=a[sk]; lum=v.mean(1); top=v[lum>np.percentile(lum,40)]; base=np.median(top,0)
    print(f.split('/')[-1],'#%02X%02X%02X'%tuple((base*255).astype(int)),sk.sum())
