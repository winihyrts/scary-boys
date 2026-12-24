extends Node
## Telas do jogo (título, entrar em sala, sala) e troca para a partida.

const WorldScript := preload("res://scripts/world.gd")

const ACCENT := Color("ffb64d")
const BG := Color(0.07, 0.06, 0.09)

var ui: CanvasLayer
var screen: Control
var world: Node3D
var theme_ui: Theme
var status_label: Label
var _heroes: Control ## tela de escolha de personagem
var _map: Control ## mapa do mundo

func _ready() -> void:
	theme_ui = _make_theme()
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	Net.players_changed.connect(_on_players_changed)
	Net.chapter_changed.connect(func():
		if is_instance_valid(_map) and _map.is_inside_tree():
			_map.on_chapter_changed())
	Net.connected_to_host.connect(func(): _set_status("Conectado! Esperando a sala..."))
	Net.connection_failed.connect(func(reason): show_title(reason))
	Net.session_ended.connect(func(reason): _end_world(); show_title(reason))
	Net.game_started.connect(_on_game_started)
	Net.lobby_requested.connect(func(): _end_world(); show_lobby())

	var args := OS.get_cmdline_user_args()
	if "--teste" in args:
		add_child(preload("res://scripts/test_runner.gd").new())
		return
	show_title()

# ---------- Construção de telas ----------

func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("142841")
	normal.set_corner_radius_all(5)
	normal.border_color=Color("36546d")
	normal.set_border_width_all(1)
	normal.set_content_margin_all(12)
	var hover := normal.duplicate()
	hover.bg_color = Color("22435b")
	hover.border_color = Color("66dae0")
	hover.set_border_width_all(2)
	var pressed := normal.duplicate()
	pressed.bg_color = ACCENT.darkened(0.3)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.11, 0.1, 0.13)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", hover)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.45, 0.5))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("091528f5")
	panel.set_corner_radius_all(10)
	panel.set_content_margin_all(19)
	panel.border_color = Color("30536a")
	panel.set_border_width_all(2)
	t.set_stylebox("panel", "PanelContainer", panel)
	var edit := normal.duplicate()
	edit.bg_color = Color("08101f")
	t.set_stylebox("normal", "LineEdit", edit)
	t.set_stylebox("focus", "LineEdit", hover)
	return t

## Limpa a tela atual e devolve uma coluna centralizada para preencher.
func _new_screen(with_background := true) -> VBoxContainer:
	if screen:
		screen.queue_free()
	screen = Control.new()
	screen.theme = theme_ui
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(screen)
	if with_background:
		var bg := TextureRect.new()
		bg.texture = preload("res://assets/ui/portal.png")
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.modulate = Color("506882")
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		screen.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(520, 0)
	panel.add_child(box)
	return box

static func label(text: String, size := 22, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func(): Som.play("clique"))
	b.pressed.connect(action)
	return b

## Botões de volume (efeitos e música): cada clique troca 100% → 70% → 40% → 0%.
static func volume_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var steps := [1.0, 0.7, 0.4, 0.0]
	var fx := Button.new()
	var mus := Button.new()
	var show := func():
		fx.text = "Efeitos: %d%%" % int(round(Som.volume_efeitos * 100))
		mus.text = "Música: %d%%" % int(round(Som.volume_musica * 100))
	var next := func(v: float) -> float:
		for i in steps.size():
			if v > steps[i] - 0.05:
				return steps[(i + 1) % steps.size()]
		return steps[0]
	fx.pressed.connect(func():
		Som.set_volumes(next.call(Som.volume_efeitos), Som.volume_musica)
		Som.play("clique")
		show.call())
	mus.pressed.connect(func():
		Som.set_volumes(Som.volume_efeitos, next.call(Som.volume_musica))
		show.call())
	show.call()
	row.add_child(fx)
	row.add_child(mus)
	return row

