extends Node3D
## Efeitos feitos por código, no estilo de blocos do jogo.
## São usados quando não existe a cena de arte res://assets/efeitos/<nome>.tscn
## (se o Codex entregar a cena depois, ela passa na frente sozinha).
## O tipo de efeito sai do nome: "..._aviso" vira círculo de aviso, "..._explosao" vira explosão etc.

var raio := 2.0
var cor := Color.WHITE
var duracao := 0.5
var modo := "explosao"
var nome := ""

var _t := 0.0
var _life := 0.5
var _parts: Array[Dictionary] = []
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _flash: MeshInstance3D
var _flash_mat: StandardMaterial3D
var _disc_mat: StandardMaterial3D
var _fill: MeshInstance3D
var _rock: MeshInstance3D
var _column_mat: StandardMaterial3D
var _light: OmniLight3D

## Palavras do nome → tipo de efeito (a primeira que aparecer no nome vale).
const TABELA := [
	["aviso", "aviso"],
	["nevasca", "gelo"], ["gelo", "gelo"], ["estaca", "gelo"],
	["desenho", "rabisco"], ["referencia", "rabisco"],
	["teleporte", "fumaca"], ["piscar", "fumaca"], ["passo", "fumaca"], ["fumaca", "fumaca"], ["surge", "fumaca"],
	["costas", "fumaca"], ["revela", "fumaca"], ["rouba", "fumaca"], ["pega", "fumaca"], ["cria", "fumaca"], ["placa", "fumaca"],
	["pele_pedra", "pedra"],
	["cura", "aura"], ["furia", "aura"], ["conjura", "aura"], ["incentivo", "aura"], ["promocao", "aura"],
	["openbar", "aura"], ["inchar", "aura"], ["subir_nivel", "aura"], ["garras_gigantes", "aura"], ["rally", "aura"],
	["desafio", "aura"], ["apagao", "aura"], ["arrasta", "aura"],
	["explos", "explosao"], ["impacto", "explosao"], ["estoura", "explosao"], ["quebra", "explosao"], ["morte", "explosao"],
	["dispara", "explosao"], ["golpe", "explosao"], ["finalizacao", "explosao"], ["bau", "explosao"], ["arremesso", "explosao"],
	["maos", "explosao"], ["meteoro", "explosao"], ["supremo", "explosao"],
	["onda", "onda"], ["grito", "onda"], ["tremor", "onda"], ["cratera", "onda"],
]

const QUENTE := Color(1.0, 0.95, 0.75)

## Escolhe o tipo de efeito. fallback é o tipo antigo ("ring", "poof" ou "nada").
static func mode_for(effect: String, fallback: String) -> String:
	if fallback == "nada":
		return "nada"
	for pair in TABELA:
		if effect.contains(pair[0]):
			return pair[1]
	return "onda" if fallback == "ring" else "explosao"

func setup(effect: String, mode: String, radius: float, color: Color, duration: float) -> void:
	nome = effect
	modo = mode
	raio = clampf(radius, 0.4, 14.0)
	cor = color
	cor.a = 1.0
	duracao = clampf(duration, 0.15, 12.0)

func _ready() -> void:
	match modo:
		"explosao": _build_explosion()
		"onda": _build_wave()
		"aviso": _build_warning()
		"aura": _build_aura()
		"gelo": _build_ice()
		"rabisco": _build_scribble()
		"fumaca": _build_smoke()
		"pedra": _build_stone()
		_: _build_explosion()

# ---------- peças ----------

static var _box_mesh: BoxMesh
static var _mats := {}

static func _shared_mat(color: Color, glow: float) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), glow]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow > 0.0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if glow > 0.0:
		m.albedo_color = color.lightened(glow * 0.3)
	if _mats.size() > 200:
		_mats.clear()
	_mats[key] = m
	return m

