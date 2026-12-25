extends Node
## Equipamentos (luva, pulseira, armadura, escudo, bota, colar). Salvo neste computador em user://itens.json.
## Cada personagem usa até 6 peças (uma por tipo). O que sobra vai pra bolsa, que é de todos os personagens.

signal changed()

const SAVE_PATH := "user://itens.json"
const BAG_SIZE := 24

## stat: o que a peça melhora. base: valor de uma peça comum no capítulo 1.
## dano/defesa/velocidade/sorte/vel_ataque são frações (0.06 = 6%); vida é em pontos.
const TIPOS := {
	"arma": {"nome": "Arma", "stat": "dano", "base": 0.10, "icone": "⚔"},
	"luva": {"nome": "Luva", "stat": "dano", "base": 0.06, "icone": "✊"},
	"pulseira": {"nome": "Pulseira", "stat": "vel_ataque", "base": 0.06, "icone": "◎"},
	"armadura": {"nome": "Armadura", "stat": "vida", "base": 3.0, "icone": "▣"},
	"escudo": {"nome": "Escudo", "stat": "defesa", "base": 0.06, "icone": "⬟"},
	"bota": {"nome": "Bota", "stat": "velocidade", "base": 0.06, "icone": "➶"},
	"colar": {"nome": "Colar da Sorte", "stat": "sorte", "base": 0.20, "icone": "✦"},
}
const ORDEM := ["arma", "luva", "pulseira", "armadura", "escudo", "bota", "colar"]
## Arma e luva são o equipamento de dano: o personagem veste só uma das duas.
const DANO := ["arma", "luva"]

## Personagens com arma própria: não usam luva, e o espaço de arma vira o item de ataque deles.
## Qualquer arma que eles vestirem vira esse item (mesmos atributos); e esse item, vestido por outro, volta a ser espada.
const ARMA_PROPRIA := {
	"mister": {"visual": "altofalante", "artigo": "o", "nome": "Alto-falante", "icone": "📢"},
	"raquetador": {"visual": "raquete", "artigo": "a", "nome": "Raquete", "icone": "🎾"},
	"elimar": {"visual": "garrafa", "artigo": "a", "nome": "Garrafa", "icone": "🍺"},
	"ceo": {"visual": "marreta", "artigo": "a", "nome": "Marreta", "icone": "🔨"},
	"prompt": {"visual": "lapis", "artigo": "o", "nome": "Lápis", "icone": "✏"},
	"palito": {"visual": "garra", "artigo": "a", "nome": "Garra", "icone": "🐾"},
}
## Quem luta no soco: só luva (sem espaço de arma).
const SO_LUVA := ["devorador", "tatame", "joelho"]

## Espaços de equipamento desse personagem (sem luva pra quem tem arma própria).
static func slots(character_id: String) -> Array:
	if ARMA_PROPRIA.has(character_id):
		return ORDEM.filter(func(t): return t != "luva")
	if character_id in SO_LUVA:
		return ORDEM.filter(func(t): return t != "arma")
	return ORDEM.duplicate()

## Dica do espaço de ataque, pras telas de inventário.
static func slot_hint(character_id: String) -> String:
	if ARMA_PROPRIA.has(character_id):
		return "%s: o item de ataque (sem luva)" % slot_name(character_id, "arma").to_lower()
	if character_id in SO_LUVA:
		return "luta no soco: só luva (sem arma)"
	return "arma ou luva: só uma"

## Por que esse personagem não veste essa peça.
static func cant_equip_text(character_id: String, item: Dictionary) -> String:
	var nome := str(Data.character(character_id)["nome"]).trim_prefix("O ").get_slice(" ", 0)
	if character_id in SO_LUVA:
		return "%s não usa arma: luta no soco (só luva)." % nome
	var art: String = ARMA_PROPRIA.get(character_id, {}).get("artigo", "o")
	return "%s não usa %s: o item de ataque é %s %s." % [nome, str(TIPOS[item["tipo"]]["nome"]).to_lower(), art, slot_name(character_id, "arma").to_lower()]

static func slot_name(character_id: String, tipo: String) -> String:
	if tipo == "arma" and ARMA_PROPRIA.has(character_id):
		return ARMA_PROPRIA[character_id]["nome"]
	return TIPOS[tipo]["nome"]

static func slot_icon(character_id: String, tipo: String) -> String:
	if tipo == "arma" and ARMA_PROPRIA.has(character_id):
		return ARMA_PROPRIA[character_id]["icone"]
	return TIPOS[tipo]["icone"]

