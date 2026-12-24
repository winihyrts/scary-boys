extends Node3D
## Adereços só visuais. Um lote por forma e acabamento, sem colisões.
var groups := {}
var random := RandomNumberGenerator.new()
const SLATE="354564"
const DARK="18263f"
const GOLD="c68a48"
const EDGE="516783"
const AQUA="28eddc"
const HOT="ff962c"

func piece(pos: Vector3, dims: Vector3, tint: String, angle:=0.0, tip:=false, lean:=0.0) -> void:
	var k := tint+("!" if tip else "")
	if not groups.has(k): groups[k]=[]
	var basis := Basis(Vector3.UP,angle)*Basis(Vector3.BACK,lean)
	groups[k].append(Transform3D(basis.scaled_local(dims),pos))

## Peça de cenário do Codex (assets/mapa/<nome>.glb), se existir. Devolve true se colocou.
var _props := {}
func prop(name: String, pos: Vector3, angle := 0.0, lean := 0.0) -> bool:
	if not _props.has(name):
		var path := "res://assets/mapa/%s.glb" % name
		_props[name] = load(path) if ResourceLoader.exists(path) else null
	if _props[name] == null:
		return false
	var node: Node3D = _props[name].instantiate()
	node.position = pos
	node.rotation = Vector3(0, angle, lean)
	add_child(node)
	return true

