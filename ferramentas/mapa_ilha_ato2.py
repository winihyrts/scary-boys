## Ilha da Fome — Ato 2: A Floresta da Competição (continua o mapa do Ato 1 para o norte).
## Usa o gerador do Ato 1 (mapa_ilha_ato1.py) e cresce o mapa HN células pro norte: o Ato 1 inteiro desce HN linhas.
## Depois do Mestre da Despensa, a porta dos fundos do Grande Celeiro abre para a estrada da floresta.
## Rota (guia): pomar → trilhas → cachoeiras e pontes → primeira arena → ruínas → arena dos campeões → Grande Arena.
## Uso: python3 ferramentas/mapa_ilha_ato2.py jogo/data/capitulos.json [--png saida.png]
## (este script já inclui o Ato 1: rode só ele pra gravar o capítulo "Ilha da Fome" inteiro)
import json, sys, os, math, random, collections, itertools, copy

_argv = sys.argv
sys.argv = [_argv[0]]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mapa_ilha_ato1 as A1
sys.argv = _argv

HN = 160                       # linhas novas no norte
W = A1.W
H = HN + A1.H
noise = A1.noise
R = random.Random(20270101)
BLOCK = A1.BLOCK
g = [['~'] * W for _ in range(HN)] + [list(r) for r in A1.rows]
FIX = {}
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

def ring(cx, cy, rx, ry, ch, width=1.0, gaps=(), only=None):
    """Anel (elipse) de paredes; gaps = ângulos (graus) onde fica a abertura."""
    for y in range(int(cy - ry - 2), int(cy + ry + 3)):
        for x in range(int(cx - rx - 2), int(cx + rx + 3)):
            d = math.hypot((x - cx) / rx, (y - cy) / ry)
            if abs(d - 1.0) * min(rx, ry) <= width / 2.0 + 0.15:
                ang = math.degrees(math.atan2(y - cy, x - cx)) % 360
                if any(min(abs(ang - a), 360 - abs(ang - a)) < 9 for a in gaps):
                    continue
                if inside(x, y) and (only is None or g[y][x] in only):
                    g[y][x] = ch

def fill_ellipse(cx, cy, rx, ry, ch, only=None):
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            if math.hypot((x - cx) / rx, (y - cy) / ry) <= 1.0 and inside(x, y) and (only is None or g[y][x] in only):
                g[y][x] = ch

HOUSES = []   # (x0, y0, w, h, lado, pos, largura_porta, parede, nome, cor)
DOORS = []
def house(x0, y0, w, h, door, nome, wall='W', floor='_', door_w=2, cor=0):
    rect(x0, y0, x0 + w - 1, y0 + h - 1, floor)
    frame(x0, y0, x0 + w - 1, y0 + h - 1, wall)
    side, pos = door
    HOUSES.append((x0, y0, w, h, side, pos, door_w, wall, nome, cor))
    for k in range(door_w):
        dx = x0 + pos + k if side in 'ns' else (x0 if side == 'o' else x0 + w - 1)
        dy = y0 + pos + k if side in 'ol' else (y0 if side == 'n' else y0 + h - 1)
        DOORS.append((dx, dy, side))
        put(dx, dy, floor)
    # frente da porta livre
    ox, oy = {'n': (0, -1), 's': (0, 1), 'o': (-1, 0), 'l': (1, 0)}[side]
    for k in range(door_w):
        dx = x0 + pos + k if side in 'ns' else (x0 if side == 'o' else x0 + w - 1)
        dy = y0 + pos + k if side in 'ol' else (y0 if side == 'n' else y0 + h - 1)
        for s in (1, 2):
            if inside(dx + ox * s, dy + oy * s) and g[dy + oy * s][dx + ox * s] in 'T#X|':
                g[dy + oy * s][dx + ox * s] = '.'

def scatter(x0, y0, x1, y1, ch, chance, on='.'):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if inside(x, y) and g[y][x] in on and R.random() < chance:
                g[y][x] = ch

def forest(x0, y0, x1, y1, thr=0.45, seed=0, ch='T', on='.'):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if inside(x, y) and g[y][x] in on:
                v = noise(x * 1.9 + seed * 31, y * 1.7 - seed * 17, 1.3) + 0.25 * noise(x * 4.1, y * 3.7 + seed, 1.0)
                if v > thr:
                    g[y][x] = ch

