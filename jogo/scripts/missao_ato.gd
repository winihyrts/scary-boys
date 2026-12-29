extends Node3D
## Missão de um ato com mapa aberto (Ilha da Fome): objetivos em sequência, puzzles, portões, registros
## dos moradores, pontos de retorno (fogueiras) e seta que guia até o próximo objetivo.
## Os dados vêm do capítulo ("missao": areas, objetos, etapas, portoes), gerados por ferramentas/mapa_ilha_ato1.py.
## O anfitrião decide tudo; os outros recebem o estado em _sync.
##
## Tipos de etapa: ler, investigar, coletar, moradores, rastro, usar, sequencia, alavancas, chegar,
##                 chefe (o guardião do ato nasce na arena; a etapa fecha quando ele cai).
## Tipos de objeto: registro, investigar, coletar, morador, rastro, usar, lampiao, alavanca, alavanca_atalho,
##                  fogueira, deco_texto (bau e comida viram itens no chão, feitos pelo world.gd).

const CELL := 2.0
const ALCANCE := 2.6 # metros pra interagir
const GOLD := Color(1.0, 0.82, 0.3)
const FONT := preload("res://assets/ui/Bungee.ttf")

var world: Node3D
var data: Dictionary
var objs := {} # id → objeto (Dictionary)
var etapas: Array = []
var areas: Array = []
var portoes := {} # nome → [[x, y], ...]
var etapa_de := {} # id do objeto → índice da etapa

# estado (o anfitrião manda pra todos)
var step := 0
var feito := {}
var lidos := {}
var abertos := {}
var seq: Array = []
var fogo := ""
var fim := false

# visual
var _nodes := {} # id → Node3D
var _marks := {} # id → marcador flutuante
var _gate_nodes := {} # portão → {body, visual}
var _lights := {} # id → OmniLight3D
var _blades: Node3D
var _arrow: MeshInstance3D
var _target_mark: MeshInstance3D
var _t := 0.0
var _check := 0.0
var _respawn_t := -1.0
var _area_atual := -1

# HUD
var _prompt: Label
var _banner: Label
var _banner_t := 0.0
var _reader: PanelContainer
var _reader_title: Label
var _reader_sub: Label
var _reader_text: Label
var _counter: Label

func setup(w: Node3D) -> void:
	world = w
	name = "Missao"
	data = w.chapter.get("missao", {})
	etapas = data.get("etapas", [])
	areas = data.get("areas", [])
	portoes = data.get("portoes", {})
	for o in data.get("objetos", []):
		objs[str(o["id"])] = o
	for i in etapas.size():
		for o in _objs_of_step(i):
			etapa_de[str(o["id"])] = i

func _ready() -> void:
	for id in objs:
		_build_obj(objs[id])
	for gname in portoes:
		_build_gate(gname)
	_arrow = MeshInstance3D.new()
	var am := PrismMesh.new()
	am.size = Vector3(0.9, 1.3, 0.12)
	_arrow.mesh = am
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(1.0, 0.85, 0.3, 0.85)
	amat.emission_enabled = true
	amat.emission = Color(1.0, 0.7, 0.2)
	amat.emission_energy_multiplier = 1.4
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arrow.material_override = amat
	_arrow.visible = false
	add_child(_arrow)
	_target_mark = _diamond(Color(1.0, 0.85, 0.3), 0.7)
	_target_mark.visible = false
	add_child(_target_mark)
	_check_levers_done(false) # quem entra com a etapa já resolvida não vê as alavancas
	_apply_visuals()

func build_hud(root: Control) -> void:
	_act_root = Control.new()
	_act_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_act_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_root.modulate.a = 0.0
	root.add_child(_act_root)
	var veil := ColorRect.new() # faixa escura atrás do título
	veil.color = Color(0, 0, 0, 0.55)
	veil.anchor_left = 0.0; veil.anchor_right = 1.0; veil.anchor_top = 0.5; veil.anchor_bottom = 0.5
	veil.offset_top = -110; veil.offset_bottom = 110
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_root.add_child(veil)
	_act_big = Label.new()
	_act_big.add_theme_font_override("font", FONT)
	_act_big.add_theme_font_size_override("font_size", 120)
	_act_big.add_theme_constant_override("outline_size", 18)
	_act_big.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.12))
	_act_big.add_theme_color_override("font_color", Color("ffb64d"))
	_act_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_act_big.anchor_left = 0.0; _act_big.anchor_right = 1.0; _act_big.anchor_top = 0.5; _act_big.anchor_bottom = 0.5
	_act_big.offset_top = -105; _act_big.offset_bottom = 35
	_act_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_root.add_child(_act_big)
	_act_sub = Label.new()
	_act_sub.add_theme_font_override("font", FONT)
	_act_sub.add_theme_font_size_override("font_size", 34)
	_act_sub.add_theme_constant_override("outline_size", 10)
	_act_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_act_sub.add_theme_color_override("font_color", Color(0.95, 0.9, 1.0))
	_act_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_act_sub.anchor_left = 0.0; _act_sub.anchor_right = 1.0; _act_sub.anchor_top = 0.5; _act_sub.anchor_bottom = 0.5
	_act_sub.offset_top = 40; _act_sub.offset_bottom = 90
	_act_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_root.add_child(_act_sub)
	_counter = Label.new()
	_counter.add_theme_font_size_override("font_size", 16)
	_counter.add_theme_constant_override("outline_size", 6)
	_counter.add_theme_color_override("font_outline_color", Color.BLACK)
	_counter.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	_counter.position = Vector2(20, 74)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# objetivo no canto superior esquerdo (sem seta guiando: o texto já diz o que fazer)
	if world._team:
		world._team.position = Vector2(20, 104) # lista do grupo desce: o objetivo fica no canto
	if world._objective:
		var ob: Label = world._objective
		ob.set_anchors_preset(Control.PRESET_TOP_LEFT)
		ob.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ob.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ob.position = Vector2(20, 14)
		ob.size = Vector2(620, 0)
		ob.custom_minimum_size = Vector2(620, 0)
	_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_counter)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.add_theme_constant_override("outline_size", 8)
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_color_override("font_color", GOLD)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.position = Vector2(-400, 150)
	_prompt.size = Vector2(800, 40)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_prompt)
	_banner = Label.new()
	_banner.add_theme_font_override("font", FONT)
	_banner.add_theme_font_size_override("font_size", 44)
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_banner.add_theme_color_override("font_color", Color(1.0, 0.9, 0.65))
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.position = Vector2(-600, -200)
	_banner.size = Vector2(1200, 60)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	root.add_child(_banner)
	# leitor de registros e pistas
	_reader = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.93, 0.87, 0.72, 0.97)
	st.border_color = Color(0.45, 0.3, 0.15)
	st.set_border_width_all(4)
	st.set_corner_radius_all(6)
	st.content_margin_left = 34
	st.content_margin_right = 34
	st.content_margin_top = 24
	st.content_margin_bottom = 20
	_reader.add_theme_stylebox_override("panel", st)
	_reader.set_anchors_preset(Control.PRESET_CENTER)
	_reader.custom_minimum_size = Vector2(760, 0)
	_reader.position = Vector2(-380, -260)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_reader.add_child(box)
	_reader_sub = Label.new()
	_reader_sub.add_theme_font_size_override("font_size", 15)
	_reader_sub.add_theme_color_override("font_color", Color(0.45, 0.32, 0.18))
	box.add_child(_reader_sub)
	_reader_title = Label.new()
	_reader_title.add_theme_font_override("font", FONT)
	_reader_title.add_theme_font_size_override("font_size", 28)
	_reader_title.add_theme_color_override("font_color", Color(0.3, 0.18, 0.08))
	box.add_child(_reader_title)
	_reader_text = Label.new()
	_reader_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reader_text.custom_minimum_size = Vector2(690, 0)
	_reader_text.add_theme_font_size_override("font_size", 19)
	_reader_text.add_theme_color_override("font_color", Color(0.18, 0.12, 0.07))
	box.add_child(_reader_text)
	var hint := Label.new()
	hint.text = "[%s] ou clique para fechar" % Data.key_name("interagir")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.45, 0.32, 0.18))
	box.add_child(hint)
	_reader.visible = false
	_reader.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_reader.visible = false)
	root.add_child(_reader)
	_update_texts()

# ---------- Consultas ----------

var _closed_cache := {}
var _closed_key := -1
var _gates_ver := 0 # muda sempre que um portão abre ou fecha (o cache de células fechadas se refaz)

## Célula de portão fechado (conta como parede pros monstros e pro mapa).
func closed_cell(x: int, y: int) -> bool:
	if _closed_key != _gates_ver:
		_closed_key = _gates_ver
		_closed_cache.clear()
		for gname in portoes:
			if not abertos.has(gname):
				for c in portoes[gname]:
					_closed_cache[Vector2i(int(c[0]), int(c[1]))] = true
	return _closed_cache.has(Vector2i(x, y))

## Algum herói (vivo ou caído) dentro do retângulo de um portão?
func _someone_in_gate(gname: String) -> bool:
	var cells := {}
	for c in portoes.get(gname, []):
		cells[Vector2i(int(c[0]), int(c[1]))] = true
	for pl in get_tree().get_nodes_in_group("players"):
		var p3: Vector3 = (pl as Node3D).global_position
		for dx in [-0.4, 0.4]:
			for dz in [-0.4, 0.4]:
				if cells.has(Vector2i(floori((p3.x + dx) / CELL), floori((p3.z + dz) / CELL))):
					return true
	return false

func _objs_of_step(i: int) -> Array:
	var st: Dictionary = etapas[i]
	var out := []
	match str(st["tipo"]):
		"ler", "usar":
			if objs.has(str(st["alvo"])):
				out.append(objs[str(st["alvo"])])
		"sequencia":
			for id in st["ordem"]:
				out.append(objs[str(id)])
		"alavancas", "investigar", "coletar", "moradores", "rastro", "girar":
			for id in objs:
				if str(objs[id].get("grupo", "")) == str(st.get("grupo", "")):
					out.append(objs[id])
	return out

