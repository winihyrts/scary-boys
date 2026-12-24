extends Node3D

@export var tipo := ""
@export var raio := 1.0
@export var cor := Color.WHITE
@export var duracao := 0.4
var tempo := 0.0
var ink := StandardMaterial3D.new()
var shape := ImmediateMesh.new()
var seed_angle := 0.0

func _ready() -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.vertex_color_use_as_albedo = true
	mesh.material_override = ink
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	seed_angle = fmod(float(get_instance_id() % 997), TAU)
	_process(0.0)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	shape.surface_set_color(tint)
	for v in [a, b, c, c, d, a]:
		shape.surface_add_vertex(v)

func ring(r: float, w: float, y: float, tint: Color, dashed: bool) -> void:
	for i in 48:
		if dashed and i % 4 == 0: continue
		var u := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 48)
		var v := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 48)
		var h := Vector3.UP * y
		quad(h + u * r, h + v * r, h + v * (r - w), h + u * (r - w), tint)

func _process(delta: float) -> void:
	tempo += delta
	var t := clampf(tempo / maxf(0.01, duracao), 0, 1)
	if t >= 1:
		queue_free()
		return
	var p := 1.0 - pow(1.0 - t, 3.0)
	var cyan := tipo in ["garras_abrir", "manicure_corte", "de_perfil_fumaca"]
	var accent := Color("23dbff") if cyan else Color("ff7020")
	ink.albedo_color.a = cor.a * (1.0 - t * t)
	shape.clear_surfaces()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if tipo in ["rodizio_tremor", "barrigada"]:
		ring(raio * (0.22 + 0.78 * p), 0.17 * (1.1 - t), 0.072, cor.lightened(0.3), false)
		ring(raio * (0.15 + 0.68 * p), 0.08, 0.09, accent, true)
		if tipo == "rodizio_tremor": ring(raio, 0.048, 0.06, accent, true)
	if tipo in ["manicure_corte", "garras_abrir"]:
		var angle := 0.55 if tipo == "garras_abrir" else seed_angle
		var axis := Vector3(cos(angle), 0.32, sin(angle)).normalized()
		var side := axis.cross(Vector3.UP).normalized()
		for k in [-1, 0, 1]:
			var center: Vector3 = Vector3.UP * (0.8 + 0.46 * t) + side * k * 0.24
			var span := raio * (1.0 - 0.16 * absf(k))
			var a := center - axis * span * (1.0 - t)
			var b := center + axis * span * p
			var mid := (a + b) * 0.5
			quad(a, mid + side * 0.102, b, mid - side * 0.102, accent)
			quad(a, mid + side * 0.047, b, mid - side * 0.047, Color.WHITE)
	for j in 15:
		var direction := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4 + seed_angle)
		var f := (j % 5 + 1) * 0.19
		var center := direction * raio * (0.27 + 0.68 * f) * p + Vector3.UP * (0.14 + (0.32 + f) * 4 * t * (1 - t))
		if tipo in ["de_perfil_fumaca", "comida"]:
			center.y = 0.25 + (1.0 + f) * t
		var width := (0.055 + 0.057 * f) * (1 - t)
		if tipo == "de_perfil_fumaca": width *= 2.2
		var u := Vector3.RIGHT * width
		var v := Vector3(0, width, width)
		quad(center - u, center + v, center + u, center - v, accent if j % 2 else cor.lightened(0.42))
	shape.surface_end()
