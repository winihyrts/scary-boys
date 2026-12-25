extends SceneTree
## Gera os modelos em blocos (com animações) dos monstros do Ato 1 da Ilha da Fome e do Mestre da Despensa.
## Uso (na pasta jogo/):  godot --headless --script ../ferramentas/gerar_mobs_ilha.gd
## Saída: res://assets/monstros/<id>/<id>.tscn + config.json. Cada peça presa num "pivô" (articulação);
## os blocos de um mesmo pivô e material viram uma malha só (menos chamadas de desenho).
## Frente do modelo = -Z (config: rotacao_y 0). Direita do monstro = +X.
## Rotação dos membros pendurados: +x = balança pra frente; braço direito +z = abre pro lado.

const PIXELS_POR_METRO := 4.0

var mats := {}
var raiz: Node3D
var pivots := {} # nome → Node3D
var rest_rot := {}
var rest_pos := {}
var boxes := {} # pivô → material → Array[Transform3D, Vector3 size]
var anim: AnimationPlayer
var lib: AnimationLibrary

func _initialize() -> void:
	var so := OS.get_environment("SO")
	for id in ["catador", "faminto", "ladrao", "cozinheiro", "guardiao_despensa", "padeiro", "mimico", "mestre_despensa"]:
		if so != "" and not id in so.split(","):
			continue
		_begin(id)
		call("_m_" + id)
		_finish_model(id)
		print("[mobs] ", id)
	quit()

# ======================================================================
# materiais
# ======================================================================

const PALETA := {
	"pele": [Color(0.62, 0.66, 0.46), 0.07, "pele"], "pele_esc": [Color(0.46, 0.5, 0.33), 0.06, "pele"],
	"pele_cinza": [Color(0.55, 0.6, 0.55), 0.07, "pele"], "pele_cinza_esc": [Color(0.4, 0.45, 0.42), 0.06, "pele"],
	"pele_humana": [Color(0.86, 0.64, 0.48), 0.05, "pele"], "pele_humana_esc": [Color(0.7, 0.48, 0.36), 0.05, "pele"],
	"pele_morena": [Color(0.62, 0.42, 0.3), 0.05, "pele"], "pele_roxa": [Color(0.55, 0.48, 0.62), 0.06, "pele"],
	"juta": [Color(0.66, 0.5, 0.3), 0.08, "trama"], "juta_esc": [Color(0.48, 0.34, 0.2), 0.07, "trama"],
	"remendo": [Color(0.42, 0.52, 0.62), 0.06, "trama"], "remendo2": [Color(0.7, 0.36, 0.3), 0.06, "trama"],
	"corda": [Color(0.78, 0.66, 0.42), 0.08, "listra"], "trapo": [Color(0.72, 0.68, 0.58), 0.07, "trama"],
	"calca": [Color(0.3, 0.27, 0.36), 0.06, "trama"], "calca_azul": [Color(0.24, 0.32, 0.48), 0.06, "trama"],
	"panela": [Color(0.55, 0.57, 0.6), 0.06, "metal"], "panela_esc": [Color(0.3, 0.31, 0.34), 0.05, "metal"],
	"cobre": [Color(0.78, 0.45, 0.25), 0.06, "metal"], "ouro": [Color(0.95, 0.75, 0.25), 0.06, "metal"],
	"olho": [Color(1.0, 0.86, 0.25), 0.03, "brilho"], "olho_vermelho": [Color(1.0, 0.25, 0.15), 0.03, "brilho"],
	"olho_roxo": [Color(0.8, 0.4, 1.0), 0.03, "brilho"], "olho_ciano": [Color(0.3, 1.0, 0.9), 0.03, "brilho"],
	"pupila": [Color(0.08, 0.05, 0.03), 0.02, "liso"], "boca": [Color(0.22, 0.08, 0.08), 0.03, "liso"],
	"lingua": [Color(0.85, 0.3, 0.4), 0.05, "pele"], "baba": [Color(0.7, 0.95, 0.6), 0.03, "liso"],
	"dente": [Color(0.93, 0.88, 0.7), 0.04, "liso"], "unha": [Color(0.8, 0.76, 0.6), 0.04, "liso"],
	"maca": [Color(0.85, 0.15, 0.12), 0.06, "liso"], "folhinha": [Color(0.3, 0.7, 0.2), 0.05, "liso"],
	"pao": [Color(0.86, 0.6, 0.28), 0.07, "pele"], "pao_claro": [Color(0.96, 0.84, 0.6), 0.05, "pele"],
	"peixe": [Color(0.5, 0.62, 0.72), 0.07, "metal"], "cenoura": [Color(0.95, 0.5, 0.12), 0.06, "listra"],
	"queijo": [Color(0.98, 0.82, 0.25), 0.05, "furos"], "osso": [Color(0.95, 0.92, 0.82), 0.04, "liso"],
	"carne": [Color(0.7, 0.25, 0.2), 0.06, "pele"], "uva": [Color(0.45, 0.2, 0.6), 0.06, "liso"],
	"madeira": [Color(0.62, 0.44, 0.26), 0.07, "listra"], "madeira_esc": [Color(0.42, 0.28, 0.16), 0.06, "listra"],
	"ferro": [Color(0.35, 0.35, 0.38), 0.05, "metal"], "branco": [Color(0.94, 0.93, 0.9), 0.04, "trama"],
	"branco_sujo": [Color(0.86, 0.82, 0.74), 0.06, "trama"], "mancha": [Color(0.6, 0.12, 0.1), 0.05, "pele"],
	"vermelho": [Color(0.72, 0.14, 0.14), 0.06, "trama"], "vermelho_esc": [Color(0.48, 0.08, 0.1), 0.05, "trama"],
	"roxo": [Color(0.42, 0.2, 0.55), 0.06, "trama"], "roxo_brilho": [Color(0.75, 0.35, 1.0), 0.04, "brilho"],
	"preto": [Color(0.12, 0.11, 0.13), 0.04, "trama"], "cinza": [Color(0.4, 0.4, 0.44), 0.05, "trama"],
	"verde_esc": [Color(0.18, 0.32, 0.22), 0.05, "trama"], "ciano": [Color(0.2, 0.75, 0.7), 0.05, "trama"],
	"listrado": [Color(0.85, 0.85, 0.88), 0.03, "listra_azul"], "farinha": [Color(0.97, 0.96, 0.92), 0.03, "pele"],
	"couro": [Color(0.4, 0.26, 0.16), 0.06, "pele"], "barba": [Color(0.32, 0.2, 0.12), 0.06, "trama"],
	"bau": [Color(0.55, 0.32, 0.16), 0.07, "listra"], "bau_esc": [Color(0.36, 0.2, 0.1), 0.06, "listra"],
}

func _mat(nome: String) -> StandardMaterial3D:
	if mats.has(nome):
		return mats[nome]
	var s: Array = PALETA.get(nome, [Color.MAGENTA, 0.0, "liso"])
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nome)
	var base: Color = s[0]
	for y in 16:
		for x in 16:
			var v := rng.randf_range(-s[1], s[1])
			var c := base
			match s[2]:
				"trama":
					if (x + y) % 4 == 0 or (x - y + 16) % 4 == 0:
						v -= 0.06
				"listra":
					if y % 4 == 0:
						v -= 0.07
				"listra_azul":
					if y % 4 < 2:
						c = Color(0.25, 0.35, 0.6)
				"metal":
					if x == y or x == y + 1:
						v += 0.08
				"furos":
					if (x % 6 == 2 and y % 5 == 1) or (x % 7 == 4 and y % 6 == 3):
						v -= 0.22
			img.set_pixel(x, y, Color(clampf(c.r + v, 0, 1), clampf(c.g + v, 0, 1), clampf(c.b + v * 0.8, 0, 1)))
	var m := StandardMaterial3D.new()
	m.resource_name = nome
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * PIXELS_POR_METRO
	m.roughness = 0.35 if s[2] == "metal" else 0.9
	m.metallic = 0.45 if s[2] == "metal" else 0.0
	if s[2] == "brilho":
		m.emission_enabled = true
		m.emission = base
		m.emission_energy_multiplier = 1.4
	mats[nome] = m
	return m

# ======================================================================
# montagem
# ======================================================================

func _begin(id: String) -> void:
	raiz = Node3D.new()
	raiz.name = id
	pivots = {}
	rest_rot = {}
	rest_pos = {}
	boxes = {}
	anim = AnimationPlayer.new()
	anim.name = "AnimationPlayer"
	raiz.add_child(anim)
	lib = AnimationLibrary.new()
	anim.add_animation_library("", lib)
	var corpo := Node3D.new()
	corpo.name = "Corpo"
	raiz.add_child(corpo)
	pivots["Corpo"] = corpo
	rest_rot["Corpo"] = Vector3.ZERO
	rest_pos["Corpo"] = Vector3.ZERO

## Articulação nova presa em "parent".
func pv(nome: String, parent: String, pos: Vector3, rot := Vector3.ZERO) -> String:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	n.rotation = rot
	pivots[parent].add_child(n)
	pivots[nome] = n
	rest_rot[nome] = rot
	rest_pos[nome] = pos
	return nome

## Bloco preso num pivô.
func bx(pivot: String, size: Vector3, pos: Vector3, mat: String, rot := Vector3.ZERO) -> void:
	if not boxes.has(pivot):
		boxes[pivot] = {}
	if not boxes[pivot].has(mat):
		boxes[pivot][mat] = []
	boxes[pivot][mat].append([Transform3D(Basis.from_euler(rot), pos), size])

## Par espelhado (lado direito +X e esquerdo -X).
func par(pivot: String, size: Vector3, pos: Vector3, mat: String, rot := Vector3.ZERO) -> void:
	bx(pivot, size, pos, mat, rot)
	bx(pivot, size, Vector3(-pos.x, pos.y, pos.z), mat, Vector3(rot.x, -rot.y, -rot.z))

func _finish_model(id: String) -> void:
	for pivot in boxes:
		for mat in boxes[pivot]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for b in boxes[pivot][mat]:
				var bm := BoxMesh.new()
				bm.size = b[1]
				st.append_from(bm, 0, b[0])
			var mesh := st.commit()
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [pivot, mat]
			mi.mesh = mesh
			mi.material_override = _mat(mat)
			pivots[pivot].add_child(mi)
	_set_owner(raiz, raiz)
	var dir := "res://assets/monstros/%s" % id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var packed := PackedScene.new()
	packed.pack(raiz)
	var err := ResourceSaver.save(packed, "%s/%s.tscn" % [dir, id])
	if err != OK:
		push_error("falhou ao salvar " + id)
	var f := FileAccess.open("%s/config.json" % dir, FileAccess.WRITE)
	f.store_string(JSON.stringify({"escala": 1.0, "rotacao_y": 0, "altura": 0.0}))
	f.close()
	raiz.free()

func _set_owner(n: Node, owner: Node) -> void:
	for c in n.get_children():
		c.owner = owner
		_set_owner(c, owner)

# ======================================================================
# animações: [[tempo, {pivô: giro (somado ao repouso)}, {pivô: deslocamento}], ...]
# ======================================================================

