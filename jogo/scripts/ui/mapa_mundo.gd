extends Control
## Tela 2 do menu: mapa do mundo. Cada capítulo é um lugar com o seu bioma.
## Clique num lugar para ver os detalhes; o anfitrião escolhe e começa a missão.

const Fichas := preload("res://scripts/ui/fichas.gd")
const Preview := preload("res://scripts/ui/preview_3d.gd")
const ModelSlot := preload("res://scripts/model_slot.gd")
const DISPLAY_FONT := preload("res://assets/ui/Bungee.ttf")
const MAP_SIZE := Vector2(1010, 730)

var main: Node
var selected := 0 ## o que está aparecendo no painel (no anfitrião é o capítulo escolhido)
var canvas: MapCanvas
var _number: Label
var _title: Label
var _biome: Label
var _diff: HBoxContainer
var _modes: HBoxContainer
var _mode_info: Label
var _level: Label
var _status: Label
var _desc: Label
var _boss: Preview
var _boss_name: Label
var _monsters: HFlowContainer
var _tutorial: CheckButton
var _start: Button
var _wait: Label
var _players: Label

signal closed
var in_camp := false # aberto pela Mesa de Mapas do acampamento

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("070b12")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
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

	var title := _display("MAPA DO MUNDO", 44, Color("fff0ce"))
	title.position = Vector2(42, 20)
	root.add_child(title)
	var sub: Label = main.label("Clique num lugar para ver o que te espera. Vença um capítulo para abrir o caminho até o próximo.", 16, Color("79e6e8"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	sub.position = Vector2(46, 78)
	root.add_child(sub)
	if not in_camp:
		root.add_child(_steps()) # no Santuário da SB não tem "1 herói, 2 mapa"

	canvas = MapCanvas.new()
	canvas.screen = self
	canvas.position = Vector2(36, 112)
	canvas.size = MAP_SIZE
	root.add_child(canvas)

	# Painel de detalhes
	var panel := PanelContainer.new()
	panel.position = Vector2(1068, 104)
	panel.size = Vector2(500, 716)
	panel.custom_minimum_size = panel.size
	root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	_number = main.label("", 15, Color("ffb64d"))
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_number)
	_title = _display("", 24, Color.WHITE)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.x = 460
	col.add_child(_title)
	_biome = main.label("", 16, Color.WHITE)
	_biome.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_biome)
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 5)
	col.add_child(diff_row)
	var dl: Label = main.label("Perigo", 15, Color("acc6dc"))
	dl.custom_minimum_size.x = 110
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	diff_row.add_child(dl)
	_diff = HBoxContainer.new()
	_diff.add_theme_constant_override("separation", 4)
	diff_row.add_child(_diff)
	# Dificuldade: Médio → Difícil → Pesadelo → Assustador (cada uma abre ao vencer a anterior)
	var ml2: Label = main.label("DIFICULDADE", 13, Color("acc6dc"))
	ml2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(ml2)
	_modes = HBoxContainer.new()
	_modes.add_theme_constant_override("separation", 6)
	col.add_child(_modes)
	_mode_info = main.label("", 13, Color("acc6dc"))
	_mode_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_mode_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mode_info.custom_minimum_size.x = 460
	col.add_child(_mode_info)
	_level = main.label("", 15, Color("acc6dc"))
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_level)
	_status = main.label("", 16, Color("9fe870"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_status)
	_desc = main.label("", 15, Color("c9d6e2"))
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_desc.custom_minimum_size = Vector2(460, 44)
	col.add_child(_desc)
	_boss = Preview.new()
	_boss.custom_minimum_size = Vector2(460, 150)
	_boss.target_height = 1.9
	_boss.spin_speed = 0.7
	col.add_child(_boss)
	_boss_name = main.label("", 17, Color("ff8a7a"))
	col.add_child(_boss_name)
	var ml: Label = main.label("MONSTROS PELO CAMINHO", 13, Color("acc6dc"))
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(ml)
	_monsters = HFlowContainer.new()
	_monsters.add_theme_constant_override("h_separation", 6)
	_monsters.add_theme_constant_override("v_separation", 6)
	_monsters.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_monsters)
	_tutorial = CheckButton.new()
	_tutorial.text = "Tutorial: ensina os controles passo a passo"
	_tutorial.add_theme_font_size_override("font_size", 16)
	_tutorial.button_pressed = Data.tutorial
	_tutorial.toggled.connect(func(on):
		Data.tutorial = on
		Data.save_config())
	col.add_child(_tutorial)

	# Rodapé
	var back: Button = main.button("◀  Santuário da SB" if in_camp else "◀  Heróis", func():
		if in_camp:
			closed.emit()
		else:
			main.show_lobby())
	back.position = Vector2(36, 840)
	root.add_child(back)
	_players = main.label("", 16, Color("c9d6e2"))
	_players.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_players.position = Vector2(300 if in_camp else 200, 848)
	_players.size = Vector2(840, 30)
	root.add_child(_players)
	_start = main.button("COMEÇAR MISSÃO  ▶", func(): Net.start_game(selected))
	main._primary(_start)
	_start.add_theme_font_size_override("font_size", 22)
	_start.position = Vector2(1228, 832)
	_start.custom_minimum_size = Vector2(340, 58)
	_start.visible = Net.is_host()
	root.add_child(_start)
	_wait = main.label("Esperando o anfitrião começar...", 17, Color("ffd58a"))
	_wait.position = Vector2(1068, 846)
	_wait.size = Vector2(500, 30)
	_wait.visible = not Net.is_host()
	root.add_child(_wait)

	selected = Net.chapter_index
	show_chapter(selected)
	refresh_players()

