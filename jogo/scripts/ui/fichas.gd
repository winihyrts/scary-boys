extends RefCounted
## Textos e números das telas de menu: ficha de cada personagem e o mapa do mundo.

## Classes dos personagens: Tanque segura a porrada, Dano derruba rápido, Controlador controla a luta e ajuda o grupo.
const CLASSES := ["tanque", "dano", "controlador"]
const CLASSE_NOME := {"tanque": "Tanque", "dano": "Dano", "controlador": "Controlador"}
const CLASSE_COR := {"tanque": Color(0.35, 0.7, 0.95), "dano": Color(0.95, 0.4, 0.3), "controlador": Color(0.7, 0.5, 0.95)}

static func classe(id: String) -> String:
	return str(HEROIS.get(id, {}).get("classe", "controlador"))

## Personagens de uma classe, na ordem do jogo.
static func da_classe(c: String) -> Array:
	return Data.CHARACTER_ORDER.filter(func(id): return classe(id) == c)

## Ficha dos personagens. Barras de 1 a 5 (a vida vem da progressão de verdade).
const HEROIS := {
	"devorador": {"classe": "tanque", "papel": "Tanque · Corpo a corpo", "dano": 3, "velocidade": 2, "alcance": 1, "dificuldade": 2,
		"historia": "Come de tudo e fica mais forte a cada mordida. Quanto mais comida, maior (e mais perigoso) ele fica. É quem segura a porrada pro grupo."},
	"palito": {"classe": "dano", "papel": "Dano · Assassino ágil", "dano": 4, "velocidade": 5, "alcance": 1, "dificuldade": 4,
		"historia": "Magro feito um palito e rápido feito um fantasma. Tem pouca vida, mas some na frente dos monstros e rasga tudo com as unhas."},
	"tatame": {"classe": "tanque", "papel": "Tanque · Lutador", "dano": 3, "velocidade": 2, "alcance": 1, "dificuldade": 3,
		"historia": "Faixa preta que resolve tudo no chão: agarra, derruba e finaliza qualquer um, até chefe. Leva menos dano que os outros."},
	"eclipse": {"classe": "controlador", "papel": "Controlador · Sombras", "dano": 5, "velocidade": 4, "alcance": 1, "dificuldade": 4,
		"historia": "Vive no escuro. Salta pelas sombras, aparece atrás dos monstros e apaga a luz pra deixar todo mundo cego."},
	"raquetador": {"classe": "dano", "papel": "Dano · Atirador de longe", "dano": 3, "velocidade": 3, "alcance": 5, "dificuldade": 2,
		"historia": "Joga de fora da confusão: bolinhas de tênis que quicam de monstro em monstro. Bom pra quem está começando."},
	"joelho": {"classe": "tanque", "papel": "Tanque · Investida", "dano": 4, "velocidade": 2, "alcance": 2, "dificuldade": 3,
		"historia": "Um joelho de titânio com mola. Rola pra carregar, atropela no arranque e cai do céu numa joelhada orbital."},
	"prompt": {"classe": "controlador", "papel": "Controlador · Desenhos", "dano": 2, "velocidade": 3, "alcance": 3, "dificuldade": 4,
		"historia": "Desenha cópias tortas dos monstros pra brigar do lado dele. Quanto mais desenho na tela, melhor."},
	"elimar": {"classe": "controlador", "papel": "Controlador · Suporte e cura", "dano": 2, "velocidade": 3, "alcance": 4, "dificuldade": 2,
		"historia": "O garçom do grupo: a comida que ele pega cura os amigos, e cada shake tem um efeito diferente."},
	"mister": {"classe": "controlador", "papel": "Controlador · Seguidores", "dano": 3, "velocidade": 3, "alcance": 2, "dificuldade": 3,
		"historia": "Monstro que ele derrota vira fã e passa a seguir ele. Com a galera toda junta, vira escudo."},
	"ceo": {"classe": "dano", "papel": "Dano · Apostador", "dano": 4, "velocidade": 3, "alcance": 4, "dificuldade": 4,
		"historia": "Vitor, o CEO das Apostas: de terno, maleta e relógio dourado, transforma cada acerto em lucro. Junta Moedas de Capital derrotando monstros e gasta em fichas, marcas e na mesa da casa."},
}

## Retrato no elenco.png (3 x 3).
const ELENCO := ["eclipse", "palito", "devorador", "tatame", "prompt", "joelho", "raquetador", "mister", "elimar"]

