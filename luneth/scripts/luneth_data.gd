class_name LunethData
extends RefCounted
## Cached JSON loader for the data-driven character definition.

static var _cache: Dictionary = {}

static func load_json(path: String) -> Dictionary:
    if _cache.has(path):
        return _cache[path]
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        push_error("LunethData: cannot open %s" % path)
        return {}
    var parsed = JSON.parse_string(f.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        push_error("LunethData: invalid JSON in %s" % path)
        return {}
    _cache[path] = parsed
    return parsed

static func character() -> Dictionary:
    return load_json("res://luneth/data/luneth_data.json")

static func skills() -> Dictionary:
    return load_json("res://luneth/data/skill_data.json")

static func mastery() -> Dictionary:
    return load_json("res://luneth/data/mastery_data.json")
