#!/usr/bin/env python3
## Músicas novas (estéreo, com reverb): tema do menu, exploração tranquila, combate e chefe.
## Não mexe nas músicas antigas: grava arquivos novos em jogo/assets/musica/.
## Uso: python3 ferramentas/musica_v2.py jogo/assets/musica [nome...]
import sys, os, subprocess
import numpy as np

SR = 44100
OUT = sys.argv[1]
SO = set(sys.argv[2:])
rng = np.random.default_rng(7)

# ---------- utilidades ----------
def nota(n):  # "A4", "C#3", "Bb2" -> Hz ; número MIDI também vale
    if isinstance(n, (int, float)):
        return 440.0 * 2 ** ((n - 69) / 12)
    nomes = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
    s = nomes[n[0]]
    i = 1
    while n[i] in '#b':
        s += 1 if n[i] == '#' else -1
        i += 1
    o = int(n[i:])
    return 440.0 * 2 ** ((s + 12 * (o + 1) - 69) / 12)

def midi(n):
    return 69 + 12 * np.log2(nota(n) / 440.0)

def acorde(raiz, tipo='m', oit=3):
    r = midi(raiz[:-1] + str(oit)) if raiz[-1].isdigit() else midi(raiz + str(oit))
    iv = {'m': [0, 3, 7], 'M': [0, 4, 7], 'sus': [0, 5, 7], 'm7': [0, 3, 7, 10], 'M7': [0, 4, 7, 11], 'add9': [0, 4, 7, 14], 'madd9': [0, 3, 7, 14], 'dim': [0, 3, 6]}[tipo]
    return [r + k for k in iv]

def env_adsr(n, a, d, s, r):
    e = np.full(n, s, np.float32)
    A, D, R = int(a * SR), int(d * SR), int(r * SR)
    A = min(A, n)
    e[:A] = np.linspace(0, 1, A) if A else e[:A]
    D2 = min(D, max(0, n - A))
    if D2:
        e[A:A + D2] = np.linspace(1, s, D2)
    if R:
        R = min(R, n)
        e[-R:] *= np.linspace(1, 0, R)
    return e

def passa_baixa(x, corte, q=0.0):  # filtro no domínio da frequência (rápido, sem laço)
    n = len(x)
    F = np.fft.rfft(x, n)
    fr = np.fft.rfftfreq(n, 1 / SR)
    h = 1 / np.sqrt(1 + (fr / corte) ** 4)
    if q > 0:
        h *= 1 + q * np.exp(-((fr - corte) / (corte * 0.25)) ** 2)
    return np.fft.irfft(F * h, n).astype(np.float32)

def passa_alta(x, corte):
    n = len(x)
    F = np.fft.rfft(x, n)
    fr = np.fft.rfftfreq(n, 1 / SR)
    h = 1 / np.sqrt(1 + (corte / np.maximum(fr, 1)) ** 4)
    return np.fft.irfft(F * h, n).astype(np.float32)

