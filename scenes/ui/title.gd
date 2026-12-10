extends Control
## Màn hình chính: Chơi Offline / Online (chưa có) / Cài đặt / Thoát.
var _settings: Control

func _ready() -> void:
	UIStyle.add_bg(self, 0.12)
	var menu := VBoxContainer.new()
	menu.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	menu.offset_left = -330
	menu.offset_right = -50
	menu.offset_top = -120
	menu.offset_bottom = 120
	menu.add_theme_constant_override("separation", 12)
	add_child(menu)
	menu.add_child(_btn("Chơi Offline", func():
		GameState.mode = "offline"
		GameState.go("res://scenes/ui/CharacterSelect.tscn"), UIStyle.GOLD))
	var online := _btn("Đăng nhập Online (sắp có)", func(): pass)
	online.disabled = true
	menu.add_child(online)
	menu.add_child(_btn("Cài đặt", func(): _settings.visible = true))
	if not OS.has_feature("mobile"):
		menu.add_child(_btn("Thoát", func(): get_tree().quit()))
	_build_settings()

func _btn(text: String, cb: Callable, accent := UIStyle.PURPLE) -> Button:
	var b := Button.new()
	b.text = text
	UIStyle.style_button(b, accent)
	b.pressed.connect(cb)
	return b

func _build_settings() -> void:
	_settings = Control.new()
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.visible = false
	add_child(_settings)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.box(Color(0.05, 0.04, 0.2, 0.96), UIStyle.PURPLE, 8, 2))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(340, 0)
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	v.add_child(UIStyle.label("CÀI ĐẶT", 20, UIStyle.GOLD))
	v.add_child(UIStyle.label("Âm lượng", 14))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = GameState.volume
	s.value_changed.connect(GameState.set_volume)
	v.add_child(s)
	var fs := CheckButton.new()
	fs.text = "Toàn màn hình"
	fs.button_pressed = GameState.fullscreen
	fs.toggled.connect(GameState.set_fullscreen)
	v.add_child(fs)
	v.add_child(_btn("Đóng", func(): _settings.visible = false))
