extends Control
## Menu principal (tela de título) organizado em abas:
## Jogar · Heróis · Mapa · Equipamento · Habilidades, com versão, salas e configurações no topo
## e a faixa de atualização logo abaixo (só quando sai versão nova).
## Os menus de dentro da sala (tela_personagens.gd e mapa_mundo.gd) continuam cuidando da rede.

const Fichas := preload("res://scripts/ui/fichas.gd")
const Habilidades := preload("res://scripts/kits/habilidades.gd")
const Icone := preload("res://scripts/ui/icone_habilidade.gd")
const Preview := preload("res://scripts/ui/preview_3d.gd")
const Atualizador := preload("res://scripts/atualizador.gd")
const FONT := preload("res://assets/ui/Bungee.ttf")

const ACCENT := Color("ffb64d")
const ACCENT_DARK := Color("b85717")
const CREAM := Color("fff0ce")
const TEAL := Color("79e6e8")
const CYAN := Color("66dae0")
const MUTED := Color("acc6dc")
const DIM := Color("8fb3c9")
const NAVY := Color("091528f5")
const NAVY_LINE := Color("30536a")
const BTN := Color("142841")
const BG := Color(0.07, 0.06, 0.09)
const RED := Color("ff8a7a")
const PURPLE := Color("c79bff")

const TABS := [["jogar", "Jogar"], ["herois", "Heróis"], ["mapa", "Mapa"], ["estatisticas", "Estatísticas"], ["loja", "Loja"]]
const Moeda := preload("res://scripts/ui/moeda.gd") # habilidades e inventário ficam dentro do herói
const NOVIDADES := ["Capítulo 2 novo: A Ilha do Rascunho · Ato 1 — A Vila Desbotada (libera ao vencer a Ilha da Fome)",
	"7 monstros novos, cada um com mecânica própria, e o guardião O Curador (3 fases)",
	"Som em cada ação dos monstros novos, mais emboscadas e gráficos novos (luz, névoa, brilho, água)",
	"Configurações > Vídeo: escolha a qualidade gráfica (baixa, média, alta)"]

var main: Node
var message := ""
var hero := "palito"
var tab := ""
var chapter_sel := -1
var item_sel := {} # {"onde": "vestido"/"bolsa", "chave": tipo ou índice}
var gear_filter := "" # mochila: tipo escolhido na esquerda ("" = tudo)
var stats_hero := "" # aba Estatísticas: "" = todos os heróis
var hero_open := false # aba Heróis: menu do herói aberto (Habilidades · Inventário · Descrição)
var hero_sub := "habilidades"
var _embedded := false # dentro do menu do herói: as abas não desenham o próprio cabeçalho
var hab_slot := "r"
var hab_filter := "personagem"
var updater: Control

var _tab_buttons := {}
var _underline: ColorRect
var _content: Control
var _strip: PanelContainer
var _strip_text: Label
var _settings: Control
var _settings_body: VBoxContainer
var _settings_buttons := {}
var _join: Control
var _status: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero = Data.last_hero if Data.is_playable(Data.last_hero) else "palito"
	var bg := TextureRect.new()
	bg.texture = preload("res://assets/ui/portal.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color("6f8aa6")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.08, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_content = Control.new()
	_content.position = Vector2(0, 76)
	_content.size = Vector2(1600, 824)
	add_child(_content)
	_build_top()
	_build_update_strip()
	Net.players_changed.connect(_on_players_changed)
	show_tab("jogar")

func _process(_delta: float) -> void:
	# a faixa só aparece quando o atualizador achou versão nova
	var show_strip: bool = is_instance_valid(updater) and updater._button.visible
	if show_strip != _strip.visible:
		_strip.visible = show_strip
		_layout_content()
	if show_strip:
		var latest: Dictionary = Atualizador._latest
		_strip_text.text = str(latest.get("notas", "")).get_slice("\n", 0).left(90)
	if Input.is_action_just_pressed("ui_cancel"):
		if is_instance_valid(_settings):
			_settings.queue_free()
		elif is_instance_valid(_join):
			_close_join()

func _layout_content() -> void:
	var top := 76.0 + (44.0 if _strip.visible else 0.0)
	_content.position = Vector2(0, top)
	_content.size = Vector2(1600, 900 - top)
	if tab != "":
		var t := tab
		tab = ""
		show_tab(t)

# ---------- peças visuais ----------

static func panel_style(bg := NAVY, line := NAVY_LINE, radius := 10, border := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = line
	s.set_border_width_all(border)
	s.set_content_margin_all(18)
	return s

func _label(text: String, size := 18, color := Color.WHITE, display := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if display:
		l.add_theme_font_override("font", FONT)
	return l

func _wrap(text: String, size: int, color: Color, width: float) -> Label:
	var l := _label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l

func _title(text: String, size := 44) -> Label:
	var l := _label(text, size, CREAM, true)
	l.add_theme_color_override("font_shadow_color", Color("297483"))
	l.add_theme_constant_override("shadow_offset_y", 5)
	l.add_theme_constant_override("shadow_offset_x", 0)
	return l

func _kicker(text: String) -> Label:
	return _label(text.to_upper(), 14, TEAL, true)

func _button(text: String, action: Callable, primary := false, size := 17) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func(): Som.play("clique"))
	b.pressed.connect(action)
	if primary:
		for state in ["normal", "hover", "pressed", "focus"]:
			var s := StyleBoxFlat.new()
			s.bg_color = ACCENT if state == "normal" else Color("ffda87")
			s.set_corner_radius_all(5)
			s.content_margin_left = 22
			s.content_margin_right = 22
			s.content_margin_top = 11
			s.content_margin_bottom = 11
			s.border_width_bottom = 4
			s.border_color = ACCENT_DARK
			b.add_theme_stylebox_override(state, s)
			b.add_theme_color_override("font_" + state + "_color", BG)
		b.add_theme_color_override("font_color", BG)
		b.add_theme_font_override("font", FONT)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = BTN
		s.set_corner_radius_all(5)
		s.border_color = NAVY_LINE
		s.set_border_width_all(1)
		s.content_margin_left = 18
		s.content_margin_right = 18
		s.content_margin_top = 10
		s.content_margin_bottom = 10
		b.add_theme_stylebox_override("normal", s)
		var h := s.duplicate()
		h.bg_color = Color("22435b")
		h.border_color = CYAN
		h.set_border_width_all(2)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("focus", h)
		var d := s.duplicate()
		d.bg_color = Color(0.11, 0.1, 0.13)
		b.add_theme_stylebox_override("disabled", d)
	return b

func _chip(text: String, color := MUTED) -> PanelContainer:
	var p := PanelContainer.new()
	var s := panel_style(Color(0.03, 0.07, 0.13, 0.85), color.darkened(0.35), 4, 1)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.add_child(_label(text.to_upper(), 12, color, true))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p

func _card(title := "", subtitle := "") -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	p.add_child(box)
	if title != "":
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 10)
		head.add_child(_label(title.to_upper(), 16, ACCENT, true))
		if subtitle != "":
			var sub := _label(subtitle, 13, DIM)
			sub.size_flags_vertical = Control.SIZE_SHRINK_END
			head.add_child(sub)
		box.add_child(head)
	return [p, box]

func _bar(value: int, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	for i in 5:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(26, 10)
		c.color = color if i < value else Color(1, 1, 1, 0.1)
		row.add_child(c)
	return row

func _portrait(id: String, side: float, selected := false) -> PanelContainer:
	var frame := PanelContainer.new()
	var s := panel_style(Color("0b1a2e"), ACCENT if selected else NAVY_LINE, 6, 3 if selected else 1)
	s.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", s)
	var pic := TextureRect.new()
	pic.texture = Fichas.portrait(id)
	pic.custom_minimum_size = Vector2(side, side)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	return frame

func _icon(id: String, key: String, side := 54.0) -> Control:
	var ic: Control = Icone.new()
	ic.custom_minimum_size = Vector2(side, side)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info: Array = Habilidades.icone(hero, id)
	ic.key = key
	ic.forte = key == "E"
	ic.set_icon(info[0], info[1], info[2])
	return ic

func _gear(side: float) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(side, side)
	g.draw.connect(func():
		var c := Vector2(side, side) / 2
		for i in 8:
			var a := TAU * i / 8.0
			var d := Vector2(cos(a), sin(a))
			g.draw_line(c + d * side * 0.22, c + d * side * 0.42, CREAM, side * 0.14)
		g.draw_circle(c, side * 0.3, CREAM)
		g.draw_circle(c, side * 0.13, Color("0d1c30")))
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g

## Botão "invisível" que cobre um cartão (para clicar em retratos, itens e capítulos).
func _clickable(c: Control, action: Callable) -> Control:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.pressed.connect(func(): Som.play("clique"))
	b.pressed.connect(action)
	c.add_child(b)
	return c

## Um clique faz "single"; dois cliques seguidos fazem "double" (o 1º clique já rodou o single).
func _clickable_double(c: Control, single: Callable, double: Callable) -> Control:
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	area.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			Som.play("clique")
			if ev.double_click:
				double.call()
			else:
				single.call())
	c.add_child(area)
	return c

func _grow(c: Control, ratio := 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	return c

func _spacer(vertical := false) -> Control:
	var s := Control.new()
	if vertical:
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s

# ---------- topo ----------

func _build_top() -> void:
	var bar := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("060f1df2")
	s.border_color = NAVY_LINE
	s.border_width_bottom = 2
	bar.add_theme_stylebox_override("panel", s)
	bar.size = Vector2(1600, 76)
	add_child(bar)
	var logo := HBoxContainer.new()
	logo.position = Vector2(36, 14)
	logo.add_theme_constant_override("separation", 10)
	bar.add_child(logo)
	for i in 2:
		var w := _label(["SCARY", "BOYS"][i], 34, [CREAM, ACCENT][i], true)
		w.add_theme_color_override("font_shadow_color", [Color("297483"), Color("ab461d")][i])
		w.add_theme_constant_override("shadow_offset_y", 3)
		logo.add_child(w)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	tabs.position = Vector2(400, 0)
	tabs.size = Vector2(760, 76)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(tabs)
	for t in TABS:
		var b := Button.new()
		b.text = t[1].to_upper()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 76)
		b.add_theme_font_override("font", FONT)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", MUTED)
		b.add_theme_color_override("font_hover_color", CREAM)
		b.add_theme_color_override("font_pressed_color", ACCENT)
		var pad := StyleBoxEmpty.new()
		pad.content_margin_left = 16
		pad.content_margin_right = 16
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, pad)
		b.pressed.connect(func(): Som.play("clique"))
		b.pressed.connect(show_tab.bind(t[0]))
		tabs.add_child(b)
		_tab_buttons[t[0]] = b
	_underline = ColorRect.new()
	_underline.color = ACCENT
	_underline.size = Vector2(0, 5)
	_underline.position = Vector2(0, 71)
	bar.add_child(_underline)
	var right := HBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.alignment = BoxContainer.ALIGNMENT_END
	right.position = Vector2(1000, 16)
	right.size = Vector2(564, 44)
	bar.add_child(right)
	right.add_child(_coins())
	right.add_child(_chip("v" + Atualizador.VERSAO, DIM))
	right.add_child(_button("Criar sala", _host, false, 15))
	right.add_child(_button("Entrar", open_join, false, 15))
	var cfg := _button("", open_settings.bind("audio"), false)
	cfg.custom_minimum_size = Vector2(46, 44)
	cfg.tooltip_text = "Configurações"
	var g := _gear(26)
	g.position = Vector2(10, 9)
	cfg.add_child(g)
	right.add_child(cfg)

