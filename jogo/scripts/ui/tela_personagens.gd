extends Control
## Tela 1 do menu: escolha do herói, com vitrine 3D e ficha completa.

const Fichas := preload("res://scripts/ui/fichas.gd")
const Preview := preload("res://scripts/ui/preview_3d.gd")
const DISPLAY_FONT := preload("res://assets/ui/Bungee.ttf")
const Habilidades := preload("res://scripts/kits/habilidades.gd")

var main: Node
var _root: Control
var preview: Preview
var shown := ""
var _cards: Dictionary = {}
var _tags: Dictionary = {}
var _name: Label
var _role: Label
var _level: Label
var _story: Label
var _stats: VBoxContainer
var _abilities: VBoxContainer
var _xp: ProgressBar
var _xp_text: Label
var _players: VBoxContainer
var _wait: Label
var _demo_buttons: Dictionary = {}
const SHORT := {"devorador": "Devorador", "palito": "Palito", "tatame": "Tatame", "eclipse": "Eclipse", "raquetador": "Raquetador",
	"joelho": "Joelho", "prompt": "Prompt", "elimar": "Elimar", "mister": "Mister", "ceo": "CEO"}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background()
	var root := Control.new()
	root.anchor_left = 0.5
	root.anchor_right = 0.5
	root.anchor_top = 0.5
	root.anchor_bottom = 0.5
	root.offset_left = -800
	root.offset_right = 800
	root.offset_top = -450
	root.offset_bottom = 450
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_root = root

	# Cabeçalho
	var title := _display("ESCOLHA SEU HERÓI", 46, Color("fff0ce"))
	title.position = Vector2(42, 22)
	root.add_child(title)
	var mode: Label = main.label(("Sala com até 4 jogadores" if Net.online else "Jogando sozinho") + ("  ·  porta %d" % Net.PORT if Net.online and Net.is_host() else ""), 17, Color("79e6e8"))
	mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	mode.autowrap_mode = TextServer.AUTOWRAP_OFF
	mode.position = Vector2(46, 84)
	root.add_child(mode)
	root.add_child(_steps(1))

	# Grade de retratos
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.position = Vector2(42, 124)
	root.add_child(grid)
	# ordem por classe: Tanque, Dano, Controlador (o selo no canto diz a classe)
	for id in Fichas.da_classe("tanque") + Fichas.da_classe("dano") + Fichas.da_classe("controlador"):
		grid.add_child(_card(id))

	# Jogadores na sala
	var team_box := PanelContainer.new()
	team_box.position = Vector2(42, 680)
	team_box.custom_minimum_size = Vector2(432, 130)
	root.add_child(team_box)
	var team_col := VBoxContainer.new()
	team_box.add_child(team_col)
	var team_title: Label = main.label("JOGADORES", 15, Color("acc6dc"))
	team_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	team_col.add_child(team_title)
	_players = VBoxContainer.new()
	_players.add_theme_constant_override("separation", 2)
	team_col.add_child(_players)

	# Vitrine 3D
	preview = Preview.new()
	preview.position = Vector2(500, 150)
	preview.size = Vector2(520, 560)
	root.add_child(preview)
	_name = _display("", 40, Color.WHITE)
	_name.position = Vector2(500, 108)
	_name.size = Vector2(520, 50)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_name)
	var hint: Label = main.label("arraste para girar", 14, Color("8fb3c9"))
	hint.position = Vector2(500, 700)
	hint.size = Vector2(520, 20)
	root.add_child(hint)
	var demo := HBoxContainer.new()
	demo.alignment = BoxContainer.ALIGNMENT_CENTER
	demo.add_theme_constant_override("separation", 10)
	demo.position = Vector2(500, 728)
	demo.size = Vector2(520, 50)
	root.add_child(demo)
	for entry in [["atacar", "Golpe"], ["tecnica", "Técnica"], ["especial", "Especial"], ["rolar", "Rolar"]]:
		var state: String = entry[0]
		var b: Button = main.button(entry[1], func(): preview.play(state))
		b.add_theme_font_size_override("font_size", 17)
		demo.add_child(b)
		_demo_buttons[state] = b

	# Ficha
	var sheet := PanelContainer.new()
	sheet.position = Vector2(1046, 110)
	sheet.custom_minimum_size = Vector2(512, 700)
	sheet.size = Vector2(512, 700)
	root.add_child(sheet)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	sheet.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	_role = main.label("", 17, Color("ffb64d"))
	_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_role)
	_level = main.label("", 17, Color("fff0ce"))
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_level.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(_level)
	_story = main.label("", 16, Color("c9d6e2"))
	_story.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_story.custom_minimum_size.y = 66
	col.add_child(_story)
	_stats = VBoxContainer.new()
	_stats.add_theme_constant_override("separation", 3)
	col.add_child(_stats)
	col.add_child(HSeparator.new())
	_abilities = VBoxContainer.new()
	_abilities.add_theme_constant_override("separation", 8)
	_abilities.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_abilities)
	_xp_text = main.label("", 14, Color("acc6dc"))
	_xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_xp_text)
	_xp = ProgressBar.new()
	_xp.show_percentage = false
	_xp.custom_minimum_size.y = 10
	col.add_child(_xp)

	# Rodapé
	var back: Button = main.button("◀  Sair da sala" if Net.online else "◀  Voltar", func():
		Net.leave()
		main.show_title())
	back.position = Vector2(42, 834)
	root.add_child(back)
	_wait = main.label("", 17, Color("ffd58a"))
	_wait.position = Vector2(500, 842)
	_wait.size = Vector2(520, 30)
	root.add_child(_wait)
	var vol: Control = main.volume_row()
	vol.position = Vector2(240, 834)
	root.add_child(vol)
	var go: Button = main.button("ESCOLHER CAPÍTULO  ▶", func(): main.show_map())
	main._primary(go)
	go.add_theme_font_size_override("font_size", 22)
	go.position = Vector2(1218, 826)
	go.custom_minimum_size = Vector2(340, 58)
	root.add_child(go)

	refresh()
	var mine: String = Net.players.get(Net.my_id(), {}).get("personagem", "devorador")
	show_character(mine)

