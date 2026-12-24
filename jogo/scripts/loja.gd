extends RefCounted
## Loja diária: UMA peça de cada tipo (arma, luva, pulseira, armadura, escudo, bota, colar).
## A raridade de cada peça é sorteada com as chances de CHANCES. As ofertas são as mesmas
## o dia inteiro e mudam à meia-noite (hora do computador). Compra com Moedas Fantasmagóricas; a peça vai pra bolsa.

## Chance de cada raridade aparecer (em %). PROVISÓRIO: os números finais serão definidos depois.
const CHANCES := {"comum": 50.0, "raro": 30.0, "epico": 15.0, "lendario": 5.0}
## Preço base por raridade (sobe um pouco conforme o progresso, junto com a força das peças).
const PRECO := {"comum": 40, "raro": 100, "epico": 220, "lendario": 450}
const PRECO_POR_TIER := 0.25

## Dia de hoje no computador ("2026-12-24"): é ele que troca as ofertas.
static func today() -> String:
	return Time.get_date_string_from_system()

## Segundos até a próxima meia-noite.
static func seconds_to_reset() -> int:
	var t := Time.get_time_dict_from_system()
	return 86400 - (int(t["hour"]) * 3600 + int(t["minute"]) * 60 + int(t["second"]))

static func reset_text() -> String:
	var s := seconds_to_reset()
	return "%dh %02dmin" % [s / 3600, (s % 3600) / 60]

## Força das peças: acompanha quantos capítulos o jogador já venceu.
static func tier() -> int:
	return clampi(Data.completed.size(), 0, 7)

static func price(raridade: String) -> int:
	return int(round(PRECO[raridade] * (1.0 + PRECO_POR_TIER * tier())))

## Sorteia a raridade com as chances de CHANCES (r entre 0 e 1).
static func roll_rarity(r: float) -> String:
	var total := 0.0
	for k in CHANCES:
		total += float(CHANCES[k])
	var acc := 0.0
	for k in CHANCES:
		acc += float(CHANCES[k]) / total
		if r < acc:
			return k
	return CHANCES.keys()[-1]

## Oferta de hoje de um tipo: {id, item, preco, comprado}. Mesmo dia = mesma peça.
static func offer(tipo: String) -> Dictionary:
	_check_day()
	var id := "%s:%s" % [today(), tipo]
	seed(hash(id))
	var rar := roll_rarity(randf())
	var item := Itens.make(tipo, rar, tier())
	randomize()
	return {"id": id, "item": item, "preco": price(rar), "comprado": id in Data.loja_comprados}

## Todas as ofertas de hoje: uma de cada tipo, na ordem do equipamento.
static func offers() -> Array:
	return Itens.ORDEM.map(func(t): return offer(t))

## Compra: "ok", "comprado" (já levou hoje), "moedas" (falta dinheiro) ou "bolsa" (bolsa cheia).
static func buy(offer: Dictionary) -> String:
	_check_day()
	if offer["id"] in Data.loja_comprados:
		return "comprado"
	if Data.moedas < int(offer["preco"]):
		return "moedas"
	if Itens.bag().size() >= Itens.BAG_SIZE:
		return "bolsa"
	Itens.add_to_bag(offer["item"])
	Data.loja_comprados.append(offer["id"])
	Data.add_moedas(-int(offer["preco"])) # salva o progresso junto
	return "ok"

## Virou o dia: as compras de ontem não contam mais.
static func _check_day() -> void:
	if Data.loja_dia != today():
		Data.loja_dia = today()
		Data.loja_comprados = []
