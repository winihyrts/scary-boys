extends Node3D
## Terreno ao ar livre (capítulos com "terreno": "ilha"): água, areia, grama, estradas, tábuas, plantações,
## casas de madeira e pedra, cercas, árvores, rochas e caixotes. Tudo feito com blocos (cubos coloridos)
## agrupados em MultiMesh por setor de 16 m, e colisão juntando as células bloqueadas de cada linha.
## Duas camadas: "sólida" (faz sombra, sempre visível) e "detalhe" (grama, flores, pedrinhas, conchas...:
## sem sombra e só desenhada perto da câmera, pra não pesar). Folhas, grama e juncos balançam com o vento.
## Letras: ver ferramentas/mapa_ilha_ato1.py.

const CELL := 2.0
const SETOR := 16.0
const ALTURA := 2.6
const BLOQUEIA := "#WPT|X~"
const ANDA := "._,=-:+S;" # chão onde se anda (sem contar portões)
const DETALHE_ALCANCE := 85.0 # metros da câmera até onde o detalhe é desenhado

enum { SOLIDO, DETALHE }

var world: Node3D
var rows: PackedStringArray
var areas: Array = [] # [{nome, rect, extra?}]
var max_decal := 0 # mais enfeites chatos numa célula só (teste)
var _decal_agora := false # o _box atual já pôs o enfeite chato no nível dele
var _bloco_n := {} # célula → quantos blocos já tem (altura de milímetros de cada um)
var _decal_n := {} # célula → quantos enfeites chatos já tem (cada um numa altura)
var _boxes := [{}, {}] # camada → setor (Vector2i) → [[Transform3D, Color, balanço], ...]
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _busy := {} # células com objetos da missão (e em volta): sem enfeite grande em cima
var total_blocos := 0
var _lake_tops: Array[Transform3D] = [] # superfície dos lagos e riachos (desenhada com o shader da água)

const CHAO := {
	".": Color(0.36, 0.47, 0.25), ",": Color(0.84, 0.75, 0.52), "=": Color(0.52, 0.4, 0.27), "-": Color(0.6, 0.58, 0.54),
	"_": Color(0.5, 0.35, 0.21), ":": Color(0.36, 0.27, 0.17), "+": Color(0.5, 0.35, 0.21), "S": Color(0.5, 0.35, 0.21),
	";": Color(0.46, 0.43, 0.39),
}
const VERDES := [Color(0.22, 0.42, 0.18), Color(0.28, 0.48, 0.2), Color(0.2, 0.36, 0.16), Color(0.33, 0.47, 0.19)]
const FLORES := [Color(0.95, 0.85, 0.3), Color(0.9, 0.42, 0.42), Color(0.95, 0.95, 0.95), Color(0.62, 0.5, 0.9), Color(0.95, 0.6, 0.25)]
const PEDRA := Color(0.42, 0.39, 0.35)
const MADEIRA_VELHA := Color(0.62, 0.56, 0.46) # madeira lavada pelo mar
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var farol: Array = [] # base do farol de pé (o único lugar que o Clone não tocou)
var _luz_farol: Node3D # facho girando no alto do farol (começa apagado: o puzzle do farol acende)
var _lamp_mat: StandardMaterial3D
var _lamp_omni: OmniLight3D
var farol_aceso := false
var _farol_base := Vector3.ZERO
var _solidos: Array = [] # [centro, tamanho, giro] dos enfeites que bloqueiam (móveis, barris, troncos...); arbustos não
var total_solidos := 0
var casas: Array = [] # [{rect, nome, cor, pedra}] do gerador: cada casa com a sua cor
## Ilha do Rascunho ("estilo_terreno": "rascunho"): a ilha das mil cores drenada. Tudo sai desbotado (cinza),
## menos os respingos de tinta, a Casa Original e alguns lápis/quadros, que guardam a cor de verdade.
var _rascunho := false
var _viva := false # o bloco que está sendo feito escapa do desbotado
const TINTAS := [Color(0.92, 0.22, 0.2), Color(0.98, 0.56, 0.15), Color(0.98, 0.84, 0.2), Color(0.3, 0.74, 0.32),
	Color(0.22, 0.46, 0.92), Color(0.62, 0.3, 0.86), Color(0.96, 0.45, 0.7), Color(0.2, 0.76, 0.8)]

## Cada casa tem uma cor própria (madeira pintada ou pedra de tom diferente) pra dar pra reconhecer de longe.
const CORES_MADEIRA := [Color(0.42, 0.27, 0.16), Color(0.28, 0.42, 0.55), Color(0.6, 0.25, 0.2), Color(0.32, 0.48, 0.3),
	Color(0.72, 0.58, 0.3), Color(0.82, 0.8, 0.72), Color(0.5, 0.33, 0.5), Color(0.25, 0.5, 0.5)]
const CORES_PEDRA := [Color(0.5, 0.48, 0.45), Color(0.62, 0.55, 0.45), Color(0.45, 0.47, 0.52), Color(0.6, 0.47, 0.42),
	Color(0.7, 0.68, 0.62), Color(0.42, 0.4, 0.36), Color(0.55, 0.52, 0.4), Color(0.5, 0.42, 0.48)]

func _cor_casa(x: int, y: int, padrao: Color, wood: bool) -> Color:
	for h in casas:
		var r: Array = h["rect"]
		if x >= int(r[0]) and x <= int(r[2]) and y >= int(r[1]) and y <= int(r[3]):
			return (CORES_MADEIRA if wood else CORES_PEDRA)[int(h["cor"]) % 8]
	return padrao
var material: ShaderMaterial # do terreno (o "ver através" segue o herói)
var ver_atraves := false # transparência desligada: a câmera sobe quando algo tapa o herói

## Liga/desliga o efeito de ver através das paredes e atualiza onde o herói está.
func seguir(pos: Vector3) -> void:
	if is_instance_valid(_luz_farol) and _luz_farol.visible:
		_luz_farol.rotation.y = Time.get_ticks_msec() / 1000.0 * 0.7
	if material:
		material.set_shader_parameter("alvo", pos)
		material.set_shader_parameter("ativo", 1.0 if ver_atraves else 0.0)

func build(w: Node3D) -> void:
	world = w
	rows = w._rows
	areas = w.chapter.get("missao", {}).get("areas", [])
	farol = w.chapter.get("farol", [])
	casas = w.chapter.get("casas", [])
	_rascunho = str(w.chapter.get("estilo_terreno", "")) == "rascunho"
	var t0 := Time.get_ticks_msec()
	_rng.seed = 4242
	_noise.seed = 77
	_noise.frequency = 0.08
	for o in w.chapter.get("missao", {}).get("objetos", []):
		var c := Vector2i(int(o["cel"][0]), int(o["cel"][1]))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				_busy[c + Vector2i(dx, dy)] = true
	_find_sea()
	_water()
	var body := StaticBody3D.new()
	body.name = "Terreno"
	body.collision_layer = world.MASK_WORLD
	body.collision_mask = 0
	add_child(body)
	var water := StaticBody3D.new() # água onde se nada: só monstros e aliados batem nela
	water.name = "AguaNado"
	water.collision_layer = world.MASK_AGUA
	water.collision_mask = 0
	add_child(water)
	for y in rows.size():
		var run_start := -1
		var swim_start := -1
		for x in rows[y].length() + 1:
			var c := rows[y][x] if x < rows[y].length() else "."
			var swim: bool = x < rows[y].length() and world.is_swim(x, y)
			var blocks := BLOQUEIA.contains(c) and not swim
			if blocks and run_start < 0:
				run_start = x
			elif not blocks and run_start >= 0:
				_collision(body, run_start, x - 1, y)
				run_start = -1
			if swim and swim_start < 0:
				swim_start = x
			elif not swim and swim_start >= 0:
				_collision(water, swim_start, x - 1, y)
				swim_start = -1
			if x < rows[y].length():
				_cell(x, y, c)
	_sea_decor()
	for sd in _solidos:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = (sd[1] as Vector3) + Vector3(0, 0.6, 0) # um pouco mais alto: não dá pra subir em cima
		cs.shape = bx
		cs.position = (sd[0] as Vector3) + Vector3(0, 0.3, 0)
		cs.rotation.y = float(sd[2])
		body.add_child(cs)
	total_solidos = _solidos.size()
	_solidos.clear()
	_flush()
	print_verbose("[terreno] %d blocos em %d ms" % [total_blocos, Time.get_ticks_msec() - t0])
	if OS.get_cmdline_user_args().has("--teste"):
		print("[terreno] %d blocos em %d ms" % [total_blocos, Time.get_ticks_msec() - t0])
	var vida := Vida.new()
	vida.name = "Vida"
	add_child(vida)
	vida.setup(self)

## Colisão de uma sequência de células bloqueadas numa linha.
func _collision(body: StaticBody3D, x0: int, x1: int, y: int) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3((x1 - x0 + 1) * CELL, 40.0, CELL) # alto: bloqueia em qualquer altura do relevo
	shape.shape = box
	shape.position = Vector3((x0 + x1 + 1) * CELL / 2.0, 15.0, y * CELL + CELL / 2.0)
	body.add_child(shape)

## Cômodo fechado em que a célula está (casa, adega, torre do farol): {"centro": Vector3, "tam": float} ou {} ao ar livre.
## Enche o piso de madeira até as paredes; se escapar (píer, área grande demais), não é cômodo.
var _rooms := {}
func room_at(cell: Vector2i) -> Dictionary:
	if _rooms.has(cell):
		return _rooms[cell]
	var info := {}
	var ch := _at(cell.x, cell.y)
	if ch in ["_", "+"]:
		var seen := {cell: true}
		var todo: Array = [cell]
		var ok := true
		var mn := cell
		var mx := cell
		while not todo.is_empty() and ok:
			var c: Vector2i = todo.pop_back()
			for d in DIRS:
				var n: Vector2i = c + d
				if seen.has(n):
					continue
				var nc := _at(n.x, n.y)
				if nc == "~":
					ok = false
					break
				if nc in ["_", "+", "X"]:
					seen[n] = true
					todo.append(n)
					mn = Vector2i(mini(mn.x, n.x), mini(mn.y, n.y))
					mx = Vector2i(maxi(mx.x, n.x), maxi(mx.y, n.y))
			if seen.size() > 160:
				ok = false
		if ok:
			var center := Vector3((mn.x + mx.x + 1) * CELL / 2.0, world.cell_h(cell.x, cell.y), (mn.y + mx.y + 1) * CELL / 2.0)
			info = {"centro": center, "tam": float(maxi(mx.x - mn.x + 1, mx.y - mn.y + 1)) * CELL}
		for c in seen:
			_rooms[c] = info
	_rooms[cell] = info
	return info

func map_w() -> int:
	var w := 0
	for r in rows:
		w = max(w, r.length())
	return w

func _water() -> void:
	var w := map_w()
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(w * CELL + 240.0, rows.size() * CELL + 240.0)
	plane.subdivide_width = 200
	plane.subdivide_depth = 170
	sea.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/mapa/mar.gdshader")
	mat.set_shader_parameter("costa", _shore_texture(w))
	mat.set_shader_parameter("mapa_tam", Vector2(w * CELL, rows.size() * CELL))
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

## Textura com a distância (em células, até 8) de cada célula do mar até a terra: a espuma rola até a praia.
func _shore_texture(w: int) -> ImageTexture:
	var hgt := rows.size()
	var dist := PackedInt32Array()
	dist.resize(w * hgt)
	var q: Array[Vector2i] = []
	for y in hgt:
		for x in w:
			var land: bool = not _is_sea(x, y)
			dist[y * w + x] = 0 if land else 99
			if land:
				q.append(Vector2i(x, y))
	var head := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		var nd := dist[c.y * w + c.x] + 1
		if nd > 8:
			continue
		for d in DIRS:
			var n: Vector2i = c + d
			if n.x >= 0 and n.y >= 0 and n.x < w and n.y < hgt and dist[n.y * w + n.x] > nd:
				dist[n.y * w + n.x] = nd
				q.append(n)
	var img := Image.create(w, hgt, false, Image.FORMAT_R8)
	for y in hgt:
		for x in w:
			img.set_pixel(x, y, Color(minf(dist[y * w + x], 8) / 8.0, 0, 0))
	return ImageTexture.create_from_image(img)

func area_of(x: int, y: int) -> String:
	for a in areas:
		for r in a.get("extra", []):
			if x >= int(r[0]) and x <= int(r[2]) and y >= int(r[1]) and y <= int(r[3]):
				return str(a["nome"])
	for a in areas:
		for r in [a["rect"]]:
			if x >= int(r[0]) and x <= int(r[2]) and y >= int(r[1]) and y <= int(r[3]):
				return str(a["nome"])
	return ""

func _at(x: int, y: int) -> String:
	if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
		return "~"
	return rows[y][x]

func _walk(c: String) -> bool:
	return ANDA.contains(c)

func _is_sea(x: int, y: int) -> bool:
	if x < 0 or y < 0 or y >= rows.size() or x >= rows[y].length():
		return true
	return _sea.has(Vector2i(x, y))

## Mar = água ligada à borda do mapa (o resto é lago, riacho ou canal, desenhado na altura do chão em volta).
var _sea := {}
func _find_sea() -> void:
	var q: Array[Vector2i] = []
	for y in rows.size():
		for x in rows[y].length():
			if (x == 0 or y == 0 or y == rows.size() - 1 or x == rows[y].length() - 1) and rows[y][x] == "~":
				_sea[Vector2i(x, y)] = true
				q.append(Vector2i(x, y))
	var head := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		for d in DIRS:
			var n: Vector2i = c + d
			if not _sea.has(n) and _at(n.x, n.y) == "~" and n.x >= 0 and n.y >= 0 and n.y < rows.size() and n.x < rows[n.y].length():
				_sea[n] = true
				q.append(n)

## Quantas das 8 vizinhas são desta letra.
func _near(x: int, y: int, ch: String, r := 1) -> int:
	var n := 0
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if (dx != 0 or dy != 0) and ch.contains(_at(x + dx, y + dy)):
				n += 1
	return n

func _nz(x: float, y: float) -> float:
	return _noise.get_noise_2d(x, y) * 0.5 + 0.5

# ---------- Blocos ----------

func _box(center: Vector3, size: Vector3, color: Color, rot := 0.0, layer := SOLIDO, sway := 0.0) -> void:
	if size.y <= 0.035 and world != null:
		# enfeite chato colado no chão (tábua, gosma, farinha, tapete, sulco...): cada um ganha a sua altura,
		# senão dois na mesma altura brigam e ficam piscando ("bug de textura")
		var cx := floori(center.x / CELL)
		var cy := floori(center.z / CELL)
		var h: float = world.cell_h(cx, cy)
		var rel := center.y - h
		if rel > -0.005 and rel < 0.07:
			var k := Vector2i(cx, cy)
			var n: int = _decal_n.get(k, 0)
			_decal_n[k] = n + 1
			size.y = 0.003
			_decal_agora = true
			center.y = h + 0.004 + (posmod(cx, 2) + 2 * posmod(cy, 2)) * 0.00075 + mini(n, 40) * 0.003 # cada um num nível (sem empate)
			max_decal = maxi(max_decal, n + 1)
	_boxb(center, Basis(Vector3.UP, rot) * Basis.from_scale(size), color, layer, sway)
	_decal_agora = false

## Enfeite que bloqueia a passagem (colisão do tamanho dele). Arbustos e capim ficam de fora de propósito.
func _solido(center: Vector3, size: Vector3, rot := 0.0) -> void:
	_solidos.append([center, size, rot])

## Bloco com rotação qualquer (galhos, folhas de palmeira, pedaços tombados).
func _boxb(center: Vector3, b: Basis, color: Color, layer := SOLIDO, sway := 0.0) -> void:
	var sy := b.y.length()
	if not _decal_agora and not (is_equal_approx(sy, 0.2) and is_equal_approx(b.x.length(), CELL)):
		# blocos que podem se sobrepor (pedras vizinhas, degraus que se cruzam, raízes, peças repetidas) ganham
		# uma altura própria de milímetros pela posição: nenhuma face fica empatada no mesmo plano (sem piscar).
		# O piso das células (CELL x 0,2 x CELL) e os enfeites chatos (que já têm o seu nível) ficam de fora.
		# células vizinhas (até na diagonal) sempre em classes diferentes; dentro da célula, mistura pela posição
		var cls := posmod(floori(center.x / CELL), 2) + 2 * posmod(floori(center.z / CELL), 2)
		var ck := Vector2i(floori(center.x / CELL), floori(center.z / CELL))
		var mix: int = _bloco_n.get(ck, 0)
		_bloco_n[ck] = mix + 1 # peças seguidas na mesma célula (raízes, degraus da quina) nunca empatam
		center.y += (cls * 7 + mix % 7) * 0.0006
		# e as laterais também: blocos grandes crescem uns milímetros diferentes, senão a face do lado de duas
		# pedras/faixas/beirais vizinhos fica no mesmo plano e pisca numa fresta na emenda
		var grow := cls * 0.004 + (mix % 7) * 0.0005
		var bx := b.x.length()
		var bz := b.z.length()
		var g2 := grow if bx > 0.5 else cls * 0.0008 # peças finas (tábuas de cerca) crescem bem pouquinho
		if bx > 0.001:
			b.x *= (bx + g2) / bx
		g2 = grow if bz > 0.5 else cls * 0.0008
		if bz > 0.001:
			b.z *= (bz + g2) / bz
	if _rascunho and not _viva:
		color = _desbotar(color)
	var key := Vector2i(floori(center.x / SETOR), floori(center.z / SETOR))
	var d: Dictionary = _boxes[layer]
	if not d.has(key):
		d[key] = []
	d[key].append([Transform3D(b, center), color, sway])

## Base girada em Y e depois inclinada (pra galhos e folhas).
func _tilt(yaw: float, pitch: float, size: Vector3, roll := 0.0) -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, roll) * Basis.from_scale(size)

