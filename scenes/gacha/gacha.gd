extends Control
## Màn Triệu hồi (gacha). Luồng hoạt ảnh:
##   1) NẠP: vòng ma pháp lớn dần + xoay nhanh, hạt hút vào quả cầu, màn hình rung tăng dần; màu cầu chuyển dần
##      sang màu độ hiếm CAO NHẤT của lượt quay (trắng/xanh/tím/vàng = N/R/SR/SSR) để gây hồi hộp.
##   2) NỔ: chớp sáng, sóng xung kích, tia sáng, hạt bắn tung, rung màn hình; SR/SSR có chữ báo hiệu.
##   3) MỞ: thẻ bay ra úp mặt -> lật lần lượt; SR/SSR lật có hiệu ứng riêng. Chạm màn hình = bỏ qua/lật hết.
## Dùng độc lập (F6) hoặc làm lớp phủ: phát tín hiệu `closed` khi người chơi thoát.

signal closed

var _state: Dictionary = {}
var _busy := false
var _skip := false
var _last_count := 1
var _shake := 0.0
var _shock_i := 0

var _ui: Control
var _title: Label
var _gems_label: Label
var _pity_label: Label
var _rate_label: Label
var _close_btn: TextureButton
var _btn_row: HBoxContainer
var _btn1: Button
var _btn10: Button
var _free_btn: Button
var _msg: Label
var _stars: GachaVfx.StarField
var _bg_fx: Node2D
var _idle: GachaVfx.SummonCircle
var _idle_orb: GachaVfx.Orb

var _stage: Control
var _dim: ColorRect
var _fx: Node2D
var _rays: GachaVfx.LightRays
var _circle: GachaVfx.SummonCircle
var _orb: GachaVfx.Orb
var _cards: Control
var _fx_top: Node2D
var _sparks: GachaVfx.Sparks
var _shocks: Array = []
var _flash: ColorRect
var _banner: Label
var _skip_btn: Button
var _result_row: HBoxContainer
var _again_btn: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # vẫn chạy khi lớp phủ tạm dừng trò chơi
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_state = GachaData.load_state()
	UIStyle.add_bg(self, 0.55)
	_stars = GachaVfx.StarField.new()
	add_child(_stars)
	_bg_fx = Node2D.new()
	add_child(_bg_fx)
	_idle = GachaVfx.SummonCircle.new()
	_idle.power = 0.35
	_idle.color = UIStyle.PURPLE
	_bg_fx.add_child(_idle)
	_idle_orb = GachaVfx.Orb.new()
	_idle_orb.color = UIStyle.PURPLE
	_idle_orb.radius = 16.0
	_bg_fx.add_child(_idle_orb)
	_build_ui()
	_build_stage()
	get_viewport().size_changed.connect(_layout)
	_refresh()

func _process(_d: float) -> void:
	if _stage != null and _stage.visible:
		_stage.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	if _idle_orb != null and _bg_fx.visible:
		_idle_orb.radius = 15.0 + 3.0 * sin(Time.get_ticks_msec() / 400.0)

# --- dựng giao diện --------------------------------------------------------------

func _style_btn(b: Button, font := 12, accent := UIStyle.PURPLE) -> void:
	UIStyle.style_button(b, accent)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font)
	b.custom_minimum_size = Vector2(0, 0)
	for n in ["normal", "hover", "pressed", "disabled"]:
		var sb := b.get_theme_stylebox(n) as StyleBoxFlat
		if sb:
			sb.content_margin_top = 5
			sb.content_margin_bottom = 5
			sb.content_margin_left = 12
			sb.content_margin_right = 12