func _display(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", DISPLAY_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l

func _steps() -> Control:
	var row := HBoxContainer.new()
	row.position = Vector2(1180, 34)
	row.add_theme_constant_override("separation", 10)
	row.add_child(_display("1  HERÓI", 20, Color("5d7489")))
	var line: Label = main.label("———", 20, Color("5d7489"))
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(line)
	row.add_child(_display("2  MAPA", 20, Color("ffb64d")))
	return row

## Clique num lugar do mapa.
func pick(index: int) -> void:
	Som.play("clique")
	if Net.is_host() and Data.chapter_unlocked(index):
		Net.choose_chapter(index) # avisa todo mundo; chapter_changed chama on_chapter_changed
	show_chapter(index)

func on_chapter_changed() -> void:
	show_chapter(Net.chapter_index)

func show_chapter(index: int) -> void:
	var c: Dictionary = Data.chapter(index)
	if c.is_empty():
		return
	selected = index
	var info: Dictionary = Fichas.mundo(c, index)
	var unlocked := Data.chapter_unlocked(index)
	var done: bool = c.get("id", "") in Data.completed
	var parts := str(c.get("titulo", "")).split(" — ", false, 1)
	_number.text = parts[0].to_upper() if parts.size() > 1 else "CAPÍTULO %d" % (index + 1)
	_title.text = parts[1] if parts.size() > 1 else str(c.get("titulo", ""))
	_biome.text = "●  " + str(info["bioma"])
	_biome.add_theme_color_override("font_color", (info["cor"] as Color).lerp(Color.WHITE, 0.25))
	for s in _diff.get_children():
		s.queue_free()
	var skulls := Fichas.caveiras(c)
	for i in 5:
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(40, 12)
		seg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seg.color = Color("e0525a") if i < skulls else Color(1, 1, 1, 0.08)
		_diff.add_child(seg)
	var mine: String = Net.players.get(Net.my_id(), {}).get("personagem", "devorador")
	var my_level := Prog.nivel(mine)
	var rec: int = info["nivel"]
	_level.text = "Nível recomendado: %d   (seu %s está no nível %d)" % [rec, Data.character(mine).get("nome", ""), my_level]
	_level.add_theme_color_override("font_color", Color("ff8a7a") if my_level + 2 < rec else Color("acc6dc"))
	if index == 0:
		_status.text = "TUTORIAL · " + ("Concluído ✔" if done else "Comece por aqui!")
	elif done:
		_status.text = "Concluído ✔"
	elif unlocked:
		_status.text = "Liberado: vamos nessa!"
	else:
		_status.text = "Trancado: vença o %s primeiro" % str(Data.chapter(index - 1).get("titulo", "")).split(" — ")[0]
	_status.add_theme_color_override("font_color", Color("ffd58a") if not unlocked else Color("9fe870"))
	_desc.text = str(c.get("descricao", ""))
	# Chefe
	var kind := str(c.get("chefe", "chefe"))
	var types: Dictionary = preload("res://scripts/enemy.gd").TYPES
	var model := kind if ModelSlot.find_path("monstros", kind) != "" else str(types.get(kind, {}).get("modelo", "chefe"))
	if kind == "":
		# ato sem chefe ainda (Ilha da Fome, Ato 1): mostra quem vem por aí
		_boss.visible = false
		_boss_name.text = "Guardião: %s (em breve)" % str(c.get("guardiao", "???")) if unlocked else "Guardião: ???"
	elif unlocked:
		_boss.show_model("monstros", model, info["cor"])
		_boss.visible = true
		_boss_name.text = "Chefe: " + Fichas.monster_name(kind)
	else:
		_boss.visible = false
		_boss_name.text = "Chefe: ???"
	for m in _monsters.get_children():
		m.queue_free()
	for entry in Fichas.monstros(c):
		var chip := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1, 1, 1, 0.06)
		st.set_corner_radius_all(10)
		st.content_margin_left = 10
		st.content_margin_right = 10
		st.content_margin_top = 3
		st.content_margin_bottom = 3
		chip.add_theme_stylebox_override("panel", st)
		var l: Label = main.label(("%s ×%d" % [Fichas.monster_name(entry[0]), entry[1]]) if unlocked else "???", 14, Color("dde6ee"))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		chip.add_child(l)
		_monsters.add_child(chip)
		if not unlocked and _monsters.get_child_count() >= 4:
			break
	_tutorial.visible = index == 0
	_start.disabled = not unlocked
	_fill_modes(index, unlocked)
	canvas.queue_redraw()