func _flush() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/mapa/ver_atraves.gdshader")
	mat.set_shader_parameter("ativo", 1.0 if ver_atraves else 0.0)
	mat.set_shader_parameter("quina", 0.0 if Data.qualidade_grafica == 0 else 0.18)
	material = mat
	cube.material = mat
	if OS.get_environment("DUMP_CAIXAS") != "":
		# auditoria de texturas: despeja todas as caixas (origem, base 3x3, camada) pra achar faces no mesmo plano
		var fa := FileAccess.open(OS.get_environment("DUMP_CAIXAS"), FileAccess.WRITE)
		for layer2 in 2:
			for key2 in _boxes[layer2]:
				for it in _boxes[layer2][key2]:
					var t: Transform3D = it[0]
					fa.store_line("%d %f %f %f %f %f %f %f %f %f %f %f %f %f" % [layer2, t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, it[2]])
		fa.close()
	for layer in 2:
		var d: Dictionary = _boxes[layer]
		for key in d:
			var list: Array = d[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = cube
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i][0])
				mm.set_instance_color(i, list[i][1])
				mm.set_instance_custom_data(i, Color(list[i][2], 0, 0, 0))
			total_blocos += list.size()
			var inst := MultiMeshInstance3D.new()
			inst.multimesh = mm
			if layer == DETALHE:
				inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				inst.visibility_range_end = DETALHE_ALCANCE
				inst.visibility_range_end_margin = 6.0
			add_child(inst)
	_boxes = [{}, {}]
	if not _lake_tops.is_empty():
		var lm := MultiMesh.new()
		lm.transform_format = MultiMesh.TRANSFORM_3D
		var top := BoxMesh.new()
		top.size = Vector3.ONE
		top.subdivide_width = 3
		top.subdivide_depth = 3
		lm.mesh = top
		lm.instance_count = _lake_tops.size()
		for i in _lake_tops.size():
			lm.set_instance_transform(i, _lake_tops[i])
		var li := MultiMeshInstance3D.new()
		li.name = "Lagos"
		li.multimesh = lm
		var wm := ShaderMaterial.new()
		wm.shader = preload("res://assets/mapa/mar.gdshader")
		wm.set_shader_parameter("lago", 1.0)
		wm.set_shader_parameter("altura_onda", 0.025)
		li.material_override = wm
		li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(li)

func _vary(c: Color, amount := 0.06) -> Color:
	var k := _rng.randf_range(1.0 - amount, 1.0 + amount)
	return Color(c.r * k, c.g * k, c.b * k)

func _pick(list: Array) -> Color:
	return list[_rng.randi() % list.size()]

func _jit(r := 0.7) -> Vector3:
	return Vector3(_rng.randf_range(-r, r), 0, _rng.randf_range(-r, r))

# ---------- Células ----------

func _in_farol(x: int, y: int) -> bool:
	return farol.size() == 4 and x >= int(farol[0]) and x <= int(farol[2]) and y >= int(farol[1]) and y <= int(farol[3])

## Alto da colina do porto (onde antes ficavam as ruínas do farol).
func _near_colina(x: int, y: int, r: int) -> bool:
	return abs(x - 11) <= r + 3 and abs(y - 124) <= r + 4

func _near_farol(x: int, y: int, r: int) -> bool:
	return farol.size() == 4 and x >= int(farol[0]) - r and x <= int(farol[2]) + r and y >= int(farol[1]) - r and y <= int(farol[3]) + r

func _cell(x: int, y: int, c: String) -> void:
	var h: float = world.cell_h(x, y)
	var p := Vector3(x * CELL + CELL / 2.0, h, y * CELL + CELL / 2.0)
	if c == "~":
		if not _is_sea(x, y): # lago, riacho ou canal: espelho d'água no nível do chão em volta
			_box(Vector3(p.x, (h - 0.9) / 2.0 - 0.3, p.z), Vector3(CELL, h + 0.3, CELL), Color(0.2, 0.17, 0.13))
			_lake_tops.append(Transform3D(Basis.from_scale(Vector3(CELL, 0.06, CELL)), Vector3(p.x, h - 0.32, p.z)))
			_lake(p, x, y)
		else:
			_foam(p, x, y)
		return
	var floor_char := c
	if BLOQUEIA.contains(c):
		floor_char = _floor_under(x, y, c)
	var base: Color = CHAO.get(floor_char, CHAO["."])
	if floor_char == ".":
		# manchas de grama seca e de grama mais escura (ruído contínuo, não xadrez)
		var dry := _nz(x * 0.6, y * 0.6)
		base = base.lerp(Color(0.5, 0.47, 0.27), clampf((dry - 0.55) * 2.2, 0.0, 0.75))
		base = base.lerp(Color(0.25, 0.38, 0.17), clampf((0.35 - dry) * 2.0, 0.0, 0.5))
	var checker := (1.0 if (x + y) % 2 == 0 else 0.975) * (0.9 + minf(h, 8.0) * 0.035) # mais alto = mais claro
	_box(p + Vector3(0, -0.1, 0), Vector3(CELL, 0.2, CELL), _vary(base, 0.04) * checker)
	if h > 0.15:
		# coluna de terra/pedra até o chão (encostas, degraus e paredões do relevo)
		var side := Color(0.4, 0.33, 0.25) if floor_char in [".", "=", ":", ","] else base.darkened(0.3)
		var rocky := c == "#" or floor_char == ";" or h > 3.2
		if rocky:
			side = PEDRA
		var sc := _vary(side, 0.08)
		_box(Vector3(p.x, (h - 0.2 - 0.6) / 2.0, p.z), Vector3(CELL, h - 0.2 + 0.6, CELL), sc)
		# camadas de rocha/terra na encosta (só aparecem onde a vizinha é mais baixa)
		var lowest := h
		for d in DIRS:
			lowest = minf(lowest, world.cell_h(x + d.x, y + d.y))
		var yb := h - 0.7
		while yb > lowest + 0.15 and yb > 0.1:
			_box(Vector3(p.x, yb, p.z), Vector3(CELL + 0.03, 0.14, CELL + 0.03), sc.darkened(0.18), 0.0, DETALHE)
			yb -= _rng.randf_range(0.8, 1.3)
		if floor_char == "." and lowest < h - 0.6:
			# beirada de grama caindo um pouco sobre a encosta
			_box(p + Vector3(0, -0.18, 0), Vector3(CELL + 0.08, 0.12, CELL + 0.08), base.darkened(0.12), 0.0, DETALHE)
	if _walk(c):
		_steps(p, x, y, h, floor_char)
		_edge_rubble(p, x, y)
		if _near_colina(x, y, 6):
			_farol_debris(p, x, y) # pedras e entulho no alto da colina devastada
		if _rascunho and not _busy.has(Vector2i(x, y)):
			var rr := _rng.randf()
			if rr < 0.014:
				_respingo(p + _jit(0.3), _rng.randf_range(1.5, 2.1)) # mancha grande (dá pra ver de longe)
			elif rr < 0.085:
				_respingo(p + _jit(0.5), _rng.randf_range(0.5, 1.1))
	match c:
		"#":
			if _in_farol(x, y):
				_farol_cell(p, x, y)
			else:
				_rock(p, x, y)
		"W", "P":
			_viva = _rascunho and _casa_viva(x, y)
			var wc := _cor_casa(x, y, Color(0.42, 0.27, 0.16) if c == "W" else Color(0.5, 0.48, 0.45), c == "W")
			if _viva:
				wc = Color(0.86, 0.36, 0.26) # a Casa Original ainda é vermelha-terracota
			_wall(p, x, y, wc, c == "W")
			_viva = false
		"T": _tree(p, x, y)
		"|": _fence(p, x, y)
		"X": _prop(p, x, y)
		".": _grass(p, x, y)
		":": _crops(p, x, y)
		"_", "+", "S": _planks(p, x, y)
		";": _ledge(p, x, y)
		",": _sand(p, x, y)
		"=": _road(p, x, y)
		"-": _cobble(p, x, y)

func _floor_under(x: int, y: int, c: String) -> String:
	if c == "W" or c == "P":
		return "_"
	for d in DIRS:
		var n := _at(x + d.x, y + d.y)
		if CHAO.has(n):
			return n
	return "."

## Degrau de verdade entre células onde se anda com meio metro de diferença (a vila em terraços, rampas, morros).
func _steps(p: Vector3, x: int, y: int, h: float, floor_char: String) -> void:
	for d in DIRS:
		var n := _at(x + d.x, y + d.y)
		if not _walk(n):
			continue
		var dh: float = world.cell_h(x + d.x, y + d.y) - h
		if dh < 0.45:
			continue
		var stone := floor_char in ["-", "_", "+", "S", ";"] or n in ["-", ";"] or area_of(x, y) == "Vila dos pescadores"
		var col: Color = Color(0.58, 0.55, 0.5) if stone else (CHAO.get(n, CHAO["."]) as Color).darkened(0.08)
		var edge := Vector3(d.x, 0, d.y) * (CELL / 2.0 - 0.33)
		var size := Vector3(0.66 if d.x != 0 else CELL, dh * 0.5, CELL if d.x != 0 else 0.66)
		_box(p + edge + Vector3(0, dh * 0.25, 0), size, _vary(col, 0.05))
		if stone:
			_box(p + edge + Vector3(0, dh * 0.5 + 0.005, 0), size * Vector3(1.0, 0.0, 1.0) + Vector3(0, 0.01, 0) + Vector3(0.02, 0, 0.02), col.lightened(0.1), 0.0, DETALHE)

## Pedrinhas soltas no pé de paredões e rochas.
func _edge_rubble(p: Vector3, x: int, y: int) -> void:
	for d in DIRS:
		if _at(x + d.x, y + d.y) == "#" and _rng.randf() < 0.3:
			var at: Vector3 = p + Vector3(d.x, 0, d.y) * 0.7 + Vector3(d.y, 0, d.x) * _rng.randf_range(-0.7, 0.7)
			var s := _rng.randf_range(0.2, 0.5)
			_box(at + Vector3(0, s * 0.35, 0), Vector3(s, s * 0.7, s * 0.9), _vary(PEDRA, 0.12), _rng.randf() * 3.0, DETALHE)

## Entulho da torre destruída espalhado pelo morro: pedaços brancos, faixas vermelhas e cacos da lente.
func _farol_debris(p: Vector3, x: int, y: int) -> void:
	if _busy.has(Vector2i(x, y)):
		return
	if _rng.randf() < 0.22:
		var s := _rng.randf_range(0.35, 0.9)
		var red := _rng.randf() < 0.3
		_boxb(p + _jit(0.6) + Vector3(0, s * 0.3, 0), _tilt(_rng.randf() * 3.0, _rng.randf_range(-0.4, 0.4), Vector3(s, s * 0.6, s * 0.8)),
			Color(0.7, 0.22, 0.18) if red else _vary(Color(0.8, 0.78, 0.72), 0.05))
	if _rng.randf() < 0.12:
		for k in 3:
			_box(p + _jit(0.8) + Vector3(0, 0.03, 0), Vector3(0.14, 0.04, 0.1), Color(0.7, 0.9, 0.95), _rng.randf() * 3.0, DETALHE)

## Base do farol: cada célula é um bloco de pedra lavrada; a do meio levanta a torre.
func _farol_cell(p: Vector3, x: int, y: int) -> void:
	var cx := int(farol[0]) + 2
	var cy := int(farol[1]) + 2
	var edge := x == int(farol[0]) or x == int(farol[2]) or y == int(farol[1]) or y == int(farol[3])
	_box(p + Vector3(0, 0.35 if edge else 0.6, 0), Vector3(CELL, 0.7 if edge else 1.2, CELL), Color(0.62, 0.6, 0.56) if (x + y) % 2 else Color(0.58, 0.56, 0.52))
	if edge and (x + y) % 2 == 0:
		_box(p + Vector3(0, 0.03, 0), Vector3(CELL + 0.1, 0.06, CELL + 0.1), Color(0.3, 0.45, 0.22), 0.0, DETALHE) # grama aparada em volta
	if x == cx and y == cy:
		_farol_tower(Vector3(p.x, p.y + 1.2, p.z))

## O farol de pé: torre branca com faixas vermelhas, intacta, porta de ferro, varanda e lanterna acesa girando.
func _farol_tower(base: Vector3) -> void:
	var alt := 17.0
	var r0 := 3.1
	var r1 := 2.2
	var n := 12
	var branco := Color(0.93, 0.92, 0.88)
	var verm := Color(0.75, 0.16, 0.14)
	for k in n:
		var t0 := float(k) / n
		var y := base.y + alt * (t0 + 0.5 / n)
		var r := lerpf(r0, r1, t0 + 0.5 / n)
		var col := verm if (k / 2) % 2 == 1 else branco
		for a in 4: # octógono: 4 caixas giradas
			_box(Vector3(base.x, y, base.z), Vector3(r * 1.66, alt / n + 0.02, r * 1.66 * 0.414 * 2.0), col, a * PI / 4.0)
	# porta de ferro trancada (face sul) e janelinhas subindo em espiral
	_box(base + Vector3(0, 1.1, r0 - 0.15), Vector3(1.3, 2.2, 0.4), Color(0.22, 0.22, 0.25))
	_box(base + Vector3(0, 2.35, r0 - 0.1), Vector3(1.6, 0.25, 0.45), Color(0.45, 0.42, 0.38))
	_box(base + Vector3(0.4, 1.1, r0 + 0.07), Vector3(0.12, 0.12, 0.06), Color(0.8, 0.65, 0.25), 0.0, DETALHE) # fechadura
	for k in 4:
		var a := k * 1.7 + 0.5
		var y := base.y + 4.0 + k * 3.0
		var r := lerpf(r0, r1, (y - base.y) / alt)
		_box(Vector3(base.x + sin(a) * r, y, base.z + cos(a) * r), Vector3(0.6, 0.9, 0.6), Color(0.15, 0.18, 0.22), a)
	# varanda com grade
	var top := base.y + alt
	_box(Vector3(base.x, top + 0.15, base.z), Vector3(r1 * 2.9, 0.3, r1 * 2.9), Color(0.3, 0.3, 0.32))
	_box(Vector3(base.x, top + 0.15, base.z), Vector3(r1 * 2.9, 0.3, r1 * 2.9), Color(0.3, 0.3, 0.32), PI / 4.0)
	for k in 16:
		var a := k * TAU / 16.0
		_box(Vector3(base.x + sin(a) * r1 * 1.38, top + 0.75, base.z + cos(a) * r1 * 1.38), Vector3(0.08, 0.9, 0.08), Color(0.18, 0.18, 0.2), 0.0, DETALHE)
	for a in 4:
		_box(Vector3(base.x, top + 1.2, base.z), Vector3(r1 * 2.75, 0.08, r1 * 2.75 * 0.414), Color(0.18, 0.18, 0.2), a * PI / 4.0, DETALHE)
	# casa da lanterna: colunas, vidro aceso e cúpula vermelha
	for k in 8:
		var a := k * TAU / 8.0
		_box(Vector3(base.x + sin(a) * 1.35, top + 1.6, base.z + cos(a) * 1.35), Vector3(0.18, 2.6, 0.18), Color(0.2, 0.2, 0.22), a)
	for a in 4:
		_box(Vector3(base.x, top + 3.05, base.z), Vector3(3.2, 0.3, 3.2 * 0.414), verm.darkened(0.1), a * PI / 4.0)
		_box(Vector3(base.x, top + 3.6, base.z), Vector3(2.2, 0.8, 2.2 * 0.414), verm, a * PI / 4.0)
	_box(Vector3(base.x, top + 4.3, base.z), Vector3(0.5, 0.6, 0.5), verm.darkened(0.2))
	_box(Vector3(base.x, top + 4.8, base.z), Vector3(0.12, 0.6, 0.12), Color(0.2, 0.2, 0.22))
	# luz: lanterna brilhando (material próprio) + facho girando + luz de verdade
	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(2.1, 2.2, 2.1)
	lamp.mesh = lm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.55)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.82, 0.4)
	mat.emission_energy_multiplier = 2.5
	lamp.material_override = mat
	_lamp_mat = mat
	_farol_base = base
	lamp.position = Vector3(base.x, top + 1.6, base.z)
	add_child(lamp)
	_luz_farol = Node3D.new()
	_luz_farol.position = lamp.position
	add_child(_luz_farol)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(1.0, 0.85, 0.45, 0.1)
	for sgn in [-1, 1]:
		var beam := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(5.0, 34.0, 1.2)
		beam.mesh = pm
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.rotation = Vector3(PI / 2.0 * sgn, 0, 0)
		beam.position = Vector3(0, 0, 17.0 * sgn)
		_luz_farol.add_child(beam)
	var omni := OmniLight3D.new()
	omni.light_color = Color(1.0, 0.85, 0.5)
	omni.light_energy = 2.0
	omni.omni_range = 16.0
	lamp.add_child(omni)
	_lamp_omni = omni
	_set_lanterna(false)

## Lanterna do farol: apagada (vidro escuro, sem facho) ou acesa (brilho, facho girando e luz).
func _set_lanterna(on: bool) -> void:
	farol_aceso = on
	if _lamp_mat:
		_lamp_mat.albedo_color = Color(1.0, 0.9, 0.55) if on else Color(0.22, 0.26, 0.3)
		_lamp_mat.emission_enabled = on
	if is_instance_valid(_luz_farol):
		_luz_farol.visible = on
	if is_instance_valid(_lamp_omni):
		_lamp_omni.visible = on

## Puzzle do farol (Ato 1): a lanterna acende devagar, piscando, e — se pedido — o fantasma gigante sobe do mar.
var _acendendo := false
func acender_farol(com_fantasma: bool) -> void:
	if farol_aceso or _acendendo:
		return
	if not com_fantasma:
		_set_lanterna(true)
		return
	_acendendo = true
	var tw := create_tween()
	for k in 3: # pisca antes de pegar
		tw.tween_callback(func(): _set_lanterna(true))
		tw.tween_interval(0.12 + k * 0.05)
		tw.tween_callback(func(): _set_lanterna(false))
		tw.tween_interval(0.18)
	tw.tween_callback(func():
		_set_lanterna(true)
		Som.play("chefe_aviso", null, 0.7, 0.0))
	tw.tween_interval(1.4)
	tw.tween_callback(_fantasma_do_mar)

