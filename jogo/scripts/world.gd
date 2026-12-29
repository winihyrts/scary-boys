extends Node3D
## Uma partida: monta a masmorra a partir do mapa do capítulo, cuida da câmera, do HUD,
## do surgimento de jogadores, monstros e itens (pelo anfitrião) e do fim da missão.

const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const AllyScript := preload("res://scripts/ally.gd")

const CELL := 2.0
const WALL_HEIGHT := 2.6
const MASK_WORLD := 1

var main: Node
var chapter_index := 0
var dificuldade := 0 # Data.DIFICULDADES (0 = Médio)
var chapter: Dictionary
var local_player: Node3D

var entities: Node3D
var spawner: MultiplayerSpawner
var camera: Camera3D
var _rows: PackedStringArray = []

# Anfitrião
var _ready_peers: Dictionary = {}
var _started := false
var minimapa: Control # minimapa que acompanha o herói (mapa aberto)
var mapa_cheio: Control # mapa inteiro (tecla M)
var terreno := "" # "ilha": mapa aberto com terreno (Ilha da Fome) em vez de masmorra
var missao: Node3D # objetivos e puzzles do ato (missao_ato.gd)
var _relevo := PackedFloat32Array() # altura de cada célula (m), só no mapa aberto
var _rel_w := 0
var terreno_node: Node3D
var _cam_off := Vector3(0, 17, 11)
const RELEVO_ALT := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
const RELEVO_ANDA := "WPT|X~#" # o que não se anda por cima (a altura dessas células é a do chão em volta)
var _ended := false
var _next_id := 0
var _check_timer := 0.0
var boss: Node3D
var melhorias_panel: Control
var itens_panel: Control
var dev_panel: Control
var tutorial: Control ## guia do Capítulo 1 (só se estiver ligado)

# HUD
var hud: CanvasLayer
var _hud_root_node: Control
var _hp_bar: ProgressBar
var _hp_text: Label
var _status: Label
var _abilities: Label # texto das 3 habilidades (escondido; os nomes aparecem embaixo de cada ícone)
var _slot_labels := {} # "q"/"r"/"e"/"rolar" → nome e recarga embaixo do ícone
var _dock_portrait: TextureRect
var _dock_name: Label
var _passive_bar: Control # barrinha da passiva que enche (só pra quem tem)
var _dock_for := ""
var _ability_icons := {} # "q"/"r"/"e"/"rolar" → ícone
var _icons_for := ""
var _team: Label
var _objective: Label
var _toast: Label
var _toast_time := 0.0
var _boss_bar: ProgressBar
var _boss_name: Label
var _story_panel: PanelContainer
var _story_time := 0.0
var _pause_panel: PanelContainer
var _end_panel: PanelContainer
## Letra do mapa → monstro. "B" é o chefe do capítulo (campo "chefe" no capitulos.json).
## Drops: chance de comida/vida por monstro, e de equipamento por tipo de monstro.
const FOOD_DROP := 0.42
const LIFE_DROP := 0.12
## Chance base de um monstro comum soltar item (no máximo 10%). A sorte do grupo multiplica
## e pode passar disso. Baús e chefes à parte.
const ITEM_DROP_MAX := 0.10
const ITEM_DROP := {"morcego": 0.005, "aranha": 0.01,
	"zumbi": 0.015, "rastejante": 0.015, "catador": 0.015, "faminto": 0.015,
	"arqueiro": 0.02, "padeiro": 0.02, "corredor": 0.02,
	"fantasma": 0.025, "inchado": 0.025,
	"cultista": 0.03, "carnical": 0.03, "ladrao": 0.03, "armadilhador": 0.03, "atirador": 0.03,
	"lamentadora": 0.04, "olho": 0.04, "apoiador": 0.04,
	"bruto": 0.06, "eco": 0.06, "cozinheiro": 0.06, "desafiador": 0.06,
	"ninho": 0.065, "golem": 0.07, "cova": 0.07,
	"armadura": 0.08, "guardiao_despensa": 0.08, "gladiador": 0.09, "mimico": 0.10}
const BOSS_ITEMS := 2
const MONSTER_SYMBOLS := {"z": "zumbi", "a": "arqueiro", "r": "aranha", "o": "bruto", "n": "ninho",
	"f": "fantasma", "g": "golem", "u": "cultista", "e": "eco",
	"t": "rastejante", "k": "carnical", "m": "morcego", "i": "inchado", "l": "lamentadora", "v": "olho",
	"h": "armadura", "x": "cova",
	# Ilha da Fome (maiúsculas)
	"C": "catador", "F": "faminto", "L": "ladrao", "K": "cozinheiro", "G": "guardiao_despensa", "P": "padeiro", "M": "mimico",
	"R": "corredor", "A": "armadilhador", "D": "desafiador", "T": "gladiador", "Y": "apoiador", "W": "atirador"}
## "m" é um bando: 3 morcegos por letra.
const BANDO := {"morcego": 3, "faminto": 2} # Faminto anda em dupla (e fica mais forte em grupo)
## "!" no mapa = emboscada: quando alguém pisa perto, monstros saem da terra em volta.
## Quais monstros: campo "emboscada" do capítulo (senão, zumbis e rastejantes).
const AMBUSH_RADIUS := 3.2
const AMBUSH_DEFAULT := ["zumbi", "rastejante", "rastejante"]
var _ambushes: Array = []
var _mob_spots: Array = [] # mapa aberto: monstros que nascem quando alguém chega perto ({tipo, cel, bando})
const MOB_WAKE := 40.0 # metros
var _hp_scale := 1.0
var input_blocked := false
var hub := false # acampamento (Data.ACAMPAMENTO_INDEX): sem missão, com estações e bonecos de treino
var camp: Node3D # scripts/acampamento.gd

func _ready() -> void:
	add_to_group("world_root")
	chapter = Data.chapter(chapter_index)
	hub = chapter_index == Data.ACAMPAMENTO_INDEX
	dificuldade = 0 if hub else Net.dificuldade
	_rows = PackedStringArray(chapter.get("mapa", []))
	terreno = str(chapter.get("terreno", ""))
	_load_relevo()
	_build_environment()
	_build_level()

	entities = Node3D.new()
	entities.name = "Entities"
	add_child(entities)
	spawner = MultiplayerSpawner.new()
	spawner.name = "Spawner"
	spawner.spawn_function = _spawn_entity
	entities.add_child(spawner)
	spawner.spawn_path = spawner.get_path_to(entities)

	camera = Camera3D.new()
	camera.fov = 45
	camera.far = 200
	camera.near = 0.5 # a câmera fica longe (17 m+): mais precisão de profundidade, sem textura brigando
	add_child(camera)
	camera.position = _cell_center(_first_cell("S")) + Vector3(0, 17, 11)
	camera.look_at(camera.position - Vector3(0, 17, 11))

	_build_hud()
	if missao:
		missao.build_hud(_hud_root_node)
	if terreno != "":
		# mapa aberto: minimapa no canto e o mapa inteiro na tecla M
		minimapa = preload("res://scripts/ui/mapa_ilha.gd").new()
		_hud_root_node.add_child(minimapa)
		minimapa.setup(self, false)
		mapa_cheio = preload("res://scripts/ui/mapa_ilha.gd").new()
		_hud_root_node.add_child(mapa_cheio)
		mapa_cheio.setup(self, true)
	if not hub or not Data.get_meta("camp_seen", false):
		_show_story(chapter.get("titulo", ""), chapter.get("introducao", []), 9.0 if not hub else 6.0)
		Data.set_meta("camp_seen", true)
	Net.players_changed.connect(_on_players_changed)
	Net.call_host(self, "_peer_ready")

# ---------- Montagem do mapa ----------

func _cell_center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL + CELL / 2.0, cell_h(cell.x, cell.y), cell.y * CELL + CELL / 2.0)

# ---------- Relevo (mapa aberto) ----------

const NADO_Y := -0.75 # pés do herói nadando (a água fica em -0,32: aparece do peito pra cima)
const MASK_AGUA := 8 # colisão da água onde se nada: barra monstros e aliados, não os heróis
var _swim := {} # Vector2i → true (mar perto da costa onde dá pra nadar)

func is_swim(x: int, y: int) -> bool:
	return _swim.has(Vector2i(x, y))

func swimming_at(pos: Vector3) -> bool:
	return not _swim.is_empty() and _swim.has(Vector2i(floori(pos.x / CELL), floori(pos.z / CELL)))

func _load_relevo() -> void:
	for c in chapter.get("nado", []):
		_swim[Vector2i(int(c[0]), int(c[1]))] = true
	var rows: Array = chapter.get("relevo", [])
	if rows.is_empty():
		return
	_rel_w = str(rows[0]).length()
	_relevo.resize(_rel_w * rows.size())
	for y in rows.size():
		var r := str(rows[y])
		for x in _rel_w:
			_relevo[y * _rel_w + x] = maxf(0.0, RELEVO_ALT.find(r[x]) * 0.25) if x < r.length() else 0.0

## Altura do chão numa célula (0 fora do mapa aberto).
func cell_h(x: int, y: int) -> float:
	if _relevo.is_empty() or x < 0 or y < 0 or x >= _rel_w or y * _rel_w + x >= _relevo.size():
		return 0.0
	return _relevo[y * _rel_w + x]

## Altura do chão num ponto, suave entre as células (rampas). Células que bloqueiam usam a altura da célula onde se está.
func ground_y(pos: Vector3) -> float:
	if _relevo.is_empty():
		return 0.0
	var fx := pos.x / CELL - 0.5
	var fz := pos.z / CELL - 0.5
	var x0 := floori(fx)
	var z0 := floori(fz)
	var tx := fx - x0
	var tz := fz - z0
	var hx := floori(pos.x / CELL)
	var hz := floori(pos.z / CELL)
	var here := NADO_Y if is_swim(hx, hz) else cell_h(hx, hz)
	var hs := []
	for k in 4:
		var cx := x0 + (k % 2)
		var cz := z0 + (k / 2)
		var c := _cell_at_raw(cx, cz)
		var h := cell_h(cx, cz)
		if is_swim(cx, cz):
			h = NADO_Y # entra na água aos poucos pela areia
		elif RELEVO_ANDA.contains(c) or absf(h - here) > 0.75:
			h = here
		hs.append(h)
	return lerpf(lerpf(hs[0], hs[1], tx), lerpf(hs[2], hs[3], tx), tz)

func _cell_at_raw(x: int, y: int) -> String:
	if y < 0 or y >= _rows.size() or x < 0 or x >= _rows[y].length():
		return "#"
	return _rows[y][x]

## Borda estreita do penhasco: anda bem devagar, colado na pedra.
func terrain_speed(pos: Vector3) -> float:
	if terreno == "":
		return 1.0
	if swimming_at(pos):
		return 0.55 # nadando
	return 0.45 if _cell_at_raw(floori(pos.x / CELL), floori(pos.z / CELL)) == ";" else 1.0

func _cell_at(x: int, y: int) -> String:
	if y < 0 or y >= _rows.size() or x < 0 or x >= _rows[y].length():
		return "#"
	var c := _rows[y][x]
	if terreno != "":
		# no terreno, tudo que bloqueia conta como parede (rocha, casas, árvores, cercas, caixotes, água e portão fechado)
		if "WPT|X~".contains(c) or (missao and missao.closed_cell(x, y)):
			return "#"
	return c

