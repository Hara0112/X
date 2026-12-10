class_name HeroProjectile
extends Node2D
## Đạn của Kaelen/Seraphyne. Di chuyển thẳng, dừng khi chạm tường (layer 1), đánh trúng hurtbox
## kẻ địch (layer 5) theo số lần xuyên (pierce): 0 = dừng ở mục tiêu đầu, -1 = xuyên tất cả.
## Sát thương do HeroBase tính (make_hit_info / deal_hit); lớp này chỉ lo bay và va chạm.
## TODO Phase 5: dùng object pool thay cho tạo/huỷ node.

const WORLD_MASK := 1

var hero: HeroBase
var ev: Dictionary = {}
var skill_id := ""
var dir := Vector2.RIGHT
var speed := 300.0
var range_left := 200.0
var radius := 5.0
var pierce := 0
var homing_deg_per_sec := 0.0
var _target: Node2D
var _hits: Array = []
var _color := Color.WHITE
var _done := false
var _bullet: Texture2D
var _impact := false
var _impact_kind := ""
var _fx := "archer"          # bộ VFX (assets/characters/<bộ>/vfx/)
var _bullet_w := 0.0          # >0: vẽ ảnh đạn đúng tỉ lệ, rộng _bullet_w px (mặc định: dải mảnh kiểu Kaelen)
var _bullet_tip := 4.0        # đầu đạn nhô ra khỏi điểm va chạm bao nhiêu px
var _trail := false
var _trail_t := 0.0


func setup(p_hero: HeroBase, p_ev: Dictionary, p_skill: String, p_dir: Vector2) -> void:
    hero = p_hero
    ev = p_ev
    skill_id = p_skill
    dir = p_dir.normalized()
    speed = float(p_ev.get("speed", 300.0))
    range_left = float(p_ev.get("range", 200.0))
    radius = float(p_ev.get("radius", 5.0))
    pierce = int(p_ev.get("pierce", 0))
    _color = Color(str(p_ev.get("color", "ffffff")))
    # Tự điều hướng: bẻ lái về mục tiêu đã khoá, tốc độ quay tối đa homing_deg_per_sec (0 = bắn thẳng).
    homing_deg_per_sec = float(p_ev.get("homing_deg_per_sec", p_hero.cfg.get("aim_assist", {}).get("homing_deg_per_sec", 0.0)))
    _target = p_hero.aim_target
    rotation = dir.angle()
    _fx = str(p_ev.get("fx", "archer"))
    _bullet_w = float(p_ev.get("sprite_w", 0.0))
    _bullet_tip = float(p_ev.get("sprite_tip", 4.0))
    _trail = bool(p_ev.get("trail", false))
    var spr := str(p_ev.get("sprite", ""))
    if spr != "":
        _bullet = HeroSpriteFx.tex(spr, _fx)
        texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    _impact_kind = str(p_ev.get("impact", ""))
    _impact = _impact_kind != ""


func _physics_process(delta: float) -> void:
    if _done:
        return
    if hero == null or not is_instance_valid(hero):
        queue_free()
        return
    _steer(delta)
    var step := speed * delta
    var from := global_position
    var to := from + dir * step
    var space := get_world_2d().direct_space_state
    var ray := PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK)
    ray.collide_with_areas = false
    if not space.intersect_ray(ray).is_empty():
        _finish(false, true)
        return
    global_position = to
    range_left -= step
    if _trail:
        _trail_t += delta
        if _trail_t >= 0.04:
            _trail_t = 0.0
            HeroSpriteFx.trail(get_parent(), global_position - dir * 6.0, dir, _fx)
    var targets := LunethHitResolver.query_arc(space, global_position, dir, radius, 360.0, HeroBase.HURTBOX_MASK)
    for t in targets:
        if _hits.has(t):
            continue
        _hits.append(t)
        hero.deal_hit(t, hero.make_hit_info(ev, skill_id, dir), ev)
        if pierce >= 0 and _hits.size() > pierce:
            _finish(true)
            return
    if range_left <= 0.0:
        _finish(false)


func _steer(delta: float) -> void:
    if homing_deg_per_sec <= 0.0 or _target == null or not is_instance_valid(_target):
        return
    if _target.has_method("is_alive") and not _target.is_alive():
        _target = null
        return
    var want := _target.global_position - global_position
    if want.length() < 2.0:
        return
    var max_turn := deg_to_rad(homing_deg_per_sec) * delta
    dir = dir.rotated(clampf(dir.angle_to(want), -max_turn, max_turn))
    rotation = dir.angle()


func _finish(hit_something: bool, on_wall := false) -> void:
    _done = true
    if _impact and (hit_something or on_wall):
        if _impact_kind == "star":
            ArcherSkillFx.star_impact(get_parent(), global_position, dir)
        else:
            HeroSpriteFx.impact(get_parent(), global_position, dir, on_wall, _fx)
    var explode := float(ev.get("explode_radius", 0.0))
    if hit_something and explode > 0.0:
        var ex := ev.duplicate()
        ex["damage_mult"] = float(ev.get("damage_mult", 1.0)) * float(ev.get("explode_mult", 0.6))
        ex.erase("explode_radius")
        hero.aoe_hit(global_position, explode, ex, skill_id)
        HeroVfx.ring(get_parent(), global_position, explode, _color, 14)
    queue_free()


func _draw() -> void:
    if _bullet != null:
        if _bullet_w > 0.0:
            var h := _bullet_w * float(_bullet.get_height()) / float(_bullet.get_width())
            draw_texture_rect(_bullet, Rect2(_bullet_tip - _bullet_w, -h * 0.5, _bullet_w, h), false)
        else:
            draw_texture_rect(_bullet, Rect2(-32.0, -2.0, 36.0, 4.0), false)
        return
    draw_line(Vector2(-12.0, 0.0), Vector2.ZERO, Color(_color, 0.45), maxf(2.0, radius * 0.5))
    draw_circle(Vector2.ZERO, radius * 0.7, _color)
    draw_circle(Vector2.ZERO, radius * 0.3, Color.WHITE)
