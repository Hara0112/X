class_name HeroAnimation
extends Node
## Chọn animation cho HeroBase. Thứ tự ưu tiên:
##  1) SpriteFrames đã gán sẵn cho node "Visuals" trong scene;
##  2) sprite sheet theo quy ước (SpriteSheetLoader, docs/SPRITE_SHEET_SPEC.md);
##  3) ẢNH TĨNH stand-in (placeholder, không phải animation): lật trái/phải, nhún khi chạy,
##     nhấc nhẹ khi ra đòn, đỏ khi bị đánh.
## Tên animation: "<hành_động>_<hướng>" (idle, walk, run, attack, cast, hit, death, và id skill).

const FEET_Y := 8.0   # chân nhân vật nằm dưới tâm CollisionShape2D (capsule cao 16)

var hero: HeroBase
var sprite: AnimatedSprite2D
var _stand_in := false
var _stand_in_y := 0.0
var _t := 0.0
var _pulse := 0.0
var _current := ""


func setup(p_hero: HeroBase) -> void:
    hero = p_hero
    sprite = hero.get_node_or_null("Visuals")
    if sprite == null:
        return
    hero.state_changed.connect(_on_state_changed)
    if sprite.sprite_frames == null:
        var frames := SpriteSheetLoader.build(str(hero.cfg.get("sheet_dir", hero.hero_id)))
        if frames != null:
            sprite.sprite_frames = frames
            sprite.centered = true
            var feet := float(frames.get_meta("feet_y", 84.0))
            var fh := float(frames.get_meta("frame_h", 96.0))
            var sc := float(frames.get_meta("scale", 1.0))
            sprite.scale = Vector2(sc, sc)
            if sc != 1.0:   # ảnh độ phân giải cao thu nhỏ: lọc mượt, không dùng nearest
                sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
            sprite.position = Vector2(0.0, FEET_Y - (feet - fh * 0.5) * sc)
    if sprite.sprite_frames == null:
        _make_stand_in()


func _make_stand_in() -> void:
    var path := "res://assets/characters/stand_in/%s_standin.png" % hero.hero_id
    var tex := load(path) as Texture2D
    if tex == null:
        push_warning("HeroAnimation: thiếu ảnh stand-in %s" % path)
        return
    var frames := SpriteFrames.new()
    frames.add_frame("default", tex)
    sprite.sprite_frames = frames
    sprite.animation = "default"
    sprite.centered = true
    _stand_in_y = roundf(FEET_Y - tex.get_height() * 0.5)
    sprite.position = Vector2(0.0, _stand_in_y)
    _stand_in = true


## Skill của Kaelen không có sheet riêng: dựng chuyển động bằng code từ các khung "attack"
## (0 sẵn sàng, 1 ngắm, 2 nổ súng, 3 thu súng) + dịch chuyển/nén giãn/bóng mờ, theo khung của skill (60 FPS).
const PROCEDURAL := ["star_shot", "crystal_pierce", "lunar_dash", "celestial_nova"]

var _skill := ""
var _base_pos := Vector2.ZERO
var _base_scale := Vector2.ONE
var _ghost_frame := -10


func play_action(id: String) -> void:
    _pulse = 1.0
    if PROCEDURAL.has(id) and sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("attack_e"):
        if _skill == "":
            _base_pos = sprite.position
            _base_scale = sprite.scale
        _skill = id
        _ghost_frame = -10
        return
    var category := "attack" if id == "basic" else "cast"
    _play([id, category])


func _process(delta: float) -> void:
    if hero == null or sprite == null:
        return
    if _skill != "":
        if hero.skills.active_id == _skill:
            _drive_skill()
            return
        _end_skill()
    var s := hero.state
    if s == HeroBase.State.IDLE or s == HeroBase.State.MOVING or s == HeroBase.State.RUNNING:
        _play(["run" if s == HeroBase.State.RUNNING else ("walk" if s == HeroBase.State.MOVING else "idle")])
    if _stand_in:
        _update_stand_in(delta)


func _end_skill() -> void:
    _skill = ""
    sprite.position = _base_pos
    sprite.scale = _base_scale
    _current = ""


