extends CharacterBody3D
## Personagem de um jogador. Quem controla é o computador do próprio jogador (autoridade);
## os outros recebem posição e estado pelo MultiplayerSynchronizer.

const ModelSlot := preload("res://scripts/model_slot.gd")

const KITS := {
	"devorador": preload("res://scripts/kits/devorador.gd"),
	"palito": preload("res://scripts/kits/palito.gd"),
	"tatame": preload("res://scripts/kits/tatame.gd"),
	"raquetador": preload("res://scripts/kits/raquetador.gd"),
	"eclipse": preload("res://scripts/kits/eclipse.gd"),
	"joelho": preload("res://scripts/kits/joelho.gd"),
	"prompt": preload("res://scripts/kits/prompt.gd"),
	"elimar": preload("res://scripts/kits/elimar.gd"),
	"mister": preload("res://scripts/kits/mister.gd"),
	"ceo": preload("res://scripts/kits/ceo.gd"),
}

const SPEED := 6.0
const ROLL_SPEED := 15.0
const ROLL_TIME := 0.28
const ROLL_COOLDOWN := 1.2
const ATTACK_COOLDOWN := 0.45
const ATTACK_RANGE := 2.3
const ATTACK_ARC := 0.45 # cosseno mínimo (~63° para cada lado)
const BASE_DAMAGE := 5.0
const HIT_INVULNERABILITY := 0.5
const REVIVE_TIME := 3.0
const REVIVE_RADIUS := 2.5
# Sensação de controle
const ACCEL := 55.0 # m/s² para chegar na velocidade
const DECEL := 40.0 # m/s² para parar
const TURN_SPEED := 13.0 # quão rápido o corpo gira (rad/s, suavizado)
const LOCK_RANGE := 8.0 # distância máxima da mira automática
const LOCK_CURSOR := 3.0 # inimigo a até isso do cursor vira alvo
const LOCK_CONE := 0.7 # ou dentro deste cone (cosseno) na direção do mouse
const COMBAT_FACE_TIME := 0.7 # depois de atacar, continua olhando o alvo

var world: Node3D
var peer_id := 1
var character_id := "devorador"
var display_name := "Jogador"
var max_hp := 20.0

# ----- Estado sincronizado (escrito só pela autoridade) -----
var hp := 20.0
var downed := false
var visual_scale := 1.0
var invisible := false
var claws := false
var golpe_n := 1 # 1º, 2º ou 3º golpe da sequência (todo mundo vê a animação certa)
var _golpe: Node # golpe_anim.gd
var claws_big := false # Garras Gigantes do Palito
var weapon_look := "" # arma vestida ("espada:raro"); todo mundo vê na mão
var _weapon_shown := "-"
var _weapon_node: Node3D
var _onda_hits := 0 # Martelo do Guardião
# Expansão de habilidades (scripts/kits/expansao.gd)
var _hd_time := 0.0 # avanço rápido
var _hd_vel := Vector3.ZERO
var _hd_dmg := 0.0
var _hd_flags := {}
var _hd_hits := {}
var _hd_ghost := false
var _guard_n := 0 # guarda: quantos golpes ainda desvia/segura
var _guard_t := 0.0
var _guard_mode := ""
var _guard_caught := 0 # Coroa Sem Luz: projéteis guardados
var _store_t := 0.0 # Devolução Calórica: guarda o dano recebido
var stored_damage := 0.0
var _next := {} # próximo ataque básico turbinado {dmg, flags, reach, t, fx}
var _resist_t := 0.0 # firme: não é empurrado, puxado nem fica lento
var hab_on_hit: Callable # chamado a cada golpe (com o monstro) enquanto hab_on_hit_t > 0
var hab_on_hit_t := 0.0
var hab_on_kill: Callable
var hab_on_kill_t := 0.0
# SB-Poderes (scripts/kits/poderes.gd)
var hab_guard_fn: Callable # guarda com reação própria: fn(from_pos)
var _guard_front := false # só segura golpes que vêm pela frente
var hab_on_shield_break: Callable # chamado uma vez quando o escudo acaba de quebrar
var hab_on_shield_break_t := 0.0
## Defesas novas: muda o dano que chega (depois da defesa, antes do escudo). fn(dano, de_onde, dano_cru) -> dano.
var hab_dmg_fn: Callable
var hab_dmg_t := 0.0
var hab_oil_t := 0.0 # Óleo de Junta: rolada dura 30% mais
var _guardian := "" # Professor da Turma: nome do jogador que leva parte do seu dano
var _guardian_v := 0.0
var _guardian_t := 0.0
var hits_taken := 0 # golpes recebidos (Lixa de Bolso confere se apanhou)
var attack_tick := 0
var tech_tick := 0 # sobe a cada técnica usada (para animação/efeito em todos)
var special_tick := 0 # sobe a cada especial usado
var eat_tick := 0 # sobe a cada comida pega
var kills_seen := 0 # monstros que o grupo derrubou nesta fase (o tutorial usa)
var slot_used := {"q": 0, "r": 0, "e": 0} # quantas vezes cada tecla de habilidade funcionou (o tutorial usa)
var rolls_done := 0 # quantas vezes rolou (o tutorial usa)
var nivel := 1 # nível do personagem (sistema de melhorias)
var level_tick := 0 # sobe a cada nível ganho (efeito em todos)
var sorte := 0.0 # Colar da Sorte (o anfitrião usa pra sortear drops)
var revive_progress := 0.0
var rolling := false
var escudo := 0.0 # absorve dano antes da vida (Mister, Elimar)
var air_height := 0.0 # no ar (Joelhada Orbital)
var buff_tick := 0 # sobe quando recebe um buff de aliado (efeito em todos)

# ----- Só na autoridade -----
var kit: RefCounted
var aim_dir := Vector3.FORWARD
var aim_point := Vector3.ZERO # ponto do chão sob o mouse (ou o alvo travado)
var roll_cd := 0.0
var rolls_left := 1 # esquivas guardadas (Palito tem 2)
var dash_velocity := Vector3.ZERO # usado pelos kits (Barrigada, Manicure)
var _roll_time := 0.0
var _roll_dir := Vector3.ZERO
var _attack_cd := 0.0
var _invuln := 0.0
var _knock := Vector3.ZERO
var _walk_vel := Vector3.ZERO
var _slow_time := 0.0 # preso na teia
var _root_time := 0.0 # preso num quadro (Moldura Vazia / Curador): não anda nem rola
var _poison_left := 0 # veneno do Atirador (segundos)
var _poison_tick := 0.0
var _combat_time := 0.0
var _face_dir := Vector3.FORWARD
var target_enemy: Node3D # alvo travado pela mira (só no dono do personagem)
var _buffs := {} # tipo → [valor, tempo] (velocidade, dano), dados por aliados
var _escudo_time := 0.0

# ----- Visual -----
var visual: Node3D
var _body_mat: StandardMaterial3D
var _detail_mat: StandardMaterial3D
var _swing: MeshInstance3D
var _claws_node: Node3D
var _name_label: Label
var _placeholder: Node3D
var _slot: Node3D
var _model_claws: Node3D
var _claws_base := Vector3.ONE
var _shown_attack_tick := 0
var _shown_tech_tick := 0
var _shown_special_tick := 0
var _shown_eat_tick := 0
var _was_rolling := false
var _last_hp := 20.0
var _last_pos := Vector3.ZERO
var _swing_time := 0.0
const TRAIL_TIME := 0.22 # rastro da arma: arco que varre na frente e some
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _trail_side := 1.0
var _hp_heard := 20.0
var _roll_heard := false
var _flop_time := -1.0 # barrigada no chão do Rodízio (animação feita no código)
var _shield_node: MeshInstance3D
var _shown_buff_tick := 0

