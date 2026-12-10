class_name LunethTouchControls
extends Control
## Multi-touch controls: floating/fixed joystick, attack, 4 skills, Wind Dance (only when Flow is full).
## There is intentionally NO dash button (owner decision): dash stays on keyboard (Space) until it becomes an equippable Mobility skill.
## Layout (position, size, opacity, joystick mode) is saved to user://hud_layout.json and editable in-game (Cài đặt → Chỉnh sửa giao diện, hoặc F10).
## Shown automatically on touch devices; F9 toggles it on desktop (mouse is emulated as touch).

const LAYOUT_PATH := "user://hud_layout.json"
const MIN_SCALE := 0.6
const MAX_SCALE := 1.6
const RELEASE_DELAY := 0.05
const EDGE_MARGIN := 10.0   # nút không được dính sát mép màn hình

const DEFAULTS := {
    "attack": {"a": "br", "x": -58.0, "y": -58.0, "s": 1.0},
    "skill_1": {"a": "br", "x": -142.0, "y": -78.0, "s": 1.0},
    "skill_2": {"a": "br", "x": -124.0, "y": -124.0, "s": 1.0},
    "skill_3": {"a": "br", "x": -76.0, "y": -148.0, "s": 1.0},
    "skill_4": {"a": "br", "x": -28.0, "y": -134.0, "s": 1.0},
    "wind_dance": {"a": "br", "x": -214.0, "y": -52.0, "s": 1.0},
    "joystick": {"a": "bl", "x": 84.0, "y": -84.0, "s": 1.0},
}
const HINTS := {"attack": "J", "skill_1": "U", "skill_2": "I", "skill_3": "O", "skill_4": "P", "wind_dance": "L"}

## Nhân vật đang điều khiển (LunethController hoặc HeroBase). Gán lại sẽ gắn skill vào các nút.
var luneth: Node:
    set(value):
        if value == luneth:
            return
        luneth = value
        _bind_hero()
var layout := {}
var opacity := 0.9
var floating := true
var edit_mode := false
## Menu HUD gán vào: trả về true nếu điểm chạm nằm trên menu (không bật joystick/nút ở đó).
var ui_blocker := Callable()

signal edit_mode_changed(on: bool)

var joystick: LunethJoystick
var items := {}      # name -> Control (LunethTouchButton or LunethJoystick)
var _owners := {}    # touch index -> Control
var _pending: Array = []
var _selected: Control
var _drag_index := -1
var _drag_offset := Vector2.ZERO
var _panel: PanelContainer
var _status: Label

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _load_layout()
    joystick = LunethJoystick.new()
    joystick.setup()
    add_child(joystick)
    items["joystick"] = joystick
    _add_button("attack", "attack", "attack", "btn_big", "attack")
    (items["attack"] as LunethTouchButton).show_icon = false   # hình nút mới đã có thanh kiếm
    for i in 4:   # nút skill trống: ẩn cho tới khi có skill được trang bị (set_skill)
        _add_button("skill_%d" % (i + 1), "skill_%d" % (i + 1), "skill", "btn_small", "attack", LunethSkills.SLOTS.get("skill_%d" % (i + 1), ""))
    _add_button("wind_dance", "wind_dance", "wind", "btn_wind_dance", "wind_dance")
    (items["wind_dance"] as LunethTouchButton).show_icon = false   # hình nút mới đã có sẵn hình nhân vật
    _build_edit_panel()
    get_viewport().size_changed.connect(_apply_layout)
    var touch := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
    visible = touch
    for b in items.values():
        if b is LunethTouchButton:
            b.show_hint = not touch
    _apply_layout()

## Với HeroBase: 4 nút skill + nút đánh thường lấy icon và skill_id từ loadout của nhân vật.
func _bind_hero() -> void:
    if luneth == null or not is_instance_valid(luneth) or not luneth.has_method("slot_skill_id"):
        return
    for i in 4:
        var b := items.get("skill_%d" % (i + 1)) as LunethTouchButton
        if b != null:
            var id: String = luneth.slot_skill_id(i)
            var steer: bool = id != "" and luneth.has_method("skill_is_steerable") and luneth.skill_is_steerable(id)
            b.set_skill(id, luneth.skill_icon_path(id), steer)
    var atk := items.get("attack") as LunethTouchButton
    if atk != null:
        atk.set_icon_path(luneth.basic_icon_path())

func _add_button(item_name: String, action: String, kind: String, ring: String, icon_name: String, skill_id: String = "") -> void:
    var b := LunethTouchButton.new()
    b.setup(kind, action, ring, icon_name, skill_id, HINTS.get(item_name, ""))
    b.released.connect(_queue_release)
    add_child(b)
    items[item_name] = b

