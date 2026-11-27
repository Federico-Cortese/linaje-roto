"""Fondos de combate animados (320x180, loop de 36 cuadros a 12 fps = 3 s).

Cada fondo deja el PNG quieto de siempre (battle/bg_*.png, primer cuadro) y su hoja
battle/bg_*_anim.png (6x6 cuadros). scripts/battle/BattleBackground.gd cambia sola a la
hoja cuando battle.gd le pone el PNG, así que battle.gd no se toca.

Los luchadores se paran sobre y = 130 (x 82 y x 225): ahí el piso queda despejado y sin
detalle fuerte. Luz de arriba a la izquierda salvo que la escena tenga su propia fuente."""
import math
from lib import *

W, H = 320, 180
LOOP = 36
COLS = 6
GROUND = 130
P_HEX = {k: "%02x%02x%02x" % v[:3] for k, v in P.items()}


def put(img, x, y, c):
    if 0 <= x < W and 0 <= y < H and c is not None:
        img.putpixel((x, y), c)


def bput(img, x, y, ramp, v, strip=0.3):
    if 0 <= x < W and 0 <= y < H:
        img.putpixel((x, y), ramp[band(v, len(ramp), x, y, strip)])


def wave(t, k=1, ph=0.0):
    """Seno que da k vueltas enteras por loop."""
    return math.sin(math.tau * (t * k / LOOP) + ph)


def blink(t, on, dur):
    """¿Está prendido en el cuadro t? (se prende en 'on' y dura 'dur', cíclico)."""
    return (t - on) % LOOP < dur


def frames_of(static, anim):
    """Arma los 36 cuadros: copia del fondo fijo y encima lo que se mueve."""
    out = []
    for t in range(LOOP):
        img = static.copy()
        anim(img, t)
        out.append(img)
    return out


# =====================================================================  1. Bosque Susurrante
def _pine(img, cx, base, h, rx, ramp, haze=0.0, seed=0):
    """Pino de pisos: cada piso es un triángulo, más claro del lado de la luz (izquierda)."""
    rng = noise_rng(seed)
    tiers = max(3, h // 9)
    for k in range(tiers):
        top = base - h + k * (h * 0.8 / tiers)
        bot = top + h * 0.38
        w = rx * (0.35 + 0.65 * (k + 1) / tiers)
        for y in range(int(top), int(bot)):
            u = (y - top) / max(1, bot - top)
            half = w * u + 0.5
            jag = 1 if (y + k) % 3 == 0 and u > 0.6 else 0
            for x in range(math.floor(cx - half - jag), math.ceil(cx + half + jag)):
                nx = (x + 0.5 - cx) / max(1, half)
                v = 0.55 - 0.45 * nx - 0.25 * u + (0.15 if u < 0.25 else 0) + haze
                if rng.random() < 0.05:
                    v -= 0.2
                bput(img, x, y, ramp, v, 0.25)
    for y in range(base - 3, base):                     # tronco
        for x in range(cx - 1, cx + 1):
            put(img, x, y, P["wood_d"] if x < cx else P["wood_dd"])


def _oak_crown(cx, cy, r, seed):
    """Copa de roble: racimos de bultos. Devuelve {(x, y): valor de luz}."""
    rng = noise_rng(seed)
    blobs = [(cx, cy, r)]
    for _ in range(7):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.35, 0.7) * r
        blobs.append((cx + math.cos(a) * d, cy + math.sin(a) * d * 0.8, r * rng.uniform(0.45, 0.65)))
    out = {}
    for y in range(int(cy - r * 1.6), int(cy + r * 1.4)):
        for x in range(int(cx - r * 1.8), int(cx + r * 1.8)):
            best = None
            for (bx, by, br) in blobs:
                d = math.hypot(x + 0.5 - bx, (y + 0.5 - by) * 1.1) / br
                if d <= 1:
                    # luz de cada bulto desde arriba a la izquierda, más oscuro hacia el centro de la copa
                    nx, ny = (x + 0.5 - bx) / br, (y + 0.5 - by) / br
                    v = 0.55 - 0.45 * (nx * 0.6 + ny * 0.8) - 0.2 * d * d
                    v -= 0.25 * max(0.0, (y - cy) / r)
                    best = v if best is None else max(best, v)
            if best is not None:
                out[(x, y)] = best
    return out


