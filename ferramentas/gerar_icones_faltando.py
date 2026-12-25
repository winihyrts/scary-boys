#!/usr/bin/env python3
"""Gera os ícones de habilidade que não vieram nos pacotes de arte.

Cada ícone novo parte de um ícone pronto do mesmo personagem (mesma moldura, mesmas cores):
o miolo é recortado/ampliado/espelhado pra ficar diferente, escurecido, e ganha por cima um
símbolo brilhante desenhado aqui que diz o que a habilidade faz. As universais e o rolamento
(Espaço) não têm personagem: usam um fundo neutro com moldura dourada.

Uso: python3 ferramentas/gerar_icones_faltando.py <pasta_com_os_icones_prontos> <pasta_saida>
(a pasta de prontos tem uma subpasta por personagem, como veio no pacote do elenco).
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageFont

N = 256
SS = 4  # desenha os símbolos 4× maior e reduz (borda lisa)
FONTE = os.path.join(os.path.dirname(__file__), "..", "jogo", "assets", "ui", "Bungee.ttf")

# id: (personagem, ícone base, recorte (cx, cy, zoom), espelhar, símbolo, cor do brilho)
FALTANDO = {
    "p_eclipse_1": ("eclipse", "extra_eclipse", (0.5, 0.5, 1.25), True, "lua", (190, 120, 255)),
    "p_eclipse_2": ("eclipse", "tecnica_eclipse", (0.45, 0.5, 1.3), True, "troca", (170, 110, 255)),
    "p_eclipse_3": ("eclipse", "x_eclipse_07", (0.5, 0.55, 1.3), False, "prego", (210, 140, 255)),
    "p_eclipse_4": ("eclipse", "x_eclipse_03", (0.5, 0.45, 1.25), True, "x2", (200, 130, 255)),
    "p_elimar_1": ("elimar", "tecnica_elimar", (0.5, 0.5, 1.3), True, "cardapio", (255, 140, 170)),
    "p_elimar_2": ("elimar", "extra_elimar", (0.5, 0.55, 1.3), True, "floco", (140, 220, 255)),
    "p_elimar_3": ("elimar", "x_elimar_05", (0.5, 0.5, 1.3), True, "velocidade", (255, 170, 120)),
    "p_elimar_4": ("elimar", "especial_elimar", (0.5, 0.5, 1.25), True, "tres", (255, 200, 110)),
    "p_joelho_1": ("joelho", "x_joelho_06", (0.5, 0.5, 1.3), True, "escudo_mola", (120, 210, 255)),
    "p_joelho_2": ("joelho", "x_joelho_02", (0.5, 0.5, 1.3), True, "ricochete", (120, 210, 255)),
    "p_joelho_3": ("joelho", "x_joelho_04", (0.5, 0.5, 1.3), True, "dupla_seta", (140, 220, 255)),
    "p_joelho_4": ("joelho", "extra_joelho", (0.5, 0.5, 1.3), True, "ondas", (110, 200, 255)),
    "d_joelho_1": ("joelho", "x_joelho_01", (0.5, 0.45, 1.3), True, "hex", (150, 210, 255)),
    "d_joelho_2": ("joelho", "x_joelho_07", (0.5, 0.5, 1.3), True, "parede", (130, 200, 255)),
    "d_joelho_3": ("joelho", "x_joelho_03", (0.5, 0.5, 1.3), True, "gota", (255, 210, 100)),
    "d_joelho_4": ("joelho", "x_joelho_09", (0.5, 0.5, 1.3), True, "manometro", (130, 230, 200)),
    "d_joelho_5": ("joelho", "tecnica_joelho", (0.5, 0.5, 1.3), True, "cadeado", (170, 210, 255)),
    "p_mister_1": ("mister", "x_mister_01", (0.5, 0.5, 1.3), True, "cupom", (255, 210, 90)),
    "p_mister_2": ("mister", "tecnica_mister", (0.5, 0.5, 1.3), True, "microfone", (255, 190, 90)),
    "p_mister_3": ("mister", "x_mister_06", (0.5, 0.5, 1.3), True, "vip", (255, 215, 110)),
    "p_mister_4": ("mister", "especial_mister", (0.5, 0.5, 1.25), True, "ao_vivo", (255, 90, 90)),
    "p_palito_1": ("palito", "extra_palito", (0.5, 0.5, 1.3), True, "lixa", (210, 140, 255)),
    "p_palito_2": ("palito", "tecnica_palito", (0.5, 0.5, 1.3), True, "fresta", (120, 230, 240)),
    "p_palito_3": ("palito", "x_palito_01", (0.5, 0.5, 1.3), True, "gancho", (200, 130, 255)),
    "p_palito_4": ("palito", "x_palito_10", (0.5, 0.5, 1.25), True, "cortes", (255, 90, 120)),
    "p_prompt_1": ("prompt", "tecnica_prompt", (0.5, 0.5, 1.3), True, "desfazer", (255, 140, 210)),
    "p_prompt_2": ("prompt", "x_prompt_02", (0.5, 0.5, 1.3), True, "borracha", (255, 160, 200)),
    "p_prompt_3": ("prompt", "x_prompt_08", (0.5, 0.5, 1.3), True, "copiar", (255, 150, 220)),
    "p_prompt_4": ("prompt", "x_prompt_10", (0.5, 0.5, 1.3), True, "moldura", (255, 190, 120)),
    "p_raquetador_1": ("raquetador", "x_raquetador_04", (0.5, 0.5, 1.3), True, "rebater", (200, 255, 90)),
    "p_raquetador_2": ("raquetador", "x_raquetador_01", (0.5, 0.5, 1.3), True, "quique", (220, 255, 100)),
    "p_raquetador_3": ("raquetador", "x_raquetador_06", (0.5, 0.5, 1.3), True, "curva", (200, 255, 90)),
    "p_raquetador_4": ("raquetador", "tecnica_raquetador", (0.5, 0.5, 1.25), True, "match", (255, 230, 90)),
    "p_tatame_1": ("tatame", "x_tatame_06", (0.5, 0.5, 1.3), True, "puxar", (255, 120, 80)),
    "p_tatame_2": ("tatame", "x_tatame_03", (0.5, 0.5, 1.3), True, "desvio", (255, 170, 80)),
    "p_tatame_3": ("tatame", "x_tatame_02", (0.5, 0.5, 1.3), True, "volta", (255, 150, 80)),
    "p_tatame_4": ("tatame", "x_tatame_08", (0.5, 0.5, 1.25), True, "coroa", (255, 210, 90)),
    "d_tatame_1": ("tatame", "tecnica_tatame", (0.5, 0.5, 1.3), True, "impacto", (255, 160, 90)),
    "d_tatame_2": ("tatame", "x_tatame_09", (0.5, 0.5, 1.3), True, "elo", (255, 200, 110)),
    "d_tatame_3": ("tatame", "extra_tatame", (0.5, 0.5, 1.3), True, "respiro", (160, 230, 255)),
    "d_tatame_4": ("tatame", "x_tatame_04", (0.5, 0.55, 1.3), True, "tatame", (255, 120, 90)),
    "d_tatame_5": ("tatame", "x_tatame_10", (0.5, 0.5, 1.3), True, "reverencia", (255, 190, 110)),
}

# universais e rolamento: (símbolo, cor de fundo, cor do brilho)
NEUTROS = {
    "grito": ("megafone", (60, 30, 10), (255, 160, 60)),
    "granada": ("bomba", (40, 25, 15), (255, 140, 50)),
    "lanche": ("lanche", (15, 45, 20), (120, 255, 120)),
    "escudo": ("pedra", (30, 32, 40), (200, 205, 220)),
    "meteoro": ("meteoros", (55, 20, 10), (255, 120, 40)),
    "furia": ("chama", (60, 10, 10), (255, 80, 50)),
    "rolar": ("rolar", (12, 28, 50), (140, 210, 255)),
}


# ---------- miolo a partir de um ícone pronto ----------

def miolo(base: Image.Image, cx: float, cy: float, zoom: float, espelhar: bool) -> Image.Image:
    w = N / zoom
    x0 = max(0, min(N - w, cx * N - w / 2))
    y0 = max(0, min(N - w, cy * N - w / 2))
    im = base.crop((int(x0), int(y0), int(x0 + w), int(y0 + w))).resize((N, N), Image.LANCZOS)
    if espelhar:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    im = ImageEnhance.Brightness(im).enhance(0.55)
    im = ImageEnhance.Color(im).enhance(0.8)
    return im.filter(ImageFilter.GaussianBlur(1.2))


def com_moldura(base: Image.Image, dentro: Image.Image, borda: int = 11) -> Image.Image:
    out = base.copy()
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).rectangle((borda, borda, N - 1 - borda, N - 1 - borda), fill=255)
    out.paste(dentro, (0, 0), mask)
    return out


def fundo_neutro(cor) -> Image.Image:
    im = Image.new("RGB", (N, N), (6, 8, 18))
    d = ImageDraw.Draw(im)
    for r in range(150, 0, -2):
        k = 1 - r / 150
        d.ellipse((128 - r, 128 - r, 128 + r, 128 + r), fill=tuple(int(6 + (c - 6) * k * 1.3) for c in cor))
    im = im.filter(ImageFilter.GaussianBlur(6))
    d = ImageDraw.Draw(im)
    ouro, escuro = (235, 185, 90), (90, 60, 20)
    d.rectangle((2, 2, N - 3, N - 3), outline=escuro, width=3)
    d.rectangle((5, 5, N - 6, N - 6), outline=ouro, width=2)
    d.rectangle((10, 10, N - 11, N - 11), outline=(60, 45, 25), width=1)
    for (x, y) in [(5, 5), (N - 6, 5), (5, N - 6), (N - 6, N - 6)]:
        d.rectangle((x - 4, y - 4, x + 4, y + 4), fill=ouro)
    return im


# ---------- símbolos ----------

class Pincel:
    """Desenha numa camada grande (SS×) e devolve a camada reduzida com brilho."""

    def __init__(self):
        self.L = Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.L)

    def p(self, x, y):
        return (x * SS, y * SS)

    def linha(self, pts, w, cor=(255, 255, 255, 255)):
        self.d.line([self.p(*q) for q in pts], fill=cor, width=int(w * SS), joint="curve")
        for q in (pts[0], pts[-1]):
            r = w * SS / 2
            x, y = self.p(*q)
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=cor)

    def poli(self, pts, cor=(255, 255, 255, 255)):
        self.d.polygon([self.p(*q) for q in pts], fill=cor)

    def circ(self, x, y, r, cor=(255, 255, 255, 255), w=0):
        x, y, r = x * SS, y * SS, r * SS
        if w:
            self.d.ellipse((x - r, y - r, x + r, y + r), outline=cor, width=int(w * SS))
        else:
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=cor)

    def arco(self, x, y, r, a0, a1, w, cor=(255, 255, 255, 255)):
        x, y, r = x * SS, y * SS, r * SS
        self.d.arc((x - r, y - r, x + r, y + r), a0, a1, fill=cor, width=int(w * SS))

    def ret(self, x0, y0, x1, y1, cor=(255, 255, 255, 255), w=0, raio=0):
        box = (x0 * SS, y0 * SS, x1 * SS, y1 * SS)
        if w:
            self.d.rounded_rectangle(box, radius=raio * SS, outline=cor, width=int(w * SS))
        else:
            self.d.rounded_rectangle(box, radius=raio * SS, fill=cor)

    def texto(self, t, x, y, tam, cor=(255, 255, 255, 255)):
        f = ImageFont.truetype(FONTE, int(tam * SS))
        bb = self.d.textbbox((0, 0), t, font=f)
        self.d.text((x * SS - (bb[2] - bb[0]) / 2 - bb[0], y * SS - (bb[3] - bb[1]) / 2 - bb[1]), t, font=f, fill=cor)

    def seta(self, pts, w, ponta=16):
        self.linha(pts, w)
        (x0, y0), (x1, y1) = pts[-2], pts[-1]
        a = math.atan2(y1 - y0, x1 - x0)
        self.poli([(x1 + math.cos(a) * ponta * 0.6, y1 + math.sin(a) * ponta * 0.6),
                   (x1 + math.cos(a + 2.4) * ponta, y1 + math.sin(a + 2.4) * ponta),
                   (x1 + math.cos(a - 2.4) * ponta, y1 + math.sin(a - 2.4) * ponta)])

    def pronto(self):
        return self.L.resize((N, N), Image.LANCZOS)


def arco_pts(cx, cy, r, a0, a1, n=24):
    return [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * r, cy + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * r) for i in range(n + 1)]


def simbolo(nome: str) -> Image.Image:
    P = Pincel()
    c = 128
    if nome == "lua":
        P.circ(c, c, 62)
        P.circ(c + 30, c - 18, 56, (0, 0, 0, 0))
        P.d.ellipse(((c + 30 - 56) * SS, (c - 18 - 56) * SS, (c + 30 + 56) * SS, (c - 18 + 56) * SS), fill=(0, 0, 0, 0))
        P.seta(arco_pts(c, c, 86, 200, 330), 7)
    elif nome == "troca":
        P.seta(arco_pts(c, c, 62, 200, 340), 12, 26)
        P.seta(arco_pts(c, c, 62, 20, 160), 12, 26)
    elif nome == "prego":
        P.poli([(c - 10, 60), (c + 10, 60), (c + 6, 170), (c, 196), (c - 6, 170)])
        P.ret(c - 34, 48, c + 34, 66, raio=6)
        for a in (200, 250, 290, 340):
            x, y = c + math.cos(math.radians(a)) * 70, 190 + math.sin(math.radians(a)) * 22
            P.linha([(c, 192), (x, y)], 5)
    elif nome == "x2":
        P.texto("x2", c, c + 4, 96)
    elif nome == "cardapio":
        P.ret(70, 50, 186, 206, w=9, raio=12)
        for i, y in enumerate((88, 124, 160)):
            P.circ(92, y, 8)
            P.linha([(110, y), (166 - i * 12, y)], 8)
    elif nome == "floco":
        for k in range(6):
            a = math.radians(k * 60 - 90)
            ex, ey = c + math.cos(a) * 76, c + math.sin(a) * 76
            P.linha([(c, c), (ex, ey)], 10)
            for s in (-1, 1):
                mx, my = c + math.cos(a) * 48, c + math.sin(a) * 48
                P.linha([(mx, my), (mx + math.cos(a + s * 0.8) * 24, my + math.sin(a + s * 0.8) * 24)], 7)
    elif nome == "velocidade":
        P.seta([(80, c), (196, c)], 14, 34)
        for y, x0 in ((c - 40, 60), (c + 40, 60), (c - 20, 40), (c + 20, 40)):
            P.linha([(x0, y), (x0 + 50, y)], 6)
    elif nome == "tres":
        for i, x in enumerate((76, 128, 180)):
            P.poli([(x - 24, 92), (x + 24, 92), (x + 16, 172), (x - 16, 172)])
            P.circ(x, 82, 10)
    elif nome == "escudo_mola":
        P.poli([(c, 46), (194, 70), (186, 150), (c, 212), (70, 150), (62, 70)])
        P.poli([(c, 64), (178, 82), (172, 146), (c, 194), (84, 146), (78, 82)], (0, 0, 0, 0))
        P.d.polygon([P.p(*q) for q in [(c, 64), (178, 82), (172, 146), (c, 194), (84, 146), (78, 82)]], fill=(0, 0, 0, 0))
        P.linha([(104, 96), (152, 112), (104, 128), (152, 144), (104, 160)], 9)
    elif nome == "ricochete":
        P.ret(186, 40, 206, 216)
        P.seta([(52, 70), (180, 128), (60, 200)], 12, 28)
    elif nome == "dupla_seta":
        for y in (150, 100):
            P.linha([(70, y + 30), (c, y - 22), (186, y + 30)], 16)
    elif nome == "ondas":
        for r in (36, 66, 96):
            P.arco(60, c, r, -40, 40, 11)
        P.circ(60, c, 16)
    elif nome == "hex":
        pts = [(c + math.cos(math.radians(60 * k + 30)) * 78, c + math.sin(math.radians(60 * k + 30)) * 78) for k in range(6)]
        P.linha(pts + [pts[0]], 11)
        inner = [(c + math.cos(math.radians(60 * k + 30)) * 40, c + math.sin(math.radians(60 * k + 30)) * 40) for k in range(6)]
        P.linha(inner + [inner[0]], 8)
        for a, b in zip(pts, inner):
            P.linha([a, b], 6)
    elif nome == "parede":
        for row in range(4):
            y = 70 + row * 32
            off = 0 if row % 2 == 0 else 26
            for k in range(-1, 3):
                x = 64 + off + k * 52
                P.ret(max(56, x), y, min(200, x + 46), y + 26, raio=3)
    elif nome == "gota":
        P.poli([(c, 46)] + arco_pts(c, 150, 54, -30, 210))
        P.circ(c, 150, 54)
        P.circ(c - 20, 160, 10, (0, 0, 0, 0))
    elif nome == "manometro":
        P.arco(c, 150, 80, 180, 360, 12)
        for k in range(5):
            a = math.radians(180 + k * 45)
            P.linha([(c + math.cos(a) * 62, 150 + math.sin(a) * 62), (c + math.cos(a) * 78, 150 + math.sin(a) * 78)], 6)
        P.seta([(c, 150), (c + 50, 108)], 9, 22)
        P.circ(c, 150, 12)
    elif nome == "cadeado":
        P.arco(c, 110, 42, 180, 360, 16)
        P.linha([(c - 42, 110), (c - 42, 126)], 16)
        P.linha([(c + 42, 110), (c + 42, 126)], 16)
        P.ret(70, 120, 186, 208, raio=14)
        P.circ(c, 156, 12, (0, 0, 0, 0))
        P.d.ellipse(((c - 12) * SS, 144 * SS, (c + 12) * SS, 168 * SS), fill=(0, 0, 0, 0))
    elif nome == "cupom":
        P.ret(44, 86, 212, 170, raio=10)
        P.texto("50%", c, c, 44, (0, 0, 0, 0))
    elif nome == "microfone":
        P.ret(102, 46, 154, 136, raio=26)
        P.arco(c, 110, 46, 0, 180, 9)
        P.linha([(c, 156), (c, 190)], 9)
        P.linha([(98, 196), (158, 196)], 9)
    elif nome == "vip":
        P.linha([(60, 120), (84, 70), (c, 104), (172, 70), (196, 120)], 10)
        P.texto("VIP", c, 160, 58)
    elif nome == "ao_vivo":
        P.ret(44, 92, 212, 164, raio=14)
        P.circ(66, c, 11, (0, 0, 0, 0))
        P.texto("AO VIVO", 140, c, 22, (0, 0, 0, 0))
    elif nome == "lixa":
        P.ret(60, 110, 196, 146, raio=14)
        for k in range(7):
            x = 76 + k * 18
            P.linha([(x, 118), (x + 8, 138)], 3, (0, 0, 0, 0))
        for k in range(3):
            P.linha([(150 + k * 14, 60 - k * 6), (162 + k * 14, 88)], 5)
    elif nome == "fresta":
        P.linha([(c - 30, 40), (c - 30, 216)], 9)
        P.linha([(c + 30, 40), (c + 30, 216)], 9)
        P.seta([(c, 196), (c, 60)], 12, 28)
    elif nome == "gancho":
        P.linha([(60, 196), (150, 106)], 9)
        P.linha([(150, 106), (182, 74), (196, 92), (176, 118)], 12)
        P.seta([(196, 196), (110, 196)], 7, 18)
    elif nome == "cortes":
        for k in range(5):
            x = 64 + k * 30
            P.linha([(x, 196 - k * 4), (x + 52, 60 + k * 6)], 7)
    elif nome == "desfazer":
        P.seta(arco_pts(c, 140, 60, 0, -200)[::-1][::-1], 13, 30)
    elif nome == "borracha":
        P.poli([(60, 150), (130, 80), (196, 146), (126, 216)])
        P.poli([(60, 150), (95, 115), (161, 181), (126, 216)], (0, 0, 0, 0))
        P.d.polygon([P.p(*q) for q in [(66, 150), (95, 121), (155, 181), (126, 210)]], fill=(0, 0, 0, 0))
        P.linha([(60, 150), (95, 115), (161, 181), (126, 216), (60, 150)], 6)
    elif nome == "copiar":
        P.ret(56, 56, 156, 156, w=10, raio=10)
        P.ret(100, 100, 200, 200, raio=10)
    elif nome == "moldura":
        P.ret(50, 60, 206, 196, w=12, raio=4)
        P.seta([(150, 150), (210, 90)], 9, 22)
        P.seta([(106, 150), (46, 210)], 9, 22)
    elif nome == "rebater":
        P.circ(150, c, 54, w=10)
        P.linha([(118, 182), (84, 216)], 14)
        P.seta(arco_pts(c, c, 96, 210, 140), 8, 22)
    elif nome == "quique":
        pts = arco_pts(96, 196, 52, 180, 360, 12) + arco_pts(176, 196, 28, 180, 360, 8)
        for q in pts[::2]:
            P.circ(q[0], q[1], 4)
        P.circ(204, 186, 16)
        P.linha([(40, 210), (216, 210)], 5)
    elif nome == "curva":
        P.seta(arco_pts(c, 200, 110, 200, 330), 11, 26)
        P.circ(c, 160, 18, w=8)
    elif nome == "match":
        P.circ(c, c, 76, w=10)
        P.circ(c, c, 46, w=10)
        P.circ(c, c, 14)
        for k in range(3):
            P.circ(92 + k * 36, 222, 9)
    elif nome == "puxar":
        P.seta([(206, c), (70, c)], 14, 34)
        P.linha([(70, 90), (70, 166)], 10)
    elif nome == "desvio":
        P.circ(c + 10, c, 18)
        P.seta(arco_pts(c + 10, c, 70, 170, 400), 11, 26)
    elif nome == "volta":
        P.circ(c, c, 22)
        P.seta(arco_pts(c, c, 72, 120, 400), 11, 26)
    elif nome == "coroa":
        P.poli([(60, 170), (60, 92), (96, 128), (c, 72), (160, 128), (196, 92), (196, 170)])
        P.arco(c, 190, 96, 200, 340, 6)
    elif nome == "impacto":
        P.linha([(50, 196), (206, 196)], 10)
        for a in (-150, -120, -90, -60, -30):
            r = math.radians(a)
            P.linha([(c + math.cos(r) * 40, 180 + math.sin(r) * 40), (c + math.cos(r) * 90, 180 + math.sin(r) * 90)], 9)
    elif nome == "elo":
        P.ret(48, 100, 140, 156, w=14, raio=28)
        P.ret(116, 100, 208, 156, w=14, raio=28)
    elif nome == "respiro":
        for k, y in enumerate((96, 128, 160)):
            P.linha([(52, y), (150 - k * 10, y)], 8)
            P.arco(150 - k * 10, y - 16, 16, 270, 450, 8)
    elif nome == "tatame":
        P.poli([(c, 64), (214, 128), (c, 192), (42, 128)])
        P.poli([(c, 84), (186, 128), (c, 172), (70, 128)], (0, 0, 0, 0))
        P.d.polygon([P.p(*q) for q in [(c, 84), (186, 128), (c, 172), (70, 128)]], fill=(0, 0, 0, 0))
        P.circ(c, 128, 16)
    elif nome == "reverencia":
        P.circ(150, 92, 20)
        P.linha([(140, 112), (96, 148), (104, 204)], 14)
        P.linha([(96, 148), (124, 176)], 10)
    elif nome == "megafone":
        P.poli([(60, 110), (110, 110), (180, 66), (180, 190), (110, 146), (60, 146)])
        for r in (30, 54):
            P.arco(186, c, r, -45, 45, 8)
    elif nome == "bomba":
        P.circ(118, 144, 62)
        P.ret(140, 72, 170, 96, raio=4)
        P.linha([(156, 74), (176, 50), (196, 54)], 6)
        for a in range(0, 360, 60):
            r = math.radians(a)
            P.linha([(204 + math.cos(r) * 8, 50 + math.sin(r) * 8), (204 + math.cos(r) * 18, 50 + math.sin(r) * 18)], 4)
    elif nome == "lanche":
        P.d.chord((54 * SS, 62 * SS, 202 * SS, 190 * SS), 180, 360, fill=(255, 255, 255, 255))
        for k in range(5):
            P.circ(90 + k * 19, 100 + (k % 2) * 8, 4, (0, 0, 0, 0))
        P.linha([(54, 140), (74, 150), (94, 140), (114, 150), (134, 140), (154, 150), (174, 140), (202, 148)], 9)
        P.ret(56, 160, 200, 174, raio=6)
        P.ret(60, 182, 196, 206, raio=12)
    elif nome == "pedra":
        P.poli([(c, 44), (196, 72), (190, 152), (c, 214), (66, 152), (60, 72)])
        for q in [((96, 92), (130, 128)), ((130, 128), (166, 100)), ((130, 128), (120, 180))]:
            P.linha(list(q), 5, (0, 0, 0, 0))
    elif nome == "meteoros":
        for (x, y, r) in ((164, 168, 30), (92, 120, 22), (176, 76, 16)):
            a = math.radians(-135)
            tx, ty = x + math.cos(a) * r * 3.2, y + math.sin(a) * r * 3.2
            n = math.radians(-45)
            P.poli([(x + math.cos(n) * r, y + math.sin(n) * r), (tx, ty), (x - math.cos(n) * r, y - math.sin(n) * r)])
            P.circ(x, y, r)
    elif nome == "chama":
        P.poli([(c, 40), (170, 110), (186, 160), (160, 206), (96, 206), (70, 160), (88, 110), (104, 130)])
        P.poli([(c, 120), (150, 160), (140, 196), (116, 196), (106, 160)], (0, 0, 0, 0))
        P.d.polygon([P.p(*q) for q in [(c, 120), (150, 160), (140, 196), (116, 196), (106, 160)]], fill=(0, 0, 0, 0))
    elif nome == "rolar":
        P.seta(arco_pts(140, c, 62, 140, 470), 13, 30)
        for y, x0 in ((c - 30, 30), (c, 22), (c + 30, 30)):
            P.linha([(x0, y), (x0 + 40, y)], 7)
    else:
        raise SystemExit("símbolo sem desenho: " + nome)
    return P.pronto()


def aplica_simbolo(fundo: Image.Image, sim: Image.Image, brilho) -> Image.Image:
    alpha = sim.split()[3]
    # sombra escura, halo colorido e o símbolo claro com um toque da cor
    sombra = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    sombra.putalpha(alpha.filter(ImageFilter.GaussianBlur(5)).point(lambda v: min(255, int(v * 1.6))))
    halo = Image.new("RGBA", (N, N), brilho + (0,))
    halo.putalpha(alpha.filter(ImageFilter.GaussianBlur(9)).point(lambda v: min(255, int(v * 1.5))))
    claro = tuple(int(255 * 0.7 + c * 0.3) for c in brilho)
    frente = Image.new("RGBA", (N, N), claro + (0,))
    frente.putalpha(alpha)
    contorno = Image.new("RGBA", (N, N), tuple(int(c * 0.35) for c in brilho) + (0,))
    contorno.putalpha(alpha.filter(ImageFilter.MaxFilter(5)))
    out = fundo.convert("RGBA")
    for camada in (sombra, halo, contorno, frente):
        out = Image.alpha_composite(out, camada)
    return out.convert("RGB")


def main():
    prontos, saida = sys.argv[1], sys.argv[2]
    os.makedirs(saida, exist_ok=True)
    for hid, (per, base_id, (cx, cy, zoom), esp, sim, cor) in FALTANDO.items():
        base = Image.open(os.path.join(prontos, per, base_id + ".png")).convert("RGB").resize((N, N))
        img = com_moldura(base, miolo(base, cx, cy, zoom, esp))
        aplica_simbolo(img, simbolo(sim), cor).save(os.path.join(saida, hid + ".png"))
    for hid, (sim, fundo, cor) in NEUTROS.items():
        aplica_simbolo(fundo_neutro(fundo), simbolo(sim), cor).save(os.path.join(saida, hid + ".png"))
    print("gerados:", len(FALTANDO) + len(NEUTROS))


if __name__ == "__main__":
    main()
