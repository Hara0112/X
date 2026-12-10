class_name LunethAnimation
extends Node
## Maps combat states and actions to AnimatedSprite2D animations named "<action>_<dir>"
## (dir: e, se, s, sw, w, nw, n, ne) and "wd_<action>_<dir>" for the Wind Dance variant.
## If the sprite has no SpriteFrames yet, a STATIC STAND-IN (single pose, flipped left/right,
## small walk bob) is shown so the character is visible. It is a placeholder, not an animation:
## as soon as real SpriteFrames are assigned to "Visuals", the stand-in is no longer created.

const STAND_IN_TEXTURE := "res://assets/characters/stand_in/assassin_standin.png"
const FEET_Y := 8.0   # chân nhân vật nằm dưới tâm CollisionShape2D (capsule cao 16)

var player: LunethController
var sprite: AnimatedSprite2D
var _current := ""
var _stand_in := false
var _stand_in_y := 0.0
var _t := 0.0
var _sheet := false
var _sheet_y := 0.0

func setup(p: LunethController) -> void:
    player = p
    sprite = p.get_node_or_null("Visuals")
    p.state_changed.connect(_on_state_changed)
    _load_sheets()
    _ensure_stand_in()

func _load_sheets() -> void:
    if sprite == null or sprite.sprite_frames != null:
        return
    var frames := SpriteSheetLoader.build("assassin")
    if frames == null:
        return
    var sc := float(frames.get_meta("scale", 1.0))
    var feet := float(frames.get_meta("feet_y", 170.0))
    var fh := float(frames.get_meta("frame_h", 192.0))
    sprite.sprite_frames = frames
    sprite.centered = true
    sprite.scale = Vector2(sc, sc)
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    _sheet_y = FEET_Y - (feet - fh * 0.5) * sc
    sprite.position = Vector2(0.0, _sheet_y)
    _sheet = true

func _ensure_stand_in() -> void:
    if sprite == null or sprite.sprite_frames != null:
        return
    var tex := load(STAND_IN_TEXTURE) as Texture2D
    if tex == null:
        push_warning("LunethAnimation: thiếu ảnh stand-in %s" % STAND_IN_TEXTURE)
        return
    var frames := SpriteFrames.new()
    frames.add_frame("default", tex)
    sprite.sprite_frames = frames
    sprite.animation = "default"
    sprite.centered = true
    _stand_in_y = roundf(FEET_Y - tex.get_height() * 0.5)
    sprite.position = Vector2(0, _stand_in_y)
    _stand_in = true

func _update_stand_in(delta: float) -> void:
    var dir: String = LunethController.DIR_NAMES[player.facing_index]
    if dir.contains("w"):
        sprite.flip_h = true
    elif dir.contains("e"):
        sprite.flip_h = false
    var moving := player.state == LunethController.State.MOVING or player.state == LunethController.State.RUNNING
    _t += delta * (14.0 if player.state == LunethController.State.RUNNING else 10.0)
    sprite.position.y = roundf(_stand_in_y - (absf(sin(_t)) * 2.0 if moving else 0.0))

func play_action(action: String) -> void:
    _current = ""   # đòn mới luôn phát lại từ khung đầu
    if sprite != null:
        sprite.stop()
    _play(action)

func _process(_delta: float) -> void:
    if player == null:
        return
    if _stand_in:
        _update_stand_in(_delta)
    var s := player.state
    if _sheet:   # chưa có sheet walk/run: dùng idle đúng hướng và nhún nhẹ khi di chuyển
        var moving := s == LunethController.State.MOVING or s == LunethController.State.RUNNING
        var lacks := not sprite.sprite_frames.has_animation(_locomotion_name(s) + "_s")
        _t += _delta * (14.0 if s == LunethController.State.RUNNING else 10.0)
        sprite.position.y = _sheet_y - (absf(sin(_t)) * 2.0 if moving and lacks else 0.0)
    if s == LunethController.State.IDLE or s == LunethController.State.MOVING or s == LunethController.State.RUNNING:
        _play(_locomotion_name(s))

func _on_state_changed(_old: int, new_state: int) -> void:
    match new_state:
        LunethController.State.HITSTUN:
            _play("hit")
        LunethController.State.DEFEATED:
            _play("death")
        LunethController.State.WIND_DANCE:
            _play("wind_dance_start")

func _locomotion_name(s: int) -> String:
    match s:
        LunethController.State.MOVING:
            return "walk"
        LunethController.State.RUNNING:
            return "run"
        _:
            return "idle"

func _play(base: String) -> void:
    if sprite == null or sprite.sprite_frames == null:
        return
    var dir: String = LunethController.DIR_NAMES[player.facing_index]
    var candidates: Array[String] = []
    if player.flow.wind_dance_active:
        candidates.append("wd_%s_%s" % [base, dir])
    candidates.append("%s_%s" % [base, dir])
    if _sheet:
        candidates.append("idle_%s" % dir)   # hành động chưa có tranh thì giữ idle đúng hướng
    for c in candidates:
        if sprite.sprite_frames.has_animation(c):
            if c != _current or not sprite.is_playing():
                _current = c
                sprite.play(c)
            return
