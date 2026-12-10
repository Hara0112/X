class_name HeroVfx
extends Node2D
## Hiệu ứng thị giác tạm thời vẽ bằng code (vòng nổ, vùng báo trước, số sát thương).
## Chỉ để hiển thị: KHÔNG chứa logic chiến đấu. Sẽ được thay bằng VFX art thật ở phase sau.

var kind := ""
var radius := 0.0
var color := Color.WHITE
var life := 0.4
var length := 0.0
var width := 2.0
var dir := Vector2.RIGHT
var text := ""
var seeds: Array = []
var _t := 0.0


static func _make(parent: Node, pos: Vector2) -> HeroVfx:
    var v := HeroVfx.new()
    v.z_as_relative = false
    v.z_index = 40
    parent.add_child(v)
    v.global_position = pos
    return v


static func ring(parent: Node, pos: Vector2, p_radius: float, p_color: Color, frames: int = 18) -> void:
    if parent == null:
        return
    var v := _make(parent, pos)
    v.kind = "ring"
    v.radius = p_radius
    v.color = p_color
    v.life = frames / 60.0


static func telegraph_circle(parent: Node, pos: Vector2, p_radius: float, p_color: Color, seconds: float) -> void:
    if parent == null:
        return
    var v := _make(parent, pos)
    v.kind = "tele_circle"
    v.radius = p_radius
    v.color = p_color
    v.life = maxf(seconds, 0.05)


static func telegraph_line(parent: Node, pos: Vector2, p_dir: Vector2, p_length: float, p_width: float, p_color: Color, seconds: float) -> HeroVfx:
    if parent == null:
        return null
    var v := _make(parent, pos)
    v.kind = "tele_line"
    v.dir = p_dir.normalized()
    v.length = p_length
    v.width = p_width
    v.color = p_color
    v.life = maxf(seconds, 0.05)
    return v


## Tia năng lượng thẳng (Crystal Pierce): lõi sáng + vầng sáng, thu hẹp dần.
static func beam(parent: Node, pos: Vector2, p_dir: Vector2, p_length: float, p_width: float, p_color: Color, seconds: float) -> void:
    if parent == null:
        return
    var v := _make(parent, pos)
    v.kind = "beam"
    v.dir = p_dir.normalized()
    v.length = p_length
    v.width = p_width
    v.color = p_color
    v.life = maxf(seconds, 0.05)


## Mưa tinh thể rơi xuống vùng tròn (Celestial Nova); delay = số khung chờ trước khi rơi.
static func crystals(parent: Node, pos: Vector2, p_radius: float, p_color: Color, seconds: float) -> void:
    if parent == null:
        return
    var v := _make(parent, pos)
    v.kind = "crystals"
    v.radius = p_radius
    v.color = p_color
    v.life = maxf(seconds, 0.05)
    v.seeds = []
    for i in 9:
        v.seeds.append(Vector3(randf_range(-0.85, 0.85), randf_range(-0.85, 0.85), randf_range(0.0, 0.4)))


static func damage_text(parent: Node, pos: Vector2, p_text: String, p_color: Color) -> void:
    if parent == null:
        return
    var v := _make(parent, pos)
    v.kind = "text"
    v.text = p_text
    v.color = p_color
    v.life = 0.8


func _process(delta: float) -> void:
    _t += delta
    if _t >= life:
        queue_free()
        return
    queue_redraw()


func _draw() -> void:
    var f := clampf(_t / life, 0.0, 1.0)
    match kind:
        "ring":
            draw_circle(Vector2.ZERO, radius * (0.3 + 0.7 * f), Color(color, (1.0 - f) * 0.22))
            draw_arc(Vector2.ZERO, radius * (0.3 + 0.7 * f), 0.0, TAU, 48, Color(color, 1.0 - f), 3.0)
        "tele_circle":
            draw_circle(Vector2.ZERO, radius, Color(color, 0.12))
            draw_circle(Vector2.ZERO, radius * f, Color(color, 0.28))
            draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(color, 0.9), 2.0)
        "tele_line":
            draw_line(Vector2.ZERO, dir * length, Color(color, 0.25 + 0.5 * f), width)
        "beam":
            var a := 1.0 - f
            var w := width * (0.55 + 0.45 * a)
            draw_line(Vector2.ZERO, dir * length, Color(color, 0.25 * a), w * 2.2)
            draw_line(Vector2.ZERO, dir * length, Color(color, 0.8 * a), w)
            draw_line(Vector2.ZERO, dir * length, Color(1, 1, 1, a), w * 0.4)
        "crystals":
            for sd in seeds:
                var k := clampf((f - sd.z) / (1.0 - sd.z), 0.0, 1.0)
                var c := Vector2(sd.x, sd.y) * radius
                var y := c.y - (1.0 - minf(k * 2.0, 1.0)) * 70.0
                var al := 1.0 if k < 0.55 else clampf((1.0 - k) / 0.45, 0.0, 1.0)
                var pts := PackedVector2Array([Vector2(0, -9), Vector2(3, 0), Vector2(0, 9), Vector2(-3, 0)])
                draw_set_transform(Vector2(c.x, y), 0.0, Vector2.ONE)
                draw_colored_polygon(pts, Color(color.lightened(0.35), al))
                draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1, 1, 1, al), 1.0)
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        "text":
            draw_string(ThemeDB.fallback_font, Vector2(-10.0, -f * 22.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(color, 1.0 - f * 0.6))
