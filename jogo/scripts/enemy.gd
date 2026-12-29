extends CharacterBody3D
## Monstro. Só o anfitrião roda a inteligência e aplica dano; os outros veem pelo Synchronizer.

const TYPES := {
	# Boneco de Treino (Santuário da SB): não anda nem ataca; a vida cai como a de um monstro e,
	# quando acaba, ele cai e renasce inteiro 2 s depois. Mostra o dano somado.
	"boneco": {"nome": "Boneco de Treino", "hp": 25.0, "speed": 0.0, "damage": 0.0, "range": 0.0, "windup": 1.0,
		"cooldown": 1.0, "radius": 0.5, "scale": 1.0, "color": Color(0.85, 0.7, 0.4), "detail": Color(0.6, 0.42, 0.22),
		"estatico": true, "treino": true},
	"zumbi": {"nome": "Zumbi", "hp": 14.0, "speed": 3.0, "damage": 3.0, "range": 1.5, "windup": 0.45,
		"cooldown": 1.3, "radius": 0.45, "scale": 1.0, "color": Color(0.35, 0.6, 0.3), "detail": Color(0.3, 0.25, 0.45)},
	"arqueiro": {"nome": "Arqueiro Ossudo", "hp": 9.0, "speed": 2.6, "damage": 2.0, "range": 11.0, "windup": 0.6,
		"cooldown": 2.2, "radius": 0.35, "scale": 0.95, "color": Color(0.85, 0.83, 0.75), "detail": Color(0.45, 0.3, 0.2),
		"keep_distance": 5.0},
	"chefe": {"nome": "Guardião", "hp": 140.0, "speed": 2.3, "damage": 7.0, "range": 3.0, "windup": 1.0,
		"cooldown": 2.6, "radius": 1.0, "scale": 2.2, "color": Color(0.45, 0.25, 0.6), "detail": Color(0.95, 0.75, 0.2),
		"slam_radius": 3.6, "chefe": true, "furia_texto": "O Guardião ficou FURIOSO!", "onda": true,
		"invoca": [[0.66, ["zumbi", "zumbi"]], [0.33, ["zumbi", "zumbi", "arqueiro"]]]},
	# ----- Capítulo 2 -----
	"aranha": {"nome": "Aranha", "hp": 7.0, "speed": 4.6, "damage": 2.0, "range": 1.2, "windup": 0.3,
		"cooldown": 1.0, "radius": 0.4, "scale": 0.8, "color": Color(0.2, 0.18, 0.22), "detail": Color(0.75, 0.15, 0.2)},
	"bruto": {"nome": "Bruto", "hp": 45.0, "speed": 2.0, "damage": 6.0, "range": 2.0, "windup": 0.9,
		"cooldown": 2.4, "radius": 0.7, "scale": 1.5, "color": Color(0.45, 0.5, 0.35), "detail": Color(0.35, 0.25, 0.2),
		"slam_radius": 2.4, "pesado": true},
	"ninho": {"nome": "Ninho", "hp": 35.0, "speed": 0.0, "damage": 0.0, "range": 0.0, "windup": 1.0,
		"cooldown": 5.0, "radius": 0.8, "scale": 1.0, "color": Color(0.3, 0.22, 0.25), "detail": Color(0.95, 0.55, 0.9),
		"estatico": true, "cria": ["aranha"], "max_crias": 3, "alcance_cria": 16.0},
	"matriarca": {"nome": "A Matriarca", "hp": 260.0, "speed": 3.0, "damage": 7.0, "range": 2.6, "windup": 0.7,
		"cooldown": 2.2, "radius": 1.4, "scale": 2.6, "color": Color(0.22, 0.15, 0.25), "detail": Color(0.9, 0.2, 0.35),
		"slam_radius": 2.8, "chefe": true, "furia_texto": "A Matriarca ficou FURIOSA!",
		"invoca": [[0.7, ["aranha", "aranha", "aranha", "aranha"]], [0.4, ["aranha", "aranha", "aranha", "aranha", "bruto"]]]},
	# ----- Capítulo 3 -----
	"coroado": {"nome": "O Coroado das Cinzas", "hp": 380.0, "speed": 2.4, "damage": 8.0, "range": 3.0, "windup": 0.9,
		"cooldown": 2.0, "radius": 1.1, "scale": 2.4, "color": Color(0.3, 0.28, 0.32), "detail": Color(1.0, 0.45, 0.1),
		"slam_radius": 3.4, "chefe": true, "furia_texto": "O Coroado das Cinzas ficou FURIOSO!",
		"invoca": [[0.66, ["arqueiro", "arqueiro", "zumbi", "zumbi"]], [0.33, ["bruto", "arqueiro", "arqueiro"]]]},
	# ----- Capítulo 4 -----
	"fantasma": {"nome": "Fantasma Gelado", "hp": 13.0, "speed": 3.6, "damage": 3.0, "range": 1.5, "windup": 0.4,
		"cooldown": 1.2, "radius": 0.4, "scale": 1.0, "color": Color(0.72, 0.88, 1.0), "detail": Color(0.35, 0.55, 0.85),
		"translucido": true, "gela": 1.2},
	"golem": {"nome": "Golem de Gelo", "hp": 75.0, "speed": 1.7, "damage": 8.0, "range": 2.2, "windup": 1.0,
		"cooldown": 2.8, "radius": 0.85, "scale": 1.7, "color": Color(0.7, 0.82, 0.95), "detail": Color(0.3, 0.5, 0.8),
		"slam_radius": 2.6, "pesado": true},
	"gigante": {"nome": "O Gigante do Gelo", "hp": 540.0, "speed": 2.1, "damage": 9.0, "range": 3.2, "windup": 1.0,
		"cooldown": 2.2, "radius": 1.3, "scale": 2.8, "color": Color(0.62, 0.78, 0.95), "detail": Color(0.2, 0.45, 0.85),
		"slam_radius": 3.6, "chefe": true, "furia_texto": "O Gigante do Gelo ficou FURIOSO!",
		"invoca": [[0.66, ["fantasma", "fantasma", "fantasma"]], [0.33, ["golem", "fantasma", "fantasma", "fantasma"]]]},
	# ----- Capítulo 5 -----
	"cultista": {"nome": "Cultista Sombrio", "hp": 16.0, "speed": 2.6, "damage": 3.0, "range": 10.0, "windup": 0.7,
		"cooldown": 2.4, "radius": 0.38, "scale": 1.0, "color": Color(0.3, 0.18, 0.4), "detail": Color(0.75, 0.35, 1.0),
		"keep_distance": 6.0, "tiro": "sombra", "curandeiro": true},
	"eco": {"nome": "Eco da Sombra", "hp": 40.0, "speed": 3.0, "damage": 4.0, "range": 10.0, "windup": 0.6,
		"cooldown": 1.9, "radius": 0.6, "scale": 1.4, "color": Color(0.12, 0.08, 0.18), "detail": Color(0.7, 0.3, 1.0),
		"keep_distance": 5.0, "tiro": "sombra", "leque": 3, "translucido": true},
	"sombra": {"nome": "A Sombra Ancestral", "hp": 780.0, "speed": 2.6, "damage": 9.0, "range": 3.0, "windup": 0.9,
		"cooldown": 2.0, "radius": 1.2, "scale": 2.6, "color": Color(0.1, 0.06, 0.15), "detail": Color(0.75, 0.3, 1.0),
		"slam_radius": 3.2, "chefe": true, "furia_texto": "A Sombra Ancestral despertou de verdade!",
		"invoca": [[0.75, ["eco", "cultista", "cultista"]], [0.5, ["eco", "eco"]], [0.25, ["eco", "eco", "cultista", "golem"]]]},
	# ----- Monstros novos (v7): espalhados por todos os capítulos e no Capítulo 6 -----
	"rastejante": {"nome": "Rastejante", "hp": 12.0, "speed": 4.2, "damage": 3.0, "range": 1.3, "windup": 0.3,
		"cooldown": 1.0, "radius": 0.4, "scale": 0.9, "color": Color(0.42, 0.38, 0.33), "detail": Color(0.22, 0.17, 0.15),
		"enterrado": true},
	"carnical": {"nome": "Carniçal", "hp": 24.0, "speed": 3.9, "damage": 3.5, "range": 1.4, "windup": 0.35,
		"cooldown": 0.9, "radius": 0.45, "scale": 1.05, "color": Color(0.55, 0.5, 0.45), "detail": Color(0.5, 0.08, 0.08),
		"frenesi": true},
	"morcego": {"nome": "Morcego", "hp": 4.0, "speed": 6.2, "damage": 1.5, "range": 1.1, "windup": 0.2,
		"cooldown": 1.3, "radius": 0.3, "scale": 0.7, "color": Color(0.18, 0.12, 0.16), "detail": Color(0.9, 0.2, 0.2),
		"voador": true, "zigue": true},
	"inchado": {"nome": "Inchado", "hp": 22.0, "speed": 1.9, "damage": 9.0, "range": 1.6, "windup": 0.9,
		"cooldown": 1.0, "radius": 0.6, "scale": 1.3, "color": Color(0.55, 0.62, 0.35), "detail": Color(0.75, 0.85, 0.2),
		"explode": 2.8},
	"lamentadora": {"nome": "Lamentadora", "hp": 26.0, "speed": 2.4, "damage": 3.0, "range": 1.5, "windup": 0.5,
		"cooldown": 1.4, "radius": 0.4, "scale": 1.1, "color": Color(0.85, 0.85, 0.92), "detail": Color(0.15, 0.15, 0.25),
		"translucido": true, "grito": 6.0},
	"olho": {"nome": "Olho Vigia", "hp": 18.0, "speed": 0.0, "damage": 6.0, "range": 14.0, "windup": 1.0,
		"cooldown": 3.0, "radius": 0.5, "scale": 1.0, "color": Color(0.9, 0.85, 0.8), "detail": Color(0.8, 0.1, 0.15),
		"fixo": true, "voador": true},
	"armadura": {"nome": "Armadura Assombrada", "hp": 60.0, "speed": 1.8, "damage": 7.0, "range": 2.0, "windup": 0.8,
		"cooldown": 2.2, "radius": 0.6, "scale": 1.35, "color": Color(0.4, 0.42, 0.48), "detail": Color(0.3, 0.9, 0.7),
		"pesado": true, "escudo_frontal": 0.3, "slam_radius": 2.2},
	"cova": {"nome": "Cova Aberta", "hp": 40.0, "speed": 0.0, "damage": 0.0, "range": 0.0, "windup": 1.0,
		"cooldown": 4.5, "radius": 0.8, "scale": 1.0, "color": Color(0.25, 0.18, 0.12), "detail": Color(0.8, 0.25, 0.15),
		"estatico": true, "cria": ["rastejante", "rastejante", "zumbi"], "max_crias": 3, "alcance_cria": 15.0},
	# ----- Capítulo 6 -----
	"coveiro": {"nome": "O Coveiro", "hp": 900.0, "speed": 2.4, "damage": 9.0, "range": 3.0, "windup": 0.9,
		"cooldown": 2.0, "radius": 1.2, "scale": 2.5, "color": Color(0.32, 0.29, 0.25), "detail": Color(0.24, 0.17, 0.12),
		"slam_radius": 3.2, "chefe": true, "furia_texto": "O Coveiro apagou as luzes...",
		"invoca": [[0.75, ["rastejante", "rastejante", "rastejante", "rastejante"]], [0.5, ["carnical", "carnical", "inchado"]],
			[0.25, ["rastejante", "rastejante", "armadura", "lamentadora"]]]},
	# ----- Ilha da Fome · Ato 1: O Paraíso Devastado — fichas do guia (vida, dano, defesa %, velocidade 1-10) -----
	# Velocidade da ficha → m/s: 1,4 + 0,36 × vel. Modelos em blocos: ferramentas/gerar_mobs_ilha.gd.
	"catador": {"nome": "Catador de Alimentos", "hp": 20.0, "speed": 4.3, "damage": 1.0, "defesa": 0.03, "range": 1.3, "windup": 0.35,
		"cooldown": 1.1, "radius": 0.4, "scale": 0.85, "color": Color(0.75, 0.45, 0.2), "detail": Color(0.3, 0.2, 0.15),
		"catador": true},
	"faminto": {"nome": "Faminto", "hp": 25.0, "speed": 3.2, "damage": 2.0, "defesa": 0.05, "range": 1.4, "windup": 0.42,
		"cooldown": 1.3, "radius": 0.45, "scale": 1.0, "color": Color(0.5, 0.7, 0.3), "detail": Color(0.6, 0.2, 0.3),
		"fome": true, "matilha": true},
	"ladrao": {"nome": "Ladrão de Banquete", "hp": 22.0, "speed": 4.6, "damage": 1.0, "defesa": 0.04, "range": 1.4, "windup": 0.4,
		"cooldown": 1.1, "radius": 0.42, "scale": 1.0, "color": Color(0.45, 0.3, 0.25), "detail": Color(0.2, 0.8, 0.7),
		"ladrao": true},
	"cozinheiro": {"nome": "Cozinheiro Corrompido", "hp": 30.0, "speed": 2.85, "damage": 2.0, "defesa": 0.08, "range": 11.0, "windup": 0.6,
		"cooldown": 2.4, "radius": 0.6, "scale": 1.2, "color": Color(0.9, 0.85, 0.8), "detail": Color(0.8, 0.15, 0.15),
		"keep_distance": 6.0, "pesado": true, "tiro": "prato"},
	"guardiao_despensa": {"nome": "Guardião da Despensa", "hp": 45.0, "speed": 2.5, "damage": 2.0, "defesa": 0.18, "range": 2.0, "windup": 0.68,
		"cooldown": 2.0, "radius": 0.7, "scale": 1.3, "color": Color(0.55, 0.35, 0.25), "detail": Color(0.95, 0.65, 0.2),
		"pesado": true, "escudo_frontal": 0.25, "guarda": 20.0, "slam_radius": 2.0, "posto": 11.0},
	"padeiro": {"nome": "Arremessador de Pães", "hp": 22.0, "speed": 3.2, "damage": 2.0, "defesa": 0.05, "range": 10.0, "windup": 0.42,
		"cooldown": 2.3, "radius": 0.4, "scale": 1.0, "color": Color(0.9, 0.75, 0.5), "detail": Color(0.4, 0.25, 0.2),
		"keep_distance": 5.5, "golpe_nome": "arremesso"},
	"mimico": {"nome": "Mímico de Banquete", "hp": 35.0, "speed": 2.85, "damage": 3.0, "defesa": 0.10, "range": 1.6, "windup": 0.42,
		"cooldown": 1.4, "radius": 0.65, "scale": 0.9, "color": Color(0.6, 0.35, 0.15), "detail": Color(0.95, 0.75, 0.3),
		"disfarce": true, "golpe_nome": "mordida"},
	# Guardião do Ato 1 (mini-chefe): escudo frontal temporário, Pancada de Panela, Chuva do Banquete, Reforço da Cozinha
	# e Fúria do Celeiro (abaixo de 35%: ataca mais rápido, mas fica mais tempo exposto depois da pancada).
	"dono_despensa": {"nome": "O Mestre da Despensa", "hp": 300.0, "speed": 2.5, "damage": 4.0, "defesa": 0.18, "range": 3.1, "windup": 0.8,
		"cooldown": 1.9, "radius": 1.35, "scale": 2.0, "color": Color(0.85, 0.2, 0.15), "detail": Color(0.95, 0.85, 0.7),
		"chefe": true, "escudo_frontal": 0.15, "escudo_temporario": true, "modelo": "mestre_despensa", "mestre": true,
		"escala_modelo": 1.45, # ~4,3 m: bem maior que todo mob do Ato 1 (o maior, o Cozinheiro, tem 2,6 m); o chefe do Coliseu (Ato 3) será maior
		"furia_em": 0.35, "furia_texto": "FÚRIA DO CELEIRO! O Mestre ataca mais rápido... mas se expõe depois da pancada."},
	# ----- Ilha da Fome · Ato 2: A Floresta da Competição — fichas do guia (vida, dano, defesa %, velocidade 1-10 → 1,4 + 0,36 × vel) -----
	# Modelos em blocos: ferramentas/gerar_mobs_ilha.gd (cada um com silhueta e cor própria).
	"corredor": {"nome": "Corredor Selvagem", "hp": 30.0, "speed": 4.64, "damage": 2.0, "defesa": 0.06, "range": 1.4, "windup": 0.28,
		"cooldown": 0.85, "radius": 0.4, "scale": 1.0, "color": Color(0.82, 0.2, 0.16), "detail": Color(0.97, 0.95, 0.9)},
	"armadilhador": {"nome": "Armadilhador", "hp": 35.0, "speed": 3.2, "damage": 2.0, "defesa": 0.08, "range": 9.0, "windup": 0.42,
		"cooldown": 1.9, "radius": 0.45, "scale": 1.0, "color": Color(0.28, 0.48, 0.2), "detail": Color(1.0, 0.55, 0.1),
		"keep_distance": 5.0, "tiro": "flecha"},
	"desafiador": {"nome": "Desafiador", "hp": 40.0, "speed": 3.56, "damage": 2.0, "defesa": 0.12, "range": 1.8, "windup": 0.42,
		"cooldown": 1.1, "radius": 0.45, "scale": 1.1, "color": Color(0.66, 0.1, 0.14), "detail": Color(0.92, 0.72, 0.22)},
	"gladiador": {"nome": "Gladiador Faminto", "hp": 55.0, "speed": 2.84, "damage": 3.0, "defesa": 0.16, "range": 2.4, "windup": 0.68,
		"cooldown": 2.1, "radius": 0.7, "scale": 1.3, "color": Color(0.48, 0.55, 0.38), "detail": Color(0.5, 0.36, 0.28),
		"pesado": true, "arco": 2.9, "fome": true, "golpe_nome": "golpe"},
	"apoiador": {"nome": "Apoiador da Competição", "hp": 30.0, "speed": 3.2, "damage": 1.0, "defesa": 0.07, "range": 10.0, "windup": 0.5,
		"cooldown": 2.0, "radius": 0.4, "scale": 1.0, "color": Color(0.58, 0.34, 0.74), "detail": Color(0.82, 0.45, 1.0),
		"keep_distance": 6.5, "tiro": "sombra"},
	"atirador": {"nome": "Atirador de Precisão", "hp": 30.0, "speed": 3.56, "damage": 3.0, "defesa": 0.05, "range": 14.0, "windup": 0.7,
		"cooldown": 2.4, "radius": 0.4, "scale": 1.05, "color": Color(0.16, 0.3, 0.2), "detail": Color(0.6, 1.0, 0.2),
		"keep_distance": 7.0},
	# elite (não é chefe): Combate Supremo e investida, como o chefe antigo, mas com a ficha do guia
	"campeao_arena": {"nome": "Campeão da Arena", "hp": 80.0, "speed": 3.56, "damage": 3.0, "defesa": 0.20, "range": 2.4, "windup": 0.6,
		"cooldown": 1.6, "radius": 0.8, "scale": 1.6, "color": Color(0.72, 0.5, 0.26), "detail": Color(0.58, 0.08, 0.1),
		"pesado": true, "elite": true, "arco": 3.0},
	# ----- Ato 3: O Coliseu do Banquete (fichas do guia; vel = 1,4 + 0,36 × vel do guia)
	"sentinela": {"nome": "Sentinela do Coliseu", "hp": 50.0, "speed": 3.56, "damage": 3.0, "defesa": 0.14, "range": 2.0, "windup": 0.5,
		"cooldown": 1.5, "radius": 0.5, "scale": 1.15, "color": Color(0.55, 0.12, 0.12), "detail": Color(0.85, 0.7, 0.3)},
	"escudeiro": {"nome": "Escudeiro do Banquete", "hp": 65.0, "speed": 2.48, "damage": 3.0, "defesa": 0.22, "range": 1.8, "windup": 0.6,
		"cooldown": 1.8, "radius": 0.7, "scale": 1.3, "color": Color(0.45, 0.42, 0.4), "detail": Color(0.8, 0.6, 0.2),
		"pesado": true, "escudo_frontal": 0.2, "escudo_temporario": true},
	"arremessador": {"nome": "Arremessador de Brasa", "hp": 40.0, "speed": 3.2, "damage": 3.0, "defesa": 0.10, "range": 10.0, "windup": 0.7,
		"cooldown": 2.6, "radius": 0.5, "scale": 1.1, "color": Color(0.35, 0.22, 0.18), "detail": Color(1.0, 0.45, 0.1),
		"keep_distance": 6.0, "golpe_nome": "panela"},
	"garcom": {"nome": "Garçom do Banquete", "hp": 35.0, "speed": 4.28, "damage": 1.0, "defesa": 0.08, "range": 1.5, "windup": 0.4,
		"cooldown": 1.2, "radius": 0.42, "scale": 1.0, "color": Color(0.92, 0.92, 0.9), "detail": Color(0.1, 0.1, 0.12),
		"keep_distance": 3.5},
	"carrasco": {"nome": "Carrasco da Cozinha", "hp": 75.0, "speed": 2.48, "damage": 4.0, "defesa": 0.18, "range": 2.6, "windup": 1.1,
		"cooldown": 2.4, "radius": 0.8, "scale": 1.45, "color": Color(0.3, 0.26, 0.24), "detail": Color(0.75, 0.1, 0.1),
		"pesado": true, "arco": 3.0, "golpe_nome": "corte"},
	"vigia": {"nome": "Vigia das Arquibancadas", "hp": 40.0, "speed": 3.2, "damage": 3.0, "defesa": 0.08, "range": 13.0, "windup": 0.6,
		"cooldown": 2.6, "radius": 0.45, "scale": 1.05, "color": Color(0.25, 0.25, 0.35), "detail": Color(1.0, 0.25, 0.2),
		"keep_distance": 7.0, "golpe_nome": "disparo"},
	"campeao_coliseu": {"nome": "Campeão do Coliseu", "hp": 110.0, "speed": 3.56, "damage": 4.0, "defesa": 0.23, "range": 2.6, "windup": 0.6,
		"cooldown": 1.7, "radius": 0.85, "scale": 1.7, "color": Color(0.6, 0.12, 0.1), "detail": Color(0.95, 0.8, 0.3),
		"pesado": true, "elite": true, "arco": 3.0, "escudo_frontal": 0.25, "escudo_temporario": true},
	# Boss final: o Clone do Devorador. Uma barra só (600), três fases; nas transições a vida trava no limite e ele não bate.
	"clone_devorador": {"nome": "O Clone do Devorador", "hp": 600.0, "speed": 3.2, "damage": 8.0, "defesa": 0.22, "range": 4.2, "windup": 0.9,
		"cooldown": 2.2, "radius": 2.4, "scale": 2.6, "color": Color(0.3, 0.12, 0.35), "detail": Color(0.95, 0.75, 0.2),
		"chefe": true, "clone": true, "escala_modelo": 2.2, "arco": 4.6, "furia_em": -1.0, "furia_texto": ""},
	# Guardião do Ato 2: Sequência do Campeão, Armadilha da Arena, Golpe do Gladiador, Grito de Incentivo,
	# Desafio do Mestre e Competição Final (abaixo de 30%: tudo em intervalos menores, mantendo os avisos).
	"mestre_competicoes": {"nome": "O Mestre das Competições", "hp": 450.0, "speed": 3.2, "damage": 6.0, "defesa": 0.20, "range": 3.4, "windup": 0.7,
		"cooldown": 1.8, "radius": 1.4, "scale": 2.2, "color": Color(0.26, 0.12, 0.36), "detail": Color(0.95, 0.75, 0.25),
		"chefe": true, "competicoes": true, "escala_modelo": 1.65, # ~4,85 m: maior que o Mestre da Despensa (4,3 m); o chefe do Coliseu será maior
		"furia_em": 0.30, "furia_texto": "COMPETIÇÃO FINAL! O Mestre usa tudo mais rápido... os avisos continuam!"},
	"campeao": {"nome": "O Campeão da Arena", "hp": 900.0, "speed": 2.8, "damage": 9.0, "range": 2.8, "windup": 0.68,
		"cooldown": 1.8, "radius": 1.1, "scale": 2.2, "color": Color(0.75, 0.2, 0.2), "detail": Color(1.0, 0.8, 0.2),
		"chefe": true, "arco": 3.6, "escala_modelo": 1.45,
		"furia_texto": "O Campeão da Arena ficou FURIOSO! O Combate Supremo vem em dobro.",
		"invoca": [[0.7, ["corredor", "corredor", "apoiador"]], [0.4, ["desafiador", "atirador", "corredor"]], [0.2, ["gladiador", "apoiador", "corredor"]]]},
	# ---------- Ilha 2 · A Ilha do Rascunho · Ato 1: A Vila Desbotada (cada um com uma mecânica própria) ----------
	# Rascunho: morador apagado, em bando grande. Rolar através dele apaga ele na hora; morto na pancada perto de
	# outro Rascunho, volta redesenhado (role no contorno pra apagar de vez).
	"rascunho": {"nome": "Rascunho", "hp": 18.0, "speed": 3.9, "damage": 2.0, "defesa": 0.0, "range": 1.3, "windup": 0.35,
		"cooldown": 1.1, "radius": 0.4, "scale": 0.95, "color": Color(0.78, 0.78, 0.8), "detail": Color(0.25, 0.25, 0.28), "apagavel": true},
	# Borracha Rolante: rola em linha reta (e quica uma vez); quem é atropelado perde o escudo e os buffs.
	# Apaga os Rascunhos que estiverem no caminho.
	"borracha": {"nome": "Borracha Rolante", "hp": 46.0, "speed": 2.6, "damage": 3.0, "defesa": 0.10, "range": 1.5, "windup": 0.5,
		"cooldown": 1.6, "radius": 0.62, "scale": 1.0, "color": Color(0.95, 0.55, 0.6), "detail": Color(0.3, 0.45, 0.85), "pesado": true},
	# Pincel Seco: golpe em arco e um rastro de tinta cinza (herói fica lento; monstro da ilha fica 30% mais rápido).
	"pincel_seco": {"nome": "Pincel Seco", "hp": 36.0, "speed": 3.0, "damage": 3.0, "defesa": 0.06, "range": 1.8, "windup": 0.45,
		"cooldown": 1.3, "radius": 0.5, "scale": 1.15, "color": Color(0.55, 0.4, 0.28), "detail": Color(0.5, 0.5, 0.52), "arco": 2.0, "rastro_tinta": true},
	# Moldura Vazia: pendurada fingindo ser um quadro; descoberta, derruba o quadro em quem chegou (aviso curto) e prende.
	"moldura": {"nome": "Moldura Vazia", "hp": 42.0, "speed": 3.0, "damage": 3.0, "defesa": 0.12, "range": 1.6, "windup": 0.45,
		"cooldown": 1.4, "radius": 0.6, "scale": 1.0, "color": Color(0.85, 0.68, 0.3), "detail": Color(0.95, 0.95, 0.92), "disfarce": true, "moldura": true},
	# Respingo: pula em cima do herói e deixa uma poça de tinta que machuca (e estoura numa poça menor ao morrer).
	"respingo": {"nome": "Respingo", "hp": 26.0, "speed": 3.4, "damage": 3.0, "defesa": 0.0, "range": 1.4, "windup": 0.4,
		"cooldown": 1.5, "radius": 0.45, "scale": 0.9, "color": Color(0.35, 0.6, 0.95), "detail": Color(0.95, 0.35, 0.6)},
	# Cópia Torta: guarda metade do golpe que levou e devolve com aviso rosa; imita o especial do vizinho
	# (Borracha, Apontador, Respingo, Moldura), mais fraco.
	"copia_torta": {"nome": "Cópia Torta", "hp": 38.0, "speed": 3.3, "damage": 2.0, "defesa": 0.08, "range": 1.5, "windup": 0.45,
		"cooldown": 1.3, "radius": 0.5, "scale": 1.05, "color": Color(0.9, 0.3, 0.75), "detail": Color(0.2, 0.85, 0.8)},
	# Apontador: gira e perfura em linha longa (com aviso), furando até os monstros no caminho; depois fica tonto.
	"apontador": {"nome": "Apontador", "hp": 38.0, "speed": 3.0, "damage": 3.0, "defesa": 0.10, "range": 1.5, "windup": 0.5,
		"cooldown": 1.5, "radius": 0.5, "scale": 1.0, "color": Color(0.35, 0.38, 0.45), "detail": Color(0.9, 0.75, 0.3)},
	# Guardião do Ato 1: O Curador. Pinceladas, Emoldurar, Exposição (chama obras; com obra viva ele fica envernizado
	# e leva metade do dano; no máximo 8 obras na luta toda). Abaixo de 60%: Galeria (3 quadros, 2 pinceladas, Restauração interrompível).
	# Abaixo de 35%: Leilão Final — tudo volta mais rápido e o Martelo do Leilão (círculo grande com aviso longo).
	"curador": {"nome": "O Curador", "hp": 340.0, "speed": 2.6, "damage": 4.0, "defesa": 0.20, "range": 3.2, "windup": 0.8,
		"cooldown": 1.9, "radius": 1.4, "scale": 2.1, "color": Color(0.35, 0.3, 0.42), "detail": Color(0.95, 0.78, 0.3),
		"chefe": true, "curador": true, "arco": 3.4, "furia_em": 0.35,
		"furia_texto": "LEILÃO FINAL! O Curador usa tudo mais rápido... os avisos continuam!"},
}

