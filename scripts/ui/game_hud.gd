extends Control

signal pause_requested

const DRIVING_ACTIONS: Array[String] = ["steer_left", "steer_right", "accelerate", "brake", "reverse"]

var _time_label: Label
var _collision_label: Label
var _speed_label: Label
var _held_actions: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_PREDELETE:
		_release_all_actions()

func update_status(elapsed: float, collisions: int, speed_kph: float) -> void:
	_time_label.text = "TIME  %05.1f" % elapsed
	_collision_label.text = "HITS  %02d" % collisions
	_speed_label.text = "%03d km/h" % roundi(speed_kph)

func _build_hud() -> void:
	var top := HBoxContainer.new()
	top.anchor_right = 0.72
	top.offset_left = 22.0
	top.offset_top = 18.0
	top.add_theme_constant_override("separation", 28)
	add_child(top)
	_time_label = _label("TIME  000.0", 24)
	_collision_label = _label("HITS  00", 24)
	_speed_label = _label("000 km/h", 24)
	top.add_child(_time_label)
	top.add_child(_collision_label)
	top.add_child(_speed_label)
	var pause := Button.new()
	pause.text = "Ⅱ"
	pause.anchor_left = 1.0
	pause.anchor_right = 1.0
	pause.offset_left = -92.0
	pause.offset_right = -20.0
	pause.offset_top = 18.0
	pause.offset_bottom = 82.0
	pause.pressed.connect(func(): pause_requested.emit())
	add_child(pause)
	_add_action_button("◀", "steer_left", Vector2(0.025, 0.76), Vector2(104, 104))
	_add_action_button("▶", "steer_right", Vector2(0.145, 0.76), Vector2(104, 104))
	_add_action_button("R", "reverse", Vector2(0.66, 0.76), Vector2(104, 104))
	_add_action_button("BRAKE", "brake", Vector2(0.78, 0.76), Vector2(104, 104))
	_add_action_button("GAS", "accelerate", Vector2(0.89, 0.60), Vector2(104, 104))

func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _add_action_button(caption: String, action: String, anchor: Vector2, dimensions: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.anchor_left = anchor.x
	button.anchor_top = anchor.y
	button.anchor_right = anchor.x
	button.anchor_bottom = anchor.y
	button.offset_right = dimensions.x
	button.offset_bottom = dimensions.y
	button.add_theme_font_size_override("font_size", 22)
	button.button_down.connect(_press_action.bind(action))
	button.button_up.connect(_release_action.bind(action))
	add_child(button)

func _press_action(action: String) -> void:
	if not _is_driving_action(action) or not InputMap.has_action(action):
		return
	_held_actions[action] = true
	Input.action_press(action)

func _release_action(action: String) -> void:
	if not _held_actions.has(action):
		return
	_held_actions.erase(action)
	if InputMap.has_action(action):
		Input.action_release(action)

func _release_all_actions() -> void:
	for action: String in _held_actions:
		if InputMap.has_action(action):
			Input.action_release(action)
	_held_actions.clear()

func _is_driving_action(action: String) -> bool:
	return action in DRIVING_ACTIONS
