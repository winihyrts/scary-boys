extends RefCounted
## SB-Poderes (PDF "Oficina de Poderes"): as 36 ideias novas, 4 por personagem (3 técnicas e 1 especial).
## Os 18 poderes "V9" do PDF já existiam (a técnica e o especial de cada um).
## Entram como opções no menu de habilidades, cada uma na tecla da sua categoria (scripts/kits/categorias.gd).
## id = "p_<personagem>_<número>", por exemplo "p_palito_3". O número 4 é sempre o especial.
## Poderes de "aperte de novo" (Última Fatia, Troca de Sombra, Match Point, Pedido Especial) entram em
## recarga no 1º toque e guardam uma janela curta em que o 2º toque faz a segunda parte.
## "desc" diz exatamente o que a habilidade faz no jogo (os números valem antes da Força e dos equipamentos).

const X := preload("res://scripts/kits/expansao.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")

## [nome, "t" técnica / "e" especial, recarga (s), descrição no jogo, ícone]
const LISTA := {
	"devorador": [
		["Prato Feito", "t", 12, "Puxa toda comida solta a até 9 m até a boca (cada porção dá suas cargas). Monstros no caminho de cada prato levam 2 de dano e são empurrados pro lado.", "onda"],
		["Reserva de Gordura", "t", 16, "Gasta 3 cargas: escudo de 12 por 8 s. Se ele quebrar, solta uma onda de impacto em 3,5 m: 5 de dano, empurra longe e deixa tonto 0,6 s.", "escudo"],
		["Pimenta Braba", "t", 10, "Cospe fogo em leque (4,5 m): 5 de dano. Se comeu nos últimos 5 s, deixa uma faixa de brasas por 5 s (1,5 de dano a cada 0,5 s).", "chama"],
		["Última Fatia", "e", 30, "Joga uma pizza (até 9 m) que atrai a horda por 4 s. Aperte de novo pra saltar nela: esmaga em 3,5 m com 8 + 2,5 por monstro reunido (máx. 30) e tontura 1 s.", "estrela"],
	],
	"palito": [
		["Lixa de Bolso", "t", 12, "Fica parado 1 s afiando as unhas. Se terminar sem levar golpe, abre as garras por 3 s (+3 de dano e sangramento).", "garra"],
		["Fresta", "t", 11, "Vira de lado e atravessa 6 m de fileira sem tomar dano. Com as garras abertas, deixa um corte em cada um (4 de dano e sangramento).", "seta"],
		["Unha Encravada", "t", 12, "Crava a unha no alvo (até 8 m) e puxa: 4 de dano, ele vem até você e fica tonto 0,6 s. Chefes e pesados: é você que vai até eles.", "garra"],
		["Mil Cortes de Papel", "e", 30, "Corre entre os monstros sangrando a até 9 m (até 6) e corta cada um: 6 de dano e sangra de novo. Se só um estiver sangrando, dá 3 cortes nele.", "garra"],
	],
	"eclipse": [
		["Lua Minguante", "t", 9, "Lança uma lua até 8 m que volta à mão: 4 de dano na ida. Na volta, quem ela pegar pelas costas leva 8 (os outros, 3).", "sombra"],
		["Troca de Sombra", "t", 14, "Deixa uma cópia imóvel que atrai os monstros por 5 s (aguenta 20). Aperte de novo pra trocar de lugar com ela.", "sombra"],
		["Prego de Breu", "t", 12, "Prende a sombra de um monstro (até 9 m) por 4 s: 2 de dano, não anda e só gira devagar (só ataca quem estiver na frente dele).", "seta"],
		["Noite em Dobro", "e", 26, "Por 6 s, uma sombra aparece atrás de cada monstro que você acertar e repete a lâmina com metade do dano.", "sombra"],
	],
	"joelho": [
		["Amortecedor", "t", 10, "Trava as joelheiras por 2,5 s: bloqueia o próximo golpe que vier pela frente. Se o golpe vier no primeiro 0,6 s, carrega a mola.", "escudo"],
		["Chute de Tabela", "t", 11, "Chuta o monstro da frente: 6 de dano. Se bater numa parede, fica tonto 2 s. Se bater em outro monstro, derruba os dois (tontos 1,5 s).", "seta"],
		["Pistão Duplo", "t", 8, "Joelhada curta: 6 de dano. Com a mola carregada, gasta a carga e lança o alvo pro alto com a outra perna (10 de dano, no ar 1,5 s).", "estrela"],
		["Modo Britadeira", "e", 26, "Finca os pés por 3,2 s e solta 8 joelhadas: cada uma manda uma onda de 6 m pra frente (5 de dano). Gira pra mirar, mas não anda.", "onda"],
	],
	"prompt": [
		["Ctrl + Z", "t", 9, "Desfaz o seu rascunho mais novo e cega os monstros a até 3 m dele por 3 s (só acham quem está colado). Se o rascunho veio do Faz Eu de Novo, ele volta com metade da recarga.", "rabisco"],
		["Borracha Mágica", "t", 11, "Passa uma borracha gigante à frente: apaga os projéteis inimigos até ~5 m e empurra quem estiver perto. Cada projétil apagado deixa o próximo desenho 25% mais forte e 1 s mais longo (até 4).", "rabisco"],
		["Copiar e Colar", "t", 10, "Duplica seu rascunho mais novo no ponto mirado. A cópia herda o tempo que falta do original e não pode ser copiada de novo.", "rabisco"],
		["Fora da Moldura", "e", 28, "Desenha um quadro (3 m) no chão por 8 s. Seus desenhos dentro dele ficam gigantes e batem em área (+50%). Se estiver vazio, surge um boneco de papel gigante.", "rabisco"],
	],
	"raquetador": [
		["Voleio", "t", 9, "Por 2 s, rebate o próximo golpe que vier pela frente. No primeiro 0,6 s, devolve a bola em quem atirou (10 de dano e tonto); depois disso, no monstro da frente (6).", "bola"],
		["Deixadinha", "t", 11, "Bola curta (até 8 m) que quica e atrai os monstros a até 5,5 m pro ponto de queda. O segundo quique deixa lento por 3 s quem estiver perto.", "bola"],
		["Efeito Lateral", "t", 10, "Bola curva que contorna o primeiro alvo na mira e bate de lado: 6 de dano nele e em quem estiver perto, empurrando todos pra linha da mira.", "bola"],
		["Match Point", "e", 28, "Bola no alvo (7 de dano) que volta depois de cada acerto. Aperte quando ela chegar pra rebater 50% mais forte, até 3 vezes. Errar o tempo encerra a jogada.", "bola"],
	],
	"tatame": [
		["Puxada de Guarda", "t", 10, "Puxa o monstro (até 6 m) pra distância de pegada: 2 de dano e tonto 0,6 s. Se for pesado demais, é o Mestre que é puxado.", "onda"],
		["Defesa de Quadril", "t", 12, "Espera por 1,5 s. Se um monstro te atacar de perto, desvia pras costas dele: ele fica tonto 1 s e o próximo golpe dá +5.", "sombra"],
		["Passagem de Guarda", "t", 12, "Desliza em volta do alvo (até 5 m) até as costas dele, sem tomar dano. Quem cruzar o caminho é varrido (4 de dano, derrubado).", "seta"],
		["Rei do Tatame", "e", 28, "Área de luta (4 m) por 8 s. A cada 3 golpes seus lá dentro, todos no círculo caem (4 de dano, tontos 1 s). Usar uma técnica (arremesso) adianta a próxima varrida.", "estrela"],
	],
	"elimar": [
		["Pedido Especial", "t", 6, "Escolhe a receita do próximo Shake da Casa (aperte de novo em até 3 s pra passar pra próxima). Sem o Shake equipado, serve meia dose da receita aos seus pés.", "copo"],
		["Gelo Picado", "t", 13, "Espalha gelo (3,2 m) por 6 s: monstros escorregam pra borda e ficam lentos. Se o Shake Amargo cair no gelo, congela os pés deles (tontos 2,5 s).", "gelo"],
		["Entrega Expressa", "t", 12, "Desliza até o amigo mais perto (até 9 m) e cura os dois em 6. Sozinho, desliza pra mira e bebe a dose (cura 6).", "copo"],
		["Saideira", "e", 26, "Serve as três receitas de uma vez (4 m): amigos curam 6 e ganham +30% de velocidade e +15% de dano por 5 s; monstros levam 7, ficam lentos e envenenados.", "copo"],
	],
	"mister": [
		["Cupom de Desconto", "t", 10, "Marca um monstro com \"50% OFF\" por 8 s (até 10 m). Se o grupo derrubar ele antes, quem derrubou recupera metade da recarga da última técnica.", "buff"],
		["Microfone Aberto", "t", 11, "Grito em cone (5,5 m): 2 de dano e interrompe golpes (tonto 0,5 s). Cada um interrompido vira seguidor se morrer nos 5,5 s seguintes.", "onda"],
		["Grupo VIP", "t", 14, "Gasta 2 seguidores: põe o amigo mais perto (até 9 m) na área VIP; os dois andam 30% mais rápido por 6 s. Sozinho, o bônus dura o dobro.", "buff"],
		["Lançamento ao Vivo", "e", 28, "Transmissão de 8 s: cada novo seguidor solta uma onda de megafone (7 m, 5 de dano). No público máximo, a próxima onda sai pra todos os lados (6 m).", "buff"],
	],
}

