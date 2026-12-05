"""Trofeos de la revancha de jefes: un accesorio único por jefe, 16x16."""
from lib import *
import items as it
from zonas_ocultas import recolor


def _chain(img, c="gold_d"):
    for i in range(6):
        px(img, 3 + i, 1 + i // 2, P[c]); px(img, 12 - i, 1 + i // 2, P[c])


def rey_gelatino():
    """Corazón de Gelatina: gota verde con una coronita."""
    img = canvas(16, 16)
    shade_ellipse(img, 8, 10, 4.5, 4, P["slime"], P["slime_l"], P["slime_d"])
    for y in range(4, 8):
        hline(img, 8 - (y - 4) // 2, y, 1 + (y - 4), P["slime"])
    px(img, 6, 9, P["slime_hl"]); px(img, 7, 8, P["slime_hl"])
    for x in (5, 8, 11):
        px(img, x, 1, P["gold_l"])
    hline(img, 5, 2, 7, P["gold"]); hline(img, 5, 3, 7, P["gold_d"])
    return it._done(img)


def bruja_cenagosa():
    """Amuleto del Lodazal: gema de pantano colgando."""
    img = canvas(16, 16)
    _chain(img, "wood_d")
    shade_ellipse(img, 8, 10, 3.6, 4, P["bog"], P["bog_l"], P["bog_d"])
    px(img, 7, 8, P["bog_foam"]); px(img, 9, 12, P["green_l"])
    for x, y in ((4, 13), (12, 7), (11, 14)):
        px(img, x, y, P["green_l"])
    return it._done(img)


def capataz_brunn():
    """Eslabón del Capataz: dos eslabones de hierro."""
    img = canvas(16, 16)
    for cx, cy in ((6, 6), (10, 10)):
        ellipse(img, cx, cy, 4, 3, P["iron"])
        ellipse(img, cx, cy, 2.2, 1.4, (0, 0, 0, 0))
    px(img, 4, 4, P["iron_l"]); px(img, 8, 8, P["iron_l"]); px(img, 12, 12, P["iron_d"])
    px(img, 3, 6, P["gold_l"])
    return it._done(img)


def la_archivista():
    """Marcapáginas Astral: cinta azul con una estrella."""
    img = canvas(16, 16)
    for y in range(1, 15):
        hline(img, 5, y, 6, P["blue"] if y < 13 else (0, 0, 0, 0))
        px(img, 5, y, P["blue_l"]); px(img, 10, y, P["blue_d"])
    px(img, 5, 13, P["blue"]); px(img, 6, 14, P["blue"]); px(img, 9, 14, P["blue"]); px(img, 10, 13, P["blue"])
    for dx, dy in ((0, -2), (0, 2), (-2, 0), (2, 0), (0, -1), (0, 1), (-1, 0), (1, 0), (0, 0)):
        px(img, 8 + dx, 6 + dy, P["gold_l"] if (dx, dy) != (0, 0) else P["white"])
    return it._done(img)


def la_centinela():
    """Insignia de la Centinela: escudito dorado con alas de cuervo."""
    img = recolor(it.shield("iron"), hue=0.12, sat=1.8, val=1.0, mix=1.0)
    for x, y in ((1, 5), (2, 4), (14, 5), (13, 4), (1, 6), (14, 6)):
        px(img, x, y, P["slate_d"])
    return img


def capitana_selene():
    """Broche de Selene: plata con una luna."""
    img = canvas(16, 16)
    shade_ellipse(img, 8, 8, 6, 6, P["iron"], P["iron_l"], P["iron_d"])
    shade_ellipse(img, 8, 8, 4, 4, P["blue_d"], P["blue"], P["blue_d"])
    ellipse(img, 7, 8, 2.6, 2.8, P["white"])
    ellipse(img, 8, 7, 2.3, 2.6, P["blue_d"])
    return it._done(img)


def coloso_ferrastral():
    """Núcleo del Coloso: brasa roja en un marco de hierro."""
    img = canvas(16, 16)
    rect(img, 3, 3, 10, 10, P["iron_d"])
    rect(img, 4, 4, 8, 8, P["iron"])
    shade_ellipse(img, 8, 8, 3.2, 3.2, P["red"], P["red_l"], P["red_d"])
    px(img, 7, 7, P["gold_l"])
    for x, y in ((3, 3), (12, 3), (3, 12), (12, 12)):
        px(img, x, y, P["gold"])
    return it._done(img)


def duque_varek():
    """Sello Roto de Varek: medallón violeta partido al medio."""
    img = canvas(16, 16)
    _chain(img)
    shade_ellipse(img, 8, 9, 5, 5, P["purple"], P["purple_l"], P["purple_d"])
    ellipse(img, 8, 9, 2.2, 2.2, P["gold"])
    for x, y in ((9, 4), (8, 6), (9, 8), (7, 10), (8, 12), (7, 14)):
        px(img, x, y, P["black"])
    return it._done(img)


TROFEOS = {"rey_gelatino": rey_gelatino, "bruja_cenagosa": bruja_cenagosa, "capataz_brunn": capataz_brunn,
           "la_archivista": la_archivista, "la_centinela": la_centinela, "capitana_selene": capitana_selene,
           "coloso_ferrastral": coloso_ferrastral, "duque_varek": duque_varek}


def build():
    for boss, fn in TROFEOS.items():
        save(fn(), f"items/trofeo_{boss}.png")


if __name__ == "__main__":
    build()
    print("trofeos ok")
