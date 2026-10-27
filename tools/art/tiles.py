"""Tileset 16x16. Las transiciones usan 'esquinas': cada tile se elige según
qué terreno hay en sus 4 esquinas (TL=8, TR=4, BL=2, BR=1), así los bordes salen redondeados.

Filas del atlas (16 columnas = las 16 máscaras):
  0: camino sobre pasto
  1: agua sobre pasto
  2: camino sobre pasto de bosque
  3: agua sobre pasto de bosque
  4: plaza de piedra sobre pasto
  5: decorados sueltos (variantes de pasto, flores, pasto alto, etc.)
"""
import math
from lib import *

T = 16

def tex_grass(x, y, rng, forest=False):
    k = "fgrass" if forest else "grass"
    r = rng.random()
    if r < 0.06:
        return P[k + "_l"]
    if r < 0.12:
        return P[k + "_d"]
    return P[k]

def tex_path(x, y, rng):
    r = rng.random()
    if r < 0.08:
        return P["path_l"]
    if r < 0.16:
        return P["path_d"]
    return P["path"]

def tex_water(x, y, rng, t=0):
    wave = math.sin((x * 0.9 + y * 0.35) + t) + math.sin(y * 1.3 - x * 0.2)
    if wave > 1.55:
        return P["water_l"]
    if wave < -1.6:
        return P["water_d"]
    return P["water"]

def tex_stone(x, y, rng):
    # adoquines de 4x4 con junta
    bx = (x + (2 if (y // 4) % 2 else 0)) % 4
    by = y % 4
    if by == 3 or bx == 3:
        return P["stone_d"]
    if by == 0 and bx < 2:
        return P["stone_l"]
    return P["stone"]

def corner_field(mask, x, y):
    """Valor 0..1 de 'terreno interior' en el píxel, interpolando las 4 esquinas."""
    tl = 1.0 if mask & 8 else 0.0
    tr = 1.0 if mask & 4 else 0.0
    bl = 1.0 if mask & 2 else 0.0
    br = 1.0 if mask & 1 else 0.0
    u = (x + 0.5) / T
    v = (y + 0.5) / T
    # suavizado para que las esquinas queden redondas
    u = u * u * (3 - 2 * u)
    v = v * v * (3 - 2 * v)
    top = tl * (1 - u) + tr * u
    bot = bl * (1 - u) + br * u
    return top * (1 - v) + bot * v

def transition_tile(mask, inner, outer, edge_in, edge_out, seed):
    img = canvas(T, T)
    rng = noise_rng(seed)
    vals = [[corner_field(mask, x, y) for x in range(T)] for y in range(T)]
    for y in range(T):
        for x in range(T):
            v = vals[y][x] + (rng.random() - 0.5) * 0.06
            if v >= 0.5:
                c = inner(x, y, rng)
                if v < 0.62 and edge_in is not None:
                    c = edge_in
            else:
                c = outer(x, y, rng)
                if v > 0.40 and edge_out is not None:
                    c = edge_out
            img.putpixel((x, y), c)
    return img

def deco_tiles():
    tiles = []
    # 0-2: variantes de pasto
    for i, forest in enumerate((False, False, False)):
        img = canvas(T, T)
        rng = noise_rng(900 + i)
        for y in range(T):
            for x in range(T):
                img.putpixel((x, y), tex_grass(x, y, rng))
        if i == 1:  # matitas
            for (x, y) in ((3, 6), (11, 11), (7, 13)):
                px(img, x, y, P["grass_d"]); px(img, x + 1, y - 1, P["grass_l"]); px(img, x + 2, y, P["grass_d"])
        if i == 2:  # flores
            for (x, y, c) in ((3, 4, "white"), (11, 6, "gold"), (6, 11, "red_l"), (13, 13, "white")):
                px(img, x, y, P[c]); px(img, x - 1, y, P[c]); px(img, x + 1, y, P[c]); px(img, x, y - 1, P[c]); px(img, x, y + 1, P["gold"] if c != "gold" else P["white"])
        tiles.append(img)
    # 3: pasto alto (zona de peligro) sobre pasto
    tiles.append(_tall_grass(False))
    # 4-6: pasto de bosque y variantes
    for i in range(3):
        img = canvas(T, T)
        rng = noise_rng(950 + i)
        for y in range(T):
            for x in range(T):
                img.putpixel((x, y), tex_grass(x, y, rng, True))
        if i == 1:
            for (x, y) in ((4, 5), (12, 10), (6, 13)):
                px(img, x, y, P["fgrass_dd"]); px(img, x + 1, y - 1, P["fgrass_l"]); px(img, x + 2, y, P["fgrass_dd"])
        if i == 2:
            for (x, y) in ((4, 4), (10, 9)):  # hongos chiquitos
                px(img, x, y, P["red"]); px(img, x + 1, y, P["red"]); px(img, x, y + 1, P["cream"])
                px(img, x - 1, y, P["red_d"])
        tiles.append(img)
    # 7: pasto alto de bosque
    tiles.append(_tall_grass(True))
    # 8: piso de madera (interior / muelle)
    img = canvas(T, T)
    for y in range(T):
        for x in range(T):
            c = P["wood"] if (y // 4) % 2 == 0 else P["wood_l"]
            if y % 4 == 3:
                c = P["wood_d"]
            if (x + (y // 4) * 5) % 8 == 7:
                c = P["wood_d"]
            img.putpixel((x, y), c)
    tiles.append(img)
    # 9: piedra plena
    img = canvas(T, T)
    rng = noise_rng(3)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), tex_stone(x, y, rng))
    tiles.append(img)
    return tiles

def _tall_grass(forest):
    k = "fgrass" if forest else "grass"
    img = canvas(T, T)
    rng = noise_rng(77 if forest else 66)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), P[k + "_d"])
    for i in range(14):
        x = rng.randrange(0, T)
        h = rng.randrange(4, 8)
        y0 = rng.randrange(h, T + 2)
        for j in range(h):
            yy = y0 - j
            xx = x + (1 if j > h // 2 and i % 2 else 0)
            px(img, xx % T, yy % T, P[k + "_l"] if j > h - 3 else P[k])
    return img

def build():
    rows = []
    sets = [
        (lambda x, y, r: tex_path(x, y, r), lambda x, y, r: tex_grass(x, y, r), P["path_d"], P["grass_d"]),
        (lambda x, y, r: tex_water(x, y, r), lambda x, y, r: tex_grass(x, y, r), P["foam"], P["grass_dd"]),
        (lambda x, y, r: tex_path(x, y, r), lambda x, y, r: tex_grass(x, y, r, True), P["path_d"], P["fgrass_dd"]),
        (lambda x, y, r: tex_water(x, y, r), lambda x, y, r: tex_grass(x, y, r, True), P["foam"], P["fgrass_dd"]),
        (lambda x, y, r: tex_stone(x, y, r), lambda x, y, r: tex_grass(x, y, r), P["stone_dd"], P["grass_d"]),
    ]
    atlas = canvas(T * 16, T * 6)
    for row, (inner, outer, ein, eout) in enumerate(sets):
        for mask in range(16):
            tile = transition_tile(mask, inner, outer, ein, eout, seed=row * 100 + mask)
            atlas.alpha_composite(tile, (mask * T, row * T))
    for i, tile in enumerate(deco_tiles()):
        atlas.alpha_composite(tile, (i * T, 5 * T))
    save(atlas, "tiles/terrain.png")

if __name__ == "__main__":
    build()
    print("tiles ok")