func an(nome: String, length: float, loop: bool, keys: Array) -> void:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var rot_used := {}
	var pos_used := {}
	for k in keys:
		for p in k[1]:
			rot_used[p] = true
		if k.size() > 2:
			for p in k[2]:
				pos_used[p] = true
	for p in rot_used:
		var tr := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(tr, NodePath(str(raiz.get_path_to(pivots[p])) + ":rotation"))
		a.value_track_set_update_mode(tr, Animation.UPDATE_CONTINUOUS)
		for k in keys:
			a.track_insert_key(tr, k[0], rest_rot[p] + (k[1].get(p, Vector3.ZERO) as Vector3))
	for p in pos_used:
		var tr := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(tr, NodePath(str(raiz.get_path_to(pivots[p])) + ":position"))
		a.value_track_set_update_mode(tr, Animation.UPDATE_CONTINUOUS)
		for k in keys:
			var d: Vector3 = k[2].get(p, Vector3.ZERO) if k.size() > 2 else Vector3.ZERO
			a.track_insert_key(tr, k[0], rest_pos[p] + d)
	lib.add_animation(nome, a)

## Escala de um pivô no tempo (barriga, saco, etc.).
func an_scale(nome: String, pivot: String, keys: Array) -> void:
	var a: Animation = lib.get_animation(nome)
	var tr := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(tr, NodePath(str(raiz.get_path_to(pivots[pivot])) + ":scale"))
	for k in keys:
		a.track_insert_key(tr, k[0], k[1])

# ======================================================================
# esqueleto humanoide (quadril, tronco, cabeça, braços, pernas)
# ======================================================================

## p: quadril (altura), coxa, canela, tronco [l, a, p], ombro_x, braco, antebraco, curva (inclinação do tronco),
## mats: pele, calca, pe, roupa.
func humanoide(p: Dictionary) -> void:
	var hq: float = p.get("quadril", 0.8)
	pv("Quadril", "Corpo", Vector3(0, hq, 0))
	var tl: Vector3 = p.get("tronco", Vector3(0.42, 0.5, 0.26))
	bx("Quadril", Vector3(tl.x * 0.92, 0.16, tl.z * 0.95), Vector3(0, 0.0, 0), p.get("calca", "calca"))
	var coxa: float = p.get("coxa", 0.38)
	var canela: float = p.get("canela", 0.36)
	var lw: float = p.get("perna_l", 0.15)
	for s in [1, -1]:
		var lado := "D" if s > 0 else "E"
		pv("Perna" + lado, "Quadril", Vector3(s * tl.x * 0.25, -0.05, 0))
		bx("Perna" + lado, Vector3(lw, coxa, lw), Vector3(0, -coxa / 2, 0), p.get("calca", "calca"))
		pv("Joelho" + lado, "Perna" + lado, Vector3(0, -coxa, 0))
		bx("Joelho" + lado, Vector3(lw * 0.85, canela, lw * 0.85), Vector3(0, -canela / 2, 0), p.get("canela_mat", p.get("calca", "calca")))
		bx("Joelho" + lado, Vector3(lw * 1.05, 0.08, lw * 1.5), Vector3(0, -canela + 0.02, -lw * 0.3), p.get("pe", "couro"))
	pv("Tronco", "Quadril", Vector3(0, 0.07, 0), Vector3(p.get("curva", 0.0), 0, 0))
	bx("Tronco", tl, Vector3(0, tl.y / 2, 0), p.get("roupa", "juta"))
	pv("Pescoco", "Tronco", Vector3(0, tl.y, p.get("pescoco_z", 0.0)))
	pv("Cabeca", "Pescoco", Vector3(0, 0.04, 0), Vector3(p.get("cabeca_rx", 0.0), 0, 0))
	var bl: float = p.get("braco", 0.32)
	var al: float = p.get("antebraco", 0.3)
	var aw: float = p.get("braco_l", 0.12)
	for s in [1, -1]:
		var lado := "D" if s > 0 else "E"
		pv("Braco" + lado, "Tronco", Vector3(s * (tl.x / 2 + aw / 2), tl.y - 0.06, 0), Vector3(p.get("braco_rx", 0.1), 0, s * p.get("braco_abre", 0.08)))
		bx("Braco" + lado, Vector3(aw, bl, aw), Vector3(0, -bl / 2 + 0.03, 0), p.get("manga", p.get("roupa", "juta")))
		pv("Cotovelo" + lado, "Braco" + lado, Vector3(0, -bl + 0.03, 0), Vector3(p.get("cotovelo_rx", 0.25), 0, 0))
		bx("Cotovelo" + lado, Vector3(aw * 0.9, al, aw * 0.9), Vector3(0, -al / 2, 0), p.get("antebraco_mat", p.get("pele", "pele")))
		pv("Mao" + lado, "Cotovelo" + lado, Vector3(0, -al, 0))
		var hs: float = p.get("mao", 0.13)
		bx("Mao" + lado, Vector3(hs, hs * 0.9, hs), Vector3(0, -hs * 0.45, 0), p.get("mao_mat", p.get("pele", "pele")))

## Animações básicas de humanoide. peso: 1 = normal, 1.5 = pesado (mais lento/curto), passo: amplitude.
func anims_humanoide(peso := 1.0, passo := 0.5, braco := 0.5) -> void:
	var bob := 0.04 / peso
	var t := 0.6 * peso
	an("parado", 2.0, true, [
		[0.0, {"Tronco": Vector3(0, 0, 0), "BracoD": Vector3(0, 0, 0), "BracoE": Vector3(0, 0, 0), "Cabeca": Vector3(0, 0, 0)}, {"Quadril": Vector3.ZERO}],
		[1.0, {"Tronco": Vector3(-0.04, 0, 0), "BracoD": Vector3(0.05, 0, 0.03), "BracoE": Vector3(0.05, 0, -0.03), "Cabeca": Vector3(0.06, 0.15, 0)}, {"Quadril": Vector3(0, -0.015, 0)}],
		[2.0, {"Tronco": Vector3(0, 0, 0), "BracoD": Vector3(0, 0, 0), "BracoE": Vector3(0, 0, 0), "Cabeca": Vector3(0, 0, 0)}, {"Quadril": Vector3.ZERO}]])
	var w := []
	for i in 5:
		var ph := i / 4.0 * TAU
		var s := sin(ph)
		var c := cos(ph)
		w.append([t * i / 4.0, {"PernaD": Vector3(-s * passo, 0, 0), "PernaE": Vector3(s * passo, 0, 0),
			"JoelhoD": Vector3(maxf(0.0, -c) * passo * 1.3 + 0.1, 0, 0), "JoelhoE": Vector3(maxf(0.0, c) * passo * 1.3 + 0.1, 0, 0),
			"BracoD": Vector3(s * braco, 0, 0), "BracoE": Vector3(-s * braco, 0, 0), "Tronco": Vector3(-0.05, s * 0.08, 0)},
			{"Quadril": Vector3(0, absf(c) * bob, 0)}])
	an("andar", t, true, w)
	var r := []
	for i in 5:
		var ph := i / 4.0 * TAU
		var s := sin(ph)
		var c := cos(ph)
		r.append([t * 0.6 * i / 4.0, {"PernaD": Vector3(-s * passo * 1.6, 0, 0), "PernaE": Vector3(s * passo * 1.6, 0, 0),
			"JoelhoD": Vector3(maxf(0.0, -c) * passo * 2.0 + 0.2, 0, 0), "JoelhoE": Vector3(maxf(0.0, c) * passo * 2.0 + 0.2, 0, 0),
			"BracoD": Vector3(s * braco * 1.6 + 0.3, 0, 0), "BracoE": Vector3(-s * braco * 1.6 + 0.3, 0, 0), "Tronco": Vector3(-0.3, 0, 0)},
			{"Quadril": Vector3(0, absf(c) * bob * 2.0 - 0.05, 0)}])
	an("correr", t * 0.6, true, r)
	an("dano", 0.25, false, [[0.0, {}], [0.07, {"Tronco": Vector3(0.35, 0, 0.1), "Cabeca": Vector3(0.3, 0, 0), "BracoD": Vector3(-0.4, 0, 0.3), "BracoE": Vector3(-0.4, 0, -0.3)}], [0.25, {}]])
	an("morrer", 0.7, false, [[0.0, {}, {}],
		[0.25, {"Corpo": Vector3(0.0, 0, 0), "JoelhoD": Vector3(1.0, 0, 0), "JoelhoE": Vector3(1.0, 0, 0), "PernaD": Vector3(-0.6, 0, 0), "PernaE": Vector3(-0.6, 0, 0), "Tronco": Vector3(-0.3, 0, 0), "BracoD": Vector3(0.6, 0, 0.3), "BracoE": Vector3(0.6, 0, -0.3)}, {"Corpo": Vector3(0, -0.25, 0)}],
		[0.7, {"Corpo": Vector3(-1.5, 0, 0), "JoelhoD": Vector3(0.3, 0, 0), "JoelhoE": Vector3(0.3, 0, 0), "Tronco": Vector3(-0.1, 0, 0), "BracoD": Vector3(2.6, 0, 0.5), "BracoE": Vector3(2.4, 0, -0.5)}, {"Corpo": Vector3(0, 0.15, 0)}]])

# ======================================================================
# 1. Catador de Alimentos
# ======================================================================

