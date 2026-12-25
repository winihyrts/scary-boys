extends "res://scripts/kits/kit.gd"
## CEO das Apostas (Vitor): dano com fichas, marcas e Moedas de Capital.
## Passiva "A Casa Sempre Ganha": começa a fase com 3 moedas (máximo 12). A cada 3 ataques básicos que acertam, +1.
## Monstro derrotado logo depois de apanhar dele dá nada, 1, 2 ou 3 moedas (a sorte ajuda).
## Todo ganho tem 20% de chance de vir com +1. Toda habilidade custa moedas (tabela em ceo_dados.gd).

const D := preload("res://scripts/kits/ceo_dados.gd")
const EX := preload("res://scripts/kits/expansao.gd")
const ASSIST_TIME := 2.5 # monstro que morre até 2,5 s depois do seu golpe conta como seu
const BONUS_CHANCE := 0.2
const GOLD := Color(1, 0.82, 0.2)

var moedas := D.MOEDAS_INICIO
var _basicos := 0 # ataques básicos que acertaram (a cada 3, +1 moeda)
var _ultimo_basico := -1
var _recent := {} # monstro → tempo desde o seu último golpe
var _marcas := {} # monstro → tempo restante da marca do CEO
var _aposta := {} # Aposta Alta aberta: monstro → tempo pra fechar
var _premiada := {} # Ficha Premiada: monstro → tempo pra ficha voltar
var _contrato := {} # Contrato de Dívida: monstro → tempo
var fichas := 0 # Lucro em Cascata: +1 no próximo ataque básico por ficha
var _fichas_t := 0.0
var _seguro_t := 0.0 # Seguro da Casa ativo
var _seguro_escudo := 0.0
var _seguro_bonus_t := 0.0 # próxima ficha dá +2
var _casa := {} # A Casa Sempre Lucra: {pos, t, fichas: {monstro: n}, cd: {monstro: s}}

func technique_name() -> String:
	return "Aposta Alta"

func special_name() -> String:
	return "A Casa Sempre Lucra"

# ---------- Moedas ----------

## Ganha moedas (20% de chance de +1; o que passar de 12 se perde).
func ganhar(n: int, motivo := "") -> int:
	if n <= 0:
		return 0
	if randf() < BONUS_CHANCE:
		n += 1
	var antes := moedas
	moedas = mini(D.MAX_MOEDAS, moedas + n)
	var got := moedas - antes
	if got > 0 and is_instance_valid(p.world):
		p.world.fx_text(p.position + Vector3.UP * 0.6, "+%d moeda%s%s" % [got, "" if got == 1 else "s", motivo], GOLD)
	return got

func pode_pagar(id: String) -> bool:
	return moedas >= D.custo(id)

func custo_de(id: String) -> int:
	return D.custo(id)

## Roda uma habilidade do CEO: confere e gasta as moedas. Devolve true se usou.
func use_ceo(id: String) -> bool:
	var c := D.custo(id)
	if moedas < c:
		fail("Precisa de %d moedas (você tem %d)" % [c, moedas])
		return false
	var ok := false
	match id:
		"c_ceo_01": ok = _aposta_alta()
		"c_ceo_02": ok = _cascata()
		"c_ceo_03": ok = _cotacao()
		"c_ceo_04": ok = _ficha_premiada()
		"c_ceo_05": ok = _margem()
		"c_ceo_06": ok = _casa_lucra()
		"c_ceo_07": ok = _seguro()
		"c_ceo_08": ok = _caixa_forte()
		"c_ceo_09": ok = _hedge()
		"c_ceo_10": ok = _mesa()
		"c_ceo_11": ok = _contrato_divida()
		"c_ceo_12": ok = _leilao()
		"c_ceo_13": ok = _saldo()
	if ok:
		moedas -= c
	return ok

# ---------- Passiva ----------

## Marretada de cima pra baixo (um alvo); o 3º bate no chão: dano em círculo de 2 m.
const MARRETA_CHAO_RAIO := 2.0
const MARRETA_CHAO_DANO := 1.3
const MARRETA_CHAO_ATRASO := 0.22 # o dano sai quando a marreta bate no chão
func custom_attack(damage: float, flags: Dictionary) -> bool:
	if golpe_seq < 3:
		soco(damage, 4.0, flags)
		return true
	var centro: Vector3 = p.position + p.aim_dir * 1.1
	centro.y = p.world.ground_y(centro)
	p._attack_cd *= 1.4 # a marretada no chão é mais pesada (deixa a animação terminar)
	later(MARRETA_CHAO_ATRASO, func():
		hit_area(centro, MARRETA_CHAO_RAIO, damage * MARRETA_CHAO_DANO, 7.0, flags)
		fx("ceo_marreta_tremor", centro, MARRETA_CHAO_RAIO, Color(1.0, 0.82, 0.2, 0.9), 0.45)
		fx("ceo_marreta_impacto", centro, 0.9, Color(0.9, 0.75, 0.5, 0.9), 0.3)
		p.world.shake(0.15, p.position))
	return true

