extends CharacterBody3D
## Invocação de um jogador (Prompt Supremo e Mister do Sexo). O anfitrião simula; os outros só veem.
##   rascunho — desenho torto de um monstro: chama a atenção dos monstros (isca) e dá tapinhas.
##   anatomia — desenho com mãos demais: corre atrás dos monstros e bate. Ninguém consegue acertar.
##   placa    — placa da "Aula Grátis": puxa os monstros e explode em promoção no fim.
## Arte do Codex: res://assets/aliados/<tipo>/<tipo>.glb (estados: parado, andar, atacar, sumir).

const ModelSlot := preload("res://scripts/model_slot.gd")

const TYPES := {
	"rascunho": {"nome": "Rascunho", "hp": 18.0, "speed": 3.4, "alcance": 1.6, "intervalo": 1.0, "provoca": 9.0,
		"persegue": 7.0, "cor": Color(0.95, 0.92, 0.85), "traco": Color(0.9, 0.25, 0.75)},
	"anatomia": {"nome": "Erro de Anatomia", "hp": 0.0, "speed": 5.2, "alcance": 1.5, "intervalo": 0.9, "provoca": 0.0,
		"persegue": 14.0, "cor": Color(0.98, 0.85, 0.8), "traco": Color(0.2, 0.85, 0.8)},
	"placa": {"nome": "Aula Grátis", "hp": 0.0, "speed": 0.0, "alcance": 0.0, "intervalo": 99.0, "provoca": 8.0,
		"persegue": 0.0, "cor": Color(0.95, 0.78, 0.2), "traco": Color(0.45, 0.2, 0.6)},
	# SB-Poderes
	"sombra": {"nome": "Cópia de Sombra", "hp": 20.0, "speed": 0.0, "alcance": 0.0, "intervalo": 99.0, "provoca": 8.0,
		"persegue": 0.0, "cor": Color(0.12, 0.06, 0.25), "traco": Color(0.65, 0.45, 1.0)},
	"pizza": {"nome": "Última Fatia", "hp": 0.0, "speed": 0.0, "alcance": 0.0, "intervalo": 99.0, "provoca": 10.0,
		"persegue": 0.0, "cor": Color(1.0, 0.8, 0.35), "traco": Color(0.85, 0.2, 0.1)},
	"gigante": {"nome": "Boneco Gigante", "hp": 0.0, "speed": 3.0, "alcance": 2.2, "intervalo": 1.2, "provoca": 0.0,
		"persegue": 12.0, "cor": Color(0.95, 0.92, 0.85), "traco": Color(0.9, 0.25, 0.75), "area": 2.6, "escala": 2.2},
}
const GIGANTE_AREA := 2.6 # rascunho dentro da moldura do Prompt bate em área
const PLACA_EXPLOSAO := 3.2

var world: Node3D
var tipo := "rascunho"
var stats: Dictionary
var owner_id := 1
var look := ""
var dano := 2.0
var life := 8.0
var radius := 0.4

# compatível com o que os monstros esperam de um alvo
var peer_id := -1
var downed := false
var invisible := false
var rolling := false

# ----- Sincronizado -----
var hp := 10.0
var attack_tick := 0

var _attack_cd := 0.0
var _target: Node3D
var _gone := false

var visual: Node3D
var _slot: Node3D
var _shown_attack := 0
var _last_pos := Vector3.ZERO
var _swing := 0.0
var tempo_inicial := 8.0 # Ctrl + Z: rascunho de 8 s veio da técnica
var copia := false # Copiar e Colar: cópia não pode ser copiada
var _giant_t := 0.0 # Fora da Moldura

func setup(w: Node3D, data: Dictionary) -> void:
	world = w
	tipo = data["tipo"]
	stats = TYPES[tipo]
	owner_id = int(data.get("dono", 1))
	look = str(data.get("look", ""))
	dano = float(data.get("dano", 2.0))
	life = float(data.get("tempo", 8.0))
	tempo_inicial = life
	copia = bool(data.get("copia", false))
	position = data["p"]
	hp = stats["hp"] if stats["hp"] > 0 else 1.0
	add_to_group("allies")
	if stats["provoca"] > 0:
		add_to_group("taunts")
	collision_layer = 0 # não empurra ninguém
	collision_mask = 1 | 8
	_build_body()
	_build_sync()

func is_alive() -> bool:
	return not _gone

func targetable() -> bool:
	return stats["hp"] > 0

func taunt_radius() -> float:
	return stats["provoca"]

