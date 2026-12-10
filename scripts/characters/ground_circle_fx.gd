class_name GroundCircleFx
extends Node2D
## Vòng phép dưới chân (chỉ hiển thị, không có logic chiến đấu).
## Ảnh vòng được vẽ nhìn thẳng từ trên xuống; ở đây ép dẹt theo trục dọc để giống nằm trên mặt đất
## (góc nhìn 3/4), xoay trong mặt phẳng vòng, hiện dần rồi mờ đi.

var tex: Texture2D
var size_px := 44.0     # đường kính logic khi đã nở hết
var squash := 0.5       # tỉ lệ ép dọc (1 = tròn, nhỏ hơn = dẹt hơn)
var life := 0.42        # giây
var spin := 2.4         # rad/giây
var _t := 0.0


func _init() -> void:
    top_level = true
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
    _t += delta
    if _t >= life:
        queue_free()
        return
    queue_redraw()


func _draw() -> void:
    if tex == null:
        return
    var f := clampf(_t / life, 0.0, 1.0)
    var grow := 0.6 + 0.4 * (1.0 - pow(1.0 - minf(f * 2.5, 1.0), 2.0))
    var alpha := minf(f / 0.15, 1.0) * clampf((1.0 - f) / 0.45, 0.0, 1.0)
    var r := _t * spin
    var c := cos(r)
    var s := sin(r)
    # xoay rồi mới ép dọc: trục x = (cos, sin*squash), trục y = (-sin, cos*squash)
    draw_set_transform_matrix(Transform2D(Vector2(c, s * squash), Vector2(-s, c * squash), Vector2.ZERO))
    var w := size_px * grow
    var h := w * float(tex.get_height()) / float(tex.get_width())
    draw_texture_rect(tex, Rect2(-w * 0.5, -h * 0.5, w, h), false, Color(1.0, 1.0, 1.0, alpha * 0.9))
