extends SceneTree
## Monta os modelos dos monstros dos capítulos 1 a 3 (bloquinhos com textura de pixel, no estilo dos modelos do ChatGPT)
## e salva em assets/monstros/<id>/<id>.glb com as animações que o jogo usa.
## Uso (na pasta jogo):  godot --headless --script res://ferramentas/modelos_claude.gd  [ids...]
## Depois rode  godot --headless --import  pra o Godot importar.
## Para trocar por um modelo do ChatGPT é só substituir o .glb (mesmo nome, mesmos clipes).

var _mats := {}
var rig: Node3D
var _anims := {}
var rng := RandomNumberGenerator.new()

const ALL := ["zumbi", "arqueiro", "bruto", "aranha", "ninho", "chefe", "matriarca", "coroado"]

func _init() -> void:
	var ids: Array = []
	for a in OS.get_cmdline_user_args():
		if a in ALL:
			ids.append(a)
	if ids.is_empty():
		ids = ALL
	for id in ids:
		rng.seed = hash(id)
		_mats.clear()
		_anims.clear()
		rig = Node3D.new()
		rig.name = id
		call("_m_" + id)
		_save(id)
	quit()

# ================= peças =================

## Textura de pixel 16×16: a cor com variações e bordinha mais escura (dá o ar "bloquinho").
func mat(c: Color, kind := "pele", glow := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [c.to_html(), kind, glow]
	if _mats.has(key):
		return _mats[key]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var v := rng.randf_range(-0.07, 0.07)
			match kind:
				"pano":
					v += 0.05 if (y / 2) % 2 == 0 else -0.03
				"metal":
					v += 0.12 * (1.0 - y / 15.0) - 0.04 + (0.1 if (x + y) % 7 == 0 else 0.0)
				"osso":
					v += 0.06 if rng.randf() < 0.1 else 0.0
					v -= 0.12 if rng.randf() < 0.05 else 0.0
				"pele":
					v -= 0.1 if rng.randf() < 0.06 else 0.0
				"pedra":
					v += rng.randf_range(-0.08, 0.08)
			if x == 0 or y == 0 or x == 15 or y == 15:
				v -= 0.12
			img.set_pixel(x, y, Color(clampf(c.r + v, 0, 1), clampf(c.g + v, 0, 1), clampf(c.b + v, 0, 1), c.a))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.35 if kind == "metal" else 0.85
	m.metallic = 0.5 if kind == "metal" else 0.0
	if glow > 0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow * 0.35 # brilho suave (o jogo já tem bloom/vinheta)
	_mats[key] = m
	return m

## Junta (ponto onde gira) com um bloco pendurado. size/offset em metros, offset = centro do bloco em relação à junta.
func joint(parent: Node3D, name: String, at: Vector3) -> Node3D:
	var j := Node3D.new()
	j.name = name
	j.position = at
	parent.add_child(j)
	j.owner = rig
	return j

func box(parent: Node3D, size: Vector3, offset: Vector3, c: Color, kind := "pele", glow := 0.0, rot := Vector3.ZERO, name := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = null
	bm.material = mat(c, kind, glow)
	mi.position = offset
	mi.rotation_degrees = rot
	if name != "":
		mi.name = name
	parent.add_child(mi)
	mi.owner = rig
	return mi

func part(parent: Node3D, name: String, at: Vector3, size: Vector3, offset: Vector3, c: Color, kind := "pele") -> Node3D:
	var j := joint(parent, name, at)
	box(j, size, offset, c, kind)
	return j

# ================= animação =================
## tracks: {"Caminho/Do/No": [[tempo, Vector3 graus], ...]} ; pos: {"Caminho": [[tempo, Vector3], ...]} ; esc: escala
func anim(name: String, length: float, loop: bool, rot: Dictionary, pos := {}, esc := {}) -> void:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for path in rot:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath(path))
		for k in rot[path]:
			var e: Vector3 = k[1]
			a.rotation_track_insert_key(t, k[0], Quaternion.from_euler(Vector3(deg_to_rad(e.x), deg_to_rad(e.y), deg_to_rad(e.z))))
	for path in pos:
		var t := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(t, NodePath(path))
		for k in pos[path]:
			a.position_track_insert_key(t, k[0], k[1])
	for path in esc:
		var t := a.add_track(Animation.TYPE_SCALE_3D)
		a.track_set_path(t, NodePath(path))
		for k in esc[path]:
			a.scale_track_insert_key(t, k[0], k[1])
	_anims[name] = a

func _save(id: String) -> void:
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	rig.add_child(ap)
	ap.owner = rig
	var lib := AnimationLibrary.new()
	for n in _anims:
		lib.add_animation(n, _anims[n])
	ap.add_animation_library("", lib)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_scene(rig, st)
	var dir := "res://assets/monstros/%s/" % id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	if err == OK:
		err = doc.write_to_filesystem(st, ProjectSettings.globalize_path(dir + id + ".glb"))
	print("modelo ", id, " err=", err, " clipes=", _anims.keys())
	rig.free()

# ================= humanoide base =================
## Monta quadril → peito → cabeça, braços (ombro + antebraço) e pernas. Devolve os nós por nome.
func humanoid(h: Dictionary) -> Dictionary:
	var n := {}
	var leg: float = h["perna"]
	var torso: Vector3 = h["torso"]
	var base := joint(rig, "Base", Vector3(0, leg, 0))
	n["Base"] = base
	box(base, Vector3(torso.x * 0.95, 0.22, torso.z * 0.95), Vector3(0, 0.0, 0), h["calca"], "pano")
	var chest := joint(base, "Peito", Vector3(0, 0.1, 0))
	n["Peito"] = chest
	box(chest, torso, Vector3(0, torso.y / 2, 0), h["roupa"], h.get("roupa_tipo", "pano"))
	var head := joint(chest, "Cabeca", Vector3(0, torso.y, h.get("cabeca_frente", 0.0)))
	n["Cabeca"] = head
	var hs: Vector3 = h["cabeca"]
	box(head, hs, Vector3(0, hs.y / 2, 0), h["pele"], h.get("pele_tipo", "pele"))
	var arm: Vector3 = h["braco"]
	for side in [-1, 1]:
		var s := "L" if side < 0 else "R"
		var sh := joint(chest, "Braco" + s, Vector3(side * (torso.x / 2 + arm.x / 2), torso.y - 0.08, 0))
		box(sh, Vector3(arm.x, arm.y * 0.5, arm.z), Vector3(0, -arm.y * 0.25, 0), h.get("manga", h["roupa"]), "pano")
		var fo := joint(sh, "Antebraco" + s, Vector3(0, -arm.y * 0.5, 0))
		box(fo, Vector3(arm.x * 0.92, arm.y * 0.5, arm.z * 0.92), Vector3(0, -arm.y * 0.25, 0), h["pele"], h.get("pele_tipo", "pele"))
		n["Braco" + s] = sh
		n["Antebraco" + s] = fo
		var lg := joint(base, "Perna" + s, Vector3(side * torso.x * 0.25, -0.05, 0))
		var lw: float = h.get("perna_larg", torso.x * 0.42)
		box(lg, Vector3(lw, leg * 0.55, lw), Vector3(0, -leg * 0.27, 0), h["calca"], "pano")
		var sn := joint(lg, "Canela" + s, Vector3(0, -leg * 0.52, 0))
		box(sn, Vector3(lw * 0.92, leg * 0.45, lw * 0.92), Vector3(0, -leg * 0.22, 0), h.get("bota", h["calca"]), "pano")
		box(sn, Vector3(lw * 0.95, 0.1, lw * 1.35), Vector3(0, -leg * 0.43, lw * 0.18), h.get("bota", h["calca"]), "pano")
		n["Perna" + s] = lg
		n["Canela" + s] = sn
	return n

## Animações padrão de humanoide. arm0 = pose dos braços parado (ex.: zumbi com braços pra frente).
func humanoid_anims(arm0 := Vector3.ZERO, heavy := 1.0, leg_h := 0.9) -> void:
	var A := "Base/Peito/"
	var aL := A + "BracoL"
	var aR := A + "BracoR"
	var walk := 0.53 * heavy
	anim("parado", 2.0, true, {
		A.trim_suffix("/"): [[0, Vector3(0, 0, 0)], [1.0, Vector3(3, 0, 0)], [2.0, Vector3(0, 0, 0)]],
		aL: [[0, arm0], [1.0, arm0 + Vector3(-4, 0, -3)], [2.0, arm0]],
		aR: [[0, arm0], [1.0, arm0 + Vector3(-4, 0, 3)], [2.0, arm0]],
		A + "Cabeca": [[0, Vector3.ZERO], [1.0, Vector3(-3, 4, 0)], [2.0, Vector3.ZERO]],
	}, {"Base": [[0, Vector3(0, leg_h, 0)], [1.0, Vector3(0, leg_h - 0.03, 0)], [2.0, Vector3(0, leg_h, 0)]]})
	anim("andar", walk, true, {
		"Base/PernaL": [[0, Vector3(28, 0, 0)], [walk / 2, Vector3(-28, 0, 0)], [walk, Vector3(28, 0, 0)]],
		"Base/PernaR": [[0, Vector3(-28, 0, 0)], [walk / 2, Vector3(28, 0, 0)], [walk, Vector3(-28, 0, 0)]],
		"Base/PernaL/CanelaL": [[0, Vector3(0, 0, 0)], [walk / 4, Vector3(-35, 0, 0)], [walk / 2, Vector3(0, 0, 0)], [walk, Vector3(0, 0, 0)]],
		"Base/PernaR/CanelaR": [[0, Vector3(0, 0, 0)], [walk / 2, Vector3(0, 0, 0)], [walk * 0.75, Vector3(-35, 0, 0)], [walk, Vector3(0, 0, 0)]],
		aL: [[0, arm0 + Vector3(-22, 0, 0)], [walk / 2, arm0 + Vector3(22, 0, 0)], [walk, arm0 + Vector3(-22, 0, 0)]],
		aR: [[0, arm0 + Vector3(22, 0, 0)], [walk / 2, arm0 + Vector3(-22, 0, 0)], [walk, arm0 + Vector3(22, 0, 0)]],
		A.trim_suffix("/"): [[0, Vector3(6, 4, 0)], [walk / 2, Vector3(6, -4, 0)], [walk, Vector3(6, 4, 0)]],
	}, {"Base": [[0, Vector3(0, leg_h, 0)], [walk / 4, Vector3(0, leg_h + 0.05, 0)], [walk / 2, Vector3(0, leg_h, 0)], [walk * 0.75, Vector3(0, leg_h + 0.05, 0)], [walk, Vector3(0, leg_h, 0)]]})
	anim("preparar", 0.42 * heavy, true, {
		A.trim_suffix("/"): [[0, Vector3(-14, 0, 0)], [0.21 * heavy, Vector3(-17, 0, 0)], [0.42 * heavy, Vector3(-14, 0, 0)]],
		aL: [[0, Vector3(-150, 0, -15)], [0.21 * heavy, Vector3(-160, 0, -18)], [0.42 * heavy, Vector3(-150, 0, -15)]],
		aR: [[0, Vector3(-150, 0, 15)], [0.21 * heavy, Vector3(-160, 0, 18)], [0.42 * heavy, Vector3(-150, 0, 15)]],
	})
	var at := 0.4 * heavy
	anim("atacar", at, false, {
		A.trim_suffix("/"): [[0, Vector3(-14, 0, 0)], [at * 0.35, Vector3(22, 0, 0)], [at, Vector3(0, 0, 0)]],
		aL: [[0, Vector3(-150, 0, -15)], [at * 0.35, Vector3(-20, 0, -5)], [at, arm0]],
		aR: [[0, Vector3(-150, 0, 15)], [at * 0.35, Vector3(-20, 0, 5)], [at, arm0]],
	})
	anim("dano", 0.25, false, {
		A.trim_suffix("/"): [[0, Vector3(0, 0, 0)], [0.08, Vector3(-20, 0, 6)], [0.25, Vector3(0, 0, 0)]],
		A + "Cabeca": [[0, Vector3.ZERO], [0.08, Vector3(-18, 0, 0)], [0.25, Vector3.ZERO]],
	})
	anim("morrer", 0.6, false, {
		"Base": [[0, Vector3.ZERO], [0.6, Vector3(-88, 0, 0)]],
		aL: [[0, arm0], [0.6, Vector3(-170, 0, -30)]],
		aR: [[0, arm0], [0.6, Vector3(-170, 0, 30)]],
	}, {"Base": [[0, Vector3(0, leg_h, 0)], [0.6, Vector3(0, 0.25, 0.3)]]})

func eyes(head: Node3D, y: float, z: float, gap: float, size: float, c: Color, glow := 3.0) -> void:
	for side in [-1, 1]:
		box(head, Vector3(size, size * 0.8, 0.04), Vector3(side * gap, y, z), c, "pele", glow)

# ================= Capítulo 1 =================

func _m_zumbi() -> void:
	var skin := Color(0.42, 0.62, 0.33)
	var h := {"perna": 0.82, "torso": Vector3(0.62, 0.62, 0.34), "cabeca": Vector3(0.48, 0.46, 0.46), "braco": Vector3(0.2, 0.66, 0.2),
		"pele": skin, "roupa": Color(0.32, 0.27, 0.5), "manga": Color(0.32, 0.27, 0.5), "calca": Color(0.22, 0.24, 0.32), "bota": Color(0.2, 0.15, 0.12), "cabeca_frente": 0.05}
	var n := humanoid(h)
	var head: Node3D = n["Cabeca"]
	eyes(head, 0.27, 0.235, 0.1, 0.09, Color(1.0, 0.85, 0.2))
	box(head, Vector3(0.24, 0.06, 0.04), Vector3(0.02, 0.1, 0.235), Color(0.15, 0.1, 0.08))   # boca torta
	box(head, Vector3(0.5, 0.12, 0.5), Vector3(0, 0.47, -0.02), Color(0.2, 0.25, 0.15), "pele") # cabelo ralo
	box(head, Vector3(0.12, 0.1, 0.04), Vector3(-0.16, 0.4, 0.235), Color(0.55, 0.15, 0.12))   # ferida
	var chest: Node3D = n["Peito"]
	box(chest, Vector3(0.26, 0.22, 0.03), Vector3(0.12, 0.3, 0.17), skin)                       # rasgo na camisa
	box(chest, Vector3(0.22, 0.03, 0.035), Vector3(0.12, 0.33, 0.175), Color(0.85, 0.82, 0.72)) # costela
	box(chest, Vector3(0.22, 0.03, 0.035), Vector3(0.12, 0.26, 0.175), Color(0.85, 0.82, 0.72))
	box(chest, Vector3(0.14, 0.12, 0.36), Vector3(-0.24, 0.02, 0.0), Color(0.32, 0.27, 0.5), "pano", 0, Vector3(0, 0, 25)) # camisa rasgada pendurada
	humanoid_anims(Vector3(-80, 0, 0), 1.15, 0.82)
	# bote: se joga pra frente
	anim("bote", 0.4, false, {
		"Base/Peito": [[0, Vector3(-10, 0, 0)], [0.15, Vector3(35, 0, 0)], [0.4, Vector3(0, 0, 0)]],
		"Base/Peito/BracoL": [[0, Vector3(-150, 0, 0)], [0.15, Vector3(-90, 0, 0)], [0.4, Vector3(-80, 0, 0)]],
		"Base/Peito/BracoR": [[0, Vector3(-150, 0, 0)], [0.15, Vector3(-90, 0, 0)], [0.4, Vector3(-80, 0, 0)]],
	})

func _m_arqueiro() -> void:
	var bone := Color(0.88, 0.86, 0.76)
	var h := {"perna": 0.85, "torso": Vector3(0.44, 0.58, 0.24), "cabeca": Vector3(0.42, 0.42, 0.42), "braco": Vector3(0.11, 0.66, 0.11),
		"pele": bone, "pele_tipo": "osso", "roupa": Color(0.12, 0.1, 0.1), "manga": bone, "calca": bone, "bota": bone, "perna_larg": 0.12}
	var n := humanoid(h)
	var chest: Node3D = n["Peito"]
	# troca o "peito" cheio por costelas: deixa o bloco escuro (vão) e põe as costelas por cima
	for i in 4:
		box(chest, Vector3(0.46, 0.05, 0.26), Vector3(0, 0.18 + i * 0.1, 0.0), bone, "osso")
	box(chest, Vector3(0.08, 0.58, 0.08), Vector3(0, 0.29, -0.08), bone, "osso")                 # coluna
	box(chest, Vector3(0.5, 0.08, 0.28), Vector3(0, 0.56, 0), bone, "osso")                       # ombros
	var head: Node3D = n["Cabeca"]
	for side in [-1, 1]:
		box(head, Vector3(0.11, 0.1, 0.04), Vector3(side * 0.1, 0.24, 0.215), Color(0.05, 0.03, 0.03))  # órbitas
		box(head, Vector3(0.05, 0.05, 0.03), Vector3(side * 0.1, 0.24, 0.235), Color(1, 0.25, 0.15), "pele", 4.0)
	box(head, Vector3(0.3, 0.05, 0.04), Vector3(0, 0.08, 0.215), Color(0.2, 0.18, 0.15))            # dentes
	box(head, Vector3(0.46, 0.1, 0.46), Vector3(0, 0.45, 0), Color(0.35, 0.22, 0.12), "pano")       # capuz rasgado
	box(head, Vector3(0.46, 0.35, 0.08), Vector3(0, 0.28, -0.22), Color(0.35, 0.22, 0.12), "pano")
	# aljava nas costas
	var q := box(chest, Vector3(0.16, 0.52, 0.16), Vector3(0.1, 0.36, -0.2), Color(0.45, 0.28, 0.15), "pano", 0, Vector3(0, 0, -18))
	for i in 3:
		box(q, Vector3(0.025, 0.2, 0.025), Vector3(-0.04 + i * 0.04, 0.34, 0), Color(0.7, 0.6, 0.45))
		box(q, Vector3(0.06, 0.06, 0.02), Vector3(-0.04 + i * 0.04, 0.45, 0), Color(0.9, 0.2, 0.15))
	# arco na mão esquerda
	var hand: Node3D = n["AntebracoL"]
	var bow := joint(hand, "Arco", Vector3(0, -0.33, 0.02))
	box(bow, Vector3(0.05, 0.36, 0.05), Vector3(0, 0, 0.08), Color(0.4, 0.25, 0.12), "pano")
	box(bow, Vector3(0.05, 0.3, 0.05), Vector3(0, 0.3, 0.02), Color(0.4, 0.25, 0.12), "pano", 0, Vector3(25, 0, 0))
	box(bow, Vector3(0.05, 0.3, 0.05), Vector3(0, -0.3, 0.02), Color(0.4, 0.25, 0.12), "pano", 0, Vector3(-25, 0, 0))
	box(bow, Vector3(0.012, 0.85, 0.012), Vector3(0, 0, -0.06), Color(0.9, 0.9, 0.85))
	humanoid_anims(Vector3(-10, 0, 0), 1.0, 0.85)
	# tiro: puxa a corda e solta
	var A := "Base/Peito/"
	anim("preparar", 0.6, true, {
		A + "BracoL": [[0, Vector3(-90, 0, -10)], [0.6, Vector3(-90, 0, -10)]],
		A + "BracoR": [[0, Vector3(-90, 0, 40)], [0.3, Vector3(-92, 0, 50)], [0.6, Vector3(-90, 0, 40)]],
		A + "BracoR/AntebracoR": [[0, Vector3(-60, 0, 0)], [0.6, Vector3(-60, 0, 0)]],
		"Base/Peito": [[0, Vector3(0, -20, 0)], [0.6, Vector3(0, -20, 0)]],
	})
	anim("atacar", 0.4, false, {
		A + "BracoL": [[0, Vector3(-90, 0, -10)], [0.4, Vector3(-10, 0, 0)]],
		A + "BracoR": [[0, Vector3(-90, 0, 40)], [0.08, Vector3(-80, 0, 70)], [0.4, Vector3(-10, 0, 0)]],
		A + "BracoR/AntebracoR": [[0, Vector3(-60, 0, 0)], [0.08, Vector3(0, 0, 0)], [0.4, Vector3(0, 0, 0)]],
		"Base/Peito": [[0, Vector3(0, -20, 0)], [0.4, Vector3(0, 0, 0)]],
	})

func _m_bruto() -> void:
	var skin := Color(0.47, 0.53, 0.37)
	var h := {"perna": 0.95, "torso": Vector3(1.25, 1.0, 0.75), "cabeca": Vector3(0.5, 0.48, 0.5), "braco": Vector3(0.42, 1.15, 0.42),
		"pele": skin, "roupa": skin, "manga": skin, "calca": Color(0.38, 0.27, 0.18), "bota": Color(0.3, 0.24, 0.2), "cabeca_frente": 0.22, "perna_larg": 0.42}
	var n := humanoid(h)
	var chest: Node3D = n["Peito"]
	chest.rotation_degrees.x = 14 # corcunda
	box(chest, Vector3(1.0, 0.45, 0.06), Vector3(0, 0.6, 0.38), skin.darkened(0.1))                 # peitoral
	box(chest, Vector3(0.7, 0.3, 0.06), Vector3(0, 0.25, 0.38), skin.darkened(0.15))                # barriga
	box(chest, Vector3(0.55, 0.3, 0.55), Vector3(-0.72, 0.95, 0), Color(0.35, 0.3, 0.28), "metal")    # ombreira
	for i in 3:
		box(chest, Vector3(0.08, 0.2, 0.08), Vector3(-0.85 + i * 0.13, 1.18, 0), Color(0.8, 0.78, 0.7), "osso")
	box(chest, Vector3(1.3, 0.1, 0.8), Vector3(0, 0.08, 0), Color(0.3, 0.2, 0.12), "pano")            # cinto
	box(chest, Vector3(0.6, 0.35, 0.06), Vector3(0.4, 0.75, -0.39), Color(0.25, 0.35, 0.2))           # musgo nas costas
	var head: Node3D = n["Cabeca"]
	eyes(head, 0.28, 0.255, 0.12, 0.08, Color(1, 0.3, 0.1))
	box(head, Vector3(0.52, 0.08, 0.1), Vector3(0, 0.36, 0.22), skin.darkened(0.3))                   # testa franzida
	for side in [-1, 1]:
		box(head, Vector3(0.07, 0.14, 0.07), Vector3(side * 0.14, 0.05, 0.27), Color(0.92, 0.9, 0.8), "osso") # presas
		var fist: Node3D = n["Antebraco" + ("L" if side < 0 else "R")]
		box(fist, Vector3(0.55, 0.45, 0.55), Vector3(0, -0.68, 0.03), skin.darkened(0.08))           # punhão
	humanoid_anims(Vector3(-15, 0, 0), 1.6, 0.95)
	# pisão: ergue os dois punhos e bate no chão
	var A := "Base/Peito/"
	anim("pisao", 0.68, false, {
		"Base/Peito": [[0, Vector3(-20, 0, 0)], [0.25, Vector3(45, 0, 0)], [0.68, Vector3(14, 0, 0)]],
		A + "BracoL": [[0, Vector3(-170, 0, -10)], [0.25, Vector3(-60, 0, -5)], [0.68, Vector3(-15, 0, 0)]],
		A + "BracoR": [[0, Vector3(-170, 0, 10)], [0.25, Vector3(-60, 0, 5)], [0.68, Vector3(-15, 0, 0)]],
	}, {"Base": [[0, Vector3(0, 0.95, 0)], [0.25, Vector3(0, 0.75, 0)], [0.68, Vector3(0, 0.95, 0)]]})

# ================= Capítulo 2 =================

func spider(sc: float, body: Color, mark: Color, eye_c: Color, extra := false) -> Dictionary:
	var n := {}
	var leg_h := 0.42 * sc
	var b := joint(rig, "Corpo", Vector3(0, leg_h, 0))
	n["Corpo"] = b
	box(b, Vector3(0.55, 0.32, 0.5) * sc, Vector3(0, 0, 0.1 * sc), body, "pele")                    # cefalotórax
	var ab := joint(b, "Abdomen", Vector3(0, 0.05 * sc, -0.15 * sc))
	box(ab, Vector3(0.75, 0.6, 0.8) * sc, Vector3(0, 0.12 * sc, -0.38 * sc), body.darkened(0.15), "pele")
	box(ab, Vector3(0.18, 0.26, 0.04) * sc, Vector3(0, 0.25 * sc, -0.0 * sc), mark, "pele", 1.5, Vector3(-30, 0, 0)) # ampulheta
	box(ab, Vector3(0.1, 0.06, 0.6) * sc, Vector3(0, 0.43 * sc, -0.4 * sc), mark.darkened(0.3))       # listra
	n["Abdomen"] = ab
	var hd := joint(b, "Cabeca", Vector3(0, 0.0, 0.35 * sc))
	box(hd, Vector3(0.36, 0.26, 0.24) * sc, Vector3(0, 0.02 * sc, 0.1 * sc), body.lightened(0.05), "pele")
	for i in 4:
		var x := (-0.12 + i * 0.08) * sc
		box(hd, Vector3(0.05, 0.05, 0.03) * sc, Vector3(x, 0.08 * sc, 0.225 * sc), eye_c, "pele", 4.0)
	for side in [-1, 1]:
		box(hd, Vector3(0.07, 0.07, 0.05) * sc, Vector3(side * 0.07 * sc, 0.0, 0.23 * sc), eye_c, "pele", 4.0)
		var fang := joint(hd, "Presa" + ("L" if side < 0 else "R"), Vector3(side * 0.08 * sc, -0.08 * sc, 0.2 * sc))
		box(fang, Vector3(0.05, 0.16, 0.05) * sc, Vector3(0, -0.07 * sc, 0.02 * sc), Color(0.85, 0.8, 0.7), "osso", 0, Vector3(15, 0, 0))
	n["Cabeca"] = hd
	for i in 4:
		for side in [-1, 1]:
			var s := "L" if side < 0 else "R"
			var z := (0.25 - i * 0.14) * sc
			var hip := joint(b, "Pata%d%s" % [i, s], Vector3(side * 0.25 * sc, 0.02 * sc, z))
			hip.rotation_degrees = Vector3(0, side * (-35 + i * 25), side * -35)
			box(hip, Vector3(0.5, 0.08, 0.08) * sc, Vector3(side * 0.25 * sc, 0, 0), body.darkened(0.05), "pele")
			var knee := joint(hip, "Joelho", Vector3(side * 0.5 * sc, 0, 0))
			knee.rotation_degrees = Vector3(0, 0, side * 95)
			box(knee, Vector3(0.62, 0.07, 0.07) * sc, Vector3(side * 0.31 * sc, 0, 0), body.darkened(0.2), "pele")
			if extra:
				box(knee, Vector3(0.12, 0.1, 0.1) * sc, Vector3(side * 0.05 * sc, 0.05 * sc, 0), mark.darkened(0.4))  # espinho
	return n

func spider_anims(sc: float, heavy := 1.0) -> void:
	var leg_h := 0.42 * sc
	var w := 0.4 * heavy
	var walk := {}
	var idle := {}
	for i in 4:
		for side in [-1, 1]:
			var s := "L" if side < 0 else "R"
			var p := "Corpo/Pata%d%s" % [i, s]
			var base := Vector3(0, side * (-35 + i * 25), side * -35)
			var ph := 0.0 if (i + (0 if side < 0 else 1)) % 2 == 0 else w / 2
			var up := base + Vector3(0, side * 18, side * -18)
			var back := base + Vector3(0, side * -18, 0)
			if ph == 0:
				walk[p] = [[0, up], [w / 2, back], [w, up]]
			else:
				walk[p] = [[0, back], [w / 2, up], [w, back]]
			idle[p] = [[0, base], [1.0, base + Vector3(0, 0, side * -4)], [2.0, base]]
	idle["Corpo/Abdomen"] = [[0, Vector3.ZERO], [1.0, Vector3(-6, 0, 0)], [2.0, Vector3.ZERO]]
	anim("parado", 2.0, true, idle, {"Corpo": [[0, Vector3(0, leg_h, 0)], [1.0, Vector3(0, leg_h - 0.02 * sc, 0)], [2.0, Vector3(0, leg_h, 0)]]})
	walk["Corpo/Abdomen"] = [[0, Vector3(0, 6, 0)], [w / 2, Vector3(0, -6, 0)], [w, Vector3(0, 6, 0)]]
	anim("andar", w, true, walk, {"Corpo": [[0, Vector3(0, leg_h, 0)], [w / 4, Vector3(0, leg_h + 0.04 * sc, 0)], [w / 2, Vector3(0, leg_h, 0)], [w * 0.75, Vector3(0, leg_h + 0.04 * sc, 0)], [w, Vector3(0, leg_h, 0)]]})
	anim("preparar", 0.3 * heavy, true, {
		"Corpo": [[0, Vector3(-22, 0, 0)], [0.15 * heavy, Vector3(-26, 0, 0)], [0.3 * heavy, Vector3(-22, 0, 0)]],
		"Corpo/Cabeca/PresaL": [[0, Vector3(0, 0, 25)], [0.15 * heavy, Vector3(0, 0, 35)], [0.3 * heavy, Vector3(0, 0, 25)]],
		"Corpo/Cabeca/PresaR": [[0, Vector3(0, 0, -25)], [0.15 * heavy, Vector3(0, 0, -35)], [0.3 * heavy, Vector3(0, 0, -25)]],
	}, {"Corpo": [[0, Vector3(0, leg_h * 0.8, 0)], [0.3 * heavy, Vector3(0, leg_h * 0.8, 0)]]})
	var at := 0.35 * heavy
	anim("atacar", at, false, {
		"Corpo": [[0, Vector3(-22, 0, 0)], [at * 0.3, Vector3(15, 0, 0)], [at, Vector3(0, 0, 0)]],
		"Corpo/Cabeca/PresaL": [[0, Vector3(0, 0, 35)], [at * 0.3, Vector3(0, 0, -10)], [at, Vector3.ZERO]],
		"Corpo/Cabeca/PresaR": [[0, Vector3(0, 0, -35)], [at * 0.3, Vector3(0, 0, 10)], [at, Vector3.ZERO]],
	}, {"Corpo": [[0, Vector3(0, leg_h * 0.8, 0)], [at * 0.3, Vector3(0, leg_h * 1.2, 0.25 * sc)], [at, Vector3(0, leg_h, 0)]]})
	_anims["bote"] = _anims["atacar"]
	anim("dano", 0.25, false, {"Corpo": [[0, Vector3.ZERO], [0.08, Vector3(-14, 0, 8)], [0.25, Vector3.ZERO]]})
	var die := {"Corpo": [[0, Vector3.ZERO], [0.6, Vector3(0, 0, 180)]]}
	anim("morrer", 0.6, false, die, {"Corpo": [[0, Vector3(0, leg_h, 0)], [0.3, Vector3(0, leg_h * 1.6, 0)], [0.6, Vector3(0, 0.22 * sc, 0)]]})

func _m_aranha() -> void:
	spider(1.0, Color(0.2, 0.17, 0.22), Color(0.85, 0.15, 0.2), Color(1, 0.2, 0.2))
	spider_anims(1.0)

func _m_matriarca() -> void:
	var n := spider(3.2, Color(0.2, 0.12, 0.24), Color(0.95, 0.2, 0.4), Color(1, 0.15, 0.3), true)
	var ab: Node3D = n["Abdomen"]
	# bolsa de ovos brilhando nas costas
	for i in 7:
		var a := TAU * i / 7.0
		box(ab, Vector3(0.22, 0.22, 0.22), Vector3(cos(a) * 0.65, 1.7 + 0.1 * sin(a * 2), -1.2 + sin(a) * 0.6), Color(1, 0.6, 0.9), "pele", 2.0)
	for i in 5:
		box(ab, Vector3(0.12, 0.45, 0.12), Vector3(-0.6 + i * 0.3, 1.95, -1.35), Color(0.12, 0.08, 0.14), "pele", 0, Vector3(-20, 0, 0)) # espinhos
	var hd: Node3D = n["Cabeca"]
	# coroa de olhos
	for i in 6:
		box(hd, Vector3(0.12, 0.12, 0.05), Vector3(-0.38 + i * 0.15, 0.48, 0.65), Color(1, 0.15, 0.3), "pele", 4.0)
	spider_anims(3.2, 1.6)
	# salto: agacha e pula
	var lh := 0.42 * 3.2
	anim("salto", 0.7, false, {"Corpo": [[0, Vector3(-10, 0, 0)], [0.35, Vector3(-25, 0, 0)], [0.7, Vector3(0, 0, 0)]]},
		{"Corpo": [[0, Vector3(0, lh * 0.7, 0)], [0.35, Vector3(0, lh * 2.5, 0)], [0.7, Vector3(0, lh, 0)]]})
	anim("teia", 0.5, false, {"Corpo/Abdomen": [[0, Vector3.ZERO], [0.2, Vector3(-40, 0, 0)], [0.5, Vector3.ZERO]],
		"Corpo": [[0, Vector3(0, 0, 0)], [0.2, Vector3(15, 0, 0)], [0.5, Vector3.ZERO]]})

func _m_ninho() -> void:
	var base := joint(rig, "Monte", Vector3.ZERO)
	var dark := Color(0.28, 0.2, 0.24)
	box(base, Vector3(1.6, 0.5, 1.5), Vector3(0, 0.25, 0), dark, "pedra")
	box(base, Vector3(1.2, 0.45, 1.1), Vector3(0, 0.7, 0), dark.lightened(0.05), "pedra")
	box(base, Vector3(0.7, 0.35, 0.7), Vector3(0, 1.05, 0), dark.lightened(0.1), "pedra")
	var eggs := joint(base, "Ovos", Vector3(0, 0, 0))
	var spots := [Vector3(0.45, 0.6, 0.45), Vector3(-0.5, 0.55, 0.3), Vector3(0.1, 0.95, 0.4), Vector3(-0.2, 0.9, -0.35), Vector3(0.5, 0.5, -0.4), Vector3(0.0, 1.25, 0.05)]
	for s in spots:
		box(eggs, Vector3(0.26, 0.32, 0.26), s, Color(1, 0.6, 0.92), "pele", 1.8)
	# teias (fios brancos translúcidos)
	var web := Color(0.92, 0.9, 0.95, 0.75)
	for i in 6:
		var a := TAU * i / 6.0
		box(base, Vector3(0.04, 0.04, 1.3), Vector3(cos(a) * 0.55, 0.85, sin(a) * 0.55), web, "pele", 0.3, Vector3(-35, rad_to_deg(-a) + 90, 0))
	box(base, Vector3(1.7, 0.03, 0.03), Vector3(0, 1.1, 0), web, "pele", 0.3, Vector3(0, 30, 20))
	box(base, Vector3(1.7, 0.03, 0.03), Vector3(0, 1.0, 0), web, "pele", 0.3, Vector3(0, -40, -15))
	anim("parado", 2.0, true, {}, {}, {"Monte/Ovos": [[0, Vector3.ONE], [1.0, Vector3(1.06, 1.08, 1.06)], [2.0, Vector3.ONE]]})
	_anims["andar"] = _anims["parado"]
	anim("preparar", 0.5, true, {}, {}, {"Monte": [[0, Vector3.ONE], [0.25, Vector3(1.08, 0.94, 1.08)], [0.5, Vector3.ONE]],
		"Monte/Ovos": [[0, Vector3.ONE], [0.25, Vector3(1.15, 1.2, 1.15)], [0.5, Vector3.ONE]]})
	anim("atacar", 0.4, false, {}, {}, {"Monte": [[0, Vector3(1.1, 0.9, 1.1)], [0.12, Vector3(0.92, 1.12, 0.92)], [0.4, Vector3.ONE]]})
	_anims["cria"] = _anims["atacar"]
	anim("dano", 0.25, false, {"Monte": [[0, Vector3.ZERO], [0.08, Vector3(0, 0, 6)], [0.25, Vector3.ZERO]]})
	anim("morrer", 0.6, false, {}, {}, {"Monte": [[0, Vector3.ONE], [0.15, Vector3(1.15, 0.9, 1.15)], [0.6, Vector3(1.3, 0.15, 1.3)]],
		"Monte/Ovos": [[0, Vector3.ONE], [0.3, Vector3(0.2, 0.2, 0.2)], [0.6, Vector3(0.01, 0.01, 0.01)]]})

# ================= Chefes =================

func _m_chefe() -> void:
	# O Guardião: cavaleiro-golem de armadura roxa e dourada com marreta
	var armor := Color(0.42, 0.25, 0.58)
	var gold := Color(0.95, 0.75, 0.22)
	var h := {"perna": 1.25, "torso": Vector3(1.6, 1.35, 0.95), "cabeca": Vector3(0.75, 0.75, 0.75), "braco": Vector3(0.5, 1.45, 0.5),
		"pele": armor.darkened(0.2), "pele_tipo": "metal", "roupa": armor, "roupa_tipo": "metal", "manga": armor, "calca": armor.darkened(0.25), "bota": Color(0.2, 0.15, 0.25), "perna_larg": 0.55}
	var n := humanoid(h)
	var chest: Node3D = n["Peito"]
	box(chest, Vector3(1.65, 0.14, 1.0), Vector3(0, 1.3, 0), gold, "metal")
	box(chest, Vector3(0.45, 0.45, 0.06), Vector3(0, 0.8, 0.49), gold, "metal")                         # brasão
	box(chest, Vector3(0.2, 0.2, 0.04), Vector3(0, 0.8, 0.52), Color(0.7, 0.2, 1.0), "pele", 3.0)       # gema
	for side in [-1, 1]:
		var sh := box(chest, Vector3(0.8, 0.4, 0.8), Vector3(side * 1.0, 1.35, 0), armor.lightened(0.08), "metal")
		box(sh, Vector3(0.82, 0.08, 0.82), Vector3(0, -0.2, 0), gold, "metal")
		box(sh, Vector3(0.12, 0.35, 0.12), Vector3(0, 0.35, 0), gold, "metal")                       # chifre da ombreira
	var head: Node3D = n["Cabeca"]
	box(head, Vector3(0.8, 0.12, 0.8), Vector3(0, 0.78, 0), gold, "metal")
	box(head, Vector3(0.6, 0.08, 0.04), Vector3(0, 0.42, 0.38), Color(0.05, 0.02, 0.08))               # viseira
	eyes(head, 0.42, 0.4, 0.15, 0.12, Color(1, 0.85, 0.2), 5.0)
	for side in [-1, 1]:
		box(head, Vector3(0.12, 0.5, 0.12), Vector3(side * 0.42, 0.95, 0), gold, "metal", 0, Vector3(0, 0, side * -25)) # chifres
	# marreta na mão direita
	var hand: Node3D = n["AntebracoR"]
	var maul := joint(hand, "Marreta", Vector3(0, -0.7, 0.1))
	box(maul, Vector3(0.14, 1.9, 0.14), Vector3(0, 0, 0.55), Color(0.35, 0.22, 0.12), "pano", 0, Vector3(90, 0, 0))
	box(maul, Vector3(0.75, 0.6, 0.6), Vector3(0, 0, 1.45), Color(0.35, 0.33, 0.4), "metal")
	box(maul, Vector3(0.8, 0.12, 0.65), Vector3(0, 0, 1.45), gold, "metal")
	humanoid_anims(Vector3(-15, 0, 0), 1.6, 1.25)
	_boss_slam()

## Pisão / golpe no chão dos chefes humanoides (ergue os braços e desce).
func _boss_slam() -> void:
	var A := "Base/Peito/"
	var lh: float = (rig.get_node("Base") as Node3D).position.y
	anim("pisao", 0.9, false, {
		"Base/Peito": [[0, Vector3(-25, 0, 0)], [0.35, Vector3(40, 0, 0)], [0.9, Vector3(0, 0, 0)]],
		A + "BracoL": [[0, Vector3(-175, 0, -10)], [0.35, Vector3(-50, 0, 0)], [0.9, Vector3(-15, 0, 0)]],
		A + "BracoR": [[0, Vector3(-175, 0, 10)], [0.35, Vector3(-50, 0, 0)], [0.9, Vector3(-15, 0, 0)]],
	}, {"Base": [[0, Vector3(0, lh, 0)], [0.35, Vector3(0, lh * 0.82, 0)], [0.9, Vector3(0, lh, 0)]]})
	anim("investida", 0.6, true, {
		"Base/Peito": [[0, Vector3(30, 0, 0)], [0.6, Vector3(30, 0, 0)]],
		A + "BracoL": [[0, Vector3(30, 0, -20)], [0.6, Vector3(30, 0, -20)]],
		A + "BracoR": [[0, Vector3(30, 0, 20)], [0.6, Vector3(30, 0, 20)]],
		"Base/PernaL": [[0, Vector3(40, 0, 0)], [0.3, Vector3(-40, 0, 0)], [0.6, Vector3(40, 0, 0)]],
		"Base/PernaR": [[0, Vector3(-40, 0, 0)], [0.3, Vector3(40, 0, 0)], [0.6, Vector3(-40, 0, 0)]],
	})
	anim("rajada", 0.6, false, {
		"Base/Peito": [[0, Vector3(-10, 0, 0)], [0.2, Vector3(-25, 0, 0)], [0.6, Vector3.ZERO]],
		A + "BracoL": [[0, Vector3(-20, 0, -20)], [0.2, Vector3(-10, 0, -100)], [0.6, Vector3(-15, 0, 0)]],
		A + "BracoR": [[0, Vector3(-20, 0, 20)], [0.2, Vector3(-10, 0, 100)], [0.6, Vector3(-15, 0, 0)]],
	})

func _m_coroado() -> void:
	# O Coroado das Cinzas: rei esquelético de manto cinza, rachaduras em brasa, coroa em chamas e cajado
	var robe := Color(0.26, 0.24, 0.28)
	var ember := Color(1.0, 0.45, 0.1)
	var bone := Color(0.82, 0.78, 0.7)
	var h := {"perna": 1.3, "torso": Vector3(1.3, 1.5, 0.8), "cabeca": Vector3(0.7, 0.72, 0.7), "braco": Vector3(0.36, 1.55, 0.36),
		"pele": bone, "pele_tipo": "osso", "roupa": robe, "manga": robe, "calca": robe.darkened(0.15), "bota": robe.darkened(0.3), "perna_larg": 0.5}
	var n := humanoid(h)
	var base: Node3D = n["Base"]
	# saia longa do manto (cobre as pernas, abre embaixo)
	box(base, Vector3(1.35, 1.2, 0.95), Vector3(0, -0.55, 0), robe, "pano")
	box(base, Vector3(1.5, 0.12, 1.05), Vector3(0, -1.15, 0), ember, "pele", 2.0)
	var chest: Node3D = n["Peito"]
	for i in 4:
		box(chest, Vector3(0.05, 0.4 + i * 0.1, 0.03), Vector3(-0.4 + i * 0.27, 0.5 + 0.1 * (i % 2), 0.41), ember, "pele", 3.0, Vector3(0, 0, 15 - i * 10)) # rachaduras
	box(chest, Vector3(1.5, 0.25, 0.95), Vector3(0, 1.45, 0), Color(0.15, 0.13, 0.16), "pano")           # gola
	box(chest, Vector3(1.6, 1.6, 0.1), Vector3(0, 0.75, -0.45), Color(0.45, 0.1, 0.1), "pano")           # capa
	var head: Node3D = n["Cabeca"]
	for side in [-1, 1]:
		box(head, Vector3(0.18, 0.15, 0.04), Vector3(side * 0.15, 0.4, 0.355), Color(0.05, 0.02, 0.02))
		box(head, Vector3(0.09, 0.08, 0.03), Vector3(side * 0.15, 0.4, 0.375), ember, "pele", 5.0)
	box(head, Vector3(0.4, 0.06, 0.04), Vector3(0, 0.14, 0.355), Color(0.25, 0.2, 0.15))
	# coroa com chamas
	box(head, Vector3(0.78, 0.18, 0.78), Vector3(0, 0.8, 0), Color(0.95, 0.72, 0.2), "metal")
	for i in 5:
		var x := -0.32 + i * 0.16
		box(head, Vector3(0.1, 0.24, 0.1), Vector3(x, 0.98, 0.36), Color(0.95, 0.72, 0.2), "metal")
		box(head, Vector3(0.12, 0.28, 0.12), Vector3(x, 1.22, 0.36 - 0.05 * (i % 2)), ember, "pele", 4.0)
	box(head, Vector3(0.5, 0.35, 0.5), Vector3(0, 1.15, 0), Color(1, 0.65, 0.15, 0.85), "pele", 3.0)
	# cajado com orbe de brasa na mão esquerda
	var hand: Node3D = n["AntebracoL"]
	var staff := joint(hand, "Cajado", Vector3(0, -0.75, 0.1))
	box(staff, Vector3(0.12, 3.2, 0.12), Vector3(0, 0.6, 0.2), Color(0.18, 0.15, 0.15), "pano")
	box(staff, Vector3(0.45, 0.45, 0.45), Vector3(0, 2.3, 0.2), ember, "pele", 5.0, Vector3(45, 45, 0))
	box(staff, Vector3(0.6, 0.1, 0.1), Vector3(0, 2.0, 0.2), Color(0.95, 0.72, 0.2), "metal")
	humanoid_anims(Vector3(-15, 0, 0), 1.5, 1.3)
	_boss_slam()
	var A := "Base/Peito/"
	anim("chuva_fogo", 0.9, false, {
		A + "BracoL": [[0, Vector3(-20, 0, 0)], [0.4, Vector3(-175, 0, 0)], [0.9, Vector3(-15, 0, 0)]],
		A + "BracoR": [[0, Vector3(-20, 0, 0)], [0.4, Vector3(-175, 0, 0)], [0.9, Vector3(-15, 0, 0)]],
		"Base/Peito": [[0, Vector3.ZERO], [0.4, Vector3(-20, 0, 0)], [0.9, Vector3.ZERO]],
	})
	_anims["espiral"] = _anims["rajada"]