## Ícone da peça (alto-falante e raquete têm o deles).
static func item_icon(item: Dictionary) -> String:
	for c in ARMA_PROPRIA:
		if item.get("visual", "") == ARMA_PROPRIA[c]["visual"]:
			return ARMA_PROPRIA[c]["icone"]
	return TIPOS[item["tipo"]]["icone"]

static func can_equip(character_id: String, item: Dictionary) -> bool:
	return item.get("tipo", "") in slots(character_id)

## A arma vira o item de ataque de quem vai vestir (ou volta a ser espada).
static func adapt(character_id: String, item: Dictionary) -> Dictionary:
	if item.get("tipo", "") != "arma":
		return item
	var visual := str(item.get("visual", "espada"))
	var proprio: Dictionary = ARMA_PROPRIA.get(character_id, {})
	var novo := visual
	var nome_base := ""
	if not proprio.is_empty():
		novo = proprio["visual"]
		nome_base = proprio["nome"]
	elif not ARMAS.has(visual):
		novo = "espada"
		nome_base = ARMAS["espada"]
	if novo == visual:
		return item
	item = item.duplicate(true)
	item["visual"] = novo
	if not item.has("efeito"): # único de chefe mantém o nome
		var material: String = MATERIAIS[clampi(int(item.get("tier", 0)), 0, MATERIAIS.size() - 1)]
		item["nome"] = "%s %s" % [nome_base, material]
	return item

## O outro tipo que disputa o mesmo espaço ("luva" pra "arma" e vice-versa; "" pros outros).
static func rival(tipo: String) -> String:
	if tipo == "arma":
		return "luva"
	if tipo == "luva":
		return "arma"
	return ""

## Peça que ocupa o espaço desse tipo (pra arma/luva, a que estiver vestida das duas).
func occupant(character_id: String, tipo: String) -> Dictionary:
	var eq := equipped(character_id)
	if eq.has(tipo):
		return eq[tipo]
	var r := rival(tipo)
	return eq.get(r, {}) if r != "" else {}

const STATS := {
	"dano": {"nome": "dano", "pct": true, "extra": 0.04},
	"vel_ataque": {"nome": "velocidade de ataque", "pct": true, "extra": 0.04},
	"vida": {"nome": "vida", "pct": false, "extra": 2.0},
	"defesa": {"nome": "defesa", "pct": true, "extra": 0.04},
	"velocidade": {"nome": "velocidade", "pct": true, "extra": 0.04},
	"sorte": {"nome": "sorte (mais drops)", "pct": true, "extra": 0.12},
}
## Limites do total somado de todas as peças.
const LIMITES := {"dano": 1.5, "vel_ataque": 0.5, "vida": 40.0, "defesa": 0.5, "velocidade": 0.35, "sorte": 2.0}

const RARIDADES := {
	"comum": {"nome": "Comum", "mult": 1.0, "cor": Color(0.82, 0.84, 0.88), "extras": 0},
	"raro": {"nome": "Raro", "mult": 1.6, "cor": Color(0.35, 0.65, 1.0), "extras": 1},
	"epico": {"nome": "Épico", "mult": 2.3, "cor": Color(0.75, 0.4, 1.0), "extras": 1},
	"lendario": {"nome": "Lendário", "mult": 3.2, "cor": Color(1.0, 0.6, 0.15), "extras": 2},
	"unico": {"nome": "Único de Chefe", "mult": 3.6, "cor": Color(1.0, 0.3, 0.35), "extras": 2},
}
const RARIDADE_ORDEM := ["comum", "raro", "epico", "lendario", "unico"]

## Aparência das armas (o modelo é montado em scripts/arma_visual.gd e aparece na mão).
const ARMAS := {"espada": "Espada", "machado": "Machado", "martelo": "Martelo", "adaga": "Adaga", "lanca": "Lança"}

