extends Node3D
## Acampamento: ilha pequena entre as missões.
## Estações (chegue perto e aperte [F]): Mesa de Mapas, Vestiário, Fogueira (chamar amigos),
## Totem do Treino (recarga rápida) e os Espaços Reservados para as próximas novidades.
## Os Bonecos de Treino são monstros "boneco" que não atacam nem morrem.

const ALCANCE := 2.8 # distância para aparecer o [F]

## símbolo do mapa → [id, nome na placa, cor]
const ESTACOES := {
	"1": ["mesa", "MESA DE MAPAS", Color("ffb64d")],
	"2": ["vestiario", "VESTIÁRIO", Color("79e6e8")],
	"3": ["fogueira", "FOGUEIRA · CHAMAR AMIGOS", Color("ff8a4a")],
	"5": ["reservado", "ESPAÇO RESERVADO", Color("8fb3c9")],
	"6": ["totem", "TOTEM DO TREINO", Color("c79bff")],
}
const DICA := {
	"mesa": "escolher o mapa", "vestiario": "trocar de herói", "fogueira": "chamar amigos",
	"reservado": "em breve", "totem": "recarga rápida",
}

var world: Node3D
var stations: Array = [] # {id, pos, nome}
var near: Dictionary = {} # estação mais perto (ou vazio)
var treino_rapido := false # Totem: habilidades recarregam muito rápido (só aqui)
var _prompt: Label
var _panel: Control
var _map: Control
var _lots := 0

func build(w: Node3D) -> void:
	world = w
	name = "SantuarioSB"
	_water()
	for sym in ESTACOES:
		for cell in w._cells_of(sym):
			var pos: Vector3 = w._cell_center(cell)
			var info: Array = ESTACOES[sym]
			var id: String = info[0]
			match id:
				"mesa": _table(pos)
				"vestiario": _wardrobe(pos)
				"fogueira": _campfire(pos)
				"totem": _totem(pos)
				"reservado":
					_lots += 1
					_lot(pos)
			stations.append({"id": id, "pos": pos, "nome": info[1] if id != "reservado" else "ESPAÇO RESERVADO %d" % _lots})
			_sign(pos + Vector3(0, 2.6 if id != "reservado" else 1.9, 0), info[1] if id != "reservado" else "ESPAÇO RESERVADO %d" % _lots, info[2])
	for cell in w._cells_of("4"):
		_dummy_base(w._cell_center(cell))
	_tents()

## Chão de grama e cercas de madeira no lugar das ruínas.
static func floor_color(x: int, y: int, rng: RandomNumberGenerator) -> Color:
	var checker := 1.0 if (x + y) % 2 == 0 else 0.93
	return Color(0.2, 0.34, 0.15) * checker * rng.randf_range(0.9, 1.08)

static func wall_color(rng: RandomNumberGenerator) -> Color:
	return Color(0.42, 0.29, 0.17) * rng.randf_range(0.85, 1.1)

# ---------- HUD e interação (cada computador cuida do seu) ----------

func build_hud(root: Control) -> void:
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.add_theme_color_override("font_color", Color("ffe3a8"))
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 8)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-300, -170)
	_prompt.custom_minimum_size = Vector2(600, 30)
	_prompt.visible = false
	root.add_child(_prompt)

func panel_open() -> bool:
	return is_instance_valid(_panel) or is_instance_valid(_map)

func tick() -> void:
	var p = world.local_player # pode ter sido apagado na recarga
	near = {}
	if not is_instance_valid(p) or panel_open():
		_prompt.visible = false
		return
	var best := ALCANCE
	for st in stations:
		var d: float = Vector2(p.position.x - st["pos"].x, p.position.z - st["pos"].z).length()
		if d < best:
			best = d
			near = st
	_prompt.visible = not near.is_empty()
	if not near.is_empty():
		_prompt.text = "[%s] %s · %s" % [Data.key_name("interagir"), near["nome"], DICA.get(near["id"], "")]

func interact() -> void:
	if near.is_empty() or panel_open():
		return
	Som.play("clique")
	match near["id"]:
		"mesa": open_map()
		"vestiario": open_wardrobe()
		"fogueira": open_invite()
		"totem":
			treino_rapido = not treino_rapido
			world.show_toast("Treino rápido LIGADO: habilidades quase sem recarga" if treino_rapido else "Treino rápido desligado", 2.5)
		"reservado":
			world.show_toast("%s: aqui vai entrar novidade em breve!" % near["nome"].capitalize(), 2.5)

