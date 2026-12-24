extends Control
## Menu de desenvolvedor (F1). Liga trapaças só neste computador.
## No multiplayer, "pular fase" e "matar todos" só funcionam pra quem criou a sala.
const Habilidades := preload("res://scripts/kits/habilidades.gd")

var world: Node3D
var _window: PanelContainer
var _labels := {}   # id do botão → Button (pra atualizar o texto)
var _info: Label
var _cmd: LineEdit
var _out: Label
var _log: Array[String] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if world and world.main:
		theme = world.main.theme_ui
	_build()

func is_open() -> bool:
	return _window.visible

func _build() -> void:
	_window = PanelContainer.new()
	_window.visible = false
	_window.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_window.offset_left = -440
	_window.offset_right = -20
	_window.offset_top = -380
	_window.offset_bottom = 380
	add_child(_window)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	_window.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scroll.add_child(col)
	var title := Label.new()
	title.text = "Desenvolvedor  [F1]"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.45, 1.0, 0.6))
	col.add_child(title)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 14)
	_info.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(_info)

	_section(col, "Comando  (digite \"ajuda\" e aperte Enter)")
	_cmd = LineEdit.new()
	_cmd.placeholder_text = "clique aqui: nivel 20 · capitulo 5 · itens"
	_cmd.add_theme_font_size_override("font_size", 16)
	_cmd.text_submitted.connect(func(t: String):
		run(t)
		_cmd.clear()
		_update_texts())
	col.add_child(_cmd)
	_out = Label.new()
	_out.add_theme_font_size_override("font_size", 13)
	_out.add_theme_color_override("font_color", Color(0.7, 1.0, 0.75))
	_out.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(_out)

	_section(col, "Você")
	_button(col, "god", _toggle_god)
	_button(col, "cd", _toggle_cd)
	_button(col, "dano", _cycle_damage)
	_button(col, "vel", _cycle_speed)
	_button(col, "vida", func(): Dev.hp_bonus += 20.0; _refresh_player(); _say("+20 de vida máxima"))
	_button(col, "vida0", func(): Dev.hp_bonus = 0.0; _refresh_player(); _say("Vida extra zerada"))
	_button(col, "curar", _heal)
	_section(col, "Nível e itens")
	_button(col, "nivel1", func(): _levels(1))
	_button(col, "nivel5", func(): _levels(5))
	_button(col, "nivelmax", func(): _levels(Prog.MAX_LEVEL))
	_button(col, "pontos", _points)
	_button(col, "item", _item)
	_section(col, "Fase")
	_button(col, "chefe", _go_boss)
	_button(col, "matar", _kill_all)
	_button(col, "vencer", _win)
	_button(col, "liberar", _unlock_all)
	_button(col, "reset", func(): Dev.reset(); _refresh_player(); _say("Trapaças desligadas"))
	_update_texts()

func typing() -> bool:
	return _window.visible and _cmd != null and _cmd.has_focus()

# ---------- Linha de comando ----------

const AJUDA := """deus · recarga · dano N · vel N · vida N · curar
nivel N · pontos N · item NOME · itens · arma
chefe · matar · pular · capitulo N · liberar
monstro TIPO [qtd] · reset
habs (lista as 10 novas) · hab Q|R|E N (equipa a nº N)
item: guardiao matriarca coroado gigante sombra coveiro dono campeao lendario"""

const ITEM_ALIAS := {"guardiao": "chefe", "martelo": "chefe", "matriarca": "matriarca", "coroado": "coroado", "coroa": "coroado",
	"gigante": "gigante", "sombra": "sombra", "coveiro": "coveiro", "dono": "dono_despensa", "despensa": "dono_despensa", "campeao": "campeao"}

func _print(text: String) -> void:
	_log.append(text)
	while _log.size() > 6:
		_log.pop_front()
	_out.text = "\n".join(_log)