func _build_ui() -> void:
	_ui = Control.new()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_ui)
	_title = UIStyle.label("TRIỆU HỒI TINH LINH", 18, UIStyle.GOLD)
	_ui.add_child(_title)
	_gems_label = UIStyle.label("", 13, UIStyle.CYAN)
	_ui.add_child(_gems_label)
	_free_btn = Button.new()
	_free_btn.text = "+1600 Tinh Thạch (thử nghiệm)"
	_style_btn(_free_btn, 9, UIStyle.CYAN)
	_free_btn.pressed.connect(_add_test_gems)
	_ui.add_child(_free_btn)
	_close_btn = TextureButton.new()
	_close_btn.texture_normal = LunethTouchButton.mip_texture(load("res://luneth/ui/menu/close.png"))
	_close_btn.ignore_texture_size = true
	_close_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_close_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_close_btn.custom_minimum_size = Vector2(28, 28)
	_close_btn.size = Vector2(28, 28)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(_close)
	_ui.add_child(_close_btn)
	_pity_label = UIStyle.label("", 12, UIStyle.INK)
	_ui.add_child(_pity_label)
	_rate_label = UIStyle.label("SSR 2%  ·  SR 13%  ·  R 35%  ·  N 50%   |   10 lượt đảm bảo tối thiểu 1 SR", 9, Color(0.75, 0.72, 0.9))
	_ui.add_child(_rate_label)
	_btn_row = HBoxContainer.new()
	_btn_row.add_theme_constant_override("separation", 16)
	_ui.add_child(_btn_row)
	_btn1 = Button.new()
	_style_btn(_btn1, 13)
	_btn1.pressed.connect(_on_pull.bind(1))
	_btn_row.add_child(_btn1)
	_btn10 = Button.new()
	_style_btn(_btn10, 13, UIStyle.GOLD)
	_btn10.pressed.connect(_on_pull.bind(10))
	_btn_row.add_child(_btn10)
	_msg = UIStyle.label("", 12, UIStyle.GOLD)
	_msg.modulate.a = 0.0
	_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_msg)

func _build_stage() -> void:
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.visible = false
	_stage.gui_input.connect(_on_stage_input)
	add_child(_stage)
	_dim = ColorRect.new()
	_dim.color = Color(0.01, 0.01, 0.06, 0.0)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_dim)
	_fx = Node2D.new()
	_stage.add_child(_fx)
	_rays = GachaVfx.LightRays.new()
	_rays.modulate.a = 0.0
	_fx.add_child(_rays)
	_circle = GachaVfx.SummonCircle.new()
	_circle.radius = 120.0
	_fx.add_child(_circle)
	_orb = GachaVfx.Orb.new()
	_fx.add_child(_orb)
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_cards)
	_fx_top = Node2D.new()
	_stage.add_child(_fx_top)
	for i in 3:
		var s := GachaVfx.Shockwave.new()
		s.modulate.a = 0.0
		_fx_top.add_child(s)
		_shocks.append(s)
	_sparks = GachaVfx.Sparks.new()
	_fx_top.add_child(_sparks)
	_flash = ColorRect.new()
	_flash.color = Color.WHITE
	_flash.modulate.a = 0.0
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_flash)
	_banner = UIStyle.label("", 24, UIStyle.GOLD)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	_stage.add_child(_banner)
	_skip_btn = Button.new()
	_skip_btn.text = "Bỏ qua >>"
	_style_btn(_skip_btn, 10)
	_skip_btn.pressed.connect(func() -> void: _skip = true)
	_stage.add_child(_skip_btn)
	_result_row = HBoxContainer.new()
	_result_row.add_theme_constant_override("separation", 16)
	_result_row.visible = false
	_stage.add_child(_result_row)
	var ok := Button.new()
	ok.text = "Xác nhận"
	_style_btn(ok, 13)
	ok.pressed.connect(_close_stage)
	_result_row.add_child(ok)
	_again_btn = Button.new()
	_style_btn(_again_btn, 13, UIStyle.GOLD)
	_again_btn.pressed.connect(_pull_again)
	_result_row.add_child(_again_btn)
	_layout()

