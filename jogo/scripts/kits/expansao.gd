extends RefCounted
## Expansão "90 Habilidades Inéditas" (PDF da Oficina de Poderes): 10 por personagem, 7 técnicas e 3 especiais.
## Elas entram como opções no menu de habilidades, cada uma na tecla da sua categoria (scripts/kits/categorias.gd).
## id = "x_<personagem>_<número>", por exemplo "x_palito_08".
## Recargas: técnicas como no PDF; especiais 25% mais curtas que no PDF (o grupo achou que demoravam demais).
## "desc" diz exatamente o que a habilidade faz no jogo (os números valem antes da Força e dos equipamentos).

const ESPECIAL_MULT := 0.75

## [nome, "t" técnica / "e" especial, recarga do PDF, descrição no jogo, ícone]
const LISTA := {
	"devorador": [
		["Engole-Projéteis", "t", 14, "Por 3 s, o próximo golpe que viria em você é engolido: dano zero e +1 carga de comida.", "escudo"],
		["Língua Chicote", "t", 13, "Língua em linha reta até 5 m: 4 de dano e deixa tonto 0,8 s (cancela golpes sendo preparados).", "seta"],
		["Refluxo Ácido", "t", 17, "Jato de ácido em cone (4,5 m): 5 de dano e corrói a armadura (vulnerável: +30% de dano por 5 s).", "onda"],
		["Deslize Gorduroso", "t", 16, "Desliza 7 m sem tomar dano; quem estiver no caminho escorrega (tonto 0,6 s, lento 1,5 s).", "seta"],
		["Cotovelada Brutal", "t", 12, "Avança um passo e acerta o monstro mais perto (2,5 m): 12 de dano e tontura 0,8 s.", "estrela"],
		["Estômago de Pedra", "t", 21, "Por 5 s fica firme: não é empurrado, puxado nem fica lento (tira a lentidão que já tinha).", "escudo"],
		["Calorias Compartilhadas", "t", 20, "Gasta 2 cargas: você e os amigos a até 6 m andam +25% e batem 25% mais rápido por 6 s.", "buff"],
		["Catapulta de Inimigo", "e", 35, "Agarra o monstro mais perto e arremessa 7 m na mira: 6 de dano nele e 6 em quem estiver onde ele cair. Grandes só levam 8 e ficam tontos.", "estrela"],
		["Metabolismo Frenético", "e", 38, "Gasta 4 cargas: por 8 s bate 40% mais rápido e todo 3º golpe solta um impacto de 4 em volta do alvo.", "chama"],
		["Devolução Calórica", "e", 42, "Por 4 s guarda 30% do dano que levar (e leva 30% menos). No fim explode em 4 m: 4 + 1,5x o guardado (máx. 30).", "estrela"],
	],
	"palito": [
		["Corte de Tendão", "t", 13, "Corte baixo no monstro mais perto (3 m): 3 de dano e lento por 4 s.", "garra"],
		["Ponto Cego", "t", 15, "Passo veloz pras costas do monstro mais perto. O próximo golpe (até 3 s) dá +6 e deixa tonto.", "sombra"],
		["Finta de Ombro", "t", 14, "Por 2,5 s, o próximo golpe em você erra e o atacante leva o contra-ataque: 6 de dano e tonto 1,5 s.", "sombra"],
		["Risco de Saída", "t", 17, "Risca o chão e pula 4 m pra trás. O 1º monstro que passar no risco: 5 de dano, sangra e fica tonto.", "garra"],
		["Desarme Reflexo", "t", 12, "Rebate quem estiver a até 2,5 m: cancela o golpe (tonto 1 s) e eles batem 35% mais fraco por 4 s.", "garra"],
		["Passo de Parede", "t", 18, "Ricocheteia 6 m pro lado sem tomar dano. O próximo golpe (até 3 s) dá +5.", "seta"],
		["Marca de Hemorragia", "t", 16, "Marca o monstro mais perto (4 m): sangra e fica vulnerável (+30% de dano) por 5 s.", "garra"],
		["Instinto Inalcançável", "e", 36, "Por 6 s, os 3 primeiros golpes em você são desviados sozinhos, cada um com um corte de volta (4 + sangra).", "sombra"],
		["Silêncio Cirúrgico", "e", 34, "Avança até um monstro a até 7 m: 6 de dano, tonto 2,5 s (cancela o que ele preparava) e fraco por 4 s.", "garra"],
		["Caçada Encadeada", "e", 40, "Marca até 3 monstros (vulneráveis por 8 s). Cada marcado que morrer deixa seu próximo golpe com +8.", "garra"],
	],
	"eclipse": [
		["Visão do Ocaso", "t", 14, "Revela monstros escondidos a até 12 m (Mímicos aparecem) e todos ficam vulneráveis por 3 s.", "sombra"],
		["Cortina de Crepúsculo", "t", 18, "Parede de sombra na mira (até 6 m) por 5 s: some com todo disparo de monstro que entrar nela.", "escudo"],
		["Vínculo Umbral", "t", 17, "Liga os 2 monstros mais perto da mira por 6 s: 40% do dano em um repete no outro.", "sombra"],
		["Rastro Noturno", "t", 16, "Desliza 6 m. No fim, você e os amigos a até 4 m ficam +30% rápidos por 4 s e perdem a lentidão.", "seta"],
		["Fenda Silenciosa", "t", 13, "Corte de sombra em linha (9 m): 3 de dano, tonto 0,9 s (cancela preparos) e fraco por 3 s.", "seta"],
		["Orbe Vigia", "t", 20, "Um olho de sombra te protege por 7 s: segura o primeiro golpe ou disparo que viria em você.", "escudo"],
		["Selo de Penumbra", "t", 18, "Selo no chão (até 9 m, dura 10 s). O 1º monstro que entrar é revelado, fica vulnerável 5 s e lento.", "sombra"],
		["Constelação Morta", "e", 38, "4 sinais ligados na mira (dura 6 s): quem estiver dentro leva 2 por 0,5 s, é revelado e fica vulnerável.", "estrela"],
		["Coroa Sem Luz", "e", 36, "Por 6 s, uma auréola absorve até 3 golpes ou disparos. No fim, atira 6 de dano por golpe absorvido no mais perto.", "escudo"],
		["Maré da Meia-Noite", "e", 42, "Onda larga de sombra (12 m de corredor): 8 de dano, joga os monstros pra longe e deixa tontos.", "onda"],
	],
	"joelho": [
		["Giro de Calcanhar", "t", 14, "Chute giratório: 5 de dano em tudo a até 2,8 m e empurra pra longe.", "onda"],
		["Quicada de Parede", "t", 16, "Impulso de 8 m na direção da mira, sem tomar dano no caminho.", "seta"],
		["Desvio de Baixa Altura", "t", 13, "Desliza 5 m por baixo dos golpes. O próximo golpe (até 3 s) alcança +1,5 m e deixa tonto.", "seta"],
		["Carga de Pistão", "t", 15, "Comprime as molas: o próximo golpe (até 4 s) dá +9 e empurra muito.", "buff"],
		["Pêndulo de Perna", "t", 15, "Chute em meia-lua (3,2 m à frente): 5 de dano e tontura 1 s.", "onda"],
		["Trava de Movimento", "t", 18, "Marca cinética em volta (3 m, 6 s): monstros dentro ficam lentos e não conseguem investir.", "escudo"],
		["Piso de Pressão", "t", 17, "Placa no chão (até 6 m, 10 s). O 1º monstro que pisar voa pra cima (1,2 s) e leva 4.", "estrela"],
		["Circuito de Ricochete", "e", 38, "Ricocheteia entre até 4 monstros a até 10 m: joelhada de 7 em cada um (tonto 0,4 s).", "seta"],
		["Pogo de Titânio", "e", 40, "3 pulos seguidos onde você está, sem tomar dano: anéis de 2,5 / 3 / 3,5 m com 5 / 7 / 9 de dano.", "meteoro"],
		["Mola em Cadeia", "e", 42, "3 molas em linha na mira (8 s). Monstro que pisar numa é jogado na próxima; a última lança pro alto (6 de dano).", "seta"],
	],
	"prompt": [
		["Sublinhado Crítico", "t", 14, "Sublinha o monstro mais perto da mira (8 m): vulnerável por 6 s (todo mundo bate +30% nele).", "rabisco"],
		["Paleta Mutável", "t", 20, "Pinta 3 m na mira por 6 s. A cor troca a cada uso: vermelha +25% de dano, azul -30% de dano recebido, amarela +30% de velocidade.", "rabisco"],
		["Régua de Perspectiva", "t", 18, "Traça uma parede translúcida de 5 m na frente (5 s) que some com os disparos dos monstros.", "escudo"],
		["Hachura de Atraso", "t", 16, "Hachura de 3 m na mira por 6 s: monstros dentro ficam lentos e batem 35% mais fraco.", "rabisco"],
		["Pincel de Tração", "t", 15, "Pincelada larga (7 m) que arrasta os monstros na direção da mira: 2 de dano e tontura curta.", "rabisco"],
		["Legenda de Fraqueza", "t", 17, "Legenda no monstro mais perto da mira (9 m): o próximo efeito que ele levar (lento, tonto, veneno, sangra) dura o dobro.", "rabisco"],
		["Rascunho de Plataforma", "t", 19, "Desenha degraus e salta por eles: 8 m sem tomar dano, e o próximo golpe (até 3 s) dá +4.", "seta"],
		["Quadro Sequencial", "e", 38, "3 painéis em linha na mira (4 s): o 1º deixa lento, o 2º levanta os monstros e o 3º explode em tinta (8 de dano).", "rabisco"],
		["Revisão Final", "e", 40, "Marca 3,5 m na mira por 6 s. No fim, cada monstro marcado leva de novo metade do dano que levou (máx. 25; chefe 12).", "estrela"],
		["Cenário Dobrado", "e", 42, "Dobra o cenário na mira: puxa os monstros a até 5 m pro centro (vulneráveis 4 s) e a dobra explode (6 de dano).", "rabisco"],
	],
	"raquetador": [
		["Lob de Fundo", "t", 14, "Bola em arco alto até 11 m, por cima da primeira fila: 7 de dano em 2,2 m.", "bola"],
		["Smash Descendente", "t", 16, "Salta até 6 m na mira e esmaga: 11 de dano em 1,8 m e tontura 1 s.", "bola"],
		["Bola Prensada", "t", 17, "Gruda a bola no monstro mais perto da mira (8 m). Se você acertar ele de novo em 5 s, explode: 8 em 2,2 m. Senão, 2.", "bola"],
		["Rede de Bloqueio", "t", 19, "Rede de energia de 5 m à frente por 4 s: some com os disparos dos monstros.", "escudo"],
		["Quicar de Parede", "t", 15, "Bola de efeito que contorna a parede: acerta o monstro mais perto (12 m) mesmo atrás de obstáculo, 8 de dano.", "bola"],
		["Bola de Efeito Morto", "t", 13, "A bola para no chão (até 9 m, 8 s). O 1º monstro que chegar perto: 3 de dano, tonto 1,2 s e vulnerável.", "bola"],
		["Troca de Quadra", "t", 16, "Desliza 5 m pro lado. O próximo golpe (até 3 s) dá +6.", "seta"],
		["Tiebreak de Alvos", "e", 38, "Bola ricocheteia em até 4 monstros a até 12 m: 5, 7, 9 e 11 de dano.", "bola"],
		["Quadra Elástica", "e", 40, "Quadra elástica de 3,5 m na mira por 7 s: monstros dentro são lançados pro alto o tempo todo.", "bola"],
		["Saque de Sete Efeitos", "e", 42, "Saque em zigue-zague na mira: 3 impactos de 6, 6 e 8; o último deixa tonto e empurra.", "bola"],
	],
	"tatame": [
		["Chave de Braço", "t", 15, "Prende o braço do monstro mais perto (2,5 m): 3 de dano, tonto 1 s e fraco por 5 s.", "estrela"],
		["Raspagem de Tornozelo", "t", 13, "Rasteira no monstro da frente (2,5 m): 4 de dano e cai (tonto 1,5 s).", "onda"],
		["Rolamento de Fuga", "t", 14, "Rola por baixo e termina atrás do monstro mais perto, sem tomar golpe no caminho.", "rolar"],
		["Base Irremovível", "t", 18, "Postura firme por 3 s: não é empurrado nem puxado e leva 40% menos dano.", "escudo"],
		["Trava de Ombro", "t", 16, "Trava o ombro do monstro mais perto (2,5 m): 3 de dano, fraco 4 s e lento 3 s.", "estrela"],
		["Laço de Pernas", "t", 17, "Prende as pernas do monstro mais perto (2,5 m): fica lento 4 s e tonto 0,5 s.", "estrela"],
		["Chave de Pulso", "t", 12, "Desvia o pulso de quem estiver a até 2,5 m na frente: cancela o golpe (tonto 1,2 s) e 2 de dano.", "estrela"],
		["Domínio de Solo", "e", 38, "Zona de luta de 3,5 m em volta por 4 s: os monstros dentro caem toda hora (chefe só fica mais lento).", "onda"],
		["Cadeia de Pegadas", "e", 40, "Pega até 3 monstros a até 8 m, um por vez (6 de dano e tonto) e larga todos juntos na sua frente.", "estrela"],
		["Contra-ataque de Faixa", "e", 42, "Postura de leitura por 6 s: o primeiro golpe em você é desviado e o atacante cai (6 de dano, tonto 1,5 s).", "escudo"],
	],
	"elimar": [
		["Cítrico Purificante", "t", 16, "Névoa cítrica: você e os amigos a até 5 m perdem veneno e lentidão; monstros no cone levam 3 e perdem bônus.", "cura"],
		["Espuma de Choque", "t", 14, "Onda de espuma em cone (4 m): empurra longe, 2 de dano e cancela golpes (tonto 0,6 s).", "onda"],
		["Bolha Fermentada", "t", 18, "Prende o monstro mais perto da mira (8 m) numa bolha por 1,5 s; ao estourar, 4 de dano.", "copo"],
		["Xarope Viscoso", "t", 17, "Faixa de xarope de 6 m na mira por 6 s: monstros que passam ficam lentos.", "copo"],
		["Brinde Sincronizado", "t", 20, "Por 6 s, cada golpe seu dá aos amigos a até 8 m +20% de velocidade de ataque (2 s).", "buff"],
		["Espuma Antichama", "t", 19, "Espuma em você e nos amigos a até 5 m: tira veneno e lentidão e dá -25% de dano recebido por 6 s.", "escudo"],
		["Dosagem Perfeita", "t", 18, "Corta pela metade a recarga das suas outras duas habilidades equipadas.", "copo"],
		["Cascata de Espuma", "e", 38, "Onda de espuma larga (8 m): 4 de dano, empurra e cancela golpes; você e os amigos perdem lentidão.", "onda"],
		["Fermentação Selvagem", "e", 40, "5 focos borbulhantes na mira (8 s). Monstro que pisar estoura o foco (5 de dano, lento) e outro foco estoura junto.", "copo"],
		["Coquetel de Contraste", "e", 42, "Alterna a cada uso. Clara: amigos a até 6 m +25% de dano e +20% de velocidade por 6 s. Amarga: monstros a até 6 m fracos 6 s, lentos e 3 de dano.", "copo"],
	],
	"mister": [
		["Algoritmo Favorável", "t", 15, "Por 6 s, acertar 3 monstros diferentes dá +1 seguidor e +8 no próximo golpe.", "buff"],
		["Nota da Comunidade", "t", 17, "Nota no monstro mais perto da mira (10 m): perde os bônus, é revelado e fica vulnerável 3 s.", "buff"],
		["Enquete Relâmpago", "t", 18, "Alterna a cada uso, zona de 3 m na mira por 6 s. Azul: monstros dentro batem mais fraco. Dourada: amigos dentro +30% rápidos.", "buff"],
		["Pacto de Bastidores", "t", 20, "Por 6 s, o próximo golpe em você vem pela metade, e os amigos a até 6 m levam 30% menos dano.", "escudo"],
		["Comentário Fixado", "t", 14, "Fixa um comentário no atirador mais perto (12 m): erra mais (fraco 6 s), é revelado e fica vulnerável 3 s.", "buff"],
		["Selo Verificado", "t", 19, "Você fica firme por 5 s; você e os amigos a até 6 m perdem veneno e lentidão e levam 15% menos dano.", "escudo"],
		["Trendsetter", "t", 16, "Trilha de 8 m na mira: os monstros nela são empurrados na direção marcada e ficam lentos.", "seta"],
		["Cancelamento Público", "e", 38, "Onda de reprovação em cone (6 m): 4 de dano, perdem bônus e batem 35% mais fraco por 6 s.", "onda"],
		["Feed Descontrolado", "e", 40, "Faixa de posts desliza 10 m pela mira por 6 s, empurrando os monstros pro lado (1 de dano por toque).", "onda"],
		["Contrato Premium", "e", 42, "Por 8 s, cada monstro derrubado dá a você e aos amigos a até 8 m um escudo que cresce (+3, até 12).", "escudo"],
	],
}

