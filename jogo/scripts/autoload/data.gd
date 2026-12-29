extends Node
## Dados do jogo: personagens, capítulos, controles, nome do jogador e progresso salvo.

const CONFIG_PATH := "user://config.cfg"
const PROGRESS_PATH := "user://progresso.json"
const CHAPTERS_PATH := "res://data/capitulos.json"

## Os nove Scary Boys. "jogavel" = já tem poderes nesta versão.
## Números de cada poder ficam no script do kit (scripts/kits).
const CHARACTERS := {
	"devorador": {
		"nome": "O Devorador", "cor": Color(0.93, 0.47, 0.16), "cor2": Color(0.45, 0.08, 0.15), "jogavel": true,
		"passiva": "Fome de Poder",
		"passiva_desc": "Comida dá cargas sem limite: +5% de dano cada (o tamanho para em +50%). Após 20 s sem comer, perde uma a cada 5 s.",
		"tecnica": "Barrigada", "tecnica_desc": "Gasta 2 cargas e avança 5 m atropelando: 7 de dano. Quem sobrevive voa 4 m pra trás; se bater na parede, fica tonto 1,5 s e leva mais 6.",
		"especial": "Rodízio Infinito", "especial_desc": "Gasta 6 cargas: vira gigante por 10 s e dá barrigadas no chão que fazem tudo tremer.",
	},
	"palito": {
		"nome": "Palito Fantasma", "cor": Color(0.35, 0.85, 0.9), "cor2": Color(0.95, 0.92, 0.82), "jogavel": true,
		"passiva": "Unha Retrátil",
		"passiva_desc": "Leve e rápido, com esquiva dupla. Ao apanhar, abre as garras por 6 s: soco mais forte e sangramento.",
		"tecnica": "De Perfil", "tecnica_desc": "Some por até 5 s e os monstros perdem você de vista.",
		"especial": "Manicure Atrasada", "especial_desc": "Com garras abertas, some e dá três cortes num alvo próximo.",
	},
	"tatame": {
		"nome": "Mestre do Tatame", "cor": Color(0.95, 0.95, 0.95), "cor2": Color(0.1, 0.1, 0.1), "jogavel": true,
		"passiva": "Faixa Preta",
		"passiva_desc": "Leva 15% menos dano. A cada 3 golpes, uma raspagem: +50% de dano e deixa o monstro tonto.",
		"tecnica": "Queda", "tecnica_desc": "Agarra o monstro da frente e joga por cima do ombro (quem estiver onde ele cair também leva).",
		"especial": "Finalização", "especial_desc": "Agarra e segura um monstro (até chefe) por 3 s: 6 golpes, e ninguém te machuca enquanto isso.",
	},
	"eclipse": {
		"nome": "Eclipse", "cor": Color(0.5, 0.3, 0.85), "cor2": Color(0.15, 0.2, 0.5), "jogavel": true,
		"passiva": "Olhos da Noite",
		"passiva_desc": "Lâmina de sombra rápida. Golpe pelas costas do monstro dá +60% de dano.",
		"tecnica": "Passo Sombrio", "tecnica_desc": "Salta até 8 m pra onde mira. A sombra que fica pra trás explode, e o próximo golpe conta como pelas costas.",
		"especial": "Apagão", "especial_desc": "Apaga a luz num raio de 7 m por 8 s: monstros ficam lentos e cegos, todo mundo bate +20% e o Passo Sombrio quase não tem recarga.",
	},
	"raquetador": {
		"nome": "Raquetador", "cor": Color(0.7, 0.95, 0.25), "cor2": Color(1, 1, 1), "jogavel": true,
		"passiva": "Topspin",
		"passiva_desc": "Ataca de longe com bolinhas de tênis. Cada bolinha que acerta quica em mais um monstro.",
		"tecnica": "Saque Ace", "tecnica_desc": "Saque fortíssimo que atravessa todos os monstros na linha.",
		"especial": "Rally Infinito", "especial_desc": "Por 8 s: bate duas vezes mais rápido, +20% de dano, e as bolinhas quicam 3 vezes.",
	},
	"joelho": {
		"nome": "Joelho de Titânio", "cor": Color(0.65, 0.68, 0.72), "cor2": Color(0.95, 0.8, 0.15), "jogavel": true,
		"passiva": "Mola Mecânica",
		"passiva_desc": "Leva 10% menos dano. Rolar carrega a mola: o próximo golpe vira joelhada voadora (dano dobrado e tonteia).",
		"tecnica": "Arranque", "tecnica_desc": "Dispara 6 m pra frente atropelando os monstros (8 m e mais dano com a mola).",
		"especial": "Joelhada Orbital", "especial_desc": "Sobe aos céus e cai onde mirou: 25 de dano no centro e 10 até 4,5 m. No ar, nada te acerta.",
	},
	"prompt": {
		"nome": "Prompt Supremo", "cor": Color(0.9, 0.25, 0.75), "cor2": Color(0.2, 0.85, 0.8), "jogavel": true,
		"passiva": "Banco de Referências",
		"passiva_desc": "O último monstro que você acerta vira o modelo dos desenhos. A cada 5 golpes, um rascunho grátis aparece do seu lado.",
		"tecnica": "Faz Eu de Novo", "tecnica_desc": "Desenha uma cópia torta do monstro de referência: ela chama a atenção dos monstros por 8 s e dá tapinhas.",
		"especial": "Erro de Anatomia", "especial_desc": "Três desenhos com mãos demais caçam os monstros por 10 s. Ninguém consegue acertar neles.",
	},
	"elimar": {
		"nome": "Elimar Gonzalez", "cor": Color(1.0, 0.5, 0.42), "cor2": Color(0.3, 0.75, 0.35), "jogavel": true,
		"passiva": "Garçom da Casa",
		"passiva_desc": "Comida que você pega cura também os amigos perto. O Shake da Casa alterna as receitas: maçã, melancia e batida amarga.",
		"tecnica": "Shake da Casa", "tecnica_desc": "Arremessa o shake da vez: maçã cura, melancia acelera e fortalece os amigos, a amarga envenena os monstros.",
		"especial": "Open Bar", "especial_desc": "Abre o bar por 8 s: a cada segundo cai uma rodada sorteada (cura, velocidade ou amarga nos monstros).",
	},
	"mister": {
		"nome": "Mister do Sexo", "cor": Color(0.95, 0.78, 0.2), "cor2": Color(0.45, 0.2, 0.6), "jogavel": true,
		"passiva": "Autoridade no Assunto",
		"passiva_desc": "Não bate na mão: fala no alto-falante e solta ondas sonoras em cone (o 3º da sequência é um grito mais longe e mais forte). Monstro que morre logo depois de levar a onda vira seguidor (até 10). Cada seguidor dá +3% de dano.",
		"tecnica": "Aula Grátis", "tecnica_desc": "Finca uma placa que atrai os monstros por 5 s e explode em Promoção Relâmpago no fim.",
		"especial": "Arrasta Pra Cima", "especial_desc": "Ergue os monstros em volta (ficam presos no ar) e transforma os seguidores em escudo.",
	},
	"ceo": {
		"nome": "CEO das Apostas", "cor": Color(1.0, 0.82, 0.2), "cor2": Color(0.12, 0.48, 0.23), "jogavel": true,
		"passiva": "A Casa Sempre Ganha",
		"passiva_desc": "Começa a fase com 3 Moedas de Capital (máx. 12). A cada 3 ataques básicos que acertam, +1. Monstro derrotado dá nada, 1, 2 ou 3 moedas (a sorte ajuda). Todo ganho tem 20% de chance de +1. Toda habilidade custa moedas.",
		"tecnica": "Aposta Alta", "tecnica_desc": "Lança uma ficha dourada (até 9 m): 7 de dano. Acertou de novo em até 3 s? A aposta fecha: +4.",
		"especial": "A Casa Sempre Lucra", "especial_desc": "Mesa da casa por 8 s: monstros lentos e marcados, cada golpe seu vale ficha e no fim as marcas explodem.",
	},
}

