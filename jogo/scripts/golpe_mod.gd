extends SkeletonModifier3D
## Aplica nos ossos a pose de golpe calculada por golpe_anim.gd (depois da animação do modelo).

var anim: Node # golpe_anim.gd

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or anim == null or not is_instance_valid(anim):
		return
	for limb in anim.pose:
		var bone: int = anim.bone_of(limb)
		if bone < 0:
			continue
		sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(sk.get_bone_rest(bone).basis.get_rotation_quaternion() * anim.pose[limb], anim.weight))