func _cells_of(symbol: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in _rows.size():
		for x in _rows[y].length():
			if _rows[y][x] == symbol:
				found.append(Vector2i(x, y))
	return found

func _first_cell(symbol: String) -> Vector2i:
	var cells := _cells_of(symbol)
	return cells[0] if not cells.is_empty() else Vector2i(1, 1)

## Ambiente do capítulo (campo "ambiente" no capitulos.json; o que faltar usa o padrão do capítulo 1).
## Tremor da câmera (pisões grandes). Mais fraco longe do jogador local.
var _shake := 0.0
@rpc("any_peer", "reliable")
func shake(amount: float, pos: Vector3) -> void:
	if not is_instance_valid(local_player):
		return
	var falloff: float = clamp(1.0 - local_player.position.distance_to(pos) / 18.0, 0.0, 1.0)
	_shake = max(_shake, amount * falloff)

## Capítulos mais difíceis: monstros batem mais forte ("dificuldade" no capitulos.json).
func enemy_damage_scale() -> float:
	return 1.0 + (float(chapter.get("dificuldade", 1.0)) - 1.0) * 0.6

func _env(key: String, default):
	var amb: Dictionary = chapter.get("ambiente", {})
	if not amb.has(key):
		return default
	return Color(amb[key]) if default is Color else float(amb[key])

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _env("fundo", Color("050c19"))
	var luz: Color = _env("luz", Color("96bad1"))
	var neb: Color = _env("neblina", Color(0.05, 0.04, 0.07))
	# Céu procedural: a câmera de cima nunca vê o céu, mas ele ilumina (topo claro, base escura) e reflete na água
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = luz.darkened(0.25)
	sky_mat.sky_horizon_color = luz.lerp(neb, 0.35).lightened(0.1)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color.darkened(0.35)
	sky_mat.ground_bottom_color = luz.darkened(0.8)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64 # reflexo borrado basta (e custa quase nada)
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL # tween de cor (arena tingida) não trava o quadro
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = luz
	env.ambient_light_sky_contribution = 0.6 # 60% céu (direcional), 40% a cor do capítulo
	env.ambient_light_energy = _env("luz_forca", 0.55) * CLIMA_LUZ
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = neb
	env.fog_density = _env("neblina_densidade", 0.008) * CLIMA_NEBLINA * 0.75
	env.fog_height = 0.4          # neblina baixa: mais grossa no mar, vales e pé das paredes
	env.fog_height_density = 0.12
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.2 # o AgX tira cor; devolve um pouco
	var g := Gradient.new() # leve "color grading": sombra puxando pro azul, luz pro quente
	g.set_color(0, Color(0.015, 0.03, 0.05))
	g.set_color(1, Color(1.0, 0.97, 0.92))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	env.adjustment_color_correction = gt
	env.glow_intensity = 0.4
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1 # só o que brilha de verdade (emissão, chamas, brilho da água)
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	for i in 7:
		env.set_glow_level(i, [0.0, 1.0, 1.0, 0.6, 0.3, 0.0, 0.0][i])
	var we := WorldEnvironment.new()
	we.environment = env
	_env_res = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	sun.light_energy = _env("sol_forca", 0.79) * CLIMA_LUZ
	sun.light_color = _env("sol", Color(0.75, 0.75, 0.95))
	sun.shadow_enabled = true
	sun.directional_shadow_split_1 = 0.4
	sun.shadow_blur = 1.5
	add_child(sun)
	_sun = sun
	add_to_group("mundo")
	aplicar_qualidade()

## Qualidade gráfica (Configurações > Vídeo): 0 = baixo, 1 = médio, 2 = alto. Dá pra chamar no meio da partida.
func aplicar_qualidade() -> void:
	if _env_res == null or _sun == null:
		return
	var q: int = Data.qualidade_grafica
	_env_res.glow_enabled = q >= 1
	_env_res.adjustment_enabled = q >= 1
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 45.0 if q == 0 else 70.0 # era 100 (padrão): sombra mais nítida e menos blocos no passe
	_sun.directional_shadow_blend_splits = q >= 2
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	if terreno_node and terreno_node.material:
		terreno_node.material.set_shader_parameter("quina", 0.0 if q == 0 else 0.18)

## Fase final do Clone do Devorador: a arena fica avermelhada e roxa (e volta ao normal quando ele cai).
var _tinta_orig := {}
@rpc("any_peer", "reliable")
func arena_tingida(on: bool) -> void:
	if _env_res == null or _sun == null:
		return
	if _tinta_orig.is_empty():
		_tinta_orig = {"luz": _env_res.ambient_light_color, "sol": _sun.light_color, "neblina": _env_res.fog_light_color}
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_env_res, "ambient_light_color", Color(0.85, 0.35, 0.55) if on else _tinta_orig["luz"], 1.5)
	tw.tween_property(_sun, "light_color", Color(1.0, 0.45, 0.5) if on else _tinta_orig["sol"], 1.5)
	tw.tween_property(_env_res, "fog_light_color", Color(0.25, 0.04, 0.12) if on else _tinta_orig["neblina"], 1.5)

func _build_level() -> void:
	if terreno != "":
		_build_terrain()
		return
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(CELL, 0.2, CELL)
	floor_mesh.material = _map_material("chao", 0.95)

	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(CELL, WALL_HEIGHT, CELL)
	wall_mesh.material = _map_material("parede", 0.9)

	var floors: Array[Transform3D] = []
	var floor_colors: Array[Color] = []
	var walls: Array[Transform3D] = []
	var wall_colors: Array[Color] = []
	var body := StaticBody3D.new()
	body.name = "Walls"
	body.collision_layer = MASK_WORLD
	body.collision_mask = 0
	add_child(body)
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(CELL, WALL_HEIGHT * 2, CELL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234

	for y in _rows.size():
		for x in _rows[y].length():
			var c := _rows[y][x]
			var center := _cell_center(Vector2i(x, y))
			if c == "#":
				if not _touches_floor(x, y):
					continue
				walls.append(Transform3D(Basis(), center + Vector3(0, WALL_HEIGHT / 2.0, 0)))
				var shade := rng.randf_range(0.85, 1.1)
				wall_colors.append(preload("res://scripts/acampamento.gd").wall_color(rng) if hub else Color(0.33, 0.3, 0.36) * shade)
				var shape := CollisionShape3D.new()
				shape.shape = wall_shape
				shape.position = center + Vector3(0, WALL_HEIGHT / 2.0, 0)
				body.add_child(shape)
			else:
				floors.append(Transform3D(Basis(), center + Vector3(0, -0.1, 0)))
				var checker := 1.0 if (x + y) % 2 == 0 else 0.9
				floor_colors.append(preload("res://scripts/acampamento.gd").floor_color(x, y, rng) if hub else Color(0.24, 0.21, 0.2) * checker * rng.randf_range(0.92, 1.05))

	_add_sectors(floor_mesh, floors, floor_colors)
	_add_sectors(wall_mesh, walls, wall_colors)

	# Chão sólido embaixo de tudo.
	var ground := StaticBody3D.new()
	ground.collision_layer = MASK_WORLD
	var ground_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var width := 0
	for r in _rows:
		width = max(width, r.length())
	box.size = Vector3(width * CELL, 1, _rows.size() * CELL)
	ground_shape.shape = box
	ground_shape.position = Vector3(width * CELL / 2.0, -0.5, _rows.size() * CELL / 2.0)
	ground.add_child(ground_shape)
	add_child(ground)

	if hub:
		camp = preload("res://scripts/acampamento.gd").new()
		add_child(camp)
		camp.build(self)
		return
	var ruins := preload("res://assets/mapa/ruinas.gd").new()
	add_child(ruins)
	ruins.build(self)
	# Cor das tochas por capítulo
	var torch: Color = _env("tochas", Color("ff9a43"))
	for light in ruins.find_children("*", "OmniLight3D", true, false):
		light.light_color = torch
		light.set_meta("base", light.light_energy)
		_lamps.append(light)

# Grupos de 8 m para limitar o número de luzes que disputam a mesma malha.
func _add_sectors(mesh: Mesh, transforms: Array[Transform3D], colors: Array[Color]) -> void:
	var sectors := {}
	for i in transforms.size():
		var cell := (transforms[i].origin / 8.0).floor()
		if not sectors.has(cell): sectors[cell]=[]
		sectors[cell].append(i)
	for ids in sectors.values():
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=mesh
		mm.instance_count=ids.size()
		for j in ids.size():
			mm.set_instance_transform(j, transforms[ids[j]])
			mm.set_instance_color(j,colors[ids[j]])
		var layer := MultiMeshInstance3D.new()
		layer.multimesh=mm
		add_child(layer)

func _map_material(map_name: String, roughness: float) -> Material:
	if hub:
		# acampamento: grama e madeira lisas (a cor vem de cada casa)
		var plain := StandardMaterial3D.new()
		plain.vertex_color_use_as_albedo = true
		plain.roughness = roughness
		return plain
	var custom := "res://assets/mapa/%s.tres" % map_name
	if ResourceLoader.exists(custom):
		return load(custom)
	if not ResourceLoader.exists("res://assets/mapa/%s.png" % map_name):
		var stone := ShaderMaterial.new()
		stone.shader = preload("res://assets/mapa/pedra.gdshader")
		stone.set_shader_parameter("wall",map_name=="parede")
		stone.set_shader_parameter("estilo", {"ilha": 1, "floresta": 2}.get(str(chapter.get("tema", "")), 0))
		stone.set_shader_parameter("tint", _env("tinta_parede" if map_name == "parede" else "tinta_chao", Color.WHITE))
		return stone
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = roughness
	var tex := "res://assets/mapa/%s.png" % map_name
	if ResourceLoader.exists(tex):
		mat.albedo_texture = load(tex)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE * 0.5
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return mat

func _touches_floor(x: int, y: int) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if _cell_at(x + dx, y + dy) != "#":
				return true
	return false

func _touches_wall(x: int, y: int) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _cell_at(x + d.x, y + d.y) == "#":
			return true
	return false

# ---------- Surgimento (anfitrião decide; o Spawner replica) ----------

func _spawn_entity(data: Dictionary) -> Node:
	var node: Node3D
	match data["k"]:
		"player":
			node = PlayerScript.new()
			node.setup(self, data)
			if data["id"] == Net.my_id():
				local_player = node
		"enemy":
			node = EnemyScript.new()
			node.setup(self, data)
			if node.is_boss():
				boss = node
		"proj":
			node = ProjectileScript.new()
			node.setup(self, data)
		"pickup":
			node = PickupScript.new()
			node.setup(self, data)
		"ally":
			node = AllyScript.new()
			node.setup(self, data)
	node.name = data["name"]
	return node

func _new_name(prefix: String) -> String:
	_next_id += 1
	return "%s%d" % [prefix, _next_id]

@rpc("any_peer", "reliable")
func _peer_ready() -> void:
	if not Net.is_host():
		return
	_ready_peers[Net.sender_id()] = true
	_try_start()

func _try_start() -> void:
	if _started:
		return
	for id in Net.players:
		if not _ready_peers.has(id):
			return
	_started = true
	var starts := _cells_of("S")
	var ids := Net.players.keys()
	ids.sort()
	if missao:
		missao.resume_saved_act() # já venceu o Ato 1: recomeça no ato salvo, na fogueira dele
	for i in ids.size():
		var id: int = ids[i]
		var info: Dictionary = Net.players[id]
		var pos := _cell_center(starts[i % starts.size()])
		if missao and missao.fogo != "":
			pos = missao.checkpoint_pos() + Vector3((i % 2) * 1.4 - 0.7, 0, (i / 2) * 1.4)
		spawner.spawn({"k": "player", "name": "P%d" % id, "id": id, "c": info["personagem"], "n": info["nome"],
			"p": pos})
	# Mais vida com mais jogadores, e cada capítulo é mais difícil ("dificuldade" no capitulos.json)
	if hub:
		for cell in _cells_of("4"):
			spawn_enemy("boneco", _cell_center(cell), 1.0)
		return
	var hp_scale: float = (1.0 + 0.35 * (ids.size() - 1)) * float(chapter.get("dificuldade", 1.0))
	_hp_scale = hp_scale
	if terreno != "":
		_spawn_terrain_pickups()
		_mob_spots = chapter.get("missao", {}).get("inimigos", []).duplicate(true)
		if missao:
			missao.send_state()
		return
	for symbol in MONSTER_SYMBOLS:
		var kind: String = MONSTER_SYMBOLS[symbol]
		for cell in _cells_of(symbol):
			for k in _how_many(BANDO.get(kind, 1)):
				var jitter := Vector3.ZERO if k == 0 else Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7))
				spawn_enemy(kind, _cell_center(cell) + jitter, hp_scale)
	for cell in _cells_of("!"):
		_ambushes.append(_cell_center(cell))
	for cell in _cells_of("B"):
		spawn_enemy(chapter.get("chefe", "chefe"), _cell_center(cell), hp_scale)
	var dif := Data.dificuldade(dificuldade)
	for cell in _cells_of("c"):
		if randf() < float(dif["comida"]):
			spawn_pickup(PickupScript.random_food(), _cell_center(cell))
	for cell in _cells_of("p"):
		if randf() < float(dif["comida"]):
			spawn_pickup("vida", _cell_center(cell))
	for cell in _cells_of("$"):
		if randf() >= float(dif["itens"]):
			continue # baús ficam mais raros nas dificuldades altas
		spawner.spawn({"k": "pickup", "name": _new_name("I"), "tipo": "bau", "p": _cell_center(cell), "tier": chapter_index})

## Mapa aberto (Ilha da Fome): terreno feito de blocos + missão com objetivos e puzzles.
func _build_terrain() -> void:
	var t := preload("res://scripts/terreno_ilha.gd").new()
	t.name = "TerrenoIlha"
	terreno_node = t
	add_child(t)
	t.build(self)
	var ground := StaticBody3D.new()
	ground.collision_layer = MASK_WORLD
	var ground_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var width := 0
	for r in _rows:
		width = max(width, r.length())
	box.size = Vector3(width * CELL + 200.0, 1, _rows.size() * CELL + 200.0)
	ground_shape.shape = box
	ground_shape.position = Vector3(width * CELL / 2.0, -0.5, _rows.size() * CELL / 2.0)
	ground.add_child(ground_shape)
	add_child(ground)
	if chapter.has("missao"):
		missao = preload("res://scripts/missao_ato.gd").new()
		missao.setup(self)
		add_child(missao)

