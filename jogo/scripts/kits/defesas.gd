extends RefCounted
## Defesas novas (PDF "15 Defesas Novas"): 5 por tanque (Devorador, Joelho de Titânio, Mestre do Tatame).
## Todas são da categoria Defesa: vão na tecla [R].
## id = "d_<personagem>_<número>", por exemplo "d_joelho_2".
## "desc" diz exatamente o que a habilidade faz no jogo (os números valem antes da Força e dos equipamentos).

const X := preload("res://scripts/kits/expansao.gd")

## [nome, recarga (s), descrição no jogo, ícone]
const LISTA := {
	"devorador": [
		["Marmita de Emergência", 14, "Abre a marmita escondida e come na hora: gasta até 5 cargas e cura 3 de vida por carga gasta. Sem cargas, não funciona.", "estrela"],
		["Barriga de Muralha", 18, "Para de frente pra mira e estufa a barriga por 4 s: não anda, segura os projéteis que batem nela e os amigos atrás dele (até 5 m) levam 60% menos dano.", "escudo"],
		["Cheiro de Churrasco", 20, "Solta cheiro de churrasco: os monstros a até 7 m largam o que estão fazendo e vão atrás dele por 4 s. Nesse tempo, ele leva 40% menos dano.", "onda"],
		["Pele de Torresmo", 16, "Por 6 s, a pele fica crocante: cada carga de comida dá 3% menos dano recebido (até 30% com 10 cargas). Não gasta as cargas.", "escudo"],
		["Soneca Pós-Almoço", 40, "Gasta 4 cargas e prepara a soneca por 10 s: se a vida cair abaixo de 25% nesse tempo, ele cochila 2 s sem levar dano e acorda com 30% da vida.", "estrela"],
	],
	"joelho": [
		["Blindagem de Placas", 15, "Encaixa placas de titânio: escudo de 15 por 8 s, mas cada golpe só arranca no máximo 5 dele. Golpe forte de chefe não leva tudo de uma vez.", "escudo"],
		["Joelheira de Barricada", 17, "Arranca a joelheira e finca no chão na mira (até 4 m): vira uma parede de 2,5 m por 5 s que bloqueia monstros e projéteis. Você e os amigos se protegem atrás.", "escudo"],
		["Óleo de Junta", 14, "Lubrifica as juntas: tira lentidão e tontura na hora e, por 5 s, fica imune a elas. Cada rolada nesse tempo dura 30% mais e não deixa ele ser acertado.", "copo"],
		["Recarga Hidráulica", 18, "Por 4 s, metade do dano que levar entra no pistão em vez da vida. No fim, o pistão solta a pressão: cura metade do que guardou e carrega a mola.", "onda"],
		["Modo Cofre", 32, "Fecha a armadura toda por 2,5 s: nada machuca, mas não anda nem ataca. Quem bater nele leva o tranco do metal (tonto 1 s).", "escudo"],
	],
	"tatame": [
		["Bater no Tatame", 13, "Por 6 s, cada golpe forte (8 ou mais) é amortecido com a queda do judô: leva metade do dano e levanta com 0,5 s sem ser acertado.", "estrela"],
		["Professor da Turma", 18, "Liga-se ao amigo mais perto (até 8 m) por 6 s: 40% do dano que ele levaria vai para o Mestre (que ainda leva 15% menos pela faixa). Sozinho, não pode ser usado.", "escudo"],
		["Respiração de Faixa", 16, "Respira fundo 1,5 s parado: cura 20% da vida. Se ninguém interromper, ganha +20% de defesa por 6 s.", "onda"],
		["Dojo Sagrado", 20, "Estende um tatame de 3,5 m no chão por 6 s: amigos dentro levam 25% menos dano e projéteis que entram perdem metade da força.", "escudo"],
		["Saudação Respeitosa", 30, "Faz a reverência ao monstro mais forte perto (até 8 m, chefe também): por 5 s ele só pode atacar o Mestre, e esses golpes saem 50% mais fracos.", "estrela"],
	],
}

static func is_defesa(id: String) -> bool:
	return id.begins_with("d_")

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

static func ids(character_id: String) -> Array:
	var out := []
	for i in LISTA.get(character_id, []).size():
		out.append("d_%s_%d" % [character_id, i + 1])
	return out

static func nome(id: String) -> String:
	var e := _entry(id)
	return str(e[0]) if not e.is_empty() else id

static func desc(id: String) -> String:
	var e := _entry(id)
	return str(e[2]) if not e.is_empty() else ""

static func cd_total(id: String) -> float:
	var e := _entry(id)
	return float(e[1]) if not e.is_empty() else 10.0

static func icone(id: String) -> Array:
	var e := _entry(id)
	return [str(e[3]) if not e.is_empty() else "escudo", X.CORES.get(char_of(id), Color.WHITE), id]

