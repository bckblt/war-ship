@tool
class_name OceanParams
extends Resource

# Single authored source for both shader uniforms and the future CPU query.
@export var wave_directions: PackedVector2Array = PackedVector2Array([Vector2(1,0),Vector2(0.985,0.174),Vector2(0.94,-0.342),Vector2(0.819,0.574),Vector2(0.707,-0.707),Vector2(0.5,0.866),Vector2(0.342,-0.94),Vector2(0,1)])
@export var wavelengths: PackedFloat32Array = PackedFloat32Array([84,56,38,27,19,13,9,6.5])
@export var amplitudes: PackedFloat32Array = PackedFloat32Array([2.10,1.40,0.90,0.60,0.39,0.255,0.165,0.105])
@export var steepness: PackedFloat32Array = PackedFloat32Array([0.90,0.78,0.66,0.54,0.43,0.33,0.24,0.16])
@export var wind_direction := Vector2(1,0)
@export_range(0.0,1.5,0.01) var wind_strength := 0.82
@export_range(0.4,2.0,0.01) var wavelength_scale := 1.0
@export_range(0.25,2.0,0.01) var steepness_scale := 1.0
@export_range(0.0,1.0,0.01) var foam_amount := 0.46
@export_range(0.0,1.0,0.01) var reflection_strength := 0.72
@export_range(0.0,1.0,0.01) var crest_subsurface := 0.22
@export_range(100.0,4000.0,10.0) var far_distance := 1850.0
@export var deep_color := Color(0.035,0.17,0.25)
@export var shallow_color := Color(0.10,0.34,0.40)
@export var horizon_color := Color(0.075,0.20,0.28)
@export var zenith_color := Color(0.30,0.50,0.63)
@export var foam_color := Color(0.72,0.84,0.84)
@export var sun_color := Color(1.0,0.78,0.50)

func get_wave_count() -> int:
	return mini(8, mini(wave_directions.size(), mini(wavelengths.size(), mini(amplitudes.size(), steepness.size()))))

func get_wind_direction_normalized() -> Vector2:
	return Vector2.RIGHT if wind_direction.length_squared() < 0.0001 else wind_direction.normalized()
