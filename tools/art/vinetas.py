"""Viñetas animadas de la intro y los finales (320x180, loops cortos).

- intro_1: el Cáliz del Linaje en su santuario; tres haces (Yunque, Astro, Niebla) suben del cáliz.
- intro_2: la Quiebra; Varek alza el Cáliz y estalla en fragmentos de las tres líneas.
- intro_3: amanecer en Raíz Baja; humo, árboles que se mecen, pájaros y el mozo de cuadra con Moco.
- ending_true: amanecer en la plaza de Raíz Baja; el Cáliz rearmado, el Héroe, Moco y los amigos.
- ending_normal: atardecer; los fragmentos se apagan en el pasto y la Ciudadela queda a lo lejos.

Cada viñeta deja el PNG quieto de siempre (primer cuadro) y una hoja con el loop
(ui/<nombre>_anim.png) que reproduce scripts/ui/SheetAnimation.gd."""
import math
from lib import *
from lib import _hash01

W, H = 320, 180
FPS = 12
LOOP = 36              # 3 s; todo lo que se mueve da vueltas enteras en este largo
COLS = 6


def _band_put(img, x, y, ramp, v, strip=0.3):
    if 0 <= x < W and 0 <= y < H:
        img.putpixel((x, y), ramp[band(v, len(ramp), x, y, strip)])


# =====================================================================  intro_1: el Cáliz
CUP = (160, 86)            # centro de la boca del cáliz
COLUMNS = (40, 94, 226, 280)
FLOOR_Y = 140


def _chalice_light(x, y):
    """Luz que da el cáliz encendido (y los haces que salen de él) en un punto."""
    d = math.hypot((x - CUP[0]) * 0.8, y - CUP[1])
    return 1.0 / (1.0 + d / 50.0)


def _beam_center(spread, y):
    by = CUP[1] - 2
    u = (by - y) / by
    return CUP[0] + spread * max(0.0, u) ** 1.25, u


def _beam_light(x, y):
    """Cuánto ilumina la pared el haz más cercano."""
    if y > CUP[1]:
        return 0.0
    best = 0.0
    for _, spread in BEAMS:
        cx, u = _beam_center(spread, y)
        d = abs(x - cx) - (3 + 12 * u)
        best = max(best, math.exp(-max(0.0, d) / 12.0) * (1 - 0.4 * u))
    return best


def _temple_static():
    """Pared, piso y altar: no cambian entre cuadros."""
    img = canvas(W, H)
    cit = RAMP["citadel"]
    for y in range(H):
        for x in range(W):
            L = _chalice_light(x, y)
            if y < FLOOR_Y:
                # pared de sillares: juntas un escalón más oscuras, cada hilada corrida media pieza
                row = y // 9
                bx = (x + (row % 2) * 9) % 18
                v = 0.04 + 0.55 * L + 0.45 * _beam_light(x, y) + (fbm(x / 40, y / 40, 3) - 0.5) * 0.08
                i = band(v, len(cit), x, y, 0.3)
                if y % 9 == 8 or bx == 17:
                    i = max(0, i - 1)
                img.putpixel((x, y), cit[i])
            else:
                # piso de losas: más claro cerca del altar, juntas que fugan al centro
                dy = y - FLOOR_Y
                v = 0.12 + 0.7 * L
                i = band(v, len(cit), x, y, 0.15)
                sc = (dy + 12) / 12
                seam = math.floor((x - 160) / sc / 18) != math.floor((x + 1 - 160) / sc / 18)
                if seam or dy in (0, 3, 7, 12, 19, 28):
                    i = max(0, i - 1)
                img.putpixel((x, y), cit[i])
    # sombra del altar en el piso
    for y in range(FLOOR_Y, FLOOR_Y + 6):
        for x in range(126, 195):
            img.putpixel((x, y), cit[max(0, cit.index(img.getpixel((x, y))) - 1)])
    # altar: losa arriba muy iluminada, frente con luz que baja
    for y in range(116, FLOOR_Y):
        for x in range(130, 191):
            if y < 120:
                v = 0.85 if y < 118 else 0.6
            else:
                v = 0.5 - (y - 120) * 0.015 - abs(x - 160) * 0.004
            if x in (130, 190) or y == 120:
                v -= 0.15
            _band_put(img, x, y, cit, v, 0.25)
    for x in range(127, 194):               # borde de la losa
        _band_put(img, x, 115, cit, 0.75)
        _band_put(img, x, 116, cit, 0.95 if 140 < x < 180 else 0.8, 0)
    # tallado de las tres líneas en el frente del altar
    for cx, ramp in ((144, RAMP["yunque"]), (160, RAMP["astro"]), (176, RAMP["niebla"])):
        for y in range(125, 134):
            img.putpixel((cx, y), ramp[1])
        img.putpixel((cx - 1, 125), ramp[1]); img.putpixel((cx + 1, 125), ramp[1])
    return img