class Faixa:
    def __init__(self, segundos):
        self.n = int(segundos * SR)
        self.L = np.zeros(self.n + SR * 4, np.float32)
        self.R = np.zeros(self.n + SR * 4, np.float32)
        self.envio = np.zeros(self.n + SR * 4, np.float32)  # vai pro reverb

    def poe(self, sinal, t, ganho=1.0, pan=0.0, rev=0.2):
        i = int(t * SR)
        if i >= len(self.L):
            return
        m = min(len(sinal), len(self.L) - i)
        s = sinal[:m] * ganho
        self.L[i:i + m] += s * np.sqrt(0.5 * (1 - pan))
        self.R[i:i + m] += s * np.sqrt(0.5 * (1 + pan))
        self.envio[i:i + m] += s * rev

    def mixa(self, tamanho_rev=2.2, volume=0.8):
        # reverb: convolução com ruído que decai (diferente em cada lado = espaço estéreo)
        nir = int(tamanho_rev * SR)
        t = np.arange(nir) / SR
        dec = np.exp(-t * 6.9 / tamanho_rev)
        irL = (rng.standard_normal(nir) * dec).astype(np.float32)
        irR = (rng.standard_normal(nir) * dec).astype(np.float32)
        irL[:int(0.012 * SR)] = 0
        irR[:int(0.017 * SR)] = 0
        irL = passa_baixa(irL, 5000)
        irR = passa_baixa(irR, 5000)
        tot = len(self.envio) + nir
        E = np.fft.rfft(passa_alta(self.envio, 200), tot)
        rL = np.fft.irfft(E * np.fft.rfft(irL, tot), tot)[:len(self.envio)]
        rR = np.fft.irfft(E * np.fft.rfft(irR, tot), tot)[:len(self.envio)]
        k = 0.11 / (np.abs(irL).sum() ** 0.5 + 1e-9) * 20
        L = self.L + rL * k
        R = self.R + rR * k
        # loop sem emenda: a cauda depois do fim volta pro começo
        cauda = len(L) - self.n
        L[:cauda] += L[self.n:]
        R[:cauda] += R[self.n:]
        L, R = L[:self.n], R[:self.n]
        est = np.stack([L, R], 1)
        est = np.tanh(est * 1.1) # cola a mistura
        pico = np.abs(est).max() + 1e-9
        return (est / pico * volume).astype(np.float32)

# ---------- instrumentos ----------
def t_(d):
    return np.arange(int(d * SR)) / SR

def bumbo(forte=1.0):
    t = t_(0.45)
    f = 45 + 110 * np.exp(-t * 28)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)
    s[:int(0.004 * SR)] += rng.standard_normal(int(0.004 * SR)) * 0.4
    return (s * forte).astype(np.float32)

def caixa(forte=1.0):
    t = t_(0.3)
    corpo = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 22)
    ru = passa_alta(rng.standard_normal(len(t)).astype(np.float32), 1500) * np.exp(-t * 16)
    return ((corpo * 0.6 + ru * 0.7) * forte).astype(np.float32)

def chimbal(aberto=False, forte=1.0):
    d = 0.32 if aberto else 0.06
    t = t_(d)
    ru = passa_alta(rng.standard_normal(len(t)).astype(np.float32), 7000)
    return (ru * np.exp(-t * (9 if aberto else 60)) * 0.5 * forte).astype(np.float32)

def prato(forte=1.0):
    t = t_(2.0)
    ru = passa_alta(rng.standard_normal(len(t)).astype(np.float32), 4500)
    return (ru * np.exp(-t * 2.2) * 0.45 * forte).astype(np.float32)

def tambor(freq=90, forte=1.0):  # tímpano / tom
    t = t_(0.9)
    f = freq * (1 + 0.5 * np.exp(-t * 18))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 4.5)
    s += np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR) * np.exp(-t * 7) * 0.3
    ru = passa_baixa(rng.standard_normal(len(t)).astype(np.float32), 900) * np.exp(-t * 20) * 0.3
    return ((s + ru) * forte).astype(np.float32)

def chocalho(forte=1.0):
    t = t_(0.09)
    ru = passa_alta(rng.standard_normal(len(t)).astype(np.float32), 5000)
    e = np.sin(np.linspace(0, np.pi, len(t))) ** 2
    return (ru * e * 0.3 * forte).astype(np.float32)

def serra_detune(m, d, vozes=3, detune=0.12):
    t = t_(d)
    s = np.zeros(len(t), np.float32)
    for k in range(vozes):
        off = (k - (vozes - 1) / 2) * detune
        f = 440.0 * 2 ** ((m + off - 69) / 12)
        fase = rng.uniform(0, 1)
        s += (((f * t + fase) % 1.0) * 2 - 1)
    return s / vozes

def pad(ms, d, corte=1800, a=0.6, r=0.8):
    s = sum(serra_detune(m, d + r, 5, 0.14) for m in ms) / len(ms)
    s = passa_baixa(s, corte)
    return s * env_adsr(len(s), a, 0.3, 0.85, r)

