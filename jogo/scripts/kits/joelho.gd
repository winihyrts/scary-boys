extends "res://scripts/kits/kit.gd"
## Joelho de Titânio: joelheira mecânica com mola. Esquiva carrega a mola, o arranque atropela
## e a Joelhada Orbital cai do céu.

const DEFESA := 0.9 # titânio: 10% menos dano
const MOLA_TIME := 3.0
const MOLA_MULT := 2.0 # joelhada voadora (golpe com a mola)
const MOLA_LUNGE := 0.16 # avança um pouco no golpe com mola
const MOLA_LUNGE_SPEED := 16.0

const ARRANQUE_COOLDOWN := 6.0
const ARRANQUE_TIME := 0.3
const ARRANQUE_SPEED := 20.0 # ~6 m
const ARRANQUE_SPEED_MOLA := 27.0 # ~8 m
const ARRANQUE_DANO := 8.0
const ARRANQUE_DANO_MOLA := 13.0

const ORBITAL_COOLDOWN := 22.0
const ORBITAL_RANGE := 10.0
const ORBITAL_UP := 0.55 # subida
const ORBITAL_DOWN := 0.3 # descida
const ORBITAL_HEIGHT := 7.0
const ORBITAL_CENTRO := 1.8
const ORBITAL_DANO_CENTRO := 25.0
const ORBITAL_BORDA := 4.5
const ORBITAL_DANO_BORDA := 10.0

var _spring := 0.0
var _dash_time := 0.0
var _dash_dir := Vector3.ZERO
var _dash_speed := 0.0
var _dash_dmg := 0.0
var _dash_hits := {}
var _orbital_t := -1.0
var _orbital_from := Vector3.ZERO
var _orbital_to := Vector3.ZERO
var _was_rolling := false

func technique_name() -> String:
	return "Arranque"

func special_name() -> String:
	return "Joelhada Orbital"

func damage_taken_mult() -> float:
	return 0.0 if _orbital_t >= 0 else DEFESA

func speed_mult() -> float:
	return 0.0 if _orbital_t >= 0 else 0.95 # tanque: anda um pouco mais devagar

func tick(delta: float) -> void:
	super.tick(delta)
	# Mola Mecânica: rolar carrega a mola
	if p.rolling and not _was_rolling:
		if _spring <= 0:
			fx("joelho_mola", p.position, 0.8, Color(0.95, 0.8, 0.15, 0.9), 0.3)
		_spring = MOLA_TIME
	_was_rolling = p.rolling
	if not p.rolling:
		_spring = max(0.0, _spring - delta)
	_tick_dash(delta)
	if _orbital_t >= 0:
		_tick_orbital(delta)

# ---------- Mola Mecânica ----------

## Socos lentos e pesados: direita (4) e esquerda (5), um alvo só.
const SOCO_DIREITA := 4.0
const SOCO_ESQUERDA := 5.0
func custom_attack(damage: float, flags: Dictionary) -> bool:
	var base := SOCO_ESQUERDA if golpe_seq == 2 else SOCO_DIREITA
	var e := soco(damage * base / p.BASE_DAMAGE, 5.0 if golpe_seq == 2 else 4.0, flags)
	if e:
		var alvo: WeakRef = weakref(e) # o monstro pode morrer antes do efeito
		later(0.12, func():
			var e2 = alvo.get_ref()
			if is_instance_valid(e2):
				fx("joelho_soco_impacto", e2.position + Vector3.UP * 0.8, 0.8, Color(0.95, 0.8, 0.15, 0.85), 0.25))
	return true

func attack_cooldown_mult() -> float:
	return 1.6 # devagar

func damage_mult() -> float:
	return MOLA_MULT if _spring > 0 else 1.0

func hit_flags() -> Dictionary:
	return {"atordoar": 0.5} if _spring > 0 else {}

func on_attack() -> void:
	if _spring > 0:
		_spring = 0
		fx("joelho_voadora", p.position + p.aim_dir, 1.2, Color(0.95, 0.8, 0.15, 0.9), 0.3)
		_start_dash(p.aim_dir, MOLA_LUNGE, MOLA_LUNGE_SPEED, 0.0)

# ---------- Arranque ----------

