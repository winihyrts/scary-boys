extends Control
## Barra de XP (sempre na tela) + MENU DO HERÓI (abre com Tab): melhorias à esquerda, o herói no meio
## com os espaços de equipamento em volta, e a bolsa à direita (clicar num espaço filtra a bolsa).
## O jogo NÃO pausa com o menu aberto (é cooperativo), só o ataque fica travado.

var world: Node3D

var _xp_bar: ProgressBar
var _xp_text: Label
const FONT := preload("res://assets/ui/Bungee.ttf")
const Fichas := preload("res://scripts/ui/fichas.gd")
const ACCENT := Color("ffb64d")
const CREAM := Color("fff0ce")
const MUTED := Color("acc6dc")
const DIM := Color("8fb3c9")
const NAVY := Color("091528")
const NAVY_LINE := Color("30536a")
const TEAL := Color("79e6e8")
## Onde cada espaço fica em volta do herói (ângulo em graus, 0 = direita, -90 = em cima).
const ANEL := {"arma": -150.0, "armadura": 180.0, "escudo": 150.0, "colar": -90.0, "luva": -30.0, "bota": 30.0, "pulseira": 0.0}

var _window: Control
var _body: HBoxContainer
var _shown_key := ""
var _dirty := true
var filtro := "" # espaço escolhido (filtra a bolsa)
var sel := {} # item escolhido: {onde: "bolsa"/"vestido", chave: índice ou tipo}
var _keys_down := {} # teclas 1-3 seguradas (pra não gastar vários pontos de uma vez)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if world and world.main:
		theme = world.main.theme_ui
	_build_xp_bar()
	_build_window()
	Prog.changed.connect(func(_id):
		_shown_key = ""
		_dirty = true)
	Itens.changed.connect(func(): _dirty = true)

func is_open() -> bool:
	return _window.visible

func _build_xp_bar() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.offset_left = 20
	box.offset_top = -100
	box.offset_bottom = -58
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_xp_text = Label.new()
	_xp_text.add_theme_font_size_override("font_size", 18)
	_xp_text.add_theme_color_override("font_color", Color(1, 0.88, 0.45))
	box.add_child(_xp_text)
	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	_xp_bar.custom_minimum_size = Vector2(300, 12)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1, 0.8, 0.25)
	fill.set_corner_radius_all(4)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(4)
	_xp_bar.add_theme_stylebox_override("fill", fill)
	_xp_bar.add_theme_stylebox_override("background", bg)
	box.add_child(_xp_bar)

func _build_window() -> void:
	_window = Control.new()
	_window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.visible = false
	add_child(_window)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.07, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 34)
	_window.add_child(margin)
	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", 18)
	margin.add_child(_body)

# ---------- pecinhas de interface ----------

static func _style(bg := NAVY, line := NAVY_LINE, radius := 10, border := 2, pad := 16) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(radius)
	st.border_color = line
	st.set_border_width_all(border)
	st.set_content_margin_all(pad)
	return st

