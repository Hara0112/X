class_name LunethWindMark
extends Node
## Attach to any enemy. Tracks Wind Marks (max 3) with a refreshing expiry timer.
## Bosses get a shorter duration and a gain cooldown so marks cannot be stacked instantly.

signal marks_changed(count: int)

@export var is_boss := false

var count := 0
var _time_left := 0.0
var _gain_cd := 0.0
var _cfg: Dictionary = {}
var _duration_total := 1.0
var _holder: Node2D
var _gems: Array[Sprite2D] = []

## Where the world-space mark gems float, relative to the owner (enemy) node.
@export var visual_offset := Vector2(0, -44)

func _ready() -> void:
    _cfg = LunethData.character()["wind_mark"]
    _build_visual.call_deferred()

func _build_visual() -> void:
    var parent := get_parent() as Node2D
    if parent == null:
        return
    _holder = Node2D.new()
    _holder.position = visual_offset
    _holder.z_index = 4
    parent.add_child(_holder)
    var tex: Texture2D = load("res://luneth/ui/textures/mark_gem_world.png")
    for i in 3:
        var sp := Sprite2D.new()
        sp.texture = tex
        sp.position = Vector2((i - 1) * 12, 0)
        sp.visible = false
        _holder.add_child(sp)
        _gems.append(sp)

func time_fraction() -> float:
    return clampf(_time_left / maxf(_duration_total, 0.01), 0.0, 1.0)

func add_mark(n: int = 1) -> int:
    if is_boss and _gain_cd > 0.0:
        return 0
    var before := count
    count = mini(count + n, int(_cfg["max"]))
    var duration := float(_cfg["duration"])
    if is_boss:
        duration *= float(_cfg["boss_duration_mult"])
        _gain_cd = float(_cfg["boss_gain_cooldown"])
    _time_left = duration
    _duration_total = duration
    if count != before:
        marks_changed.emit(count)
    return count - before

func consume() -> int:
    var used := count
    count = 0
    _time_left = 0.0
    if used > 0:
        marks_changed.emit(0)
    return used

func _process(delta: float) -> void:
    _gain_cd = maxf(0.0, _gain_cd - delta)
    for i in _gems.size():
        _gems[i].visible = i < count
        _gems[i].position.y = sin(Time.get_ticks_msec() * 0.004 + i * 1.3) * 1.5
    if count > 0:
        _time_left -= delta
        if _time_left <= 0.0:
            consume()