## Comida e baús do mapa aberto vêm da lista de objetos da missão.
func _spawn_terrain_pickups() -> void:
	var dif := Data.dificuldade(dificuldade)
	for o in chapter.get("missao", {}).get("objetos", []):
		var pos := _cell_center(Vector2i(int(o["cel"][0]), int(o["cel"][1])))
		match str(o["tipo"]):
			"comida":
				if randf() < float(dif["comida"]):
					spawn_pickup(PickupScript.random_food(), pos)
			"bau":
				if terreno != "":
					continue # mapa aberto: o baú fica dentro de casa e abre com F (missao_ato)
				if randf() < float(dif["itens"]):
					spawner.spawn({"k": "pickup", "name": _new_name("I"), "tipo": "bau", "p": pos, "tier": chapter_index})
			"barril_mar": # barril boiando: sempre tem item (dá trabalho chegar nadando)
				spawner.spawn({"k": "pickup", "name": _new_name("I"), "tipo": "barril", "p": Vector3(pos.x, -0.3, pos.z), "tier": chapter_index})

## Quantos monstros nascem num ponto: o bando × a quantidade da dificuldade (a fração vira sorteio).
## Mais jogadores na partida (mesmo PC ou online) = mais monstros: +50% por jogador a mais (2 → ×1,5, 3 → ×2, 4 → ×2,5).
const MONSTROS_POR_JOGADOR := 0.5
func mult_jogadores() -> float:
	var n: int = maxi(get_tree().get_nodes_in_group("players").size(), Net.players.size())
	return 1.0 + MONSTROS_POR_JOGADOR * maxi(0, n - 1)

const MAIS_MONSTROS := 1.5 # v58: +50% de monstros em todo bando (masmorras e Ilha da Fome)
func _how_many(base: int) -> int:
	var want: float = base * MAIS_MONSTROS * float(Data.dificuldade(dificuldade)["monstros"]) * mult_jogadores()
	return int(want) + (1 if randf() < want - int(want) else 0)

func spawn_enemy(kind: String, pos: Vector3, hp_scale: float, extra := {}) -> Node:
	# Dificuldade: monstros e chefe ficam com mais vida e mais dano
	var dif := Data.dificuldade(dificuldade)
	var boss: bool = EnemyScript.TYPES.get(kind, {}).get("chefe", false)
	if kind != "boneco":
		hp_scale *= float(dif["chefe_vida" if boss else "vida"])
		if boss:
			hp_scale *= float(chapter.get("vida_chefes", 1.0)) # capítulo pode deixar os chefes mais resistentes
	var data := {"k": "enemy", "name": _new_name("E"), "tipo": kind, "p": pos, "hp_scale": hp_scale,
		"dano": float(dif["chefe_dano" if boss else "dano"]) * float(chapter.get("dano_monstros", 1.0)) if kind != "boneco" else 1.0, "dif": dificuldade}
	data.merge(extra)
	return spawner.spawn(data)

## Mapa aberto: o bando do ponto nasce quando algum jogador chega perto (mantém pouca coisa viva por vez).
func _wake_mob_spots() -> void:
	var players := get_tree().get_nodes_in_group("players")
	_sleep_far_mobs(players)
	if _mob_spots.is_empty():
		return
	for spot in _mob_spots.duplicate():
		var pos := _cell_center(Vector2i(int(spot["cel"][0]), int(spot["cel"][1])))
		for p in players:
			if Vector3(p.position.x, 0, p.position.z).distance_to(Vector3(pos.x, 0, pos.z)) <= MOB_WAKE:
				_mob_spots.erase(spot)
				var n: int = int(spot["fixo"]) if spot.has("fixo") else maxi(1, _how_many(int(spot.get("bando", 1))))
				spot.erase("fixo")
				spot["_dormindo"] = 0
				for k in n:
					var jitter := Vector3.ZERO if k == 0 else Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
					var e = spawn_enemy(str(spot["tipo"]), pos + jitter, _hp_scale)
					if e:
						e.set_meta("spot", spot)
				break

## Monstros de um ponto que ficaram longe de todo mundo (sem estar brigando) voltam a dormir:
## somem e o ponto volta pra lista, só com os que estavam vivos. Mantém o mapa leve.
const MOB_SLEEP := 70.0 # metros (bem mais longe que MOB_WAKE, pra não ficar piscando)
func _sleep_far_mobs(players: Array) -> void:
	if players.is_empty():
		return
	var voltam := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.has_meta("spot") or not e.is_alive() or e.is_boss() or e.is_queued_for_deletion():
			continue
		var perto := false
		for p in players:
			if Vector3(p.position.x, 0, p.position.z).distance_to(Vector3(e.position.x, 0, e.position.z)) <= MOB_SLEEP:
				perto = true
				break
		if perto:
			continue
		var spot: Dictionary = e.get_meta("spot")
		spot["_dormindo"] = int(spot.get("_dormindo", 0)) + 1
		if e._sack != "": # Ladrão/Catador que dorme devolve a comida roubada
			spawn_pickup(e._sack, e.position)
			e._sack = ""
		e.queue_free()
		if not spot in voltam:
			voltam.append(spot)
	for spot in voltam:
		var acordados := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.has_meta("spot") and e.get_meta("spot") == spot and not e.is_queued_for_deletion() and e.is_alive():
				acordados += 1
		if acordados == 0 and not spot in _mob_spots:
			spot["fixo"] = int(spot["_dormindo"])
			_mob_spots.append(spot)

## Guardião do ato (etapa "chefe" da missão): nasce no meio da arena.
func spawn_mission_boss(kind: String, cell: Vector2i) -> void:
	if is_instance_valid(boss):
		return
	var e = spawn_enemy(kind, _cell_center(cell), _hp_scale, {"surge": true})
	if e:
		e.aggro = true
	Net.call_all(self, "show_toast", ["%s apareceu!" % str(EnemyScript.TYPES.get(kind, {}).get("nome", kind)).to_upper(), 3.0])
	Net.call_all(self, "fx_named", ["chefe_furia", _cell_center(cell), 4.0, Color(1, 0.6, 0.2, 0.8), 0.8])
	Net.call_all(self, "shake", [0.4, _cell_center(cell)])

## Emboscadas: confere se alguém chegou perto de um "!".
func _check_ambushes() -> void:
	for spot in _ambushes.duplicate():
		for p in get_tree().get_nodes_in_group("players"):
			if not p.downed and Vector3(p.position.x, 0, p.position.z).distance_to(spot) <= AMBUSH_RADIUS:
				_ambushes.erase(spot)
				_spring_ambush(spot)
				break

func _spring_ambush(spot: Vector3, lista: Array = [], aviso := "EMBOSCADA!", raio_min := 2.0, raio_max := 4.6) -> void:
	var kinds: Array = (lista if not lista.is_empty() else chapter.get("emboscada", AMBUSH_DEFAULT)).duplicate()
	var base_n := kinds.size()
	var extra := int(round(base_n * mult_jogadores())) - base_n # emboscada também cresce com o grupo
	for i in maxi(extra, get_tree().get_nodes_in_group("players").size() - 1):
		kinds.append(kinds[i % base_n])
	var cells: Array = []
	var center := Vector2i(floori(spot.x / CELL), floori(spot.z / CELL))
	var r := ceili(raio_max)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := center + Vector2i(dx, dy)
			var d := Vector2(dx, dy).length()
			if d >= raio_min and d <= raio_max and _cell_at(c.x, c.y) != "#" and has_line_of_sight(spot, _cell_center(c)):
				cells.append(c)
	cells.shuffle()
	if cells.is_empty():
		cells = [center]
	for i in kinds.size():
		var e = spawn_enemy(str(kinds[i]), _cell_center(cells[i % cells.size()]), _hp_scale, {"surge": true})
		if e:
			e.aggro = true
	Net.call_all(self, "show_toast", [aviso, 2.5])
	Net.call_all(self, "fx_named", ["emboscada", spot, 5.0, Color(0.8, 0.1, 0.05, 0.6), 0.8])
	Net.call_all(self, "shake", [0.3, spot])

# ---------- Escuridão (fúria do Coveiro) ----------
var _env_res: Environment
var _sun: DirectionalLight3D
var _lamps: Array = []
var _dark_tween: Tween
var _dark_light: OmniLight3D

@rpc("authority", "reliable")
func darkness(duration: float) -> void:
	if _env_res == null:
		return
	duration = clampf(duration, 0.5, 20.0)
	show_toast("As luzes se apagaram... fiquem juntos!", 2.5)
	Som.play("escuridao")
	if _dark_tween and _dark_tween.is_valid():
		_dark_tween.kill()
	var base_amb: float = _env("luz_forca", 0.55) * CLIMA_LUZ
	var base_sun: float = _env("sol_forca", 0.79) * CLIMA_LUZ
	if is_instance_valid(local_player) and not is_instance_valid(_dark_light):
		_dark_light = OmniLight3D.new()
		_dark_light.light_color = Color(1.0, 0.85, 0.65)
		_dark_light.omni_range = 5.5
		_dark_light.light_energy = 0.0
		_dark_light.position.y = 2.2
		local_player.add_child(_dark_light)
	_dark_tween = create_tween()
	_dark_tween.set_parallel(true)
	_dark_tween.tween_property(_env_res, "ambient_light_energy", base_amb * 0.08, 0.6)
	_dark_tween.tween_property(_sun, "light_energy", base_sun * 0.05, 0.6)
	for l in _lamps:
		if is_instance_valid(l):
			_dark_tween.tween_property(l, "light_energy", 0.15, 0.6)
	if is_instance_valid(_dark_light):
		_dark_tween.tween_property(_dark_light, "light_energy", 1.3, 0.6)
	_dark_tween.chain().tween_interval(duration)
	_dark_tween.chain().set_parallel(true)
	_dark_tween.tween_property(_env_res, "ambient_light_energy", base_amb, 1.2)
	_dark_tween.tween_property(_sun, "light_energy", base_sun, 1.2)
	for l in _lamps:
		if is_instance_valid(l):
			_dark_tween.tween_property(l, "light_energy", l.get_meta("base", 2.65), 1.2)
	if is_instance_valid(_dark_light):
		_dark_tween.tween_property(_dark_light, "light_energy", 0.0, 1.2)

func is_dark() -> bool:
	return _dark_tween != null and _dark_tween.is_running()

func spawn_pickup(kind: String, pos: Vector3) -> void:
	spawner.spawn({"k": "pickup", "name": _new_name("I"), "tipo": kind, "p": pos})

func spawn_item(item: Dictionary, pos: Vector3) -> void:
	spawner.spawn({"k": "pickup", "name": _new_name("I"), "tipo": "equip", "p": pos, "item": item})

## Sorte do grupo (média do Colar da Sorte de todo mundo).
func team_luck() -> float:
	var total := 0.0
	var players := get_tree().get_nodes_in_group("players")
	for p in players:
		total += float(p.sorte)
	return total / max(1, players.size())

func spawn_projectile(pos: Vector3, dir: Vector3, damage: float, kind := "flecha") -> void:
	spawner.spawn({"k": "proj", "name": _new_name("R"), "p": pos, "d": dir, "dmg": damage, "t": kind})

func _on_players_changed() -> void:
	if not Net.is_host():
		return
	# Alguém saiu no meio da partida: remove o personagem.
	for p in get_tree().get_nodes_in_group("players"):
		if not Net.players.has(p.peer_id):
			p.queue_free()
	if hub and _started and not _camp_reload:
		# alguém entrou ou trocou de herói: todo mundo volta pra fogueira com o elenco novo
		for id in Net.players:
			var node := entities.get_node_or_null("P%d" % id)
			if node == null or node.character_id != str(Net.players[id]["personagem"]):
				_camp_reload = true
				Net.go_to_camp.call_deferred()
				return
	_try_start()

var _camp_reload := false