func area_name(i: int) -> String:
	return str(areas[i]["nome"]) if i >= 0 and i < areas.size() else ""

func area_at(pos: Vector3) -> int:
	var cx := int(pos.x / CELL)
	var cy := int(pos.z / CELL)
	for i in areas.size(): # retângulos extras primeiro (pedaços de uma área dentro do retângulo de outra)
		for r in areas[i].get("extra", []):
			if cx >= int(r[0]) and cx <= int(r[2]) and cy >= int(r[1]) and cy <= int(r[3]):
				return i
	for i in areas.size():
		var r: Array = areas[i]["rect"]
		if cx >= int(r[0]) and cx <= int(r[2]) and cy >= int(r[1]) and cy <= int(r[3]):
			return i
	return -1

func cell_pos(o: Dictionary) -> Vector3:
	return world._cell_center(Vector2i(int(o["cel"][0]), int(o["cel"][1])))

func current() -> Dictionary:
	return etapas[step] if step < etapas.size() else {}

func _group_count(grupo: String) -> Array:
	var n := 0
	var total := 0
	for id in objs:
		if str(objs[id].get("grupo", "")) == grupo:
			total += 1
			if feito.has(id):
				n += 1
	return [n, total]

func _step_done(i: int) -> bool:
	var st: Dictionary = etapas[i]
	match str(st["tipo"]):
		"ler": return lidos.has(str(st["alvo"]))
		"usar": return feito.has(str(st["alvo"]))
		"investigar", "coletar", "moradores":
			return int(_group_count(str(st["grupo"]))[0]) >= int(st.get("n", 1))
		"rastro":
			var c: Array = _group_count(str(st["grupo"]))
			return int(c[0]) >= int(c[1])
		"sequencia", "chegar", "chefe": return feito.has(str(st["id"]))
		"girar":
			for o in _objs_of_step(i):
				if giro(str(o["id"])) != int(o["alvo"]):
					return false
			return true
		"alavancas":
			for gname in st["portoes"]:
				if not abertos.has(str(gname)):
					return false
			return true
	return false

## Pra onde o espantalho olha (0 norte, 1 leste, 2 sul, 3 oeste).
func giro(id: String) -> int:
	return int(feito.get("giro:" + id, int(objs[id].get("inicio", 0)))) % 4

@rpc("authority", "reliable")
func _ring(id: String) -> void:
	Som.play("abrir_bau", cell_pos(objs[id]), 1.0, 0.0)
	var n: Node3D = _nodes.get(id)
	var bell := n.get_node_or_null("Sino") as Node3D if n else null
	if bell:
		var tw := create_tween()
		tw.tween_property(bell, "rotation:z", 0.6, 0.12)
		tw.tween_property(bell, "rotation:z", -0.45, 0.22)
		tw.tween_property(bell, "rotation:z", 0.0, 0.3)

## Etapa das alavancas resolvida: na hora, as alavancas fazem a animação final e vão embora;
## quem entrar depois (ou renascer) já encontra o lugar vazio.
func _check_levers_done(animar: bool) -> void:
	for i in etapas.size():
		if str(etapas[i]["tipo"]) != "alavancas" or _levers_gone.has(i) or not (i < step or _step_done(i)):
			continue
		_levers_gone[i] = true
		if animar and _nodes.size() > 0:
			var k := 0
			for o in _objs_of_step(i):
				_lever_finale(str(o["id"]), k)
				k += 1

## Animação final: as luzes piscam verdes, a haste trava lá embaixo, a alavanca afunda no chão girando e some.
func _lever_finale(id: String, order: int) -> void:
	var n: Node3D = _nodes.get(id)
	if n == null:
		return
	_lever_busy[id] = true
	var stick := n.get_node_or_null("Haste") as Node3D
	var panel := n.get_node_or_null("Painel") as Node3D
	var base := n.position
	var tw := create_tween()
	tw.tween_interval(1.0 + order * 0.25) # espera a última puxada terminar; uma depois da outra
	if panel:
		for blink in 3:
			tw.tween_callback(func():
				for lamp in panel.get_children():
					if lamp is MeshInstance3D and str(lamp.name).begins_with("Luz_"):
						(lamp as MeshInstance3D).material_override = _mat(Color(0.6, 1.0, 0.6), 4.0))
			tw.tween_interval(0.12)
			tw.tween_callback(func():
				for lamp in panel.get_children():
					if lamp is MeshInstance3D and str(lamp.name).begins_with("Luz_"):
						(lamp as MeshInstance3D).material_override = _mat(Color(0.3, 1.0, 0.35), 1.2))
			tw.tween_interval(0.12)
	if stick:
		tw.tween_property(stick, "rotation:x", 1.05, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Som.play("abrir_bau", n.global_position, 0.75, 0.0)
		world.fx_named("poof", n.global_position + Vector3(0, 0.8, 0), 1.2, Color(1.0, 0.85, 0.4), 0.45)
		world.shake(0.06, n.global_position))
	tw.tween_interval(0.35)
	tw.tween_property(n, "position:y", base.y - 1.6, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "rotation:y", n.rotation.y + PI, 0.7)
	tw.parallel().tween_property(n, "scale", Vector3(0.6, 0.6, 0.6), 0.7)
	tw.tween_callback(func():
		world.fx_named("poof", base + Vector3(0, 0.3, 0), 1.4, Color(0.6, 0.5, 0.4), 0.5)
		n.position = base
		n.scale = Vector3.ONE
		_lever_busy.erase(id)
		_apply_visuals())

## Ato da etapa (1 se o capítulo não tem atos).
func ato_de(i: int) -> int:
	if i < 0 or etapas.is_empty():
		return 1
	return int(etapas[mini(i, etapas.size() - 1)].get("ato", 1))

func _act_title(n: int) -> String:
	for a in world.chapter.get("atos", []):
		if int(a["n"]) == n:
			return str(a["titulo"])
	return ""

