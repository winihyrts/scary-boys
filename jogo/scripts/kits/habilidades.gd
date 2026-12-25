extends RefCounted
## As 3 habilidades que cada jogador leva pra fase, uma por categoria:
## [Q] Dano, [R] Defesa, [E] Controle (tabela em scripts/kits/categorias.gd).
## Vale qualquer habilidade do personagem (técnica, especial, extra, SB-Poderes, expansão) ou universal,
## desde que seja da categoria da tecla. Não existe mais limite de especial.
## A escolha fica salva por personagem (melhorias.json) e roda só no computador de quem joga.

const Expansao := preload("res://scripts/kits/expansao.gd")
const Poderes := preload("res://scripts/kits/poderes.gd")
const Categorias := preload("res://scripts/kits/categorias.gd")
const Defesas := preload("res://scripts/kits/defesas.gd")
const CeoDados := preload("res://scripts/kits/ceo_dados.gd")
const SLOTS := ["q", "r", "e"]
const FORTES := ["especial", "meteoro", "furia"] # as fortes usam a animação de especial

## Universais: qualquer personagem pode levar. cd em segundos.
const UNIVERSAIS := {
	"grito": {"nome": "Grito de Guerra", "cd": 16.0, "desc": "Você e os amigos a até 6 m batem +25% por 6 s."},
	"granada": {"nome": "Bomba Caseira", "cd": 10.0, "desc": "Joga uma bomba onde mira (até 9 m): explode em 3 m, 6 de dano e empurra."},
	"lanche": {"nome": "Lanche de Bolso", "cd": 22.0, "desc": "Come o lanche escondido no bolso: cura 35% da vida."},
	"escudo": {"nome": "Pele de Pedra", "cd": 18.0, "desc": "Ganha um escudo que segura 10 de dano por 6 s."},
	"meteoro": {"nome": "Chuva de Meteoros", "cd": 32.0, "forte": true, "desc": "6 meteoros caem em volta de onde você mira: 9 de dano cada."},
	"furia": {"nome": "Fúria Total", "cd": 30.0, "forte": true, "desc": "Por 8 s: +50% de dano, bate 50% mais rápido e anda 20% mais rápido."},
}

## A habilidade nova de cada personagem.
## Ícone de cada habilidade: [desenho, cor] (desenhos em scripts/ui/icone_habilidade.gd).
const ICONES_TECNICA := {
	"devorador": ["onda", Color(1, 0.6, 0.25)], "palito": ["sombra", Color(0.4, 0.9, 0.95)], "tatame": ["onda", Color(0.95, 0.95, 1)],
	"eclipse": ["sombra", Color(0.65, 0.45, 1)], "raquetador": ["bola", Color(0.75, 1, 0.3)], "joelho": ["seta", Color(0.8, 0.85, 1)],
	"prompt": ["rabisco", Color(1, 0.55, 0.85)], "elimar": ["copo", Color(1, 0.5, 0.6)], "mister": ["buff", Color(1, 0.85, 0.3)],
	"ceo": ["moeda", Color(1, 0.82, 0.2)],
}
const ICONES_ESPECIAL := {
	"devorador": ["estrela", Color(1, 0.35, 0.2)], "palito": ["garra", Color(0.75, 0.45, 1)], "tatame": ["estrela", Color(0.95, 0.95, 1)],
	"eclipse": ["sombra", Color(0.45, 0.3, 0.9)], "raquetador": ["bola", Color(1, 0.9, 0.3)], "joelho": ["meteoro", Color(0.6, 0.75, 1)],
	"prompt": ["rabisco", Color(1, 0.45, 0.6)], "elimar": ["copo", Color(1, 0.8, 0.3)], "mister": ["buff", Color(1, 0.6, 0.25)],
	"ceo": ["estrela", Color(1, 0.85, 0.2)],
}
const ICONES_EXTRA := {
	"devorador": ["onda", Color(0.6, 1, 0.4)], "palito": ["garra", Color(0.8, 0.45, 1)], "tatame": ["onda", Color(1, 0.95, 0.6)],
	"eclipse": ["sombra", Color(0.75, 0.55, 1)], "raquetador": ["bola", Color(0.85, 1, 0.3)], "joelho": ["onda", Color(0.75, 0.85, 1)],
	"prompt": ["rabisco", Color(1, 0.65, 0.3)], "elimar": ["gelo", Color(0.6, 0.9, 1)], "mister": ["buff", Color(1, 0.85, 0.3)],
	"ceo": ["moeda", Color(0.4, 1, 0.5)],
}
const ICONES := {
	"grito": ["onda", Color(1, 0.6, 0.2)], "granada": ["bomba", Color(1, 0.55, 0.2)], "lanche": ["cura", Color(0.5, 1, 0.45)],
	"escudo": ["escudo", Color(0.7, 0.72, 0.8)], "meteoro": ["meteoro", Color(1, 0.45, 0.15)], "furia": ["chama", Color(1, 0.3, 0.2)],
}