## Onde o fantasma aparece: no mar aberto mais perto do farol (procura nas 4 direções o primeiro trecho largo de mar).
func ponto_fantasma() -> Vector3:
	var fc := Vector2i(floori(_farol_base.x / CELL), floori(_farol_base.z / CELL))
	var best := Vector3(_farol_base.x + 60.0, 0, _farol_base.z)
	var best_d := 1e9
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var c := fc
		var run := 0
		for i in 160:
			c += d
			var ch := _at(c.x, c.y)
			run = run + 1 if (ch == "~" or ch == "") else 0
			if run >= 8: # 8 células seguidas de mar aberto
				var dist := float(i) * CELL
				if dist < best_d:
					best_d = dist
					best = Vector3(_farol_base.x, 0, _farol_base.z) + Vector3(d.x, 0, d.y) * (dist + 14.0)
				break
	return best

var fantasma: Node3D
## Easter egg: um fantasma gigante (uns 30 m) sobe do mar, olha pra ilha, ergue os braços, geme e afunda de novo.
func _fantasma_do_mar() -> void:
	if is_instance_valid(fantasma):
		return
	var pos := ponto_fantasma()
	fantasma = Node3D.new()
	fantasma.name = "FantasmaDoMar"
	add_child(fantasma)
	fantasma.position = pos + Vector3(0, -34, 0)
	var to := Vector3(_farol_base.x, 0, _farol_base.z) - pos
	fantasma.rotation.y = lerp_angle(PI, atan2(-to.x, -to.z), 0.3) # de frente pra câmera, virado um pouco pro farol
	var corpo := StandardMaterial3D.new()
	corpo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	corpo.albedo_color = Color(0.78, 0.95, 1.0, 0.0)
	corpo.emission_enabled = true
	corpo.emission = Color(0.45, 0.85, 1.0)
	corpo.emission_energy_multiplier = 0.9
	corpo.cull_mode = BaseMaterial3D.CULL_DISABLED
	var escuro := StandardMaterial3D.new()
	escuro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	escuro.albedo_color = Color(0.02, 0.05, 0.1, 0.0)
	escuro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var olho := StandardMaterial3D.new()
	olho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	olho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	olho.albedo_color = Color(0.6, 1.0, 1.0, 0.0)
	var peca := func(pai: Node3D, tam: Vector3, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = tam
		mi.mesh = bm
		mi.material_override = m
		mi.position = at
		mi.rotation = rot
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(mi)
		return mi
	# cauda ondulada saindo da água, corpo largando em cima, cabeça grande
	for k in 6:
		var larg := 4.0 + k * 1.6
		peca.call(fantasma, Vector3(larg, 3.2, larg * 0.7), Vector3(sin(k * 1.3) * 0.8, 1.6 + k * 3.0, 0), corpo)
	peca.call(fantasma, Vector3(13.0, 6.0, 9.0), Vector3(0, 21.0, 0), corpo)
	var cab := Node3D.new()
	cab.position = Vector3(0, 24.0, 0)
	fantasma.add_child(cab)
	peca.call(cab, Vector3(11.0, 10.0, 10.0), Vector3(0, 5.0, 0), corpo)
	for sx in [-2.6, 2.6]:
		peca.call(cab, Vector3(3.0, 3.6, 0.4), Vector3(sx, 6.0, -5.05), escuro) # olhos fundos
		peca.call(cab, Vector3(1.0, 1.0, 0.3), Vector3(sx, 5.6, -5.3), olho) # brilho no fundo do olho
	peca.call(cab, Vector3(4.2, 3.4, 0.4), Vector3(0, 1.8, -5.05), escuro) # boca aberta (gemendo)
	var bracos := []
	for sx in [-1.0, 1.0]:
		var br := Node3D.new()
		br.position = Vector3(sx * 6.8, 22.5, 0)
		fantasma.add_child(br)
		peca.call(br, Vector3(2.6, 11.0, 2.6), Vector3(0, -5.0, 0), corpo)
		for d in 3: # dedos compridos
			peca.call(br, Vector3(0.6, 3.0, 0.6), Vector3((d - 1) * 0.9, -11.6, 0), corpo)
		br.rotation.z = sx * 0.25
		bracos.append(br)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.5, 0.9, 1.0)
	luz.light_energy = 3.0
	luz.omni_range = 40.0
	luz.position = Vector3(0, 22, -4)
	fantasma.add_child(luz)
	var alpha := func(a: float) -> void:
		corpo.albedo_color.a = 0.55 * a
		escuro.albedo_color.a = 0.9 * a
		olho.albedo_color.a = a
		luz.light_energy = 3.0 * a
	alpha.call(0.0)
	if world and world.has_method("cine"):
		world.cine(pos + Vector3(0, 0, 0), 15.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(fantasma, "position:y", pos.y - 6.0, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_method(alpha, 0.0, 1.0, 3.0)
	tw.chain().tween_callback(func():
		Som.play("grito_lamentadora", null, 1.0, 0.0)
		Som.play("lamentadora_grito", null, 0.7, 0.0)
		if world:
			world.shake(0.25, pos)
			world.fx_text(pos + Vector3(0, 40, 0), "...", Color(0.6, 0.95, 1.0)))
	tw.chain().set_parallel(true)
	for k in bracos.size(): # ergue os braços devagar e balança
		var br: Node3D = bracos[k]
		var sx := -1.0 if k == 0 else 1.0
		tw.tween_property(br, "rotation:z", sx * 2.4, 2.2).set_trans(Tween.TRANS_SINE)
		tw.tween_property(br, "rotation:x", 0.5, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cab, "rotation:x", -0.25, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(fantasma, "position:y", pos.y - 3.0, 4.0).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_interval(4.5)
	tw.chain().set_parallel(true)
	tw.tween_property(fantasma, "position:y", pos.y - 40.0, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_method(alpha, 1.0, 0.0, 4.0)
	tw.chain().tween_callback(fantasma.queue_free)

func _rock(p: Vector3, x: int, y: int) -> void:
	var hn := _nz(x * 1.7, y * 1.7)
	var h := 2.0 + 2.2 * hn
	var col := _vary(PEDRA.lerp(Color(0.5, 0.46, 0.4), _nz(x * 0.3 + 50, y * 0.3)), 0.08)
	_box(p + Vector3(0, h / 2.0, 0), Vector3(CELL, h, CELL), col)
	# camadas (estratos) e rachaduras
	_box(p + Vector3(0, h * 0.35, 0), Vector3(CELL + 0.03, 0.16, CELL + 0.03), col.darkened(0.15), 0.0, DETALHE)
	if h > 2.8:
		_box(p + Vector3(0, h * 0.7, 0), Vector3(CELL + 0.03, 0.12, CELL + 0.03), col.lightened(0.06), 0.0, DETALHE)
	# pedra molhada e cracas onde o mar bate
	for d in DIRS:
		if _is_sea(x + d.x, y + d.y):
			_box(p + Vector3(0, -0.05, 0), Vector3(CELL + 0.05, 0.5, CELL + 0.05), Color(0.22, 0.22, 0.22))
			break
	# blocos por cima, desencontrados
	var top := h
	if _rng.randf() < 0.3:
		var s := _rng.randf_range(1.0, 1.6)
		var t := _rng.randf_range(0.3, 0.7)
		_box(p + _jit(0.2) + Vector3(0, h + t / 2.0, 0), Vector3(s, t, s * _rng.randf_range(0.85, 1.15)), col.lightened(0.05), _rng.randf_range(-0.12, 0.12))
		top = h + t
	var r := _rng.randf()
	if r < 0.22:
		_box(p + Vector3(0, h + 0.03, 0), Vector3(CELL, 0.06, CELL), _vary(Color(0.32, 0.44, 0.23), 0.08), 0.0, DETALHE) # musgo cobrindo o topo
	elif r < 0.55:
		for k in _rng.randi_range(1, 3):
			_tuft(p + _jit(0.7) + Vector3(0, h, 0), _vary(Color(0.4, 0.5, 0.24), 0.1), _rng.randf_range(0.25, 0.45))
	elif r < 0.65:
		_bush(p + _jit(0.3) + Vector3(0, top, 0), 0.8)
	# trepadeiras descendo pela face que dá pro caminho
	for d in DIRS:
		if _walk(_at(x + d.x, y + d.y)) and _rng.randf() < 0.14:
			var len := _rng.randf_range(0.8, h - 0.3)
			var at: Vector3 = p + Vector3(d.x, 0, d.y) * (CELL / 2.0 + 0.03) + Vector3(d.y, 0, d.x) * _rng.randf_range(-0.6, 0.6)
			_box(at + Vector3(0, h - len / 2.0, 0), Vector3(0.3 if d.x == 0 else 0.05, len, 0.3 if d.x != 0 else 0.05), _vary(Color(0.25, 0.42, 0.18), 0.1), 0.0, DETALHE, 0.03)

## Borda estreita do penhasco: pedra rachada, pedrinhas soltas e uma ou outra planta teimosa.
func _ledge(p: Vector3, x: int, y: int) -> void:
	_box(p + Vector3(0, 0.02, 0), Vector3(0.1, 0.03, CELL * 0.9), Color(0.25, 0.23, 0.2), 0.3, DETALHE)
	if _rng.randf() < 0.6:
		_box(p + _jit(0.6) + Vector3(0, 0.1, 0), Vector3(0.3, 0.2, 0.25), Color(0.5, 0.47, 0.42), _rng.randf() * 3.0, DETALHE)
	if _rng.randf() < 0.2:
		_tuft(p + _jit(0.6), Color(0.45, 0.5, 0.28), 0.3)
	if _rng.randf() < 0.1:
		_box(p + _jit(0.5) + Vector3(0, 0.02, 0), Vector3(0.25, 0.03, 0.25), Color(0.92, 0.92, 0.88), _rng.randf(), DETALHE) # cocô de gaivota

## Torre do farol em ruínas: paredes altas, quebradas em alturas diferentes, com rachaduras e trepadeiras.
func _tower_wall(p: Vector3, x: int, y: int) -> void:
	var col := _vary(Color(0.78, 0.76, 0.7), 0.05)
	var top := _rng.randf_range(2.5, 6.5) if (x + y) % 3 != 0 else _rng.randf_range(0.8, 2.0)
	_box(p + Vector3(0, top / 2.0, 0), Vector3(CELL, top, CELL), col)
	# faixas vermelhas de farol
	for k in int(top / 2.2):
		_box(p + Vector3(0, 1.2 + k * 2.2, 0), Vector3(CELL + 0.04, 0.5, CELL + 0.04), Color(0.7, 0.2, 0.17))
	# topo quebrado em degraus irregulares
	if _rng.randf() < 0.6:
		_box(p + _jit(0.5) + Vector3(0, top + 0.25, 0), Vector3(0.8, 0.5, 0.7), col.darkened(0.1), _rng.randf())
	if _rng.randf() < 0.3:
		_box(p + _jit(0.4) + Vector3(0, top + 0.1, 0), Vector3(1.2, 0.2, 1.0), Color(0.3, 0.3, 0.3), _rng.randf(), DETALHE) # fuligem
	# rachadura e hera
	if _rng.randf() < 0.4:
		_box(p + Vector3(0, top * 0.5, 0), Vector3(CELL + 0.05, top * 0.6, 0.06), Color(0.35, 0.33, 0.3), _rng.randf_range(-0.3, 0.3), DETALHE)
	if _rng.randf() < 0.3:
		var hh := _rng.randf_range(1.0, top)
		_box(p + Vector3(0, hh / 2.0, 0), Vector3(CELL + 0.06, hh, 0.5), _vary(Color(0.26, 0.44, 0.2), 0.1), 0.0, DETALHE, 0.02)

var mordidas: Array = [] # paredes mordidas pelo Clone (fotos de teste)

func _wall(p: Vector3, x: int, y: int, col: Color, wood: bool) -> void:
	if not wood and _in_farol(x, y):
		_tower_wall(p, x, y)
		return
	var c := _vary(col, 0.05)
	var wx := _at(x - 1, y) in ["W", "P"] or _at(x + 1, y) in ["W", "P"]
	var wz := _at(x, y - 1) in ["W", "P"] or _at(x, y + 1) in ["W", "P"]
	if wx != wz and _rng.randf() < 0.09 + 0.08 * _clone(x, y):
		_bitten_wall(p, c, wx, wood)
		mordidas.append(Vector2i(x, y))
		return
	_box(p + Vector3(0, ALTURA / 2.0, 0), Vector3(CELL, ALTURA, CELL), c)
	if wood:
		# tábuas: faixas mais escuras
		_box(p + Vector3(0, 0.7, 0), Vector3(CELL + 0.02, 0.08, CELL + 0.02), c.darkened(0.3), 0.0, DETALHE)
		_box(p + Vector3(0, 1.6, 0), Vector3(CELL + 0.02, 0.08, CELL + 0.02), c.darkened(0.3), 0.0, DETALHE)
		# telhado em beiral (só uma faixa no topo, pra câmera de cima continuar vendo dentro)
		_box(p + Vector3(0, ALTURA + 0.08, 0), Vector3(CELL + 0.2, 0.16, CELL + 0.2), c.darkened(0.18) if (x + y) % 3 else c.darkened(0.3)) # beiral na cor da casa
		# esteio grosso nos cantos
		if wx and wz:
			_box(p + Vector3(0, ALTURA / 2.0 + 0.1, 0), Vector3(CELL * 0.5, ALTURA + 0.2, CELL * 0.5) + Vector3(0.6, 0, 0.6), c.darkened(0.35))
	else:
		_box(p + Vector3(0, ALTURA + 0.1, 0), Vector3(CELL + 0.1, 0.2, CELL + 0.1), c.lightened(0.12))
		if (x + y) % 2 == 0:
			_box(p + Vector3(0, 1.3, 0), Vector3(CELL + 0.02, 0.1, CELL + 0.02), c.darkened(0.2), 0.0, DETALHE)
		_box(p + Vector3(0, 0.2, 0), Vector3(CELL + 0.04, 0.4, CELL + 0.04), _vary(Color(0.32, 0.42, 0.22), 0.1), 0.0, DETALHE) # musgo no pé
	# janelas e floreiras na face de fora (parede reta); arranhões do Clone dos dois lados
	for d in DIRS:
		var out := _at(x + d.x, y + d.y)
		if _walk(out) and _rng.randf() < 0.06 + 0.1 * _clone(x, y):
			_claws(p + Vector3(d.x, 0, d.y) * (CELL / 2.0 + 0.02), d, _rng.randf_range(0.9, 1.8))
		if not (out in [".", ",", "=", "-", ":"]):
			continue
		var straight := wz if d.x != 0 else wx
		if not straight or (x * 7 + y * 3) % 4 != 0:
			continue
		var face := p + Vector3(d.x, 0, d.y) * (CELL / 2.0 + 0.03)
		var thin := Vector3(0.05, 0, 1.0) if d.x != 0 else Vector3(1.0, 0, 0.05)
		var frame_c := Color(0.75, 0.68, 0.52) if wood else Color(0.35, 0.3, 0.26)
		_box(face + Vector3(0, 1.5, 0), thin * Vector3(1, 0, 1.15) + Vector3(0, 0.95, 0), frame_c)
		var glass := Color(0.12, 0.16, 0.2) if _rng.randf() < 0.7 else Color(0.06, 0.05, 0.05) # vidro / janela quebrada
		_box(face + Vector3(d.x, 0, d.y) * 0.02 + Vector3(0, 1.5, 0), thin * Vector3(1, 0, 0.9) + Vector3(0, 0.7, 0), glass)
		if _rng.randf() < 0.5:
			# veneziana solta, pendurada torta
			_box(face + Vector3(d.x, 0, d.y) * 0.04 + Vector3(d.y, 0, d.x) * 0.65 + Vector3(0, 1.4, 0), thin * Vector3(1, 0, 0.4) + Vector3(0, 0.85, 0),
				_vary(Color(0.3, 0.45, 0.5) if (x + y) % 2 else Color(0.5, 0.25, 0.2), 0.08), 0.15, DETALHE)
		if _rng.randf() < 0.55:
			# floreira (com flores murchas ou ainda vivas)
			var fb := face + Vector3(d.x, 0, d.y) * 0.12 + Vector3(0, 0.92, 0)
			_box(fb, thin * Vector3(3, 0, 0.95) + Vector3(0.12, 0.2, 0.12) * Vector3(1 if d.x != 0 else 0, 1, 1 if d.x == 0 else 0), Color(0.4, 0.26, 0.15))
			for k in 3:
				var off := Vector3(d.y, 0, d.x) * (k - 1) * 0.3
				var fl: Color = _pick(FLORES) if _rng.randf() < 0.6 else Color(0.45, 0.38, 0.25)
				_box(fb + off + Vector3(0, 0.17, 0), Vector3(0.16, 0.14, 0.16), fl, 0.0, DETALHE, 0.05)

## Parede com uma mordida gigante: um pedaço em arco arrancado de cima, com marcas de dente e gosma escorrendo.
func _bitten_wall(p: Vector3, c: Color, along_x: bool, wood: bool) -> void:
	# parede com um pedaço arrancado em cima: base baixa + um ombro de cada lado (blocos simples, sem faixas
	# finas nem faces no mesmo plano, que piscavam e pareciam listras)
	var low := _rng.randf_range(0.9, 1.4)
	_box(p + Vector3(0, low / 2.0, 0), Vector3(CELL, low, CELL), c)
	var ax := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var thick := Vector3(0, 0, CELL) if along_x else Vector3(CELL, 0, 0)
	var rest := ALTURA - low
	for sgn in [-1, 1]:
		var wa := _rng.randf_range(0.45, 0.6)
		_box(p + ax * sgn * (CELL / 2.0 - wa / 2.0) + Vector3(0, low + rest / 2.0, 0), ax * wa + thick + Vector3(0, rest, 0), c)
		var hb := rest * _rng.randf_range(0.35, 0.55)
		_box(p + ax * sgn * (CELL / 2.0 - wa - 0.15) + Vector3(0, low + hb / 2.0, 0), ax * 0.3 + thick * 0.96 + Vector3(0, hb, 0), c.darkened(0.06))
	# lascas no chão e gosma escorrendo pelas faces (abaixo do topo da base: nada no mesmo plano)
	for k in 3:
		_box(p + _jit(0.9) + Vector3(0, 0.04, 0), Vector3(0.35, 0.06, 0.12), c.darkened(0.1), _rng.randf() * 3.0, DETALHE)
	var gh := _rng.randf_range(0.3, 0.6)
	_box(p + ax * _rng.randf_range(-0.3, 0.3) + Vector3(0, low - 0.06 - gh / 2.0, 0), ax * 0.45 + thick * 1.04 + Vector3(0, gh, 0), GOSMA, 0.0, DETALHE)

# ---------- Vegetação ----------

## Tufo de capim: duas lâminas cruzadas (de cima parece um tufo).
func _tuft(at: Vector3, col: Color, hgt: float) -> void:
	var r := _rng.randf() * PI
	_box(at + Vector3(0, hgt / 2.0, 0), Vector3(0.42, hgt, 0.06), col, r, DETALHE, 0.14)
	_box(at + Vector3(0, hgt * 0.45, 0), Vector3(0.36, hgt * 0.9, 0.06), col.darkened(0.08), r + PI / 2.0, DETALHE, 0.14)

func _bush(at: Vector3, s := 1.0) -> void:
	var leaf := _vary(_pick(VERDES), 0.1)
	_box(at + Vector3(0, 0.38 * s, 0), Vector3(1.1, 0.75, 1.0) * s, leaf, _rng.randf(), SOLIDO, 0.03)
	_box(at + Vector3(0.25 * s, 0.6 * s, -0.15 * s), Vector3(0.7, 0.55, 0.7) * s, leaf.lightened(0.07), _rng.randf(), SOLIDO, 0.04)
	if _rng.randf() < 0.6:
		_box(at + Vector3(-0.35 * s, 0.3 * s, 0.25 * s), Vector3(0.6, 0.5, 0.6) * s, leaf.darkened(0.08), _rng.randf(), SOLIDO, 0.03)
	if _rng.randf() < 0.3:
		var berry: Color = [Color(0.8, 0.12, 0.15), Color(0.3, 0.2, 0.55), Color(0.95, 0.9, 0.9)][_rng.randi() % 3]
		for k in 4:
			_box(at + _jit(0.45 * s) + Vector3(0, _rng.randf_range(0.5, 0.8) * s, 0), Vector3(0.12, 0.12, 0.12), berry, 0.0, DETALHE, 0.03)

func _flower(at: Vector3, col: Color) -> void:
	var hh := _rng.randf_range(0.18, 0.34)
	_box(at + Vector3(0, hh / 2.0, 0), Vector3(0.04, hh, 0.04), Color(0.3, 0.45, 0.2), 0.0, DETALHE, 0.12)
	_box(at + Vector3(0, hh + 0.03, 0), Vector3(0.17, 0.08, 0.17), col, _rng.randf(), DETALHE, 0.12)

func _grass(p: Vector3, x: int, y: int) -> void:
	var busy := _busy.has(Vector2i(x, y))
	var trees := _near(x, y, "T")
	var area := area_of(x, y)
	var meadow := _nz(x * 0.45 + 100, y * 0.45)
	var dry := _nz(x * 0.6, y * 0.6) > 0.6
	# manchinha de cor (trevo, terra batida)
	if _rng.randf() < 0.25:
		var pc := Color(0.27, 0.42, 0.19) if _rng.randf() < 0.7 else Color(0.45, 0.38, 0.25)
		_box(p + _jit(0.4) + Vector3(0, 0.006, 0), Vector3(_rng.randf_range(0.6, 1.3), 0.012, _rng.randf_range(0.5, 1.1)), pc, _rng.randf() * 3.0, DETALHE)
	# capim
	var tufts := _rng.randi_range(0, 2) + (1 if meadow > 0.5 else 0) + (1 if trees > 0 else 0)
	for k in tufts:
		var tc := _vary(Color(0.5, 0.5, 0.26) if dry else _pick(VERDES).lightened(0.05), 0.1)
		_tuft(p + _jit(0.8), tc, _rng.randf_range(0.22, 0.55))
	# flores em canteiros naturais (mais nos campos)
	var fchance := 0.15 + (0.35 if area == "Campos da colheita" else 0.0)
	if meadow > 0.62 and _rng.randf() < fchance + (meadow - 0.62) * 2.0:
		var hue: Color = FLORES[int(_nz(x * 0.2, y * 0.2 + 30) * 10.0) % FLORES.size()]
		for k in _rng.randi_range(2, 5):
			_flower(p + _jit(0.8), hue if _rng.randf() < 0.8 else _pick(FLORES))
	elif _rng.randf() < 0.03:
		_flower(p + _jit(0.7), _pick(FLORES))
	# perto das árvores: folhas caídas, cogumelos, raízes
	if trees > 0:
		for k in _rng.randi_range(0, 3):
			var lc: Color = [Color(0.7, 0.45, 0.15), Color(0.55, 0.3, 0.12), Color(0.75, 0.62, 0.2), Color(0.35, 0.45, 0.18)][_rng.randi() % 4]
			_box(p + _jit(0.85) + Vector3(0, 0.012, 0), Vector3(0.16, 0.02, 0.12), lc, _rng.randf() * 3.0, DETALHE)
		if _rng.randf() < 0.07:
			var red := _rng.randf() < 0.4
			for k in _rng.randi_range(1, 3):
				var at: Vector3 = p + _jit(0.7)
				_box(at + Vector3(0, 0.07, 0), Vector3(0.06, 0.14, 0.06), Color(0.9, 0.88, 0.8), 0.0, DETALHE)
				_box(at + Vector3(0, 0.16, 0), Vector3(0.2, 0.07, 0.2), Color(0.8, 0.15, 0.12) if red else Color(0.7, 0.55, 0.38), 0.0, DETALHE)
	if busy:
		return
	# enfeites maiores (não em cima de objetos da missão nem na frente de portas)
	var by_door := false
	for d in DIRS:
		if _at(x + d.x, y + d.y) in ["_", "+"]:
			by_door = true
	if by_door:
		return
	var r := _rng.randf()
	if r < (0.14 if trees > 0 else 0.035):
		_bush(p + _jit(0.4), _rng.randf_range(0.7, 1.15))
	elif r < 0.17:
		# pedras com musgo
		for k in _rng.randi_range(1, 3):
			var s := _rng.randf_range(0.25, 0.7)
			var at: Vector3 = p + _jit(0.6)
			var rr := _rng.randf() * 3.0
			_box(at + Vector3(0, s * 0.3, 0), Vector3(s, s * 0.6, s * 0.85), _vary(Color(0.5, 0.48, 0.44), 0.1), rr)
			if s > 0.45:
				_solido(at + Vector3(0, s * 0.3, 0), Vector3(s, s * 0.6, s * 0.85), rr)
			if s > 0.45 and _rng.randf() < 0.5:
				_box(at + Vector3(0, s * 0.6 + 0.01, 0), Vector3(s * 0.7, 0.03, s * 0.6), Color(0.32, 0.45, 0.22), 0.0, DETALHE)
	elif r < 0.178:
		_stump(p + _jit(0.3))
	elif r < 0.184:
		_log(p, _rng.randf() * PI)
	elif r < 0.196 and area in ["Porto abandonado", "Vila dos pescadores", "Mercado central", "Armazéns e celeiros"]:
		_scraps(p + _jit(0.6))
	elif r < 0.196 + 0.012 * _clone(x, y):
		_ooze(p + _jit(0.3), _rng.randf_range(0.6, 1.1))
	elif r < 0.21 + 0.01 * _clone(x, y):
		# chão arrancado: buraco de terra com torrões (onde o Clone cavou atrás de comida)
		_box(p + Vector3(0, 0.008, 0), Vector3(1.3, 0.016, 1.1), Color(0.3, 0.22, 0.14), _rng.randf() * 3.0, DETALHE)
		for k in 4:
			var s := _rng.randf_range(0.2, 0.35)
			_box(p + _jit(0.85) + Vector3(0, s * 0.3, 0), Vector3(s, s * 0.6, s), Color(0.38, 0.28, 0.17), _rng.randf() * 3.0, DETALHE)

func _stump(at: Vector3) -> void:
	var s := _rng.randf_range(0.5, 0.75)
	var sr := _rng.randf()
	_box(at + Vector3(0, 0.22, 0), Vector3(s, 0.44, s), _vary(Color(0.38, 0.26, 0.15)), sr)
	_solido(at + Vector3(0, 0.22, 0), Vector3(s, 0.44, s), sr)
	_box(at + Vector3(0, 0.45, 0), Vector3(s * 0.8, 0.02, s * 0.8), Color(0.7, 0.56, 0.36), 0.0, DETALHE)
	for k in 3:
		var a := _rng.randf() * TAU
		_box(at + Vector3(cos(a), 0, sin(a)) * s * 0.55 + Vector3(0, 0.07, 0), Vector3(0.35, 0.14, 0.14), Color(0.34, 0.23, 0.13), -a, DETALHE)

func _log(p: Vector3, rot: float) -> void:
	var l := _rng.randf_range(1.6, 2.4)
	var wood := _vary(Color(0.4, 0.28, 0.17))
	_box(p + Vector3(0, 0.2, 0), Vector3(l, 0.4, 0.42), wood, rot)
	_solido(p + Vector3(0, 0.2, 0), Vector3(l, 0.4, 0.42), rot)
	_box(p + Vector3(cos(rot), 0, -sin(rot)) * (l / 2.0) + Vector3(0, 0.2, 0), Vector3(0.03, 0.34, 0.36), Color(0.7, 0.56, 0.36), rot, DETALHE)
	if _rng.randf() < 0.6:
		_box(p + Vector3(0, 0.42, 0), Vector3(l * 0.5, 0.04, 0.3), Color(0.3, 0.45, 0.22), rot, DETALHE) # musgo

## Restos de comida (a ilha foi saqueada): ossos roídos, miolos de maçã, espinhas de peixe.
func _scraps(at: Vector3) -> void:
	if _rascunho:
		_papel(at)
		return
	match _rng.randi() % 3:
		0:
			_box(at + Vector3(0, 0.05, 0), Vector3(0.45, 0.08, 0.09), Color(0.92, 0.9, 0.82), _rng.randf() * 3.0, DETALHE)
			_box(at + Vector3(0, 0.06, 0), Vector3(0.12, 0.12, 0.2), Color(0.95, 0.93, 0.85), 0.0, DETALHE)
		1:
			_box(at + Vector3(0, 0.08, 0), Vector3(0.1, 0.16, 0.1), Color(0.95, 0.9, 0.75), 0.0, DETALHE)
			_box(at + Vector3(0, 0.17, 0), Vector3(0.13, 0.05, 0.13), Color(0.7, 0.2, 0.15), 0.0, DETALHE)
			_box(at + Vector3(0, 0.02, 0), Vector3(0.13, 0.04, 0.13), Color(0.7, 0.2, 0.15), 0.0, DETALHE)
		2:
			var r := _rng.randf() * 3.0
			_box(at + Vector3(0, 0.02, 0), Vector3(0.5, 0.03, 0.04), Color(0.9, 0.9, 0.85), r, DETALHE)
			for k in 4:
				_box(at + Vector3(0, 0.02, 0), Vector3(0.04, 0.03, 0.25), Color(0.88, 0.88, 0.82), r + (k - 1.5) * 0.1, DETALHE)

func _tree(p: Vector3, x: int, y: int) -> void:
	var area := area_of(x, y)
	var off := Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))
	var at: Vector3 = p + off
	if _rascunho:
		if area == "Bosque dos Lápis" and _rng.randf() < 0.42:
			_lapis(at)
			return
		_viva = _rng.randf() < 0.05 # árvore que o Clone esqueceu de apagar
		_tree_normal(at, x, y, area)
		_viva = false
		return
	_tree_normal(at, x, y, area)

func _tree_normal(at: Vector3, x: int, y: int, area: String) -> void:
	if _near(x, y, ",", 2) >= 2 and area != "Campos da colheita":
		_palm(at)
		return
	var r := _rng.randf()
	if r < (0.25 if _near_colina(x, y, 14) else (0.0 if _near_farol(x, y, 6) else 0.07)):
		_dead_tree(at)
		return
	r = _rng.randf()
	match area:
		"Campos da colheita":
			if r < 0.45: _fruit_tree(at)
			elif r < 0.8: _oak(at)
			else: _birch(at)
		"Armazéns e celeiros", "Grande Celeiro":
			if r < 0.5: _pine(at)
			elif r < 0.85: _oak(at)
			else: _fruit_tree(at)
		"Porto abandonado":
			if r < 0.45: _pine(at)
			else: _oak(at)
		_:
			if r < 0.5: _oak(at)
			elif r < 0.75: _fruit_tree(at)
			else: _birch(at)
	# raízes aparentes
	for k in _rng.randi_range(1, 3):
		var a := _rng.randf() * TAU
		_box(at + Vector3(cos(a), 0, sin(a)) * 0.38 + Vector3(0, 0.06, 0), Vector3(0.45, 0.12, 0.14), Color(0.33, 0.22, 0.13), -a, DETALHE)

func _canopy(at: Vector3, h: float, s: float, leaf: Color, blobs := 3) -> void:
	_box(at + Vector3(0, h + 0.7, 0), Vector3(s, 1.4, s), leaf, _rng.randf() * 0.5, SOLIDO, 0.05)
	_box(at + Vector3(_rng.randf_range(-0.3, 0.3), h + 1.6, _rng.randf_range(-0.3, 0.3)), Vector3(s * 0.65, 0.9, s * 0.65), leaf.lightened(0.08), _rng.randf(), SOLIDO, 0.06)
	for k in blobs - 2:
		var a := _rng.randf() * TAU
		_box(at + Vector3(cos(a), 0, sin(a)) * s * 0.45 + Vector3(0, h + 0.45, 0), Vector3(s * 0.55, 0.9, s * 0.55), leaf.darkened(0.06), _rng.randf(), SOLIDO, 0.05)

func _oak(at: Vector3) -> void:
	var h := _rng.randf_range(1.6, 2.4)
	_box(at + Vector3(0, h / 2.0, 0), Vector3(0.5, h, 0.5), _vary(Color(0.36, 0.24, 0.14)))
	_boxb(at + Vector3(0.3, h * 0.75, 0), _tilt(0.0, 0.0, Vector3(0.6, 0.16, 0.16), 0.6), Color(0.34, 0.23, 0.13))
	_canopy(at, h, _rng.randf_range(2.0, 2.6), _vary(_pick(VERDES), 0.08), 4)

func _birch(at: Vector3) -> void:
	var h := _rng.randf_range(2.2, 3.0)
	_box(at + Vector3(0, h / 2.0, 0), Vector3(0.34, h, 0.34), Color(0.9, 0.88, 0.82))
	for k in 3:
		_box(at + Vector3(0, 0.4 + k * h / 3.2, 0), Vector3(0.36, 0.08, 0.36), Color(0.15, 0.14, 0.13), 0.0, DETALHE)
	_canopy(at, h - 0.3, _rng.randf_range(1.5, 1.9), _vary(Color(0.5, 0.62, 0.25), 0.08), 3)

func _pine(at: Vector3) -> void:
	var h := _rng.randf_range(0.9, 1.3)
	_box(at + Vector3(0, h / 2.0, 0), Vector3(0.38, h, 0.38), _vary(Color(0.32, 0.21, 0.13)))
	var leaf := _vary(Color(0.14, 0.3, 0.17), 0.08)
	var y := h
	var s := _rng.randf_range(2.2, 2.6)
	for k in 4:
		_box(at + Vector3(0, y + 0.4, 0), Vector3(s, 0.8, s), leaf.lightened(k * 0.04), PI / 4.0 * k + _rng.randf() * 0.3, SOLIDO, 0.03 + k * 0.012)
		y += 0.7
		s *= 0.72
	_box(at + Vector3(0, y + 0.3, 0), Vector3(0.3, 0.6, 0.3), leaf.lightened(0.15), 0.0, SOLIDO, 0.08)

func _fruit_tree(at: Vector3) -> void:
	var h := _rng.randf_range(1.3, 1.8)
	_box(at + Vector3(0, h / 2.0, 0), Vector3(0.42, h, 0.42), _vary(Color(0.4, 0.26, 0.15)))
	var s := _rng.randf_range(1.8, 2.2)
	_canopy(at, h, s, _vary(Color(0.26, 0.5, 0.22), 0.08), 3)
	var fruit: Color = [Color(0.85, 0.15, 0.12), Color(0.95, 0.55, 0.12), Color(0.9, 0.82, 0.25)][_rng.randi() % 3]
	for k in _rng.randi_range(4, 8):
		var a := _rng.randf() * TAU
		_box(at + Vector3(cos(a) * s * 0.5, h + _rng.randf_range(0.3, 1.3), sin(a) * s * 0.5), Vector3(0.18, 0.18, 0.18), fruit, 0.0, DETALHE, 0.05)
	# frutas caídas, algumas mordidas
	for k in _rng.randi_range(0, 3):
		var a := _rng.randf() * TAU
		_box(at + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.6, 1.3) + Vector3(0, 0.08, 0), Vector3(0.16, 0.16, 0.16), fruit.darkened(0.15), 0.0, DETALHE)

func _dead_tree(at: Vector3) -> void:
	var h := _rng.randf_range(1.8, 2.8)
	var wood := _vary(Color(0.4, 0.34, 0.28))
	_box(at + Vector3(0, h / 2.0, 0), Vector3(0.42, h, 0.42), wood)
	for k in _rng.randi_range(2, 4):
		var yaw := _rng.randf() * TAU
		var l := _rng.randf_range(0.7, 1.3)
		var hy := _rng.randf_range(h * 0.5, h)
		_boxb(at + Vector3(cos(yaw), 0, -sin(yaw)) * l * 0.4 + Vector3(0, hy + 0.2, 0), _tilt(yaw, 0.0, Vector3(l, 0.13, 0.13), 0.55), wood.darkened(0.05))

func _palm(at: Vector3) -> void:
	var lean := _rng.randf() * TAU
	var dir := Vector3(cos(lean), 0, sin(lean))
	var trunk := _vary(Color(0.55, 0.42, 0.28))
	var top := at
	for k in 5:
		var seg := at + dir * pow(k * 0.25, 1.6) + Vector3(0, 0.35 + k * 0.62, 0)
		_box(seg, Vector3(0.36 - k * 0.02, 0.62, 0.36 - k * 0.02), trunk.darkened(0.06 * (k % 2)), lean)
		top = seg
	top += Vector3(0, 0.35, 0)
	for k in 3:
		_box(top + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * 0.18 + Vector3(0, -0.15, 0), Vector3(0.2, 0.2, 0.2), Color(0.4, 0.28, 0.14), 0.0, DETALHE)
	var leaf := _vary(Color(0.3, 0.55, 0.22), 0.08)
	for k in 7:
		var yaw := k * TAU / 7.0 + _rng.randf() * 0.3
		var fdir := Vector3(sin(yaw), 0, cos(yaw))
		_boxb(top + fdir * 0.85 + Vector3(0, -0.2, 0), _tilt(yaw, 0.38, Vector3(0.42, 0.06, 1.8)), leaf if k % 2 else leaf.lightened(0.08), SOLIDO, 0.06)

func _fence(p: Vector3, x: int, y: int) -> void:
	if _rascunho and area_of(x, y) == "Mercado de Molduras":
		_moldura_em_pe(p, x, y)
		return
	var wood := _vary(Color(0.45, 0.31, 0.19), 0.08)
	var ph := _rng.randf_range(1.0, 1.25)
	_boxb(p + Vector3(0, ph / 2.0, 0), _tilt(_rng.randf() * 3.0, _rng.randf_range(-0.06, 0.06), Vector3(0.22, ph, 0.22)), wood)
	_box(p + Vector3(0, ph + 0.02, 0), Vector3(0.26, 0.05, 0.26), wood.darkened(0.2), 0.0, DETALHE)
	var horiz := _at(x - 1, y) == "|" or _at(x + 1, y) == "|"
	var vert := _at(x, y - 1) == "|" or _at(x, y + 1) == "|"
	var broken := _rng.randf() < 0.08
	var rail := wood.lightened(0.05)
	if horiz or not vert:
		if not broken:
			_box(p + Vector3(0, 0.75, 0), Vector3(CELL, 0.12, 0.1), rail)
		_box(p + Vector3(0, 0.4, 0), Vector3(CELL, 0.12, 0.1), rail)
	if vert:
		if not broken:
			_box(p + Vector3(0, 0.75, 0), Vector3(0.1, 0.12, CELL), rail)
		_box(p + Vector3(0, 0.4, 0), Vector3(0.1, 0.12, CELL), rail)
	if broken:
		_box(p + _jit(0.5) + Vector3(0, 0.06, 0), Vector3(1.6, 0.1, 0.1), rail.darkened(0.1), _rng.randf() * 3.0) # tábua caída
	if _rng.randf() < 0.45:
		_tuft(p + _jit(0.3), _vary(_pick(VERDES), 0.1), _rng.randf_range(0.3, 0.5))

func _crops(p: Vector3, x: int, y: int) -> void:
	if _rascunho:
		_canteiro(p, x, y)
		return
	# sulcos de terra
	for k in 2:
		_box(p + Vector3(0, 0.012, -0.5 + k), Vector3(CELL, 0.025, 0.22), Color(0.28, 0.2, 0.12), 0.0, DETALHE)
	# tipo de plantação muda por trecho do campo
	var kind := int(_nz(floorf(x / 7.0) * 3.1, floorf(y / 5.0) * 2.3) * 4.0) % 4
	if (y % 2) != 0:
		if _rng.randf() < 0.2:
			_tuft(p + _jit(0.7), Color(0.45, 0.5, 0.25), 0.2)
		return
	for k in 3:
		var at: Vector3 = p + Vector3(-0.66 + k * 0.66, 0, _rng.randf_range(-0.1, 0.1))
		if _rng.randf() < 0.22 + 0.25 * _clone(x, y):
			# pisoteado / comido
			_box(at + Vector3(0, 0.03, 0), Vector3(0.4, 0.05, 0.15), Color(0.6, 0.5, 0.25), _rng.randf() * 3.0, DETALHE)
			continue
		match kind:
			0: # trigo
				var wc := _vary(Color(0.85, 0.7, 0.28), 0.08)
				for b in 3:
					var hh := _rng.randf_range(0.6, 0.85)
					_box(at + _jit(0.15) + Vector3(0, hh / 2.0, 0), Vector3(0.06, hh, 0.06), wc.darkened(0.1), 0.0, DETALHE, 0.18)
					_box(at + _jit(0.12) + Vector3(0, hh, 0), Vector3(0.1, 0.18, 0.1), wc, 0.0, DETALHE, 0.18)
			1: # repolho
				var cc := _vary(Color(0.4, 0.62, 0.3), 0.08)
				_box(at + Vector3(0, 0.17, 0), Vector3(0.42, 0.34, 0.42), cc, _rng.randf())
				_box(at + Vector3(0, 0.3, 0), Vector3(0.26, 0.12, 0.26), cc.lightened(0.15), _rng.randf(), DETALHE)
			2: # milho
				var mc := _vary(Color(0.38, 0.55, 0.22), 0.08)
				var hh := _rng.randf_range(1.1, 1.5)
				_box(at + Vector3(0, hh / 2.0, 0), Vector3(0.09, hh, 0.09), mc, 0.0, SOLIDO, 0.1)
				_boxb(at + Vector3(0.15, hh * 0.6, 0), _tilt(_rng.randf() * 3.0, 0.0, Vector3(0.45, 0.04, 0.12), 0.5), mc.lightened(0.05), DETALHE, 0.12)
				if _rng.randf() < 0.6:
					_box(at + Vector3(0.07, hh * 0.5, 0), Vector3(0.1, 0.22, 0.1), Color(0.95, 0.82, 0.3), 0.0, DETALHE, 0.1)
			3: # abóbora
				if k != 1:
					var pc := _vary(Color(0.9, 0.5, 0.12), 0.08)
					_box(at + Vector3(0, 0.18, 0), Vector3(0.5, 0.36, 0.45), pc, _rng.randf())
					_box(at + Vector3(0, 0.4, 0), Vector3(0.06, 0.1, 0.06), Color(0.35, 0.3, 0.15), 0.0, DETALHE)
				_box(at + Vector3(0.2, 0.05, 0.25), Vector3(0.3, 0.08, 0.25), Color(0.3, 0.5, 0.2), _rng.randf(), DETALHE)

## Areia: conchas, estrelas-do-mar, galhos trazidos pelo mar, algas, ondulações e capim de duna.
func _sand(p: Vector3, x: int, y: int) -> void:
	var shore := Vector2i.ZERO
	for d in DIRS:
		if _is_sea(x + d.x, y + d.y):
			shore = d
	if shore != Vector2i.ZERO:
		# faixa de areia molhada do lado do mar
		var sd := Vector3(shore.x, 0, shore.y)
		_box(p + sd * 0.55 + Vector3(0, 0.006, 0), Vector3(0.9 if shore.x != 0 else CELL, 0.012, CELL if shore.x != 0 else 0.9), Color(0.68, 0.6, 0.42), 0.0, DETALHE)
		if _rng.randf() < 0.3:
			for k in _rng.randi_range(2, 4):
				_box(p + sd * 0.5 + _jit(0.6) + Vector3(0, 0.02, 0), Vector3(0.5, 0.03, 0.12), _vary(Color(0.2, 0.35, 0.18), 0.12), _rng.randf() * 3.0, DETALHE) # algas
	elif _rng.randf() < 0.35:
		# ondulação feita pelo vento
		for k in 2:
			_box(p + Vector3(0, 0.008, -0.4 + k * 0.8) + _jit(0.2), Vector3(1.5, 0.015, 0.08), Color(0.9, 0.82, 0.6), 0.15, DETALHE)
	if _busy.has(Vector2i(x, y)):
		return
	var r := _rng.randf()
	if r < (0.16 if shore != Vector2i.ZERO else 0.07):
		_driftwood(p + _jit(0.4))
	elif r < 0.27:
		for k in _rng.randi_range(1, 3):
			var sc: Color = [Color(0.96, 0.92, 0.85), Color(0.95, 0.75, 0.7), Color(0.85, 0.8, 0.7)][_rng.randi() % 3]
			_box(p + _jit(0.8) + Vector3(0, 0.03, 0), Vector3(0.16, 0.06, 0.13), sc, _rng.randf() * 3.0, DETALHE) # conchas
	elif r < 0.30:
		var at: Vector3 = p + _jit(0.7) + Vector3(0, 0.02, 0)
		var rot := _rng.randf()
		_box(at, Vector3(0.4, 0.03, 0.1), Color(0.95, 0.5, 0.25), rot, DETALHE) # estrela-do-mar
		_box(at, Vector3(0.4, 0.03, 0.1), Color(0.95, 0.5, 0.25), rot + 1.25, DETALHE)
		_box(at, Vector3(0.1, 0.03, 0.3), Color(0.95, 0.5, 0.25), rot + 2.5, DETALHE)
	elif r < 0.36:
		for k in _rng.randi_range(2, 4):
			var s := _rng.randf_range(0.12, 0.3)
			_box(p + _jit(0.8) + Vector3(0, s * 0.3, 0), Vector3(s, s * 0.6, s), _vary(Color(0.6, 0.58, 0.55), 0.1), _rng.randf() * 3.0, DETALHE) # seixos
	elif r < 0.37:
		var at: Vector3 = p + _jit(0.5) # siri
		_box(at + Vector3(0, 0.08, 0), Vector3(0.3, 0.12, 0.22), Color(0.85, 0.3, 0.2), _rng.randf(), DETALHE)
		_box(at + Vector3(0.2, 0.07, 0.12), Vector3(0.1, 0.08, 0.1), Color(0.85, 0.3, 0.2), 0.0, DETALHE)
		_box(at + Vector3(-0.2, 0.07, 0.12), Vector3(0.1, 0.08, 0.1), Color(0.85, 0.3, 0.2), 0.0, DETALHE)
	if _near(x, y, ".") >= 2 and _rng.randf() < 0.5:
		for k in _rng.randi_range(1, 2):
			_tuft(p + _jit(0.7), _vary(Color(0.62, 0.6, 0.35), 0.1), _rng.randf_range(0.35, 0.6)) # capim de duna

## Galho trazido pelo mar (madeira clara e lisa), às vezes com um ramo.
func _driftwood(at: Vector3) -> void:
	var rot := _rng.randf() * PI
	var l := _rng.randf_range(1.0, 2.1)
	var t := _rng.randf_range(0.12, 0.2)
	var c := _vary(MADEIRA_VELHA, 0.08)
	_box(at + Vector3(0, t / 2.0, 0), Vector3(l, t, t), c, rot)
	if _rng.randf() < 0.6:
		var b := rot + _rng.randf_range(0.5, 0.9) * (1 if _rng.randf() < 0.5 else -1)
		var bl := l * _rng.randf_range(0.35, 0.55)
		var base: Vector3 = at + Vector3(cos(rot), 0, -sin(rot)) * l * _rng.randf_range(-0.25, 0.25)
		_box(base + Vector3(cos(b), 0, -sin(b)) * bl / 2.0 + Vector3(0, t * 0.4, 0), Vector3(bl, t * 0.6, t * 0.6), c.lightened(0.05), b)
	if _rng.randf() < 0.3:
		_box(at + _jit(0.5) + Vector3(0, 0.03, 0), Vector3(0.5, 0.05, 0.05), c.darkened(0.1), _rng.randf() * 3.0, DETALHE) # gravetos

func _road(p: Vector3, x: int, y: int) -> void:
	var lr := int(_at(x - 1, y) == "=") + int(_at(x + 1, y) == "=")
	var ud := int(_at(x, y - 1) == "=") + int(_at(x, y + 1) == "=")
	# sulcos de roda de carroça onde a estrada é reta
	if lr == 2 and ud == 0:
		for s in [-0.45, 0.45]:
			_box(p + Vector3(0, 0.008, s), Vector3(CELL, 0.015, 0.24), Color(0.42, 0.31, 0.2), 0.0, DETALHE)
	elif ud == 2 and lr == 0:
		for s in [-0.45, 0.45]:
			_box(p + Vector3(s, 0.008, 0), Vector3(0.24, 0.015, CELL), Color(0.42, 0.31, 0.2), 0.0, DETALHE)
	if _rng.randf() < 0.18:
		for k in _rng.randi_range(1, 3):
			var s := _rng.randf_range(0.1, 0.22)
			_box(p + _jit(0.8) + Vector3(0, s * 0.3, 0), Vector3(s, s * 0.6, s), _vary(Color(0.55, 0.52, 0.48), 0.1), _rng.randf() * 3.0, DETALHE)
	if _rng.randf() < 0.025:
		_box(p + _jit(0.4) + Vector3(0, 0.01, 0), Vector3(_rng.randf_range(0.6, 1.1), 0.02, _rng.randf_range(0.4, 0.8)), Color(0.32, 0.4, 0.45), _rng.randf() * 3.0, DETALHE) # poça
	# pegadas do Clone seguindo a estrada (em fila, a cada 3 células)
	if (lr == 2 and ud == 0 and x % 3 == 0) or (ud == 2 and lr == 0 and y % 3 == 0):
		if _nz(x * 0.15 + 300, y * 0.15) > 0.58:
			var rot := (PI / 2.0 if lr == 2 else 0.0) + (PI if _nz(x * 0.05, y * 0.05) > 0.5 else 0.0)
			var side := Vector3(0, 0, 0.35 if x % 2 else -0.35) if lr == 2 else Vector3(0.35 if y % 2 else -0.35, 0, 0)
			_footprint(p + side, rot, CHAO["="])
	if _rng.randf() < 0.012 * _clone(x, y) * 3.0:
		_ooze(p + _jit(0.3), _rng.randf_range(0.6, 1.0))
	if _near(x, y, ".") > 0 and _rng.randf() < 0.45:
		# capim invadindo a beira da estrada
		for d in DIRS:
			if _at(x + d.x, y + d.y) == ".":
				_tuft(p + Vector3(d.x, 0, d.y) * 0.75 + Vector3(d.y, 0, d.x) * _rng.randf_range(-0.7, 0.7), _vary(_pick(VERDES), 0.1), _rng.randf_range(0.2, 0.4))
				break

## Calçamento de pedra: 4 pedras por célula com tons diferentes, rachaduras e mato entre as pedras.
func _cobble(p: Vector3, x: int, y: int) -> void:
	for k in 4:
		var q := Vector3(-0.5 + (k % 2), 0, -0.5 + (k / 2)) + Vector3(0.25 if (y % 2) == 1 and k % 2 == 0 else 0.0, 0, 0)
		_box(p + q * Vector3(1, 0, 1) + Vector3(0, 0.006, 0), Vector3(0.9, 0.012, 0.9), _vary(CHAO["-"], 0.08), 0.0, DETALHE)
	if _rng.randf() < 0.08:
		_box(p + _jit(0.4) + Vector3(0, 0.015, 0), Vector3(_rng.randf_range(0.6, 1.2), 0.012, 0.04), Color(0.35, 0.33, 0.3), _rng.randf() * 3.0, DETALHE)
	if _rng.randf() < 0.07:
		_tuft(p + _jit(0.8), _vary(_pick(VERDES), 0.1), 0.18)
	if _rng.randf() < 0.025 and not _busy.has(Vector2i(x, y)):
		_box(p + _jit(0.7) + Vector3(0, 0.01, 0), Vector3(0.3, 0.015, 0.22), Color(0.9, 0.88, 0.8), _rng.randf() * 3.0, DETALHE) # papel voando
	if _rng.randf() < 0.02 * _clone(x, y) * 2.0:
		_ooze(p + _jit(0.3), _rng.randf_range(0.7, 1.2))
	elif _rng.randf() < 0.02:
		_scraps(p + _jit(0.6))

func _planks(p: Vector3, x: int, y: int) -> void:
	for k in 3:
		_box(p + Vector3(0, 0.01, -0.66 + k * 0.66), Vector3(CELL, 0.02, 0.05), Color(0.32, 0.22, 0.13), 0.0, DETALHE)
	_box(p + Vector3(-0.3 + 0.6 * ((x + y) % 2), 0.01, -0.33), Vector3(0.05, 0.02, 0.66), Color(0.32, 0.22, 0.13), 0.0, DETALHE)
	if _rng.randf() < 0.1:
		_box(p + _jit(0.6) + Vector3(0, 0.012, 0), Vector3(0.6, 0.012, 0.6), Color(0.42, 0.29, 0.17), 0.0, DETALHE) # tábua mais nova
	var pier := false
	for d in DIRS:
		if _at(x + d.x, y + d.y) == "~":
			pier = true
	if pier:
		# píer sobre a água: pilares e cordas
		_box(p + Vector3(0.8, -0.53, 0.8), Vector3(0.25, 0.94, 0.25), Color(0.3, 0.2, 0.12)) # topo abaixo do piso (sem brigar)
		if _rng.randf() < 0.15:
			_box(p + Vector3(0.8, 0.35, 0.8), Vector3(0.28, 0.7, 0.28), Color(0.3, 0.2, 0.12)) # poste de amarrar
			_solido(p + Vector3(0.8, 0.35, 0.8), Vector3(0.28, 0.7, 0.28))
			_box(p + Vector3(0.8, 0.5, 0.8), Vector3(0.34, 0.1, 0.34), Color(0.75, 0.68, 0.5), 0.0, DETALHE)
		if not _busy.has(Vector2i(x, y)) and _rng.randf() < 0.06:
			_box(p + _jit(0.5) + Vector3(0, 0.08, 0), Vector3(0.6, 0.14, 0.6), Color(0.78, 0.7, 0.5), PI / 4.0, DETALHE) # rolo de corda
		return
	# dentro de casa: tudo revirado pelo Clone (móveis, armários abertos, comida roída, farinha, teias)
	if _at(x, y) != "_":
		return
	_interior(p, x, y)

## Piso de galpão, celeiro e armazém grande: palha, grão derramado, sacos rasgados, ferramentas e gosma.
func _barn_floor(p: Vector3, x: int, y: int, walls: Array, busy: bool) -> void:
	if _rascunho:
		_piso_atelie(p, x, y, walls, busy)
		return
	if _rng.randf() < 0.3:
		for k in _rng.randi_range(2, 5):
			_box(p + _jit(0.9) + Vector3(0, 0.02, 0), Vector3(0.4, 0.02, 0.05), Color(0.85, 0.72, 0.35), _rng.randf() * 3.0, DETALHE) # palha
	if _rng.randf() < 0.06:
		_box(p + _jit(0.4) + Vector3(0, 0.02, 0), Vector3(1.2, 0.02, 0.9), Color(0.82, 0.68, 0.32), _rng.randf() * 3.0, DETALHE) # monte de grão
	if _rng.randf() < 0.015 * (1.0 + _clone(x, y) * 3.0):
		_ooze(p + _jit(0.3), _rng.randf_range(0.8, 1.3))
	if _rng.randf() < 0.04:
		for k in 3:
			_box(p + Vector3(-0.3 + k * 0.3, 0.022, 0), Vector3(0.07, 0.015, 1.4), Color(0.25, 0.16, 0.09), 0.4, DETALHE) # garras no piso
	if busy:
		return
	var r := _rng.randf()
	if walls.size() > 0 and r < 0.05:
		# saco rasgado e vazio encostado
		var d: Vector2i = walls[0]
		var sk := _rng.randf()
		_box(p + Vector3(d.x, 0, d.y) * 0.5 + Vector3(0, 0.2, 0), Vector3(0.8, 0.4, 0.6), Color(0.75, 0.66, 0.48), sk)
		_solido(p + Vector3(d.x, 0, d.y) * 0.5 + Vector3(0, 0.2, 0), Vector3(0.8, 0.4, 0.6), sk)
		_box(p + Vector3(d.x, 0, d.y) * 0.1 + Vector3(0, 0.02, 0), Vector3(0.6, 0.02, 0.4), Color(0.88, 0.8, 0.55), _rng.randf(), DETALHE)
	elif walls.size() > 0 and r < 0.08:
		# ferramenta caída (forcado / pá)
		var rot := _rng.randf() * 3.0
		_box(p + Vector3(0, 0.05, 0), Vector3(1.5, 0.06, 0.06), Color(0.5, 0.36, 0.2), rot, DETALHE)
		_box(p + Vector3(cos(rot), 0, -sin(rot)) * 0.8 + Vector3(0, 0.05, 0), Vector3(0.12, 0.04, 0.35), Color(0.45, 0.45, 0.48), rot, DETALHE)
	elif r < 0.1:
		var bj := _jit(0.3)
		_box(p + bj + Vector3(0, 0.45, 0), Vector3(0.8, 0.9, 0.8), _vary(Color(0.46, 0.3, 0.17)), PI / 4.0)
		if walls.size() <= 1:
			_solido(p + bj + Vector3(0, 0.45, 0), Vector3(0.8, 0.9, 0.8), PI / 4.0) # barril vazio
		_box(p + Vector3(0, 0.92, 0), Vector3(0.55, 0.02, 0.55), Color(0.12, 0.08, 0.05), PI / 4.0, DETALHE)

func _interior(p: Vector3, x: int, y: int) -> void:
	var walls: Array = []
	for d in DIRS:
		if _at(x + d.x, y + d.y) in ["W", "P"]:
			walls.append(d)
	var busy := _busy.has(Vector2i(x, y))
	var wood := _vary(Color(0.45, 0.3, 0.18))
	var room := room_at(Vector2i(x, y))
	if room.is_empty() or float(room["tam"]) > 18.0:
		_barn_floor(p, x, y, walls, busy)
		return
	# sujeira que dá pra ver de cima em qualquer canto: migalhas, farinha, gosma, arranhões no piso
	if _rng.randf() < 0.35:
		for k in _rng.randi_range(2, 5):
			_box(p + _jit(0.85) + Vector3(0, 0.025, 0), Vector3(0.09, 0.03, 0.08), Color(0.8, 0.65, 0.4), _rng.randf(), DETALHE)
	if _rng.randf() < 0.03:
		_box(p + _jit(0.4) + Vector3(0, 0.022, 0), Vector3(_rng.randf_range(0.8, 1.4), 0.015, _rng.randf_range(0.6, 1.0)), Color(0.88, 0.86, 0.8), _rng.randf() * 3.0, DETALHE) # farinha derramada
	if _rng.randf() < 0.05:
		for k in 3:
			_box(p + Vector3(-0.3 + k * 0.3, 0.022, 0), Vector3(0.06, 0.015, 1.2), Color(0.25, 0.16, 0.09), 0.5, DETALHE) # arranhões no piso
	if _rng.randf() < 0.025:
		_ooze(p + _jit(0.3), 0.7)
	if walls.size() == 2 and (walls[0] as Vector2i).x != (walls[1] as Vector2i).x:
		# canto: teia de aranha no alto
		var cd := Vector3((walls[0] as Vector2i).x + (walls[1] as Vector2i).x, 0, (walls[0] as Vector2i).y + (walls[1] as Vector2i).y)
		_boxb(p + cd * 0.75 + Vector3(0, 2.25, 0), Basis(Vector3.UP, atan2(cd.x, cd.z) + PI / 4.0) * Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3(0.9, 0.02, 0.9)), Color(0.85, 0.85, 0.85), DETALHE)
	if busy:
		return
	if _rascunho and walls.size() > 0 and _rng.randf() < 0.12:
		_tela_encostada(p, walls[0])
		return
	var r := _rng.randf()
	if walls.size() > 0 and r < 0.1:
		# armário encostado na parede, porta arrancada, prateleiras vazias
		var d: Vector2i = walls[0]
		var back := Vector3(d.x, 0, d.y) * 0.62
		var wide := Vector3(0.45, 1.9, 1.5) if d.x != 0 else Vector3(1.5, 1.9, 0.45)
		_box(p + back + Vector3(0, 0.95, 0), wide, wood)
		_solido(p + back + Vector3(0, 0.95, 0), wide)
		_box(p + back - Vector3(d.x, 0, d.y) * 0.23 + Vector3(0, 0.95, 0), wide * Vector3(0.1 if d.x != 0 else 0.85, 0.88, 0.1 if d.x == 0 else 0.85), Color(0.12, 0.08, 0.05), 0.0, DETALHE)
		for k in 2:
			_box(p + back - Vector3(d.x, 0, d.y) * 0.18 + Vector3(0, 0.6 + k * 0.6, 0), wide * Vector3(0.75 if d.x != 0 else 0.85, 0, 0.75 if d.x == 0 else 0.85) + Vector3(0, 0.05, 0), wood.lightened(0.1), 0.0, DETALHE)
		_box(p - Vector3(d.x, 0, d.y) * 0.4 + _jit(0.2) + Vector3(0, 0.05, 0), Vector3(0.8, 0.06, 1.4), wood.darkened(0.1), _rng.randf() * 3.0) # porta caída
	elif walls.size() > 0 and r < 0.17:
		# mesa mordida (falta um canto) com pratos vazios
		_box(p + Vector3(0.1, 0.75, 0), Vector3(1.0, 0.08, 0.8), wood, 0.0)
		if walls.size() == 1:
			_solido(p + Vector3(0.1, 0.4, 0), Vector3(1.0, 0.8, 0.8))
		_box(p + Vector3(-0.52, 0.75, 0.2), Vector3(0.12, 0.08, 0.35), wood.lightened(0.25), 0.0, DETALHE) # borda mordida
		for k in 4:
			_box(p + Vector3(-0.3 + 0.8 * (k % 2), 0.37, -0.3 + 0.6 * (k / 2)), Vector3(0.08, 0.74, 0.08), wood.darkened(0.15))
		for k in _rng.randi_range(1, 3):
			_box(p + Vector3(_rng.randf_range(-0.2, 0.4), 0.81, _rng.randf_range(-0.25, 0.25)), Vector3(0.28, 0.03, 0.28), Color(0.92, 0.92, 0.88), 0.0, DETALHE)
		_scraps(p + Vector3(0.25, 0.8, 0.1))
	elif r < 0.24:
		# cadeira tombada
		_boxb(p + _jit(0.3) + Vector3(0, 0.25, 0), _tilt(_rng.randf() * 3.0, 1.2, Vector3(0.5, 0.5, 0.08)), wood)
		_box(p + _jit(0.3) + Vector3(0, 0.12, 0), Vector3(0.5, 0.06, 0.5), wood.darkened(0.1), _rng.randf())
	elif r < 0.31:
		for k in _rng.randi_range(3, 6):
			_box(p + _jit(0.7) + Vector3(0, 0.03, 0), Vector3(0.18, 0.05, 0.12), Color(0.7, 0.45, 0.3), _rng.randf() * 3.0, DETALHE) # cacos de pote
		if _rng.randf() < 0.5:
			_boxb(p + _jit(0.4) + Vector3(0, 0.22, 0), _tilt(_rng.randf() * 3.0, PI / 2.0, Vector3(0.45, 0.55, 0.45)), Color(0.72, 0.48, 0.32)) # pote caído
	elif walls.size() > 0 and r < 0.35:
		# cama revirada, colchão rasgado com palha
		var d: Vector2i = walls[0]
		_boxb(p + Vector3(d.x, 0, d.y) * 0.3 + Vector3(0, 0.3, 0), _tilt(0.0 if d.x != 0 else PI / 2.0, 0.0, Vector3(1.0, 0.4, 1.8), 0.25), Color(0.75, 0.7, 0.6))
		if walls.size() == 1:
			_solido(p + Vector3(d.x, 0, d.y) * 0.3 + Vector3(0, 0.3, 0), Vector3(1.0, 0.5, 1.8), 0.0 if d.x != 0 else PI / 2.0)
		for k in 4:
			_box(p + _jit(0.8) + Vector3(0, 0.02, 0), Vector3(0.35, 0.02, 0.05), Color(0.85, 0.72, 0.35), _rng.randf() * 3.0, DETALHE)
	elif walls.size() == 0 and r < 0.4:
		var rug: Color = [Color(0.6, 0.2, 0.18), Color(0.25, 0.35, 0.55), Color(0.55, 0.45, 0.2)][(x + y) % 3]
		_box(p + Vector3(0, 0.02, 0), Vector3(1.6, 0.015, 1.1), rug, _rng.randf_range(-0.2, 0.2), DETALHE)
		_box(p + Vector3(0, 0.025, 0), Vector3(1.2, 0.015, 0.7), rug.lightened(0.2), 0.0, DETALHE)
		_box(p + Vector3(0.4, 0.03, 0.3), Vector3(0.5, 0.015, 0.4), Color(0.3, 0.2, 0.12), 0.4, DETALHE) # rasgão
	elif r < 0.45:
		# barril de comida arrombado e vazio
		var bj := _jit(0.3)
		_box(p + bj + Vector3(0, 0.45, 0), Vector3(0.8, 0.9, 0.8), _vary(Color(0.46, 0.3, 0.17)), PI / 4.0)
		if walls.size() <= 1:
			_solido(p + bj + Vector3(0, 0.45, 0), Vector3(0.8, 0.9, 0.8), PI / 4.0)
		_box(p + Vector3(0, 0.92, 0), Vector3(0.55, 0.02, 0.55), Color(0.12, 0.08, 0.05), PI / 4.0, DETALHE)

