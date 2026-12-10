class_name HeroSpriteFx
extends RefCounted
## VFX dùng ảnh thật, mỗi nhân vật một bộ trong assets/characters/<bộ>/vfx/:
##   "archer" = Kaelen (đạn, nổ sao, mảnh vỡ, bụi), "mage" = Seraphyne (đạn phép, vòng phép, tinh thể, sao lấp lánh).
## Chỉ hiển thị - không chứa logic chiến đấu. Mọi ảnh dùng lọc mượt + mipmap (ảnh gốc lớn, vẽ thu nhỏ).
## Bộ được chọn bằng khoá "fx" trong event JSON (đạn) hoặc "fx_set" ở gốc data/heroes/<id>.json.

const ROOT := "res://assets/characters/%s/vfx/"
static var _cache: Dictionary = {}
static var _add_mat: CanvasItemMaterial


static func tex(name: String, fx_set := "archer") -> Texture2D:
    var key := fx_set + "/" + name
    if _cache.has(key):
        return _cache[key]
    var t := load((ROOT % fx_set) + name + ".png") as Texture2D
    if t != null:
        t = LunethTouchButton.mip_texture(t)
    _cache[key] = t
    return t


static func _sprite(parent: Node, name: String, pos: Vector2, rot: float, px_w: float, z := 41, fx_set := "archer") -> Sprite2D:
    var t := tex(name, fx_set)
    if t == null or parent == null:
        return null
    var s := Sprite2D.new()
    s.texture = t
    s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    s.z_as_relative = false
    s.z_index = z
    s.scale = Vector2.ONE * (px_w / float(t.get_width()))
    s.rotation = rot
    parent.add_child(s)
    s.global_position = pos
    return s


## Cộng sáng (tia chớp, vòng sáng): trên nền sáng sẽ ra trắng chói, nên chỉ dùng cho khoảnh khắc ngắn.
static func _additive(s: Sprite2D) -> void:
    if s == null:
        return
    if _add_mat == null:
        _add_mat = CanvasItemMaterial.new()
        _add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    s.material = _add_mat