## [desenho, cor, nome da imagem opcional em assets/ui/habilidades/].
static func icone(char_id: String, id: String) -> Array:
	if CeoDados.is_ceo(id):
		return CeoDados.icone(id)
	if Expansao.is_expansion(id):
		return Expansao.icone(id)
	if Poderes.is_poder(id):
		return Poderes.icone(id)
	if Defesas.is_defesa(id):
		return Defesas.icone(id)
	match id:
		"tecnica": return ICONES_TECNICA.get(char_id, ["estrela", Color.WHITE]) + ["tecnica_" + char_id]
		"especial": return ICONES_ESPECIAL.get(char_id, ["estrela", Color.WHITE]) + ["especial_" + char_id]
		"extra": return ICONES_EXTRA.get(char_id, ["estrela", Color.WHITE]) + ["extra_" + char_id]
	return ICONES.get(id, ["estrela", Color.WHITE]) + [id]

const EXTRAS := {
	"devorador": {"nome": "Arroto Trovão", "cd": 9.0, "desc": "Arroto na frente: 5 de dano em cone, empurra longe e deixa tonto por 1 s."},
	"palito": {"nome": "Garras Gigantes", "cd": 16.0, "desc": "Garras crescem por 8 s: +4 de dano, sangram e bate 40% mais rápido."},
	"tatame": {"nome": "Kiai", "cd": 12.0, "desc": "Grito de faixa preta: monstros a até 4 m levam 3 de dano e ficam tontos por 2 s."},
	"eclipse": {"nome": "Corte Lunar", "cd": 8.0, "desc": "Gira a lâmina: 6 de dano em tudo a até 3 m e faz sangrar."},
	"raquetador": {"nome": "Smash", "cd": 9.0, "desc": "Bolinha cortada que explode onde você mira (até 11 m): 7 de dano em 2,5 m."},
	"joelho": {"nome": "Pisão Hidráulico", "cd": 10.0, "desc": "Pisa com o joelho de titânio: 6 de dano em 3 m e deixa tonto por 1,5 s."},
	"prompt": {"nome": "Rabisco Explosivo", "cd": 10.0, "desc": "Desenha uma bomba onde mira (até 9 m) que explode em 1 s: 8 de dano em 3 m."},
	"elimar": {"nome": "Copo de Gelo", "cd": 9.0, "desc": "Joga gelo onde mira: monstros em 3 m levam 3 de dano e ficam lentos por 4 s."},
	"mister": {"nome": "Palestra Motivacional", "cd": 16.0, "desc": "Você e os amigos a até 6 m curam 5 e andam 25% mais rápido por 6 s."},
}

# ---------- Escolha ----------

static func loadout(character_id: String) -> Dictionary:
	var d: Dictionary = Prog.of(character_id)
	var out := {}
	for s in SLOTS:
		var id := str(d.get("hab_" + s, ""))
		out[s] = id if id in options(s, character_id) else padrao(character_id, s)
	return out

## Cada tecla tem uma categoria: Q = Dano, R = Defesa, E = Controle (scripts/kits/categorias.gd).
static func categoria(character_id: String, id: String) -> String:
	return Categorias.of(character_id, id)