# ---------- Consultas ----------

static func is_poder(id: String) -> bool:
	return id.begins_with("p_")

static func _entry(id: String) -> Array:
	var parts := id.split("_")
	if parts.size() < 3:
		return []
	var list: Array = LISTA.get(parts[1], [])
	var n := int(parts[2]) - 1
	return list[n] if n >= 0 and n < list.size() else []

static func char_of(id: String) -> String:
	var parts := id.split("_")
	return parts[1] if parts.size() >= 3 else ""

## ids de um personagem: tipo "t" (técnicas) ou "e" (especiais).
static func ids(character_id: String, tipo: String) -> Array:
	var out := []
	var list: Array = LISTA.get(character_id, [])
	for i in list.size():
		if list[i][1] == tipo:
			out.append("p_%s_%d" % [character_id, i + 1])
	return out

static func is_special(id: String) -> bool:
	var e := _entry(id)
	return not e.is_empty() and e[1] == "e"

static func nome(id: String) -> String:
	var e := _entry(id)
	return str(e[0]) if not e.is_empty() else id

static func desc(id: String) -> String:
	var e := _entry(id)
	return str(e[3]) if not e.is_empty() else ""

static func cd_total(id: String) -> float:
	var e := _entry(id)
	return float(e[2]) if not e.is_empty() else 10.0

static func icone(id: String) -> Array:
	var e := _entry(id)
	return [str(e[4]) if not e.is_empty() else "estrela", X.CORES.get(char_of(id), Color.WHITE), id]

# ---------- "Aperte de novo" ----------

static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

static func _pend(kit, id: String) -> Dictionary:
	var d: Dictionary = kit.p.get_meta("pend_" + id, {})
	if d.is_empty() or _now() > float(d["fim"]):
		return {}
	return d

