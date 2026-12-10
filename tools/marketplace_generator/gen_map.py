import os, json, math, random, shutil
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
from common import *
import props, buildings, tiles
from layout import *

OUT = '/home/claude/astral_legends/grand_marketplace'
A = props.A; META = props.META
props.build_all(); buildings.build_all()

# ------------------------------------------------------------------ ground
grid = build_grid()
atlas, names = tiles.build_atlas()
rng = random.Random(7)

def fam(x, y):
    return 0 <= x < MW and 0 <= y < MH and grid[y][x] in ('pave', 'paveB')
def wfam(x, y):
    return 0 <= x < MW and 0 <= y < MH and grid[y][x] == 'water'

# sprinkle dark grass / dirt in garden areas
for y in range(MH):
    for x in range(MW):
        if grid[y][x] == 'grass' and rng.random() < 0.012 and 2 <= x < 62 and 2 <= y < 46: pass

def tile_for(x, y):
    k = grid[y][x]
    h = (x * 73856093 ^ y * 19349663) & 0xffff
    if k in ('pave', 'paveB'):
        m = (0 if fam(x, y - 1) else 1) | (0 if fam(x + 1, y) else 2) | (0 if fam(x, y + 1) else 4) | (0 if fam(x - 1, y) else 8)
        if y == MH - 1 or y == 0: m &= ~5
        s = 'a' if k == 'pave' else 'b'
        if m: return names[f'edge_{s}_{m}']
        return names[f'pave_{s}_{h % 4}']
    if k == 'water':
        m = (0 if wfam(x, y - 1) else 1) | (0 if wfam(x + 1, y) else 2) | (0 if wfam(x, y + 1) else 4) | (0 if wfam(x - 1, y) else 8)
        return names[f'water_{m}']
    if k == 'hedge': return names[f'hedge_{h % 4}']
    if k == 'dirt': return names[f'dirt_{h % 2}']
    r = (h % 100)
    if r < 6: return names[f'grass_flower_{h % 2}']
    if r < 9: return names[f'grass_dark_{h % 2}']
    if r < 20: return names['grass_clover']
    return names[f'grass_{h % 4}']

GW, GH = MW * T, MH * T
ground = Image.new('RGBA', (GW, GH))
tmap = []
for y in range(MH):
    row = []
    for x in range(MW):
        c, r = tile_for(x, y)
        ground.alpha_composite(atlas.crop((c * T, r * T, c * T + T, r * T + T)), (x * T, y * T))
        row.append([c, r])
    tmap.append(row)

# ------------------------------------------------------------------ placements
P = []
NPC = []
BLOCK = []   # extra collision rects (px)
GLOWS = []   # (x, y, r, color, peak)
DECALS = []

def folder_for(n):
    for key, f in (('stall_', 'market'), ('crate', 'market'), ('barrel', 'market'), ('basket', 'market'), ('sack', 'market'), ('cart', 'market'), ('wagon', 'market'),
                   ('anvil', 'market'), ('furnace', 'market'), ('tool_rack', 'market'), ('trough', 'market'), ('mannequin', 'market'),
                   ('bench', 'furniture'), ('table', 'furniture'), ('chair', 'furniture'), ('counter', 'furniture'), ('case_', 'furniture'), ('rack_', 'furniture'),
                   ('platform', 'furniture'), ('reg_desk', 'furniture'), ('shelf', 'furniture'), ('umbrella', 'furniture'), ('notice', 'furniture'), ('market_board', 'furniture'), ('auction_board', 'furniture'),
                   ('tree', 'nature'), ('bush', 'nature'), ('hedge', 'nature'), ('flowerbed', 'nature'), ('potted', 'nature'), ('planter', 'nature'),
                   ('lantern', 'lighting'), ('banner', 'lighting'), ('fountain', 'decorations'), ('small_fountain', 'decorations'), ('well', 'decorations'), ('sign_post', 'decorations'),
                   ('crystal', 'decorations'), ('pedestal', 'decorations'), ('guard_post', 'decorations'), ('puddle', 'decorations'), ('leaves', 'decorations'), ('stones', 'decorations'),
                   ('crack', 'decorations'), ('rug', 'decorations'), ('plaza_medallion', 'decorations')):
        if n.startswith(key): return key_dir(key, f)
    return 'decorations'
def key_dir(key, f): return f

BFOLDER = {n: f for n, x0, y0, w, h, f in BUILDINGS}
cnt = {}
def uid(n):
    cnt[n] = cnt.get(n, 0) + 1
    return f'{n}_{cnt[n]}'

