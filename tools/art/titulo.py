"""Pantalla de título animada (320x180): noche estrellada, colinas violetas y la Ciudadela
Altalinaje a la derecha, con un rayo que cae sobre la aguja de la torre más alta.

Una sola luz fuerte en la escena: el rayo. Todo lo que mira hacia él se aclara un
escalón o dos; el resto queda con la luz pareja del cielo nocturno."""
import math
from lib import *

W, H = 320, 180
SEED = 7

# Punto donde pega el rayo (punta de la aguja central de la Ciudadela)
HIT = (266, 40)
ORIGIN = (298, -2)

# Si querés el cielo sin la nube de tormenta, poné False
CLOUD = True


# ---------------------------------------------------------------- rayo
def _zigzag(a, b, rough, depth, rng):
    """Desplazamiento de punto medio: devuelve los puntos de a hasta b."""
    if depth == 0:
        return [a, b]
    mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    dx, dy = b[0] - a[0], b[1] - a[1]
    ln = math.hypot(dx, dy) or 1
    off = (rng.random() * 2 - 1) * rough * ln
    m = (mx - dy / ln * off, my + dx / ln * off)
    return _zigzag(a, m, rough, depth - 1, rng)[:-1] + _zigzag(m, b, rough, depth - 1, rng)


def _raster(points):
    """Línea de 1 px que pasa por los puntos (Bresenham por tramo)."""
    out = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        x0, y0, x1, y1 = round(x0), round(y0), round(x1), round(y1)
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            if not out or out[-1] != (x0, y0):
                out.append((x0, y0))
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy; x0 += sx
            if e2 <= dx:
                err += dx; y0 += sy
    return out


def _pixel_perfect(path):
    """Saca el píxel de la esquina de cada escalón en L, así las diagonales van de esquina a esquina."""
    out = list(path)
    i = 1
    while i < len(out) - 1:
        (ax, ay), (bx, by), (cx, cy) = out[i - 1], out[i], out[i + 1]
        if abs(ax - cx) == 1 and abs(ay - cy) == 1 and (ax == bx or ay == by):
            del out[i]
        else:
            i += 1
    return out


def bolt():
    """Devuelve (tronco, ramas): listas de píxeles. Las ramas traen su peso 0..1."""
    rng = noise_rng(SEED)
    pts = _zigzag(ORIGIN, HIT, 0.22, 5, rng)
    trunk = _pixel_perfect(_raster(pts))
    branches = []
    for frac, ang, ln, wgt in ((0.28, 2.45, 26, 1.0), (0.5, 0.55, 18, 0.8), (0.18, 0.35, 14, 0.6), (0.7, 2.7, 10, 0.6)):
        sx, sy = trunk[int(len(trunk) * frac)]
        end = (sx + math.cos(ang) * ln, sy + math.sin(ang) * ln)
        path = _pixel_perfect(_raster(_zigzag((sx, sy), end, 0.25, 3, rng)))
        branches.append((path[1:], wgt))
    return trunk, branches


def _dist_field(points, x0, y0, x1, y1):
    """Distancia de cada píxel al píxel del rayo más cercano (solo en la caja pedida)."""
    d = {}
    for y in range(y0, y1):
        for x in range(x0, x1):
            best = 1e9
            for (px_, py_) in points:
                dd = (x - px_) ** 2 + (y - py_) ** 2
                if dd < best:
                    best = dd
            d[(x, y)] = math.sqrt(best)
    return d


# ---------------------------------------------------------------- relieve
def ridge_far(x):
    return 112 - 9 * math.sin(x * 0.019 + 0.6) - 4 * math.sin(x * 0.051 + 2.0) - 6 * (fbm(x / 40, 3.1, SEED) - 0.5)

def ridge_mid(x):
    crag = 7 * math.exp(-((x - 264) / 40) ** 2)          # loma donde se apoya la Ciudadela
    return 136 - 7 * math.sin(x * 0.024 + 2.4) - 4 * math.sin(x * 0.07) - 6 * (fbm(x / 30, 7.7, SEED) - 0.5) - crag

