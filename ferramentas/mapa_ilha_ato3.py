## Ilha da Fome — Ato 3: O Coliseu do Banquete (continua o mapa dos Atos 1 e 2 para o LESTE).
## Usa o gerador do Ato 2 (que já inclui o Ato 1) e cresce o mapa WN colunas pro leste: nada dos atos anteriores muda de lugar.
## Depois do Mestre das Competições, a saída leste da Grande Arena abre e uma ponte de pedra cruza o mar até as fortalezas.
## Rota (guia): caminho das fortalezas → portões do coliseu → corredores do banquete → depósitos e cozinhas
##              → arquibancadas internas → portão da arena → arena final (Clone do Devorador).
## Uso: python3 ferramentas/mapa_ilha_ato3.py jogo/data/capitulos.json [--png saida.png]
## (este script já inclui os Atos 1 e 2: rode só ele pra gravar o capítulo "Ilha da Fome" inteiro)
import json, sys, os, math, random, collections, itertools, copy

_argv = sys.argv
sys.argv = [_argv[0]]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mapa_ilha_ato2 as A2
sys.argv = _argv
A1 = A2.A1

WN = 136                       # colunas novas no leste
W0 = A2.W
W = W0 + WN
H = A2.H
noise = A1.noise
R = random.Random(20270315)
BLOCK = A1.BLOCK
g = [list(r) + ['~'] * WN for r in A2.rows]
ERROS = []

def inside(x, y):
    return 0 <= x < W and 0 <= y < H

def put(x, y, ch):
    if inside(x, y):
        g[y][x] = ch

def rect(x0, y0, x1, y1, ch, only=None):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if inside(x, y) and (only is None or g[y][x] in only):
                g[y][x] = ch

def frame(x0, y0, x1, y1, ch):
    for x in range(x0, x1 + 1):
        put(x, y0, ch); put(x, y1, ch)
    for y in range(y0, y1 + 1):
        put(x0, y, ch); put(x1, y, ch)

def line(points, width, ch, only=None):
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        n = int(max(abs(bx - ax), abs(by - ay), 1)) + 1
        for i in range(n + 1):
            cx = ax + (bx - ax) * i / n
            cy = ay + (by - ay) * i / n
            r = width / 2.0
            for y in range(int(cy - r) - 1, int(cy + r) + 2):
                for x in range(int(cx - r) - 1, int(cx + r) + 2):
                    if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + 0.3 and inside(x, y):
                        if only is None or g[y][x] in only:
                            g[y][x] = ch

def ell(x, y, cx, cy, rx, ry):
    return math.hypot((x - cx) / rx, (y - cy) / ry)

HOUSES = []
DOORS = []
def house(x0, y0, w, h, door, nome, wall='P', floor='_', door_w=2, cor=0):
    rect(x0, y0, x0 + w - 1, y0 + h - 1, floor)
    frame(x0, y0, x0 + w - 1, y0 + h - 1, wall)
    side, pos = door
    HOUSES.append((x0, y0, w, h, side, pos, door_w, wall, nome, cor))
    cells = []
    for k in range(door_w):
        dx = x0 + pos + k if side in 'ns' else (x0 if side == 'o' else x0 + w - 1)
        dy = y0 + pos + k if side in 'ol' else (y0 if side == 'n' else y0 + h - 1)
        DOORS.append((dx, dy, side))
        put(dx, dy, floor)
        cells.append((dx, dy))
    ox, oy = {'n': (0, -1), 's': (0, 1), 'o': (-1, 0), 'l': (1, 0)}[side]
    for (dx, dy) in cells:
        for s in (1, 2):
            if inside(dx + ox * s, dy + oy * s) and g[dy + oy * s][dx + ox * s] in 'T#X|P':
                g[dy + oy * s][dx + ox * s] = floor if floor == '_' and g[dy + oy * s][dx + ox * s] != 'P' else '-'
    return cells

GATES = {}
def gate(name, cells, floor='+'):
    GATES[name] = [[x, y] for (x, y) in cells]
    for (x, y) in cells:
        put(x, y, floor)

def gate_rect(name, x0, y0, x1, y1):
    gate(name, [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)])

# ================================================================ terra do Ato 3 (uma ilha rochosa a leste, ligada pela ponte)
LX0, LX1, LY0, LY1 = 222, W - 5, 3, 158
for y in range(LY0 - 2, LY1 + 3):
    for x in range(LX0 - 3, W):
        mx = min(x - LX0, LX1 - x)
        my = min(y - LY0, LY1 - y)
        if min(mx, my) + noise(x * 0.9, y * 0.9, 0.7) * 2.5 > 0:
            g[y][x] = '.'
for y in range(0, LY1 + 6):
    for x in range(W0, W):
        if g[y][x] == '.' and any(inside(x + dx, y + dy) and g[y + dy][x + dx] == '~'
                                  for dx in range(-2, 3) for dy in range(-2, 3)):
            g[y][x] = ','

# ---- saída leste da Grande Arena: o muro de pedra do anel ganha um portão (abre quando o Mestre das Competições cai)
SAIDA = []
for y in range(19, 24):
    for x in range(176, 192):
        if g[y][x] == 'P':
            SAIDA.append((x, y))
assert SAIDA, 'muro leste da Grande Arena não encontrado'
sx1 = max(x for x, y in SAIDA)
line([(sx1 + 1, 21), (W0 - 2, 21)], 5, '=')          # estrada da mata até a praia
line([(W0 - 3, 21), (LX0 + 6, 21)], 5, '=')           # ponte de pedra sobre o mar
PONTE_MAR = [(x, y) for y in range(17, 26) for x in range(W0 - 6, LX0 + 2) if g[y][x] == '=']
for (x, y) in SAIDA:
    g[y][x] = '='                                     # o muro do anel ganha uma passagem
# o portão fica na cabeceira da ponte de pedra (abre quando o Mestre das Competições cai)
gate('saida_arena', [(x, y) for (x, y) in PONTE_MAR if W0 - 2 <= x <= W0 - 1], '+')

