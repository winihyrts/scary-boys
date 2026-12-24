extends Node
## Níveis e melhorias de cada personagem (salvo neste computador, em user://melhorias.json).
## Matar monstro dá XP pra todo o grupo; cada nível dá 1 ponto pra gastar em Força, Vida ou Proteção.

signal changed(character_id: String)
signal leveled_up(character_id: String, nivel: int)

const SAVE_PATH := "user://melhorias.json"
const MAX_LEVEL := 30

## XP por monstro derrotado (o grupo inteiro ganha).
const XP_POR_MONSTRO := {"zumbi": 10, "arqueiro": 12, "aranha": 6, "bruto": 25, "ninho": 20,
	"fantasma": 12, "golem": 35, "cultista": 18, "eco": 30,
	"rastejante": 9, "carnical": 18, "morcego": 4, "inchado": 14, "lamentadora": 20, "olho": 16, "armadura": 40, "cova": 25,
	"catador": 10, "faminto": 12, "ladrao": 14, "cozinheiro": 26, "guardiao_despensa": 40, "padeiro": 14, "mimico": 35,
	"corredor": 14, "armadilhador": 16, "desafiador": 30, "gladiador": 45, "apoiador": 20, "atirador": 18,
	"chefe": 150, "matriarca": 260, "coroado": 400, "gigante": 550, "sombra": 800, "coveiro": 950,
	"dono_despensa": 1050, "campeao": 1200}

## Vida de cada personagem: quanto começa e quanto ganha a cada nível.
## O grandão aguenta muito mais que o magrelo (mas o magrelo é rápido e tem esquiva dupla).
const VIDA_BASE := {"devorador": 30.0, "tatame": 28.0, "joelho": 28.0, "mister": 22.0, "elimar": 22.0, "ceo": 20.0,
	"eclipse": 18.0, "raquetador": 18.0, "prompt": 17.0, "palito": 14.0}
const VIDA_POR_NIVEL := {"devorador": 1.2, "tatame": 1.1, "joelho": 1.1, "mister": 0.9, "elimar": 0.9, "ceo": 0.85,
	"eclipse": 0.8, "raquetador": 0.8, "prompt": 0.7, "palito": 0.6}
## Todo nível também dá um pouquinho de dano sozinho (+1,5% por nível).
const DANO_POR_NIVEL := 0.015

## Árvore de habilidades: id → nome, descrição, máximo de pontos, efeito por ponto e nível pra liberar.
## Os 3 primeiros ramos estão liberados desde o começo; os outros abrem com o nível.
const MELHORIAS := {
	"forca": {"nome": "Força", "max": 10, "por_ponto": 0.08, "nivel": 1, "desc": "+8% de dano em tudo (golpes, técnicas e especiais)"},
	"vida": {"nome": "Vida", "max": 10, "por_ponto": 3.0, "nivel": 1, "desc": "+3 de vida máxima"},
	"protecao": {"nome": "Proteção", "max": 8, "por_ponto": 0.06, "nivel": 1, "desc": "−6% de dano recebido"},
	"velocidade": {"nome": "Velocidade", "max": 5, "por_ponto": 0.04, "nivel": 5, "desc": "+4% de velocidade andando"},
	"recarga": {"nome": "Recarga", "max": 6, "por_ponto": 0.07, "nivel": 10, "desc": "Técnica e especial recarregam 7% mais rápido"},
	"critico": {"nome": "Golpe Crítico", "max": 6, "por_ponto": 0.05, "nivel": 15, "desc": "+5% de chance de dano dobrado"},
	"folego": {"nome": "Segundo Fôlego", "max": 3, "por_ponto": 0.15, "nivel": 20, "desc": "Volta de pé com +15% da vida (e é levantado mais rápido)"},
}
const ORDEM := ["forca", "vida", "protecao", "velocidade", "recarga", "critico", "folego"]

var _data := {} # character_id → {nivel, xp, pontos, forca, vida, protecao}

func _ready() -> void:
	_load()

## XP que falta do nível n para o n+1.
## Curva de XP: começa parecida e fica bem mais puxada no fim (subir de nível é mais grind).
## Nível 1→2: 50 · 10→11: 653 · 20→21: 1.573 · 29→30: 3.522 · total até o 30: ~40.800 (antes ~13.300).
static func xp_para_subir(nivel: int) -> int:
	var n := nivel - 1
	return 50 + 40 * n + 3 * n * n

func of(character_id: String) -> Dictionary:
	if not _data.has(character_id):
		_data[character_id] = {"nivel": 1, "xp": 0, "pontos": 0}
	for m in ORDEM:
		if not _data[character_id].has(m):
			_data[character_id][m] = 0
	return _data[character_id]

func nivel(character_id: String) -> int:
	return int(of(character_id)["nivel"])

