extends RefCounted
## Base dos poderes de um personagem. Roda só no computador de quem controla o personagem.
## Para criar um personagem novo: copie devorador.gd ou palito.gd, troque os números e
## registre em player.gd (KITS) e em data.gd (CHARACTERS).

var p: CharacterBody3D
var tech_cd := 0.0
var special_cd := 0.0
var slot_cd := {} # recarga das habilidades novas/universais (id -> segundos)
var last_tech := "" # última técnica usada (Cupom de Desconto devolve metade da recarga dela)
var _using := ""
var golpe_seq := 0 # 1º, 2º, 3º golpe da sequência do ataque básico
var _golpe_t := 99.0
const Habilidades := preload("res://scripts/kits/habilidades.gd")

func _init(player: CharacterBody3D) -> void:
	p = player

func technique_name() -> String:
	return "Técnica"

func special_name() -> String:
	return "Especial"

var _later: Array = [] # [tempo, Callable]: coisas do golpe que acontecem quando a animação chega

## Roda "cb" daqui a "t" s (ex.: o impacto da marreta quando ela bate no chão).
func later(t: float, cb: Callable) -> void:
	_later.append([t, cb])

func tick(delta: float) -> void:
	var speed := Prog.cooldown_speed(p.character_id) * (20.0 if Dev.no_cooldown or (p.world.hub and p.world.camp and p.world.camp.treino_rapido) else 1.0) # árvore: Recarga
	tech_cd = max(0.0, tech_cd - delta * speed)
	special_cd = max(0.0, special_cd - delta * speed)
	_golpe_t += delta
	for l in _later.duplicate():
		l[0] -= delta
		if l[0] <= 0.0:
			_later.erase(l)
			if not p.downed:
				(l[1] as Callable).call()
	for id in slot_cd:
		slot_cd[id] = max(0.0, float(slot_cd[id]) - delta * speed)

## Usa a habilidade escolhida para o espaço ("q", "r" ou "e").
func use_slot(slot: String) -> void:
	var id: String = Habilidades.loadout(p.character_id)[slot]
	_using = id
	var cd_before := slot_cooldown(slot)
	match id:
		"tecnica": use_technique()
		"especial": use_special()
		_: Habilidades.use(self, id)
	_using = ""
	if slot_cooldown(slot) > cd_before:
		p.slot_used[slot] = int(p.slot_used.get(slot, 0)) + 1 # tutorial confere se usou a tecla
		Stats.add(p.character_id, "habilidades")
		# som próprio das habilidades que não tinham som (hab_<herói>_<id>.ogg); as outras continuam com o som delas
		var som := "hab_%s_%s" % [p.character_id, id]
		if Som.tem_som(som):
			Net.call_all(p.world, "som_em", [som, p.position])

## Tecla em que uma habilidade está equipada ("" se não estiver).
func key_of(id: String) -> String:
	var lo: Dictionary = Habilidades.loadout(p.character_id)
	for s in lo:
		if lo[s] == id:
			return s.to_upper()
	return ""

func slot_name(slot: String) -> String:
	return Habilidades.nome(p.character_id, Habilidades.loadout(p.character_id)[slot])

func slot_cooldown(slot: String) -> float:
	return Habilidades.cooldown(self, Habilidades.loadout(p.character_id)[slot])

func use_technique() -> void:
	pass

func use_special() -> void:
	pass

func damage_mult() -> float:
	return 1.0

func flat_bonus() -> float:
	return 0.0

func speed_mult() -> float:
	return 1.0

## Quantas esquivas seguidas o personagem tem (Palito: 2).
func roll_charges() -> int:
	return 1

## Esquiva mais longa/rápida.
func roll_speed_mult() -> float:
	return 1.0

## Multiplica o dano recebido (1 = normal).
func damage_taken_mult() -> float:
	return 1.0

## Ataque básico próprio (Raquetador atira bolinha). Devolve true se cuidou do ataque.
func custom_attack(_damage: float, _flags: Dictionary) -> bool:
	return false

## Tempo entre ataques básicos (multiplica o normal).
func attack_cooldown_mult() -> float:
	return 1.0

func hit_flags() -> Dictionary:
	return {}

func on_attack() -> void:
	pass

## Chamado a cada golpe que você dá (ataque básico, habilidade ou efeito), no seu computador.
func on_hit(_enemy: Node, _damage: float, _flags: Dictionary) -> void:
	pass

func on_damaged(_amount: float) -> void:
	pass

## amount: quanto a comida vale (maçã 1, hambúrguer 2, pizza 3).
func on_food(_amount: int = 1) -> void:
	pass

## Ao cair: tira vantagens temporárias.
func on_down() -> void:
	pass

## Barrinha da passiva no painel do herói: {"valor", "max", "cor", "texto", "partes" (marcas, 0 = lisa)}.
## Vazio = o herói não tem passiva que enche.
func hud_meter() -> Dictionary:
	return {}

func hud_status() -> String:
	return ""