func _layout() -> void:
	var vs := get_viewport_rect().size
	var center := vs * 0.5
	_stars.setup(vs)
	_idle.position = center + Vector2(0, -10)
	_idle_orb.position = _idle.position
	_title.position = Vector2(14, 8)
	_close_btn.position = Vector2(vs.x - 36, 8)
	_gems_label.reset_size()
	_gems_label.position = Vector2(vs.x - 44 - _gems_label.size.x, 12)
	_free_btn.reset_size()
	_free_btn.position = Vector2(vs.x - 44 - _free_btn.size.x, 34)
	_pity_label.reset_size()
	_pity_label.position = Vector2(center.x - _pity_label.size.x * 0.5, center.y + 100)
	_btn_row.reset_size()
	_btn_row.position = Vector2((vs.x - _btn_row.size.x) * 0.5, vs.y - _btn_row.size.y - 12)
	_rate_label.reset_size()
	_rate_label.position = Vector2((vs.x - _rate_label.size.x) * 0.5, _btn_row.position.y - 18)
	_msg.reset_size()
	_msg.position = Vector2((vs.x - _msg.size.x) * 0.5, center.y + 70)
	_rays.position = center
	_circle.position = center
	_orb.position = center
	_banner.size = Vector2(vs.x, 34)
	_banner.position = Vector2(0, 2)
	_banner.pivot_offset = _banner.size * 0.5
	_skip_btn.reset_size()
	_skip_btn.position = Vector2(vs.x - _skip_btn.size.x - 10, vs.y - _skip_btn.size.y - 10)
	_result_row.reset_size()
	_result_row.position = Vector2((vs.x - _result_row.size.x) * 0.5, vs.y - _result_row.size.y - 10)

func _refresh() -> void:
	_gems_label.text = "Tinh Thạch: %d" % int(_state["gems"])
	_pity_label.text = "Bảo hiểm SSR: %d / %d" % [int(_state["pity"]), GachaData.PITY_MAX]
	_btn1.text = "Triệu hồi x1\n%d Tinh Thạch" % GachaData.cost(1)
	_btn10.text = "Triệu hồi x10\n%d Tinh Thạch" % GachaData.cost(10)
	_btn1.disabled = int(_state["gems"]) < GachaData.cost(1)
	_btn10.disabled = int(_state["gems"]) < GachaData.cost(10)
	_layout()

func _add_test_gems() -> void:
	_state["gems"] = int(_state["gems"]) + 1600
	GachaData.save_state(_state)
	_refresh()

func _toast(text: String) -> void:
	_msg.text = text
	_layout()
	_msg.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(_msg, "modulate:a", 0.0, 0.4)

func _close() -> void:
	if _busy:
		return
	closed.emit()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and not _busy and not _stage.visible:
		_close()
		get_viewport().set_input_as_handled()

func _on_stage_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
		_skip = true

# --- quay + hoạt ảnh -----------------------------------------------------------------

func _on_pull(count: int) -> void:
	if _busy:
		return
	var cost := GachaData.cost(count)
	if int(_state["gems"]) < cost:
		_toast("Không đủ Tinh Thạch")
		return
	_last_count = count
	_state["gems"] = int(_state["gems"]) - cost
	var results := GachaData.pull(_state, count)
	GachaData.save_state(_state)
	_play(results)

func _pull_again() -> void:
	_close_stage()
	_on_pull(_last_count)

func _best_rarity(results: Array) -> String:
	var best := 0
	for r in results:
		best = maxi(best, GachaData.ORDER.find(String(r["rarity"])))
	return GachaData.ORDER[best]

func _rar_color(rar: String) -> Color:
	return GachaData.RARITY[rar]["color"]

func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec and not _skip:
		await get_tree().process_frame
		t += get_process_delta_time()

func _play(results: Array) -> void:
	_busy = true
	_skip = false
	_ui.visible = false
	_bg_fx.visible = false
	_reset_stage()
	_stage.visible = true
	var best := _best_rarity(results)
	var col := _rar_color(best)
	await _charge(col)
	if not _skip:
		await _burst(col, best)
	_hide_fx()
	await _reveal(results, best)
	_again_btn.text = "Triệu hồi x%d" % _last_count
	_again_btn.disabled = int(_state["gems"]) < GachaData.cost(_last_count)
	_skip_btn.visible = false
	_result_row.reset_size()
	_layout()
	_result_row.modulate.a = 0.0
	_result_row.visible = true
	create_tween().tween_property(_result_row, "modulate:a", 1.0, 0.3)