const CHARACTER_ORDER := ["devorador", "palito", "tatame", "eclipse", "raquetador", "joelho", "prompt", "elimar", "mister", "ceo"]

var player_name := "Jogador"
var last_ip := "127.0.0.1"
var vol_efeitos := 1.0
var vol_musica := 0.7
var tutorial := true ## guia do Capítulo 1 (liga/desliga no mapa)
var qualidade_grafica := 1 ## 0 baixo, 1 médio, 2 alto (Configurações > Vídeo)
var minimapa_redondo := false ## formato do minimapa do mapa aberto (Configurações > Jogo)
var last_hero := "palito" ## último herói escolhido no menu
var chapters: Array = []
var completed: Array = []
var atos := {} ## capítulo -> último ato alcançado (Ilha da Fome: quem venceu o Ato 1 recomeça no Ato 2)
var registros: Array = [] ## registros secretos já lidos (ids). Vão virar conquistas na Steam.

func _ready() -> void:
	_setup_inputs()
	_migrate_old_saves()
	_load_config()
	_load_chapters()
	_load_progress()

## Controles (dá para trocar aqui).
func _setup_inputs() -> void:
	_key("mover_cima", [KEY_W, KEY_UP])
	_key("mover_baixo", [KEY_S, KEY_DOWN])
	_key("mover_esquerda", [KEY_A, KEY_LEFT])
	_key("mover_direita", [KEY_D, KEY_RIGHT])
	_key("rolar", [KEY_SPACE])
	_key("tecnica", [KEY_Q])
	_key("especial", [KEY_E])
	_key("habilidade2", [KEY_R])
	_key("pausar", [KEY_ESCAPE])
	_key("melhorias", [KEY_TAB, KEY_U])
	_key("interagir", [KEY_F])
	_key("mapa", [KEY_M])
	if not InputMap.has_action("atacar"):
		InputMap.add_action("atacar")
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("atacar", mouse)