# ----- Ataques especiais -----
const BOTE_SPEED := 10.0 # zumbi pula no jogador
const BOTE_TIME := 0.3
const BOTE_RANGE := Vector2(2.4, 4.5) # distância mínima/máxima pra tentar o bote
const ARCHER_TRIPLE_EVERY := 3 # a cada 3 flechas, uma é tripla
const BOSS_CHARGE_SPEED := 13.0
const BOSS_CHARGE_TIME := 0.85
const BOSS_CHARGE_DAMAGE := 6.0
const BOSS_CHARGE_STUN := 1.0 # fica tonto depois da investida (hora de bater!)
const BOSS_VOLLEY_DAMAGE := 3.0
const BOSS_VOLLEY_COUNT := 10
const BOSS_SHOCK_RADIUS := 6.5 # onda de choque da fúria, depois do pisão
const BOSS_SHOCK_DELAY := 0.6
const BOSS_FURY_AT := 0.5 # fúria com metade da vida
# Aranha
const ARANHA_BOTE_SPEED := 11.0
const ARANHA_BOTE_TIME := 0.28
# Matriarca
const SALTO_TIME := 0.55
const SALTO_RADIUS := 3.0
const SALTO_DAMAGE := 7.0
const TEIA_DAMAGE := 2.0
# Coroado
const FOGO_RADIUS := 2.2
const FOGO_DELAY := 1.1
const FOGO_DAMAGE := 6.0
const ESPIRAL_COUNT := 12
# Gigante do Gelo
const ESTACA_LENGTH := 13.0
const ESTACA_WIDTH := 1.6
const ESTACA_DAMAGE := 7.0
const NEVASCA_RADIUS := 9.0
const NEVASCA_DAMAGE := 4.0
const GELO_DAMAGE := 6.0
# Sombra Ancestral
const RAIO_LENGTH := 14.0
const RAIO_TIME := 4.0
const RAIO_DAMAGE := 4.0
const RAIO_WIDTH := 0.22 # meia-largura do raio em radianos (~13°)
const PUXAO_FORCE := 11.0
const CURA_RANGE := 9.0
# Monstros novos
const SURGE_TIME := 0.8 # sair da terra
const DESENTERRA_RANGE := 4.5 # o Rastejante pula da terra quando alguém chega perto
const FRENESI_AT := 0.5
const GRITO_DAMAGE := 3.0
const GRITO_SLOW := 2.5
const OLHO_WIDTH := 0.9
const PUS_TIME := 4.0
const PUS_RAIO := 2.0
const BLOQUEIO_TEXTO := "BLOQUEOU"
# Coveiro
const COVA_RAIO := 1.6
const COVA_DELAY := 1.2
const COVA_DAMAGE := 7.0
const LANTERNA_RAIO := 2.4
const ESCURIDAO_TIME := 8.0
const ESCURIDAO_EVERY := 24.0
# Ilha da Fome
const COMIDA_ALCANCE := 9.0 # Catador e Faminto enxergam comida no chão até aqui
const PEGAR_COMIDA := 1.4
const FOME_TEMPO := 8.0 # força do Faminto depois de comer
const ROUBO_FUGA := 4.0 # o Ladrão foge por esse tempo depois de roubar
const PRATO_RAIO := 1.5
const PRATO_DANO := 5.0
const PAO_RAIO := 1.8
const GUARDA_QUEBRADA := 6.0
const ARMADILHA_MAX := 3
const ARMADILHA_TEMPO := 30.0
const ARMADILHA_RAIO := 0.9
const DUELO_TEMPO := 10.0
const INCENTIVO_RAIO := 7.0
const INCENTIVO_TEMPO := 6.0
const SUPREMO_RAIO := 3.8
const CANSADO_TEMPO := 1.6 # pausa depois do Combate Supremo: hora de bater
# Mestre da Despensa (guardião do Ato 1)
const PANCADA_RAIO := 2.6
const PANCADA_DANO := 5.0
const PANCADA_EXPOSTO := 1.1 # parado depois da pancada (na Fúria do Celeiro fica mais)
const ESCUDO_TEMPO := 2.6
const BANQUETE_PRATOS := 3 # por personagem, por sequência (no máximo 3 de dano cada)
# Ato 3
const ESTOCADA_DANO := 4.0
const MURALHA_TEMPO := 3.0
const CORTE_DANO := 5.0
const DISPARO_DANO := 4.0
const GARCOM_CURA := 0.10
const CAMPEAO_COLISEU_INVESTIDA := 6.0
# Clone do Devorador (fases: 1 até 65%, 2 até 30%, 3 até o fim)
const CLONE_FASES := [0.65, 0.30]
const CLONE_TRANSICAO := 3.0
var fase := 1
var _trans_t := 0.0
var _cd := {} # recarga de cada habilidade do clone
var _ult_usada := false
var _fase_t := 0.0
var _marca_t := 0.0 # Desafio do Campeão / Marca do Rival
var _marca_alvo: Node3D
var _marca_golpe := false
var _vortex: Array = [] # [pos, tempo, raio, dano_por_s, tick, dano_feito{}]
var _roubos := 0
var _finta_dir := Vector3.ZERO
var _ondas: Array = [] # ultimate final: [tempo, raio_min, raio_max, dano, centro]
# Mestre das Competições
const SEQ_DANO := 2.0 # Sequência do Campeão: três golpes de 2 (até 6)
const ARENA_DANO := 3.0 # Armadilha da Arena: 3 por ativação, chão marcado
const ARENA_RAIO := 1.7
const GLADIADOR_DANO := 6.0 # Golpe do Gladiador: lento e sinalizado
const GLADIADOR_RAIO := 3.6
const DESAFIO_MESTRE := 4.0 # s atacando mais rápido; depois pausa
const DESAFIO_PAUSA := 1.6
const GRITO_TIPOS := ["corredor", "desafiador", "apoiador", "atirador", "corredor", "gladiador"]
const GRITO_TOTAL := 8
var _armadilha_cd := 3.0
var _golpe_cd := 2.0
var _desafio_cd := 10.0
var _rush_t := 0.0
const REFORCO_VIVOS := 2 # no máximo 2 monstros comuns chamados vivos ao mesmo tempo
const REFORCO_TOTAL := 6
const REFORCO_TIPOS := ["faminto", "catador", "cozinheiro", "padeiro", "faminto", "ladrao"]
## aura: 1 = incentivado (violeta), 2 = comeu (laranja), 3 = duelo (dourado)
const AURA_CORES := [Color(0, 0, 0), Color(0.75, 0.35, 1.0), Color(1.0, 0.55, 0.15), Color(1.0, 0.85, 0.25)]

const ModelSlot := preload("res://scripts/model_slot.gd")

const AGGRO_RANGE := 13.0
const LEASH_RANGE := 24.0

enum State { IDLE, CHASE, WINDUP }

var world: Node3D
var kind := "zumbi"
var stats: Dictionary
var radius := 0.45

# ----- Sincronizado (anfitrião escreve) -----
var hp := 10.0
var max_hp := 10.0
var state := State.IDLE
var aggro := false
var attack_name := "" # ataque sendo preparado/feito (pras animações e efeitos)
var charging := false # investida/bote em andamento
var enraged := false # fúria do chefe
var lifted := false # erguido no ar (Arrasta Pra Cima do Mister)
var buried := false # Rastejante enterrado esperando
var disguised := false # Mímico fingindo ser baú
var aura := 0 # brilho de estado (AURA_CORES)

# ----- Só no anfitrião -----
var _target: Node3D
var _attack_cd := 0.0
var _windup := 0.0
var _knock := Vector3.ZERO
var _bleed_hits := 0
var bleeding := false # (sincronizado) Mil Cortes de Papel procura quem sangra
var _pin_t := 0.0 # Prego de Breu: não anda e gira devagar
var _blind_t := 0.0 # Ctrl + Z: cego, só acha quem estiver coladinho
var _cupom_t := 0.0 # Cupom de Desconto: quem derrubar recupera recarga
var _last_attacker := 0
var _bleed_timer := 0.0
var _summons_done := 0
var _dead := false
var _dash_dir := Vector3.ZERO
var _dash_speed := 0.0
var _dash_time := 0.0
var _dash_damage := 0.0
var _dash_hit := {}
var _stun := 0.0
## Barrigada: empurrão que desliza o monstro; se bater na parede, fica tonto e leva dano extra.
const SHOVE_SPEED := 14.0
var _shove_dir := Vector3.ZERO
var _shove_left := 0.0
var _shove_extra := 0.0
var _shove_stun := 0.0
var _shots := 0
var _shock_time := 0.0
var _volley_wave := 0.0
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO
var _leap_time := 0.0
var _leaps_left := 0
var _fires: Array = [] # [posição, tempo até explodir]
var _spiral_waves := 0
var _spiral_timer := 0.0
var _spiral_offset := 0.0
var _children: Array = [] # crias do ninho
var _spike_dirs: Array = [] # estacas do Gigante (direções)
var _beam_time := 0.0 # raio giratório da Sombra
var _beam_angle := 0.0
var _beam_speed := 0.0
var _beam_count := 1
var _beam_hit := {} # peer → tempo até poder levar de novo
var _heal_target: Node3D
var _chained := false
var _slow := 0.0 # lento (Shake Amargo, Open Bar)
var _poison_hits := 0
var _poison_timer := 0.0
var _lift_time := 0.0
var _rise := 0.0 # saindo da terra (não age)
var _graves: Array = [] # covas do Coveiro: [posição, tempo]
var _dark_timer := 0.0
var _phase := randf() * TAU
var _exploded := false
var _rise_vis := 0.0 # (visual, em todos)
var _was_buried := false
var _mound: Node3D
var _growled := false
var _corpsed := false
var _flash := 0.0
const FLASH_TIME := 0.12 # piscar branco ao apanhar
const SQUASH_TIME := 0.18 # "esmagar e esticar" ao apanhar
const HITSTOP := 0.07 # micro-pausa da animação no impacto
var _squash := 0.0
var _base_scale := Vector3.ONE
var _overlay: StandardMaterial3D # brilho por cima do modelo do Codex (golpe, fúria, aura)
# Ilha da Fome (só no anfitrião)
var _marks: Array = [] # [posição, tempo, raio, dano, efeito, cor, lento]
var _food: Node3D # comida que o Catador/Faminto está indo pegar
var _sack := "" # comida roubada (cai de volta quando morre)
var _flee := 0.0
var _fed := 0.0
var _guard := 0.0
var _home := Vector3.INF # Guardião da Despensa protege o posto
var _escudo_cd := 4.0
var _chuva_cd := 3.0
var _reforco_cd := 8.0
var _reforcos := 0
var _helpers: Array = []
var _rain_hits := {} # Chuva do Banquete: pratos que já acertaram cada personagem nesta sequência
var _guard_broken := 0.0
var _buffed := 0.0
# Expansão de habilidades (marcas dos jogadores)
var _vuln_t := 0.0 # vulnerável: leva +30% de dano
var _weak_t := 0.0 # fraco: bate 35% mais fraco
var _honor_t := 0.0 # Saudação Respeitosa: bate 50% mais fraco
var _taunt_target: Node3D # provocado por um jogador (Cheiro de Churrasco, Saudação Respeitosa)
var _taunt_t := 0.0
var _legend_t := 0.0 # Legenda de Fraqueza: o próximo efeito dura o dobro
var _rec_t := 0.0 # Revisão Final: guarda o dano pra repetir no fim
var _rec := 0.0
var _link: Node = null # Vínculo Umbral: divide o dano com outro monstro
var _link_t := 0.0
var _sharing := false
var _combo := 0
var _traps: Array = [] # [posição, tempo]
var _duel_target: Node3D
var _duel_time := 0.0
var _duel_hp := 0.0
var _duel_mark := 0.0
var _bait_done := false
var _supremos := 0

# ----- Visual -----
var visual: Node3D
var _placeholder: Node3D
var _slot: Node3D
var _last_state := State.IDLE
var _last_pos := Vector3.ZERO
var _mat: StandardMaterial3D
var _bar: Label3D
var _last_hp := -1.0
var _was_charging := false
var _fury_light: OmniLight3D

func setup(w: Node3D, data: Dictionary) -> void:
	world = w
	kind = data["tipo"]
	stats = TYPES[kind]
	radius = stats["radius"]
	position = data["p"]
	max_hp = stats["hp"] * float(data.get("hp_scale", 1.0))
	dano_mult = float(data.get("dano", 1.0))
	dificuldade = int(data.get("dif", 0))
	hp = max_hp
	buried = stats.get("enterrado", false) and not data.get("surge", false)
	disguised = stats.get("disfarce", false) and not data.get("surge", false)
	_guard = stats.get("guarda", 0.0)
	if data.get("surge", false):
		_rise = SURGE_TIME
		_rise_vis = SURGE_TIME
		aggro = true
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 4 | 8 # 8: água onde os heróis nadam
	_build_body()
	_build_sync()

func _build_body() -> void:
	var s: float = stats["scale"]
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = max(1.6 * s, radius * 2.0)
	shape.shape = capsule
	shape.position = Vector3(0, capsule.height / 2.0, 0)
	add_child(shape)

	visual = Node3D.new()
	visual.scale = Vector3.ONE * s
	_base_scale = visual.scale
	add_child(visual)
	_placeholder = Node3D.new()
	_placeholder.name = "Provisorio"
	visual.add_child(_placeholder)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = stats["color"]
	var detail := StandardMaterial3D.new()
	detail.albedo_color = stats["detail"]
	if stats.get("translucido", false):
		for m in [_mat, detail]:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.55

	if kind in ["aranha", "matriarca"]:
		_build_spider(detail)
	elif kind in ["ninho", "cova"]:
		_build_nest(detail)
	elif kind == "morcego":
		_build_bat(detail)
	elif kind == "olho":
		_build_eye(detail)
	elif kind == "inchado":
		_build_bloated(detail)
	else:
		_build_humanoid(detail)
		_build_extras(detail)
	if stats.get("enterrado", false):
		# monte de terra que denuncia o Rastejante enterrado
		_mound = Node3D.new()
		var dirt := StandardMaterial3D.new()
		dirt.albedo_color = Color(0.22, 0.16, 0.1)
		_box(_mound, Vector3(1.1, 0.25, 0.8), dirt, Vector3(0, 0.1, 0)).rotation.y = 0.4
		_box(_mound, Vector3(0.6, 0.18, 0.5), dirt, Vector3(0.2, 0.25, 0.1)).rotation.y = -0.3
		var finger := StandardMaterial3D.new()
		finger.albedo_color = stats["color"]
		for k in 3:
			_box(_mound, Vector3(0.05, 0.22, 0.05), finger, Vector3(-0.25 + k * 0.08, 0.32, -0.15)).rotation.z = 0.3 - k * 0.2
		add_child(_mound)

	# Arte do Codex: res://assets/monstros/<tipo>/<tipo>.glb (escala do modelo = tamanho real em metros)
	_slot = ModelSlot.new()
	_slot.name = "Modelo"
	add_child(_slot)
	# chefe com modelo emprestado: se um dia existir assets/monstros/<tipo>/<tipo>.glb próprio, ele ganha
	var model_id: String = stats.get("modelo", kind)
	var own := model_id != kind and ModelSlot.find_path("monstros", kind) != ""
	if _slot.load_for("monstros", kind if own else model_id):
		_placeholder.visible = false
		if not own:
			_slot.model.scale *= float(stats.get("escala_modelo", 1.0))
		if stats.get("clone", false):
			for nome in CLONE_ESCONDIDOS: # começa disfarçado de Devorador: nada da cópia aparece
				var n := _slot.model.find_child(nome, true, false) as Node3D
				if n:
					n.visible = false
		_overlay = StandardMaterial3D.new()
		_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_overlay.albedo_color = Color(0, 0, 0, 0)
		for mesh in _slot.find_children("*", "GeometryInstance3D", true, false):
			mesh.material_overlay = _overlay

	_bar = Label3D.new()
	_bar.font_size = 36
	_bar.outline_size = 8
	_bar.modulate = Color(1, 0.3, 0.3)
	_bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bar.no_depth_test = true
	_bar.position = Vector3(0, 2.2 * s + 0.2, 0)
	_bar.visible = not is_boss()
	add_child(_bar)

func _build_humanoid(detail: StandardMaterial3D) -> void:
	var thin := kind == "arqueiro"
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(0.45 if thin else 0.65, 0.8, 0.35)
	body_mesh.material = detail
	body.mesh = body_mesh
	body.position = Vector3(0, 0.95, 0)
	_placeholder.add_child(body)
	for side in [-1, 1]:
		var leg := MeshInstance3D.new()
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.2, 0.55, 0.22)
		leg_mesh.material = _mat
		leg.mesh = leg_mesh
		leg.position = Vector3(0.14 * side, 0.28, 0)
		_placeholder.add_child(leg)
		var arm := MeshInstance3D.new()
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.16, 0.16, 0.6) if kind == "zumbi" else Vector3(0.16, 0.6, 0.16)
		arm_mesh.material = _mat
		arm.mesh = arm_mesh
		arm.position = Vector3((0.32 if not thin else 0.26) * side, 1.15 if kind == "zumbi" else 0.95, -0.3 if kind == "zumbi" else 0.0)
		_placeholder.add_child(arm)
	var head := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.45, 0.45, 0.45)
	head_mesh.material = _mat
	head.mesh = head_mesh
	head.position = Vector3(0, 1.6, 0)
	_placeholder.add_child(head)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1, 0.2, 0.15)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1, 0.1, 0.05)
	for side in [-1, 1]:
		var eye := MeshInstance3D.new()
		var eye_mesh := BoxMesh.new()
		eye_mesh.size = Vector3(0.08, 0.06, 0.04)
		eye_mesh.material = eye_mat
		eye.mesh = eye_mesh
		eye.position = Vector3(0.1 * side, 1.65, -0.23)
		_placeholder.add_child(eye)
	if is_boss():
		var crown := MeshInstance3D.new()
		var crown_mesh := CylinderMesh.new()
		crown_mesh.top_radius = 0.28
		crown_mesh.bottom_radius = 0.22
		crown_mesh.height = 0.2
		crown_mesh.material = detail
		crown.mesh = crown_mesh
		crown.position = Vector3(0, 1.93, 0)
		_placeholder.add_child(crown)
	if kind == "arqueiro":
		var bow := MeshInstance3D.new()
		var bow_mesh := BoxMesh.new()
		bow_mesh.size = Vector3(0.05, 0.8, 0.05)
		bow_mesh.material = detail
		bow.mesh = bow_mesh
		bow.position = Vector3(0.35, 1.0, -0.25)
		_placeholder.add_child(bow)

static func _box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	m.material = mat
	mi.mesh = m
	mi.position = pos
	parent.add_child(mi)
	return mi

func _eye_mat() -> StandardMaterial3D:
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(1, 0.2, 0.15)
	eye.emission_enabled = true
	eye.emission = Color(1, 0.1, 0.05)
	return eye

func _build_spider(detail: StandardMaterial3D) -> void:
	_box(_placeholder, Vector3(0.7, 0.4, 0.9), _mat, Vector3(0, 0.55, 0.25)) # abdômen
	_box(_placeholder, Vector3(0.45, 0.3, 0.45), _mat, Vector3(0, 0.5, -0.35)) # cabeça
	_box(_placeholder, Vector3(0.3, 0.05, 0.3), detail, Vector3(0, 0.76, 0.3)) # marca nas costas
	var eye := _eye_mat()
	for side in [-1, 1]:
		_box(_placeholder, Vector3(0.07, 0.06, 0.04), eye, Vector3(0.1 * side, 0.58, -0.58))
		for k in 4:
			var leg := _box(_placeholder, Vector3(0.7, 0.07, 0.07), _mat, Vector3(0.45 * side, 0.4, -0.3 + k * 0.2))
			leg.rotation.z = -0.5 * side
			leg.rotation.y = (k - 1.5) * 0.25 * side
	if is_boss():
		for k in 3:
			var spike := _box(_placeholder, Vector3(0.08, 0.3, 0.08), detail, Vector3((k - 1) * 0.2, 0.85, 0.05))
			spike.rotation.x = 0.3

## Asas e corpinho do morcego.
func _build_bat(detail: StandardMaterial3D) -> void:
	_box(_placeholder, Vector3(0.35, 0.35, 0.45), _mat, Vector3(0, 1.0, 0))
	var eye := _eye_mat()
	for side in [-1, 1]:
		var wing := _box(_placeholder, Vector3(0.8, 0.04, 0.45), detail if side == 1 else _mat, Vector3(0.55 * side, 1.05, 0.05))
		wing.name = "Asa%d" % side
		_box(_placeholder, Vector3(0.06, 0.06, 0.04), eye, Vector3(0.08 * side, 1.08, -0.23))
		_box(_placeholder, Vector3(0.06, 0.16, 0.06), _mat, Vector3(0.1 * side, 1.25, 0.0)) # orelhas

## Olho gigante flutuando, com raízes.
func _build_eye(detail: StandardMaterial3D) -> void:
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.55
	s.height = 1.1
	s.material = _mat
	ball.mesh = s
	ball.position.y = 1.2
	_placeholder.add_child(ball)
	var iris := MeshInstance3D.new()
	var i := SphereMesh.new()
	i.radius = 0.25
	i.height = 0.5
	var glow := _eye_mat()
	i.material = glow
	iris.mesh = i
	iris.position = Vector3(0, 1.2, -0.42)
	iris.scale.z = 0.4
	_placeholder.add_child(iris)
	for k in 5:
		var root := _box(_placeholder, Vector3(0.06, 0.7, 0.06), detail, Vector3(0, 0.6, 0))
		root.position += Vector3(cos(k * TAU / 5.0), 0, sin(k * TAU / 5.0)) * 0.25
		root.rotation = Vector3(sin(k * 1.7) * 0.5, 0, cos(k * 1.3) * 0.5)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.2, 0.15)
	light.omni_range = 3.0
	light.light_energy = 0.9
	light.position = Vector3(0, 1.2, -0.8)
	_placeholder.add_child(light)

## Inchado: barrigão verde cheio de bolhas.
func _build_bloated(detail: StandardMaterial3D) -> void:
	var belly := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.6
	s.height = 1.2
	s.material = _mat
	belly.mesh = s
	belly.position.y = 0.85
	belly.name = "Barriga"
	_placeholder.add_child(belly)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = stats["detail"]
	glow.emission_enabled = true
	glow.emission = stats["detail"]
	for k in 6:
		var bub := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = 0.1 + (k % 3) * 0.04
		b.height = b.radius * 2.0
		b.material = glow
		bub.mesh = b
		bub.position = Vector3(cos(k * 1.1) * 0.52, 0.7 + sin(k * 2.3) * 0.35, sin(k * 1.1) * 0.52)
		_placeholder.add_child(bub)
	_box(_placeholder, Vector3(0.35, 0.3, 0.35), _mat, Vector3(0, 1.55, -0.05))
	for side in [-1, 1]:
		_box(_placeholder, Vector3(0.22, 0.4, 0.22), detail, Vector3(0.25 * side, 0.2, 0))
		_box(_placeholder, Vector3(0.07, 0.05, 0.04), _eye_mat(), Vector3(0.08 * side, 1.6, -0.23))

## Detalhes por cima do humanoide provisório.
func _build_extras(detail: StandardMaterial3D) -> void:
	match kind:
		"rastejante":
			_placeholder.rotation.x = -0.9 # anda de quatro, quase deitado
			_placeholder.position = Vector3(0, -0.15, 0.25)
		"carnical":
			_placeholder.rotation.x = -0.35 # corcunda
			for side in [-1, 1]:
				_box(_placeholder, Vector3(0.04, 0.04, 0.25), detail, Vector3(0.32 * side, 0.7, -0.4)) # garras
		"lamentadora":
			var robe := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.22
			c.bottom_radius = 0.5
			c.height = 1.2
			c.material = _mat
			robe.mesh = c
			robe.position.y = 0.6
			_placeholder.add_child(robe)
			_box(_placeholder, Vector3(0.5, 0.6, 0.1), detail, Vector3(0, 1.55, 0.18)) # cabelo
			_box(_placeholder, Vector3(0.12, 0.18, 0.04), detail, Vector3(0, 1.48, -0.24)) # boca aberta
		"armadura":
			var shield := _box(_placeholder, Vector3(0.7, 0.9, 0.1), detail, Vector3(-0.2, 0.95, -0.4))
			shield.name = "Escudo"
			_box(_placeholder, Vector3(0.5, 0.15, 0.5), _mat, Vector3(0, 1.9, 0)) # elmo
		"coveiro":
			_box(_placeholder, Vector3(0.08, 1.6, 0.08), detail, Vector3(0.45, 0.9, -0.3)).rotation.x = 0.3 # cabo da pá
			_box(_placeholder, Vector3(0.35, 0.45, 0.05), _mat, Vector3(0.45, 0.15, -0.55)).rotation.x = 0.3 # lâmina
			_box(_placeholder, Vector3(0.9, 0.08, 0.9), _mat, Vector3(0, 1.88, 0)) # chapéu
			_box(_placeholder, Vector3(0.45, 0.3, 0.45), _mat, Vector3(0, 2.03, 0))
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(1, 0.6, 0.2)
			lamp.omni_range = 5.0
			lamp.light_energy = 1.6
			lamp.position = Vector3(-0.5, 0.9, -0.2)
			_placeholder.add_child(lamp)
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(1, 0.7, 0.3)
			glass.emission_enabled = true
			glass.emission = Color(1, 0.6, 0.2)
			glass.emission_energy_multiplier = 2.0
			_box(_placeholder, Vector3(0.2, 0.28, 0.2), glass, Vector3(-0.5, 0.9, -0.2))

