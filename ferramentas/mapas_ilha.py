## Gera os capítulos 7 e 8 (Ilha da Fome, com os monstros do ChatGPT) e põe no fim do capitulos.json.
## Uso: python3 ferramentas/mapas_ilha.py jogo/data/capitulos.json   (pode rodar de novo: substitui os dois)
import json, sys, random, os
here = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(here, 'mapas_base.py')).read().split('# ---------- Capítulo 2')[0])  # make()

LEGENDA = ('# parede · . chão · S início · Ilha da Fome: C catador · F dupla de famintos · L ladrão · K cozinheiro · '
           'G guardião da despensa · P arremessador de pães · M mímico (finge ser baú) · R corredor · A armadilhador · '
           'D desafiador · T gladiador · Y apoiador · W atirador · (e as letras antigas: z zumbi, a arqueiro...) · '
           '! emboscada · $ baú · B chefe · c comida · p vida')

def place(rows, rooms, plan, extra, seed):
    """plan: {índice da sala: 'letras'}; extra: {letra: quantidade} espalhadas pelas salas (menos a 0 e a última)."""
    rnd = random.Random(seed)
    g = [list(r) for r in rows]
    h, w = len(g), len(g[0])
    taken = []
    def free_around(x, y, r):
        return sum(1 for dy in range(-r, r + 1) for dx in range(-r, r + 1)
                   if 0 <= y + dy < h and 0 <= x + dx < w and g[y + dy][x + dx] != '#')
    def put(room, ch):
        x0, y0, x1, y1 = room
        cells = [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) if g[y][x] == '.']
        rnd.shuffle(cells)
        for x, y in cells:
            space = 3 if ch == '!' else 2
            if any(abs(x - px) + abs(y - py) < space for px, py in taken):
                continue
            if ch == '!' and free_around(x, y, 3) < 30:
                continue
            if ch in 'GTKM' and free_around(x, y, 1) < 9:
                continue
            g[y][x] = ch
            taken.append((x, y))
            return
        raise SystemExit('sem lugar para %s na sala %s' % (ch, room))
    for i, letters in plan.items():
        for ch in letters:
            put(rooms[i], ch)
    middle = rooms[1:-1]
    for ch, n in extra.items():
        for k in range(n):
            put(middle[(k * 3 + ord(ch)) % len(middle)], ch)
    return [''.join(r) for r in g]

# ---------- Capítulo 7 — Ato 1: O Paraíso Devastado (76 x 46) ----------
# resort de praia destruído: praia, quiosques, salão do banquete, cozinha, adega e a Despensa (arena)
rooms7 = [(2, 18, 10, 27),    # praia (início)
          (15, 3, 28, 13),    # quiosques saqueados
          (15, 18, 30, 29),   # piscina seca
          (15, 34, 28, 43),   # jardim pisoteado
          (34, 3, 47, 12),    # salão do banquete
          (35, 17, 48, 30),   # cozinha corrompida
          (34, 35, 48, 43),   # adega
          (53, 4, 62, 13),    # mercado
          (53, 33, 62, 42),   # câmara fria
          (64, 14, 73, 32)]   # a Despensa (arena do chefe)
cor7 = [(10, 22, 15, 22, 2), (21, 13, 21, 18, 2), (21, 29, 21, 34, 2), (28, 7, 34, 7, 2), (30, 23, 35, 23, 2),
        (28, 38, 34, 38, 2), (40, 12, 40, 17, 2), (40, 30, 40, 35, 2), (47, 8, 53, 8, 2), (48, 38, 53, 38, 2),
        (57, 13, 57, 33, 2), (48, 23, 64, 23, 2), (68, 8, 68, 14, 2)]
base7, _ = make(76, 46, rooms7, cor7, {'S': [(3, 20), (6, 20), (3, 24), (6, 24)], 'B': [(69, 23)]})
plan7 = {0: 'cc', 1: 'FCPLc', 2: 'FCCPMc', 3: 'KLCFGc', 4: 'KPFLcc', 5: 'GFCMPKc', 6: 'KLFPCc', 7: 'MFPCc', 8: 'GLCPc'}
rows7 = place(base7, rooms7, plan7, {'p': 5, '$': 4, '!': 5}, 707)[::-1]  # espelhado: não fica igual ao cemitério

# ---------- Capítulo 8 — Ato 2: A Floresta da Competição (78 x 46) ----------
rooms8 = [(2, 19, 10, 27),    # entrada da trilha (início)
          (15, 2, 30, 12),    # clareira norte
          (15, 19, 33, 24),   # trilha das armadilhas
          (15, 31, 30, 43),   # clareira sul
          (37, 3, 50, 14),    # acampamento
          (38, 18, 52, 30),   # campo de treino
          (37, 35, 52, 43),   # bosque escuro
          (57, 3, 65, 12),    # torre de vigia
          (57, 33, 66, 43),   # pântano
          (68, 14, 76, 32)]   # Arena do Campeão