# ================================================================ áreas do Ato 3
CX, CY, CRX, CRY = 308, 49, 37, 44         # coliseu (arquibancadas): elipse
AX, AY, AR = 308, 38, 16                   # arena final (dentro das arquibancadas)
AREAS3 = [
    {'nome': 'Caminho das fortalezas', 'rect': [LX0, 3, 268, 66]},
    {'nome': 'Portões do coliseu', 'rect': [LX0, 68, 268, 158]},
    {'nome': 'Corredores do banquete', 'rect': [270, 96, W - 3, 124]},
    {'nome': 'Depósitos e cozinhas', 'rect': [270, 126, W - 3, 158]},
    {'nome': 'Arquibancadas internas', 'rect': [270, 3, W - 3, 94]},
    {'nome': 'Portão da arena', 'rect': [303, 56, 314, 76], 'extra': [[303, 56, 314, 76]]},
    {'nome': 'Arena final', 'rect': [AX - AR - 1, AY - AR - 1, AX + AR + 1, AY + AR], 'extra': [[AX - AR - 1, AY - AR - 1, AX + AR + 1, AY + AR]]},
]
A0 = len(A2.AREAS)

# ---------------------------------------------------------------- Caminho das fortalezas (estrada sinuosa, fortes de pedra)
ESTRADA = [(LX0 + 4, 21), (236, 14), (254, 20), (258, 34), (246, 44), (236, 54), (244, 62), (246, 72)]
for y in range(LY0, 66):
    for x in range(LX0, 269):
        if g[y][x] == '.' and noise(x * 1.4, y * 1.4, 1.1) > 0.25:
            g[y][x] = '#'     # rochedos
        elif g[y][x] == '.' and R.random() < 0.06:
            g[y][x] = 'T'
line(ESTRADA, 4, '=')
for (px, py) in ESTRADA:
    line([(px, py), (px + 0.1, py)], 7, '.', only=set('#T'))
house(228, 5, 10, 8, ('s', 4), 'Forte da ponte')
house(244, 25, 11, 8, ('o', 3), 'Torre do vigia')
house(226, 38, 13, 9, ('l', 4), 'Quartel da estrada')
house(250, 50, 11, 8, ('o', 3), 'Torre do fosso')
for (hx, hy) in [(232, 30), (262, 12), (224, 58), (262, 42)]:   # torrinhas de vigia (blocos de pedra)
    rect(hx, hy, hx + 1, hy + 1, 'P')
# fosso: a água corta a passagem; a ponte do fosso é o portão
rect(LX0 - 2, 66, 269, 67, '~', only=set('.,#T=-'))
gate_rect('ponte_fosso', 244, 66, 248, 67)
line([(246, 68), (246, 80)], 4, '=')

# ---------------------------------------------------------------- Portões do coliseu (praça murada diante do coliseu)
for y in range(68, LY1 + 1):
    for x in range(LX0, 269):
        if g[y][x] == '.':
            g[y][x] = '-' if 236 <= x <= 262 and 84 <= y <= 136 else ('T' if R.random() < 0.05 else '.')
line([(246, 80), (246, 110), (266, 110)], 4, '=')
house(226, 74, 13, 9, ('l', 4), 'Casa da guarda')
house(250, 72, 13, 9, ('s', 5), 'Armaria')
house(226, 100, 10, 9, ('l', 3), 'Guarita oeste')
house(244, 132, 17, 10, ('n', 7), 'Alojamento dos guardas')
house(226, 128, 12, 10, ('n', 5), 'Estábulo do coliseu', wall='W')

# ---------------------------------------------------------------- Coliseu: muro externo, arquibancadas, arena e prédio de serviço
for y in range(LY0 - 1, LY1 + 2):
    put(269, y, 'P')
for y in range(LY0 - 1, 95):
    for x in range(270, W - 2):
        d = ell(x, y, CX, CY, CRX, CRY)
        if d > 1.0:
            g[y][x] = '#'
        elif d > 0.95:
            g[y][x] = 'P'
        else:
            da = math.hypot(x - AX, y - AY) / AR
            if da < 0.94:
                g[y][x] = ','                      # areia da arena
            elif da < 1.08:
                g[y][x] = 'P'                      # muro da arena
            else:
                # arquibancadas: degraus em anéis (cores alternadas) e corredores radiais
                ring = int((d - 0.45) * 22)
                g[y][x] = '-' if ring % 2 == 0 else ':'
                ang = math.degrees(math.atan2(y - CY, x - CX)) % 360
                if any(min(abs(ang - a), 360 - abs(ang - a)) < 3.0 for a in (20, 70, 110, 160, 200, 250, 290, 340)):
                    g[y][x] = '='
# túnel do portão da arena (sob a arquibancada sul) e o portão da arena
for y in range(AY + AR - 2, 77):
    put(303, y, 'P'); put(314, y, 'P')
    for x in range(304, 314):
        g[y][x] = '-'
gate_rect('portao_arena_final', 304, AY + AR - 1, 313, AY + AR + 1)
gate_rect('grade_tunel', 304, 75, 313, 76)
# camarote (registro 14) e tronco do clone virado pra arena
house(282, 26, 9, 7, ('l', 2), 'Camarote dos guardas')
house(325, 60, 9, 7, ('o', 2), 'Sala do capitão')
# prédio de serviço: corredores (meio) e depósitos/cozinhas (sul)
rect(270, 95, W - 3, LY1 + 1, '_')
frame(269, 95, W - 2, LY1 + 1, 'P')
for x in range(270, W - 2):
    put(x, 125, 'P')
# corredores: um corredor comprido no meio e salas dos dois lados
for k, x0 in enumerate(range(271, W - 14, 13)):
    house(x0, 96, 12, 11, ('s', 5), ['Sala dos garçons', 'Sala das bandejas', 'Copa', 'Cela dos servos', 'Sala dos pratos', 'Rouparia'][k % 6])
    house(x0, 114, 12, 11, ('n', 5), ['Cela dos moradores', 'Depósito de louças', 'Sala dos uniformes', 'Lavanderia', 'Cela dos cozinheiros', 'Sala dos guardas'][k % 6])
gate_rect('portao_coliseu_ext', 269, 108, 269, 112)
gate_rect('escada_arquibancada', 306, 95, 309, 95)
for y in range(86, 95):                                  # escada: atravessa o canto de pedra até a arquibancada
    for x in range(306, 310):
        if g[y][x] in '#P':
            g[y][x] = '='
