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
	for id in ["catador", "faminto", "ladrao", "cozinheiro", "guardiao_despensa", "padeiro", "mimico", "mestre_despensa",
			"corredor", "armadilhador", "desafiador", "gladiador", "apoiador", "atirador", "campeao_arena", "mestre_competicoes",
			"sentinela", "escudeiro", "arremessador", "garcom", "carrasco", "vigia", "campeao_coliseu", "clone_devorador",
			"rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador", "curador"]:
		if so != "" and not id in so.split(","):
			continue
		_begin(id)
		call("_m_" + id)
		if id in ILHA2:
			_completa_trilhas()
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
	# Ato 2 · A Floresta da Competição
	"pele_bronze": [Color(0.66, 0.42, 0.3), 0.06, "pele"], "pele_bronze_esc": [Color(0.5, 0.3, 0.22), 0.05, "pele"],
	"pele_musgo": [Color(0.48, 0.55, 0.38), 0.07, "pele"], "pele_musgo_esc": [Color(0.34, 0.4, 0.27), 0.06, "pele"],
	"pele_palida": [Color(0.8, 0.74, 0.68), 0.05, "pele"], "pele_lilas": [Color(0.62, 0.52, 0.66), 0.06, "pele"],
	"camisa_corrida": [Color(0.82, 0.2, 0.16), 0.05, "trama"], "numero": [Color(0.97, 0.95, 0.9), 0.02, "liso"],
	"short": [Color(0.14, 0.13, 0.16), 0.04, "trama"], "faixa": [Color(0.9, 0.86, 0.74), 0.06, "listra"],
	"cabelo_selvagem": [Color(0.16, 0.1, 0.08), 0.06, "trama"], "pintura": [Color(0.95, 0.95, 0.92), 0.03, "liso"],
	"folhagem": [Color(0.28, 0.48, 0.2), 0.12, "trama"], "folhagem_esc": [Color(0.18, 0.32, 0.14), 0.1, "trama"],
	"folha_seca": [Color(0.62, 0.48, 0.2), 0.1, "trama"], "mascara_madeira": [Color(0.7, 0.55, 0.34), 0.06, "listra"],
	"olho_laranja": [Color(1.0, 0.55, 0.1), 0.03, "brilho"], "olho_lima": [Color(0.6, 1.0, 0.2), 0.03, "brilho"],
	"olho_ouro": [Color(1.0, 0.82, 0.3), 0.03, "brilho"], "espinho": [Color(0.75, 0.72, 0.64), 0.05, "metal"],
	"tabardo": [Color(0.66, 0.1, 0.14), 0.05, "trama"], "tabardo_ouro": [Color(0.92, 0.72, 0.22), 0.05, "trama"],
	"prata": [Color(0.78, 0.8, 0.84), 0.05, "metal"], "pena_vermelha": [Color(0.9, 0.18, 0.16), 0.06, "listra"],
	"ferrugem": [Color(0.5, 0.36, 0.28), 0.08, "metal"], "ferro_esc": [Color(0.24, 0.24, 0.27), 0.05, "metal"],
	"tanga": [Color(0.46, 0.2, 0.16), 0.06, "trama"], "atadura": [Color(0.84, 0.8, 0.68), 0.06, "listra"],
	"roxo_claro": [Color(0.58, 0.34, 0.74), 0.06, "trama"], "roxo_esc": [Color(0.26, 0.12, 0.36), 0.05, "trama"],
	"orbe": [Color(0.82, 0.45, 1.0), 0.03, "brilho"], "verde_capa": [Color(0.16, 0.3, 0.2), 0.05, "trama"],
	"couro_esc": [Color(0.26, 0.17, 0.11), 0.05, "pele"], "flecha_veneno": [Color(0.55, 1.0, 0.2), 0.03, "brilho"],
	"bronze": [Color(0.72, 0.5, 0.26), 0.06, "metal"], "bronze_esc": [Color(0.48, 0.32, 0.16), 0.05, "metal"],
	"capa_vermelha": [Color(0.58, 0.08, 0.1), 0.05, "trama"], "louro": [Color(0.55, 0.72, 0.2), 0.05, "liso"],
	"lamina": [Color(0.86, 0.88, 0.92), 0.04, "metal"],
	"armadura_escura": [Color(0.2, 0.17, 0.26), 0.05, "metal"], "armadura_roxa": [Color(0.38, 0.18, 0.5), 0.05, "metal"],
	"ouro_gasto": [Color(0.74, 0.58, 0.24), 0.08, "metal"], "capa_roxa": [Color(0.3, 0.1, 0.4), 0.05, "trama"],
	"lamina_larga": [Color(0.66, 0.68, 0.74), 0.05, "metal"],
	# Ato 3: coliseu
	"guarda_vermelho": [Color(0.55, 0.12, 0.12), 0.05, "trama"], "guarda_ouro": [Color(0.85, 0.7, 0.3), 0.06, "metal"],
	"aco": [Color(0.6, 0.62, 0.66), 0.05, "metal"], "aco_esc": [Color(0.36, 0.37, 0.4), 0.05, "metal"],
	"brasa": [Color(1.0, 0.45, 0.1), 0.03, "brilho"], "fuligem": [Color(0.2, 0.17, 0.16), 0.06, "trama"],
	"avental": [Color(0.86, 0.84, 0.78), 0.05, "trama"], "avental_sujo": [Color(0.6, 0.5, 0.42), 0.06, "trama"],
	"sangue_molho": [Color(0.55, 0.1, 0.08), 0.04, "liso"], "capuz": [Color(0.16, 0.14, 0.16), 0.05, "trama"],
	"azul_noite": [Color(0.22, 0.24, 0.36), 0.05, "trama"], "lente": [Color(0.05, 0.05, 0.08), 0.02, "liso"],
	"pele_devorador": [Color(0.42, 0.26, 0.5), 0.07, "pele"], "pele_devorador_esc": [Color(0.28, 0.16, 0.36), 0.06, "pele"],
	"barriga": [Color(0.62, 0.42, 0.62), 0.06, "pele"], "fome": [Color(1.0, 0.25, 0.55), 0.03, "brilho"],
	# Clone do Devorador (v57): as cores do Devorador herói + a pele de cópia que aparece na fase 2
	"dev_pele": [Color(0.88, 0.65, 0.5), 0.05, "pele"], "dev_pele_esc": [Color(0.74, 0.52, 0.4), 0.05, "pele"],
	"dev_cabelo": [Color(0.24, 0.16, 0.11), 0.08, "trama"], "dev_cabelo_esc": [Color(0.16, 0.1, 0.07), 0.07, "trama"],
	"dev_camisa": [Color(0.98, 0.56, 0.2), 0.06, "trama"], "dev_camisa_esc": [Color(0.86, 0.44, 0.14), 0.06, "trama"],
	"dev_pança": [Color(0.74, 0.12, 0.12), 0.05, "trama"], "dev_faixa": [Color(0.12, 0.11, 0.12), 0.04, "trama"],
	"dev_calca": [Color(0.3, 0.3, 0.35), 0.06, "trama"], "dev_tenis": [Color(0.1, 0.1, 0.11), 0.04, "liso"],
	"dev_sola": [Color(0.98, 0.55, 0.18), 0.04, "liso"], "dev_munhequeira": [Color(0.16, 0.22, 0.4), 0.05, "trama"],
	"dev_reflexo": [Color(0.75, 0.85, 1.0), 0.02, "brilho"], "dev_armacao": [Color(0.18, 0.18, 0.2), 0.03, "metal"],
	"clone_pele": [Color(0.56, 0.5, 0.64), 0.07, "pele"], "clone_pele_esc": [Color(0.4, 0.34, 0.5), 0.06, "pele"],
	"clone_costura": [Color(0.18, 0.08, 0.22), 0.03, "liso"], "clone_olho": [Color(1.0, 0.18, 0.2), 0.03, "brilho"],
	# Ilha 2 · A Ilha do Rascunho
	"papel": [Color(0.9, 0.89, 0.86), 0.04, "trama"], "papel_esc": [Color(0.72, 0.72, 0.72), 0.05, "trama"],
	"grafite": [Color(0.22, 0.22, 0.25), 0.04, "listra"], "grafite_claro": [Color(0.48, 0.48, 0.52), 0.05, "listra"],
	"borracha_rosa": [Color(0.95, 0.56, 0.62), 0.04, "pele"], "borracha_azul": [Color(0.3, 0.45, 0.85), 0.04, "pele"],
	"cerdas": [Color(0.52, 0.52, 0.54), 0.1, "listra"], "cerdas_tinta": [Color(0.34, 0.34, 0.38), 0.06, "listra"],
	"cabo_vermelho": [Color(0.72, 0.18, 0.16), 0.04, "liso"], "virola": [Color(0.75, 0.76, 0.8), 0.04, "metal"],
	"moldura_ouro": [Color(0.86, 0.66, 0.26), 0.07, "listra"], "moldura_ouro_esc": [Color(0.6, 0.42, 0.16), 0.06, "listra"],
	"tela": [Color(0.95, 0.94, 0.9), 0.03, "trama"], "tela_sombra": [Color(0.12, 0.1, 0.14), 0.02, "liso"],
	"tinta_azul": [Color(0.25, 0.5, 0.95), 0.05, "liso"], "tinta_rosa": [Color(0.95, 0.3, 0.6), 0.05, "liso"],
	"tinta_amarela": [Color(1.0, 0.82, 0.2), 0.05, "liso"], "tinta_verde": [Color(0.3, 0.8, 0.35), 0.05, "liso"],
	"tinta_vermelha": [Color(0.9, 0.18, 0.15), 0.05, "liso"], "tinta_brilho": [Color(0.6, 0.85, 1.0), 0.03, "brilho"],
	"copia_magenta": [Color(0.88, 0.28, 0.72), 0.05, "pele"], "copia_ciano": [Color(0.2, 0.82, 0.82), 0.05, "pele"],
	"copia_roupa": [Color(0.5, 0.48, 0.55), 0.05, "trama"], "olho_rosa": [Color(1.0, 0.4, 0.85), 0.03, "brilho"],
	"aco_apontador": [Color(0.5, 0.53, 0.6), 0.05, "metal"], "lamina_apont": [Color(0.86, 0.88, 0.92), 0.03, "metal"],
	"lapis_amarelo": [Color(0.98, 0.78, 0.22), 0.05, "listra"], "madeira_lapis": [Color(0.9, 0.72, 0.5), 0.05, "listra"],
	"terno_curador": [Color(0.26, 0.22, 0.34), 0.04, "trama"], "terno_curador_esc": [Color(0.16, 0.13, 0.22), 0.04, "trama"],
	"colete_curador": [Color(0.5, 0.12, 0.2), 0.04, "listra"], "pele_cera": [Color(0.86, 0.82, 0.76), 0.03, "pele"],
	"monoculo": [Color(0.7, 0.95, 1.0), 0.02, "brilho"], "olho_ouro2": [Color(1.0, 0.8, 0.3), 0.03, "brilho"],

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
	f.store_string(JSON.stringify({"escala": ESCALA_CFG.get(id, 1.0), "rotacao_y": 0, "altura": 0.0}))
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

# ######################################################################
# ATO 2 · A Floresta da Competição — cada um com silhueta e cor próprias
# ######################################################################

## Olhos brilhando (par) numa cabeça.
func _olhos(piv: String, x: float, y: float, z: float, mat: String, w := 0.08, h := 0.045) -> void:
	par(piv, Vector3(w, h, 0.02), Vector3(x, y, z), mat)

# ======================================================================
# 8. Corredor Selvagem — velocista feroz: magro, curvado pra frente, camisa de corrida rasgada com número,
#    faixa vermelha na testa com pontas voando, cabelo espetado, pintura de guerra e pés descalços
# ======================================================================

func _m_corredor() -> void:
	humanoide({"quadril": 0.84, "coxa": 0.44, "canela": 0.44, "perna_l": 0.12, "tronco": Vector3(0.36, 0.44, 0.22), "curva": -0.4,
		"braco": 0.38, "antebraco": 0.38, "braco_l": 0.09, "mao": 0.12, "roupa": "camisa_corrida", "calca": "short", "canela_mat": "pele_bronze",
		"pe": "pele_bronze_esc", "manga": "pele_bronze", "pele": "pele_bronze", "mao_mat": "faixa", "cabeca_rx": 0.45, "pescoco_z": -0.05, "braco_rx": 0.3})
	# camisa rasgada com o número 7, barriga à mostra, short com listra
	bx("Tronco", Vector3(0.2, 0.22, 0.02), Vector3(0, 0.28, -0.115), "numero")
	bx("Tronco", Vector3(0.04, 0.14, 0.025), Vector3(0.03, 0.27, -0.125), "camisa_corrida", Vector3(0, 0, -0.35))
	bx("Tronco", Vector3(0.12, 0.035, 0.025), Vector3(-0.01, 0.33, -0.125), "camisa_corrida")
	bx("Tronco", Vector3(0.3, 0.1, 0.02), Vector3(0, 0.05, -0.112), "pele_bronze")
	for i in 4:
		bx("Tronco", Vector3(0.07, 0.06 + (i % 2) * 0.05, 0.23), Vector3(-0.13 + i * 0.087, 0.1 - (i % 2) * 0.02, 0), "camisa_corrida")
	par("PernaD", Vector3(0.025, 0.2, 0.14), Vector3(0.065, -0.1, 0), "numero")
	par("JoelhoD", Vector3(0.14, 0.05, 0.14), Vector3(0, -0.3, 0), "faixa") # tornozeleira
	par("Tronco", Vector3(0.1, 0.06, 0.1), Vector3(0.25, 0.4, 0), "faixa") # ombro enfaixado
	bx("Pescoco", Vector3(0.1, 0.1, 0.1), Vector3(0, 0.03, 0), "pele_bronze")
	# cabeça estreita e comprida, maxilar pra frente, dentes cerrados
	bx("Cabeca", Vector3(0.3, 0.3, 0.32), Vector3(0, 0.15, -0.04), "pele_bronze")
	bx("Cabeca", Vector3(0.26, 0.1, 0.12), Vector3(0, 0.03, -0.2), "pele_bronze_esc")
	bx("Cabeca", Vector3(0.2, 0.03, 0.02), Vector3(0, 0.04, -0.262), "boca")
	for i in 5:
		bx("Cabeca", Vector3(0.03, 0.03, 0.02), Vector3(-0.08 + i * 0.04, 0.05, -0.268), "dente")
	_olhos("Cabeca", 0.075, 0.19, -0.205, "olho_laranja", 0.08, 0.035)
	par("Cabeca", Vector3(0.02, 0.12, 0.02), Vector3(0.11, 0.13, -0.205), "pintura") # pintura de guerra
	bx("Cabeca", Vector3(0.02, 0.1, 0.02), Vector3(0, 0.24, -0.205), "pintura")
	# faixa na testa e as pontas que voam (pivô para animar)
	bx("Cabeca", Vector3(0.32, 0.05, 0.34), Vector3(0, 0.24, -0.04), "camisa_corrida")
	pv("Fita", "Cabeca", Vector3(0, 0.24, 0.13), Vector3(-0.5, 0, 0))
	bx("Fita", Vector3(0.05, 0.03, 0.3), Vector3(0.03, 0, 0.15), "camisa_corrida", Vector3(0, 0.2, 0))
	bx("Fita", Vector3(0.05, 0.03, 0.26), Vector3(-0.04, -0.02, 0.13), "camisa_corrida", Vector3(0, -0.25, 0))
	# cabelo espetado pra trás
	for i in 6:
		var a := -0.12 + i * 0.05
		bx("Cabeca", Vector3(0.06, 0.08, 0.22), Vector3(a, 0.31 + (i % 2) * 0.03, 0.02 + (i % 3) * 0.03), "cabelo_selvagem", Vector3(-0.6, 0, a))
	bx("Cabeca", Vector3(0.32, 0.06, 0.3), Vector3(0, 0.28, 0.0), "cabelo_selvagem")
	# mãos enfaixadas com garras
	for lado in ["D", "E"]:
		for f in 3:
			bx("Mao" + lado, Vector3(0.025, 0.06, 0.025), Vector3(-0.035 + f * 0.035, -0.14, -0.05), "unha", Vector3(0.5, 0, 0))
	anims_humanoide(0.7, 0.6, 0.6)
	# anda sempre meio trotando, os braços balançando
	an("parado", 1.0, true, [[0.0, {"Tronco": Vector3(0, 0, 0), "BracoD": Vector3(0.3, 0, 0), "BracoE": Vector3(-0.2, 0, 0), "Fita": Vector3(0, 0, 0)}, {"Quadril": Vector3.ZERO}],
		[0.25, {"Tronco": Vector3(-0.05, 0.06, 0), "BracoD": Vector3(0.1, 0, 0), "BracoE": Vector3(0.0, 0, 0), "Fita": Vector3(0.3, 0.2, 0)}, {"Quadril": Vector3(0, -0.04, 0)}],
		[0.5, {"Tronco": Vector3(0, 0, 0), "BracoD": Vector3(-0.2, 0, 0), "BracoE": Vector3(0.3, 0, 0), "Fita": Vector3(0, 0, 0)}, {"Quadril": Vector3.ZERO}],
		[0.75, {"Tronco": Vector3(-0.05, -0.06, 0), "BracoD": Vector3(0.0, 0, 0), "BracoE": Vector3(0.1, 0, 0), "Fita": Vector3(0.3, -0.2, 0)}, {"Quadril": Vector3(0, -0.04, 0)}],
		[1.0, {"Tronco": Vector3(0, 0, 0), "BracoD": Vector3(0.3, 0, 0), "BracoE": Vector3(-0.2, 0, 0), "Fita": Vector3(0, 0, 0)}, {"Quadril": Vector3.ZERO}]])
	# largada de velocista: agacha com a mão no chão
	an("preparar", 0.45, true, [[0.0, {"Tronco": Vector3(-0.6, 0, 0), "PernaD": Vector3(1.0, 0, 0), "JoelhoD": Vector3(1.4, 0, 0), "PernaE": Vector3(-0.5, 0, 0), "JoelhoE": Vector3(0.8, 0, 0),
			"BracoD": Vector3(1.2, 0, 0), "BracoE": Vector3(-0.8, 0, 0), "Cabeca": Vector3(0.5, 0, 0), "Fita": Vector3(0.6, 0, 0)}, {"Quadril": Vector3(0, -0.32, 0)}],
		[0.45, {"Tronco": Vector3(-0.65, 0, 0), "PernaD": Vector3(1.05, 0, 0), "JoelhoD": Vector3(1.45, 0, 0), "PernaE": Vector3(-0.5, 0, 0), "JoelhoE": Vector3(0.85, 0, 0),
			"BracoD": Vector3(1.25, 0, 0), "BracoE": Vector3(-0.85, 0, 0), "Cabeca": Vector3(0.5, 0, 0), "Fita": Vector3(0.7, 0, 0)}, {"Quadril": Vector3(0, -0.34, 0)}]])
	# dois tapas rápidos alternados
	an("atacar", 0.4, false, [[0.0, {}], [0.1, {"BracoD": Vector3(1.8, 0.3, -0.3), "Tronco": Vector3(-0.2, -0.35, 0)}],
		[0.2, {"BracoD": Vector3(0.2, 0, 0), "BracoE": Vector3(1.8, -0.3, 0.3), "Tronco": Vector3(-0.2, 0.35, 0)}], [0.4, {}]])
	# Investida Frenética: corre inclinado, braços pra trás
	var r := []
	for i in 5:
		var ph := i / 4.0 * TAU
		var sn := sin(ph)
		var c := cos(ph)
		r.append([0.3 * i / 4.0, {"PernaD": Vector3(-sn * 1.1, 0, 0), "PernaE": Vector3(sn * 1.1, 0, 0), "JoelhoD": Vector3(maxf(0.0, -c) * 1.6 + 0.3, 0, 0),
			"JoelhoE": Vector3(maxf(0.0, c) * 1.6 + 0.3, 0, 0), "BracoD": Vector3(-1.0, 0, 0.3), "BracoE": Vector3(-1.0, 0, -0.3), "Tronco": Vector3(-0.7, 0, 0),
			"Cabeca": Vector3(0.6, 0, 0), "Fita": Vector3(1.0, sn * 0.3, 0)}, {"Quadril": Vector3(0, absf(c) * 0.06 - 0.12, 0)}])
	an("investida", 0.3, true, r)

# ======================================================================
# 9. Armadilhador — caçador camuflado de folhas, máscara de madeira entalhada, bandeja de espinhos e
#    arapucas penduradas no cinto. Anda agachado, quase sumindo no mato.
# ======================================================================

func _m_armadilhador() -> void:
	humanoide({"quadril": 0.7, "coxa": 0.36, "canela": 0.36, "perna_l": 0.15, "tronco": Vector3(0.46, 0.46, 0.3), "curva": -0.3,
		"braco": 0.32, "antebraco": 0.32, "braco_l": 0.12, "mao": 0.13, "roupa": "folhagem_esc", "calca": "couro_esc", "pe": "couro",
		"manga": "folhagem_esc", "antebraco_mat": "couro_esc", "pele": "pele_musgo", "mao_mat": "couro", "cabeca_rx": 0.25, "pescoco_z": -0.03})
	# capa de folhas (vários tufos) por cima de tudo
	var tufos := [[-0.18, 0.4, 0.12], [0.16, 0.42, 0.1], [0.0, 0.46, 0.16], [-0.2, 0.2, 0.14], [0.2, 0.22, 0.14], [0.0, 0.26, 0.18], [-0.1, 0.05, 0.15], [0.12, 0.06, 0.15]]
	for i in tufos.size():
		var t: Array = tufos[i]
		bx("Tronco", Vector3(0.2, 0.16, 0.12), Vector3(t[0], t[1], t[2]), ["folhagem", "folhagem_esc", "folha_seca"][i % 3], Vector3(0.3, t[0], 0.2))
	for i in 5:
		bx("Tronco", Vector3(0.1, 0.16 + (i % 2) * 0.08, 0.32), Vector3(-0.2 + i * 0.1, -0.06 - (i % 2) * 0.04, 0), ["folhagem", "folha_seca"][i % 2])
	par("BracoD", Vector3(0.18, 0.14, 0.18), Vector3(0.02, 0.0, 0), "folhagem")
	bx("Tronco", Vector3(0.5, 0.06, 0.34), Vector3(0, 0.02, 0), "corda") # cinto
	# arapucas (dentes de ferro) e cordas no cinto
	for sx in [-0.2, 0.2]:
		bx("Tronco", Vector3(0.14, 0.03, 0.14), Vector3(sx, -0.06, -0.17), "ferro_esc")
		for k in 4:
			bx("Tronco", Vector3(0.02, 0.05, 0.02), Vector3(sx - 0.05 + k * 0.033, -0.03, -0.24), "espinho")
	bx("Tronco", Vector3(0.12, 0.12, 0.12), Vector3(0.0, -0.04, 0.18), "corda")
	bx("Pescoco", Vector3(0.14, 0.08, 0.14), Vector3(0, 0.03, 0), "pele_musgo")
	# capuz de folhas e máscara de madeira com olhos laranja
	bx("Cabeca", Vector3(0.32, 0.3, 0.3), Vector3(0, 0.15, 0), "pele_musgo")
	pv("Capuz", "Cabeca", Vector3(0, 0.15, 0.02))
	bx("Capuz", Vector3(0.42, 0.4, 0.4), Vector3(0, 0.06, 0.03), "folhagem_esc")
	bx("Capuz", Vector3(0.2, 0.18, 0.2), Vector3(0, 0.28, 0.12), "folhagem", Vector3(-0.5, 0, 0))
	bx("Capuz", Vector3(0.14, 0.12, 0.14), Vector3(0, 0.34, 0.24), "folha_seca", Vector3(-0.8, 0, 0))
	bx("Cabeca", Vector3(0.28, 0.28, 0.04), Vector3(0, 0.14, -0.17), "mascara_madeira")
	bx("Cabeca", Vector3(0.06, 0.12, 0.04), Vector3(0, 0.1, -0.195), "madeira_esc") # nariz entalhado
	_olhos("Cabeca", 0.07, 0.19, -0.195, "olho_laranja", 0.07, 0.04)
	bx("Cabeca", Vector3(0.16, 0.03, 0.02), Vector3(0, 0.04, -0.195), "preto") # boca riscada
	par("Cabeca", Vector3(0.02, 0.1, 0.02), Vector3(0.12, 0.13, -0.195), "madeira_esc")
	# bandeja de espinhos (mão esquerda) e um punhado de estrepes (direita)
	pv("Bandeja", "MaoE", Vector3(0, -0.12, -0.1))
	bx("Bandeja", Vector3(0.44, 0.03, 0.34), Vector3(0, 0, -0.08), "panela")
	bx("Bandeja", Vector3(0.46, 0.05, 0.03), Vector3(0, 0.02, -0.25), "panela_esc")
	for k in 9:
		bx("Bandeja", Vector3(0.03, 0.1, 0.03), Vector3(-0.15 + (k % 3) * 0.15, 0.06, -0.18 + (k / 3) * 0.1), "espinho", Vector3(0.2, 0, 0.2 * ((k % 3) - 1)))
	for k in 3:
		bx("MaoD", Vector3(0.03, 0.09, 0.03), Vector3(-0.03 + k * 0.03, -0.12, -0.06), "espinho", Vector3(0.4 * (k - 1), 0, 0.6))
	anims_humanoide(1.0, 0.35, 0.3)
	# anda agachado, olhando pros lados
	var w := []
	for i in 5:
		var ph := i / 4.0 * TAU
		var sn := sin(ph)
		w.append([0.6 * i / 4.0, {"PernaD": Vector3(-sn * 0.4 - 0.4, 0, 0), "PernaE": Vector3(sn * 0.4 - 0.4, 0, 0), "JoelhoD": Vector3(0.7 + maxf(0.0, sn) * 0.4, 0, 0),
			"JoelhoE": Vector3(0.7 + maxf(0.0, -sn) * 0.4, 0, 0), "Tronco": Vector3(-0.25, 0, 0), "BracoE": Vector3(0.8, 0, 0), "CotoveloE": Vector3(0.6, 0, 0),
			"BracoD": Vector3(sn * 0.3, 0, 0), "Cabeca": Vector3(0.1, sn * 0.5, 0)}, {"Quadril": Vector3(0, -0.14 + absf(cos(ph)) * 0.02, 0)}])
	an("andar", 0.6, true, w)
	an("preparar", 0.42, true, [[0.0, {"BracoD": Vector3(2.4, 0, 0.3), "CotoveloD": Vector3(0.8, 0, 0), "BracoE": Vector3(0.8, 0, 0), "CotoveloE": Vector3(0.6, 0, 0), "Tronco": Vector3(0.1, 0.4, 0)}],
		[0.42, {"BracoD": Vector3(2.5, 0, 0.35), "CotoveloD": Vector3(0.9, 0, 0), "BracoE": Vector3(0.8, 0, 0), "CotoveloE": Vector3(0.6, 0, 0), "Tronco": Vector3(0.12, 0.45, 0)}]])
	# arremessa os estrepes
	an("atacar", 0.4, false, [[0.0, {"BracoD": Vector3(2.4, 0, 0.3), "CotoveloD": Vector3(0.8, 0, 0)}],
		[0.14, {"BracoD": Vector3(0.6, 0, -0.1), "Tronco": Vector3(-0.3, -0.35, 0)}], [0.4, {}]])
	# Armadilha de Espinhos: ajoelha e crava a bandeja no chão
	an("armadilha", 0.66, false, [[0.0, {}], [0.25, {"PernaD": Vector3(1.4, 0, 0), "JoelhoD": Vector3(1.6, 0, 0), "PernaE": Vector3(-0.2, 0, 0), "JoelhoE": Vector3(1.8, 0, 0),
			"Tronco": Vector3(-0.6, 0, 0), "BracoE": Vector3(1.6, 0, 0), "CotoveloE": Vector3(0.0, 0, 0), "BracoD": Vector3(1.4, 0, 0)}, {"Quadril": Vector3(0, -0.36, 0)}],
		[0.45, {"PernaD": Vector3(1.4, 0, 0), "JoelhoD": Vector3(1.6, 0, 0), "PernaE": Vector3(-0.2, 0, 0), "JoelhoE": Vector3(1.8, 0, 0),
			"Tronco": Vector3(-0.8, 0, 0), "BracoE": Vector3(1.1, 0, 0), "CotoveloE": Vector3(0.0, 0, 0), "BracoD": Vector3(1.0, 0, 0)}, {"Quadril": Vector3(0, -0.4, 0)}], [0.66, {}]])

