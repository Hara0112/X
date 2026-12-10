class_name HeroSkills
extends Node
## Bộ chạy skill theo dữ liệu (data/heroes/<id>.json) cho Kaelen/Seraphyne.
## Mỗi skill có total_frames và danh sách events theo khung hình (60 khung/giây):
##   projectile | aoe | telegraph | motion | invuln | blink | buff | fx | beam | trail | crystals
## "basic" là đòn đánh thường, chạy cùng cơ chế nhưng ở trạng thái ATTACKING.
## Hiển thị (VFX) tách riêng trong HeroVfx / HeroProjectile.

signal skill_started(id: String)
signal skill_ended(id: String)

var hero: HeroBase
var active_id := ""
var _defs: Dictionary = {}
var _def: Dictionary = {}
var _cooldowns: Dictionary = {}
var _frame := 0
var _cast_point := Vector2.ZERO
var _aim_dir := Vector2.RIGHT      # hướng ngắm chốt lúc bắt đầu skill (tia, lướt)
var _steer_line: HeroVfx          # vạch hướng bắn, bám theo hướng khi đang điều hướng
var _origin := Vector2.ZERO        # vị trí lúc bắt đầu skill (vệt lướt)


func setup(p_hero: HeroBase, cfg: Dictionary) -> void:
    hero = p_hero
    _defs = {"basic": cfg["basic"]}
    var skills: Dictionary = cfg["skills"]
    for id in skills:
        _defs[id] = skills[id]


func current_frame() -> int:
    return _frame


func def_of(id: String) -> Dictionary:
    return _defs.get(id, {})


func cooldown_left(id: String) -> float:
    return float(_cooldowns.get(id, 0.0))


func cooldown_total(id: String) -> float:
    return float(_defs[id].get("cooldown", 0.0)) if _defs.has(id) else 0.0


func current_move_mult() -> float:
    return float(_def.get("move_mult", 1.0)) if active_id != "" else 1.0


func try_cast(id: String) -> bool:
    if not _defs.has(id):
        return false
    # Đang chạy skill thì không cắt; chỉ cho skill cắt đòn đánh thường.
    if active_id != "" and (active_id != "basic" or id == "basic"):
        return false
    var def: Dictionary = _defs[id]
    if cooldown_left(id) > 0.0:
        return false
    var cost := float(def.get("cost", 0.0))
    if hero.resource < cost:
        return false
    var wanted: int = HeroBase.State.ATTACKING if id == "basic" else HeroBase.State.SKILL_CASTING
    if not hero.can_enter(wanted):
        return false
    if active_id != "":
        cancel()
    if not hero.request_state(wanted):
        return false
    # "aim": "facing" = chiêu tự điều hướng: đi theo hướng người chơi đang KÉO NGAY TRÊN NÚT SKILL (tự do,
    # không bị làm tròn 8 hướng), không kéo thì theo hướng đang nhìn. KHÔNG tự khoá địch (xem aim_direction()).
    _aim_dir = _steer_input() if str(def.get("aim", "assist")) == "facing" else hero.aim_direction()
    _steer_line = null
    hero.face_towards(_aim_dir)
    _origin = hero.global_position
    hero.spend_resource(cost)
    active_id = id
    _def = def
    _frame = 0
    _cooldowns[id] = float(def.get("cooldown", 0.0))
    _cast_point = _compute_cast_point(def)
    hero.anim.play_action(id)
    hero._on_skill_started(id)
    skill_started.emit(id)
    return true


func tick(delta: float) -> void:
    for id in _cooldowns.keys():
        _cooldowns[id] = maxf(0.0, float(_cooldowns[id]) - delta)
    if active_id == "":
        return
    _frame += 1
    _steer(_def)
    for ev in _def.get("events", []):
        if _fires(ev):
            _run_event(ev)
        if active_id == "":
            return  # bị ngắt giữa chừng
    if _frame >= int(_def["total_frames"]):
        var finished := active_id
        _clear()
        hero.return_to_neutral()
        hero._on_skill_ended(finished)
        skill_ended.emit(finished)