# ---------- Rastro do Clone do Devorador ----------
# O chefe final passou pela ilha comendo tudo: mordidas gigantes, arranhões, pegadas enormes e gosma roxa.

const GOSMA := Color(0.5, 0.16, 0.66)

## Quanto o Clone marcou esta área (mais perto do Grande Celeiro, onde ele se esconde).
func _clone(x: int, y: int) -> float:
	match area_of(x, y):
		"Grande Celeiro": return 1.0
		"Armazéns e celeiros": return 0.6
		"Mercado central": return 0.45
		"Campos da colheita": return 0.35
		_: return 0.25

## Poça de gosma roxa (brilha um pouco: cor viva com miolo mais claro).
func _ooze(p: Vector3, s := 1.0) -> void:
	if _rascunho:
		_respingo(p, s)
		return
	var r := _rng.randf() * 3.0
	_box(p + Vector3(0, 0.012, 0), Vector3(1.2, 0.02, 0.9) * Vector3(s, 1, s), GOSMA.darkened(0.25), r, DETALHE)
	_box(p + Vector3(0, 0.02, 0), Vector3(0.75, 0.02, 0.5) * Vector3(s, 1, s), GOSMA, r + 0.3, DETALHE)
	_box(p + Vector3(0.15, 0.028, 0.05), Vector3(0.25, 0.02, 0.18) * Vector3(s, 1, s), Color(0.85, 0.5, 0.95), r, DETALHE)
	for k in _rng.randi_range(1, 3):
		_box(p + _jit(0.9 * s) + Vector3(0, 0.015, 0), Vector3(0.18, 0.02, 0.15), GOSMA.darkened(0.1), _rng.randf(), DETALHE) # respingos

