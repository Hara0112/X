"""Grand Marketplace layout: ground grid, buildings, props, NPCs. Coordinates are in tiles (32 px)."""
import math, random
MW, MH = 64, 48
T = 32

def build_grid():
    g = [['grass'] * MW for _ in range(MH)]
    def R_(x0, y0, x1, y1, k):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if 0 <= x < MW and 0 <= y < MH: g[y][x] = k
    # hedge ring
    for y in range(MH):
        for x in range(MW):
            if x < 2 or x > 61 or y < 2 or y > 45: g[y][x] = 'hedge'
    # N promenade + street, main road, south street
    R_(3, 10, 60, 14, 'pave')
    R_(3, 20, 19, 25, 'pave'); R_(44, 20, 60, 25, 'pave'); R_(3, 22, 60, 25, 'pave')
    R_(3, 31, 19, 32, 'pave'); R_(3, 33, 60, 35, 'pave')
    # avenues + central road
    R_(20, 10, 21, 45, 'pave'); R_(42, 10, 43, 45, 'pave'); R_(30, 10, 33, 47, 'pave')
    # blacksmith yard
    R_(13, 26, 19, 30, 'dirt')
    # plaza
    cx, cy = 32.0, 24.0
    for y in range(MH):
        for x in range(MW):
            d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
            if d < 8.6: g[y][x] = 'pave'
            if 6.3 <= d < 7.5: g[y][x] = 'paveB'
    # B market + E trading centre
    R_(3, 36, 19, 45, 'paveB'); R_(22, 36, 41, 45, 'pave'); R_(44, 36, 49, 45, 'pave') if False else None
    # social zone (SE): paths + terrace + fountain court
    R_(44, 28, 45, 31, 'pave'); R_(46, 27, 57, 33, 'paveB'); R_(50, 34, 51, 45, 'pave'); R_(44, 38, 49, 43, 'paveB'); R_(44, 38, 45, 39, 'pave')
    R_(52, 28, 52, 28, 'paveB')
    # pond
    pond = {38: range(54, 58), 39: range(53, 59), 40: range(53, 59), 41: range(53, 58), 42: range(54, 57)}
    for y, xs in pond.items():
        for x in xs: g[y][x] = 'water'
    # dirt/garden patches
    R_(56, 36, 59, 37, 'dirt') if False else None
    # under gate
    R_(30, 43, 33, 47, 'pave')
    return g

# ---- buildings (name, x0, y0, w, h, folder)
BUILDINGS = [
    ('b_auction', 23, 2, 18, 8, 'auction_house'), ('b_bank', 3, 3, 10, 7, 'bank'), ('b_storage', 14, 4, 6, 6, 'merchant_shops'),
    ('b_premium', 45, 3, 15, 7, 'special_shops'), ('b_weapon', 4, 15, 7, 5, 'merchant_shops'), ('b_armor', 12, 15, 7, 5, 'merchant_shops'),
    ('b_enchant', 45, 15, 8, 5, 'special_shops'), ('b_special', 54, 15, 6, 5, 'special_shops'), ('b_blacksmith', 4, 26, 9, 5, 'blacksmith'),
    ('gate', 25, 43, 14, 5, 'special_shops'),
]

def door_x(name):
    for n, x0, y0, w, h, f in BUILDINGS:
        if n == name: return x0 + w / 2.0
    raise KeyError(name)

def foot_y(name):
    for n, x0, y0, w, h, f in BUILDINGS:
        if n == name: return y0 + h
    raise KeyError(name)
