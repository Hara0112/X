class_name LunethController
extends CharacterBody2D
## Root of Luneth. Owns movement, the combat state machine and input buffering.
## Components (Combat, Skills, Combo, Flow, Mastery, Animation) are child nodes.

signal state_changed(old_state: int, new_state: int)
signal dashed(from_pos: Vector2, to_pos: Vector2)
signal hit_dealt(target: Node, info: Dictionary)
signal damaged(amount: float, hp_left: float)
signal defeated

## WIND_DANCE is the short activation/transformation state. The Wind Dance *mode*
## (buffs, drain timer) lives in LunethFlowSystem.wind_dance_active.
enum State { IDLE, MOVING, RUNNING, ATTACKING, SKILL_CASTING, DASHING, RECOVERING, HITSTUN, WIND_DANCE, DEFEATED }

const HURTBOX_MASK := 16
const ACTION_BUFFER_FRAMES := 6
const DIR_NAMES := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const ACTION_ORDER := ["dash", "attack", "skill_1", "skill_2", "skill_3", "skill_4", "wind_dance"]

const ALLOWED := {
    State.IDLE: [State.MOVING, State.RUNNING, State.ATTACKING, State.SKILL_CASTING, State.DASHING, State.HITSTUN, State.WIND_DANCE, State.DEFEATED],
    State.MOVING: [State.IDLE, State.RUNNING, State.ATTACKING, State.SKILL_CASTING, State.DASHING, State.HITSTUN, State.WIND_DANCE, State.DEFEATED],
    State.RUNNING: [State.IDLE, State.MOVING, State.ATTACKING, State.SKILL_CASTING, State.DASHING, State.HITSTUN, State.WIND_DANCE, State.DEFEATED],
    State.ATTACKING: [State.IDLE, State.SKILL_CASTING, State.DASHING, State.RECOVERING, State.HITSTUN, State.DEFEATED],
    State.SKILL_CASTING: [State.IDLE, State.ATTACKING, State.DASHING, State.RECOVERING, State.HITSTUN, State.DEFEATED],
    State.DASHING: [State.IDLE, State.ATTACKING, State.SKILL_CASTING, State.RECOVERING, State.HITSTUN, State.DEFEATED],
    State.RECOVERING: [State.IDLE, State.ATTACKING, State.SKILL_CASTING, State.DASHING, State.HITSTUN, State.WIND_DANCE, State.DEFEATED],
    State.HITSTUN: [State.IDLE, State.DEFEATED],
    State.WIND_DANCE: [State.IDLE, State.HITSTUN, State.DEFEATED],
    State.DEFEATED: [],
}

var cfg: Dictionary = {}
var state: int = State.IDLE
var facing := Vector2.DOWN
var facing_index := 2
var move_input := Vector2.ZERO
var hp := 1.0
var max_hp := 1.0
var attack_power := 100.0

var _hitstop_frames := 0
var _forced_vel := Vector2.ZERO
var _forced_frames := 0
var _timer_frames := 0
var _mercy_frames := 0
var _dash_frames := 0
var _dash_elapsed := 0
var _dash_vel := Vector2.ZERO
var _dash_cd := 0.0
var _dash_dodged := false
var _buffered := ""
var _buffer_left := 0
var _aim_marker: AimMarker
var _aim_ticks := 0

@onready var combat: LunethCombat = $Combat
@onready var skills: LunethSkills = $Skills
@onready var combo: LunethComboSystem = $Combo
@onready var flow: LunethFlowSystem = $Flow
@onready var mastery: LunethMastery = $Mastery
@onready var anim: LunethAnimation = $Animation

func _ready() -> void:
    add_to_group("player")
    cfg = LunethData.character()
    var stats: Dictionary = cfg["stats"]
    max_hp = float(stats["max_hp"])
    hp = max_hp
    attack_power = float(stats["attack_power"])
    combo.setup(self)
    combat.setup(self)
    skills.setup(self)
    flow.setup(self)
    mastery.setup(self)
    anim.setup(self)
    _aim_marker = AimMarker.new()
    add_child(_aim_marker)