def _columns_layer():
    """Columnas delante de los haces, iluminadas del lado que mira al cáliz."""
    img = canvas(W, H)
    cit = RAMP["citadel"]
    for cx in COLUMNS:
        side = 1 if CUP[0] > cx else -1
        r = 7
        for y in range(22, FLOOR_Y - 6):
            for x in range(cx - r, cx + r):
                nx = (x + 0.5 - cx) / r
                lam = max(0.0, nx * side * 0.9 + 0.2)
                v = 0.12 + 1.0 * lam * _chalice_light(x, y)
                i = band(v, len(cit), x, y, 0.3)
                if (x - cx + r) % 4 == 3 and abs(nx) < 0.8:        # estrías
                    i = max(0, i - 1)
                img.putpixel((x, y), cit[i])
        for (y0, y1, w) in ((14, 18, 11), (18, 22, 9), (FLOOR_Y - 6, FLOOR_Y - 3, 9), (FLOOR_Y - 3, FLOOR_Y, 11)):
            for y in range(y0, y1):
                for x in range(cx - w, cx + w):
                    v = 0.25 + 0.6 * _chalice_light(x, y) + (0.2 if y == y0 else 0) + 0.15 * side * (x - cx) / w
                    _band_put(img, x, y, cit, v, 0)
    return img


def _chalice(img, t):
    """Cáliz de oro: copa, nudo, pie. Brilla desde adentro; el brillo de la boca late."""
    gold = RAMP["logo"]
    cx = CUP[0]

    def put(x, y, v):
        img.putpixel((x, y), gold[max(1, band(v, len(gold), x, y, 0.3))])

    # copa: de 28 px de ancho en la boca a 6 abajo
    for y in range(CUP[1], 104):
        u = (y - CUP[1]) / (104 - CUP[1])
        half = 14 * (1 - u ** 1.6) + 3 * u
        for x in range(math.floor(cx - half), math.ceil(cx + half)):
            nx = (x + 0.5 - cx) / max(1, half)
            v = 0.55 + 0.4 * (1 - abs(nx + 0.25)) - 0.25 * u + (0.25 if y == CUP[1] else 0)
            put(x, y, v)
    # nudo, pie y base
    for (y0, y1, half) in ((104, 107, 2), (107, 110, 4), (110, 112, 2), (112, 114, 3), (114, 116, 9)):
        for y in range(y0, y1):
            for x in range(cx - half, cx + half):
                nx = (x + 0.5 - cx) / half
                put(x, y, 0.45 + 0.35 * (1 - abs(nx + 0.3)) - (0.15 if y == y1 - 1 else 0))
    # contorno oscuro para que se separe del fondo
    pts = [(x, y) for y in range(CUP[1], 116) for x in range(cx - 16, cx + 16) if img.getpixel((x, y)) in gold]
    s = set(pts)
    for (x, y) in pts:
        for dx, dy in ((1, 0), (-1, 0), (0, 1)):
            if (x + dx, y + dy) not in s:
                img.putpixel((x + dx, y + dy), gold[0])
    # la luz adentro de la boca
    k = 0.5 + 0.5 * math.sin(math.tau * t / LOOP * 2)
    for x in range(cx - 12, cx + 12):
        img.putpixel((x, CUP[1]), RAMP["lamp"][4] if abs(x - cx) < 6 + 3 * k else gold[5])
    for x in range(cx - 8, cx + 8):
        img.putpixel((x, CUP[1] - 1), RAMP["bolt"][3] if abs(x - cx) < 3 + 2 * k else RAMP["lamp"][4])


BEAMS = (("yunque", -78), ("astro", 0), ("niebla", 78))   # (rampa, corrimiento en x arriba de todo)


def _beams(img, t):
    """Tres haces que suben del cáliz y se abren: núcleo claro, borde que se funde con el
    fondo con tramado. La textura sube y da una vuelta entera por loop."""
    by = CUP[1] - 2
    period = 24
    for k, (name, spread) in enumerate(BEAMS):
        ramp = RAMP[name]
        for y in range(0, by + 1):
            cx, u = _beam_center(spread, y)
            half = 3 + 12 * u
            for x in range(math.floor(cx - half * 1.5), math.ceil(cx + half * 1.5) + 1):
                if not 0 <= x < W:
                    continue
                off = abs(x + 0.5 - cx) / half
                if off > 1.5:
                    continue
                n = tnoise((x - cx) / 3 + k * 40, y / 7 + t * period / LOOP, period, 11 + k)
                v = (1 - (off / 1.5) ** 1.3) * (0.8 + 0.4 * (n - 0.5)) - 0.25 * u + (0.2 if u < 0.12 else 0)
                if v < 0.1:
                    continue
                if v < 0.3 and bayer(x, y) > (v - 0.1) / 0.2:      # borde translúcido
                    continue
                img.putpixel((x, y), ramp[band(v, len(ramp), x, y, 0.3)])


