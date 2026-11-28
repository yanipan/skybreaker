# edge check: image on navy, on white, and 3x zoom crops of the edge
import sys
from PIL import Image
im=Image.open(sys.argv[1]).convert('RGBA'); out=sys.argv[2]
w,h=im.size; tiles=[]
for bg in [(27,31,75),(255,255,255),(255,0,255)]:
    c=Image.new('RGBA',im.size,bg+(255,)); c.alpha_composite(im); tiles.append(c.convert('RGB').resize((512,int(512*h/w))))
# zoom crop around top-left quarter edge
for bg in [(27,31,75),(255,255,255)]:
    c=Image.new('RGBA',im.size,bg+(255,)); c.alpha_composite(im)
    box=[int(v) for v in sys.argv[3].split(',')] if len(sys.argv)>3 else (w//4,h//8,w//4+170,h//8+170)
    tiles.append(c.crop(box).convert('RGB').resize((512,512),Image.NEAREST))
W=sum(t.width for t in tiles); H=max(t.height for t in tiles)
s=Image.new('RGB',(W,H),(128,128,128)); x=0
for t in tiles: s.paste(t,(x,0)); x+=t.width
s.save(out)