def ridge_near(x):
    return 158 - 6 * math.sin(x * 0.03 + 4.0) - 3 * math.sin(x * 0.09 + 1.0) - 4 * (fbm(x / 22, 1.9, SEED) - 0.5)


# ---------------------------------------------------------------- Ciudadela
def citadel_parts():
    """Piezas de atrás hacia adelante. Cada una: (tipo, datos)."""
    return [
        # torres del fondo (más bajas, a los costados del torreón)
        ("tower", dict(cx=240, r=5, top=88, base=150, roof=10)),
        ("tower", dict(cx=290, r=5, top=92, base=150, roof=9)),
        # torreón central
        ("keep", dict(x0=252, x1=280, top=72, base=150)),
        # torre fina que sube del torreón, con la aguja donde pega el rayo
        ("tower", dict(cx=266, r=4, top=54, base=74, roof=14)),
        # muralla de adelante con almenas
        ("wall", dict(x0=224, x1=308, top=110, base=152)),
        # torres de las esquinas de la muralla
        ("tower", dict(cx=226, r=6, top=98, base=152, roof=11)),
        ("tower", dict(cx=306, r=6, top=100, base=152, roof=10)),
    ]


def draw_citadel(vals):
    """Guarda en vals[(x, y)] = (valor de luz, ancho del tramado) de cada píxel de la Ciudadela."""
    hx, hy = HIT

    def flash(x, y):
        return 1.0 / (1.0 + math.hypot(x - hx, y - hy) / 60.0)

    def put(x, y, v, strip=0.3):
        if 0 <= x < W and 0 <= y < H and y <= ridge_mid(x) + 2:   # se apoya en la loma
            vals[(x, y)] = (v, strip)

    for kind, d in citadel_parts():
        if kind == "tower":
            cx, r, top, base, roof = d["cx"], d["r"], d["top"], d["base"], d["roof"]
            side = 1 if hx > cx else -1
            for y in range(top, base):
                for x in range(cx - r, cx + r):
                    nx = (x + 0.5 - cx) / r
                    lam = max(0.0, nx * side * 0.9 + 0.15)
                    v = 0.24 + 0.9 * lam * flash(x, y) - 0.04 * ((y - top) / max(1, base - top))
                    put(x, y, v)
            # almenas
            for x in range(cx - r - 1, cx + r + 1):
                if (x - cx) % 3 != 1:
                    put(x, top - 1, 0.2 + 0.4 * flash(x, top))
            # techo cónico
            for y in range(top - roof, top - 1):
                t = (y - (top - roof)) / roof
                half = (r + 1) * t
                for x in range(math.floor(cx - half), math.ceil(cx + half)):
                    nx = (x + 0.5 - cx) / max(0.5, half)
                    lam = max(0.0, nx * side * 0.8 + 0.35)
                    put(x, y, 0.1 + 1.0 * lam * flash(x, y))
        elif kind == "keep":
            x0, x1, top, base = d["x0"], d["x1"], d["top"], d["base"]
            for y in range(top, base):
                for x in range(x0, x1):
                    v = 0.26 + 0.45 * flash(x, y) * (0.6 + 0.4 * (y < top + 2))
                    if x == x0 or x == x1 - 1:            # aristas: la que mira al rayo, más clara
                        v += 0.12 if (x == x1 - 1) == (hx > x) else -0.08
                    put(x, y, v, 0)                       # cara plana: sin tramado
            for x in range(x0 - 1, x1 + 1):
                if (x - x0) % 4 < 2:
                    put(x, top - 1, 0.28 + 0.45 * flash(x, top))
                    put(x, top - 2, 0.32 + 0.5 * flash(x, top))
        elif kind == "wall":
            x0, x1, top, base = d["x0"], d["x1"], d["top"], d["base"]
            for y in range(top, base):
                for x in range(x0, x1):
                    v = 0.2 + 0.4 * flash(x, y) * (1.0 if y < top + 2 else 0.55)
                    put(x, y, v, 0)
            for x in range(x0, x1):
                if (x - x0) % 4 < 2:
                    put(x, top - 1, 0.24 + 0.4 * flash(x, top))
                    put(x, top - 2, 0.28 + 0.45 * flash(x, top))