## Gọi khi bị ngắt (trúng đòn...). Người gọi chịu trách nhiệm đổi trạng thái.
func cancel() -> void:
    _clear()


## Hướng điều khiển hiện tại: đang kéo trên nút skill (tự do) hoặc hướng đang nhìn. KHÔNG xét kẻ địch,
## và KHÔNG đọc cần di chuyển (move_input) — hai thứ tách biệt để còn di chuyển trong lúc chỉnh hướng skill.
func _steer_input() -> Vector2:
    return hero.skill_aim_input.normalized() if hero.skill_aim_input.length() > 0.2 else hero.facing


## Skill điều hướng có "steer_until": trước khung đó người chơi còn xoay hướng bằng cách kéo trên nút skill; sau đó chốt hướng.
func _steer(def: Dictionary) -> void:
    if str(def.get("aim", "assist")) != "facing" or _frame > int(def.get("steer_until", 0)):
        _steer_line = null
        return
    if hero.skill_aim_input.length() > 0.2:
        _aim_dir = hero.skill_aim_input.normalized()
        hero.face_towards(_aim_dir)
    if _steer_line != null and is_instance_valid(_steer_line):
        _steer_line.global_position = hero.global_position + Vector2(0.0, -30.0)
        _steer_line.dir = _aim_dir


func _clear() -> void:
    active_id = ""
    _def = {}


func _fires(ev: Dictionary) -> bool:
    if ev.has("repeat"):
        var r: Dictionary = ev["repeat"]
        var start := int(ev["frame"])
        var every := maxi(1, int(r["every"]))
        return _frame >= start and _frame <= int(r["to"]) and (_frame - start) % every == 0
    if ev.has("frame"):
        return _frame == int(ev["frame"])
    if ev.has("from"):
        return _frame == int(ev["from"])
    return false


func _run_event(ev: Dictionary) -> void:
    match str(ev.get("type", "")):
        "projectile":
            _fire_projectile(ev)
        "aoe":
            _fire_aoe(ev)
        "telegraph":
            _fire_telegraph(ev)
        "motion":
            var frames := int(ev["to"]) - int(ev["from"]) + 1
            hero.set_forced_motion(_motion_dir(str(ev.get("direction", "facing"))), float(ev["distance"]), frames)
        "invuln":
            hero.set_invulnerable(int(ev["to"]) - int(ev["from"]) + 1)
        "blink":
            hero.blink_move(_motion_dir(str(ev.get("direction", "facing"))), float(ev["distance"]))
        "buff":
            hero.add_move_buff(float(ev.get("mult", 1.0)), float(ev.get("duration", 1.0)))
        "fx":
            if str(ev.get("name", "")) == "nova_circle":
                ArcherSkillFx.nova_circle(hero.get_parent(), _event_point(ev))
            else:
                HeroSpriteFx.play_event(hero, ev)
        "crystals":
            if ArcherSkillFx.nova_pillars(hero.get_parent(), _event_point(ev)):
                return
            HeroVfx.crystals(hero.get_parent(), _event_point(ev), float(ev.get("radius", 50.0)), Color(str(ev.get("color", "7fa8ff"))), float(ev.get("duration_frames", 30)) / 60.0)
        "beam":
            _fire_beam(ev)
        "trail":
            _fire_trail(ev)


func _motion_dir(mode: String) -> Vector2:
    var inp := hero.move_input
    match mode:
        "backward":
            return -hero.facing
        "input_or_backward":
            return inp.normalized() if inp.length() > 0.1 else -hero.facing
        "input_or_facing":
            return inp.normalized() if inp.length() > 0.1 else hero.facing
        "aim":
            return _aim_dir
        _:
            return hero.facing


func _compute_cast_point(def: Dictionary) -> Vector2:
    var t: Dictionary = def.get("target", {})
    if t.is_empty():
        return hero.global_position
    var target := hero.nearest_target(float(t.get("range", 200.0)), 360.0)
    if target != null:
        return target.global_position
    return hero.global_position + hero.facing * float(t.get("distance", 100.0))


