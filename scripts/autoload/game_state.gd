extends Node
## Trạng thái toàn game (autoload): chế độ chơi, hồ sơ, cài đặt, chuyển cảnh có fade và tỉ lệ màn hình.
## Màn hình UI dùng canvas 1280x720; cảnh chơi dùng 640x360 pixel-art (viewport).

const SAVE_PATH := "user://settings.cfg"
const UI_SIZE := Vector2i(1280, 720)
const GAME_SIZE := Vector2i(640, 360)

var mode := "offline"
var player_name := "Wanderer"
var selected_hero := "assassin"
var volume := 1.0
var fullscreen := false
var _fade: ColorRect
var _busy := false

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.01, 0.10, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	load_settings()
	_apply_audio()
	_apply_window()
	_apply_scale(str(ProjectSettings.get_setting("application/run/main_scene")))

func get_hero() -> Dictionary:
	return HeroData.HEROES.get(selected_hero, HeroData.HEROES["assassin"])

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply_audio()
	save_settings()

func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_window()
	save_settings()

func _apply_audio() -> void:
	AudioServer.set_bus_mute(0, volume <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))

func _apply_window() -> void:
	if OS.has_feature("mobile"):
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func _apply_scale(path: String) -> void:
	var w := get_window()
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if path.begins_with("res://scenes/ui/"):
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		w.content_scale_size = UI_SIZE
	else:
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		w.content_scale_size = GAME_SIZE

func go(path: String) -> void:
	if _busy:
		return
	if not ResourceLoader.exists(path):
		push_error("GameState.go: không tìm thấy " + path)
		return
	_busy = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.25)
	await tw.finished
	_apply_scale(path)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 0.3)
	await tw2.finished
	_busy = false

func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("audio", "volume", volume)
	c.set_value("display", "fullscreen", fullscreen)
	c.set_value("profile", "name", player_name)
	c.set_value("profile", "hero", selected_hero)
	c.save(SAVE_PATH)

func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE_PATH) != OK:
		return
	volume = float(c.get_value("audio", "volume", volume))
	fullscreen = bool(c.get_value("display", "fullscreen", fullscreen))
	player_name = str(c.get_value("profile", "name", player_name))
	selected_hero = str(c.get_value("profile", "hero", selected_hero))
	if not HeroData.HEROES.has(selected_hero):
		selected_hero = "assassin"
