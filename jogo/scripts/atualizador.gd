extends PanelContainer
## Atualização automática pelo GitHub (canto da tela de título).
## O jogo lê atualizacao.json na branch main de github.com/winihyrts/scary-boys
## (diz a versão mais nova e onde está o zip). Se não achar, tenta a última versão em Releases.
## Se ela for mais nova que VERSAO, aparece o botão "Atualizar": baixa o zip da versão,
## tira o ScaryBoys.exe de dentro, fecha o jogo, troca o arquivo e abre a versão nova.
## O progresso salvo (pasta do usuário) não é tocado.
##
## Para publicar uma versão nova: aumente VERSAO, exporte e rode ferramentas/publicar.sh (ver ATUALIZACOES.md).

const VERSAO := "50"
const REPO := "winihyrts/scary-boys"
const MANIFESTO := "https://raw.githubusercontent.com/%s/main/atualizacao.json" % REPO
const API := "https://api.github.com/repos/%s/releases/latest" % REPO
const PAGINA := "https://github.com/%s" % REPO
const ZIP_TEMP := "ScaryBoys_update.zip"
const EXE_NOVO := "ScaryBoys_novo.exe"

## Resultado da consulta (guardado pra não consultar de novo a cada volta ao menu).
static var _checked := false
static var _latest := {} # {"tag": "v15", "url": "...zip", "size": n, "notas": "..."}

var _info: Label
var _button: Button
var _http: HTTPRequest
var _downloading := false
var _size := 0

func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 14)
	_info.add_theme_color_override("font_color", Color("cfe3ee"))
	_info.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_info.add_theme_constant_override("shadow_offset_y", 2)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info.text = "Versão v%s" % VERSAO
	box.add_child(_info)
	_button = Button.new()
	_button.visible = false
	_button.add_theme_font_size_override("font_size", 18)
	_button.custom_minimum_size = Vector2(300, 52)
	_button.pressed.connect(_on_update)
	box.add_child(_button)
	if not _checked and can_auto_update():
		_check()
	else:
		_show()

## Só a versão exportada para Windows se troca sozinha (no editor e nos testes não faz nada).
static func can_auto_update() -> bool:
	return OS.get_name() == "Windows" and not OS.has_feature("editor") and not "--teste" in OS.get_cmdline_user_args()

## "v14.2" → [14, 2]; compara número por número.
static func is_newer(tag: String, current: String) -> bool:
	var a := _parts(tag)
	var b := _parts(current)
	for i in max(a.size(), b.size()):
		var x: int = a[i] if i < a.size() else 0
		var y: int = b[i] if i < b.size() else 0
		if x != y:
			return x > y
	return false

static func _parts(v: String) -> Array:
	var out := []
	for piece in v.to_lower().trim_prefix("v").split("."):
		out.append(int(piece) if piece.is_valid_int() else 0)
	return out

## Lê o atualizacao.json: {"versao": "15", "url": ".../ScaryBoys_v15.zip", "tamanho": n, "notas": "..."}
static func parse_manifest(body: String) -> Dictionary:
	var data = JSON.parse_string(body)
	if not data is Dictionary or not data.has("versao") or str(data.get("url", "")) == "":
		return {}
	var tag := str(data["versao"])
	if not tag.begins_with("v"):
		tag = "v" + tag
	return {"tag": tag, "url": str(data["url"]), "size": int(data.get("tamanho", 0)), "notas": str(data.get("notas", "")).strip_edges()}

## Lê a resposta da API do GitHub (Releases) e acha o zip do jogo. Devolve {} se não achar.
static func parse_release(body: String) -> Dictionary:
	var data = JSON.parse_string(body)
	if not data is Dictionary or not data.has("tag_name"):
		return {}
	var best := {}
	for asset in data.get("assets", []):
		var name: String = str(asset.get("name", ""))
		if name.to_lower().ends_with(".zip") and (best.is_empty() or name.to_lower().begins_with("scaryboys")):
			best = {"url": asset.get("browser_download_url", ""), "size": int(asset.get("size", 0))}
	if best.is_empty():
		return {}
	best["tag"] = str(data["tag_name"])
	best["notas"] = str(data.get("body", "")).strip_edges()
	return best

func _check() -> void:
	_checked = true
	_info.text = "Versão v%s · procurando atualização…" % VERSAO
	_fetch(MANIFESTO + "?t=%d" % Time.get_unix_time_from_system(), func(body: String):
		_latest = parse_manifest(body)
		if not _latest.is_empty():
			_show()
			return
		_fetch(API, func(body2: String):
			_latest = parse_release(body2)
			_show()))

