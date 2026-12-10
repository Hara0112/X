class_name Hurtbox
extends Area2D

func get_hurtbox_owner() -> Node2D:
    return get_parent() as Node2D