gate_rect('porta_cozinhas', 336, 125, 339, 125)
# depósitos e cozinhas
house(272, 128, 22, 13, ('l', 6), 'Cozinha grande')
DEP = {}
DEP['grade_graos'] = house(298, 128, 14, 10, ('s', 6), 'Depósito de grãos')
DEP['grade_frutas'] = house(316, 128, 14, 10, ('s', 6), 'Depósito de frutas')
DEP['grade_adega'] = house(272, 145, 14, 11, ('n', 6), 'Adega do banquete')
DEP['grade_despensa'] = house(320, 144, 20, 12, ('n', 8), 'Despensa do clone')
for gname, cells in DEP.items():
    gate(gname, cells, '+')

# ================================================================ objetos
OBJ = []
def obj(tipo, oid, x, y, nome, **kw):
    assert inside(x, y), oid
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if inside(x + dx, y + dy) and g[y + dy][x + dx] == 'T':
                g[y + dy][x + dx] = '.'
    if g[y][x] in BLOCK or g[y][x] == '+':
        ERROS.append('objeto em célula bloqueada: %s (%d,%d) = %r' % (oid, x, y, g[y][x]))
    d = {'tipo': tipo, 'id': oid, 'cel': [x, y], 'nome': nome}
    d.update(kw)
    OBJ.append(d)
    return d

def house_by(nome):
    return [hz for hz in HOUSES if hz[8] == nome][0]

def spot_in(nome, k=0):
    x0, y0, w, h = house_by(nome)[:4]
    taken = {tuple(o['cel']) for o in OBJ}
    best = []
    for y in range(y0 + 1, y0 + h - 1):
        for x in range(x0 + 1, x0 + w - 1):
            if g[y][x] != '_' or any((x + ax, y + ay) in taken for ax in range(-2, 3) for ay in range(-2, 3)):
                continue
            walls = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if g[y + dy][x + dx] in 'WP')
            near_door = any((x + dx, y + dy) in [(d[0], d[1]) for d in DOORS] for dx in range(-2, 3) for dy in range(-2, 3))
            if walls == 0 or near_door:
                continue
            best.append((walls * 10 + R.random(), x, y))
    assert best, nome
    best.sort(reverse=True)
    return best[0][1], best[0][2]

def free_near(x, y):
    taken = {tuple(o['cel']) for o in OBJ}
    for r in range(0, 7):
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                c = (x + dx, y + dy)
                if inside(*c) and g[c[1]][c[0]] in '._,=-:' and all(
                        (c[0] + ax, c[1] + ay) not in taken for ax in (-1, 0, 1) for ay in (-1, 0, 1)):
                    return c
    ERROS.append('sem lugar livre perto de %s' % ((x, y),))
    return (x, y)

def obj_near(tipo, oid, x, y, nome, **kw):
    c = free_near(x, y)
    return obj(tipo, oid, c[0], c[1], nome, **kw)

REG = {
 12: ('Ordem aos guardas', 'Portões externos',
      'ORDENS DO COLISEU\n1. Todo alimento recolhido deve ser levado aos depósitos internos.\n2. Nenhum morador pode entrar sem autorização.\n3. Os corredores que levam à arena devem permanecer protegidos.\n4. Qualquer pessoa que tente alcançar o trono deve ser detida.\nO banquete pertence ao nosso líder.\n— Comando da Guarda'),
 13: ('Diário de um trabalhador', 'Depósitos e cozinhas',
      'Passo o dia carregando caixas para dentro deste lugar.\nEncontro nelas coisas que reconheço: os pães da padaria, as maçãs do pomar e até os potes de geleia que minha vizinha preparava para o festival.\nTudo é empilhado para o banquete do clone, enquanto os moradores se escondem sem saber o que vão comer.\nHoje deixei um pedaço de pão em uma caixa vazia, perto da saída de serviço. É pouco. Mas espero que alguém encontre.'),
 14: ('Relato de um guarda', 'Arquibancadas internas',
      'Um dos novos guardas perguntou por que nosso líder precisa de tanta comida. O capitão respondeu que isso não era da conta dele.\nMais tarde, vi o clone sozinho na arena. Havia mesas cheias diante do trono, mas ele parecia irritado. Mandou trazer mais.\nO capitão disse que os depósitos estavam quase vazios.\nO clone olhou para as portas e respondeu: "Então procurem onde ainda não procuraram."'),
 15: ('O último convite', 'Portão da arena final',
      'CONVITE PARA O ÚLTIMO BANQUETE\nAos que atravessaram minhas vilas e derrotaram meus guardiões:\nEntrem.\nTomaram meus celeiros. Destruíram minhas arenas. Acreditam que vieram salvar esta ilha.\nMas ainda não enfrentaram quem a conquistou.\nO banquete está servido.\n— Clone do Devorador'),
}
def registro(n, x, y):
    t, local, texto = REG[n]
    return obj('registro', 'registro_%d' % n, x, y, t, local=local, numero=n, texto=texto)

# ---- Caminho das fortalezas: a ponte do fosso
obj_near('fogueira', 'fogo_fortalezas', 232, 21, 'Fogueira da ponte de pedra')
obj_near('deco_texto', 'placa_fortalezas', 236, 18, 'Placa', texto='COLISEU DO BANQUETE  →  "Quem atravessa a ponte, entra para o banquete. Ou vira o prato."')
x_, y_ = spot_in('Quartel da estrada')
obj('investigar', 'diario_sentinela', x_, y_, 'Diário da sentinela', grupo='sentinela',
    texto='"O fosso só se atravessa pela ponte levadiça. A manivela fica na Torre do fosso, mas o capitão mandou guardar as duas chaves nas torres: uma no Forte da ponte e outra na Torre do vigia."')
x_, y_ = spot_in('Forte da ponte')
obj('coletar', 'chave_forte', x_, y_, 'Chave de ferro', grupo='chaves_torre', texto='Uma chave pesada pendurada num prego, ao lado da cama do sentinela.')
x_, y_ = spot_in('Torre do vigia')
obj('coletar', 'chave_vigia', x_, y_, 'Chave de bronze', grupo='chaves_torre', texto='A chave de bronze estava dentro de uma bota velha. Do alto da torre dá pra ver o coliseu inteiro.')
x_, y_ = spot_in('Torre do fosso')
obj('usar', 'manivela_fosso', x_, y_, 'Manivela da ponte do fosso', texto='As duas chaves destravam a manivela. Correntes rangem lá fora e a ponte do fosso desce sobre a água.')
obj_near('deco_texto', 'mirante_fortalezas', 258, 30, 'Mirante', texto='Lá embaixo, depois do fosso, o muro do coliseu ocupa o horizonte. Dá pra ouvir panelas batendo lá dentro... e uma risada grave, enorme.')