## Pegada enorme de três dedos afundada no chão.
func _footprint(p: Vector3, rot: float, ground: Color) -> void:
	var dark := ground.darkened(0.35)
	var fwd := Vector3(sin(rot), 0, cos(rot))
	var side := Vector3(fwd.z, 0, -fwd.x)
	_box(p + Vector3(0, 0.01, 0), Vector3(0.8, 0.02, 1.0), dark, rot, DETALHE)
	for k in 3:
		_box(p + fwd * 0.75 + side * (k - 1) * 0.32 + Vector3(0, 0.01, 0), Vector3(0.22, 0.02, 0.4), dark, rot + (k - 1) * 0.25, DETALHE)

## Três arranhões diagonais numa face de parede.
func _claws(face: Vector3, d: Vector2i, h: float) -> void:
	for k in 3:
		var along := Vector3(d.y, 0, d.x) * (k - 1) * 0.22
		var size := Vector3(0.03, 0.9, 0.08) if d.x != 0 else Vector3(0.08, 0.9, 0.03)
		var b := Basis(Vector3(d.x, 0, d.y), 0.5) * Basis.from_scale(size)
		_boxb(face + along + Vector3(0, h, 0), b, Color(0.16, 0.1, 0.07), DETALHE)

# ---------- Água ----------