# ======================================================================
# 10. Desafiador — duelista orgulhoso e alto: elmo de prata com penacho vermelho, tabardo vermelho e dourado,
#     capa, espada longa erguida e broquel. Postura reta, queixo pra cima.
# ======================================================================

func _m_desafiador() -> void:
	humanoide({"quadril": 0.94, "coxa": 0.45, "canela": 0.45, "perna_l": 0.14, "tronco": Vector3(0.46, 0.56, 0.26), "curva": 0.05,
		"braco": 0.36, "antebraco": 0.34, "braco_l": 0.12, "mao": 0.12, "roupa": "tabardo", "calca": "preto", "canela_mat": "prata", "pe": "prata",
		"manga": "prata", "antebraco_mat": "couro_esc", "pele": "pele_palida", "mao_mat": "couro_esc", "cabeca_rx": -0.12})
	# tabardo com faixa dourada e brasão (coroa de louros)
	bx("Tronco", Vector3(0.12, 0.58, 0.02), Vector3(0, 0.28, -0.135), "tabardo_ouro")
	bx("Tronco", Vector3(0.22, 0.18, 0.025), Vector3(0, 0.36, -0.14), "tabardo_ouro")
	bx("Tronco", Vector3(0.14, 0.1, 0.03), Vector3(0, 0.36, -0.15), "tabardo")
	bx("Tronco", Vector3(0.5, 0.07, 0.3), Vector3(0, 0.03, 0), "couro_esc") # cinto
	bx("Tronco", Vector3(0.08, 0.08, 0.03), Vector3(0, 0.03, -0.16), "ouro")
	bx("Tronco", Vector3(0.06, 0.62, 0.03), Vector3(0.0, 0.28, -0.14), "tabardo_ouro", Vector3(0, 0, 0.6)) # faixa
	bx("Quadril", Vector3(0.44, 0.3, 0.27), Vector3(0, -0.12, 0), "tabardo") # saia do tabardo
	bx("Quadril", Vector3(0.12, 0.3, 0.02), Vector3(0, -0.12, -0.14), "tabardo_ouro")
	par("BracoD", Vector3(0.22, 0.12, 0.22), Vector3(0.02, 0.0, 0), "prata") # ombreiras
	par("BracoD", Vector3(0.24, 0.03, 0.24), Vector3(0.02, -0.07, 0), "ouro")
	par("JoelhoD", Vector3(0.17, 0.08, 0.17), Vector3(0, 0.0, -0.02), "prata")
	# capa (pivô)
	pv("Capa", "Tronco", Vector3(0, 0.52, 0.15))
	bx("Capa", Vector3(0.5, 0.95, 0.04), Vector3(0, -0.45, 0.02), "capa_vermelha")
	bx("Capa", Vector3(0.52, 0.06, 0.05), Vector3(0, -0.92, 0.02), "tabardo_ouro")
	bx("Pescoco", Vector3(0.12, 0.08, 0.12), Vector3(0, 0.03, 0), "pele_palida")
	# elmo de prata com fenda dos olhos brilhando e penacho
	bx("Cabeca", Vector3(0.34, 0.36, 0.34), Vector3(0, 0.17, 0), "prata")
	bx("Cabeca", Vector3(0.36, 0.04, 0.36), Vector3(0, 0.02, 0), "ouro")
	bx("Cabeca", Vector3(0.28, 0.045, 0.02), Vector3(0, 0.2, -0.175), "preto")
	_olhos("Cabeca", 0.07, 0.2, -0.18, "olho_ouro", 0.07, 0.03)
	for k in 3:
		bx("Cabeca", Vector3(0.02, 0.1, 0.02), Vector3(-0.06 + k * 0.06, 0.09, -0.175), "preto")
	bx("Cabeca", Vector3(0.04, 0.3, 0.02), Vector3(0, 0.2, -0.178), "ouro")
	pv("Penacho", "Cabeca", Vector3(0, 0.36, 0.02))
	for k in 5:
		bx("Penacho", Vector3(0.06, 0.12 - k * 0.012, 0.09), Vector3(0, 0.04 + k * 0.02, -0.12 + k * 0.08), "pena_vermelha", Vector3(-0.3 - k * 0.15, 0, 0))
	# espada longa (direita) e broquel (esquerda)
	pv("Espada", "MaoD", Vector3(0, -0.1, 0), Vector3(PI / 2, 0, 0))
	bx("Espada", Vector3(0.05, 0.12, 0.05), Vector3(0, 0.02, 0), "couro_esc")
	bx("Espada", Vector3(0.24, 0.04, 0.06), Vector3(0, -0.06, 0), "ouro")
	bx("Espada", Vector3(0.06, 0.8, 0.02), Vector3(0, -0.48, 0), "lamina")
	bx("Espada", Vector3(0.03, 0.06, 0.03), Vector3(0, 0.1, 0), "ouro")
	pv("Broquel", "CotoveloE", Vector3(-0.08, -0.22, 0), Vector3(0, 0, PI / 2))
	bx("Broquel", Vector3(0.36, 0.05, 0.36), Vector3(0, 0, 0), "prata")
	bx("Broquel", Vector3(0.12, 0.08, 0.12), Vector3(0, -0.03, 0), "ouro")
	anims_humanoide(1.0, 0.45, 0.25)
	# em guarda: espada apontada, broquel na frente
	var guarda := {"BracoD": Vector3(0.9, 0, 0.1), "CotoveloD": Vector3(0.6, 0, 0), "BracoE": Vector3(0.6, 0, -0.1), "CotoveloE": Vector3(0.8, 0, 0)}
	an("parado", 2.0, true, [[0.0, guarda, {"Quadril": Vector3.ZERO}], [1.0, {"BracoD": Vector3(0.95, 0, 0.1), "CotoveloD": Vector3(0.65, 0, 0), "BracoE": Vector3(0.6, 0, -0.1),
		"CotoveloE": Vector3(0.8, 0, 0), "Cabeca": Vector3(-0.05, 0.15, 0), "Capa": Vector3(-0.08, 0, 0)}, {"Quadril": Vector3(0, -0.015, 0)}], [2.0, guarda, {"Quadril": Vector3.ZERO}]])
	an("preparar", 0.42, true, [[0.0, {"BracoD": Vector3(1.6, 0, 0.3), "CotoveloD": Vector3(1.4, 0, 0), "Tronco": Vector3(0, 0.5, 0), "PernaE": Vector3(0.5, 0, 0), "JoelhoD": Vector3(0.5, 0, 0),
			"BracoE": Vector3(1.0, 0, -0.2), "CotoveloE": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.08, 0)}],
		[0.42, {"BracoD": Vector3(1.65, 0, 0.35), "CotoveloD": Vector3(1.5, 0, 0), "Tronco": Vector3(0, 0.55, 0), "PernaE": Vector3(0.5, 0, 0), "JoelhoD": Vector3(0.5, 0, 0),
			"BracoE": Vector3(1.0, 0, -0.2), "CotoveloE": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.09, 0)}]])
	# estocada: avança o pé e estica o braço
	an("atacar", 0.4, false, [[0.0, {"BracoD": Vector3(1.6, 0, 0.3), "CotoveloD": Vector3(1.4, 0, 0), "Tronco": Vector3(0, 0.5, 0)}],
		[0.14, {"BracoD": Vector3(1.55, 0, -0.05), "CotoveloD": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.25, -0.3, 0), "PernaE": Vector3(0.9, 0, 0), "JoelhoE": Vector3(0.6, 0, 0),
			"PernaD": Vector3(-0.5, 0, 0), "Capa": Vector3(-0.4, 0, 0)}, {"Quadril": Vector3(0, -0.12, 0)}], [0.4, guarda]])
	# Desafio Mortal: ergue a espada pro céu e depois aponta pro alvo
	an("desafio", 0.73, false, [[0.0, guarda], [0.3, {"BracoD": Vector3(3.0, 0, 0.1), "CotoveloD": Vector3(0.0, 0, 0), "Cabeca": Vector3(-0.3, 0, 0), "Tronco": Vector3(0.1, 0, 0),
			"BracoE": Vector3(0.0, 0, -0.5), "Capa": Vector3(-0.3, 0, 0)}], [0.5, {"BracoD": Vector3(1.6, 0, 0), "CotoveloD": Vector3(0.0, 0, 0), "Cabeca": Vector3(0.1, 0, 0),
			"BracoE": Vector3(0.0, 0, -0.5)}], [0.73, {"BracoD": Vector3(1.55, 0, 0), "CotoveloD": Vector3(0.0, 0, 0), "BracoE": Vector3(0.0, 0, -0.45)}]])

# ======================================================================
# 11. Gladiador Faminto — brutamontes de pele de musgo: elmo de grade enferrujado com chifres, ombreira de
#     espinhos, barriga enorme com ataduras, correntes e uma clava de osso com carne espetada.
# ======================================================================

func _m_gladiador() -> void:
	humanoide({"quadril": 0.95, "coxa": 0.44, "canela": 0.46, "perna_l": 0.24, "tronco": Vector3(0.72, 0.66, 0.5), "curva": -0.12,
		"braco": 0.42, "antebraco": 0.4, "braco_l": 0.22, "mao": 0.21, "roupa": "pele_musgo", "calca": "tanga", "canela_mat": "pele_musgo", "pe": "couro_esc",
		"manga": "pele_musgo", "pele": "pele_musgo", "mao_mat": "atadura", "braco_abre": 0.2})
	# barriga grande com ataduras e marcas de mordida, cinto largo
	bx("Tronco", Vector3(0.8, 0.44, 0.6), Vector3(0, 0.2, -0.04), "pele_musgo")
	bx("Tronco", Vector3(0.6, 0.3, 0.04), Vector3(0, 0.18, -0.35), "pele_musgo_esc")
	bx("Tronco", Vector3(0.82, 0.06, 0.62), Vector3(0, 0.34, -0.04), "atadura", Vector3(0, 0, 0.12))
	bx("Tronco", Vector3(0.84, 0.12, 0.64), Vector3(0, 0.02, -0.03), "couro_esc")
	bx("Tronco", Vector3(0.2, 0.14, 0.04), Vector3(0, 0.02, -0.36), "ferrugem")
	bx("Tronco", Vector3(0.05, 0.05, 0.02), Vector3(-0.2, 0.22, -0.375), "mancha")
	bx("Tronco", Vector3(0.05, 0.05, 0.02), Vector3(-0.14, 0.24, -0.375), "mancha")
	bx("Tronco", Vector3(0.06, 0.7, 0.06), Vector3(0.0, 0.4, -0.27), "ferro_esc", Vector3(0, 0, -0.75)) # corrente
	bx("Quadril", Vector3(0.3, 0.36, 0.04), Vector3(0, -0.2, -0.27), "tanga")
	# ombreira esquerda de espinhos, braçadeira direita enferrujada
	bx("BracoE", Vector3(0.36, 0.18, 0.38), Vector3(-0.03, 0.02, 0), "ferrugem")
	for k in 3:
		bx("BracoE", Vector3(0.05, 0.16, 0.05), Vector3(-0.1 + k * 0.06, 0.18, -0.08 + k * 0.08), "espinho")
	bx("CotoveloD", Vector3(0.26, 0.2, 0.26), Vector3(0, -0.2, 0), "ferrugem")
	par("JoelhoD", Vector3(0.28, 0.1, 0.28), Vector3(0, 0.0, -0.02), "ferrugem")
	bx("Pescoco", Vector3(0.3, 0.1, 0.28), Vector3(0, 0.04, 0), "pele_musgo_esc")
	# cabeça: elmo de grade com chifres, bocão babando aparecendo embaixo
	bx("Cabeca", Vector3(0.42, 0.38, 0.4), Vector3(0, 0.2, 0), "pele_musgo")
	pv("Elmo", "Cabeca", Vector3(0, 0.22, 0))
	bx("Elmo", Vector3(0.5, 0.34, 0.48), Vector3(0, 0.06, 0), "ferrugem")
	bx("Elmo", Vector3(0.06, 0.4, 0.5), Vector3(0, 0.1, 0), "ferro_esc") # crista
	for k in 5:
		bx("Elmo", Vector3(0.03, 0.22, 0.03), Vector3(-0.16 + k * 0.08, 0.0, -0.25), "ferro_esc")
	bx("Elmo", Vector3(0.44, 0.03, 0.03), Vector3(0, 0.1, -0.25), "ferro_esc")
	_olhos("Elmo", 0.1, 0.04, -0.23, "olho_vermelho", 0.08, 0.05)
	for sx in [1, -1]:
		bx("Elmo", Vector3(0.08, 0.1, 0.08), Vector3(sx * 0.27, 0.14, 0), "osso", Vector3(0, 0, -sx * 0.5))
		bx("Elmo", Vector3(0.06, 0.16, 0.06), Vector3(sx * 0.33, 0.26, 0), "osso", Vector3(0, 0, -sx * 0.2))
	pv("Mandibula", "Cabeca", Vector3(0, 0.06, 0.04))
	bx("Mandibula", Vector3(0.38, 0.12, 0.34), Vector3(0, -0.04, -0.08), "pele_musgo")
	bx("Mandibula", Vector3(0.3, 0.05, 0.02), Vector3(0, 0.02, -0.255), "boca")
	for i in 4:
		bx("Mandibula", Vector3(0.05, 0.06, 0.03), Vector3(-0.12 + i * 0.08, 0.05, -0.26), "dente")
	bx("Mandibula", Vector3(0.03, 0.14, 0.03), Vector3(0.08, -0.12, -0.24), "baba")
	# clava de osso com carne (direita)
	pv("Clava", "MaoD", Vector3(0, -0.12, 0), Vector3(1.3, 0, 0))
	bx("Clava", Vector3(0.1, 0.7, 0.1), Vector3(0, -0.3, 0), "osso")
	bx("Clava", Vector3(0.2, 0.16, 0.2), Vector3(0, 0.08, 0), "osso")
	bx("Clava", Vector3(0.34, 0.34, 0.3), Vector3(0, -0.72, 0), "carne")
	bx("Clava", Vector3(0.24, 0.12, 0.34), Vector3(0, -0.56, 0), "osso")
	for k in 3:
		bx("Clava", Vector3(0.04, 0.12, 0.04), Vector3(0.14 - k * 0.14, -0.86, 0.08 * (k - 1)), "espinho")
	anims_humanoide(1.5, 0.3, 0.2)
	an("parado", 2.0, true, [[0.0, {"Mandibula": Vector3(0.1, 0, 0)}, {"Quadril": Vector3.ZERO}], [1.0, {"Mandibula": Vector3(0.3, 0, 0), "Tronco": Vector3(0.06, 0, 0), "Cabeca": Vector3(0.1, 0.2, 0),
		"BracoD": Vector3(0.1, 0, 0.05)}, {"Quadril": Vector3(0, -0.03, 0)}], [2.0, {"Mandibula": Vector3(0.1, 0, 0)}, {"Quadril": Vector3.ZERO}]])
	var alto := {"BracoD": Vector3(2.6, 0, -0.5), "CotoveloD": Vector3(0.9, 0, 0), "Tronco": Vector3(0.15, 0.7, 0), "BracoE": Vector3(0.6, 0, -0.4), "Mandibula": Vector3(0.5, 0, 0)}
	an("preparar", 0.68, true, [[0.0, alto, {"Quadril": Vector3(0, -0.08, 0)}], [0.34, {"BracoD": Vector3(2.75, 0, -0.55), "CotoveloD": Vector3(1.0, 0, 0), "Tronco": Vector3(0.2, 0.8, 0),
		"BracoE": Vector3(0.6, 0, -0.45), "Mandibula": Vector3(0.6, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}], [0.68, alto, {"Quadril": Vector3(0, -0.08, 0)}]])
	# Golpe Devastador: arco pesado de lado a lado
	an("golpe", 0.62, false, [[0.0, alto], [0.2, {"BracoD": Vector3(1.4, 0, -1.2), "CotoveloD": Vector3(0.2, 0, 0), "Tronco": Vector3(-0.2, -0.2, 0), "Mandibula": Vector3(0.6, 0, 0)}, {"Quadril": Vector3(0, -0.14, 0)}],
		[0.35, {"BracoD": Vector3(1.2, 0, 0.6), "CotoveloD": Vector3(0.1, 0, 0), "Tronco": Vector3(-0.3, -0.9, 0)}, {"Quadril": Vector3(0, -0.16, 0)}], [0.62, {}]])
	lib.add_animation("atacar", lib.get_animation("golpe").duplicate())
	an("comer", 0.8, false, [[0.0, {}], [0.4, {"BracoE": Vector3(2.4, 0, -0.2), "CotoveloE": Vector3(1.6, 0, 0), "Mandibula": Vector3(0.7, 0, 0)}], [0.8, {}]])

# ======================================================================
# 12. Apoiador da Competição — torcedor fanático alto e magro: túnica roxa e dourada, chapéu pontudo com
#     fitas, estandarte violeta com orbe brilhando e a boca sempre aberta gritando.
# ======================================================================

func _m_apoiador() -> void:
	humanoide({"quadril": 0.86, "coxa": 0.42, "canela": 0.42, "perna_l": 0.12, "tronco": Vector3(0.38, 0.54, 0.24), "curva": 0.0,
		"braco": 0.36, "antebraco": 0.36, "braco_l": 0.1, "mao": 0.11, "roupa": "roxo_claro", "calca": "roxo_esc", "pe": "couro_esc",
		"manga": "roxo_claro", "pele": "pele_lilas", "cabeca_rx": -0.1})
	# túnica longa até os joelhos, gola dourada, faixas cruzadas
	bx("Quadril", Vector3(0.44, 0.5, 0.3), Vector3(0, -0.2, 0), "roxo_claro")
	bx("Quadril", Vector3(0.46, 0.05, 0.32), Vector3(0, -0.44, 0), "tabardo_ouro")
	bx("Tronco", Vector3(0.44, 0.08, 0.3), Vector3(0, 0.52, 0), "tabardo_ouro")
	bx("Tronco", Vector3(0.05, 0.6, 0.02), Vector3(0, 0.27, -0.125), "tabardo_ouro", Vector3(0, 0, 0.5))
	bx("Tronco", Vector3(0.05, 0.6, 0.02), Vector3(0, 0.27, -0.127), "tabardo_ouro", Vector3(0, 0, -0.5))
	bx("Tronco", Vector3(0.12, 0.12, 0.03), Vector3(0, 0.28, -0.135), "orbe")
	par("BracoD", Vector3(0.15, 0.08, 0.15), Vector3(0, -0.3, 0), "tabardo_ouro")
	bx("Pescoco", Vector3(0.1, 0.1, 0.1), Vector3(0, 0.03, 0), "pele_lilas")
	# cabeça comprida, boca enorme aberta, olhos violeta
	bx("Cabeca", Vector3(0.3, 0.36, 0.3), Vector3(0, 0.18, 0), "pele_lilas")
	_olhos("Cabeca", 0.07, 0.25, -0.155, "orbe", 0.07, 0.045)
	bx("Cabeca", Vector3(0.26, 0.03, 0.02), Vector3(0, 0.29, -0.155), "roxo_esc", Vector3(0, 0, 0))
	pv("Mandibula", "Cabeca", Vector3(0, 0.1, 0.02))
	bx("Mandibula", Vector3(0.26, 0.08, 0.26), Vector3(0, -0.04, -0.03), "pele_lilas")
	bx("Cabeca", Vector3(0.18, 0.08, 0.02), Vector3(0, 0.12, -0.155), "boca")
	bx("Cabeca", Vector3(0.1, 0.04, 0.02), Vector3(0, 0.11, -0.16), "lingua")
	# chapéu pontudo com fitas
	pv("Chapeu", "Cabeca", Vector3(0, 0.36, 0), Vector3(-0.1, 0, 0.12))
	bx("Chapeu", Vector3(0.4, 0.05, 0.4), Vector3(0, 0, 0), "roxo_esc")
	bx("Chapeu", Vector3(0.28, 0.2, 0.28), Vector3(0, 0.12, 0), "roxo_claro")
	bx("Chapeu", Vector3(0.18, 0.2, 0.18), Vector3(0, 0.3, 0.02), "roxo_claro")
	bx("Chapeu", Vector3(0.1, 0.16, 0.1), Vector3(0, 0.46, 0.05), "roxo_claro")
	bx("Chapeu", Vector3(0.08, 0.08, 0.08), Vector3(0, 0.56, 0.06), "tabardo_ouro")
	bx("Chapeu", Vector3(0.29, 0.04, 0.29), Vector3(0, 0.05, 0), "tabardo_ouro")
	bx("Chapeu", Vector3(0.04, 0.3, 0.02), Vector3(0.1, -0.12, 0.15), "tabardo_ouro", Vector3(0, 0, 0.2))
	# estandarte (mão esquerda) com bandeira e orbe
	pv("Cajado", "MaoE", Vector3(0, -0.08, 0))
	bx("Cajado", Vector3(0.05, 1.7, 0.05), Vector3(0, 0.45, 0), "madeira_esc")
	bx("Cajado", Vector3(0.18, 0.18, 0.18), Vector3(0, 1.38, 0), "orbe")
	bx("Cajado", Vector3(0.24, 0.05, 0.05), Vector3(0, 1.26, 0), "tabardo_ouro")
	pv("Bandeira", "Cajado", Vector3(0, 1.2, 0))
	bx("Bandeira", Vector3(0.02, 0.5, 0.42), Vector3(0, -0.25, 0.22), "roxo_claro")
	bx("Bandeira", Vector3(0.025, 0.06, 0.42), Vector3(0, -0.48, 0.22), "tabardo_ouro")
	bx("Bandeira", Vector3(0.03, 0.14, 0.14), Vector3(0, -0.25, 0.22), "tabardo_ouro")
	anims_humanoide(1.0, 0.35, 0.2)
	var segura := {"BracoE": Vector3(0.3, 0, -0.15), "CotoveloE": Vector3(0.9, 0, 0)}
	an("parado", 1.2, true, [[0.0, segura.merged({"Bandeira": Vector3(0, 0, 0), "Mandibula": Vector3(0.2, 0, 0)}), {"Quadril": Vector3.ZERO}],
		[0.6, segura.merged({"Bandeira": Vector3(0, 0.6, 0), "Mandibula": Vector3(0.45, 0, 0), "BracoD": Vector3(1.2, 0, 0.3), "CotoveloD": Vector3(1.2, 0, 0)}), {"Quadril": Vector3(0, 0.03, 0)}],
		[1.2, segura.merged({"Bandeira": Vector3(0, 0, 0), "Mandibula": Vector3(0.2, 0, 0)}), {"Quadril": Vector3.ZERO}]])
	an("preparar", 0.5, true, [[0.0, {"BracoE": Vector3(2.2, 0, -0.2), "CotoveloE": Vector3(0.3, 0, 0), "Mandibula": Vector3(0.5, 0, 0), "Bandeira": Vector3(0, 0.5, 0)}],
		[0.5, {"BracoE": Vector3(2.3, 0, -0.25), "CotoveloE": Vector3(0.3, 0, 0), "Mandibula": Vector3(0.6, 0, 0), "Bandeira": Vector3(0, -0.5, 0)}]])
	# aponta o orbe e dispara
	an("atacar", 0.45, false, [[0.0, {"BracoE": Vector3(2.2, 0, -0.2), "CotoveloE": Vector3(0.3, 0, 0)}],
		[0.15, {"BracoE": Vector3(1.5, 0, 0.1), "CotoveloE": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.2, 0.2, 0), "Mandibula": Vector3(0.6, 0, 0)}], [0.45, segura]])
	# Grito de Incentivo: os dois braços pro alto, sacudindo o estandarte e gritando
	an("incentivo", 0.85, false, [[0.0, segura], [0.25, {"BracoE": Vector3(3.0, 0, -0.2), "CotoveloE": Vector3(0.0, 0, 0), "BracoD": Vector3(3.0, 0, 0.3), "Cabeca": Vector3(-0.4, 0, 0),
			"Mandibula": Vector3(0.7, 0, 0), "Tronco": Vector3(0.15, 0, 0), "Bandeira": Vector3(0, 0.8, 0)}, {"Quadril": Vector3(0, 0.08, 0)}],
		[0.5, {"BracoE": Vector3(2.8, 0, 0.3), "CotoveloE": Vector3(0.0, 0, 0), "BracoD": Vector3(2.8, 0, -0.2), "Cabeca": Vector3(-0.4, 0, 0), "Mandibula": Vector3(0.7, 0, 0),
			"Tronco": Vector3(0.15, 0, 0), "Bandeira": Vector3(0, -0.8, 0)}, {"Quadril": Vector3(0, 0.0, 0)}],
		[0.85, segura.merged({"Mandibula": Vector3(0.3, 0, 0)})]])

