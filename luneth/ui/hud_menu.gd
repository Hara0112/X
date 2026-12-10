class_name LunethHudMenu
extends Control
## Menu trên HUD: hàng icon góc trên-phải (Cài đặt, BXH, Phúc lợi, Shop, Túi đồ),
## hàng nút chức năng giữa-dưới (Thám hiểm, Kỹ năng, Bạn bè, Bang hội, Thành tựu).
## Nút "Chỉnh sửa giao diện" nằm TRONG bảng Cài đặt (không còn nút bánh răng riêng).

signal edit_layout_requested
signal feature_pressed(id: String)

const DIR := "res://luneth/ui/menu/"
const TOP_ICON := 40.0
const BOTTOM_H := 34.0
const TOP_ITEMS := [["caidat", "settings"], ["bxh", "ranking"], ["phucloi", "rewards"], ["shop", "shop"], ["tuido", "bag"]]
const BOTTOM_ITEMS := [["thamhiem", "explore"], ["kynang", "skills"], ["banbe", "friends"], ["banghoi", "guild"], ["thanhtuu", "achievements"]]

const FOLD_SIZE := 28.0
const MARGIN := 8.0

## Các id chức năng đã có xử lý riêng (không hiện thông báo "sắp ra mắt").
var handled_ids: Array = []
var _buttons: Array[Control] = []   # các nút thường (kiểm tra chạm)
var _top_row: HBoxContainer
var _bottom_row: HBoxContainer
var _fold_btn: TextureButton
var _folded := false
var _modal: ColorRect
var _toast: Label
var _toast_t := 0.0
var _sound_btn: TextureButton
var _music_btn: TextureButton
var _sound_on := true
var _music_on := true

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_top()
    _build_bottom()
    _build_toast()
    _build_settings()
    get_viewport().size_changed.connect(_layout)
    _layout.call_deferred()

func _tex_button(file: String, h: float) -> TextureButton:
    var b := TextureButton.new()
    var tex := LunethTouchButton.mip_texture(load(DIR + file + ".png") as Texture2D)   # mipmap: thu nhỏ vẫn nét
    b.texture_normal = tex
    b.ignore_texture_size = true
    b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    b.focus_mode = Control.FOCUS_NONE
    var w := h * float(tex.get_width()) / float(tex.get_height())
    b.custom_minimum_size = Vector2(w, h)
    b.pivot_offset = Vector2(w, h) * 0.5
    b.button_down.connect(func() -> void: b.modulate = Color(0.72, 0.72, 0.72))
    b.button_up.connect(func() -> void: b.modulate = Color.WHITE)
    return b

func _build_top() -> void:
    var row := HBoxContainer.new()
    _top_row = row
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", 4)
    add_child(row)
    for it in TOP_ITEMS:
        var b := _tex_button(it[0], TOP_ICON)
        var id: String = it[1]
        b.pressed.connect(func() -> void: _on_item(id))
        row.add_child(b)
        _buttons.append(b)
    # nút thu gọn / mở rộng hàng icon (mũi tên)
    _fold_btn = _tex_button("fold", FOLD_SIZE)
    _fold_btn.flip_h = true   # đang mở: mũi tên chỉ sang phải (thu về góc)
    _fold_btn.pressed.connect(_toggle_fold)
    add_child(_fold_btn)

func _build_bottom() -> void:
    var row := HBoxContainer.new()
    _bottom_row = row
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", 4)
    add_child(row)
    for it in BOTTOM_ITEMS:
        var b := _tex_button(it[0], BOTTOM_H)
        var id: String = it[1]
        b.pressed.connect(func() -> void: _on_item(id))
        row.add_child(b)
        _buttons.append(b)

func _build_toast() -> void:
    _toast = UIStyle.label("", 11, UIStyle.GOLD)
    _toast.visible = false
    _toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_toast)