func _background() -> void:
	var bg := TextureRect.new()
	bg.texture = preload("res://assets/ui/portal.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color("3a4a5e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.06, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func _display(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", DISPLAY_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l

## "① HERÓI — ② MAPA" no canto.
func _steps(current: int) -> Control:
	var row := HBoxContainer.new()
	row.position = Vector2(1180, 36)
	row.add_theme_constant_override("separation", 10)
	for i in 2:
		var on := i + 1 == current
		var l := _display(["1  HERÓI", "2  MAPA"][i], 20, Color("ffb64d") if on else Color("5d7489"))
		row.add_child(l)
		if i == 0:
			var line: Label = main.label("———", 20, Color("5d7489"))
			line.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(line)
	return row

func _card(id: String) -> Control:
	var info: Dictionary = Data.character(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(136, 168)
	b.icon = Fichas.portrait(id)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.text = SHORT.get(id, str(info["nome"]))
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", info["cor"].lerp(Color.WHITE, 0.35))
	b.disabled = not info["jogavel"]
	b.pivot_offset = b.custom_minimum_size / 2
	b.mouse_entered.connect(func():
		create_tween().tween_property(b, "scale", Vector2.ONE * 1.06, 0.1)
		show_character(id))
	b.mouse_exited.connect(func():
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.1)
		var mine: String = Net.players.get(Net.my_id(), {}).get("personagem", "")
		if mine != "" and mine != id:
			show_character(mine))
	b.pressed.connect(func():
		Som.play("clique")
		Net.choose_character(id)
		show_character(id, true))
	_cards[id] = b
	# Selo de nível e marcador de quem escolheu
	var lvl := Label.new()
	lvl.text = "Nv %d" % Prog.nivel(id)
	lvl.add_theme_font_size_override("font_size", 13)
	lvl.add_theme_color_override("font_color", Color("fff0ce"))
	lvl.add_theme_color_override("font_outline_color", Color.BLACK)
	lvl.add_theme_constant_override("outline_size", 4)
	lvl.position = Vector2(8, 4)
	lvl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(lvl)
	var tag := Label.new()
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", Color("ffb64d"))
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.add_theme_constant_override("outline_size", 4)
	tag.position = Vector2(8, 22)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tag)
	_tags[id] = tag
	var cls := Fichas.classe(id)
	var cl := Label.new()
	cl.text = Fichas.CLASSE_NOME[cls].to_upper()
	cl.add_theme_font_size_override("font_size", 11)
	cl.add_theme_color_override("font_color", Fichas.CLASSE_COR[cls])
	cl.add_theme_color_override("font_outline_color", Color.BLACK)
	cl.add_theme_constant_override("outline_size", 4)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cl.position = Vector2(0, 4)
	cl.size = Vector2(128, 16)
	cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cl)
	return b

