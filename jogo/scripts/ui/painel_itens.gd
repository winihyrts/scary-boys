extends Control
## Janela de equipamentos (abre com I). Mostra as 6 peças vestidas e a bolsa.
## Clique numa peça da bolsa para vestir (a vestida volta pra bolsa). O jogo não pausa.

var world: Node3D

var _window: PanelContainer
var _title: Label
var _totals: Label
var _slots: VBoxContainer
var _bag: GridContainer
var _bag_title: Label
var _dirty := true

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if world and world.main:
		theme = world.main.theme_ui
	_build()
	Itens.changed.connect(func(): _dirty = true)

func is_open() -> bool:
	return _window.visible

func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_window = PanelContainer.new()
	_window.custom_minimum_size = Vector2(1040, 0)
	_window.visible = false
	center.add_child(_window)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	_window.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 26)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	_totals = Label.new()
	_totals.add_theme_font_size_override("font_size", 16)
	_totals.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	_totals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_totals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_totals)
	col.add_child(HSeparator.new())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	col.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(440, 0)
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(left)
	var vest := Label.new()
	vest.text = "Vestindo"
	vest.add_theme_font_size_override("font_size", 20)
	left.add_child(vest)
	_slots = VBoxContainer.new()
	_slots.add_theme_constant_override("separation", 6)
	left.add_child(_slots)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.custom_minimum_size = Vector2(540, 0)
	row.add_child(right)
	_bag_title = Label.new()
	_bag_title.add_theme_font_size_override("font_size", 20)
	right.add_child(_bag_title)
	var hint := Label.new()
	hint.text = "Clique numa peça para vestir. ✕ joga fora."
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.7, 0.72, 0.8))
	right.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_bag = GridContainer.new()
	_bag.columns = 2
	_bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag.add_theme_constant_override("h_separation", 6)
	_bag.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_bag)

	var close := Button.new()
	close.text = "Fechar [%s]" % Data.key_name("equipamentos")
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func(): _window.visible = false)
	col.add_child(close)

func _character() -> String:
	var p = world.local_player if world else null
	return p.character_id if is_instance_valid(p) else ""

func _process(_delta: float) -> void:
	var id := _character()
	if id == "":
		_window.visible = false
		return
	var blocked: bool = world._story_panel.visible or world._pause_panel.visible
	if Input.is_action_just_pressed("equipamentos") and not blocked:
		_window.visible = not _window.visible
		_dirty = true
	if _window.visible and (blocked or Input.is_action_just_pressed("pausar")):
		_window.visible = false
	if _window.visible and _dirty:
		_dirty = false
		_refresh(id)

static func _item_text(item: Dictionary) -> String:
	return "%s %s\n%s" % [Itens.TIPOS[item["tipo"]]["icone"], Itens.full_name(item), Itens.describe(item)]

func _refresh(id: String) -> void:
	_title.text = "Equipamentos — %s" % Data.character(id)["nome"]
	var parts := []
	for s in Itens.STATS:
		var v := Itens.stat(id, s)
		if v > 0:
			parts.append(Itens.stat_text(s, v))
	_totals.text = "Total: " + (", ".join(parts) if parts else "nada ainda — derrote monstros e abra baús!")
	for c in _slots.get_children():
		c.queue_free()
	var eq := Itens.equipped(id)
	for tipo in Itens.ORDEM:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(440, 50)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 14)
		if eq.has(tipo):
			b.text = _item_text(eq[tipo])
			b.add_theme_color_override("font_color", Itens.RARIDADES[eq[tipo]["raridade"]]["cor"])
			b.tooltip_text = "Clique para tirar (vai pra bolsa)"
			b.pressed.connect(func(): Itens.unequip(id, tipo))
		else:
			b.text = "%s %s — vazio" % [Itens.TIPOS[tipo]["icone"], Itens.TIPOS[tipo]["nome"]]
			b.disabled = true
		_slots.add_child(b)
	for c in _bag.get_children():
		c.queue_free()
	var bag := Itens.bag()
	_bag_title.text = "Bolsa (%d/%d)" % [bag.size(), Itens.BAG_SIZE]
	for i in bag.size():
		var item: Dictionary = bag[i]
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := Button.new()
		b.text = _item_text(item)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(220, 54)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", Itens.RARIDADES[item["raridade"]]["cor"])
		var better := not eq.has(item["tipo"]) or Itens.score(item) > Itens.score(eq[item["tipo"]])
		if better:
			b.text = "▲ " + b.text
		b.pressed.connect(func(): Itens.equip_from_bag(id, i))
		cell.add_child(b)
		var x := Button.new()
		x.text = "✕"
		x.custom_minimum_size = Vector2(36, 0)
		x.pressed.connect(func(): Itens.discard(i))
		cell.add_child(x)
		_bag.add_child(cell)