def orchard(x0, y0, x1, y1, gap=3):
    for y in range(y0, y1 + 1, gap):
        for x in range(x0 + (y // gap) % 2, x1 + 1, gap):
            if inside(x, y) and g[y][x] in '.:':
                g[y][x] = 'T'

GATE_SPOTS = []
def wobble(points, amp, step=5, seed=0):
    out = [points[0]]
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        n = max(1, int(math.hypot(bx - ax, by - ay) / step))
        nx, ny = -(by - ay), (bx - ax)
        ln = math.hypot(nx, ny) or 1.0
        nx, ny = nx / ln, ny / ln
        for i in range(1, n + 1):
            t = i / n
            px, py = ax + (bx - ax) * t, ay + (by - ay) * t
            near = min([math.hypot(px - gx, py - gy) for gx, gy in GATE_SPOTS] + [99])
            k = 0.0 if i == n else amp * noise(px + seed * 13, py - seed * 7, 0.9) * min(1.0, max(0.0, (near - 6) / 10.0))
            out.append((px + nx * k, py + ny * k))
    return out

def belt(points, width, seed=0):
    pts = wobble(points, 6.0, step=4, seed=seed)
    line(pts, width, '#', only=set('.,'))
    for (px, py) in pts[::2]:
        r = 2.5 + 3.0 * (0.5 + 0.5 * noise(px * 1.7, py * 1.3))
        line([(px, py), (px + 0.1, py)], width + r * 2, 'T', only=set('.'))

GATES = {}
def gate(name, x0, y0, x1, y1, floor='+'):
    GATES[name] = [[x, y] for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)]
    rect(x0, y0, x1, y1, floor)

# ================================================================ costa do norte
for y in range(0, HN + 8):
    for x in range(W):
        mx = min(x - 6, W - 7 - x)
        my = y - 5
        if y >= HN - 12:
            my = 99
        if min(mx, my) + noise(x, y, 0.6) * 3.0 > 0:
            if y < HN or g[y][x] in '~,':
                g[y][x] = '.'
for y in range(0, HN):
    for x in range(W):
        if g[y][x] == '.' and any(inside(x + dx, y + dy) and g[y + dy][x + dx] == '~'
                                  for dx in range(-3, 4) for dy in range(-3, 4)):
            g[y][x] = ','

# ================================================================ costura: rocha entre o Ato 1 e o Ato 2
# A antiga costa norte do Ato 1 (linhas HN..HN+5) vira paredão; a única passagem é o quintal dos fundos do celeiro.
for x in range(4, W - 4):
    top = HN - 5 + int(round(2.5 * noise(x * 0.7, 3.0, 1.0)))
    for y in range(top, HN + 6):
        if g[y][x] != '~':
            g[y][x] = '#'
for y in range(HN + 6, HN + 9):
    for x in range(W):
        if g[y][x] == ',':
            g[y][x] = '.'
for y in range(HN - 12, HN - 4):
    for x in range(4, W - 4):
        if g[y][x] in '.,' and R.random() < 0.25 + 0.06 * (y - HN + 12):
            g[y][x] = 'T'
# quintal dos fundos do Grande Celeiro: murado, só se entra pela porta dos fundos (abre quando o Mestre cai)
CEL_Y = HN + 8                       # parede norte do celeiro
QX0, QX1 = 100, 115
rect(QX0, HN - 8, QX1, CEL_Y - 1, '-')
for y in range(HN - 2, CEL_Y + 1):
    put(QX0 - 1, y, 'P'); put(QX1 + 1, y, 'P')
gate('porta_fundos', 106, CEL_Y, 109, CEL_Y)
line([(107.5, HN - 9), (107.5, HN - 20)], 6, '=')

# ================================================================ áreas do Ato 2
AREAS2 = [
    {'nome': 'Pomar abandonado', 'rect': [60, 118, 150, 152], 'extra': [[QX0, HN - 8, QX1, CEL_Y - 1]]},
    {'nome': 'Trilhas da floresta', 'rect': [6, 100, 57, 152], 'extra': [[58, 100, 152, 116]]},
    {'nome': 'Cachoeiras e pontes antigas', 'rect': [154, 40, 207, 152]},
    {'nome': 'Primeira arena abandonada', 'rect': [60, 62, 152, 98]},
    {'nome': 'Ruínas da competição', 'rect': [6, 4, 57, 98]},
    {'nome': 'Arena dos campeões', 'rect': [60, 4, 117, 60], 'extra': [[118, 40, 152, 60]]},
    {'nome': 'Grande Arena da Floresta', 'rect': [119, 4, 207, 38]},
]
A0 = len(A1.AREAS)  # índice da primeira área do Ato 2 (as do Ato 1 vêm antes)

# portões entre as áreas (a divisa fica reta perto deles)
GATE_SPOTS += [(58, 136), (153, 108), (153, 80), (58, 80), (58, 30), (118, 22)]
belt([(58, 117), (153, 117)], 5, 11)           # pomar | trilha do norte
belt([(58, 117), (58, 154)], 5, 12)            # pomar | trilhas
belt([(153, 36), (153, 154)], 5, 13)           # cachoeiras | resto
belt([(4, 99), (153, 99)], 5, 14)              # trilhas | arena e ruínas
belt([(58, 2), (58, 99)], 5, 15)               # ruínas | arenas
belt([(58, 61), (153, 61)], 5, 16)             # campeões | primeira arena
belt([(118, 2), (118, 39)], 5, 17)             # campeões | grande arena
belt([(118, 39), (209, 39)], 5, 18)            # grande arena | cachoeiras e campeões

# ---------------------------------------------------------------- Pomar abandonado (centro, logo atrás do celeiro)
line([(107.5, HN - 9), (107, 140), (100, 132), (92, 128), (75, 132), (62, 136)], 3, '=')
line([(107, 140), (118, 134), (130, 132), (146, 130)], 3, '=')
for (x0, y0, x1, y1) in [(64, 120, 88, 127), (112, 120, 150, 127), (66, 141, 96, 151), (116, 139, 132, 151)]:
    rect(x0, y0, x1, y1, ':', only='.')
    orchard(x0 + 1, y0 + 1, x1 - 1, y1 - 1, gap=3)
house(66, 128, 11, 8, ('s', 4), 'Casa do pomareiro', cor=2)
house(82, 121, 9, 7, ('s', 3), 'Cozinha do pomar', cor=5)
house(122, 120, 15, 8, ('s', 6), 'Galpão das frutas', cor=1)
house(136, 138, 9, 9, ('o', 3), 'Prensa de sucos', wall='P', cor=3)
house(98, 143, 7, 6, ('l', 2), 'Casinha da Lia', cor=6)
fill_ellipse(124, 144, 4, 3, '~')                 # açude do pomar
for (x, y) in [(127, 125), (128, 125), (125, 122), (131, 122), (132, 122)]:
    put(x, y, 'X')                                # caixotes de fruta no galpão
scatter(60, 118, 150, 152, 'X', 0.01)

# ---------------------------------------------------------------- Trilhas da floresta (oeste + trilha do norte)
forest(6, 100, 57, 152, thr=0.05, seed=21)
forest(58, 100, 152, 116, thr=0.15, seed=22)
trail = [(57, 136), (46, 140), (34, 146), (20, 138), (14, 124), (22, 110), (36, 104), (52, 108), (70, 107),
         (90, 110), (108, 106), (126, 109), (142, 107), (153, 108)]
line(trail, 3, '=')
line([(34, 146), (40, 128), (22, 110)], 2, '=')      # atalho pelo meio da mata
line([(46, 140), (50, 124), (36, 104)], 2, '=')
house(14, 126, 9, 7, ('l', 2), 'Cabana do caçador', cor=4)
house(8, 103, 9, 6, ('l', 2), 'Cabana do lenhador', cor=7)
line([(17, 105.5), (22, 110)], 2, '=')
rect(26, 140, 34, 146, '.', only='T')
for (x, y) in [(27, 141), (29, 141), (31, 141), (33, 143), (27, 145)]:
    put(x, y, 'X')                                # barracas do acampamento queimado
rect(96, 102, 108, 113, '.', only='T')            # clareira do riacho
fill_ellipse(102, 110, 3, 2, '~')

# ---------------------------------------------------------------- Cachoeiras e pontes antigas (leste)
# terraços: o rio desce do penhasco do norte em cachoeiras até a curva grande, e sai pro mar pelo leste
RIO = [(196, 40), (195, 50), (190, 58), (189, 66), (186, 76), (184, 86), (182, 92)]
line(RIO, 3, '~')
line([(182, 92), (170, 93), (158, 93)], 3, '~')    # braço oeste até o poço da pedra
line([(182, 92), (196, 95), (209, 96)], 3, '~')    # braço leste até o mar
fill_ellipse(158, 93, 3, 3, '~')
for (yy, gap) in [(57, (163, 168)), (75, (198, 203))]:   # paredões dos terraços (com rampa)
    for x in range(154, 208):
        if g[yy][x] in '.,' and not gap[0] <= x <= gap[1]:
            put(x, yy, '#'); put(x, yy + 1, '#')
# pontes antigas (levadiças): atravessam o rio grande
gate('ponte_velha_a', 164, 91, 166, 95)
gate('ponte_velha_b', 175, 91, 177, 95)
gate('ponte_velha_c', 200, 93, 202, 98)
gate('ponte_velha_d', 188, 90, 190, 97)
house(162, 132, 11, 8, ('n', 4), 'Casa do barqueiro', cor=0)
house(186, 118, 9, 7, ('o', 3), 'Depósito de cordas', cor=3)
house(170, 64, 13, 8, ('s', 5), 'Abrigo das famílias', cor=6)
house(192, 80, 6, 6, ('s', 2), 'Torre do vigia', wall='P', cor=1)
line([(154, 108), (165, 110), (176, 116), (190, 112), (200, 104)], 2, '=')
line([(165, 110), (165, 98)], 2, '=')
line([(176, 116), (176, 98)], 2, '=')
line([(200, 104), (201, 100)], 2, '=')
line([(165, 88), (166, 72), (176, 72)], 2, '=')
line([(176, 88), (180, 80), (155, 80)], 2, '=')
forest(154, 100, 207, 152, thr=0.35, seed=23)
forest(154, 40, 207, 90, thr=0.5, seed=24)
scatter(154, 100, 207, 152, 'X', 0.006)

# ---------------------------------------------------------------- Primeira arena abandonada (centro)
AR1 = (104, 80)
fill_ellipse(AR1[0], AR1[1], 17, 11, ',', only='.T')
ring(AR1[0], AR1[1], 17, 11, 'P', 1.0, gaps=(0, 180, 90, 270))
ring(AR1[0], AR1[1], 20, 14, 'X', 1.0, gaps=(0, 180, 90, 270, 45, 135, 225, 315), only='.')  # arquibancadas
line([(60, 80), (85, 80)], 3, '=')
line([(124, 80), (153, 80)], 3, '=')
line([(104, 92), (104, 98)], 2, '=')
house(66, 64, 12, 8, ('s', 5), 'Bilheteria da arena', cor=2)
house(132, 64, 11, 9, ('s', 4), 'Vestiário da primeira arena', wall='P', cor=5)
house(72, 88, 8, 7, ('n', 3), 'Barraca dos prêmios', cor=4)
forest(60, 62, 152, 98, thr=0.6, seed=25)
for (x, y) in [(98, 78), (110, 83), (104, 74)]:
    put(x, y, 'X')                                # obstáculos da antiga corrida

# ---------------------------------------------------------------- Ruínas da competição (noroeste)
line([(58, 80), (44, 78), (30, 70), (24, 56), (30, 40), (44, 32), (58, 30)], 3, '-')
line([(30, 70), (14, 76), (12, 90)], 2, '=')
line([(24, 56), (12, 50), (12, 30), (22, 14), (40, 10)], 2, '=')
for (x0, y0, w, h) in [(16, 60, 10, 8), (36, 48, 9, 7), (14, 36, 8, 8), (34, 16, 11, 7), (44, 62, 8, 6)]:
    frame(x0, y0, x0 + w - 1, y0 + h - 1, 'P')
    rect(x0 + 1, y0 + 1, x0 + w - 2, y0 + h - 2, '_')
    for k in range(w + h):                           # paredes caídas (ruína)
        if R.random() < 0.45:
            if k < w: put(x0 + k, y0 + (h - 1) * (k % 2), '_' if R.random() < 0.6 else 'X')
            else: put(x0 + (w - 1) * (k % 2), y0 + (k - w) % h, '_' if R.random() < 0.6 else 'X')
house(10, 84, 10, 8, ('n', 4), 'Antiga casa dos juízes', wall='P', cor=7)
house(40, 86, 9, 7, ('n', 3), 'Oficina dos troféus', cor=0)
for k in range(14):                                  # colunas quebradas
    a = k / 14 * math.tau
    put(int(31 + 9 * math.cos(a)), int(56 + 6 * math.sin(a)), '#')
forest(6, 4, 57, 98, thr=0.35, seed=26)
scatter(6, 4, 57, 98, 'X', 0.012)

# ---------------------------------------------------------------- Arena dos campeões (norte)
AR2 = (88, 30)
fill_ellipse(AR2[0], AR2[1], 14, 10, ',', only='.T')
ring(AR2[0], AR2[1], 14, 10, 'P', 1.0, gaps=(180, 0, 90))
ring(AR2[0], AR2[1], 17, 13, 'X', 1.0, gaps=(180, 0, 90, 30, 150, 210, 330), only='.')
house(64, 6, 12, 8, ('s', 5), 'Vestiários dos campeões', wall='P', cor=3)
house(98, 46, 9, 7, ('n', 3), 'Sala dos troféus', cor=1)
house(126, 46, 10, 7, ('o', 3), 'Posto da ponte', cor=6)
line([(58, 30), (74, 30)], 3, '-')
line([(102, 30), (118, 22)], 3, '-')
line([(88, 40), (88, 52), (110, 52), (126, 49)], 2, '=')
forest(60, 4, 152, 60, thr=0.45, seed=27)

# ---------------------------------------------------------------- Grande Arena da Floresta (nordeste) + estrada fechada pro coliseu
AR3 = (162, 21)
fill_ellipse(AR3[0], AR3[1], 22, 12, ',', only='.T,')
ring(AR3[0], AR3[1], 22, 12, 'P', 1.0, gaps=(180, 270))
ring(AR3[0], AR3[1], 25, 15, 'X', 1.0, gaps=(180, 270, 220, 320, 0), only='.')
line([(118, 22), (140, 21)], 3, '-')
line([(162, 9), (162, 3)], 3, '-')
for x in range(158, 167):
    put(x, 2, 'P')                                   # portão fechado do coliseu (Ato 3)
forest(119, 4, 207, 38, thr=0.5, seed=28)
for (x, y) in [(150, 18), (174, 24), (162, 14), (156, 27), (170, 16)]:
    put(x, y, 'X')                                   # cobertura na arena

# ---------------------------------------------------------------- detalhes das arenas: pista, emblema no meio, palanque e colunas nas entradas
def arena_detalhe(cx, cy, rx, ry, palanque):
    ring(cx, cy, rx - 2.2, ry - 2.2, '-', 1.0, only=',')          # pista de corrida em volta
    fill_ellipse(cx, cy, 3.2, 2.2, '-', only=',')                  # emblema de pedra no meio
    fill_ellipse(cx, cy, 1.4, 1.0, '_', only='-')
    px, py, pw = palanque
    rect(px, py, px + pw, py + 1, '_', only=',-')                  # palanque dos juízes (tábuas)
    for k in range(0, pw + 1, 3):
        put(px + k, py - 1, 'X') if g[py - 1][px + k] in ',-' else None
arena_detalhe(AR1[0], AR1[1], 17, 11, (98, 71, 12))
arena_detalhe(AR2[0], AR2[1], 14, 10, (82, 22, 10))
arena_detalhe(AR3[0], AR3[1], 22, 12, (154, 11, 16))
for (cx, cy, rx, ry, gaps) in [(AR1[0], AR1[1], 17, 11, (0, 180, 90, 270)), (AR2[0], AR2[1], 14, 10, (180, 0, 90)), (AR3[0], AR3[1], 22, 12, (180, 270))]:
    for a in gaps:                                                 # colunas de pedra dos dois lados de cada entrada
        for sgn in (-1, 1):
            ang = math.radians(a + sgn * 11)
            x, y = int(round(cx + (rx + 0.5) * math.cos(ang))), int(round(cy + (ry + 0.5) * math.sin(ang)))
            if g[y][x] in '.,T-=X':
                put(x, y, '#')
# quintal dos fundos: caixotes e sacos encostados nos muros, uma carroça largada
for y in range(HN - 7, CEL_Y - 1, 3):
    put(QX0, y, 'X'); put(QX1, y + 1, 'X')
rect(103, HN - 1, 105, HN, 'X')

# ---------------------------------------------------------------- detalhes espalhados
# riacho que desce da clareira das trilhas e passa ao lado do pomar (o caderno fala dele)
line([(102, 112), (100, 114)], 2, '~')
# pedras grandes e troncos caídos pela mata
for (x0, y0, x1, y1, n) in [(6, 100, 57, 152, 26), (154, 100, 207, 152, 18), (154, 40, 207, 90, 16), (6, 4, 57, 98, 22),
                            (60, 4, 152, 60, 16), (119, 4, 207, 38, 10), (60, 62, 152, 98, 10)]:
    for _ in range(n):
        x, y = R.randint(x0, x1), R.randint(y0, y1)
        if g[y][x] in '.T' and not any(g[y + dy][x + dx] in '=-+_' for dx in range(-2, 3) for dy in range(-2, 3) if inside(x + dx, y + dy)):
            if R.random() < 0.6:
                for (dx, dy) in [(0, 0), (1, 0), (0, 1), (1, 1)][:R.randint(1, 4)]:
                    put(x + dx, y + dy, '#')
            else:
                for k in range(R.randint(2, 4)):
                    put(x + k, y, 'X')
# poços embaixo das cachoeiras (onde o rio cai dos paredões)
fill_ellipse(189, 60, 3, 2, '~')
fill_ellipse(186, 79, 3, 2, '~')
# campo de treino dos campeões: bonecos e cercas
for k in range(5):
    put(70 + k * 4, 50, 'X')
frame(66, 46, 90, 55, '|'); put(78, 46, '.'); put(79, 46, '.'); put(66, 50, '.'); put(66, 51, '.')
# mais mata nas trilhas (fechada, só as trilhas abertas)
forest(6, 100, 57, 152, thr=0.2, seed=31)
# flores e plantação nova entre as árvores do pomar
scatter(60, 118, 150, 152, ':', 0.03)

# portões entre áreas
gate('porteira_pomar', 56, 134, 60, 137)
gate('cancela_trilha', 151, 107, 155, 109)
gate('portao_arena1', 151, 79, 155, 81)
gate('portao_ruinas', 56, 79, 60, 81)
gate('portao_campeoes', 56, 29, 60, 31)
gate('portao_honra', 116, 21, 120, 23)
# passagem livre dos dois lados de cada portão (a mata da divisa não fecha a entrada)
for (gn, ax) in [('porteira_pomar', 'x'), ('cancela_trilha', 'x'), ('portao_arena1', 'x'), ('portao_ruinas', 'x'),
                 ('portao_campeoes', 'x'), ('portao_honra', 'x')]:
    xs = [c[0] for c in GATES[gn]]; ys = [c[1] for c in GATES[gn]]
    for y in range(min(ys), max(ys) + 1):
        for x in range(min(xs) - 8, max(xs) + 9):
            if inside(x, y) and g[y][x] in 'T#X' and not (min(xs) <= x <= max(xs)):
                g[y][x] = '='

# ================================================================ objetos, etapas e registros
OBJ = []
def obj(tipo, oid, x, y, nome, **kw):
    assert inside(x, y), oid
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if inside(x + dx, y + dy) and g[y + dy][x + dx] == 'T':
                g[y + dy][x + dx] = '.'
    if g[y][x] in BLOCK:
        ERROS.append('objeto em célula bloqueada: %s (%d,%d) = %r' % (oid, x, y, g[y][x]))
    d = {'tipo': tipo, 'id': oid, 'cel': [x, y], 'nome': nome}
    d.update(kw)
    OBJ.append(d)
    return d

def house_by(nome):
    return [hz for hz in HOUSES if hz[8] == nome][0]

def spot_in(nome):
    """Lugar encostado na parede dentro da casa, longe da porta e de outros objetos."""
    x0, y0, w, h = house_by(nome)[:4]
    taken = {tuple(o['cel']) for o in OBJ}
    best = None
    for y in range(y0 + 1, y0 + h - 1):
        for x in range(x0 + 1, x0 + w - 1):
            if g[y][x] != '_' or any((x + ax, y + ay) in taken for ax in range(-2, 3) for ay in range(-2, 3)):
                continue
            walls = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if g[y + dy][x + dx] in 'WP')
            near_door = any((x + dx, y + dy) in [(d[0], d[1]) for d in DOORS] for dx in range(-2, 3) for dy in range(-2, 3))
            if walls == 0 or near_door:
                continue
            sc = walls * 10 + R.random()
            if best is None or sc > best[0]:
                best = (sc, x, y)
    assert best, nome
    return best[1], best[2]