const CORES := {
	"devorador": Color(1, 0.55, 0.25), "palito": Color(0.4, 0.9, 0.95), "eclipse": Color(0.65, 0.45, 1),
	"joelho": Color(0.95, 0.85, 0.3), "prompt": Color(1, 0.5, 0.85), "raquetador": Color(0.8, 1, 0.3),
	"tatame": Color(0.95, 0.95, 1), "elimar": Color(0.45, 0.95, 0.75), "mister": Color(1, 0.8, 0.3),
	"ceo": Color(1, 0.82, 0.2),
}

# ---------- Consultas ----------

static func is_expansion(id: String) -> bool:
	return id.begins_with("x_")

static func _entry(id: String) -> Array:
	var parts := id.split("_")
	if parts.size() < 3:
		return []
	var list: Array = LISTA.get(parts[1], [])
	var n := int(parts[2]) - 1
	return list[n] if n >= 0 and n < list.size() else []

static func char_of(id: String) -> String:
	var parts := id.split("_")
	return parts[1] if parts.size() >= 3 else ""

## ids da expansão de um personagem: tipo "t" (técnicas) ou "e" (especiais).
static func ids(character_id: String, tipo: String) -> Array:
	var out := []
	var list: Array = LISTA.get(character_id, [])
	for i in list.size():
		if list[i][1] == tipo:
			out.append("x_%s_%02d" % [character_id, i + 1])
	return out

