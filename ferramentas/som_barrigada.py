## Som da Barrigada do Devorador (sintetizado, nada baixado): grunhido de esforço, impulso,
## TAPA de barriga no impacto, baque grave no chão e a pança balançando no fim.
## Uso: python3 ferramentas/som_barrigada.py jogo/assets/sons/barrigada.ogg
import numpy as np, subprocess, sys
SR = 44100
rng = np.random.default_rng(7)
def t(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def band(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); X[(f < lo) | (f > hi)] = 0; return np.fft.irfft(X, len(x))
def dec(n, k): return np.exp(-np.arange(n) / SR * k)
def att(n, a):
    e = np.ones(n); m = min(n, int(SR * a)); e[:m] = np.linspace(0, 1, m); return e
def place(buf, x, at):
    # pontas suaves (1 ms de entrada, 30 ms de saída): sem estalos de corte
    x = np.array(x, dtype=float)
    a = min(len(x), int(SR * 0.001)); r = min(len(x), int(SR * 0.03))
    x[:a] *= np.linspace(0, 1, a); x[len(x) - r:] *= np.linspace(1, 0, r)
    i = int(SR * at); buf[i:i + len(x)] += x[:len(buf) - i]

D = 1.05
y = np.zeros(int(SR * D))

# 1) grunhido "HUP!" (voz grave e boba): dente de serra com vibrato, filtrado em formantes de "u"
d = 0.15; tt = t(d)
f0 = np.linspace(150, 115, len(tt)) * (1 + 0.03 * np.sin(2 * np.pi * 6 * tt))
saw = 2 * ((np.cumsum(f0) / SR) % 1) - 1
voz = band(saw, 80, 420) * 1.0 + band(saw, 600, 900) * 0.35
voz *= att(len(tt), 0.02) * np.sin(np.linspace(0, np.pi, len(tt))) ** 0.6
place(y, voz * 0.55, 0.0)

# 2) impulso: woosh de ar subindo (ruído em faixa que sobe)
d = 0.2; n = int(SR * d)
w = np.zeros(n)
for k, (lo, hi) in enumerate([(250, 700), (400, 1100), (600, 1600), (800, 2200)]):
    seg = band(noise(d), lo, hi) * np.clip(1 - abs(np.linspace(-1, 1, n) - (k / 3 * 1.6 - 0.8)) * 1.4, 0, 1)
    w += seg
w *= np.sin(np.linspace(0, np.pi, n)) ** 1.5
place(y, w * 0.4, 0.05)

IMP = 0.22 # o tapa cai no meio da investida (0,3 s)
# 3) TAPA de barriga: estalo carnudo bem curto + "plaft" médio
tapa = band(noise(0.06), 500, 5000) * dec(int(SR * 0.06), 75)
plaft = band(noise(0.12), 180, 1400) * dec(int(SR * 0.12), 30)
place(y, tapa, IMP)
place(y, plaft * 0.8, IMP)

# 4) baque grave no chão (sub que despenca) + poeira/ronco
dd = 0.6; tt = t(dd)
fb = 95 * np.exp(-tt * 3.2) + 38
baque = np.sin(2 * np.pi * np.cumsum(fb) / SR) * dec(len(tt), 6.5)
place(y, baque * 1.3, IMP + 0.005)
ronco = band(noise(0.7), 30, 220) * dec(int(SR * 0.7), 5)
place(y, ronco * 0.6, IMP + 0.01)

# 5) a pança balança: "blob-blob-blob" (tom grave com o volume e o tom pulsando, cada vez mais fraco)
dd = 0.7; tt = t(dd)
wob = np.sin(2 * np.pi * 10 * tt)
fj = 110 + 28 * wob
jig = np.sin(2 * np.pi * np.cumsum(fj) / SR) * (0.55 + 0.45 * wob) * dec(len(tt), 4.2) * att(len(tt), 0.03)
place(y, jig * 0.55, IMP + 0.09)
# segundo tapinha menor (a barriga quica)
place(y, band(noise(0.05), 400, 3500) * dec(int(SR * 0.05), 90) * 0.4, IMP + 0.2)
place(y, band(noise(0.08), 200, 1200) * dec(int(SR * 0.08), 40) * 0.3, IMP + 0.2)

# acabamento: saturação suave e fade final
y = np.tanh(y * 1.6)
y[-int(SR * 0.08):] *= np.linspace(1, 0, int(SR * 0.08))
y = y / (np.max(np.abs(y)) + 1e-9) * 0.85
raw = (y * 32767).astype(np.int16).tobytes()
subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-f', 's16le', '-ar', str(SR), '-ac', '1', '-i', '-',
                '-c:a', 'libvorbis', '-q:a', '5', sys.argv[1]], input=raw, check=True)
print('ok', sys.argv[1], '%.2f s' % D)