func _lbl(text: String, size := 16, color := CREAM, display := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if display:
		l.add_theme_font_override("font", FONT)
	return l

func _wrap(text: String, size: int, color: Color, width: float) -> Label:
	var l := _lbl(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l

func _btn(text: String, fn: Callable, primary := false, size := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	if primary:
		b.add_theme_stylebox_override("normal", _style(ACCENT, ACCENT.darkened(0.3), 6, 2, 8))
		b.add_theme_stylebox_override("hover", _style(ACCENT.lightened(0.15), ACCENT.darkened(0.3), 6, 2, 8))
		b.add_theme_color_override("font_color", Color("2a1406"))
		b.add_theme_color_override("font_hover_color", Color("2a1406"))
		b.add_theme_font_override("font", FONT)
	b.pressed.connect(fn)
	return b

func _card(title: String, sub: String, width: float) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style())
	p.custom_minimum_size.x = width
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(_lbl(title.to_upper(), 20, ACCENT, true))
	var sl := _lbl(sub, 14, DIM)
	sl.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(sl)
	v.add_child(h)
	return [p, v]

func _click(c: Control, fn: Callable) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			fn.call()
			_dirty = true)
	return c

static func _rar(item: Dictionary) -> Color:
	return Itens.RARIDADES[item["raridade"]]["cor"] if not item.is_empty() else DIM

# ---------- montagem ----------

func _refresh(id: String) -> void:
	for c in _body.get_children():
		c.queue_free()
	var d := Prog.of(id)
	_build_upgrades(id, d)
	_build_hero(id, d)
	_build_bag(id)

## Esquerda: melhorias (o que já tinha no Tab).
func _build_upgrades(id: String, d: Dictionary) -> void:
	var pts := int(d["pontos"])
	var a := _card("Melhorias", "teclas 1 a %d também funcionam" % Prog.ORDEM.size(), 440)
	_body.add_child(a[0])
	var col: VBoxContainer = a[1]
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", _style(Color(ACCENT, 0.14) if pts > 0 else Color(1, 1, 1, 0.04), ACCENT if pts > 0 else NAVY_LINE, 6, 2, 8))
	chip.add_child(_lbl("★ %d ponto%s para gastar" % [pts, "" if pts == 1 else "s"], 17, ACCENT if pts > 0 else DIM, true))
	col.add_child(chip)
	var spent := 0
	var key := 1
	for m in Prog.ORDEM:
		var info: Dictionary = Prog.MELHORIAS[m]
		if key == 4:
			col.add_child(_lbl("Ramos avançados (abrem com o nível)", 14, ACCENT))
		var have := int(d[m])
		spent += have
		var mx := int(info["max"])
		var open := Prog.unlocked(id, m)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.modulate = Color(1, 1, 1, 1.0 if open else 0.45)
		col.add_child(row)
		var texts := VBoxContainer.new()
		texts.add_theme_constant_override("separation", 2)
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		texts.add_child(_lbl("[%d] %s" % [key, info["nome"]], 17, CREAM))
		texts.add_child(_wrap(info["desc"] if open else "abre no nível %d" % int(info["nivel"]), 12, MUTED, 260))
		# bolinhas do nível da melhoria
		var dots := HBoxContainer.new()
		dots.add_theme_constant_override("separation", 3)
		for n in mx:
			var dot := ColorRect.new()
			dot.custom_minimum_size = Vector2(14, 6)
			dot.color = ACCENT if n < have else Color(1, 1, 1, 0.12)
			dots.add_child(dot)
		texts.add_child(dots)
		if have > 0:
			texts.add_child(_lbl(Prog.effect_text(m, have), 12, TEAL))
		var b := _btn("+", _upgrade.bind(m), Prog.can_upgrade(id, m), 22)
		b.custom_minimum_size = Vector2(48, 44)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = not Prog.can_upgrade(id, m)
		row.add_child(b)
		key += 1
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sp)
	var reset := _btn("Redistribuir pontos", func(): Prog.reset_points(id))
	reset.disabled = spent == 0
	col.add_child(reset)

## Meio: o herói com os espaços de equipamento em volta.
func _build_hero(id: String, d: Dictionary) -> void:
	var c: Dictionary = Data.character(id)
	var a := _card(str(c["nome"]), "Nível %d" % int(d["nivel"]), 0)
	a[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(a[0])
	var col: VBoxContainer = a[1]
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(560, 520)
	ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ring)
	var center := Vector2(280, 255)
	var radius := 205.0
	var cor: Color = c.get("cor", ACCENT)
	ring.draw.connect(func():
		ring.draw_arc(center, radius, 0, TAU, 96, Color(cor, 0.35), 3.0, true)
		ring.draw_arc(center, radius - 18, 0, TAU, 96, Color(1, 1, 1, 0.06), 1.5, true)
		ring.draw_circle(center, 128, Color(cor, 0.12)))
	# retrato
	var frame := PanelContainer.new()
	var fs := _style(Color("0b1a2e"), cor, 120, 4, 4)
	frame.add_theme_stylebox_override("panel", fs)
	frame.position = center - Vector2(115, 115)
	frame.size = Vector2(230, 230)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	ring.add_child(frame)
	var pic := TextureRect.new()
	pic.texture = Fichas.portrait(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(222, 222)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	# espaços em volta
	var eq := Itens.equipped(id)
	for tipo in Itens.slots(id):
		var ang := deg_to_rad(float(ANEL[tipo]))
		var slot := _slot(id, tipo, eq)
		slot.position = center + Vector2(cos(ang), sin(ang)) * radius - Vector2(48, 48)
		ring.add_child(slot)
	# totais
	var parts := []
	for st in Itens.STATS:
		var v := Itens.stat(id, st)
		if v > 0:
			parts.append(Itens.stat_text(st, v))
	var tot := _wrap("Equipamento: " + (", ".join(parts) if parts else "nada ainda — derrote monstros e abra baús!"), 14, ACCENT, 520)
	tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tot)
	col.add_child(_lbl("Clique num espaço para ver na bolsa só as peças dele · " + ("%s: o item de ataque (sem luva)" % Itens.slot_name(id, "arma").to_lower() if Itens.ARMA_PROPRIA.has(id) else "arma ou luva: só uma"), 12, DIM))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sp)
	var close := _btn("Fechar [%s]" % Data.key_name("melhorias"), func(): _window.visible = false)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(close)