## Mostra a ficha e o modelo do personagem. "picked" faz ele comemorar.
func show_character(id: String, picked := false) -> void:
	var info: Dictionary = Data.character(id)
	if info.is_empty():
		return
	var ficha: Dictionary = Fichas.HEROIS.get(id, {})
	if id != shown:
		shown = id
		preview.show_model("personagens", id, info["cor"])
		_name.text = str(info["nome"]).to_upper()
		_name.add_theme_color_override("font_color", info["cor"].lerp(Color.WHITE, 0.3))
		_role.text = ficha.get("papel", "")
		_story.text = ficha.get("historia", "")
		_fill_stats(id, ficha)
		_fill_abilities(info)
		for state in _demo_buttons:
			_demo_buttons[state].disabled = not preview.has_state(state)
	_level.text = "Nível %d" % Prog.nivel(id)
	var d: Dictionary = Prog.of(id)
	var need: int = Prog.xp_para_subir(Prog.nivel(id))
	_xp.max_value = max(1, need)
	_xp.value = int(d.get("xp", 0))
	_xp_text.text = "XP %d/%d  ·  %d ponto(s) para gastar na árvore (Tab dentro da fase)" % [int(d.get("xp", 0)), need, int(d.get("pontos", 0))]
	if picked:
		preview.play("especial" if preview.has_state("especial") else "atacar")

func _fill_stats(id: String, ficha: Dictionary) -> void:
	for c in _stats.get_children():
		c.queue_free()
	var hp: float = Prog.max_hp(id)
	_stats.add_child(_bar("Vida", clampi(int(round(hp / 6.0)), 1, 5), "%d" % int(hp), Color("e0525a")))
	_stats.add_child(_bar("Dano", int(ficha.get("dano", 3)), "", Color("ffb64d")))
	_stats.add_child(_bar("Velocidade", int(ficha.get("velocidade", 3)), "", Color("66dae0")))
	_stats.add_child(_bar("Alcance", int(ficha.get("alcance", 1)), "longe" if int(ficha.get("alcance", 1)) >= 4 else "perto" if int(ficha.get("alcance", 1)) <= 2 else "médio", Color("9fe870")))
	_stats.add_child(_bar("Dificuldade", int(ficha.get("dificuldade", 3)), "", Color("c49aff")))

