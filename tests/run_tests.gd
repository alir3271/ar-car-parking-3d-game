extends SceneTree

const ParkingRules = preload("res://scripts/gameplay/parking_validation.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	_check(failures, "aligned stationary car parks", ParkingRules.is_parked(Vector3(0, 0, -10), 0.0, Vector3(0, 0, -10), 0.0, 0.0))
	_check(failures, "reverse-parallel heading is rejected", not ParkingRules.is_parked(Vector3(0, 0, -10), PI, Vector3(0, 0, -10), 0.0, 0.0))
	_check(failures, "car outside bay is rejected", not ParkingRules.is_parked(Vector3(2.0, 0, -10), 0.0, Vector3(0, 0, -10), 0.0, 0.0))
	_check(failures, "moving car is rejected", not ParkingRules.is_parked(Vector3(0, 0, -10), 0.0, Vector3(0, 0, -10), 0.0, 1.0))
	_check(failures, "misaligned car is rejected", not ParkingRules.is_parked(Vector3(0, 0, -10), deg_to_rad(30.0), Vector3(0, 0, -10), 0.0, 0.0))
	_check(failures, "excess vertical offset is rejected", not ParkingRules.is_parked(Vector3(0, 1.0, -10), 0.0, Vector3(0, 0, -10), 0.0, 0.0))
	if failures.is_empty():
		print("PASS: all six parking-validation gameplay assertions")
		quit(0)
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
		quit(1)

func _check(failures: Array[String], assertion: String, passed: bool) -> void:
	if not passed:
		failures.append(assertion)