## Acessórios provisórios que deixam cada um reconhecível até chegar o modelo do Codex.
func _build_props(h: float, r: float) -> void:
	var glow := func(c: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.4
		return m
	match character_id:
		"eclipse":
			# capuz escuro e lua crescente nas costas
			var hood := MeshInstance3D.new()
			var hm := CylinderMesh.new()
			hm.top_radius = 0.05
			hm.bottom_radius = 0.36
			hm.height = 0.55
			hm.material = _detail_mat
			hood.mesh = hm
			hood.position = Vector3(0, h + 0.42, 0.04)
			_placeholder.add_child(hood)
			var moon := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.22
			tm.outer_radius = 0.3
			tm.material = glow.call(Color(0.8, 0.75, 1.0))
			moon.mesh = tm
			moon.rotation.x = PI / 2
			moon.position = Vector3(0, h * 0.75, r + 0.12)
			_placeholder.add_child(moon)
		"joelho":
			for side in [-1, 1]:
				var knee := MeshInstance3D.new()
				var km := BoxMesh.new()
				km.size = Vector3(0.2, 0.26, 0.14)
				km.material = glow.call(Color(0.95, 0.8, 0.15)) if side == 1 else _detail_mat
				knee.mesh = km
				knee.position = Vector3(0.16 * side, 0.4, -r - 0.02)
				_placeholder.add_child(knee)
		"prompt":
			var pencil := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.0
			pm.bottom_radius = 0.07
			pm.height = 0.9
			pm.material = glow.call(Color(0.2, 0.9, 0.85))
			pencil.mesh = pm
			pencil.rotation.x = -PI / 2
			pencil.position = Vector3(0.42, h * 0.55, -0.45)
			_placeholder.add_child(pencil)
		"elimar":
			var shaker := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.07
			sm.bottom_radius = 0.1
			sm.height = 0.34
			var metal := StandardMaterial3D.new()
			metal.albedo_color = Color(0.85, 0.87, 0.9)
			metal.metallic = 0.9
			metal.roughness = 0.25
			sm.material = metal
			shaker.mesh = sm
			shaker.position = Vector3(0.42, h * 0.6, -0.2)
			_placeholder.add_child(shaker)
		"mister":
			var mega := MeshInstance3D.new()
			var mm := CylinderMesh.new()
			mm.top_radius = 0.06
			mm.bottom_radius = 0.2
			mm.height = 0.45
			mm.material = glow.call(Color(0.95, 0.78, 0.2))
			mega.mesh = mm
			mega.rotation.x = -PI / 2
			mega.position = Vector3(0.4, h * 0.7, -0.35)
			_placeholder.add_child(mega)

func setup(w: Node3D, data: Dictionary) -> void:
	world = w
	peer_id = data["id"]
	character_id = data["c"] if Data.is_playable(data["c"]) else "devorador"
	display_name = data["n"]
	position = data["p"]
	set_multiplayer_authority(peer_id)
	add_to_group("players")
	collision_layer = 2
	collision_mask = 1 | 4
	_build_body()
	_build_sync()
	if KITS.has(character_id):
		kit = KITS[character_id].new(self)

func _build_body() -> void:
	var info := Data.character(character_id)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.7
	shape.shape = capsule
	shape.position = Vector3(0, 0.85, 0)
	add_child(shape)

	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	_placeholder = Node3D.new()
	_placeholder.name = "Provisorio"
	visual.add_child(_placeholder)
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = info["cor"]
	_body_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_detail_mat = StandardMaterial3D.new()
	_detail_mat.albedo_color = info["cor2"]
	_detail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Silhuetas provisórias até a arte chegar: Devorador largo, Palito fino e alto.
	const SILHUETAS := {"devorador": [0.55, 1.3], "palito": [0.28, 1.5], "tatame": [0.42, 1.35], "raquetador": [0.32, 1.4],
		"eclipse": [0.3, 1.45], "joelho": [0.4, 1.4], "prompt": [0.33, 1.35], "elimar": [0.38, 1.35], "mister": [0.36, 1.42], "ceo": [0.36, 1.42]}
	var sil: Array = SILHUETAS.get(character_id, [0.35, 1.4])
	var body_radius: float = sil[0]
	var body_height: float = sil[1]
	var body := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = body_radius
	capsule_mesh.height = max(body_height, body_radius * 2.0)
	capsule_mesh.material = _body_mat
	body.mesh = capsule_mesh
	body.position = Vector3(0, body_height / 2.0, 0)
	_placeholder.add_child(body)

	var band := MeshInstance3D.new()
	var band_mesh := CylinderMesh.new()
	band_mesh.top_radius = body_radius + 0.03
	band_mesh.bottom_radius = body_radius + 0.03
	band_mesh.height = 0.18
	band_mesh.material = _detail_mat
	band.mesh = band_mesh
	band.position = Vector3(0, body_height * 0.45, 0)
	_placeholder.add_child(band)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.3
	head_mesh.height = 0.6
	head_mesh.material = _body_mat
	head.mesh = head_mesh
	head.position = Vector3(0, body_height + 0.25, 0)
	_placeholder.add_child(head)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color.WHITE
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side in [-1, 1]:
		var eye := MeshInstance3D.new()
		var eye_mesh := BoxMesh.new()
		eye_mesh.size = Vector3(0.09, 0.12, 0.05)
		eye_mesh.material = eye_mat
		eye.mesh = eye_mesh
		eye.position = Vector3(0.11 * side, body_height + 0.3, -0.27)
		_placeholder.add_child(eye)

	# Garras do Palito (três riscos).
	_claws_node = Node3D.new()
	_claws_node.position = Vector3(0.35, body_height * 0.55, -0.35)
	var claw_mat := StandardMaterial3D.new()
	claw_mat.albedo_color = Color(0.6, 1.0, 1.0)
	claw_mat.emission_enabled = true
	claw_mat.emission = Color(0.3, 0.9, 1.0)
	for i in 3:
		var claw := MeshInstance3D.new()
		var claw_mesh := BoxMesh.new()
		claw_mesh.size = Vector3(0.04, 0.04, 0.5)
		claw_mesh.material = claw_mat
		claw.mesh = claw_mesh
		claw.position = Vector3((i - 1) * 0.09, 0, -0.2)
		_claws_node.add_child(claw)
	_claws_node.visible = false
	visual.add_child(_claws_node)

	_build_props(body_height, body_radius)
	# Bolha do escudo (Mister/Elimar)
	_shield_node = MeshInstance3D.new()
	var bubble := SphereMesh.new()
	bubble.radius = 0.95
	bubble.height = 2.3
	var bubble_mat := StandardMaterial3D.new()
	bubble_mat.albedo_color = Color(0.55, 0.8, 1.0, 0.18)
	bubble_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bubble_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bubble.material = bubble_mat
	_shield_node.mesh = bubble
	_shield_node.position.y = 1.0
	_shield_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_node.visible = false
	visual.add_child(_shield_node)
	# Raquete provisória do Raquetador (cabo + aro).
	if character_id == "raquetador":
		var racket := Node3D.new()
		racket.name = "Raquete"
		racket.position = Vector3(0.42, body_height * 0.55, -0.2)
		racket.rotation.x = -0.6
		var grip := MeshInstance3D.new()
		var grip_mesh := CylinderMesh.new()
		grip_mesh.top_radius = 0.035
		grip_mesh.bottom_radius = 0.035
		grip_mesh.height = 0.35
		grip_mesh.material = _detail_mat
		grip.mesh = grip_mesh
		racket.add_child(grip)
		var head_r := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.17
		torus.outer_radius = 0.21
		var rim := StandardMaterial3D.new()
		rim.albedo_color = Color(0.2, 0.2, 0.25)
		torus.material = rim
		head_r.mesh = torus
		head_r.rotation.z = PI / 2
		head_r.position = Vector3(0, 0.36, 0)
		racket.add_child(head_r)
		_placeholder.add_child(racket)

	# Rastro do golpe.
	_swing = MeshInstance3D.new()
	var swing_mesh := CylinderMesh.new()
	swing_mesh.top_radius = ATTACK_RANGE
	swing_mesh.bottom_radius = ATTACK_RANGE
	swing_mesh.height = 0.04
	swing_mesh.radial_segments = 24
	var swing_mat := StandardMaterial3D.new()
	swing_mat.albedo_color = Color(1, 1, 1, 0.25)
	swing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	swing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	swing_mesh.material = swing_mat
	_swing.mesh = swing_mesh
	_swing.position = Vector3(0, 0.6, -ATTACK_RANGE * 0.45)
	_swing.scale = Vector3(1, 1, 0.5)
	_swing.visible = false
	visual.add_child(_swing)
	_trail_mesh = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.mesh = _trail_mesh
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tm.vertex_color_use_as_albedo = true
	_trail.material_override = tm
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)

	# Arte do Codex: res://assets/personagens/<id>/<id>.glb
	_slot = ModelSlot.new()
	_slot.name = "Modelo"
	visual.add_child(_slot)
	if _slot.load_for("personagens", character_id):
		_placeholder.visible = false
		_model_claws = _slot.part("Garras")
		if _model_claws:
			_claws_base = _model_claws.scale
		if preload("res://scripts/golpe_anim.gd").SEQUENCIA.has(character_id):
			_golpe = preload("res://scripts/golpe_anim.gd").new()
			_golpe.name = "Golpe"
			_golpe.speed = 0.75 if character_id == "joelho" else 1.0 # Joelho: devagar e pesado
			_golpe.trocar_lados = character_id == "devorador" # soco de direita de verdade
			add_child(_golpe)
			_golpe.setup(_slot.model)

	# Texto rasterizado no canvas, depois da imagem 3D. O painel pertence ao jogador.
	var names := CanvasLayer.new()
	names.layer = 0
	add_child(names)
	_name_label = Label.new()
	names.add_child(_name_label)
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.text = display_name
	_name_label.add_theme_font_size_override("font_size", 19)
	_name_label.add_theme_constant_override("outline_size", 6)
	_name_label.add_theme_color_override("font_outline_color", Color("080e1e"))
	_name_label.add_theme_color_override("font_color", info["cor"].lerp(Color.WHITE, 0.65))
	process_priority = 10