def _motes(img, t):
    """Chispas de las tres líneas que suben del cáliz y se apagan arriba."""
    rng = noise_rng(5)
    rise = 54                                        # sube 54 px por loop: 1,5 px por cuadro
    for i in range(26):
        ramp = RAMP[("yunque", "astro", "niebla", "logo")[i % 4]]
        x0 = CUP[0] + rng.uniform(-60, 60)
        ph = rng.randrange(LOOP)
        k = rng.choice((1, 1, 2))
        h = ((t + ph) % LOOP) / LOOP * rise * k
        y = round(CUP[1] - 4 - h * (1.0 if k == 1 else 0.9))
        x = round(x0 + 3 * math.sin(math.tau * ((t + ph) / LOOP * k) + i))
        age = h / (rise * k)
        if age > 0.85 or not (0 <= x < W and 0 <= y < H):
            continue
        img.putpixel((x, y), ramp[4] if age < 0.4 else ramp[3])


def intro_1_frames():
    base = _temple_static()
    cols = _columns_layer()
    out = []
    for t in range(LOOP):
        img = base.copy()
        _beams(img, t)
        img.alpha_composite(cols)
        _chalice(img, t)
        _motes(img, t)
        out.append(img)
    return out


# =====================================================================  intro_2: la Quiebra
BLAST = (160, 84)          # la boca del Cáliz en manos de Varek
FLOOR2 = 150
N_RAYS = 14


def _in_cap(x, y, ax, ay, bx, by, ra, rb):
    """¿El píxel cae dentro de un tubo de a a b que va de radio ra a rb?"""
    px_, py_ = x + 0.5, y + 0.5
    dx, dy = bx - ax, by - ay
    L2 = dx * dx + dy * dy or 1
    u = max(0.0, min(1.0, ((px_ - ax) * dx + (py_ - ay) * dy) / L2))
    cx, cy = ax + dx * u, ay + dy * u
    return math.hypot(px_ - cx, py_ - cy) <= ra + (rb - ra) * u


def _varek_mask():
    """Silueta del Duque alzando el Cáliz: capa, corona, brazos arriba."""
    caps = [
        (155, 134, 153, FLOOR2 - 1, 3, 2.5), (165, 134, 167, FLOOR2 - 1, 3, 2.5),     # piernas
        (160, 116, 160, 133, 6, 7),                                                   # torso
        (153, 116, 150, 104, 2.6, 2.2), (167, 116, 170, 104, 2.6, 2.2),               # brazos
        (150, 104, 155, 93, 2.2, 1.8), (170, 104, 165, 93, 2.2, 1.8),                 # antebrazos
        (160, 110, 160, 114, 2.5, 2.5),                                               # cuello
    ]
    m = set()
    for y in range(80, FLOOR2):
        for x in range(130, 190):
            if any(_in_cap(x, y, *c) for c in caps):
                m.add((x, y))
            if ((x + 0.5 - 160) / 4.5) ** 2 + ((y + 0.5 - 107) / 5) ** 2 <= 1:          # cabeza
                m.add((x, y))
            # capa: de los hombros al piso, se abre y termina con borde ondulado
            if 114 <= y < FLOOR2:
                u = (y - 114) / (FLOOR2 - 114)
                half = 8 + 12 * u
                bottom = FLOOR2 - 1 - (1 if math.sin(x * 0.9) > 0.3 else 0)
                if abs(x + 0.5 - 160) <= half and y <= bottom:
                    m.add((x, y))
    for cx in (157, 160, 163):                                                        # corona
        for y in range(101 - (1 if cx == 160 else 0), 103):
            m.add((cx, y))
    for y in range(101, 103):
        for x in range(156, 165):
            m.add((x, y))
    # el Cáliz en las manos: copa chica sobre las manos
    for y in range(BLAST[1], 93):
        half = 6 - (y - BLAST[1]) * 0.6 if y < 90 else 1
        for x in range(math.floor(160 - half), math.ceil(160 + half)):
            m.add((x, y))
    return m


def _blast_value(x, y, t):
    """Brillo del estallido: núcleo que late, rayos que giran y dos ondas que salen."""
    dx, dy = x + 0.5 - BLAST[0], (y + 0.5 - BLAST[1]) * 1.15
    d = math.hypot(dx, dy)
    pulse = 1.0 + 0.1 * math.sin(math.tau * t / LOOP * 2)
    v = 0.1 + 0.95 / (1.0 + d / (30 * pulse))
    ang = math.atan2(dy, dx)
    rot = math.tau / N_RAYS * t / LOOP                       # un rayo de giro por loop
    ray = (0.5 + 0.5 * math.cos(N_RAYS * (ang - rot))) ** 10
    ray2 = (0.5 + 0.5 * math.cos(9 * (ang + rot * 1.5555))) ** 14   # 9 rayos finos al revés (1,5555 = 14/9)
    v += (0.32 * ray + 0.18 * ray2) / (1.0 + d / 90)
    for k in range(2):                                       # ondas de choque
        ph = ((t / LOOP) * 2 + k * 0.5) % 1.0
        r = 10 + ph * 190
        if abs(d - r) < 2.2:
            v += 0.22 * (1 - ph)
    return v, d