static func _set_pend(kit, id: String, dur: float, data := {}) -> void:
	data["fim"] = _now() + dur
	kit.p.set_meta("pend_" + id, data)

static func _clear_pend(kit, id: String) -> void:
	kit.p.set_meta("pend_" + id, {})

## true se o poder está esperando o 2º toque (aí o toque não olha a recarga).
static func pending(kit, id: String) -> bool:
	return is_poder(id) and not _pend(kit, id).is_empty()

# ---------- Peças ----------

static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

## Monstros numa faixa de "from" até "to".
static func _path(kit, from: Vector3, to: Vector3, width: float) -> Array:
	var out := []
	var d := _flat(to - from)
	var length := d.length()
	if length < 0.1:
		return out
	d /= length
	for e in kit.enemies_near(from + d * length * 0.5, length * 0.5 + width):
		var rel := _flat(e.position - from)
		var along := rel.dot(d)
		if along >= -0.3 and along <= length + 0.3 and (rel - d * along).length() <= width + e.radius:
			out.append(e)
	return out

## Monstro mais perto dentro de um cone à frente.
static func _in_front(kit, from: Vector3, dir: Vector3, reach: float, dot: float) -> Node:
	var best: Node = null
	var best_d := reach + 1.0
	for e in kit.enemies_near(from, reach):
		var to := _flat(e.position - from)
		var dist := to.length()
		if dist > 0.3 and to.normalized().dot(dir) < dot:
			continue
		if dist < best_d and kit.p.world.has_line_of_sight(from, e.position):
			best_d = dist
			best = e
	return best

static func _heavy(e: Node) -> bool:
	return e.is_boss() or e.stats.get("pesado", false) or e.stats.get("estatico", false)

static func _other_player(p, reach: float) -> Node:
	var best: Node = null
	var best_d := reach
	for o in p.get_tree().get_nodes_in_group("players"):
		if o == p or o.downed:
			continue
		var d: float = o.position.distance_to(p.position)
		if d < best_d:
			best_d = d
			best = o
	return best

static func _slide_to(p, spot: Vector3, time := 0.3) -> void:
	var d := _flat(spot - p.position)
	p.hab_dash(d, max(1.0, d.length()) / time, time, 0.0, {}, true)

# ---------- Resposta do anfitrião ----------

static func feedback(kit, kind: String, value: float) -> void:
	var p = kit.p
	match kind:
		"cupom":
			var id: String = kit.last_tech
			if id == "p_mister_1" or id == "":
				# a última técnica foi o próprio cupom: devolve a outra que estiver em recarga
				for s in ["q", "r", "e"]:
					var other: String = X._H().loadout(p.character_id)[s]
					if other != "p_mister_1":
						id = other
			if id == "tecnica":
				kit.tech_cd *= 1.0 - value
			elif id == "especial":
				kit.special_cd *= 1.0 - value
			elif kit.slot_cd.has(id):
				kit.slot_cd[id] = float(kit.slot_cd[id]) * (1.0 - value)
			p.toast("Cupom usado: metade da recarga de volta!")
		"desfazer":
			kit.tech_cd *= 1.0 - value
			p.toast("Ctrl + Z: Faz Eu de Novo com metade da recarga!")
		"desfazer_nada":
			kit.slot_cd["p_prompt_1"] = 0.0
			p.toast("Nenhum rascunho seu pra desfazer.")

# ---------- Segundo toque ----------

static func follow(kit, id: String) -> void:
	var p = kit.p
	var d := _pend(kit, id)
	var c: Color = X.CORES.get(char_of(id), Color.WHITE)
	c.a = 0.85
	match id:
		"p_devorador_4":
			_clear_pend(kit, id)
			var spot: Vector3 = d["spot"]
			_slide_to(p, spot, 0.35)
			kit.announce_special()
			X._later(p, 0.35, func():
				var n: int = kit.enemies_near(p.position, 3.5).size()
				var dmg: float = min(30.0, 8.0 + 2.5 * n)
				kit.hit_area(p.position, 3.5, dmg, 10.0, {"atordoar": 1.0})
				kit.fx("ultima_fatia_impacto", p.position, 3.5, c, 0.5)
				p.world.shake(0.35, p.position)
				if n > 0:
					p.toast("Esmagou %d de uma vez!" % n))
		"p_eclipse_2":
			_clear_pend(kit, id)
			var spot: Vector3 = d["spot"]
			var old: Vector3 = _flat(p.position)
			kit.fx("eclipse_passo", old, 1.2, c, 0.4)
			p.position = spot
			p._invuln = max(p._invuln, 0.4)
			kit.fx("eclipse_passo", spot, 1.2, c, 0.4)
			kit.summon("sombra", old, max(0.5, float(d["fim"]) - _now()), 0.0)
			kit.announce_technique()
		"p_raquetador_4":
			var now := _now()
			if now < float(d["chega"]) - 0.3:
				_clear_pend(kit, id)
				p.toast("Errou o tempo: fim da jogada.")
				return
			var n: int = int(d["n"]) + 1
			_clear_pend(kit, id)
			var x: Object = d["alvo"].get_ref()
			if x == null or not x.is_alive():
				x = X._closest(kit, p.position, 12.0)
			if x == null:
				p.toast("Sem alvo: fim da jogada.")
				return
			p.attack_tick += 1
			p.toast("Rebatida %d!" % n)
			_match_point(kit, x, n, c)
		"p_elimar_1":
			_pedido(kit, true)

# ---------- Uso ----------