func _process(_dt: float) -> void:
	if not is_instance_valid(_name_label): return
	var camera := get_viewport().get_camera_3d()
	var point := global_position + Vector3.UP * ((1.1 if downed else 2.42) * visual_scale)
	_name_label.visible = is_visible_in_tree() and (not invisible or is_local()) and camera != null and not camera.is_position_behind(point)
	if not _name_label.visible: return
	var at := camera.unproject_position(point)
	_name_label.reset_size()
	var top_left := at - Vector2(_name_label.size.x * 0.5, _name_label.size.y + 4)
	var stretch := _name_label.get_screen_transform() * _name_label.get_transform().affine_inverse()
	_name_label.position = stretch.affine_inverse() * (stretch * top_left).round()


func _build_sync() -> void:
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var cfg := SceneReplicationConfig.new()
	for prop in [":position", ":rotation"]:
		cfg.add_property(NodePath(prop))
		cfg.property_set_replication_mode(NodePath(prop), SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	for prop in [":hp", ":downed", ":visual_scale", ":invisible", ":claws", ":claws_big", ":weapon_look", ":attack_tick", ":golpe_n", ":tech_tick", ":special_tick", ":eat_tick", ":revive_progress", ":rolling", ":max_hp", ":nivel", ":level_tick", ":sorte", ":escudo", ":air_height", ":buff_tick"]:
		cfg.add_property(NodePath(prop))
		cfg.property_set_replication_mode(NodePath(prop), SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	sync.replication_config = cfg
	add_child(sync)
	sync.set_multiplayer_authority(peer_id) # filho criado depois não herda: sem isso o anfitrião manda na posição do cliente

func is_alive() -> bool:
	return not downed

func is_local() -> bool:
	return is_multiplayer_authority()

func toast(text: String) -> void:
	if is_local() and world:
		world.show_toast(text)

# ---------- Laço ----------

func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_control(delta)
	_update_visuals(delta)

func _control(delta: float) -> void:
	if not world._ended and not world.hub:
		Stats.add(character_id, "tempo", delta)
	var max_rolls: int = kit.roll_charges() if kit else 1
	if rolls_left < max_rolls:
		roll_cd = max(0.0, roll_cd - delta)
		if roll_cd <= 0:
			rolls_left += 1
			if rolls_left < max_rolls:
				roll_cd = ROLL_COOLDOWN
	else:
		roll_cd = 0.0
	_attack_cd = max(0.0, _attack_cd - delta)
	_invuln = max(0.0, _invuln - delta)
	_tick_hab(delta)
	_slow_time = max(0.0, _slow_time - delta)
	_root_time = max(0.0, _root_time - delta)
	if _poison_left > 0 and not downed:
		_poison_tick -= delta
		if _poison_tick <= 0:
			_poison_tick = 1.0
			_poison_left -= 1
			_lose_hp(1.0, Color(0.6, 1.0, 0.3))
	_knock = _knock.move_toward(Vector3.ZERO, 30.0 * delta)
	for b in _buffs.keys():
		_buffs[b][1] -= delta
		if _buffs[b][1] <= 0:
			_buffs.erase(b)
	if _escudo_time > 0:
		_escudo_time -= delta
		if _escudo_time <= 0:
			escudo = 0.0
	if kit:
		kit.tick(delta)

	if downed:
		_revive_tick(delta)
		velocity = Vector3.ZERO
		move_and_slide()
		return

	var blocked: bool = world.input_blocked or world.typing()
	var move := Vector3.ZERO
	_update_swim(delta)
	if not blocked:
		var input := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
		move = Vector3(input.x, 0, input.y)
		_update_aim(world.mouse_ground())

		if swimming:
			if Input.is_action_just_pressed("atacar") or Input.is_action_just_pressed("rolar") or Input.is_action_just_pressed("tecnica"):
				if _swim_hint <= 0.0:
					toast("Nadando: não dá pra lutar nem rolar na água")
					_swim_hint = 4.0
		elif Input.is_action_just_pressed("rolar"):
			start_roll(move)
		if not swimming:
			if Input.is_action_pressed("atacar") and not world._story_panel.visible and not world.melhorias_open():
				attack()
			if Input.is_action_just_pressed("tecnica") and kit:
				kit.use_slot("q")
			if Input.is_action_just_pressed("habilidade2") and kit:
				kit.use_slot("r")
			if Input.is_action_just_pressed("especial") and kit:
				kit.use_slot("e")

	if _roll_time > 0:
		_roll_time -= delta
		velocity = _roll_dir * ROLL_SPEED * (kit.roll_speed_mult() if kit else 1.0)
		if _roll_time <= 0:
			rolling = false
	elif _hd_time > 0:
		velocity = _hd_vel
	elif dash_velocity != Vector3.ZERO:
		velocity = dash_velocity
	else:
		var speed_mult: float = (kit.speed_mult() if kit else 1.0) * (1.0 + Itens.stat(character_id, "velocidade") + buff("velocidade")) * Prog.speed_mult(character_id) * Dev.speed()
		if _slow_time > 0:
			speed_mult *= 0.5
		if _root_time > 0:
			speed_mult = 0.0
		speed_mult *= world.terrain_speed(position) # borda do penhasco: se esgueirando
		var wanted := move.limit_length(1.0) * SPEED * speed_mult
		var rate := ACCEL if wanted.length() > _walk_vel.length() else DECEL
		_walk_vel = _walk_vel.move_toward(wanted, rate * delta)
		velocity = _walk_vel
	if _resist_t > 0:
		_knock = Vector3.ZERO
	if _roll_time > 0 or dash_velocity != Vector3.ZERO or _hd_time > 0:
		_walk_vel = Vector3(velocity.x, 0, velocity.z).limit_length(SPEED)
	velocity += _knock
	velocity.y = 0
	move_and_slide()
	position.y = world.ground_y(position) # relevo do mapa aberto (masmorra = 0)
	if swimming:
		position.y += sin(Time.get_ticks_msec() * 0.004 + peer_id) * 0.06 # boiando

	_combat_time = max(0.0, _combat_time - delta)
	_update_facing(move, delta)

# ---------- Nado (mar perto da costa no mapa aberto) ----------

var swimming := false
var _swim_hint := 0.0
var _swim_ring: MeshInstance3D

func _update_swim(delta: float) -> void:
	_swim_hint = maxf(0.0, _swim_hint - delta)
	var now: bool = world.terreno != "" and world.swimming_at(position)
	if now != swimming:
		swimming = now
		if now:
			if is_multiplayer_authority() and not Data.get_meta("nadou", false):
				Data.set_meta("nadou", true)
				toast("Nadando! Devagar, e sem lutar. Pegue os barris boiando.")
			world.fx_named("bola_impacto", Vector3(position.x, -0.3, position.z), 1.2, Color(0.85, 0.95, 1.0, 0.8), 0.4)
			Fx.burst("agua", Vector3(position.x, 0.0, position.z), Color(0, 0, 0, 0), 1.4)
			_roll_time = 0.0
			rolling = false
	if swimming and _swim_ring == null:
		_swim_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.55
		torus.outer_radius = 0.7
		_swim_ring.mesh = torus
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.9, 0.97, 1.0, 0.7)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_swim_ring.material_override = m
		_swim_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_swim_ring.top_level = true
		add_child(_swim_ring)
	if _swim_ring:
		_swim_ring.visible = swimming
		if swimming:
			var k := 1.0 + fmod(Time.get_ticks_msec() * 0.001, 1.2) * 0.5
			_swim_ring.global_position = Vector3(position.x, -0.3, position.z)
			_swim_ring.scale = Vector3(k, 0.3, k)
			(_swim_ring.material_override as StandardMaterial3D).albedo_color.a = 0.75 - (k - 1.0) * 1.2

## Mira: o mouse aponta, e se tiver monstro perto do cursor a mira trava nele.
func _update_aim(mouse_point: Vector3) -> void:
	var to_mouse := mouse_point - position
	to_mouse.y = 0
	var mouse_dir := to_mouse.normalized() if to_mouse.length() > 0.2 else aim_dir
	aim_point = Vector3(mouse_point.x, 0, mouse_point.z)
	target_enemy = null
	var best := INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_alive():
			continue
		var to: Vector3 = enemy.position - position
		to.y = 0
		var dist := to.length()
		if dist > LOCK_RANGE or dist < 0.05:
			continue
		var cursor_dist := Vector3(enemy.position.x - mouse_point.x, 0, enemy.position.z - mouse_point.z).length()
		if cursor_dist > LOCK_CURSOR and mouse_dir.dot(to / dist) < LOCK_CONE:
			continue
		# Prefere o mais perto do cursor, com um empurrãozinho pro mais perto do jogador.
		var score := cursor_dist + dist * 0.35
		if score < best:
			best = score
			target_enemy = enemy
	if target_enemy:
		var to_target := target_enemy.position - position
		to_target.y = 0
		aim_dir = to_target.normalized()
	else:
		aim_dir = mouse_dir

## Para onde o corpo olha: o alvo quando está lutando, senão para onde anda.
func _update_facing(move: Vector3, delta: float) -> void:
	var fighting := _combat_time > 0 or target_enemy != null or dash_velocity != Vector3.ZERO
	if _roll_time > 0:
		_face_dir = _roll_dir
	elif fighting or move.length() < 0.1:
		_face_dir = aim_dir if fighting or Input.is_action_pressed("atacar") else _face_dir
	else:
		_face_dir = move.normalized()
	var wanted := atan2(-_face_dir.x, -_face_dir.z)
	rotation.y = lerp_angle(rotation.y, wanted, 1.0 - exp(-TURN_SPEED * delta))

## Vira na hora para o alvo (ataques e habilidades não podem sair de lado).
func face_aim_now() -> void:
	_face_dir = aim_dir
	rotation.y = atan2(-aim_dir.x, -aim_dir.z)
	_combat_time = COMBAT_FACE_TIME

func start_roll(move: Vector3) -> void:
	if rolls_left <= 0 or downed or _roll_time > 0 or _root_time > 0:
		return
	if roll_cd <= 0:
		roll_cd = ROLL_COOLDOWN
	rolls_left -= 1
	rolls_done += 1
	if Itens.has_effect(character_id, "campeao"):
		_buffs["dano"] = [max(0.4, buff("dano")), 3.0]
	_roll_dir = move.normalized() if move.length() > 0.1 else aim_dir
	_roll_time = ROLL_TIME * (1.3 if hab_oil_t > 0 else 1.0)
	rolling = true

## Ataque corpo a corpo: quem bate calcula quem acertou e avisa o anfitrião.
func attack() -> void:
	if _attack_cd > 0 or downed or rolling:
		return
	var cd_mult: float = kit.attack_cooldown_mult() if kit else 1.0
	_attack_cd = ATTACK_COOLDOWN * cd_mult / (1.0 + Itens.stat(character_id, "vel_ataque") + buff("vel_ataque"))
	attack_tick += 1
	face_aim_now()
	var damage := BASE_DAMAGE
	var flags := {}
	if kit:
		damage = damage * kit.damage_mult() + kit.flat_bonus()
		flags = kit.hit_flags()
		golpe_n = kit.next_golpe(preload("res://scripts/golpe_anim.gd").SEQUENCIA.get(character_id, [1, 2, 3]).size())
		kit.on_attack()
	# próximo ataque turbinado: vale pra qualquer ataque (o bônus de dano entra em cada acerto, sem multiplicador do kit)
	var reach_extra := 0.0
	if not _next.is_empty():
		flags = flags.duplicate()
		flags.merge(_next.get("flags", {}), true)
		if float(_next.get("dmg", 0.0)) != 0.0:
			flags["bonus"] = float(_next.get("dmg", 0.0))
		reach_extra = float(_next.get("reach", 0.0))
		if _next.has("fx"):
			Net.call_all(world, "fx_named", [_next["fx"], position + aim_dir * 1.5, 1.6, _next.get("cor", Color.WHITE), 0.35])
		_next = {}
	if kit and kit.custom_attack(damage, flags):
		return
	var reach: float = ATTACK_RANGE * max(1.0, visual_scale) + reach_extra
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_alive():
			continue
		var to: Vector3 = enemy.position - position
		to.y = 0
		var dist := to.length()
		if dist > reach + enemy.radius:
			continue
		if dist > 0.3 and aim_dir.dot(to / dist) < ATTACK_ARC:
			continue
		if dist > 0.6 and not world.has_line_of_sight(position, enemy.position): # não bate através de parede
			continue
		hit_enemy(enemy, damage, to.normalized() if dist > 0.01 else aim_dir, 4.0, flags)

# ---------- Expansão de habilidades: peças usadas por scripts/kits/expansao.gd ----------

## Avanço rápido: anda "speed" m/s por "time" s; bate uma vez em cada monstro no caminho.
## ghost = nada te acerta durante o avanço.
func hab_dash(dir: Vector3, speed: float, time: float, dmg := 0.0, flags := {}, ghost := false) -> void:
	dir.y = 0
	if dir.length() < 0.1:
		dir = aim_dir
	_hd_vel = dir.normalized() * speed
	_hd_time = time
	_hd_dmg = dmg
	_hd_flags = flags
	_hd_hits = {}
	_hd_ghost = ghost

## Guarda: os próximos n golpes são desviados/segurados por "time" s.
## modos: esquiva (desvia e corta), contra (desvia e derruba), engolir (vira comida),
## coroa (guarda até 3 e devolve no fim), bloqueio (só segura), pacto (o próximo golpe vem pela metade)
func hab_guard(n: int, time: float, mode: String) -> void:
	_guard_n = n
	_guard_t = time
	_guard_mode = mode
	_guard_caught = 0

## Guarda com reação própria (Voleio, Amortecedor, Defesa de Quadril). front_only = só golpes pela frente.
func hab_guard_custom(n: int, time: float, fn: Callable, front_only := false) -> void:
	hab_guard(n, time, "fn")
	hab_guard_fn = fn
	_guard_front = front_only

func _from_front(from_pos: Vector3) -> bool:
	var to := from_pos - position
	to.y = 0
	return to.length() < 0.05 or aim_dir.dot(to.normalized()) > 0.2

## Defesa nova com reação ao dano (Blindagem, Recarga Hidráulica, Soneca, Bater no Tatame...).
func hab_damage_fn(time: float, fn: Callable) -> void:
	hab_dmg_fn = fn
	hab_dmg_t = time

## Professor da Turma: o anfitrião liga este jogador a um guarda-costas.
@rpc("any_peer", "reliable")
func set_guardian(guard_name: String, value: float, time: float) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1:
		return
	_guardian = guard_name
	_guardian_v = clampf(value, 0.0, 0.5)
	_guardian_t = clampf(time, 0.0, 8.0)
	toast("Protegido pelo Mestre por %d s" % int(_guardian_t))

## Dano que o protegido mandou pra cá (ainda passa pela defesa e pelos 15% da faixa).
@rpc("any_peer", "reliable")
func take_shared(amount: float, from_pos: Vector3) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed:
		return
	var keep := _invuln
	var g := _guardian_t
	_invuln = 0.0
	_guardian_t = 0.0 # o dano dividido não volta a ser dividido
	take_damage(amount, from_pos)
	_invuln = keep
	_guardian_t = g

## Resposta do anfitrião a um poder (reembolso do Cupom, Ctrl + Z...).
## Voz gravada de uma habilidade (ex.: o Kiai do Mestre do Tatame): toca em todo mundo, saindo do herói.
@rpc("any_peer", "reliable")
func play_voice(sound: String, volume := 1.0) -> void:
	last_grito = sound
	Som.play(sound, position, volume, 0.03)

@rpc("any_peer", "reliable")
func hab_feedback(kind: String, value: float) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or kit == null:
		return
	preload("res://scripts/kits/poderes.gd").feedback(kit, kind, value)

func hab_store(time: float) -> void:
	_store_t = time
	stored_damage = 0.0

func hab_next(bonus: Dictionary, time: float) -> void:
	_next = bonus.duplicate()
	_next["t"] = time

func hab_resist(time: float) -> void:
	_resist_t = time
	_slow_time = 0.0
	_knock = Vector3.ZERO

func has_next_bonus() -> bool:
	return not _next.is_empty()

func _tick_hab(delta: float) -> void:
	if _hd_time > 0:
		_hd_time -= delta
		if _hd_dmg > 0 or not _hd_flags.is_empty():
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.is_alive() and not _hd_hits.has(e.name) and e.position.distance_to(position) <= 1.2 + e.radius:
					_hd_hits[e.name] = true
					hit_enemy(e, _hd_dmg, _hd_vel.normalized(), 6.0, _hd_flags.duplicate())
	_guard_t = max(0.0, _guard_t - delta)
	if _guard_t <= 0 and _guard_mode == "coroa" and _guard_caught > 0:
		_coroa_release()
	if _guard_t <= 0:
		_guard_n = 0
		_guard_mode = ""
	_resist_t = max(0.0, _resist_t - delta)
	hab_on_hit_t = max(0.0, hab_on_hit_t - delta)
	hab_on_kill_t = max(0.0, hab_on_kill_t - delta)
	hab_on_shield_break_t = max(0.0, hab_on_shield_break_t - delta)
	hab_dmg_t = max(0.0, hab_dmg_t - delta)
	hab_oil_t = max(0.0, hab_oil_t - delta)
	_guardian_t = max(0.0, _guardian_t - delta)
	if not _next.is_empty():
		_next["t"] = float(_next["t"]) - delta
		if float(_next["t"]) <= 0:
			_next = {}
	if _store_t > 0:
		_store_t -= delta

func _nearest_enemy(to: Vector3, max_dist: float) -> Node:
	var best: Node = null
	var best_d := max_dist
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive():
			var d: float = e.position.distance_to(to)
			if d < best_d:
				best_d = d
				best = e
	return best

func _guard_block(from_pos: Vector3) -> void:
	_guard_n -= 1
	_invuln = 0.35
	var foe := _nearest_enemy(from_pos, 4.0)
	match _guard_mode:
		"esquiva":
			world.fx_text(position, "ESQUIVOU", Color(0.5, 1, 1))
			var side := aim_dir.cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0)
			hab_dash(side, 14.0, 0.12)
			if foe:
				hit_enemy(foe, 4.0, (foe.position - position).normalized(), 3.0, {"sangrar": true})
		"contra":
			world.fx_text(position, "CONTRA-ATAQUE!", Color(1, 0.9, 0.4))
			if foe:
				hit_enemy(foe, 6.0, (foe.position - position).normalized(), 9.0, {"atordoar": 1.5})
		"engolir":
			world.fx_text(position, "ENGOLIU!", Color(1, 0.7, 0.3))
			if kit and "charges" in kit:
				kit.charges = mini(kit.charges + 1, 10)
		"coroa":
			_guard_caught += 1
			world.fx_text(position, "ABSORVIDO %d" % _guard_caught, Color(0.7, 0.5, 1))
			if _guard_n <= 0:
				_coroa_release()
		_:
			world.fx_text(position, "BLOQUEADO", Color(0.7, 0.85, 1))
	Net.call_all(world, "fx_named", ["guarda_" + _guard_mode + "_quebra", position, 1.2, Color(0.8, 0.8, 1, 0.8), 0.3])

