import os, json, pickle, shutil
from PIL import Image, ImageDraw, ImageFont
from common import *
import props, tiles
from layout import *

OUT = '/home/claude/astral_legends/grand_marketplace'
RES = 'res://grand_marketplace/'
S = pickle.load(open('/home/claude/gen/_state.pkl', 'rb'))
P, NPC, col, DECALS, paths, pond, fo, tmap, names, grid = S['P'], S['NPC'], S['col'], S['DECALS'], S['paths'], S['pond'], S['fo'], S['tmap'], S['names'], S['grid']
px0, py0, PW, PH = pond

# ---------------------------------------------------------------- extra tilesets
def cvt(): return Cv(32, 32)
def arch_atlas():
    a = Image.new('RGBA', (16 * 32, 4 * 32), (0, 0, 0, 0)); rng = random.Random(5); names_ = {}
    def put(c, r, im, n): a.alpha_composite(im, (c * 32, r * 32)); names_[n] = (c, r)
    for i in range(4):
        cv = cvt(); stone_blocks(cv, 0, 0, 32, 32, R['warm'], random.Random(10 + i), (9, 14), 8); put(i, 0, cv.im, f'wall_warm_{i}')
    for i in range(2):
        cv = cvt(); stone_blocks(cv, 0, 0, 32, 32, R['stone'], random.Random(20 + i), (9, 14), 8); put(4 + i, 0, cv.im, f'wall_stone_{i}')
    for i in range(2):
        cv = cvt(); cv.rect(0, 0, 32, 32, R['plaster'][2]); [cv.px(rng.randrange(32), rng.randrange(32), R['plaster'][1]) for _ in range(40)]; put(6 + i, 0, cv.im, f'plaster_{i}')
    for j, rn in enumerate(('roof_red', 'roof_green', 'roof_slate', 'roof_brown')):
        for lit in (1, 0):
            cv = cvt(); shingles(cv, 0, 0, 32, 32, R[rn], random.Random(30 + j), lit=lit); put(j * 2 + (1 - lit), 1, cv.im, f'{rn}_{"lit" if lit else "mid"}')
    for i in range(2):
        cv = cvt(); planks(cv, 0, 0, 32, 32, R['wood'], random.Random(40 + i), False, 8); put(i, 2, cv.im, f'plank_h_{i}')
    for i in range(2):
        cv = cvt(); planks(cv, 0, 0, 32, 32, R['wood'], random.Random(50 + i), True, 6); put(2 + i, 2, cv.im, f'plank_v_{i}')
    cv = cvt(); cv.rect(0, 12, 32, 8, R['dwood'][2]); cv.hl(0, 12, 32, R['dwood'][3]); cv.hl(0, 19, 32, R['dwood'][0]); put(4, 2, cv.im, 'beam_h')
    cv = cvt(); cv.rect(12, 0, 8, 32, R['dwood'][2]); cv.vl(12, 0, 32, R['dwood'][3]); cv.vl(19, 0, 32, R['dwood'][0]); put(5, 2, cv.im, 'beam_v')
    cv = cvt(); planks(cv, 0, 0, 32, 32, R['dwood'], random.Random(60), True, 8); put(6, 2, cv.im, 'dark_wood')
    cv = cvt(); cv.rect(0, 0, 32, 32, R['iron'][2]); cv.hl(0, 0, 32, R['iron'][4]); [cv.px(4 + k * 8, 4, R['iron'][4]) for k in range(4)]; put(7, 2, cv.im, 'iron_plate')
    cv = cvt()
    for i in range(3): cv.rect(0, i * 10 + 2, 32, 8, R['stone'][3 - i % 2]); cv.hl(0, i * 10 + 2, 32, R['stone'][4]); cv.hl(0, i * 10 + 9, 32, R['stone'][0])
    put(0, 3, cv.im, 'stairs')
    cv = cvt(); cv.rect(9, 0, 14, 32, R['warm'][3]); cv.vl(9, 0, 32, R['warm'][4]); cv.vl(22, 0, 32, R['warm'][0]); cv.vl(14, 0, 32, R['warm'][2]); cv.vl(18, 0, 32, R['warm'][1]); put(1, 3, cv.im, 'column_shaft')
    cv = cvt(); cv.rect(5, 18, 22, 6, R['warm'][3]); cv.hl(5, 18, 22, R['warm'][4]); cv.hl(5, 23, 22, R['warm'][0]); cv.rect(9, 24, 14, 8, R['warm'][2]); put(2, 3, cv.im, 'column_cap')
    cv = cvt(); cv.rect(9, 0, 14, 12, R['warm'][2]); cv.rect(5, 12, 22, 8, R['warm'][3]); cv.hl(5, 12, 22, R['warm'][4]); cv.hl(5, 19, 22, R['warm'][0]); put(3, 3, cv.im, 'column_base')
    cv = cvt(); cv.rect(6, 4, 20, 26, R['dwood'][2]); cv.rect(8, 6, 16, 22, (86, 122, 148, 255)); cv.vl(16, 6, 22, R['dwood'][1]); cv.hl(8, 17, 16, R['dwood'][1]); cv.px(9, 7, R['white'][4]); put(4, 3, cv.im, 'window')
    cv = cvt(); cv.rect(2, 4, 8, 26, R['green'][2]); cv.vl(2, 4, 26, R['green'][3]); cv.rect(22, 4, 8, 26, R['green'][2]); cv.vl(29, 4, 26, R['green'][0]); put(5, 3, cv.im, 'shutters')
    cv = cvt(); planks(cv, 4, 2, 24, 30, R['wood'], random.Random(70), True, 6); cv.rect(4, 8, 24, 3, R['iron'][2]); cv.rect(4, 22, 24, 3, R['iron'][2]); put(6, 3, cv.im, 'door_panel')
    cv = cvt(); [cv.rect(4 + k * 6, 2, 2, 28, R['iron'][2]) for k in range(5)]; cv.hl(2, 4, 28, R['iron'][3]); cv.hl(2, 26, 28, R['iron'][3]); put(7, 3, cv.im, 'iron_bars')
    return a, names_