# ======================================================================
# 13. Atirador de Precisão — arqueiro encapuzado de capa verde-escura, lenço no rosto, olhos verde-limão,
#     arco longo e aljava de flechas envenenadas que brilham.
# ======================================================================

func _m_atirador() -> void:
	humanoide({"quadril": 0.88, "coxa": 0.43, "canela": 0.43, "perna_l": 0.13, "tronco": Vector3(0.4, 0.52, 0.24), "curva": -0.05,
		"braco": 0.36, "antebraco": 0.34, "braco_l": 0.11, "mao": 0.11, "roupa": "couro_esc", "calca": "verde_capa", "pe": "couro",
		"manga": "verde_capa", "antebraco_mat": "couro", "pele": "pele_palida", "mao_mat": "couro_esc"})
	# colete de couro, capa curta, aljava nas costas
	bx("Tronco", Vector3(0.44, 0.3, 0.27), Vector3(0, 0.36, 0), "verde_capa")
	bx("Tronco", Vector3(0.42, 0.06, 0.26), Vector3(0, 0.04, 0), "couro")
	bx("Tronco", Vector3(0.05, 0.62, 0.03), Vector3(0, 0.28, -0.13), "couro", Vector3(0, 0, -0.6)) # alça da aljava
	pv("Aljava", "Tronco", Vector3(0.08, 0.3, 0.17), Vector3(0, 0, -0.4))
	bx("Aljava", Vector3(0.14, 0.5, 0.14), Vector3(0, 0, 0), "couro_esc")
	bx("Aljava", Vector3(0.15, 0.04, 0.15), Vector3(0, 0.2, 0), "ouro")
	for k in 4:
		bx("Aljava", Vector3(0.02, 0.2, 0.02), Vector3(-0.04 + k * 0.03, 0.34, -0.02 + (k % 2) * 0.04), "madeira")
		bx("Aljava", Vector3(0.04, 0.06, 0.04), Vector3(-0.04 + k * 0.03, 0.45, -0.02 + (k % 2) * 0.04), "flecha_veneno")
	pv("Capa", "Tronco", Vector3(0, 0.5, 0.13))
	bx("Capa", Vector3(0.46, 0.7, 0.03), Vector3(0, -0.33, 0.02), "verde_capa")
	par("CotoveloD", Vector3(0.13, 0.16, 0.13), Vector3(0, -0.18, 0), "couro_esc") # braçadeiras
	bx("Pescoco", Vector3(0.1, 0.08, 0.1), Vector3(0, 0.03, 0), "pele_palida")
	# capuz fundo, lenço e olhos limão
	bx("Cabeca", Vector3(0.3, 0.3, 0.3), Vector3(0, 0.15, 0), "pele_palida")
	pv("Capuz", "Cabeca", Vector3(0, 0.15, 0.02))
	bx("Capuz", Vector3(0.38, 0.38, 0.38), Vector3(0, 0.04, 0.02), "verde_capa")
	bx("Capuz", Vector3(0.36, 0.06, 0.06), Vector3(0, 0.2, -0.17), "verde_capa")
	bx("Capuz", Vector3(0.18, 0.16, 0.16), Vector3(0, 0.12, 0.22), "verde_capa", Vector3(-0.4, 0, 0))
	bx("Cabeca", Vector3(0.28, 0.06, 0.02), Vector3(0, 0.2, -0.155), "preto") # sombra do capuz
	_olhos("Cabeca", 0.065, 0.2, -0.16, "olho_lima", 0.07, 0.035)
	bx("Cabeca", Vector3(0.3, 0.14, 0.04), Vector3(0, 0.08, -0.15), "preto") # lenço
	# arco longo na esquerda (vertical), flecha na direita
	pv("Arco", "MaoE", Vector3(0, -0.06, -0.02))
	bx("Arco", Vector3(0.05, 0.22, 0.05), Vector3(0, 0, 0), "couro_esc")
	for k in 4:
		var y := 0.15 + k * 0.17
		bx("Arco", Vector3(0.04, 0.18, 0.04), Vector3(0, y, -0.02 - k * k * 0.012), "madeira_esc", Vector3(-0.08 * k, 0, 0))
		bx("Arco", Vector3(0.04, 0.18, 0.04), Vector3(0, -y, -0.02 - k * k * 0.012), "madeira_esc", Vector3(0.08 * k, 0, 0))
	bx("Arco", Vector3(0.01, 1.3, 0.01), Vector3(0, 0, 0.02), "branco")
	bx("MaoD", Vector3(0.02, 0.02, 0.6), Vector3(0, -0.06, -0.3), "madeira")
	bx("MaoD", Vector3(0.05, 0.05, 0.08), Vector3(0, -0.06, -0.62), "flecha_veneno")
	anims_humanoide(0.95, 0.42, 0.25)
	# mira: braço esquerdo esticado segurando o arco, direito puxando a corda
	var mira := {"BracoE": Vector3(1.55, 0, -0.1), "CotoveloE": Vector3(0.0, 0, 0), "BracoD": Vector3(1.5, 0, 0.6), "CotoveloD": Vector3(2.0, 0, 0), "Tronco": Vector3(0, 0.5, 0), "Cabeca": Vector3(0, -0.4, 0)}
	an("preparar", 0.46, true, [[0.0, mira], [0.46, mira.merged({"BracoD": Vector3(1.5, 0, 0.7), "CotoveloD": Vector3(2.1, 0, 0)}, true)]])
	an("flecha", 0.46, false, [[0.0, mira], [0.08, mira.merged({"BracoD": Vector3(1.2, 0, 0.9), "CotoveloD": Vector3(0.6, 0, 0)}, true)], [0.46, {}]])
	lib.add_animation("atacar", lib.get_animation("flecha").duplicate())

# ======================================================================
# 14. Campeão da Arena (elite) — guerreiro enorme em armadura de bronze, elmo com crista e coroa de louros,
#     capa vermelha, cinturão de medalhas e duas lâminas.
# ======================================================================

func _m_campeao_arena() -> void:
	humanoide({"quadril": 1.06, "coxa": 0.5, "canela": 0.52, "perna_l": 0.24, "tronco": Vector3(0.78, 0.78, 0.48), "curva": 0.0,
		"braco": 0.46, "antebraco": 0.44, "braco_l": 0.22, "mao": 0.2, "roupa": "bronze", "calca": "capa_vermelha", "canela_mat": "bronze", "pe": "bronze_esc",
		"manga": "pele_bronze", "antebraco_mat": "bronze", "pele": "pele_bronze", "mao_mat": "couro_esc", "braco_abre": 0.18})
	# peitoral de bronze com músculos marcados, saiote de tiras e cinturão de medalhas
	bx("Tronco", Vector3(0.82, 0.5, 0.52), Vector3(0, 0.46, 0), "bronze")
	par("Tronco", Vector3(0.3, 0.2, 0.03), Vector3(0.17, 0.52, -0.27), "bronze_esc")
	for k in 3:
		bx("Tronco", Vector3(0.36, 0.06, 0.03), Vector3(0, 0.12 + k * 0.08, -0.25), "bronze_esc")
	bx("Tronco", Vector3(0.86, 0.1, 0.56), Vector3(0, 0.02, 0), "couro_esc")
	for k in 5:
		bx("Tronco", Vector3(0.08, 0.08, 0.03), Vector3(-0.3 + k * 0.15, 0.02, -0.29), ["ouro", "prata", "bronze_esc"][k % 3])
	for k in 6:
		bx("Quadril", Vector3(0.12, 0.34, 0.06), Vector3(-0.32 + k * 0.128, -0.17, -0.25), "capa_vermelha" if k % 2 == 0 else "couro_esc")
	# ombreiras grandes de bronze com espetos dourados
	for lado in ["D", "E"]:
		var sx := 1.0 if lado == "D" else -1.0
		bx("Braco" + lado, Vector3(0.42, 0.2, 0.46), Vector3(sx * 0.04, 0.04, 0), "bronze")
		bx("Braco" + lado, Vector3(0.44, 0.05, 0.48), Vector3(sx * 0.04, -0.07, 0), "ouro")
		bx("Braco" + lado, Vector3(0.06, 0.16, 0.06), Vector3(sx * 0.12, 0.2, 0), "ouro")
	par("JoelhoD", Vector3(0.3, 0.12, 0.3), Vector3(0, 0.0, -0.02), "bronze")
	# capa vermelha
	pv("Capa", "Tronco", Vector3(0, 0.74, 0.25))
	bx("Capa", Vector3(0.84, 1.5, 0.05), Vector3(0, -0.72, 0.02), "capa_vermelha")
	bx("Capa", Vector3(0.86, 0.08, 0.06), Vector3(0, -1.45, 0.02), "ouro")
	bx("Pescoco", Vector3(0.28, 0.1, 0.28), Vector3(0, 0.04, 0), "pele_bronze")
	# elmo com crista vermelha, face coberta e coroa de louros
	bx("Cabeca", Vector3(0.46, 0.44, 0.44), Vector3(0, 0.22, 0), "bronze")
	bx("Cabeca", Vector3(0.38, 0.06, 0.02), Vector3(0, 0.26, -0.225), "preto")
	_olhos("Cabeca", 0.09, 0.26, -0.23, "olho_vermelho", 0.09, 0.04)
	bx("Cabeca", Vector3(0.06, 0.24, 0.02), Vector3(0, 0.12, -0.225), "bronze_esc")
	par("Cabeca", Vector3(0.12, 0.2, 0.02), Vector3(0.14, 0.1, -0.225), "bronze_esc")
	for k in 7:
		bx("Cabeca", Vector3(0.08, 0.06, 0.08), Vector3(0.24 * cos(k * 0.52 - 0.3), 0.42, -0.22 * sin(k * 0.52 - 0.3) + 0.02), "louro", Vector3(0, 0, 0))
		bx("Cabeca", Vector3(0.08, 0.06, 0.08), Vector3(-0.24 * cos(k * 0.52 - 0.3), 0.42, -0.22 * sin(k * 0.52 - 0.3) + 0.02), "louro", Vector3(0, 0, 0))
	pv("Crista", "Cabeca", Vector3(0, 0.46, 0))
	for k in 6:
		bx("Crista", Vector3(0.08, 0.2 - absf(k - 2.5) * 0.03, 0.1), Vector3(0, 0.1, -0.24 + k * 0.1), "pena_vermelha")
	# duas lâminas largas
	for lado in ["D", "E"]:
		pv("Lamina" + lado, "Mao" + lado, Vector3(0, -0.12, 0), Vector3(PI / 2, 0, 0))
		bx("Lamina" + lado, Vector3(0.07, 0.16, 0.07), Vector3(0, 0.04, 0), "couro_esc")
		bx("Lamina" + lado, Vector3(0.3, 0.05, 0.08), Vector3(0, -0.06, 0), "ouro")
		bx("Lamina" + lado, Vector3(0.14, 0.9, 0.03), Vector3(0, -0.53, 0), "lamina")
		bx("Lamina" + lado, Vector3(0.08, 0.12, 0.03), Vector3(0, -1.02, 0), "lamina", Vector3(0, 0, PI / 4))
	anims_humanoide(1.3, 0.35, 0.25)
	var guarda := {"BracoD": Vector3(0.7, 0, 0.3), "CotoveloD": Vector3(0.8, 0, 0), "BracoE": Vector3(0.7, 0, -0.3), "CotoveloE": Vector3(0.8, 0, 0)}
	an("parado", 2.0, true, [[0.0, guarda, {"Quadril": Vector3.ZERO}], [1.0, guarda.merged({"Tronco": Vector3(-0.05, 0, 0), "Capa": Vector3(-0.1, 0, 0), "Cabeca": Vector3(0, 0.2, 0)}), {"Quadril": Vector3(0, -0.03, 0)}],
		[2.0, guarda, {"Quadril": Vector3.ZERO}]])
	var cruz := {"BracoD": Vector3(2.6, 0, 0.6), "CotoveloD": Vector3(0.6, 0, 0), "BracoE": Vector3(2.6, 0, -0.6), "CotoveloE": Vector3(0.6, 0, 0), "Tronco": Vector3(0.2, 0, 0)}
	an("preparar", 0.68, true, [[0.0, cruz, {"Quadril": Vector3(0, -0.06, 0)}], [0.34, cruz.merged({"Tronco": Vector3(0.25, 0, 0)}, true), {"Quadril": Vector3(0, -0.08, 0)}], [0.68, cruz, {"Quadril": Vector3(0, -0.06, 0)}]])
	# corte cruzado com as duas lâminas
	an("atacar", 0.45, false, [[0.0, cruz], [0.16, {"BracoD": Vector3(1.0, 0, -0.7), "CotoveloD": Vector3(0.1, 0, 0), "BracoE": Vector3(1.0, 0, 0.7), "CotoveloE": Vector3(0.1, 0, 0),
		"Tronco": Vector3(-0.35, 0, 0), "Capa": Vector3(-0.5, 0, 0)}, {"Quadril": Vector3(0, -0.12, 0)}], [0.45, guarda]])
	# Combate Supremo: gira com as lâminas abertas
	var sp := []
	for i in 7:
		sp.append([0.93 * i / 6.0, {"Corpo": Vector3(0, TAU * i / 6.0 * 1.5, 0), "BracoD": Vector3(1.4, 0, 1.4), "BracoE": Vector3(1.4, 0, -1.4), "CotoveloD": Vector3(0.0, 0, 0), "CotoveloE": Vector3(0.0, 0, 0),
			"Capa": Vector3(-0.9, 0, 0), "Tronco": Vector3(-0.15, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}])
	sp[0][1] = guarda.merged({"Corpo": Vector3.ZERO})
	an("supremo", 0.93, false, sp)
	# investida com as lâminas pra frente
	an("investida", 0.4, true, [[0.0, {"BracoD": Vector3(1.4, 0, 0.1), "BracoE": Vector3(1.4, 0, -0.1), "Tronco": Vector3(-0.5, 0, 0), "PernaD": Vector3(-0.8, 0, 0), "PernaE": Vector3(0.6, 0, 0),
			"JoelhoE": Vector3(0.9, 0, 0), "Capa": Vector3(-1.0, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}],
		[0.2, {"BracoD": Vector3(1.4, 0, 0.1), "BracoE": Vector3(1.4, 0, -0.1), "Tronco": Vector3(-0.5, 0, 0), "PernaD": Vector3(0.6, 0, 0), "PernaE": Vector3(-0.8, 0, 0),
			"JoelhoD": Vector3(0.9, 0, 0), "Capa": Vector3(-1.1, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}],
		[0.4, {"BracoD": Vector3(1.4, 0, 0.1), "BracoE": Vector3(1.4, 0, -0.1), "Tronco": Vector3(-0.5, 0, 0), "PernaD": Vector3(-0.8, 0, 0), "PernaE": Vector3(0.6, 0, 0),
			"JoelhoE": Vector3(0.9, 0, 0), "Capa": Vector3(-1.0, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}]])

# ======================================================================
# 15. O Mestre das Competições (guardião do Ato 2) — armadura escura e roxa, coroa desgastada, espada larga
#     e escudo com o emblema da arena; capa roxa comprida. Bem maior que todo mundo (o modelo × 1,45 no jogo).
# ======================================================================

func _m_mestre_competicoes() -> void:
	humanoide({"quadril": 1.12, "coxa": 0.52, "canela": 0.55, "perna_l": 0.3, "tronco": Vector3(0.96, 0.86, 0.58), "curva": 0.0,
		"braco": 0.5, "antebraco": 0.46, "braco_l": 0.28, "mao": 0.25, "roupa": "armadura_escura", "calca": "capa_roxa", "canela_mat": "armadura_escura",
		"pe": "armadura_roxa", "manga": "armadura_roxa", "antebraco_mat": "armadura_escura", "pele": "pele_palida", "mao_mat": "armadura_roxa", "braco_abre": 0.22})
	# peitoral com placas roxas e frisos dourados gastos, emblema da arena (louros e duas espadas)
	bx("Tronco", Vector3(1.0, 0.56, 0.62), Vector3(0, 0.52, 0), "armadura_escura")
	for k in 3:
		bx("Tronco", Vector3(0.7 - k * 0.1, 0.07, 0.03), Vector3(0, 0.16 + k * 0.1, -0.3), "armadura_roxa")
	bx("Tronco", Vector3(1.02, 0.05, 0.64), Vector3(0, 0.8, 0), "ouro_gasto")
	bx("Tronco", Vector3(0.3, 0.3, 0.03), Vector3(0, 0.54, -0.32), "armadura_roxa")
	bx("Tronco", Vector3(0.04, 0.32, 0.03), Vector3(-0.06, 0.54, -0.335), "ouro_gasto", Vector3(0, 0, 0.6))
	bx("Tronco", Vector3(0.04, 0.32, 0.03), Vector3(0.06, 0.54, -0.335), "ouro_gasto", Vector3(0, 0, -0.6))
	for k in 5:
		bx("Tronco", Vector3(0.06, 0.05, 0.03), Vector3(0.16 * cos(k * 0.6 + 0.3), 0.46 + 0.16 * sin(k * 0.6 + 0.3) * 0.6, -0.335), "louro")
		bx("Tronco", Vector3(0.06, 0.05, 0.03), Vector3(-0.16 * cos(k * 0.6 + 0.3), 0.46 + 0.16 * sin(k * 0.6 + 0.3) * 0.6, -0.335), "louro")
	bx("Tronco", Vector3(1.02, 0.12, 0.66), Vector3(0, 0.02, 0), "couro_esc")
	bx("Tronco", Vector3(0.2, 0.16, 0.04), Vector3(0, 0.02, -0.34), "ouro_gasto")
	for k in 6:
		bx("Quadril", Vector3(0.15, 0.4, 0.07), Vector3(-0.38 + k * 0.152, -0.2, -0.3), "armadura_roxa" if k % 2 == 0 else "armadura_escura")
	# ombreiras enormes em camadas, com espetos
	for lado in ["D", "E"]:
		var sx := 1.0 if lado == "D" else -1.0
		bx("Braco" + lado, Vector3(0.5, 0.22, 0.56), Vector3(sx * 0.05, 0.06, 0), "armadura_escura")
		bx("Braco" + lado, Vector3(0.46, 0.14, 0.52), Vector3(sx * 0.08, -0.08, 0), "armadura_roxa")
		bx("Braco" + lado, Vector3(0.52, 0.04, 0.58), Vector3(sx * 0.05, 0.18, 0), "ouro_gasto")
		for k in 3:
			bx("Braco" + lado, Vector3(0.06, 0.2, 0.06), Vector3(sx * 0.1, 0.28, -0.16 + k * 0.16), "armadura_escura")
	par("JoelhoD", Vector3(0.36, 0.14, 0.36), Vector3(0, 0.0, -0.02), "armadura_roxa")
	par("CotoveloD", Vector3(0.32, 0.12, 0.32), Vector3(0, -0.04, 0), "ouro_gasto")
	# capa roxa comprida
	pv("Capa", "Tronco", Vector3(0, 0.82, 0.3))
	bx("Capa", Vector3(1.0, 1.75, 0.05), Vector3(0, -0.85, 0.03), "capa_roxa")
	bx("Capa", Vector3(1.02, 0.08, 0.06), Vector3(0, -1.7, 0.03), "ouro_gasto")
	bx("Capa", Vector3(0.24, 0.24, 0.02), Vector3(0, -0.6, 0.065), "ouro_gasto")
	bx("Pescoco", Vector3(0.34, 0.12, 0.34), Vector3(0, 0.05, 0), "armadura_escura")
	# elmo fechado escuro, olhos violeta e coroa desgastada (pontas quebradas)
	bx("Cabeca", Vector3(0.52, 0.5, 0.5), Vector3(0, 0.25, 0), "armadura_escura")
	bx("Cabeca", Vector3(0.44, 0.07, 0.02), Vector3(0, 0.3, -0.255), "preto")
	_olhos("Cabeca", 0.1, 0.3, -0.26, "orbe", 0.1, 0.045)
	bx("Cabeca", Vector3(0.06, 0.26, 0.03), Vector3(0, 0.12, -0.255), "armadura_roxa")
	for k in 4:
		bx("Cabeca", Vector3(0.03, 0.1, 0.02), Vector3(-0.15 + k * 0.1, 0.14, -0.255), "preto")
	par("Cabeca", Vector3(0.04, 0.3, 0.3), Vector3(0.27, 0.22, 0.0), "armadura_roxa")
	pv("Coroa", "Cabeca", Vector3(0, 0.52, 0), Vector3(0.05, 0, -0.1))
	bx("Coroa", Vector3(0.56, 0.1, 0.54), Vector3(0, 0.0, 0), "ouro_gasto")
	var pontas := [0.2, 0.12, 0.22, 0.06, 0.18] # algumas quebradas
	for k in 5:
		var a := -0.24 + k * 0.12
		bx("Coroa", Vector3(0.07, pontas[k], 0.06), Vector3(a, 0.05 + pontas[k] / 2, -0.25), "ouro_gasto")
		bx("Coroa", Vector3(0.07, pontas[4 - k], 0.06), Vector3(a, 0.05 + pontas[4 - k] / 2, 0.25), "ouro_gasto")
	bx("Coroa", Vector3(0.08, 0.08, 0.03), Vector3(0, 0.02, -0.275), "orbe")
	# espada larga (direita) e escudo com o emblema da arena (esquerda)
	pv("Espada", "MaoD", Vector3(0, -0.14, 0), Vector3(PI / 2, 0, 0))
	bx("Espada", Vector3(0.09, 0.26, 0.09), Vector3(0, 0.06, 0), "couro_esc")
	bx("Espada", Vector3(0.14, 0.1, 0.14), Vector3(0, 0.22, 0), "ouro_gasto")
	bx("Espada", Vector3(0.5, 0.08, 0.12), Vector3(0, -0.1, 0), "ouro_gasto")
	bx("Espada", Vector3(0.26, 1.4, 0.05), Vector3(0, -0.84, 0), "lamina_larga")
	bx("Espada", Vector3(0.05, 1.3, 0.06), Vector3(0, -0.8, 0), "armadura_roxa")
	bx("Espada", Vector3(0.18, 0.18, 0.05), Vector3(0, -1.58, 0), "lamina_larga", Vector3(0, 0, PI / 4))
	pv("Escudo", "CotoveloE", Vector3(-0.1, -0.3, -0.2), Vector3(0, -PI / 2, 0))
	bx("Escudo", Vector3(0.1, 1.2, 0.9), Vector3(0, 0, 0), "armadura_escura")
	for y in [-0.56, 0.56]:
		bx("Escudo", Vector3(0.12, 0.07, 0.92), Vector3(0, y, 0), "ouro_gasto")
	for z in [-0.42, 0.42]:
		bx("Escudo", Vector3(0.12, 1.2, 0.07), Vector3(0, 0, z), "ouro_gasto")
	bx("Escudo", Vector3(0.12, 0.5, 0.5), Vector3(-0.01, 0.05, 0), "armadura_roxa")
	bx("Escudo", Vector3(0.13, 0.42, 0.05), Vector3(-0.015, 0.05, 0), "ouro_gasto", Vector3(0.6, 0, 0))
	bx("Escudo", Vector3(0.13, 0.42, 0.05), Vector3(-0.015, 0.05, 0), "ouro_gasto", Vector3(-0.6, 0, 0))
	bx("Escudo", Vector3(0.13, 0.1, 0.1), Vector3(-0.02, 0.05, 0), "orbe")
	anims_humanoide(1.5, 0.3, 0.2)
	var guarda := {"BracoD": Vector3(0.5, 0, 0.2), "CotoveloD": Vector3(0.6, 0, 0), "BracoE": Vector3(0.7, 0, -0.1), "CotoveloE": Vector3(0.9, 0, 0)}
	an("parado", 2.4, true, [[0.0, guarda, {"Quadril": Vector3.ZERO}], [1.2, guarda.merged({"Tronco": Vector3(-0.05, 0.08, 0), "Capa": Vector3(-0.08, 0, 0), "Cabeca": Vector3(0.05, 0.25, 0)}), {"Quadril": Vector3(0, -0.03, 0)}],
		[2.4, guarda, {"Quadril": Vector3.ZERO}]])
	var alto := {"BracoD": Vector3(2.7, 0, 0.3), "CotoveloD": Vector3(0.5, 0, 0), "BracoE": Vector3(0.9, 0, -0.1), "CotoveloE": Vector3(0.9, 0, 0), "Tronco": Vector3(0.15, 0.35, 0)}
	an("preparar", 0.7, true, [[0.0, alto, {"Quadril": Vector3(0, -0.06, 0)}], [0.35, alto.merged({"Tronco": Vector3(0.2, 0.4, 0)}, true), {"Quadril": Vector3(0, -0.08, 0)}], [0.7, alto, {"Quadril": Vector3(0, -0.06, 0)}]])
	an("atacar", 0.5, false, [[0.0, alto], [0.16, {"BracoD": Vector3(0.9, 0, -0.3), "CotoveloD": Vector3(0.1, 0, 0), "BracoE": Vector3(0.9, 0, -0.1), "CotoveloE": Vector3(0.9, 0, 0),
		"Tronco": Vector3(-0.35, -0.3, 0), "Capa": Vector3(-0.4, 0, 0)}, {"Quadril": Vector3(0, -0.14, 0)}], [0.5, guarda]])
	# Sequência do Campeão: direita, esquerda, de cima (três golpes em 0,9 s)
	an("sequencia", 1.55, false, [[0.0, guarda],
		[0.12, {"BracoD": Vector3(1.3, 0, -0.9), "CotoveloD": Vector3(0.2, 0, 0), "Tronco": Vector3(-0.2, -0.5, 0), "BracoE": Vector3(0.9, 0, -0.1), "CotoveloE": Vector3(0.9, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}],
		[0.74, {"BracoD": Vector3(1.3, 0, 0.9), "CotoveloD": Vector3(0.2, 0, 0), "Tronco": Vector3(-0.2, 0.5, 0), "BracoE": Vector3(0.9, 0, -0.1), "CotoveloE": Vector3(0.9, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}],
		[1.12, {"BracoD": Vector3(2.9, 0, 0.1), "CotoveloD": Vector3(0.3, 0, 0), "Tronco": Vector3(0.15, 0, 0)}, {"Quadril": Vector3(0, -0.04, 0)}],
		[1.36, {"BracoD": Vector3(0.8, 0, 0.0), "CotoveloD": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.4, 0, 0), "Capa": Vector3(-0.5, 0, 0)}, {"Quadril": Vector3(0, -0.16, 0)}], [1.55, guarda]])
	# Golpe do Gladiador: a espada sobe devagar com as duas mãos e desce cravando no chão
	var sobe := {"BracoD": Vector3(3.0, 0, 0.2), "CotoveloD": Vector3(0.3, 0, 0), "BracoE": Vector3(3.0, 0, -0.2), "CotoveloE": Vector3(0.3, 0, 0), "Tronco": Vector3(0.25, 0, 0), "Capa": Vector3(0.2, 0, 0)}
	an("golpe_gladiador", 0.8, false, [[0.0, sobe, {"Quadril": Vector3(0, 0.04, 0)}],
		[0.18, {"BracoD": Vector3(0.6, 0, 0.1), "CotoveloD": Vector3(0.0, 0, 0), "BracoE": Vector3(0.6, 0, -0.1), "CotoveloE": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.6, 0, 0),
			"PernaD": Vector3(-0.4, 0, 0), "PernaE": Vector3(0.6, 0, 0), "JoelhoE": Vector3(0.6, 0, 0), "Capa": Vector3(-0.7, 0, 0)}, {"Quadril": Vector3(0, -0.28, 0)}],
		[0.6, {"BracoD": Vector3(0.6, 0, 0.1), "CotoveloD": Vector3(0.0, 0, 0), "BracoE": Vector3(0.6, 0, -0.1), "CotoveloE": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.6, 0, 0),
			"PernaD": Vector3(-0.4, 0, 0), "PernaE": Vector3(0.6, 0, 0), "JoelhoE": Vector3(0.6, 0, 0)}, {"Quadril": Vector3(0, -0.28, 0)}], [0.8, guarda]])
	# Armadilha da Arena: bate a espada no escudo e aponta pro chão
	an("armadilha_arena", 0.7, false, [[0.0, guarda], [0.25, {"BracoD": Vector3(1.6, 0, -0.8), "CotoveloD": Vector3(1.0, 0, 0), "BracoE": Vector3(1.3, 0, 0.3), "CotoveloE": Vector3(0.5, 0, 0)}],
		[0.45, {"BracoD": Vector3(0.8, 0, 0.3), "CotoveloD": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.3, 0, 0), "Cabeca": Vector3(0.3, 0, 0)}], [0.7, guarda]])
	# Grito de Incentivo: ergue a espada e o escudo e ruge
	an("grito", 0.9, false, [[0.0, guarda], [0.3, {"BracoD": Vector3(3.0, 0, 0.4), "CotoveloD": Vector3(0.0, 0, 0), "BracoE": Vector3(2.6, 0, -0.5), "CotoveloE": Vector3(0.2, 0, 0),
		"Cabeca": Vector3(-0.45, 0, 0), "Tronco": Vector3(0.2, 0, 0), "Capa": Vector3(0.3, 0, 0)}, {"Quadril": Vector3(0, 0.05, 0)}],
		[0.65, {"BracoD": Vector3(2.9, 0, 0.5), "CotoveloD": Vector3(0.0, 0, 0), "BracoE": Vector3(2.5, 0, -0.6), "CotoveloE": Vector3(0.2, 0, 0), "Cabeca": Vector3(-0.4, 0, 0), "Tronco": Vector3(0.2, 0, 0)}], [0.9, guarda]])
	# Desafio do Mestre: aponta a espada pro herói, bate no peito
	an("desafio_mestre", 0.8, false, [[0.0, guarda], [0.3, {"BracoD": Vector3(1.6, 0, 0.0), "CotoveloD": Vector3(0.0, 0, 0), "BracoE": Vector3(1.2, 0, 0.6), "CotoveloE": Vector3(1.8, 0, 0), "Tronco": Vector3(0.1, 0, 0)}],
		[0.55, {"BracoD": Vector3(1.6, 0, 0.0), "CotoveloD": Vector3(0.0, 0, 0), "BracoE": Vector3(1.0, 0, 0.8), "CotoveloE": Vector3(2.0, 0, 0), "Tronco": Vector3(0.15, 0, 0), "Cabeca": Vector3(-0.2, 0, 0)}], [0.8, guarda]])
	lib.add_animation("investida", lib.get_animation("correr").duplicate())


# ======================================================================
# Ato 3 — O Coliseu do Banquete
# ======================================================================

## Elmo de guarda do coliseu (aço com penacho vermelho).
func _elmo_guarda(piv: String, w: float, h: float, mat := "aco") -> void:
	bx(piv, Vector3(w, h, w * 0.96), Vector3(0, h / 2, 0), mat)
	bx(piv, Vector3(w * 0.86, 0.05, 0.02), Vector3(0, h * 0.55, -w * 0.49), "preto")
	_olhos(piv, w * 0.2, h * 0.55, -w * 0.5, "olho_vermelho", w * 0.2, 0.035)
	bx(piv, Vector3(0.05, h * 0.5, 0.02), Vector3(0, h * 0.3, -w * 0.49), "aco_esc")
	for k in 5:
		bx(piv, Vector3(0.07, 0.14 - absf(k - 2) * 0.02, 0.08), Vector3(0, h + 0.06, -w * 0.4 + k * w * 0.2), "pena_vermelha")

func _m_sentinela() -> void:
	humanoide({"quadril": 0.9, "coxa": 0.44, "canela": 0.44, "perna_l": 0.17, "tronco": Vector3(0.5, 0.6, 0.3),
		"braco": 0.36, "antebraco": 0.34, "braco_l": 0.14, "mao": 0.14, "roupa": "guarda_vermelho", "calca": "guarda_vermelho", "canela_mat": "aco",
		"pe": "couro_esc", "manga": "aco", "antebraco_mat": "couro", "pele": "pele_humana_esc", "mao_mat": "couro_esc"})
	bx("Tronco", Vector3(0.54, 0.36, 0.34), Vector3(0, 0.4, 0), "aco")
	bx("Tronco", Vector3(0.2, 0.2, 0.02), Vector3(0, 0.4, -0.18), "guarda_ouro")
	bx("Tronco", Vector3(0.56, 0.07, 0.34), Vector3(0, 0.05, 0), "couro_esc")
	par("BracoD", Vector3(0.24, 0.12, 0.26), Vector3(0.02, 0.0, 0), "aco")
	_elmo_guarda("Cabeca", 0.36, 0.36)
	# lança longa
	pv("Lanca", "MaoD", Vector3(0, -0.06, 0), Vector3(PI / 2, 0, 0))
	bx("Lanca", Vector3(0.05, 2.2, 0.05), Vector3(0, -0.5, 0), "madeira_esc")
	bx("Lanca", Vector3(0.1, 0.3, 0.03), Vector3(0, -1.72, 0), "aco")
	bx("Lanca", Vector3(0.12, 0.05, 0.12), Vector3(0, -1.55, 0), "guarda_ouro")
	pv("Broquel", "CotoveloE", Vector3(-0.08, -0.2, 0), Vector3(0, -PI / 2, 0))
	bx("Broquel", Vector3(0.06, 0.4, 0.4), Vector3(0, 0, 0), "guarda_vermelho")
	bx("Broquel", Vector3(0.07, 0.14, 0.14), Vector3(-0.01, 0, 0), "guarda_ouro")
	anims_humanoide(1.0, 0.45, 0.3)
	var guarda := {"BracoD": Vector3(0.6, 0, 0.1), "CotoveloD": Vector3(0.9, 0, 0), "BracoE": Vector3(0.5, 0, -0.2), "CotoveloE": Vector3(0.8, 0, 0)}
	an("parado", 2.0, true, [[0.0, guarda], [1.0, guarda.merged({"Cabeca": Vector3(0, 0.25, 0)})], [2.0, guarda]])
	var recua := {"BracoD": Vector3(0.2, 0, 0.3), "CotoveloD": Vector3(1.4, 0, 0), "Tronco": Vector3(0.1, 0.4, 0), "PernaE": Vector3(-0.4, 0, 0), "PernaD": Vector3(0.3, 0, 0)}
	an("preparar", 0.5, true, [[0.0, recua], [0.25, recua.merged({"Tronco": Vector3(0.15, 0.45, 0)}, true)], [0.5, recua]])
	an("atacar", 0.4, false, [[0.0, recua], [0.12, {"BracoD": Vector3(1.5, 0, 0.0), "CotoveloD": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.25, -0.2, 0), "PernaE": Vector3(-0.6, 0, 0)}], [0.4, guarda]])
	an("estocada", 0.35, true, [[0.0, {"BracoD": Vector3(1.55, 0, 0), "CotoveloD": Vector3(0, 0, 0), "Tronco": Vector3(-0.4, 0, 0), "PernaE": Vector3(-0.8, 0, 0), "PernaD": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.08, 0)}],
		[0.35, {"BracoD": Vector3(1.55, 0, 0), "CotoveloD": Vector3(0, 0, 0), "Tronco": Vector3(-0.4, 0, 0), "PernaE": Vector3(-0.8, 0, 0), "PernaD": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.08, 0)}]])

