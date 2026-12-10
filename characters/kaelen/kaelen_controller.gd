class_name KaelenController
extends HeroBase
## Kaelen - Xạ thủ bắn tỉa. Cơ chế riêng: FOCUS tăng khi đứng yên một lúc (và khi Quick Shot trúng,
## qua "hit_gain" trong dữ liệu). Focus CHƯA có tác dụng gì cho tới khi thiết kế lại skill (Phase 3).

var _still_time := 0.0
var _focus: Dictionary = {}
var crystals := 0                # điểm Tinh Thể: +1 mỗi lần Star Shot trúng (chưa có tác dụng, chờ thiết kế)
var crystals_max := 5


func _hero_ready() -> void:
    _focus = cfg["focus"]
    crystals_max = int(cfg.get("crystal", {}).get("max", 5))


func _hero_tick(delta: float) -> void:
    if is_neutral() and velocity.length() < 5.0:
        _still_time += delta
        if _still_time >= float(_focus["still_delay"]):
            add_resource(float(_focus["still_gain_per_sec"]) * delta)
    else:
        _still_time = 0.0


func _on_hit_dealt(target: Node, info: Dictionary, ev: Dictionary) -> void:
    super(target, info, ev)
    var gain := int(ev.get("crystal_gain", 0))
    if gain > 0:
        crystals = mini(crystals_max, crystals + gain)


func hud_extra() -> Dictionary:
    return {"label": "", "count": crystals, "max": crystals_max, "color": Color(0.55, 0.7, 1.0)}
