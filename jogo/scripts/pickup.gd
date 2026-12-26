extends Node3D
## Item no chão. Comidas curam e dão carga ao Devorador conforme o valor
## (maçã 1, hambúrguer 2, pizza 3). A vida (cruz verde) cura bastante.

const PICK_RADIUS := 1.3
const VIDA_CURA := 10.0

## valor = cargas do Devorador; cura = 2 × valor. peso = chance relativa de aparecer.
const FOODS := {
	"maca": {"nome": "Maçã", "valor": 1, "peso": 50, "luz": Color(1.0, 0.35, 0.3)},
	"hamburguer": {"nome": "Hambúrguer", "valor": 2, "peso": 35, "luz": Color(1.0, 0.7, 0.35)},
	"pizza": {"nome": "Pizza", "valor": 3, "peso": 15, "luz": Color(1.0, 0.85, 0.3)},
}
const VIDA_COR := Color(0.25, 1.0, 0.4)

var world: Node3D
var kind := "maca"
var item := {} # peça de equipamento (kind "equip")
var tier := 0 # capítulo (baú sorteia peça desse nível)
var _visual: Node3D
var _halo: MeshInstance3D
var _t := 0.0

## Sorteia uma comida respeitando os pesos (chamado só no anfitrião).
static func random_food() -> String:
	var total := 0
	for id in FOODS:
		total += FOODS[id]["peso"]
	var roll := randi() % total
	for id in FOODS:
		roll -= FOODS[id]["peso"]
		if roll < 0:
			return id
	return "maca"

func setup(w: Node3D, data: Dictionary) -> void:
	world = w
	kind = data["tipo"]
	if kind == "comida":
		kind = "maca"
	elif kind == "pocao":
		kind = "vida"
	position = data["p"]
	item = Itens.sanitize(data.get("item", {}))
	tier = int(data.get("tier", 0))
	if kind == "equip" and item.is_empty():
		kind = "maca"
	if FOODS.has(kind):
		add_to_group("food") # o Catador e o Faminto correm atrás
	_t = randf() * TAU
	_visual = Node3D.new()
	add_child(_visual)
	if kind in ["equip", "bau", "vida"]: # item bom no chão brilha
		Fx.preso("brilho", self, Color(1, 0.85, 0.35) if kind != "vida" else Color(1, 0.4, 0.45), 0.6, 6.0, Vector3(0, 0.4, 0))
	var built := Node3D.new()
	_visual.add_child(built)
	built.scale = Vector3.ONE * (1.9 if kind == "vida" else 1.7)
	var model_name := "hamburguer" if kind == "falsa" else kind
	match kind:
		"hamburguer", "falsa": _build_burger(built)
		"pizza": _build_pizza(built)
		"vida": _build_cross(built)
		"equip":
			built.scale = Vector3.ONE * 1.4
			_build_equip(built)
			model_name = "equip_" + item["tipo"]
		"bau":
			built.scale = Vector3.ONE
			_build_chest(built)
		"barril":
			built.scale = Vector3.ONE
			_build_barrel(built)
		_: _build_apple(built)
	# Arte do Codex: res://assets/itens/<tipo>/<tipo>.glb substitui o provisório.
	var slot := preload("res://scripts/model_slot.gd").new()
	_visual.add_child(slot)
	if slot.load_for("itens", model_name):
		built.visible = false
	var glow_color: Color = _glow_color()
	_halo = _make_halo(glow_color, 2.6 if kind in ["vida", "equip", "bau", "barril"] else 1.5)
	_visual.add_child(_halo)
	var light := OmniLight3D.new()
	light.light_color = glow_color
	light.omni_range = 3.0 if kind in ["vida", "equip", "bau", "barril"] else 2.2
	light.light_energy = 1.4 if kind in ["vida", "equip", "bau", "barril"] else 0.6
	light.position.y = 0.2
	_visual.add_child(light)