func _build_update_strip() -> void:
	_strip = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.36, 0.2, 0.05, 0.92)
	s.border_color = ACCENT_DARK
	s.border_width_bottom = 2
	s.content_margin_left = 36
	s.content_margin_right = 36
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	_strip.add_theme_stylebox_override("panel", s)
	_strip.position = Vector2(0, 76)
	_strip.size = Vector2(1600, 44)
	_strip.visible = false
	add_child(_strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_strip.add_child(row)
	row.add_child(_label("NOVA VERSÃO", 15, ACCENT, true))
	_strip_text = _label("", 15, CREAM)
	_grow(_strip_text)
	_strip_text.clip_text = true
	row.add_child(_strip_text)
	# o atualizador de verdade fica aqui dentro (texto da versão + botão laranja)
	updater = Atualizador.new()
	updater.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if is_instance_valid(main):
		main.updater = updater
	updater.ready.connect(func():
		updater._info.visible = false
		updater._button.custom_minimum_size = Vector2(240, 34)
		updater._button.add_theme_font_size_override("font_size", 14)
		if is_instance_valid(main):
			main._primary(updater._button))
	row.add_child(updater)

# ---------- troca de aba ----------

func show_tab(name: String) -> void:
	var redirect := false
	if name in ["habilidades", "equipamento"]:
		redirect = true
		# viraram abas do menu do herói
		hero_sub = "habilidades" if name == "habilidades" else "inventario"
		hero_open = true
		item_sel = {}
		if tab == "herois":
			_rebuild(true)
			return
		name = "herois"
		tab = ""
	if name == "herois" and hero_open and not redirect:
		hero_open = false # clicar em Heróis de novo volta pro elenco
		if tab == "herois":
			_rebuild(true)
			return
	if name == tab:
		return
	tab = name
	for k in _tab_buttons:
		var b: Button = _tab_buttons[k]
		b.add_theme_color_override("font_color", ACCENT if k == name else MUTED)
	_rebuild(true)
	await get_tree().process_frame
	if not is_instance_valid(self) or tab != name:
		return
	var b: Button = _tab_buttons[name]
	var tw := create_tween().set_parallel()
	tw.tween_property(_underline, "position:x", b.position.x + 400 + 14, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_underline, "size:x", b.size.x - 28, 0.22)

## Refaz a aba atual (depois de trocar herói, item, habilidade...).
func _rebuild(animate := false) -> void:
	for c in _content.get_children():
		c.queue_free()
	var view := MarginContainer.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		view.add_theme_constant_override("margin_" + side, 48)
	view.add_theme_constant_override("margin_top", 18)
	view.add_theme_constant_override("margin_bottom", 26)
	_content.add_child(view)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	view.add_child(col)
	match tab:
		"jogar": _view_play(col)
		"herois": _view_hero_menu(col) if hero_open else _view_heroes(col)
		"mapa": _view_map(col)
		"estatisticas": _view_stats(col)
		"loja": _view_shop(col)
		"equipamento": _view_gear(col)
		"habilidades": _view_abilities(col)
	if animate:
		view.modulate.a = 0.0
		create_tween().tween_property(view, "modulate:a", 1.0, 0.25)

func _header(col: VBoxContainer, kicker: String, title: String, chips: Array, info: String, buttons: Array) -> void:
	if _embedded:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	col.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	_grow(left)
	row.add_child(left)
	left.add_child(_kicker(kicker))
	left.add_child(_title(title))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 10)
	for c in chips:
		meta.add_child(_chip(c[0], c[1]))
	if info != "":
		var l := _label(info, 15, MUTED)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		meta.add_child(l)
	left.add_child(meta)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 10)
	acts.size_flags_vertical = Control.SIZE_SHRINK_END
	for b in buttons:
		acts.add_child(b)
	row.add_child(acts)

func _row(col: Control, sep := 18) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", sep)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(r)
	return r

func _hero_name(id: String) -> String:
	return str(Data.character(id).get("nome", id))

func _done_count() -> int:
	return Data.chapters.filter(func(c): return c.get("id", "") in Data.completed).size()

## Capítulo mais avançado liberado e ainda não vencido (ou o último, se zerou).
func _next_chapter() -> int:
	for i in Data.chapters.size():
		if Data.chapter_unlocked(i) and not Data.chapters[i].get("id", "") in Data.completed:
			return i
	return max(0, Data.chapters.size() - 1)

func _chapter_short(c: Dictionary) -> String:
	var t := str(c.get("titulo", ""))
	return t.get_slice("— ", 1) if "— " in t else t

func _chapter_number(c: Dictionary) -> String:
	var t := str(c.get("titulo", ""))
	return t.get_slice(" —", 0) if " —" in t else ""

# ---------- ações ----------

func _pick_hero(id: String) -> void:
	hero = id
	Data.last_hero = id
	Data.save_config()
	item_sel = {}
	_rebuild()

func _solo(chapter := -1) -> void:
	Data.save_config()
	Net.start_solo()
	Net.choose_character(hero)
	if chapter >= 0 and Data.chapter_unlocked(chapter):
		Net.choose_chapter(chapter)
	Net.go_to_camp() # primeiro o acampamento: lá escolhe o mapa, troca de herói e chama amigos

func _host() -> void:
	Data.save_config()
	var err := Net.host_game()
	if err != OK:
		main.show_title("Não consegui criar a sala na porta %d (erro %d). Ela já está em uso?" % [Net.PORT, err])
		return
	Net.choose_character(hero)
	Net.go_to_camp()

func _on_players_changed() -> void:
	# quem entrou na sala de um amigo leva o herói escolhido; o anfitrião chama todo mundo pro acampamento
	if is_instance_valid(_join) and Net.online and not Net.is_host() and Net.players.has(Net.my_id()) and not _join.has_meta("sent"):
		_join.set_meta("sent", true)
		Net.choose_character(hero)

# ---------- JOGAR ----------

