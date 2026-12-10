class_name HeroConfig
extends RefCounted
## Nạp cấu hình nhân vật từ data/heroes/<hero_id>.json (có cache). Dữ liệu là nguồn duy nhất cho
## chỉ số, di chuyển, tài nguyên và định nghĩa skill của Kaelen (archer) và Seraphyne (mage).

const DIR := "res://data/heroes/"

static var _cache: Dictionary = {}


static func load_hero(hero_id: String) -> Dictionary:
    if _cache.has(hero_id):
        return _cache[hero_id]
    var path := DIR + hero_id + ".json"
    if not FileAccess.file_exists(path):
        push_error("HeroConfig: thiếu file %s" % path)
        return {}
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not (parsed is Dictionary):
        push_error("HeroConfig: JSON không hợp lệ %s" % path)
        return {}
    _cache[hero_id] = parsed
    return parsed