## Título grande do ato: aparece suave, fica um pouco e some suave.
func show_act(n: int) -> void:
	_act_shown = n
	Data.marcar_ato(str(world.chapter.get("id", "")), n)
	if _act_root == null:
		return
	_act_big.text = "ATO %d" % n
	_act_sub.text = _act_title(n)
	_act_big.scale = Vector2.ONE
	_act_big.pivot_offset = Vector2(_act_big.size.x / 2.0, 70)
	var tw := create_tween()
	_act_root.modulate.a = 0.0
	_act_big.scale = Vector2(1.25, 1.25)
	tw.tween_property(_act_root, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_act_big, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6)
	tw.tween_property(_act_root, "modulate:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	Som.play("abrir_bau", world.local_player.global_position if world.local_player else Vector3.ZERO, 0.5, 0.0)

## Quem já venceu o Ato 1 recomeça direto no Ato 2, no quintal dos fundos do celeiro (só o anfitrião decide).
func resume_saved_act() -> void:
	if not Net.is_host():
		return
	var salvo := Data.ato_salvo(str(world.chapter.get("id", "")))
	if salvo < 2 or step > 0:
		return
	var alvo := -1
	for i in etapas.size():
		if ato_de(i) >= salvo:
			alvo = i
			break
	if alvo <= 0:
		return
	for i in alvo:
		for gname in etapas[i].get("abre", []):
			abertos[str(gname)] = true
		if str(etapas[i]["tipo"]) == "alavancas":
			for gname in etapas[i]["portoes"]:
				abertos[str(gname)] = true
		feito[str(etapas[i]["id"])] = true
	step = alvo
	_gates_ver += 1
	# ponto de retorno: a fogueira mais perto da volta do ato
	var volta: Array = []
	for a in world.chapter.get("atos", []):
		if int(a["n"]) == salvo:
			volta = a.get("volta", [])
	if not volta.is_empty():
		var vp: Vector3 = world._cell_center(Vector2i(int(volta[0]), int(volta[1])))
		var best := 1e9
		for id in objs:
			if str(objs[id]["tipo"]) == "fogueira" and ato_de(etapa_ato_area(objs[id])) >= salvo:
				var d: float = cell_pos(objs[id]).distance_to(vp)
				if d < best:
					best = d
					fogo = id

## Etapa de referência de um objeto solto (pela área): usada pra saber de que ato ele é.
func etapa_ato_area(o: Dictionary) -> int:
	var c := Vector2i(int(o["cel"][0]), int(o["cel"][1]))
	for i in etapas.size():
		var a: int = int(etapas[i]["area"])
		if a < areas.size():
			var r: Array = areas[a]["rect"]
			if c.x >= int(r[0]) and c.x <= int(r[2]) and c.y >= int(r[1]) and c.y <= int(r[3]):
				return i
	return 0

## Animação da alavanca: a haste desce com tranco, volta um pouco, faísca e "clanc". Nada some de repente.
var _lever_side := {} # id -> lado em que a haste ficou (a de portões alterna a cada puxada)
var _act_root: Control # título grande "ATO 2" quando o ato muda
var _act_big: Label
var _act_sub: Label
var _act_shown := 0
var _bridge_seen := {} # pontes já mostradas uma vez (a primeira vez só posiciona)
var _levers_gone := {} # etapa das alavancas resolvida: as alavancas já foram embora
var _lever_busy := {} # id -> animação rodando (o _apply_visuals não mexe na haste)
func _pull_lever(id: String) -> void:
	var n: Node3D = _nodes.get(id)
	var stick := n.get_node_or_null("Haste") as Node3D if n else null
	if stick == null:
		return
	var o: Dictionary = objs[id]
	var to: float
	if str(o["tipo"]) in ["alavanca_atalho", "farol"]:
		to = 0.6
	else:
		_lever_side[id] = not _lever_side.get(id, false)
		to = 0.6 if _lever_side[id] else -0.6
	_lever_busy[id] = true
	var from := stick.rotation.x
	var tw := create_tween()
	tw.tween_property(stick, "rotation:x", from - signf(to - from) * 0.18, 0.12).set_trans(Tween.TRANS_SINE) # pega impulso
	tw.tween_property(stick, "rotation:x", to + signf(to - from) * 0.15, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Som.play("abrir_bau", n.global_position, 0.9, 0.0)
		world.fx_named("poof", n.global_position + Vector3(0, 1.0, 0), 0.8, Color(1.0, 0.8, 0.4), 0.35)
		world.shake(0.08, n.global_position))
	tw.tween_property(stick, "rotation:x", to, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _lever_busy.erase(id))
	# a base dá um tranquinho
	var base_y := n.position.y
	var tw2 := create_tween()
	tw2.tween_interval(0.34)
	tw2.tween_property(n, "position:y", base_y - 0.06, 0.05)
	tw2.tween_property(n, "position:y", base_y, 0.15)

## Próxima migalha do rastro (a de menor ordem que falta).
func _next_trail(grupo: String) -> String:
	var best := ""
	var best_o := 9999
	for id in objs:
		var o: Dictionary = objs[id]
		if str(o.get("grupo", "")) == grupo and not feito.has(id) and int(o.get("ordem", 0)) < best_o:
			best_o = int(o["ordem"])
			best = id
	return best

## Dá pra mexer nesse objeto agora? (mesma área da etapa atual, ou etapa que já passou)
func _allowed(id: String) -> bool:
	var o: Dictionary = objs[id]
	var tipo := str(o["tipo"])
	if tipo in ["registro", "deco_texto", "alavanca_atalho", "fogueira", "bau", "farol"]:
		return true
	if not etapa_de.has(id):
		return false
	var i: int = etapa_de[id]
	if i <= step:
		return true
	var cur: Dictionary = current()
	return not cur.is_empty() and int(etapas[i]["area"]) == int(cur["area"]) and tipo in ["investigar", "coletar", "morador", "rastro"]

func _interactable(id: String) -> bool:
	var o: Dictionary = objs[id]
	match str(o["tipo"]):
		"registro", "deco_texto": return true
		"bau": return not feito.has(id)
		"fogueira": return false
		"alavanca_atalho": return not abertos.has(str(o["portao"]))
		"farol": return not feito.has(id)
		"investigar", "coletar", "morador", "usar":
			return not feito.has(id)
		"rastro":
			return not feito.has(id) and _next_trail(str(o["grupo"])) == id
		"lampiao", "sino":
			return not feito.has(str(etapas[etapa_de[id]]["id"])) if etapa_de.has(id) else false
		"espantalho":
			return etapa_de.has(id) and not _step_done(etapa_de[id])
		"alavanca":
			return etapa_de.has(id) and not _step_done(etapa_de[id])
	return false

## O que está mais perto do jogador pra apertar F.
func nearest(pos: Vector3) -> String:
	var best := ""
	var best_d := ALCANCE
	for id in objs:
		if not _interactable(id):
			continue
		var d := Vector2(pos.x, pos.z).distance_to(Vector2(cell_pos(objs[id]).x, cell_pos(objs[id]).z))
		if d < best_d:
			best_d = d
			best = id
	return best

# ---------- Interação ----------

const VERBO := {"registro": "Ler", "deco_texto": "Ler", "investigar": "Investigar", "coletar": "Pegar", "morador": "Falar com",
	"rastro": "Examinar", "usar": "Usar", "lampiao": "Acender", "sino": "Tocar", "espantalho": "Girar", "alavanca": "Puxar", "alavanca_atalho": "Puxar", "farol": "Puxar", "bau": "Abrir"}

func interact() -> void:
	if _reader and _reader.visible:
		_reader.visible = false
		return
	var p: Node3D = world.local_player if is_instance_valid(world.local_player) else null
	if not is_instance_valid(p) or p.downed:
		return
	var id := nearest(p.position)
	if id == "":
		return
	var o: Dictionary = objs[id]
	match str(o["tipo"]):
		"registro":
			var novo := not Data.tem_registro(id)
			Data.marcar_registro(id)
			_read(str(o["nome"]), "Registro secreto %d de %d · %s%s" % [int(o.get("numero", 0)), objs.values().filter(func(r): return str(r["tipo"]) == "registro").size(), str(o.get("local", "")), "  ·  NOVO!" if novo else ""], str(o["texto"]))
		"deco_texto":
			_read(str(o["nome"]), "", str(o["texto"]))
			return
	Net.call_host(self, "_request", [id])

func _read(title: String, sub: String, text: String) -> void:
	if _reader == null:
		return
	_reader_title.text = title
	_reader_sub.text = sub
	_reader_sub.visible = sub != ""
	_reader_text.text = text
	_reader.visible = true
	Som.play("pegar", null, 0.6)

func reading() -> bool:
	return _reader != null and _reader.visible

@rpc("any_peer", "reliable")
func _request(id: String) -> void:
	if not Net.is_host() or fim or not objs.has(id):
		return
	var who := Net.sender_id()
	var o: Dictionary = objs[id]
	var tipo := str(o["tipo"])
	if not _interactable(id):
		return
	var msg := ""
	var reader := false
	if not _allowed(id):
		var cur: Dictionary = current()
		Net.call_peer(self, who, "_feedback", ["Ainda não... Objetivo: %s" % str(cur.get("texto", "")), "", false])
		return
	_ambush_object(id, o)
	match tipo:
		"bau":
			feito[id] = true
			for pl in get_tree().get_nodes_in_group("players"):
				if int(pl.peer_id) == who or (who == 0 and int(pl.peer_id) == Net.my_id()):
					Net.call_peer(pl, int(pl.peer_id), "receive_item", [Itens.roll(world.chapter_index + 1, world.team_luck())])
			Net.call_all(world, "fx_named", ["bau_abrir", cell_pos(o) + Vector3(0, 0.6, 0), 1.4, Color(1, 0.8, 0.3, 0.9), 0.6])
			if o.get("mimico", false):
				# era isca: o Mímico de Banquete pula de trás do baú
				var e = world.spawn_enemy(str(data.get("mimico", "mimico")), cell_pos(o) + Vector3(1.0, 0, 0.6), world._hp_scale, {"surge": true})
				if e:
					e.aggro = true
				msg = "Tinha um MÍMICO escondido junto do baú!"
		"registro":
			lidos[id] = true
		"investigar", "morador":
			feito[id] = true
			msg = str(o.get("texto", ""))
			reader = true
		"coletar":
			feito[id] = true
			var c: Array = _group_count(str(o["grupo"]))
			msg = "%s (%d/%d) — %s" % [str(o["nome"]), c[0], c[1], str(o.get("texto", ""))]
		"rastro":
			feito[id] = true
			msg = str(o.get("texto", ""))
		"usar":
			if etapa_de.get(id, 999) != step:
				Net.call_peer(self, who, "_feedback", ["Ainda não dá. Objetivo: %s" % str(current().get("texto", "")), "", false])
				return
			feito[id] = true
			msg = str(o.get("texto", ""))
		"alavanca_atalho":
			abertos[str(o["portao"])] = true
			_gates_ver += 1
			msg = str(o.get("texto", ""))
		"farol":
			feito[id] = true # easter egg: acende a lanterna e o fantasma gigante sobe do mar
			msg = str(o.get("texto", ""))
		"espantalho":
			if etapa_de[id] != step:
				Net.call_peer(self, who, "_feedback", ["Uma estátua pesada. Ainda não dá pra saber pra onde ela deveria olhar..." if str(o.get("visual", "")) == "estatua" else "Um espantalho velho, virado de costas pro moinho...", "", false])
				return
			var d := (giro(id) + 1) % 4
			feito["giro:" + id] = d
			var certos := 0
			for o2 in _objs_of_step(step):
				if giro(str(o2["id"])) == int(o2["alvo"]):
					certos += 1
			msg = "O espantalho range e gira. (%d de %d olhando pro moinho)" % [certos, _objs_of_step(step).size()]
			if certos == _objs_of_step(step).size():
				msg = str(etapas[step].get("fim", "Os três espantalhos encaram o moinho. Lá no alto, a trava do eixo solta com um estalo!"))
		"lampiao", "sino":
			var st: Dictionary = etapas[etapa_de[id]]
			var sino := tipo == "sino"
			if etapa_de[id] != step:
				Net.call_peer(self, who, "_feedback", ["Um sino velho. Deve ter um jeito certo de tocar..." if sino else "Um lampião apagado. Deve haver uma ordem certa pra acender...", "", false])
				return
			if id in seq:
				return
			seq.append(id)
			var ordem: Array = st["ordem"]
			if str(ordem[seq.size() - 1]) != id:
				seq.clear()
				msg = str(st.get("erro", "O som se perde... essa não era a ordem certa." if sino else "Os lampiões se apagam... essa não era a ordem certa."))
			elif seq.size() == ordem.size():
				feito[str(st["id"])] = true
				msg = str(st.get("fim", "Os três sinos ecoam pela vila. A porta da adega destranca!" if sino else "Os quatro lampiões brilham juntos. Um mecanismo estala no portão dos fundos!"))
			else:
				msg = "%s: %s (%d/%d)." % [str(o["nome"]), "Blém!" if sino else "aceso", seq.size(), ordem.size()]
			if sino:
				Net.call_all(self, "_ring", [id])
		"alavanca":
			var mexeu := []
			var emperrou := []
			for gname in o["alterna"]:
				var gn := str(gname)
				if abertos.has(gn) and _someone_in_gate(gn):
					emperrou.append(gn) # tem gente no vão: o portão emperra e não fecha em cima de ninguém
					continue
				_gates_ver += 1
				if abertos.has(gn):
					abertos.erase(gn)
				else:
					abertos[gn] = true
				mexeu.append(gn)
			var partes: Array = mexeu.map(func(g): return "%s %s" % [GATE_NAMES.get(g, g), "abriu" if abertos.has(g) else "fechou"])
			partes += emperrou.map(func(g): return "%s emperrou (tem alguém no vão)" % GATE_NAMES.get(g, g))
			msg = "Clanc! %s" % ", ".join(partes)
			_ambush_lever(id, o, mexeu)
	_advance()
	_broadcast(id, msg, reader, who)

## ---------- Emboscadas do Ato 1 (alavancas e pontes) ----------
## Na 1ª puxada de cada alavanca, a turma da despensa sai do mato em volta de quem puxou.
## Na 1ª vez que cada ponte levadiça desce, um bando maior espera do outro lado (sai quando a ponte encosta no chão).
const EMBOSCADA_ALAVANCA := ["faminto", "faminto", "ladrao", "padeiro"]
const EMBOSCADA_PONTE := ["faminto", "faminto", "catador", "catador", "cozinheiro", "guardiao_despensa"]
const PONTE_DESCE := 1.6 # s até a ponte encostar no chão (animação em _apply_visuals)
var _emboscou := {} # alavancas e pontes que já soltaram a emboscada (só no host)

func _ambush_lever(id: String, o: Dictionary, mexeu: Array) -> void:
	if not Net.is_host() or ato_de(etapa_de.get(id, 0)) != 1:
		return
	if not _emboscou.has(id):
		_emboscou[id] = true
		world._spring_ambush(cell_pos(o), data.get("emboscada_alavanca", EMBOSCADA_ALAVANCA), "EMBOSCADA NA ALAVANCA!", 3.0, 6.0)
	for gname in mexeu:
		_ambush_bridge(str(gname))

func _ambush_bridge(g: String) -> void:
	if not Net.is_host() or not abertos.has(g) or not PONTES.has(g) or g.begins_with("ponte_velha") or _emboscou.has(g):
		return
	_emboscou[g] = true
	var spot := _gate_center(g)
	get_tree().create_timer(PONTE_DESCE).timeout.connect(func():
		if is_inside_tree() and abertos.has(g):
			world._spring_ambush(spot, data.get("emboscada_ponte", EMBOSCADA_PONTE), "EMBOSCADA NA PONTE!", 2.5, 6.0))

## Emboscada marcada no próprio objeto (Ilha 2): na 1ª vez que alguém mexe nele, o bando sai em volta.
func _ambush_object(id: String, o: Dictionary) -> void:
	if not Net.is_host() or not o.has("emboscada") or _emboscou.has(id):
		return
	_emboscou[id] = true
	var lista: Array = o["emboscada"]
	var spot := cell_pos(o)
	get_tree().create_timer(0.6).timeout.connect(func():
		if is_inside_tree():
			world._spring_ambush(spot, lista, str(o.get("emboscada_aviso", "EMBOSCADA!")), 3.0, 7.0))

func _gate_center(gname: String) -> Vector3:
	var soma := Vector3.ZERO
	var cells: Array = portoes.get(gname, [])
	for c in cells:
		soma += world._cell_center(Vector2i(int(c[0]), int(c[1])))
	return soma / max(1, cells.size())

## Avança as etapas que já estão cumpridas.
func _advance() -> void:
	while step < etapas.size() and _step_done(step):
		for gname in etapas[step].get("abre", []):
			abertos[str(gname)] = true
			_gates_ver += 1
			if ato_de(step) == 1:
				_ambush_bridge(str(gname)) # a ponte do mecanismo e o portão do celeiro também
		step += 1
		seq.clear() # sequência (sinos/lampiões) é de uma etapa só: não passa pra próxima
		if step >= etapas.size():
			fim = true
		elif str(etapas[step]["tipo"]) == "chefe" and Net.is_host():
			var c: Array = etapas[step]["cel"]
			world.spawn_mission_boss(str(etapas[step].get("chefe", data.get("chefe", "dono_despensa"))), Vector2i(int(c[0]), int(c[1]))) # cada ato tem o seu guardião

func _broadcast(id := "", msg := "", reader := false, who := 0) -> void:
	Net.call_all(self, "_sync", [step, feito, lidos, abertos, seq, fogo, fim, id, msg, reader, who])
	if fim and world.has_method("_end_mission_later"):
		world._end_mission_later(true)

@rpc("authority", "reliable")
func _sync(s: int, f: Dictionary, l: Dictionary, a: Dictionary, sq: Array, fg: String, fm: bool, id: String, msg: String, reader: bool, who: int) -> void:
	var old_step := step
	var old_open := abertos.duplicate()
	step = s
	feito = f
	lidos = l
	abertos = a
	_gates_ver += 1
	seq = sq
	fogo = fg
	fim = fm
	if objs.has(id) and str(objs[id]["tipo"]) in ["alavanca", "alavanca_atalho", "farol"]:
		_pull_lever(id)
	if objs.has(id) and str(objs[id]["tipo"]) == "farol" and world.terreno_node and world.terreno_node.has_method("acender_farol"):
		world.terreno_node.acender_farol(true)
	var ato_agora := ato_de(step)
	if not fim and ato_agora > 1 and ato_agora != _act_shown:
		show_act(ato_agora) # o ato mudou (ou recomeçou no ato salvo): título grande
	elif _act_shown == 0:
		_act_shown = ato_agora
	_check_levers_done(objs.has(id) and str(objs[id]["tipo"]) == "alavanca") # só anima na puxada que resolveu
	_apply_visuals()
	for gname in abertos:
		if not old_open.has(gname):
			_open_gate_fx(gname)
	if msg != "":
		var o: Dictionary = objs.get(id, {})
		if reader and who == Net.my_id():
			_read(str(o.get("nome", "")), "", msg)
		else:
			world.show_toast(msg, 4.0)
	if step > old_step and step < etapas.size() + 1:
		Som.play("subir_nivel", null, 0.6)
		if step < etapas.size():
			world.show_toast("Objetivo concluído! Agora: %s" % str(etapas[step]["texto"]), 4.5)
	_update_texts()

@rpc("any_peer", "reliable")
func _feedback(text: String, _a: String, _b: bool) -> void:
	world.show_toast(text, 3.0)

## Manda o estado pra quem acabou de entrar.
func send_state() -> void:
	if Net.is_host():
		_broadcast()

# ---------- Laço ----------

func _process(delta: float) -> void:
	_t += delta
	var p: Node3D = world.local_player if is_instance_valid(world.local_player) else null
	# animações
	for id in _marks:
		var m: Node3D = _marks[id]
		if m.visible:
			m.rotation.y += delta * 2.0
			m.position.y = 2.3 + 0.2 * sin(_t * 3.0 + float(id.hash() % 10))
	if _blades and feito.has("comporta"):
		_blades.rotation.z += delta * 1.2
	for id in _lights:
		var l: OmniLight3D = _lights[id]
		if l.visible:
			l.light_energy = l.get_meta("base", 1.5) * (0.85 + 0.15 * sin(_t * 9.0 + id.length()))
	if _banner_t > 0:
		_banner_t -= delta
		_banner.modulate.a = clampf(min(_banner_t, 3.5 - _banner_t) * 1.5, 0.0, 1.0)
	if is_instance_valid(p):
		var near := nearest(p.position) if not p.downed else ""
		if _prompt:
			if near != "" and not reading():
				var o: Dictionary = objs[near]
				_prompt.text = "[%s] %s: %s" % [Data.key_name("interagir"), VERBO.get(str(o["tipo"]), "Usar"), str(o["nome"])]
			else:
				_prompt.text = ""
		var a := area_at(p.position)
		if a != _area_atual and a >= 0:
			_area_atual = a
			if _banner:
				_banner.text = area_name(a).to_upper()
				_banner_t = 3.5
				Som.play("portal", null, 0.4)
		pass # sem seta: o objetivo fica escrito no canto superior esquerdo
	if Net.is_host() and not fim and world._started:
		_check -= delta
		if _check <= 0:
			_check = 0.4
			_host_check()
		if _respawn_t >= 0:
			_respawn_t -= delta
			if _respawn_t < 0:
				_respawn_all()

## Fogueira cura: quem fica perto de qualquer fogueira recupera vida aos poucos (10% da vida máxima por segundo).
const FOGUEIRA_RAIO := 4.5 # metros
const FOGUEIRA_CURA := 0.10 # da vida máxima, por segundo
var _fogo_cura_t := 0.0
func _fogueira_cura(players: Array) -> void:
	for pl in players:
		if pl.downed or pl.hp >= pl.max_hp:
			continue
		for id in objs:
			if str(objs[id]["tipo"]) == "fogueira" and (feito.has(id) or fogo == id) and pl.position.distance_to(cell_pos(objs[id])) <= FOGUEIRA_RAIO: # só fogueira acesa
				Net.call_peer(pl, pl.peer_id, "heal", [maxf(1.0, pl.max_hp * FOGUEIRA_CURA)])
				break

func _host_check() -> void:
	var changed := false
	var players := world.get_tree().get_nodes_in_group("players")
	_fogo_cura_t += 0.4
	if _fogo_cura_t >= 1.0:
		_fogo_cura_t = 0.0
		_fogueira_cura(players)
	for id in objs:
		var o: Dictionary = objs[id]
		if str(o["tipo"]) != "fogueira" or fogo == id or feito.has(id):
			continue
		for pl in players:
			if not pl.downed and pl.position.distance_to(cell_pos(o)) < 3.2:
				feito[id] = true
				fogo = id
				Net.call_all(self, "_sync", [step, feito, lidos, abertos, seq, fogo, fim, id, "Ponto de retorno salvo: %s (fique perto do fogo pra recuperar vida)" % str(o["nome"]), false, 0])
				break
	var cur: Dictionary = current()
	if not cur.is_empty() and str(cur["tipo"]) == "chegar":
		var r: Array = cur["rect"]
		for pl in players:
			var cx := int(pl.position.x / CELL)
			var cy := int(pl.position.z / CELL)
			if not pl.downed and cx >= int(r[0]) and cx <= int(r[2]) and cy >= int(r[1]) and cy <= int(r[3]):
				feito[str(cur["id"])] = true
				changed = true
				break
	if changed:
		_advance()
		_broadcast()

## O guardião do ato caiu (o world avisa no anfitrião). A vitória já está marcada lá, com tempo pro chefe sumir.
func boss_defeated() -> void:
	var cur: Dictionary = current()
	if cur.is_empty() or str(cur["tipo"]) != "chefe":
		return
	feito[str(cur["id"])] = true
	_advance()
	Net.call_all(self, "_sync", [step, feito, lidos, abertos, seq, fogo, fim, "", "", false, 0])

## Todo mundo caiu: em vez de perder o ato inteiro, volta na última fogueira.
func on_wipe() -> bool:
	if _respawn_t >= 0:
		return true
	_respawn_t = 2.5
	Net.call_all(self, "_feedback", ["Todos caíram! Voltando ao último ponto de retorno...", "", false])
	return true

func checkpoint_pos() -> Vector3:
	if fogo != "" and objs.has(fogo):
		return cell_pos(objs[fogo]) + Vector3(0, 0, 1.5)
	return world._cell_center(world._first_cell("S"))

func _respawn_all() -> void:
	var base := checkpoint_pos()
	var b = world.boss # pode já ter sido liberado (chefe morto): não tipar
	if is_instance_valid(b) and b.is_alive() and str(current().get("tipo", "")) == "chefe":
		# o guardião se recompõe e volta pro meio da arena
		var c: Array = current()["cel"]
		if b.stats.get("clone", false):
			# o Clone continua na fase em que estava, com a vida do começo dessa fase (e a fúria da fase 3)
			var topo := [1.0, b.CLONE_FASES[0], b.CLONE_FASES[1]]
			b.hp = b.max_hp * float(topo[clampi(b.fase, 1, 3) - 1])
			b.enraged = b.fase == 3
			b._trans_t = 0.0
			b._marca_t = 0.0
			b._vortex.clear()
			b._ondas.clear()
			b._marks.clear()
		else:
			b.hp = b.max_hp
			b.enraged = false
		b.position = world._cell_center(Vector2i(int(c[0]), int(c[1])))
		b._target = null
		b.aggro = false
	var i := 0
	for pl in world.get_tree().get_nodes_in_group("players"):
		var off := Vector3((i % 2) * 1.4 - 0.7, 0, (i / 2) * 1.4)
		Net.call_peer(pl, pl.peer_id, "respawn_at", [base + off])
		i += 1

# ---------- Seta e marcadores ----------

func guide_target(from: Vector3) -> Variant:
	var cur: Dictionary = current()
	if cur.is_empty():
		return null
	var tipo := str(cur["tipo"])
	if tipo == "chefe":
		return world._cell_center(Vector2i(int(cur["cel"][0]), int(cur["cel"][1])))
	if tipo == "chegar":
		var r: Array = cur["rect"]
		return Vector3((float(r[0]) + float(r[2])) / 2.0 * CELL, 0, (float(r[1]) + float(r[3])) / 2.0 * CELL)
	if tipo == "rastro":
		var nid := _next_trail(str(cur["grupo"]))
		return cell_pos(objs[nid]) if nid != "" else null
	var best: Variant = null
	var best_d := 1e9
	for o in _objs_of_step(step):
		var id := str(o["id"])
		if not _interactable(id) or id in seq:
			continue
		if tipo == "sequencia" and id in seq:
			continue
		var d := from.distance_to(cell_pos(o))
		if d < best_d:
			best_d = d
			best = cell_pos(o)
	return best

func _guide(p: Node3D, _delta: float) -> void:
	var target: Variant = guide_target(p.position)
	if target == null or fim:
		_arrow.visible = false
		_target_mark.visible = false
		return
	var to: Vector3 = (target as Vector3) - p.position
	to.y = 0
	var dist := to.length()
	_target_mark.visible = dist < 30.0
	_target_mark.position = (target as Vector3) + Vector3(0, 3.2 + 0.25 * sin(_t * 4.0), 0)
	_target_mark.rotation.y += 0.05
	_arrow.visible = dist > 4.0
	if _arrow.visible:
		var dir := to / dist
		_arrow.position = p.position + dir * 1.9 + Vector3(0, 0.15, 0)
		_arrow.rotation = Vector3(-PI / 2.0, atan2(-dir.x, -dir.z), 0)
		_arrow.basis = Basis(Vector3.UP, atan2(dir.x, dir.z)) * Basis(Vector3.RIGHT, PI / 2.0)

# ---------- Textos ----------

func objective_text() -> String:
	if fim:
		return "Ilha concluída!" if world.chapter.get("atos", []).size() > 1 else "Ato concluído!"
	var cur: Dictionary = current()
	if cur.is_empty():
		return ""
	var txt := "%s — %s" % [area_name(int(cur["area"])), str(cur["texto"])]
	match str(cur["tipo"]):
		"investigar", "coletar", "moradores":
			var c: Array = _group_count(str(cur["grupo"]))
			txt += " (%d/%d)" % [mini(c[0], int(cur.get("n", 1))), int(cur.get("n", 1))]
		"rastro":
			var c: Array = _group_count(str(cur["grupo"]))
			txt += " (%d/%d)" % [c[0], c[1]]
		"sequencia":
			txt += " (%d/%d)" % [seq.size(), (cur["ordem"] as Array).size()]
		"girar":
			var ok := 0
			for o in _objs_of_step(step):
				if giro(str(o["id"])) == int(o["alvo"]):
					ok += 1
			txt += " (%d/%d)" % [ok, _objs_of_step(step).size()]
		"alavancas":
			var n := 0
			for gname in cur["portoes"]:
				if abertos.has(str(gname)):
					n += 1
			txt += " (%d/%d abertos)" % [n, (cur["portoes"] as Array).size()]
	return txt

func _update_texts() -> void:
	if world._objective:
		world._objective.text = "Objetivo %d/%d · %s" % [mini(step + 1, etapas.size()), etapas.size(), objective_text()]
	if _counter:
		var regs := 0
		var total := 0
		for id in objs:
			if str(objs[id]["tipo"]) == "registro":
				total += 1
				if lidos.has(id):
					regs += 1
		var mor := 0
		var mor_t := 0
		for id in objs:
			if str(objs[id]["tipo"]) == "morador":
				mor_t += 1
				if feito.has(id):
					mor += 1
		# registros são segredo: só aparecem no contador depois de achar o primeiro
		_counter.text = ("Registros secretos %d/%d   ·   " % [regs, total] if regs > 0 else "") + "Moradores encontrados %d/%d" % [mor, mor_t]

# ---------- Visual dos objetos ----------

const GATE_NAMES := {"ponte": "a ponte levadiça", "porteira_vila": "a porteira leste", "beco": "o portão do beco",
	"porteira_mercado": "a porteira do mercado", "fundos": "o portão dos fundos", "portao_armazens": "o portão dos armazéns",
	"atalho_porto": "o atalho do porto", "corredor_a": "o 1º portão do corredor", "corredor_b": "o 2º portão do corredor",
	"corredor_c": "o 3º portão do corredor", "portao_celeiro": "o portão do Grande Celeiro",
	"porta_fundos": "a porta dos fundos do celeiro", "porteira_pomar": "a porteira das trilhas", "cancela_trilha": "a cancela da cachoeira",
	"ponte_velha_a": "a ponte de pedra", "ponte_velha_b": "a ponte do moinho", "ponte_velha_c": "a ponte do mar", "ponte_velha_d": "a ponte da cascata",
	"portao_arena1": "o portão da primeira arena", "portao_ruinas": "o portão das ruínas", "portao_campeoes": "o portão dos campeões",
	"portao_honra": "o portão de honra"}

func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if glow > 0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

func _cube(parent: Node3D, size: Vector3, pos: Vector3, c: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(c, glow)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _diamond(c: Color, s: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(s, s, s)
	mi.mesh = b
	var m := _mat(c, 2.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.rotation = Vector3(PI / 4.0, 0, PI / 4.0)
	return mi

func _build_obj(o: Dictionary) -> void:
	var id := str(o["id"])
	var tipo := str(o["tipo"])
	if tipo in ["comida", "barril_mar"]:
		return
	var n := Node3D.new()
	n.position = cell_pos(o)
	add_child(n)
	_nodes[id] = n
	match tipo:
		"registro", "investigar":
			_book_table(n, o)
		"deco_texto":
			_cube(n, Vector3(0.15, 1.4, 0.15), Vector3(0, 0.7, 0), Color(0.4, 0.27, 0.15))
			_cube(n, Vector3(1.3, 0.5, 0.1), Vector3(0, 1.3, 0), Color(0.6, 0.45, 0.25))
			if o.get("placa", false):
				var lb := Label3D.new()
				lb.text = str(o["nome"])
				lb.font_size = 44
				lb.outline_size = 10
				lb.pixel_size = 0.01
				lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				lb.modulate = Color(1.0, 0.95, 0.8)
				lb.position = Vector3(0, 2.0, 0)
				lb.visibility_range_end = 26.0
				lb.no_depth_test = false
				n.add_child(lb)
		"bau":
			var wood := Color(0.5, 0.32, 0.16)
			var gold := Color(0.85, 0.65, 0.25)
			_cube(n, Vector3(1.1, 0.6, 0.7), Vector3(0, 0.3, 0), wood)
			for k in 2:
				_cube(n, Vector3(0.1, 0.62, 0.72), Vector3(-0.35 + k * 0.7, 0.3, 0), gold.darkened(0.2))
			var lid := Node3D.new()
			lid.name = "Tampa"
			lid.position = Vector3(0, 0.6, -0.35)
			n.add_child(lid)
			_cube(lid, Vector3(1.12, 0.25, 0.72), Vector3(0, 0.12, 0.35), wood.lightened(0.08))
			_cube(lid, Vector3(0.18, 0.2, 0.06), Vector3(0, 0.0, 0.73), gold)
		"coletar":
			var nome := str(o["nome"]).to_lower()
			var metal := Color(0.4, 0.4, 0.45)
			if "manivela" in nome:
				_cube(n, Vector3(0.12, 0.12, 0.7), Vector3(0, 0.4, 0), metal)
				_cube(n, Vector3(0.12, 0.5, 0.12), Vector3(0, 0.6, 0.3), metal)
			elif "engrenagem" in nome or "correia" in nome:
				_cube(n, Vector3(0.7, 0.15, 0.7), Vector3(0, 0.35, 0), metal)
				_cube(n, Vector3(0.9, 0.12, 0.25), Vector3(0, 0.35, 0), metal.darkened(0.2))
				_cube(n, Vector3(0.25, 0.12, 0.9), Vector3(0, 0.35, 0), metal.darkened(0.2))
			else:
				_cube(n, Vector3(0.25, 0.25, 1.4), Vector3(0, 0.3, 0), Color(0.55, 0.38, 0.22))
			_cube(n, Vector3(0.5, 0.05, 0.5), Vector3(0, 0.03, 0), Color(1, 0.85, 0.4), 1.0)
		"morador":
			var shirt: Color = [Color(0.3, 0.45, 0.7), Color(0.7, 0.35, 0.3), Color(0.4, 0.6, 0.35), Color(0.75, 0.65, 0.35)][abs(id.hash()) % 4]
			_cube(n, Vector3(0.55, 0.6, 0.35), Vector3(0, 0.45, 0), shirt).name = "Corpo"
			_cube(n, Vector3(0.42, 0.42, 0.42), Vector3(0, 0.98, 0), Color(0.85, 0.65, 0.5)).name = "Cabeca"
			_cube(n, Vector3(0.44, 0.12, 0.44), Vector3(0, 1.22, 0), Color(0.25, 0.17, 0.1))
		"rastro":
			var last: bool = int(o.get("ordem", 0)) == _group_count(str(o["grupo"]))[1]
			if last:
				_cube(n, Vector3(0.35, 0.08, 0.15), Vector3(0, 0.6, 0), Color(0.95, 0.8, 0.3), 1.2)
				_cube(n, Vector3(0.8, 0.5, 0.6), Vector3(0, 0.25, 0), Color(0.78, 0.7, 0.52))
			elif "carroça" in str(o["nome"]).to_lower():
				for k in 2:
					_cube(n, Vector3(0.25, 0.03, 1.8), Vector3(-0.5 + k, 0.02, 0), Color(0.3, 0.22, 0.14))
			else:
				for k in 6:
					_cube(n, Vector3(0.14, 0.06, 0.14), Vector3(randf_range(-0.6, 0.6), 0.03, randf_range(-0.6, 0.6)), Color(0.96, 0.93, 0.85))
		"usar":
			match id:
				"moinho":
					_blades = Node3D.new()
					_blades.position = Vector3(0, 4.2, 1.9)
					n.add_child(_blades)
					for k in 4:
						var arm := _cube(_blades, Vector3(0.35, 3.2, 0.12), Vector3(0, 1.6, 0), Color(0.85, 0.82, 0.75))
						var pivot := Node3D.new()
						pivot.rotation.z = k * PI / 2.0
						_blades.add_child(pivot)
						arm.reparent(pivot, false)
					_cube(n, Vector3(0.5, 0.5, 0.5), Vector3(0, 4.2, 1.7), Color(0.35, 0.25, 0.15))
				"comporta":
					_cube(n, Vector3(0.2, 1.4, 1.8), Vector3(0, 0.7, 0), Color(0.45, 0.3, 0.18)).name = "Tabua"
					_cube(n, Vector3(0.3, 0.3, 0.3), Vector3(0, 1.5, 0), Color(0.3, 0.3, 0.32))
				_:
					_cube(n, Vector3(0.9, 0.9, 0.9), Vector3(0, 0.45, 0), Color(0.42, 0.3, 0.18))
					_cube(n, Vector3(0.7, 0.15, 0.15), Vector3(0, 0.9, 0.5), Color(0.35, 0.35, 0.38))
		"lampiao":
			_cube(n, Vector3(0.18, 2.2, 0.18), Vector3(0, 1.1, 0), Color(0.25, 0.22, 0.2))
			_cube(n, Vector3(0.45, 0.5, 0.45), Vector3(0, 2.35, 0), Color(0.3, 0.27, 0.2)).name = "Lampada"
			var simb := {"pão": Color(0.85, 0.6, 0.3), "peixe": Color(0.4, 0.6, 0.85), "fruta": Color(0.85, 0.3, 0.3), "queijo": Color(0.95, 0.85, 0.35)}
			_cube(n, Vector3(0.6, 0.4, 0.08), Vector3(0, 1.5, 0.12), simb.get(str(o.get("simbolo", "")), Color.WHITE))
			var l := OmniLight3D.new()
			l.position = Vector3(0, 2.4, 0)
			l.omni_range = 7.0
			l.light_color = Color(1.0, 0.75, 0.4)
			l.set_meta("base", 2.0)
			l.visible = false
			n.add_child(l)
			_lights[id] = l
		"sino":
			var wood := Color(0.42, 0.28, 0.16)
			_cube(n, Vector3(0.2, 2.6, 0.2), Vector3(-0.8, 1.3, 0), wood)
			_cube(n, Vector3(0.2, 2.6, 0.2), Vector3(0.8, 1.3, 0), wood)
			_cube(n, Vector3(1.9, 0.22, 0.25), Vector3(0, 2.55, 0), wood.darkened(0.2))
			var pivot := Node3D.new()
			pivot.name = "Sino"
			pivot.position = Vector3(0, 2.45, 0)
			n.add_child(pivot)
			_cube(pivot, Vector3(0.7, 0.7, 0.7), Vector3(0, -0.45, 0), Color(0.78, 0.6, 0.22), 0.25)
			_cube(pivot, Vector3(0.9, 0.15, 0.9), Vector3(0, -0.8, 0), Color(0.7, 0.52, 0.18))
			var marca := {"praia": Color(0.85, 0.78, 0.5), "praca": Color(0.6, 0.6, 0.58), "terraco": Color(0.45, 0.62, 0.35)}
			_cube(n, Vector3(0.5, 0.5, 0.08), Vector3(-0.8, 1.2, 0.14), marca.get(str(o.get("simbolo", "")), Color.WHITE))
		"espantalho" when str(o.get("visual", "")) == "estatua":
			# estátua de campeão (pedra) num pedestal: gira inteira; a frente (-z) tem escudo e o braço da espada
			var stone := Color(0.62, 0.6, 0.56)
			_cube(n, Vector3(1.7, 0.5, 1.7), Vector3(0, 0.25, 0), stone.darkened(0.25))
			_cube(n, Vector3(1.4, 0.2, 1.4), Vector3(0, 0.6, 0), stone.darkened(0.15))
			var rot := Node3D.new()
			rot.name = "Giro"
			n.add_child(rot)
			_cube(rot, Vector3(0.3, 0.9, 0.3), Vector3(-0.2, 1.15, 0), stone) # pernas
			_cube(rot, Vector3(0.3, 0.9, 0.3), Vector3(0.2, 1.15, 0), stone)
			_cube(rot, Vector3(0.85, 0.9, 0.5), Vector3(0, 2.05, 0), stone.lightened(0.05)) # tronco
			_cube(rot, Vector3(0.5, 0.5, 0.5), Vector3(0, 2.75, 0), stone.lightened(0.08)) # cabeça
			_cube(rot, Vector3(0.56, 0.12, 0.56), Vector3(0, 3.06, 0), Color(0.75, 0.62, 0.25), 0.4) # coroa de louros dourada
			_cube(rot, Vector3(0.1, 0.1, 0.05), Vector3(-0.11, 2.8, -0.26), Color(0.2, 0.2, 0.2)) # olhos (frente = -z)
			_cube(rot, Vector3(0.1, 0.1, 0.05), Vector3(0.11, 2.8, -0.26), Color(0.2, 0.2, 0.2))
			_cube(rot, Vector3(0.7, 0.8, 0.12), Vector3(-0.55, 1.95, -0.3), stone.darkened(0.1)) # escudo
			_cube(rot, Vector3(0.2, 0.2, 0.9), Vector3(0.5, 2.1, -0.45), stone) # braço apontando
			_cube(rot, Vector3(0.08, 0.08, 1.2), Vector3(0.5, 2.1, -1.1), Color(0.5, 0.5, 0.52)) # espada
			for k in 3: # musgo
				_cube(n, Vector3(0.3, 0.06, 0.3), Vector3(-0.6 + k * 0.55, 0.52, 0.6 - k * 0.3), Color(0.3, 0.45, 0.2))
		"espantalho":
			_cube(n, Vector3(1.6, 0.4, 1.6), Vector3(0, 0.2, 0), Color(0.6, 0.48, 0.3)) # base de feno
			var rot := Node3D.new()
			rot.name = "Giro"
			n.add_child(rot)
			_cube(rot, Vector3(0.16, 2.2, 0.16), Vector3(0, 1.1, 0), Color(0.42, 0.28, 0.16))
			_cube(rot, Vector3(1.8, 0.14, 0.14), Vector3(0, 1.6, 0), Color(0.42, 0.28, 0.16))
			_cube(rot, Vector3(0.7, 0.8, 0.4), Vector3(0, 1.45, 0), Color(0.55, 0.3, 0.25)) # camisa
			_cube(rot, Vector3(0.5, 0.5, 0.5), Vector3(0, 2.2, 0), Color(0.85, 0.72, 0.45)) # cabeça de saco
			_cube(rot, Vector3(0.8, 0.12, 0.8), Vector3(0, 2.5, 0), Color(0.5, 0.38, 0.2)) # chapéu
			_cube(rot, Vector3(0.1, 0.1, 0.05), Vector3(-0.12, 2.25, -0.26), Color.BLACK) # olhos (frente = -z)
			_cube(rot, Vector3(0.1, 0.1, 0.05), Vector3(0.12, 2.25, -0.26), Color.BLACK)
			_cube(rot, Vector3(0.12, 0.12, 0.9), Vector3(0, 1.6, -0.5), Color(0.42, 0.28, 0.16)) # braço apontando
		"alavanca", "alavanca_atalho", "farol":
			_cube(n, Vector3(0.7, 0.35, 0.5), Vector3(0, 0.18, 0), Color(0.3, 0.3, 0.32))
			var stick := Node3D.new()
			stick.name = "Haste"
			stick.position = Vector3(0, 0.35, 0)
			n.add_child(stick)
			_cube(stick, Vector3(0.1, 0.9, 0.1), Vector3(0, 0.45, 0), Color(0.45, 0.3, 0.18))
			_cube(stick, Vector3(0.22, 0.22, 0.22), Vector3(0, 0.95, 0), Color(0.75, 0.2, 0.15))
			stick.rotation.x = -0.6
			if tipo == "alavanca":
				var panel := Node3D.new()
				panel.name = "Painel"
				panel.position = Vector3(0.8, 0, 0)
				n.add_child(panel)
				_cube(panel, Vector3(0.12, 1.6, 0.12), Vector3(0, 0.8, 0), Color(0.3, 0.3, 0.32))
				var all_gates: Array = etapas[etapa_de.get(id, 0)].get("portoes", [])
				for k in all_gates.size():
					var lamp := _cube(panel, Vector3(0.22, 0.22, 0.22), Vector3(0, 1.0 + k * 0.28, 0.1), Color.RED, 1.5)
					lamp.name = "Luz_%s" % str(all_gates[k])
		"fogueira":
			for k in 3:
				var log := _cube(n, Vector3(0.9, 0.18, 0.18), Vector3(0, 0.1, 0), Color(0.35, 0.22, 0.12))
				log.rotation.y = k * PI / 3.0
			var flame := _cube(n, Vector3(0.4, 0.6, 0.4), Vector3(0, 0.4, 0), Color(1.0, 0.55, 0.15), 3.0)
			flame.name = "Chama"
			Fx.preso("brasa", flame, Color(1, 0.6, 0.2), 1.0, 7.0, Vector3(0, 0.2, 0)) # brasas subindo (somem com a chama apagada)
			Fx.preso("fumaca", flame, Color(0.4, 0.38, 0.4, 0.35), 0.6, 1.5, Vector3(0, 0.6, 0))
			var fl := OmniLight3D.new()
			fl.position = Vector3(0, 1.0, 0)
			fl.omni_range = 8.0
			fl.light_color = Color(1.0, 0.6, 0.3)
			fl.set_meta("base", 1.8)
			n.add_child(fl)
			_lights[id] = fl
	# física: placas, sinos, espantalhos, lampiões, mecanismos e alavancas não se atravessam
	var col := {"deco_texto": Vector3(0.4, 1.6, 0.4), "bau": Vector3(1.1, 0.9, 0.75), "registro": Vector3(1.7, 0.9, 1.15), "investigar": Vector3(1.7, 0.9, 1.15), "sino": Vector3(2.0, 2.6, 0.4), "espantalho": Vector3(1.4, 2.4, 1.4),
		"lampiao": Vector3(0.35, 2.4, 0.35), "alavanca": Vector3(0.8, 1.0, 0.6), "alavanca_atalho": Vector3(0.8, 1.0, 0.6), "farol": Vector3(0.8, 1.0, 0.6)}
	if tipo == "usar" and not id in ["moinho", "comporta"]:
		_solid(n, Vector3(1.0, 1.2, 1.0))
	elif col.has(tipo):
		_solid(n, col[tipo])
	if tipo in ["coletar", "morador", "rastro", "usar", "lampiao", "sino", "espantalho", "alavanca", "alavanca_atalho"]:
		var mk := _diamond(Color(1.0, 0.85, 0.3) if tipo != "registro" else Color(0.95, 0.95, 1.0), 0.32)
		mk.position = Vector3(0, 2.3, 0)
		n.add_child(mk)
		_marks[id] = mk

## Mesa com um livro grande aberto (registros e investigações): encostada na parede, virada pro meio da casa.
func _book_table(n: Node3D, o: Dictionary) -> void:
	var c := Vector2i(int(o["cel"][0]), int(o["cel"][1]))
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if world._cell_at_raw(c.x + d.x, c.y + d.y) in ["W", "P"]:
			n.rotation.y = atan2(float(d.x), float(d.y))
			n.position -= Vector3(d.x, 0, d.y) * -0.35 # encosta na parede
			break
	var wood := Color(0.42, 0.28, 0.16)
	_cube(n, Vector3(1.7, 0.1, 1.15), Vector3(0, 0.8, 0), wood)
	for k in 4:
		_cube(n, Vector3(0.12, 0.8, 0.12), Vector3(-0.72 + 1.44 * (k % 2), 0.4, -0.48 + 0.96 * (k / 2)), wood.darkened(0.2))
	var book := Node3D.new()
	book.name = "Livro"
	book.position = Vector3(0, 0.86, 0)
	book.scale = Vector3.ONE * 1.55 # livro bem grande: de longe já dá pra ver que tem algo pra ler
	n.add_child(book)
	var capa := Color(0.6, 0.12, 0.12) if str(o["tipo"]) == "registro" else Color(0.2, 0.3, 0.55)
	for sgn in [-1, 1]: # duas metades abertas, um pouco inclinadas, bem grandes pra ver de cima
		var half := Node3D.new()
		half.rotation.z = -0.12 * sgn
		book.add_child(half)
		_cube(half, Vector3(0.5, 0.05, 0.7), Vector3(0.26 * sgn, 0.02, 0), capa)
		_cube(half, Vector3(0.46, 0.06, 0.64), Vector3(0.25 * sgn, 0.06, 0), Color(0.96, 0.93, 0.84)).name = "Paginas"
		for li in 4:
			_cube(half, Vector3(0.34, 0.005, 0.03), Vector3(0.25 * sgn, 0.095, -0.2 + li * 0.13), Color(0.3, 0.27, 0.25))
	_cube(book, Vector3(0.06, 0.1, 0.7), Vector3(0, 0.05, 0), capa.darkened(0.3)) # lombada
	_cube(n, Vector3(0.12, 0.2, 0.12), Vector3(0.72, 0.95, 0.42), Color(0.95, 0.92, 0.8)) # vela
	_cube(n, Vector3(0.05, 0.08, 0.05), Vector3(0.72, 1.09, 0.42), Color(1.0, 0.7, 0.3), 1.5)

## Corpo sólido simples no pé de um objeto da missão.
func _solid(n: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = world.MASK_WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2.0
	body.add_child(shape)
	n.add_child(body)

## Portões que são pontes levadiças: ficam em pé fechando a passagem e descem deitando no chão.
## "z" = a passagem corre no eixo z (ponte em pé atravessada no x); "x" = passagem no eixo x.
## "lado" = pra onde a ponte tomba (de onde o jogador vem). "alto" = comprimento da ponte.
const PONTES := {
	"ponte": {"passagem": "x", "lado": -1, "alto": 10.0},
	"corredor_a": {"passagem": "z", "lado": 1, "alto": 4.0},
	"corredor_b": {"passagem": "z", "lado": 1, "alto": 4.0},
	"corredor_c": {"passagem": "z", "lado": 1, "alto": 4.0},
	"portao_celeiro": {"passagem": "x", "lado": -1, "alto": 5.0},
	# Ato 2: as quatro pontes antigas sobre o rio das cachoeiras (tombam pro sul, de onde o jogador vem)
	"ponte_velha_a": {"passagem": "z", "lado": 1, "alto": 10.0},
	"ponte_velha_b": {"passagem": "z", "lado": 1, "alto": 10.0},
	"ponte_velha_c": {"passagem": "z", "lado": 1, "alto": 12.0},
	"ponte_velha_d": {"passagem": "z", "lado": 1, "alto": 16.0},
	# Ilha do Rascunho: a ponte das tintas tomba pro leste (o porto) e o portão do Ateliê pro leste (as oficinas)
	"ponte_tintas": {"passagem": "x", "lado": 1, "alto": 10.0},
	"portao_atelie": {"passagem": "x", "lado": 1, "alto": 5.0},
}

func _build_drawbridge(gname: String, body: Node3D, vis: Node3D, size: Vector3) -> void:
	var cfg: Dictionary = PONTES[gname]
	var along_z := str(cfg["passagem"]) == "z"
	var lado := float(cfg["lado"])
	var largura := size.x if along_z else size.z # atravessada na passagem
	var alto := float(cfg["alto"])
	var wood := Color(0.47, 0.31, 0.17)
	var iron := Color(0.3, 0.3, 0.33)
	# dobradiça no lado oposto de onde a ponte tomba (a ponte cai na direção do jogador)
	var hinge := Node3D.new()
	hinge.name = "Dobradica"
	var half := (size.z if along_z else size.x) / 2.0
	hinge.position = Vector3(0, 0.08, -lado * half) if along_z else Vector3(-lado * half, 0.08, 0)
	vis.add_child(hinge)
	var thick := 0.35
	# tábuas da ponte (em pé): cada tábua corre no sentido do comprimento
	var n := maxi(3, int(largura / 0.7))
	for k in n:
		var off := -largura / 2.0 + (k + 0.5) * largura / n
		var tone := wood.darkened(0.08 * (k % 3))
		if along_z:
			_cube(hinge, Vector3(largura / n - 0.04, alto, thick), Vector3(off, alto / 2.0, 0), tone)
		else:
			_cube(hinge, Vector3(thick, alto, largura / n - 0.04), Vector3(0, alto / 2.0, off), tone)
	# travessas de ferro e cravos
	for t in [0.12, 0.5, 0.88]:
		if along_z:
			_cube(hinge, Vector3(largura * 1.02, 0.16, thick + 0.08), Vector3(0, alto * t, 0), iron)
		else:
			_cube(hinge, Vector3(thick + 0.08, 0.16, largura * 1.02), Vector3(0, alto * t, 0), iron)
	# postes da dobradiça com correntes até a ponta
	for sgn in [-1, 1]:
		var p := Vector3(sgn * (largura / 2.0 + 0.35), 0, 0) if along_z else Vector3(0, 0, sgn * (largura / 2.0 + 0.35))
		var post := _cube(vis, Vector3(0.45, alto * 0.6 + 1.0, 0.45), hinge.position + p + Vector3(0, (alto * 0.6 + 1.0) / 2.0, 0), iron.darkened(0.2))
		post.name = "Poste_%d" % sgn
	vis.set_meta("ponte", {"along_z": along_z, "lado": lado})

## Ângulo da ponte: 0 = em pé (fechada); 90° = deitada (aberta), tombando pra "lado".
func _drawbridge_rot(vis: Node3D, open: bool) -> Vector3:
	var m: Dictionary = vis.get_meta("ponte")
	if not open:
		return Vector3.ZERO
	if bool(m["along_z"]):
		return Vector3(PI / 2.0 * float(m["lado"]), 0, 0) # topo vai pra +z quando lado = 1
	return Vector3(0, 0, -PI / 2.0 * float(m["lado"])) # topo vai pra +x quando lado = 1

func _build_gate(gname: String) -> void:
	var cells: Array = portoes[gname]
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	for c in cells:
		mn = Vector2(min(mn.x, float(c[0])), min(mn.y, float(c[1])))
		mx = Vector2(max(mx.x, float(c[0])), max(mx.y, float(c[1])))
	var size := Vector3((mx.x - mn.x + 1) * CELL, 2.6, (mx.y - mn.y + 1) * CELL)
	var center := Vector3((mn.x + mx.x + 1) * CELL / 2.0, 0, (mn.y + mx.y + 1) * CELL / 2.0)
	center.y = world.ground_y(center)
	var body := StaticBody3D.new()
	body.collision_layer = world.MASK_WORLD
	body.collision_mask = 0
	body.position = center
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 5.2, size.z)
	shape.shape = box
	shape.position.y = 2.6
	body.add_child(shape)
	add_child(body)
	var vis := Node3D.new()
	body.add_child(vis)
	var wood := Color(0.45, 0.3, 0.17)
	var across_x := size.x >= size.z # o portão é largo no eixo x
	var span := size.x if across_x else size.z
	if PONTES.has(gname):
		_build_drawbridge(gname, body, vis, size)
		_gate_nodes[gname] = {"body": body, "shape": shape, "vis": vis}
		return
	else:
		var n := int(span / 0.6)
		for k in n:
			var off := -span / 2.0 + 0.3 + k * 0.6
			var pos := Vector3(off, 1.2, 0) if across_x else Vector3(0, 1.2, off)
			_cube(vis, Vector3(0.22, 2.4, 0.22), pos, wood if gname != "fundos" and not gname.begins_with("corredor") and gname != "portao_celeiro" else Color(0.35, 0.35, 0.38))
		_cube(vis, Vector3(span, 0.2, 0.25) if across_x else Vector3(0.25, 0.2, span), Vector3(0, 2.2, 0), wood.darkened(0.25))
		_cube(vis, Vector3(span, 0.2, 0.25) if across_x else Vector3(0.25, 0.2, span), Vector3(0, 0.7, 0), wood.darkened(0.25))
		if gname in ["porteira_vila", "portao_armazens"]:
			_cube(vis, Vector3(0.4, 0.5, 0.4), Vector3(0, 1.4, 0), Color(0.75, 0.62, 0.25), 0.5) # cadeado
	_gate_nodes[gname] = {"body": body, "shape": shape, "vis": vis}

func _open_gate_fx(gname: String) -> void:
	if not _gate_nodes.has(gname):
		return
	var gd: Dictionary = _gate_nodes[gname]
	world.fx_named("poof", (gd["body"] as Node3D).position + Vector3(0, 1, 0), 2.0, GOLD, 0.6)
	Som.play("abrir_bau", (gd["body"] as Node3D).position, 0.8)
	world.shake(0.12, (gd["body"] as Node3D).position)

func _apply_visuals() -> void:
	for gname in _gate_nodes:
		var gd: Dictionary = _gate_nodes[gname]
		var open := abertos.has(gname)
		(gd["shape"] as CollisionShape3D).set_deferred("disabled", open)
		var vis: Node3D = gd["vis"]
		vis.visible = true
		if vis.has_meta("ponte"):
			var hinge := vis.get_node("Dobradica") as Node3D
			var rot := _drawbridge_rot(vis, open)
			if not hinge.rotation.is_equal_approx(rot):
				var first := not _bridge_seen.has(gname)
				if first: # carregou agora (entrou na partida, renasceu): sem animação
					hinge.rotation = rot
				else:
					var tw := create_tween()
					if open: # destrava, tomba e quica no chão
						tw.tween_property(hinge, "rotation", rot * 0.06, 0.25).set_trans(Tween.TRANS_SINE)
						tw.tween_property(hinge, "rotation", rot, 1.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
						tw.parallel().tween_callback(func():
							Som.play("abrir_bau", (gd["body"] as Node3D).position, 0.6, 0.0)
							world.shake(0.18, (gd["body"] as Node3D).position)
							world.fx_named("poof", (gd["body"] as Node3D).global_position + Vector3(0, 0.4, 0), 2.6, Color(0.75, 0.6, 0.4), 0.5)).set_delay(0.75)
					else: # sobe puxada pelas correntes
						tw.tween_property(hinge, "rotation", rot, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			_bridge_seen[gname] = true
			continue
		var want := -3.0 if open else 0.0
		if not is_equal_approx(vis.position.y, want):
			var tw := create_tween()
			tw.tween_property(vis, "position:y", want, 0.9).set_trans(Tween.TRANS_QUAD)
	for id in _nodes:
		var o: Dictionary = objs[id]
		var n: Node3D = _nodes[id]
		var tipo := str(o["tipo"])
		match tipo:
			"coletar":
				n.visible = not feito.has(id)
			"investigar":
				n.visible = true
			"bau":
				var lid := n.get_node_or_null("Tampa") as Node3D
				if lid:
					lid.rotation.x = -1.9 if feito.has(id) else 0.0
			"rastro":
				n.visible = true
			"registro":
				pass
			"morador":
				var body := n.get_node_or_null("Corpo") as Node3D
				var head := n.get_node_or_null("Cabeca") as Node3D
				var found := feito.has(id)
				if body:
					body.scale.y = 1.0 if found else 0.7
					head.position.y = 0.98 if found else 0.78
			"lampiao":
				var lit: bool = id in seq or (etapa_de.has(id) and feito.has(str(etapas[etapa_de[id]]["id"])))
				(_lights[id] as OmniLight3D).visible = lit
				var lamp := n.get_node_or_null("Lampada") as MeshInstance3D
				if lamp:
					lamp.material_override = _mat(Color(1.0, 0.78, 0.35), 2.5) if lit else _mat(Color(0.3, 0.27, 0.2))
			"alavanca":
				if _levers_gone.has(etapa_de.get(id, -1)) and not _lever_busy.has(id):
					n.visible = false
					for b in n.get_children():
						if b is StaticBody3D:
							b.process_mode = Node.PROCESS_MODE_DISABLED
					continue
				var panel := n.get_node_or_null("Painel")
				if panel:
					for lamp in panel.get_children():
						if lamp.name.begins_with("Luz_"):
							var gn := str(lamp.name).substr(4)
							(lamp as MeshInstance3D).material_override = _mat(Color(0.3, 1.0, 0.35) if abertos.has(gn) else Color(1.0, 0.25, 0.2), 1.6)
			"espantalho":
				var rot := n.get_node_or_null("Giro") as Node3D
				if rot:
					var want := -giro(id) * PI / 2.0
					if not is_equal_approx(rot.rotation.y, want):
						create_tween().tween_property(rot, "rotation:y", want, 0.35)
			"alavanca_atalho":
				var stick := n.get_node_or_null("Haste") as Node3D
				if stick and not _lever_busy.has(id):
					stick.rotation.x = 0.6 if abertos.has(str(o["portao"])) else -0.6
			"farol":
				var stick2 := n.get_node_or_null("Haste") as Node3D
				if stick2 and not _lever_busy.has(id):
					stick2.rotation.x = 0.6 if feito.has(id) else -0.6
				if feito.has(id) and world.terreno_node and not world.terreno_node.farol_aceso and not _lever_busy.has(id):
					world.terreno_node.acender_farol(false) # quem entrou depois (ou recarregou) já vê aceso
			"usar":
				if id == "comporta":
					var tabua := n.get_node_or_null("Tabua") as Node3D
					if tabua:
						tabua.position.y = 2.0 if feito.has(id) else 0.7
			"fogueira":
				var lit2: bool = feito.has(id) or fogo == id
				(_lights[id] as OmniLight3D).visible = lit2
				var flame := n.get_node_or_null("Chama") as Node3D
				if flame:
					flame.visible = lit2
		if _marks.has(id):
			var show := _interactable(id) and (tipo == "registro" and not lidos.has(id) or tipo != "registro" and _allowed(id))
			if tipo == "registro":
				show = not lidos.has(id)
			var mk := _marks[id] as Node3D
			if show:
				mk.visible = true
				mk.scale = Vector3.ONE
			elif mk.visible and not mk.has_meta("sumindo"):
				mk.set_meta("sumindo", true)
				var twm := create_tween()
				twm.tween_interval(0.5)
				twm.tween_property(mk, "scale", Vector3.ONE * 0.01, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				twm.tween_callback(func():
					mk.visible = false
					mk.remove_meta("sumindo"))