def put(name, tx, ty, k=0.6, collide='auto', shadow=True, layer='props', sort=None):
    im = A[name]; w, h = im.size
    fx, fy = tx * T, ty * T
    x = int(round(fx - w / 2)); y = int(round(fy - h))
    rects = []
    if collide == 'auto':
        c = META[name].get('collide')
        if c: rects.append((fx - c[0] / 2, fy - c[1], c[0], c[1]))
    elif collide:
        rects = collide
    P.append(dict(name=name, node=uid(name), x=x, y=y, sort=int(sort if sort is not None else fy), layer=layer, rects=rects, k=k, shadow=shadow, w=w, h=h))
    return P[-1]

def put_b(name):
    for n, x0, y0, w, h, f in BUILDINGS:
        if n != name: continue
        im = A[name]
        rects = [(x0 * T + 3, y0 * T + 3, w * T - 6, h * T - 6)]
        if name == 'gate':
            rects = [(x0 * T, y0 * T, 160, h * T), ((x0 + w) * T - 160, y0 * T, 160, h * T)]
        P.append(dict(name=name, node=name, x=x0 * T, y=y0 * T, sort=(y0 + h) * T, layer='buildings', rects=rects, k=0.42, shadow=True, w=im.width, h=im.height))

def put_stall(kind, cx, cy, wide=False, npc=None):
    nm = f'stall_{kind}' + ('_wide' if wide else '')
    cim = A[nm + '_counter']; bim = A[nm + '_back']; w = cim.width
    ctop = int(cy * T - 30); x = int(round(cx * T - w / 2))
    P.append(dict(name=nm + '_back', node=uid(nm + '_back'), x=x, y=ctop - 58, sort=ctop - 8, layer='props', rects=[(x + 3, ctop - 22, w - 6, 48)], k=0.55, shadow=True, w=w, h=bim.height))
    P.append(dict(name=nm + '_counter', node=uid(nm + '_counter'), x=x, y=ctop, sort=int(cy * T), layer='props', rects=[], k=0.3, shadow=False, w=w, h=cim.height))
    if npc:
        npc_add(npc[0], npc[1], npc[2], cx, cy - 0.78, (cx - w / 64.0 - 0.0, cy + 0.15, w / 32.0, 1.1))

def npc_add(nid, name, service, tx, ty, rect):
    NPC.append(dict(id=nid, name=name, service=service, x=round(tx, 2), y=round(ty, 2), rect=[round(v, 2) for v in rect]))

def shop_npc(nid, name, service, bname, counter, cdx=0.0, dy_counter=1.8, w_tiles=3.0):
    dx = door_x(bname) + cdx; fy = foot_y(bname)
    put(counter, dx, fy + dy_counter, k=0.3, shadow=False)
    npc_add(nid, name, service, dx, fy + 0.9, (dx - w_tiles / 2, fy + dy_counter + 0.25, w_tiles, 1.3))

# --- buildings
for n, *_ in BUILDINGS: put_b(n)

# --- plaza (A)
cxp, cyp = 32.0, 24.0
fo = put('fountain', 32.0, 26.25, k=0.45, collide=[(962, 724, 124, 100)])
for (tx, ty) in ((28.0, 20.5), (36.0, 20.5), (28.0, 28.7), (36.0, 28.7)): put('flowerbed_a' if tx < 32 else 'flowerbed_c', tx, ty)
for i, (a, ) in enumerate(((45,), (135,), (225,), (315,))):
    put('bench_stone', 32 + math.cos(math.radians(a)) * 7.5, 24 + math.sin(math.radians(a)) * 7.5 + 0.35)
