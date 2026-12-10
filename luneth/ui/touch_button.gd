class_name LunethTouchButton
extends Control
## Round action button with pixel-art ring, icon, cooldown wipe, ready flash and optional keyboard hint.

signal released(action: String)

const TEX := "res://luneth/ui/textures/"
## Ring dùng ảnh độ phân giải cao -> kích thước logic (px) khi vẽ.
const HIRES := {"btn_big": 72.0, "btn_wind_dance": 72.0}
const AIM_DEAD_RATIO := 0.2   # tỉ lệ (0-1) trước khi tính là đang kéo hướng, giống dead-zone joystick
const AIM_RADIUS := 50.0      # px kéo ra khỏi tâm nút để đạt cường độ hướng tối đa

var action := ""
var kind := ""      # attack | dash | skill | wind
var skill_id := ""
var hint := ""
var show_hint := false
var show_icon := true   # false: hình nút đã có sẵn biểu tượng (vd. nút đánh thường = thanh kiếm)
var selected := false
var pressed := false
var touch_index := -1
var cooldown_left := 0.0
var cooldown_total := 0.0
var steerable := false    # true nếu skill đang gắn là chiêu tự điều hướng ("aim":"facing"): kéo NGAY trên nút này để chọn hướng
var aim_dir := Vector2.ZERO   # hướng đang kéo (zero = chưa kéo đủ xa). Đọc bởi HeroBase.skill_aim_input qua action skill_aim_*
var _tex: Texture2D
var _tex_p: Texture2D
var _icon: Texture2D
var _prev_cd := 0.0
var _flash := 0.0
var _t := 0.0

## Tạo bản có mipmap từ texture đã import (nếu đọc được ảnh gốc), dùng cho ảnh độ phân giải cao bị thu nhỏ.
static func mip_texture(t: Texture2D) -> Texture2D:
    var img := t.get_image()
    if img == null or img.is_empty() or img.is_compressed():
        return t
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)

func setup(p_kind: String, p_action: String, ring: String, icon_name: String, p_skill: String = "", p_hint: String = "") -> void:
    kind = p_kind
    action = p_action
    skill_id = p_skill
    hint = p_hint
    _tex = load(TEX + ring + ".png")
    _tex_p = load(TEX + ring + "_pressed.png")
    if HIRES.has(ring):   # ảnh lớn thu nhỏ: dùng mipmap để không bị nhiễu/vỡ hạt
        _tex = mip_texture(_tex)
        _tex_p = mip_texture(_tex_p)
    _icon = load(TEX + "icon_" + icon_name + ".png")
    size = Vector2(HIRES[ring], HIRES[ring]) if HIRES.has(ring) else _tex.get_size()   # ảnh độ phân giải cao, vẽ thu về kích thước logic
    if HIRES.has(ring):
        texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    pivot_offset = size * 0.5
    mouse_filter = Control.MOUSE_FILTER_IGNORE

## Gán skill đang được trang bị vào nút (HUD đọc từ loadout của nhân vật, không gắn cứng).
## p_steerable: true nếu skill này đọc hướng từ chính nút skill (xem HeroBase.skill_is_steerable).
func set_skill(p_skill: String, icon_path: String, p_steerable: bool = false) -> void:
    skill_id = p_skill
    steerable = p_steerable
    set_icon_path(icon_path)

func set_icon_path(icon_path: String) -> void:
    if icon_path != "" and ResourceLoader.exists(icon_path):
        _icon = load(icon_path)
        if _icon.get_width() > 64:   # icon độ phân giải cao đã có khung tròn riêng: phủ kín nút
            _icon = mip_texture(_icon)
            texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        queue_redraw()

func center() -> Vector2:
    return global_position + pivot_offset

func radius() -> float:
    return size.x * 0.5 * scale.x

func hit(p: Vector2) -> bool:
    return visible and p.distance_to(center()) <= radius() + 6.0

func press(idx: int) -> void:
    touch_index = idx
    pressed = true
    aim_dir = Vector2.ZERO
    if steerable:
        # Xoá hướng kéo còn sót của LẦN BẤM TRƯỚC (của chính nút này hoặc nút kéo-hướng khác) — 4 action
        # skill_aim_* dùng chung cho mọi nút skill, nên mỗi lần bấm nút CÓ KÉO HƯỚNG phải coi như "chưa kéo
        # gì". Không làm vô điều kiện cho MỌI nút (đánh thường, dash...) để tránh phá hướng đang kéo dở của
        # một nút skill khác nếu người chơi chạm nhiều ngón cùng lúc.
        _apply_aim(Vector2.ZERO)
    if action != "":
        Input.action_press(action)
    queue_redraw()

func release() -> void:
    if not pressed:
        return
    pressed = false
    touch_index = -1
    # QUAN TRỌNG: KHÔNG xoá aim_dir/skill_aim_* ở đây. Chiêu chỉ thực sự được tung khi action release
    # thật sự bắn ra (released.emit -> touch_controls._queue_release, trễ RELEASE_DELAY để không mất
    # chạm nhanh) — nếu xoá hướng ngay bây giờ thì lúc try_cast() đọc _steer_input() sẽ thấy hướng = 0
    # (tức là mất luôn hướng vừa kéo), coi như vừa thả tay là bắn thẳng theo hướng đang nhìn, SAI ý đồ
    # "kéo rồi thả mới bắn theo hướng đã chọn". Hướng sẽ tự bị nút BẤM SAU xoá đi (xem phần trên).
    if action != "":
        released.emit(action)
    queue_redraw()