static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

## Buff só em você (raio pequeno, como a Base Irremovível).
static func _self(kit, kind: String, value: float, time: float) -> void:
	kit.support(kind, kit.p.position, 0.3, value, time)

# ---------- Uso ----------

## Roda a defesa. Devolve false se não deu pra usar (aí não entra em recarga).
static func use(kit, id: String) -> bool:
	var p = kit.p
	var c: Color = X.CORES.get(char_of(id), Color.WHITE)
	c.a = 0.85
	var pos: Vector3 = _flat(p.position)
	var aim: Vector3 = p.aim_dir
	match id:
		# ===== DEVORADOR =====
		"d_devorador_1": # Marmita de Emergência
			if not "charges" in kit or kit.charges <= 0:
				kit.fail("Sem cargas de comida pra marmita")
				return false
			var n: int = mini(5, kit.charges)
			kit.charges -= n
			kit.support("cura", pos, 0.3, 3.0 * n)
			kit.fx("marmita_cura", pos, 1.0, Color(0.5, 1, 0.5, 0.85), 0.5)
			p.toast("Marmita: %d cargas viraram %d de vida" % [n, 3 * n])
		"d_devorador_2": # Barriga de Muralha
			p.hab_dash(aim, 0.0, 4.0)
			var wall: Vector3 = _flat(p.world.ray_end(pos, aim, 1.2))
			kit.zone("barreira", wall, 1.3, 4.0)
			var behind := pos - aim * 3.0
			X._repeat(p, 0.5, 8, func():
				kit.support("defesa", behind, 2.4, 0.6, 0.6)
				return false)
			kit.support("defesa", behind, 2.4, 0.6, 0.6)
			kit.fx("barriga_muralha_aura", wall, 1.3, c, 4.0)
		"d_devorador_3": # Cheiro de Churrasco
			if kit.enemies_near(pos, 7.0).is_empty():
				kit.fail("Nenhum monstro a até 7 m")
				return false
			Net.call_host(p.world, "request_taunt", [pos, 7.0, 4.0, false, false])
			_self(kit, "defesa", 0.4, 4.0)
			kit.fx("churrasco_onda", pos, 7.0, Color(1, 0.6, 0.3, 0.6), 0.6)
		"d_devorador_4": # Pele de Torresmo
			var n: int = int(kit.charges) if "charges" in kit else 0
			if n <= 0:
				kit.fail("Precisa de cargas de comida")
				return false
			var v: float = minf(0.3, 0.03 * n)
			_self(kit, "defesa", v, 6.0)
			kit.fx("torresmo_aura", pos, 1.3, Color(0.9, 0.6, 0.25, 0.85), 0.8)
			p.toast("Pele de Torresmo: -%d%% de dano" % int(round(v * 100)))
		"d_devorador_5": # Soneca Pós-Almoço
			if not X._charges(kit, 4):
				return false
			var st := {"usou": false}
			p.hab_damage_fn(10.0, func(amount: float, _from: Vector3, _raw: float) -> float:
				if st["usou"] or p.hp - amount >= p.max_hp * 0.25:
					return amount
				st["usou"] = true
				p.hab_dmg_t = 0.0
				p._invuln = 2.0
				p.hab_dash(Vector3.ZERO, 0.0, 2.0)
				kit.fx("soneca_aura", p.position, 1.2, Color(0.7, 0.7, 1, 0.85), 2.0)
				p.world.fx_text(p.position, "ZzZ", Color(0.8, 0.8, 1))
				X._later(p, 2.0, func():
					kit.support("cura", p.position, 0.3, maxf(0.0, p.max_hp * 0.3 - p.hp))
					p.toast("Acordou da soneca!"))
				return 0.0)
			kit.fx("soneca_aura", pos, 1.0, Color(0.7, 0.7, 1, 0.6), 0.6)
			p.toast("Soneca pronta por 10 s")
		# ===== JOELHO =====
		"d_joelho_1": # Blindagem de Placas
			p.add_shield(15.0, 8.0)
			p.hab_damage_fn(8.0, func(amount: float, _from: Vector3, _raw: float) -> float:
				if p.escudo <= 0.0:
					p.hab_dmg_t = 0.0
					return amount
				var lost: float = minf(minf(amount, 5.0), p.escudo)
				p.escudo -= lost
				p.world.fx_text(p.position, "PLACA (%d)" % ceil(lost), Color(0.75, 0.85, 0.95))
				if p.escudo <= 0.0:
					p.hab_dmg_t = 0.0
				return 0.0)
			kit.fx("placas_escudo", pos, 1.3, Color(0.75, 0.8, 0.9, 0.9), 0.8)
		"d_joelho_2": # Joelheira de Barricada
			var spot: Vector3 = kit.aim_spot(4.0)
			var side: Vector3 = aim.cross(Vector3.UP).normalized()
			for k in [-0.85, 0.0, 0.85]:
				kit.zone("parede", _flat(spot) + side * k, 0.55, 5.0)
			kit.fx("barricada_impacto", spot, 1.4, Color(0.8, 0.85, 0.9, 0.9), 0.4)
			p.world.shake(0.15, spot)
		"d_joelho_3": # Óleo de Junta
			p.hab_resist(5.0)
			p._slow_time = 0.0
			p.hab_oil_t = 5.0
			_self(kit, "limpar", 0.0, 0.0)
			kit.fx("oleo_aura", pos, 1.1, Color(0.85, 0.75, 0.3, 0.85), 0.6)
		"d_joelho_4": # Recarga Hidráulica
			var st := {"guardado": 0.0}
			p.hab_damage_fn(4.0, func(amount: float, _from: Vector3, _raw: float) -> float:
				st["guardado"] += amount * 0.5
				return amount * 0.5)
			kit.fx("hidraulica_aura", pos, 1.2, c, 4.0)
			X._later(p, 4.0, func():
				var cura: float = st["guardado"] * 0.5
				if cura > 0.0:
					kit.support("cura", p.position, 0.3, cura)
				if "_spring" in kit:
					kit._spring = kit.MOLA_TIME
				kit.fx("joelho_mola", p.position, 0.8, Color(0.95, 0.8, 0.15, 0.9), 0.3)
				p.toast("Pistão soltou a pressão: +%d de vida e mola carregada" % ceil(cura)))
		"d_joelho_5": # Modo Cofre
			p.hab_dash(Vector3.ZERO, 0.0, 2.5)
			p._attack_cd = maxf(p._attack_cd, 2.5)
			p.hab_guard_custom(99, 2.5, func(from: Vector3):
				var foe := X._closest(kit, from, 3.5)
				if foe:
					X._hit(kit, foe, 0.0, 2.0, {"atordoar": 1.0}))
			kit.fx("cofre_escudo", pos, 1.3, Color(0.7, 0.75, 0.85, 0.95), 2.5)
		# ===== TATAME =====
		"d_tatame_1": # Bater no Tatame
			p.hab_damage_fn(6.0, func(amount: float, _from: Vector3, raw: float) -> float:
				if raw < 8.0:
					return amount
				p._invuln = maxf(p._invuln, 0.5)
				p.world.fx_text(p.position, "AMORTECEU", Color(0.7, 0.9, 1))
				kit.fx("ukemi_impacto", p.position, 1.2, c, 0.3)
				return amount * 0.5)
			kit.fx("ukemi_aura", pos, 1.1, c, 0.6)
		"d_tatame_2": # Professor da Turma
			var aluno: Node = null
			var best := 8.0
			for o in p.get_tree().get_nodes_in_group("players"):
				if o != p and not o.downed and o.position.distance_to(p.position) <= best:
					best = o.position.distance_to(p.position)
					aluno = o
			if aluno == null:
				kit.fail("Nenhum amigo a até 8 m")
				return false
			Net.call_host(p.world, "request_guardian", [String(aluno.name), 0.4, 6.0])
			kit.fx("professor_aura", aluno.position, 1.2, c, 6.0)
			p.toast("Protegendo o aluno por 6 s")
		"d_tatame_3": # Respiração de Faixa
			p.hab_dash(Vector3.ZERO, 0.0, 1.5)
			var hits0: int = p.hits_taken
			kit.fx("respiracao_aura", pos, 1.2, c, 1.5)
			X._later(p, 1.5, func():
				kit.support("cura", p.position, 0.3, p.max_hp * 0.2)
				if p.hits_taken == hits0:
					_self(kit, "defesa", 0.2, 6.0)
					p.toast("Respiração completa: +20% de defesa")
				else:
					p.toast("Respiração interrompida"))
		"d_tatame_4": # Dojo Sagrado
			kit.zone("dojo", pos, 3.5, 6.0)
			X._repeat(p, 0.5, 12, func():
				kit.support("defesa", pos, 3.5, 0.25, 0.6)
				return false)
			kit.support("defesa", pos, 3.5, 0.25, 0.6)
			kit.fx("dojo_aura", pos, 3.5, c, 0.6)
		"d_tatame_5": # Saudação Respeitosa
			if kit.enemies_near(pos, 8.0).is_empty():
				kit.fail("Nenhum monstro a até 8 m")
				return false
			Net.call_host(p.world, "request_taunt", [pos, 8.0, 5.0, true, true])
			kit.fx("saudacao_aura", pos, 1.2, c, 0.6)
		_:
			return false
	return true