func _m_catador() -> void:
	humanoide({"quadril": 0.6, "coxa": 0.27, "canela": 0.3, "perna_l": 0.12, "tronco": Vector3(0.4, 0.46, 0.26), "curva": -0.45,
		"braco": 0.31, "antebraco": 0.31, "braco_l": 0.085, "mao": 0.16, "roupa": "juta", "calca": "calca", "canela_mat": "pele", "pe": "trapo",
		"manga": "pele", "pele": "pele", "cabeca_rx": 0.35, "pescoco_z": -0.04, "braco_rx": 0.2})
	# peito magro, costelas, remendos, cinto de corda com garfo e colher
	bx("Tronco", Vector3(0.2, 0.32, 0.02), Vector3(0, 0.22, -0.135), "pele_esc")
	for i in 3:
		bx("Tronco", Vector3(0.18, 0.02, 0.025), Vector3(0, 0.12 + i * 0.07, -0.145), "pele")
	bx("Tronco", Vector3(0.1, 0.1, 0.02), Vector3(-0.13, 0.32, -0.135), "remendo")
	bx("Tronco", Vector3(0.09, 0.08, 0.02), Vector3(0.12, 0.1, -0.135), "remendo2")
	bx("Tronco", Vector3(0.43, 0.06, 0.29), Vector3(0, 0.02, 0), "corda")
	bx("Tronco", Vector3(0.02, 0.16, 0.02), Vector3(-0.17, -0.06, -0.15), "panela", Vector3(0, 0, 0.15))
	bx("Tronco", Vector3(0.06, 0.03, 0.02), Vector3(-0.18, -0.14, -0.15), "panela")
	bx("Tronco", Vector3(0.02, 0.14, 0.02), Vector3(0.16, -0.05, -0.15), "panela", Vector3(0, 0, -0.2))
	bx("Tronco", Vector3(0.05, 0.05, 0.02), Vector3(0.17, -0.13, -0.15), "panela")
	for i in 5:
		bx("Tronco", Vector3(0.06, 0.07 + (i % 2) * 0.04, 0.27), Vector3(-0.16 + i * 0.08, -0.03 - (i % 2) * 0.02, 0), "juta_esc")
	par("PernaD", Vector3(0.15, 0.05, 0.15), Vector3(0, -0.26, 0), "calca")
	bx("Pescoco", Vector3(0.1, 0.1, 0.1), Vector3(0, 0.03, -0.02), "pele_esc")
	# cabeça larga, olhos amarelos, bocão de dentes tortos, nariz que fareja, orelhas
	bx("Cabeca", Vector3(0.38, 0.26, 0.34), Vector3(0, 0.12, -0.06), "pele")
	bx("Cabeca", Vector3(0.36, 0.05, 0.05), Vector3(0, 0.19, -0.23), "pele_esc")
	par("Cabeca", Vector3(0.09, 0.07, 0.02), Vector3(0.09, 0.14, -0.232), "olho")
	par("Cabeca", Vector3(0.035, 0.05, 0.01), Vector3(0.08, 0.135, -0.244), "pupila")
	par("Cabeca", Vector3(0.05, 0.12, 0.08), Vector3(0.21, 0.13, -0.04), "pele_esc", Vector3(0, 0, -0.3))
	bx("Cabeca", Vector3(0.06, 0.07, 0.07), Vector3(0, 0.09, -0.26), "pele_esc")
	bx("Cabeca", Vector3(0.2, 0.02, 0.02), Vector3(0, 0.055, -0.235), "boca")
	pv("Mandibula", "Cabeca", Vector3(0, 0.02, 0.02))
	bx("Mandibula", Vector3(0.34, 0.08, 0.3), Vector3(0, -0.03, -0.08), "pele")
	bx("Mandibula", Vector3(0.26, 0.05, 0.02), Vector3(0, 0.0, -0.225), "boca")
	for i in 5:
		bx("Mandibula", Vector3(0.035, 0.04 + (i % 2) * 0.015, 0.02), Vector3(-0.1 + i * 0.05, 0.03, -0.235), "dente")
	# panela amassada de capacete
	pv("Panela", "Cabeca", Vector3(0, 0.27, -0.06), Vector3(0.12, 0, -0.14))
	bx("Panela", Vector3(0.44, 0.16, 0.4), Vector3(0, 0.06, 0), "panela")
	bx("Panela", Vector3(0.48, 0.035, 0.44), Vector3(0, -0.01, 0), "panela_esc")
	bx("Panela", Vector3(0.32, 0.05, 0.06), Vector3(-0.36, 0.02, 0), "panela_esc")
	# mãos grandes com dedos
	for lado in ["D", "E"]:
		bx("Cotovelo" + lado, Vector3(0.1, 0.06, 0.1), Vector3(0, -0.27, 0), "trapo")
		for f in 3:
			bx("Mao" + lado, Vector3(0.04, 0.11, 0.04), Vector3(-0.055 + f * 0.055, -0.15, -0.04), "pele")
			bx("Mao" + lado, Vector3(0.035, 0.03, 0.035), Vector3(-0.055 + f * 0.055, -0.22, -0.045), "unha")
	# saco nas costas abarrotado
	pv("Saco", "Tronco", Vector3(0, 0.3, 0.2))
	bx("Saco", Vector3(0.5, 0.5, 0.36), Vector3(0, 0.02, 0.16), "juta_esc")
	bx("Saco", Vector3(0.4, 0.1, 0.3), Vector3(0, 0.3, 0.16), "juta_esc")
	bx("Saco", Vector3(0.2, 0.08, 0.18), Vector3(0, 0.38, 0.16), "corda")
	bx("Saco", Vector3(0.18, 0.16, 0.02), Vector3(0.12, -0.06, 0.345), "remendo2")
	bx("Saco", Vector3(0.14, 0.12, 0.02), Vector3(-0.14, 0.1, 0.345), "remendo")
	par("Tronco", Vector3(0.05, 0.5, 0.04), Vector3(0.13, 0.26, -0.15), "corda")
	bx("Saco", Vector3(0.09, 0.42, 0.09), Vector3(-0.1, 0.52, 0.16), "pao", Vector3(0, 0, 0.35))
	bx("Saco", Vector3(0.06, 0.18, 0.12), Vector3(0.14, 0.5, 0.18), "peixe", Vector3(0, 0, -0.4))
	bx("Saco", Vector3(0.04, 0.08, 0.2), Vector3(0.19, 0.6, 0.18), "peixe", Vector3(0, 0, -0.4))
	bx("Saco", Vector3(0.12, 0.12, 0.12), Vector3(0.02, 0.46, 0.08), "maca")
	anims_humanoide(0.85, 0.45, 0.35)
	an("preparar", 0.5, true, [[0.0, {"BracoD": Vector3(0.6, 0, 0), "BracoE": Vector3(0.6, 0, 0), "CotoveloD": Vector3(1.0, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Cabeca": Vector3(0.15, 0, 0), "Mandibula": Vector3(0.25, 0, 0)}, {"Quadril": Vector3(0, -0.04, 0)}],
		[0.25, {"BracoD": Vector3(0.7, 0, 0), "BracoE": Vector3(0.7, 0, 0), "CotoveloD": Vector3(1.1, 0, 0), "CotoveloE": Vector3(1.1, 0, 0), "Cabeca": Vector3(0.22, 0, 0), "Mandibula": Vector3(0.1, 0, 0)}, {"Quadril": Vector3(0, -0.05, 0)}],
		[0.5, {"BracoD": Vector3(0.6, 0, 0), "BracoE": Vector3(0.6, 0, 0), "CotoveloD": Vector3(1.0, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Cabeca": Vector3(0.15, 0, 0), "Mandibula": Vector3(0.25, 0, 0)}, {"Quadril": Vector3(0, -0.04, 0)}]])
	# tapão com as duas mãozonas
	an("atacar", 0.4, false, [[0.0, {}], [0.12, {"BracoD": Vector3(2.4, 0, 0.2), "BracoE": Vector3(2.4, 0, -0.2), "Tronco": Vector3(0.15, 0, 0)}],
		[0.22, {"BracoD": Vector3(0.9, 0, -0.2), "BracoE": Vector3(0.9, 0, 0.2), "Tronco": Vector3(-0.3, 0, 0), "Mandibula": Vector3(0.3, 0, 0)}], [0.4, {}]])
	an("investida", 0.4, false, [[0.0, {"Tronco": Vector3(-0.4, 0, 0), "BracoD": Vector3(1.4, 0, 0), "BracoE": Vector3(1.4, 0, 0), "PernaD": Vector3(-0.9, 0, 0), "PernaE": Vector3(0.6, 0, 0), "JoelhoE": Vector3(0.9, 0, 0), "Cabeca": Vector3(0.4, 0, 0), "Mandibula": Vector3(0.35, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}],
		[0.4, {"Tronco": Vector3(-0.4, 0, 0), "BracoD": Vector3(1.4, 0, 0), "BracoE": Vector3(1.4, 0, 0), "PernaD": Vector3(0.6, 0, 0), "PernaE": Vector3(-0.9, 0, 0), "JoelhoD": Vector3(0.9, 0, 0), "Cabeca": Vector3(0.4, 0, 0), "Mandibula": Vector3(0.35, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}]])
	an("comer", 0.8, false, [[0.0, {}], [0.3, {"BracoD": Vector3(1.2, 0, 0), "BracoE": Vector3(1.2, 0, 0), "Tronco": Vector3(-0.4, 0, 0)}],
		[0.6, {"BracoD": Vector3(-2.6, 0, 0), "CotoveloD": Vector3(-0.8, 0, 0), "Tronco": Vector3(0.1, 0, 0)}], [0.8, {}]])

# ======================================================================
# 2. Faminto — pescador esfomeado, bocão babando, costelas, braços compridos
# ======================================================================

func _m_faminto() -> void:
	humanoide({"quadril": 0.78, "coxa": 0.38, "canela": 0.37, "perna_l": 0.13, "tronco": Vector3(0.44, 0.52, 0.24), "curva": -0.3,
		"braco": 0.4, "antebraco": 0.4, "braco_l": 0.1, "mao": 0.15, "roupa": "listrado", "calca": "calca_azul", "canela_mat": "pele_cinza",
		"pe": "pele_cinza_esc", "manga": "listrado", "pele": "pele_cinza", "cabeca_rx": 0.2, "pescoco_z": -0.05, "braco_rx": 0.35, "braco_abre": 0.15})
	# camiseta rasgada mostrando a barriga funda e as costelas
	bx("Tronco", Vector3(0.26, 0.22, 0.03), Vector3(0, 0.15, -0.12), "pele_cinza_esc")
	for i in 3:
		bx("Tronco", Vector3(0.22, 0.022, 0.03), Vector3(0, 0.08 + i * 0.06, -0.135), "pele_cinza")
	bx("Tronco", Vector3(0.12, 0.08, 0.03), Vector3(0.12, 0.4, -0.125), "remendo2")
	for i in 4:
		bx("Tronco", Vector3(0.1, 0.06 + (i % 2) * 0.05, 0.25), Vector3(-0.15 + i * 0.1, -0.02 - (i % 2) * 0.02, 0), "listrado")
	bx("Quadril", Vector3(0.44, 0.06, 0.25), Vector3(0, 0.06, 0), "corda")
	par("JoelhoD", Vector3(0.14, 0.05, 0.14), Vector3(0, -0.02, 0), "calca_azul")
	bx("Pescoco", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.03, -0.02), "pele_cinza_esc")
	# cabeça comprida com olhos vermelhos fundos e mandíbula enorme
	bx("Cabeca", Vector3(0.36, 0.3, 0.34), Vector3(0, 0.16, -0.06), "pele_cinza")
	bx("Cabeca", Vector3(0.36, 0.06, 0.06), Vector3(0, 0.26, -0.22), "pele_cinza_esc")
	par("Cabeca", Vector3(0.1, 0.06, 0.03), Vector3(0.09, 0.19, -0.23), "preto")
	par("Cabeca", Vector3(0.05, 0.04, 0.02), Vector3(0.09, 0.19, -0.245), "olho_vermelho")
	bx("Cabeca", Vector3(0.38, 0.06, 0.36), Vector3(0, 0.33, -0.06), "preto") # cabelo ralo
	bx("Cabeca", Vector3(0.1, 0.08, 0.06), Vector3(0.1, 0.38, -0.02), "preto")
	bx("Cabeca", Vector3(0.24, 0.04, 0.02), Vector3(0, 0.075, -0.235), "boca")
	pv("Mandibula", "Cabeca", Vector3(0, 0.06, 0.04))
	bx("Mandibula", Vector3(0.34, 0.12, 0.32), Vector3(0, -0.06, -0.1), "pele_cinza")
	bx("Mandibula", Vector3(0.28, 0.08, 0.02), Vector3(0, 0.0, -0.265), "boca")
	bx("Mandibula", Vector3(0.18, 0.04, 0.18), Vector3(0, -0.0, -0.14), "lingua")
	for i in 6:
		bx("Mandibula", Vector3(0.03, 0.045, 0.02), Vector3(-0.11 + i * 0.044, 0.035, -0.272), "dente")
	bx("Mandibula", Vector3(0.03, 0.12, 0.03), Vector3(0.07, -0.13, -0.25), "baba")
	bx("Mandibula", Vector3(0.025, 0.07, 0.025), Vector3(-0.09, -0.1, -0.25), "baba")
	# mãos-garra
	for lado in ["D", "E"]:
		bx("Cotovelo" + lado, Vector3(0.11, 0.05, 0.11), Vector3(0, -0.06, 0), "listrado")
		for f in 4:
			bx("Mao" + lado, Vector3(0.03, 0.13, 0.03), Vector3(-0.054 + f * 0.036, -0.17, -0.03), "pele_cinza")
			bx("Mao" + lado, Vector3(0.028, 0.05, 0.028), Vector3(-0.054 + f * 0.036, -0.25, -0.045), "unha", Vector3(0.4, 0, 0))
	pv("Barriga", "Tronco", Vector3(0, 0.15, -0.12))
	bx("Barriga", Vector3(0.2, 0.18, 0.05), Vector3(0, 0, 0), "pele_cinza_esc")
	anims_humanoide(1.1, 0.4, 0.25)
	# anda cambaleando, braços pendurados balançando
	an("preparar", 0.5, true, [[0.0, {"BracoD": Vector3(-0.5, 0, 0.5), "BracoE": Vector3(-0.5, 0, -0.5), "Tronco": Vector3(0.15, 0, 0), "Mandibula": Vector3(0.5, 0, 0), "Cabeca": Vector3(0.3, 0, 0)}],
		[0.25, {"BracoD": Vector3(-0.6, 0, 0.55), "BracoE": Vector3(-0.6, 0, -0.55), "Tronco": Vector3(0.2, 0, 0), "Mandibula": Vector3(0.6, 0, 0), "Cabeca": Vector3(0.35, 0, 0)}],
		[0.5, {"BracoD": Vector3(-0.5, 0, 0.5), "BracoE": Vector3(-0.5, 0, -0.5), "Tronco": Vector3(0.15, 0, 0), "Mandibula": Vector3(0.5, 0, 0), "Cabeca": Vector3(0.3, 0, 0)}]])
	# garrada dupla cruzando
	an("atacar", 0.45, false, [[0.0, {"BracoD": Vector3(-0.5, 0, 0.5), "BracoE": Vector3(-0.5, 0, -0.5)}],
		[0.15, {"BracoD": Vector3(1.6, 0.3, -0.6), "BracoE": Vector3(0.0, 0, -0.4), "Tronco": Vector3(-0.3, -0.3, 0), "Mandibula": Vector3(0.4, 0, 0)}],
		[0.3, {"BracoD": Vector3(0.4, 0, 0.3), "BracoE": Vector3(1.6, -0.3, 0.6), "Tronco": Vector3(-0.3, 0.3, 0), "Mandibula": Vector3(0.6, 0, 0)}], [0.45, {}]])
	# Fúria da Fome: enfia a comida na boca, cresce e ruge
	an("furia", 0.65, false, [[0.0, {}], [0.2, {"BracoD": Vector3(2.4, 0, -0.2), "CotoveloD": Vector3(1.4, 0, 0), "Mandibula": Vector3(0.6, 0, 0), "Cabeca": Vector3(0.3, 0, 0)}],
		[0.4, {"BracoD": Vector3(0.2, 0, 0.9), "BracoE": Vector3(0.2, 0, -0.9), "Tronco": Vector3(0.3, 0, 0), "Cabeca": Vector3(0.6, 0, 0), "Mandibula": Vector3(0.7, 0, 0)}],
		[0.65, {"BracoD": Vector3(0.2, 0, 0.8), "BracoE": Vector3(0.2, 0, -0.8), "Tronco": Vector3(0.2, 0, 0), "Cabeca": Vector3(0.4, 0, 0), "Mandibula": Vector3(0.5, 0, 0)}]])
	an_scale("furia", "Barriga", [[0.0, Vector3.ONE], [0.35, Vector3(1.6, 1.4, 2.5)], [0.65, Vector3(1.4, 1.3, 2.0)]])
	an("comer", 0.65, false, [[0.0, {}], [0.3, {"BracoD": Vector3(2.4, 0, -0.2), "CotoveloD": Vector3(1.4, 0, 0), "Mandibula": Vector3(0.6, 0, 0)}], [0.65, {}]])
	# mandíbula mastigando no parado
	an("parado", 2.0, true, [[0.0, {"Mandibula": Vector3(0.1, 0, 0), "Tronco": Vector3(0, 0, 0.0), "BracoD": Vector3(0, 0, 0.05), "BracoE": Vector3(0, 0, -0.05)}],
		[0.5, {"Mandibula": Vector3(0.3, 0, 0), "Tronco": Vector3(0, 0, 0.06), "Cabeca": Vector3(0, 0.2, 0.08)}],
		[1.0, {"Mandibula": Vector3(0.05, 0, 0), "Tronco": Vector3(-0.05, 0, 0), "BracoD": Vector3(0.1, 0, 0.1), "BracoE": Vector3(0.1, 0, -0.1)}],
		[1.5, {"Mandibula": Vector3(0.35, 0, 0), "Tronco": Vector3(0, 0, -0.06), "Cabeca": Vector3(0, -0.2, 0.08)}],
		[2.0, {"Mandibula": Vector3(0.1, 0, 0), "Tronco": Vector3(0, 0, 0.0), "BracoD": Vector3(0, 0, 0.05), "BracoE": Vector3(0, 0, -0.05)}]])

# ======================================================================
# 3. Ladrão de Banquete — capa escura, máscara, chapéu, garfo-adaga e bolsa de roubos
# ======================================================================

func _m_ladrao() -> void:
	humanoide({"quadril": 0.82, "coxa": 0.4, "canela": 0.38, "perna_l": 0.12, "tronco": Vector3(0.38, 0.5, 0.22), "curva": -0.15,
		"braco": 0.34, "antebraco": 0.32, "braco_l": 0.1, "mao": 0.11, "roupa": "verde_esc", "calca": "preto", "pe": "couro",
		"manga": "preto", "antebraco_mat": "preto", "pele": "pele_morena", "mao_mat": "couro", "cabeca_rx": 0.05})
	# capa curta, colete, cinto com várias bolsinhas, lenço ciano no rosto
	bx("Tronco", Vector3(0.44, 0.44, 0.06), Vector3(0, 0.24, 0.14), "preto")
	bx("Tronco", Vector3(0.48, 0.1, 0.3), Vector3(0, 0.48, 0), "preto")
	bx("Tronco", Vector3(0.4, 0.06, 0.25), Vector3(0, 0.03, 0), "couro")
	bx("Tronco", Vector3(0.12, 0.12, 0.08), Vector3(0.18, 0.0, -0.08), "couro")
	bx("Tronco", Vector3(0.1, 0.1, 0.08), Vector3(-0.18, 0.0, -0.08), "couro")
	bx("Tronco", Vector3(0.04, 0.04, 0.02), Vector3(0.18, 0.04, -0.125), "ouro")
	bx("Tronco", Vector3(0.06, 0.4, 0.02), Vector3(0.05, 0.25, -0.115), "ciano", Vector3(0, 0, -0.5)) # alça
	bx("Pescoco", Vector3(0.12, 0.08, 0.12), Vector3(0, 0.03, 0), "pele_morena")
	bx("Cabeca", Vector3(0.32, 0.3, 0.3), Vector3(0, 0.15, 0), "pele_morena")
	bx("Cabeca", Vector3(0.34, 0.12, 0.32), Vector3(0, 0.07, -0.01), "ciano") # lenço
	bx("Cabeca", Vector3(0.12, 0.1, 0.06), Vector3(0.0, 0.0, 0.17), "ciano", Vector3(0.6, 0, 0))
	par("Cabeca", Vector3(0.08, 0.04, 0.02), Vector3(0.075, 0.18, -0.155), "olho_ciano")
	bx("Cabeca", Vector3(0.3, 0.04, 0.02), Vector3(0, 0.215, -0.155), "preto") # sobrancelha
	# chapéu de aba larga com pena
	pv("Chapeu", "Cabeca", Vector3(0, 0.3, 0), Vector3(0.1, 0, 0.08))
	bx("Chapeu", Vector3(0.6, 0.04, 0.56), Vector3(0, 0, 0), "preto")
	bx("Chapeu", Vector3(0.34, 0.16, 0.32), Vector3(0, 0.09, 0), "preto")
	bx("Chapeu", Vector3(0.35, 0.04, 0.33), Vector3(0, 0.03, 0), "vermelho")
	bx("Chapeu", Vector3(0.03, 0.3, 0.06), Vector3(0.18, 0.18, 0.08), "ouro", Vector3(0, 0, -0.5))
	# garfo de prata como adaga (mão direita) e saco de roubos (mão esquerda)
	bx("MaoD", Vector3(0.03, 0.34, 0.03), Vector3(0, -0.12, -0.12), "panela", Vector3(1.5, 0, 0))
	for k in 3:
		bx("MaoD", Vector3(0.015, 0.12, 0.015), Vector3(-0.025 + k * 0.025, -0.12, -0.33), "panela", Vector3(1.5, 0, 0))
	bx("MaoD", Vector3(0.07, 0.03, 0.03), Vector3(0, -0.12, -0.27), "panela")
	pv("Bolsa", "MaoE", Vector3(0, -0.15, 0))
	bx("Bolsa", Vector3(0.22, 0.22, 0.18), Vector3(0, -0.1, 0), "juta")
	bx("Bolsa", Vector3(0.1, 0.06, 0.1), Vector3(0, 0.03, 0), "corda")
	bx("Bolsa", Vector3(0.08, 0.08, 0.08), Vector3(0.05, 0.06, 0), "maca")
	anims_humanoide(0.8, 0.5, 0.4)
	# anda nas pontas dos pés, agachado
	var w := []
	for i in 5:
		var ph := i / 4.0 * TAU
		var s := sin(ph)
		w.append([0.5 * i / 4.0, {"PernaD": Vector3(-s * 0.6 - 0.3, 0, 0), "PernaE": Vector3(s * 0.6 - 0.3, 0, 0), "JoelhoD": Vector3(0.6 + maxf(0.0, s) * 0.5, 0, 0),
			"JoelhoE": Vector3(0.6 + maxf(0.0, -s) * 0.5, 0, 0), "Tronco": Vector3(-0.35, 0, 0), "BracoD": Vector3(0.5, 0, 0.2), "CotoveloD": Vector3(0.9, 0, 0),
			"BracoE": Vector3(-0.3 + s * 0.2, 0, -0.1), "Cabeca": Vector3(0.3, s * 0.3, 0)}, {"Quadril": Vector3(0, -0.12 + absf(cos(ph)) * 0.03, 0)}])
	an("andar", 0.5, true, w)
	an("preparar", 0.4, true, [[0.0, {"Tronco": Vector3(-0.5, 0, 0), "PernaD": Vector3(0.5, 0, 0), "JoelhoD": Vector3(1.0, 0, 0), "PernaE": Vector3(-0.7, 0, 0), "JoelhoE": Vector3(1.2, 0, 0), "BracoD": Vector3(-0.6, 0, 0.3), "BracoE": Vector3(1.2, 0, 0), "Cabeca": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.2, 0)}],
		[0.4, {"Tronco": Vector3(-0.55, 0, 0), "PernaD": Vector3(0.5, 0, 0), "JoelhoD": Vector3(1.05, 0, 0), "PernaE": Vector3(-0.7, 0, 0), "JoelhoE": Vector3(1.25, 0, 0), "BracoD": Vector3(-0.7, 0, 0.3), "BracoE": Vector3(1.3, 0, 0), "Cabeca": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.22, 0)}]])
	an("roubar", 0.47, false, [[0.0, {"Tronco": Vector3(-0.6, 0, 0), "BracoE": Vector3(1.6, 0, 0), "CotoveloE": Vector3(-0.2, 0, 0), "PernaD": Vector3(-0.9, 0, 0), "PernaE": Vector3(0.7, 0, 0), "JoelhoE": Vector3(0.9, 0, 0)}, {"Quadril": Vector3(0, -0.12, 0)}],
		[0.25, {"Tronco": Vector3(-0.6, 0, 0), "BracoE": Vector3(1.7, 0, 0.3), "PernaD": Vector3(0.7, 0, 0), "PernaE": Vector3(-0.9, 0, 0), "JoelhoD": Vector3(0.9, 0, 0)}, {"Quadril": Vector3(0, -0.12, 0)}],
		[0.47, {"Tronco": Vector3(-0.2, 0, 0), "BracoE": Vector3(0.2, 0, -0.3), "CotoveloE": Vector3(1.4, 0, 0)}, {"Quadril": Vector3(0, -0.04, 0)}]])
	an("atacar", 0.4, false, [[0.0, {}], [0.12, {"BracoD": Vector3(-0.4, 0.3, 0.5), "Tronco": Vector3(0, 0.4, 0)}],
		[0.2, {"BracoD": Vector3(1.5, -0.2, -0.1), "CotoveloD": Vector3(-0.2, 0, 0), "Tronco": Vector3(-0.3, -0.3, 0)}], [0.4, {}]])

# ======================================================================
# 4. Cozinheiro Corrompido — chefe de cozinha grandão, cutelo e pilha de pratos
# ======================================================================

func _m_cozinheiro() -> void:
	humanoide({"quadril": 0.9, "coxa": 0.42, "canela": 0.42, "perna_l": 0.2, "tronco": Vector3(0.62, 0.62, 0.42), "curva": -0.05,
		"braco": 0.38, "antebraco": 0.36, "braco_l": 0.17, "mao": 0.17, "roupa": "branco_sujo", "calca": "cinza", "pe": "preto",
		"manga": "branco_sujo", "pele": "pele_roxa", "cabeca_rx": 0.0})
	# barriga, avental manchado, rachaduras roxas brilhando
	bx("Tronco", Vector3(0.66, 0.42, 0.48), Vector3(0, 0.2, -0.02), "branco_sujo")
	bx("Tronco", Vector3(0.48, 0.66, 0.03), Vector3(0, 0.12, -0.27), "vermelho")
	bx("Tronco", Vector3(0.14, 0.12, 0.02), Vector3(0.1, 0.2, -0.29), "mancha")
	bx("Tronco", Vector3(0.08, 0.1, 0.02), Vector3(-0.12, 0.0, -0.29), "mancha")
	bx("Tronco", Vector3(0.68, 0.05, 0.5), Vector3(0, 0.36, -0.02), "vermelho_esc")
	for i in 3:
		bx("Tronco", Vector3(0.05, 0.05, 0.02), Vector3(0.18, 0.46 - i * 0.12, -0.215), "preto")
	bx("Tronco", Vector3(0.04, 0.2, 0.02), Vector3(-0.2, 0.42, -0.215), "roxo_brilho", Vector3(0, 0, 0.4))
	bx("Tronco", Vector3(0.04, 0.12, 0.02), Vector3(-0.16, 0.3, -0.215), "roxo_brilho", Vector3(0, 0, -0.3))
	bx("Pescoco", Vector3(0.24, 0.12, 0.22), Vector3(0, 0.04, 0), "pele_roxa")
	bx("Pescoco", Vector3(0.36, 0.1, 0.3), Vector3(0, 0.02, 0), "vermelho") # lenço
	bx("Cabeca", Vector3(0.42, 0.36, 0.38), Vector3(0, 0.2, -0.02), "pele_roxa")
	par("Cabeca", Vector3(0.1, 0.06, 0.02), Vector3(0.1, 0.26, -0.215), "olho_roxo")
	bx("Cabeca", Vector3(0.36, 0.05, 0.03), Vector3(0, 0.32, -0.215), "barba", Vector3(0, 0, 0.0))
	bx("Cabeca", Vector3(0.36, 0.06, 0.03), Vector3(0, 0.14, -0.22), "barba") # bigode
	bx("Cabeca", Vector3(0.2, 0.04, 0.02), Vector3(0, 0.08, -0.215), "boca")
	bx("Cabeca", Vector3(0.08, 0.08, 0.08), Vector3(0, 0.2, -0.24), "pele_roxa")
	# chapéu de chef alto, meio murcho
	pv("Chapeu", "Cabeca", Vector3(0, 0.38, 0), Vector3(-0.08, 0, 0.1))
	bx("Chapeu", Vector3(0.44, 0.1, 0.4), Vector3(0, 0.05, 0), "branco")
	bx("Chapeu", Vector3(0.52, 0.34, 0.48), Vector3(0, 0.27, 0), "branco")
	bx("Chapeu", Vector3(0.3, 0.14, 0.3), Vector3(0.12, 0.46, 0.05), "branco")
	bx("Chapeu", Vector3(0.1, 0.1, 0.02), Vector3(-0.12, 0.2, -0.245), "mancha")
	# cutelo na direita, pilha de pratos na esquerda
	bx("MaoD", Vector3(0.05, 0.2, 0.05), Vector3(0, -0.12, 0), "madeira_esc")
	bx("MaoD", Vector3(0.04, 0.22, 0.3), Vector3(0, -0.3, -0.08), "panela")
	bx("MaoD", Vector3(0.045, 0.04, 0.3), Vector3(0, -0.42, -0.08), "panela_esc")
	pv("Pratos", "MaoE", Vector3(0, -0.12, -0.12))
	for k in 5:
		bx("Pratos", Vector3(0.34, 0.035, 0.34), Vector3(0, k * 0.045, 0), "branco")
	bx("Pratos", Vector3(0.12, 0.05, 0.12), Vector3(0, 0.25, 0), "carne")
	anims_humanoide(1.35, 0.35, 0.3)
	an("preparar", 0.6, true, [[0.0, {"BracoE": Vector3(1.0, 0, 0), "CotoveloE": Vector3(0.6, 0, 0), "BracoD": Vector3(2.6, 0, 0.2), "Tronco": Vector3(0.15, 0.2, 0), "Cabeca": Vector3(0.1, 0, 0)}],
		[0.3, {"BracoE": Vector3(1.05, 0, 0), "CotoveloE": Vector3(0.65, 0, 0), "BracoD": Vector3(2.75, 0, 0.25), "Tronco": Vector3(0.2, 0.25, 0), "Cabeca": Vector3(0.12, 0, 0)}],
		[0.6, {"BracoE": Vector3(1.0, 0, 0), "CotoveloE": Vector3(0.6, 0, 0), "BracoD": Vector3(2.6, 0, 0.2), "Tronco": Vector3(0.15, 0.2, 0), "Cabeca": Vector3(0.1, 0, 0)}]])
	# arremessa um prato (braço direito por cima)
	an("atacar", 0.5, false, [[0.0, {"BracoD": Vector3(2.6, 0, 0.2), "BracoE": Vector3(1.0, 0, 0), "CotoveloE": Vector3(0.6, 0, 0)}],
		[0.18, {"BracoD": Vector3(0.8, 0, -0.1), "Tronco": Vector3(-0.25, -0.25, 0), "BracoE": Vector3(1.0, 0, 0), "CotoveloE": Vector3(0.6, 0, 0)}], [0.5, {}]])
	# Chuva de Pratos: ergue a pilha e gira jogando
	an("chuva", 0.82, false, [[0.0, {}], [0.25, {"BracoD": Vector3(2.9, 0, 0.3), "BracoE": Vector3(2.9, 0, -0.3), "Tronco": Vector3(0.25, 0, 0), "Cabeca": Vector3(0.4, 0, 0)}],
		[0.45, {"BracoD": Vector3(2.4, 0, 0.9), "BracoE": Vector3(2.4, 0, -0.9), "Tronco": Vector3(0.1, 0.8, 0)}],
		[0.65, {"BracoD": Vector3(2.4, 0, 0.9), "BracoE": Vector3(2.4, 0, -0.9), "Tronco": Vector3(0.1, -0.8, 0)}], [0.82, {}]])

# ======================================================================
# 5. Guardião da Despensa — armadura de barril, elmo de panela, escudo de caixote e rolo de macarrão
# ======================================================================

func _m_guardiao_despensa() -> void:
	humanoide({"quadril": 0.92, "coxa": 0.42, "canela": 0.44, "perna_l": 0.22, "tronco": Vector3(0.66, 0.66, 0.44), "curva": 0.0,
		"braco": 0.38, "antebraco": 0.36, "braco_l": 0.2, "mao": 0.19, "roupa": "madeira", "calca": "couro", "pe": "ferro",
		"manga": "ferro", "antebraco_mat": "couro", "pele": "pele_humana_esc", "mao_mat": "couro", "braco_abre": 0.15})
	# armadura de barril com aros
	bx("Tronco", Vector3(0.72, 0.6, 0.5), Vector3(0, 0.32, 0), "madeira")
	for y in [0.1, 0.32, 0.56]:
		bx("Tronco", Vector3(0.74, 0.06, 0.52), Vector3(0, y, 0), "ferro")
	bx("Tronco", Vector3(0.18, 0.12, 0.02), Vector3(0, 0.33, -0.265), "ouro") # selo da despensa
	bx("Tronco", Vector3(0.1, 0.05, 0.03), Vector3(0, 0.36, -0.275), "pao")
	par("BracoD", Vector3(0.3, 0.14, 0.3), Vector3(0.02, 0.0, 0), "panela") # ombreiras de panela
	par("BracoD", Vector3(0.32, 0.04, 0.32), Vector3(0.02, -0.07, 0), "panela_esc")
	par("JoelhoD", Vector3(0.24, 0.1, 0.24), Vector3(0, 0.0, -0.02), "ferro")
	bx("Pescoco", Vector3(0.24, 0.1, 0.24), Vector3(0, 0.04, 0), "pele_humana_esc")
	bx("Cabeca", Vector3(0.38, 0.32, 0.36), Vector3(0, 0.16, 0), "pele_humana_esc")
	par("Cabeca", Vector3(0.08, 0.04, 0.02), Vector3(0.09, 0.17, -0.19), "olho")
	bx("Cabeca", Vector3(0.3, 0.1, 0.03), Vector3(0, 0.05, -0.19), "barba")
	# elmo: panela funda com viseira de escorredor
	pv("Elmo", "Cabeca", Vector3(0, 0.2, 0))
	bx("Elmo", Vector3(0.48, 0.3, 0.46), Vector3(0, 0.06, 0.0), "panela")
	bx("Elmo", Vector3(0.52, 0.05, 0.5), Vector3(0, -0.08, 0), "panela_esc")
	bx("Elmo", Vector3(0.44, 0.04, 0.03), Vector3(0, -0.04, -0.245), "panela_esc")
	for k in 4:
		bx("Elmo", Vector3(0.03, 0.12, 0.03), Vector3(-0.12 + k * 0.08, -0.07, -0.25), "panela_esc")
	par("Elmo", Vector3(0.06, 0.1, 0.18), Vector3(0.27, 0.1, 0), "panela_esc") # alças
	# escudo de caixote (braço esquerdo) com pão pintado
	pv("Escudo", "CotoveloE", Vector3(0.0, -0.2, -0.16), Vector3(0, -PI / 2, 0))
	bx("Escudo", Vector3(0.08, 0.9, 0.7), Vector3(0, 0, 0), "madeira")
	bx("Escudo", Vector3(0.1, 0.06, 0.72), Vector3(0, 0.32, 0), "ferro")
	bx("Escudo", Vector3(0.1, 0.06, 0.72), Vector3(0, -0.32, 0), "ferro")
	bx("Escudo", Vector3(0.1, 0.9, 0.06), Vector3(0, 0, 0.0), "madeira_esc", Vector3(0.7, 0, 0))
	bx("Escudo", Vector3(0.11, 0.18, 0.3), Vector3(-0.01, 0.0, 0), "pao")
	bx("Escudo", Vector3(0.115, 0.03, 0.22), Vector3(-0.01, 0.05, 0), "pao_claro")
	# rolo de macarrão gigante (direita)
	pv("Rolo", "MaoD", Vector3(0, -0.12, 0), Vector3(1.4, 0, 0))
	bx("Rolo", Vector3(0.18, 0.7, 0.18), Vector3(0, -0.3, 0), "madeira")
	bx("Rolo", Vector3(0.07, 0.16, 0.07), Vector3(0, 0.12, 0), "madeira_esc")
	bx("Rolo", Vector3(0.07, 0.16, 0.07), Vector3(0, -0.72, 0), "madeira_esc")
	anims_humanoide(1.45, 0.3, 0.2)
	an("parado", 2.0, true, [[0.0, {"BracoE": Vector3(0.7, 0, 0), "CotoveloE": Vector3(0.9, 0, 0)}, {"Quadril": Vector3.ZERO}],
		[1.0, {"BracoE": Vector3(0.75, 0, 0), "CotoveloE": Vector3(0.95, 0, 0), "Tronco": Vector3(-0.04, 0, 0), "Cabeca": Vector3(0, 0.15, 0)}, {"Quadril": Vector3(0, -0.02, 0)}],
		[2.0, {"BracoE": Vector3(0.7, 0, 0), "CotoveloE": Vector3(0.9, 0, 0)}, {"Quadril": Vector3.ZERO}]])
	an("preparar", 0.68, true, [[0.0, {"BracoD": Vector3(2.8, 0, 0.2), "CotoveloD": Vector3(0.6, 0, 0), "BracoE": Vector3(0.9, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Tronco": Vector3(0.2, 0.3, 0)}, {"Quadril": Vector3(0, -0.06, 0)}],
		[0.34, {"BracoD": Vector3(2.95, 0, 0.25), "CotoveloD": Vector3(0.7, 0, 0), "BracoE": Vector3(0.9, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Tronco": Vector3(0.25, 0.35, 0)}, {"Quadril": Vector3(0, -0.08, 0)}],
		[0.68, {"BracoD": Vector3(2.8, 0, 0.2), "CotoveloD": Vector3(0.6, 0, 0), "BracoE": Vector3(0.9, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Tronco": Vector3(0.2, 0.3, 0)}, {"Quadril": Vector3(0, -0.06, 0)}]])
	an("atacar", 0.5, false, [[0.0, {"BracoD": Vector3(2.8, 0, 0.2), "CotoveloD": Vector3(0.6, 0, 0), "BracoE": Vector3(0.9, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Tronco": Vector3(0.2, 0.3, 0)}],
		[0.15, {"BracoD": Vector3(0.7, 0, 0), "CotoveloD": Vector3(0.1, 0, 0), "BracoE": Vector3(0.9, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Tronco": Vector3(-0.4, -0.2, 0)}, {"Quadril": Vector3(0, -0.12, 0)}],
		[0.5, {"BracoE": Vector3(0.7, 0, 0), "CotoveloE": Vector3(0.9, 0, 0)}]])
	# Escudo de Alimentos: avança com o escudo na frente
	an("bloquear", 0.75, false, [[0.0, {"BracoE": Vector3(1.3, 0, 0.3), "CotoveloE": Vector3(0.4, 0, 0), "Tronco": Vector3(-0.2, -0.4, 0), "PernaE": Vector3(0.4, 0, 0), "JoelhoE": Vector3(0.4, 0, 0)}, {"Quadril": Vector3(0, -0.06, 0)}],
		[0.75, {"BracoE": Vector3(1.4, 0, 0.35), "CotoveloE": Vector3(0.35, 0, 0), "Tronco": Vector3(-0.25, -0.45, 0), "PernaE": Vector3(0.45, 0, 0), "JoelhoE": Vector3(0.45, 0, 0)}, {"Quadril": Vector3(0, -0.07, 0)}]])

# ======================================================================
# 6. Arremessador de Pães — padeiro barrigudo, avental de farinha, bandoleira de baguetes
# ======================================================================

func _m_padeiro() -> void:
	humanoide({"quadril": 0.75, "coxa": 0.36, "canela": 0.36, "perna_l": 0.16, "tronco": Vector3(0.48, 0.5, 0.34), "curva": 0.05,
		"braco": 0.32, "antebraco": 0.3, "braco_l": 0.13, "mao": 0.13, "roupa": "branco_sujo", "calca": "calca", "pe": "couro",
		"manga": "branco_sujo", "pele": "pele_humana", "braco_abre": 0.12})
	bx("Tronco", Vector3(0.52, 0.32, 0.42), Vector3(0, 0.16, -0.03), "branco_sujo") # barriga
	bx("Tronco", Vector3(0.4, 0.5, 0.03), Vector3(0, 0.12, -0.255), "juta") # avental
	bx("Tronco", Vector3(0.14, 0.1, 0.02), Vector3(0.08, 0.1, -0.27), "farinha")
	bx("Tronco", Vector3(0.2, 0.08, 0.02), Vector3(-0.06, 0.28, -0.27), "farinha")
	bx("Tronco", Vector3(0.06, 0.6, 0.04), Vector3(0.0, 0.26, -0.2), "couro", Vector3(0, 0, 0.7)) # bandoleira
	for k in 4:
		bx("Tronco", Vector3(0.05, 0.22, 0.05), Vector3(-0.17 + k * 0.11, 0.08 + k * 0.12, -0.23), "pao", Vector3(0, 0, 0.7))
	bx("Pescoco", Vector3(0.14, 0.08, 0.14), Vector3(0, 0.03, 0), "pele_humana")
	bx("Cabeca", Vector3(0.34, 0.3, 0.32), Vector3(0, 0.15, 0), "pele_humana")
	par("Cabeca", Vector3(0.07, 0.05, 0.02), Vector3(0.08, 0.18, -0.165), "olho_vermelho")
	bx("Cabeca", Vector3(0.3, 0.05, 0.03), Vector3(0, 0.22, -0.165), "barba")
	bx("Cabeca", Vector3(0.24, 0.05, 0.03), Vector3(0, 0.1, -0.17), "barba") # bigodão
	par("Cabeca", Vector3(0.06, 0.04, 0.03), Vector3(0.14, 0.085, -0.17), "barba")
	bx("Cabeca", Vector3(0.07, 0.07, 0.06), Vector3(0, 0.15, -0.19), "pele_humana_esc")
	bx("Cabeca", Vector3(0.14, 0.03, 0.02), Vector3(0, 0.06, -0.165), "boca")
	bx("Cabeca", Vector3(0.36, 0.08, 0.34), Vector3(0, 0.33, 0), "branco") # touca
	bx("Cabeca", Vector3(0.3, 0.16, 0.3), Vector3(0, 0.44, 0.0), "branco")
	bx("Cabeca", Vector3(0.12, 0.06, 0.02), Vector3(0.06, 0.4, -0.155), "farinha")
	# pão redondo na mão direita, pá de pão nas costas
	bx("MaoD", Vector3(0.24, 0.16, 0.22), Vector3(0, -0.14, -0.06), "pao")
	bx("MaoD", Vector3(0.18, 0.04, 0.03), Vector3(0, -0.07, -0.18), "pao_claro")
	bx("Tronco", Vector3(0.3, 0.3, 0.12), Vector3(0, 0.25, 0.22), "juta") # mochila de pães
	bx("Tronco", Vector3(0.06, 0.2, 0.06), Vector3(-0.06, 0.45, 0.22), "pao", Vector3(0, 0, 0.3))
	bx("Tronco", Vector3(0.06, 0.22, 0.06), Vector3(0.06, 0.46, 0.24), "pao", Vector3(0, 0, -0.2))
	anims_humanoide(1.05, 0.4, 0.35)
	an("preparar", 0.42, true, [[0.0, {"BracoD": Vector3(-0.8, 0, 0.3), "CotoveloD": Vector3(1.2, 0, 0), "Tronco": Vector3(0.15, 0.4, 0), "BracoE": Vector3(1.0, 0, -0.2)}],
		[0.21, {"BracoD": Vector3(-0.9, 0, 0.35), "CotoveloD": Vector3(1.3, 0, 0), "Tronco": Vector3(0.18, 0.45, 0), "BracoE": Vector3(1.05, 0, -0.2)}],
		[0.42, {"BracoD": Vector3(-0.8, 0, 0.3), "CotoveloD": Vector3(1.2, 0, 0), "Tronco": Vector3(0.15, 0.4, 0), "BracoE": Vector3(1.0, 0, -0.2)}]])
	an("arremesso", 0.53, false, [[0.0, {"BracoD": Vector3(-0.8, 0, 0.3), "CotoveloD": Vector3(1.2, 0, 0), "Tronco": Vector3(0.15, 0.4, 0)}],
		[0.12, {"BracoD": Vector3(3.0, 0, 0.1), "CotoveloD": Vector3(0.6, 0, 0), "Tronco": Vector3(0.2, 0.1, 0)}],
		[0.24, {"BracoD": Vector3(1.4, 0, -0.1), "CotoveloD": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.3, -0.35, 0)}], [0.53, {}]])
	lib.add_animation("atacar", lib.get_animation("arremesso").duplicate())

# ======================================================================
# 7. Mímico de Banquete — baú de comida com dentes, língua e perninhas
# ======================================================================

func _m_mimico() -> void:
	pv("Base", "Corpo", Vector3(0, 0.28, 0))
	bx("Base", Vector3(0.9, 0.5, 0.62), Vector3(0, 0.2, 0), "bau")
	for x in [-0.4, 0.4]:
		bx("Base", Vector3(0.08, 0.52, 0.64), Vector3(x, 0.2, 0), "ouro")
	bx("Base", Vector3(0.92, 0.06, 0.64), Vector3(0, -0.03, 0), "bau_esc")
	bx("Base", Vector3(0.12, 0.14, 0.04), Vector3(0, 0.38, -0.33), "ouro") # fechadura
	bx("Base", Vector3(0.05, 0.06, 0.02), Vector3(0, 0.36, -0.352), "preto")
	bx("Base", Vector3(0.8, 0.04, 0.54), Vector3(0, 0.45, 0), "boca")
	for i in 7:
		bx("Base", Vector3(0.07, 0.1, 0.06), Vector3(-0.33 + i * 0.11, 0.5, -0.27), "dente")
	pv("Lingua", "Base", Vector3(0, 0.46, 0.1))
	bx("Lingua", Vector3(0.24, 0.06, 0.4), Vector3(0, 0, -0.18), "lingua")
	bx("Lingua", Vector3(0.18, 0.06, 0.1), Vector3(0, 0.0, -0.36), "lingua")
	# tampa: pivô na dobradiça de trás
	pv("Tampa", "Base", Vector3(0, 0.45, 0.31))
	bx("Tampa", Vector3(0.9, 0.12, 0.62), Vector3(0, 0.06, -0.31), "bau")
	bx("Tampa", Vector3(0.82, 0.16, 0.54), Vector3(0, 0.18, -0.31), "bau")
	bx("Tampa", Vector3(0.6, 0.1, 0.4), Vector3(0, 0.3, -0.31), "bau_esc")
	for x in [-0.4, 0.4]:
		bx("Tampa", Vector3(0.08, 0.3, 0.64), Vector3(x, 0.14, -0.31), "ouro")
	for i in 6:
		bx("Tampa", Vector3(0.07, 0.1, 0.06), Vector3(-0.28 + i * 0.11, -0.04, -0.58), "dente")
	par("Tampa", Vector3(0.12, 0.08, 0.03), Vector3(0.18, 0.18, -0.62), "olho_vermelho")
	par("Tampa", Vector3(0.05, 0.08, 0.02), Vector3(0.18, 0.18, -0.635), "pupila")
	par("Tampa", Vector3(0.16, 0.04, 0.03), Vector3(0.18, 0.26, -0.62), "bau_esc", Vector3(0, 0, -0.35))
	# isca: comida em cima da tampa
	bx("Tampa", Vector3(0.14, 0.14, 0.14), Vector3(-0.15, 0.42, -0.35), "maca")
	bx("Tampa", Vector3(0.04, 0.06, 0.02), Vector3(-0.15, 0.51, -0.35), "folhinha")
	bx("Tampa", Vector3(0.36, 0.08, 0.1), Vector3(0.12, 0.38, -0.25), "pao", Vector3(0, 0.5, 0))
	bx("Tampa", Vector3(0.12, 0.12, 0.12), Vector3(0.05, 0.42, -0.42), "uva")
	# perninhas
	for p in [[0.32, -0.2, "D1"], [-0.32, -0.2, "E1"], [0.32, 0.2, "D2"], [-0.32, 0.2, "E2"]]:
		var nome: String = "Pe" + p[2]
		pv(nome, "Base", Vector3(p[0], 0.0, p[1]))
		bx(nome, Vector3(0.1, 0.3, 0.1), Vector3(0, -0.14, 0), "bau_esc")
		bx(nome, Vector3(0.14, 0.06, 0.18), Vector3(0, -0.27, -0.03), "unha")
	an("disfarce", 2.0, true, [[0.0, {}, {"Base": Vector3(0, -0.24, 0)}], [1.0, {"Tampa": Vector3(-0.03, 0, 0)}, {"Base": Vector3(0, -0.235, 0)}], [2.0, {}, {"Base": Vector3(0, -0.24, 0)}]])
	an("parado", 1.2, true, [[0.0, {"Tampa": Vector3(-0.25, 0, 0)}], [0.6, {"Tampa": Vector3(-0.4, 0, 0), "Lingua": Vector3(-0.15, 0, 0)}, {"Base": Vector3(0, 0.02, 0)}], [1.2, {"Tampa": Vector3(-0.25, 0, 0)}]])
	var w := []
	for i in 5:
		var s := sin(i / 4.0 * TAU)
		w.append([0.4 * i / 4.0, {"PeD1": Vector3(s * 0.7, 0, 0), "PeE2": Vector3(s * 0.7, 0, 0), "PeE1": Vector3(-s * 0.7, 0, 0), "PeD2": Vector3(-s * 0.7, 0, 0),
			"Tampa": Vector3(-0.3 - absf(s) * 0.25, 0, 0), "Base": Vector3(0, 0, s * 0.08), "Lingua": Vector3(-0.2, s * 0.3, 0)}, {"Base": Vector3(0, absf(s) * 0.06, 0)}])
	an("andar", 0.4, true, w)
	an("preparar", 0.44, true, [[0.0, {"Tampa": Vector3(-1.1, 0, 0), "Base": Vector3(0.15, 0, 0), "Lingua": Vector3(-0.4, 0, 0)}],
		[0.22, {"Tampa": Vector3(-1.25, 0, 0), "Base": Vector3(0.2, 0, 0), "Lingua": Vector3(-0.5, 0, 0)}, {"Base": Vector3(0, -0.03, 0)}],
		[0.44, {"Tampa": Vector3(-1.1, 0, 0), "Base": Vector3(0.15, 0, 0), "Lingua": Vector3(-0.4, 0, 0)}]])
	an("mordida", 0.44, false, [[0.0, {"Tampa": Vector3(-1.3, 0, 0), "Base": Vector3(0.2, 0, 0)}], [0.18, {"Tampa": Vector3(0.0, 0, 0), "Base": Vector3(-0.25, 0, 0)}, {"Base": Vector3(0, 0.15, -0.25)}],
		[0.44, {"Tampa": Vector3(-0.3, 0, 0)}]])
	lib.add_animation("atacar", lib.get_animation("mordida").duplicate())
	an("dano", 0.25, false, [[0.0, {}], [0.08, {"Tampa": Vector3(-0.7, 0, 0), "Base": Vector3(0.25, 0, 0.1)}], [0.25, {}]])
	an("morrer", 0.6, false, [[0.0, {}], [0.25, {"Tampa": Vector3(-2.2, 0, 0), "Lingua": Vector3(0.4, 0, 0), "Base": Vector3(0, 0, 0.3)}, {"Base": Vector3(0, -0.05, 0)}],
		[0.6, {"Tampa": Vector3(-2.0, 0, 0), "Lingua": Vector3(0.6, 0, 0), "Base": Vector3(0, 0, 1.3), "PeD1": Vector3(0.6, 0, 0), "PeE1": Vector3(-0.5, 0, 0)}, {"Base": Vector3(0.1, -0.1, 0)}]])

# ======================================================================
# 8. Mestre da Despensa — guardião do Ato 1 (chef robusto, armadura de utensílios, escudo e panela pesada)
# ======================================================================

func _m_mestre_despensa() -> void:
	humanoide({"quadril": 1.05, "coxa": 0.48, "canela": 0.5, "perna_l": 0.28, "tronco": Vector3(0.9, 0.8, 0.56), "curva": -0.05,
		"braco": 0.46, "antebraco": 0.44, "braco_l": 0.26, "mao": 0.24, "roupa": "branco_sujo", "calca": "couro", "pe": "ferro",
		"manga": "branco_sujo", "antebraco_mat": "pele_humana_esc", "pele": "pele_humana_esc", "mao_mat": "couro", "braco_abre": 0.22})
	# avental vermelho com coroa, peitoral e ombreiras de utensílios
	bx("Tronco", Vector3(0.94, 0.5, 0.6), Vector3(0, 0.3, -0.01), "branco_sujo")
	bx("Tronco", Vector3(0.7, 0.92, 0.04), Vector3(0, 0.3, -0.31), "vermelho")
	bx("Tronco", Vector3(0.72, 0.05, 0.05), Vector3(0, 0.0, -0.32), "vermelho_esc")
	bx("Tronco", Vector3(0.2, 0.06, 0.02), Vector3(0, 0.5, -0.335), "ouro") # coroa
	for k in 3:
		bx("Tronco", Vector3(0.05, 0.08, 0.02), Vector3(-0.07 + k * 0.07, 0.56, -0.335), "ouro")
	bx("Tronco", Vector3(0.14, 0.24, 0.03), Vector3(0.22, 0.05, -0.34), "branco") # pano de prato pendurado
	bx("Tronco", Vector3(0.96, 0.08, 0.62), Vector3(0, 0.02, 0), "couro") # cinto
	bx("Tronco", Vector3(0.14, 0.12, 0.04), Vector3(0, 0.02, -0.33), "ouro")
	bx("Tronco", Vector3(0.05, 0.42, 0.03), Vector3(-0.32, -0.1, -0.33), "panela", Vector3(0, 0, 0.2)) # concha
	bx("Tronco", Vector3(0.14, 0.1, 0.14), Vector3(-0.36, -0.32, -0.33), "panela")
	bx("Tronco", Vector3(0.05, 0.36, 0.03), Vector3(0.38, -0.1, -0.33), "panela", Vector3(0, 0, -0.15)) # batedor
	for k in 3:
		bx("Tronco", Vector3(0.02, 0.18, 0.1 - k * 0.025), Vector3(0.41, -0.34, -0.33), "panela")
	# ombreira direita: espátula + escorredor; esquerda: tampa de panela
	bx("BracoD", Vector3(0.38, 0.16, 0.4), Vector3(0.03, 0.02, 0), "panela")
	bx("BracoD", Vector3(0.06, 0.4, 0.22), Vector3(0.14, 0.24, 0), "panela_esc", Vector3(0, 0, -0.4))
	for k in 3:
		bx("BracoD", Vector3(0.065, 0.04, 0.03), Vector3(0.2, 0.32 + k * 0.05, -0.06 + k * 0.06), "preto", Vector3(0, 0, -0.4))
	bx("BracoE", Vector3(0.42, 0.08, 0.42), Vector3(-0.03, 0.05, 0), "cobre")
	bx("BracoE", Vector3(0.12, 0.06, 0.12), Vector3(-0.03, 0.12, 0), "madeira_esc")
	par("CotoveloD", Vector3(0.3, 0.16, 0.3), Vector3(0, -0.3, 0), "ferro") # braçadeiras
	par("JoelhoD", Vector3(0.32, 0.14, 0.32), Vector3(0, 0.0, -0.02), "ferro")
	par("JoelhoD", Vector3(0.34, 0.12, 0.44), Vector3(0, -0.44, -0.06), "ferro")
	bx("Pescoco", Vector3(0.3, 0.1, 0.3), Vector3(0, 0.04, 0), "pele_humana_esc")
	# cabeça: barba cheia, sobrancelhas grossas, olhos bravos, cicatriz
	bx("Cabeca", Vector3(0.48, 0.42, 0.44), Vector3(0, 0.22, 0), "pele_humana_esc")
	bx("Cabeca", Vector3(0.5, 0.24, 0.12), Vector3(0, 0.07, -0.2), "barba")
	bx("Cabeca", Vector3(0.36, 0.1, 0.1), Vector3(0, -0.06, -0.2), "barba")
	par("Cabeca", Vector3(0.08, 0.22, 0.4), Vector3(0.24, 0.16, 0.0), "barba")
	bx("Cabeca", Vector3(0.24, 0.04, 0.02), Vector3(0, 0.12, -0.265), "boca")
	par("Cabeca", Vector3(0.12, 0.05, 0.02), Vector3(0.11, 0.3, -0.225), "olho")
	par("Cabeca", Vector3(0.05, 0.05, 0.01), Vector3(0.1, 0.3, -0.235), "pupila")
	par("Cabeca", Vector3(0.16, 0.05, 0.04), Vector3(0.11, 0.36, -0.23), "barba", Vector3(0, 0, -0.25))
	bx("Cabeca", Vector3(0.1, 0.1, 0.08), Vector3(0, 0.24, -0.25), "pele_humana")
	bx("Cabeca", Vector3(0.03, 0.14, 0.02), Vector3(-0.15, 0.3, -0.225), "mancha", Vector3(0, 0, 0.3))
	# chapéu de chef alto
	pv("Chapeu", "Cabeca", Vector3(0, 0.44, 0))
	bx("Chapeu", Vector3(0.5, 0.12, 0.46), Vector3(0, 0.06, 0), "branco")
	bx("Chapeu", Vector3(0.62, 0.36, 0.58), Vector3(0, 0.3, 0), "branco")
	bx("Chapeu", Vector3(0.4, 0.16, 0.4), Vector3(-0.1, 0.5, 0.05), "branco")
	bx("Chapeu", Vector3(0.52, 0.04, 0.48), Vector3(0, 0.12, 0), "vermelho")
	# escudo de madeira com pão e louros (esquerda)
	pv("Escudo", "CotoveloE", Vector3(0.0, -0.26, -0.22), Vector3(0, -PI / 2, 0))
	bx("Escudo", Vector3(0.1, 1.2, 0.9), Vector3(0, 0, 0), "madeira")
	for y in [-0.5, 0.5]:
		bx("Escudo", Vector3(0.12, 0.08, 0.92), Vector3(0, y, 0), "ferro")
	for z in [-0.4, 0.4]:
		bx("Escudo", Vector3(0.12, 1.22, 0.08), Vector3(0, 0, z), "ferro")
	bx("Escudo", Vector3(0.12, 0.26, 0.42), Vector3(-0.01, 0.02, 0), "pao")
	bx("Escudo", Vector3(0.125, 0.04, 0.3), Vector3(-0.01, 0.08, 0), "pao_claro")
	bx("Escudo", Vector3(0.125, 0.04, 0.3), Vector3(-0.01, -0.02, 0), "pao_claro")
	for k in 4:
		bx("Escudo", Vector3(0.12, 0.08, 0.05), Vector3(-0.01, -0.28 + k * 0.12, -0.28 + k * 0.03), "ouro", Vector3(0.5, 0, 0))
		bx("Escudo", Vector3(0.12, 0.08, 0.05), Vector3(-0.01, -0.28 + k * 0.12, 0.28 - k * 0.03), "ouro", Vector3(-0.5, 0, 0))
	# panela pesada como marreta (direita)
	pv("PanelaArma", "MaoD", Vector3(0, -0.14, 0), Vector3(1.3, 0, 0))
	bx("PanelaArma", Vector3(0.09, 0.6, 0.09), Vector3(0, -0.25, 0), "madeira_esc")
	bx("PanelaArma", Vector3(0.6, 0.46, 0.6), Vector3(0, -0.74, 0), "panela")
	bx("PanelaArma", Vector3(0.64, 0.06, 0.64), Vector3(0, -0.52, 0), "panela_esc")
	bx("PanelaArma", Vector3(0.64, 0.06, 0.64), Vector3(0, -0.94, 0), "panela_esc")
	bx("PanelaArma", Vector3(0.2, 0.06, 0.62), Vector3(0.0, -0.6, 0), "mancha")
	anims_humanoide(1.5, 0.28, 0.2)
	an("parado", 2.4, true, [[0.0, {"BracoE": Vector3(0.6, 0, 0), "CotoveloE": Vector3(0.9, 0, 0), "BracoD": Vector3(0.2, 0, 0.1)}, {"Quadril": Vector3.ZERO}],
		[1.2, {"BracoE": Vector3(0.65, 0, 0), "CotoveloE": Vector3(0.95, 0, 0), "BracoD": Vector3(0.25, 0, 0.12), "Tronco": Vector3(0.06, 0, 0), "Cabeca": Vector3(-0.05, 0.2, 0)}, {"Quadril": Vector3(0, -0.025, 0)}],
		[2.4, {"BracoE": Vector3(0.6, 0, 0), "CotoveloE": Vector3(0.9, 0, 0), "BracoD": Vector3(0.2, 0, 0.1)}, {"Quadril": Vector3.ZERO}]])
	an("preparar", 0.8, true, [[0.0, {"BracoD": Vector3(2.9, 0, 0.15), "CotoveloD": Vector3(0.5, 0, 0), "BracoE": Vector3(0.8, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Tronco": Vector3(0.25, 0.25, 0), "Cabeca": Vector3(0.15, 0, 0)}, {"Quadril": Vector3(0, -0.05, 0)}],
		[0.4, {"BracoD": Vector3(3.05, 0, 0.2), "CotoveloD": Vector3(0.6, 0, 0), "BracoE": Vector3(0.8, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Tronco": Vector3(0.3, 0.3, 0), "Cabeca": Vector3(0.2, 0, 0)}, {"Quadril": Vector3(0, -0.08, 0)}],
		[0.8, {"BracoD": Vector3(2.9, 0, 0.15), "CotoveloD": Vector3(0.5, 0, 0), "BracoE": Vector3(0.8, 0, 0), "CotoveloE": Vector3(1.0, 0, 0), "Tronco": Vector3(0.25, 0.25, 0), "Cabeca": Vector3(0.15, 0, 0)}, {"Quadril": Vector3(0, -0.05, 0)}]])
	an("atacar", 0.6, false, [[0.0, {"BracoD": Vector3(2.9, 0, 0.15), "CotoveloD": Vector3(0.5, 0, 0), "Tronco": Vector3(0.25, 0.25, 0)}],
		[0.18, {"BracoD": Vector3(0.9, -0.3, -0.2), "CotoveloD": Vector3(0.1, 0, 0), "Tronco": Vector3(-0.35, -0.35, 0)}, {"Quadril": Vector3(0, -0.1, 0)}], [0.6, {}]])
	# Pancada de Panela: as duas mãos, de cima até o chão
	an("pisao", 0.7, false, [[0.0, {"BracoD": Vector3(3.0, 0, 0.0), "BracoE": Vector3(2.2, 0, -0.1), "CotoveloD": Vector3(0.6, 0, 0), "Tronco": Vector3(0.3, 0, 0), "Cabeca": Vector3(0.3, 0, 0)}],
		[0.2, {"BracoD": Vector3(0.6, 0, -0.1), "BracoE": Vector3(0.8, 0, 0.0), "CotoveloD": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.7, 0, 0), "PernaD": Vector3(-0.5, 0, 0), "JoelhoD": Vector3(0.9, 0, 0), "PernaE": Vector3(0.4, 0, 0), "JoelhoE": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.22, 0)}],
		[0.45, {"BracoD": Vector3(0.6, 0, -0.1), "BracoE": Vector3(0.8, 0, 0.0), "Tronco": Vector3(-0.7, 0, 0), "PernaD": Vector3(-0.5, 0, 0), "JoelhoD": Vector3(0.9, 0, 0), "PernaE": Vector3(0.4, 0, 0), "JoelhoE": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.22, 0)}],
		[0.7, {}]])
	lib.add_animation("pancada", lib.get_animation("pisao").duplicate())
	# Escudo da Despensa: planta o escudo na frente
	an("bloquear", 0.75, false, [[0.0, {}], [0.2, {"BracoE": Vector3(1.4, 0, 0.45), "CotoveloE": Vector3(0.3, 0, 0), "Tronco": Vector3(-0.15, -0.35, 0), "PernaE": Vector3(0.5, 0, 0), "JoelhoE": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}],
		[0.75, {"BracoE": Vector3(1.45, 0, 0.5), "CotoveloE": Vector3(0.3, 0, 0), "Tronco": Vector3(-0.18, -0.38, 0), "PernaE": Vector3(0.55, 0, 0), "JoelhoE": Vector3(0.55, 0, 0)}, {"Quadril": Vector3(0, -0.12, 0)}]])
	var esc := {"BracoE": Vector3(1.45, 0, 0.5), "CotoveloE": Vector3(0.3, 0, 0), "Tronco": Vector3(-0.18, -0.38, 0), "PernaE": Vector3(0.55, 0, 0), "JoelhoE": Vector3(0.55, 0, 0), "BracoD": Vector3(0.3, 0, 0.3)}
	var esc2 := esc.duplicate()
	esc2["Tronco"] = Vector3(-0.22, -0.4, 0)
	an("escudo_prep", 0.6, true, [[0.0, esc, {"Quadril": Vector3(0, -0.12, 0)}], [0.3, esc2, {"Quadril": Vector3(0, -0.14, 0)}], [0.6, esc, {"Quadril": Vector3(0, -0.12, 0)}]])
	# fim do escudo: empurrão com o escudo
	an("escudo", 0.5, false, [[0.0, esc, {"Quadril": Vector3(0, -0.12, 0)}],
		[0.12, {"BracoE": Vector3(1.6, 0, 0.2), "CotoveloE": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.35, 0.1, 0), "PernaE": Vector3(0.7, 0, 0), "JoelhoE": Vector3(0.3, 0, 0)}, {"Quadril": Vector3(0, -0.1, -0.2)}],
		[0.5, {}, {}]])
	var up := {"BracoD": Vector3(3.0, 0, 0.0), "BracoE": Vector3(2.2, 0, -0.1), "CotoveloD": Vector3(0.6, 0, 0), "Tronco": Vector3(0.3, 0, 0), "Cabeca": Vector3(0.3, 0, 0)}
	var up2 := up.duplicate()
	up2["Tronco"] = Vector3(0.36, 0.05, 0)
	up2["BracoD"] = Vector3(3.08, 0, 0.05)
	an("pancada_prep", 0.3, true, [[0.0, up], [0.15, up2], [0.3, up]])
	# Chuva do Banquete: ergue a panela e espalha pratos
	an("chuva", 0.8, false, [[0.0, {}], [0.25, {"BracoD": Vector3(3.0, 0, 0.4), "BracoE": Vector3(2.2, 0, -0.6), "Tronco": Vector3(0.3, 0, 0), "Cabeca": Vector3(0.5, 0, 0)}],
		[0.5, {"BracoD": Vector3(2.6, 0, 1.0), "BracoE": Vector3(2.0, 0, -0.9), "Tronco": Vector3(0.15, 0.7, 0)}], [0.8, {}]])
	# Reforço da Cozinha: chama ajuda batendo a panela no escudo
	an("invocar", 0.9, false, [[0.0, {}], [0.2, {"BracoD": Vector3(1.6, 0, -0.6), "BracoE": Vector3(1.3, 0, 0.5), "CotoveloE": Vector3(0.6, 0, 0), "Cabeca": Vector3(0.5, 0, 0)}],
		[0.35, {"BracoD": Vector3(1.2, 0, -0.9), "BracoE": Vector3(1.3, 0, 0.5), "CotoveloE": Vector3(0.6, 0, 0), "Cabeca": Vector3(0.55, 0, 0)}],
		[0.5, {"BracoD": Vector3(1.6, 0, -0.6), "BracoE": Vector3(1.3, 0, 0.5), "CotoveloE": Vector3(0.6, 0, 0), "Cabeca": Vector3(0.5, 0, 0)}],
		[0.65, {"BracoD": Vector3(1.2, 0, -0.9), "BracoE": Vector3(1.3, 0, 0.5), "CotoveloE": Vector3(0.6, 0, 0), "Cabeca": Vector3(0.6, 0, 0)}], [0.9, {}]])
	# morte de chefe: cai de joelhos e tomba de costas
	an("morrer", 1.4, false, [[0.0, {}, {}],
		[0.5, {"JoelhoD": Vector3(1.5, 0, 0), "JoelhoE": Vector3(1.5, 0, 0), "PernaD": Vector3(-1.3, 0, 0), "PernaE": Vector3(-1.3, 0, 0), "Tronco": Vector3(0.1, 0, 0), "BracoD": Vector3(0.1, 0, 0.4), "BracoE": Vector3(0.1, 0, -0.4), "Cabeca": Vector3(0.4, 0, 0)}, {"Corpo": Vector3(0, -0.55, 0)}],
		[0.9, {"JoelhoD": Vector3(1.5, 0, 0), "JoelhoE": Vector3(1.5, 0, 0), "PernaD": Vector3(-1.3, 0, 0), "PernaE": Vector3(-1.3, 0, 0), "Tronco": Vector3(0.3, 0, 0), "BracoD": Vector3(0.1, 0, 0.6), "BracoE": Vector3(0.1, 0, -0.6), "Cabeca": Vector3(0.6, 0, 0)}, {"Corpo": Vector3(0, -0.55, 0)}],
		[1.4, {"Corpo": Vector3(1.45, 0, 0), "JoelhoD": Vector3(0.4, 0, 0), "JoelhoE": Vector3(0.4, 0, 0), "BracoD": Vector3(0.3, 0, 1.2), "BracoE": Vector3(0.3, 0, -1.2), "Cabeca": Vector3(0.2, 0, 0)}, {"Corpo": Vector3(0, 0.25, 0.3)}]])