func _view_play(col: VBoxContainer) -> void:
	var nxt := _next_chapter()
	var ch: Dictionary = Data.chapter(nxt)
	var lvl := Prog.nivel(hero)
	var started := _done_count() > 0 or Prog.has_progress(hero)
	var go_text := ("Continuar · " if started else "Começar · ") + _chapter_number(ch)
	_header(col, "Bem-vindo de volta" if started else "Bem-vindo", Data.player_name,
		[["%s nível %d" % [_hero_name(hero).get_slice(" ", 0) if hero != "devorador" else "Devorador", lvl], ACCENT], ["%d de %d capítulos" % [_done_count(), Data.chapters.size()], TEAL]], "",
		[_button("Criar sala", _host), _button("Entrar na sala", open_join), _button(go_text, _solo.bind(nxt), true)])
	if message != "":
		var warn := _label(message, 16, Color("ffa08c"))
		col.add_child(warn)
	var row := _row(col)
	# herói atual + nome do jogador
	var a := _card("Herói atual", "troque na aba Heróis")
	_grow(a[0], 1.0)
	row.add_child(a[0])
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	a[1].add_child(h)
	h.add_child(_clickable(_portrait(hero, 150, true), show_tab.bind("herois")))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	h.add_child(hv)
	hv.add_child(_label(_hero_name(hero).to_upper(), 20, CREAM, true))
	hv.add_child(_label(Fichas.HEROIS[hero]["papel"], 15, TEAL))
	var icons := HBoxContainer.new()
	icons.add_theme_constant_override("separation", 8)
	var lo := Habilidades.loadout(hero)
	for k in ["q", "r", "e"]:
		icons.add_child(_icon(lo[k], Data.slot_key(k), 50))
	hv.add_child(icons)
	hv.add_child(_label(" · ".join([Habilidades.nome(hero, lo["q"]), Habilidades.nome(hero, lo["r"]), Habilidades.nome(hero, lo["e"])]), 13, DIM))
	a[1].add_child(_label("NOME DO JOGADOR", 14, ACCENT, true))
	var name_edit := LineEdit.new()
	name_edit.text = Data.player_name
	name_edit.placeholder_text = "Jogador"
	name_edit.max_length = 16
	name_edit.text_changed.connect(func(t): Data.player_name = t.strip_edges() if not t.strip_edges().is_empty() else "Jogador")
	name_edit.focus_exited.connect(func(): Data.save_config())
	a[1].add_child(name_edit)
	a[1].add_child(_spacer(true))
	var solo := _button("Entrar no Santuário da SB (sozinho)", _solo.bind(-1))
	a[1].add_child(solo)
	# próximo capítulo com o chefe girando
	var b := _card("Próximo capítulo" if nxt > 0 or started else "Primeiro capítulo")
	_grow(b[0], 1.1)
	row.add_child(b[0])
	b[1].add_child(_label(str(ch.get("titulo", "")).to_upper(), 19, CREAM, true))
	var m: Dictionary = Fichas.MUNDO.get(ch.get("id", ""), {})
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	if m.has("bioma"):
		chips.add_child(_chip(str(m["bioma"]), m.get("cor", TEAL)))
		chips.add_child(_chip("Nível %d+" % int(m.get("nivel", 1)), ACCENT))
	b[1].add_child(chips)
	b[1].add_child(_wrap(str(ch.get("descricao", "")), 15, MUTED, 380))
	b[1].add_child(_progress_dots())
	var boss: Control = Preview.new()
	boss.custom_minimum_size = Vector2(380, 220)
	boss.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b[1].add_child(boss)
	boss.show_model("monstros", str(ch.get("chefe", "chefe")), m.get("cor", Color("8fd3ff")).lightened(0.3))
	# progresso + novidades
	var c := _card("Progresso", "salvo neste computador")
	_grow(c[0], 0.9)
	row.add_child(c[0])
	var any := false
	for id in Data.CHARACTER_ORDER:
		if Data.is_playable(id) and Prog.has_progress(id):
			any = true
			var r := HBoxContainer.new()
			var l := _label(_hero_name(id), 15, MUTED)
			_grow(l)
			r.add_child(l)
			r.add_child(_label("Nv %d" % Prog.nivel(id), 15, CREAM))
			c[1].add_child(r)
	if not any:
		c[1].add_child(_wrap("Nenhum herói evoluído ainda. Jogue o tutorial para começar!", 15, MUTED, 300))
	c[1].add_child(_spacer(true))
	c[1].add_child(_label("NOVIDADES · V" + Atualizador.VERSAO, 14, TEAL, true))
	for line in NOVIDADES:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(7, 7)
		dot.color = ACCENT
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(dot)
		r.add_child(_wrap(line, 14, CREAM, 300))
		c[1].add_child(r)
	# rodapé
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	col.add_child(bottom)
	bottom.add_child(_label("Pela internet: Radmin VPN, ZeroTier ou Hamachi (ou abra a porta %d)." % Net.PORT, 14, DIM))
	bottom.add_child(_spacer())
	var leave := _button("Sair do jogo", func(): get_tree().quit(), false, 15)
	bottom.add_child(leave)

func _progress_dots() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var nxt := _next_chapter()
	for i in Data.chapters.size():
		var done: bool = Data.chapters[i].get("id", "") in Data.completed
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(40, 8)
		c.color = ACCENT if done else (CYAN if i == nxt else Color(1, 1, 1, 0.12))
		row.add_child(c)
	return row

# ---------- HERÓIS ----------

func _view_heroes(col: VBoxContainer) -> void:
	var info: Dictionary = Fichas.HEROIS[hero]
	var c: Dictionary = Data.character(hero)
	var cls := Fichas.classe(hero)
	_header(col, "Escolha seu herói", _hero_name(hero), [[Fichas.CLASSE_NOME[cls], Fichas.CLASSE_COR[cls]], [info["papel"].get_slice(" · ", 1), TEAL], ["Nível %d" % Prog.nivel(hero), ACCENT]], "",
		[_button("Abrir menu do herói", _open_hero.bind(hero)), _button("Entrar no Santuário da SB", _solo.bind(-1), true)])
	var row := _row(col)
	var a := _card("Elenco", "1 clique: ficha · 2 cliques: menu do herói")
	row.add_child(a[0])
	# separados por classe: Tanque, Dano, Controlador
	var grid: HBoxContainer
	var cur_cls := ""
	for id in Fichas.da_classe("tanque") + Fichas.da_classe("dano") + Fichas.da_classe("controlador"):
		if not Data.is_playable(id):
			continue
		if Fichas.classe(id) != cur_cls:
			cur_cls = Fichas.classe(id)
			a[1].add_child(_label(Fichas.CLASSE_NOME[cur_cls].to_upper(), 13, Fichas.CLASSE_COR[cur_cls], true))
			grid = HBoxContainer.new()
			grid.add_theme_constant_override("separation", 8)
			a[1].add_child(grid)
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.add_child(_clickable_double(_portrait(id, 84, id == hero), _pick_hero.bind(id), _open_hero.bind(id)))
		var short := _hero_name(id).get_slice(" ", 0) if id != "devorador" else "Devorador"
		var n := _label("%s · %d" % [short, Prog.nivel(id)], 13, ACCENT if id == hero else MUTED, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(n)
		grid.add_child(cell)
	var mid := PanelContainer.new()
	mid.add_theme_stylebox_override("panel", panel_style(Color(0.02, 0.05, 0.1, 0.55), NAVY_LINE, 10, 1))
	_grow(mid)
	row.add_child(mid)
	var mv := VBoxContainer.new()
	mid.add_child(mv)
	var preview: Control = Preview.new()
	preview.custom_minimum_size = Vector2(400, 440)
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(preview)
	preview.show_model("personagens", hero, c["cor"])
	var demo := HBoxContainer.new()
	demo.alignment = BoxContainer.ALIGNMENT_CENTER
	demo.add_theme_constant_override("separation", 8)
	for d in [["Golpe", "atacar"], ["Técnica", "tecnica"], ["Especial", "especial"], ["Rolar", "rolar"]]:
		var db := _button(d[0], func(): preview.play(d[1]), false, 14)
		db.disabled = not preview.has_state(d[1])
		demo.add_child(db)
	mv.add_child(demo)
	var f := _card("Ficha")
	f[0].custom_minimum_size.x = 430
	row.add_child(f[0])
	for stat in [["Dano", "dano", RED], ["Velocidade", "velocidade", TEAL], ["Alcance", "alcance", ACCENT], ["Dificuldade", "dificuldade", PURPLE]]:
		var r := HBoxContainer.new()
		var l := _label(stat[0], 15, MUTED)
		l.custom_minimum_size.x = 130
		r.add_child(l)
		r.add_child(_bar(int(info[stat[1]]), stat[2]))
		f[1].add_child(r)
	var hp := HBoxContainer.new()
	var hl := _label("Vida", 15, MUTED)
	hl.custom_minimum_size.x = 130
	hp.add_child(hl)
	hp.add_child(_label("%d" % int(Prog.max_hp(hero)), 15, CREAM))
	f[1].add_child(hp)
	f[1].add_child(_wrap(info["historia"], 15, CREAM, 390))
	f[1].add_child(_label("PASSIVA · " + str(c.get("passiva", "")).to_upper(), 14, ACCENT, true))
	f[1].add_child(_wrap(str(c.get("passiva_desc", "")), 14, MUTED, 390))
	var icons := HBoxContainer.new()
	icons.add_theme_constant_override("separation", 8)
	var lo := Habilidades.loadout(hero)
	for k in ["q", "r", "e"]:
		icons.add_child(_icon(lo[k], Data.slot_key(k), 48))
	f[1].add_child(icons)

# ---------- MENU DO HERÓI ----------

func _open_hero(id: String) -> void:
	if id != hero:
		gear_filter = ""
	hero_open = true
	_pick_hero(id)

## Menu de um herói: três abas (Habilidades, Inventário, Descrição) que mudam por personagem.
func _view_hero_menu(col: VBoxContainer) -> void:
	var c: Dictionary = Data.character(hero)
	var info: Dictionary = Fichas.HEROIS[hero]
	var cls := Fichas.classe(hero)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	col.add_child(top)
	var back := _button("◀ Elenco", func():
		hero_open = false
		_rebuild(true), false, 15)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(back)
	top.add_child(_portrait(hero, 76, true))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 4)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(names)
	names.add_child(_title(_hero_name(hero), 36))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	chips.add_child(_chip(Fichas.CLASSE_NOME[cls], Fichas.CLASSE_COR[cls]))
	chips.add_child(_chip(str(info["papel"]).get_slice(" · ", 1), TEAL))
	chips.add_child(_chip("Nível %d" % Prog.nivel(hero), ACCENT))
	names.add_child(chips)
	_grow(names)
	var subs := HBoxContainer.new()
	subs.add_theme_constant_override("separation", 8)
	subs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for t in [["habilidades", "Habilidades"], ["inventario", "Inventário"], ["descricao", "Descrição"]]:
		subs.add_child(_button(t[1], func():
			hero_sub = t[0]
			item_sel = {}
			_rebuild(), t[0] == hero_sub, 16))
	top.add_child(subs)
	top.add_child(_button("Entrar no Santuário da SB", _solo.bind(-1), true))
	_embedded = true
	match hero_sub:
		"habilidades": _view_abilities(col)
		"inventario": _view_gear(col)
		_: _view_description(col, c, info)
	_embedded = false

