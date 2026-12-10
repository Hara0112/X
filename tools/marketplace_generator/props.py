from common import *

A = {}   # name -> Image (RGBA, outlined). foot = bottom centre unless meta says otherwise
META = {}  # name -> dict(collide=(w,h) px at foot, ...)

def circ(cv, x, y, r, c):
    cv.ell(int(x - r), int(y - r), int(2 * r + 1), int(2 * r + 1), c)

def add(name, cv, collide=None, strength=0.40, crop=True):
    im = finish(cv, strength) if not isinstance(cv, Image.Image) else cv
    if crop:
        im = bbox_crop(im)
    A[name] = im
    META[name] = {'collide': collide}

# ---------------------------------------------------------------- produce
def produce(cv, kind, x, y, w, h, rng):
    cols = {'apple': [R['red'][2], R['red'][4]], 'orange': [R['orange'][2], R['orange'][4]], 'pear': [R['leaf'][3], R['yellow'][4]],
            'cabbage': [R['leaf'][3], R['leaf'][4]], 'carrot': [R['orange'][3], R['orange'][1]], 'tomato': [R['red'][3], R['red'][4]],
            'bread': [R['warm'][3], R['warm'][4]], 'bottle': None, 'herb': [R['leaf'][2], R['leaf'][4]], 'ore': [R['iron'][3], R['iron'][4]],
            'gem': [R['cyan'][3], R['cyan'][4]], 'fabric': None, 'wood': [R['wood'][3], R['wood'][4]], 'fish': [R['blue'][3], R['white'][4]]}
    if kind == 'bottle':
        pal = [R['blue'], R['red'], R['green'], R['violet'], R['cyan']]
        px_ = x
        while px_ < x + w - 3:
            p = rng.choice(pal); bh = rng.randint(5, 7)
            by = y + h - bh
            cv.rect(px_, by + 2, 4, bh - 2, p[2]); cv.rect(px_ + 1, by, 2, 3, p[3]); cv.px(px_ + 1, by - 1, R['wood'][3]); cv.px(px_ + 2, by - 1, R['wood'][2])
            cv.px(px_, by + 3, p[4]); cv.px(px_ + 3, by + bh - 1, p[0])
            px_ += rng.randint(4, 5)
        return
    if kind == 'fabric':
        px_ = x
        while px_ < x + w - 6:
            p = rng.choice([R['red'], R['green'], R['blue'], R['cream'], R['violet']])
            cv.rect(px_, y + 1, 6, h - 1, p[2]); cv.vl(px_, y + 1, h - 1, p[3]); cv.vl(px_ + 5, y + 1, h - 1, p[1]); cv.hl(px_, y, 6, p[4]); cv.hl(px_ + 1, y + 3, 4, p[1])
            px_ += 7
        return
    c = cols[kind]
    rows = max(1, h // 4)
    for r_ in range(rows):
        ry = y + h - 4 - r_ * 3
        px_ = x + (r_ % 2) * 2 + rng.randint(0, 1)
        while px_ < x + w - 4:
            if kind == 'bread':
                cv.ell(px_, ry, 7, 4, c[0]); cv.px(px_ + 2, ry + 1, c[1]); cv.px(px_ + 4, ry + 1, c[1]); cv.hl(px_ + 1, ry + 3, 5, R['warm'][1])
                px_ += 8
            elif kind in ('ore', 'gem'):
                cv.poly([(px_, ry + 4), (px_ + 2, ry), (px_ + 5, ry), (px_ + 6, ry + 4)], c[0]); cv.px(px_ + 2, ry + 1, c[1]); cv.hl(px_, ry + 4, 7, R['iron'][0] if kind == 'ore' else R['cyan'][1])
                px_ += 6
            elif kind == 'carrot':
                cv.rect(px_, ry, 2, 5, c[0]); cv.px(px_, ry, R['leaf'][3]); cv.px(px_ + 1, ry - 1, R['leaf'][3]); cv.px(px_ + 1, ry + 4, c[1])
                px_ += 3
            elif kind == 'herb':
                cv.rect(px_, ry, 4, 5, c[0]); cv.px(px_ + 1, ry, c[1]); cv.px(px_ + 3, ry + 1, c[1]); cv.px(px_, ry + 4, R['leaf'][0])
                px_ += 4
            elif kind == 'wood':
                cv.rect(px_, ry + 1, 9, 3, c[0]); cv.hl(px_, ry + 1, 9, c[1]); cv.px(px_ + 8, ry + 2, R['wood'][4])
                px_ += 9
            elif kind == 'fish':
                cv.ell(px_, ry + 1, 7, 3, c[0]); cv.px(px_ + 5, ry + 2, (30, 30, 40, 255)); cv.px(px_ + 1, ry + 1, c[1])
                px_ += 8
            else:  # round fruit
                circ(cv, px_ + 2, ry + 2, 2, c[0]); cv.px(px_ + 1, ry + 1, c[1])
                cv.px(px_ + 2, ry + 4, R['grass'][0] if kind != 'apple' else R['red'][0])
                px_ += 5

# ---------------------------------------------------------------- basic props
def crate(name, v=0, goods=None):
    rng = rng_for(name); cv = Cv(22, 22)
    box3d(cv, 2, 2, 18, 7, 11, R['wood'], R['dwood'] if v == 1 else R['wood'])
    planks(cv, 3, 3, 16, 5, R['wood'], rng, pw=2)
    cv.rect(3, 9 + 1, 16, 9, R['wood'][2]); cv.hl(3, 10, 16, R['wood'][3])
    cv.rect(3, 10, 2, 9, R['dwood'][2]); cv.rect(17, 10, 2, 9, R['dwood'][1]); cv.hl(3, 18, 16, R['dwood'][0])
    for i in range(7):
        cv.px(5 + i, 11 + i, R['dwood'][1]); cv.px(16 - i, 11 + i, R['dwood'][1])
    cv.px(4, 11, R['iron'][4]); cv.px(17, 11, R['iron'][4])
    if goods:
        produce(cv, goods, 4, 2, 14, 6, rng)
    add(name, cv, collide=(20, 12))

def barrel(name, band=R['iron']):
    rng = rng_for(name); cv = Cv(20, 26)
    cv.ell(2, 3, 16, 8, R['wood'][1])
    cv.rect(2, 7, 16, 14, R['wood'][2]); cv.ell(2, 17, 16, 8, R['wood'][1]); cv.rect(2, 7, 16, 14, R['wood'][2])
    for sx in (4, 8, 12, 16):
        cv.vl(sx, 7, 15, R['wood'][1])
    cv.vl(3, 7, 15, R['wood'][3]); cv.vl(5, 8, 12, R['wood'][3]); cv.vl(17, 7, 15, R['wood'][0])
    cv.ell(2, 3, 16, 8, R['wood'][3]); cv.ell(4, 4, 12, 5, R['wood'][2]); cv.hl(6, 6, 8, R['wood'][1]); cv.hl(5, 5, 4, R['wood'][4])
    for by in (9, 18):
        cv.hl(2, by, 16, band[2]); cv.hl(2, by + 1, 16, band[0]); cv.px(3, by, band[4]); cv.px(5, by, band[4])
    cv.hl(3, 24, 14, R['wood'][0])
    add(name, cv, collide=(16, 10))

def basket(name, goods='apple'):
    rng = rng_for(name); cv = Cv(20, 16)
    cv.rect(2, 7, 16, 8, R['wood'][3]); cv.ell(2, 11, 16, 5, R['wood'][3]); cv.rect(2, 7, 16, 8, R['wood'][3])
    for y in range(8, 15, 2):
        for x in range(2, 18, 4):
            cv.hl(x + (y % 4) // 2 * 2, y, 3, R['wood'][1]); cv.hl(x + (y % 4) // 2 * 2, y + 1, 3, R['wood'][4])
    cv.ell(1, 4, 18, 7, R['wood'][1]); cv.ell(2, 5, 16, 5, R['wood'][2])
    produce(cv, goods, 3, 2, 14, 8, rng)
    add(name, cv, collide=(16, 8))

def sack(name, c=R['cream']):
    cv = Cv(16, 18)
    cv.ell(1, 5, 14, 12, c[2]); cv.ell(3, 3, 10, 8, c[2]); cv.ell(1, 8, 6, 8, c[3]); cv.rect(5, 2, 6, 3, c[1]); cv.hl(4, 5, 8, R['dwood'][2]); cv.hl(5, 6, 6, R['dwood'][1])
    cv.px(4, 9, c[4]); cv.px(5, 9, c[4]); cv.hl(5, 15, 7, c[0]); cv.vl(13, 10, 5, c[1])
    add(name, cv, collide=(12, 8))

def bench(name, stone=False):
    rng = rng_for(name); cv = Cv(44, 24)
    r = R['stone'] if stone else R['wood']
    d = R['stone'] if stone else R['dwood']
    # backrest
    cv.rect(2, 2, 40, 4, r[3]); cv.hl(2, 2, 40, r[4]); cv.rect(2, 6, 40, 4, r[1]); cv.hl(2, 6, 40, r[2])
    cv.rect(2, 11, 40, 7, r[2]); cv.hl(2, 11, 40, r[4])
    for x in range(2, 42, 8):
        cv.vl(x, 11, 7, r[1])
    cv.rect(2, 18, 40, 3, r[1]); cv.hl(2, 18, 40, r[3])
    for lx in (4, 36):
        cv.rect(lx, 21, 4, 3, d[0]); cv.rect(lx, 18, 4, 3, d[1])
    add(name, cv, collide=(40, 10))

def lantern_post(name, warm=True):
    cv = Cv(14, 52)
    cv.rect(3, 44, 8, 6, R['stone'][2]); cv.hl(3, 44, 8, R['stone'][4]); cv.hl(3, 49, 8, R['stone'][0]); cv.vl(10, 44, 6, R['stone'][1])
    cv.rect(5, 38, 4, 7, R['iron'][1]); cv.rect(6, 12, 2, 28, R['iron'][2]); cv.vl(6, 12, 28, R['iron'][3]); cv.vl(7, 12, 28, R['iron'][0])
    cv.rect(3, 38, 8, 2, R['iron'][2]); cv.hl(3, 38, 8, R['iron'][3])
    cv.poly([(2, 5), (7, 0), (12, 5)], R['iron'][2]); cv.hl(2, 5, 11, R['iron'][0]); cv.px(6, 1, R['iron'][4])
    cv.rect(3, 6, 8, 8, (250, 214, 130, 255)); cv.rect(4, 7, 6, 6, (255, 236, 170, 255)); cv.vl(3, 6, 8, R['iron'][1]); cv.vl(10, 6, 8, R['iron'][1]); cv.hl(3, 14, 8, R['iron'][1])
    cv.px(5, 8, (255, 252, 226, 255)); cv.vl(7, 6, 8, (230, 190, 100, 255))
    add(name, cv, collide=(8, 6))

def lantern_ground(name):
    cv = Cv(14, 22)
    cv.rect(3, 17, 8, 4, R['stone'][2]); cv.hl(3, 17, 8, R['stone'][4]); cv.hl(3, 20, 8, R['stone'][0])
    cv.rect(4, 8, 6, 9, R['stone'][3]); cv.rect(5, 10, 4, 5, (255, 226, 150, 255)); cv.px(6, 11, (255, 252, 226, 255)); cv.vl(9, 8, 9, R['stone'][1])
    cv.poly([(2, 8), (7, 2), (12, 8)], R['stone'][2]); cv.hl(2, 8, 11, R['stone'][0]); cv.px(5, 5, R['stone'][4]); cv.px(7, 1, R['stone'][3])
    add(name, cv, collide=(10, 6))

def canopy(cv, cx, cy, rx, ry, rng, rmp, n=14, rmin=7, rmax=12, blossom=None):
    cl = []
    for _ in range(n):
        a = rng.random() * math.tau; d = math.sqrt(rng.random())
        cl.append((cy + math.sin(a) * d * ry * 0.72, cx + math.cos(a) * d * rx * 0.72, rng.randint(rmin, rmax)))
    cl.sort()
    for y, x, r in cl:
        circ(cv, x + 1, y + 2, r, rmp[0]); circ(cv, x, y + 1, r, rmp[1]); circ(cv, x - 1, y - 1, r - 1, rmp[2]); circ(cv, x - 3, y - 3, max(2, r - 5), rmp[3])
        for _ in range(r // 2):
            ax = int(x + rng.randint(-r + 2, r - 2)); ay = int(y + rng.randint(-r + 2, r - 2))
            cv.px(ax, ay, rmp[4] if rng.random() < 0.6 else rmp[1])
        if blossom:
            for _ in range(r // 2 + 2):
                cv.px(int(x + rng.randint(-r + 2, r - 2)), int(y + rng.randint(-r + 2, r - 3)), rng.choice(blossom))

def tree(name, w, h, rmp, n, rmin, rmax, trunk=(10, 16), blossom=None, seed=None):
    rng = rng_for(name); cv = Cv(w, h)
    tw, th = trunk
    tx = w // 2 - tw // 2
    cv.rect(tx, h - th, tw, th, R['dwood'][2]); cv.vl(tx, h - th, th, R['dwood'][3]); cv.vl(tx + tw - 1, h - th, th, R['dwood'][0])
    for i in range(3):
        cv.px(tx - 1 - i % 2, h - 2 + i % 2, R['dwood'][1]); cv.px(tx + tw + i % 2, h - 2 + i % 2, R['dwood'][1])
    cv.hl(tx - 1, h - 2, tw + 2, R['dwood'][1]); cv.hl(tx - 1, h - 1, tw + 2, R['dwood'][0])
    for k in range(th // 3):
        cv.px(tx + 2 + k % 3, h - th + 2 + k * 3, R['dwood'][1])
    canopy(cv, w / 2, (h - th) * 0.55, w / 2 - 2, (h - th) * 0.55, rng, rmp, n, rmin, rmax, blossom)
    add(name, cv, collide=(tw + 2, 8))

def bush(name, w=30, h=22, rmp=None, flowers=None):
    rng = rng_for(name); rmp = rmp or R['leaf']; cv = Cv(w, h)
    canopy(cv, w / 2, h * 0.5, w / 2 - 1, h * 0.5, rng, rmp, 6, 5, 8, blossom=flowers)
    add(name, cv, collide=(w - 6, 8))

def hedge(name, w=32, h=24):
    rng = rng_for(name); cv = Cv(w, h); l = R['leaf']
    cv.rect(0, 0, w, 10, l[3]); cv.rect(0, 10, w, h - 10, l[1])
    for _ in range(40):
        x, y = rng.randrange(w), rng.randrange(h)
        c = l[4] if y < 10 and rng.random() < .5 else (l[2] if y < 10 else l[0])
        cv.ell(x, y, 3, 2, c)
    cv.hl(0, 9, w, l[2]); cv.hl(0, h - 1, w, l[0])
    add(name, cv, collide=(w, 12))

def flowerbed(name, colors, w=64, h=36):
    rng = rng_for(name); cv = Cv(w, h)
    box3d(cv, 1, 1, w - 2, h - 10, 8, R['stone'], R['stone'])
    cv.rect(5, 5, w - 10, h - 18, R['dirt'][1])
    for _ in range(6): cv.px(rng.randint(6, w - 8), rng.randint(6, h - 15), R['dirt'][0])
    for gx in range(7, w - 8, 6):
        for gy in range(6, h - 16, 5):
            x, y = gx + rng.randint(-1, 1), gy + rng.randint(-1, 1)
            cv.rect(x, y + 1, 4, 3, R['leaf'][2]); cv.px(x, y + 1, R['leaf'][3])
            fc = rng.choice(colors)
            cv.rect(x + 1, y - 1, 2, 2, fc[3]); cv.px(x + 1, y - 1, fc[4]); cv.px(x + 2, y, fc[1])
    add(name, cv, collide=(w - 4, h - 12))

def potted(name, plant='leaf'):
    rng = rng_for(name); cv = Cv(20, 28)
    cv.poly([(4, 16), (16, 16), (14, 26), (6, 26)], R['roof_red'][2]); cv.hl(3, 15, 14, R['roof_red'][3]); cv.hl(3, 16, 14, R['roof_red'][4]); cv.vl(5, 17, 8, R['roof_red'][3]); cv.vl(13, 17, 8, R['roof_red'][0]); cv.hl(6, 25, 8, R['roof_red'][0])
    canopy(cv, 10, 8, 9, 8, rng, R['leaf'], 4, 3, 5, blossom=[R['pink'][3], R['white'][3]] if plant == 'flower' else None)
    add(name, cv, collide=(12, 8))

def planter(name, tree_like=True):
    rng = rng_for(name); cv = Cv(40, 40)
    box3d(cv, 4, 20, 32, 6, 10, R['stone'], R['stone'])
    stone_blocks(cv, 5, 27, 30, 9, R['stone'], rng, (7, 9), 4)
    cv.rect(7, 22, 26, 3, R['dirt'][1])
    canopy(cv, 20, 14, 16, 12, rng, R['leaf'], 6, 5, 8, blossom=[R['pink'][3], R['white'][3], R['yellow'][3]])
    add(name, cv, collide=(32, 14))

# ---------------------------------------------------------------- landmarks
def fountain():
    rng = rng_for('fountain'); W_, H_ = 140, 150
    cv = Cv(W_, H_); wl = Cv(W_, H_)
    s = R['stone']; w = R['water']
    # basin: rounded rect top face + front face
    def rr(c, x, y, ww, hh, r):
        c.rect(x + r, y, ww - 2 * r, hh, c_ := None) if False else None
    def rrect(x, y, ww, hh, r, col, target=cv):
        target.rect(x + r, y, ww - 2 * r, hh, col); target.rect(x, y + r, ww, hh - 2 * r, col)
        for cx_, cy_ in ((x, y), (x + ww - 2 * r, y), (x, y + hh - 2 * r), (x + ww - 2 * r, y + hh - 2 * r)):
            target.ell(cx_, cy_, 2 * r, 2 * r, col)
    # front face (south wall of basin)
    rrect(4, 40, 132, 94, 20, s[0]); rrect(4, 34, 132, 92, 20, s[1])
    # top rim
    rrect(4, 28, 132, 92, 20, s[3]); rrect(6, 30, 128, 88, 19, s[2])
    # carve blocks on rim: fine lines
    for ang in range(0, 360, 12):
        a = math.radians(ang)
    # inner water basin
    rrect(16, 40, 108, 68, 15, s[1]); rrect(17, 42, 106, 65, 14, w[1]); rrect(18, 44, 104, 62, 14, w[2])
    rrect(24, 52, 92, 46, 12, w[2]); rrect(30, 58, 80, 34, 10, w[3])
    # inner wall shadow top
    cv.hl(30, 42, 80, s[0])
    # front face block lines
    for x in range(10, 132, 11): cv.vl(x, 123, 9, s[0])
    cv.hl(6, 122, 128, s[4]); cv.hl(8, 133, 124, s[0])
    # rim blocks
    for x in range(10, 130, 14): cv.vl(x, 29, 3, s[1]); cv.vl(x + 5, 117, 3, s[1])
    for y in range(40, 112, 12): cv.hl(5, y, 3, s[1]); cv.hl(132, y + 4, 3, s[1])
    # pedestal
    cv.ell(48, 64, 44, 22, s[1]); cv.ell(50, 62, 40, 20, s[3]); cv.ell(54, 66, 32, 12, w[2])
    cv.rect(62, 38, 16, 34, s[2]); cv.vl(62, 38, 34, s[3]); cv.vl(77, 38, 34, s[0]); cv.hl(60, 70, 20, s[1])
    # upper bowl
    cv.ell(38, 26, 64, 24, s[1]); cv.ell(38, 22, 64, 24, s[3]); cv.ell(42, 25, 56, 16, w[1]); cv.ell(44, 26, 52, 13, w[2]); cv.hl(48, 28, 40, w[3])
    cv.hl(46, 22, 20, s[4])
    # spire + crystal
    cv.rect(66, 8, 8, 20, s[2]); cv.vl(66, 8, 20, s[3]); cv.vl(73, 8, 20, s[0])
    cv.poly([(70, 0), (77, 8), (70, 18), (63, 8)], R['cyan'][2]); cv.poly([(70, 0), (63, 8), (70, 18)], R['cyan'][3]); cv.px(67, 6, R['cyan'][4]); cv.px(68, 5, R['cyan'][4])
    cv.hl(63, 18, 14, s[0])
    add('fountain', cv, collide=(124, 78), crop=False)
    A['fountain'] = outline(A['fountain'], 0.4)
    # animated water overlay frames (transparent, same canvas)
    frames = []
    for f in range(4):
        o = Cv(W_, H_); r2 = random.Random(f * 7 + 3)
        for k in range(26):
            x = 26 + (k * 29 + f * 9) % 90; y = 62 + (k * 13) % 34
            if abs(x - 70) < 26 and abs(y - 78) < 8: continue
            o.hl(x, y, 3 + k % 3, w[4]); 
            if k % 3 == 0: o.hl(x + 1, y + 1, 2, w[3])
        # ripple rings around pedestal
        for r_, y_ in ((30 + f * 3, 80), ):
            rr_x = r_ + 8
            for ang in range(0, 360, 14):
                a = math.radians(ang + f * 5)
                px_, py_ = 70 + math.cos(a) * rr_x, 78 + math.sin(a) * rr_x * 0.42
                o.px(px_, py_, w[4])
        # falling water from bowl
        for k in range(10):
            x = 42 + k * 6 + (f % 2) * 2; 
            yy = 44 + (k * 5 + f * 6) % 18
            o.vl(x, yy, 4, w[4]); o.px(x, yy + 4, w[3])
        # upper bowl shimmer
        for k in range(6):
            o.px(46 + (k * 9 + f * 4) % 48, 28 + (k * 3 + f) % 8, w[4])
        frames.append(o.im)
    A['fountain_water_frames'] = frames
    META['fountain'] = {'collide': (124, 78)}

def small_fountain():
    rng = rng_for('small_fountain'); cv = Cv(64, 64); s = R['stone']; w = R['water']
    cv.ell(2, 20, 60, 38, s[0]); cv.ell(2, 16, 60, 38, s[3]); cv.ell(6, 20, 52, 28, s[1]); cv.ell(7, 21, 50, 26, w[2]); cv.ell(10, 24, 44, 20, w[3])
    cv.hl(14, 29, 10, w[4]); cv.hl(40, 38, 8, w[4])
    cv.ell(22, 28, 20, 10, s[2]); cv.rect(28, 14, 8, 20, s[2]); cv.vl(28, 14, 20, s[3]); cv.vl(35, 14, 20, s[0])
    cv.ell(20, 8, 24, 10, s[3]); cv.ell(23, 10, 18, 6, w[2]); cv.hl(26, 11, 8, w[4])
    cv.poly([(32, 0), (36, 5), (32, 10), (28, 5)], R['cyan'][3]); cv.px(31, 3, R['cyan'][4])
    add('small_fountain', cv, collide=(52, 26))

def well():
    rng = rng_for('well'); cv = Cv(44, 56); s = R['stone']
    cv.ell(4, 28, 36, 24, s[1]); cv.ell(4, 24, 36, 24, s[3]); cv.ell(9, 28, 26, 14, (24, 40, 56, 255)); cv.ell(11, 30, 22, 10, R['water'][0])
    cv.rect(4, 36, 36, 12, s[2]); cv.ell(4, 42, 36, 10, s[2]); cv.rect(4, 36, 36, 10, s[2])
    for x in range(6, 38, 8): cv.vl(x, 38, 12, s[1])
    cv.hl(6, 44, 32, s[1]); cv.hl(8, 50, 28, s[0])
    cv.ell(4, 24, 36, 24, s[3]); cv.ell(9, 28, 26, 14, (24, 40, 56, 255)); cv.ell(11, 30, 22, 10, R['water'][0])
    for x in (5, 36): cv.rect(x, 8, 3, 30, R['wood'][2]); cv.vl(x, 8, 30, R['wood'][3])
    cv.poly([(2, 12), (22, 0), (42, 12)], R['roof_red'][2]); cv.poly([(2, 12), (22, 0), (22, 12)], R['roof_red'][3]); cv.hl(2, 12, 41, R['roof_red'][0])
    cv.rect(21, 12, 2, 10, R['wood'][1]); cv.rect(19, 21, 6, 5, R['wood'][3]); cv.hl(19, 25, 6, R['wood'][0])
    add('well', cv, collide=(34, 18))

def notice_board(name='notice_board', big=False):
    rng = rng_for(name); w_, h_ = (60, 60) if big else (46, 50)
    cv = Cv(w_, h_)
    for x in (4, w_ - 7): cv.rect(x, 4, 3, h_ - 4, R['dwood'][2]); cv.vl(x, 4, h_ - 4, R['dwood'][3])
    cv.rect(2, 2, w_ - 4, h_ - 18, R['wood'][2]); cv.hl(2, 2, w_ - 4, R['wood'][4]); cv.vl(2, 2, h_ - 18, R['wood'][3]); cv.hl(2, h_ - 17, w_ - 4, R['wood'][0])
    cv.rect(5, 5, w_ - 10, h_ - 24, R['wood'][1])
    for _ in range(7 if big else 5):
        x, y = rng.randint(7, w_ - 18), rng.randint(7, h_ - 28)
        pw, ph = rng.randint(7, 11), rng.randint(8, 12)
        cv.rect(x, y, pw, ph, R['cream'][3]); cv.hl(x, y, pw, R['cream'][4]); cv.hl(x, y + ph - 1, pw, R['cream'][1])
        for k in range(2, ph - 2, 3): cv.hl(x + 1, y + k, pw - 3, R['wood'][1])
        cv.px(x + pw // 2, y, R['red'][2])
    cv.rect(0, h_ - 6, w_, 6, R['dwood'][1]); cv.hl(0, h_ - 6, w_, R['dwood'][3])
    cv.poly([(0, 6), (w_ // 2, -4 + 0), (w_, 6)], R['roof_brown'][2]) if False else None
    cv.rect(0, 0, w_, 4, R['roof_brown'][2]); cv.hl(0, 0, w_, R['roof_brown'][4]); cv.hl(0, 3, w_, R['roof_brown'][0])
    add(name, cv, collide=(w_ - 8, 10))

def sign_post(name='sign_post'):
    cv = Cv(48, 54); w = R['wood']
    cv.rect(21, 6, 5, 46, R['dwood'][2]); cv.vl(21, 6, 46, R['dwood'][3]); cv.vl(25, 6, 46, R['dwood'][0])
    for i, (y, t, left) in enumerate(((4, 'SHOPS', True), (16, 'GATE', False), (28, 'GARDEN', True))):
        tw = text_width(t) + 8
        x = 24 - tw if left else 24
        cv.rect(x, y, tw, 10, w[2]); cv.hl(x, y, tw, w[4]); cv.hl(x, y + 9, tw, w[0]); cv.vl(x, y, 10, w[3])
        if left: cv.poly([(x, y), (x - 5, y + 5), (x, y + 9)], w[2])
        else: cv.poly([(x + tw, y), (x + tw + 5, y + 5), (x + tw, y + 9)], w[2])
        text(cv, x + 4, y + 2, t, R['dwood'][0])
    cv.rect(17, 48, 14, 4, R['stone'][2]); cv.hl(17, 48, 14, R['stone'][4])
    add(name, cv, collide=(10, 6))

def banner_pole(name, cloth):
    cv = Cv(28, 70)
    cv.rect(13, 2, 3, 66, R['iron'][2]); cv.vl(13, 2, 66, R['iron'][3]); cv.circle = None
    cv.rect(4, 4, 21, 3, R['iron'][2]); cv.hl(4, 4, 21, R['iron'][4]); circ(cv, 14, 2, 2, R['gold'][3])
    cv.rect(6, 7, 17, 32, cloth[2]); cv.vl(6, 7, 32, cloth[3]); cv.vl(22, 7, 32, cloth[0])
    cv.poly([(6, 38), (14, 46), (22, 38)], cloth[2]); cv.poly([(6, 38), (14, 46), (14, 38)], cloth[3])
    cv.hl(6, 7, 17, cloth[4])
    for k in range(0, 30, 6): cv.vl(10 + k % 3 * 4, 9 + k, 5, cloth[1])
    # emblem: crescent + star
    g = R['gold']
    cv.ell(10, 14, 10, 10, g[3]); cv.ell(12, 13, 9, 9, cloth[2]); cv.px(18, 18, g[4]); cv.px(17, 19, g[4]); cv.px(19, 17, g[4])
    cv.rect(10, 62, 8, 6, R['stone'][2]); cv.hl(10, 62, 8, R['stone'][4]); cv.hl(10, 67, 8, R['stone'][0])
    add(name, cv, collide=(8, 6))

def cart(name, goods='apple'):
    rng = rng_for(name); cv = Cv(66, 44); w = R['wood']
    cv.rect(0, 20, 14, 3, w[1]); cv.hl(0, 20, 14, w[3])
    box3d(cv, 12, 6, 46, 14, 12, R['dwood'], R['wood'])
    cv.rect(14, 8, 42, 10, R['dwood'][1])
    produce(cv, goods, 15, 4, 40, 12, rng)
    planks(cv, 13, 21, 44, 10, w, rng, pw=3)
    cv.hl(12, 18, 46, w[4]); cv.hl(12, 31, 46, w[0])
    for wx in (20, 46):
        circ(cv, wx, 33, 8, R['dwood'][0]); circ(cv, wx, 33, 7, R['dwood'][2]); circ(cv, wx, 33, 4, R['dwood'][1]); circ(cv, wx, 33, 1, R['iron'][3])
        for a in range(0, 180, 45):
            ar = math.radians(a); cv.line(wx - int(math.cos(ar) * 6), 33 - int(math.sin(ar) * 6), wx + int(math.cos(ar) * 6), 33 + int(math.sin(ar) * 6), R['dwood'][3])
    add(name, cv, collide=(50, 18))

def wagon(name):
    rng = rng_for(name); cv = Cv(110, 62); w = R['wood']
    cv.rect(0, 28, 20, 3, w[1]); cv.hl(0, 28, 20, w[3])
    box3d(cv, 18, 8, 84, 20, 16, R['dwood'], R['wood'])
    cv.rect(20, 10, 80, 16, R['dwood'][1])
    # cargo: barrels + sacks tops
    for bx in (26, 44):
        cv.ell(bx, 8, 16, 10, w[3]); cv.ell(bx + 2, 10, 12, 6, w[2]); cv.hl(bx + 4, 12, 8, w[1])
    for sx in (66, 82):
        cv.ell(sx, 6, 14, 14, R['cream'][2]); cv.ell(sx + 1, 7, 8, 8, R['cream'][3]); cv.hl(sx + 3, 14, 8, R['cream'][1]); cv.rect(sx + 5, 4, 4, 3, R['cream'][1])
    planks(cv, 19, 29, 82, 14, w, rng, pw=3)
    cv.hl(18, 28, 84, w[4]); cv.hl(18, 43, 84, w[0])
    for wx in (32, 88):
        circ(cv, wx, 46, 11, R['dwood'][0]); circ(cv, wx, 46, 10, R['dwood'][2]); circ(cv, wx, 46, 6, R['dwood'][1]); circ(cv, wx, 46, 2, R['iron'][3])
        for a in range(0, 180, 30):
            ar = math.radians(a); cv.line(wx - int(math.cos(ar) * 9), 46 - int(math.sin(ar) * 9), wx + int(math.cos(ar) * 9), 46 + int(math.sin(ar) * 9), R['dwood'][3])
    add(name, cv, collide=(88, 24))

# ---------------------------------------------------------------- stalls
STALLS = {
 'fruit': dict(c1='red', c2='cream', goods=['apple', 'orange', 'pear'], icon='apple'),
 'veg': dict(c1='green', c2='cream', goods=['cabbage', 'carrot', 'tomato'], icon='leaf'),
 'bread': dict(c1='cream', c2='warm', goods=['bread', 'bread', 'bread'], icon='bread'),
 'potion': dict(c1='blue', c2='violet', goods=['bottle', 'bottle', 'bottle'], icon='potion'),
 'food': dict(c1='red', c2='cream', goods=['fish', 'bread', 'tomato'], icon='coin'),
 'herb': dict(c1='green', c2='green', goods=['herb', 'herb', 'herb'], icon='leaf'),
 'material': dict(c1='warm', c2='red', goods=['ore', 'wood', 'fabric'], icon='ore'),
 'general': dict(c1='red', c2='cream', goods=['fabric', 'bottle', 'bread'], icon='coin'),
}

def awning(cv, x, y, w, h, c1, c2, kind):
    for i in range(w):
        stripe = (i // 6) % 2 == 0
        c = R[c1] if stripe else R[c2]
        for j in range(h):
            shade = 4 if j < 3 else (3 if j < h * 0.45 else (2 if j < h * 0.8 else 1))
            if kind == 'checker': c = R[c1] if ((i // 6) + (j // 6)) % 2 == 0 else R[c2]
            cv.px(x + i, y + j, c[shade])
    cv.hl(x, y, w, R[c1][4]); cv.vl(x, y, h, R[c1][3]); cv.vl(x + w - 1, y, h, R[c1][0])
    # valance scallops
    for i in range(0, w, 6):
        c = R[c1] if (i // 6) % 2 == 0 else R[c2]
        cv.rect(x + i, y + h, 6, 4, c[2]); cv.ell(x + i, y + h + 2, 6, 5, c[2]); cv.hl(x + i, y + h, 6, c[3]); cv.px(x + i + 5, y + h + 3, c[0]); cv.px(x + i + 2, y + h + 5, c[1])

def stall(name, kind, w=96, big=False, awn='stripe'):
    sp = STALLS[kind]; rng = rng_for(name)
    # BACK sprite (canopy + posts + back wall + shelves)  height 70
    bk = Cv(w, 70)
    # back wall under canopy
    bk.rect(4, 32, w - 8, 36, R['dwood'][1]); planks(bk, 4, 32, w - 8, 36, R['dwood'], rng, vertical=True, pw=6)
    # shelves with goods
    for sy in (44, 56):
        bk.rect(6, sy + 6, w - 12, 3, R['wood'][2]); bk.hl(6, sy + 6, w - 12, R['wood'][4]); bk.hl(6, sy + 8, w - 12, R['wood'][0])
        produce(bk, rng.choice(sp['goods']), 8, sy - 2, w - 16, 8, rng)
    # posts
    for px_ in (1, w - 5):
        bk.rect(px_, 24, 4, 44, R['wood'][2]); bk.vl(px_, 24, 44, R['wood'][3]); bk.vl(px_ + 3, 24, 44, R['wood'][0])
    awning(bk, 0, 0, w, 28, sp['c1'], sp['c2'], awn)
    # hanging sign under valance
    sx = w // 2 - 11
    bk.rect(sx, 36, 22, 14, R['wood'][2]); bk.hl(sx, 36, 22, R['wood'][4]); bk.hl(sx, 49, 22, R['wood'][0]); bk.vl(sx, 36, 14, R['wood'][3])
    bk.vl(sx + 3, 32, 4, R['iron'][2]); bk.vl(sx + 18, 32, 4, R['iron'][2])
    icon(bk, sp['icon'], sx + 5, 37, R[sp['c1']][4], R[sp['c1']][1])
    add(name + '_back', bk, collide=None, crop=False)
    # COUNTER sprite
    ct = Cv(w, 30)
    ct.rect(2, 0, w - 4, 9, R['wood'][3]); ct.hl(2, 0, w - 4, R['wood'][4]); ct.vl(2, 0, 9, R['wood'][4]); ct.hl(2, 8, w - 4, R['wood'][1])
    for gx in range(6, w - 6, 9): ct.hl(gx, 3 + (gx % 3), 5, R['wood'][2])
    # goods on counter (two rows of crates/baskets)
    gx = 6
    while gx < w - 22:
        kind_g = rng.choice(sp['goods'])
        ct.rect(gx, 1, 16, 8, R['wood'][2]); ct.hl(gx, 1, 16, R['wood'][4]); ct.hl(gx, 8, 16, R['wood'][0])
        produce(ct, kind_g, gx + 1, -4 if False else 0, 14, 9, rng)
        gx += 18 + rng.randint(0, 3)
    ct.rect(2, 9, w - 4, 15, R['wood'][2]); ct.hl(2, 9, w - 4, R['wood'][3]); ct.vl(2, 9, 15, R['wood'][3]); ct.vl(w - 3, 9, 15, R['wood'][0]); ct.hl(2, 23, w - 4, R['wood'][0])
    for px_ in range(4, w - 4, 16):
        ct.rect(px_, 11, 12, 11, R['wood'][1]); ct.hl(px_, 11, 12, R['wood'][0]); ct.hl(px_, 21, 12, R['wood'][3]); ct.vl(px_, 11, 11, R['wood'][0]); ct.vl(px_ + 11, 11, 11, R['wood'][3])
    # cloth skirt accent
    ct.rect(w // 2 - 14, 11, 28, 11, R[sp['c1']][2]); ct.hl(w // 2 - 14, 11, 28, R[sp['c1']][4]); ct.vl(w // 2 - 14, 11, 11, R[sp['c1']][3]); ct.vl(w // 2 + 13, 11, 11, R[sp['c1']][0])
    icon(ct, sp['icon'], w // 2 - 6, 11, R['gold'][4], R['gold'][1])
    ct.rect(0, 24, 4, 5, R['wood'][1]); ct.rect(w - 4, 24, 4, 5, R['wood'][1]); ct.hl(0, 28, 4, R['wood'][0]); ct.hl(w - 4, 28, 4, R['wood'][0])
    add(name + '_counter', ct, collide=(w - 2, 14), crop=False)

def umbrella(name, c1, c2):
    rng = rng_for(name); cv = Cv(76, 90)
    # table
    cv.ell(22, 62, 32, 14, R['wood'][0]); cv.ell(22, 58, 32, 14, R['wood'][3]); cv.ell(25, 60, 26, 9, R['wood'][2]); cv.hl(28, 62, 16, R['wood'][4])
    cv.rect(35, 70, 6, 14, R['dwood'][2]); cv.rect(28, 82, 20, 4, R['dwood'][1]); cv.hl(28, 82, 20, R['dwood'][3])
    # pole
    cv.rect(37, 16, 3, 50, R['iron'][2]); cv.vl(37, 16, 50, R['iron'][3])
    # canopy: 8 wedges
    cx, cy, rx, ry = 38, 20, 36, 18
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            dx, dy = (x - cx) / rx, (y - cy) / ry
            d = dx * dx + dy * dy
            if d <= 1:
                a = (math.atan2(dy, dx) + math.pi) / (2 * math.pi) * 8
                col = R[c1] if int(a) % 2 == 0 else R[c2]
                sh = 4 if d < 0.08 else (3 if (dx + dy) < -0.3 else (1 if (dx + dy) > 0.7 else 2))
                cv.px(x, y, col[sh])
    for i in range(8):
        a = i / 8 * 2 * math.pi
        cv.line(cx, cy, int(cx + math.cos(a) * rx * 0.95), int(cy + math.sin(a) * ry * 0.95), R[c1][1] if i % 2 else R[c2][1])
    cv.px(cx, cy - 1, R['gold'][4]); cv.px(cx, cy, R['gold'][3])
    for i in range(0, 360, 45):
        a = math.radians(i); cv.px(int(cx + math.cos(a) * rx), int(cy + math.sin(a) * ry) + 2, R[c1][1])
    add(name, cv, collide=(34, 12))

def table(name, round_=True, cloth=None):
    rng = rng_for(name); cv = Cv(40, 34)
    if round_:
        cv.rect(17, 20, 6, 10, R['dwood'][2]); cv.ell(10, 28, 20, 5, R['dwood'][1])
        cv.ell(2, 6, 36, 18, R['wood'][0]); cv.ell(2, 3, 36, 18, (R[cloth][2] if cloth else R['wood'][3])); cv.ell(5, 5, 30, 12, (R[cloth][3] if cloth else R['wood'][2])); cv.hl(8, 6, 14, (R[cloth][4] if cloth else R['wood'][4]))
        cv.rect(10, 8, 5, 4, R['cream'][3]); cv.px(11, 9, R['red'][3]); cv.rect(24, 7, 4, 5, R['white'][2]); cv.px(25, 8, R['cyan'][3])
    else:
        box3d(cv, 2, 4, 36, 14, 6, R['wood'], R['dwood'])
        planks(cv, 3, 5, 34, 12, R['wood'], rng, pw=4)
        for lx in (4, 32): cv.rect(lx, 24, 4, 8, R['dwood'][2]); cv.hl(lx, 31, 4, R['dwood'][0])
    add(name, cv, collide=(30, 12))

def chair(name):
    cv = Cv(20, 28)
    cv.rect(3, 2, 14, 3, R['wood'][3]); cv.hl(3, 2, 14, R['wood'][4]); cv.rect(3, 5, 14, 6, R['wood'][1]); cv.vl(5, 5, 6, R['wood'][0]); cv.vl(10, 5, 6, R['wood'][0]); cv.vl(14, 5, 6, R['wood'][0])
    cv.rect(2, 12, 16, 6, R['wood'][3]); cv.hl(2, 12, 16, R['wood'][4]); cv.rect(2, 18, 16, 3, R['wood'][1]); cv.hl(2, 20, 16, R['wood'][0])
    for lx in (3, 14): cv.rect(lx, 21, 3, 5, R['dwood'][2]); cv.hl(lx, 25, 3, R['dwood'][0])
    add(name, cv, collide=(14, 8))

def shop_counter(name, w=64, c='red', ic='coin'):
    rng = rng_for(name); cv = Cv(w, 30)
    cv.rect(0, 0, w, 9, R['wood'][3]); cv.hl(0, 0, w, R['wood'][4]); cv.vl(0, 0, 9, R['wood'][4]); cv.hl(0, 8, w, R['wood'][1])
    for gx in range(4, w - 4, 9): cv.hl(gx, 3 + (gx % 3), 5, R['wood'][2])
    cv.rect(2, 2, 8, 6, R['cream'][3]); cv.hl(2, 2, 8, R['cream'][4]); cv.px(5, 4, R['red'][2]); cv.hl(3, 5, 5, R['wood'][1])
    cv.rect(w - 14, 3, 5, 5, R['gold'][3]); cv.px(w - 13, 4, R['gold'][4]); cv.rect(w - 9, 4, 4, 4, R['gold'][2])
    cv.rect(0, 9, w, 16, R['wood'][2]); cv.hl(0, 9, w, R['wood'][3]); cv.vl(0, 9, 16, R['wood'][3]); cv.vl(w - 1, 9, 16, R['wood'][0]); cv.hl(0, 24, w, R['wood'][0])
    for px_ in range(3, w - 3, 16):
        cv.rect(px_, 11, 12, 12, R['wood'][1]); cv.hl(px_, 11, 12, R['wood'][0]); cv.hl(px_, 22, 12, R['wood'][3]); cv.vl(px_, 11, 12, R['wood'][0]); cv.vl(px_ + 11, 11, 12, R['wood'][3])
    cv.rect(w // 2 - 11, 11, 22, 12, R[c][2]); cv.hl(w // 2 - 11, 11, 22, R[c][4]); cv.vl(w // 2 - 11, 11, 12, R[c][3]); cv.vl(w // 2 + 10, 11, 12, R[c][0])
    icon(cv, ic, w // 2 - 6, 11, R['gold'][4], R['gold'][1])
    cv.rect(0, 25, 4, 4, R['wood'][1]); cv.rect(w - 4, 25, 4, 4, R['wood'][1])
    add(name, cv, collide=(w - 2, 14))

def display_case(name, kind='gem', w=48):
    rng = rng_for(name); cv = Cv(w, 38)
    cv.rect(0, 14, w, 22, R['dwood'][2]); cv.hl(0, 14, w, R['dwood'][3]); cv.vl(0, 14, 22, R['dwood'][3]); cv.vl(w - 1, 14, 22, R['dwood'][0]); cv.hl(0, 35, w, R['dwood'][0])
    cv.rect(3, 22, w - 6, 11, R['dwood'][1]); icon(cv, 'gem' if kind != 'relic' else 'key', w // 2 - 6, 21, R['gold'][3], R['gold'][1])
    cv.rect(2, 2, w - 4, 14, (150, 200, 210, 200)); cv.rect(3, 3, w - 6, 12, (190, 232, 238, 170)); cv.hl(2, 2, w - 4, R['white'][4]); cv.vl(2, 2, 14, R['white'][4])
    for i in range(3 if w < 60 else 4):
        x = 7 + i * ((w - 14) // (2 if w < 60 else 3))
        col = [R['cyan'], R['red'], R['violet'], R['gold']][(i + len(name)) % 4] if kind == 'gem' else [R['gold'], R['cyan'], R['gold'], R['violet']][i % 4]
        if kind == 'relic':
            cv.rect(x, 7, 5, 6, col[2]); cv.rect(x + 1, 5, 3, 3, col[3]); cv.px(x + 1, 6, col[4]); cv.hl(x - 1, 13, 7, R['dwood'][0])
        else:
            cv.poly([(x, 9), (x + 2, 5), (x + 5, 5), (x + 7, 9), (x + 3, 13)], col[2]); cv.poly([(x, 9), (x + 2, 5), (x + 3, 9)], col[3]); cv.px(x + 2, 6, col[4])
    cv.hl(2, 15, w - 4, R['iron'][3]); cv.vl(w // 2, 2, 14, (210, 232, 236, 200))
    add(name, cv, collide=(w - 4, 14))

def weapon_rack(name, kind='sword', w=52):
    rng = rng_for(name); cv = Cv(w, 44)
    cv.rect(0, 30, w, 10, R['wood'][2]); cv.hl(0, 30, w, R['wood'][4]); cv.hl(0, 39, w, R['wood'][0]); cv.vl(0, 30, 10, R['wood'][3])
    for x in (3, w - 6): cv.rect(x, 6, 3, 34, R['dwood'][2]); cv.vl(x, 6, 34, R['dwood'][3])
    cv.rect(2, 8, w - 4, 3, R['dwood'][2]); cv.hl(2, 8, w - 4, R['dwood'][4]); cv.rect(2, 18, w - 4, 3, R['dwood'][2])
    n = (w - 12) // 7
    for i in range(n):
        x = 8 + i * 7
        if kind == 'spear':
            cv.vl(x, 4, 28, R['wood'][3]); cv.vl(x + 1, 4, 28, R['wood'][1]); cv.poly([(x, 0), (x + 3, 6), (x - 1, 6)], R['iron'][4]); cv.px(x, 3, R['iron'][4])
        elif kind == 'bow':
            for k in range(26):
                off = int(4 * math.sin(k / 26 * math.pi)); cv.px(x + off, 4 + k, R['wood'][3]); cv.px(x, 4 + k, R['cream'][3] if k % 2 == 0 else R['cream'][2])
        elif kind == 'shield':
            cv = cv
            circ(cv, x + 2, 24, 5, [R['red'], R['blue'], R['green']][i % 3][2]); circ(cv, x + 2, 24, 2, R['iron'][3]); cv.px(x, 21, R['white'][4])
        else:
            cv.rect(x, 6, 2, 18, R['iron'][4]); cv.vl(x, 6, 18, R['white'][4]); cv.vl(x + 1, 6, 18, R['iron'][2]); cv.px(x, 5, R['white'][4]); cv.rect(x - 2, 24, 6, 2, R['gold'][2]); cv.rect(x, 26, 2, 5, R['dwood'][3]); cv.px(x, 31, R['gold'][3])
    add(name, cv, collide=(w - 2, 12))

def mannequin(name, c='iron'):
    cv = Cv(26, 56); m = R[c]
    cv.rect(11, 38, 4, 14, R['dwood'][2]); cv.rect(5, 50, 16, 4, R['dwood'][1]); cv.hl(5, 50, 16, R['dwood'][3])
    cv.rect(7, 12, 12, 20, m[2]); cv.hl(7, 12, 12, m[4]); cv.vl(7, 12, 20, m[3]); cv.vl(18, 12, 20, m[0]); cv.hl(7, 31, 12, m[0])
    cv.rect(10, 16, 6, 10, m[3]); cv.vl(13, 14, 14, m[1]); cv.rect(8, 28, 10, 8, R['red'][2]); cv.hl(8, 28, 10, R['red'][3]); cv.hl(8, 35, 10, R['red'][0])
    circ(cv, 4, 14, 4, m[3]); circ(cv, 22, 14, 4, m[2]); cv.px(3, 12, m[4])
    cv.rect(9, 2, 8, 9, m[3]); cv.rect(10, 5, 6, 2, (30, 30, 40, 255)); cv.hl(9, 2, 8, m[4]); cv.poly([(13, -3 + 4), (11, 2), (15, 2)], R['red'][3])
    cv.rect(11, 10, 4, 3, m[1])
    add(name, cv, collide=(16, 8))

def anvil(name='anvil'):
    cv = Cv(34, 36)
    cv.rect(6, 22, 22, 12, R['wood'][2]); cv.ell(6, 29, 22, 6, R['wood'][1]); cv.rect(6, 22, 22, 9, R['wood'][2]); cv.vl(8, 22, 10, R['wood'][3]); cv.hl(6, 22, 22, R['wood'][4]); cv.vl(26, 22, 10, R['wood'][0])
    i = R['iron']
    cv.rect(4, 12, 26, 8, i[2]); cv.hl(4, 12, 26, i[4]); cv.poly([(0, 14), (6, 12), (6, 19)], i[3]); cv.rect(10, 20, 14, 4, i[1]); cv.hl(10, 20, 14, i[2]); cv.vl(29, 12, 8, i[0])
    cv.px(14, 12, (255, 200, 120, 255)); cv.px(15, 12, (255, 220, 160, 255))
    cv.rect(26, 6, 2, 8, R['dwood'][2]); cv.rect(24, 4, 6, 4, i[3]); cv.hl(24, 4, 6, i[4])
    add(name, cv, collide=(26, 12))

def furnace(name='furnace'):
    rng = rng_for(name); cv = Cv(64, 76); s = R['stone']
    cv.rect(18, 0, 18, 24, s[1]); stone_blocks(cv, 18, 0, 18, 24, R['stone'], rng, (6, 9), 5); cv.rect(14, 22, 26, 4, s[0])
    cv.rect(4, 22, 56, 50, s[2]); stone_blocks(cv, 4, 22, 56, 50, R['stone'], rng, (9, 13), 7)
    cv.rect(4, 22, 56, 4, s[4]); cv.hl(4, 22, 56, s[4])
    # mouth
    cv.rect(16, 42, 32, 26, (30, 22, 20, 255)); cv.rect(14, 40, 36, 3, s[0]); cv.vl(14, 40, 28, s[0]); cv.vl(49, 40, 28, s[0])
    cv.rect(18, 50, 28, 16, (210, 90, 36, 255)); cv.rect(22, 54, 20, 12, (246, 150, 56, 255)); cv.rect(27, 58, 10, 8, (255, 214, 120, 255)); cv.rect(30, 60, 4, 4, (255, 246, 200, 255))
    for k in range(6): cv.px(20 + k * 5, 50 + (k % 2), (160, 60, 30, 255))
    cv.rect(14, 66, 36, 3, i := R['iron'][1]); 
    cv.hl(4, 71, 56, s[0])
    # bellows on side
    cv.rect(52, 48, 10, 14, R['wood'][2]); cv.hl(52, 48, 10, R['wood'][4]); cv.rect(54, 50, 6, 8, R['dwood'][1])
    add(name, cv, collide=(54, 22))

def tool_rack(name='tool_rack'):
    cv = Cv(44, 46)
    cv.rect(0, 4, 44, 32, R['dwood'][2]); cv.hl(0, 4, 44, R['dwood'][4]); cv.vl(0, 4, 32, R['dwood'][3]); cv.vl(43, 4, 32, R['dwood'][0])
    i = R['iron']
    cv.rect(6, 8, 3, 18, R['wood'][3]); cv.rect(3, 6, 10, 6, i[3]); cv.hl(3, 6, 10, i[4]); cv.px(12, 8, i[4])
    cv.rect(18, 8, 2, 22, i[3]); cv.rect(16, 6, 6, 3, i[2]); cv.rect(16, 28, 2, 4, i[2]); cv.rect(20, 28, 2, 4, i[2])
    cv.rect(28, 8, 3, 20, R['wood'][3]); cv.poly([(26, 6), (34, 6), (34, 12), (26, 10)], i[3]); cv.px(27, 6, i[4])
    cv.rect(36, 10, 3, 18, R['wood'][2]); cv.rect(34, 8, 7, 5, i[2]); cv.hl(34, 8, 7, i[4])
    cv.rect(0, 36, 44, 4, R['wood'][2]); cv.hl(0, 36, 44, R['wood'][4]); cv.hl(0, 39, 44, R['wood'][0])
    add(name, cv, collide=(40, 10))

def trough(name='trough'):
    cv = Cv(44, 24)
    box3d(cv, 1, 3, 42, 10, 8, R['wood'], R['wood'])
    cv.rect(4, 5, 36, 6, R['water'][1]); cv.hl(5, 6, 14, R['water'][3]); cv.hl(24, 8, 10, R['water'][3])
    cv.rect(4, 14, 36, 6, R['wood'][1]); cv.vl(12, 14, 6, R['wood'][0]); cv.vl(24, 14, 6, R['wood'][0]); cv.vl(34, 14, 6, R['wood'][0])
    add(name, cv, collide=(40, 12))

def crystal(name, c):
    cv = Cv(22, 34); m = R[c]
    cv.poly([(11, 0), (18, 12), (11, 26), (4, 12)], m[2]); cv.poly([(11, 0), (4, 12), (11, 26)], m[3]); cv.poly([(11, 0), (11, 26), (18, 12)], m[1])
    cv.px(8, 8, m[4]); cv.px(9, 6, m[4]); cv.px(8, 9, m[4]); cv.hl(8, 14, 6, m[4]); cv.vl(11, 4, 20, m[0])
    add(name, cv, collide=None)

def pedestal(name, c='cyan'):
    cv = Cv(30, 52); s = R['stone']; m = R[c]
    cv.rect(3, 40, 24, 10, s[2]); cv.hl(3, 40, 24, s[4]); cv.hl(3, 49, 24, s[0]); cv.vl(26, 40, 10, s[1])
    cv.rect(7, 18, 16, 24, s[3]); cv.vl(7, 18, 24, s[4]); cv.vl(22, 18, 24, s[1]); cv.hl(7, 18, 16, s[4]); cv.rect(9, 24, 12, 2, s[1]); cv.rect(9, 32, 12, 2, s[1])
    cv.rect(4, 14, 22, 5, s[2]); cv.hl(4, 14, 22, s[4]); cv.hl(4, 18, 22, s[0])
    cv.poly([(15, 0), (21, 8), (15, 15), (9, 8)], m[2]); cv.poly([(15, 0), (9, 8), (15, 15)], m[3]); cv.px(12, 6, m[4]); cv.px(13, 4, m[4])
    add(name, cv, collide=(22, 10))

def shelf_books(name, w=52):
    rng = rng_for(name); cv = Cv(w, 46)
    cv.rect(0, 0, w, 44, R['dwood'][1]); cv.hl(0, 0, w, R['dwood'][3]); cv.vl(0, 0, 44, R['dwood'][3]); cv.vl(w - 1, 0, 44, R['dwood'][0])
    for sy in (2, 16, 30):
        cv.rect(2, sy + 11, w - 4, 3, R['wood'][2]); cv.hl(2, sy + 11, w - 4, R['wood'][4]); cv.rect(2, sy, w - 4, 11, R['dwood'][0])
        x = 3
        while x < w - 7:
            bw = rng.randint(3, 5); bh = rng.randint(7, 11)
            c = rng.choice([R['red'], R['green'], R['blue'], R['violet'], R['cream'], R['gold']])
            cv.rect(x, sy + 11 - bh, bw, bh, c[2]); cv.vl(x, sy + 11 - bh, bh, c[3]); cv.vl(x + bw - 1, sy + 11 - bh, bh, c[0]); cv.hl(x, sy + 13 - bh, bw, R['gold'][2])
            x += bw + 0
    add(name, cv, collide=(w - 2, 14))

def platform(name, w=96, h=56, c='stone'):
    rng = rng_for(name); cv = Cv(w, h); r = R[c]
    cv.rect(0, 0, w, h - 14, r[3]); cv.rect(0, h - 14, w, 14, r[1])
    stone_blocks(cv, 1, 1, w - 2, h - 16, R[c], rng, (10, 14), 8)
    stone_blocks(cv, 1, h - 13, w - 2, 12, R['stone'], rng, (9, 12), 6)
    for x in range(1, w - 1): cv.px(x, h - 14, R[c][4] if x % 2 == 0 else R[c][3])
    g = R['gold']
    cv.rect(6, 6, w - 12, 2, g[2]); cv.rect(6, h - 22, w - 12, 2, g[2]); cv.rect(6, 6, 2, h - 26, g[2]); cv.rect(w - 8, 6, 2, h - 26, g[2])
    cv.hl(6, 6, w - 12, g[3])
    if c == 'plat':
        cv.rect(12, 12, w - 24, h - 36, R['green'][1]); cv.rect(14, 14, w - 28, h - 40, R['green'][2]); cv.hl(14, 14, w - 28, R['green'][3])
        for xx_ in range(18, w - 18, 10): cv.rect(xx_, 14 + (h - 40) // 2 - 1, 5, 3, g[3])
    add(name, cv, collide=(w - 4, 16))

def reg_desk(name='reg_desk'):
    rng = rng_for(name); cv = Cv(88, 46)
    cv.rect(0, 14, 88, 12, R['wood'][3]); cv.hl(0, 14, 88, R['wood'][4]); cv.vl(0, 14, 12, R['wood'][4]); cv.hl(0, 25, 88, R['wood'][1])
    cv.rect(0, 26, 88, 16, R['dwood'][2]); cv.hl(0, 26, 88, R['dwood'][3]); cv.vl(0, 26, 16, R['dwood'][3]); cv.vl(87, 26, 16, R['dwood'][0]); cv.hl(0, 41, 88, R['dwood'][0])
    for px_ in range(4, 84, 14): cv.rect(px_, 29, 10, 10, R['dwood'][1]); cv.hl(px_, 29, 10, R['dwood'][0]); cv.hl(px_, 38, 10, R['dwood'][3])
    cv.rect(34, 28, 20, 11, R['green'][2]); cv.hl(34, 28, 20, R['green'][4]); icon(cv, 'scroll', 42, 28, R['gold'][4], R['gold'][1])
    cv.rect(8, 8, 18, 10, R['cream'][3]); cv.hl(8, 8, 18, R['cream'][4]); cv.hl(8, 17, 18, R['cream'][1]); [cv.hl(10, 10 + k * 3, 12, R['wood'][1]) for k in range(3)]
    cv.rect(60, 8, 3, 8, R['white'][3]); cv.px(61, 7, R['white'][4]); cv.px(60, 6, R['red'][3]); cv.rect(68, 10, 8, 5, R['gold'][3]); cv.px(70, 11, R['gold'][4])
    add(name, cv, collide=(86, 24))

def auction_board(name='auction_board'):
    rng = rng_for(name); cv = Cv(80, 72)
    for x in (6, 70): cv.rect(x, 8, 4, 62, R['dwood'][2]); cv.vl(x, 8, 62, R['dwood'][3])
    cv.rect(2, 4, 76, 46, R['wood'][2]); cv.hl(2, 4, 76, R['wood'][4]); cv.vl(2, 4, 46, R['wood'][3]); cv.hl(2, 49, 76, R['wood'][0]); cv.vl(77, 4, 46, R['wood'][0])
    cv.rect(6, 8, 68, 38, R['dwood'][0]); cv.rect(7, 9, 66, 36, R['green'][1]); cv.hl(7, 9, 66, R['green'][2])
    text(cv, 12, 11, 'AUCTION', R['gold'][4]); icon(cv, 'gavel', 56, 10, R['gold'][3], R['gold'][1])
    for k in range(4):
        cv.hl(10, 20 + k * 6, 30 + rng.randint(0, 14), R['cream'][3]); cv.rect(54, 21 + k * 6, 14, 3, R['gold'][2] if k % 2 == 0 else R['cyan'][2])
    cv.rect(0, 0, 80, 5, R['roof_red'][2]); cv.hl(0, 0, 80, R['roof_red'][4]); cv.hl(0, 4, 80, R['roof_red'][0])
    cv.rect(0, 62, 80, 8, R['stone'][2]); cv.hl(0, 62, 80, R['stone'][4]); cv.hl(0, 69, 80, R['stone'][0])
    add(name, cv, collide=(74, 12))

def guard_post(name='guard_post'):
    rng = rng_for(name); cv = Cv(52, 70)
    cv.rect(4, 38, 44, 30, R['stone'][2]); stone_blocks(cv, 4, 38, 44, 30, R['stone'], rng, (9, 12), 6); cv.hl(4, 38, 44, R['stone'][4])
    cv.rect(18, 46, 16, 22, R['dwood'][1]); cv.rect(19, 47, 14, 20, R['dwood'][2]); cv.vl(26, 47, 20, R['dwood'][0]); cv.hl(18, 45, 16, R['stone'][0])
    cv.rect(8, 44, 8, 8, R['dwood'][0]); cv.rect(36, 44, 8, 8, R['dwood'][0]); cv.rect(9, 45, 6, 6, R['cyan'][1]); cv.rect(37, 45, 6, 6, R['cyan'][1]); cv.px(10, 46, R['cyan'][4]); cv.px(38, 46, R['cyan'][4])
    shingles(cv, 0, 4, 52, 26, R['roof_slate'], rng, 7, 5)
    cv.rect(0, 30, 52, 4, R['roof_slate'][0]); cv.hl(0, 4, 52, R['roof_slate'][4])
    cv.rect(24, 0, 4, 6, R['iron'][2]); cv.poly([(28, 0), (40, 4), (28, 8)], R['red'][2]); cv.hl(28, 3, 10, R['red'][3])
    cv.rect(4, 34, 44, 4, R['stone'][1])
    add(name, cv, collide=(44, 22))

# ---------------------------------------------------------------- decals
def decal_puddle(name, w, h):
    rng = rng_for(name); cv = Cv(w, h)
    cv.ell(0, 1, w, h - 1, R['water'][1]); cv.ell(1, 1, w - 2, h - 3, R['water'][2]); cv.hl(3, 2, w // 3, R['water'][4]); cv.hl(w // 2, h - 4, w // 4, R['water'][3])
    cv.px(w - 4, 3, R['water'][4])
    A[name] = bbox_crop(cv.im); META[name] = {'collide': None}

def decal_leaves(name):
    rng = rng_for(name); cv = Cv(30, 18)
    for _ in range(9):
        x, y = rng.randrange(2, 27), rng.randrange(2, 15); c = rng.choice([R['orange'][2], R['yellow'][2], R['leaf'][2], R['dirt'][3]])
        cv.px(x, y, c); cv.px(x + 1, y, c); cv.px(x + 1, y + 1, shade := R['dirt'][1])
    A[name] = bbox_crop(cv.im); META[name] = {'collide': None}

def decal_stones(name):
    rng = rng_for(name); cv = Cv(26, 14)
    for _ in range(6):
        x, y = rng.randrange(1, 22), rng.randrange(1, 10)
        cv.rect(x, y, 3, 2, R['stone'][3]); cv.px(x, y, R['stone'][4]); cv.hl(x, y + 2, 3, R['stone'][0])
    A[name] = bbox_crop(cv.im); META[name] = {'collide': None}

def decal_crack(name):
    rng = rng_for(name); cv = Cv(34, 16); x, y = 2, 8
    while x < 32:
        cv.px(x, y, R['stone'][0]); cv.px(x, y + 1, R['stone'][1]); x += 1; y += rng.choice([-1, 0, 0, 1]); y = max(2, min(13, y))
    A[name] = bbox_crop(cv.im); META[name] = {'collide': None}

def decal_rug(name, c1, c2, w=80, h=48):
    cv = Cv(w, h)
    cv.rect(0, 0, w, h, R[c1][2]); cv.rect(0, 0, w, h, R[c1][2])
    cv.rect(0, 0, w, 2, R[c1][4]); cv.rect(0, h - 2, w, 2, R[c1][0]); cv.rect(4, 4, w - 8, h - 8, R[c2][2]); cv.rect(7, 7, w - 14, h - 14, R[c1][1])
    for x in range(10, w - 10, 8):
        cv.rect(x, h // 2 - 2, 4, 4, R['gold'][3]); cv.px(x + 1, h // 2 - 1, R['gold'][4])
    for x in range(0, w, 3): cv.px(x, 0, R['cream'][3]); cv.px(x, h - 1, R['cream'][2])
    A[name] = cv.im; META[name] = {'collide': None}

def decal_medallion():
    S = 320; cv = Cv(S, S); c = S / 2
    g = R['gold']; s = R['stone']; sd = R['sand']; gr = R['green']
    for y in range(S):
        for x in range(S):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            d = math.hypot(dx, dy)
            if d > 156: continue
            a = math.atan2(dy, dx)
            col = None
            if d < 78: col = None
            elif d < 82: col = g[2]
            elif d < 84: col = g[0]
            elif d < 104:
                col = sd[2] if int((a + math.pi) / (2 * math.pi) * 24) % 2 == 0 else sd[1]
                if d < 86: col = g[1]
            elif d < 106: col = g[2]
            elif d < 112: col = s[3] if int((a + math.pi) / (2 * math.pi) * 48) % 2 == 0 else s[2]
            elif d < 114: col = g[1]
            elif d < 130:
                col = gr[1] if int((a + math.pi) / (2 * math.pi) * 16) % 2 == 0 else gr[2]
                if d < 116: col = g[2]
            elif d < 133: col = g[2]
            elif d < 135: col = g[0]
            elif d < 152:
                # outer ring of stone triangles
                k = int((a + math.pi) / (2 * math.pi) * 32)
                t = ((a + math.pi) / (2 * math.pi) * 32) % 1
                col = sd[3] if (d - 135) / 17 < (1 - abs(t - 0.5) * 2) else s[1]
            elif d < 156: col = s[0]
            if col: cv.px(x, y, col)
    # radial rays between fountain and ring
    for i in range(16):
        a = i / 16 * 2 * math.pi
        for r_ in range(86, 100):
            cv.px(int(c + math.cos(a) * r_), int(c + math.sin(a) * r_), g[3])
    # compass stars
    for i in range(4):
        a = i * math.pi / 2
        px_, py_ = int(c + math.cos(a) * 123), int(c + math.sin(a) * 123)
        cv.poly([(px_, py_ - 6), (px_ + 3, py_), (px_, py_ + 6), (px_ - 3, py_)], g[4]); cv.poly([(px_ - 6, py_), (px_, py_ - 3), (px_ + 6, py_), (px_, py_ + 3)], g[3])
    A['plaza_medallion'] = cv.im; META['plaza_medallion'] = {'collide': None}

def build_all():
    for i in range(2): crate(f'crate_{i}', i)
    crate('crate_fruit', 0, 'apple'); crate('crate_veg', 0, 'cabbage'); crate('crate_ore', 1, 'ore')
    barrel('barrel_a'); barrel('barrel_b', R['gold'])
    basket('basket_apple', 'apple'); basket('basket_orange', 'orange'); basket('basket_herb', 'herb'); basket('basket_bread', 'bread')
    sack('sack_cream'); sack('sack_brown', R['warm'])
    bench('bench_wood'); bench('bench_stone', True)
    lantern_post('lantern_post'); lantern_ground('lantern_ground')
    tree('tree_a', 72, 84, R['leaf'], 14, 8, 13, (12, 18))
    tree('tree_b', 52, 66, ramp((98, 148, 70)), 9, 7, 10, (9, 14))
    tree('tree_c', 104, 112, ramp((70, 120, 64)), 22, 10, 16, (16, 22))
    tree('tree_d', 60, 72, ramp((104, 150, 84)), 10, 7, 11, (10, 16), blossom=[R['pink'][3], R['pink'][4], R['white'][4]])
    bush('bush_a'); bush('bush_flower', 32, 24, flowers=[R['pink'][3], R['white'][4], R['yellow'][3]])
    hedge('hedge_a', 32, 24); hedge('hedge_b', 64, 24)
    flowerbed('flowerbed_a', [R['red'], R['yellow'], R['white']]); flowerbed('flowerbed_b', [R['violet'], R['pink'], R['white']], 96, 36)
    flowerbed('flowerbed_c', [R['orange'], R['yellow'], R['red']], 64, 36)
    potted('potted_a'); potted('potted_flower', 'flower'); planter('planter_a')
    fountain(); small_fountain(); well(); notice_board('notice_board'); notice_board('market_board', True); sign_post(); auction_board()
    banner_pole('banner_red', R['red']); banner_pole('banner_green', R['green'])
    cart('cart_apple', 'apple'); cart('cart_veg', 'cabbage'); cart('cart_ore', 'ore'); wagon('wagon_a')
    for k in STALLS: stall(f'stall_{k}', k, 96, awn='checker' if k in ('general', 'food') else 'stripe')
    stall('stall_general_wide', 'general', 128)
    umbrella('umbrella_red', 'red', 'cream'); umbrella('umbrella_green', 'green', 'cream'); umbrella('umbrella_blue', 'blue', 'cream')
    table('table_round', True, 'cream'); table('table_round_wood', True); table('table_rect', False); chair('chair_wood')
    shop_counter('counter_weapon', 80, 'iron', 'sword'); shop_counter('counter_armor', 80, 'blue', 'shield'); shop_counter('counter_blacksmith', 64, 'iron', 'hammer')
    shop_counter('counter_relic', 80, 'violet', 'key'); shop_counter('counter_enchant', 80, 'violet', 'gem'); shop_counter('counter_special', 80, 'green', 'coin')
    shop_counter('counter_bank', 96, 'green', 'key'); shop_counter('counter_storage', 80, 'warm', 'ore'); shop_counter('counter_auction', 96, 'red', 'gavel'); shop_counter('counter_trade', 80, 'green', 'coin')
    shop_counter('counter_rare', 80, 'blue', 'gem')
    display_case('case_gem', 'gem'); display_case('case_relic', 'relic'); display_case('case_gem_wide', 'gem', 64)
    weapon_rack('rack_sword', 'sword'); weapon_rack('rack_spear', 'spear'); weapon_rack('rack_bow', 'bow'); weapon_rack('rack_shield', 'shield')
    mannequin('mannequin_a', 'iron'); mannequin('mannequin_b', 'blue')
    anvil(); furnace(); tool_rack(); trough()
    crystal('crystal_cyan', 'cyan'); crystal('crystal_violet', 'violet'); crystal('crystal_green', 'green')
    pedestal('pedestal_cyan', 'cyan'); pedestal('pedestal_violet', 'violet')
    shelf_books('shelf_books'); shelf_books('shelf_scrolls', 40)
    platform('platform_trade', 112, 60, 'plat'); platform('platform_small', 80, 52, 'sand'); reg_desk(); guard_post()
    decal_puddle('puddle_a', 30, 12); decal_puddle('puddle_b', 22, 9); decal_leaves('leaves_a'); decal_leaves('leaves_b'); decal_stones('stones_a'); decal_crack('crack_a'); decal_crack('crack_b')
    decal_rug('rug_red', 'red', 'cream'); decal_rug('rug_green', 'green', 'cream', 96, 56)
    decal_medallion()
    return A, META

if __name__ == '__main__':
    A, M = build_all()
    names = [k for k, v in A.items() if isinstance(v, Image.Image)]
    print(len(names))
    x = y = 4; rowh = 0; W = 1500
    sheet = Image.new('RGBA', (W, 1200), (112, 138, 96, 255))
    for n in names:
        im = A[n]
        if n == 'plaza_medallion': continue
        if x + im.width + 4 > W: x = 4; y += rowh + 6; rowh = 0
        sheet.alpha_composite(im, (x, y)); x += im.width + 6; rowh = max(rowh, im.height)
    sheet = sheet.crop((0, 0, W, y + rowh + 8))
    sheet.save('_props_sheet.png')
    print(sheet.size)
