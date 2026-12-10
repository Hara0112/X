import os, math
import numpy as np
from PIL import Image, ImageDraw
from common import *

OUT = '/home/claude/astral_legends/luneth/ui/textures'
os.makedirs(OUT, exist_ok=True)

EM = ramp((52, 168, 130)); CY = R['cyan']; SIL = ramp((196, 206, 208)); DT = ramp((34, 74, 76)); GOLD = R['gold']; VI = R['violet']

def disc(size, ring_w, ring, inner, pressed=False, ticks=0, glow=None):
    s = size; c = (s - 1) / 2.0
    arr = np.zeros((s, s, 4), np.uint8)
    for y in range(s):
        for x in range(s):
            dx, dy = x - c, y - c
            d = math.hypot(dx, dy); r = s / 2.0
            if d > r - 0.2: continue
            lit = (dx + dy) / (2 * r)   # -1 top-left .. +1 bottom-right
            if d > r - 1.6:
                col = (22, 26, 30, 255)
            elif d > r - 1.6 - ring_w:
                i = 3 if lit < -0.35 else (2 if lit < 0.35 else 1)
                if d > r - 3.0: i = min(4, i + 1) if lit < 0 else max(0, i - 1)
                col = ring[i]
            elif d > r - 2.6 - ring_w:
                col = (18, 40, 42, 255)
            else:
                t = d / (r - 3 - ring_w)
                band = 0 if t > 0.78 else (1 if t > 0.45 else 2)
                if pressed: band = min(3, band + 1)
                col = inner[band]
            arr[y, x] = col
    im = Image.fromarray(arr, 'RGBA')
    if ticks:
        d_ = ImageDraw.Draw(im)
        for k in range(ticks):
            a = k / ticks * 2 * math.pi
            x0, y0 = c + math.cos(a) * (s / 2 - 5), c + math.sin(a) * (s / 2 - 5)
            d_.point((int(x0), int(y0)), fill=ring[4])
    return im

def shade_mask(mask, ramp_):
    w, h = mask.size; m = mask.load(); out = Image.new('RGBA', (w, h), (0, 0, 0, 0)); o = out.load()
    for y in range(h):
        for x in range(w):
            if m[x, y] > 100:
                up = m[x, y - 1] > 100 if y > 0 else False; lf = m[x - 1, y] > 100 if x > 0 else False
                dn = m[x, y + 1] > 100 if y < h - 1 else False; rt = m[x + 1, y] > 100 if x < w - 1 else False
                col = ramp_[2]
                if not up or not lf: col = ramp_[4]
                if not dn or not rt: col = ramp_[1] if (up and lf) else ramp_[3]
                if not dn and not rt: col = ramp_[0]
                o[x, y] = col
    return out

def icon_mask(kind):
    m = Image.new('L', (16, 16), 0); d = ImageDraw.Draw(m); F = 255
    if kind == 'attack':
        d.line([(1, 14), (13, 2)], F, 2); d.line([(14, 14), (2, 2)], F, 2)
        d.line([(3, 8), (7, 12)], F, 2); d.line([(12, 8), (8, 12)], F, 2); d.point([(14, 1), (1, 1)], F)
    elif kind == 'dash':
        for k in range(3): d.line([(2 + 4 * k, 3), (6 + 4 * k, 8), (2 + 4 * k, 13)], F, 2)
    elif kind == 'gale_rend':
        d.arc([1, 1, 15, 15], 30, 330, F, 2); d.arc([4, 4, 12, 12], 170, 400 % 360 + 0, F, 2); d.line([(8, 8), (14, 8)], F, 2); d.point([(14, 4), (13, 3)], F)
    elif kind == 'tempest_waltz':
        d.arc([2, 2, 14, 14], 50, 330, F, 2); d.polygon([(14, 2), (15, 9), (9, 6)], F); d.arc([5, 5, 11, 11], 200, 520 % 360 + 20, F, 1); d.point([(8, 8)], F)
    elif kind == 'astral_mirage':
        d.polygon([(8, 0), (14, 8), (8, 15), (2, 8)], F); d.polygon([(8, 4), (11, 8), (8, 12), (5, 8)], 0); d.point([(0, 8), (15, 8), (8, 0)], F); d.line([(0, 8), (2, 8)], F)
    elif kind == 'celestial_requiem':
        d.polygon([(8, 0), (10, 6), (15, 8), (10, 10), (8, 15), (6, 10), (1, 8), (6, 6)], F); d.line([(2, 2), (13, 13)], F, 1); d.line([(13, 2), (2, 13)], F, 1)
    elif kind == 'wind_dance':
        d.polygon([(8, 0), (10, 5), (15, 4), (11, 8), (15, 12), (10, 11), (8, 15), (6, 11), (1, 12), (5, 8), (1, 4), (6, 5)], F)
        d.ellipse([6, 6, 9, 9], 0)
    elif kind == 'gear':
        d.ellipse([3, 3, 12, 12], F); d.ellipse([6, 6, 9, 9], 0)
        for a in range(0, 360, 45): d.point([(int(7.5 + math.cos(math.radians(a)) * 7), int(7.5 + math.sin(math.radians(a)) * 7))], F)
        for a in range(0, 360, 90): d.rectangle([int(7.5 + math.cos(math.radians(a)) * 6) - 1, int(7.5 + math.sin(math.radians(a)) * 6) - 1, int(7.5 + math.cos(math.radians(a)) * 6) + 1, int(7.5 + math.sin(math.radians(a)) * 6) + 1], F)
    return m