## Aba Descrição: por enquanto a ficha básica. Cada herói vai ganhar o seu texto completo aqui.
func _view_description(col: VBoxContainer, c: Dictionary, info: Dictionary) -> void:
	var row := _row(col)
	var mid := PanelContainer.new()
	mid.add_theme_stylebox_override("panel", panel_style(Color(0.02, 0.05, 0.1, 0.55), NAVY_LINE, 10, 1))
	mid.custom_minimum_size.x = 460
	row.add_child(mid)
	var preview: Control = Preview.new()
	preview.custom_minimum_size = Vector2(440, 480)
	mid.add_child(preview)
	preview.show_model("personagens", hero, c["cor"])
	var d := _card("Descrição", "em construção")
	_grow(d[0])
	row.add_child(d[0])
	d[1].add_child(_wrap(info["historia"], 17, CREAM, 820))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 28)
	d[1].add_child(stats)
	for st in [["Vida", "%d" % int(Prog.max_hp(hero))], ["Dano", "%d/5" % int(info["dano"])], ["Velocidade", "%d/5" % int(info["velocidade"])], ["Alcance", "%d/5" % int(info["alcance"])], ["Dificuldade", "%d/5" % int(info["dificuldade"])]]:
		var v := VBoxContainer.new()
		v.add_child(_label(st[0].to_upper(), 12, DIM, true))
		v.add_child(_label(st[1], 22, ACCENT, true))
		stats.add_child(v)
	d[1].add_child(_label("PASSIVA · " + str(c.get("passiva", "")).to_upper(), 15, ACCENT, true))
	d[1].add_child(_wrap(str(c.get("passiva_desc", "")), 15, MUTED, 820))
	var note := PanelContainer.new()
	note.add_theme_stylebox_override("panel", panel_style(Color(1, 1, 1, 0.03), NAVY_LINE, 8, 1))
	d[1].add_child(note)
	note.add_child(_wrap("Espaço reservado: aqui entra a descrição completa do herói (história, estilo de jogo, dicas, combos e curiosidades). Vamos preencher personagem por personagem.", 14, DIM, 800))

# ---------- MOEDA E LOJA ----------

var _coin_label: Label

## Saldo de Moedas Fantasmagóricas no canto de cima (clique abre a Loja).
func _coins() -> Control:
	var box := PanelContainer.new()
	var st := panel_style(Color(0.16, 0.09, 0.3, 0.85), Color("8f6cff"), 22, 1)
	st.content_margin_left = 6
	st.content_margin_right = 14
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	box.add_theme_stylebox_override("panel", st)
	box.tooltip_text = Data.MOEDA_PLURAL + " (clique para abrir a Loja)"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var ic: Control = Moeda.new()
	ic.custom_minimum_size = Vector2(30, 30)
	row.add_child(ic)
	_coin_label = _label(str(Data.moedas), 18, Color("e6dcff"), true)
	_coin_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_coin_label)
	if not Data.moedas_changed.is_connected(_refresh_coins):
		Data.moedas_changed.connect(_refresh_coins)
	return _clickable(box, show_tab.bind("loja"))

func _refresh_coins() -> void:
	if is_instance_valid(_coin_label):
		_coin_label.text = str(Data.moedas)

## Loja diária: uma peça de cada tipo, raridade sorteada; renova à meia-noite.
const Loja := preload("res://scripts/loja.gd")
var shop_msg := ""

func _view_shop(col: VBoxContainer) -> void:
	_header(col, "Loja diária", "Loja", [[Data.MOEDA_PLURAL + ": %d" % Data.moedas, PURPLE], ["Renova em " + Loja.reset_text(), TEAL]],
		"Uma peça de cada tipo · raridade sorteada · muda todo dia à meia-noite", [])
	var row := _row(col)
	var a := _card("Ofertas de hoje", "a peça comprada vai para a bolsa")
	_grow(a[0])
	row.add_child(a[0])
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 10)
	a[1].add_child(grid)
	for off in Loja.offers():
		grid.add_child(_offer_card(off))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 18)
	a[1].add_child(foot)
	foot.add_child(_label("Bolsa: %d de %d" % [Itens.bag().size(), Itens.BAG_SIZE], 14, DIM))
	var ch_txt := []
	for k in Loja.CHANCES:
		ch_txt.append("%s %d%%" % [Itens.RARIDADES[k]["nome"], int(Loja.CHANCES[k])])
	foot.add_child(_label("Chances: " + " · ".join(ch_txt), 14, DIM))
	if shop_msg != "":
		a[1].add_child(_label(shop_msg, 16, ACCENT))
	# embaixo: saldo e quanto cada capítulo paga
	var b := _card("Como ganhar moedas", "vença capítulos · a primeira vitória paga em dobro")
	b[0].size_flags_vertical = Control.SIZE_SHRINK_END
	col.add_child(b[0])
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 22)
	b[1].add_child(line)
	for i in Data.chapters.size():
		var ch: Dictionary = Data.chapters[i]
		var done: bool = ch.get("id", "") in Data.completed
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		cell.add_child(_label("Cap. %d" % (i + 1), 14, CREAM if Data.chapter_unlocked(i) else DIM))
		var ic2: Control = Moeda.new()
		ic2.custom_minimum_size = Vector2(16, 16)
		ic2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(ic2)
		cell.add_child(_label("%d" % Data.recompensa(i, not done), 14, PURPLE, true))
		line.add_child(cell)

func _offer_card(off: Dictionary) -> Control:
	var item: Dictionary = off["item"]
	var rar: Dictionary = Itens.RARIDADES[item["raridade"]]
	var cor: Color = rar["cor"]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(Color(cor.r, cor.g, cor.b, 0.08), cor if not off["comprado"] else NAVY_LINE, 10, 2))
	p.custom_minimum_size = Vector2(190, 400)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var icon := _label(str(Itens.TIPOS[item["tipo"]]["icone"]), 48, cor if not off["comprado"] else DIM)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(icon)
	v.add_child(_chip(str(rar["nome"]).to_upper(), cor))
	v.add_child(_label(str(Itens.TIPOS[item["tipo"]]["nome"]).to_upper(), 13, DIM, true))
	v.add_child(_wrap(Itens.full_name(item), 15, CREAM, 165))
	v.add_child(_wrap(Itens.describe(item), 13, MUTED, 165))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 6)
	var ic: Control = Moeda.new()
	ic.custom_minimum_size = Vector2(24, 24)
	pr.add_child(ic)
	pr.add_child(_label("%d" % off["preco"], 22, PURPLE if Data.moedas >= int(off["preco"]) else RED, true))
	v.add_child(pr)
	var b := _button("COMPRADO" if off["comprado"] else "COMPRAR", func():
		match Loja.buy(off):
			"ok": shop_msg = "Comprou %s! Está na bolsa (Heróis › Inventário)." % Itens.full_name(item)
			"moedas": shop_msg = "Faltam %d moedas." % (int(off["preco"]) - Data.moedas)
			"bolsa": shop_msg = "Bolsa cheia! Jogue algo fora no Inventário."
			"comprado": shop_msg = "Essa você já comprou hoje."
		_rebuild(), not off["comprado"], 16)
	b.disabled = off["comprado"]
	v.add_child(b)
	return p

# ---------- ESTATÍSTICAS ----------