func _build_nest(_detail: StandardMaterial3D) -> void:
	var mound := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.9
	sphere.height = 1.1
	sphere.is_hemisphere = true
	sphere.material = _mat
	mound.mesh = sphere
	_placeholder.add_child(mound)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = stats["detail"]
	glow.emission_enabled = true
	glow.emission = stats["detail"]
	glow.emission_energy_multiplier = 1.5
	for k in 5:
		var egg := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = 0.16
		e.height = 0.36
		e.material = glow
		egg.mesh = e
		egg.position = Vector3.FORWARD.rotated(Vector3.UP, k * 1.25) * 0.5 + Vector3(0, 0.45, 0)
		_placeholder.add_child(egg)
	var light := OmniLight3D.new()
	light.light_color = stats["detail"]
	light.omni_range = 3.5
	light.light_energy = 0.8
	light.position.y = 1.0
	_placeholder.add_child(light)

func _build_sync() -> void:
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var cfg := SceneReplicationConfig.new()
	for prop in [":position", ":rotation"]:
		cfg.add_property(NodePath(prop))
		cfg.property_set_replication_mode(NodePath(prop), SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	for prop in [":hp", ":max_hp", ":state", ":aggro", ":attack_name", ":charging", ":enraged", ":lifted", ":buried", ":disguised", ":aura", ":bleeding"]:
		cfg.add_property(NodePath(prop))
		cfg.property_set_replication_mode(NodePath(prop), SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	sync.replication_config = cfg
	add_child(sync)

## Dificuldade da partida (0 Médio, 1 Difícil, 2 Pesadelo, 3 Assustador) e o multiplicador de dano dela.
## Os chefes vão ganhar mecânicas novas por dificuldade: confira `dificuldade` na hora de atacar.
var dificuldade := 0
var dano_mult := 1.0

func is_boss() -> bool:
	return stats.get("chefe", false)

func is_alive() -> bool:
	return hp > 0 and not _dead and not buried

# ---------- Laço ----------

func _physics_process(delta: float) -> void:
	if multiplayer.is_server() and not _dead:
		_think(delta)
	_update_visuals()

## Dano que o monstro causa (menor se estiver "fraco").
func _out(amount: float) -> float:
	return amount * dano_mult * (0.5 if _honor_t > 0 else (0.65 if _weak_t > 0 else 1.0))

func _tick_marks(delta: float) -> void:
	_vuln_t = max(0.0, _vuln_t - delta)
	_weak_t = max(0.0, _weak_t - delta)
	_honor_t = max(0.0, _honor_t - delta)
	_taunt_t = max(0.0, _taunt_t - delta)
	_legend_t = max(0.0, _legend_t - delta)
	_link_t = max(0.0, _link_t - delta)
	_pin_t = max(0.0, _pin_t - delta)
	_blind_t = max(0.0, _blind_t - delta)
	_cupom_t = max(0.0, _cupom_t - delta)
	bleeding = _bleed_hits > 0
	if _rec_t > 0:
		_rec_t -= delta
		if _rec_t <= 0 and _rec > 0:
			var repeat: float = min(_rec * 0.5, 12.0 if is_boss() else 25.0)
			_rec = 0.0
			Net.call_all(world, "fx_named", ["revisao_explosao", position, 1.6, Color(1, 0.5, 0.85, 0.9), 0.4])
			_apply_damage(repeat, Color(1, 0.6, 0.9))

func _think(delta: float) -> void:
	if _home == Vector3.INF:
		_home = position
	_tick_marks(delta)
	_attack_cd = max(0.0, _attack_cd - delta)
	_knock = _knock.move_toward(Vector3.ZERO, 25.0 * delta)
	if _bleed_hits > 0:
		_bleed_timer -= delta
		if _bleed_timer <= 0:
			_bleed_timer = 1.0
			_bleed_hits -= 1
			_apply_damage(1.0, Color(0.9, 0.1, 0.1))
			Net.call_all(world, "fx_named", ["sangramento", position, radius, Color(0.9, 0.1, 0.1, 0.8), 0.4])
			if _dead:
				return
	if _poison_hits > 0:
		_poison_timer -= delta
		if _poison_timer <= 0:
			_poison_timer = 0.8
			_poison_hits -= 1
			_apply_damage(1.5, Color(0.6, 0.95, 0.3))
			if _dead:
				return
	_slow = max(0.0, _slow - delta)
	if _lift_time > 0:
		_lift_time -= delta
		lifted = _lift_time > 0
	if _shove_left > 0:
		_shove_tick(delta)
		return

	if buried:
		for p in get_tree().get_nodes_in_group("players"):
			if not p.downed and p.position.distance_to(position) <= DESENTERRA_RANGE:
				buried = false
				aggro = true
				_rise = SURGE_TIME * 0.6
				Net.call_all(world, "fx_named", ["rastejante_surge", position, 1.4, Color(0.4, 0.3, 0.2, 0.9), 0.5])
				break
		return
	if _rise > 0:
		_rise -= delta
		return
	if disguised:
		_disguise_tick()
		return
	if stats.get("treino", false):
		_dummy_tick(delta)
		return
	if stats.get("estatico", false):
		_nest_tick(delta)
		return
	if _beam_time > 0:
		_beam_tick(delta)
		velocity = _knock
		move_and_slide()
		position.y = world.ground_y(position)
		return
	_pick_target()
	if is_boss():
		_boss_timers(delta)
	_graves_tick(delta)
	_island_tick(delta)
	var move := Vector3.ZERO
	var island = _island_move() if _stun <= 0 and _dash_time <= 0 and _leap_time <= 0 and state != State.WINDUP else null
	if island is Vector3:
		move = island
	elif _stun > 0:
		_stun -= delta
		state = State.IDLE
	elif _dash_time > 0:
		_dash_tick(delta)
		return
	elif _leap_time > 0:
		_leap_tick(delta)
		return
	elif state == State.WINDUP:
		_windup -= delta
		if attack_name == "escudo" and is_instance_valid(_target):
			# Escudo da Despensa: vira devagar pro alvo e avança com o escudo na frente (laterais abertas!)
			var tw := _target.position - position
			tw.y = 0
			if tw.length() > 0.1:
				rotation.y = rotate_toward(rotation.y, atan2(-tw.x, -tw.z), 1.5 * delta)
				if tw.length() > 2.5:
					move = -global_transform.basis.z * 0.45
		if _windup <= 0:
			_chained = false
			_attack()
			if not _chained:
				state = State.CHASE # (um ataque pode emendar outro, como o Puxão → Pisão)
	elif is_instance_valid(_target) and stats.has("posto") and _target.position.distance_to(_home) > float(stats["posto"]) + 4.0:
		_target = null # não larga o armazém
		state = State.CHASE
		move = _go_home()
	elif is_instance_valid(_target):
		state = State.CHASE
		var to := _target.position - position
		to.y = 0
		var dist := to.length()
		var dir := to / dist if dist > 0.01 else Vector3.ZERO
		var facing_ok := true
		if _pin_t > 0 and dir != Vector3.ZERO:
			# Prego de Breu: a sombra presa só deixa girar devagar (1 volta a cada ~6 s)
			rotation.y = rotate_toward(rotation.y, atan2(-dir.x, -dir.z), 1.0 * delta)
			var fwd := -global_transform.basis.z
			fwd.y = 0
			facing_ok = fwd.normalized().dot(dir) > 0.7
		else:
			rotation.y = atan2(-dir.x, -dir.z)
		var reach: float = stats["range"] + _target_radius()
		var sees: bool = world.has_line_of_sight(position, _target.position)
		if _pin_t > 0:
			sees = sees and facing_ok
			if dist > reach:
				dist = INF # não anda atrás de ninguém
		if _pin_t > 0 and (not facing_ok or dist == INF):
			pass # preso: só gira
		elif _attack_cd <= 0 and sees and _try_special(dist, dir):
			pass # começou a preparar um ataque especial
		elif stats.get("fixo", false):
			pass # Olho Vigia não sai do lugar
		elif stats.has("keep_distance") and dist < stats["keep_distance"]:
			move = -dir
		elif dist > reach or not sees:
			move = dir
		elif _attack_cd <= 0 and stats.has("explode"):
			_start_windup("inchar", stats["windup"])
			Net.call_all(world, "fx_named", ["inchado_inchar", position, stats["explode"], Color(0.75, 0.9, 0.2, 0.5), _windup])
		elif _attack_cd <= 0:
			var slam := stats.has("slam_radius")
			_start_windup("pisao" if slam else stats.get("golpe_nome", "golpe"), stats["windup"])
			if stats.has("arco"):
				Net.call_all(world, "fx_named", ["gladiador_golpe", position + dir * 0.8, stats["arco"], Color(1, 0.2, 0.1, 0.5), _windup])
			if slam:
				Net.call_all(world, "fx_named", ["chefe_aviso" if is_boss() else "bruto_aviso", position, stats["slam_radius"], Color(1, 0.15, 0.1, 0.55), _windup])
	else:
		state = State.IDLE
		if stats.has("posto"):
			move = _go_home()

	if _pin_t > 0 and not (island is Vector3):
		move = Vector3.ZERO # sombra presa no chão
	if stats.get("zigue", false) and move != Vector3.ZERO:
		# morcego: voo em zigue-zague
		var side := move.cross(Vector3.UP)
		move = (move + side * sin(Time.get_ticks_msec() * 0.006 + _phase) * 0.9).normalized()
	var speed: float = stats["speed"] * (1.3 if enraged else 1.0)
	if _frenzy():
		speed *= 1.45
	speed *= _island_speed()
	if _slow > 0:
		speed *= 0.5
	if world.in_zone("apagao", position):
		speed *= 0.6 # no escuro do Eclipse os monstros tateiam
	velocity = move * speed + _knock
	velocity.y = 0
	if world.zones.size() > 0 and not world.in_zone("parede", position) and world.in_zone("parede", position + velocity * 0.12):
		velocity = Vector3.ZERO # Joelheira de Barricada: parede segura os monstros
	move_and_slide()
	position.y = world.ground_y(position)

func _target_radius() -> float:
	return 0.4

## Volta pro posto (Guardião da Despensa).
func _go_home() -> Vector3:
	var to := _home - position
	to.y = 0
	if _home == Vector3.INF or to.length() < 1.5:
		return Vector3.ZERO
	rotation.y = atan2(-to.x, -to.z)
	return to.normalized()

func _pick_target() -> void:
	if _taunt_t > 0 and is_instance_valid(_taunt_target) and _valid_target(_taunt_target):
		_target = _taunt_target
		aggro = true
		return
	if _duel_time > 0 and is_instance_valid(_duel_target) and _valid_target(_duel_target):
		_target = _duel_target
		aggro = true
		return
	# Iscas (Rascunho do Prompt, placa do Mister) roubam a atenção dos monstros comuns.
	if not is_boss():
		var bait: Node3D = null
		var bait_d := INF
		for t in get_tree().get_nodes_in_group("taunts"):
			var d: float = t.position.distance_to(position)
			if d <= t.taunt_radius() and d < bait_d and world.has_line_of_sight(position, t.position):
				bait = t
				bait_d = d
		if bait:
			_target = bait
			aggro = true
			return
		if is_instance_valid(_target) and _target.is_in_group("allies") and not _target.is_in_group("taunts"):
			_target = null
	if is_instance_valid(_target) and _valid_target(_target) \
			and _target.position.distance_to(position) < LEASH_RANGE * (1.8 if _leash_bonus else 1.0):
		return
	_target = null
	var best := INF
	for p in get_tree().get_nodes_in_group("players"):
		if not _valid_target(p):
			continue
		var d: float = p.position.distance_to(position)
		var limit := LEASH_RANGE if aggro else AGGRO_RANGE
		if d < limit and d < best and world.has_line_of_sight(position, p.position):
			best = d
			_target = p
	if _target:
		if not aggro:
			alert_pack(_target)
		aggro = true

## "Todos atacam": quem vê um herói chama o bando em volta (no mapa aberto da ilha), e todos vão pra cima dele.
## Os chamados não chamam mais ninguém (senão o mapa inteiro viria de uma vez).
const ALERTA_RAIO := 18.0
var _alerted := false
func alert_pack(t: Node3D) -> void:
	if _alerted or world == null or str(world.get("terreno")) == "" or t == null or t.is_in_group("allies"):
		return
	_alerted = true
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or e.aggro or e.is_boss() or not e.is_alive() or e.disguised or e.buried:
			continue
		if e.position.distance_to(position) <= ALERTA_RAIO:
			e._alerted = true
			e.aggro = true
			e._target = t
			e._leash_bonus = true
	if is_inside_tree():
		Net.call_all(world, "fx_text", [position + Vector3.UP * (2.0 + float(stats.get("scale", 1.0))), "!", Color(1, 0.35, 0.25)])

var _leash_bonus := false # chamado pelo bando: persegue mais longe

func _valid_target(p: Node3D) -> bool:
	if p.is_in_group("allies"):
		return p.is_alive()
	if p.downed or p.invisible:
		return false
	# dentro do Apagão do Eclipse só dá pra achar quem estiver coladinho
	if world.in_zone("apagao", p.position) and p.position.distance_to(position) > 2.5 + radius:
		return false
	if _blind_t > 0 and p.position.distance_to(position) > 2.5 + radius:
		return false
	return true

## Dano num alvo só (jogador ou isca).
func _hurt(t: Node3D, amount: float) -> void:
	amount *= _power_vs(t)
	if t.is_in_group("allies"):
		t.take_damage_host(amount)
	else:
		Net.call_peer(t, t.peer_id, "take_damage", [_out(amount), position])

func _start_windup(attack: String, time: float) -> void:
	_chained = true
	state = State.WINDUP
	attack_name = attack
	_windup = time * (0.8 if enraged else 1.0)

func _frenzy() -> bool:
	return stats.get("frenesi", false) and hp < max_hp * FRENESI_AT

## Ataques além do golpe normal. Devolve true se começou a preparar um.
func _try_special(dist: float, dir: Vector3) -> bool:
	if stats.has("modelo") or kind in ISLAND_KINDS:
		return _island_special(dist, dir)
	match kind:
		"carnical":
			if dist > 2.5 and dist < 5.5 and randf() < 0.03:
				_dash_dir = dir
				_start_windup("bote", 0.4)
				Net.call_all(self, "_fx_dash_line", [dir, BOTE_SPEED * BOTE_TIME + 1.0, 0.7, 0.4])
				return true
		"lamentadora":
			if dist <= stats["grito"] and randf() < 0.025:
				_start_windup("grito", 0.9)
				Net.call_all(world, "fx_named", ["lamentadora_grito_aviso", position, stats["grito"], Color(0.8, 0.85, 1, 0.4), _windup])
				return true
		"olho":
			if dist <= stats["range"]:
				_dash_dir = dir
				_start_windup("mira", stats["windup"])
				Net.call_all(self, "_fx_line", [dir, stats["range"], OLHO_WIDTH, _windup, Color(1, 0.1, 0.1, 0.35), false])
				return true
		"coveiro":
			var roll := randf()
			if dist <= stats["slam_radius"] * 0.85 and roll < 0.5:
				return false
			if roll < 0.4:
				_start_windup("covas", 0.7)
				Net.call_all(world, "fx_named", ["coveiro_cava", position, 2.0, Color(0.6, 0.4, 0.2, 0.7), _windup])
				return true
			if roll < 0.65 and dist > 3.0:
				_leap_to = Vector3(_target.position.x, 0, _target.position.z) if is_instance_valid(_target) else position
				_start_windup("lanterna", 0.6)
				Net.call_all(world, "fx_named", ["coveiro_lanterna_aviso", _leap_to, LANTERNA_RAIO, Color(1, 0.6, 0.15, 0.5), 1.4])
				return true
			if dist > 5.0:
				_dash_dir = dir
				_start_windup("investida", 0.9)
				Net.call_all(self, "_fx_dash_line", [dir, BOSS_CHARGE_SPEED * BOSS_CHARGE_TIME + 1.5, 2.0, _windup])
				return true
		"zumbi":
			if dist > BOTE_RANGE.x and dist < BOTE_RANGE.y and randf() < 0.02:
				_dash_dir = dir
				_start_windup("bote", 0.5)
				Net.call_all(self, "_fx_dash_line", [dir, BOTE_SPEED * BOTE_TIME + 1.0, 0.7, 0.5])
				return true
		"aranha":
			if dist > 2.0 and dist < 5.0 and randf() < 0.04:
				_dash_dir = dir
				_start_windup("bote", 0.35)
				Net.call_all(self, "_fx_dash_line", [dir, ARANHA_BOTE_SPEED * ARANHA_BOTE_TIME + 0.8, 0.5, 0.35])
				return true
		"matriarca":
			if dist <= stats["slam_radius"] * 0.85:
				return false # perto: mordida em área
			if dist > 4.0 and randf() < 0.45:
				_begin_leap_windup(1.0)
				return true
			_start_windup("teia", 0.7)
			Net.call_all(world, "fx_named", ["matriarca_teia", position, 1.6, Color(0.85, 0.95, 0.8, 0.7), _windup])
			return true
		"coroado":
			var roll := randf()
			if dist <= stats["slam_radius"] * 0.85:
				if roll < 0.3:
					_start_windup("teleporte", 0.5)
					Net.call_all(world, "fx_named", ["coroado_teleporte", position, 1.6, Color(1, 0.5, 0.15, 0.8), _windup])
					return true
				return false # pisão
			if roll < 0.45:
				_start_windup("chuva", 0.6)
				Net.call_all(world, "fx_named", ["coroado_conjura", position, 2.0, Color(1, 0.4, 0.1, 0.7), _windup])
			elif roll < 0.8:
				_start_windup("espiral", 0.7)
				Net.call_all(world, "fx_named", ["chefe_rajada", position, 1.8, Color(1, 0.55, 0.2, 0.7), _windup])
			else:
				_start_windup("teleporte", 0.5)
				Net.call_all(world, "fx_named", ["coroado_teleporte", position, 1.6, Color(1, 0.5, 0.15, 0.8), _windup])
			return true
		"fantasma":
			if dist > 4.0 and dist < 11.0 and randf() < 0.02:
				_start_windup("piscar", 0.35)
				Net.call_all(world, "fx_named", ["fantasma_piscar", position, 1.0, Color(0.7, 0.9, 1, 0.8), 0.35])
				return true
		"golem":
			if dist > 4.0 and dist < 12.0 and randf() < 0.02:
				_start_windup("arremesso", 0.9)
				Net.call_all(world, "fx_named", ["golem_arremesso", position, 1.4, Color(0.7, 0.9, 1, 0.8), _windup])
				return true
		"cultista":
			var hurt := _wounded_ally()
			if hurt and randf() < 0.05:
				_heal_target = hurt
				_start_windup("cura", 1.0)
				Net.call_all(world, "fx_named", ["cultista_cura", hurt.position, 1.6, Color(0.75, 0.35, 1, 0.7), _windup])
				return true
		"gigante":
			if dist <= stats["slam_radius"] * 0.85:
				return false
			var roll := randf()
			if roll < 0.4:
				_begin_spikes()
				return true
			if roll < 0.72:
				_start_windup("arremesso", 0.8)
				Net.call_all(world, "fx_named", ["golem_arremesso", position, 2.0, Color(0.7, 0.9, 1, 0.8), _windup])
				return true
			_start_windup("nevasca", 1.2)
			Net.call_all(world, "fx_named", ["gigante_nevasca", position, NEVASCA_RADIUS, Color(0.6, 0.85, 1, 0.45), _windup])
			return true
		"sombra":
			var roll := randf()
			if enraged and roll < 0.2:
				_start_windup("puxao", 0.6)
				Net.call_all(world, "fx_named", ["sombra_puxao", position, 10.0, Color(0.7, 0.3, 1, 0.5), _windup])
				return true
			if dist <= stats["slam_radius"] * 0.85 and roll < 0.6:
				return false
			if roll < 0.55:
				_start_windup("raio", 1.0)
				Net.call_all(world, "fx_named", ["sombra_raio_aviso", position, RAIO_LENGTH, Color(0.75, 0.3, 1, 0.35), _windup])
				return true
			_start_windup("chuva", 0.7)
			Net.call_all(world, "fx_named", ["sombra_conjura", position, 2.0, Color(0.75, 0.3, 1, 0.7), _windup])
			return true
		"chefe":
			if dist <= stats["slam_radius"] * 0.85:
				return false # perto: pisão normal
			var roll := randf()
			if dist > 5.0 and roll < 0.55:
				_dash_dir = dir
				_start_windup("investida", 0.9)
				Net.call_all(self, "_fx_dash_line", [dir, BOSS_CHARGE_SPEED * BOSS_CHARGE_TIME + 1.5, 2.0, _windup])
				return true
			if dist > 3.5:
				_start_windup("rajada", 0.8)
				Net.call_all(world, "fx_named", ["chefe_rajada", position, 1.8, Color(0.75, 0.4, 1.0, 0.7), _windup])
				return true
	return false

func _attack() -> void:
	_attack_cd = stats["cooldown"] * (0.7 if enraged else 1.0) * (0.6 if _frenzy() else 1.0) * (0.45 if _rush_t > 0 else 1.0)
	if _island_attack():
		return
	match attack_name:
		"inchar":
			_explode()
			return
		"grito":
			_scream()
			return
		"mira":
			_eye_beam()
			return
		"covas":
			_open_graves()
			return
		"lanterna":
			_fires.append([_leap_to, 0.8])
			Net.call_all(world, "lob_fx", [position + Vector3.UP * 3.0, _leap_to, 0.8, "lanterna", Color(1, 0.6, 0.2)])
			return
		"bote":
			if kind == "aranha":
				_start_dash(ARANHA_BOTE_SPEED, ARANHA_BOTE_TIME, stats["damage"] + 1.0)
				_attack_cd = stats["cooldown"] + 1.0
			else:
				_start_dash(BOTE_SPEED, BOTE_TIME, stats["damage"] + 1.0)
				_attack_cd = stats["cooldown"] + 1.5
			return
		"salto":
			_start_leap()
			return
		"teia":
			_web()
			return
		"chuva":
			_fire_rain()
			return
		"espiral":
			_spiral_waves = 5 if enraged else 3
			_spiral_timer = 0.0
			return
		"teleporte":
			_teleport()
			_attack_cd = 0.6
			return
		"pisao":
			_slam()
			return
		"piscar":
			_blink()
			_attack_cd = 0.3
			return
		"arremesso":
			_throw_ice()
			return
		"cura":
			_heal_ally()
			return
		"estacas":
			_spikes()
			return
		"nevasca":
			_blizzard()
			return
		"raio":
			_start_beam()
			return
		"puxao":
			_pull()
			return
		"investida":
			_start_dash(BOSS_CHARGE_SPEED * (1.15 if enraged else 1.0), BOSS_CHARGE_TIME, BOSS_CHARGE_DAMAGE)
			return
		"rajada":
			_volley(0.0)
			if enraged:
				_volley_wave = 0.35 # segunda leva, nos buracos da primeira
			return
	match kind:
		"zumbi", "aranha", "fantasma", "rastejante", "carnical", "morcego", "lamentadora":
			if is_instance_valid(_target) and _valid_target(_target) \
					and _target.position.distance_to(position) <= stats["range"] + 0.9:
				_hurt(_target, stats["damage"])
				if stats.has("gela") and not _target.is_in_group("allies"):
					Net.call_peer(_target, _target.peer_id, "apply_slow", [stats["gela"]])
		"cultista", "eco":
			if is_instance_valid(_target):
				var dir := (_target.position - position)
				dir.y = 0
				dir = dir.normalized()
				var n: int = stats.get("leque", 1)
				for i in n:
					var a := 0.0 if n == 1 else lerpf(-0.3, 0.3, float(i) / (n - 1))
					var d := dir.rotated(Vector3.UP, a)
					world.spawn_projectile(position + Vector3(0, 1.1, 0) + d * (radius + 0.3), d, _out(stats["damage"]), stats["tiro"])
		"arqueiro":
			if is_instance_valid(_target):
				var dir := (_target.position - position)
				dir.y = 0
				dir = dir.normalized()
				_shots += 1
				var angles := [0.0]
				if _shots % ARCHER_TRIPLE_EVERY == 0:
					angles = [-0.26, 0.0, 0.26] # tiro triplo em leque
				for a in angles:
					var d := dir.rotated(Vector3.UP, a)
					world.spawn_projectile(position + Vector3(0, 1.1, 0) + d * 0.6, d, stats["damage"] * dano_mult)

## Golpe em área (Guardião, Matriarca, Coroado e Bruto).
func _slam() -> void:
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed and p.position.distance_to(position) <= stats["slam_radius"] + 0.4:
			Net.call_peer(p, p.peer_id, "take_damage", [_out(stats["damage"]), position])
	if enraged and stats.get("onda", false):
		# Fúria do Guardião: uma onda de choque sai do pisão. Quem estiver longe precisa rolar.
		_shock_time = BOSS_SHOCK_DELAY
		Net.call_all(world, "fx_named", ["chefe_onda", position, BOSS_SHOCK_RADIUS, Color(1, 0.45, 0.1, 0.5), BOSS_SHOCK_DELAY])

# ---------- Matriarca: salto e teia ----------

func _begin_leap_windup(time: float) -> void:
	if not is_instance_valid(_target):
		return
	_leap_to = Vector3(_target.position.x, 0, _target.position.z)
	_start_windup("salto", time)
	Net.call_all(world, "fx_named", ["matriarca_salto", _leap_to, SALTO_RADIUS, Color(1, 0.15, 0.1, 0.55), _windup + SALTO_TIME])

func _start_leap() -> void:
	_leap_from = Vector3(position.x, world.ground_y(position), position.z)
	_leap_time = SALTO_TIME
	charging = true
	var d := _leap_to - _leap_from
	if d.length() > 0.1:
		rotation.y = atan2(-d.x, -d.z)

func _leap_tick(delta: float) -> void:
	_leap_time -= delta
	var t := clampf(1.0 - _leap_time / SALTO_TIME, 0.0, 1.0)
	var pos := _leap_from.lerp(_leap_to, t)
	pos.y += sin(t * PI) * 2.5 # arco por cima do relevo (masmorra: chão em 0, igual a antes)
	position = pos
	if _leap_time > 0:
		return
	position = _leap_to
	charging = false
	state = State.CHASE
	if kind == "respingo" or kind == "copia_torta":
		_respingo_pouso()
		return
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed and p.position.distance_to(position) <= SALTO_RADIUS + 0.4:
			Net.call_peer(p, p.peer_id, "take_damage", [_out(SALTO_DAMAGE), position])
	Net.call_all(world, "fx_named", ["matriarca_pouso", position, SALTO_RADIUS, Color(0.8, 0.7, 0.6), 0.5])
	# Fúria: emenda um segundo salto logo em seguida.
	if enraged and _leaps_left == 0:
		_leaps_left = 1
		_begin_leap_windup(0.5)
	else:
		_leaps_left = 0

## Teia em leque: machuca pouco e deixa lento.
func _web() -> void:
	if not is_instance_valid(_target):
		return
	var dir := _target.position - position
	dir.y = 0
	dir = dir.normalized()
	var count := 9 if enraged else 5
	var spread := 0.8 if enraged else 0.5
	for i in count:
		var a := lerpf(-spread, spread, float(i) / (count - 1))
		var d := dir.rotated(Vector3.UP, a)
		world.spawn_projectile(position + Vector3(0, 0.9, 0) + d * (radius + 0.4), d, TEIA_DAMAGE * dano_mult, "teia")

# ---------- Coroado: chuva de fogo, espiral e teleporte ----------

func _fire_rain() -> void:
	var spots: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed:
			spots.append(Vector3(p.position.x, 0, p.position.z))
	var extra := 4 if enraged else 2
	var center: Vector3 = spots[0] if not spots.is_empty() else position
	for i in extra:
		spots.append(center + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
	for spot in spots:
		_fires.append([spot, FOGO_DELAY])
		if kind == "sombra":
			Net.call_all(world, "fx_named", ["sombra_meteoro", spot, FOGO_RADIUS, Color(0.7, 0.3, 1, 0.6), FOGO_DELAY])
		else:
			Net.call_all(world, "fx_named", ["coroado_fogo", spot, FOGO_RADIUS, Color(1, 0.35, 0.05, 0.6), FOGO_DELAY])

func _teleport() -> void:
	var anchor: Vector3 = _target.position if is_instance_valid(_target) else position
	var best := position
	for i in 40:
		var spot := anchor + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(6.0, 10.0)
		var cell := Vector2i(floori(spot.x / world.CELL), floori(spot.z / world.CELL))
		if world._cell_at(cell.x, cell.y) != "#" and world.has_line_of_sight(world._cell_center(cell), anchor):
			best = world._cell_center(cell)
			break
	Net.call_all(world, "fx_named", ["coroado_teleporte", position, 1.6, Color(1, 0.5, 0.15, 0.8), 0.5])
	position = best
	Net.call_all(world, "fx_named", ["coroado_teleporte", position, 1.6, Color(1, 0.5, 0.15, 0.8), 0.5])

# ---------- Capítulo 4: Fantasma, Golem e Gigante do Gelo ----------

## Fantasma some e aparece do lado do alvo.
func _blink() -> void:
	if not is_instance_valid(_target):
		return
	var side := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 1.6
	var spot: Vector3 = _target.position + side
	var cell := Vector2i(floori(spot.x / world.CELL), floori(spot.z / world.CELL))
	if world._cell_at(cell.x, cell.y) == "#" or not world.has_line_of_sight(spot, _target.position):
		return
	Net.call_all(world, "fx_named", ["fantasma_piscar", position, 1.0, Color(0.7, 0.9, 1, 0.8), 0.35])
	position = Vector3(spot.x, 0, spot.z)
	Net.call_all(world, "fx_named", ["fantasma_piscar", position, 1.0, Color(0.7, 0.9, 1, 0.8), 0.35])

## Pedra de gelo: projétil grande e lento que deixa lento. O Gigante joga 3 (5 na fúria).
func _throw_ice() -> void:
	if not is_instance_valid(_target):
		return
	var dir := _target.position - position
	dir.y = 0
	dir = dir.normalized()
	var count := 1
	if is_boss():
		count = 5 if enraged else 3
	for i in count:
		var a := 0.0 if count == 1 else lerpf(-0.45, 0.45, float(i) / (count - 1))
		var d := dir.rotated(Vector3.UP, a)
		world.spawn_projectile(position + Vector3(0, 1.4, 0) + d * (radius + 0.6), d, GELO_DAMAGE * dano_mult, "gelo")

func _begin_spikes() -> void:
	_spike_dirs.clear()
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed:
			continue
		var d: Vector3 = p.position - position
		d.y = 0
		if d.length() > 0.1:
			_spike_dirs.append(d.normalized())
	if _spike_dirs.is_empty():
		_spike_dirs.append(-transform.basis.z)
	if enraged:
		var extra := []
		for d in _spike_dirs:
			extra.append(d.rotated(Vector3.UP, 0.45))
			extra.append(d.rotated(Vector3.UP, -0.45))
		_spike_dirs.append_array(extra)
	_start_windup("estacas", 0.9)
	for d in _spike_dirs:
		Net.call_all(self, "_fx_dash_line", [d, ESTACA_LENGTH, ESTACA_WIDTH, _windup])

## Estacas de gelo saem do chão nas linhas avisadas.
func _spikes() -> void:
	for d in _spike_dirs:
		for p in get_tree().get_nodes_in_group("players"):
			if p.downed:
				continue
			var to: Vector3 = p.position - position
			to.y = 0
			var along: float = to.dot(d)
			var across: float = (to - d * along).length()
			if along > 0 and along <= ESTACA_LENGTH and across <= ESTACA_WIDTH * 0.5 + 0.4:
				Net.call_peer(p, p.peer_id, "take_damage", [_out(ESTACA_DAMAGE), position])
		for k in 5:
			var spot: Vector3 = position + d * (2.0 + k * (ESTACA_LENGTH - 2.0) / 4.0)
			Net.call_all(world, "fx_named", ["gigante_estaca", spot, 0.9, Color(0.75, 0.9, 1, 0.9), 0.6])
	_spike_dirs.clear()

## Nevasca: todo mundo perto leva dano e fica lento (rolar na hora certa escapa).
func _blizzard() -> void:
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed or p.rolling or p.position.distance_to(position) > NEVASCA_RADIUS:
			continue
		Net.call_peer(p, p.peer_id, "take_damage", [_out(NEVASCA_DAMAGE * (1.4 if enraged else 1.0)), position])
		Net.call_peer(p, p.peer_id, "apply_slow", [2.5])
	Net.call_all(world, "fx_named", ["gigante_nevasca_explosao", position, NEVASCA_RADIUS, Color(0.8, 0.95, 1, 0.6), 0.6])

# ---------- Capítulo 5: Cultista, Eco e Sombra Ancestral ----------

func _wounded_ally() -> Node3D:
	if _attack_cd > 0:
		return null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e.is_alive() and e.hp < e.max_hp * 0.7 and not e.stats.get("estatico", false) \
				and e.position.distance_to(position) <= CURA_RANGE:
			return e
	return null

## Cultista cura um aliado: mate ele primeiro!
func _heal_ally() -> void:
	if not is_instance_valid(_heal_target) or not _heal_target.is_alive():
		return
	var amount: float = _heal_target.max_hp * (0.04 if _heal_target.is_boss() else (GARCOM_CURA if kind == "garcom" else 0.3))
	_heal_target.hp = min(_heal_target.max_hp, _heal_target.hp + amount)
	Net.call_all(world, "fx_text", [_heal_target.position + Vector3.UP * 2.0, "+%d" % int(amount), Color(0.75, 0.4, 1.0)])
	Net.call_all(world, "fx_named", ["cultista_cura", _heal_target.position, 1.6, Color(0.75, 0.35, 1, 0.8), 0.5])
	_heal_target = null

## Raio giratório: a Sombra fica parada e o raio dá uma volta inteira. Role por cima dele!
func _start_beam() -> void:
	var to := -transform.basis.z
	if is_instance_valid(_target):
		to = _target.position - position
	_beam_angle = atan2(to.x, to.z) + 0.6 # começa um pouco ao lado do alvo
	_beam_time = RAIO_TIME * (1.25 if enraged else 1.0)
	_beam_speed = TAU / RAIO_TIME * (1.3 if enraged else 1.0) * (1 if randf() < 0.5 else -1)
	_beam_count = 2 if enraged else 1
	_beam_hit.clear()
	charging = true
	Net.call_all(world, "beam_fx", [position, _beam_angle, _beam_speed, _beam_time, RAIO_LENGTH, _beam_count])

func _beam_tick(delta: float) -> void:
	_beam_time -= delta
	_beam_angle += _beam_speed * delta
	for id in _beam_hit.keys():
		_beam_hit[id] -= delta
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed or p.rolling or _beam_hit.get(p.peer_id, 0.0) > 0:
			continue
		var to: Vector3 = p.position - position
		to.y = 0
		var dist := to.length()
		if dist > RAIO_LENGTH or dist < 0.1:
			continue
		var ang := atan2(to.x, to.z)
		for k in _beam_count:
			if absf(angle_difference(ang, _beam_angle + PI * k)) <= RAIO_WIDTH + 0.4 / max(dist, 1.0):
				if world.has_line_of_sight(position, p.position):
					_beam_hit[p.peer_id] = 0.6
					Net.call_peer(p, p.peer_id, "take_damage", [_out(RAIO_DAMAGE), position])
				break
	if _beam_time <= 0:
		_beam_time = 0
		charging = false
		state = State.CHASE
		_attack_cd = 1.0

## Puxão (fúria): puxa todo mundo pra perto e emenda um pisão.
func _pull() -> void:
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed and p.position.distance_to(position) <= 14.0:
			Net.call_peer(p, p.peer_id, "apply_pull", [position, PUXAO_FORCE])
	_attack_cd = 0.0
	_start_windup("pisao", 0.7)
	Net.call_all(world, "fx_named", ["chefe_aviso", position, stats["slam_radius"], Color(1, 0.15, 0.1, 0.55), _windup])

# ---------- Monstros novos ----------

## Inchado chega perto, incha e explode deixando pus no chão.
func _explode() -> void:
	_exploded = true
	var r: float = stats["explode"]
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed and not p.rolling and p.position.distance_to(position) <= r + 0.4:
			Net.call_peer(p, p.peer_id, "take_damage", [_out(stats["damage"]), position])
	for a in get_tree().get_nodes_in_group("allies"):
		if a.targetable() and a.position.distance_to(position) <= r:
			a.take_damage_host(stats["damage"])
	Net.call_all(world, "fx_named", ["inchado_explosao", position, r, Color(0.7, 0.85, 0.2, 0.85), 0.5])
	Net.call_all(world, "add_zone", ["pus", position, PUS_RAIO, PUS_TIME, 1.0])
	Net.call_all(world, "shake", [0.25, position])
	hp = 0
	_die()

## Lamentadora grita: dano e lentidão em volta.
func _scream() -> void:
	var r: float = stats["grito"]
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed or p.rolling or p.position.distance_to(position) > r + 0.4:
			continue
		if not world.has_line_of_sight(position, p.position):
			continue
		Net.call_peer(p, p.peer_id, "take_damage", [_out(GRITO_DAMAGE), position])
		Net.call_peer(p, p.peer_id, "apply_slow", [GRITO_SLOW])
	Net.call_all(world, "fx_named", ["lamentadora_grito", position, r, Color(0.85, 0.9, 1, 0.5), 0.6])

## Olho Vigia: raio reto na linha avisada.
func _eye_beam() -> void:
	var length: float = world.ray_end(position, _dash_dir, stats["range"]).distance_to(position)
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed or p.rolling:
			continue
		var to: Vector3 = p.position - position
		to.y = 0
		var along: float = to.dot(_dash_dir)
		var across: float = (to - _dash_dir * along).length()
		if along > 0 and along <= length and across <= OLHO_WIDTH * 0.5 + 0.4:
			Net.call_peer(p, p.peer_id, "take_damage", [_out(stats["damage"]), position])
	Net.call_all(self, "_fx_line", [_dash_dir, length, 0.35, 0.25, Color(1, 0.2, 0.15, 0.95), true])
	Som.play("raio", position, 0.6)

## Coveiro abre covas debaixo dos jogadores: mãos saem da terra.
func _open_graves() -> void:
	var spots: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed:
			spots.append(Vector3(p.position.x, 0, p.position.z))
	var extra := 4 if enraged else 2
	var center: Vector3 = spots[0] if not spots.is_empty() else position
	for i in extra:
		spots.append(center + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))
	for s in spots:
		_graves.append([s, COVA_DELAY])
		Net.call_all(world, "fx_named", ["coveiro_cova_aviso", s, COVA_RAIO, Color(0.9, 0.2, 0.1, 0.5), COVA_DELAY])

func _graves_tick(delta: float) -> void:
	for g in _graves:
		g[1] -= delta
		if g[1] <= 0:
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and not p.rolling and p.position.distance_to(g[0]) <= COVA_RAIO + 0.3:
					Net.call_peer(p, p.peer_id, "take_damage", [_out(COVA_DAMAGE), g[0]])
					Net.call_peer(p, p.peer_id, "apply_slow", [2.0])
			Net.call_all(world, "fx_named", ["coveiro_maos", g[0], COVA_RAIO, Color(0.5, 0.35, 0.25, 0.9), 0.6])
			Net.call_all(world, "add_zone", ["cova", g[0], COVA_RAIO, 2.5, 1.0])
	_graves = _graves.filter(func(g): return g[1] > 0)

## Linha no chão (aviso ou raio). bright = raio de verdade, some rápido.
@rpc("authority", "reliable")
func _fx_line(dir: Vector3, length: float, width: float, duration: float, color: Color, bright: bool) -> void:
	var scene_path := "res://assets/efeitos/%s_raio.tscn" % kind
	if bright and ResourceLoader.exists(scene_path):
		var beam: Node3D = (load(scene_path) as PackedScene).instantiate()
		world.add_child(beam)
		beam.global_position = global_position + dir * (length / 2.0) + Vector3.UP * 1.2
		beam.rotation.y = atan2(-dir.x, -dir.z)
		beam.scale = Vector3(width, 1, length)
		get_tree().create_timer(duration).timeout.connect(beam.queue_free)
		return
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, 0.25 if bright else 0.04, length)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if bright:
		m.emission_enabled = true
		m.emission = Color(color.r, color.g, color.b)
		m.emission_energy_multiplier = 3.0
	box.material = m
	mi.mesh = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	mi.global_position = global_position + dir * (length / 2.0) + Vector3.UP * (1.2 if bright else 0.05)
	mi.rotation.y = atan2(-dir.x, -dir.z)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0 if bright else 0.75, duration)
	tw.tween_callback(mi.queue_free)