func _reset_stage() -> void:
	for c in _cards.get_children():
		c.queue_free()
	_dim.color.a = 0.0
	_rays.modulate.a = 0.0
	_circle.visible = false
	_circle.modulate.a = 1.0
	_orb.radius = 0.0
	_orb.modulate.a = 1.0
	_flash.modulate.a = 0.0
	_banner.modulate.a = 0.0
	_shake = 0.0
	_stage.position = Vector2.ZERO
	_skip_btn.visible = true
	_result_row.visible = false

func _hide_fx() -> void:
	_circle.visible = false
	_orb.radius = 0.0
	_shake = 0.0

func _charge(col: Color) -> void:
	var dur := 1.9
	var base := Color(0.85, 0.9, 1.0)
	_circle.visible = true
	_circle.color = base
	_circle.power = 0.0
	_circle.scale = Vector2(0.5, 0.5)
	_orb.color = base
	_orb.radius = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_dim, "color:a", 0.65, dur * 0.5)
	tw.tween_property(_circle, "power", 1.0, dur)
	tw.tween_property(_circle, "scale", Vector2.ONE, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_orb, "radius", 38.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_property(_circle, "color", col, dur * 0.6).set_delay(dur * 0.4)   # hé lộ độ hiếm cao nhất
	tw.tween_property(_orb, "color", col, dur * 0.6).set_delay(dur * 0.4)
	tw.tween_property(self, "_shake", 3.0, dur)
	var center := get_viewport_rect().size * 0.5
	var t := 0.0
	while t < dur and not _skip:
		_sparks.converge(center, 190.0, _circle.color, 0.75)
		_sparks.converge(center, 190.0, _circle.color, 0.75)
		await get_tree().create_timer(0.045).timeout
		t += 0.045
	tw.kill()
	_dim.color.a = 0.65

func _fire_shock(at: Vector2, to_r: float, dur: float, col: Color, w := 6.0) -> void:
	var s: GachaVfx.Shockwave = _shocks[_shock_i % _shocks.size()]
	_shock_i += 1
	s.fire(at, to_r, dur, col, w)

func _burst(col: Color, best: String) -> void:
	var center := get_viewport_rect().size * 0.5
	var big := best == "SSR"
	var mid := best == "SR"
	_circle.visible = false
	_orb.radius = 38.0
	var otw := create_tween().set_parallel(true)
	otw.tween_property(_orb, "radius", 320.0, 0.3).set_ease(Tween.EASE_OUT)
	otw.tween_property(_orb, "modulate:a", 0.0, 0.3)
	_flash.color = Color.WHITE.lerp(col, 0.0 if big else 0.3)
	_flash.modulate.a = 1.0
	create_tween().tween_property(_flash, "modulate:a", 0.0, 0.9 if big else 0.5)
	_fire_shock(center, 620.0, 0.75, col, 7.0)
	_fire_shock(center, 420.0, 0.55, Color.WHITE, 3.0)
	if big:
		_fire_shock(center, 760.0, 0.95, col, 4.0)
	var count := 40
	if big:
		count = 220
	elif mid:
		count = 120
	elif best == "R":
		count = 70
	_sparks.burst(center, count, 240.0, col, 1.0)
	_rays.color = col
	if big or mid:
		_rays.modulate.a = 0.9
		create_tween().tween_property(_rays, "modulate:a", 0.5 if big else 0.25, 0.9)
		_show_banner("HUYỀN THOẠI!" if big else "CỰC HIẾM!", col)
	_shake = 8.0 if big else 4.0
	create_tween().tween_property(self, "_shake", 0.0, 0.5)
	await _wait(0.65 if big else 0.4)

func _show_banner(text: String, col: Color) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", col.lightened(0.2))
	_banner.modulate.a = 1.0
	_banner.scale = Vector2(2.4, 2.4)
	var tw := create_tween()
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(1.4)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.5)

