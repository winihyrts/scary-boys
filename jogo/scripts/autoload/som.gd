extends Node
## Sons e músicas. Toca res://assets/sons/<nome>.ogg (ou .wav/.mp3) e res://assets/musica/<nome>.ogg.
## Os arquivos de hoje são provisórios (sintetizados). Para trocar, é só pôr um arquivo com o mesmo nome.
## Todo efeito visual com nome (world.fx_named) também toca o som ligado a ele em FX_SONS.

## efeito visual → som. Efeitos com o mesmo nome do som não precisam estar aqui.
const FX_SONS := {
	"chefe_onda": "explosao", "chefe_investida_impacto": "tatame_queda", "bruto_aviso": "chefe_aviso",
	"matriarca_salto": "chefe_aviso", "matriarca_pouso": "rodizio_tremor", "matriarca_teia": "ninho_cria",
	"coroado_fogo": "fogo", "coroado_explosao": "explosao", "coroado_conjura": "teleporte", "coroado_teleporte": "teleporte",
	"fantasma_piscar": "teleporte", "golem_arremesso": "chefe_aviso", "gigante_estaca": "gelo",
	"gigante_nevasca": "vento", "gigante_nevasca_explosao": "gelo", "cultista_cura": "cura",
	"sombra_puxao": "vento", "sombra_raio_aviso": "chefe_aviso", "sombra_conjura": "teleporte",
	"sombra_meteoro": "fogo", "sombra_explosao": "explosao", "sangramento": "", "zumbi_bote": "",
	# v7
	"eclipse_apagao": "eclipse_apagao", "eclipse_passo": "eclipse_passo", "joelho_cratera": "joelho_cratera",
	"shake_maca": "vidro", "shake_melancia": "vidro", "shake_amarga": "vidro",
	"openbar_cura": "vidro", "openbar_velocidade": "vidro", "openbar_amarga": "vidro",
	"mister_placa": "mister_placa", "mister_promocao": "mister_promocao", "mister_arrasta": "mister_arrasta",
	"lamentadora_grito_aviso": "", "coveiro_cova_aviso": "", "coveiro_lanterna_aviso": "chefe_aviso",
	"emboscada": "emboscada", "monstro_morte": "monstro_morte",
	# Ilha da Fome
	"mestre_pancada": "rodizio_tremor", "mestre_reforco_aviso": "chefe_aviso", "mestre_reforco": "rastejante_surge", "mestre_escudo": "bloqueio",
	"prato_aviso": "", "pao_aviso": "", "apoiador_incentivo_aviso": "", "bloquear": "bloqueio",
	# v38: impactos dos ataques novos
	"devorador_soco_impacto": "tatame_queda", "joelho_soco_impacto": "tatame_queda", "tatame_soco_impacto": "tatame_queda",
	"ceo_marreta_tremor": "rodizio_tremor", "ceo_marreta_impacto": "",
	# v57: Bomba Caseira e Chuva de Meteoros explodiam sem som
	"bomba_explosao": "explosao", "meteoro_explosao": "explosao",
	# Ilha do Rascunho (sons novos: mob_<monstro>_<ação>)
	"moldura_revela": "mob_moldura_revela", "borracha_apaga": "mob_borracha_apagar", "copia_devolve": "mob_copia_torta_especial",
	"apontador_tonto": "mob_apontador_tonto", "curador_interrompido": "mob_curador_interrompido", "pincelada": "mob_respingo_golpe",
	"moldura_aviso": "", "respingo_aviso": "", "pincelada_aviso": "", "curador_restaura_aviso": "", "curador_exposicao_aviso": "chefe_aviso",
	"curador_exposicao": "rastejante_surge", "moldura_fecha": "", "emoldurado": "", "respingo_pouso": "", "curador_restaura": "", "rascunho_apagado": "",
	# Martelo do Leilão: aviso e pancada tinham efeito sem som (o "golpe" do Curador toca junto)
	"curador_leilao_aviso": "chefe_aviso", "curador_leilao_impacto": "tatame_queda",
}
const MAX_PLAYERS := 16
const SFX_BUS_DB := -4.0

var volume_efeitos := 1.0
var volume_musica := 0.7
var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _players3d: Array[AudioStreamPlayer3D] = []
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _ambience_name := ""
var _music_name := ""
var _last_play := {} # evita o mesmo som 20× no mesmo quadro

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in MAX_PLAYERS:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_ambience = AudioStreamPlayer.new()
	add_child(_ambience)
	volume_efeitos = Data.vol_efeitos
	volume_musica = Data.vol_musica

func _stream(folder: String, sound: String) -> AudioStream:
	var key := folder + "/" + sound
	if _cache.has(key):
		return _cache[key]
	var found: AudioStream = null
	for ext in ["ogg", "wav", "mp3"]:
		var path := "res://assets/%s/%s.%s" % [folder, sound, ext]
		if ResourceLoader.exists(path):
			found = load(path)
			break
	_cache[key] = found
	return found

func _db(v: float) -> float:
	return linear_to_db(max(v, 0.0001))

