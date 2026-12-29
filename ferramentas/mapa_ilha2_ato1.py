## Ilha do Rascunho (Ilha 2) — Ato 1: A Vila Desbotada (mapa, objetivos, puzzles, registros, monstros e emboscadas).
## Rota: Porto das Tintas → Vila das Fachadas → Bosque dos Lápis → Mercado de Molduras → Oficinas dos Artesãos → Ateliê Central (O Curador).
## Mais difícil que a Ilha 1: mais pontos de monstro, bandos maiores e emboscadas marcadas nos objetos.
## Uso: python3 ferramentas/mapa_ilha2_ato1.py jogo/data/capitulos.json [--png saida.png]
## Letras do terreno iguais às da Ilha 1 (veja mapa_ilha_ato1.py).
import json, sys, random, collections, itertools, math

W, H = 240, 192
R = random.Random(20270101)
g = [['~'] * W for _ in range(H)]
BLOCK = set('#WPT|X~')
DOORS = []
HOUSES = []
FIX = {}
ERROS = []

def inside(x, y):
    return 0 <= x < W and 0 <= y < H

def put(x, y, ch):
    if inside(x, y):
        g[y][x] = ch

def rect(x0, y0, x1, y1, ch):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(x, y, ch)

def frame(x0, y0, x1, y1, ch):
    for x in range(x0, x1 + 1):
        put(x, y0, ch); put(x, y1, ch)
    for y in range(y0, y1 + 1):
        put(x0, y, ch); put(x1, y, ch)

def line(points, width, ch, only=None):
    """Caminho grosso passando pelos pontos (em células)."""
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        n = int(max(abs(bx - ax), abs(by - ay), 1)) + 1
        for i in range(n + 1):
            cx = ax + (bx - ax) * i / n
            cy = ay + (by - ay) * i / n
            r = width / 2.0
            for y in range(int(cy - r), int(cy + r) + 1):
                for x in range(int(cx - r), int(cx + r) + 1):
                    if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + 0.3 and inside(x, y):
                        if only is None or g[y][x] in only:
                            g[y][x] = ch

def noise(x, y, s=1.0):
    return (math.sin(x * 0.37 * s + y * 0.11) + math.sin(y * 0.29 * s - x * 0.07) + math.sin((x + y) * 0.13 * s)) / 3.0

def house(x0, y0, w, h, door, wall='W', floor='_', door_w=2):
    """Casa com porta: door = (lado, posição) com lado em 'n','s','l','o'."""
    rect(x0, y0, x0 + w - 1, y0 + h - 1, floor)
    frame(x0, y0, x0 + w - 1, y0 + h - 1, wall)
    side, pos = door
    HOUSES.append((x0, y0, w, h, side, pos, door_w, wall))
    for k in range(door_w):
        DOORS.append((x0 + pos + k if side in 'ns' else (x0 if side == 'o' else x0 + w - 1),
                      y0 + pos + k if side in 'ol' else (y0 if side == 'n' else y0 + h - 1), side))
        if side == 's': put(x0 + pos + k, y0 + h - 1, floor)
        if side == 'n': put(x0 + pos + k, y0, floor)
        if side == 'o': put(x0, y0 + pos + k, floor)
        if side == 'l': put(x0 + w - 1, y0 + pos + k, floor)

def patch(x0, y0, x1, y1, ch, on='.,T'):
    """Retângulo só por cima de chão aberto/mato (não fura casa, estrada nem rocha)."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if inside(x, y) and g[y][x] in on:
                g[y][x] = ch

def scatter(x0, y0, x1, y1, ch, chance, on='.', keep=None):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if inside(x, y) and g[y][x] == on and R.random() < chance:
                if keep and any(abs(x - kx) + abs(y - ky) < 3 for kx, ky in keep):
                    continue
                g[y][x] = ch

def forest(x0, y0, x1, y1, thr=0.45, seed=0, ch='T', on='.'):
    """Bosques em manchas (ruído), só em cima de grama."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if inside(x, y) and g[y][x] == on:
                v = noise(x * 1.9 + seed * 31, y * 1.7 - seed * 17, 1.3) + 0.25 * noise(x * 4.1, y * 3.7 + seed, 1.0)
                if v > thr:
                    g[y][x] = ch

def blob(cx, cy, r, ch, on=None):
    for y in range(int(cy - r - 2), int(cy + r + 3)):
        for x in range(int(cx - r - 2), int(cx + r + 3)):
            rr = r + 1.2 * noise(x * 2.3, y * 2.1)
            if (x - cx) ** 2 + (y - cy) ** 2 <= rr * rr and inside(x, y) and (on is None or g[y][x] in on):
                g[y][x] = ch

