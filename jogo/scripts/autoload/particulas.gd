extends Node
## Partículas leves do jogo (autoload "Fx").
## Cada tipo tem um punhado de emissores CPUParticles3D reaproveitados (pool): soltar uma partícula
## não cria nó nenhum, só reposiciona um emissor livre e reinicia. Assim dá pra ter efeito em tudo
## sem travar: tem limite de emissões por quadro e de emissores por tipo.
## Tudo roda só no visual (cada computador faz os seus); no modo headless (testes, servidor) não faz nada.

const POOL := 10 # emissores por tipo
const MAX_POR_QUADRO := 14 # emissões por quadro, no máximo

## Tipos: quantidade, vida (s), tamanho do bloco, velocidade [min, max], gravidade, espalhamento (graus),
## direção, amortecimento, cresce (escala no fim), brilho (sem sombra), alongado (alinha com a velocidade).
const TIPOS := {
	"poeira": {"n": 10, "vida": 0.65, "tam": Vector3(0.2, 0.2, 0.2), "vel": [1.2, 2.6], "grav": -1.5, "esp": 75.0, "dir": Vector3.UP, "amort": 3.0, "cresce": 1.6, "cor": Color(0.78, 0.7, 0.58, 0.75), "raio": 0.35},
	"passo": {"n": 4, "vida": 0.45, "tam": Vector3(0.13, 0.13, 0.13), "vel": [0.6, 1.3], "grav": -1.0, "esp": 70.0, "dir": Vector3.UP, "amort": 3.0, "cresce": 1.4, "cor": Color(0.75, 0.68, 0.56, 0.6), "raio": 0.2},
	"ar": {"n": 9, "vida": 0.32, "tam": Vector3(0.05, 0.55, 0.05), "vel": [5.0, 8.0], "grav": 0.0, "esp": 14.0, "dir": Vector3.BACK, "amort": 10.0, "cresce": 0.4, "cor": Color(0.95, 0.98, 1.0, 0.55), "brilho": true, "alongado": true, "raio": 0.45},
	"faisca": {"n": 12, "vida": 0.34, "tam": Vector3(0.09, 0.09, 0.09), "vel": [3.5, 7.5], "grav": 9.0, "esp": 180.0, "dir": Vector3.UP, "amort": 2.0, "cresce": 0.3, "cor": Color(1, 0.9, 0.5), "brilho": true, "alongado": true, "raio": 0.15},
	"migalhas": {"n": 16, "vida": 0.95, "tam": Vector3(0.2, 0.2, 0.2), "vel": [2.5, 6.0], "grav": 15.0, "esp": 60.0, "dir": Vector3.UP, "amort": 0.5, "cresce": 0.5, "cor": Color(1, 1, 1), "raio": 0.4},
	"fumaca": {"n": 9, "vida": 1.1, "tam": Vector3(0.45, 0.45, 0.45), "vel": [0.6, 1.6], "grav": -1.2, "esp": 50.0, "dir": Vector3.UP, "amort": 1.5, "cresce": 2.2, "cor": Color(0.5, 0.48, 0.5, 0.55), "raio": 0.6},
	"brilho": {"n": 14, "vida": 0.95, "tam": Vector3(0.1, 0.1, 0.1), "vel": [1.0, 3.0], "grav": -2.5, "esp": 60.0, "dir": Vector3.UP, "amort": 1.5, "cresce": 0.2, "cor": Color(1, 0.9, 0.4), "brilho": true, "raio": 0.6},
	"cura": {"n": 12, "vida": 1.0, "tam": Vector3(0.14, 0.14, 0.14), "vel": [0.8, 2.0], "grav": -2.0, "esp": 25.0, "dir": Vector3.UP, "amort": 0.8, "cresce": 0.3, "cor": Color(0.45, 1, 0.5, 0.9), "brilho": true, "raio": 0.7},
	"pedras": {"n": 16, "vida": 0.9, "tam": Vector3(0.26, 0.26, 0.26), "vel": [3.0, 7.0], "grav": 18.0, "esp": 50.0, "dir": Vector3.UP, "amort": 0.3, "cresce": 0.6, "cor": Color(0.55, 0.47, 0.38), "raio": 1.0},
	"magia": {"n": 20, "vida": 0.55, "tam": Vector3(0.12, 0.12, 0.12), "vel": [3.0, 5.0], "grav": -1.0, "esp": 90.0, "dir": Vector3.UP, "amort": 4.0, "cresce": 0.2, "cor": Color(1, 1, 1), "brilho": true, "anel": true, "raio": 0.5},
	"agua": {"n": 14, "vida": 0.7, "tam": Vector3(0.12, 0.12, 0.12), "vel": [2.5, 5.0], "grav": 14.0, "esp": 35.0, "dir": Vector3.UP, "amort": 0.5, "cresce": 0.5, "cor": Color(0.6, 0.85, 1, 0.8), "brilho": true, "raio": 0.4},
	"brasa": {"n": 8, "vida": 1.2, "tam": Vector3(0.07, 0.07, 0.07), "vel": [0.8, 1.8], "grav": -0.6, "esp": 22.0, "dir": Vector3.UP, "amort": 0.4, "cresce": 0.2, "cor": Color(1, 0.6, 0.2), "brilho": true, "raio": 0.25},
	"estrelas": {"n": 8, "vida": 1.1, "tam": Vector3(0.12, 0.12, 0.12), "vel": [0.4, 0.9], "grav": 0.0, "esp": 180.0, "dir": Vector3.UP, "amort": 0.5, "cresce": 0.2, "cor": Color(1, 0.95, 0.5), "brilho": true, "raio": 0.4},
}