## Botões das 4 dificuldades do capítulo.
func _fill_modes(index: int, unlocked: bool) -> void:
	for b in _modes.get_children():
		b.queue_free()
	var cur: int = Net.dificuldade if index == Net.chapter_index else 0
	var best := Data.melhor_vitoria(index)
	for d in Data.DIFICULDADES.size():
		var info: Dictionary = Data.DIFICULDADES[d]
		var open := unlocked and Data.dificuldade_liberada(index, d)
		var cor := Color(str(info["cor"]))
		var b := Button.new()
		b.text = ("✔ " if d <= best else ("" if open else "🔒 ")) + str(info["nome"])
		b.custom_minimum_size = Vector2(110, 38)
		b.add_theme_font_size_override("font_size", 15)
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = not open or not Net.is_host()
		var on := d == cur and open
		var st := StyleBoxFlat.new()
		st.bg_color = Color(cor, 0.28 if on else 0.06)
		st.border_color = cor if on else Color(cor, 0.35)
		st.set_border_width_all(3 if on else 1)
		st.set_corner_radius_all(6)
		st.set_content_margin_all(6)
		for k in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_color_override("font_color", cor if open else Color(1, 1, 1, 0.35))
		b.add_theme_color_override("font_disabled_color", cor if on else (Color(cor, 0.8) if open else Color(1, 1, 1, 0.3)))
		b.add_theme_color_override("font_hover_color", cor.lightened(0.3))
		b.pressed.connect(func():
			Som.play("clique")
			Net.choose_difficulty(d))
		_modes.add_child(b)
	var info: Dictionary = Data.dificuldade(cur)
	if cur == 0:
		_mode_info.text = "Médio: o jogo normal. Vença para abrir o Difícil." if best < 0 else "Médio: o jogo normal."
	else:
		_mode_info.text = "%s: monstros ×%s, vida ×%s, dano ×%s · chefe mais forte · moedas e XP ×%s · menos itens e comida" % [
			info["nome"], _n(info["monstros"]), _n(info["vida"]), _n(info["dano"]), _n(info["recompensa"])]
	var nxt := cur + 1
	if unlocked and nxt < Data.DIFICULDADES.size() and not Data.dificuldade_liberada(index, nxt) and cur == Data.maior_liberada(index):
		_mode_info.text += "\nVença no %s para abrir o %s." % [info["nome"], Data.dificuldade(nxt)["nome"]]
	_mode_info.add_theme_color_override("font_color", Color(str(info["cor"])).lerp(Color.WHITE, 0.35))

static func _n(x) -> String:
	var f := float(x)
	return str(int(f)) if is_equal_approx(f, round(f)) else ("%.1f" % f).replace(".", ",")

func refresh_players() -> void:
	if not is_instance_valid(_players):
		return
	var names := []
	var ids := Net.players.keys()
	ids.sort()
	for pid in ids:
		var p: Dictionary = Net.players[pid]
		names.append("%s (%s)" % [p["nome"], Data.character(p["personagem"]).get("nome", "")])
	_players.text = "Grupo: " + ",  ".join(names)
	canvas.queue_redraw()

