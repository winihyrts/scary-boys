extends "res://scripts/kits/kit.gd"
## Raquetador: bate de longe com bolinhas de tênis que quicam de um monstro pro outro.

const BALL_SPEED := 20.0
const BALL_RANGE := 14.0
const BALL_DAMAGE_MULT := 0.9 # de longe, cada bolinha é um pouco mais fraca que um soco
const BOUNCE_RANGE := 6.0
const BOUNCE_DAMAGE := 0.7 # cada quique tira 30% do dano

const ACE_COOLDOWN := 6.0
const ACE_SPEED := 32.0
const ACE_DAMAGE := 14.0
const ACE_RANGE := 18.0

const RALLY_COOLDOWN := 25.0
const RALLY_TIME := 8.0
const RALLY_BOUNCES := 3

var _balls: Array = [] # {id, pos, dir, speed, left, dmg, bounces, pierce, hit, kb}
var _next_ball := 0
var _rally_time := 0.0

func technique_name() -> String:
	return "Saque Ace"

func special_name() -> String:
	return "Rally Infinito"

func tick(delta: float) -> void:
	super.tick(delta)
	_rally_time = max(0.0, _rally_time - delta)
	_tick_balls(delta)

func attack_cooldown_mult() -> float:
	return 0.5 if _rally_time > 0 else 1.1

func damage_mult() -> float:
	return 1.2 if _rally_time > 0 else 1.0

## Ataque básico: rebate uma bolinha na direção da mira.
func custom_attack(damage: float, flags: Dictionary) -> bool:
	var bounces := RALLY_BOUNCES if _rally_time > 0 else 1
	_serve(BALL_SPEED, BALL_RANGE, damage * BALL_DAMAGE_MULT, bounces, false, 3.0, flags, "bola")
	return true

func _serve(speed: float, reach: float, dmg: float, bounces: int, pierce: bool, kb: float, flags: Dictionary, look: String) -> void:
	var start: Vector3 = p.position + Vector3(0, 1.0, 0) + p.aim_dir * 0.6
	var end: Vector3 = p.world.ray_end(start, p.aim_dir, reach)
	_next_ball += 1
	var id := "%d_%d" % [p.peer_id, _next_ball]
	_balls.append({"id": id, "pos": start, "dir": p.aim_dir, "speed": speed, "left": start.distance_to(end),
		"dmg": dmg, "bounces": bounces, "pierce": pierce, "hit": {}, "kb": kb, "flags": flags, "look": look})
	Net.call_all(p.world, "ball_fx", [id, start, end, speed, look])

func _tick_balls(delta: float) -> void:
	for ball in _balls.duplicate():
		var step: float = min(ball["left"], ball["speed"] * delta)
		ball["pos"] += ball["dir"] * step
		ball["left"] -= step
		var target: Node3D = null
		for e in enemies_near(ball["pos"] - Vector3(0, 1.0, 0), 0.55):
			if not ball["hit"].has(e.name):
				target = e
				break
		if target:
			ball["hit"][target.name] = true
			p.hit_enemy(target, ball["dmg"], ball["dir"], ball["kb"], ball["flags"])
			fx("bola_impacto", target.position, 0.8, Color(0.8, 1, 0.3, 0.9), 0.25)
			if ball["pierce"]:
				continue
			_balls.erase(ball)
			Net.call_all(p.world, "ball_end", [ball["id"]])
			if ball["bounces"] > 0:
				_bounce(ball, target)
			continue
		if ball["left"] <= 0.01:
			_balls.erase(ball)
			Net.call_all(p.world, "ball_end", [ball["id"]])

## Topspin: a bolinha quica no monstro mais perto que ainda não levou.
func _bounce(ball: Dictionary, from: Node3D) -> void:
	var best: Node3D = null
	var best_dist := INF
	for e in enemies_near(from.position, BOUNCE_RANGE):
		if e == from or ball["hit"].has(e.name):
			continue
		var d: float = e.position.distance_to(from.position)
		if d < best_dist and p.world.has_line_of_sight(from.position, e.position):
			best = e
			best_dist = d
	if best == null:
		return
	var start: Vector3 = from.position + Vector3(0, 1.0, 0)
	var dir: Vector3 = best.position - from.position
	dir.y = 0
	dir = dir.normalized()
	var end: Vector3 = start + dir * (best_dist + 1.0)
	_next_ball += 1
	var id := "%d_%d" % [p.peer_id, _next_ball]
	_balls.append({"id": id, "pos": start, "dir": dir, "speed": ball["speed"], "left": best_dist + 1.0,
		"dmg": ball["dmg"] * BOUNCE_DAMAGE, "bounces": ball["bounces"] - 1, "pierce": false,
		"hit": ball["hit"], "kb": ball["kb"], "flags": ball["flags"], "look": ball["look"]})
	Net.call_all(p.world, "ball_fx", [id, start, end, ball["speed"], ball["look"]])

# ---------- Saque Ace ----------

func use_technique() -> void:
	if cooling(tech_cd, "Saque Ace"):
		return
	tech_cd = ACE_COOLDOWN
	announce_technique()
	# atravessa todo mundo na linha
	_serve(ACE_SPEED, ACE_RANGE, ACE_DAMAGE * damage_mult(), 0, true, 10.0, {"atordoar": 0.4}, "ace")
	fx("raquete_saque", p.position + p.aim_dir, 1.2, Color(0.8, 1, 0.3, 0.9), 0.3)

# ---------- Rally Infinito ----------

func use_special() -> void:
	if _rally_time > 0 or cooling(special_cd, "Rally Infinito"):
		return
	special_cd = RALLY_COOLDOWN
	_rally_time = RALLY_TIME
	announce_special()
	p.toast("RALLY INFINITO! Bolinhas rápidas que quicam 3 vezes.")
	fx("raquete_rally", p.position, 1.6, Color(0.8, 1, 0.3, 0.9), 0.5)

func on_down() -> void:
	_rally_time = 0.0

func hud_meter() -> Dictionary:
	if _rally_time > 0:
		return {"valor": _rally_time, "max": RALLY_TIME, "cor": Color(0.75, 1, 0.3), "texto": "RALLY %d s" % ceil(_rally_time)}
	return {}

func hud_status() -> String:
	if _rally_time > 0:
		return "RALLY INFINITO! %d s" % ceil(_rally_time)
	return "Topspin: cada bolinha quica em mais um monstro"
