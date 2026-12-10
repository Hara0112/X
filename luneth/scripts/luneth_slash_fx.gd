class_name LunethSlashFx
extends RefCounted
## VFX đòn đánh thường của Luneth (ảnh trong assets/characters/assassin/vfx/). Chỉ hiển thị.
## swing() gọi đúng khung gây sát thương; impact() gọi cho mỗi mục tiêu trúng đòn.

const SET := "assassin"
## đòn -> [ảnh, bề rộng px, khoảng cách phía trước, độ đậm]
const SWINGS := {
    "attack_1": ["slash", 56.0, 18.0, 0.75],
    "attack_2": ["crescent", 58.0, 18.0, 0.75],
    "attack_3": ["ring", 84.0, 2.0, 0.85],
    "attack_4": ["cross", 78.0, 30.0, 1.0],
}


static func swing(owner: Node2D, action_id: String, facing: Vector2) -> void:
    if not SWINGS.has(action_id):
        return
    var d: Array = SWINGS[action_id]
    var pos := owner.global_position + Vector2(0, -14) + facing * float(d[2])
    var s := HeroSpriteFx._sprite(owner.get_parent(), d[0], pos, 0.0, d[1], 41, SET)
    if s == null:
        return
    s.flip_h = facing.x < -0.1
    s.modulate.a = d[3]
    _pop(s, 0.8, 1.2, 0.18)
    if action_id == "attack_4":
        var r := HeroSpriteFx._sprite(owner.get_parent(), "thin_ring", pos, 0.0, 44.0, 40, SET)
        if r != null:
            _pop(r, 0.5, 2.0, 0.3)


static func impact(parent: Node, pos: Vector2, finisher: bool) -> void:
    var at := pos + Vector2(0, -10)
    var star := HeroSpriteFx._sprite(parent, "star", at, randf_range(-0.4, 0.4), 18.0 if finisher else 11.0, 42, SET)
    if star != null:
        _pop(star, 0.6, 1.5, 0.16)
    if finisher:
        var cloud := HeroSpriteFx._sprite(parent, "cloud", at, 0.0, 34.0, 39, SET)
        if cloud != null:
            cloud.modulate.a = 0.7
            _pop(cloud, 0.7, 1.4, 0.4)
    for i in (7 if finisher else 3):
        var sh := HeroSpriteFx._sprite(parent, "shard_%d" % (randi() % 6), at, randf() * TAU, randf_range(4.0, 7.0), 41, SET)
        if sh == null:
            continue
        var to := at + Vector2.from_angle(randf() * TAU) * randf_range(12.0, 26.0)
        var tw := sh.create_tween().set_parallel(true)
        tw.tween_property(sh, "global_position", to, 0.3).set_ease(Tween.EASE_OUT)
        tw.tween_property(sh, "modulate:a", 0.0, 0.3)
        tw.chain().tween_callback(sh.queue_free)


static func _pop(s: Sprite2D, from: float, to: float, time: float) -> void:
    var base := s.scale
    s.scale = base * from
    var tw := s.create_tween().set_parallel(true)
    tw.tween_property(s, "scale", base * to, time).set_ease(Tween.EASE_OUT)
    tw.tween_property(s, "modulate:a", 0.0, time).set_delay(time * 0.35)
    tw.chain().tween_callback(s.queue_free)