## Espuma onde o mar bate na areia ou na pedra.
func _foam(p: Vector3, x: int, y: int) -> void:
	for d in DIRS:
		var n := _at(x + d.x, y + d.y)
		if n == "~" or n == "_" or n == "+":
			continue
		var e := Vector3(d.x, 0, d.y) * (CELL / 2.0 - 0.25)
		var along := Vector3(d.y, 0, d.x)
		_box(Vector3(p.x, -0.28, p.z) + e, Vector3(0.5 if d.x != 0 else CELL, 0.05, CELL if d.x != 0 else 0.5), Color(0.88, 0.94, 0.96), 0.0, DETALHE, 0.05)
		if _rng.randf() < 0.6:
			_box(Vector3(p.x, -0.29, p.z) + e * 0.4 + along * _rng.randf_range(-0.6, 0.6), Vector3(0.5, 0.04, 0.3) if d.y != 0 else Vector3(0.3, 0.04, 0.5), Color(0.7, 0.86, 0.9), 0.0, DETALHE, 0.06)

## Lago e riachos: juncos na beira e vitórias-régias no meio.
func _lake(p: Vector3, x: int, y: int) -> void:
	# cachoeira: a água da vizinha está mais baixa → cortina de água caindo + espuma lá embaixo
	var hh0: float = world.cell_h(x, y)
	for d in DIRS:
		if _at(x + d.x, y + d.y) != "~":
			continue
		var nh: float = world.cell_h(x + d.x, y + d.y)
		if hh0 - nh < 0.4:
			continue
		var drop := hh0 - nh
		var mid := Vector3(p.x + d.x * CELL * 0.5, (hh0 + nh) / 2.0 - 0.3, p.z + d.y * CELL * 0.5)
		var sz := Vector3(CELL, drop, 0.3) if d.x == 0 else Vector3(0.3, drop, CELL)
		_box(mid, sz, Color(0.78, 0.9, 0.97), 0.0, DETALHE)
		for k in 3: # filetes mais claros na cortina
			var off := (k - 1) * CELL * 0.3
			var fp := mid + (Vector3(off, 0, -d.y * 0.18) if d.x == 0 else Vector3(-d.x * 0.18, 0, off))
			_box(fp, Vector3(0.18, drop * 0.95, 0.08) if d.x == 0 else Vector3(0.08, drop * 0.95, 0.18), Color(0.95, 0.98, 1.0), 0.0, DETALHE)
		for k in 4: # espuma no pé da queda
			var fo := Vector3(p.x + d.x * CELL * 0.9, nh - 0.27, p.z + d.y * CELL * 0.9) + _jit(0.7)
			_box(fo, Vector3(0.55, 0.12, 0.55), Color(0.93, 0.97, 1.0), _rng.randf() * 3.0, DETALHE)
	var edge := false
	for d in DIRS:
		if _at(x + d.x, y + d.y) != "~":
			edge = true
	var top: float = world.cell_h(x, y) - 0.29
	if edge and _rng.randf() < 0.6:
		for k in _rng.randi_range(2, 5):
			var at: Vector3 = Vector3(p.x, top, p.z) + _jit(0.8)
			var hh := _rng.randf_range(0.7, 1.3)
			_box(at + Vector3(0, hh / 2.0, 0), Vector3(0.06, hh, 0.06), _vary(Color(0.35, 0.5, 0.22), 0.1), 0.0, DETALHE, 0.15)
			if _rng.randf() < 0.5:
				_box(at + Vector3(0, hh - 0.1, 0), Vector3(0.1, 0.22, 0.1), Color(0.4, 0.26, 0.14), 0.0, DETALHE, 0.15) # taboa
	elif not edge and _rng.randf() < 0.2:
		for k in _rng.randi_range(1, 3):
			var at: Vector3 = Vector3(p.x, top + 0.02, p.z) + _jit(0.7)
			_box(at, Vector3(0.5, 0.02, 0.5), _vary(Color(0.25, 0.5, 0.22), 0.1), _rng.randf() * 3.0, DETALHE, 0.02)
			if _rng.randf() < 0.3:
				_box(at + Vector3(0, 0.06, 0), Vector3(0.16, 0.1, 0.16), Color(0.95, 0.7, 0.8), 0.0, DETALHE, 0.02)