def deco_atlas():
    a = Image.new('RGBA', (16 * 32, 2 * 32), (0, 0, 0, 0)); nm = {}
    def put(c, r, im, n): a.alpha_composite(im, (c * 32, r * 32)); nm[n] = (c, r)
    for i in range(3):
        cv = cvt(); rng = random.Random(80 + i)
        for _ in range(7):
            x, y = rng.randrange(3, 28), rng.randrange(4, 26)
            for k, c in enumerate((R['grass'][4], R['grass'][3], R['grass'][1])): cv.px(x + (k % 2), y + k, c)
        put(i, 0, cv.im, f'grass_tuft_{i}')
    for i in range(2):
        cv = cvt(); rng = random.Random(90 + i)
        for _ in range(5):
            x, y = rng.randrange(3, 27), rng.randrange(3, 27); cv.rect(x, y, 3, 2, R['stone'][3]); cv.px(x, y, R['stone'][4]); cv.hl(x, y + 2, 3, R['stone'][0])
        put(3 + i, 0, cv.im, f'pebbles_{i}')
    for i in range(2):
        cv = cvt(); rng = random.Random(100 + i)
        for _ in range(8):
            x, y = rng.randrange(3, 28), rng.randrange(3, 28); c = rng.choice([R['pink'][3], R['white'][3], R['pink'][4]]); cv.px(x, y, c); cv.px(x + 1, y, c)
        put(5 + i, 0, cv.im, f'petals_{i}')
    for i in range(2):
        cv = cvt(); rng = random.Random(110 + i)
        for _ in range(6):
            x, y = rng.randrange(3, 28), rng.randrange(3, 28); c = rng.choice([R['orange'][2], R['yellow'][2], R['leaf'][2]]); cv.px(x, y, c); cv.px(x + 1, y, c); cv.px(x + 1, y + 1, R['dirt'][1])
        put(7 + i, 0, cv.im, f'leaves_{i}')
    cv = cvt(); cv.ell(3, 10, 26, 12, R['water'][1]); cv.ell(4, 11, 24, 9, R['water'][2]); cv.hl(8, 13, 8, R['water'][4]); put(9, 0, cv.im, 'puddle')
    cv = cvt(); x, y = 2, 14
    rng = random.Random(120)
    while x < 30: cv.px(x, y, R['stone'][0]); cv.px(x, y + 1, R['stone'][1]); x += 1; y = max(4, min(26, y + rng.choice([-1, 0, 0, 1])))
    put(10, 0, cv.im, 'crack')
    cv = cvt(); [cv.px(rng.randrange(32), rng.randrange(32), R['leaf'][2]) for rng in [random.Random(130)] for _ in range(30)]; put(11, 0, cv.im, 'moss')
    cv = cvt(); [cv.px(random.Random(140 + k).randrange(4, 28), random.Random(150 + k).randrange(4, 28), R['yellow'][3]) for k in range(10)]; put(12, 0, cv.im, 'straw')
    return a, nm
