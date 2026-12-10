class_name LunethHud
extends CanvasLayer
## HUD của nhân vật đang chơi (Luneth, Kaelen, Seraphyne): status (HP, Flow, Wind Dance, Wind Marks, combo) + touch controls + menu.
## Add touch_hud.tscn to any scene; it finds Luneth through the "player" group.

var luneth: Node
var status: LunethHudStatus
var controls: LunethTouchControls
var menu: LunethHudMenu
const GACHA_SCENE := preload("res://scenes/gacha/Gacha.tscn")
var _gacha_layer: CanvasLayer
var _hud_prev := [true, true, true]

func _ready() -> void:
    layer = 20
    status = LunethHudStatus.new()
    add_child(status)
    controls = LunethTouchControls.new()
    add_child(controls)
    menu = LunethHudMenu.new()
    add_child(menu)
    controls.ui_blocker = menu.hit_test
    controls.edit_mode_changed.connect(func(on: bool) -> void: menu.visible = not on)
    menu.edit_layout_requested.connect(_on_edit_layout_requested)
    menu.handled_ids = ["shop"]
    menu.feature_pressed.connect(_on_menu_feature)

## Icon Shop mở màn Triệu hồi (gacha) dạng lớp phủ; trò chơi tạm dừng trong lúc mở.
func _on_menu_feature(id: String) -> void:
    if id == "shop":
        open_gacha()

func open_gacha() -> void:
    if _gacha_layer != null:
        return
    controls._release_all()
    _hud_prev = [status.visible, controls.visible, menu.visible]
    status.visible = false
    controls.visible = false
    menu.visible = false
    _gacha_layer = CanvasLayer.new()
    _gacha_layer.layer = 60
    _gacha_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(_gacha_layer)
    var g := GACHA_SCENE.instantiate()
    _gacha_layer.add_child(g)
    g.closed.connect(_close_gacha)
    get_tree().paused = true

func _close_gacha() -> void:
    get_tree().paused = false
    if _gacha_layer != null:
        _gacha_layer.queue_free()
        _gacha_layer = null
    status.visible = _hud_prev[0]
    controls.visible = _hud_prev[1]
    menu.visible = _hud_prev[2]

func _on_edit_layout_requested() -> void:
    controls.visible = true   # trên máy tính HUD cảm ứng đang ẩn: bật lên để chỉnh
    controls.set_edit_mode(true)

func _process(_delta: float) -> void:
    if luneth == null or not is_instance_valid(luneth):
        luneth = get_tree().get_first_node_in_group("player")
        if luneth == null:
            return
        status.bind(luneth)
    controls.luneth = luneth