## Roda um comando digitado. Devolve o texto da resposta (também aparece embaixo da caixa).
func run(line: String) -> String:
	Dev.enabled = true
	var parts := line.strip_edges().to_lower().split(" ", false)
	if parts.is_empty():
		return ""
	var cmd := parts[0].replace("í", "i").replace("ã", "a").replace("á", "a").replace("é", "e")
	var arg := parts[1] if parts.size() > 1 else ""
	var n := int(arg) if arg.is_valid_int() else -1
	var id := _character()
	var p := _player()
	var reply := ""
	match cmd:
		"ajuda", "help", "?":
			reply = AJUDA
		"deus", "god", "invencivel":
			_toggle_god()
			reply = "Invencível " + ("ligado" if Dev.god else "desligado")
		"recarga", "cd":
			_toggle_cd()
			reply = "Sem recarga " + ("ligado" if Dev.no_cooldown else "desligado")
		"dano":
			var best := 0
			for i in Dev.DANOS.size():
				if n >= Dev.DANOS[i]:
					best = i
			Dev.damage_level = best
			reply = "Dano x%s" % str(Dev.damage())
		"vel", "velocidade":
			var best := 0
			for i in Dev.VELOCIDADES.size():
				if float(arg) >= Dev.VELOCIDADES[i]:
					best = i
			Dev.speed_level = best
			reply = "Velocidade x%s" % str(Dev.speed())
		"vida":
			Dev.hp_bonus = clampf(float(n), 0.0, 500.0) if n >= 0 else Dev.hp_bonus + 20.0
			_refresh_player()
			reply = "Vida extra: +%d" % int(Dev.hp_bonus)
		"curar":
			_heal()
			reply = "Vida cheia"
		"nivel", "level":
			if id == "" or n < 1:
				reply = "Use: nivel 15"
			else:
				var lvl := Prog.nivel(id)
				if n > lvl:
					_levels(n - lvl)
				reply = "Nível %d" % Prog.nivel(id)
		"pontos":
			if id != "":
				var d := Prog.of(id)
				d["pontos"] = int(d["pontos"]) + (n if n > 0 else 5)
				Prog._save()
				Prog.changed.emit(id)
				reply = "Pontos: %d (Tab)" % int(d["pontos"])
		"item":
			if id == "":
				return ""
			var item := {}
			if ITEM_ALIAS.has(arg):
				item = Itens.make_unique(ITEM_ALIAS[arg], world.chapter_index)
			elif arg == "arma":
				item = Itens.make("arma", "lendario", 6)
			else:
				var tipo: String = arg if Itens.TIPOS.has(arg) else Itens.ORDEM[randi() % Itens.ORDEM.size()]
				item = Itens.make(tipo, "lendario", 6)
			reply = "Ganhou %s (%s)" % [Itens.full_name(item), Itens.receive(id, item)]
		"arma":
			if id != "":
				var item := Itens.make("arma", "lendario", 6)
				reply = "Ganhou %s (%s)" % [Itens.full_name(item), Itens.receive(id, item)]
		"itens":
			if id != "":
				for k in Itens.UNICOS:
					Itens.receive(id, Itens.make_unique(k, world.chapter_index))
				reply = "Os 8 itens de chefe foram pra você (veja com I)"
		"chefe":
			_go_boss()
			reply = "Indo pro chefe"
		"matar":
			_kill_all()
			reply = "Monstros eliminados" if Net.is_host() else "Só quem criou a sala"
		"pular", "vencer":
			reply = "Fase vencida" if Net.is_host() else "Só quem criou a sala"
			_win()
		"capitulo", "cap":
			if not Net.is_host():
				reply = "Só quem criou a sala"
			elif n < 1 or n > Data.chapters.size():
				reply = "Use: capitulo 1 a %d" % Data.chapters.size()
			else:
				for i in n - 1:
					Data.mark_completed(str(Data.chapter(i).get("id", "")))
				Dev.enabled = true
				var tree := get_tree()
				Net.return_to_lobby() # isto apaga a fase (e este painel)
				tree.create_timer(0.3).timeout.connect(Net.start_game.bind(n - 1))
				return "Indo pro capítulo %d" % n
		"liberar":
			_unlock_all()
			reply = "Todos os capítulos liberados"
		"monstro":
			var types: Dictionary = preload("res://scripts/enemy.gd").TYPES
			if not Net.is_host():
				reply = "Só quem criou a sala"
			elif not types.has(arg) or p == null:
				reply = "Tipos: " + ", ".join(types.keys().slice(0, 12)) + "..."
			else:
				var qtd := clampi(int(parts[2]) if parts.size() > 2 and parts[2].is_valid_int() else 1, 1, 10)
				for i in qtd:
					world.spawn_enemy(arg, p.position + p.aim_dir * 5.0 + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), 1.0)
				reply = "%d × %s" % [qtd, arg]
		"habs", "habilidades":
			var lines := []
			var list: Array = Habilidades.Expansao.LISTA.get(id, [])
			for i in list.size():
				lines.append("%d %s [%s]" % [i + 1, list[i][0], Habilidades.Categorias.slot_of(id, "x_%s_%02d" % [id, i + 1]).to_upper()])
			var novos: Array = Habilidades.Poderes.LISTA.get(id, [])
			for i in novos.size():
				lines.append("p%d %s [%s]" % [i + 1, novos[i][0], Habilidades.Categorias.slot_of(id, "p_%s_%d" % [id, i + 1]).to_upper()])
			var defs: Array = Habilidades.Defesas.LISTA.get(id, [])
			for i in defs.size():
				lines.append("d%d %s [R]" % [i + 1, defs[i][0]])
			reply = "  ·  ".join(lines) + "\nUse: hab q 3 · hab r p2 · hab r d1  (cada uma só na tecla dela: Q Dano, R Defesa, E Controle)"
		"hab":
			var slot := arg
			var what := parts[2] if parts.size() > 2 else ""
			if not slot in Habilidades.SLOTS or what == "":
				reply = "Use: hab q 3 · hab r p2 · hab e p4 · hab q tecnica"
			else:
				var hid := what
				if what.is_valid_int():
					hid = "x_%s_%02d" % [id, int(what)]
				elif what.begins_with("p") and what.substr(1).is_valid_int():
					hid = "p_%s_%d" % [id, int(what.substr(1))]
				elif what.begins_with("d") and what.substr(1).is_valid_int():
					hid = "d_%s_%d" % [id, int(what.substr(1))]
				if Habilidades.choose(id, slot, hid):
					if p and p.kit:
						p.kit.slot_cd.erase(hid)
					reply = "[%s] agora é %s" % [slot.to_upper(), Habilidades.nome(id, hid)]
				else:
					reply = "Não dá pra pôr \"%s\" no [%s] (Q = Dano, R = Defesa, E = Controle)" % [what, slot.to_upper()]
		"reset":
			Dev.reset()
			_refresh_player()
			reply = "Trapaças desligadas"
		_:
			reply = "Não conheço \"%s\". Digite ajuda." % cmd
	_print("> %s\n%s" % [line, reply])
	return reply

