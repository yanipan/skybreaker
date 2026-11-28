# Builds docs/art/round2/sheet_before_after.jpg (4 bands). Paths are fixed below.
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
S='/Users/yanivshimoy/Skybreaker/'
A=S+'assets/sprites/'; R2=S+'docs/art/round2/'
BG=(20,25,61); PANEL=(43,47,107)
try: F=ImageFont.truetype(S+'assets/fonts/Fredoka.ttf',34); FS=ImageFont.truetype(S+'assets/fonts/Fredoka.ttf',24)
except Exception:
    import glob; fp=glob.glob(S+'assets/fonts/*.ttf')[0]; F=ImageFont.truetype(fp,34); FS=ImageFont.truetype(fp,24)
def flat(im,bg):
    im=im.convert('RGBA'); c=Image.new('RGBA',im.size,bg+(255,)); c.alpha_composite(im); return c.convert('RGB')
def fit(im,w,h):
    im=im.copy(); im.thumbnail((w,h),Image.LANCZOS); return im
def menu_mock(keyart_path):
    # Start screen as the game builds it when keyart exists: art COVERED, bottom scrim, logo at top of hero,
    # UI pixels (gear, tagline, buttons) lifted from the current build's capture (dark pixels made transparent).
    shot=Image.open(S+'docs/quality/after/menu/tall/07_start_with_continue.jpg').convert('RGB')
    W,H=shot.size
    ka=Image.open(keyart_path).convert('RGB'); sc=max(W/ka.width,H/ka.height)
    ka=ka.resize((round(ka.width*sc),round(ka.height*sc)),Image.LANCZOS)
    ka=ka.crop(((ka.width-W)//2,(ka.height-H)//2,(ka.width-W)//2+W,(ka.height-H)//2+H)).convert('RGBA')
    y=np.linspace(0,1,H); a=np.clip((y-0.45)/0.55,0,1)*0.85
    scrim=np.zeros((H,W,4),np.uint8); scrim[...,:3]=(20,25,61); scrim[...,3]=(a[:,None]*255).astype(np.uint8)
    ka.alpha_composite(Image.fromarray(scrim,'RGBA'))
    s=np.asarray(shot).astype(np.float32)/255; mx=s.max(2)
    al=np.clip((mx-0.16)/0.10,0,1)
    ui=np.dstack([np.asarray(shot),(al*255).astype(np.uint8)]); ui=Image.fromarray(ui,'RGBA')
    # keep only the gear (top) and everything from the tagline down; the old hero (logo+ship) is not drawn with key art
    mask=Image.new('L',(W,H),0); d=ImageDraw.Draw(mask); d.rectangle((W*0.8,0,W,H*0.15),255); d.rectangle((0,H*0.575,W,H),255)
    ui.putalpha(Image.fromarray(np.minimum(np.asarray(ui.getchannel('A')),np.asarray(mask))))
    ka.alpha_composite(ui)
    # logo: region 0,176,1024x672 of gamelogo.png, width 760 viewport px = 760*W/816 here, top of the hero
    logo=Image.open(A+'ui/gamelogo.png').convert('RGBA').crop((0,176,1024,848))
    lw=round(760*W/816); logo=logo.resize((lw,round(lw*672/1024)),Image.LANCZOS)
    ka.alpha_composite(logo,((W-lw)//2,round(H*0.115)))
    return ka.convert('RGB')
rows=[]
def band(title,items,h,bg=PANEL):
    # items: list of (img, label)
    pad=24; ws=[im.width for im,_ in items]
    W=sum(ws)+pad*(len(items)+1); Hh=h+110
    b=Image.new('RGB',(W,Hh),bg); d=ImageDraw.Draw(b); d.text((pad,14),title,font=F,fill=(255,210,63))
    x=pad
    for im,lab in items:
        b.paste(im,(x,64+(h-im.height)//2)); d.text((x,64+h+8),lab,font=FS,fill=(230,235,255)); x+=im.width+pad
    return b
import sys, os
H1=1100
old=Image.open(A+'ui/mainmenuphotoskybreaker.png').convert('RGB')
oldmenu=Image.open(S+'docs/quality/after/menu/tall/07_start_with_continue.jpg').convert('RGB')
ka=Image.open(A+'ui/keyart_start.png').convert('RGB')
rows.append(band('(a) Start screen: before / after (game logo placed as StartScreen.gd does with key art)',[
  (fit(old,H1,H1),'old start art (mainmenuphotoskybreaker)'),(fit(oldmenu,600,H1),'current build menu'),
  (fit(ka,620,H1),'new key art, 1080x1920'),(fit(menu_mock(A+'ui/keyart_start.png'),600,H1),'new key art in the menu (mock)')],H1))
H2=440
items=[(fit(flat(Image.open(A+'shop/alien%d.png'%i),PANEL),H2,H2),'old alien%d'%i) for i in (1,2)]
for m in ('idle','happy','sorry'):
    items.append((fit(flat(Image.open(A+'shop/keeper_%s.png'%m),(27,31,75)),H2,H2),'keeper_%s'%m))
rows.append(band('(b) Shopkeeper: old / Zibbo idle, happy, sorry (on #1B1F4B)',items,H2))
H3=420
items=[(fit(flat(Image.open(A+'pilot/kai_portrait_%s.png'%m),PANEL),H3,H3),m) for m in ('neutral','happy','sad','surprised')]
items.append((fit(flat(Image.open(A+'pilot/kai_full_still.png'),(27,31,75)),H3*2,H3),'full body (cut-out)'))
items.append((fit(flat(Image.open(A+'pilot/kai_full_still.png'),(255,255,255)),H3*2,H3),'same on white'))
items.append((fit(flat(Image.open(A+'playership.png'),(27,31,75)),H3,H3),'real playership'))
rows.append(band('(c) Kai: moods and full body',items,H3))
names=['coin','heart','shield','torpedo','repair','star','phaser','beam','missile','energy','sidekick','speed']
big=[(flat(Image.open(A+'ui/icons_q/%s.png'%n),(27,31,75)).resize((200,200),Image.LANCZOS),n) for n in names]
rows.append(band('(d1) New icons, 256 px (shown at 200)',big,200))
small=[]
for n in names:
    im=Image.open(A+'ui/icons_q/%s.png'%n).resize((48,48),Image.LANCZOS); c=Image.new('RGB',(100,48),(27,31,75)); c.paste(flat(im,(27,31,75)),(26,0)); small.append((c,n[:8]))
oldn=['buyhullrepair','buyshieldupgrade','buytorpedo','buyphaserweaons','buybeamweapons','buymissiles','buyenergycell','buysidekick','upgradeshipspeed']
olds=[]
for n in oldn:
    c=Image.new('RGB',(100,48),(43,47,107)); c.paste(flat(Image.open(A+'shop/%s.png'%n),(27,31,75)).resize((48,48),Image.LANCZOS),(26,0)); olds.append((c,''))
oldb=[(flat(Image.open(A+'shop/%s.png'%n),(27,31,75)).resize((120,120),Image.LANCZOS),n.replace('buy','').replace('upgrade','')[:9]) for n in oldn]
rows.append(band('(d2) New icons at 48 px',small,48))
rows.append(band('(d3) Old shop icons at 120 and 48 px',oldb+olds,120))
W=max(r.width for r in rows); Ht=sum(r.height for r in rows)+10*len(rows)
sheet=Image.new('RGB',(W,Ht),BG); y=0
for r in rows: sheet.paste(r,(0,y)); y+=r.height+10
sheet.save(R2+'sheet_before_after.jpg',quality=88); print(sheet.size)