## Itens únicos: cada chefe solta o seu, pra todo mundo do grupo, sempre que é derrotado.
## O efeito especial vale enquanto a peça estiver vestida.
const UNICOS := {
	"chefe": {"tipo": "arma", "visual": "martelo", "nome": "Martelo do Guardião", "efeito": "onda",
		"stats": {"dano": 0.30, "vida": 6.0}, "efeito_desc": "A cada 4 golpes, uma onda de choque em volta do alvo (4 de dano)."},
	"matriarca": {"tipo": "luva", "nome": "Presas da Matriarca", "efeito": "sangue",
		"stats": {"dano": 0.22, "vel_ataque": 0.12}, "efeito_desc": "Todo golpe faz o monstro sangrar."},
	"coroado": {"tipo": "colar", "nome": "Coroa das Cinzas", "efeito": "brasa",
		"stats": {"sorte": 0.6, "dano": 0.15}, "efeito_desc": "20% de chance do golpe explodir em brasa (5 de dano em 2 m)."},
	"gigante": {"tipo": "armadura", "nome": "Coração do Gigante", "efeito": "gelo",
		"stats": {"vida": 16.0, "defesa": 0.12}, "efeito_desc": "Seus golpes deixam os monstros lentos por 2 s."},
	"sombra": {"tipo": "arma", "visual": "espada", "nome": "Lâmina da Sombra Ancestral", "efeito": "sombra",
		"stats": {"dano": 0.45, "velocidade": 0.08}, "efeito_desc": "+15% de chance de Golpe Crítico (dano dobrado)."},
	"coveiro": {"tipo": "arma", "visual": "machado", "nome": "Pá-Machado do Coveiro", "efeito": "vampiro",
		"stats": {"dano": 0.40, "vida": 8.0}, "efeito_desc": "Cada monstro que o grupo derruba te cura 1."},
	"dono_despensa": {"tipo": "escudo", "nome": "Tampa de Panela do Mestre", "efeito": "banquete",
		"stats": {"defesa": 0.25, "vida": 10.0}, "efeito_desc": "Comida cura o dobro."},
	"campeao": {"tipo": "bota", "nome": "Chuteira do Campeão", "efeito": "campeao",
		"stats": {"velocidade": 0.2, "dano": 0.2}, "efeito_desc": "Rolar dá +40% de dano por 3 s."},
}
## Nome pelo material, que melhora a cada capítulo.
const MATERIAIS := ["de Couro", "de Ferro", "de Prata", "de Ouro", "de Obsidiana", "Ancestral"]

var _equipped := {} # character_id → {tipo: item}
var _bag: Array = []

func _ready() -> void:
	_load()

# ---------- Sorteio (anfitrião) ----------

## Sorteia uma peça. tier = capítulo (0, 1, 2...). sorte melhora a raridade. chefe garante pelo menos Raro.
static func roll(tier: int, sorte := 0.0, chefe := false) -> Dictionary:
	var tipo: String = ORDEM[randi() % ORDEM.size()]
	var pesos := [60.0, 28.0, 10.0, 2.0]
	if chefe:
		pesos = [0.0, 55.0, 33.0, 12.0]
	# sorte e capítulos mais difíceis puxam pra raridades melhores
	var bonus := 1.0 + sorte * 0.5 + tier * 0.15
	for i in range(1, 4):
		pesos[i] *= bonus
	var total := 0.0
	for w in pesos:
		total += w
	var r := randf() * total
	var raridade := "comum"
	for i in 4:
		r -= pesos[i]
		if r <= 0:
			raridade = RARIDADE_ORDEM[i]
			break
	return make(tipo, raridade, tier)

static func make(tipo: String, raridade: String, tier: int) -> Dictionary:
	var info: Dictionary = TIPOS[tipo]
	var rar: Dictionary = RARIDADES[raridade]
	var escala: float = float(rar["mult"]) * (1.0 + 0.3 * tier) * randf_range(0.9, 1.1)
	var stats := {info["stat"]: snappedf(float(info["base"]) * escala, 0.01 if STATS[info["stat"]]["pct"] else 1.0)}
	var outros: Array = STATS.keys().filter(func(s): return s != info["stat"])
	outros.shuffle()
	for i in int(rar["extras"]):
		var s: String = outros[i]
		var extra: float = float(STATS[s]["extra"]) * (1.0 + 0.3 * tier) * float(rar["mult"]) * 0.6
		stats[s] = snappedf(extra, 0.01 if STATS[s]["pct"] else 1.0)
	var material: String = MATERIAIS[clampi(tier, 0, MATERIAIS.size() - 1)]
	var item := {"tipo": tipo, "raridade": raridade, "tier": tier, "nome": "%s %s" % [info["nome"], material], "stats": stats}
	if tipo == "arma":
		var visual: String = ARMAS.keys()[randi() % ARMAS.size()]
		item["visual"] = visual
		item["nome"] = "%s %s" % [ARMAS[visual], material]
	return item