func _slots(n: int) -> Array:
	var vs := get_viewport_rect().size
	var out: Array = []
	if n == 1:
		out.append(vs * 0.5 - GachaCard.CARD_SIZE * 0.5 + Vector2(0, -8))
		return out
	var cols := mini(n, 5)
	var rows := ceili(float(n) / float(cols))
	var pitch := Vector2(GachaCard.CARD_SIZE.x + 8.0, GachaCard.CARD_SIZE.y + 6.0)
	var total := Vector2(float(cols) * pitch.x - 8.0, float(rows) * pitch.y - 6.0)
	var origin := Vector2((vs.x - total.x) * 0.5, maxf(30.0, (vs.y - total.y) * 0.5 - 14.0))
	for i in n:
		out.append(origin + Vector2(float(i % cols) * pitch.x, floorf(float(i) / float(cols)) * pitch.y))
	return out

func _reveal(results: Array, best: String) -> void:
	var n := results.size()
	var center := get_viewport_rect().size * 0.5
	var slots := _slots(n)
	var scl := 1.9 if n == 1 else 1.0
	var cards: Array = []
	for i in n:
		var c := GachaCard.new()
		c.setup(results[i], bool(results[i]["new"]))
		c.base_scale = scl
		_cards.add_child(c)
		c.position = center - GachaCard.CARD_SIZE * 0.5
		c.scale = Vector2(0.2, 0.2)
		c.modulate.a = 0.0
		cards.append(c)
		var tw := create_tween().set_parallel(true)
		var d := float(i) * 0.06
		tw.tween_property(c, "position", slots[i], 0.45).set_delay(d).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(c, "scale", Vector2(scl, scl), 0.45).set_delay(d).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(d)
	await _wait(0.45 + float(n) * 0.06 + 0.25)
	for i in n:
		var c: GachaCard = cards[i]
		if _skip:
			c.show_face_now()
			continue
		await _flip_with_fx(c)
		if n > 1 and not _skip:
			await _wait(0.2)
	if best != "SSR":
		create_tween().tween_property(_rays, "modulate:a", 0.0, 0.6)
	await _wait(0.2)

func _flip_with_fx(c: GachaCard) -> void:
	var rar := String(c.item["rarity"])
	await c.flip()
	var at := c.position + GachaCard.CARD_SIZE * 0.5
	var col := _rar_color(rar)
	var pop := 1.0
	if rar == "SSR":
		_sparks.burst(at, 110, 230.0, col, 1.0)
		_fire_shock(at, 200.0, 0.6, col, 5.0)
		_fire_shock(at, 130.0, 0.45, Color.WHITE, 2.5)
		_flash.color = col.lightened(0.5)
		_flash.modulate.a = 0.45
		create_tween().tween_property(_flash, "modulate:a", 0.0, 0.4)
		_shake = 4.0
		create_tween().tween_property(self, "_shake", 0.0, 0.35)
		pop = 1.28
	elif rar == "SR":
		_sparks.burst(at, 50, 170.0, col, 0.8)
		_fire_shock(at, 120.0, 0.45, col, 3.5)
		pop = 1.18
	elif rar == "R":
		_sparks.burst(at, 16, 110.0, col, 0.6)
		pop = 1.08
	var tw := create_tween()
	tw.tween_property(c, "scale", Vector2.ONE * c.base_scale * pop, 0.12)
	tw.tween_property(c, "scale", Vector2.ONE * c.base_scale, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if rar == "SSR":
		await _wait(0.55)
	elif rar == "SR":
		await _wait(0.3)

func _close_stage() -> void:
	_stage.visible = false
	_stage.position = Vector2.ZERO
	_result_row.visible = false
	for c in _cards.get_children():
		c.queue_free()
	_ui.visible = true
	_bg_fx.visible = true
	_busy = false
	_refresh()
