class_name UIStyle
## Bảng màu và hàm dựng giao diện dùng chung cho các màn hình vào game.
const PURPLE := Color("8a68e8")
const GOLD := Color("ffcf6a")
const CYAN := Color("7fe7ff")
const INK := Color("f1e8ff")
const BG_IMAGE := "res://assets/ui/loading_bg.png"
const LOADING_IMAGE := "res://assets/ui/loading_splash.jpg"

static func box(bg: Color, border: Color, radius := 6, bw := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

static func style_button(b: Button, accent := PURPLE) -> void:
	b.add_theme_stylebox_override("normal", box(Color(0.04, 0.03, 0.19, 0.85), accent))
	b.add_theme_stylebox_override("hover", box(Color(0.16, 0.12, 0.40, 0.95), accent.lightened(0.3)))
	b.add_theme_stylebox_override("pressed", box(accent.darkened(0.2), Color.WHITE))
	b.add_theme_stylebox_override("disabled", box(Color(0.1, 0.1, 0.15, 0.6), Color(0.3, 0.3, 0.4)))
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.65))
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(260, 48)

static func label(text: String, size := 16, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

static func add_bg(parent: Control, dim := 0.0, image_path := BG_IMAGE) -> void:
	var t := TextureRect.new()
	t.texture = load(image_path)
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	if dim > 0.0:
		var d := ColorRect.new()
		d.color = Color(0.03, 0.02, 0.12, dim)
		d.set_anchors_preset(Control.PRESET_FULL_RECT)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(d)
