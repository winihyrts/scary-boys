extends Node3D
## Terreno ao ar livre (capítulos com "terreno": "ilha"): água, areia, grama, estradas, tábuas, plantações,
## casas de madeira e pedra, cercas, árvores, rochas e caixotes. Tudo feito com blocos (cubos coloridos)
## agrupados em MultiMesh por setor de 16 m, e colisão juntando as células bloqueadas de cada linha.
## Letras: ver ferramentas/mapa_ilha_ato1.py.

const CELL := 2.0
const SETOR := 16.0
const ALTURA := 2.6
const BLOQUEIA := "#WPT|X~"

var world: Node3D
var rows: PackedStringArray
var areas: Array = [] # [{nome, rect}]
var _boxes := {} # setor (Vector2i) → [[Transform3D, Color], ...]
var _rng := RandomNumberGenerator.new()

const CHAO := {
	".": Color(0.36, 0.47, 0.25), ",": Color(0.84, 0.75, 0.52), "=": Color(0.52, 0.4, 0.27), "-": Color(0.6, 0.58, 0.54),
	"_": Color(0.5, 0.35, 0.21), ":": Color(0.36, 0.27, 0.17), "+": Color(0.5, 0.35, 0.21), "S": Color(0.5, 0.35, 0.21),
	";": Color(0.46, 0.43, 0.39),
}
var farol: Array = [] # retângulo da torre do farol (paredes altas e quebradas)

func build(w: Node3D) -> void:
	world = w
	rows = w._rows
	areas = w.chapter.get("missao", {}).get("areas", [])
	farol = w.chapter.get("farol", [])
	_rng.seed = 4242
	_water()
	var body := StaticBody3D.new()
	body.name = "Terreno"
	body.collision_layer = world.MASK_WORLD
	body.collision_mask = 0
	add_child(body)
	for y in rows.size():
		var run_start := -1
		for x in rows[y].length() + 1:
			var c := rows[y][x] if x < rows[y].length() else "."
			var blocks := BLOQUEIA.contains(c)
			if blocks and run_start < 0:
				run_start = x
			elif not blocks and run_start >= 0:
				_collision(body, run_start, x - 1, y)
				run_start = -1
			if x < rows[y].length():
				_cell(x, y, c)
	_flush()

## Colisão de uma sequência de células bloqueadas numa linha.
func _collision(body: StaticBody3D, x0: int, x1: int, y: int) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3((x1 - x0 + 1) * CELL, 40.0, CELL) # alto: bloqueia em qualquer altura do relevo
	shape.shape = box
	shape.position = Vector3((x0 + x1 + 1) * CELL / 2.0, 15.0, y * CELL + CELL / 2.0)
	body.add_child(shape)

func _water() -> void:
	var w := 0
	for r in rows:
		w = max(w, r.length())
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(w * CELL + 240.0, rows.size() * CELL + 240.0)
	sea.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.13, 0.36, 0.48)
	mat.roughness = 0.15
	mat.metallic = 0.2
	sea.material_override = mat
	sea.position = Vector3(w * CELL / 2.0, -0.32, rows.size() * CELL / 2.0)
	sea.name = "Mar"
	add_child(sea)
	# fundo mais escuro (dá profundidade quando a água é rasa perto da areia)
	var deep := MeshInstance3D.new()
	var dp := PlaneMesh.new()
	dp.size = plane.size
	deep.mesh = dp
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.05, 0.14, 0.2)
	deep.material_override = dm
	deep.position = sea.position + Vector3(0, -0.6, 0)
	add_child(deep)

func area_of(x: int, y: int) -> String:
	for a in areas:
		var r: Array = a["rect"]
		if x >= int(r[0]) and x <= int(r[2]) and y >= int(r[1]) and y <= int(r[3]):
			return str(a["nome"])
	return ""

func _at(x: int, y: int) -> String:
	if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
		return "~"
	return rows[y][x]

# ---------- Blocos ----------