REG = {
 7: ('Caderno de receitas', 'Pomar abandonado',
     'Se alguém da vila encontrar esta página: seguimos pela trilha do pomar, perto do riacho.\nTrouxemos o que conseguimos carregar. Não é muito, mas dividimos entre as famílias antes de sair.\nA pequena Lia perguntou quando poderíamos voltar para casa. Ninguém soube responder.\nSe a estrada estiver segura, procurem o abrigo perto das cachoeiras. Deixamos uma cesta junto à árvore marcada.'),
 8: ('Cartaz da antiga competição', 'Primeira arena abandonada',
     'PROVAS DO FESTIVAL\nVenha participar da corrida pelo pomar, do desafio das cestas e da disputa amistosa do banquete!\nNão importa quem chegar primeiro: o prêmio será dividido na praça, junto com todos os participantes.\nInscrições abertas a partir do amanhecer.\nEscrito por cima, em tinta escura: "As regras mudaram. Agora, só os vencedores comem."'),
 9: ('Registro de um vigia', 'Torre próxima às pontes antigas',
     'Vimos a coluna de fumaça subir da direção do mercado.\nPouco depois, os primeiros guardas chegaram à floresta. Não vieram procurar os moradores. Vieram ocupar as pontes e fechar as trilhas.\nQuem tentava passar era obrigado a entregar a comida que carregava. Nosso grupo tentou alcançar a arena antiga, mas já havia homens armados esperando lá.\nEles diziam trabalhar para o Mestre das Competições. Nunca ouvi esse nome em nenhum festival da ilha.'),
 10: ('Relato de um antigo competidor', 'Vestiários de uma arena',
      'Morador: "Estas arenas eram para diversão. Ninguém precisava lutar para conseguir comida."\nMestre das Competições: "E foi por isso que vocês perderam a ilha."\nMorador: "Nós abrimos as portas para vocês."\nMestre das Competições: "Exatamente."\nEle mandou seus homens levarem nosso estoque e disse que o vencedor de cada disputa receberia uma refeição.\nVi um dos vencedores sair com um pedaço de pão. O resto da comida foi levado para o coliseu.'),
 11: ('Bilhete da ponte', 'Antes da Grande Arena da Floresta',
      'Para quem ainda estiver tentando chegar ao outro lado:\nO Mestre das Competições guarda a passagem para o coliseu. Seus homens patrulham as trilhas e colocaram armadilhas perto das ruínas.\nAlguns de nós conseguiram escapar pelos caminhos da cachoeira, mas a passagem principal continua fechada.\nSe alguém conseguir derrotá-lo, talvez seja possível chegar ao clone. A ilha ainda é nossa. Só precisamos encontrá-la de novo.\n— Um morador da vila'),
}
def registro(n, casa):
    t, local, texto = REG[n]
    x, y = spot_in(casa)
    return obj('registro', 'registro_%d' % n, x, y, t, local=local, numero=n, texto=texto)

