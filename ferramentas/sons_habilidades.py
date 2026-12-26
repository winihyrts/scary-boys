#!/usr/bin/env python3
## Sons novos das habilidades que não tinham som nenhum (lista em sons_habilidades_lista.tsv).
## NÃO mexe em nenhum som que já existe: só cria jogo/assets/sons/hab_<herói>_<habilidade>.ogg.
## Cada som mistura amostras gravadas dos pacotes CC0 da Kenney (Impact Sounds, RPG Audio, Sci-Fi Sounds,
## ports em github.com/Boyquotes/kenney-*-for-godot) com camadas sintetizadas, e cada herói tem o seu timbre.
## Uso: python3 ferramentas/sons_habilidades.py <pasta com os pacotes da Kenney> jogo/assets/sons
import sys, os, glob, subprocess, hashlib, random
import numpy as np

SR = 44100
KDIR, OUT = sys.argv[1], sys.argv[2]
AQUI = os.path.dirname(os.path.abspath(__file__))

# ---------- amostras ----------
_cache = {}
def carrega(caminho):
    if caminho in _cache:
        return _cache[caminho]
    raw = subprocess.run(['ffmpeg', '-v', 'quiet', '-i', caminho, '-f', 'f32le', '-ac', '1', '-ar', str(SR), '-'],
                         capture_output=True, check=True).stdout
    a = np.frombuffer(raw, dtype=np.float32).copy()
    _cache[caminho] = a
    return a

AMOSTRAS = {}
for f in glob.glob(os.path.join(KDIR, '**', '*.ogg'), recursive=True):
    nome = os.path.basename(f)[:-4]
    base = nome.rstrip('0123456789').rstrip('_')
    AMOSTRAS.setdefault(base, []).append(f)
for k in AMOSTRAS:
    AMOSTRAS[k].sort()

def amostra(base, rng, pitch=1.0):
    lst = AMOSTRAS.get(base)
    if not lst:
        return np.zeros(1, np.float32)
    a = carrega(lst[int(rng.integers(len(lst)))])
    if abs(pitch - 1.0) > 0.01:  # muda a altura reamostrando (mais grave = mais longo)
        n = int(len(a) / pitch)
        a = np.interp(np.linspace(0, len(a) - 1, n), np.arange(len(a)), a).astype(np.float32)
    return a

# ---------- síntese ----------
def t_(dur):
    return np.arange(int(dur * SR)) / SR

def env(n, ataque=0.005, queda=None):
    e = np.ones(n, np.float32)
    a = max(1, int(ataque * SR))
    e[:a] = np.linspace(0, 1, a)
    if queda is None:
        r = np.linspace(0, 1, n)
        e *= (1 - r) ** 2
    else:
        q = max(1, int(queda * SR))
        e[-q:] *= np.linspace(1, 0, q)
    return e

def seno_varre(f0, f1, dur, forma='seno'):
    t = t_(dur)
    f = np.geomspace(f0, f1, len(t))
    fase = 2 * np.pi * np.cumsum(f) / SR
    if forma == 'quadrada':
        s = np.sign(np.sin(fase)) * 0.5
    elif forma == 'serra':
        s = ((fase / np.pi) % 2 - 1) * 0.6
    else:
        s = np.sin(fase)
    return (s * env(len(t))).astype(np.float32)

def ruido_filtrado(dur, lo, hi, rng, sobe=False):
    n = int(dur * SR)
    r = rng.standard_normal(n).astype(np.float32)
    F = np.fft.rfft(r)
    fr = np.fft.rfftfreq(n, 1 / SR)
    F[(fr < lo) | (fr > hi)] = 0
    s = np.fft.irfft(F, n).astype(np.float32)
    s /= (np.abs(s).max() + 1e-9)
    e = np.linspace(0, 1, n) ** 1.5 if sobe else env(n, 0.02)
    if sobe:
        e[-int(0.04 * SR):] *= np.linspace(1, 0, int(0.04 * SR))
    return s * e

