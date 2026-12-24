extends Node
## Estatísticas de cada personagem (salvas neste computador, em user://estatisticas.json).
## Cada jogador conta só o que o SEU personagem fez; o anfitrião avisa as mortes e os chefes.

const SAVE_PATH := "user://estatisticas.json"

## id → [nome, formato]. Formato: "tempo" (segundos), "int" ou "dano" (arredonda).
const CAMPOS := {
	"tempo": ["Tempo jogado", "tempo"],
	"partidas": ["Partidas", "int"],
	"vitorias": ["Capítulos vencidos", "int"],
	"abates": ["Monstros derrotados", "int"],
	"chefes": ["Chefes derrotados", "int"],
	"dano_causado": ["Dano causado", "dano"],
	"maior_golpe": ["Maior golpe", "dano"],
	"dano_recebido": ["Dano recebido", "dano"],
	"quedas": ["Vezes caído", "int"],
	"levantou": ["Vezes que levantou de novo", "int"],
	"habilidades": ["Habilidades usadas", "int"],
	"comida": ["Comidas comidas", "int"],
	"itens": ["Itens encontrados", "int"],
}
const ORDEM := ["tempo", "partidas", "vitorias", "abates", "chefes", "dano_causado", "maior_golpe",
	"dano_recebido", "quedas", "levantou", "habilidades", "comida", "itens"]
const MAXIMOS := ["maior_golpe"] # guardam o recorde, não a soma

var _data := {} # character_id → {campo: valor}
var _abates_tipo := {} # character_id → {tipo de monstro: quantos}
var _dirty := false
var _save_t := 0.0

func _ready() -> void:
	var parsed = Data.load_json(SAVE_PATH)
	if parsed is Dictionary:
		for id in parsed.get("personagens", {}):
			var src = parsed["personagens"][id]
			if src is Dictionary:
				for k in ORDEM:
					if src.has(k):
						of(id)[k] = max(0.0, float(src[k]))
		var tipos = parsed.get("abates_tipo", {})
		if tipos is Dictionary:
			for id in tipos:
				if tipos[id] is Dictionary:
					_abates_tipo[id] = {}
					for t in tipos[id]:
						_abates_tipo[id][str(t)] = max(0, int(tipos[id][t]))

func _process(delta: float) -> void:
	if _dirty:
		_save_t -= delta
		if _save_t <= 0.0:
			save_now()

func of(character_id: String) -> Dictionary:
	if not _data.has(character_id):
		_data[character_id] = {}
	for k in ORDEM:
		if not _data[character_id].has(k):
			_data[character_id][k] = 0.0
	return _data[character_id]

func add(character_id: String, campo: String, amount: float = 1.0) -> void:
	if character_id == "" or not CAMPOS.has(campo) or amount <= 0.0:
		return
	if Net.in_camp:
		return # Santuário da SB é treino: nada conta (dano, golpes, habilidades, bonecos...)
	var d := of(character_id)
	if campo in MAXIMOS:
		d[campo] = max(float(d[campo]), amount)
	else:
		d[campo] = float(d[campo]) + amount
	_mark()

func kill(character_id: String, kind: String) -> void:
	if Net.in_camp or kind == "boneco":
		return
	add(character_id, "abates")
	if not _abates_tipo.has(character_id):
		_abates_tipo[character_id] = {}
	_abates_tipo[character_id][kind] = int(_abates_tipo[character_id].get(kind, 0)) + 1

func value(character_id: String, campo: String) -> float:
	return float(of(character_id).get(campo, 0.0))

## Soma de todos os personagens (o recorde pega o maior).
func total(campo: String) -> float:
	var t := 0.0
	for id in _data:
		t = max(t, value(id, campo)) if campo in MAXIMOS else t + value(id, campo)
	return t

## Monstro que esse personagem mais derrotou: [tipo, quantos] (ou ["", 0]).
func favorite_kill(character_id: String) -> Array:
	var best := ["", 0]
	var src: Dictionary = {}
	if character_id == "":
		for id in _abates_tipo:
			for t in _abates_tipo[id]:
				src[t] = int(src.get(t, 0)) + int(_abates_tipo[id][t])
	else:
		src = _abates_tipo.get(character_id, {})
	for t in src:
		if int(src[t]) > int(best[1]):
			best = [t, int(src[t])]
	return best

static func format(campo: String, v: float) -> String:
	match str(CAMPOS[campo][1]):
		"tempo":
			var s := int(v)
			if s >= 3600:
				return "%dh %02dmin" % [s / 3600, (s % 3600) / 60]
			return "%dmin" % (s / 60) # só minutos, sem segundos
		_:
			var n := int(round(v))
			if n >= 1000000:
				return "%.1fM" % (n / 1000000.0)
			if n >= 10000:
				return "%.1fk" % (n / 1000.0)
			return str(n)

func reset_for_tests() -> void:
	_data = {}
	_abates_tipo = {}
	_dirty = false

func _mark() -> void:
	if not _dirty:
		_dirty = true
		_save_t = 5.0 # junta várias mudanças num salvamento só

func save_now() -> void:
	_dirty = false
	Data.save_json(SAVE_PATH, {"personagens": _data, "abates_tipo": _abates_tipo})

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if _dirty:
			save_now()