func close_panels() -> void:
	if is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null
	if is_instance_valid(_map):
		_map.queue_free()
		if world.main and world.main.screen == _map:
			world.main.screen = null
	_map = null
	world.input_blocked = false

## Mesa de Mapas: a mesma tela do mapa do mundo, por cima do acampamento.
func open_map() -> void:
	close_panels()
	_map = preload("res://scripts/ui/mapa_mundo.gd").new()
	_map.main = world.main
	_map.in_camp = true
	_map.closed.connect(close_panels)
	if world.main:
		_map.theme = world.main.theme_ui
		world.main.screen = _map # some sozinho quando a missão começa
		world.main.ui.add_child(_map)
	else:
		world.hud.add_child(_map)
	world.input_blocked = true

func _new_panel(title: String, subtitle: String) -> VBoxContainer:
	close_panels()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.theme = world.main.theme_ui if world.main else null
	world.hud.add_child(shade)
	_panel = shade
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var pc := PanelContainer.new()
	center.add_child(pc)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(620, 0)
	pc.add_child(box)
	box.add_child(_text(title, 30, Color("ffb64d")))
	if subtitle != "":
		box.add_child(_text(subtitle, 16, Color("acc6dc")))
	world.input_blocked = true
	return box

func _text(t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 580
	return l

func _btn(t: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 42)
	b.pressed.connect(func(): Som.play("clique"))
	b.pressed.connect(action)
	return b

## Vestiário: escolhe outro herói (o acampamento recarrega com ele).
func open_wardrobe() -> void:
	var box := _new_panel("Vestiário", "Escolha o herói. Todo mundo volta para a fogueira com a troca.")
	var mine: String = Net.players.get(Net.my_id(), {}).get("personagem", "")
	var Fichas := preload("res://scripts/ui/fichas.gd")
	for cls in ["tanque", "dano", "controlador"]:
		box.add_child(_text(str(Fichas.CLASSE_NOME[cls]).to_upper(), 14, Fichas.CLASSE_COR[cls]))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		for id in Fichas.da_classe(cls):
			if not Data.is_playable(id):
				continue
			var cell := VBoxContainer.new()
			var pic := TextureButton.new()
			pic.texture_normal = Fichas.portrait(id)
			pic.ignore_texture_size = true
			pic.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
			pic.custom_minimum_size = Vector2(96, 96)
			pic.modulate = Color.WHITE if id != mine else Color(1, 0.85, 0.55)
			pic.pressed.connect(func():
				Som.play("clique")
				pick_hero(id))
			cell.add_child(pic)
			var n := _text(str(Data.character(id).get("nome", id)) + (" ✓" if id == mine else ""), 13, Color("fff0ce") if id == mine else Color("acc6dc"))
			n.custom_minimum_size.x = 96
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(n)
			row.add_child(cell)
	box.add_child(_btn("Fechar", close_panels))

func pick_hero(id: String) -> void:
	Data.last_hero = id
	Data.save_config()
	close_panels()
	if Net.players.get(Net.my_id(), {}).get("personagem", "") == id:
		return
	world.show_toast("Trocando para %s..." % Data.character(id).get("nome", id), 2.0)
	Net.choose_character(id) # o anfitrião vê a troca e recarrega o acampamento

## Fogueira: abrir a sala e mostrar o endereço para os amigos.
func open_invite() -> void:
	var box := _new_panel("Fogueira · Chamar amigos", "Até %d jogadores. Os amigos entram pelo botão Entrar do menu, com o seu IP." % Net.MAX_PLAYERS)
	if not Net.online:
		box.add_child(_text("Você está jogando sozinho. Abra a sala para os amigos poderem entrar aqui no Santuário da SB.", 17, Color("fff0ce")))
		box.add_child(_btn("ABRIR SALA PARA AMIGOS", open_room))
	elif Net.is_host():
		box.add_child(_text("Sala aberta! Passe um destes endereços (porta %d):" % Net.PORT, 17, Color("9fe870")))
		for ip in local_ips():
			box.add_child(_text("•  " + ip, 22, Color("ffb64d")))
		box.add_child(_text("Pela internet: use Radmin VPN, ZeroTier ou Hamachi, ou abra a porta %d no roteador." % Net.PORT, 14, Color("8fb3c9")))
	else:
		box.add_child(_text("Você está na sala de um amigo. Só o anfitrião escolhe o mapa.", 17, Color("fff0ce")))
	box.add_child(_text("No Santuário da SB agora:", 15, Color("acc6dc")))
	for pid in Net.players:
		var info: Dictionary = Net.players[pid]
		box.add_child(_text("%s  —  %s%s" % [info.get("nome", "?"), Data.character(info.get("personagem", "")).get("nome", "?"), "  (anfitrião)" if pid == 1 else ""], 16, Color("fff0ce")))
	box.add_child(_btn("Fechar", close_panels))

func open_room() -> void:
	var mine: String = Net.players.get(Net.my_id(), {}).get("personagem", Data.last_hero)
	close_panels()
	var err := Net.host_game()
	if err != OK:
		Net.start_solo()
		Net.choose_character(mine)
		Net.go_to_camp()
		world.show_toast("Não consegui abrir a sala na porta %d. Ela já está em uso?" % Net.PORT, 4.0)
		return
	Net.choose_character(mine)
	Net.go_to_camp()

static func local_ips() -> Array:
	var out := []
	for ip in IP.get_local_addresses():
		if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			out.append(ip)
	if out.is_empty():
		out.append("(não achei o IP: veja nas configurações de rede)")
	return out

# ---------- Cenário (só visual, feito com peças simples) ----------

func _mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

func _box(parent: Node3D, size: Vector3, c: Color, pos: Vector3, rot := Vector3.ZERO, emit := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _mat(c, emit)
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _sign(pos: Vector3, text: String, c: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 44
	l.outline_size = 10
	l.modulate = c
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	l.pixel_size = 0.008
	add_child(l)

func _light(pos: Vector3, c: Color, energy := 1.6, rng := 7.0) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = c
	o.light_energy = energy
	o.omni_range = rng
	o.position = pos
	add_child(o)
	return o

func _water() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	var m := _mat(Color(0.1, 0.32, 0.45))
	m.roughness = 0.2
	m.metallic = 0.3
	pm.material = m
	mi.mesh = pm
	var w := 0
	for r in world._rows:
		w = max(w, r.length())
	mi.position = Vector3(w * world.CELL / 2.0, -0.6, world._rows.size() * world.CELL / 2.0)
	add_child(mi)

func _table(p: Vector3) -> void:
	var wood := Color(0.45, 0.3, 0.17)
	_box(self, Vector3(2.4, 0.15, 1.5), wood, p + Vector3(0, 0.9, 0))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_box(self, Vector3(0.14, 0.9, 0.14), wood * 0.8, p + Vector3(1.05 * sx, 0.45, 0.6 * sz))
	_box(self, Vector3(2.0, 0.02, 1.2), Color(0.9, 0.82, 0.6), p + Vector3(0, 0.99, 0), Vector3(0, 0.08, 0))
	for k in 4:
		_box(self, Vector3(0.12, 0.05, 0.12), [Color.RED, Color("79e6e8"), Color("ffb64d"), Color("9fe870")][k], p + Vector3(-0.7 + k * 0.45, 1.03, -0.2 + 0.15 * (k % 2)))
	_light(p + Vector3(0, 2.4, 0), Color(1, 0.85, 0.6), 1.2, 5.0)

func _wardrobe(p: Vector3) -> void:
	var wood := Color(0.36, 0.22, 0.13)
	_box(self, Vector3(1.8, 2.3, 0.7), wood, p + Vector3(0, 1.15, -0.4))
	_box(self, Vector3(0.75, 1.9, 0.05), Color(0.6, 0.8, 0.9), p + Vector3(-0.42, 1.15, -0.03), Vector3.ZERO, 0.3)
	_box(self, Vector3(0.75, 1.9, 0.05), wood * 1.3, p + Vector3(0.42, 1.15, -0.03))
	_box(self, Vector3(2.2, 0.1, 1.2), Color(0.55, 0.15, 0.2), p + Vector3(0, 0.05, 0.4)) # tapete
	_light(p + Vector3(0, 2.6, 0.8), Color(0.7, 0.9, 1.0), 1.0, 5.0)

func _campfire(p: Vector3) -> void:
	for k in 6:
		var a := TAU * k / 6.0
		_box(self, Vector3(0.9, 0.18, 0.18), Color(0.35, 0.22, 0.12), p + Vector3(cos(a) * 0.3, 0.12, sin(a) * 0.3), Vector3(0, -a, 0.2))
	for k in 8:
		var a := TAU * k / 8.0
		_box(self, Vector3(0.35, 0.25, 0.3), Color(0.45, 0.45, 0.48), p + Vector3(cos(a) * 0.85, 0.12, sin(a) * 0.85), Vector3(0, a, 0))
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.38
	cone.height = 0.9
	cone.material = _mat(Color(1, 0.55, 0.15), 3.0)
	flame.mesh = cone
	flame.position = p + Vector3(0, 0.6, 0)
	add_child(flame)
	var fl := _light(p + Vector3(0, 1.2, 0), Color(1, 0.6, 0.25), 3.0, 11.0)
	fl.shadow_enabled = false
	# troncos para sentar
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4
		_box(self, Vector3(1.4, 0.4, 0.45), Color(0.4, 0.26, 0.14), p + Vector3(cos(a) * 2.2, 0.2, sin(a) * 2.2), Vector3(0, -a + PI / 2, 0))

func _totem(p: Vector3) -> void:
	_box(self, Vector3(0.5, 2.2, 0.5), Color(0.3, 0.22, 0.35), p + Vector3(0, 1.1, 0))
	_box(self, Vector3(0.7, 0.5, 0.7), Color(0.78, 0.6, 1.0), p + Vector3(0, 2.3, 0), Vector3(0, PI / 4, 0), 1.5)
	_light(p + Vector3(0, 2.4, 0), Color(0.78, 0.6, 1.0), 1.4, 5.0)

func _dummy_base(p: Vector3) -> void:
	_box(self, Vector3(1.4, 0.08, 1.4), Color(0.75, 0.62, 0.4), p + Vector3(0, 0.04, 0))

## Espaço reservado: cercado de 3x3 casas com uma placa no meio.
func _lot(p: Vector3) -> void:
	var half := 3.0
	var wood := Color(0.5, 0.36, 0.2)
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var along := Vector3(side.z, 0, side.x)
		_box(self, Vector3(abs(along.x) * half * 2 + 0.12, 0.1, abs(along.z) * half * 2 + 0.12), wood, p + side * half + Vector3(0, 0.6, 0))
		_box(self, Vector3(abs(along.x) * half * 2 + 0.12, 0.1, abs(along.z) * half * 2 + 0.12), wood, p + side * half + Vector3(0, 0.3, 0))
		for k in 4:
			_box(self, Vector3(0.14, 0.8, 0.14), wood * 0.8, p + side * half + along * (-half + k * half * 2 / 3.0) + Vector3(0, 0.4, 0))
	_box(self, Vector3(half * 2 - 0.3, 0.03, half * 2 - 0.3), Color(0.35, 0.3, 0.22), p + Vector3(0, 0.015, 0))
	_box(self, Vector3(0.12, 1.3, 0.12), wood, p + Vector3(0, 0.65, 0))
	_box(self, Vector3(1.0, 0.5, 0.06), Color(0.8, 0.68, 0.45), p + Vector3(0, 1.2, 0.05))

## Barracas e caixas espalhadas pela beira da ilha (onde não tem nada).
func _tents() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var spots := []
	for y in world._rows.size():
		for x in world._rows[y].length():
			if world._cell_at(x, y) == "." and world._touches_wall(x, y):
				spots.append(Vector2i(x, y))
	var placed := 0
	var used: Array = []
	for i in 400:
		if placed >= 9 or spots.is_empty():
			break
		var c: Vector2i = spots[rng.randi() % spots.size()]
		var pos: Vector3 = world._cell_center(c)
		var ok := true
		for st in stations:
			if pos.distance_to(st["pos"]) < 6.0:
				ok = false
		for u in used:
			if pos.distance_to(u) < 6.0:
				ok = false
		for cell in world._cells_of("4") + world._cells_of("S"):
			if pos.distance_to(world._cell_center(cell)) < 4.0:
				ok = false
		if not ok:
			continue
		used.append(pos)
		placed += 1
		if placed % 3 == 0:
			for k in 3:
				_box(self, Vector3(0.8, 0.8, 0.8), Color(0.55, 0.4, 0.22), pos + Vector3(k * 0.5 - 0.5, 0.4 + (0.8 if k == 1 else 0.0), 0), Vector3(0, rng.randf() * 0.5, 0))
			continue
		var tent := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.radial_segments = 4
		cm.top_radius = 0.0
		cm.bottom_radius = 1.4
		cm.height = 1.8
		cm.material = _mat([Color(0.75, 0.3, 0.2), Color(0.25, 0.45, 0.65), Color(0.8, 0.65, 0.3)][placed % 3])
		tent.mesh = cm
		tent.position = pos + Vector3(0, 0.9, 0)
		tent.rotation.y = rng.randf() * PI
		add_child(tent)
	# lanternas
	for st in stations:
		if st["id"] == "reservado":
			_light(st["pos"] + Vector3(0, 2.2, 0), Color(1, 0.85, 0.55), 0.8, 6.0)