cor8 = [(10, 22, 15, 22, 2), (22, 12, 22, 19, 2), (22, 24, 22, 31, 2), (30, 7, 37, 7, 2), (33, 21, 38, 21, 2),
        (30, 38, 37, 38, 2), (44, 14, 44, 18, 2), (44, 30, 44, 35, 2), (50, 8, 57, 8, 2), (52, 39, 57, 39, 2),
        (61, 12, 61, 33, 2), (52, 24, 68, 24, 2)]
base8, _ = make(78, 46, rooms8, cor8, {'S': [(3, 21), (6, 21), (3, 25), (6, 25)], 'B': [(72, 23)]})
plan8 = {0: 'cc', 1: 'RRADWc', 2: 'AARWc', 3: 'RDYWTc', 4: 'YWDRRc', 5: 'TDYRRWcc', 6: 'AARWYc', 7: 'WWAYc', 8: 'TDRAc'}
rows8 = place(base8, rooms8, plan8, {'p': 5, '$': 4, '!': 5}, 808)

def count(rows):
    import collections
    return dict(collections.Counter(c for r in rows for c in r if c not in '#.'))
print('cap7', count(rows7))
print('cap8', count(rows8))

cap7 = {
    'id': 'cap7',
    'titulo': 'Capítulo 7 — Ilha da Fome: O Paraíso Devastado',
    'descricao': 'Um resort de praia arrasado onde todo mundo luta pela última comida. Cuidado com o que parece baú.',
    'objetivo': 'Protejam a comida, não abram baús sem olhar e derrotem O Dono da Despensa.',
    'chefe': 'dono_despensa',
    'dificuldade': 2.8,
    'tema': 'ilha',
    'musica': 'ilha',
    'emboscada': ['faminto', 'faminto', 'catador', 'ladrao'],
    'ambiente': {'fundo': '0c0604', 'luz': 'c99a6a', 'luz_forca': 0.42, 'neblina': '2a1608', 'neblina_densidade': 0.016,
                 'sol': 'ffb070', 'sol_forca': 0.55, 'tinta_chao': 'c2a477', 'tinta_parede': '9a7a5a', 'tochas': 'ff9a3c'},
    'introducao': ['TEXTO PROVISÓRIO — troquem pela história de vocês.',
                   'A cova do Coveiro não tinha fundo. Vocês caíram, caíram... e acordaram numa praia.',
                   'Era um paraíso. Agora é a Ilha da Fome: cada maçã vale uma briga.'],
    'final': ['O Dono da Despensa caiu em cima das próprias caixas.',
              'Do outro lado da praia, uma floresta. E alguém gritando: "Que comece a competição!" (continua no Capítulo 8)'],
    'legenda': LEGENDA,
    'mapa': rows7,
}
cap8 = {
    'id': 'cap8',
    'titulo': 'Capítulo 8 — Ilha da Fome: A Floresta da Competição',
    'descricao': 'Uma floresta virou arena: armadilhas no chão, flechas envenenadas e um campeão invicto.',
    'objetivo': 'Olhem onde pisam, separem o Desafiador do grupo e derrotem O Campeão da Arena.',
    'chefe': 'campeao',
    'dificuldade': 3.0,
    'tema': 'floresta',
    'musica': 'ilha',
    'emboscada': ['corredor', 'corredor', 'desafiador', 'atirador'],
    'ambiente': {'fundo': '030805', 'luz': '7fa77a', 'luz_forca': 0.38, 'neblina': '0b1a0e', 'neblina_densidade': 0.02,
                 'sol': 'b6d88f', 'sol_forca': 0.46, 'tinta_chao': '7f9a6a', 'tinta_parede': '5f7a52', 'tochas': 'c48cff'},
    'introducao': ['TEXTO PROVISÓRIO — troquem pela história de vocês.',
                   'Na floresta, a fome virou esporte. Tem plateia, tem torcida e tem regra: só um sai vivo.',
                   'O Campeão da Arena nunca perdeu. Ainda.'],
    'final': ['O Campeão caiu de joelhos. A plateia ficou em silêncio.',
              'A Ilha da Fome ainda guarda segredos... (continua)'],
    'legenda': LEGENDA,
    'mapa': rows8,
}

if __name__ == '__main__':
    path = sys.argv[1]
    data = json.load(open(path, encoding='utf-8'))
    caps = data['capitulos']
    # o antigo cap7 saiu do jogo (o Ato 1 agora é feito por mapa_ilha_ato1.py); aqui só o capítulo da floresta
    cap8['titulo'] = 'Capítulo 7 — Ilha da Fome: A Floresta da Competição'
    caps[:] = [c for c in caps if c['id'] not in ('cap7', 'cap8')] + [cap8]
    if '--cap7-teste' in sys.argv:
        json.dump(cap7, open('jogo/data/teste_cap7_antigo.json', 'w', encoding='utf-8'), ensure_ascii=False, indent='\t')
    json.dump(data, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent='\t')
    for r in rows7: print(r)
    print()
    for r in rows8: print(r)