## Mar em volta da ilha: rochedos com espuma, destroços de barcos e barris boiando.
func _sea_decor() -> void:
	var w := map_w() * CELL
	var hgt := rows.size() * CELL
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in 46:
		var side := rng.randi() % 4
		var t := rng.randf()
		var dist := rng.randf_range(6.0, 40.0)
		var at: Vector3
		match side:
			0: at = Vector3(t * w, 0, -dist)
			1: at = Vector3(t * w, 0, hgt + dist)
			2: at = Vector3(-dist, 0, t * hgt)
			_: at = Vector3(w + dist, 0, t * hgt)
		var s := rng.randf_range(1.2, 4.0)
		var hh := rng.randf_range(0.8, 3.2) * (s / 3.0 + 0.4)
		var col := PEDRA.darkened(rng.randf_range(0.0, 0.2))
		_box(at + Vector3(0, hh / 2.0 - 0.5, 0), Vector3(s, hh, s * rng.randf_range(0.7, 1.2)), col, rng.randf() * 3.0)
		if rng.randf() < 0.6:
			_box(at + Vector3(s * 0.3, hh * 0.35 - 0.5, -s * 0.2), Vector3(s * 0.6, hh * 0.7, s * 0.5), col.lightened(0.06), rng.randf() * 3.0)
		if rng.randf() < 0.5:
			_box(at + Vector3(0, hh - 0.48, 0), Vector3(s * 0.7, 0.05, s * 0.6), Color(0.92, 0.92, 0.9), rng.randf(), DETALHE) # gaivotas fazem ninho
		_box(at + Vector3(0, -0.29, 0), Vector3(s + 0.8, 0.04, s + 0.8), Color(0.82, 0.92, 0.95), rng.randf() * 3.0, DETALHE, 0.05)
	# barcos naufragados
	for i in 4:
		var at: Vector3 = Vector3(rng.randf_range(0.15, 0.85) * w, 0, hgt + rng.randf_range(8.0, 25.0)) if i < 2 else Vector3(-rng.randf_range(8.0, 20.0), 0, rng.randf_range(0.2, 0.8) * hgt)
		var rot := rng.randf() * TAU
		var hull := Color(0.38, 0.26, 0.17)
		_boxb(at + Vector3(0, -0.1, 0), _tilt(rot, 0.0, Vector3(1.8, 0.8, 4.2), 0.5), hull)
		_boxb(at + Vector3(0, 0.9, 0), _tilt(rot, 0.25, Vector3(0.18, 2.4, 0.18)), hull.darkened(0.2)) # mastro torto
		_box(at + Vector3(0, -0.29, 0), Vector3(3.0, 0.04, 5.0), Color(0.8, 0.9, 0.94), rot, DETALHE, 0.05)
	for i in 8:
		var at: Vector3 = Vector3(rng.randf_range(-15.0, w + 15.0), 0, rng.randf_range(-12.0, -4.0) if i % 2 else hgt + rng.randf_range(4.0, 14.0))
		_boxb(at + Vector3(0, -0.2, 0), _tilt(rng.randf() * 3.0, PI / 2.0, Vector3(0.8, 1.0, 0.8)), Color(0.45, 0.3, 0.17), SOLIDO, 0.05) # barril boiando

# ---------- Objetos ----------

## Caixotes, barris, barcos, barracas, feno, redes, armadilhas e sacos (depende da área).
func _prop(p: Vector3, x: int, y: int) -> void:
	var area := area_of(x, y)
	var under := _floor_under(x, y, "X")
	if _rascunho and _prop_rascunho(p, x, y, area, under):
		return
	match area:
		"Mercado central":
			if under == "-":
				_stall(p, x, y)
				return
		"Campos da colheita", "Grande Celeiro":
			if under == "." or under == ":" or under == "=":
				_box(p + Vector3(0, 0.55, 0), Vector3(1.7, 1.1, 1.3), _vary(Color(0.8, 0.66, 0.3)), _rng.randf() * 0.4) # feno
				_box(p + Vector3(0, 0.55, 0), Vector3(1.72, 0.1, 1.32), Color(0.6, 0.45, 0.2), 0.0, DETALHE)
				if _rng.randf() < 0.5:
					for k in 4:
						_box(p + _jit(0.95) + Vector3(0, 0.02, 0), Vector3(0.4, 0.02, 0.05), Color(0.85, 0.72, 0.35), _rng.randf() * 3.0, DETALHE) # palha solta
				return
		"Vila dos pescadores":
			if under == ",":
				_boat(p)
				return
		"Porto abandonado":
			var r := _rng.randf()
			if r < 0.2:
				# armadilha de lagosta
				var c := Color(0.5, 0.36, 0.22)
				_box(p + Vector3(0, 0.4, 0), Vector3(1.2, 0.8, 0.8), Color(0.18, 0.16, 0.14), _rng.randf() * 0.5)
				for k in 3:
					_box(p + Vector3(-0.5 + k * 0.5, 0.4, 0), Vector3(0.06, 0.84, 0.84), c, 0.0, DETALHE)
				return
			elif r < 0.35:
				# rede de pesca jogada por cima de caixotes
				var col := _vary(Color(0.6, 0.55, 0.42))
				_box(p + Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 1.3), _vary(Color(0.6, 0.45, 0.26)), _rng.randf() * 0.3)
				_box(p + Vector3(0, 0.92, 0), Vector3(1.5, 0.06, 1.5), col, _rng.randf() * 0.3)
				_box(p + Vector3(0.7, 0.5, 0), Vector3(0.06, 0.8, 1.4), col.darkened(0.1), 0.0, DETALHE)
				_box(p + Vector3(0.3, 0.97, 0.2), Vector3(0.22, 0.12, 0.22), Color(0.9, 0.3, 0.2), 0.0, DETALHE) # boia
				return
	if _rng.randf() < 0.35:
		# barril (às vezes arrombado)
		var bc := _vary(Color(0.46, 0.3, 0.17))
		_box(p + Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9), bc, PI / 4.0)
		_box(p + Vector3(0, 0.8, 0), Vector3(0.95, 0.08, 0.95), Color(0.3, 0.3, 0.32), PI / 4.0, DETALHE)
		_box(p + Vector3(0, 0.25, 0), Vector3(0.95, 0.08, 0.95), Color(0.3, 0.3, 0.32), PI / 4.0, DETALHE)
		if _rng.randf() < 0.4:
			_box(p + Vector3(0, 1.01, 0), Vector3(0.6, 0.02, 0.6), Color(0.15, 0.1, 0.06), PI / 4.0, DETALHE) # vazio por dentro
			_box(p + _jit(0.9) + Vector3(0, 0.05, 0), Vector3(0.7, 0.06, 0.25), bc.darkened(0.1), _rng.randf() * 3.0, DETALHE) # tampa no chão
	elif _rng.randf() < 0.3:
		# sacos (alguns rasgados, com grão espalhado)
		for k in 3:
			_box(p + Vector3(_rng.randf_range(-0.5, 0.5), 0.3 + k * 0.15, _rng.randf_range(-0.5, 0.5)), Vector3(0.8, 0.5, 0.6), _vary(Color(0.78, 0.7, 0.52)), _rng.randf())
		if _rng.randf() < 0.5:
			_box(p + _jit(0.8) + Vector3(0, 0.02, 0), Vector3(0.7, 0.03, 0.5), Color(0.9, 0.85, 0.6), _rng.randf() * 3.0, DETALHE)
	else:
		# caixotes empilhados (às vezes quebrados)
		var col := _vary(Color(0.6, 0.45, 0.26))
		_box(p + Vector3(0, 0.5, 0), Vector3(1.4, 1.0, 1.4), col, _rng.randf() * 0.3)
		_box(p + Vector3(0, 0.5, 0), Vector3(1.42, 0.08, 1.42), col.darkened(0.2), 0.0, DETALHE)
		if _rng.randf() < 0.5:
			_box(p + Vector3(0.1, 1.35, -0.1), Vector3(1.0, 0.7, 1.0), col.lightened(0.06), _rng.randf())
		elif _rng.randf() < 0.5:
			for k in 3:
				_box(p + _jit(0.95) + Vector3(0, 0.04, 0), Vector3(0.9, 0.05, 0.16), col.darkened(0.05), _rng.randf() * 3.0, DETALHE) # tábuas soltas

func _stall(p: Vector3, x: int, y: int) -> void:
	var cloth: Color = [Color(0.75, 0.25, 0.2), Color(0.85, 0.65, 0.2), Color(0.25, 0.45, 0.65), Color(0.35, 0.6, 0.3)][(x / 4 + y) % 4]
	_box(p + Vector3(0, 0.45, 0), Vector3(CELL, 0.9, 1.2), Color(0.5, 0.35, 0.2))
	_box(p + Vector3(0, 2.0, 0), Vector3(CELL + 0.1, 0.12, 1.8), cloth)
	if (x + y) % 2 == 0:
		_box(p + Vector3(0, 2.065, 0), Vector3(CELL * 0.5, 0.02, 1.8), cloth.lightened(0.35), 0.0, DETALHE) # listras do toldo
	_box(p + Vector3(0, 1.9, 0.92), Vector3(CELL + 0.1, 0.2, 0.04), cloth.darkened(0.15), 0.0, DETALHE, 0.03) # franja
	for dx in [-0.9, 0.9]:
		_box(p + Vector3(dx, 1.0, 0.7), Vector3(0.1, 2.0, 0.1), Color(0.4, 0.28, 0.16))
	# mercadoria que sobrou (pouca: a feira foi saqueada)
	for k in _rng.randi_range(0, 3):
		_box(p + Vector3(_rng.randf_range(-0.7, 0.7), 0.97, _rng.randf_range(-0.35, 0.35)), Vector3(0.3, 0.15, 0.3),
			[Color(0.85, 0.2, 0.2), Color(0.95, 0.75, 0.3), Color(0.5, 0.75, 0.3), Color(0.9, 0.85, 0.7)][_rng.randi() % 4], _rng.randf(), DETALHE)
	if _rng.randf() < 0.5:
		_box(p + Vector3(_rng.randf_range(-0.6, 0.6), 0.25, 0.85), Vector3(0.5, 0.5, 0.4), Color(0.62, 0.5, 0.3), _rng.randf()) # cesto

func _boat(p: Vector3) -> void:
	var rot := _rng.randf_range(-0.4, 0.4)
	var hull := _vary(Color(0.45, 0.3, 0.2))
	_box(p + Vector3(0, 0.35, 0), Vector3(1.4, 0.7, 2.8), hull, rot)
	_box(p + Vector3(0, 0.72, 0), Vector3(1.5, 0.08, 2.9), [Color(0.75, 0.3, 0.25), Color(0.3, 0.5, 0.7), Color(0.9, 0.9, 0.85)][_rng.randi() % 3], rot)
	_box(p + Vector3(0, 0.72, 0), Vector3(1.2, 0.04, 0.2), hull.darkened(0.2), rot, DETALHE) # banco
	_box(p + Vector3(0, 0.71, 0), Vector3(1.1, 0.02, 2.4), Color(0.2, 0.14, 0.1), rot, DETALHE) # fundo escuro
	if _rng.randf() < 0.6:
		_box(p + Vector3(0.5, 0.78, 0.3), Vector3(0.08, 0.06, 1.8), Color(0.6, 0.45, 0.25), rot + 0.3, DETALHE) # remo

# ---------- Vida: gaivotas e borboletas ----------

class Vida extends Node3D:
	var _gulls: Array = [] # [{node, wings, center, r, speed, ang, y}]
	var _bugs: Array = [] # [{node, wings, base, phase}]
	var _t := 0.0

	func setup(t: Node3D) -> void:
		var w: float = t.map_w() * t.CELL
		var hgt: float = t.rows.size() * t.CELL
		var rng := RandomNumberGenerator.new()
		rng.seed = 31
		var white := _mat(Color(0.95, 0.95, 0.93))
		var grey := _mat(Color(0.6, 0.62, 0.65))
		for i in 9:
			var g := Node3D.new()
			add_child(g)
			_part(g, Vector3(0.22, 0.18, 0.55), Vector3.ZERO, white)
			_part(g, Vector3(0.08, 0.06, 0.14), Vector3(0, 0, -0.33), _mat(Color(0.95, 0.7, 0.2)))
			var wings: Array = []
			for s in [-1, 1]:
				var pivot := Node3D.new()
				g.add_child(pivot)
				_part(pivot, Vector3(0.7, 0.04, 0.28), Vector3(0.36 * s, 0, 0), grey)
				wings.append(pivot)
			var center := Vector3(rng.randf_range(0.0, 0.45) * w, 0, rng.randf_range(0.65, 1.05) * hgt) if i < 6 else Vector3(rng.randf_range(0.6, 1.0) * w, 0, rng.randf_range(0.0, 1.0) * hgt)
			_gulls.append({"node": g, "wings": wings, "center": center, "r": rng.randf_range(8.0, 22.0),
				"speed": rng.randf_range(0.12, 0.25) * (1 if rng.randf() < 0.5 else -1), "ang": rng.randf() * TAU, "y": rng.randf_range(9.0, 14.0)})
		# borboletas nos campos e jardins (áreas com flores)
		var spots: Array = []
		for y in range(0, t.rows.size(), 3):
			for x in range(0, t.rows[y].length(), 3):
				if t.rows[y][x] == "." and t._nz(x * 0.45 + 100, y * 0.45) > 0.7:
					spots.append(Vector2i(x, y))
		var cols := [Color(0.95, 0.85, 0.25), Color(0.95, 0.95, 0.95), Color(0.9, 0.5, 0.2), Color(0.55, 0.65, 0.95)]
		for i in mini(28, spots.size()):
			var c: Vector2i = spots[(i * 7919) % spots.size()]
			var b := Node3D.new()
			add_child(b)
			var m := _mat(cols[i % cols.size()])
			var wings: Array = []
			for s in [-1, 1]:
				var pivot := Node3D.new()
				b.add_child(pivot)
				_part(pivot, Vector3(0.16, 0.02, 0.2), Vector3(0.09 * s, 0, 0), m)
				wings.append(pivot)
			var base := Vector3(c.x * t.CELL + 1.0, t.world.cell_h(c.x, c.y) + 0.7, c.y * t.CELL + 1.0)
			_bugs.append({"node": b, "wings": wings, "base": base, "phase": rng.randf() * TAU})

	func _mat(c: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		return m

	func _part(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m
		mi.position = pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

	func _process(delta: float) -> void:
		_t += delta
		for g in _gulls:
			g["ang"] = float(g["ang"]) + float(g["speed"]) * delta
			var a: float = g["ang"]
			var n: Node3D = g["node"]
			var c: Vector3 = g["center"]
			n.position = c + Vector3(cos(a), 0, sin(a)) * float(g["r"]) + Vector3(0, float(g["y"]) + sin(_t * 0.7 + a) * 0.6, 0)
			n.rotation.y = -a + (PI if float(g["speed"]) > 0 else 0.0)
			n.rotation.z = 0.25 * sign(float(g["speed"]))
			var flap := sin(_t * 7.0 + a * 5.0) * 0.5 if fmod(_t + a, 4.0) < 1.2 else 0.08 # bate as asas e plana
			(g["wings"][0] as Node3D).rotation.z = flap
			(g["wings"][1] as Node3D).rotation.z = -flap
		for b in _bugs:
			var ph: float = b["phase"]
			var n: Node3D = b["node"]
			var base: Vector3 = b["base"]
			n.position = base + Vector3(sin(_t * 0.6 + ph) * 1.6, sin(_t * 2.3 + ph) * 0.25, cos(_t * 0.45 + ph * 1.3) * 1.6)
			n.rotation.y = _t * 0.6 + ph
			var f := sin(_t * 18.0 + ph) * 0.9
			(b["wings"][0] as Node3D).rotation.z = f
			(b["wings"][1] as Node3D).rotation.z = -f

# ---------- Ilha do Rascunho: desbotado, respingos, lápis, cavaletes, molduras, prensas ----------

## Cor desbotada: quase cinza (fica um fio da cor original) e um pouco lavada.
func _desbotar(c: Color) -> Color:
	var l := c.r * 0.3 + c.g * 0.55 + c.b * 0.15
	return c.lerp(Color(l, l, l * 1.03), 0.84).lerp(Color(0.74, 0.73, 0.72), 0.1)

func _casa_viva(x: int, y: int) -> bool:
	for h in casas:
		if h.get("viva", false):
			var r: Array = h["rect"]
			if x >= int(r[0]) and x <= int(r[2]) and y >= int(r[1]) and y <= int(r[3]):
				return true
	return false

func _local(p: Vector3, b: Basis, v: Vector3) -> Vector3:
	return p + b * v

## Respingo de tinta: mancha com gotas em volta (a cor que sobrou na ilha).
func _respingo(p: Vector3, s := 1.0) -> void:
	_viva = true
	var c: Color = _pick(TINTAS)
	var r := _rng.randf() * 3.0
	_box(p + Vector3(0, 0.01, 0), Vector3(1.0, 0.02, 0.75) * Vector3(s, 1, s), c, r, DETALHE)
	_box(p + Vector3(0, 0.012, 0), Vector3(0.6, 0.02, 1.0) * Vector3(s, 1, s), c.darkened(0.08), r + 0.7, DETALHE)
	for k in _rng.randi_range(2, 5):
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(0.6, 1.0) * s
		var g := _rng.randf_range(0.1, 0.22) * s
		_box(p + Vector3(cos(a) * d, 0.012, sin(a) * d), Vector3(g, 0.02, g), c, a, DETALHE)
	_viva = false

## Papel amassado, folha de rascunho, toco de lápis ou tubo de tinta espremido.
func _papel(at: Vector3) -> void:
	match _rng.randi() % 4:
		0:
			_box(at + Vector3(0, 0.012, 0), Vector3(0.42, 0.015, 0.3), Color(0.93, 0.92, 0.88), _rng.randf() * 3.0, DETALHE)
			_box(at + Vector3(0.02, 0.014, 0), Vector3(0.3, 0.015, 0.02), Color(0.4, 0.4, 0.42), _rng.randf() * 3.0, DETALHE) # rabisco
		1:
			_box(at + Vector3(0, 0.09, 0), Vector3(0.18, 0.18, 0.18), Color(0.9, 0.89, 0.85), _rng.randf() * 3.0, DETALHE) # bolinha de papel
		2:
			var rot := _rng.randf() * 3.0
			_viva = _rng.randf() < 0.5
			_box(at + Vector3(0, 0.05, 0), Vector3(0.6, 0.09, 0.09), _pick(TINTAS), rot, DETALHE)
			_viva = false
			_box(at + Vector3(cos(rot) * 0.35, 0.05, -sin(rot) * 0.35), Vector3(0.1, 0.07, 0.07), Color(0.85, 0.7, 0.5), rot, DETALHE)
		3:
			_box(at + Vector3(0, 0.05, 0), Vector3(0.35, 0.08, 0.14), Color(0.78, 0.78, 0.8), _rng.randf() * 3.0, DETALHE) # tubo
			_respingo(at + Vector3(0.2, 0, 0), 0.3)

## Lápis gigante plantado de ponta pra cima (as "árvores" do Bosque dos Lápis).
func _lapis(at: Vector3) -> void:
	var yaw := _rng.randf() * TAU
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _rng.randf_range(-0.1, 0.1)) * Basis(Vector3.FORWARD, _rng.randf_range(-0.1, 0.1))
	var h := _rng.randf_range(3.0, 5.8)
	var w := _rng.randf_range(0.7, 0.95)
	var c: Color = _pick(TINTAS)
	_viva = _rng.randf() < 0.35
	_boxb(_local(at, b, Vector3(0, h / 2.0, 0)), b * Basis.from_scale(Vector3(w, h, w)), c)
	_boxb(_local(at, b, Vector3(0, h / 2.0, 0)), b * Basis(Vector3.UP, PI / 4.0) * Basis.from_scale(Vector3(w * 0.86, h - 0.04, w * 0.86)), c.darkened(0.14))
	var viva := _viva
	_viva = false
	_boxb(_local(at, b, Vector3(0, h + 0.22, 0)), b * Basis.from_scale(Vector3(w * 0.74, 0.44, w * 0.74)), Color(0.86, 0.72, 0.52)) # madeira apontada
	_boxb(_local(at, b, Vector3(0, h + 0.58, 0)), b * Basis(Vector3.UP, PI / 4.0) * Basis.from_scale(Vector3(w * 0.46, 0.36, w * 0.46)), Color(0.8, 0.66, 0.46))
	_viva = viva
	_boxb(_local(at, b, Vector3(0, h + 0.86, 0)), b * Basis.from_scale(Vector3(w * 0.22, 0.26, w * 0.22)), c.darkened(0.5) if viva else Color(0.16, 0.16, 0.18)) # grafite
	_boxb(_local(at, b, Vector3(0, 0.25, 0)), b * Basis.from_scale(Vector3(w + 0.06, 0.18, w + 0.06)), Color(0.7, 0.7, 0.72)) # anel de metal
	# raspas em volta (curvinhas da cor do lápis)
	for k in _rng.randi_range(2, 4):
		var a := _rng.randf() * TAU
		_box(at + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.7, 1.1) + Vector3(0, 0.03, 0), Vector3(0.3, 0.05, 0.12), c if k % 2 == 0 else Color(0.86, 0.72, 0.52), a, DETALHE)
	_viva = false

