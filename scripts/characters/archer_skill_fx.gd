class_name ArcherSkillFx
extends RefCounted
## VFX skill của Kaelen từ ảnh thật (assets/characters/archer/vfx/: star_*, pierce_*, dash_*, nova_*).
## Chỉ hiển thị, không chứa logic chiến đấu. Mỗi hiệu ứng là một dãy khung phát bằng Tween rồi tự huỷ.
## Mọi ảnh dùng cộng sáng (nền đen trong suốt theo độ sáng), nên chỉ để cho khoảnh khắc ngắn.

const SET := "archer"
const REF_W := 360.0        # bề rộng ảnh tham chiếu: px_w quy về tỉ lệ chung cho mọi khung của một chuỗi


## Phát dãy ảnh `names` (mỗi khung `step` giây) rồi mờ dần. anchor: "center" | "left" (mép trái tại pos) | "base" (nền ellipse tại pos).
## stretch_len > 0: kéo ngang cho dài đúng stretch_len px (tia), cao `stretch_h` px.
static func sequence(parent: Node, names: Array, pos: Vector2, rot: float, px_w: float, step: float, anchor := "center",
        flip_v := false, stretch_len := 0.0, stretch_h := 40.0, fade := 0.12) -> Sprite2D:
    if parent == null or names.is_empty():
        return null
    var first := HeroSpriteFx.tex(names[0], SET)
    if first == null:
        return null
    var s := Sprite2D.new()
    s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    s.z_as_relative = false
    s.z_index = 42
    s.rotation = rot
    parent.add_child(s)
    s.global_position = pos
    HeroSpriteFx._additive(s)
    var tw := s.create_tween()
    for i in names.size():
        tw.tween_callback(_set_frame.bind(s, str(names[i]), px_w, anchor, flip_v, stretch_len, stretch_h))
        tw.tween_interval(step)
    tw.tween_property(s, "modulate:a", 0.0, fade)
    tw.tween_callback(s.queue_free)
    return s


static func _set_frame(s: Sprite2D, name: String, px_w: float, anchor: String, flip_v: bool, stretch_len: float, stretch_h: float) -> void:
    var t := HeroSpriteFx.tex(name, SET)
    if t == null or not is_instance_valid(s):
        return
    s.texture = t
    var w := float(t.get_width())
    var h := float(t.get_height())
    if stretch_len > 0.0:
        s.scale = Vector2(stretch_len / w, stretch_h / h)
    else:
        s.scale = Vector2.ONE * (px_w / REF_W)
    s.flip_v = flip_v
    match anchor:
        "left":
            s.offset = Vector2(w * 0.5, 0.0)
        "base":
            s.offset = Vector2(0.0, -h * 0.32)
        _:
            s.offset = Vector2.ZERO


# --- Star Shot ----------------------------------------------------------------

## Tâm khoá mục tiêu lúc ngắm.
static func lock_on(parent: Node, pos: Vector2) -> void:
    sequence(parent, ["star_lock_0", "star_lock_1"], pos + Vector2(0, -8), 0.0, 36.0, 0.16, "center", false, 0.0, 0.0, 0.1)


static func star_impact(parent: Node, pos: Vector2, _dir: Vector2) -> void:
    sequence(parent, ["star_impact"], pos, 0.0, 42.0, 0.12, "center", false, 0.0, 0.0, 0.16)


# --- Crystal Pierce -----------------------------------------------------------

## Một đợt tia: ảnh kéo dài đúng chiều dài thực của tia (đã tính tường chặn).
static func beam(parent: Node, from: Vector2, dir: Vector2, length: float, index: int) -> bool:
    var frames := ["pierce_1", "pierce_2", "pierce_3"]
    var f: String = frames[clampi(index, 0, 2)]
    if HeroSpriteFx.tex(f, SET) == null:
        return false
    sequence(parent, [f], from, dir.angle(), 0.0, 0.07, "left", false, length, 44.0, 0.08)
    return true


# --- Lunar Dash -----------------------------------------------------------------

static func dash_trail(parent: Node, origin: Vector2, dir: Vector2, length: float) -> bool:
    if HeroSpriteFx.tex("dash_0", SET) == null:
        return false
    var mid := origin + dir * length * 0.5 + Vector2(0, -6)
    sequence(parent, ["dash_0", "dash_1", "dash_2"], mid, dir.angle(), maxf(length + 56.0, 110.0) * 0.9, 0.09, "center", dir.x < 0.0)
    return true


# --- Celestial Nova -------------------------------------------------------------

static func nova_circle(parent: Node, pos: Vector2) -> void:
    sequence(parent, ["nova_0"], pos + Vector2(0, 4), 0.0, 128.0, 0.85, "center", false, 0.0, 0.0, 0.15)


static func nova_pillars(parent: Node, pos: Vector2) -> bool:
    if HeroSpriteFx.tex("nova_1", SET) == null:
        return false
    sequence(parent, ["nova_1", "nova_2", "nova_1", "nova_2"], pos, 0.0, 100.0, 0.14, "base", false, 0.0, 0.0, 0.1)
    return true


static func nova_burst(parent: Node, pos: Vector2) -> bool:
    if HeroSpriteFx.tex("nova_3", SET) == null:
        return false
    sequence(parent, ["nova_3", "nova_4"], pos, 0.0, 150.0, 0.16, "base", false, 0.0, 0.0, 0.2)
    return true