func _slot(id: String, tipo: String, eq: Dictionary) -> Control:
	var item: Dictionary = eq.get(tipo, {})
	var on := filtro == tipo
	var cor := _rar(item)
	var p := PanelContainer.new()
	p.size = Vector2(96, 96)
	p.custom_minimum_size = Vector2(96, 96)
	p.add_theme_stylebox_override("panel", _style(Color(cor, 0.16) if not item.is_empty() else Color("0b1a2ef0"), ACCENT if on else cor.darkened(0.15), 48, 4 if on else 2, 4))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var ic := _lbl(Itens.slot_icon(id, tipo), 32, cor if not item.is_empty() else Color(1, 1, 1, 0.3))
	ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ic)
	var t := _lbl(Itens.slot_name(id, tipo).get_slice(" ", 0).to_upper(), 10, ACCENT if on else CREAM, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	p.tooltip_text = Itens.full_name(item) + "\n" + Itens.describe(item) if not item.is_empty() else "%s — vazio" % Itens.slot_name(id, tipo)
	return _click(p, func():
		if filtro == tipo:
			filtro = ""
			sel = {}
		else:
			filtro = tipo
			sel = {"onde": "vestido", "chave": tipo} if not item.is_empty() else {})

## Direita: bolsa (filtrada pelo espaço escolhido) e a peça escolhida.
func _build_bag(id: String) -> void:
	var bag := Itens.bag()
	var eq := Itens.equipped(id)
	var list := []
	for i in bag.size():
		if filtro == "" or bag[i]["tipo"] == filtro:
			list.append(i)
	list.sort_custom(func(x, y):
		var rx: int = Itens.RARIDADE_ORDEM.find(bag[x]["raridade"])
		var ry: int = Itens.RARIDADE_ORDEM.find(bag[y]["raridade"])
		return rx > ry if rx != ry else Itens.score(bag[x]) > Itens.score(bag[y]))
	var sub := "%d de %d" % [bag.size(), Itens.BAG_SIZE] if filtro == "" else "%s · %d" % [Itens.slot_name(id, filtro), list.size()]
	var a := _card("Bolsa", sub, 470)
	_body.add_child(a[0])
	var col: VBoxContainer = a[1]
	if filtro != "":
		var all := _btn("Mostrar tudo", func():
			filtro = ""
			sel = {}
			_dirty = true, false, 13)
		all.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(all)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	var total: int = maxi(list.size(), 10) if filtro != "" else Itens.BAG_SIZE
	total = mini(total, 15) if sel.size() > 0 else total
	for k in total:
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(80, 70)
		if k < list.size():
			var i: int = list[k]
			var item: Dictionary = bag[i]
			var cor := _rar(item)
			var on: bool = sel.get("onde", "") == "bolsa" and int(sel.get("chave", -1)) == i
			cell.add_theme_stylebox_override("panel", _style(Color(cor, 0.12), ACCENT if on else cor.darkened(0.2), 6, 3 if on else 2, 4))
			var v := VBoxContainer.new()
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_theme_constant_override("separation", 0)
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(v)
			var ic := _lbl(Itens.item_icon(item), 24, cor if Itens.can_equip(id, item) else cor.darkened(0.55))
			if not Itens.can_equip(id, item):
				ic.modulate.a = 0.3 # não serve pra esse personagem
			ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(ic)
			var cur := Itens.occupant(id, item["tipo"])
			var better := cur.is_empty() or Itens.score(item) > Itens.score(cur)
			var tag := _lbl(("▲ " if better else "") + str(Itens.RARIDADES[item["raridade"]]["nome"]).to_upper(), 9, cor, true)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(tag)
			_click(cell, func(): sel = {"onde": "bolsa", "chave": i})
		else:
			cell.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0.02), NAVY_LINE, 6, 1, 4))
		grid.add_child(cell)
	if filtro != "" and list.is_empty():
		col.add_child(_wrap("Nenhum(a) %s na bolsa. Derrote monstros, abra baús ou compre na Loja." % str(Itens.TIPOS[filtro]["nome"]).to_lower(), 13, MUTED, 430))
	# peça escolhida
	var item := {}
	if sel.get("onde", "") == "bolsa" and int(sel["chave"]) < bag.size():
		item = bag[int(sel["chave"])]
	elif sel.get("onde", "") == "vestido":
		item = eq.get(str(sel["chave"]), {})
	if item.is_empty():
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(sp)
		col.add_child(_wrap("Clique numa peça para ver os detalhes. ▲ = melhor que a vestida.", 13, DIM, 430))
		return
	var cor := _rar(item)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _style(Color(cor, 0.08), cor, 8, 2, 12))
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	box.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	top.add_child(_lbl(Itens.item_icon(item), 44, cor))
	var names := VBoxContainer.new()
	names.add_child(_wrap(Itens.full_name(item).to_upper(), 15, cor, 340))
	names.get_child(0).add_theme_font_override("font", FONT)
	names.add_child(_lbl("%s · %s" % [Itens.RARIDADES[item["raridade"]]["nome"], Itens.TIPOS[item["tipo"]]["nome"]], 13, DIM))
	top.add_child(names)
	v.add_child(_wrap(Itens.describe(item), 14, CREAM, 420))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	v.add_child(buttons)
	if sel["onde"] == "bolsa":
		var cur := Itens.occupant(id, item["tipo"])
		var cmp := "Espaço vazio: vestir só melhora." if cur.is_empty() else ("Melhor que a vestida (%s)." % Itens.full_name(cur) if Itens.score(item) > Itens.score(cur) else "Pior ou igual à vestida (%s)." % Itens.full_name(cur))
		if not cur.is_empty() and cur["tipo"] != item["tipo"]:
			cmp += " Arma e luva não vão juntas."
		if not Itens.can_equip(id, item):
			cmp = "%s não usa %s: o item de ataque é o %s." % [str(Data.character(id)["nome"]).get_slice(" ", 0), str(Itens.TIPOS[item["tipo"]]["nome"]).to_lower(), Itens.slot_name(id, "arma").to_lower()]
		elif item["tipo"] == "arma" and Itens.ARMA_PROPRIA.has(id):
			cmp += " Vestida, vira %s (mesmos atributos)." % Itens.slot_name(id, "arma").to_lower()
		v.add_child(_wrap(cmp, 12, DIM, 420))
		var idx: int = sel["chave"]
		if Itens.can_equip(id, item):
			buttons.add_child(_btn("EQUIPAR", func():
				var tipo: String = item["tipo"]
				Itens.equip_from_bag(id, idx)
				sel = {"onde": "vestido", "chave": tipo}
				_dirty = true, true, 16))
		buttons.add_child(_btn("Jogar fora", func():
			Itens.discard(idx)
			sel = {}
			_dirty = true, false, 14))
	else:
		v.add_child(_lbl("Vestida agora.", 12, DIM))
		var tipo: String = sel["chave"]
		buttons.add_child(_btn("Tirar (vai para a bolsa)", func():
			Itens.unequip(id, tipo)
			sel = {}
			_dirty = true, false, 14))

