extends Node
## Golpes desenhados por código (soco direito/esquerdo, com as duas mãos, marretada, arremesso, espada, lápis, garra).
## Funciona nos modelos com esqueleto (glb) e nos montados por peças (Devorador, Palito).
## Cada golpe é uma lista de quadros [tempo, {membro: Vector3(inclinação, giro, rolagem)}].
## Membros: R/RP = braço/antebraço direito, L/LP = esquerdo (escrito como o direito; é espelhado), T = tronco.

## Medido nos modelos: inclinação -1,25 = braço reto pra frente, -2,9 = pra cima, +0,3 = pra trás;
## giro + = pra dentro (cruza o corpo). Tronco: inclinação + = curva pra frente. Nos modelos por peças o eixo é o contrário (convertido em _quat).
const GOLPES := {
	"soco_d": [[0.0, {}], [0.07, {"R": Vector3(0.3, -0.1, 0), "T": Vector3(0, 0.25, 0)}],
		[0.14, {"R": Vector3(-1.3, 0.2, 0), "RP": Vector3(-0.1, 0, 0), "T": Vector3(0, -0.3, 0)}], [0.26, {"R": Vector3(-1.3, 0.2, 0), "RP": Vector3(-0.1, 0, 0), "T": Vector3(0, -0.3, 0)}], [0.42, {}]],
	"soco_e": [[0.0, {}], [0.07, {"L": Vector3(0.3, -0.1, 0), "T": Vector3(0, -0.25, 0)}],
		[0.14, {"L": Vector3(-1.3, 0.2, 0), "LP": Vector3(-0.1, 0, 0), "T": Vector3(0, 0.3, 0)}], [0.26, {"L": Vector3(-1.3, 0.2, 0), "LP": Vector3(-0.1, 0, 0), "T": Vector3(0, 0.3, 0)}], [0.42, {}]],
	"soco_forte": [[0.0, {}], [0.13, {"R": Vector3(0.7, -0.25, 0), "T": Vector3(-0.05, 0.5, 0)}],
		[0.21, {"R": Vector3(-1.35, 0.15, 0), "T": Vector3(0.18, -0.5, 0)}], [0.36, {"R": Vector3(-1.35, 0.15, 0), "T": Vector3(0.18, -0.5, 0)}], [0.55, {}]],
	"soco_2": [[0.0, {}], [0.09, {"R": Vector3(0.35, -0.1, 0), "L": Vector3(0.35, -0.1, 0), "T": Vector3(-0.1, 0, 0)}],
		[0.17, {"R": Vector3(-1.3, 0.3, 0), "L": Vector3(-1.3, 0.3, 0), "T": Vector3(0.18, 0, 0)}],
		[0.3, {"R": Vector3(-1.3, 0.3, 0), "L": Vector3(-1.3, 0.3, 0), "T": Vector3(0.18, 0, 0)}], [0.48, {}]],
	"marreta_cima": [[0.0, {}], [0.11, {"R": Vector3(-2.9, 0.1, 0), "RP": Vector3(-0.4, 0, 0), "T": Vector3(-0.12, 0, 0)}],
		[0.19, {"R": Vector3(-1.0, 0.15, 0), "RP": Vector3(0.2, 0, 0), "T": Vector3(0.25, 0, 0)}],
		[0.3, {"R": Vector3(-1.0, 0.15, 0), "RP": Vector3(0.2, 0, 0), "T": Vector3(0.25, 0, 0)}], [0.46, {}]],
	"marreta_chao": [[0.0, {}], [0.15, {"R": Vector3(-3.0, 0.15, 0), "RP": Vector3(-0.5, 0, 0), "L": Vector3(-2.6, 0.15, 0), "T": Vector3(-0.22, 0, 0)}],
		[0.24, {"R": Vector3(-0.6, 0.2, 0), "RP": Vector3(0.2, 0, 0), "L": Vector3(-0.55, 0.2, 0), "T": Vector3(0.7, 0, 0)}],
		[0.42, {"R": Vector3(-0.6, 0.2, 0), "RP": Vector3(0.2, 0, 0), "L": Vector3(-0.55, 0.2, 0), "T": Vector3(0.7, 0, 0)}], [0.62, {}]],
	"arremesso_d": [[0.0, {}], [0.1, {"R": Vector3(-2.8, -0.1, 0), "T": Vector3(-0.1, 0.3, 0)}],
		[0.18, {"R": Vector3(-1.3, 0.15, 0), "T": Vector3(0.15, -0.3, 0)}], [0.24, {"R": Vector3(-1.3, 0.15, 0), "T": Vector3(0.15, -0.3, 0)}], [0.4, {}]],
	"arremesso_2": [[0.0, {}], [0.12, {"R": Vector3(-2.8, -0.1, 0), "L": Vector3(-2.8, -0.1, 0), "T": Vector3(-0.15, 0, 0)}],
		[0.2, {"R": Vector3(-1.3, 0.1, 0), "L": Vector3(-1.3, 0.1, 0), "T": Vector3(0.18, 0, 0)}],
		[0.28, {"R": Vector3(-1.3, 0.1, 0), "L": Vector3(-1.3, 0.1, 0), "T": Vector3(0.18, 0, 0)}], [0.46, {}]],
	"espada": [[0.0, {}], [0.08, {"R": Vector3(-1.4, -1.0, 0), "RP": Vector3(2.2, 0, 0), "T": Vector3(0, 0.45, 0)}],
		[0.2, {"R": Vector3(-1.2, 0.9, 0), "RP": Vector3(2.2, 0, 0), "T": Vector3(0, -0.45, 0)}], [0.26, {"R": Vector3(-1.2, 0.9, 0), "RP": Vector3(2.2, 0, 0), "T": Vector3(0, -0.45, 0)}], [0.42, {}]],
	"espada_volta": [[0.0, {}], [0.08, {"R": Vector3(-1.2, 0.9, 0), "RP": Vector3(2.2, 0, 0), "T": Vector3(0, -0.45, 0)}],
		[0.2, {"R": Vector3(-1.4, -1.0, 0), "RP": Vector3(2.2, 0, 0), "T": Vector3(0, 0.45, 0)}], [0.26, {"R": Vector3(-1.4, -1.0, 0), "RP": Vector3(2.2, 0, 0), "T": Vector3(0, 0.45, 0)}], [0.42, {}]],
	"espada_cima": [[0.0, {}], [0.1, {"R": Vector3(-2.9, 0.1, 0), "RP": Vector3(2.2, 0, 0), "T": Vector3(-0.12, 0, 0)}],
		[0.2, {"R": Vector3(-0.7, 0.15, 0), "RP": Vector3(2.2, 0, 0), "T": Vector3(0.25, 0, 0)}], [0.3, {"R": Vector3(-0.7, 0.15, 0), "RP": Vector3(2.2, 0, 0), "T": Vector3(0.25, 0, 0)}], [0.46, {}]],
	"lapis": [[0.0, {}], [0.06, {"R": Vector3(-1.1, -0.45, 0), "RP": Vector3(1.1, 0, 0)}], [0.12, {"R": Vector3(-1.25, 0.45, 0), "RP": Vector3(1.7, 0, 0)}],
		[0.18, {"R": Vector3(-1.0, -0.4, 0), "RP": Vector3(1.1, 0, 0)}], [0.24, {"R": Vector3(-1.25, 0.4, 0), "RP": Vector3(1.7, 0, 0)}],
		[0.3, {"R": Vector3(-1.3, 0.1, 0), "RP": Vector3(1.4, 0, 0)}], [0.44, {}]],
	"garra": [[0.0, {}], [0.08, {"R": Vector3(-2.5, -0.4, 0), "T": Vector3(-0.1, 0.35, 0)}],
		[0.18, {"R": Vector3(-0.5, 0.5, 0), "T": Vector3(0.2, -0.35, 0)}], [0.26, {"R": Vector3(-0.5, 0.5, 0), "T": Vector3(0.2, -0.35, 0)}], [0.42, {}]],
}