def sopro(dur, rng, f0=300, f1=2500):  # whoosh: ruído com filtro que varre (janelas sobrepostas, sem estalo)
    n = int(dur * SR)
    tam, hop = 1024, 256
    r = rng.standard_normal(n + tam).astype(np.float32)
    out = np.zeros(n + tam, np.float32)
    jan = np.hanning(tam).astype(np.float32)
    fr = np.fft.rfftfreq(tam, 1 / SR)
    for i in range(0, n, hop):
        k = i / max(1, n - 1)
        fc = f0 * (f1 / f0) ** (np.sin(k * np.pi))
        F = np.fft.rfft(r[i:i + tam] * jan)
        F *= np.exp(-((fr - fc) / (fc * 0.7)) ** 2)
        out[i:i + tam] += np.fft.irfft(F, tam).astype(np.float32) * jan
    out = out[:n]
    out /= (np.abs(out).max() + 1e-9)
    return out * np.sin(np.linspace(0, np.pi, n)) ** 1.2

def sino(freq, dur, brilho=1.0):
    t = t_(dur)
    s = np.zeros(len(t), np.float32)
    for k, (m, a) in enumerate([(1, 1), (2.76, .5 * brilho), (5.4, .25 * brilho), (8.9, .12 * brilho)]):
        s += a * np.sin(2 * np.pi * freq * m * t) * np.exp(-t * (3 + k * 3))
    return s * env(len(t), 0.002, 0.05)

def arpejo(notas, passo, dur_nota, brilho=1.0):
    total = passo * (len(notas) - 1) + dur_nota
    out = np.zeros(int(total * SR) + 1, np.float32)
    for i, f in enumerate(notas):
        mistura(out, sino(f, dur_nota, brilho) * 0.5, passo * i)
    return out

def boing(f0, dur, rng):
    t = t_(dur)
    f = f0 * (1 + 0.6 * np.exp(-t * 6) * np.sin(2 * np.pi * 9 * t))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR)
    return (s * env(len(t), 0.002)).astype(np.float32)

def ronco(f0, dur):  # barriga roncando
    t = t_(dur)
    f = f0 * (1 + 0.25 * np.sin(2 * np.pi * 7 * t))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * np.sin(4 * np.pi * np.cumsum(f) / SR)
    return (s * env(len(t), 0.03, 0.15) * 0.6).astype(np.float32)

def eco(s, atraso=0.11, ganho=0.35, vezes=3):
    out = np.concatenate([s, np.zeros(int(atraso * SR * vezes), np.float32)])
    for k in range(1, vezes + 1):
        d = int(atraso * SR * k)
        out[d:d + len(s)] += s * ganho ** k
    return out

def reverso(s):
    return s[::-1].copy()

def mistura(dst, src, quando, ganho=1.0):
    i = int(quando * SR)
    if i >= len(dst):
        return dst
    n = min(len(src), len(dst) - i)
    dst[i:i + n] += src[:n] * ganho
    return dst

# ---------- timbre de cada herói ----------
# pitch das amostras, nota base (Hz) e um "carimbo" curto que só aquele herói tem
HEROIS = {
    'devorador': {'pitch': 0.78, 'nota': 110.0},
    'palito': {'pitch': 1.2, 'nota': 392.0},
    'tatame': {'pitch': 0.95, 'nota': 196.0},
    'eclipse': {'pitch': 0.85, 'nota': 155.6},
    'raquetador': {'pitch': 1.12, 'nota': 329.6},
    'joelho': {'pitch': 1.0, 'nota': 220.0},
    'prompt': {'pitch': 1.25, 'nota': 523.3},
    'elimar': {'pitch': 1.1, 'nota': 440.0},
    'mister': {'pitch': 1.05, 'nota': 293.7},
    'ceo': {'pitch': 0.92, 'nota': 261.6},
}

def carimbo(heroi, rng):
    h = HEROIS[heroi]
    n = h['nota']
    if heroi == 'devorador':
        return ronco(70, 0.35) * 0.5
    if heroi == 'palito':
        return amostra('draw_knife', rng, 1.3) * 0.35
    if heroi == 'tatame':
        return amostra('cloth', rng, 0.9) * 0.6
    if heroi == 'eclipse':
        return reverso(sino(n * 2, 0.5, 0.6)) * 0.4
    if heroi == 'raquetador':
        return amostra('impact_generic_light', rng, 1.4) * 0.5
    if heroi == 'joelho':
        return amostra('metal_click', rng, 1.0) * 0.6
    if heroi == 'prompt':
        return arpejo([n * 2, n * 2.5, n * 3], 0.04, 0.2, 1.4) * 0.5
    if heroi == 'elimar':
        return amostra('impact_glass_light', rng, 1.2) * 0.45
    if heroi == 'mister':
        return seno_varre(n * 2, n * 3, 0.12, 'quadrada') * 0.25
    if heroi == 'ceo':
        return amostra('handle_coins', rng, 1.0) * 0.5
    return np.zeros(1, np.float32)

