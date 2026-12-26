extends "res://scripts/kits/kit.gd"
## Mestre do Tatame: luta agarrado. Derruba, arremessa e finaliza.

const RASPAGEM_EVERY := 3 # a cada 3 golpes, uma raspagem
const RASPAGEM_MULT := 1.5
const RASPAGEM_STUN := 0.9
const DEFESA := 0.85 # leva 15% menos dano (é casca-grossa)

const QUEDA_COOLDOWN := 7.0
const QUEDA_RANGE := 2.8
const QUEDA_DAMAGE := 9.0
const QUEDA_THROW := 3.5 # joga o monstro pra trás dele
const QUEDA_STUN := 1.2
const QUEDA_SPLASH := 5.0 # quem estiver onde ele cair também leva

const FINAL_COOLDOWN := 25.0
const FINAL_RANGE := 3.0
const FINAL_TICKS := 6
const FINAL_INTERVAL := 0.5
const FINAL_DAMAGE := 5.0

var _hits := 0
var _final_target: Node3D
var _final_ticks := 0
var _final_timer := 0.0

func technique_name() -> String:
	return "Queda"

func special_name() -> String:
	return "Finalização"

func tick(delta: float) -> void:
	super.tick(delta)
	if _final_ticks > 0:
		_tick_final(delta)

# ---------- Faixa Preta ----------

func damage_taken_mult() -> float:
	return 0.0 if _final_ticks > 0 else DEFESA # finalizando, ninguém tira ele de lá

func speed_mult() -> float:
	return 0.0 if _final_ticks > 0 else 0.95

func hit_flags() -> Dictionary:
	return {} # o atordoar vai junto do 3º golpe (duas mãos), em custom_attack

## Direita (3), esquerda (3) e as duas juntas (6 = a soma). Um alvo só.
const SOCO_UMA_MAO := 3.0
func custom_attack(damage: float, flags: Dictionary) -> bool:
	var duas := golpe_seq == 3
	if duas:
		flags = flags.duplicate()
		flags["atordoar"] = RASPAGEM_STUN
		fx("tatame_raspagem", p.position + p.aim_dir * 1.4, 1.2, Color(1, 1, 1, 0.8), 0.3)
	var e := soco(damage * SOCO_UMA_MAO * (2.0 if duas else 1.0) / p.BASE_DAMAGE, 7.0 if duas else 3.0, flags)
	if duas and e:
		var alvo: WeakRef = weakref(e) # o monstro pode morrer antes do efeito
		later(0.12, func():
			var e2 = alvo.get_ref()
			if is_instance_valid(e2):
				fx("tatame_soco_impacto", e2.position + Vector3.UP * 0.8, 1.0, Color(1, 1, 1, 0.85), 0.3))
	return true

func damage_mult() -> float:
	return 1.0 # a raspagem (3º golpe) agora é o soco com as duas mãos: 3 + 3 = 6, e atordoa

func on_attack() -> void:
	_hits += 1

## Inimigo vivo mais perto, na frente dele.
func _grab_target(reach: float) -> Node3D:
	var best: Node3D = null
	var best_dist := INF
	for e in enemies_near(p.position, reach):
		var to: Vector3 = e.position - p.position
		to.y = 0
		var d := to.length()
		if d > 0.3 and p.aim_dir.dot(to / d) < 0.3:
			continue
		if d < best_dist and p.world.has_line_of_sight(p.position, e.position):
			best = e
			best_dist = d
	return best

# ---------- Queda ----------

func use_technique() -> void:
	if _final_ticks > 0 or cooling(tech_cd, "Queda"):
		return
	var target := _grab_target(QUEDA_RANGE)
	if target == null:
		fail("Chegue perto de um monstro para derrubar.")
		return
	tech_cd = QUEDA_COOLDOWN
	announce_technique()
	# Joga por cima do ombro: o monstro cai atrás do Mestre.
	var dest: Vector3 = p.position - p.aim_dir * QUEDA_THROW
	if not p.world.has_line_of_sight(p.position, dest):
		dest = p.position - p.aim_dir * 1.2
	dest.y = 0
	p.hit_enemy(target, QUEDA_DAMAGE, -p.aim_dir, 0.0, {"atordoar": QUEDA_STUN, "arremessar": dest, "queda_dano": QUEDA_SPLASH})
	fx("tatame_queda", dest, 2.0, Color(1, 1, 1, 0.8), 0.45)
	Net.call_all(p.world, "shake", [0.25, dest])

# ---------- Finalização ----------

func use_special() -> void:
	if _final_ticks > 0 or cooling(special_cd, "Finalização"):
		return
	var target := _grab_target(FINAL_RANGE)
	if target == null:
		fail("Chegue perto de um monstro para finalizar.")
		return
	special_cd = FINAL_COOLDOWN
	_final_target = target
	_final_ticks = FINAL_TICKS
	_final_timer = 0.0
	announce_special()
	p.toast("FINALIZAÇÃO! Você não leva dano enquanto segura.")

func _tick_final(delta: float) -> void:
	if not is_instance_valid(_final_target) or not _final_target.is_alive():
		_end_final()
		return
	# Fica grudado no alvo.
	var to: Vector3 = _final_target.position - p.position
	to.y = 0
	if to.length() > 0.1:
		p.aim_dir = to.normalized()
	var want: Vector3 = _final_target.position - p.aim_dir * (_final_target.radius + 0.5)
	p.position = p.position.lerp(Vector3(want.x, 0, want.z), clamp(delta * 12.0, 0, 1))
	p.face_aim_now()
	_final_timer -= delta
	if _final_timer > 0:
		return
	_final_timer = FINAL_INTERVAL
	_final_ticks -= 1
	var last := _final_ticks == 0
	var dmg := FINAL_DAMAGE * (2.0 if last else 1.0)
	p.hit_enemy(_final_target, dmg, p.aim_dir, 6.0 if last else 0.0, {"atordoar": 0.8})
	fx("tatame_finalizacao", _final_target.position, 1.3, Color(1, 0.95, 0.6, 0.8), 0.35)
	if last:
		_end_final()

func _end_final() -> void:
	_final_ticks = 0
	_final_target = null

func on_down() -> void:
	_end_final()

func hud_meter() -> Dictionary:
	if _final_ticks > 0:
		return {"valor": _final_ticks, "max": FINAL_TICKS, "cor": Color(1, 0.3, 0.25), "partes": FINAL_TICKS, "texto": "FINALIZANDO %d" % _final_ticks}
	var n := golpe_seq if _golpe_t < 1.4 and golpe_seq < 3 else 0
	return {"valor": n, "max": 3, "cor": Color(1, 0.55, 0.3), "partes": 3, "texto": "RASPAGEM %d/3" % n}

func hud_status() -> String:
	if _final_ticks > 0:
		return "FINALIZANDO! %d golpes" % _final_ticks
	var next := 3 - golpe_seq if _golpe_t < 1.4 and golpe_seq < 3 else 3
	return "Faixa Preta: raspagem %s  ·  -15%% de dano recebido" % ("no próximo golpe!" if next == 1 else "em %d golpes" % next)