## Teclas que o jogador pode trocar nas Configurações › Controles. O padrão é o de sempre.
const TECLAS_TROCAVEIS := [["tecnica", "Habilidade de Dano"], ["habilidade2", "Habilidade de Defesa"],
	["especial", "Habilidade de Controle"], ["rolar", "Rolar"], ["interagir", "Usar (Santuário)"],
	["melhorias", "Menu do herói (melhorias e itens)"], ["mapa", "Mapa (ilha)"]]
const TECLAS_PADRAO := {"tecnica": [KEY_Q], "habilidade2": [KEY_R], "especial": [KEY_E], "rolar": [KEY_SPACE],
	"interagir": [KEY_F], "melhorias": [KEY_TAB, KEY_U], "mapa": [KEY_M]}
## Teclas que não podem ser usadas (fixas do jogo).
const TECLAS_FIXAS := [KEY_ESCAPE, KEY_F1, KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
const SLOT_ACAO := {"q": "tecnica", "r": "habilidade2", "e": "especial", "rolar": "rolar"}
var teclas := {} ## só as que o jogador trocou: ação -> tecla física

func _apply_key(action: String, keys: Array) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func _apply_custom_keys() -> void:
	for a in TECLAS_PADRAO:
		_apply_key(a, [int(teclas[a])] if teclas.has(a) else TECLAS_PADRAO[a])

## Troca a tecla de uma ação. Se outra ação usava essa tecla, elas trocam de lugar.
## Devolve "" se deu certo ou o motivo se não deu.
func set_key(action: String, keycode: int) -> String:
	if not TECLAS_PADRAO.has(action):
		return "ação desconhecida"
	if keycode in TECLAS_FIXAS:
		return "Essa tecla é fixa do jogo."
	var old := key_code(action)
	for a in TECLAS_PADRAO:
		if a != action and key_code(a) == keycode:
			teclas[a] = old
	teclas[action] = keycode
	for a in teclas.keys():
		if TECLAS_PADRAO[a] == [int(teclas[a])]:
			teclas.erase(a) # voltou ao padrão
	_apply_custom_keys()
	save_config()
	return ""

func reset_keys() -> void:
	teclas = {}
	_apply_custom_keys()
	save_config()

func key_code(action: String) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return int(ev.physical_keycode)
	return 0

## Nome curto da tecla de uma ação, pra mostrar na tela ("Q", "ESPAÇO", "F"...).
func key_name(action: String) -> String:
	return key_label(key_code(action))

func slot_key(slot: String) -> String:
	return key_name(SLOT_ACAO.get(slot, slot))

static func key_label(k: int) -> String:
	match k:
		KEY_SPACE: return "ESPAÇO"
		KEY_TAB: return "TAB"
		KEY_SHIFT: return "SHIFT"
		KEY_CTRL: return "CTRL"
		KEY_ALT: return "ALT"
		KEY_ENTER: return "ENTER"
		KEY_BACKSPACE: return "APAGAR"
		KEY_CAPSLOCK: return "CAPS"
		0: return "?"
	return OS.get_keycode_string(k).to_upper()

func _key(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func character(id: String) -> Dictionary:
	return CHARACTERS.get(id, CHARACTERS["devorador"])

func is_playable(id: String) -> bool:
	return CHARACTERS.has(id) and CHARACTERS[id].get("jogavel", false)

## Acampamento (índice -1): ilha pequena onde o grupo escolhe o mapa, troca de herói, chama amigos e treina.
## Símbolos: S início, 1 mesa de mapas, 2 vestiário, 3 fogueira (chamar amigos), 4 boneco de treino,
## 5 espaço reservado (novidades futuras), 6 totem do treino.
const ACAMPAMENTO_INDEX := -1
const ACAMPAMENTO := {
	"id": "acampamento", "titulo": "Santuário da SB", "acampamento": true, "musica": "menu",
	"ambiente": {"fundo": "8fc9e8", "luz": "fff1d6", "luz_forca": 0.85, "neblina": "cfe6f2", "neblina_densidade": 0.002,
		"sol": "fff0d0", "sol_forca": 1.25, "tochas": "ffc070"},
	"objetivo": "Santuário da SB: chegue perto de algo e aperte [F]",
	"introducao": ["Bem-vindo ao Santuário da SB!", "Mesa de Mapas: escolha a missão. Vestiário: troque de herói.", "Fogueira: chame os amigos. Bonecos: teste suas habilidades."],
	"mapa": [
		"################################################",
		"################################################",
		"####################........####################",
		"###############...............##################",
		"#############..................#################",
		"###########............5.........###############",
		"##########.........................#############",
		"#########.............................##########",
		"########.....1....................2.....########",
		"########..................................######",
		"#######....................................#####",
		"#######.....................................####",
		"#######..............S...S..................####",
		"#######......................................###",
		"#######.5..............3.....................###",
		"#######......................................###",
		"#######..............S...S........6..........###",
		"#######.....................................####",
		"#######.....................................####",
		"#######........................4..4..4.....#####",
		"#######...................................######",
		"########.....5...........................#######",
		"########........................4...4..#########",
		"#########............................###########",
		"#########...........5.......5......#############",
		"##########.......................###############",
		"############...................#################",
		"################################################",
		"################################################",
		"################################################"
	],
}

func chapter(index: int) -> Dictionary:
	if index == ACAMPAMENTO_INDEX:
		return ACAMPAMENTO
	if index < 0 or index >= chapters.size():
		return {}
	return chapters[index]

func _load_chapters() -> void:
	var file := FileAccess.open(CHAPTERS_PATH, FileAccess.READ)
	if file == null:
		push_error("Não achei %s" % CHAPTERS_PATH)
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.has("capitulos"):
		chapters = parsed["capitulos"]
	else:
		push_error("capitulos.json com formato inválido")

func _load_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		player_name = cfg.get_value("jogador", "nome", player_name)
		last_ip = cfg.get_value("rede", "ultimo_ip", last_ip)
		vol_efeitos = float(cfg.get_value("som", "efeitos", vol_efeitos))
		vol_musica = float(cfg.get_value("som", "musica", vol_musica))
		tutorial = bool(cfg.get_value("jogo", "tutorial", tutorial))
		minimapa_redondo = bool(cfg.get_value("jogo", "minimapa_redondo", minimapa_redondo))
		qualidade_grafica = clampi(int(cfg.get_value("video", "qualidade", qualidade_grafica)), 0, 2)
		last_hero = str(cfg.get_value("jogador", "heroi", last_hero))
		teclas = {}
		var t = cfg.get_value("controles", "teclas", {})
		if t is Dictionary:
			for a in t:
				if TECLAS_PADRAO.has(str(a)) and int(t[a]) > 0:
					teclas[str(a)] = int(t[a])
		_apply_custom_keys()

func save_config() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jogador", "nome", player_name)
	cfg.set_value("rede", "ultimo_ip", last_ip)
	cfg.set_value("som", "efeitos", vol_efeitos)
	cfg.set_value("som", "musica", vol_musica)
	cfg.set_value("jogo", "tutorial", tutorial)
	cfg.set_value("jogo", "minimapa_redondo", minimapa_redondo)
	cfg.set_value("video", "qualidade", qualidade_grafica)
	cfg.set_value("jogador", "heroi", last_hero)
	cfg.set_value("controles", "teclas", teclas)
	if not testing():
		cfg.save(CONFIG_PATH)

func _load_progress() -> void:
	var parsed = load_json(PROGRESS_PATH)
	if parsed is Dictionary:
		completed = parsed.get("concluidos", [])
		registros = []
		for r in parsed.get("registros", []):
			registros.append(str(r))
		moedas = maxi(0, int(parsed.get("moedas", 0)))
		atos = parsed.get("atos", {}) if parsed.get("atos", {}) is Dictionary else {}
		vencidas = {}
		var dv = parsed.get("dificuldades", {})
		if dv is Dictionary:
			for k in dv:
				vencidas[str(k)] = clampi(int(dv[k]), 0, DIFICULDADES.size() - 1)
		for cid in completed: # quem já tinha vencido antes das dificuldades venceu no Médio
			if not vencidas.has(str(cid)):
				vencidas[str(cid)] = 0
		var lj = parsed.get("loja", {})
		if lj is Dictionary:
			loja_dia = str(lj.get("dia", ""))
			loja_comprados = []
			for x in lj.get("comprados", []):
				loja_comprados.append(str(x))

## Dificuldades de cada capítulo, da mais fácil para a mais difícil. Cada uma só abre
## depois de vencer a anterior NAQUELE capítulo. Números = multiplicadores.
##   monstros: quantidade · vida/dano: monstros comuns · chefe_vida/chefe_dano: o chefe
##   recompensa: moedas · xp · itens: chance de item (monstros e baús) · comida: comida e cura
const DIFICULDADES := [
	{"id": "medio", "nome": "Médio", "cor": "9fe870", "monstros": 1.0, "vida": 1.0, "dano": 1.0, "chefe_vida": 1.0, "chefe_dano": 1.0,
		"recompensa": 1.0, "xp": 1.0, "itens": 1.0, "comida": 1.0},
	{"id": "dificil", "nome": "Difícil", "cor": "ffd24d", "monstros": 1.5, "vida": 1.5, "dano": 1.5, "chefe_vida": 1.6, "chefe_dano": 2.0,
		"recompensa": 1.5, "xp": 1.5, "itens": 0.75, "comida": 0.8},
	{"id": "pesadelo", "nome": "Pesadelo", "cor": "ff8a3d", "monstros": 2.0, "vida": 2.2, "dano": 2.0, "chefe_vida": 2.5, "chefe_dano": 2.5,
		"recompensa": 2.0, "xp": 2.0, "itens": 0.5, "comida": 0.6},
	{"id": "assustador", "nome": "Assustador", "cor": "e0525a", "monstros": 2.5, "vida": 3.5, "dano": 2.5, "chefe_vida": 4.0, "chefe_dano": 3.0,
		"recompensa": 3.0, "xp": 3.0, "itens": 0.3, "comida": 0.4},
]
var vencidas := {} ## capítulo -> maior dificuldade vencida (0 = Médio)

static func dificuldade(d: int) -> Dictionary:
	return DIFICULDADES[clampi(d, 0, DIFICULDADES.size() - 1)]

## Maior dificuldade já vencida num capítulo (-1 = nenhuma).
func melhor_vitoria(index: int) -> int:
	var c := chapter(index)
	return int(vencidas.get(c.get("id", ""), -1)) if index >= 0 else -1

func dificuldade_liberada(index: int, d: int) -> bool:
	if d <= 0:
		return true
	return d < DIFICULDADES.size() and melhor_vitoria(index) >= d - 1

## A mais difícil que dá pra jogar nesse capítulo.
func maior_liberada(index: int) -> int:
	var d := 0
	while dificuldade_liberada(index, d + 1):
		d += 1
	return d

func mark_won(chapter_id: String, d: int) -> void:
	mark_completed(chapter_id)
	if d > int(vencidas.get(chapter_id, -1)):
		vencidas[chapter_id] = d
		_save_progress()

func tem_registro(id: String) -> bool:
	return id in registros

## Guarda no save um registro secreto lido (cada jogador guarda os seus).
func marcar_registro(id: String) -> void:
	if id in registros:
		return
	registros.append(id)
	_save_progress()

func ato_salvo(chapter_id: String) -> int:
	return int(atos.get(chapter_id, 1))

func marcar_ato(chapter_id: String, n: int) -> void:
	if n <= ato_salvo(chapter_id):
		return
	atos[chapter_id] = n
	_save_progress()

func mark_completed(chapter_id: String) -> void:
	if chapter_id in completed:
		return
	completed.append(chapter_id)
	_save_progress()

func _save_progress() -> void:
	save_json(PROGRESS_PATH, {"concluidos": completed, "registros": registros, "atos": atos, "moedas": moedas, "loja": {"dia": loja_dia, "comprados": loja_comprados}, "dificuldades": vencidas})

# ---------- Moeda Fantasmagórica ----------
# Moeda base do jogo (vai comprar os itens de cada personagem na Loja). Cada um guarda a sua.
signal moedas_changed
const MOEDA_NOME := "Moeda Fantasmagórica"
const MOEDA_PLURAL := "Moedas Fantasmagóricas"
const MOEDA_BASE := 20 # capítulo 1
const MOEDA_POR_CAPITULO := 10 # cada capítulo seguinte paga mais
const MOEDA_PRIMEIRA_VEZ := 2.0 # vencer um capítulo pela primeira vez paga em dobro
var moedas := 0
var loja_dia := "" # dia das ofertas da loja (troca à meia-noite)
var loja_comprados: Array = [] # ofertas já compradas hoje

## Quanto um capítulo paga ao ser vencido (cresce de mapa em mapa).
func recompensa(index: int, primeira_vez: bool, d := 0) -> int:
	if index < 0:
		return 0
	var base := MOEDA_BASE + MOEDA_POR_CAPITULO * index
	return int(round(base * (MOEDA_PRIMEIRA_VEZ if primeira_vez else 1.0) * float(dificuldade(d)["recompensa"])))

func add_moedas(n: int) -> void:
	if n == 0:
		_save_progress()
		return
	moedas = maxi(0, moedas + n)
	_save_progress()
	moedas_changed.emit()

# ---------- Save ----------
# Tudo fica em user:// = %APPDATA%\ScaryBoys no Windows (~/.local/share/ScaryBoys no Linux):
#   config.cfg (nome e último IP) · progresso.json (capítulos) · melhorias.json (nível e XP de cada personagem)
# Cada save guarda uma cópia .bak do anterior; se o arquivo corromper, o jogo usa a cópia.

func testing() -> bool:
	return OS.get_cmdline_user_args().has("--teste")

func save_json(path: String, data: Variant) -> void:
	if testing():
		return # os testes não mexem no save de verdade
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Não consegui salvar %s" % path)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(tmp, path)

func load_json(path: String) -> Variant:
	if testing():
		return null
	for candidate in [path, path + ".bak"]:
		if FileAccess.file_exists(candidate):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(candidate))
			if parsed != null:
				return parsed
	return null

## Versões antigas salvavam em app_userdata/Scary Boys; traz para a pasta nova uma única vez.
func _migrate_old_saves() -> void:
	if testing():
		return
	var old := OS.get_data_dir().path_join("Godot/app_userdata/Scary Boys")
	for file in ["config.cfg", "progresso.json", "melhorias.json"]:
		var target: String = "user://" + file
		if not FileAccess.file_exists(target) and FileAccess.file_exists(old.path_join(file)):
			DirAccess.copy_absolute(old.path_join(file), ProjectSettings.globalize_path(target))

## Texto curto do progresso salvo (tela de título).
func save_summary() -> String:
	var parts: Array[String] = []
	for id in CHARACTER_ORDER:
		if is_playable(id) and Prog.has_progress(id):
			parts.append("%s Nv %d" % [character(id)["nome"], Prog.nivel(id)])
	var done := chapters.filter(func(c): return c.get("id", "") in completed).size()
	var text := "Capítulos concluídos: %d/%d" % [done, chapters.size()]
	if not parts.is_empty():
		text += "  ·  " + "  ·  ".join(parts)
	return text

## Capítulo liberado: o primeiro sempre; os outros depois de vencer o anterior.
func chapter_unlocked(index: int) -> bool:
	return index == 0 or index == ACAMPAMENTO_INDEX or (index > 0 and index < chapters.size() and chapters[index - 1].get("id", "") in completed)