static func is_special(id: String) -> bool:
	var e := _entry(id)
	return not e.is_empty() and e[1] == "e"

static func nome(id: String) -> String:
	var e := _entry(id)
	return str(e[0]) if not e.is_empty() else id

static func desc(id: String) -> String:
	var e := _entry(id)
	return str(e[3]) if not e.is_empty() else ""

static func cd_total(id: String) -> float:
	var e := _entry(id)
	if e.is_empty():
		return 10.0
	return round(float(e[2]) * (ESPECIAL_MULT if e[1] == "e" else 1.0))

static func icone(id: String) -> Array:
	var e := _entry(id)
	return [str(e[4]) if not e.is_empty() else "estrela", CORES.get(char_of(id), Color.WHITE), id]

# ---------- Peças ----------

static func _later(p, t: float, fn: Callable) -> void:
	# timer preso ao personagem: some junto se a fase acabar
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = max(0.01, t)
	p.add_child(timer)
	timer.timeout.connect(func():
		timer.queue_free()
		if not p.downed:
			fn.call())
	timer.start()

## Igual a _later, mas só chama fn(alvo) se o monstro ainda estiver vivo (guarda por referência fraca).
static func _later_on(p, target: Node, t: float, fn: Callable) -> void:
	var tw: WeakRef = weakref(target)
	_later(p, t, func():
		var x: Object = tw.get_ref()
		if x != null and x.is_alive():
			fn.call(x))

## Chama fn a cada "interval" s, "times" vezes (para se fn devolver true).
static func _repeat(p, interval: float, times: int, fn: Callable) -> void:
	var t := Timer.new()
	t.wait_time = interval
	p.add_child(t)
	var st := {"n": times}
	t.timeout.connect(func():
		if not is_instance_valid(p) or p.downed or st["n"] <= 0:
			t.queue_free()
			return
		st["n"] -= 1
		if fn.call() == true:
			st["n"] = 0)
	t.start()

## Monstro mais perto de um ponto.
static func _closest(kit, center: Vector3, reach: float, skip := []) -> Node:
	var best: Node = null
	var best_d := reach
	for e in kit.enemies_near(center, reach):
		if e in skip:
			continue
		var d: float = e.position.distance_to(center)
		if d < best_d:
			best_d = d
			best = e
	return best

## Alvo: o travado pela mira, se estiver perto; senão o mais perto do ponto mirado.
static func _target(kit, reach: float) -> Node:
	var p = kit.p
	var t = p.target_enemy
	if is_instance_valid(t) and t.is_alive() and t.position.distance_to(p.position) <= reach + t.radius:
		return t
	var near := _closest(kit, kit.aim_spot(reach), 3.0)
	return near if near else _closest(kit, p.position, reach)

static func _hit(kit, e: Node, dmg: float, kb: float, flags := {}, dir := Vector3.ZERO) -> void:
	var p = kit.p
	if dir == Vector3.ZERO:
		dir = e.position - p.position
		dir.y = 0
		dir = dir.normalized() if dir.length() > 0.05 else p.aim_dir
	p.hit_enemy(e, dmg, dir, kb, flags.duplicate())

## Cone à frente: dot = cosseno do meio-ângulo (0,5 ≈ 60°, 0 = meia-lua).
static func _cone(kit, reach: float, dot: float, dmg: float, kb: float, flags := {}) -> Array:
	var p = kit.p
	var hit := []
	for e in kit.enemies_near(p.position, reach):
		var to: Vector3 = e.position - p.position
		to.y = 0
		if to.length() < 0.6 or to.normalized().dot(p.aim_dir) >= dot:
			if p.world.has_line_of_sight(p.position, e.position):
				_hit(kit, e, dmg, kb, flags)
				hit.append(e)
	return hit

## Faixa reta a partir de "from".
static func _line(kit, from: Vector3, dir: Vector3, length: float, width: float, dmg: float, kb: float, flags := {}, push_dir := Vector3.ZERO) -> Array:
	var hit := []
	dir.y = 0
	dir = dir.normalized()
	for e in kit.enemies_near(from + dir * length * 0.5, length * 0.5 + width):
		var to: Vector3 = e.position - from
		to.y = 0
		var along := to.dot(dir)
		if along < -0.5 or along > length:
			continue
		if (to - dir * along).length() <= width + e.radius:
			_hit(kit, e, dmg, kb, flags, push_dir)
			hit.append(e)
	return hit

## Armadilha/zona: mostra no chão e chama fn(monstros dentro) a cada "interval".
## once = some depois da primeira vez que pegar alguém.
static func _zone(kit, look: String, pos: Vector3, r: float, dur: float, interval: float, fn: Callable, once := false) -> void:
	var p = kit.p
	kit.zone(look, pos, r, dur)
	_repeat(p, interval, int(dur / interval), func():
		var inside: Array = kit.enemies_near(pos, r)
		if inside.is_empty():
			return false
		fn.call(inside)
		if once:
			Net.call_all(p.world, "end_zone_at", [look, pos])
			return true
		return false)

