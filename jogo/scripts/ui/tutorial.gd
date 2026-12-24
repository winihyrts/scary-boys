extends Control
## Tutorial do Capítulo 1: um passo de cada vez, no canto da tela.
## Cada passo termina sozinho quando o jogador faz a ação (ou com Enter, para pular).
## Só aparece no computador de quem está com o tutorial ligado (dá para desligar no mapa do mundo).

const DISPLAY_FONT := preload("res://assets/ui/Bungee.ttf")

var world: Node3D
var step := 0
var done := false
var _card: PanelContainer
var _count: Label
var _title: Label
var _body: Label
var _keys: HBoxContainer
var _dots: HBoxContainer
var _ok: Label
var _marker: MeshInstance3D
var _base := {} # contadores do jogador quando o passo começou
var _start_pos := Vector3.ZERO
var _wait := 0.0 # pausa curta depois de completar um passo
var _t := 0.0

## [id, título, texto, teclas]. {tec}/{esp} viram o nome da técnica/especial do personagem.
const STEPS := [
	["mover", "Ande pela masmorra", "Use W A S D (ou as setas) para andar. A câmera segue você.", ["W", "A", "S", "D"]],
	["atacar", "Hora da porrada", "Mire com o mouse e clique com o botão esquerdo para atacar. Derrube 2 monstros!", ["CLIQUE"]],
	["rolar", "Role para desviar", "Aperte ESPAÇO para rolar. Rolando, você atravessa os golpes sem levar dano.", ["ESPAÇO"]],
	["comida", "Coma alguma coisa", "Monstros derrubam comida. Passe por cima de uma maçã, hambúrguer ou pizza: cura e dá cargas.", []],
	["tecnica", "Dano [Q]: {tec}", "{tec_desc} No [R] fica a sua Defesa. Troque as 3 na aba Habilidades.", ["Q"]],
	["especial", "Controle [E]: {esp}", "{esp_desc} Cada tecla tem uma categoria: Q Dano, R Defesa, E Controle.", ["E"]],
	["arvore", "Árvore de habilidades", "Cada nível dá 1 ponto. Aperte TAB: as melhorias ficam à esquerda; gaste em vida, dano e mais.", ["TAB"]],
	["equip", "Equipamentos", "Ache o baú dourado no fundo da masmorra. Depois aperte TAB: os itens ficam em volta do herói e a bolsa à direita.", ["TAB"]],
	["chefe", "Derrote o Guardião!", "Siga até a sala do trono. Quando aparecer um círculo vermelho no chão, saia de dentro: é onde ele vai bater.", []],
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = PanelContainer.new()
	_card.position = Vector2(20, 230)
	_card.custom_minimum_size = Vector2(390, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.06, 0.11, 0.9)
	style.border_color = Color("9fe870")
	style.set_border_width_all(2)
	style.border_width_left = 6
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	_card.add_theme_stylebox_override("panel", style)
	add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_card.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_count = _label("", 13, Color("9fe870"))
	_count.add_theme_font_override("font", DISPLAY_FONT)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_count)
	_dots = HBoxContainer.new()
	_dots.add_theme_constant_override("separation", 4)
	head.add_child(_dots)
	for i in STEPS.size():
		var d := ColorRect.new()
		d.custom_minimum_size = Vector2(12, 6)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_dots.add_child(d)
	_title = _label("", 21, Color("fff0ce"))
	col.add_child(_title)
	_body = _label("", 16, Color("c9d6e2"))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.x = 360
	col.add_child(_body)
	_keys = HBoxContainer.new()
	_keys.add_theme_constant_override("separation", 6)
	col.add_child(_keys)
	var foot := _label("[Enter] pular esta dica  ·  desliga no mapa do mundo", 12, Color("7c90a3"))
	col.add_child(foot)
	_ok = _label("✔ BOA!", 30, Color("9fe870"))
	_ok.add_theme_font_override("font", DISPLAY_FONT)
	_ok.position = Vector2(140, 190)
	_ok.visible = false
	add_child(_ok)
	_marker = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.45
	cone.bottom_radius = 0.0
	cone.height = 0.8
	_marker.mesh = cone
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("9fe870")
	m.emission_enabled = true
	m.emission = Color("9fe870")
	m.emission_energy_multiplier = 1.5
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.material_override = m
	_marker.visible = false
	world.add_child(_marker)
	_card.visible = false
	_begin(0)

func _exit_tree() -> void:
	if is_instance_valid(_marker):
		_marker.queue_free()

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _player() -> Node3D:
	return world.local_player if world and is_instance_valid(world.local_player) else null