func _physics_process(delta: float) -> void:
    if state == State.DEFEATED:
        return
    if _hitstop_frames > 0:
        _hitstop_frames -= 1
        return
    move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if move_input != Vector2.ZERO and state in [State.IDLE, State.MOVING, State.RUNNING, State.RECOVERING]:
        _set_facing(move_input)
    _dash_cd = maxf(0.0, _dash_cd - delta)
    _mercy_frames = maxi(0, _mercy_frames - 1)
    _read_action_input()
    _update_aim_marker()
    _tick_state(delta)
    combo.tick()
    combat.tick()
    skills.tick(delta)
    flow.tick(delta)
    move_and_slide()

# --- Input ---------------------------------------------------------------

func _read_action_input() -> void:
    for a in ACTION_ORDER:
        if Input.is_action_just_pressed(a):
            _buffered = a
            _buffer_left = ACTION_BUFFER_FRAMES
    if _buffered == "":
        return
    if _execute_action(_buffered):
        _buffered = ""
    else:
        _buffer_left -= 1
        if _buffer_left <= 0:
            _buffered = ""

func _execute_action(a: String) -> bool:
    match a:
        "dash":
            return try_dash()
        "attack":
            return combat.try_attack()
        "wind_dance":
            return flow.try_activate()
        _:
            var id: String = LunethSkills.SLOTS.get(a, "")
            return id != "" and skills.try_cast(id)

# --- State machine -------------------------------------------------------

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
        State.DASHING:
            velocity = _dash_vel
            _dash_elapsed += 1
            _dash_frames -= 1
            if _dash_frames <= 0:
                velocity = Vector2.ZERO
                start_timed_state(State.RECOVERING, int(cfg["dash"]["recovery_frames"]))
        State.ATTACKING, State.SKILL_CASTING:
            _forced_or_brake(delta)
        State.RECOVERING, State.WIND_DANCE, State.HITSTUN:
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
        target = move_input.normalized() * speed
        new_state = State.RUNNING if running else State.MOVING
    var rate := float(mv["acceleration"]) if target != Vector2.ZERO else float(mv["deceleration"])
    velocity = velocity.move_toward(target, rate * delta)
    request_state(new_state)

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

func request_hitstop(frames: int) -> void:
    _hitstop_frames = maxi(_hitstop_frames, frames)

# --- Facing --------------------------------------------------------------

func _set_facing(dir: Vector2) -> void:
    if dir == Vector2.ZERO:
        return
    var step := roundi(dir.angle() / (PI / 4.0))
    facing_index = posmod(step, 8)
    facing = Vector2.from_angle(step * PI / 4.0)

func aim_from_input() -> void:
    _set_facing(move_input)

## Tự ngắm đòn cận chiến: quay mặt về kẻ địch gần nhất trong aim_assist.range (px). Không có thì theo input.
func auto_aim() -> void:
    aim_from_input()
    var t := nearest_enemy(float(cfg.get("aim_assist", {}).get("range", 0.0)))
    if t != null:
        _set_facing(t.global_position - global_position)

func nearest_enemy(range_px: float) -> Node2D:
    if range_px <= 0.0:
        return null
    var found := LunethHitResolver.query_arc(get_world_2d().direct_space_state, global_position, facing, range_px, 360.0, HURTBOX_MASK)
    var best: Node2D = null
    var best_d := INF
    for t in found:
        if t.has_method("is_alive") and not t.is_alive():
            continue
        var d := global_position.distance_to(t.global_position)
        if d < best_d:
            best_d = d
            best = t
    return best

func _update_aim_marker() -> void:
    _aim_ticks += 1
    if _aim_ticks % 6 == 0:
        _aim_marker.track(nearest_enemy(float(cfg.get("aim_assist", {}).get("range", 0.0))))

# --- Dash ----------------------------------------------------------------