def orchard(x0, y0, x1, y1, gap=3):
    for y in range(y0, y1 + 1, gap):
        for x in range(x0 + (y // gap) % 2, x1 + 1, gap):
            if inside(x, y) and g[y][x] in '.:':
                g[y][x] = 'T'

def wobble(points, amp, step=5, seed=0):
    """Subdivide a linha e entorta (menos perto dos portões)."""
    out = [points[0]]
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        n = max(1, int(math.hypot(bx - ax, by - ay) / step))
        nx, ny = -(by - ay), (bx - ax)
        ln = math.hypot(nx, ny) or 1.0
        nx, ny = nx / ln, ny / ln
        for i in range(1, n + 1):
            t = i / n
            px, py = ax + (bx - ax) * t, ay + (by - ay) * t
            near = min(math.hypot(px - gx, py - gy) for gx, gy in GATE_SPOTS)
            k = 0.0 if i == n else amp * noise(px + seed * 13, py - seed * 7, 0.9) * min(1.0, max(0.0, (near - 6) / 10.0))
            out.append((px + nx * k, py + ny * k))
    return out

def belt(points, width, seed=0):
    pts = wobble(points, 5.0, seed=seed)
    line(pts, width, '#', only=set('.,'))
    # borda irregular de mata dos dois lados
    for (px, py) in pts[::2]:
        r = 2.5 + 2.5 * (0.5 + 0.5 * noise(px * 1.7, py * 1.3))
        line([(px, py), (px + 0.1, py)], width + r * 2, 'T', only=set('.'))

# ---------------------------------------------------------------- ilha e costa
for y in range(H):
    for x in range(W):
        mx = min(x - 6, W - 7 - x)
        my = min(y - 5, H - 13 - y)
        if min(mx, my) + noise(x, y, 0.6) * 3.0 > 0:
            g[y][x] = '.'
for y in range(H):
    for x in range(W):
        if g[y][x] == '.' and any(inside(x + dx, y + dy) and g[y + dy][x + dx] == '~'
                                  for dx in range(-3, 4) for dy in range(-3, 4)):
            g[y][x] = ','

# ---------------------------------------------------------------- divisões entre as áreas (rocha + mata)
GATE_SPOTS = [(168, 149), (89, 149), (89, 104), (168, 84), (202, 72), (202, 48), (202, 26), (89, 21), (203, 117), (130, 115), (168, 13)]
GATES = {}
def gate(name, x0, y0, x1, y1, floor='+'):
    GATES[name] = [[x, y] for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)]
    rect(x0, y0, x1, y1, floor)

belt([(89, 0), (89, 115)], 5, 1)          # ateliê | mercado e oficinas do norte; bosque | mercado
belt([(89, 115), (89, H)], 5, 2)          # bosque | vila
belt([(0, 97), (89, 97)], 5, 3)           # ateliê | bosque
belt([(89, 115), (168, 115)], 5, 4)       # mercado | vila
belt([(168, 0), (168, 117)], 5, 5)        # mercado e oficinas do norte | oficinas do leste
belt([(168, 117), (W, 117)], 5, 6)        # oficinas | porto
belt([(89, 53), (168, 53)], 5, 7)         # oficinas do norte | mercado
for k, yy in enumerate((72, 48, 26)):     # os três corredores das prensas
    belt([(168, yy), (W, yy)], 5, 8 + k)
rect(166, 112, 170, H - 1, '~')           # canal das tintas entre o porto e a vila

# ---------------------------------------------------------------- Área 0: Porto das Tintas (x 172–235, y 120–185)
rect(172, 168, 233, 173, '_')             # cais
rect(203, 174, 207, H - 1, '_')           # píer da chegada
rect(178, 174, 181, 183, '_')             # píer oeste (barco das tintas)
rect(222, 174, 225, 180, '_')             # píer quebrado
put(223, 178, '~'); put(224, 179, '~')
for k in range(4):
    put(204 + k % 2 * 2, 184 + k // 2, 'S')
rect(190, 140, 212, 152, '-')             # praça do cais
rect(199, 144, 202, 147, 'X')             # chafariz seco (tinta cinza)
line([(205, 173), (205, 152)], 3, '=')
line([(190, 146), (172, 146), (172, 149)], 3, '=')
line([(202, 140), (202, 121)], 3, '=')
house(190, 124, 11, 9, ('s', 4))          # posto do porto
house(213, 122, 16, 13, ('s', 7), wall='P')   # armazém de tintas (labirinto de latas)
for (x, y) in [(215, 124), (216, 124), (217, 124), (220, 126), (220, 127), (220, 128), (224, 124), (224, 125),
               (215, 128), (216, 128), (217, 128), (217, 129), (225, 129), (226, 129), (215, 132), (219, 131), (220, 131), (221, 131)]:
    put(x, y, 'X')
house(176, 126, 10, 8, ('s', 3))          # casa do pintor de barcos
house(178, 155, 9, 8, ('n', 3))
house(218, 153, 10, 8, ('o', 3))
house(190, 157, 8, 7, ('n', 3))
for x in range(184, 196, 2):              # varais de telas secando (cinzentas)
    line([(x, 135), (x, 137)], 1, '|')
rect(226, 160, 231, 165, 'X'); put(228, 166, '.')   # barco encalhado
scatter(172, 120, 235, 167, 'X', 0.012)
forest(172, 120, 235, 167, thr=0.66, seed=11)
for x in (184, 189, 194, 213, 218, 230):  # latas de tinta empilhadas na beira do cais
    put(x, 172, 'X')
patch(178, 136, 187, 141, '-')            # quintal do pintor de barcos (telas secando)
for (x, y) in [(179, 138), (183, 140), (186, 137)]:
    put(x, y, 'X')                        # cavaletes no quintal
patch(213, 136, 229, 140, '-')            # pátio de descarga do armazém
for (x, y) in [(214, 137), (216, 137), (226, 139), (228, 137)]:
    put(x, y, 'X')                        # latas e caixotes descarregados
gate('atalho_porto', 201, 114, 204, 120)
gate('ponte_tintas', 166, 147, 170, 150)

# ---------------------------------------------------------------- Área 1: Vila das Fachadas (x 92–165, y 118–185)
line([(91, 149), (165, 149)], 4, '=')
rect(116, 135, 140, 145, '-')             # praça da vila
rect(126, 139, 129, 141, 'X')             # coreto apagado
for x in (102, 115, 142, 156):
    line([(x, 119), (x, 178)], 2, '=', only=set('.,'))
for (x, y) in [(94, 120), (106, 120), (140, 120), (152, 120)]:
    house(x, y, 10, 9, ('s', 4))
for (x, y) in [(94, 156), (107, 156), (120, 156), (133, 156), (146, 156)]:
    house(x, y, 10, 8, ('n', 4))
house(119, 120, 15, 11, ('s', 6), wall='P')    # Casa Original (a única que ainda tem cor)
house(95, 133, 9, 7, ('l', 3))            # ateliê do retratista
house(150, 133, 10, 8, ('o', 3))          # galeria da vila
for (x0, y0) in [(96, 168), (122, 168), (140, 168)]:
    rect(x0, y0, x0 + 6, y0 + 1, ':')     # canteiros de flores (cinzas)
for (x0, y0) in [(104, 156), (117, 156), (130, 156), (143, 156)]:
    line([(x0, y0 + 2), (x0, y0 + 5)], 1, '|', only=set('.'))
blob(108, 142, 2.5, 'T', on='.')
blob(160, 172, 2, 'T', on='.')
gate('portao_vila', 86, 147, 92, 150)
gate('beco', 128, 112, 131, 118)
line([(129, 119), (129, 134)], 3, '=')
scatter(92, 118, 165, 180, 'T', 0.015)
for (x, y) in [(118, 137), (138, 137), (118, 143), (138, 143), (123, 136), (133, 144)]:
    put(x, y, 'X')                        # cavaletes da praça (pintura ao ar livre)
for (x0, y0) in [(108, 168), (130, 168), (150, 168)]:
    patch(x0, y0, x0 + 4, y0 + 1, ':')    # mais canteiros
for (x, y) in [(97, 147), (111, 152), (146, 146), (160, 152), (99, 178), (113, 176), (152, 176)]:
    if g[y][x] in '.,':
        put(x, y, 'X')                    # cavaletes e potes largados pelas ruas

# ---------------------------------------------------------------- Área 2: Bosque dos Lápis (x 4–87, y 100–185)
forest(4, 100, 87, 186, thr=0.05, seed=21)
scatter(4, 100, 87, 186, 'T', 0.18)
blob(45, 142, 8, '.', on='T.,')           # clareira do acampamento
blob(22, 160, 4.5, '~', on='T.')          # lagoa de tinta seca
HUB = (45, 142)
LAMP_POS = [(18, 112), (70, 112), (12, 175), (66, 178), (34, 126)]
for p in [(86, 149), (86, 104)] + LAMP_POS + [(30, 150), (60, 166), (26, 132), (40, 172), (64, 128)]:
    line([HUB, ((HUB[0] + p[0]) / 2 + 4 * noise(p[0], p[1]), (HUB[1] + p[1]) / 2), p], 3, '=', only=set('T.,'))
for p in LAMP_POS:
    blob(p[0], p[1], 2.2, '.', on='T')
house(36, 170, 10, 7, ('n', 4))           # cabana dos pintores
house(6, 116, 9, 7, ('l', 3))             # casinha do guarda-florestal
house(12, 138, 9, 8, ('l', 3))            # depósito de lápis
for (x, y) in [(42, 139), (48, 139), (42, 145), (48, 145)]:
    put(x, y, 'X')                        # cavaletes abandonados
for (x, y) in [(38, 136), (53, 136), (37, 149), (55, 149), (21, 114), (68, 115), (15, 173), (63, 180), (31, 124)]:
    if g[y][x] in '.T':
        put(x, y, 'X')                    # cavaletes e lápis quebrados largados no bosque
gate('portao_bosque', 86, 102, 92, 105)

# ---------------------------------------------------------------- Área 3: Mercado de Molduras (x 92–165, y 56–112)
rect(104, 66, 156, 104, '-')
rect(128, 83, 132, 87, 'X')               # Fonte das Cores (seca)
for yy in (70, 76, 94, 100):
    for xx in range(108, 154, 7):
        if not (124 <= xx <= 136):
            rect(xx, yy, xx + 3, yy, 'X')     # barracas de molduras
for (x, y) in [(94, 57), (107, 57), (141, 57), (154, 57)]:
    house(x, y, 11, 8, ('s', 4))
house(120, 57, 15, 8, ('s', 6), wall='P') # loja de tintas
house(93, 80, 9, 10, ('l', 4))            # moldureiro
house(93, 67, 9, 9, ('l', 4))             # casa de leilões
line([(92, 104), (106, 104)], 3, '=', only=set('.,T'))
house(156, 92, 9, 9, ('o', 4))
line([(156, 84), (165, 84)], 3, '=')
gate('portao_mercado', 165, 82, 171, 85)
line([(104, 84), (91, 84)], 2, '=', only=set('.,'))
scatter(92, 56, 165, 112, 'T', 0.012)
for yy in (82, 88):
    for xx in (108, 115, 143, 150):
        rect(xx, yy, xx + 3, yy, 'X')     # barracas do meio da praça
for (x0, x1, y) in [(106, 113, 79), (147, 154, 79), (106, 113, 91), (147, 154, 91)]:
    for xx in range(x0, x1 + 1, 3):
        put(xx, y, '|')                   # molduras grandes em pé (expostas)
for (x0, y0, x1, y1) in [(122, 80, 125, 81), (135, 80, 138, 81), (122, 90, 125, 91), (135, 90, 138, 91)]:
    rect(x0, y0, x1, y1, ':')             # canteiros cinzas em volta da fonte

# ---------------------------------------------------------------- Área 4: Oficinas dos Artesãos (x 172–235, y 0–114 + x 92–165, y 0–50)
line([(171, 84), (233, 84)], 3, '=')
line([(202, 114), (202, 2)], 3, '=', only=set('.,T#'))
for (x, y, w, h, d) in [(176, 87, 12, 9, ('s', 5)), (191, 88, 9, 8, ('n', 3)), (210, 87, 12, 9, ('n', 5)), (225, 88, 9, 9, ('o', 4)),
                        (178, 100, 10, 9, ('n', 4)), (213, 100, 12, 9, ('n', 5)), (178, 74, 9, 7, ('s', 4)), (218, 74, 10, 7, ('s', 4)),
                        (176, 54, 10, 8, ('s', 4)), (214, 54, 12, 9, ('s', 5)), (184, 62, 8, 6, ('l', 2)),
                        (178, 31, 10, 8, ('s', 4)), (212, 30, 12, 9, ('s', 5)),
                        (180, 4, 10, 8, ('s', 4)), (215, 5, 12, 8, ('s', 5))]:
    house(x, y, w, h, d, wall='P' if w >= 12 else 'W')
for (x, y) in [(192, 58), (193, 58), (196, 60), (208, 58), (209, 59), (230, 62), (231, 62), (194, 36), (195, 36), (208, 40), (230, 38), (192, 16), (230, 18)]:
    put(x, y, 'X')                        # prensas e latas
line([(202, 14), (150, 14)], 4, '=', only=set('.,T#'))   # passagem para as oficinas do norte
line([(150, 14), (150, 22), (92, 22)], 3, '=')
for (x, y, w, h, d) in [(98, 30, 10, 8, ('n', 4)), (113, 31, 10, 8, ('n', 4)), (132, 29, 12, 9, ('n', 5)), (151, 31, 10, 8, ('n', 4)),
                        (118, 4, 12, 8, ('s', 5)), (138, 4, 10, 8, ('s', 4)), (98, 4, 9, 8, ('s', 4))]:
    house(x, y, w, h, d, wall='P' if w >= 12 else 'W')
GATE_SET = ['corredor_a', 'corredor_b', 'corredor_c', 'portao_atelie']
gate('corredor_a', 200, 69, 204, 75)
gate('corredor_b', 200, 45, 204, 51)
gate('corredor_c', 200, 23, 204, 29)
gate('portao_atelie', 86, 20, 92, 23)
scatter(172, 0, 235, 114, 'T', 0.01)
scatter(92, 0, 165, 50, 'T', 0.012)
for (x0, y0, x1, y1) in [(188, 96, 198, 99), (206, 96, 212, 98), (176, 64, 182, 68), (206, 62, 214, 66), (190, 40, 198, 44), (206, 34, 212, 38),
                         (192, 12, 198, 18), (208, 15, 214, 19), (226, 64, 232, 68), (226, 40, 232, 44), (100, 40, 110, 44), (124, 40, 134, 44),
                         (146, 40, 156, 44), (110, 14, 116, 18), (128, 14, 134, 17)]:
    patch(x0, y0, x1, y1, '-')            # pátio de calçamento na frente das oficinas
    for k in range(2):
        put(x0 + 1 + k * (x1 - x0 - 2), y0 + 1, 'X')   # prensa e pilha de latas nos cantos do pátio

# ---------------------------------------------------------------- Área 5: Ateliê Central (x 4–87, y 0–94): o Curador espera no salão
house(14, 8, 60, 60, ('l', 11), wall='P', floor='_', door_w=4)
line([(74, 21), (86, 21)], 4, '=')
frame(20, 14, 67, 61, 'P')                # parede do salão: a galeria corre em volta (5 células)
rect(21, 15, 66, 60, '-')                 # salão com piso de pedra (mármore apagado)
for (x0, y0, x1, y1) in [(42, 14, 45, 14), (42, 61, 45, 61), (20, 36, 20, 39)]:
    rect(x0, y0, x1, y1, '_')             # passagens da galeria pro salão (norte, sul e oeste)
for (x0, y0, x1, y1) in [(24, 18, 26, 18), (60, 18, 62, 18), (24, 58, 26, 58), (60, 58, 62, 58), (30, 30, 30, 32), (56, 30, 56, 32),
                         (30, 44, 30, 46), (56, 44, 56, 46), (42, 24, 44, 24), (42, 52, 44, 52), (24, 38, 24, 40), (63, 38, 63, 40)]:
    rect(x0, y0, x1, y1, 'X')             # cavaletes e pedestais: cobertura na arena
for (x, y) in [(40, 17), (47, 17), (40, 21), (47, 21), (40, 55), (47, 55), (40, 58), (47, 58), (23, 34), (27, 34), (23, 42), (27, 42),
               (35, 19), (52, 19), (35, 57), (52, 57)]:
    put(x, y, 'X')                        # alas da exposição: pedestais com quadros levando ao centro do salão
for x in (24, 30, 36, 51, 57, 63):
    put(x, 9, 'X'); put(x, 66, 'X')       # quadros emoldurados em pedestais pela galeria
for y in (18, 26, 31, 46, 51, 58):
    put(15, y, 'X')
for y in (28, 33, 44, 52, 60):
    put(72, y, 'X')
patch(75, 13, 85, 29, '-', on='.,T=')     # pátio de pedra na entrada do Ateliê
for (x, y) in [(76, 14), (84, 14), (76, 28), (84, 28)]:
    put(x, y, 'X')                        # estátuas cinzas no pátio
house(30, 75, 9, 7, ('n', 4))             # cabana do aprendiz
house(56, 76, 10, 7, ('n', 4))            # depósito de molduras
line([(78, 21), (78, 85), (35, 85)], 3, '=')
forest(4, 68, 87, 94, thr=0.55, seed=31)
for x in range(42, 76, 6):
    if g[83][x] in '.T': put(x, 83, 'X')  # jardim de esculturas apagadas
    if g[87][x] in '.T': put(x, 87, 'X')
# ---------------------------------------------------------------- objetos, etapas e textos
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

REG = {
 1: ('Cartaz da Grande Exposição', 'Mural do porto',
     'GRANDE EXPOSIÇÃO DAS MIL CORES\nTodo artista da ilha está convidado a mostrar sua obra na praça do mercado!\nQuadros, esculturas, molduras, desenhos de criança e até os rabiscos do caderno: aqui toda obra tem lugar.\nNo fim da semana, o Ateliê Central abre as portas para quem quiser aprender.\nLembrem-se: cada traço é único, porque cada mão é única.\n— Conselho dos Artistas'),
 2: ('Carta de uma pintora', 'Casa da vila',
     'Querida irmã,\nChegou à ilha um visitante muito educado. Não trouxe pincel nem tinta, só um caderninho onde anotava tudo o que a gente dizia.\nPerguntou como eu pinto o mar. Eu expliquei. Na manhã seguinte, ele me mostrou um mar igualzinho ao meu.\nIgualzinho mesmo. Até a mancha que eu deixei sem querer no canto.\nTodo mundo aplaudiu. Eu também aplaudi... mas fiquei com um frio na barriga.\nEle disse que só precisava de "um bom pedido" pra fazer qualquer coisa.'),
 3: ('Caderno de desenhos de criança', 'Bosque dos Lápis',
     'Hoje eu desenhei o moço do caderninho. Ele pediu pra ver.\nEle olhou, olhou, e disse que tava "errado". Pegou meu lápis e fez de novo, perfeito.\nAí o meu desenho ficou cinza. Sozinho. Na minha mão.\nO dele ficou bonito e colorido.\nEu não quero mais desenhar perto dele.\n(no canto da folha, um rabisco torto de um homem sem rosto)'),
 4: ('Recibo do mercado', 'Barraca do mercado',
     'RECIBO — LOJA DE TINTAS DA PRAÇA\nVendido ao senhor visitante: TODO O ESTOQUE.\nVermelho, azul, amarelo, branco de chumbo, preto de fuligem, os pigmentos raros do vulcão.\nPagamento: "uma cópia de cada obra da loja, melhor que a original".\nAceitei. As cópias eram mesmo melhores.\nNo dia seguinte, as originais tinham ficado cinzas. E as cópias... começaram a andar.'),
 5: ('Ordem das oficinas', 'Oficina das prensas',
     'AVISO A TODOS OS ARTESÃOS\nPor ordem do Curador, toda obra original da ilha deve ser entregue no Ateliê Central para "catalogação".\nAs oficinas agora só produzem molduras e cópias. Quem for pego desenhando à mão livre será emoldurado.\nO Prompt Supremo agradece a colaboração.\n— O Curador'),
 6: ('Última página do aprendiz', 'Cabana do aprendiz',
     'O mestre do Ateliê não é mais o mestre.\nO Curador pendurou ele numa moldura dourada, bem no meio do salão, e disse que agora ele é "uma obra concluída".\nO Curador nunca pintou nada. Ele só escolhe o que fica e o que vai virar rascunho.\nSe alguém achar isto: ele não aguenta apanhar enquanto restaura os quadros. Batam nele quando ele pegar o pincel.\nEstou ouvindo as molduras se arrastando no corredor. Vou me esconder no meio dos rascunhos.'),
}
def registro(n, x, y):
    t, local, texto = REG[n]
    return obj('registro', 'registro_i2_%d' % n, x, y, t, local=local, numero=n, texto=texto)

# Emboscadas (Ilha 1: 4 na alavanca, 6 na ponte). Aqui: 11 objetos com 5 a 7 monstros misturados, pra as
# mecânicas se somarem (Pincel acelera os outros na tinta, Cópia imita o vizinho, Borracha/Apontador atropelam aliados).
EMB_P = ['rascunho', 'rascunho', 'rascunho', 'respingo', 'pincel_seco']
EMB_V = ['rascunho', 'rascunho', 'rascunho', 'copia_torta', 'respingo', 'pincel_seco']
EMB_B = ['apontador', 'pincel_seco', 'rascunho', 'rascunho', 'rascunho', 'respingo']
EMB_M = ['copia_torta', 'borracha', 'respingo', 'rascunho', 'rascunho', 'apontador']
EMB_O = ['apontador', 'borracha', 'copia_torta', 'rascunho', 'rascunho', 'rascunho', 'pincel_seco']

# ---- Porto das Tintas
registro(1, 196, 150)
obj('fogueira', 'fogo_cais', 204, 166, 'Fogueira do cais')
obj('investigar', 'posto_porto', 195, 128, 'Livro do posto do porto', grupo='posto',
    texto='Última anotação do guarda do porto: "O visitante pediu a ponte erguida, pra ninguém sair com obras originais. Ela só desce com o Pincel da Ponte molhado em tinta de verdade. Sobraram três tubos coloridos: um no armazém de tintas, um no barco encalhado e um no píer oeste."')
obj('coletar', 'tubo_armazem', 218, 130, 'Tubo de tinta vermelha', grupo='tubos', texto='No meio das latas cinzas, um tubo que ainda brilha de tão vermelho!',
    emboscada=EMB_P, emboscada_aviso='AS LATAS GANHARAM VIDA!')
obj('coletar', 'tubo_barco', 228, 167, 'Tubo de tinta azul', grupo='tubos', texto='Preso no casco do barco encalhado. A tinta ainda está molhada.',
    emboscada=['respingo', 'respingo', 'rascunho', 'rascunho', 'borracha'], emboscada_aviso='O BARCO ESTAVA CHEIO DE TINTA!')
obj('coletar', 'tubo_pier', 179, 182, 'Tubo de tinta amarela', grupo='tubos', texto='Na ponta do píer oeste, enrolado num pano de pintor.',
    emboscada=EMB_P + ['borracha'], emboscada_aviso='EMBOSCADA NO PÍER!')
obj('usar', 'pincel_ponte', 174, 148, 'Pincel da Ponte', texto='Você molha o pincel gigante nas três tintas e pinta a corda da ponte. A cor volta à madeira... e a ponte desce rangendo.')
obj('fogueira', 'fogo_ponte', 177, 144, 'Fogueira da ponte')
obj('deco_texto', 'placa_porto', 207, 160, 'Placa desbotada', texto='"BEM-VINDO À ILHA DAS MIL CORES" — alguém riscou "MIL CORES" e escreveu por cima, com letra perfeita demais: "DO RASCUNHO".')
obj('deco_texto', 'placa_canal', 176, 152, 'Placa', texto='VILA DAS FACHADAS ←  ·  Ponte levadiça (erguida)')

# ---- Vila das Fachadas
fachadas = [(98, 124, 'Casa do retratista Lopes', 'Todos os retratos da parede estão cinzas... menos as molduras, que parecem ter sido trocadas por novas.'),
            (110, 124, 'Casa da família Aquarela', 'A mesa está posta para quatro. Na parede, um desenho de quatro pessoas sem rosto.'),
            (144, 124, 'Casa do escultor', 'Uma estátua pela metade. A outra metade foi apagada, como se alguém tivesse passado borracha na pedra.'),
            (98, 160, 'Casa da costureira de telas', 'Rolos de tela branca empilhados até o teto. Em todos, a mesma palavra escrita: "ESPERE".'),
            (124, 160, 'Casa do poeta', 'Um caderno com versos. As últimas páginas têm os mesmos versos, copiados com letra perfeita, e as originais estão em branco.'),
            (150, 160, 'Casa dos irmãos Grafite', 'Paredes cheias de rabiscos coloridos... que agora se mexem devagar, tentando fugir do cinza.')]
for i, (x, y, nome, texto) in enumerate(fachadas):
    obj('investigar', 'fachada_%d' % (i + 1), x, y, nome, grupo='fachadas', texto=texto)
obj('morador', 'rascunho_bia', 104, 146, 'Bia, meio apagada', grupo='rascunhos_vila',
    texto='"Você... ainda tem cor? Eu era pintora de letreiros. Ele me desenhou de novo, melhor... e eu virei rascunho. Ainda dá pra me ouvir? A Casa Original guarda o último quadro de verdade da vila."')
obj('morador', 'rascunho_teo', 137, 152, 'Téo, meio apagado', grupo='rascunhos_vila',
    texto='"O portão do bosque só abre pra quem devolver a cor da Casa Original. Ela é a casa de pedra, perto da praça."')
obj('morador', 'rascunho_vo', 160, 177, 'Vó Guache', grupo='rascunhos_vila',
    texto='"Cuidado com as molduras penduradas nas paredes, menino. Algumas não são quadros... são bocas. E não role perto dos rascunhos zangados: eles somem com o vento."')
obj('usar', 'casa_original', 126, 124, 'Quadro da Casa Original', texto='Você passa as tintas que sobraram no quadro da Casa Original. A cor se espalha pela parede, pela rua... e lá no oeste, o portão do bosque destrava.',
    emboscada=EMB_V + ['moldura'], emboscada_aviso='AS FACHADAS ACORDARAM!')
obj('fogueira', 'fogo_praca_vila', 120, 147, 'Fogueira da praça')
obj('deco_texto', 'placa_vila', 128, 133, 'Coreto', texto='No coreto, uma partitura cinza. Só a primeira nota ainda tem cor.')
registro(2, 155, 137)

# ---- Bosque dos Lápis
registro(3, 38, 173)
obj('fogueira', 'fogo_bosque', 50, 146, 'Fogueira do acampamento')
raspas = [(82, 149), (74, 147), (66, 145), (58, 143), (52, 140), (40, 140)]
for i, (x, y) in enumerate(raspas):
    last = i == len(raspas) - 1
    obj('rastro', 'raspas_%d' % (i + 1), x, y, 'Acampamento dos pintores' if last else 'Raspas de lápis', grupo='raspas', ordem=i + 1,
        texto='As raspas terminam no acampamento. Alguém apontou muitos lápis aqui, com pressa.' if last else 'Raspas coloridas no chão cinza... seguem para o oeste.',
        **({'emboscada': ['respingo', 'respingo', 'rascunho', 'rascunho', 'copia_torta'], 'emboscada_aviso': 'ERA UMA TRILHA FALSA!'} if i == 3 else {}))
obj('morador', 'pintor_rui', 30, 150, 'Rui, o paisagista', grupo='pintores',
    texto='"Os lampiões do bosque guardam o portão do norte. Acenda na ordem do arco-íris: VERMELHO, LARANJA, AMARELO, VERDE e, por último, AZUL. Errou, apaga tudo."')
obj('morador', 'pintor_lena', 60, 166, 'Lena, a ilustradora', grupo='pintores', emboscada=EMB_B, emboscada_aviso='ERA UMA ARMADILHA NO BOSQUE!',
    texto='"Os Apontadores giram antes de furar. Quando a linha aparece no chão, sai do caminho! Depois eles ficam tontos — aí é a sua vez."')
obj('morador', 'pintor_caio', 26, 132, 'Caio, o aprendiz', grupo='pintores',
    texto='"Os Pincéis Secos deixam tinta cinza no chão. Pisar ali deixa a gente lento. Rolar por cima não gruda!"')
LAMP_COR = [('vermelho', LAMP_POS[3]), ('laranja', LAMP_POS[1]), ('amarelo', LAMP_POS[2]), ('verde', LAMP_POS[4]), ('azul', LAMP_POS[0])]
for k, (cor, (x, y)) in enumerate(LAMP_COR):
    obj('lampiao', 'lampiao_%s' % cor, x, y, 'Lampião %s' % cor, grupo='lanternas', simbolo=cor,
        **({'emboscada': EMB_B, 'emboscada_aviso': 'O BOSQUE SE MEXEU!'} if k == 2 else
           {'emboscada': ['apontador', 'apontador', 'rascunho', 'rascunho', 'pincel_seco', 'copia_torta'], 'emboscada_aviso': 'OS LÁPIS SE APONTARAM!'} if k == 4 else {}))
obj('deco_texto', 'placa_bosque', 82, 145, 'Placa torta', texto='BOSQUE DOS LÁPIS — "Não aponte para os outros." (alguém riscou o "não")')
obj('fogueira', 'fogo_portao_bosque', 80, 108, 'Fogueira do portão norte')

# ---- Mercado de Molduras
registro(4, 112, 68)
obj('fogueira', 'fogo_mercado', 99, 86, 'Fogueira do mercado')
obj('morador', 'feirante_ana', 98, 61, 'Ana, a moldureira', grupo='feirantes',
    texto='"A Fonte das Cores secou quando ele comprou todas as tintas. Se alguém pôr as três cores primárias de volta, ela jorra e destrava o portão leste."')
obj('morador', 'feirante_beto', 160, 96, 'Beto, o leiloeiro', grupo='feirantes', emboscada=EMB_M, emboscada_aviso='O LEILÃO VIROU BRIGA!',
    texto='"Escondi um pote de cada cor primária: VERMELHO na loja de tintas, AZUL embaixo de uma barraca e o AMARELO na casa de leilões. Não conta pra ninguém!"')
obj('morador', 'feirante_lia', 146, 62, 'Lia, a florista', grupo='feirantes',
    texto='"As Cópias Tortas pegam o seu golpe e devolvem. Quando elas brilharem rosa, espere o golpe passar... ou bata mais forte e acabe logo."')
obj('coletar', 'pote_vermelho', 126, 61, 'Pote de vermelho', grupo='potes', texto='Escondido atrás do balcão da loja de tintas.',
    emboscada=EMB_M, emboscada_aviso='A LOJA ERA UMA ARMADILHA!')
obj('coletar', 'pote_azul', 150, 101, 'Pote de azul', grupo='potes', texto='Embaixo da última barraca de molduras.',
    emboscada=['borracha', 'borracha', 'rascunho', 'rascunho', 'rascunho', 'copia_torta'], emboscada_aviso='BORRACHAS EMBAIXO DA BARRACA!')
obj('coletar', 'pote_amarelo', 97, 71, 'Pote de amarelo', grupo='potes', texto='Na casa de leilões, num lote chamado "sem valor".',
    emboscada=EMB_M + ['moldura'], emboscada_aviso='LEILÃO DE MONSTROS!')
obj('usar', 'fonte_cores', 130, 89, 'Fonte das Cores', texto='Você derrama vermelho, azul e amarelo na fonte. Ela borbulha, jorra um arco-íris... e o portão leste do mercado se abre.')
obj('alavanca_atalho', 'alavanca_beco', 133, 108, 'Alavanca do beco', portao='beco', texto='Atalho aberto: o beco liga o mercado à vila.')
obj('deco_texto', 'placa_fonte', 134, 86, 'Placa da fonte', texto='FONTE DAS CORES — "Vermelho, azul e amarelo: com três, se faz todas."')
obj('fogueira', 'fogo_portao_mercado', 160, 80, 'Fogueira do portão leste')

# ---- Oficinas dos Artesãos
obj('morador', 'artesao_1', 182, 91, 'Artesão emoldurado', grupo='artesaos',
    texto='"Obrigado! Ele me prendeu numa moldura por desenhar à mão. Os três corredores das prensas e o portão do Ateliê são ligados às alavancas das oficinas."')
obj('morador', 'artesao_2', 217, 104, 'Artesã de vitrais', grupo='artesaos',
    texto='"Cada alavanca mexe em mais de um portão: abre o que está fechado e fecha o que está aberto. O caderno das prensas tem as luzes do painel."')
obj('morador', 'artesao_3', 229, 92, 'Mestre-ferreiro', grupo='artesaos',
    texto='"Nenhuma alavanca precisa ser puxada duas vezes, e uma delas é isca do Curador. Ah, e cuidado com as Borrachas: apagam o seu escudo num instante."')
obj('investigar', 'caderno_prensas', 196, 93, 'Caderno das prensas', grupo='caderno', texto='"Painel das prensas: cada alavanca troca dois ou três portões. Três puxadas abrem tudo. A da oficina de tintas é a isca."',
    emboscada=EMB_O, emboscada_aviso='AS PRENSAS LIGARAM!')
LEVERS = {'alavanca_1': ['corredor_a', 'corredor_b'], 'alavanca_2': ['corredor_b', 'corredor_c'],
          'alavanca_3': ['corredor_a', 'corredor_c', 'portao_atelie'], 'alavanca_4': ['corredor_b', 'portao_atelie']}
sols = []
for n in range(1, 5):
    for combo in itertools.combinations(LEVERS, n):
        st = {k: False for k in GATE_SET}
        for lv in combo:
            for gt in LEVERS[lv]:
                st[gt] = not st[gt]
        if all(st.values()):
            sols.append(combo)
assert len(sols) == 1 and len(sols[0]) == 3, sols
lever_pos = {'alavanca_1': (190, 81), 'alavanca_2': (214, 81), 'alavanca_3': (190, 111), 'alavanca_4': (228, 111)}
lever_names = {'alavanca_1': 'Alavanca da oficina de molduras', 'alavanca_2': 'Alavanca da oficina de prensas',
               'alavanca_3': 'Alavanca da oficina de tintas', 'alavanca_4': 'Alavanca da oficina de vidro'}
for lv, (x, y) in lever_pos.items():
    obj('alavanca', lv, x, y, lever_names[lv], grupo='alavancas', alterna=LEVERS[lv])
obj('alavanca_atalho', 'alavanca_porto', 202, 111, 'Alavanca do atalho', portao='atalho_porto', texto='Atalho aberto: dá pra voltar direto ao porto.')
obj('fogueira', 'fogo_oficinas', 202, 96, 'Fogueira das oficinas')
obj('fogueira', 'fogo_prensas', 198, 40, 'Fogueira das prensas')
obj('fogueira', 'fogo_norte', 140, 20, 'Fogueira das oficinas do norte')
registro(5, 138, 33)

# ---- Ateliê Central
obj('fogueira', 'fogo_atelie', 80, 26, 'Fogueira do Ateliê')
registro(6, 34, 78)
obj('deco_texto', 'placa_atelie', 80, 18, 'Placa dourada', texto='ATELIÊ CENTRAL — Exposição permanente do Curador. "Toda obra precisa de uma moldura. Toda moldura precisa de um dono."')

# comida espalhada
for (x, y) in [(186, 150), (230, 140), (183, 168), (112, 146), (152, 150), (100, 176), (45, 150), (16, 120), (70, 175),
               (110, 85), (151, 73), (100, 108), (186, 98), (224, 99), (190, 66), (226, 44), (186, 20), (106, 40), (150, 42), (60, 86)]:
    obj('comida', 'comida_%d_%d' % (x, y), x, y, 'Comida')
def free_near(x, y):
    taken = {tuple(o['cel']) for o in OBJ}
    for r in range(0, 6):
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                c = (x + dx, y + dy)
                if inside(*c) and g[c[1]][c[0]] in '._,=-:' and c not in taken and all(
                        (c[0] + ax, c[1] + ay) not in taken for ax in (-1, 0, 1) for ay in (-1, 0, 1)):
                    return c
    return None

def fill_trees(seed, thr=0.62):
    busy = set()
    for o in OBJ:
        x, y = o['cel']
        for dy in range(-3, 4):
            for dx in range(-3, 4):
                busy.add((x + dx, y + dy))
    cand = []
    for y in range(3, H - 3):
        for x in range(3, W - 3):
            if g[y][x] != '.' or (x, y) in busy:
                continue
            if all(g[y + dy][x + dx] in '.T' for dy in range(-2, 3) for dx in range(-2, 3)) and noise(x * 0.9 + seed, y * 0.9) > thr:
                cand.append((x, y))
    for (x, y) in cand:
        g[y][x] = 'T'
    return len(cand)
# ---------------------------------------------------------------- baús (só dentro das casas) e bosquinhos
N_BOSQUE = fill_trees(53, 0.35)

AREAS = [
    {'nome': 'Porto das Tintas', 'rect': [171, 119, W - 1, H - 1]},
    {'nome': 'Vila das Fachadas', 'rect': [92, 118, 165, H - 1]},
    {'nome': 'Bosque dos Lápis', 'rect': [0, 100, 86, H - 1]},
    {'nome': 'Mercado de Molduras', 'rect': [92, 56, 165, 112]},
    {'nome': 'Oficinas dos Artesãos', 'rect': [171, 0, W - 1, 114], 'extra': [[92, 0, 167, 50]]},
    {'nome': 'Ateliê Central', 'rect': [0, 0, 86, 94]},
]
def _area_of(x, y):
    for i, a in enumerate(AREAS):
        for r in a.get('extra', []):
            if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
                return i
    for i, a in enumerate(AREAS):
        r = a['rect']
        if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
            return i
    return -1

def _inside(hz, x, y):
    x0, y0, w, h = hz[:4]
    return x0 < x < x0 + w - 1 and y0 < y < y0 + h - 1

NOMES = {(190, 124): 'Posto do porto', (213, 122): 'Armazém de tintas', (176, 126): 'Casa do pintor de barcos',
         (119, 120): 'Casa Original', (95, 133): 'Ateliê do retratista', (150, 133): 'Galeria da vila',
         (36, 170): 'Cabana dos pintores', (6, 116): 'Casinha do guarda-florestal', (12, 138): 'Depósito de lápis',
         (120, 57): 'Loja de tintas', (93, 80): 'Moldureiro', (93, 67): 'Casa de leilões',
         (14, 8): 'Ateliê Central', (30, 75): 'Cabana do aprendiz', (56, 76): 'Depósito de molduras'}
OFICINAS = ['Oficina de molduras', 'Oficina de prensas', 'Oficina de tintas', 'Oficina de vidro', 'Oficina de pincéis',
            'Oficina de papel', 'Oficina de gesso', 'Oficina de lápis', 'Oficina de tecidos', 'Oficina de cavaletes',
            'Oficina de carimbos', 'Oficina de vitrais', 'Oficina de bronze', 'Oficina de cerâmica', 'Oficina de mosaicos',
            'Oficina de gravuras', 'Oficina de letreiros', 'Oficina de máscaras', 'Oficina de marionetes', 'Oficina de lustres',
            'Oficina de tapetes', 'Oficina de relógios']
SOBRENOMES = ['Aquarela', 'Nanquim', 'Pastel', 'Guache', 'Carvão', 'Sépia', 'Ocre', 'Anil', 'Carmim', 'Cobalto', 'Grafite', 'Vermelhão']
CASAS = []
_sob = 0
_of = 0
for hi, hz in enumerate(HOUSES):
    x0, y0, w, h, side, pos, dw, wall = hz
    nome = NOMES.get((x0, y0))
    for o in OBJ:
        if nome is None and o['tipo'] == 'investigar' and _inside(hz, *o['cel']) and o['nome'].lower().startswith('casa'):
            nome = o['nome']
    area = _area_of(x0 + w // 2, y0 + h // 2)
    if nome is None:
        if area == 4: nome = OFICINAS[_of % len(OFICINAS)]; _of += 1
        elif area == 3: nome = 'Loja da família %s' % SOBRENOMES[_sob % len(SOBRENOMES)]; _sob += 1
        else: nome = 'Casa dos %s' % SOBRENOMES[_sob % len(SOBRENOMES)]; _sob += 1
    CASAS.append({'rect': [x0, y0, x0 + w - 1, y0 + h - 1], 'nome': nome, 'cor': (hi * 3) % 8, 'pedra': wall == 'P'})
    if nome == 'Casa Original':
        CASAS[-1]['viva'] = True  # a única casa que ainda tem cor
    ox, oy = {'n': (0, -1), 's': (0, 1), 'o': (-1, 0), 'l': (1, 0)}[side]
    dx0 = x0 + pos if side in 'ns' else (x0 if side == 'o' else x0 + w - 1)
    dy0 = y0 + pos if side in 'ol' else (y0 if side == 'n' else y0 + h - 1)
    ax, ay = (1, 0) if side in 'ns' else (0, 1)
    taken = {tuple(o['cel']) for o in OBJ}
    for c in [(dx0 + ox - ax, dy0 + oy - ay), (dx0 + ox + ax * dw, dy0 + oy + ay * dw), (dx0 + ox * 2 - ax, dy0 + oy * 2 - ay)]:
        if inside(*c) and g[c[1]][c[0]] in '._,=-:' and c not in taken:
            obj('deco_texto', 'placa_casa_%d' % hi, c[0], c[1], nome, placa=True, texto='Placa na porta: "%s".' % nome)
            break
def _spot_in(hz, avoid_door=True):
    """Canto/encosto livre dentro da casa (encostado na parede, longe da porta e de outros objetos)."""
    x0, y0, w, h, side, pos, dw, wall = hz
    taken = {tuple(o['cel']) for o in OBJ}
    best = None
    for y in range(y0 + 1, y0 + h - 1):
        for x in range(x0 + 1, x0 + w - 1):
            if g[y][x] != '_' or any((x + ax, y + ay) in taken for ax in (-1, 0, 1) for ay in (-1, 0, 1)):
                continue
            walls = sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if g[y + dy][x + dx] in 'WP')
            near_door = any(g[y + dy][x + dx] == '_' and not (x0 < x + dx < x0 + w - 1 and y0 < y + dy < y0 + h - 1)
                            for dx in range(-2, 3) for dy in range(-2, 3) if inside(x + dx, y + dy))
            if walls == 0 or near_door:
                continue
            score = walls * 10 + R.random()
            if best is None or score > best[0]:
                best = (score, x, y)
    return None if best is None else (best[1], best[2])

# livros: registros e investigações que estavam fora de casa vão pra uma mesa dentro de uma casa da mesma área
for o in OBJ:
    if o['tipo'] in ('registro', 'investigar') and not any(_inside(hz, *o['cel']) for hz in HOUSES):
        ar = _area_of(*o['cel'])
        cands = sorted([hz for hz in HOUSES if _area_of(hz[0] + hz[2] // 2, hz[1] + hz[3] // 2) == ar and hz[2] * hz[3] < 600],
                       key=lambda hz: abs(hz[0] - o['cel'][0]) + abs(hz[1] - o['cel'][1]))
        for hz in cands:
            sp = _spot_in(hz)
            if sp:
                o['cel'] = [sp[0], sp[1]]
                break
# investigações já dentro de casa também ficam encostadas na parede (mesa com livro)
for o in OBJ:
    if o['tipo'] in ('registro', 'investigar'):
        for hz in HOUSES:
            if _inside(hz, *o['cel']):
                x, y = o['cel']
                if not any(g[y + dy][x + dx] in 'WP' for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    o['cel'] = [-99, -99]
                    sp = _spot_in(hz)
                    o['cel'] = [sp[0], sp[1]] if sp else [x, y]
                break

# baús: todos dentro das casas (abre com F); alguns marcados pro mímico
mim_n = sum(1 for o in OBJ if o['tipo'] == 'bau' and o.get('mimico'))
OBJ[:] = [o for o in OBJ if o['tipo'] != 'bau']
_ordem = sorted(range(len(HOUSES)), key=lambda i: (HOUSES[i][2] * HOUSES[i][3] >= 600, R.random()))
_baus = []
for hi in _ordem:
    sp = _spot_in(HOUSES[hi])
    if sp:
        _baus.append(obj('bau', 'bau_casa_%d' % hi, sp[0], sp[1], 'Baú'))
R.shuffle(_baus)
# só poucas casas têm baú (no máx. 1 por área, 7 no total); 2 deles são o mímico
_rb = random.Random(77)  # gerador próprio: não mexe no sorteio do resto do mapa
_cand = _baus[:]
_rb.shuffle(_cand)
_fica, _areas_usadas = [], []
for b in _cand:
    a_ = _area_of(b['cel'][0], b['cel'][1])
    if _areas_usadas.count(a_) >= 2 or len(_fica) >= 10:
        continue
    _areas_usadas.append(a_)
    _fica.append(b)
_ids_fica = {b['id'] for b in _fica}
OBJ[:] = [o for o in OBJ if o['tipo'] != 'bau' or o['id'] in _ids_fica]
for b in _fica[:3]:
    b['mimico'] = True

# ---------------------------------------------------------------- bolsões fechados pelo mato: abre uma trilha até o resto do mapa
def _ligar_bolsoes():
    st0 = [(x, y) for y in range(H) for x in range(W) if g[y][x] == 'S'][0]
    def flood(src):
        seen = {src}; q_ = collections.deque([src])
        while q_:
            x, y = q_.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n_ = (x + dx, y + dy)
                if inside(*n_) and n_ not in seen and g[n_[1]][n_[0]] not in BLOCK:
                    seen.add(n_); q_.append(n_)
        return seen
    for _ in range(80):
        main = flood(st0)
        lost = [(x, y) for y in range(H) for x in range(W) if g[y][x] not in BLOCK and (x, y) not in main]
        if not lost:
            return
        pocket = flood(lost[0])
        # caminho mais curto passando só por árvore até o chão alcançável
        prev = {c: None for c in pocket}; q_ = collections.deque(pocket); fim = None
        while q_ and fim is None:
            x, y = q_.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n_ = (x + dx, y + dy)
                if not inside(*n_) or n_ in prev:
                    continue
                if n_ in main:
                    prev[n_] = (x, y); fim = n_; break
                if g[n_[1]][n_[0]] == 'T':
                    prev[n_] = (x, y); q_.append(n_)
        if fim is None:
            for (x, y) in pocket:
                if g[y][x] in '.,':
                    g[y][x] = 'T'
            continue
        c = prev[fim]
        while c is not None and c not in pocket:
            g[c[1]][c[0]] = '.'
            c = prev[c]
_ligar_bolsoes()

ETAPAS = [
    {'id': 'p1', 'area': 0, 'tipo': 'investigar', 'grupo': 'posto', 'n': 1, 'texto': 'A ponte está erguida. Procure pistas no posto do porto'},
    {'id': 'p2', 'area': 0, 'tipo': 'coletar', 'grupo': 'tubos', 'n': 3, 'texto': 'Encontre os 3 tubos de tinta (armazém, barco encalhado e píer oeste)'},
    {'id': 'p3', 'area': 0, 'tipo': 'usar', 'alvo': 'pincel_ponte', 'abre': ['ponte_tintas'], 'texto': 'Pinte a corda da ponte com o Pincel da Ponte'},
    {'id': 'v1', 'area': 1, 'tipo': 'investigar', 'grupo': 'fachadas', 'n': 6, 'texto': 'Investigue as 6 casas desbotadas da vila'},
    {'id': 'v2', 'area': 1, 'tipo': 'moradores', 'grupo': 'rascunhos_vila', 'n': 3, 'texto': 'Encontre os 3 moradores meio apagados'},
    {'id': 'v3', 'area': 1, 'tipo': 'usar', 'alvo': 'casa_original', 'abre': ['portao_vila'], 'texto': 'Devolva a cor ao quadro da Casa Original'},
    {'id': 'b1', 'area': 2, 'tipo': 'rastro', 'grupo': 'raspas', 'texto': 'Siga as raspas de lápis pelo bosque'},
    {'id': 'b2', 'area': 2, 'tipo': 'moradores', 'grupo': 'pintores', 'n': 3, 'texto': 'Encontre os 3 pintores escondidos no bosque'},
    {'id': 'b3', 'area': 2, 'tipo': 'sequencia', 'grupo': 'lanternas', 'ordem': ['lampiao_vermelho', 'lampiao_laranja', 'lampiao_amarelo', 'lampiao_verde', 'lampiao_azul'],
     'abre': ['portao_bosque'], 'fim': 'As cinco cores brilham juntas: o portão norte do bosque se abre!', 'erro': 'Fora da ordem do arco-íris... os lampiões se apagam.',
     'texto': 'Acenda os 5 lampiões do bosque na ordem do arco-íris'},
    {'id': 'm1', 'area': 3, 'tipo': 'moradores', 'grupo': 'feirantes', 'n': 3, 'texto': 'Encontre os 3 feirantes escondidos'},
    {'id': 'm2', 'area': 3, 'tipo': 'coletar', 'grupo': 'potes', 'n': 3, 'texto': 'Recupere os 3 potes de cores primárias'},
    {'id': 'm3', 'area': 3, 'tipo': 'usar', 'alvo': 'fonte_cores', 'abre': ['portao_mercado'], 'texto': 'Devolva as cores à Fonte das Cores'},
    {'id': 'o1', 'area': 4, 'tipo': 'moradores', 'grupo': 'artesaos', 'n': 3, 'texto': 'Solte os 3 artesãos emoldurados'},
    {'id': 'o2', 'area': 4, 'tipo': 'investigar', 'grupo': 'caderno', 'n': 1, 'texto': 'Leia o caderno das prensas'},
    {'id': 'o3', 'area': 4, 'tipo': 'alavancas', 'grupo': 'alavancas', 'portoes': GATE_SET, 'texto': 'Abra os 3 corredores e o portão do Ateliê com as alavancas'},
    {'id': 'a1', 'area': 5, 'tipo': 'chegar', 'rect': [22, 14, 66, 62], 'texto': 'Entre no salão do Ateliê Central'},
    {'id': 'a2', 'area': 5, 'tipo': 'chefe', 'cel': [44, 38], 'chefe': 'curador', 'texto': 'Derrote O Curador'},
]

# ---------------------------------------------------------------- relevo (alturas em metros)
def area_target(x, y):
    a = _area_of(x, y)
    lomba = 0.5 if g[y][x] in '.T' and noise(x * 0.55 + 40, y * 0.5 - 20, 0.9) > 0.3 else 0.0   # morrinhos nos gramados
    if a == 0:
        if g[y][x] in '_S':
            return 0.0
        return 1.0 + lomba if y <= 138 else 0.5   # o porto sobe um degrau até as casas do alto
    if a == 1:                                   # vila em terraços descendo pro mar
        if y >= 172: return 0.5
        if y >= 155: return 1.0
        if y >= 147: return 1.5
        return 2.5
    if a == 2:
        return max(0.5, 1.2 + 0.9 * noise(x * 0.6, y * 0.5, 0.8))
    if a == 3:                                   # a praça da fonte fica num tablado mais alto
        return 3.0 if 118 <= x <= 142 and 78 <= y <= 94 else 2.5 + lomba
    if a == 4:
        if x >= 171:
            return (1.5 if y >= 74 else (2.5 if y >= 50 else (3.0 if y >= 28 else 3.5))) + lomba
        return 3.5 + lomba
    if a == 5:                                   # o Ateliê no alto da colina
        return 4.5 if y < 70 else 3.5 + lomba
    return 1.0
def walk(x, y):
    return inside(x, y) and g[y][x] not in BLOCK

def q(v, step=0.5):
    return round(v / step) * step

HT = [[0.0] * W for _ in range(H)]
for y in range(H):
    for x in range(W):
        if (x, y) in FIX:
            HT[y][x] = FIX[(x, y)]
        elif g[y][x] == '~':
            HT[y][x] = 0.0
        else:
            HT[y][x] = q(area_target(x, y))
# encostas: entre duas células andáveis vizinhas a diferença é no máximo 0,5 m (rampa); só desce
changed = True
while changed:
    changed = False
    for y in range(H):
        for x in range(W):
            if not walk(x, y):
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if walk(x + dx, y + dy) and HT[y][x] > HT[y + dy][x + dx] + 0.5:
                    HT[y][x] = HT[y + dy][x + dx] + 0.5
                    changed = True
# o que bloqueia fica na altura do chão mais alto em volta (paredões do morro e do penhasco usam o morro)
for y in range(H):
    for x in range(W):
        if walk(x, y):
            continue
        nb = [HT[y + dy][x + dx] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if walk(x + dx, y + dy)]
        if g[y][x] == '~':
            HT[y][x] = min(nb) if nb else 0.0          # nível da água = chão mais baixo em volta
        else:
            HT[y][x] = max(nb + [q(area_target(x, y)) if g[y][x] == '#' else 0.0])
ALT = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
RELEVO = [''.join(ALT[min(len(ALT) - 1, max(0, int(round(HT[y][x] / 0.25))))] for x in range(W)) for y in range(H)]

if '--png' in sys.argv:
    from PIL import Image, ImageDraw
    COR = {'~': (40, 110, 150), ',': (220, 200, 140), '.': (110, 140, 80), '=': (150, 120, 80), '-': (160, 160, 150),
           '_': (130, 90, 55), ':': (95, 75, 45), '+': (255, 60, 200), '#': (90, 85, 80), 'W': (90, 55, 35), 'P': (120, 115, 110),
           'T': (40, 75, 35), '|': (70, 50, 30), 'X': (180, 140, 60), 'S': (255, 255, 255)}
    Z = 5
    img = Image.new('RGB', (W * Z, H * Z))
    d = ImageDraw.Draw(img)
    for y in range(H):
        for x in range(W):
            d.rectangle([x * Z, y * Z, x * Z + Z - 1, y * Z + Z - 1], fill=COR.get(g[y][x], (255, 0, 0)))
    TC = {'registro': (255, 255, 0), 'fogueira': (255, 120, 0), 'morador': (0, 255, 255), 'coletar': (255, 0, 0),
          'rastro': (255, 160, 200), 'usar': (0, 0, 255), 'investigar': (255, 255, 255), 'lampiao': (255, 230, 120),
          'alavanca': (200, 0, 255), 'alavanca_atalho': (120, 0, 200), 'bau': (130, 60, 0), 'comida': (0, 200, 0)}
    for o in OBJ:
        x, y = o['cel']
        d.ellipse([x * Z - 3, y * Z - 3, x * Z + Z + 2, y * Z + Z + 2], fill=TC.get(o['tipo'], (255, 0, 0)), outline=(0, 0, 0))
    img.save(sys.argv[sys.argv.index('--png') + 1])


if ERROS:
    print('\n'.join(ERROS))

# ---------------------------------------------------------------- monstros (Ilha 2 é mais difícil: mais pontos e bandos maiores)
MOB_PLANO = [
    (0, 'rascunho', 10, 3), (0, 'respingo', 6, 2), (0, 'pincel_seco', 5, 2), (0, 'borracha', 4, 1),
    (1, 'rascunho', 10, 4), (1, 'copia_torta', 7, 2), (1, 'moldura', 6, 1), (1, 'pincel_seco', 6, 2), (1, 'respingo', 4, 2),
    (2, 'pincel_seco', 8, 2), (2, 'apontador', 7, 2), (2, 'rascunho', 8, 3), (2, 'respingo', 6, 2), (2, 'moldura', 3, 1),
    (3, 'moldura', 6, 1), (3, 'copia_torta', 8, 2), (3, 'borracha', 6, 2), (3, 'respingo', 6, 3), (3, 'rascunho', 6, 3),
    (4, 'apontador', 9, 2), (4, 'borracha', 7, 2), (4, 'copia_torta', 7, 2), (4, 'pincel_seco', 6, 2), (4, 'rascunho', 8, 3), (4, 'moldura', 5, 1),
]
INIMIGOS = []
_rm = random.Random(20270101)
_casa = set()
for (hx, hy, hw, hh, *_r) in HOUSES:
    for yy in range(hy, hy + hh):
        for xx in range(hx, hx + hw):
            _casa.add((xx, yy))
_obj_cel = {tuple(o['cel']) for o in OBJ}
_gate_cel = {tuple(c) for cs in GATES.values() for c in cs}
_start = [(x, y) for y in range(H) for x in range(W) if g[y][x] == 'S'][0]
def _mob_ok(x, y, a, tipo):
    if not inside(x, y) or g[y][x] not in '._,=-' or _area_of(x, y) != a or (x, y) in _gate_cel or (x, y) in _casa:
        return False
    if abs(x - _start[0]) + abs(y - _start[1]) < 26:
        return False
    if any(abs(x - ox) + abs(y - oy) < 3 for (ox, oy) in _obj_cel):
        return False
    if tipo == 'moldura':
        # pendurada: colada numa parede de casa, mas com chão livre na frente
        return any(g[y + dy][x + dx] in 'WP' for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if inside(x + dx, y + dy)) and \
            sum(1 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if inside(x + dx, y + dy) and g[y + dy][x + dx] not in BLOCK) >= 2
    return all(g[y + dy][x + dx] not in BLOCK for dx in (-1, 0, 1) for dy in (-1, 0, 1) if inside(x + dx, y + dy))
for (a, tipo, n, bando) in MOB_PLANO:
    rs = [AREAS[a]['rect']] + AREAS[a].get('extra', [])
    feitos = 0
    tent = 0
    while feitos < n and tent < 8000:
        tent += 1
        r = _rm.choice(rs)
        x, y = _rm.randint(r[0], r[2]), _rm.randint(r[1], r[3])
        if not _mob_ok(x, y, a, tipo):
            continue
        if any(abs(x - m['cel'][0]) + abs(y - m['cel'][1]) < 7 for m in INIMIGOS):
            continue
        INIMIGOS.append({'tipo': tipo, 'cel': [x, y], 'area': a, 'bando': bando})
        feitos += 1
    if feitos < n:
        ERROS.append('sem lugar para %s na área %d (%d/%d)' % (tipo, a, feitos, n))
# ---------------------------------------------------------------- validação: cada etapa alcançável na ordem
rows = [''.join(r) for r in g]
cells_of = lambda ch: [(x, y) for y in range(H) for x in range(W) if rows[y][x] == ch]
start = cells_of('S')[0]

# ---------------------------------------------------------------- nado: mar perto da costa
# Só o mar ligado à borda do mapa, até 4 células da terra, dentro de uma área só (não dá pra nadar de uma área
# pra outra: a divisa fica sem nado) e sem furar portão nenhum (cada trecho é testado contra vazamento).
def area_idx(x, y):
    for i, a in enumerate(AREAS):
        for r in a.get('extra', []):
            if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
                return i
    for i, a in enumerate(AREAS):
        r = a['rect']
        if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
            return i
    return -1

SWIM = set()
sea = set()
q = collections.deque((x, y) for y in range(H) for x in range(W) if (x in (0, W - 1) or y in (0, H - 1)) and rows[y][x] == '~')
sea.update(q)
while q:
    x, y = q.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        n = (x + dx, y + dy)
        if inside(*n) and n not in sea and rows[n[1]][n[0]] == '~':
            sea.add(n); q.append(n)
dland = {}
q = collections.deque()
for y in range(H):
    for x in range(W):
        if rows[y][x] != '~':
            dland[(x, y)] = 0; q.append((x, y))
while q:
    x, y = q.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        n = (x + dx, y + dy)
        if inside(*n) and n not in dland:
            dland[n] = dland[(x, y)] + 1; q.append(n)
cand = set()
for (x, y) in sea:
    a = area_idx(x, y)
    if a < 0 or dland.get((x, y), 99) > 4 or x in (0, W - 1) or y in (0, H - 1):
        continue
    if all(rows[y + dy][x + dx] != '~' or area_idx(x + dx, y + dy) == a for dx in (-1, 0, 1) for dy in (-1, 0, 1) if inside(x + dx, y + dy)):
        cand.add((x, y))

def passable(x, y):
    return rows[y][x] not in BLOCK or (x, y) in SWIM

def leak_free():
    # o nado não pode levar a nenhum chão que a pé ainda não dava pra alcançar, em nenhuma etapa
    global SWIM
    cl = set(GATES)
    stages = []
    for st in ETAPAS:
        stages.append(set(cl))
        for k in st.get('abre', []):
            cl.discard(k)
        if st['tipo'] == 'alavancas':
            for k in st['portoes']:
                cl.discard(k)
    stages.append(set(cl))
    keep = SWIM
    for c in stages:
        SWIM = set()
        dry = set(reachable(c))
        SWIM = keep
        wet = {p for p in reachable(c) if rows[p[1]][p[0]] != '~'}
        if not wet <= dry:
            return False
    return True

def reachable(closed):
    blocked = set(map(tuple, itertools.chain.from_iterable(GATES[k] for k in closed)))
    seen = {start: 0}
    q = collections.deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if inside(nx, ny) and passable(nx, ny) and (nx, ny) not in blocked and (nx, ny) not in seen:
                seen[(nx, ny)] = seen[(x, y)] + 1
                q.append((nx, ny))
    return seen

# alavancas de atalho: precisam ser alcançáveis com o próprio portão ainda fechado (abrem por um lado só)
for o in OBJ:
    if o['tipo'] == 'alavanca_atalho':
        seen_at = reachable([o['portao']])
        x, y = o['cel']
        if not any((x + dx, y + dy) in seen_at for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
            ERROS.append('atalho inalcançável: %s em %s' % (o['id'], o['cel']))

def bfs_from(src, closed):
    blocked = set(map(tuple, itertools.chain.from_iterable(GATES[k] for k in closed)))
    seen = {src: 0}
    q = collections.deque([src])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if inside(nx, ny) and passable(nx, ny) and (nx, ny) not in blocked and (nx, ny) not in seen:
                seen[(nx, ny)] = seen[(x, y)] + 1
                q.append((nx, ny))
    return seen

by_id = {o['id']: o for o in OBJ}
def step_objects(st):
    if st['tipo'] in ('ler', 'usar'):
        return [by_id[st['alvo']]]
    if st['tipo'] == 'sequencia':
        return [by_id[i] for i in st['ordem']]
    if st['tipo'] == 'rastro':
        return sorted([o for o in OBJ if o.get('grupo') == st['grupo']], key=lambda o: o['ordem'])
    if st['tipo'] == 'chegar':
        x0, y0, x1, y1 = st['rect']
        return [{'id': 'celeiro', 'cel': [(x0 + x1) // 2, (y0 + y1) // 2]}]
    if st['tipo'] == 'chefe':
        return [{'id': 'mestre', 'cel': st['cel']}]
    found = [o for o in OBJ if o.get('grupo') == st['grupo']]
    assert len(found) >= st.get('n', 1), st
    return found

# trechos de nado: entra um por um, e fica só se não abrir caminho por fora dos portões
comps = []
left_c = set(cand)
while left_c:
    a = left_c.pop(); grp = {a}; st_ = [a]
    while st_:
        cx, cy = st_.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nb = (cx + dx, cy + dy)
            if nb in left_c:
                left_c.discard(nb); grp.add(nb); st_.append(nb)
    comps.append(grp)
comps.sort(key=lambda c: (-len(c), min(c)))
cortados = 0
for grp in comps:
    SWIM |= grp
    if not leak_free():
        SWIM -= grp
        cortados += 1

# barris boiando (com itens) em trechos de nado, 2 a 3 células da costa, espalhados
BARRIS = []
pool = sorted(c for c in SWIM if 2 <= dland[c] <= 3)
R2 = random.Random(77)
R2.shuffle(pool)
for c in pool:
    if len(BARRIS) >= 14:
        break
    if all(abs(c[0] - b[0]) + abs(c[1] - b[1]) > 22 for b in BARRIS):
        BARRIS.append(c)
for (x, y) in BARRIS:
    OBJ.append({'tipo': 'barril_mar', 'id': 'barril_%d_%d' % (x, y), 'cel': [x, y], 'nome': 'Barril boiando'})

closed = set(GATES)
pos = start
total_cells = 0
inter = 0
extra_s = 0
for st in ETAPAS:
    seen = reachable(closed)
    # nada das áreas seguintes pode estar acessível ainda (os portões precisam segurar mesmo)
    for k2, st2 in enumerate(ETAPAS):
        if st2['area'] > st['area']:
            for o in step_objects(st2):
                if tuple(o['cel']) in seen:
                    ERROS.append('vazamento: na etapa %s já dá pra chegar em %s (etapa %s)' % (st['id'], o['id'], st2['id']))
    objs = step_objects(st)
    need = st.get('n', len(objs))
    # caminho guloso pelo mais perto
    left = list(objs)
    taken = 0
    while taken < need:
        dist = bfs_from(pos, closed)
        best = None
        for o in left:
            c = tuple(o['cel'])
            near = [dist[(c[0] + dx, c[1] + dy)] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (c[0] + dx, c[1] + dy) in dist]
            if not near:
                continue
            d = min(near)
            if best is None or d < best[0]:
                best = (d, o)
        if best is None:
            raise SystemExit('etapa %s: %s não alcançável' % (st['id'], [o['id'] for o in left]))
        if st['tipo'] in ('rastro', 'sequencia'):
            best = (best[0], left[0]) if left else best
            c = tuple(left[0]['cel'])
            near = [dist[(c[0] + dx, c[1] + dy)] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (c[0] + dx, c[1] + dy) in dist]
            if not near:
                raise SystemExit('etapa %s: %s não alcançável' % (st['id'], left[0]['id']))
            best = (min(near), left[0])
        total_cells += best[0]
        pos = tuple(best[1]['cel'])
        if pos not in dist:
            pos = min(((pos[0] + dx, pos[1] + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (pos[0] + dx, pos[1] + dy) in dist), key=lambda c: dist[c])
        left.remove(best[1])
        taken += 1
        inter += 1
    extra_s += {'girar': 40, 'ler': 30, 'sequencia': 70, 'alavancas': 120, 'moradores': 10, 'investigar': 8, 'usar': 6}.get(st['tipo'], 4)
    for k in st.get('abre', []):
        closed.discard(k)
    if st['tipo'] == 'alavancas':
        for k in st['portoes']:
            closed.discard(k)

# no fim, com tudo aberto, todo lugar andável do mapa precisa ser alcançável
seen_all = reachable(set())
lost = [(x, y) for y in range(H) for x in range(W) if walk(x, y) and (x, y) not in seen_all]
if lost:
    # bolsões pequenos (entre árvores e pedras) viram mato; grandes são erro de desenho
    comp = []
    left = set(lost)
    while left:
        a = left.pop(); grp = [a]; st_ = [a]
        while st_:
            cx, cy = st_.pop()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nb = (cx + dx, cy + dy)
                if nb in left:
                    left.discard(nb); grp.append(nb); st_.append(nb)
        comp.append(grp)
    for grp in comp:
        if len(grp) > 12:
            ERROS.append('lugar sem acesso: %d células perto de %s' % (len(grp), grp[0]))
    if '--ver-bolsoes' in sys.argv:
        print([(len(c), c[0]) for c in comp])

if ERROS:
    print('\n'.join(sorted(set(ERROS))))
    raise SystemExit(1)

# tempo estimado (sem monstros): anda a 6 m/s, caminho real ~1,3× o mais curto, + interações e leitura
walk_s = total_cells * 2.0 / 6.0 * 1.3
explore_s = 0.35 * walk_s  # baús, comida, becos e áreas laterais
est = walk_s + explore_s + extra_s
land = sum(1 for r in rows for ch in r if ch not in '~')
print('mapa %dx%d (%d x %d m) · área de terra %d células (%.0f m²)' % (W, H, W * 2, H * 2, land, land * 4))
print('caminho mínimo pelas etapas: %d células = %.0f m' % (total_cells, total_cells * 2))
print('estimativa sem monstros: %.0f min (andar %.0f · explorar %.0f · objetivos/leitura %.0f)' % (est / 60, walk_s / 60, explore_s / 60, extra_s / 60))
print('árvores novas nos gramados: %d' % N_BOSQUE)
print('nado: %d células (%d trechos cortados por furar portão) · barris boiando: %d · baús: %d (%d pro mímico)' % (
    len(SWIM), cortados, len(BARRIS), sum(1 for o in OBJ if o['tipo'] == 'bau'), sum(1 for o in OBJ if o.get('mimico'))))
print('etapas %d · objetos %d · portões %d' % (len(ETAPAS), len(OBJ), len(GATES)))
print('monstros: %d pontos, %d monstros (sem contar o guardião)' % (len(INIMIGOS), sum(m['bando'] for m in INIMIGOS)))
_emb = [o['emboscada'] for o in OBJ if o.get('emboscada')]
print('emboscadas nos objetos: %d (%d monstros, %d a %d por emboscada)' % (len(_emb), sum(map(len, _emb)), min(map(len, _emb)), max(map(len, _emb))))

ATO = {
    'id': 'ilha2_ato1',
    'titulo': 'Capítulo 2 — Ilha do Rascunho · Ato 1: A Vila Desbotada',
    'nome_curto': 'Ilha do Rascunho — Ato 1',
    'descricao': 'A Ilha das Mil Cores perdeu a cor: o porto, a vila, o bosque, o mercado e as oficinas viraram rascunho nas mãos do Clone do Prompt Supremo. Devolva as cores até o Ateliê Central.',
    'objetivo': 'Devolva as cores da ilha: siga os objetivos até o Ateliê Central.',
    'chefe': 'curador',  # mapa do mundo e menu mostram o guardião do ato (antes: "em breve")
    'guardiao': 'O Curador',
    'dificuldade': 1.3,  # Ilha 1 = 1.0: monstros com +30% de vida e +18% de dano
    'vida_chefes': 1.8,
    'dano_monstros': 2.7,  # × 1,18 da dificuldade = 3,2 por ponto de dano (Ilha 1: 3,0); a Ilha 2 fica mais difícil pela vida, pelas mecânicas e pela quantidade
    'tema': 'ilha',
    'terreno': 'ilha',
    'estilo_terreno': 'rascunho',  # terreno desbotado (cinza) com respingos de cor, lápis gigantes, cavaletes e molduras
    'musica': 'ilha',
    'duracao': '60–80 min (com monstros)',
    'emboscada': ['rascunho', 'rascunho', 'respingo', 'copia_torta'],
    'ambiente': {'fundo': '4a4f58', 'luz': 'd8d4cc', 'luz_forca': 0.6, 'neblina': '6c6a70', 'neblina_densidade': 0.005,
                 'sol': 'f2ead8', 'sol_forca': 0.85, 'tinta_chao': 'c9c6c2', 'tinta_parede': 'd2cfcb', 'tochas': 'ffc070'},
    'introducao': [
        'A Ilha das Mil Cores era a casa dos artistas: cada porta pintada à mão, cada rua com um mural, cada criança com um caderno de desenhos.',
        'Até que chegou um visitante educado, sem pincel nem tinta, que só precisava de "um bom pedido" para copiar qualquer obra... melhor que a original.',
        'Toda obra copiada ficou cinza. Toda pessoa copiada virou rascunho. Agora o Clone do Prompt Supremo domina a ilha, e você desembarca no Porto das Tintas para devolver as cores.',
    ],
    'final': [
        'O Curador cai, e as molduras do salão se partem. Os artistas presos nos quadros respiram de novo.',
        'Lá no alto, na Montanha do Cavalete, as janelas do Museu do Supremo se acendem. Ele sabe que você está vindo.',
    ],
    'legenda': '~ água · , areia · . grama · = estrada · - calçamento · _ tábuas · : canteiro · + portão · # rocha · W madeira · P pedra · T árvore · | cerca · X caixotes · S início',
    'missao': {'areas': AREAS, 'objetos': OBJ, 'etapas': ETAPAS, 'portoes': GATES, 'inimigos': INIMIGOS, 'chefe': 'curador',
               'mimico': 'copia_torta',
               'emboscada_alavanca': ['apontador', 'copia_torta', 'rascunho', 'rascunho', 'borracha', 'respingo'],
               'emboscada_ponte': ['rascunho', 'rascunho', 'rascunho', 'respingo', 'pincel_seco', 'copia_torta', 'borracha', 'moldura']},
    'atos': [{'n': 1, 'titulo': 'A Vila Desbotada', 'primeira_etapa': 'p1'}],
    'farol': [],
    'casas': CASAS,
    'nado': sorted([list(c) for c in SWIM]),
    'relevo': RELEVO,
    'mapa': rows,
}

if __name__ == '__main__' and len(sys.argv) > 1 and sys.argv[1].endswith('.json'):
    path = sys.argv[1]
    data = json.load(open(path, encoding='utf-8'))
    caps = data['capitulos']
    caps[:] = [c for c in caps if c['id'] != 'ilha2_ato1']
    i1 = [c['id'] for c in caps].index('ilha1_ato1')
    caps.insert(i1 + 1, ATO)  # logo depois da Ilha da Fome
    json.dump(data, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent='\t')
