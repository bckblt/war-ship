class_name RudderAnimator
extends Node
## Rotates the rig's rudder bone about its own origin. The override is the imported pose pre-rotated once
## (R * base), so skinning applies a single extra transform; skins and assets are untouched.

var controller: RudderController
var skeleton: Skeleton3D
var _bone := -1
var _base := Transform3D.IDENTITY
var _axis_skel := Vector3.UP
var _sign := 1.0
var _last := NAN
var pivot_ship := Vector3.ZERO ## measured rudder bone position, ship-local


func setup(ship: Node3D, ctrl: RudderController, rig: RudderRig) -> bool:
	controller = ctrl
	skeleton = ship.get_node_or_null(rig.skeleton_path) as Skeleton3D
	if skeleton == null:
		return false
	_bone = skeleton.find_bone(rig.rudder_bone)
	if _bone < 0:
		return false
	_base = skeleton.get_bone_global_pose(_bone)
	var to_ship := ship.global_transform.affine_inverse() * skeleton.global_transform
	_axis_skel = (to_ship.basis.inverse() * rig.hinge_axis).normalized()
	_sign = rig.angle_sign
	pivot_ship = to_ship * _base.origin
	return true


func _process(_delta: float) -> void:
	if _bone < 0 or controller.angle_deg == _last:
		return
	_last = controller.angle_deg
	var rot := Basis(_axis_skel, _sign * controller.angle_rad())
	var pose := Transform3D(rot * _base.basis, _base.origin)
	skeleton.set_bone_global_pose_override(_bone, pose, 1.0, true)
