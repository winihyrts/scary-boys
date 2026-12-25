extends Node3D
## Encaixe da arte do Codex. Procura um modelo em
##   res://assets/<pasta>/<id>/<id>.glb   (ou .gltf / .tscn)
## e, se achar, mostra ele no lugar das formas provisórias e toca as animações pelo nome.
## Configuração opcional em res://assets/<pasta>/<id>/config.json:
##   {"escala": 1.0, "rotacao_y": 180, "altura": 0.0}

## Nomes aceitos para cada estado (o primeiro que existir no modelo é usado).
const ALIASES := {
	"parado": ["parado", "idle", "Idle"],
	"andar": ["andar", "walk", "Walk", "run", "Run"],
	"atacar": ["atacar", "attack", "Attack"],
	"rolar": ["rolar", "roll", "Roll", "dodge", "Dodge"],
	"dano": ["dano", "hit", "Hit"],
	"caido": ["caido", "down", "Down", "death", "Death"],
	"tecnica": ["tecnica", "skill", "Skill"],
	"especial": ["especial", "special", "Special", "ultimate"],
	"preparar": ["preparar", "windup", "Windup", "charge"],
	"comer": ["comer", "eat", "Eat"],
}
## Estados que repetem; os outros tocam uma vez e voltam ao estado repetido atual.
const LOOPS := ["parado", "andar", "caido", "preparar", "disfarce", "escudo_prep", "pancada_prep"]
const BLEND := 0.15

var model: Node3D
var anim: AnimationPlayer
var _loop_state := "parado"
var _current := ""

## Caminho do modelo, ou "" se o Codex ainda não entregou.
static func find_path(folder: String, id: String) -> String:
	for ext in ["glb", "gltf", "tscn"]:
		var path := "res://assets/%s/%s/%s.%s" % [folder, id, id, ext]
		if ResourceLoader.exists(path):
			return path
	return ""

func load_for(folder: String, id: String) -> bool:
	var path := find_path(folder, id)
	if path.is_empty():
		return false
	var scene := load(path) as PackedScene
	if scene == null:
		push_warning("Modelo inválido: " + path)
		return false
	model = scene.instantiate() as Node3D
	if model == null:
		push_warning("A cena precisa ter um Node3D na raiz: " + path)
		return false
	var cfg := _read_config("res://assets/%s/%s/config.json" % [folder, id])
	model.scale = Vector3.ONE * float(cfg.get("escala", 1.0))
	# Modelos glTF olham para +Z; no jogo a frente é -Z. Por isso o padrão gira 180°.
	model.rotation_degrees.y = float(cfg.get("rotacao_y", 180.0))
	model.position.y = float(cfg.get("altura", 0.0))
	add_child(model)
	anim = _find_animation_player(model)
	if anim:
		for state in LOOPS:
			var name := _resolve(state)
			if name != "":
				anim.get_animation(name).loop_mode = Animation.LOOP_LINEAR
		anim.animation_finished.connect(_on_finished)
		_play(_loop_state)
	return true

func has_model() -> bool:
	return model != null

## Nó com nome específico dentro do modelo (ex.: "Garras" do Palito).
func part(node_name: String) -> Node3D:
	if model == null:
		return null
	return model.find_child(node_name, true, false) as Node3D

## Estado contínuo: parado, andar, caido, preparar.
func set_loop(state: String) -> void:
	if state == _loop_state:
		return
	_loop_state = state
	if _current == "" or _current in LOOPS:
		_play(state)

## Ação rápida: atacar, rolar, dano, tecnica, especial.
## Micro-pausa no impacto: congela a animação por "time" s (só visual, cada computador faz a sua).
func freeze(time: float) -> void:
	if anim == null:
		return
	anim.speed_scale = 0.0
	get_tree().create_timer(time, true, false, true).timeout.connect(func():
		if is_instance_valid(anim):
			anim.speed_scale = 1.0)

func play_once(state: String) -> void:
	if _resolve(state) != "":
		_play(state)

func has_state(state: String) -> bool:
	return _resolve(state) != ""

## Transparência do modelo. No renderizador Compatibility a propriedade "transparency" não tem efeito,
## então usamos cópias transparentes dos materiais (mantendo cor por vértice e texturas).
var _alpha := 1.0
var _alpha_mats: Array = [] # [MeshInstance3D, superfície (-1 = material_override), original, transparente]

func set_alpha(alpha: float) -> void:
	if model == null or is_equal_approx(alpha, _alpha):
		return
	_alpha = alpha
	if _alpha_mats.is_empty() and alpha < 1.0:
		_prepare_alpha_materials()
	for entry in _alpha_mats:
		var mi: MeshInstance3D = entry[0]
		var surface: int = entry[1]
		var copy: BaseMaterial3D = entry[3]
		copy.albedo_color.a = alpha
		var use: Material = entry[2] if alpha >= 1.0 else copy
		if surface < 0:
			mi.material_override = use
		else:
			mi.set_surface_override_material(surface, null if alpha >= 1.0 else copy)

func _prepare_alpha_materials() -> void:
	var copies := {} # material original -> cópia (peças que dividem material dividem a cópia)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.material_override is BaseMaterial3D:
			var original: BaseMaterial3D = mi.material_override
			_alpha_mats.append([mi, -1, original, _transparent_copy(original, copies)])
		elif mi.mesh:
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i) as BaseMaterial3D
				if mat:
					_alpha_mats.append([mi, i, mat, _transparent_copy(mat, copies)])

static func _transparent_copy(mat: BaseMaterial3D, cache: Dictionary) -> BaseMaterial3D:
	if not cache.has(mat):
		var copy := mat.duplicate() as BaseMaterial3D
		copy.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cache[mat] = copy
	return cache[mat]

func _play(state: String) -> void:
	if anim == null:
		return
	var name := _resolve(state)
	if name == "":
		return
	_current = state
	anim.play(name, BLEND)

func _on_finished(_name: StringName) -> void:
	if _current == "morrer":
		return # fica no último quadro enquanto o corpo afunda
	if not (_current in LOOPS):
		_current = ""
		_play(_loop_state)

func _resolve(state: String) -> String:
	if anim == null:
		return ""
	for name in ALIASES.get(state, [state]):
		if anim.has_animation(name):
			return name
	return ""

static func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null

static func _read_config(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