const STAT_COR := {"tempo": TEAL, "partidas": MUTED, "vitorias": ACCENT, "abates": RED, "chefes": RED,
	"dano_causado": RED, "maior_golpe": ACCENT, "dano_recebido": PURPLE, "quedas": PURPLE, "levantou": TEAL,
	"habilidades": TEAL, "comida": ACCENT, "itens": ACCENT}

func _monster_name(kind: String) -> String:
	var st: Dictionary = preload("res://scripts/enemy.gd").TYPES.get(kind, {})
	return str(st.get("nome", kind.capitalize()))

func _view_stats(col: VBoxContainer) -> void:
	var sel := stats_hero
	var all := sel == ""
	var val := func(k: String) -> float: return Stats.total(k) if all else Stats.value(sel, k)
	var title := "Todos os heróis" if all else _hero_name(sel)
	var chips := [["Tempo: " + Stats.format("tempo", val.call("tempo")), TEAL], ["Abates: " + Stats.format("abates", val.call("abates")), RED]]
	if not all:
		var cls := Fichas.classe(sel)
		chips.push_front([Fichas.CLASSE_NOME[cls], Fichas.CLASSE_COR[cls]])
	_header(col, "Estatísticas", title, chips, "Contadas neste computador", [])
	var row := _row(col)
	# esquerda: escolher o herói
	var a := _card("Heróis", "escolha para ver")
	a[0].custom_minimum_size.x = 400
	row.add_child(a[0])
	var todos := _button("Todos os heróis", func():
		stats_hero = ""
		_rebuild(), all, 15)
	a[1].add_child(todos)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	a[1].add_child(grid)
	for id in Fichas.da_classe("tanque") + Fichas.da_classe("dano") + Fichas.da_classe("controlador"):
		if not Data.is_playable(id):
			continue
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.add_child(_clickable(_portrait(id, 84, id == sel), func():
			stats_hero = id
			_rebuild()))
		var short := _hero_name(id).get_slice(" ", 0) if id != "devorador" else "Devorador"
		var n := _label(short, 13, ACCENT if id == sel else MUTED, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(n)
		var t := _label(Stats.format("tempo", Stats.value(id, "tempo")), 12, DIM)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(t)
		grid.add_child(cell)
	# meio: os números
	var b := _card("Números", "desde o começo" if all else "só com esse herói")
	_grow(b[0])
	row.add_child(b[0])
	var tiles := GridContainer.new()
	tiles.columns = 4
	tiles.add_theme_constant_override("h_separation", 12)
	tiles.add_theme_constant_override("v_separation", 12)
	b[1].add_child(tiles)
	for k in Stats.ORDEM:
		var tile := PanelContainer.new()
		tile.add_theme_stylebox_override("panel", panel_style(Color(1, 1, 1, 0.035), NAVY_LINE, 8, 1))
		tile.custom_minimum_size = Vector2(170, 84)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		tile.add_child(v)
		v.add_child(_label(str(Stats.CAMPOS[k][0]).to_upper(), 12, DIM, true))
		v.add_child(_label(Stats.format(k, val.call(k)), 28, STAT_COR.get(k, CREAM), true))
		tiles.add_child(tile)
	# curiosidades calculadas
	var fav: Array = Stats.favorite_kill(sel)
	var extras := []
	if int(fav[1]) > 0:
		extras.append("Monstro que mais derrotou: %s (%d)" % [_monster_name(fav[0]), fav[1]])
	var mins: float = val.call("tempo") / 60.0
	if mins >= 1.0:
		extras.append("Média: %.1f monstros por minuto" % (val.call("abates") / mins))
	if val.call("partidas") > 0:
		extras.append("Aproveitamento: %d%% das partidas vencidas" % mini(100, int(round(100.0 * val.call("vitorias") / val.call("partidas")))))
	if all:
		var fav_hero := ""
		var best := 0.0
		for id in Fichas.HEROIS:
			if Stats.value(id, "tempo") > best:
				best = Stats.value(id, "tempo")
				fav_hero = id
		if fav_hero != "":
			extras.append("Herói mais jogado: %s" % _hero_name(fav_hero))
	if extras.is_empty():
		extras.append("Jogue uma partida para começar a contar." if val.call("tempo") < 1.0 else "Continue jogando para liberar mais curiosidades.")
	for e in extras:
		b[1].add_child(_label("• " + e, 15, CREAM))

# ---------- MAPA ----------

func _view_map(col: VBoxContainer) -> void:
	if chapter_sel < 0 or chapter_sel >= Data.chapters.size():
		chapter_sel = _next_chapter()
	var ch: Dictionary = Data.chapter(chapter_sel)
	var m: Dictionary = Fichas.MUNDO.get(ch.get("id", ""), {})
	var open := Data.chapter_unlocked(chapter_sel)
	var done: bool = ch.get("id", "") in Data.completed
	var chips := [[_chapter_number(ch), ACCENT]]
	if m.has("bioma"):
		chips.append([str(m["bioma"]), m.get("cor", TEAL)])
		chips.append(["Nível %d+" % int(m.get("nivel", 1)), TEAL])
	chips.append(["Concluído" if done else ("Liberado" if open else "Bloqueado"), ACCENT if done else (TEAL if open else RED)])
	var play := _button("Jogar capítulo", _solo.bind(chapter_sel), true)
	play.disabled = not open
	_header(col, "Mapa do mundo", _chapter_short(ch), chips, "", [_button("Jogar com amigos", _host), play])
	var row := _row(col)
	var a := _card("Capítulos", "%d de %d concluídos" % [_done_count(), Data.chapters.size()])
	a[0].custom_minimum_size.x = 540
	row.add_child(a[0])
	for i in Data.chapters.size():
		var c: Dictionary = Data.chapters[i]
		var cur := i == chapter_sel
		var unlocked := Data.chapter_unlocked(i)
		var is_done: bool = c.get("id", "") in Data.completed
		var r := PanelContainer.new()
		var st := panel_style(Color(1, 1, 1, 0.06) if cur else Color(0, 0, 0, 0), ACCENT, 6, 0)
		st.border_width_left = 4 if cur else 0
		st.content_margin_top = 7
		st.content_margin_bottom = 7
		st.content_margin_left = 12
		r.add_theme_stylebox_override("panel", st)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(hb)
		var mark := _label("OK" if is_done else (">>" if unlocked else "--"), 14, ACCENT if is_done else (CYAN if unlocked else DIM), true)
		mark.custom_minimum_size.x = 34
		hb.add_child(mark)
		var t := _label(str(c.get("titulo", "")).replace(" — ", " · "), 15, CREAM if unlocked else DIM)
		_grow(t)
		hb.add_child(t)
		hb.add_child(_label("Nv %d" % int(Fichas.MUNDO.get(c.get("id", ""), {}).get("nivel", 1)), 13, DIM))
		a[1].add_child(_clickable(r, func():
			chapter_sel = i
			_rebuild()))
	var b := _card("Mundo", str(ch.get("objetivo", "")))
	_grow(b[0])
	row.add_child(b[0])
	var map := Control.new()
	map.custom_minimum_size = Vector2(600, 420)
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b[1].add_child(map)
	var pts_of := func(sz: Vector2) -> Array:
		var pts := []
		for i in Data.chapters.size():
			pts.append(Fichas.MUNDO.get(Data.chapters[i].get("id", ""), {}).get("pos", Vector2(0.5, 0.5)) * sz)
		return pts
	map.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var pts: Array = pts_of.call(map.size)
			for i in pts.size():
				if (pts[i] as Vector2).distance_to(ev.position) < 26:
					Som.play("clique")
					chapter_sel = i
					_rebuild()
					return)
	map.draw.connect(func():
		var sz := map.size
		map.draw_rect(Rect2(Vector2.ZERO, sz), Color("0b1a2e"))
		for gx in range(0, int(sz.x), 40):
			map.draw_line(Vector2(gx, 0), Vector2(gx, sz.y), Color(1, 1, 1, 0.03), 1)
		for gy in range(0, int(sz.y), 40):
			map.draw_line(Vector2(0, gy), Vector2(sz.x, gy), Color(1, 1, 1, 0.03), 1)
		var pts: Array = pts_of.call(sz)
		for i in pts.size() - 1:
			var lit := Data.chapter_unlocked(i + 1)
			map.draw_line(pts[i], pts[i + 1], ACCENT if lit else Color(1, 1, 1, 0.18), 4 if lit else 2)
		for i in pts.size():
			var id: String = Data.chapters[i].get("id", "")
			var cor: Color = Fichas.MUNDO.get(id, {}).get("cor", TEAL)
			var lit := Data.chapter_unlocked(i)
			if i == chapter_sel:
				map.draw_circle(pts[i], 26, Color(CYAN, 0.25))
				map.draw_arc(pts[i], 26, 0, TAU, 32, CYAN, 3)
			map.draw_circle(pts[i], 16, cor if lit else cor.darkened(0.6))
			map.draw_arc(pts[i], 16, 0, TAU, 24, CREAM if lit else Color(1, 1, 1, 0.25), 2)
			map.draw_string(FONT, pts[i] + Vector2(-6, 6), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, BG if lit else DIM))

# ---------- EQUIPAMENTO ----------

