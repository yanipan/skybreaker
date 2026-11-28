# Draws the sky scoreboard (3 star rings: Vex's hat, Kai's goggles, Pepper's scarf) over a still.
# usage: python scoreboard.py in.png out.png STATE [ycenter_frac]   STATE = S0 (all empty) | S1 | S2 | S3 | S4
import sys, math
from PIL import Image, ImageDraw, ImageFilter
src,dst,state=sys.argv[1],sys.argv[2],sys.argv[3]; yc=float(sys.argv[4]) if len(sys.argv)>4 else 0.105
im=Image.open(src).convert('RGBA'); W,H=im.size
R=W/8.4   # ring radius: each ring about a quarter of the width
def circ(cx,cy,r,n,a0=math.pi/2): return [(cx+r*math.cos(a0+2*math.pi*i/n), cy+r*math.sin(a0+2*math.pi*i/n)) for i in range(n)]
HAT=[(-0.98,-0.2),(-0.75,0.18),(-0.4,0.32),(0.0,0.3),(0.4,0.32),(0.75,0.18),(0.98,-0.2),(0.6,-0.05),(0.42,-0.45),(0.0,-0.56),(-0.42,-0.45),(-0.6,-0.05)]
FEATHER=[(0.0,-0.56),(0.18,-0.86),(0.48,-1.0)]
GOG=circ(-0.45,0.05,0.4,7)+circ(0.45,0.05,0.4,7,math.pi/2)
GOG_STRAP=[(-1.0,-0.05),(1.0,-0.05)]
SCARF=[(-0.82,-0.42),(-0.5,-0.2),(-0.2,-0.3),(0.1,-0.05),(0.35,0.1),(0.55,-0.02),(0.8,0.2),(0.6,0.45),(0.3,0.55)]
def star(d,x,y,r,fill):
    pts=[]
    for i in range(10):
        a=-math.pi/2+i*math.pi/5; rr=r if i%2==0 else r*0.45; pts.append((x+rr*math.cos(a),y+rr*math.sin(a)))
    d.polygon(pts,fill=fill)
glow=Image.new('RGBA',im.size,(0,0,0,0)); g=ImageDraw.Draw(glow)
top=Image.new('RGBA',im.size,(0,0,0,0)); t=ImageDraw.Draw(top)
def ring(cx,shapes,lit,scale=1.0,dim=False):
    cy=yc*H
    for (x,y) in circ(cx,cy,R*1.02,28): t.ellipse((x-2.5,y-2.5,x+2.5,y+2.5),fill=(200,215,255,110))
    allpts=[[(cx+px*R*0.9*scale,cy+py*R*0.9*scale) for px,py in s] for s in shapes]
    order=[p for s in allpts for p in s]; nlit=lit if isinstance(lit,int) else round(lit*len(order)); k=0
    for s in allpts:
        litpts=[]
        for (x,y) in s:
            if k<nlit: litpts.append((x,y))
            else: t.ellipse((x-3,y-3,x+3,y+3),fill=(210,220,255,90))
            k+=1
        col=(255,236,160,255) if not dim else (235,215,150,190)
        if len(litpts)>1:
            closed = (len(s)>=7) and len(litpts)==len(s)
            seq=litpts+([litpts[0]] if closed else [])
            g.line(seq,fill=(255,220,120,200),width=int(W*0.016)); t.line(seq,fill=(255,245,210,235),width=max(3,int(W*0.006)))
        for (x,y) in litpts:
            g.ellipse((x-W*0.016,y-W*0.016,x+W*0.016,y+W*0.016),fill=(255,215,110,200)); star(t,x,y,W*0.012,col)
def run():
    hat=[HAT,FEATHER]; gog=[GOG[:7],GOG[7:],GOG_STRAP]; sc=[SCARF]
    nh=sum(map(len,hat)); ng=sum(map(len,gog))
    if state=='S0': ring(W*0.2,hat,0); ring(W*0.5,gog,0); ring(W*0.8,sc,0)
    if state=='S1': ring(W*0.2,hat,0.5); ring(W*0.5,gog,2); ring(W*0.8,sc,0)
    if state=='S2': ring(W*0.2,hat,nh-2); ring(W*0.5,gog,0.5); ring(W*0.8,sc,0)
    if state=='S3': ring(W*0.2,hat,nh-1,dim=True); ring(W*0.5,gog,ng-1,dim=True); ring(W*0.8,sc,0)
    if state=='S3H': ring(W*0.2,hat,nh-1); ring(W*0.5,gog,0.6); ring(W*0.8,sc,0)
    if state=='S4': ring(W*0.2,hat,nh,scale=1.22); ring(W*0.5,gog,ng); ring(W*0.8,sc,len(SCARF))
run()
glow=glow.filter(ImageFilter.GaussianBlur(W*0.008)); im.alpha_composite(glow); im.alpha_composite(top)
im.convert('RGB').save(dst); print('ok',state,dst)