func _coroa_release() -> void:
	var n := _guard_caught
	_guard_caught = 0
	_guard_mode = ""
	for i in n:
		var foe := _nearest_enemy(position, 12.0)
		if foe:
			Net.call_all(world, "fx_named", ["coroa_explosao", foe.position, 1.2, Color(0.6, 0.4, 1, 0.9), 0.35])
			hit_enemy(foe, 6.0, (foe.position - position).normalized(), 4.0, {})

func hit_enemy(enemy: Node, damage: float, dir: Vector3, knockback: float, flags: Dictionary = {}) -> void:
	if flags.has("bonus"):
		damage += float(flags["bonus"])
		flags = flags.duplicate()
		flags.erase("bonus")
	damage *= damage_scale()
	var fx_list := Itens.effects(character_id)
	if not fx_list.is_empty():
		flags = flags.duplicate()
		if "sangue" in fx_list:
			flags["sangrar"] = true
		if "gelo" in fx_list:
			flags["lento"] = max(float(flags.get("lento", 0.0)), 2.0)
		if "onda" in fx_list:
			_onda_hits += 1
			if _onda_hits >= 4:
				_onda_hits = 0
				_item_blast(enemy.position, 2.5, 4.0, "chefe_onda", Color(0.9, 0.8, 0.5, 0.8), enemy)
		if "brasa" in fx_list and randf() < 0.2:
			_item_blast(enemy.position, 2.0, 5.0, "coroado_explosao", Color(1, 0.5, 0.15, 0.9), enemy)
	var crit := Prog.crit_chance(character_id) + (0.15 if "sombra" in fx_list else 0.0)
	if randf() < crit:
		damage *= 2.0 # Golpe Crítico (árvore de habilidades)
		flags = flags.duplicate()
		flags["critico"] = true
	if world.in_zone("apagao", enemy.position) or world.in_zone("apagao", position):
		damage *= 1.2 # no escuro do Eclipse todo mundo bate mais forte
	if is_multiplayer_authority():
		Stats.add(character_id, "dano_causado", damage)
		Stats.add(character_id, "maior_golpe", damage)
	Net.call_host(enemy, "take_hit", [damage, dir, knockback, peer_id, flags])
	if not flags.get("cerveja", false): # a poça de cerveja não trava a tela a cada tique
		_hitstop(flags.get("critico", false) or damage >= 10.0)
	if hab_on_hit_t > 0 and hab_on_hit.is_valid():
		hab_on_hit.call(enemy)
	if kit:
		kit.on_hit(enemy, damage, flags)

