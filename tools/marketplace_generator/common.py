import random, zlib, math
from PIL import Image, ImageDraw
import numpy as np

def H(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

def ramp(base, n=5):
    r, g, b = base[:3]
    out = []
    for i in range(n):
        t = (i - (n - 1) / 2) / ((n - 1) / 2)
        if t < 0:
            f = 1 + 0.40 * t
            c = (r * f * 0.97, g * f * 0.99, b * f * 1.05 + 9 * (-t))
        else:
            k = 0.30 * t
            c = (r + (255 - r) * k + 9 * t, g + (240 - g) * k + 5 * t, b + (200 - b) * k)
        out.append(tuple(max(0, min(255, int(v))) for v in c) + (255,))
    return out

R = {
    'stone': ramp((170, 158, 136)), 'sand': ramp((198, 172, 130)), 'warm': ramp((184, 150, 112)),
    'wood': ramp((144, 96, 58)), 'dwood': ramp((98, 64, 42)), 'plaster': ramp((228, 210, 178)),
    'roof_red': ramp((172, 80, 58)), 'roof_green': ramp((72, 120, 98)), 'roof_slate': ramp((94, 102, 118)),
    'roof_brown': ramp((128, 86, 62)), 'grass': ramp((90, 136, 68)), 'water': ramp((74, 150, 172)),
    'red': ramp((168, 54, 58)), 'green': ramp((54, 126, 98)), 'cream': ramp((230, 216, 186)),
    'blue': ramp((62, 98, 152)), 'gold': ramp((202, 166, 86)), 'iron': ramp((92, 98, 110)),
    'cyan': ramp((98, 224, 228)), 'violet': ramp((144, 108, 202)), 'leaf': ramp((72, 126, 62)),
    'dirt': ramp((134, 102, 72)), 'orange': ramp((226, 132, 52)), 'pink': ramp((226, 140, 160)),
    'yellow': ramp((232, 204, 90)), 'plat': ramp((120, 112, 112)), 'skin': ramp((222, 176, 140)), 'white': ramp((238, 238, 228)),
}

def rng_for(name):
    return random.Random(zlib.crc32(name.encode()))

def blit(dst, src, x, y):
    x = int(x); y = int(y)
    sx0 = max(0, -x); sy0 = max(0, -y)
    sx1 = min(src.width, dst.width - x); sy1 = min(src.height, dst.height - y)
    if sx1 <= sx0 or sy1 <= sy0:
        return
    dst.alpha_composite(src.crop((sx0, sy0, sx1, sy1)), (x + sx0, y + sy0))

class Cv:
    def __init__(s, w, h):
        s.w = w; s.h = h
        s.im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        s.d = ImageDraw.Draw(s.im)
    def px(s, x, y, c):
        x = int(x); y = int(y)
        if 0 <= x < s.w and 0 <= y < s.h:
            s.im.putpixel((x, y), c)
    def pxw(s, x, y, c):
        s.im.putpixel((int(x) % s.w, int(y) % s.h), c)
    def get(s, x, y):
        return s.im.getpixel((int(x), int(y)))
    def rect(s, x, y, w, h, c):
        if w > 0 and h > 0:
            s.d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)
    def ell(s, x, y, w, h, c):
        if w > 0 and h > 0:
            s.d.ellipse([x, y, x + w - 1, y + h - 1], fill=c)
    def line(s, x0, y0, x1, y1, c):
        s.d.line([x0, y0, x1, y1], fill=c)
    def poly(s, pts, c):
        s.d.polygon(pts, fill=c)
    def hl(s, x, y, w, c):
        s.rect(x, y, w, 1, c)
    def vl(s, x, y, h, c):
        s.rect(x, y, 1, h, c)
    def blit(s, img, x, y):
        blit(s.im, img.im if isinstance(img, Cv) else img, x, y)

