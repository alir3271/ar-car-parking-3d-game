extends SceneTree

const ParkingRules = preload("res://scripts/gameplay/parking_validation.gd")
const CarScript = preload("res://scripts/vehicle/sports_car.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	_test_parking_rules(failures)
	_test_vehicle_dynamics(failures)
	_test_collision_filter(failures)
	if failures.is_empty():
		print("PASS: all parking validation, vehicle dynamics, and collision filter assertions")
		quit(0)
	else:
		for failure: String in failures:
			printerr("FAIL: " + failure)
		quit(1)

func _test_parking_rules(failures: Array[String]) -> void:
	_check(failures, "aligned stationary car parks", ParkingRules.is_parked(Vector3(0, 0, -10), 0.0, Vector3(0, 0, -10), 0.0, 0.0))
	_check(failures, "valid wrapped heading is accepted", ParkingRules.is_parked(Vector3(0, 0, -10), TAU - deg_to_rad(5.0), Vector3(0, 0, -10), 0.0, 0.0))
	_check(failures, "outside bay is rejected", not ParkingRules.is_parked(Vector3(2.0, 0, -10), 0.0, Vector3(0, 0, -10), 0.0, 0.0))
	_check(failures, "moving car is rejected", not ParkingRules.is_parked(Vector3(0, 0, -10), 0.0, Vector3(0, 0, -10), 0.0, 1.0))
	_check(failures, "misaligned car is rejected", not ParkingRules.is_parked(Vector3(0, 0, -10), deg_to_rad(30.0), Vector3(0, 0, -10), 0.0, 0.0))
	_check(failures, "excess vertical offset is rejected", not ParkingRules.is_parked(Vector3(0, 1.0, -10), 0.0, Vector3(0, 0, -10), 0.0, 0.0))

func _test_vehicle_dynamics(failures: Array[String]) -> void:
	var speed := CarScript.calculate_speed(0.0, 1.0, 0.0, 0.0, 1.0, 9.0, 6.0, 16.0, 2.6, 10.0, 4.5)
	_check(failures, "accelerator increases forward speed", speed > 0.0 and speed <= 10.0)
	var capped := CarScript.calculate_speed(9.8, 1.0, 0.0, 0.0, 1.0, 9.0, 6.0, 16.0, 2.6, 10.0, 4.5)
	_check(failures, "forward speed is capped", is_equal_approx(capped, 10.0))
	var reverse_speed := CarScript.calculate_speed(0.0, 0.0, 1.0, 0.0, 1.0, 9.0, 6.0, 16.0, 2.6, 10.0, 4.5)
	_check(failures, "reverse input creates reverse speed", reverse_speed < 0.0 and reverse_speed >= -4.5)
	var braking_speed := CarScript.calculate_speed(5.0, 0.0, 0.0, 1.0, 0.25, 9.0, 6.0, 16.0, 2.6, 10.0, 4.5)
	_check(failures, "braking reduces speed without reversing", braking_speed == 1.0)
	var stopped := CarScript.calculate_speed(1.0, 0.0, 0.0, 1.0, 0.25, 9.0, 6.0, 16.0, 2.6, 10.0, 4.5)
	_check(failures, "braking clamps speed at zero", is_zero_approx(stopped))
	var left_turn := CarScript.steering_rotation(1.0, 5.0, 1.35, 1.0)
	var reverse_turn := CarScript.steering_rotation(1.0, -5.0, 1.35, 1.0)
	_check(failures, "steering rotates at forward speed", not is_zero_approx(left_turn))
	_check(failures, "steering direction reverses while reversing", signf(left_turn) == -signf(reverse_turn))

func _test_collision_filter(failures: Array[String]) -> void:
	var asphalt := StaticBody3D.new()
	var obstacle := StaticBody3D.new()
	obstacle.add_to_group("parking_obstacles")
	_check(failures, "ground contact is not counted as a collision", not CarScript.is_countable_obstacle(asphalt))
	_check(failures, "obstacle contact counts as a collision", CarScript.is_countable_obstacle(obstacle))
	asphalt.free()
	obstacle.free()

func _check(failures: Array[String], assertion: String, passed: bool) -> void:
	if not passed:
		failures.append(assertion)