func _begin(index: int) -> void:
	step = index
	if step >= STEPS.size():
		done = true
		_card.visible = false
		_marker.visible = false
		return
	var p := _player()
	var c: Dictionary = Data.character(p.character_id) if p else {}
	var s: Array = STEPS[step]
	_count.text = "TUTORIAL  %d/%d" % [step + 1, STEPS.size()]
	_title.text = _fill(str(s[1]), c)
	_body.text = _fill(str(s[2]), c)
	for k in _keys.get_children():
		k.queue_free()
	for key in s[3]:
		_keys.add_child(_keycap(str(key)))
	for i in _dots.get_child_count():
		(_dots.get_child(i) as ColorRect).color = Color("9fe870") if i < step else (Color("fff0ce") if i == step else Color(1, 1, 1, 0.15))
	_base = _snapshot()
	if p:
		_start_pos = p.position

func _fill(text: String, c: Dictionary) -> String:
	var p := _player()
	if p == null:
		return text.replace("{tec_desc}", "").replace("{esp_desc}", "").replace("{tec}", "técnica").replace("{esp}", "especial")
	var H := preload("res://scripts/kits/habilidades.gd")
	var lo: Dictionary = H.loadout(p.character_id)
	return text.replace("{tec_desc}", H.desc(p.character_id, lo["q"])).replace("{esp_desc}", H.desc(p.character_id, lo["e"])) \
		.replace("{tec}", H.nome(p.character_id, lo["q"])).replace("{esp}", H.nome(p.character_id, lo["e"]))

func _keycap(text: String) -> Control:
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color("1c2c3c")
	st.border_color = Color("fff0ce")
	st.set_border_width_all(2)
	st.border_width_bottom = 5
	st.set_corner_radius_all(6)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	box.add_theme_stylebox_override("panel", st)
	var l := _label(text, 18, Color("fff0ce"))
	l.add_theme_font_override("font", DISPLAY_FONT)
	box.add_child(l)
	return box

func _snapshot() -> Dictionary:
	var p := _player()
	if p == null:
		return {}
	return {"kills": p.kills_seen, "rolls": p.rolls_done, "eat": p.eat_tick, "tech": int(p.slot_used["q"]), "special": int(p.slot_used["e"])}

## O passo atual foi cumprido?
func _completed() -> bool:
	var p := _player()
	if p == null or _base.is_empty():
		return false
	match str(STEPS[step][0]):
		"mover": return p.position.distance_to(_start_pos) > 4.0
		"atacar": return p.kills_seen - int(_base["kills"]) >= 2
		"rolar": return p.rolls_done > int(_base["rolls"])
		"comida": return p.eat_tick > int(_base["eat"])
		"tecnica": return int(p.slot_used["q"]) > int(_base["tech"])
		"especial": return int(p.slot_used["e"]) > int(_base["special"])
		"arvore": return world.melhorias_panel != null and world.melhorias_panel.is_open()
		"equip":
			# o Tab é o mesmo menu da árvore: só conta se fechar e abrir de novo
			if world.itens_panel == null:
				return false
			if not world.itens_panel.is_open():
				_base["equip_fechou"] = true
			return _base.get("equip_fechou", false) and world.itens_panel.is_open()
		"chefe": return world._ended
	return false

## Onde a seta verde aponta (ou null).
func _target() -> Variant:
	var p := _player()
	if p == null:
		return null
	match str(STEPS[step][0]):
		"comida":
			var best: Variant = null
			var dist := 22.0
			for f in get_tree().get_nodes_in_group("food"):
				var d: float = p.position.distance_to(f.position)
				if d < dist:
					dist = d
					best = f.position
			return best
		"equip":
			for e in world.entities.get_children():
				if e.get("kind") == "bau":
					return e.position
		"chefe":
			if is_instance_valid(world.boss):
				return world.boss.position + Vector3(0, 2.5, 0)
	return null

func skip() -> void:
	if not done:
		_begin(step + 1)

func _input(event: InputEvent) -> void:
	if done or not _card.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		skip()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_t += delta
	if done:
		return
	var story_open: bool = world._story_panel != null and world._story_panel.visible
	_card.visible = not story_open and not world._ended
	_card.modulate.a = 0.12 if world.melhorias_open() else 1.0 # não tapa as janelas de Tab/I/F1
	if _wait > 0:
		_wait -= delta
		_ok.modulate.a = clamp(_wait / 0.6, 0.0, 1.0)
		if _wait <= 0:
			_ok.visible = false
			_begin(step + 1)
		return
	if story_open:
		return
	if _base.is_empty() and _player() != null:
		_begin(step) # o jogador acabou de aparecer: preenche os nomes da técnica/especial
		return
	if _completed():
		Som.play("subir_nivel", null, 0.5)
		_ok.visible = true
		_ok.modulate.a = 1.0
		_wait = 1.1
		return
	var target: Variant = _target()
	_marker.visible = target != null
	if target != null:
		_marker.position = (target as Vector3) + Vector3(0, 2.0 + 0.3 * sin(_t * 4.0), 0)
		_marker.rotation.y += delta * 2.0
	# brilho na borda do cartão
	var st := _card.get_theme_stylebox("panel") as StyleBoxFlat
	if st:
		st.border_color = Color("9fe870").lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 3.0))