func _build_body() -> void:
	visual = Node3D.new()
	add_child(visual)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = stats["cor"]
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ink := StandardMaterial3D.new()
	ink.albedo_color = stats["traco"]
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var built := Node3D.new()
	visual.add_child(built)
	match tipo:
		"pizza":
			var disc := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.7
			cyl.bottom_radius = 0.7
			cyl.height = 0.1
			cyl.material = paper
			disc.mesh = cyl
			disc.position.y = 0.08
			built.add_child(disc)
			for k in 5:
				var a := TAU * k / 5.0
				_box(built, Vector3(0.16, 0.06, 0.16), ink, Vector3(cos(a) * 0.4, 0.15, sin(a) * 0.4))
			var smell := OmniLight3D.new()
			smell.light_color = stats["cor"]
			smell.omni_range = 4.0
			smell.light_energy = 1.2
			smell.position.y = 0.8
			built.add_child(smell)
		"placa":
			_box(built, Vector3(0.12, 1.15, 0.12), ink, Vector3(0, 0.575, -0.12)) # poste atrás da placa, termina na borda de baixo
			_box(built, Vector3(1.6, 1.1, 0.08), paper, Vector3(0, 1.65, 0))
			_box(built, Vector3(1.7, 1.2, 0.04), ink, Vector3(0, 1.65, -0.06))
			# texto cabe dentro da placa: 4 linhas de ~0,2 m numa placa de 1,6 × 1,1 m
			var text := Label3D.new()
			text.text = "AULA GRÁTIS!\nfique rico\nvendendo\neste curso"
			text.font_size = 40
			text.line_spacing = -6.0
			text.modulate = Color(0.25, 0.1, 0.35)
			text.outline_size = 0
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			text.position = Vector3(0, 1.65, 0.05) # virado pra câmera, colado na placa
			text.pixel_size = 0.0047
			built.add_child(text)
			var light := OmniLight3D.new()
			light.light_color = stats["cor"]
			light.omni_range = 5.0
			light.light_energy = 1.5
			light.position = Vector3(0, 2.0, 0.8)
			built.add_child(light)
		"anatomia":
			# corpo torto com mãos sobrando
			_box(built, Vector3(0.45, 0.7, 0.3), paper, Vector3(0, 0.85, 0)).rotation.z = 0.15
			_box(built, Vector3(0.38, 0.38, 0.38), paper, Vector3(0.08, 1.45, 0)).rotation.z = -0.3
			for k in 6:
				var arm := _box(built, Vector3(0.08, 0.5, 0.08), ink, Vector3(0, 1.0, 0))
				arm.rotation = Vector3(0.4, k * TAU / 6.0, 1.2)
				arm.position += Vector3(cos(k * TAU / 6.0), 0, sin(k * TAU / 6.0)) * 0.3
				_box(built, Vector3(0.16, 0.16, 0.06), paper, arm.position + Vector3(cos(k * TAU / 6.0), 0.2, sin(k * TAU / 6.0)) * 0.3)
			for side in [-1, 1]:
				_box(built, Vector3(0.1, 0.5, 0.1), ink, Vector3(0.12 * side, 0.25, 0))
				_box(built, Vector3(0.1, 0.05, 0.02), ink, Vector3(0.09 * side + 0.08, 1.5, -0.2))
		_:
			# boneco de papel com rosto rabiscado (vira o monstro copiado quando tiver arte)
			_box(built, Vector3(0.55, 0.75, 0.06), paper, Vector3(0, 0.9, 0))
			_box(built, Vector3(0.6, 0.8, 0.03), ink, Vector3(0, 0.9, 0.03))
			_box(built, Vector3(0.42, 0.42, 0.06), paper, Vector3(0, 1.55, 0))
			for side in [-1, 1]:
				_box(built, Vector3(0.12, 0.55, 0.05), paper, Vector3(0.18 * side, 0.28, 0))
				_box(built, Vector3(0.5, 0.1, 0.05), paper, Vector3(0.45 * side, 1.05, 0)).rotation.z = 0.5 * side
				_box(built, Vector3(0.08, 0.1, 0.02), ink, Vector3(0.1 * side, 1.6, -0.04))
			_box(built, Vector3(0.22, 0.04, 0.02), ink, Vector3(0.02, 1.45, -0.04)).rotation.z = 0.35
	_slot = ModelSlot.new()
	visual.add_child(_slot)
	var model := look if tipo == "rascunho" and look != "" else tipo
	if _slot.load_for("aliados", tipo) or (tipo == "rascunho" and _slot.load_for("monstros", model)):
		built.visible = false
		if tipo == "rascunho":
			_slot.set_alpha(0.75)
			const PAPER := "res://assets/aliados/rascunho_material.tres"
			if ResourceLoader.exists(PAPER):
				var overlay: Material = load(PAPER)
				for mesh in _slot.find_children("*", "GeometryInstance3D", true, false):
					mesh.material_overlay = overlay
	var tag := Label3D.new()
	tag.text = stats["nome"] if tipo != "rascunho" or look == "" else "Rascunho de %s" % _look_name()
	tag.font_size = 28
	tag.outline_size = 6
	tag.modulate = stats["traco"].lerp(Color.WHITE, 0.5)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.position.y = 2.4 if tipo == "placa" else 2.0
	add_child(tag)
	if tipo == "sombra" and _slot.has_model():
		_slot.set_alpha(0.7)
	visual.scale = Vector3(0.1, 0.1, 0.1)
	visual.create_tween().tween_property(visual, "scale", Vector3.ONE * float(stats.get("escala", 1.0)), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _look_name() -> String:
	var types: Dictionary = preload("res://scripts/enemy.gd").TYPES
	return types[look]["nome"] if types.has(look) else look

static func _box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	m.material = mat
	mi.mesh = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _build_sync() -> void:
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var cfg := SceneReplicationConfig.new()
	for prop in [":position", ":rotation"]:
		cfg.add_property(NodePath(prop))
		cfg.property_set_replication_mode(NodePath(prop), SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	for prop in [":hp", ":attack_tick"]:
		cfg.add_property(NodePath(prop))
		cfg.property_set_replication_mode(NodePath(prop), SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	sync.replication_config = cfg
	add_child(sync)

# ---------- Anfitrião ----------

func _physics_process(delta: float) -> void:
	if multiplayer.is_server() and not _gone:
		_think(delta)
	_update_visuals(delta)

func _think(delta: float) -> void:
	life -= delta
	if life <= 0:
		expire()
		return
	_attack_cd = max(0.0, _attack_cd - delta)
	_giant_t = max(0.0, _giant_t - delta)
	if stats["persegue"] <= 0:
		return
	if not is_instance_valid(_target) or not _target.is_alive() or _target.position.distance_to(position) > stats["persegue"] + 3.0:
		_target = _nearest_enemy(stats["persegue"])
	var move := Vector3.ZERO
	if _target:
		var to: Vector3 = _target.position - position
		to.y = 0
		var dist := to.length()
		if dist > 0.01:
			rotation.y = atan2(-to.x, -to.z)
		if dist > stats["alcance"] + _target.radius:
			move = to / max(dist, 0.01)
		elif _attack_cd <= 0:
			_attack_cd = stats["intervalo"]
			attack_tick += 1
			var area: float = float(stats.get("area", 0.0))
			if _giant_t > 0:
				area = GIGANTE_AREA
			if area > 0:
				Net.call_all(world, "fx_named", ["desenho_some", _target.position, area, stats["traco"], 0.35])
				for e in get_tree().get_nodes_in_group("enemies"):
					if e.is_alive() and e.position.distance_to(_target.position) <= area + e.radius:
						var away: Vector3 = e.position - position
						away.y = 0
						e.take_hit(dano * (1.5 if _giant_t > 0 else 1.0), away.normalized() if away.length() > 0.01 else Vector3.FORWARD, 4.0, owner_id, {})
			else:
				_target.take_hit(dano, to / max(dist, 0.01), 1.5, owner_id, {})
	velocity = move * stats["speed"]
	velocity.y = 0
	move_and_slide()
	position.y = world.ground_y(position)

func _nearest_enemy(reach: float) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var d: float = e.position.distance_to(position)
		if d < reach and d < best_d and world.has_line_of_sight(position, e.position):
			best = e
			best_d = d
	return best

## Fora da Moldura: o desenho fica gigante e passa a bater em área (roda em todos).
@rpc("authority", "reliable")
func make_giant(time: float) -> void:
	_giant_t = clampf(time, 0.0, 10.0)
	if visual:
		var tw := visual.create_tween()
		tw.tween_property(visual, "scale", Vector3.ONE * 2.0, 0.25).set_trans(Tween.TRANS_BACK)
		tw.tween_interval(max(0.1, _giant_t - 0.25))
		tw.tween_property(visual, "scale", Vector3.ONE, 0.25)

## Um monstro bateu na isca.
func take_damage_host(amount: float) -> void:
	if _gone or not targetable():
		return
	hp = max(0.0, hp - amount)
	Net.call_all(world, "fx_text", [position, str(snapped(amount, 0.1)).trim_suffix(".0"), Color(0.9, 0.5, 0.85)])
	if hp <= 0:
		expire()

func expire() -> void:
	if _gone:
		return
	_gone = true
	remove_from_group("taunts")
	if tipo == "placa":
		# Promoção Relâmpago: explode no fim
		Net.call_all(world, "fx_named", ["mister_promocao", position, PLACA_EXPLOSAO, Color(0.95, 0.78, 0.2, 0.8), 0.5])
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_alive() and e.position.distance_to(position) <= PLACA_EXPLOSAO + e.radius:
				var away: Vector3 = e.position - position
				away.y = 0
				e.take_hit(dano, away.normalized() if away.length() > 0.01 else Vector3.FORWARD, 6.0, owner_id, {"atordoar": 0.6})
	else:
		Net.call_all(world, "fx_named", ["desenho_some", position, 1.0, stats["traco"], 0.4])
	queue_free()

# ---------- Visual ----------

func _update_visuals(delta: float) -> void:
	var moved: float = (position - _last_pos).length() / max(delta, 0.0001)
	_last_pos = position
	if attack_tick != _shown_attack:
		_shown_attack = attack_tick
		_swing = 0.2
		if _slot.has_model():
			_slot.play_once("atacar")
		Som.play("desenho_tapa", position, 0.5)
	if _slot.has_model():
		_slot.set_loop("andar" if moved > 0.5 else "parado")
	_swing = max(0.0, _swing - delta)
	# tremidinha de desenho animado (some quando tiver modelo)
	if not _slot.has_model():
		visual.rotation.z = sin(Time.get_ticks_msec() * 0.02) * 0.05 + _swing * 1.5
