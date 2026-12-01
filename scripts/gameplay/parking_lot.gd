extends Node3D

const CAR_SCENE := preload("res://scenes/vehicle/sports_car.tscn")
const HUD_SCRIPT := preload("res://scripts/ui/game_hud.gd")
const TARGET_POSITION := Vector3(0.0, 0.0, -10.0)
const TARGET_HEADING := 0.0
const START_POSITION := Vector3(0.0, 0.0, 10.0)
const TIME_LIMIT := 180.0

var car: SportsCar
var elapsed_time := 0.0
var collision_count := 0
var _parked_duration := 0.0
var _finished := false
var _hud: Control

func _ready() -> void:
	_build_environment()
	car = CAR_SCENE.instantiate() as SportsCar
	car.name = "PlayerCar"
	add_child(car)
	car.reset_car(START_POSITION, 0.0)
	car.collided.connect(_on_car_collision)
	_hud = Control.new()
	_hud.set_script(HUD_SCRIPT)
	_hud.pause_requested.connect(_toggle_pause)
	add_child(_hud)
	get_tree().paused = false

func _process(delta: float) -> void:
	if _finished or get_tree().paused:
		return
	elapsed_time += delta
	if ParkingValidation.is_parked(car.global_position, car.global_rotation.y, TARGET_POSITION, TARGET_HEADING, absf(car.forward_speed)):
		_parked_duration += delta
	else:
		_parked_duration = maxf(0.0, _parked_duration - delta * 2.0)
	if _parked_duration >= 1.5:
		_finish(true, "PARKING COMPLETE")
	elif elapsed_time >= TIME_LIMIT:
		_finish(false, "TIME UP")
	_hud.update_status(elapsed_time, collision_count, car.get_speed_kph())

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _finished:
		_toggle_pause()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.56, 0.73, 0.86)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.82, 0.88)
	environment.ambient_light_energy = 0.75
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	_add_box("Asphalt", Vector3(0.0, -0.3, 0.0), Vector3(30.0, 0.6, 38.0), Color(0.24, 0.26, 0.28), false)
	_add_box("NorthWall", Vector3(0.0, 0.8, -18.5), Vector3(30.0, 1.6, 0.6), Color(0.62, 0.64, 0.67))
	_add_box("SouthWall", Vector3(0.0, 0.8, 18.5), Vector3(30.0, 1.6, 0.6), Color(0.62, 0.64, 0.67))
	_add_box("WestWall", Vector3(-14.7, 0.8, 0.0), Vector3(0.6, 1.6, 38.0), Color(0.62, 0.64, 0.67))
	_add_box("EastWall", Vector3(14.7, 0.8, 0.0), Vector3(0.6, 1.6, 38.0), Color(0.62, 0.64, 0.67))
	for x in [-10.0, -5.0, 0.0, 5.0, 10.0]:
		_add_marking(Vector3(x, 0.012, -10.0), Vector3(0.09, 0.025, 6.8))
	_add_marking(Vector3(0.0, 0.012, -13.4), Vector3(24.8, 0.025, 0.09))
	_add_marking(Vector3(0.0, 0.013, -6.6), Vector3(4.9, 0.03, 0.12), Color(0.15, 0.9, 0.28))
	_add_cone(Vector3(-8.5, 0.0, -4.0))
	_add_cone(Vector3(8.5, 0.0, -4.0))
	_add_box("PracticeBarrier", Vector3(-8.0, 0.55, 3.0), Vector3(3.0, 1.1, 0.8), Color(0.95, 0.45, 0.08))
	_add_parked_car(Vector3(-8.0, 0.0, -10.0), Color(0.12, 0.35, 0.76))
	_add_parked_car(Vector3(8.0, 0.0, -10.0), Color(0.76, 0.68, 0.16))
	_add_building(Vector3(-11.0, 2.0, 10.0), Vector3(5.0, 4.0, 6.0))
	_add_tree(Vector3(10.5, 0.0, 10.0))
	_add_streetlight(Vector3(6.5, 0.0, 14.0))

func _add_box(label: String, position: Vector3, dimensions: Vector3, color: Color, count_collision: bool = true) -> void:
	var obstacle := StaticBody3D.new()
	obstacle.name = label
	if count_collision:
		obstacle.add_to_group("parking_obstacles")
	obstacle.position = position
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(color)
	obstacle.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	obstacle.add_child(collision)
	add_child(obstacle)

