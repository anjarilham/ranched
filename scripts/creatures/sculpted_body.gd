class_name SculptedBody
extends Skeleton3D
## A baked creature body. The rig moves plain nodes, as it always has (head,
## tail, legs); this copies them to the bones and adds what those imply: knees
## that bend as a foot lifts and a tail tip that trails. CreatureFace moves the face.

const FOLDER := "res://models/creatures/"

## Bone name to the node that leads it.
var joints := {}

var _rig: CreatureRig
var _bones: Array = []
var _was: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _bend: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _clock := 0.0
var _legs: Array[Node3D] = []
var _height := 0.0
var _flop := 0.0
var _sway := 0.0


static func exists(kind: String) -> bool:
	return ResourceLoader.exists(FOLDER + kind + ".res")


func build(rig: CreatureRig, kind: String, bones: Array, mats: RanchMaterials) -> void:
	_rig = rig
	_bones = bones
	rig.body_root.add_child(self)
	for i in range(bones.size()):
		var b: Array = bones[i]
		var parent: int = b[1]
		var from: Vector3 = b[2] - (bones[parent][2] if parent >= 0 else Vector3.ZERO)
		add_bone(b[0])
		if parent >= 0:
			set_bone_parent(i, parent)
		set_bone_rest(i, Transform3D(Basis.IDENTITY, from))
		var joint := Node3D.new()
		joint.position = from
		(joints[bones[parent][0]] if parent >= 0 else rig.body_root).add_child(joint)
		joints[b[0]] = joint
	reset_bone_poses()
	var skin_mesh := MeshInstance3D.new()
	skin_mesh.mesh = load(FOLDER + kind + ".res")
	skin_mesh.material_override = mats.beast()
	add_child(skin_mesh)
	skin_mesh.skin = create_skin_from_rest_transforms()
	skin_mesh.skeleton = NodePath("..")
	_clock = float(hash(rig.monster_id) % 50) * 0.1
	rig.head_node = joints["head"]
	rig.tail_node = joints["tail"]
	# In this order the walk moves opposite corners together.
	for l in ["leg_fl", "leg_fr", "leg_br", "leg_bl"]:
		rig.legs.append(joints[l])
	_legs = rig.legs
	rig.add_face(joints, 1.0)
	# After the rig, the fight poses and the face have had their say.
	process_priority = 10


func _process(delta: float) -> void:
	_clock += delta
	joints["tail_tip"].rotation.y = joints["tail"].rotation.y * 0.8 + sin(_clock * 2.0 - 0.9) * 0.10
	# Ears and lanterns lag behind what carries them.
	var rise := (_rig.body_root.position.y - _height) / maxf(delta, 0.001)
	_height = _rig.body_root.position.y
	_flop = lerpf(_flop, clampf(rise * 0.10, -0.5, 0.5), minf(1.0, delta * 12.0))
	for side in ["l", "r"]:
		if joints.has("ear_" + side):
			joints["ear_" + side].rotation.z += _flop * (1.0 if side == "l" else -1.0)
	if joints.has("lantern"):
		_sway = lerpf(_sway, joints["tail"].rotation.y, minf(1.0, delta * 4.0))
		joints["lantern"].rotation = Vector3(sin(_clock * 1.7) * 0.08 - _flop * 0.5, 0, _sway * -0.9)
	for i in range(4):
		# A foot coming forward is lifted, so its knee folds.
		var now := _legs[i].rotation.x
		var coming := clampf((_was[i] - now) / maxf(delta, 0.001) * 0.16, 0.0, 0.85)
		_was[i] = now
		_bend[i] = lerpf(_bend[i], coming, minf(1.0, delta * 16.0))
		var fold := _bend[i]
		if _rig.has_arms and i < 2:
			# Elbows fold the other way, and stay bent while the fists are up.
			fold = -fold - clampf(-now - 0.6, 0.0, 1.2) * 0.55
		joints["shin_" + ["fl", "fr", "br", "bl"][i]].rotation.x = fold
	for i in range(_bones.size()):
		var joint: Node3D = joints[_bones[i][0]]
		set_bone_pose_rotation(i, joint.quaternion)
		set_bone_pose_position(i, joint.position)
		set_bone_pose_scale(i, joint.scale)