## Soma XP; devolve quantos níveis subiu.
func add_xp(character_id: String, amount: int) -> int:
	var d := of(character_id)
	var subiu := 0
	d["xp"] = int(d["xp"]) + max(0, amount)
	while int(d["nivel"]) < MAX_LEVEL and int(d["xp"]) >= xp_para_subir(int(d["nivel"])):
		d["xp"] = int(d["xp"]) - xp_para_subir(int(d["nivel"]))
		d["nivel"] = int(d["nivel"]) + 1
		d["pontos"] = int(d["pontos"]) + 1
		subiu += 1
		leveled_up.emit(character_id, int(d["nivel"]))
	if int(d["nivel"]) >= MAX_LEVEL:
		d["xp"] = 0
	_save()
	changed.emit(character_id)
	return subiu

func can_upgrade(character_id: String, melhoria: String) -> bool:
	var d := of(character_id)
	return MELHORIAS.has(melhoria) and int(d["pontos"]) > 0 and int(d[melhoria]) < int(MELHORIAS[melhoria]["max"]) \
		and int(d["nivel"]) >= int(MELHORIAS[melhoria]["nivel"])

func unlocked(character_id: String, melhoria: String) -> bool:
	return int(of(character_id)["nivel"]) >= int(MELHORIAS[melhoria]["nivel"])

func upgrade(character_id: String, melhoria: String) -> bool:
	if not can_upgrade(character_id, melhoria):
		return false
	var d := of(character_id)
	d["pontos"] = int(d["pontos"]) - 1
	d[melhoria] = int(d[melhoria]) + 1
	_save()
	changed.emit(character_id)
	return true

## Devolve todos os pontos gastos (para redistribuir).
func reset_points(character_id: String) -> void:
	var d := of(character_id)
	for m in ORDEM:
		d["pontos"] = int(d["pontos"]) + int(d[m])
		d[m] = 0
	_save()
	changed.emit(character_id)

# ----- Efeitos usados pelo jogo -----

func _pts(character_id: String, m: String) -> int:
	return int(of(character_id).get(m, 0))

func damage_mult(character_id: String) -> float:
	return (1.0 + float(MELHORIAS["forca"]["por_ponto"]) * _pts(character_id, "forca")) * (1.0 + DANO_POR_NIVEL * (nivel(character_id) - 1))

## Vida máxima: base do personagem + o que ganha por nível + pontos em Vida.
func max_hp(character_id: String) -> float:
	var lvl := nivel(character_id)
	return float(VIDA_BASE.get(character_id, 20.0)) + float(VIDA_POR_NIVEL.get(character_id, 0.8)) * (lvl - 1) + bonus_hp(character_id)

func bonus_hp(character_id: String) -> float:
	return float(MELHORIAS["vida"]["por_ponto"]) * _pts(character_id, "vida")

func speed_mult(character_id: String) -> float:
	return 1.0 + float(MELHORIAS["velocidade"]["por_ponto"]) * _pts(character_id, "velocidade")

## Quanto mais rápido a recarga anda (1,0 = normal).
func cooldown_speed(character_id: String) -> float:
	return 1.0 + float(MELHORIAS["recarga"]["por_ponto"]) * _pts(character_id, "recarga")

func crit_chance(character_id: String) -> float:
	return float(MELHORIAS["critico"]["por_ponto"]) * _pts(character_id, "critico")

## Fração extra de vida ao ser levantado.
func revive_bonus(character_id: String) -> float:
	return float(MELHORIAS["folego"]["por_ponto"]) * _pts(character_id, "folego")

## Multiplicador do dano recebido (1,0 = sem proteção).
func damage_taken_mult(character_id: String) -> float:
	return 1.0 - float(MELHORIAS["protecao"]["por_ponto"]) * _pts(character_id, "protecao")

func effect_text(melhoria: String, pontos: int) -> String:
	var por: float = MELHORIAS[melhoria]["por_ponto"]
	match melhoria:
		"forca": return "+%d%% dano" % roundi(por * pontos * 100)
		"vida": return "+%d vida" % roundi(por * pontos)
		"protecao": return "−%d%% dano recebido" % roundi(por * pontos * 100)
		"velocidade": return "+%d%% velocidade" % roundi(por * pontos * 100)
		"recarga": return "+%d%% recarga" % roundi(por * pontos * 100)
		"critico": return "%d%% de crítico" % roundi(por * pontos * 100)
		_: return "+%d%% vida ao levantar" % roundi(por * pontos * 100)

# ----- Arquivo -----

func has_progress(character_id: String) -> bool:
	return _data.has(character_id) and (int(_data[character_id]["nivel"]) > 1 or int(_data[character_id]["xp"]) > 0)

## Níveis de todos os personagens (enviado pra sala, pra todo mundo ver).
func levels() -> Dictionary:
	var out := {}
	for id in _data:
		out[id] = int(_data[id]["nivel"])
	return out

func _load() -> void:
	var parsed = Data.load_json(SAVE_PATH)
	if parsed is Dictionary:
		for id in parsed:
			if parsed[id] is Dictionary:
				var d := of(id)
				for key in d:
					d[key] = max(0, int(parsed[id].get(key, d[key])))
				d["nivel"] = clampi(int(d["nivel"]), 1, MAX_LEVEL)
				for m in ORDEM:
					d[m] = mini(int(d[m]), int(MELHORIAS[m]["max"]))

func _save() -> void:
	Data.save_json(SAVE_PATH, _data)
