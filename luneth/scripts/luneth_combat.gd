class_name LunethCombat
extends Node
## Four-stage normal attack: Fang Slash -> Zephyr Cross -> Twin Crescent -> Astral Break.

signal stage_started(stage: int)
signal stage_ended

var player: LunethController
var stage := 0  # 1-based, 0 = not attacking
var _stages: Array = []
var _def: Dictionary = {}
var _frame := 0

func setup(p: LunethController) -> void:
    player = p
    _stages = LunethData.character()["normal_attack"]["stages"]

func try_attack() -> bool:
    var next := 1
    var cur := player.combo.current_action
    if cur.begins_with("attack_"):
        var n := int(cur.substr(7))
        if n < _stages.size():
            next = n + 1
    var id := "attack_%d" % next
    if not player.combo.can_transition(id):
        next = 1
        id = "attack_1"
        if not player.combo.can_transition(id):
            return false
    if not player.can_enter(LunethController.State.ATTACKING):
        return false
    player.auto_aim()
    player.skills.cancel()
    if not player.request_state(LunethController.State.ATTACKING):
        return false
    stage = next
    _def = _stages[next - 1]
    _frame = 0
    player.combo.begin_action(id)
    player.anim.play_action(id)
    stage_started.emit(stage)
    return true

func tick() -> void:
    if stage == 0:
        return
    _frame += 1
    var startup := int(_def["startup"])
    var active := int(_def["active"])
    var total := startup + active + int(_def["recovery"])
    var lunge := float(_def.get("lunge_distance", 0.0))
    if _frame == startup and lunge > 0.0:
        player.set_forced_motion(player.facing, lunge, active)
    for hf in _def["hit_frames"]:
        if int(hf) == _frame:
            player.perform_hit_scan(_def, _def["id"])
    if _frame >= total:
        stage = 0
        player.return_to_neutral()
        stage_ended.emit()

## Called when interrupted (hit, dash, skill). The caller owns the state change.
func cancel() -> void:
    stage = 0
