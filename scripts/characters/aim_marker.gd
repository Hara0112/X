class_name AimMarker
extends Node2D
## Dấu khoá mục tiêu: 4 cung xoay quanh kẻ địch mà đòn đánh sẽ tự ngắm tới (chỉ hiển thị).

var _target: Node2D
var _t := 0.0
var reticle: Texture2D   # nếu có: vẽ tâm ngắm bằng ảnh thay cho 4 cung


func _init() -> void:
    top_level = true
    z_as_relative = false
    z_index = 39
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    visible = false


func track(target: Node2D) -> void:
    _target = target


func _process(delta: float) -> void:
    _t += delta
    var ok: bool = _target != null and is_instance_valid(_target) and (not _target.has_method("is_alive") or _target.is_alive())
    visible = ok
    if ok:
        global_position = _target.global_position
        queue_redraw()


func _draw() -> void:
    if reticle != null:
        draw_set_transform(Vector2.ZERO, _t * 0.6, Vector2.ONE * (1.0 + 0.07 * sin(_t * 6.0)))
        draw_texture_rect(reticle, Rect2(-14.0, -14.0, 28.0, 28.0), false, Color(1, 1, 1, 0.95))
        return
    for i in 4:
        var a := _t * 2.5 + float(i) * TAU / 4.0
        draw_arc(Vector2.ZERO, 14.0, a, a + 0.9, 8, Color(1.0, 0.35, 0.3, 0.9), 1.5)
