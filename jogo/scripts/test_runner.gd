extends Node
const ILHA_DY := 160 # o Ato 2 cresceu o mapa da ilha pro norte: o Ato 1 desceu 160 células

## Testes automáticos sem janela. Uso:
##   godot --headless --path jogo -- --teste solo
##   godot --headless --path jogo -- --teste host     (em outro terminal: -- --teste cliente)

var _failures := 0
var _mode := "solo"
const Fichas := preload("res://scripts/ui/fichas.gd")

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--teste")
	if i >= 0 and i + 1 < args.size():
		_mode = args[i + 1]
	print("[teste] modo: ", _mode)
	match _mode:
		"solo": _run_solo()
		"host": _run_host()
		"cliente": _run_client()
		"host_acampamento": _run_camp_host()
		"cliente_acampamento": _run_camp_client()
		"foto": _run_photos()
		"arte": _run_art_report()
		"nomes": _nomes()
		"capitulos": _run_chapters()
		"fotos_codex": _run_codex_photos()
		"fotos_capitulos": _run_chapter_photos()
		"personagens": _run_characters()
		"personagens2": _run_new_characters()
		"monstros": _run_monsters()
		"ilha": _run_island()
		"fotos_ilha": _run_island_photos()
		"fotos_v9": _run_v9_photos()
		"v9": _run_v9()
		"fotos_menu": _run_menu_photos()
		"menu": _run_menu_tests()
		"fotos_v11": _run_v11_photos()
		"fotos_fx": _run_fx_photos()
		"expansao": _run_expansao()
		"poderes": _run_poderes()
		"defesas": _run_defesas()
		"ceo": _run_ceo()
		"ato1": _run_ato1()
		"ilha2": _run_ilha2()
		"zerar_ilha2": _run_zerar_ilha2()
		"host_ilha2": _run_host_ilha2()
		"cliente_ilha2": _run_client_ilha2()
		"sim_ilha2": _run_sim_ilha2()
		"fotos_ilha2": _run_ilha2_photos()
		"fotos_ato1": _run_ato1_photos()
		"foto_tamanho": _run_size_photo()
		"foto_farol": _run_farol_photo()
		"foto_mobs_ato2": _run_act2_mobs_photo()
		"foto_ato3": _run_act3_photo()
		"fotos_particulas": _run_particulas_photos()
		"lista_habilidades": _run_lista_hab()
		"sons_habilidades": _run_sons_hab()
		"musica_fade": _run_musica_fade()
		"video_mobs_ato1": _run_mobs_ato1_video()
		"fotos_atraves": _run_see_through_photos()
		"fotos_ceo": _run_ceo_photos()
		"fotos_mister": _run_mister_photos()
		"fotos_golpes": _run_golpe_photos()
		"calib_golpe": _run_golpe_calib()
		"acampamento": _run_camp()
		"fotos_acampamento": _run_camp_photos()
		"fotos_tab": _run_tab_photos()
		"fotos_dificuldade": _run_difficulty_photos()
		"fotos_v13": _run_v13_photos()
		"fotos_impacto": _run_impact_photos()
		"atualizador": _run_updater()
		"fotos_titulo": _run_title_photo()
		"fotos_poderes": _run_poderes_photos()
		"video_menu": _run_menu_video()
		"v11": _run_v11()
		"fotos_v7": _run_v7_photos()
		"fotos_v6": _run_v6_photos()
		_: _finish()

func _key_ev(k: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	return ev

func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_failures += 1
		print("  FALHA ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _world() -> Node3D:
	return get_parent().world

## Índice do capítulo pelo id (a ordem mudou quando o Ato 1 da Ilha da Fome entrou depois do tutorial).
func _ci(id: String) -> int:
	for i in Data.chapters.size():
		if Data.chapters[i].get("id", "") == id:
			return i
	return -1

func _unlock(index: int) -> void:
	if index > 0 and not Data.chapter_unlocked(index):
		Data.completed.append(Data.chapters[index - 1]["id"])

## Começa um capítulo pelo id (libera o anterior se precisar).
func _go(id: String) -> void:
	var i := _ci(id)
	_unlock(i)
	Net.start_game(i)

## O antigo capítulo 7 (praia com os monstros da Ilha da Fome) saiu do jogo, mas os testes dos monstros
## ainda usam aquele mapa: entra só durante o teste, antes do capítulo 8.
func _old_cap7() -> int:
	if _ci("cap7") < 0:
		var f := FileAccess.open("res://data/teste_cap7_antigo.json", FileAccess.READ)
		Data.chapters.insert(_ci("cap8"), JSON.parse_string(f.get_as_text()))
	_unlock(_ci("cap7"))
	return _ci("cap7")

func _finish() -> void:
	print("[teste] %s" % ("TUDO OK" if _failures == 0 else "%d falha(s)" % _failures))
	get_tree().quit(0 if _failures == 0 else 1)

# ---------- Solo ----------

func _run_solo() -> void:
	Net.start_solo()
	Net.choose_character("devorador")
	check(Net.players[1]["personagem"] == "devorador", "escolher Devorador na sala")
	Net.choose_character("ninguem")
	check(Net.players[1]["personagem"] == "devorador", "personagem que não existe não pode ser escolhido")
	Net.start_game(0)
	await frames(10)
	var w := _world()
	check(w != null and w.is_inside_tree(), "partida começou")
	var p: Node3D = w.local_player
	check(p != null, "jogador local apareceu")
	var enemies := get_tree().get_nodes_in_group("enemies")
	check(enemies.size() >= 28 and enemies.size() <= 44, "uns 36 monstros no capítulo 1 (24 de base ×1,5 do v58, com sorteio) (veio %d)" % enemies.size())
	check(get_tree().get_nodes_in_group("players").size() == 1, "1 jogador")
	check(w._story_panel.visible, "história do capítulo aparece")

	# --- Devorador ---
	var kit = p.kit

	# --- Comidas e vida ---
	var Pickup = load("res://scripts/pickup.gd")
	var counts := {}
	for n in 400:
		var f: String = Pickup.random_food()
		counts[f] = counts.get(f, 0) + 1
	check(counts.size() == 3 and counts["maca"] > counts["hamburguer"] and counts["hamburguer"] > counts["pizza"], "sorteio: maçã comum, pizza rara %s" % counts)
	p.hp = 10.0
	p.eat_food(3)
	check(kit.charges == 3 and is_equal_approx(p.hp, 16.0), "pizza vale 3: +3 cargas e +6 de vida")
	p.eat_food(2)
	check(kit.charges == 5 and is_equal_approx(p.hp, 20.0), "hambúrguer vale 2 e a vida não passa do máximo")
	p.eat_food(1)
	check(kit.charges == 6, "maçã vale 1")
	# vida máxima com fração (0,8 por nível) não pode aparecer como "33/32"
	var old_lvl: Dictionary = Prog.of("devorador").duplicate()
	Prog.of("devorador")["nivel"] = 8
	p._apply_progress(false)
	check(not is_equal_approx(p.max_hp, roundf(p.max_hp)), "vida máxima com fração para o teste (%.2f)" % p.max_hp)
	p.heal(999.0)
	p.eat_food(3)
	w._update_hud(0.0)
	var shown: String = w._hp_text.text
	var nums := shown.replace("Vida ", "").split("/")
	check(p.hp <= p.max_hp and nums.size() == 2 and int(nums[0]) == int(nums[1]), "comer com vida cheia não passa do máximo (%s)" % shown)
	Prog.of("devorador")["nivel"] = old_lvl.get("nivel", 1)
	p._apply_progress(false)
	kit.charges = 0
	var pick_kinds := []
	for node in w.get_node("Entities").get_children():
		if node.get("kind") != null and node.has_method("_build_cross"):
			pick_kinds.append(node.kind)
	check(pick_kinds.has("vida") and pick_kinds.filter(func(k): return k in ["maca", "hamburguer", "pizza"]).size() == 3, "mapa tem vida e 3 comidas sorteadas %s" % [pick_kinds])
	for n in 6:
		p.eat_food()
	await frames(1)
	check(is_equal_approx(p.visual_scale, 1.3), "tamanho 1,30× com 6 cargas")
	check(is_equal_approx(kit.damage_mult(), 1.3), "+30% de dano com 6 cargas")
	for n in 8:
		p.eat_food()
	await frames(1)
	check(kit.charges == 14, "cargas sem limite (veio %d)" % kit.charges)
	check(is_equal_approx(p.visual_scale, 1.5) and is_equal_approx(kit.damage_mult(), 1.7), "com 14 cargas: tamanho para em 1,5×, dano continua subindo (+70%%)")
	kit.charges = 6
	var start: Vector3 = p.position
	p.aim_dir = Vector3(1, 0, 0)
	kit.use_technique()
	check(kit.charges == 4 and kit.tech_cd > 0, "Barrigada gasta 2 cargas e entra em recarga")
	await frames(20)
	check(p.position.distance_to(start) > 1.5, "Barrigada avança (%.1f m)" % p.position.distance_to(start))
	kit.charges = 1
	kit.tech_cd = 0
	kit.use_technique()
	check(kit.charges == 1, "Barrigada com 1 carga falha sem gastar")
	kit.use_special()
	check(kit._giant_time == 0, "Rodízio sem 6 cargas falha")
	kit.charges = 8
	kit.use_special()
	await frames(3)
	check(kit._giant_time > 0 and kit.charges == 2 and p.visual_scale > 1.8, "Rodízio gasta 6 cargas e vira gigante (%.2f×)" % p.visual_scale)
	p.eat_food()
	check(kit.charges == 2, "durante o Rodízio comida não dá carga")
	# Barrigada no chão: monstro perto leva dano, fica tonto e a câmera treme
	var near_e: Node3D = null
	for e in enemies:
		if is_instance_valid(e) and e.kind == "zumbi":
			near_e = e
			break
	near_e.position = p.position + Vector3(2, 0, 0)
	near_e.hp = 200.0
	var stomp_hp: float = near_e.hp
	kit._stomp()
	check(near_e.hp < stomp_hp - 10.0 and near_e._stun > 0, "barrigada no chão: dano forte e monstro tonto")
	check(w._shake > 0, "câmera treme na barrigada")
	await get_tree().create_timer(0.2).timeout
	check(p._flop_time > 0 or p.visual.rotation.x < -0.2, "Devorador cai de barriga (animação)")
	near_e.hp = near_e.max_hp
	near_e._stun = 0.0

	# --- Ataque em monstro ---
	var zombie: Node3D = null
	for e in enemies:
		if e.kind == "zumbi":
			zombie = e
			break
	# Mira travada: cursor perto do monstro → alvo é ele e o corpo vira pra ele
	zombie.position = p.position + Vector3(3, 0, 0)
	p._update_aim(zombie.position + Vector3(0.6, 0, 0.6))
	check(p.target_enemy == zombie and p.aim_dir.dot(Vector3.RIGHT) > 0.99, "mira trava no monstro perto do cursor")
	p.face_aim_now()
	check(absf(angle_difference(p.rotation.y, atan2(-1.0, 0.0))) < 0.01, "ataque vira o corpo na hora pro alvo")
	p._update_aim(p.position + Vector3(-3, 0, 0))
	check(p.target_enemy != zombie, "mira solta quando o cursor vai pro outro lado")
	var hp_before: float = zombie.hp
	p.hit_enemy(zombie, 5.0, Vector3.RIGHT, 1.0)
	check(zombie.hp == hp_before - 5.0, "golpe tira vida do monstro")
	p.hit_enemy(zombie, 100.0, Vector3.RIGHT, 1.0)
	await frames(2)
	check(not is_instance_valid(zombie), "monstro morre e some")

	# --- Dano, cair e derrota no solo ---
	var full_hp: float = p.hp
	p.take_damage(5.0, p.position + Vector3.FORWARD)
	check(p.hp == full_hp - 5.0, "jogador recebe dano (vida %s)" % p.hp)
	kit.on_down()
	p._invuln = 0
	p.take_damage(50.0, p.position)
	check(p.downed, "jogador cai com vida zero")
	await frames(60)
	check(w._ended, "sozinho e caído: missão falha")

	# --- Palito (nova partida) ---
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("palito")
	Net.start_game(0)
	await frames(10)
	w = _world()
	p = w.local_player
	kit = p.kit
	check(p.character_id == "palito", "jogando de Palito")
	kit.use_special()
	check(kit.special_cd == 0, "Manicure sem garras falha")
	p.take_damage(2.0, p.position + Vector3.FORWARD)
	await frames(1)
	check(p.claws and kit.flat_bonus() == 3.0, "apanhar abre as garras (+3 de dano)")
	check(kit.hit_flags().get("sangrar", false), "garras aplicam sangramento")
	kit.use_technique()
	check(p.invisible, "De Perfil deixa invisível")
	var archer: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.kind == "arqueiro":
			archer = e
	archer.position = p.position + Vector3(3, 0, 0)
	await frames(5)
	check(archer._target == null, "monstro não mira o Palito invisível")
	p.attack()
	check(not p.invisible, "atacar revela")
	# Esquiva dupla e mais rápida
	check(is_equal_approx(kit.speed_mult(), 1.2), "Palito anda 20% mais rápido")
	p.rolls_left = 2
	p.roll_cd = 0
	p._roll_time = 0
	p.start_roll(Vector3.RIGHT)
	check(p.rolling and p.rolls_left == 1, "1ª esquiva")
	p._roll_time = 0
	p.rolling = false
	p.start_roll(Vector3.LEFT)
	check(p.rolling and p.rolls_left == 0, "2ª esquiva seguida (esquiva dupla)")
	p._roll_time = 0
	p.rolling = false
	p.start_roll(Vector3.LEFT)
	check(p.rolls_left == 0 and not p.rolling, "3ª esquiva espera recarregar")
	await get_tree().create_timer(2.8).timeout
	check(p.rolls_left == 2, "esquivas recarregam (%d)" % p.rolls_left)
	# Sangramento
	var hp_a: float = archer.hp
	p.hit_enemy(archer, 1.0, Vector3.RIGHT, 0.0, {"sangrar": true})
	await frames(200)
	check(archer.hp <= hp_a - 3.0 or not is_instance_valid(archer), "sangramento tira vida com o tempo")

	# --- Estatísticas ---
	check(Stats.value("palito", "tempo") > 1.0, "estatística: conta o tempo jogado (%.1f s)" % Stats.value("palito", "tempo"))
	check(Stats.value("palito", "dano_causado") > 0.0 and Stats.value("palito", "maior_golpe") > 0.0, "estatística: conta o dano causado")
	var ab0 := Stats.value("palito", "abates")
	var z_st: Node = w.spawn_enemy("zumbi", p.position + Vector3(1.5, 0, 0), 1.0)
	await frames(2)
	z_st._last_attacker = p.peer_id
	z_st.hp = 0.1
	z_st.take_hit(5.0, Vector3.RIGHT, 0.0, p.peer_id, {})
	await frames(3)
	check(Stats.value("palito", "abates") >= ab0 + 1 and Stats.favorite_kill("palito")[0] != "", "estatística: monstro derrotado conta pra quem matou")
	check(Stats.format("tempo", 3725) == "1h 02min" and Stats.format("tempo", 75) == "1min" and Stats.format("tempo", 30) == "0min", "estatística: formato do tempo")
	# --- Níveis e melhorias ---
	Prog._data.erase("palito")
	p._apply_progress(true)
	check(p.nivel == 1 and p.max_hp == 14.0, "Palito começa no nível 1 com 14 de vida (é o mais magro)")
	p.hp = 5.0
	p.gain_xp(100)
	var d: Dictionary = Prog.of("palito")
	check(p.nivel == 2 and d["xp"] == 50 and d["pontos"] == 1, "100 XP: nível 2, sobra 50, 1 ponto (%s)" % d)
	var total_xp := 0
	for n in range(1, Prog.MAX_LEVEL):
		total_xp += Prog.xp_para_subir(n)
	check(Prog.xp_para_subir(1) == 50 and Prog.xp_para_subir(29) == 3522 and total_xp > 40000, "subir de nível ficou mais puxado (total até o 30: %d XP)" % total_xp)
	check(p.hp == p.max_hp, "subir de nível cura tudo")
	check(is_equal_approx(p.max_hp, 14.6), "nível 2: a vida máxima cresce sozinha (%.1f)" % p.max_hp)
	check(Prog.upgrade("palito", "vida") and is_equal_approx(p.max_hp, 17.6) and is_equal_approx(p.hp, 17.6), "melhoria de Vida: +3 (%.1f)" % p.max_hp)
	check(not Prog.upgrade("palito", "forca"), "sem pontos não melhora")
	Prog.of("palito")["pontos"] = 2
	Prog.upgrade("palito", "forca")
	Prog.upgrade("palito", "protecao")
	check(is_equal_approx(Prog.damage_mult("palito"), 1.08 * 1.015), "Força: +8% de dano (e +1,5% do nível 2)")
	p._invuln = 0
	var hp_prot: float = p.hp
	p.take_damage(10.0, p.position + Vector3.FORWARD)
	check(is_equal_approx(hp_prot - p.hp, 9.4), "Proteção: 10 de dano vira 9,4")
	Prog.reset_points("palito")
	check(Prog.of("palito")["pontos"] == 3 and is_equal_approx(p.max_hp, 14.6), "redistribuir devolve os pontos")
	Prog.of("palito")["pontos"] = 0
	var xp_before: int = Prog.of("palito")["xp"] + 1000 * Prog.nivel("palito")
	var victim: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.kind == "zumbi":
			victim = e
			break
	p.hit_enemy(victim, 60.0, Vector3.RIGHT, 0.0)
	await frames(3)
	check(Prog.of("palito")["xp"] + 1000 * Prog.nivel("palito") > xp_before, "matar monstro dá XP")
	check(w.melhorias_panel != null and not w.melhorias_open(), "painel de melhorias existe e começa fechado")
	p.hp = p.max_hp

	# --- Ataques do chefe ---
	var boss: Node3D = w.boss
	check(boss != null, "chefe existe")
	var shots_before: int = w.entities.get_children().filter(func(n): return String(n.name).begins_with("R")).size()
	boss._volley(0.0)
	await frames(2)
	var shots_after: int = w.entities.get_children().filter(func(n): return String(n.name).begins_with("R")).size()
	check(shots_after - shots_before == 10, "rajada de ossos: 10 projéteis (%d)" % (shots_after - shots_before))
	# Investida: põe o Palito na frente do chefe e solta
	p._invuln = 0
	p.position = boss.position + Vector3(0, 0, 3.0)
	boss._dash_dir = Vector3(0, 0, 1)
	boss.attack_name = "investida"
	boss._attack()
	check(boss.charging, "investida começa")
	var hp_charge: float = p.hp
	await frames(70)
	check(p.hp < hp_charge, "investida machuca quem está no caminho (%.1f → %.1f)" % [hp_charge, p.hp])
	check(not boss.charging and boss._stun > 0, "depois da investida o chefe fica tonto")
	p.position = boss.position + Vector3(0, 0, 12.0)
	p.hit_enemy(boss, 60.0, Vector3.RIGHT, 0.0)
	p.hit_enemy(boss, 60.0, Vector3.RIGHT, 0.0)
	await frames(3)
	check(boss.enraged, "chefe fica furioso com metade da vida")
	check(get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "zumbi").size() >= 2, "chefe invoca zumbis ao perder vida")
	check(get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "arqueiro").size() >= 1, "na 2ª invocação vem um arqueiro")
	for k in 3:
		if is_instance_valid(boss):
			p.hit_enemy(boss, 60.0, Vector3.RIGHT, 0.0)
	await get_tree().create_timer(2.0).timeout
	check(w._ended and w._end_panel.visible, "derrotar o chefe vence a missão")
	check("cap1" in Data.completed, "progresso salvo")
	_finish()

# ---------- Rede: anfitrião e cliente ----------

## Rede no acampamento: o anfitrião já está lá; o amigo entra no meio, troca de herói e os dois vão pra missão.
func _run_camp_host() -> void:
	Data.player_name = "Anfitrião"
	check(Net.host_game() == OK, "sala criada")
	Net.choose_character("tatame")
	Net.go_to_camp()
	await frames(10)
	check(_world() != null and _world().hub, "anfitrião no acampamento")
	var waited := 0
	while waited < 1500:
		await frames(1)
		waited += 1
		var w := _world()
		if Net.players.size() == 2 and w and w.hub and get_tree().get_nodes_in_group("players").size() == 2:
			var cid: int = Net.players.keys().filter(func(id): return id != 1)[0]
			var node: Node = w.entities.get_node_or_null("P%d" % cid)
			if node and node.character_id == "eclipse":
				break
	check(Net.players.size() == 2, "amigo entrou com a gente no acampamento")
	check(get_tree().get_nodes_in_group("players").size() == 2, "os dois aparecem no acampamento")
	var cid2: int = Net.players.keys().filter(func(id): return id != 1)[0]
	var nd: Node = _world().entities.get_node_or_null("P%d" % cid2)
	check(nd != null and nd.character_id == "eclipse", "troca de herói do amigo chegou (Eclipse)")
	await frames(30)
	Net.start_game(0)
	waited = 0
	while (_world() == null or _world().hub or get_tree().get_nodes_in_group("players").size() < 2) and waited < 600:
		await frames(1)
		waited += 1
	check(not _world().hub and get_tree().get_nodes_in_group("players").size() == 2, "do acampamento os dois vão pra missão")
	waited = 0
	while Net.players.size() == 2 and waited < 600:
		await frames(1)
		waited += 1
	_finish()

func _run_camp_client() -> void:
	Data.player_name = "Amigo"
	await frames(60)
	check(Net.join_game("127.0.0.1") == OK, "conectando")
	var waited := 0
	while (_world() == null or not _world().hub) and waited < 900:
		await frames(1)
		waited += 1
	check(_world() != null and _world().hub and Net.in_camp, "amigo caiu direto no acampamento")
	await frames(20)
	Net.choose_character("eclipse")
	waited = 0
	while waited < 900:
		await frames(1)
		waited += 1
		var w := _world()
		if w and w.hub and is_instance_valid(w.local_player) and w.local_player.character_id == "eclipse":
			break
	check(is_instance_valid(_world().local_player) and _world().local_player.character_id == "eclipse", "amigo trocou de herói no acampamento")
	waited = 0
	while (_world() == null or _world().hub) and waited < 900:
		await frames(1)
		waited += 1
	check(_world() != null and not _world().hub and _world().chapter.get("id", "") == "cap1", "amigo foi junto pra missão")
	await frames(30)
	Net.leave()
	_finish()

func _run_host() -> void:
	Data.player_name = "Anfitrião"
	check(Net.host_game() == OK, "sala criada")
	var waited := 0
	while Net.players.size() < 2 and waited < 600:
		await frames(1)
		waited += 1
	check(Net.players.size() == 2, "cliente entrou na sala")
	await frames(10)
	var client_id: int = Net.players.keys().filter(func(id): return id != 1)[0]
	check(Net.players[client_id]["personagem"] == "palito", "cliente escolheu Palito")
	Net.start_game(0)
	waited = 0
	while _world() == null or get_tree().get_nodes_in_group("players").size() < 2:
		await frames(1)
		waited += 1
		if waited > 600:
			break
	check(get_tree().get_nodes_in_group("players").size() == 2, "dois jogadores na partida")
	var count := get_tree().get_nodes_in_group("enemies").size()
	check(is_equal_approx(_world().mult_jogadores(), 1.5), "2 jogadores: ×1,5 monstros (%.2f)" % _world().mult_jogadores())
	check(count >= 46 and count <= 62, "mais monstros com 2 jogadores: uns 54 no capítulo 1 (×1,5 do v58 × 1,5 por jogador) (veio %d)" % count)
	# Espera o cliente atacar e verificar.
	waited = 0
	while Net.players.size() == 2 and waited < 900:
		await frames(1)
		waited += 1
	# O cliente bate num monstro e depois mata ele: tem que ter 1 a menos.
	check(get_tree().get_nodes_in_group("enemies").size() == count - 1, "golpes do cliente chegaram ao anfitrião (monstro morto)")
	_finish()

func _run_client() -> void:
	Data.player_name = "Cliente"
	check(Net.join_game("127.0.0.1") == OK, "conectando")
	var waited := 0
	while not Net.players.has(Net.my_id()) and waited < 600:
		await frames(1)
		waited += 1
	check(Net.players.has(Net.my_id()), "registrado na sala")
	Net.choose_character("palito")
	waited = 0
	while (_world() == null or get_tree().get_nodes_in_group("enemies").size() < 24) and waited < 900:
		await frames(1)
		waited += 1
	var w := _world()
	check(w != null, "partida começou no cliente")
	await frames(20)
	check(get_tree().get_nodes_in_group("players").size() == 2, "cliente vê os 2 jogadores")
	var ne := get_tree().get_nodes_in_group("enemies").size()
	check(ne >= 46 and ne <= 62, "cliente vê os monstros (mais com 2 jogadores: %d)" % ne)
	var p: Node3D = w.local_player
	check(p != null and p.is_multiplayer_authority() and p.character_id == "palito", "cliente controla o próprio Palito")
	var enemy: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.kind == "zumbi":
			enemy = e
			break
	var before: float = enemy.hp
	p.hit_enemy(enemy, 3.0, Vector3.RIGHT, 0.0)
	waited = 0
	while enemy.hp >= before and waited < 120:
		await frames(1)
		waited += 1
	check(enemy.hp < before, "vida do monstro atualizada no cliente depois do golpe")
	var xp_before: int = Prog.of("palito")["xp"]
	p.hit_enemy(enemy, 60.0, Vector3.RIGHT, 0.0)
	waited = 0
	while Prog.of("palito")["xp"] == xp_before and waited < 120:
		await frames(1)
		waited += 1
	check(Prog.of("palito")["xp"] > xp_before, "cliente ganha XP quando o monstro morre no anfitrião")
	var start: Vector3 = p.position
	p.position += Vector3(1, 0, 0)
	await frames(30)
	_finish()

# ---------- Capturas de tela (precisa de janela) ----------

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("[teste] foto: ", path)

func _run_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	get_parent().show_title()
	await frames(10)
	await _shot(dir + "/1_titulo.png")
	Net.start_solo()
	get_parent().show_lobby()
	await frames(5)
	get_parent()._describe("devorador")
	await frames(5)
	await _shot(dir + "/2_sala.png")
	Net.start_game(0)
	await frames(30)
	await _shot(dir + "/3_historia.png")
	var w := _world()
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	for n in 4:
		p.eat_food()
	p.position = Vector3(31, 0, 11)
	await frames(90)
	p.attack()
	await frames(4)
	await _shot(dir + "/4_jogo.png")
	_finish()

# ---------- Conferência da arte (para o Codex) ----------

const ModelSlot := preload("res://scripts/model_slot.gd")

func _run_art_report() -> void:
	print("\n== Personagens (assets/personagens/<id>/<id>.glb) ==")
	for id in ["devorador", "palito"]:
		_report_model("personagens", id, ["parado", "andar", "atacar", "rolar", "dano", "caido", "tecnica", "especial"])
	print("\n== Monstros (assets/monstros/<tipo>/<tipo>.glb) ==")
	for id in ["zumbi", "arqueiro", "chefe"]:
		_report_model("monstros", id, ["parado", "andar", "preparar", "atacar", "dano"])
	print("\n== Itens (assets/itens/<tipo>/<tipo>.glb) ==")
	for id in ["maca", "hamburguer", "pizza", "vida", "flecha"]:
		_report_model("itens", id, [])
	print("\n== Efeitos (assets/efeitos/<nome>.tscn) ==")
	for fx in get_parent().WorldScript.FX_FALLBACK.keys():
		var path := "res://assets/efeitos/%s.tscn" % fx
		if not ResourceLoader.exists(path):
			print("  -  %s (falta; usando provisório)" % fx)
			continue
		var node = (load(path) as PackedScene).instantiate()
		var props := []
		for prop in ["raio", "cor", "duracao"]:
			if prop in node:
				props.append(prop)
		check(node is Node3D, "%s carrega (recebe: %s)" % [fx, ", ".join(props) if props else "nada"])
		node.free()
	print("\n== Mapa e interface ==")
	for path in ["res://assets/mapa/pedra.gdshader","res://assets/mapa/ruinas.gd","res://assets/ui/elenco.png","res://assets/ui/portal.png","res://assets/ui/Bungee.ttf"]:
		check(ResourceLoader.exists(path), path)
	_finish()

func _report_model(folder: String, id: String, wanted: Array) -> void:
	var path := ModelSlot.find_path(folder, id)
	if path.is_empty():
		print("  -  %s (falta; usando forma provisória)" % id)
		return
	var slot := ModelSlot.new()
	add_child(slot)
	var ok: bool = slot.load_for(folder, id)
	check(ok, "%s carrega (%s)" % [id, path])
	if ok:
		var aabb := _model_aabb(slot.model)
		print("       tamanho: %.2f × %.2f × %.2f m (largura × altura × profundidade), base em y=%.2f" % [aabb.size.x, aabb.size.y, aabb.size.z, aabb.position.y])
		var missing := wanted.filter(func(st): return not slot.has_state(st))
		if slot.anim == null and not wanted.is_empty():
			print("       sem AnimationPlayer")
		elif not missing.is_empty():
			print("       animações faltando: ", ", ".join(missing))
		elif not wanted.is_empty():
			print("       todas as animações encontradas")
	slot.queue_free()

func _model_aabb(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node in root.find_children("*", "VisualInstance3D", true, false):
		var vi := node as VisualInstance3D
		var local := vi.global_transform * vi.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box

# ---------- Capturas para o guia do Codex ----------

func _run_codex_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	var main := get_parent()
	main.show_title()
	await frames(10)
	await _shot(dir + "/01_menu_titulo.png")
	Net.start_solo()
	main.show_lobby()
	await frames(5)
	main._describe("palito")
	await frames(5)
	await _shot(dir + "/02_sala_personagens.png")
	Net.start_game(0)
	await frames(30)
	await _shot(dir + "/03_historia_capitulo.png")
	var w := _world()
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	await frames(20)
	await _shot(dir + "/04_sala_inicial.png")
	var shown := []
	var ix := -3.0
	for kind in ["maca", "hamburguer", "pizza", "vida"]:
		var item := preload("res://scripts/pickup.gd").new()
		item.setup(w, {"tipo": kind, "p": p.position + Vector3(ix, 0, 2.5)})
		item.set_physics_process(false)
		item._visual.position.y = 0.55
		item._visual.rotation.y = 0.5 if kind != "vida" else 0.0
		add_child(item)
		shown.append(item)
		ix += 2.0
	await frames(10)
	await _shot(dir + "/11_itens_comidas_e_vida.png")
	for item in shown:
		item.queue_free()

	# Devorador com cargas perto dos zumbis
	for n in 4:
		p.eat_food()
	p.position = Vector3(31, 0, 11)
	await frames(80)
	p.attack()
	await frames(4)
	await _shot(dir + "/05_devorador_combate.png")

	# Rodízio Infinito (gigante + tremor)
	p.kit.charges = 6
	p.kit.use_special()
	await frames(50)
	await _shot(dir + "/06_devorador_rodizio_gigante.png")
	p.kit.on_down()
	p.hp = p.max_hp

	# Palito: garras e invisibilidade (troca o kit do jogador local só para a foto)
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("palito")
	Net.start_game(0)
	await frames(30)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	p.position = Vector3(40, 0, 34)
	await frames(60)
	p.take_damage(2.0, p.position + Vector3.FORWARD)
	await frames(10)
	p.attack()
	await frames(3)
	await _shot(dir + "/07_palito_garras.png")
	p.kit.use_technique()
	await frames(15)
	await _shot(dir + "/08_palito_de_perfil_invisivel.png")
	p.kit._reveal()

	# Chefe com o aviso do golpe em área
	p.position = Vector3(70, 0, 30)
	await frames(60)
	var boss: Node3D = w.boss
	w.fx_named("chefe_aviso", boss.position, 3.6, Color(1, 0.15, 0.1, 0.55), 1.0)
	await frames(30)
	await _shot(dir + "/09_chefe_guardiao_aviso.png")
	# Investida avisada no chão + fúria
	await frames(40)
	boss.hp = boss.max_hp * 0.45
	boss.enraged = true
	var to_p: Vector3 = (p.position - boss.position)
	to_p.y = 0
	boss._fx_dash_line(to_p.normalized(), 13.0, 2.0, 1.2)
	await frames(25)
	await _shot(dir + "/12_chefe_furioso_investida.png")
	# Painel de melhorias aberto
	Prog.of("palito")["pontos"] = 2
	Prog.of("palito")["nivel"] = 4
	Prog.of("palito")["xp"] = 55
	Prog.upgrade("palito", "forca")
	w.melhorias_panel._window.visible = true
	await frames(10)
	await _shot(dir + "/13_painel_melhorias.png")
	w.melhorias_panel._window.visible = false

	# Escala: todos lado a lado no salão do chefe, câmera mais perto
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p.position = Vector3(84, 0, 22)
	p.visible = false
	await frames(5)
	var base := Vector3(68, 0, 36)
	var line := [
		["player", "devorador"], ["player", "palito"], ["enemy", "zumbi"], ["enemy", "arqueiro"], ["enemy", "chefe"],
	]
	var x := 0.0
	for item in line:
		var node: Node3D
		if item[0] == "player":
			node = preload("res://scripts/player.gd").new()
			node.setup(w, {"id": 900 + int(x), "c": item[1], "n": Data.character(item[1])["nome"], "p": base + Vector3(x, 0, 0)})
		else:
			node = preload("res://scripts/enemy.gd").new()
			node.setup(w, {"tipo": item[1], "p": base + Vector3(x, 0, 0)})
			node.set_physics_process(false)
		add_child(node)
		node.rotation.y = PI # de frente para a câmera
		x += 3.0 if item[1] != "arqueiro" else 4.0
	# régua de 1 m em 1 m
	for i in 5:
		var tick := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.1, 1.0, 0.1)
		tick.mesh = m
		tick.position = base + Vector3(-2.0, 0.5 + i, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1, 1, 1) if i % 2 == 0 else Color(0.9, 0.3, 0.2)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material = mat
		add_child(tick)
	w.local_player = null
	w.camera.position = base + Vector3(6.5, 4.5, 11)
	w.camera.look_at(base + Vector3(6.5, 1.6, 0))
	w.hud.visible = false
	await frames(10)
	await _shot(dir + "/10_escala_personagens_monstros.png")
	_finish()

# Verifica o texto projetado durante deslocamento real, escala e queda.
func _nomes() -> void:
	Net.start_solo()
	Net.choose_character("devorador")
	Net.start_game(0)
	await frames(10)
	var w = _world()
	w._story_panel.visible=false
	w.input_blocked=false
	var p = w.local_player
	var tag: Label=p._name_label
	var start: Vector3=p.position
	var worst:=0.0
	var moved:=false
	Input.action_press("mover_direita")
	var initial:=tag.position
	for i in 38:
		await get_tree().process_frame
		var pixel:=tag.get_screen_transform().origin
		worst=maxf(worst,pixel.distance_to(pixel.round()))
		moved=moved or tag.position.distance_to(initial)>1
	Input.action_release("mover_direita")
	check(p.position.distance_to(start)>0.1 and moved, "nome acompanhou o movimento")
	check(worst<0.005, "desvio máximo da grade de pixels %.5f" % worst)
	check(tag.visible and tag.text.ends_with(p.display_name), "nome visível (%s)" % tag.text)
	p.downed=true
	await frames(3)
	check(tag.text.contains("CAÍDO"),"indicador de recuperação")
	_finish()

# ---------- Capítulos 2 e 3 ----------

func _count(kind: String) -> int:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == kind).size()

func _shots(w: Node3D, kind := "") -> int:
	return w.entities.get_children().filter(func(n): return String(n.name).begins_with("R") and (kind == "" or n.kind == kind)).size()

func _run_chapters() -> void:
	check(Data.chapters.size() >= 3, "3 capítulos no capitulos.json")
	check(not Data.chapter_unlocked(1), "capítulo 2 começa trancado")
	Net.start_solo()
	Net.start_game(1)
	await frames(5)
	check(_world() == null, "não dá pra começar capítulo trancado")
	Data.completed = ["cap1"]
	check(Data.chapter_unlocked(1) and not Data.chapter_unlocked(2), "vencer o 1 libera o 2 (e só ele)")
	Net.start_solo()
	check(Net.chapter_index == 1, "sala já abre no capítulo mais avançado liberado")
	Net.choose_character("devorador")
	_go("cap2")
	await frames(10)
	var w := _world()
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	check(w.boss != null and w.boss.kind == "matriarca", "chefe do capítulo 2 é A Matriarca")
	check(_count("aranha") == 17 and _count("ninho") == 4 and _count("bruto") == 3, "monstros do capítulo 2 (aranhas %d, ninhos %d, brutos %d)" % [_count("aranha"), _count("ninho"), _count("bruto")])
	var env: Environment = w.find_children("*", "WorldEnvironment", false, false)[0].environment
	check(env.fog_light_color.is_equal_approx(Color("06231d")), "ambiente do capítulo 2 (neblina esverdeada)")
	check(is_equal_approx(w.boss.max_hp, 260.0 * 1.25), "dificuldade 1,25 aumenta a vida (%.0f)" % w.boss.max_hp)

	# Ninho cria aranhas quando alguém chega perto
	var nest: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.kind == "ninho":
			nest = e
			break
	var spiders := _count("aranha")
	p.position = nest.position + Vector3(4, 0, 0)
	await frames(10)
	check(_count("aranha") > spiders, "ninho cria aranha com jogador perto")
	check(nest.position.distance_to(nest.position) == 0 and nest._children.size() >= 1, "ninho acompanha as crias")
	p.hit_enemy(nest, 60.0, Vector3.RIGHT, 0.0)
	await frames(3)
	check(not is_instance_valid(nest), "ninho pode ser destruído")

	# Matriarca: salto
	var boss: Node3D = w.boss
	p.position = boss.position + Vector3(0, 0, 6)
	p._invuln = 0
	boss._target = p
	boss._begin_leap_windup(1.0)
	check(boss.attack_name == "salto", "Matriarca prepara o salto")
	var hp0: float = p.hp
	boss._attack()
	await frames(60)
	check(boss.position.distance_to(Vector3(p.position.x, 0, p.position.z)) < 1.5 or p.hp < hp0, "Matriarca pousa onde o jogador estava")
	check(p.hp < hp0, "pouso machuca (%.1f → %.1f)" % [hp0, p.hp])
	check(absf(boss.position.y) < 0.01 and not boss.charging, "volta pro chão depois do salto")
	# Teia
	p._invuln = 0
	boss.position = w._cell_center(w._first_cell("B"))
	p.position = boss.position + Vector3(-5, 0, 0)
	var webs := _shots(w, "teia")
	boss._target = p
	boss._web()
	await frames(2)
	check(_shots(w, "teia") - webs == 5, "teia solta 5 bolas em leque")
	await frames(40)
	check(p._slow_time > 0, "teia deixa o jogador lento")

	# ---------- Capítulo 3 ----------
	Data.completed = ["cap1", "cap2"]
	Net.return_to_lobby()
	await frames(2)
	_go("cap3")
	await frames(10)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	boss = w.boss
	check(boss != null and boss.kind == "coroado", "chefe do capítulo 3 é O Coroado das Cinzas")
	check(get_tree().get_nodes_in_group("enemies").size() == 38, "38 monstros no capítulo 3 (veio %d)" % get_tree().get_nodes_in_group("enemies").size())
	# Testes de ataque isolados: os outros monstros param e ninguém mira o jogador
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != boss:
			e.set_physics_process(false)
	p.invisible = true
	# Chuva de fogo: cai onde o jogador está
	p.position = boss.position + Vector3(-6, 0, 0)
	p._invuln = 0
	hp0 = p.hp
	boss._fire_rain()
	check(boss._fires.size() == 3, "chuva de fogo: 1 no jogador + 2 perto")
	var spot: Vector3 = boss._fires[0][0]
	await get_tree().create_timer(0.9).timeout
	# outros monstros podem ter batido/empurrado: segura o jogador no alvo do fogo
	p.position = spot
	p._invuln = 0
	hp0 = p.hp
	await get_tree().create_timer(0.5).timeout
	check(boss._fires.is_empty() and p.hp < hp0, "fogo explode e machuca quem ficou parado")
	# Espiral
	var before := _shots(w)
	boss._spiral_waves = 3
	await get_tree().create_timer(0.15).timeout
	check(_shots(w) > before, "espiral começa a soltar ossos")
	await get_tree().create_timer(1.0).timeout
	check(boss._spiral_waves == 0, "espiral solta as 3 levas")
	# Teleporte
	var old_pos: Vector3 = boss.position
	boss._target = p
	boss._teleport()
	var cell := Vector2i(floori(boss.position.x / w.CELL), floori(boss.position.z / w.CELL))
	check(boss.position != old_pos and w._cell_at(cell.x, cell.y) != "#", "teleporte vai pra um lugar livre")
	# Fúria e invocações
	p.position = boss.position + Vector3(0, 0, 14)
	var archers := _count("arqueiro")
	boss._apply_damage(boss.max_hp * 0.6, Color.WHITE)
	await frames(3)
	check(boss.enraged, "Coroado fica furioso")
	check(_count("arqueiro") > archers, "Coroado invoca reforços")
	boss._apply_damage(boss.max_hp, Color.WHITE)
	await get_tree().create_timer(2.0).timeout
	check(w._ended and "cap3" in Data.completed, "vencer o Coroado conclui o capítulo 3")
	check(Data.chapter_unlocked(_ci("cap4")), "vencer o 3 libera o 4")

	# ---------- Capítulo 4 ----------
	Net.return_to_lobby()
	await frames(2)
	_go("cap4")
	await frames(10)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	boss = w.boss
	check(boss != null and boss.kind == "gigante", "chefe do capítulo 4 é O Gigante do Gelo")
	check(_count("fantasma") == 17 and _count("golem") == 5, "fantasmas e golens no capítulo 4")
	check(_chests(w) == 4, "4 baús no capítulo 4")
	check(is_equal_approx(w.enemy_damage_scale(), 1.48), "capítulo 4 bate 48%% mais forte")
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != boss:
			e.set_physics_process(false)
	boss.set_physics_process(false)
	p.invisible = true
	# Fantasma pisca pro lado do jogador
	var ghost: Node3D = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "fantasma")[0]
	p.position = ghost.position + Vector3(0, 0, 0)
	var gcell: Vector2i = Vector2i(floori(ghost.position.x / w.CELL), floori(ghost.position.z / w.CELL))
	p.position = w._cell_center(gcell)
	ghost.position = p.position + Vector3(0.1, 0, 0.1)
	ghost._target = p
	var moved := false
	for i in 20:
		var gp: Vector3 = ghost.position
		ghost._blink()
		if ghost.position != gp:
			moved = true
			break
	check(moved and ghost.position.distance_to(p.position) < 2.5, "fantasma pisca do lado do alvo")
	# Gigante: estacas, nevasca e pedras de gelo
	p.position = boss.position + Vector3(-6, 0, 0)
	p._invuln = 0
	boss._target = p
	boss._begin_spikes()
	check(boss.attack_name == "estacas" and boss._spike_dirs.size() == 1, "Gigante avisa as estacas (1 linha por jogador)")
	hp0 = p.hp
	boss._spikes()
	await frames(2)
	check(p.hp < hp0, "estacas machucam quem ficou na linha")
	p._invuln = 0
	p._slow_time = 0
	hp0 = p.hp
	boss._blizzard()
	await frames(2)
	check(p.hp < hp0 and p._slow_time > 0, "nevasca machuca e deixa lento")
	var shots0 := _shots(w)
	boss._throw_ice()
	check(_shots(w) == shots0 + 3, "Gigante joga 3 pedras de gelo")
	boss.enraged = true
	boss._begin_spikes()
	check(boss._spike_dirs.size() == 3, "na fúria, as estacas saem em leque")
	boss._spike_dirs.clear()
	boss.state = boss.State.IDLE
	boss._apply_damage(boss.hp + 1.0, Color.WHITE)
	await get_tree().create_timer(2.0).timeout
	check("cap4" in Data.completed, "vencer o Gigante conclui o capítulo 4")

	# ---------- Capítulo 5 ----------
	Net.return_to_lobby()
	await frames(2)
	_go("cap5")
	await frames(10)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	boss = w.boss
	check(boss != null and boss.kind == "sombra", "chefe final é A Sombra Ancestral")
	check(_count("cultista") == 11 and _count("eco") == 4, "cultistas e ecos no capítulo 5")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	# Cultista cura aliado ferido
	var cult: Node3D = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "cultista")[0]
	var friend: Node3D = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "zumbi")[0]
	friend.position = cult.position + Vector3(1.5, 0, 0)
	friend.hp = friend.max_hp * 0.3
	var fh: float = friend.hp
	check(cult._wounded_ally() == friend, "cultista acha aliado ferido")
	cult._heal_target = friend
	cult._heal_ally()
	check(friend.hp > fh, "cultista cura o aliado")
	# Raio giratório
	p.invisible = true
	boss._target = p
	p.position = boss.position + Vector3(-5, 0, 0)
	boss._start_beam()
	check(boss._beam_time > 0 and boss.charging, "Sombra solta o raio giratório")
	boss.set_physics_process(true)
	p._invuln = 0
	hp0 = p.hp
	await get_tree().create_timer(RAIO_WAIT).timeout
	check(p.hp < hp0, "raio dá a volta e acerta quem não rolou (%.1f → %.1f)" % [hp0, p.hp])
	check(boss._beam_time == 0 and not boss.charging, "raio termina")
	boss.set_physics_process(false)
	# Puxão
	p.position = boss.position + Vector3(-8, 0, 0)
	var dist0: float = p.position.distance_to(boss.position)
	boss._pull()
	check(boss.attack_name == "pisao" and boss.state == boss.State.WINDUP, "puxão emenda um pisão")
	await get_tree().create_timer(0.3).timeout
	check(p.position.distance_to(boss.position) < dist0 - 1.0, "puxão arrasta o jogador")
	# Meteoros (chuva roxa)
	boss._fire_rain()
	check(not boss._fires.is_empty(), "Sombra conjura meteoros")
	boss._fires.clear()
	# Invocações e vitória final
	var ecos := _count("eco")
	boss._apply_damage(boss.max_hp * 0.3, Color.WHITE)
	await frames(3)
	check(_count("eco") > ecos, "Sombra invoca ecos")
	boss._apply_damage(boss.max_hp, Color.WHITE)
	await get_tree().create_timer(2.0).timeout
	check("cap5" in Data.completed, "vencer a Sombra conclui a masmorra")
	_finish()

const RAIO_WAIT := 4.3

func _chests(w: Node3D) -> int:
	return w.entities.get_children().filter(func(n): return n.get("kind") == "bau").size()

# ---------- Fotos dos capítulos 2 e 3 ----------

func _run_chapter_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	var main := get_parent()
	Data.completed = ["cap1", "cap2"]
	main.show_title()
	await frames(10)
	await _shot(dir + "/20_titulo_com_save.png")
	Net.start_solo()
	Net.choose_character("devorador")
	Net.choose_chapter(1)
	main.show_lobby()
	await frames(5)
	await _shot(dir + "/21_sala_seletor_capitulo.png")
	for info in [[1, "cap2", "matriarca"], [2, "cap3", "coroado"]]:
		Net.return_to_lobby()
		await frames(2)
		Net.start_game(info[0])
		await frames(30)
		var w := _world()
		w._story_panel.visible = false
		var p: Node3D = w.local_player
		p.invisible = true
		await frames(20)
		await _shot(dir + "/2%d_%s_entrada.png" % [info[0] * 2, info[1]])
		var boss: Node3D = w.boss
		p.position = boss.position + Vector3(-5, 0, 3)
		p._invuln = 99.0
		boss._target = p
		await frames(40)
		if info[2] == "matriarca":
			boss._web()
		else:
			boss.hp = boss.max_hp * 0.4
			boss._fire_rain()
		await frames(12)
		await _shot(dir + "/2%d_%s_chefe_%s.png" % [info[0] * 2 + 1, info[1], info[2]])
	_finish()

# ---------- Personagens novos, equipamentos e drops ----------

func _zombies() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "zumbi")

func _run_characters() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	Net.choose_character("tatame")
	check(Net.players[1]["personagem"] == "tatame", "Mestre do Tatame é jogável")
	Net.start_game(0)
	await frames(10)
	var w := _world()
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	var kit = p.kit
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false) # monstros parados: só o que o teste manda
	var z: Node3D = _zombies()[0]
	z.hp = 300.0
	p.position = Vector3(z.position.x - 1.5, 0, z.position.z)
	p._update_aim(z.position)
	# Faixa Preta: 3º golpe é raspagem
	for i in 3:
		p._attack_cd = 0
		var before: float = z.hp
		p.attack()
		if i < 2:
			check(is_equal_approx(before - z.hp, 3.0) and z._stun <= 0, "golpe %d: soco de uma mão (3 de dano)" % (i + 1))
		else:
			check(is_equal_approx(before - z.hp, 6.0) and z._stun > 0.5, "3º golpe: soco com as duas mãos (6) e raspagem (tonto) %.1f" % (before - z.hp))
	p._invuln = 0
	var hp0: float = p.hp
	p.take_damage(10.0, z.position)
	check(is_equal_approx(hp0 - p.hp, 8.5), "Tatame leva 15%% menos dano (%.1f)" % (hp0 - p.hp))
	# Queda: arremessa pra trás
	z._stun = 0
	var before_q: float = z.hp
	kit.use_technique()
	check(z.position.x < p.position.x - 2.0, "Queda joga o monstro pra trás do Mestre")
	check(before_q - z.hp >= 9.0 and z._stun > 1.0, "Queda machuca e deixa tonto")
	# Finalização: segura, não leva dano
	z.position = p.position + Vector3(1.5, 0, 0)
	p._update_aim(z.position)
	var before_f: float = z.hp
	kit.use_special()
	check(kit._final_ticks == 6, "Finalização começa")
	p._invuln = 0
	hp0 = p.hp
	p.take_damage(10.0, z.position)
	check(p.hp == hp0, "finalizando, não leva dano")
	await get_tree().create_timer(3.4).timeout
	check(kit._final_ticks == 0 and before_f - z.hp >= 34.0, "Finalização: 6 golpes (%.0f de dano)" % (before_f - z.hp))

	# ----- Raquetador -----
	Net.return_to_lobby()
	await frames(3)
	Net.choose_character("raquetador")
	Net.start_game(0)
	await frames(10)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	kit = p.kit
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	var zs := _zombies()
	var a: Node3D = zs[0]
	var b: Node3D = zs[1]
	a.hp = 100.0
	b.hp = 100.0
	p.position = w._cell_center(w._first_cell("S"))
	a.position = p.position + Vector3(6, 0, 0)
	b.position = a.position + Vector3(0, 0, 3)
	await frames(2)
	p._update_aim(a.position)
	p._attack_cd = 0
	p.attack()
	check(kit._balls.size() == 1, "ataque básico solta uma bolinha")
	await get_tree().create_timer(0.6).timeout
	check(a.hp < 100.0, "bolinha acerta de longe (%.1f)" % (100.0 - a.hp))
	check(b.hp < 100.0, "Topspin: quica no segundo monstro (%.1f)" % (100.0 - b.hp))
	check(kit._balls.is_empty() and w._balls.is_empty(), "bolinhas somem depois")
	# Saque Ace atravessa a fila
	b.position = a.position + Vector3(2, 0, 0)
	var ha: float = a.hp
	var hb: float = b.hp
	p._update_aim(a.position)
	kit.use_technique()
	await get_tree().create_timer(0.6).timeout
	check(a.hp <= ha - 14.0 and b.hp <= hb - 14.0, "Saque Ace atravessa e acerta os dois (%.1f, %.1f)" % [ha - a.hp, hb - b.hp])
	# Rally
	kit.use_special()
	check(kit.attack_cooldown_mult() == 0.5, "Rally: bate 2× mais rápido")

	# ----- Equipamentos -----
	var luva := Itens.make("arma", "raro", 0) # Raquetador não usa luva: a arma vira raquete
	p.receive_item(luva)
	check(Itens.equipped("raquetador").get("arma", {}).get("visual", "") == "raquete", "peça nova é vestida sozinha (vira raquete)")
	var dano: float = Itens.stat("raquetador", "dano")
	check(dano >= 0.12, "Raquete Rara dá dano (%.2f)" % dano)
	var fraca := Itens.make("arma", "comum", 0)
	p.receive_item(fraca)
	check(Itens.bag().size() == 1 and Itens.equipped("raquetador")["arma"]["raridade"] == "raro", "peça pior vai pra bolsa")
	Itens.equip_from_bag("raquetador", 0)
	check(Itens.equipped("raquetador")["arma"]["raridade"] == "comum" and Itens.bag()[0]["raridade"] == "raro", "trocar pela bolsa")
	Itens.equip_from_bag("raquetador", 0)
	var arm := Itens.make("armadura", "epico", 1)
	var max0: float = p.max_hp
	p.receive_item(arm)
	check(p.max_hp > max0, "Armadura aumenta a vida máxima (%.0f → %.0f)" % [max0, p.max_hp])
	var bota := Itens.make("bota", "lendario", 0)
	p.receive_item(bota)
	check(Itens.stat("raquetador", "velocidade") > 0.15, "Bota Lendária: velocidade")
	var colar := Itens.make("colar", "raro", 0)
	p.receive_item(colar)
	await frames(2)
	check(p.sorte > 0.2 and w.team_luck() > 0.2, "Colar da Sorte aumenta a sorte do grupo")
	var bad := Itens.sanitize({"tipo": "luva", "raridade": "raro", "stats": {"dano": 999}})
	check(bad["stats"]["dano"] <= 1.5, "peça trapaceada pela rede é limitada")
	var dmg_before: float = a.hp
	p.hit_enemy(a, 10.0, Vector3.RIGHT, 0.0)
	check(a.hp < dmg_before - 10.0, "dano das peças vale nos golpes")
	# Peça no chão
	var item_pos: Vector3 = p.position + Vector3(0, 0, 4)
	w.spawn_item(Itens.make("escudo", "comum", 0), item_pos)
	await frames(2)
	p.position = item_pos
	await frames(5)
	check(Itens.equipped("raquetador").has("escudo"), "pegar peça no chão")
	# Baú
	var bag0: int = Itens.bag().size() + Itens.equipped("raquetador").size()
	w.spawner.spawn({"k": "pickup", "name": w._new_name("I"), "tipo": "bau", "p": p.position + Vector3(3, 0, 0), "tier": 0})
	await frames(2)
	p.position += Vector3(3, 0, 0)
	await frames(5)
	check(Itens.bag().size() + Itens.equipped("raquetador").size() == bag0 + 1, "baú dá uma peça")
	# Recompensa do chefe
	var count0: int = Itens.bag().size() + Itens.equipped("raquetador").size()
	w.boss._apply_damage(w.boss.hp + 1.0, Color.WHITE)
	await frames(5)
	check(Itens.bag().size() + Itens.equipped("raquetador").size() == count0 + 3, "chefe dá 2 peças + o item único pra cada um")
	# Sorteio
	var rar := {}
	for i in 600:
		var it := Itens.roll(0)
		rar[it["raridade"]] = rar.get(it["raridade"], 0) + 1
	check(rar.get("comum", 0) > rar.get("raro", 0) and rar.get("raro", 0) > rar.get("epico", 0), "sorteio: comum > raro > épico %s" % rar)
	var boss_roll := Itens.roll(0, 0.0, true)
	check(boss_roll["raridade"] != "comum", "chefe nunca dá peça comum")
	# Painel
	Input.action_press("melhorias")
	await frames(2)
	Input.action_release("melhorias")
	await frames(2)
	check(w.itens_panel.is_open(), "menu do herói (melhorias e itens) abre com Tab")
	check(not InputMap.has_action("equipamentos"), "a tecla I não abre mais nada (tudo no Tab)")
	check(w.melhorias_open(), "ataque fica travado com o painel aberto")
	Itens.reset_for_tests()
	_finish()

# ---------- Fotos da v6 ----------

func _run_v6_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	var main := get_parent()
	Itens.reset_for_tests()
	Data.completed = ["cap1", "cap2", "cap3", "cap4"]
	Net.start_solo()
	Net.choose_character("tatame")
	Net.choose_chapter(3)
	main.show_lobby()
	main._describe("tatame")
	await frames(5)
	await _shot(dir + "/30_sala_tatame.png")
	main._describe("raquetador")
	await frames(3)
	await _shot(dir + "/31_sala_raquetador.png")
	# Capítulo 4 com o Mestre do Tatame
	_go("cap4")
	await frames(30)
	var w := _world()
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	p.invisible = false
	await frames(20)
	await _shot(dir + "/32_cap4_entrada_tatame.png")
	var boss: Node3D = w.boss
	p.position = boss.position + Vector3(-6, 0, 2)
	p._invuln = 99.0
	boss._target = p
	boss.aggro = true
	await frames(30)
	boss._begin_spikes()
	await frames(15)
	await _shot(dir + "/33_cap4_gigante_estacas.png")
	boss.set_physics_process(false)
	# Equipamentos no chão + painel
	for i in 4:
		var it := Itens.make(Itens.ORDEM[i + 1], Itens.RARIDADE_ORDEM[i], 3)
		w.spawn_item(it, p.position + Vector3(-3 + i * 2.0, 0, 3))
	w.spawner.spawn({"k": "pickup", "name": w._new_name("I"), "tipo": "bau", "p": p.position + Vector3(5, 0, 3), "tier": 3})
	await frames(10)
	await _shot(dir + "/34_equipamentos_no_chao.png")
	for t in ["luva", "armadura", "bota", "colar"]:
		Itens.receive("tatame", Itens.make(t, "epico", 3))
	Itens.receive("tatame", Itens.make("luva", "lendario", 4))
	Itens.receive("tatame", Itens.make("escudo", "raro", 2))
	Itens.receive("tatame", Itens.make("pulseira", "comum", 1))
	Itens.receive("tatame", Itens.make("escudo", "comum", 0))
	w.itens_panel._window.visible = true
	w.itens_panel._dirty = true
	await frames(5)
	await _shot(dir + "/35_painel_equipamentos.png")
	w.itens_panel._window.visible = false
	# Capítulo 5 com o Raquetador
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("raquetador")
	_go("cap5")
	await frames(30)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	await frames(20)
	await _shot(dir + "/36_cap5_entrada_raquetador.png")
	boss = w.boss
	p.position = boss.position + Vector3(-7, 0, 1)
	p._invuln = 99.0
	boss._target = p
	boss.aggro = true
	await frames(20)
	boss._start_beam()
	p._update_aim(boss.position)
	p._attack_cd = 0
	p.attack()
	await frames(18)
	await _shot(dir + "/37_cap5_sombra_raio.png")
	# Devorador: barrigada no chão
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("devorador")
	Net.start_game(0)
	await frames(30)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	p.position = Vector3(31, 0, 11)
	p.kit.charges = 12
	await frames(40)
	p.kit.use_special()
	await get_tree().create_timer(0.27).timeout
	await _shot(dir + "/38_devorador_barrigada_no_chao.png")
	Itens.reset_for_tests()
	_finish()

# ---------- Os 5 personagens novos (v7) ----------

## Começa uma partida com o personagem e congela os monstros.
func _start_with(id: String, chapter := 0) -> Node3D:
	if get_parent().world:
		Net.return_to_lobby()
		await frames(3)
	Net.choose_character(id)
	check(Net.players[1]["personagem"] == id, "%s é jogável" % Data.character(id)["nome"])
	Net.start_game(chapter)
	await frames(10)
	var w := _world()
	w._story_panel.visible = false
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	return w

## Socos num alvo só, marreta com chão em área, garrafa com poça, garrinha do Palito.
func _test_golpes_novos() -> void:
	var dano_de := func(id: String, n: int, dist := 1.4, extra := []) -> Array:
		var w := await _start_with(id)
		var p: Node3D = w.local_player
		var zs: Array = _zombies().slice(0, 1 + extra.size())
		var base: Vector3 = w_start()
		p.position = base
		zs[0].position = base + Vector3(dist, 0, 0)
		for i in extra.size():
			zs[i + 1].position = base + extra[i]
		for z in zs:
			z.hp = 500.0
			z.max_hp = 500.0
		var out := []
		p.kit._golpe_t = 99.0
		var pos0: Array = zs.map(func(z): return z.position)
		for k in n:
			for i in zs.size():
				zs[i].position = pos0[i]
				zs[i]._knock = Vector3.ZERO
			p.position = base
			var h0: Array = zs.map(func(z): return z.hp)
			p._update_aim(base + Vector3(10, 0, 0))
			p._attack_cd = 0
			p.attack()
			await get_tree().create_timer(0.3).timeout # a marretada no chão sai quando a marreta bate (0,22 s)
			out.append(range(zs.size()).map(func(i): return snappedf(h0[i] - zs[i].hp, 0.01)))
		return out
	var r: Array = await dano_de.call("devorador", 3, 1.4, [Vector3(1.6, 0, 0.7)])
	check(r[0][0] > 0 and r[0][1] == 0 and r[2][0] > r[0][0] * 1.4, "Devorador: soco num alvo só; o 3º é mais forte (%s)" % [r])
	r = await dano_de.call("joelho", 2)
	check(r[0][0] > 0 and is_equal_approx(r[1][0] / r[0][0], 5.0 / 4.0), "Joelho: direita 4, esquerda 5 (%s)" % [r])
	r = await dano_de.call("tatame", 3, 1.4, [Vector3(1.6, 0, 0.7)])
	check(r[0][1] == 0 and is_equal_approx(r[0][0], r[1][0]) and r[2][0] >= r[0][0] * 1.9, "Tatame: 3, 3 e 6 com as duas mãos, um alvo só (%s)" % [r])
	r = await dano_de.call("ceo", 3, 1.4, [Vector3(1.4, 0, 1.5), Vector3(-2.5, 0, 0)])
	check(r[0][1] == 0 and r[1][1] == 0 and r[2][1] > 0 and r[2][2] == 0, "CEO: marretada num alvo; a 3ª bate no chão em 2 m (%s)" % [r])
	# próximo ataque turbinado vale também nos ataques próprios (bônus inteiro, sem o multiplicador do kit)
	for pair in [["joelho", 4.0], ["tatame", 3.0], ["ceo", 5.0], ["devorador", 5.0]]:
		var wb := await _start_with(pair[0])
		var pb: Node3D = wb.local_player
		var zb: Node3D = _zombies()[0]
		_place(pb, zb, Vector3(1.4, 0, 0))
		pb.kit._golpe_t = 99.0
		pb.hab_next({"dmg": 6.0}, 5.0)
		pb._attack_cd = 0
		pb.attack()
		await frames(2)
		check(is_equal_approx(300.0 - zb.hp, pair[1] + 6.0) and not pb.has_next_bonus(), "%s: próximo ataque turbinado +6 (%.1f)" % [pair[0], 300.0 - zb.hp])
	# lados certos: o braço "direito" do golpe fica do lado direito do herói
	var GA := preload("res://scripts/golpe_anim.gd")
	for id in GA.SEQUENCIA:
		if id == "palito": # a garra dele fica na mão que está à esquerda do modelo (e é essa que golpeia)
			continue
		var wl := await _start_with(id)
		var pl: Node3D = wl.local_player
		await frames(3)
		var g: Node = pl._golpe
		var fw: Vector3 = -pl._slot.global_transform.basis.z
		fw.y = 0
		var right: Vector3 = fw.normalized().cross(Vector3.UP)
		var pos: Vector3 = (g._skel.global_transform * g._skel.get_bone_global_pose(g.bone_of("R")).origin) if g._skel else (g._nodes["R"] as Node3D).global_position
		check((pos - pl.global_position).dot(right) > 0.1, "%s: o braço direito do golpe está do lado direito" % id)
	# Elimar: poça de cerveja
	var w := await _start_with("elimar")
	var p: Node3D = w.local_player
	var z: Node3D = _zombies()[0]
	var base: Vector3 = w_start()
	p.position = base
	z.position = base + Vector3(4, 0, 0)
	z.hp = 500.0
	p._update_aim(z.position)
	p.kit._golpe_t = 99.0
	p._attack_cd = 0
	p.attack()
	await frames(3)
	check(is_equal_approx(z.hp, 500.0), "Elimar: a garrafa ainda está no ar")
	await get_tree().create_timer(1.2).timeout
	var h1: float = z.hp
	check(h1 < 500.0 and p.kit._pocas.size() == 1, "Elimar: a poça de cerveja tira vida (%.1f)" % (500.0 - h1))
	await get_tree().create_timer(1.6).timeout
	check(p.kit._pocas.is_empty() and z.hp < h1, "Elimar: a poça dura uns 2 s e continua tirando vida")
	for k in 3:
		p._update_aim(z.position)
		p._attack_cd = 0
		p.attack()
		await frames(2)
	check(p.kit._garrafas.size() + p.kit._pocas.size() >= 4, "Elimar: o 3º arremesso joga duas garrafas")
	# Palito: garrinha sempre
	w = await _start_with("palito")
	p = w.local_player
	await frames(3)
	var garra: Node3D = p._model_claws if p._model_claws else p._claws_node
	check(garra.visible and p.claws == false, "Palito: garrinha pequena sempre na mão")

func _place(p: Node3D, e: Node3D, offset: Vector3) -> void:
	p.position = w_start()
	e.position = p.position + offset
	e.hp = 300.0
	e.max_hp = 300.0
	p._update_aim(e.position)

func w_start() -> Vector3:
	var w := _world()
	return w._cell_center(w._first_cell("S"))

func _run_new_characters() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	# ----- Eclipse -----
	var w: Node3D = await _start_with("eclipse")
	var p: Node3D = w.local_player
	var kit = p.kit
	var z: Node3D = _zombies()[0]
	_place(p, z, Vector3(1.5, 0, 0))
	z.rotation.y = atan2(1.0, 0.0) # olhando pro jogador (frente pra -X)
	var face := -z.global_transform.basis.z
	check(face.dot((p.position - z.position).normalized()) > 0.5, "zumbi está de frente pro Eclipse")
	p._attack_cd = 0
	var hp0: float = z.hp
	p.attack()
	var front: float = hp0 - z.hp
	check(is_equal_approx(front, 4.5), "golpe de frente: 4.5 (%.1f)" % front)
	z.rotation.y += PI # de costas
	p._attack_cd = 0
	hp0 = z.hp
	p.attack()
	var back: float = hp0 - z.hp
	check(is_equal_approx(back, 7.2), "golpe pelas costas: +60%% (%.1f)" % back)
	# Passo Sombrio
	var start: Vector3 = p.position
	p.aim_point = start + Vector3(0, 0, 6)
	p.aim_dir = Vector3(0, 0, 1)
	kit.use_technique()
	check(p.position.distance_to(start) > 3.0, "Passo Sombrio salta (%.1f m)" % p.position.distance_to(start))
	check(kit._moon_time > 0, "depois do salto, o próximo golpe é pelas costas")
	z.position = start + Vector3(0.5, 0, 0)
	hp0 = z.hp
	await get_tree().create_timer(0.7).timeout
	check(z.hp < hp0, "a sombra deixada pra trás explode (%.1f)" % (hp0 - z.hp))
	# Apagão
	p.position = start
	kit.use_special()
	await frames(2)
	check(w.in_zone("apagao", p.position), "Apagão cria a zona escura")
	z.set_physics_process(true)
	z.position = p.position + Vector3(5, 0, 0)
	z._target = null
	z.aggro = false
	await frames(3)
	check(z._target != p, "no escuro o monstro não acha o Eclipse de longe")
	z.set_physics_process(false)
	z.position = p.position + Vector3(1.4, 0, 0)
	z.rotation.y = atan2(1.0, 0.0)
	p._update_aim(z.position)
	p._attack_cd = 0
	hp0 = z.hp
	p.attack()
	check(is_equal_approx(hp0 - z.hp, 4.5 * 1.6 * 1.2), "no Apagão tudo é pelas costas e +20%% (%.2f)" % (hp0 - z.hp))
	kit.tech_cd = 0
	p.aim_point = p.position + Vector3(0, 0, 4)
	p.aim_dir = Vector3(0, 0, 1)
	kit.use_technique()
	check(kit.tech_cd <= 1.6, "no Apagão o Passo Sombrio quase não tem recarga (%.1f)" % kit.tech_cd)

	# ----- Joelho de Titânio -----
	w = await _start_with("joelho")
	p = w.local_player
	kit = p.kit
	z = _zombies()[0]
	_place(p, z, Vector3(1.5, 0, 0))
	p._attack_cd = 0
	hp0 = z.hp
	p.attack()
	check(is_equal_approx(hp0 - z.hp, 4.0), "soco de direita 4")
	p.start_roll(Vector3.ZERO)
	await frames(1)
	check(kit._spring > 0, "rolar carrega a mola")
	await get_tree().create_timer(0.35).timeout
	p.position = z.position - Vector3(1.5, 0, 0)
	p._update_aim(z.position)
	p._attack_cd = 0
	hp0 = z.hp
	z._stun = 0
	p.attack()
	check(is_equal_approx(hp0 - z.hp, 10.0) and z._stun > 0.3, "joelhada voadora: dano dobrado e tonto (%.1f)" % (hp0 - z.hp))
	check(kit._spring == 0, "a mola é gasta")
	p._invuln = 0
	var php: float = p.hp
	p.take_damage(10.0, z.position)
	check(is_equal_approx(php - p.hp, 9.0), "titânio: leva 10%% menos (%.1f)" % (php - p.hp))
	# Arranque atropela
	await get_tree().create_timer(0.3).timeout
	p.position = z.position - Vector3(4, 0, 0)
	p._update_aim(z.position)
	hp0 = z.hp
	kit.use_technique()
	await get_tree().create_timer(0.4).timeout
	check(hp0 - z.hp >= 8.0, "Arranque atropela (%.1f)" % (hp0 - z.hp))
	check(p.position.x > z.position.x - 3.0, "Arranque avança")
	# Joelhada Orbital
	var z2: Node3D = _zombies()[1]
	z2.hp = 300.0
	p.position = w_start()
	z.position = p.position + Vector3(6, 0, 0)
	z2.position = z.position + Vector3(0, 0, 3)
	p.aim_point = z.position
	p._update_aim(z.position)
	hp0 = z.hp
	var hp2: float = z2.hp
	kit.use_special()
	await get_tree().create_timer(0.3).timeout
	check(p.air_height > 2.0, "Joelhada Orbital sobe (%.1f m)" % p.air_height)
	p._invuln = 0
	php = p.hp
	p.take_damage(10.0, z.position)
	check(p.hp == php, "no ar nada acerta")
	await get_tree().create_timer(0.8).timeout
	check(p.air_height == 0.0 and p.position.distance_to(z.position) < 1.0, "cai onde mirou")
	check(hp0 - z.hp >= 25.0, "centro da cratera: 25 (%.1f)" % (hp0 - z.hp))
	check(hp2 - z2.hp >= 10.0 and hp2 - z2.hp < 25.0, "borda da cratera: 10 (%.1f)" % (hp2 - z2.hp))

	# ----- Prompt Supremo -----
	w = await _start_with("prompt")
	p = w.local_player
	kit = p.kit
	z = _zombies()[0]
	_place(p, z, Vector3(1.5, 0, 0))
	p._attack_cd = 0
	p.attack()
	check(kit.reference == "zumbi", "Banco de Referências: o zumbi vira modelo")
	p.aim_point = p.position + Vector3(0, 0, 4)
	kit.use_technique()
	await frames(3)
	var allies := get_tree().get_nodes_in_group("allies")
	check(allies.size() == 1 and allies[0].tipo == "rascunho" and allies[0].look == "zumbi", "Faz Eu de Novo desenha um rascunho de zumbi")
	# a isca rouba a atenção
	var bait: Node3D = allies[0]
	z.position = bait.position + Vector3(3, 0, 0)
	p.position = z.position + Vector3(2, 0, 0)
	z.set_physics_process(true)
	z._target = p
	await frames(3)
	check(z._target == bait, "monstro vai atrás do rascunho (isca)")
	# rascunho apanha e some
	z.set_physics_process(false)
	bait.take_damage_host(50.0)
	await frames(3)
	check(get_tree().get_nodes_in_group("allies").is_empty(), "rascunho some quando apanha demais")
	# Erro de Anatomia caça
	z.position = p.position + Vector3(3, 0, 0)
	hp0 = z.hp
	kit.use_special()
	await frames(3)
	var hands := get_tree().get_nodes_in_group("allies").filter(func(a): return a.tipo == "anatomia")
	check(hands.size() == 3, "Erro de Anatomia: 3 desenhos")
	await get_tree().create_timer(2.0).timeout
	check(z.hp < hp0 - 5.0, "desenhos batem no monstro (%.1f)" % (hp0 - z.hp))
	check(not hands[0].targetable(), "ninguém acerta os desenhos do especial")
	# rascunho grátis a cada 5 golpes
	for a in get_tree().get_nodes_in_group("allies"):
		a.expire()
	await frames(2)
	z.position = p.position + Vector3(1.5, 0, 0)
	p._update_aim(z.position)
	kit._hits = 0
	for i in 5:
		p._attack_cd = 0
		p.attack()
	await frames(3)
	check(get_tree().get_nodes_in_group("allies").size() == 1, "5º golpe: rascunho grátis")

	# ----- Elimar Gonzalez -----
	w = await _start_with("elimar")
	p = w.local_player
	kit = p.kit
	z = _zombies()[0]
	_place(p, z, Vector3(4, 0, 0))
	check(kit.next_recipe() == "maca", "cardápio começa com maçã")
	p.hp = 5.0
	p.aim_point = p.position
	kit.use_technique()
	await get_tree().create_timer(0.7).timeout
	check(p.hp >= 11.0, "Shake de Maçã cura (%.0f)" % p.hp)
	kit.tech_cd = 0
	p.aim_point = p.position
	kit.use_technique()
	await get_tree().create_timer(0.7).timeout
	check(p.buff("velocidade") > 0.2 and p.buff("dano") > 0.1, "Shake de Melancia: velocidade e dano %s %s" % [p._buffs, kit._next])
	var hit0: float = z.hp
	p.hit_enemy(z, 10.0, Vector3.RIGHT, 0.0)
	check(z.hp < hit0 - 11.0, "buff de dano vale (%.1f)" % (hit0 - z.hp))
	kit.tech_cd = 0
	p.aim_point = z.position
	hp0 = z.hp
	kit.use_technique()
	await get_tree().create_timer(0.7).timeout
	check(hp0 - z.hp >= 7.0 and z._slow > 0 and z._poison_hits > 0, "Batida Amarga: dano, lentidão e veneno")
	# Open Bar
	p.hp = 5.0
	kit.use_special()
	await frames(2)
	check(w.in_zone("open_bar", p.position), "Open Bar abre a zona")
	await get_tree().create_timer(3.2).timeout
	check(p.hp >= 9.0, "Open Bar cura na hora (%.0f)" % p.hp)
	# Garçom: comida
	p.hp = 5.0
	p.eat_food(1)
	await frames(2)
	check(p.hp >= 7.0, "comida cura")

	# ----- ataques básicos novos -----
	await _test_golpes_novos()

	# ----- Mister do Sexo -----
	w = await _start_with("mister")
	p = w.local_player
	kit = p.kit
	z = _zombies()[0]
	_place(p, z, Vector3(1.5, 0, 0))
	z.hp = 3.0
	p._attack_cd = 0
	p.attack()
	await frames(4)
	check(kit.seguidores == 1, "monstro abatido vira seguidor")
	check(is_equal_approx(kit.damage_mult(), 1.03), "cada seguidor dá +3%")
	# alto-falante: cone curto nos 2 primeiros, grito mais longo no 3º; nada de soco atrás
	var zz: Array = _zombies().slice(0, 3)
	var base: Vector3 = w_start()
	p.position = base
	p.aim_point = base + Vector3(10, 0, 0)
	p.aim_dir = Vector3(1, 0, 0)
	for q in zz:
		q.hp = 500.0
	zz[0].position = base + Vector3(4.0, 0, 0.6)   # dentro do cone curto
	zz[1].position = base + Vector3(7.5, 0, 0)     # só o grito alcança
	zz[2].position = base + Vector3(-2.0, 0, 0)    # atrás: nunca leva
	var h0: Array = zz.map(func(q): return q.hp)
	kit._desde_golpe = 99.0
	kit._golpe_t = 99.0
	for k in 2:
		p._update_aim(base + Vector3(10, 0, 0))
		p._attack_cd = 0
		p.attack()
		await frames(2)
	check(kit.combo == 2 and zz[0].hp < h0[0] and is_equal_approx(zz[1].hp, h0[1]) and is_equal_approx(zz[2].hp, h0[2]),
		"alto-falante: 2 ondas em cone acertam só quem está na frente e perto (%d)" % kit.combo)
	var h1: float = zz[0].hp
	p._update_aim(base + Vector3(10, 0, 0))
	p._attack_cd = 0
	p.attack()
	await frames(2)
	check(kit.combo == 3 and zz[1].hp < h0[1] and is_equal_approx(zz[2].hp, h0[2]) and (h1 - zz[0].hp) > (h0[0] - h1) / 2.0 * 1.5,
		"3º golpe é o grito: alcança mais longe e bate mais forte (combo %d, longe %.1f→%.1f, perto %.1f/%.1f/%.1f, atrás %.1f)" % [kit.combo, h0[1], zz[1].hp, h0[0], h1, zz[0].hp, zz[2].hp])
	check(ResourceLoader.exists("res://assets/sons/mister_aula_forte.ogg") and ResourceLoader.exists("res://assets/sons/mister_aula_a.ogg"), "voz do alto-falante (aula grátis)")
	kit.seguidores = 1
	# Aula Grátis atrai
	var z3: Node3D = _zombies()[0]
	z3.hp = 300.0
	p.position = w_start()
	p.aim_point = p.position + Vector3(4, 0, 0)
	kit.use_technique()
	await frames(3)
	var placa: Node3D = get_tree().get_nodes_in_group("allies").filter(func(a): return a.tipo == "placa")[0]
	z3.position = placa.position + Vector3(0, 0, 4)
	z3.set_physics_process(true)
	z3._target = p
	await frames(3)
	check(z3._target == placa, "Aula Grátis atrai o monstro")
	z3.set_physics_process(false)
	z3.position = placa.position + Vector3(1, 0, 0)
	hp0 = z3.hp
	placa.expire()
	await frames(2)
	check(hp0 - z3.hp >= 6.0, "placa explode em promoção (%.1f)" % (hp0 - z3.hp))
	# Arrasta Pra Cima
	kit.seguidores = 4
	z3.position = p.position + Vector3(2, 0, 0)
	z3._stun = 0
	hp0 = z3.hp
	kit.use_special()
	await frames(2)
	check(z3.lifted and z3._stun > 1.0, "Arrasta Pra Cima ergue o monstro")
	check(hp0 - z3.hp >= 12.0, "dano + 1 por seguidor (%.1f)" % (hp0 - z3.hp))
	check(p.escudo >= 8.0 and kit.seguidores == 0, "seguidores viram escudo (%.0f)" % p.escudo)
	p._invuln = 0
	php = p.hp
	p.take_damage(5.0, z3.position)
	check(p.hp == php and p.escudo < 8.0, "escudo absorve o dano")
	_finish()

# ---------- Monstros novos, emboscada e Capítulo 6 (v7) ----------

func _kind(k: String) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == k)

func _run_monsters() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = ["cap1", "cap2", "cap3", "cap4", "cap5"]
	Net.choose_character("tatame")
	_go("cap6")
	await frames(10)
	var w := _world()
	w._story_panel.visible = false
	check(w.chapter.get("id", "") == "cap6", "Capítulo 6 carrega")
	check(w.boss != null and w.boss.kind == "coveiro", "chefe do capítulo 6 é O Coveiro")
	check(_kind("morcego").size() == 12, "4 bandos de 3 morcegos (%d)" % _kind("morcego").size())
	check(_kind("rastejante").size() == 14 and _kind("cova").size() == 3, "rastejantes e covas no mapa")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	var p: Node3D = w.local_player
	p.position = w_start()
	p.max_hp = 500.0
	p.hp = 500.0 # aguenta o teste inteiro
	var far := p.position + Vector3(0, 0, -200)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.position = far # tira todo mundo do caminho
	# ----- Rastejante -----
	var t: Node3D = _kind("rastejante")[0]
	check(t.buried and not t.is_alive(), "Rastejante começa enterrado (não dá pra acertar)")
	t.position = p.position + Vector3(6, 0, 0)
	t.set_physics_process(true)
	await frames(3)
	check(t.buried, "longe: continua enterrado")
	t.position = p.position + Vector3(3, 0, 0)
	await frames(3)
	check(not t.buried and t._rise > 0, "perto: sai da terra")
	await get_tree().create_timer(0.6).timeout
	check(t.is_alive(), "depois de sair, dá pra acertar")
	t.set_physics_process(false)
	t.position = far
	# ----- Armadura Assombrada -----
	var h: Node3D = _kind("armadura")[0]
	h.position = p.position + Vector3(1.6, 0, 0)
	h.rotation.y = atan2(1.0, 0.0) # olhando pro jogador
	h.hp = 200.0
	var hp0: float = h.hp
	h.take_hit(10.0, Vector3(1, 0, 0), 0.0, 1, {})
	check(is_equal_approx(hp0 - h.hp, 3.0), "Armadura bloqueia de frente (%.1f)" % (hp0 - h.hp))
	hp0 = h.hp
	h.take_hit(10.0, Vector3(-1, 0, 0), 0.0, 1, {})
	check(is_equal_approx(hp0 - h.hp, 10.0), "pelas costas entra tudo (%.1f)" % (hp0 - h.hp))
	h.position = far
	# ----- Inchado -----
	var i: Node3D = _kind("inchado")[0]
	i.position = p.position + Vector3(1.5, 0, 0)
	p._invuln = 0
	var php: float = p.hp
	i.set_physics_process(true)
	await get_tree().create_timer(1.3).timeout
	check(not is_instance_valid(i) or i._dead, "Inchado explode")
	check(p.hp < php, "explosão machuca (%.1f)" % (php - p.hp))
	check(w.in_zone("pus", p.position + Vector3(1.5, 0, 0)), "deixa poça de pus")
	await get_tree().create_timer(1.0).timeout
	p.position += Vector3(0, 0, 6) # sai da poça
	# ----- Lamentadora -----
	var l: Node3D = _kind("lamentadora")[0]
	l.position = p.position + Vector3(3, 0, 0)
	p._invuln = 0
	p._slow_time = 0
	php = p.hp
	l._scream()
	check(p.hp < php and p._slow_time > 2.0, "grito da Lamentadora machuca e deixa lento")
	l.position = far
	# ----- Olho Vigia -----
	var v: Node3D = _kind("olho")[0]
	v.position = p.position + Vector3(8, 0, 0)
	v._dash_dir = Vector3(-1, 0, 0)
	p._invuln = 0
	php = p.hp
	v._eye_beam()
	check(p.hp < php - 4.0, "raio do Olho Vigia acerta na linha (%.1f)" % (php - p.hp))
	p._invuln = 0
	p.position += Vector3(0, 0, 3)
	php = p.hp
	v._eye_beam()
	check(p.hp == php, "fora da linha não pega")
	v.position = far
	# ----- Carniçal -----
	var k: Node3D = _kind("carnical")[0]
	check(not k._frenzy(), "Carniçal calmo com vida cheia")
	k.hp = k.max_hp * 0.4
	check(k._frenzy(), "Carniçal entra em frenesi com pouca vida")
	# ----- Cova Aberta -----
	var x: Node3D = _kind("cova")[0]
	x.position = p.position + Vector3(4, 0, 0)
	x._attack_cd = 0
	var before := _kind("rastejante").size()
	x.set_physics_process(true)
	await frames(3)
	x.set_physics_process(false)
	var kids: Array = x._children.filter(func(c): return is_instance_valid(c))
	check(kids.size() == 1 and not kids[0].buried and kids[0]._rise > 0, "Cova cria um monstro saindo da terra")
	for c in kids:
		c.queue_free()
	x.position = far
	# ----- Emboscada -----
	check(w._ambushes.size() == 6, "6 emboscadas no mapa")
	var spot: Vector3 = w._ambushes[0]
	await frames(2)
	var n0 := get_tree().get_nodes_in_group("enemies").size()
	p.position = spot
	await get_tree().create_timer(0.7).timeout
	var n1 := get_tree().get_nodes_in_group("enemies").size()
	check(n1 - n0 == 4 and w._ambushes.size() == 5, "pisar no ! solta a emboscada (%d monstros)" % (n1 - n0))
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.position.distance_to(spot) < 12.0:
			e.queue_free()
	await frames(2)
	# ----- O Coveiro -----
	var boss: Node3D = w.boss
	boss.position = p.position + Vector3(6, 0, 0)
	boss._target = p
	p._invuln = 0
	php = p.hp
	boss._open_graves()
	check(boss._graves.size() >= 3, "Coveiro abre covas (%d)" % boss._graves.size())
	boss.set_physics_process(true)
	await get_tree().create_timer(1.5).timeout
	boss.set_physics_process(false)
	check(p.hp < php, "mãos saem da cova debaixo do jogador (%.1f)" % (php - p.hp))
	w.darkness(1.0)
	await get_tree().create_timer(0.8).timeout
	check(w.is_dark() and w._env_res.ambient_light_energy < 0.2, "escuridão do Coveiro apaga as luzes")
	await get_tree().create_timer(2.2).timeout
	check(not w.is_dark() and w._env_res.ambient_light_energy > 0.2, "as luzes voltam")
	boss._apply_damage(boss.hp * 0.6, Color.WHITE)
	await frames(3)
	check(boss.enraged, "Coveiro entra em fúria")
	var risers := get_tree().get_nodes_in_group("enemies").filter(func(e): return e._rise > 0)
	check(risers.size() >= 4, "chamado do Coveiro: monstros saem da terra (%d)" % risers.size())
	_finish()

# ---------- Fotos da v7 ----------

## Mede pra onde o braço aponta (no espaço do modelo: x lado, y cima, z frente) pra cada rotação.
func _run_golpe_calib() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	var GA := preload("res://scripts/golpe_anim.gd")
	for id in GA.SEQUENCIA:
		if OS.get_environment("SO") != "" and not id in OS.get_environment("SO").split(","):
			continue
		var w := await _photo_game(id, 0)
		_freeze_all()
		var p: Node3D = w.local_player
		var g: Node = p._golpe
		var moves: Array = []
		for m in GA.SEQUENCIA[id]:
			if not m in moves:
				moves.append(m)
		for m in moves:
			for ki in [1, 2]:
				g.hold(m, GA.GOLPES[m][ki][0])
				await frames(2)
				g._process(0.0)
				var fw: Vector3 = -p._slot.global_transform.basis.z
				fw.y = 0
				var base := Basis.looking_at(fw.normalized(), Vector3.UP)
				var txt := ""
				for limb in ["R", "L"]:
					var a: Vector3
					var b: Vector3
					if g._skel:
						var sk: Skeleton3D = g._skel
						await sk.skeleton_updated
						a = sk.global_transform * sk.get_bone_global_pose(g.bone_of(limb)).origin
						var pp := sk.get_bone_global_pose(g.bone_of(limb + "P"))
						b = sk.global_transform * (pp.origin + pp.basis.y * -0.25)
					else:
						a = (g._nodes[limb] as Node3D).global_position
						var pn: Node3D = g._nodes[limb + "P"]
						b = pn.global_position + pn.global_transform.basis.y * -0.25
					var d: Vector3 = base.inverse() * (b - a).normalized()
					var om: Vector3 = base.inverse() * (a - p.global_position)
					txt += "  %s(ombro %+.2f): frente %+.2f cima %+.2f lado(dir) %+.2f" % [limb, om.x, -d.z, d.y, d.x]
				var up := Vector3.UP
				if g._skel:
					var skp: Skeleton3D = g._skel
					up = base.inverse() * (skp.global_transform.basis * skp.get_bone_global_pose(g.bone_of("T")).basis.y).normalized()
				elif g._nodes.has("T"):
					up = base.inverse() * (g._nodes["T"] as Node3D).global_transform.basis.y.normalized()
				txt += "  T(peito pra cima): frente %+.2f cima %+.2f" % [-up.z, up.y]
				print("[pico] %-10s %-13s %d%s" % [id, m, ki, txt])
		g._hold = -1.0
	_finish()

## Cada golpe congelado no meio (pose de perto), pra conferir as animações.
func _run_golpe_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	var GA := preload("res://scripts/golpe_anim.gd")
	var so := OS.get_environment("SO")
	for id in GA.SEQUENCIA:
		if so != "" and id != so:
			continue
		var w := await _photo_game(id, 0)
		_freeze_all()
		var p: Node3D = w.local_player
		var c: Vector3 = w._cell_center(Vector2i(20, 6))
		p.position = c
		p.aim_point = c + Vector3(6, 0, 0)
		p.aim_dir = Vector3(1, 0, 0)
		p.rotation.y = atan2(-1.0, 0.0)
		var cam := Camera3D.new()
		w.add_child(cam)
		cam.make_current()
		await frames(10)
		var moves: Array = []
		for m in GA.SEQUENCIA[id]:
			if not m in moves:
				moves.append(m)
		var dbg := OS.get_environment("POSES") # (calibração) "nome=R:x,y,z;RP:x,y,z|nome2=..."
		if dbg != "":
			for item in dbg.split("|"):
				var nm: String = item.split("=")[0]
				var dp := {}
				for part in item.split("=")[1].split(";"):
					var kv := part.split(":")
					var n := kv[1].split(",")
					dp[kv[0]] = Vector3(float(n[0]), float(n[1]), float(n[2]))
				p._golpe.debug_pose = dp
				var fw2: Vector3 = -p._slot.global_transform.basis.z
				fw2.y = 0
				fw2 = fw2.normalized()
				var sd2: Vector3 = fw2.cross(Vector3.UP)
				for view in [["frente", fw2 * 2.6 + sd2 * 0.8 + Vector3.UP * 1.5], ["lado", sd2 * 3.0 + fw2 * 0.4 + Vector3.UP * 1.5]]:
					cam.position = c + view[1]
					cam.look_at(c + Vector3(0, 1.1, 0))
					await frames(3)
					await _shot("%s/%s_dbg_%s_%s.png" % [dir, id, nm, view[0]])
			p._golpe.debug_pose = {}
			moves = []
		for m in moves:
			var keys: Array = GA.GOLPES[m]
			for ki in [1, 2]:
				p._golpe.hold(m, keys[ki][0])
				var fw: Vector3 = -p._slot.global_transform.basis.z
				fw.y = 0
				fw = fw.normalized()
				var sd: Vector3 = fw.cross(Vector3.UP)
				for view in [["frente", fw * 2.6 + sd * 0.8 + Vector3.UP * 1.5], ["lado", sd * 3.0 + fw * 0.4 + Vector3.UP * 1.5]]:
					cam.position = c + view[1]
					cam.look_at(c + Vector3(0, 1.1, 0))
					await frames(3)
					await _shot("%s/%s_%s_%d_%s.png" % [dir, id, m, ki, view[0]])
		p._golpe._hold = -1.0
		cam.queue_free()
	_finish()

## Mister com o alto-falante: pose do braço (de perto) e as ondas em cone.
func _run_mister_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	var w := await _photo_game("mister", 0)
	_freeze_all()
	var p: Node3D = w.local_player
	var c: Vector3 = w._cell_center(Vector2i(20, 6))
	p.position = c
	p.aim_point = c + Vector3(6, 0, 0)
	p.aim_dir = Vector3(1, 0, 0)
	p.rotation.y = atan2(-1.0, 0.0)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = c + Vector3(2.6, 1.8, 2.2)
	cam.look_at(c + Vector3(0, 1.2, 0))
	cam.make_current()
	await frames(20)
	await _shot(dir + "/pose_0.png")
	p.megafone(300.0)
	await frames(10)
	await _shot(dir + "/pose_1.png")
	cam.position = c + Vector3(-3.0, 1.7, 1.0)
	cam.look_at(c + Vector3(0, 1.3, 0))
	await frames(3)
	await _shot(dir + "/pose_frente.png")
	cam.position = c + Vector3(-1.2, 1.8, 3.0)
	cam.look_at(c + Vector3(0, 1.2, 0))
	await frames(4)
	await _shot(dir + "/pose_2.png")
	w.camera.make_current()
	var zs := _zombies()
	for i in 3:
		zs[i].position = c + Vector3(3.5 + i, 0, -1.0 + i)
	p.kit._desde_golpe = 99.0
	for k in 3:
		p._attack_cd = 0
		p.attack()
		await frames(5)
		await _shot(dir + "/cone_%d.png" % (k + 1))
		await frames(20)
	_finish()

func _photo_game(id: String, chapter: int) -> Node3D:
	if get_parent().world:
		Net.return_to_lobby()
		await frames(3)
	Net.choose_character(id)
	_unlock(chapter)
	Net.start_game(chapter)
	await frames(30)
	var w := _world()
	w._story_panel.visible = false
	return w

func _freeze_all() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)

func _bring(kind: String, pos: Vector3, n := 1) -> Array:
	var list := _kind(kind)
	var out := []
	for i in min(n, list.size()):
		list[i].position = pos + Vector3(i * 1.4, 0, 0)
		list[i].set_physics_process(false)
		out.append(list[i])
	return out

func _run_v7_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	var main := get_parent()
	Itens.reset_for_tests()
	Data.completed = ["cap1", "cap2", "cap3", "cap4", "cap5"]
	Net.start_solo()
	Net.choose_character("eclipse")
	Net.choose_chapter(5)
	main.show_lobby()
	main._describe("eclipse")
	await frames(5)
	await _shot(dir + "/40_sala_9_personagens.png")
	# Eclipse: Apagão no meio dos monstros
	var w: Node3D = await _photo_game("eclipse", 0)
	_freeze_all()
	var p: Node3D = w.local_player
	var c: Vector3 = w._cell_center(Vector2i(20, 6))
	p.position = c
	var zs := _zombies()
	for i in 4:
		zs[i].position = c + Vector3.FORWARD.rotated(Vector3.UP, i * 1.6) * 3.5
	p.kit.use_special()
	await frames(25)
	await _shot(dir + "/41_eclipse_apagao.png")
	# Joelho: Joelhada Orbital no ar
	w = await _photo_game("joelho", 0)
	_freeze_all()
	p = w.local_player
	c = w._cell_center(Vector2i(20, 6))
	p.position = c
	zs = _zombies()
	for i in 3:
		zs[i].position = c + Vector3(5 + (i % 2), 0, -1 + i)
	p.aim_point = c + Vector3(5.5, 0, 0)
	p.kit.use_special()
	await get_tree().create_timer(0.5).timeout
	await _shot(dir + "/42_joelho_orbital_no_ar.png")
	await get_tree().create_timer(0.45).timeout
	await _shot(dir + "/43_joelho_cratera.png")
	# Prompt: rascunho + erro de anatomia
	w = await _photo_game("prompt", 0)
	_freeze_all()
	p = w.local_player
	c = w._cell_center(Vector2i(20, 6))
	p.position = c
	zs = _zombies()
	zs[0].position = c + Vector3(1.5, 0, 0)
	p._update_aim(zs[0].position)
	p._attack_cd = 0
	p.attack()
	for i in range(1, 3):
		zs[i].position = c + Vector3(5, 0, -2 + i * 2)
	p.aim_point = c + Vector3(3, 0, 2)
	p.kit.use_technique()
	p.kit.use_special()
	await frames(40)
	await _shot(dir + "/44_prompt_desenhos.png")
	# Elimar: Open Bar + shake
	w = await _photo_game("elimar", 0)
	_freeze_all()
	p = w.local_player
	c = w._cell_center(Vector2i(20, 6))
	p.position = c
	zs = _zombies()
	for i in 3:
		zs[i].position = c + Vector3(-3 + i * 3, 0, 3.5)
	p.kit.use_special()
	await frames(50)
	p.aim_point = zs[1].position
	p.kit._next = 2
	p.kit.use_technique()
	await frames(18)
	await _shot(dir + "/45_elimar_open_bar.png")
	# Mister: placa + arrasta pra cima
	w = await _photo_game("mister", 0)
	_freeze_all()
	p = w.local_player
	c = w._cell_center(Vector2i(20, 6))
	p.position = c
	zs = _zombies()
	for i in 4:
		zs[i].position = c + Vector3.FORWARD.rotated(Vector3.UP, i * 1.5 + 0.3) * 3.0
	p.aim_point = c + Vector3(-4, 0, 3)
	p.kit.use_technique()
	p.kit.seguidores = 6
	await frames(5)
	p.kit.use_special()
	await frames(30)
	await _shot(dir + "/46_mister_arrasta_pra_cima.png")
	# Capítulo 6: entrada, monstros novos, emboscada, Coveiro
	w = await _photo_game("tatame", _ci("cap6"))
	p = w.local_player
	await frames(20)
	await _shot(dir + "/47_cap6_entrada.png")
	_freeze_all()
	c = w._cell_center(Vector2i(22, 22))
	p.position = c + Vector3(0, 0, 5)
	p._invuln = 999.0
	var row := ["rastejante", "carnical", "morcego", "inchado", "lamentadora", "olho", "armadura", "cova"]
	for i in row.size():
		var m: Array = _bring(row[i], c + Vector3(-9 + i * 2.6, 0, 0))
		for e in m:
			e.buried = false
			e.rotation.y = 0.0
			e.rotation.y = PI # de frente pra câmera
	await frames(20)
	await _shot(dir + "/48_monstros_novos.png")
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_boss():
			e.position = Vector3(0, 0, -300)
	await frames(3)
	var spot: Vector3 = w._ambushes[1]
	p.position = spot
	await get_tree().create_timer(0.75).timeout
	_freeze_all()
	await frames(2)
	await _shot(dir + "/49_emboscada.png")
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_boss():
			e.queue_free()
	var boss: Node3D = w.boss
	p.position = boss.position + Vector3(-6, 0, 1)
	boss._target = p
	boss.aggro = true
	boss.enraged = true
	boss._open_graves()
	boss.set_physics_process(true)
	await get_tree().create_timer(0.6).timeout
	await _shot(dir + "/50_coveiro_covas.png")
	boss.set_physics_process(false)
	w.darkness(5.0)
	p.hp = p.max_hp * 0.15
	await get_tree().create_timer(1.0).timeout
	await _shot(dir + "/51_coveiro_escuridao_pouca_vida.png")
	_finish()

# ---------- Ilha da Fome (capítulos 7 e 8, monstros do ChatGPT) ----------

func _hit_player(p: Node3D) -> void:
	p._invuln = 0.0
	p.rolling = false

func _run_island() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = ["cap1", "cap2", "cap3", "cap4", "cap5", "cap6"]
	Net.choose_character("devorador")
	_old_cap7()
	_go("cap7")
	await frames(10)
	var w := _world()
	w._story_panel.visible = false
	check(w.chapter.get("id", "") == "cap7", "Capítulo 7 (Ilha da Fome) carrega")
	check(w.boss != null and w.boss.kind == "dono_despensa", "chefe do capítulo 7 é O Dono da Despensa")
	check(w.boss._slot.has_model() and str(w.boss._slot.model.scene_file_path).contains("mestre_despensa"), "chefe usa o modelo próprio do Mestre da Despensa")
	for k in ["catador", "faminto", "ladrao", "cozinheiro", "guardiao_despensa", "padeiro", "mimico"]:
		var list := _kind(k)
		check(list.size() > 0 and list[0]._slot.has_model(), "%s no mapa com o modelo do ChatGPT (%d)" % [k, list.size()])
	check(_kind("faminto").size() == 21, "Faminto anda em bando (7 pontos × dupla ×1,5 = 21) (%d)" % _kind("faminto").size())
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	var p: Node3D = w.local_player
	p.position = w_start()
	p.max_hp = 500.0
	p.hp = 500.0
	var far := p.position + Vector3(0, 0, -300)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.position = far
	for f in get_tree().get_nodes_in_group("food"):
		f.position = far + Vector3(0, 0, -20)
	var base: Vector3 = p.position + Vector3(4, 0, 0)
	# ----- Mímico: vira baú com uma maçã de isca na frente -----
	var mim: Node3D = _kind("mimico")[0]
	check(mim.disguised, "Mímico começa disfarçado de baú")
	mim.position = base + Vector3(3, 0, 6)
	mim.set_physics_process(true)
	await frames(3)
	check(mim._bait_done, "Mímico põe uma comida de isca")
	check(mim.disguised, "longe: continua disfarçado")
	mim.position = p.position + Vector3(2.5, 0, 0)
	await frames(3)
	check(not mim.disguised and mim.state == mim.State.WINDUP and mim.attack_name == "mordida", "perto: revela e prepara a mordida")
	_hit_player(p)
	var php: float = p.hp
	await get_tree().create_timer(0.6).timeout
	check(p.hp < php, "mordida do Mímico machuca (%.1f)" % (php - p.hp))
	mim.set_physics_process(false)
	mim.position = far
	for f in get_tree().get_nodes_in_group("food"):
		f.position = far + Vector3(0, 0, -20) # tira a isca do caminho
	p.position = w_start()
	# ----- Catador: pega a comida e foge; devolve quando morre -----
	var cat: Node3D = _kind("catador")[0]
	w.spawn_pickup("pizza", base + Vector3(0, 0, 2))
	await frames(3)
	cat.position = base + Vector3(0, 0, 4)
	cat.set_physics_process(true)
	var waited := 0
	while cat._sack == "" and waited < 180:
		await frames(1)
		waited += 1
	check(cat._sack == "pizza", "Catador pegou a pizza do chão")
	var d0: float = cat.position.distance_to(p.position)
	await get_tree().create_timer(0.5).timeout
	check(cat.position.distance_to(p.position) > d0, "e foge do jogador com o saco")
	var foods_before := get_tree().get_nodes_in_group("food").size()
	cat.take_hit(500.0, Vector3.RIGHT, 0.0, 1, {})
	await frames(4)
	check(get_tree().get_nodes_in_group("food").size() >= foods_before + 1, "morto, devolve a comida (%d → %d)" % [foods_before, get_tree().get_nodes_in_group("food").size()])
	# ----- Faminto: come e fica mais forte; matilha -----
	var fam: Node3D = _kind("faminto")[0]
	w.spawn_pickup("maca", base + Vector3(0, 0, -2))
	await frames(3)
	fam.position = base + Vector3(0, 0, -5)
	fam.set_physics_process(true)
	waited = 0
	while fam._fed <= 0 and waited < 180:
		await frames(1)
		waited += 1
	await frames(3)
	check(fam._fed > 0 and fam.aura == 2, "Faminto comeu: Fúria da Fome (brilho laranja)")
	check(fam._power_vs(p) >= 1.5, "com fome forte bate 50%% mais (%.2f)" % fam._power_vs(p))
	var fam2: Node3D = _kind("faminto")[1]
	fam2.position = fam.position + Vector3(1, 0, 0)
	check(fam._power_vs(p) > 1.7, "em grupo bate mais ainda (%.2f)" % fam._power_vs(p))
	fam.set_physics_process(false)
	fam.position = far
	fam2.position = far
	# ----- Ladrão: rouba cargas do Devorador e devolve quando morre -----
	var lad: Node3D = _kind("ladrao")[0]
	p.kit.charges = 5
	lad.position = p.position + Vector3(3.5, 0, 0)
	lad._dash_dir = Vector3(-1, 0, 0)
	lad.attack_name = "roubar"
	_hit_player(p)
	lad._attack()
	lad.set_physics_process(true)
	await get_tree().create_timer(0.5).timeout
	check(lad._sack == "pizza" and p.kit.charges == 3, "Ladrão roubou 2 cargas (%d) e fugiu com a comida" % p.kit.charges)
	foods_before = get_tree().get_nodes_in_group("food").size()
	lad.take_hit(500.0, Vector3.RIGHT, 0.0, 1, {})
	await frames(4)
	check(get_tree().get_nodes_in_group("food").size() >= foods_before + 1, "morto, devolve a comida roubada")
	# ----- Cozinheiro: Chuva de Pratos -----
	var coz: Node3D = _kind("cozinheiro")[0]
	coz.position = p.position + Vector3(6, 0, 0)
	coz._target = p
	coz.attack_name = "chuva"
	coz._attack()
	check(coz._marks.size() >= 3, "Chuva de Pratos marca o chão (%d pratos)" % coz._marks.size())
	_hit_player(p)
	php = p.hp
	coz.set_physics_process(true)
	await get_tree().create_timer(0.8).timeout
	check(p.hp < php, "prato cai em quem fica parado (%.1f)" % (php - p.hp))
	coz.set_physics_process(false)
	coz.position = far
	# ----- Guardião da Despensa: guarda que quebra -----
	var gd: Node3D = _kind("guardiao_despensa")[0]
	gd.position = p.position + Vector3(1.8, 0, 0)
	gd.rotation.y = atan2(1.0, 0.0)
	gd.hp = 300.0
	gd.max_hp = 300.0
	var hp0: float = gd.hp
	gd.take_hit(10.0, Vector3(1, 0, 0), 0.0, 1, {})
	check(is_equal_approx(hp0 - gd.hp, 10.0 * 0.25 * 0.82), "Guardião bloqueia de frente, e ainda tem 18%% de defesa (%.2f)" % (hp0 - gd.hp))
	for k in 3:
		gd.take_hit(10.0, Vector3(1, 0, 0), 0.0, 1, {})
	check(gd._guard_broken > 0 and gd._stun > 0, "depois de apanhar muito, a guarda quebra (tonto)")
	hp0 = gd.hp
	gd.take_hit(10.0, Vector3(1, 0, 0), 0.0, 1, {})
	check(is_equal_approx(hp0 - gd.hp, 8.2), "guarda quebrada: entra tudo (menos a defesa)")
	gd.position = far
	# ----- Arremessador de Pães -----
	var pad: Node3D = _kind("padeiro")[0]
	pad.position = p.position + Vector3(7, 0, 0)
	pad._target = p
	pad.attack_name = "arremesso"
	pad._attack()
	check(pad._marks.size() == 1, "pão marca o chão antes de explodir")
	pad.position = far
	# ----- Comida falsa -----
	_hit_player(p)
	php = p.hp
	w.spawn_pickup("falsa", p.position + Vector3(0.3, 0, 0))
	await get_tree().create_timer(0.3).timeout
	check(p.hp < php, "comida falsa do Cozinheiro machuca")
	# ----- Chefe: guarda grande e chuva -----
	var boss: Node3D = w.boss
	boss.position = p.position + Vector3(6, 0, 0)
	boss._target = p
	boss.attack_name = "chuva"
	boss._attack()
	check(boss._marks.size() == 3, "Chuva do Banquete: 3 pratos em cada personagem (%d)" % boss._marks.size())
	check(boss.stats.get("escudo_temporario", false), "Mestre da Despensa: escudo só na hora do Escudo da Despensa")
	await frames(2)

	# ================= Capítulo 8 =================
	Net.return_to_lobby()
	await frames(3)
	Data.completed.append("cap7")
	Net.choose_character("tatame")
	_go("cap8")
	await frames(10)
	w = _world()
	w._story_panel.visible = false
	check(w.chapter.get("id", "") == "cap8", "Capítulo 8 (Floresta da Competição) carrega")
	check(w.boss != null and w.boss.kind == "campeao", "chefe do capítulo 8 é O Campeão da Arena")
	for k in ["corredor", "armadilhador", "desafiador", "gladiador", "apoiador", "atirador"]:
		var list := _kind(k)
		check(list.size() > 0 and list[0]._slot.has_model(), "%s no mapa com o modelo do ChatGPT (%d)" % [k, list.size()])
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	p = w.local_player
	p.position = w_start()
	p.max_hp = 500.0
	p.hp = 500.0
	far = p.position + Vector3(0, 0, -300)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.position = far
	# ----- Armadilhador -----
	var arm: Node3D = _kind("armadilhador")[0]
	arm.position = p.position + Vector3(6, 0, 0)
	arm._leap_to = p.position + Vector3(2, 0, 0)
	arm.attack_name = "armadilha"
	arm._attack()
	await frames(2)
	check(w.in_zone("espinhos", p.position + Vector3(2, 0, 0)), "Armadilhador deixa espinhos no chão")
	_hit_player(p)
	php = p.hp
	p.position += Vector3(2, 0, 0)
	await get_tree().create_timer(0.3).timeout
	check(p.hp < php and p._slow_time > 0, "pisou: dano + lento")
	check(not w.in_zone("espinhos", p.position), "a armadilha some depois de disparar")
	arm.position = far
	# ----- Desafiador -----
	var des: Node3D = _kind("desafiador")[0]
	des.position = p.position + Vector3(3, 0, 0)
	des._target = p
	des.attack_name = "desafio"
	des._attack()
	check(des._duel_time > 0 and des._duel_target == p, "Desafiador chama pro duelo")
	check(des._power_vs(p) >= 1.5 and des._island_speed() > 1.2, "no duelo fica mais forte e rápido")
	des.set_physics_process(true)
	await frames(3)
	check(des.aura == 3, "brilho dourado no duelo")
	des.take_hit(des.max_hp * 0.6, Vector3.RIGHT, 0.0, 1, {}) # com a defesa da ficha (12%)
	await frames(3)
	check(des._duel_time <= 0, "apanhou muito: desiste do duelo")
	des.set_physics_process(false)
	des.position = far
	# ----- Apoiador -----
	var apo: Node3D = _kind("apoiador")[0]
	var cor: Node3D = _kind("corredor")[0]
	apo.position = p.position + Vector3(6, 0, 4)
	cor.position = apo.position + Vector3(2, 0, 0)
	apo.attack_name = "incentivo"
	apo._attack()
	check(cor._buffed > 0 and apo._buffed > 0, "Grito de Incentivo fortalece quem está perto")
	check(cor._power_vs(p) >= 1.4, "incentivado bate 40% mais")
	apo.position = far
	# ----- Corredor -----
	cor._buffed = 0.0
	cor.position = p.position + Vector3(5, 0, 0)
	cor._dash_dir = Vector3(-1, 0, 0)
	cor.attack_name = "investida"
	_hit_player(p)
	php = p.hp
	cor._attack()
	cor.set_physics_process(true)
	await get_tree().create_timer(0.5).timeout
	check(p.hp < php and cor._combo >= 1, "Investida Frenética acerta e emenda golpes")
	cor.set_physics_process(false)
	cor.position = far
	# ----- Atirador -----
	var ati: Node3D = _kind("atirador")[0]
	ati.position = p.position + Vector3(8, 0, 0)
	ati._dash_dir = Vector3(-1, 0, 0)
	ati.attack_name = "flecha"
	_hit_player(p)
	ati._attack()
	await get_tree().create_timer(0.8).timeout
	check(p._poison_left > 0, "Flecha Venenosa envenena")
	ati.position = far
	# ----- Gladiador -----
	var gla: Node3D = _kind("gladiador")[0]
	gla.position = p.position + Vector3(2, 0, 0)
	gla.rotation.y = atan2(1.0, 0.0)
	gla._target = p
	gla.attack_name = "golpe"
	_hit_player(p)
	php = p.hp
	gla._attack()
	await frames(3)
	check(p.hp < php, "Golpe Devastador em arco acerta na frente")
	gla.hp = gla.max_hp * 0.3
	w.spawn_pickup("hamburguer", gla.position + Vector3(0, 0, 3))
	await frames(3)
	gla.set_physics_process(true)
	var hpg: float = gla.hp
	await get_tree().create_timer(1.5).timeout
	check(gla.hp > hpg, "Gladiador ferido vai comer e se cura")
	gla.set_physics_process(false)
	gla.position = far
	# ----- Campeão: Combate Supremo e cansaço -----
	var camp: Node3D = w.boss
	camp.position = p.position + Vector3(2.5, 0, 0)
	camp._target = p
	camp._supremos = 1
	camp.attack_name = "supremo"
	_hit_player(p)
	php = p.hp
	camp._attack()
	await frames(3)
	check(p.hp < php, "Combate Supremo acerta em volta")
	check(camp._stun > 1.0, "depois do Supremo o Campeão fica CANSADO")
	check(camp._slot.model.scale.x > 1.3, "Campeão usa o modelo maior")
	_finish()

## Mestre da Despensa ao lado dos mobs do Ato 1 (tamanho).
func _run_size_photo() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	Net.choose_character("tatame")
	var w: Node3D = await _photo_game("tatame", _old_cap7())
	var p: Node3D = w.local_player
	await frames(20)
	_freeze_all()
	p._invuln = 999.0
	var c: Vector3 = w._cell_center(Vector2i(40, 22))
	var kinds := ["catador", "faminto", "ladrao", "cozinheiro", "guardiao_despensa", "padeiro", "mimico"]
	for k in kinds:
		w.spawn_enemy(k, c + Vector3(0, 0, -40), 1.0)
	var b: Node3D = w.spawn_enemy("dono_despensa", c + Vector3(7.5, 0, 0), 1.0)
	await frames(5)
	_freeze_all()
	b.position = c + Vector3(2.0, 0, -3.5)
	b.rotation.y = 0.0
	b.set_physics_process(false)
	_line_up(kinds, c + Vector3(-1.5, 0, 0), 1.7)
	p.position = c + Vector3(-8.0, 0, 0)
	await frames(30)
	await _shot(dir + "/tamanho_mestre.png")
	check(b._slot.model.scale.x > 1.4 and b._slot.model.scale.x < 1.6, "Mestre da Despensa maior que os mobs (escala %.2f)" % b._slot.model.scale.x)
	# os dois guardiões lado a lado, com um mob comum e o herói
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != b:
			e.queue_free()
	var mc: Node3D = w.spawn_enemy("mestre_competicoes", c + Vector3(0, 0, -40), 1.0)
	var g: Node3D = w.spawn_enemy("gladiador", c + Vector3(0, 0, -44), 1.0)
	await frames(5)
	_freeze_all()
	for e2 in [b, mc, g]:
		e2.set_physics_process(false)
		e2.rotation.y = PI # de frente pra câmera
	b.position = c + Vector3(-3.4, 0, 1.0)
	mc.position = c + Vector3(3.2, 0, 1.0)
	g.position = c + Vector3(-0.1, 0, 2.2)
	p.position = c + Vector3(-1.2, 0, 3.6)
	await frames(30)
	await _shot(dir + "/tamanho_guardioes.png")
	mc._slot.play_once("grito")
	b._slot.play_once("pancada")
	await get_tree().create_timer(0.3).timeout
	await _shot(dir + "/tamanho_guardioes_golpe.png")
	check(mc._slot.model.scale.y > b._slot.model.scale.y, "Mestre das Competições maior que o da Despensa")
	_finish()

## Os 7 mobs do Ato 2 lado a lado (e de novo no meio da habilidade de cada um).
func _run_act2_mobs_photo() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	Net.choose_character("tatame")
	var w: Node3D = await _photo_game("tatame", _old_cap7())
	var p: Node3D = w.local_player
	await frames(20)
	_freeze_all()
	p._invuln = 999.0
	var c: Vector3 = w._cell_center(Vector2i(40, 22))
	var kinds := ["corredor", "armadilhador", "atirador", "desafiador", "apoiador", "gladiador", "campeao_arena"]
	var hab := ["investida", "armadilha", "flecha", "desafio", "incentivo", "golpe", "supremo"]
	for k in kinds:
		var e: Node3D = w.spawn_enemy(k, c + Vector3(0, 0, -40), 1.0)
		check(e != null and e._slot.has_model() and str(e._slot.model.scene_file_path).ends_with(k + ".tscn"), "%s tem o modelo novo" % k)
	await frames(5)
	_freeze_all()
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.kind in kinds:
			e.queue_free()
	for it in get_tree().get_nodes_in_group("pickups"):
		it.queue_free()
	await frames(2)
	_line_up(kinds, c + Vector3(0.0, 0, 0), 2.3)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.rotation.y = PI # de frente pra câmera
		if e._bar:
			e._bar.visible = false
	p.position = c + Vector3(0, 0, 30)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 40.0
	cam.global_position = c + Vector3(0, 4.2, 15.0)
	cam.look_at(c + Vector3(0, 1.2, 0))
	cam.make_current()
	await frames(30)
	await _shot(dir + "/mobs_ato2.png")
	for i in kinds.size():
		var e: Node3D = _kind(kinds[i])[0]
		check(e._slot.has_state(hab[i]) or e._slot.has_state("atacar"), "%s tem animação de %s" % [kinds[i], hab[i]])
		e._slot.play_once(hab[i])
	await get_tree().create_timer(0.25).timeout
	await _shot(dir + "/mobs_ato2_habilidades.png")
	_finish()

## Ato 3: os 7 mobs do coliseu e o Clone do Devorador (gigante e gordo) nas 3 fases, ao lado do Mestre das Competições.
func _run_lista_hab() -> void:
	var H = preload("res://scripts/kits/habilidades.gd")
	var f := FileAccess.open(OS.get_cmdline_user_args()[-1], FileAccess.WRITE)
	for c in Data.CHARACTER_ORDER:
		if not Data.is_playable(c):
			continue
		for id in H.todas(c):
			f.store_line("%s\t%s\t%s\t%s\t%s" % [c, id, H.nome(c, id), H.categoria(c, id), H.desc(c, id).replace("\n", " ")])
	f.close()
	_finish()

## Fade cruzado da música: trocando no meio do fade, nenhum volume pode dar salto (> 3 dB por quadro).
func _run_musica_fade() -> void:
	Som.music("exploracao")
	await get_tree().create_timer(1.6).timeout
	var pior := 0.0
	var a0: float = Som._music.volume_db
	var b0: float = Som._music_b.volume_db
	var trocas := [["combate", 0.5], ["chefe_final", 0.4], ["cemiterio", 1.6], ["exploracao", 0.2], ["combate", 2.0]]
	for tr in trocas:
		var antes_a: float = Som._music.volume_db # quem está mais alto antes da troca
		Som.music(tr[0])
		var t := 0.0
		while t < tr[1]:
			await get_tree().process_frame
			t += get_process_delta_time()
		# soma de potência das duas tocando: não pode cair mais que 6 dB do alvo nem estourar
		var la := db_to_linear(Som._music.volume_db) if Som._music.playing else 0.0
		var lb := db_to_linear(Som._music_b.volume_db) if Som._music_b.playing else 0.0
		var soma := linear_to_db(sqrt(la * la + lb * lb) + 1e-9)
		print("[fade] %s: soma %.1f dB (alvo %.1f)" % [tr[0], soma, linear_to_db(Som._alvo_lin())])
		pior = maxf(pior, absf(soma - linear_to_db(Som._alvo_lin())))
	check(pior < 6.5, "fade cruzado sem buraco nem estouro (pior desvio %.1f dB)" % pior)
	check(Som._music.playing and Som._music.stream != null, "música certa tocando no fim")
	_finish()

## Quais habilidades não tocam som nenhum (nem na hora nem até 1,3 s depois).
func _run_sons_hab() -> void:
	var H = preload("res://scripts/kits/habilidades.gd")
	var out := FileAccess.open(OS.get_cmdline_user_args()[-1], FileAccess.WRITE)
	Itens.reset_for_tests()
	Net.start_solo()
	for c in Data.CHARACTER_ORDER:
		if not Data.is_playable(c):
			continue
		Net.choose_character(c)
		var w: Node3D = await _photo_game(c, _old_cap7())
		var p: Node3D = w.local_player
		p._invuln = 9999.0
		await frames(10)
		for id in H.todas(c):
			for e in get_tree().get_nodes_in_group("enemies"):
				e.queue_free()
			await frames(2)
			var alvo = w.spawn_enemy("boneco", p.position + p.aim_dir * 3.0, 1.0)
			if c == "ceo" and "moedas" in p.kit:
				p.kit.moedas = 999
			if "charges" in p.kit:
				p.kit.charges = 10
			p.kit.tech_cd = 0.0
			p.kit.special_cd = 0.0
			p.kit.slot_cd.clear()
			p.hp = p.max_hp
			await frames(2)
			var antes: int = Som.tocados
			var cd0: float = H.cooldown(p.kit, id)
			p.kit._using = id
			match id:
				"tecnica": p.kit.use_technique()
				"especial": p.kit.use_special()
				_: H.use(p.kit, id)
			p.kit._using = ""
			var na_hora: int = Som.tocados - antes
			var usou: bool = H.cooldown(p.kit, id) > cd0
			await get_tree().create_timer(2.6).timeout
			out.store_line("%s\t%s\t%d\t%d\t%s" % [c, id, na_hora, Som.tocados - antes, "usou" if usou else "nao"])
			out.flush()
	out.close()
	_finish()

## Fotos das partículas: rolada, golpe, morte de monstro, explosão, nível.
func _run_particulas_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	Net.choose_character("devorador")
	var w: Node3D = await _photo_game("devorador", _old_cap7())
	var p: Node3D = w.local_player
	await frames(20)
	p._invuln = 999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await frames(10)
	p.start_roll(Vector3.RIGHT)
	await get_tree().create_timer(0.16).timeout
	await _shot(dir + "/fx_1_rolada.png")
	await get_tree().create_timer(0.6).timeout
	var e = w.spawn_enemy("faminto", p.position + Vector3(2.5, 0, 0), 1.0)
	await frames(10)
	_freeze_all()
	w.fx_text(e.position, "6", Color(1, 0.9, 0.4))
	await get_tree().create_timer(0.08).timeout
	await _shot(dir + "/fx_2_acerto.png")
	e._apply_damage(999.0, Color.WHITE)
	if e.hp <= 0 and not e._dead:
		e._die()
	await get_tree().create_timer(0.15).timeout
	await _shot(dir + "/fx_3_morte.png")
	w.fx_named("explosao", p.position + Vector3(-3, 0, 0), 2.5, Color(1, 0.5, 0.2), 0.5)
	w.fx_named("joelho_cratera", p.position + Vector3(3, 0, 2), 3.0, Color(0.7, 0.8, 1), 0.5)
	await get_tree().create_timer(0.15).timeout
	await _shot(dir + "/fx_4_explosao_onda.png")
	await get_tree().create_timer(1.0).timeout
	p.level_tick += 1
	p.tech_tick += 1
	await get_tree().create_timer(0.25).timeout
	await _shot(dir + "/fx_5_nivel.png")
	_finish()

func _run_act3_photo() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	Net.choose_character("tatame")
	var w: Node3D = await _photo_game("tatame", _old_cap7())
	var p: Node3D = w.local_player
	await frames(20)
	_freeze_all()
	p._invuln = 999.0
	var c: Vector3 = w._cell_center(Vector2i(40, 22))
	var kinds := ["sentinela", "escudeiro", "arremessador", "garcom", "carrasco", "vigia", "campeao_coliseu"]
	var hab := ["estocada", "escudo", "panela", "cura", "corte", "disparo", "investida"]
	for k in kinds:
		w.spawn_enemy(k, c + Vector3(0, 0, -40), 1.0)
	await frames(5)
	_freeze_all()
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.kind in kinds:
			e.queue_free()
	await frames(2)
	_line_up(kinds, c, 2.3)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.rotation.y = PI
		if e._bar:
			e._bar.visible = false
	p.position = c + Vector3(0, 0, 30)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 40.0
	cam.global_position = c + Vector3(0, 4.2, 15.0)
	cam.look_at(c + Vector3(0, 1.2, 0))
	cam.make_current()
	await frames(30)
	await _shot(dir + "/mobs_ato3.png")
	for i in kinds.size():
		var e: Node3D = _kind(kinds[i])[0]
		e._slot.play_once(hab[i] if e._slot.has_state(hab[i]) else "atacar")
	await get_tree().create_timer(0.25).timeout
	await _shot(dir + "/mobs_ato3_habilidades.png")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await frames(2)
	# o Clone (fase 1) ao lado do Mestre das Competições e do herói
	var cl: Node3D = w.spawn_enemy("clone_devorador", c + Vector3(0, 0, -40), 1.0)
	var mc: Node3D = w.spawn_enemy("mestre_competicoes", c + Vector3(0, 0, -50), 1.0)
	await frames(5)
	_freeze_all()
	for e2 in [cl, mc]:
		e2.set_physics_process(false)
		e2.rotation.y = PI
		if e2._bar:
			e2._bar.visible = false
	cl.position = c + Vector3(2.5, 0, -1.0)
	mc.position = c + Vector3(-4.5, 0, 0.5)
	p.position = c + Vector3(-1.5, 0, 3.0)
	p.rotation.y = 0.0
	cam.fov = 45.0
	cam.global_position = c + Vector3(0, 5.0, 19.0)
	cam.look_at(c + Vector3(0, 3.0, 0))
	await frames(30)
	await _shot(dir + "/clone_fase1.png")
	cl._clone_visual(2)
	cl._slot.play_once("marca_rival")
	await get_tree().create_timer(0.5).timeout
	await _shot(dir + "/clone_fase2.png")
	cl._clone_visual(3)
	w.arena_tingida(true)
	cl._slot.play_once("digestao")
	await get_tree().create_timer(1.6).timeout
	await _shot(dir + "/clone_fase3.png")
	check(cl._slot.model.scale.y * 3.19 > 6.5, "Clone gigante na foto")
	_finish()

func _line_up(kinds: Array, center: Vector3, gap: float) -> void:
	for i in kinds.size():
		var list := _kind(kinds[i])
		if list.is_empty():
			continue
		var e: Node3D = list[0]
		e.disguised = false
		e.position = center + Vector3(-gap * (kinds.size() - 1) / 2.0 + i * gap, 0, 0)
		e.rotation.y = 0.0
		e.set_physics_process(false)

func _run_island_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Data.completed = ["cap1", "cap2", "cap3", "cap4", "cap5", "cap6", "cap7"]
	Net.start_solo()
	Net.choose_character("elimar")
	var w: Node3D = await _photo_game("elimar", _old_cap7())
	var p: Node3D = w.local_player
	await frames(20)
	await _shot(dir + "/60_cap7_praia.png")
	_freeze_all()
	p._invuln = 999.0
	var c: Vector3 = w._cell_center(Vector2i(40, 22))
	p.position = c + Vector3(0, 0, 5)
	_line_up(["catador", "faminto", "ladrao", "cozinheiro", "guardiao_despensa", "padeiro", "mimico"], c, 2.4)
	await frames(30)
	await _shot(dir + "/61_ato1_monstros.png")
	var coz: Node3D = _kind("cozinheiro")[0]
	coz._target = p
	coz.attack_name = "chuva"
	coz._attack()
	var gd: Node3D = _kind("guardiao_despensa")[0]
	gd.aura = 0
	await get_tree().create_timer(0.5).timeout
	await _shot(dir + "/62_chuva_de_pratos.png")
	# Mímico disfarçado com a isca
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_boss():
			e.position = Vector3(0, 0, -300)
	var mim: Node3D = _kind("mimico")[1]
	mim.position = c + Vector3(2, 0, 0)
	mim.disguised = true
	mim._bait_done = false
	mim.set_physics_process(true)
	await frames(3)
	mim.set_physics_process(false)
	p.position = c + Vector3(-3, 0, 3)
	await frames(30)
	await _shot(dir + "/63_mimico_disfarcado.png")
	# Chefe do Ato 1
	var boss: Node3D = w.boss
	p.position = boss.position + Vector3(-7, 0, 1)
	boss._target = p
	boss.aggro = true
	boss.attack_name = "chuva"
	boss._attack()
	await get_tree().create_timer(0.5).timeout
	await _shot(dir + "/64_dono_da_despensa.png")
	# ----- Capítulo 8 -----
	w = await _photo_game("raquetador", _ci("cap8"))
	p = w.local_player
	await frames(20)
	await _shot(dir + "/65_cap8_floresta.png")
	_freeze_all()
	p._invuln = 999.0
	c = w._cell_center(Vector2i(45, 24))
	p.position = c + Vector3(0, 0, 5)
	_line_up(["corredor", "armadilhador", "desafiador", "gladiador", "apoiador", "atirador"], c, 2.6)
	var apo: Node3D = _kind("apoiador")[0]
	apo.attack_name = "incentivo"
	apo._attack()
	for e in get_tree().get_nodes_in_group("enemies"):
		e._island_tick(0.01)
	await frames(30)
	await _shot(dir + "/66_ato2_monstros.png")
	var arm: Node3D = _kind("armadilhador")[0]
	for k in 3:
		arm._leap_to = p.position + Vector3(-3 + k * 3, 0, 2.5)
		arm.attack_name = "armadilha"
		arm._attack()
	var ati: Node3D = _kind("atirador")[0]
	ati._dash_dir = (p.position - ati.position).normalized()
	ati.attack_name = "flecha"
	Net.call_all(ati, "_fx_line", [ati._dash_dir, 14.0, 0.25, 1.0, Color(0.6, 1, 0.2, 0.35), false])
	await frames(20)
	await _shot(dir + "/67_armadilhas_e_mira.png")
	boss = w.boss
	p.position = boss.position + Vector3(-5, 0, 1)
	boss._target = p
	boss.aggro = true
	boss.enraged = true
	boss._supremos = 1
	boss._start_windup("supremo", 0.93)
	Net.call_all(w, "fx_named", ["campeao_supremo_aviso", boss.position, 3.8, Color(1, 0.2, 0.1, 0.5), 0.93])
	await get_tree().create_timer(0.5).timeout
	await _shot(dir + "/68_campeao_da_arena.png")
	_finish()

## Fotos da v9: monstros dos capítulos 1 a 3 remodelados e os personagens novos do ChatGPT.
func _run_v9_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Data.completed = ["cap1", "cap2"]
	Net.start_solo()
	Net.choose_character("eclipse")
	var w: Node3D = await _photo_game("eclipse", _ci("cap3"))
	var p: Node3D = w.local_player
	await frames(10)
	_freeze_all()
	p._invuln = 999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_boss():
			e.position = Vector3(0, 0, -300)
	var c: Vector3 = p.position + Vector3(2, 0, 2.5)
	var row := ["aranha", "zumbi", "arqueiro", "ninho", "bruto"]
	for i in row.size():
		var e: Node3D = w.spawn_enemy(row[i], c + Vector3(-6 + i * 3, 0, 0), 1.0)
		await frames(2)
		e.set_physics_process(false)
		e.rotation.y = PI
	await frames(30)
	await _shot(dir + "/70_monstros_cap1_cap3.png")
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_boss():
			e.position = Vector3(0, 0, -300)
	for i in 3:
		var b: Node3D = w.spawn_enemy(["chefe", "coroado", "matriarca"][i], c + Vector3(-7 + i * 6.5, 0, 0), 1.0)
		await frames(2)
		b.set_physics_process(false)
		b.rotation.y = PI
	w.boss.position = Vector3(0, 0, -300)
	p.position += Vector3(0, 0, -1)
	w.local_player.position = c + Vector3(-1, 0, -3)
	await frames(30)
	await _shot(dir + "/71_chefes_cap1_cap3.png")
	# personagens com modelo do ChatGPT
	for e in get_tree().get_nodes_in_group("enemies"):
		e.position = Vector3(0, 0, -300)
	var d := Prog.of("eclipse")
	d["nivel"] = 16
	d["pontos"] = 4
	d["forca"] = 5
	d["vida"] = 3
	d["velocidade"] = 2
	d["recarga"] = 1
	Prog.changed.emit("eclipse")
	w.local_player._apply_progress(true)
	w.melhorias_panel._window.visible = true
	await frames(10)
	await _shot(dir + "/72_arvore_de_habilidades.png")
	w.melhorias_panel._window.visible = false
	w.dev_panel._window.visible = true
	w.dev_panel._update_texts()
	await frames(10)
	await _shot(dir + "/73_menu_desenvolvedor.png")
	Prog._data.erase("eclipse")
	_finish()

# ---------- v9: vida por personagem, árvore de habilidades, menu de desenvolvedor, modelos e sons ----------
func _run_v9() -> void:
	Itens.reset_for_tests()
	Dev.reset()
	for id in Prog.VIDA_BASE:
		Prog._data.erase(id)
	# --- vida de cada personagem ---
	check(Prog.max_hp("devorador") > Prog.max_hp("tatame") and Prog.max_hp("tatame") > Prog.max_hp("eclipse") and Prog.max_hp("eclipse") > Prog.max_hp("palito"),
		"vida diferente por personagem: Devorador %.0f > Tatame %.0f > Eclipse %.0f > Palito %.0f" % [Prog.max_hp("devorador"), Prog.max_hp("tatame"), Prog.max_hp("eclipse"), Prog.max_hp("palito")])
	for id in Data.CHARACTERS:
		if Data.CHARACTERS[id].get("jogavel", false):
			check(Prog.VIDA_BASE.has(id), "%s tem vida própria" % id)
			check(ResourceLoader.exists("res://assets/sons/golpe_%s_a.ogg" % id) or id == "raquetador", "%s tem som de golpe próprio" % id)
	var d := Prog.of("devorador")
	d["nivel"] = 11
	check(is_equal_approx(Prog.max_hp("devorador"), 30.0 + 1.2 * 10), "nível 11: Devorador com %.0f de vida" % Prog.max_hp("devorador"))
	check(is_equal_approx(Prog.damage_mult("devorador"), 1.15), "nível 11: +15%% de dano sozinho (%.3f)" % Prog.damage_mult("devorador"))
	# --- árvore ---
	d["pontos"] = 20
	check(Prog.upgrade("devorador", "velocidade") and Prog.upgrade("devorador", "recarga"), "nível 11: Velocidade e Recarga liberadas")
	check(not Prog.upgrade("devorador", "critico") and not Prog.unlocked("devorador", "critico"), "Golpe Crítico trancado até o nível 15")
	check(is_equal_approx(Prog.speed_mult("devorador"), 1.04) and is_equal_approx(Prog.cooldown_speed("devorador"), 1.07), "Velocidade +4%% e Recarga +7%%")
	d["nivel"] = 20
	for i in 6:
		Prog.upgrade("devorador", "critico")
	check(is_equal_approx(Prog.crit_chance("devorador"), 0.3), "6 pontos em Crítico: 30%% de chance")
	check(Prog.upgrade("devorador", "folego") and is_equal_approx(Prog.revive_bonus("devorador"), 0.15), "Segundo Fôlego no nível 20")
	Prog.reset_points("devorador")
	check(int(Prog.of("devorador")["pontos"]) == 20, "redistribuir devolve os pontos dos ramos novos também")
	Prog._data.erase("devorador")

	# --- no jogo ---
	Net.start_solo()
	Net.choose_character("devorador")
	Net.start_game(0)
	await frames(10)
	var w := _world()
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	check(is_equal_approx(p.max_hp, 30.0) and is_equal_approx(p.hp, 30.0), "Devorador entra com 30 de vida (%.0f)" % p.max_hp)
	# modelos novos dos capítulos 1 a 3
	for k in ["zumbi", "arqueiro", "aranha", "bruto", "ninho", "chefe", "matriarca", "coroado"]:
		check(ResourceLoader.exists("res://assets/monstros/%s/%s.glb" % [k, k]), "modelo novo: %s" % k)
	var z: Node3D = _kind("zumbi")[0]
	check(z._slot.has_model() and not z._placeholder.visible, "zumbi usa o modelo novo no jogo")
	check(w.boss._slot.has_model(), "Guardião usa o modelo novo no jogo")
	for c in ["eclipse", "elimar", "joelho", "mister", "prompt"]:
		check(ResourceLoader.exists("res://assets/personagens/%s/%s.glb" % [c, c]), "modelo do ChatGPT: %s" % c)
	for m in ["carnical", "coveiro", "inchado", "morcego", "rastejante"]:
		check(ResourceLoader.exists("res://assets/monstros/%s/%s.glb" % [m, m]), "modelo do ChatGPT: %s" % m)
	# crítico
	Prog.of("devorador")["nivel"] = 15
	Prog.of("devorador")["critico"] = 6
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	z.hp = 999.0
	z.max_hp = 999.0
	var crits := 0
	for i in 40:
		var before: float = z.hp
		p.hit_enemy(z, 1.0, Vector3.RIGHT, 0.0)
		if before - z.hp > 1.9:
			crits += 1
	check(crits >= 4 and crits <= 24, "Golpe Crítico acontece às vezes (%d de 40)" % crits)
	Prog.of("devorador")["critico"] = 0
	Prog.of("devorador")["nivel"] = 1

	# --- menu de desenvolvedor ---
	var dev: Control = w.dev_panel
	check(dev != null and not dev.is_open(), "menu de desenvolvedor existe (fechado)")
	# a ordem dos nós no quadro varia: aperta de novo até o painel ver o aperto
	for i in 4:
		Input.action_press("dev")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("dev")
		await get_tree().process_frame
		if dev.is_open():
			break
	check(dev.is_open() and w.melhorias_open(), "F1 abre o menu (e trava o ataque)")
	dev._toggle_god()
	var hp0: float = p.hp
	p._invuln = 0
	p.take_damage(10.0, p.position + Vector3.FORWARD)
	p._lose_hp(5.0, Color.RED)
	check(p.hp == hp0, "invencível: não perde vida")
	dev._toggle_god()
	dev._cycle_damage()
	dev._cycle_damage()
	check(Dev.damage() == 5.0, "dano x5")
	z.hp = 999.0
	p.hit_enemy(z, 2.0, Vector3.RIGHT, 0.0)
	check(is_equal_approx(999.0 - z.hp, 10.0), "dano x5 vale no golpe (%.1f)" % (999.0 - z.hp))
	Dev.damage_level = 0
	var max0: float = p.max_hp
	dev._labels["vida"].pressed.emit()
	check(is_equal_approx(p.max_hp, max0 + 20.0), "+20 de vida máxima")
	dev._toggle_cd()
	p.kit.tech_cd = 10.0
	p.kit.tick(0.1)
	check(p.kit.tech_cd < 9.0, "sem recarga: a técnica volta rapidinho")
	dev._toggle_cd()
	dev._levels(5)
	check(Prog.nivel("devorador") == 6 and p.nivel == 6, "+5 níveis (nível %d)" % Prog.nivel("devorador"))
	dev._points()
	check(int(Prog.of("devorador")["pontos"]) >= 10, "+5 pontos")
	Itens.reset_for_tests()
	dev._item()
	var got := Itens.equipped("devorador").values().filter(func(it): return it is Dictionary and it.get("raridade", "") == "lendario").size() + Itens.bag().filter(func(it): return it.get("raridade", "") == "lendario").size()
	check(got == 1, "ganhou um equipamento lendário")
	dev._go_boss()
	check(p.position.distance_to(w.boss.position) < w.boss.radius + 6.0, "teleporta pro chefe")
	p.position = w_start()
	dev._kill_all()
	await frames(5)
	var alive := get_tree().get_nodes_in_group("enemies").filter(func(e): return is_instance_valid(e) and not e._dead and not e.is_boss()).size()
	check(alive == 0, "matar todos os monstros (%d sobraram)" % alive)
	dev._win()
	await get_tree().create_timer(2.0).timeout
	check(w._ended and "cap1" in Data.completed, "pular fase: vence o capítulo")
	Dev.reset()
	Prog._data.erase("devorador")
	_finish()

# ---------- v10: telas novas do menu (heróis e mapa do mundo) ----------
func _run_menu_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	var main := get_parent()
	var saved: Array = Data.completed.duplicate()
	Data.completed = ["cap1", "cap2", "cap3"]
	Net.start_solo()
	Net.choose_character("devorador")
	main.show_lobby()
	await frames(20)
	await _shot(dir + "/80_herois_devorador.png")
	Net.choose_character("raquetador")
	main._describe("raquetador")
	await frames(20)
	await _shot(dir + "/81_herois_raquetador.png")
	main.show_map()
	await frames(60)
	await _shot(dir + "/82_mapa.png")
	main._map.pick(0)
	await frames(30)
	await _shot(dir + "/83_mapa_tutorial.png")
	main._map.pick(6)
	await frames(30)
	await _shot(dir + "/84_mapa_trancado.png")
	main._map.pick(0)
	# card "Próximo capítulo": a Ilha da Fome com o boss final (Clone do Devorador) girando
	Data.completed = ["cap1"]
	main.show_title()
	await frames(40)
	await _shot(dir + "/79_menu_proximo_capitulo.png")
	Data.completed = ["cap1", "cap2", "cap3"]
	Data.tutorial = true
	Net.choose_character("devorador")
	Net.start_game(0)
	await frames(20)
	var w := _world()
	w._story_panel.visible = false
	await frames(10)
	w.tutorial._begin(1)
	await frames(10)
	await _shot(dir + "/85_tutorial_atacar.png")
	w.tutorial._begin(3)
	w.spawn_pickup("pizza", w.local_player.position + Vector3(3, 0, 1))
	await frames(20)
	await _shot(dir + "/86_tutorial_comida.png")
	Data.completed = saved
	_finish()

func _tut_wait(t: Control, want: int, label: String) -> void:
	for i in 120:
		if t.step >= want:
			break
		await frames(2)
	check(t.step >= want, "tutorial: %s (passo %d)" % [label, t.step])

func _run_menu_tests() -> void:
	var main := get_parent()
	var saved: Array = Data.completed.duplicate()
	var saved_tut := Data.tutorial
	Data.completed = []
	Net.start_solo()
	# --- tela de heróis ---
	main.show_lobby()
	await frames(5)
	var heroes: Control = main._heroes
	check(heroes != null and heroes._cards.size() == Data.CHARACTER_ORDER.size(), "tela de heróis com %d retratos" % Data.CHARACTER_ORDER.size())
	check(heroes.preview.slot != null and heroes.preview.slot.has_model(), "vitrine 3D mostra o modelo do personagem")
	heroes._cards["palito"].pressed.emit()
	await frames(3)
	check(Net.players[Net.my_id()]["personagem"] == "palito" and heroes.shown == "palito", "clicar no retrato escolhe o Palito")
	check(heroes._name.text == "PALITO FANTASMA" and heroes._abilities.get_child_count() == 5, "ficha mostra nome, passiva e os 3 espaços Q/R/E")
	check(heroes._tags["palito"].text == "VOCÊ", "marca quem escolheu")
	main._describe("devorador")
	check(heroes.shown == "devorador", "passar o mouse mostra outro herói")
	# --- mapa do mundo ---
	main.show_map()
	await frames(5)
	var map: Control = main._map
	check(map != null and map.canvas != null, "mapa do mundo abre")
	check(Fichas.monstros(Data.chapter(0)).any(func(e): return e[0] == "zumbi"), "mapa lista os monstros do capítulo")
	map.pick(1)
	await frames(2)
	check(Net.chapter_index == 0 and map._start.disabled, "capítulo trancado: não escolhe e não começa")
	check(map._boss_name.text.ends_with(": ???"), "chefe/guardião de capítulo trancado fica escondido (%s)" % map._boss_name.text)
	map.pick(0)
	await frames(2)
	check(map._tutorial.visible and not map._start.disabled, "Capítulo 1: opção de tutorial e botão de começar")
	Data.completed = ["cap1"]
	map.pick(1)
	await frames(2)
	check(Net.chapter_index == 1 and map._title.text.contains("Ilha da Fome") and map._boss_name.text.contains("Clone do Devorador"), "capítulo liberado: anfitrião escolhe a Ilha da Fome (%s · %s)" % [map._title.text, map._boss_name.text])
	check(map._number.text == "CAPÍTULO 1", "mapa mostra CAPÍTULO 1 na Ilha da Fome (%s)" % map._number.text)
	map._tutorial.button_pressed = false
	check(not Data.tutorial, "desligar o tutorial")
	map._tutorial.button_pressed = true
	map.pick(0)
	await frames(2)
	# --- tutorial ---
	Net.choose_character("devorador")
	map._start.pressed.emit()
	await frames(10)
	var w := _world()
	check(w != null and w.chapter_index == 0, "COMEÇAR MISSÃO abre o Capítulo 1")
	var t: Control = w.tutorial
	check(t != null, "tutorial ligado no Capítulo 1")
	w._story_panel.visible = false
	await frames(3)
	for i in 120: # com a máquina ocupada o _process do tutorial pode atrasar uns quadros de física
		if not t._base.is_empty() and t._card.visible:
			break
		await get_tree().process_frame
	var p: Node3D = w.local_player
	check(t._card.visible and t.step == 0 and t._title.text.contains("Ande"), "passo 1: andar")
	p.position += Vector3(5, 0, 0)
	await _tut_wait(t, 1, "andar 5 m")
	var zs := _kind("zumbi")
	for i in 2:
		zs[i]._apply_damage(zs[i].hp + 1, Color.WHITE)
	await _tut_wait(t, 2, "derrubar 2 monstros")
	p.rolls_left = 1
	p.start_roll(Vector3.RIGHT)
	await _tut_wait(t, 3, "rolar")
	p.eat_food(3)
	await _tut_wait(t, 4, "comer")
	check(t._title.text.contains("Barrigada"), "passo da técnica mostra a técnica do personagem (%s)" % t._title.text)
	p.kit.use_slot("q")
	await _tut_wait(t, 5, "técnica")
	t.skip()
	check(t.step == 6, "Enter pula a dica do especial")
	w.melhorias_panel._window.visible = true
	await _tut_wait(t, 7, "abrir a árvore")
	w.melhorias_panel._window.visible = false
	t.skip()
	await frames(2)
	check(t._marker.visible, "seta verde aponta o chefe")
	w._end_mission_later(true)
	await get_tree().create_timer(2.0).timeout
	check(t.done, "derrotar o chefe termina o tutorial")
	Net.return_to_lobby()
	await frames(3)
	Data.tutorial = false
	Net.start_game(0)
	await frames(10)
	check(_world().tutorial == null, "tutorial desligado não aparece")
	Data.tutorial = saved_tut
	Data.completed = saved
	_finish()

# ---------- v11: armas na mão, habilidades e itens de chefe ----------
func _run_v11_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	var main := get_parent()
	Itens.reset_for_tests()
	Net.start_solo()
	var looks := {"devorador": "chefe", "palito": "sombra", "eclipse": "coveiro", "joelho": "chefe", "raquetador": "sombra", "elimar": "coveiro"}
	var i := 0
	for id in looks:
		Itens.receive(id, Itens.make_unique(looks[id], 3))
		Net.choose_character(id)
		Net.start_game(0)
		await frames(15)
		var w := _world()
		w._story_panel.visible = false
		w.tutorial = null
		var p: Node3D = w.local_player
		await frames(10)
		w.set_process(false)
		p.set_physics_process(false)
		p.rotation.y = PI * 0.75
		w.camera.position = p.position + Vector3(2.6, 2.4, 3.2)
		w.camera.look_at(p.position + Vector3(0, 1.0, 0))
		await frames(5)
		await _shot(dir + "/9%d_arma_%s.png" % [i, id])
		if i == 0:
			for k in Itens.UNICOS:
				Itens.receive(id, Itens.make_unique(k, 2))
			w.itens_panel._window.visible = true
			w.itens_panel._refresh(id)
			await frames(5)
			await _shot(dir + "/96_itens.png")
			w.itens_panel._window.visible = false
			w.dev_panel._window.visible = true
			w.dev_panel.run("ajuda")
			w.dev_panel.run("nivel 12")
			w.dev_panel.run("item gigante")
			w.dev_panel._update_texts()
			await frames(5)
			await _shot(dir + "/97_comandos.png")
			w.dev_panel._window.visible = false
		i += 1
		Net.return_to_lobby()
		await frames(5)
	main.show_lobby()
	main._describe("palito")
	await frames(10)
	main._heroes._open_picker("r")
	await frames(10)
	await _shot(dir + "/98_escolher_habilidade.png")
	Itens.reset_for_tests()
	for id in looks:
		Prog._data.erase(id)
	Prog._save()
	_finish()

const Hab := preload("res://scripts/kits/habilidades.gd")

func _run_v11() -> void:
	Itens.reset_for_tests()
	Dev.reset()
	var saved_done: Array = Data.completed.duplicate()
	Data.completed = ["cap1"]
	for id in ["devorador", "palito"]:
		Prog._data.erase(id)
	# --- escolha de habilidades ---
	var lo := Hab.loadout("devorador")
	check(lo["q"] == "tecnica" and Hab.categoria("devorador", lo["r"]) == "defesa" and Hab.categoria("devorador", lo["e"]) == "controle", "padrão: uma de cada categoria (%s)" % str(lo))
	check(not Hab.choose("devorador", "q", "lanche") and Hab.choose("devorador", "r", "lanche") and not Hab.choose("devorador", "e", "granada"), "cada tecla só aceita a sua categoria (Q Dano, R Defesa, E Controle)")
	check(Hab.choose("devorador", "q", "meteoro") and Hab.choose("devorador", "q", "especial"), "sem regra de especial: forte entra na tecla da categoria")
	for c in Data.CHARACTER_ORDER:
		for k in ["q", "r", "e"]:
			check(not Hab.options(k, c).is_empty(), "%s tem opções no [%s]" % [c, k.to_upper()])
		for id in Hab.todas(c):
			if Hab.categoria(c, id) == "":
				check(false, "%s: %s sem categoria" % [c, id])
	check(Hab.nome("palito", "extra") == "Garras Gigantes" and Hab.nome("devorador", "extra") == "Arroto Trovão", "cada personagem tem a sua habilidade nova")
	for c in _herois_base():
		check(Hab.EXTRAS.has(c), "%s tem habilidade nova" % c)
	Hab.choose("devorador", "q", "granada")
	Hab.choose("devorador", "r", "escudo")
	Hab.choose("devorador", "e", "grito")
	check(preload("res://scripts/kits/devorador.gd").RODIZIO_COOLDOWN <= 35.0 and preload("res://scripts/kits/palito.gd").MANICURE_COOLDOWN <= 30.0, "especiais recarregam mais rápido")
	# --- no jogo ---
	Net.start_solo()
	Net.choose_character("devorador")
	_go("cap2")
	await frames(10)
	var w := _world()
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	await frames(3)
	check(w._abilities.text.contains("[Q] Bomba Caseira") and w._abilities.text.contains("[R] Pele de Pedra") and w._abilities.text.contains("[E] Grito de Guerra"), "HUD mostra as 3 habilidades (%s)" % w._abilities.text)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	var target: Node3D = get_tree().get_nodes_in_group("enemies")[0]
	target.hp = 500.0
	target.max_hp = 500.0
	p.position = target.position + Vector3(4, 0, 0)
	p.aim_point = target.position
	p.kit.use_slot("q")
	check(p.kit.slot_cd.get("granada", 0.0) > 5.0, "Bomba Caseira entra em recarga")
	await get_tree().create_timer(1.0).timeout
	check(target.hp < 500.0, "a bomba explode onde mirou (%.0f)" % target.hp)
	Hab.choose("devorador", "q", "furia")
	p.kit.use_slot("q")
	await frames(3)
	check(p.buff("dano") >= 0.49 and p.buff("vel_ataque") >= 0.49, "Fúria Total: +50% dano e velocidade de ataque")
	# arroto
	Hab.choose("devorador", "q", "extra")
	var hp0: float = target.hp
	p.aim_dir = (target.position - p.position).normalized()
	p.kit.use_slot("q")
	await frames(3)
	check(target.hp < hp0, "Arroto Trovão acerta quem está na frente")
	# --- armas e itens de chefe ---
	var martelo := Itens.make_unique("chefe", 1)
	check(martelo["tipo"] == "arma" and martelo["visual"] == "martelo" and martelo["efeito"] == "onda", "Guardião solta o Martelo do Guardião")
	check(Itens.UNICOS.size() == 8, "8 itens únicos (um por chefe)")
	Itens.receive("eclipse", martelo) # Devorador luta no soco: quem segura arma é o Eclipse
	check(Itens.weapon_look("eclipse") == "martelo:unico", "a arma aparece na mão")
	var arma := Itens.make("arma", "raro", 2)
	check(arma.has("visual") and Itens.ARMAS.has(arma["visual"]), "armas sorteadas têm aparência (%s)" % arma["nome"])
	check(Itens.has_effect("eclipse", "onda"), "efeito do item vestido (onda do Martelo)")
	Itens.receive("eclipse", Itens.make_unique("matriarca", 1))
	check(not (Itens.equipped("eclipse").has("arma") and Itens.equipped("eclipse").has("luva")), "arma e luva não vão juntas (espaço de dano)")
	# arma própria: Mister (alto-falante) e Raquetador (raquete) não usam luva
	check(not "luva" in Itens.slots("mister") and not "luva" in Itens.slots("raquetador") and "luva" in Itens.slots("tatame"), "Mister e Raquetador não têm espaço de luva")
	check(Itens.slot_name("mister", "arma") == "Alto-falante" and Itens.slot_name("raquetador", "arma") == "Raquete", "espaço de arma vira Alto-falante / Raquete")
	var luva := Itens.make("luva", "epico", 2)
	check(Itens.receive("mister", luva) == "bolsa" and not Itens.equipped("mister").has("luva"), "luva que o Mister pega vai pra bolsa")
	var esp := Itens.make("arma", "raro", 1)
	Itens.receive("mister", esp)
	var af: Dictionary = Itens.equipped("mister").get("arma", {})
	check(af.get("visual", "") == "altofalante" and str(af.get("nome", "")).begins_with("Alto-falante") and af["stats"] == esp["stats"], "arma vestida pelo Mister vira alto-falante (%s)" % af.get("nome", ""))
	Itens.receive("raquetador", Itens.make("arma", "raro", 1))
	check(Itens.equipped("raquetador").get("arma", {}).get("visual", "") == "raquete", "arma vestida pelo Raquetador vira raquete")
	check(Itens.adapt("tatame", af)["visual"] == "espada", "alto-falante vestido por outro volta a ser espada")
	check(Itens.weapon_look("mister") == "", "Mister não segura arma extra na mão")
	check(not "arma" in Itens.slots("devorador") and not "arma" in Itens.slots("joelho") and not "arma" in Itens.slots("tatame"), "Devorador, Joelho e Tatame: só luva")
	check(Itens.slot_name("palito", "arma") == "Garra" and not "luva" in Itens.slots("palito"), "Palito: só garra")
	check(Itens.slot_name("elimar", "arma") == "Garrafa" and Itens.slot_name("ceo", "arma") == "Marreta" and Itens.slot_name("prompt", "arma") == "Lápis", "Elimar garrafa, CEO marreta, Prompt lápis")
	check("arma" in Itens.slots("eclipse") and "luva" in Itens.slots("eclipse"), "Eclipse: arma ou luva")
	check(Itens.receive("devorador", Itens.make("arma", "lendario", 3)) == "bolsa", "arma que o Devorador pega vai pra bolsa")
	var li := Itens.bag().find_custom(func(x): return x["tipo"] == "luva")
	Itens.equip_from_bag("mister", li)
	check(not Itens.equipped("mister").has("luva"), "não dá pra vestir luva no Mister pela bolsa")
	var bi := Itens.bag().find_custom(func(x): return x.get("efeito", "") == "sangue")
	if bi < 0:
		bi = Itens.bag().find_custom(func(x): return x.get("efeito", "") == "onda")
		Itens.equip_from_bag("eclipse", bi)
		Itens.equip_from_bag("eclipse", Itens.bag().find_custom(func(x): return x.get("efeito", "") == "onda"))
	else:
		Itens.equip_from_bag("eclipse", bi)
	check(Itens.has_effect("eclipse", "sangue") and not Itens.equipped("eclipse").has("arma") and Itens.bag().any(func(x): return x.get("efeito", "") == "onda"), "vestir a luva manda a arma pra bolsa")
	Itens.receive("devorador", Itens.make_unique("matriarca", 1))
	p.hit_enemy(target, 1.0, Vector3.RIGHT, 0.0)
	await frames(3)
	check(target._bleed_hits > 0, "Presas da Matriarca: golpe faz sangrar")
	var before := Itens.score(martelo)
	check(before > Itens.score(Itens.make("arma", "lendario", 1)), "item de chefe vale mais que lendário comum")
	# chefe solta o item
	Itens.reset_for_tests()
	w.boss._apply_damage(w.boss.hp + 1, Color.WHITE)
	await get_tree().create_timer(1.0).timeout
	var all: Array = Itens.equipped("devorador").values() + Itens.bag()
	check(all.any(func(it): return it.get("nome", "") == "Presas da Matriarca"), "derrotar a Matriarca dá as Presas da Matriarca")
	Net.return_to_lobby()
	await frames(3)
	# --- Palito: Garras Gigantes ---
	Net.choose_character("palito")
	Net.start_game(0)
	await frames(10)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	Hab.choose("palito", "q", "extra")
	p.kit.use_slot("q")
	await frames(2)
	check(p.claws and p.claws_big and p.kit.attack_cooldown_mult() < 1.0 and p.kit.flat_bonus() >= 7.0, "Garras Gigantes: garras grandes, mais dano e bate mais rápido")
	# --- comandos ---
	var dev: Control = w.dev_panel
	dev.run("nivel 12")
	check(Prog.nivel("palito") == 12, "comando nivel 12")
	dev.run("itens")
	var count := (Itens.equipped("palito").values() + Itens.bag()).filter(func(it): return it.has("efeito")).size()
	check(count == 8, "comando itens dá os 8 itens de chefe (%d)" % count)
	var n0 := get_tree().get_nodes_in_group("enemies").size()
	dev.run("monstro zumbi 3")
	await frames(3)
	check(get_tree().get_nodes_in_group("enemies").size() == n0 + 3, "comando monstro zumbi 3")
	check(dev.run("deus") == "Invencível ligado" and Dev.god, "comando deus")
	check(dev.run("xyz").contains("ajuda"), "comando desconhecido manda digitar ajuda")
	dev._window.visible = true
	dev._cmd.grab_focus()
	await frames(1)
	check(w.typing(), "digitando no comando o personagem não anda")
	dev._cmd.release_focus()
	dev._window.visible = false
	dev.run("capitulo 3")
	await get_tree().create_timer(1.0).timeout
	check(_world() != null and _world().chapter_index == 2, "comando capitulo 3")
	# efeitos por código e ícones (v12)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	await frames(3)
	var EF := preload("res://scripts/efeito_codigo.gd")
	check(EF.mode_for("meteoro_aviso", "poof") == "aviso" and EF.mode_for("bomba_explosao", "poof") == "explosao" \
		and EF.mode_for("copo_gelo", "poof") == "gelo" and EF.mode_for("chefe_onda", "ring") == "onda" \
		and EF.mode_for("cura", "nada") == "nada" and EF.mode_for("lanche_cura", "poof") == "aura", "cada efeito sem arte tem um tipo pelo nome")
	var before_fx := w.get_children().filter(func(n): return n.get_script() == EF).size()
	w.fx_named("bomba_explosao", p.position, 3.0, Color.ORANGE, 0.4)
	w.fx_named("meteoro_aviso", p.position, 2.0, Color.ORANGE, 0.6)
	check(w.get_children().filter(func(n): return n.get_script() == EF).size() == before_fx + 2, "efeitos feitos por código aparecem no jogo")
	await get_tree().create_timer(1.2).timeout
	check(w.get_children().filter(func(n): return n.get_script() == EF).size() == before_fx, "e somem sozinhos")
	check(w._ability_icons.size() == 4 and w._ability_icons["q"].kind == "garra", "HUD mostra os ícones (Garras Gigantes no [Q])")
	var icons_ok := true
	for c in Data.CHARACTER_ORDER:
		for id in ["tecnica", "extra", "especial"]:
			icons_ok = icons_ok and Hab.ICONES_TECNICA.has(c) and Hab.ICONES_ESPECIAL.has(c) and Hab.ICONES_EXTRA.has(c) and Hab.icone(c, id).size() == 3
	check(icons_ok, "todo personagem tem ícone nas 3 habilidades")
	w.lob_fx(p.position, p.position + Vector3(3, 0, 0), 0.4, "bomba", Color.WHITE)
	await frames(2)
	# a habilidade nova de cada personagem funciona
	for c in _herois_base():
		Net.return_to_lobby()
		await frames(2)
		Net.choose_character(c)
		Net.start_game(0)
		await frames(8)
		var ww := _world()
		ww._story_panel.visible = false
		var pp: Node3D = ww.local_player
		var kx: String = Hab.Categorias.slot_of(c, "extra")
		Hab.choose(c, kx, "extra")
		pp.kit.use_slot(kx)
		await get_tree().create_timer(1.1).timeout
		check(pp.kit.slot_cd.get("extra", 0.0) > 0.0, "%s usou %s" % [c, Hab.nome(c, "extra")])
	Dev.reset()
	Itens.reset_for_tests()
	Data.completed = saved_done
	for id in ["devorador", "palito"]:
		Prog._data.erase(id)
	_finish()


# ---------- v12: efeitos feitos por código ----------
func _run_fx_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Net.start_solo()
	Net.choose_character("devorador")
	Net.start_game(0)
	await frames(15)
	var w := _world()
	w._story_panel.visible = false
	w.tutorial.visible = false
	for e in get_tree().get_nodes_in_group("enemies"):
		e.visible = false
		e.set_physics_process(false)
	var p: Node3D = w.local_player
	p.visible = false
	w.set_process(false)
	var lists := [
		[["bomba_explosao", 3.0, Color(1, 0.55, 0.2), 0.45], ["grito_guerra_onda", 4.0, Color(1, 0.6, 0.2), 0.6],
		 ["meteoro_aviso", 1.8, Color(1, 0.4, 0.1), 0.6], ["furia_total", 2.0, Color(1, 0.2, 0.15), 1.2],
		 ["copo_gelo", 3.0, Color(0.6, 0.9, 1.0), 0.45], ["prompt_desenho", 1.6, Color(1, 1, 1), 0.4]],
		[["garras_gigantes", 2.0, Color(0.75, 0.4, 1.0), 0.9], ["pele_pedra", 1.2, Color(0.7, 0.7, 0.75), 0.7],
		 ["coroado_teleporte", 1.0, Color(1, 0.5, 0.2), 0.4], ["eclipse_sombra_explode", 3.0, Color(0.6, 0.4, 1.0), 0.4],
		 ["chefe_onda", 3.0, Color(0.9, 0.8, 0.5), 0.5], ["lanche_cura", 2.0, Color(0.5, 1.0, 0.45), 0.9]],
	]
	var n := 0
	for list in lists:
		for delay in [0.12, 0.3]:
			var i := 0
			for fx in list:
				var at: Vector3 = p.position + Vector3((i % 3 - 1) * 4.6, 0, (i / 3) * 4.6 - 2.3)
				w.fx_named(fx[0], at, fx[1], fx[2], fx[3])
				i += 1
			w.camera.position = p.position + Vector3(0, 9.5, 8.5)
			w.camera.look_at(p.position + Vector3(0, 0, 0.6))
			await get_tree().create_timer(delay).timeout
			await _shot(dir + "/fx_%d.png" % n)
			n += 1
			await get_tree().create_timer(1.6).timeout
	# HUD com ícones e objetos voando
	p.visible = true
	w.set_process(true)
	p.kit.use_slot("r")
	p.kit.tech_cd = 3.0
	for i in 4:
		var look: String = ["bomba", "bola", "copo", "shake_melancia"][i]
		w.lob_fx(p.position + Vector3(-4 + i * 2.6, 1, -1), p.position + Vector3(-4 + i * 2.6, 0, 3), 1.2, look, Color(1, 0.4, 0.5))
	w.camera.position = p.position + Vector3(0, 7, 7.5)
	w.camera.look_at(p.position + Vector3(0, 0.6, 0.5))
	await get_tree().create_timer(0.55).timeout
	await _shot(dir + "/fx_hud.png")
	Net.return_to_lobby()
	await frames(5)
	var main := get_parent()
	main.show_lobby()
	main._describe("elimar")
	await frames(10)
	await _shot(dir + "/fx_ficha.png")
	main._heroes._open_picker("e")
	await frames(10)
	await _shot(dir + "/fx_escolher.png")
	_finish()


# ---------- v13: as 90 habilidades da expansão ----------
func _run_expansao() -> void:
	var EX := preload("res://scripts/kits/expansao.gd")
	Itens.reset_for_tests()
	Dev.reset()
	var total := 0
	for c in _herois_base():
		check(EX.LISTA.has(c) and EX.LISTA[c].size() == 10, "%s tem 10 habilidades da expansão" % c)
		check(EX.ids(c, "t").size() == 7 and EX.ids(c, "e").size() == 3, "%s: 7 técnicas e 3 especiais" % c)
		var n_opts: int = Hab.options("q", c).size() + Hab.options("r", c).size() + Hab.options("e", c).size()
		check(n_opts == 17 + Hab.Defesas.ids(c).size() + Hab.UNIVERSAIS.size(), "%s: todas aparecem no menu, cada uma numa tecla (%d)" % [c, n_opts])
		for id in EX.ids(c, "t") + EX.ids(c, "e"):
			check(id in Hab.options(Hab.Categorias.slot_of(c, id), c), "%s fica na tecla da categoria" % EX.nome(id))
		total += EX.LISTA[c].size()
	check(total == 90, "90 habilidades no total")
	check(not Hab.choose("palito", "q", "x_devorador_01"), "não dá pra pegar habilidade de outro personagem")
	var k8: String = Hab.Categorias.slot_of("palito", "x_palito_08")
	check(Hab.choose("palito", k8, "x_palito_08") and not Hab.choose("palito", "q" if k8 != "q" else "r", "x_palito_08"), "habilidade da expansão só na tecla da categoria dela")
	check(Hab.cd_total("palito", "x_palito_08") == 27.0, "especiais da expansão recarregam 25% mais rápido (36 → 27 s)")
	Net.start_solo()
	var used := 0
	var failed := []
	for c in _herois_base():
		Net.return_to_lobby()
		await frames(2)
		Prog._data.erase(c)
		Net.choose_character(c)
		Net.start_game(0)
		await frames(8)
		var w := _world()
		w._story_panel.visible = false
		var p: Node3D = w.local_player
		if "charges" in p.kit:
			p.kit.charges = 10
		var all_ids: Array = EX.ids(c, "t") + EX.ids(c, "e")
		for id in all_ids:
			# monstros novos na frente pra cada habilidade
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.position.distance_to(p.position) < 14.0:
					e.queue_free()
			await frames(1)
			p.aim_dir = Vector3(0, 0, -1)
			var spot: Vector3 = w.ray_end(p.position, p.aim_dir, 3.0)
			p.aim_point = Vector3(spot.x, 0, spot.z)
			for k in 3:
				w.spawn_enemy("zumbi", Vector3(spot.x + k - 1, 0, spot.z), 3.0)
			await frames(3)
			for e in get_tree().get_nodes_in_group("enemies"):
				e.set_physics_process(false)
			p.downed = false
			p.hp = p.max_hp
			var slot: String = Hab.Categorias.slot_of(c, id)
			Hab.choose(c, slot, id)
			p.kit.slot_cd.erase(id)
			if "charges" in p.kit:
				p.kit.charges = 10
			p.kit.use_slot(slot)
			await get_tree().create_timer(0.1).timeout
			if p.kit.slot_cd.get(id, 0.0) > 0.0:
				used += 1
			else:
				failed.append(id)
		await get_tree().create_timer(4.5).timeout # espera efeitos atrasados (Devolução, Revisão...)
	check(used == 90, "as 90 habilidades funcionam (%d; falharam: %s)" % [used, ", ".join(failed)])
	# mecânicas novas
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("palito")
	Net.start_game(0)
	await frames(8)
	var w2 := _world()
	w2._story_panel.visible = false
	var p2: Node3D = w2.local_player
	var z: Node = w2.spawn_enemy("zumbi", p2.position + Vector3(0, 0, -2), 5.0)
	await frames(2)
	z.set_physics_process(false)
	p2.hab_guard(1, 3.0, "esquiva")
	var hp0: float = p2.hp
	p2._invuln = 0.0
	p2.take_damage(5.0, z.position)
	check(p2.hp == hp0 and p2._guard_n == 0, "guarda desvia o golpe")
	z.take_hit(0.0, Vector3.ZERO, 0.0, 0, {"vulneravel": 5.0})
	var before: float = z.hp
	z.take_hit(10.0, Vector3.ZERO, 0.0, 0, {})
	check(abs((before - z.hp) - 13.0) < 0.01, "vulnerável leva +30%% (%.1f)" % (before - z.hp))
	z.take_hit(0.0, Vector3.ZERO, 0.0, 0, {"fraco": 5.0})
	check(abs(z._out(10.0) - 6.5) < 0.01, "fraco bate 35% menos")
	p2.hab_next({"dmg": 6.0}, 3.0)
	check(p2.has_next_bonus(), "próximo golpe turbinado fica guardado")
	p2.attack()
	check(not p2.has_next_bonus(), "e é gasto no golpe")
	var dev: Node = w2.get_node_or_null("PainelDev")
	if dev == null:
		for ch in w2.find_children("*", "Control", true, false):
			if ch.has_method("run") and "_cmd" in ch:
				dev = ch
				break
	check(dev != null and "Marca de Hemorragia" in dev.run("habs"), "F1: habs lista as habilidades novas")
	check(dev != null and "Instinto" in dev.run("hab %s 8" % k8) and Hab.loadout("palito")[k8] == "x_palito_08", "F1: hab %s 8 equipa" % k8)
	check(dev != null and "Não dá" in dev.run("hab %s 8" % ("q" if k8 != "q" else "r")), "F1: fora da tecla da categoria não entra")
	Dev.reset()
	for c in Data.CHARACTER_ORDER:
		Prog._data.erase(c)
	Prog._save()
	_finish()


# ---------- SB-Poderes: as 36 ideias novas do PDF ----------
func _poderes_arena(w: Node, p: Node3D, n: int) -> Vector3:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.position.distance_to(p.position) < 16.0:
			e.queue_free()
	await frames(1)
	p.aim_dir = Vector3(0, 0, -1)
	var spot: Vector3 = w.ray_end(p.position, p.aim_dir, 2.5)
	spot = Vector3(spot.x, 0, spot.z)
	p.aim_point = spot
	for k in n:
		w.spawn_enemy("zumbi", Vector3(spot.x + k - 1, 0, spot.z), 3.0)
	await frames(3)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	return spot

## Defesas novas: 5 por tanque, todas no [R].
func _def_use(p: Node3D, id: String) -> void:
	Hab.choose(p.character_id, "r", id)
	p.kit.slot_cd.erase(id)
	p.kit.use_slot("r")
	await frames(3)

func _def_hit(p: Node3D, amount: float) -> float:
	p._invuln = 0.0
	var before: float = p.hp
	p.take_damage(amount, p.position + Vector3(0, 0, -1.5))
	await frames(2)
	return before - p.hp

## Acampamento: entrar, estações, bonecos, totem, trocar de herói e ir pra missão.
func _run_camp() -> void:
	Itens.reset_for_tests()
	Dev.reset()
	Net.start_solo()
	Net.choose_character("raquetador")
	check(Data.chapter_unlocked(Data.ACAMPAMENTO_INDEX), "acampamento sempre liberado")
	Net.go_to_camp()
	await frames(12)
	var w := _world()
	check(w != null and w.hub and Net.in_camp, "entrou no acampamento")
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	check(p != null and p.character_id == "raquetador", "o herói escolhido aparece no acampamento")
	var ids := {}
	for st in w.camp.stations:
		ids[st["id"]] = int(ids.get(st["id"], 0)) + 1
	check(ids.get("mesa", 0) == 1 and ids.get("vestiario", 0) == 1 and ids.get("fogueira", 0) == 1 and ids.get("totem", 0) == 1, "tem mesa, vestiário, fogueira e totem (%s)" % ids)
	check(ids.get("reservado", 0) >= 5, "tem espaços reservados para novidades (%d)" % ids.get("reservado", 0))
	var dummies := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "boneco")
	check(dummies.size() == 5, "5 bonecos de treino (%d)" % dummies.size())
	check(get_tree().get_nodes_in_group("enemies").size() == dummies.size(), "nenhum monstro de verdade no acampamento")
	# boneco não morre e não ataca
	var d: Node = dummies[0]
	p.position = d.position + Vector3(0, 0, 1.2)
	check(d.max_hp >= 20.0 and d.max_hp <= 30.0, "boneco tem vida de monstro (%.0f)" % d.max_hp)
	d.take_hit(10.0, Vector3.FORWARD, 0.0, p.peer_id, {})
	await frames(3)
	check(absf(d.hp - (d.max_hp - 10.0)) < 0.01, "a vida do boneco cai (%.0f/%.0f)" % [d.hp, d.max_hp])
	var xp0: int = int(Prog.of(p.character_id)["xp"])
	d.take_hit(100.0, Vector3.FORWARD, 0.0, p.peer_id, {})
	await frames(3)
	check(d.hp <= 0.0 and is_instance_valid(d) and not d.is_alive(), "vida zerou: boneco cai")
	check(int(Prog.of(p.character_id)["xp"]) == xp0, "boneco não dá XP")
	var hp0: float = p.hp
	await get_tree().create_timer(2.4).timeout
	check(is_instance_valid(d) and d.hp == d.max_hp and d.is_alive(), "boneco renasce inteiro")
	check(p.hp >= hp0, "boneco não ataca")
	check(get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "boneco").size() == 5, "continuam 5 bonecos")
	# perto da mesa aparece o [F]
	for st in w.camp.stations:
		if st["id"] == "mesa":
			p.position = st["pos"] + Vector3(1.0, 0, 1.0)
	await frames(3)
	check(w.camp.near.get("id", "") == "mesa" and w.camp._prompt.visible, "perto da mesa aparece [F] Mesa de Mapas")
	w.camp.interact()
	await frames(3)
	check(is_instance_valid(w.camp._map) and w.input_blocked, "[F] na mesa abre o mapa")
	w.camp.close_panels()
	check(not w.camp.panel_open() and not w.input_blocked, "fechar o mapa volta pro acampamento")
	# totem: recarga rápida só aqui
	p.kit.tech_cd = 0.0
	p.kit.slot_cd = {}
	w.camp.treino_rapido = true
	p.kit.use_slot("q")
	var cd0: float = p.kit.slot_cooldown("q")
	await get_tree().create_timer(0.5).timeout
	check(cd0 > 0.0 and p.kit.slot_cooldown("q") < cd0 * 0.3 + 0.01, "totem do treino: recarga quase instantânea (%.2f → %.2f)" % [cd0, p.kit.slot_cooldown("q")])
	w.camp.treino_rapido = false
	var t0 := Stats.value("raquetador", "tempo")
	await frames(30)
	check(Stats.value("raquetador", "tempo") == t0, "tempo no acampamento não conta como jogado")
	var antes: Dictionary = Stats.of("raquetador").duplicate()
	var dd: Node = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "boneco")[1]
	for i in 3:
		p.hit_enemy(dd, 30.0, Vector3.FORWARD, 0.0, {})
		await frames(2)
	p.kit.slot_cd = {}
	p.kit.use_slot("e")
	await frames(3)
	check(Stats.of("raquetador") == antes, "bater, derrubar boneco e usar habilidade no Santuário não conta nas estatísticas")
	# fogueira e vestiário abrem
	w.camp.open_invite()
	check(w.camp.panel_open(), "fogueira abre o painel de chamar amigos")
	w.camp.open_wardrobe()
	check(w.camp.panel_open(), "vestiário abre a escolha de herói")
	w.camp.pick_hero("devorador")
	await frames(15)
	w = _world()
	check(w.hub and is_instance_valid(w.local_player) and w.local_player.character_id == "devorador", "trocar no vestiário recarrega com o herói novo")
	# começar missão a partir da mesa
	Net.choose_chapter(0)
	Net.start_game(0)
	await frames(12)
	w = _world()
	check(not w.hub and not Net.in_camp and w.chapter.get("id", "") == "cap1", "a mesa leva para a missão")
	# Moeda Fantasmagórica: vencer paga (mais nos mapas seguintes, em dobro na 1ª vez)
	check(Data.recompensa(0, false) == 20 and Data.recompensa(1, false) == 30 and Data.recompensa(7, false) == 90, "recompensa cresce de mapa em mapa (20, 30... 90)")
	check(Data.recompensa(0, true) == 40, "primeira vitória paga em dobro")
	var m0 := Data.moedas
	var old_done: Array = Data.completed.duplicate()
	Data.completed.erase("cap1")
	w._mission_end(true)
	check(Data.moedas == m0 + 40 and w._reward == 40, "vencer o capítulo 1 pela 1ª vez: +40 moedas (%d → %d)" % [m0, Data.moedas])
	Data.moedas = m0
	Data.completed = old_done
	Data._save_progress()
	# Dificuldades
	var vs0: Dictionary = Data.vencidas.duplicate()
	var done0: Array = Data.completed.duplicate()
	var mo0 := Data.moedas
	Data.vencidas = {}
	Data.completed = []
	check(Data.DIFICULDADES.map(func(x): return x["nome"]) == ["Médio", "Difícil", "Pesadelo", "Assustador"], "dificuldades: Médio, Difícil, Pesadelo, Assustador")
	check(Data.dificuldade_liberada(0, 0) and not Data.dificuldade_liberada(0, 1), "dificuldades: só o Médio começa aberto")
	Data.mark_won(Data.chapter(0)["id"], 0)
	check(Data.dificuldade_liberada(0, 1) and not Data.dificuldade_liberada(0, 2) and not Data.dificuldade_liberada(1, 1) and Data.chapter_unlocked(1), "dificuldades: vencer o Médio abre o Difícil só nesse capítulo (e o próximo capítulo)")
	Data.mark_won(Data.chapter(0)["id"], 1)
	Data.mark_won(Data.chapter(0)["id"], 2)
	check(Data.maior_liberada(0) == 3 and Data.melhor_vitoria(0) == 2, "dificuldades: em ordem até o Assustador")
	var dfs: Array = Data.DIFICULDADES
	check(dfs[1]["monstros"] == 1.5 and dfs[2]["monstros"] == 2.0 and dfs[3]["monstros"] == 2.5 and dfs[3]["dano"] == 2.5 and dfs[3]["chefe_dano"] == 3.0 and dfs[1]["chefe_dano"] == 2.0, "dificuldades: números combinados (monstros, dano, chefe)")
	check(dfs[3]["xp"] == 3.0 and dfs[3]["recompensa"] == 3.0 and dfs[3]["itens"] < dfs[2]["itens"] and dfs[2]["itens"] < dfs[1]["itens"] and dfs[3]["comida"] > 0.0, "dificuldades: XP e moedas até 3x, itens e comida mais escassos")
	check(Data.recompensa(0, false, 3) == 60 and Data.recompensa(0, true, 1) == 60, "dificuldades: moedas sobem com a dificuldade")
	Net.return_to_lobby()
	await frames(3)
	Net.choose_chapter(0)
	Net.choose_difficulty(3)
	check(Net.dificuldade == 3, "dificuldades: o anfitrião escolhe a dificuldade")
	Net.choose_chapter(1)
	check(Net.dificuldade == 0, "dificuldades: capítulo sem vitória volta pro Médio")
	Net.choose_chapter(0)
	Net.choose_difficulty(2)
	Net.start_game(0)
	await frames(10)
	var wd := _world()
	wd._story_panel.visible = false
	check(wd.dificuldade == 2, "dificuldades: a partida começa no Pesadelo")
	var mobs := 0
	var boss_e: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_boss():
			boss_e = e
		else:
			mobs += 1
	var z_e: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.kind == "zumbi":
			z_e = e
	check(z_e != null and is_equal_approx(z_e.max_hp, z_e.stats["hp"] * 2.2) and is_equal_approx(z_e.dano_mult, 2.0), "dificuldades: monstro com +120% de vida e +100% de dano")
	check(boss_e != null and is_equal_approx(boss_e.max_hp, boss_e.stats["hp"] * 2.5) and is_equal_approx(boss_e.dano_mult, 2.5) and boss_e.dificuldade == 2, "dificuldades: chefe com +150% de vida e +150% de dano")
	Net.return_to_lobby()
	await frames(3)
	Net.choose_difficulty(0)
	Net.start_game(0)
	await frames(10)
	_world()._story_panel.visible = false
	var mobs0 := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_boss():
			mobs0 += 1
	check(mobs > mobs0 * 1.6, "dificuldades: Pesadelo tem bem mais monstros (%d contra %d)" % [mobs, mobs0])
	Net.return_to_lobby()
	await frames(3)
	Data.vencidas = vs0
	Data.completed = done0
	Data.moedas = mo0
	Data._save_progress()
	Net.dificuldade = 0
	check(preload("res://scripts/ui/menu_principal.gd").SITE.begins_with("https://scary-boys."), "configurações: aba Sobre com o site")
	# Teclas configuráveis
	check(Data.key_name("tecnica") == "Q" and Data.key_name("habilidade2") == "R" and Data.key_name("especial") == "E" and Data.key_name("rolar") == "ESPAÇO", "teclas: padrão Q, R, E e Espaço")
	check(Data.set_key("tecnica", KEY_1) == "" and Data.key_name("tecnica") == "1" and InputMap.event_is_action(_key_ev(KEY_1), "tecnica") and not InputMap.event_is_action(_key_ev(KEY_Q), "tecnica"), "teclas: trocar a de Dano para 1")
	check(Data.slot_key("q") == "1", "teclas: o ícone da habilidade mostra a tecla nova")
	check(Data.set_key("especial", KEY_1) == "" and Data.key_name("especial") == "1" and Data.key_name("tecnica") == "E", "teclas: tecla repetida troca de lugar")
	check(Data.set_key("rolar", KEY_ESCAPE) != "" and Data.key_name("rolar") == "ESPAÇO", "teclas: Esc é fixa")
	Data.reset_keys()
	check(Data.teclas.is_empty() and Data.key_name("tecnica") == "Q" and Data.key_name("especial") == "E" and InputMap.event_is_action(_key_ev(KEY_U), "melhorias"), "teclas: restaurar padrão")
	# Drop de item dos monstros: no máximo 10%
	var WS := preload("res://scripts/world.gd")
	check(WS.ITEM_DROP.values().all(func(v): return v > 0.0 and v <= 0.10) and WS.ITEM_DROP_MAX == 0.10, "drop de item: chance base de todo monstro no máximo 10%")
	check(WS.MONSTER_SYMBOLS.values().all(func(k): return WS.ITEM_DROP.has(k)), "drop de item: todo monstro tem sua chance")
	check(WS.ITEM_DROP["mimico"] > WS.ITEM_DROP["bruto"] and WS.ITEM_DROP["bruto"] > WS.ITEM_DROP["zumbi"] and WS.ITEM_DROP["zumbi"] > WS.ITEM_DROP["morcego"], "drop de item: monstro mais forte solta mais")
	# Loja diária
	var LJ := preload("res://scripts/loja.gd")
	var offs: Array = LJ.offers()
	check(offs.size() == Itens.ORDEM.size() and offs.map(func(o): return o["item"]["tipo"]) == Itens.ORDEM, "loja: uma peça de cada tipo (%d)" % offs.size())
	var o1: Array = [LJ.offer("luva")]
	var o2: Array = [LJ.offer("luva")]
	check(Itens.full_name(o1[0]["item"]) == Itens.full_name(o2[0]["item"]) and o1[0]["item"]["stats"] == o2[0]["item"]["stats"], "loja: mesma oferta o dia todo")
	var cnt := {}
	for k in 4000:
		var r := LJ.roll_rarity(randf())
		cnt[r] = int(cnt.get(r, 0)) + 1
	check(cnt.get("comum", 0) > cnt.get("raro", 0) and cnt.get("raro", 0) > cnt.get("epico", 0) and cnt.get("epico", 0) > cnt.get("lendario", 0) and cnt.get("lendario", 0) > 0, "loja: raridade sorteada, rara aparece menos (%s)" % cnt)
	check(LJ.seconds_to_reset() > 0 and LJ.seconds_to_reset() <= 86400, "loja: renova à meia-noite")
	var mm := Data.moedas
	var bag0 := Itens.bag().size()
	Data.moedas = 0
	check(LJ.buy(o1[0]) == "moedas", "loja: sem moedas não compra")
	Data.moedas = 10000
	check(LJ.buy(o1[0]) == "ok" and Data.moedas == 10000 - int(o1[0]["preco"]) and Itens.bag().size() == bag0 + 1, "loja: comprar desconta as moedas e põe na bolsa")
	check(LJ.buy(o1[0]) == "comprado" and LJ.offer("luva")["comprado"], "loja: cada oferta só uma vez por dia")
	Data.loja_dia = "1999-01-01"
	check(not LJ.offer("luva")["comprado"], "loja: virou o dia, ofertas novas")
	Data.moedas = mm
	Data.loja_comprados = []
	Itens.reset_for_tests()
	Data._save_progress()
	Net.go_to_camp()
	await frames(12)
	check(_world().hub, "voltar ao acampamento depois da missão")
	Itens.reset_for_tests()
	_finish()

func _run_difficulty_photos() -> void:
	var dir: String = OS.get_cmdline_user_args()[-1]
	var main := get_parent()
	Data.completed = ["cap1", "cap2", "cap3"]
	Data.vencidas = {"cap1": 2, "cap2": 0, "cap3": 0}
	Net.start_solo()
	Net.choose_character("devorador")
	main.show_lobby()
	await frames(10)
	main.show_map()
	await frames(40)
	main._map.pick(0)
	Net.choose_difficulty(3)
	await frames(30)
	await _shot(dir + "/01_mapa_assustador.png")
	main._map.pick(1)
	Net.choose_difficulty(1)
	await frames(30)
	await _shot(dir + "/02_mapa_dificil.png")
	get_tree().quit()

func _run_tab_photos() -> void:
	var dir: String = OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	var heroi := OS.get_environment("HEROI") if OS.get_environment("HEROI") != "" else "tatame"
	Net.choose_character(heroi)
	var tut := Data.tutorial
	Data.tutorial = false
	Net.start_game(0)
	await frames(15)
	Data.tutorial = tut
	var w := _world()
	w._story_panel.visible = false
	Prog.of(heroi)["nivel"] = 6
	Prog.of(heroi)["pontos"] = 3
	Prog.upgrade(heroi, "forca")
	Prog.upgrade(heroi, "vida")
	for t in ["luva", "armadura", "bota", "colar", "arma"]:
		Itens.receive(heroi, Itens.make(t, "epico", 3))
	for x in [["luva", "lendario", 4], ["escudo", "raro", 2], ["pulseira", "comum", 1], ["escudo", "comum", 0], ["arma", "raro", 2], ["arma", "epico", 3], ["luva", "comum", 0], ["bota", "raro", 1], ["colar", "lendario", 3]]:
		Itens.add_to_bag(Itens.make(x[0], x[1], x[2]))
	await frames(20)
	var panel = w.melhorias_panel
	panel._window.visible = true
	panel._dirty = true
	await frames(8)
	await _shot(dir + "/01_tab.png")
	panel.filtro = "luva"
	var idx := -1
	for i in Itens.bag().size():
		if Itens.bag()[i]["tipo"] == "luva" and Itens.bag()[i]["raridade"] == "lendario":
			idx = i
	panel.sel = {"onde": "bolsa", "chave": idx}
	panel._dirty = true
	await frames(8)
	await _shot(dir + "/02_tab_luva.png")
	Itens.reset_for_tests()
	get_tree().quit()

func _run_camp_photos() -> void:
	var dir: String = OS.get_cmdline_user_args()[-1]
	Net.start_solo()
	Net.choose_character("devorador")
	Net.go_to_camp()
	await frames(15)
	var w := _world()
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	await frames(30)
	await _shot(dir + "/01_chegada.png")
	var cam_off := Vector3(0, 30, 20)
	w.set_process(false)
	w.camera.position = p.position + cam_off + Vector3(4, 8, 6)
	w.camera.look_at(p.position + Vector3(4, 0, 0))
	await frames(10)
	await _shot(dir + "/02_ilha_inteira.png")
	w.set_process(true)
	for st in w.camp.stations:
		if st["id"] == "mesa":
			p.position = st["pos"] + Vector3(0, 0, 1.6)
	await frames(40)
	await _shot(dir + "/03_mesa.png")
	w.camp.interact()
	await frames(20)
	await _shot(dir + "/04_mapa.png")
	w.camp.close_panels()
	for st in w.camp.stations:
		if st["id"] == "vestiario":
			p.position = st["pos"] + Vector3(0, 0, 1.8)
	await frames(40)
	w.camp.tick()
	w.camp.open_wardrobe()
	await frames(10)
	await _shot(dir + "/05_vestiario.png")
	w.camp.close_panels()
	var dm := get_tree().get_nodes_in_group("enemies")[0]
	p.position = dm.position + Vector3(0, 0, 2.0)
	await frames(40)
	for i in 4:
		dm.take_hit(3.0 + i, Vector3.FORWARD, 0.0, p.peer_id, {})
		await frames(4)
	await _shot(dir + "/06_treino.png")
	for st in w.camp.stations:
		if st["id"] == "fogueira":
			p.position = st["pos"] + Vector3(0, 0, 1.5)
	await frames(40)
	w.camp.tick()
	w.camp.open_invite()
	await frames(10)
	await _shot(dir + "/07_fogueira.png")
	w.camp.close_panels()
	for st in w.camp.stations:
		if st["id"] == "reservado":
			p.position = st["pos"] + Vector3(0, 0, 4.0)
			break
	await frames(40)
	await _shot(dir + "/08_espaco_reservado.png")
	_finish()

func _run_defesas() -> void:
	var DF := preload("res://scripts/kits/defesas.gd")
	Itens.reset_for_tests()
	Dev.reset()
	for c in ["devorador", "joelho", "tatame"]:
		Prog._data.erase(c)
		check(DF.ids(c).size() == 5, "%s tem 5 defesas novas" % c)
		for id in DF.ids(c):
			check(Hab.categoria(c, id) == "defesa" and id in Hab.options("r", c) and not id in Hab.options("q", c) and not id in Hab.options("e", c), "%s só no [R]" % DF.nome(id))
			check(Hab.origem(id) == "Defesas novas" and Hab.desc(c, id) != "" and Hab.cd_total(c, id) > 0, "%s tem nome, descrição e recarga" % DF.nome(id))
	check(not Hab.choose("palito", "r", "d_devorador_1"), "não dá pra pegar defesa de outro personagem")
	var names := {}
	for c in DF.LISTA:
		for e in DF.LISTA[c]:
			names[e[0]] = true
	check(names.size() == 15, "15 nomes diferentes")
	# ----- Devorador -----
	Net.start_solo()
	Net.choose_character("devorador")
	Net.start_game(0)
	await frames(10)
	var w := _world()
	w._story_panel.visible = false
	var p: Node3D = w.local_player
	# Barrigada: quem sobrevive voa 4 m; na parede fica tonto e leva dano extra
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await frames(2)
	var best_dir := Vector3.ZERO
	var best_len := 0.0
	for k in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0)
		var l: float = p.position.distance_to(w.ray_end(p.position, d, 30.0))
		if l > best_len:
			best_len = l
			best_dir = d
	check(best_len > 9.0, "Barrigada: achou um corredor livre (%.1f m)" % best_len)
	var z1: Node = w.spawn_enemy("zumbi", p.position + best_dir * 1.2, 1.0)
	await frames(2)
	z1.hp = 200.0
	z1.max_hp = 200.0
	z1.set_meta("_t", 0)
	var z_start: Vector3 = z1.position
	p.aim_dir = best_dir
	p.aim_point = p.position + best_dir * 10.0
	p.kit.charges = 2
	p.kit.tech_cd = 0.0
	p.kit.use_technique()
	await get_tree().create_timer(0.5).timeout
	var pushed: float = Vector3(z1.position.x - z_start.x, 0, z1.position.z - z_start.z).length()
	check(pushed >= 3.0 and z1._stun <= 0.0, "Barrigada: monstro que sobrevive é empurrado uns 4 m (%.1f m)" % pushed)
	z1.queue_free()
	# perto da parede
	var wall: Vector3 = w.ray_end(p.position, best_dir, 30.0)
	p.position = wall - best_dir * 4.0
	p.dash_velocity = Vector3.ZERO
	await frames(2)
	var z2: Node = w.spawn_enemy("zumbi", p.position + best_dir * 1.2, 1.0)
	await frames(2)
	z2.hp = 200.0
	z2.max_hp = 200.0
	p.aim_dir = best_dir
	p.aim_point = wall
	p.kit.charges = 2
	p.kit.tech_cd = 0.0
	p.kit.use_technique()
	await get_tree().create_timer(0.8).timeout
	check(z2._stun > 0.5 and z2.hp < 200.0 - 7.0 - 5.0, "Barrigada na parede: tonto e dano extra (vida %.1f, tonto %.1f)" % [z2.hp, z2._stun])
	z2.queue_free()
	await _poderes_arena(w, p, 3)
	p.kit.charges = 0
	await _def_use(p, "d_devorador_1")
	check(p.kit.slot_cd.get("d_devorador_1", 0.0) == 0.0, "Marmita sem cargas não funciona")
	p.kit.charges = 5
	p.hp = p.max_hp - 20.0
	var hp0: float = p.hp
	await _def_use(p, "d_devorador_1")
	check(p.kit.charges == 0 and p.hp >= hp0 + 14.5, "Marmita: 5 cargas viram 15 de vida (%.1f → %.1f)" % [hp0, p.hp])
	p.hp = p.max_hp
	await _def_use(p, "d_devorador_2")
	var spot0: Vector3 = p.position
	check(w.in_zone("barreira", p.position + p.aim_dir * 1.2), "Barriga de Muralha segura projéteis na frente")
	p.dash_velocity = p.dash_velocity # (parado pelo próprio poder)
	await get_tree().create_timer(0.6).timeout
	check(p.position.distance_to(spot0) < 0.3, "Barriga de Muralha: não anda")
	await get_tree().create_timer(3.6).timeout
	await _def_use(p, "d_devorador_3")
	var taunted := get_tree().get_nodes_in_group("enemies").filter(func(e): return e._taunt_t > 0 and e._taunt_target == p)
	check(taunted.size() == 3 and p.buff("defesa") >= 0.39, "Cheiro de Churrasco: os 3 monstros vão atrás dele e ele leva 40% menos")
	p._buffs.erase("defesa")
	p.kit.charges = 10
	await _def_use(p, "d_devorador_4")
	check(absf(p.buff("defesa") - 0.3) < 0.01 and p.kit.charges == 10, "Pele de Torresmo: 10 cargas = -30%% de dano, sem gastar (%.2f)" % p.buff("defesa"))
	p._buffs.erase("defesa")
	p.kit.charges = 4
	await _def_use(p, "d_devorador_5")
	check(p.kit.charges == 0 and p.hab_dmg_t > 9.0, "Soneca: gasta 4 cargas e fica pronta por 10 s")
	p.hp = p.max_hp * 0.3
	var lost := await _def_hit(p, 30.0)
	check(lost <= 0.01 and p._invuln > 1.5, "Soneca: o golpe que derrubaria vira cochilo sem dano")
	await get_tree().create_timer(2.3).timeout
	check(p.hp >= p.max_hp * 0.3 - 0.5 and not p.downed, "Soneca: acorda com 30%% da vida (%.1f)" % p.hp)
	# ----- Joelho -----
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("joelho")
	Net.start_game(0)
	await frames(8)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	await _poderes_arena(w, p, 1)
	await _def_use(p, "d_joelho_1")
	check(p.escudo >= 14.9, "Blindagem de Placas: escudo de 15")
	lost = await _def_hit(p, 40.0)
	check(lost <= 0.01 and absf(p.escudo - 10.0) < 0.01, "Blindagem: golpe forte só arranca 5 (escudo %.1f)" % p.escudo)
	p.escudo = 0.0
	p.hab_dmg_t = 0.0
	await _def_use(p, "d_joelho_2")
	var wall_spot: Vector3 = p.kit.aim_spot(4.0)
	check(w.in_zone("parede", wall_spot), "Joelheira de Barricada: parede na mira")
	var foe: Node = get_tree().get_nodes_in_group("enemies")[0]
	p._slow_time = 3.0
	await _def_use(p, "d_joelho_3")
	check(p._slow_time <= 0.0 and p.hab_oil_t > 4.0 and p._resist_t > 4.0, "Óleo de Junta: tira a lentidão e fica imune")
	p.rolls_left = 1
	p.start_roll(Vector3.RIGHT)
	check(p._roll_time > p.ROLL_TIME * 1.25, "Óleo de Junta: rolada dura 30% mais")
	await get_tree().create_timer(0.6).timeout
	p.hp = p.max_hp
	var full := await _def_hit(p, 10.0)
	p.hp = p.max_hp - 10.0
	p.kit._spring = 0.0
	await _def_use(p, "d_joelho_4")
	lost = await _def_hit(p, 10.0)
	check(absf(lost - full * 0.5) < 0.3, "Recarga Hidráulica: metade do dano vai pro pistão (%.1f de %.1f)" % [lost, full])
	var hp_mid: float = p.hp
	await get_tree().create_timer(4.2).timeout
	check(p.hp > hp_mid and p.kit._spring > 0.0, "Recarga Hidráulica: no fim cura e carrega a mola")
	p.hp = p.max_hp
	foe.position = p.position + Vector3(0, 0, -1.5)
	await _def_use(p, "d_joelho_5")
	lost = await _def_hit(p, 30.0)
	lost += await _def_hit(p, 30.0)
	check(lost <= 0.01 and p._attack_cd >= 2.0, "Modo Cofre: nada machuca e não ataca")
	await get_tree().create_timer(2.6).timeout
	# ----- Tatame -----
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("tatame")
	Net.start_game(0)
	await frames(8)
	w = _world()
	w._story_panel.visible = false
	p = w.local_player
	await _poderes_arena(w, p, 3)
	p.hp = p.max_hp
	var big := await _def_hit(p, 12.0)
	var small := await _def_hit(p, 4.0)
	p.hp = p.max_hp
	await _def_use(p, "d_tatame_1")
	var big2 := await _def_hit(p, 12.0)
	check(absf(big2 - big * 0.5) < 0.3 and p._invuln >= 0.4, "Bater no Tatame: golpe forte pela metade (%.1f de %.1f)" % [big2, big])
	var small2 := await _def_hit(p, 4.0)
	check(absf(small2 - small) < 0.05, "Bater no Tatame: golpe fraco não muda")
	p.hab_dmg_t = 0.0
	await _def_use(p, "d_tatame_2")
	check(p.kit.slot_cd.get("d_tatame_2", 0.0) == 0.0, "Professor da Turma: sozinho não funciona")
	p.set_guardian(String(p.name), 0.4, 6.0)
	p.hp = p.max_hp
	var shared := await _def_hit(p, 10.0)
	check(p._guardian_t > 0 and shared > 0.0, "Professor da Turma: o dano dividido chega e não fica dividindo pra sempre")
	p._guardian_t = 0.0
	p.hp = p.max_hp * 0.5
	hp0 = p.hp
	await _def_use(p, "d_tatame_3")
	await get_tree().create_timer(1.7).timeout
	check(p.hp > hp0 + 5.0 and p.buff("defesa") >= 0.19, "Respiração de Faixa: cura e ganha +20% de defesa")
	p._buffs.erase("defesa")
	await _def_use(p, "d_tatame_4")
	check(w.in_zone("dojo", p.position) and p.buff("defesa") >= 0.24, "Dojo Sagrado: tatame no chão e amigos dentro levam 25% menos")
	var list: Array = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.is_alive() and e.position.distance_to(p.position) <= 8.0)
	check(list.size() >= 2, "Saudação: monstros perto (%d)" % list.size())
	list[1].max_hp = 200.0
	list[1].hp = 200.0
	await _def_use(p, "d_tatame_5")
	var duel := list.filter(func(e): return e._taunt_t > 0)
	check(duel.size() == 1 and duel[0] == list[1] and duel[0]._taunt_target == p, "Saudação Respeitosa: só o monstro mais forte, preso no Mestre")
	check(absf(list[1]._out(10.0) - 5.0) < 0.01, "Saudação Respeitosa: os golpes dele saem 50% mais fracos")
	Net.return_to_lobby()
	await frames(2)
	for c in ["devorador", "joelho", "tatame"]:
		Prog._data.erase(c)
	Prog._save()
	# Raquetador: sem arco de golpe e sem arma na mão, só a raquetada com a bolinha
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("raquetador")
	Net.start_game(0)
	await frames(8)
	w = _world()
	w._story_panel.visible = false
	var rq: Node = w.local_player
	await frames(3)
	rq.weapon_look = "espada:raro"
	rq.attack()
	await frames(3)
	check(rq._swing_time <= 0.0, "Raquetador: sem arco de golpe corpo a corpo")
	check(not is_instance_valid(rq._weapon_node), "Raquetador: arma não aparece na mão")
	_finish()

## Vídeo de demonstração do menu do herói (rodar com --write-movie).
func _run_menu_video() -> void:
	var wait := func(t: float): await get_tree().create_timer(t).timeout
	Itens.reset_for_tests()
	for t in ["arma", "armadura", "luva", "bota", "colar", "arma", "pulseira", "escudo", "arma", "luva"]:
		Itens.receive("palito", Itens.make(t, ["comum", "raro", "epico", "lendario"][randi() % 4], 2))
	Itens.receive("palito", Itens.make_unique("chefe", 2))
	Data.last_hero = "devorador"
	get_parent().show_title()
	await frames(10)
	var menu: Node = null
	for n in get_parent().find_children("*", "Control", true, false):
		if n.get_script() == preload("res://scripts/ui/menu_principal.gd"):
			menu = n
	menu.hero = "devorador"
	await wait.call(1.5)
	menu.show_tab("herois")
	await wait.call(2.0)
	for h in ["devorador", "raquetador"]:
		menu.hero_sub = "habilidades"
		menu._open_hero(h)
		await wait.call(2.5)
		menu.hab_slot = "r"
		menu._rebuild()
		await wait.call(2.0)
		menu.hero_sub = "inventario"
		menu.item_sel = {}
		menu._rebuild()
		await wait.call(2.0)
		menu.gear_filter = "arma"
		menu._rebuild()
		await wait.call(1.5)
		var idx: int = Itens.bag().find_custom(func(x): return x["tipo"] == "arma")
		if idx >= 0:
			menu.item_sel = {"onde": "bolsa", "chave": idx}
			menu._rebuild()
			await wait.call(2.0)
			Itens.equip_from_bag(h, idx)
			menu.item_sel = {"onde": "vestido", "chave": "arma"}
			menu._rebuild()
			await wait.call(2.0)
		menu.gear_filter = "luva"
		menu.item_sel = {}
		menu._rebuild()
		await wait.call(1.8)
		menu.gear_filter = ""
		menu._rebuild()
		await wait.call(1.2)
		menu.hero_sub = "descricao"
		menu._rebuild()
		await wait.call(2.5)
		menu.hero_open = false
		menu._rebuild()
		await wait.call(1.5)
	Itens.reset_for_tests()
	_finish()

func _run_poderes() -> void:
	var PO := preload("res://scripts/kits/poderes.gd")
	Itens.reset_for_tests()
	Dev.reset()
	var total := 0
	for c in _herois_base():
		check(PO.LISTA.has(c) and PO.LISTA[c].size() == 4, "%s tem 4 poderes novos do SB-Poderes" % c)
		check(PO.ids(c, "t").size() == 3 and PO.ids(c, "e").size() == 1, "%s: 3 técnicas e 1 especial" % c)
		for id in PO.ids(c, "t") + PO.ids(c, "e"):
			var k: String = Hab.Categorias.slot_of(c, id)
			check(k != "" and id in Hab.options(k, c), "%s aparece no [%s]" % [PO.nome(id), k.to_upper()])
		total += PO.LISTA[c].size()
	check(total == 36, "36 poderes novos no total")
	check(Hab.origem("p_palito_3") == "SB-Poderes" and Hab.nome("palito", "p_palito_3") == "Unha Encravada", "nome e origem no menu")
	check(not Hab.choose("palito", "q", "p_devorador_1"), "não dá pra pegar poder de outro personagem")
	check(Hab.choose("palito", "q", "p_palito_4") and not Hab.choose("palito", "e", "p_palito_4"), "Mil Cortes de Papel (Dano) vai no [Q], não no [E]")
	# nenhum nome repetido com o que já existia
	var antigos := []
	var EX := preload("res://scripts/kits/expansao.gd")
	for c in _herois_base():
		for e in EX.LISTA[c]:
			antigos.append(e[0])
		antigos.append(str(Data.character(c).get("tecnica", "")))
		antigos.append(str(Data.character(c).get("especial", "")))
		antigos.append(str(Hab.EXTRAS.get(c, {}).get("nome", "")))
	var repetidos := []
	for c in _herois_base():
		for e in PO.LISTA[c]:
			if e[0] in antigos:
				repetidos.append(e[0])
	check(repetidos.is_empty(), "nenhum poder novo repete um que já existia (%s)" % ", ".join(repetidos))
	Net.start_solo()
	var used := 0
	var failed := []
	for c in _herois_base():
		Net.return_to_lobby()
		await frames(2)
		Prog._data.erase(c)
		Net.choose_character(c)
		Net.start_game(0)
		await frames(8)
		var w := _world()
		w._story_panel.visible = false
		var p: Node3D = w.local_player
		for id in PO.ids(c, "t") + PO.ids(c, "e"):
			var spot: Vector3 = await _poderes_arena(w, p, 3)
			p.downed = false
			p.hp = p.max_hp
			if "charges" in p.kit:
				p.kit.charges = 10
			if "seguidores" in p.kit:
				p.kit.seguidores = 4
			match id:
				"p_devorador_1":
					w.spawn_pickup("maca", p.position + Vector3(4, 0, 0))
					await frames(2)
				"p_palito_4":
					for e in get_tree().get_nodes_in_group("enemies"):
						if e.position.distance_to(spot) < 3.0:
							e.take_hit(0.0, Vector3.ZERO, 0.0, 0, {"sangrar": true})
				"p_prompt_3":
					p.kit.tech_cd = 0.0
					p.kit.use_technique()
					await frames(4)
			var slot: String = Hab.Categorias.slot_of(c, id)
			Hab.choose(c, slot, id)
			p.kit.slot_cd.erase(id)
			p.set_meta("pend_" + id, {})
			p.kit.use_slot(slot)
			await get_tree().create_timer(0.1).timeout
			if p.kit.slot_cd.get(id, 0.0) > 0.0:
				used += 1
			else:
				failed.append(id)
			# segundo toque dos que pedem
			if id in ["p_devorador_4", "p_eclipse_2"]:
				var cd0: float = p.kit.slot_cd.get(id, 0.0)
				if id == "p_eclipse_2":
					p.position += Vector3(3, 0, 0) # anda pra longe da cópia antes de trocar
				var before: Vector3 = p.position
				p.kit.use_slot(slot)
				await get_tree().create_timer(0.5).timeout
				check(not PO.pending(p.kit, id) and p.position.distance_to(before) > 0.5 and p.kit.slot_cd.get(id, 0.0) <= cd0, "%s: o 2º toque faz a segunda parte (sem recarga nova)" % PO.nome(id))
			await get_tree().create_timer(0.4).timeout
		await get_tree().create_timer(3.5).timeout # espera efeitos atrasados
	check(used == 36, "os 36 poderes novos funcionam (%d; falharam: %s)" % [used, ", ".join(failed)])
	# ----- mecânicas novas -----
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("joelho")
	Net.start_game(0)
	await frames(8)
	var w2 := _world()
	w2._story_panel.visible = false
	var p2: Node3D = w2.local_player
	var spot2: Vector3 = await _poderes_arena(w2, p2, 1)
	var z: Node = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.position.distance_to(spot2) < 2.0:
			z = e
	check(z != null, "monstro de teste na frente")
	# Amortecedor: bloqueia de frente e carrega a mola na hora certa
	Hab.choose("joelho", "r", "p_joelho_1")
	p2.kit.slot_cd.erase("p_joelho_1")
	p2.kit.use_slot("r")
	var hp0: float = p2.hp
	p2._invuln = 0.0
	p2.take_damage(5.0, z.position)
	check(p2.hp == hp0 and p2.kit._spring > 0, "Amortecedor segura o golpe da frente e carrega a mola")
	p2.kit.slot_cd.erase("p_joelho_1")
	p2.kit.use_slot("r")
	p2._invuln = 0.0
	p2.take_damage(5.0, p2.position - p2.aim_dir * 3.0)
	check(p2.hp < hp0, "Amortecedor não segura golpe pelas costas")
	# Prego de Breu, cegar e cupom (flags novas dos monstros)
	z.take_hit(0.0, Vector3.ZERO, 0.0, 0, {"pregar": 4.0, "cegar": 3.0, "cupom": 8.0})
	check(z._pin_t > 0 and z._blind_t > 0 and z._cupom_t > 0, "monstro preso, cego e com cupom")
	z.set_physics_process(true)
	await get_tree().create_timer(0.2).timeout # assenta (pode nascer encostado na parede)
	var zpos: Vector3 = z.position
	p2.position = z.position + Vector3(5, 0, 0)
	await get_tree().create_timer(0.6).timeout
	check(z.position.distance_to(zpos) < 0.3, "sombra presa: não anda atrás de ninguém (andou %.2f m)" % z.position.distance_to(zpos))
	check(not z._valid_target(p2), "cego: não acha quem está longe")
	# cupom: quem derruba recupera metade da recarga da última técnica
	p2.kit.last_tech = "tecnica"
	p2.kit.tech_cd = 10.0
	z.take_hit(999.0, Vector3.ZERO, 0.0, p2.peer_id, {})
	await frames(3)
	check(p2.kit.tech_cd <= 5.01, "Cupom: derrubar devolve metade da recarga (%.1f)" % p2.kit.tech_cd)
	# escudo da Reserva de Gordura explode ao quebrar
	var st := {"n": 0}
	p2._guard_n = 0
	p2.add_shield(5.0, 5.0)
	p2.hab_on_shield_break_t = 5.0
	p2.hab_on_shield_break = func(): st["n"] += 1
	p2._invuln = 0.0
	p2.take_damage(20.0, p2.position + p2.aim_dir)
	check(st["n"] == 1, "escudo que quebra dispara a onda da Reserva de Gordura")
	# F1
	var dev: Node = null
	for ch in w2.find_children("*", "Control", true, false):
		if ch.has_method("run") and "_cmd" in ch:
			dev = ch
			break
	check(dev != null and "Modo Britadeira" in dev.run("habs"), "F1: habs lista os poderes novos")
	check(dev != null and "Pistão Duplo" in dev.run("hab q p3") and Hab.loadout("joelho")["q"] == "p_joelho_3", "F1: hab q p3 equipa o poder novo")
	# Prompt: copiar, desfazer e moldura
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("prompt")
	Net.start_game(0)
	await frames(8)
	var w3 := _world()
	w3._story_panel.visible = false
	var p3: Node3D = w3.local_player
	await _poderes_arena(w3, p3, 2)
	var mine := func(): return get_tree().get_nodes_in_group("allies").filter(func(a): return a.owner_id == p3.peer_id and a.is_alive() and not a.is_queued_for_deletion())
	p3.kit.use_technique()
	await frames(4)
	Hab.choose("prompt", "r", "tecnica")
	Hab.choose("prompt", "e", "p_prompt_3")
	p3.kit.use_slot("e")
	await frames(4)
	var list: Array = mine.call()
	check(list.size() == 2 and list.filter(func(a): return a.copia).size() == 1, "Copiar e Colar: rascunho duplicado (cópia marcada)")
	p3.kit.slot_cd.erase("p_prompt_3")
	p3.kit.use_slot("e")
	await frames(4)
	check(mine.call().filter(func(a): return a.copia).size() == 1, "a cópia não é copiada de novo (só uma cópia)")
	p3.kit.tech_cd = 10.0
	Hab.choose("prompt", "e", "p_prompt_1")
	p3.kit.use_slot("e") # desfaz a cópia: sem reembolso
	await frames(4)
	check(mine.call().size() == 1 and p3.kit.tech_cd > 9.0, "Ctrl + Z desfaz o mais novo (a cópia não devolve recarga)")
	p3.kit.slot_cd.erase("p_prompt_1")
	p3.kit.use_slot("e") # desfaz o da técnica: devolve metade
	await frames(4)
	check(mine.call().is_empty() and p3.kit.tech_cd <= 5.01, "Ctrl + Z no rascunho da técnica devolve metade da recarga (%.1f)" % p3.kit.tech_cd)
	Hab.choose("prompt", "q", "p_prompt_4")
	p3.kit.use_slot("q")
	await frames(4)
	check(mine.call().filter(func(a): return a.tipo == "gigante").size() == 1, "Fora da Moldura vazia: boneco de papel gigante")
	p3.kit.tech_cd = 0.0
	p3.kit.use_technique()
	await frames(4)
	p3.kit.slot_cd.erase("p_prompt_4")
	p3.kit.use_slot("q")
	await frames(4)
	check(mine.call().filter(func(a): return a.tipo == "rascunho" and a._giant_t > 0).size() >= 1, "Fora da Moldura com desenho dentro: fica gigante")
	# Raquetador: Match Point com 2º toque na hora certa
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("raquetador")
	Net.start_game(0)
	await frames(8)
	var w4 := _world()
	w4._story_panel.visible = false
	var p4: Node3D = w4.local_player
	await _poderes_arena(w4, p4, 1)
	Hab.choose("raquetador", "q", "p_raquetador_4")
	p4.kit.use_slot("q")
	await get_tree().create_timer(0.75).timeout # bola vai (0,3) e volta (0,45)
	check(PO.pending(p4.kit, "p_raquetador_4"), "Match Point: janela aberta quando a bola chega")
	p4.kit.use_slot("q")
	await get_tree().create_timer(0.35).timeout
	check(PO.pending(p4.kit, "p_raquetador_4") or p4.get_meta("pend_p_raquetador_4", {}).get("n", 0) == 1, "Match Point: rebateu de novo")
	await get_tree().create_timer(1.0).timeout
	check(not PO.pending(p4.kit, "p_raquetador_4"), "Match Point: sem apertar, a jogada acaba")
	# Elimar: Pedido Especial troca a receita do próximo shake
	Net.return_to_lobby()
	await frames(2)
	Net.choose_character("elimar")
	Net.start_game(0)
	await frames(8)
	var p5: Node3D = _world().local_player
	_world()._story_panel.visible = false
	Hab.choose("elimar", "e", "p_elimar_1")
	var r0: String = p5.kit.next_recipe()
	p5.kit.use_slot("e")
	var r1: String = p5.kit.next_recipe()
	check(r0 != r1 and p5.kit.slot_cd.get("p_elimar_1", 0.0) > 0.0, "Pedido Especial sem o Shake no kit: serve meia dose e passa a receita (%s → %s)" % [r0, r1])
	Dev.reset()
	for c in Data.CHARACTER_ORDER:
		Prog._data.erase(c)
	Prog._save()
	_finish()


func _run_v13_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	var main := get_parent()
	main.show_lobby()
	main._describe("palito")
	await frames(10)
	main._heroes._open_picker("q")
	await frames(10)
	await _shot(dir + "/01_lista_Q_palito.png")
	main._heroes._picker.queue_free()
	main._heroes._open_picker("e")
	await frames(10)
	await _shot(dir + "/02_lista_E_palito.png")
	main._heroes._picker.queue_free()
	await frames(3)
	Net.start_solo()
	var shots := [["eclipse", "x_eclipse_08", "e"], ["joelho", "x_joelho_09", "e"], ["prompt", "x_prompt_08", "e"], ["elimar", "x_elimar_09", "e"], ["raquetador", "x_raquetador_09", "e"], ["devorador", "x_devorador_03", "r"]]
	var i := 3
	for sh in shots:
		Net.choose_character(sh[0])
		Net.start_game(0)
		await frames(15)
		var w := _world()
		w._story_panel.visible = false
		if w.tutorial:
			w.tutorial.visible = false
		w.tutorial = null
		var p: Node3D = w.local_player
		if "charges" in p.kit:
			p.kit.charges = 10
		await frames(5)
		p.set_physics_process(false)
		for card in w.find_children("*", "PanelContainer", true, false):
			if "TUTORIAL" in str(card.get_meta("titulo", "")) or card.name.to_lower().contains("tutorial"):
				card.visible = false
		p.aim_dir = Vector3(0, 0, -1)
		var spot: Vector3 = w.ray_end(p.position, p.aim_dir, 4.0)
		p.aim_point = Vector3(spot.x, 0, spot.z)
		for k in 3:
			var e: Node = w.spawn_enemy("zumbi", Vector3(spot.x + k - 1, 0, spot.z - 0.5), 3.0)
		await frames(3)
		for e in get_tree().get_nodes_in_group("enemies"):
			e.set_physics_process(false)
		var shot_k: String = Hab.Categorias.slot_of(sh[0], sh[1])
		Hab.choose(sh[0], shot_k, sh[1])
		p.kit.slot_cd.erase(sh[1])
		p.kit.use_slot(shot_k)
		await get_tree().create_timer(0.9).timeout
		w.camera.position = p.position + Vector3(3.5, 7.5, 5.5)
		w.camera.look_at(p.position + Vector3(0, 0, -2.0))
		await frames(3)
		await _shot(dir + "/%02d_%s.png" % [i, sh[1]])
		i += 1
		Net.return_to_lobby()
		await frames(5)
	for c in Data.CHARACTER_ORDER:
		Prog._data.erase(c)
	Prog._save()
	_finish()


func _run_impact_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Net.start_solo()
	var i := 0
	for c in ["palito", "tatame"]:
		Net.choose_character(c)
		Net.start_game(0)
		await frames(15)
		var w := _world()
		w._story_panel.visible = false
		if w.tutorial:
			w.tutorial.visible = false
		var p: Node3D = w.local_player
		await frames(5)
		w.set_process(false)
		p.aim_dir = Vector3(0, 0, -1)
		p.visual.rotation.y = 0.0
		var z: Node = w.spawn_enemy("zumbi", p.position + Vector3(0, 0, -1.6), 3.0)
		await frames(3)
		z.set_physics_process(false)
		z.hp = 200.0
		z.max_hp = 200.0
		w.camera.position = p.position + Vector3(3.0, 5.5, 4.5)
		w.camera.look_at(p.position + Vector3(0, 0.8, -0.8))
		p.attack()
		for k in 3:
			await get_tree().create_timer(0.045).timeout
			await _shot(dir + "/impacto_%d_%d.png" % [i, k])
		i += 1
		Net.return_to_lobby()
		await frames(5)
	for c in Data.CHARACTER_ORDER:
		Prog._data.erase(c)
	Prog._save()
	_finish()


func _run_updater() -> void:
	var U := preload("res://scripts/atualizador.gd")
	check(U.is_newer("v15", "14") and U.is_newer("v14.1", "14") and not U.is_newer("v14", "14") and not U.is_newer("v13.9", "14"), "compara versões")
	var body := JSON.stringify({"tag_name": "v15", "body": "Novidades", "assets": [{"name": "codigo.txt", "browser_download_url": "x", "size": 1}, {"name": "ScaryBoys_v15.zip", "browser_download_url": "https://exemplo/ScaryBoys_v15.zip", "size": 45000000}]})
	var r: Dictionary = U.parse_release(body)
	check(r.get("tag") == "v15" and str(r.get("url")).ends_with("ScaryBoys_v15.zip") and r.get("size") == 45000000, "acha o zip na versão publicada")
	check(U.parse_release("{}").is_empty() and U.parse_release("[]").is_empty(), "resposta estranha não quebra")
	var m: Dictionary = U.parse_manifest(JSON.stringify({"versao": "15", "url": "https://raw.githubusercontent.com/x/downloads/ScaryBoys_v15.zip", "tamanho": 43000000, "notas": "oi"}))
	check(m.get("tag") == "v15" and str(m.get("url")).ends_with(".zip") and m.get("size") == 43000000, "lê o atualizacao.json")
	check(U.parse_manifest("{}").is_empty() and U.parse_manifest(JSON.stringify({"versao": "15"})).is_empty(), "atualizacao.json incompleto é ignorado")
	# zip falso com um .exe dentro de uma pasta
	var dir := OS.get_user_data_dir().path_join("teste_atualizador")
	DirAccess.make_dir_recursive_absolute(dir)
	var zp := dir.path_join("pacote.zip")
	var zw := ZIPPacker.new()
	zw.open(zp)
	zw.start_file("ScaryBoys_v15/LEIA-ME.md")
	zw.write_file("oi".to_utf8_buffer())
	zw.close_file()
	zw.start_file("ScaryBoys_v15/ScaryBoys.exe")
	var fake := PackedByteArray()
	fake.resize(4096)
	fake.fill(7)
	zw.write_file(fake)
	zw.close_file()
	zw.close()
	var dest := dir.path_join("novo.exe")
	check(U.extract_exe(zp, dest) and FileAccess.get_file_as_bytes(dest).size() == 4096, "tira o .exe de dentro do zip")
	var bat: String = U.bat_script("Meu Jogo.exe")
	check("move /y \"ScaryBoys_novo.exe\" \"Meu Jogo.exe\"" in bat and "start \"\" \"Meu Jogo.exe\"" in bat, "script de troca usa o nome do .exe")
	check(not U.can_auto_update(), "nos testes não tenta se atualizar")
	for f in ["pacote.zip", "novo.exe"]:
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	get_parent().show_title()
	await frames(5)
	var up: Control = get_parent().updater
	check(is_instance_valid(up) and "v" + U.VERSAO in up._info.text, "menu mostra a versão (%s)" % (up._info.text if up else ""))
	_finish()


func _run_poderes_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Data.last_hero = OS.get_environment("HEROI") if OS.get_environment("HEROI") != "" else "eclipse"
	get_parent().show_title()
	await frames(10)
	var menu: Node = null
	for n in get_parent().find_children("*", "Control", true, false):
		if n.get_script() == preload("res://scripts/ui/menu_principal.gd"):
			menu = n
	menu.hab_filter = "personagem"
	menu.hab_slot = OS.get_environment("SLOT") if OS.get_environment("SLOT") != "" else "e"
	menu.show_tab("habilidades")
	await frames(15)
	check(menu.tab == "herois" and menu.hero_open and menu.hero_sub == "habilidades", "Habilidades abre dentro do menu do herói")
	check(not menu._tab_buttons.has("equipamento") and not menu._tab_buttons.has("habilidades"), "abas Equipamento e Habilidades saíram do topo")
	await _shot(dir + "/01_menu_habilidades.png")
	if "menu_only" in OS.get_cmdline_user_args():
		Itens.reset_for_tests()
		for t in ["arma", "armadura", "luva", "bota", "colar", "arma", "pulseira", "escudo", "arma"]:
			Itens.receive("tatame", Itens.make(t, ["comum", "raro", "epico", "lendario"][randi() % 4], 2))
		Itens.receive("tatame", Itens.make_unique("chefe", 2))
		Data.last_hero = "raquetador"
		menu.hero = "raquetador"
		menu.gear_filter = ""
		menu.item_sel = {}
		menu.show_tab("equipamento")
		await frames(20)
		await _shot(dir + "/02_mochila.png")
		menu.gear_filter = "arma"
		menu.item_sel = {"onde": "bolsa", "chave": Itens.bag().find_custom(func(x): return x["tipo"] == "arma")}
		menu._rebuild()
		await frames(20)
		await _shot(dir + "/03_mochila_armas.png")
		menu.gear_filter = ""
		menu.item_sel = {}
		var st_old: Dictionary = Stats._data.duplicate(true)
		var st_old_t: Dictionary = Stats._abates_tipo.duplicate(true)
		for h in ["devorador", "raquetador", "palito", "tatame"]:
			Stats.add(h, "tempo", randf_range(600, 9000))
			var pt := randi_range(10, 40)
			Stats.add(h, "partidas", pt)
			Stats.add(h, "vitorias", randi_range(3, pt))
			for k in ["abates", "chefes", "dano_causado", "maior_golpe", "dano_recebido", "quedas", "levantou", "habilidades", "comida", "itens"]:
				Stats.add(h, k, randf_range(3, 40) * (30.0 if k in ["dano_causado", "dano_recebido", "abates"] else 1.0))
			for t in ["zumbi", "arqueiro", "aranha"]:
				for i in randi_range(5, 30):
					Stats.kill(h, t)
		var m_old := Data.moedas
		Data.moedas = 1250
		Data.moedas_changed.emit()
		menu.show_tab("loja")
		await frames(10)
		await _shot(dir + "/14_loja.png")
		menu.open_settings("sobre")
		await frames(10)
		await _shot(dir + "/17_sobre.png")
		menu._settings.queue_free()
		await frames(2)
		Data.set_key("especial", KEY_G)
		menu.open_settings("controles")
		menu._waiting_key = "rolar"
		menu._show_section("controles")
		await frames(10)
		await _shot(dir + "/16_controles.png")
		menu._settings.queue_free()
		Data.reset_keys()

		Data.moedas = m_old
		Data.moedas_changed.emit()
		menu.show_tab("estatisticas")
		await frames(10)
		await _shot(dir + "/11_estatisticas_todos.png")
		menu.stats_hero = "devorador"
		menu._rebuild()
		await frames(10)
		await _shot(dir + "/12_estatisticas_devorador.png")
		menu.stats_hero = "eclipse"
		menu._rebuild()
		await frames(10)
		await _shot(dir + "/13_estatisticas_vazio.png")
		Stats._data = st_old
		Stats._abates_tipo = st_old_t
		Stats._dirty = false
		menu.show_tab("herois")
		await frames(10)
		await _shot(dir + "/04_elenco.png")
		var areas := menu.find_children("*", "Control", true, false).filter(func(x): return x.get_class() == "Control" and x.gui_input.get_connections().size() > 0 and x.mouse_filter == Control.MOUSE_FILTER_STOP)
		check(areas.size() >= 9, "retratos do elenco aceitam clique (%d)" % areas.size())
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		areas[1].gui_input.emit(click)
		await frames(3)
		check(not menu.hero_open, "1 clique: só mostra a ficha (%s)" % menu.hero)
		await _shot(dir + "/04b_um_clique.png")
		areas = menu.find_children("*", "Control", true, false).filter(func(x): return x.get_class() == "Control" and x.gui_input.get_connections().size() > 0 and x.mouse_filter == Control.MOUSE_FILTER_STOP)
		click.double_click = true
		areas[1].gui_input.emit(click)
		await frames(3)
		check(menu.hero_open, "2 cliques: abre o menu do herói")
		menu.hero_open = false
		menu._rebuild()
		await frames(3)
		var n := 5
		for h in ["devorador", "raquetador"]:
			menu._open_hero(h)
			for sub in ["habilidades", "inventario", "descricao"]:
				menu.hero_sub = sub
				menu._rebuild()
				await frames(20)
				await _shot(dir + "/%02d_%s_%s.png" % [n, h, sub])
				n += 1
		check(menu.hero_open, "menu do herói abre ao clicar no personagem")
		menu.show_tab("herois")
		check(not menu.hero_open, "clicar em Heróis volta pro elenco")
		Itens.reset_for_tests()
		_finish()
		return
	Net.start_solo()
	var shots := [["devorador", "p_devorador_4", "e", 0.3], ["joelho", "p_joelho_4", "e", 1.0], ["eclipse", "p_eclipse_2", "r", 0.4], ["elimar", "p_elimar_2", "r", 0.6]]
	var i := 2
	for sh in shots:
		Net.choose_character(sh[0])
		Net.start_game(0)
		await frames(15)
		var w := _world()
		w._story_panel.visible = false
		if w.tutorial:
			w.tutorial.visible = false
		w.tutorial = null
		var p: Node3D = w.local_player
		await _poderes_arena(w, p, 4)
		var shot_k: String = Hab.Categorias.slot_of(sh[0], sh[1])
		Hab.choose(sh[0], shot_k, sh[1])
		p.kit.slot_cd.erase(sh[1])
		p.kit.use_slot(shot_k)
		await get_tree().create_timer(sh[3]).timeout
		await _shot(dir + "/%02d_%s.png" % [i, sh[1]])
		i += 1
		Net.return_to_lobby()
		await frames(3)
	_finish()


func _run_title_photo() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	var U := preload("res://scripts/atualizador.gd")
	U._checked = true
	U._latest = {"tag": "v15", "url": "x", "size": 1, "notas": "Novidades"}
	get_parent().show_title()
	await frames(10)
	await _shot(dir + "/titulo_atualizar.png")
	U._latest = {}
	_finish()


## Heróis com o kit padrão (técnica, especial, extra, SB-Poderes, expansão). O CEO tem kit próprio de 13 habilidades.
func _herois_base() -> Array:
	return Data.CHARACTER_ORDER.filter(func(c): return c != "ceo")


# ---------- CEO das Apostas: moedas, custos e as 13 habilidades ----------
# ---------- Ilha da Fome · Ato 1 ----------

## Leva o jogador até o objeto e aperta F (pede pro anfitrião, que aqui é o próprio jogo).
func _use_obj(w: Node3D, id: String) -> void:
	var m: Node3D = w.missao
	var p: Node3D = w.local_player
	p.position = m.cell_pos(m.objs[id]) + Vector3(0.6, 0, 0.6)
	await frames(2)
	if m.reading():
		m._reader.visible = false
	m.interact()
	await frames(1)
	if m.reading():
		m._reader.visible = false

## Puzzle do farol: lanterna apagada, puxa a alavanca, acende e o fantasma gigante sobe do mar.
func _run_farol_photo() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = ["cap1"]
	Data.tutorial = false
	Data.atos = {}
	var w: Node3D = await _photo_game("devorador", _ci("ilha1_ato1"))
	var p: Node3D = w.local_player
	var m: Node3D = w.missao
	w._story_panel.visible = false
	w._mob_spots.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p._invuln = 9999.0
	var t: Node3D = w.terreno_node
	check(m.objs.has("farol_lanterna") and not t.farol_aceso and not t._luz_farol.visible, "farol começa com a lanterna apagada")
	p.position = m.cell_pos(m.objs["farol_lanterna"]) + Vector3(0.6, 0, 1.6)
	p.position.y = w.ground_y(p.position)
	await get_tree().create_timer(1.5).timeout
	check(m.nearest(p.position) == "farol_lanterna" and m._allowed("farol_lanterna"), "alavanca da lanterna dá pra puxar logo no começo (opcional)")
	await _shot(dir + "/farol_1_apagado.png")
	await _use_obj(w, "farol_lanterna")
	await get_tree().create_timer(2.6).timeout
	check(t.farol_aceso and t._luz_farol.visible, "puxou: a lanterna acende e o facho gira")
	await get_tree().create_timer(1.0).timeout
	check(is_instance_valid(t.fantasma), "o fantasma gigante aparece no mar")
	var gp: Vector3 = t.ponto_fantasma()
	check(w._cell_at(floori(gp.x / 2.0), floori(gp.z / 2.0)) in ["~", "#", ""] or floori(gp.x / 2.0) >= str(w._rows[0]).length(), "ele fica no mar, fora da ilha")
	await get_tree().create_timer(2.5).timeout
	await _shot(dir + "/farol_2_fantasma.png")
	await get_tree().create_timer(3.0).timeout
	await _shot(dir + "/farol_3_bracos.png")
	check(not m._interactable("farol_lanterna"), "depois de aceso, não puxa de novo")
	await get_tree().create_timer(10.0).timeout
	check(not is_instance_valid(t.fantasma) and t.farol_aceso, "o fantasma afunda e some; o farol continua aceso")
	await _shot(dir + "/farol_4_aceso.png")
	_finish()

func _run_ato1() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = []
	Data.registros = []
	Data.atos = {}
	var i := _ci("ilha1_ato1")
	check(i == 1, "Ato 1 da Ilha da Fome vem logo depois do tutorial (índice %d)" % i)
	check(_ci("cap7") < 0, "o antigo capítulo 7 saiu")
	check(str(Data.chapter(0)["titulo"]).begins_with("Tutorial"), "o primeiro é o tutorial (%s)" % Data.chapter(0)["titulo"])
	check(str(Data.chapter(1)["titulo"]).begins_with("Capítulo 1 — Ilha da Fome"), "menu: Capítulo 1 — Ilha da Fome (%s)" % Data.chapter(1)["titulo"])
	check(not Data.chapter_unlocked(1), "trancado até vencer o tutorial")
	Data.completed = ["cap1"]
	check(Data.chapter_unlocked(1) and not Data.chapter_unlocked(2), "vencer o tutorial libera a Ilha da Fome (e só ela)")
	var fm: Array = Fichas.monstros(Data.chapter(1))
	check(fm.size() == 21, "a ficha da Ilha da Fome lista os 7 monstros de cada ato (%d)" % fm.size())
	Net.choose_character("devorador")
	Net.start_game(1)
	await frames(15)
	var w := _world()
	w._story_panel.visible = false
	var m: Node3D = w.missao
	var p: Node3D = w.local_player
	check(m != null and w.terreno == "ilha", "mapa aberto com terreno de ilha e missão")
	check(w._rows.size() >= 150 and w._rows[0].length() >= 200, "mapa grande (%dx%d células)" % [w._rows[0].length(), w._rows.size()])
	check(get_tree().get_nodes_in_group("enemies").size() <= 8, "monstros só nascem perto do jogador (%d vivos no começo)" % get_tree().get_nodes_in_group("enemies").size())
	w._mob_spots.clear() # o resto do teste do mapa roda sem monstros (eles têm teste próprio)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	check(m.etapas.size() >= 18, "%d objetivos no ato" % m.etapas.size())
	var areas := []
	for st in m.etapas:
		if not int(st["area"]) in areas:
			areas.append(int(st["area"]))
	check(areas == range(20), "objetivos seguem a ordem do guia: Ato 1 (porto ... celeiro), Ato 2 (pomar ... Grande Arena) e Ato 3 (fortalezas ... arena final) %s" % [areas])
	check(m.etapas.filter(func(e): return int(e.get("ato", 1)) == 2).size() >= 15, "Ato 2 continua no mesmo mapa, depois do celeiro")
	check(m.etapas.filter(func(e): return int(e.get("ato", 1)) == 3).size() >= 15 and str(m.etapas[m.etapas.size() - 1]["id"]) == "z2", "Ato 3 continua no mesmo mapa, depois da Grande Arena, e termina no Clone")
	var regs := 0
	for id in m.objs:
		if str(m.objs[id]["tipo"]) == "registro":
			regs += 1
	check(regs == 15, "15 registros dos moradores no mapa (6 do Ato 1, 5 do Ato 2, 4 do Ato 3)")
	check(not m.etapas.any(func(e): return str(e["tipo"]) == "ler" or str(e.get("alvo", "")).begins_with("registro")), "registros são segredo: nenhum objetivo manda ler")
	check(not m._counter.text.contains("Registros"), "contador não revela os registros antes de achar o primeiro (%s)" % m._counter.text)
	check(w._objective.text.contains("Porto abandonado"), "objetivo no topo (%s)" % w._objective.text)
	await frames(5)
	check(not m._arrow.visible and w._objective.position.x < 60 and w._objective.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT, "objetivo no canto superior esquerdo, sem seta")
	print("[ato1] enfeites chatos numa célula (máx): ", w.terreno_node.max_decal)
	check(w.terreno_node.max_decal <= 41, "enfeites do chão cada um no seu nível, sem empate (máx %d)" % w.terreno_node.max_decal)
	check(w.minimapa != null and w.minimapa.visible and InputMap.has_action("mapa"), "minimapa no canto e tecla M")
	w.toggle_map()
	await frames(3)
	check(w.mapa_cheio.visible and not w.minimapa.visible, "M abre o mapa inteiro")
	w.toggle_map()
	await frames(2)
	check(not w.mapa_cheio.visible and w.minimapa.visible, "M fecha o mapa")
	var redondo_antes := Data.minimapa_redondo
	check(w.minimapa.size.x <= 270.0 and w.minimapa.material is ShaderMaterial, "minimapa menor (%d px) e com recorte" % int(w.minimapa.size.x))
	Data.minimapa_redondo = true
	await frames(2)
	check(bool(w.minimapa.material.get_shader_parameter("redondo")), "minimapa redondo pela configuração")
	Data.minimapa_redondo = false
	await frames(2)
	check(not bool(w.minimapa.material.get_shader_parameter("redondo")), "minimapa quadrado pela configuração")
	Data.minimapa_redondo = redondo_antes
	# casas: placa com o nome na porta, cor própria; baús dentro das casas abrem com F
	var casas: Array = w.chapter.get("casas", [])
	var placas := 0
	var baus_dentro := 0
	var baus := []
	var livros_ok := true
	for o in w.chapter["missao"]["objetos"]:
		if o.get("placa", false):
			placas += 1
		var dentro := false
		for h in casas:
			var r: Array = h["rect"]
			if int(o["cel"][0]) > int(r[0]) and int(o["cel"][0]) < int(r[2]) and int(o["cel"][1]) > int(r[1]) and int(o["cel"][1]) < int(r[3]):
				dentro = true
		if str(o["tipo"]) == "bau" and int(o["cel"][1]) >= ILHA_DY:
			baus.append(str(o["id"]))
			if dentro:
				baus_dentro += 1
		if str(o["tipo"]) in ["registro", "investigar"] and not dentro and not str(o["id"]) in ["arvore_marcada", "mural_portoes", "registro_15"]: # árvore, brasão no portão e o convite pregado no portão da arena
			livros_ok = false
			print("[ato1] livro fora de casa: ", o["id"])
	check(casas.size() > 30 and placas >= casas.size() - 2, "placa na frente das casas (%d casas, %d placas)" % [casas.size(), placas])
	var cores := {}
	for h in casas:
		cores[int(h["cor"])] = true
	check(cores.size() >= 6, "casas com cores diferentes (%d cores)" % cores.size())
	check(baus.size() >= 4 and baus.size() <= 10 and baus_dentro == baus.size(), "poucos baús, todos dentro das casas (%d/%d)" % [baus_dentro, baus.size()])
	check(livros_ok, "registros e investigações ficam numa mesa dentro de casa")
	check(w.entities.get_children().filter(func(n): return n.get("kind") == "bau").is_empty(), "baú não é mais pego passando por cima")
	var b0: String = baus[0]
	var bpos: Vector3 = m.cell_pos(m.objs[b0])
	var ppos0: Vector3 = p.position
	p.position = bpos + Vector3(1.4, 0, 0)
	await frames(3)
	check(m.nearest(p.position) == b0 and m._interactable(b0), "baú: aperta F pra abrir")
	m.interact()
	await frames(6)
	check(m.feito.has(b0) and not m._interactable(b0), "baú aberto (não abre de novo)")
	check(w.terreno_node.total_solidos > 500, "enfeites com física (%d)" % w.terreno_node.total_solidos)
	p.position = ppos0
	await frames(3)
	# portões começam fechados e bloqueiam
	check(not m.abertos.has("ponte") and w._cell_at(74, 142 + ILHA_DY) == "#", "ponte levadiça erguida bloqueia a passagem")
	# relevo: morro do farol, rampa da torre, borda do penhasco, vila em degraus, moinho no alto
	check(w.cell_h(9, 121 + ILHA_DY) >= 5.5, "alto da colina do porto (%.1f m)" % w.cell_h(9, 121 + ILHA_DY))
	var fr: Array = w.chapter.get("farol", [])
	check(fr.size() == 4 and w._cell_at(int(fr[0]) + 2, int(fr[1]) + 2) == "#" and int(fr[0]) > 150, "farol de pé nos campos, base bloqueada (%s)" % str(fr))
	check(is_instance_valid(w.terreno_node._luz_farol), "luz do farol girando")
	check(not w.terreno_node.ver_atraves, "transparência desligada")
	var nomes := []
	for o in w.chapter["missao"]["objetos"]:
		nomes.append(str(o["id"]))
	check(not "topo_farol" in nomes and "manivela_colina" in nomes and "farol_porta" in nomes, "sem placa do topo do farol; manivela no alto da colina; porta do farol")
	check(w.cell_h(183, 26 + ILHA_DY) > w.cell_h(170, 110 + ILHA_DY) + 2.0, "moinho no alto da colina (%.1f m)" % w.cell_h(183, 26 + ILHA_DY))
	check(w.cell_h(115, 120 + ILHA_DY) > w.cell_h(115, 158 + ILHA_DY) + 2.0, "vila desce em degraus até a praia")
	p.position = w._cell_center(Vector2i(9, 121 + ILHA_DY))
	await frames(3)
	check(p.position.y > 5.0, "herói fica no alto da colina (y %.1f)" % p.position.y)
	check(w.terrain_speed(w._cell_center(Vector2i(205, 120 + ILHA_DY))) < 0.6 and w.terrain_speed(w._cell_center(Vector2i(6, 135 + ILHA_DY))) < 0.6, "nas bordas do penhasco o herói se esgueira devagar")
	# nado: mar perto da costa; barris boiando com itens; monstros não entram na água
	var nado: Array = w.chapter.get("nado", [])
	check(nado.size() > 500, "tem mar pra nadar perto da costa (%d células)" % nado.size())
	var sc := Vector2i(int(nado[0][0]), int(nado[0][1]))
	var barris: Array = []
	for n in w.find_children("*", "", true, false):
		if "kind" in n and str(n.get("kind")) == "barril":
			barris.append(n)
	check(barris.size() >= 10, "barris boiando no mar (%d)" % barris.size())
	var bar: Node3D = barris[0]
	p.position = Vector3(bar.position.x + 3.0, 0, bar.position.z)
	await frames(2)
	check(w.swimming_at(bar.position), "barril fica numa parte onde dá pra nadar")
	p.position = bar.position + Vector3(0.3, 0, 0)
	await frames(3)
	check(p.swimming and p.position.y < -0.5, "herói nada (afunda até o peito: y %.2f)" % p.position.y)
	check(is_equal_approx(w.terrain_speed(p.position), 0.55), "nadando anda mais devagar")
	await frames(10)
	check(not is_instance_valid(bar) or bar.is_queued_for_deletion(), "pegou o barril boiando")
	check(Data.get_meta("nadou", false), "aviso de nado aparece")
	var e0: Node = get_tree().get_nodes_in_group("enemies")[0] if get_tree().get_nodes_in_group("enemies").size() > 0 else null
	check(e0 == null or (int(e0.collision_mask) & 8) != 0, "monstros batem na água (não entram nadando)")
	p.position = w._cell_center(Vector2i(40, 160 + ILHA_DY))
	# não dá pra pular etapa
	await _use_obj(w, "mecanismo_ponte")
	check(not m.feito.has("mecanismo_ponte"), "mecanismo da ponte não funciona antes de achar as manivelas")
	# fogueira salva ponto de retorno
	p.position = m.cell_pos(m.objs["fogo_cais"])
	await get_tree().create_timer(0.6).timeout
	check(m.fogo == "fogo_cais", "fogueira vira ponto de retorno")
	# fogueira cura quem fica perto
	p.hp = p.max_hp * 0.5
	await get_tree().create_timer(2.3).timeout
	var curou: float = p.hp - p.max_hp * 0.5
	check(curou >= p.max_hp * 0.15, "perto da fogueira a vida volta aos poucos (+%.1f em 2 s)" % curou)
	var perto_fogo: Vector3 = p.position
	p.position = perto_fogo + Vector3(20, 0, 0)
	p.hp = p.max_hp * 0.5
	await get_tree().create_timer(2.3).timeout
	check(is_equal_approx(p.hp, p.max_hp * 0.5), "longe da fogueira não cura (%.1f)" % p.hp)
	p.position = perto_fogo
	p.hp = p.max_hp
	# joga o ato inteiro, etapa por etapa
	var guard := 0
	while not m.fim and guard < 200:
		guard += 1
		var st: Dictionary = m.current()
		var before: int = m.step
		match str(st["tipo"]):
			"ler", "usar":
				await _use_obj(w, str(st["alvo"]))
			"sequencia":
				check(m.seq.is_empty(), "sequência começa vazia em %s (nada sobra da etapa anterior)" % st["id"])
				if str(st["id"]) == "m3" and not m.get_meta("errou", false):
					m.set_meta("errou", true)
					await _use_obj(w, str(st["ordem"][1]))
					check(m.seq.is_empty() and not m.abertos.has("fundos"), "lampião fora de ordem apaga tudo")
				for id in st["ordem"]:
					await _use_obj(w, str(id))
			"rastro":
				var nid: String = m._next_trail(str(st["grupo"]))
				await _use_obj(w, nid)
			"girar":
				for o in m._objs_of_step(m.step):
					var gid := str(o["id"])
					var tries := 0
					while m.giro(gid) != int(o["alvo"]) and tries < 4:
						await _use_obj(w, gid)
						tries += 1
				check(m._step_done(m.step - 1) or m.step > before, "espantalhos virados pro moinho")
			"investigar", "coletar", "moradores":
				for o in m._objs_of_step(m.step):
					if not m.feito.has(str(o["id"])):
						await _use_obj(w, str(o["id"]))
						break
			"alavancas":
				# acha a combinação certa (cada alavanca no máximo uma vez)
				var levers := []
				for o in m._objs_of_step(m.step):
					levers.append(str(o["id"]))
				levers.sort()
				var sol := []
				for mask in range(1, 16):
					var st2 := {}
					for b in 4:
						if mask & (1 << b):
							for gname in m.objs[levers[b]]["alterna"]:
								st2[gname] = not st2.get(gname, false)
					var ok := true
					for gname in st["portoes"]:
						ok = ok and st2.get(gname, false)
					if ok:
						sol.append(mask)
				check(sol.size() == 1, "puzzle das alavancas tem uma solução só")
				var mobs0 := get_tree().get_nodes_in_group("enemies").size()
				for b in 4:
					if sol[0] & (1 << b):
						await _use_obj(w, levers[b])
				await get_tree().create_timer(4.5).timeout
				if m.ato_de(m.step) == 1:
					var pontes_emb: int = st["portoes"].filter(func(g): return m._emboscou.has(g)).size()
					var mobs1 := get_tree().get_nodes_in_group("enemies").size()
					check(m._emboscou.size() >= 3 + 4 and pontes_emb == 4 and mobs1 - mobs0 >= 3 * 4 + 4 * 6,
						"emboscadas: cada alavanca e cada ponte soltam um bando (%d pontes, +%d monstros)" % [pontes_emb, mobs1 - mobs0])
				var sumiu := true
				for lv in levers:
					sumiu = sumiu and not (m._nodes[lv] as Node3D).visible
				check(sumiu, "resolvido o puzzle, as alavancas fazem a animação final e somem")
				var deitada := true
				var tem_ponte := false
				for gname in st["portoes"]:
					var hinge: Node3D = m._gate_nodes[gname]["vis"].get_node_or_null("Dobradica")
					if hinge == null:
						deitada = deitada and m.abertos.has(gname) # grade (Ato 3): só abre
						continue
					tem_ponte = true
					deitada = deitada and absf(absf(hinge.rotation.x) + absf(hinge.rotation.z) - PI / 2.0) < 0.05
				check(deitada, "as pontes dos portões desceram e ficaram deitadas" if tem_ponte else "as grades dos depósitos abriram")
			"chefe" when str(st["id"]) == "g2":
				await get_tree().create_timer(0.5).timeout
				var b2: Node3D = w.boss
				check(is_instance_valid(b2) and b2.kind == "mestre_competicoes" and str(b2.stats["nome"]) == "O Mestre das Competições", "entrar na Grande Arena chama o Mestre das Competições")
				check(is_instance_valid(b2) and b2._slot.has_model() and str(b2._slot.model.scene_file_path).ends_with("mestre_competicoes.tscn"), "Mestre das Competições com modelo próprio")
				check(not m.fim and not w._ended, "o Ato 2 só termina quando o guardião cai")
				check(w._objective.text.contains("Mestre das Competições"), "objetivo: derrotar o Mestre das Competições (%s)" % w._objective.text)
				if is_instance_valid(b2):
					b2._apply_damage(b2.hp + 10.0, Color.WHITE)
				await frames(3)
				check(not m.fim and not w._ended, "o Mestre das Competições cai mas o capítulo continua: o Ato 3 é no mesmo mapa")
				check(m.abertos.has("saida_arena"), "a saída leste da Grande Arena abre (ponte pro coliseu)")
				check(m._act_shown == 3 and m._act_big.text == "ATO 3" and m._act_sub.text == "O Coliseu do Banquete", "aparece ATO 3 grande na tela (%s)" % m._act_big.text)
				check(Data.ato_salvo("ilha1_ato1") == 3, "o Ato 3 fica salvo")
				await get_tree().create_timer(6.5).timeout # o Mestre some
				# bug do bot: com o chefe morto, se todos caíssem ninguém voltava (world.boss apontava pra um objeto liberado)
				p._go_down()
				await get_tree().create_timer(3.8).timeout
				check(not p.downed and not w._ended and p.position.distance_to(m.checkpoint_pos()) < 3.0, "depois de um chefe morto, todos caídos ainda voltam de pé na fogueira")
			"chefe" when str(st["id"]) == "z2":
				await get_tree().create_timer(0.5).timeout
				var cl: Node3D = w.boss
				check(is_instance_valid(cl) and cl.kind == "clone_devorador" and str(cl.stats["nome"]) == "O Clone do Devorador", "entrar na arena final chama o Clone do Devorador")
				check(is_instance_valid(cl) and cl._slot.has_model() and str(cl._slot.model.scene_file_path).ends_with("clone_devorador.tscn"), "Clone com modelo próprio")
				check(w._objective.text.contains("Clone"), "objetivo: derrotar o Clone (%s)" % w._objective.text)
				if is_instance_valid(cl):
					cl._apply_damage(cl.hp + 10.0, Color.WHITE)
					await frames(3)
					check(cl.is_alive() and cl.fase == 2 and absf(cl.hp - cl.max_hp * 0.65) < 0.5, "um golpe enorme não pula a fase: trava em 390 e entra na fase 2 (%.0f, fase %d)" % [cl.hp, cl.fase])
					cl._apply_damage(50.0, Color.WHITE)
					check(absf(cl.hp - cl.max_hp * 0.65) < 0.5, "na transição ele não toma dano")
					await get_tree().create_timer(3.3).timeout
					cl._apply_damage(cl.hp + 10.0, Color.WHITE)
					await frames(3)
					check(cl.is_alive() and cl.fase == 3 and absf(cl.hp - cl.max_hp * 0.30) < 0.5, "trava em 180 e entra na fase 3")
					await get_tree().create_timer(3.3).timeout
					cl._apply_damage(cl.hp + 10.0, Color.WHITE)
				await frames(3)
				check(m.fim, "o Clone do Devorador cai: fim da ilha")
			"chefe":
				await get_tree().create_timer(0.5).timeout
				var b: Node3D = w.boss
				check(is_instance_valid(b) and b.kind == "dono_despensa" and str(b.stats["nome"]) == "O Mestre da Despensa", "entrar no Grande Celeiro chama o Mestre da Despensa")
				check(not m.fim and not w._ended, "o ato só termina quando o guardião cai")
				check(w._objective.text.contains("Mestre da Despensa"), "objetivo: derrotar o guardião (%s)" % w._objective.text)
				if is_instance_valid(b):
					b._apply_damage(b.hp + 10.0, Color.WHITE)
				await frames(3)
				check(not m.fim and not w._ended, "o Mestre cai mas o capítulo continua: o Ato 2 é no mesmo mapa")
				check(m.abertos.has("porta_fundos"), "a porta dos fundos do Grande Celeiro abre")
				check(m._act_shown == 2 and m._act_big.text == "ATO 2" and m._act_sub.text == "A Floresta da Competição", "aparece ATO 2 grande na tela (%s)" % m._act_big.text)
				check(Data.ato_salvo("ilha1_ato1") == 2, "o Ato 2 fica salvo (quem sair recomeça no celeiro)")
				await get_tree().create_timer(3.2).timeout
				var fading := false
				var alphas := []
				for n in w.get_children():
					var sl: Node = n.get_node_or_null("Modelo")
					if sl and sl.get("_alpha") != null:
						alphas.append(snapped(float(sl.get("_alpha")), 0.01))
						if float(sl.get("_alpha")) < 0.9 and float(sl.get("_alpha")) > 0.0:
							fading = true
				check(fading, "o chefe caído vai ficando transparente %s" % [alphas])
				check(m._act_root.modulate.a > 0.5, "título do ato aparece suave e fica na tela")
				await get_tree().create_timer(5.0).timeout
				check(m._act_root.modulate.a < 0.05, "e some suave depois")
			"chegar" when str(st["id"]) != "a4":
				var r2: Array = st["rect"]
				p.position = w._cell_center(Vector2i((int(r2[0]) + int(r2[2])) / 2, (int(r2[1]) + int(r2[3])) / 2))
				await get_tree().create_timer(0.6).timeout
			"chegar":
				# antes do fim: registros secretos (explorando), atalho opcional e volta na fogueira quando todos caem
				for id in m.objs:
					if str(m.objs[id]["tipo"]) == "registro" and int(m.objs[id].get("numero", 0)) <= 6:
						await _use_obj(w, id)
				check(m.lidos.size() == 6 and Data.registros.size() == 6, "explorando acha os 6 registros secretos do Ato 1 e eles ficam no save")
				check(m._counter.text.contains("Registros secretos 6/15"), "contador aparece depois de achar (%s)" % m._counter.text)
				m.lidos.clear()
				var haste: Node3D = m._nodes["alavanca_beco"].get_node("Haste")
				await _use_obj(w, "alavanca_beco")
				check(m.abertos.has("beco"), "alavanca abre o atalho do beco")
				check(m._nodes["alavanca_beco"].visible and m._lever_busy.has("alavanca_beco"), "alavanca não some: a haste anima ao puxar")
				await get_tree().create_timer(0.8).timeout
				check(is_equal_approx(haste.rotation.x, 0.6) and m._nodes["alavanca_beco"].visible, "haste terminou abaixada e a alavanca continua lá")
				m.fogo = "fogo_patio"
				p._go_down()
				await get_tree().create_timer(3.8).timeout
				check(not p.downed and p.position.distance_to(m.checkpoint_pos()) < 3.0 and not w._ended, "todos caídos: voltam de pé na última fogueira")
				var r: Array = st["rect"]
				p.position = w._cell_center(Vector2i((int(r[0]) + int(r[2])) / 2, (int(r[1]) + int(r[3])) / 2))
				await get_tree().create_timer(0.6).timeout
		await frames(1)
		if m.step == before and str(st["tipo"]) in ["ler", "usar", "sequencia", "alavancas", "chegar", "chefe"]:
			check(false, "etapa %s não avançou" % st["id"])
			break
		if str(st["id"]) == "p5":
			check(m.abertos.has("ponte") and w._cell_at(74, 142 + ILHA_DY) != "#", "ponte desce e libera a vila")
		if str(st["id"]) == "c5":
			check(m.abertos.has("porteira_mercado"), "moinho ligado abre a porteira do mercado")
	check(m.fim, "Atos 1, 2 e 3 concluídos do começo ao fim (%d passos)" % guard)
	for gname in m.portoes:
		if not gname in ["beco", "atalho_porto"]:
			check(m.abertos.has(gname), "portão %s aberto no fim" % gname)
	check(m.lidos.is_empty(), "dá pra terminar o ato sem ler nenhum registro")
	check(m.objective_text() == "Ilha concluída!", "no fim aparece Ilha concluída! (%s)" % m.objective_text())
	await get_tree().create_timer(6.5).timeout # tempo pro chefe sumir
	check(w._ended and "ilha1_ato1" in Data.completed, "derrotar o Clone do Devorador conclui a Ilha da Fome")
	check(Data.chapter_unlocked(2), "e libera o próximo capítulo")
	await _test_mobs_dormem(w, p)
	await _test_mobs_ato1()
	await _test_golpes_no_alto()
	_finish()

## Monstros do Ato 1 (fichas do guia): modelo próprio, vida/defesa e todos atacam o jogador. Depois, o Mestre da Despensa.
const FICHAS_ATO1 := {"catador": [20, 1, 0.03], "faminto": [25, 2, 0.05], "ladrao": [22, 1, 0.04], "cozinheiro": [30, 2, 0.08],
	"guardiao_despensa": [45, 2, 0.18], "padeiro": [22, 2, 0.05], "mimico": [35, 3, 0.10]}

const SEQ_REF := 2.0
func _test_mobs_ato1() -> void:
	Net.return_to_lobby()
	await frames(3)
	Net.choose_character("devorador")
	Net.start_game(_ci("ilha1_ato1"))
	await frames(15)
	var w := _world()
	w._story_panel.visible = false
	w._mob_spots.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var p: Node3D = w.local_player
	var m: Node3D = w.missao
	var spots: Array = w.chapter["missao"]["inimigos"]
	var areas_tipos := {}
	for sp in spots:
		var k := "%d:%s" % [int(sp["area"]), str(sp["tipo"])]
		areas_tipos[k] = true
	for need in ["0:catador", "0:faminto", "1:faminto", "1:ladrao", "1:mimico", "2:catador", "2:faminto", "2:padeiro",
			"3:cozinheiro", "3:ladrao", "3:mimico", "4:guardiao_despensa", "4:cozinheiro", "4:padeiro"]:
		check(areas_tipos.has(need), "monstro do guia na área certa: %s" % need)
	check(spots.size() >= 40, "monstros espalhados pelo ato (%d pontos)" % spots.size())
	var base: Vector3 = w._cell_center(Vector2i(40, 162 + ILHA_DY))
	for kind in FICHAS_ATO1:
		var f: Array = FICHAS_ATO1[kind]
		p.max_hp = 9999.0
		p.hp = 9999.0
		p.position = base
		await frames(2)
		var e: Node3D = w.spawn_enemy(kind, base + Vector3(0, 0, -6.0 if kind in ["cozinheiro", "padeiro"] else -2.5), 1.0)
		await frames(3)
		check(e._slot.has_model() and str(e._slot.model.scene_file_path).ends_with(".tscn"), "%s: modelo 3D em blocos com animações" % kind)
		check(is_equal_approx(e.max_hp, float(f[0])) and is_equal_approx(float(e.stats["damage"]), float(f[1])) and is_equal_approx(float(e.stats["defesa"]), float(f[2])),
			"%s: ficha do guia (vida %.0f, dano %.0f, defesa %.0f%%)" % [kind, e.max_hp, e.stats["damage"], float(e.stats["defesa"]) * 100])
		for st in ["parado", "andar", "atacar", "dano", "morrer"]:
			if not e._slot.has_state(st):
				check(false, "%s: falta a animação %s" % [kind, st])
		var hp0: float = p.hp
		var t := 0.0
		while t < 9.0 and p.hp >= hp0:
			await get_tree().create_timer(0.25).timeout
			t += 0.25
			p.position = base
			p.rolling = false
		check(p.hp < hp0, "%s ataca o jogador (%.1f de dano em %.1f s)" % [kind, hp0 - p.hp, t])
		# defesa: 10 de dano pelas costas vira 10 × (1 − defesa)
		var hpb: float = e.hp
		e._stun = 0.0
		e.take_hit(10.0, -e.global_transform.basis.z, 0.0, 0, {}) # empurra pra frente = veio de trás
		var took: float = hpb - e.hp
		check(absf(took - 10.0 * (1.0 - float(f[2]))) < 0.05 or e.hp <= 0.0, "%s: defesa da ficha reduz o dano (%.2f de 10)" % [kind, took])
		if is_instance_valid(e):
			e.queue_free()
		await frames(2)
	# ---- Mestre da Despensa
	p.position = base
	await frames(2)
	var b: Node3D = w.spawn_enemy("dono_despensa", base + Vector3(0, 0, -3.0), 1.0)
	await frames(3)
	check(b.is_boss() and is_equal_approx(b.max_hp, 300.0 * float(w.chapter.get("vida_chefes", 1.0))) and is_equal_approx(float(b.stats["damage"]), 4.0) and is_equal_approx(float(b.stats["defesa"]), 0.18),
		"Mestre da Despensa: ficha do guia (vida 300, dano 4, defesa 18%%)")
	check(b._slot.has_model() and str(b._slot.model.scene_file_path).contains("mestre_despensa"), "Mestre com modelo próprio")
	for st in ["pancada", "pancada_prep", "escudo", "escudo_prep", "chuva", "invocar", "morrer"]:
		check(b._slot.has_state(st), "Mestre tem a animação %s" % st)
	b.set_physics_process(false)
	var to_p: Vector3 = p.position - b.position
	b.rotation.y = atan2(-to_p.x, -to_p.z)
	# fora do escudo: só a defesa
	var h0: float = b.hp
	b.take_hit(10.0, -to_p.normalized(), 0.0, 0, {})
	check(absf((h0 - b.hp) - 8.2) < 0.05, "de frente, sem escudo: só a defesa (%.2f)" % (h0 - b.hp))
	# Escudo da Despensa: de frente segura quase tudo, pelo lado passa
	b.state = b.State.WINDUP
	b.attack_name = "escudo"
	h0 = b.hp
	b.take_hit(10.0, -to_p.normalized(), 0.0, 0, {})
	var front: float = h0 - b.hp
	h0 = b.hp
	b.take_hit(10.0, to_p.normalized().cross(Vector3.UP), 0.0, 0, {})
	var side: float = h0 - b.hp
	check(front < 2.0 and absf(side - 8.2) < 0.05, "Escudo da Despensa: frente protegida (%.2f), lado aberto (%.2f)" % [front, side])
	# Pancada de Panela: 5 de dano na área marcada, e fica exposto
	b.state = b.State.IDLE
	p.hp = 100.0
	p._invuln = 0.0
	p.take_damage(5.0, b.position) # referência: 5 de dano bruto nesse herói
	await frames(1)
	var ref5: float = 100.0 - p.hp
	p.hp = 100.0
	p._invuln = 0.0
	b._leap_to = Vector3(p.position.x, 0, p.position.z)
	b.attack_name = "pancada"
	b._attack()
	await frames(3)
	check(ref5 > 0.0 and absf((100.0 - p.hp) - ref5 * 3.0) < 0.01, "Pancada de Panela tira 5 × 3 (dano do Ato 1 triplicado) (%.2f = %.2f depois das defesas do herói)" % [100.0 - p.hp, ref5])
	check(b._stun > 0.9, "depois da pancada o Mestre fica exposto")
	# Chuva do Banquete: no máximo 3 pratos de 1 por personagem
	p.hp = 100.0
	b._stun = 0.0
	b.enraged = true
	b.attack_name = "chuva"
	b._attack()
	check(b._marks.size() == 4, "Fúria: 4 pratos no personagem (%d)" % b._marks.size())
	for k in 12:
		p.position = Vector3(b._marks[0][0].x, p.position.y, b._marks[0][0].z) if not b._marks.is_empty() else p.position
		p._invuln = 0.0
		b._island_tick(0.2)
		await frames(1)
	check(100.0 - p.hp <= 9.03 and 100.0 - p.hp >= 3.0, "Chuva do Banquete: no máximo 3 (× 3) de dano por sequência (%.1f)" % (100.0 - p.hp))
	# Reforço da Cozinha: no máximo 2 vivos
	b._reforco_cd = 0.0
	b.attack_name = "invocar"
	b._attack()
	await frames(3)
	check(b._helpers.size() == 2 and b._reforcos == 2, "Reforço da Cozinha chama 2 (%d)" % b._helpers.size())
	b._reforco_cd = 0.0
	b._island_tick(0.1)
	check(not b._mestre_special(2.0, Vector3.FORWARD) or b.attack_name != "invocar", "com 2 vivos não chama mais")
	b.state = b.State.IDLE
	for h in b._helpers:
		h.queue_free()
	# Fúria do Celeiro abaixo de 35%
	b.enraged = false
	b._apply_damage(b.hp - b.max_hp * 0.34, Color.WHITE)
	check(b.enraged, "Fúria do Celeiro abaixo de 35% da vida")
	b.queue_free()
	await frames(2)
	# ---- Ato 2: fichas do guia, modelos novos, muito mais monstros e "todos atacam"
	var a2 := {} # tipo → [vida, dano, defesa, vel 1-10]
	a2 = {"corredor": [30, 2, 0.06, 9], "armadilhador": [35, 2, 0.08, 5], "desafiador": [40, 2, 0.12, 6], "gladiador": [55, 3, 0.16, 4],
		"apoiador": [30, 1, 0.07, 5], "atirador": [30, 3, 0.05, 6], "campeao_arena": [80, 3, 0.20, 6]}
	var n1 := 0
	var n2 := 0
	var tipos2 := {}
	for sp in spots:
		if int(sp["area"]) >= 13:
			continue # Ato 3 tem teste próprio
		if int(sp["area"]) >= 6:
			n2 += int(sp["bando"])
			tipos2[str(sp["tipo"])] = true
		else:
			n1 += int(sp["bando"])
	check(n2 > n1 * 1.4, "Ato 2 tem bem mais monstros que o Ato 1 (%d contra %d)" % [n2, n1])
	check(tipos2.size() == 7 and a2.keys().all(func(k): return tipos2.has(k)), "os 7 monstros do guia estão no Ato 2")
	var ref: Node3D = w.spawn_enemy("faminto", base + Vector3(0, 0, -30), 1.0) # referência do Ato 1 (vida 25)
	await frames(1)
	var vida_k: float = ref.max_hp / 25.0
	var dm: float = ref.dano_mult
	ref.queue_free()
	for k in a2:
		var f: Array = a2[k]
		var e: Node3D = w.spawn_enemy(k, base + Vector3(0, 0, -30), 1.0)
		await frames(1)
		check(absf(e.max_hp - float(f[0]) * vida_k) < 0.01 and is_equal_approx(float(e.stats["damage"]), float(f[1])) and is_equal_approx(float(e.stats["defesa"]), float(f[2]))
			and absf(float(e.stats["speed"]) - (1.4 + 0.36 * float(f[3]))) < 0.01, "%s: ficha do guia (vida %d, dano %d, defesa %d%%, vel %d)" % [k, f[0], f[1], int(f[2] * 100), f[3]])
		check(e._slot.has_model() and str(e._slot.model.scene_file_path).ends_with("/%s.tscn" % k), "%s com o modelo novo em blocos" % k)
		check(absf(e.dano_mult - dm) < 0.01, "%s: mesmo multiplicador de dano do Ato 1 (× %.1f)" % [k, dm])
		e.queue_free()
	await frames(2)
	check(not w.chapter["missao"]["inimigos"].any(func(sp): return int(sp["area"]) == 12), "Grande Arena sem monstros comuns (fica pro chefe)")
	# Todos atacam: o primeiro que vê o herói chama o bando em volta
	p.position = base
	var bando: Array = []
	for i in 6:
		var e2: Node3D = w.spawn_enemy(["corredor", "gladiador", "atirador"][i % 3], base + Vector3(-6 + i * 2.4, 0, -11.0 - (i % 2) * 3.0), 1.0)
		e2.aggro = false
		e2._target = null
		bando.append(e2)
	var longe: Node3D = w.spawn_enemy("corredor", base + Vector3(0, 0, -60), 1.0)
	await frames(1)
	bando[0].alert_pack(p)
	var todos := bando.slice(1).all(func(e3): return e3.aggro and e3._target == p)
	check(todos, "todos atacam: um vê o herói e o bando inteiro vem junto")
	check(not longe.aggro, "quem está longe (60 m) não é chamado")
	for e4 in bando + [longe]:
		e4.queue_free()
	await frames(2)
	# ---- Mestre das Competições (guardião do Ato 2)
	p.position = base
	p.hp = 100.0
	var mc: Node3D = w.spawn_enemy("mestre_competicoes", base + Vector3(0, 0, -3.0), 1.0)
	await frames(2)
	check(mc.is_boss() and absf(mc.max_hp - 450.0 * vida_k * float(w.chapter.get("vida_chefes", 1.0))) < 0.01 and is_equal_approx(float(mc.stats["damage"]), 6.0) and is_equal_approx(float(mc.stats["defesa"]), 0.2)
		and absf(float(mc.stats["speed"]) - 3.2) < 0.01, "Mestre das Competições: ficha do guia (vida 450, dano 6, defesa 20%, vel 5)")
	var alt_mc: float = mc._slot.model.scale.y * 2.94
	check(alt_mc > 4.5 and alt_mc < 5.5, "Mestre das Competições maior que o Mestre da Despensa (%.1f m)" % alt_mc)
	for st2 in ["sequencia", "golpe_gladiador", "armadilha_arena", "grito", "desafio_mestre", "morrer"]:
		check(mc._slot.has_state(st2), "Mestre das Competições tem a animação %s" % st2)
	mc.set_physics_process(false)
	var to_p2: Vector3 = p.position - mc.position
	mc.rotation.y = atan2(-to_p2.x, -to_p2.z)
	# dano de 1 do Mestre depois das defesas do herói (referência)
	p._poison_left = 0 # o veneno do atirador do teste anterior não conta
	p._invuln = 0.0
	mc._hurt(p, 1.0)
	await frames(1)
	var un: float = 100.0 - p.hp
	p.hp = 100.0
	p._invuln = 0.0
	# Sequência do Campeão: três golpes de 2
	var hp0: float = p.hp
	mc._target = p
	mc.attack_name = "sequencia"
	mc._attack()
	await get_tree().create_timer(1.5).timeout
	check(un > 0 and absf((hp0 - p.hp) - 3.0 * SEQ_REF * un) < 0.05, "Sequência do Campeão: 3 golpes de 2 (un %.2f) = %.1f" % [un, hp0 - p.hp])
	# Golpe do Gladiador: 6 e fica exposto
	p.position = base
	p.velocity = Vector3.ZERO
	p.hp = 100.0
	p._invuln = 0.0
	mc.attack_name = "golpe_gladiador"
	mc._attack()
	await frames(1)
	check(absf((100.0 - p.hp) - 6.0 * un) < 0.05 and mc._stun > 0.5, "Golpe do Gladiador: 6 de dano e fica exposto (%.1f)" % (100.0 - p.hp))
	mc._stun = 0.0
	# Armadilha da Arena: chão marcado, 3 por ativação
	p.hp = 100.0
	p._invuln = 0.0
	mc._armadilha_cd = 0.0
	mc._reforco_cd = 99.0
	mc._desafio_cd = 99.0
	p._poison_left = 0
	var hp_a: float = p.hp
	await get_tree().create_timer(1.5).timeout
	var vaza: float = hp_a - p.hp # o que tira sem armadilha nenhuma (pra achar a causa)
	p.hp = 100.0
	p._invuln = 0.0
	p.position = base
	p.velocity = Vector3.ZERO
	check(mc._competicoes_special(6.0, Vector3.FORWARD) and mc.attack_name == "armadilha_arena" and mc._marks.size() >= 2, "Armadilha da Arena marca o chão (%d marcas)" % mc._marks.size())
	mc.state = mc.State.IDLE
	var na := 0
	var tempos := []
	for mk in mc._marks:
		if Vector2(p.position.x - mk[0].x, p.position.z - mk[0].z).length() <= float(mk[2]) + 0.3:
			tempos.append(float(mk[1]))
	tempos.sort()
	var ultimo := -9.0
	for t in tempos: # duas marcas a menos de 0,5 s uma da outra: a invulnerabilidade curta do herói segura a segunda
		if t - ultimo >= 0.5:
			na += 1
			ultimo = t
	for i in 20: # (a física do Mestre está parada no teste: o relógio das marcas anda aqui)
		mc._island_tick(0.1)
		await get_tree().create_timer(0.1).timeout
	check(na >= 1 and absf((100.0 - p.hp) - 3.0 * un * na) < 0.05 and vaza < 0.01, "Armadilha da Arena: 3 por marca em cima do herói (%d × 3 = %.1f)" % [na, 100.0 - p.hp])
	# Grito de Incentivo: no máximo 2 vivos
	mc._reforco_cd = 0.0
	mc.attack_name = "grito"
	mc._attack()
	await frames(2)
	check(mc._helpers.size() == 2, "Grito de Incentivo chama 2 monstros (%d)" % mc._helpers.size())
	mc._reforco_cd = 0.0
	mc._island_tick(0.1)
	check(not mc._competicoes_special(2.0, Vector3.FORWARD) or mc.attack_name != "grito", "com 2 vivos não chama mais")
	mc.state = mc.State.IDLE
	for h in mc._helpers:
		h.queue_free()
	# Desafio do Mestre: mais rápido por um tempo, depois pausa
	mc.attack_name = "desafio_mestre"
	mc._attack()
	check(mc._rush_t > 0 and mc._island_speed() > 1.2, "Desafio do Mestre: ataca mais rápido por um tempo")
	mc._island_tick(mc._rush_t + 0.05)
	check(mc._rush_t <= 0 and mc._stun >= 1.0, "e depois faz uma pausa (hora de bater)")
	# Competição Final abaixo de 30%
	mc.enraged = false
	mc._apply_damage(mc.hp - mc.max_hp * 0.29, Color.WHITE)
	check(mc.enraged, "Competição Final abaixo de 30% da vida")
	mc.queue_free()
	await frames(2)
	await _test_mobs_ato3(w, p, base, vida_k, un)

## Mapa leve: monstros de um ponto acordam perto e voltam a dormir quando todo mundo vai pra longe (só os vivos voltam).
func _test_mobs_dormem(w: Node, p: Node3D) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await frames(2)
	var c0 := Vector2i(floori(p.position.x / w.CELL), floori(p.position.z / w.CELL))
	var spot := {"tipo": "faminto", "cel": [c0.x, c0.y], "area": 0, "bando": 3}
	w._mob_spots.clear()
	w._mob_spots.append(spot)
	w._wake_mob_spots()
	await frames(2)
	var vivos: Array = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.has_meta("spot"))
	check(vivos.size() >= 1 and w._mob_spots.is_empty(), "o ponto acorda perto do herói (%d monstros)" % vivos.size())
	var n := vivos.size()
	vivos[0]._apply_damage(vivos[0].hp + 99.0, Color.WHITE) # um morre
	await frames(2)
	var casa: Vector3 = p.position
	p.position += Vector3(0, 0, 160.0) # vai pra longe
	w._wake_mob_spots()
	await frames(2)
	check(get_tree().get_nodes_in_group("enemies").filter(func(e): return e.has_meta("spot") and not e.is_queued_for_deletion()).is_empty(), "longe de todo mundo, os monstros voltam a dormir")
	check(w._mob_spots.size() == 1 and int(w._mob_spots[0].get("fixo", -1)) == n - 1, "o ponto volta só com os vivos (%s de %d)" % [w._mob_spots[0].get("fixo", -1) if w._mob_spots.size() > 0 else "-", n - 1])
	p.position = casa
	w._wake_mob_spots()
	await frames(2)
	check(get_tree().get_nodes_in_group("enemies").filter(func(e): return e.has_meta("spot")).size() == n - 1, "voltando, acordam de novo os mesmos (sem renascer o que morreu)")
	w._mob_spots.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await frames(2)

## Ato 3: fichas, modelos e habilidades dos 7 monstros do coliseu e do Clone do Devorador (3 fases).
func _test_mobs_ato3(w: Node, p: Node3D, base: Vector3, vida_k: float, un: float) -> void:
	var a3 := {"sentinela": [50, 3, 0.14, 6], "escudeiro": [65, 3, 0.22, 3], "arremessador": [40, 3, 0.10, 5], "garcom": [35, 1, 0.08, 8],
		"carrasco": [75, 4, 0.18, 3], "vigia": [40, 3, 0.08, 5], "campeao_coliseu": [110, 4, 0.23, 6]}
	var n3 := 0
	var tipos3 := {}
	for sp in w.chapter["missao"]["inimigos"]:
		if a3.has(str(sp["tipo"])):
			n3 += int(sp["bando"])
			tipos3[str(sp["tipo"])] = true
	check(tipos3.size() == 7 and n3 >= 250, "os 7 monstros do guia estão no Ato 3 (%d monstros)" % n3)
	check(not w.chapter["missao"]["inimigos"].any(func(sp): return int(sp["area"]) == 19), "arena final sem monstros comuns (fica pro Clone)")
	for k in a3:
		var f: Array = a3[k]
		var e: Node3D = w.spawn_enemy(k, base + Vector3(0, 0, -30), 1.0)
		await frames(1)
		check(absf(e.max_hp - float(f[0]) * vida_k) < 0.01 and is_equal_approx(float(e.stats["damage"]), float(f[1])) and is_equal_approx(float(e.stats["defesa"]), float(f[2]))
			and absf(float(e.stats["speed"]) - (1.4 + 0.36 * float(f[3]))) < 0.01, "%s: ficha do guia (vida %d, dano %d, defesa %d%%, vel %d)" % [k, f[0], f[1], int(f[2] * 100), f[3]])
		check(e._slot.has_model() and str(e._slot.model.scene_file_path).ends_with("/%s.tscn" % k), "%s com o modelo novo em blocos" % k)
		e.queue_free()
	await frames(2)
	# Garçom cura 10% de um aliado, e apanhar interrompe
	p.position = base + Vector3(0, 0, 25)
	var g: Node3D = w.spawn_enemy("garcom", base + Vector3(0, 0, -3), 1.0)
	var ferido: Node3D = w.spawn_enemy("escudeiro", base + Vector3(2, 0, -3), 1.0)
	await frames(1)
	g.set_physics_process(false)
	ferido.set_physics_process(false)
	ferido.hp = ferido.max_hp * 0.5
	g._heal_target = ferido
	g.attack_name = "cura"
	g._attack()
	check(absf(ferido.hp - ferido.max_hp * 0.6) < 0.05, "Garçom cura 10%% da vida de um aliado (%.1f de %.1f)" % [ferido.hp, ferido.max_hp])
	g._start_windup("cura", 1.2)
	g.take_hit(3.0, Vector3.FORWARD, 0.0, 0, {})
	check(g.state != g.State.WINDUP, "bater no Garçom enquanto serve interrompe a cura")
	# Escudeiro: Muralha segura a frente
	ferido.hp = ferido.max_hp
	ferido.rotation.y = 0.0 # olha pra -z
	ferido._start_windup("escudo", 3.0)
	var hp_f: float = ferido.hp
	ferido.take_hit(10.0, Vector3(0, 0, 1), 0.0, 0, {}) # golpe vindo da frente
	var frente: float = hp_f - ferido.hp
	ferido.hp = hp_f
	ferido.take_hit(10.0, Vector3(1, 0, 0), 0.0, 0, {}) # pelo lado
	var lado: float = hp_f - ferido.hp
	check(frente < lado * 0.4, "Muralha do Escudeiro: de frente quase não entra (%.1f), pelo lado entra (%.1f)" % [frente, lado])
	g.queue_free()
	ferido.queue_free()
	# Carrasco: Corte Pesado 5, ataque lento
	p.position = base
	p.hp = 100.0
	p._invuln = 0.0
	var c: Node3D = w.spawn_enemy("carrasco", base + Vector3(0, 0, -2.0), 1.0)
	await frames(1)
	c.set_physics_process(false)
	var to_c: Vector3 = p.position - c.position
	c.rotation.y = atan2(-to_c.x, -to_c.z)
	c._hurt(p, 1.0)
	await frames(1)
	var uc: float = 100.0 - p.hp
	p.hp = 100.0
	p._invuln = 0.0
	c.attack_name = "corte"
	c._attack()
	await frames(1)
	check(float(c.stats["windup"]) >= 1.0 and absf((100.0 - p.hp) - 5.0 * uc) < 0.05, "Carrasco: Corte Pesado de 5, bem lento (%.1f)" % (100.0 - p.hp))
	c.queue_free()
	await frames(2)
	# ---- Clone do Devorador
	p.position = base
	p.hp = 100.0
	p._invuln = 0.0
	var cl: Node3D = w.spawn_enemy("clone_devorador", base + Vector3(0, 0, -4.0), 1.0)
	await frames(2)
	check(cl.is_boss() and absf(cl.max_hp - 600.0 * vida_k * float(w.chapter.get("vida_chefes", 1.0))) < 0.01 and is_equal_approx(float(cl.stats["damage"]), 8.0) and is_equal_approx(float(cl.stats["defesa"]), 0.22)
		and absf(float(cl.stats["speed"]) - 3.2) < 0.01, "Clone do Devorador: ficha do guia (vida 600, dano 8, defesa 22%, vel 5)")
	var alt: float = cl._slot.model.scale.y * 3.19
	check(alt > 6.5 and alt < 7.6, "Clone do Devorador GIGANTE: %.1f m, bem maior que o Mestre das Competições" % alt)
	var larg: float = cl._slot.model.scale.x * 3.47
	check(larg > 6.5, "e GORDO: %.1f m de largura" % larg)
	var m3: Node3D = cl._slot.model
	check(m3.find_child("Coroa", true, false).visible and m3.find_child("Oculos", true, false).visible and not m3.find_child("BarrigaBrilho", true, false).visible,
		"fase 1: disfarçado de campeão, com coroa e óculos escuros")
	for st3 in ["barrigada", "investida", "vortice", "mandibula", "digestao", "fome_final", "morrer"]:
		check(cl._slot.has_state(st3), "Clone tem a animação %s" % st3)
	cl.set_physics_process(false)
	cl.rotation.y = atan2(-(p.position - cl.position).x, -(p.position - cl.position).z)
	# Barrigada Sísmica: 5 na área e fica vulnerável
	cl._leap_to = p.position
	cl.attack_name = "barrigada"
	cl._attack()
	await frames(1)
	check(absf((100.0 - p.hp) - 5.0 * un) < 0.3 and cl._stun >= 1.4, "Barrigada Sísmica: 5 de dano e fica vulnerável 1,5 s (%.1f)" % (100.0 - p.hp))
	cl._stun = 0.0
	# ultimate só uma vez por fase
	cl._fase_t = 99.0
	cl.hp = cl.max_hp * 0.7
	check(cl._clone_special(3.0, Vector3.FORWARD) and cl.attack_name == "fome_absoluta", "Fome Absoluta (ultimate) com aviso longo (%.1f s)" % cl._windup)
	check(cl._windup >= 2.9 and cl._seguros.size() == 3, "e três círculos seguros marcados")
	cl.state = cl.State.IDLE
	cl._cd.clear()
	cl._clone_special(3.0, Vector3.FORWARD)
	check(cl.attack_name != "fome_absoluta", "só uma ultimate por fase")
	cl.state = cl.State.IDLE
	# fase 2: tira a armadura
	cl._apply_damage(cl.hp, Color.WHITE)
	await frames(2)
	check(cl.fase == 2 and cl._trans_t > 0 and not m3.find_child("Coroa", true, false).visible and not m3.find_child("Oculos", true, false).visible and not m3.find_child("Armadura", true, false).visible, "fase 2: perde a coroa e a armadura (é o Clone!)")
	check(not cl._clone_special(3.0, Vector3.FORWARD), "na transição ele não ataca")
	check(get_tree().get_nodes_in_group("food").size() >= 2, "aparecem provisões na arena (Roubo de Provisões)")
	cl._island_tick(3.2)
	# Marca do Rival: marca 4 s
	cl._target = p
	cl.attack_name = "marca_rival"
	cl._attack()
	check(cl._marca_t >= 3.9 and cl._marca_alvo == p and cl._marca_golpe, "Marca do Rival: marca um herói por 4 s")
	cl._marca_t = 0.0
	cl._marca_golpe = false
	# Chuva de Troféus: no máximo 6 por personagem
	p.hp = 100.0
	p._invuln = 0.0
	p.position = base
	cl._marks.clear()
	cl.attack_name = "chuva_trofeus"
	cl._attack()
	check(cl._marks.size() == 3 and cl._marks.all(func(mk): return mk.size() > 8 and int(mk[8]) == 2), "Chuva de Troféus: círculos marcados, até 2 de 3 por personagem (máx. 6)")
	cl._marks.clear()
	# fase 3
	cl._apply_damage(cl.hp, Color.WHITE)
	await frames(2)
	check(cl.fase == 3 and m3.find_child("BarrigaBrilho", true, false).visible, "fase 3: O Glutão Absoluto, a barriga brilha")
	await get_tree().create_timer(1.7).timeout
	check(w._sun.light_color.r > w._sun.light_color.b, "e a arena fica avermelhada")
	cl._island_tick(3.2)
	# Digestão Explosiva: 7 em volta e fica parado
	p.position = cl.position + Vector3(0, 0, 3.0)
	p.hp = 100.0
	p._invuln = 0.0
	cl.attack_name = "digestao"
	cl._attack()
	await frames(1)
	check(absf((100.0 - p.hp) - 7.0 * un) < 0.3 and cl._stun >= 1.9, "Digestão Explosiva: 7 em volta e fica parado 2 s (%.1f)" % (100.0 - p.hp))
	# Forma Final: duas ondas de 5 (fique longe da 1ª, perto da 2ª: no máximo 10)
	cl._stun = 0.0
	p.position = cl.position + Vector3(0, 0, 3.0)
	p.hp = 100.0
	p._invuln = 0.0
	cl.attack_name = "fome_final"
	cl._attack()
	for i in 25:
		cl._island_tick(0.1)
		await get_tree().create_timer(0.1).timeout
	check(absf((100.0 - p.hp) - 5.0 * un) < 0.3 and cl._stun > 3.0, "Forma Final: duas ondas separadas (parado perto: só a 1ª pega, %.1f) e fica vulnerável" % (100.0 - p.hp))
	cl.queue_free()
	await frames(3)
	w.arena_tingida(false)

## No alto da colina (y ~ 6 m): marretada no chão, poça de cerveja e bolinha acertam e aparecem no chão certo.
func _test_golpes_no_alto() -> void:
	for id in ["ceo", "elimar", "raquetador"]:
		Net.return_to_lobby()
		await frames(3)
		Net.choose_character(id)
		Net.start_game(_ci("ilha1_ato1"))
		await frames(15)
		var w := _world()
		w._story_panel.visible = false
		w.input_blocked = true
		var p: Node3D = w.local_player
		p.max_hp = 9999.0
		p.hp = 9999.0
		var base: Vector3 = w._cell_center(Vector2i(9, 121 + ILHA_DY))
		p.position = base
		await frames(5)
		base = p.position
		var dir := Vector3(1, 0, 0)
		for d in [Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 0, 1)]:
			if w.ray_end(base, d, 5.0).distance_to(base) > 4.9:
				dir = d
				break
		var e: Node3D = w.spawn_enemy("zumbi", base + dir * 1.5, 1.0)
		await frames(2)
		e.set_physics_process(false)
		e.position = base + dir * (4.0 if id == "elimar" else 1.5)
		e.position.y = base.y
		e._rise = 0.0
		e.hp = 300.0
		e.max_hp = 300.0
		check(base.y > 3.0, "%s: herói no alto da colina (y %.1f)" % [id, base.y])
		p.kit._golpe_t = 99.0
		for k in 3:
			p.position = base
			p._update_aim(e.position)
			p._attack_cd = 0
			p.attack()
			await get_tree().create_timer(0.35).timeout
		await get_tree().create_timer(1.6).timeout
		check(e.hp < 300.0, "%s: acerta monstro no alto (%.1f de dano)" % [id, 300.0 - e.hp])
		if id == "elimar":
			check(absf(p.kit.aim_spot(6.5).y - base.y) < 1.5, "Elimar: a garrafa cai no chão do morro, não embaixo dele")
		e.queue_free()

## Antes e depois do "ver através" nos lugares onde o herói some atrás de paredes e rochas.
func _run_see_through_photos() -> void:
	var dir := OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = ["cap1"]
	Data.tutorial = false
	Data.atos = {"ilha1_ato1": 2} if OS.get_cmdline_user_args().has("ato2") else {}
	var w: Node3D = await _photo_game("devorador", _ci("ilha1_ato1"))
	var p: Node3D = w.local_player
	w._objective.visible = false
	print("[fotos] blocos do terreno: ", w.terreno_node.total_blocos)
	var spots := [["farol_saguao", Vector2i(10, 127 + ILHA_DY)], ["farol_rampa", Vector2i(14, 123 + ILHA_DY)], ["morro_rochas", Vector2i(14, 135 + ILHA_DY)],
		["casa_vila", Vector2i(96, 117 + ILHA_DY)], ["armazem", Vector2i(12, 68 + ILHA_DY)], ["penhasco", Vector2i(6, 131 + ILHA_DY)],
		["praia_porto", Vector2i(40, 166 + ILHA_DY)], ["campos", Vector2i(176, 92 + ILHA_DY)], ["plantacao", Vector2i(100, 30 + ILHA_DY)],
		["mercado", Vector2i(110, 85 + ILHA_DY)], ["vila_rua", Vector2i(112, 141 + ILHA_DY)], ["lago", Vector2i(162, 22 + ILHA_DY)],
		["celeiro_fora", Vector2i(110, 48 + ILHA_DY)], ["casa_porto", Vector2i(56, 132 + ILHA_DY)]]
	if OS.get_cmdline_user_args().has("mapa"):
		w._objective.visible = true
		p.position = w._cell_center(Vector2i(96, 127 + ILHA_DY))
		p.position.y = w.ground_y(p.position)
		await frames(40)
		await _shot(dir + "/minimapa.png")
		Data.minimapa_redondo = true
		await frames(4)
		await _shot(dir + "/minimapa_redondo.png")
		Data.minimapa_redondo = false
		w.toggle_map()
		await frames(20)
		await _shot(dir + "/mapa_m.png")
		w.toggle_map()
		spots = []
	if OS.get_cmdline_user_args().has("ato2"):
		# Ato 2: vistas do alto de cada região e fotos de perto (sem monstros)
		w._mob_spots.clear()
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		Prog.of("devorador")["deus"] = true
		w.missao._act_root.visible = false
		var cam5 := Camera3D.new()
		w.add_child(cam5)
		cam5.fov = 60
		var vistas := [["a2_01_quintal_celeiro", Vector2i(107, 160), 22.0], ["a2_02_pomar", Vector2i(105, 136), 38.0],
			["a2_03_trilhas", Vector2i(30, 126), 40.0], ["a2_04_trilha_norte", Vector2i(100, 108), 30.0],
			["a2_05_cachoeiras_sul", Vector2i(178, 112), 40.0], ["a2_06_pontes", Vector2i(180, 93), 30.0],
			["a2_07_cachoeiras_norte", Vector2i(184, 64), 36.0], ["a2_08_primeira_arena", Vector2i(104, 80), 44.0],
			["a2_09_ruinas", Vector2i(30, 56), 44.0], ["a2_10_arena_campeoes", Vector2i(88, 30), 40.0],
			["a2_11_grande_arena", Vector2i(162, 22), 52.0]]
		for v in vistas:
			var c: Vector3 = w._cell_center(v[1])
			c.y = w.ground_y(c)
			p.position = c + Vector3(0, 0, 4)
			p.position.y = w.ground_y(p.position)
			var hgt: float = v[2]
			cam5.position = c + Vector3(0, hgt, hgt * 0.75)
			cam5.look_at(c)
			cam5.make_current()
			await frames(30)
			await _shot(dir + "/" + str(v[0]) + ".png")
		w.camera.make_current()
		cam5.queue_free()
		spots = [["a2_p_porta_fundos", Vector2i(107, 166)], ["a2_p_pomar_casas", Vector2i(80, 134)], ["a2_p_cabana", Vector2i(26, 128)],
			["a2_p_cachoeira", Vector2i(186, 66)], ["a2_p_ponte", Vector2i(176, 99)], ["a2_p_arena1", Vector2i(104, 86)],
			["a2_p_estatua", Vector2i(31, 60)], ["a2_p_ruinas", Vector2i(20, 70)], ["a2_p_campeoes", Vector2i(88, 38)], ["a2_p_grande_arena", Vector2i(160, 30)]]
	if OS.get_cmdline_user_args().has("pontes"):
		var m2 = w.missao
		w._mob_spots.clear()
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		Prog.of("devorador")["deus"] = true
		# pula até a etapa das alavancas
		while m2.step < m2.etapas.size() and str(m2.etapas[m2.step]["tipo"]) != "alavancas":
			for gname in m2.etapas[m2.step].get("abre", []):
				m2.abertos[str(gname)] = true
			m2.step += 1
		m2._broadcast()
		var cam4 := Camera3D.new()
		w.add_child(cam4)
		var lvs := []
		for o in m2._objs_of_step(m2.step):
			lvs.append(str(o["id"]))
		lvs.sort()
		var sol2 := []
		for mask in range(1, 16):
			var st3 := {}
			for b in 4:
				if mask & (1 << b):
					for gname in m2.objs[lvs[b]]["alterna"]:
						st3[gname] = not st3.get(gname, false)
			var ok2 := true
			for gname in m2.etapas[m2.step]["portoes"]:
				ok2 = ok2 and st3.get(gname, false)
			if ok2:
				sol2.append(mask)
		var c_a: Vector3 = (m2._gate_nodes["corredor_b"]["body"] as Node3D).global_position
		var l0: Vector3 = (m2._nodes[lvs[0]] as Node3D).global_position
		p.position = l0 + Vector3(-1.6, 0, 1.2)
		p.position.y = w.ground_y(p.position)
		# câmera de cima, vendo as alavancas e o corredor das pontes
		cam4.position = Vector3((l0.x + c_a.x) / 2.0 + 14.0, l0.y + 24.0, (l0.z + c_a.z) / 2.0 + 18.0)
		cam4.look_at(Vector3((l0.x + c_a.x) / 2.0, l0.y, (l0.z + c_a.z) / 2.0))
		cam4.make_current()
		await get_tree().create_timer(1.5).timeout
		for b in 4:
			if sol2[0] & (1 << b):
				p.position = m2.cell_pos(m2.objs[lvs[b]]) + Vector3(0.6, 0, 0.6)
				await frames(2)
				m2.interact()
				await get_tree().create_timer(2.6).timeout
		await get_tree().create_timer(4.0).timeout
		# fecha: câmera baixa no corredor, vendo as pontes deitadas
		cam4.position = c_a + Vector3(9.0, 6.0, 12.0)
		cam4.look_at(c_a + Vector3(0, 0, -4))
		await get_tree().create_timer(2.5).timeout
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("alavanca"):
		var cam3 := Camera3D.new()
		w.add_child(cam3)
		var lid := ""
		for oid in w.missao.objs:
			if str(w.missao.objs[oid]["tipo"]) == "alavanca" and lid == "":
				lid = oid
		var lp: Vector3 = (w.missao._nodes[lid] as Node3D).global_position
		p.position = lp + Vector3(-2.2, 0, -1.4)
		p.position.y = w.ground_y(p.position)
		cam3.position = lp + Vector3(2.8, 2.6, 3.2)
		cam3.look_at(lp + Vector3(0, 0.7, 0))
		cam3.make_current()
		await frames(40)
		await _shot(dir + "/alav_0.png")
		w.missao._pull_lever(lid)
		var t0 := Time.get_ticks_msec()
		for k in [1, 2, 3, 4]:
			while Time.get_ticks_msec() - t0 < [0, 110, 300, 380, 700][k]:
				await get_tree().process_frame
			await _shot(dir + "/alav_%d.png" % k)
		w.camera.make_current()
		cam3.queue_free()
		spots = []
	if OS.get_cmdline_user_args().has("casas"):
		var cam2 := Camera3D.new()
		w.add_child(cam2)
		var c1 := w.missao.objs["casa_1"] as Dictionary
		var bb := ""
		for oid in w.missao.objs:
			if str(w.missao.objs[oid]["tipo"]) == "bau" and bb == "":
				bb = oid
		for pair in [["perto_livro", c1], ["perto_bau", w.missao.objs[bb]]]:
			var tp: Vector3 = w.missao.cell_pos(pair[1])
			p.position = tp + Vector3(1.5, 0, 1.5)
			p.position.y = w.ground_y(p.position)
			cam2.position = tp + Vector3(0, 7, 6)
			cam2.look_at(tp)
			cam2.make_current()
			await frames(40)
			await _shot(dir + "/%s.png" % pair[0])
		w.camera.make_current()
		cam2.queue_free()
		spots = [["casa_dentro", Vector2i(82, 119 + ILHA_DY)], ["capitania", Vector2i(51, 127 + ILHA_DY)], ["vila_fora", Vector2i(96, 127 + ILHA_DY)], ["loja", Vector2i(108, 56 + ILHA_DY)], ["armazem", Vector2i(14, 71 + ILHA_DY)], ["vila_sul", Vector2i(110, 145 + ILHA_DY)]]
	if OS.get_cmdline_user_args().has("farol"):
		var fr: Array = w.chapter["farol"]
		spots = [["farol_perto", Vector2i(int(fr[0]) + 2, int(fr[3]) + 4)], ["farol_longe", Vector2i(int(fr[0]) - 6, int(fr[3]) + 10)], ["colina_alto", Vector2i(10, 123 + ILHA_DY)], ["colina_trilha", Vector2i(13, 134 + ILHA_DY)]]
	if OS.get_cmdline_user_args().has("mordida"):
		spots = []
		for c in w.terreno_node.mordidas.slice(0, 4):
			var cc: Vector2i = c
			for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if w.terreno_node._walk(w.terreno_node._at(cc.x + d.x, cc.y + d.y)):
					spots.append(["mordida_%d" % spots.size(), cc + d])
					break
	if OS.get_cmdline_user_args().has("agua"):
		spots = []
		var nado: Array = w.chapter.get("nado", [])
		for o in w.chapter["missao"]["objetos"]:
			if str(o["tipo"]) == "barril_mar" and spots.size() < 3:
				spots.append(["barril_%d" % spots.size(), Vector2i(int(o["cel"][0]) + 1, int(o["cel"][1]))])
		spots.append(["praia_vila", Vector2i(110, 166 + ILHA_DY)])
		spots.append(["praia_campos", Vector2i(207, 60 + ILHA_DY)])
	if OS.get_cmdline_user_args().has("farol"):
		# vista de longe, de câmera própria, pra ver a torre inteira
		var fr2: Array = w.chapter["farol"]
		var tc: Vector3 = w._cell_center(Vector2i(int(fr2[0]) + 2, int(fr2[1]) + 2))
		p.position = tc + Vector3(0, 0, 9)
		p.position.y = w.ground_y(p.position)
		var cam := Camera3D.new()
		w.add_child(cam)
		for k in 2:
			cam.position = tc + (Vector3(-14, 16, 30) if k == 0 else Vector3(22, 8, 22))
			cam.look_at(tc + Vector3(0, 9, 0))
			cam.make_current()
			await frames(40)
			await _shot(dir + "/farol_vista_%d.png" % k)
		w.camera.make_current()
		cam.queue_free()
	if OS.get_cmdline_user_args().has("porto"):
		spots = [["cais_a", Vector2i(30, 152 + ILHA_DY)], ["cais_b", Vector2i(15, 160 + ILHA_DY)], ["pier", Vector2i(40, 166 + ILHA_DY)], ["cais_c", Vector2i(60, 153 + ILHA_DY)], ["cais_d", Vector2i(58, 160 + ILHA_DY)]]
	for s in spots:
		p.position = w._cell_center(s[1])
		p.position.y = w.ground_y(p.position)
		w.camera.position = p.position + Vector3(0, 17, 11)
		await frames(40)
		await _shot(dir + "/%s.png" % s[0])
		if OS.get_cmdline_user_args().has("porto"):
			# segunda foto com a câmera um tiquinho deslocada: o que pisca (faces brigando) aparece na diferença
			p.position += Vector3(0.03, 0, 0.02)
			await frames(30)
			await _shot(dir + "/%s_b.png" % s[0])
	_finish()

func _run_ato1_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = ["cap1"]
	Data.tutorial = false
	var w: Node3D = await _photo_game("devorador", _ci("ilha1_ato1"))
	var m: Node3D = w.missao
	var p: Node3D = w.local_player
	await frames(40)
	await _shot(dir + "/a1_01_chegada_porto.png")
	var spots := [["a1_02_morro_colina", Vector2i(16, 133 + ILHA_DY)], ["a1_03_trilha_colina", Vector2i(11, 128 + ILHA_DY)], ["a1_04_alto_colina", Vector2i(9, 121 + ILHA_DY)],
		["a1_05_penhasco_oeste", Vector2i(6, 138 + ILHA_DY)], ["a1_06_vila_degraus", Vector2i(112, 141 + ILHA_DY)], ["a1_07_mirante_vila", Vector2i(117, 108 + ILHA_DY)],
		["a1_08_sinos_praia", Vector2i(112, 156 + ILHA_DY)], ["a1_09_campos_colinas", Vector2i(176, 92 + ILHA_DY)], ["a1_10_moinho_alto", Vector2i(182, 30 + ILHA_DY)],
		["a1_11_espantalho", Vector2i(165, 50 + ILHA_DY)], ["a1_12_penhasco_leste", Vector2i(205, 118 + ILHA_DY)], ["a1_13_gruta", Vector2i(202, 101 + ILHA_DY)],
		["a1_14_mercado", Vector2i(110, 85 + ILHA_DY)], ["a1_15_armazens", Vector2i(30, 78 + ILHA_DY)], ["a1_16_grande_celeiro", Vector2i(100, 24 + ILHA_DY)]]
	for s in spots:
		p.position = w._cell_center(s[1])
		await frames(25)
		await _shot(dir + "/%s.png" % s[0])
	# leitor de registro aberto
	p.position = m.cell_pos(m.objs["registro_1"]) + Vector3(0.6, 0, 0.6)
	await frames(10)
	m.interact()
	await frames(10)
	await _shot(dir + "/a1_17_registro.png")
	m._reader.visible = false
	# puzzle dos lampiões aceso
	m.step = m.etapas.map(func(e): return e["id"]).find("m3")
	m.seq = ["lampiao_pao", "lampiao_peixe"]
	m._apply_visuals()
	p.position = w._cell_center(Vector2i(100, 70 + ILHA_DY))
	await frames(25)
	await _shot(dir + "/a1_18_lampioes.png")
	_finish()

## Vídeo (com --write-movie): os monstros do Ato 1 em cada área e a luta com o Mestre da Despensa.
func _run_mobs_ato1_video() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = ["cap1"]
	Data.tutorial = false
	var w: Node3D = await _photo_game("devorador", _ci("ilha1_ato1"))
	var m: Node3D = w.missao
	var p: Node3D = w.local_player
	w._mob_spots.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	Dev.god = true
	var cenas := [
		["Porto abandonado", Vector2i(34, 146 + ILHA_DY), [["catador", Vector2(4, -3)], ["faminto", Vector2(-3, -5)], ["faminto", Vector2(-4, -4)], ["catador", Vector2(6, 2)]]],
		["Vila dos pescadores", Vector2i(110, 132 + ILHA_DY), [["ladrao", Vector2(4, -2)], ["faminto", Vector2(-4, -4)], ["mimico", Vector2(0, -5)]]],
		["Campos da colheita", Vector2i(176, 96 + ILHA_DY), [["padeiro", Vector2(6, -4)], ["catador", Vector2(-4, -2)], ["faminto", Vector2(3, 4)]]],
		["Mercado central", Vector2i(112, 90 + ILHA_DY), [["cozinheiro", Vector2(7, -3)], ["ladrao", Vector2(-3, -3)], ["mimico", Vector2(3, -5)]]],
		["Armazéns e celeiros", Vector2i(34, 70 + ILHA_DY), [["guardiao_despensa", Vector2(2, -4)], ["padeiro", Vector2(-6, -5)], ["cozinheiro", Vector2(6, -6)]]],
	]
	for c in cenas:
		p.position = w._cell_center(c[1])
		await frames(2)
		for mob in c[2]:
			var at: Vector3 = p.position + Vector3(mob[1].x, 0, mob[1].y)
			var e = w.spawn_enemy(str(mob[0]), at, 1.0)
			if e and str(mob[0]) == "mimico":
				e.position = at
		w.show_toast(str(c[0]).to_upper(), 3.0)
		await _auto_fight(w, p, 9.0)
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
	# Grande Celeiro: o guardião do ato
	var idx: int = m.etapas.map(func(e): return str(e["tipo"])).find("chefe")
	m.step = idx - 1
	m.feito[str(m.etapas[idx - 1]["id"])] = true
	m._advance()
	m._broadcast()
	p.position = w._cell_center(Vector2i(100, 23 + ILHA_DY))
	await frames(5)
	var b: Node3D = w.boss
	b._reforco_cd = 9.0
	b._escudo_cd = 2.0
	await get_tree().create_timer(2.5).timeout # ele surge e vem
	await _auto_fight(w, p, 24.0, true)
	if is_instance_valid(b):
		b._apply_damage(b.hp - b.max_hp * 0.3, Color.WHITE) # Fúria do Celeiro
	await _auto_fight(w, p, 10.0, true)
	if is_instance_valid(b):
		b._apply_damage(b.hp + 5.0, Color.WHITE)
	await get_tree().create_timer(5.2).timeout
	_finish()

## Herói luta sozinho: anda até o monstro mais perto e bate (pro vídeo).
func _auto_fight(w: Node3D, p: Node3D, secs: float, only_boss := false) -> void:
	var t := 0.0
	while t < secs:
		var best: Node3D = null
		var bd := 45.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.is_alive() or e.disguised:
				continue
			if only_boss and not e.is_boss() and e.position.distance_to(p.position) > 5.0:
				continue
			var d: float = e.position.distance_to(p.position)
			if d < bd:
				bd = d
				best = e
		if best:
			var to: Vector3 = best.position - p.position
			to.y = 0
			var want: float = best.radius + 1.3
			var dt := get_process_delta_time()
			if to.length() > want:
				var stepv: Vector3 = to.normalized() * minf(to.length() - want, 5.0 * dt)
				p.position += stepv
			p._update_aim(best.position)
			if p._attack_cd <= 0 and to.length() < want + 1.0:
				p.attack()
		await get_tree().process_frame
		t += get_process_delta_time()

func _run_ceo() -> void:
	var CD := preload("res://scripts/kits/ceo_dados.gd")
	Itens.reset_for_tests()
	Dev.reset()
	Prog._data.erase("ceo")
	check("ceo" in Data.CHARACTER_ORDER and Data.is_playable("ceo"), "CEO jogável")
	check(Fichas.classe("ceo") == "dano" and Fichas.portrait("ceo") != null, "CEO é Dano e tem retrato da foto")
	check(ModelSlot.find_path("personagens", "ceo") != "", "CEO tem modelo 3D")
	check(CD.ids().size() == 13 and Hab.todas("ceo").size() == 13 + Hab.UNIVERSAIS.size(), "13 habilidades + as universais")
	var no_menu := 0
	for uid in Hab.UNIVERSAIS:
		if uid in Hab.options("q", "ceo") + Hab.options("r", "ceo") + Hab.options("e", "ceo"):
			no_menu += 1
	check(no_menu == Hab.UNIVERSAIS.size(), "as %d universais aparecem nas teclas do CEO (%d)" % [Hab.UNIVERSAIS.size(), no_menu])
	var cats := {"dano": 0, "defesa": 0, "controle": 0}
	for id in CD.ids():
		cats[Hab.categoria("ceo", id)] += 1
		check(Hab.nome("ceo", id) != id and Hab.desc("ceo", id).begins_with("Custa") and Hab.cd_total("ceo", id) > 0 and Hab.icone("ceo", id).size() == 3, "%s completa" % CD.nome(id))
	check(cats["dano"] == 6 and cats["defesa"] == 3 and cats["controle"] == 4, "6 de dano, 3 de defesa, 4 de controle (%s)" % str(cats))
	check(CD.nome("c_ceo_06") == "A Casa Sempre Lucra" and not "ltimate" in Hab.desc("ceo", "c_ceo_06") and Hab.cd_total("ceo", "c_ceo_06") == 30.0, "A Casa Sempre Lucra é normal, com recarga")
	var lo := Hab.loadout("ceo")
	check(lo["q"] == "c_ceo_01" and lo["r"] == "c_ceo_07" and lo["e"] == "c_ceo_10", "padrão: Aposta Alta, Seguro da Casa, Mesa de Cotação")
	check(not Hab.choose("palito", "q", "c_ceo_01") and not Hab.choose("ceo", "q", "tecnica"), "habilidades do CEO são só dele (e ele não pega as dos outros)")
	check(Hab.choose("ceo", "q", "granada") and Hab.loadout("ceo")["q"] == "granada", "CEO pode levar uma universal (Granada)")
	Hab.choose("ceo", "q", "c_ceo_01")
	# sorteio de moedas por monstro
	var tally := [0, 0, 0, 0]
	for i in 1000:
		tally[CD.drop_roll(0.0, i / 1000.0)] += 1
	check(tally[0] > tally[3] and tally[1] > tally[2] and tally[2] > tally[3] and tally[3] > 0, "monstro dá 0-3 moedas, 3 é o mais raro (%s)" % str(tally))
	var lucky := 0
	for i in 1000:
		lucky += CD.drop_roll(0.3, i / 1000.0)
	var plain: int = tally[1] + tally[2] * 2 + tally[3] * 3
	check(lucky > plain, "sorte dá mais moedas (%d > %d)" % [lucky, plain])
	# no jogo
	Net.start_solo()
	Net.choose_character("ceo")
	Net.start_game(0)
	await frames(10)
	var w := _world()
	w._story_panel.visible = false
	if w.tutorial:
		w.tutorial.visible = false
	var p: Node3D = w.local_player
	check(p.kit.moedas == 3, "começa com 3 moedas")
	check(w._status.text.contains("Moedas 3/12"), "HUD mostra as moedas (%s)" % w._status.text)
	await frames(2)
	check(w._ability_icons["q"].custo == 4 and w._ability_icons["q"].sem_moedas, "ícone mostra o custo e apaga sem moedas")
	# universal no CEO: usa com recarga normal, sem gastar moeda
	Hab.choose("ceo", "r", "escudo")
	var m0: int = p.kit.moedas
	p.kit.use_slot("r")
	check(float(p.kit.slot_cd.get("escudo", 0.0)) > 0.0 and p.kit.moedas == m0, "CEO usa a universal Pele de Pedra sem gastar moedas")
	await frames(2)
	check(w._ability_icons["r"].custo == 0 and not w._ability_icons["r"].sem_moedas, "ícone da universal sem custo de moeda")
	Hab.choose("ceo", "r", "c_ceo_07")
	await _poderes_arena(w, p, 3)
	p.kit.use_slot("q")
	await frames(2)
	check(p.kit.moedas == 3 and float(p.kit.slot_cd.get("c_ceo_01", 0.0)) == 0.0, "sem moedas não usa")
	# 3 ataques básicos que acertam = +1
	seed(5)
	var before: int = p.kit.moedas
	for k in 3:
		p._attack_cd = 0.0
		p.attack()
		await frames(2)
	await get_tree().create_timer(0.3).timeout # a 3ª (marretada no chão) acerta quando a marreta bate
	check(p.kit.moedas >= before + 1, "3 ataques básicos dão moeda (%d → %d)" % [before, p.kit.moedas])
	p.kit.moedas = 2
	var got: int = p.kit.ganhar(20)
	check(p.kit.moedas == 12 and got == 10, "teto de 12 moedas (sem excesso)")
	# todas as 13 funcionam e cobram
	for id in CD.ids():
		await _poderes_arena(w, p, 3)
		p.downed = false
		p.hp = p.max_hp
		var slot: String = Hab.Categorias.slot_of("ceo", id)
		Hab.choose("ceo", slot, id)
		p.kit.slot_cd.erase(id)
		p.kit.moedas = 12
		p.kit.use_slot(slot)
		await frames(3)
		check(float(p.kit.slot_cd.get(id, 0.0)) > 0.0 and p.kit.moedas == 12 - CD.custo(id), "%s usou e custou %d" % [CD.nome(id), CD.custo(id)])
	await get_tree().create_timer(1.0).timeout
	# matar monstro dá moedas (sorteio)
	p.kit.moedas = 0
	var spot: Vector3 = await _poderes_arena(w, p, 1)
	var total := 0
	for k in 6:
		spot = await _poderes_arena(w, p, 1)
		var e: Node = null
		for x in get_tree().get_nodes_in_group("enemies"):
			if x.position.distance_to(spot) < 2.5:
				e = x
		if e:
			p.hit_enemy(e, 999.0, Vector3.FORWARD, 0.0, {})
			await frames(4)
	check(p.kit.moedas > 0, "derrotar monstros dá moedas (%d em 6)" % p.kit.moedas)
	Dev.reset()
	Prog._data.erase("ceo")
	Prog._save()
	_finish()

func _run_ceo_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Net.start_solo()
	Net.choose_character("ceo")
	Net.start_game(0)
	await frames(15)
	var w := _world()
	w._story_panel.visible = false
	if w.tutorial:
		w.tutorial.visible = false
	var p: Node3D = w.local_player
	p.kit.moedas = 7
	await _poderes_arena(w, p, 3)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(true)
	await get_tree().create_timer(0.6).timeout
	p.kit.use_slot("e")
	await get_tree().create_timer(0.5).timeout
	p.kit.use_slot("q")
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png(dir + "/01_ceo_jogo.png")
	Hab.choose("ceo", "q", "c_ceo_06")
	p.kit.moedas = 12
	p.kit.slot_cd.erase("c_ceo_06")
	p.kit.use_slot("q")
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(dir + "/02_ceo_casa.png")
	Prog._data.erase("ceo")
	_finish()


# ---------- Ilha 2 · A Ilha do Rascunho · Ato 1 ----------
func _run_ilha2() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = ["cap1"]
	var i := _ci("ilha2_ato1")
	check(i == _ci("ilha1_ato1") + 1, "Ilha do Rascunho vem logo depois da Ilha da Fome (índice %d)" % i)
	check(not Data.chapter_unlocked(i), "trancada até vencer a Ilha da Fome")
	Data.completed = ["cap1", "ilha1_ato1"]
	check(Data.chapter_unlocked(i), "vencer a Ilha da Fome libera a Ilha do Rascunho")
	var ch: Dictionary = Data.chapter(i)
	var ms: Dictionary = ch["missao"]
	var pontos: int = ms["inimigos"].size()
	var total := 0
	for m in ms["inimigos"]:
		total += int(m["bando"])
	check(pontos >= 150 and total >= 340, "mais monstros que a Ilha 1 (%d pontos, %d monstros)" % [pontos, total])
	var regs: Array = ms["objetos"].filter(func(o): return o["tipo"] == "registro")
	check(regs.size() == 6 and regs.all(func(o): return str(o["id"]).begins_with("registro_i2_")), "6 registros próprios (%d)" % regs.size())
	var areas_reg := {}
	for o in regs:
		for ai in ms["areas"].size():
			var r: Array = ms["areas"][ai]["rect"]
			if o["cel"][0] >= r[0] and o["cel"][0] <= r[2] and o["cel"][1] >= r[1] and o["cel"][1] <= r[3]:
				areas_reg[ai] = true
	check(areas_reg.size() >= 5, "registros espalhados pelas áreas (%d áreas)" % areas_reg.size())
	var embos: Array = ms["objetos"].filter(func(o): return o.has("emboscada"))
	check(embos.size() >= 6, "emboscadas marcadas nos objetos (%d)" % embos.size())
	for k in ["rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador", "curador"]:
		for acao in ["passo", "golpe", "dano", "morte"]:
			check(Som._stream("sons", "mob_%s_%s" % [k, acao]) != null, "som %s: %s" % [k, acao])
	Net.choose_character("devorador")
	Net.start_game(i)
	await frames(15)
	var w := _world()
	w._story_panel.visible = false
	var mi: Node3D = w.missao
	var p: Node3D = w.local_player
	check(mi != null and w.terreno == "ilha" and w.chapter.get("id", "") == "ilha2_ato1", "mapa da Ilha do Rascunho carrega com missão")
	check(mi.etapas.size() == 17 and str(mi.current().get("texto", "")).contains("posto"), "17 objetivos, começando no posto do porto")
	w._mob_spots.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await frames(2)
	p.max_hp = 9999.0
	p.hp = 9999.0
	var base: Vector3 = p.position
	var mobs := {}
	for k in ["rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador"]:
		var e = w.spawn_enemy(k, base + Vector3(30, 0, 0), 1.0)
		mobs[k] = e
	await frames(3)
	for k in mobs:
		check(mobs[k] != null and mobs[k]._slot.has_model(), "%s com modelo 3D próprio" % k)
		mobs[k].set_physics_process(false)
	# Rascunho: rolar através apaga na hora
	var ra: Node3D = mobs["rascunho"]
	ra.position = p.position + Vector3(0.5, 0, 0)
	ra.set_physics_process(true)
	p.rolling = true
	await frames(3)
	check(not is_instance_valid(ra) or not ra.is_alive(), "rolar através do Rascunho apaga ele")
	p.rolling = false
	# Borracha: atropelou → perde escudo e buffs
	p.escudo = 8.0
	p._buffs["dano"] = [0.5, 5.0]
	mobs["borracha"]._on_dash_hit(p)
	await frames(2)
	check(p.escudo <= 0.0 and p._buffs.is_empty(), "Borracha apaga o escudo e os buffs")
	# Moldura: começa disfarçada e prende quem chega perto
	var mo: Node3D = mobs["moldura"]
	check(mo.disguised, "Moldura começa pendurada (disfarçada)")
	mo.position = p.position + Vector3(2, 0, 0)
	mo._reveal(p)
	await frames(2)
	check(not mo.disguised and mo.state == mo.State.WINDUP and mo.attack_name == "emoldurar" and p._root_time <= 0.0,
		"Moldura revela e avisa no chão antes do quadro cair (%.2f s)" % mo._windup)
	mo._windup = 0.0
	mo._attack()
	await frames(2)
	check(p._root_time > 0.0, "quadro caiu: herói preso no quadro (%.1f s)" % p._root_time)
	var antes: Vector3 = p.position
	p.start_roll(Vector3(1, 0, 0))
	check(not p.rolling, "preso no quadro: não rola")
	p._root_time = 0.0
	# Respingo: pouso deixa poça que machuca
	var rp: Node3D = mobs["respingo"]
	rp.position = base + Vector3(6, 0, 6)
	rp._respingo_pouso()
	await frames(2)
	check(w.in_zone("tinta_respingo", rp.position), "Respingo deixa poça de tinta")
	# Pincel Seco: rastro de tinta cinza
	var pc: Node3D = mobs["pincel_seco"]
	pc.aggro = true
	pc.state = pc.State.CHASE
	pc.velocity = Vector3(3, 0, 0)
	pc._tinta_t = 0.0
	pc._rascunho_tick(0.1)
	await frames(2)
	check(w.in_zone("tinta_lenta", pc.position), "Pincel Seco deixa rastro de tinta lenta")
	# Cópia Torta: copia o golpe que levou
	var cp: Node3D = mobs["copia_torta"]
	cp.take_hit(10.0, Vector3(1, 0, 0), 0.0, p.peer_id, {})
	check(is_equal_approx(cp._copia, minf(10.0 * cp.COPIA_FRACAO, cp.COPIA_MAX)), "Cópia Torta guarda metade do golpe, com teto (%.1f)" % cp._copia)
	# Apontador: prepara a perfuração de longe
	var ap: Node3D = mobs["apontador"]
	ap._target = p
	ap.aggro = true
	var foi := false
	for t in 200:
		if ap._rascunho_special(6.0, Vector3(1, 0, 0)):
			foi = true
			break
	check(foi and ap.attack_name == "perfurar", "Apontador prepara a perfuração")
	# Rascunho morto na pancada perto de outro volta redesenhado (rolar no contorno apaga de vez)
	var r1 = w.spawn_enemy("rascunho", base + Vector3(-8, 0, 4), 1.0)
	var r2 = w.spawn_enemy("rascunho", base + Vector3(-6, 0, 4), 1.0)
	await frames(2)
	r1.set_physics_process(false)
	r2.set_physics_process(false)
	r1._apply_damage(r1.hp + 1.0, Color.WHITE)
	check(r2._redesenhos.size() == 1, "Rascunho morto perto de outro vai ser redesenhado (contorno no chão)")
	r2._redesenho_tick(r2.REDESENHO_TEMPO + 0.1)
	await frames(2)
	var redes := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "rascunho" and e.has_meta("redesenhado"))
	check(redes.size() == 1 and redes[0].max_hp < r2.max_hp, "Rascunho volta redesenhado, mais fraco (%d)" % redes.size())
	# Borracha rolando apaga o Rascunho do caminho; Apontador fura o monstro que estiver na frente (isca)
	var bo: Node3D = mobs["borracha"]
	bo.position = base + Vector3(-12, 0, -6)
	r2.position = bo.position + Vector3(0.6, 0, 0)
	bo._dash_hit.clear()
	bo._atropela_aliados()
	check(not r2.is_alive(), "Borracha rolando apaga o Rascunho do caminho")
	var ap2: Node3D = mobs["apontador"]
	ap2.position = base + Vector3(-14, 0, 8)
	rp.position = ap2.position + Vector3(0.7, 0, 0)
	var hp_rp: float = rp.hp
	ap2._dash_dir = Vector3(1, 0, 0)
	ap2._dash_hit.clear()
	ap2._atropela_aliados()
	check(rp.hp < hp_rp, "Apontador fura o monstro do caminho (%.0f → %.0f)" % [hp_rp, rp.hp])
	# Cópia Torta imita o especial do vizinho (com o mesmo aviso)
	cp._copia = 0.0
	cp.position = ap2.position + Vector3(0, 0, 3)
	cp._target = p
	cp.state = cp.State.CHASE
	var imitou := false
	for t in 400:
		if cp._rascunho_special(5.0, Vector3(1, 0, 0)):
			imitou = cp._imitando != ""
			break
	check(imitou and cp.attack_name in ["perfurar", "salto", "rolar", "emoldurar"], "Cópia Torta imita o especial do vizinho (%s → %s)" % [cp._imitando, cp.attack_name])
	# Cópia Torta carregada: devolve o golpe com aviso (não na hora)
	cp.state = cp.State.CHASE
	cp._copia = 5.0
	check(cp._rascunho_special(1.0, Vector3(1, 0, 0)) and cp.attack_name == "devolver" and cp._windup >= 0.5, "Cópia Torta avisa antes de devolver o golpe")
	# Curador: aparece no salão e a Restauração é interrompida batendo forte
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await frames(2)
	w.spawn_mission_boss("curador", Vector2i(44, 38))
	await frames(3)
	var cu: Node3D = w.boss
	check(cu != null and cu.kind == "curador" and cu._slot.has_model(), "O Curador aparece no salão com modelo próprio")
	cu.set_physics_process(false)
	cu._rise = 0.0
	cu.hp = cu.max_hp * 0.5
	cu._cd.clear()
	cu._target = p
	var restaurou := false
	for t in 50:
		if cu._curador_special(5.0, Vector3(1, 0, 0)) and cu.attack_name == "restaurar":
			restaurou = true
			break
	check(restaurou and cu.state == cu.State.WINDUP, "abaixo de 60%: Curador começa a Restauração")
	cu.take_hit(30.0, Vector3(1, 0, 0), 0.0, p.peer_id, {})
	check(cu.state != cu.State.WINDUP and cu._stun > 0, "bater forte interrompe a Restauração")
	cu._cd.clear()
	cu._helpers.clear()
	cu._curador_attack("exposicao")
	await frames(3)
	check(cu._helpers.size() >= 1, "Exposição chama obras pra luta (%d)" % cu._helpers.size())
	var hp_cu: float = cu.hp
	cu.take_hit(20.0, Vector3(1, 0, 0), 0.0, p.peer_id, {})
	check(hp_cu - cu.hp < 20.0 * 0.8 * 0.6, "com obra viva o Curador fica envernizado (-%.1f de 20)" % (hp_cu - cu.hp))
	# Galeria: 3 quadros de cada vez
	cu.state = cu.State.CHASE
	cu._stun = 0.0
	cu._cd = {"exposicao": 99.0, "restaurar": 99.0, "pinceladas": 99.0}
	check(cu._curador_special(5.0, Vector3(1, 0, 0)) and cu.attack_name == "emoldurar" and cu._quadros.size() == 3, "Galeria: Emoldurar com 3 quadros (%d)" % cu._quadros.size())
	# Leilão Final: martelada com aviso longo e depois fica exposto
	cu.state = cu.State.CHASE
	cu.enraged = true
	cu._cd = {"exposicao": 99.0, "restaurar": 99.0, "pinceladas": 99.0, "emoldurar": 99.0}
	check(cu._curador_special(3.0, Vector3(1, 0, 0)) and cu.attack_name == "leilao" and cu._windup >= 1.3, "Leilão Final: martelo com aviso de %.1f s" % cu._windup)
	p.position = cu.position + Vector3(2.5, 0, 0)
	var hp_p: float = p.hp
	p._invuln = 0.0
	cu._curador_attack("leilao")
	await frames(2)
	check(p.hp < hp_p and cu._stun > 1.0, "martelo acerta quem ficou no círculo e o Curador fica exposto")
	_finish()


func _run_ilha2_photos() -> void:
	var dir := OS.get_cmdline_user_args()[-1]
	Itens.reset_for_tests()
	Data.completed = ["cap1", "ilha1_ato1"]
	Net.start_solo()
	var w: Node3D = await _photo_game("elimar", _ci("ilha2_ato1"))
	var p: Node3D = w.local_player
	p._invuln = 999.0
	await frames(20)
	await _shot(dir + "/i2_01_porto.png")
	w._mob_spots.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await frames(2)
	var c: Vector3 = w._cell_center(Vector2i(201, 150))
	p.position = c + Vector3(0, 0, 5)
	var kinds := ["rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador"]
	for k in kinds:
		w.spawn_enemy(k, c, 1.0, {"surge": true})
	await frames(40)
	_line_up(kinds, c, 2.2)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.rotation.y = PI
	await frames(20)
	await _shot(dir + "/i2_02_monstros.png")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await frames(2)
	w.spawn_enemy("curador", c, 1.0, {"surge": true})
	await frames(60)
	_line_up(["curador"], c, 1.0)
	w.boss = null
	for e in get_tree().get_nodes_in_group("enemies"):
		e.rotation.y = PI
	await frames(10)
	await _shot(dir + "/i2_03_curador.png")
	# vila e bosque vistos de perto
	p.position = w._cell_center(Vector2i(128, 146))
	await frames(40)
	await _shot(dir + "/i2_04_vila.png")
	p.position = w._cell_center(Vector2i(45, 145))
	await frames(40)
	await _shot(dir + "/i2_05_bosque.png")
	p.position = w._cell_center(Vector2i(130, 92))
	await frames(40)
	await _shot(dir + "/i2_06_mercado.png")
	p.position = w._cell_center(Vector2i(44, 40))
	await frames(40)
	await _shot(dir + "/i2_07_atelie.png")
	# mais pontos: oficinas, porto (praça), bosque fundo, mercado lateral, oficinas do norte, vila (ruas de baixo)
	for pt in [[Vector2i(202, 92), "i2_08_oficinas"], [Vector2i(200, 158), "i2_09_porto_praca"], [Vector2i(20, 118), "i2_10_bosque_norte"],
			[Vector2i(112, 90), "i2_11_mercado_oeste"], [Vector2i(125, 24), "i2_12_oficinas_norte"], [Vector2i(128, 170), "i2_13_vila_sul"],
			[Vector2i(60, 82), "i2_14_atelie_fora"], [Vector2i(202, 38), "i2_15_prensas"], [Vector2i(126, 133), "i2_16_casa_original"], [Vector2i(17, 30), "i2_17_galeria"]]:
		p.position = w._cell_center(pt[0])
		await frames(40)
		await _shot(dir + "/" + str(pt[1]) + ".png")
	_finish()


# ---------- Ilha do Rascunho · Ato 1: zera o ato do começo ao fim, como o jogador ----------

## Células andáveis a partir de onde o herói está (portão fechado, casa, árvore e água funda bloqueiam; o nado não).
func _alcance_i2(w: Node3D) -> Dictionary:
	var p: Node3D = w.local_player
	var ini := Vector2i(floori(p.position.x / 2.0), floori(p.position.z / 2.0))
	var seen := {ini: true}
	var fila: Array[Vector2i] = [ini]
	var qi := 0
	while qi < fila.size():
		var c: Vector2i = fila[qi]
		qi += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n):
				continue
			if w._cell_at(n.x, n.y) != "#" or (w.is_swim(n.x, n.y) and not w.missao.closed_cell(n.x, n.y)):
				seen[n] = true
				fila.append(n)
	return seen

## Leva o herói (só por células alcançáveis a pé) até o objeto e aperta F. Devolve false se não deu.
func _usar_i2(w: Node3D, id: String) -> bool:
	var m: Node3D = w.missao
	if m.objs[id].has("emboscada") and not m._emboscou.has(id):
		var a0 := _ids_inimigos()
		var ok: bool = await _usar_i2_sem(w, id)
		await get_tree().create_timer(1.0).timeout
		var nv := _novos_emboscada(a0, m.cell_pos(m.objs[id]))
		var esperado: int = (m.objs[id]["emboscada"] as Array).size()
		check(m._emboscou.has(id) and nv.size() >= esperado, "emboscada em %s: %s (+%d monstros, esperado %d)" % [id, m.objs[id].get("emboscada_aviso", ""), nv.size(), esperado])
		_embo_i2 += 1
		return ok
	return await _usar_i2_sem(w, id)

var _embo_i2 := 0
func _usar_i2_sem(w: Node3D, id: String) -> bool:
	var m: Node3D = w.missao
	var p: Node3D = w.local_player
	var o: Dictionary = m.objs[id]
	var c := Vector2i(int(o["cel"][0]), int(o["cel"][1]))
	var reach := _alcance_i2(w)
	var lados := []
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		if reach.has(c + d):
			lados.append(c + d)
	if lados.is_empty():
		check(false, "%s alcançável a pé (cel %s)" % [id, c])
		return false
	var alvo: Vector3 = m.cell_pos(o)
	for lado in lados:
		for dist in [1.3, 0.7, 0.0]:
			var de: Vector3 = w._cell_center(lado)
			var pos: Vector3 = alvo if lado == c or dist == 0.0 else alvo + Vector3(de.x - alvo.x, 0, de.z - alvo.z).normalized() * dist
			p.position = pos
			p.position.y = w.ground_y(pos)
			p.velocity = Vector3.ZERO
			await frames(3)
			if m.nearest(p.position) == id:
				if m.reading():
					m._reader.visible = false
				m.interact()
				await frames(2)
				if m.reading():
					m._reader.visible = false
				return true
	check(false, "%s: F não pega o objeto de nenhum lado (mais perto: %s)" % [id, m.nearest(p.position)])
	return false

## Portão aberto de verdade: célula livre e sem colisão no meio do vão.
func _portao_livre_i2(w: Node3D, g: String) -> bool:
	var m: Node3D = w.missao
	if not m.abertos.has(g):
		return false
	var meio: Vector3 = m._gate_center(g)
	var q := PhysicsPointQueryParameters3D.new()
	q.position = meio + Vector3(0, 1.2, 0)
	q.collision_mask = w.MASK_WORLD
	var hit := false
	for r in w.get_world_3d().direct_space_state.intersect_point(q, 8):
		if r["collider"] == m._gate_nodes[g]["body"]:
			hit = true
	var cel := Vector2i(floori(meio.x / 2.0), floori(meio.z / 2.0))
	return not hit and w._cell_at(cel.x, cel.y) != "#"

func _ids_inimigos() -> Dictionary:
	var d := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		d[e.get_instance_id()] = true
	return d

## Novos monstros de emboscada (sem ponto de origem no mapa) perto do lugar.
func _novos_emboscada(antes: Dictionary, onde: Vector3, raio := 16.0) -> Array: # o bando sai a 3..7 células (até 14 m)
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return not antes.has(e.get_instance_id()) and not e.has_meta("spot") and not e.is_boss() and e.position.distance_to(onde) <= raio)

## Deixa a briga rolar um pouco (os monstros novos atacam o herói invencível) e depois derruba todo mundo.
var _mortos_i2 := {}
func _brigar_e_limpar_i2(w: Node3D, secs: float) -> void:
	var p: Node3D = w.local_player
	if secs > 0.0:
		await _auto_fight(w, p, secs)
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.is_alive() and not e.is_boss() and e.position.distance_to(p.position) < 80.0:
			_mortos_i2[e.kind] = int(_mortos_i2.get(e.kind, 0)) + 1
			e._apply_damage(e.hp + 10.0, Color.WHITE)
	await frames(2)
	p.hp = p.max_hp

## Antes do salão final: registros secretos, atalhos e o baú-isca (Mímico).
func _extras_i2(w: Node3D) -> void:
	var m: Node3D = w.missao
	for id in m.objs.keys():
		if str(m.objs[id]["tipo"]) == "registro":
			await _usar_i2(w, id)
	check(m.lidos.size() == 6 and Data.registros.size() >= 6, "acha os 6 registros secretos (%d)" % m.lidos.size())
	for id in ["alavanca_beco", "alavanca_porto"]:
		await _usar_i2(w, id)
		check(m.abertos.has(str(m.objs[id]["portao"])) and _portao_livre_i2(w, str(m.objs[id]["portao"])), "atalho %s abre" % id)
	var a0 := _ids_inimigos()
	var isca := ""
	for id in m.objs.keys():
		if m.objs[id].get("mimico", false):
			isca = id
			break
	await _usar_i2(w, isca)
	await frames(5)
	var mim: Array = get_tree().get_nodes_in_group("enemies").filter(func(e): return not a0.has(e.get_instance_id()))
	check(m.feito.has(isca) and mim.any(func(e): return e.kind == str(m.data.get("mimico", ""))), "baú-isca solta o Mímico (%s)" % [mim.map(func(e): return e.kind)])
	await _brigar_e_limpar_i2(w, 1.0)

func _run_zerar_ilha2() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = ["cap1", "ilha1_ato1"]
	Data.registros = []
	Data.atos = {}
	var ci := _ci("ilha2_ato1")
	check(ci >= 0 and Data.chapter_unlocked(ci), "Ilha do Rascunho liberada")
	Net.choose_character("devorador")
	Net.start_game(ci)
	await frames(15)
	var w := _world()
	w._story_panel.visible = false
	var m: Node3D = w.missao
	check(m != null and w.chapter.get("id", "") == "ilha2_ato1" and m.etapas.size() == 17, "ato carregado com 17 etapas")
	await _morro_i2(w)
	await _zerar_i2(w)
	_finish()

## No alto (relevo de 4,5 m no salão do Ateliê): o Respingo cai em cima do herói e machuca; a poça aparece no chão.
func _morro_i2(w: Node3D) -> void:
	var p: Node3D = w.local_player
	var volta: Vector3 = p.position
	var alto: Vector3 = w._cell_center(Vector2i(44, 44))
	check(alto.y > 3.0, "salão do Ateliê fica no alto (%.1f m)" % alto.y)
	p.position = alto
	p._invuln = 0.0
	p.max_hp = 999.0
	p.hp = 999.0
	await frames(3)
	var rp = w.spawn_enemy("respingo", alto + Vector3(6, 0, 0), 1.0)
	await frames(2)
	rp.aggro = true
	rp._target = p
	var foi := false
	for t in 500:
		if rp._rascunho_special(6.0, Vector3(-1, 0, 0)):
			foi = true
			break
	check(foi and rp.attack_name == "salto", "Respingo prepara o salto")
	var subiu := 0.0
	var pouso := Vector3.ZERO
	for t in 120:
		await frames(1)
		subiu = maxf(subiu, rp.position.y - alto.y)
		if rp.state != rp.State.WINDUP and rp._leap_time <= 0:
			pouso = rp.position
			break
	await frames(3)
	check(pouso.distance_to(p.position) <= rp.RESPINGO_RAIO + 0.3, "no alto, o Respingo pousa no chão do morro e acerta quem está embaixo (pouso y %.1f, herói y %.1f)" % [pouso.y, p.position.y])
	check(subiu > 1.0, "o salto passa por cima do chão do morro (sobe %.1f m)" % subiu)
	var zona: Array = w.zones.filter(func(z): return z["tipo"] == "tinta_respingo")
	check(not zona.is_empty() and absf((zona[-1]["node"] as Node3D).position.y - w.ground_y(zona[-1]["pos"])) < 0.3, "poça de tinta fica em cima do chão do morro (y %.2f, chão %.2f)" % [(zona[-1]["node"] as Node3D).position.y if not zona.is_empty() else -1.0, alto.y])
	if is_instance_valid(rp):
		rp._apply_damage(rp.hp + 10.0, Color.WHITE)
	p.position = volta
	p.hp = p.max_hp
	await frames(3)

## O ato inteiro, etapa por etapa, com o herói local (no anfitrião).
func _zerar_i2(w: Node3D) -> void:
	var m: Node3D = w.missao
	var p: Node3D = w.local_player
	p._invuln = 1e9
	# não dá pra pular etapa
	var pos0: Vector3 = p.position
	if _alcance_i2(w).has(Vector2i(174, 148)):
		await _usar_i2(w, "pincel_ponte")
	check(not m.feito.has("pincel_ponte") and m.step <= 1, "Pincel da Ponte não funciona antes dos tubos")
	p.position = pos0
	# todo portão começa fechado e bloqueando
	for g in m.portoes:
		check(not m.abertos.has(g) and not _portao_livre_i2(w, g), "portão %s começa fechado" % g)
	var emboscadas := 0
	var guard := 0
	while not m.fim and guard < 120:
		guard += 1
		var st: Dictionary = m.current()
		var sid := str(st["id"])
		var antes_step: int = m.step
		var antes_mobs := _ids_inimigos()
		match str(st["tipo"]):
			"usar":
				await _usar_i2(w, str(st["alvo"]))
			"investigar", "coletar", "moradores":
				# todos do grupo, o mais perto primeiro (como o jogador faria)
				var falta: Array = m._objs_of_step(m.step).filter(func(o): return not m.feito.has(str(o["id"])))
				falta.sort_custom(func(a, b): return p.position.distance_to(m.cell_pos(a)) < p.position.distance_to(m.cell_pos(b)))
				for o in falta:
					if m.step != antes_step:
						break
					await _usar_i2(w, str(o["id"]))
					await get_tree().create_timer(0.25).timeout
			"rastro":
				var t := 0
				while m.step == antes_step and t < 20:
					t += 1
					var nid: String = m._next_trail(str(st["grupo"]))
					if nid == "" or not await _usar_i2(w, nid):
						break
			"sequencia":
				# primeiro erra a ordem: apaga tudo
				await _usar_i2(w, str(st["ordem"][1]))
				check(m.seq.is_empty() and m.step == antes_step, "%s: lampião fora de ordem apaga tudo" % sid)
				for id in st["ordem"]:
					await _usar_i2(w, str(id))
					await get_tree().create_timer(0.25).timeout
			"alavancas":
				var levers := []
				for o in m._objs_of_step(m.step):
					levers.append(str(o["id"]))
				levers.sort()
				var sol := []
				for mask in range(1, 1 << levers.size()):
					var st2 := {}
					for b in levers.size():
						if mask & (1 << b):
							for gname in m.objs[levers[b]]["alterna"]:
								st2[gname] = not st2.get(gname, false)
					var ok := true
					for gname in st["portoes"]:
						ok = ok and st2.get(gname, false)
					if ok:
						sol.append(mask)
				check(sol.size() == 1, "puzzle das alavancas tem uma solução só (%s)" % [sol])
				var usadas := []
				for b in levers.size():
					if sol.size() > 0 and sol[0] & (1 << b):
						usadas.append(levers[b])
						var a0 := _ids_inimigos()
						await _usar_i2(w, levers[b])
						await get_tree().create_timer(0.4).timeout
						var nv := _novos_emboscada(a0, m.cell_pos(m.objs[levers[b]]))
						check(nv.size() >= (m.data["emboscada_alavanca"] as Array).size(), "emboscada na %s (+%d monstros)" % [levers[b], nv.size()])
						emboscadas += 1
						await _brigar_e_limpar_i2(w, 0.8)
				var nao: Array = levers.filter(func(l): return not l in usadas)
				print("[zerar_ilha2] alavancas certas: %s · isca: %s" % [usadas, nao])
				for l in nao:
					var nome := str(m.objs[l]["nome"]).to_lower()
					var dica := str(m.objs["caderno_prensas"]["texto"]).to_lower()
					check(dica.contains(nome.trim_prefix("alavanca da ").split(" ")[-1]), "o caderno aponta a isca certa (%s; caderno: %s)" % [nome, dica])
				await get_tree().create_timer(2.0).timeout # pontes descem e soltam o bando
				for g in st["portoes"]:
					if m.PONTES.has(g):
						check(m._emboscou.has(g), "emboscada na ponte %s" % g)
			"chegar":
				await _extras_i2(w)
				var r: Array = st["rect"]
				var reach := _alcance_i2(w)
				var meio := Vector2i((int(r[0]) + int(r[2])) / 2, (int(r[1]) + int(r[3])) / 2)
				var best := Vector2i(-1, -1)
				for y in range(int(r[1]), int(r[3]) + 1):
					for x in range(int(r[0]), int(r[2]) + 1):
						var c := Vector2i(x, y)
						if reach.has(c) and (best.x < 0 or Vector2(c - meio).length() < Vector2(best - meio).length()):
							best = c
				check(best.x >= 0, "%s: o salão é alcançável a pé" % sid)
				if best.x >= 0:
					p.position = w._cell_center(best)
				await get_tree().create_timer(0.8).timeout
				check(m.step > antes_step, "%s: entrar no salão conta" % sid)
				await get_tree().create_timer(0.6).timeout
				var cu: Node3D = w.boss
				check(is_instance_valid(cu) and cu.kind == "curador", "O Curador nasce no salão (%s)" % (cu.kind if is_instance_valid(cu) else "nada"))
			"chefe":
				var cu: Node3D = w.boss
				check(is_instance_valid(cu) and cu.kind == "curador" and not m.fim, "objetivo: derrotar o Curador")
				if is_instance_valid(cu):
					p.position = cu.position + Vector3(4, 0, 0)
					p.position.y = w.ground_y(p.position)
					# briga de verdade um tempo: Restauração, Exposição, Emoldurar, Pinceladas
					cu.hp = cu.max_hp * 0.55
					await _auto_fight(w, p, 14.0, true)
					check(cu.is_alive(), "o Curador aguenta a briga (%.0f/%.0f, %d restaurações, %d reforços)" % [cu.hp, cu.max_hp, cu._restauras, cu._reforcos])
					if cu.is_alive():
						cu._apply_damage(cu.hp + 10.0, Color.WHITE)
				await frames(5)
				check(m.fim, "O Curador cai: fim do ato")
			_:
				check(false, "tipo de etapa desconhecido: %s" % st["tipo"])
		await frames(2)
		if m.step == antes_step and not m.fim:
			check(false, "etapa %s (%s) travou" % [sid, st["tipo"]])
			break
		print("[zerar_ilha2] etapa %s ok → %d" % [sid, m.step])
		for g in st.get("abre", []):
			check(_portao_livre_i2(w, str(g)), "%s abriu de verdade (%s)" % [g, sid])
		if str(st["tipo"]) == "alavancas":
			for g in st["portoes"]:
				check(_portao_livre_i2(w, str(g)), "%s abriu de verdade (alavancas)" % g)
		if str(st["id"]) == "p3":
			await get_tree().create_timer(2.0).timeout
			var nv := _novos_emboscada(antes_mobs, m._gate_center("ponte_tintas"), 14.0)
			check(m._emboscou.has("ponte_tintas") and nv.size() >= (m.data["emboscada_ponte"] as Array).size(), "emboscada na ponte das tintas (+%d)" % nv.size())
			emboscadas += 1
		if not m.fim:
			await _brigar_e_limpar_i2(w, 1.2)
	emboscadas += _embo_i2
	check(m.fim, "Ilha do Rascunho · Ato 1 zerado (%d passos, %d emboscadas)" % [guard, emboscadas])
	var marcadas: int = m.objs.values().filter(func(o): return o.has("emboscada")).size()
	check(emboscadas >= marcadas + 1 + 3, "todas as emboscadas aconteceram (%d; %d marcadas nos objetos)" % [emboscadas, marcadas])
	for g in m.portoes:
		if not g in ["beco", "atalho_porto"]:
			check(m.abertos.has(g), "portão %s aberto no fim" % g)
	check(m.objective_text() != "", "texto do objetivo no fim (%s)" % m.objective_text())
	await get_tree().create_timer(7.0).timeout
	check(w._ended and "ilha2_ato1" in Data.completed, "vencer o Curador conclui o capítulo (%s)" % [Data.completed])
	print("[zerar_ilha2] monstros derrubados: ", _mortos_i2)
	for k in ["rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador"]:
		check(_mortos_i2.has(k), "%s apareceu no caminho" % k)

# ---------- Ilha do Rascunho em rede: monstros novos batendo no cliente (rpcs apply_root, apagar_buffs, zonas de tinta) ----------

func _run_host_ilha2() -> void:
	Data.player_name = "Anfitrião"
	Data.completed = ["cap1", "ilha1_ato1"]
	check(Net.host_game() == OK, "sala criada")
	var waited := 0
	while Net.players.size() < 2 and waited < 900:
		await frames(1)
		waited += 1
	check(Net.players.size() == 2, "cliente entrou na sala")
	await frames(20)
	Net.choose_character("devorador")
	await frames(5)
	Net.start_game(_ci("ilha2_ato1"))
	waited = 0
	while (_world() == null or get_tree().get_nodes_in_group("players").size() < 2) and waited < 1800:
		await frames(1)
		waited += 1
	var w := _world()
	check(w != null and w.chapter.get("id", "") == "ilha2_ato1" and get_tree().get_nodes_in_group("players").size() == 2, "os dois na Ilha do Rascunho")
	var cid: int = Net.players.keys().filter(func(id): return id != 1)[0]
	var cp: Node3D = w.player_of(cid)
	var hp: Node3D = w.local_player
	hp._invuln = 1e9
	w._mob_spots.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await get_tree().create_timer(4.0).timeout # o cliente se prepara (escudo e buff)
	var base: Vector3 = cp.position
	hp.position = base + Vector3(-3, 0, 0)
	var mobs := {}
	for k in ["rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador"]:
		var e = w.spawn_enemy(k, base + Vector3(randf_range(-6, 6), 0, randf_range(4, 8)), 1.0, {"surge": true})
		check(e != null, "%s nasce em rede" % k)
		if e:
			e.aggro = true
			e._target = cp
			mobs[k] = e
	await get_tree().create_timer(6.0).timeout # brigam com o cliente sozinhos
	# especiais direcionados ao cliente (rpcs pro computador dele)
	if is_instance_valid(mobs.get("borracha")):
		mobs["borracha"]._on_dash_hit(cp)
	if is_instance_valid(mobs.get("moldura")):
		mobs["moldura"]._emoldura(cp, 2.0, 1.0)
	if is_instance_valid(mobs.get("respingo")):
		mobs["respingo"].position = cp.position + Vector3(0.5, 0, 0)
		mobs["respingo"]._respingo_pouso()
	if is_instance_valid(mobs.get("pincel_seco")):
		var pc: Node3D = mobs["pincel_seco"]
		pc.state = pc.State.CHASE
		pc.velocity = Vector3(3, 0, 0)
		pc._tinta_t = 0.0
		pc._rascunho_tick(0.1)
	if is_instance_valid(mobs.get("apontador")):
		var ap: Node3D = mobs["apontador"]
		ap._target = cp
		for t in 300:
			if ap._rascunho_special(6.0, Vector3(1, 0, 0)):
				break
	if is_instance_valid(mobs.get("copia_torta")):
		mobs["copia_torta"].take_hit(8.0, Vector3(1, 0, 0), 0.0, cid, {})
	await get_tree().create_timer(5.0).timeout
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive():
			e._apply_damage(e.hp + 10.0, Color.WHITE)
	await get_tree().create_timer(1.5).timeout
	# o Curador
	var cell := Vector2i(floori(cp.position.x / 2.0) + 4, floori(cp.position.z / 2.0))
	w.spawn_mission_boss("curador", cell)
	await frames(5)
	var cu: Node3D = w.boss
	check(is_instance_valid(cu) and cu.kind == "curador", "Curador nasce em rede")
	if is_instance_valid(cu):
		cu._target = cp
		cu._curador_attack("exposicao")
		cu._dash_dir = Vector3(-1, 0, 0)
		cu._curador_attack("pinceladas")
		cu._emoldura(cp, 2.0, 1.0)
		cu.hp = cu.max_hp * 0.5
		cu._cd.clear()
		for t in 60:
			if cu._curador_special(5.0, Vector3(1, 0, 0)) and cu.attack_name == "restaurar":
				break
		await get_tree().create_timer(1.0).timeout
		cu.take_hit(30.0, Vector3(1, 0, 0), 0.0, 1, {})
		await get_tree().create_timer(6.0).timeout
		cu._apply_damage(cu.hp + 10.0, Color.WHITE)
	# missão: o cliente interage (pedido any_peer pro anfitrião)
	waited = 0
	while w.missao.step == 0 and waited < 1800:
		await frames(1)
		waited += 1
	check(w.missao.step >= 1, "pedido do cliente no posto do porto avançou a missão no anfitrião")
	# e o anfitrião zera o resto do ato com o cliente na partida (tudo sincroniza com ele)
	await get_tree().create_timer(2.0).timeout
	await _zerar_i2(w)
	waited = 0
	while Net.players.size() == 2 and waited < 1800:
		await frames(1)
		waited += 1
	_finish()

func _run_client_ilha2() -> void:
	Data.player_name = "Cliente"
	await frames(30)
	check(Net.join_game("127.0.0.1") == OK, "conectando")
	var waited := 0
	while not Net.players.has(Net.my_id()) and waited < 900:
		await frames(1)
		waited += 1
	Net.choose_character("palito")
	waited = 0
	while (_world() == null or not is_instance_valid(_world().local_player)) and waited < 2400:
		await frames(1)
		waited += 1
	var w := _world()
	check(w != null and w.chapter.get("id", "") == "ilha2_ato1", "cliente entrou na Ilha do Rascunho")
	var p: Node3D = w.local_player
	p._invuln = 1e9
	p.escudo = 6.0
	p._buffs["dano"] = [0.5, 60.0]
	w._story_panel.visible = false
	var viu := {}
	var raiz := false
	var apagou := false
	var tinta := false
	waited = 0
	while waited < 60 * 20:
		await frames(1)
		waited += 1
		p.hp = p.max_hp
		for e in get_tree().get_nodes_in_group("enemies"):
			viu[e.kind] = true
		raiz = raiz or p._root_time > 0.0
		apagou = apagou or (p.escudo <= 0.0 and p._buffs.is_empty())
		tinta = tinta or (w.in_zone("tinta_respingo", p.position) or w.in_zone("tinta_lenta", p.position + Vector3(0, 0, 1.0)))
		if viu.has("curador") and raiz and apagou and tinta:
			break
	for k in ["rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador", "curador"]:
		check(viu.has(k), "cliente vê %s" % k)
	check(raiz, "cliente preso no quadro (apply_root chegou)")
	check(apagou, "Borracha apagou escudo e buffs do cliente (apagar_buffs chegou)")
	check(tinta, "poças de tinta aparecem no cliente")
	await get_tree().create_timer(9.0).timeout
	# missão: vai até o posto do porto e aperta F
	var m: Node3D = w.missao
	p.position = m.cell_pos(m.objs["posto_porto"]) + Vector3(0.6, 0, 0.6)
	await frames(5)
	check(m.nearest(p.position) == "posto_porto", "cliente perto do livro do posto")
	m.interact()
	waited = 0
	while m.step == 0 and waited < 600:
		await frames(1)
		waited += 1
	check(m.step >= 1, "missão sincronizada no cliente (etapa %d)" % m.step)
	# o anfitrião zera o resto: o cliente acompanha portões, emboscadas e o Curador
	var max_vivos := 0
	waited = 0
	while not m.fim and waited < 60 * 400:
		await frames(1)
		waited += 1
		p.hp = p.max_hp
		max_vivos = maxi(max_vivos, get_tree().get_nodes_in_group("enemies").size())
	check(m.fim and m.step == m.etapas.size(), "cliente vê o ato concluído (etapa %d/%d, até %d monstros vivos)" % [m.step, m.etapas.size(), max_vivos])
	for g in m.portoes:
		if not g in ["beco", "atalho_porto"]:
			check(m.abertos.has(g) and _portao_livre_i2(w, g), "portão %s aberto no cliente" % g)
	await get_tree().create_timer(8.0).timeout
	check("ilha2_ato1" in Data.completed, "vitória chega no cliente (%s)" % [Data.completed])
	Net.leave()
	_finish()


# ---------- Simulação de dificuldade: herói-robô (Devorador) contra cada monstro da Ilha 2 × Ilha 1 ----------
## godot --headless --fixed-fps 60 -- --teste sim_ilha2
## Dois robôs: "parado" (só anda e bate, nunca esquiva) e "esquiva" (lê os avisos: rola pra fora das linhas,
## dos círculos e das marcas quando o aviso está acabando). Mede tempo pra matar tudo e dano recebido.
const SIM_NIVEL := 8
const SIM_REPETE := 3
const SIM_LINHA := ["rolar", "perfurar", "investida", "pinceladas", "roubar", "bloquear"]
const SIM_CIRCULO := ["salto", "emoldurar", "pancada"]

func _run_sim_ilha2() -> void:
	Itens.reset_for_tests()
	Net.start_solo()
	Data.completed = ["cap1", "ilha1_ato1"]
	Net.choose_character("devorador")
	var M := preload("res://scripts/missao_ato.gd")
	var casos := {
		"ilha1_ato1": [["catador"], ["faminto"], ["ladrao"], ["mimico"], ["guardiao_despensa"], ["faminto", "faminto", "faminto"],
			M.EMBOSCADA_PONTE, ["dono_despensa"]],
		"ilha2_ato1": [["rascunho"], ["borracha"], ["pincel_seco"], ["moldura"], ["respingo"], ["copia_torta"], ["apontador"],
			["rascunho", "rascunho", "rascunho", "rascunho"], ["moldura", "copia_torta", "respingo"]],
	}
	var ch2: Dictionary = Data.chapter(_ci("ilha2_ato1"))
	var maior: Array = []
	for o in ch2["missao"]["objetos"]:
		if o.has("emboscada") and o["emboscada"].size() > maior.size():
			maior = o["emboscada"]
	casos["ilha2_ato1"].append(maior)
	casos["ilha2_ato1"].append(ch2["missao"].get("emboscada_ponte", []))
	casos["ilha2_ato1"].append(["curador"])
	# -- --teste sim_ilha2 --so curador   (só os casos que têm esse texto; o capítulo também vale)
	var args := OS.get_cmdline_user_args()
	var so := str(args[args.find("--so") + 1]) if args.find("--so") >= 0 and args.find("--so") + 1 < args.size() else ""
	for cap in casos:
		if so != "" and not cap.contains(so) and not casos[cap].any(func(k): return ",".join(k).contains(so)):
			continue
		Net.start_game(_ci(cap))
		await frames(15)
		var w := _world()
		w._story_panel.visible = false
		w._mob_spots.clear()
		var p: Node3D = w.local_player
		var centro := _sim_centro(w, p.position)
		print("[sim] ===== %s (vida dos monstros x%.2f, dano x%.2f; herói nível %d, %.0f de vida) =====" % [cap, w._hp_scale, w.enemy_damage_scale(), SIM_NIVEL, 30.0 + 1.2 * (SIM_NIVEL - 1)])
		for kinds in casos[cap]:
			if so != "" and not cap.contains(so) and not ",".join(kinds).contains(so):
				continue
			for esquiva in [false, true]:
				var r := {"t": 0.0, "dano": 0.0, "golpes": 0, "vida": 0.0, "vivos": 0}
				for rep in SIM_REPETE: # média de algumas lutas (os monstros sorteiam os especiais)
					var r1: Dictionary = await _sim(w, kinds, esquiva, centro)
					print("[sim-rep] %s %s: %.1f s, dano %.1f" % [",".join(kinds), "esquiva" if esquiva else "parado", r1["t"], r1["dano"]])
					for k in r:
						r[k] += r1[k] / float(SIM_REPETE) if k != "golpes" and k != "vivos" else r1[k]
				r["golpes"] = int(round(r["golpes"] / float(SIM_REPETE)))
				print("[sim] %-48s %-7s tempo %5.1f s  dano %5.1f (%3.0f%% da vida)  golpes %2d  vida dos monstros %4.0f%s" % [
					",".join(kinds), "esquiva" if esquiva else "parado", r["t"], r["dano"], 100.0 * r["dano"] / Prog.max_hp("devorador"), r["golpes"], r["vida"],
					"  (SOBROU %d)" % r["vivos"] if r["vivos"] > 0 else ""])
		Net.return_to_lobby()
		await frames(5)
	_finish()

## Um lugar aberto perto do início (raio de 9 células sem parede).
func _sim_centro(w: Node3D, perto: Vector3) -> Vector3:
	var c0 := Vector2i(floori(perto.x / w.CELL), floori(perto.z / w.CELL))
	for r in range(0, 60):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := c0 + Vector2i(dx, dy)
				var ok := true
				for yy in range(-7, 8):
					for xx in range(-7, 8):
						if w._cell_at(c.x + xx, c.y + yy) in ["#", "+"] or w._cell_at_raw(c.x + xx, c.y + yy) in ["~", "#", "W", "P", "T", "|", "X", "+"]:
							ok = false
							break
					if not ok:
						break
				if ok:
					return w._cell_center(c)
	return perto

func _sim(w: Node3D, kinds: Array, esquiva: bool, centro: Vector3) -> Dictionary:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	for z in w.zones:
		z["tempo"] = 0.0
	Itens.reset_for_tests() # sem os itens que caíram das lutas anteriores (chefe dá 2 peças + a única)
	for g in ["food", "pickups"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free() # nem a comida que caiu (o Devorador cresce comendo)
	await frames(3)
	var p: Node3D = w.local_player
	if p.kit and "charges" in p.kit:
		p.kit.charges = 0 # Fome de Poder zerada em toda luta
	var prog: Dictionary = Prog.of("devorador")
	prog["nivel"] = SIM_NIVEL # herói médio chegando na Ilha 2 (sem pontos gastos), igual nos dois capítulos
	prog["xp"] = 0
	for m in Prog.ORDEM:
		prog[m] = 0
	p.escudo = 0.0
	p._buffs.clear()
	p._root_time = 0.0
	p._slow_time = 0.0
	p._poison_left = 0
	p.position = centro
	var golpes0: int = p.hits_taken
	var dano := 0.0
	var vida := 0.0
	var chefe := false
	for i in kinds.size():
		var ang := TAU * i / kinds.size()
		var e = w.spawn_enemy(str(kinds[i]), centro + Vector3(cos(ang), 0, sin(ang)) * 6.0, w._hp_scale)
		if e:
			vida += e.max_hp
			chefe = chefe or e.is_boss()
			if e.is_boss():
				w.boss = e
	await frames(1)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.disguised:
			e.aggro = true
			e._target = p
	var limite := 240.0 if chefe else 120.0
	var t := 0.0
	var vivos: Array = []
	while t < limite:
		p.max_hp = 9999.0
		p.hp = 9999.0
		await get_tree().physics_frame
		if p.kit and "charges" in p.kit:
			p.kit.charges = 0 # (o robô não come: comida que cai não conta)
		if p.max_hp >= 9998.0: # (subir de nível mexe na vida máxima: mede quadro a quadro e ignora esse quadro)
			dano += 9999.0 - p.hp
		prog["nivel"] = SIM_NIVEL
		t += 1.0 / 60.0
		vivos = get_tree().get_nodes_in_group("enemies").filter(func(e): return is_instance_valid(e) and e.is_alive() and not e.is_queued_for_deletion())
		if vivos.is_empty():
			break
		_sim_bot(p, vivos, esquiva)
	if not vivos.is_empty():
		for e in vivos:
			print("[sim-sobrou] %s pos %s (herói %s) estado %d hp %.0f disfarce %s rise %.1f los %s" % [e.kind, e.position, p.position, e.state, e.hp, e.disguised, e._rise, w.has_line_of_sight(p.position, e.position)])
	p.hp = Prog.max_hp("devorador")
	return {"t": t, "dano": dano, "golpes": p.hits_taken - golpes0, "vida": vida, "vivos": vivos.size()}

func _sim_bot(p: Node3D, vivos: Array, esquiva: bool) -> void:
	if p.downed or p.rolling:
		return
	if esquiva and p.rolls_left > 0 and p._root_time <= 0:
		var fuga := _sim_perigo(p, vivos)
		if fuga != Vector3.ZERO:
			p.start_roll(fuga)
			return
	var alvo: Node3D = null
	var best := INF
	for e in vivos:
		var d: float = e.position.distance_to(p.position)
		if d < best:
			best = d
			alvo = e
	var to: Vector3 = alvo.position - p.position
	to.y = 0
	var d := to.length()
	var dir := to / d if d > 0.01 else Vector3.FORWARD
	if d > 1.5 + alvo.radius:
		if p._root_time <= 0:
			p.position += dir * 6.0 * (0.5 if p._slow_time > 0 else 1.0) / 60.0
	else:
		p.aim_dir = dir
		p.attack()

## Robô que lê os avisos: aviso quase acabando e ele está dentro → rola pra fora.
func _sim_perigo(p: Node3D, vivos: Array) -> Vector3:
	var pp := Vector3(p.position.x, 0, p.position.z)
	for e in vivos:
		for m in e._marks:
			var mc := Vector3(m[0].x, 0, m[0].z)
			if m[1] < 0.3 and pp.distance_to(mc) < m[2] + 0.6:
				var away := pp - mc
				return away.normalized() if away.length() > 0.1 else Vector3.RIGHT
		if e.state != e.State.WINDUP or e._windup > 0.3:
			continue
		var ep := Vector3(e.position.x, 0, e.position.z)
		if e.attack_name in SIM_LINHA:
			var dd: Vector3 = e._dash_dir
			var rel := pp - ep
			var ao_longo := rel.dot(dd)
			var lado := rel - dd * ao_longo
			if ao_longo > -1.0 and ao_longo < 16.0 and lado.length() < 2.0:
				var perp := dd.cross(Vector3.UP)
				return perp if perp.dot(lado) >= 0 else -perp
		elif e.attack_name in SIM_CIRCULO or e.attack_name in ["leilao", "devolver"]:
			var c := Vector3(e._leap_to.x, 0, e._leap_to.z)
			var raio := 3.2
			if e.attack_name == "leilao":
				c = ep
				raio = e.LEILAO_RAIO + 1.0
			elif e.attack_name == "devolver":
				c = ep
				raio = 3.0
			elif e.kind == "curador" and e.attack_name == "emoldurar":
				for q in e._quadros:
					if pp.distance_to(q) < 3.0:
						c = q
			if pp.distance_to(c) < raio:
				var away := pp - c
				return away.normalized() if away.length() > 0.1 else Vector3.RIGHT
	return Vector3.ZERO
