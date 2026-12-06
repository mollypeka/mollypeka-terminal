#!/usr/bin/env python3
"""Cria a aparência da Molly a partir de uma folha de personagem (imagem PNG).

Uso:
    python3 arte/molly_da_imagem.py arte/folha.png [largura]

Recorta cada expressão (caixas abaixo, em pixels da folha), converte em pixel art
colorida para o terminal (lib/molly_arte.sh) e salva os PNGs da notificação e do atalho.
Para usar outra folha, troque as caixas pelas posições das expressões na sua imagem.
"""
import os
import sys
from PIL import Image

# expressão do terminal -> caixa (esquerda, topo, direita, baixo) na folha
CAIXAS = {
    'normal':   (395, 58, 615, 285),
    'pensando': (620, 58, 840, 285),
    'triste':   (840, 58, 1060, 285),
    'feliz':    (1065, 58, 1290, 285),
    'falando':  (1290, 58, 1520, 285),
    'piscando': (850, 330, 1065, 565),
}
PNGS = {  # nome do arquivo -> caixa (imagem em alta para notificação/atalho)
    'molly.png':        CAIXAS['normal'],
    'molly-feliz.png':  CAIXAS['feliz'],
    'molly-triste.png': CAIXAS['triste'],
    'molly-corpo.png':  (85, 15, 370, 590),
}
ALFA_MIN = 170   # pixels mais transparentes que isso viram fundo


def paleta_256():
    cores = []
    passos = [0, 95, 135, 175, 215, 255]
    for r in passos:
        for g in passos:
            for b in passos:
                cores.append((r, g, b))
    for i in range(24):
        v = 8 + i * 10
        cores.append((v, v, v))
    return cores  # índice 0 = cor 16 do terminal


PAL = paleta_256()


def cor_256(rgb):
    r, g, b = rgb
    melhor, dist = 0, 1e9
    for i, (pr, pg, pb) in enumerate(PAL):
        d = (r - pr) ** 2 * 0.3 + (g - pg) ** 2 * 0.59 + (b - pb) ** 2 * 0.11
        if d < dist:
            melhor, dist = i, d
    return melhor + 16


def _media(lst):
    n = len(lst)
    return tuple(sum(c[i] for c in lst) // n for i in range(3))


def _vermelho(c):
    r, g, b = c
    return r > 140 and g < 90 and b < 110 and r > g * 2


def _pele(c):
    r, g, b = c
    return r > 190 and g > 140 and b > 140


CONTORNO = (205, 160, 185)   # borda clara, como o adesivo da folha
ESCURO_MIN = (44, 34, 46)    # cabelo preto fica um pouco mais claro que o fundo do terminal


def para_pixels(img, largura):
    alt = round(img.height * largura / img.width)
    alt += alt % 2
    bw, bh = img.width / largura, img.height / alt
    px = []
    for y in range(alt):
        linha = []
        for x in range(largura):
            bloco = img.crop((int(x * bw), int(y * bh), max(int((x + 1) * bw), int(x * bw) + 1), max(int((y + 1) * bh), int(y * bh) + 1)))
            todos = list((bloco.get_flattened_data() if hasattr(bloco, "get_flattened_data") else bloco.getdata()))
            opacos = [p[:3] for p in todos if p[3] >= ALFA_MIN]
            if len(opacos) < len(todos) * 0.45:
                linha.append(None)
                continue
            verm = [c for c in opacos if _vermelho(c)]
            pele = [c for c in opacos if _pele(c)]
            if len(verm) >= max(2, len(opacos) * 0.10):
                c = _media(verm)
            elif len(pele) >= len(opacos) * 0.35:
                c = _media(pele)
            else:
                c = _media(opacos)
                if sum(c) / 3 < 40:
                    c = tuple(max(c[i], ESCURO_MIN[i]) for i in range(3))
            linha.append(c)
        px.append(linha)
    # remove pontinhos soltos (balões e enfeites da folha)
    def vizinhos(y, x):
        return sum(1 for dy in (-1, 0, 1) for dx in (-1, 0, 1) if (dy or dx)
                   and 0 <= y + dy < alt and 0 <= x + dx < largura and px[y + dy][x + dx] is not None)
    for _ in range(2):
        soltos = [(y, x) for y in range(alt) for x in range(largura) if px[y][x] is not None and vizinhos(y, x) <= 2]
        for y, x in soltos:
            px[y][x] = None
    # contorno claro em volta da silhueta
    borda = [(y, x) for y in range(alt) for x in range(largura) if px[y][x] is None and vizinhos(y, x) >= 1]
    for y, x in borda:
        px[y][x] = CONTORNO
    px = [[None if c is None else cor_256(c) for c in linha] for linha in px]
    while px and all(c is None for c in px[0]):
        px.pop(0)
    while px and all(c is None for c in px[-1]):
        px.pop()
    if len(px) % 2:
        px.append([None] * largura)
    return px


def para_ansi(px):
    out = []
    for y in range(0, len(px), 2):
        s = ""
        for a, b in zip(px[y], px[y + 1]):
            if a is None and b is None:
                s += "\\033[0m "
            elif a is None:
                s += f"\\033[0m\\033[38;5;{b}m▄"
            elif b is None:
                s += f"\\033[0m\\033[38;5;{a}m▀"
            else:
                s += f"\\033[38;5;{a};48;5;{b}m▀"
        out.append(s + "\\033[0m")
    return out


def main():
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    folha = Image.open(sys.argv[1] if len(sys.argv) > 1 else os.path.join(raiz, "arte", "folha.png")).convert("RGBA")
    largura = int(sys.argv[2]) if len(sys.argv) > 2 else 30

    rostos = {n: para_pixels(folha.crop(c), largura) for n, c in CAIXAS.items()}
    alt = max(len(p) for p in rostos.values())
    for n, p in rostos.items():  # todas com a mesma altura (alinha embaixo)
        while len(p) < alt:
            p.insert(0, [None] * largura)

    with open(os.path.join(raiz, "lib", "molly_arte.sh"), "w") as f:
        f.write("# Gerado por arte/molly_da_imagem.py a partir de arte/folha.png\n")
        f.write(f"MOLLY_ALT={alt // 2}\n")
        f.write("declare -gA MOLLY_ARTE=()\n")
        for n, p in rostos.items():
            f.write(f"MOLLY_ARTE[{n}]=$'" + "\\n".join(para_ansi(p)) + "'\n")

        # versões pequenas: tela de abertura (MOLLY_MINI) e ícone do cabeçalho (MOLLY_ICONE)
        for var, larg in (("MOLLY_MINI", 18), ("MOLLY_ICONE", 14)):
            p = para_pixels(folha.crop(CAIXAS["normal"]), larg)
            f.write(f"{var}=$'" + "\\n".join(para_ansi(p)) + "'\n")

    for nome, caixa in PNGS.items():
        rec = folha.crop(caixa)
        fundo = Image.new("RGBA", rec.size, (13, 13, 13, 255))
        mascara = rec.getchannel("A").point(lambda a: 255 if a >= ALFA_MIN else 0)
        fundo.paste(rec, (0, 0), mascara)
        fundo.convert("RGB").save(os.path.join(raiz, "arte", nome))
    print(f"ok: {len(rostos)} expressões, {largura}x{alt} pixels ({alt // 2} linhas)")


if __name__ == "__main__":
    main()