# ---------- receitas (escolhidas pelas palavras do nome e da descrição) ----------
def receita(heroi, hid, nome, cat, desc, rng):
    h = HEROIS[heroi]
    p, n = h['pitch'] * rng.uniform(0.94, 1.06), h['nota']
    txt = (nome + ' ' + desc).lower()
    out = np.zeros(int(1.4 * SR), np.float32)
    def tem(*ps):
        return any(x in txt for x in ps)
    if hid == 'meteoro':
        mistura(out, ruido_filtrado(0.75, 200, 3500, rng, sobe=True) * 0.6, 0.0)
        mistura(out, seno_varre(n * 2, n * 0.5, 0.8, 'serra') * 0.25, 0.0)
        mistura(out, amostra('low_frequency_explosion', rng, p) * 0.8, 0.62)
        mistura(out, amostra('explosion_crunch', rng, p) * 0.7, 0.62)
    elif hid == 'granada':
        mistura(out, sopro(0.35, rng, 400, 2200) * 0.5, 0.0)
        mistura(out, ruido_filtrado(0.5, 3000, 9000, rng) * 0.25, 0.05)  # pavio chiando
        mistura(out, amostra('metal_click', rng, p) * 0.6, 0.0)
    elif tem('moeda', 'lucro', 'maleta'):
        mistura(out, amostra('handle_coins', rng, p) * 0.8, 0.0)
        mistura(out, amostra('impact_punch_medium', rng, p) * 0.8, 0.08)
        mistura(out, sino(n * 4, 0.6) * 0.35, 0.18)
    elif tem('seguidor', 'transmiss', 'algoritmo', 'lançamento ao vivo'):
        mistura(out, arpejo([n * 2, n * 3, n * 4, n * 6], 0.05, 0.25, 0.6) * 0.6, 0.0)
        mistura(out, amostra('computer_noise', rng, p) * 0.3, 0.0)
        mistura(out, seno_varre(n * 2, n * 8, 0.3, 'quadrada') * 0.15, 0.15)
    elif tem('mola', 'pistão', 'pogo', 'hidráulic', 'amortecedor', 'quicada'):
        mistura(out, amostra('impact_metal_medium', rng, p) * 0.7, 0.0)
        mistura(out, boing(n * 1.5, 0.55, rng) * 0.45, 0.02)
        mistura(out, amostra('metal_latch', rng, p) * 0.5, 0.0)
    elif tem('cofre', 'armadura', 'estômago de pedra', 'firme', 'muralha', 'trava'):
        mistura(out, amostra('impact_metal_heavy', rng, p * 0.85) * 0.9, 0.0)
        mistura(out, amostra('force_field', rng, p) * 0.35, 0.05)
        mistura(out, sino(n, 0.9, 0.5) * 0.35, 0.02)
    elif tem('sombra', 'cópia', 'cortina', 'vínculo', 'noite', 'lua', 'crepúsculo', 'umbral'):
        mistura(out, reverso(amostra('force_field', rng, p * 0.8)) * 0.5, 0.0)
        mistura(out, eco(sino(n * 1.5, 0.5, 0.4) * 0.4), 0.2)
        mistura(out, ruido_filtrado(0.7, 80, 600, rng) * 0.3, 0.1)
    elif tem('rede', 'energia', 'parede de'):
        mistura(out, amostra('force_field', rng, p) * 0.7, 0.0)
        mistura(out, amostra('laser_small', rng, p) * 0.35, 0.03)
    elif tem('corte', 'lâmina', 'risca', 'papel', 'finta', 'desviados', 'instinto'):
        mistura(out, amostra('draw_knife', rng, p) * 0.7, 0.0)
        mistura(out, sopro(0.22, rng, 1200, 6000) * 0.5, 0.02)
        mistura(out, amostra('knife_slice', rng, p) * 0.6, 0.12)
        mistura(out, sino(n * 3, 0.4, 1.4) * 0.2, 0.14)
    elif tem('cura', 'come', 'marmita', 'respira', 'soneca', 'torresmo', 'caloria', 'gordura'):
        mistura(out, arpejo([n * 2, n * 2.52, n * 3, n * 4], 0.07, 0.4, 0.7) * 0.55, 0.05)
        mistura(out, ruido_filtrado(0.5, 200, 1400, rng) * 0.2, 0.0)
        if heroi == 'devorador':
            mistura(out, amostra('slime', rng, p) * 0.4, 0.0)
    elif tem('arremessa', 'agarra', 'puxa', 'catapulta', 'pulso', 'guarda', 'quadril', 'tatame', 'professor'):
        mistura(out, amostra('cloth', rng, p) * 0.7, 0.0)
        mistura(out, sopro(0.25, rng, 300, 1800) * 0.45, 0.04)
        mistura(out, amostra('impact_punch_heavy', rng, p) * 0.8, 0.2)
    elif tem('pula', 'impulso', 'desliza', 'passo', 'salto', 'troca', 'escorrega', 'deslize', 'chute', 'pêndulo', 'baixa altura'):
        mistura(out, sopro(0.35, rng, 300, 3000) * 0.65, 0.0)
        mistura(out, amostra('footstep_grass', rng, p) * 0.5, 0.0)
        mistura(out, amostra('impact_soft_medium', rng, p) * 0.5, 0.25)
    elif tem('explode', 'guarda', 'devolução', 'refluxo', 'ácido', 'onda', 'impacto', 'golpe'):
        mistura(out, seno_varre(n * 2, n * 0.5, 0.3, 'serra') * 0.3, 0.0)
        mistura(out, amostra('impact_punch_heavy', rng, p) * 0.8, 0.12)
        mistura(out, amostra('explosion_crunch', rng, p) * 0.4, 0.14)
    elif cat == 'defesa':
        mistura(out, amostra('impact_plate_medium', rng, p) * 0.7, 0.0)
        mistura(out, sino(n * 2, 0.7, 0.8) * 0.35, 0.03)
    elif cat == 'controle':
        mistura(out, sopro(0.3, rng, 500, 2500) * 0.5, 0.0)
        mistura(out, arpejo([n * 3, n * 2], 0.08, 0.3) * 0.4, 0.1)
    else:
        mistura(out, sopro(0.25, rng, 400, 3000) * 0.5, 0.0)
        mistura(out, amostra('impact_punch_medium', rng, p) * 0.8, 0.12)
    mistura(out, carimbo(heroi, rng), 0.0)
    return out

