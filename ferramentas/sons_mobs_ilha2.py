#!/usr/bin/env python3
## Sons de cada ação dos monstros da Ilha do Rascunho (Ilha 2), Ato 1.
## NÃO mexe em nenhum som que já existe: só cria jogo/assets/sons/mob_<monstro>_<ação>.ogg.
## Ações: passo, alerta, prep (preparo), golpe, especial (o ataque próprio), dano, morte.
## Usa as mesmas ferramentas do sons_habilidades.py (amostras CC0 da Kenney + síntese).
## Uso: python3 ferramentas/sons_mobs_ilha2.py <pasta com os pacotes da Kenney> jogo/assets/sons
import sys, os
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(AQUI, 'sons_habilidades.py'), encoding='utf-8').read()
_ini = _src.index('# ---------- amostras ----------')
_fim = _src.index('# ---------- timbre de cada herói ----------')
SR = 44100
KDIR, OUT = sys.argv[1], sys.argv[2]
import glob, subprocess
exec(_src[_ini:_fim])
exec(_src[_src.index('def finaliza(s):'):_src.index('lista = [l.rstrip')])

def vazio(d):
    return np.zeros(int(d * SR), np.float32)

def lapis(rng, dur=0.35, p=1.0):  # risco de lápis no papel
    s = ruido_filtrado(dur, 2500 * p, 9000, rng)
    t = t_(len(s) / SR)
    return s * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * t) ** 2)

def papel(rng, p=1.0):
    return amostra('book_flip', rng, p)

def squish(rng, p=1.0):
    return amostra('slime', rng, p)

R = {}
def receita(m, a):
    def deco(f):
        R[(m, a)] = f
        return f
    return deco

# ---------- Rascunho (papel e grafite) ----------
@receita('rascunho', 'passo')
def _(rng): return mistura(vazio(0.25), amostra('footstep_carpet', rng, 1.3) * 0.5, 0) + mistura(vazio(0.25), lapis(rng, 0.12) * 0.3, 0.02)
@receita('rascunho', 'alerta')
def _(rng): o = vazio(0.6); mistura(o, papel(rng, 0.8), 0); mistura(o, seno_varre(500, 260, 0.45, 'serra') * 0.35, 0.05); return o
@receita('rascunho', 'prep')
def _(rng): return lapis(rng, 0.35, 0.8)
@receita('rascunho', 'golpe')
def _(rng): o = vazio(0.4); mistura(o, sopro(0.18, rng, 900, 4000) * 0.6, 0); mistura(o, amostra('impact_soft_medium', rng, 1.2), 0.1); return o
@receita('rascunho', 'dano')
def _(rng): o = vazio(0.3); mistura(o, papel(rng, 1.4), 0); mistura(o, lapis(rng, 0.1) * 0.5, 0); return o
@receita('rascunho', 'morte')
def _(rng): o = vazio(0.9); mistura(o, lapis(rng, 0.6, 1.2), 0); mistura(o, papel(rng, 0.7), 0.1); mistura(o, reverso(sino(880, 0.5)) * 0.3, 0.3); return o

# ---------- Borracha Rolante (borracha macia, quique) ----------
@receita('borracha', 'passo')
def _(rng): return amostra('impact_soft_medium', rng, 0.9) * 0.6
@receita('borracha', 'alerta')
def _(rng): o = vazio(0.6); mistura(o, boing(180, 0.5, rng), 0); return o
@receita('borracha', 'prep')
def _(rng): o = vazio(0.8); mistura(o, ruido_filtrado(0.7, 200, 1400, rng, sobe=True) * 0.6, 0); mistura(o, seno_varre(90, 220, 0.7) * 0.5, 0); return o
@receita('borracha', 'especial')  # rolando
def _(rng):
    o = vazio(0.7)
    for i in range(5):
        mistura(o, amostra('impact_soft_heavy', rng, 0.8 + i * 0.05) * 0.5, i * 0.12)
    mistura(o, ruido_filtrado(0.7, 80, 600, rng) * 0.5, 0)
    return o
@receita('borracha', 'golpe')
def _(rng): o = vazio(0.5); mistura(o, amostra('impact_soft_heavy', rng, 0.8), 0); mistura(o, boing(140, 0.35, rng) * 0.6, 0.03); return o
@receita('borracha', 'apagar')  # apagou o escudo/buffs do herói
def _(rng): o = vazio(0.7); mistura(o, ruido_filtrado(0.5, 1500, 7000, rng) * 0.7, 0); mistura(o, seno_varre(1200, 300, 0.5, 'quadrada') * 0.25, 0.05); return o
@receita('borracha', 'dano')
def _(rng): return boing(260, 0.25, rng)
@receita('borracha', 'morte')
def _(rng): o = vazio(1.0); mistura(o, boing(120, 0.6, rng), 0); mistura(o, amostra('impact_soft_heavy', rng, 0.6), 0.25); mistura(o, ruido_filtrado(0.4, 2000, 6000, rng) * 0.4, 0.4); return o