# --- layout ---------------------------------------------------------------

func _load_layout() -> void:
    layout = DEFAULTS.duplicate(true)
    if FileAccess.file_exists(LAYOUT_PATH):
        var data = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
        if typeof(data) == TYPE_DICTIONARY:
            opacity = clampf(float(data.get("opacity", opacity)), 0.3, 1.0)
            floating = bool(data.get("floating", floating))
            var saved: Dictionary = data.get("items", {})
            for k in saved:
                if layout.has(k):
                    for f in ["x", "y", "s"]:
                        if saved[k].has(f):
                            layout[k][f] = float(saved[k][f])

func save_layout() -> void:
    var out := {}
    for k in layout:
        out[k] = {"x": layout[k]["x"], "y": layout[k]["y"], "s": layout[k]["s"]}
    var f := FileAccess.open(LAYOUT_PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify({"version": 1, "opacity": opacity, "floating": floating, "items": out}))

func _origin(anchor: String) -> Vector2:
    var vs := get_viewport_rect().size
    match anchor:
        "bl":
            return Vector2(0, vs.y)
        "tr":
            return Vector2(vs.x, 0)
        _:
            return vs

func _apply_layout() -> void:
    for k in items:
        var it: Control = items[k]
        var cfg: Dictionary = layout[k]
        var s := float(cfg["s"])
        it.scale = Vector2(s, s)
        var c := _origin(cfg["a"]) + Vector2(cfg["x"], cfg["y"])
        if it is LunethJoystick:
            it.floating = floating
            it.place_home(c)
        else:
            var r := it.size.x * 0.5 * s + EDGE_MARGIN
            var vs := get_viewport_rect().size
            c = Vector2(clampf(c.x, r, maxf(r, vs.x - r)), clampf(c.y, r, maxf(r, vs.y - r)))
            it.position = c - it.size * 0.5
    _apply_opacity()

func _apply_opacity() -> void:
    for k in items:
        var it: Control = items[k]
        var a := opacity
        if it is LunethJoystick and it.touch_index < 0 and not edit_mode:
            a *= 0.65
        it.modulate = Color(1, 1, 1, a)

func reset_layout() -> void:
    layout = DEFAULTS.duplicate(true)
    opacity = 0.9
    floating = true
    _apply_layout()
    save_layout()

# --- frame update -----------------------------------------------------------

func _process(delta: float) -> void:
    if Input.is_action_just_pressed("toggle_touch_hud"):
        visible = not visible
        if not visible:
            _release_all()
    if Input.is_action_just_pressed("edit_hud"):
        set_edit_mode(not edit_mode)
    for i in range(_pending.size() - 1, -1, -1):
        _pending[i]["t"] -= delta
        if _pending[i]["t"] <= 0.0:
            Input.action_release(_pending[i]["a"])
            _pending.remove_at(i)
    if not visible:
        return
    var wd := items["wind_dance"] as LunethTouchButton
    var flow: Variant = luneth.get("flow") if (luneth != null and is_instance_valid(luneth)) else null
    var wd_ready: bool = flow != null and flow.value >= flow.max_value() and not flow.wind_dance_active
    var show_wd := wd_ready or edit_mode
    if wd.visible and not show_wd and wd.pressed:
        wd.release()
    wd.visible = show_wd
    for k in items:
        var b: Variant = items[k]
        if b is LunethTouchButton and b.kind == "skill":
            b.visible = b.skill_id != "" or edit_mode
    for k in items:
        if items[k] is LunethTouchButton:
            items[k].refresh(luneth if (luneth != null and is_instance_valid(luneth)) else null)
    _apply_opacity()

func _queue_release(action: String) -> void:
    _pending.append({"a": action, "t": RELEASE_DELAY})

func _release_all() -> void:
    for idx in _owners.keys():
        _end_touch(idx)
    _owners.clear()

# --- input -----------------------------------------------------------------

func _input(event: InputEvent) -> void:
    if not visible:
        return
    if event is InputEventScreenTouch:
        if edit_mode:
            _edit_touch(event)
        elif event.pressed:
            _touch_down(event.index, event.position)
        else:
            _end_touch(event.index)
    elif event is InputEventScreenDrag:
        if edit_mode:
            _edit_drag(event)
        elif _owners.has(event.index):
            var o: Control = _owners[event.index]
            if o is LunethJoystick:
                (o as LunethJoystick).move(event.position)
            elif o is LunethTouchButton:
                (o as LunethTouchButton).drag(event.position)