# ventanas: (x, y, ancho, alto)
WINDOWS = [
    (258, 80, 2, 3), (271, 80, 2, 3), (264, 92, 3, 4), (258, 104, 2, 3), (271, 104, 2, 3),
    (265, 60, 2, 3), (239, 96, 1, 2), (239, 106, 1, 2), (289, 100, 1, 2),
    (225, 108, 2, 2), (305, 110, 2, 2), (236, 114, 1, 2), (248, 114, 1, 2), (284, 114, 1, 2), (296, 114, 1, 2),
]
GATE = (263, 118, 5, 7)


def draw_windows(img):
    lamp = RAMP["lamp"]
    for (x, y, w, h) in WINDOWS:
        if y + h > ridge_mid(x) - 1:
            continue
        # halo tibio sobre la piedra, solo abajo y a los costados (la luz sale y cae)
        for (gx, gy) in [(x - 1, y + h - 1), (x + w, y + h - 1)] + [(x + i, y + h) for i in range(w)]:
            img.putpixel((gx, gy), lamp[0])
        for j in range(h):
            for i in range(w):
                c = lamp[3] if j < h - 1 or h <= 2 else lamp[2]
                if w >= 3 and j == 0 and i != w // 2:
                    c = None                              # arco: solo el centro arriba
                elif w >= 3 and i == w // 2 and 0 < j < h - 1:
                    c = lamp[4]
                if c:
                    img.putpixel((x + i, y + j), c)
    gx, gy, gw, gh = GATE
    for j in range(gh):
        for i in range(gw):
            edge = j == 0 and (i == 0 or i == gw - 1)     # esquinas del arco
            if edge:
                continue
            c = lamp[1] if j < 2 else lamp[2] if j < gh - 1 else lamp[3]
            img.putpixel((gx + i, gy + j), c)


# ---------------------------------------------------------------- logo
LOGO_TEXT = "LINAJE ROTO"
LOGO_H = 15            # alto de las mayúsculas
LOGO_Y = 31            # fila de arriba del logo
LOGO_GAP = 2


