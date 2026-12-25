extends Control
## Mapa do mapa aberto (Ilha da Fome): minimapa no canto que acompanha o herói, e o mapa inteiro na tecla M.
## É desenhado a partir do próprio capítulo (letras do mapa, casas, objetos da missão), então cada ato novo
## ganha o seu mapa sozinho. No mapa inteiro dá pra ver também os atos já visitados (abas em cima).

const CELL := 2.0
const COR := {"~": Color8(40, 100, 150), ",": Color8(220, 200, 140), ".": Color8(110, 150, 70), "=": Color8(150, 115, 75),
	"-": Color8(165, 165, 160), "_": Color8(140, 95, 55), ":": Color8(170, 140, 60), "+": Color8(140, 95, 55), "#": Color8(95, 90, 85),
	"W": Color8(85, 55, 35), "P": Color8(120, 118, 112), "T": Color8(45, 95, 45), "|": Color8(120, 85, 50), "X": Color8(170, 130, 80),
	"S": Color8(140, 95, 55), ";": Color8(130, 120, 105)}
const NADO := Color8(60, 130, 175)
const MINI_TAM := 260.0 # lado do minimapa no canto (em pixels)
const MINI_ZOOM := 5.5 # pixels por célula no minimapa
## Recorta o minimapa redondo: o que fica fora do círculo não é desenhado.
const RECORTE := """shader_type canvas_item;
uniform bool redondo = false;
uniform vec2 tam = vec2(260.0);
varying vec2 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	if (redondo && distance(lp, tam * 0.5) > tam.x * 0.5) { discard; }
}
"""

var world: Node3D
var cheio := false # false = minimapa no canto; true = mapa inteiro (M)
var chapter: Dictionary # capítulo mostrado (no mapa inteiro pode ser outro ato já visitado)
var _tex: ImageTexture
var _w := 0
var _h := 0
var _font: Font
var _tabs: HBoxContainer

func setup(w: Node3D, full: bool) -> void:
	world = w
	cheio = full
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	show_chapter(w.chapter)
	if cheio:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		visible = false
		_tabs = HBoxContainer.new()
		_tabs.position = Vector2(40, 18)
		_tabs.add_theme_constant_override("separation", 8)
		add_child(_tabs)
	else:
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		offset_left = -20 - MINI_TAM
		offset_right = -20
		offset_top = 16
		offset_bottom = 16 + MINI_TAM
		clip_contents = true
		var sh := Shader.new()
		sh.code = RECORTE
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("tam", Vector2(MINI_TAM, MINI_TAM))
		material = mat

## Atos de mapa aberto que dá pra ver: o atual e os já vencidos.
func _atos() -> Array:
	var out := []
	for i in Data.chapters.size():
		var c: Dictionary = Data.chapter(i)
		if c.has("terreno") and (c.get("id", "") == world.chapter.get("id", "") or c.get("id", "") in Data.completed):
			out.append(c)
	return out

func toggle() -> void:
	visible = not visible
	if visible:
		show_chapter(world.chapter)
		_rebuild_tabs()

func _rebuild_tabs() -> void:
	for ch in _tabs.get_children():
		ch.queue_free()
	var atos := _atos()
	if atos.size() < 2:
		return
	for c in atos:
		var b := Button.new()
		var t := str(c.get("titulo", "")).split(" — ")
		b.text = t[t.size() - 1].split(":")[0]
		b.toggle_mode = true
		b.button_pressed = c.get("id", "") == chapter.get("id", "")
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			show_chapter(c)
			_rebuild_tabs())
		_tabs.add_child(b)

func show_chapter(c: Dictionary) -> void:
	chapter = c
	var rows: Array = c.get("mapa", [])
	_h = rows.size()
	_w = 0
	for r in rows:
		_w = maxi(_w, str(r).length())
	var nado := {}
	for cel in c.get("nado", []):
		nado[Vector2i(int(cel[0]), int(cel[1]))] = true
	var img := Image.create(maxi(_w, 1), maxi(_h, 1), false, Image.FORMAT_RGB8)
	img.fill(COR["~"])
	for y in _h:
		var r := str(rows[y])
		for x in r.length():
			var col: Color = COR.get(r[x], COR["."])
			if nado.has(Vector2i(x, y)):
				col = NADO
			img.set_pixel(x, y, col)
	_tex = ImageTexture.create_from_image(img)
	queue_redraw()

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _here() -> bool:
	return chapter.get("id", "") == world.chapter.get("id", "")