# ---- Pomar
obj('fogueira', 'fogo_pomar', 104, 146, 'Fogueira do pomar')
registro(7, 'Cozinha do pomar')
obj('investigar', 'arvore_marcada', 86, 145, 'Árvore marcada', grupo='arvore',
    texto='Uma fita vermelha amarrada no tronco e uma cesta vazia caída no chão. Riscado na casca: "3 cestas — levem ao abrigo das cachoeiras". Outras cestas ficaram espalhadas pelo pomar.')
obj('coletar', 'cesta_galpao', 130, 124, 'Cesta de frutas', grupo='cestas', texto='Uma cesta de maçãs escondida atrás dos caixotes do galpão.')
obj('coletar', 'cesta_acude', 120, 147, 'Cesta de frutas', grupo='cestas', texto='Uma cesta de peras, na beira do açude.')
obj('coletar', 'cesta_prensa', spot_in('Prensa de sucos')[0], spot_in('Prensa de sucos')[1], 'Cesta de frutas', grupo='cestas', texto='Uma cesta de laranjas, ao lado da prensa.')
x_, y_ = spot_in('Casa do pomareiro')
obj('investigar', 'casa_pomareiro', x_, y_, 'Casa do pomareiro', grupo='pomar_casa',
    texto='O pomareiro deixou um bilhete na mesa: "A porteira oeste está travada por dentro. A trava fica no poste ao lado. Quem for pelas trilhas, cuidado com as armadilhas."')
obj('usar', 'trava_porteira', 63, 139, 'Trava da porteira', texto='Você solta a trava. A porteira das trilhas se abre rangendo.')
obj('deco_texto', 'placa_pomar', 104, 150, 'Placa', texto='POMAR DO FESTIVAL  —  "Colha o que precisar, deixe o resto para o vizinho."')

# ---- Trilhas
obj('fogueira', 'fogo_trilhas', 48, 136, 'Fogueira da trilha')
obj('morador', 'familia_cabana', spot_in('Cabana do caçador')[0], spot_in('Cabana do caçador')[1], 'Dona Inês e os filhos', grupo='familias_trilha',
    texto='"Ainda bem! Viemos do celeiro pela trilha. Os outros seguiram as marcas nas árvores, para o leste, até a cancela da cachoeira."')
obj('morador', 'familia_acampamento', 30, 143, 'Seu Afonso', grupo='familias_trilha',
    texto='"Queimaram nossas barracas. Os guardas usam armadilhas de espinho nas trilhas — olhe onde pisa."')
obj('morador', 'familia_clareira', 99, 106, 'A pequena Lia', grupo='familias_trilha',
    texto='"Você achou o caderno da mamãe? Ela disse que o abrigo fica perto das cachoeiras. Eu me perdi seguindo as marcas nas árvores..."')