# ---------- Pincel Seco (madeira e cerdas secas) ----------
@receita('pincel_seco', 'passo')
def _(rng): o = vazio(0.25); mistura(o, amostra('impact_wood_light', rng, 1.3) * 0.5, 0); mistura(o, ruido_filtrado(0.12, 3000, 8000, rng) * 0.2, 0.01); return o
@receita('pincel_seco', 'alerta')
def _(rng): o = vazio(0.6); mistura(o, amostra('creak', rng, 1.1), 0); return o
@receita('pincel_seco', 'prep')
def _(rng): return sopro(0.45, rng, 300, 1800) * 0.6
@receita('pincel_seco', 'golpe')
def _(rng): o = vazio(0.55); mistura(o, sopro(0.3, rng, 600, 5000), 0); mistura(o, ruido_filtrado(0.3, 2500, 9000, rng) * 0.6, 0.12); mistura(o, squish(rng, 0.8) * 0.4, 0.15); return o
@receita('pincel_seco', 'tinta')  # mancha de tinta cinza no chão
def _(rng): return squish(rng, 0.7) * 0.5
@receita('pincel_seco', 'dano')
def _(rng): return amostra('impact_wood_medium', rng, 1.2)
@receita('pincel_seco', 'morte')
def _(rng): o = vazio(0.9); mistura(o, amostra('impact_wood_heavy', rng, 0.9), 0); mistura(o, ruido_filtrado(0.5, 3000, 9000, rng) * 0.5, 0.05); mistura(o, amostra('impact_wood_light', rng, 1.0), 0.35); return o

# ---------- Moldura Vazia (madeira dourada, boca de quadro) ----------
@receita('moldura', 'passo')
def _(rng): return amostra('impact_plank_medium', rng, 1.25) * 0.45
@receita('moldura', 'alerta')
def _(rng): o = vazio(0.8); mistura(o, amostra('creak', rng, 0.8), 0); mistura(o, seno_varre(160, 90, 0.5, 'serra') * 0.4, 0.15); return o
@receita('moldura', 'revela')
def _(rng): o = vazio(0.9); mistura(o, amostra('door_open', rng, 1.2), 0); mistura(o, amostra('impact_wood_heavy', rng, 0.9), 0.12); mistura(o, seno_varre(300, 70, 0.6, 'serra') * 0.5, 0.15); return o
@receita('moldura', 'prep')
def _(rng): return amostra('creak', rng, 1.3)
@receita('moldura', 'especial')  # emoldurar (prende o herói)
def _(rng): o = vazio(0.8); mistura(o, sopro(0.25, rng, 400, 2000) * 0.6, 0); mistura(o, amostra('door_close', rng, 0.9), 0.18); mistura(o, sino(660, 0.5) * 0.25, 0.22); return o
@receita('moldura', 'golpe')
def _(rng): o = vazio(0.5); mistura(o, amostra('impact_wood_heavy', rng, 1.1), 0); mistura(o, amostra('chop', rng, 1.0) * 0.5, 0.03); return o
@receita('moldura', 'dano')
def _(rng): return amostra('impact_wood_medium', rng, 1.0)
@receita('moldura', 'morte')
def _(rng): o = vazio(1.0); mistura(o, amostra('impact_wood_heavy', rng, 0.8), 0); mistura(o, amostra('impact_glass_medium', rng, 1.0) * 0.6, 0.08); mistura(o, amostra('impact_plank_medium', rng, 0.9), 0.4); return o

# ---------- Respingo (gota de tinta) ----------
@receita('respingo', 'passo')
def _(rng): return squish(rng, 1.4) * 0.4
@receita('respingo', 'alerta')
def _(rng): o = vazio(0.5); mistura(o, boing(420, 0.35, rng) * 0.7, 0); mistura(o, squish(rng, 1.3) * 0.5, 0.05); return o
@receita('respingo', 'prep')
def _(rng): o = vazio(0.6); mistura(o, seno_varre(200, 700, 0.5) * 0.5, 0); mistura(o, squish(rng, 0.9) * 0.4, 0.1); return o
@receita('respingo', 'especial')  # pouso com poça
def _(rng): o = vazio(0.9); mistura(o, squish(rng, 0.6), 0); mistura(o, amostra('impact_soft_heavy', rng, 0.8) * 0.7, 0); mistura(o, squish(rng, 1.2) * 0.5, 0.15); return o
@receita('respingo', 'golpe')
def _(rng): o = vazio(0.4); mistura(o, squish(rng, 1.0), 0); mistura(o, amostra('impact_soft_medium', rng, 1.1) * 0.6, 0.02); return o
@receita('respingo', 'dano')
def _(rng): return squish(rng, 1.5)
@receita('respingo', 'morte')
def _(rng): o = vazio(0.9); mistura(o, squish(rng, 0.5), 0); mistura(o, squish(rng, 0.8) * 0.7, 0.12); mistura(o, seno_varre(600, 120, 0.5) * 0.3, 0.1); return o

