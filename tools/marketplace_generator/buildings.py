from common import *
from props import awning, circ, add, A, META

def text_big(cv, x, y, s, color, scale=2, shadow=None):
    w = text_width(s)
    def mk(c):
        t = Cv(w, 5); text(t, 0, 0, s, c)
        return t.im.resize((w * scale, 5 * scale), Image.NEAREST)
    if shadow: cv.blit(mk(shadow), x + 1, y + scale)
    cv.blit(mk(color), x, y)
    return w * scale

def plaque(cv, cx, y, label, ic, wood=R['dwood'], tcol=None, scale=1):
    tw = text_width(label) * scale
    w = tw + (14 if ic else 6) + 4
    x = cx - w // 2
    cv.rect(x, y, w, 7 * scale + 6, wood[2]); cv.hl(x, y, w, wood[4]); cv.vl(x, y, 7 * scale + 6, wood[3]); cv.hl(x, y + 7 * scale + 5, w, wood[0]); cv.vl(x + w - 1, y, 7 * scale + 6, wood[0])
    cv.rect(x + 2, y + 2, w - 4, 7 * scale + 2, wood[0])
    tx = x + 4
    if ic:
        icon(cv, ic, x + 3, y + (7 * scale + 6) // 2 - 6, R['gold'][4], R['gold'][1]); tx = x + 17
    text_big(cv, tx, y + 4, label, tcol or R['gold'][4], scale) if scale > 1 else text(cv, tx, y + 4, label, tcol or R['gold'][4])
    for sx in (x + 3, x + w - 4):
        cv.vl(sx, y - 4, 4, R['iron'][2])

def roof_planes(cv, x, W, roof_h, ramp, rng, ridge=0.34, lit=1):
    ry = max(6, int(roof_h * ridge))
    shingles(cv, x + 1, 1, W - 2, ry - 1, ramp, rng, lit=lit)
    cv.rect(x + 1, ry, W - 2, 4, ramp[1]); cv.hl(x + 1, ry, W - 2, ramp[4]); cv.hl(x + 1, ry + 1, W - 2, ramp[3]); cv.hl(x + 1, ry + 3, W - 2, ramp[0])
    for rx in range(x + 3, x + W - 4, 6): cv.px(rx, ry + 1, ramp[2])
    shingles(cv, x + 1, ry + 4, W - 2, roof_h - ry - 4, ramp, rng, lit=0)
    cv.hl(x + 1, roof_h - 1, W - 2, ramp[0]); cv.hl(x + 1, roof_h - 2, W - 2, ramp[1])
    cv.vl(x + 1, 1, roof_h - 1, ramp[4]); cv.vl(x + W - 2, 1, roof_h - 1, ramp[0])
    return ry

def chimney(cv, x, y, h=22, smoke=False):
    s = R['stone']; rng = random.Random(x + y)
    cv.rect(x, y, 16, h, s[2]); stone_blocks(cv, x, y, 16, h, R['stone'], rng, (6, 8), 5)
    cv.rect(x - 2, y - 3, 20, 5, s[3]); cv.hl(x - 2, y - 3, 20, s[4]); cv.hl(x - 2, y + 1, 20, s[0]); cv.rect(x + 3, y - 2, 10, 2, (40, 30, 28, 255))
    if smoke:
        for i, (dx, dy, r) in enumerate(((7, -9, 3), (10, -15, 4), (7, -22, 5))):
            circ(cv, x + dx, y + dy, r, (206, 204, 208, 200 - i * 40)); cv.px(x + dx - 1, y + dy - 1, (240, 240, 244, 220))

def dormer(cv, x, y, ramp, rng):
    cv.rect(x, y + 8, 22, 14, R['plaster'][2]); cv.hl(x, y + 8, 22, R['plaster'][4]); cv.vl(x + 21, y + 8, 14, R['plaster'][0])
    cv.rect(x + 6, y + 11, 10, 9, R['dwood'][1]); cv.rect(x + 7, y + 12, 8, 7, (96, 134, 158, 255)); cv.vl(x + 11, y + 12, 7, R['dwood'][1]); cv.px(x + 8, y + 13, R['white'][4])
    cv.poly([(x - 2, y + 9), (x + 11, y), (x + 24, y + 9)], ramp[3]); cv.poly([(x + 11, y), (x + 24, y + 9), (x + 11, y + 9)], ramp[1]); cv.hl(x - 2, y + 9, 27, ramp[0])

def window(cv, x, y, w=18, h=22, glow=None, shutter=None, box=True, rng=None):
    d = R['dwood']
    cv.rect(x - 2, y - 2, w + 4, h + 4, d[2]); cv.hl(x - 2, y - 2, w + 4, d[3]); cv.hl(x - 2, y + h + 1, w + 4, d[0])
    cv.rect(x, y, w, h, (86, 122, 148, 255) if not glow else glow)
    for k in range(h):
        if not glow: cv.hl(x, y + k, w, (86 + k * 2, 122 + k, 148, 255))
    cv.vl(x + w // 2, y, h, d[1]); cv.hl(x, y + h // 2, w, d[1])
    cv.px(x + 1, y + 1, R['white'][4]); cv.px(x + 2, y + 1, R['white'][3]); cv.px(x + 1, y + 2, R['white'][3])
    cv.hl(x, y, w, d[0]); 
    if shutter:
        for sx in (x - 7, x + w + 2):
            cv.rect(sx, y - 1, 5, h + 2, R[shutter][2]); cv.vl(sx, y - 1, h + 2, R[shutter][3]); cv.vl(sx + 4, y - 1, h + 2, R[shutter][0])
            for k in range(2, h, 4): cv.hl(sx + 1, y + k, 3, R[shutter][1])
    if box:
        cv.rect(x - 3, y + h + 2, w + 6, 5, R['wood'][2]); cv.hl(x - 3, y + h + 2, w + 6, R['wood'][4]); cv.hl(x - 3, y + h + 6, w + 6, R['wood'][0])
        r = rng or random.Random(x * 31 + y)
        for fx in range(x - 2, x + w + 2, 3):
            fc = r.choice([R['red'], R['yellow'], R['white'], R['pink']])
            cv.px(fx, y + h, R['leaf'][3]); cv.px(fx + 1, y + h + 1, R['leaf'][2]); cv.px(fx, y + h - 1, fc[3]); cv.px(fx + 1, y + h - 1, fc[4])

def arch_door(cv, cx, bottom, w, h, kind='wood', rng=None):
    d = R['dwood']; x = cx - w // 2; top = bottom - h
    # frame
    cv.rect(x - 3, top + w // 2, w + 6, h - w // 2, d[1]); cv.ell(x - 3, top - 3, w + 6, w + 6, d[1])
    cv.rect(x - 3, top + w // 2, 2, h - w // 2, d[3])
    # inner
    base = R['iron'] if kind == 'iron' else R['wood']
    cv.rect(x, top + w // 2, w, h - w // 2, base[2]); cv.ell(x, top, w, w, base[2])
    for px_ in range(x + 1, x + w, 5):
        cv.vl(px_, top + w // 2 - (w // 2 if kind == 'wood' else 6) + 2, h, base[1])
    for k in range(0, 6):
        for yy in range(top + 2, bottom):
            pass
    # hide planks above arch
    cv.ell(x - 1, top - 3, w + 2, w + 4, (0, 0, 0, 0)) if False else None
    for by in (top + h // 3 + 6, top + 2 * h // 3 + 2):
        cv.rect(x, by, w, 3, R['iron'][2]); cv.hl(x, by, w, R['iron'][4]); cv.px(x + 2, by + 1, R['iron'][4]); cv.px(x + w - 3, by + 1, R['iron'][4])
    cv.vl(cx, top + w // 2, h - w // 2, base[0])
    cv.px(cx - 3, bottom - h // 2, R['gold'][4]); cv.px(cx + 3, bottom - h // 2, R['gold'][4]); cv.px(cx - 3, bottom - h // 2 + 1, R['gold'][2]); cv.px(cx + 3, bottom - h // 2 + 1, R['gold'][2])
    if kind == 'iron':
        circ(cv, cx, bottom - h // 2 - 4, 7, R['gold'][2]); circ(cv, cx, bottom - h // 2 - 4, 5, R['iron'][1]); circ(cv, cx, bottom - h // 2 - 4, 2, R['gold'][3])
        for a in range(0, 360, 60):
            cv.px(cx + int(math.cos(math.radians(a)) * 4), bottom - h // 2 - 4 + int(math.sin(math.radians(a)) * 4), R['gold'][4])

def steps(cv, cx, bottom, w):
    s = R['stone']
    for i in range(3):
        ww = w + 6 + i * 6
        cv.rect(cx - ww // 2, bottom - 3 + i - 1 + 0, ww, 3, s[3 - i // 2 if i < 2 else 2]); cv.hl(cx - ww // 2, bottom - 3 + i - 1, ww, s[4]); cv.hl(cx - ww // 2, bottom - 1 + i - 1, ww, s[0])

def timber_building(name, wt, ht, roof='roof_red', icon_name='sword', label='SHOP', awn=('red', 'cream'), shutter='green', windows=2,
                    glow=None, crystals=None, chim=True, dorm=True, double_door=False, forge=False, plaster='plaster'):
    rng = rng_for(name); W, Hh = wt * 32, ht * 32
    cv = Cv(W, Hh); fh = 76 if ht <= 5 else 84; y0 = Hh - fh
    ramp = R[roof]; pl = R[plaster]
    ry = roof_planes(cv, 0, W, y0, ramp, rng)
    if chim: chimney(cv, W - 46, ry - 14 if ry > 22 else 4, 24, smoke=forge)
    if dorm:
        for dx in ([W // 4 - 11, 3 * W // 4 - 11] if W >= 180 else [W // 4 - 11]):
            dormer(cv, dx, ry + 6, ramp, rng)
    if crystals:
        for cx_, ch in ((10, 20), (W - 22, 24)):
            m = R[crystals]; cv.poly([(cx_ + 6, 0), (cx_ + 12, 10), (cx_ + 6, ch), (cx_, 10)], m[2]); cv.poly([(cx_ + 6, 0), (cx_, 10), (cx_ + 6, ch)], m[3]); cv.px(cx_ + 4, 6, m[4])
    # facade
    cv.rect(1, y0, W - 2, fh, pl[2])
    for _ in range(W * fh // 80): cv.px(rng.randint(1, W - 2), rng.randint(y0 + 12, Hh - 14), rng.choice([pl[1], pl[3], pl[2]]))
    cv.rect(1, y0, W - 2, 3, pl[0]); cv.rect(1, y0 + 3, W - 2, 4, pl[1])
    cv.rect(1, y0 + 7, W - 2, 4, R['dwood'][2]); cv.hl(1, y0 + 7, W - 2, R['dwood'][3]); cv.hl(1, y0 + 10, W - 2, R['dwood'][0])
    stone_blocks(cv, 1, Hh - 10, W - 2, 9, R['stone'], rng, (8, 11), 5)
    cx = W // 2
    # posts
    xs = [1, W - 5, cx - 22, cx + 18]
    for px_ in xs:
        cv.rect(px_, y0 + 7, 4, fh - 17, R['dwood'][2]); cv.vl(px_, y0 + 7, fh - 17, R['dwood'][3]); cv.vl(px_ + 3, y0 + 7, fh - 17, R['dwood'][0])
    # diagonal braces
    for bx, dirn in ((8, 1), (W - 14, -1)):
        for k in range(10): cv.px(bx + k * dirn, y0 + 12 + k, R['dwood'][2]); cv.px(bx + k * dirn + 1, y0 + 12 + k, R['dwood'][1])
    # windows
    n = windows // 2
    for side in (0, 1):
        x_a, x_b = (8, cx - 28) if side == 0 else (cx + 24, W - 10)
        for i in range(n):
            wx = x_a + (x_b - x_a) * (i + 1) // (n + 1) - 9
            window(cv, wx, y0 + 17, 18, 22, glow=glow, shutter=shutter if shutter else None, rng=rng)
    # door
    if forge:
        # open forge hall: wide dark opening with glow
        ow = 76; ox = cx - ow // 2; top = Hh - 58
        cv.rect(ox - 4, top - 4, ow + 8, 56, R['dwood'][1]); cv.rect(ox, top, ow, 52, (34, 22, 20, 255))
        for k in range(18):
            c = (int(190 - k * 4), int(84 - k * 2), 34, 255); cv.hl(ox + 8 + k, top + 22 + k // 2, ow - 16 - 2 * k, c) if False else None
        cv.rect(ox + 14, top + 24, ow - 28, 28, (110, 46, 24, 255)); cv.rect(ox + 22, top + 30, ow - 44, 22, (214, 96, 38, 255)); cv.rect(ox + 28, top + 36, ow - 56, 16, (250, 160, 60, 255))
        cv.rect(ox + 8, top + 8, 5, 40, R['iron'][1]); cv.rect(ox + ow - 13, top + 8, 5, 40, R['iron'][1])
        for rx in (ox + 20, ox + 34, ox + 48): cv.vl(rx, top + 10, 14, R['iron'][2]); cv.px(rx, top + 9, R['iron'][4])
        cv.hl(ox - 4, top - 4, ow + 8, R['dwood'][3])
        steps(cv, cx, Hh - 1, ow - 24)
        awning(cv, cx - 44, y0 + 12, 88, 7, awn[0], awn[1], 'stripe') if awn else None
    else:
        dw = 40 if double_door else 26
        arch_door(cv, cx - 2, Hh - 1, dw, 46)
        steps(cv, cx - 2, Hh - 1, dw)
        if awn:
            awning(cv, cx - 34, y0 + 13, 64, 7, awn[0], awn[1], 'stripe')
            for bx in (cx - 34, cx + 29): cv.vl(bx, y0 + 12, 6, R['iron'][2])
    plaque(cv, cx, y0 - 9, label, icon_name)
    A[name] = outline(cv.im, 0.38)
    META[name] = {'collide': (W - 6, Hh - 6), 'door_x': cx}

def stone_building(name, wt, ht, roof='roof_slate', cols=6, label='AUCTION HOUSE', ic='gavel', door='wood', pediment=True, crystals=None, wins=4,
                   banner=('red', 'green'), gold=True, label_scale=2, door_w=44, iron_windows=False):
    rng = rng_for(name); W, Hh = wt * 32, ht * 32
    cv = Cv(W, Hh); fh = 104; y0 = Hh - fh
    ramp = R[roof]; s = R['stone']; wm = R['warm']
    ry = roof_planes(cv, 0, W, y0, ramp, rng, ridge=0.30)
    cx = W // 2
    if pediment:
        pw = 150; px0 = cx - pw // 2
        # raised central roof (N-S gable)
        cv.rect(px0, 0, pw, y0 + 2, ramp[2])
        shingles(cv, px0, 2, pw // 2, y0 - 2, ramp, rng, lit=1); shingles(cv, px0 + pw // 2, 2, pw // 2, y0 - 2, ramp, rng, lit=-1)
        cv.vl(cx - 1, 2, y0 - 2, ramp[4]); cv.vl(cx, 2, y0 - 2, ramp[3]); cv.vl(cx + 1, 2, y0 - 2, ramp[0])
        cv.vl(px0, 0, y0, ramp[0]); cv.vl(px0 + pw - 1, 0, y0, ramp[0])
        # finial
        cv.poly([(cx, 0), (cx + 5, 7), (cx, 16), (cx - 5, 7)], R['cyan'][2] if crystals else R['gold'][3]); cv.px(cx - 2, 4, R['white'][4])
    for fx in (14, W - 30):
        chimney(cv, fx, ry - 6, 20)
    if crystals:
        for cx_ in (18, W - 28, W // 4, 3 * W // 4):
            m = R[crystals]; cv.poly([(cx_ + 5, 4), (cx_ + 10, 12), (cx_ + 5, 24), (cx_, 12)], m[2]); cv.poly([(cx_ + 5, 4), (cx_, 12), (cx_ + 5, 24)], m[3]); cv.px(cx_ + 3, 9, m[4])
    # facade stone
    cv.rect(1, y0, W - 2, fh, wm[2]); stone_blocks(cv, 1, y0 + 12, W - 2, fh - 12, R['warm'], rng, (10, 15), 8)
    # cornice
    cv.rect(1, y0, W - 2, 12, wm[3]); cv.hl(1, y0, W - 2, wm[4]); cv.hl(1, y0 + 8, W - 2, wm[1]); cv.rect(1, y0 + 9, W - 2, 3, wm[0])
    for dx in range(4, W - 4, 10): cv.rect(dx, y0 + 3, 5, 4, wm[2]); cv.hl(dx, y0 + 6, 5, wm[1])
    if pediment:
        pw = 150
        cv.poly([(cx - pw // 2 - 4, y0 + 10), (cx, y0 - 30), (cx + pw // 2 + 4, y0 + 10)], wm[3]); cv.poly([(cx - pw // 2 + 4, y0 + 8), (cx, y0 - 22), (cx + pw // 2 - 4, y0 + 8)], wm[2])
        cv.poly([(cx - pw // 2 + 4, y0 + 8), (cx, y0 - 22), (cx, y0 + 8)], wm[3])
        circ(cv, cx, y0 - 3, 11, R['gold'][1]); circ(cv, cx, y0 - 3, 9, R['gold'][3]); circ(cv, cx, y0 - 3, 6, wm[1])
        icon(cv, ic, cx - 6, y0 - 9, R['gold'][4], R['gold'][1])
    # columns
    gap = (W - 20) // (cols - 1) if cols > 1 else 0
    colx = [10 + i * gap for i in range(cols)]
    # centre bay: drop columns overlapping the door
    colx = [x for x in colx if abs(x - cx) > door_w // 2 + 12 or cols <= 2]
    # windows between columns
    allx = sorted(colx)
    for i in range(len(allx) - 1):
        a, b = allx[i], allx[i + 1]
        mid = (a + b) // 2
        if abs(mid - cx) < door_w // 2 + 16: continue
        ww = min(20, b - a - 24)
        if ww < 10: continue
        wy = y0 + 28
        cv.rect(mid - ww // 2 - 2, wy - 2, ww + 4, 38, wm[1]); cv.ell(mid - ww // 2 - 2, wy - 8, ww + 4, ww + 4, wm[1])
        cv.rect(mid - ww // 2, wy, ww, 34, (80, 112, 138, 255)); cv.ell(mid - ww // 2, wy - 6, ww, ww, (80, 112, 138, 255))
        cv.px(mid - ww // 2 + 2, wy + 2, R['white'][4]); cv.px(mid - ww // 2 + 3, wy + 2, R['white'][3])
        if iron_windows:
            for bx in range(mid - ww // 2 + 3, mid + ww // 2, 5): cv.vl(bx, wy - 4, 38, R['iron'][2])
            cv.hl(mid - ww // 2, wy + 14, ww, R['iron'][2])
        else:
            cv.vl(mid, wy - 6, 40, wm[0]); cv.hl(mid - ww // 2, wy + 14, ww, wm[0])
        cv.rect(mid - ww // 2 - 4, wy + 36, ww + 8, 4, wm[3]); cv.hl(mid - ww // 2 - 4, wy + 36, ww + 8, wm[4]); cv.hl(mid - ww // 2 - 4, wy + 39, ww + 8, wm[0])
    # banners between some columns
    for i in range(len(allx) - 1):
        a, b = allx[i], allx[i + 1]; mid = (a + b) // 2
        if abs(mid - cx) < door_w // 2 + 16 or (b - a) < 40: continue
        # hang banner on alternate bays on top of window? place small pennant above cornice
    # door
    arch_door(cv, cx, Hh - 1, door_w, 66, door)
    cv.ell(cx - door_w // 2 - 6, Hh - 78, door_w + 12, door_w + 12, (0, 0, 0, 0)) if False else None
    steps(cv, cx, Hh - 1, door_w + 8)
    # flanking door columns
    allc = colx + [cx - door_w // 2 - 12, cx + door_w // 2 + 12]
    for x in allc:
        cv.rect(x - 6, y0 + 12, 12, fh - 24, wm[3]); cv.vl(x - 6, y0 + 12, fh - 24, wm[4]); cv.vl(x + 5, y0 + 12, fh - 24, wm[0]); cv.vl(x - 2, y0 + 16, fh - 32, wm[2]); cv.vl(x + 2, y0 + 16, fh - 32, wm[1])
        cv.rect(x - 8, y0 + 12, 16, 5, wm[3]); cv.hl(x - 8, y0 + 12, 16, wm[4]); cv.hl(x - 8, y0 + 16, 16, wm[0])
        cv.rect(x - 8, Hh - 16, 16, 7, wm[2]); cv.hl(x - 8, Hh - 16, 16, wm[4]); cv.hl(x - 8, Hh - 10, 16, wm[0])
    stone_blocks(cv, 1, Hh - 9, W - 2, 8, R['stone'], rng, (9, 13), 4)
    # banners hanging from cornice at flank columns
    for bx, bc in ((cx - door_w // 2 - 30, banner[0]), (cx + door_w // 2 + 22, banner[1])):
        m = R[bc]
        cv.rect(bx, y0 + 18, 9, 38, m[2]); cv.vl(bx, y0 + 18, 38, m[3]); cv.vl(bx + 8, y0 + 18, 38, m[0]); cv.poly([(bx, y0 + 55), (bx + 4, y0 + 62), (bx + 8, y0 + 55)], m[2]); cv.hl(bx, y0 + 18, 9, m[4])
        cv.rect(bx + 2, y0 + 26, 5, 5, R['gold'][3]); cv.px(bx + 3, y0 + 27, R['gold'][4])
    # label plaque
    pw_ = text_width(label) * label_scale + 22
    px0 = cx - pw_ // 2; py0 = y0 + 14
    cv.rect(px0, py0, pw_, 7 * label_scale + 6, R['dwood'][1]); cv.hl(px0, py0, pw_, R['gold'][3]); cv.hl(px0, py0 + 7 * label_scale + 5, pw_, R['gold'][1]); cv.vl(px0, py0, 7 * label_scale + 6, R['gold'][2]); cv.vl(px0 + pw_ - 1, py0, 7 * label_scale + 6, R['gold'][1])
    text_big(cv, px0 + 11, py0 + 4, label, R['gold'][4], label_scale, shadow=R['dwood'][0])
    A[name] = outline(cv.im, 0.38)
    META[name] = {'collide': (W - 6, Hh - 6), 'door_x': cx}

def pyramid_roof(cv, x, y, w, h, apex_y, ramp, rng):
    cx = x + w // 2
    tris = {'n': [(x, y), (x + w, y), (cx, apex_y)], 'w': [(x, y), (x, y + h), (cx, apex_y)], 'e': [(x + w, y), (x + w, y + h), (cx, apex_y)], 's': [(x, y + h), (x + w, y + h), (cx, apex_y)]}
    lit = {'n': 3, 'w': 3, 'e': 1, 's': 2}
    for k in ('n', 'w', 'e', 's'):
        m = Image.new('L', (cv.w, cv.h), 0); ImageDraw.Draw(m).polygon(tris[k], fill=255)
        mp = m.load()
        for yy in range(max(0, y), min(cv.h, y + h + 1)):
            for xx in range(max(0, x), min(cv.w, x + w + 1)):
                if mp[xx, yy]:
                    row = (yy // 5); off = (row % 2) * 3
                    edge = (yy % 5 == 0); side = ((xx + off) % 7 == 6)
                    i = lit[k] + (1 if edge else 0) - (2 if (yy % 5 == 4) else 0) - (1 if side else 0)
                    cv.px(xx, yy, ramp[max(0, min(4, i))])
    cv.line(x, y, cx, apex_y, ramp[4]); cv.line(x + w, y, cx, apex_y, ramp[1]); cv.line(x, y + h, cx, apex_y, ramp[3]); cv.line(x + w, y + h, cx, apex_y, ramp[0])

def gate(name='gate'):
    rng = rng_for(name); W, Hh = 14 * 32, 5 * 32
    cv = Cv(W, Hh); s = R['stone']; wm = R['warm']; ramp = R['roof_green']
    tw = 160
    for tx in (0, W - tw):
        pyramid_roof(cv, tx + 4, 8, tw - 8, 96, 30, ramp, rng)
        cv.rect(tx + 4, 104, tw - 8, Hh - 104, wm[2]); stone_blocks(cv, tx + 4, 104, tw - 8, Hh - 104, R['warm'], rng, (10, 14), 7)
        cv.rect(tx + 4, 104, tw - 8, 6, wm[3]); cv.hl(tx + 4, 104, tw - 8, wm[4]); cv.hl(tx + 4, 109, tw - 8, wm[0])
        for ax in (tx + 40, tx + tw - 48):
            cv.rect(ax, 120, 8, 22, (30, 26, 30, 255)); cv.ell(ax, 116, 8, 8, (30, 26, 30, 255)); cv.px(ax + 2, 124, (70, 66, 76, 255))
        cv.poly([(tx + 80 - 5, 3), (tx + 80, 0), (tx + 80 + 5, 3), (tx + 80, 12)], R['gold'][3])
    # centre beam / arch
    bx0, bx1 = tw - 6, W - tw + 6
    cv.rect(bx0, 34, bx1 - bx0, 66, wm[2]); stone_blocks(cv, bx0, 34, bx1 - bx0, 66, R['warm'], rng, (10, 14), 8)
    cv.rect(bx0, 30, bx1 - bx0, 8, wm[3]); cv.hl(bx0, 30, bx1 - bx0, wm[4]); cv.hl(bx0, 37, bx1 - bx0, wm[0])
    for cxx in range(bx0 + 3, bx1 - 6, 14): cv.rect(cxx, 22, 9, 9, wm[3]); cv.hl(cxx, 22, 9, wm[4]); cv.vl(cxx + 8, 22, 9, wm[1])
    # arch opening (transparent)
    cxx = W // 2
    for yy in range(60, Hh):
        for xx in range(bx0, bx1):
            dx = (xx - cxx) / 64.0; dy = (yy - 100) / 40.0
            if yy >= 100 or dx * dx + dy * dy <= 1.0:
                cv.im.putpixel((xx, yy), (0, 0, 0, 0))
    # arch rim
    for a in range(180, 361, 2):
        ax = cxx + int(math.cos(math.radians(a)) * 66); ay = 100 + int(math.sin(math.radians(a)) * 42)
        cv.rect(ax - 1, ay - 1, 4, 4, wm[4] if a < 270 else wm[3])
    # keystone gem + sign
    cv.poly([(cxx, 40), (cxx + 8, 52), (cxx, 62), (cxx - 8, 52)], R['cyan'][2]); cv.poly([(cxx, 40), (cxx - 8, 52), (cxx, 62)], R['cyan'][3]); cv.px(cxx - 3, 48, R['cyan'][4])
    pl = text_width('ASTRAL MARKET') * 2 + 20
    cv.rect(cxx - pl // 2, 6, pl, 20, R['dwood'][1]); cv.hl(cxx - pl // 2, 6, pl, R['gold'][3]); cv.hl(cxx - pl // 2, 25, pl, R['gold'][1]); cv.vl(cxx - pl // 2, 6, 20, R['gold'][2]); cv.vl(cxx + pl // 2 - 1, 6, 20, R['gold'][1])
    text_big(cv, cxx - pl // 2 + 10, 11, 'ASTRAL MARKET', R['gold'][4], 2, shadow=R['dwood'][0])
    # open wooden gate leaves against the towers
    for lx, d in ((bx0 + 2, 1), (bx1 - 14, -1)):
        cv.rect(lx, 100, 12, 60, R['wood'][2]); cv.vl(lx, 100, 60, R['wood'][3]); cv.vl(lx + 11, 100, 60, R['wood'][0])
        for yy in (108, 128, 148): cv.rect(lx, yy, 12, 3, R['iron'][2]); cv.px(lx + 2, yy + 1, R['iron'][4])
    # banners
    for bx, m in ((tw + 8, R['red']), (W - tw - 20, R['green'])):
        cv.rect(bx, 66, 12, 30, m[2]); cv.vl(bx, 66, 30, m[3]); cv.vl(bx + 11, 66, 30, m[0]); cv.poly([(bx, 95), (bx + 6, 102), (bx + 12, 95)], m[2]); cv.rect(bx + 3, 74, 6, 6, R['gold'][3])
    A[name] = outline(cv.im, 0.38)
    META[name] = {'collide': None, 'towers': [(0, 0, tw, Hh), (W - tw, 0, tw, Hh)]}

def build_all():
    timber_building('b_weapon', 7, 5, 'roof_red', 'sword', 'WEAPONS', ('red', 'cream'), 'green', 2)
    timber_building('b_armor', 7, 5, 'roof_slate', 'shield', 'ARMOR', ('blue', 'cream'), 'red', 2)
    timber_building('b_enchant', 8, 5, 'roof_green', 'gem', 'ENCHANT', ('violet', 'cream'), 'blue', 2, glow=(176, 150, 230, 255), crystals='cyan')
    timber_building('b_special', 6, 5, 'roof_brown', 'scroll', 'SPECIAL', ('green', 'cream'), 'red', 2)
    timber_building('b_storage', 6, 6, 'roof_brown', 'ore', 'STORAGE', None, None, 0, chim=False, double_door=True)
    timber_building('b_blacksmith', 9, 5, 'roof_slate', 'hammer', 'FORGE', ('red', 'cream'), None, 2, glow=(250, 190, 100, 255), forge=True, plaster='warm')
    stone_building('b_auction', 18, 8, 'roof_red', 6, 'AUCTION HOUSE', 'gavel', 'wood', True, None, 4, ('red', 'green'))
    stone_building('b_bank', 10, 7, 'roof_slate', 4, 'BANK', 'key', 'iron', False, None, 2, ('green', 'green'), label_scale=2, door_w=40, iron_windows=True)
    stone_building('b_premium', 15, 7, 'roof_green', 6, 'RARE EXCHANGE', 'gem', 'wood', False, 'cyan', 4, ('violet', 'green'))
    gate()

if __name__ == '__main__':
    build_all()
    names = [k for k in A if k.startswith('b_') or k == 'gate']
    W_ = 1300; sheet = Image.new('RGBA', (W_, 1000), (112, 138, 96, 255)); x = y = 4; rh = 0
    for n in names:
        im = A[n]
        if x + im.width > W_: x = 4; y += rh + 6; rh = 0
        sheet.alpha_composite(im, (x, y)); x += im.width + 6; rh = max(rh, im.height)
    sheet.crop((0, 0, W_, y + rh + 6)).save('_bld_sheet.png'); print(sheet.size, names)