## ------------------------------------------------------------------------------------------
## O desenho do mapa (tudo feito com formas, sem imagem).
class MapCanvas extends Control:
	var screen: Control
	var hover := -1
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _pos(index: int) -> Vector2:
		var info: Dictionary = Fichas.mundo(Data.chapter(index), index)
		return (info["pos"] as Vector2) * size

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var h := -1
			for i in Data.chapters.size():
				if _pos(i).distance_to(event.position) < 34:
					h = i
			if h != hover:
				hover = h
				mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h >= 0 else Control.CURSOR_ARROW
				if h >= 0:
					Som.play("clique", null, 0.3)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and hover >= 0:
			screen.pick(hover)
			if event.double_click and Net.is_host() and Data.chapter_unlocked(hover):
				Net.start_game(hover)

	func _blob(center: Vector2, radius: Vector2, seed: float, n := 40) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in n:
			var a := TAU * i / n
			var wob := 1.0 + 0.10 * sin(a * 3.0 + seed) + 0.06 * sin(a * 7.0 + seed * 2.3) + 0.03 * sin(a * 13.0 + seed * 0.7)
			pts.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y) * wob)
		return pts

	func _draw() -> void:
		var w := size
		# Mar
		draw_rect(Rect2(Vector2.ZERO, w), Color("0d2638"))
		for i in 60:
			var p := Vector2(fposmod(i * 173.3 + t * 6.0, w.x), fposmod(i * 97.7, w.y))
			var a := 0.12 + 0.08 * sin(t * 1.5 + i)
			draw_arc(p, 9.0, PI * 1.15, PI * 1.85, 6, Color(0.6, 0.85, 1.0, a), 1.5)
		# Terras: continente e ilha (com água rasa em volta)
		var land := _blob(Vector2(0.33, 0.5) * w, Vector2(0.34, 0.47) * w, 1.3, 64)
		var island := _blob(Vector2(0.85, 0.52) * w, Vector2(0.115, 0.40) * w, 4.1, 48)
		for poly: PackedVector2Array in [land, island]:
			var shallow := PackedVector2Array()
			var c := Vector2.ZERO
			for p in poly:
				c += p
			c /= poly.size()
			for p in poly:
				shallow.append(c + (p - c) * 1.07)
			draw_colored_polygon(shallow, Color("1d4a5e"))
			draw_colored_polygon(poly, Color("2b2a2e"))
			var closed: PackedVector2Array = poly.duplicate()
			closed.append(poly[0])
			draw_polyline(closed, Color("c9b48a"), 2.0, true)
		# Biomas
		for i in Data.chapters.size():
			var c: Dictionary = Data.chapter(i)
			var info: Dictionary = Fichas.mundo(c, i)
			var center := _pos(i)
			var patch := _blob(center, Vector2(0.12, 0.15) * w, i * 2.7, 36)
			draw_colored_polygon(patch, (info["cor"] as Color).darkened(0.45))
			_icons(str(info["icone"]), center, i)
			if not Data.chapter_unlocked(i):
				draw_colored_polygon(patch, Color(0.02, 0.02, 0.04, 0.62))
		# Caminho entre os capítulos
		for i in Data.chapters.size() - 1:
			var a := _pos(i)
			var b := _pos(i + 1)
			var open := Data.chapter_unlocked(i + 1)
			var mid := (a + b) / 2 + (b - a).orthogonal().normalized() * 40.0 * (1 if i % 2 == 0 else -1)
			var prev := a
			var steps := 28
			for s in range(1, steps + 1):
				var k := float(s) / steps
				var p := a.lerp(mid, k).lerp(mid.lerp(b, k), k)
				var dash := int(floor(k * steps + (t * 3.0 if open else 0.0))) % 2 == 0
				if dash:
					draw_line(prev, p, Color("ffd27a") if open else Color(0.5, 0.5, 0.55, 0.45), 4.0 if open else 3.0)
				prev = p
		# Lugares
		for i in Data.chapters.size():
			_node(i)
		# Rosa dos ventos e moldura
		_compass(Vector2(w.x - 60, w.y - 60))
		draw_rect(Rect2(Vector2(3, 3), w - Vector2(6, 6)), Color("c9b48a"), false, 3.0)
		draw_rect(Rect2(Vector2(10, 10), w - Vector2(20, 20)), Color("c9b48a", 0.35), false, 1.0)
		# Nome do lugar sob o mouse
		if hover >= 0:
			var c: Dictionary = Data.chapter(hover)
			var text := str(c.get("titulo", "")).split(" — ")[-1]
			var font := get_theme_default_font()
			var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var p := _pos(hover) + Vector2(-tw / 2 - 10, -78)
			p.x = clamp(p.x, 8, w.x - tw - 28)
			draw_rect(Rect2(p, Vector2(tw + 20, 30)), Color(0.03, 0.05, 0.09, 0.92))
			draw_rect(Rect2(p, Vector2(tw + 20, 30)), Color("c9b48a"), false, 1.5)
			draw_string(font, p + Vector2(10, 21), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("fff0ce"))

	func _node(i: int) -> void:
		var c: Dictionary = Data.chapter(i)
		var info: Dictionary = Fichas.mundo(c, i)
		var p := _pos(i)
		var pop: float = clamp((t - i * 0.09) * 4.0, 0.0, 1.0)
		pop = 1.0 - pow(1.0 - pop, 3.0)
		var unlocked := Data.chapter_unlocked(i)
		var done: bool = c.get("id", "") in Data.completed
		var chosen: bool = i == Net.chapter_index
		var showing: bool = i == screen.selected
		var r := (24.0 + (5.0 if i == hover else 0.0)) * pop
		if r <= 0.5:
			return
		if chosen:
			var pulse := 0.5 + 0.5 * sin(t * 4.0)
			draw_arc(p, r + 8 + pulse * 6, 0, TAU, 40, Color(1, 0.8, 0.3, 0.8 - pulse * 0.5), 3.0)
		elif showing:
			draw_arc(p, r + 7, 0, TAU, 40, Color(0.5, 0.9, 1.0, 0.8), 2.0)
		draw_circle(p + Vector2(0, 4), r, Color(0, 0, 0, 0.45))
		var fill: Color = Color("f2b84b") if done else ((info["cor"] as Color) if unlocked else Color("3a3d45"))
		draw_circle(p, r, fill)
		draw_arc(p, r, 0, TAU, 40, Color("fff0ce") if unlocked else Color("6a6e78"), 3.0)
		var font: Font = preload("res://assets/ui/Bungee.ttf")
		if not unlocked:
			# cadeado
			draw_rect(Rect2(p + Vector2(-9, -2) * pop, Vector2(18, 14) * pop), Color("c9c9d0"))
			draw_arc(p + Vector2(0, -3) * pop, 6 * pop, PI, TAU, 12, Color("c9c9d0"), 3.0)
		else:
			var label := "✔" if done and i != hover else (str(i) if i > 0 else "T") # mesmo número do painel (Capítulo N); o tutorial é o T
			var f: Font = get_theme_default_font() if label == "✔" else font
			var fs := int(22 * pop)
			var sz := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			draw_string(f, p + Vector2(-sz.x / 2, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("1a1410"))
		if i == 0:
			var tut := "TUTORIAL"
			var ts := get_theme_default_font().get_string_size(tut, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			draw_string(get_theme_default_font(), p + Vector2(-ts.x / 2, r + 22), tut, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("9fe870"))
		# O grupo (uma bolinha por jogador) fica em cima do capítulo escolhido
		if chosen:
			var ids := Net.players.keys()
			ids.sort()
			var n := ids.size()
			for k in n:
				var pc: Color = Data.character(Net.players[ids[k]]["personagem"]).get("cor", Color.WHITE)
				var off := Vector2((k - (n - 1) / 2.0) * 16.0, -r - 22 + sin(t * 3.0 + k) * 3.0)
				draw_circle(p + off, 7, Color(0, 0, 0, 0.6))
				draw_circle(p + off, 6, pc)

	func _compass(c: Vector2) -> void:
		var col := Color("c9b48a")
		draw_circle(c, 30, Color(0, 0, 0, 0.35))
		draw_arc(c, 30, 0, TAU, 32, col, 1.5)
		for k in 4:
			var a := k * PI / 2 - PI / 2
			var tip := c + Vector2(cos(a), sin(a)) * 26
			var side := Vector2(cos(a + PI / 2), sin(a + PI / 2)) * 6
			draw_colored_polygon(PackedVector2Array([tip, c + side, c - side]), col if k == 0 else col.darkened(0.4))
		draw_string(get_theme_default_font(), c + Vector2(-5, -34), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)

	## Desenhinhos de cada bioma espalhados em volta do lugar.
	func _icons(kind: String, center: Vector2, seed: int) -> void:
		var offs := [Vector2(-62, -38), Vector2(58, -44), Vector2(-70, 34), Vector2(64, 38), Vector2(-8, -70), Vector2(6, 66)]
		for k in offs.size():
			var p: Vector2 = center + offs[k] + Vector2(sin(seed * 3.1 + k) * 8, cos(seed * 1.7 + k) * 8)
			var s := 0.8 + 0.25 * sin(seed + k * 2.0)
			match kind:
				"castelo": _tower(p, s)
				"pantano": _swamp(p, s, k)
				"vulcao": _volcano(p, s, k)
				"montanha": _mountain(p, s)
				"nucleo": _crystal(p, s, k)
				"cemiterio": _grave(p, s, k)
				"praia": _palm(p, s, k)
				"floresta": _pine(p, s)

	func _tower(p: Vector2, s: float) -> void:
		var col := Color("9b98a4")
		draw_rect(Rect2(p + Vector2(-8, -22) * s, Vector2(16, 22) * s), col)
		for b in 3:
			draw_rect(Rect2(p + Vector2(-8 + b * 6, -27) * s, Vector2(4, 5) * s), col)
		draw_rect(Rect2(p + Vector2(-3, -10) * s, Vector2(6, 10) * s), Color("1a1820"))

	func _swamp(p: Vector2, s: float, k: int) -> void:
		draw_set_transform(p, 0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 14 * s, Color(0.25, 0.75, 0.65, 0.55))
		draw_set_transform(Vector2.ZERO)
		for r in 3:
			var x := (r - 1) * 6 * s
			draw_line(p + Vector2(x, 0), p + Vector2(x + sin(t + k + r) * 2, -16 * s), Color("6fbf7f"), 2.0)

	func _volcano(p: Vector2, s: float, k: int) -> void:
		draw_colored_polygon(PackedVector2Array([p + Vector2(-18, 4) * s, p + Vector2(18, 4) * s, p + Vector2(5, -20) * s, p + Vector2(-5, -20) * s]), Color("5a2c22"))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -20) * s, p + Vector2(5, -20) * s, p + Vector2(2, -12) * s, p + Vector2(-3, -12) * s]), Color("ff7a2a"))
		var rise := fposmod(t * 8.0 + k * 13.0, 26.0)
		draw_circle(p + Vector2(sin(t + k) * 3, -24 * s - rise), 3 + rise * 0.15, Color(0.4, 0.35, 0.35, 0.5 - rise / 60.0))

	func _mountain(p: Vector2, s: float) -> void:
		draw_colored_polygon(PackedVector2Array([p + Vector2(-20, 6) * s, p + Vector2(20, 6) * s, p + Vector2(0, -24) * s]), Color("4d6a86"))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -13.5) * s, p + Vector2(7, -13.5) * s, p + Vector2(0, -24) * s]), Color("eef6ff"))

	func _crystal(p: Vector2, s: float, k: int) -> void:
		var glow := 0.6 + 0.4 * sin(t * 2.0 + k)
		draw_circle(p, 12 * s, Color(0.6, 0.35, 1.0, 0.18 * glow))
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -18) * s, p + Vector2(6, -4) * s, p + Vector2(0, 6) * s, p + Vector2(-6, -4) * s]), Color(0.75, 0.5, 1.0).lerp(Color.WHITE, 0.2 * glow))

	func _grave(p: Vector2, s: float, k: int) -> void:
		var col := Color("a8b2a8")
		if k % 2 == 0:
			draw_rect(Rect2(p + Vector2(-2, -18) * s, Vector2(4, 18) * s), col)
			draw_rect(Rect2(p + Vector2(-7, -14) * s, Vector2(14, 4) * s), col)
		else:
			draw_rect(Rect2(p + Vector2(-6, -12) * s, Vector2(12, 12) * s), col)
			draw_circle(p + Vector2(0, -12) * s, 6 * s, col)

	func _palm(p: Vector2, s: float, k: int) -> void:
		var top := p + Vector2(4, -24) * s
		draw_line(p, top, Color("8a6a3a"), 3.0)
		for leaf in 5:
			var a := -PI / 2 + (leaf - 2) * 0.6 + sin(t * 1.5 + k) * 0.08
			draw_line(top, top + Vector2(cos(a), sin(a) + 0.5) * 13 * s, Color("5fae4f"), 3.0)

	func _pine(p: Vector2, s: float) -> void:
		draw_rect(Rect2(p + Vector2(-2, -4) * s, Vector2(4, 6) * s), Color("5a4030"))
		for layer in 3:
			var y := -4 - layer * 8
			var hw := 13 - layer * 3
			draw_colored_polygon(PackedVector2Array([p + Vector2(-hw, y) * s, p + Vector2(hw, y) * s, p + Vector2(0, y - 12) * s]), Color("3f8a45").darkened(layer * 0.08))