## Quadro emoldurado em pé (moldura + tela), virado pra "rot". Às vezes a pintura ainda tem uma mancha de cor.
func _quadro(center: Vector3, rot: float, w: float, h: float, moldura: Color, tilt := 0.0) -> void:
	var b := Basis(Vector3.UP, rot) * Basis(Vector3.RIGHT, tilt)
	_boxb(center, b * Basis.from_scale(Vector3(w, h, 0.05)), Color(0.88, 0.87, 0.84)) # tela
	var f := 0.09
	_boxb(_local(center, b, Vector3(0, h / 2.0, 0)), b * Basis.from_scale(Vector3(w + f * 2.0, f, 0.1)), moldura)
	_boxb(_local(center, b, Vector3(0, -h / 2.0, 0)), b * Basis.from_scale(Vector3(w + f * 2.0, f, 0.1)), moldura)
	_boxb(_local(center, b, Vector3(w / 2.0, 0, 0)), b * Basis.from_scale(Vector3(f, h, 0.1)), moldura)
	_boxb(_local(center, b, Vector3(-w / 2.0, 0, 0)), b * Basis.from_scale(Vector3(f, h, 0.1)), moldura)
	var blot := _rng.randf()
	_viva = blot < 0.4
	for side in [-1.0, 1.0]:
		_boxb(_local(center, b, Vector3(_rng.randf_range(-0.2, 0.2) * w, _rng.randf_range(-0.2, 0.2) * h, side * 0.035)),
			b * Basis.from_scale(Vector3(w * 0.45, h * 0.35, 0.01)), _pick(TINTAS) if _viva else Color(0.55, 0.55, 0.57))
	_viva = false

## Cavalete de pintor com uma tela.
func _cavalete(p: Vector3) -> void:
	var rot := _rng.randf() * TAU
	var b := Basis(Vector3.UP, rot)
	var wood := _vary(Color(0.55, 0.4, 0.25))
	for sx in [-0.45, 0.45]:
		_boxb(_local(p, b, Vector3(sx, 0.85, -0.12)), b * Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3(0.08, 1.75, 0.08)), wood)
	_boxb(_local(p, b, Vector3(0, 0.75, 0.38)), b * Basis(Vector3.RIGHT, 0.45) * Basis.from_scale(Vector3(0.08, 1.6, 0.08)), wood)
	_boxb(_local(p, b, Vector3(0, 0.62, -0.2)), b * Basis.from_scale(Vector3(1.1, 0.07, 0.16)), wood.darkened(0.1)) # aparador
	_quadro(_local(p, b, Vector3(0, 1.15, -0.24)), rot, 1.0, 0.8, wood.darkened(0.15), -0.12)
	if _rng.randf() < 0.5:
		_respingo(p + _jit(0.6), 0.45)

## Latas de tinta empilhadas, com tinta escorrendo.
func _latas(p: Vector3) -> void:
	for k in _rng.randi_range(2, 4):
		var at: Vector3 = p + _jit(0.5)
		var hh := _rng.randf_range(0.5, 0.7)
		var yb := 0.0 if k < 3 else 0.62
		var lata := _vary(Color(0.7, 0.7, 0.72), 0.08)
		_box(at + Vector3(0, yb + hh / 2.0, 0), Vector3(0.55, hh, 0.55), lata)
		_box(at + Vector3(0, yb + hh / 2.0, 0), Vector3(0.48, hh - 0.02, 0.48), lata.darkened(0.06), PI / 4.0)
		_box(at + Vector3(0, yb + hh + 0.01, 0), Vector3(0.5, 0.03, 0.5), Color(0.5, 0.5, 0.52), 0.0, DETALHE)
		if _rng.randf() < 0.55:
			_viva = true
			var c: Color = _pick(TINTAS)
			_box(at + Vector3(0.28, yb + hh * 0.6, 0), Vector3(0.03, hh * 0.7, 0.16), c, 0.0, DETALHE) # escorrendo
			_box(at + Vector3(0, yb + hh + 0.025, 0), Vector3(0.38, 0.02, 0.38), c, 0.0, DETALHE)
			_viva = false
	if _rng.randf() < 0.6:
		_respingo(p + _jit(0.4), 0.7)

## Prensa de gravura: base pesada, dois pilares, travessa, rosca e manivela.
func _prensa(p: Vector3) -> void:
	var rot := (PI / 2.0) * float(_rng.randi() % 2)
	var b := Basis(Vector3.UP, rot)
	var ferro := Color(0.28, 0.28, 0.3)
	_boxb(_local(p, b, Vector3(0, 0.25, 0)), b * Basis.from_scale(Vector3(1.6, 0.5, 1.1)), ferro)
	for sx in [-0.65, 0.65]:
		_boxb(_local(p, b, Vector3(sx, 1.1, 0)), b * Basis.from_scale(Vector3(0.18, 1.7, 0.3)), ferro.lightened(0.05))
	_boxb(_local(p, b, Vector3(0, 1.95, 0)), b * Basis.from_scale(Vector3(1.6, 0.26, 0.36)), ferro)
	_boxb(_local(p, b, Vector3(0, 1.45, 0)), b * Basis.from_scale(Vector3(0.12, 0.9, 0.12)), Color(0.6, 0.55, 0.4)) # rosca
	_boxb(_local(p, b, Vector3(0, 1.0, 0)), b * Basis.from_scale(Vector3(1.0, 0.12, 0.8)), ferro.lightened(0.12)) # chapa
	_boxb(_local(p, b, Vector3(0, 2.2, 0)), b * Basis.from_scale(Vector3(1.0, 0.07, 0.07)), Color(0.5, 0.35, 0.2)) # manivela
	_boxb(_local(p, b, Vector3(0, 2.2, 0)), b * Basis.from_scale(Vector3(0.07, 0.07, 1.0)), Color(0.5, 0.35, 0.2))
	_box(p + Vector3(0, 0.52, 0), Vector3(0.9, 0.02, 0.65), Color(0.93, 0.92, 0.88), rot, DETALHE) # papel
	_viva = true
	_box(p + Vector3(0.1, 0.535, 0), Vector3(0.5, 0.02, 0.35), _pick(TINTAS), rot + 0.1, DETALHE) # cópia colorida
	_viva = false

## Bloco de pedra (fonte seca, chafariz, coreto): o miolo ganha um pedestal com uma estátua apagada.
func _bloco_pedra(p: Vector3, x: int, y: int) -> void:
	var n := _near(x, y, "X")
	var pedra := _vary(Color(0.66, 0.65, 0.62), 0.04)
	_box(p + Vector3(0, 0.4, 0), Vector3(CELL, 0.8, CELL), pedra)
	_box(p + Vector3(0, 0.81, 0), Vector3(CELL - 0.3, 0.03, CELL - 0.3), Color(0.45, 0.46, 0.5), 0.0, DETALHE) # bacia seca
	if n == 8:
		_box(p + Vector3(0, 1.4, 0), Vector3(0.7, 1.2, 0.7), pedra.lightened(0.08), PI / 4.0)
		_box(p + Vector3(0, 2.2, 0), Vector3(0.5, 0.5, 0.5), pedra.lightened(0.12), _rng.randf())
		if _rng.randf() < 0.5:
			_respingo(p + Vector3(0, 0.8, 0), 0.5)

## Pedestal com quadro (galeria) ou estátua cinza.
func _pedestal(p: Vector3, quadro: bool) -> void:
	var pedra := _vary(Color(0.72, 0.71, 0.68), 0.04)
	_box(p + Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9), pedra)
	_box(p + Vector3(0, 1.02, 0), Vector3(1.05, 0.08, 1.05), pedra.darkened(0.1))
	if quadro:
		var ouro := Color(0.85, 0.66, 0.22)
		_viva = _rng.randf() < 0.5 # moldura dourada do Curador (às vezes ainda brilha)
		var keep := _viva
		_quadro(p + Vector3(0, 1.65, 0), _rng.randf_range(-0.4, 0.4) + (PI if _rng.randf() < 0.5 else 0.0), 0.95, 0.75, ouro)
		_viva = keep
		_box(p + Vector3(0, 1.1, 0), Vector3(0.12, 0.2, 0.3), ouro) # apoio
		_viva = false
	else:
		_box(p + Vector3(0, 1.5, 0), Vector3(0.45, 0.9, 0.35), pedra.lightened(0.1), _rng.randf())
		_box(p + Vector3(0, 2.15, 0), Vector3(0.36, 0.36, 0.36), pedra.lightened(0.12), _rng.randf())

## Barraca do mercado vendendo molduras (o toldo desbota; algumas molduras douradas ainda brilham).
func _barraca_molduras(p: Vector3, x: int, y: int) -> void:
	var cloth: Color = [Color(0.75, 0.25, 0.2), Color(0.85, 0.65, 0.2), Color(0.25, 0.45, 0.65), Color(0.35, 0.6, 0.3)][(x / 4 + y) % 4]
	_box(p + Vector3(0, 0.45, 0), Vector3(CELL, 0.9, 1.2), Color(0.5, 0.35, 0.2))
	_box(p + Vector3(0, 2.0, 0), Vector3(CELL + 0.1, 0.12, 1.8), cloth)
	_box(p + Vector3(0, 1.9, 0.92), Vector3(CELL + 0.1, 0.2, 0.04), cloth.darkened(0.15), 0.0, DETALHE, 0.03)
	for dx in [-0.9, 0.9]:
		_box(p + Vector3(dx, 1.0, 0.7), Vector3(0.1, 2.0, 0.1), Color(0.4, 0.28, 0.16))
	for k in _rng.randi_range(1, 2):
		var ouro: Color = [Color(0.85, 0.66, 0.22), Color(0.5, 0.33, 0.2), Color(0.2, 0.2, 0.22)][_rng.randi() % 3]
		_viva = _rng.randf() < 0.3
		var keep := _viva
		_quadro(p + Vector3(-0.45 + k * 0.7, 1.25, -0.2), _rng.randf_range(-0.2, 0.2), 0.55, 0.6, ouro, -0.15)
		_viva = keep
		_viva = false

## Moldura grande em pé no mercado (exposição).
func _moldura_em_pe(p: Vector3, x: int, y: int) -> void:
	var horiz := _at(x - 1, y) == "|" or _at(x + 1, y) == "|" or _at(x - 2, y) == "|" or _at(x + 2, y) == "|"
	var rot := 0.0 if horiz else PI / 2.0
	var b := Basis(Vector3.UP, rot)
	var wood := Color(0.4, 0.28, 0.16)
	for sx in [-0.7, 0.7]:
		_boxb(_local(p, b, Vector3(sx, 0.1, 0)), b * Basis.from_scale(Vector3(0.15, 0.2, 0.8)), wood) # pés
	_viva = _rng.randf() < 0.35
	_quadro(p + Vector3(0, 1.2, 0), rot, 1.5, 1.6, Color(0.85, 0.66, 0.22) if _viva else Color(0.3, 0.3, 0.32))
	_viva = false

## Tela encostada na parede de dentro de casa.
func _tela_encostada(p: Vector3, d: Vector2i) -> void:
	var rot := atan2(float(d.x), float(d.y))
	_quadro(p + Vector3(d.x, 0, d.y) * 0.62 + Vector3(0, 0.6, 0), rot, _rng.randf_range(0.8, 1.3), _rng.randf_range(0.9, 1.1), _vary(Color(0.5, 0.36, 0.22)), 0.2)

## Canteiro: terra e flores (quase todas cinzas; uma ou outra ainda colorida).
func _canteiro(p: Vector3, x: int, y: int) -> void:
	_box(p + Vector3(0, 0.012, 0), Vector3(CELL - 0.2, 0.02, CELL - 0.2), Color(0.3, 0.25, 0.2), 0.0, DETALHE)
	for k in _rng.randi_range(2, 4):
		_viva = _rng.randf() < 0.12
		_flower(p + _jit(0.75), _pick(TINTAS))
		_viva = false

## Piso de galpão grande / galeria do Ateliê: pingos de tinta, folhas, tubos e telas encostadas.
func _piso_atelie(p: Vector3, x: int, y: int, walls: Array, busy: bool) -> void:
	if _rng.randf() < 0.06:
		_respingo(p + _jit(0.5), _rng.randf_range(0.4, 0.8))
	if _rng.randf() < 0.05:
		_papel(p + _jit(0.7))
	if busy:
		return
	var r := _rng.randf()
	if walls.size() > 0 and r < 0.09:
		_tela_encostada(p, walls[0])
	elif walls.size() > 0 and r < 0.13:
		_latas(p + Vector3((walls[0] as Vector2i).x, 0, (walls[0] as Vector2i).y) * 0.4)

## Enfeite "X" da Ilha do Rascunho conforme a área. Devolve false pra cair nos caixotes/barris de sempre.
func _prop_rascunho(p: Vector3, x: int, y: int, area: String, under: String) -> bool:
	var n := _near(x, y, "X")
	if n >= 5 and under == "-":
		_bloco_pedra(p, x, y) # fonte, chafariz, coreto
		return true
	match area:
		"Mercado de Molduras":
			if under == "-":
				_barraca_molduras(p, x, y)
			else:
				_quadro(p + Vector3(0, 0.75, 0), _rng.randf() * TAU, 1.1, 1.2, Color(0.5, 0.36, 0.22), 0.25)
			return true
		"Bosque dos Lápis":
			if _rng.randf() < 0.6:
				_cavalete(p)
			else:
				for k in _rng.randi_range(2, 3): # tocos de lápis gigantes caídos
					var rot := _rng.randf() * TAU
					_viva = _rng.randf() < 0.5
					_box(p + _jit(0.4) + Vector3(0, 0.22 + k * 0.4, 0), Vector3(1.7, 0.42, 0.42), _pick(TINTAS), rot)
					_viva = false
			return true
		"Oficinas dos Artesãos":
			if n >= 2:
				return false
			if (x + y) % 2 == 0:
				_prensa(p)
			else:
				_latas(p)
			return true
		"Porto das Tintas":
			if n >= 3:
				if _rng.randf() < 0.5:
					_latas(p)
					return true
				return false
			_latas(p)
			return true
		"Ateliê Central":
			_pedestal(p, under != "." or _rng.randf() < 0.3)
			return true
		"Vila das Fachadas":
			if n >= 2:
				_pedestal(p, false)
			else:
				_cavalete(p)
			return true
	return false
