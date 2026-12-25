extends Node3D
## Ondas sonoras do alto-falante do Mister: arcos brilhantes que saem da boca e abrem em cone até o alcance.
## Feito só com blocos (como o resto dos efeitos sem arte). forte = o grito do 3º golpe (mais arcos, mais longe).

var dir := Vector3.FORWARD
var alcance := 5.5
var abertura := 0.45 # meia abertura do cone (radianos)
var cor := Color(0.95, 0.78, 0.2)
var forte := false

const TEMPO := 0.38
var _arcs: Array = [] # [Node3D, atraso]
var _t := 0.0

func _ready() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var n_arcs := 5 if forte else 3
	for k in n_arcs:
		var arc := Node3D.new()
		add_child(arc)
		var c := cor.lerp(Color.WHITE, 0.35 if k % 2 == 0 else 0.0)
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.2
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var segs := 9 if forte else 7
		for s in segs:
			var a := lerpf(-abertura, abertura, float(s) / float(segs - 1))
			var b := MeshInstance3D.new()
			b.mesh = mesh
			b.material_override = m
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# segmento do arco (raio 1): girado pra acompanhar a curva
			b.position = Vector3(sin(a), 0, -cos(a))
			b.rotation.y = -a
			b.scale = Vector3(2.0 * sin(abertura) / segs * 1.25, 0.12 if not forte else 0.16, 0.07)
			arc.add_child(b)
		_arcs.append([arc, k * (0.06 if forte else 0.08), m])
	look_at(global_position + Vector3(dir.x, 0, dir.z), Vector3.UP)

func _process(delta: float) -> void:
	_t += delta
	var done := true
	for it in _arcs:
		var arc: Node3D = it[0]
		var k := clampf((_t - float(it[1])) / TEMPO, 0.0, 1.0)
		if k < 1.0:
			done = false
		arc.visible = k > 0.0 and k < 1.0
		var r := lerpf(0.4, alcance, ease(k, 0.6))
		arc.scale = Vector3(r, 1.0 + k * (1.5 if forte else 0.8), r)
		(it[2] as StandardMaterial3D).albedo_color.a = 1.0 - k * k
	if done:
		queue_free()
