"""Zonas ocultas: Veta Profunda (minas) y Cumbre del Cuervo (Paso).

Enemigos nuevos hechos a partir de los dibujos de enemigos.py con otra paleta (y más grandes
los jefes), fondos de combate a partir de los de fondos_combate.py, la grieta y la escalera
de entrada, y los íconos del Ferrastral, la armadura forjada y los accesorios de la Centinela.

Deja lo mismo que enemigos.py: battle/enemy_<id>.png (2 cuadros) + _anim.png (FRAMES cuadros),
y para los jefes objects/<id>_map.png (2 cuadros, el NPC del mapa)."""
import colorsys
import math
from lib import *
import enemigos as en
import items as it
from objects import R


# ---------------------------------------------------------------- recolor
def recolor(img, hue=None, shift=0.0, sat=1.0, val=1.0, mix=1.0, keep_dark=0.12):
    """Cambia los colores de un dibujo. hue (0..1) lleva todo a ese tono (mix = cuánto);
    shift corre el tono. Los casi negros (contornos) quedan igual."""
    out = img.copy()
    px_ = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px_[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if v < keep_dark:
                continue
            if hue is not None:
                d = ((hue - h + 0.5) % 1.0) - 0.5
                h = (h + d * mix) % 1.0
            h = (h + shift) % 1.0
            s = min(1.0, s * sat)
            v = min(1.0, v * val)
            r2, g2, b2 = colorsys.hsv_to_rgb(h, s, v)
            px_[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return out


def bigger(frames, k):
    return [f.resize((int(f.width * k), int(f.height * k)), resample=0) for f in frames]


def glint(frames, color, spots, period=8):
    """Brillitos que titilan (cristales, nieve) en lugares fijos."""
    out = []
    for i, f in enumerate(frames):
        f = f.copy()
        for j, (x, y) in enumerate(spots):
            if (i + j * 3) % period < period // 2 and 0 <= x < f.width and 0 <= y < f.height and f.getpixel((x, y))[3] > 0:
                f.putpixel((x, y), color)
        out.append(f)
    return out


# ---------------------------------------------------------------- enemigos
CRISTAL = hexc("8fe0ff")
FERRA = 0.74  # violeta del Ferrastral


def murcielago_cristal():
    fr = [recolor(f, hue=0.53, sat=0.9, val=1.15, mix=0.9) for f in en.murcielago_frames()]
    return glint(fr, CRISTAL, [(10, 8), (20, 6), (14, 12), (26, 10)])


def golem_ferrastral():
    fr = [recolor(f, hue=FERRA, sat=2.2, val=0.95, mix=0.9) for f in en.golem_frames()]
    return glint(fr, hexc("e6d2ff"), [(12, 14), (22, 20), (16, 30), (28, 12)])


def minero_perdido():
    return [recolor(f, hue=0.11, sat=0.8, val=1.0, mix=0.8) for f in en.espectro_frames()]


def coloso_ferrastral():
    fr = [recolor(f, hue=FERRA, sat=1.5, val=1.1, mix=1.0) for f in en.golem_frames()]
    fr = bigger(fr, 1.6)
    return glint(fr, hexc("f4e8ff"), [(18, 20), (34, 30), (26, 46), (44, 18), (12, 40), (40, 52)], period=6)


def lobo_nieve():
    return [recolor(f, hue=0.58, sat=0.25, val=1.45, mix=1.0) for f in en.lobo_frames()]


def espiritu_ventisca():
    fr = [recolor(f, hue=0.52, sat=0.6, val=1.25, mix=1.0) for f in en.espectro_frames()]
    return glint(fr, hexc("ffffff"), [(6, 10), (24, 6), (16, 22), (28, 18)])


def bandido_cumbre():
    return [recolor(f, hue=0.07, sat=0.9, val=1.0, mix=0.6) for f in en.ladron_frames()]


def centinela():
    return [recolor(f, hue=0.09, sat=0.55, val=0.95, mix=0.75) for f in en.selene_frames()]


ENEMIES = {
    "murcielago_cristal": murcielago_cristal,
    "golem_ferrastral": golem_ferrastral,
    "minero_perdido": minero_perdido,
    "coloso_ferrastral": coloso_ferrastral,
    "lobo_nieve": lobo_nieve,
    "espiritu_ventisca": espiritu_ventisca,
    "bandido_cumbre": bandido_cumbre,
    "la_centinela": centinela,
}
# Jefes que también aparecen en el mapa (NPC con el que peleás)
MAP_SPRITES = {"coloso_ferrastral": "coloso_map", "la_centinela": "centinela_map"}


# ---------------------------------------------------------------- fondos de combate
def fondos():
    """Veta: la mina teñida de violeta. Cumbre: el bosque cubierto de nieve."""
    import os
    base = os.path.join(OUT, "battle")
    from PIL import Image
    res = {}
    for src, dst, kw in [("bg_mine", "bg_veta", dict(hue=FERRA, sat=0.85, val=0.92, mix=0.4)),
                         ("bg_forest", "bg_cumbre", dict(hue=0.58, sat=0.35, val=1.18, mix=0.7))]:
        for suf in ("", "_anim"):
            p = os.path.join(base, f"{src}{suf}.png")
            if os.path.exists(p):
                res[f"battle/{dst}{suf}.png"] = recolor(Image.open(p).convert("RGBA"), **kw)
    return res


# ---------------------------------------------------------------- objetos del mapa
def grieta_veta():
    """La grieta del fondo de la mina: roca, un hueco negro y vetas violetas que brillan. 40x40."""
    W, H = 40, 40
    img = canvas(W, H)
    rc = R("cueva")
    for y in range(H):
        for x in range(W):
            d = ((x - 20) / 19.5) ** 2 + ((y - 24) / 16) ** 2
            if d <= 1.0:
                v = 0.65 - 0.35 * (x - 20) / 20 - 0.25 * (y - 8) / 32
                img.putpixel((x, y), rc[band(v, len(rc), x, y, 0.25)])
    # hueco
    for y in range(12, 40):
        for x in range(W):
            w = 3 + int((y - 12) * 0.32)
            if abs(x - 20 + (y % 5 == 0)) <= w:
                img.putpixel((x, y), P["chasm"] if abs(x - 20) < w else rc[0])
    # vetas de ferrastral
    for (x, y, c) in ((8, 20, "purple_l"), (9, 21, "purple"), (30, 18, "purple_l"), (31, 19, "purple"), (12, 30, "purple"),
                      (28, 29, "purple_l"), (20, 9, "white"), (6, 27, "purple_l"), (34, 25, "purple_l")):
        px(img, x, y, P[c])
    return outline(img)


def escalones_cumbre():
    """Escalera tallada en el acantilado, con nieve en cada escalón. 32x56."""
    W, H = 32, 56
    img = canvas(W, H)
    rp = R("piedra")
    rn = R("nieve")
    for i in range(9):
        y0 = H - 6 - i * 6
        x0 = 4 + (i % 2)
        w = W - 8 - (i % 2) * 2
        for y in range(y0, y0 + 6):
            for x in range(x0, x0 + w):
                v = 0.7 - 0.4 * (y - y0) / 6 - 0.15 * (x - x0) / w
                img.putpixel((x, y), rp[band(v, len(rp), x, y, 0.2)])
        hline(img, x0, y0, w, rn[3])
        hline(img, x0 + 1, y0 + 1, w - 3, rn[2])
    for y in range(H):
        px(img, 3, y, rp[1]); px(img, W - 4, y, rp[1])
    return outline(img)


# ---------------------------------------------------------------- íconos
def _tint(img, hue, sat=1.2, val=1.05, mix=0.8):
    return recolor(img, hue=hue, sat=sat, val=val, mix=mix)


def ferrastral_icon():
    img = canvas(16, 16)
    shade_ellipse(img, 8, 9, 5.5, 4.5, P["purple"], P["purple_l"], P["purple_d"])
    for (x, y) in ((6, 6), (9, 5), (11, 8), (5, 10), (8, 12)):
        px(img, x, y, P["white"])
    rect(img, 7, 2, 2, 3, P["purple_l"]); px(img, 8, 1, P["white"])
    return outline(img)


def _set(piece, cls):
    # caballero: acero violeta · mago: tela astral · asesino: cuero oscuro con filo violeta
    base = {
        ("casco", "caballero"): lambda: it.helmet("iron"), ("casco", "mago"): lambda: it.helmet("hood"), ("casco", "asesino"): lambda: it.helmet("fancy"),
        ("pechera", "caballero"): lambda: it.chest("plate"), ("pechera", "mago"): lambda: it.chest("arcane"), ("pechera", "asesino"): lambda: it.chest("mail"),
        ("pantalones", "caballero"): lambda: it.pants("iron"), ("pantalones", "mago"): lambda: it.pants("silver"), ("pantalones", "asesino"): lambda: it.pants("leather"),
        ("botas", "caballero"): lambda: it.boots("old"), ("botas", "mago"): lambda: it.boots("wind"), ("botas", "asesino"): lambda: it.boots("old"),
    }[(piece, cls)]()
    hue, sat, val = {"caballero": (FERRA, 0.9, 1.15), "mago": (0.66, 1.3, 1.1), "asesino": (0.8, 0.8, 0.8)}[cls]
    img = _tint(base, hue, sat, val, 0.9)
    # chispa de ferrastral
    px(img, 12, 3, P["white"]); px(img, 11, 4, P["purple_l"])
    return img


def accesorio(cls):
    if cls == "guerrero":
        img = it.ring("red", "gold")
        img = _tint(img, 0.0, 1.2, 1.0, 0.3)
    elif cls == "mago":
        img = it.amulet("caliz")
        img = _tint(img, 0.6, 1.2, 1.1, 0.7)
    else:
        img = it.amulet("feather")
        img = _tint(img, 0.75, 1.0, 1.0, 0.5)
    px(img, 13, 2, P["white"]); px(img, 2, 13, P["gold_l"])
    return img


PIECES = ("casco", "pechera", "pantalones", "botas")
CLASSES = ("caballero", "mago", "asesino")


def icons():
    res = {"items/ferrastral.png": ferrastral_icon()}
    for p in PIECES:
        for c in CLASSES:
            res[f"items/{p}_ferrastral_{c}.png"] = _set(p, c)
    for c in ("guerrero", "mago", "asesino"):
        res[f"items/sello_centinela_{c}.png"] = accesorio(c)
    return res


# ---------------------------------------------------------------- build
def build(only=None):
    for name, fn in ENEMIES.items():
        if only and name not in only:
            continue
        fr = fn()
        save(sheet([fr[0], fr[len(fr) // 2]], 2), f"battle/enemy_{name}.png")
        save(sheet(fr, len(fr)), f"battle/enemy_{name}_anim.png")
        if name in MAP_SPRITES:
            m = fr if name != "coloso_ferrastral" else bigger(fr, 0.75)
            save(sheet([m[0], m[len(m) // 2]], 2), f"objects/{MAP_SPRITES[name]}.png")
    if only:
        return
    for path, img in fondos().items():
        save(img, path)
    save(grieta_veta(), "objects/grieta_veta.png")
    save(escalones_cumbre(), "objects/escalones_cumbre.png")
    for path, img in icons().items():
        save(img, path)


if __name__ == "__main__":
    import sys
    build(sys.argv[1:] or None)
    print("zonas ocultas ok")
