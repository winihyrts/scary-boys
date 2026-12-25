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
func play(sound: String, pos = null, volume := 1.0, pitch_var := 0.08, pitch := 1.0) -> void:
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

## Som de um efeito visual com nome (chamado pelo world.fx_named).
func play_fx(effect: String, pos: Vector3) -> void:
	play(FX_SONS.get(effect, effect), pos)

## Troca a música (menu, masmorra, chefe). Mesma música: não recomeça.
func music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	var stream := _stream("musica", name) if name != "" else null
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_music.stop()
	_music.stream = stream
	if stream and DisplayServer.get_name() != "headless":
		_music.volume_db = _db(volume_musica) - 8.0
		_music.play()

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
	_music.volume_db = _db(volume_musica) - 8.0
	if volume_musica <= 0.001:
		_music.stop()
	elif not _music.playing and _music.stream and DisplayServer.get_name() != "headless":
		_music.play()
	_ambience.volume_db = _db(volume_efeitos) - 10.0
	Data.vol_efeitos = volume_efeitos
	Data.vol_musica = volume_musica
	Data.save_config()