## Chamado pelo monstro no anfitrião quando morre.
func on_enemy_died(enemy: Node3D) -> void:
	# XP pro grupo todo (cada um guarda o seu no próprio computador)
	var xp: int = int(round(Prog.XP_POR_MONSTRO.get(enemy.kind, 5) * float(Data.dificuldade(dificuldade)["xp"])))
	var killer: int = int(enemy.get("_last_attacker")) if enemy.get("_last_attacker") != null else 0
	for p in get_tree().get_nodes_in_group("players"):
		Net.call_peer(p, p.peer_id, "gain_xp", [xp, str(enemy.kind) if p.peer_id == killer else "", enemy.is_boss()])
	var luck := team_luck()
	if enemy.is_boss():
		# Recompensa do chefe: 2 peças (pelo menos Raras) pra cada jogador
		for p in get_tree().get_nodes_in_group("players"):
			for i in BOSS_ITEMS:
				Net.call_peer(p, p.peer_id, "receive_item", [Itens.roll(chapter_index, luck, true)])
			# o item único do chefe (sempre cai, pra todo mundo)
			var unique := Itens.make_unique(enemy.kind, chapter_index)
			if not unique.is_empty():
				Net.call_peer(p, p.peer_id, "receive_item", [unique])
		# dá tempo de ver o chefe cair e sumir antes da tela de vitória
		if missao:
			missao.boss_defeated() # o ato seguinte continua no mesmo mapa; o capítulo só acaba na última etapa
			if missao.fim:
				_end_mission_later(true, 5.5)
		else:
			_end_mission_later(true, 1.5)
		return
	var roll := randf()
	var scarce: float = float(Data.dificuldade(dificuldade)["comida"]) # comida e cura mais escassas
	var food_chance := FOOD_DROP * (1.0 + luck * 0.5) * scarce
	if roll < food_chance:
		spawn_pickup(PickupScript.random_food(), enemy.position)
	elif roll < food_chance + LIFE_DROP * (1.0 + luck * 0.5) * scarce:
		spawn_pickup("vida", enemy.position)
	var item_chance: float = ITEM_DROP.get(enemy.kind, 0.02) * (1.0 + luck) * float(Data.dificuldade(dificuldade)["itens"]) # sorte pode passar dos 10%
	if randf() < item_chance:
		spawn_item(Itens.roll(chapter_index, luck), enemy.position + Vector3(0.6, 0, 0.6))

# ---------- Invocações e apoio (pedidos dos jogadores; o anfitrião confere) ----------

## Quantas de cada invocação um jogador pode ter ao mesmo tempo.
const ALLY_LIMITS := {"rascunho": 2, "anatomia": 3, "placa": 1, "sombra": 1, "pizza": 1, "gigante": 1}

## Um jogador pede uma invocação (Prompt, Mister). O anfitrião limita e cria.
@rpc("any_peer", "reliable")
func request_ally(tipo: String, pos: Vector3, tempo: float, dano: float, look: String) -> void:
	if not Net.is_host() or not ALLY_LIMITS.has(tipo):
		return
	var owner_id := Net.sender_id()
	var mine := get_tree().get_nodes_in_group("allies").filter(func(a): return a.owner_id == owner_id and a.tipo == tipo and not a.is_queued_for_deletion())
	mine.sort_custom(func(a, b): return a.life < b.life)
	while mine.size() >= ALLY_LIMITS[tipo]:
		mine.pop_front().expire()
	var cell := Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
	if _cell_at(cell.x, cell.y) == "#":
		return
	spawner.spawn({"k": "ally", "name": _new_name("A"), "tipo": tipo, "p": Vector3(pos.x, 0, pos.z),
		"dono": owner_id, "tempo": clampf(tempo, 0.5, 12.0), "dano": clampf(dano, 0.0, 30.0), "look": look})

# ---------- SB-Poderes (scripts/kits/poderes.gd) ----------

