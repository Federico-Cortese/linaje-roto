"""Santuario del Cáliz: la losa del pozo de Raíz Baja, el altar y las tres armas únicas."""
from lib import *

# Los cinco huecos de la losa (x, y) dentro de un cuadro de 28x18
_HOLES = ((5, 9), (9, 5), (14, 3), (19, 5), (23, 9))

def _slab_frame(lit):
    img = canvas(28, 18)
    ellipse(img, 14, 10, 13, 7, P["stone_d"])
    ellipse(img, 14, 9.5, 12, 6.5, P["stone"])
    ellipse(img, 14, 8.5, 10, 5, P["stone_l"])
    # grietas
    for (x, y) in ((4, 12), (5, 13), (22, 13), (23, 12), (11, 14)):
        px(img, x, y, P["stone_dd"])
    # el cáliz tallado
    hline(img, 11, 7, 7, P["stone_dd"]); hline(img, 12, 8, 5, P["stone_dd"])
    vline(img, 14, 9, 3, P["stone_dd"]); hline(img, 12, 12, 5, P["stone_dd"])
    if lit >= 5:
        hline(img, 12, 7, 5, P["gold"]); hline(img, 13, 8, 3, P["gold_l"])
        vline(img, 14, 9, 3, P["gold"]); hline(img, 13, 12, 3, P["gold"])
    # los huecos: apagados u ocupados por un fragmento que brilla
    for i, (x, y) in enumerate(_HOLES):
        if i < lit:
            rect(img, x - 1, y, 3, 2, P["gold"]); px(img, x, y, P["gold_l"])
            px(img, x, y - 1, P["gold_l"])
        else:
            rect(img, x - 1, y, 3, 2, P["stone_dd"])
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

def caliz_altar():
    """El Cáliz entero sobre su altar, como antes de la Quiebra."""
    img = canvas(40, 46)
    # gradas
    rect(img, 2, 38, 36, 8, P["cstone_d"]); hline(img, 2, 38, 36, P["cstone"])
    rect(img, 6, 30, 28, 8, P["cstone"]); hline(img, 6, 30, 28, P["cstone_l"])
    for x in (8, 16, 24, 31):
        px(img, x, 34, P["gold_d"])
    # pie del cáliz
    rect(img, 13, 26, 14, 4, P["gold_d"]); rect(img, 14, 26, 12, 1, P["gold"])
    rect(img, 18, 16, 4, 10, P["gold"]); vline(img, 18, 16, 10, P["gold_l"])
    # copa
    for i in range(10):
        w = 22 - i * 2 if i > 3 else 22
        hline(img, 20 - w // 2, 6 + i, w, P["gold"] if i < 7 else P["gold_d"])
    hline(img, 9, 6, 22, P["gold_l"]); hline(img, 10, 7, 20, P["gold_l"])
    # el hueco del corazón (lo tiene Varek)
    rect(img, 18, 9, 4, 3, P["rift"]); px(img, 19, 10, P["rift_glow"])
    # las cinco vetas de los fragmentos
    for (x, y) in ((11, 8), (14, 11), (25, 11), (28, 8), (20, 14)):
        px(img, x, y, P["white"])
    # chispas
    for (x, y) in ((6, 2), (33, 3), (20, 0), (3, 12), (36, 14)):
        px(img, x, y, P["gold_l"])
    return outline(img)

# --------------------------------------------------------------- íconos 16x16
def icon_yunque():
    """Martillo del Primer Yunque (fuerza)."""
    img = canvas(16, 16)
    for i in range(10):
        px(img, 3 + i, 14 - i, P["wood_d"] if i < 3 else P["wood"])
    # cabeza
    for k in range(5):
        hline(img, 7 + k, 2 + k, 1, P["iron_l"])
    rect(img, 8, 1, 7, 5, P["iron"]); rect(img, 8, 1, 7, 1, P["iron_l"]); rect(img, 8, 5, 7, 1, P["iron_d"])
    rect(img, 10, 2, 3, 3, P["gold"]); px(img, 11, 3, P["gold_l"])
    px(img, 2, 15, P["gold_d"])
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
    """Colmillos de la Niebla Antigua (agilidad): dagas gemelas de bruma."""
    img = canvas(16, 16)
    def one(ox, oy):
        for i in range(7):
            px(img, ox + 5 + i, oy + 9 - i, P["ghost"]); px(img, ox + 6 + i, oy + 9 - i, P["canal_l"])
        hline(img, ox + 3, oy + 9, 4, P["gold"])
        px(img, ox + 3, oy + 11, P["canal_d"]); px(img, ox + 4, oy + 10, P["canal_d"])
    one(-3, 5); one(2, -2)
    for (x, y) in ((13, 9), (14, 11), (12, 13)):
        px(img, x, y, P["ghost_d"])
    return outline(img)

ICONS = {"caliz_yunque": icon_yunque, "caliz_astro": icon_astro, "caliz_niebla": icon_niebla}

def build():
    save(caliz_slab(), "objects/caliz_slab.png")
    save(caliz_slab_glow(), "objects/caliz_slab_glow.png")
    save(caliz_altar(), "objects/caliz_altar.png")
    for name, fn in ICONS.items():
        save(fn(), f"items/{name}.png")

if __name__ == "__main__":
    build()
    print("caliz ok")
