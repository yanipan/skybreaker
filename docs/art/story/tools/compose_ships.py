# Composite the REAL ship sprites onto a still (story rule: the generator never draws Kai's ship).
# usage: python compose_ships.py in.png out.png sprite:cx:cy:width[:rot] ...  (fractions of the image; rot in degrees, + = counter-clockwise)
import sys, os
from PIL import Image, ImageDraw, ImageFilter
A=os.path.expanduser('~/Skybreaker/assets/sprites/')
src,dst=sys.argv[1],sys.argv[2]
im=Image.open(src).convert('RGBA'); W,H=im.size
for spec in sys.argv[3:]:
    p=spec.split(':'); name=p[0]; cx,cy,w=map(float,p[1:4]); rot=float(p[4]) if len(p)>4 else 0
    sp=Image.open(A+name+'.png').convert('RGBA')
    bb=sp.getchannel('A').point(lambda a:255 if a>20 else 0).getbbox(); sp=sp.crop(bb)
    if name in ('playership','sidekickship'):   # engine glow under the nozzles, drawn before rotation
        sw,sh=sp.size; c=Image.new('RGBA',(sw,int(sh*1.35)),(0,0,0,0)); g=Image.new('RGBA',c.size,(0,0,0,0))
        d=ImageDraw.Draw(g); col=(53,224,255,200) if name=='playership' else (255,160,50,200)
        for fx in (0.36,0.64): d.ellipse((sw*fx-sw*0.07,sh*0.88,sw*fx+sw*0.07,sh*1.3),fill=col)
        g=g.filter(ImageFilter.GaussianBlur(sw*0.03)); c.alpha_composite(g); c.alpha_composite(sp,(0,0)); sp=c
    if rot: sp=sp.rotate(rot,expand=True,resample=Image.BICUBIC)
    tw=int(w*W); th=int(sp.height*tw/sp.width); sp=sp.resize((tw,th),Image.LANCZOS)
    im.alpha_composite(sp,(int(cx*W-tw/2),int(cy*H-th/2)))
im.convert('RGB').save(dst); print('ok',dst)