func _section(col: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	col.add_child(l)

func _button(col: VBoxContainer, id: String, action: Callable) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 16)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		action.call()
		_update_texts())
	col.add_child(b)
	_labels[id] = b

func _update_texts() -> void:
	var host := Net.is_host()
	var texts := {
		"god": "Invencível: %s" % ("LIGADO" if Dev.god else "desligado"),
		"cd": "Sem recarga (técnica/especial): %s" % ("LIGADO" if Dev.no_cooldown else "desligado"),
		"dano": "Dano: x%s  (clique pra trocar)" % str(Dev.damage()),
		"vel": "Velocidade: x%s  (clique pra trocar)" % str(Dev.speed()),
		"vida": "+20 de vida máxima (agora +%d)" % int(Dev.hp_bonus),
		"vida0": "Tirar a vida extra",
		"curar": "Curar tudo e levantar",
		"nivel1": "+1 nível",
		"nivel5": "+5 níveis",
		"nivelmax": "Nível máximo (%d)" % Prog.MAX_LEVEL,
		"pontos": "+5 pontos de melhoria",
		"item": "Ganhar um equipamento lendário",
		"chefe": "Ir até o chefe",
		"matar": "Matar todos os monstros" + ("" if host else "  (só quem criou a sala)"),
		"vencer": "Pular fase (vencer agora)" + ("" if host else "  (só quem criou a sala)"),
		"liberar": "Liberar todos os capítulos",
		"reset": "Desligar todas as trapaças",
	}
	for id in texts:
		_labels[id].text = texts[id]
	_labels["matar"].disabled = not host
	_labels["vencer"].disabled = not host
	_info.text = "Vale só neste computador. Personagem: %s · nível %d" % [_character_name(), Prog.nivel(_character())] if _character() != "" else ""

