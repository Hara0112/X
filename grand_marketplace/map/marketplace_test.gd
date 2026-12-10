extends Node2D
## Drops Luneth into the marketplace at the gate and limits the camera to the map.

const MAP_SIZE := Vector2i(2048, 1536)

@onready var market: Node2D = $GrandMarketplace

func _ready() -> void:
    var luneth: LunethController = preload("res://luneth/scenes/luneth.tscn").instantiate()
    var sorted: Node2D = market.get_node("Sorted")
    sorted.add_child(luneth)
    luneth.global_position = sorted.get_node("PlayerSpawn").global_position
    add_child(preload("res://luneth/ui/touch_hud.tscn").instantiate())
    var cam: Camera2D = luneth.get_node("Camera2D")
    cam.limit_left = 0
    cam.limit_top = 0
    cam.limit_right = MAP_SIZE.x
    cam.limit_bottom = MAP_SIZE.y
    for p in get_tree().get_nodes_in_group("interaction_points"):
        p.player_entered.connect(func(pt: InteractionPoint) -> void: print("[Interaction] ", pt.display_name, " (", pt.service, ")"))