# ---------- desenho ----------

## Retângulo do mapa na tela e quantos pixels por célula.
func _frame() -> Array:
	if cheio:
		var area := Rect2(Vector2(40, 64), size - Vector2(80 + 330, 100))
		var s: float = min(area.size.x / _w, area.size.y / _h)
		var org := area.position + (area.size - Vector2(_w, _h) * s) / 2.0
		return [org, s]
	var s2 := MINI_ZOOM
	var me := _me_cell()
	return [size / 2.0 - me * s2, s2]

func _me_cell() -> Vector2:
	var p = world.local_player
	if is_instance_valid(p):
		return Vector2(p.position.x / CELL, p.position.z / CELL)
	return Vector2(_w / 2.0, _h / 2.0)

func _draw() -> void:
	if _tex == null:
		return
	var redondo := not cheio and Data.minimapa_redondo
	if not cheio and material:
		(material as ShaderMaterial).set_shader_parameter("redondo", redondo)
	var fr := _frame()
	var org: Vector2 = fr[0]
	var s: float = fr[1]
	if cheio:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.07, 0.92))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.2, 0.3))
	draw_texture_rect(_tex, Rect2(org, Vector2(_w, _h) * s), false)
	var C := func(cel: Vector2) -> Vector2: return org + (cel + Vector2(0.5, 0.5)) * s
	var m: Node = world.missao if _here() else null
	var missao: Dictionary = chapter.get("missao", {})
	# portões fechados
	for g in missao.get("portoes", {}):
		if m and m.abertos.has(g):
			continue
		for cel in missao["portoes"][g]:
			draw_rect(Rect2(org + Vector2(int(cel[0]), int(cel[1])) * s, Vector2(s, s)), Color(0.92, 0.24, 0.82))
	# farol
	var fr2: Array = chapter.get("farol", [])
	if fr2.size() == 4:
		var r := Rect2(org + Vector2(int(fr2[0]), int(fr2[1])) * s, Vector2(int(fr2[2]) - int(fr2[0]) + 1, int(fr2[3]) - int(fr2[1]) + 1) * s)
		draw_rect(r, Color(0.94, 0.94, 0.92))
		draw_rect(r, Color(0.8, 0.16, 0.16), false, 2.0)
	# casas: contorno + nome
	var fs := 11 if cheio else 10
	for h in chapter.get("casas", []):
		var rr: Array = h["rect"]
		var rect := Rect2(org + Vector2(int(rr[0]), int(rr[1])) * s, Vector2(int(rr[2]) - int(rr[0]) + 1, int(rr[3]) - int(rr[1]) + 1) * s)
		if not cheio and not Rect2(Vector2.ZERO, size).grow(80).intersects(rect):
			continue
		draw_rect(rect, Color(1.0, 0.92, 0.7), false, 1.5)
		_label(str(h["nome"]), rect.get_center(), fs, Color(1.0, 0.92, 0.7), rect.size.x + (30 if cheio else 70))
	# objetos
	for o in missao.get("objetos", []):
		var id := str(o["id"])
		var p: Vector2 = C.call(Vector2(int(o["cel"][0]), int(o["cel"][1])))
		if not cheio and not Rect2(Vector2.ZERO, size).has_point(p):
			continue
		var done: bool = m != null and (m.feito.has(id) or m.lidos.has(id))
		_icon(str(o["tipo"]), p, o, done)
	# nomes das áreas e do farol/colina (só no mapa inteiro)
	if cheio:
		for a in missao.get("areas", []):
			var ar: Array = a["rect"]
			_label(str(a["nome"]).to_upper(), org + Vector2((int(ar[0]) + int(ar[2])) / 2.0, int(ar[1]) + 3) * s, 20, Color.WHITE, 9999, true)
		if fr2.size() == 4:
			_label("FAROL DE PÉ", org + Vector2((int(fr2[0]) + int(fr2[2])) / 2.0, int(fr2[3]) + 3) * s, 14, Color(1, 1, 0.8), 9999, true)
		if chapter.get("id", "") == "ilha1_ato1":
			_label("COLINA (mirante)", org + Vector2(11, 121) * s, 14, Color(1, 1, 0.8), 9999, true)
	# jogadores (só no ato em que estamos)
	if _here():
		for pl in get_tree().get_nodes_in_group("players"):
			var pp: Vector2 = C.call(Vector2(pl.position.x / CELL - 0.5, pl.position.z / CELL - 0.5))
			var mine: bool = pl == world.local_player
			if mine:
				var ang: float = pl.rotation.y
				var fwd := Vector2(-sin(ang), -cos(ang))
				var side := Vector2(fwd.y, -fwd.x)
				var k := 9.0 if cheio else 8.0
				draw_colored_polygon(PackedVector2Array([pp + fwd * k, pp - fwd * k * 0.6 + side * k * 0.7, pp - fwd * k * 0.6 - side * k * 0.7]), Color(1, 1, 1))
				draw_polyline(PackedVector2Array([pp + fwd * k, pp - fwd * k * 0.6 + side * k * 0.7, pp - fwd * k * 0.6 - side * k * 0.7, pp + fwd * k]), Color.BLACK, 2.0)
			else:
				draw_circle(pp, 6, Color(0.3, 0.8, 1.0))
				draw_arc(pp, 6, 0, TAU, 16, Color.BLACK, 1.5)
				if cheio:
					_label(str(pl.display_name), pp + Vector2(0, -14), 12, Color(0.6, 0.9, 1.0), 9999, true)
	if cheio:
		_draw_legend(Vector2(size.x - 350, 76))
		_label("Mapa · %s" % str(chapter.get("titulo", "")).split(" — ")[-1], Vector2(size.x / 2.0, size.y - 22), 18, Color(1.0, 0.85, 0.55), 9999, true)
		_label("[M] fechar", Vector2(size.x - 80, size.y - 22), 14, Color(0.8, 0.85, 0.9), 9999, true)
	else:
		if redondo:
			draw_arc(size / 2.0, size.x / 2.0 - 1.5, 0, TAU, 64, Color(0.95, 0.85, 0.6), 3.0, true)
			_label("[M] mapa", Vector2(size.x / 2.0, size.y - 22), 11, Color(1, 1, 1, 0.8), 9999, true)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.85, 0.6), false, 3.0)
			_label("[M] mapa", Vector2(size.x / 2.0, size.y - 10), 11, Color(1, 1, 1, 0.8), 9999, true)

