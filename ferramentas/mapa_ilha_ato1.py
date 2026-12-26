## Ilha da Fome — Ato 1: O Paraíso Devastado (mapa, objetivos, puzzles e registros).
## Segue o guia "Scary Boys Capítulo 1 Ilha da Fome" (rota: porto → vila → campos → mercado → armazéns → Grande Celeiro).
## Gera um mapa grande (cada célula = 2 m) com terreno de ilha e grava no capitulos.json, logo depois do tutorial.
## Uso: python3 ferramentas/mapa_ilha_ato1.py jogo/data/capitulos.json
## Monstros espalhados por área conforme o guia ("inimigos") e o guardião do ato no Grande Celeiro (etapa "chefe").
##
## Letras do terreno ("terreno": "ilha"):
##   ~ água · , areia · . grama · = estrada de terra · - calçamento · _ tábuas · : plantação · + portão (chão)
##   # rocha · W parede de madeira · P parede de pedra · T árvore · | cerca · X caixotes/feno/barracas · S início
##   ; borda estreita do penhasco (anda devagar, se esgueirando)
## Relevo ("relevo"): uma letra por célula = altura em passos de 0,25 m (0-9, A-Z, a-z).
import json, sys, random, collections, itertools, math

W, H = 214, 176
R = random.Random(20261225)
g = [['~'] * W for _ in range(H)]
BLOCK = set('#WPT|X~')
DOORS = []
HOUSES = []   # (x0, y0, w, h, lado da porta, posição, largura da porta, parede)
FIX = {}      # alturas fixas (rampas, mirantes, borda do penhasco, torre do farol)
FAROL = []    # farol de pé (o mistério da ilha): retângulo da base, escolhido mais abaixo
HILLS = [(165, 48, 11, 2.5), (195, 66, 11, 2.5), (192, 110, 9, 2.0)]   # colinas dos espantalhos  # retângulo da torre do farol (paredes altas e quebradas)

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

# ---------------------------------------------------------------- ilha e costa
for y in range(H):
    for x in range(W):
        mx = min(x - 6, W - 7 - x)
        my = min(y - 5, H - 13 - y)
        if min(mx, my) + noise(x, y, 0.6) * 3.0 > 0:
            g[y][x] = '.'
# areia perto da água
for y in range(H):
    for x in range(W):
        if g[y][x] == '.' and any(inside(x + dx, y + dy) and g[y + dy][x + dx] == '~'
                                  for dx in range(-3, 4) for dy in range(-3, 4)):
            g[y][x] = ','

# ---------------------------------------------------------------- divisões entre as áreas (rocha + mata)
# portões nas divisões: a divisão fica reta perto deles (o portão atravessa ela inteira)
GATE_SPOTS = [(29, 114), (74, 142), (109, 108), (150, 128), (148, 73), (70, 93), (70, 15)]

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

belt([(4, 114), (74, 114)], 5, 1)                  # porto | armazéns
belt([(76, 108), (150, 108)], 5, 2)                # vila | mercado
belt([(150, 108), (150, 170)], 5, 3)               # vila | campos
belt([(148, 0), (148, 108)], 5, 4)                 # campos | mercado e celeiro
belt([(70, 0), (70, 112)], 5, 5)                   # armazéns | mercado e celeiro
belt([(70, 49), (148, 49)], 5, 6)                  # celeiro | mercado
# canal entre o porto e a vila (a ponte levadiça cruza)
rect(72, 112, 76, H - 1, '~')

GATES = {}
def gate(name, x0, y0, x1, y1, floor='+'):
    GATES[name] = [[x, y] for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)]
    rect(x0, y0, x1, y1, floor)

