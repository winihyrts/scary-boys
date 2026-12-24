## Ajusta o modelo do CEO para ficar mais parecido com a foto:
## Uso: python3 ferramentas/ajusta_ceo.py <ceo_apostas.glb original do ChatGPT> jogo/assets/personagens/ceo/ceo.glb
## cabelo cacheado e volumoso, barba cheia, detalhes dourados, colete verde, pele mais clara e relógio.
import sys, json, struct, random
sys.path.insert(0, __import__('os').path.dirname(__file__))
from glbio import *
src, dst = sys.argv[1], sys.argv[2]
random.seed(7)
j, b = load(src)
prim = j['meshes'][0]['primitives'][0]; A = prim['attributes']
pos = acc(j, b, A['POSITION']); nor = acc(j, b, A['NORMAL']); col = acc(j, b, A['COLOR_0'])
jo = acc(j, b, A['JOINTS_0']); we = acc(j, b, A['WEIGHTS_0']); idx = acc(j, b, prim['indices']).ravel().astype(np.uint32)
names = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]

def lin(h):  # cor do vértice (o modelo guarda direto em sRGB)
    return np.array([int(h[i:i+2], 16) / 255 for i in (0, 2, 4)])

key = np.round(col * 255).astype(int)
def where(hexes):
    m = np.zeros(len(col), bool)
    for h in hexes:
        m |= np.all(key == [int(h[i:i+2], 16) for i in (0, 2, 4)], axis=1)
    return m

# --- cores ---
GOLD = {'e28b13': 'f5c518', 'f29c18': 'ffd84a', 'c46007': 'e8b010', 'b15405': 'd9a514', 'bb5805': 'e0ad18',
        'a74f05': 'c9960f', '481e03': '8a6608', '7a3303': 'c9960f'}
for o, n in GOLD.items():
    col[where([o])] = lin(n)
VEST = {'02160d': '1f7a3a', '010a06': '15572a', '033115': 'f0c020'}  # colete verde (botões dourados)
for o, n in VEST.items():
    col[where([o])] = lin(n)
# pele: um pouco mais clara e menos alaranjada
skin = where(['ab6043', 'b56547', 'a25b3f', 'a65a3f', 'b05f42', '9d553b', '955239', '8d4e36', '9d573c', '743e29'])
col[skin] = np.clip(col[skin] * np.array([1.06, 1.13, 1.18]), 0, 1)

# --- geometria nova (cubos presos a um osso) ---
P, N, C, J = [], [], [], []
FACES = [((1, 0, 0), [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)]), ((-1, 0, 0), [(-1, -1, 1), (-1, 1, 1), (-1, 1, -1), (-1, -1, -1)]),
         ((0, 1, 0), [(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)]), ((0, -1, 0), [(-1, -1, 1), (-1, -1, -1), (1, -1, -1), (1, -1, 1)]),
         ((0, 0, 1), [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]), ((0, 0, -1), [(1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)])]
newidx = []
def cube(c, half, color, bone):
    base = len(pos) + len(P)
    for n, vs in FACES:
        k = len(P)
        for v in vs:
            P.append([c[0] + v[0] * half[0], c[1] + v[1] * half[1], c[2] + v[2] * half[2]])
            N.append(n); C.append(color); J.append(names.index(bone))
        s = base + (k - (len(P) - 4)) if False else len(pos) + k
        newidx.extend([s, s + 1, s + 2, s, s + 2, s + 3])

HAIR = [lin(h) for h in ('2a1a10', '22150c', '33200f', '1b100a')]
def noise(x, z):
    return 0.5 + 0.5 * np.sin(x * 37.0 + z * 11.0) * np.cos(z * 29.0 - x * 7.0)
# Cabelo cacheado e volumoso: touca de blocos colada na cabeça, alturas variando (cachos)
st = 0.048
for x in np.arange(-0.24, 0.241, st):
    for z in np.arange(-0.24, 0.226, st):
        edge = max(abs(x) / 0.24, abs(z + 0.01) / 0.235)
        h = 0.045 + 0.04 * (1.0 - edge) + 0.03 * noise(x, z) + random.uniform(0, 0.015)
        cube((x, 1.735 + h * 0.5, z), (st * 0.56, h * 0.5, st * 0.56), random.choice(HAIR), 'Cabeca')
# franja: cachos na linha da testa
for x in np.arange(-0.22, 0.221, 0.044):
    drop = 0.015 + 0.03 * noise(x, 1.0)
    cube((x, 1.735 - drop * 0.5, 0.222), (0.024, drop * 0.5 + 0.012, 0.014), random.choice(HAIR), 'Cabeca')
