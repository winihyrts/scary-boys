extends SkeletonModifier3D
## Pose do Mister falando no alto-falante: o braço direito sobe e leva o megafone até a boca.
## Roda depois da animação (por cima dela); o "influence" do modificador faz a transição.

var braco := Quaternion.IDENTITY
var pulso := Quaternion.IDENTITY
var _ib := -1
var _ip := -1

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _ib < 0:
		_ib = sk.find_bone("BracoR")
		_ip = sk.find_bone("PulsoR")
	if _ib >= 0:
		sk.set_bone_pose_rotation(_ib, sk.get_bone_rest(_ib).basis.get_rotation_quaternion() * braco)
	if _ip >= 0:
		sk.set_bone_pose_rotation(_ip, sk.get_bone_rest(_ip).basis.get_rotation_quaternion() * pulso)