func _m_escudeiro() -> void:
	humanoide({"quadril": 0.92, "coxa": 0.44, "canela": 0.44, "perna_l": 0.22, "tronco": Vector3(0.66, 0.64, 0.42),
		"braco": 0.38, "antebraco": 0.36, "braco_l": 0.18, "mao": 0.17, "roupa": "aco_esc", "calca": "guarda_vermelho", "canela_mat": "aco_esc",
		"pe": "aco_esc", "manga": "aco", "antebraco_mat": "aco_esc", "pele": "pele_humana", "mao_mat": "aco_esc"})
	bx("Tronco", Vector3(0.7, 0.42, 0.46), Vector3(0, 0.42, 0), "aco")
	for k in 3:
		bx("Tronco", Vector3(0.6, 0.05, 0.02), Vector3(0, 0.25 + k * 0.12, -0.235), "guarda_ouro" if k == 1 else "aco_esc")
	par("BracoD", Vector3(0.3, 0.16, 0.32), Vector3(0.02, 0.0, 0), "aco")
	bx("Cabeca", Vector3(0.42, 0.42, 0.42), Vector3(0, 0.2, 0), "aco_esc")
	bx("Cabeca", Vector3(0.36, 0.04, 0.02), Vector3(0, 0.24, -0.215), "preto")
	for k in 4:
		bx("Cabeca", Vector3(0.025, 0.14, 0.02), Vector3(-0.12 + k * 0.08, 0.1, -0.215), "preto")
	_olhos("Cabeca", 0.08, 0.24, -0.22, "olho_vermelho", 0.08, 0.03)
	# escudo-muralha enorme, com uma bandeja/garfo do banquete pintados
	pv("Escudo", "CotoveloE", Vector3(-0.12, -0.22, -0.18), Vector3(0, -PI / 2, 0))
	bx("Escudo", Vector3(0.1, 1.3, 0.8), Vector3(0, 0, 0), "madeira_esc")
	for z in [-0.38, 0.38]:
		bx("Escudo", Vector3(0.12, 1.32, 0.06), Vector3(0, 0, z), "aco")
	for y in [-0.6, 0.0, 0.6]:
		bx("Escudo", Vector3(0.12, 0.06, 0.82), Vector3(0, y, 0), "aco")
	bx("Escudo", Vector3(0.12, 0.5, 0.06), Vector3(-0.01, 0.25, 0), "guarda_ouro")
	for z in [-0.08, 0.0, 0.08]:
		bx("Escudo", Vector3(0.12, 0.16, 0.025), Vector3(-0.01, 0.56, z), "guarda_ouro")
	pv("Maca", "MaoD", Vector3(0, -0.08, 0), Vector3(PI / 2, 0, 0))
	bx("Maca", Vector3(0.06, 0.6, 0.06), Vector3(0, -0.2, 0), "madeira_esc")
	bx("Maca", Vector3(0.18, 0.2, 0.18), Vector3(0, -0.56, 0), "aco_esc")
	anims_humanoide(1.4, 0.3, 0.15)
	var guarda := {"BracoE": Vector3(0.9, 0, -0.2), "CotoveloE": Vector3(1.0, 0, 0), "BracoD": Vector3(0.3, 0, 0.2), "CotoveloD": Vector3(0.5, 0, 0)}
	an("parado", 2.2, true, [[0.0, guarda], [1.1, guarda.merged({"Tronco": Vector3(-0.04, 0, 0)})], [2.2, guarda]])
	var alto := guarda.merged({"BracoD": Vector3(2.6, 0, 0.3), "CotoveloD": Vector3(0.4, 0, 0)}, true)
	an("preparar", 0.6, true, [[0.0, alto], [0.3, alto.merged({"Tronco": Vector3(0.1, 0.2, 0)})], [0.6, alto]])
	an("atacar", 0.45, false, [[0.0, alto], [0.15, guarda.merged({"BracoD": Vector3(0.8, 0, -0.2), "CotoveloD": Vector3(0.1, 0, 0), "Tronco": Vector3(-0.3, -0.2, 0)}, true), {"Quadril": Vector3(0, -0.08, 0)}], [0.45, guarda]])
	# Muralha: escudo cravado na frente, agachado
	var muro := {"BracoE": Vector3(1.4, 0, 0.3), "CotoveloE": Vector3(0.4, 0, 0), "Tronco": Vector3(-0.2, 0, 0), "PernaD": Vector3(0.5, 0, 0), "PernaE": Vector3(-0.6, 0, 0), "JoelhoD": Vector3(0.8, 0, 0), "JoelhoE": Vector3(0.6, 0, 0)}
	an("escudo", 1.0, true, [[0.0, muro, {"Quadril": Vector3(0, -0.16, 0)}], [0.5, muro.merged({"Cabeca": Vector3(0.1, 0, 0)}), {"Quadril": Vector3(0, -0.18, 0)}], [1.0, muro, {"Quadril": Vector3(0, -0.16, 0)}]])

func _m_arremessador() -> void:
	humanoide({"quadril": 0.86, "coxa": 0.42, "canela": 0.42, "perna_l": 0.16, "tronco": Vector3(0.48, 0.56, 0.3), "curva": 0.12,
		"braco": 0.36, "antebraco": 0.34, "braco_l": 0.14, "mao": 0.14, "roupa": "fuligem", "calca": "couro_esc", "canela_mat": "couro_esc",
		"pe": "preto", "manga": "fuligem", "antebraco_mat": "pele_humana_esc", "pele": "pele_humana_esc", "mao_mat": "couro"})
	bx("Tronco", Vector3(0.5, 0.5, 0.06), Vector3(0, 0.3, -0.16), "avental_sujo")
	bx("Tronco", Vector3(0.52, 0.06, 0.32), Vector3(0, 0.08, 0), "couro_esc")
	bx("Cabeca", Vector3(0.36, 0.36, 0.36), Vector3(0, 0.18, 0), "pele_humana_esc")
	bx("Cabeca", Vector3(0.4, 0.14, 0.4), Vector3(0, 0.36, 0), "capuz")
	bx("Cabeca", Vector3(0.34, 0.12, 0.02), Vector3(0, 0.1, -0.185), "fuligem") # lenço no rosto
	_olhos("Cabeca", 0.08, 0.24, -0.185, "brasa", 0.07, 0.035)
	# panela de brasas presa nas costas + uma na mão
	pv("Panela", "MaoD", Vector3(0, -0.1, 0))
	bx("Panela", Vector3(0.3, 0.16, 0.3), Vector3(0, -0.08, 0), "ferro")
	bx("Panela", Vector3(0.24, 0.04, 0.24), Vector3(0, 0.0, 0), "brasa")
	bx("Panela", Vector3(0.04, 0.04, 0.2), Vector3(0.17, -0.06, 0), "ferro")
	bx("Tronco", Vector3(0.36, 0.28, 0.24), Vector3(0, 0.36, 0.28), "ferro")
	bx("Tronco", Vector3(0.3, 0.05, 0.2), Vector3(0, 0.52, 0.28), "brasa")
	anims_humanoide(1.0, 0.45, 0.35)
	var arma := {"BracoD": Vector3(-0.6, 0, 0.4), "CotoveloD": Vector3(1.2, 0, 0), "Tronco": Vector3(0.15, 0.4, 0)}
	an("preparar", 0.7, true, [[0.0, arma], [0.35, arma.merged({"Tronco": Vector3(0.2, 0.5, 0)}, true)], [0.7, arma]])
	var lanca := [[0.0, arma], [0.15, {"BracoD": Vector3(2.4, 0, 0.1), "CotoveloD": Vector3(0.1, 0, 0), "Tronco": Vector3(-0.3, -0.3, 0)}], [0.5, {}]]
	an("atacar", 0.5, false, lanca)
	an("panela", 0.5, false, lanca)

func _m_garcom() -> void:
	humanoide({"quadril": 0.92, "coxa": 0.46, "canela": 0.46, "perna_l": 0.13, "tronco": Vector3(0.42, 0.56, 0.24),
		"braco": 0.38, "antebraco": 0.36, "braco_l": 0.11, "mao": 0.12, "roupa": "preto", "calca": "preto", "canela_mat": "preto",
		"pe": "preto", "manga": "preto", "antebraco_mat": "branco", "pele": "pele_cinza", "mao_mat": "branco"})
	bx("Tronco", Vector3(0.16, 0.5, 0.02), Vector3(0, 0.3, -0.125), "branco")
	bx("Tronco", Vector3(0.14, 0.06, 0.03), Vector3(0, 0.52, -0.135), "sangue_molho") # gravata borboleta
	bx("Tronco", Vector3(0.44, 0.34, 0.03), Vector3(0, -0.06, -0.13), "avental")
	for k in 3:
		bx("Tronco", Vector3(0.03, 0.03, 0.02), Vector3(0, 0.2 + k * 0.1, -0.135), "guarda_ouro")
	bx("Cabeca", Vector3(0.32, 0.36, 0.32), Vector3(0, 0.18, 0), "pele_cinza")
	bx("Cabeca", Vector3(0.34, 0.08, 0.34), Vector3(0, 0.38, 0.0), "preto")
	bx("Cabeca", Vector3(0.2, 0.03, 0.02), Vector3(0, 0.08, -0.165), "boca")
	bx("Cabeca", Vector3(0.12, 0.02, 0.02), Vector3(0, 0.12, -0.17), "preto") # bigode fino
	_olhos("Cabeca", 0.07, 0.22, -0.165, "olho_lima", 0.06, 0.03)
	# bandeja com cloche na mão esquerda, toalha no braço
	pv("Bandeja", "MaoE", Vector3(0, -0.04, 0))
	bx("Bandeja", Vector3(0.5, 0.03, 0.5), Vector3(0, 0, -0.12), "prata")
	bx("Bandeja", Vector3(0.3, 0.16, 0.3), Vector3(0, 0.09, -0.12), "prata")
	bx("Bandeja", Vector3(0.06, 0.05, 0.06), Vector3(0, 0.2, -0.12), "prata")
	bx("CotoveloD", Vector3(0.14, 0.2, 0.04), Vector3(0, -0.12, -0.07), "branco")
	anims_humanoide(0.85, 0.5, 0.25)
	var serve := {"BracoE": Vector3(1.0, 0, -0.2), "CotoveloE": Vector3(1.5, 0, 0)}
	an("parado", 1.6, true, [[0.0, serve], [0.8, serve.merged({"Cabeca": Vector3(0, -0.2, 0), "Tronco": Vector3(0.05, 0, 0)})], [1.6, serve]])
	an("preparar", 0.5, true, [[0.0, serve.merged({"BracoD": Vector3(1.2, 0, 0.3)})], [0.25, serve.merged({"BracoD": Vector3(1.4, 0, 0.2)})], [0.5, serve.merged({"BracoD": Vector3(1.2, 0, 0.3)})]])
	an("atacar", 0.35, false, [[0.0, serve], [0.1, serve.merged({"BracoD": Vector3(1.6, 0, -0.4), "Tronco": Vector3(-0.2, 0, 0)})], [0.35, serve]])
	# serve a cura: ergue a bandeja e abre o cloche
	var cura := {"BracoE": Vector3(2.8, 0, -0.1), "CotoveloE": Vector3(0.3, 0, 0), "BracoD": Vector3(2.4, 0, 0.3), "Cabeca": Vector3(-0.3, 0, 0)}
	an("cura", 1.2, true, [[0.0, cura], [0.6, cura.merged({"Tronco": Vector3(-0.1, 0, 0)})], [1.2, cura]])

func _m_carrasco() -> void:
	humanoide({"quadril": 1.0, "coxa": 0.46, "canela": 0.48, "perna_l": 0.26, "tronco": Vector3(0.86, 0.72, 0.56), "curva": 0.1,
		"braco": 0.44, "antebraco": 0.42, "braco_l": 0.24, "mao": 0.22, "roupa": "pele_humana", "calca": "couro_esc", "canela_mat": "couro_esc",
		"pe": "preto", "manga": "pele_humana", "antebraco_mat": "pele_humana", "pele": "pele_humana", "mao_mat": "couro_esc"})
	bx("Tronco", Vector3(0.9, 0.48, 0.62), Vector3(0, 0.24, -0.02), "pele_humana") # pança
	bx("Tronco", Vector3(0.7, 0.7, 0.04), Vector3(0, 0.3, -0.34), "avental_sujo")
	for k in 4:
		bx("Tronco", Vector3(0.08 + k * 0.03, 0.05, 0.02), Vector3(-0.2 + k * 0.14, 0.1 + (k % 2) * 0.24, -0.36), "sangue_molho")
	bx("Tronco", Vector3(0.9, 0.08, 0.64), Vector3(0, 0.0, 0), "couro_esc")
	bx("Cabeca", Vector3(0.46, 0.44, 0.44), Vector3(0, 0.22, 0), "capuz") # capuz de carrasco
	bx("Cabeca", Vector3(0.3, 0.07, 0.02), Vector3(0, 0.28, -0.225), "preto")
	_olhos("Cabeca", 0.08, 0.28, -0.23, "olho_vermelho", 0.08, 0.04)
	bx("Cabeca", Vector3(0.2, 0.2, 0.2), Vector3(0, 0.52, 0.05), "capuz", Vector3(0.3, 0, 0))
	# cutelo enorme
	pv("Cutelo", "MaoD", Vector3(0, -0.12, 0), Vector3(PI / 2, 0, 0))
	bx("Cutelo", Vector3(0.08, 0.5, 0.08), Vector3(0, 0.0, 0), "madeira_esc")
	bx("Cutelo", Vector3(0.6, 0.9, 0.05), Vector3(0.18, -0.65, 0), "aco")
	bx("Cutelo", Vector3(0.6, 0.06, 0.06), Vector3(0.18, -1.1, 0), "lamina")
	bx("Cutelo", Vector3(0.1, 0.1, 0.06), Vector3(0.36, -0.36, 0), "preto")
	anims_humanoide(1.5, 0.3, 0.2)
	var alto := {"BracoD": Vector3(2.9, 0, 0.2), "CotoveloD": Vector3(0.7, 0, 0), "BracoE": Vector3(2.6, 0, -0.4), "CotoveloE": Vector3(0.7, 0, 0), "Tronco": Vector3(0.25, 0, 0)}
	an("preparar", 1.1, true, [[0.0, alto, {"Quadril": Vector3(0, -0.04, 0)}], [0.55, alto.merged({"Tronco": Vector3(0.32, 0, 0)}, true), {"Quadril": Vector3(0, -0.06, 0)}], [1.1, alto, {"Quadril": Vector3(0, -0.04, 0)}]])
	var corte := [[0.0, alto], [0.18, {"BracoD": Vector3(0.7, 0, -0.1), "CotoveloD": Vector3(0.0, 0, 0), "BracoE": Vector3(0.6, 0, 0.1), "Tronco": Vector3(-0.5, 0, 0)}, {"Quadril": Vector3(0, -0.18, 0)}], [0.7, {}]]
	an("atacar", 0.7, false, corte)
	an("corte", 0.7, false, corte)

func _m_vigia() -> void:
	humanoide({"quadril": 0.94, "coxa": 0.46, "canela": 0.46, "perna_l": 0.15, "tronco": Vector3(0.44, 0.6, 0.26),
		"braco": 0.38, "antebraco": 0.36, "braco_l": 0.12, "mao": 0.13, "roupa": "azul_noite", "calca": "preto", "canela_mat": "couro_esc",
		"pe": "couro_esc", "manga": "azul_noite", "antebraco_mat": "couro_esc", "pele": "pele_humana", "mao_mat": "couro_esc"})
	bx("Tronco", Vector3(0.46, 0.3, 0.28), Vector3(0, 0.46, 0), "couro_esc")
	bx("Tronco", Vector3(0.06, 0.66, 0.04), Vector3(0, 0.3, -0.14), "guarda_vermelho", Vector3(0, 0, 0.6))
	pv("Capa", "Tronco", Vector3(0, 0.6, 0.14))
	bx("Capa", Vector3(0.5, 1.1, 0.04), Vector3(0, -0.52, 0.02), "azul_noite")
	bx("Cabeca", Vector3(0.34, 0.36, 0.34), Vector3(0, 0.18, 0), "pele_humana")
	bx("Cabeca", Vector3(0.4, 0.26, 0.4), Vector3(0, 0.3, 0.02), "azul_noite") # capuz
	bx("Cabeca", Vector3(0.34, 0.2, 0.02), Vector3(0, 0.06, -0.175), "preto")
	bx("Cabeca", Vector3(0.1, 0.1, 0.06), Vector3(0.08, 0.22, -0.19), "brasa") # luneta no olho
	_olhos("Cabeca", 0.08, 0.22, -0.18, "olho_vermelho", 0.06, 0.03)
	# besta pesada
	pv("Besta", "MaoD", Vector3(0, -0.06, -0.06), Vector3(PI / 2, 0, 0))
	bx("Besta", Vector3(0.08, 0.7, 0.08), Vector3(0, -0.24, 0), "madeira_esc")
	bx("Besta", Vector3(0.8, 0.06, 0.06), Vector3(0, -0.5, 0), "madeira")
	bx("Besta", Vector3(0.03, 0.5, 0.03), Vector3(0, -0.4, -0.06), "olho_vermelho")
	bx("Tronco", Vector3(0.16, 0.4, 0.16), Vector3(0.18, 0.4, 0.2), "couro", Vector3(0, 0, 0.4))
	anims_humanoide(1.0, 0.45, 0.25)
	var mira := {"BracoD": Vector3(1.5, 0, 0.1), "CotoveloD": Vector3(0.2, 0, 0), "BracoE": Vector3(1.4, 0, -0.5), "CotoveloE": Vector3(0.5, 0, 0), "Cabeca": Vector3(0, -0.15, 0)}
	an("preparar", 0.6, true, [[0.0, mira], [0.3, mira.merged({"Tronco": Vector3(0.03, 0, 0)})], [0.6, mira]])
	var tiro := [[0.0, mira], [0.08, mira.merged({"BracoD": Vector3(1.75, 0, 0.1), "Tronco": Vector3(0.15, 0, 0)}, true)], [0.45, {}]]
	an("atacar", 0.45, false, tiro)
	an("disparo", 0.45, false, tiro)

