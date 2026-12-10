extends RefCounted
## Kiểm thử SaveManager: round trip, checksum, bản sao lưu, migration, merge mặc định.

const SaveScript := preload("res://scripts/core/save_manager.gd")


func _make() -> Node:
	var sm: Node = SaveScript.new()
	sm.file_prefix = "user://test_slot_"
	sm.data = sm.default_data()
	return sm


func _cleanup(sm: Node) -> void:
	var p: String = sm.main_path()
	for f in [p, p + ".bak", p + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func run(t) -> void:
	var sm := _make()
	_cleanup(sm)

	# 1) Mặc định đủ 3 nhân vật, mỗi người 4 ô loadout
	var chars: Dictionary = sm.data["characters"]
	t.check(chars.size() == 3 and chars.has("assassin") and chars.has("archer") and chars.has("mage"), "default_data có 3 nhân vật")
	t.check(chars["assassin"]["loadout"].size() == 4, "loadout mặc định có 4 ô")

	# 2) Round trip
	sm.data["inventory"]["gold"] = 12345
	sm.data["characters"]["mage"]["skills"]["mage_fireball"] = 37
	t.check(sm.save_game(), "save_game thành công")
	sm.data = sm.default_data()
	t.check(sm.load_game(), "load_game thành công")
	t.check(int(sm.data["inventory"]["gold"]) == 12345, "gold giữ nguyên sau khi nạp")
	t.check(int(sm.data["characters"]["mage"]["skills"]["mage_fireball"]) == 37, "cấp skill giữ nguyên")

	# 3) Lưu lần 2 tạo .bak, hỏng file chính => nạp từ .bak
	sm.data["inventory"]["gold"] = 999
	t.check(sm.save_game(), "save lần 2 thành công")
	t.check(FileAccess.file_exists(sm.main_path() + ".bak"), "có file .bak sau lần lưu thứ 2")
	var f := FileAccess.open(sm.main_path(), FileAccess.WRITE)
	f.store_string("{ day la file hong")
	f.close()
	t.check(sm.load_game(), "file chính hỏng vẫn nạp được từ .bak")
	t.check(int(sm.data["inventory"]["gold"]) == 12345, "bản .bak giữ dữ liệu của lần lưu trước")

	# 4) Giả mạo payload => sai checksum => bị từ chối
	_cleanup(sm)
	sm.data = sm.default_data()
	sm.save_game()
	var raw := FileAccess.get_file_as_string(sm.main_path())
	var env: Dictionary = JSON.parse_string(raw)
	env["payload_json"] = str(env["payload_json"]) + " "  # sửa 1 ký tự => checksum phải lệch
	var g := FileAccess.open(sm.main_path(), FileAccess.WRITE)
	g.store_string(JSON.stringify(env))
	g.close()
	t.check(not sm.load_game(), "payload bị sửa => load_game false (checksum)")
	t.check(int(sm.data["inventory"]["gold"]) == 0, "sau khi từ chối, dùng dữ liệu mặc định")

	# 5) Migration v0 -> v1 (gold ở gốc chuyển vào inventory)
	var old := {"gold": 500, "profile": {"name": "Cu"}}
	var migrated: Dictionary = sm.migrate(old, 0)
	t.check(not migrated.has("gold") and int(migrated["inventory"]["gold"]) == 500, "migration v0->v1 chuyển gold")

	# 6) merge_defaults bổ sung khoá thiếu, không ghi đè giá trị có sẵn
	var merged: Dictionary = SaveScript.merge_defaults(sm.default_data(), {"profile": {"name": "Zed"}})
	t.check(merged["profile"]["name"] == "Zed", "merge giữ giá trị người chơi")
	t.check(merged["profile"].has("selected_hero") and merged.has("progress"), "merge bổ sung khoá thiếu")

	# 7) Bản lưu từ phiên bản tương lai bị từ chối
	var future := {"version": 999, "checksum": "x", "payload_json": "{}"}
	var h := FileAccess.open(sm.main_path(), FileAccess.WRITE)
	h.store_string(JSON.stringify(future))
	h.close()
	t.check(not sm.load_game(), "bản lưu version 999 bị từ chối")

	_cleanup(sm)
	sm.free()