## Golpe de cada personagem no 1º, 2º e 3º ataque da sequência.
const SEQUENCIA := {
	"devorador": ["soco_d", "soco_d", "soco_forte"],
	"joelho": ["soco_d", "soco_e"],
	"tatame": ["soco_d", "soco_e", "soco_2"],
	"ceo": ["marreta_cima", "marreta_cima", "marreta_chao"],
	"elimar": ["arremesso_d", "arremesso_d", "arremesso_2"],
	"eclipse": ["espada", "espada_volta", "espada_cima"],
	"prompt": ["lapis", "lapis", "lapis"],
	"palito": ["garra", "garra", "garra"],
}

static func move_for(character_id: String, n: int) -> String:
	var seq: Array = SEQUENCIA.get(character_id, [])
	if seq.is_empty():
		return ""
	return seq[(maxi(n, 1) - 1) % seq.size()]

var pose := {} # membro → Quaternion (pose do golpe neste quadro)
var weight := 0.0
var speed := 1.0 # Joelho: golpes mais lentos
var _skel: Skeleton3D
var _bones := {}
var _nodes := {} # modelos por peças: membro → Node3D
var _rest := {}
var _written := {}
var _base := {}
var _move := ""
var _t := 0.0
var _hold := -1.0 # (fotos) congela o golpe neste tempo
var debug_pose := {} # (calibração) membro → Vector3, aplicado direto
var trocar_lados := false # Devorador: a peça "BracoD" do modelo fica do lado esquerdo dele

