extends Control
## Ícone da Moeda Fantasmagórica. Se existir assets/ui/moeda_fantasmagorica.png, usa a imagem;
## senão desenha uma moeda provisória (roxa, com um fantasminha).

const IMAGEM := "res://assets/ui/moeda_fantasmagorica.png"
var _tex: Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(IMAGEM):
		_tex = load(IMAGEM)

func _draw() -> void:
	var r: float = min(size.x, size.y) / 2.0
	var c := size / 2.0
	if _tex:
		draw_texture_rect(_tex, Rect2(c - Vector2(r, r), Vector2(r, r) * 2), false)
		return
	draw_circle(c, r, Color("4b2a86"))
	draw_circle(c, r * 0.86, Color("8f6cff"))
	draw_arc(c, r * 0.72, 0, TAU, 32, Color("d9ccff"), max(1.0, r * 0.08))
	# fantasminha: cabeça redonda + barra ondulada
	var w := r * 0.5
	draw_circle(c + Vector2(0, -r * 0.12), w * 0.62, Color("f4efff"))
	draw_rect(Rect2(c + Vector2(-w * 0.62, -r * 0.12), Vector2(w * 1.24, w * 0.7)), Color("f4efff"))
	for k in 3:
		draw_circle(c + Vector2(-w * 0.42 + k * w * 0.42, -r * 0.12 + w * 0.7), w * 0.2, Color("f4efff"))
	draw_circle(c + Vector2(-w * 0.22, -r * 0.16), w * 0.11, Color("2a1650"))
	draw_circle(c + Vector2(w * 0.22, -r * 0.16), w * 0.11, Color("2a1650"))