for (tx, ty, nm) in ((29.2, 21.6, 'banner_red'), (34.8, 21.6, 'banner_green'), (29.2, 28.4, 'banner_green'), (34.8, 28.4, 'banner_red')): put(nm, tx, ty)
for (tx, ty) in ((29.7, 14.6), (34.3, 14.6), (29.7, 33.7), (34.3, 33.7), (23.2, 21.4), (23.2, 27.0), (40.8, 21.4), (40.8, 27.0)): put('lantern_post', tx, ty, k=0.5)
for (tx, ty, nm) in ((24.4, 17.6, 'tree_a'), (39.6, 17.6, 'tree_a'), (24.4, 31.0, 'tree_d'), (39.6, 31.0, 'tree_d')): put(nm, tx, ty, k=0.7)
for (tx, ty) in ((22.6, 15.8), (41.4, 15.8), (22.6, 32.4), (41.4, 32.4)): put('bush_flower', tx, ty)
put('planter_a', 22.7, 19.8); put('planter_a', 41.3, 19.8); put('planter_a', 22.7, 29.0); put('planter_a', 41.3, 29.0)
put('well', 38.6, 15.4)
# --- N row
shop_npc('auction_clerk', 'Auction House Clerk', 'auction', 'b_auction', 'counter_auction', 0.0, 1.8, 3.0)
for tx, ty, nm in ((28.0, 11.3, 'lantern_post'), (36.0, 11.3, 'lantern_post'), (29.8, 11.0, 'potted_flower'), (34.2, 11.0, 'potted_flower'), (25.0, 11.4, 'planter_a'), (39.0, 11.4, 'planter_a')): put(nm, tx, ty)
shop_npc('bank_keeper', 'Bank Keeper', 'bank', 'b_bank', 'counter_bank', 0.0, 1.8, 3.4)
put('guard_post', 5.0, 11.8); put('guard_post', 11.0, 11.8); put('lantern_post', 12.8, 11.5); put('lantern_post', 3.4, 11.5)
shop_npc('storage_keeper', 'Storage Keeper', 'storage', 'b_storage', 'counter_storage', 0.0, 1.8, 2.8)
for tx, ty, nm in ((14.6, 11.3, 'crate_0'), (15.6, 11.0, 'barrel_a'), (19.2, 11.2, 'crate_1'), (18.4, 11.4, 'sack_brown'), (19.0, 8.8, 'bush_a')): put(nm, tx, ty)
put('bush_a', 13.5, 9.6); put('tree_b', 2.9, 6.5)
# premium hall: relic + rare equipment
shop_npc('relic_merchant', 'Relic Merchant', 'relics', 'b_premium', 'counter_relic', -3.4, 1.8, 2.8)
shop_npc('rare_equipment_merchant', 'Rare Equipment Merchant', 'rare_equipment', 'b_premium', 'counter_rare', 3.4, 1.8, 2.8)
for tx, ty, nm in ((46.8, 11.3, 'case_relic'), (58.2, 11.3, 'case_gem'), (51.6, 11.0, 'pedestal_cyan'), (53.4, 11.0, 'pedestal_violet'), (44.6, 11.3, 'crystal_cyan'), (60.4, 11.3, 'crystal_violet'), (44.4, 9.8, 'lantern_post'), (60.8, 9.8, 'lantern_post')): put(nm, tx, ty)
# --- row 2 west: weapon / armor
shop_npc('weapon_merchant', 'Weapon Merchant', 'weapons', 'b_weapon', 'counter_weapon', 0.0, 1.8, 2.8)
put('rack_sword', 4.6, 21.3); put('rack_spear', 10.4, 21.3); put('lantern_ground', 11.5, 20.5); put('barrel_a', 3.3, 20.6)
shop_npc('armor_merchant', 'Armor Merchant', 'armor', 'b_armor', 'counter_armor', 0.0, 1.8, 2.8)
put('mannequin_a', 12.8, 21.2); put('mannequin_b', 18.2, 21.2); put('rack_shield', 19.0, 21.0)
# --- row 2 east: enchant / special
shop_npc('enchantment_merchant', 'Enchantment Merchant', 'enchant', 'b_enchant', 'counter_enchant', 0.0, 1.8, 2.8)
for tx, ty, nm in ((45.8, 21.2, 'pedestal_cyan'), (52.3, 21.2, 'pedestal_violet'), (44.6, 20.4, 'crystal_green'), (53.8, 20.6, 'crystal_cyan'), (47.0, 19.6, 'shelf_scrolls')): put(nm, tx, ty)
shop_npc('special_item_trader', 'Special Item Trader', 'special', 'b_special', 'counter_special', 0.0, 1.8, 2.8)
for tx, ty, nm in ((54.8, 20.8, 'crate_ore'), (59.6, 20.8, 'barrel_b'), (59.0, 21.4, 'sack_cream'), (55.6, 21.5, 'basket_herb')): put(nm, tx, ty)
# --- blacksmith + forge yard
shop_npc('blacksmith', 'Blacksmith', 'smithing', 'b_blacksmith', 'counter_blacksmith', 0.0, 1.8, 2.4)
put('anvil', 5.4, 32.2); put('furnace', 15.0, 29.4, collide=[(15 * T - 27, 29.4 * T - 24, 54, 24)]); put('tool_rack', 18.4, 29.0); put('anvil', 12.8, 31.2); put('trough', 18.0, 31.4)
put('crate_ore', 13.6, 27.3); put('barrel_a', 19.0, 27.4); put('barrel_b', 13.3, 28.6)
GLOWS += [(8.5 * T, 31 * T - 22, 78, (255, 150, 60), 95), (15 * T, 29.4 * T - 22, 64, (255, 140, 50), 90)]
# --- B: general goods market
row1 = [(5.0, 'fruit'), (8.7, 'veg'), (12.4, 'bread'), (16.1, 'herb')]
for cx_, kd in row1: put_stall(kd, cx_, 38.6)
row2 = [(6.6, 'potion', ('potion_merchant', 'Potion Merchant', 'potions')), (10.2, 'food', None), (13.8, 'material', ('material_merchant', 'Material Merchant', 'materials'))]
for cx_, kd, nn in row2: put_stall(kd, cx_, 43.2, npc=nn)
put_stall('general', 18.1, 43.2, wide=True, npc=('general_goods_merchant', 'General Goods Merchant', 'general_goods'))
for tx, ty, nm in ((3.8, 41.8, 'cart_apple'), (19.0, 37.4, 'umbrella_red'), (2.9, 37.0, 'crate_fruit'), (3.1, 39.4, 'basket_apple'), (19.4, 40.6, 'barrel_a'), (9.0, 40.8, 'basket_orange'), (14.2, 40.6, 'crate_veg'), (11.0, 36.6, 'sack_cream')): put(nm, tx, ty)
put('lantern_post', 7.0, 41.0); put('lantern_post', 15.0, 41.0); put('lantern_post', 3.2, 35.5); put('lantern_post', 19.2, 35.5)
# --- E: player trading centre
for (px_, py_) in ((26.0, 39.2), (38.0, 39.2), (26.0, 42.2), (38.0, 42.2)):
    pl = put('platform_trade', px_, py_, k=0.3, collide=[(px_ * T - 54, py_ * T - 34, 108, 26)])
    put('counter_trade', px_, py_ - 0.62, k=0.2, shadow=False, collide=[], sort=int(py_ * T) + 2)
    npc_add(f'trade_booth_{len(NPC)}', 'Trading Counter', 'player_trade', px_, py_ - 1.5, (px_ - 1.9, py_ - 0.1, 3.8, 1.4))