func use_technique() -> void:
	if _orbital_t >= 0 or _dash_time > 0 or cooling(tech_cd, "Arranque"):
		return
	tech_cd = ARRANQUE_COOLDOWN
	var sprung := _spring > 0
	_spring = 0
	announce_technique()
	fx("joelho_arranque", p.position, 1.4, Color(0.95, 0.8, 0.15, 0.8), 0.3)
	_start_dash(p.aim_dir, ARRANQUE_TIME, ARRANQUE_SPEED_MOLA if sprung else ARRANQUE_SPEED,
		ARRANQUE_DANO_MOLA if sprung else ARRANQUE_DANO)
	if sprung:
		p.toast("Arranque com mola!")

func _start_dash(dir: Vector3, time: float, speed: float, dmg: float) -> void:
	_dash_dir = dir
	_dash_time = time
	_dash_speed = speed
	_dash_dmg = dmg
	_dash_hits.clear()

func _tick_dash(delta: float) -> void:
	if _dash_time <= 0:
		return
	_dash_time -= delta
	p.dash_velocity = _dash_dir * _dash_speed
	if _dash_dmg > 0:
		for e in enemies_near(p.position + _dash_dir * 0.4, 1.1):
			if _dash_hits.has(e.name):
				continue
			_dash_hits[e.name] = true
			p.hit_enemy(e, _dash_dmg, _dash_dir, 10.0, {"atordoar": 0.35})
	if _dash_time <= 0 or p.is_on_wall():
		_dash_time = 0
		p.dash_velocity = Vector3.ZERO

# ---------- Joelhada Orbital ----------

func use_special() -> void:
	if _orbital_t >= 0 or cooling(special_cd, "Joelhada Orbital"):
		return
	special_cd = ORBITAL_COOLDOWN
	_orbital_from = p.position
	_orbital_to = aim_spot(ORBITAL_RANGE)
	_orbital_t = 0.0
	announce_special()
	fx("joelho_alvo", _orbital_to, ORBITAL_BORDA, Color(1, 0.75, 0.1, 0.5), ORBITAL_UP + ORBITAL_DOWN)

func _tick_orbital(delta: float) -> void:
	_orbital_t += delta
	var t := _orbital_t
	if t < ORBITAL_UP:
		p.air_height = ORBITAL_HEIGHT * ease(t / ORBITAL_UP, 0.4)
	else:
		var k: float = clampf((t - ORBITAL_UP) / ORBITAL_DOWN, 0.0, 1.0)
		p.air_height = ORBITAL_HEIGHT * (1.0 - k * k)
		p.position = _orbital_from.lerp(_orbital_to, k)
		if k >= 1.0:
			_land()

func _land() -> void:
	_orbital_t = -1.0
	p.air_height = 0.0
	p.position = _orbital_to
	p._invuln = max(p._invuln, 0.4)
	fx("joelho_cratera", _orbital_to, ORBITAL_BORDA, Color(1, 0.7, 0.2, 0.85), 0.6)
	Net.call_all(p.world, "shake", [0.6, _orbital_to])
	var center := enemies_near(_orbital_to, ORBITAL_CENTRO)
	for e in enemies_near(_orbital_to, ORBITAL_BORDA):
		if not p.world.has_line_of_sight(_orbital_to, e.position):
			continue
		var away: Vector3 = e.position - _orbital_to
		away.y = 0
		var dir: Vector3 = away.normalized() if away.length() > 0.01 else p.aim_dir
		if e in center:
			p.hit_enemy(e, ORBITAL_DANO_CENTRO, dir, 6.0, {"atordoar": 1.2})
		else:
			p.hit_enemy(e, ORBITAL_DANO_BORDA, dir, 9.0, {"atordoar": 0.6})

func on_down() -> void:
	_spring = 0
	_dash_time = 0
	_orbital_t = -1.0
	p.air_height = 0.0
	p.dash_velocity = Vector3.ZERO

func hud_meter() -> Dictionary:
	if _spring > 0:
		return {"valor": _spring, "max": MOLA_TIME, "cor": Color(0.4, 0.85, 1), "texto": "MOLA CARREGADA %d s" % ceil(_spring)}
	return {"valor": 0, "max": MOLA_TIME, "cor": Color(0.4, 0.85, 1), "texto": "MOLA VAZIA · role para carregar"}

func hud_status() -> String:
	if _orbital_t >= 0:
		return "JOELHADA ORBITAL!"
	if _spring > 0:
		return "Mola carregada! Próximo golpe ou Arranque é turbinado (%d s)" % ceil(_spring)
	return "Mola Mecânica: role para carregar · -10% de dano recebido"
