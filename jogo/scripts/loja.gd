extends RefCounted
## Loja diária: uma vitrine para cada tipo de item (arma, luva, pulseira, armadura, escudo, bota, colar).
## Cada vitrine tem uma peça de cada raridade (comum, rara, épica, lendária). As ofertas são as mesmas
## o dia inteiro e mudam à meia-noite (hora do computador). Compra com Moedas Fantasmagóricas; a peça vai pra bolsa.

const RARIDADES := ["comum", "raro", "epico", "lendario"]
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

## Ofertas de hoje para um tipo: [{id, item, preco, comprado}]. Mesmo dia = mesmas peças.
static func offers(tipo: String) -> Array:
	_check_day()
	var out := []
	var day := today()
	for r in RARIDADES:
		var id := "%s:%s:%s" % [day, tipo, r]
		seed(hash(id))
		var item := Itens.make(tipo, r, tier())
		randomize()
		out.append({"id": id, "item": item, "preco": price(r), "comprado": id in Data.loja_comprados})
	return out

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