func _m_campeao_coliseu() -> void:
	humanoide({"quadril": 1.1, "coxa": 0.52, "canela": 0.54, "perna_l": 0.26, "tronco": Vector3(0.84, 0.82, 0.5),
		"braco": 0.48, "antebraco": 0.46, "braco_l": 0.24, "mao": 0.22, "roupa": "guarda_ouro", "calca": "guarda_vermelho", "canela_mat": "guarda_ouro",
		"pe": "aco_esc", "manga": "pele_bronze", "antebraco_mat": "guarda_ouro", "pele": "pele_bronze", "mao_mat": "aco_esc", "braco_abre": 0.18})
	bx("Tronco", Vector3(0.88, 0.52, 0.54), Vector3(0, 0.5, 0), "guarda_ouro")
	par("Tronco", Vector3(0.3, 0.22, 0.03), Vector3(0.18, 0.54, -0.28), "ouro_gasto")
	bx("Tronco", Vector3(0.9, 0.1, 0.56), Vector3(0, 0.02, 0), "guarda_vermelho")
	for k in 7:
		bx("Quadril", Vector3(0.11, 0.36, 0.06), Vector3(-0.33 + k * 0.11, -0.18, -0.26), "guarda_vermelho" if k % 2 == 0 else "guarda_ouro")
	for lado in ["D", "E"]:
		var sx := 1.0 if lado == "D" else -1.0
		bx("Braco" + lado, Vector3(0.46, 0.22, 0.5), Vector3(sx * 0.04, 0.05, 0), "guarda_ouro")
		bx("Braco" + lado, Vector3(0.48, 0.05, 0.52), Vector3(sx * 0.04, -0.07, 0), "guarda_vermelho")
	pv("Capa", "Tronco", Vector3(0, 0.78, 0.26))
	bx("Capa", Vector3(0.9, 1.6, 0.05), Vector3(0, -0.78, 0.02), "guarda_vermelho")
	bx("Capa", Vector3(0.92, 0.08, 0.06), Vector3(0, -1.56, 0.02), "guarda_ouro")
	bx("Cabeca", Vector3(0.48, 0.46, 0.46), Vector3(0, 0.23, 0), "guarda_ouro")
	bx("Cabeca", Vector3(0.4, 0.06, 0.02), Vector3(0, 0.27, -0.235), "preto")
	_olhos("Cabeca", 0.09, 0.27, -0.24, "olho_vermelho", 0.09, 0.04)
	bx("Cabeca", Vector3(0.06, 0.26, 0.02), Vector3(0, 0.12, -0.235), "ouro_gasto")
	pv("Crista", "Cabeca", Vector3(0, 0.48, 0))
	for k in 7:
		bx("Crista", Vector3(0.09, 0.26 - absf(k - 3) * 0.04, 0.1), Vector3(0, 0.12, -0.3 + k * 0.1), "pena_vermelha")
	pv("Espada", "MaoD", Vector3(0, -0.12, 0), Vector3(PI / 2, 0, 0))
	bx("Espada", Vector3(0.08, 0.22, 0.08), Vector3(0, 0.04, 0), "couro_esc")
	bx("Espada", Vector3(0.4, 0.07, 0.1), Vector3(0, -0.1, 0), "guarda_ouro")
	bx("Espada", Vector3(0.18, 1.2, 0.04), Vector3(0, -0.72, 0), "lamina")
	pv("Escudo", "CotoveloE", Vector3(-0.1, -0.28, -0.18), Vector3(0, -PI / 2, 0))
	bx("Escudo", Vector3(0.1, 0.9, 0.9), Vector3(0, 0, 0), "guarda_vermelho")
	bx("Escudo", Vector3(0.12, 0.92, 0.08), Vector3(0, 0, 0), "guarda_ouro")
	bx("Escudo", Vector3(0.12, 0.08, 0.92), Vector3(0, 0, 0), "guarda_ouro")
	bx("Escudo", Vector3(0.13, 0.22, 0.22), Vector3(-0.01, 0, 0), "ouro_gasto")
	anims_humanoide(1.3, 0.35, 0.25)
	var guarda := {"BracoD": Vector3(0.6, 0, 0.25), "CotoveloD": Vector3(0.7, 0, 0), "BracoE": Vector3(0.8, 0, -0.2), "CotoveloE": Vector3(0.9, 0, 0)}
	an("parado", 2.0, true, [[0.0, guarda], [1.0, guarda.merged({"Capa": Vector3(-0.1, 0, 0), "Cabeca": Vector3(0, 0.2, 0)})], [2.0, guarda]])
	var alto := guarda.merged({"BracoD": Vector3(2.7, 0, 0.3), "CotoveloD": Vector3(0.5, 0, 0), "Tronco": Vector3(0.15, 0.3, 0)}, true)
	an("preparar", 0.6, true, [[0.0, alto], [0.3, alto.merged({"Tronco": Vector3(0.2, 0.35, 0)}, true)], [0.6, alto]])
	an("atacar", 0.45, false, [[0.0, alto], [0.15, guarda.merged({"BracoD": Vector3(0.9, 0, -0.4), "CotoveloD": Vector3(0.1, 0, 0), "Tronco": Vector3(-0.35, -0.3, 0), "Capa": Vector3(-0.4, 0, 0)}, true), {"Quadril": Vector3(0, -0.12, 0)}], [0.45, guarda]])
	var muro := {"BracoE": Vector3(1.4, 0, 0.3), "CotoveloE": Vector3(0.4, 0, 0), "BracoD": Vector3(0.3, 0, 0.4), "Tronco": Vector3(-0.15, 0, 0), "PernaE": Vector3(-0.5, 0, 0), "JoelhoD": Vector3(0.5, 0, 0)}
	an("escudo", 1.0, true, [[0.0, muro, {"Quadril": Vector3(0, -0.12, 0)}], [1.0, muro, {"Quadril": Vector3(0, -0.12, 0)}]])
	var inv := {"BracoE": Vector3(1.4, 0, 0.3), "CotoveloE": Vector3(0.4, 0, 0), "BracoD": Vector3(1.2, 0, 0.2), "Tronco": Vector3(-0.5, 0, 0), "Capa": Vector3(-1.0, 0, 0)}
	an("investida", 0.4, true, [[0.0, inv.merged({"PernaD": Vector3(-0.8, 0, 0), "PernaE": Vector3(0.6, 0, 0)}), {"Quadril": Vector3(0, -0.1, 0)}],
		[0.2, inv.merged({"PernaD": Vector3(0.6, 0, 0), "PernaE": Vector3(-0.8, 0, 0)}), {"Quadril": Vector3(0, -0.1, 0)}],
		[0.4, inv.merged({"PernaD": Vector3(-0.8, 0, 0), "PernaE": Vector3(0.6, 0, 0)}), {"Quadril": Vector3(0, -0.1, 0)}]])

# ======================================================================
# O Clone do Devorador (boss final da ilha) — GIGANTE e GORDO (~7 m no jogo). Corpo roxo do Devorador com
# uma pança enorme e bocarra; fase 1 disfarçado de campeão: armadura dourada, capa, coroa e óculos escuros.
# Os pivôs "Armadura", "Ombreiras", "Capa", "Coroa" e "Oculos" somem na fase 2; "BarrigaBrilho" acende na 3.
# ======================================================================
func _m_clone_devorador() -> void:
	## Cópia do Devorador herói, gigante e gordo. Fase 1: parece o Devorador de verdade, vestido de campeão
	## (coroa, capa, ombreiras, cinturão, os óculos escuros dele). Fase 2: o disfarce cai (pivôs "Rev*" aparecem):
	## pele cinza-roxa de cópia, costuras, olhos vermelhos e sorrisão. Fase 3: barriga vira bocarra brilhando e rachaduras.
	humanoide({"quadril": 0.92, "coxa": 0.46, "canela": 0.46, "perna_l": 0.5, "tronco": Vector3(1.5, 1.05, 1.2), "curva": 0.0,
		"braco": 0.62, "antebraco": 0.58, "braco_l": 0.4, "mao": 0.4, "roupa": "dev_camisa", "calca": "dev_calca",
		"canela_mat": "dev_calca", "pe": "dev_tenis", "manga": "dev_camisa", "antebraco_mat": "dev_pele",
		"pele": "dev_pele", "mao_mat": "dev_pele", "braco_abre": 0.42})
	# tênis com sola laranja (igual o herói)
	for lado in ["D", "E"]:
		bx("Joelho" + lado, Vector3(0.56, 0.06, 0.8), Vector3(0, -0.46, -0.15), "dev_sola")
		bx("Joelho" + lado, Vector3(0.54, 0.14, 0.7), Vector3(0, -0.38, -0.12), "dev_tenis")
	# pança gigante: camiseta laranja por cima e a faixa vermelha com listras douradas do Devorador
	bx("Tronco", Vector3(1.9, 0.8, 1.6), Vector3(0, 0.36, -0.14), "dev_camisa")
	bx("Tronco", Vector3(1.78, 0.66, 1.92), Vector3(0, 0.36, -0.2), "dev_pança")
	bx("Tronco", Vector3(1.5, 0.48, 2.12), Vector3(0, 0.37, -0.24), "dev_pança")
	bx("Tronco", Vector3(1.1, 0.3, 2.24), Vector3(0, 0.38, -0.26), "dev_pança")
	bx("Tronco", Vector3(1.92, 0.16, 1.66), Vector3(0, 0.78, -0.14), "dev_faixa") # faixa preta em cima da pança
	for k in 3:
		bx("Tronco", Vector3(0.36 - k * 0.04, 0.05, 0.03), Vector3(0, 0.28 + k * 0.09, -1.37), "ouro")
	bx("Tronco", Vector3(0.12, 0.05, 0.03), Vector3(0, 0.82, -0.98), "dev_camisa_esc")
	bx("Quadril", Vector3(1.6, 0.4, 1.4), Vector3(0, 0.0, -0.05), "dev_calca")
	# ombros/costas gordos
	bx("Tronco", Vector3(1.6, 0.4, 1.1), Vector3(0, 0.95, 0.1), "dev_camisa")
	bx("Tronco", Vector3(1.2, 0.3, 0.6), Vector3(0, 1.0, 0.4), "dev_camisa_esc")
	# mangas curtas com barra e munhequeiras azuis
	for lado in ["D", "E"]:
		bx("Braco" + lado, Vector3(0.46, 0.1, 0.46), Vector3(0, -0.56, 0), "dev_camisa_esc")
		bx("Cotovelo" + lado, Vector3(0.4, 0.12, 0.4), Vector3(0, -0.5, 0), "dev_munhequeira")
	# cabeça quadradona do Devorador, quase sem pescoço, com papada e cabelo cacheado
	bx("Pescoco", Vector3(0.9, 0.1, 0.8), Vector3(0, 0.0, 0), "dev_pele")
	bx("Cabeca", Vector3(1.0, 0.8, 0.9), Vector3(0, 0.38, -0.08), "dev_pele")
	bx("Cabeca", Vector3(1.04, 0.16, 0.94), Vector3(0, 0.0, -0.08), "dev_pele_esc") # papada
	par("Cabeca", Vector3(0.08, 0.2, 0.16), Vector3(0.53, 0.38, 0.0), "dev_pele_esc") # orelhas
	bx("Cabeca", Vector3(1.06, 0.2, 0.98), Vector3(0, 0.86, -0.06), "dev_cabelo")
	bx("Cabeca", Vector3(1.06, 0.5, 0.3), Vector3(0, 0.6, 0.3), "dev_cabelo")
	for i in 12: # cachos
		var cx := -0.42 + (i % 6) * 0.17
		var cz := -0.42 + (i / 6) * 0.5
		bx("Cabeca", Vector3(0.18, 0.14, 0.2), Vector3(cx, 0.99 + (i % 2) * 0.03, cz), "dev_cabelo_esc" if (i + i / 6) % 2 == 0 else "dev_cabelo")
	par("Cabeca", Vector3(0.12, 0.3, 0.6), Vector3(0.5, 0.66, 0.06), "dev_cabelo")
	bx("Cabeca", Vector3(0.12, 0.08, 0.04), Vector3(0, 0.34, -0.55), "dev_pele_esc") # nariz
	# ----- disfarce (fase 1): o sorriso confiante do Devorador e a sobrancelha -----
	pv("Disfarce", "Cabeca", Vector3.ZERO)
	bx("Disfarce", Vector3(0.36, 0.05, 0.03), Vector3(0, 0.2, -0.54), "boca")
	par("Disfarce", Vector3(0.06, 0.05, 0.03), Vector3(0.2, 0.23, -0.54), "boca")
	par("Disfarce", Vector3(0.22, 0.06, 0.04), Vector3(0.24, 0.68, -0.54), "dev_cabelo_esc")
	# ----- revelado (fase 2+): a pele da cópia por cima, costuras, olhos vermelhos e sorrisão -----
	pv("Revelado", "Cabeca", Vector3.ZERO)
	bx("Revelado", Vector3(1.02, 0.72, 0.92), Vector3(0, 0.36, -0.08), "clone_pele")
	bx("Revelado", Vector3(1.06, 0.17, 0.96), Vector3(0, 0.0, -0.08), "clone_pele_esc")
	bx("Revelado", Vector3(0.04, 0.72, 0.03), Vector3(0.0, 0.38, -0.555), "clone_costura") # costura no meio da cara
	for k in 5:
		bx("Revelado", Vector3(0.14, 0.03, 0.03), Vector3(0.0, 0.1 + k * 0.14, -0.56), "clone_costura")
	bx("Revelado", Vector3(0.9, 0.04, 0.03), Vector3(0, 0.74, -0.555), "clone_costura") # costura da testa
	bx("Revelado", Vector3(0.84, 0.3, 0.03), Vector3(0, 0.17, -0.56), "boca") # sorrisão
	for i in 10:
		bx("Revelado", Vector3(0.06, 0.1, 0.03), Vector3(-0.36 + i * 0.08, 0.27, -0.575), "dente")
		bx("Revelado", Vector3(0.06, 0.08, 0.03), Vector3(-0.32 + i * 0.071, 0.06, -0.575), "dente")
	par("Revelado", Vector3(0.22, 0.13, 0.03), Vector3(0.24, 0.52, -0.57), "clone_olho")
	par("Revelado", Vector3(0.07, 0.07, 0.03), Vector3(0.24, 0.52, -0.585), "pupila")
	par("Revelado", Vector3(0.26, 0.07, 0.04), Vector3(0.24, 0.66, -0.57), "clone_costura", Vector3(0, 0, 0.35)) # sobrancelha brava
	for lado in ["D", "E"]:
		pv("Rev" + lado, "Cotovelo" + lado, Vector3.ZERO)
		bx("Rev" + lado, Vector3(0.38, 0.44, 0.38), Vector3(0, -0.22, 0), "clone_pele")
		for k in 3:
			bx("Rev" + lado, Vector3(0.39, 0.03, 0.06), Vector3(0, -0.08 - k * 0.12, -0.17), "clone_costura")
		pv("RevMao" + lado, "Mao" + lado, Vector3.ZERO)
		bx("RevMao" + lado, Vector3(0.42, 0.38, 0.42), Vector3(0, -0.18, 0), "clone_pele_esc")
		for k in 3:
			bx("RevMao" + lado, Vector3(0.08, 0.16, 0.08), Vector3(-0.13 + k * 0.13, -0.43, -0.13), "unha")
	pv("RevTronco", "Tronco", Vector3.ZERO) # camiseta rasgada e costuras na pança
	bx("RevTronco", Vector3(0.3, 0.26, 0.04), Vector3(-0.45, 0.62, -1.0), "clone_pele")
	bx("RevTronco", Vector3(0.22, 0.3, 0.04), Vector3(0.55, 0.42, -1.12), "clone_pele")
	bx("RevTronco", Vector3(0.05, 0.6, 0.03), Vector3(0.12, 0.38, -1.38), "clone_costura")
	for k in 4:
		bx("RevTronco", Vector3(0.16, 0.03, 0.03), Vector3(0.12, 0.16 + k * 0.15, -1.39), "clone_costura")
	# ----- fase 3: bocarra brilhando na barriga e rachaduras de luz -----
	pv("BarrigaBrilho", "Tronco", Vector3(0, 0.36, -1.34))
	bx("BarrigaBrilho", Vector3(1.0, 0.52, 0.04), Vector3(0, 0, 0), "fome")
	for i in 8:
		bx("BarrigaBrilho", Vector3(0.08, 0.14, 0.05), Vector3(-0.42 + i * 0.12, 0.21, -0.02), "dente")
		bx("BarrigaBrilho", Vector3(0.08, 0.12, 0.05), Vector3(-0.42 + i * 0.12, -0.21, -0.02), "dente")
	pv("Rachaduras", "Cabeca", Vector3.ZERO)
	for k in 4:
		bx("Rachaduras", Vector3(0.04, 0.22, 0.03), Vector3(-0.38 + k * 0.25, 0.5 + (k % 2) * 0.12, -0.565), "fome", Vector3(0, 0, 0.5 * (k % 2 * 2 - 1)))
	for lado in ["D", "E"]:
		pv("Rach" + lado, "Cotovelo" + lado, Vector3.ZERO)
		bx("Rach" + lado, Vector3(0.4, 0.04, 0.4), Vector3(0, -0.3, 0), "fome", Vector3(0, 0, 0.3))
		bx("Rach" + lado, Vector3(0.04, 0.3, 0.4), Vector3(0.1, -0.2, 0), "fome")
	# ----- traje de campeão (só fase 1) -----
	pv("Armadura", "Tronco", Vector3(0, 0, 0))
	bx("Armadura", Vector3(1.96, 0.18, 1.72), Vector3(0, 0.06, -0.12), "guarda_ouro") # cinturão de campeão
	bx("Armadura", Vector3(0.5, 0.34, 0.05), Vector3(0, 0.08, -0.99), "ouro")
	bx("Armadura", Vector3(0.28, 0.2, 0.05), Vector3(0, 0.08, -1.02), "guarda_vermelho")
	pv("Ombreiras", "Tronco", Vector3(0, 1.0, 0))
	par("Ombreiras", Vector3(0.66, 0.3, 0.84), Vector3(0.98, 0.06, 0.05), "guarda_ouro")
	par("Ombreiras", Vector3(0.68, 0.07, 0.86), Vector3(0.98, -0.08, 0.05), "guarda_vermelho")
	par("Ombreiras", Vector3(0.08, 0.26, 0.08), Vector3(1.08, 0.3, 0.05), "ouro")
	pv("Capa", "Tronco", Vector3(0, 1.0, 0.62))
	bx("Capa", Vector3(1.6, 1.9, 0.06), Vector3(0, -0.95, 0.04), "guarda_vermelho")
	bx("Capa", Vector3(1.62, 0.1, 0.07), Vector3(0, -1.88, 0.04), "guarda_ouro")
	pv("Coroa", "Cabeca", Vector3(0, 1.02, -0.06), Vector3(0, 0, 0.12))
	bx("Coroa", Vector3(0.84, 0.14, 0.76), Vector3(0, 0, 0), "ouro")
	for k in 5:
		bx("Coroa", Vector3(0.1, 0.22, 0.08), Vector3(-0.34 + k * 0.17, 0.16, -0.36), "ouro")
		bx("Coroa", Vector3(0.1, 0.22, 0.08), Vector3(-0.34 + k * 0.17, 0.16, 0.36), "ouro")
	bx("Coroa", Vector3(0.12, 0.12, 0.04), Vector3(0, 0.04, -0.39), "guarda_vermelho")
	# os óculos escuros do Devorador (somem na fase 2 e mostram os olhos vermelhos)
	pv("Oculos", "Cabeca", Vector3(0, 0.52, -0.56))
	par("Oculos", Vector3(0.36, 0.2, 0.04), Vector3(0.23, 0, 0), "lente")
	par("Oculos", Vector3(0.05, 0.12, 0.02), Vector3(0.14, 0.02, -0.025), "dev_reflexo", Vector3(0, 0, -0.5))
	bx("Oculos", Vector3(0.96, 0.05, 0.05), Vector3(0, 0.1, 0), "dev_armacao")
	par("Oculos", Vector3(0.04, 0.05, 0.5), Vector3(0.48, 0.08, 0.26), "dev_armacao")
	# ----- animações -----
	anims_humanoide(1.8, 0.28, 0.25)
	var pose := {"BracoD": Vector3(0.2, 0, 0.3), "BracoE": Vector3(0.2, 0, -0.3), "CotoveloD": Vector3(0.4, 0, 0), "CotoveloE": Vector3(0.4, 0, 0)}
	an("parado", 2.6, true, [[0.0, pose, {"Quadril": Vector3.ZERO}], [1.3, pose.merged({"Tronco": Vector3(-0.06, 0, 0), "Cabeca": Vector3(0.1, 0.2, 0)}), {"Quadril": Vector3(0, -0.05, 0)}],
		[2.6, pose, {"Quadril": Vector3.ZERO}]])
	var alto := {"BracoD": Vector3(2.6, 0, 0.5), "CotoveloD": Vector3(0.6, 0, 0), "BracoE": Vector3(2.6, 0, -0.5), "CotoveloE": Vector3(0.6, 0, 0), "Tronco": Vector3(0.2, 0, 0)}
	an("preparar", 0.9, true, [[0.0, alto, {"Quadril": Vector3(0, -0.06, 0)}], [0.45, alto.merged({"Tronco": Vector3(0.28, 0, 0)}, true), {"Quadril": Vector3(0, -0.1, 0)}], [0.9, alto, {"Quadril": Vector3(0, -0.06, 0)}]])
	var soco := [[0.0, alto], [0.2, {"BracoD": Vector3(0.8, 0, -0.2), "BracoE": Vector3(0.8, 0, 0.2), "CotoveloD": Vector3(0, 0, 0), "CotoveloE": Vector3(0, 0, 0), "Tronco": Vector3(-0.4, 0, 0)}, {"Quadril": Vector3(0, -0.2, 0)}], [0.6, pose]]
	an("atacar", 0.6, false, soco)
	an("soco_clone", 0.6, false, soco)
	# Barrigada Sísmica: pula e cai de barriga
	an("barrigada", 0.9, false, [[0.0, pose, {"Quadril": Vector3.ZERO}], [0.25, {"PernaD": Vector3(0.6, 0, 0), "PernaE": Vector3(0.6, 0, 0), "JoelhoD": Vector3(1.0, 0, 0), "JoelhoE": Vector3(1.0, 0, 0), "BracoD": Vector3(2.8, 0, 0.6), "BracoE": Vector3(2.8, 0, -0.6)}, {"Quadril": Vector3(0, 1.4, 0)}],
		[0.4, {"Corpo": Vector3(-1.3, 0, 0), "BracoD": Vector3(2.0, 0, 1.2), "BracoE": Vector3(2.0, 0, -1.2)}, {"Corpo": Vector3(0, 0.6, 0)}], [0.9, {"Corpo": Vector3(0, 0, 0)}, {"Corpo": Vector3(0, 0, 0)}]])
	var bracos_abertos := {"BracoD": Vector3(1.2, 0, 1.4), "BracoE": Vector3(1.2, 0, -1.4), "Cabeca": Vector3(-0.4, 0, 0), "Tronco": Vector3(0.15, 0, 0)}
	for nome in ["vortice", "fome_absoluta", "fome_evoluida", "fome_final", "desafio_campeao", "marca_rival", "digestao", "chuva_trofeus", "banquete_explosivo"]:
		an(nome, 1.0, false, [[0.0, pose], [0.3, bracos_abertos, {"Quadril": Vector3(0, -0.08, 0)}], [0.7, bracos_abertos.merged({"Tronco": Vector3(0.25, 0, 0)}, true)], [1.0, pose]])
	an("mandibula", 0.5, false, [[0.0, pose], [0.15, {"Tronco": Vector3(-0.45, 0, 0), "Cabeca": Vector3(0.5, 0, 0), "BracoD": Vector3(1.4, 0, 0.6), "BracoE": Vector3(1.4, 0, -0.6)}, {"Quadril": Vector3(0, -0.15, 0)}], [0.5, pose]])
	an("ruptura", 0.6, false, soco)
	an("finta_real", 0.6, false, soco)
	an("investida", 0.45, true, [[0.0, {"Tronco": Vector3(-0.4, 0, 0), "BracoD": Vector3(0.8, 0, 0.6), "BracoE": Vector3(0.8, 0, -0.6), "PernaD": Vector3(-0.6, 0, 0), "PernaE": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.06, 0)}],
		[0.22, {"Tronco": Vector3(-0.4, 0, 0), "BracoD": Vector3(0.8, 0, 0.6), "BracoE": Vector3(0.8, 0, -0.6), "PernaD": Vector3(0.5, 0, 0), "PernaE": Vector3(-0.6, 0, 0)}, {"Quadril": Vector3(0, 0.04, 0)}],
		[0.45, {"Tronco": Vector3(-0.4, 0, 0), "BracoD": Vector3(0.8, 0, 0.6), "BracoE": Vector3(0.8, 0, -0.6), "PernaD": Vector3(-0.6, 0, 0), "PernaE": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.06, 0)}]])
	an("roubo", 0.8, false, [[0.0, pose], [0.3, {"BracoD": Vector3(1.8, 0, 0.2), "BracoE": Vector3(1.8, 0, -0.2), "Tronco": Vector3(-0.3, 0, 0)}], [0.6, {"BracoD": Vector3(2.4, 0, -0.3), "Cabeca": Vector3(-0.3, 0, 0)}], [0.8, pose]])