func try_dash() -> bool:
    if _dash_cd > 0.0 or not can_enter(State.DASHING) or not combo.can_transition("dash"):
        return false
    var d: Dictionary = cfg["dash"]
    _set_facing(move_input)
    combat.cancel()
    skills.cancel()
    if not request_state(State.DASHING):
        return false
    combo.begin_action("dash")
    _dash_frames = int(d["duration_frames"])
    _dash_elapsed = 0
    _dash_vel = facing * float(d["distance"]) * 60.0 / float(_dash_frames)
    _dash_cd = float(d["cooldown"]) * flow.dash_cooldown_mult()
    _dash_dodged = false
    dashed.emit(global_position, global_position + facing * float(d["distance"]))
    anim.play_action("dash")
    return true

func dash_cooldown_left() -> float:
    return _dash_cd

func dash_cooldown_total() -> float:
    return float(cfg["dash"]["cooldown"]) * flow.dash_cooldown_mult()

func is_invulnerable() -> bool:
    if _mercy_frames > 0:
        return true
    if state == State.DASHING:
        var d: Dictionary = cfg["dash"]
        return _dash_elapsed >= int(d["iframe_start"]) and _dash_elapsed <= int(d["iframe_end"])
    return false

# --- Dealing and taking damage ------------------------------------------

func perform_hit_scan(hit: Dictionary, action_id: String) -> int:
    LunethSlashFx.swing(self, action_id, facing)
    var origin := global_position + facing * float(hit.get("offset", 0.0))
    var targets := LunethHitResolver.query_arc(get_world_2d().direct_space_state, origin, facing, float(hit.get("radius", 36.0)), float(hit.get("arc", 120.0)), HURTBOX_MASK)
    var landed := 0
    for t in targets:
        var marks_present := 0
        if t.has_method("get_wind_marks"):
            marks_present = int(t.get_wind_marks())
        var info := {
            "damage": attack_power * float(hit.get("damage_mult", 1.0)),
            "source": self,
            "action": action_id,
            "direction": facing,
            "knockback": float(hit.get("knockback", 0.0)),
            "stagger": float(hit.get("stagger", 1.0)),
            "marks": int(hit.get("marks", 0)),
            "marks_consumed": 0,
            "astral_burst": false,
            "finisher": bool(hit.get("finisher", false)),
        }
        if hit.get("consume_marks", false):
            var scaling: Array = hit.get("mark_scaling", [1.0])
            info["damage"] = float(info["damage"]) * float(scaling[mini(marks_present, scaling.size() - 1)])
            info["marks_consumed"] = marks_present
            info["astral_burst"] = marks_present >= 3
        if not t.has_method("take_hit"):
            continue
        t.take_hit(info)
        if action_id.begins_with("attack_"):
            LunethSlashFx.impact(get_parent(), t.global_position, bool(info["finisher"]))
        landed += 1
        hit_dealt.emit(t, info)
        flow.add_event("hit", action_id)
        if int(info["marks"]) > 0:
            flow.add_event("mark_applied")
        mastery.add_event(action_id)
        combo.register_hit()
    if landed > 0:
        request_hitstop(int(hit.get("hitstop_frames", 3)))
    return landed

func take_hit(info: Dictionary) -> void:
    if state == State.DEFEATED:
        return
    if is_invulnerable():
        if state == State.DASHING and not _dash_dodged:
            _dash_dodged = true
            flow.add_event("perfect_dodge")
            mastery.add_event("perfect_dodge")
        return
    var stats: Dictionary = cfg["stats"]
    var dmg := maxf(1.0, float(info.get("damage", 0.0)) - float(stats["defense"]))
    hp = maxf(0.0, hp - dmg)
    damaged.emit(dmg, hp)
    combat.cancel()
    skills.cancel()
    combo.break_chain()
    _mercy_frames = int(stats["post_hit_invuln_frames"])
    if hp <= 0.0:
        request_state(State.DEFEATED)
        defeated.emit()
        return
    start_timed_state(State.HITSTUN, int(stats["hitstun_frames"]))
