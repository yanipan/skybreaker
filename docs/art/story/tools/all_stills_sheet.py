# Builds docs/art/story/all_stills_sheet.jpg: the 23 locked stills in script order, labelled, caption line dashed.
import os, re
from PIL import Image, ImageDraw, ImageFont
S=os.path.expanduser('~/Skybreaker/'); D=S+'docs/art/story/'
names=re.findall(r'^\| \w+ \| (cutscene_\w+) \|', open(S+'docs/story/STORY_RACE2.md').read(), re.M)
fp=S+'assets/fonts/Fredoka.ttf'
if not os.path.exists(fp):
    import glob; fp=glob.glob(S+'assets/fonts/*.ttf')[0]
F=ImageFont.truetype(fp,20); H=480; Wc=320; COLS=6; PAD=16; LAB=56
rows=(len(names)+COLS-1)//COLS
sheet=Image.new('RGB',(COLS*(Wc+PAD)+PAD, rows*(H+LAB+PAD)+PAD),(20,25,61)); d=ImageDraw.Draw(sheet)
for i,n in enumerate(names):
    x=PAD+(i%COLS)*(Wc+PAD); y=PAD+(i//COLS)*(H+LAB+PAD); p=D+'stills/'+n+'.png'
    if os.path.exists(p):
        im=Image.open(p).convert('RGB').resize((Wc,H),Image.LANCZOS); dd=ImageDraw.Draw(im)
        for xx in range(0,Wc,12): dd.line((xx,H*2//3,xx+6,H*2//3),fill=(255,255,255),width=1)
        sheet.paste(im,(x,y))
    else: d.rectangle((x,y,x+Wc,y+H),outline=(255,80,80),width=3); d.text((x+10,y+H//2),'MISSING',font=F,fill=(255,80,80))
    lab=n.replace('cutscene_',''); d.text((x,y+H+4),lab[:30],font=F,fill=(244,247,255)); d.text((x,y+H+28),lab[30:],font=F,fill=(244,247,255))
sheet.save(D+'all_stills_sheet.jpg',quality=85); print(sheet.size, len(names))