# ---- Portões do coliseu: braseiros na ordem do brasão
obj_near('fogueira', 'fogo_portoes', 240, 88, 'Fogueira dos portões')
x_, y_ = spot_in('Casa da guarda')
registro(12, x_, y_)
obj_near('investigar', 'mural_portoes', 262, 104, 'Brasão do portão', grupo='brasao',
         texto='Um brasão de pedra em cima do portão do coliseu: um GARFO, uma COROA e uma PANELA, nessa ordem, cada um sobre um braseiro. Uma placa: "O portão abre para quem acende o banquete na ordem do brasão."')
obj_near('lampiao', 'braseiro_garfo', 256, 92, 'Braseiro do garfo', grupo='braseiros', simbolo='garfo')
obj_near('lampiao', 'braseiro_coroa', 240, 126, 'Braseiro da coroa', grupo='braseiros', simbolo='coroa')
obj_near('lampiao', 'braseiro_panela', 258, 124, 'Braseiro da panela', grupo='braseiros', simbolo='panela')
obj_near('deco_texto', 'placa_coliseu', 264, 114, 'Portão do coliseu', texto='Um portão de ferro gigante, com dentes de garfo no lugar das grades.')

# ---- Corredores do banquete: servos presos e as migalhas até a cozinha
obj_near('fogueira', 'fogo_corredores', 276, 110, 'Fogueira dos corredores')
for k, (casa, nome, fala) in enumerate([
        ('Cela dos moradores', 'Seu Bento, o padeiro', '"Ele levou meus pães. Todos. Disse que um banquete de verdade não tem fim... Os trabalhadores deixam migalhas pelo caminho até a cozinha, pra ninguém se perder."'),
        ('Cela dos servos', 'Dona Rosa', '"Nos obrigam a servir o clone dia e noite. Na cozinha tem uma tranca de serviço: é por lá que passa a comida pros depósitos."'),
        ('Cela dos cozinheiros', 'Os irmãos Tico e Teco', '"A gente cozinhava no festival! Agora só fazemos comida pra UM. Ele come... e fica cada vez maior."')]):
    x_, y_ = spot_in(casa)
    obj('morador', 'servo_%d' % (k + 1), x_, y_, nome, grupo='servos', texto=fala)
migalhas = [(282, 111), (296, 110), (310, 112), (322, 110), (332, 111), (338, 122)]
for i, (x, y) in enumerate(migalhas):
    last = i == len(migalhas) - 1
    obj_near('rastro', 'migalha_%d' % (i + 1), x, y, 'Tranca de serviço' if last else 'Migalhas de pão', grupo='migalhas', ordem=i + 1,
             texto='Um pedaço de pão escondido numa caixa vazia, ao lado da porta de serviço da cozinha.' if last else 'Migalhas de pão no chão, seguindo pelo corredor...')
obj_near('usar', 'tranca_cozinha', 334, 122, 'Tranca da porta de serviço', texto='Você puxa a tranca. A porta de serviço range e abre para as cozinhas.')

# ---- Depósitos e cozinhas: grades com alavancas (mesmo sistema das pontes) e a chave da arquibancada
obj_near('fogueira', 'fogo_cozinhas', 300, 150, 'Fogueira das cozinhas')
x_, y_ = spot_in('Cozinha grande')
obj('investigar', 'cardapio', x_, y_, 'Cardápio do banquete', grupo='cardapio',
    texto='"CARDÁPIO DO CLONE — grãos, frutas e a despensa especial." Embaixo, a letra de um cozinheiro: "As grades dos depósitos se mexem juntas: cada alavanca abre uma e fecha outra. A chave da escada das arquibancadas está na despensa."')
x_, y_ = spot_in('Adega do banquete')
registro(13, x_, y_)
GRADES = ['grade_graos', 'grade_frutas', 'grade_despensa', 'grade_adega']
LEVERS = {'alavanca_cozinha_1': ['grade_graos', 'grade_frutas'], 'alavanca_cozinha_2': ['grade_frutas', 'grade_despensa'],
          'alavanca_cozinha_3': ['grade_despensa', 'grade_adega'], 'alavanca_cozinha_4': ['grade_adega']}
sols = []
for n in range(1, 5):
    for combo in itertools.combinations(LEVERS, n):
        st = {k: False for k in GRADES}
        for lv in combo:
            for gt in LEVERS[lv]:
                st[gt] = not st[gt]
        if all(st.values()):
            sols.append(combo)
assert len(sols) == 1, sols
lever_pos = {'alavanca_cozinha_1': (298, 142), 'alavanca_cozinha_2': (312, 142), 'alavanca_cozinha_3': (306, 152), 'alavanca_cozinha_4': (290, 152)}
lever_names = {'alavanca_cozinha_1': 'Alavanca dos grãos', 'alavanca_cozinha_2': 'Alavanca das frutas',
               'alavanca_cozinha_3': 'Alavanca do corredor', 'alavanca_cozinha_4': 'Alavanca da despensa'}
for lv, (x, y) in lever_pos.items():
    obj_near('alavanca', lv, x, y, lever_names[lv], grupo='alavancas_cozinha', alterna=LEVERS[lv])
x_, y_ = spot_in('Despensa do clone')
obj('coletar', 'chave_escada', x_, y_, 'Chave da escada', grupo='chave_escada', texto='No meio de pilhas de comida roubada, uma chave grande com um garfo gravado: a escada das arquibancadas.')
x_, y_ = spot_in('Depósito de grãos')
obj('coletar', 'saco_graos', x_, y_, 'Saco de grãos', grupo='provisoes', texto='Um saco de grãos do celeiro da vila. Dá pra devolver aos moradores depois.')
x_, y_ = spot_in('Depósito de frutas')
obj('coletar', 'caixa_frutas', x_, y_, 'Caixa de maçãs', grupo='provisoes', texto='As maçãs do pomar, ainda com a fita vermelha do festival.')
obj_near('usar', 'porta_escada', 307, 97, 'Porta da escada', texto='A chave gira com um estalo. A escada sobe para as arquibancadas internas.')