func _rar_color(item: Dictionary) -> Color:
	return Itens.RARIDADES.get(item.get("raridade", "comum"), Itens.RARIDADES["comum"])["cor"]

## Mochila: personagem no meio dos espaços (esquerda), bolsa (meio) e o item escolhido (direita, só depois de clicar).
## Clicar num espaço filtra a bolsa por aquele tipo, da raridade menor pra maior. Arma e luva: só uma das duas.
const GEAR_LEFT := ["arma", "armadura", "escudo", "colar"]
const GEAR_RIGHT := ["luva", "bota", "pulseira"]

func _view_gear(col: VBoxContainer) -> void:
	var eq := Itens.equipped(hero)
	var bag := Itens.bag()
	var c: Dictionary = Data.character(hero)
	var chips := []
	for s in Itens.STATS:
		var v := Itens.stat(hero, s)
		if v > 0 and chips.size() < 4:
			chips.append([Itens.stat_text(s, v), ACCENT])
	if chips.is_empty():
		chips.append(["Nada vestido ainda", DIM])
	_header(col, "Equipamento", "Mochila: " + (_hero_name(hero).get_slice(" ", 0) if hero != "devorador" else "Devorador"), chips,
		"Clique num espaço pra filtrar a bolsa; clique num item pra ver", [_button("Trocar herói", show_tab.bind("herois"))])
	var row := _row(col)
	# ----- esquerda: personagem e espaços -----
	var a := _card("Vestindo", Itens.slot_hint(hero))
	a[0].custom_minimum_size.x = 520
	row.add_child(a[0])
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	a[1].add_child(body)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	body.add_child(left)
	var preview: Control = Preview.new()
	preview.custom_minimum_size = Vector2(230, 470)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(preview)
	preview.show_model("personagens", hero, c["cor"])
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 12)
	body.add_child(right)
	var meus := Itens.slots(hero)
	for tipo in GEAR_LEFT:
		if tipo in meus:
			left.add_child(_gear_slot(tipo, eq))
	for tipo in GEAR_RIGHT:
		if tipo in meus:
			right.add_child(_gear_slot(tipo, eq))
	# ----- meio: bolsa -----
	var list := []
	for i in bag.size():
		if gear_filter == "" or bag[i]["tipo"] == gear_filter:
			list.append(i)
	if gear_filter != "":
		list.sort_custom(func(x, y):
			var rx: int = Itens.RARIDADE_ORDEM.find(bag[x]["raridade"])
			var ry: int = Itens.RARIDADE_ORDEM.find(bag[y]["raridade"])
			return rx < ry if rx != ry else Itens.score(bag[x]) < Itens.score(bag[y]))
	var sub := "%d de %d" % [bag.size(), Itens.BAG_SIZE]
	if gear_filter != "":
		sub = "%s · %d" % [Itens.slot_name(hero, gear_filter), list.size()]
	var b := _card("Bolsa", sub)
	_grow(b[0])
	row.add_child(b[0])
	if gear_filter != "":
		b[1].add_child(_button("Mostrar tudo", func():
			gear_filter = ""
			item_sel = {}
			_rebuild(), false, 13))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	b[1].add_child(scroll)
	var cells := GridContainer.new()
	cells.columns = 6
	cells.add_theme_constant_override("h_separation", 8)
	cells.add_theme_constant_override("v_separation", 8)
	scroll.add_child(cells)
	var total: int = Itens.BAG_SIZE if gear_filter == "" else maxi(list.size(), 6)
	for k in total:
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(78, 78)
		if k < list.size():
			var i: int = list[k]
			var item: Dictionary = bag[i]
			var cor := _rar_color(item)
			var sel: bool = item_sel.get("onde", "") == "bolsa" and item_sel.get("chave", -1) == i
			cell.add_theme_stylebox_override("panel", panel_style(Color(cor, 0.12), ACCENT if sel else cor.darkened(0.2), 6, 3 if sel else 2))
			var v := VBoxContainer.new()
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(v)
			var ic := _label(Itens.item_icon(item), 26, cor if Itens.can_equip(hero, item) else cor.darkened(0.55))
			if not Itens.can_equip(hero, item):
				ic.modulate.a = 0.3 # não serve pra esse personagem
			ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(ic)
			var cur := Itens.occupant(hero, item["tipo"])
			var better := cur.is_empty() or Itens.score(item) > Itens.score(cur)
			var tag := _label(("▲ " if better else "") + Itens.RARIDADES[item["raridade"]]["nome"].to_upper(), 9, cor, true)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(tag)
			_clickable(cell, func():
				item_sel = {"onde": "bolsa", "chave": i}
				_rebuild())
		else:
			cell.add_theme_stylebox_override("panel", panel_style(Color(1, 1, 1, 0.02), NAVY_LINE, 6, 1))
		cells.add_child(cell)
	if gear_filter != "" and list.is_empty():
		b[1].add_child(_wrap("Nenhum(a) %s na bolsa. Derrote monstros e abra baús pra achar." % Itens.TIPOS[gear_filter]["nome"].to_lower(), 14, MUTED, 480))
	# ----- direita: só aparece com um item escolhido -----
	var item := _selected_item(eq, bag)
	if item.is_empty():
		return
	var ic_card := _card("Item", "selecionado")
	ic_card[0].custom_minimum_size.x = 320
	row.add_child(ic_card[0])
	var box: VBoxContainer = ic_card[1]
	var cor := _rar_color(item)
	var big := _label(Itens.item_icon(item), 64, cor)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(big)
	box.add_child(_wrap(Itens.full_name(item).to_upper(), 18, cor, 285))
	box.get_child(-1).add_theme_font_override("font", FONT)
	box.add_child(_chip("%s · %s" % [Itens.RARIDADES[item["raridade"]]["nome"], Itens.TIPOS[item["tipo"]]["nome"]], cor))
	box.add_child(_wrap(Itens.describe(item), 15, CREAM, 285))
	if item_sel["onde"] == "bolsa":
		var cur := Itens.occupant(hero, item["tipo"])
		var cmp := "Espaço vazio: vestir só melhora." if cur.is_empty() else ("Melhor que a vestida (%s)." % Itens.full_name(cur) if Itens.score(item) > Itens.score(cur) else "Pior ou igual à vestida (%s)." % Itens.full_name(cur))
		if not cur.is_empty() and cur["tipo"] != item["tipo"]:
			cmp += " Arma e luva não vão juntas: a %s volta pra bolsa." % Itens.TIPOS[cur["tipo"]]["nome"].to_lower()
		if not Itens.can_equip(hero, item):
			cmp = Itens.cant_equip_text(hero, item)
		elif item["tipo"] == "arma" and Itens.ARMA_PROPRIA.has(hero):
			cmp += " Vestida, vira %s (mesmos atributos)." % Itens.slot_name(hero, "arma").to_lower()
		box.add_child(_wrap(cmp, 13, DIM, 285))
		var idx: int = item_sel["chave"]
		if Itens.can_equip(hero, item):
			box.add_child(_button("EQUIPAR", func():
				Itens.equip_from_bag(hero, idx)
				item_sel = {"onde": "vestido", "chave": item["tipo"]}
				_rebuild(), true, 18))
		box.add_child(_button("Jogar fora", func():
			Itens.discard(idx)
			item_sel = {}
			_rebuild(), false, 14))
	else:
		box.add_child(_label("Vestido agora.", 13, DIM))
		var tipo: String = item_sel["chave"]
		box.add_child(_button("Tirar (vai para a bolsa)", func():
			Itens.unequip(hero, tipo)
			item_sel = {}
			_rebuild(), false, 15))

## Espaço de equipamento ao lado do personagem. Clicar filtra a bolsa (e mostra a peça vestida, se tiver).
func _gear_slot(tipo: String, eq: Dictionary) -> Control:
	var item: Dictionary = eq.get(tipo, {})
	var on: bool = gear_filter == tipo
	var cor: Color = _rar_color(item) if not item.is_empty() else DIM
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(104, 104)
	p.add_theme_stylebox_override("panel", panel_style(Color(cor, 0.12) if not item.is_empty() else Color(1, 1, 1, 0.03), ACCENT if on else cor.darkened(0.2), 8, 3 if on else 2))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var t := _label(Itens.slot_name(hero, tipo).get_slice(" ", 0).to_upper(), 12, ACCENT if on else CREAM, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var ic := _label(Itens.slot_icon(hero, tipo), 34, cor if not item.is_empty() else Color(1, 1, 1, 0.25))
	ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ic)
	var hint := ""
	if not item.is_empty():
		hint = Itens.RARIDADES[item["raridade"]]["nome"]
	elif Itens.rival(tipo) != "" and eq.has(Itens.rival(tipo)):
		hint = "usando %s" % Itens.TIPOS[Itens.rival(tipo)]["nome"].to_lower()
	var h := _label(hint, 10, cor if not item.is_empty() else DIM)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	return _clickable(p, func():
		if gear_filter == tipo:
			gear_filter = ""
			item_sel = {}
		else:
			gear_filter = tipo
			item_sel = {"onde": "vestido", "chave": tipo} if not item.is_empty() else {}
		_rebuild())

