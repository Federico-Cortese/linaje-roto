"""Tileset 16x16 del mapa. Las transiciones usan 'esquinas': cada tile se elige según
qué terreno hay en sus 4 esquinas (TL=8, TR=4, BL=2, BR=1), así los bordes salen redondeados.

Filas del atlas (columnas 0-15 = las 16 máscaras):
  0: camino sobre pasto
  1: agua sobre pasto                                  (animada)
  2: camino sobre pasto de bosque
  3: agua sobre pasto de bosque                        (animada)
  4: plaza de piedra sobre pasto
  5: decorados sueltos (variantes de pasto, flores, pasto alto, etc.)
  6: barro sobre pasto del pantano
  7: agua del pantano sobre pasto del pantano          (animada)
  8: decorados del pantano (pasto, juncos altos, nenúfar, pasarela)
  9: grava sobre pasto de montaña
 10: agua helada sobre pasto de montaña
 11: tierra (camino de la mina) sobre piso de cueva
 12: abismo sobre piso de cueva
 13: decorados de montaña y mina
 14: alfombra astral sobre mármol (Archivo)      15: vacío estelar sobre mármol (animada)
 16: decorados del Archivo (mármol, papeles = peligro)
 17: adoquines sobre tierra de la Niebla (Barrios) 18: canal sobre tierra (animada)
 19: decorados de los Barrios (tierra, basura = peligro)
 20: alfombra roja sobre piedra de castillo (Ciudadela) 21: grieta del Cáliz sobre piedra (animada)
 22: decorados de la Ciudadela (piedra, piso agrietado = peligro)

Tiles animados: el cuadro k de un tile va 16 columnas más a la derecha (k = 1..FRAMES-1), así
el atlas mide 64 columnas. En el TileSet: animation_separation = (15, 0) y FRAMES cuadros.
También se mueven el pasto alto, los juncos y el nenúfar (ANIM_TILES).

Todas las texturas se repiten cada 16 px (ruido periódico), así dos tiles vecinos empalman
sin costura sin importar cuáles sean. Luz de arriba a la izquierda."""
import math
from lib import *
from lib import _hash01

T = 16
FRAMES = 4
FRAME_TIME = 0.3          # segundos por cuadro (lo usa el TileSet)
ANIM_ROWS = (1, 3, 7, 15, 18, 21)
ANIM_TILES = ((3, 5), (7, 5), (3, 8), (4, 8), (3, 13))