def _glyph(ch):
    """Letras propias con remates, como grilla de 0/1 de LOGO_H filas."""
    def grid(w):
        return [[0] * w for _ in range(LOGO_H)]

    def R(g, x0, y0, x1, y1):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if 0 <= y < LOGO_H and 0 <= x < len(g[0]):
                    g[y][x] = 1

    def D(g, xa, ya, xb, yb, w):          # trazo diagonal de ancho w
        for y in range(ya, yb + 1):
            xc = xa + (xb - xa) * (y - ya) / max(1, yb - ya)
            s = int(xc - w / 2 + 0.5)
            R(g, s, y, s + w - 1, y)

    if ch == " ":
        return grid(6)
    if ch == "L":
        g = grid(11); R(g, 1, 0, 3, 14); R(g, 0, 0, 4, 0); R(g, 0, 13, 10, 14); R(g, 10, 11, 10, 12); R(g, 9, 12, 9, 12)
    elif ch == "I":
        g = grid(5); R(g, 1, 0, 3, 14); R(g, 0, 0, 4, 0); R(g, 0, 14, 4, 14)
    elif ch == "N":
        g = grid(13); R(g, 1, 0, 2, 14); R(g, 10, 0, 11, 14); D(g, 2.5, 0, 10.5, 14, 3)
        R(g, 0, 0, 3, 0); R(g, 0, 14, 3, 14); R(g, 9, 0, 12, 0)
    elif ch == "A":
        g = grid(14); D(g, 6, 0, 2, 14, 2); D(g, 7, 0, 11, 14, 3); R(g, 5, 0, 7, 0); R(g, 4, 9, 9, 10)
        R(g, 0, 14, 3, 14); R(g, 9, 14, 13, 14)
    elif ch == "J":
        g = grid(9); R(g, 4, 0, 6, 11); R(g, 3, 0, 8, 0); R(g, 4, 12, 6, 12); R(g, 2, 13, 5, 13); R(g, 0, 14, 3, 14); R(g, 0, 11, 1, 13)
    elif ch == "E":
        g = grid(12); R(g, 1, 0, 3, 14); R(g, 0, 0, 10, 1); R(g, 10, 0, 10, 3); R(g, 3, 6, 8, 7); R(g, 8, 5, 8, 8)
        R(g, 0, 13, 11, 14); R(g, 11, 11, 11, 12)
    elif ch == "R":
        g = grid(13); R(g, 1, 0, 3, 14); R(g, 0, 0, 9, 1); R(g, 4, 7, 9, 8); R(g, 9, 1, 10, 7); R(g, 10, 2, 11, 6)
        g[1][10] = 0; g[7][10] = 0; g[0][9] = 1
        D(g, 7, 8, 10.5, 14, 3); R(g, 0, 14, 4, 14); R(g, 9, 14, 12, 14)
    elif ch == "O":
        g = grid(14)
        for y in range(LOGO_H):
            for x in range(14):
                out = ((x + .5 - 7) / 7) ** 2 + ((y + .5 - 7.5) / 7.5) ** 2 <= 1
                inn = ((x + .5 - 7) / 4.2) ** 2 + ((y + .5 - 7.5) / 6.0) ** 2 <= 1
                g[y][x] = 1 if out and not inn else 0
    elif ch == "T":
        g = grid(13); R(g, 5, 0, 7, 14); R(g, 0, 0, 12, 1); R(g, 0, 2, 0, 3); R(g, 12, 2, 12, 3); R(g, 4, 14, 8, 14)
    else:
        raise KeyError(ch)
    return g


def logo_mask():
    """Píxeles del logo en coordenadas de pantalla (centrado en x)."""
    glyphs = [_glyph(c) for c in LOGO_TEXT]
    width = sum(len(g[0]) for g in glyphs) + LOGO_GAP * (len(glyphs) - 1)
    x = (W - width) // 2
    pts = set()
    for g in glyphs:
        for y, row in enumerate(g):
            for i, v in enumerate(row):
                if v:
                    pts.add((x + i, LOGO_Y + y))
        x += len(g[0]) + LOGO_GAP
    return pts


def logo_shade(mask):
    """Índice de la rampa 'logo' de cada píxel: oro más claro arriba, más oscuro abajo,
    y los bordes que miran arriba a la derecha (hacia el rayo) un escalón más claros."""
    out = {}
    for (x, y) in mask:
        r = y - LOGO_Y
        i = 5 if r <= 1 else 4 if r <= 5 else 3 if r <= 9 else 2
        if (x, y - 1) not in mask or ((x + 1, y) not in mask and r <= 7):
            i = min(5, i + 1)
        elif (x - 1, y) not in mask and r >= 8:
            i = max(1, i - 1)
        out[(x, y)] = i
    return out


