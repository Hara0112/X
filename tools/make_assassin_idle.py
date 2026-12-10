#!/usr/bin/env python3
"""Dựng idle.png cho Luneth (4 khung x 8 hướng, ô 192px) từ 4 tranh đứng.
Chạy: python3 tools/make_assassin_idle.py <thư_mục_ảnh_gốc>"""
import sys, os
import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage

SRC = sys.argv[1]
OUT = "assets/characters/assassin/sheets/idle.png"
CELL, FEET, HEIGHT = 192, 170, 150

def cutout(name):
    a = np.array(Image.open(os.path.join(SRC, name)).convert("RGBA"))
    if a[0, 0, 3] > 0:  # nền đen: xoá vùng nối viền + các lỗ kín đủ lớn giữa lọn tóc
        dark = a[..., :3].max(axis=2) <= 9
        lab, n = ndimage.label(dark)
        size = np.bincount(lab.ravel())
        edge = np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])
        kill = size > 60
        kill[edge] = True
        kill[0] = False
        a[kill[lab], 3] = 0
    # bỏ hạt nhiễu rời
    lab, n = ndimage.label(a[..., 3] > 20)
    size = np.bincount(lab.ravel()); keep = size > 200; keep[0] = False
    a[~keep[lab], 3] = 0
    im = Image.fromarray(a)
    return im.crop(im.getbbox())

def place(im):
    s = HEIGHT / im.height
    w = round(im.width * s)
    small = im.convert("RGBa").resize((w, HEIGHT), Image.LANCZOS).convert("RGBA")
    # neo theo giữa hai bàn chân (không theo khung bao, vì tóc/áo lệch một bên)
    al = np.array(small)[..., 3]
    xs = np.where(al[-14:] > 128)[1]
    cx = (xs.min() + xs.max()) / 2
    x = round(CELL / 2 - cx)
    x = max(1, min(x, CELL - 1 - w))  # không cắt tóc/áo
    cell = Image.new("RGBA", (CELL, CELL))
    cell.paste(small, (x, FEET - HEIGHT))
    return cell, x + cx

def breathe(cell, cx, f):
    """Thở: thân trên nhún, chân cố định; ngọn tóc/áo phất nhẹ, trễ pha."""
    a = np.array(cell.convert("RGBa"), dtype=float)
    yy, xx = np.mgrid[0:CELL, 0:CELL].astype(float)
    lift = [0.0, 0.8, 1.5, 0.8][f]
    body = np.clip((FEET - 18 - yy) / 40, 0, 1)
    side = np.clip((np.abs(xx - cx) - 22) / 45, 0, 1)
    flow = np.sin(f * np.pi / 2 - np.pi / 2)
    dy = lift * body + 1.6 * flow * side
    dx = 1.0 * flow * side * np.sign(xx - cx)
    out = np.stack([ndimage.map_coordinates(a[..., c], [yy + dy, xx - dx], order=1) for c in range(4)], -1)
    return Image.frombytes("RGBa", (CELL, CELL), np.clip(out + 0.5, 0, 255).astype(np.uint8).tobytes()).convert("RGBA")

front = place(cutout("1000058940.png"))
side_l = cutout("1000058942.png")
back = place(cutout("1000058946.png"))
quarter_r = cutout("1000057149.png")
w, e = place(side_l), place(ImageOps.mirror(side_l))
se, sw = place(quarter_r), place(ImageOps.mirror(quarter_r))
rows = [e, se, front, sw, w, w, back, e]  # e se s sw w nw n ne

os.makedirs(os.path.dirname(OUT), exist_ok=True)
sheet = Image.new("RGBA", (CELL * 4, CELL * 8))
for r, (cell, cx) in enumerate(rows):
    for f in range(4):
        sheet.paste(breathe(cell, cx, f), (f * CELL, r * CELL))
sheet.save(OUT)