def cordas(ms, d, corte=2600, a=0.15, r=0.5):
    s = sum(serra_detune(m, d + r, 4, 0.08) for m in ms) / len(ms)
    t = t_(d + r)
    s = s * (1 + 0.04 * np.sin(2 * np.pi * 5.5 * t))
    s = passa_baixa(s, corte)
    return s * env_adsr(len(s), a, 0.2, 0.9, r)

def baixo(m, d, corte=600, saturar=1.5):
    t = t_(d + 0.05)
    f = 440.0 * 2 ** ((m - 69) / 12)
    s = ((f * t) % 1.0) * 2 - 1
    s = 0.6 * s + 0.6 * np.sin(2 * np.pi * f * t)
    s = passa_baixa(s.astype(np.float32), corte, q=0.6)
    s = np.tanh(s * saturar)
    return s * env_adsr(len(s), 0.004, 0.12, 0.7, 0.05)

def dedilhado(m, d=1.2, brilho=1.0):  # pluck (harpa/violão): harmônicos que somem do agudo pro grave
    t = t_(d)
    f = 440.0 * 2 ** ((m - 69) / 12)
    s = np.zeros(len(t))
    for h in range(1, 9):
        s += (1 / h ** (1.3 / brilho)) * np.sin(2 * np.pi * f * h * t) * np.exp(-t * (2.5 + h * 1.6))
    s *= env_adsr(len(t), 0.002, 0.0, 1.0, 0.05)
    return s.astype(np.float32)

def sino(m, d=2.0):
    t = t_(d)
    f = 440.0 * 2 ** ((m - 69) / 12)
    s = np.zeros(len(t))
    for mult, a, dec in [(1, 1, 1.4), (2.0, .4, 2.5), (3.01, .25, 3.5), (4.2, .12, 5), (5.4, .08, 7)]:
        s += a * np.sin(2 * np.pi * f * mult * t) * np.exp(-t * dec)
    s *= env_adsr(len(t), 0.002, 0.0, 1.0, 0.1)
    return (s * 0.5).astype(np.float32)

def flauta(m, d, vib=0.18):
    t = t_(d + 0.12)
    f = 440.0 * 2 ** ((m - 69) / 12)
    v = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t * 3, 0, 1)
    fase = 2 * np.pi * np.cumsum(f * v) / SR
    s = np.sin(fase) + 0.25 * np.sin(2 * fase) + 0.08 * np.sin(3 * fase)
    sopro = passa_baixa(rng.standard_normal(len(t)).astype(np.float32), 3000) * 0.04
    return ((s + sopro) * env_adsr(len(t), 0.06, 0.1, 0.85, 0.12)).astype(np.float32)

def metais(m, d, corte=2200):  # trompa/metal heróico
    t = t_(d + 0.1)
    f = 440.0 * 2 ** ((m - 69) / 12)
    fase = 2 * np.pi * np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 5 * t))) / SR
    s = sum((1 / k) * np.sin(k * fase) for k in range(1, 10))
    e = env_adsr(len(t), 0.07, 0.15, 0.8, 0.12)
    s = passa_baixa((s * e).astype(np.float32), corte * 1.0)
    return np.tanh(s * 1.4).astype(np.float32)

def lead_quadrado(m, d, corte=4500):
    t = t_(d + 0.05)
    f = 440.0 * 2 ** ((m - 69) / 12)
    v = 1 + 0.005 * np.sin(2 * np.pi * 6 * t) * np.clip(t * 4 - 0.3, 0, 1)
    fase = np.cumsum(f * v) / SR
    s = np.where((fase % 1.0) < 0.5, 1.0, -1.0) * 0.5 + (((fase * 1.003) % 1.0) * 2 - 1) * 0.3
    s = passa_baixa(s.astype(np.float32), corte)
    return s * env_adsr(len(s), 0.01, 0.1, 0.75, 0.05)

def eco(sinal, atraso, ganho=0.35, vezes=3):
    out = np.concatenate([sinal, np.zeros(int(atraso * SR * vezes) + 1, np.float32)])
    for k in range(1, vezes + 1):
        d = int(atraso * SR * k)
        out[d:d + len(sinal)] += sinal * ganho ** k
    return out

