class_name WakeField
extends Node
## Shared world-space wake buffer. Emitters (ShipWake) own fixed-size rings of points; this node packs
## them into one shader uniform array. Everything is CPU-side, with no textures or readbacks.

const MAX_POINTS := 192 # must match wake_points[] in g_wave.gdshader

@export var enabled := true
@export_range(0.0, 2.0, 0.05) var intensity := 1.0

var material: ShaderMaterial
var _emitters: Array[ShipWake] = []
var _packed := PackedVector4Array()
var _last_count := -1


func _ready() -> void:
	_packed.resize(MAX_POINTS)


func register(emitter: ShipWake) -> void:
	if not _emitters.has(emitter):
		_emitters.append(emitter)


func unregister(emitter: ShipWake) -> void:
	_emitters.erase(emitter)


func _process(_delta: float) -> void:
	if material == null:
		return
	var count := 0
	if enabled and intensity > 0.0:
		var now := Time.get_ticks_msec() * 0.001
		for e in _emitters:
			if not is_instance_valid(e):
				continue
			count = e.write_points(_packed, count, MAX_POINTS, now, intensity)
	if count == 0 and _last_count == 0:
		return
	_last_count = count
	if count > 0:
		material.set_shader_parameter("wake_points", _packed)
	material.set_shader_parameter("wake_count", count)
