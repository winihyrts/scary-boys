extends SceneTree
## Estúdio de fotos dos modelos em blocos (precisa de janela: use xvfb-run).
## Uso (na pasta jogo/):
##   DIR=/tmp/fotos xvfb-run -a godot --rendering-driver opengl3 --script ../ferramentas/foto_mobs.gd
## Gera DIR/<id>.png (uma linha: vista do jogo, frente, topo e as poses de animação),
## DIR/mosaico.png (todas as linhas) e DIR/fila.png (fila com os mobs da Ilha 1, na escala do jogo).

const CELL := 360
const ESCALA := {"mestre_despensa": 1.45, "clone_devorador": 2.2} # escala_modelo do enemy.gd (o "scale" dos stats não mexe no modelo)
## poses: [animação, tempo, rótulo]
const POSES := {
	"rascunho": [["andar", 0.13, "andar"], ["preparar", 0.2, "preparar"], ["atacar", 0.12, "atacar"], ["dano", 0.07, "dano"], ["morrer", 0.3, "morrer"]],
	"borracha": [["andar", 0.12, "andar"], ["rolar_prep", 0.35, "rolar_prep"], ["rolar", 0.2, "rolar"], ["preparar", 0.25, "preparar"], ["atacar", 0.15, "atacar"]],
	"pincel_seco": [["andar", 0.13, "andar"], ["preparar", 0.22, "preparar"], ["atacar", 0.15, "atacar"], ["dano", 0.08, "dano"], ["morrer", 0.7, "morrer"]],
	"moldura": [["disfarce", 0.5, "disfarce"], ["surgir", 0.2, "surgir"], ["emoldurar_prep", 0.45, "emoldurar_prep"], ["emoldurar", 0.2, "emoldurar"], ["preparar", 0.22, "preparar"], ["atacar", 0.14, "atacar"]],
	"respingo": [["andar", 0.25, "andar"], ["salto_prep", 0.5, "salto_prep"], ["salto", 0.15, "salto"], ["salto", 0.44, "salto (pouso)"], ["atacar", 0.12, "atacar"], ["morrer", 0.4, "morrer"]],
	"copia_torta": [["andar", 0.15, "andar"], ["preparar", 0.22, "preparar"], ["atacar", 0.14, "atacar"], ["dano", 0.08, "dano"]],
	"apontador": [["andar", 0.12, "andar"], ["perfurar_prep", 0.5, "perfurar_prep"], ["perfurar", 0.3, "perfurar"], ["preparar", 0.25, "preparar"], ["atacar", 0.14, "atacar"]],
	"curador": [["preparar", 0.4, "preparar"], ["atacar", 0.2, "atacar"], ["pinceladas_prep", 0.4, "pinceladas_prep"], ["pinceladas", 0.25, "pinceladas"],
		["emoldurar_prep", 0.5, "emoldurar_prep"], ["emoldurar", 0.18, "emoldurar"], ["exposicao_prep", 0.5, "exposicao_prep"], ["exposicao", 0.3, "exposicao"],
		["restaurar_prep", 0.6, "restaurar_prep"], ["restaurar", 0.25, "restaurar"]],
}

var vp: SubViewport
var cam: Camera3D
var holder: Node3D
var label: Label

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var dir := OS.get_environment("DIR")
	if dir == "":
		dir = "/tmp/fotos_mobs"
	DirAccess.make_dir_recursive_absolute(dir)
	var ids: Array = ["rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador", "curador"]
	var so := OS.get_environment("SO")
	if so != "":
		ids = so.split(",")
	_studio(Vector2i(CELL, CELL))
	var rows := []
	for id in ids:
		var img := await _model_row(id)
		img.save_png("%s/%s.png" % [dir, id])
		rows.append(img)
		print("[foto] ", id)
	var w := 0
	var h := 0
	for r in rows:
		w = maxi(w, r.get_width())
		h += r.get_height()
	var mos := Image.create(w, h, false, Image.FORMAT_RGB8)
	mos.fill(Color(0.1, 0.1, 0.12))
	var y := 0
	for r in rows:
		mos.blit_rect(r, Rect2i(Vector2i.ZERO, r.get_size()), Vector2i(0, y))
		y += r.get_height()
	mos.save_png(dir + "/mosaico.png")
	if OS.get_environment("FILA") != "0":
		var fila := await _lineup()
		fila.save_png(dir + "/fila.png")
	quit()