## Roda o poder. Devolve false se não deu pra usar (aí não entra em recarga).
static func use(kit, id: String) -> bool:
	var p = kit.p
	var c: Color = X.CORES.get(char_of(id), Color.WHITE)
	c.a = 0.85
	var pos: Vector3 = _flat(p.position)
	var aim: Vector3 = p.aim_dir
	match id:
		# ===== DEVORADOR =====
		"p_devorador_1":
			var foods := []
			for f in p.get_tree().get_nodes_in_group("food"):
				if f.position.distance_to(pos) <= 9.0:
					foods.append(f)
			if foods.is_empty():
				kit.fail("Nenhuma comida solta a até 9 m")
				return false
			Net.call_all(p.world, "pull_food", [pos, 9.0, pos, 0.45])
			var done := {}
			for f in foods:
				var from: Vector3 = _flat(f.position)
				var lane := _flat(pos - from)
				if lane.length() < 0.5:
					continue
				var side := lane.normalized().cross(Vector3.UP)
				for e in _path(kit, from, pos, 1.0):
					if done.has(e):
						continue
					done[e] = true
					var push := side if _flat(e.position - from).dot(side) >= 0 else -side
					X._hit(kit, e, 2.0, 8.0, {}, push)
				Net.call_all(p.world, "lob_fx", [from + Vector3.UP * 0.5, pos + Vector3.UP, 0.45, "comida", c])
			kit.fx("prato_feito", pos, 1.6, c, 0.5)
		"p_devorador_2":
			if not X._charges(kit, 3):
				return false
			p.add_shield(12.0, 8.0)
			p.hab_on_shield_break_t = 8.0
			p.hab_on_shield_break = func():
				kit.hit_area(p.position, 3.5, 5.0, 12.0, {"atordoar": 0.6})
				kit.fx("gordura_onda", p.position, 3.5, c, 0.45)
				p.world.shake(0.25, p.position)
				p.toast("A gordura estourou!")
			kit.fx("gordura_escudo", pos, 1.4, c, 0.8)
		"p_devorador_3":
			X._cone(kit, 4.5, 0.45, 5.0, 3.0, {})
			kit.fx("pimenta_fogo", pos + aim * 2.2, 2.5, Color(1, 0.4, 0.1, 0.85), 0.45)
			if "_since_food" in kit and kit._since_food <= 5.0:
				for k in 3:
					var at: Vector3 = _flat(p.world.ray_end(pos, aim, 1.5 + k * 1.6))
					X._zone(kit, "brasas", at, 1.0, 5.0, 0.5, func(inside):
						for e in inside:
							X._hit(kit, e, 1.5, 0.0, {}))
				p.toast("Comeu agora: faixa de brasas!")
		"p_devorador_4":
			var spot: Vector3 = kit.aim_spot(9.0)
			Net.call_all(p.world, "lob_fx", [pos + Vector3.UP, spot, 0.4, "pizza", c])
			kit.summon("pizza", spot, 4.0, 0.0)
			_set_pend(kit, id, 4.0, {"spot": spot})
			p.toast("Aperte de novo pra saltar na pizza!")
		# ===== PALITO =====
		"p_palito_1":
			if not "_claws_time" in kit:
				return false
			var before: int = p.hits_taken
			p.hab_dash(aim, 0.0, 1.0)
			kit.fx("lixa_faiscas", pos, 0.8, c, 1.0)
			X._later(p, 1.0, func():
				if p.hits_taken == before:
					kit._claws_time = max(kit._claws_time, 3.0)
					p.claws = true
					kit.fx("garras_abrir", p.position, 1.0, Color(0.5, 1, 1, 0.8), 0.3)
					p.toast("Unhas afiadas: garras abertas!")
				else:
					p.toast("Levou um golpe: lixa perdida."))
		"p_palito_2":
			var open: bool = "_claws_time" in kit and kit._claws_time > 0
			p.hab_dash(aim, 20.0, 0.3, 4.0 if open else 0.0, {"sangrar": true} if open else {}, true)
			kit.fx("fresta_fumaca", pos, 1.0, c, 0.4)
		"p_palito_3":
			var t := X._target(kit, 8.0)
			if t == null:
				kit.fail("Nenhum monstro a até 8 m")
				return false
			var to := _flat(t.position - pos)
			Net.call_all(p.world, "lob_fx", [pos + Vector3.UP, t.position + Vector3.UP, 0.15, "unha", c])
			if _heavy(t):
				var spot: Vector3 = _flat(t.position) - to.normalized() * (t.radius + 0.8)
				_slide_to(p, spot, 0.2)
				X._later_on(p, t, 0.2, func(x): X._hit(kit, x, 4.0, 1.0, {}))
				p.toast("Pesado demais: você foi até ele!")
			else:
				X._hit(kit, t, 4.0, 0.0, {"arremessar": pos + to.normalized() * 1.4, "atordoar": 0.6})
			kit.fx("unha_puxao", t.position, 1.0, c, 0.35)
		"p_palito_4":
			var bleeding := []
			for e in kit.enemies_near(pos, 9.0):
				if e.bleeding and bleeding.size() < 6:
					bleeding.append(e)
			if bleeding.is_empty():
				kit.fail("Nenhum monstro sangrando por perto")
				return false
			var cuts: Array = bleeding if bleeding.size() > 1 else [bleeding[0], bleeding[0], bleeding[0]]
			p.hab_dash(aim, 0.0, 0.22 * cuts.size() + 0.1, 0.0, {}, true)
			for i in cuts.size():
				_later_cut(kit, cuts[i], 0.22 * i, c)
		# ===== ECLIPSE =====
		"p_eclipse_1":
			var far: Vector3 = _flat(p.world.ray_end(pos, aim, 8.0))
			var side: Vector3 = aim.cross(Vector3.UP).normalized()
			for e in _path(kit, pos, far, 1.0):
				X._hit(kit, e, 4.0, 1.0, {})
			kit.fx("lua_minguante", (pos + far) * 0.5 + side * 1.2, 1.0, c, 0.4)
			X._later(p, 0.55, func():
				var home: Vector3 = _flat(p.position)
				var travel := _flat(home - far)
				travel = travel.normalized() if travel.length() > 0.1 else -aim
				kit.fx("lua_minguante", (home + far) * 0.5 - side * 1.2, 1.0, c, 0.4)
				for e in _path(kit, far, home, 1.2):
					var fwd: Vector3 = -e.global_transform.basis.z
					fwd.y = 0
					var back := fwd.length() > 0.1 and fwd.normalized().dot(travel) > 0.2
					X._hit(kit, e, 8.0 if back else 3.0, 1.0, {"critico": true} if back else {}, travel)
					if back:
						kit.fx("eclipse_costas", e.position, 1.0, c, 0.25))
		"p_eclipse_2":
			kit.summon("sombra", pos, 5.0, 0.0)
			kit.fx("troca_sombra", pos, 1.2, c, 0.5)
			_set_pend(kit, id, 5.0, {"spot": pos})
			p.toast("Aperte de novo pra trocar de lugar com a cópia")
		"p_eclipse_3":
			var t := X._target(kit, 9.0)
			if t == null:
				kit.fail("Nenhum monstro a até 9 m")
				return false
			X._hit(kit, t, 2.0, 0.0, {"pregar": 4.0})
			kit.fx("prego_breu", t.position, 1.0, c, 4.0)
		"p_eclipse_4":
			var st := {"in": false}
			p.hab_on_hit_t = 6.0
			p.hab_on_hit = func(e):
				if st["in"]:
					return
				var dmg: float = p.BASE_DAMAGE * kit.damage_mult() * 0.5
				X._later_on(p, e, 0.25, func(x):
					st["in"] = true
					kit.fx("sombra_dupla", X._behind(x, p.position), 0.8, c, 0.3)
					X._hit(kit, x, dmg, 1.0, {})
					st["in"] = false)
			kit.fx("noite_dobro", pos, 2.0, c, 1.0)
		# ===== JOELHO =====
		"p_joelho_1":
			var t0 := _now()
			p.hab_guard_custom(1, 2.5, func(_from):
				if _now() - t0 <= 0.6 and "_spring" in kit:
					kit._spring = kit.MOLA_TIME
					kit.fx("joelho_mola", p.position, 0.8, Color(0.95, 0.8, 0.15, 0.9), 0.3)
					p.toast("Bloqueio na hora certa: mola carregada!"), true)
			kit.fx("amortecedor_aura", pos, 1.2, c, 0.6)
		"p_joelho_2":
			var t := X._closest(kit, pos + aim * 1.2, 2.5)
			if t == null:
				kit.fail("Nenhum monstro na frente")
				return false
			var dir := _flat(t.position - pos)
			dir = dir.normalized() if dir.length() > 0.1 else aim
			var free: Vector3 = _flat(p.world.ray_end(t.position, dir, 4.0))
			var room: float = _flat(t.position).distance_to(free)
			var other: Node = null
			for e in _path(kit, t.position, _flat(t.position) + dir * room, 0.8):
				if e != t:
					other = e
					break
			if other:
				var stop: Vector3 = _flat(other.position) - dir * (other.radius + t.radius + 0.2)
				X._hit(kit, t, 6.0, 0.0, {"arremessar": stop, "atordoar": 1.5, "levitar": 0.5}, dir)
				X._hit(kit, other, 4.0, 6.0, {"atordoar": 1.5, "levitar": 0.5}, dir)
				kit.fx("tabela_impacto", other.position, 1.4, c, 0.35)
				p.toast("Tabela! Derrubou os dois.")
			elif room < 3.7:
				X._hit(kit, t, 6.0, 0.0, {"arremessar": free - dir * (t.radius + 0.3), "atordoar": 2.0}, dir)
				kit.fx("tabela_parede", free, 1.2, c, 0.35)
				p.toast("Na parede: tonto!")
			else:
				X._hit(kit, t, 6.0, 14.0, {}, dir)
			kit.fx("chute_impacto", t.position, 1.0, c, 0.3)
		"p_joelho_3":
			var t := X._closest(kit, pos + aim * 1.0, 2.5)
			if t == null:
				kit.fail("Nenhum monstro perto")
				return false
			if "_spring" in kit and kit._spring > 0:
				kit._spring = 0.0
				X._hit(kit, t, 10.0, 2.0, {"levitar": 1.5})
				kit.fx("pistao_lancar", t.position, 1.4, c, 0.4)
				p.toast("Pistão duplo: pro alto!")
			else:
				X._hit(kit, t, 6.0, 5.0, {"atordoar": 0.4})
				kit.fx("pistao_explosao", t.position, 1.0, c, 0.3)
		"p_joelho_4":
			p.hab_dash(aim, 0.0, 3.2)
			_repeat_britadeira(kit, c)
		# ===== PROMPT =====
		"p_prompt_1":
			Net.call_host(p.world, "request_undo", [3.0, 3.0])
			kit.fx("ctrl_z", pos, 1.0, c, 0.4)
		"p_prompt_2":
			var n := 0
			for node in p.world.entities.get_children():
				if node.get_script() == ProjectileScript:
					var to := _flat(node.position - pos)
					if to.length() <= 5.5 and (to.length() < 0.8 or to.normalized().dot(aim) > 0.3):
						n += 1
			kit.zone("barreira", pos + aim * 2.5, 2.8, 0.5)
			X._cone(kit, 3.5, 0.4, 1.0, 6.0, {})
			kit.fx("borracha_onda", pos + aim * 2.5, 2.8, c, 0.4)
			if n > 0:
				var tinta: int = mini(4, int(p.get_meta("tinta_extra", 0)) + n)
				p.set_meta("tinta_extra", tinta)
				p.toast("Apagou %d projéte%s: próximo desenho +%d%%" % [n, "l" if n == 1 else "is", 25 * tinta])
		"p_prompt_3":
			var has := false
			for a in p.get_tree().get_nodes_in_group("allies"):
				if a.owner_id == p.peer_id and a.tipo == "rascunho" and not a.copia and a.is_alive():
					has = true
			if not has:
				kit.fail("Nenhum rascunho pra copiar (use o Faz Eu de Novo)")
				return false
			var spot: Vector3 = kit.aim_spot(7.0)
			Net.call_host(p.world, "request_copy", [spot])
			kit.fx("prompt_desenho", spot, 1.4, c, 0.45)
		"p_prompt_4":
			var spot: Vector3 = kit.aim_spot(7.0)
			kit.zone("hab_branco", spot, 3.0, 8.0)
			kit.fx("moldura_desenho", spot, 3.0, c, 0.6)
			var dmg := 6.0
			var tinta := int(p.get_meta("tinta_extra", 0))
			if tinta > 0:
				p.set_meta("tinta_extra", 0)
				dmg *= 1.0 + 0.25 * tinta
			Net.call_host(p.world, "request_frame", [spot, 3.0, 8.0, dmg * p.damage_scale()])
		# ===== RAQUETADOR =====
		"p_raquetador_1":
			var t0 := _now()
			p.hab_guard_custom(1, 2.0, func(from):
				var dir := _flat(from - p.position)
				dir = dir.normalized() if dir.length() > 0.1 else p.aim_dir
				var shooter := _in_front(kit, p.position, dir, 16.0, 0.8)
				if _now() - t0 <= 0.6 and shooter:
					Net.call_all(p.world, "lob_fx", [p.position + Vector3.UP, shooter.position, 0.3, "bola", c])
					X._later_on(p, shooter, 0.3, func(x):
						X._hit(kit, x, 10.0, 4.0, {"atordoar": 0.8})
						kit.fx("bola_impacto", x.position, 1.2, c, 0.3))
					p.toast("Voleio perfeito: de volta pra quem atirou!")
				else:
					var t := _in_front(kit, p.position, p.aim_dir, 10.0, 0.5)
					if t:
						Net.call_all(p.world, "lob_fx", [p.position + Vector3.UP, t.position, 0.3, "bola", c])
						X._later_on(p, t, 0.3, func(x): X._hit(kit, x, 6.0, 3.0, {})), true)
			kit.fx("voleio_aura", pos + aim, 1.0, c, 0.5)
		"p_raquetador_2":
			var spot: Vector3 = kit.aim_spot(8.0)
			Net.call_all(p.world, "lob_fx", [pos + Vector3.UP, spot, 0.5, "bola", c])
			X._later(p, 0.5, func():
				kit.fx("deixadinha_quique", spot, 1.2, c, 0.3)
				for e in kit.enemies_near(spot, 5.5):
					var d := _flat(spot - e.position)
					if d.length() > 0.6:
						X._hit(kit, e, 1.0, min(14.0, sqrt(50.0 * d.length())), {}, d.normalized()))
			X._later(p, 1.0, func():
				kit.fx("deixadinha_quique", spot, 2.5, c, 0.3)
				kit.hit_area(spot, 2.5, 1.0, 0.0, {"lento": 3.0}))
		"p_raquetador_3":
			var t := _in_front(kit, pos, aim, 12.0, 0.6)
			if t == null:
				kit.fail("Nenhum monstro na mira")
				return false
			var side: Vector3 = aim.cross(Vector3.UP).normalized()
			var lat: float = _flat(t.position - pos).dot(side)
			var sgn := 1.0 if lat >= 0 else -1.0
			var push := -side * sgn if absf(lat) > 0.4 else aim
			Net.call_all(p.world, "lob_fx", [pos + Vector3.UP, t.position + side * sgn * 1.8, 0.3, "bola", c])
			var targets := [t]
			for e in kit.enemies_near(t.position, 2.0):
				if e != t:
					targets.append(e)
			for e in targets:
				X._later_on(p, e, 0.35, func(x): X._hit(kit, x, 6.0, 9.0, {"atordoar": 0.3}, push))
			X._later(p, 0.35, func(): kit.fx("efeito_lateral", t.position if is_instance_valid(t) else pos, 1.4, c, 0.3))
		"p_raquetador_4":
			var t := X._target(kit, 12.0)
			if t == null:
				kit.fail("Nenhum monstro a até 12 m")
				return false
			_match_point(kit, t, 0, c)
		# ===== TATAME =====
		"p_tatame_1":
			var t := X._target(kit, 6.0)
			if t == null:
				kit.fail("Nenhum monstro a até 6 m")
				return false
			var to := _flat(t.position - pos)
			if _heavy(t):
				_slide_to(p, _flat(t.position) - to.normalized() * (t.radius + 0.8), 0.25)
				p.toast("Pesado demais: o Mestre é que foi puxado!")
			else:
				X._hit(kit, t, 2.0, 0.0, {"arremessar": pos + to.normalized() * 1.4, "atordoar": 0.6})
			kit.fx("puxada_guarda", t.position, 1.0, c, 0.35)
		"p_tatame_2":
			p.hab_guard_custom(1, 1.5, func(from):
				var foe := X._closest(kit, from, 3.5)
				if foe == null:
					return
				var back := X._behind(foe, p.position)
				if p.world.has_line_of_sight(foe.position, back):
					p.position = _flat(back)
				X._hit(kit, foe, 3.0, 0.0, {"atordoar": 1.0})
				p.hab_next({"dmg": 5.0, "fx": "quadril_impacto", "cor": c}, 3.0)
				kit.fx("quadril_esquiva", p.position, 1.0, c, 0.3)
				p.toast("Defesa de quadril: nas costas dele!"))
			kit.fx("quadril_aura", pos, 1.2, c, 0.6)
		"p_tatame_3":
			var t := X._target(kit, 5.0)
			if t == null:
				kit.fail("Nenhum monstro a até 5 m")
				return false
			var spot := _flat(X._behind(t, pos))
			var d := _flat(spot - pos)
			p.hab_dash(d, max(1.0, d.length()) / 0.3, 0.3, 4.0, {"atordoar": 0.8, "levitar": 0.3}, true)
			kit.fx("passagem_guarda", pos, 1.0, c, 0.4)
		"p_tatame_4":
			var center := pos
			kit.zone("hab_branco", center, 4.0, 8.0)
			kit.fx("rei_tatame", center, 4.0, c, 0.6)
			var st := {"n": 0, "need": 3, "tech": p.tech_tick, "in": false}
			p.hab_on_hit_t = 8.0
			p.hab_on_hit = func(e):
				if st["in"] or _flat(e.position).distance_to(center) > 4.5:
					return
				if p.tech_tick != st["tech"]:
					st["tech"] = p.tech_tick
					st["need"] = 2 # arremessou alguém lá dentro: a próxima varrida chega antes
				st["n"] += 1
				if st["n"] >= st["need"]:
					st["n"] = 0
					st["need"] = 3
					st["in"] = true
					kit.hit_area(center, 4.0, 4.0, 3.0, {"atordoar": 1.0, "levitar": 0.4})
					st["in"] = false
					kit.fx("tatame_raspagem", center, 4.0, Color(1, 1, 1, 0.8), 0.45)
		# ===== ELIMAR =====
		"p_elimar_1":
			return _pedido(kit, false)
		"p_elimar_2":
			var spot: Vector3 = kit.aim_spot(7.0)
			kit.zone("gelo", spot, 3.2, 6.0)
			kit.fx("gelo_picado", spot, 3.2, Color(0.8, 0.95, 1, 0.85), 0.5)
			X._repeat(p, 0.4, 15, func():
				for e in kit.enemies_near(spot, 3.2):
					var away := _flat(e.position - spot)
					if away.length() < 2.6:
						var dir := away.normalized() if away.length() > 0.1 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
						X._hit(kit, e, 0.0, 5.0, {"lento": 1.0}, dir)
					else:
						X._hit(kit, e, 0.0, 0.0, {"lento": 1.0})
				return false)
		"p_elimar_3":
			var friend := _other_player(p, 9.0)
			if friend:
				var to := _flat(friend.position - pos)
				_slide_to(p, _flat(friend.position) - to.normalized() * 1.0, 0.3)
				X._later(p, 0.3, func():
					kit.support("cura", p.position, 2.5, 6.0)
					kit.fx("entrega_cura", p.position, 2.0, c, 0.6))
				p.toast("Entrega expressa!")
			else:
				_slide_to(p, kit.aim_spot(6.0), 0.3)
				X._later(p, 0.3, func():
					kit.support("cura", p.position, 0.5, 6.0)
					kit.fx("entrega_cura", p.position, 1.2, c, 0.6))
		"p_elimar_4":
			var spot: Vector3 = kit.aim_spot(7.0)
			for r in ["maca", "melancia", "amarga"]:
				Net.call_all(p.world, "lob_fx", [pos + Vector3.UP * 1.3, spot + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), 0.45, "shake_" + r, c])
			X._later(p, 0.45, func():
				kit.support("cura", spot, 4.0, 6.0)
				kit.support("velocidade", spot, 4.0, 0.3, 5.0)
				kit.support("dano", spot, 4.0, 0.15, 5.0)
				kit.hit_area(spot, 4.0, 7.0, 1.0, {"lento": 3.0, "veneno": 4})
				if p.world.in_zone("gelo", spot):
					kit.hit_area(spot, 4.0, 0.0, 0.0, {"atordoar": 2.5})
					p.toast("Congelou!")
				kit.fx("saideira", spot, 4.0, c, 0.6))
		# ===== MISTER =====
		"p_mister_1":
			var t := X._target(kit, 10.0)
			if t == null:
				kit.fail("Nenhum monstro a até 10 m")
				return false
			X._hit(kit, t, 0.0, 0.0, {"cupom": 8.0})
			kit.fx("cupom_aviso", t.position, 1.0, c, 8.0)
			Net.call_all(p.world, "fx_text", [t.position + Vector3.UP * 1.6, "50% OFF", Color(1, 0.8, 0.3)])
		"p_mister_2":
			var hit := X._cone(kit, 5.5, 0.45, 2.0, 4.0, {"atordoar": 0.5})
			if "_recent" in kit:
				for e in hit:
					kit._recent[e] = -3.0 # conta como dele por 5,5 s
			kit.fx("microfone_onda", pos + aim * 2.5, 3.0, c, 0.45)
		"p_mister_3":
			if not "seguidores" in kit or kit.seguidores < 2:
				kit.fail("Precisa de 2 seguidores")
				return false
			kit.seguidores -= 2
			var friend := _other_player(p, 9.0)
			if friend:
				kit.zone("vip", _flat(friend.position), 2.0, 6.0)
				kit.support("velocidade", pos, 0.6, 0.3, 6.0)
				kit.support("velocidade", friend.position, 0.6, 0.3, 6.0)
				p.toast("Grupo VIP: vocês dois mais rápidos!")
			else:
				kit.zone("vip", pos, 2.0, 12.0)
				kit.support("velocidade", pos, 0.6, 0.3, 12.0)
				p.toast("VIP sozinho: bônus em dobro!")
		"p_mister_4":
			_ao_vivo(kit, c)
		_:
			return false
	return true

