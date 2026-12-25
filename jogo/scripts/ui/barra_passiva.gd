extends Control
## Barrinha da passiva no painel do herói (Fome do Devorador, seguidores do Mister, moedas do CEO...).
## Recebe o dicionário de kit.hud_meter(): valor, max, cor, texto, partes (marcas) e marca (um ponto especial).

var info := {}
var _font: Font = preload("res://assets/ui/Bungee.ttf")
var _shown := 0.0 # valor desenhado (anda suave até o real)

func show_meter(m: Dictionary) -> void:
	visible = not m.is_empty()
	if m.hash() != info.hash():
		info = m
		queue_redraw()

func _process(delta: float) -> void:
	if not visible or info.is_empty():
		return
	var target := clampf(float(info.get("valor", 0.0)) / maxf(float(info.get("max", 1.0)), 0.001), 0.0, 1.0)
	if absf(target - _shown) > 0.002:
		_shown = move_toward(_shown, target, delta * 3.0)
		queue_redraw()

func _draw() -> void:
	if info.is_empty():
		return
	var r := Rect2(Vector2.ZERO, size)
	var cor: Color = info.get("cor", Color(0.7, 0.4, 1))
	var cut := int(size.y * 0.5)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("150d22")
	bg.border_color = Color("5a2fa0")
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(cut)
	bg.corner_detail = 1
	draw_style_box(bg, r)
	if _shown > 0.001:
		var fill := StyleBoxFlat.new()
		fill.bg_color = cor
		fill.border_color = cor.lightened(0.45)
		fill.border_width_top = 2
		fill.set_corner_radius_all(cut)
		fill.corner_detail = 1
		draw_style_box(fill, Rect2(Vector2(2, 2), Vector2(maxf((size.x - 4) * _shown, size.y - 4), size.y - 4)))
	var partes := int(info.get("partes", 0))
	if partes > 1 and partes <= 20:
		for i in range(1, partes):
			var x := 2 + (size.x - 4) * float(i) / partes
			draw_line(Vector2(x, 3), Vector2(x, size.y - 3), Color(0, 0, 0, 0.55), 2.0)
	var marca := int(info.get("marca", 0))
	if marca > 0 and float(info.get("max", 0)) > 0:
		var xm := 2 + (size.x - 4) * marca / float(info["max"])
		draw_line(Vector2(xm, -3), Vector2(xm, size.y + 3), Color(1, 1, 1, 0.9), 2.0)
	var t := str(info.get("texto", ""))
	var fs := int(size.y * 0.72)
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2((size.x - w) * 0.5, size.y * 0.5 + fs * 0.36)
	draw_string_outline(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
	draw_string(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