func _box(center: Vector3, size: Vector3, color: Color, rot := 0.0) -> void:
	var b := Basis(Vector3.UP, rot).scaled(size)
	var key := Vector2i(floori(center.x / SETOR), floori(center.z / SETOR))
	if not _boxes.has(key):
		_boxes[key] = []
	_boxes[key].append([Transform3D(b, center), color])

func _flush() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.92
	cube.material = mat
	for key in _boxes:
		var list: Array = _boxes[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = cube
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_color(i, list[i][1])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		add_child(inst)
	_boxes.clear()

func _vary(c: Color, amount := 0.06) -> Color:
	var k := _rng.randf_range(1.0 - amount, 1.0 + amount)
	return Color(c.r * k, c.g * k, c.b * k)

# ---------- Células ----------

func _in_farol(x: int, y: int) -> bool:
	return farol.size() == 4 and x >= int(farol[0]) and x <= int(farol[2]) and y >= int(farol[1]) and y <= int(farol[3])

func _cell(x: int, y: int, c: String) -> void:
	var h: float = world.cell_h(x, y)
	var p := Vector3(x * CELL + CELL / 2.0, h, y * CELL + CELL / 2.0)
	if c == "~":
		if h > 0.1: # lago, riacho ou canal no alto: espelho d'água no nível do chão em volta
			_box(Vector3(p.x, (h - 0.9) / 2.0 - 0.3, p.z), Vector3(CELL, h + 0.3, CELL), Color(0.2, 0.17, 0.13))
			_box(Vector3(p.x, h - 0.32, p.z), Vector3(CELL, 0.06, CELL), Color(0.16, 0.42, 0.55))
		return
	var floor_char := c
	if BLOQUEIA.contains(c):
		floor_char = _floor_under(x, y, c)
	var base: Color = CHAO.get(floor_char, CHAO["."])
	if floor_char == "." and _rng.randf() < 0.25:
		base = base.lerp(Color(0.48, 0.45, 0.26), _rng.randf_range(0.3, 0.8)) # grama seca
	var checker := (1.0 if (x + y) % 2 == 0 else 0.975) * (0.9 + minf(h, 8.0) * 0.035) # mais alto = mais claro
	_box(p + Vector3(0, -0.1, 0), Vector3(CELL, 0.2, CELL), _vary(base) * checker)
	if h > 0.15:
		# coluna de terra/pedra até o chão (encostas, degraus e paredões do relevo)
		var side := Color(0.4, 0.33, 0.25) if floor_char in [".", "=", ":", ","] else base.darkened(0.3)
		if c == "#" or floor_char == ";" or h > 3.2:
			side = Color(0.42, 0.39, 0.35)
		_box(Vector3(p.x, (h - 0.2 - 0.6) / 2.0, p.z), Vector3(CELL, h - 0.2 + 0.6, CELL), _vary(side, 0.08))
	match c:
		"#": _rock(p, x, y)
		"W": _wall(p, x, y, Color(0.42, 0.27, 0.16), true)
		"P": _wall(p, x, y, Color(0.5, 0.48, 0.45), false)
		"T": _tree(p)
		"|": _fence(p, x, y)
		"X": _prop(p, x, y)
		".": _grass(p)
		":": _crops(p, x, y)
		"_", "+", "S": _planks(p, x, y)
		";": _ledge(p, x, y)
		",": if _rng.randf() < 0.03: _box(p + Vector3(_rng.randf_range(-0.6, 0.6), 0.05, _rng.randf_range(-0.6, 0.6)), Vector3(0.3, 0.1, 0.2), Color(0.95, 0.9, 0.8)) # conchas

func _floor_under(x: int, y: int, c: String) -> String:
	if c == "W" or c == "P":
		return "_"
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n := _at(x + d.x, y + d.y)
		if CHAO.has(n):
			return n
	return "."

func _rock(p: Vector3, x: int, y: int) -> void:
	var h := 2.2 + 1.4 * (0.5 + 0.5 * sin(x * 0.7 + y * 1.3))
	var col := _vary(Color(0.42, 0.39, 0.35), 0.1)
	_box(p + Vector3(0, h / 2.0, 0), Vector3(CELL, h, CELL), col)
	if _rng.randf() < 0.35:
		_box(p + Vector3(_rng.randf_range(-0.4, 0.4), h + 0.3, _rng.randf_range(-0.4, 0.4)), Vector3(1.0, 0.6, 1.1), col.lightened(0.08))
	if _rng.randf() < 0.2:
		_box(p + Vector3(0, h + 0.05, 0), Vector3(1.6, 0.1, 1.6), Color(0.3, 0.42, 0.22)) # musgo

## Borda estreita do penhasco: pedra rachada e pedrinhas soltas.
func _ledge(p: Vector3, x: int, y: int) -> void:
	_box(p + Vector3(0, 0.02, 0), Vector3(0.1, 0.03, CELL * 0.9), Color(0.25, 0.23, 0.2), 0.3)
	if _rng.randf() < 0.5:
		_box(p + Vector3(_rng.randf_range(-0.6, 0.6), 0.1, _rng.randf_range(-0.7, 0.7)), Vector3(0.3, 0.2, 0.25), Color(0.5, 0.47, 0.42))

## Torre do farol em ruínas: paredes altas, quebradas em alturas diferentes.
func _tower_wall(p: Vector3, x: int, y: int) -> void:
	var col := _vary(Color(0.78, 0.76, 0.7), 0.05)
	var top := _rng.randf_range(2.5, 6.5) if (x + y) % 3 != 0 else _rng.randf_range(0.8, 2.0)
	_box(p + Vector3(0, top / 2.0, 0), Vector3(CELL, top, CELL), col)
	# faixas vermelhas de farol
	for k in int(top / 2.2):
		_box(p + Vector3(0, 1.2 + k * 2.2, 0), Vector3(CELL + 0.04, 0.5, CELL + 0.04), Color(0.7, 0.2, 0.17))
	if _rng.randf() < 0.4:
		_box(p + Vector3(_rng.randf_range(-0.5, 0.5), top + 0.25, _rng.randf_range(-0.5, 0.5)), Vector3(0.8, 0.5, 0.7), col.darkened(0.1), _rng.randf())

func _wall(p: Vector3, x: int, y: int, col: Color, wood: bool) -> void:
	if not wood and _in_farol(x, y):
		_tower_wall(p, x, y)
		return
	var c := _vary(col, 0.05)
	_box(p + Vector3(0, ALTURA / 2.0, 0), Vector3(CELL, ALTURA, CELL), c)
	if wood:
		# tábuas: faixas mais escuras
		_box(p + Vector3(0, 0.7, 0), Vector3(CELL + 0.02, 0.08, CELL + 0.02), c.darkened(0.3))
		_box(p + Vector3(0, 1.6, 0), Vector3(CELL + 0.02, 0.08, CELL + 0.02), c.darkened(0.3))
		# telhado em beiral (só uma faixa no topo, pra câmera de cima continuar vendo dentro)
		_box(p + Vector3(0, ALTURA + 0.08, 0), Vector3(CELL + 0.2, 0.16, CELL + 0.2), Color(0.5, 0.26, 0.18) if (x + y) % 3 else Color(0.4, 0.2, 0.14))
	else:
		_box(p + Vector3(0, ALTURA + 0.1, 0), Vector3(CELL + 0.1, 0.2, CELL + 0.1), c.lightened(0.12))
		if (x + y) % 2 == 0:
			_box(p + Vector3(0, 1.3, 0), Vector3(CELL + 0.02, 0.1, CELL + 0.02), c.darkened(0.2))

func _tree(p: Vector3) -> void:
	var dead := _rng.randf() < 0.12 # árvores secas (ilha devastada)
	var h := _rng.randf_range(1.6, 2.4)
	var off := Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))
	_box(p + off + Vector3(0, h / 2.0, 0), Vector3(0.5, h, 0.5), _vary(Color(0.36, 0.24, 0.14)))
	if dead:
		_box(p + off + Vector3(0.4, h * 0.8, 0), Vector3(0.9, 0.18, 0.18), Color(0.32, 0.22, 0.14))
		return
	var leaf := _vary([Color(0.22, 0.42, 0.18), Color(0.28, 0.48, 0.2), Color(0.2, 0.36, 0.16), Color(0.36, 0.44, 0.18)][_rng.randi() % 4], 0.08)
	var s := _rng.randf_range(1.9, 2.5)
	_box(p + off + Vector3(0, h + 0.7, 0), Vector3(s, 1.4, s), leaf, _rng.randf() * 0.4)
	_box(p + off + Vector3(_rng.randf_range(-0.3, 0.3), h + 1.65, _rng.randf_range(-0.3, 0.3)), Vector3(s * 0.65, 0.9, s * 0.65), leaf.lightened(0.08))