# ---------- Ninho ----------

func _dummy_tick(delta: float) -> void:
	_stun = 0.0
	_bleed_hits = 0
	_poison_hits = 0
	if _dummy_down > 0.0:
		_dummy_down -= delta
		if _dummy_down <= 0.0:
			hp = max_hp
			Net.call_all(world, "fx_named", ["subir_nivel", position, 1.2, Color(1, 0.85, 0.4, 0.9), 0.5])
			Net.call_all(world, "fx_text", [position + Vector3.UP * 1.2, "Renasceu!", Color(0.6, 1, 0.6)])
	if _dummy_total <= 0.0:
		return
	_dummy_idle += delta
	_dummy_time += delta
	if _dummy_idle >= 2.5:
		var secs: float = max(1.0, _dummy_time - _dummy_idle)
		Net.call_all(world, "fx_text", [position + Vector3.UP * 1.2, "Total %d · %.1f por segundo" % [int(round(_dummy_total)), _dummy_total / secs], Color(1, 0.85, 0.4)])
		_dummy_total = 0.0
		_dummy_time = 0.0

func _nest_tick(delta: float) -> void:
	_attack_cd -= delta
	_children = _children.filter(func(c): return is_instance_valid(c))
	if _attack_cd > 0 or _children.size() >= int(stats["max_crias"]):
		return
	var near := false
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed and p.position.distance_to(position) <= stats["alcance_cria"]:
			near = true
	if not near:
		return
	_attack_cd = stats["cooldown"]
	aggro = true
	var tipos: Array = stats["cria"]
	var spot := position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 1.4
	var child = world.spawn_enemy(tipos[randi() % tipos.size()], spot, 1.0, {"surge": true})
	if child:
		child.aggro = true
		_children.append(child)
	Net.call_all(world, "fx_named", ["ninho_cria", spot, 1.0, Color(0.95, 0.55, 0.9, 0.8), 0.4])

# ---------- Investida / bote ----------

func _start_dash(speed: float, time: float, damage: float) -> void:
	_dash_speed = speed
	_dash_time = time
	_dash_damage = damage
	_dash_hit.clear()
	charging = true
	rotation.y = atan2(-_dash_dir.x, -_dash_dir.z)

func _dash_tick(delta: float) -> void:
	_dash_time -= delta
	velocity = _dash_dir * _dash_speed
	move_and_slide()
	position.y = world.ground_y(position)
	var hit_radius := radius + 0.8
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed or _dash_hit.has(p.peer_id) or p.position.distance_to(position) > hit_radius:
			continue
		_dash_hit[p.peer_id] = true
		Net.call_peer(p, p.peer_id, "take_damage", [_out(_dash_damage * _power_vs(p)), position - _dash_dir])
		_on_dash_hit(p)
	if kind in RASCUNHO_KINDS:
		_atropela_aliados()
	if kind == "catador" and _try_grab_food():
		_dash_time = 0.0
	var hit_wall := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_collider() is StaticBody3D and absf(c.get_normal().y) < 0.5: # parede, não o chão
			hit_wall = true
	if hit_wall or _dash_time <= 0:
		_dash_time = 0
		charging = false
		state = State.CHASE
		if kind in ["chefe", "coveiro", "dono_despensa", "campeao", "campeao_coliseu", "clone_devorador"]:
			_stun = BOSS_CHARGE_STUN * (1.5 if hit_wall else 1.0) # bateu na parede: fica tonto mais tempo
			Net.call_all(world, "fx_named", ["chefe_investida_impacto", position + _dash_dir * radius, 1.5, Color(0.9, 0.8, 0.6), 0.5])
			if hit_wall:
				Net.call_all(world, "fx_text", [position + Vector3.UP * 2.0, "TONTO!", Color(1, 0.9, 0.3)])
		elif kind in ["apontador", "borracha", "copia_torta"]:
			_rascunho_fim_dash(hit_wall)

## Linha no chão avisando o caminho da investida (roda em todos).
@rpc("authority", "reliable")
func _fx_dash_line(dir: Vector3, length: float, width: float, duration: float) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, 0.04, length)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.15, 0.1, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = m
	mi.mesh = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	mi.global_position = global_position + dir * (length / 2.0) + Vector3.UP * 0.05
	mi.rotation.y = atan2(-dir.x, -dir.z)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.75, duration)
	tw.tween_callback(mi.queue_free)

# ---------- Chefe ----------

func _boss_timers(delta: float) -> void:
	if kind == "coveiro" and enraged:
		_dark_timer -= delta
		if _dark_timer <= 0:
			_dark_timer = ESCURIDAO_EVERY
			Net.call_all(world, "darkness", [ESCURIDAO_TIME])
	if _shock_time > 0:
		_shock_time -= delta
		if _shock_time <= 0:
			var inner: float = stats["slam_radius"] - 0.3
			for p in get_tree().get_nodes_in_group("players"):
				var d: float = p.position.distance_to(position)
				if not p.downed and d > inner and d <= BOSS_SHOCK_RADIUS + 0.4:
					Net.call_peer(p, p.peer_id, "take_damage", [_out(4.0), position])
	if _volley_wave > 0:
		_volley_wave -= delta
		if _volley_wave <= 0:
			_volley(PI / BOSS_VOLLEY_COUNT)
	if _spiral_waves > 0:
		_spiral_timer -= delta
		if _spiral_timer <= 0:
			_spiral_timer = 0.28
			_spiral_waves -= 1
			_spiral_offset += 0.22
			_volley(_spiral_offset, ESPIRAL_COUNT)
	for fire in _fires:
		fire[1] -= delta
		if fire[1] <= 0:
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and p.position.distance_to(fire[0]) <= FOGO_RADIUS + 0.3:
					Net.call_peer(p, p.peer_id, "take_damage", [_out(FOGO_DAMAGE), fire[0]])
			if kind == "sombra":
				Net.call_all(world, "fx_named", ["sombra_explosao", fire[0], FOGO_RADIUS, Color(0.75, 0.35, 1), 0.4])
			elif kind == "coveiro":
				Net.call_all(world, "fx_named", ["coveiro_lanterna", fire[0], LANTERNA_RAIO, Color(1, 0.55, 0.15), 0.5])
			else:
				Net.call_all(world, "fx_named", ["coroado_explosao", fire[0], FOGO_RADIUS, Color(1, 0.45, 0.1), 0.4])
	_fires = _fires.filter(func(f): return f[1] > 0)

## Ossos voando pra todo lado. offset gira o leque (a segunda leva cai nos buracos da primeira).
func _volley(offset: float, base_count := BOSS_VOLLEY_COUNT) -> void:
	var count := base_count + (4 if enraged else 0)
	for i in count:
		var d := Vector3.FORWARD.rotated(Vector3.UP, offset + TAU * i / count)
		world.spawn_projectile(position + Vector3(0, 1.1, 0) + d * (radius + 0.5), d, BOSS_VOLLEY_DAMAGE * dano_mult)

## Golpe vindo de um jogador (roda no anfitrião).
@rpc("any_peer", "reliable")
func take_hit(damage: float, dir: Vector3, knockback: float, attacker_id: int, flags: Dictionary) -> void:
	if not multiplayer.is_server() or _dead:
		return
	damage = clamp(damage, 0.0, 9999.0 if Dev.enabled else 120.0) # proteção contra valores absurdos (crítico pode dobrar)
	if buried or _rise > 0.3:
		return
	if not aggro:
		var hitter: Node = world.entities.get_node_or_null("P%d" % attacker_id)
		if hitter:
			alert_pack(hitter)
	aggro = true
	if kind == "garcom" and state == State.WINDUP and attack_name == "cura" and damage > 0.5:
		state = State.CHASE # apanhou servindo: a cura é interrompida
		_heal_target = null
		_attack_cd = 1.5
		Net.call_all(world, "fx_text", [position + Vector3.UP * 2.0, "INTERROMPIDO!", Color(1, 0.9, 0.3)])
	if disguised:
		_reveal(null) # bateu no "baú": era o Mímico!
	if kind in RASCUNHO_KINDS:
		_rascunho_hit(damage, attacker_id)
	# Armadura Assombrada: de frente, o escudo segura quase tudo (ataque pelos lados ou costas!)
	var shield_up: bool = not stats.get("escudo_temporario", false) or (state == State.WINDUP and attack_name == "escudo")
	if stats.has("escudo_frontal") and shield_up and _stun <= 0 and _guard_broken <= 0 and dir.length() > 0.1:
		var forward := -global_transform.basis.z
		if forward.dot(-dir.normalized()) > 0.3:
			if stats.has("guarda"):
				_hit_guard(damage)
			damage *= stats["escudo_frontal"]
			Net.call_all(world, "fx_text", [position + Vector3.UP * 0.6, BLOQUEIO_TEXTO, Color(0.6, 0.9, 1.0)])
			Som.play("bloqueio", position)
	var attacker: Node = world.entities.get_node_or_null("P%d" % attacker_id)
	if attacker and _valid_target(attacker) and (not is_instance_valid(_target) or randf() < 0.3):
		_target = attacker
	_knock = dir.normalized() * knockback * (0.25 if is_boss() or stats.get("pesado", false) else (0.0 if stats.get("estatico", false) else 1.0))
	# Legenda de Fraqueza: o primeiro efeito que chegar dura o dobro
	if _legend_t > 0 and (flags.has("lento") or flags.has("atordoar") or flags.has("veneno") or flags.get("sangrar", false)):
		_legend_t = 0.0
		for k in ["lento", "atordoar"]:
			if flags.has(k):
				flags[k] = float(flags[k]) * 2.0
		if flags.has("veneno"):
			flags["veneno"] = int(flags["veneno"]) * 2
		if flags.get("sangrar", false):
			_bleed_hits = 6
		Net.call_all(world, "fx_text", [position + Vector3.UP * 0.6, "EFEITO x2", Color(1, 0.6, 0.9)])
	if flags.has("vulneravel"):
		_vuln_t = max(_vuln_t, clampf(float(flags["vulneravel"]), 0.0, 10.0) * (0.6 if is_boss() else 1.0))
	if flags.has("fraco"):
		_weak_t = max(_weak_t, clampf(float(flags["fraco"]), 0.0, 10.0) * (0.6 if is_boss() else 1.0))
	if attacker_id > 0:
		_last_attacker = attacker_id
	if flags.has("pregar") and not stats.get("estatico", false):
		_pin_t = max(_pin_t, clampf(float(flags["pregar"]), 0.0, 6.0) * (0.5 if is_boss() else 1.0))
	if flags.has("cegar"):
		_blind_t = max(_blind_t, clampf(float(flags["cegar"]), 0.0, 5.0) * (0.5 if is_boss() else 1.0))
		if _blind_t > 0 and is_instance_valid(_target) and not _target.is_in_group("allies") and _target.position.distance_to(position) > 2.5 + radius:
			_target = null
	if flags.has("cupom"):
		_cupom_t = max(_cupom_t, clampf(float(flags["cupom"]), 0.0, 10.0))
	if flags.has("legenda"):
		_legend_t = clampf(float(flags["legenda"]), 0.0, 10.0)
	if flags.has("registrar"):
		_rec_t = max(_rec_t, clampf(float(flags["registrar"]), 0.0, 8.0))
	if flags.get("revelar", false) and disguised:
		_reveal(null)
	if flags.get("desbuff", false):
		_buffed = 0.0 if not is_boss() else _buffed * 0.5
		if not is_boss():
			_fed = 0.0
	if flags.has("vinculo"):
		var other: Node = world.entities.get_node_or_null(str(flags["vinculo"]))
		if other and other != self and other.has_method("is_alive") and other.is_alive():
			_link = other
			_link_t = 6.0
			other._link = self
			other._link_t = 6.0
	if flags.get("sangrar", false):
		_bleed_hits = 3
		bleeding = true
		_bleed_timer = 1.0
	if flags.has("veneno"):
		_poison_hits = clampi(int(flags["veneno"]), 0, 6)
		_poison_timer = 0.8
	if flags.has("lento"):
		_slow = max(_slow, clampf(float(flags["lento"]), 0.0, 5.0) * (0.5 if is_boss() else 1.0))
	var lift: float = clampf(float(flags.get("levitar", 0.0)), 0.0, 2.0)
	if lift > 0 and not is_boss() and not stats.get("estatico", false):
		_lift_time = max(_lift_time, lift * (0.6 if stats.get("pesado", false) else 1.0))
		lifted = true
		flags["atordoar"] = max(float(flags.get("atordoar", 0.0)), _lift_time)
	var stun: float = clampf(float(flags.get("atordoar", 0.0)), 0.0, 3.0)
	if stun > 0 and not stats.get("estatico", false):
		# chefe e pesados ficam tontos por menos tempo
		stun *= 0.35 if is_boss() else (0.6 if stats.get("pesado", false) else 1.0)
		if stun > _stun:
			_stun = stun
			_dash_time = 0.0
			charging = false
			if state == State.WINDUP:
				state = State.IDLE
				_attack_cd = max(_attack_cd, 0.4)
	# Queda do Mestre do Tatame: monstros comuns voam pra trás dele
	var dest = flags.get("arremessar", null)
	if dest is Vector3 and not is_boss() and not stats.get("pesado", false) and not stats.get("estatico", false):
		var cell := Vector2i(floori(dest.x / world.CELL), floori(dest.z / world.CELL))
		if dest.distance_to(position) < 7.0 and world._cell_at(cell.x, cell.y) != "#":
			position = Vector3(dest.x, 0, dest.z)
			_knock = Vector3.ZERO
			var splash: float = clampf(float(flags.get("queda_dano", 0.0)), 0.0, 20.0)
			for e in get_tree().get_nodes_in_group("enemies"):
				if e != self and e.is_alive() and e.position.distance_to(position) <= 2.0 + e.radius:
					e._apply_damage(splash, Color(1, 0.95, 0.6))
	if _vuln_t > 0:
		damage *= 1.3
	damage *= 1.0 - clampf(float(stats.get("defesa", 0.0)), 0.0, 0.9) # defesa da ficha (%)
	if kind == "curador":
		damage *= _curador_verniz()
	_apply_damage(damage, Color(1, 0.55, 0.15) if flags.get("critico", false) else Color(1, 0.95, 0.6))
	var shove = flags.get("empurrao", null)
	if shove is Array and shove.size() == 3 and is_alive() and kind != "campeao" and not stats.get("estatico", false):
		var sd := Vector3(dir.x, 0, dir.z)
		if sd.length() > 0.05:
			_shove_dir = sd.normalized()
			_shove_left = clampf(float(shove[0]), 0.0, 6.0) * (0.5 if is_boss() or stats.get("pesado", false) else 1.0)
			_shove_extra = clampf(float(shove[1]), 0.0, 25.0)
			_shove_stun = clampf(float(shove[2]), 0.0, 3.0)
			_knock = Vector3.ZERO
			_dash_time = 0.0
			charging = false
			if state == State.WINDUP:
				state = State.IDLE
	# Vínculo Umbral: 40% do dano repete no monstro ligado
	if _link_t > 0 and is_instance_valid(_link) and _link.is_alive() and not _sharing:
		_link._sharing = true
		_link._apply_damage(damage * 0.4, Color(0.75, 0.55, 1.0))
		_link._sharing = false