## Prato Feito: a comida solta perto voa até a boca do Devorador (roda em todos; o anfitrião entrega).
@rpc("any_peer", "reliable")
func pull_food(center: Vector3, radius: float, to: Vector3, time: float) -> void:
	radius = clampf(radius, 0.0, 12.0)
	for f in get_tree().get_nodes_in_group("food"):
		if f.position.distance_to(center) <= radius:
			var tw: Tween = f.create_tween()
			tw.tween_property(f, "position", Vector3(to.x, ground_y(to), to.z), clampf(time, 0.05, 2.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## Copiar e Colar: duplica o rascunho mais novo do jogador (a cópia herda o tempo que falta).
@rpc("any_peer", "reliable")
func request_copy(pos: Vector3) -> void:
	if not Net.is_host():
		return
	var owner_id := Net.sender_id()
	var best: Node = null
	for a in get_tree().get_nodes_in_group("allies"):
		if a.owner_id == owner_id and a.tipo == "rascunho" and not a.copia and a.is_alive() and (best == null or a.life > best.life):
			best = a
	if best == null:
		return
	for a in get_tree().get_nodes_in_group("allies"):
		if a.owner_id == owner_id and a.copia:
			a.expire() # só uma cópia por vez
	var cell := Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
	if _cell_at(cell.x, cell.y) == "#":
		pos = best.position
	spawner.spawn({"k": "ally", "name": _new_name("A"), "tipo": "rascunho", "p": Vector3(pos.x, 0, pos.z),
		"dono": owner_id, "tempo": clampf(best.life, 0.5, 12.0), "dano": best.dano, "look": best.look, "copia": true})

## Ctrl + Z: desfaz o rascunho mais novo e cega os monstros perto dele com grafite.
@rpc("any_peer", "reliable")
func request_undo(radius: float, blind: float) -> void:
	if not Net.is_host():
		return
	var owner_id := Net.sender_id()
	var newest: Node = null
	for a in get_tree().get_nodes_in_group("allies"):
		if a.owner_id == owner_id and a.tipo == "rascunho" and a.is_alive() and (newest == null or a.tempo_inicial - a.life < newest.tempo_inicial - newest.life):
			newest = a
	var who: Node = entities.get_node_or_null("P%d" % owner_id)
	if newest == null:
		if who:
			Net.call_peer(who, who.peer_id, "hab_feedback", ["desfazer_nada", 0.0])
		return
	var at: Vector3 = newest.position
	var from_tech: bool = newest.tempo_inicial >= 7.5 and not newest.copia
	newest.expire()
	Net.call_all(self, "fx_named", ["grafite_nuvem", at, clampf(radius, 0.5, 6.0), Color(0.3, 0.3, 0.35, 0.85), 0.6])
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.position.distance_to(at) <= clampf(radius, 0.5, 6.0) + e.radius:
			e.take_hit(0.0, Vector3.ZERO, 0.0, owner_id, {"cegar": clampf(blind, 0.0, 5.0), "atordoar": 0.4})
	if who and from_tech:
		Net.call_peer(who, who.peer_id, "hab_feedback", ["desfazer", 0.5])

## Fora da Moldura: desenhos do jogador dentro do quadro viram gigantes. Quadro vazio: boneco gigante.
@rpc("any_peer", "reliable")
func request_frame(pos: Vector3, radius: float, time: float, dano: float) -> void:
	if not Net.is_host():
		return
	var owner_id := Net.sender_id()
	radius = clampf(radius, 0.5, 5.0)
	time = clampf(time, 0.5, 10.0)
	var n := 0
	for a in get_tree().get_nodes_in_group("allies"):
		if a.owner_id == owner_id and a.tipo in ["rascunho", "anatomia"] and a.is_alive() \
				and Vector3(a.position.x, 0, a.position.z).distance_to(Vector3(pos.x, 0, pos.z)) <= radius:
			a.life = max(a.life, time)
			Net.call_all(a, "make_giant", [time])
			n += 1
	if n == 0:
		spawner.spawn({"k": "ally", "name": _new_name("A"), "tipo": "gigante", "p": Vector3(pos.x, 0, pos.z),
			"dono": owner_id, "tempo": time, "dano": clampf(dano, 0.0, 30.0), "look": ""})

## Apoio em área para os aliados (cura, velocidade, dano, escudo).
@rpc("any_peer", "reliable")
func request_support(kind: String, pos: Vector3, radius: float, value: float, duration: float) -> void:
	if not Net.is_host():
		return
	radius = clampf(radius, 0.0, 8.0)
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed or Vector3(p.position.x, 0, p.position.z).distance_to(Vector3(pos.x, 0, pos.z)) > radius + 0.4:
			continue
		if not has_line_of_sight(pos, p.position):
			continue
		if kind == "cura":
			Net.call_peer(p, p.peer_id, "heal", [clampf(value, 0.0, 15.0)])
		else:
			Net.call_peer(p, p.peer_id, "apply_buff", [kind, value, duration])

## Provocação de um jogador (Cheiro de Churrasco, Saudação Respeitosa): os monstros só atacam ele por um tempo.
## strongest = só o monstro mais forte do raio (vale chefe). honor = esses monstros batem 50% mais fraco.
@rpc("any_peer", "reliable")
func request_taunt(pos: Vector3, radius: float, time: float, strongest: bool, honor: bool) -> int:
	if not Net.is_host():
		return 0
	var who: Node3D = player_of(Net.sender_id())
	if who == null or who.downed:
		return 0
	radius = clampf(radius, 0.0, 9.0)
	time = clampf(time, 0.0, 6.0)
	var list := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.position.distance_to(pos) <= radius + e.radius:
			list.append(e)
	if strongest and not list.is_empty():
		list.sort_custom(func(a, b): return a.max_hp > b.max_hp)
		list = [list[0]]
	for e in list:
		e._taunt_target = who
		e._taunt_t = max(e._taunt_t, time)
		e.aggro = true
		if honor:
			e._honor_t = time
		Net.call_all(self, "fx_named", ["desafio_marca", e.position, 1.0, Color(1, 0.8, 0.2, 0.8), 0.8])
	return list.size()

## Professor da Turma: liga o jogador "ally_name" ao jogador que pediu (parte do dano vai pra ele).
@rpc("any_peer", "reliable")
func request_guardian(ally_name: String, value: float, time: float) -> void:
	if not Net.is_host():
		return
	var who: Node3D = player_of(Net.sender_id())
	var ally: Node3D = null
	for p in get_tree().get_nodes_in_group("players"):
		if p.name == ally_name:
			ally = p
	if who == null or ally == null or ally == who or ally.position.distance_to(who.position) > 9.0:
		return
	Net.call_peer(ally, ally.peer_id, "set_guardian", [String(who.name), clampf(value, 0.0, 0.5), clampf(time, 0.0, 8.0)])

## O dano que o protegido mandou pro guarda-costas.
@rpc("any_peer", "reliable")
func request_share(guard_name: String, amount: float, from_pos: Vector3) -> void:
	if not Net.is_host():
		return
	for p in get_tree().get_nodes_in_group("players"):
		if p.name == guard_name and not p.downed:
			Net.call_peer(p, p.peer_id, "take_shared", [clampf(amount, 0.0, 60.0), from_pos])

func player_of(peer: int) -> Node3D:
	for p in get_tree().get_nodes_in_group("players"):
		if p.peer_id == peer:
			return p
	return null

# ---------- Zonas no chão (Apagão do Eclipse, Open Bar do Elimar...) ----------
## Todo mundo guarda a lista (pra ver e pra saber se está dentro); o anfitrião aplica o que é dos monstros.
## Arte do Codex: res://assets/efeitos/zona_<tipo>.tscn (disco de raio 1 m; o jogo estica).

const ZONE_LOOK := {
	"apagao": {"cor": Color(0.08, 0.02, 0.18, 0.72), "borda": Color(0.6, 0.4, 1.0, 0.8), "cupula": true},
	"open_bar": {"cor": Color(1.0, 0.5, 0.42, 0.22), "borda": Color(0.4, 1.0, 0.5, 0.8), "cupula": false},
	"cova": {"cor": Color(0.12, 0.07, 0.04, 0.85), "borda": Color(0.9, 0.2, 0.15, 0.9), "cupula": false},
	"pus": {"cor": Color(0.45, 0.6, 0.15, 0.6), "borda": Color(0.7, 0.9, 0.2, 0.8), "cupula": false},
	"espinhos": {"cor": Color(0.35, 0.2, 0.1, 0.55), "borda": Color(0.9, 0.5, 0.2, 0.7), "cupula": false, "espinhos": true},
	# Ilha do Rascunho: rastro do Pincel Seco (deixa lento) e poça do Respingo (machuca)
	"tinta_lenta": {"cor": Color(0.42, 0.42, 0.46, 0.7), "borda": Color(0.6, 0.6, 0.65, 0.6), "cupula": false},
	"tinta_respingo": {"cor": Color(0.25, 0.45, 0.95, 0.6), "borda": Color(0.95, 0.35, 0.65, 0.85), "cupula": false},
	# Expansão de habilidades: só o desenho (o efeito roda em scripts/kits/expansao.gd)
	"barreira": {"cor": Color(0.6, 0.8, 1.0, 0.18), "borda": Color(0.7, 0.9, 1.0, 0.9), "cupula": true},
	"hab_roxo": {"cor": Color(0.35, 0.15, 0.6, 0.35), "borda": Color(0.7, 0.45, 1.0, 0.9), "cupula": false},
	"hab_verde": {"cor": Color(0.3, 0.7, 0.35, 0.3), "borda": Color(0.5, 1.0, 0.5, 0.9), "cupula": false},
	"hab_amarelo": {"cor": Color(0.8, 0.65, 0.15, 0.3), "borda": Color(1.0, 0.85, 0.3, 0.9), "cupula": false},
	"hab_azul": {"cor": Color(0.2, 0.45, 0.8, 0.3), "borda": Color(0.5, 0.8, 1.0, 0.9), "cupula": false},
	"hab_vermelho": {"cor": Color(0.7, 0.15, 0.15, 0.3), "borda": Color(1.0, 0.4, 0.35, 0.9), "cupula": false},
	"hab_branco": {"cor": Color(0.85, 0.85, 0.9, 0.25), "borda": Color(1, 1, 1, 0.9), "cupula": false},
	"hab_rosa": {"cor": Color(0.8, 0.3, 0.6, 0.3), "borda": Color(1.0, 0.55, 0.85, 0.9), "cupula": false},
	# SB-Poderes
	"gelo": {"cor": Color(0.7, 0.9, 1.0, 0.35), "borda": Color(0.85, 0.97, 1.0, 0.95), "cupula": false},
	"vip": {"cor": Color(0.95, 0.75, 0.2, 0.25), "borda": Color(1.0, 0.85, 0.35, 0.95), "cupula": false},
	"brasas": {"cor": Color(0.9, 0.3, 0.05, 0.4), "borda": Color(1.0, 0.55, 0.1, 0.9), "cupula": false},
	# Defesas novas
	"parede": {"cor": Color(0.6, 0.65, 0.72, 0.55), "borda": Color(0.85, 0.9, 0.95, 0.95), "cupula": true},
	"dojo": {"cor": Color(0.25, 0.55, 0.75, 0.25), "borda": Color(0.95, 0.9, 0.75, 0.95), "cupula": false},
}
var zones: Array = [] # {id, tipo, pos, raio, tempo, mult, tick, node}
var _zone_next := 0

@rpc("any_peer", "reliable")
func add_zone(tipo: String, pos: Vector3, raio: float, tempo: float, mult: float) -> void:
	if not ZONE_LOOK.has(tipo):
		return
	_zone_next += 1
	var z := {"id": _zone_next, "tipo": tipo, "pos": Vector3(pos.x, 0, pos.z), "raio": clampf(raio, 0.5, 12.0),
		"tempo": clampf(tempo, 0.1, 30.0), "mult": clampf(mult, 0.5, 4.0), "tick": 0.0}
	z["node"] = _zone_visual(z)
	zones.append(z)

## Acaba uma zona antes da hora (armadilha disparada).
@rpc("any_peer", "reliable")
func end_zone_at(tipo: String, pos: Vector3) -> void:
	for z in zones:
		if z["tipo"] == tipo and z["pos"].distance_to(Vector3(pos.x, 0, pos.z)) < 0.05:
			z["tempo"] = 0.0

func in_zone(tipo: String, pos: Vector3) -> bool:
	for z in zones:
		if z["tipo"] == tipo and Vector3(pos.x, 0, pos.z).distance_to(z["pos"]) <= z["raio"]:
			return true
	return false

func _zone_visual(z: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = z["pos"] + Vector3.UP * (0.04 + ground_y(z["pos"])) # no relevo do mapa aberto fica em cima do chão
	add_child(root)
	var path := "res://assets/efeitos/zona_%s.tscn" % z["tipo"]
	if ResourceLoader.exists(path):
		var scene := (load(path) as PackedScene).instantiate()
		if scene is Node3D:
			scene.scale = Vector3(z["raio"], 1, z["raio"])
			root.add_child(scene)
			return root
	var look: Dictionary = ZONE_LOOK[z["tipo"]]
	var disk := CylinderMesh.new()
	disk.top_radius = z["raio"]
	disk.bottom_radius = z["raio"]
	disk.height = 0.02
	disk.radial_segments = 40
	disk.material = _flat_mat(look["cor"])
	var floor_mi := MeshInstance3D.new()
	floor_mi.mesh = disk
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(floor_mi)
	var ring := TorusMesh.new()
	ring.inner_radius = z["raio"] - 0.12
	ring.outer_radius = z["raio"]
	ring.material = _flat_mat(look["borda"])
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring
	ring_mi.scale.y = 0.15
	ring_mi.position.y = 0.02
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring_mi)
	if look["cupula"]:
		var sphere := SphereMesh.new()
		sphere.radius = z["raio"]
		sphere.height = z["raio"] * 1.2
		sphere.is_hemisphere = true
		var dm := _flat_mat(Color(0.05, 0.0, 0.12, 0.35))
		dm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sphere.material = dm
		var dome := MeshInstance3D.new()
		dome.mesh = sphere
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(dome)
	if look.get("espinhos", false):
		# pontas de madeira pra fora do chão
		var spike := CylinderMesh.new()
		spike.top_radius = 0.0
		spike.bottom_radius = 0.07
		spike.height = 0.35
		spike.radial_segments = 4
		spike.material = _flat_mat(Color(0.75, 0.6, 0.4))
		for i in 7:
			var s := MeshInstance3D.new()
			s.mesh = spike
			var a := TAU * i / 7.0
			var r: float = z["raio"] * (0.25 if i == 0 else 0.6)
			s.position = Vector3(cos(a) * r, 0.17, sin(a) * r)
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(s)
	root.scale = Vector3(0.1, 1, 0.1)
	root.create_tween().tween_property(root, "scale", Vector3.ONE, 0.25)
	return root

func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _zones_tick(delta: float) -> void:
	for z in zones.duplicate():
		z["tempo"] -= delta
		if Net.is_host():
			_zone_effects(z, delta)
		if z["tempo"] <= 0:
			zones.erase(z)
			var node: Node3D = z["node"]
			if is_instance_valid(node):
				var tw := node.create_tween()
				tw.tween_property(node, "scale", Vector3(0.05, 1, 0.05), 0.25)
				tw.tween_callback(node.queue_free)

## Rodadas do Open Bar (1 por segundo): a bebida sorteada cai e todo mundo vê qual foi.
## Poça de pus (Inchado): machuca quem pisa.
const OPEN_BAR_DRINKS := ["cura", "velocidade", "amarga"]
func _zone_effects(z: Dictionary, delta: float) -> void:
	z["tick"] -= delta
	if z["tick"] > 0:
		return
	match z["tipo"]:
		"open_bar":
			z["tick"] = 1.0
			var drink: String = OPEN_BAR_DRINKS[randi() % OPEN_BAR_DRINKS.size()]
			var colors := {"cura": Color(1, 0.35, 0.3, 0.8), "velocidade": Color(0.4, 1, 0.45, 0.8), "amarga": Color(0.7, 0.3, 0.9, 0.8)}
			Net.call_all(self, "fx_named", ["openbar_" + drink, z["pos"], z["raio"], colors[drink], 0.6])
			match drink:
				"cura": request_support("cura", z["pos"], z["raio"], 3.0, 0.0)
				"velocidade": request_support("velocidade", z["pos"], z["raio"], 0.25, 3.0)
				"amarga":
					for e in get_tree().get_nodes_in_group("enemies"):
						if e.is_alive() and e.position.distance_to(z["pos"]) <= z["raio"] + e.radius:
							e.take_hit(5.0 * z["mult"], Vector3.ZERO, 0.0, 0, {"lento": 2.0})
		"espinhos":
			# Armadilha do Armadilhador: dispara em quem pisar e some
			z["tick"] = 0.1
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and not p.rolling and Vector3(p.position.x, 0, p.position.z).distance_to(z["pos"]) <= z["raio"]:
					Net.call_peer(p, p.peer_id, "take_damage", [5.0 * z["mult"], z["pos"]])
					Net.call_peer(p, p.peer_id, "apply_slow", [1.5])
					Net.call_all(self, "fx_named", ["armadilha_dispara", z["pos"], z["raio"] + 0.3, Color(0.9, 0.5, 0.2, 0.9), 0.4])
					Net.call_all(self, "end_zone_at", ["espinhos", z["pos"]])
					break
		"tinta_lenta":
			z["tick"] = 0.3
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and not p.rolling and Vector3(p.position.x, 0, p.position.z).distance_to(z["pos"]) <= z["raio"]:
					Net.call_peer(p, p.peer_id, "apply_slow", [0.6])
		"tinta_respingo":
			z["tick"] = 0.6
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and Vector3(p.position.x, 0, p.position.z).distance_to(z["pos"]) <= z["raio"]:
					Net.call_peer(p, p.peer_id, "take_damage", [2.0 * z["mult"], z["pos"]])
		"pus":
			z["tick"] = 0.7
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and Vector3(p.position.x, 0, p.position.z).distance_to(z["pos"]) <= z["raio"]:
					Net.call_peer(p, p.peer_id, "take_damage", [1.5 * z["mult"], z["pos"]])

## Garrafa/arremesso em arco (só visual). Arte: res://assets/itens/<look>/<look>.glb
@rpc("any_peer", "reliable")
func lob_fx(from: Vector3, to: Vector3, time: float, look: String, color: Color) -> void:
	var node := Node3D.new()
	var slot := preload("res://scripts/model_slot.gd").new()
	node.add_child(slot)
	if not slot.load_for("itens", look):
		node.add_child(EfeitoCodigo.prop(look, color))
	add_child(node)
	node.position = from
	var tw := node.create_tween()
	tw.tween_method(func(t: float):
		node.position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 2.2
		node.rotation.x = t * TAU * 1.5, 0.0, 1.0, max(0.05, time))
	tw.tween_callback(node.queue_free)

func _end_mission_later(won: bool, delay := 1.5) -> void:
	if _ended:
		return
	_ended = true
	var atraso := Timer.new()
	atraso.one_shot = true
	add_child(atraso)
	atraso.timeout.connect(func():
		atraso.queue_free()
		if is_inside_tree():
			Net.call_all(self, "_mission_end", [won]), CONNECT_ONE_SHOT)
	atraso.start(delay)

var _reward := 0 # moedas ganhas nesta vitória

@rpc("authority", "reliable")
func _mission_end(won: bool) -> void:
	_ended = true
	input_blocked = true
	if is_instance_valid(local_player):
		Stats.add(local_player.character_id, "partidas")
		if won:
			Stats.add(local_player.character_id, "vitorias")
		Stats.save_now()
	_reward = 0
	if won and not hub and chapter.has("id"):
		_reward = Data.recompensa(chapter_index, Data.melhor_vitoria(chapter_index) < dificuldade, dificuldade)
		Data.add_moedas(_reward)
	if won and chapter.has("id") and not hub:
		Data.mark_won(chapter["id"], dificuldade)
	_show_end(won)

# ---------- Música dinâmica ----------
## Chefe acordado: música do chefe. Monstro bravo perto (15 m): combate. Senão: exploração tranquila
## (o cemitério continua com a caixinha de música dele). Sai do combate só depois de 5 s sem perigo.
const COMBATE_RAIO := 15.0
const COMBATE_SAIDA := 5.0
var _musica_t := 0.0
var _em_combate := 0.0
const COMBATE_RAIO_SAIDA := 20.0 # já em combate, o perigo conta até 20 m (não fica piscando)
var _chefe_t := 0.0
func _musica_da_hora(delta: float) -> String:
	if is_instance_valid(boss) and boss.aggro:
		_chefe_t = 3.0
		return "chefe_final"
	if _chefe_t > 0.0: # chefe acabou de cair: segura a música dele um pouco
		_chefe_t -= delta
		return "chefe_final"
	_musica_t -= delta
	_em_combate = maxf(0.0, _em_combate - delta)
	if _musica_t <= 0.0:
		_musica_t = 0.5
		if is_instance_valid(local_player) and not hub:
			var lp := local_player.position
			var r := COMBATE_RAIO_SAIDA if _em_combate > 0.0 else COMBATE_RAIO
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.aggro and e.is_alive() and not e.is_queued_for_deletion() and e.position.distance_squared_to(lp) < r * r and not e.stats.get("treino", false):
					_em_combate = COMBATE_SAIDA
					break
	if _em_combate > 0.0:
		return "combate"
	var calma := str(chapter.get("musica", "masmorra"))
	return calma if calma in ["cemiterio", "ilha", "masmorra"] else "exploracao" # capítulos com tema próprio mantêm a calma deles

# ---------- Laço ----------

func _process(delta: float) -> void:
	_update_camera(delta)
	if terreno_node and is_instance_valid(local_player):
		terreno_node.seguir(local_player.position)
	_update_hud(delta)
	_zones_tick(delta)
	_update_mood(delta)
	if not _ended:
		Som.music(_musica_da_hora(delta))
		Som.ambience("ambiente" if not hub else "")
	if hub and camp:
		camp.tick()
		if Input.is_action_just_pressed("interagir") and not typing() and not melhorias_open() and not _pause_panel.visible:
			camp.interact()
		return
	if missao and Input.is_action_just_pressed("interagir") and not typing() and not melhorias_open() and not _pause_panel.visible and not _ended:
		missao.interact()
	if mapa_cheio and Input.is_action_just_pressed("mapa") and not typing() and not melhorias_open() and not _pause_panel.visible:
		toggle_map()
	if Net.is_host() and _started and not _ended:
		_check_timer -= delta
		if _check_timer <= 0:
			_check_timer = 0.5
			var players := get_tree().get_nodes_in_group("players")
			if not players.is_empty() and players.all(func(p): return p.downed):
				if not (missao and missao.on_wipe()):
					_end_mission_later(false)
			_check_ambushes()
			_wake_mob_spots()

func _unhandled_input(event: InputEvent) -> void:
	if hub and camp and camp.panel_open() and event.is_action_pressed("pausar"):
		camp.close_panels()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pausar") and not _ended:
		_pause_panel.visible = not _pause_panel.visible
		input_blocked = _pause_panel.visible
		get_viewport().set_input_as_handled()

var _cam_tapado := 0.0 # há quanto tempo algo alto tapa o herói
var _cam_alto := 0.0 # segundos que a câmera ainda fica no alto depois que algo tapou o herói

func toggle_map() -> void:
	mapa_cheio.toggle()
	minimapa.visible = not mapa_cheio.visible

var _cine_t := 0.0
var _cine_pos := Vector3.ZERO
## Câmera de cinema: por um tempo enquadra um ponto (o fantasma do farol), bem mais de longe.
func cine(pos: Vector3, dur: float) -> void:
	_cine_pos = pos
	_cine_t = dur

func _update_camera(delta: float) -> void:
	if not is_instance_valid(local_player):
		return
	if _cine_t > 0.0:
		_cine_t -= delta
		var fc := local_player.position.lerp(Vector3(_cine_pos.x, local_player.position.y, _cine_pos.z), 0.55)
		_cam_off = _cam_off.lerp(Vector3(0, 24, 60), clamp(delta * 1.2, 0, 1))
		camera.position = camera.position.lerp(fc + _cam_off, clamp(delta * 2.0, 0, 1))
		camera.look_at(camera.position - _cam_off + Vector3(0, 13, 0))
		return
	# no mapa aberto: dentro de cômodos, atrás de paredes e na borda do penhasco a câmera sobe e fica mais de cima,
	# enquadrando o cômodo inteiro (as paredes não tapam a visão)
	var want_off := Vector3(0, 17, 11)
	var focus := local_player.position
	if terreno_node:
		var cell := Vector2i(floori(focus.x / CELL), floori(focus.z / CELL))
		var room: Dictionary = terreno_node.room_at(cell)
		if not room.is_empty():
			var tam: float = room["tam"]
			want_off = Vector3(0, clampf(14.0 + tam * 0.55, 18.0, 26.0), 4.5)
			var c: Vector3 = room["centro"]
			focus = focus.lerp(Vector3(c.x, focus.y, c.z), 0.55 if tam < 22.0 else 0.25)
		elif _cell_at_raw(cell.x, cell.y) == ";":
			want_off = Vector3(0, 19, 6)
		else:
			# sem transparência: se uma parede, rocha ou o farol tapar o herói, a câmera sobe e olha mais de cima
			# Só conta o que tapa de verdade (parede, casa, rocha alta): pedrinhas, tocos e degraus baixos não.
			# Com folga pra entrar e pra sair, senão a câmera fica pulando (parece "bug de textura").
			var head := local_player.position + Vector3(0, 1.2, 0)
			var q := PhysicsRayQueryParameters3D.create(focus + want_off, head, MASK_WORLD)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			var tapa: bool = not hit.is_empty() and (hit["position"] as Vector3).y > local_player.position.y + 1.6 \
				and (hit["position"] as Vector3).distance_to(head) > 1.5
			_cam_tapado = minf(_cam_tapado + delta, 1.0) if tapa else 0.0
			if _cam_tapado >= 0.3:
				_cam_alto = 2.5
			if _cam_alto > 0.0:
				_cam_alto -= delta
				want_off = Vector3(0, 21, 4.5)
	_cam_off = _cam_off.lerp(want_off, clamp(delta * 2.0, 0, 1))
	var target := focus + _cam_off
	camera.position = camera.position.lerp(target, clamp(delta * 6.0, 0, 1))
	camera.look_at(camera.position - _cam_off)
	if _shake > 0.0:
		_shake = max(0.0, _shake - delta * 1.6)
		camera.position += Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * _shake * 0.5

## Ponto do chão sob o mouse (para mirar).
func mouse_ground() -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(mouse)
	var dir := camera.project_ray_normal(mouse)
	var level := local_player.position.y if terreno != "" and is_instance_valid(local_player) else 0.0
	var hit = Plane(Vector3.UP, level).intersects_ray(from, dir)
	return hit if hit != null else Vector3.ZERO

func has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP, to + Vector3.UP, MASK_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

## Até onde uma linha reta vai antes de bater na parede (passos de 0,25 m no mapa).
func ray_end(from: Vector3, dir: Vector3, max_dist: float) -> Vector3:
	var d := 0.0
	while d < max_dist:
		var next: float = min(max_dist, d + 0.25)
		var spot := from + dir * next
		if _cell_at(floori(spot.x / CELL), floori(spot.z / CELL)) == "#":
			return from + dir * d
		d = next
	return from + dir * max_dist

# ---------- Efeitos visuais (rodam em todos) ----------

## Bolinha do Raquetador (só visual; quem acerta é o computador do dono).
## Elimar: a garrafa quebra e deixa uma poça de cerveja por "tempo" s (o dano roda no kit dele).
@rpc("any_peer", "reliable")
func poca_cerveja(pos: Vector3, raio: float, tempo: float) -> void:
	Som.play("vidro", pos, 0.8, 0.12)
	var root := Node3D.new()
	root.position = Vector3(pos.x, pos.y + 0.03, pos.z)
	add_child(root)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.68, 0.12, 0.7)
	mat.emission_enabled = true
	mat.emission = Color(0.8, 0.5, 0.05)
	mat.emission_energy_multiplier = 0.35
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var disk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = raio
	cyl.bottom_radius = raio
	cyl.height = 0.02
	cyl.radial_segments = 20
	disk.mesh = cyl
	disk.material_override = mat
	disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disk)
	# espuma e cacos de vidro
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color(1, 0.97, 0.85, 0.85)
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.4, 0.25, 0.08)
	for i in 9:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var cacos := i >= 6
		bm.size = Vector3(0.09, 0.04, 0.06) if cacos else Vector3(0.22, 0.05, 0.22)
		b.mesh = bm
		b.material_override = glass if cacos else foam
		var a := randf() * TAU
		b.position = Vector3(cos(a), 0, sin(a)) * randf_range(0.1, raio * 0.8) + Vector3.UP * 0.02
		b.rotation.y = randf() * TAU
		root.add_child(b)
	root.scale = Vector3(0.3, 1, 0.3)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.15)
	tw.tween_interval(maxf(tempo - 0.55, 0.1))
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.parallel().tween_property(foam, "albedo_color:a", 0.0, 0.4)
	tw.tween_callback(root.queue_free)

