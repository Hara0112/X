extends Node
## Registers default bindings: keyboard, gamepad. The touch HUD (luneth/ui) presses the same actions.
## F9 toggles the on-screen touch controls on desktop, F10 opens the HUD layout editor.

const KEYS := {
    "move_left": [KEY_A, KEY_LEFT],
    "move_right": [KEY_D, KEY_RIGHT],
    "move_up": [KEY_W, KEY_UP],
    "move_down": [KEY_S, KEY_DOWN],
    "attack": [KEY_J],
    "dash": [KEY_SPACE, KEY_K],
    "skill_1": [KEY_U],
    "skill_2": [KEY_I],
    "skill_3": [KEY_O],
    "skill_4": [KEY_P],
    "wind_dance": [KEY_L],
    "toggle_touch_hud": [KEY_F9],
    "edit_hud": [KEY_F10],
}

const JOY_BUTTONS := {
    "attack": [JOY_BUTTON_X],
    "dash": [JOY_BUTTON_A],
    "skill_1": [JOY_BUTTON_B],
    "skill_2": [JOY_BUTTON_Y],
    "skill_3": [JOY_BUTTON_LEFT_SHOULDER],
    "skill_4": [JOY_BUTTON_RIGHT_SHOULDER],
    "wind_dance": [JOY_BUTTON_RIGHT_STICK],
    "move_left": [JOY_BUTTON_DPAD_LEFT],
    "move_right": [JOY_BUTTON_DPAD_RIGHT],
    "move_up": [JOY_BUTTON_DPAD_UP],
    "move_down": [JOY_BUTTON_DPAD_DOWN],
}

# action -> [axis, direction]
const JOY_AXES := {
    "move_left": [JOY_AXIS_LEFT_X, -1.0],
    "move_right": [JOY_AXIS_LEFT_X, 1.0],
    "move_up": [JOY_AXIS_LEFT_Y, -1.0],
    "move_down": [JOY_AXIS_LEFT_Y, 1.0],
}

# Hướng "kéo trên nút skill" cho các chiêu tự điều hướng ("aim":"facing"): riêng biệt với move_*,
# không gán phím/tay cầm — chỉ nút skill chạm (touch_button.gd) mới action_press/release 4 action này.
const SKILL_AIM_ACTIONS := ["skill_aim_left", "skill_aim_right", "skill_aim_up", "skill_aim_down"]

func _ready() -> void:
    for action in SKILL_AIM_ACTIONS:
        _ensure(action)
    for action in KEYS:
        _ensure(action)
        for key in KEYS[action]:
            var ev := InputEventKey.new()
            ev.physical_keycode = key
            InputMap.action_add_event(action, ev)
    for action in JOY_BUTTONS:
        _ensure(action)
        for b in JOY_BUTTONS[action]:
            var ev := InputEventJoypadButton.new()
            ev.button_index = b
            InputMap.action_add_event(action, ev)
    for action in JOY_AXES:
        _ensure(action)
        var spec: Array = JOY_AXES[action]
        var ev := InputEventJoypadMotion.new()
        ev.axis = spec[0]
        ev.axis_value = spec[1]
        InputMap.action_add_event(action, ev)

func _ensure(action: String) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action, 0.2)
