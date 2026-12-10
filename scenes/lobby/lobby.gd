extends Node2D
## Sảnh chính (Grand Marketplace): dựng bản đồ, đưa nhân vật đã chọn vào cổng và bật HUD.
const MAP_SIZE := Vector2i(2048, 1536)
const MAP_SCENE := preload("res://grand_marketplace/map/grand_marketplace.tscn")
const HUD_SCENE := preload("res://luneth/ui/touch_hud.tscn")
const TITLE := "res://scenes/ui/Title.tscn"
const DUMMY_SCENE := preload("res://game/training_dummy.tscn")
# Vị trí (so với điểm xuất hiện) đã kiểm tra không đè vật cản trong collision_rects.json.
const DUMMY_OFFSETS := [Vector2(0, -100), Vector2(-120, -120), Vector2(120, -120)]

func _ready() -> void:
	var market := MAP_SCENE.instantiate()
	add_child(market)
	var sorted := market.get_node("Sorted")
	var path: String = GameState.get_hero().get("scene", "")
	if path == "" or not ResourceLoader.exists(path):
		path = HeroData.HEROES["assassin"]["scene"]
	var hero: Node2D = (load(path) as PackedScene).instantiate()
	sorted.add_child(hero)
	hero.global_position = sorted.get_node("PlayerSpawn").global_position
	var cam := hero.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.limit_left = 0
		cam.limit_top = 0
		cam.limit_right = MAP_SIZE.x
		cam.limit_bottom = MAP_SIZE.y
	_spawn_training_dummies(sorted, hero.global_position)
	add_child(HUD_SCENE.instantiate())
	for p in get_tree().get_nodes_in_group("interaction_points"):
		p.player_entered.connect(func(pt: InteractionPoint) -> void: print("[Interaction] ", pt.display_name, " (", pt.service, ")"))

## TẠM THỜI: 3 hình nộm để thử đòn đánh/skill ngay tại sảnh. Phase 5 sẽ thay bằng Training Arena.
func _spawn_training_dummies(sorted: Node, origin: Vector2) -> void:
	for off in DUMMY_OFFSETS:
		var d := DUMMY_SCENE.instantiate() as Node2D
		sorted.add_child(d)
		d.global_position = origin + off

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		GameState.go(TITLE)
