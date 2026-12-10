#!/usr/bin/env python3
"""Kiểm tra tĩnh dự án Godot (không cần engine). Chạy: python3 tools/validate_project.py
Kiểm tra: tham chiếu res:// hỏng, JSON hợp lệ, autoload tồn tại, file .gd trộn tab/space,
script mở trong .tscn tồn tại. Thoát mã 1 nếu có lỗi."""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
errors, warnings = [], []

files = []
for d, dirs, fs in os.walk("."):
    dirs[:] = [x for x in dirs if x not in (".git", ".godot")]
    files += [os.path.join(d, f) for f in fs]

refs = {}
for f in files:
    if f.endswith((".gd", ".tscn", ".tres", ".godot", ".cfg")):
        t = open(f, encoding="utf-8").read()
        for m in re.finditer(r'res://[^"\')\s\],]+', t):
            refs.setdefault(m.group(0), set()).add(f)
for r, srcs in sorted(refs.items()):
    if "%" in r or "<" in r:   # đường dẫn mẫu (format string), không kiểm tra tĩnh được
        continue
    path = r[len("res://"):]
    if path.endswith("/"):
        ok = os.path.isdir(path)
    else:
        ok = os.path.exists(path)
    if not ok:
        errors.append(f"tham chiếu hỏng {r} (trong {sorted(srcs)[0]})")

for f in files:
    if f.endswith(".json"):
        try:
            json.load(open(f, encoding="utf-8"))
        except Exception as e:
            errors.append(f"JSON lỗi {f}: {e}")
    if f.endswith(".gd"):
        tabs = spaces = 0
        for l in open(f, encoding="utf-8"):
            if l.startswith("\t"):
                tabs += 1
            elif l.startswith("    "):
                spaces += 1
        if tabs and spaces:
            errors.append(f"trộn tab và space trong {f}")

cfg = open("project.godot", encoding="utf-8").read()
for name, path in re.findall(r'^(\w+)="\*?(res://[^"]+)"', cfg, re.M):
    if not os.path.exists(path[6:]):
        errors.append(f"autoload {name} trỏ tới file không tồn tại: {path}")


# --- Kiểm tra dữ liệu nhân vật (data/heroes/*.json) ------------------------------------
EVENT_TYPES = {"projectile", "aoe", "telegraph", "motion", "invuln", "blink", "buff", "fx", "beam", "trail", "crystals"}
REQUIRED = {"projectile": ["speed", "range", "damage_mult", "radius", "pierce"],
            "aoe": ["radius", "damage_mult"], "telegraph": ["shape"], "motion": ["from", "to", "distance"],
            "invuln": ["from", "to"], "blink": ["distance"], "buff": ["mult", "duration"], "fx": ["name"], "beam": ["length", "width", "damage_mult"], "trail": ["damage_mult"], "crystals": ["radius"]}
