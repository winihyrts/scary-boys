extends Control
## Ícone de habilidade desenhado por código (sem imagem), com tecla e recarga.
## Se existir res://assets/ui/habilidades/<arquivo>.png, a imagem é usada no lugar do desenho.

var kind := "estrela"
var color := Color.WHITE
var key := ""
var forte := false
var key_centro := false # tecla num selo no meio de baixo (painel do herói)
var cd_left := 0.0
var cd_total := 1.0
var texture: Texture2D
var custo := 0 # moedas que a habilidade custa (CEO das Apostas); 0 = não mostra
var sem_moedas := false # sem moedas suficientes: ícone apagado
var _peak := 0.1 # maior recarga vista (quando o total não é conhecido)
var _font: Font = preload("res://assets/ui/Bungee.ttf")

func set_icon(new_kind: String, new_color: Color, image := "") -> void:
	kind = new_kind
	color = new_color
	texture = null
	if image != "":
		var path := "res://assets/ui/habilidades/%s.png" % image
		if ResourceLoader.exists(path):
			texture = load(path)
	queue_redraw()

## total = 0 quando não se sabe a recarga total: usa a maior já vista desde que começou.
func set_cooldown(left: float, total: float) -> void:
	if left > cd_left + 0.25:
		_peak = left
	if absf(left - cd_left) > 0.04 or (left <= 0.0) != (cd_left <= 0.0):
		cd_left = left
		cd_total = total if total > 0.0 else max(_peak, 0.1)
		queue_redraw()

func set_cost(new_cost: int, poor: bool) -> void:
	if new_cost != custo or poor != sem_moedas:
		custo = new_cost
		sem_moedas = poor
		queue_redraw()

func _draw() -> void:
	var s: float = min(size.x, size.y)
	var r := Rect2(Vector2.ZERO, Vector2(s, s))
	var bg := StyleBoxFlat.new()
	bg.bg_color = color.darkened(0.72)
	bg.border_color = Color("ffb64d") if forte else color.darkened(0.1)
	bg.set_border_width_all(3 if forte else 2)
	bg.set_corner_radius_all(int(s * 0.16))
	if texture:
		# arte com fundo e borda próprios: ocupa o quadro inteiro; a forte ganha só o contorno dourado
		draw_texture_rect(texture, r, false)
		if forte:
			var gold := StyleBoxFlat.new()
			gold.draw_center = false
			gold.border_color = Color("ffb64d")
			gold.set_border_width_all(3)
			gold.set_corner_radius_all(int(s * 0.16))
			draw_style_box(gold, r)
	else:
		draw_style_box(bg, r)
		draw_set_transform(Vector2(s * 0.5, s * 0.5), 0.0, Vector2.ONE * s / 64.0)
		_glyph()
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if cd_left > 0.0:
		var f := clampf(cd_left / cd_total, 0.0, 1.0)
		var pts := PackedVector2Array([r.get_center()])
		var steps := 24
		for i in steps + 1:
			var a := -PI / 2.0 + TAU * f * float(i) / steps
			pts.append(r.get_center() + Vector2(cos(a), sin(a)) * s * 0.75)
		draw_colored_polygon(_clip(pts, r), Color(0, 0, 0, 0.62))
		var txt := str(ceili(cd_left))
		var fs := int(s * 0.36)
		var w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(_font, Vector2((s - w) * 0.5, s * 0.62), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color.BLACK)
		draw_string(_font, Vector2((s - w) * 0.5, s * 0.62), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	if sem_moedas and cd_left <= 0.0:
		draw_rect(r, Color(0, 0, 0, 0.55))
	if custo > 0:
		var cfs := int(s * 0.24)
		var ctxt := str(custo)
		var cw := _font.get_string_size(ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x
		var cc := Vector2(s - cfs * 0.75, cfs * 0.75)
		draw_circle(cc, cfs * 0.72, Color(0.35, 0.25, 0.05) if sem_moedas else Color(1, 0.78, 0.15))
		draw_arc(cc, cfs * 0.72, 0, TAU, 20, Color(0.25, 0.15, 0.02), 2.0)
		draw_string(_font, cc + Vector2(-cw * 0.5, cfs * 0.36), ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, Color(1, 0.4, 0.35) if sem_moedas else Color(0.2, 0.1, 0.0))
	if key != "" and key_centro:
		var kfs2 := int(s * 0.2)
		var kw2 := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, kfs2).x
		var bw := maxf(kw2 + 14, kfs2 + 14)
		var badge := Rect2(Vector2((s - bw) * 0.5, s - kfs2 * 0.55), Vector2(bw, kfs2 + 8))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("120a1e")
		sb.border_color = Color("ffb64d") if forte else Color("b07cff")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int((kfs2 + 8) * 0.45))
		sb.corner_detail = 1
		draw_style_box(sb, badge)
		draw_string(_font, badge.position + Vector2((bw - kw2) * 0.5, kfs2 + 2), key, HORIZONTAL_ALIGNMENT_LEFT, -1, kfs2, Color.WHITE)
	elif key != "":
		var kfs := int(s * 0.22)
		var kw := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, kfs).x
		var box := Rect2(Vector2(2, s - kfs - 6), Vector2(kw + 8, kfs + 4))
		draw_rect(box, Color(0, 0, 0, 0.7))
		draw_string(_font, box.position + Vector2(4, kfs), key, HORIZONTAL_ALIGNMENT_LEFT, -1, kfs, Color("ffd36b") if forte else Color.WHITE)