func _fence(p: Vector3, x: int, y: int) -> void:
	var wood := Color(0.45, 0.31, 0.19)
	_box(p + Vector3(0, 0.55, 0), Vector3(0.22, 1.1, 0.22), wood)
	var horiz := _at(x - 1, y) == "|" or _at(x + 1, y) == "|"
	var vert := _at(x, y - 1) == "|" or _at(x, y + 1) == "|"
	if horiz or not vert:
		_box(p + Vector3(0, 0.75, 0), Vector3(CELL, 0.12, 0.1), wood.lightened(0.05))
		_box(p + Vector3(0, 0.4, 0), Vector3(CELL, 0.12, 0.1), wood.lightened(0.05))
	if vert:
		_box(p + Vector3(0, 0.75, 0), Vector3(0.1, 0.12, CELL), wood.lightened(0.05))
		_box(p + Vector3(0, 0.4, 0), Vector3(0.1, 0.12, CELL), wood.lightened(0.05))

func _grass(p: Vector3) -> void:
	var r := _rng.randf()
	if r < 0.08:
		_box(p + Vector3(_rng.randf_range(-0.7, 0.7), 0.12, _rng.randf_range(-0.7, 0.7)), Vector3(0.25, 0.25, 0.25), Color(0.3, 0.5, 0.2))
	elif r < 0.1:
		var flower: Color = [Color(0.9, 0.85, 0.3), Color(0.85, 0.4, 0.4), Color(0.9, 0.9, 0.9)][_rng.randi() % 3]
		_box(p + Vector3(_rng.randf_range(-0.7, 0.7), 0.1, _rng.randf_range(-0.7, 0.7)), Vector3(0.18, 0.2, 0.18), flower)
	elif r < 0.115:
		_box(p + Vector3(_rng.randf_range(-0.5, 0.5), 0.15, _rng.randf_range(-0.5, 0.5)), Vector3(0.5, 0.3, 0.4), Color(0.5, 0.48, 0.44)) # pedrinha

