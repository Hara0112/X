#!/usr/bin/env python3
"""Dựng run.png cho Luneth (4 khung x 8 hướng, ô 192px) từ 4 dải ảnh chạy.
Chạy từ gốc dự án: python3 tools/make_assassin_run.py <thư_mục_ảnh_gốc>"""
import sys, os
import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage, signal

SRC = sys.argv[1]
CELL, FEET = 192, 170
OUT = "assets/characters/assassin/sheets/run.png"

def cutout(name):
    a = np.array(Image.open(os.path.join(SRC, name)).convert("RGBA"))
    if a[0, 0, 3] > 0:  # nền đen
        # ngưỡng chặt để không ăn vào trang phục đen
        v = a[..., :3].max(axis=2)
        lab, n = ndimage.label(v <= 5)
        size = np.bincount(lab.ravel())
        mean = ndimage.mean(v, lab, np.arange(n + 1))
        kill = (size > 150) & (mean < 2.0)
        kill[np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])] = True
        kill[0] = False
        a[kill[lab], 3] = 0
        # vá vết rỗ trên trang phục đen (khe nhỏ), giữ lại các lỗ lớn giữa lọn tóc
        fg = a[..., 3] > 0
        solid = ndimage.binary_fill_holes(ndimage.binary_closing(fg, iterations=3))
        lab, _ = ndimage.label(solid & ~fg)
        small = np.bincount(lab.ravel()) < 400; small[0] = False
        a[small[lab], 3] = 255
    lab, _ = ndimage.label(a[..., 3] > 20)
    size = np.bincount(lab.ravel()); keep = size > 200; keep[0] = False
    a[~keep[lab], 3] = 0
    return a

def split(a):
    col = (a[..., 3] > 20).sum(0)
    w = len(col); cuts = [0]
    for k in (1, 2, 3):
        lo, hi = int(w * (k / 4 - .06)), int(w * (k / 4 + .06))
        cuts.append(lo + int(np.argmin(col[lo:hi])))
    cuts.append(w)
    return [a[:, cuts[i]:cuts[i + 1]] for i in range(4)]

def strip(name, height):
    """height = chiều cao (px trong ô) của cả dải, một tỉ lệ chung cho 4 khung."""
    parts = split(cutout(name))
    boxes = [Image.fromarray(p).getbbox() for p in parts]
    top, bottom = min(b[1] for b in boxes), max(b[3] for b in boxes)
    s = height / (bottom - top)
    imgs, oy = [], []
    for p, b in zip(parts, boxes):
        im = Image.fromarray(p).crop(b)
        size = (round(im.width * s), round(im.height * s))
        imgs.append(im.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA"))
        oy.append(FEET - round((bottom - b[1]) * s))   # giữ độ nhún gốc
    # căn ngang theo đầu (nửa trên) để nhân vật không giật qua lại
    def head(i):
        c = np.zeros((CELL, 3 * CELL))
        al = np.array(imgs[i])[..., 3] / 255.0
        c[oy[i]:oy[i] + al.shape[0], CELL:CELL + al.shape[1]] = al
        return c[:oy[0] + int(height * .5)]
    ref = head(0)
    off = [0]
    for i in range(1, 4):
        m = head(i)
        corr = signal.fftconvolve(ref, m[::-1, ::-1], mode="full")
        row = corr[m.shape[0] - 1]
        off.append(int(np.argmax(row)) - (m.shape[1] - 1))
    left = min(off); right = max(o + im.width for o, im in zip(off, imgs))
    shift = round((CELL - (right - left)) / 2) - left
    assert right - left <= CELL, (name, right - left)
    cells = []
    for im, o, y in zip(imgs, off, oy):
        c = Image.new("RGBA", (CELL, CELL)); c.paste(im, (o + shift, y)); cells.append(c)
    return cells

e = strip("1000057150.png", 136)
back = strip("1000057151.png", 136)     # sau, hơi chéo phải
front = strip("1000057152.png", 141)    # trước, hơi chéo phải
w = strip("1000057153.png", 129)
mir = lambda cs: [ImageOps.mirror(c) for c in cs]
rows = [e, front, front, mir(front), w, mir(back), back, back]  # e se s sw w nw n ne

sheet = Image.new("RGBA", (CELL * 4, CELL * 8))
for r, cells in enumerate(rows):
    for f, c in enumerate(cells):
        sheet.paste(c, (f * CELL, r * CELL))
sheet.save(OUT)
