"""Tileset 16x16. Las transiciones usan 'esquinas': cada tile se elige según
qué terreno hay en sus 4 esquinas (TL=8, TR=4, BL=2, BR=1), así los bordes salen redondeados.

Filas del atlas (16 columnas = las 16 máscaras):
  0: camino sobre pasto
  1: agua sobre pasto
  2: camino sobre pasto de bosque
  3: agua sobre pasto de bosque
  4: plaza de piedra sobre pasto
  5: decorados sueltos (variantes de pasto, flores, pasto alto, etc.)
  6: barro sobre pasto del pantano
  7: agua del pantano sobre pasto del pantano
  8: decorados del pantano (pasto, juncos altos, nenúfar, pasarela)
  9: grava sobre pasto de montaña
 10: agua helada sobre pasto de montaña
 11: tierra (camino de la mina) sobre piso de cueva
 12: abismo sobre piso de cueva
 13: decorados de montaña y mina
 14: alfombra astral sobre mármol (Archivo)      15: vacío estelar sobre mármol
 16: decorados del Archivo (mármol, papeles = peligro)
 17: adoquines sobre tierra de la Niebla (Barrios) 18: canal sobre tierra
 19: decorados de los Barrios (tierra, basura = peligro)
 20: alfombra roja sobre piedra de castillo (Ciudadela) 21: grieta del Cáliz sobre piedra
 22: decorados de la Ciudadela (piedra, piso agrietado = peligro)
"""
import math
from lib import *

T = 16

def tex_grass(x, y, rng, forest=False):
    k = "fgrass" if forest else "grass"
    r = rng.random()
    if r < 0.04:
        return P[k + "_l"]
    if r < 0.08:
        return P[k + "_d"]
    return P[k]

def tex_path(x, y, rng):
    r = rng.random()
    if r < 0.025:
        return P["path_l"]
    if r < 0.05:
        return P["path_d"]
    return P["path"]

def tex_sgrass(x, y, rng):
    r = rng.random()
    if r < 0.07:
        return P["sgrass_l"]
    if r < 0.15:
        return P["sgrass_d"]
    return P["sgrass"]

def tex_mud(x, y, rng):
    r = rng.random()
    if r < 0.03:
        return P["mud_l"]
    if r < 0.07:
        return P["mud_d"]
    return P["mud"]

def tex_agrass(x, y, rng):
    r = rng.random()
    if r < 0.04:
        return P["agrass_l"]
    if r < 0.08:
        return P["agrass_d"]
    return P["agrass"]

def tex_gravel(x, y, rng):
    r = rng.random()
    if r < 0.05:
        return P["gravel_l"]
    if r < 0.10:
        return P["gravel_d"]
    return P["gravel"]

def tex_ice(x, y, rng, t=0):
    wave = math.sin((x * 0.6 + y * 0.3) + t) + math.sin(y * 0.9 - x * 0.25)
    if wave > 1.6:
        return P["ice_l"]
    if wave < -1.6:
        return P["ice_d"]
    return P["ice"]

def tex_cave(x, y, rng):
    r = rng.random()
    if r < 0.05:
        return P["cave_l"]
    if r < 0.10:
        return P["cave_d"]
    return P["cave"]

def tex_dirt(x, y, rng):
    r = rng.random()
    if r < 0.03:
        return P["dirt_l"]
    if r < 0.07:
        return P["dirt_d"]
    return P["dirt"]

def tex_chasm(x, y, rng):
    return P["chasm"] if rng.random() > 0.03 else P["cave_dd"]

def _tex3(base, rng, a=0.04, b=0.08):
    r = rng.random()
    if r < a:
        return P[base + "_l"]
    if r < b:
        return P[base + "_d"]
    return P[base]

def tex_marble(x, y, rng):
    # losas grandes de 8x8 con junta suave
    if x % 8 == 7 or y % 8 == 7:
        return P["marble_d"]
    return _tex3("marble", rng, 0.03, 0.05)

def tex_carpet(x, y, rng):
    return _tex3("astral", rng, 0.03, 0.06)

