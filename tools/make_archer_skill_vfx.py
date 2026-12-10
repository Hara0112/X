#!/usr/bin/env python3
"""Tách VFX skill của Kaelen (lưới 4x4, nền đen) thành các ảnh riêng trong assets/characters/archer/vfx/.
Alpha lấy theo độ sáng (hợp với cộng sáng). Chạy từ gốc dự án: python3 tools/make_archer_skill_vfx.py <ảnh_gốc>"""
import sys
import numpy as np
from PIL import Image

src = np.array(Image.open(sys.argv[1]).convert("RGB")).astype(float)
v = src.max(axis=2)
alpha = np.clip((v - 12) / 70.0, 0, 1)
rgba = Image.fromarray(np.dstack([src, alpha * 255]).astype(np.uint8))
ys, xs = [0, 258, 512, 770, 1024], [0, 384, 768, 1152, 1536]
# (hàng, cột) -> tên
NAMES = {(0, 0): "star_lock_0", (0, 1): "star_lock_1", (0, 2): "star_bullet", (0, 3): "star_impact",
         (1, 0): "pierce_0", (1, 1): "pierce_1", (1, 2): "pierce_2", (1, 3): "pierce_3",
         (2, 0): "dash_0", (2, 1): "dash_1", (2, 2): "dash_2",
         (2, 3): "nova_0", (3, 0): "nova_1", (3, 1): "nova_2", (3, 2): "nova_3", (3, 3): "nova_4"}
for (r, c), name in NAMES.items():
    im = rgba.crop((xs[c], ys[r], xs[c + 1], ys[r + 1]))
    b = im.getchannel("A").point(lambda p: 255 if p > 25 else 0).getbbox()
    im.crop(b).save("assets/characters/archer/vfx/%s.png" % name)
    print(name, im.crop(b).size)