## O item único de um chefe (fica mais forte em capítulos mais difíceis).
static func make_unique(boss_kind: String, tier: int) -> Dictionary:
	var u: Dictionary = UNICOS.get(boss_kind, {})
	if u.is_empty():
		return {}
	var stats := {}
	for st in u["stats"]:
		stats[st] = snappedf(float(u["stats"][st]) * (1.0 + 0.15 * tier), 0.01 if STATS[st]["pct"] else 1.0)
	var item := {"tipo": u["tipo"], "raridade": "unico", "tier": tier, "nome": u["nome"], "stats": stats, "efeito": u["efeito"]}
	if u.has("visual"):
		item["visual"] = u["visual"]
	return item

## Efeitos especiais vestidos por um personagem (itens únicos).
func effects(character_id: String) -> Array:
	var out := []
	for tipo in equipped(character_id):
		var ef := str(equipped(character_id)[tipo].get("efeito", ""))
		if ef != "":
			out.append(ef)
	return out

func has_effect(character_id: String, efeito: String) -> bool:
	return efeito in effects(character_id)

static func effect_text(efeito: String) -> String:
	for k in UNICOS:
		if UNICOS[k]["efeito"] == efeito:
			return UNICOS[k]["efeito_desc"]
	return ""

## Aparência da arma vestida ("espada:raro"), ou "" sem arma.
func weapon_look(character_id: String) -> String:
	var arma: Dictionary = equipped(character_id).get("arma", {})
	if arma.is_empty() or ARMA_PROPRIA.has(character_id): # o alto-falante/raquete já está no modelo
		return ""
	return "%s:%s" % [arma.get("visual", "espada"), arma.get("raridade", "comum")]

## Item válido vindo da rede ou do save (evita valores absurdos).
static func sanitize(item) -> Dictionary:
	if typeof(item) != TYPE_DICTIONARY or not TIPOS.has(item.get("tipo", "")) or not RARIDADES.has(item.get("raridade", "")):
		return {}
	var tier: int = clampi(int(item.get("tier", 0)), 0, 10)
	var clean := {"tipo": item["tipo"], "raridade": item["raridade"], "tier": tier,
		"nome": str(item.get("nome", TIPOS[item["tipo"]]["nome"])).left(40), "stats": {}}
	if ARMAS.has(str(item.get("visual", ""))) or str(item.get("visual", "")) in ARMA_PROPRIA.values().map(func(x): return x["visual"]):
		clean["visual"] = str(item["visual"])
	elif clean["tipo"] == "arma":
		clean["visual"] = "espada"
	var ef := str(item.get("efeito", ""))
	for k in UNICOS:
		if UNICOS[k]["efeito"] == ef:
			clean["efeito"] = ef
	var raw = item.get("stats", {})
	if typeof(raw) == TYPE_DICTIONARY:
		for s in raw:
			if STATS.has(s):
				clean["stats"][s] = clampf(float(raw[s]), 0.0, float(LIMITES[s]))
	return clean

# ---------- Equipar ----------

func equipped(character_id: String) -> Dictionary:
	if not _equipped.has(character_id):
		_equipped[character_id] = {}
	return _equipped[character_id]

func bag() -> Array:
	return _bag

## Pontuação simples pra comparar peças do mesmo tipo.
static func score(item: Dictionary) -> float:
	var total := 8.0 if item.has("efeito") else 0.0 # item único vale mais
	for s in item.get("stats", {}):
		var v: float = item["stats"][s]
		total += v / float(STATS[s]["extra"])
	return total

## Pega uma peça: veste se o espaço estiver vazio ou se for melhor; senão vai pra bolsa.
## Devolve "equipou", "bolsa" ou "cheia".
func receive(character_id: String, item: Dictionary) -> String:
	item = sanitize(item)
	if item.is_empty():
		return "cheia"
	var eq := equipped(character_id)
	var tipo: String = item["tipo"]
	var result := "equipou"
	if not can_equip(character_id, item): # ex.: luva pro Mister — guarda pra outro personagem
		result = "bolsa" if _to_bag(item) else "cheia"
		_save()
		changed.emit()
		return result
	item = adapt(character_id, item)
	var cur := occupant(character_id, tipo)
	if not cur.is_empty():
		if score(item) > score(cur):
			if not _to_bag(cur):
				result = "cheia"
			eq.erase(cur["tipo"])
			eq[tipo] = item
		else:
			result = "bolsa" if _to_bag(item) else "cheia"
	else:
		eq[tipo] = item
	_save()
	changed.emit()
	return result

## Põe direto na bolsa (compra da loja). Devolve false se a bolsa estiver cheia.
func add_to_bag(item: Dictionary) -> bool:
	item = sanitize(item)
	if item.is_empty() or not _to_bag(item):
		return false
	_save()
	changed.emit()
	return true