# ======================================================================
# Ilha 2 · A Ilha do Rascunho · Ato 1
# ======================================================================

## Andar/correr genérico de bicho com 2 pernas curtas (pivôs PernaD/PernaE) e corpo saltitando.
func _anda_simples(corpo: String, passo: float, t: float, bob: float) -> void:
	for nome in ["andar", "correr"]:
		var k := 1.0 if nome == "andar" else 1.5
		var w := []
		for i in 5:
			var s := sin(i / 4.0 * TAU)
			var c := cos(i / 4.0 * TAU)
			w.append([t / k * i / 4.0, {"PernaD": Vector3(-s * passo * k, 0, 0), "PernaE": Vector3(s * passo * k, 0, 0), corpo: Vector3(-0.08 * k, 0, s * 0.06)},
				{corpo: Vector3(0, absf(c) * bob * k, 0)}])
		an(nome, t / k, true, w)

# ======================================================================
# Ilha 2 · A Ilha do Rascunho (v2 dos modelos: cinza desbotado + respingos de cor viva, olhos que brilham)
# ======================================================================

const ILHA2 := ["rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador", "curador"]
## Escala gravada no config.json (o "scale" dos stats do enemy.gd não mexe no modelo, só na colisão).
const ESCALA_CFG := {"curador": 1.6}

## Toda animação passa a definir todas as trilhas que alguma outra mexe (no repouso, se não mexer):
## sem isso uma pose "vaza" pra próxima (pernas da Moldura no ar depois do disfarce, moldurinha gigante...).
func _completa_trilhas() -> void:
	var todas := {}
	for nome in lib.get_animation_list():
		var a: Animation = lib.get_animation(nome)
		for i in a.get_track_count():
			todas[str(a.track_get_path(i))] = true
	for nome in lib.get_animation_list():
		var a: Animation = lib.get_animation(nome)
		var tem := {}
		for i in a.get_track_count():
			tem[str(a.track_get_path(i))] = true
		for p in todas:
			if tem.has(p):
				continue
			var np := NodePath(p)
			var no := raiz.get_node(NodePath(str(np.get_concatenated_names())))
			var prop := str(np.get_concatenated_subnames())
			var tr := a.add_track(Animation.TYPE_VALUE)
			a.track_set_path(tr, np)
			a.track_insert_key(tr, 0.0, no.get(prop))

## Olho que brilha com fundo branco, pupila e brilho (lado +X; use par() pros dois).
func _olho_grande(piv: String, pos: Vector3, w: float, h: float, mat_iris: String, espelha := true) -> void:
	var f := par if espelha else bx
	f.call(piv, Vector3(w, h, 0.02), pos, "papel")
	f.call(piv, Vector3(w * 0.55, h * 0.65, 0.02), pos + Vector3(0, -h * 0.1, -0.012), mat_iris)
	f.call(piv, Vector3(w * 0.22, h * 0.3, 0.01), pos + Vector3(-w * 0.12, -h * 0.12, -0.024), "pupila")

# ---------- Rascunho: morador apagado, feito de traços de lápis ----------
func _m_rascunho() -> void:
	humanoide({"quadril": 0.74, "coxa": 0.36, "canela": 0.36, "perna_l": 0.12, "tronco": Vector3(0.38, 0.48, 0.22), "curva": -0.15,
		"braco": 0.36, "antebraco": 0.34, "braco_l": 0.09, "mao": 0.12, "roupa": "papel_esc", "calca": "papel_esc", "canela_mat": "papel",
		"pe": "grafite", "manga": "papel", "pele": "papel", "braco_rx": 0.2, "braco_abre": 0.12, "cabeca_rx": 0.12})
	# contorno de lápis nas bordas de cada peça (desenho inacabado) + hachuras
	for y in [0.02, 0.46]:
		bx("Tronco", Vector3(0.4, 0.025, 0.24), Vector3(0, y, 0), "grafite")
	par("Tronco", Vector3(0.025, 0.48, 0.24), Vector3(0.195, 0.24, 0), "grafite")
	for i in 4:
		bx("Tronco", Vector3(0.16, 0.018, 0.02), Vector3(0.08, 0.1 + i * 0.05, -0.115), "grafite_claro", Vector3(0, 0, 0.6))
	# a única cor que sobrou nele: um respingo azul no peito, escorrendo
	bx("Tronco", Vector3(0.13, 0.11, 0.02), Vector3(-0.09, 0.32, -0.118), "tinta_azul")
	bx("Tronco", Vector3(0.04, 0.12, 0.02), Vector3(-0.11, 0.22, -0.118), "tinta_azul")
	bx("Tronco", Vector3(0.05, 0.05, 0.02), Vector3(-0.02, 0.37, -0.118), "tinta_azul")
	for lado in ["D", "E"]:
		bx("Perna" + lado, Vector3(0.135, 0.025, 0.135), Vector3(0, -0.2, 0), "grafite")
		bx("Joelho" + lado, Vector3(0.115, 0.025, 0.115), Vector3(0, -0.12, 0), "grafite")
		bx("Braco" + lado, Vector3(0.105, 0.025, 0.105), Vector3(0, -0.16, 0), "grafite")
		bx("Cotovelo" + lado, Vector3(0.095, 0.025, 0.095), Vector3(0, -0.2, 0), "grafite")
	# cabeça grande de papel com contorno grosso
	bx("Cabeca", Vector3(0.4, 0.36, 0.34), Vector3(0, 0.18, -0.02), "papel")
	bx("Cabeca", Vector3(0.42, 0.03, 0.36), Vector3(0, 0.0, -0.02), "grafite")
	par("Cabeca", Vector3(0.03, 0.36, 0.36), Vector3(0.2, 0.18, -0.02), "grafite")
	bx("Cabeca", Vector3(0.16, 0.3, 0.02), Vector3(-0.1, 0.18, -0.19), "papel_esc") # lado meio apagado
	# olho direito: tinta azul que brilha; olho esquerdo: só um círculo rabiscado
	bx("Cabeca", Vector3(0.12, 0.12, 0.02), Vector3(0.09, 0.2, -0.195), "papel")
	bx("Cabeca", Vector3(0.07, 0.08, 0.02), Vector3(0.09, 0.19, -0.205), "tinta_brilho")
	bx("Cabeca", Vector3(0.03, 0.04, 0.01), Vector3(0.08, 0.18, -0.217), "pupila")
	for i in 4:
		var a := i * PI / 2.0
		bx("Cabeca", Vector3(0.1 if i % 2 == 0 else 0.02, 0.02 if i % 2 == 0 else 0.1, 0.02), Vector3(-0.09 + sin(a) * 0.045, 0.2 + cos(a) * 0.045, -0.205), "grafite")
	bx("Cabeca", Vector3(0.03, 0.03, 0.01), Vector3(-0.09, 0.2, -0.212), "grafite")
	# boca em zigue-zague
	for i in 4:
		bx("Cabeca", Vector3(0.06, 0.02, 0.02), Vector3(-0.08 + i * 0.05, 0.07 + (i % 2) * 0.02, -0.2), "grafite", Vector3(0, 0, 0.5 if i % 2 == 0 else -0.5))
	# cabelo de rabisco (silhueta espetada vista de cima)
	for i in 6:
		var x := -0.16 + i * 0.065
		bx("Cabeca", Vector3(0.05, 0.16 + (i % 3) * 0.05, 0.05), Vector3(x, 0.42, -0.04 + (i % 2) * 0.1), "grafite", Vector3((i % 2) * 0.4 - 0.2, 0, -x * 2.2))
	# o lápis que desenhou ele, enfiado na cabeça
	bx("Cabeca", Vector3(0.06, 0.34, 0.06), Vector3(0.14, 0.46, 0.06), "lapis_amarelo", Vector3(0.3, 0, -0.45))
	bx("Cabeca", Vector3(0.065, 0.07, 0.065), Vector3(0.22, 0.62, 0.11), "borracha_rosa", Vector3(0.3, 0, -0.45))
	# mão direita segura um toco de lápis como punhal
	pv("Lapis", "MaoD", Vector3(0, -0.1, -0.03), Vector3(-1.3, 0, 0))
	bx("Lapis", Vector3(0.05, 0.28, 0.05), Vector3(0, -0.08, 0), "lapis_amarelo")
	bx("Lapis", Vector3(0.04, 0.06, 0.04), Vector3(0, -0.25, 0), "madeira_lapis")
	bx("Lapis", Vector3(0.02, 0.04, 0.02), Vector3(0, -0.3, 0), "grafite")
	anims_humanoide(0.9, 0.42, 0.35)
	# preparar: inclina pra trás, torce e ergue o lápis bem alto
	an("preparar", 0.4, true, [[0.0, {"BracoD": Vector3(2.7, 0, 0.25), "CotoveloD": Vector3(0.5, 0, 0), "BracoE": Vector3(0.6, 0, -0.3), "Tronco": Vector3(0.25, 0.4, 0), "JoelhoD": Vector3(0.4, 0, 0), "JoelhoE": Vector3(0.4, 0, 0), "PernaD": Vector3(0.2, 0, 0), "PernaE": Vector3(0.2, 0, 0)}, {"Quadril": Vector3(0, -0.06, 0)}],
		[0.2, {"BracoD": Vector3(2.95, 0, 0.3), "CotoveloD": Vector3(0.6, 0, 0), "BracoE": Vector3(0.7, 0, -0.35), "Tronco": Vector3(0.32, 0.48, 0), "JoelhoD": Vector3(0.45, 0, 0), "JoelhoE": Vector3(0.45, 0, 0), "PernaD": Vector3(0.22, 0, 0), "PernaE": Vector3(0.22, 0, 0)}, {"Quadril": Vector3(0, -0.07, 0)}],
		[0.4, {"BracoD": Vector3(2.7, 0, 0.25), "CotoveloD": Vector3(0.5, 0, 0), "BracoE": Vector3(0.6, 0, -0.3), "Tronco": Vector3(0.25, 0.4, 0), "JoelhoD": Vector3(0.4, 0, 0), "JoelhoE": Vector3(0.4, 0, 0), "PernaD": Vector3(0.2, 0, 0), "PernaE": Vector3(0.2, 0, 0)}, {"Quadril": Vector3(0, -0.06, 0)}]])
	an("atacar", 0.35, false, [[0.0, {"BracoD": Vector3(2.95, 0, 0.3), "Tronco": Vector3(0.32, 0.48, 0)}, {"Quadril": Vector3(0, -0.07, 0)}],
		[0.1, {"BracoD": Vector3(0.5, 0, -0.2), "CotoveloD": Vector3(0.1, 0, 0), "Tronco": Vector3(-0.45, -0.4, 0), "PernaD": Vector3(0.5, 0, 0), "PernaE": Vector3(-0.4, 0, 0)}, {"Quadril": Vector3(0, -0.1, -0.12)}],
		[0.35, {}, {}]])
	# apagado: torce, achata e some num risco
	an("morrer", 0.6, false, [[0.0, {}, {}], [0.3, {"Corpo": Vector3(0, 1.2, 0), "BracoD": Vector3(0, 0, 1.2), "BracoE": Vector3(0, 0, -1.2)}, {"Corpo": Vector3(0, 0.1, 0)}],
		[0.6, {"Corpo": Vector3(-1.5, 2.4, 0)}, {"Corpo": Vector3(0, -0.2, 0)}]])
	an_scale("morrer", "Corpo", [[0.0, Vector3.ONE], [0.3, Vector3(1.1, 0.9, 0.3)], [0.6, Vector3(0.6, 0.2, 0.1)]])

# ---------- Borracha Rolante: borracha escolar gigante, ponta rosa, cinta de papel, ponta azul ----------
func _m_borracha() -> void:
	pv("Roda", "Corpo", Vector3(0, 0.56, 0))
	# blocos com quinas gastas (chanfro) — rosa na frente, azul atrás
	bx("Roda", Vector3(0.95, 0.62, 0.36), Vector3(0, 0, -0.12), "borracha_rosa")
	bx("Roda", Vector3(0.87, 0.72, 0.32), Vector3(0, 0, -0.12), "borracha_rosa")
	bx("Roda", Vector3(0.87, 0.62, 0.42), Vector3(0, 0, -0.1), "borracha_rosa")
	bx("Roda", Vector3(0.95, 0.62, 0.3), Vector3(0, 0, 0.33), "borracha_azul")
	bx("Roda", Vector3(0.87, 0.72, 0.26), Vector3(0, 0, 0.33), "borracha_azul")
	bx("Roda", Vector3(0.87, 0.62, 0.36), Vector3(0, 0, 0.34), "borracha_azul")
	# cinta de papel no meio, com listras impressas
	bx("Roda", Vector3(0.99, 0.76, 0.26), Vector3(0, 0, 0.1), "papel")
	bx("Roda", Vector3(1.0, 0.77, 0.04), Vector3(0, 0, 0.02), "tinta_vermelha")
	bx("Roda", Vector3(1.0, 0.77, 0.03), Vector3(0, 0, 0.18), "borracha_azul")
	bx("Roda", Vector3(0.5, 0.06, 0.12), Vector3(0, 0.385, 0.1), "grafite") # letreiro (vista de cima)
	bx("Roda", Vector3(0.3, 0.06, 0.06), Vector3(0.0, 0.385, 0.08), "tinta_amarela")
	# sujeira de grafite onde ela apagou (em cima e na cara)
	bx("Roda", Vector3(0.38, 0.02, 0.2), Vector3(-0.15, 0.362, -0.16), "grafite_claro", Vector3(0, 0.4, 0))
	bx("Roda", Vector3(0.22, 0.02, 0.12), Vector3(0.22, 0.362, -0.2), "grafite_claro", Vector3(0, -0.3, 0))
	bx("Roda", Vector3(0.12, 0.05, 0.02), Vector3(-0.34, -0.2, -0.326), "grafite_claro")
	# cara brava grande
	_olho_grande("Roda", Vector3(0.2, 0.12, -0.33), 0.2, 0.16, "olho_vermelho")
	par("Roda", Vector3(0.26, 0.06, 0.04), Vector3(0.2, 0.26, -0.335), "grafite", Vector3(0, 0, -0.35))
	bx("Roda", Vector3(0.42, 0.12, 0.03), Vector3(0, -0.14, -0.33), "boca")
	for i in 5:
		bx("Roda", Vector3(0.06, 0.05, 0.02), Vector3(-0.16 + i * 0.08, -0.1, -0.345), "dente")
		bx("Roda", Vector3(0.05, 0.04, 0.02), Vector3(-0.14 + i * 0.07, -0.18, -0.345), "dente")
	# farelos de borracha caindo atrás
	for i in 4:
		bx("Roda", Vector3(0.08, 0.06, 0.08), Vector3(-0.33 + i * 0.22, -0.36, 0.52 + (i % 2) * 0.08), "borracha_azul" if i % 2 else "borracha_rosa")
	# bracinhos e perninhas de grafite (mãos de luva)
	for s in [1, -1]:
		var lado := "D" if s > 0 else "E"
		pv("Perna" + lado, "Corpo", Vector3(s * 0.28, 0.22, 0))
		bx("Perna" + lado, Vector3(0.09, 0.22, 0.09), Vector3(0, -0.1, 0), "grafite")
		bx("Perna" + lado, Vector3(0.16, 0.07, 0.2), Vector3(0, -0.2, -0.03), "grafite")
		pv("Braco" + lado, "Roda", Vector3(s * 0.5, 0.02, -0.08), Vector3(0, 0, s * 0.25))
		bx("Braco" + lado, Vector3(0.08, 0.26, 0.08), Vector3(0, -0.12, 0), "grafite")
		bx("Braco" + lado, Vector3(0.14, 0.13, 0.13), Vector3(0, -0.28, 0), "papel")
		bx("Braco" + lado, Vector3(0.15, 0.03, 0.14), Vector3(0, -0.22, 0), "grafite")
	an("parado", 1.6, true, [[0.0, {"BracoD": Vector3(0, 0, 0), "BracoE": Vector3(0, 0, 0)}, {"Roda": Vector3.ZERO}],
		[0.8, {"BracoD": Vector3(0.2, 0, 0.1), "BracoE": Vector3(0.2, 0, -0.1), "Roda": Vector3(0.04, 0, 0)}, {"Roda": Vector3(0, -0.03, 0)}],
		[1.6, {"BracoD": Vector3(0, 0, 0), "BracoE": Vector3(0, 0, 0)}, {"Roda": Vector3.ZERO}]])
	_anda_simples("Roda", 0.6, 0.5, 0.05)
	# rolar_prep: recua inclinando pra trás, achata e esfrega os pés (antecipação clara)
	an("rolar_prep", 0.5, true, [[0.0, {"Roda": Vector3(0.4, 0, 0), "BracoD": Vector3(-1.2, 0, 0.6), "BracoE": Vector3(-1.2, 0, -0.6), "PernaD": Vector3(-0.5, 0, 0), "PernaE": Vector3(0.5, 0, 0)}, {"Roda": Vector3(0, -0.1, 0.15)}],
		[0.25, {"Roda": Vector3(0.5, 0, 0), "BracoD": Vector3(-1.4, 0, 0.7), "BracoE": Vector3(-1.4, 0, -0.7), "PernaD": Vector3(0.5, 0, 0), "PernaE": Vector3(-0.5, 0, 0)}, {"Roda": Vector3(0, -0.13, 0.2)}],
		[0.5, {"Roda": Vector3(0.4, 0, 0), "BracoD": Vector3(-1.2, 0, 0.6), "BracoE": Vector3(-1.2, 0, -0.6), "PernaD": Vector3(-0.5, 0, 0), "PernaE": Vector3(0.5, 0, 0)}, {"Roda": Vector3(0, -0.1, 0.15)}]])
	an_scale("rolar_prep", "Roda", [[0.0, Vector3(1.06, 0.9, 1.0)], [0.25, Vector3(1.1, 0.84, 1.0)], [0.5, Vector3(1.06, 0.9, 1.0)]])
	var r := []
	for i in 9:
		r.append([0.6 * i / 8.0, {"Roda": Vector3(-TAU * i / 8.0, 0, 0), "BracoD": Vector3(0, 0, 1.4), "BracoE": Vector3(0, 0, -1.4), "PernaD": Vector3(1.4, 0, 0), "PernaE": Vector3(1.4, 0, 0)}])
	an("rolar", 0.6, true, r)
	an("preparar", 0.5, true, [[0.0, {"BracoD": Vector3(2.6, 0, 0), "BracoE": Vector3(2.6, 0, 0), "Roda": Vector3(0.3, 0, 0)}, {"Roda": Vector3(0, -0.04, 0.06)}],
		[0.25, {"BracoD": Vector3(2.9, 0, 0), "BracoE": Vector3(2.9, 0, 0), "Roda": Vector3(0.38, 0, 0)}, {"Roda": Vector3(0, -0.06, 0.08)}],
		[0.5, {"BracoD": Vector3(2.6, 0, 0), "BracoE": Vector3(2.6, 0, 0), "Roda": Vector3(0.3, 0, 0)}, {"Roda": Vector3(0, -0.04, 0.06)}]])
	an("atacar", 0.4, false, [[0.0, {"Roda": Vector3(0.38, 0, 0), "BracoD": Vector3(2.9, 0, 0), "BracoE": Vector3(2.9, 0, 0)}], [0.12, {"Roda": Vector3(-0.7, 0, 0), "BracoD": Vector3(1.2, 0, 0), "BracoE": Vector3(1.2, 0, 0)}, {"Roda": Vector3(0, -0.12, -0.3)}], [0.4, {}]])
	an("dano", 0.25, false, [[0.0, {}], [0.08, {"Roda": Vector3(0.3, 0, 0.15)}], [0.25, {}]])
	an("morrer", 0.7, false, [[0.0, {}, {}], [0.3, {"Roda": Vector3(0.4, 0, 0.8)}, {"Roda": Vector3(0, -0.1, 0)}], [0.7, {"Roda": Vector3(0.0, 0, 1.57)}, {"Roda": Vector3(0.2, -0.2, 0)}]])

# ---------- Pincel Seco: pincel enorme de cerdas abertas e ressecadas, com crosta de tinta ----------
func _m_pincel_seco() -> void:
	pv("Cabo", "Corpo", Vector3(0, 0.5, 0))
	bx("Cabo", Vector3(0.28, 0.72, 0.24), Vector3(0, 0.26, 0), "cabo_vermelho")
	bx("Cabo", Vector3(0.24, 0.16, 0.2), Vector3(0, -0.16, 0), "madeira_esc")
	# tinta do cabo descascada (cinza) e um pingo amarelo
	bx("Cabo", Vector3(0.12, 0.14, 0.02), Vector3(-0.08, 0.1, -0.125), "papel_esc")
	bx("Cabo", Vector3(0.02, 0.2, 0.1), Vector3(0.145, 0.2, 0.04), "papel_esc")
	bx("Cabo", Vector3(0.06, 0.06, 0.02), Vector3(0.08, 0.08, -0.125), "tinta_amarela")
	# virola larga de metal amassada
	bx("Cabo", Vector3(0.4, 0.24, 0.32), Vector3(0, 0.68, 0), "virola")
	for y in [0.6, 0.68, 0.76]:
		bx("Cabo", Vector3(0.42, 0.025, 0.34), Vector3(0, y, 0), "aco_esc")
	# cara no cabo: olhos grandes amarelos, sobrancelhas bravas, boca de dentes
	_olho_grande("Cabo", Vector3(0.065, 0.4, -0.125), 0.1, 0.11, "olho")
	par("Cabo", Vector3(0.11, 0.03, 0.03), Vector3(0.07, 0.48, -0.13), "madeira_esc", Vector3(0, 0, -0.35))
	bx("Cabo", Vector3(0.16, 0.06, 0.02), Vector3(0, 0.27, -0.125), "boca")
	for i in 3:
		bx("Cabo", Vector3(0.035, 0.03, 0.02), Vector3(-0.05 + i * 0.05, 0.29, -0.135), "dente")
	# cerdas: leque aberto (silhueta larga de cima), cinzas e duras, pontas com crosta de cor
	pv("Cerdas", "Cabo", Vector3(0, 0.8, 0))
	var pontas := ["tinta_vermelha", "", "tinta_amarela", "", "", "tinta_azul"]
	for i in 6:
		for j in 3:
			var h := 0.38 + 0.07 * ((i * 2 + j) % 3)
			var ang := (i - 2.5) * 0.16
			var x := -0.2 + i * 0.08
			var z := -0.1 + j * 0.1
			bx("Cerdas", Vector3(0.075, h, 0.085), Vector3(x + sin(ang) * h * 0.5, cos(ang) * h * 0.5, z + (j - 1) * 0.04), "cerdas" if (i + j) % 2 == 0 else "cerdas_tinta", Vector3((j - 1) * -0.18, 0, -ang))
			var cor: String = pontas[(i + j * 2) % 6]
			if cor != "" and j != 1:
				bx("Cerdas", Vector3(0.085, 0.08, 0.095), Vector3(x + sin(ang) * h, cos(ang) * h - 0.02, z + (j - 1) * 0.08), cor, Vector3((j - 1) * -0.18, 0, -ang))
	# fios soltos espetados
	bx("Cerdas", Vector3(0.025, 0.3, 0.025), Vector3(0.3, 0.3, -0.05), "cerdas", Vector3(0, 0, -0.9))
	bx("Cerdas", Vector3(0.025, 0.28, 0.025), Vector3(-0.3, 0.32, 0.08), "cerdas", Vector3(0.2, 0, 0.85))
	# perninhas e braços finos de arame
	for s in [1, -1]:
		var lado := "D" if s > 0 else "E"
		pv("Perna" + lado, "Corpo", Vector3(s * 0.08, 0.42, 0))
		bx("Perna" + lado, Vector3(0.06, 0.4, 0.06), Vector3(0, -0.2, 0), "aco_esc")
		bx("Perna" + lado, Vector3(0.13, 0.06, 0.18), Vector3(0, -0.4, -0.03), "madeira_esc")
		pv("Braco" + lado, "Cabo", Vector3(s * 0.15, 0.4, 0))
		bx("Braco" + lado, Vector3(0.05, 0.36, 0.05), Vector3(0, -0.16, 0), "aco_esc", Vector3(0, 0, s * 0.2))
		bx("Braco" + lado, Vector3(0.1, 0.1, 0.1), Vector3(s * 0.03, -0.34, 0), "madeira_esc")
	an("parado", 1.8, true, [[0.0, {"Cerdas": Vector3(0, 0, 0)}], [0.9, {"Cerdas": Vector3(0.08, 0, 0.1), "Cabo": Vector3(0.03, 0, -0.03)}], [1.8, {"Cerdas": Vector3(0, 0, 0)}]])
	_anda_simples("Cabo", 0.55, 0.55, 0.06)
	# preparar: tomba pra trás e torce, cerdas lá atrás (vai varrer pra frente)
	an("preparar", 0.45, true, [[0.0, {"Cabo": Vector3(0.45, 0.6, 0), "Cerdas": Vector3(0.3, 0, 0), "BracoD": Vector3(1.0, 0, 0.4), "BracoE": Vector3(1.0, 0, -0.4)}, {"Cabo": Vector3(0, -0.05, 0)}],
		[0.22, {"Cabo": Vector3(0.55, 0.75, 0), "Cerdas": Vector3(0.4, 0, 0), "BracoD": Vector3(1.2, 0, 0.5), "BracoE": Vector3(1.2, 0, -0.5)}, {"Cabo": Vector3(0, -0.07, 0)}],
		[0.45, {"Cabo": Vector3(0.45, 0.6, 0), "Cerdas": Vector3(0.3, 0, 0), "BracoD": Vector3(1.0, 0, 0.4), "BracoE": Vector3(1.0, 0, -0.4)}, {"Cabo": Vector3(0, -0.05, 0)}]])
	# atacar: varre em arco pra frente com o corpo todo
	an("atacar", 0.45, false, [[0.0, {"Cabo": Vector3(0.55, 0.75, 0), "Cerdas": Vector3(0.4, 0, 0)}], [0.13, {"Cabo": Vector3(-1.1, -0.4, 0), "Cerdas": Vector3(-0.4, 0, 0)}, {"Cabo": Vector3(0, -0.08, -0.1)}],
		[0.28, {"Cabo": Vector3(-0.9, -0.95, 0), "Cerdas": Vector3(-0.3, 0, 0.2)}, {"Cabo": Vector3(0, -0.08, -0.1)}], [0.45, {}]])
	an("dano", 0.25, false, [[0.0, {}], [0.08, {"Cabo": Vector3(0.35, 0, 0.15), "Cerdas": Vector3(0.4, 0, 0)}], [0.25, {}]])
	an("morrer", 0.7, false, [[0.0, {}, {}], [0.35, {"Cabo": Vector3(0.4, 0, 0.3)}], [0.7, {"Cabo": Vector3(1.57, 0, 0.2), "Cerdas": Vector3(0.3, 0, 0)}, {"Cabo": Vector3(0, -0.35, 0)}]])

