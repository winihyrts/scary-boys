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
	for e in enemies_near(p.position, p.ATTACK_RANGE + 0.5):
		_recent[e] = 0.0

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

func hud_status() -> String:
	return "● AO VIVO · %d seguidor%s (+%d%% dano)" % [seguidores, "" if seguidores == 1 else "es", int(round(seguidores * DANO_POR_SEGUIDOR * 100))]