marcas = [(52, 108), (66, 107), (84, 109), (102, 107), (120, 108), (138, 107), (148, 110)]
for i, (x, y) in enumerate(marcas):
    last = i == len(marcas) - 1
    obj('rastro', 'marca_trilha_%d' % (i + 1), x, y, 'Cancela da cachoeira' if last else 'Marca na árvore',
        grupo='rastro_trilha', ordem=i + 1,
        texto='A trilha termina numa cancela de troncos. Do outro lado, barulho de água caindo.' if last else 'Um corte em forma de seta no tronco, apontando para o leste...')
obj('usar', 'mecanismo_cancela', 147, 112, 'Roldana da cancela', texto='Você gira a roldana e a cancela de troncos sobe.')
obj('deco_texto', 'placa_trilhas', 50, 133, 'Placa', texto='TRILHAS DA FLORESTA  ←  Cabana do caçador  ·  Cachoeiras →')

# ---- Cachoeiras: puzzle das pontes antigas (mesmo sistema das alavancas do Ato 1)
obj('fogueira', 'fogo_cachoeira', 160, 114, 'Fogueira da cachoeira')
PONTES = ['ponte_velha_a', 'ponte_velha_b', 'ponte_velha_c', 'ponte_velha_d']
LEVERS = {'alavanca_rio_1': ['ponte_velha_a', 'ponte_velha_b'], 'alavanca_rio_2': ['ponte_velha_b', 'ponte_velha_d'],
          'alavanca_rio_3': ['ponte_velha_a', 'ponte_velha_d', 'ponte_velha_c'], 'alavanca_rio_4': ['ponte_velha_b', 'ponte_velha_c']}
sols = []
for n in range(1, 5):
    for combo in itertools.combinations(LEVERS, n):
        st = {k: False for k in PONTES}
        for lv in combo:
            for gt in LEVERS[lv]:
                st[gt] = not st[gt]
        if all(st.values()):
            sols.append(combo)
assert len(sols) == 1 and len(sols[0]) == 3, sols
lever_pos = {'alavanca_rio_1': (160, 104), 'alavanca_rio_2': (172, 104), 'alavanca_rio_3': (186, 106), 'alavanca_rio_4': (196, 108)}
lever_names = {'alavanca_rio_1': 'Alavanca da ponte de pedra', 'alavanca_rio_2': 'Alavanca da ponte do moinho',
               'alavanca_rio_3': 'Alavanca da ponte da cascata', 'alavanca_rio_4': 'Alavanca da ponte do mar'}
for lv, (x, y) in lever_pos.items():
    obj('alavanca', lv, x, y, lever_names[lv], grupo='alavancas_rio', alterna=LEVERS[lv])
x_, y_ = spot_in('Casa do barqueiro')
obj('investigar', 'diario_barqueiro', x_, y_, 'Diário do barqueiro', grupo='barqueiro',
    texto='"Os guardas ergueram as quatro pontes antigas. Cada alavanca da margem mexe em mais de uma ponte: puxe errado e uma ponte que desceu volta a subir. As luzes do painel mostram quais estão abaixadas."')
registro(9, 'Torre do vigia')
x_, y_ = spot_in('Abrigo das famílias')
obj('usar', 'abrigo', x_, y_, 'Mesa do abrigo', texto='Você deixa as três cestas na mesa do abrigo. As famílias escondidas aparecem, agradecidas: "Pela trilha alta, depois do paredão, dá pra chegar à arena antiga. A tranca do portão fica perto do riacho."')
obj('usar', 'tranca_arena', 158, 84, 'Tranca do portão da arena', texto='A tranca cede. O portão da primeira arena se abre.')
obj('deco_texto', 'mirante_cachoeira', 166, 56, 'Mirante da cachoeira', texto='A água despenca do paredão em duas quedas até a curva grande do rio. Lá longe, ao sul, o telhado do Grande Celeiro.')
obj('fogueira', 'fogo_abrigo', 168, 73, 'Fogueira do abrigo')

# ---- Primeira arena: gongos das provas (ordem no cartaz)
obj('fogueira', 'fogo_arena1', 140, 84, 'Fogueira da arena')
registro(8, 'Bilheteria da arena')
x_, y_ = spot_in('Vestiário da primeira arena')
obj('investigar', 'quadro_provas', x_, y_, 'Quadro das provas', grupo='quadro',
    texto='"ORDEM DAS PROVAS: 1º a corrida pelo pomar · 2º o desafio das cestas · 3º a disputa do banquete. Bata o gongo de cada prova para abrir o portão do oeste."')
obj('sino', 'gongo_corrida', 92, 74, 'Gongo da corrida', grupo='gongos', simbolo='praia')
obj('sino', 'gongo_cestas', 116, 86, 'Gongo das cestas', grupo='gongos', simbolo='praca')
obj('sino', 'gongo_banquete', 104, 86, 'Gongo do banquete', grupo='gongos', simbolo='terraco')
obj('deco_texto', 'placa_arena1', 128, 82, 'Placa', texto='PRIMEIRA ARENA DO FESTIVAL  —  "Aqui todo mundo ganha."  (alguém riscou o "todo mundo")')

# ---- Ruínas: estátuas dos campeões olhando para a arena deles
obj('fogueira', 'fogo_ruinas', 50, 76, 'Fogueira das ruínas')
x_, y_ = spot_in('Antiga casa dos juízes')
obj('investigar', 'mural_ruinas', x_, y_, 'Livro dos juízes', grupo='mural',
    texto='"Os três campeões de pedra guardam o portão do norte. Quando todos olham para a arena dos campeões, a passagem se abre." Desenhada na margem: uma seta para o leste.')
def dir_para(x, y, tx, ty):
    dx, dy = tx - x, ty - y
    return (1 if dx > 0 else 3) if abs(dx) > abs(dy) else (2 if dy > 0 else 0)
for k, (sx, sy) in enumerate([(31, 56), (20, 44), (40, 40)]):
    alvo = dir_para(sx, sy, AR2[0], AR2[1])
    obj('espantalho', 'estatua_%d' % (k + 1), sx, sy, 'Estátua de campeão', grupo='estatuas', alvo=alvo,
        inicio=(alvo + 1 + k) % 4, visual='estatua')
obj('deco_texto', 'placa_ruinas', 46, 80, 'Placa quebrada', texto='...RUÍNAS DA COMPETIÇÃO — onde os festivais antigos aconteciam, antes da primeira arena.')

# ---- Arena dos campeões: medalhas e portão de honra
obj('fogueira', 'fogo_campeoes', 66, 34, 'Fogueira dos campeões')
registro(10, 'Vestiários dos campeões')
obj('coletar', 'medalha_trofeus', spot_in('Sala dos troféus')[0], spot_in('Sala dos troféus')[1], 'Medalha de bronze', grupo='medalhas', texto='Uma medalha de bronze numa prateleira vazia.')
obj('coletar', 'medalha_arena', 80, 30, 'Medalha de prata', grupo='medalhas', texto='Uma medalha de prata enterrada na areia da arena.')
obj('coletar', 'medalha_mata', 108, 10, 'Medalha de ouro', grupo='medalhas', texto='Uma medalha de ouro pendurada num galho, longe da trilha.')
obj('usar', 'portao_honra_mec', 112, 26, 'Encaixe das medalhas', texto='As três medalhas encaixam no portão de honra. Ele se abre devagar: do outro lado, a Grande Arena da Floresta.')
registro(11, 'Posto da ponte')

# ---- Grande Arena
obj('fogueira', 'fogo_grande_arena', 126, 26, 'Fogueira da Grande Arena')
obj('deco_texto', 'portao_coliseu', 162, 4, 'Portão do coliseu', texto='Um portão enorme de ferro, trancado. Do outro lado, a estrada das fortalezas sobe até o Coliseu do Banquete.')
obj('deco_texto', 'placa_grande_arena', 136, 24, 'Placa', texto='GRANDE ARENA DA FLORESTA  —  Armadilhas marcadas no chão. "Só os vencedores comem."')

