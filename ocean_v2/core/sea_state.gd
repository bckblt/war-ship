class_name SeaState
extends Resource
## Sea conditions in SI units. World +Y points up.

const SEA_LEVEL_Y_M := 0.0
const GRAVITY_M_S2 := 9.81
const SEAWATER_DENSITY_KG_M3 := 1025.0

## Significant wave height (Hs).
@export var significant_wave_height_m := 1.5:
	set(value):
		if significant_wave_height_m != value:
			significant_wave_height_m = value
			emit_changed()

@export var peak_period_s := 7.0:
	set(value):
		if peak_period_s != value:
			peak_period_s = value
			emit_changed()

@export var wind_speed_m_s := 10.0:
	set(value):
		if wind_speed_m_s != value:
			wind_speed_m_s = value
			emit_changed()

## World-space unit vector pointing downwind.
@export var wind_direction := Vector3.BACK:
	set(value):
		if wind_direction != value:
			wind_direction = value
			emit_changed()

# Keep the serialized SeaState.seed property used by scenes and spectrum callers.
@warning_ignore("shadowed_global_identifier")
@export var seed: int = 42:
	set(value):
		if seed != value:
			seed = value
			emit_changed()
