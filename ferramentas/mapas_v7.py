## Gera o Capítulo 6 e espalha os monstros novos + emboscadas nos capítulos 1 a 5.
## Uso: python3 ferramentas/mapas_v7.py jogo/data/capitulos.json
import json, sys, random, collections, os
here = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(here, 'mapas_base.py')).read().split('# ---------- Capítulo 2')[0])  # make()

path = sys.argv[1]
data = json.load(open(path, encoding='utf-8'))
caps = data['capitulos']
LEGENDA = ('# parede · . chão · S início · z zumbi · a arqueiro · r aranha · o bruto · n ninho (cria aranhas) · '
           'f fantasma · g golem · u cultista · e eco da sombra · t rastejante (enterrado) · k carniçal · m bando de morcegos · '
           'i inchado (explode) · l lamentadora · v olho vigia · h armadura assombrada · x cova aberta (cria rastejantes) · '
           '! emboscada · $ baú (dá equipamento) · B chefe do capítulo · c comida (maçã, hambúrguer ou pizza) · p vida')

# ---------- Capítulo 6: O Cemitério dos Esquecidos (76 x 46) ----------
rooms6 = [(2, 18, 10, 27),    # portão (O)
          (15, 3, 28, 13),    # capela em ruínas
          (15, 18, 30, 29),   # campo de covas oeste
          (15, 34, 28, 43),   # ossuário
          (34, 3, 47, 12),    # mausoléu dos nobres
          (35, 17, 48, 30),   # campo de covas leste
          (34, 35, 48, 43),   # cripta alagada
          (53, 4, 62, 13),    # torre do sino
          (53, 33, 62, 42),   # necrotério
          (64, 14, 73, 32)]   # a cova do Coveiro (arena)
cor6 = [(10, 22, 15, 22, 2), (21, 13, 21, 18, 2), (21, 29, 21, 34, 2), (28, 7, 34, 7, 2), (30, 23, 35, 23, 2),
        (28, 38, 34, 38, 2), (40, 12, 40, 17, 2), (40, 30, 40, 35, 2), (47, 8, 53, 8, 2), (48, 38, 53, 38, 2),
        (57, 13, 57, 33, 2), (48, 23, 64, 23, 2), (62, 8, 68, 8, 0), (68, 8, 68, 14, 2), (62, 38, 68, 38, 0)]
cor6 = [c for c in cor6 if c[4] > 0]
marks6 = {'S': [(3, 20), (6, 20), (3, 24), (6, 24)],
          't': [(18, 20), (22, 25), (27, 21), (17, 27), (25, 28), (38, 19), (44, 22), (46, 28), (37, 27), (41, 25), (18, 38), (25, 41), (56, 36), (60, 40)],
          'k': [(24, 6), (19, 10), (44, 5), (38, 10), (59, 8), (45, 40), (37, 37)],
          'm': [(26, 4), (55, 6), (40, 41), (16, 35)],
          'i': [(29, 24), (36, 21), (20, 40), (55, 41), (47, 36)],
          'l': [(17, 5), (36, 5), (61, 11), (35, 42)],
          'v': [(28, 12), (47, 3), (34, 43), (62, 34)],
          'h': [(46, 11), (58, 22), (57, 28), (27, 36)],
          'x': [(23, 23), (42, 24), (22, 39)],
          'z': [(12, 23), (21, 16), (48, 18), (57, 18)],
          'a': [(15, 3), (47, 30), (62, 42)],
          'f': [(31, 7), (50, 38)],
          '!': [(21, 15), (32, 23), (40, 14), (40, 33), (57, 16), (52, 23)],
          'c': [(9, 26), (28, 4), (15, 29), (48, 17), (34, 35), (62, 4), (53, 42), (63, 23)],
          'p': [(10, 18), (30, 18), (47, 12), (53, 33), (64, 31)],
          '$': [(15, 13), (47, 4), (15, 43), (62, 13), (48, 43)],
          'B': [(69, 23)]}
rows6, c6 = make(76, 46, rooms6, cor6, marks6)
print('cap6', dict(c6))