## Alto-falante do Mister: ondas sonoras em cone + a voz ("Aula grátis!"; no 3º golpe, o grito mais alto).
@rpc("any_peer", "unreliable")
func som_cone(boca: Vector3, dir: Vector3, alcance: float, abertura: float, cor: Color, forte: bool, combo: int) -> void:
	if forte:
		Som.play("mister_aula_forte", boca, 1.3, 0.0)
	else:
		Som.play("mister_aula_a" if combo % 2 == 1 else "mister_aula_b", boca, 0.95, 0.04)
	var onda := preload("res://scripts/onda_som.gd").new()
	onda.dir = dir
	onda.alcance = alcance
	onda.abertura = abertura
	onda.cor = cor
	onda.forte = forte
	onda.position = boca
	add_child(onda)
	for pl in get_tree().get_nodes_in_group("players"):
		if pl.character_id == "mister" and pl.position.distance_to(boca) < 2.0:
			pl.megafone(0.55 if forte else 0.4)

## Arte do Codex: res://assets/itens/<bola|ace>/<...>.tscn ou .glb
var _balls := {}
@rpc("any_peer", "unreliable")
func ball_fx(id: String, from: Vector3, to: Vector3, speed: float, look: String) -> void:
	if look == "bola":
		Som.play("bola", from)
	var node := Node3D.new()
	var slot := preload("res://scripts/model_slot.gd").new()
	node.add_child(slot)
	if not slot.load_for("itens", look):
		var mi := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		var big := look == "ace"
		mesh.radius = 0.2 if big else 0.14
		mesh.height = mesh.radius * 2.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 1.0, 0.25)
		mat.emission_enabled = true
		mat.emission = Color(0.7, 1.0, 0.2)
		mat.emission_energy_multiplier = 2.0 if big else 0.8
		mesh.material = mat
		mi.mesh = mesh
		node.add_child(mi)
	node.position = from
	add_child(node)
	if from.distance_to(to) > 0.01:
		node.look_at_from_position(from, to, Vector3.UP)
	_balls[id] = node
	var tween := node.create_tween()
	tween.tween_property(node, "position", to, max(0.05, from.distance_to(to) / speed))
	tween.tween_callback(func(): ball_end(id))

## Raio giratório da Sombra Ancestral (só visual; o anfitrião decide quem levou).
## Arte do Codex: res://assets/efeitos/sombra_raio.tscn (feixe de 1 m apontando pra -Z; o jogo estica no comprimento).
@rpc("any_peer", "reliable")
func beam_fx(pos: Vector3, angle: float, speed: float, duration: float, length: float, count: int) -> void:
	Som.play("raio", pos)
	var root := Node3D.new()
	root.position = pos + Vector3.UP * 1.0
	add_child(root)
	for k in count:
		var arm := Node3D.new()
		arm.rotation.y = PI * k
		root.add_child(arm)
		var beam: Node3D
		var path := "res://assets/efeitos/sombra_raio.tscn"
		if ResourceLoader.exists(path):
			beam = (load(path) as PackedScene).instantiate()
			beam.scale = Vector3(1, 1, length)
		else:
			var mi := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.7, 0.5, length)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.8, 0.4, 1.0, 0.75)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.emission_enabled = true
			m.emission = Color(0.7, 0.3, 1.0)
			box.material = m
			mi.mesh = box
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			beam = mi
		beam.position = Vector3(0, 0, length / 2.0) # sai do centro na direção +Z do braço
		arm.add_child(beam)
	root.rotation.y = angle
	var tw := root.create_tween()
	tw.tween_property(root, "rotation:y", angle + speed * duration, duration)
	tw.tween_callback(root.queue_free)

@rpc("any_peer", "unreliable")
func ball_end(id: String) -> void:
	var node = _balls.get(id)
	_balls.erase(id)
	if is_instance_valid(node):
		node.queue_free()


## Efeito provisório usado enquanto o Codex não entrega a cena do efeito.
const EfeitoCodigo := preload("res://scripts/efeito_codigo.gd")
const FX_FALLBACK := {
	"barrigada": "ring", "rodizio_tremor": "ring", "manicure_corte": "ring", "chefe_aviso": "ring",
	"de_perfil_fumaca": "poof", "monstro_morte": "poof", "garras_abrir": "nada",
	"sangramento": "nada", "cura": "nada", "comida": "nada",
	"subir_nivel": "ring", "chefe_onda": "ring", "chefe_rajada": "ring", "chefe_furia": "ring",
	"chefe_investida_impacto": "poof", "zumbi_bote": "nada",
	"bruto_aviso": "ring", "ninho_cria": "poof", "matriarca_salto": "ring", "matriarca_pouso": "ring",
	"matriarca_teia": "ring", "coroado_fogo": "ring", "coroado_explosao": "poof", "coroado_conjura": "ring",
	"coroado_teleporte": "poof",
	"tatame_raspagem": "ring", "tatame_queda": "ring", "tatame_finalizacao": "poof",
	"bola_impacto": "poof", "bau_abrir": "poof",
	"fantasma_piscar": "poof", "golem_arremesso": "ring", "gigante_estaca": "poof", "gigante_nevasca": "ring",
	"gigante_nevasca_explosao": "ring", "cultista_cura": "ring", "sombra_puxao": "ring", "sombra_raio_aviso": "ring",
	"sombra_conjura": "ring", "sombra_meteoro": "ring", "sombra_explosao": "poof", "raquete_saque": "ring", "raquete_rally": "ring",
	# v7 — personagens
	"eclipse_sombra_explode": "ring", "eclipse_costas": "poof", "eclipse_passo": "poof", "eclipse_apagao": "ring",
	"joelho_mola": "nada", "joelho_voadora": "poof", "joelho_arranque": "ring", "joelho_alvo": "ring", "joelho_cratera": "ring",
	"prompt_referencia": "ring", "prompt_desenho": "poof", "desenho_some": "poof",
	"shake_maca": "ring", "shake_melancia": "ring", "shake_amarga": "ring", "elimar_openbar": "ring",
	"openbar_cura": "ring", "openbar_velocidade": "ring", "openbar_amarga": "ring",
	"mister_placa": "poof", "mister_promocao": "ring", "mister_arrasta": "ring",
	# v7 — monstros
	"rastejante_surge": "poof", "inchado_inchar": "ring", "inchado_explosao": "ring", "inchado_estoura": "ring",
	"lamentadora_grito_aviso": "ring", "lamentadora_grito": "ring", "emboscada": "ring",
	"coveiro_cava": "ring", "coveiro_lanterna_aviso": "ring", "coveiro_cova_aviso": "ring", "coveiro_maos": "poof", "coveiro_lanterna": "ring",
	# Ilha da Fome
	"catador_pega": "poof", "faminto_come": "ring", "ladrao_rouba": "poof", "mimico_revela": "poof", "guarda_quebra": "ring",
	"cozinheiro_chuva": "ring", "prato_aviso": "ring", "prato_quebra": "poof", "pao_aviso": "ring", "pao_explosao": "ring",
	"comida_falsa": "poof", "armadilha_aviso": "ring", "armadilha_dispara": "ring", "desafio_inicio": "ring", "desafio_marca": "ring",
	"gladiador_golpe": "ring", "apoiador_incentivo_aviso": "ring", "apoiador_incentivo": "ring",
	"campeao_supremo_aviso": "ring", "campeao_supremo": "ring",
	"mestre_pancada": "ring", "mestre_reforco_aviso": "ring", "mestre_reforco": "poof", "mestre_escudo": "poof",
}

