extends "res://scripts/kits/kit.gd"
## O Devorador: come, cresce e bate mais forte.

## Cargas sem limite: o dano continua subindo, mas o tamanho para em +50% (10 cargas).
const RODIZIO_COST := 6
const SCALE_PER_CHARGE := 0.05
const MAX_GROWTH := 0.5
const DAMAGE_PER_CHARGE := 0.05
const DECAY_DELAY := 20.0
const DECAY_INTERVAL := 5.0

const BARRIGADA_COST := 2
const BARRIGADA_COOLDOWN := 8.0
const BARRIGADA_TIME := 0.3
const BARRIGADA_SPEED := 16.0 # ~5 m no total
const BARRIGADA_DAMAGE := 7.0
const BARRIGADA_KNOCKBACK := 12.0
## Quem sobrevive à Barrigada é empurrado 4 m (chefe e pesado: 2 m; o chefe final não).
## Se bater na parede: tonto 1,5 s (chefe 0,5 s) e 6 de dano extra (× bônus das cargas).
const BARRIGADA_PUSH := 4.0
const BARRIGADA_WALL_DAMAGE := 6.0
const BARRIGADA_WALL_STUN := 1.5

const RODIZIO_COOLDOWN := 35.0
const RODIZIO_TIME := 10.0
const RODIZIO_SCALE := 1.8
const RODIZIO_DAMAGE_MULT := 1.6
const STOMP_INTERVAL := 2.0
const STOMP_RADIUS := 4.5
const STOMP_DAMAGE := 12.0
const STOMP_STUN := 0.6 # o chão treme: monstros pequenos ficam tontos
## A animação "especial" do modelo aterrissa 0,40 s depois de começar: dispara antes de cada pisão.
const STOMP_ANIM_LEAD := 0.4

var charges := 0
var _since_food := 0.0
var _decay_timer := 0.0
var _dash_time := 0.0
var _dash_dir := Vector3.ZERO
var _dash_hits := {}
var _giant_time := 0.0
var _stomp_timer := 0.0
var _stomp_anim_sent := false

func technique_name() -> String:
	return "Barrigada"

func special_name() -> String:
	return "Rodízio Infinito"

func tick(delta: float) -> void:
	super.tick(delta)
	if _giant_time > 0:
		_giant_time -= delta
		_stomp_timer -= delta
		if not _stomp_anim_sent and _stomp_timer <= STOMP_ANIM_LEAD and _giant_time > _stomp_timer:
			_stomp_anim_sent = true
			announce_special()
		if _stomp_timer <= 0:
			_stomp_timer = STOMP_INTERVAL
			_stomp_anim_sent = false
			_stomp()
		if _giant_time <= 0:
			p.toast("O rodízio acabou.")
	else:
		# Fome de Poder: depois de 20 s sem comer, perde uma carga a cada 5 s.
		_since_food += delta
		if charges > 0 and _since_food >= DECAY_DELAY:
			_decay_timer += delta
			if _decay_timer >= DECAY_INTERVAL:
				_decay_timer = 0
				charges -= 1
	var growth: float = min(MAX_GROWTH, charges * SCALE_PER_CHARGE)
	p.visual_scale = RODIZIO_SCALE + growth * 0.4 if _giant_time > 0 else 1.0 + growth
	_tick_dash(delta)

## Soco com a direita; o 3º é um soco mais forte que empurra (um alvo só).
func custom_attack(damage: float, flags: Dictionary) -> bool:
	var forte := golpe_seq == 3
	var e := soco(damage * (1.6 if forte else 1.0), 10.0 if forte else 3.0, flags)
	if forte and e:
		var alvo: WeakRef = weakref(e) # o monstro pode morrer antes do efeito
		later(0.12, func():
			var e2 = alvo.get_ref()
			if is_instance_valid(e2):
				fx("devorador_soco_impacto", e2.position + Vector3.UP * 0.8, 1.0, Color(1, 0.6, 0.2, 0.9), 0.3))
		p.world.shake(0.08, p.position)
	return true

func damage_mult() -> float:
	var base := 1.0 + charges * DAMAGE_PER_CHARGE
	return base * RODIZIO_DAMAGE_MULT if _giant_time > 0 else base

func speed_mult() -> float:
	return 0.9 if _giant_time > 0 else 1.0