func _character() -> String:
	var p = world.local_player if world else null
	return p.character_id if is_instance_valid(p) else ""

func _upgrade(m: String) -> void:
	var id := _character()
	if id != "" and Prog.upgrade(id, m):
		world.show_toast("%s melhorada!" % Prog.MELHORIAS[m]["nome"])

func _process(_delta: float) -> void:
	var id := _character()
	_xp_bar.get_parent().visible = id != ""
	if id == "":
		_window.visible = false
		return
	var blocked: bool = world._story_panel.visible or world._pause_panel.visible
	if Input.is_action_just_pressed("melhorias") and not blocked:
		_window.visible = not _window.visible
		_dirty = true
	if _window.visible and (blocked or Input.is_action_just_pressed("pausar")):
		_window.visible = false
	if _window.visible:
		for i in Prog.ORDEM.size():
			if Input.is_physical_key_pressed(KEY_1 + i):
				if not _keys_down.has(i):
					_keys_down[i] = true
					_upgrade(Prog.ORDEM[i])
			else:
				_keys_down.erase(i)
		if _dirty:
			_dirty = false
			_refresh(id)

	var d := Prog.of(id)
	var key := "%s|%s" % [id, d]
	if key == _shown_key:
		return
	_shown_key = key
	var lvl := int(d["nivel"])
	var need := Prog.xp_para_subir(lvl)
	var maxed := lvl >= Prog.MAX_LEVEL
	_xp_bar.max_value = need
	_xp_bar.value = need if maxed else int(d["xp"])
	_xp_text.text = "Nível %d   %s" % [lvl, "MÁXIMO" if maxed else "%d/%d XP" % [int(d["xp"]), need]]
	if int(d["pontos"]) > 0:
		_xp_text.text += "   ★ %d ponto%s — [%s]" % [int(d["pontos"]), "" if int(d["pontos"]) == 1 else "s", Data.key_name("melhorias")]