func _physics_process(delta: float) -> void:
	_t += delta
	_visual.position.y = 0.55 + sin(_t * 3.0) * 0.1
	if kind == "vida":
		_visual.rotation.y = sin(_t * 2.0) * 0.45 # balança, mas sempre de frente pra câmera
	elif kind == "bau":
		_visual.position.y = 0.0
	elif kind == "barril":
		_visual.position.y = sin(_t * 1.6) * 0.08 # boiando nas ondas
		_visual.rotation.z = sin(_t * 1.1) * 0.12
	else:
		_visual.rotation.y = _t
	if _halo:
		var pulse := 1.0 + sin(_t * 4.0) * 0.12
		_halo.scale = Vector3.ONE * pulse
	if not multiplayer.is_server():
		return
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed or Vector2(p.position.x - position.x, p.position.z - position.z).length() > PICK_RADIUS or absf(p.position.y - position.y) > 3.0:
			continue
		if kind == "vida":
			Net.call_peer(p, p.peer_id, "heal", [VIDA_CURA])
		elif kind == "equip":
			Net.call_peer(p, p.peer_id, "receive_item", [item])
		elif kind == "bau" or kind == "barril":
			Net.call_peer(p, p.peer_id, "receive_item", [Itens.roll(tier + 1, world.team_luck())])
			Net.call_all(world, "fx_named", ["bau_abrir", position, 1.4, Color(1, 0.8, 0.3, 0.9), 0.6])
		elif kind == "falsa":
			# Refeição falsa do Cozinheiro Corrompido
			Net.call_peer(p, p.peer_id, "take_damage", [4.0, position])
			Net.call_peer(p, p.peer_id, "apply_slow", [1.5])
			Net.call_all(world, "fx_named", ["comida_falsa", position, 1.2, Color(0.6, 0.9, 0.2, 0.8), 0.5])
			Net.call_all(world, "fx_text", [position + Vector3.UP * 1.5, "Era comida falsa!", Color(0.7, 1, 0.3)])
		else:
			Net.call_peer(p, p.peer_id, "eat_food", [int(FOODS[kind]["valor"])])
		queue_free()
		return

# ---------- Visuais provisórios (feitos de formas simples) ----------

static func _mat(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.7
	if glow > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

static func _part(parent: Node3D, mesh: PrimitiveMesh, color: Color, pos: Vector3, glow := 0.0) -> MeshInstance3D:
	mesh.material = _mat(color, glow)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi

static func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	return c

func _build_apple(root: Node3D) -> void:
	var body := SphereMesh.new()
	body.radius = 0.2
	body.height = 0.36
	_part(root, body, Color(0.85, 0.12, 0.12), Vector3.ZERO, 0.25)
	_part(root, _cyl(0.02, 0.12), Color(0.4, 0.25, 0.1), Vector3(0, 0.22, 0))
	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.14, 0.015, 0.07)
	var l := _part(root, leaf, Color(0.25, 0.75, 0.2), Vector3(0.07, 0.24, 0))
	l.rotation.z = 0.5

func _build_burger(root: Node3D) -> void:
	_part(root, _cyl(0.22, 0.08), Color(0.85, 0.55, 0.25), Vector3(0, -0.12, 0), 0.15) # pão de baixo
	_part(root, _cyl(0.24, 0.07), Color(0.4, 0.2, 0.1), Vector3(0, -0.045, 0)) # carne
	var cheese := BoxMesh.new()
	cheese.size = Vector3(0.4, 0.02, 0.4)
	var c := _part(root, cheese, Color(1.0, 0.8, 0.15), Vector3(0, 0.0, 0), 0.2)
	c.rotation.y = PI / 4
	_part(root, _cyl(0.25, 0.025), Color(0.3, 0.8, 0.25), Vector3(0, 0.025, 0)) # alface
	var top := SphereMesh.new()
	top.radius = 0.23
	top.height = 0.3
	top.is_hemisphere = true
	_part(root, top, Color(0.9, 0.58, 0.25), Vector3(0, 0.04, 0), 0.15) # pão de cima
	for seed_pos in [Vector3(0.08, 0.17, 0.05), Vector3(-0.07, 0.17, 0.07), Vector3(0.0, 0.18, -0.08), Vector3(-0.1, 0.13, -0.08)]:
		var s := BoxMesh.new()
		s.size = Vector3(0.035, 0.015, 0.02)
		_part(root, s, Color(1, 0.95, 0.8), seed_pos)

