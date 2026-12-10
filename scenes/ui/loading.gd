extends Control
## Màn hình loading: tải thật Lobby, map và toàn bộ frame hero, rồi chờ chạm để vào Title.
## Nền là tranh splash Astral Legends; thanh tiến trình và chữ được vẽ động để luôn khớp % thật.
const NEXT := "res://scenes/ui/Title.tscn"
const MIN_TIME := 2.5
const STATUS := [
	[0.0, "Đang tải tài nguyên... Vui lòng đợi trong giây lát!"],
	[0.35, "Đang gom các mảnh Shards..."],
	[0.65, "Đang dựng thành phố Astralis..."],
	[0.9, "Đang đánh thức Eternal Core..."],
]
const TIPS := [
	"Đỡ đòn đúng lúc để phản công và làm quái choáng.",
	"Né đúng khoảnh khắc (Perfect Dodge) sẽ làm chậm thời gian.",
	"Vũ khí huyền thoại rơi từ World Boss và Raid.",
	"Lập tổ đội để chinh phục dungeon khó hơn.",
]
var _paths: Array[String] = []
var _shown := 0.0
var _value := 0.0
var _t := 0.0
var _done := false
var _leaving := false
var _failed := false
var _tip_i := 0
var _barvisual: Control
var _pct: Label
var _status: Label
var _tip: Label
var _start: Label

func _ready() -> void:
	_build()
	var wanted: Array[String] = ["res://scenes/lobby/Lobby.tscn", "res://assets/maps/lobby_astralis.png"]
	for hero in HeroData.HEROES:
		var scene_path: String = HeroData.HEROES[hero].get("scene", "")
		if scene_path != "" and not wanted.has(scene_path):
			wanted.append(scene_path)
		for anim in HeroData.HEROES[hero]["anims"]:
			for p in HeroData.HEROES[hero]["anims"][anim]:
				if not wanted.has(p):
					wanted.append(p)
	# Chỉ tải những tài nguyên thật sự tồn tại (nhân vật chưa có sprite thì bỏ qua, không báo lỗi).
	for p in wanted:
		if ResourceLoader.exists(p):
			_paths.append(p)
	for p in _paths:
		ResourceLoader.load_threaded_request(p)
	var timer := Timer.new()
	timer.wait_time = 3.2
	timer.autostart = true
	timer.timeout.connect(func():
		_tip_i = (_tip_i + 1) % TIPS.size()
		_tip.text = TIPS[_tip_i])
	add_child(timer)

func _build() -> void:
	UIStyle.add_bg(self, 0.0, UIStyle.LOADING_IMAGE)
	_add_scrim()

	var box := VBoxContainer.new()
	box.anchor_left = 0.08
	box.anchor_right = 0.92
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_top = -148
	box.offset_bottom = -34
	box.add_theme_constant_override("separation", 12)
	add_child(box)

	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 6)
	box.add_child(status_row)
	_status = UIStyle.label(STATUS[0][1], 16)
	status_row.add_child(_status)
	_pct = UIStyle.label("0%", 16, UIStyle.GOLD)
	status_row.add_child(_pct)

	_barvisual = Control.new()
	_barvisual.custom_minimum_size = Vector2(0, 20)
	_barvisual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barvisual.draw.connect(_draw_bar)
	box.add_child(_barvisual)

	var tip_row := HBoxContainer.new()
	tip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tip_row.add_theme_constant_override("separation", 8)
	box.add_child(tip_row)
	tip_row.add_child(UIStyle.label("✦", 13, UIStyle.CYAN))
	_tip = UIStyle.label(TIPS[0], 12, Color(0.82, 0.86, 0.97))
	tip_row.add_child(_tip)
	tip_row.add_child(UIStyle.label("✦", 13, UIStyle.GOLD))

	_start = UIStyle.label("CHẠM ĐỂ BẮT ĐẦU", 15, UIStyle.GOLD)
	_start.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start.visible = false
	box.add_child(_start)

## Lớp phủ tối phía dưới để chữ/thanh tiến trình luôn đọc được dù tranh nền sáng hay tối.
func _add_scrim() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.01, 0.06, 0.0))
	grad.set_color(1, Color(0.02, 0.01, 0.06, 1.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.anchor_top = 0.50
	shade.anchor_right = 1.0
	shade.anchor_bottom = 0.80
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var solid := ColorRect.new()
	solid.color = Color(0.02, 0.01, 0.06, 1.0)
	solid.anchor_top = 0.80
	solid.anchor_right = 1.0
	solid.anchor_bottom = 1.0
	solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(solid)

## Thanh tiến trình tự vẽ: nền tối bo góc, phần đã tải là gradient cyan→vàng,
## hai đầu có viên kim cương tĩnh, và một viên kim cương trắng chạy theo mép tiến trình.
func _draw_bar() -> void:
	var w := _barvisual.size.x
	var h := _barvisual.size.y
	if w <= 0.0:
		return
	var r := h * 0.5
	_barvisual.draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.03, 0.14, 0.95), true)
	_barvisual.draw_rect(Rect2(1, 1, w - 2, h - 2), Color(0.27, 0.20, 0.49, 1.0), false, 2.0)
	var fw: float = w * clampf(_value / 100.0, 0.0, 1.0)
	if fw > 6.0:
		var pts := PackedVector2Array([
			Vector2(3, 3), Vector2(fw - 3, 3), Vector2(fw - 3, h - 3), Vector2(3, h - 3)])
		var cols := PackedColorArray([UIStyle.CYAN, UIStyle.GOLD, UIStyle.GOLD, UIStyle.CYAN])
		_barvisual.draw_polygon(pts, cols)
	_draw_spark(Vector2(0, r), UIStyle.CYAN, 9.0)
	_draw_spark(Vector2(w, r), UIStyle.GOLD, 9.0)
	if fw > 2.0:
		_draw_spark(Vector2(fw, r), Color.WHITE, 11.0)

func _draw_spark(c: Vector2, col: Color, sz: float) -> void:
	_barvisual.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -sz), c + Vector2(sz * 0.55, 0),
		c + Vector2(0, sz), c + Vector2(-sz * 0.55, 0)]), col)

func _process(delta: float) -> void:
	_t += delta
	if _failed:
		return
	var sum := 0.0
	for p in _paths:
		var prog := []
		var st := ResourceLoader.load_threaded_get_status(p, prog)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			sum += 1.0
		elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS and prog.size() > 0:
			sum += prog[0]
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_failed = true
			_status.text = "Lỗi tải: " + p
			return
	var target := minf(sum / _paths.size(), clampf(_t / MIN_TIME, 0.0, 1.0))
	_shown = move_toward(_shown, target, delta * 0.8)
	_value = _shown * 100.0
	_pct.text = str(int(_value)) + "%"
	_barvisual.queue_redraw()
	for s in STATUS:
		if _shown >= s[0] and not _done:
			_status.text = s[1]
	if _shown >= 1.0 and not _leaving:
		_done = true
		_status.text = "Sẵn sàng, Wanderer!"
		_start.visible = true
		_start.modulate.a = 0.55 + 0.45 * sin(_t * 5.0)

func _input(e: InputEvent) -> void:
	if _done and not _leaving and ((e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed) or (e is InputEventKey and e.pressed)):
		_leaving = true
		GameState.go(NEXT)
