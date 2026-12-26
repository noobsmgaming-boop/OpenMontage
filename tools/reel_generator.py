#!/usr/bin/env python3
"""Render a short vertical voxel-style Hindi story reel without paid APIs.

This is a deterministic 2.5D animation prototype, not a generative-video model.
It creates original blocky artwork, Hindi narration (espeak-ng), captions and MP4.
"""
from PIL import Image, ImageDraw, ImageFont
import math, os, subprocess, shutil
from pathlib import Path

OUT = Path(os.environ.get("OUTPUT_DIR", "output"))
FRAMES = OUT / "frames"
OUT.mkdir(exist_ok=True)
FRAMES.mkdir(exist_ok=True)
W, H, FPS, SECONDS = 720, 1280, 12, 36
TOTAL = FPS * SECONDS
FONT_PATH = "/usr/share/fonts/truetype/noto/NotoSansDevanagari-Regular.ttf"
BOLD_PATH = "/usr/share/fonts/truetype/noto/NotoSansDevanagari-Bold.ttf"
font = ImageFont.truetype(FONT_PATH, 34) if Path(FONT_PATH).exists() else ImageFont.load_default()
small = ImageFont.truetype(FONT_PATH, 27) if Path(FONT_PATH).exists() else ImageFont.load_default()
bold = ImageFont.truetype(BOLD_PATH, 42) if Path(BOLD_PATH).exists() else font

def rect(d, xy, fill, outline=None, width=1):
    d.rectangle(xy, fill=fill, outline=outline, width=width)