func hit_flags() -> Dictionary:
	return {"ceo_basico": true}

func flat_bonus() -> float:
	return float(fichas)

func on_hit(enemy: Node, damage: float, flags: Dictionary) -> void:
	if damage <= 0.0 or not is_instance_valid(enemy):
		return
	_recent[enemy] = 0.0
	if flags.get("ceo_basico", false) and p.attack_tick != _ultimo_basico:
		_ultimo_basico = p.attack_tick
		fichas = 0 # as fichas do Lucro em Cascata entram neste golpe
		_basicos += 1
		if _basicos >= 3:
			_basicos = 0
			ganhar(1)
	# Aposta Alta: o 2º golpe no mesmo monstro fecha a aposta
	if _aposta.has(enemy) and not flags.get("ceo_aposta", false):
		_aposta.erase(enemy)
		fx("ceo_aposta_fecha", enemy.position, 1.4, GOLD, 0.4)
		p.world.fx_text(enemy.position + Vector3.UP, "APOSTA FECHADA!", GOLD)
		EX._hit(self, enemy, 4.0, 1.0, {"ceo_aposta": true})
	# Contrato de Dívida: cobra +3 e tira a marca
	if _contrato.has(enemy) and not flags.get("ceo_contrato", false):
		_contrato.erase(enemy)
		_marcas.erase(enemy)
		p.world.fx_text(enemy.position + Vector3.UP, "DÍVIDA COBRADA", GOLD)
		EX._hit(self, enemy, 3.0, 1.0, {"ceo_contrato": true})
	# A Casa Sempre Lucra: golpe num marcado na mesa vale ficha (até 5, 0,5 s por alvo)
	if not _casa.is_empty() and _marcas.has(enemy):
		var cds: Dictionary = _casa["cd"]
		var fs: Dictionary = _casa["fichas"]
		if float(cds.get(enemy, 0.0)) <= 0.0 and int(fs.get(enemy, 0)) < 5:
			fs[enemy] = int(fs.get(enemy, 0)) + 1
			cds[enemy] = 0.5

func tick(delta: float) -> void:
	super.tick(delta)
	# monstro que morreu logo depois de apanhar: rola as moedas
	for e in _recent.keys():
		if not is_instance_valid(e) or not e.is_alive():
			_recent.erase(e)
			ganhar(D.drop_roll(float(p.sorte), randf()))
			continue
		_recent[e] += delta
		if _recent[e] > ASSIST_TIME:
			_recent.erase(e)
	for e in _premiada.keys():
		if not is_instance_valid(e) or not e.is_alive():
			_premiada.erase(e)
			_premiada_volta()
			continue
		_premiada[e] -= delta
		if _premiada[e] <= 0:
			_premiada.erase(e)
	for dict in [_marcas, _aposta, _contrato]:
		for e in dict.keys():
			dict[e] -= delta
			if not is_instance_valid(e) or not e.is_alive() or dict[e] <= 0:
				dict.erase(e)
	if fichas > 0:
		_fichas_t -= delta
		if _fichas_t <= 0:
			fichas = 0
	if _seguro_t > 0:
		_seguro_t -= delta
		if p.escudo < _seguro_escudo - 0.01:
			_seguro_t = 0.0
			_seguro_bonus_t = 3.0
			p.toast("O seguro pagou! A próxima ficha dá +2.")
	_seguro_bonus_t = max(0.0, _seguro_bonus_t - delta)
	if not _casa.is_empty():
		_casa["t"] -= delta
		for e in _casa["cd"].keys():
			_casa["cd"][e] -= delta
		if _casa["t"] <= 0:
			_casa_fim()

func on_down() -> void:
	_recent.clear()
	_aposta.clear()
	fichas = 0

func hud_meter() -> Dictionary:
	return {"valor": moedas, "max": D.MAX_MOEDAS, "cor": Color(1, 0.82, 0.2), "partes": D.MAX_MOEDAS,
		"texto": "MOEDAS %d/%d" % [moedas, D.MAX_MOEDAS]}

func hud_status() -> String:
	var s := "$ Moedas %d/%d" % [moedas, D.MAX_MOEDAS]
	if fichas > 0:
		s += " · %d ficha%s (+%d no básico)" % [fichas, "" if fichas == 1 else "s", fichas]
	if _seguro_bonus_t > 0:
		s += " · Seguro pago (+2)"
	if not _casa.is_empty():
		s += " · A Casa: %d s" % ceili(_casa["t"])
	return s

