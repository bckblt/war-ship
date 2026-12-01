class_name OceanCurrentManager
extends Node
## Shared, deterministic world-space ocean current. Consumers query it; it never moves bodies itself.

@export var speed := 0.0 ## m/s
@export_range(0.0, 360.0, 0.1, "degrees") var direction_deg := 0.0 ## XZ-plane angle, same convention as WeatherManager wind.


## Horizontal current velocity (m/s) at a world position. Uniform for now, so it is a pure function of the settings.
func get_velocity(_world_xz: Vector2 = Vector2.ZERO) -> Vector3:
	var d := Vector2.from_angle(deg_to_rad(direction_deg)) * maxf(speed, 0.0)
	return Vector3(d.x, 0.0, d.y)
