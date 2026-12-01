extends CharacterBody3D
class_name SportsCar

signal collided

const DRIVING_ACTIONS := {
	"steer_left": [KEY_A, KEY_LEFT],
	"steer_right": [KEY_D, KEY_RIGHT],
	"accelerate": [KEY_W, KEY_UP],
	"brake": [KEY_S, KEY_DOWN],
	"reverse": [KEY_R],
}

@export var acceleration := 9.0
@export var reverse_acceleration := 6.0
@export var braking_rate := 16.0
@export var rolling_drag := 2.6
@export var maximum_forward_speed := 10.0
@export var maximum_reverse_speed := 4.5
@export var steering_rate := 1.35

var forward_speed := 0.0
var _collision_cooldown := 0.0
var _steering_input := 0.0
var _missing_action_reported := false

func _ready() -> void:
	_ensure_input_actions()
	_build_visuals()
	_build_camera()

func _physics_process(delta: float) -> void:
	_collision_cooldown = maxf(0.0, _collision_cooldown - delta)
	_steering_input = _safe_action_strength("steer_right") - _safe_action_strength("steer_left")
	var throttle := _safe_action_strength("accelerate")
	var reverse := _safe_action_strength("reverse")
	var brake := _safe_action_strength("brake")
	forward_speed = calculate_speed(forward_speed, throttle, reverse, brake, delta, acceleration, reverse_acceleration, braking_rate, rolling_drag, maximum_forward_speed, maximum_reverse_speed)
	rotate_y(steering_rotation(_steering_input, forward_speed, steering_rate, delta))
	velocity = -global_transform.basis.z * forward_speed
	velocity.y -= 24.0 * delta
	move_and_slide()

	if _collision_cooldown <= 0.0:
		for index in get_slide_collision_count():
			var hit := get_slide_collision(index)
			var collider := hit.get_collider()
			if is_countable_obstacle(collider):
				_collision_cooldown = 0.65
				forward_speed = 0.0
				collided.emit()
				break
	_update_wheels(delta)

static func calculate_speed(current: float, throttle: float, reverse: float, brake: float, delta: float, forward_accel: float, reverse_accel: float, brake_rate: float, drag: float, max_forward: float, max_reverse: float) -> float:
	if throttle > 0.0:
		current = move_toward(current, max_forward, forward_accel * clampf(throttle, 0.0, 1.0) * delta)
	elif reverse > 0.0:
		current = move_toward(current, -max_reverse, reverse_accel * clampf(reverse, 0.0, 1.0) * delta)
	elif brake > 0.0:
		current = move_toward(current, 0.0, brake_rate * clampf(brake, 0.0, 1.0) * delta)
	else:
		current = move_toward(current, 0.0, drag * delta)
	return clampf(current, -max_reverse, max_forward)

static func steering_rotation(steering_input: float, speed: float, rate: float, delta: float) -> float:
	var steering_scale := clampf(absf(speed) / 2.0, 0.18, 1.0)
	var travel_direction := -1.0 if speed < 0.0 else 1.0
	return -clampf(steering_input, -1.0, 1.0) * rate * steering_scale * travel_direction * delta

static func is_countable_obstacle(collider: Object) -> bool:
	return collider is Node and collider.is_in_group("parking_obstacles")

func get_speed_kph() -> float:
	return absf(forward_speed) * 3.6

func reset_car(world_position: Vector3, heading: float) -> void:
	global_position = world_position
	global_rotation = Vector3(0.0, heading, 0.0)
	velocity = Vector3.ZERO
	forward_speed = 0.0
	_collision_cooldown = 0.0

func _ensure_input_actions() -> void:
	for action: String in DRIVING_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for keycode: Key in DRIVING_ACTIONS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)

func _safe_action_strength(action: String) -> float:
	if not InputMap.has_action(action):
		if not _missing_action_reported:
			push_warning("Missing driving input action '%s'; restoring required InputMap actions." % action)
			_missing_action_reported = true
		_ensure_input_actions()
		if not InputMap.has_action(action):
			return 0.0
	return Input.get_action_strength(action)

func _build_visuals() -> void:
	var body_material := _material(Color(0.78, 0.075, 0.055), 0.28, 0.22)
	var glass_material := _material(Color(0.12, 0.22, 0.29), 0.18, 0.4)
	var tire_material := _material(Color(0.035, 0.04, 0.045), 0.75)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.85, 0.52, 4.0)
	body.mesh = body_mesh
	body.position.y = 0.52
	body.material_override = body_material
	add_child(body)
	var hood := MeshInstance3D.new()
	var hood_mesh := BoxMesh.new()
	hood_mesh.size = Vector3(1.78, 0.16, 1.18)
	hood.mesh = hood_mesh
	hood.position = Vector3(0.0, 0.66, -1.23)
	hood.material_override = body_material
	add_child(hood)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.42, 0.48, 1.72)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0.0, 0.96, 0.05)
	cabin.material_override = glass_material
	add_child(cabin)
	for x in [-1.0, 1.0]:
		for z in [-1.28, 1.28]:
			var wheel := MeshInstance3D.new()
			wheel.name = "Wheel_%s_%s" % [x, z]
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.34
			wheel_mesh.bottom_radius = 0.34
			wheel_mesh.height = 0.2
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(x, 0.34, z)
			wheel.rotation_degrees.z = 90.0
			wheel.material_override = tire_material
			add_child(wheel)
			if z < 0.0:
				wheel.set_meta("steering_wheel", true)
	var lamp_material := _material(Color(1.0, 0.88, 0.55), 0.25)
	for x in [-0.62, 0.62]:
		var lamp := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.34, 0.13, 0.08)
		lamp.mesh = lamp_mesh
		lamp.position = Vector3(x, 0.55, -2.02)
		lamp.material_override = lamp_material
		add_child(lamp)

func _build_camera() -> void:
	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position = Vector3(0.0, 1.25, 0.0)
	pivot.rotation_degrees.x = -12.0
	add_child(pivot)
	var arm := SpringArm3D.new()
	arm.name = "CameraSpringArm"
	arm.spring_length = 7.0
	arm.margin = 0.25
	pivot.add_child(arm)
	var camera := Camera3D.new()
	camera.name = "FollowCamera"
	camera.current = true
	camera.fov = 68.0
	arm.add_child(camera)

func _update_wheels(delta: float) -> void:
	for child in get_children():
		if child is MeshInstance3D and child.name.begins_with("Wheel_"):
			child.rotate_z(-forward_speed * delta / 0.34)
			if child.has_meta("steering_wheel"):
				child.rotation.y = -_steering_input * 0.3

func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	result.metallic = metallic
	return result
