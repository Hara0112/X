class_name LunethHudStatus
extends Control
## Non-interactive indicators: HP, Flow Gauge + level, Wind Dance badge, Wind Mark gems (current target), combo counter.

const T := "res://luneth/ui/textures/"
const LEVEL_LABELS := ["lbl_low", "lbl_mid", "lbl_high", "lbl_max"]

var luneth: Node
var _tex := {}
var _target_wm: LunethWindMark
var _target_linger := 0.0
var _combo := 0
var _combo_punch := 0.0
var _combo_hold := 0.0
var _t := 0.0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func tx(n: String) -> Texture2D:
    if not _tex.has(n):
        _tex[n] = load(T + n + ".png")
    return _tex[n]

func bind(l: Node) -> void:
    if l == luneth:
        return
    luneth = l
    # Wind Mark và combo chỉ có ở Luneth; nhân vật khác không dùng.
    if l != null and l.get("flow") != null:
        l.hit_dealt.connect(_on_hit)
        l.combo.combo_changed.connect(_on_combo)

func _on_hit(target: Node, _info: Dictionary) -> void:
    var wm := target.get_node_or_null("WindMark") as LunethWindMark
    if wm != null:
        _target_wm = wm
        _target_linger = 4.0

func _on_combo(n: int) -> void:
    if n > _combo:
        _combo_punch = 1.0
    if n == 0:
        _combo_hold = 0.9
    else:
        _combo = n
        _combo_hold = 0.0

func _process(delta: float) -> void:
    _t += delta
    _combo_punch = maxf(0.0, _combo_punch - delta * 5.0)
    _target_linger = maxf(0.0, _target_linger - delta)
    if _combo_hold > 0.0:
        _combo_hold -= delta
        if _combo_hold <= 0.0:
            _combo = 0
    queue_redraw()

func _draw() -> void:
    if luneth == null or not is_instance_valid(luneth):
        return
    _draw_vitals()
    _draw_marks()
    _draw_combo()

func _draw_vitals() -> void:
    var fl: Variant = luneth.get("flow")
    var name_tex := "lbl_luneth" if fl != null else "lbl_" + str(luneth.get("display_name")).to_lower()
    draw_texture(tx(name_tex), Vector2(8, 5))
    var hp_r := clampf(luneth.hp / maxf(luneth.max_hp, 1.0), 0.0, 1.0)
    draw_texture(tx("hp_frame"), Vector2(8, 15))
    var w := 122.0 * hp_r
    if w >= 1.0:
        var fill := tx("hp_fill_low") if hp_r < 0.3 else tx("hp_fill")
        draw_texture_rect_region(fill, Rect2(13, 19, w, 8), Rect2(0, 0, w, 8))
    LunethPixelText.draw(self, str(int(luneth.hp)), Vector2(146, 17), 2, Color(0.92, 1, 0.95))
    if fl == null:
        _draw_resource()
        return
    var fr := clampf(fl.value / maxf(fl.max_value(), 1.0), 0.0, 1.0)
    draw_texture(tx("flow_frame"), Vector2(8, 38))
    var fw := 138.0 * fr
    if fw >= 1.0:
        var ff := tx("flow_fill_wd") if fl.wind_dance_active else tx("flow_fill")
        draw_texture_rect_region(ff, Rect2(13, 42, fw, 6), Rect2(0, 0, fw, 6))
    for pct in [30.0, 65.0]:
        draw_rect(Rect2(13.0 + 138.0 * pct / 100.0, 42, 1, 6), Color(0, 0.05, 0.06, 0.7))
    draw_texture(tx(LEVEL_LABELS[clampi(fl.level(), 0, 3)]), Vector2(160, 40))
    if fl.value >= fl.max_value() and not fl.wind_dance_active:
        var pulse := 0.5 + 0.5 * sin(_t * 7.0)
        draw_rect(Rect2(6, 36, 152, 18), Color(0.5, 1, 0.95, 0.35 + 0.55 * pulse), false, 2.0)
    if fl.wind_dance_active:
        var a := 0.75 + 0.25 * sin(_t * 5.0)
        draw_texture(tx("badge_wind_dance"), Vector2(8, 58), Color(1, 1, 1, a))
        var lbl := tx("lbl_wind_dance")
        draw_texture(lbl, Vector2(8 + (120 - lbl.get_width()) * 0.5, 58 + (22 - lbl.get_height()) * 0.5 + 1), Color(1, 1, 1, a))

## Thanh tài nguyên của Kaelen (Focus) / Seraphyne (Mana) + chấm phụ (Cộng hưởng).
func _draw_resource() -> void:
    var r := clampf(luneth.resource / maxf(luneth.resource_max, 1.0), 0.0, 1.0)
    var col: Color = luneth.resource_color()
    draw_texture(tx("flow_frame"), Vector2(8, 38))
    var fw := 138.0 * r
    if fw >= 1.0:
        draw_rect(Rect2(13, 42, fw, 6), col.darkened(0.25))
        draw_rect(Rect2(13, 42, fw, 2), col.lightened(0.3))
    draw_texture(tx(str(luneth.cfg["resource"]["label"])), Vector2(156, 40))
    var extra: Dictionary = luneth.hud_extra()
    if extra.is_empty():
        return
    var pips := int(extra["max"])
    var count := int(extra["count"])
    for i in pips:
        var c := Vector2(14.0 + i * 12.0, 62.0)
        draw_circle(c, 4.5, Color(0.02, 0.04, 0.08, 0.85))
        if i < count:
            var pulse := 0.8 + 0.2 * sin(_t * 8.0)
            draw_circle(c, 3.5, Color(extra["color"], pulse))
        else:
            draw_arc(c, 3.5, 0.0, TAU, 16, Color(extra["color"], 0.45), 1.0)
    if str(extra["label"]) != "":
        draw_texture(tx(str(extra["label"])), Vector2(14.0 + pips * 12.0, 59))

func _draw_marks() -> void:
    if _target_wm == null or not is_instance_valid(_target_wm):
        return
    var count := _target_wm.count
    if count <= 0 and _target_linger <= 0.0:
        return
    var cx := size.x * 0.5
    var alpha := 1.0 if count > 0 else clampf(_target_linger, 0.0, 1.0)
    for i in 3:
        draw_texture(tx("mark_gem_full" if i < count else "mark_gem_empty"), Vector2(cx - 25 + i * 17, 8), Color(1, 1, 1, alpha))
    if count > 0:
        draw_rect(Rect2(cx - 25, 28, 48.0 * _target_wm.time_fraction(), 2), Color(0.5, 0.95, 1.0, 0.95))

func _draw_combo() -> void:
    if _combo < 2:
        return
    var fade := 1.0 if _combo_hold <= 0.0 else clampf(_combo_hold / 0.9, 0.0, 1.0)
    var sc := 4 + int(_combo_punch * 2.0)
    var txt := str(_combo) + "x"
    var wd := LunethPixelText.width(txt, sc)
    var col := Color(1, 0.88, 0.45, fade)
    LunethPixelText.draw(self, txt, Vector2(size.x - 14 - wd, 44), sc, col)
    var lbl := tx("lbl_combo")
    draw_texture(lbl, Vector2(size.x - 14 - lbl.get_width(), 44 + 5 * sc + 6), Color(1, 1, 1, fade))