# ---------------------------------------------------------------- partes fijas (se calculan una vez)
class Scene:
    def __init__(self):
        rng = noise_rng(SEED)
        self.trunk, self.branches = bolt()
        all_bolt = self.trunk + [p for b, _ in self.branches for p in b]
        dist = _dist_field(all_bolt[::2], 150, 0, W, 150)
        self.gv = {k: math.exp(-d / 24.0) for k, d in dist.items()}

        self.cloud = {}
        if CLOUD:
            for y in range(0, 40):
                for x in range(150, W):
                    prof = math.exp(-((y - 12) / 11) ** 2) * min(1.0, (x - 150) / 70)
                    dens = fbm(x / 26, y / 9, SEED + 5) * prof
                    if dens > 0.32:
                        self.cloud[(x, y)] = dens

        self.sky = [[(y / 128) ** 1.25 * 0.95 + (fbm(x / 70, y / 30, SEED + 1) - 0.5) * 0.12 for x in range(W)] for y in range(H)]

        self.stars = []
        trng = noise_rng(SEED + 3)
        for _ in range(140):
            x, y = rng.randrange(W), int(rng.random() ** 1.6 * 112)
            if (x, y) in self.cloud or self.gv.get((x, y), 0) > 0.12 or any((x + dx, y + dy) in self.cloud for dx in (-2, 2) for dy in (-2, 2)):
                continue
            k = rng.random()
            kind = 0 if k < 0.6 else 1 if k < 0.93 else 2
            # titileo: período que divide al loop, para que no salte al repetirse
            period = trng.choice((12, 18, 36, 0, 0))
            self.stars.append((x, y, kind, period, trng.randrange(36)))

        # colinas: (capa, valor base, término de luz del rayo, cercanía al rayo)
        self.hills = {}
        hx = HIT[0]
        for li, (ridge, lo, fall) in enumerate([(ridge_far, 3, 0.03), (ridge_mid, 1, 0.035), (ridge_near, 0, 0.05)]):
            for x in range(W):
                top = round(ridge(x))
                slope = ridge(x + 1) - ridge(x - 1)
                face = max(-1.0, min(1.0, slope * max(-1.0, min(1.0, (hx - x) / 24.0)) * 0.6))
                fl = 1.0 / (1.0 + abs(x - hx) / 70.0)
                for y in range(max(0, top), H):
                    dd = y - top
                    v = 1.0 if dd == 0 else 0.7 - dd * fall + 0.5 * face * fl + 0.2 * fl
                    self.hills[(x, y)] = (li, lo, v, face * fl, fl)
        self.hill_n = {0: 3, 1: 4, 2: 3}               # escalones normales de cada capa

        self.cit = {}
        draw_citadel(self.cit)
        for k in list(self.cit):                       # tapa la colina media; la cercana la tapa a ella
            h = self.hills.get(k)
            if h is not None and h[0] == 2:
                del self.cit[k]
            else:
                self.hills[k] = None

        self.logo = logo_mask()
        self.logo_i = logo_shade(self.logo)
        self.logo_x0 = min(x for x, _ in self.logo)
        self.logo_x1 = max(x for x, _ in self.logo)

        frng = noise_rng(SEED + 9)
        self.flies = []
        for _ in range(11):
            self.flies.append(dict(cx=frng.randrange(10, 310), cy=frng.randrange(138, 172),
                                   ax=frng.randrange(3, 9), ay=frng.randrange(2, 5),
                                   kx=frng.choice((1, 2)), ky=frng.choice((1, 2, 3)),
                                   ph=frng.random() * math.tau, on=frng.randrange(36), dur=frng.randrange(10, 20)))


# ---------------------------------------------------------------- un cuadro
def hbolt_path(head, seed):
    """Rayo horizontal desde la aguja hasta la cabeza (x), a la altura del logo."""
    rng = noise_rng(seed)
    pts = _zigzag((HIT[0] - 2, HIT[1] - 1), (head, LOGO_Y + 6 + rng.choice((-1, 0, 1))), 0.09, 5, rng)
    return _pixel_perfect(_raster(pts))