func _bar(title: String, value: int, extra: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var l: Label = main.label(title, 16, Color("acc6dc"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size.x = 120
	row.add_child(l)
	for i in 5:
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(46, 14)
		seg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seg.color = color if i < value else Color(1, 1, 1, 0.08)
		row.add_child(seg)
	var e: Label = main.label(extra, 15, Color("fff0ce"))
	e.custom_minimum_size.x = 60
	row.add_child(e)
	return row

func _keycap(text: String, color: Color) -> PanelContainer:
	var key := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color.darkened(0.65)
	style.border_color = color
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(4)
	key.add_theme_stylebox_override("panel", style)
	key.custom_minimum_size = Vector2(70, 0)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k: Label = main.label(text, 12 if text.length() > 2 else 24, color)
	k.add_theme_font_override("font", DISPLAY_FONT)
	k.autowrap_mode = TextServer.AUTOWRAP_OFF
	k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.add_child(k)
	return key

func _ability_texts(title: String, tag: String, body: String, width := 330) -> VBoxContainer:
	var txt := VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.add_theme_constant_override("separation", 0)
	txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n: Label = main.label(title, 17, Color.WHITE)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(n)
	if tag != "":
		var t: Label = main.label(tag, 12, Color("ffd36b"))
		t.autowrap_mode = TextServer.AUTOWRAP_OFF
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(t)
	txt.add_child(head)
	var d: Label = main.label(body, 13, Color("b9c8d6"))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	d.custom_minimum_size.x = width
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt.add_child(d)
	return txt

func _icon(id: String, key: String, forte: bool, side := 56) -> Control:
	var ic: Control = preload("res://scripts/ui/icone_habilidade.gd").new()
	ic.custom_minimum_size = Vector2(side, side)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.key = key
	ic.forte = forte
	var info: Array = Habilidades.icone(shown, id)
	ic.set_icon(info[0], info[1], info[2])
	return ic

const SLOT_COLORS := {"q": Color("66dae0"), "r": Color("9fb8ff"), "e": Color("ffb64d")}

## Passiva + os 3 espaços de habilidade (clique pra trocar).
func _fill_abilities(info: Dictionary) -> void:
	for c in _abilities.get_children():
		c.queue_free()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_keycap("PASSIVA", Color("9fe870")))
	row.add_child(_ability_texts(str(info.get("passiva", "")), "", str(info.get("passiva_desc", "")), 380))
	_abilities.add_child(row)
	var head: Label = main.label("HABILIDADES  ·  clique para trocar", 13, Color("ffb64d"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_abilities.add_child(head)
	var lo: Dictionary = Habilidades.loadout(shown)
	for slot in Habilidades.SLOTS:
		var id: String = lo[slot]
		var b := Button.new()
		b.custom_minimum_size = Vector2(480, 66)
		b.name = "Slot_" + slot
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 10)
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 6
		inner.offset_right = -6
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(_icon(id, Data.slot_key(slot), slot == "e"))
		var cd := Habilidades.cd_total(shown, id)
		var cat_n := str(Habilidades.Categorias.NOMES.get(Habilidades.categoria_do_slot(slot), ""))
		var tag := cat_n + ("  ·  recarga %d s" % int(cd) if cd > 0 else "")
		inner.add_child(_ability_texts(Habilidades.nome(shown, id), tag.strip_edges(), Habilidades.desc(shown, id)))
		var arrow: Label = main.label("▾", 20, Color("acc6dc"))
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(arrow)
		b.add_child(inner)
		b.pressed.connect(func():
			Som.play("clique")
			_open_picker(slot))
		_abilities.add_child(b)

var _picker: PanelContainer

## Lista de opções para um espaço.
func _open_picker(slot: String) -> void:
	if is_instance_valid(_picker):
		_picker.queue_free()
	_picker = PanelContainer.new()
	_picker.position = Vector2(1040, 104)
	_picker.custom_minimum_size = Vector2(524, 712)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("060d19")
	st.border_color = SLOT_COLORS[slot]
	st.set_border_width_all(3)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(16)
	_picker.add_theme_stylebox_override("panel", st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_picker.add_child(col)
	var cat_name := str(Habilidades.Categorias.NOMES.get(Habilidades.categoria_do_slot(slot), ""))
	var title := _display("HABILIDADE [%s] · %s" % [Data.slot_key(slot), cat_name.to_upper()], 24, SLOT_COLORS[slot])
	col.add_child(title)
	var sub: Label = main.label("Cada tecla tem uma categoria: [Q] Dano, [R] Defesa, [E] Controle. Aqui só aparecem as de %s." % cat_name, 14, Color("acc6dc"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sub.custom_minimum_size.x = 488
	sub.add_theme_font_size_override("font_size", 13)
	col.add_child(sub)
	var lo: Dictionary = Habilidades.loadout(shown)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for id in Habilidades.options(slot, shown):
		var b := Button.new()
		b.custom_minimum_size = Vector2(484, 76)
		var inner := HBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 10
		inner.offset_right = -10
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cd := Habilidades.cd_total(shown, id)
		var tag := ("universal" if Habilidades.aba(id) == "universal" else "") + ("  ·  %d s" % int(cd) if cd > 0 else "")
		tag = tag.trim_prefix("  ·  ")
		for other in lo:
			if lo[other] == id:
				tag += "  ·  no [%s]" % other.to_upper()
		inner.add_theme_constant_override("separation", 10)
		inner.add_child(_icon(id, "", slot == "e", 52))
		inner.add_child(_ability_texts(Habilidades.nome(shown, id), tag, Habilidades.desc(shown, id), 400))
		b.add_child(inner)
		if lo[slot] == id:
			var sel := StyleBoxFlat.new()
			sel.bg_color = Color("22435b")
			sel.border_color = SLOT_COLORS[slot]
			sel.set_border_width_all(2)
			sel.set_corner_radius_all(6)
			b.add_theme_stylebox_override("normal", sel)
		b.pressed.connect(func():
			Som.play("clique")
			Habilidades.choose(shown, slot, id)
			_picker.queue_free()
			_fill_abilities(Data.character(shown))
			preview.play("especial" if slot == "e" else "tecnica"))
		list.add_child(b)
	var close: Button = main.button("Cancelar", func(): _picker.queue_free())
	col.add_child(close)
	_root.add_child(_picker)

## Atualiza quem escolheu quem (chamado quando a lista de jogadores muda).
func refresh() -> void:
	if not is_instance_valid(_players):
		return
	for c in _players.get_children():
		c.queue_free()
	for id in _tags:
		_tags[id].text = ""
		_cards[id].remove_theme_stylebox_override("normal")
	var ids := Net.players.keys()
	ids.sort()
	for pid in ids:
		var p: Dictionary = Net.players[pid]
		var c: Dictionary = Data.character(p["personagem"])
		var tag := " (anfitrião)" if pid == 1 and Net.online else ""
		var you := " — você" if pid == Net.my_id() else ""
		var lvl: int = p.get("niveis", {}).get(p["personagem"], 1)
		var line: Label = main.label("● %s%s%s: %s (Nv %d)" % [p["nome"], tag, you, c["nome"], lvl], 16, c["cor"].lerp(Color.WHITE, 0.25))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_players.add_child(line)
		var id: String = p["personagem"]
		if _tags.has(id):
			_tags[id].text = ("VOCÊ" if pid == Net.my_id() else str(p["nome"]).left(8)) if _tags[id].text == "" else _tags[id].text + " +1"
			if pid == Net.my_id():
				var sel := StyleBoxFlat.new()
				sel.bg_color = Color("22435b")
				sel.border_color = c["cor"]
				sel.set_border_width_all(3)
				sel.set_corner_radius_all(6)
				sel.set_content_margin_all(8)
				_cards[id].add_theme_stylebox_override("normal", sel)
	_wait.text = "" if Net.is_host() else "O anfitrião escolhe o capítulo e começa."
