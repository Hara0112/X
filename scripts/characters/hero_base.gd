class_name HeroBase
extends CharacterBody2D
## Điều khiển dùng chung cho Kaelen (archer) và Seraphyne (mage): di chuyển 8 hướng, máy trạng thái,
## input có đệm, tài nguyên (Focus/Mana), tự ngắm, nhận/gây sát thương, projectile, AoE, né/blink.
## Mọi số liệu đến từ data/heroes/<hero_id>.json. Cơ chế riêng của từng lớp nằm ở lớp con
## (characters/kaelen, characters/seraphyne) qua các hook _hero_ready, _hero_tick, _modify_event,
## _on_hit_dealt, _on_skill_started, _on_skill_ended.
## Luneth vẫn dùng LunethController riêng; sẽ gộp sang lớp này sau khi chạy engine xác nhận ổn định.

signal state_changed(old_state: int, new_state: int)
signal hit_dealt(target: Node, info: Dictionary)
signal damaged(amount: float, hp_left: float)
signal defeated

enum State { IDLE, MOVING, RUNNING, ATTACKING, SKILL_CASTING, RECOVERING, HITSTUN, DEFEATED }

const HURTBOX_MASK := 16
const DIR_NAMES := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const ACTION_ORDER := ["attack", "skill_1", "skill_2", "skill_3", "skill_4"]
const ACTION_BUFFER_FRAMES := 6
const ICON_DIR := "res://luneth/ui/textures/icon_%s.png"

const ALLOWED := {
    State.IDLE: [State.MOVING, State.RUNNING, State.ATTACKING, State.SKILL_CASTING, State.HITSTUN, State.DEFEATED],
    State.MOVING: [State.IDLE, State.RUNNING, State.ATTACKING, State.SKILL_CASTING, State.HITSTUN, State.DEFEATED],
    State.RUNNING: [State.IDLE, State.MOVING, State.ATTACKING, State.SKILL_CASTING, State.HITSTUN, State.DEFEATED],
    State.ATTACKING: [State.IDLE, State.SKILL_CASTING, State.RECOVERING, State.HITSTUN, State.DEFEATED],
    State.SKILL_CASTING: [State.IDLE, State.RECOVERING, State.HITSTUN, State.DEFEATED],
    State.RECOVERING: [State.IDLE, State.ATTACKING, State.SKILL_CASTING, State.HITSTUN, State.DEFEATED],
    State.HITSTUN: [State.IDLE, State.DEFEATED],
    State.DEFEATED: [],
}

@export var hero_id := ""

var cfg: Dictionary = {}
var display_name := ""
var state: int = State.IDLE
var facing := Vector2.DOWN
var facing_index := 2
var move_input := Vector2.ZERO
var skill_aim_input := Vector2.ZERO   # hướng đang kéo trên NÚT SKILL (không phải joystick di chuyển); dùng để steer chiêu "aim":"facing"

var hp := 1.0
var max_hp := 1.0
var attack_power := 100.0
var defense := 0.0
var crit_chance := 0.0
var crit_damage := 1.5

var resource := 0.0
var resource_max := 100.0
var resource_regen := 0.0

var loadout: Array[String] = []
var rng := RngService.new()
var skills: HeroSkills
var anim: HeroAnimation
var aim_target: Node2D          # kẻ địch đang được tự ngắm (có thể null)
var _aim_marker: AimMarker
var _aim_ticks := 0

var _buff_mult := 1.0
var _buff_time := 0.0
var _forced_vel := Vector2.ZERO
var _forced_frames := 0
var _timer_frames := 0
var _mercy_frames := 0
var _skill_invuln_frames := 0
var _buffered := ""
var _buffer_left := 0