func _crops(p: Vector3, x: int, y: int) -> void:
	# fileiras de plantação, algumas comidas/pisoteadas
	if (y % 2) == 0 and _rng.randf() > 0.25:
		var ripe := _rng.randf() < 0.3
		var col := Color(0.75, 0.62, 0.2) if ripe else Color(0.32, 0.5, 0.18)
		_box(p + Vector3(-0.45, 0.22, 0), Vector3(0.3, 0.45, 0.3), col)
		_box(p + Vector3(0.45, 0.2, 0), Vector3(0.3, 0.4, 0.3), col.darkened(0.1))

func _planks(p: Vector3, x: int, y: int) -> void:
	if (x + y) % 2 == 0:
		_box(p + Vector3(0, 0.01, 0), Vector3(CELL, 0.02, 0.08), Color(0.32, 0.22, 0.13))
	# píer sobre a água: pilares
	if _at(x, y + 1) == "~" or _at(x, y - 1) == "~" or _at(x + 1, y) == "~" or _at(x - 1, y) == "~":
		_box(p + Vector3(0.8, -0.5, 0.8), Vector3(0.25, 1.0, 0.25), Color(0.3, 0.2, 0.12))

## Caixotes, barris, barcos, barracas, feno e sacos (depende da área).
func _prop(p: Vector3, x: int, y: int) -> void:
	var area := area_of(x, y)
	var under := _floor_under(x, y, "X")
	match area:
		"Mercado central":
			if under == "-":
				_stall(p, x, y)
				return
		"Campos da colheita", "Grande Celeiro":
			if under == "." or under == ":" or under == "=":
				_box(p + Vector3(0, 0.55, 0), Vector3(1.7, 1.1, 1.3), _vary(Color(0.8, 0.66, 0.3)), _rng.randf() * 0.4) # feno
				_box(p + Vector3(0, 0.55, 0), Vector3(1.72, 0.1, 1.32), Color(0.6, 0.45, 0.2))
				return
		"Vila dos pescadores":
			if under == ",":
				_boat(p)
				return
	if _rng.randf() < 0.35:
		# barril
		_box(p + Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9), _vary(Color(0.46, 0.3, 0.17)), PI / 4.0)
		_box(p + Vector3(0, 0.8, 0), Vector3(0.95, 0.08, 0.95), Color(0.3, 0.3, 0.32), PI / 4.0)
	elif _rng.randf() < 0.3:
		# sacos
		for k in 3:
			_box(p + Vector3(_rng.randf_range(-0.5, 0.5), 0.3 + k * 0.15, _rng.randf_range(-0.5, 0.5)), Vector3(0.8, 0.5, 0.6), _vary(Color(0.78, 0.7, 0.52)), _rng.randf())
	else:
		# caixotes empilhados
		var col := _vary(Color(0.6, 0.45, 0.26))
		_box(p + Vector3(0, 0.5, 0), Vector3(1.4, 1.0, 1.4), col, _rng.randf() * 0.3)
		if _rng.randf() < 0.5:
			_box(p + Vector3(0.1, 1.35, -0.1), Vector3(1.0, 0.7, 1.0), col.lightened(0.06), _rng.randf())

