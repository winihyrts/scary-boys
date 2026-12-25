extends "res://scripts/kits/kit.gd"
## Elimar Gonzalez: o barman do grupo. Joga shakes que curam, aceleram ou envenenam,
## e abre um Open Bar no meio da briga.

## Cardápio do Dia: o Shake da Casa alterna as receitas nesta ordem.
const RECEITAS := ["maca", "melancia", "amarga"]
const RECEITA_INFO := {
	"maca": {"nome": "Shake de Maçã", "efeito": "cura 6 os amigos", "cor": Color(1, 0.35, 0.3)},
	"melancia": {"nome": "Shake de Melancia", "efeito": "amigos +30% velocidade e +15% dano por 5 s", "cor": Color(0.4, 1, 0.45)},
	"amarga": {"nome": "Batida Amarga", "efeito": "monstros: 7 de dano, veneno e lentidão", "cor": Color(0.7, 0.3, 0.9)},
}
const SHAKE_COOLDOWN := 5.0
const SHAKE_RANGE := 7.0
const SHAKE_FLIGHT := 0.45
const SHAKE_RAIO := 2.6
const CURA_MACA := 6.0
const AMARGA_DANO := 7.0

const OPEN_BAR_COOLDOWN := 30.0
const OPEN_BAR_TIME := 8.0
const OPEN_BAR_RAIO := 5.0

const GARCOM_RAIO := 6.0 # comida que ele pega cura os amigos perto também

## Ataque básico: joga a garrafa de cerveja (não explode: vira uma poça que tira vida por 2 s).
## 1º e 2º: uma garrafa; 3º: duas, uma em cada mão.
const GARRAFA_ALCANCE := 6.5
const GARRAFA_VOO := 0.42
const POCA_RAIO := 1.3
const POCA_TEMPO := 2.0
const POCA_TICK := 0.4
const POCA_DANO := 0.3 # por tique (×5 tiques = 1,5× o golpe)
const POCA_COR := Color(0.95, 0.7, 0.15, 0.75)

var _garrafas: Array = [] # [destino, tempo de voo restante, dano]
var _pocas: Array = [] # [centro, tempo restante, próximo tique, dano]
var _next := 0
var _flying: Array = [] # [receita, destino, tempo]

func technique_name() -> String:
	return "Shake da Casa"

func special_name() -> String:
	return "Open Bar"

func tick(delta: float) -> void:
	super.tick(delta)
	for g in _garrafas.duplicate():
		g[1] -= delta
		if g[1] <= 0:
			_garrafas.erase(g)
			_pocas.append([g[0], POCA_TEMPO, 0.0, g[2], g[3]])
			Net.call_all(p.world, "poca_cerveja", [g[0], POCA_RAIO, POCA_TEMPO])
	for pc in _pocas.duplicate():
		pc[1] -= delta
		pc[2] -= delta
		if pc[2] <= 0:
			pc[2] = POCA_TICK
			var fl: Dictionary = pc[4].duplicate()
			fl["cerveja"] = true
			for e in enemies_near(pc[0], POCA_RAIO):
				if p.world.has_line_of_sight(pc[0] + Vector3.UP * 0.5, e.position + Vector3.UP * 0.5):
					p.hit_enemy(e, pc[3], Vector3.ZERO, 0.0, fl)
			pc[4] = {} # o bônus do próximo ataque turbinado vale só no 1º tique
		if pc[1] <= 0:
			_pocas.erase(pc)
	for f in _flying.duplicate():
		f[2] -= delta
		if f[2] <= 0:
			_flying.erase(f)
			_splash(f[0], f[1])

func custom_attack(damage: float, flags: Dictionary) -> bool:
	var destino := aim_spot(GARRAFA_ALCANCE)
	var alvos := [destino]
	if golpe_seq == 3: # duas garrafas, uma de cada lado
		var lado: Vector3 = p.aim_dir.cross(Vector3.UP).normalized() * 1.1
		alvos = [p.world.ray_end(destino, lado.normalized(), 1.1), p.world.ray_end(destino, -lado.normalized(), 1.1)]
	for i in alvos.size():
		var d: Vector3 = alvos[i]
		var mao: Vector3 = p.aim_dir.cross(Vector3.UP).normalized() * (0.35 if i == 0 else -0.35)
		Net.call_all(p.world, "lob_fx", [p.position + Vector3.UP * 1.5 + mao, d, GARRAFA_VOO, "garrafa", POCA_COR])
		d.y = p.world.ground_y(d)
		_garrafas.append([d, GARRAFA_VOO, damage * POCA_DANO, flags])
	return true

func next_recipe() -> String:
	return RECEITAS[_next % RECEITAS.size()]

# ---------- Shake da Casa ----------

func use_technique() -> void:
	if cooling(tech_cd, "Shake da Casa"):
		return
	tech_cd = SHAKE_COOLDOWN
	var recipe := next_recipe()
	_next += 1
	var dest := aim_spot(SHAKE_RANGE)
	announce_technique()
	Net.call_all(p.world, "lob_fx", [p.position + Vector3.UP * 1.3, dest, SHAKE_FLIGHT, "shake_" + recipe, RECEITA_INFO[recipe]["cor"]])
	_flying.append([recipe, dest, SHAKE_FLIGHT])

func _splash(recipe: String, spot: Vector3) -> void:
	var c: Color = RECEITA_INFO[recipe]["cor"]
	fx("shake_" + recipe, spot, SHAKE_RAIO, Color(c.r, c.g, c.b, 0.7), 0.5)
	match recipe:
		"maca":
			support("cura", spot, SHAKE_RAIO, CURA_MACA)
		"melancia":
			support("velocidade", spot, SHAKE_RAIO, 0.3, 5.0)
			support("dano", spot, SHAKE_RAIO, 0.15, 5.0)
		"amarga":
			hit_area(spot, SHAKE_RAIO, AMARGA_DANO, 1.0, {"lento": 3.0, "veneno": 3})
			if p.world.in_zone("gelo", spot):
				# Gelo Picado: o amargo congela os pés de quem está no gelo
				hit_area(spot, SHAKE_RAIO + 1.0, 0.0, 0.0, {"atordoar": 2.5})
				fx("gelo_congela", spot, SHAKE_RAIO + 1.0, Color(0.75, 0.95, 1, 0.85), 0.6)
				p.toast("Congelou!")

# ---------- Open Bar ----------

func use_special() -> void:
	if cooling(special_cd, "Open Bar"):
		return
	special_cd = OPEN_BAR_COOLDOWN
	announce_special()
	zone("open_bar", p.position, OPEN_BAR_RAIO, OPEN_BAR_TIME)
	support("cura", p.position, OPEN_BAR_RAIO, 4.0)
	fx("elimar_openbar", p.position, OPEN_BAR_RAIO, Color(1, 0.5, 0.42, 0.8), 0.6)
	p.toast("OPEN BAR! Uma rodada por segundo, por conta da casa.")

# ---------- Garçom ----------

func on_food(amount: int = 1) -> void:
	support("cura", p.position, GARCOM_RAIO, 2.0 * amount) # (ele já se curou; os amigos perto também)

func on_down() -> void:
	_flying.clear()
	_garrafas.clear()

func hud_status() -> String:
	var r: Dictionary = RECEITA_INFO[next_recipe()]
	return "Próximo shake: %s (%s)" % [r["nome"], r["efeito"]]
