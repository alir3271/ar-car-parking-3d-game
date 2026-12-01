extends RefCounted
class_name ParkingValidation

static func is_parked(car_position: Vector3, car_rotation_y: float, target_position: Vector3, target_rotation_y: float, speed: float, position_tolerance: float = 1.8, speed_tolerance: float = 0.45, angle_tolerance_degrees: float = 18.0) -> bool:
	var relative := car_position - target_position
	var planar_distance := Vector2(relative.x, relative.z).length()
	var heading_error := absf(wrapf(car_rotation_y - target_rotation_y, -PI, PI))
	return planar_distance <= position_tolerance \
		and absf(relative.x) <= 1.55 \
		and absf(relative.z) <= 2.8 \
		and absf(relative.y) <= 0.5 \
		and speed <= speed_tolerance \
		and heading_error <= deg_to_rad(angle_tolerance_degrees)
