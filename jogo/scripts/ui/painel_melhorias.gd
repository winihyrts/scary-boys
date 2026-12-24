extends Control
## Barra de XP (sempre na tela) + janela de melhorias (abre com Tab ou U).
## O jogo NÃO pausa com a janela aberta (é cooperativo), só o ataque fica travado.

var world: Node3D

var _xp_bar: ProgressBar
var _xp_text: Label
var _window: PanelContainer
var _title: Label
var _points: Label
var _rows := {} # melhoria → {valor: Label, botao: Button}
var _reset: Button
var _shown_key := ""
var _keys_down := {} # teclas 1-3 seguradas (pra não gastar vários pontos de uma vez)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if world and world.main:
		theme = world.main.theme_ui
	_build_xp_bar()
	_build_window()
	Prog.changed.connect(func(_id): _shown_key = "")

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
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_window = PanelContainer.new()
	_window.custom_minimum_size = Vector2(680, 0)
	_window.visible = false
	center.add_child(_window)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	_window.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 28)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	_points = Label.new()
	_points.add_theme_font_size_override("font_size", 20)
	_points.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_points)
	col.add_child(HSeparator.new())

	var key := 1
	for m in Prog.ORDEM:
		var info: Dictionary = Prog.MELHORIAS[m]
		if key == 4:
			var sub := Label.new()
			sub.text = "Ramos avançados (abrem com o nível)"
			sub.add_theme_font_size_override("font_size", 17)
			sub.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
			col.add_child(sub)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		col.add_child(row)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		var name_label := Label.new()
		name_label.text = "[%d] %s" % [key, info["nome"]] + ("" if int(info["nivel"]) <= 1 else "   (nível %d)" % int(info["nivel"]))
		name_label.add_theme_font_size_override("font_size", 22)
		texts.add_child(name_label)
		var desc := Label.new()
		desc.text = info["desc"]
		desc.add_theme_font_size_override("font_size", 15)
		desc.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
		texts.add_child(desc)
		var value := Label.new()
		value.custom_minimum_size = Vector2(190, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_size_override("font_size", 18)
		row.add_child(value)
		var button := Button.new()
		button.text = "+"
		button.custom_minimum_size = Vector2(56, 44)
		button.add_theme_font_size_override("font_size", 26)
		button.pressed.connect(_upgrade.bind(m))
		row.add_child(button)
		_rows[m] = {"valor": value, "botao": button, "nome": name_label, "desc": desc}
		key += 1

	col.add_child(HSeparator.new())
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 16)
	col.add_child(bottom)
	_reset = Button.new()
	_reset.text = "Redistribuir pontos"
	_reset.pressed.connect(func():
		var id := _character()
		if id != "":
			Prog.reset_points(id))
	bottom.add_child(_reset)
	var close := Button.new()
	close.text = "Fechar [%s]" % Data.key_name("melhorias")
	close.pressed.connect(func(): _window.visible = false)
	bottom.add_child(close)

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

	var d := Prog.of(id)
	var key := "%s|%s|%s" % [id, d, _window.visible]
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
	_title.text = "Melhorias — %s · Nível %d" % [Data.character(id)["nome"], lvl]
	_points.text = "Pontos para gastar: %d" % int(d["pontos"])
	var spent := 0
	for m in Prog.ORDEM:
		var have := int(d[m])
		spent += have
		var mx := int(Prog.MELHORIAS[m]["max"])
		var open := Prog.unlocked(id, m)
		_rows[m]["valor"].text = ("%d/%d  (%s)" % [have, mx, Prog.effect_text(m, have)] if have > 0 else "0/%d" % mx) if open else "abre no nível %d" % int(Prog.MELHORIAS[m]["nivel"])
		var faded := Color(1, 1, 1, 1.0 if open else 0.45)
		_rows[m]["nome"].modulate = faded
		_rows[m]["desc"].modulate = faded
		_rows[m]["botao"].disabled = not Prog.can_upgrade(id, m)
	_reset.disabled = spent == 0