AT_VALUES = {"self", "cast_point", "ahead"}
import glob
for hf in sorted(glob.glob("data/heroes/*.json")):
    h = json.load(open(hf, encoding="utf-8"))
    tag = os.path.basename(hf)
    for k in ["id", "name", "stats", "movement", "resource", "aim_assist", "default_slots", "basic", "skills"]:
        if k not in h:
            errors.append(f"{tag}: thiếu khoá '{k}'")
    if errors and any(tag in e for e in errors):
        continue
    slots = h["default_slots"]
    named = [x for x in slots if x]
    if len(slots) != 4 or len(set(named)) != len(named):
        errors.append(f"{tag}: default_slots phải có đúng 4 ô, id không trùng (ô trống là \"\")")
    for sid in named:
        if sid not in h["skills"]:
            errors.append(f"{tag}: default_slots chứa skill không tồn tại '{sid}'")
    aim = h["aim_assist"]
    if aim.get("range", 0) <= 0 or aim.get("homing_deg_per_sec", 0) <= 0:
        errors.append(f"{tag}: aim_assist cần range > 0 và homing_deg_per_sec > 0")
    for ev in h["basic"]["events"]:
        if ev["type"] == "projectile" and ev["range"] < aim["range"]:
            errors.append(f"{tag}: tầm đạn đánh thường ({ev['range']}) nhỏ hơn tầm tự ngắm ({aim['range']})")
    for sid, d in [("basic", h["basic"])] + list(h["skills"].items()):
        total = int(d.get("total_frames", 0))
        if total <= 0:
            errors.append(f"{tag}/{sid}: total_frames không hợp lệ")
        if not os.path.exists(f"luneth/ui/textures/icon_{d.get('icon','')}.png"):
            errors.append(f"{tag}/{sid}: thiếu icon_{d.get('icon','')}.png")
        for k in ("cooldown", "cost", "move_mult"):
            if k not in d:
                errors.append(f"{tag}/{sid}: thiếu '{k}'")
        if not d.get("events"):
            errors.append(f"{tag}/{sid}: không có events")
        for ev in d.get("events", []):
            t = ev.get("type")
            if t not in EVENT_TYPES:
                errors.append(f"{tag}/{sid}: event type lạ '{t}'"); continue
            for k in REQUIRED[t]:
                if k not in ev:
                    errors.append(f"{tag}/{sid}: event {t} thiếu '{k}'")
            frames = [ev[k] for k in ("frame", "from", "to") if k in ev]
            if "repeat" in ev:
                frames.append(ev["repeat"]["to"])
                if "frame" not in ev or ev["repeat"].get("every", 0) < 1:
                    errors.append(f"{tag}/{sid}: repeat cần 'frame' và every>=1")
            if not frames or any(f < 1 or f > total for f in frames):
                errors.append(f"{tag}/{sid}: event {t} có frame ngoài 1..{total}")
            if ev.get("at", "self") not in AT_VALUES:
                errors.append(f"{tag}/{sid}: 'at' không hợp lệ")
            if ev.get("at") == "cast_point" and "target" not in d:
                errors.append(f"{tag}/{sid}: dùng cast_point nhưng skill không có 'target'")
            if t == "projectile" and ev.get("pierce", 0) < -1:
                errors.append(f"{tag}/{sid}: pierce < -1")
        if int(d.get("cost", 0)) > h["resource"]["max"]:
            errors.append(f"{tag}/{sid}: cost vượt resource tối đa")
    lbl = h["resource"]["label"]
    if not os.path.exists(f"luneth/ui/textures/{lbl}.png"):
        errors.append(f"{tag}: thiếu nhãn {lbl}.png")
    if not os.path.exists(f"luneth/ui/textures/lbl_{h['name'].lower()}.png"):
        errors.append(f"{tag}: thiếu nhãn tên lbl_{h['name'].lower()}.png")
    if not os.path.exists(f"assets/characters/stand_in/{h['id']}_standin.png"):
        errors.append(f"{tag}: thiếu ảnh stand-in")
    print(f"{tag}: {len(h['skills'])} skill + đánh thường, slots={slots}, aim={aim['range']}px, homing={aim['homing_deg_per_sec']}°/s")

sd = json.load(open("luneth/data/skill_data.json", encoding="utf-8"))
known = set(sd["skills"]) | {"attack_1", "attack_2", "attack_3", "attack_4", "dash"}
for t in sd["combo"]["transitions"]:
    for x in t["from"] + [t["to"]]:
        if x not in known:
            errors.append(f"Luneth combo tham chiếu id không tồn tại: {x}")
for x in sd["combo"]["starters"]:
    if x not in known:
        errors.append(f"Luneth starters tham chiếu id không tồn tại: {x}")
print(f"Luneth: {len(sd['skills'])} skill, {len(sd['combo']['transitions'])} chuyển tiếp combo")

print(f"Đã quét {len(files)} file, {len(refs)} tham chiếu res://")
for w in warnings:
    print("CẢNH BÁO:", w)
for e in errors:
    print("LỖI:", e)
print("KẾT QUẢ:", "FAIL" if errors else "OK")
sys.exit(1 if errors else 0)