func _ready() -> void:
    add_to_group("player")
    cfg = HeroConfig.load_hero(hero_id)
    if cfg.is_empty():
        push_error("HeroBase: không có cấu hình cho hero_id '%s'" % hero_id)
        return
    display_name = str(cfg.get("name", hero_id))
    var st: Dictionary = cfg["stats"]
    max_hp = float(st["max_hp"])
    hp = max_hp
    attack_power = float(st["attack_power"])
    defense = float(st["defense"])
    crit_chance = float(st["crit_chance"])
    crit_damage = float(st["crit_damage"])
    var res: Dictionary = cfg["resource"]
    resource_max = float(res["max"])
    resource = float(res["start"])
    resource_regen = float(res["regen_per_sec"])
    for id in cfg["default_slots"]:
        loadout.append(str(id))
    skills = HeroSkills.new()
    skills.name = "Skills"
    add_child(skills)
    skills.setup(self, cfg)
    anim = HeroAnimation.new()
    anim.name = "Animation"
    add_child(anim)
    anim.setup(self)
    _aim_marker = AimMarker.new()
    add_child(_aim_marker)
    if bool(cfg.get("aim_reticle", false)):
        _aim_marker.reticle = HeroSpriteFx.tex("reticle", str(cfg.get("fx_set", "archer")))
    _hero_ready()


func _physics_process(delta: float) -> void:
    if cfg.is_empty() or state == State.DEFEATED:
        return
    move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
    skill_aim_input = Input.get_vector("skill_aim_left", "skill_aim_right", "skill_aim_up", "skill_aim_down")
    _tick_timers(delta)
    if move_input != Vector2.ZERO and is_neutral():
        _set_facing(move_input)
    _read_action_input()
    _update_aim_marker()
    _tick_state(delta)
    skills.tick(delta)
    _hero_tick(delta)
    move_and_slide()


# --- Hook cho lớp con ------------------------------------------------------

func _hero_ready() -> void:
    pass


func _hero_tick(_delta: float) -> void:
    pass


## Lớp con có thể chỉnh sự kiện (damage, bán kính...) ngay trước khi bắn. Phải trả về Dictionary.
func _modify_event(_skill_id: String, ev: Dictionary) -> Dictionary:
    return ev


## Mặc định: sự kiện có "hit_gain" thì cộng tài nguyên (Focus/Mana) khi trúng.
func _on_hit_dealt(_target: Node, _info: Dictionary, ev: Dictionary) -> void:
    var gain := float(ev.get("hit_gain", 0.0))
    if gain > 0.0:
        add_resource(gain)


func _on_skill_started(_id: String) -> void:
    pass


func _on_skill_ended(_id: String) -> void:
    pass


## Thông tin phụ cho HUD: {"label": tên texture nhãn, "count": int, "max": int, "color": Color} hoặc {}.
func hud_extra() -> Dictionary:
    return {}


# --- Timers và tài nguyên ---------------------------------------------------

func _tick_timers(delta: float) -> void:
    _mercy_frames = maxi(0, _mercy_frames - 1)
    _skill_invuln_frames = maxi(0, _skill_invuln_frames - 1)
    if _buff_time > 0.0:
        _buff_time -= delta
        if _buff_time <= 0.0:
            _buff_mult = 1.0
    if resource_regen > 0.0:
        resource = minf(resource_max, resource + resource_regen * delta)


func add_resource(amount: float) -> void:
    resource = clampf(resource + amount, 0.0, resource_max)


func spend_resource(amount: float) -> void:
    resource = maxf(0.0, resource - amount)


func add_move_buff(mult: float, seconds: float) -> void:
    _buff_mult = maxf(_buff_mult, mult)
    _buff_time = maxf(_buff_time, seconds)


func set_invulnerable(frames: int) -> void:
    _skill_invuln_frames = maxi(_skill_invuln_frames, frames)


func is_invulnerable() -> bool:
    return _mercy_frames > 0 or _skill_invuln_frames > 0


# --- Input ----------------------------------------------------------------

func _read_action_input() -> void:
    # Đòn thường: bấm là ra đòn ngay (không có hướng để chọn).
    if Input.is_action_just_pressed("attack"):
        _buffered = "attack"
        _buffer_left = ACTION_BUFFER_FRAMES
    # 4 skill: TUNG CHIÊU LÚC THẢ TAY, không phải lúc bấm xuống — giữ nút để còn kịp kéo chọn hướng
    # (chiêu "aim":"facing") trước khi thả; chiêu tự khoá địch thì thả ngay sau khi chạm vẫn ra đòn bình thường.
    for a in ACTION_ORDER:
        if a != "attack" and Input.is_action_just_released(a):
            _buffered = a
            _buffer_left = ACTION_BUFFER_FRAMES
    # Giữ nút đánh thường = bắn liên tục.
    if _buffered == "" and Input.is_action_pressed("attack"):
        _buffered = "attack"
        _buffer_left = 1
    if _buffered == "":
        return
    if _execute_action(_buffered):
        _buffered = ""
    else:
        _buffer_left -= 1
        if _buffer_left <= 0:
            _buffered = ""


