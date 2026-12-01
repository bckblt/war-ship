extends Marker3D

## One hull patch, calibrated about a level design waterline.
@export var reference_volume := 0.0 # m³ of seawater displaced at design trim
@export var waterplane_area := 0.0 # m² of waterplane represented by this patch
@export var waterplane_offset := Vector3.ZERO # marker to waterplane quadrature point, ship-local metres