## Ngón tay vẫn đang chạm nút này nhưng đã di chuyển: cập nhật hướng kéo (chỉ có tác dụng nếu steerable).
## Lấy mốc là TÂM NÚT (không phải điểm chạm xuống ban đầu) nên kéo ra xa tâm theo hướng nào thì ra hướng đó,
## giống một joystick thu nhỏ ngay trên nút skill — tách biệt hẳn với joystick di chuyển.
func drag(p: Vector2) -> void:
    if not steerable:
        return
    var v := (p - center()) / (AIM_RADIUS * maxf(scale.x, 0.01))
    if v.length() > 1.0:
        v = v.normalized()
    aim_dir = v if v.length() > AIM_DEAD_RATIO else Vector2.ZERO
    _apply_aim(aim_dir)
    queue_redraw()

func _apply_aim(v: Vector2) -> void:
    _set_axis("skill_aim_right", maxf(v.x, 0.0))
    _set_axis("skill_aim_left", maxf(-v.x, 0.0))
    _set_axis("skill_aim_down", maxf(v.y, 0.0))
    _set_axis("skill_aim_up", maxf(-v.y, 0.0))

func _set_axis(a: String, strength: float) -> void:
    if strength > 0.01:
        Input.action_press(a, strength)
    else:
        Input.action_release(a)

func refresh(l: Node) -> void:
    var left := 0.0
    var total := 0.0
    if l != null:
        if kind == "skill":
            left = l.skills.cooldown_left(skill_id)
            total = l.skills.cooldown_total(skill_id)
        elif kind == "dash":
            left = l.dash_cooldown_left()
            total = l.dash_cooldown_total()
    if _prev_cd > 0.0 and left <= 0.0:
        _flash = 0.3
    _prev_cd = left
    cooldown_left = left
    cooldown_total = total
    queue_redraw()

func _process(delta: float) -> void:
    _t += delta
    _flash = maxf(0.0, _flash - delta)
    if kind == "wind" and visible:
        queue_redraw()

func _draw() -> void:
    if _tex == null:
        return
    var c := size * 0.5
    draw_texture_rect(_tex_p if pressed else _tex, Rect2(Vector2.ZERO, size), false)
    var icon_px := 32 if show_icon else 0
    if show_icon and _icon != null and _icon.get_width() > 64:
        icon_px = int(size.x) - 4   # đúng 2x của icon 16px: giữ pixel vuông, không bị vỡ
    var icon_col := Color(1, 1, 1, 0.55 if cooldown_left > 0.0 else 1.0)
    if show_icon:
        draw_texture_rect(_icon, Rect2(c - Vector2(icon_px, icon_px) * 0.5 + (Vector2(0, 1) if pressed else Vector2.ZERO), Vector2(icon_px, icon_px)), false, icon_col)
    if cooldown_left > 0.0 and cooldown_total > 0.0:
        var f := clampf(cooldown_left / cooldown_total, 0.0, 1.0)
        var r := size.x * 0.5 - 3.0
        var pts := PackedVector2Array([c])
        var a0 := -PI * 0.5 + TAU * (1.0 - f)
        var steps := maxi(3, int(48 * f))
        for i in steps + 1:
            var a := a0 + (TAU * f) * float(i) / float(steps)
            pts.append(c + Vector2(cos(a), sin(a)) * r)
        draw_colored_polygon(pts, Color(0.02, 0.06, 0.08, 0.62))
        var txt := str(ceili(cooldown_left)) if cooldown_left >= 1.0 else "%.1f" % cooldown_left
        LunethPixelText.draw(self, txt, c, 2, Color(1, 0.96, 0.8), true)
    if _flash > 0.0:
        draw_arc(c, size.x * 0.5 - 2.0, 0.0, TAU, 40, Color(1, 1, 0.85, _flash / 0.3), 2.0)
    if kind == "wind":
        var pulse := 0.5 + 0.5 * sin(_t * 6.0)
        draw_arc(c, size.x * 0.5 + 1.0, 0.0, TAU, 40, Color(0.55, 1, 0.95, 0.35 + 0.5 * pulse), 2.0)
    if selected:
        draw_arc(c, size.x * 0.5 + 3.0, 0.0, TAU, 40, Color(1, 0.9, 0.3, 0.95), 2.0)
    if steerable and pressed and aim_dir != Vector2.ZERO:
        var knob_r := size.x * 0.16
        var knob_c := c + aim_dir * (size.x * 0.5 - knob_r)
        draw_line(c, knob_c, Color(1, 0.95, 0.6, 0.85), 3.0)
        draw_circle(knob_c, knob_r, Color(1, 0.95, 0.6, 0.95))
    if show_hint and hint != "":
        draw_string(ThemeDB.fallback_font, Vector2(size.x - 12, size.y - 3), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.85))