func _label(t: String, at: Vector2, fs: int, col: Color, maxw: float, strong := false) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while w > maxw and fs > 7:
		fs -= 1
		w = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := at + Vector2(-w / 2.0, fs * 0.35)
	if not strong:
		draw_rect(Rect2(pos + Vector2(-2, -fs * 0.9), Vector2(w + 4, fs * 1.2)), Color(0.07, 0.07, 0.09, 0.8))
	draw_string_outline(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4 if strong else 2, Color.BLACK)
	draw_string(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _icon(tipo: String, p: Vector2, o: Dictionary, done: bool) -> void:
	var k := 1.0 if cheio else 0.85
	var dim := Color(0.45, 0.45, 0.45)
	match tipo:
		"bau":
			draw_rect(Rect2(p - Vector2(5, 4) * k, Vector2(10, 8) * k), dim if done else Color(0.6, 0.32, 0.08))
			draw_rect(Rect2(p - Vector2(5, 4) * k, Vector2(10, 8) * k), Color(1, 0.82, 0.35) if not done else Color(0.3, 0.3, 0.3), false, 1.5)
		"registro", "investigar":
			var cc := Color(0.8, 0.12, 0.12) if tipo == "registro" else Color(0.16, 0.32, 0.8)
			draw_rect(Rect2(p - Vector2(6, 5) * k, Vector2(12, 10) * k), dim if done else cc)
			draw_rect(Rect2(p - Vector2(6, 5) * k, Vector2(12, 10) * k), Color.WHITE, false, 1.0)
		"barril_mar":
			draw_circle(p, 5 * k, Color(0.95, 0.78, 0.16))
			draw_arc(p, 5 * k, 0, TAU, 12, Color.BLACK, 1.0)
		"fogueira":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7) * k, p + Vector2(-6, 5) * k, p + Vector2(6, 5) * k]), Color(1, 0.48, 0.08))
		"morador":
			draw_circle(p, 5 * k, dim if done else Color(0.24, 0.86, 0.35))
			draw_arc(p, 5 * k, 0, TAU, 12, Color.BLACK, 1.0)
		"coletar":
			if not done:
				var pts := PackedVector2Array()
				for i in 10:
					var a := -PI / 2.0 + i * TAU / 10.0
					pts.append(p + Vector2(cos(a), sin(a)) * (7.0 if i % 2 == 0 else 3.0) * k)
				draw_colored_polygon(pts, Color(1, 0.94, 0.3))
		"sino", "lampiao", "espantalho", "usar", "alavanca", "alavanca_atalho":
			var colr: Color = {"sino": Color(0.9, 0.67, 0.16), "lampiao": Color(1, 0.9, 0.47), "espantalho": Color(0.78, 0.55, 0.27),
				"usar": Color(0.24, 0.78, 0.9), "alavanca": Color(0.86, 0.16, 0.16), "alavanca_atalho": Color(0.6, 0.16, 0.86)}[tipo]
			draw_rect(Rect2(p - Vector2(5, 5) * k, Vector2(10, 10) * k), colr)
			draw_rect(Rect2(p - Vector2(5, 5) * k, Vector2(10, 10) * k), Color.BLACK, false, 1.5)
		"deco_texto":
			if not o.get("placa", false):
				draw_rect(Rect2(p - Vector2(4, 3) * k, Vector2(8, 6) * k), Color(0.9, 0.9, 0.9))

