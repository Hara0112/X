class_name LunethJoystick
extends Control
## Analog movement stick. Floating mode: appears where the thumb lands. Writes move_* actions with analog strength.

const DEAD := 0.12
const KNOB_TRAVEL := 34.0

var touch_index := -1
var value := Vector2.ZERO
var floating := true
var home_center := Vector2.ZERO  # global centre when idle
var _base: Texture2D
var _knob: Texture2D

func setup() -> void:
    _base = LunethTouchButton.mip_texture(load("res://luneth/ui/textures/joy_base.png"))
    _knob = LunethTouchButton.mip_texture(load("res://luneth/ui/textures/joy_knob.png"))
    size = Vector2(96, 96)   # ảnh gốc độ phân giải cao, vẽ thu về 96px logic
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    pivot_offset = size * 0.5
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func center() -> Vector2:
    return global_position + pivot_offset

func radius() -> float:
    return KNOB_TRAVEL * scale.x

func hit_fixed(p: Vector2) -> bool:
    return p.distance_to(center()) <= size.x * 0.5 * scale.x * 1.35

func place_home(c: Vector2) -> void:
    home_center = c
    if touch_index < 0:
        global_position = c - pivot_offset

func begin(idx: int, p: Vector2, zone: Rect2) -> void:
    touch_index = idx
    if floating:
        var half := size.x * 0.5 * scale.x
        var c := Vector2(clampf(p.x, zone.position.x + half, zone.end.x - half), clampf(p.y, zone.position.y + half, zone.end.y - half))
        global_position = c - pivot_offset
    _update(p)

func move(p: Vector2) -> void:
    _update(p)

func end() -> void:
    touch_index = -1
    value = Vector2.ZERO
    _apply(Vector2.ZERO)
    global_position = home_center - pivot_offset
    queue_redraw()

func _update(p: Vector2) -> void:
    var v := (p - center()) / radius()
    if v.length() > 1.0:
        v = v.normalized()
    value = v if v.length() > DEAD else Vector2.ZERO
    _apply(value)
    queue_redraw()

func _apply(v: Vector2) -> void:
    _set_action("move_right", maxf(v.x, 0.0))
    _set_action("move_left", maxf(-v.x, 0.0))
    _set_action("move_down", maxf(v.y, 0.0))
    _set_action("move_up", maxf(-v.y, 0.0))

func _set_action(a: String, strength: float) -> void:
    if strength > 0.01:
        Input.action_press(a, strength)
    else:
        Input.action_release(a)

func _draw() -> void:
    if _base == null:
        return
    draw_texture_rect(_base, Rect2(Vector2.ZERO, size), false)
    var k := Vector2(38, 38)
    draw_texture_rect(_knob, Rect2(size * 0.5 - k * 0.5 + value * KNOB_TRAVEL, k), false)