func _add_marking(position: Vector3, dimensions: Vector3, color: Color = Color.WHITE) -> void:
	var marker := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	marker.mesh = mesh
	marker.position = position
	marker.material_override = _material(color)
	add_child(marker)

func _add_cone(position: Vector3) -> void:
	var cone := StaticBody3D.new()
	cone.name = "TrafficCone"
	cone.add_to_group("parking_obstacles")
	cone.position = position
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.04
	mesh.bottom_radius = 0.32
	mesh.height = 0.9
	mesh_instance.mesh = mesh
	mesh_instance.position.y = 0.45
	mesh_instance.material_override = _material(Color(1.0, 0.31, 0.04))
	cone.add_child(mesh_instance)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.32
	cylinder.height = 0.9
	shape.shape = cylinder
	shape.position.y = 0.45
	cone.add_child(shape)
	add_child(cone)

func _add_parked_car(position: Vector3, color: Color) -> void:
	var parked := StaticBody3D.new()
	parked.name = "ParkedVehicle"
	parked.add_to_group("parking_obstacles")
	parked.position = position
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.9, 0.7, 4.0)
	body.mesh = body_mesh
	body.position.y = 0.55
	body.material_override = _material(color)
	parked.add_child(body)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 0.9, 4.0)
	collision.shape = box
	collision.position.y = 0.45
	parked.add_child(collision)
	add_child(parked)

func _add_building(position: Vector3, dimensions: Vector3) -> void:
	_add_box("LowPolyBuilding", position, dimensions, Color(0.65, 0.67, 0.71))
	for floor_index in range(2):
		for window_index in range(3):
			var window := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.75, 0.65, 0.06)
			window.mesh = mesh
			window.position = position + Vector3(-1.5 + window_index * 1.5, 0.8 + floor_index * 1.25, -dimensions.z * 0.5 - 0.04)
			window.material_override = _material(Color(0.22, 0.48, 0.62))
			add_child(window)

func _add_tree(position: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 2.0
	trunk.mesh = trunk_mesh
	trunk.position = position + Vector3(0.0, 1.0, 0.0)
	trunk.material_override = _material(Color(0.36, 0.2, 0.1))
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.2
	crown_mesh.height = 2.3
	crown.mesh = crown_mesh
	crown.position = position + Vector3(0.0, 2.6, 0.0)
	crown.material_override = _material(Color(0.12, 0.43, 0.18))
	add_child(crown)

func _add_streetlight(position: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.07
	pole_mesh.bottom_radius = 0.1
	pole_mesh.height = 4.5
	pole.mesh = pole_mesh
	pole.position = position + Vector3(0.0, 2.25, 0.0)
	pole.material_override = _material(Color(0.18, 0.19, 0.2))
	add_child(pole)
	var lamp := OmniLight3D.new()
	lamp.position = position + Vector3(0.0, 4.4, 0.0)
	lamp.light_color = Color(1.0, 0.86, 0.64)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.7
	add_child(lamp)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	return material

func _on_car_collision() -> void:
	collision_count += 1

func _toggle_pause() -> void:
	if _finished:
		return
	get_tree().paused = not get_tree().paused
	if get_tree().paused:
		_show_overlay("PAUSED", true)
	else:
		_remove_overlay()

func _finish(success: bool, message: String) -> void:
	_finished = true
	get_tree().paused = true
	_show_overlay(message, success)

func _show_overlay(message: String, success: bool) -> void:
	_remove_overlay()
	var overlay := Control.new()
	overlay.name = "GameOverlay"
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -210.0
	panel.offset_top = -155.0
	panel.offset_right = 210.0
	panel.offset_bottom = 155.0
	overlay.add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var title := Label.new()
	title.text = message
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	var stats := Label.new()
	stats.text = "Time: %.1f s   Collisions: %d" % [elapsed_time, collision_count]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(stats)
	var retry := Button.new()
	retry.text = "RETRY"
	retry.pressed.connect(_restart)
	column.add_child(retry)
	if not success:
		var resume := Button.new()
		resume.text = "RESUME"
		resume.pressed.connect(_toggle_pause)
		column.add_child(resume)

func _remove_overlay() -> void:
	var old_overlay := get_node_or_null("GameOverlay")
	if old_overlay:
		old_overlay.queue_free()

func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
