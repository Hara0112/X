class_name GachaCard
extends Control
## Thẻ vật phẩm: mặt úp → lật (thu scale.x về 0 rồi mở ra) → mặt ngửa có khung màu theo độ hiếm.
## SR/SSR có viền phát sáng nhấp nháy và vệt sáng quét (shader) chạy qua thẻ.

const CARD_SIZE := Vector2(92, 130)
const SHINE := """
shader_type canvas_item;
render_mode blend_add;
uniform vec4 tint : source_color = vec4(1.0, 0.9, 0.55, 1.0);
void fragment() {
	float d = UV.x * 0.8 + UV.y * 0.5 - TIME * 0.55;
	float band = 1.0 - smoothstep(0.0, 0.12, abs(fract(d) - 0.5));
	COLOR = vec4(tint.rgb, band * 0.45);
}
"""

var item: Dictionary = {}
var face_up := false
var is_new := false
var base_scale := 1.0     # scale hiển thị khi đứng yên (thẻ đơn phóng to)
var _name: Label
var _shine: ColorRect
var _flipping := false
var _t := 0.0

func setup(p_item: Dictionary, p_new: bool) -> void:
	item = p_item
	is_new = p_new
	size = CARD_SIZE
	custom_minimum_size = CARD_SIZE
	pivot_offset = CARD_SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 9)
	_name.add_theme_color_override("font_color", Color(0.95, 0.92, 1.0))
	_name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.position = Vector2(4, 84)
	_name.size = Vector2(CARD_SIZE.x - 8, 24)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.visible = false
	add_child(_name)
	if _rarity() == "SR" or _rarity() == "SSR":
		var sh := Shader.new()
		sh.code = SHINE
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("tint", Color(_color().lightened(0.3), 1.0))
		_shine = ColorRect.new()
		_shine.size = CARD_SIZE
		_shine.material = mat
		_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shine.visible = false
		add_child(_shine)
	queue_redraw()

func _rarity() -> String:
	return String(item.get("rarity", "N"))

func _color() -> Color:
	return GachaData.RARITY[_rarity()]["color"]

## Lật thẻ có hiệu ứng (dùng với await).
func flip(dur := 0.18) -> void:
	if face_up or _flipping:
		return
	_flipping = true
	var tw := create_tween()
	tw.tween_property(self, "scale:x", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(_show_face)
	tw.tween_property(self, "scale:x", base_scale, dur * 1.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await tw.finished
	_flipping = false

func show_face_now() -> void:
	if face_up:
		return
	scale.x = base_scale
	_show_face()

func _show_face() -> void:
	face_up = true
	_name.text = String(item.get("name", ""))
	_name.visible = true
	if _shine:
		_shine.visible = true
	queue_redraw()

func _process(delta: float) -> void:
	if face_up and _shine != null:
		_t += delta
		queue_redraw()   # viền SR/SSR nhấp nháy

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, CARD_SIZE)
	if not face_up:
		draw_rect(rect, Color(0.06, 0.05, 0.20), true)
		draw_rect(rect, Color(0.54, 0.41, 0.91), false, 2.0)
		draw_rect(rect.grow(-6), Color(0.54, 0.41, 0.91, 0.35), false, 1.0)
		var c := CARD_SIZE * 0.5
		draw_arc(c, 24.0, 0.0, TAU, 40, Color(0.54, 0.41, 0.91, 0.9), 2.0, true)
		_draw_star(c, 15.0, Color(1.0, 0.81, 0.42, 0.9))
		return
	var col := _color()
	if _shine != null:   # hào quang quanh thẻ
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		for i in 3:
			draw_rect(rect.grow(3.0 + float(i) * 3.0), Color(col, (0.20 + 0.12 * pulse) - float(i) * 0.06), false, 3.0)
	draw_rect(rect, Color(0.04, 0.03, 0.14), true)
	draw_rect(Rect2(0, CARD_SIZE.y * 0.30, CARD_SIZE.x, CARD_SIZE.y * 0.70), Color(col, 0.16), true)
	draw_rect(rect, col, false, 3.0)
	draw_rect(rect.grow(-5), Color(col, 0.35), false, 1.0)
	_draw_glyph(Vector2(CARD_SIZE.x * 0.5, 50.0), String(item.get("type", "gem")), col)
	var n: int = GachaData.RARITY[_rarity()]["stars"]
	for i in n:
		_draw_star(Vector2(CARD_SIZE.x * 0.5 + (float(i) - float(n - 1) * 0.5) * 11.0, CARD_SIZE.y - 12.0), 4.6, col)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(7, 15), _rarity(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
	if is_new:
		draw_string(font, Vector2(CARD_SIZE.x - 32, 15), "MỚI", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffcf6a"))

func _draw_star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.42
		pts.append(c + Vector2.from_angle(-PI * 0.5 + float(i) * TAU / 10.0) * rr)
	draw_colored_polygon(pts, col)

func _poly(c: Vector2, pts: Array, col: Color) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(c + (p as Vector2))
	draw_colored_polygon(arr, col)

func _draw_glyph(c: Vector2, kind: String, col: Color) -> void:
	var light := col.lightened(0.45)
	match kind:
		"blade":
			draw_set_transform(c, PI * 0.25, Vector2.ONE)
			_poly(Vector2.ZERO, [Vector2(0, -30), Vector2(7, -6), Vector2(0, 14), Vector2(-7, -6)], light)
			_poly(Vector2.ZERO, [Vector2(0, -30), Vector2(0, 14), Vector2(-7, -6)], col)
			draw_rect(Rect2(-11, 14, 22, 4), col.darkened(0.2))
			draw_rect(Rect2(-2.5, 18, 5, 12), col.darkened(0.35))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"orb":
			draw_circle(c, 22.0, Color(col, 0.30))
			draw_circle(c, 16.0, col)
			draw_circle(c + Vector2(-5, -6), 5.0, Color(1, 1, 1, 0.75))
			draw_arc(c, 23.0, 0.0, TAU, 32, light, 1.5, true)
		"crest":
			_poly(c, [Vector2(-18, -20), Vector2(18, -20), Vector2(18, 4), Vector2(0, 26), Vector2(-18, 4)], col)
			_poly(c, [Vector2(-12, -14), Vector2(12, -14), Vector2(12, 2), Vector2(0, 18), Vector2(-12, 2)], col.darkened(0.45))
			_draw_star(c + Vector2(0, -2), 8.0, light)
		_:
			_poly(c, [Vector2(0, -24), Vector2(18, -8), Vector2(12, 18), Vector2(-12, 18), Vector2(-18, -8)], col)
			_poly(c, [Vector2(0, -24), Vector2(18, -8), Vector2(0, -2), Vector2(-18, -8)], light)
			draw_line(c + Vector2(0, -2), c + Vector2(12, 18), light, 1.0)
			draw_line(c + Vector2(0, -2), c + Vector2(-12, 18), light, 1.0)
