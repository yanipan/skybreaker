# Builds docs/art/story/test_batch_sheet.jpg. Run with ~/.venvs/qshot/bin/python (has PIL).
import os
from PIL import Image, ImageDraw, ImageFont
S=os.path.expanduser('~/Skybreaker/'); D=S+'docs/art/story/'; A=S+'assets/sprites/'
BG=(20,25,61); H=600; PAD=24; LAB=44
fp=S+'assets/fonts/Fredoka.ttf'
if not os.path.exists(fp):
    import glob; fp=glob.glob(S+'assets/fonts/*.ttf')[0]
F=ImageFont.truetype(fp,26); FT=ImageFont.truetype(fp,40)
def load(p,h):
    im=Image.open(p).convert('RGBA'); b=Image.new('RGBA',im.size,(27,31,75,255)); b.alpha_composite(im)
    return b.convert('RGB').resize((round(im.width*h/im.height),h),Image.LANCZOS)
rows=[
 ('Character sheets (new)',[(D+'ref/orbi_sheet.png','Orbi'),(D+'ref/pepper_sheet.png','Pepper'),(D+'ref/vex_sheet.png','Captain Vex'),(D+'ref/skybreaker_sheet.png','Skybreaker (top: asleep+locked, bottom: free)'),(D+'ref/archon_sheet.png','Null Archon')]),
 ('Test stills (new, dashed line = caption zone)',[(D+'stills/'+n+'.png',n.replace('cutscene_','')) for n in ['cutscene_00_intro_01_sky_cracks','cutscene_00_intro_03_vex_on_screen','cutscene_00_intro_04_kai_launch','cutscene_02_act2_02_zibbo_toaster','cutscene_04_act4_01_giant_found']]),
 ('Existing locked art (for comparison)',[(A+'pilot/kai_portrait_neutral.png','Kai portrait'),(A+'pilot/kai_full_still.png','Kai full'),(A+'shop/keeper_idle.png','Zibbo'),(A+'ui/keyart_start.png','Start key art'),(A+'playership.png','Player ship'),(A+'enemy_grunt.png','Raider')]),
]
built=[]
for title,items in rows:
    cells=[]
    for p,l in items:
        if not os.path.exists(p): continue
        im=load(p,H)
        if '/stills/' in p:
            d=ImageDraw.Draw(im); y=int(H*2/3)
            for x in range(0,im.width,16): d.line((x,y,x+8,y),fill=(255,255,255),width=2)
        cells.append((im,l))
    w=sum(max(c[0].width,F.getlength(c[1])+8) for c in cells)+PAD*(len(cells)+1)
    built.append((title,cells,int(w)))
W=max(b[2] for b in built); Ht=sum(60+H+LAB+PAD for _ in built)+PAD
sheet=Image.new('RGB',(W,Ht),BG); d=ImageDraw.Draw(sheet); y=PAD
for title,cells,_ in built:
    d.text((PAD,y),title,font=FT,fill=(255,210,63)); y+=60; x=PAD
    for im,l in cells:
        sheet.paste(im,(x,y)); d.text((x,y+H+8),l,font=F,fill=(244,247,255))
        x+=int(max(im.width,F.getlength(l)+8))+PAD
    y+=H+LAB+PAD
sheet.save(D+'test_batch_sheet.jpg',quality=86); print(sheet.size)