def bosque():
    sky = [hexc(c) for c in ("4f86c9", "6a9ddb", "8cb8e8", "b4d3f0")]
    hazeg = [hexc(c) for c in ("5e8fa0", "7aa6ae", "93bab8")]
    pine = [hexc(c) for c in ("17352b", "214f37", "2f6e4a", "438a5c", "5fa36a")]
    leaf = [hexc(c) for c in ("1f4d24", "2c6a2e", "3f8f3a", "62b04c", "8ccf5e")]
    grass = [P["grass_dd"], P["grass_d"], P["grass"], P["grass_l"]]
    path = [P["path_dd"], P["path_d"], P["path"], P["path_l"]]
    img = canvas(W, H)
    for y in range(H):
        for x in range(W):
            bput(img, x, y, sky, y / 85 + (fbm(x / 60, y / 20, 2) - 0.5) * 0.08)
    # nubes (cúmulos): bultos que suben, base chata, luz arriba
    cl = [hexc("a9c8e8"), hexc("d2e4f5"), hexc("f6f9fc")]
    for (cx, base, w, hh, sd) in ((70, 40, 46, 16, 1), (190, 32, 60, 18, 2), (290, 44, 34, 12, 3)):
        for y in range(base - hh - 4, base + 1):
            for x in range(cx - w - 6, cx + w + 6):
                u = (x - cx) / w
                top = base - hh * max(0.0, 1 - u * u) * (0.7 + 0.6 * fbm(x / 9, sd, sd))
                if y >= top and abs(u) < 1.05 and 0 <= x < W:
                    v = 0.95 - (y - top) / (hh + 2) * 0.9 - (0.25 if y >= base - 1 else 0)
                    img.putpixel((x, y), cl[band(v, 3, x, y, 0.3)])
    # bosque lejano azulado
    for x in range(W):
        top = 70 + 8 * fbm(x / 9, 1, 3) + 4 * math.sin(x * 0.05)
        for y in range(int(top), 100):
            bput(img, x, y, hazeg, 0.8 - (y - top) * 0.04)
    for i, x in enumerate(range(-4, W + 8, 9)):
        h = 18 + (i * 7) % 9
        _pine(img, x + (i % 3), 96, h, 5, hazeg, 0.15, i)
    # pasto
    for y in range(92, H):
        for x in range(W):
            v = 0.5 + (fbm(x / 40, y / 12, 4) - 0.5) * 0.3 + (y - 92) * 0.004 - (0.25 if y < 97 else 0)
            bput(img, x, y, grass, v, 0.25)
    # claro de tierra donde se pelea: elipse en perspectiva, borde irregular, más oscuro en el borde
    for y in range(110, H):
        for x in range(W):
            dx, dy = (x - 156) / 128, (y - 146) / 30
            r2 = dx * dx + dy * dy
            edge = 1 + (fbm(x / 8, y / 4, 9) - 0.5) * 0.3
            if r2 < edge:
                v = 0.62 + (fbm(x / 14, y / 5, 5) - 0.5) * 0.28 - 0.3 * r2 - (y - 120) * 0.003
                bput(img, x, y, path, v, 0.2)
    # piedritas y matas de pasto alrededor
    rng = noise_rng(31)
    for _ in range(40):
        x, y = rng.randrange(W), rng.randrange(112, H)
        dx, dy = (x - 156) / 128, (y - 146) / 30
        if dx * dx + dy * dy < 0.8:
            put(img, x, y, P["path_dd"]); put(img, x - 1, y, P["path_l"])
    # árboles que enmarcan: pinos y robles a los costados
    for (x, h, rx, s) in ((18, 70, 14, 1), (46, 52, 11, 2), (300, 74, 15, 3), (272, 50, 10, 4)):
        _pine(img, x, 112, h, rx, pine, 0.0, s)
    crowns = []
    for (cx, cy, r, s, tx) in ((-2, 52, 26, 11, 4), (330, 46, 28, 12, 316)):
        cr = _oak_crown(cx, cy, r, s)
        for y in range(cy, 116):                         # tronco
            for x in range(tx - 4, tx + 4):
                put(img, x, y, P["wood_l"] if x < tx - 1 else P["wood"] if x < tx + 2 else P["wood_d"])
        for (x, y), v in cr.items():
            bput(img, x, y, leaf, v, 0.25)
        crowns.append(cr)
    static = img

    # bordes de las copas que se mueven con la brisa: unos pocos píxeles del borde
    edge_px = []
    for cr in crowns:
        for (x, y), v in cr.items():
            if (x, y - 1) not in cr or (x - 1, y) not in cr or (x + 1, y) not in cr:
                edge_px.append((x, y, v))
    frng = noise_rng(41)
    leaves = [dict(x0=frng.randrange(0, W), y0=frng.randrange(20, 90), ph=frng.random() * math.tau,
                   s=frng.choice((1, 2))) for _ in range(9)]
    tufts = [(frng.randrange(W), frng.randrange(100, 176)) for _ in range(70)]

    def anim(img, t):
        # brisa: algunos píxeles del borde de la copa se corren 1 px hacia afuera, con fase según x
        for (x, y, v) in edge_px:
            if wave(t, 1, x * 0.15 + y * 0.05) > 0.6:
                put(img, x + 1, y, leaf[band(v, len(leaf), x, y, 0.25)])
        # matas de pasto alrededor del claro, la punta se mece 1 px
        for (x, y) in tufts:
            ex, ey = (x - 156) / 128, (y - 146) / 30
            if ex * ex + ey * ey < 1.1:
                continue
            put(img, x + round(wave(t, 1, x * 0.1)), y - 2, grass[3])
            put(img, x, y - 1, grass[3]); put(img, x, y, grass[2])
        # hojas que caen meciéndose (bajan 80 px por loop)
        for lf in leaves:
            u = (t / LOOP + lf["ph"] / math.tau) % 1.0
            y = round(lf["y0"] + u * 80) % H
            x = round(lf["x0"] + 6 * math.sin(math.tau * u * 2 + lf["ph"]) + u * 20) % W
            c = leaf[3] if lf["s"] == 1 else hexc("c9a33f")
            put(img, x, y, c)
            if math.sin(math.tau * u * 2 + lf["ph"]) > 0:
                put(img, x + 1, y, leaf[2] if lf["s"] == 1 else hexc("a8824f"))

    return static, frames_of(static, anim)


# =====================================================================  2. Pantano Lodazal
def _dead_tree(img, x0, base, h, lean, ramp, seed, haze=0.0, moss=None):
    """Árbol seco y retorcido: tronco que se afina y ramas que se abren; con musgo colgando."""
    rng = noise_rng(seed)
    pts = []

    def limb(x, y, ang, length, width, depth):
        bend = rng.uniform(-0.012, 0.012)               # curva suave y pareja, no un zigzag
        for i in range(int(length)):
            u = i / length
            w = width * (1 - 0.55 * u)
            xx = x + math.cos(ang) * i
            yy = y - math.sin(ang) * i
            r = max(0.5, w)
            for dy in range(-int(r) - 1, int(r) + 2):
                for dx in range(-int(r) - 1, int(r) + 2):
                    if dx * dx + dy * dy <= r * r + 0.3:
                        v = 0.55 - 0.4 * (dx / (r + 0.5)) - 0.15 * (dy / (r + 0.5)) + haze
                        pts.append((round(xx + dx), round(yy + dy), v))
            ang += bend
        if depth > 0:
            ex, ey = x + math.cos(ang) * length, y - math.sin(ang) * length
            for s in (-1, 1):
                if rng.random() < 0.85:
                    limb(ex, ey, ang + s * rng.uniform(0.35, 0.8), length * rng.uniform(0.45, 0.6), max(0.5, width * 0.55), depth - 1)

    limb(x0, base, math.pi / 2 + lean, h * 0.5, h * 0.045 + 0.8, 3)
    seen = {}
    for (x, y, v) in pts:
        seen[(x, y)] = max(v, seen.get((x, y), -9))
    for (x, y), v in seen.items():
        bput(img, x, y, ramp, v, 0.25)
    if moss:
        for (x, y, v) in pts[::23]:
            if y < base - h * 0.4 and rng.random() < 0.5:
                for k in range(rng.randrange(2, 6)):
                    put(img, x, y + k, moss[1 if k < 2 else 0])
    return pts