static func categoria_do_slot(slot: String) -> String:
	return str(Categorias.SLOT.get(slot, ""))

## Todas as habilidades do personagem (originais, extra, SB-Poderes e expansão) + universais.
static func todas(character_id: String) -> Array:
	if character_id == CeoDados.PERSONAGEM:
		# as 13 dele (custam Moedas de Capital) + as universais (recarga normal, como em todo herói)
		return CeoDados.ids() + UNIVERSAIS.keys()
	var out := ["tecnica", "especial", "extra"]
	out.append_array(Poderes.ids(character_id, "t") + Poderes.ids(character_id, "e"))
	out.append_array(Defesas.ids(character_id))
	out.append_array(Expansao.ids(character_id, "t") + Expansao.ids(character_id, "e"))
	out.append_array(UNIVERSAIS.keys())
	return out

## Opções de uma tecla: as habilidades da categoria dela (sem regra de especial).
static func options(slot: String, character_id := "") -> Array:
	var cat := categoria_do_slot(slot)
	var out := []
	var list: Array = todas(character_id) if character_id != "" else UNIVERSAIS.keys()
	for id in list:
		if Categorias.of(character_id, id) == cat:
			out.append(id)
	return out

## Escolha inicial de cada tecla: a primeira da categoria (dando preferência às originais do personagem).
static func padrao(character_id: String, slot: String) -> String:
	var opts := options(slot, character_id)
	return str(opts[0]) if not opts.is_empty() else ""

## Troca a habilidade de uma tecla (só aceita habilidade da categoria da tecla).
static func choose(character_id: String, slot: String, id: String) -> bool:
	if not slot in SLOTS or not id in options(slot, character_id):
		return false
	var d: Dictionary = Prog.of(character_id)
	d["hab_" + slot] = id
	Prog._save()
	Prog.changed.emit(character_id)
	return true

static func nome(character_id: String, id: String) -> String:
	if CeoDados.is_ceo(id):
		return CeoDados.nome(id)
	if Expansao.is_expansion(id):
		return Expansao.nome(id)
	if Poderes.is_poder(id):
		return Poderes.nome(id)
	if Defesas.is_defesa(id):
		return Defesas.nome(id)
	var c: Dictionary = Data.character(character_id)
	match id:
		"tecnica": return str(c.get("tecnica", "Técnica"))
		"especial": return str(c.get("especial", "Especial"))
		"extra": return str(EXTRAS.get(character_id, {}).get("nome", "Extra"))
	return str(UNIVERSAIS.get(id, {}).get("nome", id))

static func desc(character_id: String, id: String) -> String:
	if CeoDados.is_ceo(id):
		return CeoDados.desc(id)
	if Expansao.is_expansion(id):
		return Expansao.desc(id)
	if Poderes.is_poder(id):
		return Poderes.desc(id)
	if Defesas.is_defesa(id):
		return Defesas.desc(id)
	var c: Dictionary = Data.character(character_id)
	match id:
		"tecnica": return str(c.get("tecnica_desc", ""))
		"especial": return str(c.get("especial_desc", ""))
		"extra": return str(EXTRAS.get(character_id, {}).get("desc", ""))
	return str(UNIVERSAIS.get(id, {}).get("desc", ""))

## Aba do menu: "personagem" (tudo que é do herói) ou "universal".
static func aba(id: String) -> String:
	return "universal" if UNIVERSAIS.has(id) else "personagem"

## De onde a habilidade veio (só pra organizar o código e os testes; o menu não mostra).
static func origem(id: String) -> String:
	if CeoDados.is_ceo(id):
		return "CEO das Apostas"
	if Expansao.is_expansion(id):
		return "expansão"
	if Poderes.is_poder(id):
		return "SB-Poderes"
	if Defesas.is_defesa(id):
		return "Defesas novas"
	match id:
		"tecnica", "especial": return "do personagem"
		"extra": return "nova do personagem"
	return "universal"