# comida e baús (exploração)
for (x, y) in [(70, 148), (140, 150), (90, 132), (12, 112), (34, 145), (90, 110), (130, 112), (170, 140), (200, 130),
               (160, 70), (200, 60), (66, 92), (146, 70), (12, 20), (30, 90), (70, 50), (140, 56), (196, 30), (130, 10)]:
    c = None
    for r in range(0, 6):
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if c is None and inside(x + dx, y + dy) and g[y + dy][x + dx] in '._,=-:' and all(
                        abs(o['cel'][0] - x - dx) + abs(o['cel'][1] - y - dy) > 2 for o in OBJ):
                    c = (x + dx, y + dy)
    if c:
        obj('comida', 'comida2_%d_%d' % c, c[0], c[1], 'Comida')
for k, casa in enumerate(['Galpão das frutas', 'Cabana do lenhador', 'Depósito de cordas', 'Barraca dos prêmios', 'Oficina dos troféus', 'Sala dos troféus']):
    x_, y_ = spot_in(casa)
    obj('bau', 'bau2_%d' % k, x_, y_, 'Baú', **({'mimico': True} if k in (2, 4) else {}))

# placas na frente das casas
CASAS2 = []
for hi, hz in enumerate(HOUSES):
    x0, y0, w, h, side, pos, dw, wall, nome, cor = hz
    CASAS2.append({'rect': [x0, y0, x0 + w - 1, y0 + h - 1], 'nome': nome, 'cor': cor, 'pedra': wall == 'P'})
    ox, oy = {'n': (0, -1), 's': (0, 1), 'o': (-1, 0), 'l': (1, 0)}[side]
    dx0 = x0 + pos if side in 'ns' else (x0 if side == 'o' else x0 + w - 1)
    dy0 = y0 + pos if side in 'ol' else (y0 if side == 'n' else y0 + h - 1)
    ax, ay = (1, 0) if side in 'ns' else (0, 1)
    taken = {tuple(o['cel']) for o in OBJ}
    for c in [(dx0 + ox - ax, dy0 + oy - ay), (dx0 + ox + ax * dw, dy0 + oy + ay * dw), (dx0 + ox * 2 - ax, dy0 + oy * 2 - ay)]:
        if inside(*c) and g[c[1]][c[0]] in '._,=-:' and c not in taken:
            obj('deco_texto', 'placa_casa2_%d' % hi, c[0], c[1], nome, placa=True, texto='Placa na porta: "%s".' % nome)
            break

ETAPAS2 = [
    {'id': 'o1', 'area': A0 + 0, 'tipo': 'investigar', 'grupo': 'arvore', 'n': 1, 'texto': 'Procure a árvore marcada no pomar'},
    {'id': 'o2', 'area': A0 + 0, 'tipo': 'coletar', 'grupo': 'cestas', 'n': 3, 'texto': 'Recolha as 3 cestas de frutas do pomar'},
    {'id': 'o3', 'area': A0 + 0, 'tipo': 'investigar', 'grupo': 'pomar_casa', 'n': 1, 'texto': 'Procure pistas na casa do pomareiro'},
    {'id': 'o4', 'area': A0 + 0, 'tipo': 'usar', 'alvo': 'trava_porteira', 'abre': ['porteira_pomar'], 'texto': 'Solte a trava da porteira oeste'},
    {'id': 't1', 'area': A0 + 1, 'tipo': 'moradores', 'grupo': 'familias_trilha', 'n': 3, 'texto': 'Encontre as 3 famílias escondidas nas trilhas'},
    {'id': 't2', 'area': A0 + 1, 'tipo': 'rastro', 'grupo': 'rastro_trilha', 'texto': 'Siga as marcas nas árvores para o leste'},
    {'id': 't3', 'area': A0 + 1, 'tipo': 'usar', 'alvo': 'mecanismo_cancela', 'abre': ['cancela_trilha'], 'texto': 'Gire a roldana da cancela'},
    {'id': 'k1', 'area': A0 + 2, 'tipo': 'investigar', 'grupo': 'barqueiro', 'n': 1, 'texto': 'Procure o diário do barqueiro'},
    {'id': 'k2', 'area': A0 + 2, 'tipo': 'alavancas', 'grupo': 'alavancas_rio', 'portoes': PONTES, 'texto': 'Baixe as 4 pontes antigas com as alavancas da margem'},
    {'id': 'k3', 'area': A0 + 2, 'tipo': 'usar', 'alvo': 'abrigo', 'texto': 'Leve as cestas ao abrigo das famílias, perto das cachoeiras'},
    {'id': 'k4', 'area': A0 + 2, 'tipo': 'usar', 'alvo': 'tranca_arena', 'abre': ['portao_arena1'], 'texto': 'Solte a tranca do portão da primeira arena'},
    {'id': 'r1', 'area': A0 + 3, 'tipo': 'investigar', 'grupo': 'quadro', 'n': 1, 'texto': 'Leia o quadro das provas no vestiário'},
    {'id': 'r2', 'area': A0 + 3, 'tipo': 'sequencia', 'grupo': 'gongos', 'ordem': ['gongo_corrida', 'gongo_cestas', 'gongo_banquete'],
     'abre': ['portao_ruinas'], 'texto': 'Bata os 3 gongos na ordem das provas'},
    {'id': 'u1', 'area': A0 + 4, 'tipo': 'investigar', 'grupo': 'mural', 'n': 1, 'texto': 'Procure o livro dos juízes nas ruínas'},
    {'id': 'u2', 'area': A0 + 4, 'tipo': 'girar', 'grupo': 'estatuas', 'abre': ['portao_campeoes'], 'texto': 'Vire as 3 estátuas dos campeões para a arena deles'},
    {'id': 'e1', 'area': A0 + 5, 'tipo': 'coletar', 'grupo': 'medalhas', 'n': 3, 'texto': 'Encontre as 3 medalhas dos campeões'},
    {'id': 'e2', 'area': A0 + 5, 'tipo': 'usar', 'alvo': 'portao_honra_mec', 'abre': ['portao_honra'], 'texto': 'Encaixe as medalhas no portão de honra'},
    {'id': 'g1', 'area': A0 + 6, 'tipo': 'chegar', 'rect': [AR3[0] - 18, AR3[1] - 9, AR3[0] + 18, AR3[1] + 9], 'texto': 'Entre na Grande Arena da Floresta'},
    {'id': 'g2', 'area': A0 + 6, 'tipo': 'chefe', 'chefe': 'mestre_competicoes', 'cel': [AR3[0], AR3[1] - 3], 'texto': 'Derrote o Mestre das Competições'},
]
for e in ETAPAS2:
    e['ato'] = 2

# ================================================================ junta com o Ato 1 (tudo do Ato 1 desce HN linhas)
def sh(c):
    return [c[0], c[1] + HN]
OBJ1 = []
for o in copy.deepcopy(A1.OBJ):
    if o['tipo'] == 'barril_mar' and o['cel'][1] < 10:
        continue
    o['cel'] = sh(o['cel'])
    OBJ1.append(o)
ETAPAS1 = copy.deepcopy(A1.ETAPAS)
for e in ETAPAS1:
    e['ato'] = 1
    if 'cel' in e: e['cel'] = sh(e['cel'])
    if 'rect' in e: e['rect'] = [e['rect'][0], e['rect'][1] + HN, e['rect'][2], e['rect'][3] + HN]
    if e['tipo'] == 'chefe':
        e['abre'] = ['porta_fundos']   # o Mestre cai: a porta dos fundos do celeiro abre
AREAS1 = copy.deepcopy(A1.AREAS)
for a in AREAS1:
    a['rect'] = [a['rect'][0], a['rect'][1] + HN, a['rect'][2], a['rect'][3] + HN]
    if 'extra' in a:
        a['extra'] = [[r[0], r[1] + HN, r[2], r[3] + HN] for r in a['extra']]
GATES1 = {k: [sh(c) for c in v] for k, v in A1.GATES.items()}
INIM1 = copy.deepcopy(A1.INIMIGOS)
for m in INIM1:
    m['cel'] = sh(m['cel'])