## GET simples; chama done(texto) — texto vazio se deu erro.
func _fetch(url: String, done: Callable) -> void:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h, body: PackedByteArray):
		http.queue_free()
		done.call(body.get_string_from_utf8() if result == HTTPRequest.RESULT_SUCCESS and code == 200 else ""))
	if http.request(url, ["User-Agent: ScaryBoys", "Accept: application/vnd.github+json"]) != OK:
		http.queue_free()
		done.call("")

func _show() -> void:
	if _latest.is_empty() or not is_newer(_latest["tag"], VERSAO):
		_info.text = "Versão v%s%s" % [VERSAO, " · atualizado" if _checked else ""]
		_button.visible = false
		return
	_info.text = "Versão v%s · saiu a %s!" % [VERSAO, _latest["tag"]]
	_button.text = "Atualizar para %s" % _latest["tag"]
	_button.tooltip_text = _latest.get("notas", "")
	_button.visible = true

func _on_update() -> void:
	if _downloading:
		return
	var dir := OS.get_executable_path().get_base_dir()
	if not _writable(dir):
		# pasta protegida (ex.: Arquivos de Programas): abre a página pra baixar na mão
		OS.shell_open(PAGINA)
		_info.text = "Não deu pra trocar sozinho aqui. Baixe na página que abriu."
		return
	_downloading = true
	_button.disabled = true
	_size = int(_latest.get("size", 0))
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.max_redirects = 10
	_http.download_file = dir.path_join(ZIP_TEMP)
	add_child(_http)
	_http.request_completed.connect(func(result: int, code: int, _h, _b):
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			_install(dir)
		else:
			_fail("Falhou o download (erro %d/%d). Tente de novo." % [result, code]))
	if _http.request(_latest["url"], ["User-Agent: ScaryBoys"]) != OK:
		_fail("Não deu pra começar o download.")

func _process(_delta: float) -> void:
	if _downloading and is_instance_valid(_http):
		var got := _http.get_downloaded_bytes()
		var total: int = _size if _size > 0 else _http.get_body_size()
		if total > 0:
			_button.text = "Baixando… %d%%  (%d de %d MB)" % [100 * got / total, got / 1048576, total / 1048576]

func _fail(text: String) -> void:
	_downloading = false
	_button.disabled = false
	_button.text = "Tentar de novo"
	_info.text = text

static func _writable(dir: String) -> bool:
	var probe := dir.path_join(".scaryboys_teste")
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(probe)
	return true

## Tira o .exe do zip, escreve um .bat que espera o jogo fechar, troca o arquivo e abre de novo.
func _install(dir: String) -> void:
	_button.text = "Instalando…"
	var zip_path := dir.path_join(ZIP_TEMP)
	var exe_name := OS.get_executable_path().get_file()
	var new_exe := dir.path_join(EXE_NOVO)
	if not extract_exe(zip_path, new_exe):
		_fail("O arquivo baixado veio estragado. Tente de novo.")
		return
	var bat := dir.path_join("atualizar_scaryboys.bat")
	var f := FileAccess.open(bat, FileAccess.WRITE)
	if f == null:
		_fail("Não deu pra preparar a troca.")
		return
	f.store_string(bat_script(exe_name))
	f.close()
	OS.create_process("cmd.exe", ["/c", bat])
	get_tree().quit()

## Acha o ScaryBoys.exe (em qualquer pasta dentro do zip) e grava em "dest".
static func extract_exe(zip_path: String, dest: String) -> bool:
	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		return false
	var found := ""
	for entry in zip.get_files():
		if entry.to_lower().ends_with(".exe"):
			found = entry
			break
	if found == "":
		zip.close()
		return false
	var bytes := zip.read_file(found)
	zip.close()
	if bytes.size() < 1024:
		return false
	var out := FileAccess.open(dest, FileAccess.WRITE)
	if out == null:
		return false
	out.store_buffer(bytes)
	out.close()
	return true

static func bat_script(exe_name: String) -> String:
	return "\r\n".join(PackedStringArray([
		"@echo off",
		"cd /d \"%~dp0\"",
		"set /a tentativas=0",
		":espera",
		"timeout /t 1 /nobreak >nul",
		"set /a tentativas+=1",
		"move /y \"%s\" \"%s\" >nul 2>&1" % [EXE_NOVO, exe_name],
		"if errorlevel 1 if %tentativas% lss 30 goto espera",
		"del \"%s\" >nul 2>&1" % ZIP_TEMP,
		"start \"\" \"%s\"" % exe_name,
		"del \"%~f0\"",
	])) + "\r\n"