## Explosão de item único em volta do alvo (não conta de novo como golpe).
func _item_blast(center: Vector3, radius: float, dmg: float, effect: String, color: Color, skip: Node) -> void:
	Net.call_all(world, "fx_named", [effect, center, radius, color, 0.4])
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != skip and e.is_alive() and e.position.distance_to(center) <= radius + e.radius:
			var away: Vector3 = e.position - center
			away.y = 0
			Net.call_host(e, "take_hit", [dmg * damage_scale(), away.normalized() if away.length() > 0.01 else aim_dir, 3.0, peer_id, {}])

## Força, equipamentos e buffs de aliados (valem pra tudo, até invocações).
func damage_scale() -> float:
	return Prog.damage_mult(character_id) * (1.0 + Itens.stat(character_id, "dano") + buff("dano")) * Dev.damage()

func buff(kind: String) -> float:
	return float(_buffs[kind][0]) if _buffs.has(kind) else 0.0

## Escudo que absorve dano por um tempo (o maior vale).
func add_shield(amount: float, duration: float) -> void:
	escudo = clampf(max(escudo, amount), 0.0, 40.0)
	_escudo_time = max(_escudo_time, duration)

## Buff mandado pelo anfitrião (Shake de Melancia, Open Bar...).
@rpc("any_peer", "reliable")
func apply_buff(kind: String, value: float, duration: float) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed:
		return
	duration = clampf(duration, 0.0, 20.0)
	match kind:
		"escudo":
			add_shield(clampf(value, 0.0, 20.0), duration)
		"limpar":
			_slow_time = 0.0
			_poison_left = 0
		"velocidade", "dano", "vel_ataque", "defesa":
			value = clampf(value, 0.0, 0.6)
			if value >= buff(kind):
				_buffs[kind] = [value, duration]
		_:
			return
	buff_tick += 1

# ---------- Recebidos pela rede (rodam na autoridade) ----------

@rpc("any_peer", "reliable")
func take_damage(amount: float, from_pos: Vector3) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1:
		return
	if downed or rolling or _invuln > 0 or Dev.god or _hd_ghost and _hd_time > 0:
		return
	if _guard_n > 0 and _guard_t > 0 and _guard_mode == "fn":
		if not _guard_front or _from_front(from_pos):
			_guard_n -= 1
			_invuln = 0.35
			if _guard_n <= 0:
				_guard_t = 0.0
			world.fx_text(position, "BLOQUEADO", Color(0.7, 0.85, 1))
			if hab_guard_fn.is_valid():
				hab_guard_fn.call(from_pos)
			return
	elif _guard_n > 0 and _guard_t > 0 and _guard_mode != "pacto":
		_guard_block(from_pos)
		return
	_invuln = HIT_INVULNERABILITY
	hits_taken += 1
	var raw: float = amount * world.enemy_damage_scale()
	if _guardian_t > 0 and _guardian != "":
		var share := amount * _guardian_v
		amount -= share
		Net.call_host(world, "request_share", [_guardian, share, from_pos])
	amount *= world.enemy_damage_scale()
	amount *= 1.0 - buff("defesa")
	if _guard_n > 0 and _guard_t > 0 and _guard_mode == "pacto":
		amount *= 0.5
		_guard_n = 0
		world.fx_text(position, "DIVIDIDO", Color(1, 0.85, 0.3))
	if _store_t > 0:
		stored_damage += amount * 0.7
		amount *= 0.7 # capítulos mais difíceis batem mais forte
	amount *= Prog.damage_taken_mult(character_id) * (1.0 - Itens.stat(character_id, "defesa")) # Proteção e equipamentos
	if kit:
		amount *= kit.damage_taken_mult()
	if hab_dmg_t > 0 and hab_dmg_fn.is_valid():
		amount = float(hab_dmg_fn.call(amount, from_pos, raw))
	if amount <= 0.0:
		return
	if escudo > 0.0:
		var absorbed: float = min(escudo, amount)
		escudo -= absorbed
		amount -= absorbed
		world.fx_text(position, "(%d)" % ceil(absorbed), Color(0.6, 0.85, 1.0))
		if escudo <= 0.0 and hab_on_shield_break_t > 0 and hab_on_shield_break.is_valid():
			hab_on_shield_break_t = 0.0
			hab_on_shield_break.call()
		if amount <= 0.0:
			return
	Stats.add(character_id, "dano_recebido", min(amount, hp))
	hp = max(0.0, hp - amount)
	var away := position - from_pos
	away.y = 0
	if away.length() > 0.01:
		_knock = away.normalized() * 6.0
	world.fx_text(position, "-%d" % ceil(amount), Color(1, 0.3, 0.3))
	world.shake(clampf(amount * 0.03, 0.08, 0.3), position) # a tela treme um pouco quando você apanha
	if kit:
		kit.on_damaged(amount)
	if hp <= 0:
		_go_down()

## Já dentro da cena: aí dá pra saber quem é o dono do personagem.
func _enter_tree() -> void:
	if is_multiplayer_authority() and not Prog.changed.is_connected(_on_progress_changed):
		_apply_progress(true)
		Prog.changed.connect(_on_progress_changed)
		Itens.changed.connect(_on_items_changed)

func _exit_tree() -> void:
	if Prog.changed.is_connected(_on_progress_changed):
		Prog.changed.disconnect(_on_progress_changed)
	if Itens.changed.is_connected(_on_items_changed):
		Itens.changed.disconnect(_on_items_changed)

