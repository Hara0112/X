class_name LunethSkills
extends Node
## Data-driven skill executor: cooldowns, a frame timeline (motion + hit scans) and Gale Rend's follow-up.
## Phase 3 adds the bespoke presentation (afterimages, VFX, camera) on top of this timeline.

signal skill_started(id: String)
signal skill_ended(id: String)

## Chưa có skill nào được trang bị (đã gỡ toàn bộ skill cũ). Phase 3 sẽ điền theo loadout.
const SLOTS := {}

var player: LunethController
var active_id := ""
var _defs: Dictionary = {}
var _cooldowns: Dictionary = {}
var _timeline: Dictionary = {}
var _frame := 0
var _in_followup := false
var _enhanced_mult := 1.0

func setup(p: LunethController) -> void:
    player = p
    _defs = LunethData.skills()["skills"]

func cooldown_left(id: String) -> float:
    return float(_cooldowns.get(id, 0.0))

func cooldown_total(id: String) -> float:
    return float(_defs[id]["cooldown"]) if _defs.has(id) else 0.0

func try_cast(id: String) -> bool:
    if not _defs.has(id):
        return false
    if active_id == id and _try_followup():
        return true
    if cooldown_left(id) > 0.0:
        return false
    if not player.can_enter(LunethController.State.SKILL_CASTING):
        return false
    if not player.combo.can_transition(id):
        return false
    var def: Dictionary = _defs[id]
    player.aim_from_input()
    player.combat.cancel()
    if not player.request_state(LunethController.State.SKILL_CASTING):
        return false
    _enhanced_mult = 1.0
    if def.get("enhanced_from", "") == player.combo.current_action:
        _enhanced_mult = float(def.get("enhanced_damage_mult", 1.0))
    player.combo.begin_action(id)
    active_id = id
    _timeline = def
    _frame = 0
    _in_followup = false
    _cooldowns[id] = float(def["cooldown"])
    player.anim.play_action(id)
    skill_started.emit(id)
    return true

func _try_followup() -> bool:
    if _in_followup or not _timeline.has("followup"):
        return false
    var w: Array = _timeline["followup"]["window"]
    if _frame < int(w[0]) or _frame > int(w[1]):
        return false
    _timeline = _timeline["followup"]
    _in_followup = true
    _frame = 0
    player.aim_from_input()
    player.anim.play_action(active_id + "_followup")
    return true

func tick(delta: float) -> void:
    for id in _cooldowns.keys():
        _cooldowns[id] = maxf(0.0, float(_cooldowns[id]) - delta)
    if active_id == "":
        return
    _frame += 1
    for m in _timeline.get("motion", []):
        if _frame == int(m["from"]):
            if m.get("direction", "input_or_facing") == "input_or_facing":
                player.aim_from_input()
            var dir := player.facing
            if m.get("direction", "") == "backward":
                dir = -dir
            player.set_forced_motion(dir, float(m["distance"]), int(m["to"]) - int(m["from"]) + 1)
    for h in _timeline.get("hits", []):
        if _frame == int(h["frame"]):
            var hit: Dictionary = h
            if _enhanced_mult != 1.0:
                hit = h.duplicate()
                hit["damage_mult"] = float(h["damage_mult"]) * _enhanced_mult
            player.perform_hit_scan(hit, active_id)
    if _frame >= int(_timeline["total_frames"]):
        var finished := active_id
        _clear()
        player.return_to_neutral()
        skill_ended.emit(finished)

## Called when interrupted. The caller owns the state change.
func cancel() -> void:
    _clear()

func _clear() -> void:
    active_id = ""
    _timeline = {}
    _in_followup = false
