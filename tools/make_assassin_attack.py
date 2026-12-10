#!/usr/bin/env python3
"""Dựng attack.png (4 khung x 8 hướng, ô 256x224) và bộ VFX cho Luneth.
Chạy từ gốc dự án: python3 tools/make_assassin_attack.py <thư_mục_ảnh_gốc>"""
import sys, os
import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage

SRC = sys.argv[1]
CW, CH, FEET = 256, 224, 186
BASE = "assets/characters/assassin/"

def load(name, lo=198):
    a = np.array(Image.open(os.path.join(SRC, name)).convert("RGBA"))
    if a[0, 0, 3] > 0:  # nền caro bị dính vào ảnh
        c = a[..., :3].astype(int)
        v = c.max(2)
        neutral = (c.min(2) >= lo) & (v - c.min(2) <= 9)
        lab, n = ndimage.label(neutral)
        size = np.bincount(lab.ravel())
        std = ndimage.standard_deviation(v, lab, np.arange(n + 1))
        kill = (size > 80) & (std > 4)           # lỗ kín còn hoa văn caro
        kill[np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])] = True
        kill[0] = False
        a[kill[lab], 3] = 0
    lab, _ = ndimage.label(a[..., 3] > 20)
    size = np.bincount(lab.ravel()); keep = size > 40; keep[0] = False
    a[~keep[lab], 3] = 0
    return a

def resize(im, s):
    size = (max(1, round(im.width * s)), max(1, round(im.height * s)))
    return im.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")

def strip(name, cuts, anchors, ground, s, lo=198):
    a = load(name, lo)
    col = (a[..., 3] > 20).sum(0)
    xs = [0] + [c - 20 + int(np.argmin(col[c - 20:c + 21])) for c in cuts] + [a.shape[1]]
    cells = []
    for i in range(4):
        part = Image.fromarray(a[:, xs[i]:xs[i + 1]])
        b = part.getbbox()
        im = resize(part.crop(b), s)
        x = CW // 2 + round((xs[i] + b[0] - anchors[i]) * s)
        y = FEET + round((b[1] - ground) * s)
        if x < 0 or y < 0 or x + im.width > CW or y + im.height > CH:
            print("CẮT MÉP", name, i, x, y, im.size)
        cell = Image.new("RGBA", (CW, CH)); cell.paste(im, (x, y)); cells.append(cell)
    return cells

s_ = strip("1000058937.png", (395, 830, 1362), (200, 600, 1090, 1580), 670, .27, 135)
e = strip("1000058936.png", (395, 848, 1362), (200, 590, 1030, 1560), 670, .27)
n = strip("1000058938.png", (385, 855, 1370), (215, 600, 1060, 1575), 665, .27)
w = strip("1000058939.png", (345, 848, 1325), (185, 650, 1135, 1575), 675, .262)
rows = [e, e, s_, w, w, [ImageOps.mirror(c) for c in n], n, n]  # e se s sw w nw n ne
sheet = Image.new("RGBA", (CW * 4, CH * 8))
for r, cells in enumerate(rows):
    for f, c in enumerate(cells):
        sheet.paste(c, (f * CW, r * CH))
sheet.save(BASE + "sheets/attack.png")

v = Image.fromarray(load("1000058941.png"))
boxes = {"slash": (10, 140, 495, 405), "crescent": (508, 20, 1065, 405), "cross": (1085, 20, 1645, 428),
         "ring": (1608, 40, 2095, 418), "star": (5, 425, 160, 695), "swirl": (808, 462, 1205, 678),
         "thin_ring": (1425, 455, 1790, 695), "cloud": (1793, 460, 2100, 685)}
for name, box in boxes.items():
    im = v.crop(box); im = im.crop(im.getbbox())
    resize(im, min(1.0, 320 / max(im.size))).save(BASE + "vfx/%s.png" % name)
area = v.crop((320, 480, 800, 670))
lab, _ = ndimage.label(np.array(area)[..., 3] > 20)
objs = sorted(ndimage.find_objects(lab), key=lambda o: -(o[0].stop - o[0].start) * (o[1].stop - o[1].start))[:6]
for i, o in enumerate(objs):
    area.crop((o[1].start, o[0].start, o[1].stop, o[0].stop)).save(BASE + "vfx/shard_%d.png" % i)
