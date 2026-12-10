class_name InteractionPoint
extends Area2D
## Marks where a merchant NPC stands (npc_position) and the zone where the player can interact.

signal player_entered(point: InteractionPoint)
signal player_exited(point: InteractionPoint)

@export var npc_id := ""
@export var display_name := ""
@export var service := ""
@export var npc_position := Vector2.ZERO  # global position for the NPC sprite

var player_inside := false

func _ready() -> void:
    collision_layer = 0
    collision_mask = 2
    add_to_group("interaction_points")
    body_entered.connect(func(_b: Node2D) -> void:
        player_inside = true
        player_entered.emit(self))
    body_exited.connect(func(_b: Node2D) -> void:
        player_inside = false
        player_exited.emit(self))