def intro_2_frames():
    sky = RAMP["quiebra"] + RAMP["blast"]
    mask = _varek_mask()
    rng = noise_rng(17)
    shards = []
    for i in range(34):
        shards.append(dict(a=rng.uniform(0, math.tau), r0=rng.uniform(0, 200), k=1,
                           ramp=("yunque", "astro", "niebla", "logo")[i % 4], s=rng.choice((1, 2, 2))))
    sparks = [dict(a=rng.uniform(0, math.tau), r0=rng.uniform(0, 220), k=rng.choice((2, 3))) for _ in range(40)]
    out = []
    for t in range(LOOP):
        img = canvas(W, H)
        pulse = 1.0 + 0.1 * math.sin(math.tau * t / LOOP * 2)
        for y in range(H):
            for x in range(W):
                if y < FLOOR2:
                    v, d = _blast_value(x, y, t)
                    img.putpixel((x, y), sky[band(v, len(sky), x, y, 0.3)])
                else:
                    dy = y - FLOOR2
                    d = math.hypot(x - BLAST[0], (y - BLAST[1]) * 1.4)
                    v = 0.1 + 0.85 / (1 + d / (75 * pulse))
                    # sombra larga de Varek hacia el que mira
                    half = 10 + dy * 1.3
                    if abs(x - 160) < half and dy < 30:
                        v -= 0.3 * (1 - dy / 30)
                    floor = RAMP["quiebra"]
                    i = band(v, len(floor), x, y, 0.2)
                    sc = (dy + 10) / 10
                    if math.floor((x - 160) / sc / 20) != math.floor((x + 1 - 160) / sc / 20) or dy in (0, 3, 8, 15, 25):
                        i = max(0, i - 1)
                    img.putpixel((x, y), floor[i])
        # fragmentos de las tres líneas que salen volando (dan vueltas enteras por loop)
        for sh in shards:
            r = (sh["r0"] + t / LOOP * 200 * sh["k"]) % 200
            if r < 16:
                continue
            ca, sa = math.cos(sh["a"]), math.sin(sh["a"]) * 0.85
            x, y = round(BLAST[0] + ca * r), round(BLAST[1] + sa * r)
            ramp = RAMP[sh["ramp"]]
            for j in (2, 1):                                 # estela corta
                img_x, img_y = round(x - ca * j * 2), round(y - sa * j * 2)
                if 0 <= img_x < W and 0 <= img_y < FLOOR2:
                    img.putpixel((img_x, img_y), ramp[1])
            # trozo: rombo de 3 (o 5) px, claro arriba a la izquierda (mira al estallido) y con borde oscuro
            shape = ((0, -1, 3), (-1, 0, 3), (0, 0, 4), (1, 0, 2), (0, 1, 1)) if sh["s"] == 2 else ((0, 0, 4), (1, 0, 2), (0, 1, 1))
            for dx, dy, c in shape:
                if 0 <= x + dx < W and 0 <= y + dy < FLOOR2:
                    img.putpixel((x + dx, y + dy), ramp[c])
        for sp in sparks:
            r = (sp["r0"] + t / LOOP * 220 * sp["k"]) % 220
            x, y = round(BLAST[0] + math.cos(sp["a"]) * r), round(BLAST[1] + math.sin(sp["a"]) * r * 0.85)
            if r > 20 and 0 <= x < W and 0 <= y < FLOOR2:
                img.putpixel((x, y), RAMP["blast"][4 if r < 120 else 3])
        # Varek a contraluz: silueta negra con borde encendido del lado del estallido
        for (x, y) in mask:
            img.putpixel((x, y), RAMP["quiebra"][0])
        for (x, y) in mask:
            tx, ty = BLAST[0] - x, BLAST[1] - y
            n = math.hypot(tx, ty) or 1
            sx = round(tx / n); sy = round(ty / n)
            if (x + sx, y + sy) not in mask or (x, y - 1) not in mask:
                img.putpixel((x, y), RAMP["blast"][0] if y < 120 else RAMP["quiebra"][4])
        # el núcleo tapa la boca del Cáliz: es de ahí que sale todo
        for y in range(BLAST[1] - 9, BLAST[1] + 5):
            for x in range(BLAST[0] - 10, BLAST[0] + 11):
                d = math.hypot(x + 0.5 - BLAST[0], (y + 0.5 - BLAST[1]) * 1.3)
                rr = 6.5 * pulse
                if d < rr:
                    img.putpixel((x, y), RAMP["blast"][4] if d < rr * 0.55 else RAMP["blast"][3])
        out.append(img)
    return out


# =====================================================================  intro_3: Raíz Baja
SUN = (64, 84)


def _sky_value(x, y):
    """0 arriba (azul) a 1 cerca del sol (dorado)."""
    d = math.hypot((x - SUN[0]) * 0.6, (y - SUN[1]) * 1.4)
    return min(0.84, max(0.0, 0.15 + 0.55 * y / 95 + 0.45 * max(0.0, 1 - d / 140)))


def _ridge(x, base, amp, ph, k1=0.021, k2=0.067):
    return base - amp * (0.6 + 0.4 * math.sin(x * k1 + ph) + 0.25 * math.sin(x * k2 + ph * 2))