arch, arch_n = arch_atlas(); deco, deco_n = deco_atlas()
arch.save(f'{OUT}/tilesets/architecture.png'); deco.save(f'{OUT}/tilesets/decorations.png')

def tres(png, cols, rows, fname):
    L = [f'[gd_resource type="TileSet" load_steps=3 format=3]', '', f'[ext_resource type="Texture2D" path="{RES}tilesets/{png}" id="1"]', '',
         '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_1"]', 'texture = ExtResource("1")', 'texture_region_size = Vector2i(32, 32)']
    for r in range(rows):
        for c in range(cols): L.append(f'{c}:{r}/0 = 0')
    L += ['', '[resource]', 'tile_size = Vector2i(32, 32)', 'sources/0 = SubResource("TileSetAtlasSource_1")', '']
    open(f'{OUT}/tilesets/{fname}', 'w').write('\n'.join(L))
tres('ground.png', 16, 6, 'ground_tileset.tres'); tres('architecture.png', 16, 4, 'architecture_tileset.tres'); tres('decorations.png', 16, 2, 'decorations_tileset.tres')

# ---------------------------------------------------------------- scripts
open(f'{OUT}/map/ground_layer/ground_builder.gd', 'w').write('''extends TileMapLayer
## Fills the ground from ground_map.json (64x48 tiles, 32 px) using ground_tileset.tres.
## Re-run tools/marketplace_generator to regenerate the JSON, or edit cells in code/editor afterwards.

const MAP_JSON := "res://grand_marketplace/map/ground_layer/ground_map.json"
const TILESET := "res://grand_marketplace/tilesets/ground_tileset.tres"

func _ready() -> void:
    tile_set = load(TILESET)
    var data = JSON.parse_string(FileAccess.get_file_as_string(MAP_JSON))
    if typeof(data) != TYPE_DICTIONARY:
        push_error("ground_map.json missing or invalid")
        return
    var rows: Array = data["tiles"]
    for y in rows.size():
        var row: Array = rows[y]
        for x in row.size():
            set_cell(Vector2i(x, y), 0, Vector2i(int(row[x][0]), int(row[x][1])))
''')
open(f'{OUT}/map/prop_layer/interaction_point.gd', 'w').write('''class_name InteractionPoint
extends Area2D
## Marks where a merchant NPC stands (npc_position) and the zone where the player can interact.

signal player_entered(point: InteractionPoint)
signal player_exited(point: InteractionPoint)

@export var npc_id := ""
@export var display_name := ""
@export var service := ""
@export var npc_position := Vector2.ZERO  # global position for the NPC sprite

var player_inside := false

func _ready() -> void:
    collision_layer = 0
    collision_mask = 2
    add_to_group("interaction_points")
    body_entered.connect(func(_b: Node2D) -> void:
        player_inside = true
        player_entered.emit(self))
    body_exited.connect(func(_b: Node2D) -> void:
        player_inside = false
        player_exited.emit(self))
''')
open(f'{OUT}/map/marketplace_test.gd', 'w').write('''extends Node2D
## Drops Luneth into the marketplace at the gate and limits the camera to the map.

const MAP_SIZE := Vector2i(2048, 1536)

@onready var market: Node2D = $GrandMarketplace

func _ready() -> void:
    var luneth: LunethController = preload("res://luneth/scenes/luneth.tscn").instantiate()
    var sorted: Node2D = market.get_node("Sorted")
    sorted.add_child(luneth)
    luneth.global_position = sorted.get_node("PlayerSpawn").global_position
    var cam: Camera2D = luneth.get_node("Camera2D")
    cam.limit_left = 0
    cam.limit_top = 0
    cam.limit_right = MAP_SIZE.x
    cam.limit_bottom = MAP_SIZE.y
    for p in get_tree().get_nodes_in_group("interaction_points"):
        p.player_entered.connect(func(pt: InteractionPoint) -> void: print("[Interaction] ", pt.display_name, " (", pt.service, ")"))
''')
open(f'{OUT}/map/marketplace_test.tscn', 'w').write('''[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://grand_marketplace/map/marketplace_test.gd" id="1"]
[ext_resource type="PackedScene" path="res://grand_marketplace/map/grand_marketplace.tscn" id="2"]

[node name="MarketplaceTest" type="Node2D"]
script = ExtResource("1")

[node name="GrandMarketplace" parent="." instance=ExtResource("2")]
''')

