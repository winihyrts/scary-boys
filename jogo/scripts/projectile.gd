extends Node3D
## Flecha. Todos simulam o voo; só o anfitrião decide se acertou.

const SPEED := 13.0
const LIFETIME := 3.0
const HIT_RADIUS := 0.6

var world: Node3D
var dir := Vector3.FORWARD
var damage := 2.0
var kind := "flecha" # flecha | teia | gelo | sombra
var speed := SPEED
var _life := LIFETIME
var _hit_radius := HIT_RADIUS
var _dojo := false

## Projéteis redondos: teia (Matriarca), gelo (Golem/Gigante), sombra (Cultista/Eco). lento = segundos de lentidão.
const BALLS := {
	"teia": {"speed": 10.0, "r": 0.22, "hit": 0.6, "lento": 2.5, "cor": Color(0.88, 0.95, 0.85), "brilho": Color(0.55, 0.7, 0.5)},
	"gelo": {"speed": 9.0, "r": 0.45, "hit": 0.9, "lento": 2.0, "cor": Color(0.75, 0.9, 1.0), "brilho": Color(0.4, 0.7, 1.0)},
	"sombra": {"speed": 8.5, "r": 0.28, "hit": 0.65, "lento": 0.0, "cor": Color(0.5, 0.2, 0.75), "brilho": Color(0.75, 0.3, 1.0)},
	"prato": {"speed": 9.0, "r": 0.3, "hit": 0.7, "lento": 0.0, "cor": Color(0.97, 0.95, 0.9), "brilho": Color(0.5, 0.45, 0.4)},
}
## Flechas especiais: veneno (Atirador de Precisão) = mais rápida e envenena.
const ARROWS := {
	"veneno": {"speed": 17.0, "veneno": 3, "cor": Color(0.55, 0.95, 0.25)},
}

func setup(w: Node3D, data: Dictionary) -> void:
	world = w
	position = data["p"]
	dir = data["d"]
	damage = data["dmg"]
	kind = data.get("t", "flecha")
	var mesh := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	if BALLS.has(kind):
		var info: Dictionary = BALLS[kind]
		speed = info["speed"]
		_hit_radius = info["hit"]
		var ball := SphereMesh.new()
		ball.radius = info["r"]
		ball.height = info["r"] * 2.0
		mat.albedo_color = info["cor"]
		mat.emission = info["brilho"]
		ball.material = mat
		mesh.mesh = ball
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.06, 0.06, 0.7)
		mat.albedo_color = Color(0.9, 0.85, 0.7)
		mat.emission = Color(0.5, 0.45, 0.3)
		if ARROWS.has(kind):
			speed = ARROWS[kind]["speed"]
			mat.albedo_color = ARROWS[kind]["cor"]
			mat.emission = ARROWS[kind]["cor"]
		box.material = mat
		mesh.mesh = box
	add_child(mesh)
	Fx.preso("brilho", self, mat.albedo_color.lightened(0.2), 0.55, 30.0) # rastro
	# Arte do Codex: res://assets/itens/<flecha|teia>/<...>.glb (ponta para +Z, como todo glTF)
	var slot := preload("res://scripts/model_slot.gd").new()
	add_child(slot)
	if slot.load_for("itens", kind):
		mesh.visible = false
	rotation.y = atan2(-dir.x, -dir.z)
	Som.play({"flecha": "flecha", "gelo": "gelo", "sombra": "teleporte", "teia": "ninho_cria", "prato": "prato_voa", "veneno": "flecha"}.get(kind, ""), position, 0.6)

func _physics_process(delta: float) -> void:
	var step := dir * speed * delta
	if multiplayer.is_server():
		_life -= delta
		if _life <= 0:
			queue_free()
			return
		var w := get_tree().get_first_node_in_group("world_root")
		if w and not _dojo and w.in_zone("dojo", position):
			_dojo = true
			damage *= 0.5 # Dojo Sagrado: projétil perde metade da força
		if w and (w.in_zone("barreira", position) or w.in_zone("parede", position)):
			Net.call_all(w, "fx_named", ["barreira_quebra", position, 0.6, Color(0.7, 0.9, 1, 0.9), 0.25])
			queue_free()
			return
		var query := PhysicsRayQueryParameters3D.create(position, position + step, 1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			queue_free()
			return
		for p in get_tree().get_nodes_in_group("players"):
			if p.downed or p.invisible or p.rolling:
				continue
			var center: Vector3 = p.position + Vector3(0, 1.0, 0)
			if center.distance_to(position) <= _hit_radius + 0.3:
				Net.call_peer(p, p.peer_id, "take_damage", [damage, position - dir])
				if BALLS.has(kind) and BALLS[kind]["lento"] > 0:
					Net.call_peer(p, p.peer_id, "apply_slow", [BALLS[kind]["lento"]])
				if ARROWS.has(kind) and ARROWS[kind].get("veneno", 0) > 0:
					Net.call_peer(p, p.peer_id, "apply_poison", [ARROWS[kind]["veneno"]])
				queue_free()
				return
		for a in get_tree().get_nodes_in_group("allies"):
			if a.targetable() and (a.position + Vector3(0, 1.0, 0)).distance_to(position) <= _hit_radius + 0.3:
				a.take_damage_host(damage)
				queue_free()
				return
	position += step