def _village_static():
    img = canvas(W, H)
    ra = RAMP["alba"]
    for y in range(0, 110):
        for x in range(W):
            _band_put(img, x, y, ra, _sky_value(x, y), 0.4)
    # nubes alargadas iluminadas desde abajo
    for (cx, cy, rx, ry) in ((70, 30, 46, 5), (120, 22, 30, 4), (200, 46, 52, 5), (300, 34, 34, 4), (20, 54, 26, 3)):
        for y in range(int(cy - ry), int(cy + ry) + 1):
            for x in range(int(cx - rx), int(cx + rx) + 1):
                nx, ny = (x - cx) / rx, (y - cy) / ry
                wob = 0.25 * math.sin(x * 0.3 + cy)
                if nx * nx + ny * ny * (1 + wob) <= 1 and 0 <= x < W:
                    v = 0.55 + 0.4 * ny + 0.25 * max(0.0, 1 - math.hypot(x - SUN[0], y - SUN[1]) / 150)
                    _band_put(img, x, y, ra, v, 0.2)
    # sol detrás de las montañas
    for y in range(SUN[1] - 16, SUN[1] + 16):
        for x in range(SUN[0] - 16, SUN[0] + 16):
            d = math.hypot(x - SUN[0], y - SUN[1])
            if d <= 11:
                img.putpixel((x, y), RAMP["blast"][4] if d < 9.5 else ra[6])
    # montañas lejanas y colinas
    rl = RAMP["lejos"]
    for x in range(W):
        top = int(_ridge(x, 100, 22, 2.0))
        for y in range(top, H):
            haze = (y - top) / 30
            v = 0.85 - 0.55 * min(1, haze) + 0.25 * max(0.0, 1 - abs(x - SUN[0]) / 80)
            _band_put(img, x, y, rl, v, 0.3)
    rc = RAMP["colina"]
    for x in range(W):
        top = int(_ridge(x, 108, 9, 4.1, 0.03, 0.09))
        for y in range(top, H):
            v = 0.75 - 0.4 * (y - top) / 12 + 0.15 * math.sin(x * 0.03)
            _band_put(img, x, y, rc, v, 0.3)
    # pradera con textura y luz rasante del amanecer
    for y in range(112, H):
        for x in range(W):
            v = 0.5 + 0.18 * (fbm(x / 22, y / 9, 7) - 0.5) * 2 + 0.12 * (1 - (y - 112) / 68) + 0.1 * (x / W)
            if _hash01(x // 2, y, 3) > 0.94:
                v += 0.2
            px(img, x, y, (P["grass_dd"], P["grass_d"], P["grass"], P["grass_l"])[band(v, 4, x, y, 0.25)])
    # camino que baja hacia el pozo
    for y in range(118, H):
        half = 5 + (y - 118) * 0.9
        cx = 150 + 6 * math.sin((y - 118) * 0.05)
        for x in range(int(cx - half), int(cx + half) + 1):
            if 0 <= x < W:
                e = abs(x + 0.5 - cx) / half
                if e > 0.92 and _hash01(x, y, 5) > 0.5:
                    continue
                v = 0.6 - 0.25 * e + (_hash01(x // 2, y // 2, 9) - 0.5) * 0.25
                px(img, x, y, (P["path_d"], P["path"], P["path_l"])[band(v, 3, x, y, 0.2)])
    return img


BIRDS = ((150, 36, 0.0), (164, 32, 1.3), (178, 38, 2.4))


def _bird(img, x, y, t, k):
    up = ((t + k * 3) // 3) % 2 == 0
    c = RAMP["alba"][0]
    px(img, x, y, c)
    if up:
        px(img, x - 1, y - 1, c); px(img, x - 2, y - 2, c); px(img, x + 1, y - 1, c); px(img, x + 2, y - 2, c)
    else:
        px(img, x - 1, y, c); px(img, x - 2, y + 1, c); px(img, x + 1, y, c); px(img, x + 2, y + 1, c)


def intro_3_frames():
    """Amanecer sobre Raíz Baja: humo en la chimenea de la taberna, árboles que se mecen,
    pájaros dando vueltas y el mozo de cuadra con Moco al lado del pozo."""
    import objects as ob
    from chars import person_frames, PLAYER_PAL, make_moco
    base = _village_static()
    tav = ob.tavern()
    smoke = ob.smoke_frames(tav, tav.width - 14.5, n=LOOP)
    hero = person_frames(PLAYER_PAL)[0]
    moco = make_moco()
    store = ob.building(72, 68, "roof_r", sign="bag", seed=1)
    frames = []
    for t in range(LOOP):
        img = base.copy()
        # pájaros en una ronda lenta
        for k, (bx, by, ph) in enumerate(BIRDS):
            a = math.tau * t / LOOP + ph
            _bird(img, int(bx + 10 * math.cos(a)), int(by + 4 * math.sin(a)), t, k)
        # niebla del valle que respira
        mist = 0.5 + 0.5 * math.sin(math.tau * t / LOOP)
        for y in range(104, 116):
            for x in range(W):
                a = (1 - abs(y - 110) / 6) * (0.35 + 0.2 * mist) * (0.6 + 0.4 * math.sin(x * 0.05 + t * math.tau / LOOP))
                if (bayer(x, y) + 0.5) / 16 < a * 0.8:
                    px(img, x, y, RAMP["lejos"][3])
        t8 = (t * 8 // LOOP) % 8
        items = [
            (ob.tree_frame(1, t, LOOP), 18, 122), (ob.pine_frame(2, t, LOOP), 312, 120), (ob.tree_frame(8, t, LOOP), 104, 126),
            (smoke[t], 250, 128), (store, 156, 124), (ob.pine_frame(2, (t + 9) % LOOP, LOOP), 8, 150),
            (ob.bush_frame(t, LOOP), 122, 134), (ob.flowers_frame(t, LOOP), 200, 152), (ob.lamp_frame(t8), 190, 148),
            (ob.well_frame(t8), 146, 156), (ob.flowers_frame((t + 12) % LOOP, LOOP), 52, 162), (ob.bush_frame((t + 20) % LOOP, LOOP), 70, 140),
            (hero, 174, 164), (moco.crop((16 * ((t // 6) % 2), 0, 16 * ((t // 6) % 2) + 16, 16)), 192, 164),
            (ob.tree_frame(1, (t + 18) % LOOP, LOOP), 300, 188), (ob.bush_frame((t + 7) % LOOP, LOOP), 236, 174),
        ]
        items.sort(key=lambda i: i[2])
        for im, cx, by in items:
            img.alpha_composite(im, (int(cx - im.width / 2), by - im.height))
        frames.append(img)
    return frames


# =====================================================================  finales
def _chalice_small(img, cx, top, glow_t=None):
    """Cáliz de 14x16 (copa, nudo y pie) con luz de arriba a la izquierda."""
    gold = RAMP["logo"]
    shape = [(0, 7), (1, 7), (2, 6.5), (3, 6), (4, 5), (5, 4), (6, 2.5), (7, 1.5), (8, 1.5), (9, 2.5), (10, 1.5), (11, 1.5),
             (12, 3), (13, 5), (14, 6)]
    pts = []
    for dy, half in shape:
        for x in range(math.floor(cx - half), math.ceil(cx + half)):
            nx = (x + 0.5 - cx) / max(1, half)
            v = 0.6 + 0.35 * (1 - abs(nx + 0.3)) - dy * 0.02 + (0.3 if dy == 0 else 0)
            pts.append((x, top + dy, gold[max(1, band(v, len(gold), x, top + dy, 0.3))]))
    for (x, y, c) in pts:
        img.putpixel((x, y), c)
    s = {(x, y) for (x, y, _) in pts}
    for (x, y) in s:
        for dx, dy in ((1, 0), (-1, 0), (0, 1)):
            if (x + dx, y + dy) not in s:
                img.putpixel((x + dx, y + dy), gold[0])
    for x in range(cx - 6, cx + 6):                       # la luz adentro de la boca
        img.putpixel((x, top), RAMP["lamp"][4] if abs(x + 0.5 - cx) < 3 else gold[5])


def _hero_palette():
    from chars import palette
    return palette(hair="brown", hair_d="brown_d", cloth="white", cloth_d="iron_l", pants="iron_l", pants_d="iron",
                   belt="gold", boots="gold", boots_d="gold_d", vest=("gold", "gold_d"))


def ending_true_frames():
    from chars import person_frames, NPCS, make_moco
    sky = [hexc(c) for c in ("6f86c8", "8ea3d6", "b9b8d8", "e7c7b4", "f6d79a", "fde9b8")]
    grass = [P["grass_dd"], P["grass_d"], P["grass"], P["grass_l"]]
    stone = [P["stone_dd"], P["stone_d"], P["stone"], P["stone_l"]]
    haze = [hexc("8d8fa8"), hexc("a5a0b0"), hexc("c4b4b0")]
    SUN = (160, 104)
    rng = noise_rng(120)
    base = canvas(W, H)
    for y in range(H):
        for x in range(W):
            if y < 104:
                d = math.hypot(x - SUN[0], (y - SUN[1]) * 1.4)
                v = y / 104 * 0.75 + 0.35 / (1 + (d / 40) ** 2)
                base.putpixel((x, y), sky[band(v, len(sky), x, y, 0.3)])
            else:
                v = 0.45 + (y - 104) * 0.006 + (fbm(x / 30, y / 8, 121) - 0.5) * 0.3
                base.putpixel((x, y), grass[band(v, 4, x, y, 0.25)])
    # sol que asoma detrás de la plaza
    for y in range(90, 104):
        for x in range(140, 181):
            if math.hypot(x + 0.5 - SUN[0], y + 0.5 - SUN[1]) < 15:
                base.putpixel((x, y), hexc("fff6d8"))
    # techos de Raíz Baja recortados contra el amanecer, con el borde encendido
    x = -4
    while x < W:
        w, h = rng.randrange(18, 30), rng.randrange(10, 18)
        if abs(x + w / 2 - 160) < 34:
            x += w
            continue
        top = 104 - h
        for yy in range(top, 104):
            for xx in range(x, x + w):
                c = haze[1] if xx < x + w // 2 else haze[0]
                base.putpixel((max(0, min(W - 1, xx)), yy), c)
        for k in range(8):
            for xx in range(x - 1 + k, x + w + 1 - k):
                if 0 <= xx < W:
                    base.putpixel((xx, top - k), haze[2] if k == 7 or xx < x + w // 2 else haze[1])
        for wx in range(x + 4, x + w - 3, 7):
            if rng.random() < 0.5 and 0 <= wx < W - 1:
                base.putpixel((wx, top + 5), P["window"]); base.putpixel((wx + 1, top + 5), P["window"])
        x += w + rng.randrange(1, 6)
    # plaza empedrada en perspectiva: hiladas que crecen hacia adelante, adoquines corridos
    rows_y, yy, hh = [], 108, 2.0
    while yy < H:
        rows_y.append((int(yy), int(yy + hh)))
        yy += hh; hh *= 1.18
    for r, (y0, y1) in enumerate(rows_y):
        for y in range(y0, min(H, y1)):
            cw = 5 + (y - 108) * 0.22
            for x in range(W):
                dx, dy = (x - 160) / 150, (y - 142) / 34
                if dx * dx + dy * dy >= 1:
                    continue
                u = (x - 160) / cw + (r % 2) * 0.5
                cell = math.floor(u)
                v = 0.6 + 0.2 * (_hash01_(cell, r) - 0.5) - 0.3 * (dx * dx + dy * dy) + (0.15 if y == y0 else 0)
                c = stone[band(v, 4, x, y, 0)]
                if y == y1 - 1 or u - cell < 1 / cw:
                    c = stone[0]
                base.putpixel((x, y), c)
    # pedestal
    for y in range(116, 134):
        w = 9 if y < 120 or y > 129 else 7
        for x in range(160 - w, 160 + w):
            base.putpixel((x, y), stone[3] if x < 157 else stone[2] if x < 163 else stone[1])
    for x in range(150, 171):
        base.putpixel((x, 116), stone[3]); base.putpixel((x, 133), stone[0])

    hero = person_frames(_hero_palette())
    moco = make_moco()
    mo = [moco.crop((0, 0, 16, 16)), moco.crop((16, 0, 32, 16))]
    # amigos alrededor de la plaza: (nombre, x, y de los pies, vista: 0 abajo / 6 izq / 9 der)
    crowd = [("fen", 92, 136, 9), ("nilo", 70, 148, 9), ("ilse", 112, 156, 9), ("nico", 214, 152, 6),
             ("tadeo", 238, 140, 6), ("mirta", 258, 156, 6), ("lina", 200, 134, 6)]
    sprites = {}
    for name, *_ in crowd:
        pal, extra = NPCS[name]
        sprites[name] = person_frames(pal, extra)
    petals = [dict(x=rng.randrange(W), y0=rng.randrange(H), ph=rng.random() * math.tau,
                   c=rng.choice((P["white"], P["red_l"], P["gold_l"], P["blue_l"]))) for _ in range(28)]

    out = []
    for t in range(LOOP):
        img = base.copy()
        # tres haces suaves que salen del Cáliz hacia el cielo (con borde tramado)
        for k, (name, spread) in enumerate((("yunque", -70), ("astro", 0), ("niebla", 70))):
            ramp = RAMP[name]
            for y in range(0, 102):
                u = (102 - y) / 102
                cx = 160 + spread * u ** 1.2
                half = 2 + 8 * u
                for x in range(math.floor(cx - half), math.ceil(cx + half) + 1):
                    if not 0 <= x < W:
                        continue
                    off = abs(x + 0.5 - cx) / half
                    if off > 1:
                        continue
                    n = tnoise((x - cx) / 3 + k * 40, y / 7 + t * 24 / LOOP, 24, 30 + k)
                    v = (1 - off) * (0.7 + 0.4 * (n - 0.5)) - 0.35 * u
                    if v < 0.12 or (v < 0.3 and bayer(x, y) > (v - 0.12) / 0.18):
                        continue
                    img.putpixel((x, y), ramp[band(v, len(ramp), x, y, 0.3)])
        _chalice_small(img, 160, 101)
        # gente: de atrás para adelante; cada uno salta 1 px de alegría a su ritmo
        people = [(n, x, y, v) for (n, x, y, v) in crowd] + [("heroe", 144, 146, 0)]
        for (n, x, y, v) in sorted(people, key=lambda p: p[2]):
            fr = hero if n == "heroe" else sprites[n]
            hop = 1 if n != "heroe" and (t + x) % 12 < 2 else 0
            img.alpha_composite(fr[v], (x - 8, y - 24 - hop))
        mb = mo[(t // 3) % 2]
        img.alpha_composite(mb, (166, 132))
        # pétalos y chispas que caen despacio (dan una vuelta entera por loop)
        for p_ in petals:
            y = round(p_["y0"] + t / LOOP * 90) % H
            x = round(p_["x"] + 4 * math.sin(math.tau * t / LOOP + p_["ph"])) % W
            img.putpixel((x, y), p_["c"])
        out.append(img)
    return out


def _hash01_(a, b):
    from lib import _hash01
    return _hash01(a, b, 77)


def ending_normal_frames():
    from chars import person_frames, PLAYER_PAL
    sky = [hexc(c) for c in ("2a2346", "3c2f5a", "5a3d68", "84506c", "b0656a", "d4866e")]
    grass = [P["fgrass_dd"], P["fgrass_d"], P["fgrass"], P["fgrass_l"]]
    far = [hexc("2a2236"), hexc("342a42")]
    rng = noise_rng(130)
    base = canvas(W, H)
    for y in range(H):
        for x in range(W):
            if y < 108:
                v = y / 108 + (fbm(x / 60, y / 16, 131) - 0.5) * 0.12
                base.putpixel((x, y), sky[band(v, len(sky), x, y, 0.3)])
            else:
                v = 0.55 - (y - 108) * 0.004 + (fbm(x / 26, y / 8, 132) - 0.5) * 0.3
                base.putpixel((x, y), grass[band(v, 4, x, y, 0.25)])
    for _ in range(40):
        x, y = rng.randrange(W), rng.randrange(50)
        base.putpixel((x, y), sky[4])
    # nubes largas del atardecer
    for (cx, cy, w) in ((70, 40, 60), (230, 58, 80), (150, 24, 40)):
        for y in range(cy - 2, cy + 3):
            for x in range(cx - w, cx + w):
                if abs(x - cx) < w * (1 - abs(y - cy) / 3.2) and 0 <= x < W:
                    base.putpixel((x, y), sky[5] if y <= cy else sky[3])
    # colinas y la Ciudadela apagada a lo lejos
    for x in range(W):
        top = 100 - 6 * math.sin(x * 0.02 + 1) - 3 * math.sin(x * 0.07)
        for y in range(int(top), 108):
            base.putpixel((x, y), far[1] if y < top + 2 else far[0])
    for (x0, w, h, roof) in ((134, 8, 30, 6), (146, 10, 44, 8), (160, 12, 56, 10), (176, 10, 40, 8), (190, 8, 28, 6), (128, 70, 18, 0)):
        for y in range(100 - h, 104):
            for x in range(x0, x0 + w):
                base.putpixel((x, y), far[0])
        for k in range(roof):                          # techos en punta, como en el título
            for x in range(x0 + k * w // (2 * roof), x0 + w - k * w // (2 * roof)):
                base.putpixel((x, 100 - h - 1 - k), far[0])
        if not roof:
            for x in range(x0, x0 + w, 3):
                base.putpixel((x, 99 - h), far[0])
    hero = person_frames(PLAYER_PAL)[3]               # de espaldas, mirando la Ciudadela
    frags = [(96, 150), (128, 166), (196, 162), (226, 148), (160, 172)]
    blades = [(rng.randrange(W), rng.randrange(112, H)) for _ in range(160)]
    motes = [dict(x=rng.randrange(W), y0=rng.randrange(80, 170), ph=rng.random() * math.tau) for _ in range(14)]
    out = []
    for t in range(LOOP):
        img = base.copy()
        for (x, y) in blades:                         # el viento mueve las puntas del pasto
            sway = round(1.2 * math.sin(math.tau * t / LOOP + x * 0.05))
            img.putpixel((x, y), grass[3]); img.putpixel((max(0, min(W - 1, x + sway)), y - 1), grass[3])
        for k, (fx, fy) in enumerate(frags):          # fragmentos que se apagan: un último brillo débil
            ph = (t + k * 7) % LOOP
            lit = ph < 3
            for dx, dy, c in ((0, -2, 2), (-1, -1, 2), (0, -1, 3), (1, -1, 1), (-1, 0, 1), (0, 0, 2), (1, 0, 1), (0, 1, 0), (1, 1, 0)):
                img.putpixel((fx + dx, fy + dy), RAMP["logo"][max(1, c - 1) + (2 if lit else 0)])
            img.putpixel((fx + 2, fy + 1), P["fgrass_dd"]); img.putpixel((fx + 1, fy + 2), P["fgrass_dd"])
        img.alpha_composite(hero, (152, 124))
        for m in motes:                               # polvo que sube con la última luz
            y = round(m["y0"] - t / LOOP * 40) % 180
            x = round(m["x"] + 3 * math.sin(math.tau * t / LOOP + m["ph"])) % W
            if y < 170:
                img.putpixel((x, y), sky[5])
        out.append(img)
    return out


# =====================================================================  build
def build():
    f1 = intro_1_frames()
    save(f1[0], "ui/intro_1.png")
    save(sheet(f1, COLS), "ui/intro_1_anim.png")
    f2 = intro_2_frames()
    save(f2[0], "ui/intro_2.png")
    save(sheet(f2, COLS), "ui/intro_2_anim.png")
    f3 = intro_3_frames()
    save(f3[0], "ui/intro_3.png")
    save(sheet(f3, COLS), "ui/intro_3_anim.png")
    for name, fn in (("ending_true", ending_true_frames), ("ending_normal", ending_normal_frames)):
        fr = fn()
        save(fr[0], f"ui/{name}.png")
        save(sheet(fr, COLS), f"ui/{name}_anim.png")


if __name__ == "__main__":
    build()
    print("vinetas ok")