# ---------- Cópia Torta (xerox, eco eletrônico) ----------
@receita('copia_torta', 'passo')
def _(rng): o = vazio(0.3); mistura(o, amostra('footstep_concrete', rng, 1.0) * 0.45, 0); mistura(o, amostra('footstep_concrete', rng, 1.06) * 0.25, 0.06); return o
@receita('copia_torta', 'alerta')
def _(rng): o = vazio(0.8); mistura(o, eco(amostra('computer_noise', rng, 1.1) * 0.5, 0.08, 0.5, 3), 0); return o
@receita('copia_torta', 'prep')
def _(rng): return ruido_filtrado(0.45, 600, 3000, rng, sobe=True) * 0.5 + 0 * vazio(0.45)
@receita('copia_torta', 'copiou')  # guardou o golpe
def _(rng): o = vazio(0.7); mistura(o, seno_varre(300, 1400, 0.3, 'quadrada') * 0.3, 0); mistura(o, ruido_filtrado(0.35, 800, 5000, rng) * 0.5, 0.1); mistura(o, sino(988, 0.3) * 0.3, 0.3); return o
@receita('copia_torta', 'especial')  # devolve o golpe
def _(rng): o = vazio(0.8); mistura(o, eco(amostra('impact_punch_heavy', rng, 1.0), 0.07, 0.55, 3), 0); mistura(o, seno_varre(1400, 300, 0.35, 'quadrada') * 0.25, 0); return o
@receita('copia_torta', 'golpe')
def _(rng): o = vazio(0.5); mistura(o, eco(amostra('impact_punch_medium', rng, 1.05), 0.06, 0.4, 2), 0); return o
@receita('copia_torta', 'dano')
def _(rng): o = vazio(0.35); mistura(o, amostra('impact_punch_medium', rng, 1.3) * 0.6, 0); mistura(o, papel(rng, 1.3) * 0.5, 0.03); return o
@receita('copia_torta', 'morte')
def _(rng): o = vazio(1.1); mistura(o, eco(amostra('computer_noise', rng, 0.7), 0.1, 0.5, 3), 0); mistura(o, papel(rng, 0.6), 0.2); mistura(o, seno_varre(800, 80, 0.7, 'serra') * 0.3, 0.1); return o

# ---------- Apontador (metal girando) ----------
@receita('apontador', 'passo')
def _(rng): return amostra('impact_metal_light', rng, 1.3) * 0.4
@receita('apontador', 'alerta')
def _(rng): o = vazio(0.6); mistura(o, amostra('metal_latch', rng, 1.0), 0); mistura(o, amostra('draw_knife', rng, 1.1) * 0.6, 0.1); return o
@receita('apontador', 'prep')  # gira cada vez mais rápido
def _(rng):
    o = vazio(1.0)
    t = t_(0.95)
    f = np.geomspace(8, 40, len(t))
    tr = (np.sin(2 * np.pi * np.cumsum(f) / SR) > 0.6).astype(np.float32)
    mistura(o, ruido_filtrado(0.95, 1500, 7000, rng) * tr * 0.7, 0)
    mistura(o, seno_varre(120, 480, 0.95, 'serra') * 0.3, 0)
    return o
@receita('apontador', 'especial')  # perfurando
def _(rng): o = vazio(0.8); mistura(o, amostra('engine_circular', rng, 1.6) * 0.7, 0); mistura(o, ruido_filtrado(0.7, 2000, 9000, rng) * 0.5, 0); mistura(o, amostra('draw_knife', rng, 0.9) * 0.5, 0.05); return o
@receita('apontador', 'golpe')
def _(rng): o = vazio(0.45); mistura(o, amostra('knife_slice', rng, 1.0), 0); mistura(o, amostra('impact_metal_medium', rng, 1.1) * 0.5, 0.04); return o
@receita('apontador', 'tonto')
def _(rng): o = vazio(0.9); [mistura(o, sino(1200 - i * 150, 0.25) * 0.25, i * 0.12) for i in range(5)]; return o
@receita('apontador', 'dano')
def _(rng): return amostra('impact_metal_medium', rng, 1.2)
@receita('apontador', 'morte')
def _(rng): o = vazio(1.0); mistura(o, amostra('impact_metal_heavy', rng, 0.9), 0); mistura(o, amostra('metal_click', rng, 1.0) * 0.6, 0.25); mistura(o, amostra('impact_metal_light', rng, 1.2) * 0.5, 0.45); return o