func _drive_skill() -> void:
    var f := hero.skills.current_frame()
    var dir: String = HeroBase.DIR_NAMES[hero.facing_index]
    var d := hero.facing
    var fr := 0
    var off := Vector2.ZERO
    var sc := Vector2.ONE
    var running := false
    match _skill:
        "star_shot":     # ngắm (khung 1, hơi chồm tới) -> nổ súng giật lùi (khung 21) -> thu súng
            if f < 8:
                fr = 0
            elif f < 21:
                fr = 1
                off = d * minf(1.0, float(f - 8) / 8.0) * 1.2
            elif f < 27:
                var k := float(f - 21) / 6.0
                fr = 2
                off = -d * 3.5 * (1.0 - k)
                sc = Vector2(1.0 + 0.04 * (1.0 - k), 1.0 - 0.03 * (1.0 - k))
            else:
                fr = 3
        "crystal_pierce":   # sạc: hạ thấp + rung tăng dần; 3 phát giật ở khung 24/30/36
            if f < 24:
                var k := float(f) / 24.0
                fr = 0 if f < 6 else 1
                off = Vector2(sin(float(f) * 1.9) * 0.7 * k, 1.2 * k)
                sc = Vector2(1.0 + 0.03 * k, 1.0 - 0.06 * k)
            elif f < 42:
                var k := 1.0 - float((f - 24) % 6) / 6.0
                fr = 2
                off = -d * 4.5 * k
                sc = Vector2(1.0 + 0.05 * k, 1.0 - 0.04 * k)
            else:
                fr = 3
        "lunar_dash":    # lướt: dùng khung chạy, kéo giãn theo hướng lướt, để lại bóng mờ
            if f <= 13:
                running = true
                sc = Vector2(1.0 + 0.22 * absf(d.x) - 0.08 * absf(d.y), 1.0 + 0.22 * absf(d.y) - 0.08 * absf(d.x))
                if f - _ghost_frame >= 2:
                    _ghost_frame = f
                    _spawn_ghost()
            else:
                fr = 0
        "celestial_nova":   # nhấc lên lơ lửng, run nhẹ khi gom sức, rồi đáp xuống giật mạnh ở khung 54
            if f < 20:
                var k := float(f) / 20.0
                fr = 0
                off.y = -8.0 * k * k
            elif f < 54:
                fr = 1
                off = Vector2(sin(float(f) * 2.1) * 0.6, -8.0 + sin(float(f) * 0.45) * 0.8)
            elif f < 60:
                var k := float(f - 54) / 6.0
                fr = 2
                off = Vector2(0.0, -8.0 * maxf(0.0, 1.0 - k * 3.0)) - d * 5.0 * (1.0 - k)
                sc = Vector2(1.0 + 0.06 * (1.0 - k), 1.0 - 0.05 * (1.0 - k))
            else:
                fr = 3
    if running:
        var clip := "run_" + dir
        if sprite.sprite_frames.has_animation(clip) and (_current != clip or not sprite.is_playing()):
            _current = clip
            sprite.play(clip)
    else:
        var clip := "attack_" + dir
        if sprite.sprite_frames.has_animation(clip):
            if sprite.is_playing():
                sprite.stop()
            if sprite.animation != clip:
                sprite.animation = clip
            sprite.frame = fr
            _current = ""
    sprite.position = _base_pos + off
    sprite.scale = _base_scale * sc


func _spawn_ghost() -> void:
    var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
    if tex == null:
        return
    var g := Sprite2D.new()
    g.texture = tex
    g.texture_filter = sprite.texture_filter
    g.top_level = true
    g.show_behind_parent = true
    g.global_position = sprite.global_position
    g.scale = sprite.global_scale
    g.modulate = Color(0.55, 0.7, 1.0, 0.55)
    hero.add_child(g)
    var tw := g.create_tween()
    tw.tween_property(g, "modulate:a", 0.0, 0.22)
    tw.tween_callback(g.queue_free)


func _update_stand_in(delta: float) -> void:
    var dir: String = HeroBase.DIR_NAMES[hero.facing_index]
    if dir.contains("w"):
        sprite.flip_h = true
    elif dir.contains("e"):
        sprite.flip_h = false
    var moving := hero.state == HeroBase.State.MOVING or hero.state == HeroBase.State.RUNNING
    _t += delta * (14.0 if hero.state == HeroBase.State.RUNNING else 10.0)
    sprite.position.y = roundf(_stand_in_y - (absf(sin(_t)) * 2.0 if moving else 0.0))   # làm tròn: giữ pixel vuông
    _pulse = maxf(0.0, _pulse - delta * 4.0)
    sprite.position.y += roundf(_pulse * -2.0)   # nhấc nhẹ 2px khi ra đòn (không scale để không vỡ pixel)


func _on_state_changed(_old: int, new_state: int) -> void:
    match new_state:
        HeroBase.State.HITSTUN:
            sprite.modulate = Color(1.0, 0.55, 0.55)
            _play(["hit"])
        HeroBase.State.DEFEATED:
            sprite.modulate = Color(0.6, 0.6, 0.7, 0.6)
            _play(["death"])
        _:
            sprite.modulate = Color.WHITE


func _play(bases: Array) -> void:
    if sprite.sprite_frames == null:
        return
    var dir: String = HeroBase.DIR_NAMES[hero.facing_index]
    for b in bases:
        var c := "%s_%s" % [b, dir]
        if sprite.sprite_frames.has_animation(c):
            if c != _current or not sprite.is_playing():
                _current = c
                sprite.play(c)
            return