put('reg_desk', 26.4, 36.4); npc_add('trade_registrar', 'Merchant Registration', 'registration', 26.4, 35.6, (25.0, 36.6, 3.0, 1.2))
put('auction_board', 37.8, 36.6); put('market_board', 23.4, 36.4); put('notice_board', 40.8, 36.4)
for tx, ty, nm in ((28.6, 40.2, 'bench_wood'), (35.4, 40.2, 'bench_wood'), (29.2, 37.0, 'lantern_post'), (34.8, 37.0, 'lantern_post'), (29.2, 43.6, 'lantern_post'), (34.8, 43.6, 'lantern_post'),
                    (29.0, 34.6, 'banner_green'), (35.0, 34.6, 'banner_red')): put(nm, tx, ty)
P_sign = put('sign_post', 29.0, 31.2)
# --- I: social area
for cxu, nm in ((48.2, 'umbrella_red'), (52.0, 'umbrella_green'), (55.8, 'umbrella_blue')):
    put(nm, cxu, 30.0)
    put('chair_wood', cxu - 1.15, 30.1, collide=[(cxu * T - 41, 30.1 * T - 8, 12, 8)]); put('chair_wood', cxu + 1.15, 30.1, collide=[(cxu * T + 29, 30.1 * T - 8, 12, 8)])
for cxu in (47.2, 51.0, 54.8):
    put('table_round_wood', cxu, 32.7); put('chair_wood', cxu - 1.0, 32.9, collide=[]); put('chair_wood', cxu + 1.0, 32.9, collide=[])
put_stall('bread', 47.4, 36.4); put_stall('food', 55.2, 36.2)
put('small_fountain', 47.0, 41.4)
for tx, ty in ((45.2, 40.0), (48.8, 40.0), (47.0, 43.8)): put('bench_stone', tx, ty)
for tx, ty, nm in ((50.0, 34.6, 'lantern_post'), (52.0, 34.6, 'lantern_post'), (50.0, 44.6, 'lantern_post'), (52.0, 44.6, 'lantern_post'), (52.6, 40.4, 'lantern_ground'), (59.6, 40.0, 'lantern_ground'),
                   (44.6, 34.4, 'tree_d'), (59.4, 29.8, 'tree_a'), (59.4, 35.2, 'tree_b'), (58.6, 44.4, 'tree_c'), (45.0, 45.0, 'flowerbed_b'), (56.4, 44.8, 'flowerbed_c'),
                   (53.0, 37.6, 'bush_flower'), (58.6, 37.4, 'bush_flower'), (54.0, 43.6, 'bush_a'), (46.8, 33.8, 'bush_flower'), (58.0, 33.8, 'bush_flower'), (45.6, 28.2, 'potted_flower'), (57.8, 27.6, 'potted_flower')):
    put(nm, tx, ty)
