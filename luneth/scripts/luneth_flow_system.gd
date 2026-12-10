class_name LunethFlowSystem
extends Node
## Flow Gauge (combat rhythm) and the Wind Dance mode.

signal flow_changed(value: float, level: int)
signal wind_dance_started
signal wind_dance_ended

enum Level { LOW, MEDIUM, HIGH, MAX }

var player: LunethController
var value := 0.0
var wind_dance_active := false
var _cfg: Dictionary = {}
var _wd_cfg: Dictionary = {}
var _idle_time := 0.0
var _recent: Array[String] = []
var _wd_left := 0.0

func setup(p: LunethController) -> void:
    player = p
    var c: Dictionary = LunethData.character()
    _cfg = c["flow"]
    _wd_cfg = c["wind_dance"]

func max_value() -> float:
    return float(_cfg["max"])

func level() -> int:
    var th: Array = _cfg["level_thresholds"]
    var lv := 0
    for i in th.size():
        if value >= float(th[i]):
            lv = i
    return lv

func add_event(kind: String, key: String = "") -> void:
    if wind_dance_active:
        return
    var gain := float(_cfg["gains"].get(kind, 0.0))
    if gain <= 0.0:
        return
    if key != "":
        if _recent.count(key) >= int(_cfg["repeat_free_count"]):
            gain *= float(_cfg["repeat_penalty"])
        _recent.append(key)
        if _recent.size() > int(_cfg["recent_window"]):
            _recent.pop_front()
    _idle_time = 0.0
    _set_value(value + gain)

func try_activate() -> bool:
    if wind_dance_active or value < max_value():
        return false
    if not player.start_timed_state(LunethController.State.WIND_DANCE, int(_wd_cfg["activation_frames"])):
        return false
    wind_dance_active = true
    _wd_left = float(_wd_cfg["duration"])
    player.mastery.add_event("wind_dance_activated")
    player.anim.play_action("wind_dance_start")
    wind_dance_started.emit()
    return true

func tick(delta: float) -> void:
    if wind_dance_active:
        _wd_left -= delta
        _set_value(max_value() * maxf(_wd_left, 0.0) / float(_wd_cfg["duration"]))
        if _wd_left <= 0.0:
            wind_dance_active = false
            _recent.clear()
            wind_dance_ended.emit()
        return
    _idle_time += delta
    if _idle_time > float(_cfg["decay_delay"]) and value > 0.0:
        _set_value(value - float(_cfg["decay_rate"]) * delta)

func combo_window_bonus() -> int:
    return int(_wd_cfg["combo_window_bonus_frames"]) if wind_dance_active else 0

func dash_cooldown_mult() -> float:
    return float(_wd_cfg["dash_cooldown_mult"]) if wind_dance_active else 1.0

func _set_value(v: float) -> void:
    value = clampf(v, 0.0, max_value())
    flow_changed.emit(value, level())