## Avisa todos que a técnica/especial foi usada (anima o modelo em todos os computadores).
func announce_technique() -> void:
	last_tech = _using if _using != "" else "tecnica"
	p.tech_tick += 1
	p.face_aim_now()

func announce_special() -> void:
	p.special_tick += 1

## Efeito visual com nome (cena do Codex em res://assets/efeitos/<nome>.tscn, ou o provisório).
func fx(effect: String, pos: Vector3, radius: float, color: Color, duration: float) -> void:
	Net.call_all(p.world, "fx_named", [effect, pos, radius, color, duration])

## Mostra o motivo de uma falha.
func fail(text: String) -> void:
	p.toast(text)

func cooling(cd: float, ability: String) -> bool:
	if cd > 0:
		fail("%s em recarga: %d s" % [ability, ceil(cd)])
		return true
	return false

## Ponto mirado no chão, até "reach" metros, sem passar da parede.
func aim_spot(reach: float) -> Vector3:
	var to: Vector3 = p.aim_point - p.position
	to.y = 0
	var dist: float = clampf(to.length(), 0.0, reach)
	var dir: Vector3 = to.normalized() if to.length() > 0.1 else p.aim_dir
	var end: Vector3 = p.world.ray_end(p.position, dir, dist)
	return Vector3(end.x, p.world.ground_y(end), end.z)

## Bate em todo mundo num raio (não atravessa parede). Devolve quantos acertou.
func hit_area(center: Vector3, radius: float, dmg: float, kb: float, flags: Dictionary = {}) -> int:
	var count := 0
	for e in enemies_near(center, radius):
		if not p.world.has_line_of_sight(center, e.position):
			continue
		var away: Vector3 = e.position - center
		away.y = 0
		p.hit_enemy(e, dmg, away.normalized() if away.length() > 0.01 else p.aim_dir, kb, flags.duplicate())
		count += 1
	return count

## Pede uma invocação ao anfitrião (o dano já vem com Força e equipamentos).
func summon(tipo: String, pos: Vector3, tempo: float, dmg: float, look := "") -> void:
	# Borracha Mágica: cada projétil apagado deixa o próximo desenho mais forte
	var tinta := int(p.get_meta("tinta_extra", 0))
	if tinta > 0 and tipo in ["rascunho", "anatomia", "gigante"]:
		p.set_meta("tinta_extra", 0)
		dmg *= 1.0 + 0.25 * tinta
		tempo += 1.0 * tinta
		p.toast("Desenho reforçado (+%d%%)!" % (25 * tinta))
	Net.call_host(p.world, "request_ally", [tipo, pos, tempo, dmg * p.damage_scale(), look])

## Apoio pros aliados (inclusive você) num raio: cura, velocidade, dano, escudo.
func support(kind: String, pos: Vector3, radius: float, value: float, duration := 0.0) -> void:
	Net.call_host(p.world, "request_support", [kind, pos, radius, value, duration])

## Zona no chão que todo mundo vê.
func zone(tipo: String, pos: Vector3, radius: float, duration: float) -> void:
	Net.call_all(p.world, "add_zone", [tipo, pos, radius, duration, p.damage_scale()])

## Próximo golpe da sequência (volta pro 1º depois do último ou se demorar mais que "window" s).
func next_golpe(n := 3, window := 1.4) -> int:
	golpe_seq = golpe_seq + 1 if _golpe_t < window and golpe_seq < n else 1
	_golpe_t = 0.0
	return golpe_seq

## Monstro mais perto na frente (sem parede no meio), ou null.
func alvo_frente(reach := -1.0) -> Node3D:
	if reach < 0.0:
		reach = p.ATTACK_RANGE * maxf(1.0, p.visual_scale)
	var best: Node3D = null
	var best_d := INF
	for e in enemies_near(p.position, reach):
		var to: Vector3 = e.position - p.position
		to.y = 0
		var d := to.length()
		if d > 0.3 and p.aim_dir.dot(to / d) < p.ATTACK_ARC:
			continue
		if d < best_d and p.world.has_line_of_sight(p.position, e.position):
			best = e
			best_d = d
	return best

## Soco/pancada num alvo só (o da frente): nada de dano em área.
func soco(dmg: float, kb: float, flags: Dictionary = {}, reach := -1.0) -> Node3D:
	var e := alvo_frente(reach)
	if e:
		var to: Vector3 = e.position - p.position
		to.y = 0
		p.hit_enemy(e, dmg, to.normalized() if to.length() > 0.01 else p.aim_dir, kb, flags)
	return e

## Monstros vivos a até "radius" do ponto.
func enemies_near(center: Vector3, radius: float) -> Array:
	var found := []
	for e in p.get_tree().get_nodes_in_group("enemies"):
		var flat := Vector2(e.position.x - center.x, e.position.z - center.z).length()
		if e.is_alive() and flat <= radius + e.radius and absf(e.position.y - center.y) <= 2.5:
			found.append(e)
	return found