func _character() -> String:
	var p = world.local_player if world else null
	return p.character_id if is_instance_valid(p) else ""

func _character_name() -> String:
	return Data.character(_character())["nome"] if _character() != "" else ""

func _player() -> Node:
	return world.local_player if world and is_instance_valid(world.local_player) else null

func _say(text: String) -> void:
	if world:
		world.show_toast("[DEV] " + text)

func _refresh_player() -> void:
	var p := _player()
	if p:
		p._apply_progress(false)

# ---------- ações ----------

func _toggle_god() -> void:
	Dev.god = not Dev.god
	_say("Invencível " + ("ligado" if Dev.god else "desligado"))

func _toggle_cd() -> void:
	Dev.no_cooldown = not Dev.no_cooldown
	var p := _player()
	if Dev.no_cooldown and p and p.kit:
		p.kit.tech_cd = 0.0
		p.kit.special_cd = 0.0
	_say("Sem recarga " + ("ligado" if Dev.no_cooldown else "desligado"))

func _cycle_damage() -> void:
	Dev.damage_level = (Dev.damage_level + 1) % Dev.DANOS.size()
	_say("Dano x%s" % str(Dev.damage()))

func _cycle_speed() -> void:
	Dev.speed_level = (Dev.speed_level + 1) % Dev.VELOCIDADES.size()
	_say("Velocidade x%s" % str(Dev.speed()))

func _heal() -> void:
	var p := _player()
	if not p:
		return
	p.downed = false
	p.revive_progress = 0.0
	p.hp = p.max_hp
	p._poison_left = 0
	if p.kit:
		p.kit.tech_cd = 0.0
		p.kit.special_cd = 0.0
	_say("Vida cheia!")

func _levels(n: int) -> void:
	var id := _character()
	if id == "":
		return
	var total := 0
	var lvl := Prog.nivel(id)
	var target := mini(Prog.MAX_LEVEL, lvl + n)
	for l in range(lvl, target):
		total += Prog.xp_para_subir(l)
	total -= int(Prog.of(id)["xp"])
	Prog.add_xp(id, max(0, total))
	var p := _player()
	if p:
		p.nivel = Prog.nivel(id)
		p.hp = p.max_hp
	_say("Agora no nível %d" % Prog.nivel(id))

func _points() -> void:
	var id := _character()
	if id == "":
		return
	var d := Prog.of(id)
	d["pontos"] = int(d["pontos"]) + 5
	Prog._save()
	Prog.changed.emit(id)
	_say("+5 pontos (abra com Tab)")

func _item() -> void:
	var id := _character()
	if id == "":
		return
	var tipo: String = Itens.ORDEM[randi() % Itens.ORDEM.size()]
	var item := Itens.make(tipo, "lendario", 6)
	var where := Itens.receive(id, item)
	_say("Ganhou %s (%s)" % [Itens.full_name(item), where])

func _go_boss() -> void:
	var p := _player()
	if not p or not is_instance_valid(world.boss):
		_say("Não tem chefe nesta fase")
		return
	var dir: Vector3 = (p.position - world.boss.position)
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.BACK
	p.position = world.boss.position + dir * (world.boss.radius + 5.0)
	_say("Teleportado pro chefe")

func _kill_all() -> void:
	if not Net.is_host():
		return
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e._dead and not e.is_boss():
			e.buried = false
			e.disguised = false
			e._apply_damage(e.hp + 1.0, Color(0.45, 1.0, 0.6))
			n += 1
	_say("%d monstros eliminados" % n)

func _win() -> void:
	if not Net.is_host():
		return
	_window.visible = false
	world._end_mission_later(true)
	_say("Fase vencida!")

func _unlock_all() -> void:
	for c in Data.chapters:
		Data.mark_completed(str(c.get("id", "")))
	_say("Todos os capítulos liberados")

func _process(_delta: float) -> void:
	if world == null:
		return
	var blocked: bool = world._story_panel.visible
	if Input.is_action_just_pressed("dev") and not blocked:
		_window.visible = not _window.visible
		if _window.visible:
			Dev.enabled = true
			_update_texts()
	if _window.visible and Input.is_action_just_pressed("pausar"):
		_window.visible = false
	if not _window.visible and _cmd.has_focus():
		_cmd.release_focus()
