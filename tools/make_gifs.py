#!/usr/bin/env python3
"""Gera assets/demo.gif e assets/print.png (820x460) da demo real.

Estilo: carta fluvial — papel areia, moldura dupla, canais do delta
desenhados à mão no canto. Sem gradientes nem efeitos.
"""
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parent.parent
LARG, ALT = 820, 460
PAPEL = (242, 232, 213)
TINTA = (20, 49, 61)
CANAL = (23, 85, 107)
OURO = (179, 155, 109)
FERRUGEM = (168, 84, 47)


def fonte(tamanho, negrito=False):
    nomes = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf" if negrito
        else "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ]
    for nome in nomes:
        try:
            return ImageFont.truetype(nome, tamanho)
        except OSError:
            continue
    return ImageFont.load_default()


def delta(d, x0, y0, escala=1.0):
    """Canais que se dividem, traço simples de carta náutica."""
    def p(x, y):
        return (x0 + x * escala, y0 + y * escala)
    trechos = [
        ([p(60, 0), p(60, 26)], 7),
        ([p(60, 26), p(38, 44), p(14, 62)], 5),
        ([p(60, 26), p(82, 44), p(106, 62)], 5),
        ([p(60, 26), p(60, 62)], 4),
        ([p(14, 62), p(2, 80)], 3),
        ([p(14, 62), p(30, 80)], 3),
        ([p(106, 62), p(90, 80)], 3),
        ([p(106, 62), p(118, 80)], 3),
    ]
    for pontos, largura in trechos:
        d.line(pontos, fill=CANAL, width=max(1, int(largura * escala)),
               joint="curve")


def quadro(linhas, destaque=None):
    img = Image.new("RGB", (LARG, ALT), PAPEL)
    d = ImageDraw.Draw(img)
    d.rectangle([14, 14, LARG - 15, ALT - 15], outline=CANAL, width=2)
    d.rectangle([22, 22, LARG - 23, ALT - 23], outline=OURO, width=1)
    d.text((LARG // 2 - 40, 44), "CARTA FLUVIAL · FOLHA 394 · BIFURCAÇÃO",
           font=fonte(15), fill=FERRUGEM, anchor="mm")
    delta(d, LARG - 150, 22, 0.55)
    d.line([60, 70, LARG - 60, 70], fill=OURO, width=1)
    y = 90
    for i, linha in enumerate(linhas):
        cor = FERRUGEM if i == destaque else TINTA
        f = fonte(14, negrito=linha.startswith("["))
        d.text((52, y), linha, font=f, fill=cor)
        y += 23
        if y > ALT - 52:
            break
    d.text((LARG // 2, ALT - 34), "ARA 394 · Onde o rio se divide",
           font=fonte(14), fill=FERRUGEM, anchor="mm")
    return img


def main():
    demo = subprocess.run([str(RAIZ / "bin" / "ara394"), "demo"],
                          capture_output=True, text=True, check=True).stdout
    linhas = [l for l in demo.splitlines() if l.strip()]
    # print.png: primeira folha da carta (linhas iniciais da demo)
    quadro(linhas[:14]).save(RAIZ / "assets" / "print.png")
    # demo.gif: folhas revelando as seções, ~15 s no total
    paginas = [linhas[i:i + 13] for i in range(0, len(linhas), 13)]
    quadros = []
    for pagina in paginas:
        for corte in range(2, len(pagina) + 1, 2):
            quadros.append(quadro(pagina[:corte], destaque=corte - 1))
        quadros.append(quadro(pagina))
    duracao = max(300, 15000 // len(quadros))
    quadros[0].save(RAIZ / "assets" / "demo.gif", save_all=True,
                    append_images=quadros[1:], duration=duracao, loop=0)
    print(f"{len(quadros)} quadros, {duracao} ms cada, "
          f"total {len(quadros) * duracao / 1000:.1f} s")
    return 0


if __name__ == "__main__":
    sys.exit(main())