func _draw_legend(at: Vector2) -> void:
	var items := [["bau", "Baú (abre com F) · cinza: aberto"], ["registro", "Registro secreto (livro na mesa)"], ["investigar", "Investigar (livro na mesa)"],
		["barril_mar", "Barril boiando (nadando)"], ["fogueira", "Fogueira (renascer)"], ["morador", "Morador escondido"], ["coletar", "Item da missão"],
		["sino", "Sino"], ["lampiao", "Lampião"], ["espantalho", "Espantalho"], ["usar", "Mecanismo"], ["alavanca", "Alavanca dos portões"],
		["alavanca_atalho", "Alavanca de atalho"], ["deco_texto", "Placa"]]
	var y := at.y
	for it in items:
		_icon(str(it[0]), Vector2(at.x + 10, y), {}, false)
		_txt(str(it[1]), Vector2(at.x + 28, y + 5), 15, Color.WHITE)
		y += 26
	draw_rect(Rect2(Vector2(at.x + 3, y - 6), Vector2(14, 12)), Color(0.92, 0.24, 0.82))
	_txt("Portão fechado", Vector2(at.x + 28, y + 5), 15, Color.WHITE)
	y += 26
	draw_rect(Rect2(Vector2(at.x + 3, y - 6), Vector2(14, 12)), Color(1.0, 0.92, 0.7), false, 1.5)
	_txt("Casa (com o nome)", Vector2(at.x + 28, y + 5), 15, Color.WHITE)
	y += 26
	draw_colored_polygon(PackedVector2Array([Vector2(at.x + 10, y - 8), Vector2(at.x + 3, y + 6), Vector2(at.x + 17, y + 6)]), Color.WHITE)
	_txt("Você", Vector2(at.x + 28, y + 5), 15, Color.WHITE)
	draw_circle(Vector2(at.x + 100, y), 6, Color(0.3, 0.8, 1.0))
	_txt("Amigos", Vector2(at.x + 114, y + 5), 15, Color.WHITE)
	y += 40
	var m: Node = world.missao
	if _here() and m and m.has_method("objective_text"):
		_txt("OBJETIVO", Vector2(at.x, y), 16, Color(1.0, 0.85, 0.55))
		y += 22
		var words := str(m.objective_text()).split(" ")
		var line := ""
		for wd in words:
			if _font.get_string_size(line + " " + wd, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 320:
				_txt(line, Vector2(at.x, y), 15, Color(0.9, 0.92, 0.95))
				y += 20
				line = wd
			else:
				line = (line + " " + wd).strip_edges()
		_txt(line, Vector2(at.x, y), 15, Color(0.9, 0.92, 0.95))

func _txt(t: String, pos: Vector2, fs: int, col: Color) -> void:
	draw_string_outline(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color.BLACK)
	draw_string(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