func _event_point(ev: Dictionary) -> Vector2:
    match str(ev.get("at", "self")):
        "cast_point":
            return _cast_point
        "ahead":
            return hero.global_position + hero.facing * float(ev.get("distance", 60.0))
        _:
            return hero.global_position


func _fire_projectile(ev: Dictionary) -> void:
    var e := hero._modify_event(active_id, ev)
    var base_dir := hero.facing if str(e.get("aim", "assist")) == "facing" else hero.aim_direction()
    hero.face_towards(base_dir)
    var count := maxi(1, int(e.get("count", 1)))
    var spread := float(e.get("spread_deg", 0.0))
    var jitter := float(e.get("jitter_deg", 0.0))
    for i in count:
        var ang := (float(i) - float(count - 1) * 0.5) * spread
        if jitter > 0.0:
            ang += hero.rng.range_float(-jitter, jitter)
        hero.spawn_projectile(e, active_id, base_dir.rotated(deg_to_rad(ang)))


func _fire_aoe(ev: Dictionary) -> void:
    var e := hero._modify_event(active_id, ev)
    var center := _event_point(e)
    var r := float(e.get("radius", 50.0))
    hero.aoe_hit(center, r, e, active_id)
    HeroVfx.ring(hero.get_parent(), center, r, Color(str(e.get("color", "ffffff"))), 20)
    if str(e.get("burst", "")) == "nova":
        ArcherSkillFx.nova_burst(hero.get_parent(), center)


## Tia xuyên: bắn dọc hướng ngắm đã chốt, trúng mọi kẻ địch trên đường (mỗi lần gọi = một đợt sát thương).
func _fire_beam(ev: Dictionary) -> void:
    var e := hero._modify_event(active_id, ev)
    var from := hero.global_position + hero.muzzle_offset(e, _aim_dir)
    var beam_len := hero.beam_length(from, _aim_dir, float(e.get("length", 200.0)))
    hero.line_hit(from, _aim_dir, float(e.get("length", 200.0)), float(e.get("width", 10.0)), e, active_id)
    var idx := 0
    if e.has("repeat"):
        idx = floori(float(_frame - int(e["frame"])) / float(maxi(1, int(e["repeat"].get("every", 1)))))
    if not ArcherSkillFx.beam(hero.get_parent(), from, _aim_dir, beam_len, idx):
        HeroVfx.beam(hero.get_parent(), from, _aim_dir, beam_len, float(e.get("width", 10.0)), Color(str(e.get("color", "7fa8ff"))), 0.14)


## Vệt năng lượng để lại sau khi lướt: sát thương dọc đoạn từ chỗ xuất phát đến chỗ đứng hiện tại.
func _fire_trail(ev: Dictionary) -> void:
    var e := hero._modify_event(active_id, ev)
    var delta := hero.global_position - _origin
    if delta.length() < 4.0:
        return
    var dir := delta.normalized()
    hero.line_hit(_origin, dir, delta.length(), float(e.get("width", 16.0)), e, active_id)
    if not ArcherSkillFx.dash_trail(hero.get_parent(), _origin, dir, delta.length()):
        HeroVfx.beam(hero.get_parent(), _origin, dir, delta.length(), float(e.get("width", 16.0)) * 0.6, Color(str(e.get("color", "9fb8ff"))), 0.35)


func _fire_telegraph(ev: Dictionary) -> void:
    var color := Color(str(ev.get("color", "ff5040")))
    var seconds := float(ev.get("duration_frames", 30)) / 60.0
    if str(ev.get("shape", "circle")) == "line":
        _steer_line = HeroVfx.telegraph_line(hero.get_parent(), hero.global_position + Vector2(0.0, -30.0), _aim_dir, float(ev.get("length", 200.0)), float(ev.get("width", 3.0)), color, seconds)
    else:
        HeroVfx.telegraph_circle(hero.get_parent(), _event_point(ev), float(ev.get("radius", 50.0)), color, seconds)
