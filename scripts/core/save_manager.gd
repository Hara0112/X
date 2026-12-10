extends Node
## Lưu / nạp tiến trình có version, checksum, bản sao lưu và migration.
## Settings vẫn do GameState quản lý (settings.cfg) - file này chỉ giữ tiến trình game.
##
## Định dạng file: {"version": int, "checksum": sha256(payload_json), "payload_json": String}
## payload_json là chuỗi JSON của `data`; checksum tính trên chính chuỗi đó nên không bị
## lệch do JSON đọc số nguyên thành số thực.
## LƯU Ý: sau khi nạp, mọi số trong `data` là float. Nơi dùng phải ép int() cho ID/số lượng.

signal save_completed
signal save_failed(reason: String)
signal load_failed(reason: String)

const SAVE_VERSION := 1

var file_prefix: String = "user://save_slot_"   # test có thể đổi sang prefix khác
var slot: int = 1
var data: Dictionary = {}


func _ready() -> void:
	if data.is_empty():
		data = default_data()


func main_path(slot_id: int = -1) -> String:
	return "%s%d.json" % [file_prefix, slot if slot_id < 0 else slot_id]


func has_save(slot_id: int = -1) -> bool:
	return FileAccess.file_exists(main_path(slot_id)) or FileAccess.file_exists(main_path(slot_id) + ".bak")


func default_data() -> Dictionary:
	var characters := {}
	for hero_id in HeroData.ORDER:
		characters[hero_id] = {
			"level": 1, "exp": 0, "skill_points": 0,
			"skills": {},                       # skill_id -> level (1..100)
			"loadout": ["", "", "", ""],        # 4 ô skill hoạt động
			"equipment": {},                    # slot -> item uid
		}
	return {
		"profile": {"name": "Wanderer", "selected_hero": "assassin", "created_unix": 0, "play_seconds": 0},
		"characters": characters,
		"inventory": {"gold": 0, "next_uid": 1, "items": [], "gems": {}, "materials": {}},
		"progress": {
			"tower": {"highest_floor": 0, "bosses_defeated": [], "keys": {}},
			"dungeons": {},
			"world": {"seed": 0, "max_distance": 0, "events_done": []},
			"quests": {},
		},
	}


## Ghi file an toàn: ghi .tmp -> sao lưu bản cũ thành .bak -> đổi tên .tmp thành file chính.
func save_game() -> bool:
	var path := main_path()
	var payload_json := JSON.stringify(data, "", true)
	var envelope := {
		"version": SAVE_VERSION,
		"checksum": payload_json.sha256_text(),
		"payload_json": payload_json,
	}
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return _fail_save("Không mở được file tạm (%d)" % FileAccess.get_open_error())
	f.store_string(JSON.stringify(envelope))
	f.close()
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		return _fail_save("Không đổi tên file lưu (lỗi %d)" % err)
	save_completed.emit()
	return true


## Nạp slot. Thử file chính, rồi .bak. Trả false nếu cả hai hỏng/không có (data giữ mặc định).
func load_game(slot_id: int = -1) -> bool:
	if slot_id >= 0:
		slot = slot_id
	var path := main_path()
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var result := _read_envelope(candidate)
		if result.has("data"):
			data = result["data"]
			return true
		push_warning("SaveManager: %s bị bỏ qua (%s)" % [candidate, result.get("error", "?")])
	data = default_data()
	if has_save():
		load_failed.emit("Tất cả bản lưu đều hỏng, dùng dữ liệu mặc định")
	return false


func _read_envelope(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var env: Variant = JSON.parse_string(text)
	if not (env is Dictionary):
		return {"error": "không phải JSON"}
	if not (env.has("version") and env.has("checksum") and env.has("payload_json")):
		return {"error": "thiếu trường bắt buộc"}
	var payload_json: String = str(env["payload_json"])
	if payload_json.sha256_text() != str(env["checksum"]):
		return {"error": "sai checksum"}
	var version := int(env["version"])
	if version > SAVE_VERSION:
		return {"error": "bản lưu từ phiên bản mới hơn (%d)" % version}
	var payload: Variant = JSON.parse_string(payload_json)
	if not (payload is Dictionary):
		return {"error": "payload hỏng"}
	var migrated := migrate(payload, version)
	return {"data": merge_defaults(default_data(), migrated)}


## Nâng cấp dữ liệu từ from_version lên SAVE_VERSION, từng bậc một.
func migrate(payload: Dictionary, from_version: int) -> Dictionary:
	var d := payload
	var v := from_version
	while v < SAVE_VERSION:
		match v:
			0:
				d = _migrate_0_to_1(d)
			_:
				push_error("SaveManager: không có migration từ version %d" % v)
				break
		v += 1
	return d


func _migrate_0_to_1(d: Dictionary) -> Dictionary:
	# v0 (thử nghiệm) lưu "gold" ở gốc; v1 đặt trong inventory.
	if d.has("gold"):
		var inv: Dictionary = d.get("inventory", {})
		inv["gold"] = d["gold"]
		d["inventory"] = inv
		d.erase("gold")
	return d


## Bổ sung khoá còn thiếu từ defaults (đệ quy) mà không ghi đè giá trị đã có.
static func merge_defaults(defaults: Dictionary, loaded: Dictionary) -> Dictionary:
	var out := loaded.duplicate(true)
	for key in defaults:
		if not out.has(key):
			out[key] = defaults[key]
		elif defaults[key] is Dictionary and out[key] is Dictionary:
			out[key] = merge_defaults(defaults[key], out[key])
	return out


func _fail_save(reason: String) -> bool:
	push_error("SaveManager: " + reason)
	save_failed.emit(reason)
	return false