# ---------- Moldura Vazia: moldura dourada com a tela preta, finge ser um quadro ----------
func _m_moldura() -> void:
	pv("Quadro", "Corpo", Vector3(0, 0.95, 0))
	# moldura (1,1 × 1,3 m) com bisel interno e cantos trabalhados
	bx("Quadro", Vector3(1.1, 0.14, 0.14), Vector3(0, 0.62, 0), "moldura_ouro")
	bx("Quadro", Vector3(1.1, 0.14, 0.14), Vector3(0, -0.62, 0), "moldura_ouro")
	par("Quadro", Vector3(0.14, 1.38, 0.14), Vector3(0.48, 0, 0), "moldura_ouro")
	bx("Quadro", Vector3(0.86, 0.04, 0.08), Vector3(0, 0.535, -0.04), "moldura_ouro_esc")
	bx("Quadro", Vector3(0.86, 0.04, 0.08), Vector3(0, -0.535, -0.04), "moldura_ouro_esc")
	par("Quadro", Vector3(0.04, 1.1, 0.08), Vector3(0.395, 0, -0.04), "moldura_ouro_esc")
	for p in [Vector3(0.48, 0.62, -0.02), Vector3(-0.48, 0.62, -0.02), Vector3(0.48, -0.62, -0.02), Vector3(-0.48, -0.62, -0.02)]:
		bx("Quadro", Vector3(0.22, 0.22, 0.12), p, "moldura_ouro_esc")
		bx("Quadro", Vector3(0.08, 0.08, 0.04), p + Vector3(0, 0, -0.07), "tinta_vermelha")
	# brasão em cima (silhueta de cima) com pedra azul
	bx("Quadro", Vector3(0.36, 0.14, 0.18), Vector3(0, 0.74, -0.01), "moldura_ouro_esc")
	bx("Quadro", Vector3(0.2, 0.1, 0.2), Vector3(0, 0.83, -0.01), "moldura_ouro")
	bx("Quadro", Vector3(0.08, 0.08, 0.04), Vector3(0, 0.76, -0.11), "tinta_azul")
	bx("Quadro", Vector3(0.82, 1.1, 0.04), Vector3(0, 0, 0.03), "tela_sombra")
	# olhos (fecham no disfarce) e boca com língua de tinta rosa
	pv("Olhos", "Quadro", Vector3(0, 0.22, 0))
	par("Olhos", Vector3(0.17, 0.11, 0.02), Vector3(0.17, 0.0, 0.0), "olho_ouro2")
	par("Olhos", Vector3(0.05, 0.11, 0.01), Vector3(0.16, 0.0, -0.012), "pupila")
	par("Olhos", Vector3(0.2, 0.035, 0.02), Vector3(0.17, 0.09, -0.005), "moldura_ouro_esc", Vector3(0, 0, -0.3))
	pv("Boca", "Quadro", Vector3(0, -0.18, 0))
	bx("Boca", Vector3(0.56, 0.1, 0.02), Vector3(0, 0, 0.0), "boca")
	for i in 8:
		bx("Boca", Vector3(0.05, 0.09, 0.02), Vector3(-0.245 + i * 0.07, 0.06 * (1 if i % 2 == 0 else -1), -0.01), "dente")
	bx("Boca", Vector3(0.14, 0.05, 0.03), Vector3(0.08, -0.06, -0.012), "tinta_rosa")
	bx("Boca", Vector3(0.05, 0.12, 0.03), Vector3(0.11, -0.13, -0.012), "tinta_rosa")
	# plaquinha "SEM TÍTULO"
	bx("Quadro", Vector3(0.3, 0.07, 0.02), Vector3(0, -0.74, -0.07), "ouro")
	# braços que saem das laterais e perninhas de cavalete
	for s in [1, -1]:
		var lado := "D" if s > 0 else "E"
		pv("Braco" + lado, "Quadro", Vector3(s * 0.56, 0.1, 0))
		bx("Braco" + lado, Vector3(0.08, 0.42, 0.08), Vector3(0, -0.18, 0), "moldura_ouro_esc")
		bx("Braco" + lado, Vector3(0.12, 0.08, 0.12), Vector3(0, -0.4, -0.02), "tela_sombra")
		for f in 3:
			bx("Braco" + lado, Vector3(0.03, 0.12, 0.03), Vector3(-0.04 + f * 0.04, -0.48, -0.04), "dente", Vector3(0.3, 0, 0))
		pv("Perna" + lado, "Corpo", Vector3(s * 0.3, 0.3, 0.05))
		bx("Perna" + lado, Vector3(0.07, 0.36, 0.07), Vector3(0, -0.14, 0), "madeira", Vector3(0, 0, s * 0.15))
		bx("Perna" + lado, Vector3(0.1, 0.05, 0.14), Vector3(s * 0.03, -0.3, -0.02), "madeira_esc")
	# disfarce: pendurada reta, braços e pernas dobrados atrás da tela, olhos quase fechados
	var esconde := {"BracoD": Vector3(-0.3, 0, 0.12), "BracoE": Vector3(0.3, 0, 0.12), "PernaD": Vector3(-0.1, 0.75, 0.2), "PernaE": Vector3(0.1, 0.75, 0.2), "Quadro": Vector3(0, 0.35, 0.25), "Boca": Vector3(0, 0, 0.04)}
	an("disfarce", 2.0, true, [[0.0, {"BracoD": Vector3(0, 0, -1.5), "BracoE": Vector3(0, 0, 1.5), "PernaD": Vector3(-1.57, 0, 0), "PernaE": Vector3(-1.57, 0, 0)}, esconde],
		[1.0, {"BracoD": Vector3(0, 0, -1.5), "BracoE": Vector3(0, 0, 1.5), "PernaD": Vector3(-1.57, 0, 0), "PernaE": Vector3(-1.57, 0, 0), "Quadro": Vector3(0, 0, 0.02)}, esconde],
		[2.0, {"BracoD": Vector3(0, 0, -1.5), "BracoE": Vector3(0, 0, 1.5), "PernaD": Vector3(-1.57, 0, 0), "PernaE": Vector3(-1.57, 0, 0)}, esconde]])
	an_scale("disfarce", "Olhos", [[0.0, Vector3(1, 0.15, 1)], [1.6, Vector3(1, 0.15, 1)], [1.75, Vector3(1, 0.7, 1)], [2.0, Vector3(1, 0.15, 1)]])
	an("surgir", 0.45, false, [[0.0, {"PernaD": Vector3(-1.57, 0, 0), "PernaE": Vector3(-1.57, 0, 0)}, esconde],
		[0.2, {"BracoD": Vector3(0, 0, 0.9), "BracoE": Vector3(0, 0, -0.9), "Quadro": Vector3(0.2, 0, 0)}, {"Quadro": Vector3(0, 0.2, 0.0), "Boca": Vector3(0, -0.08, 0)}], [0.45, {}, {}]])
	an_scale("surgir", "Olhos", [[0.0, Vector3(1, 0.15, 1)], [0.15, Vector3(1.2, 1.5, 1)], [0.45, Vector3.ONE]])
	an("parado", 1.4, true, [[0.0, {"Quadro": Vector3(0, 0, 0)}, {"Boca": Vector3.ZERO}], [0.7, {"Quadro": Vector3(0.04, 0, 0.04)}, {"Boca": Vector3(0, -0.03, 0)}], [1.4, {"Quadro": Vector3(0, 0, 0)}, {"Boca": Vector3.ZERO}]])
	_anda_simples("Quadro", 0.5, 0.55, 0.06)
	an("preparar", 0.45, true, [[0.0, {"BracoD": Vector3(2.6, 0, -0.3), "BracoE": Vector3(2.6, 0, 0.3), "Quadro": Vector3(0.25, 0, 0)}, {"Boca": Vector3(0, -0.08, 0)}],
		[0.22, {"BracoD": Vector3(2.85, 0, -0.4), "BracoE": Vector3(2.85, 0, 0.4), "Quadro": Vector3(0.32, 0, 0)}, {"Boca": Vector3(0, -0.11, 0)}],
		[0.45, {"BracoD": Vector3(2.6, 0, -0.3), "BracoE": Vector3(2.6, 0, 0.3), "Quadro": Vector3(0.25, 0, 0)}, {"Boca": Vector3(0, -0.08, 0)}]])
	an("atacar", 0.4, false, [[0.0, {"BracoD": Vector3(2.85, 0, -0.4), "BracoE": Vector3(2.85, 0, 0.4), "Quadro": Vector3(0.32, 0, 0)}], [0.14, {"BracoD": Vector3(1.0, 0, 0.6), "BracoE": Vector3(1.0, 0, -0.6), "Quadro": Vector3(-0.45, 0, 0)}, {"Quadro": Vector3(0, -0.1, -0.2)}], [0.4, {}]])
	# emoldurar: agacha inclinada pra trás, braços abertos, bocão escancarado... e cai por cima do herói
	var ep := {"Quadro": Vector3(0.4, 0, 0), "BracoD": Vector3(0.4, 0, 1.3), "BracoE": Vector3(0.4, 0, -1.3), "PernaD": Vector3(0.4, 0, 0), "PernaE": Vector3(0.4, 0, 0)}
	var ep2 := {"Quadro": Vector3(0.5, 0, 0), "BracoD": Vector3(0.5, 0, 1.5), "BracoE": Vector3(0.5, 0, -1.5), "PernaD": Vector3(0.45, 0, 0), "PernaE": Vector3(0.45, 0, 0)}
	an("emoldurar_prep", 0.6, true, [[0.0, ep, {"Quadro": Vector3(0, -0.14, 0.05), "Boca": Vector3(0, -0.12, 0)}], [0.3, ep2, {"Quadro": Vector3(0, -0.18, 0.07), "Boca": Vector3(0, -0.16, 0)}], [0.6, ep, {"Quadro": Vector3(0, -0.14, 0.05), "Boca": Vector3(0, -0.12, 0)}]])
	an("emoldurar", 0.45, false, [[0.0, ep2, {"Quadro": Vector3(0, -0.18, 0.07)}], [0.1, {"Quadro": Vector3(-0.5, 0, 0)}, {"Quadro": Vector3(0, 0.35, -0.3)}], [0.22, {"Quadro": Vector3(-1.45, 0, 0), "BracoD": Vector3(0, 0, -0.6), "BracoE": Vector3(0, 0, 0.6)}, {"Quadro": Vector3(0, -0.4, -0.7)}], [0.45, {}]])
	an("dano", 0.25, false, [[0.0, {}], [0.08, {"Quadro": Vector3(0.35, 0, 0.2)}], [0.25, {}]])
	an("morrer", 0.7, false, [[0.0, {}, {}], [0.3, {"Quadro": Vector3(0.6, 0, 0.3)}, {}], [0.7, {"Quadro": Vector3(1.57, 0, 0.1)}, {"Quadro": Vector3(0, -0.75, 0.3)}]])

# ---------- Respingo: gota de tinta viva (azul com veios rosa e amarelo), brilhante ----------
func _m_respingo() -> void:
	pv("Gota", "Corpo", Vector3(0, 0.3, 0))
	# corpo arredondado em camadas + ponta de gota curvada
	bx("Gota", Vector3(0.84, 0.34, 0.66), Vector3(0, 0.02, 0), "tinta_azul")
	bx("Gota", Vector3(0.66, 0.34, 0.84), Vector3(0, 0.02, 0), "tinta_azul")
	bx("Gota", Vector3(0.74, 0.22, 0.74), Vector3(0, 0.2, 0), "tinta_azul")
	bx("Gota", Vector3(0.56, 0.18, 0.56), Vector3(0, 0.36, 0), "tinta_azul")
	bx("Gota", Vector3(0.38, 0.16, 0.38), Vector3(0.02, 0.5, 0.02), "tinta_azul")
	bx("Gota", Vector3(0.22, 0.16, 0.22), Vector3(0.05, 0.63, 0.05), "tinta_azul")
	bx("Gota", Vector3(0.12, 0.14, 0.12), Vector3(0.11, 0.75, 0.1), "tinta_azul", Vector3(0, 0, -0.4))
	# brilho molhado
	bx("Gota", Vector3(0.1, 0.18, 0.03), Vector3(-0.26, 0.26, -0.375), "tinta_brilho")
	bx("Gota", Vector3(0.06, 0.06, 0.03), Vector3(-0.26, 0.4, -0.29), "tinta_brilho")
	bx("Gota", Vector3(0.08, 0.04, 0.08), Vector3(-0.12, 0.585, -0.1), "tinta_brilho")
	# veios de outras cores misturando
	bx("Gota", Vector3(0.86, 0.06, 0.2), Vector3(0, 0.12, 0.2), "tinta_rosa", Vector3(0, 0.3, 0))
	bx("Gota", Vector3(0.58, 0.05, 0.16), Vector3(0.05, 0.3, -0.1), "tinta_amarela", Vector3(0, -0.4, 0))
	bx("Gota", Vector3(0.2, 0.14, 0.04), Vector3(0.3, -0.06, -0.33), "tinta_rosa")
	# poça na base
	bx("Gota", Vector3(1.0, 0.06, 0.9), Vector3(0, -0.15, 0), "tinta_azul")
	bx("Gota", Vector3(0.3, 0.05, 0.2), Vector3(0.48, -0.16, 0.25), "tinta_azul")
	# olhões e boca aberta com língua
	par("Gota", Vector3(0.21, 0.24, 0.03), Vector3(0.15, 0.27, -0.38), "papel")
	par("Gota", Vector3(0.11, 0.15, 0.02), Vector3(0.13, 0.25, -0.398), "pupila")
	par("Gota", Vector3(0.04, 0.04, 0.01), Vector3(0.11, 0.29, -0.41), "papel")
	par("Gota", Vector3(0.22, 0.04, 0.03), Vector3(0.15, 0.42, -0.33), "tinta_azul", Vector3(0, 0, -0.25))
	bx("Gota", Vector3(0.26, 0.1, 0.03), Vector3(0, 0.06, -0.375), "boca")
	bx("Gota", Vector3(0.12, 0.05, 0.03), Vector3(0.03, 0.03, -0.38), "tinta_rosa")
	# respingos orbitando
	pv("Pingos", "Gota", Vector3(0, 0.1, 0))
	for i in 5:
		var a := i * TAU / 5.0
		bx("Pingos", Vector3(0.1, 0.1, 0.1), Vector3(cos(a) * 0.6, 0.15 + (i % 2) * 0.18, sin(a) * 0.55), ["tinta_rosa", "tinta_amarela", "tinta_verde", "tinta_vermelha", "tinta_azul"][i])
	an("parado", 1.2, true, [[0.0, {"Pingos": Vector3(0, 0, 0)}, {"Gota": Vector3.ZERO}], [0.6, {"Pingos": Vector3(0, PI, 0)}, {"Gota": Vector3(0, -0.03, 0)}], [1.2, {"Pingos": Vector3(0, TAU, 0)}, {"Gota": Vector3.ZERO}]])
	an_scale("parado", "Gota", [[0.0, Vector3.ONE], [0.6, Vector3(1.08, 0.9, 1.08)], [1.2, Vector3.ONE]])
	for nome in ["andar", "correr"]:
		var t := 0.5 if nome == "andar" else 0.34
		an(nome, t, true, [[0.0, {"Pingos": Vector3(0, 0, 0)}, {"Gota": Vector3.ZERO}], [t / 2, {"Pingos": Vector3(0, PI, 0), "Gota": Vector3(-0.15, 0, 0)}, {"Gota": Vector3(0, 0.22, 0)}], [t, {"Pingos": Vector3(0, TAU, 0)}, {"Gota": Vector3.ZERO}]])
		an_scale(nome, "Gota", [[0.0, Vector3(1.15, 0.8, 1.15)], [t / 2, Vector3(0.9, 1.15, 0.9)], [t, Vector3(1.15, 0.8, 1.15)]])
	# salto_prep: achata bem e treme (repete enquanto mira)
	an("salto_prep", 0.3, true, [[0.0, {"Gota": Vector3(0.2, 0, 0), "Pingos": Vector3(0, 0, 0)}, {"Gota": Vector3(0, -0.1, 0), "Pingos": Vector3(0, -0.1, 0)}],
		[0.15, {"Gota": Vector3(0.24, 0, 0.05), "Pingos": Vector3(0, PI, 0)}, {"Gota": Vector3(0, -0.12, 0), "Pingos": Vector3(0, -0.1, 0)}],
		[0.3, {"Gota": Vector3(0.2, 0, 0), "Pingos": Vector3(0, TAU, 0)}, {"Gota": Vector3(0, -0.1, 0), "Pingos": Vector3(0, -0.1, 0)}]])
	an_scale("salto_prep", "Gota", [[0.0, Vector3(1.35, 0.6, 1.35)], [0.15, Vector3(1.42, 0.55, 1.42)], [0.3, Vector3(1.35, 0.6, 1.35)]])
	an("salto", 0.45, false, [[0.0, {"Gota": Vector3(-0.3, 0, 0)}], [0.45, {"Gota": Vector3(0.2, 0, 0)}]])
	an_scale("salto", "Gota", [[0.0, Vector3(0.75, 1.4, 0.75)], [0.35, Vector3(0.9, 1.15, 0.9)], [0.45, Vector3(1.5, 0.5, 1.5)]])
	an("preparar", 0.4, true, [[0.0, {"Gota": Vector3(0.3, 0, 0)}], [0.2, {"Gota": Vector3(0.4, 0, 0)}], [0.4, {"Gota": Vector3(0.3, 0, 0)}]])
	an_scale("preparar", "Gota", [[0.0, Vector3(1.1, 0.85, 1.1)], [0.2, Vector3(1.15, 0.8, 1.15)], [0.4, Vector3(1.1, 0.85, 1.1)]])
	an("atacar", 0.35, false, [[0.0, {"Gota": Vector3(0.4, 0, 0)}], [0.12, {"Gota": Vector3(-0.5, 0, 0)}, {"Gota": Vector3(0, 0.05, -0.3)}], [0.35, {}]])
	an_scale("atacar", "Gota", [[0.0, Vector3(1.15, 0.8, 1.15)], [0.12, Vector3(0.85, 1.2, 0.85)], [0.35, Vector3.ONE]])
	an("dano", 0.25, false, [[0.0, {}], [0.25, {}]])
	an_scale("dano", "Gota", [[0.0, Vector3.ONE], [0.08, Vector3(1.3, 0.7, 1.3)], [0.25, Vector3.ONE]])
	an("morrer", 0.55, false, [[0.0, {}, {}], [0.55, {"Pingos": Vector3(0, 3.0, 0)}, {"Gota": Vector3(0, -0.25, 0), "Pingos": Vector3(0, -0.4, 0)}]])
	an_scale("morrer", "Gota", [[0.0, Vector3.ONE], [0.25, Vector3(1.6, 0.4, 1.6)], [0.55, Vector3(2.0, 0.08, 2.0)]])

# ---------- Cópia Torta: xerox mal feita de um herói, desalinhada em magenta e ciano ----------
func _m_copia_torta() -> void:
	humanoide({"quadril": 0.8, "coxa": 0.38, "canela": 0.38, "perna_l": 0.15, "tronco": Vector3(0.48, 0.56, 0.28), "curva": -0.05,
		"braco": 0.36, "antebraco": 0.34, "braco_l": 0.13, "mao": 0.15, "roupa": "copia_roupa", "calca": "grafite", "canela_mat": "grafite",
		"pe": "preto", "manga": "copia_magenta", "pele": "copia_magenta", "antebraco_mat": "copia_ciano", "braco_abre": 0.1, "cabeca_rx": 0.05})
	# "erro de impressão": metade de cada peça deslocada em ciano + linhas de varredura da xerox
	bx("Tronco", Vector3(0.24, 0.56, 0.02), Vector3(0.16, 0.3, -0.145), "copia_ciano")
	bx("Tronco", Vector3(0.24, 0.3, 0.02), Vector3(-0.12, 0.2, -0.145), "copia_magenta")
	for i in 5:
		bx("Tronco", Vector3(0.5, 0.02, 0.3), Vector3(0, 0.06 + i * 0.11, 0), "grafite_claro")
	bx("Tronco", Vector3(0.1, 0.1, 0.02), Vector3(-0.1, 0.42, -0.152), "papel") # emblema copiado (borrado)
	bx("Tronco", Vector3(0.05, 0.05, 0.02), Vector3(-0.1, 0.42, -0.16), "tinta_amarela")
	par("PernaD", Vector3(0.16, 0.04, 0.16), Vector3(0, -0.15, 0), "copia_ciano")
	# cachecol de herói copiado, esvoaçando atrás (ciano)
	pv("Cachecol", "Tronco", Vector3(0, 0.52, 0.12))
	bx("Cachecol", Vector3(0.5, 0.08, 0.32), Vector3(0, 0, -0.02), "copia_ciano")
	bx("Cachecol", Vector3(0.14, 0.4, 0.05), Vector3(0.1, -0.2, 0.18), "copia_ciano", Vector3(0.35, 0, 0.1))
	bx("Cachecol", Vector3(0.12, 0.3, 0.05), Vector3(-0.08, -0.16, 0.2), "copia_magenta", Vector3(0.5, 0, -0.15))
	# cabeça magenta + "fantasma" ciano desalinhado
	bx("Cabeca", Vector3(0.36, 0.34, 0.32), Vector3(0, 0.18, -0.02), "copia_magenta")
	bx("Cabeca", Vector3(0.36, 0.34, 0.32), Vector3(0.08, 0.22, 0.03), "copia_ciano", Vector3(0, 0, 0.12))
	_olho_grande("Cabeca", Vector3(0.08, 0.21, -0.185), 0.11, 0.09, "olho_rosa")
	bx("Cabeca", Vector3(0.07, 0.06, 0.02), Vector3(0.21, 0.28, -0.142), "olho_ciano") # o olho a mais, do erro
	bx("Cabeca", Vector3(0.22, 0.05, 0.02), Vector3(0, 0.08, -0.185), "boca", Vector3(0, 0, -0.15))
	for i in 3:
		bx("Cabeca", Vector3(0.04, 0.03, 0.02), Vector3(-0.06 + i * 0.06, 0.095 - i * 0.01, -0.19), "dente")
	# cabelo espetado de herói (cópia magenta + fantasma ciano: silhueta forte de cima)
	for i in 5:
		var x := -0.14 + i * 0.07
		bx("Cabeca", Vector3(0.08, 0.2 + (i % 2) * 0.08, 0.1), Vector3(x, 0.4, 0.0), "grafite", Vector3(0.3, 0, -x * 1.8))
		bx("Cabeca", Vector3(0.07, 0.18, 0.08), Vector3(x + 0.07, 0.43, 0.07), "copia_ciano", Vector3(0.4, 0, -x * 1.8))
	# papel com o "golpe copiado" nas costas, de canto amassado
	pv("Copia", "Tronco", Vector3(0, 0.26, 0.17))
	bx("Copia", Vector3(0.36, 0.46, 0.03), Vector3(0, 0, 0), "papel")
	bx("Copia", Vector3(0.1, 0.1, 0.03), Vector3(0.15, 0.2, 0.02), "papel_esc", Vector3(0, 0, 0.8))
	for i in 4:
		bx("Copia", Vector3(0.26 - i * 0.04, 0.025, 0.01), Vector3(0, 0.15 - i * 0.08, 0.02), "grafite_claro")
	bx("Copia", Vector3(0.1, 0.1, 0.01), Vector3(-0.08, -0.15, 0.02), "tinta_vermelha")
	anims_humanoide(1.0, 0.45, 0.4)
	# preparar: imita a pose de herói "copiada" — agacha, braço armado bem atrás
	var pr := {"BracoD": Vector3(-1.0, 0, 0.5), "CotoveloD": Vector3(1.2, 0, 0), "BracoE": Vector3(1.4, 0, 0.1), "Tronco": Vector3(0.15, 0.6, 0), "JoelhoD": Vector3(0.5, 0, 0), "JoelhoE": Vector3(0.5, 0, 0), "PernaD": Vector3(0.3, 0, 0), "PernaE": Vector3(0.1, 0, 0), "Cachecol": Vector3(-0.3, 0, 0)}
	var pr2 := pr.duplicate()
	pr2["BracoD"] = Vector3(-1.2, 0, 0.6)
	pr2["Tronco"] = Vector3(0.2, 0.75, 0)
	an("preparar", 0.45, true, [[0.0, pr, {"Quadril": Vector3(0, -0.08, 0)}], [0.22, pr2, {"Quadril": Vector3(0, -0.1, 0)}], [0.45, pr, {"Quadril": Vector3(0, -0.08, 0)}]])
	an("atacar", 0.4, false, [[0.0, pr2, {"Quadril": Vector3(0, -0.1, 0)}], [0.12, {"BracoD": Vector3(1.6, 0, 0.1), "CotoveloD": Vector3(0.0, 0, 0), "BracoE": Vector3(-0.6, 0, 0), "Tronco": Vector3(-0.3, -0.6, 0), "PernaD": Vector3(0.6, 0, 0), "PernaE": Vector3(-0.5, 0, 0), "Cachecol": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.06, -0.15)}], [0.4, {}, {}]])
	an("dano", 0.25, false, [[0.0, {}, {}], [0.08, {"Tronco": Vector3(0.3, 0, 0.2), "Cabeca": Vector3(0, 0.6, 0)}, {"Cabeca": Vector3(0.06, 0, 0)}], [0.25, {}, {}]])

