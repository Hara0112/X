extends Node2D
## Hình nộm thử đòn: vẽ bằng code (thân + thanh máu), nháy khi trúng, tự hồi đầy máu sau khi "chết".
## Đủ giao diện để cả Luneth (Wind Mark) lẫn Kaelen/Seraphyne gây sát thương lên nó.

@export var max_hp := 5000.0
@export var is_boss := false

var hp := 0.0
var _flash := 0.0
var _revive_in := 0.0
var _status := ""
var _status_left := 0.0
@onready var windmark: LunethWindMark = $WindMark

func _ready() -> void:
    hp = max_hp
    windmark.is_boss = is_boss

func is_alive() -> bool:
    return hp > 0.0

func get_wind_marks() -> int:
    return windmark.count

func apply_status(id: String, duration: float, power: float) -> void:
    _status = "%s %.0f%%" % [id.to_upper(), power * 100.0]
    _status_left = duration
    print("[Dummy] status %s %.1fs power=%.2f" % [id, duration, power])

func take_hit(info: Dictionary) -> void:
    if hp <= 0.0:
        return
    hp = maxf(0.0, hp - float(info["damage"]))
    _flash = 0.15
    if int(info["marks_consumed"]) > 0:
        windmark.consume()
    if int(info["marks"]) > 0:
        windmark.add_mark(int(info["marks"]))
    if hp <= 0.0:
        _revive_in = 2.0
    print("[Dummy] %s dmg=%.0f hp=%.0f marks=%d burst=%s" % [info["action"], info["damage"], hp, windmark.count, info["astral_burst"]])

func _process(delta: float) -> void:
    _flash = maxf(0.0, _flash - delta)
    _status_left = maxf(0.0, _status_left - delta)
    if _status_left <= 0.0:
        _status = ""
    if hp <= 0.0:
        _revive_in -= delta
        if _revive_in <= 0.0:
            hp = max_hp
    queue_redraw()

func _draw() -> void:
    var alive := hp > 0.0
    var body := Color(0.85, 0.6, 0.35) if alive else Color(0.3, 0.3, 0.3)
    if _flash > 0.0:
        body = Color(1, 1, 1)
    draw_rect(Rect2(-2, 6, 4, 10), Color(0.35, 0.22, 0.12))           # cọc
    draw_circle(Vector2(0, -2), 10.0, body)                             # thân (khớp hurtbox)
    draw_circle(Vector2(0, -2), 10.0, Color(0.2, 0.1, 0.05), false, 1.5)
    draw_line(Vector2(-14, 6), Vector2(14, 6), Color(0.35, 0.22, 0.12), 2.0)
    var r := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
    draw_rect(Rect2(-16, -26, 32, 4), Color(0, 0, 0, 0.7))
    draw_rect(Rect2(-15, -25, 30.0 * r, 2), Color(0.9, 0.25, 0.2))
    if _status != "":
        draw_string(ThemeDB.fallback_font, Vector2(-16, -30), _status, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.6, 0.9, 1.0))
