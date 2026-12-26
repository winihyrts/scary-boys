extends SubViewportContainer
## Vitrine 3D: mostra um modelo girando num pedestal. Arraste com o mouse para girar.
## Usada na escolha de personagem e no chefe do mapa do mundo.

const ModelSlot := preload("res://scripts/model_slot.gd")

var viewport: SubViewport
var pivot: Node3D
var slot: Node3D
var ring: MeshInstance3D
var glow: OmniLight3D
var camera: Camera3D
var spin_speed := 0.5
var target_height := 2.0
var _drag := false
var _spin := 0.0
var _idle_t := 0.0
var _bob_t := 0.0

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.6, 0.7)
	env.environment.ambient_light_energy = 0.9
	viewport.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.light_energy = 1.3
	viewport.add_child(sun)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-20, 150, 0)
	back.light_energy = 0.6
	back.light_color = Color(0.6, 0.8, 1.0)
	viewport.add_child(back)
	camera = Camera3D.new()
	camera.fov = 32
	viewport.add_child(camera)
	camera.transform = Transform3D(Basis(), Vector3(0, 1.55, 6.2)).looking_at(Vector3(0, 1.0, 0))
	# Pedestal com anel colorido
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.25
	cyl.bottom_radius = 1.4
	cyl.height = 0.3
	base.mesh = cyl
	base.position.y = -0.15
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.16, 0.17, 0.22)
	stone.roughness = 0.9
	base.material_override = stone
	viewport.add_child(base)
	ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.22
	torus.outer_radius = 1.36
	ring.mesh = torus
	ring.position.y = 0.01
	viewport.add_child(ring)
	glow = OmniLight3D.new()
	glow.position = Vector3(0, 0.6, 1.2)
	glow.omni_range = 4.0
	glow.light_energy = 1.2
	viewport.add_child(glow)
	pivot = Node3D.new()
	viewport.add_child(pivot)

## Troca o modelo mostrado. Devolve false se não houver modelo (aparece uma silhueta).
func show_model(folder: String, id: String, color: Color) -> bool:
	if is_instance_valid(slot):
		slot.queue_free()
	slot = ModelSlot.new()
	pivot.add_child(slot)
	var ok: bool = slot.load_for(folder, id)
	if ok:
		# Clone na vitrine: disfarçado de Devorador (fase 1); mesma lista do enemy.gd (CLONE_ESCONDIDOS)
		for nome in ["Revelado", "RevD", "RevE", "RevMaoD", "RevMaoE", "RevTronco", "BarrigaBrilho", "Rachaduras", "RachD", "RachE"]:
			var n := slot.model.find_child(nome, true, false) as Node3D
			if n:
				n.visible = false
	if not ok:
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.45
		cap.height = 1.7
		body.mesh = cap
		body.position.y = 0.85
		var m := StandardMaterial3D.new()
		m.albedo_color = color.darkened(0.3)
		body.material_override = m
		slot.add_child(body)
	_fit()
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = color
	glow_mat.emission_enabled = true
	glow_mat.emission = color
	glow_mat.emission_energy_multiplier = 1.6
	ring.material_override = glow_mat
	glow.light_color = color
	pivot.rotation.y = PI - deg_to_rad(20) # o ModelSlot vira o modelo de costas pro jogo; aqui ele olha pra câmera
	_spin = 0.0
	return ok

## Ajusta a escala para o modelo caber na vitrine (chefes são enormes).
func _fit() -> void:
	var box := AABB()
	var first := true
	for node in slot.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := _relative(mi, slot)
		var b: AABB = t * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first or box.size.y <= 0.01:
		return
	var s: float = clamp(target_height / max(box.size.y, box.size.x * 0.8), 0.15, 3.0)
	slot.scale = Vector3.ONE * s
	slot.position.y = -box.position.y * s

static func _relative(node: Node, root: Node) -> Transform3D:
	var t := Transform3D()
	var n := node
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

func play(state: String) -> void:
	if is_instance_valid(slot) and slot.has_method("play_once"):
		slot.play_once(state)
		_idle_t = 0.0

func has_state(state: String) -> bool:
	return is_instance_valid(slot) and slot.has_model() and slot.has_state(state)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
	elif event is InputEventMouseMotion and _drag:
		pivot.rotation.y += event.relative.x * 0.012
		_spin = -2.0 # para de girar sozinho um pouquinho

func _process(delta: float) -> void:
	_bob_t += delta
	if not _drag:
		_spin += delta
		if _spin > 0:
			pivot.rotation.y += spin_speed * delta
	if ring.material_override is StandardMaterial3D:
		(ring.material_override as StandardMaterial3D).emission_energy_multiplier = 1.3 + 0.5 * sin(_bob_t * 2.5)