def render(sc, st):
    img = canvas(W, H)
    night = RAMP["night"] + RAMP["bolt"][:3]        # el fogonazo sigue la rampa del cielo hacia el rayo
    hill, cit, bol, lamp, logo = RAMP["hill"], RAMP["citadel"], RAMP["bolt"], RAMP["lamp"], RAMP["logo"]
    t, flash, vg = st["t"], st["flash"], st["vglow"]

    hpath, hy = [], {}
    if st.get("head") is not None:
        hpath = hbolt_path(st["head"], st["seed"])
        for (x, y) in hpath:
            hy.setdefault(x, []).append(y)
    hk = st.get("hint", 1.0)
    head_x, head_y = (min(hpath)[0], min(hpath)[1]) if hpath else (0, 0)

    def glow(x, y):
        g = vg * sc.gv.get((x, y), 0.0)
        ys = hy.get(x)
        if ys:
            g = max(g, hk * math.exp(-min(abs(y - yy) for yy in ys) / 9.0))
        elif hpath and x < head_x:                       # delante de la cabeza: brillo redondo que se apaga
            g = max(g, hk * math.exp(-math.hypot(x - head_x, y - head_y) / 9.0))
        return g

    # cielo y nube
    for y in range(H):
        for x in range(W):
            gl = glow(x, y)
            v = min(1.0, sc.sky[y][x] + flash * 0.25) + 0.45 * gl + flash * 0.9 * sc.gv.get((x, y), 0.0)   # solo cerca del rayo pasa del cielo al blanco
            c = sc.cloud.get((x, y))
            if c is not None:
                under = 1 if (x, y + 2) not in sc.cloud else 0
                v = 0.1 + 0.75 * gl + 0.1 * under - (c - 0.32) * 0.4 + flash * (0.3 + 0.9 * sc.gv.get((x, y), 0.0))
            img.putpixel((x, y), night[band(v * 6 / (len(night) - 1), len(night), x, y, 0.3)])

    # estrellas (el fogonazo y el brillo del rayo las tapan)
    for (x, y, kind, period, ph) in sc.stars:
        if flash > 0.2 or glow(x, y) > 0.12:
            continue
        dim = st.get("twinkle", True) and period and ((t + ph) % period) < period // 3
        if kind == 0:
            img.putpixel((x, y), RAMP["night"][(5 if y < 60 else 4) - (1 if dim else 0)])
        elif kind == 1:
            img.putpixel((x, y), RAMP["night"][6] if dim else bol[2])
        else:
            img.putpixel((x, y), bol[2] if dim else bol[3])
            if not dim:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    img.putpixel((x + dx, y + dy), RAMP["night"][5])

    # colinas
    for (x, y), h in sc.hills.items():
        if h is None:
            continue
        li, lo, v, face, fl = h
        v = v + flash * (0.9 * face + 0.5 * fl)
        n = sc.hill_n[li]
        n_ext = len(hill) - lo                           # con el fogonazo puede subir hasta la cresta clara
        img.putpixel((x, y), hill[lo + band(v * (n - 1) / (n_ext - 1), n_ext, x, y, 0.3)])

    # Ciudadela
    hx, hyy = HIT
    idx = {}
    for (x, y), (v, strip) in sc.cit.items():
        f = 1.0 / (1.0 + math.hypot(x - hx, y - hyy) / 60.0)
        idx[(x, y)] = band(v + flash * 0.6 * f, len(cit), x, y, strip)
    for (x, y), i in list(idx.items()):
        sx = 1 if hx > x else -1
        if (x + sx, y) not in idx or (x, y - 1) not in idx:
            idx[(x, y)] = min(len(cit) - 1, i + 1)
    for (x, y), i in idx.items():
        img.putpixel((x, y), cit[i])
    draw_windows(img)

    # luciérnagas
    if st.get("flies", True):
        for f in sc.flies:
            a = math.tau * t / 36
            x = round(f["cx"] + f["ax"] * math.sin(a * f["kx"] + f["ph"]))
            y = round(f["cy"] + f["ay"] * math.sin(a * f["ky"] + f["ph"] * 1.7))
            age = (t - f["on"]) % 36
            if age >= f["dur"]:
                continue
            bright = 2 if 2 <= age < f["dur"] - 2 else 1
            if 0 <= x < W and 0 <= y < H:
                img.putpixel((x, y), lamp[4] if bright == 2 else lamp[2])
                if bright == 2:
                    for dx, dy in ((1, 0), (-1, 0), (0, -1), (0, 1)):
                        if 0 <= x + dx < W and 0 <= y + dy < H:
                            img.putpixel((x + dx, y + dy), lamp[0])

    def draw_path(path, core, halo):
        on = set(path)
        for (x, y) in path:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p = (x + dx, y + dy)
                if p not in on and 0 <= p[0] < W and 0 <= p[1] < H and halo is not None \
                        and img.getpixel(p) not in (bol[2], bol[3]):     # no tapar el núcleo de otra rama
                    img.putpixel(p, halo)
        for (x, y) in path:
            if 0 <= x < W and 0 <= y < H:
                img.putpixel((x, y), core)

    # rayo horizontal (detrás del logo)
    if hpath:
        if hk >= 0.8:
            draw_path(hpath, bol[3], bol[1])
        else:
            draw_path(hpath, bol[1], None)

    # logo: aparece donde ya pasó la cabeza del rayo; recién revelado está al rojo blanco
    rev = st.get("reveal")
    if rev is not None:
        shadow = RAMP["night"][0]
        for (x, y) in sc.logo:
            if rev.get(x) is not None:
                for dx, dy in ((1, 1), (1, 2), (0, 2)):
                    p = (x + dx, y + dy)
                    if p not in sc.logo and 0 <= p[0] < W:
                        img.putpixel(p, shadow)
        for (x, y) in sc.logo:
            r0 = rev.get(x)
            if r0 is None:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p = (x + dx, y + dy)
                if p not in sc.logo:
                    img.putpixel(p, logo[0])
        gx = st.get("glint")
        for (x, y) in sc.logo:
            r0 = rev.get(x)
            if r0 is None:
                continue
            age = t - r0
            i = sc.logo_i[(x, y)]
            if age <= 0:
                c = bol[3]
            elif age == 1:
                c = logo[5]
            elif age == 2:
                c = logo[min(5, i + 1)]
            else:
                c = logo[i]
                if gx is not None:
                    k = (x - gx) + (y - LOGO_Y) * 0.6
                    if 0 <= k < 1.5:
                        c = bol[3]
                    elif -1.5 <= k < 3:
                        c = logo[5]
            img.putpixel((x, y), c)

    # rayo vertical
    mode = st.get("vbolt")
    if mode:
        if mode == "full":
            for path, wgt in [(sc.trunk, 1.0)] + sc.branches:
                n = len(path)
                fades = [1.0 if path is sc.trunk else wgt * (1.0 - 0.55 * i / n) for i in range(n)]   # las ramas se apagan hacia la punta
                on = set(path)
                for (x, y), fd in zip(path, fades):
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        p = (x + dx, y + dy)
                        if p not in on and 0 <= p[0] < W and 0 <= p[1] < H and img.getpixel(p) not in (bol[2], bol[3]):
                            img.putpixel(p, bol[0] if fd < 0.75 else bol[1])
                for (x, y), fd in zip(path, fades):
                    if 0 <= x < W and 0 <= y < H:
                        img.putpixel((x, y), bol[3] if fd > 0.85 else bol[2])
        elif mode == "dim":
            draw_path(sc.trunk, bol[2], bol[0])
        else:                                            # líder bajando: fracción del tronco
            n = max(2, int(len(sc.trunk) * mode))
            draw_path(sc.trunk[:n], bol[2], bol[0])
        if mode in ("full", "dim"):
            x, y = HIT
            for dx, dy, c in ((0, 0, 3), (-1, 0, 2), (1, 0, 2), (0, 1, 2), (-2, 0, 1), (2, 0, 1), (-1, -1, 1), (1, -1, 1), (-1, 1, 1), (1, 1, 1)):
                img.putpixel((x + dx, y + dy), bol[c])
    return img