func _stall(p: Vector3, x: int, y: int) -> void:
	var cloth: Color = [Color(0.75, 0.25, 0.2), Color(0.85, 0.65, 0.2), Color(0.25, 0.45, 0.65), Color(0.35, 0.6, 0.3)][(x / 4 + y) % 4]
	_box(p + Vector3(0, 0.45, 0), Vector3(CELL, 0.9, 1.2), Color(0.5, 0.35, 0.2))
	_box(p + Vector3(0, 2.0, 0), Vector3(CELL + 0.1, 0.12, 1.8), cloth)
	for dx in [-0.9, 0.9]:
		_box(p + Vector3(dx, 1.0, 0.7), Vector3(0.1, 2.0, 0.1), Color(0.4, 0.28, 0.16))
	if _rng.randf() < 0.5:
		_box(p + Vector3(_rng.randf_range(-0.5, 0.5), 1.0, 0), Vector3(0.4, 0.2, 0.4), [Color(0.85, 0.2, 0.2), Color(0.95, 0.75, 0.3), Color(0.5, 0.75, 0.3)][_rng.randi() % 3])

func _boat(p: Vector3) -> void:
	var rot := _rng.randf_range(-0.4, 0.4)
	var hull := _vary(Color(0.45, 0.3, 0.2))
	_box(p + Vector3(0, 0.35, 0), Vector3(1.4, 0.7, 2.8), hull, rot)
	_box(p + Vector3(0, 0.72, 0), Vector3(1.5, 0.08, 2.9), [Color(0.75, 0.3, 0.25), Color(0.3, 0.5, 0.7), Color(0.9, 0.9, 0.85)][_rng.randi() % 3], rot)