def block(d, x, y, s, color):
    # Small isometric-looking voxel with top and side faces.
    r,g,b = tuple(bytes.fromhex(color.lstrip("#")))
    top = (min(255,r+35), min(255,g+35), min(255,b+35))
    side = (int(r*.68), int(g*.68), int(b*.68))
    d.polygon([(x,y),(x+s//2,y-s//4),(x+s,y),(x+s//2,y+s//4)], fill=top)
    d.polygon([(x,y),(x+s//2,y+s//4),(x+s//2,y+s+s//4),(x,y+s)], fill=color)
    d.polygon([(x+s//2,y+s//4),(x+s,y),(x+s,y+s),(x+s//2,y+s+s//4)], fill=side)

def draw_frame(i):
    t=i/FPS
    im=Image.new("RGB",(W,H),(112,174,220)); d=ImageDraw.Draw(im)
    # sky and distant blocky village
    rect(d,(0,0,W,790),(117,177,222))
    for x,h,c in [(25,220,"#E6A18C"),(155,280,"#D98B78"),(535,240,"#E7B58D"),(625,190,"#D58C86")]:
        rect(d,(x,590-h,x+125,600),c)
        rect(d,(x+18,625-h,x+48,625-h+65),"#4E6475")
        rect(d,(x+73,625-h,x+103,625-h+65),"#4E6475")
        rect(d,(x-8,590-h,x+132,590-h+20),"#B85D59")
    # ground
    rect(d,(0,790,W,H),(190,166,125))
    for x in range(-40,W+80,100):
        block(d,x,855+(x%3)*14,72,"#6EAD71" if x%2 else "#D7B27B")
    # sun and clouds
    d.ellipse((535,105,640,210),fill=(255,220,130))
    for x,y in [(70,190),(270,120),(430,250)]:
        d.ellipse((x,y,x+105,y+35),fill=(226,239,245))
    # flower patch, grows after 22 sec
    growth=max(0,min(1,(t-21)/7))
    fx, fy=500, 900
    rect(d,(fx-28,fy+8,fx+28,fy+30),"#79513A")
    stem=int(120*growth)
    rect(d,(fx-7,fy-stem,fx+7,fy+12),"#34864D")
    if growth>0.05:
        cy=fy-stem
        radius=int(8+30*growth)
        for a in range(0,360,72):
            px=fx+int(math.cos(math.radians(a))*radius)
            py=cy+int(math.sin(math.radians(a))*radius)
            d.ellipse((px-15,py-15,px+15,py+15),fill=(255,190,55))
        d.ellipse((fx-16,cy-16,fx+16,cy+16),fill=(112,76,42))
        if growth>.8:
            d.ellipse((fx-55,cy-55,fx+55,cy+55),outline=(255,242,160),width=5)
    # boy: blocky body and head, bends to water flower mid-story
    bx, by = 225, 800
    rect(d,(bx-45,by-5,bx+45,by+105),"#347DBB")
    rect(d,(bx-37,by+105,bx-5,by+185),"#654A39")
    rect(d,(bx+5,by+105,bx+37,by+185),"#654A39")
    rect(d,(bx-42,by-105,bx+42,by-20),"#C88F67")
    rect(d,(bx-48,by-125,bx+48,by-95),"#282323")
    rect(d,(bx-40,by-145,bx+30,by-110),"#282323")
    d.ellipse((bx-22,by-88,bx-10,by-76),fill="#242424")
    d.ellipse((bx+10,by-88,bx+22,by-76),fill="#242424")
    # water pot moves toward flower in middle section
    if 10<t<22:
        d.line((bx+40,by+15,fx-35,fy-15),fill="#C88F67",width=17)
        d.ellipse((fx-55,fy-35,fx-5,fy+12),fill="#B56F43")
        d.arc((fx-52,fy-32,fx-8,fy+8),180,350,fill="#F0D6A8",width=4)
    # story caption
    captions=[
      (0,6,"एक गांव था... जहां फूल नहीं खिलते थे।"),
      (6,12,"एक दिन बच्चे को सूखी कली मिली।"),
      (12,21,"उसने रोज़ उसे पानी देना शुरू किया।"),
      (21,28,"लोग हंसे... पर उसने उम्मीद नहीं छोड़ी।"),
      (28,33,"और एक सुबह चमत्कार हुआ!"),
      (33,36,"छोटी उम्मीद, बड़ी दुनिया बदल सकती है।")
    ]
    caption=next((c for a,b,c in captions if a<=t<b),"")
    # translucent caption panel
    rect(d,(22,1070,698,1225),(20,25,32))
    box=d.textbbox((0,0),caption,font=small)
    tw=box[2]-box[0]
    d.text(((W-tw)//2,1120),caption,font=small,fill="white",stroke_width=1,stroke_fill="#202020")
    d.text((28,34),"आख़िरी फूल  •  3D VOXEL STORY",font=font,fill="white",stroke_width=2,stroke_fill="#263747")
    return im

for i in range(TOTAL):
    draw_frame(i).save(FRAMES/f"{i:05d}.png")

# Narration in Hindi; if the runner lacks a Hindi voice, keep video usable and report it.
story = "एक गांव था, जहां कई सालों से एक भी फूल नहीं खिला था। एक दिन एक छोटे बच्चे को मिट्टी में एक सूखी कली मिली। लोगों ने कहा, इससे कुछ नहीं होगा। लेकिन उस बच्चे ने उम्मीद नहीं छोड़ी। वह रोज उस कली को पानी देता रहा। और एक सुबह, एक चमत्कार हुआ। उस कली से सुनहरा फूल खिल उठा। याद रखना, छोटी सी उम्मीद भी पूरी दुनिया बदल सकती है।"
voice_ok = False
if shutil.which("espeak-ng"):
    p=subprocess.run(["espeak-ng","-v","hi","-s","142","-w",str(OUT/"narration.wav"),story],capture_output=True)
    voice_ok = p.returncode == 0 and (OUT/"narration.wav").exists()
elif shutil.which("espeak"):
    p=subprocess.run(["espeak","-v","hi","-s","142","-w",str(OUT/"narration.wav"),story],capture_output=True)
    voice_ok = p.returncode == 0 and (OUT/"narration.wav").exists()

video=OUT/"last-flower-hindi-reel.mp4"
cmd=["ffmpeg","-y","-loglevel","error","-framerate",str(FPS),"-i",str(FRAMES/"%05d.png"),"-c:v","libx264","-pix_fmt","yuv420p","-vf","scale=720:1280","-r",str(FPS),str(OUT/"silent.mp4")]
subprocess.run(cmd,check=True)
if voice_ok:
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",str(OUT/"silent.mp4"),"-i",str(OUT/"narration.wav"),"-filter_complex","[1:a]apad,volume=1.0[a]","-map","0:v","-map","[a]","-c:v","copy","-c:a","aac","-shortest",str(video)],check=True)
else:
    shutil.copy2(OUT/"silent.mp4",video)
print(f"Created {video}; Hindi narration={'yes' if voice_ok else 'unavailable (video-only)'}")
