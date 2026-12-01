class_name SailDef
extends Resource
## One physical sail of a specific ship asset. All positions are ShipBody-local metres (bow +Z, see ShipAxes).

@export var id := &""
@export var group := &"" ## SailGroupDef id (mast)
@export var cloth_row := -1 ## Row in the rig's baked cloth map; negative disables deformation.
@export var deployed_mesh := &"" ## MeshInstance3D name of the set sail
@export var furled_mesh := &"" ## MeshInstance3D name of the gathered sail
@export var rigging_meshes: PackedStringArray = [] ## rope/pulley meshes moving with this sail
## Skeleton bones that carry only this sail; rotation is applied to exactly these bones (single transform path).
@export var sail_bones: PackedStringArray = []
## Bones weighted by the meshes but shared with other parts (ropes, pulleys); not rotated.
@export var shared_bones: PackedStringArray = []
## Rope/pulley bones that are sheet or clew attachments on this sail; they follow the sail transform so ropes
## stay glued to the sail corners. Other rope bones stay fixed (mast, deck blocks) and stretch the rope meshes.
@export var attachment_bones: PackedStringArray = []
@export var rigging_deployed_only: PackedStringArray = [] ## rigging meshes shown only while the sail is set
@export var rigging_furled_only: PackedStringArray = [] ## rigging meshes shown only while the sail is furled
@export var furl_point := Vector3.ZERO ## centre of the furled bundle; the deployed sail collapses toward it
@export var pivot := Vector3.ZERO ## yard pivot at the mast axis
@export var pivot_axis := Vector3.UP ## trim rotation axis
@export var area := 0.0 ## m^2 deployed, sail-bone triangles only
@export var width := 0.0
@export var height := 0.0
@export var centre_of_effort := Vector3.ZERO
@export var rest_normal := Vector3.BACK ## deployed sheet normal at rest (ship-local)
@export var contamination := 0.0 ## fraction of deployed vertex weight on shared bones


## Rotation about `pivot` in ShipBody space; apply the same transform to every bone in `sail_bones` only.
func trim_transform(angle: float) -> Transform3D:
	var r := Basis(pivot_axis.normalized(), angle)
	return Transform3D(r, pivot - r * pivot)


## Full sail transform in ShipBody space: furl scale (height and depth, not width) toward `furl_point`, then trim
## about the mast axis. The scale is applied first so the result is rotation x scale and stays valid as a bone pose.
func pose_transform(angle: float, furl_scale: float) -> Transform3D:
	var sc := Vector3(1.0, furl_scale, furl_scale)
	var scale_t := Transform3D(Basis.from_scale(sc), furl_point - sc * furl_point)
	return trim_transform(angle) * scale_t
