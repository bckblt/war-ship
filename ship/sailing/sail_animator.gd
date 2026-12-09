class_name SailAnimator
extends Node
## Drives sail bones from SailController state. Asset-independent: everything comes from SailRig/SailDef.
## Every moving bone (sail bones + rope attachment bones) gets the single global pose T_sail. Imported bone bases carry
## rig scale and shear, so a vertical furl scale cannot be baked into TRS bone poses; instead each affected mesh gets a
## per-instance Skin copy whose bind poses for moving bones absorb the imported pose (bind' = base * bind). Skinning then
## yields T_sail * imported skinning exactly once; original assets and shared Skin resources are not modified.
## Rotation is about the mast axis; furling scales vertically about the yard pivot. Fixed rope bones stay put, so rope
## meshes stretch between fixed endpoints and moving attachments.

@export var min_furl_scale := 0.02 ## deployed sail never collapses below this height fraction before swapping to the furled mesh
@export var furled_threshold := 0.001 ## deployment at or below this shows the furled mesh

var _cloth := preload("res://ship/sailing/sail_cloth.gd").new()
var _ship: BaseShip
var controller: SailController
var rig: SailRig
var skeleton: Skeleton3D
var _to_ship := Transform3D.IDENTITY ## skeleton space -> ship space
var _base := {} ## bone index -> imported pose in skeleton space, captured before any override
var _bones: Array = [] ## per sail: PackedInt32Array of bone indices, ascending
var _meshes: Array = [] ## per sail: Dictionary of MeshInstance3D arrays {deployed, furled, rig_dep, rig_fur}
var _last_angle := PackedFloat32Array()
var _last_deploy := PackedFloat32Array()


func setup(ship: Node3D, ctrl: SailController) -> bool:
	_ship = ship as BaseShip
	controller = ctrl
	rig = ctrl.rig
	skeleton = ship.get_node_or_null(rig.skeleton_path) as Skeleton3D
	if skeleton == null:
		set_process(false)
		return false
	_to_ship = ship.global_transform.affine_inverse() * skeleton.global_transform
	for s in rig.sails:
		var idx: Array[int] = []
		for n in s.sail_bones:
			_add_bone(idx, n)
		for n in s.attachment_bones:
			_add_bone(idx, n)
		idx.sort()
		_bones.append(PackedInt32Array(idx))
		var m := {
			"deployed": _find_meshes([s.deployed_mesh]),
			"furled": _find_meshes([s.furled_mesh]),
			"rig_dep": _find_meshes(s.rigging_deployed_only),
			"rig_fur": _find_meshes(s.rigging_furled_only),
		}
		for sheet in m["deployed"]:
			_cloth.bind_sheet(_meshes.size(), sheet, rig)
		_meshes.append(m)
		var all_names: Array = [s.deployed_mesh, s.furled_mesh]
		all_names.append_array(s.rigging_meshes)
		for mi in _find_meshes(all_names):
			_retarget_skin(mi, idx)
	_last_angle.resize(rig.sails.size())
	_last_deploy.resize(rig.sails.size())
	_last_angle.fill(NAN)
	_last_deploy.fill(NAN)
	apply()
	return true


func _add_bone(idx: Array[int], bone_name: String) -> void:
	var i := skeleton.find_bone(bone_name)
	if i >= 0 and not idx.has(i):
		idx.append(i)
		_base[i] = skeleton.get_bone_global_pose(i)


func _retarget_skin(mi: MeshInstance3D, moving: Array[int]) -> void:
	if mi.skin == null:
		return
	var skin: Skin = mi.skin.duplicate()
	for k in skin.get_bind_count():
		var b := skeleton.find_bone(skin.get_bind_name(k))
		if moving.has(b):
			skin.set_bind_pose(k, _base[b] * skin.get_bind_pose(k))
	mi.skin = skin


func _find_meshes(names: Array) -> Array:
	var out := []
	for n in names:
		var m := skeleton.get_node_or_null(NodePath(String(n))) as MeshInstance3D
		if m != null:
			out.append(m)
	return out


func furl_scale(deployment: float) -> float:
	return 1.0 if deployment <= furled_threshold else maxf(deployment, min_furl_scale)


## Applies the controller's instantaneous state; only changed sails are touched.
func apply() -> void:
	for i in rig.sails.size():
		var a := controller.angles[i]
		var d := controller.deployment[i]
		if a == _last_angle[i] and d == _last_deploy[i]:
			continue
		_last_angle[i] = a
		_last_deploy[i] = d
		_apply_sail(i, a, d)


func _apply_sail(i: int, angle: float, deployment: float) -> void:
	var s: SailDef = rig.sails[i]
	var t_ship := s.pose_transform(angle, furl_scale(deployment))
	var t_skel := _to_ship.affine_inverse() * t_ship * _to_ship
	for b in _bones[i]:
		skeleton.set_bone_global_pose_override(b, t_skel, 1.0, true)
	var set_now := deployment > furled_threshold
	var m: Dictionary = _meshes[i]
	for mi in m["deployed"]:
		mi.visible = set_now
		if not set_now and s.cloth_row >= 0:
			mi.set_instance_shader_parameter("cloth_load", Vector2.ZERO)
	for mi in m["furled"]:
		mi.visible = not set_now
	for mi in m["rig_dep"]:
		mi.visible = set_now
	for mi in m["rig_fur"]:
		mi.visible = not set_now


func _process(_delta: float) -> void:
	apply()
	_update_cloth()


func _update_cloth() -> void:
	if _ship != null:
		_cloth.update(_ship, controller)