put('flowerbed_b', 51.0, 26.6)
# --- gate area
put('guard_post', 23.4, 44.6); put('guard_post', 40.6, 44.6); put('sign_post', 38.4, 36.0)
for tx, ty in ((28.8, 38.2), (35.2, 38.2)): put('lantern_post', tx, ty)
for tx, ty, nm in ((22.9, 40.8, 'umbrella_blue'), (41.1, 40.8, 'umbrella_red'), (22.9, 44.8, 'well'), (41.2, 44.0, 'planter_a'), (31.0, 45.2, 'potted_flower'), (33.0, 45.2, 'potted_flower'),
                   (22.8, 34.2, 'bush_flower'), (41.2, 34.2, 'bush_flower'), (28.8, 37.4, 'bench_stone'), (35.2, 37.4, 'bench_stone')): put(nm, tx, ty)
_late = [('rug_green', 29.2, 41.0), ('rug_red', 34.8, 41.0)]
# --- avenues and streets lanterns
for tx, ty in ((6, 14.8), (12, 14.8), (17, 14.8), (45, 14.8), (51, 14.8), (57, 14.8), (21.0, 17.5), (21.0, 28.5), (43.0, 17.5), (43.0, 28.5), (6.0, 35.2), (12.0, 35.2), (45, 35.2), (56, 35.2)):
    put('lantern_post', tx, ty, k=0.5)
for tx, ty, nm in ((2.9, 18.5, 'bush_a'), (2.9, 24.5, 'bush_a'), (2.8, 29.0, 'tree_b'), (61.0, 18.0, 'bush_a'), (61.0, 24.0, 'bush_flower'), (61.0, 31.0, 'tree_b'), (20.0, 10.6, 'bench_wood'), (43.0, 10.6, 'bench_wood'),
                   (8.0, 14.8, 'barrel_a'), (47.0, 14.8, 'crate_1'), (54.0, 14.8, 'potted_a'), (4.0, 14.8, 'potted_a')):
    put(nm, tx, ty)
put('cart_veg', 56.0, 25.6) if False else None
put('wagon_a', 15.0, 25.0) if False else None

# --- decals
def decal(name, tx, ty, centered_y=True):
    im = A[name]; DECALS.append(dict(name=name, node=uid(name), x=int(round(tx * T - im.width / 2)), y=int(round(ty * T - im.height / 2))))
for _n, _x, _y in _late: decal(_n, _x, _y)
decal('plaza_medallion', 32.0, 24.0)
for tx, ty, nm in ((26.0, 24.6, 'puddle_a'), (36.5, 23.2, 'puddle_b'), (31.0, 12.9, 'puddle_b'), (14.0, 34.2, 'puddle_a'), (47.8, 24.0, 'puddle_a'), (39.0, 40.0, 'puddle_b'),
                   (9.5, 23.3, 'leaves_a'), (43.0, 30.0, 'leaves_b'), (31.8, 36.8, 'leaves_a'), (25.0, 25.0, 'stones_a'), (52.5, 23.5, 'stones_a'), (6.5, 34.0, 'crack_a'), (37.0, 34.5, 'crack_b'), (31.0, 18.0, 'crack_a'), (18.5, 12.4, 'leaves_b'), (50.6, 31.0, 'leaves_a'),
                   (48.2, 31.9, 'rug_red'), (55.0, 31.9, 'rug_green')):
    decal(nm, tx, ty)
# rugs under terrace? keep decor modest

# ------------------------------------------------------------------ collision rects
col = [(0, 0, GW, 64), (0, GH - 64, 800, 64), (1248, GH - 64, 800, 64), (0, 0, 64, GH), (GW - 64, 0, 64, GH), (0, GH, GW, 40)]
for p in P: col += [tuple(int(round(v)) for v in r) for r in p['rects']]
# pond water blocks
pond_cells = [(x, y) for y in range(MH) for x in range(MW) if grid[y][x] == 'water']
for x, y in pond_cells: col.append((x * T + 3, y * T + 3, T - 6, T - 6))
# plaza ring + fountain court ok; dedupe
col = list(dict.fromkeys(col))