# ---------------------------------------------------------------- línea de tiempo
FPS = 12
INTRO = 58             # cuadros de la entrada (rayo y logo)
LOOP = 36              # cuadros del loop tranquilo (3 s); todos los períodos lo dividen


def timeline(sc):
    """Estados de cada cuadro de la entrada y del loop."""
    hx0, hx1 = HIT[0] - 4, sc.logo_x0 - 6
    t_h0, t_h1 = 16, 38                                   # el rayo horizontal cruza en 22 cuadros
    heads = {}
    for i in range(t_h0, t_h1):
        u = (i - t_h0) / (t_h1 - 1 - t_h0)
        heads[i] = round(hx0 - (hx0 - hx1) * (1 - (1 - u) ** 2))    # sale rápido y frena
    reveal_at = {}
    for x in range(sc.logo_x0, sc.logo_x1 + 1):
        for i in range(t_h0, t_h1):
            if heads[i] <= x:
                reveal_at[x] = i
                break

    flash = {11: 1.0, 12: 0.55, 13: 0.12, 14: 0.75, 15: 0.35, 16: 0.22, 17: 0.15, 18: 0.1}
    vmode = {9: 0.35, 10: 0.75, 11: "full", 12: "full", 14: "full", 15: "full"}
    for i in range(16, 40):
        vmode[i] = "dim" if i % 7 == 3 else "full"
    vmode[40] = vmode[41] = "dim"

    states = []
    for i in range(INTRO + LOOP):
        st = dict(t=i, flash=flash.get(i, 0.06 if 18 < i < 40 else 0.0))
        m = vmode.get(i)
        st["vbolt"] = m
        st["vglow"] = 1.0 if m == "full" else 0.55 if m == "dim" else 0.2 if isinstance(m, float) else 0.0
        if t_h0 <= i < t_h1:
            st["head"], st["seed"] = heads[i], SEED * 100 + i
        elif t_h1 <= i < 42:                              # queda prendido un momento y se apaga
            st["head"], st["seed"], st["hint"] = hx1, SEED * 100 + i, (1.0 if i < 40 else 0.5)
        if i >= t_h0:
            st["reveal"] = {x: r for x, r in reveal_at.items() if r <= i}
        if 46 <= i < 58:                                  # destello que recorre el logo una vez
            st["glint"] = sc.logo_x0 - 10 + (i - 46) * 15
        states.append(st)
    return states