# ---------------------------------------------------------------- Área 1: Porto abandonado (x 6–71, y 118–168)
rect(8, 150, 71, 155, '_')                        # cais de tábuas na beira
line([(10, 150), (71, 150)], 1, '_')
rect(38, 156, 42, 168, '_')                        # píer principal (chegada)
rect(13, 156, 16, 166, '_')                        # píer oeste (barco abandonado)
rect(57, 156, 60, 162, '_')                        # píer quebrado
put(58, 160, '~'); put(59, 161, '~')
for k in range(4):
    put(39 + k % 2 * 2, 166 + k // 2, 'S')
# morro do farol: rochas com trilha sinuosa
rect(6, 118, 22, 140, '#')
line([(20, 146), (18, 140), (13, 137), (16, 132), (11, 129), (12, 127)], 2.2, ',')
# alto da colina (onde antes ficava o farol): um mirante gramado no topo do morro
HF = 6.0  # altura do alto do morro
rect(8, 120, 14, 127, '.')
put(11, 128, ','); put(12, 128, ',')
for y in range(120, 128):
    for x in range(8, 15):
        FIX[(x, y)] = HF
FIX[(11, 128)] = HF - 0.25; FIX[(12, 128)] = HF - 0.25
# a trilha do penhasco oeste chega no alto da colina
put(7, 127, '.'); FIX[(7, 127)] = HF
# penhasco oeste: borda estreita subindo da praia até o alto da colina
rect(3, 116, 5, 152, '~')
rect(7, 129, 9, 147, '#')
for i, y in enumerate(range(148, 126, -1)):
    put(6, y, ';'); FIX[(6, y)] = round(min(HF, 0.28 * i) * 4) / 4
rect(6, 148, 9, 149, ','); FIX[(6, 148)] = 0.0
# armazém do peixe com labirinto de caixotes
house(22, 131, 16, 14, ('s', 7), wall='P', floor='_')
for (x, y) in [(24, 133), (25, 133), (26, 133), (27, 133), (30, 135), (30, 136), (30, 137), (33, 133), (33, 134),
               (24, 137), (25, 137), (26, 137), (27, 137), (27, 138), (34, 138), (35, 138), (34, 139),
               (24, 141), (25, 141), (29, 140), (30, 140), (31, 140), (31, 141), (35, 135)]:
    put(x, y, 'X')
# capitania
house(46, 123, 11, 9, ('s', 4))
# praça do cais
rect(39, 138, 54, 148, '-')
line([(46, 132), (46, 149)], 3, '=')
line([(37, 145), (39, 145)], 3, '=')
line([(30, 145), (30, 149)], 3, '=')
# pátio das redes (cercado com aberturas)
rect(59, 125, 69, 138, '.')
frame(58, 124, 70, 139, '|')
for (x, y) in [(58, 133), (58, 134), (63, 139), (64, 139), (70, 128), (70, 129)]:
    put(x, y, '.')
for (x, y) in [(61, 127), (62, 127), (61, 128), (66, 131), (66, 132), (62, 135), (63, 135), (67, 136), (60, 131), (68, 126)]:
    put(x, y, 'X')
# estaleiro (casco de barco em conserto) e varais de peixe
rect(34, 119, 44, 128, '=')
rect(36, 122, 42, 124, 'X')
for x in range(48, 57, 2):
    line([(x, 119), (x, 121)], 1, '|')
blob(64, 145, 2.5, 'T', on='.')
forest(6, 116, 71, 149, thr=0.62, seed=1)
# caminho do porto até a ponte
line([(54, 143), (71, 143)], 3, '=')
gate('ponte', 72, 141, 76, 144)
# atalho porto ↔ armazéns (aberto lá de cima)
gate('atalho_porto', 28, 112, 31, 117)
line([(29, 118), (29, 130), (30, 131)], 3, '=')
scatter(8, 118, 71, 149, 'T', 0.025, keep=[(29, 125)])
scatter(8, 118, 71, 149, 'X', 0.012)

# ---------------------------------------------------------------- Área 2: Vila dos pescadores (x 78–147, y 113–162)
line([(77, 142), (146, 142)], 4, '=')             # rua principal
rect(103, 127, 121, 139, '-')                     # praça
rect(110, 131, 113, 134, 'X')                     # poço
for x in (90, 102, 122, 134):                     # becos norte-sul
    line([(x, 115), (x, 158)], 2, '=', only=set('.,'))
houses_n = [(79, 115), (92, 115), (124, 115), (136, 115)]
houses_s = [(79, 147), (92, 147), (104, 147), (116, 147), (128, 147)]
for (x, y) in houses_n:
    house(x, y, 9, 9, ('s', 3))
for (x, y) in houses_s:
    house(x, y, 9, 8, ('n', 3))
house(104, 115, 8, 9, ('s', 3))                   # casa da família do poço
house(138, 127, 8, 7, ('o', 2))                   # adega (fim do rastro)
gate('adega', 138, 129, 138, 130)                 # porta da adega (abre com os sinos)
for (x, y) in [(140, 128), (141, 128), (143, 131), (143, 132)]:
    put(x, y, 'X')
# galpão de redes na praia
house(140, 150, 7, 6, ('o', 2))
for (x, y) in [(84, 158), (85, 158), (97, 159), (120, 159), (121, 159), (133, 158)]:
    put(x, y, 'X')                                # barcos virados na areia
line([(146, 129), (147, 129)], 4, '=')
gate('porteira_vila', 148, 127, 152, 130)
gate('beco', 108, 106, 111, 111)                  # atalho vila ↔ mercado
line([(109, 112), (109, 127)], 3, '=')
# hortas cercadas e varais entre as casas
for (x0, y0) in [(80, 126), (125, 126), (94, 156), (118, 156)]:
    rect(x0, y0, x0 + 5, y0 + 1, ':')
for (x0, y0) in [(89, 147), (101, 147), (113, 147), (125, 147)]:
    line([(x0, y0 + 2), (x0, y0 + 5)], 1, '|', only=set('.'))
# salão do festival (destruído) ao lado da praça
house(124, 131, 11, 8, ('o', 3))
for (x, y) in [(126, 133), (127, 133), (131, 135), (132, 136), (129, 137)]:
    put(x, y, 'X')
blob(97, 130, 3, 'T', on='.')
# mirante da vila: plataforma de tábuas na encosta, com rampa (caminho opcional)
rect(114, 104, 121, 111, '#')
rect(116, 106, 119, 109, '_')
frame(115, 105, 120, 110, '|')
for i, y in enumerate((112, 111, 110)):
    put(117, y, '_'); put(118, y, '_'); FIX[(117, y)] = 4.0 + 0.5 * i; FIX[(118, y)] = 4.0 + 0.5 * i
for y in range(106, 110):
    for x in range(116, 120):
        FIX[(x, y)] = 5.5
rect(117, 113, 118, 117, '=')
blob(140, 120, 2, 'T', on='.')
scatter(78, 113, 147, 162, 'T', 0.02)
forest(78, 113, 147, 160, thr=0.66, seed=2)

# ---------------------------------------------------------------- Área 3: Campos da colheita (x 153–207, y 6–150)
line(wobble([(153, 128), (165, 128), (172, 118), (172, 100), (176, 92), (176, 70), (170, 56), (180, 40), (182, 26)], 2.5, seed=7), 3, '=')
line(wobble([(176, 92), (196, 92), (200, 70), (196, 40), (184, 26)], 2.5, seed=8), 3, '=')      # rota leste (beira-mar)
line(wobble([(165, 128), (196, 128)], 2, seed=9), 3, '=')
line([(172, 74), (152, 74)], 3, '=')
line(wobble([(170, 56), (158, 44), (162, 34)], 2, seed=10), 2, '=')        # trilha do lago
line(wobble([(176, 70), (190, 70), (196, 92)], 2, seed=11), 2, '=')
rect(153, 96, 207, 97, '~')                       # riacho
rect(165, 95, 168, 98, '_')                       # ponte oeste
rect(191, 95, 194, 98, '_')                       # ponte leste
# plantações cercadas (com aberturas: labirinto de cercas)
plots = [(156, 102, 168, 113), (177, 102, 190, 114), (156, 116, 166, 124), (178, 118, 186, 125),
         (154, 78, 168, 92), (180, 76, 194, 89), (154, 58, 166, 70), (181, 50, 194, 64)]
for i, (x0, y0, x1, y1) in enumerate(plots):
    rect(x0, y0, x1, y1, ':')
    frame(x0, y0, x1, y1, '|')
    for k in range(2):
        put(x0 + 3 + k, y1, ':'); put(x1, y0 + 2 + k, ':')
    if i % 2 == 0:
        for k in range(2):
            put(x0, y1 - 3 - k, ':')
# labirinto do espantalho (dentro do primeiro talhão)
for (x, y) in [(159, 105), (160, 105), (161, 105), (161, 106), (161, 107), (164, 104), (164, 105), (164, 106),
               (158, 109), (159, 109), (160, 109), (163, 109), (164, 109), (165, 109), (166, 107), (166, 108)]:
    put(x, y, '|')
house(155, 134, 12, 9, ('n', 5))                  # casa perto dos campos (registro 4)
house(188, 120, 13, 10, ('o', 4))                 # celeiro pequeno / galpão
for (x, y) in [(190, 122), (191, 122), (197, 126), (198, 126), (193, 127)]:
    put(x, y, 'X')
rect(157, 18, 169, 29, '~')                       # lago
rect(163, 30, 165, 33, '_')                       # pier do lago
rect(170, 23, 178, 24, '~')                       # canal até o moinho
house(179, 16, 9, 9, ('s', 3), wall='P', floor='_')   # moinho
rect(177, 26, 189, 30, '.')
line([(171, 25), (171, 34)], 2, '=')
for (x, y) in [(186, 80), (187, 80), (168, 120), (160, 60), (190, 54)]:
    put(x, y, 'X')                                # fardos de feno
gate('porteira_mercado', 146, 72, 152, 75)
orchard(197, 52, 206, 90)                          # pomar à beira-mar
orchard(154, 36, 168, 46)
blob(200, 30, 3, '#', on='.')                       # rochedos perto do moinho
blob(192, 10, 2.5, '#', on='.')
blob(176, 40, 2, '#', on='.')
rect(155, 145, 160, 148, '~')                       # bebedouro dos animais
frame(170, 136, 182, 146, '|')                      # curral vazio
for (x, y) in [(170, 140), (170, 141), (176, 136), (177, 136)]:
    put(x, y, '.')
house(196, 138, 7, 6, ('n', 2))                     # casinha do caseiro
# penhasco leste: paredão de rocha e uma borda estreita junto ao mar, da praia até a gruta do contrabandista
rect(206, 96, 213, 140, '~')
rect(201, 99, 204, 136, '#')
for i, y in enumerate(range(137, 100, -1)):
    put(205, y, ';'); FIX[(205, y)] = 0.5 + 0.25 * (i % 3 == 0)
rect(203, 137, 207, 141, ',')
rect(201, 99, 205, 102, ','); frame(200, 98, 205, 103, '#'); put(205, 101, ','); put(205, 100, ',')
for y in (102, 103):
    put(205, y, ';'); FIX[(205, y)] = 0.5
for y in range(99, 103):
    for x in range(201, 206):
        FIX[(x, y)] = 0.5
# mirante do penhasco (no alto, olhando o mar): plataforma com rampa
rect(196, 104, 200, 109, '_'); frame(195, 103, 200, 110, '|')
put(195, 108, '_'); put(194, 108, '_'); put(193, 108, '_')
scatter(153, 6, 207, 150, 'T', 0.02)
forest(153, 6, 207, 150, thr=0.6, seed=3)

# ---------------------------------------------------------------- Área 4: Mercado central (x 74–145, y 53–105)
rect(88, 60, 134, 98, '-')                        # praça do mercado
rect(108, 77, 112, 81, '~')                       # chafariz
line([(134, 73), (145, 73)], 4, '-')
for y in (66, 71, 87, 92):                        # fileiras de barracas (corredores)
    for x in range(92, 132, 7):
        if (x // 7 + y) % 4 != 0:
            rect(x, y, x + 3, y, 'X')
shops = {'padaria': (92, 53, 10, 7, ('s', 4)), 'peixaria': (112, 99, 10, 7, ('n', 4)),
         'quitanda': (76, 76, 9, 9, ('l', 3)), 'queijaria': (135, 84, 9, 8, ('o', 3))}
for (x, y, w, h, door) in shops.values():
    house(x, y, w, h, door)
# fundos do mercado (pátio murado, portão abre com os lampiões)
rect(74, 53, 88, 70, '=')
frame(74, 53, 89, 70, 'P')
gate('fundos', 89, 60, 89, 63)
for (x, y) in [(77, 56), (78, 56), (82, 59), (83, 59), (77, 64), (85, 66)]:
    put(x, y, 'X')
# rua oeste até o portão dos armazéns (marcas das carroças)
line([(87, 72), (80, 72), (80, 90), (86, 94), (78, 100), (74, 94)], 3, '=')
gate('portao_armazens', 66, 92, 74, 95)
line([(88, 100), (110, 104), (110, 106)], 2, '=')
# casas e becos ao redor da praça
house(122, 99, 9, 6, ('n', 3))
house(132, 97, 10, 8, ('n', 3))
house(100, 99, 9, 6, ('n', 3))
house(104, 53, 9, 6, ('s', 3))
house(116, 53, 12, 6, ('s', 4))
for (x, y) in [(90, 61), (91, 61), (133, 61), (133, 62), (89, 96), (132, 96)]:
    put(x, y, 'X')
blob(140, 62, 3, 'T', on='.')
blob(94, 104, 2, 'T', on='.')
scatter(74, 53, 145, 105, 'T', 0.015)

# ---------------------------------------------------------------- Área 5: Armazéns e celeiros (x 6–67, y 6–111)
line([(66, 94), (52, 94), (40, 100), (24, 100), (18, 90)], 3, '=')
line([(40, 100), (40, 58)], 3, '=')
line([(18, 90), (18, 62), (40, 58), (58, 62), (58, 94)], 3, '=')
line([(29, 104), (29, 111)], 3, '=')
wh = [(8, 66, 14, 11, ('l', 4)), (44, 66, 13, 11, ('o', 4)), (8, 79, 14, 10, ('l', 4)), (44, 79, 13, 10, ('o', 4))]
for (x, y, w, h, door) in wh:
    house(x, y, w, h, door, wall='P')
for (x, y) in [(10, 68), (11, 68), (12, 72), (46, 70), (47, 70), (52, 68), (11, 82), (16, 84), (48, 83), (52, 86)]:
    put(x, y, 'X')
house(24, 102, 9, 7, ('n', 3), wall='P')          # depósito com trabalhadores presos
house(52, 99, 9, 7, ('n', 3), wall='P')
# corredor das carroças: 3 portões em série, depois o pátio dos celeiros
rect(26, 22, 34, 57, '#')
rect(28, 24, 32, 57, '=')
# muro de pedra separando os armazéns do pátio dos celeiros: só se passa pelo corredor das carroças
rect(4, 56, 25, 57, 'P')
rect(35, 56, 69, 57, 'P')
gate('corredor_a', 28, 50, 32, 50)
gate('corredor_b', 28, 42, 32, 42)
gate('corredor_c', 28, 34, 32, 34)
rect(8, 8, 67, 21, '.')                           # pátio dos celeiros
rect(28, 21, 32, 23, '=')
house(10, 9, 12, 9, ('s', 5))                     # cozinha (última página da cozinheira)
for x0 in (40, 52):
    house(x0, 9, 9, 8, ('s', 3), wall='P')        # silos
line([(30, 21), (30, 15), (66, 15)], 3, '=')
gate('portao_celeiro', 66, 13, 74, 17)
# pátio das carroças (oeste do corredor) e pilhas de madeira (leste)
frame(8, 26, 22, 44, '|')
for (x, y) in [(8, 34), (8, 35), (15, 44), (16, 44), (22, 30), (22, 31)]:
    put(x, y, '.')
for (x, y) in [(10, 28), (11, 28), (10, 29), (14, 32), (15, 32), (18, 37), (19, 37), (11, 40), (12, 40), (20, 41)]:
    put(x, y, 'X')
house(38, 26, 12, 9, ('o', 4), wall='P')            # posto da guarda
house(54, 30, 10, 9, ('s', 4), wall='P')            # depósito de ferramentas
for x0 in range(38, 64, 6):
    rect(x0, 44, x0 + 3, 45, 'X')                   # pilhas de lenha
house(8, 47, 10, 9, ('l', 4), wall='W')             # casa do capataz
blob(24, 62, 2.5, 'T', on='.')
blob(58, 76, 2, 'T', on='.')
scatter(6, 6, 67, 111, 'T', 0.015)
forest(6, 6, 67, 111, thr=0.66, seed=5)
line([(38, 104), (38, 110), (31, 110)], 3, '=')     # trilha até a alavanca do atalho do porto

# ---------------------------------------------------------------- Área 6: Grande Celeiro (x 76–145, y 6–46)
rect(75, 6, 145, 46, '.')
line([(74, 15), (84, 15)], 4, '=')
house(84, 8, 48, 30, ('o', 7), wall='P', floor='_', door_w=4)
for (x, y) in [(92, 13), (93, 13), (92, 14), (104, 11), (105, 11), (120, 13), (121, 13), (121, 14), (127, 11),
               (96, 30), (97, 30), (96, 31), (112, 33), (113, 33), (124, 27), (125, 27), (125, 28), (128, 33)]:
    put(x, y, 'X')                                # sacos, mesas e prateleiras (cobertura)
for (x0, y0, x1, y1) in [(134, 10, 143, 22), (134, 26, 143, 40), (88, 40, 110, 45)]:
    rect(x0, y0, x1, y1, ':')
    frame(x0, y0, x1, y1, '|')
    put(x0, y0 + 3, ':'); put(x0, y0 + 4, ':')
put(99, 40, ':'); put(100, 40, ':'); rect(99, 38, 100, 39, '='); line([(85, 46), (111, 46)], 1, 'T', only=set('.'))
scatter(75, 36, 145, 46, 'T', 0.05)
forest(75, 0, 145, 46, thr=0.7, seed=6)

# portas livres: nada de árvore bloqueando a frente das casas
for (dx0, dy0, side) in DOORS:
    ox, oy = {'n': (0, -1), 's': (0, 1), 'o': (-1, 0), 'l': (1, 0)}[side]
    for k in (1, 2):
        cx, cy = dx0 + ox * k, dy0 + oy * k
        if inside(cx, cy) and g[cy][cx] == 'T':
            g[cy][cx] = '.'
    # e um quadrado em volta da saída (cerca do lado + árvore na frente fechava o caminho)
    for ey in range(-2, 3):
        for ex in range(-2, 3):
            cx, cy = dx0 + ox * 2 + ex, dy0 + oy * 2 + ey
            if inside(cx, cy) and g[cy][cx] == 'T':
                g[cy][cx] = '.'

# ---------------------------------------------------------------- objetos, etapas e textos
OBJ = []
ERROS = []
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
 1: ('Panfleto do Grande Festival', 'Mural do porto',
     'GRANDE FESTIVAL DO BANQUETE\nA colheita deste ano foi generosa, e chegou a hora de celebrar!\nTragam suas melhores receitas para a praça do mercado. Haverá música, brincadeiras e a tradicional competição do maior apetite.\nMoradores e visitantes são bem-vindos.\nLembrem-se: enquanto houver comida para dividir, ninguém fica de fora.\n— Organização do Festival'),
 2: ('Diário de um pescador', 'Barco abandonado',
     'Hoje chegou à ilha um visitante diferente.\nEra um homem grande, de óculos escuros, que dizia estar procurando um lugar para descansar. Falou pouco, mas não tirava os olhos das caixas de peixe.\nConvidei o sujeito para comer conosco. Ele aceitou, sentou à mesa e acabou com uma panela inteira antes de eu conseguir servir meu segundo prato.\nA vila inteira riu. Achamos que ele seria o favorito na competição do festival.\nSó que, quando ofereci mais, ele olhou para a cozinha e perguntou onde guardávamos todo o resto.'),
 3: ('Bilhete do mercado', 'Entrada do mercado central',
     'Ao responsável pelo armazém:\nEstão faltando três sacos de farinha e duas caixas de maçãs. A fechadura não foi quebrada.\nPerguntei aos ajudantes se tinham separado os alimentos para o festival, mas ninguém sabe de nada.\nPor favor, confira o estoque antes de fecharmos hoje.\n— Marta, do moinho\nEscrito embaixo, com outra letra: "Não foram três sacos. Hoje de manhã já eram sete."'),
 4: ('Conversa anotada por uma criança', 'Casa perto dos campos',
     'Hoje ouvi minha mãe conversando com o homem dos óculos.\nMamãe: "Os mantimentos são para todas as famílias."\nHomem: "E, mesmo dividindo, ainda sobra comida?"\nMamãe: "Quando sobra, guardamos para quem precisar depois."\nHomem: "Então vocês estão desperdiçando a melhor parte."\nNão entendi o que ele quis dizer. Mais tarde, perguntei à mamãe se ele ainda viria ao festival. Ela disse para eu não conversar mais com ele sozinho.'),
 5: ('Ordem do armazém', 'Fundos do mercado',
     'AVISO AOS TRABALHADORES\nPor decisão do novo responsável pelos estoques, toda comida encontrada nas vilas deve ser levada ao Grande Celeiro.\nOs moradores receberão sua parte quando o responsável determinar. Qualquer pessoa escondendo mantimentos será considerada inimiga do banquete.\n— Mestre da Despensa'),
 6: ('Última página da cozinheira', 'Antes da arena do primeiro guardião',
     'Tentamos conversar com eles.\nDissemos que não era preciso guardar tudo no celeiro. Havia comida suficiente, desde que as colheitas fossem cuidadas e todos recebessem sua parte.\nO homem dos óculos apenas sorriu. Ele disse que a ilha precisava de um novo dono e que o banquete, dali em diante, seria para ele.\nQuando os guardas chegaram, fechamos as portas da cozinha e ajudamos algumas famílias a escapar pela estrada da floresta.\nEspero que tenham conseguido atravessar. Não posso esperar mais. Estão arrombando a porta.'),
}
## Registros são segredos: não entram nos objetivos (quem explorar acha; depois viram conquista).
def registro(n, x, y):
    t, local, texto = REG[n]
    return obj('registro', 'registro_%d' % n, x, y, t, local=local, numero=n, texto=texto)

# ---- Porto
registro(1, 45, 147)
registro(2, 14, 165)
obj('fogueira', 'fogo_cais', 40, 152, 'Fogueira do cais')
obj('investigar', 'capitania', 51, 129, 'Mesa da capitania', grupo='capitania',
    texto='Livro de registros da capitania, última anotação: "Por ordem do novo responsável, a ponte levadiça fica erguida. As três manivelas foram escondidas: uma no alto da colina, uma no armazém do peixe e uma no pátio das redes."')
obj('coletar', 'manivela_colina', 9, 121, 'Manivela de ferro', grupo='manivela', texto='No alto da colina, presa entre as pedras. O vento sopra forte, e dá pra ver a ilha inteira daqui... e um farol de pé lá longe, no nordeste.')
obj('deco_texto', 'placa_penhasco', 7, 148, 'Placa gasta', texto='"Trilha da colina — só para quem tem pé firme. Vá devagar, colado na pedra."')
obj('comida', 'comida_borda_oeste', 6, 136, 'Comida')
obj('coletar', 'manivela_peixe', 26, 135, 'Manivela de ferro', grupo='manivela', texto='Escondida entre caixas de peixe podre. Que cheiro!')
obj('coletar', 'manivela_redes', 68, 137, 'Manivela de ferro', grupo='manivela', texto='Enrolada numa rede de pesca velha.')
obj('usar', 'mecanismo_ponte', 70, 142, 'Mecanismo da ponte', texto='Você encaixa as três manivelas e gira. A ponte levadiça desce rangendo.')
obj('fogueira', 'fogo_ponte', 66, 144, 'Fogueira da ponte')
for (fx, fy) in [(66, 146), (65, 146), (67, 146), (66, 147)]:   # espaço pros heróis 3 e 4 renascerem
    if g[fy][fx] == 'T':
        g[fy][fx] = '.'
obj('deco_texto', 'placa_colina', 19, 144, 'Placa', texto='MIRANTE DA COLINA ↑  —  Trilha íngreme, cuidado com as pedras.')

# ---- Vila
casas = [(83, 121, 'Casa dos Moraes', 'A mesa ainda está posta, mas os pratos estão vazios e lambidos. Alguém comeu tudo com pressa.'),
         (96, 121, 'Casa do remendeiro', 'Redes rasgadas e um bilhete: "Vão levar tudo para o celeiro. Escondam o que puderem."'),
         (107, 121, 'Casa da família do poço', 'A despensa foi arrombada por dentro. Há marcas de dentes na porta do armário.'),
         (128, 121, 'Casa do velho Tobias', 'Um desenho de criança mostra um homem enorme de óculos escuros carregando sacos.'),
         (83, 150, 'Casa da costureira', 'Toalhas do festival dobradas com cuidado. Ninguém chegou a usá-las.'),
         (108, 150, 'Casa do padeiro', 'O forno está frio há dias. Levaram até a farinha... dizem que os sacos foram parar na adega.'),
         (132, 150, 'Casa da pescadora', 'Varas de pesca quebradas ao meio. Os barcos foram afundados de propósito.')]
for i, (x, y, nome, texto) in enumerate(casas):
    obj('investigar', 'casa_%d' % (i + 1), x, y, nome, grupo='casas', texto=texto)
obj('morador', 'morador_lia', 141, 153, 'Seu Joca, o pescador', grupo='moradores_vila',
    texto='"Psiu! Ainda tem gente deles por aí? Eles levaram até as iscas. Se quiser ajudar, a comida que sumiu foi parar na adega, perto da praça. Mas ela está trancada."')
obj('morador', 'morador_poco', 113, 136, 'Dona Cida', grupo='moradores_vila',
    texto='"Me escondi atrás do poço quando a carroça passou. Os sacos iam rasgando e soltando farinha pelo caminho."')
obj('morador', 'morador_beco', 129, 135, 'Pedrinho', grupo='moradores_vila',
    texto='"Eu vi! O guarda guardou a chave da porteira na adega e trancou com o segredo dos sinos. Os sinos tocam de baixo pra cima: primeiro o da praia, depois o da praça, e por último o do terraço alto."')
rastro_vila = [(108, 151), (108, 145), (115, 141), (122, 138), (122, 130), (128, 126), (134, 128), (136, 130)]
for i, (x, y) in enumerate(rastro_vila):
    last = i == len(rastro_vila) - 1
    obj('rastro', 'rastro_vila_%d' % (i + 1), x, y, 'Porta da adega' if last else 'Migalhas e farinha',
        grupo='rastro_vila', ordem=i + 1,
        texto='As migalhas entram por baixo da porta da adega... trancada. Tem três sinos pintados na madeira.' if last else 'As migalhas continuam...')
# sinos dos terraços (a vila desce em degraus até a praia): tocar de baixo pra cima abre a adega
obj('sino', 'sino_praia', 112, 158, 'Sino da praia', grupo='sinos', simbolo='praia')
obj('sino', 'sino_praca', 119, 129, 'Sino da praça', grupo='sinos', simbolo='praca')
obj('sino', 'sino_terraco', 116, 118, 'Sino do terraço alto', grupo='sinos', simbolo='terraco')
obj('coletar', 'chave_adega', 142, 131, 'Chave da porteira', grupo='chave', texto='Atrás dos barris da adega: sacos rasgados e a chave da porteira leste!')
obj('bau', 'bau_mirante_vila', 118, 107, 'Baú')
obj('deco_texto', 'mirante_vila', 117, 108, 'Mirante da vila', texto='Daqui de cima dá pra ver os telhados descendo até a praia, o porto e, lá longe, o farol: o único de pé na ilha inteira.')
obj('usar', 'fechadura_porteira', 146, 131, 'Fechadura da porteira', texto='A chave gira. A porteira dos campos se abre.')
obj('fogueira', 'fogo_praca', 106, 137, 'Fogueira da praça')

# ---- Campos
registro(4, 160, 138)
obj('fogueira', 'fogo_campos', 158, 128, 'Fogueira dos campos')
# espantalhos de guarda nas 3 colinas: precisam olhar pro moinho pra soltar a trava do eixo
def dir_para(x, y, tx, ty):
    dx, dy = tx - x, ty - y
    return (1 if dx > 0 else 3) if abs(dx) > abs(dy) else (2 if dy > 0 else 0)  # 0 norte, 1 leste, 2 sul, 3 oeste
for k, (hx, hy, _r, _a) in enumerate(HILLS):
    alvo = dir_para(hx, hy, 183, 21)
    obj('espantalho', 'espantalho_%d' % (k + 1), hx, hy, 'Espantalho da colina', grupo='espantalhos', alvo=alvo, inicio=(alvo + 1 + k) % 4)
obj('bau', 'bau_gruta', 203, 100, 'Baú')
obj('comida', 'comida_gruta', 202, 101, 'Comida')
obj('deco_texto', 'gruta', 204, 100, 'Gruta do contrabandista', texto='Um esconderijo na pedra, só alcançável pela borda do penhasco. Alguém guardava comida aqui longe dos guardas.')
obj('deco_texto', 'placa_borda_leste', 205, 136, 'Aviso', texto='"Borda do penhasco: passe colado na pedra e devagar."')
obj('comida', 'comida_mirante_penhasco', 198, 106, 'Comida')
obj('deco_texto', 'mirante_penhasco', 197, 107, 'Mirante do penhasco', texto='Lá embaixo, uma borda estreita corre junto do mar até uma gruta...')
obj('coletar', 'peca_espantalho', 162, 107, 'Engrenagem do moinho', grupo='pecas', texto='Pendurada no espantalho, no meio do labirinto de cercas.')
obj('coletar', 'peca_galpao', 196, 124, 'Eixo do moinho', grupo='pecas', texto='Largado no fundo do galpão, atrás do feno.')
obj('coletar', 'peca_pomar', 160, 84, 'Pá do moinho', grupo='pecas', texto='Enterrada até a metade na plantação seca.')
obj('coletar', 'peca_lago', 164, 32, 'Correia do moinho', grupo='pecas', texto='Enroscada nas tábuas do píer do lago.')
obj('morador', 'agricultor_feno', 185, 82, 'Dona Rosa, agricultora', grupo='agricultores',
    texto='"Fiquei aqui no feno três dias. O moinho parou quando levaram as peças. Sem ele girando, a porteira do mercado não abre — ela é puxada pela roda do moinho."')
obj('morador', 'agricultor_ponte', 192, 96, 'Seu Bento', grupo='agricultores',
    texto='"A comporta do lago tá fechada. Mesmo consertado, o moinho só gira se a água correr pelo canal."')
obj('morador', 'agricultor_curral', 176, 143, 'Tião, o vaqueiro', grupo='agricultores',
    texto='"Ah, e os três espantalhos de guarda nas colinas precisam olhar pro moinho, senão a trava do eixo não solta. Os guardas viraram todos de costas!" ... "As vacas sumiram, o leite sumiu, até o feno eles contaram. As peças do moinho? Uma ficou no espantalho, outra no galpão, outra na plantação seca e a última lá no lago."')
obj('usar', 'moinho', 183, 23, 'Moinho', texto='Você encaixa engrenagem, eixo, pás e correia. O moinho está pronto... falta a água.')
obj('usar', 'comporta', 170, 25, 'Comporta do lago', texto='A comporta sobe e a água corre pelo canal. As pás do moinho começam a girar! Lá embaixo, a porteira do mercado range e se abre.')
obj('fogueira', 'fogo_moinho', 180, 28, 'Fogueira do moinho')

# ---- Mercado
registro(3, 140, 75)
obj('fogueira', 'fogo_mercado', 136, 76, 'Fogueira do mercado')
obj('morador', 'feirante_padaria', 95, 56, 'Dona Neide, a padeira', grupo='feirantes',
    texto='"Não sobrou nem farelo. Quem quiser abrir os fundos do mercado precisa do caderno da Joana — ela anotava tudo, deixou numa barraca perto do chafariz."')
obj('morador', 'feirante_peixaria', 118, 102, 'Seu Valdo, o peixeiro', grupo='feirantes',
    texto='"Os lampiões das lojas destrancam o portão dos fundos. Mas se acender fora de ordem, apaga tudo e tem que começar de novo!"')
obj('morador', 'feirante_queijaria', 140, 87, 'Lurdes, a queijeira', grupo='feirantes',
    texto='"Eles levaram as rodas de queijo em carroças, pela rua oeste. As marcas das rodas ainda estão lá no chão."')
obj('investigar', 'caderno_feirante', 104, 74, 'Caderno da feirante', grupo='caderno',
    texto='"Para abrir o portão dos fundos, acenda os lampiões na ordem da feira: primeiro o PÃO de manhã cedo, depois o PEIXE fresco, a FRUTA ao meio-dia e, no fim da feira, o QUEIJO."')
lampioes = [('lampiao_pao', 97, 61, 'Lampião da padaria', 'pão'), ('lampiao_peixe', 117, 97, 'Lampião da peixaria', 'peixe'),
            ('lampiao_fruta', 86, 80, 'Lampião da quitanda', 'fruta'), ('lampiao_queijo', 133, 88, 'Lampião da queijaria', 'queijo')]
for (oid, x, y, nome, simb) in lampioes:
    obj('lampiao', oid, x, y, nome, grupo='lampioes', simbolo=simb)
registro(5, 80, 57)
rastro_merc = [(84, 68), (80, 75), (80, 84), (83, 92), (79, 99), (76, 95)]
for i, (x, y) in enumerate(rastro_merc):
    obj('rastro', 'carroca_%d' % (i + 1), x, y, 'Marcas de carroça', grupo='rastro_mercado', ordem=i + 1,
        texto='Sulcos fundos de rodas carregadas...' if i < len(rastro_merc) - 1 else 'As marcas terminam num portão enorme, trancado por uma alavanca.')
obj('usar', 'alavanca_armazens', 75, 92, 'Alavanca do portão', texto='Você puxa a alavanca com força. O portão dos armazéns se abre.')
obj('alavanca_atalho', 'alavanca_beco', 106, 101, 'Alavanca do beco', portao='beco', texto='Atalho aberto: o portão do beco agora liga o mercado à vila.')
obj('fogueira', 'fogo_armazens_entrada', 64, 96, 'Fogueira dos armazéns')

# ---- Armazéns
obj('morador', 'preso_1', 28, 104, 'Trabalhador preso', grupo='presos',
    texto='"Obrigado! Eles prenderam a gente por esconder pão. O corredor das carroças tem três portões, e o portão do celeiro é o quarto — todos ligados às alavancas dos armazéns."')
obj('morador', 'preso_2', 56, 101, 'Trabalhadora presa', grupo='presos',
    texto='"Cada alavanca mexe em mais de um portão: abre o que está fechado e fecha o que está aberto. Olhe as luzes do painel antes de puxar."')
obj('morador', 'preso_3', 54, 82, 'Capataz arrependido', grupo='presos',
    texto='"Eu trabalhava pra eles... até me trancarem também. A solução das alavancas? Só sei que nenhuma precisa ser puxada duas vezes, e uma delas não serve pra nada."')
obj('alavanca_atalho', 'alavanca_porto', 29, 109, 'Alavanca do atalho', portao='atalho_porto', texto='Atalho aberto: dá pra voltar direto ao porto.')
GATE_SET = ['corredor_a', 'corredor_b', 'corredor_c', 'portao_celeiro']
LEVERS = {'alavanca_1': ['corredor_a', 'corredor_b'], 'alavanca_2': ['corredor_b', 'corredor_c'],
          'alavanca_3': ['corredor_a', 'corredor_c', 'portao_celeiro'], 'alavanca_4': ['corredor_b', 'portao_celeiro']}
# confere que existe solução e que precisa de 3 alavancas (cada uma no máximo uma vez)
sols = []
for n in range(1, 5):
    for combo in itertools.combinations(LEVERS, n):
        st = {k: False for k in GATE_SET}
        for lv in combo:
            for gt in LEVERS[lv]:
                st[gt] = not st[gt]
        if all(st.values()):
            sols.append(combo)
assert len(sols) == 1 and len(sols[0]) == 3, sols  # uma solução só, com 3 alavancas
lever_pos = {'alavanca_1': (19, 71), 'alavanca_2': (46, 71), 'alavanca_3': (19, 84), 'alavanca_4': (46, 84)}
lever_names = {'alavanca_1': 'Alavanca do armazém de grãos', 'alavanca_2': 'Alavanca do armazém de frutas',
               'alavanca_3': 'Alavanca do armazém de farinha', 'alavanca_4': 'Alavanca do armazém de peixes'}
for lv, (x, y) in lever_pos.items():
    obj('alavanca', lv, x, y, lever_names[lv], grupo='alavancas', alterna=LEVERS[lv])
registro(6, 16, 14)
obj('fogueira', 'fogo_patio', 34, 18, 'Fogueira do pátio')

# ---- Grande Celeiro
obj('fogueira', 'fogo_celeiro', 78, 15, 'Fogueira do celeiro')

# comida e baús escondidos (exploração)
for (x, y) in [(33, 142), (9, 127), (66, 130), (96, 156), (144, 152), (198, 124), (165, 31), (160, 64),
               (77, 67), (140, 90), (10, 86), (54, 104), (63, 11), (199, 141), (176, 141), (128, 134)]:
    obj('bau', 'bau_%d_%d' % (x, y), x, y, 'Baú')
for (x, y) in [(44, 140), (88, 142), (118, 141), (170, 128), (175, 70), (186, 30), (120, 85), (100, 95),
               (40, 92), (20, 60), (36, 19), (80, 20), (43, 30), (58, 34), (14, 53), (178, 140)]:
    obj('comida', 'comida_%d_%d' % (x, y), x, y, 'Comida')

# ---------------------------------------------------------------- baús espalhados (alguns são lugar do Mímico, que chega depois)
# ---- Farol de pé: a única construção que o Clone não tocou (o mistério da ilha)
def _farol_spot():
    best = None
    for cy in range(6, 40):
        for cx in range(160, W - 6):
            ok = all(0 <= cy + dy < H and g[cy + dy][cx + dx] in '.T' for dy in range(-4, 5) for dx in range(-4, 5))
            if ok and all(abs(o['cel'][0] - cx) > 6 or abs(o['cel'][1] - cy) > 6 for o in OBJ):
                d = math.hypot(cx - 204, cy - 8)
                if best is None or d < best[0]:
                    best = (d, cx, cy)
    return best[1], best[2]
FX, FY = _farol_spot()
FAROL[:] = [FX - 2, FY - 2, FX + 2, FY + 2]
rect(FX - 2, FY - 2, FX + 2, FY + 2, '#')
for dy in range(-4, 5):
    for dx in range(-4, 5):
        if g[FY + dy][FX + dx] == 'T':
            g[FY + dy][FX + dx] = '.'
obj('deco_texto', 'farol_porta', FX, FY + 3, 'Porta do farol',
    texto='A porta de ferro está trancada por dentro. Não há um arranhão, nem uma mordida, nem uma gota de gosma: é a única construção da ilha que o Clone não tocou. Lá em cima, a lanterna está apagada... e ao lado da porta tem uma alavanca enferrujada.')
# Puzzle do farol (opcional, easter egg): puxar a alavanca acende a lanterna... e algo gigante sobe do mar.
obj('farol', 'farol_lanterna', FX + 2, FY + 3, 'Alavanca da lanterna',
    texto='A lanterna do farol pisca, pega e começa a girar. O facho varre o mar... e ilumina alguma coisa enorme subindo das ondas.')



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

BAUS_NOVOS = [
    # (x, y, mímico?) — mímico: baú sozinho em lugar escondido ou "bom demais pra ser verdade"
    (24, 150, False), (56, 160, True), (14, 140, False), (98, 165, False), (140, 160, True), (128, 118, False),
    (90, 124, True), (160, 160, False), (200, 150, True), (190, 40, False), (170, 10, True), (205, 20, False),
    (120, 60, False), (78, 100, True), (100, 72, False), (10, 30, True), (30, 100, False), (62, 12, False),
    (90, 10, True), (140, 30, False), (40, 120, True), (196, 80, False),
]
for (bx, by, mim) in BAUS_NOVOS:
    c = free_near(bx, by)
    if c is None:
        ERROS.append('sem lugar pro baú perto de %s' % ((bx, by),))
        continue
    extra = {'mimico': True} if mim else {}
    obj('bau', 'bau_extra_%d_%d' % c, c[0], c[1], 'Baú', **extra)

# ---------------------------------------------------------------- bosquinhos nos gramados vazios (só enfeite: não fecham caminho)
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
N_BOSQUE = fill_trees(41, 0.3)

AREAS = [
    {'nome': 'Porto abandonado', 'rect': [4, 116, 71, 175]},
    {'nome': 'Vila dos pescadores', 'rect': [77, 111, 148, 175], 'extra': [[114, 106, 121, 112], [82, 106, 91, 110]]},  # + mirante e prado da vila
    {'nome': 'Campos da colheita', 'rect': [151, 0, 213, 175]},
    {'nome': 'Mercado central', 'rect': [73, 52, 147, 110]},
    {'nome': 'Armazéns e celeiros', 'rect': [0, 0, 69, 115]},
    {'nome': 'Grande Celeiro', 'rect': [73, 0, 147, 48]},
]


# ---------------------------------------------------------------- casas: nome na placa, cor, baús e livros lá dentro
def _area_of(x, y):
    for i, a in enumerate(AREAS):
        for r in [a['rect']] + a.get('extra', []):
            if r[0] <= x <= r[2] and r[1] <= y <= r[3]:
                return i
    return -1

def _inside(hz, x, y):
    x0, y0, w, h = hz[:4]
    return x0 < x < x0 + w - 1 and y0 < y < y0 + h - 1

SOBRENOMES = ['Pereira', 'Costa', 'Ramos', 'Teixeira', 'Barros', 'Nogueira', 'Pacheco', 'Vieira', 'Rocha', 'Lima',
              'Andrade', 'Farias', 'Queiroz', 'Siqueira', 'Coelho', 'Duarte', 'Freitas', 'Macedo', 'Peixoto', 'Brandão', 'Cardoso']
CASAS = []   # para o motor: retângulo, nome e cor de cada casa
_sob = 0
_arm = 0
for hi, hz in enumerate(HOUSES):
    x0, y0, w, h, side, pos, dw, wall = hz
    nome = None
    for o in OBJ:
        if o['tipo'] == 'investigar' and _inside(hz, *o['cel']) and o['nome'].lower().startswith(('casa', 'mesa da capitania')):
            nome = o['nome'] if o['nome'].lower().startswith('casa') else 'Capitania do porto'
    area = _area_of(x0 + w // 2, y0 + h // 2)
    if nome is None:
        if w * h >= 600: nome = 'Grande Celeiro'
        elif (x0, y0) == (22, 131): nome = 'Armazém do peixe'
        elif (x0, y0) == (179, 16): nome = 'Moinho'
        elif (x0, y0) == (188, 120): nome = 'Galpão do feno'
        elif (x0, y0) == (24, 102): nome = 'Depósito dos trabalhadores'
        elif (x0, y0) == (38, 26): nome = 'Posto da guarda'
        elif (x0, y0) == (54, 30): nome = 'Depósito de ferramentas'
        elif (x0, y0) == (8, 47): nome = 'Casa do capataz'
        elif (x0, y0) == (10, 9): nome = 'Cozinha dos armazéns'
        elif (x0, y0) == (138, 127): nome = 'Adega da vila'
        elif (x0, y0) == (196, 138): nome = 'Casinha do caseiro'
        elif wall == 'P' and area == 4 and h == 8 and w == 9: nome = 'Silo de grãos'
        elif area == 4: _arm += 1; nome = 'Armazém %d' % _arm
        elif area == 3: nome = 'Loja da família %s' % SOBRENOMES[_sob % len(SOBRENOMES)]; _sob += 1
        else: nome = 'Casa dos %s' % SOBRENOMES[_sob % len(SOBRENOMES)]; _sob += 1
    CASAS.append({'rect': [x0, y0, x0 + w - 1, y0 + h - 1], 'nome': nome, 'cor': (hi * 5) % 8, 'pedra': wall == 'P'})
    # placa do lado da porta, do lado de fora
    ox, oy = {'n': (0, -1), 's': (0, 1), 'o': (-1, 0), 'l': (1, 0)}[side]
    dx0 = x0 + pos if side in 'ns' else (x0 if side == 'o' else x0 + w - 1)
    dy0 = y0 + pos if side in 'ol' else (y0 if side == 'n' else y0 + h - 1)
    ax, ay = (1, 0) if side in 'ns' else (0, 1)
    taken = {tuple(o['cel']) for o in OBJ}
    for c in [(dx0 + ox - ax, dy0 + oy - ay), (dx0 + ox + ax * dw, dy0 + oy + ay * dw), (dx0 + ox * 2 - ax, dy0 + oy * 2 - ay)]:
        if inside(*c) and g[c[1]][c[0]] in '._,=-:' and c not in taken:
            obj('deco_texto', 'placa_casa_%d' % hi, c[0], c[1], nome, placa=True,
                texto='Placa na porta: "%s".' % nome)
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
_fica, _areas_usadas = [], set()
for b in _cand:
    a_ = _area_of(b['cel'][0], b['cel'][1])
    if a_ in _areas_usadas or len(_fica) >= 7:
        continue
    _areas_usadas.add(a_)
    _fica.append(b)
_ids_fica = {b['id'] for b in _fica}
OBJ[:] = [o for o in OBJ if o['tipo'] != 'bau' or o['id'] in _ids_fica]
for b in _fica[:2]:
    b['mimico'] = True

OBJ[:] = [o for o in OBJ if o.get('grupo') != 'rastro_vila']  # sem a etapa das migalhas

ETAPAS = [
    # Porto
    {'id': 'p3', 'area': 0, 'tipo': 'investigar', 'grupo': 'capitania', 'n': 1, 'texto': 'A ponte levadiça está erguida. Procure pistas na capitania'},
    {'id': 'p4', 'area': 0, 'tipo': 'coletar', 'grupo': 'manivela', 'n': 3, 'texto': 'Encontre as 3 manivelas (colina, armazém do peixe e pátio das redes)'},
    {'id': 'p5', 'area': 0, 'tipo': 'usar', 'alvo': 'mecanismo_ponte', 'abre': ['ponte'], 'texto': 'Encaixe as manivelas no mecanismo da ponte'},
    # Vila
    {'id': 'v1', 'area': 1, 'tipo': 'investigar', 'grupo': 'casas', 'n': 7, 'texto': 'Investigue as 7 casas da vila'},
    {'id': 'v2', 'area': 1, 'tipo': 'moradores', 'grupo': 'moradores_vila', 'n': 3, 'texto': 'Encontre os 3 moradores escondidos'},
    {'id': 'v3b', 'area': 1, 'tipo': 'sequencia', 'grupo': 'sinos', 'ordem': ['sino_praia', 'sino_praca', 'sino_terraco'], 'abre': ['adega'],
     'texto': 'Toque os 3 sinos dos terraços na ordem certa para abrir a adega'},
    {'id': 'v3c', 'area': 1, 'tipo': 'coletar', 'grupo': 'chave', 'n': 1, 'texto': 'Pegue a chave escondida na adega'},
    {'id': 'v4', 'area': 1, 'tipo': 'usar', 'alvo': 'fechadura_porteira', 'abre': ['porteira_vila'], 'texto': 'Abra a porteira leste com a chave'},
    # Campos
    {'id': 'c2', 'area': 2, 'tipo': 'moradores', 'grupo': 'agricultores', 'n': 3, 'texto': 'Encontre os 3 agricultores escondidos'},
    {'id': 'c3', 'area': 2, 'tipo': 'coletar', 'grupo': 'pecas', 'n': 4, 'texto': 'Recupere as 4 peças do moinho espalhadas pelos campos'},
    {'id': 'c3b', 'area': 2, 'tipo': 'girar', 'grupo': 'espantalhos', 'texto': 'Vire os 3 espantalhos das colinas para o moinho'},
    {'id': 'c4', 'area': 2, 'tipo': 'usar', 'alvo': 'moinho', 'texto': 'Conserte o moinho no alto do morro'},
    {'id': 'c5', 'area': 2, 'tipo': 'usar', 'alvo': 'comporta', 'abre': ['porteira_mercado'], 'texto': 'Abra a comporta do lago para ligar o moinho'},
    # Mercado
    {'id': 'm1b', 'area': 3, 'tipo': 'moradores', 'grupo': 'feirantes', 'n': 3, 'texto': 'Encontre os 3 feirantes escondidos nas lojas'},
    {'id': 'm2', 'area': 3, 'tipo': 'investigar', 'grupo': 'caderno', 'n': 1, 'texto': 'Procure o caderno da feirante entre as barracas'},
    {'id': 'm3', 'area': 3, 'tipo': 'sequencia', 'grupo': 'lampioes', 'ordem': ['lampiao_pao', 'lampiao_peixe', 'lampiao_fruta', 'lampiao_queijo'],
     'abre': ['fundos'], 'texto': 'Acenda os 4 lampiões do mercado na ordem certa'},
    {'id': 'm5', 'area': 3, 'tipo': 'rastro', 'grupo': 'rastro_mercado', 'texto': 'Siga as marcas das carroças'},
    {'id': 'm6', 'area': 3, 'tipo': 'usar', 'alvo': 'alavanca_armazens', 'abre': ['portao_armazens'], 'texto': 'Puxe a alavanca do portão dos armazéns'},
    # Armazéns
    {'id': 'a1', 'area': 4, 'tipo': 'moradores', 'grupo': 'presos', 'n': 3, 'texto': 'Liberte os 3 trabalhadores presos'},
    {'id': 'a2', 'area': 4, 'tipo': 'alavancas', 'grupo': 'alavancas', 'portoes': GATE_SET, 'texto': 'Abra os 4 portões usando as alavancas dos armazéns'},
    {'id': 'a4', 'area': 5, 'tipo': 'chegar', 'rect': [86, 10, 130, 36], 'texto': 'Entre no Grande Celeiro'},
    {'id': 'a5', 'area': 5, 'tipo': 'chefe', 'cel': [114, 23], 'texto': 'Derrote o Mestre da Despensa'},
]

# ---------------------------------------------------------------- relevo (alturas em metros)
def area_target(x, y):
    """Altura desejada de cada lugar antes de suavizar as encostas."""
    # morro do farol: sobe em direção à torre
    d = math.hypot(x - 11, y - 124)
    if x <= 24 and 114 <= y <= 150:
        return max(0.0, HF - 0.3 * max(0.0, d - 4))
    if y >= 116 and x <= 71:                        # porto: quase plano, cais no nível do mar
        return 0.5 if g[y][x] not in '_S' else 0.0
    if 77 <= x <= 147 and y >= 111:                 # vila em terraços descendo até a praia
        if y >= 157: return 0.0
        if y >= 147: return 1.0
        if y >= 140: return 1.5
        if y >= 127: return 2.5
        return 3.5
    if x >= 151:                                    # campos: colinas e o morro do moinho
        base = 1.5 + 1.2 * noise(x * 0.55, y * 0.5, 0.8)
        base += 4.5 * max(0.0, 1.0 - math.hypot(x - 183, y - 21) / 24.0)
        for (hx, hy, r, a) in HILLS:
            base += a * max(0.0, 1.0 - math.hypot(x - hx, y - hy) / r)
        if math.hypot(x - 163, y - 24) < 9:         # bacia do lago
            base = min(base, 1.0)
        return max(0.5, base)
    if 73 <= x <= 147 and 50 <= y <= 110:           # mercado num platô
        return 2.0
    if 73 <= x <= 147 and y < 50:                   # Grande Celeiro no alto
        return 3.0
    if x <= 69 and y < 58:                          # pátio dos celeiros
        return 1.5
    return 1.0                                      # armazéns

FIX[(193, 108)] = 3.5; FIX[(194, 108)] = 4.0; FIX[(195, 108)] = 4.5
for yy in range(104, 110):
    for xx in range(196, 201):
        FIX[(xx, yy)] = 5.0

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

# ---------------------------------------------------------------- arena do Grande Celeiro: sacos, mesas e estantes como cobertura
for (x0, y0, x1, y1) in [(99, 19, 101, 19), (114, 28, 116, 28), (102, 25, 103, 26), (118, 17, 119, 18), (108, 16, 108, 17),
                         (88, 9, 90, 9), (95, 9, 97, 9), (110, 9, 112, 9), (88, 36, 90, 36), (102, 36, 104, 36), (118, 36, 120, 36)]:
    for yy in range(y0, y1 + 1):
        for xx in range(x0, x1 + 1):
            if g[yy][xx] == '_':
                put(xx, yy, 'X')

# ---------------------------------------------------------------- monstros (guia: quem aparece em cada área)
# [área, tipo, pontos, tamanho do bando]. O motor cria os monstros quando alguém chega perto do ponto.
MOB_PLANO = [   # bem mais monstros: bandos maiores e mais pontos por área
    (0, 'catador', 8, 2), (0, 'faminto', 8, 2),   # porto: começo mais justo pro herói no nível 1
    (1, 'faminto', 8, 3), (1, 'ladrao', 7, 2), (1, 'catador', 4, 2), (1, 'mimico', 2, 1),
    (2, 'catador', 9, 2), (2, 'faminto', 9, 4), (2, 'padeiro', 8, 2), (2, 'ladrao', 4, 2),
    (3, 'cozinheiro', 7, 2), (3, 'ladrao', 8, 2), (3, 'faminto', 5, 3), (3, 'mimico', 2, 1),
    (4, 'guardiao_despensa', 7, 1), (4, 'cozinheiro', 7, 2), (4, 'padeiro', 6, 2), (4, 'faminto', 4, 3),
]
INIMIGOS = []
_rm = random.Random(20261226)
_casa = set()
for (hx, hy, hw, hh, *_r) in HOUSES:
    for yy in range(hy, hy + hh):
        for xx in range(hx, hx + hw):
            _casa.add((xx, yy))
_obj_cel = {tuple(o['cel']) for o in OBJ}
_gate_cel = {tuple(c) for cs in GATES.values() for c in cs}
_start = [(x, y) for y in range(H) for x in range(W) if g[y][x] == 'S'][0]
def _mob_ok(x, y, a, tipo):
    # fora das plantações cercadas (':'): de lá o padeiro atirava de onde não dava pra chegar
    if not inside(x, y) or g[y][x] not in '._,=-' or _area_of(x, y) != a or (x, y) in _gate_cel:
        return False
    if (x, y) in _casa and tipo != 'mimico':
        return False
    if abs(x - _start[0]) + abs(y - _start[1]) < 30:   # nada colado no desembarque
        return False
    if any(abs(x - ox) + abs(y - oy) < 3 for (ox, oy) in _obj_cel):
        return False
    # não nasce colado no que bloqueia (cabe o bando)
    return all(g[y + dy][x + dx] not in BLOCK for dx in (-1, 0, 1) for dy in (-1, 0, 1) if inside(x + dx, y + dy))
_portas4 = [(dx, dy, sd) for (dx, dy, sd) in DOORS if _area_of(dx, dy) == 4]
for (a, tipo, n, bando) in MOB_PLANO:
    r = AREAS[a]['rect']
    feitos = 0
    tent = 0
    while feitos < n and tent < 4000:
        tent += 1
        if tipo == 'guardiao_despensa' and _portas4 and tent < 600:
            # protege os armazéns: na frente de uma porta
            px, py, sd = _rm.choice(_portas4)
            ox, oy = {'n': (0, -3), 's': (0, 3), 'o': (-3, 0), 'l': (3, 0)}[sd]
            x, y = px + ox, py + oy
        else:
            x, y = _rm.randint(r[0], r[2]), _rm.randint(r[1], r[3])
        if not _mob_ok(x, y, a, tipo):
            continue
        if any(abs(x - m['cel'][0]) + abs(y - m['cel'][1]) < 8 for m in INIMIGOS):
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

ATO1 = {
    'id': 'ilha1_ato1',
    'titulo': 'Capítulo 1 — Ilha da Fome · Ato 1: O Paraíso Devastado',
    'nome_curto': 'Ilha da Fome — Ato 1',
    'descricao': 'O porto, a vila dos pescadores, os campos, o mercado e os armazéns da Ilha da Fome, tomados pelos guardas do Clone do Devorador. Siga para o Grande Celeiro.',
    'objetivo': 'Retome a ilha: siga os objetivos até o Grande Celeiro.',
    'chefe': '',
    'guardiao': 'Mestre da Despensa',
    'dificuldade': 1.0,  # vida e dano dos monstros = fichas do guia
    'vida_chefes': 1.8,    # os guardiões chegavam fracos pro nível do herói (teste do bot: 20–33 s cada)
    'dano_monstros': 3.0,  # pedido: monstros (e o guardião) batem 3× mais que a ficha
    'tema': 'ilha',
    'terreno': 'ilha',
    'musica': 'ilha',
    'duracao': '45–55 min (meta do guia, com monstros)',
    'ambiente': {'fundo': '3b4a5a', 'luz': 'e8c8a0', 'luz_forca': 0.6, 'neblina': '5b5560', 'neblina_densidade': 0.004,
                 'sol': 'ffd9a8', 'sol_forca': 0.9, 'tinta_chao': 'ffffff', 'tinta_parede': 'ffffff', 'tochas': 'ffb060'},
    'introducao': [
        'Muito antes das disputas e da destruição, a Ilha da Fome era um paraíso: praias claras, campos férteis, moinhos girando e vilas que dividiam tudo no Grande Festival do Banquete.',
        'Até que a comida começou a sumir dos estoques, as plantações amanheceram devoradas... e um visitante de óculos escuros chegou ao porto.',
        'Agora o Clone do Devorador domina a ilha. Você desembarca no porto abandonado para retomá-la.',
    ],
    'final': [
        'As portas do Grande Celeiro se abrem. Lá dentro, montanhas de comida tomada das vilas.',
        'O Mestre da Despensa caiu. O caminho para a floresta está aberto.',
    ],
    'legenda': '~ água · , areia · . grama · = estrada · - calçamento · _ tábuas · : plantação · + portão · # rocha · W madeira · P pedra · T árvore · | cerca · X caixotes · S início',
    'missao': {'areas': AREAS, 'objetos': OBJ, 'etapas': ETAPAS, 'portoes': GATES, 'inimigos': INIMIGOS, 'chefe': 'dono_despensa'},
    'farol': FAROL,
    'casas': CASAS,
    'nado': sorted([list(c) for c in SWIM]),
    'relevo': RELEVO,
    'mapa': rows,
}

if __name__ == '__main__':
    path = sys.argv[1]
    data = json.load(open(path, encoding='utf-8'))
    caps = data['capitulos']
    caps[:] = [c for c in caps if c['id'] not in ('cap7', 'ilha1_ato1')]
    caps.insert(1, ATO1)  # logo depois do tutorial
    # nomes no menu: o tutorial vem antes, a Ilha da Fome é o Capítulo 1 e as masmorras seguem numeradas
    for c in caps:
        if c['id'] == 'cap1':
            c['titulo'] = 'Tutorial — A Masmorra Esquecida'
        if c['id'] == 'cap8':
            c['titulo'] = 'Capítulo 7 — Ilha da Fome: A Floresta da Competição'
    json.dump(data, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent='\t')
    if '--ver' in sys.argv:
        for r in rows:
            print(r)
