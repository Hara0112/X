class_name LunethComboSystem
extends Node
## Validates action-to-action transitions from skill_data.json and tracks the chain.
## Windows are counted in frames since the previous action began.

signal combo_changed(hits: int)
signal chain_reset

var player: LunethController
var current_action := ""
var action_frame := 0
var combo_count := 0  # hits landed in this chain
var dash_cancels := 0
var _transitions: Dictionary = {}
var _starters: Array = []
var _chain_timeout := 130
var _max_dash_cancels := 2

func setup(p: LunethController) -> void:
    player = p
    var data: Dictionary = LunethData.skills()["combo"]
    _starters = data["starters"]
    _chain_timeout = int(data["chain_timeout_frames"])
    _max_dash_cancels = int(data["max_dash_cancels_per_chain"])
    for t in data["transitions"]:
        for from_id in t["from"]:
            if not _transitions.has(from_id):
                _transitions[from_id] = []
            _transitions[from_id].append({"to": t["to"], "a": int(t["window"][0]), "b": int(t["window"][1])})

func _matches_table(to: String) -> bool:
    if current_action == "":
        return false
    if to == "dash" and dash_cancels >= _max_dash_cancels:
        return false
    var bonus := player.flow.combo_window_bonus()
    for t in _transitions.get(current_action, []):
        if t["to"] == to and action_frame >= int(t["a"]) and action_frame <= int(t["b"]) + bonus:
            return true
    return false

func can_transition(to: String) -> bool:
    if _matches_table(to):
        return true
    return player.is_neutral() and _starters.has(to)

func begin_action(id: String) -> void:
    var continuing := _matches_table(id)
    if not continuing:
        combo_count = 0
        dash_cancels = 0
        combo_changed.emit(0)
    elif id == "dash":
        dash_cancels += 1
    if continuing:
        player.flow.add_event("transition", id)
        player.mastery.add_event("transition")
    current_action = id
    action_frame = 0

func register_hit() -> void:
    combo_count += 1
    combo_changed.emit(combo_count)

func tick() -> void:
    if current_action == "":
        return
    action_frame += 1
    if action_frame > _chain_timeout and player.is_neutral():
        break_chain()

func break_chain() -> void:
    current_action = ""
    action_frame = 0
    combo_count = 0
    dash_cancels = 0
    combo_changed.emit(0)
    chain_reset.emit()