static func cd_total(character_id: String, id: String) -> float:
	if CeoDados.is_ceo(id):
		return CeoDados.cd_total(id)
	if Expansao.is_expansion(id):
		return Expansao.cd_total(id)
	if Poderes.is_poder(id):
		return Poderes.cd_total(id)
	if Defesas.is_defesa(id):
		return Defesas.cd_total(id)
	if id == "extra":
		return float(EXTRAS.get(character_id, {}).get("cd", 10.0))
	return float(UNIVERSAIS.get(id, {}).get("cd", 0.0))

# ---------- Uso (roda no computador do jogador) ----------

static func cooldown(kit, id: String) -> float:
	match id:
		"tecnica": return kit.tech_cd
		"especial": return kit.special_cd
	return float(kit.slot_cd.get(id, 0.0))

static func use(kit, id: String) -> void:
	var p = kit.p
	var name := nome(p.character_id, id)
	if Poderes.pending(kit, id) and Poderes.char_of(id) == str(p.character_id):
		Poderes.follow(kit, id) # 2º toque (Última Fatia, Troca de Sombra, Match Point...)
		return
	if kit.cooling(float(kit.slot_cd.get(id, 0.0)), name):
		return
	var ok: bool
	if Expansao.is_expansion(id):
		ok = Expansao.char_of(id) == str(p.character_id) and Expansao.use(kit, id)
	elif Poderes.is_poder(id):
		ok = Poderes.char_of(id) == str(p.character_id) and Poderes.use(kit, id)
	elif Defesas.is_defesa(id):
		ok = Defesas.char_of(id) == str(p.character_id) and Defesas.use(kit, id)
	elif CeoDados.is_ceo(id):
		ok = str(p.character_id) == CeoDados.PERSONAGEM and kit.has_method("use_ceo") and kit.use_ceo(id)
	match id:
		"extra": ok = _extra(kit)
		"grito":
			kit.support("dano", p.position, 6.0, 0.25, 6.0)
			kit.fx("grito_guerra_onda", p.position, 6.0, Color(1, 0.6, 0.2, 0.7), 0.6)
			kit.fx("grito_guerra_furia", p.position, 2.0, Color(1, 0.6, 0.2, 0.7), 0.8)
			ok = true
		"granada":
			var spot: Vector3 = kit.aim_spot(9.0)
			_delayed_blast(kit, spot, 0.6, 3.0, 6.0, 6.0, {}, "bomba_explosao", Color(1, 0.55, 0.2, 0.9), "bomba")
			ok = true
		"lanche":
			kit.support("cura", p.position, 0.5, min(15.0, p.max_hp * 0.35))
			kit.fx("lanche_cura", p.position, 2.0, Color(0.5, 1.0, 0.45, 0.8), 0.9)
			ok = true
		"escudo":
			kit.support("escudo", p.position, 0.5, 10.0, 6.0)
			kit.fx("pele_pedra", p.position, 1.2, Color(0.7, 0.7, 0.75, 0.8), 0.7)
			ok = true
		"meteoro":
			var center: Vector3 = kit.aim_spot(10.0)
			for i in 6:
				var off := Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5)) if i > 0 else Vector3.ZERO
				kit.fx("meteoro_aviso", center + off, 1.8, Color(1, 0.4, 0.1, 0.6), 0.5 + i * 0.25)
				_delayed_blast(kit, center + off, 0.5 + i * 0.25, 1.8, 9.0, 4.0, {}, "meteoro_explosao", Color(1, 0.45, 0.15, 0.9), "")
			ok = true
		"furia":
			kit.support("dano", p.position, 0.5, 0.5, 8.0)
			kit.support("velocidade", p.position, 0.5, 0.2, 8.0)
			kit.support("vel_ataque", p.position, 0.5, 0.5, 8.0)
			kit.fx("furia_total", p.position, 2.0, Color(1, 0.2, 0.15, 0.8), 1.2)
			ok = true
	if not ok:
		return
	kit.slot_cd[id] = cd_total(p.character_id, id)
	if id in FORTES or Expansao.is_special(id) or Poderes.is_special(id) or CeoDados.forte(id):
		kit.announce_special()
	else:
		kit.announce_technique()