## Corta o "pedaço de pizza" da recarga pro quadrado do ícone.
func _clip(pts: PackedVector2Array, r: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y)))
	return out

# Desenhos num quadro de -32..32.
func _glyph() -> void:
	var c := color.lightened(0.25)
	var hot := Color(1, 0.95, 0.75)
	match kind:
		"moeda":
			draw_circle(Vector2.ZERO, 20.0, Color(0.55, 0.4, 0.05))
			draw_circle(Vector2.ZERO, 17.0, c)
			draw_arc(Vector2.ZERO, 12.0, 0, TAU, 20, color.darkened(0.35), 2.5)
			draw_line(Vector2(0, -10), Vector2(0, 10), color.darkened(0.45), 3.0)
			draw_arc(Vector2(0, -3), 5.0, PI * 0.1, PI * 1.5, 10, color.darkened(0.45), 3.0)
			draw_arc(Vector2(0, 3), 5.0, -PI * 0.9, PI * 0.5, 10, color.darkened(0.45), 3.0)
		"onda":
			for i in 3:
				draw_arc(Vector2(0, 8), 8.0 + i * 8.0, PI * 1.1, PI * 1.9, 16, c if i != 1 else hot, 4.0)
			draw_circle(Vector2(0, 8), 5.0, c)
		"sombra":
			draw_circle(Vector2(0, 0), 20.0, c)
			draw_circle(Vector2(9, -6), 18.0, color.darkened(0.72))
		"bola":
			draw_circle(Vector2(0, 0), 17.0, Color(0.85, 1.0, 0.3))
			draw_arc(Vector2(-14, 0), 14.0, -0.9, 0.9, 10, Color.WHITE, 3.0)
			draw_arc(Vector2(14, 0), 14.0, PI - 0.9, PI + 0.9, 10, Color.WHITE, 3.0)
			for i in 3:
				draw_line(Vector2(-30, 10 + i * 6), Vector2(-20, 6 + i * 4), c, 2.0)
		"seta":
			draw_colored_polygon(PackedVector2Array([Vector2(-22, -8), Vector2(4, -8), Vector2(4, -18), Vector2(24, 0), Vector2(4, 18), Vector2(4, 8), Vector2(-22, 8)]), c)
			draw_line(Vector2(-28, -14), Vector2(-16, -14), hot, 3.0)
			draw_line(Vector2(-30, 14), Vector2(-18, 14), hot, 3.0)
		"rabisco":
			var pts := PackedVector2Array([Vector2(-20, 14), Vector2(-10, -16), Vector2(0, 12), Vector2(8, -14), Vector2(18, 10), Vector2(22, -4)])
			draw_polyline(pts, Color.WHITE, 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(14, -22), Vector2(24, -12), Vector2(10, 2), Vector2(4, 4), Vector2(6, -6)]), c)
		"copo":
			draw_colored_polygon(PackedVector2Array([Vector2(-14, -18), Vector2(14, -18), Vector2(10, 20), Vector2(-10, 20)]), Color(1, 1, 1, 0.35))
			draw_colored_polygon(PackedVector2Array([Vector2(-12, -4), Vector2(12, -4), Vector2(10, 20), Vector2(-10, 20)]), c)
			draw_line(Vector2(6, -26), Vector2(2, -4), Color(1, 0.4, 0.5), 3.0)
		"buff":
			for i in 2:
				var y := -4.0 + i * 16.0
				draw_colored_polygon(PackedVector2Array([Vector2(-18, y), Vector2(0, y - 16), Vector2(18, y), Vector2(10, y), Vector2(0, y - 8), Vector2(-10, y)]), c if i == 0 else hot)
		"estrela":
			var star := PackedVector2Array()
			for i in 16:
				var rad := 26.0 if i % 2 == 0 else 11.0
				var a := -PI / 2.0 + TAU * i / 16.0
				star.append(Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(star, c)
			draw_circle(Vector2.ZERO, 8.0, hot)
		"garra":
			for i in 3:
				var x := -14.0 + i * 13.0
				draw_colored_polygon(PackedVector2Array([Vector2(x - 6, 20), Vector2(x + 10, -24), Vector2(x + 2, 20)]), c if i != 1 else hot)
		"meteoro":
			for i in 3:
				draw_line(Vector2(-26 + i * 6, -26 + i * 2), Vector2(-4 + i * 4, -4 + i * 3), Color(1, 0.6, 0.2, 0.8), 4.0)
			draw_circle(Vector2(6, 6), 13.0, Color(0.45, 0.25, 0.15))
			draw_circle(Vector2(4, 4), 7.0, Color(1, 0.55, 0.15))
		"gelo":
			for i in 3:
				var a := TAU * i / 6.0
				var d := Vector2(cos(a), sin(a)) * 24.0
				draw_line(-d, d, c, 4.0)
				draw_line(d * 0.6, d * 0.6 + d.rotated(0.8) * 0.3, c, 3.0)
				draw_line(-d * 0.6, -d * 0.6 - d.rotated(0.8) * 0.3, c, 3.0)
			draw_circle(Vector2.ZERO, 5.0, Color.WHITE)
		"bomba":
			draw_circle(Vector2(-2, 6), 18.0, Color(0.15, 0.15, 0.2))
			draw_circle(Vector2(-8, 0), 5.0, Color(1, 1, 1, 0.35))
			draw_line(Vector2(8, -8), Vector2(16, -20), Color(0.8, 0.7, 0.5), 3.0)
			draw_circle(Vector2(17, -22), 5.0, Color(1, 0.7, 0.2))
		"cura":
			draw_rect(Rect2(-7, -22, 14, 44), c)
			draw_rect(Rect2(-22, -7, 44, 14), c)
			draw_rect(Rect2(-4, -19, 8, 38), hot)
		"escudo":
			draw_colored_polygon(PackedVector2Array([Vector2(-20, -20), Vector2(20, -20), Vector2(18, 4), Vector2(0, 24), Vector2(-18, 4)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -12), Vector2(10, -12), Vector2(9, 2), Vector2(0, 12), Vector2(-9, 2)]), color.darkened(0.3))
		"chama":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -28), Vector2(14, -6), Vector2(18, 10), Vector2(8, 24), Vector2(-8, 24), Vector2(-18, 10), Vector2(-12, -4), Vector2(-4, 4)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -6), Vector2(8, 8), Vector2(4, 20), Vector2(-4, 20), Vector2(-8, 8)]), hot)
		"rolar":
			draw_arc(Vector2.ZERO, 18.0, -PI * 0.9, PI * 0.6, 20, c, 5.0)
			var tip := Vector2(cos(PI * 0.6), sin(PI * 0.6)) * 18.0
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-10, -4), tip + Vector2(8, -6), tip + Vector2(2, 10)]), c)
		_:
			draw_circle(Vector2.ZERO, 18.0, c)