func _on_items_changed() -> void:
	_apply_progress(false)

func _on_progress_changed(id: String) -> void:
	if id == character_id:
		_apply_progress(false)

# ---------- Níveis e melhorias ----------

## Aplica Vida extra e nível salvos. first = ao entrar na fase (começa com vida cheia).
func _apply_progress(first: bool) -> void:
	var new_max := Prog.max_hp(character_id) + Itens.stat(character_id, "vida") + Dev.extra_hp()
	if first:
		hp = new_max
	elif new_max > max_hp and not downed:
		hp += new_max - max_hp # ganhou vida máxima: ganha a diferença na hora
	max_hp = new_max
	hp = min(hp, max_hp)
	nivel = Prog.nivel(character_id)
	sorte = Itens.stat(character_id, "sorte")
	weapon_look = Itens.weapon_look(character_id)

## XP mandado pelo anfitrião quando um monstro morre.
@rpc("any_peer", "reliable")
func gain_xp(amount: int, my_kill := "", boss := false) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1:
		return
	kills_seen += 1
	if my_kill != "":
		Stats.kill(character_id, my_kill)
	if boss:
		Stats.add(character_id, "chefes")
	if hab_on_kill_t > 0 and hab_on_kill.is_valid():
		hab_on_kill.call()
	if Itens.has_effect(character_id, "vampiro") and not downed and hp < max_hp:
		hp = min(max_hp, hp + 1.0)
	var levels := Prog.add_xp(character_id, amount)
	if levels > 0:
		level_tick += 1
		if not downed:
			hp = max_hp # subir de nível cura tudo
		toast("Subiu para o nível %d! [%s] para melhorar" % [nivel, Data.key_name("melhorias")])
		Net.call_all(world, "fx_named", ["subir_nivel", position, 1.6, Color(1, 0.85, 0.3, 0.9), 0.9])

## Puxão da Sombra Ancestral: arrasta pra perto dela.
@rpc("any_peer", "reliable")
func apply_pull(center: Vector3, force: float) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed or _resist_t > 0:
		return
	var to := center - position
	to.y = 0
	if to.length() > 1.5:
		_knock = to.normalized() * clampf(force, 0.0, 14.0)
	toast("Puxado pras sombras! Role pra fugir do pisão!")

## Vórtice da Fome (Clone do Devorador): puxa devagar enquanto estiver dentro (sem aviso na tela a cada tique).
@rpc("any_peer", "reliable")
func vortex_pull(center: Vector3, force: float) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed or rolling or _resist_t > 0:
		return
	var to := center - position
	to.y = 0
	if to.length() > 0.6:
		_knock = to.normalized() * clampf(force, 0.0, 6.0)

## Teia da Matriarca: metade da velocidade por um tempo.
@rpc("any_peer", "reliable")
func apply_slow(duration: float) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed or _resist_t > 0:
		return
	if _slow_time <= 0:
		toast("Preso na teia!")
	_slow_time = max(_slow_time, duration)

## Moldura Vazia / Curador: preso num quadro (não anda nem rola; ainda dá pra bater e usar habilidades).
@rpc("any_peer", "reliable")
func apply_root(duration: float) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed or _resist_t > 0:
		return
	if _root_time <= 0:
		toast("Preso no quadro! Bata e use habilidades até soltar.")
	_root_time = clampf(max(_root_time, duration), 0.0, 4.0)
	_roll_time = 0.0
	rolling = false

## Borracha Rolante: apaga o escudo e os buffs.
@rpc("any_peer", "reliable")
func apagar_buffs() -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed:
		return
	var tinha := escudo > 0.0 or not _buffs.is_empty()
	escudo = 0.0
	_buffs.clear()
	buff_tick += 1
	toast("A Borracha apagou seu escudo e seus buffs!" if tinha else "Atropelado pela Borracha!")

## Flecha Venenosa do Atirador: 1 de dano por segundo.
@rpc("any_peer", "reliable")
func apply_poison(hits: int) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed:
		return
	if _poison_left <= 0:
		toast("Envenenado! Pegue comida ou vida pra aguentar.")
	_poison_left = clampi(max(_poison_left, hits), 0, 6)
	_poison_tick = 1.0

## Ladrão de Banquete: rouba comida (o Devorador perde cargas, os outros um pouco de vida).
@rpc("any_peer", "reliable")
func get_robbed() -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed:
		return
	if kit and "charges" in kit and kit.charges > 0:
		kit.charges = max(0, kit.charges - 2)
		toast("O Ladrão roubou 2 cargas! Mate ele pra pegar a comida de volta.")
	else:
		_lose_hp(3.0, Color(0.4, 1.0, 0.8))
		toast("O Ladrão roubou sua comida! Mate ele pra pegar de volta.")

## Aviso mandado pelo anfitrião.
@rpc("any_peer", "reliable")
func host_toast(text: String) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1:
		return
	toast(text.left(120))

## Perde vida sem animação de golpe (veneno, roubo). Pode derrubar.
func _lose_hp(amount: float, color: Color) -> void:
	if downed or Dev.god:
		return
	Stats.add(character_id, "dano_recebido", min(amount, hp))
	hp = max(0.0, hp - amount)
	world.fx_text(position, "-%d" % ceil(amount), color)
	if hp <= 0:
		_go_down()

@rpc("any_peer", "reliable")
func heal(amount: float) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed:
		return
	hp = min(max_hp, hp + amount)
	world.fx_text(position, "+%d" % ceil(amount), Color(0.4, 1, 0.4))
	Net.call_all(world, "fx_named", ["cura", position, 1.0, Color(0.4, 1, 0.4, 0.8), 0.6])

## Peça de equipamento pega no chão ou dada pelo chefe.
@rpc("any_peer", "reliable")
func receive_item(item: Dictionary) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1:
		return
	item = Itens.sanitize(item)
	if item.is_empty():
		return
	var result := Itens.receive(character_id, item)
	Stats.add(character_id, "itens")
	Som.play("item")
	var text := Itens.full_name(item) + ": " + Itens.describe(item)
	match result:
		"equipou": toast("Equipou %s  [%s] ver itens" % [text, Data.key_name("melhorias")])
		"bolsa": toast("Guardou na bolsa: %s  [%s]" % [text, Data.key_name("melhorias")])
		_: toast("Bolsa cheia! Abra [%s] e jogue algo fora." % Data.key_name("melhorias"))
	world.fx_text(position + Vector3.UP, Itens.RARIDADES[item["raridade"]]["nome"], Itens.RARIDADES[item["raridade"]]["cor"])

@rpc("any_peer", "reliable")
func eat_food(value: int = 1) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1 or downed:
		return
	var cure := 2.0 * value * (2.0 if Itens.has_effect(character_id, "banquete") else 1.0) # maçã +2, hambúrguer +4, pizza +6
	hp = min(max_hp, hp + cure)
	eat_tick += 1
	Stats.add(character_id, "comida")
	world.fx_text(position, "+%d" % int(cure), Color(1.0, 0.75, 0.35))
	Net.call_all(world, "fx_named", ["comida", position, 0.8 + 0.25 * value, Color(0.95, 0.6, 0.3, 0.8), 0.6])
	if kit:
		kit.on_food(value)

## O anfitrião manda todo mundo de volta pro último ponto de retorno (time inteiro caiu no mapa aberto).
@rpc("any_peer", "reliable")
func respawn_at(pos: Vector3) -> void:
	if not is_multiplayer_authority() or Net.sender_id() != 1:
		return
	position = pos
	position.y = world.ground_y(pos)
	velocity = Vector3.ZERO
	dash_velocity = Vector3.ZERO
	downed = false
	revive_progress = 0
	hp = max_hp
	_invuln = 2.0
	toast("De volta ao ponto de retorno!")

func _go_down() -> void:
	if not downed:
		Stats.add(character_id, "quedas")
	downed = true
	hp = 0
	revive_progress = 0
	dash_velocity = Vector3.ZERO
	_roll_time = 0
	rolling = false
	escudo = 0.0
	air_height = 0.0
	_poison_left = 0
	_buffs.clear()
	if kit:
		kit.on_down()
	toast("Você caiu!")

## Um aliado vivo por perto levanta o jogador caído.
func _revive_tick(delta: float) -> void:
	var helper := false
	for p in get_tree().get_nodes_in_group("players"):
		if p != self and not p.downed and p.position.distance_to(position) <= REVIVE_RADIUS:
			helper = true
			break
	if helper:
		var folego := Prog.revive_bonus(character_id)
		revive_progress = min(1.0, revive_progress + delta / REVIVE_TIME * (1.0 + folego))
		if revive_progress >= 1.0:
			downed = false
			hp = max_hp * min(1.0, 0.5 + folego)
			revive_progress = 0
			_invuln = 1.5
			Stats.add(character_id, "levantou")
			toast("De pé de novo!")
	else:
		revive_progress = max(0.0, revive_progress - delta / (REVIVE_TIME * 2))

# ---------- Visual (roda em todos os computadores) ----------