## Desliza pelo empurrão da Barrigada. Bateu na parede: tonto + dano extra.
func _shove_tick(delta: float) -> void:
	var step: float = minf(_shove_left, SHOVE_SPEED * delta)
	var ahead: Vector3 = position + _shove_dir * (radius + 0.25 + step)
	var cell := Vector2i(floori(ahead.x / world.CELL), floori(ahead.z / world.CELL))
	if world._cell_at(cell.x, cell.y) == "#":
		_shove_left = 0.0
		_wall_slam()
		return
	var before := position
	velocity = _shove_dir * SHOVE_SPEED
	move_and_slide()
	position.y = world.ground_y(position)
	var moved: float = Vector3(position.x - before.x, 0, position.z - before.z).length()
	_shove_left -= step
	if moved < step * 0.3 and is_on_wall():
		_shove_left = 0.0
		_wall_slam()

func _wall_slam() -> void:
	var stun: float = _shove_stun * (0.35 if is_boss() else (0.6 if stats.get("pesado", false) else 1.0))
	if stun > _stun:
		_stun = stun
	Net.call_all(world, "fx_named", ["barrigada_parede", position + _shove_dir * radius, 1.3, Color(1, 0.7, 0.3, 0.9), 0.4])
	Net.call_all(world, "fx_text", [position + Vector3.UP * 2.0, "PAREDE!", Color(1, 0.75, 0.3)])
	Net.call_all(world, "shake", [0.2, position])
	if not _dead:
		_apply_damage(_shove_extra, Color(1, 0.6, 0.2))

var _dummy_total := 0.0
var _dummy_time := 0.0
var _dummy_idle := 0.0
var _dummy_down := 0.0 # caído, esperando renascer
const DUMMY_RESPAWN := 2.0

func _apply_damage(amount: float, color: Color) -> void:
	if stats.get("treino", false):
		# Boneco de Treino: a vida cai; zerou, ele cai e renasce (nunca some de vez, não dá XP).
		if hp <= 0.0:
			return
		if amount >= 0.05:
			Net.call_all(world, "fx_text", [position, str(snapped(amount, 0.1)).trim_suffix(".0"), color])
		_dummy_total += amount
		_dummy_idle = 0.0
		hp = max(0.0, hp - amount)
		if hp <= 0.0:
			_dummy_down = DUMMY_RESPAWN
			Net.call_all(world, "fx_named", ["monstro_morte", position, radius, stats["color"], 0.45])
			Net.call_all(world, "fx_text", [position + Vector3.UP * 1.2, "DERRUBADO!", Color(1, 0.85, 0.4)])
		return
	if stats.get("clone", false):
		amount = _clone_limita(amount)
	if _rec_t > 0:
		_rec += amount
	hp = max(0.0, hp - amount)
	if amount >= 0.05: # golpe só de efeito (lento, preso, cego...) não mostra "0"
		Net.call_all(world, "fx_text", [position, str(snapped(amount, 0.1)).trim_suffix(".0"), color])
	if is_boss():
		var ratio := hp / max_hp
		if not enraged and ratio <= float(stats.get("furia_em", BOSS_FURY_AT)) and hp > 0:
			enraged = true
			Net.call_all(world, "show_toast", [stats["furia_texto"], 3.0])
			Net.call_all(world, "fx_named", ["chefe_furia", position, 4.0, Color(1, 0.2, 0.1, 0.8), 0.8])
		var waves: Array = stats.get("invoca", [])
		while _summons_done < waves.size() and ratio < waves[_summons_done][0] and hp > 0:
			var tipos: Array = waves[_summons_done][1]
			_summons_done += 1
			for i in tipos.size():
				var spot := position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / tipos.size()) * (radius + 2.0)
				var cell := Vector2i(floori(spot.x / world.CELL), floori(spot.z / world.CELL))
				if world._cell_at(cell.x, cell.y) == "#":
					spot = position
				var child = world.spawn_enemy(tipos[i], spot, 1.0, {"surge": true})
				if child:
					child.aggro = true
	if hp <= 0:
		_die()

func _die() -> void:
	_dead = true
	if kind in RASCUNHO_KINDS:
		_rascunho_morre()
	if _cupom_t > 0 and _last_attacker > 0:
		# Cupom de Desconto: quem derrubou recupera metade da recarga da última técnica
		var killer: Node = world.entities.get_node_or_null("P%d" % _last_attacker)
		if killer:
			Net.call_peer(killer, killer.peer_id, "hab_feedback", ["cupom", 0.5])
			Net.call_all(world, "fx_text", [position + Vector3.UP * 1.5, "CUPOM USADO!", Color(1, 0.8, 0.3)])
	if _sack != "":
		world.spawn_pickup(_sack, position) # devolve a comida roubada
		Net.call_all(world, "fx_text", [position + Vector3.UP * 1.5, "Devolveu a comida!", Color(1, 0.8, 0.4)])
		_sack = ""
	Net.call_all(self, "_corpse_fx", [])
	if stats.get("clone", false):
		Net.call_all(world, "arena_tingida", [false])
	if world.boss == self:
		world.boss = null # ninguém fica apontando pro chefe morto
	if stats.has("explode") and not _exploded:
		# estourou de vez: só fica a poça
		Net.call_all(world, "add_zone", ["pus", position, PUS_RAIO, PUS_TIME, 1.0])
		Net.call_all(world, "fx_named", ["inchado_estoura", position, PUS_RAIO, Color(0.7, 0.85, 0.2, 0.8), 0.4])
	Net.call_all(world, "fx_named", ["monstro_morte", position, radius, stats["color"], 0.45])
	world.on_enemy_died(self)
	queue_free()

# ---------- Visual ----------