func _fade_mat(color: Color, additive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m

func _cube(pos: Vector3, size: Vector3, color: Color, glow: float) -> MeshInstance3D:
	if _box_mesh == null:
		_box_mesh = BoxMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh
	mi.material_override = _shared_mat(color, glow)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = size
	add_child(mi)
	return mi

func _part(node: Node3D, vel: Vector3, gravity: float, spin: Vector3, start := 0.0, stop := 1.0) -> void:
	_parts.append({"n": node, "v": vel, "g": gravity, "s": spin, "base": node.scale, "start": start, "stop": stop})

func _make_ring(color: Color, thickness := 0.12) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0 - thickness
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 4
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring_mat = _fade_mat(color, true)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.08
	_ring.scale = Vector3(0.1, 1, 0.1)
	add_child(_ring)

func _make_flash(color: Color, at_height: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 6
	_flash = MeshInstance3D.new()
	_flash.mesh = sphere
	_flash_mat = _fade_mat(color, true)
	_flash.material_override = _flash_mat
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.position.y = at_height
	_flash.scale = Vector3.ONE * 0.1
	add_child(_flash)

func _make_light(color: Color, energy: float) -> void:
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = energy
	_light.omni_range = raio * 2.5 + 2.0
	_light.position.y = 1.0
	add_child(_light)

# ---------- tipos ----------

func _build_explosion() -> void:
	_life = clampf(duracao, 0.45, 0.9)
	_make_flash(QUENTE.lerp(cor, 0.35), 0.6)
	_make_ring(cor)
	_make_light(cor, 2.5)
	var n := clampi(int(8 + raio * 6), 8, 30)
	for i in n:
		var c := QUENTE if i % 4 == 0 else (cor.darkened(0.35) if i % 3 == 0 else cor)
		var s := randf_range(0.12, 0.26) * clampf(raio / 2.0, 0.7, 1.6)
		var node := _cube(Vector3(0, 0.5, 0), Vector3.ONE * s, c, 0.8)
		var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		var speed := randf_range(0.6, 1.3) * raio * 2.6
		_part(node, dir * speed + Vector3.UP * randf_range(2.0, 6.0), 14.0, Vector3(randf(), randf(), randf()) * 12.0)

func _build_wave() -> void:
	_life = clampf(duracao, 0.4, 0.9)
	_make_ring(cor, 0.18)
	_make_flash(cor, 0.05)
	_flash.scale = Vector3(0.1, 0.02, 0.1)
	var n := clampi(int(6 + raio * 3), 6, 26)
	for i in n:
		var ang := TAU * i / n + randf_range(-0.2, 0.2)
		var d := Vector3(cos(ang), 0, sin(ang))
		var s := randf_range(0.14, 0.3)
		var node := _cube(d * raio * 0.3, Vector3(s, s * 0.7, s), cor.darkened(randf_range(0.0, 0.4)), 0.4)
		_part(node, d * raio * 1.6 + Vector3.UP * randf_range(3.0, 5.5), 16.0, Vector3(randf(), 0, randf()) * 8.0)

func _build_warning() -> void:
	_life = duracao + 0.12
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.02
	disc.radial_segments = 32
	var base := MeshInstance3D.new()
	base.mesh = disc
	_disc_mat = _fade_mat(Color(cor.r, cor.g, cor.b, 0.22))
	base.material_override = _disc_mat
	base.scale = Vector3(raio, 1, raio)
	base.position.y = 0.05
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base)
	_fill = MeshInstance3D.new()
	_fill.mesh = disc
	_fill.material_override = _fade_mat(Color(cor.r, cor.g, cor.b, 0.42))
	_fill.position.y = 0.07
	_fill.scale = Vector3(0.01, 1, 0.01)
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fill)
	_make_ring(cor, 0.06)
	_ring.scale = Vector3(raio, 1, raio)
	if nome.contains("meteoro"):
		# pedra em chamas caindo do céu, chega no fim do aviso
		_rock = _cube(Vector3(-2.5, 14, -1.5), Vector3.ONE * clampf(raio * 0.45, 0.5, 1.2), Color(0.35, 0.18, 0.1), 0.0)
		var core := _cube(Vector3.ZERO, Vector3.ONE * 0.7, QUENTE.lerp(cor, 0.4), 1.0)
		remove_child(core)
		_rock.add_child(core)
		core.position = Vector3(0, -0.3, 0)
		core.scale = Vector3.ONE * 0.75