# ---------- Apontador: apontador de metal com lâmina parafusada em cima, que gira e perfura ----------
func _m_apontador() -> void:
	pv("Bloco", "Corpo", Vector3(0, 0.58, 0))
	bx("Bloco", Vector3(0.7, 0.56, 0.6), Vector3(0, 0, 0), "aco_apontador")
	bx("Bloco", Vector3(0.72, 0.06, 0.62), Vector3(0, -0.24, 0), "aco_esc")
	# ranhuras de pegada nas laterais
	for i in 4:
		par("Bloco", Vector3(0.02, 0.4, 0.05), Vector3(0.355, 0.0, -0.18 + i * 0.12), "aco_esc")
	# lâmina parafusada no topo (vista de cima) com parafuso grande
	bx("Bloco", Vector3(0.62, 0.04, 0.26), Vector3(0, 0.3, -0.14), "lamina_apont")
	bx("Bloco", Vector3(0.64, 0.03, 0.04), Vector3(0, 0.3, -0.29), "branco")
	bx("Bloco", Vector3(0.14, 0.06, 0.14), Vector3(0.12, 0.34, -0.12), "ferro_esc")
	bx("Bloco", Vector3(0.12, 0.02, 0.03), Vector3(0.12, 0.375, -0.12), "aco_esc")
	# o furo do lápis na frente vira a boca, com dentes de serra
	bx("Bloco", Vector3(0.3, 0.26, 0.04), Vector3(0, -0.06, -0.3), "tela_sombra")
	for i in 5:
		bx("Bloco", Vector3(0.05, 0.05, 0.03), Vector3(-0.12 + i * 0.06, 0.06, -0.32), "lamina_apont", Vector3(0, 0, 0.785))
	# olhos vermelhos grandes e sobrancelhas de metal
	_olho_grande("Bloco", Vector3(0.2, 0.16, -0.31), 0.14, 0.11, "olho_vermelho")
	par("Bloco", Vector3(0.18, 0.04, 0.04), Vector3(0.2, 0.235, -0.315), "aco_esc", Vector3(0, 0, -0.35))
	# raspas de lápis presas em volta (borda colorida: os respingos de cor)
	pv("Raspas", "Bloco", Vector3(0, 0.0, 0))
	var bordas := ["tinta_vermelha", "tinta_azul", "tinta_verde", "lapis_amarelo", "tinta_rosa", "tinta_amarela"]
	for i in 6:
		var a := i * TAU / 6.0
		var p := Vector3(cos(a) * 0.5, -0.18 + (i % 3) * 0.16, sin(a) * 0.44)
		bx("Raspas", Vector3(0.18, 0.04, 0.1), p, "madeira_lapis", Vector3(0, a, 0.3))
		bx("Raspas", Vector3(0.18, 0.045, 0.03), p + Vector3(cos(a), 0, -sin(a)).cross(Vector3.UP) * 0.05, bordas[i], Vector3(0, a, 0.3))
	# toco de lápis girando no furo
	pv("Broca", "Bloco", Vector3(0, -0.06, -0.32))
	bx("Broca", Vector3(0.14, 0.14, 0.24), Vector3(0, 0, -0.1), "madeira_lapis")
	bx("Broca", Vector3(0.15, 0.04, 0.2), Vector3(0, 0.06, -0.08), "tinta_vermelha")
	bx("Broca", Vector3(0.07, 0.07, 0.16), Vector3(0, 0, -0.28), "grafite")
	for s in [1, -1]:
		var lado := "D" if s > 0 else "E"
		pv("Perna" + lado, "Corpo", Vector3(s * 0.2, 0.32, 0))
		bx("Perna" + lado, Vector3(0.09, 0.32, 0.09), Vector3(0, -0.14, 0), "ferro_esc")
		bx("Perna" + lado, Vector3(0.16, 0.06, 0.22), Vector3(0, -0.3, -0.03), "ferro_esc")
		pv("Braco" + lado, "Bloco", Vector3(s * 0.38, 0.05, 0))
		bx("Braco" + lado, Vector3(0.08, 0.3, 0.08), Vector3(0, -0.12, 0), "ferro_esc", Vector3(0, 0, s * 0.25))
		bx("Braco" + lado, Vector3(0.16, 0.04, 0.2), Vector3(s * 0.05, -0.28, -0.05), "lamina_apont")
	an("parado", 1.4, true, [[0.0, {"Raspas": Vector3(0, 0, 0), "Broca": Vector3(0, 0, 0)}], [0.7, {"Raspas": Vector3(0, 0.6, 0), "Broca": Vector3(0, 0, 1.6)}, {"Bloco": Vector3(0, -0.02, 0)}], [1.4, {"Raspas": Vector3(0, 1.2, 0), "Broca": Vector3(0, 0, 3.2)}]])
	_anda_simples("Bloco", 0.55, 0.5, 0.05)
	# perfurar_prep: agacha, inclina pra trás e acelera o giro (raspas voando pra fora)
	var g := []
	for i in 9:
		g.append([0.6 * i / 8.0, {"Bloco": Vector3(0.25, 0, 0), "Broca": Vector3(0, 0, TAU * i), "Raspas": Vector3(0, TAU * i / 4.0, 0), "BracoD": Vector3(0, 0, 1.3), "BracoE": Vector3(0, 0, -1.3), "PernaD": Vector3(0.3, 0, 0), "PernaE": Vector3(0.3, 0, 0)},
			{"Bloco": Vector3(0, -0.08 - 0.02 * (i % 2), 0.06)}])
	an("perfurar_prep", 0.6, true, g)
	an_scale("perfurar_prep", "Raspas", [[0.0, Vector3(1.25, 1, 1.25)], [0.3, Vector3(1.4, 1, 1.4)], [0.6, Vector3(1.25, 1, 1.25)]])
	var p2 := []
	for i in 9:
		p2.append([0.65 * i / 8.0, {"Bloco": Vector3(-0.2, 0, 0), "Broca": Vector3(0, 0, TAU * i * 1.5), "Raspas": Vector3(0, TAU * i / 4.0, 0), "BracoD": Vector3(-1.4, 0, 0.3), "BracoE": Vector3(-1.4, 0, -0.3)}, {"Bloco": Vector3(0, -0.08, 0), "Broca": Vector3(0, 0, -0.25)}])
	an("perfurar", 0.65, true, p2)
	an("preparar", 0.5, true, [[0.0, {"BracoD": Vector3(2.4, 0, 0), "Bloco": Vector3(0.2, 0.3, 0)}], [0.25, {"BracoD": Vector3(2.7, 0, 0), "Bloco": Vector3(0.25, 0.4, 0)}], [0.5, {"BracoD": Vector3(2.4, 0, 0), "Bloco": Vector3(0.2, 0.3, 0)}]])
	an("atacar", 0.4, false, [[0.0, {"BracoD": Vector3(2.7, 0, 0), "Bloco": Vector3(0.25, 0.4, 0)}], [0.13, {"BracoD": Vector3(0.2, 0, -0.4), "Bloco": Vector3(-0.3, -0.35, 0)}, {"Bloco": Vector3(0, -0.04, -0.12)}], [0.4, {}]])
	an("dano", 0.25, false, [[0.0, {}], [0.08, {"Bloco": Vector3(0.3, 0, 0.2)}], [0.25, {}]])
	an("morrer", 0.7, false, [[0.0, {}, {}], [0.3, {"Bloco": Vector3(0.0, 2.0, 0.4)}, {}], [0.7, {"Bloco": Vector3(0.0, 4.0, 1.57)}, {"Bloco": Vector3(0, -0.28, 0)}]])

# ---------- O Curador (guardião do Ato 1): o "dono" da exposição, alto, largo, elegante, de monóculo ----------
func _m_curador() -> void:
	humanoide({"quadril": 1.0, "coxa": 0.5, "canela": 0.5, "perna_l": 0.19, "tronco": Vector3(0.7, 0.84, 0.4), "curva": 0.03,
		"braco": 0.5, "antebraco": 0.48, "braco_l": 0.17, "mao": 0.18, "roupa": "terno_curador", "calca": "terno_curador_esc",
		"canela_mat": "terno_curador_esc", "pe": "preto", "manga": "terno_curador", "pele": "pele_cera", "antebraco_mat": "terno_curador",
		"mao_mat": "branco", "braco_rx": 0.05, "braco_abre": 0.1})
	# peito largo: colete vinho, lapelas, gravata borboleta dourada, corrente de relógio
	bx("Tronco", Vector3(0.74, 0.5, 0.44), Vector3(0, 0.55, 0), "terno_curador")
	bx("Tronco", Vector3(0.34, 0.7, 0.02), Vector3(0, 0.42, -0.225), "colete_curador")
	for i in 4:
		bx("Tronco", Vector3(0.05, 0.05, 0.02), Vector3(0, 0.16 + i * 0.13, -0.238), "ouro")
	par("Tronco", Vector3(0.13, 0.56, 0.03), Vector3(0.22, 0.5, -0.228), "terno_curador_esc", Vector3(0, 0, 0.16))
	bx("Tronco", Vector3(0.26, 0.11, 0.05), Vector3(0, 0.78, -0.245), "ouro")
	bx("Tronco", Vector3(0.08, 0.08, 0.06), Vector3(0, 0.78, -0.27), "moldura_ouro_esc")
	bx("Tronco", Vector3(0.26, 0.025, 0.02), Vector3(0.06, 0.3, -0.24), "ouro", Vector3(0, 0, -0.35))
	bx("Tronco", Vector3(0.07, 0.07, 0.03), Vector3(0.17, 0.25, -0.245), "ouro")
	# lenço de bolso com as cores roubadas
	bx("Tronco", Vector3(0.05, 0.08, 0.03), Vector3(-0.22, 0.66, -0.235), "tinta_vermelha")
	bx("Tronco", Vector3(0.05, 0.07, 0.03), Vector3(-0.17, 0.67, -0.235), "tinta_amarela")
	bx("Tronco", Vector3(0.05, 0.06, 0.03), Vector3(-0.27, 0.65, -0.235), "tinta_azul")
	# ombreiras largas com franja dourada (silhueta de cima)
	par("Tronco", Vector3(0.28, 0.1, 0.46), Vector3(0.38, 0.84, 0), "terno_curador_esc")
	par("Tronco", Vector3(0.3, 0.05, 0.48), Vector3(0.39, 0.9, 0), "ouro")
	for i in 4:
		par("Tronco", Vector3(0.04, 0.12, 0.04), Vector3(0.5, 0.75, -0.18 + i * 0.12), "ouro")
	# abas longas do fraque até a canela
	par("Tronco", Vector3(0.22, 0.9, 0.06), Vector3(0.18, -0.28, 0.21), "terno_curador_esc", Vector3(-0.12, 0, -0.06))
	par("Tronco", Vector3(0.22, 0.05, 0.07), Vector3(0.18, -0.72, 0.26), "colete_curador", Vector3(-0.12, 0, -0.06))
	bx("Pescoco", Vector3(0.2, 0.14, 0.2), Vector3(0, 0.04, 0), "branco")
	par("Pescoco", Vector3(0.08, 0.1, 0.04), Vector3(0.07, 0.08, -0.11), "branco", Vector3(0, 0, 0.4)) # gola alta
	# cabeça comprida de cera: olho dourado, monóculo brilhante, bigode de pontas, nariz empinado
	bx("Cabeca", Vector3(0.38, 0.48, 0.36), Vector3(0, 0.24, -0.02), "pele_cera")
	bx("Cabeca", Vector3(0.36, 0.06, 0.04), Vector3(0, 0.4, -0.2), "terno_curador_esc")
	bx("Cabeca", Vector3(0.09, 0.07, 0.02), Vector3(-0.09, 0.32, -0.205), "papel")
	bx("Cabeca", Vector3(0.06, 0.05, 0.02), Vector3(-0.09, 0.315, -0.215), "olho_ouro2")
	bx("Cabeca", Vector3(0.16, 0.16, 0.03), Vector3(0.09, 0.32, -0.21), "moldura_ouro")
	bx("Cabeca", Vector3(0.11, 0.11, 0.02), Vector3(0.09, 0.32, -0.228), "monoculo")
	bx("Cabeca", Vector3(0.04, 0.04, 0.01), Vector3(0.09, 0.32, -0.24), "olho_ouro2")
	bx("Cabeca", Vector3(0.02, 0.3, 0.02), Vector3(0.16, 0.14, -0.22), "ouro")
	bx("Cabeca", Vector3(0.07, 0.13, 0.08), Vector3(0, 0.22, -0.23), "pele_cera")
	bx("Cabeca", Vector3(0.26, 0.04, 0.04), Vector3(0, 0.13, -0.21), "preto")
	par("Cabeca", Vector3(0.06, 0.1, 0.04), Vector3(0.14, 0.17, -0.21), "preto", Vector3(0, 0, -0.5))
	bx("Cabeca", Vector3(0.14, 0.02, 0.02), Vector3(0, 0.08, -0.205), "boca")
	# cartola alta com faixa vinho e um pincel colorido de enfeite
	bx("Cabeca", Vector3(0.52, 0.04, 0.5), Vector3(0, 0.49, -0.02), "preto")
	bx("Cabeca", Vector3(0.36, 0.42, 0.34), Vector3(0, 0.72, -0.02), "preto")
	bx("Cabeca", Vector3(0.37, 0.07, 0.35), Vector3(0, 0.56, -0.02), "colete_curador")
	bx("Cabeca", Vector3(0.03, 0.34, 0.03), Vector3(0.2, 0.74, 0.04), "madeira_esc", Vector3(0, 0, -0.35))
	bx("Cabeca", Vector3(0.07, 0.1, 0.06), Vector3(0.26, 0.92, 0.04), "tinta_vermelha", Vector3(0, 0, -0.35))
	# mão direita: o Pincel do Curador, cajado gigante com cerdas cheias de cor roubada (pra cima)
	pv("Pincel", "MaoD", Vector3(0, -0.1, -0.02), Vector3(2.6, 0, 0))
	bx("Pincel", Vector3(0.09, 1.7, 0.09), Vector3(0, -0.35, 0), "madeira_esc")
	bx("Pincel", Vector3(0.12, 0.06, 0.12), Vector3(0, 0.25, 0), "ouro")
	bx("Pincel", Vector3(0.12, 0.06, 0.12), Vector3(0, -0.2, 0), "ouro")
	bx("Pincel", Vector3(0.13, 0.12, 0.13), Vector3(0, 0.42, 0), "ouro")
	bx("Pincel", Vector3(0.14, 0.1, 0.14), Vector3(0, -1.2, 0), "ouro") # ponteira do cabo
	bx("Pincel", Vector3(0.18, 0.2, 0.18), Vector3(0, -0.6, 0), "moldura_ouro") # virola dourada (na frente da mão)
	bx("Pincel", Vector3(0.3, 0.3, 0.2), Vector3(0, -0.84, 0), "cerdas")
	bx("Pincel", Vector3(0.26, 0.12, 0.17), Vector3(0, -1.03, 0), "tinta_vermelha")
	bx("Pincel", Vector3(0.12, 0.1, 0.18), Vector3(0.07, -1.1, 0), "tinta_amarela")
	bx("Pincel", Vector3(0.1, 0.08, 0.18), Vector3(-0.07, -1.09, 0), "tinta_azul")
	bx("Pincel", Vector3(0.05, 0.12, 0.05), Vector3(0.05, -1.18, -0.05), "tinta_vermelha")
	# mão esquerda: moldura de mão (o "Emoldurar")
	pv("Moldurinha", "MaoE", Vector3(0, -0.14, -0.06))
	bx("Moldurinha", Vector3(0.46, 0.06, 0.05), Vector3(0, 0.18, 0), "moldura_ouro")
	bx("Moldurinha", Vector3(0.46, 0.06, 0.05), Vector3(0, -0.18, 0), "moldura_ouro")
	par("Moldurinha", Vector3(0.06, 0.42, 0.05), Vector3(0.2, 0, 0), "moldura_ouro")
	bx("Moldurinha", Vector3(0.36, 0.3, 0.01), Vector3(0, 0, 0.01), "tela_sombra")
	bx("Moldurinha", Vector3(0.1, 0.1, 0.06), Vector3(0, 0.22, 0), "tinta_vermelha")
	# nas costas: moldura enorme com a obra roubada (o mestre do Ateliê apagado + as cores que ele levou)
	pv("Moldurao", "Tronco", Vector3(0, 0.6, 0.3), Vector3(0.12, 0, 0))
	bx("Moldurao", Vector3(1.5, 0.14, 0.12), Vector3(0, 0.74, 0), "moldura_ouro")
	bx("Moldurao", Vector3(1.5, 0.14, 0.12), Vector3(0, -0.6, 0), "moldura_ouro")
	par("Moldurao", Vector3(0.14, 1.48, 0.12), Vector3(0.68, 0.07, 0), "moldura_ouro")
	for p in [Vector3(0.68, 0.74, 0), Vector3(-0.68, 0.74, 0), Vector3(0.68, -0.6, 0), Vector3(-0.68, -0.6, 0)]:
		bx("Moldurao", Vector3(0.22, 0.22, 0.14), p, "moldura_ouro_esc")
	bx("Moldurao", Vector3(1.22, 1.2, 0.03), Vector3(0, 0.07, 0.04), "papel_esc")
	bx("Moldurao", Vector3(0.3, 0.32, 0.02), Vector3(0, 0.33, 0.06), "grafite_claro")
	bx("Moldurao", Vector3(0.5, 0.42, 0.02), Vector3(0, -0.07, 0.06), "grafite_claro")
	for c in [[Vector3(-0.38, 0.42, 0.06), "tinta_vermelha"], [Vector3(0.4, 0.2, 0.06), "tinta_amarela"], [Vector3(-0.34, -0.3, 0.06), "tinta_azul"], [Vector3(0.36, -0.36, 0.06), "tinta_verde"]]:
		bx("Moldurao", Vector3(0.2, 0.18, 0.025), c[0], c[1])
	bx("Moldurao", Vector3(0.42, 0.12, 0.16), Vector3(0, 0.86, 0.0), "moldura_ouro_esc")
	bx("Moldurao", Vector3(0.12, 0.12, 0.05), Vector3(0, 0.86, -0.08), "tinta_vermelha")
	anims_humanoide(1.3, 0.32, 0.18)
	# parado: mão no queixo, avaliando, o pincel de cajado
	an("parado", 2.4, true, [[0.0, {"BracoE": Vector3(0.9, 0, -0.1), "CotoveloE": Vector3(1.6, 0, 0), "Cabeca": Vector3(0, 0, 0), "Tronco": Vector3(0, 0, 0)}],
		[1.2, {"BracoE": Vector3(1.0, 0, -0.1), "CotoveloE": Vector3(1.7, 0, 0), "Cabeca": Vector3(0.1, 0.25, 0.06), "Tronco": Vector3(-0.03, 0.05, 0)}, {"Quadril": Vector3(0, -0.01, 0)}],
		[2.4, {"BracoE": Vector3(0.9, 0, -0.1), "CotoveloE": Vector3(1.6, 0, 0), "Cabeca": Vector3(0, 0, 0), "Tronco": Vector3(0, 0, 0)}]])
	# preparar: ergue o pincel bem alto atrás da cabeça, peito estufado
	var pp := {"Pincel": Vector3(-2.2, 0, 0), "BracoD": Vector3(2.8, 0, -0.3), "CotoveloD": Vector3(0.5, 0, 0), "BracoE": Vector3(0.6, 0, -0.5), "Tronco": Vector3(0.25, 0.45, 0), "Cabeca": Vector3(-0.15, 0, 0), "PernaD": Vector3(0.3, 0, 0), "PernaE": Vector3(-0.3, 0, 0), "JoelhoE": Vector3(0.3, 0, 0)}
	var pp2 := pp.duplicate()
	pp2["BracoD"] = Vector3(3.05, 0, -0.35)
	pp2["Tronco"] = Vector3(0.32, 0.55, 0)
	an("preparar", 0.8, true, [[0.0, pp, {"Quadril": Vector3(0, -0.04, 0)}], [0.4, pp2, {"Quadril": Vector3(0, -0.06, 0)}], [0.8, pp, {"Quadril": Vector3(0, -0.04, 0)}]])
	an("atacar", 0.6, false, [[0.0, pp2, {"Quadril": Vector3(0, -0.06, 0)}],
		[0.18, {"Pincel": Vector3(-2.2, 0, 0), "BracoD": Vector3(0.9, 0, 0.3), "CotoveloD": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.4, -0.5, 0), "PernaD": Vector3(-0.3, 0, 0), "PernaE": Vector3(0.5, 0, 0), "JoelhoD": Vector3(0.4, 0, 0)}, {"Quadril": Vector3(0, -0.14, -0.15)}],
		[0.35, {"Pincel": Vector3(-2.2, 0, 0), "BracoD": Vector3(0.6, 0, 0.5), "Tronco": Vector3(-0.4, -0.65, 0), "PernaE": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.14, -0.15)}], [0.6, {}, {}]])
	# Pinceladas: agacha e leva o pincel lá atrás, rente ao chão... e risca o chão à frente
	var pc := {"Pincel": Vector3(-2.2, 0, 0), "BracoD": Vector3(-1.1, 0, 0.5), "CotoveloD": Vector3(0.3, 0, 0), "Tronco": Vector3(-0.25, 0.7, 0), "BracoE": Vector3(0.8, 0, -0.6), "JoelhoD": Vector3(0.6, 0, 0), "JoelhoE": Vector3(0.6, 0, 0), "PernaD": Vector3(0.35, 0, 0), "PernaE": Vector3(0.35, 0, 0)}
	var pc2 := pc.duplicate()
	pc2["BracoD"] = Vector3(-1.3, 0, 0.6)
	pc2["Tronco"] = Vector3(-0.3, 0.85, 0)
	an("pinceladas_prep", 0.8, true, [[0.0, pc, {"Quadril": Vector3(0, -0.14, 0)}], [0.4, pc2, {"Quadril": Vector3(0, -0.17, 0)}], [0.8, pc, {"Quadril": Vector3(0, -0.14, 0)}]])
	an("pinceladas", 0.7, false, [[0.0, pc2, {"Quadril": Vector3(0, -0.17, 0)}], [0.22, {"Pincel": Vector3(-2.2, 0, 0), "BracoD": Vector3(1.4, 0, -0.3), "Tronco": Vector3(-0.55, -0.7, 0), "PernaD": Vector3(-0.3, 0, 0), "PernaE": Vector3(0.6, 0, 0), "JoelhoD": Vector3(0.5, 0, 0)}, {"Quadril": Vector3(0, -0.2, -0.2)}],
		[0.45, {"Pincel": Vector3(-2.2, 0, 0), "BracoD": Vector3(1.2, 0, -0.6), "Tronco": Vector3(-0.5, -0.85, 0), "PernaE": Vector3(0.6, 0, 0)}, {"Quadril": Vector3(0, -0.18, -0.2)}], [0.7, {}, {}]])
	# Emoldurar: espia pela moldurinha (mira no herói) e depois a joga pra frente, crescendo
	var em := {"BracoE": Vector3(1.5, 0, 0.3), "CotoveloE": Vector3(0.6, 0, 0), "Cabeca": Vector3(-0.05, -0.2, 0.15), "Tronco": Vector3(0.12, -0.35, 0), "BracoD": Vector3(0.4, 0, 0.3)}
	var em2 := em.duplicate()
	em2["Cabeca"] = Vector3(-0.1, -0.25, 0.2)
	em2["Tronco"] = Vector3(0.18, -0.42, 0)
	an("emoldurar_prep", 1.0, true, [[0.0, em, {}], [0.5, em2, {"Quadril": Vector3(0, -0.03, 0)}], [1.0, em, {}]])
	an("emoldurar", 0.5, false, [[0.0, em2], [0.16, {"BracoE": Vector3(1.7, 0, -0.1), "CotoveloE": Vector3(0.0, 0, 0), "Tronco": Vector3(-0.3, 0.35, 0), "PernaE": Vector3(0.4, 0, 0)}, {"Quadril": Vector3(0, -0.06, -0.12)}], [0.5, {}, {}]])
	an_scale("emoldurar", "Moldurinha", [[0.0, Vector3.ONE], [0.16, Vector3(2.4, 2.4, 1.0)], [0.36, Vector3(2.2, 2.2, 1.0)], [0.5, Vector3.ONE]])
	# Exposição: abre os braços pro alto, cabeça pra trás (as obras saem dos quadros)
	var ex := {"BracoD": Vector3(0.4, 0, 1.5), "BracoE": Vector3(0.4, 0, -1.5), "Cabeca": Vector3(0.3, 0, 0), "Tronco": Vector3(0.18, 0, 0)}
	var ex2 := {"BracoD": Vector3(0.5, 0, 1.9), "BracoE": Vector3(0.5, 0, -1.9), "Cabeca": Vector3(0.4, 0, 0), "Tronco": Vector3(0.22, 0, 0)}
	an("exposicao_prep", 1.0, true, [[0.0, ex, {"Quadril": Vector3(0, 0.03, 0)}], [0.5, ex2, {"Quadril": Vector3(0, 0.06, 0)}], [1.0, ex, {"Quadril": Vector3(0, 0.03, 0)}]])
	an("exposicao", 0.6, false, [[0.0, ex2, {"Quadril": Vector3(0, 0.06, 0)}], [0.25, {"BracoD": Vector3(1.4, 0, 0.9), "BracoE": Vector3(1.4, 0, -0.9), "Cabeca": Vector3(-0.2, 0, 0), "Tronco": Vector3(-0.35, 0, 0)}, {"Quadril": Vector3(0, -0.1, 0)}], [0.6, {}, {}]])
	# Restauração: pinta a si mesmo, devagar (interrompível)
	var rs := []
	for i in 9:
		var s := sin(i / 8.0 * TAU * 2)
		rs.append([2.2 * i / 8.0, {"BracoD": Vector3(1.4 + s * 0.4, 0, -0.8), "CotoveloD": Vector3(1.2, 0, 0), "Cabeca": Vector3(0.25, s * 0.2, 0), "Tronco": Vector3(0.1, 0, 0), "BracoE": Vector3(0.3, 0, -0.4), "Pincel": Vector3(-1.4, 0, 0)}])
	an("restaurar_prep", 2.2, true, rs)
	an("restaurar", 0.5, false, [[0.0, {}], [0.25, {"BracoD": Vector3(0.3, 0, 1.2), "BracoE": Vector3(0.3, 0, -1.2), "Cabeca": Vector3(-0.3, 0, 0)}], [0.5, {}]])