# ------------------------------------------------------------------ shadows
sh = np.zeros((GH, GW), np.uint8)
def cast(img, xtl, ytl, k):
    a = np.array(img)[..., 3] > 140
    ys, xs = np.nonzero(a)
    if len(ys) == 0: return
    Hh_, Ww_ = a.shape
    ha = (Hh_ - 1 - ys)
    sx = xtl + xs + (ha * 0.60 * k).astype(int)
    sy = ytl + Hh_ + (ha * 0.20 * k).astype(int) - 2
    ok = (sx >= 0) & (sx < GW) & (sy >= 0) & (sy < GH)
    sh[sy[ok], sx[ok]] = 255
    # contact shadow
    w = Ww_
    cy0 = ytl + Hh_
    x0, x1 = xtl + int(w * 0.1), xtl + int(w * 0.9)
    for yy in range(-3, 4):
        half = int((x1 - x0) / 2 * math.sqrt(max(0, 1 - (yy / 4.0) ** 2)))
        mid = (x0 + x1) // 2
        if 0 <= cy0 + yy < GH:
            sh[cy0 + yy, max(0, mid - half):max(0, min(GW, mid + half))] = 255
for p in P:
    if p['shadow'] and p['name'] != 'fountain_water_frames':
        cast(A[p['name']], p['x'], p['y'], p['k'])
shadow_img = Image.new('RGBA', (GW, GH), (0, 0, 0, 0))
shadow_arr = np.zeros((GH, GW, 4), np.uint8)
shadow_arr[..., 0] = 28; shadow_arr[..., 1] = 24; shadow_arr[..., 2] = 56; shadow_arr[..., 3] = (sh > 0) * 70
shadow_img = Image.fromarray(shadow_arr, 'RGBA')

# ------------------------------------------------------------------ water frames
fw_frames = A['fountain_water_frames']
fo_x, fo_y = fo['x'], fo['y']
pxs = [x for x, y in pond_cells]; pys = [y for x, y in pond_cells]
px0, py0, px1, py1 = min(pxs), min(pys), max(pxs) + 1, max(pys) + 1
PW, PH = (px1 - px0) * T, (py1 - py0) * T
pond_frames = []
for f in range(4):
    im = Image.new('RGBA', (PW, PH), (0, 0, 0, 0)); d = ImageDraw.Draw(im); r2 = random.Random(55 + f * 3)
    wc = R['water']
    for (x, y) in pond_cells:
        for _ in range(5):
            sx = (x - px0) * T + 7 + ((_ * 13 + f * 5 + x * 3) % 17); sy = (y - py0) * T + 8 + ((_ * 7 + f * 9 + y * 5) % 17)
            d.line([sx, sy, sx + 3 + _ % 3, sy], fill=wc[4])
        if f % 2 == 0 and ((x + y) % 3 == 0): d.point(((x - px0) * T + 14 + f * 2, (y - py0) * T + 18), fill=wc[4])
    pond_frames.append(im)

# ------------------------------------------------------------------ compose full map
def paste_sprite(canvas, p):
    canvas.alpha_composite(A[p['name']], (p['x'], p['y'])) if (0 <= p['x'] and 0 <= p['y'] and p['x'] + p['w'] <= GW and p['y'] + p['h'] <= GH) else blit(canvas, A[p['name']], p['x'], p['y'])

full = ground.copy()
blit(full, pond_frames[0], px0 * T, py0 * T)
for d in DECALS: blit(full, A[d['name']], d['x'], d['y'])
full.alpha_composite(shadow_img)
for p in sorted(P, key=lambda q: q['sort']):
    blit(full, A[p['name']], p['x'], p['y'])
    if p['name'] == 'fountain': blit(full, fw_frames[0], p['x'], p['y'])

# ------------------------------------------------------------------ lighting layers
yy, xx = np.mgrid[0:GH, 0:GW]
shade_soft = np.array(Image.fromarray(((sh > 0) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))) / 255.0
def blob(cx, cy, rx, ry, amp):
    return amp * np.exp(-(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2))