def outline(im, strength=0.40, top_light=True):
    w, h = im.size
    src = im.load()
    out = im.copy()
    o = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((0, 1), (1, 0), (-1, 0), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 200:
                        c = src[nx, ny]
                        f = strength
                        o[x, y] = (int(c[0] * f), int(c[1] * f), int(c[2] * f * 1.05), 255)
                        break
    return out

def bbox_crop(im, pad=0):
    b = im.getbbox()
    if not b:
        return im
    return im.crop((max(0, b[0] - pad), max(0, b[1] - pad), min(im.width, b[2] + pad), min(im.height, b[3] + pad)))

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0

def dither_alpha(field, peak, levels=4):
    """field in 0..1 (float array). returns uint8 alpha with ordered dithering (pixel-art gradient)."""
    h, w = field.shape
    bt = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    q = np.floor(field * levels + bt - 0.0)
    q = np.clip(q, 0, levels)
    return (q / levels * peak).astype(np.uint8)

def radial_glow(w, h, cx, cy, r, color, peak, levels=4, power=1.6):
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
    f = np.clip(1 - d, 0, 1) ** power
    a = dither_alpha(f, peak, levels)
    arr = np.zeros((h, w, 4), np.uint8)
    arr[..., 0] = color[0]; arr[..., 1] = color[1]; arr[..., 2] = color[2]; arr[..., 3] = a
    return Image.fromarray(arr, 'RGBA')

# ---- tiny 3x5 pixel font -------------------------------------------------
_F = {
'A':'010101111101101','B':'110101110101110','C':'011100100100011','D':'110101101101110','E':'111100110100111',
'F':'111100110100100','G':'011100101101011','H':'101101111101101','I':'111010010010111','J':'001001001101010',
'K':'101101110101101','L':'100100100100111','M':'101111111101101','N':'110101101101101','O':'010101101101010',
'P':'110101110100100','Q':'010101101111011','R':'110101110101101','S':'011100010001110','T':'111010010010010',
'U':'101101101101111','V':'101101101101010','W':'101101111111101','X':'101101010101101','Y':'101101010010010',
'Z':'111001010100111',' ':'000000000000000','&':'010101010101011'}

def text(cv, x, y, s, color, spacing=1):
    for ch in s.upper():
        g = _F.get(ch, _F[' '])
        for i, b in enumerate(g):
            if b == '1':
                cv.px(x + i % 3, y + i // 3, color)
        x += 3 + spacing
    return x

def text_width(s, spacing=1):
    return len(s) * (3 + spacing) - spacing

# ---- 12x12 sign icons -----------------------------------------------------
ICONS = {
'sword': ["...........x","..........xx",".........xx.","........xx..",".......xx...","x.....xx....",".x...xx.....","..x.xx......","...xx.......","..xxx.......",".xx.x.......","xx..........",],
'shield': ["..xxxxxxxx..",".xxxxxxxxxx.",".xx..xx..xx.",".xx..xx..xx.",".xxxxxxxxxx.",".xxxxxxxxxx.",".xx..xx..xx.",".xxx.xx.xxx.","..xxxxxxxx..","...xxxxxx...","....xxxx....",".....xx....."],
'potion': ["....xxxx....",".....xx.....",".....xx.....","....xxxx....","...xxxxxx...","..xxxxxxxx..","..xxxxxxxx..","..xxxxxxxx..","..xxxxxxxx..","...xxxxxx...","....xxxx....","............"],
'anvil': ["............","xxxxxxxxxxx.","xxxxxxxxxxxx",".xxxxxxxxx..","...xxxxxx...","....xxxx....","....xxxx....","....xxxx....","...xxxxxx...","..xxxxxxxx..","..xxxxxxxx..","............"],
'coin': ["....xxxx....","..xxxxxxxx..",".xxx.xx.xxx.",".xx..xx..xx.","xxx.xxxx.xxx","xxx..xx..xxx","xxx..xx..xxx","xxx.xxxx.xxx",".xx..xx..xx.",".xxx.xx.xxx.","..xxxxxxxx..","....xxxx...."],
'key': ["..xxxx......",".xxxxxx.....",".xx..xx.....",".xx..xx.....",".xxxxxx.....","..xxxx......","...xx.......","...xx.......","...xxxx.....","...xx.......","...xxx......","...xx......."],
'gem': ["............","...xxxxxx...","..xxxxxxxx..",".xxxxxxxxxx.","xxxxxxxxxxxx",".xxxxxxxxxx.","..xxxxxxxx..","...xxxxxx...","....xxxx....",".....xx.....","............","............"],
'scroll': [".xxxxxxxxxx.","xxxxxxxxxxxx",".xxxxxxxxxx.",".x........x.",".x.xxxxxx.x.",".x........x.",".x.xxxxxx.x.",".x........x.",".x.xxxx...x.",".x........x.","xxxxxxxxxxxx",".xxxxxxxxxx."],
'hammer': ["..xxxxxxxx..","..xxxxxxxx..","..xxxxxxxx..","..xxxxxxxx..","....xxxx....","....xxxx....","....xxxx....","....xxxx....","....xxxx....","....xxxx....","....xxxx....","....xxxx...."],
'gavel': ["..xxxxx.....","..xxxxxx....","..xxxxxxx...","...xxxxxxx..","....xxxxxxx.",".....xxxxxx.","....xx.xxx..","...xx.......","..xx........",".xx.........","xxx.........","xx.........."],
'bread': ["............","...xxxxxx...","..xxxxxxxx..",".xxxx.xxxxx.","xxxxxxxxxxxx","xxx.xxxx.xxx","xxxxxxxxxxxx",".xxxxxxxxxx.","..xxxxxxxx..","............","............","............"],
'apple': ["......x.....",".....xx.....","..xx.xx.xx..",".xxxxxxxxxx.","xxxxxxxxxxxx","xxxxxxxxxxxx","xxxxxxxxxxxx","xxxxxxxxxxxx",".xxxxxxxxxx.","..xxxxxxxx..","...xx..xx...","............"],
'leaf': ["..........xx","........xxxx","......xxxxx.","....xxxxxx..","...xxxxxxx..","..xxxxxxx...","..xxxxxx....",".xxxxx......","xxxx........","xx..........","x...........","............"],
'ore': ["............","....xxx.....","...xxxxx....","..xxxxxxx...",".xxxxxxxxx..",".xxxxxxxxxx.","xxxxxxxxxxxx","xxxxxxxxxxxx",".xxxxxxxxxx.","............","............","............"],
}

def icon(cv, name, x, y, color, shade=None):
    rows = ICONS[name]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == 'x':
                cv.px(x + i, y + j, color)
    if shade:
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch == 'x' and (j + 1 >= 12 or rows[j + 1][i] != 'x'):
                    cv.px(x + i, y + j, shade)

# ---- texture helpers ------------------------------------------------------
def stone_blocks(cv, x, y, w, h, rmp, rng, bw=(9, 14), bh=7):
    ry = y; row = 0
    while ry < y + h:
        hh = min(bh, y + h - ry)
        rx = x - (rng.randint(2, 7) if row % 2 else 0)
        while rx < x + w:
            ww = rng.randint(*bw)
            x0 = max(rx, x); x1 = min(rx + ww, x + w)
            if x1 > x0:
                base = rng.choice([rmp[2], rmp[2], rmp[2], rmp[1], rmp[3]])
                cv.rect(x0, ry, x1 - x0, hh, base)
                cv.hl(x0, ry, x1 - x0, rmp[3] if base != rmp[3] else rmp[4])
                cv.vl(x0, ry, hh, rmp[3] if base != rmp[3] else rmp[4])
                cv.hl(x0, ry + hh - 1, x1 - x0, rmp[0])
                cv.vl(x1 - 1, ry, hh, rmp[1])
                for _ in range(rng.randint(0, 2)):
                    cv.px(rng.randint(x0 + 1, max(x0 + 1, x1 - 2)), rng.randint(ry + 1, max(ry + 1, ry + hh - 2)), rng.choice([rmp[1], rmp[3]]))
            rx += ww
        ry += hh; row += 1

def planks(cv, x, y, w, h, rmp, rng, vertical=False, pw=5):
    if vertical:
        px_ = x
        while px_ < x + w:
            ww = min(pw, x + w - px_)
            base = rng.choice([rmp[2], rmp[2], rmp[1], rmp[3]])
            cv.rect(px_, y, ww, h, base)
            cv.vl(px_, y, h, rmp[3] if base != rmp[3] else rmp[4])
            cv.vl(px_ + ww - 1, y, h, rmp[0])
            for _ in range(max(1, h // 14)):
                gy = rng.randint(y, y + h - 3)
                cv.vl(px_ + rng.randint(1, max(1, ww - 2)), gy, rng.randint(2, 4), rmp[1])
            px_ += ww
    else:
        py = y
        while py < y + h:
            hh = min(pw, y + h - py)
            base = rng.choice([rmp[2], rmp[2], rmp[1], rmp[3]])
            cv.rect(x, py, w, hh, base)
            cv.hl(x, py, w, rmp[3] if base != rmp[3] else rmp[4])
            cv.hl(x, py + hh - 1, w, rmp[0])
            for _ in range(max(1, w // 14)):
                gx = rng.randint(x, x + w - 3)
                cv.hl(gx, py + rng.randint(1, max(1, hh - 2)), rng.randint(2, 4), rmp[1])
            # plank joints
            if rng.random() < 0.5:
                cv.vl(x + rng.randint(4, max(5, w - 4)), py, hh, rmp[0])
            py += hh

def shingles(cv, x, y, w, h, rmp, rng, tw=7, th=5, lit=0):
    ry = y; row = 0
    while ry < y + h:
        hh = min(th, y + h - ry)
        rx = x - (row % 2) * (tw // 2)
        while rx < x + w:
            x0 = max(rx, x); x1 = min(rx + tw, x + w)
            if x1 > x0:
                i = rng.choice([2, 2, 1, 3]) + lit
                i = max(0, min(4, i))
                base = rmp[i]
                cv.rect(x0, ry, x1 - x0, hh, base)
                cv.hl(x0, ry, x1 - x0, rmp[min(4, i + 1)])
                cv.hl(x0, ry + hh - 1, x1 - x0, rmp[max(0, i - 2)])
                cv.vl(x1 - 1, ry, hh, rmp[max(0, i - 1)])
            rx += tw
        ry += hh; row += 1

def box3d(cv, x, y, w, ht, hf, top, front, rng=None, planks_front=True):
    """top face ht tall, front face hf tall."""
    cv.rect(x, y, w, ht, top[2])
    cv.hl(x, y, w, top[4]); cv.vl(x, y, ht, top[3]); cv.vl(x + w - 1, y, ht, top[1]); cv.hl(x, y + ht - 1, w, top[1])
    cv.rect(x, y + ht, w, hf, front[2])
    cv.hl(x, y + ht, w, front[3]); cv.vl(x, y + ht, hf, front[3]); cv.vl(x + w - 1, y + ht, hf, front[0]); cv.hl(x, y + ht + hf - 1, w, front[0])

def finish(cv, strength=0.40):
    return outline(cv.im, strength)
