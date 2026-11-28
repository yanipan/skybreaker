# Magenta-key cut-out with edge un-mixing.
# usage: cutout_magenta.py in.png out.png [--size N] [--pad P] [--square] [--hole-min 400]
# Background = pixels whose "magenta-ness" m = min(R,B) - G is high, connected to the border, plus enclosed
# magenta pockets bigger than --hole-min px. Edge pixels get alpha from m and their colour is un-mixed from
# magenta, then a 1 px choke; transparent pixels get the nearest visible colour (no halo when scaled).
import sys, numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi
args=[a for a in sys.argv[1:] if not a.startswith('--')]
def opt(n,d):
    return type(d)(sys.argv[sys.argv.index(n)+1]) if n in sys.argv else d
src,dst=args[0],args[1]
SIZE=opt('--size',0); PAD=opt('--pad',8); HOLE=opt('--hole-min',400)
a=np.asarray(Image.open(src).convert('RGB')).astype(np.float32)/255
m=np.minimum(a[...,0],a[...,2])-a[...,1]
core=m>opt("--core",0.55)
lab,n=ndi.label(core)
border=set(np.unique(np.concatenate([lab[0],lab[-1],lab[:,0],lab[:,-1]])))-{0}
sizes=ndi.sum(core,lab,range(1,n+1))
bg=np.zeros_like(core)
for i in range(1,n+1):
    if i in border or (sizes[i-1]>=HOLE and np.median(m[lab==i])>opt("--holem",0.8)):
        bg|=lab==i
# alpha: 0 in bg; in a 3px band around bg alpha from m (navy outline has m~0.1)
band=ndi.binary_dilation(bg,iterations=3)&~bg
alpha=np.ones(m.shape,np.float32); alpha[bg]=0
mb=np.clip((m[band]-0.08)/(0.9-0.08),0,1)
alpha[band]=1-mb
# un-mix colour from magenta
B=np.array([1,0,1],np.float32)
al=np.clip(alpha,1e-3,1)[...,None]
fg=np.clip((a-(1-al)*B)/al,0,1)
# choke 1px: erode alpha a bit at the outer edge
alpha=np.minimum(alpha, ndi.grey_erosion(alpha,size=(2,2)))
alpha[alpha<0.04]=0
# bleed colour into transparent pixels
vis=alpha>0.5
idx=ndi.distance_transform_edt(~vis,return_distances=False,return_indices=True)
fg=np.where((alpha<0.5)[...,None], fg[idx[0],idx[1]], fg)
out=np.dstack([fg,alpha])
im=Image.fromarray((out*255).round().astype(np.uint8),'RGBA')
bb=im.getchannel('A').point(lambda v:255 if v>8 else 0).getbbox()
im=im.crop(bb)
if '--square' in sys.argv or SIZE:
    w,h=im.size; s=max(w,h)+2*PAD
    canvas=Image.new('RGBA',(s,s),(0,0,0,0))
    # keep bled colour: fill canvas with edge colour transparent
    canvas.paste(im,((s-w)//2,(s-h)//2))
    im=canvas
    if SIZE: im=im.resize((SIZE,SIZE),Image.LANCZOS)
else:
    w,h=im.size; c=Image.new('RGBA',(w+2*PAD,h+2*PAD),(0,0,0,0)); c.paste(im,(PAD,PAD)); im=c
im.save(dst); print(dst, im.size)