cap6 = {
    'id': 'cap6',
    'titulo': 'Capítulo 6 — O Cemitério dos Esquecidos',
    'descricao': 'Um cemitério sem fim, covas que se abrem sozinhas e o Coveiro. Escuro de verdade.',
    'objetivo': 'Fiquem juntos, cuidado com a terra mexendo e derrotem O Coveiro.',
    'chefe': 'coveiro',
    'dificuldade': 2.6,
    'emboscada': ['rastejante', 'rastejante', 'carnical', 'rastejante'],
    'ambiente': {'fundo': '040604', 'luz': '7d9a86', 'luz_forca': 0.32, 'neblina': '0d1a12', 'neblina_densidade': 0.022,
                 'sol': '9fb8a8', 'sol_forca': 0.4, 'tinta_chao': '8f9a88', 'tinta_parede': '7c857a', 'tochas': 'ffb347'},
    'introducao': ['TEXTO PROVISÓRIO — troquem pela história de vocês.',
                   'A Sombra caiu, mas a saída não levou pra casa. Levou pra um cemitério que não acaba nunca.',
                   'As lápides têm os nomes de vocês. E a terra está se mexendo.'],
    'final': ['O Coveiro caiu dentro da própria cova.',
              'Pela primeira vez, a masmorra ficou em silêncio... silêncio demais. (continua)'],
    'legenda': LEGENDA,
    'mapa': rows6,
}

# ---------- Monstros novos e emboscadas nos capítulos antigos ----------
ADD = {
    'cap1': {'emboscada': ['zumbi', 'zumbi', 'rastejante'], 'add': {'m': 3, 't': 4, '!': 2}},
    'cap2': {'emboscada': ['aranha', 'aranha', 'aranha', 'inchado'], 'add': {'i': 4, 'm': 2, 't': 3, '!': 2}},
    'cap3': {'emboscada': ['carnical', 'zumbi', 'arqueiro'], 'add': {'h': 3, 'k': 4, 'i': 2, '!': 2}},
    'cap4': {'emboscada': ['fantasma', 'fantasma', 'lamentadora'], 'add': {'l': 3, 'k': 2, 'm': 2, '!': 2}},
    'cap5': {'emboscada': ['cultista', 'eco', 'carnical'], 'add': {'v': 3, 'h': 2, 'l': 2, '!': 3}},
}

def augment(cap, spec, seed):
    rnd = random.Random(seed)
    g = [list(r) for r in cap['mapa']]
    h, w = len(g), len(g[0])
    def find(ch):
        return [(x, y) for y in range(h) for x in range(w) if g[y][x] == ch]
    starts = find('S'); boss = find('B')
    placed = []
    def ok(x, y, ch):
        if g[y][x] != '.':
            return False
        if min(abs(x - sx) + abs(y - sy) for sx, sy in starts) < 14:
            return False
        if boss and min(abs(x - bx) + abs(y - by) for bx, by in boss) < (10 if ch != '!' else 14):
            return False
        # longe das outras coisas novas
        if any(abs(x - px) + abs(y - py) < (9 if ch == '!' else 3) for px, py, pc in placed if (pc == '!') == (ch == '!')):
            return False
        # emboscada só em lugar com espaço em volta
        if ch == '!':
            free = sum(1 for dy in range(-3, 4) for dx in range(-3, 4) if 0 <= y + dy < h and 0 <= x + dx < w and g[y + dy][x + dx] != '#')
            if free < 25:
                return False
        if ch in 'vh':  # parados/pesados: longe de corredor estreito
            free = sum(1 for dy in (-1, 0, 1) for dx in (-1, 0, 1) if g[y + dy][x + dx] != '#')
            if free < 9:
                return False
        return True
    floor = [(x, y) for y in range(h) for x in range(w) if g[y][x] == '.']
    for ch, n in spec['add'].items():
        rnd.shuffle(floor)
        k = 0
        for x, y in floor:
            if k >= n:
                break
            if ok(x, y, ch):
                g[y][x] = ch; placed.append((x, y, ch)); k += 1
        assert k == n, (cap['id'], ch, k, n)
    cap['mapa'] = [''.join(r) for r in g]
    cap['emboscada'] = spec['emboscada']
    cap['legenda'] = LEGENDA

for cap in caps:
    if cap['id'] in ADD:
        # só aumenta uma vez: tira o que foi posto antes
        if any(ch in ''.join(cap['mapa']) for ch in 'tkmilvhx!'):
            print(cap['id'], 'já tem os monstros novos, pulando')
            continue
        augment(cap, ADD[cap['id']], hash(cap['id']) % 1000)
caps[:] = [c for c in caps if c['id'] != 'cap6'] + [cap6]
json.dump(data, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent='\t')
for r in rows6: print(r)