# ---------- melodia: "C5:1" = nota C5 por 1 tempo; "-:1" = pausa ----------
def toca_melodia(fx, notas, inicio, batida, instrumento, ganho, pan=0.0, rev=0.3, transp=0, eco_t=None):
    t = inicio
    for item in notas.split():
        n, dur = item.split(':')
        dur = float(dur)
        if n != '-':
            s = instrumento(midi(n) + transp, dur * batida * 0.95)
            if eco_t:
                s = eco(s, eco_t, 0.28, 2)
            fx.poe(s, t, ganho, pan, rev)
        t += dur * batida
    return t

ALVO_LUFS = {'exploracao': -18.0, 'menu_tema': -16.0, 'combate': -15.0, 'chefe_final': -14.0}

def salva(nome, est):
    caminho = os.path.join(OUT, nome + '.ogg')
    bruto = est.tobytes()
    med = subprocess.run(['ffmpeg', '-v', 'info', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-af', 'ebur128', '-f', 'null', '-'],
                         input=bruto, capture_output=True).stderr.decode()
    lufs = float([l for l in med.splitlines() if l.strip().startswith('I:')][-1].split()[1])
    ganho = ALVO_LUFS.get(nome, -16.0) - lufs
    subprocess.run(['ffmpeg', '-v', 'quiet', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-',
                    '-af', 'volume=%.2fdB,alimiter=limit=0.85:level=false' % ganho,
                    '-c:a', 'libvorbis', '-q:a', '6', caminho], input=bruto, check=True)
    print('%-12s %5.1fs  %.1f LUFS -> %.1f' % (nome, len(est) / SR, lufs, ALVO_LUFS.get(nome, -16.0)))

# =====================================================================
# MENU — "Tema dos Scary Boys": aventura heróica em Ré menor, 96 bpm, 32 compassos
# =====================================================================
def menu_tema():
    bpm = 96
    b = 60 / bpm
    comp = 4 * b
    C = 36
    fx = Faixa(C * comp)
    prog = [('D', 'm'), ('Bb', 'M'), ('F', 'M'), ('C', 'M'), ('D', 'm'), ('Bb', 'M'), ('G', 'm'), ('A', 'M')]
    def secao_de(c):
        return 0 if c < 4 else (1 if c < 20 else (2 if c < 28 else 3))
    for c in range(C):
        raiz, tipo = prog[c % 8]
        t0 = c * comp
        ac = acorde(raiz, tipo, 3)
        secao = secao_de(c)
        fx.poe(pad([m + 12 for m in ac], comp, 1800 if secao == 0 else 2600), t0, 0.2, 0.0, 0.5)
        arp = [ac[0] + 12, ac[1] + 12, ac[2] + 12, ac[1] + 24, ac[2] + 12, ac[1] + 12, ac[0] + 24, ac[2] + 12]
        for k, m in enumerate(arp):
            fx.poe(dedilhado(m + 12, 1.0, 1.3), t0 + k * b / 2, 0.15 if secao else 0.2, -0.35 + 0.1 * (k % 3), 0.35)
        if secao >= 1:
            fx.poe(baixo(ac[0] - 12, comp * 0.48), t0, 0.3)
            fx.poe(baixo(ac[0] - 12, comp * 0.24), t0 + 2.5 * b, 0.26)
            fx.poe(baixo(ac[0] - 12, comp * 0.24), t0 + 3 * b, 0.26)
            fx.poe(cordas([m + 12 for m in ac], comp * 0.95, 3200), t0, 0.1, 0.3, 0.45)
        if secao in (1, 3) and c >= 8:
            for k in range(4):
                fx.poe(bumbo(0.9), t0 + k * b, 0.5 if k in (0, 2) else 0.32, 0, 0.05)
                fx.poe(chimbal(False, 0.8), t0 + k * b + b / 2, 0.28, 0.3, 0.05)
            fx.poe(caixa(), t0 + b, 0.38, 0.05, 0.15)
            fx.poe(caixa(), t0 + 3 * b, 0.38, 0.05, 0.15)
        if secao == 2:
            fx.poe(tambor(73), t0, 0.55, -0.2, 0.3)
            fx.poe(tambor(73), t0 + 2.5 * b, 0.35, -0.2, 0.3)
            fx.poe(tambor(98), t0 + 3 * b, 0.4, 0.2, 0.3)
        if c in (4, 12, 20, 28):
            fx.poe(prato(), t0, 0.32, 0.4, 0.3)
    tema = ('D5:1.5 E5:0.5 F5:1 A5:1 G5:1.5 F5:0.5 E5:1 D5:1 C5:1.5 D5:0.5 E5:1 F5:1 E5:3 -:1 '
            'D5:1.5 E5:0.5 F5:1 A5:1 Bb5:1.5 A5:0.5 G5:1 F5:1 G5:1 F5:1 E5:1 D5:1 C#5:3 -:1')
    toca_melodia(fx, tema, 4 * comp, b, flauta, 0.3, -0.1, 0.4, eco_t=b * 0.75)
    toca_melodia(fx, tema, 12 * comp, b, flauta, 0.28, -0.1, 0.4)
    toca_melodia(fx, tema, 12 * comp, b, lambda m, d: cordas([m], d, 3400, 0.06, 0.25), 0.18, 0.25, 0.35, transp=-12)
    ponte = ('A4:2 F4:1 G4:1 A4:2 Bb4:1 C5:1 D5:3 C5:1 Bb4:2 A4:2 '
             'G4:2 F4:1 G4:1 A4:2 Bb4:1 C5:1 D5:4 C#5:4')
    toca_melodia(fx, ponte, 20 * comp, b, lambda m, d: cordas([m], d, 3600, 0.08, 0.3), 0.32, 0.15, 0.4)
    toca_melodia(fx, tema, 28 * comp, b, lambda m, d: metais(m, d, 3200), 0.28, 0.1, 0.35)
    toca_melodia(fx, tema, 28 * comp, b, flauta, 0.14, -0.2, 0.45, transp=12)
    return fx.mixa(2.6, 0.82)

# =====================================================================
# EXPLORAÇÃO — tranquila, Fá lídio, 76 bpm, 24 compassos
# =====================================================================
def exploracao():
    bpm = 76
    b = 60 / bpm
    comp = 4 * b
    C = 32
    fx = Faixa(C * comp)
    prog = [('F', 'M7'), ('G', 'M'), ('A', 'm7'), ('C', 'add9'), ('F', 'M7'), ('G', 'M'), ('E', 'm'), ('A', 'm7')]
    for c in range(C):
        raiz, tipo = prog[c % 8]
        t0 = c * comp
        ac = acorde(raiz, tipo, 3)
        fx.poe(pad([m + 12 for m in ac], comp, 1400, 1.2, 1.4), t0, 0.12, 0.0, 0.6)
        fx.poe(baixo(ac[0] - 12, comp * 0.9, 380, 1.0), t0, 0.18, 0, 0.1)
        padrao = [0, 2, 1, 3, 2, 1] if len(ac) > 3 else [0, 2, 1, 2, 1, 2]
        for k in range(6):
            m = ac[padrao[k] % len(ac)] + 24 + (12 if k == 3 else 0)
            fx.poe(dedilhado(m, 1.6, 1.2), t0 + [0, 1, 1.5, 2, 3, 3.5][k] * b, 0.14, -0.2 + 0.08 * k, 0.45)
        if 8 <= c < 28:
            for k in range(8):
                fx.poe(chocalho(0.7 if k % 2 else 1.0), t0 + k * b / 2, 0.1, 0.45, 0.2)
            fx.poe(tambor(110, 0.6), t0, 0.18, -0.3, 0.4)
    mel = ('-:4 C6:2 A5:1 G5:1 A5:3 -:1 E5:2 G5:1 A5:1 C6:2 B5:2 -:4 '
           'C6:2 A5:1 G5:1 A5:2 B5:1 C6:1 D6:3 C6:1 B5:2 G5:2 A5:4 -:4')
    toca_melodia(fx, mel, 8 * comp, b, sino, 0.22, 0.25, 0.55, eco_t=b * 0.66)
    toca_melodia(fx, mel, 20 * comp, b, flauta, 0.16, -0.25, 0.5, transp=-12)
    return fx.mixa(3.0, 0.7)

# =====================================================================
# COMBATE — Mi menor, 140 bpm, 32 compassos, bateria pesada e riff
# =====================================================================
def combate():
    bpm = 140
    b = 60 / bpm
    comp = 4 * b
    C = 32
    fx = Faixa(C * comp)
    prog = [('E', 'm'), ('E', 'm'), ('C', 'M'), ('D', 'M'), ('E', 'm'), ('G', 'M'), ('A', 'm'), ('B', 'M')]
    for c in range(C):
        raiz, tipo = prog[c % 8]
        t0 = c * comp
        ac = acorde(raiz, tipo, 3)
        secao = c // 8
        # baixo galopando em colcheias
        for k in range(8):
            m = ac[0] - 12 + (12 if k in (3, 7) and secao % 2 else 0)
            fx.poe(baixo(m, b * 0.45, 900 if secao >= 2 else 650, 2.2), t0 + k * b / 2, 0.3, 0, 0.03)
        # bateria
        for k in range(4):
            if c in (20, 21) and k in (1, 3):  # respiro: meio compasso sem bumbo
                continue
            fx.poe(bumbo(1.0), t0 + k * b, 0.55, 0, 0.03)
            if secao >= 1 and k in (1, 3):
                fx.poe(bumbo(0.7), t0 + k * b + b * 0.75, 0.35, 0, 0.03)
        fx.poe(caixa(1.0), t0 + b, 0.5, 0.05, 0.18)
        fx.poe(caixa(1.0), t0 + 3 * b, 0.5, 0.05, 0.18)
        for k in range(16 if secao >= 1 else 8):
            passo = b / 4 if secao >= 1 else b / 2
            fx.poe(chimbal(k % 8 == 6, 1.0 if k % 2 == 0 else 0.6), t0 + k * passo, 0.14, 0.35, 0.03)
        if c % 8 == 7:  # virada
            for k in range(4):
                fx.poe(tambor(130 - k * 18, 0.9), t0 + 3 * b + k * b / 4, 0.4, -0.3 + k * 0.2, 0.2)
        if c % 8 == 0:
            fx.poe(prato(), t0, 0.4, -0.4, 0.25)
        # acordes em stab (cordas curtas)
        for k in [0, 1.5, 3]:
            fx.poe(cordas([m + 12 for m in ac], b * 0.4, 3200, 0.01, 0.12), t0 + k * b, 0.14, 0.3, 0.25)
        if secao >= 2:
            fx.poe(pad([m + 12 for m in ac], comp, 2600, 0.3, 0.4), t0, 0.1, -0.2, 0.35)
    riff = ('E5:0.5 E5:0.5 G5:0.5 E5:0.5 A5:0.5 E5:0.5 B5:1 A5:0.5 G5:0.5 F#5:0.5 G5:0.5 E5:2 '
            'E5:0.5 E5:0.5 G5:0.5 E5:0.5 A5:0.5 B5:0.5 C6:1 B5:0.5 A5:0.5 G5:0.5 A5:0.5 B5:2 ')
    for inicio in (4, 24):
        toca_melodia(fx, riff * 2, inicio * comp, b, lead_quadrado, 0.18, -0.15, 0.25, eco_t=b * 0.75)
    hero = 'B4:2 E5:2 G5:2 F#5:1 E5:1 D5:2 E5:2 C5:4 B4:2 E5:2 G5:2 A5:1 B5:1 A5:3 G5:1 F#5:4'
    toca_melodia(fx, hero, 16 * comp, b, metais, 0.26, 0.15, 0.3)
    toca_melodia(fx, hero, 24 * comp, b, metais, 0.2, 0.25, 0.3, transp=-12)
    return fx.mixa(1.6, 0.85)

# =====================================================================
# CHEFE — Mi frígio, 152 bpm, 24 compassos, tímpanos e coro de metais
# =====================================================================
def chefe():
    bpm = 152
    b = 60 / bpm
    comp = 4 * b
    C = 32
    fx = Faixa(C * comp)
    prog = [('E', 'm'), ('F', 'M'), ('E', 'm'), ('D', 'm'), ('E', 'm'), ('F', 'M'), ('G', 'm'), ('F', 'M')]
    prog_b = [('A', 'm'), ('F', 'M'), ('A', 'm'), ('Bb', 'M'), ('C', 'M'), ('Bb', 'M'), ('A', 'm'), ('F', 'M')]
    for c in range(C):
        secao = c // 8
        raiz, tipo = (prog_b if secao == 3 else prog)[c % 8]
        t0 = c * comp
        ac = acorde(raiz, tipo, 3)
        quebra = secao == 3 and c < 28  # seção B começa só com tímpano, coro e cordas
        if not quebra:
            for k in range(8):
                fx.poe(baixo(ac[0] - 12, b * 0.42, 1100, 3.0), t0 + k * b / 2, 0.22, 0, 0.03)
            for k in range(4):
                fx.poe(bumbo(1.1), t0 + k * b, 0.55, 0, 0.03)
                fx.poe(bumbo(0.8), t0 + k * b + b / 2, 0.2 if secao >= 1 else 0.0, 0, 0.03)
            fx.poe(caixa(1.1), t0 + b, 0.5, 0, 0.2)
            fx.poe(caixa(1.1), t0 + 3 * b, 0.5, 0, 0.2)
            for k in range(8):
                fx.poe(chimbal(False, 0.9), t0 + k * b / 2 + b / 4, 0.2, 0.4, 0.03)
        fx.poe(tambor(62, 1.2), t0, 0.45, -0.25, 0.35)
        fx.poe(tambor(62, 1.0), t0 + 1.5 * b, 0.32, -0.25, 0.35)
        fx.poe(tambor(82, 1.0), t0 + 2.5 * b, 0.36, 0.25, 0.35)
        if quebra:
            fx.poe(tambor(110, 0.9), t0 + 3 * b, 0.3, 0.3, 0.35)
            fx.poe(tambor(98, 0.9), t0 + 3.5 * b, 0.3, -0.3, 0.35)
        fx.poe(passa_alta(cordas([m + 12 for m in ac] + [ac[0] + 24], comp, 3600, 0.05, 0.3), 150), t0, 0.16, 0.2, 0.4)
        if c % 4 == 0:
            fx.poe(prato(1.2), t0, 0.36, 0.4, 0.3)
    metal_claro = lambda m, d: passa_alta(metais(m, d, 3500), 150)
    coro = 'E4:3 F4:1 E4:2 D4:2 E4:3 G4:1 F4:4 E4:3 F4:1 G4:2 A4:2 Bb4:3 A4:1 G4:2 F4:2'
    for inicio in (8, 16):
        toca_melodia(fx, coro, inicio * comp, b, metal_claro, 0.3, 0.0, 0.35)
        toca_melodia(fx, coro, inicio * comp, b, lambda m, d: cordas([m], d, 4500, 0.03, 0.2), 0.12, -0.3, 0.4, transp=12)
    corrida = ' '.join(['E5:0.25 F5:0.25 G5:0.25 F5:0.25'] * 8)
    toca_melodia(fx, corrida + ' ' + corrida, 16 * comp, b, lambda m, d: cordas([m], d, 4000, 0.005, 0.05), 0.12, 0.35, 0.2)
    coro_b = 'A4:4 C5:2 B4:2 A4:4 F4:4 A4:4 C5:2 D5:2 E5:6 -:2'  # 8 compassos, cabe na seção B
    toca_melodia(fx, coro_b, 24 * comp, b, metal_claro, 0.3, 0.1, 0.4)
    toca_melodia(fx, coro_b, 24 * comp, b, flauta, 0.12, -0.2, 0.45, transp=12)
    return fx.mixa(1.8, 0.7)

FAIXAS = {'menu_tema': menu_tema, 'exploracao': exploracao, 'combate': combate, 'chefe_final': chefe}
for nome, f in FAIXAS.items():
    if SO and nome not in SO:
        continue
    salva(nome, f())