# laterais (acima e atrás da orelha) e nuca
for side in (-1, 1):
    for z in np.arange(-0.22, 0.12, 0.044):
        for y in np.arange(1.60, 1.75, 0.044):
            cube((side * (0.237 if y > 1.62 else 0.266), y, z), (0.014, 0.024, 0.024), random.choice(HAIR), 'Cabeca')
for x in np.arange(-0.22, 0.221, 0.044):
    for y in np.arange(1.50, 1.75, 0.044):
        cube((x, y, -0.236), (0.024, 0.024, 0.014), random.choice(HAIR), 'Cabeca')

# Barba cheia e rente: parte de baixo do rosto e mandíbula (a boca continua aparecendo)
BEARD = [lin(h) for h in ('2b1a10', '24150d', '322014')]
bs = 0.042
for x in np.arange(-0.21, 0.211, bs):
    for y in np.arange(1.23, 1.37, bs):
        if abs(x) < 0.07 and y > 1.33:
            continue  # lábio de baixo
        cube((x, y, 0.294), (bs * 0.52, bs * 0.52, 0.009), random.choice(BEARD), 'Cabeca')
for side in (-1, 1):  # mandíbula e costeleta
    for z in np.arange(0.06, 0.29, bs):
        top = 1.44 if z < 0.16 else 1.36
        for y in np.arange(1.23, top, bs):
            cube((side * 0.266, y, z), (0.009, bs * 0.52, bs * 0.52), random.choice(BEARD), 'Cabeca')
    for y in np.arange(1.44, 1.62, bs):
        cube((side * 0.266, y, 0.07), (0.009, bs * 0.52, 0.03), random.choice(BEARD), 'Cabeca')
# bigode cheio
for x in np.arange(-0.1, 0.101, 0.04):
    cube((x, 1.43, 0.293), (0.022, 0.016, 0.01), BEARD[0], 'Cabeca')

# Relógio dourado no pulso esquerdo
cube((0.351, 0.76, 0.0), (0.125, 0.03, 0.17), lin('f5c518'), 'PulsoL')
cube((0.351, 0.76, 0.172), (0.04, 0.03, 0.006), lin('1f7a3a'), 'PulsoL')

P = np.array(P, np.float32); N = np.array(N, np.float32); C = np.array(C, np.float32)
Jn = np.zeros((len(P), 4), np.uint8); Jn[:, 0] = J
Wn = np.zeros((len(P), 4), np.float32); Wn[:, 0] = 1.0
pos2 = np.vstack([pos, P]); nor2 = np.vstack([nor, N]); col2 = np.vstack([col, C]).astype(np.float32)
jo2 = np.vstack([jo.astype(np.uint8), Jn]); we2 = np.vstack([we, Wn]).astype(np.float32)
idx2 = np.concatenate([idx, np.array(newidx, np.uint32)])
assert len(pos2) < 65535
idx2 = idx2.astype(np.uint16)

# --- reescreve o binário: dados novos no fim, accessors apontando pra eles ---
blob = bytearray(b)
def add(arr, target=None):
    while len(blob) % 4: blob.append(0)
    off = len(blob); data = arr.tobytes(); blob.extend(data)
    bv = {'buffer': 0, 'byteOffset': off, 'byteLength': len(data)}
    if target: bv['target'] = target
    j['bufferViews'].append(bv); return len(j['bufferViews']) - 1
def setacc(i, arr, target):
    a = j['accessors'][i]; a['bufferView'] = add(np.ascontiguousarray(arr), target); a['count'] = len(arr); a.pop('byteOffset', None)
setacc(A['POSITION'], pos2.astype(np.float32), 34962)
j['accessors'][A['POSITION']]['min'] = pos2.min(0).tolist(); j['accessors'][A['POSITION']]['max'] = pos2.max(0).tolist()
setacc(A['NORMAL'], nor2.astype(np.float32), 34962)
setacc(A['COLOR_0'], col2, 34962)
setacc(A['JOINTS_0'], jo2, 34962)
setacc(A['WEIGHTS_0'], we2, 34962)
setacc(prim['indices'], idx2, 34963)
while len(blob) % 4: blob.append(0)
j['buffers'][0]['byteLength'] = len(blob)
js = json.dumps(j, separators=(',', ':')).encode()
while len(js) % 4: js += b' '
out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob)) + struct.pack('<I', len(js)) + b'JSON' + js + struct.pack('<I', len(blob)) + b'BIN\x00' + bytes(blob)
open(dst, 'wb').write(out)
print('ok', len(pos), '->', len(pos2), 'vértices')