# ---------- O Curador (guardião) ----------
@receita('curador', 'passo')
def _(rng): o = vazio(0.4); mistura(o, amostra('footstep_wood', rng, 0.75) * 0.8, 0); mistura(o, amostra('impact_wood_light', rng, 0.7) * 0.3, 0.01); return o
@receita('curador', 'alerta')
def _(rng): o = vazio(1.4); mistura(o, sino(523.3, 1.0) * 0.4, 0); mistura(o, sino(659.3, 1.0) * 0.35, 0.15); mistura(o, sino(784, 1.0) * 0.3, 0.3); mistura(o, seno_varre(110, 82, 1.2, 'serra') * 0.35, 0.1); return o
@receita('curador', 'prep')
def _(rng): return sopro(0.7, rng, 250, 1600) * 0.6
@receita('curador', 'golpe')
def _(rng): o = vazio(0.7); mistura(o, sopro(0.35, rng, 500, 4500), 0); mistura(o, amostra('impact_wood_heavy', rng, 0.7), 0.18); mistura(o, squish(rng, 0.7) * 0.5, 0.2); return o
@receita('curador', 'pinceladas')
def _(rng):
    o = vazio(1.5)
    for i in range(6):
        mistura(o, squish(rng, 0.7 + i * 0.05) * 0.6, 0.25 + i * 0.15)
        mistura(o, ruido_filtrado(0.15, 2000, 8000, rng) * 0.35, 0.25 + i * 0.15)
    mistura(o, sopro(0.4, rng, 400, 3000) * 0.6, 0)
    return o
@receita('curador', 'emoldurar')
def _(rng): o = vazio(1.0); mistura(o, sopro(0.3, rng, 600, 2500) * 0.5, 0); mistura(o, amostra('door_close', rng, 0.75), 0.2); mistura(o, sino(440, 0.7) * 0.35, 0.25); mistura(o, sino(554, 0.7) * 0.25, 0.25); return o
@receita('curador', 'exposicao')
def _(rng): o = vazio(1.6); mistura(o, arpejo([523.3, 659.3, 784, 1046.5], 0.1, 0.5) * 0.4, 0); mistura(o, amostra('impact_wood_heavy', rng, 0.6), 0.5); mistura(o, amostra('creak', rng, 0.7) * 0.6, 0.6); return o
@receita('curador', 'restaurar')
def _(rng): o = vazio(1.4); mistura(o, arpejo([392, 523.3, 659.3, 784, 1046.5], 0.12, 0.6) * 0.45, 0); mistura(o, squish(rng, 0.9) * 0.3, 0.1); return o
@receita('curador', 'interrompido')
def _(rng): o = vazio(0.9); mistura(o, amostra('impact_glass_heavy', rng, 0.9), 0); mistura(o, seno_varre(700, 150, 0.6, 'serra') * 0.35, 0.05); return o
@receita('curador', 'furia')
def _(rng): o = vazio(1.6); mistura(o, amostra('impact_bell_heavy', rng, 0.7), 0); mistura(o, eco(sino(220, 1.2) * 0.5, 0.15, 0.5, 3), 0.05); mistura(o, seno_varre(70, 55, 1.4, 'serra') * 0.4, 0.1); return o
@receita('curador', 'dano')
def _(rng): o = vazio(0.4); mistura(o, amostra('impact_punch_medium', rng, 0.85), 0); mistura(o, amostra('impact_wood_light', rng, 0.8) * 0.4, 0.02); return o
@receita('curador', 'morte')
def _(rng):
    o = vazio(2.4)
    mistura(o, amostra('impact_wood_heavy', rng, 0.6), 0)
    mistura(o, amostra('impact_glass_heavy', rng, 0.8) * 0.8, 0.15)
    mistura(o, reverso(arpejo([1046.5, 784, 659.3, 523.3, 392], 0.14, 0.7)) * 0.4, 0.4)
    mistura(o, seno_varre(160, 50, 1.8, 'serra') * 0.35, 0.3)
    return o

feitos = 0
for (m, a), f in R.items():
    caminho = os.path.join(OUT, 'mob_%s_%s.ogg' % (m, a))
    if os.path.exists(caminho) and '--refaz' not in sys.argv:
        continue
    rng = np.random.default_rng(abs(hash((m, a))) % (2 ** 32) if False else sum(map(ord, m + a)))
    s = f(rng)
    grava(finaliza(np.asarray(s, np.float32)), caminho)
    feitos += 1
print('sons novos:', feitos, 'de', len(R))