field = blob(1024, 768, 300, 260, 1.0) + blob(1024, 420, 520, 80, 0.7) + blob(700, 1250, 420, 220, 0.6) + blob(1500, 760, 360, 90, 0.55) + blob(500, 780, 360, 90, 0.5) + blob(1500, 1150, 260, 260, 0.5) + blob(600, 1180, 360, 200, 0.45)
noise = np.array(Image.fromarray((np.random.RandomState(3).rand(GH // 64 + 2, GW // 64 + 2) * 255).astype(np.uint8)).resize((GW, GH), Image.BICUBIC)) / 255.0
field = np.clip((field * (0.75 + 0.5 * noise)) * (1 - shade_soft * 0.9), 0, 1)
ground_light = np.zeros((GH, GW, 4), np.uint8); ground_light[..., 0] = 255; ground_light[..., 1] = 232; ground_light[..., 2] = 176
ground_light[..., 3] = dither_alpha(field, 24, 3)
ground_light_img = Image.fromarray(ground_light, 'RGBA')
# building mask to keep rays off roofs
bmask = np.zeros((GH, GW), bool)
for p in P:
    if p['layer'] == 'buildings':
        a = np.array(A[p['name']])[..., 3] > 0
        x0_, y0_ = p['x'], p['y']
        bmask[y0_:y0_ + a.shape[0], x0_:x0_ + a.shape[1]] |= a
beam = np.zeros((GH, GW), float)
dirv = np.array([0.52, 0.85]); dirv /= np.linalg.norm(dirv); perp = np.array([-dirv[1], dirv[0]])
for (bx, by, wd, L) in ((860, 470, 120, 640), (1120, 520, 70, 520), (360, 250, 90, 520), (1580, 300, 100, 560), (520, 1010, 80, 420), (1480, 1000, 110, 480), (240, 1180, 60, 300), (1000, 1040, 90, 380)):
    u = (xx - bx) * dirv[0] + (yy - by) * dirv[1]; v = (xx - bx) * perp[0] + (yy - by) * perp[1]
    m = (np.abs(v) < wd / 2) & (u > 0) & (u < L)
    inten = (1 - np.abs(v) / (wd / 2)) ** 0.8 * np.clip(np.minimum(u / 80.0, (L - u) / 160.0), 0, 1)
    beam = np.maximum(beam, np.where(m, inten, 0))
beam[bmask] = 0
sun = np.zeros((GH, GW, 4), np.uint8); sun[..., 0] = 255; sun[..., 1] = 238; sun[..., 2] = 192; sun[..., 3] = dither_alpha(beam, 30, 3)
sun_img = Image.fromarray(sun, 'RGBA')
# ambient (mix): warm tint + soft vignette
dn = np.sqrt(((xx - GW / 2) / (GW / 2)) ** 2 + ((yy - GH / 2) / (GH / 2)) ** 2)
vig = np.clip((dn - 0.62) / 0.75, 0, 1) ** 1.4
amb = np.zeros((GH, GW, 4), np.uint8); amb[..., 0] = 26; amb[..., 1] = 32; amb[..., 2] = 62; amb[..., 3] = dither_alpha(vig, 64, 5)
ambient_img = Image.new('RGBA', (GW, GH), (255, 214, 150, 11)); ambient_img.alpha_composite(Image.fromarray(amb, 'RGBA'))
# decor glows
for p in P:
    n = p['name']; fx = p['x'] + p['w'] / 2; fy = p['y'] + p['h']
    if n == 'lantern_post': GLOWS.append((fx, fy - 42, 34, (255, 200, 110), 62))
    elif n == 'lantern_ground': GLOWS.append((fx, fy - 12, 20, (255, 200, 110), 52))
    elif n.startswith('crystal'): GLOWS.append((fx, fy - 18, 28, (110, 235, 235) if 'violet' not in n else (170, 130, 240), 56))
    elif n.startswith('pedestal'): GLOWS.append((fx, fy - 40, 26, (120, 235, 235) if 'cyan' in n else (176, 136, 244), 52))
    elif n == 'fountain': GLOWS.append((fx, fy - 142, 26, (120, 240, 240), 62))
    elif n == 'small_fountain': GLOWS.append((fx, fy - 58, 18, (120, 240, 240), 50))
    elif n.startswith('case_'): GLOWS.append((fx, fy - 26, 26, (160, 230, 235), 38))
    elif n == 'b_enchant':
        for ox in (54, 199): GLOWS.append((p['x'] + ox, p['y'] + 112, 24, (176, 140, 240), 52))
    elif n == 'b_blacksmith':
        for ox in (62, 223): GLOWS.append((p['x'] + ox, p['y'] + 112, 22, (255, 190, 100), 55))
    elif n == 'b_premium':
        for ox in (18, 72, 192, 438): GLOWS.append((p['x'] + ox + 6, p['y'] + 14, 26, (110, 235, 235), 36))
    elif n == 'b_auction':
        pass
decor = np.zeros((GH, GW, 4), np.uint8)
glow_img = Image.new('RGBA', (GW, GH), (0, 0, 0, 0))
for (gx, gy, gr, gc, gp) in GLOWS:
    gr = int(gr); size = gr * 2 + 2
    g_im = radial_glow(size, size, gr, gr, gr, gc, gp, 4, 1.5)
    # additive accumulate through alpha_composite of coloured glows approximates add at low alpha
    blit(glow_img, g_im, int(gx - gr), int(gy - gr))

def add_blend(base, over):
    b = np.array(base).astype(np.int32); o = np.array(over).astype(np.int32)
    a = o[..., 3:4] / 255.0
    rgb = np.clip(b[..., :3] + o[..., :3] * a, 0, 255)
    out = b.copy(); out[..., :3] = rgb
    return Image.fromarray(out.astype(np.uint8), 'RGBA')
def mix_blend(base, over):
    out = base.copy(); out.alpha_composite(over); return out

final = add_blend(full, ground_light_img)
final = add_blend(final, sun_img)
final = add_blend(final, glow_img)
final = mix_blend(final, ambient_img)

# ------------------------------------------------------------------ export
def mk(p):
    os.makedirs(p, exist_ok=True); return p
if os.path.exists(OUT): shutil.rmtree(OUT)
for d in ('map/ground_layer', 'map/building_layer', 'map/prop_layer', 'map/lighting_layer', 'map/collision_layer', 'tilesets', 'effects/sunlight', 'effects/shadows', 'effects/water', 'effects/lighting',
          'buildings/auction_house', 'buildings/bank', 'buildings/blacksmith', 'buildings/merchant_shops', 'buildings/special_shops',
          'props/furniture', 'props/market', 'props/nature', 'props/lighting', 'props/decorations', 'documentation'): mk(f'{OUT}/{d}')

paths = {}
for n, im in A.items():
    if not isinstance(im, Image.Image): continue
    if n in BFOLDER: rel = f'buildings/{BFOLDER[n]}/{n}.png'
    elif n == 'gate': rel = 'buildings/special_shops/gate.png'
    else: rel = f'props/{folder_for(n)}/{n}.png'
    im.save(f'{OUT}/{rel}'); paths[n] = rel
for i, f in enumerate(fw_frames):
    f.save(f'{OUT}/effects/water/fountain_water_{i}.png')
for i, f in enumerate(pond_frames):
    f.save(f'{OUT}/effects/water/pond_water_{i}.png')
shadow_img.save(f'{OUT}/effects/shadows/shadow_layer.png')
sun_img.save(f'{OUT}/effects/sunlight/sunbeams.png'); ground_light_img.save(f'{OUT}/effects/sunlight/ground_lighting.png')
ambient_img.save(f'{OUT}/effects/sunlight/ambient_overlay.png'); glow_img.save(f'{OUT}/effects/lighting/decor_glow.png')
ground.save(f'{OUT}/map/ground_layer/ground_baked_reference.png')
final.save(f'{OUT}/documentation/grand_marketplace_full_map.png')
atlas.save(f'{OUT}/tilesets/ground.png')

json.dump({'width': MW, 'height': MH, 'tile_size': T, 'tiles': tmap}, open(f'{OUT}/map/ground_layer/ground_map.json', 'w'))
json.dump([{k: v for k, v in p.items() if k in ('name', 'node', 'x', 'y', 'sort', 'layer', 'w', 'h')} for p in P], open(f'{OUT}/map/prop_layer/placements.json', 'w'), indent=0)
json.dump(col, open(f'{OUT}/map/collision_layer/collision_rects.json', 'w'))
json.dump(NPC, open(f'{OUT}/map/prop_layer/npc_points.json', 'w'), indent=1)

import pickle
pickle.dump(dict(P=P, NPC=NPC, col=col, DECALS=DECALS, paths=paths, pond=(px0, py0, PW, PH), fo=(fo_x, fo_y), GLOWS=GLOWS, tmap=tmap, names=names, grid=grid), open('/home/claude/gen/_state.pkl', 'wb'))
final.resize((GW // 2, GH // 2), Image.NEAREST).save('/home/claude/gen/_full_half.png')
print('placed', len(P), 'npc', len(NPC), 'collisions', len(col), 'size', final.size)
