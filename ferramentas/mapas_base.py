import json, collections, sys
def make(w, h, rooms, corridors, marks):
    g=[['#']*w for _ in range(h)]
    def fill(x0,y0,x1,y1,ch='.'):
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                g[y][x]=ch
    for r in rooms: fill(*r)
    for (x0,y0,x1,y1,wd) in corridors:
        # L: horizontal at y0 then vertical at x1
        for x in range(min(x0,x1),max(x0,x1)+1):
            for k in range(wd): g[y0+k][x]='.'
        for y in range(min(y0,y1),max(y0,y1)+1):
            for k in range(wd): g[y][x1+k]='.'
    for ch, pts in marks.items():
        for (x,y) in pts:
            assert g[y][x]=='.', (ch,x,y,g[y][x])
            g[y][x]=ch
    # bordas
    for y in range(h):
        g[y][0]=g[y][w-1]='#'
    for x in range(w):
        g[0][x]=g[h-1][x]='#'
    rows=[''.join(r) for r in g]
    # BFS a partir do primeiro S
    s=next((x,y) for y in range(h) for x in range(w) if rows[y][x]=='S')
    seen={s}; q=collections.deque([s])
    while q:
        x,y=q.popleft()
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
            nx,ny=x+dx,y+dy
            if rows[ny][nx]!='#' and (nx,ny) not in seen:
                seen.add((nx,ny)); q.append((nx,ny))
    bad=[(x,y,rows[y][x]) for y in range(h) for x in range(w) if rows[y][x]!='#' and (x,y) not in seen]
    assert not bad, bad[:10]
    cnt=collections.Counter(c for r in rows for c in r if c not in '#.')
    return rows, cnt

# ---------- Capítulo 2: As Catacumbas Alagadas (58 x 36) ----------
rooms2=[(2,2,10,9),     # entrada
        (16,2,27,10),   # salão das teias
        (33,3,44,11),   # cripta norte
        (48,2,55,12),   # nicho NE
        (3,16,12,26),   # galeria oeste
        (18,15,30,24),  # câmara central (ninhos)
        (36,17,45,25),  # sala dos brutos
        (4,30,20,33),   # corredor alagado sul
        (25,28,33,33),  # ossuário
        (40,28,55,34)]  # ninho da Matriarca (arena)
cor2=[(10,5,16,5,2),(27,6,33,6,2),(44,7,48,7,2),(6,9,6,16,2),(12,19,18,19,2),(30,20,36,20,2),
      (51,12,51,28,2),(8,26,8,30,2),(20,31,25,31,2),(33,30,40,30,2),(40,24,40,28,2),(22,10,22,15,2)]
marks2={'S':[(4,4),(7,4),(4,7),(7,7)],
 'r':[(19,4),(24,4),(21,8),(26,8),(36,5),(41,9),(50,4),(53,9),(6,19),(10,23),(22,17),(28,22),(38,19),(43,23),(10,31),(16,32),(27,30)],
 'z':[(38,7),(42,5),(5,24),(31,31)],
 'a':[(26,3),(43,4),(11,17),(54,6)],
 'o':[(39,21),(44,18),(29,29)],
 'n':[(20,22),(28,16),(53,11),(14,31)],
 'c':[(9,8),(25,9),(4,25),(45,24),(32,29)],
 'p':[(2,9),(33,11),(18,33)],
 'B':[(50,31)]}
rows2,c2=make(58,36,rooms2,cor2,marks2)

# ---------- Capítulo 3: O Salão das Cinzas (66 x 40) ----------
rooms3=[(2,16,9,23),    # entrada oeste
        (14,4,25,13),   # forja norte
        (14,26,25,35),  # forja sul
        (30,14,40,25),  # átrio das cinzas
        (45,3,56,11),   # torre NE
        (45,28,56,36),  # torre SE
        (30,2,38,8),    # capela
        (30,31,38,37),  # catacumba
        (58,14,63,25),  # antessala
        (44,14,54,25)]  # trono (arena) — fica no meio da direita
cor3=[(9,19,19,19,2),(14,13,14,19,0),(19,13,19,26,2),(19,19,30,19,2),(25,8,30,8,0),(34,8,34,14,2),
      (40,19,44,19,2),(50,11,50,14,2),(50,25,50,28,2),(25,30,30,30,0),(34,25,34,31,2),(38,34,45,34,2),
      (38,5,45,5,2),(54,19,58,19,2),(14,22,14,26,2)]
cor3=[c for c in cor3 if c[4]>0]
marks3={'S':[(3,18),(6,18),(3,21),(6,21)],
 'z':[(16,6),(23,11),(17,33),(24,28),(32,4),(36,35),(47,5),(55,33)],
 'a':[(25,4),(25,35),(38,15),(38,24),(56,3),(56,36),(31,33)],
 'o':[(20,9),(20,30),(35,19),(52,8),(48,31)],
 'r':[(15,10),(22,5),(16,28),(31,24),(47,10),(53,30)],
 'n':[(31,16),(36,2)],
 'c':[(8,22),(24,12),(15,34),(39,16),(46,4),(55,35),(61,15)],
 'p':[(9,16),(30,25),(56,11),(63,24)],
 'B':[(49,19)]}
rows3,c3=make(66,40,rooms3,cor3,marks3)
print('cap2',dict(c2)); print('cap3',dict(c3))
json.dump({'cap2':rows2,'cap3':rows3},open(sys.argv[1],'w'),ensure_ascii=False)
for r in rows2: print(r)
print()
for r in rows3: print(r)