func _build_pizza(root: Node3D) -> void:
	# Fatia: cilindro de 3 lados = triângulo. Ponta para +Z, borda em z = -raio/2.
	var r := 0.34
	var slice := _cyl(r, 0.05)
	slice.radial_segments = 3
	_part(root, slice, Color(1.0, 0.78, 0.25), Vector3.ZERO, 0.2)
	var crust := BoxMesh.new()
	crust.size = Vector3(r * 1.73, 0.08, 0.08)
	_part(root, crust, Color(0.8, 0.5, 0.2), Vector3(0, 0.01, -r * 0.5))
	for pep in [Vector3(0, 0.03, 0.08), Vector3(0.08, 0.03, -0.07), Vector3(-0.08, 0.03, -0.06)]:
		_part(root, _cyl(0.045, 0.015), Color(0.75, 0.12, 0.1), pep)
	root.rotation.x = -0.35 # inclinada pra câmera enxergar a cobertura

func _build_cross(root: Node3D) -> void:
	var bar_v := BoxMesh.new()
	bar_v.size = Vector3(0.18, 0.56, 0.12)
	var bar_h := BoxMesh.new()
	bar_h.size = Vector3(0.56, 0.18, 0.12)
	_part(root, bar_v, VIDA_COR, Vector3.ZERO, 2.0)
	_part(root, bar_h, VIDA_COR, Vector3.ZERO, 2.0)
	# Miolo branco para dar brilho
	var core_v := BoxMesh.new()
	core_v.size = Vector3(0.08, 0.44, 0.13)
	var core_h := BoxMesh.new()
	core_h.size = Vector3(0.44, 0.08, 0.13)
	_part(root, core_v, Color(0.85, 1.0, 0.88), Vector3.ZERO, 2.5)
	_part(root, core_h, Color(0.85, 1.0, 0.88), Vector3.ZERO, 2.5)
	root.position.y = 0.15
	root.rotation.x = -0.55 # deitada pra trás, de frente pra câmera do alto

func _glow_color() -> Color:
	match kind:
		"vida": return VIDA_COR
		"equip": return Itens.RARIDADES[item["raridade"]]["cor"]
		"bau", "barril": return Color(1.0, 0.8, 0.35)
		"falsa": return Color(0.8, 0.85, 0.3) # quase igual ao hambúrguer: só um tom mais esverdeado
	return FOODS[kind]["luz"]