def pantano():
    fog = [hexc(c) for c in ("4c5a4c", "5f6e5c", "76846c", "909c80", "a9b398")]
    bog = [P["bog_d"], P["bog"], P["bog_l"], P["bog_foam"]]
    mud = [hexc("3a2d22"), P["mud_d"], P["mud"], P["mud_l"]]
    sg = [P["sgrass_dd"], P["sgrass_d"], P["sgrass"], P["sgrass_l"]]
    bark = [hexc("2b2420"), hexc("40342a"), hexc("5a4a38"), hexc("74624a")]
    far = [hexc("5c6a58"), hexc("67755f"), hexc("72806a")]
    moss = [hexc("4a5a34"), hexc("66783f")]
    img = canvas(W, H)
    for y in range(H):
        for x in range(W):
            bput(img, x, y, fog, 0.25 + y / 110 + (fbm(x / 50, y / 16, 3) - 0.5) * 0.15)
    # árboles muertos lejanos en la niebla
    for i, x in enumerate(range(8, W, 26)):
        _dead_tree(img, x + (i * 7) % 11, 98, 40 + (i * 13) % 22, ((i * 5) % 7 - 3) * 0.04, far, 50 + i, haze=0.1)
    # franja de agua quieta al fondo y orilla
    for y in range(92, H):
        for x in range(W):
            v = 0.45 + (fbm(x / 26, y / 6, 6) - 0.5) * 0.4
            if y < 100:
                bput(img, x, y, sg, v - 0.1, 0.25)
            else:
                bput(img, x, y, bog, 0.35 + (y - 100) * 0.004 + (fbm(x / 40, y / 3, 8) - 0.5) * 0.2, 0.2)
    # isla de barro donde se pelea, con pasto ralo en el borde
    for y in range(108, H):
        for x in range(W):
            dx, dy = (x - 156) / 138, (y - 145) / 32
            r2 = dx * dx + dy * dy
            edge = 1 + (fbm(x / 7, y / 3, 12) - 0.5) * 0.4
            if r2 < edge:
                if r2 > edge - 0.18:
                    bput(img, x, y, sg, 0.5 + (fbm(x / 4, y / 2, 13) - 0.5) * 0.6, 0.25)
                else:
                    v = 0.6 - 0.35 * r2 + (fbm(x / 12, y / 4, 14) - 0.5) * 0.3
                    bput(img, x, y, mud, v, 0.2)
    # charcos en la isla
    for (cx, cy, rx, ry) in ((96, 152, 14, 3), (230, 160, 18, 3.5), (170, 136, 9, 2)):
        for y in range(int(cy - ry), int(cy + ry) + 1):
            for x in range(int(cx - rx), int(cx + rx) + 1):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1:
                    put(img, x, y, bog[0] if y > cy else bog[1])
    # juncos
    rng = noise_rng(60)
    reeds = []
    for _ in range(26):
        x = rng.choice((rng.randrange(0, 60), rng.randrange(262, W)))
        y = rng.randrange(100, 176)
        hh = rng.randrange(6, 14)
        reeds.append((x, y, hh))
    # árboles grandes a los costados
    _dead_tree(img, 20, 126, 120, -0.06, bark, 70, moss=moss)
    _dead_tree(img, 302, 128, 116, 0.08, bark, 71, moss=moss)
    static = img

    frng = noise_rng(61)
    bubbles = [(frng.randrange(110, 250), frng.randrange(102, 112), frng.randrange(LOOP)) for _ in range(5)]
    bubbles += [(96 + frng.randrange(-8, 8), 152, frng.randrange(LOOP)), (230 + frng.randrange(-8, 8), 160, frng.randrange(LOOP))]
    flies = [dict(cx=frng.randrange(20, 300), cy=frng.randrange(60, 120), ph=frng.random() * math.tau, on=frng.randrange(LOOP)) for _ in range(8)]

    def anim(img, t):
        # bancos de niebla que se corren: franjas claras con borde tramado
        for y in range(84, 124):
            for x in range(W):
                d = math.exp(-((y - 104) / 9) ** 2) * (0.5 + 0.5 * wave(t, 1, x * 0.035)) * (0.6 + 0.4 * fbm(x / 30, y / 8, 15))
                if d > 0.45 and bayer(x, y) < (d - 0.45) * 3:
                    put(img, x, y, fog[4] if d > 0.6 else fog[3])
        # juncos que se mecen
        for (x, y, hh) in reeds:
            for k in range(hh):
                sway = round(wave(t, 1, x * 0.2) * (k / hh) * 1.4)
                put(img, x + sway, y - k, P["reed_l"] if k > hh - 3 else P["reed"] if k > 2 else P["reed_d"])
        # brillo del agua que titila
        for x in range(0, W, 5):
            y = 101 + (x * 7) % 6
            if wave(t, 2, x * 0.7) > 0.7:
                put(img, x, y, bog[3]); put(img, x + 1, y, bog[2])
        # burbujas: suben, revientan y dejan un anillito
        for (x, y, on) in bubbles:
            a = (t - on) % LOOP
            if a < 3:
                put(img, x, y - 1, bog[3]) if a < 2 else (put(img, x - 1, y, bog[2]), put(img, x + 1, y, bog[2]))
        # luciérnagas verdosas
        for f in flies:
            if not blink(t, f["on"], 20):
                continue
            x = round(f["cx"] + 6 * wave(t, 1, f["ph"]))
            y = round(f["cy"] + 3 * wave(t, 2, f["ph"] * 2))
            put(img, x, y, hexc("d4f08a"))

    return static, frames_of(static, anim)