# ---- Arquibancadas internas: estátuas do clone viradas para o trono (a arena)
obj_near('fogueira', 'fogo_arquibancada', 300, 84, 'Fogueira das arquibancadas')
x_, y_ = spot_in('Camarote dos guardas')
registro(14, x_, y_)
def dir_para(x, y, tx, ty):
    dx, dy = tx - x, ty - y
    return (1 if dx > 0 else 3) if abs(dx) > abs(dy) else (2 if dy > 0 else 0)
for k, (sx, sy) in enumerate([(280, 52), (336, 44), (296, 12)]):
    c = free_near(sx, sy)
    alvo = dir_para(c[0], c[1], AX, AY)
    obj('espantalho', 'estatua_clone_%d' % (k + 1), c[0], c[1], 'Estátua do clone', grupo='estatuas_clone', alvo=alvo,
        inicio=(alvo + 2 + k) % 4, visual='estatua')
x_, y_ = spot_in('Sala do capitão')
obj('investigar', 'ordens_capitao', x_, y_, 'Ordens do capitão', grupo='capitao',
    texto='"A grade do túnel só abre quando as três estátuas do chefe olham para a arena. Ele gosta de ser admirado." Riscado embaixo: "e de comer".')

# ---- Portão da arena: o convite e a grade
registro(15, 305, 72)
obj('usar', 'mec_portao_arena', 312, 60, 'Roldana do portão da arena', texto='A roldana gira pesada. O portão da arena sobe... e um cheiro de banquete invade o túnel.')

ETAPAS3 = [
    {'id': 'f1', 'area': A0 + 0, 'tipo': 'investigar', 'grupo': 'sentinela', 'n': 1, 'texto': 'Procure o diário da sentinela no quartel da estrada'},
    {'id': 'f2', 'area': A0 + 0, 'tipo': 'coletar', 'grupo': 'chaves_torre', 'n': 2, 'texto': 'Pegue as 2 chaves das torres'},
    {'id': 'f3', 'area': A0 + 0, 'tipo': 'usar', 'alvo': 'manivela_fosso', 'abre': ['ponte_fosso'], 'texto': 'Baixe a ponte do fosso na Torre do fosso'},
    {'id': 'p1', 'area': A0 + 1, 'tipo': 'investigar', 'grupo': 'brasao', 'n': 1, 'texto': 'Examine o brasão do portão do coliseu'},
    {'id': 'p2', 'area': A0 + 1, 'tipo': 'sequencia', 'grupo': 'braseiros', 'ordem': ['braseiro_garfo', 'braseiro_coroa', 'braseiro_panela'],
     'abre': ['portao_coliseu_ext'], 'fim': 'Os três braseiros ardem juntos. O portão do coliseu se abre!',
     'erro': 'As chamas se apagam... essa não era a ordem do brasão.', 'texto': 'Acenda os 3 braseiros na ordem do brasão'},
    {'id': 'c1', 'area': A0 + 2, 'tipo': 'moradores', 'grupo': 'servos', 'n': 3, 'texto': 'Liberte os 3 grupos de moradores presos nos corredores'},
    {'id': 'c2', 'area': A0 + 2, 'tipo': 'rastro', 'grupo': 'migalhas', 'texto': 'Siga as migalhas de pão até a cozinha'},
    {'id': 'c3', 'area': A0 + 2, 'tipo': 'usar', 'alvo': 'tranca_cozinha', 'abre': ['porta_cozinhas'], 'texto': 'Abra a porta de serviço das cozinhas'},
    {'id': 'k1', 'area': A0 + 3, 'tipo': 'investigar', 'grupo': 'cardapio', 'n': 1, 'texto': 'Leia o cardápio do banquete na cozinha grande'},
    {'id': 'k2', 'area': A0 + 3, 'tipo': 'alavancas', 'grupo': 'alavancas_cozinha', 'portoes': GRADES, 'texto': 'Abra as 4 grades dos depósitos com as alavancas'},
    {'id': 'k3', 'area': A0 + 3, 'tipo': 'coletar', 'grupo': 'chave_escada', 'n': 1, 'texto': 'Pegue a chave da escada na despensa do clone'},
    {'id': 'k4', 'area': A0 + 2, 'tipo': 'usar', 'alvo': 'porta_escada', 'abre': ['escada_arquibancada'], 'texto': 'Destranque a escada das arquibancadas (corredor central)'},
    {'id': 's1', 'area': A0 + 4, 'tipo': 'investigar', 'grupo': 'capitao', 'n': 1, 'texto': 'Procure as ordens na sala do capitão'},
    {'id': 's2', 'area': A0 + 4, 'tipo': 'girar', 'grupo': 'estatuas_clone', 'abre': ['grade_tunel'],
     'fim': 'As três estátuas do clone encaram a arena. A grade do túnel sobe com um rangido!', 'texto': 'Vire as 3 estátuas do clone para a arena'},
    {'id': 'g1', 'area': A0 + 5, 'tipo': 'usar', 'alvo': 'mec_portao_arena', 'abre': ['portao_arena_final'], 'texto': 'Erga o portão da arena no fim do túnel'},
    {'id': 'z1', 'area': A0 + 6, 'tipo': 'chegar', 'rect': [AX - 10, AY - 10, AX + 10, AY + 10], 'texto': 'Entre na arena do Coliseu do Banquete'},
    {'id': 'z2', 'area': A0 + 6, 'tipo': 'chefe', 'chefe': 'clone_devorador', 'cel': [AX, AY - 4], 'texto': 'Derrote o Clone do Devorador'},
]
for e in ETAPAS3:
    e['ato'] = 3

# comida e baús
for (x, y) in [(238, 30), (230, 52), (256, 60), (232, 90), (258, 100), (236, 146), (262, 150), (290, 104), (318, 118),
               (284, 136), (330, 138), (290, 70), (330, 80), (286, 20), (330, 22)]:
    obj_near('comida', 'comida3_%d_%d' % (x, y), x, y, 'Comida')