## Corpo cai e afunda no chão em vez de sumir de repente (roda em todos).
@rpc("authority", "reliable")
func _corpse_fx() -> void:
	if not is_inside_tree() or world == null or _corpsed:
		return
	_corpsed = true
	_som_mob("morte", 1.1 if is_boss() else 0.9)
	var body := Node3D.new()
	world.add_child(body)
	body.global_transform = global_transform
	for part in [visual, _slot]:
		if is_instance_valid(part) and part.get_parent() == self:
			var t: Transform3D = part.transform
			remove_child(part)
			body.add_child(part)
			part.transform = t
	if is_boss() and is_instance_valid(_slot) and _slot.has_model():
		# chefe: cai no chão e vai ficando transparente até sumir da arena
		if _slot.has_state("morrer"):
			_slot.play_once("morrer")
		var slot: Node = _slot
		var fade := body.create_tween()
		fade.tween_interval(1.8)
		var set_a := func(a: float) -> void:
			if is_instance_valid(slot):
				slot.set_alpha(a)
		fade.tween_method(set_a, 1.0, 0.0, 2.6)
		fade.tween_callback(body.queue_free)
		return
	if is_instance_valid(_slot) and _slot.has_model() and _slot.has_state("morrer"):
		_slot.play_once("morrer")
	else:
		var fall := -PI / 2 if randf() < 0.5 else PI / 2
		var tw0 := body.create_tween()
		tw0.tween_property(visual, "rotation:x", fall * 0.9, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var tw := body.create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(body, "position:y", -1.6 * stats.get("scale", 1.0), 1.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(body.queue_free)

## Poeira nos passos dos grandões (chefes e quem corre em investida) e no golpe que sai do preparo.
var _fx_passo := 0.0
var _fx_windup := false
func _fx_passos(delta: float, moved: float) -> void:
	if not Fx.ligado:
		return
	var grande := is_boss() or float(stats.get("escala_modelo", 1.0)) >= 1.4
	if (grande or charging) and moved > 0.8:
		_fx_passo -= delta
		if _fx_passo <= 0.0:
			_fx_passo = 0.12 if charging else 0.38
			Fx.burst("poeira", position + Vector3.UP * 0.1, Color(0, 0, 0, 0), clampf(radius, 0.8, 2.6))
	var em_preparo := state == State.WINDUP
	if _fx_windup and not em_preparo and not _dead:
		var frente := -global_transform.basis.z
		Fx.burst("ar", position + Vector3.UP * (1.0 + radius * 0.3) + frente * radius, Color(1, 0.85, 0.75, 0.5), clampf(radius, 0.6, 2.0), frente)
	_fx_windup = em_preparo

func _update_visuals() -> void:
	if _corpsed:
		return
	var delta := get_physics_process_delta_time()
	var moved: float = (position - _last_pos).length() / max(delta, 0.0001)
	_last_pos = position
	_fx_passos(delta, moved)
	_sons_mob(delta, moved)
	if _slot.has_model():
		if state == State.WINDUP:
			var prep := attack_name + "_prep" # pose própria de preparo (escudo, pancada do Mestre)
			_slot.set_loop(prep if _slot.has_state(prep) else ("preparar" if _slot.has_state("preparar") else "parado"))
		elif disguised:
			_slot.set_loop("disfarce")
		else:
			_slot.set_loop("andar" if moved > 0.5 else "parado")
		if charging and attack_name in ["rolar", "perfurar"] and _slot.has_state(attack_name):
			_slot.set_loop(attack_name) # a Borracha rola e o Apontador gira a investida inteira
		elif charging and _slot.has_state("correr"):
			_slot.set_loop("correr")
		if _last_state == State.WINDUP and state != State.WINDUP and not (charging and attack_name in ["rolar", "perfurar"]):
			# animação com o nome do ataque se o modelo tiver (investida, rajada, bote...), senão "atacar"
			_slot.play_once(attack_name if attack_name != "" and _slot.has_state(attack_name) else "atacar")
		if _last_hp >= 0 and hp < _last_hp:
			_slot.play_once("dano")
	_last_state = state
	if aggro and not _growled:
		_growled = true
		var pitch: float = clampf(1.3 / stats.get("scale", 1.0), 0.5, 1.6)
		if _tem_som("alerta"):
			_som_mob("alerta", 0.8)
		else:
			Som.play("grito_lamentadora" if kind == "lamentadora" else ("guincho" if kind == "morcego" else "rosnado"), position, 0.55, 0.1, pitch)
	if _flash > 0:
		_flash = max(0.0, _flash - delta)
	if _squash > 0:
		_squash = max(0.0, _squash - delta)
		# achata e alarga no impacto, depois volta com um quiquezinho
		var k := _squash / SQUASH_TIME
		var amt := sin(k * PI) * (0.22 if k > 0.5 else 0.12 * sin(k * TAU * 2.0) + 0.1 * k)
		visual.scale = _base_scale * Vector3(1.0 + amt, 1.0 - amt, 1.0 + amt)
	elif visual.scale != _base_scale and kind != "inchado":
		visual.scale = _base_scale
	if hp != _last_hp:
		if _last_hp >= 0 and hp < _last_hp:
			Som.play("acerto", position, 0.8)
			_flash = FLASH_TIME
			_squash = SQUASH_TIME * (0.6 if is_boss() else 1.0)
			_slot.freeze(HITSTOP)
		_last_hp = hp
		var filled := clampi(int(ceil(8.0 * hp / max_hp)), 0, 8)
		_bar.text = "█".repeat(filled) + "░".repeat(8 - filled)
		_bar.visible = not is_boss() and hp < max_hp
	var windup := state == State.WINDUP
	_mat.emission_enabled = windup or enraged
	_mat.emission = Color(1, 0.3, 0.1) if windup else Color(0.6, 0.05, 0.02)
	if enraged and _fury_light == null:
		_fury_light = OmniLight3D.new()
		_fury_light.light_color = Color(1, 0.2, 0.1)
		_fury_light.omni_range = 5.0
		_fury_light.light_energy = 1.5
		_fury_light.position.y = 2.0
		add_child(_fury_light)
	visual.position.y = 0.08 if windup else 0.0
	if lifted:
		visual.position.y += 1.2 + sin(Time.get_ticks_msec() * 0.01) * 0.1
	var now := Time.get_ticks_msec() * 0.001
	if stats.get("voador", false):
		visual.position.y += 0.9 + sin(now * 3.0 + _phase) * 0.15
		if kind == "morcego":
			for side in [-1, 1]:
				var wing := _placeholder.get_node_or_null("Asa%d" % side)
				if wing:
					wing.rotation.z = sin(now * 22.0 + _phase) * 0.7 * side
	if kind == "inchado":
		var swell := 1.0 + (0.25 * (1.0 + sin(now * 25.0)) if windup else 0.04 * sin(now * 3.0))
		_placeholder.scale = Vector3(swell, 1.0 + (swell - 1.0) * 0.6, swell)
	if _frenzy_visible():
		_mat.emission_enabled = true
		_mat.emission = Color(0.7, 0.05, 0.05)
	if aura > 0:
		_mat.emission_enabled = true
		_mat.emission = AURA_CORES[aura]
	if _flash > 0:
		_mat.emission_enabled = true
		_mat.emission = Color(1, 1, 1)
		_mat.emission_energy_multiplier = 2.0
	else:
		_mat.emission_energy_multiplier = 1.0
	_update_overlay(windup, now)
	# Rastejante enterrado / saindo da terra
	if buried != _was_buried:
		if _was_buried and not buried:
			_rise_vis = SURGE_TIME * 0.6
			if _slot.has_model() and _slot.has_state("surgir"):
				_slot.play_once("surgir")
		_was_buried = buried
	# Moldura Vazia descoberta: sai do quadro (animação "surgir" do modelo, se tiver)
	if disguised != _was_disguised:
		if _was_disguised and not disguised and _slot.has_model() and _slot.has_state("surgir"):
			_slot.play_once("surgir")
		_was_disguised = disguised
	if _mound:
		_mound.visible = buried
	visual.visible = not buried and not (stats.get("treino", false) and hp <= 0.0) # boneco caído some até renascer
	_bar.visible = _bar.visible and not buried and not disguised and visual.visible
	if _rise_vis > 0:
		_rise_vis = max(0.0, _rise_vis - delta)
		var k: float = 1.0 - _rise_vis / SURGE_TIME
		visual.position.y += -1.8 * (1.0 - ease(k, 0.4))
		visual.rotation.z = sin(now * 30.0) * 0.08 * (1.0 - k)

func _frenzy_visible() -> bool:
	return stats.get("frenesi", false) and hp < max_hp * FRENESI_AT
	if stats.get("translucido", false):
		visual.position.y += 0.3 + sin(Time.get_ticks_msec() * 0.004) * 0.12 # flutua

# =====================================================================
# Ilha da Fome (capítulos 7 e 8): monstros do ChatGPT. Tudo roda no anfitrião.
# =====================================================================

const ISLAND_KINDS := ["catador", "faminto", "ladrao", "cozinheiro", "guardiao_despensa", "padeiro", "mimico",
	"corredor", "armadilhador", "desafiador", "gladiador", "apoiador", "atirador", "campeao", "campeao_arena", "dono_despensa", "mestre_competicoes",
	"sentinela", "escudeiro", "arremessador", "garcom", "carrasco", "vigia", "campeao_coliseu", "clone_devorador",
	"rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador", "curador"]

## Multiplicador de dano: Faminto que comeu, matilha, Incentivo do Apoiador e duelo do Desafiador.
func _power_vs(t: Node3D) -> float:
	var mult := 1.0
	if _fed > 0 and kind == "faminto":
		mult *= 1.5
	if stats.get("matilha", false):
		var pack := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != self and e.kind == kind and e.is_alive() and e.position.distance_to(position) <= 4.0:
				pack += 1
		mult *= 1.0 + 0.15 * mini(pack, 3) # em grupo batem mais: separem eles!
	if _buffed > 0:
		mult *= 1.4
	if _duel_time > 0 and t == _duel_target:
		mult *= 1.5
	return mult

func _island_speed() -> float:
	var mult := 1.0
	if _fed > 0 and kind == "faminto":
		mult *= 1.3
	if _buffed > 0:
		mult *= 1.25
	if _duel_time > 0:
		mult *= 1.25
	if _rush_t > 0:
		mult *= 1.35
	if _sack != "":
		mult *= 1.15
	if _na_tinta:
		mult *= TINTA_PRESSA # tinta cinza do Pincel Seco acelera os monstros da Ilha 2
	return mult

## Timers, marcas no chão (pratos, pães), guarda, armadilhas e duelo.
func _island_tick(delta: float) -> void:
	if stats.get("clone", false):
		_clone_tick(delta)
	if kind in RASCUNHO_KINDS:
		_rascunho_tick(delta)
	if stats.get("competicoes", false):
		var k := 1.6 if enraged else 1.0 # Competição Final: tudo volta mais rápido
		_armadilha_cd -= delta * k
		_golpe_cd -= delta * k
		_desafio_cd -= delta * k
		_reforco_cd -= delta * k
		_helpers = _helpers.filter(func(h): return is_instance_valid(h) and h.is_alive())
		if _rush_t > 0:
			_rush_t -= delta
			if _rush_t <= 0:
				_stun = max(_stun, DESAFIO_PAUSA) # Desafio do Mestre acabou: para pra respirar (hora de bater!)
				state = State.IDLE
				Net.call_all(world, "fx_text", [position + Vector3.UP * 4.6, "PAUSA!", Color(1, 0.9, 0.3)])
	if stats.get("mestre", false):
		_escudo_cd -= delta
		_chuva_cd -= delta
		_reforco_cd -= delta
		_helpers = _helpers.filter(func(h): return is_instance_valid(h) and h.is_alive())
	_fed = max(0.0, _fed - delta)
	_buffed = max(0.0, _buffed - delta)
	_flee = max(0.0, _flee - delta)
	if _guard_broken > 0:
		_guard_broken -= delta
		if _guard_broken <= 0:
			_guard = stats.get("guarda", 0.0)
			Net.call_all(world, "fx_text", [position + Vector3.UP * 2.0, "GUARDA ERGUIDA", Color(0.6, 0.9, 1.0)])
	for m in _marks:
		m[1] -= delta
		if m[1] <= 0:
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and not p.rolling and Vector2(p.position.x - m[0].x, p.position.z - m[0].z).length() <= m[2] + 0.3 \
						and absf(p.position.y - m[0].y) < 2.5:
					if m.size() > 7: # prato do banquete: no máximo 3 por personagem na sequência (troféus/comida do clone: 2)
						if int(_rain_hits.get(p.peer_id, 0)) >= (int(m[8]) if m.size() > 8 else BANQUETE_PRATOS):
							continue
						_rain_hits[p.peer_id] = int(_rain_hits.get(p.peer_id, 0)) + 1
					_hurt(p, m[3])
					if m[6] > 0:
						Net.call_peer(p, p.peer_id, "apply_slow", [m[6]])
			Net.call_all(world, "fx_named", [m[4], m[0], m[2], m[5], 0.4])
	_marks = _marks.filter(func(m): return m[1] > 0)
	for t in _traps:
		t[1] -= delta
	_traps = _traps.filter(func(t): return t[1] > 0)
	if _duel_time > 0:
		_duel_time -= delta
		_duel_mark -= delta
		var lost := _duel_hp - hp > max_hp * 0.4 # apanhou muito: desiste do duelo
		if _duel_time <= 0 or lost or not is_instance_valid(_duel_target) or _duel_target.downed:
			_duel_time = 0.0
			_duel_target = null
			Net.call_all(world, "fx_text", [position + Vector3.UP * 2.2, "Fim do duelo", Color(1, 0.85, 0.3)])
		elif _duel_mark <= 0:
			_duel_mark = 1.0
			Net.call_all(world, "fx_named", ["desafio_marca", _duel_target.position, 1.0, Color(1, 0.8, 0.2, 0.8), 1.0])
	aura = 3 if _duel_time > 0 else (1 if _buffed > 0 or _copia > 0.0 or _na_tinta or (kind == "curador" and not _helpers.is_empty()) else (2 if _fed > 0 else 0))

## Marca no chão que explode depois de um tempo (prato, pão).
func _add_mark(pos: Vector3, delay: float, raio: float, dmg: float, warn: String, boom: String, color: Color, slow := 0.0, banquete := false, limite := 0) -> void:
	pos.y = world.ground_y(pos) # no alto do morro a marca fica no chão do morro
	var m := [pos, delay, raio, dmg, boom, color, slow]
	if banquete:
		m.append(true)
		if limite > 0:
			m.append(limite)
	_marks.append(m)
	Net.call_all(world, "fx_named", [warn, pos, raio, Color(color.r, color.g, color.b, 0.5), delay])

func _foods_near(reach: float) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for f in get_tree().get_nodes_in_group("food"):
		var d: float = f.position.distance_to(position)
		if d < best_d and world.has_line_of_sight(position, f.position):
			best = f
			best_d = d
	return best

## Pega/come a comida se estiver em cima dela.
func _try_grab_food() -> bool:
	if not is_instance_valid(_food) or _food.position.distance_to(position) > PEGAR_COMIDA:
		return false
	var food_kind: String = _food.kind
	var spot: Vector3 = _food.position
	_food.queue_free()
	_food = null
	match kind:
		"catador":
			_sack = food_kind
			_flee = 99.0
			Net.call_all(world, "fx_text", [spot + Vector3.UP * 1.5, "Pegou a comida!", Color(1, 0.6, 0.3)])
			Net.call_all(world, "fx_named", ["catador_pega", spot, 1.0, Color(1, 0.6, 0.3, 0.8), 0.4])
		"faminto":
			_fed = FOME_TEMPO
			_start_windup("furia", 0.65)
			Net.call_all(world, "fx_text", [spot + Vector3.UP * 1.8, "FÚRIA DA FOME!", Color(1, 0.45, 0.1)])
			Net.call_all(world, "fx_named", ["faminto_come", spot, 1.4, Color(1, 0.5, 0.1, 0.8), 0.65])
		_:
			hp = min(max_hp, hp + max_hp * 0.25) # Gladiador ferido se recupera comendo
			Net.call_all(world, "fx_text", [spot + Vector3.UP * 2.2, "+%d" % int(max_hp * 0.25), Color(0.5, 1, 0.4)])
			Net.call_all(world, "fx_named", ["faminto_come", spot, 1.6, Color(0.5, 1, 0.3, 0.8), 0.5])
	return true

## Movimento próprio (procurar comida, fugir com o saco). Devolve null pra seguir o normal.
func _island_move():
	var hungry: bool = (kind == "catador" and _sack == "") or (kind == "faminto" and _fed <= 0) \
		or (kind == "gladiador" and hp < max_hp * 0.5)
	if hungry:
		if not is_instance_valid(_food) or _food.is_queued_for_deletion():
			_food = _foods_near(COMIDA_ALCANCE + (3.0 if kind == "gladiador" else 0.0))
		if is_instance_valid(_food):
			# Faminto só larga a luta se a comida estiver mais perto que o jogador
			if kind != "faminto" or not is_instance_valid(_target) \
					or _food.position.distance_to(position) < _target.position.distance_to(position):
				if _try_grab_food():
					return Vector3.ZERO
				var to: Vector3 = _food.position - position
				to.y = 0
				rotation.y = atan2(-to.x, -to.z)
				state = State.CHASE
				return to.normalized()
	if _sack != "" and _flee > 0:
		# foge do jogador mais perto com a comida
		var near: Node3D = null
		var near_d := 12.0
		for p in get_tree().get_nodes_in_group("players"):
			if not p.downed and p.position.distance_to(position) < near_d:
				near = p
				near_d = p.position.distance_to(position)
		if near:
			var away: Vector3 = position - near.position
			away.y = 0
			rotation.y = atan2(-away.x, -away.z)
			state = State.CHASE
			return away.normalized()
		return Vector3.ZERO
	return null

## Mímico parado fingindo ser baú (com uma maçã de isca na frente).
func _disguise_tick() -> void:
	velocity = Vector3.ZERO
	if not _bait_done and stats.get("moldura", false):
		_bait_done = true # a Moldura não usa isca: fica pendurada fingindo ser um quadro
	if not _bait_done:
		_bait_done = true
		# uma isca só por ponto: o Mímico que dorme e acorda de novo não deixa outra maçã
		var sp = get_meta("spot") if has_meta("spot") else null
		if sp == null or not sp.get("isca", false):
			if sp != null:
				sp["isca"] = true
			var spot := position - global_transform.basis.z * 1.5
			var cell := Vector2i(floori(spot.x / world.CELL), floori(spot.z / world.CELL))
			if world._cell_at(cell.x, cell.y) != "#":
				world.spawn_pickup("maca", spot)
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed and not p.invisible and p.position.distance_to(position) <= 3.2:
			_reveal(p)
			return

func _reveal(p: Node3D) -> void:
	disguised = false
	aggro = true
	if stats.get("moldura", false):
		_moldura_revela(p)
		return
	if p:
		_target = p
	var to: Vector3 = (p.position if p else position + Vector3.FORWARD) - position
	to.y = 0
	if to.length() > 0.1:
		rotation.y = atan2(-to.x, -to.z)
	_start_windup("mordida", 0.45)
	Net.call_all(world, "fx_named", ["mimico_revela", position, 1.8, Color(0.95, 0.3, 0.3, 0.8), 0.45])
	Net.call_all(world, "fx_text", [position + Vector3.UP * 1.8, "ERA UM MÍMICO!", Color(1, 0.35, 0.3)])

func _hit_guard(damage: float) -> void:
	_guard -= damage
	if _guard <= 0:
		_guard_broken = GUARDA_QUEBRADA * (0.7 if enraged else 1.0)
		_stun = max(_stun, 0.8 if is_boss() else 1.2)
		state = State.IDLE
		Net.call_all(world, "fx_text", [position + Vector3.UP * 2.2, "GUARDA QUEBRADA!", Color(1, 0.85, 0.3)])
		Net.call_all(world, "fx_named", ["guarda_quebra", position, 1.8, Color(1, 0.8, 0.3, 0.9), 0.5])

## Começa os ataques especiais dos monstros da ilha. Devolve true se começou um.
func _island_special(dist: float, dir: Vector3) -> bool:
	match kind:
		"catador":
			if _sack == "" and not is_instance_valid(_food) and dist > 3.0 and dist < 7.0 and randf() < 0.035:
				_dash_dir = dir # investe no jogador (e passa a mão no que achar)
				_start_windup("investida", 0.4)
				Net.call_all(self, "_fx_dash_line", [dir, 11.0 * 0.5 + 0.5, 0.6, 0.4])
				return true
			if _sack == "" and is_instance_valid(_food):
				var to: Vector3 = _food.position - position
				to.y = 0
				if to.length() > 3.0 and to.length() < 8.0 and randf() < 0.06:
					_dash_dir = to.normalized()
					_start_windup("investida", 0.33)
					Net.call_all(self, "_fx_dash_line", [_dash_dir, to.length() + 0.5, 0.6, 0.33])
					return true
		"ladrao":
			if _sack == "" and dist > 2.0 and dist < 5.5 and randf() < 0.05:
				_dash_dir = dir
				_start_windup("roubar", 0.4)
				Net.call_all(self, "_fx_dash_line", [dir, 12.0 * 0.32 + 1.0, 0.7, 0.4])
				return true
		"cozinheiro":
			if dist <= stats["range"] and randf() < 0.35:
				_start_windup("chuva", 0.82)
				Net.call_all(world, "fx_named", ["cozinheiro_chuva", position, 1.6, Color(1, 0.9, 0.8, 0.7), _windup])
				return true
		"dono_despensa":
			return _mestre_special(dist, dir)
		"mestre_competicoes":
			return _competicoes_special(dist, dir)
		"clone_devorador":
			return _clone_special(dist, dir)
		"rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador", "curador":
			return _rascunho_special(dist, dir)
		"sentinela":
			if dist > 2.2 and dist < 5.5 and randf() < 0.05:
				_dash_dir = dir
				_start_windup("estocada", 0.7) # Estocada de Guarda, com aviso
				Net.call_all(self, "_fx_dash_line", [dir, 12.0 * 0.28 + 1.2, 0.8, 0.7])
				return true
		"escudeiro", "campeao_coliseu":
			if kind == "campeao_coliseu" and dist > 4.5 and dist < 11.0 and randf() < 0.05:
				_dash_dir = dir
				_start_windup("investida", 0.8)
				Net.call_all(self, "_fx_dash_line", [dir, 12.0 * 0.6 + 1.5, 1.6, 0.8])
				return true
			if dist < 6.0 and randf() < (0.03 if kind == "escudeiro" else 0.02):
				_start_windup("escudo", MURALHA_TEMPO) # Muralha: protege a frente por alguns segundos
				Net.call_all(world, "fx_text", [position + Vector3.UP * 2.6, "MURALHA! Ataque pelos lados!", Color(0.6, 0.9, 1.0)])
				return true
		"garcom":
			var hurt := _wounded_ally()
			if hurt and randf() < 0.08:
				_heal_target = hurt
				_start_windup("cura", 1.2) # interrompível: bata nele enquanto serve
				Net.call_all(world, "fx_named", ["cultista_cura", hurt.position, 1.6, Color(0.5, 1.0, 0.6, 0.7), _windup])
				return true
		"guardiao_despensa":
			if _guard_broken <= 0 and dist > 3.0 and dist < 7.5 and randf() < (0.3 if is_boss() else 0.04):
				_dash_dir = dir
				_start_windup("bloquear", 0.75)
				Net.call_all(self, "_fx_dash_line", [dir, 10.0 * 0.45 + 1.5, 1.6 if is_boss() else 1.0, 0.75])
				return true
			if is_boss() and dist > stats["slam_radius"] * 0.85 and randf() < 0.5:
				_start_windup("chuva", 0.8)
				Net.call_all(world, "fx_named", ["cozinheiro_chuva", position, 2.2, Color(1, 0.9, 0.8, 0.7), _windup])
				return true
		"corredor":
			if dist > 3.0 and dist < 8.0 and randf() < 0.05:
				_dash_dir = dir
				_start_windup("investida", 0.45)
				Net.call_all(self, "_fx_dash_line", [dir, 14.0 * 0.4 + 1.0, 0.8, 0.45])
				return true
		"armadilhador":
			if _traps.size() < ARMADILHA_MAX and dist <= stats["range"] and randf() < 0.05 and is_instance_valid(_target):
				_leap_to = Vector3(_target.position.x, 0, _target.position.z)
				_start_windup("armadilha", 0.66)
				Net.call_all(world, "fx_named", ["armadilha_aviso", _leap_to, ARMADILHA_RAIO, Color(0.9, 0.5, 0.2, 0.6), _windup])
				return true
		"desafiador":
			if _duel_time <= 0 and dist <= 8.0 and randf() < 0.04 and is_instance_valid(_target) and not _target.is_in_group("allies"):
				_start_windup("desafio", 0.73)
				Net.call_all(world, "fx_named", ["desafio_inicio", position, 1.6, Color(1, 0.8, 0.2, 0.8), _windup])
				return true
		"apoiador":
			if _buffed <= 0 and randf() < 0.05:
				var friends := 0
				for e in get_tree().get_nodes_in_group("enemies"):
					if e != self and e.is_alive() and e.position.distance_to(position) <= INCENTIVO_RAIO:
						friends += 1
				if friends > 0:
					_start_windup("incentivo", 0.85)
					Net.call_all(world, "fx_named", ["apoiador_incentivo_aviso", position, INCENTIVO_RAIO, Color(0.75, 0.35, 1, 0.4), _windup])
					return true
		"atirador":
			if dist <= stats["range"]:
				_dash_dir = dir
				_start_windup("flecha", stats["windup"])
				Net.call_all(self, "_fx_line", [dir, stats["range"], 0.25, _windup, Color(0.6, 1, 0.2, 0.35), false])
				return true
		"campeao", "campeao_arena":
			var roll := randf()
			if dist <= SUPREMO_RAIO and roll < (0.45 if enraged else (0.12 if kind == "campeao_arena" else 0.3)):
				_supremos = 2 if enraged else 1
				_start_windup("supremo", 0.93)
				Net.call_all(world, "fx_named", ["campeao_supremo_aviso", position, SUPREMO_RAIO, Color(1, 0.2, 0.1, 0.5), _windup])
				return true
			if dist > 5.0 and roll < (0.08 if kind == "campeao_arena" else 0.6):
				_dash_dir = dir
				_start_windup("investida", 0.8)
				Net.call_all(self, "_fx_dash_line", [dir, BOSS_CHARGE_SPEED * BOSS_CHARGE_TIME + 1.5, 2.0, _windup])
				return true
	return false

## Resolve os ataques dos monstros da ilha. Devolve true se tratou.
func _island_attack() -> bool:
	if not (kind in ISLAND_KINDS):
		return false
	if kind in RASCUNHO_KINDS and _rascunho_attack():
		return true
	match attack_name:
		"investida":
			if kind == "catador":
				var length := 5.5
				if is_instance_valid(_food):
					length = _food.position.distance_to(position)
				_start_dash(11.0, clampf(length / 11.0, 0.15, 0.7), stats["damage"])
			elif kind == "corredor":
				_start_dash(14.0, 0.4, stats["damage"] + 1.0)
				_combo = 2 # depois da investida emenda golpes rápidos
			elif kind == "campeao_arena":
				_start_dash(11.0, 0.6, stats["damage"] * 2.0) # elite: investida mais curta que a do chefe antigo
			elif kind == "campeao_coliseu":
				_start_dash(12.0, 0.6, CAMPEAO_COLISEU_INVESTIDA)
			elif kind == "clone_devorador":
				_start_dash(15.0, 0.9, 5.0) # Investida Competitiva: 5 de dano; depois demora pra se virar
			else:
				_start_dash(BOSS_CHARGE_SPEED * (1.15 if enraged else 1.0), BOSS_CHARGE_TIME, BOSS_CHARGE_DAMAGE + 2.0)
			return true
		"roubar":
			_start_dash(12.0, 0.32, stats["damage"])
			_attack_cd = stats["cooldown"] + 1.0
			return true
		"bloquear":
			_start_dash(10.0, 0.45, stats["damage"])
			return true
		"furia":
			return true # o Faminto termina de comer
		"chuva":
			if stats.get("mestre", false):
				_banquet_rain()
			else:
				_plate_rain()
			return true
		"pancada":
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and Vector2(p.position.x - _leap_to.x, p.position.z - _leap_to.z).length() <= PANCADA_RAIO + 0.35:
					_hurt(p, PANCADA_DANO)
			for a in get_tree().get_nodes_in_group("allies"):
				if a.targetable() and a.position.distance_to(_leap_to) <= PANCADA_RAIO:
					a.take_damage_host(PANCADA_DANO)
			Net.call_all(world, "fx_named", ["mestre_pancada", _leap_to, PANCADA_RAIO, Color(1, 0.8, 0.45, 0.95), 0.55])
			Net.call_all(world, "shake", [0.45, _leap_to])
			# a panela fica presa no chão: hora de bater (na Fúria do Celeiro, mais tempo)
			_stun = PANCADA_EXPOSTO * (1.8 if enraged else 1.0)
			Net.call_all(world, "fx_text", [position + Vector3.UP * 3.2, "EXPOSTO!", Color(1, 0.9, 0.3)])
			return true
		"escudo":
			_arc_hit(2.4, float(stats["damage"]) * 0.5) # baixa o escudo empurrando quem ficou na frente
			_attack_cd = 0.5
			return true
		"invocar":
			var n := mini(REFORCO_VIVOS - _helpers.size(), REFORCO_TOTAL - _reforcos)
			for i in n:
				var tipo: String = REFORCO_TIPOS[(_reforcos + i) % REFORCO_TIPOS.size()]
				var spot := position + Vector3.FORWARD.rotated(Vector3.UP, rotation.y + PI * 0.5 + PI * i) * (radius + 2.2)
				var cell := Vector2i(floori(spot.x / world.CELL), floori(spot.z / world.CELL))
				if "#WPT|X~".contains(world._cell_at(cell.x, cell.y)):
					spot = position - global_transform.basis.z * (radius + 1.5)
				var child = world.spawn_enemy(tipo, spot, 1.0, {"surge": true})
				if child:
					child.aggro = true
					_helpers.append(child)
					Net.call_all(world, "fx_named", ["mestre_reforco", spot, 1.2, Color(1, 0.75, 0.4, 0.8), 0.5])
			_reforcos += n
			_reforco_cd = 13.0 if not enraged else 10.0
			Net.call_all(world, "fx_text", [position + Vector3.UP * 3.4, "REFORÇO DA COZINHA!", Color(1, 0.75, 0.35)])
			return true
		"barrigada", "vortice", "desafio_campeao", "fome_absoluta", "marca_rival", "roubo", "finta", "finta_real", "chuva_trofeus", \
				"fome_evoluida", "mandibula", "ruptura", "banquete_explosivo", "digestao", "fome_final", "soco_clone":
			_clone_attack(attack_name)
			return true
		"estocada":
			_start_dash(12.0, 0.28, ESTOCADA_DANO)
			return true
		"corte":
			_arc_hit(stats["arco"], CORTE_DANO)
			Net.call_all(world, "shake", [0.2, position])
			return true
		"panela":
			if is_instance_valid(_target):
				var to: Vector3 = _target.position
				_add_mark(to, 0.9, 1.5, 2.0, "pao_aviso", "pao_explosao", Color(1, 0.45, 0.1))
				_add_mark(to, 1.9, 1.5, 1.0, "pao_aviso", "pao_explosao", Color(1, 0.35, 0.05)) # brasa: 1 por segundo, até 2 s
				_add_mark(to, 2.9, 1.5, 1.0, "pao_aviso", "pao_explosao", Color(1, 0.35, 0.05))
				Net.call_all(world, "lob_fx", [position + Vector3.UP * 1.6, to, 0.9, "lanterna", Color(1, 0.5, 0.15)])
			return true
		"disparo":
			if is_instance_valid(_target):
				_add_mark(_target.position, 1.0, 1.1, DISPARO_DANO, "desafio_marca", "pao_explosao", Color(1, 0.2, 0.15))
				Net.call_all(world, "lob_fx", [position + Vector3.UP * 1.8, _target.position, 1.0, "flecha", Color(1, 0.3, 0.2)])
			return true
		"cura":
			_heal_ally()
			return true
		"sequencia":
			_arc_hit(stats["range"], SEQ_DANO)
			Net.call_all(world, "fx_named", ["campeao_supremo", position - global_transform.basis.z * 1.6, 1.6, Color(0.8, 0.5, 1.0, 0.8), 0.25])
			for i in [1, 2]:
				get_tree().create_timer(0.62 * i).timeout.connect(func(): # depois da invencibilidade do herói (0,5 s)
					if is_alive() and is_inside_tree() and _stun <= 0:
						if is_instance_valid(_target): # avança atrás do herói empurrado pelo golpe
							var to_t: Vector3 = _target.position - position
							to_t.y = 0
							if to_t.length() > 1.6:
								rotation.y = atan2(-to_t.x, -to_t.z)
								position += to_t.normalized() * minf(1.2, to_t.length() - 1.4)
						_arc_hit(stats["range"], SEQ_DANO)
						Net.call_all(world, "fx_named", ["campeao_supremo", position - global_transform.basis.z * 1.6, 1.6, Color(0.8, 0.5, 1.0, 0.8), 0.25]))
			return true
		"armadilha_arena":
			return true # as marcas já foram postas no aviso; explodem sozinhas
		"golpe_gladiador":
			_arc_hit(GLADIADOR_RAIO, GLADIADOR_DANO)
			Net.call_all(world, "fx_named", ["mestre_pancada", position - global_transform.basis.z * 2.0, GLADIADOR_RAIO, Color(0.85, 0.5, 1.0, 0.95), 0.55])
			Net.call_all(world, "shake", [0.45, position])
			_stun = 0.9 * (0.7 if enraged else 1.0) # a espada fica cravada: hora de bater
			Net.call_all(world, "fx_text", [position + Vector3.UP * 4.6, "EXPOSTO!", Color(1, 0.9, 0.3)])
			return true
		"grito":
			var n := mini(REFORCO_VIVOS - _helpers.size(), GRITO_TOTAL - _reforcos)
			for i in n:
				var tipo: String = GRITO_TIPOS[(_reforcos + i) % GRITO_TIPOS.size()]
				var spot := position + Vector3.FORWARD.rotated(Vector3.UP, rotation.y + PI * 0.5 + PI * i) * (radius + 2.4)
				var cell := Vector2i(floori(spot.x / world.CELL), floori(spot.z / world.CELL))
				if "#WPT|X~".contains(world._cell_at(cell.x, cell.y)):
					spot = position - global_transform.basis.z * (radius + 1.5)
				var child = world.spawn_enemy(tipo, spot, 1.0, {"surge": true})
				if child:
					child.aggro = true
					_helpers.append(child)
					Net.call_all(world, "fx_named", ["apoiador_incentivo", spot, 1.4, Color(0.75, 0.35, 1, 0.8), 0.5])
			_reforcos += n
			_reforco_cd = 14.0
			Net.call_all(world, "fx_text", [position + Vector3.UP * 4.8, "GRITO DE INCENTIVO!", Color(0.85, 0.55, 1.0)])
			return true
		"desafio_mestre":
			_rush_t = DESAFIO_MESTRE
			_attack_cd = 0.2
			Net.call_all(world, "fx_text", [position + Vector3.UP * 4.8, "DESAFIO DO MESTRE!", Color(1, 0.8, 0.3)])
			Net.call_all(world, "fx_named", ["desafio_inicio", position, 3.0, Color(1, 0.8, 0.2, 0.8), 0.6])
			return true
		"armadilha":
			_traps.append([_leap_to, ARMADILHA_TEMPO])
			Net.call_all(world, "add_zone", ["espinhos", _leap_to, ARMADILHA_RAIO, ARMADILHA_TEMPO, 1.0])
			return true
		"desafio":
			if is_instance_valid(_target) and _valid_target(_target) and not _target.is_in_group("allies"):
				_duel_target = _target
				_duel_time = DUELO_TEMPO
				_duel_hp = hp
				_duel_mark = 0.0
				Net.call_peer(_target, _target.peer_id, "host_toast", ["O Desafiador te chamou pro DUELO! Ele fica mais forte contra você."])
				Net.call_all(world, "fx_text", [position + Vector3.UP * 2.2, "DUELO!", Color(1, 0.85, 0.3)])
			return true
		"incentivo":
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.is_alive() and e.position.distance_to(position) <= INCENTIVO_RAIO and not e.is_boss():
					e._buffed = INCENTIVO_TEMPO
			Net.call_all(world, "fx_named", ["apoiador_incentivo", position, INCENTIVO_RAIO, Color(0.75, 0.35, 1, 0.6), 0.6])
			Net.call_all(world, "fx_text", [position + Vector3.UP * 2.0, "INCENTIVO!", Color(0.8, 0.5, 1)])
			return true
		"flecha":
			world.spawn_projectile(position + Vector3(0, 1.2, 0) + _dash_dir * 0.6, _dash_dir, stats["damage"] * dano_mult, "veneno")
			return true
		"supremo":
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and p.position.distance_to(position) <= SUPREMO_RAIO + 0.4:
					_hurt(p, stats["damage"] * 1.3)
			for a in get_tree().get_nodes_in_group("allies"):
				if a.targetable() and a.position.distance_to(position) <= SUPREMO_RAIO + 0.4:
					a.take_damage_host(stats["damage"])
			Net.call_all(world, "fx_named", ["campeao_supremo", position, SUPREMO_RAIO, Color(1, 0.75, 0.2, 0.9), 0.5])
			_supremos -= 1
			if _supremos > 0:
				_start_windup("supremo", 0.5) # fúria: gira de novo
			else:
				_stun = CANSADO_TEMPO # cansou: hora de bater!
				Net.call_all(world, "fx_text", [position + Vector3.UP * 3.0, "CANSADO!", Color(1, 0.9, 0.3)])
			return true
		"arremesso":
			if is_instance_valid(_target):
				var to: Vector3 = _target.position
				_add_mark(to, 0.9, PAO_RAIO, stats["damage"], "pao_aviso", "pao_explosao", Color(1, 0.75, 0.35))
				Net.call_all(world, "lob_fx", [position + Vector3.UP * 1.6, to, 0.9, "pao", Color(0.95, 0.7, 0.35)])
			return true
		"mordida":
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and p.position.distance_to(position) <= stats["range"] + 1.3: # bote da tampa
					_hurt(p, stats["damage"])
			return true
		"golpe":
			if stats.has("arco"):
				_arc_hit(stats["arco"], stats["damage"])
				return true
	# golpe comum (corpo a corpo) ou tiro
	if stats.has("tiro") or stats.has("keep_distance"):
		if is_instance_valid(_target):
			var d := (_target.position - position)
			d.y = 0
			d = d.normalized()
			world.spawn_projectile(position + Vector3(0, 1.1, 0) + d * (radius + 0.3), d, _out(stats["damage"]), stats.get("tiro", "flecha"))
		return true
	if stats.has("arco"):
		_arc_hit(stats["arco"], stats["damage"])
	elif stats.has("slam_radius") and attack_name == "pisao":
		return false # pisão normal (_slam)
	elif is_instance_valid(_target) and _valid_target(_target) \
			and _target.position.distance_to(position) <= stats["range"] + 0.9:
		_hurt(_target, stats["damage"])
	if _combo > 0:
		_combo -= 1
		_attack_cd *= 0.35 # Corredor: golpes curtos emendados
	return true

## Golpe em arco na frente (Gladiador, Campeão).
func _arc_hit(reach: float, dmg: float) -> void:
	var forward := -global_transform.basis.z
	for p in get_tree().get_nodes_in_group("players"):
		var to: Vector3 = p.position - position
		to.y = 0
		if not p.downed and to.length() <= reach + 0.4 and (to.length() < 0.8 or forward.dot(to.normalized()) > -0.2):
			_hurt(p, dmg)
	for a in get_tree().get_nodes_in_group("allies"):
		if a.targetable() and a.position.distance_to(position) <= reach:
			a.take_damage_host(dmg)

## Chuva de Pratos: marcas em volta dos jogadores, caindo uma depois da outra.
func _plate_rain() -> void:
	var spots: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed and p.position.distance_to(position) < 16.0:
			spots.append(Vector3(p.position.x, 0, p.position.z))
	if spots.is_empty() and is_instance_valid(_target):
		spots.append(_target.position)
	var center: Vector3 = spots[0] if not spots.is_empty() else position
	var extra := (4 if enraged else 3) if is_boss() else 2
	for i in extra:
		spots.append(center + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5)))
	for i in spots.size():
		var delay := 0.7 + 0.22 * i
		_add_mark(spots[i], delay, PRATO_RAIO, PRATO_DANO if is_boss() else float(stats["damage"]), "prato_aviso", "prato_quebra", Color(1, 0.95, 0.85))
		Net.call_all(world, "lob_fx", [position + Vector3.UP * 2.0, spots[i], delay, "prato", Color(1, 1, 0.95)])
	# Refeição falsa: às vezes sobra um hambúrguer que machuca quem pegar
	if randf() < 0.4 and spots.size() > 1:
		var fake: Vector3 = spots[spots.size() - 1]
		var cell := Vector2i(floori(fake.x / world.CELL), floori(fake.z / world.CELL))
		if world._cell_at(cell.x, cell.y) != "#":
			world.spawn_pickup("falsa", fake)

## Mestre da Despensa: escolhe entre Reforço, Pancada, Escudo e Chuva do Banquete. Senão, golpe básico.
func _mestre_special(dist: float, dir: Vector3) -> bool:
	if _reforco_cd <= 0 and _reforcos < REFORCO_TOTAL and _helpers.size() < REFORCO_VIVOS:
		_start_windup("invocar", 0.9)
		Net.call_all(world, "fx_named", ["mestre_reforco_aviso", position, 2.2, Color(1, 0.7, 0.3, 0.6), _windup])
		return true
	var roll := randf()
	if dist <= PANCADA_RAIO + 1.2 and roll < 0.5:
		_leap_to = position + dir * 1.7
		_leap_to.y = world.ground_y(_leap_to)
		_start_windup("pancada", 1.0)
		Net.call_all(world, "fx_named", ["chefe_aviso", _leap_to, PANCADA_RAIO, Color(1, 0.15, 0.1, 0.55), _windup])
		return true
	if _escudo_cd <= 0 and roll < 0.75:
		_escudo_cd = 9.0
		_start_windup("escudo", ESCUDO_TEMPO / (0.8 if enraged else 1.0)) # a fúria não encurta o escudo
		Net.call_all(world, "fx_text", [position + Vector3.UP * 3.4, "ESCUDO DA DESPENSA! Ataque pelos lados!", Color(0.6, 0.9, 1.0)])
		Net.call_all(world, "fx_named", ["mestre_escudo", position - global_transform.basis.z * 1.2, 1.4, Color(0.6, 0.85, 1.0, 0.6), 0.6])
		return true
	if dist > 3.2 and _chuva_cd <= 0:
		_chuva_cd = 6.5 if not enraged else 4.5
		_start_windup("chuva", 0.8)
		Net.call_all(world, "fx_named", ["cozinheiro_chuva", position, 2.4, Color(1, 0.9, 0.8, 0.7), _windup])
		return true
	return false

# ======================================================================
# Clone do Devorador — boss final (3 fases, uma barra só)
# ======================================================================

## Vida trava no limite da fase (um golpe não pula a fase); na transição ele não toma dano.
func _clone_limita(amount: float) -> float:
	if _trans_t > 0:
		return 0.0
	if fase <= CLONE_FASES.size():
		var limite: float = max_hp * float(CLONE_FASES[fase - 1])
		if hp - amount <= limite:
			amount = maxf(0.0, hp - limite)
			_clone_transicao.call_deferred()
	return amount

func _clone_transicao() -> void:
	if _trans_t > 0 or fase > CLONE_FASES.size():
		return
	fase += 1
	_trans_t = CLONE_TRANSICAO
	_ult_usada = false
	_fase_t = 0.0
	_cd.clear()
	_marca_t = 0.0
	_vortex.clear()
	_ondas.clear()
	_marks.clear()
	state = State.IDLE
	charging = false
	_dash_time = 0.0
	_stun = CLONE_TRANSICAO
	var txt := "O CAMPEÃO TIRA A COROA... É UMA CÓPIA DO DEVORADOR!" if fase == 2 else "O CLONE PERDE O CONTROLE: O GLUTÃO ABSOLUTO!"
	Net.call_all(world, "show_toast", [txt, 3.5])
	Net.call_all(self, "_clone_visual", [fase])
	Net.call_all(world, "fx_named", ["chefe_furia", position, 5.0, Color(0.8, 0.2, 1.0, 0.8) if fase == 2 else Color(1, 0.15, 0.1, 0.8), 0.9])
	Net.call_all(world, "shake", [0.6, position])
	if fase == 2:
		_spawn_provisoes()
	enraged = fase == 3

## Visual de cada fase: 1 armadura + coroa + óculos; 2 sem armadura (é o Devorador!); 3 a barriga brilha e ele cresce.
const CLONE_ESCONDIDOS := ["Revelado", "RevD", "RevE", "RevMaoD", "RevMaoE", "RevTronco", "BarrigaBrilho", "Rachaduras", "RachD", "RachE"]
@rpc("authority", "reliable")
func _clone_visual(f: int) -> void:
	fase = f
	if _slot == null or not _slot.has_model():
		return
	var m: Node3D = _slot.model
	# fase 1: parece o Devorador (vestido de campeão); fase 2: a cópia aparece; fase 3: a fome toma conta
	for nome in ["Armadura", "Coroa", "Ombreiras", "Capa", "Oculos", "Disfarce"]:
		var n := m.find_child(nome, true, false) as Node3D
		if n:
			n.visible = f == 1
	for nome in ["Revelado", "RevD", "RevE", "RevMaoD", "RevMaoE", "RevTronco"]:
		var n := m.find_child(nome, true, false) as Node3D
		if n:
			n.visible = f >= 2
	for nome in ["BarrigaBrilho", "Rachaduras", "RachD", "RachE"]:
		var n := m.find_child(nome, true, false) as Node3D
		if n:
			n.visible = f == 3
	if f >= 2 and Fx.ligado:
		Fx.burst("fumaca", position + Vector3.UP * 4.0, Color(0.5, 0.35, 0.6, 0.6), 3.0)
		Fx.burst("brilho", position + Vector3.UP * 5.0, Color(1, 0.3, 0.55), 3.0)
	if f == 3:
		create_tween().tween_property(m, "scale", m.scale * 1.15, 1.2).set_trans(Tween.TRANS_ELASTIC)
	if world and world.has_method("arena_tingida") and multiplayer.is_server():
		Net.call_all(world, "arena_tingida", [f == 3])

## A barrigada do Clone: o mesmo som da Barrigada do Devorador, bem mais grave (ele é gigante).
@rpc("authority", "reliable")
func _som_barrigada() -> void:
	Som.play("barrigada", position, 1.4, 0.03, 0.7)

## Roubo de Provisões: duas provisões aparecem na arena na fase 2 (pegue antes dele!).
func _spawn_provisoes() -> void:
	for i in 2:
		var p := position + Vector3.FORWARD.rotated(Vector3.UP, PI * i + 0.8) * 9.0
		var cell := Vector2i(floori(p.x / world.CELL), floori(p.z / world.CELL))
		if world._cell_at(cell.x, cell.y) in ["#", "P", "W"]:
			p = position + Vector3(4.0 - 8.0 * i, 0, 3.0)
		world.spawn_pickup("pizza", p)

