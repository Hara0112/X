class_name LunethMastery
extends Node
## Skill-based mastery (separate from character level). Cosmetic rewards only.

signal rank_changed(rank_name: String)

const SAVE_PATH := "user://luneth_mastery.json"

var points := 0
var _data: Dictionary = {}
var _last_time: Dictionary = {}

func setup(_p: LunethController) -> void:
    _data = LunethData.mastery()
    _load()

func rank_name() -> String:
    var result := ""
    for r in _data["ranks"]:
        if points >= int(r["points"]):
            result = r["name"]
    return result

func add_event(key: String) -> void:
    var k := "attack" if key.begins_with("attack_") else key
    var ev: Dictionary = _data["events"]
    if not ev.has(k):
        return
    var now := Time.get_ticks_msec()
    if now - int(_last_time.get(k, -1000000)) < int(ev[k]["min_interval_ms"]):
        return
    _last_time[k] = now
    var before := rank_name()
    points += int(ev[k]["points"])
    if rank_name() != before:
        rank_changed.emit(rank_name())
        _save()

func _save() -> void:
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify({"points": points}))

func _load() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
    if typeof(parsed) == TYPE_DICTIONARY:
        points = int(parsed.get("points", 0))

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
        _save()