# ---------- Peças de cada poder ----------

static func _later_cut(kit, target: Node, t: float, c: Color) -> void:
	var p = kit.p
	X._later_on(p, target, t, func(x):
		p.position = _flat(x.position) - _flat(x.position - p.position).normalized() * (x.radius + 0.6)
		X._hit(kit, x, 6.0, 1.0, {"sangrar": true})
		kit.fx("mil_cortes", x.position, 1.0, c, 0.25))

static func _repeat_britadeira(kit, c: Color) -> void:
	var p = kit.p
	X._repeat(p, 0.4, 8, func():
		var a: Vector3 = p.aim_dir
		p.face_aim_now()
		p.attack_tick += 1
		X._line(kit, p.position, a, 6.0, 1.1, 5.0, 5.0, {"atordoar": 0.3}, a)
		kit.fx("britadeira_onda", p.position + a * 3.0, 1.5, c, 0.3)
		p.world.shake(0.12, p.position)
		return false)

## Match Point: bola vai, bate e volta. A janela do 2º toque abre quando ela chega.
static func _match_point(kit, target: Node, n: int, c: Color) -> void:
	var p = kit.p
	Net.call_all(p.world, "lob_fx", [p.position + Vector3.UP, target.position, 0.3, "bola", c])
	X._later_on(p, target, 0.3, func(x):
		X._hit(kit, x, 7.0 * pow(1.5, n), 3.0 + n * 2.0, {"atordoar": 0.3 * n})
		kit.fx("bola_impacto", x.position, 1.0 + 0.3 * n, c, 0.3)
		if n >= 3:
			p.toast("MATCH POINT!")
			return
		Net.call_all(p.world, "lob_fx", [x.position + Vector3.UP, p.position + Vector3.UP, 0.45, "bola", c])
		var chega := _now() + 0.45
		_set_pend(kit, "p_raquetador_4", 0.8, {"chega": chega, "n": n, "alvo": weakref(x)}))

