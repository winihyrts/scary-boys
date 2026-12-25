extends "res://scripts/kits/kit.gd"
## Eclipse: anda pelas sombras. Bate pelas costas, salta de sombra em sombra e apaga a luz da sala.

const BACKSTAB_MULT := 1.6 # golpe pelas costas
const ATTACK_SPEED := 0.85 # lâmina de sombra é rápida
const BASE_MULT := 0.9

const PASSO_COOLDOWN := 6.0
const PASSO_COOLDOWN_NOITE := 1.5 # dentro do Apagão
const PASSO_RANGE := 8.0
const PASSO_DANO_CHEGADA := 6.0
const PASSO_CHEGADA_RAIO := 1.8
const SOMBRA_DELAY := 0.5 # a sombra deixada pra trás explode
const SOMBRA_RAIO := 2.4
const SOMBRA_DANO := 7.0
const LUA_TIME := 2.0 # depois do salto, o próximo golpe conta como pelas costas

const APAGAO_COOLDOWN := 28.0
const APAGAO_TIME := 8.0
const APAGAO_RAIO := 7.0

var _shadows: Array = [] # [posição, tempo]
var _moon_time := 0.0

func technique_name() -> String:
	return "Passo Sombrio"

func special_name() -> String:
	return "Apagão"

func speed_mult() -> float:
	return 1.1

func attack_cooldown_mult() -> float:
	return ATTACK_SPEED

func tick(delta: float) -> void:
	super.tick(delta)
	_moon_time = max(0.0, _moon_time - delta)
	for s in _shadows.duplicate():
		s[1] -= delta
		if s[1] <= 0:
			_shadows.erase(s)
			fx("eclipse_sombra_explode", s[0], SOMBRA_RAIO, Color(0.5, 0.25, 0.9, 0.8), 0.4)
			hit_area(s[0], SOMBRA_RAIO, SOMBRA_DANO * damage_mult(), 5.0, {"atordoar": 0.5})

func _in_night() -> bool:
	return p.world.in_zone("apagao", p.position)

# ---------- Olhos da Noite ----------

## Golpe nas costas (o monstro olhando pro outro lado), logo depois do salto, ou no escuro: +60%.
func _backstab(e: Node3D) -> bool:
	if _moon_time > 0 or _in_night():
		return true
	var forward: Vector3 = -e.global_transform.basis.z
	var to_me: Vector3 = p.position - e.position
	to_me.y = 0
	return to_me.length() > 0.05 and forward.dot(to_me.normalized()) < -0.2

## Ataque básico: corte de sombra (confere as costas de cada monstro).
func custom_attack(damage: float, flags: Dictionary) -> bool:
	var reach: float = p.ATTACK_RANGE
	var any_back := false
	for e in enemies_near(p.position, reach):
		var to: Vector3 = e.position - p.position
		to.y = 0
		var dist := to.length()
		if dist > 0.3 and p.aim_dir.dot(to / dist) < p.ATTACK_ARC:
			continue
		if not p.world.has_line_of_sight(p.position, e.position): # a espada não corta através da parede
			continue
		var back := _backstab(e)
		any_back = any_back or back
		p.hit_enemy(e, damage * (BACKSTAB_MULT if back else 1.0), to.normalized() if dist > 0.01 else p.aim_dir, 3.0, flags)
	if any_back:
		fx("eclipse_costas", p.position + p.aim_dir * 1.2, 1.0, Color(0.7, 0.5, 1.0, 0.9), 0.25)
		_moon_time = 0.0
	return true

func damage_mult() -> float:
	return BASE_MULT

# ---------- Passo Sombrio ----------

func use_technique() -> void:
	if cooling(tech_cd, "Passo Sombrio"):
		return
	var dest := aim_spot(PASSO_RANGE)
	if dest.distance_to(p.position) < 1.5:
		fail("Mire num lugar mais longe pra saltar.")
		return
	tech_cd = PASSO_COOLDOWN_NOITE if _in_night() else PASSO_COOLDOWN
	var origin: Vector3 = p.position
	announce_technique()
	fx("eclipse_passo", origin, 1.2, Color(0.4, 0.2, 0.8, 0.9), 0.4)
	_shadows.append([origin, SOMBRA_DELAY])
	p.position = dest
	p._invuln = max(p._invuln, 0.3)
	fx("eclipse_passo", dest, 1.2, Color(0.4, 0.2, 0.8, 0.9), 0.4)
	hit_area(dest, PASSO_CHEGADA_RAIO, PASSO_DANO_CHEGADA * damage_mult(), 2.0)
	_moon_time = LUA_TIME

# ---------- Apagão ----------

func use_special() -> void:
	if cooling(special_cd, "Apagão"):
		return
	special_cd = APAGAO_COOLDOWN
	announce_special()
	zone("apagao", p.position, APAGAO_RAIO, APAGAO_TIME)
	fx("eclipse_apagao", p.position, APAGAO_RAIO, Color(0.3, 0.1, 0.6, 0.8), 0.6)
	p.toast("APAGÃO! No escuro os monstros não te acham e todo mundo bate +20%.")

func on_down() -> void:
	_shadows.clear()
	_moon_time = 0.0

func hud_meter() -> Dictionary:
	if _moon_time > 0:
		return {"valor": _moon_time, "max": LUA_TIME, "cor": Color(0.7, 0.5, 1), "texto": "LUA ACESA"}
	return {}

func hud_status() -> String:
	if _in_night():
		return "Na noite: tudo é pelas costas · Passo Sombrio quase sem recarga"
	if _moon_time > 0:
		return "Lua acesa: próximo golpe conta como pelas costas (+60%)"
	return "Olhos da Noite: golpes pelas costas dão +60%"
