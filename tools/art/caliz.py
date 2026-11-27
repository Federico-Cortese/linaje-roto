"""Santuario del Cáliz: la losa del pozo de Raíz Baja, el altar y las tres armas únicas."""
import math
from lib import *
from lib import _hash01
from objects import FRAMES, R

# Los cinco huecos de la losa (x, y) dentro de un cuadro de 28x18
_HOLES = ((5, 9), (9, 5), (14, 3), (19, 5), (23, 9))


def _slab_frame(lit):
    W, H = 28, 18
    img = canvas(W, H)
    rp, ro = R("piedra"), R("oro")
    # losa redonda con borde biselado
    for y in range(H):
        for x in range(W):
            nx, ny = (x + 0.5 - 14) / 13, (y + 0.5 - 9.5) / 7.5
            d = nx * nx + ny * ny
            if d > 1:
                continue
            if d > 0.78:
                v = 0.55 - 0.45 * nx - 0.55 * ny
            else:
                v = 0.62 - 0.12 * nx - 0.1 * ny + (_hash01(x // 3, y // 2, 61) - 0.5) * 0.12
            if y >= 14 and d > 0.6:
                v -= 0.25
            px(img, x, y, rp[band(v, 6, x, y, 0.1)])
    # grietas y musgo del pozo
    for (x, y) in ((4, 12), (5, 13), (22, 13), (23, 12), (11, 14), (12, 15)):
        px(img, x, y, rp[1])
    for (x, y) in ((3, 10), (4, 11), (24, 6), (25, 7)):
        px(img, x, y, P["leaf_d"])
    # el cáliz tallado (dorado cuando están los cinco)
    carve = [(x, 7) for x in range(11, 18)] + [(x, 8) for x in range(12, 17)] + [(14, 9), (14, 10), (14, 11)] + [(x, 12) for x in range(12, 17)]
    for (x, y) in carve:
        if lit >= 5:
            px(img, x, y, ro[3] if y in (7, 12) or x == 13 else ro[2])
        else:
            px(img, x, y, rp[1])
            if y < 12 and img.getpixel((x, y + 1)) not in [rp[1]]:
                pass
    if lit < 5:
        for x in range(11, 18):
            px(img, x, 6, rp[4])
    # los huecos: apagados u ocupados por un fragmento que brilla
    for i, (x, y) in enumerate(_HOLES):
        if i < lit:
            rect(img, x - 1, y, 3, 2, ro[2]); px(img, x, y, ro[4]); px(img, x + 1, y + 1, ro[1])
            px(img, x, y - 1, ro[3])
        else:
            rect(img, x - 1, y, 3, 2, rp[0]); hline(img, x - 1, y + 2, 3, rp[4])
    return img


def caliz_slab():
    """Hoja de 6 cuadros (0 a 5 fragmentos puestos)."""
    return sheet([_slab_frame(i) for i in range(6)], 6)


def caliz_slab_glow():
    """Brillo que se pone encima de la losa cuando están los cinco (titila desde el juego)."""
    img = canvas(28, 18)
    for y in range(18):
        for x in range(28):
            d = ((x + 0.5 - 14) / 13.5) ** 2 + ((y + 0.5 - 9) / 8.5) ** 2
            if d < 1.0:
                img.putpixel((x, y), (255, 236, 150, int(120 * (1 - d) ** 1.5)))
    return img


def caliz_altar_frame(t=0, n=FRAMES):
    """El Cáliz entero sobre su altar, como antes de la Quiebra. Brilla y suelta chispas."""
    W, H = 40, 46
    img = canvas(W, H)
    rs, ro = R("sillar"), R("oro")
    # gradas de piedra
    for (y0, y1, x0, x1) in ((38, 46, 2, 38), (30, 38, 6, 34)):
        for y in range(y0, y1):
            for x in range(x0, x1):
                v = 0.62 - 0.35 * (x - x0) / (x1 - x0) + (0.3 if y == y0 else 0) - (0.2 if y == y1 - 1 else 0)
                px(img, x, y, rs[band(v, 6, x, y, 0.1)])
    for x in (9, 16, 23, 30):
        px(img, x, 34, ro[1]); px(img, x, 33, ro[2])
    # pie y tallo
    for y in range(26, 30):
        for x in range(13, 27):
            px(img, x, y, ro[3] if y == 26 else (ro[2] if x < 22 else ro[1]))
    for y in range(16, 26):
        w = 2 if 19 <= y <= 22 else 3
        for x in range(20 - w, 20 + w):
            px(img, x, y, ro[3] if x < 19 else (ro[2] if x < 21 else ro[1]))
    hline(img, 17, 20, 6, ro[3])
    # copa
    for i in range(11):
        y = 5 + i
        half = 11 if i < 4 else 11 - (i - 3) * 1.2
        for x in range(W):
            dx = x + 0.5 - 20
            if abs(dx) > half:
                continue
            u = dx / half
            v = 0.72 - 0.4 * u - 0.15 * i / 10
            if i == 0:
                v = 0.95
            px(img, x, y, ro[band(v, 5, x, y, 0.1)])
    for x in range(10, 30):
        px(img, x, 6, ro[1] if 12 < x < 28 else ro[2])
    # el hueco del corazón (lo tiene Varek)
    rg = R("grieta")
    rect(img, 18, 9, 4, 3, rg[0]); px(img, 19, 10, rg[2 + (1 if t % n < n // 2 else 0)])
    # las cinco vetas de los fragmentos
    for (x, y) in ((11, 8), (14, 11), (25, 11), (28, 8), (20, 14)):
        px(img, x, y, ro[4])
    outline(img)
    # chispas que giran alrededor del cáliz
    for p in range(5):
        a = math.tau * (p / 5 + t / n * 0.25)
        x = 20 + 16 * math.cos(a)
        y = 10 + 5 * math.sin(a) - 4
        if 0 <= int(y) < H and img.getpixel((int(x), int(y)))[3] == 0:
            px(img, int(x), int(y), ro[4] if math.sin(a) > 0 else ro[2])
    # destello en el borde
    k = t % n
    if k < 3:
        px(img, 12 + k * 6, 5, P["white"])
    return img


def caliz_altar():
    return caliz_altar_frame(0)


# --------------------------------------------------------------- íconos 16x16
def icon_yunque():
    """Espada de los mil guerreros (fuerza): hoja ancha con guarda dorada y el cáliz en el pomo."""
    img = canvas(16, 16)
    for i in range(11):
        x, y = 4 + i, 11 - i
        px(img, x, y, P["iron_l"]); px(img, x + 1, y, P["iron"]); px(img, x + 1, y + 1, P["iron_d"])
    px(img, 14, 0, P["white"]); px(img, 9, 5, P["white"])
    for (x, y) in ((2, 9), (3, 10), (4, 11), (6, 13), (7, 14), (5, 12)):
        px(img, x, y, P["gold"])
    px(img, 3, 9, P["gold_l"])
    for i in range(3):
        px(img, 2 + i, 12 + i, P["wood_d"])
    px(img, 1, 15, P["purple_l"]); px(img, 2, 15, P["gold_d"])
    return outline(img)

def icon_astro():
    """Cetro del Astro Dormido (magia)."""
    img = canvas(16, 16)
    for i in range(10):
        px(img, 3 + i, 14 - i, P["gold_d"] if i % 3 else P["gold"])
    shade_ellipse(img, 12, 4, 3, 3, P["astral"], P["astral_l"], P["astral_d"])
    for (x, y) in ((12, 0), (12, 8), (8, 4), (15, 4)):
        px(img, x, y, P["gold_l"])
    px(img, 12, 4, P["white"]); px(img, 11, 3, P["gold_l"])
    return outline(img)

def icon_niebla():
    """Cuchillo de los mil augurios (agilidad): un cuchillo curvo de bruma."""
    img = canvas(16, 16)
    for i in range(9):
        x, y = 5 + i, 11 - i - (1 if i > 5 else 0)
        px(img, x, y, P["ghost"]); px(img, x + 1, y, P["canal_l"]); px(img, x, y + 1, P["canal"])
    px(img, 14, 1, P["white"])
    hline(img, 3, 11, 5, P["gold"])
    px(img, 3, 13, P["canal_d"]); px(img, 4, 12, P["canal_d"]); px(img, 2, 14, P["purple_l"])
    for (x, y) in ((13, 8), (11, 12), (9, 13)):
        px(img, x, y, P["ghost_d"])
    return outline(img)

ICONS = {"caliz_yunque": icon_yunque, "caliz_astro": icon_astro, "caliz_niebla": icon_niebla}

def build():
    save(caliz_slab(), "objects/caliz_slab.png")
    save(caliz_slab_glow(), "objects/caliz_slab_glow.png")
    save(caliz_altar(), "objects/caliz_altar.png")
    save(sheet([caliz_altar_frame(t) for t in range(FRAMES)], FRAMES), "objects/caliz_altar_anim.png")
    for name, fn in ICONS.items():
        save(fn(), f"items/{name}.png")

if __name__ == "__main__":
    build()
    print("caliz ok")
