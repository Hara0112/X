#!/usr/bin/env python3
"""Tách 4 icon skill của Kaelen (trái -> phải = skill_1..4) từ ảnh nền đen.
Chạy từ gốc dự án: python3 tools/make_archer_skill_icons.py <ảnh_gốc>"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

a = np.array(Image.open(sys.argv[1]).convert("RGB"))
v = a.max(axis=2).astype(float)
lab, _ = ndimage.label(v > 28)
size = np.bincount(lab.ravel()); keep = size > 150; keep[0] = False
solid = ndimage.binary_fill_holes(ndimage.binary_closing(keep[lab], iterations=3))
alpha = np.clip(ndimage.gaussian_filter(solid.astype(float), 0.8), 0, 1) * 255
rgba = Image.fromarray(np.dstack([a, alpha.astype(np.uint8)]))
cuts = [0, 455, 885, 1335, a.shape[1]]
for i in range(4):
    im = rgba.crop((cuts[i], 0, cuts[i + 1], a.shape[0]))
    im = im.crop(im.getchannel("A").point(lambda p: 255 if p > 16 else 0).getbbox())
    side = max(im.size)
    sq = Image.new("RGBA", (side, side))
    sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    sq.convert("RGBa").resize((256, 256), Image.LANCZOS).convert("RGBA").save(
        "assets/characters/archer/skills/skill_%d.png" % (i + 1))