var ligado := true
var _pool := {} # tipo -> Array[CPUParticles3D]
var _prox := {} # tipo -> índice do próximo emissor
var _neste_quadro := 0
var _quadro := -1
var _malhas := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ligado = DisplayServer.get_name() != "headless"

## Solta um efeito em pos. cor: Color(0,0,0,0) usa a cor do tipo. dir: para onde as partículas vão.
func burst(tipo: String, pos: Vector3, cor := Color(0, 0, 0, 0), escala := 1.0, dir := Vector3.ZERO) -> void:
	if not ligado or not TIPOS.has(tipo):
		return
	var f := Engine.get_process_frames()
	if f != _quadro:
		_quadro = f
		_neste_quadro = 0
	if _neste_quadro >= MAX_POR_QUADRO:
		return
	if not _perto_da_camera(pos):
		return
	_neste_quadro += 1
	var e := _emissor(tipo)
	var t: Dictionary = TIPOS[tipo]
	e.emitting = false
	e.global_position = pos
	e.color = cor if cor.a > 0.0 else t["cor"]
	if cor.a > 0.0 and t["cor"].a < 1.0:
		e.color.a = min(cor.a, t["cor"].a)
	e.scale_amount_min = 0.7 * escala
	e.scale_amount_max = 1.2 * escala
	e.emission_sphere_radius = float(t["raio"]) * escala
	e.emission_ring_radius = float(t["raio"]) * escala
	e.emission_ring_inner_radius = float(t["raio"]) * escala * 0.8
	e.initial_velocity_min = float(t["vel"][0]) * sqrt(escala)
	e.initial_velocity_max = float(t["vel"][1]) * sqrt(escala)
	e.direction = dir.normalized() if dir != Vector3.ZERO else t["dir"]
	e.restart()

## Emissor contínuo preso num nó (brasa da fogueira, rastro de projétil, brilho de item no chão).
func preso(tipo: String, pai: Node3D, cor := Color(0, 0, 0, 0), escala := 1.0, por_segundo := 10.0, offset := Vector3.ZERO) -> CPUParticles3D:
	if not ligado or not TIPOS.has(tipo) or not is_instance_valid(pai):
		return null
	var e := _novo(tipo)
	var t: Dictionary = TIPOS[tipo]
	e.one_shot = false
	e.explosiveness = 0.0
	e.amount = maxi(2, int(por_segundo * float(t["vida"])))
	e.color = cor if cor.a > 0.0 else t["cor"]
	e.scale_amount_min = 0.7 * escala
	e.scale_amount_max = 1.2 * escala
	e.position = offset
	pai.add_child(e)
	if e.is_inside_tree():
		e.emitting = true
	else: # item/projétil ainda montando fora da árvore: liga quando entrar
		e.tree_entered.connect(func(): e.emitting = true, CONNECT_ONE_SHOT)
	return e

func _perto_da_camera(pos: Vector3) -> bool:
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	if cam == null:
		return true
	var alvo: Vector3 = cam.global_position - Vector3(0, 17, 11)
	return Vector2(pos.x - alvo.x, pos.z - alvo.z).length() < 40.0

func _emissor(tipo: String) -> CPUParticles3D:
	if not _pool.has(tipo):
		_pool[tipo] = []
		_prox[tipo] = 0
	var lista: Array = _pool[tipo]
	# limpa emissores que sumiram (troca de cena)
	for i in range(lista.size() - 1, -1, -1):
		if not is_instance_valid(lista[i]):
			lista.remove_at(i)
	for e in lista:
		if not e.emitting:
			return e
	if lista.size() < POOL:
		var novo := _novo(tipo)
		add_child(novo)
		lista.append(novo)
		return novo
	var idx: int = int(_prox[tipo]) % lista.size()
	_prox[tipo] = idx + 1
	return lista[idx]

func _malha(tipo: String) -> Mesh:
	if _malhas.has(tipo):
		return _malhas[tipo]
	var t: Dictionary = TIPOS[tipo]
	var m := BoxMesh.new()
	m.size = t["tam"]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if t.get("brilho", false) else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if t.get("brilho", false):
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material = mat
	_malhas[tipo] = m
	return m

func _novo(tipo: String) -> CPUParticles3D:
	var t: Dictionary = TIPOS[tipo]
	var e := CPUParticles3D.new()
	e.mesh = _malha(tipo)
	e.amount = int(t["n"])
	e.lifetime = float(t["vida"])
	e.one_shot = true
	e.explosiveness = 0.92
	e.emitting = false
	e.local_coords = false
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING if t.get("anel", false) else CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_ring_axis = Vector3.UP
	e.emission_ring_height = 0.1
	e.emission_sphere_radius = float(t["raio"])
	e.direction = t["dir"]
	e.spread = float(t["esp"])
	e.gravity = Vector3(0, -float(t["grav"]), 0)
	e.initial_velocity_min = float(t["vel"][0])
	e.initial_velocity_max = float(t["vel"][1])
	e.damping_min = float(t["amort"]) * 0.7
	e.damping_max = float(t["amort"])
	e.angular_velocity_min = -220.0
	e.angular_velocity_max = 220.0
	e.particle_flag_align_y = t.get("alongado", false)
	if t.get("anel", false):
		e.radial_accel_min = 3.0
		e.radial_accel_max = 5.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, float(t["cresce"])))
	e.scale_amount_curve = curva
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.6, Color(1, 1, 1, 0.85))
	e.color_ramp = g
	return e
