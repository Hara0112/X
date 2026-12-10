#!/usr/bin/env python3
"""Sinh icon skill 16x16 và nhãn tên 3x5 cho Kaelen/Seraphyne (cùng phong cách icon Luneth).
Chạy: python3 tools/gen_hero_ui_assets.py   (ghi vào luneth/ui/textures/)"""
from PIL import Image, ImageDraw
import os
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "luneth/ui/textures")

def new(): return Image.new("RGBA", (16, 16), (0, 0, 0, 0))
def px(d, pts, c):
    for p in pts: d.point(p, fill=c)

GOLD=(232,207,106,255); GOLD_D=(168,140,52,255); WHITE=(245,250,255,255)
TEAL=(91,224,196,255); BLUE=(120,170,255,255); ICE=(170,235,255,255)
PURP=(176,140,255,255); PURP_D=(110,80,190,255); ORNG=(255,150,60,255); RED=(240,80,60,255)

icons = {}

# Kaelen
im=new(); d=ImageDraw.Draw(im)                       # quick_shot: một viên đạn bay
d.rectangle((3,7,10,8),fill=GOLD); d.rectangle((11,6,12,9),fill=WHITE); px(d,[(13,7),(13,8)],WHITE)
d.line((0,7,2,7),fill=GOLD_D); d.line((0,8,2,8),fill=GOLD_D); icons["icon_quick_shot"]=im

im=new(); d=ImageDraw.Draw(im)                       # piercing_round: đạn xuyên qua nhiều vòng
for x in (4,8,12): d.arc((x-2,4,x+1,11),270,90,fill=GOLD_D)
d.rectangle((1,7,13,8),fill=GOLD); d.rectangle((13,6,14,9),fill=WHITE); px(d,[(15,7),(15,8)],WHITE); icons["icon_piercing_round"]=im

im=new(); d=ImageDraw.Draw(im)                       # deadeye_shot: tâm ngắm
d.ellipse((2,2,13,13),outline=GOLD); d.line((8,0,8,4),fill=GOLD); d.line((8,11,8,15),fill=GOLD)
d.line((0,8,4,8),fill=GOLD); d.line((11,8,15,8),fill=GOLD); d.rectangle((7,7,8,8),fill=RED); icons["icon_deadeye_shot"]=im

im=new(); d=ImageDraw.Draw(im)                       # rolling_shot: mũi tên vòng + đạn
d.arc((2,3,12,13),40,330,fill=GOLD); d.polygon([(10,2),(14,5),(9,6)],fill=GOLD)
d.rectangle((6,7,9,8),fill=WHITE); icons["icon_rolling_shot"]=im

im=new(); d=ImageDraw.Draw(im)                       # storm_barrage: loạt đạn xiên
for i,(x,y) in enumerate([(1,10),(5,6),(9,2)]):
    d.line((x,y+3,x+4,y-1),fill=GOLD,width=1); px(d,[(x+5,y-2)],WHITE)
d.line((1,4,5,0),fill=GOLD_D); d.line((9,13,13,9),fill=GOLD_D); icons["icon_storm_barrage"]=im

# Seraphyne
im=new(); d=ImageDraw.Draw(im)                       # astral_bolt: quả cầu phép có đuôi
d.ellipse((7,5,12,10),fill=PURP); d.ellipse((8,6,10,8),fill=WHITE)
d.line((1,9,6,8),fill=PURP_D); d.line((2,11,6,9),fill=PURP_D); icons["icon_astral_bolt"]=im

im=new(); d=ImageDraw.Draw(im)                       # frost_nova: bông tuyết
for a,b in [((8,1),(8,14)),((2,4),(13,11)),((2,11),(13,4))]: d.line(a+b,fill=ICE)
px(d,[(8,0),(8,15),(1,4),(14,11),(1,11),(14,4)],WHITE); d.rectangle((7,7,8,8),fill=WHITE); icons["icon_frost_nova"]=im

im=new(); d=ImageDraw.Draw(im)                       # meteor_fall: thiên thạch rơi chéo
d.ellipse((8,7,14,13),fill=ORNG); d.ellipse((10,9,12,11),fill=(255,230,150,255))
d.line((1,1,8,8),fill=RED); d.line((1,3,7,9),fill=ORNG); d.line((3,1,9,7),fill=ORNG); icons["icon_meteor_fall"]=im

im=new(); d=ImageDraw.Draw(im)                       # blink: hai bóng + mũi tên
d.ellipse((1,5,5,10),outline=PURP_D); d.line((6,8,11,8),fill=PURP); d.polygon([(10,5),(14,8),(10,11)],fill=WHITE)
px(d,[(0,2),(2,13),(14,2),(13,13)],PURP); icons["icon_blink"]=im

im=new(); d=ImageDraw.Draw(im)                       # astral_cataclysm: sao 8 cánh
c=(8,8)
for a in [(8,0),(8,15),(0,8),(15,8)]: d.line(c+a,fill=PURP)
for a in [(2,2),(13,13),(2,13),(13,2)]: d.line(c+a,fill=PURP_D)
d.ellipse((5,5,10,10),fill=WHITE); d.ellipse((6,6,9,9),fill=PURP); icons["icon_astral_cataclysm"]=im

for k,v in icons.items(): v.save(os.path.join(OUT,k+".png"))

# Nhãn tên: font 3x5 + viền tối 1px (giống nhãn Luneth, cao 7px)
G = {
 "A":["010","101","111","101","101"],"E":["111","100","110","100","111"],"K":["101","101","110","101","101"],
 "L":["100","100","100","100","111"],"N":["110","101","101","101","101"],"S":["011","100","010","001","110"],
 "R":["110","101","110","101","101"],"P":["110","101","110","100","100"],"H":["101","101","111","101","101"],
 "Y":["101","101","010","010","010"],"M":["101","111","111","101","101"],"F":["111","100","110","100","100"],
 "O":["010","101","101","101","010"],"C":["011","100","100","100","011"],"U":["101","101","101","101","111"],
 "I":["111","010","010","010","111"],"T":["111","010","010","010","010"],"D":["110","101","101","101","110"],
 " ":["000"]*5,
}
def label(text, color, name):
    w=len(text)*4-1
    im=Image.new("RGBA",(w,7),(0,0,0,0)); 
    for i,ch in enumerate(text):
        for y,row in enumerate(G[ch]):
            for x,b in enumerate(row):
                if b=="1":
                    X,Y=i*4+x,1+y
                    for dx,dy in [(1,1)]:
                        if X+dx<w and Y+dy<7: im.putpixel((X+dx,Y+dy),(0,13,18,220))
    for i,ch in enumerate(text):
        for y,row in enumerate(G[ch]):
            for x,b in enumerate(row):
                if b=="1": im.putpixel((i*4+x,1+y),color)
    im.save(os.path.join(OUT,name+".png"))
label("KAELEN",(232,207,106,255),"lbl_kaelen")
label("SERAPHYNE",(176,140,255,255),"lbl_seraphyne")
label("FOCUS",(232,207,106,255),"lbl_focus")
label("MANA",(120,170,255,255),"lbl_mana")
label("RES",(176,140,255,255),"lbl_res")
print("OK",len(icons),"icons")