## Põe a arma vestida na mão esquerda do modelo (a direita já segura raquete, lâmina, garras...).
func _attach_weapon() -> void:
	if is_instance_valid(_weapon_node):
		_weapon_node.queue_free()
	_weapon_node = null
	if weapon_look == "" or character_id in ["raquetador", "eclipse"]: # raquete só; o Eclipse já tem a espada dele (a arma vestida só muda os atributos)
		return
	var w: Node3D = preload("res://scripts/arma_visual.gd").build(weapon_look)
	var holder: Node3D = null
	# Direção da lâmina no espaço do modelo (glTF olha pra +Z): pra frente e um pouco pra cima.
	var blade := Vector3(0, 0.55, 1.0).normalized()
	var side := Vector3.RIGHT
	var want := Basis(side, blade, side.cross(blade).normalized())
	if _slot.has_model():
		var skels: Array = _slot.model.find_children("*", "Skeleton3D", true, false)
		var sk: Skeleton3D = skels[0] if not skels.is_empty() else null
		if sk and sk.find_bone("PulsoL") >= 0:
			var att := BoneAttachment3D.new()
			att.bone_name = "PulsoL"
			sk.add_child(att)
			holder = att
			var rest: Basis = sk.get_bone_global_rest(sk.find_bone("PulsoL")).basis.orthonormalized()
			w.basis = rest.inverse() * want
			w.position = rest.inverse() * Vector3(0, -0.08, 0.06)
		else:
			var arm: Node3D = _slot.part("BracoE")
			if arm:
				holder = arm
				var low := 0.0
				for mi in arm.find_children("*", "MeshInstance3D", true, false):
					if mi.mesh:
						low = min(low, (mi.transform * mi.mesh.get_aabb()).position.y)
				var rel := Transform3D()
				var n: Node = arm
				while n != null and n != _slot.model:
					if n is Node3D:
						rel = (n as Node3D).transform * rel
					n = n.get_parent()
				w.basis = rel.basis.orthonormalized().inverse() * want
				w.position = Vector3(0, low + 0.08, 0)
	if holder == null:
		holder = visual
		w.position = Vector3(-0.45, 0.8, -0.1)
		w.rotation_degrees = Vector3(-60, 0, 0)
	holder.add_child(w)
	_weapon_node = w

func _update_visuals(delta: float) -> void:
	visual.scale = Vector3.ONE * visual_scale
	if weapon_look != _weapon_shown:
		_weapon_shown = weapon_look
		_attach_weapon()
	if character_id == "devorador" and special_tick != _shown_special_tick and not _slot.has_model():
		_shown_special_tick = special_tick
		_flop_time = 0.0

	# Sem animação "caido" no modelo, deita o personagem inteiro.
	var lie_down: bool = downed and not (_slot.has_model() and _slot.has_state("caido"))
	visual.rotation.x = -PI / 2 if lie_down else 0.0
	visual.position.y = (0.35 if lie_down else 0.0) + air_height
	if _flop_time >= 0.0 and not downed:
		_flop_time += delta
		_apply_flop()

	var alpha := 1.0
	if invisible:
		alpha = 0.35 if is_local() else 0.12
	var info := Data.character(character_id)
	var tint := 0.55 if downed else 1.0
	var base: Color = info["cor"]
	_body_mat.albedo_color = Color(base.r * tint, base.g * tint, base.b * tint, alpha)
	_detail_mat.albedo_color.a = alpha

	_shield_node.visible = escudo > 0.0 and not downed
	if buff_tick != _shown_buff_tick:
		_shown_buff_tick = buff_tick
		Som.play("buff", position, 0.7)
	# Palito: sempre com a garrinha; a técnica abre a garra grande e as Garras Gigantes, maior ainda
	var tem_garra := claws or character_id == "palito"
	var garra_k := 2.0 if claws_big else (1.15 if claws else 0.55)
	_claws_node.visible = tem_garra and not invisible and _model_claws == null
	if _model_claws:
		_model_claws.visible = tem_garra and not invisible
		_model_claws.scale = _model_claws.scale.lerp(_claws_base * garra_k, 0.2)
	_claws_node.scale = Vector3.ONE * garra_k

	_update_model(delta, alpha)

	if downed:
		_name_label.text = "%s — CAÍDO %d%%" % [display_name, int(revive_progress * 100)]
	else:
		_name_label.text = "Nv %d · %s" % [nivel, display_name]

	if attack_tick != _shown_attack_tick:
		_shown_attack_tick = attack_tick
		if character_id in ["eclipse", "prompt", "palito"]: # só quem bate em área (espada, lápis, garra) deixa o rastro do golpe
			_swing_time = TRAIL_TIME
		_trail_side = -_trail_side
		if not character_id in ["raquetador", "mister"]: # a raquete toca o som da bolinha; o Mister, a voz
			Som.play(attack_sound(), position, 0.8 if golpe_n < 3 else 1.0, 0.1, 1.0 if golpe_n < 3 else 0.85)
		if character_id == "tatame":
			_tatame_grito(golpe_n)
	if hp < _hp_heard and not downed:
		Som.play("dano_jogador", position, 1.0 if is_local() else 0.6)
	_hp_heard = hp
	if rolling and not _roll_heard:
		Som.play("rolar", position, 0.7)
	_roll_heard = rolling
	_fx_particulas(delta)
	_swing_time -= delta
	_swing.visible = false # trocado pelo rastro em arco
	_draw_trail()

## Rastro da arma: arco brilhante que varre de um lado pro outro na frente do personagem.
func _draw_trail() -> void:
	_trail_mesh.clear_surfaces()
	if _swing_time <= 0 or invisible or downed:
		return
	var prog := 1.0 - _swing_time / TRAIL_TIME # 0 → 1
	var face: Vector3 = -visual.global_transform.basis.z
	face.y = 0
	face = face.normalized() if face.length() > 0.1 else Vector3.FORWARD
	var base_ang := atan2(face.x, face.z)
	var half := 1.15 # meia abertura do arco (~130° no total)
	var reach: float = ATTACK_RANGE * max(1.0, visual_scale) * 0.95
	var inner := reach * 0.25
	var head: float = clampf(prog * 1.6, 0.0, 1.0) # ponta do arco
	var tail: float = clampf(prog * 1.6 - 0.75, 0.0, 1.0) # cauda que alcança a ponta
	if head - tail < 0.02:
		return
	var col: Color = Data.character(character_id).get("cor", Color(0.75, 0.9, 1.0))
	col = col.lerp(Color.WHITE, 0.45)
	var fade := 1.0 - prog * 0.5
	var y := 0.9 * visual_scale
	var segs := 14
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in segs + 1:
		var t := lerpf(tail, head, float(i) / segs)
		var a := base_ang + _trail_side * lerpf(half, -half, t)
		var d := Vector3(sin(a), 0, cos(a))
		var k := float(i) / segs # mais forte perto da ponta
		var c := Color(col.r * 1.6, col.g * 1.6, col.b * 1.6, minf(1.0, 1.3 * k * fade))
		_trail_mesh.surface_set_color(Color(c.r, c.g, c.b, 0.0))
		_trail_mesh.surface_add_vertex(d * inner + Vector3(0, y, 0))
		_trail_mesh.surface_set_color(c)
		_trail_mesh.surface_add_vertex(d * reach + Vector3(0, y + 0.1 * k, 0))
	_trail_mesh.surface_end()

## Micro-pausa no impacto: quem bateu congela a animação um instante e a tela dá um tranco leve.
const HITSTOP := 0.06
var _hitstop_cd := 0.0
func _hitstop(strong := false) -> void:
	if not is_local() or Time.get_ticks_msec() * 0.001 < _hitstop_cd:
		return
	_hitstop_cd = Time.get_ticks_msec() * 0.001 + 0.12
	_slot.freeze(HITSTOP * (1.6 if strong else 1.0))
	world.shake(0.08 if strong else 0.04, position)

## Som do golpe: cada personagem tem dois (golpe_<id>_a / _b) que vão alternando.
var _swing_alt := false
## Mestre do Tatame grita em cada soco (voz gravada): 1º e 2º curtos, o 3º (duas mãos) é o grito forte e mais alto.
## Toca um tiquinho antes do soco encostar: o pico da voz cai junto com o impacto da animação.
const TATAME_GRITO_ATRASO := [0.0, 0.04, 0.03, 0.1] # medido no vídeo: pico da voz a +10..30 ms do impacto # por golpe (1º, 2º, 3º): o soco encosta em 0,14 s / 0,17 s
var _grito_alt := [false, false, false, false] # alterna a gravação a/b de cada golpe separado
func _tatame_grito(n: int) -> void:
	n = clampi(n, 1, 3)
	_grito_alt[n] = not _grito_alt[n]
	var som := "tatame_soco_%d_%s" % [n, "a" if _grito_alt[n] else "b"]
	var vol := 1.0 if n == 3 else 0.72
	get_tree().create_timer(TATAME_GRITO_ATRASO[n]).timeout.connect(func():
		if is_inside_tree():
			Som.play(som, position, vol, 0.04))
	last_grito = som