func _clone_tick(delta: float) -> void:
	for k in _cd.keys():
		_cd[k] = float(_cd[k]) - delta
	if _trans_t > 0:
		_trans_t -= delta
		return
	_fase_t += delta
	# marca (Desafio do Campeão / Marca do Rival)
	if _marca_t > 0:
		_marca_t -= delta
		if is_instance_valid(_marca_alvo):
			_target = _marca_alvo
			if int(_marca_t * 2.0) != int((_marca_t + delta) * 2.0):
				Net.call_all(world, "fx_named", ["desafio_marca", _marca_alvo.position, 1.0, Color(1, 0.25, 0.2, 0.85), 0.5])
		if _marca_t <= 0 and _marca_golpe and is_instance_valid(_marca_alvo) and not _marca_alvo.downed and _stun <= 0:
			_marca_golpe = false # o golpe anunciado: salta no marcado (5 se acertar)
			_leap_to = Vector3(_marca_alvo.position.x, 0, _marca_alvo.position.z)
			_leap_to.y = world.ground_y(_leap_to)
			_start_windup("barrigada", 0.8)
			_cd["barrigada"] = maxf(float(_cd.get("barrigada", 0.0)), 4.0)
			Net.call_all(world, "fx_named", ["chefe_aviso", _leap_to, 2.4, Color(1, 0.15, 0.1, 0.55), _windup])
	# vórtices: puxam devagar e machucam quem fica (máx. 3 por personagem)
	for v in _vortex:
		v[1] -= delta
		v[4] -= delta
		var pux := 2.2 if v[3] > 0 else 3.4
		for p in get_tree().get_nodes_in_group("players"):
			if p.downed:
				continue
			var to: Vector3 = v[0] - p.position
			to.y = 0
			if to.length() <= v[2] and to.length() > 0.4 and int(v[1] * 8.0) != int((v[1] + delta) * 8.0):
				Net.call_peer(p, p.peer_id, "vortex_pull", [v[0], pux])
				if v[4] <= 0 and v[3] > 0 and int(v[5].get(p.peer_id, 0)) < 3:
					v[5][p.peer_id] = int(v[5].get(p.peer_id, 0)) + 1
					_hurt(p, v[3])
		if v[4] <= 0:
			v[4] = 1.0
		if v[1] <= 0 and v.size() > 6: # Fome Absoluta Evoluída: depois de puxar, explode
			_burst(v[0], v[6], 8.0, 0.0)
			_stun = 3.0
			Net.call_all(world, "fx_text", [position + Vector3.UP * 6.0, "VULNERÁVEL!", Color(1, 0.9, 0.3)])
	_vortex = _vortex.filter(func(v): return v[1] > 0)
	# ondas da ultimate final
	for o in _ondas:
		o[0] -= delta
		if o[0] <= 0:
			for p in get_tree().get_nodes_in_group("players"):
				var d: float = Vector2(p.position.x - o[4].x, p.position.z - o[4].z).length()
				if not p.downed and not p.rolling and d >= o[1] and d <= o[2]:
					_hurt(p, o[3])
			Net.call_all(world, "fx_named", ["mestre_pancada", o[4], o[2], Color(1, 0.3, 0.6, 0.95), 0.6])
			Net.call_all(world, "shake", [0.5, o[4]])
	_ondas = _ondas.filter(func(o): return o[0] > 0)

## Explosão em volta de um ponto (raio), com um furo no meio opcional.
func _burst(c: Vector3, raio: float, dmg: float, furo: float) -> void:
	for p in get_tree().get_nodes_in_group("players"):
		var d: float = Vector2(p.position.x - c.x, p.position.z - c.z).length()
		if not p.downed and not p.rolling and d <= raio + 0.3 and d >= furo:
			_hurt(p, dmg)
	for a in get_tree().get_nodes_in_group("allies"):
		if a.targetable() and a.position.distance_to(c) <= raio:
			a.take_damage_host(dmg)
	Net.call_all(world, "fx_named", ["mestre_pancada", c, raio, Color(0.9, 0.3, 1.0, 0.95), 0.6])
	Net.call_all(world, "shake", [0.5, c])

func _pronto(k: String) -> bool:
	return float(_cd.get(k, 0.0)) <= 0.0

func _clone_special(dist: float, dir: Vector3) -> bool:
	if _trans_t > 0 or _stun > 0:
		return false
	var alvo: Node3D = _target
	match fase:
		1:
			if not _ult_usada and _fase_t > 14.0 and hp < max_hp * 0.8:
				return _ult("fome_absoluta", 3.0)
			if _pronto("desafio_campeao") and is_instance_valid(alvo) and not alvo.is_in_group("allies"):
				_cd["desafio_campeao"] = 20.0
				_start_windup("desafio_campeao", 0.6)
				return true
			if _pronto("barrigada") and dist <= 11.0 and is_instance_valid(alvo):
				_cd["barrigada"] = 10.0
				_leap_to = Vector3(alvo.position.x, 0, alvo.position.z)
				_leap_to.y = world.ground_y(_leap_to)
				_start_windup("barrigada", 1.2)
				Net.call_all(world, "fx_named", ["chefe_aviso", _leap_to, 3.2, Color(1, 0.15, 0.1, 0.55), _windup])
				Net.call_all(world, "fx_text", [position + Vector3.UP * 6.0, "BARRIGADA SÍSMICA!", Color(1, 0.6, 0.3)])
				return true
			if _pronto("investida") and dist > 4.5:
				_cd["investida"] = 12.0
				_dash_dir = dir
				_start_windup("investida", 1.0)
				Net.call_all(self, "_fx_dash_line", [dir, 15.0 * 0.9 + 2.0, 3.0, _windup])
				return true
			if _pronto("vortice") and is_instance_valid(alvo):
				_cd["vortice"] = 16.0
				_leap_to = Vector3(alvo.position.x, 0, alvo.position.z)
				_start_windup("vortice", 1.0)
				Net.call_all(world, "fx_named", ["apoiador_incentivo_aviso", _leap_to, 3.5, Color(0.6, 0.2, 1.0, 0.55), _windup])
				return true
		2:
			if not _ult_usada and _fase_t > 12.0:
				return _ult("fome_evoluida", 1.2)
			if _roubos < 2 and _pronto("roubo"):
				var comida := _foods_near(30.0)
				if comida:
					_cd["roubo"] = 6.0
					_food = comida
					_start_windup("roubo", 0.8)
					Net.call_all(world, "fx_text", [position + Vector3.UP * 6.0, "ROUBO DE PROVISÕES! Pegue antes dele!", Color(1, 0.8, 0.3)])
					return true
			if _pronto("marca_rival") and is_instance_valid(alvo) and not alvo.is_in_group("allies"):
				_cd["marca_rival"] = 14.0
				_start_windup("marca_rival", 0.5)
				return true
			if _pronto("finta") and dist <= 5.0:
				_cd["finta"] = 12.0
				_finta_dir = dir.rotated(Vector3.UP, PI / 2.0 * (1.0 if randf() < 0.5 else -1.0))
				_start_windup("finta", 0.7)
				Net.call_all(world, "fx_named", ["gladiador_golpe", position + _finta_dir * 2.0, 3.2, Color(1, 0.9, 0.2, 0.45), _windup])
				return true
			if _pronto("chuva_trofeus"):
				_cd["chuva_trofeus"] = 15.0
				_start_windup("chuva_trofeus", 0.8)
				return true
		3:
			if not _ult_usada and _fase_t > 10.0:
				return _ult("fome_final", 3.0)
			if _pronto("digestao") and dist <= 6.0:
				_cd["digestao"] = 16.0
				_start_windup("digestao", 2.5) # a barriga brilha
				Net.call_all(world, "fx_named", ["chefe_aviso", position, 5.5, Color(1, 0.2, 0.6, 0.55), _windup])
				Net.call_all(world, "fx_text", [position + Vector3.UP * 7.0, "DIGESTÃO EXPLOSIVA! Corra!", Color(1, 0.4, 0.6)])
				return true
			if _pronto("mandibula") and dist <= 5.0:
				_cd["mandibula"] = 8.0
				_start_windup("mandibula", 0.9)
				Net.call_all(world, "fx_named", ["gladiador_golpe", position + dir * 2.0, 4.2, Color(1, 0.1, 0.1, 0.55), _windup])
				return true
			if _pronto("ruptura"):
				_cd["ruptura"] = 12.0
				_dash_dir = dir
				_start_windup("ruptura", 1.1)
				Net.call_all(self, "_fx_line", [dir, 16.0, 2.4, _windup, Color(1, 0.4, 0.1, 0.5), false])
				return true
			if _pronto("banquete_explosivo"):
				_cd["banquete_explosivo"] = 13.0
				_start_windup("banquete_explosivo", 0.7)
				return true
	if dist <= stats["range"] + 0.5:
		_start_windup("soco_clone", stats["windup"])
		Net.call_all(world, "fx_named", ["gladiador_golpe", position + dir * 1.5, stats["arco"], Color(1, 0.2, 0.1, 0.5), _windup])
		return true
	return false

## Ultimates: no máximo uma por fase, sempre bem avisadas e com regiões seguras.
func _ult(nome: String, aviso: float) -> bool:
	_ult_usada = true
	_start_windup(nome, aviso)
	_windup = aviso # a fúria não encurta o aviso da ultimate
	match nome:
		"fome_absoluta":
			# onda grande em volta; três círculos seguros marcados
			_safe_spots()
			Net.call_all(world, "fx_named", ["chefe_aviso", position, 11.0, Color(1, 0.1, 0.1, 0.4), aviso])
			Net.call_all(world, "show_toast", ["FOME ABSOLUTA! Entre num círculo dourado!", 3.0])
		"fome_evoluida":
			Net.call_all(world, "show_toast", ["FOME ABSOLUTA EVOLUÍDA! Fuja do vórtice antes da explosão!", 3.0])
		"fome_final":
			Net.call_all(world, "show_toast", ["FOME ABSOLUTA — FORMA FINAL! Duas ondas: fique longe, depois chegue perto!", 3.5])
			Net.call_all(world, "fx_named", ["chefe_aviso", position, 6.0, Color(1, 0.1, 0.4, 0.45), aviso])
	return true

var _seguros: Array = []
func _safe_spots() -> void:
	_seguros.clear()
	for i in 3:
		var p := position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + randf()) * 7.0
		p.y = world.ground_y(p)
		_seguros.append(p)
		Net.call_all(world, "fx_named", ["apoiador_incentivo_aviso", p, 2.2, Color(1, 0.85, 0.2, 0.7), 3.0])

func _clone_attack(nome: String) -> void:
	match nome:
		"soco_clone":
			_arc_hit(stats["arco"], stats["damage"])
			Net.call_all(world, "shake", [0.25, position])
		"barrigada":
			# salta e cai de barriga: 5 na área marcada, depois fica vulnerável
			var de := position
			position = Vector3(_leap_to.x, world.ground_y(_leap_to), _leap_to.z)
			Net.call_all(world, "lob_fx", [de + Vector3.UP * 3.0, position, 0.35, "poof", Color(0.6, 0.4, 0.3)])
			_burst(position, 3.2, 5.0, 0.0)
			Net.call_all(self, "_som_barrigada", [])
			_stun = 1.5
			Net.call_all(world, "fx_text", [position + Vector3.UP * 6.0, "VULNERÁVEL!", Color(1, 0.9, 0.3)])
		"vortice":
			_vortex.append([_leap_to, 3.0, 3.5, 1.0, 1.0, {}])
			Net.call_all(world, "fx_named", ["apoiador_incentivo", _leap_to, 3.5, Color(0.6, 0.2, 1.0, 0.8), 3.0])
		"desafio_campeao", "marca_rival":
			_marca_alvo = _target
			_marca_t = 5.0 if nome == "desafio_campeao" else 4.0
			_marca_golpe = nome == "marca_rival"
			var solo := get_tree().get_nodes_in_group("players").size() <= 1
			var txt := ("DESAFIO DO CAMPEÃO! " if nome == "desafio_campeao" else "MARCA DO RIVAL! ") + ("O próximo ataque vem em você!" if solo else "Ele escolheu um alvo!")
			Net.call_all(world, "fx_text", [position + Vector3.UP * 6.5, txt, Color(1, 0.3, 0.25)])
		"fome_absoluta":
			for p in get_tree().get_nodes_in_group("players"):
				if p.downed or p.rolling or p.position.distance_to(position) > 11.3:
					continue
				var salvo := _seguros.any(func(sp): return Vector2(p.position.x - sp.x, p.position.z - sp.z).length() <= 2.5)
				if not salvo:
					_hurt(p, 7.0)
			Net.call_all(world, "fx_named", ["mestre_pancada", position, 11.0, Color(1, 0.3, 0.2, 0.95), 0.7])
			Net.call_all(world, "shake", [0.7, position])
			_stun = 3.0
			Net.call_all(world, "fx_text", [position + Vector3.UP * 6.0, "VULNERÁVEL!", Color(1, 0.9, 0.3)])
		"roubo":
			if is_instance_valid(_food):
				var dest: Vector3 = _food.position
				Net.call_all(world, "lob_fx", [position + Vector3.UP * 3.0, dest, 0.4, "poof", Color(0.6, 0.4, 0.3)])
				position = Vector3(dest.x, world.ground_y(dest), dest.z) + (position - dest).normalized() * 1.5
				_food.queue_free()
				_food = null
				_roubos += 1
				var cura := 6.0 * max_hp / 600.0
				hp = minf(max_hp, hp + cura)
				Net.call_all(world, "fx_text", [position + Vector3.UP * 6.0, "+%d (comeu a provisão!)" % int(cura), Color(0.4, 1.0, 0.4)])
		"finta":
			# a direção falsa já foi mostrada: agora a real (pro herói)
			var real := -global_transform.basis.z
			if is_instance_valid(_target):
				real = (_target.position - position)
				real.y = 0
				real = real.normalized()
			_finta_dir = real
			rotation.y = atan2(-real.x, -real.z)
			_start_windup("finta_real", 0.6)
			Net.call_all(world, "fx_named", ["gladiador_golpe", position + real * 2.0, 3.2, Color(1, 0.1, 0.1, 0.6), 0.6])
			Net.call_all(world, "fx_text", [position + Vector3.UP * 6.0, "FINTA!", Color(1, 0.5, 0.3)])
		"finta_real":
			_arc_hit(3.4, 5.0)
			_stun = 1.0
		"chuva_trofeus":
			_rain_hits.clear()
			for p in get_tree().get_nodes_in_group("players"):
				if p.downed or p.position.distance_to(position) > 22.0:
					continue
				for i in 3:
					var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5))
					var t := Vector3(p.position.x, 0, p.position.z) + off
					_add_mark(t, 1.0 + 0.35 * i, 1.3, 3.0, "prato_aviso", "prato_quebra", Color(1, 0.85, 0.3), 0.0, true, 2)
					Net.call_all(world, "lob_fx", [position + Vector3.UP * 6.0, t, 1.0 + 0.35 * i, "prato", Color(1, 0.85, 0.3)])
		"fome_evoluida":
			_vortex.append([position, 2.0, 7.0, 0.0, 1.0, {}, 6.0]) # puxa 2 s (sem dano) e explode 8
			Net.call_all(world, "fx_named", ["chefe_aviso", position, 6.0, Color(0.8, 0.1, 1.0, 0.5), 2.0])
		"mandibula":
			_arc_hit(4.2, 6.0)
			_stun = 1.0
		"ruptura":
			var d := _dash_dir
			for p in get_tree().get_nodes_in_group("players"):
				var to: Vector3 = p.position - position
				to.y = 0
				var ao_longo := to.dot(d)
				var lado := (to - d * ao_longo).length()
				if not p.downed and not p.rolling and ao_longo > 0 and ao_longo < 16.0 and lado < 1.5:
					_hurt(p, 6.0)
			for i in 6:
				Net.call_all(world, "fx_named", ["mestre_pancada", position + d * (2.0 + i * 2.6), 1.4, Color(1, 0.45, 0.1, 0.9), 0.5])
			Net.call_all(world, "shake", [0.45, position])
		"banquete_explosivo":
			_rain_hits.clear()
			for p in get_tree().get_nodes_in_group("players"):
				if p.downed or p.position.distance_to(position) > 22.0:
					continue
				for i in 3:
					var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
					var t := Vector3(p.position.x, 0, p.position.z) + off
					_add_mark(t, 1.1 + 0.3 * i, 1.5, 4.0, "pao_aviso", "pao_explosao", Color(1, 0.3, 0.6), 0.0, true, 2)
					Net.call_all(world, "lob_fx", [position + Vector3.UP * 5.0, t, 1.1 + 0.3 * i, "pizza", Color(1, 0.5, 0.3)])
		"digestao":
			_burst(position, 5.5, 7.0, 0.0)
			_stun = 2.0
		"fome_final":
			# duas ondas separadas: 1ª perto (fique longe), 2ª longe (chegue perto)
			_ondas.append([0.1, 0.0, 6.0, 5.0, position])
			_ondas.append([1.8, 6.0, 14.0, 5.0, position])
			Net.call_all(world, "fx_named", ["chefe_aviso", position, 14.0, Color(1, 0.6, 0.1, 0.35), 1.8])
			_stun = 4.0 + 1.8

## Mestre das Competições: Grito de Incentivo, Desafio, Armadilha da Arena, Golpe do Gladiador ou a Sequência do Campeão.
func _competicoes_special(dist: float, dir: Vector3) -> bool:
	if _rush_t > 0:
		if dist <= stats["range"] + 0.6:
			_start_windup("sequencia", 0.35) # no desafio: sequência atrás de sequência
			return true
		return false
	if _reforco_cd <= 0 and _reforcos < GRITO_TOTAL and _helpers.size() < REFORCO_VIVOS:
		_start_windup("grito", 0.9)
		Net.call_all(world, "fx_named", ["apoiador_incentivo_aviso", position, 3.0, Color(0.75, 0.35, 1, 0.5), _windup])
		return true
	if _desafio_cd <= 0 and dist <= 10.0:
		_desafio_cd = 15.0
		_start_windup("desafio_mestre", 0.8)
		Net.call_all(world, "fx_named", ["desafio_inicio", position, 2.0, Color(1, 0.8, 0.2, 0.8), _windup])
		return true
	if _armadilha_cd <= 0 and dist > 3.0:
		_armadilha_cd = 7.0
		_start_windup("armadilha_arena", 0.7)
		for p in get_tree().get_nodes_in_group("players"):
			if p.downed or p.position.distance_to(position) > 22.0:
				continue
			var base := Vector3(p.position.x, 0, p.position.z)
			_add_mark(base, 1.3, ARENA_RAIO, ARENA_DANO, "armadilha_aviso", "armadilha_dispara", Color(0.85, 0.45, 1.0))
			for i in (2 if enraged else 1):
				_add_mark(base + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), 1.6 + 0.3 * i, ARENA_RAIO, ARENA_DANO, "armadilha_aviso", "armadilha_dispara", Color(0.85, 0.45, 1.0))
		return true
	if _golpe_cd <= 0 and dist <= GLADIADOR_RAIO + 0.5:
		_golpe_cd = 6.0
		_start_windup("golpe_gladiador", 1.25) # lento e bem avisado
		Net.call_all(world, "fx_named", ["chefe_aviso", position + dir * 2.0, GLADIADOR_RAIO, Color(1, 0.15, 0.1, 0.55), _windup])
		Net.call_all(world, "fx_text", [position + Vector3.UP * 4.6, "GOLPE DO GLADIADOR!", Color(1, 0.5, 0.4)])
		return true
	if dist <= stats["range"] + 0.4:
		_start_windup("sequencia", stats["windup"])
		return true
	return false

## Chuva do Banquete: 3 pratos em cada personagem (1 de dano cada; no máximo 3 por sequência).
func _banquet_rain() -> void:
	_rain_hits.clear()
	var n := 0
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed or p.position.distance_to(position) > 20.0:
			continue
		var base := Vector3(p.position.x, 0, p.position.z)
		var count := BANQUETE_PRATOS + (1 if enraged else 0)
		for i in count:
			var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-2.2, 2.2), 0, randf_range(-2.2, 2.2))
			var delay := 0.65 + 0.3 * i
			_add_mark(base + off, delay, 1.2, float(stats["damage"]) * 0.25, "prato_aviso", "prato_quebra", Color(1, 0.95, 0.85), 0.0, true)
			Net.call_all(world, "lob_fx", [position + Vector3.UP * 2.6, base + off, delay, "prato", Color(1, 1, 0.95)])
			n += 1
	if n == 0 and is_instance_valid(_target):
		_add_mark(_target.position, 0.7, 1.2, 1.0, "prato_aviso", "prato_quebra", Color(1, 0.95, 0.85), 0.0, true)

## Quem a investida acertou (o Ladrão rouba).
func _on_dash_hit(p: Node3D) -> void:
	if kind == "borracha" or (kind == "copia_torta" and _imitando == "borracha"):
		Net.call_peer(p, p.peer_id, "apagar_buffs", [])
		Net.call_all(world, "fx_text", [p.position + Vector3.UP * 2.0, "APAGADO!", Color(1, 0.7, 0.75)])
		Net.call_all(world, "fx_named", ["borracha_apaga", p.position, 1.2, Color(1, 0.75, 0.8, 0.8), 0.4])
	if kind == "ladrao" and _sack == "":
		_sack = "pizza"
		_flee = ROUBO_FUGA
		_dash_time = 0.0
		Net.call_peer(p, p.peer_id, "get_robbed", [])
		Net.call_all(world, "fx_named", ["ladrao_rouba", p.position, 1.2, Color(0.3, 1, 0.8, 0.8), 0.4])
		Net.call_all(world, "fx_text", [p.position + Vector3.UP * 2.0, "ROUBOU!", Color(0.4, 1, 0.8)])

## Brilho por cima do modelo do Codex: golpe (branco), preparando (laranja), aura, frenesi, fúria.
func _update_overlay(windup: bool, now: float) -> void:
	if _overlay == null:
		return
	var c := Color(0, 0, 0, 0)
	if _frenzy_visible():
		c = Color(0.8, 0.05, 0.05, 0.35)
	if aura > 0:
		var a: Color = AURA_CORES[aura]
		c = Color(a.r, a.g, a.b, 0.28 + 0.1 * sin(now * 6.0))
	if enraged:
		c = Color(0.7, 0.08, 0.04, 0.22)
	if windup:
		c = Color(1, 0.35, 0.1, 0.25 + 0.2 * (0.5 + 0.5 * sin(now * 20.0)))
	if _flash > 0:
		c = Color(1, 1, 1, 0.7)
	_overlay.albedo_color = c

# =====================================================================
# Ilha 2 · A Ilha do Rascunho · Ato 1 (Vila Desbotada): cada monstro com uma mecânica própria.
# Tudo roda no anfitrião (como o resto da ilha). Todo golpe forte tem aviso no chão ou no corpo.
# Combinações: Pincel Seco pinta o chão e acelera os outros; Borracha e Apontador atropelam os próprios
# aliados (dá pra usar de isca); Cópia Torta imita o especial do vizinho; Rascunho morto é redesenhado
# pelos outros (só rolar por cima apaga de vez).
# =====================================================================

const RASCUNHO_KINDS := ["rascunho", "borracha", "pincel_seco", "moldura", "respingo", "copia_torta", "apontador", "curador"]
const RASCUNHO_APAGA_RAIO := 0.75 # rolar a menos disso do Rascunho apaga ele
const REDESENHO_RAIO := 7.0 # Rascunho morto perto de outro Rascunho volta redesenhado...
const REDESENHO_TEMPO := 3.0 # ...depois disso (o contorno aparece no chão; rolar por cima apaga)
const REDESENHO_VIDA := 0.6 # volta com 60% da vida (e não volta de novo)
const TINTA_INTERVALO := 0.6 # Pincel Seco: uma mancha de tinta a cada 0,6 s andando
const TINTA_RAIO := 1.2
const TINTA_TEMPO := 5.0
const TINTA_PRESSA := 1.3 # monstros da ilha andando na tinta cinza: +30% de velocidade (brilho violeta)
const EMOLDURA_TEMPO := 1.6 # Moldura Vazia: quanto tempo o herói fica preso no quadro
const EMOLDURA_RAIO := 1.6
const MOLDURA_REVELA := 0.6 # aviso do quadro caindo quando a Moldura é descoberta
const RESPINGO_RAIO := 1.8
const RESPINGO_POCA := 3.5 # s da poça de tinta
const RESPINGO_ESTOURO := 2.5 # morreu: poça menor que dura 2,5 s
const COPIA_FRACAO := 0.5 # Cópia Torta guarda metade do golpe que levou...
const COPIA_MAX := 4.0 # ...até 4 (antes do multiplicador do capítulo) e devolve com aviso rosa
const COPIA_IMITA := 10.0 # imita o especial de um vizinho até essa distância
const COPIA_MODELOS := ["borracha", "apontador", "respingo", "moldura"]
const BORRACHA_QUIQUES := 1 # rola de novo logo depois (aviso mais curto) antes de cansar
const PERFURA_ALCANCE := 12.0 # Apontador: comprimento da perfuração
const PERFURA_ALIADO := 18.0 # dano em monstro que estiver no caminho do Apontador (isca!)
const CURADOR_REFORCO := ["moldura", "copia_torta", "rascunho", "rascunho", "respingo", "apontador", "pincel_seco", "borracha"]
const CURADOR_VIVOS := 3 # obras vivas ao mesmo tempo
const CURADOR_OBRAS := 8 # obras na luta toda (como o Reforço do Mestre da Despensa: 6): o verniz não dura pra sempre
const CURADOR_VERNIZ := 0.5 # com obra viva, o Curador leva metade do dano
const CURADOR_RESTAURA := 0.10 # cura 10% da vida se terminar de pintar
const CURADOR_RESTAURA_CORTA := 25.0 # dano que interrompe a Restauração
const CURADOR_GALERIA := 0.6 # abaixo disso: Galeria (3 quadros, 2 pinceladas, Restauração)
const LEILAO_RAIO := 5.0 # Leilão Final: martelada em volta dele (aviso longo) e depois fica exposto
const LEILAO_AVISO := 1.4
const LEILAO_DANO := 6.0
const LEILAO_EXPOSTO := 1.8

var _copia := 0.0 # dano copiado (Cópia Torta)
var _tinta_t := 0.0
var _na_tinta := false
var _tinta_chk := 0.0
var _redesenhos: Array = [] # [posição, tempo] Rascunhos mortos que este vai redesenhar
var _quiques := 0
var _imitando := "" # Cópia Torta: especial que está imitando
var _restaura_hp := 0.0
var _restauras := 0
var _galeria := false
var _quadros: Array = [] # posições dos quadros do Emoldurar do Curador