def bar_frame(w, h, cap=CY):
    cv = Cv(w, h)
    cv.rect(0, 0, w, h, (20, 26, 30, 255)); cv.rect(1, 1, w - 2, h - 2, SIL[2]); cv.hl(1, 1, w - 2, SIL[4]); cv.vl(1, 1, h - 2, SIL[3]); cv.hl(1, h - 2, w - 2, SIL[0]); cv.vl(w - 2, 1, h - 2, SIL[1])
    cv.rect(3, 3, w - 6, h - 6, (14, 28, 30, 255)); cv.hl(3, 3, w - 6, (8, 16, 18, 255))
    for x0 in (0, w - 5): cv.rect(x0, 0, 5, h, GOLD[2]); cv.hl(x0, 0, 5, GOLD[4]); cv.hl(x0, h - 1, 5, GOLD[0]); cv.px(x0 + 2, h // 2, cap[4])
    return cv.im

def bar_fill(w, h, rmp):
    cv = Cv(w, h)
    for y in range(h):
        t = y / max(1, h - 1); i = 4 if y == 0 else (3 if t < 0.4 else (2 if t < 0.75 else 1))
        cv.hl(0, y, w, rmp[i])
    for x in range(3, w, 8): cv.px(x, 1, rmp[4]); cv.px(x + 1, 1, rmp[4])
    return cv.im

def gem(w, h, rmp, empty=False):
    cv = Cv(w, h); cx = w // 2
    pts = [(cx, 0), (w - 1, h // 3), (cx, h - 1), (0, h // 3)]
    if empty:
        cv.poly(pts, (20, 34, 38, 255)); cv.poly([(cx, 2), (w - 3, h // 3), (cx, h - 3), (2, h // 3)], (10, 20, 22, 255))
        cv.line(0, h // 3, cx, 0, (74, 98, 102, 255)); cv.line(cx, 0, w - 1, h // 3, (60, 80, 84, 255)); return finish(cv, 0.5)
    cv.poly(pts, rmp[2]); cv.poly([(cx, 0), (0, h // 3), (cx, h - 1)], rmp[3]); cv.poly([(cx, 0), (w - 1, h // 3), (cx, h - 1)], rmp[1])
    cv.px(cx - 2, h // 3 - 1, rmp[4]); cv.px(cx - 1, h // 3 - 2, rmp[4]); cv.line(0, h // 3, w - 1, h // 3, rmp[4]) if False else None
    return finish(cv, 0.4)

def text_png(name, s, scale, color, shadow=(8, 20, 24, 255), pad=1):
    w = text_width(s); cv = Cv(w + 2, 7)
    text(cv, 1, 2, s, shadow); text(cv, 0, 1, s, color)
    cv.im = cv.im.crop((0, 0, w + 1, 7)); im = cv.im.resize(((w + 1) * scale, 7 * scale), Image.NEAREST); im.save(f'{OUT}/{name}.png'); return im

DIG = {'0': '111101101101111', '1': '010110010010111', '2': '111001111100111', '3': '111001111001111', '4': '101101111001001', '5': '111100111001111',
       '6': '111100111101111', '7': '111001010100100', '8': '111101111101111', '9': '111101111001111', 'x': '000101010101000', '.': '000000000000010', 's': '011100010001110'}
def digits():
    keys = '0123456789x.s'; im = Image.new('RGBA', (len(keys) * 4, 5), (0, 0, 0, 0)); p = im.load()
    for i, k in enumerate(keys):
        for j, b in enumerate(DIG[k]):
            if b == '1': p[i * 4 + j % 3, j // 3] = (255, 255, 255, 255)
    im.save(f'{OUT}/digits.png')

def main():
    digits()
    # buttons
    inner_n = [(10, 24, 26, 255), (18, 44, 46, 255), (28, 70, 70, 255), (46, 104, 98, 255)]
    inner_p = [(18, 44, 46, 255), (30, 78, 74, 255), (52, 128, 112, 255), (110, 210, 176, 255)]
    for nm, s, rw in (('big', 64, 4), ('small', 46, 3)):
        disc(s, rw, SIL, inner_n).save(f'{OUT}/btn_{nm}.png'); disc(s, rw, SIL, inner_p, True).save(f'{OUT}/btn_{nm}_pressed.png')
    disc(46, 3, GOLD, inner_n).save(f'{OUT}/btn_wind_dance.png'); disc(46, 3, GOLD, inner_p, True).save(f'{OUT}/btn_wind_dance_pressed.png')
    # joystick
    jb = disc(96, 3, ramp((120, 140, 140)), [(10, 20, 22, 255), (14, 30, 32, 255), (18, 40, 42, 255), (24, 56, 56, 255)], ticks=24); jb.save(f'{OUT}/joy_base.png')
    knob = disc(38, 4, SIL, [(34, 92, 82, 255), (52, 138, 116, 255), (88, 196, 162, 255), (150, 236, 206, 255)]); knob.save(f'{OUT}/joy_knob.png')
    # icons
    pal = {'attack': ramp((232, 240, 242)), 'dash': CY, 'gale_rend': ramp((130, 240, 196)), 'tempest_waltz': ramp((130, 240, 196)), 'astral_mirage': CY, 'celestial_requiem': ramp((236, 244, 246)), 'wind_dance': GOLD, 'gear': SIL}
    for k, r_ in pal.items(): shade_mask(icon_mask(k), r_).save(f'{OUT}/icon_{k}.png')
    # bars
    bar_frame(132, 16).save(f'{OUT}/hp_frame.png'); bar_fill(122, 8, ramp((60, 190, 120))).save(f'{OUT}/hp_fill.png'); bar_fill(122, 8, ramp((200, 70, 70))).save(f'{OUT}/hp_fill_low.png')
    bar_frame(148, 14, CY).save(f'{OUT}/flow_frame.png'); bar_fill(138, 6, ramp((70, 200, 210))).save(f'{OUT}/flow_fill.png'); bar_fill(138, 6, ramp((140, 255, 230))).save(f'{OUT}/flow_fill_wd.png')
    gem(14, 17, CY).save(f'{OUT}/mark_gem_full.png'); gem(14, 17, CY, True).save(f'{OUT}/mark_gem_empty.png'); gem(10, 12, CY).save(f'{OUT}/mark_gem_world.png')
    # text labels
    for nm, s, sc, col in (('lbl_combo', 'COMBO', 2, GOLD[4]), ('lbl_wind_dance', 'WIND DANCE', 2, CY[4]), ('lbl_flow', 'FLOW', 1, SIL[4]), ('lbl_hp', 'HP', 1, SIL[4]),
                           ('lbl_low', 'LOW', 1, SIL[3]), ('lbl_mid', 'MID', 1, CY[3]), ('lbl_high', 'HIGH', 1, CY[4]), ('lbl_max', 'MAX', 1, GOLD[4]), ('lbl_luneth', 'LUNETH', 1, SIL[4])):
        text_png(nm, s, sc, col)
    # badge
    b = Cv(120, 22); b.rect(0, 0, 120, 22, (14, 40, 42, 255)); b.hl(0, 0, 120, CY[3]); b.hl(0, 21, 120, CY[1]); b.vl(0, 0, 22, CY[3]); b.vl(119, 0, 22, CY[1])
    for x in range(2, 118, 6): b.px(x, 2, CY[2])
    b.im = finish(b, 0.35); b.im.save(f'{OUT}/badge_wind_dance.png')
    print(sorted(os.listdir(OUT)))
    # contact sheet
    names = sorted(f for f in os.listdir(OUT) if f.endswith('.png'))
    sheet = Image.new('RGBA', (900, 340), (60, 70, 80, 255)); x = y = 6; rh = 0
    for n in names:
        im = Image.open(f'{OUT}/{n}'); s = 2 if max(im.size) < 60 else 1
        im = im.resize((im.width * s, im.height * s), Image.NEAREST)
        if x + im.width > 890: x = 6; y += rh + 6; rh = 0
        sheet.alpha_composite(im, (x, y)); x += im.width + 6; rh = max(rh, im.height)
    sheet.save('/home/claude/gen/_hud_sheet.png')
main()