# ---------------------------------------------------------------- ruido que se repite cada 16 px
def pnoise(x, y, cells, seed):
    """Ruido de valor suave con 'cells' celdas por tile; da la vuelta en los bordes del tile."""
    fx_, fy_ = x / T * cells, y / T * cells
    ix, iy = int(fx_ // 1), int(fy_ // 1)
    fx, fy = fx_ - ix, fy_ - iy
    sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    x0, x1, y0, y1 = ix % cells, (ix + 1) % cells, iy % cells, (iy + 1) % cells
    a, b = _hash01(x0, y0, seed), _hash01(x1, y0, seed)
    c, d = _hash01(x0, y1, seed), _hash01(x1, y1, seed)
    return (a + (b - a) * sx) + ((c + (d - c) * sx) - (a + (b - a) * sx)) * sy


def pfbm(x, y, seed, cells=2, octaves=3):
    tot, amp, norm = 0.0, 1.0, 0.0
    for o in range(octaves):
        tot += pnoise(x, y, cells * (2 ** o), seed + o * 31) * amp
        norm += amp
        amp *= 0.5
    return tot / norm


def ramp_of(name, *suffix):
    return [P[name + s] for s in suffix]


# ---------------------------------------------------------------- texturas (x, y en 0..15, f = cuadro)
def _tufts(x, y, seed, dark, light, n=3):
    """Matitas fijas en forma de 'v' (no granito al azar). None si el píxel no es matita."""
    rng = noise_rng(seed)
    for _ in range(n):
        cx, cy = rng.randrange(T), rng.randrange(T)
        dx, dy = (x - cx) % T, (y - cy) % T
        if (dx, dy) in ((0, 0), (2, 0)):
            return dark
        if (dx, dy) == (1, 1) or (dx, dy) in ((0, 15), (2, 15)):
            return light if dy == 15 else dark
    return None


def tex_grass(x, y, f=0, kind="grass", seed=10):
    """Pasto: tono casi parejo y briznas cortas sueltas (oscuro abajo, claro arriba).
    Muchas y chicas para que no se note la grilla de 16 px."""
    r = ramp_of(kind, "_dd", "_d", "", "_l")
    v = 0.62 + (pfbm(x, y, seed, 2) - 0.5) * 0.35
    c = r[band(v, 4, x, y, 0.25)]
    rng = noise_rng(seed + 1)
    for _ in range(9):
        bx, by = rng.randrange(T), rng.randrange(T)
        dx, dy = (x - bx) % T, (y - by) % T
        if (dx, dy) == (0, 0):
            return r[1]
        if (dx, dy) == (0, 15):
            return r[3] if c != r[3] else r[2]
    return c


def tex_path(x, y, f=0, kind="path", seed=20):
    """Tierra apisonada: manchas chicas de un escalón y piedritas de 1 px con su sombra."""
    r = ramp_of(kind, "_dd", "_d", "", "_l")
    v = 0.62 + (pfbm(x, y, seed, 4) - 0.5) * 0.45
    c = r[band(v, 4, x, y, 0.2)]
    rng = noise_rng(seed + 1)
    for _ in range(5):
        px_, py_ = rng.randrange(T), rng.randrange(T)
        dx, dy = (x - px_) % T, (y - py_) % T
        if (dx, dy) == (0, 0):
            return r[3]
        if (dx, dy) == (0, 1):
            return r[1]
    return c


def tex_water(x, y, f=0, kind="water", seed=30, deep=False):
    """Agua: base pareja (más oscura si es honda), ondas cortas que se corren 4 px por cuadro
    (16 px en el loop de 4 cuadros, así vuelve al mismo lugar)."""
    r = [P[kind + "_d"], P[kind], P[kind + "_l"], P.get(kind + "_foam", P["foam"])]
    v = (0.15 if deep else 0.45) + (pfbm(x, y, seed, 2) - 0.5) * 0.3
    c = r[band(v, 3, x, y, 0.25)]
    xs = (x - f * 4) % T
    rng = noise_rng(seed + 2)
    for _ in range(3):
        wx, wy, wl = rng.randrange(T), rng.randrange(T), rng.choice((3, 4))
        if y == wy and 0 <= (xs - wx) % T < wl:
            return r[2] if not deep else r[1]
        if y == (wy + 1) % T and 1 <= (xs - wx) % T < wl - 1:
            return r[0] if not deep else r[2]
    return c


def tex_stone(x, y, f=0, kind="stone", seed=40, size=8):
    """Losas de size x size en hiladas corridas, cada una con luz arriba a la izquierda."""
    r = ramp_of(kind, "_dd", "_d", "", "_l")
    row = y // size
    bx = (x + (size // 2 if row % 2 else 0)) % T
    lx, ly = bx % size, y % size
    if lx == size - 1 or ly == size - 1:
        return r[0]
    cell = _hash01(bx // size, row, seed)
    v = 0.5 + (cell - 0.5) * 0.25 + (0.25 if lx == 0 or ly == 0 else 0) - (0.2 if lx == size - 2 or ly == size - 2 else 0)
    return r[band(v, 4, x, y, 0)]


def tex_mud(x, y, f=0):
    r = [P["mud_d"], P["mud"], P["mud_l"]]
    v = 0.5 + (pfbm(x, y, 50, 2) - 0.5) * 0.7
    c = r[band(v, 3, x, y, 0.25)]
    return c


def tex_gravel(x, y, f=0):
    r = ramp_of("gravel", "_dd", "_d", "", "_l")
    rng = noise_rng(60)
    best, bv = None, 9
    for _ in range(7):                                   # piedras redondas, la más cercana
        cx, cy = rng.random() * T, rng.random() * T
        dx = (x + 0.5 - cx + T / 2) % T - T / 2
        dy = (y + 0.5 - cy + T / 2) % T - T / 2
        d = math.hypot(dx, dy)
        if d < bv:
            bv, best = d, (dx, dy)
    if bv < 2.4:
        return r[3] if best[0] + best[1] < -1 else r[1] if best[0] + best[1] > 1.2 else r[2]
    return r[1] if bv < 3 else r[2] if pnoise(x, y, 4, 61) > 0.5 else r[1]


def tex_ice(x, y, f=0):
    r = [P["ice_d"], P["ice"], P["ice_l"], P["ice_foam"]]
    v = 0.45 + (pfbm(x, y, 70, 2) - 0.5) * 0.4
    c = r[band(v, 3, x, y, 0.25)]
    if (x + y * 2) % T == 3 and 2 < x < 12:              # rayas de reflejo en diagonal
        return r[2]
    if (x * 3 + y) % 19 == 0 and y % 5 == 1:
        return r[3]
    return c


def tex_cave(x, y, f=0):
    r = ramp_of("cave", "_dd", "_d", "", "_l")
    v = 0.55 + (pfbm(x, y, 80, 2) - 0.5) * 0.5
    c = r[band(v, 4, x, y, 0.25)]
    if abs(pnoise(x, y, 3, 81) - 0.5) < 0.035:           # grietas finas
        return r[1] if c != r[1] else r[0]
    return c


def tex_dirt(x, y, f=0):
    return tex_path(x, y, f, "dirt", 90)


def tex_chasm(x, y, f=0):
    v = pfbm(x, y, 95, 2)
    if v > 0.72:
        return P["chasm_edge"]
    return P["chasm"]


def tex_marble(x, y, f=0):
    """Losas de mármol de 16x16 (una por tile) con vetas suaves."""
    r = ramp_of("marble", "_dd", "_d", "", "_l")
    if x == 15 or y == 15:
        return r[1]
    if x == 0 or y == 0:
        return r[3]
    if abs(pnoise(x + y * 0.6, y, 2, 101) - 0.5) < 0.04:
        return r[1]
    return r[2]


def tex_carpet(x, y, f=0, kind="astral", trim="gold"):
    """Alfombra tejida: trama en diagonal de un escalón y un rombo dorado cada 8 px."""
    r = [P[kind + "_d"], P[kind], P[kind + "_l"]]
    if (x % 8, y % 8) in ((3, 4), (5, 4), (4, 3), (4, 5)):
        return r[2]
    if (x % 8, y % 8) == (4, 4):
        return P[trim]
    return r[1] if (x + y) % 4 else r[0]


def tex_void(x, y, f=0):
    v = pfbm(x, y, 110, 2)
    c = P["void_l"] if v > 0.66 else P["void"]
    rng = noise_rng(111)
    for k in range(4):                                   # estrellas que titilan, cada una a su ritmo
        sx, sy = rng.randrange(T), rng.randrange(T)
        if (x, y) == (sx, sy):
            return P["white"] if (f + k) % FRAMES < 2 else P["astral_l"]
    return c


def tex_nground(x, y, f=0):
    r = ramp_of("nground", "_dd", "_d", "", "_l")
    v = 0.5 + (pfbm(x, y, 120, 2) - 0.5) * 0.45
    return _tufts(x, y, 121, r[0], r[3], 2) or r[band(v, 4, x, y, 0.25)]


def tex_cobble(x, y, f=0):
    """Adoquines redondeados de 8x4 en hiladas corridas: canto claro arriba, sombra abajo,
    esquinas comidas por la junta."""
    r = [P["nground_dd"], P["cobble_d"], P["cobble"], P["cobble_l"]]
    row = y // 4
    bx = (x + (4 if row % 2 else 0)) % T
    lx, ly = bx % 8, y % 4
    if lx == 7 or ly == 3 or (ly in (0, 2) and lx in (0, 6)):
        return r[0]
    cell = _hash01(bx // 8, row, 130)
    if ly == 0:
        return r[3] if cell > 0.4 else r[2]
    if ly == 2:
        return r[1]
    return r[2] if cell > 0.25 else r[1]


def tex_cstone(x, y, f=0):
    return tex_stone(x, y, f, "cstone", 140, 8)


def tex_rcarpet(x, y, f=0):
    return tex_carpet(x, y, f, "rcarpet", "gold")


def tex_rift(x, y, f=0):
    """Grieta del Cáliz: fondo negro rojizo cruzado por grietas que siguen de un tile al otro
    (líneas onduladas que se repiten cada 16 px) y laten: brillan y se apagan una vez por loop."""
    a = math.tau / T
    lines = (abs(y - (4 + 2.5 * math.sin(a * x + 1.0))),
             abs(y - (11 + 2.0 * math.sin(a * 2 * x + 2.5))),
             abs(x - (9 + 2.5 * math.sin(a * y + 0.4))))
    d = min(lines)
    pulse = (math.sin(math.tau * f / FRAMES) + 1) / 2
    if d < 0.6:
        return P["rift_glow"] if pulse > 0.25 else P["red_d"]
    if d < 1.5:
        return P["red_d"] if pulse > 0.5 else P["rift"]
    return P["rift"]


# ---------------------------------------------------------------- transiciones por esquinas
def corner_field(mask, x, y):
    """Valor 0..1 de 'terreno interior' en el píxel, interpolando las 4 esquinas."""
    tl = 1.0 if mask & 8 else 0.0
    tr = 1.0 if mask & 4 else 0.0
    bl = 1.0 if mask & 2 else 0.0
    br = 1.0 if mask & 1 else 0.0
    u = (x + 0.5) / T
    v = (y + 0.5) / T
    u = u * u * (3 - 2 * u)
    v = v * v * (3 - 2 * v)
    top = tl * (1 - u) + tr * u
    bot = bl * (1 - u) + br * u
    return top * (1 - v) + bot * v


class Edge:
    """Cómo se ve el borde entre el terreno de adentro y el de afuera.
    rim_in: colores de adentro desde el borde (uno por píxel de ancho).
    rim_out: colores de afuera desde el borde (por ejemplo la orilla oscura)."""
    def __init__(self, rim_in=(), rim_out=(), wobble=0.08, deep=None, deep_at=4):
        self.rim_in, self.rim_out, self.wobble = rim_in, rim_out, wobble
        self.deep, self.deep_at = deep, deep_at          # más adentro que deep_at px: otra textura (agua honda)


def transition_tile(mask, inner, outer, edge, f, seed):
    img = canvas(T, T)
    # distancia aproximada al borde en píxeles: el campo cruza 0.5 en ~T/2 de ancho
    for y in range(T):
        for x in range(T):
            v = corner_field(mask, x, y) + (pnoise(x, y, 4, seed) - 0.5) * edge.wobble * 2
            # pendiente del campo en este punto para pasar a píxeles
            gx = corner_field(mask, min(T - 1, x + 1), y) - corner_field(mask, max(0, x - 1), y)
            gy = corner_field(mask, x, min(T - 1, y + 1)) - corner_field(mask, x, max(0, y - 1))
            g = max(0.02, math.hypot(gx, gy) / 2)
            d = (v - 0.5) / g                              # >0 adentro, <0 afuera, en píxeles aprox.
            if d >= 0:
                k = int(d)
                if k < len(edge.rim_in) and edge.rim_in[k] is not None:
                    c = edge.rim_in[k]
                elif edge.deep and d >= edge.deep_at + (pnoise(x, y, 4, seed + 7) - 0.5) * 3:
                    c = edge.deep(x, y, f)
                else:
                    c = inner(x, y, f)
            else:
                k = int(-d)
                c = edge.rim_out[k] if k < len(edge.rim_out) and edge.rim_out[k] is not None else outer(x, y, f)
            img.putpixel((x, y), c)
    return img


# ---------------------------------------------------------------- decorados
def _fill(fn, f=0):
    img = canvas(T, T)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), fn(x, y, f))
    return img


def _dots(img, pts):
    for (x, y, c) in pts:
        px(img, x, y, c)
    return img


def _flowers(base, f=0):
    img = _fill(base, f)
    for (x, y, c) in ((3, 4, "white"), (11, 6, "gold"), (6, 11, "red_l"), (13, 13, "white")):
        _dots(img, [(x, y, P[c]), (x - 1, y, P[c]), (x + 1, y, P[c]), (x, y - 1, P[c]),
                    (x, y + 1, P[c + "_d"] if c + "_d" in P else P["gold_d"]), (x, y, P["gold"] if c != "gold" else P["white"])])
    return img


def _tall(kind, f, seed, top=None, base_c=None):
    """Pasto alto (zona de peligro): briznas de 4-8 px que se mecen; la punta se corre 1 px."""
    r = ramp_of(kind, "_dd", "_d", "", "_l") if kind + "_dd" in P else [P[kind + "_d"], P[kind + "_d"], P[kind], P[kind + "_l"]]
    img = canvas(T, T)
    for y in range(T):
        for x in range(T):
            img.putpixel((x, y), base_c or r[1])
    rng = noise_rng(seed)
    sway = (0, 1, 0, -1)[f % 4]
    for i in range(16):
        x = rng.randrange(T)
        h = rng.randrange(5, 9)
        y0 = rng.randrange(h, T + 3)
        lean = 1 if i % 2 else -1
        for j in range(h):
            u = j / h
            xx = x + (lean if u > 0.5 else 0) + (sway if u > 0.7 else 0)
            c = (top or r[3]) if j >= h - 2 else r[2] if j > 1 else r[0]
            px(img, xx % T, (y0 - j) % T, c)
    return img


def deco_row5(f):
    t = []
    t.append(_fill(tex_grass, f))
    img = _fill(tex_grass, f)
    for (x, y) in ((3, 7), (11, 12), (7, 3)):
        _dots(img, [(x, y, P["grass_d"]), (x + 1, y - 1, P["grass_l"]), (x + 2, y, P["grass_d"]), (x + 1, y, P["grass_d"])])
    t.append(img)
    t.append(_flowers(tex_grass, f))
    t.append(_tall("grass", f, 66))
    fg = lambda x, y, ff=0: tex_grass(x, y, ff, "fgrass", 12)
    t.append(_fill(fg, f))
    img = _fill(fg, f)
    for (x, y) in ((4, 6), (12, 11), (6, 14)):
        _dots(img, [(x, y, P["fgrass_dd"]), (x + 1, y - 1, P["fgrass_l"]), (x + 2, y, P["fgrass_dd"])])
    t.append(img)
    img = _fill(fg, f)
    for (x, y) in ((4, 5), (10, 10)):                     # hongos chiquitos con sombra
        _dots(img, [(x - 1, y, P["red_d"]), (x, y, P["red"]), (x + 1, y, P["red_l"]), (x, y + 1, P["cream"]), (x + 1, y + 1, P["fgrass_dd"])])
    t.append(img)
    t.append(_tall("fgrass", f, 77))
    # piso de madera
    img = canvas(T, T)
    for y in range(T):
        for x in range(T):
            plank = y // 4
            c = P["wood"] if plank % 2 == 0 else P["wood_l"]
            if y % 4 == 3:
                c = P["wood_dd"]
            elif y % 4 == 0:
                c = P["wood_l"]
            if (x + plank * 5) % 16 == 15:
                c = P["wood_d"]
            if (x + plank * 7) % 16 == 4 and y % 4 == 1:
                c = P["wood_d"]                          # nudo
            img.putpixel((x, y), c)
    t.append(img)
    t.append(_fill(lambda x, y, ff=0: tex_stone(x, y, ff, "stone", 41, 8), f))
    return t


def deco_row8(f):
    sg = lambda x, y, ff=0: tex_grass(x, y, ff, "sgrass", 14)
    t = [_fill(sg, f)]
    img = _fill(sg, f)
    for (x, y) in ((3, 6), (11, 11), (7, 14)):
        _dots(img, [(x, y, P["sgrass_dd"]), (x + 1, y - 1, P["sgrass_l"]), (x + 2, y, P["sgrass_dd"])])
    t.append(img)
    img = _fill(sg, f)
    for (x, y) in ((4, 5), (11, 10)):
        _dots(img, [(x, y, P["purple_l"]), (x + 1, y, P["purple"]), (x, y + 1, P["sgrass_dd"])])
    t.append(img)
    # juncos altos con el plumero marrón
    img = _tall("reed", f, 1300, top=P["brown"], base_c=P["sgrass_d"])
    t.append(img)
    # nenúfar sobre el agua del pantano (el agua se mueve)
    img = _fill(lambda x, y, ff=0: tex_water(x, y, ff, "bog", 32), f)
    for y in range(T):
        for x in range(T):
            d = ((x + 0.5 - 7.5) / 5) ** 2 + ((y + 0.5 - 8.5) / 3.6) ** 2
            notch = x >= 8 and abs(y + 0.5 - 8.5) < (x - 7) * 0.45
            if d <= 1 and not notch:
                img.putpixel((x, y), P["green_l"] if y < 8 and x < 9 else P["green"] if d < 0.7 else P["green_d"])
    _dots(img, [(6, 6, P["red_l"]), (7, 6, P["white"]), (6, 5, P["white"]), (7, 12, P["bog_d"]), (8, 12, P["bog_d"])])
    t.append(img)
    # pasarela de madera
    img = canvas(T, T)
    for y in range(T):
        for x in range(T):
            c = P["wood_l"] if (x // 4) % 2 == 0 else P["wood"]
            if x % 4 == 3:
                c = P["wood_dd"]
            if x % 4 == 0:
                c = P["wood_l"]
            if y in (0, 15):
                c = P["wood_dd"]
            img.putpixel((x, y), c)
    for x in (1, 5, 9, 13):
        _dots(img, [(x, 3, P["iron_d"]), (x, 12, P["iron_d"])])
    t.append(img)
    return t


def deco_row13(f):
    ag = lambda x, y, ff=0: tex_grass(x, y, ff, "agrass", 16)
    t = [_fill(ag, f)]
    img = _fill(ag, f)
    for (x, y) in ((4, 6), (11, 11)):
        _dots(img, [(x, y, P["agrass_dd"]), (x + 1, y - 1, P["agrass_l"]), (x + 2, y, P["agrass_dd"])])
    t.append(img)
    img = _fill(ag, f)
    for (x, y) in ((4, 5), (11, 10), (7, 13)):            # florcitas de montaña
        _dots(img, [(x, y, P["white"]), (x + 1, y, P["blue_l"]), (x, y + 1, P["agrass_dd"])])
    t.append(img)
    t.append(_tall("agrass", f, 1550))
    t.append(_fill(tex_cave, f))
    img = _fill(tex_cave, f)
    for (x, y) in ((3, 4), (10, 11)):
        _dots(img, [(x, y, P["cave_l"]), (x + 1, y, P["cave"]), (x, y + 1, P["cave_dd"]), (x + 1, y + 1, P["cave_dd"])])
    t.append(img)
    img = _fill(tex_cave, f)
    _dots(img, [(6, 7, P["crystal"]), (7, 6, P["crystal_l"]), (7, 7, P["crystal_d"]), (12, 12, P["crystal_d"]), (12, 11, P["crystal"])])
    t.append(img)
    # escombros (zona de peligro de la mina): piedras con luz arriba a la izquierda
    img = _fill(tex_cave, f)
    rng = noise_rng(1700)
    for _ in range(8):
        cx, cy, rr = rng.randrange(1, T - 1), rng.randrange(1, T - 1), rng.choice((1.5, 2.0, 2.5))
        for y in range(T):
            for x in range(T):
                dx, dy = (x + 0.5 - cx) / rr, (y + 0.5 - cy) / (rr * 0.8)
                if dx * dx + dy * dy <= 1:
                    img.putpixel((x, y), P["stone_l"] if dx + dy < -0.6 else P["stone_d"] if dx + dy > 0.5 else P["stone"])
                elif 0 < dx < 1.3 and 0.6 < dy < 1.6:
                    img.putpixel((x, y), P["cave_dd"])
    t.append(img)
    return t


def _papers(img, rng):
    for _ in range(5):
        x, y = rng.randrange(0, 11), rng.randrange(0, 12)
        rect(img, x, y, 5, 4, P["cream"]); hline(img, x, y + 3, 5, P["wall_d"]); vline(img, x + 4, y, 4, P["wall_d"])
        hline(img, x + 1, y + 1, 3, P["stone_d"])


def _trash(img, rng):
    for _ in range(6):
        x, y = rng.randrange(0, 13), rng.randrange(0, 13)
        c = rng.choice(("wood_d", "brown", "cobble_d", "cream"))
        rect(img, x, y, 3, 2, P[c]); hline(img, x, y + 2, 3, P["nground_dd"])
    _dots(img, [(4, 10, P["iron_l"]), (11, 4, P["iron_l"])])


def _cracks(img, rng):
    x, y = 2, 3
    for i in range(13):
        px(img, x, y, P["rift_glow"]); px(img, x, y + 1, P["red_d"])
        x += 1; y += rng.choice((0, 1)) if y < 12 else 0
    for i in range(6):
        px(img, 10 - i // 2, 6 + i, P["rift_glow"])


def _variants(base_fn, f, extra):
    """Base, base con detalle 1, base con detalle 2."""
    a = _fill(base_fn, f)
    b = _fill(base_fn, f); extra(b, 0)
    c = _fill(base_fn, f); extra(c, 1)
    return [a, b, c]


def _marble_extra(img, k):
    if k == 0:
        _dots(img, [(3, 3, P["marble_d"]), (4, 4, P["marble_d"]), (5, 4, P["marble_d"]), (6, 5, P["marble_d"])])
    else:
        _dots(img, [(10, 10, P["astral_l"]), (11, 10, P["marble_l"])])


def _nground_extra(img, k):
    if k == 0:
        _dots(img, [(4, 9, P["cobble_d"]), (5, 9, P["cobble"]), (4, 10, P["nground_dd"])])
    else:
        _dots(img, [(10, 5, P["agrass_d"]), (11, 4, P["agrass"]), (12, 5, P["agrass_d"])])


def _cstone_extra(img, k):
    if k == 0:
        _dots(img, [(5, 5, P["cstone_dd"]), (6, 6, P["cstone_dd"]), (6, 5, P["cstone_d"])])
    else:
        _dots(img, [(12, 3, P["rcarpet_d"]), (12, 4, P["rcarpet_d"])])


# ---------------------------------------------------------------- armado del atlas
def edge_sets():
    """(fila, adentro, afuera, borde) de cada fila de transición."""
    g = lambda x, y, f=0: tex_grass(x, y, f)
    fg = lambda x, y, f=0: tex_grass(x, y, f, "fgrass", 12)
    sg = lambda x, y, f=0: tex_grass(x, y, f, "sgrass", 14)
    ag = lambda x, y, f=0: tex_grass(x, y, f, "agrass", 16)
    water = lambda x, y, f=0: tex_water(x, y, f)
    bog = lambda x, y, f=0: tex_water(x, y, f, "bog", 32)
    canal = lambda x, y, f=0: tex_water(x, y, f, "canal", 34)
    path = lambda x, y, f=0: tex_path(x, y, f)
    stone = lambda x, y, f=0: tex_stone(x, y, f, "stone", 41, 8)

    def shore(foam, shallow, bank, kind, seed):        # agua: espuma, franja bajita clara, más adentro honda; afuera, orilla oscura
        deep = lambda x, y, f=0: tex_water(x, y, f, kind, seed, deep=True)
        return Edge(rim_in=(foam, shallow), rim_out=(bank, bank), wobble=0.05, deep=deep, deep_at=4)

    return [
        (0, path, g, Edge(rim_in=(P["path_d"],), rim_out=(P["grass_dd"], P["grass_d"]))),
        (1, water, g, shore(P["foam"], P["water_l"], P["grass_dd"], "water", 30)),
        (2, path, fg, Edge(rim_in=(P["path_d"],), rim_out=(P["fgrass_dd"], P["fgrass_d"]))),
        (3, water, fg, shore(P["foam"], P["water_l"], P["fgrass_dd"], "water", 30)),
        (4, stone, g, Edge(rim_in=(P["stone_dd"],), rim_out=(P["grass_dd"],), wobble=0.03)),
        (6, tex_mud, sg, Edge(rim_in=(P["mud_d"],), rim_out=(P["sgrass_dd"],))),
        (7, bog, sg, shore(P["bog_foam"], P["bog_l"], P["sgrass_dd"], "bog", 32)),
        (9, tex_gravel, ag, Edge(rim_in=(P["gravel_d"],), rim_out=(P["agrass_dd"],))),
        (10, tex_ice, ag, Edge(rim_in=(P["ice_foam"], P["ice_l"]), rim_out=(P["agrass_dd"],), wobble=0.04)),
        (11, tex_dirt, tex_cave, Edge(rim_in=(P["dirt_d"],), rim_out=(P["cave_dd"],))),
        (12, tex_chasm, tex_cave, Edge(rim_in=(P["chasm_edge"], P["cave_dd"]), rim_out=(P["cave_l"],), wobble=0.06)),
        (14, tex_carpet, tex_marble, Edge(rim_in=(P["gold_d"], P["gold"]), rim_out=(P["marble_dd"],), wobble=0.0)),
        (15, tex_void, tex_marble, Edge(rim_in=(P["astral_l"], P["astral"]), rim_out=(P["marble_dd"],), wobble=0.04)),
        (17, tex_cobble, tex_nground, Edge(rim_in=(P["cobble_d"],), rim_out=(P["nground_dd"],), wobble=0.03)),
        (18, canal, tex_nground, shore(P["canal_foam"], P["canal_l"], P["nground_dd"], "canal", 34)),
        (20, tex_rcarpet, tex_cstone, Edge(rim_in=(P["gold_d"], P["gold"]), rim_out=(P["cstone_dd"],), wobble=0.0)),
        (21, tex_rift, tex_cstone, Edge(rim_in=(P["red_d"],), rim_out=(P["cstone_dd"],), wobble=0.08)),
    ]


def deco_rows(f):
    return {
        5: deco_row5(f),
        8: deco_row8(f),
        13: deco_row13(f),
        16: _variants(tex_marble, f, _marble_extra) + [_papered(f)],
        19: _variants(tex_nground, f, _nground_extra) + [_trashed(f)],
        22: _variants(tex_cstone, f, _cstone_extra) + [_cracked(f)],
    }


def _papered(f):
    img = _fill(tex_marble, f); _papers(img, noise_rng(1850)); return img


def _trashed(f):
    img = _fill(tex_nground, f); _trash(img, noise_rng(1950)); return img


def _cracked(f):
    img = _fill(tex_cstone, f); _cracks(img, noise_rng(2050)); return img


def atlas():
    out = canvas(T * 16 * FRAMES, T * 23)
    for f in range(FRAMES):
        for row, inner, outer, edge in edge_sets():
            if f and row not in ANIM_ROWS:
                continue
            for mask in range(16):
                # mismo ruido en toda la fila: el borde empalma entre tiles vecinos
                out.alpha_composite(transition_tile(mask, inner, outer, edge, f, row * 100), ((mask + 16 * f) * T, row * T))
        for row, tiles in deco_rows(f).items():
            for i, tile in enumerate(tiles):
                if f and (i, row) not in ANIM_TILES:
                    continue
                out.alpha_composite(tile, ((i + 16 * f) * T, row * T))
    return out


def build():
    save(atlas(), "tiles/terrain.png")


if __name__ == "__main__":
    build()
    print("tiles ok")
