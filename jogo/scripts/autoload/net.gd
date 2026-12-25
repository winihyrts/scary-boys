extends Node
## Rede: salas de 1 a 4 jogadores. O anfitrião (id 1) controla monstros, itens e o andamento;
## cada jogador controla o próprio personagem.

signal players_changed
signal connected_to_host
signal connection_failed(reason: String)
signal session_ended(reason: String)
signal game_started(chapter_index: int)
signal lobby_requested
signal chapter_changed

const PORT := 24680
const MAX_PLAYERS := 4

## peer_id -> {"nome": String, "personagem": String}
var players: Dictionary = {}
var online := false
var in_game := false
var in_camp := false # no acampamento: dá pra entrar, trocar de herói e escolher o mapa
var chapter_index := 0 # capítulo escolhido pelo anfitrião
var dificuldade := 0 # dificuldade escolhida pelo anfitrião (Data.DIFICULDADES)

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func my_id() -> int:
	return multiplayer.get_unique_id()

func is_host() -> bool:
	return multiplayer.is_server()

# ---------- Criar / entrar / sair ----------

func start_solo() -> void:
	leave(false)
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	players = {1: _me("devorador")}
	_clamp_chapter()
	players_changed.emit()

func _me(character: String) -> Dictionary:
	return {"nome": Data.player_name, "personagem": character, "niveis": Prog.levels()}

## Começa no capítulo mais avançado liberado.
func _clamp_chapter() -> void:
	chapter_index = 0
	while Data.chapter_unlocked(chapter_index + 1):
		chapter_index += 1
	dificuldade = 0

func choose_chapter(index: int) -> void:
	if is_host() and (not in_game or in_camp) and index >= 0 and index < Data.chapters.size() and Data.chapter_unlocked(index):
		call_all(self, "_receive_chapter", [index, mini(dificuldade, Data.maior_liberada(index))])

## O anfitrião escolhe a dificuldade (só as que ele já abriu nesse capítulo).
func choose_difficulty(d: int) -> void:
	if is_host() and (not in_game or in_camp) and Data.dificuldade_liberada(chapter_index, d):
		call_all(self, "_receive_chapter", [chapter_index, d])

@rpc("authority", "reliable")
func _receive_chapter(index: int, d := 0) -> void:
	chapter_index = index
	dificuldade = clampi(d, 0, Data.DIFICULDADES.size() - 1)
	chapter_changed.emit()

func host_game() -> Error:
	leave(false)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PLAYERS - 1)
	if err != OK:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		return err
	multiplayer.multiplayer_peer = peer
	online = true
	players = {1: _me("devorador")}
	_clamp_chapter()
	players_changed.emit()
	return OK

func join_game(address: String) -> Error:
	leave(false)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, PORT)
	if err != OK:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		return err
	multiplayer.multiplayer_peer = peer
	online = true
	return OK

func leave(emit := true) -> void:
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players.clear()
	online = false
	in_game = false
	in_camp = false
	if emit:
		players_changed.emit()

# ---------- Ajudas para chamar funções na rede ----------

## Executa no anfitrião (localmente se já for ele). O método precisa ter @rpc("any_peer", "reliable").
func call_host(node: Node, method: StringName, args: Array = []) -> void:
	if is_host():
		node.callv(method, args)
	else:
		node.callv("rpc_id", [1, method] + args)

## Executa no computador de um jogador específico. O método precisa ter @rpc("any_peer", "reliable").
func call_peer(node: Node, peer_id: int, method: StringName, args: Array = []) -> void:
	if peer_id == my_id():
		node.callv(method, args)
	elif online:
		node.callv("rpc_id", [peer_id, method] + args)

## Executa em todos, inclusive aqui. O método precisa ter @rpc SEM "call_local".
func call_all(node: Node, method: StringName, args: Array = []) -> void:
	# manda pros outros ANTES de executar aqui: se for algo pesado (montar o mapa aberto), todos montam ao mesmo tempo
	if online:
		node.callv("rpc", [method] + args)
	node.callv(method, args)