## Pedido Especial: troca a receita do próximo Shake. again = 2º toque (passa pra próxima de novo).
static func _pedido(kit, _again: bool) -> bool:
	var p = kit.p
	if not "_next" in kit:
		return false
	var lo: Dictionary = X._H().loadout(p.character_id)
	var has_shake: bool = "tecnica" in lo.values()
	kit._next += 1
	var recipe: String = kit.next_recipe()
	var info: Dictionary = kit.RECEITA_INFO[recipe]
	if has_shake:
		p.toast("Pedido: próximo shake de %s (%s)" % [info["nome"], info["efeito"]])
		_set_pend(kit, "p_elimar_1", 3.0)
		return true
	# sem o Shake equipado: meia dose aos pés
	var pos: Vector3 = _flat(p.position)
	var col: Color = info["cor"]
	kit.fx("shake_" + recipe, pos, 2.0, Color(col.r, col.g, col.b, 0.7), 0.5)
	match recipe:
		"maca":
			kit.support("cura", pos, 2.0, kit.CURA_MACA * 0.5)
		"melancia":
			kit.support("velocidade", pos, 2.0, 0.15, 5.0)
			kit.support("dano", pos, 2.0, 0.08, 5.0)
		"amarga":
			kit.hit_area(pos, 2.0, kit.AMARGA_DANO * 0.5, 1.0, {"lento": 1.5, "veneno": 1})
	p.toast("Meia dose de %s" % info["nome"])
	return true