## Efeito com nome. Se existir res://assets/efeitos/<nome>.tscn, usa a cena do Codex;
## senão, mostra o provisório. A cena recebe as propriedades raio, cor e duracao, se as tiver.
@rpc("any_peer", "unreliable")
func fx_named(effect: String, pos: Vector3, radius: float, color: Color, duration: float) -> void:
	Som.play_fx(effect, pos)
	_fx_particulas(effect, pos, radius, color)
	var path := "res://assets/efeitos/%s.tscn" % effect
	if ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		var node := scene.instantiate() if scene else null
		if node is Node3D:
			for prop in [["raio", radius], ["cor", color], ["duracao", duration]]:
				if prop[0] in node:
					node.set(prop[0], prop[1])
			node.position = pos
			add_child(node)
			# Segurança: some sozinho se a cena não se apagar.
			# (ligado ao próprio nó: se ele já sumiu, a ligação some junto)
			var limite := Timer.new()
			limite.one_shot = true
			node.add_child(limite)
			limite.timeout.connect(node.queue_free)
			limite.start(maxf(duration, 0.5) + 3.0)
			return
	# Sem arte: efeito em blocos feito por código (o tipo sai do nome do efeito).
	var mode: String = EfeitoCodigo.mode_for(effect, FX_FALLBACK.get(effect, "poof"))
	if mode == "nada":
		return
	var fx := EfeitoCodigo.new()
	fx.setup(effect, mode, radius, color, duration)
	fx.position = pos
	add_child(fx)

## Partículas por cima de todo efeito com nome (o tipo sai do nome, como no EfeitoCodigo).
func _fx_particulas(effect: String, pos: Vector3, radius: float, color: Color) -> void:
	if not Fx.ligado:
		return
	var esc := clampf(radius / 1.6, 0.6, 3.0)
	var c := color
	c.a = 1.0
	if effect == "monstro_morte":
		Fx.burst("migalhas", pos + Vector3.UP * 0.8, c, clampf(radius, 0.7, 2.6))
		Fx.burst("fumaca", pos + Vector3.UP * 0.5, Color(0.45, 0.42, 0.45, 0.5), clampf(radius, 0.7, 2.6))
		return
	match EfeitoCodigo.mode_for(effect, FX_FALLBACK.get(effect, "poof")):
		"explosao":
			Fx.burst("faisca", pos + Vector3.UP * 0.6, c.lightened(0.3), esc)
			Fx.burst("fumaca", pos + Vector3.UP * 0.4, Color(0.4, 0.38, 0.4, 0.5), esc)
			Fx.burst("migalhas", pos + Vector3.UP * 0.4, c, esc * 0.7)
		"onda":
			Fx.burst("pedras", pos + Vector3.UP * 0.2, Color(0, 0, 0, 0), esc)
			Fx.burst("poeira", pos + Vector3.UP * 0.1, Color(0, 0, 0, 0), esc * 1.4)
		"aura":
			Fx.burst("brilho", pos + Vector3.UP * 0.6, c.lightened(0.3), esc)
			Fx.burst("magia", pos + Vector3.UP * 0.2, c, esc)
		"fumaca":
			Fx.burst("fumaca", pos + Vector3.UP * 0.5, c.darkened(0.3), esc)
			Fx.burst("estrelas", pos + Vector3.UP * 1.0, c.lightened(0.4), esc * 0.8)
		"gelo":
			Fx.burst("brilho", pos + Vector3.UP * 0.5, Color(0.7, 0.9, 1), esc)
			Fx.burst("faisca", pos + Vector3.UP * 0.5, Color(0.8, 0.95, 1), esc * 0.8)
		"rabisco":
			Fx.burst("estrelas", pos + Vector3.UP * 0.8, c.lightened(0.3), esc)
		"pedra":
			Fx.burst("pedras", pos + Vector3.UP * 0.5, Color(0.6, 0.58, 0.55), esc * 0.7)
		"aviso":
			pass # o círculo de aviso já basta; a partícula vem no golpe

## Toca um som em todos os computadores (habilidades com som próprio).
@rpc("any_peer", "unreliable")
func som_em(nome: String, pos: Vector3) -> void:
	Som.play(nome, pos, 0.95, 0.04)

@rpc("any_peer", "unreliable")
func fx_ring(pos: Vector3, radius: float, color: Color, duration: float) -> void:
	var ring := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 0.05
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	ring.mesh = mesh
	ring.position = pos + Vector3(0, 0.06, 0)
	ring.scale = Vector3(0.2, 1, 0.2)
	add_child(ring)
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(radius, 1, radius), duration)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tw.tween_callback(ring.queue_free)

@rpc("any_peer", "unreliable")
func fx_poof(pos: Vector3, color: Color) -> void:
	for i in 6:
		var bit := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * 0.25
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = color
		mesh.material = mat
		bit.mesh = mesh
		bit.position = pos + Vector3(0, 0.8, 0)
		add_child(bit)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.5, 1.5), randf_range(-1, 1))
		var tw := create_tween()
		tw.tween_property(bit, "position", bit.position + dir * 1.2, 0.45)
		tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.45)
		tw.tween_callback(bit.queue_free)

@rpc("any_peer", "unreliable")
func fx_text(pos: Vector3, text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	if text.is_valid_float() and not text.begins_with("+"): # número de dano (não cura): faísca no alvo
		Fx.burst("faisca", pos + Vector3.UP * 1.0, color.lightened(0.2), clampf(0.6 + absf(text.to_float()) * 0.05, 0.6, 1.6))
	l.modulate = color
	l.outline_modulate = Color.BLACK
	l.font_size = 64
	l.outline_size = 12
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos + Vector3(randf_range(-0.3, 0.3), 2.2, 0)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y + 1.2, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.tween_callback(l.queue_free)

@rpc("authority", "reliable")
func show_toast(text: String, time := 2.0) -> void:
	_toast.text = text
	_toast_time = time

# ---------- HUD ----------

## Alguém está digitando um comando no menu de desenvolvedor (não anda nem ataca).
func typing() -> bool:
	return dev_panel != null and dev_panel.typing()

func melhorias_open() -> bool:
	return (melhorias_panel != null and melhorias_panel.is_open()) or (itens_panel != null and itens_panel.is_open()) or (dev_panel != null and dev_panel.is_open())

## Clima sombrio: luz mais fechada, neblina mais grossa, vinheta e tochas que tremem.
const CLIMA_LUZ := 0.78
const CLIMA_NEBLINA := 1.35
var _vignette: ShaderMaterial
var _flicker_t := 0.0
var _ambient_t := 8.0

func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1 # embaixo do HUD
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette = ShaderMaterial.new()
	_vignette.shader = preload("res://assets/ui/vinheta.gdshader")
	rect.material = _vignette
	layer.add_child(rect)

func _update_mood(delta: float) -> void:
	_flicker_t += delta
	if hub:
		if _vignette:
			_vignette.set_shader_parameter("perigo", 0.0)
			_vignette.set_shader_parameter("escuro", 0.0)
		return
	if _vignette:
		_vignette.set_shader_parameter("tempo", _flicker_t)
		var danger := 0.0
		if is_instance_valid(local_player) and not local_player.downed:
			danger = clampf(1.0 - local_player.hp / (local_player.max_hp * 0.35), 0.0, 1.0)
		elif is_instance_valid(local_player):
			danger = 0.6
		_vignette.set_shader_parameter("perigo", danger)
		_vignette.set_shader_parameter("escuro", 0.75 if is_dark() else 0.0)
		# coração batendo com pouca vida
		if danger > 0.0 and not _ended:
			_heart_t -= delta
			if _heart_t <= 0:
				_heart_t = lerpf(1.0, 0.55, danger)
				Som.play("coracao", null, 0.5 + danger * 0.5, 0.0)
	# tochas tremendo (cada uma no seu ritmo)
	if not is_dark():
		for i in _lamps.size():
			var l: OmniLight3D = _lamps[i]
			if is_instance_valid(l):
				var base: float = l.get_meta("base", 2.65)
				l.light_energy = base * (0.82 + 0.12 * sin(_flicker_t * 7.0 + i * 1.7) + 0.06 * sin(_flicker_t * 23.0 + i * 3.1))
	# barulhos da masmorra: sussurros, goteira, rangido, longe
	_ambient_t -= delta
	if _ambient_t <= 0 and is_instance_valid(local_player) and not _ended:
		_ambient_t = randf_range(9.0, 20.0)
		var sounds := ["sussurro", "gotejar", "rangido", "gemido"]
		var spot: Vector3 = local_player.position + Vector3(randf_range(-12, 12), 0, randf_range(-10, 10))
		Som.play(sounds[randi() % sounds.size()], spot, 0.55, 0.15)
var _heart_t := 0.0

func _build_hud() -> void:
	if not hub:
		_build_vignette() # acampamento é de dia: sem vinheta escura
	hud = CanvasLayer.new()
	add_child(hud)
	melhorias_panel = preload("res://scripts/ui/painel_melhorias.gd").new()
	melhorias_panel.world = self
	itens_panel = melhorias_panel # o Tab agora junta melhorias e itens num menu só
	dev_panel = preload("res://scripts/ui/painel_dev.gd").new()
	dev_panel.world = self
	if chapter.get("id", "") == "cap1" and Data.tutorial:
		tutorial = preload("res://scripts/ui/tutorial.gd").new()
		tutorial.world = self
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = main.theme_ui if main else null
	hud.add_child(root)
	_hud_root_node = root

	_team = _hud_label(root, 18, Vector2(20, 16), HORIZONTAL_ALIGNMENT_LEFT)
	_objective = _hud_label(root, 20, Vector2(0, 16), HORIZONTAL_ALIGNMENT_CENTER, true)
	_objective.text = chapter.get("objetivo", "") + ("" if hub or dificuldade == 0 else "   ·   %s" % Data.dificuldade(dificuldade)["nome"])
	if hub and camp:
		camp.build_hud(root)
	_toast = _hud_label(root, 24, Vector2(0, 120), HORIZONTAL_ALIGNMENT_CENTER, true)
	_toast.add_theme_color_override("font_color", Color(1, 0.85, 0.5))

	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.custom_minimum_size = Vector2(600, 22)
	_boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_bar.position = Vector2(-300, 56)
	_boss_bar.modulate = Color(0.8, 0.3, 1.0)
	_boss_bar.visible = false
	root.add_child(_boss_bar)
	_boss_name = Label.new()
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_name.add_theme_font_size_override("font_size", 15)
	_boss_name.add_theme_constant_override("outline_size", 4)
	_boss_bar.add_child(_boss_name)
	_boss_name.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_dock(root)

	_story_panel = _center_panel(root)
	_pause_panel = _center_panel(root)
	var pbox := _pause_panel.get_child(0) as VBoxContainer
	pbox.add_child(main.label("Pausa", 36, main.ACCENT))
	pbox.add_child(main.label("WASD andar · Mouse mirar · Clique atacar\nEspaço rolar · Q dano · R defesa · E controle\nTab herói (melhorias e itens) · F usar (Santuário da SB)\nPara levantar um amigo caído, fique perto dele.", 18))
	pbox.add_child(main.volume_row())
	pbox.add_child(main.button("Continuar", func():
		_pause_panel.visible = false
		input_blocked = false))
	if Net.is_host() and not hub:
		pbox.add_child(main.button("Voltar ao Santuário da SB", func(): Net.go_to_camp()))
	pbox.add_child(main.button("Sair para o menu", _quit_to_title))
	_pause_panel.visible = false
	hud.add_child(melhorias_panel) # janela de melhorias por cima do resto do HUD
	hud.add_child(dev_panel) # menu de desenvolvedor (F1)
	if tutorial:
		tutorial.theme = main.theme_ui if main else null
		hud.add_child(tutorial) # guia do Capítulo 1
	_end_panel = _center_panel(root)
	_end_panel.visible = false

## Painel de baixo: retrato, nome, passiva e vida à esquerda; Q, R, E e Espaço à direita (tema roxo, vida vermelha).
const DOCK_ROXO := Color("9b4dff")
const DOCK_FUNDO := Color("0b0712f0")

func _dock_box(bg: Color, border: Color, bw: int, cut: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(cut)
	sb.corner_detail = 1 # cantos cortados em diagonal
	return sb

func _build_dock(root: Control) -> void:
	var dock := PanelContainer.new()
	dock.name = "PainelHeroi"
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock.offset_top = -14
	dock.offset_bottom = -14
	var plate := _dock_box(DOCK_FUNDO, DOCK_ROXO, 3, 22)
	plate.shadow_color = Color(0.6, 0.3, 1.0, 0.35)
	plate.shadow_size = 8
	plate.set_content_margin_all(14)
	plate.content_margin_left = 18
	plate.content_margin_right = 18
	dock.add_theme_stylebox_override("panel", plate)
	root.add_child(dock)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(row)

	# --- esquerda: retrato, nome, passiva e vida ---
	var left := PanelContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbox := _dock_box(Color("120b1c"), Color("3a2266"), 2, 16)
	lbox.set_content_margin_all(10)
	left.add_theme_stylebox_override("panel", lbox)
	row.add_child(left)
	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 8)
	lcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(lcol)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lcol.add_child(top)
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fb := _dock_box(Color("1a0f2e"), DOCK_ROXO, 2, 10)
	fb.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", fb)
	top.add_child(frame)
	_dock_portrait = TextureRect.new()
	_dock_portrait.custom_minimum_size = Vector2(62, 62)
	_dock_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dock_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_dock_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_dock_portrait)
	var sep := ColorRect.new()
	sep.color = Color("3a2266")
	sep.custom_minimum_size = Vector2(2, 50)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(sep)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 2)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(names)
	_dock_name = Label.new()
	_dock_name.add_theme_font_override("font", preload("res://assets/ui/Bungee.ttf"))
	_dock_name.add_theme_font_size_override("font_size", 24)
	_dock_name.add_theme_constant_override("outline_size", 6)
	_dock_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_dock_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	names.add_child(_dock_name)
	_status = Label.new() # passiva do herói (e o que mais ele tiver: moedas, cargas, seguidores...)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size.x = 320
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.add_theme_font_size_override("font_size", 15)
	_status.add_theme_color_override("font_color", Color("e6dcff"))
	_status.add_theme_constant_override("outline_size", 4)
	names.add_child(_status)
	_passive_bar = preload("res://scripts/ui/barra_passiva.gd").new()
	_passive_bar.custom_minimum_size = Vector2(320, 18)
	_passive_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_passive_bar.visible = false
	names.add_child(_passive_bar)
	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(400, 30)
	var full := _dock_box(Color("d33b4d"), Color("ff8a8a"), 0, 12)
	full.border_width_top = 3
	var empty := _dock_box(Color("2a0f1c"), Color("6b1f33"), 2, 12)
	_hp_bar.add_theme_stylebox_override("fill", full)
	_hp_bar.add_theme_stylebox_override("background", empty)
	lcol.add_child(_hp_bar)
	_hp_text = Label.new()
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_text.add_theme_font_override("font", preload("res://assets/ui/Bungee.ttf"))
	_hp_text.add_theme_font_size_override("font_size", 18)
	_hp_text.add_theme_constant_override("outline_size", 6)
	_hp_text.add_theme_color_override("font_outline_color", Color(0.25, 0, 0.05))
	_hp_bar.add_child(_hp_text)
	_hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# --- direita: Q, R, E e Espaço ---
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 12)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(slots)
	for slot in ["q", "r", "e", "rolar"]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 12)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots.add_child(col)
		var tile := PanelContainer.new()
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var tb := _dock_box(Color("140c22"), DOCK_ROXO, 2, 10)
		tb.set_content_margin_all(4)
		tile.add_theme_stylebox_override("panel", tb)
		col.add_child(tile)
		var ic: Control = preload("res://scripts/ui/icone_habilidade.gd").new()
		ic.custom_minimum_size = Vector2(70, 70)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.key = Data.slot_key(slot)
		ic.key_centro = true
		ic.forte = slot == "e"
		tile.add_child(ic)
		_ability_icons[slot] = ic
		var tag := Label.new()
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag.custom_minimum_size = Vector2(112, 24)
		tag.clip_text = true
		tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tag.add_theme_font_size_override("font_size", 11)
		tag.add_theme_color_override("font_color", Color("f2ecff"))
		tag.add_theme_stylebox_override("normal", _dock_box(Color("1a0f2e"), Color("5a2fa0"), 2, 8))
		col.add_child(tag)
		_slot_labels[slot] = tag
	_ability_icons["rolar"].set_icon("rolar", Color(0.7, 0.85, 1.0), "rolar")
	_abilities = Label.new()
	_abilities.visible = false
	root.add_child(_abilities)