func setup(model: Node) -> void:
	process_priority = 100 # depois do AnimationPlayer
	var skels: Array = model.find_children("*", "Skeleton3D", true, false)
	if not skels.is_empty():
		_skel = skels[0]
		for pair in [["R", "BracoR"], ["RP", "PulsoR"], ["L", "BracoL"], ["LP", "PulsoL"], ["T", "Peito"]]:
			_bones[pair[0]] = _skel.find_bone(pair[1])
		var mod := preload("res://scripts/golpe_mod.gd").new()
		mod.anim = self
		_skel.add_child(mod)
		return
	var bd: Node = model.find_child("BracoE" if trocar_lados else "BracoD", true, false)
	var be: Node = model.find_child("BracoD" if trocar_lados else "BracoE", true, false)
	_nodes = {"R": bd, "L": be, "RP": bd.get_node_or_null("Cotovelo") if bd else null,
		"LP": be.get_node_or_null("Cotovelo") if be else null, "T": model.find_child("Tronco", true, false)}
	for k in _nodes.keys():
		if _nodes[k] == null:
			_nodes.erase(k)
		else:
			_rest[k] = (_nodes[k] as Node3D).quaternion
	# a animação do modelo escreve nos braços todo quadro: aplico o golpe logo depois dela
	var aps: Array = model.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		(aps[0] as AnimationMixer).mixer_applied.connect(_apply_nodes)

func bone_of(limb: String) -> int:
	return int(_bones.get(limb, -1))

func play(move: String) -> void:
	if not GOLPES.has(move):
		return
	_move = move
	_t = 0.0

func hold(move: String, t: float) -> void:
	_move = move
	_hold = t

func _quat(v: Vector3, left: bool, limb := "") -> Quaternion:
	if trocar_lados and limb != "T":
		left = not left
	if left:
		v = Vector3(v.x, -v.y, -v.z)
	if _skel == null: # modelo por peças: eixo virado (medido: 0,95 = braço reto pra frente)
		v = Vector3(-v.x - (0.3 if limb in ["R", "L"] else 0.0), -v.y, -v.z)
	return Quaternion(Vector3.BACK, v.z) * Quaternion(Vector3.UP, v.y) * Quaternion(Vector3.RIGHT, v.x)

func _process(delta: float) -> void:
	if not debug_pose.is_empty():
		pose = {}
		for limb: String in debug_pose:
			pose[limb] = _quat(debug_pose[limb], limb.begins_with("L"), limb)
		weight = 1.0
		_apply_nodes()
		return
	var keys: Array = GOLPES.get(_move, [])
	if keys.is_empty():
		weight = 0.0
		_apply_nodes()
		return
	_t = _hold if _hold >= 0.0 else _t + delta * speed
	var end: float = keys[-1][0]
	if _t >= end:
		_move = ""
		pose = {}
		weight = 0.0
		_apply_nodes()
		return
	var i := 0
	while i < keys.size() - 2 and _t > keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var k: float = clampf((_t - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	pose = {}
	for limb: String in ["R", "RP", "L", "LP", "T"]:
		var left: bool = limb.begins_with("L")
		var qa := _quat(a[1].get(limb, Vector3.ZERO), left, limb)
		var qb := _quat(b[1].get(limb, Vector3.ZERO), left, limb)
		if a[1].has(limb) or b[1].has(limb):
			pose[limb] = qa.slerp(qb, k)
	weight = 1.0
	_apply_nodes()

## Modelos por peças: a animação do modelo pode não mexer no braço, então guardo a pose "de base" e devolvo no fim.
func _apply_nodes() -> void:
	for limb in _nodes:
		var n: Node3D = _nodes[limb]
		if not is_instance_valid(n):
			continue
		var cur := n.quaternion
		if not _written.has(limb) or not cur.is_equal_approx(_written[limb]):
			_base[limb] = cur # a animação escreveu neste quadro (ou é a primeira vez)
		var base: Quaternion = _base.get(limb, _rest[limb])
		var out := base
		if weight > 0.0 and pose.has(limb):
			out = (_rest[limb] * pose[limb])
		n.quaternion = out
		_written[limb] = out