## Quem chamou um @rpc (0 = chamada local, que tratamos como o próprio computador).
func sender_id() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else my_id()

# ---------- Sala ----------

func choose_character(character_id: String) -> void:
	if Data.is_playable(character_id):
		call_host(self, "_set_character", [character_id])

@rpc("any_peer", "reliable")
func _set_character(character_id: String) -> void:
	if not is_host() or (in_game and not in_camp):
		return
	var id := sender_id()
	if players.has(id) and Data.is_playable(character_id):
		players[id]["personagem"] = character_id
		_broadcast_players()

func _broadcast_players() -> void:
	call_all(self, "_receive_players", [players])

@rpc("authority", "reliable")
func _receive_players(list: Dictionary) -> void:
	players = list
	players_changed.emit()

## Vai todo mundo para o acampamento (o anfitrião decide).
func go_to_camp() -> void:
	start_game(Data.ACAMPAMENTO_INDEX)

## Só o anfitrião inicia.
func start_game(index: int, d := -1) -> void:
	if is_host() and Data.chapter_unlocked(index):
		if d < 0:
			d = dificuldade if index == chapter_index else 0
		d = mini(d, Data.maior_liberada(index)) if index >= 0 else 0
		call_all(self, "_begin_game", [index, d])

@rpc("authority", "reliable")
func _begin_game(index: int, d := 0) -> void:
	in_game = true
	in_camp = index == Data.ACAMPAMENTO_INDEX
	if not in_camp:
		chapter_index = index
		dificuldade = d
	game_started.emit(index)

func return_to_lobby() -> void:
	if is_host():
		call_all(self, "_back_to_lobby")

@rpc("authority", "reliable")
func _back_to_lobby() -> void:
	in_game = false
	in_camp = false
	lobby_requested.emit()

# ---------- Eventos de conexão ----------

func _on_connected_to_server() -> void:
	_relax_timeout(1)
	rpc_id(1, "_register", Data.player_name, Prog.levels())
	connected_to_host.emit()

@rpc("any_peer", "reliable")
func _register(player_name: String, levels: Dictionary = {}) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if in_game and not in_camp:
		rpc_id(id, "_rejected", "A partida já começou. Espere voltarem para o Santuário da SB.")
		return
	if players.size() >= MAX_PLAYERS:
		rpc_id(id, "_rejected", "A sala está cheia (máximo %d)." % MAX_PLAYERS)
		return
	var clean := player_name.strip_edges().substr(0, 16)
	if clean.is_empty():
		clean = "Jogador %d" % (players.size() + 1)
	var safe_levels := {}
	for key in levels:
		if Data.is_playable(str(key)):
			safe_levels[str(key)] = clampi(int(levels[key]), 1, Prog.MAX_LEVEL)
	players[id] = {"nome": clean, "personagem": "palito" if players.size() % 2 == 1 else "devorador", "niveis": safe_levels}
	_broadcast_players()
	rpc_id(id, "_receive_chapter", chapter_index, dificuldade)

@rpc("authority", "reliable")
func _rejected(reason: String) -> void:
	leave(false)
	session_ended.emit(reason)

## Tolerância maior pra conexão: montar o mapa aberto trava o jogo uns segundos e o ENet desconectava em 5 s.
func _relax_timeout(id: int) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet and enet.get_peer(id):
		enet.get_peer(id).set_timeout(32, 30000, 60000)

func _on_peer_connected(_id: int) -> void:
	_relax_timeout(_id)
	pass  # o jogador se apresenta com _register

func _on_peer_disconnected(id: int) -> void:
	if is_host() and players.has(id):
		players.erase(id)
		_broadcast_players()

func _on_connection_failed() -> void:
	leave(false)
	connection_failed.emit("Não consegui conectar. Confira o IP e se o anfitrião liberou a porta %d." % PORT)

func _on_server_disconnected() -> void:
	leave(false)
	session_ended.emit("O anfitrião fechou a sala.")