static func portrait(id: String) -> Texture2D:
	var custom := "res://assets/ui/retratos/%s.png" % id
	if ResourceLoader.exists(custom):
		return load(custom)
	var idx := ELENCO.find(id)
	if idx < 0:
		return null
	var pic := AtlasTexture.new()
	pic.atlas = preload("res://assets/ui/elenco.png")
	pic.region = Rect2((idx % 3) * 418 + 31, int(idx / 3) * 418 + 6, 356, 356)
	return pic

## Mapa do mundo: posição de cada capítulo (0..1 dentro do mapa), bioma e cores.
const MUNDO := {
	"cap1": {"pos": Vector2(0.11, 0.57), "bioma": "Masmorra de pedra", "cor": Color("8d8a96"), "icone": "castelo", "nivel": 1},
	"cap2": {"pos": Vector2(0.81, 0.70), "bioma": "Catacumbas alagadas", "cor": Color("3fa58f"), "icone": "pantano", "nivel": 3},
	"cap3": {"pos": Vector2(0.37, 0.62), "bioma": "Forjas em brasa", "cor": Color("d2552a"), "icone": "vulcao", "nivel": 6},
	"cap4": {"pos": Vector2(0.27, 0.23), "bioma": "Minas congeladas", "cor": Color("8fc4f0"), "icone": "montanha", "nivel": 9},
	"cap5": {"pos": Vector2(0.50, 0.40), "bioma": "Coração sombrio", "cor": Color("9a5ee0"), "icone": "nucleo", "nivel": 12},
	"cap6": {"pos": Vector2(0.58, 0.14), "bioma": "Cemitério sem fim", "cor": Color("6f8a74"), "icone": "cemiterio", "nivel": 15},
	"ilha1_ato1": {"pos": Vector2(0.20, 0.82), "bioma": "Ilha da Fome · porto, vila e campos", "cor": Color("e0b46a"), "icone": "praia", "nivel": 2},
	"ilha2_ato1": {"pos": Vector2(0.66, 0.86), "bioma": "Ilha do Rascunho · vila, bosque e oficinas", "cor": Color("c99bd8"), "icone": "praia", "nivel": 4},
	"cap8": {"pos": Vector2(0.88, 0.33), "bioma": "Floresta da competição", "cor": Color("4f9a4a"), "icone": "floresta", "nivel": 21},
}

static func mundo(chapter: Dictionary, index: int) -> Dictionary:
	var info: Dictionary = MUNDO.get(chapter.get("id", ""), {})
	if info.is_empty():
		# Capítulo novo sem lugar no mapa: vai pra uma posição em espiral
		var a := index * 1.1
		info = {"pos": Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * 0.3, "bioma": "Terra desconhecida",
			"cor": Color("a0a0a0"), "icone": "castelo", "nivel": 1 + index * 3}
	return info

## Quantos monstros de cada tipo tem no mapa do capítulo (lendo as letras do mapa).
static func monstros(chapter: Dictionary) -> Array:
	if chapter.has("terreno"):
		# mapa aberto: as letras são terreno; os monstros vêm da lista da missão
		var c := {}
		for m in chapter.get("missao", {}).get("inimigos", []):
			c[str(m["tipo"])] = int(c.get(str(m["tipo"]), 0)) + int(m.get("bando", 1))
		var l := []
		for k in c:
			l.append([k, c[k]])
		l.sort_custom(func(a, b): return a[1] > b[1])
		return l
	var symbols: Dictionary = preload("res://scripts/world.gd").MONSTER_SYMBOLS
	var bando: Dictionary = preload("res://scripts/world.gd").BANDO
	var counts := {}
	for row in chapter.get("mapa", []):
		for ch in str(row):
			if symbols.has(ch):
				var kind: String = symbols[ch]
				counts[kind] = counts.get(kind, 0) + int(bando.get(kind, 1))
	var list := []
	for kind in counts:
		list.append([kind, counts[kind]])
	list.sort_custom(func(a, b): return a[1] > b[1])
	return list

static func monster_name(kind: String) -> String:
	var types: Dictionary = preload("res://scripts/enemy.gd").TYPES
	return str(types.get(kind, {}).get("nome", kind.capitalize()))

## 1 a 5 caveiras a partir da dificuldade do capítulo (1,0 até 3,0).
static func caveiras(chapter: Dictionary) -> int:
	var d := float(chapter.get("dificuldade", 1.0))
	return clampi(int(round(1.0 + (d - 1.0) * 2.0)), 1, 5)