func _rascunho_tick(delta: float) -> void:
	if kind != "curador":
		_tinta_chk -= delta
		if _tinta_chk <= 0.0:
			_tinta_chk = 0.2
			_na_tinta = kind != "pincel_seco" and world.zones.size() > 0 and world.in_zone("tinta_lenta", position)
	match kind:
		"rascunho":
			# rolar através apaga na hora (é só um rabisco)
			for p in get_tree().get_nodes_in_group("players"):
				if p.rolling and not p.downed and Vector2(p.position.x - position.x, p.position.z - position.z).length() <= radius + RASCUNHO_APAGA_RAIO:
					Net.call_all(world, "fx_text", [position + Vector3.UP * 1.6, "APAGADO!", Color(0.95, 0.95, 1.0)])
					Net.call_all(world, "fx_named", ["rascunho_apagado", position, 1.0, Color(0.9, 0.9, 0.95, 0.9), 0.4])
					_last_attacker = int(p.peer_id)
					set_meta("apagado", true) # apagado não volta
					_apply_damage(hp + 1.0, Color(0.9, 0.9, 1.0))
					return
			_redesenho_tick(delta)
		"pincel_seco":
			if aggro and state == State.CHASE and velocity.length() > 0.5:
				_tinta_t -= delta
				if _tinta_t <= 0.0:
					_tinta_t = TINTA_INTERVALO
					Net.call_all(world, "add_zone", ["tinta_lenta", position, TINTA_RAIO, TINTA_TEMPO, 1.0])
		"curador":
			var k := 1.6 if enraged else 1.0 # Leilão Final: tudo volta mais rápido
			for c in _cd.keys():
				_cd[c] = float(_cd[c]) - delta * k
			_helpers = _helpers.filter(func(h): return is_instance_valid(h) and h.is_alive())
			if not _galeria and hp <= max_hp * CURADOR_GALERIA:
				_galeria = true
				_cd["exposicao"] = minf(float(_cd.get("exposicao", 0.0)), 3.0) # abre a galeria chamando obras
				Net.call_all(world, "show_toast", ["GALERIA ABERTA! O Curador pendura três quadros de cada vez.", 3.0])

## Rascunhos mortos perto deste voltam redesenhados (o contorno no chão avisa; rolar por cima apaga).
func _redesenho_tick(delta: float) -> void:
	for r in _redesenhos:
		r[1] -= delta
		for p in get_tree().get_nodes_in_group("players"):
			if p.rolling and not p.downed and Vector2(p.position.x - r[0].x, p.position.z - r[0].z).length() <= 1.3:
				r[1] = 99.0
				Net.call_all(world, "fx_text", [r[0] + Vector3.UP * 1.2, "CONTORNO APAGADO!", Color(0.95, 0.95, 1.0)])
				Net.call_all(world, "fx_named", ["rascunho_apagado", r[0], 1.0, Color(0.9, 0.9, 0.95, 0.9), 0.4])
		if r[1] <= 0.0:
			var e = world.spawn_enemy("rascunho", r[0], world._hp_scale * REDESENHO_VIDA, {"surge": true})
			if e:
				e.set_meta("redesenhado", true)
				e.aggro = true
				e._target = _target
				Net.call_all(world, "fx_text", [r[0] + Vector3.UP * 1.6, "REDESENHADO!", Color(0.8, 0.8, 0.85)])
	_redesenhos = _redesenhos.filter(func(r): return r[1] > 0.0 and r[1] < 90.0)

## Morreu: Rascunho chama o vizinho pra redesenhar; Respingo estoura numa poça.
func _rascunho_morre() -> void:
	match kind:
		"rascunho":
			if has_meta("apagado") or has_meta("redesenhado"):
				return
			var dono: Node = null
			var best := REDESENHO_RAIO
			for e in get_tree().get_nodes_in_group("enemies"):
				if e != self and e.kind == "rascunho" and e.is_alive() and not e.has_meta("redesenhado"):
					var d: float = e.position.distance_to(position)
					if d < best:
						best = d
						dono = e
			if dono:
				var pos := Vector3(position.x, 0, position.z)
				dono._redesenhos.append([pos, REDESENHO_TEMPO])
				Net.call_all(world, "fx_named", ["rascunho_contorno_aviso", pos, 0.9, Color(0.85, 0.85, 0.9, 0.6), REDESENHO_TEMPO])
				Net.call_all(world, "fx_text", [pos + Vector3.UP * 1.4, "Role no contorno!", Color(0.9, 0.9, 0.95)])
		"respingo":
			Net.call_all(world, "add_zone", ["tinta_respingo", position, RESPINGO_RAIO * 0.7, RESPINGO_ESTOURO, 1.0])
			Net.call_all(world, "fx_named", ["respingo_estoura", position, RESPINGO_RAIO * 0.7, Color(0.4, 0.6, 1.0, 0.9), 0.4])

## Os especiais de cada um. Devolve true se começou a preparar um.
func _rascunho_special(dist: float, dir: Vector3) -> bool:
	match kind:
		"borracha":
			if dist > 3.0 and dist < 9.0 and randf() < 0.05:
				return _especial_de("borracha", dir)
		"moldura":
			if dist < 6.0 and randf() < 0.025:
				return _especial_de("moldura", dir)
		"respingo":
			if dist > 3.0 and dist < 8.0 and randf() < 0.06:
				return _especial_de("respingo", dir)
		"apontador":
			if dist > 3.0 and dist < 10.0 and randf() < 0.05:
				return _especial_de("apontador", dir)
		"copia_torta":
			# devolve o golpe copiado: brilho rosa e aviso no chão (dá tempo de rolar)
			if _copia > 0.0 and dist <= float(stats["range"]) + 0.9:
				_start_windup("devolver", 0.65)
				Net.call_all(world, "fx_named", ["copia_devolve_aviso", position + dir * 0.9, float(stats["range"]) + 0.6, Color(1, 0.35, 0.85, 0.55), _windup])
				Net.call_all(world, "fx_text", [position + Vector3.UP * 1.9, "VAI DEVOLVER!", Color(1, 0.45, 0.85)])
				return true
			# imita o especial de um vizinho (mais fraco: é uma cópia torta)
			if dist > 2.5 and dist < 9.0 and randf() < 0.035:
				var modelo := _copia_modelo()
				if modelo != "" and _especial_de(modelo, dir):
					_imitando = modelo
					Net.call_all(world, "fx_text", [position + Vector3.UP * 1.9, "IMITOU: %s!" % str(TYPES[modelo]["nome"]).to_upper(), Color(1, 0.45, 0.85)])
					return true
		"curador":
			return _curador_special(dist, dir)
	return false

## Começa o especial de um tipo (com o aviso dele). A Cópia Torta usa isso pra imitar os vizinhos.
func _especial_de(modelo: String, dir: Vector3) -> bool:
	if not is_instance_valid(_target):
		return false
	match modelo:
		"borracha":
			_dash_dir = dir
			_start_windup("rolar", 0.7)
			Net.call_all(self, "_fx_dash_line", [dir, 12.0 * 0.6 + 1.0, 1.2, 0.7])
		"moldura":
			_leap_to = Vector3(_target.position.x, 0, _target.position.z)
			_leap_to.y = world.ground_y(_leap_to) # aviso no chão do morro
			_start_windup("emoldurar", 0.9)
			Net.call_all(world, "fx_named", ["moldura_aviso", _leap_to, EMOLDURA_RAIO, Color(0.95, 0.8, 0.3, 0.6), _windup])
		"respingo":
			_leap_to = Vector3(_target.position.x, 0, _target.position.z)
			_leap_to.y = world.ground_y(_leap_to) # pousa no chão do morro
			_start_windup("salto", 0.55)
			Net.call_all(world, "fx_named", ["respingo_aviso", _leap_to, RESPINGO_RAIO, Color(0.4, 0.6, 1.0, 0.55), _windup + SALTO_TIME])
		"apontador":
			_dash_dir = dir
			_start_windup("perfurar", 0.9)
			Net.call_all(self, "_fx_line", [dir, PERFURA_ALCANCE, 0.5, 0.9, Color(1, 0.8, 0.3, 0.4), true])
		_:
			return false
	return true

## Vizinho mais perto que a Cópia Torta sabe imitar.
func _copia_modelo() -> String:
	var best := COPIA_IMITA
	var modelo := ""
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e.kind in COPIA_MODELOS and e.is_alive() and not e.disguised:
			var d: float = e.position.distance_to(position)
			if d < best:
				best = d
				modelo = e.kind
	return modelo

## Resolve os ataques próprios. Devolve true se tratou.
func _rascunho_attack() -> bool:
	var torta := 0.7 if kind == "copia_torta" else 1.0 # imitação sai mais fraca
	match attack_name:
		"rolar":
			_start_dash(12.0, 0.6, stats["damage"] * torta)
			return true
		"perfurar":
			_start_dash(16.0, 0.65, stats["damage"] * 1.6 * torta)
			return true
		"salto":
			if kind in ["respingo", "copia_torta"]:
				_start_leap()
				return true
		"emoldurar":
			if kind == "curador":
				_curador_attack("emoldurar")
				return true
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and not p.rolling and Vector2(p.position.x - _leap_to.x, p.position.z - _leap_to.z).length() <= EMOLDURA_RAIO + 0.3:
					_emoldura(p, EMOLDURA_TEMPO * torta, float(stats["damage"]) * torta)
			Net.call_all(world, "fx_named", ["moldura_fecha", _leap_to, EMOLDURA_RAIO, Color(0.95, 0.8, 0.3, 0.9), 0.4])
			_imitando = ""
			return true
		"devolver":
			var dmg := clampf(_copia, float(stats["damage"]), COPIA_MAX)
			var forward := -global_transform.basis.z
			var acertou := false
			for p in get_tree().get_nodes_in_group("players"):
				var to: Vector3 = p.position - position
				to.y = 0
				if not p.downed and to.length() <= float(stats["range"]) + 1.0 and (to.length() < 0.8 or forward.dot(to.normalized()) > -0.2):
					_hurt(p, dmg)
					acertou = true
					Net.call_all(world, "fx_named", ["copia_devolve", p.position, 1.2, Color(1, 0.35, 0.85, 0.9), 0.4])
			Net.call_all(world, "fx_text", [position + Vector3.UP * 1.9, "SEU GOLPE DE VOLTA!" if acertou else "ERROU A CÓPIA!", Color(1, 0.4, 0.85)])
			_copia = 0.0
			if not acertou:
				_stun = 0.8 # gastou a cópia no vazio: hora de bater
			return true
		"pinceladas", "exposicao", "restaurar", "leilao":
			_curador_attack(attack_name)
			return true
	return false

## Investida da Borracha/Apontador (e da Cópia imitando) atropela os monstros no caminho:
## a Borracha apaga Rascunhos, o Apontador fura quem estiver na frente. Dá pra usar de isca!
func _atropela_aliados() -> void:
	if not (kind in ["borracha", "apontador"]) and not (kind == "copia_torta" and _imitando in ["borracha", "apontador"]):
		return
	var tipo := kind if kind != "copia_torta" else _imitando
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or e.is_boss() or not e.is_alive() or e.disguised or _dash_hit.has("e%d" % e.get_instance_id()):
			continue
		if e.position.distance_to(position) > radius + e.radius + 0.3:
			continue
		if tipo == "borracha" and e.kind != "rascunho":
			continue
		_dash_hit["e%d" % e.get_instance_id()] = true
		if tipo == "borracha":
			e.set_meta("apagado", true)
			Net.call_all(world, "fx_text", [e.position + Vector3.UP * 1.6, "APAGOU O AMIGO!", Color(1, 0.7, 0.75)])
			e._apply_damage(e.hp + 1.0, Color(1, 0.75, 0.8))
		else:
			Net.call_all(world, "fx_text", [e.position + Vector3.UP * 1.8, "FUROU O AMIGO!", Color(1, 0.85, 0.35)])
			e.take_hit(PERFURA_ALIADO, _dash_dir, 6.0, 0, {})

## Fim da investida: a Borracha quica uma vez (aviso curto) e depois cansa; Apontador fica tonto.
func _rascunho_fim_dash(hit_wall: bool) -> void:
	var tipo := kind if kind != "copia_torta" else _imitando
	_imitando = ""
	if kind == "borracha" and _quiques < BORRACHA_QUIQUES and is_instance_valid(_target) and _valid_target(_target):
		var to := _target.position - position
		to.y = 0
		if to.length() > 1.5 and to.length() < 11.0:
			_quiques += 1
			_dash_dir = to.normalized()
			_start_windup("rolar", 0.45)
			Net.call_all(self, "_fx_dash_line", [_dash_dir, 12.0 * 0.6 + 1.0, 1.2, 0.45])
			Net.call_all(world, "fx_text", [position + Vector3.UP * 1.8, "QUICOU!", Color(1, 0.7, 0.75)])
			return
	_quiques = 0
	var base := 1.4 if tipo == "apontador" else (1.1 if tipo == "borracha" else 0.8)
	_stun = base * (1.4 if hit_wall else 1.0) # gastou o giro: hora de bater
	Net.call_all(world, "fx_text", [position + Vector3.UP * 1.8, "TONTO!" if tipo == "apontador" else "GASTOU!", Color(1, 0.9, 0.3)])
	if tipo == "apontador":
		Net.call_all(world, "fx_named", ["apontador_tonto", position + Vector3.UP * 1.4, 0.8, Color(1, 0.9, 0.3, 0.8), 1.2])

## Moldura e Curador: prende o herói num quadro (não anda nem rola por um tempo) e machuca.
func _emoldura(p: Node3D, tempo: float, dano: float) -> void:
	_hurt(p, dano)
	Net.call_peer(p, p.peer_id, "apply_root", [tempo])
	Net.call_all(world, "fx_text", [p.position + Vector3.UP * 2.2, "EMOLDURADO!", Color(1, 0.85, 0.35)])
	Net.call_all(world, "fx_named", ["emoldurado", p.position, 1.1, Color(0.95, 0.8, 0.3, 0.9), tempo])

## Moldura Vazia descoberta: o quadro cai em cima de quem chegou perto (aviso curto no chão: role!).
func _moldura_revela(p: Node3D) -> void:
	if p:
		_target = p
		var to: Vector3 = p.position - position
		to.y = 0
		if to.length() > 0.1:
			rotation.y = atan2(-to.x, -to.z)
		if p.is_in_group("players"):
			_leap_to = Vector3(p.position.x, 0, p.position.z)
			_leap_to.y = world.ground_y(_leap_to)
			_start_windup("emoldurar", MOLDURA_REVELA)
			Net.call_all(world, "fx_named", ["moldura_aviso", _leap_to, EMOLDURA_RAIO, Color(0.95, 0.8, 0.3, 0.6), _windup])
	else:
		_attack_cd = 0.8
	Net.call_all(world, "fx_named", ["moldura_revela", position, 1.6, Color(0.95, 0.8, 0.3, 0.8), 0.45])
	Net.call_all(world, "fx_text", [position + Vector3.UP * 2.0, "ERA UMA MOLDURA!", Color(1, 0.8, 0.35)])

## Respingo cai: dano em volta e uma poça de tinta que machuca quem ficar em cima.
func _respingo_pouso() -> void:
	var torta := 0.7 if kind == "copia_torta" else 1.0
	for p in get_tree().get_nodes_in_group("players"):
		if not p.downed and p.position.distance_to(position) <= RESPINGO_RAIO + 0.3:
			_hurt(p, stats["damage"] * torta)
	Net.call_all(world, "add_zone", ["tinta_respingo", position, RESPINGO_RAIO * (0.7 if kind == "copia_torta" else 1.0), RESPINGO_POCA, 1.0])
	Net.call_all(world, "fx_named", ["respingo_pouso", position, RESPINGO_RAIO, Color(0.4, 0.6, 1.0, 0.9), 0.5])
	_imitando = ""

## Quando apanha: a Cópia Torta guarda o golpe; o Curador perde a Restauração se apanhar muito.
func _rascunho_hit(damage: float, _attacker_id: int) -> void:
	if kind == "copia_torta" and damage > 0.5 and _attacker_id > 0:
		var antes := _copia
		_copia = clampf(maxf(_copia, damage * COPIA_FRACAO), 0.0, COPIA_MAX)
		if antes <= 0.0:
			Net.call_all(world, "fx_text", [position + Vector3.UP * 1.9, "COPIOU!", Color(1, 0.45, 0.85)])
	if kind == "curador" and state == State.WINDUP and attack_name == "restaurar":
		_restaura_hp += damage
		if _restaura_hp >= CURADOR_RESTAURA_CORTA:
			state = State.CHASE
			_stun = 1.2 # largou o pincel: hora de bater
			_attack_cd = 1.0
			Net.call_all(world, "fx_text", [position + Vector3.UP * 4.4, "RESTAURAÇÃO INTERROMPIDA!", Color(1, 0.9, 0.3)])
			Net.call_all(world, "fx_named", ["curador_interrompido", position + Vector3.UP * 2.0, 2.0, Color(1, 0.9, 0.3, 0.8), 0.5])

# ---------- O Curador (guardião do Ato 1) ----------
# Fase 1: Pinceladas (linha), Emoldurar (1 quadro), Exposição (chama 2 obras) e golpe em arco.
# Galeria (abaixo de 60%): 3 quadros de cada vez, 2 pinceladas em leque e Restauração (bata pra interromper).
# Leilão Final (abaixo de 35%): tudo volta mais rápido e o Martelo do Leilão (círculo grande, aviso longo,
# depois fica exposto). Toda pancada forte tem aviso no chão.

func _curador_special(dist: float, dir: Vector3) -> bool:
	if _stun > 0:
		return false
	# Leilão Final: martelada em volta dele (DOU-LHE UMA... DOU-LHE DUAS...)
	if enraged and _pronto("leilao") and dist < LEILAO_RAIO + 1.0:
		_cd["leilao"] = 11.0
		_start_windup("leilao", LEILAO_AVISO / 0.8) # (_start_windup encurta 20% na fúria: o aviso fica com 1,4 s)
		Net.call_all(world, "fx_named", ["curador_leilao_aviso", position, LEILAO_RAIO, Color(1, 0.75, 0.25, 0.5), _windup])
		Net.call_all(world, "fx_text", [position + Vector3.UP * 4.4, "DOU-LHE UMA... DOU-LHE DUAS...", Color(1, 0.85, 0.35)])
		return true
	# Restauração: na Galeria pinta a si mesmo (bata nele pra interromper)
	if _na_galeria() and _restauras < 3 and _pronto("restaurar") and randf() < 0.5:
		_cd["restaurar"] = 20.0
		_restauras += 1
		_restaura_hp = 0.0
		_start_windup("restaurar", 2.4)
		Net.call_all(world, "fx_named", ["curador_restaura_aviso", position, 3.0, Color(0.5, 1.0, 0.7, 0.5), _windup])
		Net.call_all(world, "fx_text", [position + Vector3.UP * 4.4, "RESTAURAÇÃO! Bata pra interromper!", Color(0.6, 1.0, 0.7)])
		return true
	if _pronto("exposicao") and _helpers.size() < CURADOR_VIVOS and _reforcos < CURADOR_OBRAS:
		_cd["exposicao"] = 12.0
		_start_windup("exposicao", 1.0)
		Net.call_all(world, "fx_named", ["curador_exposicao_aviso", position, 3.0, Color(0.95, 0.8, 0.3, 0.5), _windup])
		return true
	if _pronto("emoldurar") and is_instance_valid(_target) and dist < 12.0:
		_cd["emoldurar"] = 9.0
		_quadros = [Vector3(_target.position.x, 0, _target.position.z)]
		_quadros[0].y = world.ground_y(_quadros[0]) # aviso no chão do morro
		if _na_galeria():
			# mais dois quadros dos lados de quem ele mira: ache o vão!
			var lado := dir.cross(Vector3.UP).normalized()
			for sinal in [1.0, -1.0]:
				var q: Vector3 = _quadros[0] + lado * 3.0 * sinal + dir * 0.8
				q.y = world.ground_y(q)
				_quadros.append(q)
		_start_windup("emoldurar", 1.0)
		for q in _quadros:
			Net.call_all(world, "fx_named", ["moldura_aviso", q, 1.8, Color(0.95, 0.8, 0.3, 0.6), _windup])
		return true
	if _pronto("pinceladas") and dist > 3.0 and dist < 14.0:
		_cd["pinceladas"] = 6.0
		_dash_dir = dir
		_start_windup("pinceladas", 0.8)
		for d in _pincel_dirs():
			Net.call_all(self, "_fx_line", [d, 13.0, 0.9, 0.8, Color(0.6, 0.6, 0.65, 0.4), false])
		return true
	return false

## Verniz: enquanto alguma obra da Exposição estiver viva, o Curador leva metade do dano (brilho violeta).
var _verniz_aviso := 0.0
func _curador_verniz() -> float:
	_helpers = _helpers.filter(func(h): return is_instance_valid(h) and h.is_alive())
	if _helpers.is_empty():
		return 1.0
	var agora := Time.get_ticks_msec() / 1000.0
	if agora > _verniz_aviso:
		_verniz_aviso = agora + 2.5
		Net.call_all(world, "fx_text", [position + Vector3.UP * 4.0, "ENVERNIZADO! Derrube as obras!", Color(0.8, 0.6, 1.0)])
	return CURADOR_VERNIZ

func _na_galeria() -> bool:
	return _galeria or hp <= max_hp * CURADOR_GALERIA

## Direções das pinceladas: uma na fase 1, duas em leque na Galeria.
func _pincel_dirs() -> Array:
	if not _na_galeria():
		return [_dash_dir]
	return [_dash_dir.rotated(Vector3.UP, 0.32), _dash_dir.rotated(Vector3.UP, -0.32)]

func _curador_attack(nome: String) -> void:
	match nome:
		"pinceladas":
			# pincelada grossa em linha: 6 manchas que explodem uma atrás da outra e deixam lento
			for d in _pincel_dirs():
				for i in 6:
					var spot: Vector3 = position + d * (2.0 + i * 2.1)
					_add_mark(spot, 0.25 + 0.15 * i, 1.4, 4.0, "pincelada_aviso", "pincelada", Color(0.55, 0.55, 0.6), 1.2)
		"emoldurar":
			for q in _quadros:
				for p in get_tree().get_nodes_in_group("players"):
					if not p.downed and not p.rolling and Vector2(p.position.x - q.x, p.position.z - q.z).length() <= 1.8 + 0.3:
						_emoldura(p, EMOLDURA_TEMPO * 1.25, 3.0)
				Net.call_all(world, "fx_named", ["moldura_fecha", q, 1.8, Color(0.95, 0.8, 0.3, 0.9), 0.4])
		"exposicao":
			var n := mini(mini(CURADOR_VIVOS - _helpers.size(), 3 if enraged else 2), CURADOR_OBRAS - _reforcos)
			for i in n:
				var tipo: String = CURADOR_REFORCO[(_reforcos + i) % CURADOR_REFORCO.size()]
				var spot := position + Vector3.FORWARD.rotated(Vector3.UP, rotation.y + PI * 0.5 + TAU * i / maxf(n, 1)) * (radius + 2.2)
				var cell := Vector2i(floori(spot.x / world.CELL), floori(spot.z / world.CELL))
				if "#WPT|X~".contains(world._cell_at(cell.x, cell.y)):
					spot = position - global_transform.basis.z * (radius + 1.5)
				var child = world.spawn_enemy(tipo, spot, 1.0, {"surge": true})
				if child:
					child.aggro = true
					_helpers.append(child)
					Net.call_all(world, "fx_named", ["curador_exposicao", spot, 1.3, Color(0.95, 0.8, 0.3, 0.8), 0.5])
			_reforcos += n
			Net.call_all(world, "fx_text", [position + Vector3.UP * 4.4, "EXPOSIÇÃO! As obras ganham vida!", Color(1, 0.85, 0.35)])
		"restaurar":
			var cura := max_hp * CURADOR_RESTAURA
			hp = minf(max_hp, hp + cura)
			Net.call_all(world, "fx_text", [position + Vector3.UP * 4.4, "+%d" % int(cura), Color(0.5, 1, 0.6)])
			Net.call_all(world, "fx_named", ["curador_restaura", position, 3.0, Color(0.5, 1.0, 0.7, 0.9), 0.6])
		"leilao":
			for p in get_tree().get_nodes_in_group("players"):
				if not p.downed and Vector2(p.position.x - position.x, p.position.z - position.z).length() <= LEILAO_RAIO + 0.3:
					_hurt(p, LEILAO_DANO)
			for a in get_tree().get_nodes_in_group("allies"):
				if a.targetable() and a.position.distance_to(position) <= LEILAO_RAIO:
					a.take_damage_host(LEILAO_DANO)
			Net.call_all(world, "fx_named", ["curador_leilao_impacto", position, LEILAO_RAIO, Color(1, 0.8, 0.3, 0.95), 0.6])
			Net.call_all(world, "shake", [0.5, position])
			_stun = LEILAO_EXPOSTO # o martelo fica preso no chão: hora de bater!
			Net.call_all(world, "fx_text", [position + Vector3.UP * 4.4, "VENDIDO! (exposto)", Color(1, 0.9, 0.3)])


# ---------- Sons próprios de cada ação (monstros novos: assets/sons/mob_<tipo>_<ação>.ogg) ----------
# Roda em todos (é visual): passo, alerta, preparo, golpe/especial, dano e morte. Quem não tem arquivo não toca nada.
const SOM_ESPECIAL := ["rolar", "perfurar", "salto", "emoldurar", "pinceladas", "exposicao", "restaurar"]
var _sm_passo := 0.0
var _sm_state := -1
var _sm_hp := -1.0
var _sm_aura := 0
var _sm_tinta := 0.0
var _was_disguised := false

func _tem_som(acao: String) -> bool:
	return Som._stream("sons", "mob_%s_%s" % [kind, acao]) != null

func _som_mob(acao: String, vol := 0.8) -> void:
	var nome := "mob_%s_%s" % [kind, acao]
	if Som._stream("sons", nome) != null:
		Som.play(nome, position, vol, 0.08, 1.0)

func _sons_mob(delta: float, moved: float) -> void:
	if not (kind in RASCUNHO_KINDS):
		return
	# passos no ritmo do andar (mais rápidos correndo)
	if moved > 0.5 and not disguised and _stun <= 0:
		_sm_passo -= delta * clampf(moved / 3.0, 0.6, 2.5)
		if _sm_passo <= 0:
			_sm_passo = 0.42 * stats.get("scale", 1.0)
			_som_mob("passo", 0.45 if not is_boss() else 0.8)
	# Pincel Seco: chiado da tinta cinza enquanto pinta o chão (o rastro só sai correndo atrás de alguém)
	if kind == "pincel_seco" and aggro and state == State.CHASE and moved > 0.5:
		_sm_tinta -= delta
		if _sm_tinta <= 0:
			_sm_tinta = TINTA_INTERVALO * 2.0
			_som_mob("tinta", 0.4)
	var st := int(state)
	if st != _sm_state:
		if state == State.WINDUP:
			_som_mob(attack_name + "_prep" if attack_name in SOM_ESPECIAL and _tem_som(attack_name + "_prep") else "prep", 0.7)
		elif _sm_state == int(State.WINDUP):
			if attack_name in SOM_ESPECIAL and _tem_som(attack_name):
				_som_mob(attack_name, 0.95)
			elif attack_name in SOM_ESPECIAL and _tem_som("especial"):
				_som_mob("especial", 0.95)
			else:
				_som_mob("golpe", 0.85)
		_sm_state = st
	if _sm_hp >= 0 and hp < _sm_hp - 0.4 and hp > 0:
		_som_mob("dano", 0.7)
	_sm_hp = hp
	# Cópia Torta guardou um golpe / Curador entrou em fúria
	if aura != _sm_aura:
		if kind == "copia_torta" and aura == 1:
			_som_mob("copiou", 0.8)
		_sm_aura = aura
	if kind == "curador" and enraged and not has_meta("sm_furia"):
		set_meta("sm_furia", true)
		_som_mob("furia", 1.0)