static func _behind(e: Node, from: Vector3) -> Vector3:
	var d: Vector3 = e.position - from
	d.y = 0
	d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
	return e.position + d * (e.radius + 1.0)

static func _side(p) -> Vector3:
	var s: Vector3 = p.aim_dir.cross(Vector3.UP).normalized()
	return s if randf() < 0.5 else -s

static func _charges(kit, n: int) -> bool:
	if not "charges" in kit or kit.charges < n:
		kit.fail("Precisa de %d cargas de comida" % n)
		return false
	kit.charges -= n
	return true

# ---------- Uso ----------

## Roda a habilidade. Devolve false se não deu pra usar (aí não entra em recarga).
static func use(kit, id: String) -> bool:
	var p = kit.p
	var c: Color = CORES.get(char_of(id), Color.WHITE)
	c.a = 0.85
	var pos: Vector3 = p.position
	var aim: Vector3 = p.aim_dir
	match id:
		# ===== DEVORADOR =====
		"x_devorador_01":
			p.hab_guard(1, 3.0, "engolir")
			kit.fx("engolir_aura", pos, 1.5, c, 0.8)
		"x_devorador_02":
			_line(kit, pos, aim, 5.0, 0.8, 4.0, 2.0, {"atordoar": 0.8})
			kit.fx("lingua_onda", pos + aim * 2.5, 2.5, Color(1, 0.4, 0.5, 0.85), 0.35)
		"x_devorador_03":
			_cone(kit, 4.5, 0.55, 5.0, 2.0, {"vulneravel": 5.0})
			kit.fx("acido_explosao", pos + aim * 2.5, 2.5, Color(0.6, 1.0, 0.2, 0.85), 0.5)
		"x_devorador_04":
			p.hab_dash(aim, 18.0, 0.38, 2.0, {"atordoar": 0.6, "lento": 1.5}, true)
			kit.fx("deslize_fumaca", pos, 1.2, Color(1, 0.85, 0.4, 0.7), 0.5)
		"x_devorador_05":
			var t := _closest(kit, pos + aim * 1.2, 2.5)
			if t == null:
				kit.fail("Nenhum monstro perto")
				return false
			p.hab_dash(t.position - pos, 10.0, 0.12)
			_hit(kit, t, 12.0, 8.0, {"atordoar": 0.8})
			kit.fx("cotovelada_impacto", t.position, 1.4, c, 0.35)
		"x_devorador_06":
			p.hab_resist(5.0)
			kit.fx("pele_pedra", pos, 1.2, Color(0.75, 0.6, 0.45, 0.8), 0.7)
		"x_devorador_07":
			if not _charges(kit, 2):
				return false
			kit.support("velocidade", pos, 6.0, 0.25, 6.0)
			kit.support("vel_ataque", pos, 6.0, 0.25, 6.0)
			kit.fx("calorias_onda", pos, 6.0, c, 0.6)
		"x_devorador_08":
			var t := _closest(kit, pos, 2.8)
			if t == null:
				kit.fail("Nenhum monstro perto pra agarrar")
				return false
			var dest: Vector3 = p.world.ray_end(pos, aim, 7.0)
			dest.y = 0
			if t.is_boss() or t.stats.get("pesado", false):
				_hit(kit, t, 8.0, 4.0, {"atordoar": 1.0})
			else:
				_hit(kit, t, 6.0, 0.0, {"arremessar": dest, "queda_dano": 6.0})
				Net.call_all(p.world, "lob_fx", [t.position + Vector3.UP, dest, 0.35, "inimigo", c])
			kit.fx("catapulta_impacto", dest, 2.0, c, 0.4)
		"x_devorador_09":
			if not _charges(kit, 4):
				return false
			kit.support("vel_ataque", pos, 0.5, 0.4, 8.0)
			var st := {"n": 0}
			p.hab_on_hit_t = 8.0
			p.hab_on_hit = func(e):
				st["n"] += 1
				if st["n"] % 3 == 0 and is_instance_valid(e):
					var at: Vector3 = e.position
					kit.fx("metabolismo_explosao", at, 2.0, c, 0.3)
					for o in kit.enemies_near(at, 2.0):
						if o != e:
							p.hit_enemy(o, 4.0, (o.position - at).normalized(), 3.0, {})
			kit.fx("metabolismo_furia", pos, 2.0, c, 1.0)
		"x_devorador_10":
			p.hab_store(4.0)
			kit.fx("devolucao_aura", pos, 2.0, c, 1.0)
			_later(p, 4.0, func():
				var dmg: float = min(30.0, 4.0 + p.stored_damage * 1.5)
				p.stored_damage = 0.0
				kit.hit_area(p.position, 4.0, dmg, 10.0, {})
				kit.fx("devolucao_explosao", p.position, 4.0, c, 0.5)
				p.world.shake(0.3, p.position))
		# ===== PALITO =====
		"x_palito_01":
			var t := _target(kit, 3.0)
			if t == null:
				kit.fail("Nenhum monstro perto")
				return false
			_hit(kit, t, 3.0, 1.0, {"lento": 4.0})
			kit.fx("tendao_corte", t.position, 1.0, c, 0.3)
		"x_palito_02":
			var t := _closest(kit, pos, 7.0)
			if t == null:
				kit.fail("Nenhum monstro perto")
				return false
			var spot := _behind(t, pos)
			p.hab_dash(spot - pos, (spot - pos).length() / 0.15, 0.15, 0.0, {}, true)
			p.hab_next({"dmg": 6.0, "flags": {"atordoar": 0.5}, "fx": "ponto_cego_impacto", "cor": c}, 3.0)
			kit.fx("ponto_cego_fumaca", pos, 1.0, c, 0.4)
		"x_palito_03":
			p.hab_guard(1, 2.5, "contra")
			kit.fx("finta_aura", pos, 1.2, c, 0.6)
		"x_palito_04":
			var mark := pos + aim * 0.5
			_zone(kit, "hab_azul", mark, 1.6, 8.0, 0.15, func(inside):
				for e in inside:
					_hit(kit, e, 5.0, 1.0, {"sangrar": true, "atordoar": 0.6})
				kit.fx("risco_explosao", mark, 1.6, c, 0.35), true)
			p.hab_dash(-aim, 16.0, 0.25)
		"x_palito_05":
			var n := 0
			for e in kit.enemies_near(pos, 2.5):
				_hit(kit, e, 1.0, 4.0, {"atordoar": 1.0, "fraco": 4.0})
				n += 1
			kit.fx("desarme_onda", pos, 2.5, c, 0.35)
		"x_palito_06":
			p.hab_dash(_side(p), 20.0, 0.3, 0.0, {}, true)
			p.hab_next({"dmg": 5.0, "fx": "parede_impacto", "cor": c}, 3.0)
		"x_palito_07":
			var t := _target(kit, 4.0)
			if t == null:
				kit.fail("Nenhum monstro perto")
				return false
			_hit(kit, t, 2.0, 0.0, {"sangrar": true, "vulneravel": 5.0})
			kit.fx("hemorragia_explosao", t.position, 1.0, Color(1, 0.2, 0.3, 0.9), 0.4)
		"x_palito_08":
			p.hab_guard(3, 6.0, "esquiva")
			kit.fx("instinto_aura", pos, 1.5, c, 1.0)
		"x_palito_09":
			var t := _target(kit, 7.0)
			if t == null:
				kit.fail("Nenhum monstro a até 7 m")
				return false
			var spot: Vector3 = t.position - (t.position - pos).normalized() * (t.radius + 0.8)
			p.hab_dash(spot - pos, max(1.0, (spot - pos).length()) / 0.18, 0.18, 0.0, {}, true)
			_later_on(p, t, 0.18, func(x):
				_hit(kit, x, 6.0, 2.0, {"atordoar": 2.5, "fraco": 4.0})
				kit.fx("silencio_impacto", x.position, 1.4, c, 0.4))
		"x_palito_10":
			var marked := []
			for e in kit.enemies_near(pos, 12.0):
				if marked.size() >= 3:
					break
				if p.world.has_line_of_sight(pos, e.position):
					marked.append(e)
					_hit(kit, e, 0.0, 0.0, {"vulneravel": 8.0})
					kit.fx("cacada_aviso", e.position, 1.0, c, 1.0)
			if marked.is_empty():
				kit.fail("Nenhum monstro à vista")
				return false
			p.hab_on_kill_t = 8.0
			p.hab_on_kill = func():
				for e in marked.duplicate():
					if not is_instance_valid(e) or not e.is_alive():
						marked.erase(e)
						p.hab_next({"dmg": 8.0, "flags": {"critico": true}, "fx": "cacada_impacto", "cor": c}, 4.0)
						p.toast("Caçada: próximo golpe +8!")
						break
		# ===== ECLIPSE =====
		"x_eclipse_01":
			for e in kit.enemies_near(pos, 12.0):
				_hit(kit, e, 0.0, 0.0, {"revelar": true, "vulneravel": 3.0})
			kit.fx("ocaso_aura", pos, 3.0, c, 0.8)
		"x_eclipse_02":
			var spot: Vector3 = kit.aim_spot(6.0)
			kit.zone("barreira", spot, 2.2, 5.0)
			kit.fx("cortina_fumaca", spot, 2.2, c, 0.5)
		"x_eclipse_03":
			var a := _closest(kit, kit.aim_spot(8.0), 6.0)
			var b := _closest(kit, a.position, 8.0, [a]) if a else null
			if a == null or b == null:
				kit.fail("Precisa de 2 monstros perto")
				return false
			_hit(kit, a, 1.0, 0.0, {"vinculo": String(b.name)})
			kit.fx("vinculo_aura", a.position, 1.0, c, 0.8)
			kit.fx("vinculo_aura", b.position, 1.0, c, 0.8)
		"x_eclipse_04":
			p.hab_dash(aim, 18.0, 0.33)
			kit.fx("rastro_fumaca", pos, 1.2, c, 0.6)
			_later(p, 0.35, func():
				kit.support("velocidade", p.position, 4.0, 0.3, 4.0)
				kit.support("limpar", p.position, 4.0, 0.0, 0.0))
		"x_eclipse_05":
			_line(kit, pos, aim, 9.0, 0.7, 3.0, 1.0, {"atordoar": 0.9, "fraco": 3.0})
			kit.fx("fenda_onda", pos + aim * 4.5, 1.5, c, 0.35)
		"x_eclipse_06":
			p.hab_guard(1, 7.0, "bloqueio")
			kit.fx("orbe_aura", pos, 1.0, c, 1.0)
		"x_eclipse_07":
			var spot: Vector3 = kit.aim_spot(9.0)
			_zone(kit, "hab_roxo", spot, 2.5, 10.0, 0.2, func(inside):
				for e in inside:
					_hit(kit, e, 0.0, 0.0, {"revelar": true, "vulneravel": 5.0, "lento": 1.5})
				kit.fx("selo_explosao", spot, 2.5, c, 0.4), true)
		"x_eclipse_08":
			var spot: Vector3 = kit.aim_spot(9.0)
			for k in 4:
				var a := TAU * k / 4.0 + PI / 4.0
				kit.fx("constelacao_aura", spot + Vector3(cos(a), 0, sin(a)) * 3.0, 0.8, c, 6.0)
			_zone(kit, "hab_roxo", spot, 3.5, 6.0, 0.5, func(inside):
				for e in inside:
					_hit(kit, e, 2.0, 0.0, {"revelar": true, "vulneravel": 1.0}))
		"x_eclipse_09":
			p.hab_guard(3, 6.0, "coroa")
			kit.fx("coroa_aura", pos, 1.5, c, 1.2)
		"x_eclipse_10":
			_line(kit, pos, aim, 12.0, 2.5, 8.0, 12.0, {"atordoar": 0.5})
			for k in 4:
				kit.fx("mare_onda", pos + aim * (2.0 + k * 3.0), 2.5, c, 0.4 + k * 0.1)
		# ===== JOELHO =====
		"x_joelho_01":
			kit.hit_area(pos, 2.8, 5.0, 9.0, {})
			kit.fx("giro_onda", pos, 2.8, c, 0.4)
		"x_joelho_02":
			p.hab_dash(aim, 24.0, 0.33, 0.0, {}, true)
			kit.fx("quicada_fumaca", pos, 1.2, c, 0.4)
		"x_joelho_03":
			p.hab_dash(aim, 16.0, 0.3, 0.0, {}, true)
			p.hab_next({"reach": 1.5, "flags": {"atordoar": 0.6}, "fx": "desvio_impacto", "cor": c}, 3.0)
		"x_joelho_04":
			p.hab_next({"dmg": 9.0, "flags": {}, "reach": 0.5, "fx": "pistao_explosao", "cor": c}, 4.0)
			kit.fx("pistao_aura", pos, 1.2, c, 0.8)
		"x_joelho_05":
			_cone(kit, 3.2, 0.0, 5.0, 4.0, {"atordoar": 1.0})
			kit.fx("pendulo_onda", pos + aim, 3.2, c, 0.4)
		"x_joelho_06":
			_zone(kit, "hab_amarelo", pos, 3.0, 6.0, 0.3, func(inside):
				for e in inside:
					_hit(kit, e, 0.0, 0.0, {"lento": 1.0}))
			kit.fx("trava_onda", pos, 3.0, c, 0.4)
		"x_joelho_07":
			var spot: Vector3 = kit.aim_spot(6.0)
			_zone(kit, "hab_amarelo", spot, 1.4, 10.0, 0.15, func(inside):
				for e in inside:
					_hit(kit, e, 4.0, 0.0, {"levitar": 1.2})
				kit.fx("piso_explosao", spot, 1.4, c, 0.35), true)
		"x_joelho_08":
			var chain := []
			var from: Vector3 = pos
			for i in 4:
				var t := _closest(kit, from, 10.0, chain)
				if t == null:
					break
				chain.append(t)
				from = t.position
			if chain.is_empty():
				kit.fail("Nenhum monstro a até 10 m")
				return false
			p.hab_dash(aim, 0.0, 0.25 * chain.size() + 0.1, 0.0, {}, true)
			for i in chain.size():
				var t: Node = chain[i]
				_later_on(p, t, 0.25 * i, func(x):
					p.position = Vector3(x.position.x, 0, x.position.z) - (x.position - p.position).normalized() * (x.radius + 0.6)
					_hit(kit, x, 7.0, 6.0, {"atordoar": 0.4})
					kit.fx("ricochete_impacto", x.position, 1.2, c, 0.3))
		"x_joelho_09":
			p.hab_dash(aim, 0.0, 1.9, 0.0, {}, true)
			for i in 3:
				var rr := 2.5 + i * 0.5
				var dmg := 5.0 + i * 2.0
				_later(p, 0.6 * (i + 1), func():
					kit.hit_area(p.position, rr, dmg, 7.0, {"atordoar": 0.3})
					kit.fx("pogo_onda", p.position, rr, c, 0.4)
					p.world.shake(0.2, p.position))
		"x_joelho_10":
			var pts := []
			for k in 3:
				var at: Vector3 = p.world.ray_end(pos, aim, 3.0 + k * 3.0)
				pts.append(Vector3(at.x, 0, at.z))
			for k in 3:
				var here: Vector3 = pts[k]
				var nxt = pts[k + 1] if k < 2 else null
				_zone(kit, "hab_amarelo", here, 1.5, 8.0, 0.2, func(inside):
					for e in inside:
						if nxt is Vector3:
							_hit(kit, e, 1.0, 0.0, {"arremessar": nxt})
						else:
							_hit(kit, e, 6.0, 0.0, {"levitar": 1.0})
					kit.fx("mola_explosao", here, 1.5, c, 0.3))
		# ===== PROMPT =====
		"x_prompt_01":
			var t := _target(kit, 8.0)
			if t == null:
				kit.fail("Nenhum monstro perto da mira")
				return false
			_hit(kit, t, 0.0, 0.0, {"vulneravel": 6.0})
			kit.fx("sublinhado_desenho", t.position, 1.2, c, 0.5)
		"x_prompt_02":
			var spot: Vector3 = kit.aim_spot(7.0)
			var modo: int = int(p.get_meta("paleta", 0))
			p.set_meta("paleta", (modo + 1) % 3)
			var looks := ["hab_vermelho", "hab_azul", "hab_amarelo"]
			var kinds := [["dano", 0.25], ["defesa", 0.3], ["velocidade", 0.3]]
			kit.zone(looks[modo], spot, 3.0, 6.0)
			p.toast(["Paleta vermelha: +25% de dano", "Paleta azul: -30% de dano recebido", "Paleta amarela: +30% de velocidade"][modo])
			_repeat(p, 1.0, 6, func():
				kit.support(kinds[modo][0], spot, 3.0, kinds[modo][1], 1.5)
				return false)
		"x_prompt_03":
			var center: Vector3 = p.world.ray_end(pos, aim, 3.0)
			var side: Vector3 = aim.cross(Vector3.UP).normalized()
			for k in [-1.6, 0.0, 1.6]:
				kit.zone("barreira", Vector3(center.x, 0, center.z) + side * k, 1.3, 5.0)
			kit.fx("regua_desenho", center, 2.5, c, 0.5)
		"x_prompt_04":
			var spot: Vector3 = kit.aim_spot(8.0)
			_zone(kit, "hab_branco", spot, 3.0, 6.0, 0.5, func(inside):
				for e in inside:
					_hit(kit, e, 0.0, 0.0, {"lento": 1.0, "fraco": 1.0}))
			kit.fx("hachura_desenho", spot, 3.0, c, 0.5)
		"x_prompt_05":
			_line(kit, pos, aim, 7.0, 2.0, 2.0, 14.0, {"atordoar": 0.4}, aim)
			kit.fx("pincel_onda", pos + aim * 3.5, 3.0, c, 0.4)
		"x_prompt_06":
			var t := _target(kit, 9.0)
			if t == null:
				kit.fail("Nenhum monstro perto da mira")
				return false
			_hit(kit, t, 0.0, 0.0, {"legenda": 8.0})
			kit.fx("legenda_desenho", t.position, 1.0, c, 0.5)
		"x_prompt_07":
			kit.fx("plataforma_desenho", pos + aim * 2.0, 2.0, c, 0.6)
			p.hab_dash(aim, 24.0, 0.33, 0.0, {}, true)
			p.hab_next({"dmg": 4.0, "fx": "plataforma_impacto", "cor": c}, 3.0)
		"x_prompt_08":
			var pts := []
			for k in 3:
				var at: Vector3 = p.world.ray_end(pos, aim, 3.0 + k * 2.5)
				pts.append(Vector3(at.x, 0, at.z))
			_zone(kit, "hab_azul", pts[0], 1.3, 4.0, 0.3, func(inside):
				for e in inside:
					_hit(kit, e, 0.0, 0.0, {"lento": 1.5}))
			_zone(kit, "hab_amarelo", pts[1], 1.3, 4.0, 0.3, func(inside):
				for e in inside:
					_hit(kit, e, 0.0, 0.0, {"levitar": 0.8}))
			kit.zone("hab_rosa", pts[2], 1.8, 2.5)
			_later(p, 2.5, func():
				kit.hit_area(pts[2], 1.8, 8.0, 6.0, {})
				kit.fx("tinta_explosao", pts[2], 1.8, c, 0.45))
		"x_prompt_09":
			var spot: Vector3 = kit.aim_spot(8.0)
			_zone(kit, "hab_rosa", spot, 3.5, 6.0, 1.0, func(inside):
				for e in inside:
					_hit(kit, e, 0.0, 0.0, {"registrar": 6.0}))
			kit.fx("revisao_desenho", spot, 3.5, c, 0.6)
			for e in kit.enemies_near(spot, 3.5):
				_hit(kit, e, 0.0, 0.0, {"registrar": 6.0})
		"x_prompt_10":
			var spot: Vector3 = kit.aim_spot(8.0)
			for e in kit.enemies_near(spot, 5.0):
				var off := Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
				_hit(kit, e, 0.0, 0.0, {"arremessar": spot + off, "vulneravel": 4.0})
			kit.fx("dobra_onda", spot, 5.0, c, 0.5)
			_later(p, 0.6, func():
				kit.hit_area(spot, 2.0, 6.0, 4.0, {})
				kit.fx("dobra_explosao", spot, 2.0, c, 0.4))
		# ===== RAQUETADOR =====
		"x_raquetador_01":
			var spot: Vector3 = kit.aim_spot(11.0)
			_H()._delayed_blast(kit, spot, 0.7, 2.2, 7.0, 4.0, {}, "lob_explosao", c, "bola")
		"x_raquetador_02":
			var spot: Vector3 = kit.aim_spot(6.0)
			p.hab_dash(spot - pos, max(1.0, (spot - pos).length()) / 0.3, 0.3, 0.0, {}, true)
			_later(p, 0.3, func():
				kit.hit_area(p.position, 1.8, 11.0, 6.0, {"atordoar": 1.0})
				kit.fx("smash_explosao", p.position, 1.8, c, 0.4)
				p.world.shake(0.2, p.position))
		"x_raquetador_03":
			var t := _target(kit, 8.0)
			if t == null:
				kit.fail("Nenhum monstro perto da mira")
				return false
			_hit(kit, t, 1.0, 0.0, {})
			kit.fx("prensada_aviso", t.position, 0.8, c, 5.0)
			var st := {"done": false}
			var tw: WeakRef = weakref(t)
			p.hab_on_hit_t = 5.0
			p.hab_on_hit = func(e):
				var x: Object = tw.get_ref()
				if x != null and e == x and not st["done"]:
					st["done"] = true
					p.hab_on_hit_t = 0.0
					kit.hit_area(x.position, 2.2, 8.0, 5.0, {})
					kit.fx("prensada_explosao", x.position, 2.2, c, 0.4)
			_later_on(p, t, 5.0, func(x):
				if not st["done"]:
					_hit(kit, x, 2.0, 0.0, {}))
		"x_raquetador_04":
			var center: Vector3 = p.world.ray_end(pos, aim, 2.5)
			var side: Vector3 = aim.cross(Vector3.UP).normalized()
			for k in [-1.6, 0.0, 1.6]:
				kit.zone("barreira", Vector3(center.x, 0, center.z) + side * k, 1.3, 4.0)
			kit.fx("rede_aura", center, 2.0, c, 0.5)
		"x_raquetador_05":
			var t := _closest(kit, pos, 12.0)
			if t == null:
				kit.fail("Nenhum monstro a até 12 m")
				return false
			Net.call_all(p.world, "lob_fx", [pos + Vector3.UP, t.position, 0.5, "bola", c])
			_later_on(p, t, 0.5, func(x):
				_hit(kit, x, 8.0, 4.0, {})
				kit.fx("bola_impacto", x.position, 1.2, c, 0.3))
		"x_raquetador_06":
			var spot: Vector3 = kit.aim_spot(9.0)
			Net.call_all(p.world, "lob_fx", [pos + Vector3.UP, spot, 0.4, "bola", c])
			_zone(kit, "hab_verde", spot, 1.5, 8.0, 0.15, func(inside):
				for e in inside:
					_hit(kit, e, 3.0, 0.0, {"atordoar": 1.2, "vulneravel": 3.0})
				kit.fx("efeito_morto_explosao", spot, 1.5, c, 0.3), true)
		"x_raquetador_07":
			p.hab_dash(_side(p), 16.0, 0.3)
			p.hab_next({"dmg": 6.0, "fx": "troca_impacto", "cor": c}, 3.0)
		"x_raquetador_08":
			var chain := []
			var from: Vector3 = pos
			for i in 4:
				var t := _closest(kit, from, 12.0, chain)
				if t == null:
					break
				chain.append(t)
				from = t.position
			if chain.is_empty():
				kit.fail("Nenhum monstro a até 12 m")
				return false
			var prev: Vector3 = pos + Vector3.UP
			for i in chain.size():
				var t: Node = chain[i]
				var dmg := 5.0 + i * 2.0
				Net.call_all(p.world, "lob_fx", [prev, t.position, 0.25, "bola", c])
				prev = t.position + Vector3.UP
				_later_on(p, t, 0.25 * (i + 1), func(x):
					_hit(kit, x, dmg, 3.0, {})
					kit.fx("bola_impacto", x.position, 1.0, c, 0.3))
		"x_raquetador_09":
			var spot: Vector3 = kit.aim_spot(9.0)
			_zone(kit, "hab_verde", spot, 3.5, 7.0, 0.6, func(inside):
				for e in inside:
					_hit(kit, e, 1.0, 0.0, {"levitar": 0.7}))
			kit.fx("quadra_onda", spot, 3.5, c, 0.5)
		"x_raquetador_10":
			var side: Vector3 = aim.cross(Vector3.UP).normalized()
			for k in 3:
				var at: Vector3 = p.world.ray_end(pos, aim, 3.0 + k * 3.0)
				var spot := Vector3(at.x, 0, at.z) + side * (1.5 if k % 2 == 0 else -1.5)
				var last := k == 2
				_later(p, 0.3 * (k + 1), func():
					kit.hit_area(spot, 1.8, 8.0 if last else 6.0, 9.0 if last else 3.0, {"atordoar": 1.2} if last else {})
					kit.fx("saque_explosao", spot, 1.8, c, 0.35))
		# ===== TATAME =====
		"x_tatame_01":
			var t := _target(kit, 2.5)
			if t == null:
				kit.fail("Nenhum monstro perto")
				return false
			_hit(kit, t, 3.0, 0.0, {"atordoar": 1.0, "fraco": 5.0})
			kit.fx("chave_impacto", t.position, 1.0, c, 0.3)
		"x_tatame_02":
			var t := _closest(kit, pos + aim * 1.2, 2.5)
			if t == null:
				kit.fail("Nenhum monstro na frente")
				return false
			_hit(kit, t, 4.0, 2.0, {"atordoar": 1.5, "levitar": 0.3})
			kit.fx("rasteira_onda", t.position, 1.2, c, 0.35)
		"x_tatame_03":
			var t := _closest(kit, pos, 6.0)
			var spot: Vector3 = _behind(t, pos) if t else pos + aim * 4.0
			p.hab_dash(spot - pos, max(1.0, (spot - pos).length()) / 0.3, 0.3, 0.0, {}, true)
			kit.fx("rolamento_fumaca", pos, 1.0, c, 0.4)
		"x_tatame_04":
			p.hab_resist(3.0)
			kit.support("defesa", pos, 0.5, 0.4, 3.0)
			kit.fx("pele_pedra", pos, 1.2, c, 0.7)
		"x_tatame_05":
			var t := _target(kit, 2.5)
			if t == null:
				kit.fail("Nenhum monstro perto")
				return false
			_hit(kit, t, 3.0, 0.0, {"fraco": 4.0, "lento": 3.0})
			kit.fx("trava_impacto", t.position, 1.0, c, 0.3)
		"x_tatame_06":
			var t := _target(kit, 2.5)
			if t == null:
				kit.fail("Nenhum monstro perto")
				return false
			_hit(kit, t, 0.0, 0.0, {"lento": 4.0, "atordoar": 0.5})
			kit.fx("laco_impacto", t.position, 1.0, c, 0.3)
		"x_tatame_07":
			_cone(kit, 2.5, 0.3, 2.0, 2.0, {"atordoar": 1.2})
			kit.fx("pulso_onda", pos + aim, 2.0, c, 0.3)
		"x_tatame_08":
			_zone(kit, "hab_branco", pos, 3.5, 4.0, 0.5, func(inside):
				for e in inside:
					_hit(kit, e, 0.5, 0.0, {"atordoar": 0.6}))
			kit.fx("dominio_onda", pos, 3.5, c, 0.5)
		"x_tatame_09":
			var chain := []
			for i in 3:
				var t := _closest(kit, pos, 8.0, chain)
				if t == null:
					break
				chain.append(t)
			if chain.is_empty():
				kit.fail("Nenhum monstro a até 8 m")
				return false
			var drop: Vector3 = p.world.ray_end(pos, aim, 2.0)
			drop.y = 0
			p.hab_dash(aim, 0.0, 0.3 * chain.size() + 0.1, 0.0, {}, true)
			for i in chain.size():
				var t: Node = chain[i]
				_later_on(p, t, 0.3 * i, func(x):
					_hit(kit, x, 6.0, 0.0, {"atordoar": 1.0, "arremessar": drop + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))})
					kit.fx("pegada_impacto", x.position, 1.2, c, 0.3))
			_later(p, 0.3 * chain.size(), func(): kit.fx("pegada_onda", drop, 2.0, c, 0.4))
		"x_tatame_10":
			p.hab_guard(1, 6.0, "contra")
			kit.fx("faixa_aura", pos, 1.5, c, 1.2)
		# ===== ELIMAR =====
		"x_elimar_01":
			kit.support("limpar", pos, 5.0, 0.0, 0.0)
			_cone(kit, 5.0, 0.5, 3.0, 1.0, {"desbuff": true})
			kit.fx("citrico_onda", pos + aim * 2.0, 3.0, Color(1, 0.9, 0.3, 0.8), 0.45)
		"x_elimar_02":
			_cone(kit, 4.0, 0.5, 2.0, 12.0, {"atordoar": 0.6})
			kit.fx("espuma_onda", pos + aim * 2.0, 2.5, Color(0.9, 0.95, 1, 0.85), 0.4)
		"x_elimar_03":
			var t := _target(kit, 8.0)
			if t == null:
				kit.fail("Nenhum monstro perto da mira")
				return false
			_hit(kit, t, 0.0, 0.0, {"levitar": 1.5})
			kit.fx("bolha_aura", t.position, 1.2, c, 1.5)
			_later_on(p, t, 1.5, func(x):
				_hit(kit, x, 4.0, 2.0, {"lento": 2.0})
				kit.fx("bolha_explosao", x.position, 1.2, c, 0.3))
		"x_elimar_04":
			for k in 3:
				var at: Vector3 = p.world.ray_end(pos, aim, 2.0 + k * 2.0)
				var spot := Vector3(at.x, 0, at.z)
				_zone(kit, "hab_rosa", spot, 1.3, 6.0, 0.3, func(inside):
					for e in inside:
						_hit(kit, e, 0.0, 0.0, {"lento": 1.2}))
		"x_elimar_05":
			var st := {"last": -9.0}
			p.hab_on_hit_t = 6.0
			p.hab_on_hit = func(_e):
				var now := Time.get_ticks_msec() / 1000.0
				if now - st["last"] >= 1.0:
					st["last"] = now
					kit.support("vel_ataque", p.position, 8.0, 0.2, 2.0)
			kit.fx("brinde_aura", pos, 1.5, c, 0.8)
		"x_elimar_06":
			kit.support("limpar", pos, 5.0, 0.0, 0.0)
			kit.support("defesa", pos, 5.0, 0.25, 6.0)
			kit.fx("antichama_aura", pos, 2.5, Color(0.9, 0.95, 1, 0.8), 0.9)
		"x_elimar_07":
			for s in ["q", "r", "e"]:
				var other: String = _H().loadout(p.character_id)[s]
				if other == id:
					continue
				if other == "tecnica":
					kit.tech_cd *= 0.5
				elif other == "especial":
					kit.special_cd *= 0.5
				elif kit.slot_cd.has(other):
					kit.slot_cd[other] = float(kit.slot_cd[other]) * 0.5
			kit.fx("dosagem_aura", pos, 1.2, c, 0.6)
			p.toast("Recargas pela metade!")
		"x_elimar_08":
			_line(kit, pos, aim, 8.0, 1.6, 4.0, 12.0, {"atordoar": 0.8}, aim)
			kit.support("limpar", pos, 6.0, 0.0, 0.0)
			for k in 3:
				kit.fx("cascata_onda", pos + aim * (2.0 + k * 2.5), 2.0, Color(0.9, 0.95, 1, 0.85), 0.4 + k * 0.1)
		"x_elimar_09":
			var center: Vector3 = kit.aim_spot(8.0)
			var foci := []
			for k in 5:
				var a := TAU * k / 5.0
				foci.append(center + Vector3(cos(a), 0, sin(a)) * (2.2 if k > 0 else 0.0))
			var popped := {}
			for k in foci.size():
				var here: Vector3 = foci[k]
				_zone(kit, "hab_verde", here, 1.2, 8.0, 0.15, func(inside):
					if popped.has(k):
						return
					popped[k] = true
					for e in inside:
						_hit(kit, e, 5.0, 2.0, {"lento": 2.0})
					kit.fx("fermentacao_explosao", here, 1.2, c, 0.3)
					# outro foco estoura junto
					for j in foci.size():
						if not popped.has(j):
							popped[j] = true
							var other_at: Vector3 = foci[j]
							Net.call_all(p.world, "end_zone_at", ["hab_verde", other_at])
							kit.hit_area(other_at, 1.2, 5.0, 2.0, {"lento": 2.0})
							kit.fx("fermentacao_explosao", other_at, 1.2, c, 0.3)
							break, true)
		"x_elimar_10":
			var modo: int = int(p.get_meta("coquetel", 0))
			p.set_meta("coquetel", 1 - modo)
			if modo == 0:
				kit.support("dano", pos, 6.0, 0.25, 6.0)
				kit.support("velocidade", pos, 6.0, 0.2, 6.0)
				kit.fx("coquetel_clara_onda", pos, 6.0, Color(1, 0.95, 0.6, 0.8), 0.6)
				p.toast("Mistura clara: amigos mais fortes!")
			else:
				kit.hit_area(pos, 6.0, 3.0, 2.0, {"fraco": 6.0, "lento": 2.0})
				kit.fx("coquetel_amarga_onda", pos, 6.0, Color(0.6, 0.3, 0.8, 0.8), 0.6)
				p.toast("Mistura amarga: monstros enfraquecidos!")
		# ===== MISTER =====
		"x_mister_01":
			var seen := {}
			p.hab_on_hit_t = 6.0
			p.hab_on_hit = func(e):
				seen[e.name] = true
				if seen.size() >= 3:
					p.hab_on_hit_t = 0.0
					if "seguidores" in kit:
						kit.seguidores = mini(kit.seguidores + 1, kit.MAX_SEGUIDORES)
					p.hab_next({"dmg": 8.0, "fx": "algoritmo_impacto", "cor": c}, 4.0)
					p.toast("Engajamento! +1 seguidor e próximo golpe +8")
			kit.fx("algoritmo_aura", pos, 1.2, c, 0.8)
		"x_mister_02":
			var t := _target(kit, 10.0)
			if t == null:
				kit.fail("Nenhum monstro perto da mira")
				return false
			_hit(kit, t, 0.0, 0.0, {"desbuff": true, "revelar": true, "vulneravel": 3.0})
			kit.fx("nota_aviso", t.position, 1.0, c, 0.8)
		"x_mister_03":
			var spot: Vector3 = kit.aim_spot(7.0)
			var modo: int = int(p.get_meta("enquete", 0))
			p.set_meta("enquete", 1 - modo)
			if modo == 0:
				_zone(kit, "hab_azul", spot, 3.0, 6.0, 0.5, func(inside):
					for e in inside:
						_hit(kit, e, 0.0, 0.0, {"fraco": 1.0}))
				p.toast("Enquete azul: monstros erram mais")
			else:
				kit.zone("hab_amarelo", spot, 3.0, 6.0)
				_repeat(p, 1.0, 6, func():
					kit.support("velocidade", spot, 3.0, 0.3, 1.5)
					return false)
				p.toast("Enquete dourada: amigos mais rápidos")
		"x_mister_04":
			p.hab_guard(1, 6.0, "pacto")
			kit.support("defesa", pos, 6.0, 0.3, 6.0)
			kit.fx("pacto_aura", pos, 2.0, c, 0.8)
		"x_mister_05":
			var best: Node = null
			var best_d := 12.0
			for e in kit.enemies_near(pos, 12.0):
				var d: float = e.position.distance_to(pos) - (4.0 if e.stats.has("tiro") else 0.0)
				if d < best_d:
					best_d = d
					best = e
			if best == null:
				kit.fail("Nenhum monstro a até 12 m")
				return false
			_hit(kit, best, 0.0, 0.0, {"fraco": 6.0, "revelar": true, "vulneravel": 3.0})
			kit.fx("comentario_aviso", best.position, 1.0, c, 0.8)
		"x_mister_06":
			p.hab_resist(5.0)
			kit.support("limpar", pos, 6.0, 0.0, 0.0)
			kit.support("defesa", pos, 6.0, 0.15, 5.0)
			kit.fx("selo_aura", pos, 2.0, c, 0.8)
		"x_mister_07":
			_line(kit, pos, aim, 8.0, 1.5, 1.0, 8.0, {"lento": 1.5}, aim)
			kit.fx("trend_onda", pos + aim * 4.0, 2.0, c, 0.4)
		"x_mister_08":
			_cone(kit, 6.0, 0.45, 4.0, 3.0, {"desbuff": true, "fraco": 6.0})
			kit.fx("cancelamento_onda", pos + aim * 3.0, 3.5, Color(1, 0.3, 0.3, 0.8), 0.5)
		"x_mister_09":
			var side: Vector3 = aim.cross(Vector3.UP).normalized()
			var st := {"k": 0}
			_repeat(p, 0.5, 12, func():
				var d: float = 2.0 + st["k"] * 0.7
				st["k"] += 1
				var at: Vector3 = p.world.ray_end(pos, aim, d)
				var here := Vector3(at.x, 0, at.z)
				kit.fx("feed_onda", here, 2.0, c, 0.4)
				for e in kit.enemies_near(here, 2.0):
					_hit(kit, e, 1.0, 10.0, {}, side if (e.position - here).dot(side) >= 0 else -side)
				return false)
		"x_mister_10":
			var st := {"n": 0}
			p.hab_on_kill_t = 8.0
			p.hab_on_kill = func():
				st["n"] += 1
				kit.support("escudo", p.position, 8.0, min(12.0, 3.0 * st["n"]), 6.0)
			kit.fx("contrato_aura", pos, 2.0, c, 1.0)
		_:
			return false
	return true

static func _H() -> GDScript:
	return load("res://scripts/kits/habilidades.gd")