for k, casa in enumerate(['Armaria', 'Guarita oeste', 'Alojamento dos guardas', 'Sala das bandejas', 'Lavanderia', 'Depósito de louças']):
    x_, y_ = spot_in(casa)
    obj('bau', 'bau3_%d' % k, x_, y_, 'Baú', **({'mimico': True} if k in (1, 4) else {}))

CASAS3 = []
for hi, hz in enumerate(HOUSES):
    x0, y0, w, h, side, pos, dw, wall, nome, cor = hz
    CASAS3.append({'rect': [x0, y0, x0 + w - 1, y0 + h - 1], 'nome': nome, 'cor': cor, 'pedra': wall == 'P'})
    ox, oy = {'n': (0, -1), 's': (0, 1), 'o': (-1, 0), 'l': (1, 0)}[side]
    dx0 = x0 + pos if side in 'ns' else (x0 if side == 'o' else x0 + w - 1)
    dy0 = y0 + pos if side in 'ol' else (y0 if side == 'n' else y0 + h - 1)
    ax, ay = (1, 0) if side in 'ns' else (0, 1)
    taken = {tuple(o['cel']) for o in OBJ}
    for c in [(dx0 + ox - ax, dy0 + oy - ay), (dx0 + ox + ax * dw, dy0 + oy + ay * dw), (dx0 + ox * 2 - ax, dy0 + oy * 2 - ay),
              (dx0 + ox * 2 + ax * dw, dy0 + oy * 2 + ay * dw), (dx0 + ox * 3, dy0 + oy * 3)]:
        if inside(*c) and g[c[1]][c[0]] in '._,=-:' and c not in taken:
            obj('deco_texto', 'placa_casa3_%d' % hi, c[0], c[1], nome, placa=True, texto='Placa na porta: "%s".' % nome)
            break

# ================================================================ junta com os Atos 1 e 2
ETAPAS = copy.deepcopy(A2.ETAPAS)
for e in ETAPAS:
    if e['id'] == 'g2':
        e['abre'] = ['saida_arena']   # o Mestre das Competições cai: a saída leste da Grande Arena abre
AREAS = A2.AREAS + AREAS3
ETAPAS += ETAPAS3
GATES.update(copy.deepcopy(A2.GATES))
ALLOBJ = copy.deepcopy(A2.ALLOBJ)
for o in ALLOBJ:
    if o['id'] == 'portao_coliseu':
        o['texto'] = 'Um portão enorme de ferro, soldado. A estrada para o Coliseu do Banquete sai pelo LESTE da arena, por uma ponte de pedra sobre o mar.'
ALLOBJ += OBJ

# ================================================================ relevo (só o leste é calculado aqui; o resto vem do Ato 2)
def area3_of(x, y):
    for i, a in enumerate(AREAS3):
        for r in a.get('extra', []):
            if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
                return i
    for i, a in enumerate(AREAS3):
        r = a['rect']
        if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
            return i
    return -1

def target(x, y):
    a = area3_of(x, y)
    n = noise(x * 0.5, y * 0.5, 0.8)
    if a == 0:   # estrada sobe das praias até o fosso
        return 3.5 + 0.6 * (n + 1.0) + min(2.5, max(0.0, (x - LX0) / 14.0))
    if a == 1:
        return 6.0
    if a in (2, 3, 5):
        return 6.0
    if a == 6:
        return 6.0
    if a == 4:
        d = ell(x, y, CX, CY, CRX, CRY)
        return 6.0 + max(0.0, min(4.0, (d - 0.5) * 9.0))   # degraus subindo até o muro
    return 3.0

def q(v, step=0.5):
    return round(v / step) * step

XA = 176   # daqui pro leste o relevo é refeito
HT = [list(r) + [0.0] * WN for r in A2.HT]
def walk(x, y):
    return inside(x, y) and g[y][x] not in BLOCK
def mexe(x, y):
    return x >= XA and y < LY1 + 8
for y in range(H):
    for x in range(XA, W):
        if not mexe(x, y):
            continue
        if x < W0 and (x, y) not in PONTE_MAR and not (y in range(16, 27) and g[y][x] in '=+'):
            continue      # a mata e a arena do Ato 2 ficam como estão (só a estrada e a ponte mudam)
        if g[y][x] == '~':
            HT[y][x] = 0.0
        elif (x, y) in PONTE_MAR or x < LX0 - 2:
            HT[y][x] = 3.0 if x >= W0 - 6 else HT[y][x]
        else:
            HT[y][x] = q(target(x, y))
changed = True
while changed:
    changed = False
    for y in range(LY1 + 8):
        for x in range(XA, W):
            if not walk(x, y):
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if walk(x + dx, y + dy) and HT[y][x] > HT[y + dy][x + dx] + 0.5:
                    if x + dx < W0 - 6 and (x + dx, y + dy) not in PONTE_MAR and x < W0 - 6:
                        continue
                    HT[y][x] = HT[y + dy][x + dx] + 0.5
                    changed = True
for y in range(LY1 + 8):
    for x in range(W0, W):
        if walk(x, y) or g[y][x] == '~':
            continue
        nb = [HT[y + dy][x + dx] for dx in range(-2, 3) for dy in range(-2, 3) if walk(x + dx, y + dy)]
        HT[y][x] = max(nb + [q(target(x, y))])
ALT = A1.ALT
RELEVO = [''.join(ALT[min(len(ALT) - 1, max(0, int(round(HT[y][x] / 0.25))))] for x in range(W)) for y in range(H)]

# ================================================================ validação
rows = [''.join(r) for r in g]
SWIM = set(map(tuple, A2.SWIM))
start = [(x, y) for y in range(H) for x in range(W) if rows[y][x] == 'S'][0]
def passable(x, y):
    return rows[y][x] not in BLOCK or (x, y) in SWIM
def bfs(src, closed):
    blocked = set(map(tuple, itertools.chain.from_iterable(GATES[k] for k in closed)))
    seen = {src: 0}
    dq = collections.deque([src])
    while dq:
        x, y = dq.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if inside(nx, ny) and passable(nx, ny) and (nx, ny) not in blocked and (nx, ny) not in seen:
                seen[(nx, ny)] = seen[(x, y)] + 1
                dq.append((nx, ny))
    return seen
