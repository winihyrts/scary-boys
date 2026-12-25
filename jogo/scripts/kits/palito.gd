extends "res://scripts/kits/kit.gd"
## Palito Fantasma: some de perfil e abre as garras quando apanha.

const CLAWS_TIME := 6.0
const CLAWS_BONUS := 3.0

const DE_PERFIL_COOLDOWN := 14.0
const DE_PERFIL_TIME := 5.0

const MANICURE_COOLDOWN := 26.0
const MANICURE_RANGE := 6.0
const MANICURE_CUTS := 3
const MANICURE_CUT_DAMAGE := 3.0
const MANICURE_INTERVAL := 0.4

var _claws_time := 0.0
var _invisible_time := 0.0
var _cuts_left := 0
var _cut_timer := 0.0
var _target: Node3D
var _giant_time := 0.0 # Garras Gigantes

## Garras Gigantes: abre e aumenta as garras.
func grow_claws(duration: float) -> void:
	_giant_time = duration
	_claws_time = max(_claws_time, duration)
	p.claws = true
	p.claws_big = true
	p.toast("Garras Gigantes!")
	fx("garras_abrir", p.position, 1.6, Color(0.5, 1, 1, 0.9), 0.4)

func attack_cooldown_mult() -> float:
	return 0.6 if _giant_time > 0 else 1.0

func technique_name() -> String:
	return "De Perfil"

func special_name() -> String:
	return "Manicure Atrasada"

## Leve e fininho: anda mais rápido e tem esquiva dupla, mais longa.
func speed_mult() -> float:
	return 1.2

func roll_charges() -> int:
	return 2

func roll_speed_mult() -> float:
	return 1.2

func tick(delta: float) -> void:
	super.tick(delta)
	_claws_time = max(0.0, _claws_time - delta)
	_giant_time = max(0.0, _giant_time - delta)
	p.claws = _claws_time > 0
	p.claws_big = _giant_time > 0
	if _invisible_time > 0:
		_invisible_time -= delta
		if _invisible_time <= 0 and _cuts_left == 0:
			_reveal()
	if _cuts_left > 0:
		_tick_manicure(delta)

# ---------- Unha Retrátil ----------

func on_damaged(_amount: float) -> void:
	_reveal() # apanhar revela
	var was_open := _claws_time > 0
	_claws_time = CLAWS_TIME
	p.claws = true
	if not was_open:
		p.toast("Unhas pra fora!")
		fx("garras_abrir", p.position, 1.0, Color(0.5, 1, 1, 0.8), 0.3)

func flat_bonus() -> float:
	return (CLAWS_BONUS if _claws_time > 0 else 0.0) + (4.0 if _giant_time > 0 else 0.0)

func hit_flags() -> Dictionary:
	return {"sangrar": true} if _claws_time > 0 else {}

func on_attack() -> void:
	if _cuts_left == 0:
		_reveal() # atacar revela

# ---------- De Perfil ----------

func use_technique() -> void:
	if p.invisible:
		fail("Você já está de perfil.")
		return
	if cooling(tech_cd, "De Perfil"):
		return
	tech_cd = DE_PERFIL_COOLDOWN
	_invisible_time = DE_PERFIL_TIME
	p.invisible = true
	announce_technique()
	fx("de_perfil_fumaca", p.position, 1.0, Color(0.8, 0.95, 1.0, 0.8), 0.45)

func _reveal() -> void:
	if not p.invisible:
		return
	p.invisible = false
	_invisible_time = 0
	fx("de_perfil_fumaca", p.position, 1.0, Color(0.8, 0.95, 1.0, 0.8), 0.45)

# ---------- Manicure Atrasada ----------

func use_special() -> void:
	if _cuts_left > 0 or cooling(special_cd, "Manicure Atrasada"):
		return
	if _claws_time <= 0:
		fail("Manicure Atrasada precisa das garras abertas. Apanhe primeiro!")
		return
	var best: Node3D = null
	var best_dist := INF
	for e in enemies_near(p.position, MANICURE_RANGE):
		var d: float = e.position.distance_to(p.position)
		if d < best_dist and p.world.has_line_of_sight(p.position, e.position):
			best = e
			best_dist = d
	if best == null:
		fail("Nenhum alvo visível por perto.")
		return
	special_cd = MANICURE_COOLDOWN
	_target = best
	_cuts_left = MANICURE_CUTS
	_cut_timer = 0.0
	p.invisible = true
	announce_special()

func _tick_manicure(delta: float) -> void:
	_cut_timer -= delta
	if _cut_timer > 0:
		return
	if not is_instance_valid(_target) or not _target.is_alive() \
			or not p.world.has_line_of_sight(p.position, _target.position):
		_end_manicure()
		return
	# Aparece em volta do alvo, corta e some de novo.
	var target_pos: Vector3 = _target.position
	var dist: float = 1.0 + _target.radius
	var spot := p.position
	for attempt in 6:
		var angle := randf() * TAU
		var candidate := target_pos + Vector3(cos(angle), 0, sin(angle)) * dist
		if p.world.has_line_of_sight(target_pos, candidate):
			spot = candidate
			break
	p.position = spot
	var to: Vector3 = (_target.position - p.position).normalized()
	p.aim_dir = to
	p.hit_enemy(_target, MANICURE_CUT_DAMAGE, to, 2.0, {"sangrar": true})
	fx("manicure_corte", _target.position, 1.4, Color(0.5, 1, 1, 0.8), 0.25)
	_cuts_left -= 1
	_cut_timer = MANICURE_INTERVAL
	if _cuts_left == 0:
		_end_manicure()

func _end_manicure() -> void:
	_cuts_left = 0
	_target = null
	if _invisible_time <= 0:
		p.invisible = false

func on_down() -> void:
	_cuts_left = 0
	_target = null
	_claws_time = 0
	_giant_time = 0
	p.claws = false
	p.claws_big = false
	_reveal()

func hud_meter() -> Dictionary:
	if _giant_time > 0:
		return {"valor": _giant_time, "max": 8.0, "cor": Color(0.8, 0.45, 1), "texto": "GARRAS GIGANTES %d s" % ceil(_giant_time)}
	return {"valor": _claws_time, "max": CLAWS_TIME, "cor": Color(0.45, 0.9, 0.95),
		"texto": ("GARRAS ABERTAS %d s" % ceil(_claws_time)) if _claws_time > 0 else "GARRAS FECHADAS"}

func hud_status() -> String:
	var parts := []
	parts.append(("GARRAS GIGANTES %d s" % ceil(_giant_time)) if _giant_time > 0 else ("Garras abertas %d s" % ceil(_claws_time) if _claws_time > 0 else "Garras fechadas"))
	if p.invisible:
		parts.append("de perfil %d s" % ceil(max(_invisible_time, 0.0)))
	return " · ".join(parts)
