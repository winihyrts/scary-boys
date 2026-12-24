extends RefCounted
## Monta o modelo da arma (em blocos, no estilo do jogo) que aparece na mão do personagem.
## A arma é montada em pé: o cabo fica na origem e a lâmina aponta pra cima (+Y).
## Arte do Codex (opcional): res://assets/itens/arma_<visual>/arma_<visual>.glb substitui o modelo feito aqui.

const RARITY_GLOW := {"comum": 0.0, "raro": 0.4, "epico": 0.8, "lendario": 1.2, "unico": 1.6}

static func build(look: String) -> Node3D:
	var parts := look.split(":")
	var visual := parts[0] if parts.size() > 0 else "espada"
	var raridade := parts[1] if parts.size() > 1 else "comum"
	var root := Node3D.new()
	root.name = "Arma"
	var custom := "res://assets/itens/arma_%s/arma_%s.glb" % [visual, visual]
	if ResourceLoader.exists(custom):
		root.add_child((load(custom) as PackedScene).instantiate())
		return root
	var rar: Dictionary = Itens.RARIDADES.get(raridade, Itens.RARIDADES["comum"])
	var accent: Color = rar["cor"]
	var glow: float = RARITY_GLOW.get(raridade, 0.0)
	var wood := _mat(Color("6b4426"), 0.0, accent)
	var metal := _mat(Color("c9ced8"), glow * 0.1, accent)
	var gem := _mat(accent, max(glow, 0.5), accent)
	var dark := _mat(Color("3a3440"), 0.0, accent)
	match visual:
		"espada":
			_box(root, Vector3(0.07, 0.24, 0.07), Vector3(0, 0.0, 0), wood)
			_box(root, Vector3(0.32, 0.06, 0.1), Vector3(0, 0.14, 0), dark)
			_box(root, Vector3(0.1, 0.78, 0.04), Vector3(0, 0.56, 0), metal)
			_box(root, Vector3(0.06, 0.1, 0.03), Vector3(0, 1.0, 0), metal)
			_box(root, Vector3(0.07, 0.07, 0.07), Vector3(0, -0.15, 0), gem)
		"machado":
			_box(root, Vector3(0.07, 0.95, 0.07), Vector3(0, 0.33, 0), wood)
			_box(root, Vector3(0.36, 0.3, 0.05), Vector3(0.16, 0.7, 0), metal)
			_box(root, Vector3(0.06, 0.4, 0.06), Vector3(0.34, 0.7, 0), gem)
		"martelo":
			_box(root, Vector3(0.08, 0.9, 0.08), Vector3(0, 0.3, 0), wood)
			_box(root, Vector3(0.44, 0.26, 0.26), Vector3(0, 0.8, 0), metal)
			_box(root, Vector3(0.46, 0.06, 0.28), Vector3(0, 0.8, 0), gem)
		"adaga":
			_box(root, Vector3(0.06, 0.16, 0.06), Vector3(0, 0.0, 0), wood)
			_box(root, Vector3(0.2, 0.05, 0.08), Vector3(0, 0.1, 0), dark)
			_box(root, Vector3(0.08, 0.4, 0.03), Vector3(0, 0.32, 0), metal)
			_box(root, Vector3(0.05, 0.05, 0.05), Vector3(0, -0.1, 0), gem)
		"lanca":
			_box(root, Vector3(0.06, 1.4, 0.06), Vector3(0, 0.45, 0), wood)
			_box(root, Vector3(0.14, 0.3, 0.04), Vector3(0, 1.28, 0), metal)
			_box(root, Vector3(0.12, 0.05, 0.1), Vector3(0, 1.1, 0), gem)
		_:
			_box(root, Vector3(0.1, 0.8, 0.04), Vector3(0, 0.4, 0), metal)
	if glow >= 1.2:
		var light := OmniLight3D.new()
		light.light_color = accent
		light.light_energy = 0.6
		light.omni_range = 1.6
		light.position = Vector3(0, 0.6, 0)
		root.add_child(light)
	return root

static func _mat(color: Color, emission: float, accent: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	if emission > 0:
		m.emission_enabled = true
		m.emission = accent
		m.emission_energy_multiplier = emission
	return m

static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