## Bate numa área depois de um tempo (bomba, meteoro, smash...).
static func _delayed_blast(kit, spot: Vector3, delay: float, radius: float, dmg: float, kb: float, flags: Dictionary, effect: String, color: Color, look: String) -> void:
	var p = kit.p
	if look != "":
		Net.call_all(p.world, "lob_fx", [p.position + Vector3.UP, spot, delay, look, color])
	p.get_tree().create_timer(delay).timeout.connect(func():
		if not is_instance_valid(p) or p.downed:
			return
		kit.fx(effect, spot, radius, color, 0.45)
		kit.hit_area(spot, radius, dmg, kb, flags)
		p.world.shake(0.15, spot))

## Habilidade nova de cada personagem.
static func _extra(kit) -> bool:
	var p = kit.p
	match str(p.character_id):
		"devorador":
			var n := 0
			for e in kit.enemies_near(p.position, 4.5):
				var to: Vector3 = e.position - p.position
				to.y = 0
				if to.length() < 0.1 or to.normalized().dot(p.aim_dir) > 0.35:
					p.hit_enemy(e, 5.0, to.normalized() if to.length() > 0.1 else p.aim_dir, 9.0, {"atordoar": 1.0})
					n += 1
			kit.fx("barrigada", p.position + p.aim_dir * 2.0, 2.5, Color(0.7, 1.0, 0.4, 0.7), 0.4)
			Som.play("bloqueio", p.position, 0.6, 0.1, 0.5)
			return true
		"palito":
			if kit.has_method("grow_claws"):
				kit.grow_claws(8.0)
				kit.fx("garras_gigantes", p.position, 2.0, Color(0.75, 0.4, 1.0, 0.8), 0.9)
				return true
			return false
		"tatame":
			Net.call_all(p, "play_voice", ["tatame_kiai", 1.15]) # o grito de verdade (voz gravada), pra todo mundo ouvir
			kit.hit_area(p.position, 4.0, 3.0, 3.0, {"atordoar": 2.0})
			kit.fx("tatame_raspagem", p.position, 4.0, Color(1, 1, 1, 0.8), 0.5)
			return true
		"eclipse":
			kit.hit_area(p.position, 3.0, 6.0, 4.0, {"sangrar": true})
			kit.fx("eclipse_sombra_explode", p.position, 3.0, Color(0.6, 0.4, 1.0, 0.8), 0.4)
			return true
		"raquetador":
			var spot: Vector3 = kit.aim_spot(11.0)
			_delayed_blast(kit, spot, 0.45, 2.5, 7.0, 5.0, {}, "bola_impacto", Color(0.85, 1.0, 0.3, 0.9), "bola")
			return true
		"joelho":
			kit.hit_area(p.position, 3.0, 6.0, 5.0, {"atordoar": 1.5})
			kit.fx("joelho_cratera", p.position, 3.0, Color(0.8, 0.85, 1.0, 0.8), 0.45)
			p.world.shake(0.25, p.position)
			return true
		"prompt":
			var spot: Vector3 = kit.aim_spot(9.0)
			kit.fx("prompt_desenho", spot, 1.2, Color(1, 1, 1, 0.8), 0.4)
			_delayed_blast(kit, spot, 1.0, 3.0, 8.0, 5.0, {}, "desenho_some", Color(0.9, 0.9, 1.0, 0.9), "")
			return true
		"elimar":
			var spot: Vector3 = kit.aim_spot(9.0)
			_delayed_blast(kit, spot, 0.5, 3.0, 3.0, 1.0, {"lento": 4.0}, "copo_gelo", Color(0.6, 0.9, 1.0, 0.9), "copo")
			return true
		"mister":
			kit.support("cura", p.position, 6.0, 5.0)
			kit.support("velocidade", p.position, 6.0, 0.25, 6.0)
			kit.fx("mister_promocao", p.position, 6.0, Color(1, 0.85, 0.3, 0.7), 0.6)
			return true
	return false