CASAS1 = copy.deepcopy(A1.CASAS)
for c in CASAS1:
    c['rect'] = [c['rect'][0], c['rect'][1] + HN, c['rect'][2], c['rect'][3] + HN]
FAROL = [A1.FAROL[0], A1.FAROL[1] + HN, A1.FAROL[2], A1.FAROL[3] + HN]
SWIM = {(x, y + HN) for (x, y) in A1.SWIM if y >= 10}

AREAS = AREAS1 + AREAS2
ETAPAS = ETAPAS1 + ETAPAS2
GATES.update(GATES1)
ALLOBJ = OBJ1 + OBJ
for gname in GATES:
    for (x, y) in GATES[gname]:
        if g[y][x] in BLOCK:
            g[y][x] = '+'

# ================================================================ relevo
HT1 = [[A1.ALT.index(ch) * 0.25 for ch in r] for r in A1.RELEVO]
def area2_of(x, y):
    for i, a in enumerate(AREAS2):
        for r in a.get('extra', []):
            if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
                return i
    for i, a in enumerate(AREAS2):
        r = a['rect']
        if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
            return i
    return -1

def target(x, y):
    a = area2_of(x, y)
    n = noise(x * 0.5, y * 0.5, 0.8)
    if a == 0:   # pomar: suave, sobe do celeiro
        return 3.0 + 0.5 * max(0.0, n) + (0.5 if y < 132 else 0.0)
    if a == 1:   # trilhas: morros na mata
        return 3.5 + 1.6 * (n + 1.0) * (0.4 if y < 117 and x > 57 else 1.0)
    if a == 2:   # cachoeiras: terraços que descem do norte
        if y < 57: return 9.0
        if y < 75: return 7.0
        if y < 91: return 5.0
        return 3.0 + max(0.0, (130 - y) / 40.0)
    if a == 3:   # primeira arena num platô, o chão da arena mais baixo
        if math.hypot((x - AR1[0]) / 17.0, (y - AR1[1]) / 11.0) < 0.95: return 4.0
        return 5.0
    if a == 4:   # ruínas no alto
        return 6.0 + 0.8 * (n + 1.0)
    if a == 5:
        if math.hypot((x - AR2[0]) / 14.0, (y - AR2[1]) / 10.0) < 0.95: return 6.0
        return 7.0
    if a == 6:
        if math.hypot((x - AR3[0]) / 22.0, (y - AR3[1]) / 12.0) < 0.95: return 6.5
        return 8.0
    if QX0 <= x <= QX1 and y < CEL_Y:
        return 3.0
    return 4.0

def walk(x, y):
    return inside(x, y) and g[y][x] not in BLOCK

def q(v, step=0.5):
    return round(v / step) * step

NORTE = HN + 8   # linhas que este script calcula (o resto é o relevo do Ato 1)
HT = [[0.0] * W for _ in range(HN)] + HT1
for y in range(NORTE):
    for x in range(W):
        if y >= HN and not (QX0 - 1 <= x <= QX1 + 1):
            HT[y][x] = HT1[y - HN][x] if g[y][x] != '#' else max(HT1[y - HN][x], 3.0)
            continue
        HT[y][x] = 0.0 if g[y][x] == '~' else q(target(x, y))
# encostas (só no norte): vizinhas andáveis diferem no máximo 0,5 m; o lado alto desce
changed = True
while changed:
    changed = False
    for y in range(NORTE):
        for x in range(W):
            if not walk(x, y) or (y >= HN and not (QX0 <= x <= QX1)):
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if walk(x + dx, y + dy) and HT[y][x] > HT[y + dy][x + dx] + 0.5:
                    HT[y][x] = HT[y + dy][x + dx] + 0.5
                    changed = True
# bloqueios na altura do chão mais alto em volta; água (rio, açude) no nível do chão mais baixo em volta
for y in range(NORTE):
    for x in range(W):
        if walk(x, y) or (y >= HN and not (QX0 - 1 <= x <= QX1 + 1)):
            continue
        nb = [HT[y + dy][x + dx] for dx in range(-3, 4) for dy in range(-3, 4) if walk(x + dx, y + dy)]
        if g[y][x] == '~':
            near = [HT[y + dy][x + dx] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if walk(x + dx, y + dy)]
            HT[y][x] = min(near or nb or [0.0]) if area2_of(x, y) >= 0 else 0.0
        else:
            HT[y][x] = max(nb + [q(target(x, y)) if g[y][x] == '#' else 0.0])
# o mar de verdade fica no nível 0 (água ligada à borda do mapa)
sea = set()
qq = collections.deque((x, y) for y in range(H) for x in range(W) if (x in (0, W - 1) or y in (0, H - 1)) and g[y][x] == '~')
sea.update(qq)
while qq:
    x, y = qq.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        n = (x + dx, y + dy)
        if inside(*n) and n not in sea and g[n[1]][n[0]] == '~':
            sea.add(n); qq.append(n)
# rio: cada trecho no nível da margem; desce em degraus (as cachoeiras) e o braço leste chega no mar
for (x, y) in sea:
    if y < NORTE:
        HT[y][x] = 0.0 if area2_of(x, y) < 0 or x > 204 else HT[y][x]
ALT = A1.ALT
RELEVO = [''.join(ALT[min(len(ALT) - 1, max(0, int(round(HT[y][x] / 0.25))))] for x in range(W)) for y in range(H)]

