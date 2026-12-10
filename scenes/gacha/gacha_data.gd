class_name GachaData
extends RefCounted
## Dữ liệu + luật quay gacha: tỉ lệ, bảo hiểm (pity), vật phẩm, lưu trạng thái.
## 10 lượt luôn đảm bảo ít nhất 1 vật phẩm SR trở lên; đủ PITY_MAX lượt chưa ra SSR thì lượt kế chắc chắn SSR.

const SAVE_PATH := "user://gacha.json"
const PITY_MAX := 90
const SOFT_PITY := 74            # từ lượt này tỉ lệ SSR tăng dần
const COST_SINGLE := 160
const ORDER := ["N", "R", "SR", "SSR"]

const RARITY := {
	"N": {"name": "Thường", "stars": 1, "color": Color("c8d0dc"), "rate": 0.50},
	"R": {"name": "Hiếm", "stars": 2, "color": Color("5ab4ff"), "rate": 0.35},
	"SR": {"name": "Cực Hiếm", "stars": 4, "color": Color("b672ff"), "rate": 0.13},
	"SSR": {"name": "Huyền Thoại", "stars": 5, "color": Color("ffcf6a"), "rate": 0.02},
}

# type quyết định hình biểu tượng vẽ trên thẻ: blade | gem | orb | crest
const ITEMS := [
	{"id": "astral_shard", "name": "Mảnh Tinh Thạch", "rarity": "N", "type": "gem"},
	{"id": "mana_vial", "name": "Bình Mana Nhỏ", "rarity": "N", "type": "orb"},
	{"id": "old_cloth", "name": "Vải Gió Cũ", "rarity": "N", "type": "crest"},
	{"id": "novice_blade", "name": "Kiếm Tập Sự", "rarity": "N", "type": "blade"},
	{"id": "wind_blade", "name": "Lưỡi Gió Xanh", "rarity": "R", "type": "blade"},
	{"id": "azure_gem", "name": "Ngọc Thanh Lam", "rarity": "R", "type": "gem"},
	{"id": "traveler_crest", "name": "Huy Hiệu Lữ Khách", "rarity": "R", "type": "crest"},
	{"id": "breath_orb", "name": "Cầu Hơi Thở", "rarity": "R", "type": "orb"},
	{"id": "moonlight_blade", "name": "Kiếm Nguyệt Quang", "rarity": "SR", "type": "blade"},
	{"id": "phantom_orb", "name": "Tinh Cầu Hư Ảnh", "rarity": "SR", "type": "orb"},
	{"id": "violet_soul", "name": "Hồn Ngọc Tím", "rarity": "SR", "type": "gem"},
	{"id": "galaxy_shield", "name": "Khiên Tinh Hà", "rarity": "SR", "type": "crest"},
	{"id": "zephyr_edge", "name": "Zephyr Edge", "rarity": "SSR", "type": "blade"},
	{"id": "astral_fang", "name": "Astral Fang", "rarity": "SSR", "type": "blade"},
	{"id": "spirit_crown", "name": "Vương Miện Tinh Linh", "rarity": "SSR", "type": "crest"},
	{"id": "astralis_heart", "name": "Tâm Ngọc Astralis", "rarity": "SSR", "type": "gem"},
]

static func cost(count: int) -> int:
	return COST_SINGLE * count

static func default_state() -> Dictionary:
	return {"gems": 3200, "pity": 0, "inv": {}}

static func load_state() -> Dictionary:
	var st := default_state()
	if FileAccess.file_exists(SAVE_PATH):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if typeof(data) == TYPE_DICTIONARY:
			st["gems"] = int(data.get("gems", st["gems"]))
			st["pity"] = int(data.get("pity", 0))
			if typeof(data.get("inv", {})) == TYPE_DICTIONARY:
				st["inv"] = data["inv"]
	return st

static func save_state(st: Dictionary) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(st))

static func ssr_rate(pity: int) -> float:
	var r: float = RARITY["SSR"]["rate"]
	if pity >= SOFT_PITY:
		r += float(pity - SOFT_PITY + 1) * 0.06
	return minf(r, 1.0)

static func roll_rarity(pity: int, rng: RandomNumberGenerator, min_rarity := "N") -> String:
	if pity + 1 >= PITY_MAX:
		return "SSR"
	if rng.randf() < ssr_rate(pity):
		return "SSR"
	var y := rng.randf()   # chia phần còn lại theo tỉ lệ tương đối SR : R : N = 13 : 35 : 50
	var out := "N"
	if y < 0.13:
		out = "SR"
	elif y < 0.48:
		out = "R"
	if min_rarity == "SR" and (out == "N" or out == "R"):
		out = "SR"
	return out

## Quay `count` lượt: cập nhật pity + kho đồ trong `state`, trả về danh sách vật phẩm (có "rarity" và "new").
## Việc trừ Tinh Thạch do nơi gọi xử lý.
static func pull(state: Dictionary, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var out: Array = []
	var has_sr := false
	for i in count:
		var min_r := "SR" if (count >= 10 and i == count - 1 and not has_sr) else "N"
		var rar := roll_rarity(int(state["pity"]), rng, min_r)
		state["pity"] = 0 if rar == "SSR" else int(state["pity"]) + 1
		if rar == "SR" or rar == "SSR":
			has_sr = true
		var pool: Array = ITEMS.filter(func(it: Dictionary) -> bool: return it["rarity"] == rar)
		var item: Dictionary = (pool[rng.randi() % pool.size()] as Dictionary).duplicate()
		var inv: Dictionary = state["inv"]
		item["new"] = not inv.has(item["id"])
		inv[item["id"]] = int(inv.get(item["id"], 0)) + 1
		out.append(item)
	return out
