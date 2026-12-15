#!/usr/bin/env python3
"""Draft icon (Union Jack integrated) + screenshot frames all formats.
Draft only: Gary/Pixel/hard-visual-zoom owed before submit."""
from PIL import Image, ImageDraw, ImageFont
import pathlib
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "store-assets"; SHOTS = OUT / "screenshots"
SHOTS.mkdir(parents=True, exist_ok=True)
NAVY=(11,31,75); RED=(200,16,46); WHITE=(255,255,255)
def font(sz):
    for p in ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
              "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"]:
        try: return ImageFont.truetype(p, sz)
        except Exception: pass
    return ImageFont.load_default()
def union_jack(d, x, y, w, h):
    d.rectangle([x,y,x+w,y+h], fill=(1,33,105))
    d.line([x,y,x+w,y+h], fill=WHITE, width=int(h*0.18))
    d.line([x+w,y,x,y+h], fill=WHITE, width=int(h*0.18))
    d.line([x,y,x+w,y+h], fill=RED, width=int(h*0.06))
    d.line([x+w,y,x,y+h], fill=RED, width=int(h*0.06))
    d.rectangle([x+w*0.36,y,x+w*0.64,y+h], fill=WHITE)
    d.rectangle([x,y+h*0.34,x+w,y+h*0.66], fill=WHITE)
    d.rectangle([x+w*0.42,y,x+w*0.58,y+h], fill=RED)
    d.rectangle([x,y+h*0.42,x+w,y+h*0.58], fill=RED)
def icon(size=1024):
    im=Image.new("RGB",(size,size),NAVY); d=ImageDraw.Draw(im)
    union_jack(d,0,0,size,int(size*0.52))
    d.rectangle([0,int(size*0.52),size,size],fill=NAVY)
    d.text((size/2,size*0.66),"SMSTS",font=font(int(size*0.17)),fill=WHITE,anchor="mm")
    d.text((size/2,size*0.83),"SSSTS",font=font(int(size*0.17)),fill=(255,205,0),anchor="mm")
    return im
icon().save(OUT/"icon-1024.png")
icon(512).save(OUT/"icon-512-play.png")
HEADLINES=["SMSTS + SSSTS\nin one app","216 practice\nquestions, explained","Timed mock\nexams","Flashcards for\nthe key facts","Track your\nreadiness","Supervisor, manager\n& refresher"]
ROWS=[["SMSTS  •  SSSTS  •  Refresher","Practice 10 questions","Timed mock exam","Flashcards"],
["Health & safety law","CDM 2015","Working at height","Every answer explained"],
["25 questions","45-minute timer","Flag for review","Score + full review"],
["24 topic cards","Tap to reveal","Know it / still learning","Key facts, fast"],
["Questions answered","% correct","Best mock score","Progress per track"],
["SSSTS Supervisor","SMSTS Manager","Refresher","One app, three tracks"]]
def fit_font(draw, text, max_w, start):
    sz=start
    while sz>10:
        f=font(sz)
        if all(draw.textlength(line,font=f)<=max_w for line in text.split("\n")):
            return f
        sz-=4
    return font(sz)
FORMATS={"iphone-6.9":(1290,2796),"ipad-13":(2064,2752),"play-phone":(1080,1920),
         "play-7in":(1200,1920),"play-10in":(1600,2560)}
for name,(w,h) in FORMATS.items():
    for i,head in enumerate(HEADLINES,1):
        im=Image.new("RGB",(w,h),NAVY); d=ImageDraw.Draw(im)
        union_jack(d,0,0,w,int(h*0.10))
        d.multiline_text((w/2,h*0.20),head,font=fit_font(d,head,w*0.88,int(w*0.085)),fill=WHITE,anchor="mm",align="center",spacing=int(w*0.02))
        # phone-card mock of app UI (no paywall/ads in frame)
        cx,cy,cw,ch=w*0.14,h*0.34,w*0.72,h*0.52
        d.rounded_rectangle([cx,cy,cx+cw,cy+ch],radius=int(w*0.04),fill=WHITE)
        d.text((cx+cw/2,cy+ch*0.10),"SMSTS + SSSTS",font=font(int(w*0.045)),fill=NAVY,anchor="mm")
        for j,t in enumerate(ROWS[i-1]):
            yy=cy+ch*(0.24+j*0.17)
            d.rounded_rectangle([cx+cw*0.08,yy,cx+cw*0.92,yy+ch*0.12],radius=int(w*0.02),
                                fill=(232,238,250) if j<3 else (255,243,205))
            d.text((cx+cw/2,yy+ch*0.06),t,font=fit_font(d,t,cw*0.78,int(w*0.032)),fill=NAVY,anchor="mm")
        d.text((w/2,h*0.93),"Independent study aid — not CITB",font=font(int(w*0.028)),fill=(180,195,225),anchor="mm")
        im.save(SHOTS/f"{name}-{i}.png")
print("assets done", len(list(SHOTS.glob('*.png'))), "screenshots")