func _selected_item(eq: Dictionary, bag: Array) -> Dictionary:
	if item_sel.get("onde", "") == "vestido":
		return eq.get(item_sel["chave"], {})
	if item_sel.get("onde", "") == "bolsa":
		var i: int = item_sel["chave"]
		if i >= 0 and i < bag.size():
			return bag[i]
	return {}

# ---------- HABILIDADES ----------

## Nome e cor da categoria de cada tecla (Q Dano, R Defesa, E Controle).
func _cat_name(slot: String) -> String:
	return str(Habilidades.Categorias.NOMES.get(Habilidades.categoria_do_slot(slot), ""))

func _cat_color(slot: String) -> Color:
	return Habilidades.Categorias.CORES.get(Habilidades.categoria_do_slot(slot), DIM)

func _view_abilities(col: VBoxContainer) -> void:
	var lo := Habilidades.loadout(hero)
	var short := _hero_name(hero).get_slice(" ", 0) if hero != "devorador" else "Devorador"
	_header(col, "Habilidades · " + short, "Monte seu Q · R · E",
		[["Q · Dano: %d" % Habilidades.options("q", hero).size(), _cat_color("q")], ["R · Defesa: %d" % Habilidades.options("r", hero).size(), _cat_color("r")], ["E · Controle: %d" % Habilidades.options("e", hero).size(), _cat_color("e")]],
		"", [_button("Trocar herói", show_tab.bind("herois"))])
	var row := _row(col)
	var a := _card("Equipadas", "clique para trocar")
	a[0].custom_minimum_size.x = 560
	row.add_child(a[0])
	for k in ["q", "r", "e"]:
		var id: String = lo[k]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", panel_style(Color(1, 1, 1, 0.07) if k == hab_slot else Color(1, 1, 1, 0.03), ACCENT if k == hab_slot else NAVY_LINE, 8, 2))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(h)
		h.add_child(_icon(id, Data.slot_key(k), 70))
		var v := VBoxContainer.new()
		_grow(v)
		v.add_theme_constant_override("separation", 3)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		top.add_child(_label(Habilidades.nome(hero, id).to_upper(), 17, CREAM, true))
		top.add_child(_chip(_cat_name(k), _cat_color(k)))
		var cdt := Habilidades.cd_total(hero, id)
		top.add_child(_chip("recarga %d s" % int(cdt) if cdt > 0 else "recarga do kit", DIM))
		v.add_child(top)
		v.add_child(_wrap(Habilidades.desc(hero, id), 14, MUTED, 380))
		h.add_child(v)
		a[1].add_child(_clickable(p, func():
			hab_slot = k
			_rebuild()))
	var b := _card("Trocar o [%s] · %s" % [Data.slot_key(hab_slot), _cat_name(hab_slot)], "só habilidades de %s" % _cat_name(hab_slot))
	_grow(b[0])
	row.add_child(b[0])
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	for f in [["personagem", "Do personagem"], ["universal", "Universais"]]:
		filters.add_child(_button(f[1], func():
			hab_filter = f[0]
			_rebuild(), f[0] == hab_filter, 13))
	b[1].add_child(filters)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	b[1].add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	_grow(list)
	scroll.add_child(list)
	for id in Habilidades.options(hab_slot, hero):
		var origem := Habilidades.aba(id)
		if hab_filter == "universal" and origem != "universal":
			continue
		if hab_filter == "personagem" and origem == "universal":
			continue
		var sel: bool = id == lo[hab_slot]
		var p := PanelContainer.new()
		var st := panel_style(Color(1, 1, 1, 0.07) if sel else Color(1, 1, 1, 0.02), ACCENT, 6, 0)
		st.border_width_left = 4 if sel else 0
		st.set_content_margin_all(8)
		p.add_theme_stylebox_override("panel", st)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(h)
		h.add_child(_icon(id, "", 42))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		_grow(v)
		v.add_child(_label(Habilidades.nome(hero, id), 16, CREAM))
		v.add_child(_wrap(Habilidades.desc(hero, id), 12, DIM, 420))
		h.add_child(v)
		var tag := ""
		for other in lo:
			if lo[other] == id:
				tag += " · no [%s]" % other.to_upper()
		if tag != "":
			h.add_child(_chip(tag.trim_prefix(" · "), ACCENT))
		var cdl := Habilidades.cd_total(hero, id)
		var cdlab := _label("%d s" % int(cdl) if cdl > 0 else "kit", 14, DIM)
		cdlab.custom_minimum_size.x = 40
		cdlab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(cdlab)
		list.add_child(_clickable(p, func():
			Habilidades.choose(hero, hab_slot, id)
			_rebuild()))

# ---------- ENTRAR NA SALA (janela) ----------

func open_join() -> void:
	if is_instance_valid(_join):
		return
	Data.save_config()
	_join = Control.new()
	_join.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_join)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_join.add_child(dim)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(Color("091528fc"), NAVY_LINE, 12, 2))
	p.position = Vector2(500, 240)
	p.custom_minimum_size = Vector2(600, 0)
	_join.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(_title("Entrar na sala", 30))
	v.add_child(_wrap("Peça o IP para quem criou a sala. Na mesma casa use o IP local; pela internet, use Radmin VPN, ZeroTier ou Hamachi, ou abra a porta %d." % Net.PORT, 15, MUTED, 560))
	var ip_edit := LineEdit.new()
	ip_edit.text = Data.last_ip
	ip_edit.placeholder_text = "Ex.: 192.168.0.10"
	ip_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ip_edit)
	_status = _label("", 16, Color(0.9, 0.85, 0.5))
	main.status_label = _status
	var do_connect := func():
		var ip := ip_edit.text.strip_edges()
		if ip.is_empty():
			_status.text = "Digite o IP."
			return
		Data.last_ip = ip
		Data.save_config()
		if Net.join_game(ip) != OK:
			_status.text = "Endereço inválido."
			return
		_status.text = "Conectando a %s..." % ip
	ip_edit.text_submitted.connect(func(_t): do_connect.call())
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 10)
	acts.add_child(_button("Cancelar", _close_join))
	acts.add_child(_spacer())
	acts.add_child(_button("Conectar", do_connect, true))
	v.add_child(acts)
	v.add_child(_status)
	ip_edit.grab_focus()

func _close_join() -> void:
	if Net.online and not Net.is_host():
		Net.leave(false)
	if is_instance_valid(_join):
		_join.queue_free()
	_join = null

# ---------- CONFIGURAÇÕES (engrenagem) ----------

const SECOES := [["audio", "Áudio"], ["video", "Vídeo"], ["jogo", "Jogo"], ["controles", "Controles"], ["atualizacao", "Atualização"], ["sobre", "Sobre"]]
## Site oficial do jogo (aba Sobre das Configurações).
const SITE := "https://scary-boys.brainy-prawn-3046.chatgpt.site/#inicio"