# ================================================================ validação: etapas na ordem, portões segurando
rows = [''.join(r) for r in g]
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
for i, st in enumerate(ETAPAS):
    seen = bfs(start, closed)
    for st2 in ETAPAS[i + 1:]:
        if st2['area'] > st['area']:
            for o in step_objects(st2):
                if tuple(o['cel']) in seen and st2['area'] >= A0:
                    ERROS.append('vazamento: na etapa %s já dá pra chegar em %s (etapa %s)' % (st['id'], o['id'], st2['id']))
    for o in step_objects(st):
        if not near_seen(o, seen):
            ERROS.append('etapa %s: %s não alcançável' % (st['id'], o['id']))
    if st['ato'] == 2:
        d = bfs(pos, closed)
        for o in step_objects(st):
            c = tuple(o['cel'])
            near = [d[(c[0] + dx, c[1] + dy)] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (c[0] + dx, c[1] + dy) in d]
            if near:
                caminho += min(near)
                pos = min(((c[0] + dx, c[1] + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (c[0] + dx, c[1] + dy) in d), key=lambda p: d[p])
    for k in st.get('abre', []):
        closed.discard(k)
    if st['tipo'] == 'alavancas':
        for k in st['portoes']:
            closed.discard(k)
# objetos soltos (registros, baús, comida) alcançáveis no fim
seen_all = bfs(start, set())
for o in ALLOBJ:
    if o['tipo'] not in ('barril_mar',) and not near_seen(o, seen_all):
        ERROS.append('objeto inalcançável: %s em %s' % (o['id'], o['cel']))
# alavancas das pontes: dá pra puxar todas com as pontes fechadas
seen_k = bfs(start, set(PONTES) | {'portao_arena1', 'portao_ruinas', 'portao_campeoes', 'portao_honra'})
for lv in LEVERS:
    if not near_seen(by_id[lv], seen_k):
        ERROS.append('alavanca do rio inalcançável antes das pontes: %s' % lv)
# bolsões grandes sem acesso no norte
lost = [(x, y) for y in range(NORTE) for x in range(W) if walk(x, y) and (x, y) not in seen_all]
left = set(lost)
while left:
    a = left.pop(); grp = [a]; stk = [a]
    while stk:
        cx, cy = stk.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nb = (cx + dx, cy + dy)
            if nb in left:
                left.discard(nb); grp.append(nb); stk.append(nb)
    if len(grp) > 40:
        ERROS.append('lugar sem acesso no Ato 2: %d células perto de %s' % (len(grp), grp[0]))
    else:
        for (x, y) in grp:
            g[y][x] = 'T'   # bolsinho entre árvores vira mato
rows = [''.join(r) for r in g]

# ================================================================ monstros do Ato 2 (bem mais que no Ato 1)
# Quem aparece em cada região segue o guia (PDF). (área, tipo, pontos, bando). A Grande Arena fica pro chefe.
MOB2 = [
    (0, 'corredor', 13, 4), (0, 'armadilhador', 10, 2),
    (1, 'corredor', 13, 4), (1, 'armadilhador', 9, 2), (1, 'atirador', 10, 2),
    (2, 'atirador', 13, 2), (2, 'armadilhador', 10, 2), (2, 'corredor', 7, 3),
    (3, 'desafiador', 13, 2), (3, 'apoiador', 9, 2), (3, 'corredor', 7, 3),
    (4, 'gladiador', 11, 2), (4, 'desafiador', 10, 2), (4, 'apoiador', 8, 2), (4, 'armadilhador', 6, 2),
    (5, 'campeao_arena', 7, 1), (5, 'gladiador', 9, 2), (5, 'atirador', 10, 2), (5, 'desafiador', 7, 2),
]
INIM2 = []
_rm2 = random.Random(20261227)
_casa2 = set()
for (hx, hy, hw, hh, *_r) in HOUSES:
    for yy in range(hy, hy + hh):
        for xx in range(hx, hx + hw):
            _casa2.add((xx, yy))
_obj2 = {tuple(o['cel']) for o in OBJ}
_gate2 = {tuple(c) for cs in GATES.values() for c in cs}
def _mob2_ok(x, y, a):
    if not inside(x, y) or rows[y][x] not in '._,=-:' or area2_of(x, y) != a or (x, y) in _gate2 or (x, y) in _casa2:
        return False
    if y >= HN - 2:   # nada no quintal dos fundos do celeiro (onde o Ato 2 começa)
        return False
    if any(abs(x - ox) + abs(y - oy) < 3 for (ox, oy) in _obj2):
        return False
    if any(abs(x - gx) + abs(y - gy) < 5 for (gx, gy) in _gate2):
        return False
    return all(rows[y + dy][x + dx] not in BLOCK for dx in (-1, 0, 1) for dy in (-1, 0, 1) if inside(x + dx, y + dy))
for (a, tipo, n, bando) in MOB2:
    r = AREAS2[a]['rect']
    rs = [r] + AREAS2[a].get('extra', [])
    feitos = tent = 0
    while feitos < n and tent < 6000:
        tent += 1
        rr = _rm2.choice(rs)
        x, y = _rm2.randint(rr[0], rr[2]), _rm2.randint(rr[1], rr[3])
        if not _mob2_ok(x, y, a):
            continue
        if any(abs(x - m['cel'][0]) + abs(y - m['cel'][1]) < 7 for m in INIM2):
            continue
        INIM2.append({'tipo': tipo, 'cel': [x, y], 'area': A0 + a, 'bando': bando})
        feitos += 1
    if feitos < n:
        ERROS.append('sem lugar para %s na área %s (%d/%d)' % (tipo, AREAS2[a]['nome'], feitos, n))

if '--png' in sys.argv:
    from PIL import Image, ImageDraw, ImageFont
    COR = {'~': (40, 110, 150), ',': (220, 200, 140), '.': (110, 140, 80), '=': (150, 120, 80), '-': (160, 160, 150),
           '_': (130, 90, 55), ':': (95, 75, 45), '+': (255, 60, 200), '#': (90, 85, 80), 'W': (90, 55, 35), 'P': (120, 115, 110),
           'T': (40, 75, 35), '|': (70, 50, 30), 'X': (180, 140, 60), 'S': (255, 255, 255), ';': (140, 120, 100)}
    Z = 4
    img = Image.new('RGB', (W * Z, H * Z))
    d = ImageDraw.Draw(img)
    for y in range(H):
        for x in range(W):
            c = COR.get(rows[y][x], (255, 0, 0))
            if rows[y][x] not in '~':
                k = 0.75 + 0.05 * min(HT[y][x], 9.0) / 1.5
                c = tuple(min(255, int(v * k)) for v in c)
            d.rectangle([x * Z, y * Z, x * Z + Z - 1, y * Z + Z - 1], fill=c)
    TC = {'registro': (255, 255, 0), 'fogueira': (255, 120, 0), 'morador': (0, 255, 255), 'coletar': (255, 0, 0),
          'rastro': (255, 160, 200), 'usar': (0, 0, 255), 'investigar': (255, 255, 255), 'sino': (255, 230, 120),
          'alavanca': (200, 0, 255), 'espantalho': (255, 255, 255), 'bau': (130, 60, 0), 'comida': (0, 200, 0)}
    for o in ALLOBJ:
        if o['tipo'] in TC:
            x, y = o['cel']
            d.ellipse([x * Z - 3, y * Z - 3, x * Z + Z + 2, y * Z + Z + 2], fill=TC[o['tipo']], outline=(0, 0, 0))
    try:
        f = ImageFont.truetype('/home/user/scary-boys/jogo/assets/fontes/Bungee-Regular.ttf', 16)
    except Exception:
        f = ImageFont.load_default()
    for a in AREAS2 + AREAS1:
        r = a['rect']
        d.text(((r[0] + r[2]) / 2 * Z, (r[1] + r[3]) / 2 * Z), a['nome'], fill=(255, 255, 255), anchor='mm', font=f, stroke_width=3, stroke_fill=(0, 0, 0))
    img.save(sys.argv[sys.argv.index('--png') + 1])

if '--ver' in sys.argv:
    a, b, c, d = map(int, sys.argv[sys.argv.index('--ver') + 1].split(','))
    for y in range(b, d + 1):
        print('%3d %s' % (y, rows[y][a:c + 1]))
if ERROS:
    print('\n'.join(sorted(set(ERROS))))
    raise SystemExit(1)

print('Ilha da Fome (Atos 1 e 2): mapa %dx%d (%d x %d m)' % (W, H, W * 2, H * 2))
print('Ato 2: %d etapas · %d objetos · caminho mínimo %d m · %d portões no total' % (len(ETAPAS2), len(OBJ), caminho * 2, len(GATES)))
print('Monstros: Ato 1 %d pontos (%d monstros) · Ato 2 %d pontos (%d monstros)' % (len(INIM1), sum(m['bando'] for m in INIM1), len(INIM2), sum(m['bando'] for m in INIM2)))

ILHA = dict(A1.ATO1)
ILHA.update({
    'titulo': 'Capítulo 1 — Ilha da Fome',
    'nome_curto': 'Ilha da Fome',
    'descricao': 'A Ilha da Fome, tomada pelo Clone do Devorador. Ato 1: o porto, a vila, os campos, o mercado e o Grande Celeiro. Ato 2: a Floresta da Competição, ao norte.',
    'objetivo': 'Retome a ilha: siga os objetivos de cada ato.',
    'guardiao': 'Mestre da Despensa (Ato 1) e Mestre das Competições (Ato 2)',
    'duracao': '1h30–1h50 (Atos 1 e 2, com monstros)',
    'atos': [
        {'n': 1, 'titulo': 'O Paraíso Devastado', 'primeira_etapa': ETAPAS1[0]['id']},
        {'n': 2, 'titulo': 'A Floresta da Competição', 'primeira_etapa': ETAPAS2[0]['id'],
         'volta': [107, HN - 12]},   # quem já venceu o Ato 1 recomeça no quintal dos fundos do celeiro
    ],
    'final': [
        'O Mestre das Competições cai no meio da Grande Arena. A coroa gasta rola pela areia.',
        'Mais ao norte, a estrada das fortalezas sobe até o Coliseu do Banquete...',
    ],
    'missao': {'areas': AREAS, 'objetos': ALLOBJ, 'etapas': ETAPAS, 'portoes': GATES, 'inimigos': INIM1 + INIM2, 'chefe': 'dono_despensa'},
    'farol': FAROL,
    'casas': CASAS1 + CASAS2,
    'nado': sorted([list(c) for c in SWIM]),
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