## Peça de equipamento provisória: forma simples por tipo, na cor da raridade.
func _build_equip(root: Node3D) -> void:
	var c: Color = Itens.RARIDADES[item["raridade"]]["cor"]
	var metal := Color(0.75, 0.75, 0.8)
	match item["tipo"]:
		"luva":
			var palm := BoxMesh.new()
			palm.size = Vector3(0.26, 0.3, 0.14)
			_part(root, palm, c, Vector3.ZERO, 0.8)
			for i in 4:
				var f := BoxMesh.new()
				f.size = Vector3(0.05, 0.14, 0.08)
				_part(root, f, c, Vector3(-0.09 + i * 0.06, 0.2, 0), 0.8)
		"pulseira":
			var t := TorusMesh.new()
			t.inner_radius = 0.13
			t.outer_radius = 0.19
			var m := _part(root, t, c, Vector3.ZERO, 1.2)
			m.rotation.x = PI / 2
		"armadura":
			var b := BoxMesh.new()
			b.size = Vector3(0.38, 0.4, 0.16)
			_part(root, b, metal, Vector3.ZERO)
			var stripe := BoxMesh.new()
			stripe.size = Vector3(0.4, 0.08, 0.17)
			_part(root, stripe, c, Vector3(0, 0.08, 0), 1.0)
		"escudo":
			var d := _cyl(0.24, 0.06)
			var m := _part(root, d, metal, Vector3.ZERO)
			m.rotation.x = PI / 2
			var boss_mesh := _cyl(0.09, 0.08)
			var m2 := _part(root, boss_mesh, c, Vector3(0, 0, 0.02), 1.2)
			m2.rotation.x = PI / 2
		"bota":
			var leg := BoxMesh.new()
			leg.size = Vector3(0.14, 0.3, 0.14)
			_part(root, leg, c, Vector3(0, 0.05, 0), 0.6)
			var foot := BoxMesh.new()
			foot.size = Vector3(0.15, 0.1, 0.28)
			_part(root, foot, c, Vector3(0, -0.12, 0.07), 0.6)
		_:
			var chain := TorusMesh.new()
			chain.inner_radius = 0.17
			chain.outer_radius = 0.19
			var m := _part(root, chain, Color(1, 0.85, 0.35), Vector3(0, 0.1, 0), 0.6)
			m.rotation.x = PI / 2
			var gem := SphereMesh.new()
			gem.radius = 0.08
			gem.height = 0.16
			_part(root, gem, c, Vector3(0, -0.1, 0), 2.0)

## Baú provisório: caixa marrom com borda dourada.
## Barril boiando no mar (deitado, com aros de ferro e uma corda).
func _build_barrel(root: Node3D) -> void:
	var body := BoxMesh.new()
	body.size = Vector3(1.0, 0.75, 0.75)
	_part(root, body, Color(0.5, 0.33, 0.18), Vector3(0, 0.1, 0))
	for x in [-0.32, 0.32]:
		var ring := BoxMesh.new()
		ring.size = Vector3(0.08, 0.8, 0.8)
		_part(root, ring, Color(0.35, 0.35, 0.38), Vector3(x, 0.1, 0))
	var band := BoxMesh.new()
	band.size = Vector3(0.14, 0.84, 0.84)
	_part(root, band, Color(1.0, 0.8, 0.3), Vector3(0, 0.1, 0), 0.8)
	var rope := BoxMesh.new()
	rope.size = Vector3(1.1, 0.06, 0.06)
	_part(root, rope, Color(0.78, 0.7, 0.5), Vector3(0, 0.48, 0))

func _build_chest(root: Node3D) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 0.55, 0.6)
	_part(root, box, Color(0.45, 0.28, 0.14), Vector3(0, 0.28, 0))
	var lid := BoxMesh.new()
	lid.size = Vector3(0.94, 0.16, 0.64)
	_part(root, lid, Color(0.55, 0.34, 0.16), Vector3(0, 0.62, 0))
	var band := BoxMesh.new()
	band.size = Vector3(0.12, 0.74, 0.66)
	_part(root, band, Color(1.0, 0.8, 0.3), Vector3(0, 0.36, 0), 0.8)
	var lock := BoxMesh.new()
	lock.size = Vector3(0.14, 0.16, 0.05)
	_part(root, lock, Color(1.0, 0.85, 0.35), Vector3(0, 0.45, 0.33), 1.2)

## Brilho em volta do item: um disco sempre virado para a câmera, somando luz.
static func _make_halo(color: Color, size: float) -> MeshInstance3D:
	var grad := Gradient.new()
	grad.set_color(0, Color(color, 0.75))
	grad.set_color(1, Color(color, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = false
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Pegou (ou sumiu no meio da partida): brilho onde estava.
func _exit_tree() -> void:
	if is_queued_for_deletion() and world and is_instance_valid(world) and not world.is_queued_for_deletion() and Fx.ligado: # pego, não o mundo sendo desmontado
		Fx.burst("brilho" if not FOODS.has(kind) else "migalhas", position + Vector3.UP * 0.6, Color(1, 0.85, 0.4) if not FOODS.has(kind) else Color(1, 0.75, 0.4), 0.8)