func _execute_action(a: String) -> bool:
    if a == "attack":
        return skills.try_cast("basic")
    var id := slot_skill_id(ACTION_ORDER.find(a) - 1)
    return id != "" and skills.try_cast(id)


func slot_skill_id(i: int) -> String:
    return loadout[i] if i >= 0 and i < loadout.size() else ""


func skill_icon_path(id: String) -> String:
    var icon := str(skills.def_of(id).get("icon", ""))
    return ICON_DIR % icon if icon != "" else ""


func basic_icon_path() -> String:
    return skill_icon_path("basic")


## true nếu skill đọc hướng từ cần kéo riêng trên nút skill (không tự khoá địch). Dùng để HUD biết
## nút nào cần bật chế độ kéo-chọn-hướng (xem LunethTouchButton.steerable / drag()).
func skill_is_steerable(id: String) -> bool:
    return str(skills.def_of(id).get("aim", "assist")) == "facing"


func resource_color() -> Color:
    return Color(str(cfg.get("resource", {}).get("color", "ffffff")))


# --- Máy trạng thái ---------------------------------------------------------

func can_enter(new_state: int) -> bool:
    return new_state == state or ALLOWED[state].has(new_state)


func request_state(new_state: int) -> bool:
    if new_state == state:
        return true
    if not can_enter(new_state):
        return false
    var old := state
    state = new_state
    state_changed.emit(old, new_state)
    return true


func start_timed_state(new_state: int, frames: int) -> bool:
    if not request_state(new_state):
        return false
    _timer_frames = frames
    return true


func return_to_neutral() -> void:
    _forced_frames = 0
    request_state(State.IDLE)


func is_neutral() -> bool:
    return state == State.IDLE or state == State.MOVING or state == State.RUNNING


func _tick_state(delta: float) -> void:
    match state:
        State.IDLE, State.MOVING, State.RUNNING:
            _neutral_movement(delta)
        State.ATTACKING, State.SKILL_CASTING:
            _casting_movement(delta)
        State.RECOVERING, State.HITSTUN:
            _forced_or_brake(delta)
            _timer_frames -= 1
            if _timer_frames <= 0:
                return_to_neutral()


func _neutral_movement(delta: float) -> void:
    var mv: Dictionary = cfg["movement"]
    var target := Vector2.ZERO
    var new_state: int = State.IDLE
    if move_input.length() > 0.05:
        var running := move_input.length() >= float(mv["run_threshold"])
        var speed := float(mv["run_speed"]) if running else float(mv["walk_speed"])
        target = move_input.normalized() * speed * _buff_mult
        new_state = State.RUNNING if running else State.MOVING
    var rate := float(mv["acceleration"]) if target != Vector2.ZERO else float(mv["deceleration"])
    velocity = velocity.move_toward(target, rate * delta)
    request_state(new_state)


func _casting_movement(delta: float) -> void:
    if _forced_frames > 0:
        velocity = _forced_vel
        _forced_frames -= 1
        return
    var mv: Dictionary = cfg["movement"]
    var mult := skills.current_move_mult()
    var target := Vector2.ZERO
    if mult > 0.0 and move_input.length() > 0.05:
        target = move_input.normalized() * float(mv["walk_speed"]) * mult * _buff_mult
    velocity = velocity.move_toward(target, float(mv["deceleration"]) * delta)


func _forced_or_brake(delta: float) -> void:
    if _forced_frames > 0:
        velocity = _forced_vel
        _forced_frames -= 1
    else:
        velocity = velocity.move_toward(Vector2.ZERO, float(cfg["movement"]["deceleration"]) * delta)


