extends SailAnimator

const WindSampler := preload("res://ocean_v2/sailing/sail_apparent_wind.gd")
@export var apparent_wind: WindSampler


func _update_cloth() -> void:
	for i in rig.sails.size():
		var sample := apparent_wind.samples[rig.sails[i].id]
		_cloth.update_from_airflow(i, _ship, controller, sample.ship_local_m_s, sample.trim_angle_rad)
