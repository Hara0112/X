#!/usr/bin/env python3
"""Tạo ảnh stand-in (hình tĩnh tạm) từ art gốc, rõ nét hơn lần trước:
cắt khung -> làm sạch alpha (bỏ vệt dither) -> thu nhỏ BOX -> giảm bảng màu -> viền tối 1px.
Chạy: python3 tools/make_stand_ins.py [chiều_cao_px=80]   (mặc định 80)"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
H = int(sys.argv[1]) if len(sys.argv) > 1 else 80
COLORS = 40
OUTLINE = (22, 14, 34, 255)


def process(src_path, height=H, colors=COLORS):
    im = Image.open(src_path).convert("RGBA")
    a = np.array(im)[:, :, 3]
    # 1) mặt nạ sạch: ngưỡng alpha + lọc median để bỏ chấm lẻ/vệt dither ở rìa
    mask = Image.fromarray(np.where(a >= 128, 255, 0).astype(np.uint8)).filter(ImageFilter.MedianFilter(5))
    ys, xs = np.where(np.array(mask) > 0)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    im, mask = im.crop(box), mask.crop(box)
    w = max(1, round(im.width * height / im.height))
    # 2) thu nhỏ: màu theo BOX (trung bình diện tích), mặt nạ theo BOX rồi ngưỡng
    rgb = im.convert("RGB").resize((w, height), Image.BOX)
    m = np.array(mask.resize((w, height), Image.BOX)) >= 128
    # 3) giảm bảng màu (không dither) để các mảng màu rõ ràng như pixel-art
    q = rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = np.zeros((height, w, 4), np.uint8)
    out[:, :, :3] = np.array(q)
    out[:, :, 3] = np.where(m, 255, 0)
    # 4) viền tối 1px quanh hình bóng
    pad = np.pad(m, 1)
    dil = np.zeros_like(pad)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dx == 0 and dy == 0:
                continue
            dil |= np.roll(np.roll(pad, dy, 0), dx, 1)
    ring = dil & ~pad
    big = np.zeros((height + 2, w + 2, 4), np.uint8)
    big[1:-1, 1:-1] = out
    big[ring] = OUTLINE
    return Image.fromarray(big)


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "assets/characters/stand_in"), exist_ok=True)
    for name in ("assassin", "mage", "archer"):
        res = process(os.path.join(ROOT, f"assets/characters/{name}.png"))
        res.save(os.path.join(ROOT, f"assets/characters/stand_in/{name}_standin.png"))
        print(name, res.size)
