extends RefCounted
## CEO das Apostas (Vitor): as 13 habilidades do kit (PDF "CEO das Apostas - Kit Completo").
## Toda habilidade custa Moedas de Capital (passiva "A Casa Sempre Ganha", até 12).
## A lógica roda em scripts/kits/ceo.gd; aqui ficam só os textos e números que os menus usam.

const PERSONAGEM := "ceo"
const MAX_MOEDAS := 12
const MOEDAS_INICIO := 3

## id → nome, categoria, custo em moedas, recarga, ícone [desenho, cor], descrição, forte (usa a animação de especial).
const LISTA := {
	"c_ceo_01": {"nome": "Aposta Alta", "cat": "dano", "custo": 4, "cd": 10.0, "icone": ["moeda", Color(1, 0.82, 0.2)],
		"desc": "Lança uma ficha dourada (até 9 m): 7 de dano. Se você acertar o mesmo monstro de novo em até 3 s, a aposta fecha e dá mais 4."},
	"c_ceo_02": {"nome": "Lucro em Cascata", "cat": "dano", "custo": 5, "cd": 16.0, "icone": ["onda", Color(1, 0.8, 0.25)],
		"desc": "Três pulsos de 2,5 m onde você mira (até 6 m), 3 de dano cada. Se o 3º acertar, ganha 1 ficha (até 3): cada uma dá +1 no próximo ataque básico."},
	"c_ceo_03": {"nome": "Cotação Turbinada", "cat": "dano", "custo": 2, "cd": 8.0, "icone": ["seta", Color(0.4, 1, 0.5)],
		"desc": "Dispara uma ficha reta (8 m): 6 de dano em quem estiver no caminho, +2 se o monstro estiver marcado pelo CEO."},
	"c_ceo_04": {"nome": "Ficha Premiada", "cat": "dano", "custo": 3, "cd": 12.0, "icone": ["bola", Color(1, 0.75, 0.2)],
		"desc": "Arremessa uma ficha (até 7 m): 6,5 de dano. Se o monstro morrer em até 4 s, a ficha volta e tira 2 s da recarga de outra habilidade."},
	"c_ceo_05": {"nome": "Margem de Lucro", "cat": "dano", "custo": 2, "cd": 10.0, "icone": ["garra", Color(0.95, 0.75, 0.3)],
		"desc": "Golpe de maleta na frente (2 m): 5 de dano. Se acertar 2 ou mais, o próximo ataque básico em até 5 s dá +1,5."},
	"c_ceo_06": {"nome": "A Casa Sempre Lucra", "cat": "dano", "custo": 8, "cd": 30.0, "forte": true, "icone": ["estrela", Color(1, 0.85, 0.2)],
		"desc": "Põe a mesa da casa (até 7 m, raio 4 m) por 8 s: os monstros ficam lentos e marcados. Cada golpe seu num marcado vale 1 ficha (até 5). No fim, cada marca explode: 2 + 1,5 por ficha. Você ganha 8 de escudo por 6 s."},
	"c_ceo_07": {"nome": "Seguro da Casa", "cat": "defesa", "custo": 4, "cd": 18.0, "icone": ["escudo", Color(1, 0.85, 0.3)],
		"desc": "Escudo de 10 por 4 s. Se ele segurar dano, a próxima ficha que você acertar em até 3 s dá +2."},
	"c_ceo_08": {"nome": "Caixa-Forte", "cat": "defesa", "custo": 3, "cd": 14.0, "icone": ["escudo", Color(0.35, 0.8, 0.45)],
		"desc": "Por 1,2 s leva 60% menos dano de frente e não é empurrado. No fim solta uma onda de 1,5 m: 3 de dano."},
	"c_ceo_09": {"nome": "Hedge de Emergência", "cat": "defesa", "custo": 2, "cd": 20.0, "icone": ["rolar", Color(0.5, 1, 0.6)],
		"desc": "Passo rápido de até 3 m pra onde mira e leva 25% menos dano por 2 s."},
	"c_ceo_10": {"nome": "Mesa de Cotação", "cat": "controle", "custo": 4, "cd": 18.0, "icone": ["buff", Color(0.35, 0.9, 0.45)],
		"desc": "Coloca uma mesa (até 6 m) por 5 s, raio de 3 m: monstros nela ficam lentos (chefes, menos)."},
	"c_ceo_11": {"nome": "Contrato de Dívida", "cat": "controle", "custo": 2, "cd": 13.0, "icone": ["rabisco", Color(1, 0.8, 0.3)],
		"desc": "Marca um monstro (até 8 m) por 4 s: todo mundo bate mais forte nele, e o seu próximo golpe nele dá +3 e cobra a dívida."},
	"c_ceo_12": {"nome": "Leilão de Alvos", "cat": "controle", "custo": 4, "cd": 22.0, "icone": ["onda", Color(0.95, 0.65, 0.2)],
		"desc": "Monstros a até 4 m largam o que estão fazendo e vêm atrás de você por 1,5 s (chefes não)."},
	"c_ceo_13": {"nome": "Saldo Congelado", "cat": "controle", "custo": 3, "cd": 16.0, "icone": ["gelo", Color(0.55, 0.95, 0.75)],
		"desc": "Joga uma ficha (até 7 m) que congela o saldo numa zona de 2,5 m por 3,5 s: quem entra fica lento por 2 s (uma vez por uso)."},
}

static func is_ceo(id: String) -> bool:
	return LISTA.has(id)

static func ids() -> Array:
	return LISTA.keys()

static func nome(id: String) -> String:
	return str(LISTA.get(id, {}).get("nome", id))

static func desc(id: String) -> String:
	var e: Dictionary = LISTA.get(id, {})
	return "Custa %d moedas. %s" % [int(e.get("custo", 0)), str(e.get("desc", ""))]

static func custo(id: String) -> int:
	return int(LISTA.get(id, {}).get("custo", 0))

static func cd_total(id: String) -> float:
	return float(LISTA.get(id, {}).get("cd", 10.0))

static func categoria(id: String) -> String:
	return str(LISTA.get(id, {}).get("cat", ""))

static func forte(id: String) -> bool:
	return bool(LISTA.get(id, {}).get("forte", false))

static func icone(id: String) -> Array:
	return LISTA.get(id, {}).get("icone", ["moeda", Color(1, 0.82, 0.2)]) + [id]

## Moedas por monstro derrotado: nada, 1, 2 ou 3 (3 é a mais difícil). A sorte empurra pra cima.
## Sem sorte: nada 35% · 1 moeda 40% · 2 moedas 18% · 3 moedas 7%.
const DROP := [[0.93, 3], [0.75, 2], [0.35, 1]]
const SORTE_BASE := 0.05 # o CEO já nasce com sorte (Sorte Alta na ficha)

static func drop_roll(sorte: float, r: float) -> int:
	var v := r + (SORTE_BASE + clampf(sorte, 0.0, 1.0)) * 0.5
	for d in DROP:
		if v >= float(d[0]):
			return int(d[1])
	return 0