func _build_aura() -> void:
	_life = clampf(duracao, 0.6, 1.4)
	_make_ring(cor, 0.14)
	var col := CylinderMesh.new()
	col.top_radius = 1.0
	col.bottom_radius = 1.0
	col.height = 1.0
	col.cap_top = false
	col.cap_bottom = false
	col.radial_segments = 20
	var column := MeshInstance3D.new()
	column.mesh = col
	_column_mat = _fade_mat(Color(cor.r, cor.g, cor.b, 0.3), true)
	column.material_override = _column_mat
	var r := clampf(raio * 0.35, 0.7, 2.4)
	column.scale = Vector3(r, 2.6, r)
	column.position.y = 1.3
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(column)
	for i in 14:
		var ang := randf() * TAU
		var d := Vector3(cos(ang), 0, sin(ang)) * r * randf_range(0.5, 1.05)
		var c := QUENTE.lerp(cor, 0.5) if i % 3 == 0 else cor
		var node := _cube(d + Vector3.UP * randf_range(0.0, 0.6), Vector3.ONE * randf_range(0.09, 0.17), c, 1.0)
		_part(node, Vector3.UP * randf_range(1.6, 3.2) + d * 0.3, -0.5, Vector3(0, randf_range(2, 6), 0), randf_range(0.0, 0.35))
	_make_light(cor, 1.2)

func _build_ice() -> void:
	_life = clampf(duracao, 0.8, 1.6)
	_make_ring(cor.lightened(0.3), 0.16)
	_make_flash(cor.lightened(0.4), 0.3)
	var n := clampi(int(6 + raio * 3), 6, 22)
	for i in n:
		var ang := randf() * TAU
		var d := Vector3(cos(ang), 0, sin(ang)) * raio * sqrt(randf()) * 0.9
		var h := randf_range(0.4, 1.1)
		var node := _cube(d + Vector3.UP * h * 0.4, Vector3(0.18, h, 0.18), Color(0.75, 0.93, 1.0).lerp(cor, 0.3), 0.6)
		node.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
		_part(node, Vector3.ZERO, 0.0, Vector3.ZERO, randf_range(0.0, 0.15), 0.85)

func _build_scribble() -> void:
	_life = clampf(duracao + 0.35, 0.6, 1.5)
	var pos := Vector3.ZERO
	var n := 9
	for i in n:
		var ang := randf() * TAU
		var length := randf_range(0.4, 0.9) * raio
		var d := Vector3(cos(ang), 0, sin(ang))
		var mid: Vector3 = (pos + d * length * 0.5).limit_length(raio)
		var node := _cube(mid + Vector3.UP * 0.07, Vector3(0.07, 0.03, length), Color(0.97, 0.97, 1.0).lerp(cor, 0.2), 1.0)
		node.rotation.y = atan2(d.x, d.z)
		pos = (mid + d * length * 0.5).limit_length(raio * 0.9)
		_part(node, Vector3.ZERO, 0.0, Vector3.ZERO, 0.5 * i / n, 0.9)
	_make_ring(Color(1, 1, 1), 0.05)

func _build_smoke() -> void:
	_life = clampf(duracao, 0.45, 0.8)
	var grey := Color(0.55, 0.55, 0.6).lerp(cor, 0.45)
	for i in 10:
		var d := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		var node := _cube(Vector3(0, randf_range(0.3, 1.2), 0) + d * 0.2, Vector3.ONE * randf_range(0.25, 0.45), grey.darkened(randf_range(0.0, 0.3)), 0.2)
		_part(node, d * randf_range(1.0, 2.2) + Vector3.UP * randf_range(0.5, 1.5), -0.5, Vector3(randf(), randf(), randf()) * 3.0)
	for i in 5:
		var node := _cube(Vector3(randf_range(-0.4, 0.4), randf_range(0.4, 1.6), randf_range(-0.4, 0.4)), Vector3.ONE * 0.08, cor.lightened(0.3), 1.0)
		_part(node, Vector3(randf_range(-1, 1), 2.0, randf_range(-1, 1)), 0.0, Vector3.ZERO)

