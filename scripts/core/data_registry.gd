extends Node
## Nạp và cache các bảng dữ liệu JSON trong res://data/.
## Mỗi bảng là một Dictionary. Dữ liệu cấu hình (xác suất, chỉ số, skill...) chỉ nằm ở JSON.

const DATA_DIR := "res://data/"

var _tables: Dictionary = {}


## Trả về Dictionary của bảng (rỗng nếu lỗi; lỗi được push_error).
func get_table(table_name: String) -> Dictionary:
	if _tables.has(table_name):
		return _tables[table_name]
	var data := load_json_file(DATA_DIR + table_name + ".json")
	_tables[table_name] = data
	return data


func get_entry(table_name: String, entry_id: String) -> Dictionary:
	var entries: Variant = get_table(table_name).get("entries", {})
	if entries is Dictionary and entries.has(entry_id):
		return entries[entry_id]
	return {}


func reload() -> void:
	_tables.clear()


static func load_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("DataRegistry: thiếu file %s" % path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null or not (parsed is Dictionary):
		push_error("DataRegistry: JSON không hợp lệ %s" % path)
		return {}
	return parsed