# ---------------------------------------------------------------- main scene
ext = {}; ext_lines = []
def X(path, typ):
    if path not in ext:
        ext[path] = str(len(ext) + 1); ext_lines.append(f'[ext_resource type="{typ}" path="{RES}{path}" id="{ext[path]}"]' if not path.startswith('res://') else f'[ext_resource type="{typ}" path="{path}" id="{ext[path]}"]')
    return f'ExtResource("{ext[path]}")'
subs = []; sub_ids = {}
def SUB(key, block):
    if key not in sub_ids:
        sub_ids[key] = f'sub_{len(sub_ids) + 1}'; subs.append(f'[sub_resource type="{block[0]}" id="{sub_ids[key]}"]\n' + '\n'.join(block[1:]) + '\n')
    return f'SubResource("{sub_ids[key]}")'
body = []
def node(name, typ, parent, **props_):
    L = [f'[node name="{name}" type="{typ}"' + (f' parent="{parent}"' if parent else '') + ']']
    for k, v in props_.items(): L.append(f'{k} = {v}')
    body.append('\n'.join(L) + '\n')

gb = X('map/ground_layer/ground_builder.gd', 'Script'); ip = X('map/prop_layer/interaction_point.gd', 'Script')
mat_add = SUB('mat_add', ('CanvasItemMaterial', 'blend_mode = 1'))
node('GrandMarketplace', 'Node2D', None)
node('GroundLayer', 'TileMapLayer', '.', script=gb)
node('GroundDecals', 'Node2D', '.')
def sprite(name, parent, tex, x, y, offset_y=0, **kw):
    d = dict(position=f'Vector2({x}, {y})', centered='false', texture=tex)
    if offset_y: d['offset'] = f'Vector2(0, {offset_y})'
    d.update(kw); node(name, 'Sprite2D', parent, **d)
# pond animation
pond_sf = SUB('pond_sf', ('SpriteFrames', 'animations = [{\n"frames": [' + ', '.join(f'{{\n"duration": 1.0,\n"texture": {X(f"effects/water/pond_water_{i}.png", "Texture2D")}\n}}' for i in range(4)) + '],\n"loop": true,\n"name": &"default",\n"speed": 3.0\n}]'))
node('PondWater', 'AnimatedSprite2D', 'GroundDecals', position=f'Vector2({px0 * 32}, {py0 * 32})', centered='false', sprite_frames=pond_sf, autoplay='"default"')
for d in DECALS: sprite(d['node'], 'GroundDecals', X(paths[d['name']], 'Texture2D'), d['x'], d['y'])
sprite('ShadowLayer', '.', X('effects/shadows/shadow_layer.png', 'Texture2D'), 0, 0)
node('Sorted', 'Node2D', '.', y_sort_enabled='true')
node('PlayerSpawn', 'Marker2D', 'Sorted', position='Vector2(1024, 1272)')
fw_sf = SUB('fw_sf', ('SpriteFrames', 'animations = [{\n"frames": [' + ', '.join(f'{{\n"duration": 1.0,\n"texture": {X(f"effects/water/fountain_water_{i}.png", "Texture2D")}\n}}' for i in range(4)) + '],\n"loop": true,\n"name": &"default",\n"speed": 4.0\n}]'))
for p in sorted(P, key=lambda q: q['sort']):
    nm = p['node']; tex = X(paths[p['name']], 'Texture2D')
    sprite(nm, 'Sorted', tex, p['x'], p['sort'], p['y'] - p['sort'])
    if p['name'] == 'fountain':
        node('Water', 'AnimatedSprite2D', f'Sorted/{nm}', position=f'Vector2(0, {p["y"] - p["sort"]})', centered='false', sprite_frames=fw_sf, autoplay='"default"')
