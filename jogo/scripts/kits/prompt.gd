extends "res://scripts/kits/kit.gd"
## Prompt Supremo: desenha aliados tortos. O último monstro acertado vira o modelo do desenho
## (e sempre sai com algum erro de anatomia).

const RASCUNHO_GRATIS_A_CADA := 5 # a cada 5 golpes, um rascunho aparece do lado
const RASCUNHO_TEMPO := 8.0
const RASCUNHO_DANO := 2.5
const RASCUNHO_GRATIS_TEMPO := 5.0

const FAZ_DE_NOVO_COOLDOWN := 10.0
const FAZ_DE_NOVO_RANGE := 6.0

const ANATOMIA_COOLDOWN := 28.0
const ANATOMIA_TEMPO := 10.0
const ANATOMIA_DANO := 3.5
const ANATOMIA_QTD := 3

var reference := "" # tipo do último monstro acertado
var _hits := 0

func technique_name() -> String:
	return "Faz Eu de Novo"

func special_name() -> String:
	return "Erro de Anatomia"

## Banco de Referências: quem estiver na frente vira modelo.
func on_attack() -> void:
	_hits += 1
	var best: Node3D = null
	var best_d := INF
	for e in enemies_near(p.position, p.ATTACK_RANGE + 0.5):
		var d: float = e.position.distance_to(p.position)
		if d < best_d:
			best = e
			best_d = d
	if best and not best.is_boss() and not best.stats.get("estatico", false):
		if best.kind != reference:
			fx("prompt_referencia", best.position, 1.2, Color(0.9, 0.25, 0.75, 0.8), 0.35)
		reference = best.kind
	if _hits % RASCUNHO_GRATIS_A_CADA == 0:
		var side: Vector3 = p.aim_dir.cross(Vector3.UP).normalized() * 1.2
		summon("rascunho", p.position + side, RASCUNHO_GRATIS_TEMPO, RASCUNHO_DANO, reference)
		fx("prompt_desenho", p.position + side, 1.0, Color(0.9, 0.25, 0.75, 0.8), 0.35)

# ---------- Faz Eu de Novo ----------

func use_technique() -> void:
	if cooling(tech_cd, "Faz Eu de Novo"):
		return
	tech_cd = FAZ_DE_NOVO_COOLDOWN
	var spot := aim_spot(FAZ_DE_NOVO_RANGE)
	announce_technique()
	fx("prompt_desenho", spot, 1.4, Color(0.9, 0.25, 0.75, 0.8), 0.45)
	summon("rascunho", spot, RASCUNHO_TEMPO, RASCUNHO_DANO, reference)
	if reference == "":
		p.toast("Sem referência: saiu um boneco de papel. Acerte um monstro pra copiar ele.")

# ---------- Erro de Anatomia ----------

func use_special() -> void:
	if cooling(special_cd, "Erro de Anatomia"):
		return
	special_cd = ANATOMIA_COOLDOWN
	announce_special()
	for i in ANATOMIA_QTD:
		var spot: Vector3 = p.position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / ANATOMIA_QTD) * 1.5
		if p.world.ray_end(p.position, (spot - p.position).normalized(), 1.5).distance_to(spot) > 0.3:
			spot = p.position
		summon("anatomia", spot, ANATOMIA_TEMPO, ANATOMIA_DANO)
		fx("prompt_desenho", spot, 1.2, Color(0.2, 0.85, 0.8, 0.8), 0.45)
	p.toast("ERRO DE ANATOMIA! Três desenhos com mãos demais.")

func on_down() -> void:
	_hits = 0

func hud_meter() -> Dictionary:
	var n := _hits % RASCUNHO_GRATIS_A_CADA
	return {"valor": n, "max": RASCUNHO_GRATIS_A_CADA, "cor": Color(1, 0.5, 0.8), "partes": RASCUNHO_GRATIS_A_CADA,
		"texto": "RASCUNHO GRÁTIS %d/%d" % [n, RASCUNHO_GRATIS_A_CADA]}

func hud_status() -> String:
	var ref: String = "boneco de papel"
	if reference != "":
		ref = preload("res://scripts/enemy.gd").TYPES[reference]["nome"]
	var next := RASCUNHO_GRATIS_A_CADA - (_hits % RASCUNHO_GRATIS_A_CADA)
	return "Referência: %s · rascunho grátis em %d golpe%s" % [ref, next, "" if next == 1 else "s"]