def tex_void(x, y, rng):
    r = rng.random()
    if r < 0.02:
        return P["white"]
    if r < 0.05:
        return P["void_l"]
    return P["void"]

def tex_nground(x, y, rng):
    return _tex3("nground", rng, 0.05, 0.10)

def tex_cobble(x, y, rng):
    bx = (x + (3 if (y // 5) % 2 else 0)) % 6
    by = y % 5
    if by == 4 or bx == 5:
        return P["cobble_d"]
    if by == 0 and bx < 3:
        return P["cobble_l"]
    return P["cobble"]

def tex_canal(x, y, rng, t=0):
    wave = math.sin((x * 0.5 + y * 0.3) + t) + math.sin(y * 0.8 - x * 0.2)
    if wave > 1.65:
        return P["canal_l"]
    if wave < -1.6:
        return P["canal_d"]
    return P["canal"]

def tex_cstone(x, y, rng):
    bx = (x + (4 if (y // 8) % 2 else 0)) % 8
    if y % 8 == 7 or bx == 7:
        return P["cstone_d"]
    return _tex3("cstone", rng, 0.03, 0.06)

def tex_rcarpet(x, y, rng):
    return _tex3("rcarpet", rng, 0.03, 0.06)

def tex_rift(x, y, rng):
    r = rng.random()
    if r < 0.04:
        return P["rift_glow"]
    if r < 0.08:
        return P["red_d"]
    return P["rift"]

def _deco_set(base_fn, seeds, danger):
    tiles = []
    for i, sd in enumerate(seeds):
        img = canvas(T, T)
        rng = noise_rng(sd)
        for y in range(T):
            for x in range(T):
                img.putpixel((x, y), base_fn(x, y, rng))
        tiles.append(img)
    img = canvas(T, T)
    rng = noise_rng(seeds[0] + 50)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), base_fn(x, y, rng))
    danger(img, rng)
    tiles.append(img)
    return tiles

def _papers(img, rng):
    for _ in range(6):
        x = rng.randrange(0, 12); y = rng.randrange(0, 13)
        rect(img, x, y, 4, 3, P["cream"]); hline(img, x, y + 2, 4, P["wall_d"])
        px(img, x + 1, y + 1, P["stone_d"])

def _trash(img, rng):
    for _ in range(7):
        x = rng.randrange(0, 14); y = rng.randrange(0, 14)
        c = rng.choice(("wood_d", "nground_dd", "cobble_d", "brown"))
        rect(img, x, y, 2 + rng.randrange(2), 2, P[c])
    for y in range(T):
        for x in range(T):
            if (x + y * 3) % 7 == 0:
                px(img, x, y, (200, 210, 215, 60))

def _cracks(img, rng):
    x, y = 2, 3
    for i in range(14):
        px(img, x, y, P["rift_glow"]); px(img, x + 1, y, P["red_d"])
        x += 1; y += rng.choice((0, 1, 1)) if y < 13 else 0
    for i in range(6):
        px(img, 10 - i // 2, 6 + i, P["rift_glow"])

def tex_bog(x, y, rng, t=0):
    wave = math.sin((x * 0.7 + y * 0.45) + t) + math.sin(y * 1.1 - x * 0.3)
    if wave > 1.6:
        return P["bog_l"]
    if wave < -1.5:
        return P["bog_d"]
    return P["bog"]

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

def swamp_deco():
    tiles = []
    for i in range(3):
        img = canvas(T, T)
        rng = noise_rng(1200 + i)
        for y in range(T):
            for x in range(T):
                img.putpixel((x, y), tex_sgrass(x, y, rng))
        if i == 1:
            for (x, y) in ((3, 6), (11, 11), (7, 13)):
                px(img, x, y, P["sgrass_dd"]); px(img, x + 1, y - 1, P["sgrass_l"]); px(img, x + 2, y, P["sgrass_dd"])
        if i == 2:
            for (x, y) in ((4, 5), (11, 10)):
                px(img, x, y, P["purple_l"]); px(img, x, y + 1, P["sgrass_dd"]); px(img, x + 1, y, P["white"])
        tiles.append(img)
    # juncos altos (zona de peligro)
    img = canvas(T, T)
    rng = noise_rng(1300)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), P["sgrass_d"])
    for i in range(12):
        x = rng.randrange(0, T)
        h = rng.randrange(6, 11)
        y0 = rng.randrange(h, T + 3)
        for j in range(h):
            px(img, x % T, (y0 - j) % T, P["reed_l"] if j > h - 3 else P["reed"])
        px(img, x % T, (y0 - h) % T, P["brown"])
        px(img, x % T, (y0 - h + 1) % T, P["brown"])
    tiles.append(img)
    # nenúfar sobre agua
    img = canvas(T, T)
    rng = noise_rng(1400)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), tex_bog(x, y, rng))
    ellipse(img, 7, 8, 4.5, 3.2, P["green"])
    ellipse(img, 7, 8, 3, 2, P["green_l"])
    for i in range(4):
        px(img, 7 + i, 8, P["bog"])
    px(img, 6, 6, P["red_l"]); px(img, 7, 6, P["white"])
    tiles.append(img)
    # pasarela de madera (se puede caminar sobre el agua)
    img = canvas(T, T)
    for y in range(T):
        for x in range(T):
            c = P["wood_l"] if (x // 4) % 2 == 0 else P["wood"]
            if x % 4 == 3:
                c = P["wood_dd"]
            if y in (0, 15):
                c = P["wood_dd"]
            img.putpixel((x, y), c)
    for x in (1, 5, 9, 13):
        px(img, x, 3, P["iron_d"]); px(img, x, 12, P["iron_d"])
    tiles.append(img)
    return tiles

def mountain_deco():
    """Fila 13: pasto de montaña (0-2), pasto alto de montaña (3), piso de cueva (4-6), escombros (7)."""
    tiles = []
    for i in range(3):
        img = canvas(T, T)
        rng = noise_rng(1500 + i)
        for y in range(T):
            for x in range(T):
                img.putpixel((x, y), tex_agrass(x, y, rng))
        if i == 1:
            for (x, y) in ((4, 6), (11, 11)):
                px(img, x, y, P["agrass_dd"]); px(img, x + 1, y - 1, P["agrass_l"]); px(img, x + 2, y, P["agrass_dd"])
        if i == 2:
            for (x, y) in ((4, 5), (11, 10)):
                px(img, x, y, P["white"]); px(img, x + 1, y, P["blue_l"])
        tiles.append(img)
    img = canvas(T, T)
    rng = noise_rng(1550)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), P["agrass_d"])
    for i in range(13):
        x = rng.randrange(0, T); h = rng.randrange(4, 8); y0 = rng.randrange(h, T + 2)
        for j in range(h):
            px(img, (x + (1 if j > h // 2 and i % 2 else 0)) % T, (y0 - j) % T, P["agrass_l"] if j > h - 3 else P["agrass"])
    tiles.append(img)
    for i in range(3):
        img = canvas(T, T)
        rng = noise_rng(1600 + i)
        for y in range(T):
            for x in range(T):
                img.putpixel((x, y), tex_cave(x, y, rng))
        if i == 1:
            for (x, y) in ((3, 4), (10, 11)):
                px(img, x, y, P["cave_dd"]); px(img, x + 1, y, P["cave_dd"]); px(img, x, y - 1, P["cave_l"])
        if i == 2:
            px(img, 6, 7, P["crystal"]); px(img, 7, 6, P["crystal_l"]); px(img, 12, 12, P["crystal_d"])
        tiles.append(img)
    # escombros (zona de peligro de la mina)
    img = canvas(T, T)
    rng = noise_rng(1700)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), P["cave_d"])
    for i in range(9):
        cx = rng.randrange(1, T - 1); cy = rng.randrange(1, T - 1); r = rng.choice((1.5, 2.0, 2.5))
        ellipse(img, cx, cy, r, r * 0.8, P["stone_d"])
        px(img, int(cx - r / 2), int(cy - r / 2), P["stone"])
    tiles.append(img)
    return tiles

def build():
    rows = []
    sets = [
        (lambda x, y, r: tex_path(x, y, r), lambda x, y, r: tex_grass(x, y, r), P["path_d"], P["grass_d"]),
        (lambda x, y, r: tex_water(x, y, r), lambda x, y, r: tex_grass(x, y, r), P["foam"], P["grass_dd"]),
        (lambda x, y, r: tex_path(x, y, r), lambda x, y, r: tex_grass(x, y, r, True), P["path_d"], P["fgrass_dd"]),
        (lambda x, y, r: tex_water(x, y, r), lambda x, y, r: tex_grass(x, y, r, True), P["foam"], P["fgrass_dd"]),
        (lambda x, y, r: tex_stone(x, y, r), lambda x, y, r: tex_grass(x, y, r), P["stone_dd"], P["grass_d"]),
    ]
    sets += [
        (lambda x, y, r: tex_mud(x, y, r), lambda x, y, r: tex_sgrass(x, y, r), P["mud_d"], P["sgrass_dd"]),
        (lambda x, y, r: tex_bog(x, y, r), lambda x, y, r: tex_sgrass(x, y, r), P["bog_foam"], P["sgrass_dd"]),
    ]
    sets += [
        (lambda x, y, r: tex_gravel(x, y, r), lambda x, y, r: tex_agrass(x, y, r), P["gravel_d"], P["agrass_dd"]),
        (lambda x, y, r: tex_ice(x, y, r), lambda x, y, r: tex_agrass(x, y, r), P["ice_foam"], P["agrass_dd"]),
        (lambda x, y, r: tex_dirt(x, y, r), lambda x, y, r: tex_cave(x, y, r), P["dirt_d"], P["cave_dd"]),
        (lambda x, y, r: tex_chasm(x, y, r), lambda x, y, r: tex_cave(x, y, r), P["chasm_edge"], P["cave_dd"]),
    ]
    sets += [
        (lambda x, y, r: tex_carpet(x, y, r), lambda x, y, r: tex_marble(x, y, r), P["gold_d"], P["marble_dd"]),
        (lambda x, y, r: tex_void(x, y, r), lambda x, y, r: tex_marble(x, y, r), P["astral_l"], P["marble_dd"]),
        (lambda x, y, r: tex_cobble(x, y, r), lambda x, y, r: tex_nground(x, y, r), P["cobble_d"], P["nground_dd"]),
        (lambda x, y, r: tex_canal(x, y, r), lambda x, y, r: tex_nground(x, y, r), P["canal_foam"], P["nground_dd"]),
        (lambda x, y, r: tex_rcarpet(x, y, r), lambda x, y, r: tex_cstone(x, y, r), P["gold_d"], P["cstone_dd"]),
        (lambda x, y, r: tex_rift(x, y, r), lambda x, y, r: tex_cstone(x, y, r), P["rift_glow"], P["cstone_dd"]),
    ]
    atlas = canvas(T * 16, T * 23)
    # filas del atlas (5, 8, 13, 16, 19 y 22 son decorados)
    rows_of = [0, 1, 2, 3, 4, 6, 7, 9, 10, 11, 12, 14, 15, 17, 18, 20, 21]
    for row, (inner, outer, ein, eout) in zip(rows_of, sets):
        for mask in range(16):
            tile = transition_tile(mask, inner, outer, ein, eout, seed=row * 100 + mask)
            atlas.alpha_composite(tile, (mask * T, row * T))
    for i, tile in enumerate(deco_tiles()):
        atlas.alpha_composite(tile, (i * T, 5 * T))
    for i, tile in enumerate(swamp_deco()):
        atlas.alpha_composite(tile, (i * T, 8 * T))
    for i, tile in enumerate(mountain_deco()):
        atlas.alpha_composite(tile, (i * T, 13 * T))
    for row, (fn, seeds, danger) in ((16, (tex_marble, (1800, 1801, 1802), _papers)),
                                     (19, (tex_nground, (1900, 1901, 1902), _trash)),
                                     (22, (tex_cstone, (2000, 2001, 2002), _cracks))):
        for i, tile in enumerate(_deco_set(fn, seeds, danger)):
            atlas.alpha_composite(tile, (i * T, row * T))
    save(atlas, "tiles/terrain.png")

if __name__ == "__main__":
    build()
    print("tiles ok")