func open_settings(section := "audio") -> void:
	_waiting_key = ""
	_key_msg = ""
	if is_instance_valid(_settings):
		_settings.queue_free()
	_settings = Control.new()
	_settings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_settings)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings.add_child(dim)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(Color("091528fc"), NAVY_LINE, 12, 2))
	p.position = Vector2(330, 160)
	p.size = Vector2(940, 600)
	_settings.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	var head := HBoxContainer.new()
	head.add_child(_title("Configurações", 30))
	head.add_child(_spacer())
	head.add_child(_button("Fechar", func(): _settings.queue_free(), false, 15))
	v.add_child(head)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	side.custom_minimum_size.x = 220
	body.add_child(side)
	_settings_buttons.clear()
	for s in SECOES:
		var b := _button(s[1], _show_section.bind(s[0]), false, 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		side.add_child(b)
		_settings_buttons[s[0]] = b
	var line := ColorRect.new()
	line.color = NAVY_LINE
	line.custom_minimum_size.x = 2
	body.add_child(line)
	_settings_body = VBoxContainer.new()
	_settings_body.add_theme_constant_override("separation", 14)
	_grow(_settings_body)
	body.add_child(_settings_body)
	_show_section(section)

func _show_section(section: String) -> void:
	for k in _settings_buttons:
		var b: Button = _settings_buttons[k]
		var s := StyleBoxFlat.new()
		s.set_content_margin_all(10)
		if k == section:
			s.bg_color = Color(ACCENT, 0.16)
			s.border_color = ACCENT
			s.border_width_left = 4
			s.set_corner_radius_all(5)
			b.add_theme_color_override("font_color", ACCENT)
		else:
			s.bg_color = Color(0, 0, 0, 0)
			b.remove_theme_color_override("font_color")
		b.add_theme_stylebox_override("normal", s)
	for c in _settings_body.get_children():
		c.queue_free()
	match section:
		"audio":
			_settings_body.add_child(_label("ÁUDIO", 18, ACCENT, true))
			_volume_row("Efeitos", Som.volume_efeitos, func(x: float): Som.set_volumes(x, Som.volume_musica))
			_volume_row("Música", Som.volume_musica, func(x: float): Som.set_volumes(Som.volume_efeitos, x))
			_settings_body.add_child(_label("Clique nos blocos para escolher o volume (o primeiro bloco desliga).", 13, DIM))
		"video":
			_settings_body.add_child(_label("VÍDEO", 18, ACCENT, true))
			var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
			_toggle("Tela cheia", full, func(on: bool):
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED), "")
			_qualidade_row()
		"jogo":
			_settings_body.add_child(_label("JOGO", 18, ACCENT, true))
			_toggle("Guia do tutorial", Data.tutorial, func(on: bool):
				Data.tutorial = on
				Data.save_config(), "Dicas na tela durante o primeiro capítulo.")
			_minimap_row()
			_settings_body.add_child(_wrap("Atalho de testes na partida: F1 (deus, recarga, nivel N, item NOME, habs, hab q 3…).", 14, MUTED, 560))
		"controles":
			_view_controls()
		"sobre":
			_settings_body.add_child(_label("SOBRE", 18, ACCENT, true))
			_settings_body.add_child(_title("Scary Boys", 34))
			var vr := HBoxContainer.new()
			vr.add_theme_constant_override("separation", 10)
			vr.add_child(_chip("v" + Atualizador.VERSAO, ACCENT))
			vr.add_child(_chip("PC · 1 a 4 jogadores", TEAL))
			_settings_body.add_child(vr)
			_settings_body.add_child(_wrap("Dungeon crawler cooperativo com os heróis da turma: escolha seu herói, monte o grupo no Santuário da SB e atravesse as ilhas até o chefe.", 15, MUTED, 560))
			_settings_body.add_child(_label("SITE OFICIAL", 14, DIM, true))
			var link := LinkButton.new()
			link.text = SITE
			link.uri = SITE
			link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
			link.add_theme_color_override("font_color", TEAL)
			link.add_theme_color_override("font_hover_color", TEAL.lightened(0.3))
			link.add_theme_font_size_override("font_size", 15)
			link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			_settings_body.add_child(link)
			var open := _button("Abrir o site  ↗", func(): OS.shell_open(SITE), true, 18)
			open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			_settings_body.add_child(open)
			_settings_body.add_child(_label("Abre no seu navegador.", 13, DIM))
		"atualizacao":
			_settings_body.add_child(_label("ATUALIZAÇÃO", 18, ACCENT, true))
			var latest: Dictionary = Atualizador._latest
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 10)
			r.add_child(_label("Você está na", 17, CREAM))
			r.add_child(_chip("v" + Atualizador.VERSAO, DIM))
			if not latest.is_empty() and Atualizador.is_newer(latest["tag"], Atualizador.VERSAO):
				r.add_child(_label("· saiu a", 17, CREAM))
				r.add_child(_chip(latest["tag"], ACCENT))
			_settings_body.add_child(r)
			if Atualizador.can_auto_update():
				_settings_body.add_child(_wrap("O jogo confere no GitHub ao abrir. Se tiver versão nova, aparece a faixa laranja no topo com o botão de atualizar.", 14, MUTED, 560))
				_settings_body.add_child(_button("Procurar agora", func():
					if is_instance_valid(updater):
						updater._check()
					_settings.queue_free(), false, 15))
			else:
				_settings_body.add_child(_wrap("A atualização automática só funciona no jogo exportado para Windows.", 14, MUTED, 560))
			_settings_body.add_child(_label("Seu progresso (níveis, itens, capítulos) continua salvo.", 13, DIM))

## Controles: cada habilidade pode trocar de tecla (o padrão continua o de sempre).
var _waiting_key := "" # ação esperando a nova tecla
var _key_msg := ""

func _view_controls() -> void:
	_settings_body.add_child(_label("CONTROLES", 18, ACCENT, true))
	_settings_body.add_child(_label("Clique em Trocar e aperte a nova tecla (Esc cancela).", 13, DIM))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	_settings_body.add_child(grid)
	for t in Data.TECLAS_TROCAVEIS:
		var action: String = t[0]
		var l := _label(t[1], 16, CREAM)
		l.custom_minimum_size.x = 250
		grid.add_child(l)
		var waiting := _waiting_key == action
		var changed := Data.teclas.has(action)
		var chip := _chip("aperte uma tecla…" if waiting else Data.key_name(action), ACCENT if waiting else (PURPLE if changed else TEAL))
		chip.custom_minimum_size.x = 170
		grid.add_child(chip)
		grid.add_child(_button("Cancelar" if waiting else "Trocar", func():
			_waiting_key = "" if waiting else action
			_key_msg = ""
			_show_section("controles"), waiting, 14))
	if _key_msg != "":
		_settings_body.add_child(_label(_key_msg, 14, ACCENT))
	var fixed := HBoxContainer.new()
	fixed.add_theme_constant_override("separation", 8)
	fixed.add_child(_label("Fixas:", 14, DIM))
	for k in ["Andar W A S D", "Golpe: botão esquerdo", "Mirar: mouse", "Pausa: Esc", "Testes: F1"]:
		fixed.add_child(_chip(k, DIM))
	_settings_body.add_child(fixed)
	var reset := _button("Restaurar padrão", func():
		Data.reset_keys()
		_waiting_key = ""
		_key_msg = "Teclas de volta ao padrão."
		_show_section("controles"), false, 14)
	reset.disabled = Data.teclas.is_empty()
	_settings_body.add_child(reset)

func _input(event: InputEvent) -> void:
	if _waiting_key == "" or not is_instance_valid(_settings):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var action := _waiting_key
		_waiting_key = ""
		if event.physical_keycode == KEY_ESCAPE:
			_key_msg = ""
		else:
			var why := Data.set_key(action, event.physical_keycode)
			_key_msg = why if why != "" else "Pronto: agora é %s." % Data.key_name(action)
		_show_section("controles")

## Formato do minimapa do mapa aberto: quadrado ou redondo.
func _qualidade_row() -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	var l := _label("Qualidade gráfica", 17, CREAM)
	l.custom_minimum_size.x = 200
	r.add_child(l)
	for op in [["Baixa", 0], ["Média", 1], ["Alta", 2]]:
		var on: bool = Data.qualidade_grafica == op[1]
		var b := _button(("● " if on else "○ ") + str(op[0]), func():
			Data.qualidade_grafica = op[1]
			Data.save_config()
			get_tree().call_group("mundo", "aplicar_qualidade")
			Som.play("clique")
			_show_section("video"), on, 15)
		r.add_child(b)
	_settings_body.add_child(r)
	_settings_body.add_child(_label("Baixa: sem brilho, sombra simples, sem antisserrilhado. Alta: sombras em 2 faixas suaves e MSAA 4x.", 13, DIM))

func _minimap_row() -> void:
	var r := HBoxContainer.new()
	r.name = "FormatoMinimapa"
	r.add_theme_constant_override("separation", 10)
	var l := _label("Minimapa", 17, CREAM)
	l.custom_minimum_size.x = 140
	r.add_child(l)
	for op in [["Quadrado", false], ["Redondo", true]]:
		var on: bool = Data.minimapa_redondo == op[1]
		var b := _button(("● " if on else "○ ") + str(op[0]), func():
			Data.minimapa_redondo = op[1]
			Data.save_config()
			Som.play("clique")
			_show_section("jogo"), on, 15)
		b.name = str(op[0])
		r.add_child(b)
	_settings_body.add_child(r)
	_settings_body.add_child(_label("Formato do minimapa no canto da tela (mapa aberto).", 13, DIM))

func _volume_row(name: String, value: float, set_fn: Callable) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 14)
	var l := _label(name, 17, CREAM)
	l.custom_minimum_size.x = 140
	r.add_child(l)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 3)
	var pct := _label("%d%%" % int(round(value * 100)), 16, MUTED)
	var blocks: Array[ColorRect] = []
	var paint := func(x: float):
		for i in blocks.size():
			blocks[i].color = ACCENT if i < int(round(x * 10)) else Color(1, 1, 1, 0.1)
		pct.text = "%d%%" % int(round(x * 10) * 10)
	for i in 11:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(28, 18) if i > 0 else Vector2(18, 18)
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var level := i / 10.0
		c.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				set_fn.call(level)
				paint.call(level)
				Som.play("clique"))
		bar.add_child(c)
		if i > 0:
			blocks.append(c)
		else:
			c.color = Color(1, 1, 1, 0.05)
	r.add_child(bar)
	r.add_child(pct)
	paint.call(value)
	_settings_body.add_child(r)

func _toggle(name: String, on: bool, set_fn: Callable, hint: String) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 14)
	var l := _label(name, 17, CREAM)
	l.custom_minimum_size.x = 330
	r.add_child(l)
	var t := _button("LIGADO" if on else "DESLIGADO", func():
		set_fn.call(not on)
		_show_section(_current_section()), on, 13)
	t.custom_minimum_size.x = 140
	r.add_child(t)
	_settings_body.add_child(r)
	if hint != "":
		_settings_body.add_child(_label(hint, 13, DIM))

func _current_section() -> String:
	for k in _settings_buttons:
		var b: Button = _settings_buttons[k]
		if b.has_theme_color_override("font_color"):
			return k
	return "audio"
