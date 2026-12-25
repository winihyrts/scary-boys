extends "res://scripts/kits/kit.gd"
## Mister do Sexo: especialista em tudo, vende curso de tudo. Junta seguidores na live,
## põe placa de Aula Grátis pra atrair os monstros e ergue todo mundo com o Arrasta Pra Cima.

const MAX_SEGUIDORES := 10
const DANO_POR_SEGUIDOR := 0.03
const ASSIST_TIME := 2.5 # monstro que morre até 2,5 s depois do seu golpe conta como seu

const AULA_COOLDOWN := 12.0
const AULA_RANGE := 6.0
const AULA_TEMPO := 5.0
const AULA_DANO := 6.0

const ARRASTA_COOLDOWN := 25.0
const ARRASTA_RAIO := 6.0
const ARRASTA_DANO := 8.0
const ARRASTA_LEVITAR := 1.4
const ESCUDO_POR_SEGUIDOR := 2.0
const ESCUDO_MIN := 3.0
const ESCUDO_TEMPO := 8.0

# Ataque básico: não bate mais na mão. Fala no alto-falante e solta ondas sonoras em cone.
# 1º e 2º: cone curto. 3º: grito maior, cone mais longo e largo, empurra e atordoa um pouco.
const CONE_ALCANCE := 5.5
const CONE_ABERTURA := 0.5 # meia abertura (rad) ≈ 57° de cone
const CONE_DANO := 0.75 # pega vários de uma vez: cada um leva um pouco menos que um soco
const GRITO_ALCANCE := 8.5
const GRITO_ABERTURA := 0.65
const GRITO_DANO := 1.5
const COMBO_JANELA := 1.3 # s entre golpes pra continuar a sequência

var combo := 0
var _desde_golpe := 99.0
var seguidores := 0
var _recent := {} # monstro → tempo desde o último golpe

func technique_name() -> String:
	return "Aula Grátis"

func special_name() -> String:
	return "Arrasta Pra Cima"

func damage_mult() -> float:
	return 1.0 + seguidores * DANO_POR_SEGUIDOR

func tick(delta: float) -> void:
	super.tick(delta)
	_desde_golpe += delta
	# Autoridade no Assunto: quem morre logo depois de apanhar dele vira seguidor
	for e in _recent.keys():
		if not is_instance_valid(e) or not e.is_alive():
			_recent.erase(e)
			if seguidores < MAX_SEGUIDORES:
				seguidores += 1
				p.world.fx_text(p.position + Vector3.UP * 0.5, "+1 seguidor", Color(0.95, 0.78, 0.2))
			continue
		_recent[e] += delta
		if _recent[e] > ASSIST_TIME:
			_recent.erase(e)

func on_attack() -> void:
	pass # quem leva a onda vira "golpe recente" no próprio custom_attack

func attack_cooldown_mult() -> float:
	return 1.15

## Alto-falante: onda sonora em cone na direção da mira (o 3º da sequência é o grito).
func custom_attack(damage: float, flags: Dictionary) -> bool:
	combo = golpe_seq # mesma sequência de 3 que o resto do jogo (golpe_n)
	_desde_golpe = 0.0
	var forte := combo == 3
	var alcance := GRITO_ALCANCE if forte else CONE_ALCANCE
	var abertura := GRITO_ABERTURA if forte else CONE_ABERTURA
	var dmg := damage * (GRITO_DANO if forte else CONE_DANO)
	var dir: Vector3 = p.aim_dir
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var boca: Vector3 = p.position + Vector3(0, 1.45, 0) + dir * 0.45
	var fl := flags.duplicate()
	if forte:
		fl["atordoar"] = maxf(float(fl.get("atordoar", 0.0)), 0.5)
	for e in cone_hits(p.position, dir, alcance, abertura):
		var to: Vector3 = e.position - p.position
		to.y = 0
		p.hit_enemy(e, dmg, to.normalized() if to.length() > 0.01 else dir, 9.0 if forte else 3.5, fl)
		_recent[e] = 0.0
	Net.call_all(p.world, "som_cone", [boca, dir, alcance, abertura, Color(0.95, 0.78, 0.2), forte, combo])
	if forte:
		p._attack_cd *= 1.7 # respira depois do grito
		p.world.shake(0.12, p.position)
	return true

## Monstros dentro do cone (e sem parede no meio).
func cone_hits(origem: Vector3, dir: Vector3, alcance: float, abertura: float) -> Array:
	var out := []
	var cos_lim := cos(abertura)
	for e in enemies_near(origem, alcance):
		var to: Vector3 = e.position - origem
		to.y = 0
		var d := to.length()
		if d > 0.6 and dir.dot(to / d) < cos_lim:
			continue
		if not p.world.has_line_of_sight(origem, e.position):
			continue
		out.append(e)
	return out

# ---------- Aula Grátis ----------

func use_technique() -> void:
	if cooling(tech_cd, "Aula Grátis"):
		return
	tech_cd = AULA_COOLDOWN
	var spot := aim_spot(AULA_RANGE)
	announce_technique()
	fx("mister_placa", spot, 1.5, Color(0.95, 0.78, 0.2, 0.8), 0.4)
	summon("placa", spot, AULA_TEMPO, AULA_DANO + seguidores)
	for e in enemies_near(spot, 4.0):
		_recent[e] = 0.0

# ---------- Arrasta Pra Cima ----------

func use_special() -> void:
	if cooling(special_cd, "Arrasta Pra Cima"):
		return
	special_cd = ARRASTA_COOLDOWN
	announce_special()
	fx("mister_arrasta", p.position, ARRASTA_RAIO, Color(0.95, 0.78, 0.2, 0.8), 0.7)
	for e in enemies_near(p.position, ARRASTA_RAIO):
		_recent[e] = 0.0
	hit_area(p.position, ARRASTA_RAIO, (ARRASTA_DANO + seguidores) * damage_mult(), 0.0, {"levitar": ARRASTA_LEVITAR})
	var shield: float = max(ESCUDO_MIN, seguidores * ESCUDO_POR_SEGUIDOR)
	p.add_shield(shield, ESCUDO_TEMPO)
	if seguidores > 0:
		p.toast("ARRASTA PRA CIMA! %d seguidores viraram %d de escudo." % [seguidores, int(shield)])
	seguidores = 0

func on_down() -> void:
	seguidores = seguidores / 2 # cair na live pega mal
	_recent.clear()

func hud_meter() -> Dictionary:
	return {"valor": seguidores, "max": MAX_SEGUIDORES, "cor": Color(1, 0.8, 0.25), "partes": MAX_SEGUIDORES,
		"texto": "SEGUIDORES %d/%d" % [seguidores, MAX_SEGUIDORES]}

func hud_status() -> String:
	return "● AO VIVO · %d seguidor%s (+%d%% dano)" % [seguidores, "" if seguidores == 1 else "es", int(round(seguidores * DANO_POR_SEGUIDOR * 100))]