by_id = {o['id']: o for o in ALLOBJ}
def step_objects(st):
    if st['tipo'] in ('ler', 'usar'):
        return [by_id[st['alvo']]]
    if st['tipo'] == 'sequencia':
        return [by_id[i] for i in st['ordem']]
    if st['tipo'] == 'rastro':
        return sorted([o for o in ALLOBJ if o.get('grupo') == st['grupo']], key=lambda o: o['ordem'])
    if st['tipo'] == 'chegar':
        x0, y0, x1, y1 = st['rect']
        return [{'id': 'chegar_' + st['id'], 'cel': [(x0 + x1) // 2, (y0 + y1) // 2]}]
    if st['tipo'] == 'chefe':
        return [{'id': 'chefe_' + st['id'], 'cel': st['cel']}]
    found = [o for o in ALLOBJ if o.get('grupo') == st['grupo']]
    assert len(found) >= st.get('n', 1), st
    return found
def near_seen(o, seen):
    c = tuple(o['cel'])
    return any((c[0] + dx, c[1] + dy) in seen for dx in (-1, 0, 1) for dy in (-1, 0, 1))
closed = set(GATES)
caminho = 0
pos = start
ORDEM3 = [st['area'] for st in ETAPAS3]
for i, st in enumerate(ETAPAS):
    seen = bfs(start, closed)
    if st.get('ato', 1) == 3:
        later = set()
        for st2 in ETAPAS[i + 1:]:
            if st2.get('ato') == 3 and st2['area'] != st['area'] and ORDEM3.index(st2['area']) > ORDEM3.index(st['area']):
                for o in step_objects(st2):
                    if tuple(o['cel']) in seen:
                        ERROS.append('vazamento: na etapa %s já dá pra chegar em %s (etapa %s)' % (st['id'], o['id'], st2['id']))
    elif st.get('ato', 1) == 2:
        for st2 in ETAPAS3:
            for o in step_objects(st2):
                if tuple(o['cel']) in seen:
                    ERROS.append('vazamento: no Ato 2 (%s) já dá pra chegar em %s do Ato 3' % (st['id'], o['id']))
                    break
    for o in step_objects(st):
        if not near_seen(o, seen):
            ERROS.append('etapa %s: %s não alcançável' % (st['id'], o['id']))
    if st.get('ato') == 3:
        d = bfs(pos, closed)
        for o in step_objects(st):
            c = tuple(o['cel'])
            nn = [(c[0] + dx, c[1] + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (c[0] + dx, c[1] + dy) in d]
            if nn:
                p2 = min(nn, key=lambda p: d[p])
                caminho += d[p2]
                pos = p2
    for k in st.get('abre', []):
        closed.discard(k)
    if st['tipo'] == 'alavancas':
        for k in st['portoes']:
            closed.discard(k)
seen_all = bfs(start, set())
for o in OBJ:
    if not near_seen(o, seen_all):
        ERROS.append('objeto inalcançável: %s em %s' % (o['id'], o['cel']))
seen_k = bfs(start, set(GRADES) | {'escada_arquibancada', 'grade_tunel', 'portao_arena_final'})
for lv in LEVERS:
    if not near_seen(by_id[lv], seen_k):
        ERROS.append('alavanca da cozinha inalcançável com as grades fechadas: %s' % lv)
lost = [(x, y) for y in range(LY1 + 4) for x in range(W0, W) if walk(x, y) and (x, y) not in seen_all]
left = set(lost)
while left:
    a = left.pop(); grp = [a]; stk = [a]
    while stk:
        cx, cy = stk.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nb = (cx + dx, cy + dy)
            if nb in left:
                left.discard(nb); grp.append(nb); stk.append(nb)
    for (x, y) in grp:
        g[y][x] = '#' if len(grp) > 40 else 'T'   # bolsões sem acesso viram rocha/mato
rows = [''.join(r) for r in g]

# ================================================================ monstros do Ato 3 (guia: quem aparece em cada região)
MOB3 = [
    (0, 'sentinela', 12, 2), (0, 'escudeiro', 8, 2), (0, 'vigia', 9, 2),
    (1, 'sentinela', 12, 3), (1, 'escudeiro', 9, 2), (1, 'arremessador', 10, 2),
    (2, 'garcom', 9, 2), (2, 'sentinela', 9, 2), (2, 'arremessador', 7, 2),
    (3, 'carrasco', 8, 1), (3, 'garcom', 6, 2), (3, 'arremessador', 7, 2),
    (4, 'vigia', 12, 2), (4, 'escudeiro', 10, 2), (4, 'sentinela', 10, 3),
    (5, 'campeao_coliseu', 1, 1), (5, 'sentinela', 2, 2),
]
INIM3 = []
_rm3 = random.Random(20270316)
_casa3 = set()
for (hx, hy, hw, hh, *_r) in HOUSES:
    for yy in range(hy, hy + hh):
        for xx in range(hx, hx + hw):
            _casa3.add((xx, yy))
_obj3 = {tuple(o['cel']) for o in OBJ}
_gate3 = {tuple(c) for k, cs in GATES.items() for c in cs if c[0] >= W0 - 40}
def _mob3_ok(x, y, a):
    if not inside(x, y) or rows[y][x] not in '._,=-:' or area3_of(x, y) != a or (x, y) in _gate3:
        return False
    if (x, y) in _casa3 and a not in (2, 3):
        return False
    if any(abs(x - ox) + abs(y - oy) < 3 for (ox, oy) in _obj3):
        return False
    if any(abs(x - gx) + abs(y - gy) < (3 if a == 5 else 5) for (gx, gy) in _gate3):
        return False
    if a == 0 and x < LX0 + 10 and abs(y - 21) < 8:
        return False    # a chegada da ponte fica livre
    return all(rows[y + dy][x + dx] not in BLOCK for dx in (-1, 0, 1) for dy in (-1, 0, 1) if inside(x + dx, y + dy))
for (a, tipo, n, bando) in MOB3:
    rs = [AREAS3[a]['rect']] + AREAS3[a].get('extra', [])
    feitos = tent = 0
    while feitos < n and tent < 8000:
        tent += 1
        rr = _rm3.choice(rs)
        x, y = _rm3.randint(rr[0], rr[2]), _rm3.randint(rr[1], rr[3])
        if not _mob3_ok(x, y, a):
            continue
        if any(abs(x - m['cel'][0]) + abs(y - m['cel'][1]) < (4 if a == 5 else 6) for m in INIM3):
            continue
        INIM3.append({'tipo': tipo, 'cel': [x, y], 'area': A0 + a, 'bando': bando})
        feitos += 1
    if feitos < n:
        ERROS.append('sem lugar para %s na área %s (%d/%d)' % (tipo, AREAS3[a]['nome'], feitos, n))

if '--png' in sys.argv:
    from PIL import Image, ImageDraw, ImageFont
    COR = {'~': (40, 110, 150), ',': (220, 200, 140), '.': (110, 140, 80), '=': (150, 120, 80), '-': (160, 160, 150),
           '_': (130, 90, 55), ':': (120, 105, 80), '+': (255, 60, 200), '#': (90, 85, 80), 'W': (90, 55, 35), 'P': (120, 115, 110),
           'T': (40, 75, 35), '|': (70, 50, 30), 'X': (180, 140, 60), 'S': (255, 255, 255), ';': (140, 120, 100)}
    Z = 4
    X0 = 140 if '--leste' in sys.argv else 0
    Y1 = 170 if '--leste' in sys.argv else H
    img = Image.new('RGB', ((W - X0) * Z, Y1 * Z))
    d = ImageDraw.Draw(img)
    for y in range(Y1):
        for x in range(X0, W):
            c = COR.get(rows[y][x], (255, 0, 0))
            if rows[y][x] not in '~':
                k = 0.7 + 0.06 * min(HT[y][x], 10.0) / 1.5
                c = tuple(min(255, int(v * k)) for v in c)
            d.rectangle([(x - X0) * Z, y * Z, (x - X0) * Z + Z - 1, y * Z + Z - 1], fill=c)
    TC = {'registro': (255, 255, 0), 'fogueira': (255, 120, 0), 'morador': (0, 255, 255), 'coletar': (255, 0, 0),
          'rastro': (255, 160, 200), 'usar': (0, 0, 255), 'investigar': (255, 255, 255), 'lampiao': (255, 230, 120),
          'alavanca': (200, 0, 255), 'espantalho': (255, 255, 255), 'bau': (130, 60, 0), 'comida': (0, 200, 0)}
    for o in ALLOBJ:
        if o['tipo'] in TC and o['cel'][1] < Y1 and o['cel'][0] >= X0:
            x, y = o['cel']
            x -= X0
            d.ellipse([x * Z - 3, y * Z - 3, x * Z + Z + 2, y * Z + Z + 2], fill=TC[o['tipo']], outline=(0, 0, 0))
    for m in INIM3:
        x, y = m['cel']
        d.rectangle([(x - X0) * Z, y * Z, (x - X0) * Z + 3, y * Z + 3], fill=(255, 0, 0))
    try:
        f = ImageFont.truetype('/home/user/scary-boys/jogo/assets/ui/Bungee.ttf', 14)
    except Exception:
        f = ImageFont.load_default()
    for a in AREAS3 + A2.AREAS2:
        r = a['rect']
        if r[1] < Y1:
            d.text((((r[0] + r[2]) / 2 - X0) * Z, (r[1] + r[3]) / 2 * Z), a['nome'], fill=(255, 255, 255), anchor='mm', font=f, stroke_width=3, stroke_fill=(0, 0, 0))
    img.save(sys.argv[sys.argv.index('--png') + 1])

if '--ver' in sys.argv:
    a, b, c, d = map(int, sys.argv[sys.argv.index('--ver') + 1].split(','))
    for y in range(b, d + 1):
        print('%3d %s' % (y, rows[y][a:c + 1]))
if ERROS:
    print('\n'.join(sorted(set(ERROS))))
    raise SystemExit(1)

print('Ilha da Fome (Atos 1, 2 e 3): mapa %dx%d (%d x %d m)' % (W, H, W * 2, H * 2))
print('Ato 3: %d etapas · %d objetos · caminho mínimo %d m · %d portões no total' % (len(ETAPAS3), len(OBJ), caminho * 2, len(GATES)))
print('Monstros: Ato 3 %d pontos (%d monstros)' % (len(INIM3), sum(m['bando'] for m in INIM3)))

ILHA = dict(A2.ILHA)
ILHA.update({
    'descricao': 'A Ilha da Fome, tomada pelo Clone do Devorador. Ato 1: o porto, a vila, os campos, o mercado e o Grande Celeiro. Ato 2: a Floresta da Competição, ao norte. Ato 3: o Coliseu do Banquete, do outro lado do mar.',
    'guardiao': 'Mestre da Despensa (Ato 1), Mestre das Competições (Ato 2) e o Clone do Devorador (boss final)',
    'chefe': 'clone_devorador',   # boss final: aparece girando no card do capítulo e no mapa do mundo
    'duracao': '2h10–2h40 (Atos 1, 2 e 3, com monstros)',
    'atos': A2.ILHA['atos'] + [
        {'n': 3, 'titulo': 'O Coliseu do Banquete', 'primeira_etapa': ETAPAS3[0]['id'], 'volta': [LX0 + 8, 21]},
    ],
    'final': [
        'O Clone do Devorador desaba no meio da arena. O banquete acabou.',
        'Os moradores saem das celas e dos esconderijos. Pela primeira vez em muito tempo, a comida da Ilha da Fome volta a ser dividida.',
    ],
    'missao': {'areas': AREAS, 'objetos': ALLOBJ, 'etapas': ETAPAS, 'portoes': GATES,
               'inimigos': A2.INIM1 + A2.INIM2 + INIM3, 'chefe': 'dono_despensa'},
    'casas': A2.CASAS1 + A2.CASAS2 + CASAS3,
    'relevo': RELEVO,
    'mapa': rows,
})

if __name__ == '__main__':
    path = sys.argv[1]
    data = json.load(open(path, encoding='utf-8'))
    caps = data['capitulos']
    caps[:] = [c for c in caps if c['id'] not in ('cap7', 'ilha1_ato1')]
    caps.insert(1, ILHA)
    for c in caps:
        if c['id'] == 'cap1':
            c['titulo'] = 'Tutorial — A Masmorra Esquecida'
        if c['id'] == 'cap8':
            c['titulo'] = 'Capítulo 7 — Ilha da Fome: A Floresta da Competição'
    json.dump(data, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent='\t')
