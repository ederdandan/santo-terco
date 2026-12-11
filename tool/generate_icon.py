#!/usr/bin/env python3
"""Gera o ícone do Santo Terço: terço dourado (contas em círculo +
crucifixo pendurado) sobre fundo bordô, nas cores do app.

Saídas:
  assets/icon/santo-terco-icon.png          512x512 (fonte, fundo bordô)
  android/.../mipmap-*/ic_launcher.png      48/72/96/144/192 (legado)
  android/.../drawable-xxxhdpi/ic_launcher_foreground.png  432x432
      (foreground do ícone adaptativo, transparente, zona segura)
"""
import math
import os

from PIL import Image, ImageDraw

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(APP, "android", "app", "src", "main", "res")

BORDEAUX = (0x6B, 0x1D, 0x2F, 255)
BORDEAUX_DARK = (0x54, 0x15, 0x24, 255)
GOLD = (0xD4, 0xAF, 0x37, 255)
GOLD_DARK = (0xB8, 0x86, 0x0B, 255)
PARCHMENT = (0xF9, 0xF5, 0xEB, 255)
SS = 4  # supersampling


def bead(draw, cx, cy, r, fill=GOLD):
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)
    # brilho
    hr = r * 0.38
    hx, hy = cx - r * 0.32, cy - r * 0.36
    draw.ellipse([hx - hr, hy - hr, hx + hr, hy + hr],
                 fill=(0xF3, 0xDF, 0x9A, 255))


def rrect(draw, box, radius, fill):
    x0,y0,x1,y1=box
    r=max(0.0, min(radius, (x1-x0-2)/2, (y1-y0-2)/2))
    if r<=0.5:
        draw.rectangle(box, fill=fill)
    else:
        draw.rounded_rectangle(box, radius=r, fill=fill)


def draw_rosary(draw, size):
    """Desenha o terço centrado num quadrado de lado `size` (coords já
    multiplicadas pelo supersampling por quem chama)."""
    s = size / 512.0
    cx, cy, radius = 256 * s, 208 * s, 138 * s

    # fio do círculo
    w = max(2, int(7 * s))
    draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius],
                 outline=GOLD_DARK, width=w)

    # contas do círculo (20 contas; a de baixo é a maior, de junção)
    n = 20
    for i in range(n):
        ang = -math.pi / 2 + i * 2 * math.pi / n
        x = cx + radius * math.cos(ang)
        y = cy + radius * math.sin(ang)
        is_bottom = (i == n // 2)
        is_top = (i == 0)
        r = (26 if is_bottom else 21 if is_top else 17) * s
        bead(draw, x, y, r)

    # medalhão no centro: cruz pequena em pergaminho dentro de círculo
    mr = 44 * s
    draw.ellipse([cx - mr, cy - mr, cx + mr, cy + mr], fill=PARCHMENT)
    draw.ellipse([cx - mr, cy - mr, cx + mr, cy + mr],
                 outline=GOLD_DARK, width=max(2, int(6 * s)))
    # cruz do medalhão (bordô)
    vw, vh = 13 * s, 56 * s
    hw, hy = 38 * s, cy - 10 * s
    rrect(draw, [cx - vw / 2, cy - vh / 2, cx + vw / 2, cy + vh / 2],
                           5 * s, BORDEAUX)
    rrect(draw, [cx - hw / 2, hy - vw / 2, cx + hw / 2, hy + vw / 2],
                           5 * s, BORDEAUX)

    # fio que desce da conta de junção até a cruz
    bottom_y = cy + radius
    draw.line([cx, bottom_y, cx, 428 * s], fill=GOLD_DARK, width=w)
    bead(draw, cx, 382 * s, 16 * s)
    bead(draw, cx, 414 * s, 16 * s)

    # crucifixo pendurado
    top, bottom = 428 * s, 500 * s
    bar_y = 452 * s
    vw = 20 * s
    hw = 64 * s
    rrect(draw, [cx - vw / 2, top, cx + vw / 2, bottom],
                           8 * s, GOLD)
    rrect(draw, [cx - hw / 2, bar_y - vw / 2, cx + hw / 2, bar_y + vw / 2],
                           8 * s, GOLD)


def make_icon(size, background=True, scale=1.0):
    big = size * SS
    if background:
        img = Image.new("RGBA", (big, big), BORDEAUX)
        d = ImageDraw.Draw(img)
        # halo sutil atrás do terço
        r = big * 0.46
        d.ellipse([big / 2 - r, big * 0.44 - r, big / 2 + r, big * 0.44 + r],
                  fill=BORDEAUX_DARK)
    else:
        img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
    if scale == 1.0:
        draw_rosary(d, big)
    else:
        layer = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        draw_rosary(ImageDraw.Draw(layer), big)
        inner = int(big * scale)
        layer = layer.resize((inner, inner), Image.LANCZOS)
        off = (big - inner) // 2
        img.alpha_composite(layer, (off, off - int(big * 0.02)))
    return img.resize((size, size), Image.LANCZOS)


def main():
    src = make_icon(512, background=True)
    out = os.path.join(APP, "assets", "icon", "santo-terco-icon.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    src.save(out)
    print("fonte:", out, src.size)

    for density, size in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96),
                          ("xxhdpi", 144), ("xxxhdpi", 192)]:
        dst = os.path.join(RES, f"mipmap-{density}", "ic_launcher.png")
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        make_icon(size, background=True).save(dst)
        print("mipmap:", dst, size)

    # Foreground adaptativo: transparente, terço dentro da zona segura.
    fg_dir = os.path.join(RES, "drawable-xxxhdpi")
    os.makedirs(fg_dir, exist_ok=True)
    fg = os.path.join(fg_dir, "ic_launcher_foreground.png")
    make_icon(432, background=False, scale=0.78).save(fg)
    print("foreground adaptativo:", fg, 432)


if __name__ == "__main__":
    main()