node('Interactions', 'Node2D', '.')
for n in NPC:
    rx, ry, rw, rh = n['rect']; cx, cy = (rx + rw / 2) * 32, (ry + rh / 2) * 32
    nid = 'NPC_' + n['id']
    node(nid, 'Area2D', 'Interactions', position=f'Vector2({cx}, {cy})', collision_layer='0', collision_mask='2', script=ip, npc_id=f'"{n["id"]}"', display_name=f'"{n["name"]}"', service=f'"{n["service"]}"', npc_position=f'Vector2({n["x"] * 32}, {n["y"] * 32})')
    node('CollisionShape2D', 'CollisionShape2D', f'Interactions/{nid}', shape=SUB(f'ri_{rw}_{rh}', ('RectangleShape2D', f'size = Vector2({rw * 32}, {rh * 32})')))
    node('NpcSpot', 'Marker2D', f'Interactions/{nid}', position=f'Vector2({n["x"] * 32 - cx}, {n["y"] * 32 - cy})')
node('Collision', 'StaticBody2D', '.', collision_layer='1', collision_mask='0')
for i, (x, y, w, h) in enumerate(col):
    node(f'c{i}', 'CollisionShape2D', 'Collision', position=f'Vector2({x + w / 2}, {y + h / 2})', shape=SUB(f'rc_{w}_{h}', ('RectangleShape2D', f'size = Vector2({w}, {h})')))
node('LightingLayer', 'Node2D', '.', z_index='10')
sprite('GroundLighting', 'LightingLayer', X('effects/sunlight/ground_lighting.png', 'Texture2D'), 0, 0, material=mat_add)
sprite('SunBeams', 'LightingLayer', X('effects/sunlight/sunbeams.png', 'Texture2D'), 0, 0, material=mat_add)
sprite('DecorGlow', 'LightingLayer', X('effects/lighting/decor_glow.png', 'Texture2D'), 0, 0, material=mat_add)
sprite('AmbientOverlay', 'LightingLayer', X('effects/sunlight/ambient_overlay.png', 'Texture2D'), 0, 0)
steps = len(ext_lines) + len(subs) + 1
head = f'[gd_scene load_steps={steps + 1} format=3]\n\n' + '\n'.join(ext_lines) + '\n\n' + '\n'.join(subs) + '\n'
open(f'{OUT}/map/grand_marketplace.tscn', 'w').write(head + '\n'.join(body))
# data copies
shutil.copy(f'{OUT}/documentation/grand_marketplace_full_map.png', f'{OUT}/map/lighting_layer/full_map_reference.png')

# project main scene
pg = open('/home/claude/astral_legends/project.godot').read()
pg = pg.replace('run/main_scene="res://main.tscn"', 'run/main_scene="res://grand_marketplace/map/marketplace_test.tscn"')
open('/home/claude/astral_legends/project.godot', 'w').write(pg)

# ---------------------------------------------------------------- documentation
open(f'{OUT}/documentation/tile_dimensions.txt', 'w').write('''GRAND MARKETPLACE - DIMENSIONS
Base tile: 32x32 px. Map: 64x48 tiles = 2048x1536 px.
Camera/viewport: 640x360 (viewport stretch, nearest filtering, pixel snapping on).
Light direction: top-left (north-west); shadows fall to the south-east.
Sprite pivot: bottom-centre for props and buildings. In the scene each Sprite2D node sits at (left, sort_y) with centered=false and an
offset so the Sorted node (y_sort_enabled) orders objects by their foot line. Stalls are split into *_back (canopy + back wall, sorts behind
NPCs) and *_counter (counter + goods, sorts in front of NPCs) so a merchant NPC stands between them (NpcSpot marker).
Tilesets (32x32 cells, 16 columns):
  ground.png (16x6): row0 grass/flowers/dirt; row1 paving A (0-3), paving B (4-7), inlays; row2 paving A curb variants by 4-bit mask (N=1,E=2,S=4,W=8 = neighbour is NOT paving);
  row3 paving B curbs; row4 pond water + stone shore by the same mask; row5 wood floor (0-3), hedge (4-7).
  architecture.png (16x4): wall, plaster, roof, plank, beam, stairs, column, window, shutter, door, bars modules.
  decorations.png (16x2): transparent floor details (tufts, pebbles, petals, leaves, puddle, crack, moss, straw).
Layers (bottom to top): GroundLayer (TileMapLayer) > GroundDecals (+ animated pond) > ShadowLayer > Sorted (buildings, props, fountain + animated water, Luneth) > LightingLayer (z=10: ground light, sunbeams, glows = additive; ambient = normal blend).
Collision: StaticBody2D "Collision" on physics layer 1 (world). Interactions: Area2D (InteractionPoint) on mask 2 (player).
''')
rows = ['path | size | pivot | note']
for n, rel in sorted(paths.items(), key=lambda kv: kv[1]):
    im = Image.open(f'{OUT}/{rel}'); rows.append(f'{rel} | {im.width}x{im.height} | bottom-centre | {n}')