def frames():
    sc = Scene()
    return [render(sc, st) for st in timeline(sc)]


def still(sc=None):
    """Fondo quieto (sin logo ni luciérnagas): lo usa login_menu y es el de la versión aprobada."""
    sc = sc or Scene()
    return render(sc, dict(t=0, flash=0.0, vglow=1.0, vbolt="full", flies=False, twinkle=False))


def dim_overlay():
    """Velo oscuro para que se lean los botones: transparente sobre el logo y parejo desde
    un poco más abajo. Mismo tamaño que el fondo para que Godot lo estire igual."""
    img = canvas(W, H)
    y0, y1 = LOGO_Y + LOGO_H + 4, LOGO_Y + LOGO_H + 18
    r, g, b, _ = P["dim"]
    for y in range(H):
        u = min(1.0, max(0.0, (y - y0) / (y1 - y0)))
        a = round(DIM_ALPHA * 255 * u * u * (3 - 2 * u))
        hline(img, 0, y, W, (r, g, b, a))
    return img


DIM_ALPHA = 0.35       # lo mismo que tenía el ColorRect "Dim" de title_menu
INTRO_COLS, LOOP_COLS = 8, 6


def build():
    sc = Scene()
    save(still(sc), "ui/title_bg.png")
    fr = [render(sc, st) for st in timeline(sc)]
    # hojas para TitleBackground.gd (ver title_menu.tscn): cuadros de 320x180, de izquierda a derecha
    save(sheet(fr[:INTRO], INTRO_COLS), "ui/title_intro.png")
    save(sheet(fr[INTRO:], LOOP_COLS), "ui/title_loop.png")
    save(dim_overlay(), "ui/title_dim.png")


if __name__ == "__main__":
    build()
    print("titulo ok")