## Va chạm của đạn: fx_set "archer" = nổ sao + mảnh vỡ + khói (+bụi ở tường); "mage" = chớp sao + vòng tinh thể.
static func impact(parent: Node, pos: Vector2, dir: Vector2, on_wall: bool, fx_set := "archer") -> void:
    if fx_set == "mage":
        _impact_mage(parent, pos, dir, on_wall)
        return
    var back := dir.angle() + PI
    var burst := _sprite(parent, "impact_burst", pos, back, 26.0)
    if burst != null:
        var end_scale := burst.scale * 1.9
        burst.scale *= 0.5
        var tw := burst.create_tween().set_parallel(true)
        tw.tween_property(burst, "scale", end_scale, 0.22).set_ease(Tween.EASE_OUT)
        tw.tween_property(burst, "modulate:a", 0.0, 0.22).set_delay(0.04)
        tw.chain().tween_callback(burst.queue_free)
    var smoke := _sprite(parent, "impact_smoke", pos, randf() * TAU, 18.0, 40)
    if smoke != null:
        smoke.modulate.a = 0.8
        var tws := smoke.create_tween().set_parallel(true)
        tws.tween_property(smoke, "scale", smoke.scale * 1.7, 0.4).set_ease(Tween.EASE_OUT)
        tws.tween_property(smoke, "modulate:a", 0.0, 0.4)
        tws.tween_property(smoke, "global_position", pos + Vector2(0, -6), 0.4)
        tws.chain().tween_callback(smoke.queue_free)
    for i in 5:
        var sh := _sprite(parent, "shard_%d" % (randi() % 6), pos, randf() * TAU, randf_range(5.0, 9.0))
        if sh == null:
            continue
        var d := Vector2.from_angle(back + randf_range(-1.1, 1.1))
        var to := pos + d * randf_range(14.0, 30.0) + Vector2(0, randf_range(2.0, 10.0))
        var tw2 := sh.create_tween().set_parallel(true)
        tw2.tween_property(sh, "global_position", to, 0.38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
        tw2.tween_property(sh, "rotation", sh.rotation + randf_range(-5.0, 5.0), 0.38)
        tw2.tween_property(sh, "modulate:a", 0.0, 0.2).set_delay(0.18)
        tw2.chain().tween_callback(sh.queue_free)
    if on_wall:
        var dust := _sprite(parent, "impact_dust", pos, 0.0, 22.0, 39)
        if dust != null:
            dust.modulate.a = 0.85
            var twd := dust.create_tween().set_parallel(true)
            twd.tween_property(dust, "scale", dust.scale * 1.6, 0.5).set_ease(Tween.EASE_OUT)
            twd.tween_property(dust, "modulate:a", 0.0, 0.5)
            twd.chain().tween_callback(dust.queue_free)


## Astral Bolt trúng: chớp sao (cộng sáng) + vòng tinh thể nở ra + tinh thể bắn ngược + sao lấp lánh bay lên.
static func _impact_mage(parent: Node, pos: Vector2, dir: Vector2, on_wall: bool) -> void:
    var back := dir.angle() + PI
    var flash := _sprite(parent, "starburst", pos, 0.0, 34.0, 42, "mage")
    if flash != null:
        _additive(flash)
        var end_scale := flash.scale
        flash.scale *= 0.35
        var tw := flash.create_tween().set_parallel(true)
        tw.tween_property(flash, "scale", end_scale, 0.16).set_ease(Tween.EASE_OUT)
        tw.tween_property(flash, "modulate:a", 0.0, 0.2).set_delay(0.04)
        tw.chain().tween_callback(flash.queue_free)
    var ring := _sprite(parent, "circle_ring", pos, randf() * TAU, 30.0, 41, "mage")
    if ring != null:
        ring.modulate.a = 0.9
        var end_r := ring.scale * 1.15
        ring.scale *= 0.3
        var twr := ring.create_tween().set_parallel(true)
        twr.tween_property(ring, "scale", end_r, 0.26).set_ease(Tween.EASE_OUT)
        twr.tween_property(ring, "rotation", ring.rotation + 1.2, 0.26)
        twr.tween_property(ring, "modulate:a", 0.0, 0.16).set_delay(0.1)
        twr.chain().tween_callback(ring.queue_free)
    for i in 5:
        var sh := _sprite(parent, "shard_%d" % (randi() % 8), pos, randf() * TAU, randf_range(5.0, 9.0), 41, "mage")
        if sh == null:
            continue
        var d := Vector2.from_angle(back + randf_range(-1.3, 1.3))
        var to := pos + d * randf_range(14.0, 30.0) + Vector2(0, randf_range(2.0, 10.0))
        var tw2 := sh.create_tween().set_parallel(true)
        tw2.tween_property(sh, "global_position", to, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
        tw2.tween_property(sh, "rotation", sh.rotation + randf_range(-4.0, 4.0), 0.4)
        tw2.tween_property(sh, "modulate:a", 0.0, 0.22).set_delay(0.18)
        tw2.chain().tween_callback(sh.queue_free)
    for i in 4:
        var sp := _sprite(parent, "spark_%d" % (randi() % 4), pos + Vector2(randf_range(-8.0, 8.0), randf_range(-6.0, 6.0)), 0.0, randf_range(6.0, 10.0), 41, "mage")
        if sp == null:
            continue
        var tw3 := sp.create_tween().set_parallel(true)
        tw3.tween_property(sp, "global_position", sp.global_position + Vector2(randf_range(-6.0, 6.0), randf_range(-16.0, -8.0)), 0.5).set_ease(Tween.EASE_OUT)
        tw3.tween_property(sp, "scale", sp.scale * 0.4, 0.5)
        tw3.tween_property(sp, "modulate:a", 0.0, 0.3).set_delay(0.2)
        tw3.chain().tween_callback(sp.queue_free)
    if on_wall:
        var dust := _sprite(parent, "dust", pos, 0.0, 16.0, 39, "mage")
        if dust != null:
            dust.modulate.a = 0.85
            var twd := dust.create_tween().set_parallel(true)
            twd.tween_property(dust, "scale", dust.scale * 1.5, 0.45).set_ease(Tween.EASE_OUT)
            twd.tween_property(dust, "modulate:a", 0.0, 0.45)
            twd.chain().tween_callback(dust.queue_free)


## Vệt đạn phép: mỗi lần gọi thả một sao lấp lánh (thỉnh thoảng một mảnh tinh thể) lệch nhẹ quanh đường bay.
static func trail(parent: Node, pos: Vector2, dir: Vector2, fx_set := "mage") -> void:
    var side := Vector2(-dir.y, dir.x) * randf_range(-3.0, 3.0)
    var img := "shard_%d" % (randi() % 8) if randf() < 0.3 else "spark_%d" % (randi() % 4)
    var s := _sprite(parent, img, pos + side, randf() * TAU, randf_range(4.0, 7.0), 40, fx_set)
    if s == null:
        return
    var tw := s.create_tween().set_parallel(true)
    tw.tween_property(s, "global_position", s.global_position + Vector2(randf_range(-3.0, 3.0), randf_range(-7.0, -2.0)), 0.3)
    tw.tween_property(s, "scale", s.scale * 0.3, 0.3)
    tw.tween_property(s, "modulate:a", 0.0, 0.3)
    tw.chain().tween_callback(s.queue_free)


## Hiệu ứng theo mốc khung của animation (event "fx" trong JSON). Hiện có: cast_circle = vòng phép dưới chân.
static func play_event(hero: HeroBase, ev: Dictionary) -> void:
    if hero == null or hero.get_parent() == null:
        return
    var fx_set := str(hero.cfg.get("fx_set", "archer"))
    match str(ev.get("name", "")):
        "lock_on":
            if hero.aim_target != null and is_instance_valid(hero.aim_target):
                ArcherSkillFx.lock_on(hero.get_parent(), hero.aim_target.global_position)
        "cast_circle":
            var t := tex(str(ev.get("sprite", "circle_runic")), fx_set)
            if t == null:
                return
            var c := GroundCircleFx.new()
            c.tex = t
            c.size_px = float(ev.get("size", 46.0))
            c.life = float(ev.get("life", 0.42))
            hero.add_child(c)
            hero.move_child(c, 0)   # vẽ trước (dưới) sprite nhân vật
            c.global_position = hero.global_position + Vector2(0.0, HeroAnimation.FEET_Y - 1.0)
