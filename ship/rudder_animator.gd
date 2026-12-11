class_name RudderAnimator
extends Node
## Rotates the rig's rudder bone (skeleton mode) or direct Node3D (node mode when skeleton_path is empty).

var controller: RudderController
var skeleton: Skeleton3D
var _bone := -1
var _base := Transform3D.IDENTITY
var _rudder_node: Node3D
var _node_base_basis := Basis.IDENTITY
var _axis_skel := Vector3.UP
var _sign := 1.0
var _last := NAN
var pivot_ship := Vector3.ZERO ## measured rudder pivot position, ship-local


func setup(ship: Node3D, ctrl: RudderController, rig: RudderRig) -> bool:
	controller = ctrl
	_sign = rig.angle_sign
	if rig.skeleton_path.is_empty():
		_rudder_node = ship.find_child(rig.rudder_bone, true, false) as Node3D
		if _rudder_node == null:
			return false
		_node_base_basis = _rudder_node.basis
		var to_ship := ship.global_transform.affine_inverse() * _rudder_node.global_transform
		_axis_skel = (to_ship.basis.inverse() * rig.hinge_axis).normalized()
		pivot_ship = to_ship.origin
		return true
	skeleton = ship.get_node_or_null(rig.skeleton_path) as Skeleton3D
	if skeleton == null:
		return false
	_bone = skeleton.find_bone(rig.rudder_bone)
	if _bone < 0:
		return false
	_base = skeleton.get_bone_global_pose(_bone)
	var to_ship := ship.global_transform.affine_inverse() * skeleton.global_transform
	_axis_skel = (to_ship.basis.inverse() * rig.hinge_axis).normalized()
	pivot_ship = to_ship * _base.origin
	return true


func _process(_delta: float) -> void:
	if controller == null or controller.angle_deg == _last:
		return
	if _rudder_node != null:
		_last = controller.angle_deg
		var rot := Basis(_axis_skel, _sign * controller.angle_rad())
		_rudder_node.basis = _node_base_basis * rot
		return
	if _bone < 0:
		return
	_last = controller.angle_deg
	var rot := Basis(_axis_skel, _sign * controller.angle_rad())
	var pose := Transform3D(rot * _base.basis, _base.origin)
	skeleton.set_bone_global_pose_override(_bone, pose, 1.0, true)