## Lançamento ao Vivo: cada seguidor novo solta uma onda de megafone.
static func _ao_vivo(kit, c: Color) -> void:
	var p = kit.p
	if not "seguidores" in kit:
		return
	var st := {"last": int(kit.seguidores), "full": false}
	var wave := func():
		var at: Vector3 = p.position
		if int(kit.seguidores) >= kit.MAX_SEGUIDORES and not st["full"]:
			st["full"] = true
			kit.hit_area(at, 6.0, 6.0, 8.0, {})
			kit.fx("megafone_onda", at, 6.0, c, 0.5)
			p.toast("PÚBLICO MÁXIMO: onda pra todo lado!")
		else:
			X._cone(kit, 7.0, 0.5, 5.0, 8.0, {})
			kit.fx("megafone_onda", at + p.aim_dir * 3.5, 3.5, c, 0.4)
	kit.fx("ao_vivo", p.position, 2.0, Color(1, 0.2, 0.2, 0.85), 1.0)
	p.toast("AO VIVO! Cada seguidor novo solta uma onda.")
	X._repeat(p, 0.2, 40, func():
		var now_s: int = int(kit.seguidores)
		if now_s > st["last"]:
			for k in now_s - st["last"]:
				wave.call()
		st["last"] = now_s
		return false)
	# no máximo não entram seguidores novos: cada monstro derrubado conta como um
	p.hab_on_kill_t = 8.0
	p.hab_on_kill = func():
		if int(kit.seguidores) >= kit.MAX_SEGUIDORES:
			wave.call()