func set_forced_motion(dir: Vector2, distance: float, frames: int) -> void:
    frames = maxi(frames, 1)
    _forced_vel = dir.normalized() * distance * 60.0 / float(frames)
    _forced_frames = frames


## Dịch chuyển tức thời dọc dir, dừng trước vật cản (không xuyên tường).
func blink_move(dir: Vector2, distance: float) -> void:
    var d := dir.normalized()
    var step := 6.0
    var travelled := 0.0
    while travelled + step <= distance and not test_move(global_transform, d * (travelled + step)):
        travelled += step
    var from := global_position
    global_position += d * travelled
    velocity = Vector2.ZERO
    HeroVfx.ring(get_parent(), from, 16.0, resource_color(), 14)
    HeroVfx.ring(get_parent(), global_position, 16.0, resource_color(), 14)


# --- Hướng và tự ngắm -------------------------------------------------------

func _set_facing(dir: Vector2) -> void:
    if dir == Vector2.ZERO:
        return
    var step := roundi(dir.angle() / (PI / 4.0))
    facing_index = posmod(step, 8)
    facing = Vector2.from_angle(step * PI / 4.0)


## Quay mặt theo hướng bất kỳ (làm tròn về 8 hướng cho animation; ngắm thật dùng aim_direction()).
func face_towards(dir: Vector2) -> void:
    _set_facing(dir)


func nearest_target(range_px: float, cone_deg: float) -> Node2D:
    if range_px <= 0.0:
        return null
    var space := get_world_2d().direct_space_state
    var found := LunethHitResolver.query_arc(space, global_position, facing, range_px, cone_deg, HURTBOX_MASK)
    var best: Node2D = null
    var best_d := INF
    for t in found:
        if t.has_method("is_alive") and not t.is_alive():
            continue
        var dist := global_position.distance_to(t.global_position)
        if dist < best_d:
            best_d = dist
            best = t
    return best


## Hướng bắn: về phía kẻ địch gần nhất trong tầm tự ngắm (aim_assist.range); không có thì theo hướng nhìn.
func aim_direction() -> Vector2:
    var assist: Dictionary = cfg.get("aim_assist", {})
    aim_target = nearest_target(float(assist.get("range", 0.0)), float(assist.get("cone_deg", 360.0)))
    if aim_target != null:
        var d := aim_target.global_position - global_position
        if d.length() > 1.0:
            return d.normalized()
    return facing


func _update_aim_marker() -> void:
    _aim_ticks += 1
    if _aim_ticks % 6 != 0:
        return
    var assist: Dictionary = cfg.get("aim_assist", {})
    _aim_marker.track(nearest_target(float(assist.get("range", 0.0)), float(assist.get("cone_deg", 360.0))))


# --- Gây sát thương -----------------------------------------------------------

func make_hit_info(ev: Dictionary, skill_id: String, dir: Vector2) -> Dictionary:
    var dmg := attack_power * float(ev.get("damage_mult", 1.0))
    var crit := rng.chance(crit_chance + float(ev.get("crit_bonus", 0.0)))
    if crit:
        dmg *= crit_damage
    return {
        "damage": dmg, "source": self, "action": skill_id, "direction": dir,
        "knockback": float(ev.get("knockback", 0.0)), "stagger": float(ev.get("stagger", 1.0)),
        "marks": 0, "marks_consumed": 0, "astral_burst": false, "finisher": false,
        "element": str(ev.get("element", "physical")), "crit": crit,
    }


func deal_hit(target, info: Dictionary, ev: Dictionary) -> bool:   # target: kẻ địch bất kỳ có take_hit()
    if not target.has_method("take_hit"):
        return false
    target.take_hit(info)
    var status: Variant = ev.get("status", null)
    if status is Dictionary and target.has_method("apply_status"):
        target.apply_status(str(status["id"]), float(status["duration"]), float(status["power"]))
    var crit := bool(info.get("crit", false))
    HeroVfx.damage_text(get_parent(), target.global_position + Vector2(0.0, -26.0), str(int(info["damage"])) + ("!" if crit else ""), Color(1.0, 0.9, 0.3) if crit else Color(1.0, 1.0, 1.0))
    hit_dealt.emit(target, info)
    _on_hit_dealt(target, info, ev)
    return true