var last_grito := "" # (testes) último grito tocado

func attack_sound() -> String:
	_swing_alt = not _swing_alt
	var name := "golpe_%s_%s" % [character_id, "a" if _swing_alt else "b"]
	return name if ResourceLoader.exists("res://assets/sons/%s.ogg" % name) else "golpe"

## Partículas do herói (roda em todos os computadores, só visual):
## arzinho e poeira na rolada, poeira dos passos, faísca ao apanhar, brilho ao subir de nível,
## migalhas ao comer, anel de magia nas habilidades, fumaça ao cair e cura ao levantar.
var _fx_rolando := false
var _fx_t := 0.0
var _fx_passo := 0.0
var _fx_pos := Vector3.ZERO
var _fx_hp := -1.0
var _fx_nivel := -1
var _fx_comeu := -1
var _fx_tec := -1
var _fx_esp := -1
var _fx_golpe := -1
var _fx_caido := false
func _fx_particulas(delta: float) -> void:
	if not Fx.ligado:
		return
	var vel := (position - _fx_pos) / maxf(delta, 0.001)
	vel.y = 0.0
	_fx_pos = position
	var cor: Color = Data.character(character_id)["cor"]
	var no_chao := air_height <= 0.05 and not swimming
	var tras := -vel.normalized() if vel.length() > 0.5 else -aim_dir
	if rolling:
		if not _fx_rolando:
			Fx.burst("poeira", position + Vector3.UP * 0.15, Color(0, 0, 0, 0), 1.2)
			Fx.burst("ar", position + Vector3.UP * 0.9, Color(0, 0, 0, 0), 1.1, tras)
		_fx_t -= delta
		if _fx_t <= 0.0:
			_fx_t = 0.06
			Fx.burst("ar", position + Vector3.UP * 0.8, cor.lerp(Color.WHITE, 0.75), 0.7, tras)
			if no_chao:
				Fx.burst("passo", position + Vector3.UP * 0.1, Color(0, 0, 0, 0), 1.1, Vector3.UP + tras * 0.5)
	elif no_chao and vel.length() > 2.0 and not invisible:
		_fx_passo -= delta
		if _fx_passo <= 0.0:
			_fx_passo = 0.3
			Fx.burst("passo", position + Vector3.UP * 0.08, Color(0, 0, 0, 0), 1.0, Vector3.UP + tras * 0.6)
	_fx_rolando = rolling
	# (a faísca do golpe recebido sai do número de dano, no world.fx_text)
	if _fx_nivel >= 0 and level_tick != _fx_nivel:
		Fx.burst("brilho", position + Vector3.UP * 0.5, Color(1, 0.85, 0.3), 2.2)
		Fx.burst("magia", position + Vector3.UP * 0.2, Color(1, 0.8, 0.25), 1.8)
		Fx.burst("estrelas", position + Vector3.UP * 2.0, Color(1, 0.95, 0.6), 1.5)
	_fx_nivel = level_tick
	if _fx_comeu >= 0 and eat_tick != _fx_comeu:
		Fx.burst("migalhas", position + Vector3.UP * 1.3, Color(1, 0.72, 0.35), 0.55)
		Fx.burst("cura", position + Vector3.UP * 0.4, Color(0, 0, 0, 0), 1.0)
	_fx_comeu = eat_tick
	if _fx_tec >= 0 and tech_tick != _fx_tec:
		Fx.burst("magia", position + Vector3.UP * 0.15, cor.lightened(0.2), 1.2)
		Fx.burst("brilho", position + Vector3.UP * 0.8, cor.lightened(0.4), 1.0)
	_fx_tec = tech_tick
	if _fx_esp >= 0 and special_tick != _fx_esp:
		Fx.burst("magia", position + Vector3.UP * 0.15, cor.lightened(0.2), 2.0)
		Fx.burst("brilho", position + Vector3.UP * 0.8, cor.lightened(0.4), 1.8)
		Fx.burst("poeira", position + Vector3.UP * 0.1, Color(0, 0, 0, 0), 1.6)
	_fx_esp = special_tick
	if _fx_golpe >= 0 and attack_tick != _fx_golpe and not invisible:
		Fx.burst("ar", position + Vector3.UP * 1.0 + aim_dir * 0.8, cor.lerp(Color.WHITE, 0.6), 0.55 if golpe_n < 3 else 0.9, aim_dir)
	_fx_golpe = attack_tick
	if downed and not _fx_caido:
		Fx.burst("fumaca", position + Vector3.UP * 0.4, Color(0.45, 0.42, 0.45, 0.6), 1.2)
	elif not downed and _fx_caido:
		Fx.burst("cura", position + Vector3.UP * 0.3, Color(0, 0, 0, 0), 2.0)
		Fx.burst("magia", position + Vector3.UP * 0.2, Color(0.5, 1, 0.55), 1.6)
	_fx_caido = downed

## Barrigada no chão (Rodízio Infinito): pula, cai de barriga em 0,40 s e levanta.
const FLOP_LAND := 0.4
const FLOP_END := 0.85
func _apply_flop() -> void:
	var t := _flop_time
	if t >= FLOP_END:
		_flop_time = -1.0
		return
	var pitch := 0.0
	var height := 0.0
	if t < FLOP_LAND:
		var k := t / FLOP_LAND
		height = sin(k * PI) * 1.1 + k * 0.25 # sobe e despenca
		pitch = -1.35 * ease(k, 2.2) # vira de barriga
	elif t < FLOP_LAND + 0.18:
		pitch = -1.45 # esparramado no chão
		height = 0.25
	else:
		var k := (t - FLOP_LAND - 0.18) / (FLOP_END - FLOP_LAND - 0.18)
		pitch = -1.45 * (1.0 - ease(k, 0.5))
		height = 0.25 * (1.0 - k)
	visual.rotation.x = pitch
	visual.position.y = height * visual_scale * 0.6

## Anima o modelo do Codex a partir do estado sincronizado (funciona igual em todos os computadores).
## Mister: braço leva o alto-falante à boca por "tempo" s (sobe rápido, segura, desce).
var _mega_t := 0.0
var _mega_total := 0.4
var _mega_pose: SkeletonModifier3D
func megafone(tempo: float) -> void:
	_mega_t = tempo
	_mega_total = tempo
	if _mega_pose == null and _slot.has_model():
		var skels: Array = _slot.model.find_children("*", "Skeleton3D", true, false)
		if not skels.is_empty():
			_mega_pose = preload("res://scripts/pose_megafone.gd").new()
			_mega_pose.braco = MEGA_BRACO
			_mega_pose.pulso = MEGA_PULSO
			_mega_pose.influence = 0.0
			(skels[0] as Skeleton3D).add_child(_mega_pose)

# braço sobe pra frente (-1,8 rad) e entra pro meio (-0,4); o pulso endireita o megafone pra ele apontar pra frente
const MEGA_BRACO := Quaternion(Vector3.BACK, -0.4) * Quaternion(Vector3.RIGHT, -1.8)
const MEGA_PULSO := Quaternion(Vector3.RIGHT, 1.25)

func _tick_megafone(delta: float) -> void:
	if _mega_pose == null:
		return
	_mega_t = maxf(0.0, _mega_t - delta)
	var k := 0.0
	if _mega_t > 0.0:
		var passed := _mega_total - _mega_t
		k = minf(passed / 0.08, 1.0) * minf(_mega_t / 0.12, 1.0) # sobe em 0,08 s, desce nos últimos 0,12 s
	_mega_pose.influence = k

func _update_model(delta: float, alpha: float) -> void:
	var moved: float = (position - _last_pos).length() / max(delta, 0.0001)
	_last_pos = position
	if not _slot.has_model():
		return
	_slot.visible = not invisible or is_local()
	_slot.set_alpha(alpha)
	if downed:
		_slot.set_loop("caido")
	else:
		_slot.set_loop("andar" if moved > 0.8 else "parado")
	if attack_tick != _shown_attack_tick and character_id != "mister": # o Mister leva o megafone à boca (pose_megafone)
		if _golpe:
			_golpe.play(preload("res://scripts/golpe_anim.gd").move_for(character_id, golpe_n))
		else:
			_slot.play_once("atacar")
	_tick_megafone(delta)
	if tech_tick != _shown_tech_tick:
		_shown_tech_tick = tech_tick
		_slot.play_once("tecnica")
	if special_tick != _shown_special_tick:
		_shown_special_tick = special_tick
		if character_id == "devorador":
			# o pisão do Rodízio vira uma barrigada no chão (feita no código até o modelo ter "barrigada_chao")
			if _slot.has_state("barrigada_chao"):
				_slot.play_once("barrigada_chao")
			else:
				_flop_time = 0.0
				_slot.play_once("especial")
		else:
			_slot.play_once("especial")
	if eat_tick != _shown_eat_tick:
		_shown_eat_tick = eat_tick
		_slot.play_once("comer")
	if rolling and not _was_rolling:
		_slot.play_once("rolar")
	_was_rolling = rolling
	if hp < _last_hp and not downed:
		_slot.play_once("dano")
	_last_hp = hp