func _to_bag(item: Dictionary) -> bool:
	if _bag.size() >= BAG_SIZE:
		return false
	_bag.append(item)
	return true

## Veste a peça da bolsa (a que estava vestida volta pra bolsa).
func equip_from_bag(character_id: String, index: int) -> void:
	if index < 0 or index >= _bag.size():
		return
	var item: Dictionary = _bag[index]
	if not can_equip(character_id, item):
		return
	_bag.remove_at(index)
	item = adapt(character_id, item)
	var eq := equipped(character_id)
	var cur := occupant(character_id, item["tipo"])
	if not cur.is_empty():
		_bag.insert(index, cur) # a que estava vestida (ou a arma/luva rival) volta pra bolsa
		eq.erase(cur["tipo"])
	eq[item["tipo"]] = item
	_save()
	changed.emit()

func unequip(character_id: String, tipo: String) -> void:
	var eq := equipped(character_id)
	if eq.has(tipo) and _bag.size() < BAG_SIZE:
		_bag.append(eq[tipo])
		eq.erase(tipo)
		_save()
		changed.emit()

func discard(index: int) -> void:
	if index >= 0 and index < _bag.size():
		_bag.remove_at(index)
		_save()
		changed.emit()

# ---------- Efeitos ----------

## Soma de um atributo em todas as peças vestidas (já com o limite).
func stat(character_id: String, s: String) -> float:
	var total := 0.0
	for tipo in equipped(character_id):
		total += float(equipped(character_id)[tipo]["stats"].get(s, 0.0))
	return min(total, float(LIMITES.get(s, 1.0)))

static func stat_text(s: String, value: float) -> String:
	if STATS[s]["pct"]:
		return "+%d%% %s" % [int(round(value * 100)), STATS[s]["nome"]]
	return "+%d %s" % [int(value), STATS[s]["nome"]]

static func describe(item: Dictionary) -> String:
	var parts := []
	for s in item.get("stats", {}):
		parts.append(stat_text(s, item["stats"][s]))
	var text := ", ".join(parts)
	if item.has("efeito"):
		text += ". " + effect_text(str(item["efeito"]))
	return text

static func full_name(item: Dictionary) -> String:
	return "%s (%s)" % [item.get("nome", "?"), RARIDADES[item["raridade"]]["nome"]]

func has_items() -> bool:
	if not _bag.is_empty():
		return true
	for c in _equipped:
		if not _equipped[c].is_empty():
			return true
	return false

# ---------- Save ----------

func _save() -> void:
	Data.save_json(SAVE_PATH, {"vestidos": _equipped, "bolsa": _bag})

func _load() -> void:
	_equipped = {}
	_bag = []
	var data = Data.load_json(SAVE_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		return
	var tirados := [] # peças que o herói não pode mais vestir: entram depois da bolsa salva (não se perdem)
	var vest = data.get("vestidos", {})
	if typeof(vest) == TYPE_DICTIONARY:
		for c in vest:
			if not Data.CHARACTERS.has(c) or typeof(vest[c]) != TYPE_DICTIONARY:
				continue
			_equipped[c] = {}
			for tipo in vest[c]:
				var item := sanitize(vest[c][tipo])
				if not item.is_empty() and item["tipo"] == tipo:
					_equipped[c][tipo] = item
			# saves antigos podiam ter arma E luva: fica a melhor, a outra vai pra bolsa
			if _equipped[c].has("arma") and _equipped[c].has("luva"):
				var worse := "luva" if score(_equipped[c]["arma"]) >= score(_equipped[c]["luva"]) else "arma"
				tirados.append(_equipped[c][worse])
				_equipped[c].erase(worse)
			# arma própria: a luva vestida vai pra bolsa e a arma vira alto-falante/raquete
			if c in SO_LUVA and _equipped[c].has("arma"):
				tirados.append(_equipped[c]["arma"])
				_equipped[c].erase("arma")
			if ARMA_PROPRIA.has(c):
				if _equipped[c].has("luva"):
					tirados.append(_equipped[c]["luva"])
					_equipped[c].erase("luva")
				if _equipped[c].has("arma"):
					_equipped[c]["arma"] = adapt(c, _equipped[c]["arma"])
	var b = data.get("bolsa", [])
	if typeof(b) == TYPE_ARRAY:
		for raw in b:
			var item := sanitize(raw)
			if not item.is_empty() and _bag.size() < BAG_SIZE:
				_bag.append(item)
	_bag.append_array(tirados) # (pode passar do limite: nada some na migração)

## Só para os testes: começa do zero.
func reset_for_tests() -> void:
	_equipped = {}
	_bag = []
