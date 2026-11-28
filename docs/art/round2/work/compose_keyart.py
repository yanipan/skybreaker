# Layered start-screen key art: plate + real enemy sprites + Kai cut-out + REAL playership.png with engine glow.
# usage: compose_keyart.py plate.png kai_cutout.png out.png
import sys, numpy as np
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw
R='/Users/yanivshimoy/Skybreaker/assets/sprites/'
W,H=1080,1920
plate=Image.open(sys.argv[1]).convert('RGB').resize((W,H),Image.LANCZOS).convert('RGBA')
def sprite(name,width,rot=0,dim=1.0,sat=1.0):
    s=Image.open(R+name).convert('RGBA'); s=s.crop(s.getchannel('A').getbbox())
    s=s.resize((width,int(s.height*width/s.width)),Image.LANCZOS)
    if sat!=1.0 or dim!=1.0:
        rgb=ImageEnhance.Color(s.convert('RGB')).enhance(sat); rgb=ImageEnhance.Brightness(rgb).enhance(dim)
        rgb.putalpha(s.getchannel('A')); s=rgb
    if rot: s=s.rotate(rot,expand=True,resample=Image.BICUBIC)
    return s
def glow(img,cx,cy,r,color,alpha):
    g=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(g)
    d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=color+(alpha,)); g=g.filter(ImageFilter.GaussianBlur(r*0.45))
    return Image.alpha_composite(img,g)
canvas=plate
# distant raiders: real enemy sprites, small, a bit dimmer and less saturated (far away), flying down
for name,x,y,w,rot in [('enemy_grunt.png',950,770,120,-8),('enemy_strafer.png',560,690,92,4),('enemy_lancer.png',1000,1010,96,-12),('enemy_grunt.png',120,640,104,10)]:
    s=sprite(name,w,rot,dim=0.92,sat=0.9)
    canvas=glow(canvas,x,y,int(w*0.55),(215,38,61),50)
    canvas.alpha_composite(s,(x-s.width//2,y-s.height//2))
# Kai, lower half, left of centre
kai=Image.open(sys.argv[2]).convert('RGBA'); kai=kai.crop(kai.getchannel('A').getbbox())
kh=int(H*float(sys.argv[4]) if len(sys.argv)>4 else H*0.62); kai=kai.resize((int(kai.width*kh/kai.height),kh),Image.LANCZOS)
kx=int(W*0.30)-kai.width//2; ky=int(H*float(sys.argv[5])) if len(sys.argv)>5 else H-kh
# real player ship, climbing toward the crack, right of centre, with its own engine glow
ship=sprite('playership.png',390,rot=-8)
sx,sy=int(W*0.70),int(H*0.45)
canvas=glow(canvas,sx+14,sy+150,125,(53,224,255),120)
canvas=glow(canvas,sx+14,sy+168,55,(220,250,255),160)
canvas.alpha_composite(ship,(sx-ship.width//2,sy-ship.height//2))
canvas.alpha_composite(kai,(kx,ky))
canvas.convert('RGB').save(sys.argv[3],optimize=True); print('ok',sys.argv[3])