func _build_settings() -> void:
    _modal = ColorRect.new()
    _modal.color = Color(0.02, 0.01, 0.10, 0.6)
    _modal.visible = false
    _modal.mouse_filter = Control.MOUSE_FILTER_STOP
    _modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_modal)
    var center := CenterContainer.new()
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _modal.add_child(center)
    var panel := PanelContainer.new()
    var sb := UIStyle.box(Color(0.05, 0.04, 0.20, 0.96), UIStyle.PURPLE, 8, 2)
    sb.content_margin_left = 14
    sb.content_margin_right = 14
    sb.content_margin_top = 10
    sb.content_margin_bottom = 12
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 8)
    panel.add_child(vb)
    # tiêu đề + nút đóng
    var head := HBoxContainer.new()
    vb.add_child(head)
    var title := UIStyle.label("CÀI ĐẶT", 14, UIStyle.GOLD)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head.add_child(title)
    var close := _tex_button("close", 24.0)
    close.pressed.connect(close_settings)
    head.add_child(close)
    # âm thanh / nhạc
    var audio := HBoxContainer.new()
    audio.add_theme_constant_override("separation", 14)
    audio.alignment = BoxContainer.ALIGNMENT_CENTER
    vb.add_child(audio)
    _sound_btn = _tex_button("sound", 36.0)
    _sound_btn.pressed.connect(_toggle_sound)
    audio.add_child(_wrap_labeled(_sound_btn, "Âm thanh"))
    _music_btn = _tex_button("music", 36.0)
    _music_btn.pressed.connect(_toggle_music)
    audio.add_child(_wrap_labeled(_music_btn, "Nhạc nền"))
    # chỉnh sửa giao diện: nằm trong Cài đặt
    var edit := Button.new()
    edit.text = "Chỉnh sửa giao diện"
    edit.focus_mode = Control.FOCUS_NONE
    UIStyle.style_button(edit)
    edit.add_theme_font_size_override("font_size", 12)
    edit.custom_minimum_size = Vector2(200, 30)
    edit.pressed.connect(func() -> void:
        close_settings()
        edit_layout_requested.emit())
    vb.add_child(edit)
    var hint := UIStyle.label("Kéo thả để đổi vị trí, chỉnh kích thước và độ mờ của các nút.", 9, Color(0.75, 0.72, 0.9))
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.custom_minimum_size.x = 200
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vb.add_child(hint)

func _wrap_labeled(b: Control, text: String) -> Control:
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 2)
    b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    v.add_child(b)
    var l := UIStyle.label(text, 10)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_child(l)
    return v

# --- hành vi ------------------------------------------------------------------

## Đặt vị trí thủ công theo kích thước màn hình: nút thu gọn ở góc trên-phải, hàng icon ngay bên trái nó,
## hàng chức năng giữa-dưới.
func _layout() -> void:
    var vs := get_viewport_rect().size
    _top_row.reset_size()
    _bottom_row.reset_size()
    _fold_btn.position = Vector2(vs.x - MARGIN - FOLD_SIZE, MARGIN + (TOP_ICON - FOLD_SIZE) * 0.5)
    _top_row.position = Vector2(_fold_btn.position.x - 4.0 - _top_row.size.x, MARGIN)
    _bottom_row.position = Vector2((vs.x - _bottom_row.size.x) * 0.5, vs.y - 6.0 - _bottom_row.size.y)
    _toast.reset_size()
    _toast.position = Vector2((vs.x - _toast.size.x) * 0.5, _bottom_row.position.y - _toast.size.y - 6.0)

func _toggle_fold() -> void:
    _folded = not _folded
    _top_row.visible = not _folded
    _bottom_row.visible = not _folded   # thu gọn cả hàng chức năng phía dưới
    _fold_btn.flip_h = not _folded   # thu gọn: mũi tên chỉ sang trái (bấm để mở ra)

func _on_item(id: String) -> void:
    if id == "settings":
        open_settings()
        return
    feature_pressed.emit(id)
    if not handled_ids.has(id):
        _show_toast("Tính năng sắp ra mắt")

func open_settings() -> void:
    _modal.visible = true

func close_settings() -> void:
    _modal.visible = false

func is_settings_open() -> bool:
    return _modal != null and _modal.visible

func _toggle_sound() -> void:
    _sound_on = not _sound_on
    _sound_btn.texture_normal = LunethTouchButton.mip_texture(load(DIR + ("sound" if _sound_on else "mute") + ".png"))
    AudioServer.set_bus_mute(0, not _sound_on)

func _toggle_music() -> void:
    _music_on = not _music_on
    _music_btn.modulate = Color.WHITE if _music_on else Color(0.5, 0.5, 0.5)
    var idx := AudioServer.get_bus_index("Music")
    if idx >= 0:
        AudioServer.set_bus_mute(idx, not _music_on)

func _show_toast(text: String) -> void:
    _toast.text = text
    _toast.visible = true
    _layout()
    _toast_t = 1.6

func _process(delta: float) -> void:
    if _toast_t > 0.0:
        _toast_t -= delta
        if _toast_t <= 0.0:
            _toast.visible = false

## Điểm chạm có nằm trên menu không? (HUD điều khiển dùng để không bật joystick đè lên menu.)
func hit_test(p: Vector2) -> bool:
    if not visible:
        return false
    if is_settings_open():
        return true
    if _fold_btn.get_global_rect().grow(2.0).has_point(p):
        return true
    for b in _buttons:
        if b.is_visible_in_tree() and b.get_global_rect().grow(2.0).has_point(p):
            return true
    return false

func _unhandled_input(e: InputEvent) -> void:
    if is_settings_open() and e.is_action_pressed("ui_cancel"):
        close_settings()
        get_viewport().set_input_as_handled()
