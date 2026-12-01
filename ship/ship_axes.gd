class_name ShipAxes
extends RefCounted
## Shared ship-local convention (verified from transformed bowsprit/rudder bones): bow +Z, stern -Z, starboard -X, up +Y.

const FORWARD := Vector3(0, 0, 1)
const STARBOARD := Vector3(-1, 0, 0)
const UP := Vector3(0, 1, 0)


static func forward_of(t: Transform3D) -> Vector3:
	return (t.basis * FORWARD).normalized()
