@tool
class_name WaveData
extends Resource

@export var angle: float:
    set(value):
        angle = value
        emit_changed()
@export var amplitude: float:
    set(value):
        amplitude = value
        emit_changed()
# Cached phase speed shared by CPU queries and both shader uniform arrays.
# The existing positive time term makes crests travel opposite the direction vector.
var speed: float = sqrt(9.8 / TAU)

@export var wavelength: float = 1.0:
    set(value):
        wavelength = maxf(value, 0.001)
        var k := TAU / wavelength
        var omega := sqrt(9.8 * k)
        speed = omega / k
        emit_changed()
@export var steepness: float:
   set(value):
        steepness = value
        emit_changed()