## Toca um efeito. Com pos, o som fica mais baixo longe da câmera.
var tocados := 0 # quantos sons foram pedidos (o kit usa pra saber se a habilidade já tem som próprio)
func play(sound: String, pos = null, volume := 1.0, pitch_var := 0.08, pitch := 1.0) -> void:
	if sound != "" and _stream("sons", sound) != null:
		tocados += 1
	if sound == "" or volume_efeitos <= 0.001 or DisplayServer.get_name() == "headless":
		return
	var stream := _stream("sons", sound)
	if stream == null:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(sound, -1000)) < 40:
		return
	_last_play[sound] = now
	if pos is Vector3:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var flat: Vector3 = cam.global_position - Vector3(0, 17, 11) # ponto do chão que a câmera mira
			var d: float = Vector3(pos.x, 0, pos.z).distance_to(Vector3(flat.x, 0, flat.z))
			volume *= clampf(1.0 - (d - 8.0) / 22.0, 0.0, 1.0)
			if volume <= 0.02:
				return
	var player: AudioStreamPlayer = null
	for p in _players:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _players[0]
	player.stream = stream
	player.volume_db = _db(volume * volume_efeitos) + SFX_BUS_DB
	player.pitch_scale = pitch * (1.0 + randf_range(-pitch_var, pitch_var))
	player.play()

func tem_som(sound: String) -> bool:
	return _stream("sons", sound) != null

## Som de um efeito visual com nome (chamado pelo world.fx_named).
func play_fx(effect: String, pos: Vector3) -> void:
	play(FX_SONS.get(effect, effect), pos)

## Troca a música com fade cruzado (menu, exploração, combate, chefe). Mesma música: não recomeça.
## A exploração e as músicas de fase continuam de onde pararam quando o combate acaba.
const FADE := 1.4 # segundos
const RETOMA := ["exploracao", "cemiterio", "ilha", "masmorra"]
const GANHO_FAIXA := {"cemiterio": 4.0} # dB: deixa as músicas antigas no volume das novas
var _music_b: AudioStreamPlayer
var _fade_t := 0.0
var _posicao := {} # música -> onde parou

func music(name: String) -> void:
	if name == _music_name:
		return
	if _music_b == null:
		_music_b = AudioStreamPlayer.new()
		add_child(_music_b)
	if _music_name in RETOMA and _music.playing:
		_posicao[_music_name] = _music.get_playback_position()
	if name == "menu_tema":
		_posicao.clear() # fase nova começa a exploração do início
	var amp_velha := _alvo_lin() # volume da que está tocando (com o ganho dela)
	_music_name = name
	var stream := _stream("musica", name) if name != "" else null
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	# a que estava tocando vira a "B" e some aos poucos (a partir do volume em que está agora); a nova entra na principal.
	# Troca no meio de um fade: continua a que estiver mais alta naquele instante, a outra para.
	var amp_a := amp_velha
	var amp_b := 0.0
	if _fade_t > 0.0:
		var k0 := 1.0 - _fade_t / FADE
		amp_a = _alvo_a_lin * sin(k0 * PI / 2.0)
		amp_b = _b_inicio * cos(k0 * PI / 2.0)
		if amp_b > amp_a: # a que sumia ainda é a mais alta: ela segue sumindo, a que entrava para
			_music.stop()
			var t := _music
			_music = _music_b
			_music_b = t
			amp_a = amp_b
	_b_inicio = amp_a
	var velha := _music
	_music = _music_b
	_music_b = velha
	_music.stop()
	_music.stream = stream
	_alvo_a_lin = _alvo_lin()
	if stream and DisplayServer.get_name() != "headless" and volume_musica > 0.001:
		_music.volume_db = -60.0
		_music.play(float(_posicao.get(name, 0.0)) if name in RETOMA else 0.0)
	_fade_t = FADE if _music_b.playing else 0.0
	if _fade_t <= 0.0:
		_music_b.stop()
		_music.volume_db = _db(_alvo_a_lin)

var _alvo_a_lin := 0.0 # volume final (linear) da música que entra
var _b_inicio := 0.0 # volume (linear) da que sai, no começo do fade

## Volume linear da música atual (volume do jogador, -8 dB de base e o ganho próprio da faixa).
func _alvo_lin() -> float:
	return db_to_linear(_db(volume_musica) - 8.0 + float(GANHO_FAIXA.get(_music_name, 0.0)))

func _process(delta: float) -> void:
	if _music_b == null:
		return
	if _fade_t > 0.0:
		_fade_t = maxf(0.0, _fade_t - delta)
		var k := 1.0 - _fade_t / FADE
		# fade de potência igual: cada uma com o seu próprio volume (o ganho de uma não vaza pra outra)
		_music.volume_db = _db(_alvo_a_lin * sin(k * PI / 2.0))
		_music_b.volume_db = _db(_b_inicio * cos(k * PI / 2.0))
		if _fade_t <= 0.0:
			_music_b.stop()
			_music.volume_db = _db(_alvo_a_lin)

## Fundo de ambiente em loop (vento, goteiras), por baixo da música. "" desliga.
func ambience(name: String) -> void:
	if name == _ambience_name:
		return
	_ambience_name = name
	var stream := _stream("musica", name) if name != "" else null
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_ambience.stop()
	_ambience.stream = stream
	if stream and DisplayServer.get_name() != "headless":
		_ambience.volume_db = _db(volume_efeitos) - 10.0
		_ambience.play()

func set_volumes(efeitos: float, musica: float) -> void:
	volume_efeitos = clampf(efeitos, 0.0, 1.0)
	volume_musica = clampf(musica, 0.0, 1.0)
	_alvo_a_lin = _alvo_lin()
	_music.volume_db = _db(_alvo_a_lin)
	if volume_musica <= 0.001:
		_music.stop()
	elif not _music.playing and _music.stream and DisplayServer.get_name() != "headless":
		_music.play()
	_ambience.volume_db = _db(volume_efeitos) - 10.0
	Data.vol_efeitos = volume_efeitos
	Data.vol_musica = volume_musica
	Data.save_config()