def finaliza(s):
    nz = np.nonzero(np.abs(s) > 1e-4)[0]
    s = s[:nz[-1] + int(0.05 * SR)] if len(nz) else s
    s = np.tanh(s * 1.2)  # junta as camadas sem estourar
    s /= (np.abs(s).max() + 1e-9)
    # mesmo volume dos sons antigos do jogo (RMS dos trechos mais altos ~ -14,5 dB)
    w = s[:len(s) // 512 * 512].reshape(-1, 512)
    alto = np.percentile(np.sqrt((w ** 2).mean(1)), 90) + 1e-9
    s *= min(0.89, 10 ** (-14.5 / 20) / alto)
    a, q = int(0.001 * SR), int(0.04 * SR)
    s[:a] *= np.linspace(0, 1, a)
    s[-q:] *= np.linspace(1, 0, q)
    return s.astype(np.float32)

def grava(s, caminho):
    subprocess.run(['ffmpeg', '-v', 'quiet', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-',
                    '-c:a', 'libvorbis', '-q:a', '5', caminho], input=s.tobytes(), check=True)

lista = [l.rstrip('\n').split('\t') for l in open(os.path.join(AQUI, 'sons_habilidades_lista.tsv'), encoding='utf-8') if l.strip()]
feitos = 0
for heroi, hid, nome, cat, desc in lista:
    caminho = os.path.join(OUT, 'hab_%s_%s.ogg' % (heroi, hid))
    seed = int(hashlib.md5(('%s/%s' % (heroi, hid)).encode()).hexdigest()[:8], 16)
    rng = np.random.default_rng(seed)
    s = finaliza(receita(heroi, hid, nome, cat, desc, rng))
    grava(s, caminho)
    feitos += 1
    print('%-11s %-16s %-28s %.2fs' % (heroi, hid, nome, len(s) / SR))
print('%d sons novos (nenhum som antigo foi alterado)' % feitos)