rows += ['effects/water/fountain_water_0..3.png | 140x150 | overlay on fountain.png | 4-frame loop', f'effects/water/pond_water_0..3.png | {PW}x{PH} | map px ({px0*32},{py0*32}) | 4-frame loop',
         'effects/shadows/shadow_layer.png | 2048x1536 | map origin | baked soft shadows (light from NW)', 'effects/sunlight/ground_lighting.png | 2048x1536 | additive', 'effects/sunlight/sunbeams.png | 2048x1536 | additive',
         'effects/sunlight/ambient_overlay.png | 2048x1536 | normal (warm tint + vignette)', 'effects/lighting/decor_glow.png | 2048x1536 | additive (lanterns, forge, crystals)']
open(f'{OUT}/documentation/asset_manifest.txt', 'w').write('\n'.join(rows) + '\n')
json.dump(NPC, open(f'{OUT}/documentation/npc_interaction_points.json', 'w'), indent=1)

# layout diagram
full = Image.open(f'{OUT}/documentation/grand_marketplace_full_map.png').convert('RGBA')
lay = full.resize((1024, 768), Image.LANCZOS); ov = Image.new('RGBA', lay.size, (0, 0, 0, 0)); d = ImageDraw.Draw(ov)
try: f1 = ImageFont.load_default(size=15); f2 = ImageFont.load_default(size=11)
except Exception: f1 = f2 = ImageFont.load_default()
DIST = [('A', 'Central Plaza', (23.5, 15.5, 40.5, 32.5), (255, 220, 120)), ('B', 'General Goods', (3, 36, 20, 46), (255, 130, 90)), ('C', 'Weapon / Armor / Forge', (3, 15, 20, 33), (230, 90, 90)),
        ('D', 'Rare Equipment Exchange', (45, 3, 60, 12), (130, 200, 255)), ('E', 'Player Trading Center', (22, 34, 42, 46), (120, 230, 160)), ('F', 'Auction House', (23, 2, 41, 12), (255, 170, 60)),
        ('G', 'Bank & Storage', (3, 3, 20, 12), (190, 190, 255)), ('H', 'Enchant & Special', (44, 14, 61, 22), (200, 140, 255)), ('I', 'Rest & Social', (44, 26, 62, 46), (140, 230, 120)), ('J', 'Gate', (25, 43, 39, 48), (255, 255, 255))]
for k, nm, (x0, y0, x1, y1), c in DIST:
    d.rectangle([x0 * 16, y0 * 16, x1 * 16, y1 * 16], fill=c + (46,), outline=c + (230,), width=2)
    d.text((x0 * 16 + 6, y0 * 16 + 4), f'{k}  {nm}', font=f1, fill=(20, 20, 20, 255), stroke_width=2, stroke_fill=c + (255,))
for i, n in enumerate(NPC):
    x, y = n['x'] * 16, n['y'] * 16; d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(230, 40, 40, 255), outline=(255, 255, 255, 255)); d.text((x + 7, y - 6), str(i + 1), font=f2, fill=(255, 255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0, 255))
lay.alpha_composite(ov)
leg = Image.new('RGBA', (1024, 20 * 10 + 20), (24, 24, 30, 255)); ld = ImageDraw.Draw(leg)
for i, n in enumerate(NPC): ld.text((8 + (i // 9) * 340, 6 + (i % 9) * 20), f'{i+1}. {n["name"]}  ({n["x"]:.1f}, {n["y"]:.1f})', font=f2, fill=(235, 235, 235, 255))
sheet = Image.new('RGBA', (1024, 768 + leg.height), (0, 0, 0, 255)); sheet.alpha_composite(lay, (0, 0)); sheet.alpha_composite(leg, (0, 768)); sheet.save(f'{OUT}/documentation/map_layout.png')
print('exported; scene nodes', len(body), 'ext', len(ext_lines), 'subs', len(subs))
