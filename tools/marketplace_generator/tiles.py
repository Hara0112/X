from common import *
T = 32
COLS = 16
ROWS = 6

def new():
    return Cv(T, T)

def grass_tile(seed, flowers=0, dark=False, clover=False):
    rng = random.Random(seed); cv = new(); r = R['grass']
    base = tuple((a + b) // 2 for a, b in zip(r[1], r[2])) if dark else r[2]
    cv.rect(0, 0, T, T, base)
    for _ in range(110):
        cv.pxw(rng.randrange(T), rng.randrange(T), rng.choice([r[1], r[1], r[3] if not dark else r[2], base]))
    for _ in range(16):
        x, y = rng.randrange(T), rng.randrange(T)
        cv.pxw(x, y, r[3]); cv.pxw(x, y + 1, r[3]); cv.pxw(x + 1, y + 1, r[1]); cv.pxw(x - 1, y + 2, r[0])
    if clover:
        for _ in range(5):
            x, y = rng.randrange(2, T - 2), rng.randrange(2, T - 2)
            for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
                cv.pxw(x + dx, y + dy, R['leaf'][3])
    cols = [R['white'][3], R['yellow'][3], R['pink'][3], (140, 156, 226, 255)]
    for _ in range(flowers):
        x, y = rng.randrange(1, T - 2), rng.randrange(1, T - 2)
        c = rng.choice(cols)
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            cv.pxw(x + dx, y + dy, c)
        cv.pxw(x, y, R['yellow'][2] if c != R['yellow'][3] else R['orange'][2])
    return cv.im

def dirt_tile(seed, dark=False):
    rng = random.Random(seed); cv = new(); r = R['dirt']
    cv.rect(0, 0, T, T, r[1] if dark else r[2])
    for _ in range(120):
        cv.pxw(rng.randrange(T), rng.randrange(T), rng.choice([r[1], r[3], r[2], r[0]]))
    for _ in range(5):
        x, y = rng.randrange(T), rng.randrange(T)
        cv.pxw(x, y, r[4]); cv.pxw(x + 1, y, r[3]); cv.pxw(x, y + 1, r[0]); cv.pxw(x + 1, y + 1, r[0])
    return cv.im

def pave_tile(seed, rmp, pattern=0, wear=3):
    rng = random.Random(seed); cv = new()
    pats = [[16, 16], [10, 12, 10], [8, 16, 8], [12, 8, 12], [11, 10, 11]]
    ys = [0, 8, 16, 24]
    for row, y in enumerate(ys):
        pat = pats[(pattern + row) % len(pats)]
        pat = pat[row % len(pat):] + pat[:row % len(pat)]
        x = 0
        for ww in pat:
            base = rng.choice([rmp[2], rmp[2], rmp[2], rmp[1], rmp[3]])
            cv.rect(x, y, ww, 8, base)
            cv.hl(x, y, ww, rmp[3] if base != rmp[3] else rmp[4])
            cv.vl(x, y, 8, rmp[3] if base != rmp[3] else rmp[4])
            cv.hl(x, y + 7, ww, rmp[0])
            cv.vl(x + ww - 1, y, 8, rmp[1])
            for _ in range(rng.randint(0, 3)):
                cv.px(rng.randint(x + 1, x + ww - 3), rng.randint(y + 1, y + 5), rng.choice([rmp[1], rmp[3], rmp[3]]))
            x += ww
    for _ in range(wear):
        x, y = rng.randrange(2, 28), rng.randrange(2, 28)
        for k in range(rng.randint(2, 4)):
            cv.px(x + k, y + (k % 2), rmp[0])
    return cv.im

def pave_inlay(seed, rmp, kind):
    img = pave_tile(seed, rmp, 0, 1)
    cv = Cv(T, T); cv.im = img; cv.d = ImageDraw.Draw(img)
    g = R['gold']
    def hband(y0, y1x0=0, x1=T):
        cv.rect(x1 and y1x0 or 0, y0, x1 - y1x0, 4, g[2])
    if kind == 'h':
        cv.rect(0, 13, T, 6, rmp[1]); cv.rect(0, 14, T, 4, g[2]); cv.hl(0, 14, T, g[3]); cv.hl(0, 17, T, g[1])
    elif kind == 'v':
        cv.rect(13, 0, 6, T, rmp[1]); cv.rect(14, 0, 4, T, g[2]); cv.vl(14, 0, T, g[3]); cv.vl(17, 0, T, g[1])
    else:
        # corner: kind in 'ne','nw','se','sw' -> L-shape joining two edges
        h_x0, h_x1 = (16, T) if 'e' in kind else (0, 16)
        v_y0, v_y1 = (0, 18) if 'n' in kind else (14, T)
        cv.rect(h_x0, 13, h_x1 - h_x0, 6, rmp[1]); cv.rect(h_x0, 14, h_x1 - h_x0, 4, g[2])
        cv.rect(13, v_y0, 6, v_y1 - v_y0, rmp[1]); cv.rect(14, v_y0, 4, v_y1 - v_y0, g[2])
        cv.rect(14, 14, 4, 4, g[3])
    return cv.im

def curb(cv, mask, rmp):
    s = R['stone']
    if mask & 1:  # north
        cv.hl(0, 0, T, s[0]); cv.hl(0, 1, T, s[4]); cv.hl(0, 2, T, s[3]); cv.hl(0, 3, T, s[1])
    if mask & 4:  # south
        cv.hl(0, 28, T, s[4]); cv.hl(0, 29, T, s[3]); cv.hl(0, 30, T, s[1]); cv.hl(0, 31, T, s[0])
    if mask & 2:  # east
        cv.vl(28, 0, T, s[3]); cv.vl(29, 0, T, s[2]); cv.vl(30, 0, T, s[1]); cv.vl(31, 0, T, s[0])
    if mask & 8:  # west
        cv.vl(0, 0, T, s[0]); cv.vl(1, 0, T, s[4]); cv.vl(2, 0, T, s[3]); cv.vl(3, 0, T, s[1])
    # corner cleanup
    if (mask & 1) and (mask & 8): cv.px(0, 0, s[0]); cv.px(1, 1, s[4])
    if (mask & 4) and (mask & 2): cv.px(31, 31, s[0])

def pave_edge(seed, rmp, mask):
    img = pave_tile(seed, rmp, 1, 2)
    cv = Cv(T, T); cv.im = img; cv.d = ImageDraw.Draw(img)
    curb(cv, mask, rmp)
    return cv.im

def water_tile(seed, mask=0):
    rng = random.Random(seed); cv = new(); w = R['water']
    cv.rect(0, 0, T, T, w[2])
    for _ in range(24):
        x, y = rng.randrange(T), rng.randrange(T)
        L = rng.randint(3, 6)
        for k in range(L):
            cv.pxw(x + k, y, w[3])
        if rng.random() < 0.4:
            for k in range(L - 2):
                cv.pxw(x + 1 + k, y + 1, w[1])
    for _ in range(5):
        x, y = rng.randrange(T), rng.randrange(T)
        cv.pxw(x, y, w[4]); cv.pxw(x + 1, y, w[4])
    s = R['stone']
    if mask & 1:
        cv.rect(0, 0, T, 5, s[2]); cv.hl(0, 0, T, s[0]); cv.hl(0, 1, T, s[4]); cv.hl(0, 2, T, s[3]); cv.hl(0, 4, T, s[1]); cv.hl(0, 5, T, w[0]); cv.hl(0, 6, T, w[1])
    if mask & 4:
        cv.rect(0, 27, T, 5, s[2]); cv.hl(0, 27, T, s[4]); cv.hl(0, 28, T, s[3]); cv.hl(0, 30, T, s[1]); cv.hl(0, 31, T, s[0])
    if mask & 2:
        cv.rect(27, 0, 5, T, s[2]); cv.vl(27, 0, T, s[3]); cv.vl(28, 0, T, s[3]); cv.vl(30, 0, T, s[1]); cv.vl(31, 0, T, s[0])
    if mask & 8:
        cv.rect(0, 0, 5, T, s[2]); cv.vl(0, 0, T, s[0]); cv.vl(1, 0, T, s[4]); cv.vl(2, 0, T, s[3]); cv.vl(4, 0, T, s[1]); cv.vl(5, 0, T, w[0])
    if mask & 1:
        for x in range(0, T, 8):
            cv.vl(x + 3, 1, 4, s[1])
    return cv.im

def wood_tile(seed):
    rng = random.Random(seed); cv = new()
    planks(cv, 0, 0, T, T, R['wood'], rng, vertical=False, pw=8)
    return cv.im

def hedge_tile(seed):
    rng = random.Random(seed); cv = new(); l = R['leaf']
    cv.rect(0, 0, T, T, l[1])
    for _ in range(26):
        x, y = rng.randrange(T), rng.randrange(T)
        r = rng.randint(3, 5)
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if dx * dx + dy * dy <= r * r:
                    c = l[2]
                    if dx + dy < -r * 0.4: c = l[3]
                    if dx + dy > r * 0.7: c = l[1]
                    cv.pxw(x + dx, y + dy, c)
        cv.pxw(x - 1, y - 1, l[4])
    for _ in range(18):
        cv.pxw(rng.randrange(T), rng.randrange(T), l[0])
    return cv.im

def build_atlas():
    atlas = Image.new('RGBA', (COLS * T, ROWS * T), (0, 0, 0, 0))
    names = {}
    def put(col, row, img, name):
        atlas.alpha_composite(img, (col * T, row * T)); names[name] = (col, row)
    # row 0 nature
    for i in range(4): put(i, 0, grass_tile(100 + i, 0), f'grass_{i}')
    for i in range(2): put(4 + i, 0, grass_tile(200 + i, 3), f'grass_flower_{i}')
    for i in range(2): put(6 + i, 0, grass_tile(300 + i, 0, dark=True), f'grass_dark_{i}')
    for i in range(2): put(8 + i, 0, dirt_tile(400 + i), f'dirt_{i}')
    put(10, 0, dirt_tile(410, True), 'dirt_dark')
    put(11, 0, grass_tile(500, 0, clover=True), 'grass_clover')
    # row 1 pave
    for i in range(4): put(i, 1, pave_tile(600 + i, R['stone'], i), f'pave_a_{i}')
    for i in range(4): put(4 + i, 1, pave_tile(700 + i, R['sand'], i + 1), f'pave_b_{i}')
    put(8, 1, pave_inlay(800, R['stone'], 'h'), 'inlay_h'); put(9, 1, pave_inlay(801, R['stone'], 'v'), 'inlay_v')
    for i, k in enumerate(['ne', 'nw', 'se', 'sw']): put(10 + i, 1, pave_inlay(802 + i, R['stone'], k), f'inlay_{k}')
    # rows 2,3 pave edges
    for m in range(16):
        put(m, 2, pave_edge(900 + m, R['stone'], m), f'edge_a_{m}')
        put(m, 3, pave_edge(1000 + m, R['sand'], m), f'edge_b_{m}')
        put(m, 4, water_tile(1100 + m, m), f'water_{m}')
    # row 5 misc
    for i in range(4): put(i, 5, wood_tile(1200 + i), f'wood_{i}')
    for i in range(4): put(4 + i, 5, hedge_tile(1300 + i), f'hedge_{i}')
    return atlas, names

if __name__ == '__main__':
    a, n = build_atlas()
    a.save('/home/claude/gen/_atlas_test.png')
    print(len(n))