func on_food(amount: int = 1) -> void:
	_since_food = 0
	_decay_timer = 0
	if _giant_time > 0:
		return # durante o especial não ganha cargas
	var before := charges
	charges += amount
	if before < RODIZIO_COST and charges >= RODIZIO_COST:
		var key := key_of("especial")
		p.toast("Rodízio Infinito liberado%s! Continue comendo pra bater mais forte." % (" [%s]" % key if key != "" else ""))

# ---------- Barrigada ----------

func use_technique() -> void:
	if _dash_time > 0 or cooling(tech_cd, "Barrigada"):
		return
	if charges < BARRIGADA_COST:
		fail("Barrigada precisa de %d cargas (você tem %d). Pegue comida!" % [BARRIGADA_COST, charges])
		return
	charges -= BARRIGADA_COST
	tech_cd = BARRIGADA_COOLDOWN
	_dash_dir = p.aim_dir
	_dash_time = BARRIGADA_TIME
	_dash_hits.clear()
	announce_technique()
	fx("barrigada", p.position, 1.5, Color(0.95, 0.75, 0.5, 0.7), 0.35)

func _tick_dash(delta: float) -> void:
	if _dash_time <= 0:
		return
	_dash_time -= delta
	p.dash_velocity = _dash_dir * BARRIGADA_SPEED
	var reach: float = 1.1 * p.visual_scale
	for e in enemies_near(p.position + _dash_dir * 0.5, reach):
		if _dash_hits.has(e.name):
			continue
		_dash_hits[e.name] = true
		var shove := [BARRIGADA_PUSH, BARRIGADA_WALL_DAMAGE * damage_mult() * p.damage_scale(), BARRIGADA_WALL_STUN]
		p.hit_enemy(e, BARRIGADA_DAMAGE * damage_mult(), _dash_dir, 0.0 if e.kind != "campeao" else BARRIGADA_KNOCKBACK, {"empurrao": shove})
	if _dash_time <= 0 or p.is_on_wall():
		_dash_time = 0
		p.dash_velocity = Vector3.ZERO

# ---------- Rodízio Infinito ----------

func use_special() -> void:
	if _giant_time > 0 or cooling(special_cd, "Rodízio Infinito"):
		return
	if charges < RODIZIO_COST:
		fail("Rodízio Infinito precisa de %d cargas (você tem %d)." % [RODIZIO_COST, charges])
		return
	charges -= RODIZIO_COST
	special_cd = RODIZIO_COOLDOWN
	_giant_time = RODIZIO_TIME
	_stomp_timer = STOMP_ANIM_LEAD
	_stomp_anim_sent = true
	announce_special()
	p.toast("RODÍZIO INFINITO!")

func _stomp() -> void:
	fx("rodizio_tremor", p.position, STOMP_RADIUS, Color(0.95, 0.55, 0.2, 0.8), 0.5)
	for e in enemies_near(p.position, STOMP_RADIUS):
		if not p.world.has_line_of_sight(p.position, e.position):
			continue # área não atravessa parede
		var away: Vector3 = e.position - p.position
		away.y = 0
		p.hit_enemy(e, STOMP_DAMAGE * damage_mult(), away.normalized() if away.length() > 0.01 else p.aim_dir, 8.0, {"atordoar": STOMP_STUN})
	Net.call_all(p.world, "shake", [0.45, p.position])

func on_down() -> void:
	charges = 0
	_giant_time = 0
	_dash_time = 0
	p.dash_velocity = Vector3.ZERO
	p.visual_scale = 1.0

func hud_meter() -> Dictionary:
	if _giant_time > 0:
		return {"valor": _giant_time, "max": RODIZIO_TIME, "cor": Color(1, 0.35, 0.15), "texto": "RODÍZIO %d s" % ceil(_giant_time)}
	var top := maxi(10, charges)
	return {"valor": charges, "max": top, "cor": Color(1, 0.6, 0.15), "partes": top, "marca": RODIZIO_COST,
		"texto": "FOME %d%s" % [charges, " · RODÍZIO PRONTO" if charges >= RODIZIO_COST else " / %d pro Rodízio" % RODIZIO_COST]}

func hud_status() -> String:
	if _giant_time > 0:
		return "RODÍZIO INFINITO! %d s" % ceil(_giant_time)
	var key := key_of("especial")
	var ready := "  · Rodízio pronto [%s]" % key if key != "" and charges >= RODIZIO_COST and special_cd <= 0 else ""
	return "Fome de Poder %d  (+%d%% dano)%s" % [charges, int(round((damage_mult() - 1.0) * 100)), ready]