# ---------- Peças ----------

## +2 do Seguro da Casa (uma vez) nas habilidades de ficha.
func _bonus_ficha() -> float:
	if _seguro_bonus_t > 0:
		_seguro_bonus_t = 0.0
		return 2.0
	return 0.0

func _marcar(e: Node, t: float) -> void:
	_marcas[e] = max(float(_marcas.get(e, 0.0)), t)
	fx("ceo_marca", e.position, 0.9, GOLD, 0.5)

func _lancar(to: Vector3, tempo: float) -> void:
	Net.call_all(p.world, "lob_fx", [p.position + Vector3.UP, to, tempo, "ficha", GOLD])

func _alvo(reach: float) -> Node:
	var t: Node = EX._target(self, reach)
	if t == null:
		fail("Nenhum monstro no alcance")
	return t

func _premiada_volta() -> void:
	# tira 2 s da habilidade (fora a própria e A Casa) com mais recarga
	var best := ""
	for id in slot_cd:
		if id in ["c_ceo_04", "c_ceo_06"]:
			continue
		if float(slot_cd[id]) > 0.0 and (best == "" or float(slot_cd[id]) > float(slot_cd[best])):
			best = id
	p.world.fx_text(p.position + Vector3.UP, "A ficha voltou!", GOLD)
	if best != "":
		slot_cd[best] = max(0.0, float(slot_cd[best]) - 2.0)

# ---------- Dano ----------

func _aposta_alta() -> bool:
	var t := _alvo(9.0)
	if t == null:
		return false
	var dmg := 7.0 + _bonus_ficha()
	_lancar(t.position, 0.2)
	EX._later_on(p, t, 0.2, func(e):
		_aposta[e] = 3.0
		_marcar(e, 3.0)
		fx("ceo_ficha", e.position, 1.0, GOLD, 0.35)
		EX._hit(self, e, dmg, 2.0, {"ceo_aposta": true}))
	return true

func _cascata() -> bool:
	var spot := aim_spot(6.0)
	var st := {"n": 0}
	fx("ceo_cascata", spot, 2.5, GOLD, 0.3)
	hit_area(spot, 2.5, 3.0, 1.0)
	st["n"] = 1
	EX._repeat(p, 0.45, 2, func():
		st["n"] += 1
		fx("ceo_cascata", spot, 2.5, GOLD, 0.3)
		var n := hit_area(spot, 2.5, 3.0, 1.0)
		if st["n"] == 3 and n > 0:
			fichas = mini(3, fichas + 1)
			_fichas_t = 8.0
			p.world.fx_text(p.position + Vector3.UP, "+1 ficha (%d/3)" % fichas, GOLD)
		return false)
	return true

func _cotacao() -> bool:
	var dir: Vector3 = p.aim_dir
	var end: Vector3 = p.world.ray_end(p.position, dir, 8.0)
	var length: float = Vector3(end.x - p.position.x, 0, end.z - p.position.z).length()
	var bonus := _bonus_ficha()
	_lancar(Vector3(end.x, 0, end.z), 0.2)
	fx("ceo_cotacao", p.position + dir * length * 0.5, length * 0.5, Color(0.4, 1, 0.5), 0.3)
	for e in kit_line(p.position, dir, length, 0.8):
		var extra := 2.0 if _marcas.has(e) else 0.0
		EX._hit(self, e, 6.0 + extra + bonus, 2.0)
	return true

## Monstros numa faixa reta (sem bater; quem chama decide o dano).
func kit_line(from: Vector3, dir: Vector3, length: float, width: float) -> Array:
	var out := []
	dir.y = 0
	dir = dir.normalized()
	for e in enemies_near(from + dir * length * 0.5, length * 0.5 + width):
		var to: Vector3 = e.position - from
		to.y = 0
		var along := to.dot(dir)
		if along >= -0.5 and along <= length and (to - dir * along).length() <= width + e.radius:
			out.append(e)
	return out

func _ficha_premiada() -> bool:
	var t := _alvo(7.0)
	if t == null:
		return false
	var dmg := 6.5 + _bonus_ficha()
	_lancar(t.position, 0.2)
	EX._later_on(p, t, 0.2, func(e):
		_premiada[e] = 4.0
		fx("ceo_ficha", e.position, 1.0, GOLD, 0.35)
		EX._hit(self, e, dmg, 2.0))
	return true

func _margem() -> bool:
	fx("ceo_maleta", p.position + p.aim_dir * 1.2, 2.0, GOLD, 0.3)
	var hit: Array = EX._cone(self, 2.0, 0.3, 5.0, 4.0)
	if hit.size() >= 2:
		p.hab_next({"dmg": 1.5, "fx": "ceo_lucro", "cor": GOLD}, 5.0)
		p.toast("Margem de Lucro: próximo ataque +1,5")
	return true