func _set_status(text: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = text

# ---------- Título ----------

const DISPLAY_FONT = preload("res://assets/ui/Bungee.ttf")

func _primary(b: Button) -> void:
	for state in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = ACCENT if state=="normal" else Color("ffda87")
		style.set_corner_radius_all(5)
		style.set_content_margin_all(12)
		style.border_width_bottom=4
		style.border_color=Color("b85717")
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_"+state+"_color",BG)
	b.add_theme_color_override("font_color",BG)
	b.add_theme_font_override("font",DISPLAY_FONT)

var updater: Control
func show_title(message := "") -> void:
	Som.music("menu")
	Som.ambience("")
	if screen: screen.queue_free()
	screen=Control.new()
	ui.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.theme=theme_ui
	var bg := TextureRect.new()
	bg.texture=preload("res://assets/ui/portal.png")
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	screen.add_child(center)
	center.anchor_left=0.048
	center.anchor_right=0.369
	center.anchor_bottom=1.0
	var box := VBoxContainer.new()
	box.custom_minimum_size.x=454
	box.add_theme_constant_override("separation",12)
	center.add_child(box)
	var brand := Control.new()
	brand.custom_minimum_size.y=243
	box.add_child(brand)
	for i in 2:
		var word := Label.new()
		word.text=["SCARY","BOYS"][i]
		word.add_theme_font_override("font",DISPLAY_FONT)
		word.add_theme_font_size_override("font_size",[109,129][i])
		word.add_theme_color_override("font_color",[Color("fff0ce"),ACCENT][i])
		word.add_theme_color_override("font_shadow_color",[Color("297483"),Color("ab461d")][i])
		word.add_theme_constant_override("shadow_offset_y",8)
		word.add_theme_constant_override("shadow_offset_x",0)
		brand.add_child(word)
		word.position=Vector2((454-word.get_minimum_size().x)/2,55+103*i-word.get_minimum_size().y/2)
	var tag := label("A   M A S M O R R A   E S Q U E C I D A",17,Color("79e6e8"))
	box.add_child(tag)
	var space := Control.new()
	space.custom_minimum_size.y=22
	box.add_child(space)
	var cap := label("NOME DO JOGADOR",15,Color("acc6dc"))
	cap.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(cap)
	var name_edit := LineEdit.new()
	name_edit.text=Data.player_name
	name_edit.placeholder_text="Jogador"
	name_edit.max_length=16
	name_edit.text_changed.connect(func(t): Data.player_name = t.strip_edges() if not t.strip_edges().is_empty() else "Jogador")
	box.add_child(name_edit)
	var solo := button("Jogar sozinho",func():
		Data.save_config()
		Net.start_solo()
		show_lobby())
	_primary(solo)
	box.add_child(solo)
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation",12)
	box.add_child(group)
	var host := button("Criar sala",_host)
	host.tooltip_text="Até quatro jogadores"
	var join := button("Entrar na sala",func():
		Data.save_config()
		show_join())
	for b in [host,join]:
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		group.add_child(b)
	var leave := button("Sair do jogo",func(): get_tree().quit())
	leave.flat=true
	leave.add_theme_color_override("font_color",Color("aac6d7"))
	leave.add_theme_font_size_override("font_size",18)
	box.add_child(leave)
	status_label=label(message,16,Color("ffa08c"))
	status_label.custom_minimum_size.y=42
	box.add_child(status_label)
	var saved := label("Progresso salvo neste computador\n" + Data.save_summary(), 14, Color("8fb3c9"))
	saved.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(saved)
	# versão + botão de atualizar (canto de baixo à direita)
	updater = preload("res://scripts/atualizador.gd").new()
	screen.add_child(updater)
	updater.anchor_left = 1.0
	updater.anchor_right = 1.0
	updater.anchor_top = 1.0
	updater.anchor_bottom = 1.0
	updater.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	updater.grow_vertical = Control.GROW_DIRECTION_BEGIN
	updater.offset_right = -24
	updater.offset_bottom = -20
	updater.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_primary(updater._button)

func _host() -> void:
	Data.save_config()
	var err := Net.host_game()
	if err != OK:
		show_title("Não consegui criar a sala na porta %d (erro %d). Ela já está em uso?" % [Net.PORT, err])
		return
	show_lobby()

# ---------- Entrar ----------

func show_join() -> void:
	var box := _new_screen()
	box.add_child(label("Entrar numa sala", 36, ACCENT))
	box.add_child(label("Peça o IP para quem criou a sala.\nNa mesma casa use o IP local; pela internet, use Radmin VPN, ZeroTier ou Hamachi, ou abra a porta %d." % Net.PORT, 18, Color(0.75, 0.75, 0.8)))
	var ip_edit := LineEdit.new()
	ip_edit.text = Data.last_ip
	ip_edit.placeholder_text = "Ex.: 192.168.0.10"
	ip_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(ip_edit)
	var do_connect := func():
		var ip := ip_edit.text.strip_edges()
		if ip.is_empty():
			_set_status("Digite o IP.")
			return
		Data.last_ip = ip
		Data.save_config()
		if Net.join_game(ip) != OK:
			_set_status("Endereço inválido.")
			return
		_set_status("Conectando a %s..." % ip)
	ip_edit.text_submitted.connect(func(_t): do_connect.call())
	box.add_child(button("Conectar", do_connect))
	box.add_child(button("Voltar", func():
		Net.leave()
		show_title()))
	status_label = label("", 18, Color(0.9, 0.85, 0.5))
	box.add_child(status_label)

# ---------- Sala ----------

## Tela 1: escolha do herói (vitrine 3D + ficha).
func show_lobby() -> void:
	Som.music("menu")
	Som.ambience("")
	_clear_screen()
	_heroes = preload("res://scripts/ui/tela_personagens.gd").new()
	_heroes.main = self
	_heroes.theme = theme_ui
	screen = _heroes
	ui.add_child(_heroes)

## Tela 2: mapa do mundo com os capítulos.
func show_map() -> void:
	Som.music("menu")
	_clear_screen()
	_map = preload("res://scripts/ui/mapa_mundo.gd").new()
	_map.main = self
	_map.theme = theme_ui
	screen = _map
	ui.add_child(_map)

func _clear_screen() -> void:
	if screen:
		screen.queue_free()
	screen = null
	_heroes = null
	_map = null

## Mostra a ficha de um personagem na tela de heróis.
func _describe(id: String) -> void:
	if is_instance_valid(_heroes):
		_heroes.show_character(id)

func _on_players_changed() -> void:
	if is_instance_valid(_heroes):
		_heroes.refresh()
	if is_instance_valid(_map):
		_map.refresh_players()

# ---------- Partida ----------

func _on_game_started(chapter_index: int) -> void:
	_end_world()
	_clear_screen()
	world = WorldScript.new()
	world.name = "World"
	world.main = self
	world.chapter_index = chapter_index
	add_child(world)

func _end_world() -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