func commit() -> void:
	for k in groups:
		var model: PrimitiveMesh
		if k.ends_with("!"):
			var c := CylinderMesh.new()
			c.radial_segments=5
			c.rings=0
			c.top_radius=0
			c.bottom_radius=0.5
			c.height=1.0
			model=c
		else: model=BoxMesh.new()
		var tint: String=k.left(6)
		var mat := StandardMaterial3D.new()
		mat.albedo_color=Color(tint)
		if tint in [AQUA,HOT,"fff1a1","188da4","ffcf7a","ff2a1a",MUSH,FRUIT]:
			mat.emission_enabled=true
			mat.emission=Color(tint)
			mat.emission_energy_multiplier=1.28
		model.material=mat
		var batch := MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=model
		batch.instance_count=groups[k].size()
		for i in groups[k].size(): batch.set_instance_transform(i,groups[k][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	groups.clear()

## Clima sombrio: ossos, crânios, manchas escuras, teias, velas (e lápides no cemitério).
const BONE="d8cfb8"
const STAIN="2a0709"
const WEB="9a9aa6"
const WAX="e9dfc4"
const FLAME="ffcf7a"
const STONE="5a5e60"
func _macabre(w) -> void:
	var grave: bool = str(w.chapter.get("id","")) == "cap6"
	var tema: String = str(w.chapter.get("tema",""))
	var keep := {}
	for m in ["S","B"]:
		for c in w._cells_of(m): keep[c]=true
	for y in w._rows.size():
		for x in w._rows[y].length():
			var ch: String = w._cell_at(x,y)
			if ch == "#": continue
			var c: Vector3 = w._cell_center(Vector2i(x,y))
			var near_keep := false
			for k in keep:
				if abs(k.x-x)+abs(k.y-y) < 4: near_keep = true
			if near_keep: continue
			var h: int = (x*73856093) ^ (y*19349663)
			h = abs(h) % 997
			var wall_dir := Vector3.ZERO
			for d in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
				if w._cell_at(x+d.x,y+d.y)=="#": wall_dir = Vector3(d.x,0,d.y)
			if tema == "ilha":
				_island_prop(w, c, wall_dir, h)
				continue
			if tema == "floresta":
				_forest_prop(w, c, wall_dir, h)
				continue
			if h % 19 == 3:
				# mancha escura no chão
				for k in 3:
					var off := Vector3(random.randf_range(-.6,.6),0,random.randf_range(-.6,.6))
					piece(c+off+Vector3.UP*.012, Vector3(random.randf_range(.3,.9),.01,random.randf_range(.25,.7)), STAIN, random.randf_range(0,PI))
			if wall_dir != Vector3.ZERO and h % 13 == 5:
				# pilha de ossos com crânio, encostada na parede
				var base := c + wall_dir*.55
				if prop("ossos", base, random.randf_range(0, TAU)): continue
				for k in 5:
					piece(base+Vector3(random.randf_range(-.35,.35),.05+k*.02,random.randf_range(-.25,.25)), Vector3(.5,.06,.07), BONE, random.randf_range(0,PI))
				var skull := base+Vector3(random.randf_range(-.2,.2),.16,0)
				piece(skull, Vector3(.24,.22,.26), BONE, random.randf_range(-.5,.5))
				piece(skull-wall_dir*.13+Vector3(.05,.02,0), Vector3(.06,.06,.02), STAIN, 0)
				piece(skull-wall_dir*.13+Vector3(-.05,.02,0), Vector3(.06,.06,.02), STAIN, 0)
			if wall_dir != Vector3.ZERO and h % 23 == 7:
				# velas derretidas
				var base := c + wall_dir*.6
				if prop("velas", base, random.randf_range(0, TAU)): continue
				for k in 3:
					var hh := random.randf_range(.12,.32)
					var spot := base+Vector3(random.randf_range(-.3,.3),0,random.randf_range(-.2,.2))
					piece(spot+Vector3.UP*hh*.5, Vector3(.07,hh,.07), WAX)
					piece(spot+Vector3.UP*(hh+.04), Vector3(.05,.07,.05), FLAME, 0, true)
			if wall_dir != Vector3.ZERO and h % 17 == 11:
				# teia no canto alto
				var side := Vector3(wall_dir.z,0,-wall_dir.x)
				if prop("teia", c+wall_dir*.85+side*.6+Vector3.UP*2.2, atan2(side.x,side.z)): continue
				piece(c+wall_dir*.85+side*.6+Vector3.UP*2.2, Vector3(.9,.9,.02), WEB, atan2(side.x,side.z), false, PI/4)
			if grave and ch == "." and wall_dir == Vector3.ZERO and h % 9 == 2:
				# lápide torta
				var lean := random.randf_range(-.25,.25)
				var a := random.randf_range(-.3,.3)
				if prop("cruz" if h % 4 == 0 else "lapide", c, a, lean): continue
				piece(c+Vector3.UP*.4, Vector3(.6,.8,.14), STONE, a, false, lean)
				piece(c+Vector3.UP*.82, Vector3(.42,.12,.15), STONE, a, false, lean)
				piece(c+Vector3(0,.02,.5).rotated(Vector3.UP,a), Vector3(.7,.04,1.0), STAIN, a)

## Ilha da Fome · Ato 1: resort de praia destruído (palmeiras, caixas quebradas, frutas, mesas viradas).
const TRUNK="7a5a3a"
const LEAF="3f7a3a"
const LEAF2="2c5a34"
const CRATE="9a6a3a"
const PLANK="6a4a2a"
const CLOTH="c8b8a0"
const FRUIT="ff5a3a"
const MUSH="c48cff"
func _palm(c: Vector3, lean: float, angle: float) -> void:
	if prop("palmeira", c, angle, lean): return
	var top := c
	for k in 6:
		top = c + Vector3(sin(angle) * lean * k * 0.5, 0.4 + k * 0.55, cos(angle) * lean * k * 0.5)
		piece(top, Vector3(.28, .5, .28), TRUNK, angle + k * .2)
	for k in 5:
		var a := angle + TAU * k / 5.0
		piece(top + Vector3(sin(a) * .7, .1, cos(a) * .7), Vector3(1.5, .06, .4), LEAF if k % 2 == 0 else LEAF2, a + PI / 2, false, .35)
func _island_prop(w, c: Vector3, wall_dir: Vector3, h: int) -> void:
	if wall_dir != Vector3.ZERO and h % 11 == 4:
		_palm(c + wall_dir * .45, random.randf_range(.1, .3), random.randf_range(0, TAU))
	elif h % 17 == 6:
		# caixas de comida quebradas
		if prop("caixa", c, random.randf_range(0, TAU)): return
		var a := random.randf_range(0, TAU)
		piece(c + Vector3.UP * .3, Vector3(.7, .6, .7), CRATE, a)
		piece(c + Vector3(.5, .05, .3), Vector3(.8, .08, .18), PLANK, a + .7)
		piece(c + Vector3(-.4, .05, .4), Vector3(.6, .08, .16), PLANK, a - .4)
		for k in 3:
			piece(c + Vector3(random.randf_range(-.6, .6), .1, random.randf_range(-.6, .6)), Vector3(.16, .16, .16), FRUIT, 0, true)
	elif h % 23 == 9:
		# mesa de banquete virada com toalha
		var a := random.randf_range(0, TAU)
		piece(c + Vector3.UP * .45, Vector3(1.4, .1, .8), PLANK, a, false, 1.1)
		piece(c + Vector3.UP * .05, Vector3(1.6, .03, 1.0), CLOTH, a + .3)
		piece(c + Vector3(.3, .08, -.2), Vector3(.35, .04, .35), "e8e4dc", a)
	elif h % 19 == 3:
		for k in 3:
			piece(c + Vector3(random.randf_range(-.6, .6), .012, random.randf_range(-.6, .6)), Vector3(random.randf_range(.3, .8), .01, random.randf_range(.25, .6)), STAIN, random.randf_range(0, PI))
## Ilha da Fome · Ato 2: floresta (árvores, troncos caídos, arbustos, cogumelos brilhando).
func _forest_prop(w, c: Vector3, wall_dir: Vector3, h: int) -> void:
	if wall_dir != Vector3.ZERO and h % 7 == 2:
		if prop("arvore", c + wall_dir * .4, random.randf_range(0, TAU)): return
		var base := c + wall_dir * .4
		var tall := random.randf_range(2.2, 3.2)
		piece(base + Vector3.UP * tall * .5, Vector3(.35, tall, .35), TRUNK, random.randf_range(0, TAU))
		for k in 3:
			piece(base + Vector3.UP * (tall + .1 + k * .55), Vector3(1.8 - k * .45, .9, 1.8 - k * .45), LEAF2 if k == 1 else LEAF, random.randf_range(0, TAU), true)
	elif h % 19 == 5:
		if prop("tronco", c, random.randf_range(0, TAU)): return
		piece(c + Vector3.UP * .22, Vector3(1.8, .42, .42), TRUNK, random.randf_range(0, TAU))
	elif h % 13 == 8:
		for k in 3:
			piece(c + Vector3(random.randf_range(-.6, .6), .25, random.randf_range(-.6, .6)), Vector3(.6, .5, .6), LEAF2, random.randf_range(0, TAU))
	elif h % 29 == 11:
		for k in 4:
			var spot := c + Vector3(random.randf_range(-.5, .5), 0, random.randf_range(-.5, .5))
			piece(spot + Vector3.UP * .1, Vector3(.06, .2, .06), "e8e0d0")
			piece(spot + Vector3.UP * .22, Vector3(.2, .07, .2), MUSH, 0, true)

func build(w) -> void:
	random.seed=785
	var grave: bool = str(w.chapter.get("id","")) == "cap6" or str(w.chapter.get("tema","")) != "" # cemitério e ilha: sem cristais
	for y in w._rows.size():
		for x in w._rows[y].length():
			if w._cell_at(x,y)!="#" or not w._touches_floor(x,y): continue
			var center: Vector3=w._cell_center(Vector2i(x,y))
			var ix: int=x*17+y*7
			if ix%5==0:
				piece(center+Vector3.UP*2.64,Vector3(1.96,.13,1.96),SLATE)
				piece(center+Vector3.UP*2.71,Vector3(.43,.02,.43),EDGE,PI/4)
			for dir in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
				if w._cell_at(x+dir.x,y+dir.y)=="#":continue
				var d:=Vector3(dir.x,0,dir.y)
				var a:=atan2(d.x,d.z)
				var o:=center+d
				piece(o+Vector3.UP*2.52,Vector3(2,.17,.21),EDGE,a)
				piece(o+Vector3.UP*2.36,Vector3(2,.15,.13),DARK,a)
				piece(o+Vector3.UP*.19,Vector3(2,.38,.31),DARK,a)
				if ix%3==0:
					piece(o+Vector3.UP*1.41,Vector3(.59,2.82,.54),SLATE,a)
					for h in [.33,2.41,2.78]:
						piece(o+Vector3.UP*h,Vector3(.85,.21,.76),EDGE,a)
					piece(o+Vector3.UP*2.57,Vector3(.65,.1,.59),GOLD,a)
					piece(o+Vector3.UP*2.91,Vector3(.37,.06,.37),DARK,a+PI/4)
				if ix%7==1:
					var b:=o+d*.18
					piece(b+Vector3.UP*1.55,Vector3(1.0,1.64,.06),"982741",a)
					for h in [.85,2.38]:
						piece(b+Vector3.UP*h,Vector3(1.08,.095,.14),GOLD,a)
					piece(b+d*.045+Vector3.UP*1.63,Vector3(.4,.4,.06),"ffbd56",a,false,PI/4)
				if ix%5==2 and not grave:
					for k in 4:
						var q:=o+d*.32+Vector3.UP*.29+Vector3(d.z,0,-d.x)*(k-1.5)*.23
						var h:=random.randf_range(.32,1.14)
						piece(q+Vector3.UP*h*.42,Vector3(.24,h,.25),"188da4",a,false,(1.5-k)*.28)
						piece(q+Vector3.UP*h*.89+Vector3(d.z,0,-d.x)*(k-1.5)*h*.13,Vector3(.31,.38,.31),AQUA,a,true,(1.5-k)*.28)
				if ix%4==0:
					for k in 4:
						var rubble:=o+d*random.randf_range(.2,.66)+Vector3(d.z,0,-d.x)*random.randf_range(-.88,.88)
						piece(rubble,Vector3(.27,.22,.32)*random.randf_range(.4,1.3),SLATE,random.randf_range(0,PI))
				if (x if dir.y else y)%5==2:
					var torch:=o+d*.38+Vector3.UP*1.53
					piece(torch,Vector3(.38,.45,.38),DARK,a)
					piece(torch+Vector3.UP*.18,Vector3(.45,.12,.45),GOLD,a)
					piece(torch+Vector3.UP*.51,Vector3(.46,.71,.46),HOT,a,true,.12)
					piece(torch+Vector3.UP*.39+d*.11,Vector3(.29,.48,.32),"fff1a1",a,true,-.13)
					var lamp:=OmniLight3D.new()
					lamp.light_color=Color("ff9a43")
					lamp.light_energy=2.65
					lamp.omni_range=5.6
					lamp.position=torch+d*.52+Vector3.UP*.49
					add_child(lamp)
	_macabre(w)
	# Emblemas de pedra nos pontos de entrada e na arena.
	for marker in ["S","B"]:
		var dots = w._cells_of(marker)
		if dots.is_empty(): continue
		var mid := Vector3.ZERO
		for pt in dots: mid+=w._cell_center(pt)
		mid/=dots.size()
		var r := 3.1 if marker=="S" else 4.0
		for i in 40:
			var a:=TAU*i/40.0
			var v:=Vector3.BACK.rotated(Vector3.UP,a)
			for k in [r,r-0.27]:
				piece(mid+v*k+Vector3.UP*.009,Vector3(.145*k,.015,.063),GOLD if i%5==0 else EDGE,a)
			if i%5==0:
				piece(mid+v*(r-.68)+Vector3.UP*.013,Vector3(.29,.017,.29),GOLD,a+PI/4)
		for i in 4:
			var a:=PI*.5*i
			piece(mid+Vector3.BACK.rotated(Vector3.UP,a)*.72+Vector3.UP*.015,Vector3(.36,.015,.36),EDGE,a+PI/4)
		piece(mid+Vector3.UP*.016,Vector3(.55,.019,.55),GOLD,PI/4)
	commit()
