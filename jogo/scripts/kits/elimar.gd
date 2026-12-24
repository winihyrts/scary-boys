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

var _next := 0
var _flying: Array = [] # [receita, destino, tempo]

func technique_name() -> String:
	return "Shake da Casa"

func special_name() -> String:
	return "Open Bar"

func tick(delta: float) -> void:
	super.tick(delta)
	for f in _flying.duplicate():
		f[2] -= delta
		if f[2] <= 0:
			_flying.erase(f)
			_splash(f[0], f[1])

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

func hud_status() -> String:
	var r: Dictionary = RECEITA_INFO[next_recipe()]
	return "Próximo shake: %s (%s)" % [r["nome"], r["efeito"]]