func _build_stone() -> void:
	_life = clampf(duracao, 0.6, 1.0)
	_make_ring(Color(0.8, 0.8, 0.85), 0.12)
	for i in 10:
		var ang := TAU * i / 10.0
		var d := Vector3(cos(ang), 0, sin(ang))
		var node := _cube(d * 2.2 + Vector3.UP * randf_range(0.3, 1.7), Vector3.ONE * randf_range(0.2, 0.32), Color(0.55, 0.55, 0.6).darkened(randf_range(0, 0.3)), 0.0)
		_part(node, -d * 2.6, 0.0, Vector3(randf(), randf(), randf()) * 6.0, 0.0, 0.8)

# ---------- animação ----------

func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / _life, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - k, 3.0)
	match modo:
		"aviso":
			var w := clampf(_t / max(duracao, 0.01), 0.0, 1.0)
			_fill.scale = Vector3(raio * w, 1, raio * w)
			_ring_mat.albedo_color.a = 0.6 + 0.4 * sin(_t * 18.0)
			if _rock:
				_rock.position = Vector3(-2.5, 14, -1.5).lerp(Vector3(0, 0.4, 0), w * w)
				_rock.rotation += Vector3(4, 3, 0) * delta
			if _t > duracao:
				_disc_mat.albedo_color.a *= 0.5
				visible = _t < duracao + 0.1
		_:
			if _ring:
				var target := raio * (1.1 if modo == "onda" else 0.9)
				var r: float = lerp(0.2, target, ease_out)
				_ring.scale = Vector3(r, 1.0 + (1.0 - k) * 2.0, r)
				_ring_mat.albedo_color.a = (1.0 - k) * 0.9
			if _flash:
				var f := sin(clampf(k * 2.5, 0.0, 1.0) * PI)
				if modo == "onda":
					_flash.scale = Vector3(raio * ease_out, 0.02, raio * ease_out)
					_flash_mat.albedo_color.a = (1.0 - k) * 0.35
				else:
					_flash.scale = Vector3.ONE * max(0.05, raio * 0.8 * ease_out)
					_flash_mat.albedo_color.a = f * 0.8
			if _column_mat:
				_column_mat.albedo_color.a = 0.32 * sin(k * PI)
	if _light:
		_light.light_energy = max(0.0, 1.0 - k * 2.0) * 2.5
	for part in _parts:
		var node: Node3D = part["n"]
		var start: float = part["start"]
		var stop: float = part["stop"]
		if k < start:
			node.scale = Vector3.ONE * 0.001
			continue
		var local := clampf((k - start) / max(0.01, 1.0 - start), 0.0, 1.0)
		var v: Vector3 = part["v"]
		v.y -= float(part["g"]) * delta
		part["v"] = v
		node.position += v * delta
		if node.position.y < 0.08 and float(part["g"]) > 0.0:
			node.position.y = 0.08
			part["v"] = Vector3(v.x * 0.5, abs(v.y) * 0.25, v.z * 0.5)
		node.rotation += part["s"] * delta
		var grow := clampf(local * 6.0, 0.0, 1.0)
		var shrink := 1.0 if k < stop else clampf(1.0 - (k - stop) / max(0.01, 1.0 - stop), 0.0, 1.0)
		if stop >= 1.0:
			shrink = clampf((1.0 - local) * 1.6, 0.0, 1.0)
		node.scale = part["base"] * max(0.001, grow * shrink)
	if _t >= _life:
		queue_free()

