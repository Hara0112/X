extends Control
## Đăng nhập Offline + chọn nhân vật. Nhân vật chưa hoàn thiện bị khóa "SẮP CÓ".
const NEXT := "res://scenes/lobby/Lobby.tscn"
const BACK := "res://scenes/ui/Title.tscn"

var _selected := "assassin"
var _cards := {}
var _name_edit: LineEdit
var _detail: VBoxContainer
var _hint: Label
var _start: Button

func _ready() -> void:
	UIStyle.add_bg(self, 0.55)
	_selected = GameState.selected_hero if HeroData.HEROES.has(GameState.selected_hero) else "assassin"
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)
	_build_header(root)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root.add_child(body)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	body.add_child(cards)
	for id in HeroData.ORDER:
		cards.add_child(_make_card(id))
	body.add_child(_build_detail_panel())
	_build_footer(root)
	_select(_selected)

func _build_header(root: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	root.add_child(head)
	head.add_child(UIStyle.label("CHỌN NHÂN VẬT", 26, UIStyle.GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var who := UIStyle.label("Tài khoản Offline  ·  Tên hiển thị:", 14)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(who)
	_name_edit = LineEdit.new()
	_name_edit.text = GameState.player_name
	_name_edit.placeholder_text = "Wanderer"
	_name_edit.max_length = 16
	_name_edit.custom_minimum_size = Vector2(220, 38)
	_name_edit.add_theme_stylebox_override("normal", UIStyle.box(Color(0.04, 0.03, 0.19, 0.9), UIStyle.PURPLE, 6, 2))
	_name_edit.add_theme_stylebox_override("focus", UIStyle.box(Color(0.08, 0.06, 0.28, 0.95), UIStyle.GOLD, 6, 2))
	_name_edit.add_theme_color_override("font_color", UIStyle.INK)
	_name_edit.add_theme_font_size_override("font_size", 16)
	head.add_child(_name_edit)

func _make_card(id: String) -> Button:
	var h: Dictionary = HeroData.HEROES[id]
	var b := Button.new()
	b.custom_minimum_size = Vector2(190, 380)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_select.bind(id))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	var icon := TextureRect.new()
	icon.texture = load(h["icon"])
	icon.custom_minimum_size = Vector2(150, 188)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not h["available"]:
		icon.modulate = Color(1, 1, 1, 0.6)
	v.add_child(icon)
	var cls := UIStyle.label(h["class"], 20, h["color"])
	cls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cls)
	var nm := UIStyle.label(h["name"], 15)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var role := UIStyle.label(h["role"], 11, Color(0.72, 0.78, 0.95))
	role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(role)
	if not h["available"]:
		var soon := UIStyle.label("SẮP CÓ", 13, UIStyle.GOLD)
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(soon)
	_cards[id] = b
	return b

func _build_detail_panel() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UIStyle.box(Color(0.05, 0.04, 0.2, 0.92), UIStyle.PURPLE, 8, 2))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 8)
	scroll.add_child(_detail)
	return panel

func _build_footer(root: VBoxContainer) -> void:
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	root.add_child(foot)
	_hint = UIStyle.label("", 13, Color(0.72, 0.78, 0.95))
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_hint)
	var back := Button.new()
	back.text = "Quay lại"
	UIStyle.style_button(back)
	back.custom_minimum_size = Vector2(160, 48)
	back.pressed.connect(func() -> void: GameState.go(BACK))
	foot.add_child(back)
	_start = Button.new()
	_start.text = "Bắt đầu"
	UIStyle.style_button(_start, UIStyle.GOLD)
	_start.custom_minimum_size = Vector2(200, 48)
	_start.pressed.connect(_on_start)
	foot.add_child(_start)

func _select(id: String) -> void:
	_selected = id
	_refresh_cards()
	_fill_detail()
	var h: Dictionary = HeroData.HEROES[id]
	_start.disabled = not h["available"]
	_hint.text = "Chạm \"Bắt đầu\" để vào thành phố Astralis." if h["available"] else "Nhân vật này đang được phát triển, hiện chưa chơi được."

func _refresh_cards() -> void:
	for id in _cards:
		var acc: Color = HeroData.HEROES[id]["color"]
		var sel: bool = id == _selected
		var border: Color = UIStyle.GOLD if sel else acc.darkened(0.3)
		var bg := Color(0.10, 0.08, 0.30, 0.96) if sel else Color(0.04, 0.03, 0.19, 0.85)
		var b: Button = _cards[id]
		var bw := 3 if sel else 2
		b.add_theme_stylebox_override("normal", UIStyle.box(bg, border, 8, bw))
		b.add_theme_stylebox_override("hover", UIStyle.box(Color(0.16, 0.12, 0.40, 0.96), border.lightened(0.25), 8, 3))
		b.add_theme_stylebox_override("pressed", UIStyle.box(Color(0.16, 0.12, 0.40, 0.96), UIStyle.GOLD, 8, 3))

func _fill_detail() -> void:
	for c in _detail.get_children():
		c.queue_free()
	var h: Dictionary = HeroData.HEROES[_selected]
	_detail.add_child(UIStyle.label(h["name"] + "  ·  " + h["class"], 24, h["color"]))
	_detail.add_child(UIStyle.label(h["title"], 15, UIStyle.GOLD))
	var desc := UIStyle.label(h["desc"], 13)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(380, 0)
	_detail.add_child(desc)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	_detail.add_child(grid)
	for k in h["stats"]:
		var l := UIStyle.label(k, 12)
		grid.add_child(l)
		var bar := ProgressBar.new()
		bar.max_value = 5
		bar.value = h["stats"][k]
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(110, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", UIStyle.box(Color(0.04, 0.03, 0.19, 0.9), UIStyle.PURPLE.darkened(0.2), 3, 1))
		bar.add_theme_stylebox_override("fill", UIStyle.box(h["color"], h["color"], 2, 0))
		grid.add_child(bar)
	_detail.add_child(UIStyle.label("Đòn thường", 15, UIStyle.GOLD))
	var basic := UIStyle.label(h["basic"], 12)
	basic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	basic.custom_minimum_size = Vector2(380, 0)
	_detail.add_child(basic)
	_detail.add_child(UIStyle.label("Kỹ năng", 15, UIStyle.GOLD))
	if h["skills"].is_empty():
		var none := UIStyle.label("Đang thiết kế lại kỹ năng.", 12, Color(0.72, 0.78, 0.95))
		_detail.add_child(none)
	var i := 1
	for s in h["skills"]:
		var line := UIStyle.label("%d. %s: %s" % [i, s[0], s[1]], 12)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(380, 0)
		_detail.add_child(line)
		i += 1

func _on_start() -> void:
	if not HeroData.HEROES[_selected]["available"]:
		return
	var n := _name_edit.text.strip_edges()
	GameState.player_name = n if n != "" else "Wanderer"
	GameState.selected_hero = _selected
	GameState.save_settings()
	GameState.go(NEXT)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		GameState.go(BACK)