func _studio(size: Vector2i) -> void:
	vp = SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.4
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	vp.add_child(sun)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	chao.mesh = pm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.36, 0.38, 0.34)
	chao.material_override = cm
	vp.add_child(chao)
	cam = Camera3D.new()
	cam.fov = 40
	vp.add_child(cam)
	holder = Node3D.new()
	vp.add_child(holder)
	label = Label.new()
	label.position = Vector2(6, 4)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 5)
	vp.add_child(label)

func _load(id: String) -> Node3D:
	var m: Node3D = load("res://assets/monstros/%s/%s.tscn" % [id, id]).instantiate()
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monstros/%s/config.json" % id))
	m.scale = Vector3.ONE * float(ESCALA.get(id, 1.0)) * float(cfg.get("escala", 1.0))
	m.rotation.y = PI # frente (-Z) virada pra câmera (+Z)
	return m

func _aabb(m: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

func _pose(m: Node3D, anim: String, t: float) -> void:
	var ap: AnimationPlayer = m.get_node("AnimationPlayer")
	if not ap.has_animation(anim):
		label.text += " (FALTA)"
		ap.stop()
		return
	ap.play(anim)
	ap.seek(t, true)
	ap.pause()

func _shot(text: String) -> Image:
	label.text = text
	await process_frame
	await process_frame
	await process_frame
	return vp.get_texture().get_image()

func _aim(center: Vector3, dir: Vector3, dist: float) -> void:
	cam.position = center + dir.normalized() * dist
	cam.look_at(center)

func _model_row(id: String) -> Image:
	for c in holder.get_children():
		c.free()
	var m := _load(id)
	holder.add_child(m)
	_pose(m, "parado", 0.0)
	await process_frame
	var box := _aabb(m)
	var center := box.get_center()
	var tam := maxf(box.size.y, maxf(box.size.x, box.size.z))
	var dist := tam * 1.75 + 0.6
	var shots := []
	_aim(center, Vector3(0, 17, 11), dist * 1.1)
	shots.append(await _shot(id + " · jogo"))
	_aim(center, Vector3(0.55, 0.3, 1.0), dist)
	shots.append(await _shot("frente"))
	_aim(center, Vector3(0.0, 1.0, 0.08), dist)
	shots.append(await _shot("topo"))
	for p in POSES.get(id, []):
		_pose(m, p[0], p[1])
		_aim(center, Vector3(1.0, 0.45, 0.55), dist * 1.05)
		shots.append(await _shot(p[2]))
	var row := Image.create(CELL * shots.size(), CELL, false, Image.FORMAT_RGB8)
	for i in shots.size():
		var s: Image = shots[i]
		s.convert(Image.FORMAT_RGB8)
		row.blit_rect(s, Rect2i(0, 0, CELL, CELL), Vector2i(i * CELL, 0))
	return row

func _lineup() -> Image:
	for c in holder.get_children():
		c.free()
	vp.size = Vector2i(1800, 760)
	var ids := ["catador", "faminto", "mimico", "rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador", "curador", "mestre_despensa"]
	var x := -13.0
	for id in ids:
		if not ResourceLoader.exists("res://assets/monstros/%s/%s.tscn" % [id, id]):
			continue
		var m := _load(id)
		holder.add_child(m)
		var larg := maxf(1.3, _aabb(m).size.x + 0.4)
		x += larg * 0.5
		m.position = Vector3(x, 0, 0)
		x += larg * 0.5
		_pose(m, "parado", 0.3)
	holder.position.x = -(x - 13.0) * 0.5
	_aim(Vector3(0, 1.2, 0), Vector3(0, 17, 11), (x + 13.0) * 0.72)
	cam.fov = 45
	var img := await _shot("Ilha 1 (catador, faminto, mímico) · Ilha 2 · Mestre da Despensa — câmera do jogo")
	vp.size = Vector2i(CELL, CELL)
	cam.fov = 40
	return img
