#!/usr/bin/env python3
"""Gera a aparência da Molly a partir de uma matriz de pixels.

Edite os desenhos abaixo (cada letra é um pixel) e rode:
    python3 arte/molly_gerar.py
Isso recria lib/molly_arte.sh (terminal) e arte/molly*.png (notificação e atalho).

Legenda:  . vazio  K contorno  P rosa  L rosa claro  W branco  B pupila  R bochecha  N laço
"""
import os

CORES = {  # código 256 cores do terminal, cor RGB para o PNG
    'K': (236, (40, 40, 48)),
    'P': (205, (255, 95, 174)),
    'L': (218, (255, 175, 215)),
    'W': (231, (255, 255, 255)),
    'B': (16,  (10, 10, 14)),
    'R': (204, (255, 80, 130)),
    'N': (16,  (18, 18, 22)),
}

BASE = [
    "..K..........K..",
    ".KPK.NN..NN.KPK.",
    ".KLPKNNRRNNKPLK.",
    ".KPPPPKKKKPPPPK.",
    "KPPPPPPPPPPPPPPK",
    "KPPPPPPPPPPPPPPK",
    "{o1}",
    "{o2}",
    "{nariz}",
    "{boca}",
    "{boca2}",
    "..KKPPPPPPPPKK..",
    "....KKKKKKKK....",
    "................",
]

_NARIZ = "KPRPPPPRRPPPPRPK"
_QUEIXO = ".KPPPPPPPPPPPPK."
ROSTOS = {  # olho linha 1, olho linha 2, nariz, boca, queixo
    'normal':   ("KPPBWPPPPPPBWPPK", "KPPBBPPPPPPBBPPK", _NARIZ, "KPPPPKPKKPKPPPPK", _QUEIXO),
    'piscando': ("KPPPPPPPPPPPPPPK", "KPPKKPPPPPPKKPPK", _NARIZ, "KPPPPKPKKPKPPPPK", _QUEIXO),
    'falando':  ("KPPBWPPPPPPBWPPK", "KPPBBPPPPPPBBPPK", _NARIZ, "KPPPPPKRRKPPPPPK", ".KPPPPPKKPPPPPK."),
    'feliz':    ("KPPPKPPPPPPKPPPK", "KPPKPKPPPPKPKPPK", _NARIZ, "KPPPPKPRRPKPPPPK", ".KPPPPPKKPPPPPK."),
    'triste':   ("KPPWBPPPPPPWBPPK", "KPPBBPPPPPPBBPPK", "KPRLPPPRRPPPPRPK", "KPPPPPPKKPPPPPPK", ".KPPPPKPPKPPPPK."),
    'pensando': ("KPPBBPPPPPPBBPPK", "KPPWWPPPPPPWWPPK", _NARIZ, "KPPPPPPKKKPPPPPK", _QUEIXO),
}


def desenho(rosto):
    o1, o2, nariz, boca, boca2 = ROSTOS[rosto]
    linhas = [l.replace("{o1}", o1).replace("{o2}", o2).replace("{nariz}", nariz)
               .replace("{boca2}", boca2).replace("{boca}", boca) for l in BASE]
    for l in linhas:
        assert len(l) == 16, (rosto, l)
    return linhas


def para_ansi(px):
    """Dois pixels por caractere (meio-bloco), assim o desenho fica quadradinho."""
    saida = []
    for y in range(0, len(px), 2):
        cima, baixo = px[y], px[y + 1] if y + 1 < len(px) else "." * len(px[y])
        linha = ""
        for a, b in zip(cima, baixo):
            if a == "." and b == ".":
                linha += "\\033[0m "
            elif a == ".":
                linha += f"\\033[0m\\033[38;5;{CORES[b][0]}m▄"
            elif b == ".":
                linha += f"\\033[0m\\033[38;5;{CORES[a][0]}m▀"
            else:
                linha += f"\\033[38;5;{CORES[a][0]};48;5;{CORES[b][0]}m▀"
        saida.append(linha + "\\033[0m")
    return saida


def para_png(px, caminho, escala=16, fundo=(13, 13, 13, 255)):
    from PIL import Image
    alt, larg = len(px), len(px[0])
    borda = 2
    img = Image.new("RGBA", ((larg + borda * 2) * escala, (alt + borda * 2) * escala), fundo)
    for y, linha in enumerate(px):
        for x, ch in enumerate(linha):
            if ch != ".":
                cor = CORES[ch][1] + (255,)
                for dy in range(escala):
                    for dx in range(escala):
                        img.putpixel(((x + borda) * escala + dx, (y + borda) * escala + dy), cor)
    img.save(caminho)


if __name__ == "__main__":
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    with open(os.path.join(raiz, "lib", "molly_arte.sh"), "w") as f:
        f.write("# Gerado por arte/molly_gerar.py. Para mudar a aparência, edite lá e rode o script.\n")
        f.write("declare -gA MOLLY_ARTE=()\n")
        for nome in ROSTOS:
            linhas = para_ansi(desenho(nome))
            f.write(f"MOLLY_ARTE[{nome}]=$'" + "\\n".join(linhas) + "'\n")
    try:
        for nome in ("normal", "feliz", "triste"):
            sufixo = "" if nome == "normal" else "-" + nome
            para_png(desenho(nome), os.path.join(raiz, "arte", f"molly{sufixo}.png"))
    except ImportError:
        print("Pillow não instalado: PNGs não foram gerados (o terminal funciona igual).")
    print("ok")