func _refresh_dock_hero(p: Node3D) -> void:
	if _dock_for == p.character_id:
		return
	_dock_for = p.character_id
	_dock_portrait.texture = preload("res://scripts/ui/fichas.gd").portrait(p.character_id)
	_dock_name.text = str(Data.character(p.character_id).get("nome", p.character_id)).to_upper()

func _hud_label(root: Control, size: int, pos: Vector2, align: HorizontalAlignment, full_width := false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if full_width:
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.position = pos
	root.add_child(l)
	return l

func _center_panel(root: Control) -> PanelContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(560, 0)
	panel.add_child(box)
	return panel

func _show_story(title: String, lines: Array, time: float) -> void:
	var box := _story_panel.get_child(0) as VBoxContainer
	for c in box.get_children():
		c.queue_free()
	box.add_child(main.label(title, 30, main.ACCENT))
	for line in lines:
		box.add_child(main.label(str(line), 19))
	box.add_child(main.label("(clique ou espere para continuar)", 15, Color(0.6, 0.6, 0.65)))
	_story_panel.visible = true
	_story_time = time

func _show_end(won: bool) -> void:
	_story_panel.visible = false
	_pause_panel.visible = false
	var box := _end_panel.get_child(0) as VBoxContainer
	for c in box.get_children():
		c.queue_free()
	Som.music("")
	Som.ambience("")
	Som.play("vitoria" if won else "derrota")
	if won:
		box.add_child(main.label("Vitória!", 44, Color(0.5, 1.0, 0.55)))
		for line in chapter.get("final", []):
			box.add_child(main.label(str(line), 19))
		box.add_child(main.label("Dificuldade: " + str(Data.dificuldade(dificuldade)["nome"]), 20, Color(str(Data.dificuldade(dificuldade)["cor"]))))
		if _reward > 0:
			box.add_child(main.label("+%d %s  (total: %d)" % [_reward, Data.MOEDA_PLURAL, Data.moedas], 22, Color("b9a6ff")))
		if dificuldade + 1 < Data.DIFICULDADES.size() and Data.dificuldade_liberada(chapter_index, dificuldade + 1):
			box.add_child(main.label("Liberou o %s neste capítulo!" % Data.dificuldade(dificuldade + 1)["nome"], 18, Color(str(Data.dificuldade(dificuldade + 1)["cor"]))))
	else:
		box.add_child(main.label("Todos caíram...", 40, Color(1, 0.45, 0.4)))
		box.add_child(main.label("A masmorra venceu desta vez.", 19))
	if Net.is_host():
		if not won:
			box.add_child(main.button("Tentar de novo", func(): Net.start_game(chapter_index, dificuldade)))
		if won and dificuldade + 1 < Data.DIFICULDADES.size():
			var nd := dificuldade + 1
			box.add_child(main.button("Jogar no %s ▶" % Data.dificuldade(nd)["nome"], func(): Net.start_game(chapter_index, nd)))
		if won and chapter_index + 1 < Data.chapters.size():
			box.add_child(main.button("Próximo capítulo ▶", func():
				Net.chapter_index = chapter_index + 1
				Net.start_game(chapter_index + 1)))
		box.add_child(main.button("Voltar ao Santuário da SB", func(): Net.go_to_camp()))
	else:
		box.add_child(main.label("Esperando o anfitrião...", 17, Color(0.7, 0.7, 0.75)))
	box.add_child(main.button("Sair para o menu", _quit_to_title))
	_end_panel.visible = true

func _quit_to_title() -> void:
	Net.leave()
	main._end_world()
	main.show_title()

func _update_hud(delta: float) -> void:
	if _story_panel.visible:
		_story_time -= delta
		if _story_time <= 0 or (Input.is_action_just_pressed("atacar") and _story_time < 7.0):
			_story_panel.visible = false
	if _toast_time > 0:
		_toast_time -= delta
		if _toast_time <= 0:
			_toast.text = ""

	var lines: Array[String] = []
	for p in get_tree().get_nodes_in_group("players"):
		var state := "CAÍDO" if p.downed else "%d/%d" % [ceil(p.hp), int(p.max_hp)]
		lines.append("%s (%s) %s" % [p.display_name, Data.character(p.character_id)["nome"], state])
	_team.text = "\n".join(lines) if lines.size()>1 else ""

	if is_instance_valid(boss) and boss.hp > 0:
		_boss_bar.visible = boss.aggro
		_boss_bar.max_value = boss.max_hp
		_boss_bar.value = boss.hp
		_boss_name.text = "%s%s" % [boss.stats["nome"], "  — FÚRIA!" if boss.enraged else ""]
	else:
		_boss_bar.visible = false

	var p := local_player
	if not is_instance_valid(p):
		_status.text = "Entrando na masmorra..." if not _ended else ""
		return
	_hp_bar.max_value = p.max_hp
	_hp_bar.value = p.hp
	# vida e máximo arredondados do mesmo jeito (o nível dá 0,8 de vida): nunca aparece "33/32"
	var hp_max := ceili(p.max_hp - 0.001)
	_hp_text.text = "Vida %d/%d" % [mini(ceili(p.hp - 0.001), hp_max), hp_max]
	if p.downed:
		_status.text = "Você caiu! Um amigo precisa ficar perto para te levantar (%d%%)" % int(p.revive_progress * 100) \
			if Net.players.size() > 1 else "Você caiu!"
	elif p.kit:
		_status.text = p.kit.hud_status()
	_refresh_dock_hero(p)
	_passive_bar.show_meter(p.kit.hud_meter() if p.kit and not p.downed else {})
	if p.kit:
		_update_ability_icons(p)
		for slot in ["q", "r", "e"]:
			var nm: String = p.kit.slot_name(slot)
			var cd: float = p.kit.slot_cooldown(slot)
			_slot_labels[slot].text = (nm if cd <= 0 else "%s %ds" % [nm, ceil(cd)]).to_upper()
		_slot_labels["rolar"].text = _roll_text(p).replace(" ✔", "").to_upper()
		_abilities.text = "[%s] %s   [%s] %s   [%s] %s   [%s] %s" % [Data.slot_key("q"),
			_cd_text(p.kit.slot_name("q"), p.kit.slot_cooldown("q")), Data.slot_key("r"),
			_cd_text(p.kit.slot_name("r"), p.kit.slot_cooldown("r")), Data.slot_key("e"),
			_cd_text(p.kit.slot_name("e"), p.kit.slot_cooldown("e")), Data.slot_key("rolar").capitalize(),
			_roll_text(p)]

func _update_ability_icons(p: Node3D) -> void:
	var H := preload("res://scripts/kits/habilidades.gd")
	var lo: Dictionary = H.loadout(p.character_id)
	var sig := "%s|%s|%s|%s" % [p.character_id, lo["q"], lo["r"], lo["e"]]
	if sig != _icons_for:
		_icons_for = sig
		for slot in ["q", "r", "e"]:
			var info: Array = H.icone(p.character_id, lo[slot])
			_ability_icons[slot].set_icon(info[0], info[1], info[2])
	for slot in ["q", "r", "e"]:
		_ability_icons[slot].set_cooldown(p.kit.slot_cooldown(slot), H.cd_total(p.character_id, lo[slot]))
		if p.kit.has_method("custo_de"): # CEO das Apostas: custo em moedas no canto
			_ability_icons[slot].set_cost(p.kit.custo_de(lo[slot]), not p.kit.pode_pagar(lo[slot]))
	var most: int = p.kit.roll_charges()
	var blocked: bool = most <= 1 or p.rolls_left <= 0
	_ability_icons["rolar"].set_cooldown(p.roll_cd if blocked else 0.0, 0.0)

func _roll_text(p: Node3D) -> String:
	var most: int = p.kit.roll_charges()
	if most <= 1:
		return _cd_text("Rolar", p.roll_cd)
	return "Rolar %d/%d%s" % [p.rolls_left, most, "" if p.rolls_left >= most else " (%ds)" % ceil(p.roll_cd)]

func _cd_text(name_text: String, cd: float) -> String:
	return "%s ✔" % name_text if cd <= 0 else "%s %ds" % [name_text, ceil(cd)]