# =====================================================================  3. Minas de Hierroviejo
LANTERNS = ((58, 46), (160, 40), (262, 46))


def mina():
    rock = [hexc(c) for c in ("110d12", "1a151c", P_HEX["cave_dd"], P_HEX["cave_d"], "4e4046", "6a5448", "8c6c52", "b08a5e")]   # lo iluminado tira a la luz tibia del farol
    dirt = [hexc("231a16"), hexc("3a2c22"), P["dirt_d"], P["dirt"], P["dirt_l"], hexc("a88a64")]
    wood = [P["wood_dd"], P["wood_d"], P["wood"], P["wood_l"]]
    iron = [P["iron_dd"], P["iron_d"], P["iron"], P["iron_l"]]
    cry = [P["crystal_d"], P["crystal"], P["crystal_l"]]

    def lamp_light(x, y):
        return max(1.0 / (1.0 + (math.hypot(x - lx, (y - ly) * 1.2) / 40) ** 2) for (lx, ly) in LANTERNS)

    # valor fijo de cada píxel (relieve de la roca) y cuánto le llega de las lámparas
    base_v, lit = {}, {}
    for y in range(H):
        for x in range(W):
            L = lamp_light(x, y)
            if y < 112:
                # roca en bloques: grietas oscuras donde cambia la celda del ruido
                n = fbm(x / 14, y / 10, 21)
                crack = abs(fbm(x / 9, y / 7, 22) - 0.5) < 0.03
                base_v[(x, y)] = 0.08 + (n - 0.5) * 0.25 - (0.18 if crack else 0)
            else:
                base_v[(x, y)] = 0.12 + (fbm(x / 10, y / 4, 23) - 0.5) * 0.16 - (y - 112) * 0.002 + 0.55 * max(1 / (1 + ((x - lx) / 50) ** 2 + ((y - 124) / 22) ** 2) for (lx, _) in LANTERNS)
            lit[(x, y)] = L
    # vigas: postes y travesaño a cada lado de las lámparas
    beams = set()
    for (lx, ly) in LANTERNS:
        for px_ in (lx - 34, lx + 30):
            for y in range(30, 114):
                for x in range(px_, px_ + 5):
                    beams.add((x, y))
        for y in range(28, 34):
            for x in range(lx - 38, lx + 38):
                beams.add((x, y))
    # vías del carrito detrás de los luchadores
    rails_y = (118, 123)
    crystals = [(18, 70), (120, 86), (208, 74), (300, 92), (88, 20), (236, 16)]

    def render(t):
        img = canvas(W, H)
        flick = [0.9 + 0.1 * wave(t, 3, k * 2.1) + 0.05 * wave(t, 5, k) for k in range(3)]
        for (x, y), v in base_v.items():
            L = 0.0
            for k, (lx, ly) in enumerate(LANTERNS):
                L = max(L, flick[k] / (1.0 + (math.hypot(x - lx, (y - ly) * 1.2) / 40) ** 2))
            if (x, y) in beams:
                bx = (x - 2) % 5
                vv = 0.1 + 0.8 * L + (0.15 if bx < 2 else -0.12)
                img.putpixel((x, y), wood[band(vv, 4, x, y, 0.25)])
            elif y < 112:
                img.putpixel((x, y), rock[band(v + 1.05 * L, len(rock), x, y, 0.3)])
            else:
                img.putpixel((x, y), dirt[band(v + 0.3 * L, len(dirt), x, y, 0.25)])
        # durmientes y rieles
        for x in range(0, W, 8):
            for y in range(117, 125):
                for xx in range(x, x + 4):
                    put(img, xx, y, wood[1] if y < 124 else wood[0])
        for ry in rails_y:
            for x in range(W):
                put(img, x, ry, iron[3])
                put(img, x, ry + 1, iron[1])
        # cristales en la pared que destellan
        for k, (cx, cy) in enumerate(crystals):
            for (dx, dy, c) in ((0, 0, 1), (1, -1, 2), (1, 0, 1), (2, 1, 0), (-1, 1, 0), (0, 1, 0), (1, 1, 0)):
                put(img, cx + dx, cy + dy, cry[c])
            if blink(t, k * 6, 3):
                put(img, cx + 1, cy - 2, cry[2]); put(img, cx + 1, cy - 1, P["white"])
        # faroles: gancho, cuerpo y llama que tiembla
        for k, (lx, ly) in enumerate(LANTERNS):
            for y in range(34, ly - 3):
                put(img, lx, y, iron[0])
            for y in range(ly - 3, ly + 5):
                for x in range(lx - 3, lx + 4):
                    edge = x in (lx - 3, lx + 3) or y in (ly - 3, ly + 4)
                    put(img, x, y, iron[1] if edge else RAMP["lamp"][3 if flick[k] > 0.95 else 2])
            put(img, lx, ly, RAMP["lamp"][4]); put(img, lx, ly + 1, RAMP["lamp"][4])
            if flick[k] > 0.98:
                put(img, lx, ly - 1, RAMP["lamp"][4])
        # polvo que flota en la luz de los faroles
        for k in range(24):
            lx, ly = LANTERNS[k % 3]
            ang = k * 2.4
            x = round(lx + math.cos(ang) * (8 + k % 5 * 4) + 3 * wave(t, 1, k))
            y = round(ly + 6 + (k * 7) % 30 - ((t * 0.5 + k * 3) % 30))
            if lamp_light(x, y) > 0.3:
                put(img, x, y, RAMP["lamp"][3])
        # gota que cae del techo y salpica
        for (dx_, on) in ((110, 0), (214, 18)):
            a = (t - on) % LOOP
            if a < 14:
                y = 6 + round(0.55 * a * a)
                if y < 112:
                    put(img, dx_, y, P["ice_l"]); put(img, dx_, y - 1, P["ice_d"])
            elif a < 16:
                put(img, dx_ - 1, 111, P["ice_l"]); put(img, dx_ + 1, 111, P["ice_l"])
        return img

    fr = [render(t) for t in range(LOOP)]
    return fr[0], fr