func aoe_hit(center: Vector2, radius: float, ev: Dictionary, skill_id: String) -> int:
    var space := get_world_2d().direct_space_state
    var landed := 0
    for t in LunethHitResolver.query_arc(space, center, Vector2.RIGHT, radius, 360.0, HURTBOX_MASK):
        var dir: Vector2 = (t.global_position - center)
        dir = dir.normalized() if dir.length() > 0.5 else facing
        if deal_hit(t, make_hit_info(ev, skill_id, dir), ev):
            landed += 1
    return landed


## Chém/bắn một dải chữ nhật từ `from` theo `dir` (dừng ở tường). Mỗi mục tiêu trúng đúng một lần. Trả về số mục tiêu trúng.
func line_hit(from: Vector2, dir: Vector2, length: float, width: float, ev: Dictionary, skill_id: String) -> int:
    var space := get_world_2d().direct_space_state
    var d := dir.normalized()
    var beam_len := beam_length(from, d, length)
    var shape := RectangleShape2D.new()
    shape.size = Vector2(beam_len, width)
    var params := PhysicsShapeQueryParameters2D.new()
    params.shape = shape
    params.transform = Transform2D(d.angle(), from + d * beam_len * 0.5)
    params.collision_mask = HURTBOX_MASK
    params.collide_with_areas = true
    params.collide_with_bodies = false
    var seen: Array = []
    var landed := 0
    for r in space.intersect_shape(params, 32):
        var area: Object = r["collider"]
        if area == null or not area.has_method("get_hurtbox_owner"):
            continue
        var t: Node2D = area.get_hurtbox_owner()
        if t == null or seen.has(t) or (t.has_method("is_alive") and not t.is_alive()):
            continue
        seen.append(t)
        if deal_hit(t, make_hit_info(ev, skill_id, d), ev):
            landed += 1
    return landed


## Độ dài thực của tia: bị tường (layer 1) chặn.
func beam_length(from: Vector2, dir: Vector2, max_len: float) -> float:
    var ray := PhysicsRayQueryParameters2D.create(from, from + dir.normalized() * max_len, HeroProjectile.WORLD_MASK)
    ray.collide_with_areas = false
    var hit := get_world_2d().direct_space_state.intersect_ray(ray)
    return from.distance_to(hit["position"]) if not hit.is_empty() else max_len


## Điểm xuất phát đạn/tia so với tâm nhân vật. "muzzle_dirs": theo từng hướng nhìn (8 hướng), khớp đầu nòng trong tranh;
## đạn, tia và hiệu ứng cùng dùng hàm này nên luôn ra từ một điểm.
func muzzle_offset(ev: Dictionary, dir: Vector2) -> Vector2:
    var table: Variant = ev.get("muzzle_dirs", null)
    if table is Dictionary:
        var m: Variant = table.get(DIR_NAMES[facing_index], null)
        if m is Array and m.size() >= 2:
            return Vector2(float(m[0]), float(m[1]))
    return dir * float(ev.get("muzzle", 8.0)) + Vector2(0.0, float(ev.get("muzzle_y", 0.0)))


func spawn_projectile(ev: Dictionary, skill_id: String, dir: Vector2) -> void:
    var p := HeroProjectile.new()
    p.setup(self, ev, skill_id, dir)
    get_parent().add_child(p)
    p.global_position = global_position + muzzle_offset(ev, dir)


# --- Nhận sát thương ---------------------------------------------------------

func take_hit(info: Dictionary) -> void:
    if state == State.DEFEATED or is_invulnerable():
        return
    var dmg := maxf(1.0, float(info.get("damage", 0.0)) - defense)
    hp = maxf(0.0, hp - dmg)
    damaged.emit(dmg, hp)
    skills.cancel()
    _forced_frames = 0
    var st: Dictionary = cfg["stats"]
    _mercy_frames = int(st["post_hit_invuln_frames"])
    if hp <= 0.0:
        request_state(State.DEFEATED)
        defeated.emit()
        return
    start_timed_state(State.HITSTUN, int(st["hitstun_frames"]))