func _joystick_zone() -> Rect2:
    var vs := get_viewport_rect().size
    return Rect2(0, vs.y * 0.2, vs.x * 0.5, vs.y * 0.8)

func _touch_down(idx: int, p: Vector2) -> void:
    if ui_blocker.is_valid() and ui_blocker.call(p):
        return
    for k in items:
        var it: Control = items[k]
        if it is LunethTouchButton and it.hit(p):
            it.press(idx)
            _owners[idx] = it
            get_viewport().set_input_as_handled()
            return
    if joystick.touch_index < 0 and (_joystick_zone().has_point(p) if floating else joystick.hit_fixed(p)):
        joystick.begin(idx, p, _joystick_zone())
        _owners[idx] = joystick
        get_viewport().set_input_as_handled()

func _end_touch(idx: int) -> void:
    if not _owners.has(idx):
        return
    var o: Control = _owners[idx]
    if o is LunethJoystick:
        (o as LunethJoystick).end()
    elif o is LunethTouchButton:
        (o as LunethTouchButton).release()
    _owners.erase(idx)

# --- edit mode ----------------------------------------------------------------

func set_edit_mode(on: bool) -> void:
    if on == edit_mode:
        return
    if on:
        _release_all()
    edit_mode = on
    _panel.visible = on
    edit_mode_changed.emit(on)
    if not on:
        _select(null)
        save_layout()
    _apply_opacity()

func _build_edit_panel() -> void:
    _panel = PanelContainer.new()
    _panel.visible = false
    add_child(_panel)
    var vb := VBoxContainer.new()
    _panel.add_child(vb)
    _status = Label.new()
    _status.text = "Kéo nút để di chuyển. Chạm để chọn nút."
    _status.add_theme_font_size_override("font_size", 9)
    vb.add_child(_status)
    var hb := HBoxContainer.new()
    vb.add_child(hb)
    var specs := [["Nhỏ -", func() -> void: _scale_selected(-0.1)], ["To +", func() -> void: _scale_selected(0.1)],
        ["Mờ -", func() -> void: _change_opacity(-0.1)], ["Rõ +", func() -> void: _change_opacity(0.1)],
        ["Joystick: nổi/cố định", func() -> void: _toggle_floating()], ["Đặt lại", func() -> void: reset_layout()], ["Xong", func() -> void: set_edit_mode(false)]]
    for s in specs:
        var b := Button.new()
        b.text = s[0]
        b.focus_mode = Control.FOCUS_NONE
        b.add_theme_font_size_override("font_size", 9)
        b.pressed.connect(s[1])
        hb.add_child(b)
    _panel.position = Vector2(8, 80)

func _select(it: Control) -> void:
    if _selected is LunethTouchButton:
        (_selected as LunethTouchButton).selected = false
    _selected = it
    if _selected is LunethTouchButton:
        (_selected as LunethTouchButton).selected = true

func _scale_selected(delta: float) -> void:
    if _selected == null:
        _status.text = "Hãy chọn một nút hoặc joystick trước."
        return
    for k in items:
        if items[k] == _selected:
            layout[k]["s"] = clampf(float(layout[k]["s"]) + delta, MIN_SCALE, MAX_SCALE)
    _apply_layout()
    save_layout()

func _change_opacity(delta: float) -> void:
    opacity = clampf(opacity + delta, 0.3, 1.0)
    _apply_opacity()
    save_layout()

func _toggle_floating() -> void:
    floating = not floating
    _status.text = "Joystick: " + ("nổi (xuất hiện dưới ngón tay)" if floating else "cố định")
    _apply_layout()
    save_layout()

func _item_at(p: Vector2) -> Control:
    for k in items:
        var it: Control = items[k]
        if it is LunethJoystick:
            if it.hit_fixed(p):
                return it
        elif it is LunethTouchButton and it.hit(p):
            return it
    return null

func _edit_touch(event: InputEventScreenTouch) -> void:
    if event.pressed:
        if _panel.get_global_rect().has_point(event.position):
            return
        var it := _item_at(event.position)
        _select(it)
        if it != null:
            _drag_index = event.index
            _drag_offset = event.position - (it.global_position + it.pivot_offset)
            get_viewport().set_input_as_handled()
    elif event.index == _drag_index:
        _drag_index = -1
        save_layout()

func _edit_drag(event: InputEventScreenDrag) -> void:
    if event.index != _drag_index or _selected == null:
        return
    for k in items:
        if items[k] == _selected:
            var c: Vector2 = event.position - _drag_offset
            var o := _origin(layout[k]["a"])
            layout[k]["x"] = c.x - o.x
            layout[k]["y"] = c.y - o.y
    _apply_layout()