# ---------- objetos arremessados (lob_fx) sem modelo do Codex ----------

static func _solid(parent: Node3D, size: Vector3, pos: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## Monta o objeto em blocos pelo nome (bomba, bola, copo, shake_*, pao, lanterna...).
static func prop(look: String, color: Color) -> Node3D:
	var root := Node3D.new()
	if look == "bomba":
		_solid(root, Vector3(0.36, 0.36, 0.36), Vector3.ZERO, Color(0.13, 0.13, 0.17))
		_solid(root, Vector3(0.12, 0.08, 0.12), Vector3(0, 0.22, 0), Color(0.5, 0.5, 0.55))
		_solid(root, Vector3(0.04, 0.14, 0.04), Vector3(0, 0.32, 0), Color(0.8, 0.7, 0.5))
		_solid(root, Vector3(0.09, 0.09, 0.09), Vector3(0, 0.42, 0), Color(1, 0.7, 0.2), 3.0)
	elif look == "bola":
		_solid(root, Vector3(0.24, 0.24, 0.24), Vector3.ZERO, Color(0.82, 1.0, 0.3), 0.6)
		_solid(root, Vector3(0.26, 0.03, 0.1), Vector3.ZERO, Color.WHITE)
	elif look == "copo" or look.begins_with("shake"):
		var liquid := Color(0.7, 0.95, 1.0) if look == "copo" else color
		_solid(root, Vector3(0.26, 0.34, 0.26), Vector3.ZERO, Color(1, 1, 1, 0.35))
		_solid(root, Vector3(0.22, 0.24, 0.22), Vector3(0, -0.04, 0), liquid, 0.4)
		if look == "copo":
			for i in 3:
				_solid(root, Vector3(0.09, 0.09, 0.09), Vector3(randf_range(-0.06, 0.06), 0.12 + i * 0.03, randf_range(-0.06, 0.06)), Color(0.9, 1, 1), 0.8)
		else:
			_solid(root, Vector3(0.03, 0.22, 0.03), Vector3(0.06, 0.24, 0), Color(1, 0.4, 0.5))
	elif look == "garrafa":
		_solid(root, Vector3(0.16, 0.3, 0.16), Vector3.ZERO, Color(0.45, 0.28, 0.08), 0.15)
		_solid(root, Vector3(0.17, 0.12, 0.17), Vector3(0, -0.02, 0), Color(0.95, 0.85, 0.4))
		_solid(root, Vector3(0.07, 0.16, 0.07), Vector3(0, 0.23, 0), Color(0.45, 0.28, 0.08), 0.15)
		_solid(root, Vector3(0.09, 0.04, 0.09), Vector3(0, 0.32, 0), Color(0.85, 0.75, 0.2), 0.6)
	elif look == "ficha":
		_solid(root, Vector3(0.3, 0.06, 0.3), Vector3.ZERO, Color(1.0, 0.8, 0.15), 1.2)
		_solid(root, Vector3(0.14, 0.07, 0.14), Vector3.ZERO, Color(0.15, 0.5, 0.25))
	elif look == "pao":
		_solid(root, Vector3(0.42, 0.22, 0.26), Vector3.ZERO, Color(0.85, 0.6, 0.3))
		_solid(root, Vector3(0.36, 0.06, 0.2), Vector3(0, 0.12, 0), Color(0.65, 0.4, 0.18))
	elif look == "lanterna":
		_solid(root, Vector3(0.26, 0.04, 0.26), Vector3(0, 0.2, 0), Color(0.2, 0.2, 0.22))
		_solid(root, Vector3(0.2, 0.3, 0.2), Vector3.ZERO, Color(1, 0.7, 0.25), 2.5)
		_solid(root, Vector3(0.26, 0.04, 0.26), Vector3(0, -0.17, 0), Color(0.2, 0.2, 0.22))
	else:
		_solid(root, Vector3(0.22, 0.32, 0.22), Vector3.ZERO, color, 1.0)
	return root