# =====================================================================  4. Archivo del Astro
def archivo():
    wall = [P["void"], P["void_l"], P["astral_d"], P["astral"], P["astral_l"]]
    wood = [P["wood_dd"], P["wood_d"], P["wood"], P["wood_l"]]
    marble = [P["marble_dd"], P["marble_d"], P["marble"], P["marble_l"]]
    carpet = [P["astral_d"], P["astral"], P["astral_l"]]
    spines = [(P["red_d"], P["red"]), (P["blue_d"], P["blue"]), (P["green_d"], P["green"]),
              (P["purple_d"], P["purple"]), (P["brown_d"], P["brown"]), (P["gold_d"], P["gold"])]
    rng = noise_rng(80)
    img = canvas(W, H)
    # pared del fondo, oscura, con la luz fría de las ventanas
    WINS = ((64, 8), (160, 4), (256, 8))
    for y in range(0, 112):
        for x in range(W):
            L = max(1 / (1 + ((x - wx) / 30) ** 2 + ((y - 30) / 40) ** 2) for (wx, _) in WINS)
            bput(img, x, y, wall, 0.15 + 0.6 * L + (fbm(x / 30, y / 20, 81) - 0.5) * 0.1)
    # ventanales en arco con cielo estrellado
    stars = []
    for (wx, top) in WINS:
        for y in range(top, 52):
            for x in range(wx - 13, wx + 14):
                dx = x + 0.5 - wx
                arch = top + 13 - math.sqrt(max(0, 13 * 13 - dx * dx))
                if y < arch:
                    continue
                inner = abs(dx) < 11.5 and y > arch + 1.5 and y < 50
                if not inner:
                    put(img, x, y, marble[1] if dx < 0 else marble[0])
                elif abs(dx) < 0.6 or y == 30:
                    put(img, x, y, marble[0])                     # parteluz y travesaño
                else:
                    bput(img, x, y, [P["void"], P["void_l"], P["astral_d"]], (y - top) / 50)
                    if rng.random() < 0.06:
                        stars.append((x, y, rng.randrange(LOOP), rng.choice((12, 18, 36))))
    # estantes de libros a lo largo de la pared
    for sx in range(0, W, 40):
        x0, x1 = sx + 2, sx + 38
        for y in range(56, 114):
            for x in range(x0, x1):
                edge = x in (x0, x0 + 1, x1 - 2, x1 - 1) or y in (56, 57)
                if edge or (y - 58) % 14 in (12, 13):
                    put(img, x, y, wood[2] if x < x0 + 1 or y in (56,) or (y - 58) % 14 == 12 else wood[1])
                else:
                    put(img, x, y, wood[0])
        for row in range(4):
            yb = 58 + row * 14 + 12
            x = x0 + 2
            while x < x1 - 3:
                w = rng.choice((2, 2, 3))
                h = rng.randrange(8, 12)
                d, c = rng.choice(spines)
                if rng.random() < 0.08:                            # hueco
                    x += w
                    continue
                for xx in range(x, min(x + w, x1 - 2)):
                    for y in range(yb - h, yb):
                        shade = y < yb - 12 + 3                    # el estante de arriba les hace sombra
                        put(img, xx, y, d if shade or xx != x else c)
                    if h > 9:
                        put(img, xx, yb - h + 2, P["gold"] if xx == x else P["gold_d"])
                x += w
    # piso de mármol en damero, de noche: lo ilumina la luz fría de las ventanas
    floor = [P["void_l"], P["astral_d"], P["marble_dd"], P["marble_d"]]
    rows = (0, 4, 9, 15, 22, 30, 39, 49, 60, 72)
    for y in range(112, H):
        dy = y - 112
        sc = (dy + 14) / 14
        r = sum(1 for b in rows if dy >= b)
        for x in range(W):
            cx = math.floor((x - 160) / sc / 16)
            v = 0.3 - dy * 0.003 + (0.4 if (cx + r) % 2 else 0) - abs(x - 160) * 0.001
            bput(img, x, y, floor, v, 0)                       # baldosas planas, sin tramado
            half = 36 + dy * 1.25
            if abs(x - 160) < half and dy > 5:
                inner = abs(x - 160) < half - 3
                put(img, x, y, carpet[1] if inner else P["gold_d"])
                if inner and abs(x - 160) > half - 5:
                    put(img, x, y, carpet[0])
    # rodapié
    for x in range(W):
        put(img, x, 112, marble[0]); put(img, x, 113, marble[1])
    static = img
    candles = [(22, 54), (100, 54), (182, 54), (262, 54), (300, 54)]
    motes = [dict(x=rng.randrange(W), y0=rng.randrange(20, 170), ph=rng.random() * math.tau, k=rng.choice((1, 2))) for _ in range(22)]

    def anim(img, t):
        for (x, y, on, per) in stars:
            put(img, x, y, P["white"] if (t + on) % per < per // 2 else P["astral_l"])
        for k, (cx, cy) in enumerate(candles):
            put(img, cx, cy + 1, P["cream"]); put(img, cx, cy, P["cream"])
            fl = wave(t, 3, k * 1.7)
            put(img, cx + (1 if fl > 0.7 else 0), cy - 1, RAMP["lamp"][4])
            put(img, cx, cy - 2, RAMP["lamp"][3] if fl > -0.3 else None)
            put(img, cx - 1, cy + 2, RAMP["lamp"][0]); put(img, cx + 1, cy + 2, RAMP["lamp"][0])
        # motas astrales que suben despacio (1 vuelta de 60 px por loop)
        for m in motes:
            y = round(m["y0"] - (t / LOOP) * 60 * m["k"]) % 180
            x = round(m["x"] + 2 * wave(t, 1, m["ph"]))
            put(img, x, y, P["astral_l"] if m["k"] == 1 else P["crystal_l"])

    return static, frames_of(static, anim)


# =====================================================================  5. Barrios de la Niebla
def barrios():
    night = RAMP["night"]
    stone = [P["cstone_dd"], P["cstone_d"], P["cstone"], P["cstone_l"]]
    roof = [hexc("1c1826"), hexc("272233"), hexc("343044")]
    canal = [P["canal_d"], P["canal"], P["canal_l"], P["canal_foam"]]
    cob = [P["nground_dd"], P["nground_d"], P["nground"], P["cobble_d"]]   # empedrado de noche
    fogc = [hexc("6a7480"), hexc("8a939c")]
    MOON = (262, 28)
    rng = noise_rng(90)
    img = canvas(W, H)
    for y in range(H):
        for x in range(W):
            md = math.hypot(x - MOON[0], y - MOON[1])
            bput(img, x, y, night, 0.15 + y / 160 + 0.35 / (1 + (md / 22) ** 2))
    for _ in range(50):
        x, y = rng.randrange(W), rng.randrange(60)
        if math.hypot(x - MOON[0], y - MOON[1]) > 20:
            put(img, x, y, night[5])
    # luna con manchas
    for y in range(MOON[1] - 9, MOON[1] + 10):
        for x in range(MOON[0] - 9, MOON[0] + 10):
            d = math.hypot(x + 0.5 - MOON[0], y + 0.5 - MOON[1])
            if d <= 8.5:
                c = P["cream"] if d < 7.5 else hexc("d8c8a8")
                if fbm(x / 3, y / 3, 91) > 0.62:
                    c = hexc("d8c8a8")
                put(img, x, y, c)
    # casas en hilera (dos filas: la de atrás más perdida en la niebla)
    windows = []
    for (row_base, hmin, hmax, haze, wscale) in ((80, 26, 44, 0.25, 0.6), (94, 24, 38, 0.0, 1.0)):
        x = -6
        while x < W:
            w = rng.randrange(22, 34)
            h = rng.randrange(hmin, hmax)
            top = row_base - h
            for y in range(top, row_base):
                for xx in range(x, x + w):
                    v = 0.32 + haze - (0.12 if xx > x + w - 4 else 0) + (0.1 if xx < x + 2 else 0)
                    if haze:
                        put(img, xx, y, stone[1] if xx < x + w - 3 else stone[0])
                    else:
                        bput(img, xx, y, stone, v - (y - top) * 0.004, 0)
            peak = rng.randrange(8, 14)
            for k in range(peak):                                 # techo a dos aguas
                for xx in range(x - 1 + k, x + w + 1 - k):
                    put(img, xx, top - k, roof[2 if xx < x + w // 2 else 1] if not haze else roof[0])
            if rng.random() < 0.6:
                for y in range(top - peak - 4, top - peak + 6):    # chimenea
                    for xx in range(x + w - 8, x + w - 5):
                        put(img, xx, y, roof[0])
            for wy in range(top + 5, row_base - 6, 10):
                for wx in range(x + 4, x + w - 5, 8):
                    lit = rng.random() < 0.4
                    windows.append((wx, wy, lit, haze > 0, rng.randrange(LOOP)))
            x += w + rng.randrange(0, 3)
    # muelle de piedra y canal
    for y in range(94, 116):
        for x in range(W):
            if y < 97:
                put(img, x, y, stone[3] if y == 94 else stone[2])
            else:
                bput(img, x, y, canal, 0.3 + (y - 97) * 0.015 + (fbm(x / 20, y / 2, 92) - 0.5) * 0.2, 0.25)
    # calle empedrada donde se pelea
    for y in range(116, H):
        dy = y - 116
        rowh = 3 + dy // 14
        r = 0
        acc = 0
        while acc + rowh <= dy:
            acc += rowh; r += 1
        for x in range(W):
            sc = (dy + 20) / 20
            cw = 9 * sc
            off = (r % 2) * cw / 2
            cx = (x - 160 + off) / cw
            gap = (cx - math.floor(cx)) < 1 / cw or dy == acc
            v = 0.3 + (fbm(math.floor(cx) * 3.1, r * 1.7, 93) - 0.5) * 0.35 - dy * 0.003
            put(img, x, y, cob[0] if gap else cob[band(v, 4, x, y, 0) if band(v, 4, x, y, 0) > 0 else 1])
    for x in range(W):                                           # cordón del muelle
        put(img, x, 116, stone[3]); put(img, x, 117, stone[1])
    LAMPS = ((40, 118), (282, 118))
    static = img

    def anim(img, t):
        for (wx, wy, lit, far, on) in windows:
            on_now = lit != blink(t, on, 2 if lit else 0)       # alguna se apaga un ratito
            c = (RAMP["lamp"][2] if far else RAMP["lamp"][3]) if on_now else roof[0]
            for (dx, dy) in ((0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2)):
                put(img, wx + dx, wy + dy, c)
            # reflejo de las ventanas encendidas de la fila de adelante en el canal
            if on_now and not far and wy > 70:
                ry = 100 + (wy % 7)
                wob = round(wave(t, 2, wx * 0.3))
                put(img, wx + wob, ry, RAMP["lamp"][2]); put(img, wx + wob + 1, ry, RAMP["lamp"][2])
        # reflejo de la luna, partido en tiras que se mecen
        for k, y in enumerate(range(99, 114)):
            wob = round(1.5 * wave(t, 2, k * 0.9))
            half = 6 - k // 3
            for x in range(MOON[0] - half + wob, MOON[0] + half + wob):
                if (x + k) % 3:
                    put(img, x, y, canal[3] if k < 4 else canal[2])
        # faroles de la calle
        for k, (lx, base) in enumerate(LAMPS):
            fl = 0.85 + 0.15 * wave(t, 4, k * 2)
            for y in range(base - 36, base + 2):
                put(img, lx, y, P["iron_dd"]); put(img, lx + 1, y, P["black"])
            for y in range(base - 42, base - 35):
                for x in range(lx - 3, lx + 5):
                    edge = x in (lx - 3, lx + 4) or y in (base - 42, base - 36)
                    put(img, x, y, P["iron_dd"] if edge else RAMP["lamp"][3 if fl > 0.9 else 2])
            put(img, lx, base - 39, RAMP["lamp"][4]); put(img, lx + 1, base - 39, RAMP["lamp"][4])
            for y in range(base, base + 26):                     # charco de luz tibia en las piedras
                for x in range(lx - 34, lx + 36):
                    d = ((x - lx) / 32) ** 2 + ((y - base - 8) / 13) ** 2
                    k_ = fl * 0.9 - d
                    if k_ > 0 and bayer(x, y) < k_ * 1.5:
                        c = img.getpixel((x, y))
                        if c in cob[1:]:
                            put(img, x, y, cob[3] if k_ > 0.3 else cob[min(3, cob.index(c) + 1)])
        # niebla baja que se corre sobre el canal y la calle
        for y in range(92, 124):
            for x in range(W):
                d = math.exp(-((y - 112) / 7) ** 2) * (0.5 + 0.5 * wave(t, 1, x * 0.03)) * (0.5 + 0.5 * fbm(x / 26, y / 6, 94))
                if d > 0.5 and bayer(x, y) < (d - 0.5) * 2.5:
                    put(img, x, y, fogc[1] if d > 0.68 else fogc[0])

    return static, frames_of(static, anim)


# =====================================================================  6. Ciudadela Altalinaje
def _flame(img, cx, base, h, w, t, seed):
    """Llama chica: perfil ancho abajo y fino arriba, cortado con ruido que sube (da una vuelta por loop)."""
    ramp = RAMP["blast"]
    for y in range(base - h - 2, base + 1):
        u = (base - y) / h
        if not 0 <= u < 1:
            continue
        half = w * (1 - u) ** 0.8 * (1 + 0.15 * math.sin(u * 6))
        sway = 1.2 * u * u * wave(t, 2, seed)
        for x in range(math.floor(cx - half - 2), math.ceil(cx + half + 2)):
            dx = (x + 0.5 - cx - sway) / max(0.6, half)
            n = tnoise(x / 2.5 + seed * 10, y / 3 + t * 12 / LOOP, 12, seed)
            v = (1 - abs(dx)) * (1.1 - u) + (n - 0.5) * 0.7 * (0.3 + u)
            if v > 0.25:
                put(img, x, y, ramp[min(4, int((v - 0.25) / 0.16))])


def ciudadela():
    stone = [hexc("1e1a22"), P["cstone_dd"], P["cstone_d"], P["cstone"], P["cstone_l"], hexc("8a7c84")]
    tile = [P["cstone_dd"], P["cstone_d"], P["cstone"], P["cstone_l"]]
    red = [P["rcarpet_d"], P["rcarpet"], P["rcarpet_l"]]
    gold = [P["gold_d"], P["gold"], P["gold_l"]]
    night = RAMP["night"]
    BRAZ = ((108, 110), (212, 110))
    WINS = (34, 106, 214, 286)
    COLS_ = (70, 250)
    rng = noise_rng(100)

    def wall_light(x, y, k=1.0):
        return max(k / (1 + ((x - bx) / 40) ** 2 + ((y - by + 10) / 30) ** 2) for (bx, by) in BRAZ)

    def render(t):
        img = canvas(W, H)
        flash = 1.0 if t in (20, 22) else 0.45 if t == 21 else 0.0      # relámpago afuera
        fl = 0.9 + 0.1 * wave(t, 4)
        for y in range(0, 114):
            for x in range(W):
                row = y // 8
                bx = (x + (row % 2) * 8) % 16
                L = wall_light(x, y, fl) + 0.25 * flash * max(1 / (1 + ((x - wx) / 18) ** 2) for wx in WINS)
                v = 0.04 + 0.75 * L + (fbm(x / 30, y / 20, 101) - 0.5) * 0.08 + 0.1 * (y / 114)
                i = band(v, len(stone), x, y, 0.3)
                if y % 8 == 7 or bx == 15:
                    i = max(0, i - 1)
                img.putpixel((x, y), stone[i])
        # ventanales ojivales con la tormenta afuera
        for wx in WINS:
            for y in range(14, 76):
                for x in range(wx - 9, wx + 10):
                    dx = abs(x + 0.5 - wx)
                    ogive = 14 + (dx / 9) ** 0.5 * 12        # punta arriba
                    if y < 26 - (9 - dx) * 1.2 and y < ogive - 12 + dx * 1.2:
                        continue
                    frame = dx > 7.5 or y > 74 or y < 27 - (8 - dx) * 1.3
                    if frame:
                        put(img, x, y, stone[4] if x < wx else stone[2])
                    elif dx < 0.6 or y in (44, 58):
                        put(img, x, y, stone[1])
                    else:
                        v = (y - 14) / 90 + (fbm(x / 6, y / 5, 102) - 0.5) * 0.3 + flash * 0.9
                        ext = night + RAMP["bolt"][:3]
                        put(img, x, y, ext[band(v * 6 / 9, len(ext), x, y, 0.3)])
            if flash >= 1.0:                                      # el rayo cruza la ventana
                x = wx - 3
                for y in range(28, 74):
                    x += rng.choice((-1, 0, 1)) if y % 3 == 0 else 0
                    if abs(x - wx) < 7:
                        put(img, x, y, RAMP["bolt"][3])
        # columnas
        for cx in COLS_:
            for y in range(8, 114):
                for x in range(cx - 8, cx + 8):
                    nx = (x + 0.5 - cx) / 8
                    side = 1 if cx < 160 else -1
                    v = 0.2 + 0.55 * max(0, nx * side + 0.3) * (0.5 + wall_light(x, y, fl))
                    i = band(v, len(stone), x, y, 0.3)
                    if (x - cx + 8) % 4 == 3:
                        i = max(0, i - 1)
                    put(img, x, y, stone[i])
            # estandarte rojo con el cáliz dorado, la punta se mece
            for y in range(20, 62):
                sway = round(wave(t, 1, cx) * max(0, (y - 40) / 22))
                for x in range(cx - 7, cx + 8):
                    xx = x + sway
                    tip = y > 54 and abs(x - cx) > (62 - y)
                    if tip:
                        continue
                    edge = abs(x - cx) == 7
                    put(img, xx, y, gold[0] if edge else red[2] if x < cx - 4 else red[1] if x < cx + 3 else red[0])
            for (dx, dy) in ((-3, 30), (-2, 30), (-1, 30), (0, 30), (1, 30), (2, 30), (3, 30), (-2, 31), (-1, 31), (0, 31), (1, 31), (2, 31),
                             (-1, 32), (0, 32), (1, 32), (0, 33), (0, 34), (-2, 35), (-1, 35), (0, 35), (1, 35), (2, 35)):
                sway = round(wave(t, 1, cx) * max(0, (dy - 20) / 22))
                put(img, cx + dx + sway, dy, gold[1] if dx <= 0 else gold[0])
            for x in range(cx - 9, cx + 10):
                put(img, x, 19, gold[1] if x < cx else gold[0])
        # tarima y trono al fondo
        for y in range(98, 114):
            w = 46 + (y - 98)
            for x in range(160 - w, 160 + w):
                v = 0.55 if y in (98, 104, 110) else 0.35 - (y - 98) * 0.01 + 0.4 * wall_light(x, y, fl)
                put(img, x, y, stone[band(v, len(stone), x, y, 0)])
        for y in range(56, 98):
            for x in range(146, 175):
                back = y < 84 and 150 <= x < 171
                arm = 84 <= y < 90 and (x < 150 or x >= 171)
                seat = y >= 84
                if not (back or arm or seat) or (y < 62 and abs(x - 160) > (y - 56) + 4):
                    continue
                cushion = back and 152 <= x < 169 and 64 <= y < 82 or (88 <= y < 92 and 150 <= x < 171)
                if cushion:
                    put(img, x, y, red[1] if x < 160 else red[0])
                else:
                    put(img, x, y, gold[1] if x < 156 else gold[0] if x > 164 else gold[1])
        for (x, y) in ((160, 54), (160, 55), (159, 55), (161, 55)):
            put(img, x, y, gold[2])
        # piso de baldosas con la alfombra roja hasta el trono
        for y in range(114, H):
            dy = y - 114
            sc = (dy + 12) / 12
            for x in range(W):
                cxs = math.floor((x - 160) / sc / 18)
                v = 0.35 - dy * 0.003 + 0.4 * wall_light(x, y - 20, fl) + (0.1 if (cxs + dy // 9) % 2 else 0)
                i = band(v, len(tile), x, y, 0.2)
                if math.floor((x - 160) / sc / 18) != math.floor((x + 1 - 160) / sc / 18) or dy in (0, 5, 11, 18, 27, 38, 51):
                    i = max(0, i - 1)
                img.putpixel((x, y), tile[i])
                half = 22 + dy * 0.9
                if abs(x - 160) < half:
                    put(img, x, y, gold[0] if abs(x - 160) > half - 2 else red[1] if abs(x - 160) < half - 4 else red[0])
        # braseros con fuego
        for k, (bx, by) in enumerate(BRAZ):
            for y in range(by - 2, by + 18):
                w = 6 if y < by + 3 else 2 if y < by + 15 else 5
                for x in range(bx - w, bx + w + 1):
                    put(img, x, y, P["iron_d"] if x < bx else P["iron_dd"])
            for x in range(bx - 6, bx + 7):
                put(img, x, by - 2, P["iron"] if x < bx else P["iron_d"])
            _flame(img, bx, by - 3, 16, 5, t, k + 1)
            for j in range(4):                                     # brasas que suben
                a = ((t + j * 9 + k * 5) % LOOP) / LOOP
                put(img, round(bx + 4 * math.sin(a * 9 + j)), round(by - 20 - a * 40), RAMP["blast"][2 if a < 0.5 else 0])
        return img

    fr = [render(t) for t in range(LOOP)]
    return fr[0], fr


SCENES = {"bg_forest": bosque, "bg_swamp": pantano, "bg_mine": mina, "bg_archivo": archivo, "bg_barrios": barrios, "bg_ciudadela": ciudadela}


def build(only=None):
    for name, fn in SCENES.items():
        if only and name not in only:
            continue
        still, fr = fn()
        save(fr[0], f"battle/{name}.png")
        save(sheet(fr, COLS), f"battle/{name}_anim.png")


if __name__ == "__main__":
    import sys
    build(sys.argv[1:] or None)
    print("fondos de combate ok")