func _casa_lucra() -> bool:
	if not _casa.is_empty():
		_casa_fim()
	var spot := aim_spot(7.0)
	_casa = {"pos": spot, "t": 8.0, "fichas": {}, "cd": {}}
	zone("vip", spot, 4.0, 8.0)
	fx("ceo_casa", spot, 4.0, GOLD, 0.8)
	p.add_shield(8.0, 6.0)
	p.toast("A CASA SEMPRE LUCRA!")
	# a cada 0,5 s: quem está na mesa fica lento e marcado
	var casa := _casa
	EX._repeat(p, 0.5, 16, func():
		if _casa != casa:
			return true
		for e in enemies_near(casa["pos"], 4.0):
			_marcar(e, 1.0)
			EX._hit(self, e, 0.0, 0.0, {"lento": 0.8})
		return false)
	return true

func _casa_fim() -> void:
	var fs: Dictionary = _casa.get("fichas", {})
	var pos: Vector3 = _casa.get("pos", p.position)
	_casa = {}
	for e in fs:
		if is_instance_valid(e) and e.is_alive():
			var dmg := 2.0 + 1.5 * int(fs[e])
			fx("ceo_casa_explode", e.position, 1.2, GOLD, 0.45)
			EX._hit(self, e, dmg, 2.0)
	for e in enemies_near(pos, 4.0):
		if not fs.has(e) and _marcas.has(e):
			fx("ceo_casa_explode", e.position, 1.0, GOLD, 0.4)
			EX._hit(self, e, 2.0, 1.0)

# ---------- Defesa ----------

func _seguro() -> bool:
	p.add_shield(10.0, 4.0)
	_seguro_escudo = p.escudo
	_seguro_t = 4.0
	fx("ceo_seguro", p.position, 1.3, GOLD, 0.6)
	return true

func _caixa_forte() -> bool:
	fx("ceo_caixa_forte", p.position + p.aim_dir * 0.8, 1.2, Color(0.35, 0.8, 0.45), 1.2)
	p.hab_resist(1.2)
	p.hab_damage_fn(1.2, func(amount: float, from_pos: Vector3, _raw: float) -> float:
		var to: Vector3 = from_pos - p.position
		to.y = 0
		var front: bool = to.length() < 0.05 or p.aim_dir.dot(to.normalized()) > 0.2
		return amount * (0.4 if front else 1.0))
	EX._later(p, 1.2, func():
		fx("ceo_onda", p.position, 1.5, Color(0.35, 0.8, 0.45), 0.35)
		hit_area(p.position, 1.5, 3.0, 4.0))
	return true

func _hedge() -> bool:
	var dir: Vector3 = p.aim_dir
	var dist: float = Vector3(p.world.ray_end(p.position, dir, 3.0) - p.position).length()
	p.hab_dash(dir, 15.0, clampf(dist / 15.0, 0.02, 0.2))
	p.hab_damage_fn(2.0, func(amount: float, _from: Vector3, _raw: float) -> float:
		return amount * 0.75)
	fx("ceo_hedge", p.position, 1.0, Color(0.5, 1, 0.6), 0.4)
	return true

# ---------- Controle ----------

func _mesa() -> bool:
	var spot := aim_spot(6.0)
	fx("ceo_mesa", spot, 3.0, Color(0.35, 0.9, 0.45), 0.5)
	EX._zone(self, "hab_verde", spot, 3.0, 5.0, 0.5, func(inside: Array):
		for e in inside:
			EX._hit(self, e, 0.0, 0.0, {"lento": 0.8}))
	return true

func _contrato_divida() -> bool:
	var t := _alvo(8.0)
	if t == null:
		return false
	_contrato[t] = 4.0
	_marcar(t, 4.0)
	p.world.fx_text(t.position + Vector3.UP, "CONTRATO ASSINADO", GOLD)
	EX._hit(self, t, 0.0, 0.0, {"vulneravel": 4.0, "ceo_contrato": true})
	return true

func _leilao() -> bool:
	fx("ceo_leilao", p.position, 4.0, Color(0.95, 0.65, 0.2), 0.6)
	Net.call_host(p.world, "request_taunt", [p.position, 4.0, 1.5, false, false])
	for e in enemies_near(p.position, 4.0):
		_marcar(e, 2.0)
	return true

func _saldo() -> bool:
	var spot := aim_spot(7.0)
	_lancar(spot, 0.3)
	var ja := {}
	EX._later(p, 0.3, func():
		EX._zone(self, "gelo", spot, 2.5, 3.5, 0.25, func(inside: Array):
			for e in inside:
				if not ja.has(e):
					ja[e] = true
					EX._hit(self, e, 0.0, 0.0, {"lento": 2.0})))
	return true
