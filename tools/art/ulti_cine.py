"""Cinemáticas de las ultis (estilo cut-in): la franja con los ojos del protagonista y los
efectos grandes de cada estilo.

Deja en assets/art/ulti/:
  cutin_eyes_<elemento>.png  320x56   primer plano de los ojos (el iris toma el color de la ulti)
  cutin_lines.png            128x56   rayas de velocidad para el fondo de la franja (se repite en x)
  ember.png                  4x4      chispa para las partículas (se tiñe en Godot)
  ring.png                   64x64    onda expansiva (se escala en Godot)
  circle_<elemento>.png      64x64    círculo mágico (Godot lo aplasta para que quede en el piso)
  meteor.png                 4 x 48x48   Supernova: la estrella que cae (la cola apunta arriba a la izquierda)
  explosion.png              6 x 64x64   Supernova: la explosión y el humo
Todo en franjas de color planas con tramado en los bordes, como el resto del arte."""
import math
from lib import *

# rampas de cada elemento: de oscuro a casi blanco
RAMPS = {
    "fuego": [P["red_d"], P["red"], P["roof_o"], P["gold"], P["gold_l"], P["white"]],
    "hielo": [P["blue_d"], P["ice_d"], P["ice"], P["ice_l"], P["ice_foam"], P["white"]],
    "rayo": [P["roof_o_d"], P["gold_d"], P["gold"], P["gold_l"], hexc("fffbe0"), P["white"]],
    "sombra": [P["void"], P["purple_d"], P["purple"], P["purple_l"], hexc("eadcff"), P["white"]],
    "luz": [P["gold_d"], P["gold"], P["gold_l"], hexc("fff8d8"), P["white"], P["white"]],
    "neutro": [P["green_d"], P["green"], P["green_l"], hexc("e0ffd0"), P["white"], P["white"]],
    "acero": [P["iron_dd"], P["iron_d"], P["iron"], P["iron_l"], P["white"], P["white"]],
    "sangre": [P["rift"], P["red_d"], P["red"], P["red_l"], hexc("ffd8c8"), P["white"]],
    "arcano": [P["roof_p_d"], P["purple"], hexc("d27ad8"), hexc("f0b4f0"), hexc("ffe6ff"), P["white"]],
}


def _a(c, alpha):
    return (c[0], c[1], c[2], alpha)


def _put(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)


# ---------------------------------------------------------------- ojos
EW, EH = 320, 56


def _eye(img, cx, cy, mirror, iris):
    """Un ojo almendrado, mirada fija hacia adelante. mirror=True para el ojo derecho."""
    hw, top, bot = 30, 9, 7
    sk = [P["skin_d"], P["skin"]]
    lid_top, lid_bot = {}, {}
    for dx in range(-hw, hw + 1):
        u = dx / hw
        s = u if mirror else -u                     # s = 1 en el rabillo de afuera
        # párpado de arriba más alto hacia adentro, cae hacia el rabillo (mirada afilada)
        lid_top[dx] = cy - top * math.sqrt(max(0.0, 1 - u * u)) * (1.0 - 0.25 * s) + 2 * max(0.0, s) ** 2
        lid_bot[dx] = cy + bot * math.sqrt(max(0.0, 1 - u * u)) * (1.0 - 0.15 * s)
    ix = cx + (-4 if mirror else 4)                  # los dos miran un poco al centro (al enemigo)
    iy = cy - 1
    for dx in range(-hw, hw + 1):
        x = cx + dx
        t0, t1 = int(round(lid_top[dx])), int(round(lid_bot[dx]))
        for y in range(t0, t1 + 1):
            d = math.hypot(x - ix, (y - iy) * 1.05)
            if d <= 11.5:                            # iris
                if d <= 4.5:
                    c = P["outline"]
                else:
                    v = 0.75 - 0.55 * (y - (iy - 11)) / 23 + 0.15 * (1 - d / 11.5)
                    if y < t0 + 4:                   # sombra del párpado sobre el iris
                        v -= 0.35
                    c = iris[band(v, len(iris), x, y, 0.3)]
                    if d > 10.5:
                        c = iris[0]
            else:                                    # blanco del ojo, sombreado arriba
                c = P["white"] if y > t0 + 3 else hexc("cfc6c8")
            img.putpixel((x, y), c)
        # pestañas: arriba gruesas, abajo finas
        for k in range(3 if abs(dx) < hw - 2 else 2):
            _put(img, x, t0 - k, P["outline"])
        _put(img, x, t1 + 1, P["skin_d"] if abs(dx) < hw - 6 else P["outline"])
    # rabillo de afuera: pestaña que se estira
    ox = cx + (hw if mirror else -hw)
    edge = int(round(lid_top[hw if mirror else -hw]))
    for k in range(5):
        for j in range(2 if k < 3 else 1):
            _put(img, ox + (k if mirror else -k), edge - k // 2 - j, P["outline"])
    # brillos
    for (x, y) in ((ix - 5, iy - 5), (ix - 4, iy - 5), (ix - 5, iy - 4), (ix - 4, iy - 4), (ix - 3, iy - 5)):
        _put(img, x, y, P["white"])
    _put(img, ix + 5, iy + 4, iris[-1])
    _put(img, ix + 4, iy + 5, iris[-1])
    # pliegue del párpado
    for dx in range(-hw + 6, hw - 4):
        y = int(round(lid_top[dx])) - 5
        if (dx + 40) % 3:
            _put(img, cx + dx, y, P["skin_d"])


def _brow(img, cx, mirror):
    """Ceja gruesa que baja hacia el centro: cara de determinación."""
    for dx in range(-30, 28):
        s = dx if mirror else -dx                    # s > 0 hacia afuera
        y0 = 15 + int(round(-s * 0.13))              # adentro más baja
        th = 5 if abs(dx) < 20 else 4 if abs(dx) < 26 else 3
        for k in range(th):
            c = P["outline"] if k == 0 and abs(dx) < 24 else P["brown_d"] if k < th - 1 else P["brown"]
            _put(img, cx + dx, y0 + k, c)


def cutin_eyes(element):
    iris = RAMPS[element][:5]
    img = canvas(EW, EH, P["skin"])
    # piel con sombra hacia los bordes y abajo de los ojos
    for y in range(EH):
        for x in range(EW):
            v = 0.85 - 0.5 * abs(x - EW / 2) / (EW / 2) ** 1.0 * 0.9 - 0.2 * max(0, y - 44) / 12
            img.putpixel((x, y), [P["skin_d"], P["skin"]][band(v, 2, x, y, 0.5)] if v < 0.62 else P["skin"])
    # nariz: el puente
    for y in range(34, EH):
        _put(img, EW // 2 + 6, y, P["skin_d"])
        if y > 44:
            _put(img, EW // 2 + 7, y, P["skin_d"])
    _brow(img, 96, False)
    _brow(img, 224, True)
    _eye(img, 96, 32, False, iris)
    _eye(img, 224, 32, True, iris)
    # flequillo: mechones en punta que tapan la frente
    hair = [P["brown_d"], P["brown"], P["brown_l"]]
    for x in range(EW):
        tip = 6 + int(6 * abs(math.sin(x * 0.11))) + int(3 * abs(math.sin(x * 0.37 + 1)))
        if 70 < x < 125 or 195 < x < 250:
            tip = min(tip, 9)                         # que no tape las cejas
        for y in range(0, tip):
            v = 0.7 - 0.6 * y / max(1, tip) + 0.2 * math.sin(x * 0.5)
            img.putpixel((x, y), hair[band(v, 3, x, y, 0.3)])
        _put(img, x, tip, P["outline"])
    return img


def cutin_lines():
    """Rayas horizontales de velocidad, blancas con distinta opacidad."""
    img = canvas(128, EH)
    import random
    rnd = random.Random(7)
    for _ in range(26):
        y = rnd.randrange(EH)
        x0 = rnd.randrange(128)
        ln = rnd.randrange(14, 70)
        al = rnd.choice((60, 90, 130))
        for k in range(ln):
            fade = 1 - k / ln
            _put(img, (x0 + k) % 128, y, (255, 255, 255, int(al * fade)))
    return img


def ember():
    img = canvas(4, 4)
    for (x, y, a) in ((1, 1, 255), (2, 1, 255), (1, 2, 255), (2, 2, 255), (0, 1, 120), (3, 2, 120), (1, 0, 120), (2, 3, 120)):
        img.putpixel((x, y), (255, 255, 255, a))
    return img


def ring():
    img = canvas(64, 64)
    for y in range(64):
        for x in range(64):
            d = math.hypot(x + 0.5 - 32, y + 0.5 - 32)
            if 26 <= d <= 31:
                a = [90, 170, 255, 255, 170, 90][min(5, int(d - 26))]
                img.putpixel((x, y), (255, 255, 255, a))
    return img


def magic_circle(element):
    ramp = RAMPS[element]
    img = canvas(64, 64)
    for y in range(64):
        for x in range(64):
            dx, dy = x + 0.5 - 32, y + 0.5 - 32
            d = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            if 29 <= d <= 31 or 22 <= d <= 23:
                img.putpixel((x, y), _a(ramp[3], 230))
            elif 24 < d < 29 and int((ang + math.pi) / (2 * math.pi) * 24) % 2 == 0 and 25.5 < d < 27.5:
                img.putpixel((x, y), _a(ramp[4], 200))     # runitas
    # estrella de seis puntas
    pts = [(32 + 22 * math.cos(a), 32 + 22 * math.sin(a)) for a in [i * math.pi / 3 - math.pi / 2 for i in range(6)]]
    for tri in ((0, 2, 4), (1, 3, 5)):
        for i in range(3):
            (x0, y0), (x1, y1) = pts[tri[i]], pts[tri[(i + 1) % 3]]
            n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
            for k in range(n + 1):
                _put(img, int(round(x0 + (x1 - x0) * k / n)), int(round(y0 + (y1 - y0) * k / n)), _a(ramp[2], 220))
    return img


# ---------------------------------------------------------------- Supernova
def meteor(element="fuego"):
    """Estrella que cae: núcleo blanco, capas de color, cola que flamea."""
    ramp = RAMPS[element]
    frames = []
    cx, cy = 32, 32
    for f in range(4):
        img = canvas(48, 48)
        for y in range(48):
            for x in range(48):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                d = math.hypot(dx, dy)
                # a lo largo de la cola (hacia arriba a la izquierda)
                along = -(dx + dy) / math.sqrt(2)          # > 0 hacia la cola
                across = (dx - dy) / math.sqrt(2)
                n = fbm(x * 0.22 + f * 1.7, y * 0.22 - f * 2.3, 11)
                if along > 0:
                    width = 9.5 * (1 - along / 34) + 2.5 * (n - 0.5)
                    inside = abs(across) < width and along < 34
                    v = 1 - abs(across) / max(0.1, width) * 0.7 - along / 34 * 0.8 + (n - 0.5) * 0.5
                else:
                    inside = d < 10 + 1.5 * (n - 0.5)
                    v = 1 - d / 11 * 0.75 + (n - 0.5) * 0.3
                if not inside:
                    continue
                i = band(v, len(ramp), x, y, 0.3)
                a = 255 if i >= 1 else 200
                img.putpixel((x, y), _a(ramp[i], a))
        # núcleo
        for y in range(48):
            for x in range(48):
                if math.hypot(x + 0.5 - cx - 1, y + 0.5 - cy - 1) < 5:
                    img.putpixel((x, y), P["white"])
        # chispas sueltas de la cola
        for k in range(6):
            sx = int(cx - 10 - ((k * 7 + f * 5) % 26))
            sy = int(cy - 10 - ((k * 11 + f * 3) % 24))
            _put(img, sx, sy, _a(ramp[3 + k % 2], 255))
        frames.append(img)
    return sheet(frames, 4)


def explosion(element="fuego"):
    """Bola de fuego que se abre, se vuelve un anillo y termina en humo (o escarcha)."""
    ramp = RAMPS[element]
    smoke = [P["cave_dd"], P["cave_d"], P["cave"], P["cave_l"]]
    if element == "hielo":
        smoke = [P["ice_d"], P["ice"], P["ice_l"], P["ice_foam"]]
    frames = []
    for f in range(6):
        img = canvas(64, 64)
        r_out = [12, 20, 26, 29, 30, 31][f]
        hole = [0, 0, 6, 14, 20, 25][f]
        for y in range(64):
            for x in range(64):
                dx, dy = x + 0.5 - 32, y + 0.5 - 32
                d = math.hypot(dx, dy)
                n = fbm(x * 0.15 + f * 0.9, y * 0.15 + f * 0.6, 5)
                rr = r_out * (0.85 + 0.3 * n)
                if d > rr or d < hole * (0.8 + 0.4 * n):
                    continue
                heat = 1 - d / max(1, rr) * 0.6 - f * 0.17 + (n - 0.5) * 0.4
                if f >= 4 and heat < 0.35:
                    c = smoke[band(0.3 + n * 0.6, 4, x, y, 0.3)]
                    a = 200 if f == 4 else 130
                    if f == 5 and (x + y) % 2:
                        continue
                    img.putpixel((x, y), _a(c, a))
                else:
                    img.putpixel((x, y), ramp[band(heat, len(ramp), x, y, 0.3)])
        frames.append(img)
    return sheet(frames, 6)


# ---------------------------------------------------------------- Muralla del Yunque (escudero)
def tower_shield():
    """Escudo torre de hierro con el yunque dorado en el centro. 40x56."""
    W, H = 40, 56
    img = canvas(W, H)
    st = [P["iron_dd"], P["iron_d"], P["iron"], P["iron_l"]]
    for y in range(H):
        for x in range(W):
            # punta abajo: el ancho se achica en el último cuarto
            half = 18 if y < 40 else 18 - (y - 40) * 1.1
            if abs(x + 0.5 - W / 2) > half or y < 2:
                continue
            v = 0.8 - 0.55 * (x / W) - 0.2 * (y / H)
            img.putpixel((x, y), st[band(v, 4, x, y, 0.3)])
    # borde dorado
    for y in range(H):
        row = [x for x in range(W) if img.getpixel((x, y))[3]]
        if row:
            for x in (row[0], row[0] + 1, row[-1], row[-1] - 1):
                img.putpixel((x, y), P["gold"] if x < W / 2 else P["gold_d"])
    for x in range(W):
        for y in (2, 3):
            if img.getpixel((x, y))[3]:
                img.putpixel((x, y), P["gold_l"] if y == 2 else P["gold"])
    # yunque
    anvil = ["..########..",
             ".##########.",
             "############",
             "...######...",
             "....####....",
             "...######...",
             "..########.."]
    ox, oy = 14, 20
    for j, row in enumerate(anvil):
        for i, ch in enumerate(row):
            if ch == "#":
                img.putpixel((ox + i, oy + j), P["gold_l"] if j < 2 else P["gold"] if j < 4 else P["gold_d"])
    # remaches
    for (x, y) in ((6, 8), (33, 8), (6, 34), (33, 34), (19, 46)):
        img.putpixel((x, y), P["white"])
    return outline(img)


def dust():
    """Polvareda que se levanta al clavar algo pesado. 4 cuadros de 64x24."""
    ramp = [P["path_dd"], P["path_d"], P["path"], P["path_l"]]
    frames = []
    for f in range(4):
        img = canvas(64, 24)
        spread = [10, 20, 27, 31][f]
        h = [6, 10, 12, 11][f]
        for y in range(24):
            for x in range(64):
                dx = (x + 0.5 - 32) / spread
                dy = (24 - y) / h
                n = fbm(x * 0.2 + f, y * 0.25, 3)
                d = dx * dx + dy * dy * (0.6 + abs(dx))
                if d < 1.0 + (n - 0.5) * 0.6:
                    if f == 3 and (x + y) % 2:
                        continue
                    img.putpixel((x, y), _a(ramp[band(0.9 - d * 0.6 + (n - 0.5) * 0.3, 4, x, y, 0.3)], 230 if f < 3 else 150))
        frames.append(img)
    return sheet(frames, 4)


# ---------------------------------------------------------------- Lluvia de Astros (aprendiz)
def starburst(element="luz"):
    """Destello de estrella de cuatro puntas que se abre y se apaga. 5 cuadros de 48x48."""
    ramp = RAMPS[element]
    frames = []
    for f in range(5):
        img = canvas(48, 48)
        L = [8, 18, 23, 20, 12][f]
        core = [3, 6, 7, 5, 2][f]
        for y in range(48):
            for x in range(48):
                dx, dy = abs(x + 0.5 - 24), abs(y + 0.5 - 24)
                # rombo alargado en cruz + diagonal más corta
                arm = min(dx * (L / max(1, core)) + dy, dy * (L / max(1, core)) + dx) / L
                diag = (abs(dx - dy) * 3 + (dx + dy) * 0.9) / (L * 0.8)
                v = 1 - min(arm, diag)
                if v <= 0:
                    continue
                i = band(v * 1.3, len(ramp), x, y, 0.3)
                if f == 4 and (x + y) % 2:
                    continue
                img.putpixel((x, y), _a(ramp[i], 255 if i > 0 else 170))
        frames.append(img)
    return sheet(frames, 5)


# ---------------------------------------------------------------- Mil Cortes (ratero)
def slash_line():
    """Tajo largo y finito (el del anime): aparece, se ensancha y se deshace. 4 cuadros de 128x16."""
    frames = []
    for f in range(4):
        img = canvas(128, 16)
        reach = [0.55, 1.0, 1.0, 1.0][f]
        th = [1.2, 3.0, 2.0, 1.0][f]
        for x in range(128):
            u = x / 127
            if u > reach:
                continue
            w = th * math.sin(math.pi * u) + 0.3
            for y in range(16):
                d = abs(y + 0.5 - 8 - 2.5 * math.sin(math.pi * u))
                if d <= w:
                    c = P["white"] if d < w * 0.5 else hexc("bff2e0")
                    if f == 3 and (x // 2 + y) % 2:
                        continue
                    img.putpixel((x, y), _a(c, 255 if f < 3 else 160))
        frames.append(img)
    return sheet(frames, 4)


# ---------------------------------------------------------------- segundo nivel
def crack():
    """Grieta en el piso que se abre desde el centro. 3 cuadros de 96x20."""
    frames = []
    import random
    for f in range(3):
        img = canvas(96, 20)
        reach = [16, 34, 46][f]
        for side in (-1, 1):
            rnd = random.Random(3 + side)
            x, y = 48.0, 10.0
            while abs(x - 48) < reach:
                x += side * 1.0
                y = max(2, min(17, y + rnd.choice((-1, 0, 0, 1))))
                w = 2 if abs(x - 48) < reach * 0.5 else 1
                for k in range(w):
                    _put(img, int(x), int(y) + k, P["chasm"])
                _put(img, int(x), int(y) - 1, P["path_dd"])
                if rnd.random() < 0.12:                       # ramitas
                    for j in range(1, 4):
                        _put(img, int(x) + side * j, int(y) + (j if rnd.random() < 0.5 else -j), P["chasm"])
        frames.append(img)
    return sheet(frames, 3)


def light_pillar(element="luz"):
    """Columna de luz vertical: centro blanco, franjas de color y bordes transparentes. 32x128."""
    ramp = RAMPS[element]
    img = canvas(32, 128)
    for y in range(128):
        for x in range(32):
            d = abs(x + 0.5 - 16) / 16
            v = 1 - d * 1.15 + 0.08 * math.sin(y * 0.4)
            if v <= 0:
                continue
            i = band(v, len(ramp), x, y, 0.35)
            a = int(255 * min(1.0, v * 1.6)) if i < 3 else 255
            img.putpixel((x, y), _a(ramp[i], a))
    return img


def coin():
    """Moneda de oro girando. 4 cuadros de 8x8."""
    frames = []
    for f in range(4):
        img = canvas(8, 8)
        w = [3.5, 2.4, 0.8, 2.4][f]
        for y in range(8):
            for x in range(8):
                dx, dy = (x + 0.5 - 4) / max(0.5, w), (y + 0.5 - 4) / 3.5
                if dx * dx + dy * dy <= 1:
                    c = P["gold_l"] if dx < -0.2 and dy < 0.2 else P["gold"] if dx < 0.5 else P["gold_d"]
                    img.putpixel((x, y), c)
        if f == 0:
            _put(img, 3, 3, P["white"])
        frames.append(outline(img))
    return sheet(frames, 4)


def bolt():
    """Rayo vertical en zigzag (amarillo con centro blanco). 3 cuadros de 32x160."""
    import random
    frames = []
    for f in range(3):
        img = canvas(32, 160)
        rnd = random.Random(20 + f)
        x = 16.0
        pts = []
        for y in range(160):
            if y % 10 == 0:
                x = max(6, min(26, x + rnd.uniform(-7, 7)))
            pts.append(x)
        for y in range(160):
            cx = pts[y]
            for dx in range(-3, 4):
                d = abs(dx)
                c = P["white"] if d == 0 else P["gold_l"] if d == 1 else P["gold"] if d == 2 else None
                if c is None:
                    if (y + f) % 2 == 0:
                        _put(img, int(cx) + dx, y, _a(P["gold_d"], 140))
                    continue
                if f == 2 and d > 0 and (y % 2):
                    continue
                _put(img, int(cx) + dx, y, c)
        frames.append(img)
    return sheet(frames, 3)


def shard():
    """Fragmento de espejo: triángulo largo celeste con brillo. 12x20."""
    img = canvas(12, 20)
    for y in range(20):
        half = 5.5 * (1 - y / 20)
        for x in range(12):
            if abs(x + 0.5 - 6) <= half:
                v = 0.8 - 0.5 * (x / 12) + 0.25 * (y < 6)
                img.putpixel((x, y), [P["ice_d"], P["ice"], P["ice_l"], P["ice_foam"]][band(v, 4, x, y, 0.3)])
    for k in range(5):
        _put(img, 3 + k // 2, 2 + k, P["white"])
    return outline(img)


def thrust():
    """Estocada: un destello en punta de lanza que sale para adelante. 3 cuadros de 96x16."""
    frames = []
    for f in range(3):
        img = canvas(96, 16)
        reach = [50, 96, 96][f]
        for x in range(reach):
            u = x / 95
            w = 4.5 * (1 - u) ** 0.6 if f < 2 else 2.0 * (1 - u)
            for y in range(16):
                d = abs(y + 0.5 - 8)
                if d <= w:
                    c = P["white"] if d < w * 0.45 else P["iron_l"]
                    if f == 2 and (x + y) % 2:
                        continue
                    img.putpixel((x, y), _a(c, 255 if f < 2 else 160))
        frames.append(img)
    return sheet(frames, 3)


def reticle():
    """Mira roja que marca al enemigo. 48x48."""
    img = canvas(48, 48)
    red = P["red"]
    for y in range(48):
        for x in range(48):
            d = math.hypot(x + 0.5 - 24, y + 0.5 - 24)
            if 19 <= d <= 21 and not (abs(x - 24) < 4 or abs(y - 24) < 4):
                img.putpixel((x, y), red)
            if 10 <= d <= 11:
                img.putpixel((x, y), P["red_l"])
    for k in range(9):
        for (x, y) in ((24, k), (24, 47 - k), (k, 24), (47 - k, 24)):
            img.putpixel((x, y), red)
    img.putpixel((24, 24), P["white"])
    return img


def tendril():
    """Tentáculo de sombra que sale del piso y se retuerce. 4 cuadros de 24x56."""
    ramp = RAMPS["sombra"]
    frames = []
    for f in range(4):
        img = canvas(24, 56)
        h = [20, 40, 54, 54][f]
        for y in range(56 - h, 56):
            u = (56 - y) / 54
            cx = 12 + 5 * math.sin(u * 5 + f * 0.9) * u
            w = 4.5 * (1 - u * 0.8) + 0.6
            for x in range(24):
                d = abs(x + 0.5 - cx)
                if d <= w:
                    v = 0.7 - d / w * 0.5 - (x - cx) / 10
                    img.putpixel((x, y), ramp[band(v, 4, x, y, 0.3)])
        if f >= 2:                                         # ojito de la punta
            tip = 56 - h + 3
            _put(img, int(12 + 5 * math.sin(5 + f * 0.9)), tip, P["red_l"])
        frames.append(outline(img))
    return sheet(frames, 4)


# ---------------------------------------------------------------- clases finales
def nebula(element):
    """Fondo de "dominio" para las ultis finales: cielo oscuro, nubes de nebulosa en franjas
    y estrellas. 320x180 (se ve a pantalla completa)."""
    ramp = RAMPS[element]
    base = {"fuego": hexc("12040a"), "luz": hexc("0d0a1e"), "sombra": hexc("07030d"), "acero": hexc("05070d")}[element]
    neb = [base, ramp[0], ramp[1], ramp[2], ramp[3]]
    img = canvas(320, 180, base)
    import random
    rnd = random.Random(5)
    for y in range(180):
        for x in range(320):
            n = fbm(x * 0.012, y * 0.02, 31, 5)
            swirl = fbm(x * 0.03 + n * 2, y * 0.03, 37, 3)
            v = (n - 0.42) * 2.2 + (swirl - 0.5) * 0.6 - abs(y - 90) / 180
            if v > 0:
                img.putpixel((x, y), neb[band(min(1.0, v), len(neb), x, y, 0.35)])
    for _ in range(260):
        x, y = rnd.randrange(320), rnd.randrange(180)
        c = P["white"] if rnd.random() < 0.3 else ramp[min(5, 3 + rnd.randrange(3))]
        img.putpixel((x, y), c)
        if rnd.random() < 0.06:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                _put(img, x + dx, y + dy, _a(c, 150))
    return img


def giant_hammer():
    """Martillo de luz dorado (cabeza de yunque y mango largo). 40x64."""
    W, H = 40, 64
    img = canvas(W, H)
    g = [P["gold_d"], P["gold"], P["gold_l"], hexc("fff8d8")]
    # mango
    for y in range(22, 62):
        for x in range(17, 23):
            img.putpixel((x, y), g[band(0.8 - (x - 17) / 7, 4, x, y, 0.3)])
    for y in (34, 42, 50):
        for x in range(16, 24):
            img.putpixel((x, y), g[0])
    for y in range(58, 64):
        for x in range(15, 25):
            img.putpixel((x, y), g[1] if x < 20 else g[0])
    # cabeza
    for y in range(2, 22):
        for x in range(1, 39):
            narrow = y > 14 and (x < 7 or x > 32)
            if narrow:
                continue
            v = 0.85 - 0.5 * (y - 2) / 20 - 0.3 * x / 40
            img.putpixel((x, y), g[band(v, 4, x, y, 0.3)])
    # runas en la cabeza
    for x in range(10, 30, 4):
        for y in range(8, 13):
            if (x // 4 + y) % 2 == 0:
                img.putpixel((x, y), P["white"])
    return outline(img)


def giant_sword():
    """Espada enorme (hoja lisa y guarda), en tonos claros para teñirla en Godot. 24x88."""
    W, H = 24, 88
    img = canvas(W, H)
    st = [P["iron_d"], P["iron"], P["iron_l"], P["white"]]
    for y in range(2, 64):
        half = 4.5 if y > 8 else 4.5 * (y - 2) / 6
        for x in range(W):
            d = x + 0.5 - 12
            if abs(d) <= half:
                img.putpixel((x, y), st[3 if abs(d) < 0.8 else 2 if d < 0 else 1])
    for y in range(64, 69):
        for x in range(2, 22):
            img.putpixel((x, y), P["gold"] if y < 67 else P["gold_d"])
    for y in range(69, 84):
        for x in range(10, 14):
            img.putpixel((x, y), P["wood"] if x < 12 else P["wood_d"])
    for y in range(84, 88):
        for x in range(9, 15):
            img.putpixel((x, y), P["gold"])
    return outline(img)


def sun():
    """Sol que late: núcleo blanco, franjas de fuego y corona que flamea. 4 cuadros de 64x64."""
    ramp = RAMPS["fuego"]
    frames = []
    for f in range(4):
        img = canvas(64, 64)
        for y in range(64):
            for x in range(64):
                dx, dy = x + 0.5 - 32, y + 0.5 - 32
                d = math.hypot(dx, dy)
                ang = math.atan2(dy, dx)
                corona = 22 + 4 * math.sin(ang * 7 + f * 1.6) + 3 * fbm(ang * 2 + f, f * 0.7, 9, 2)
                if d > corona:
                    continue
                v = 1 - d / corona * 0.9 + (fbm(x * 0.2 + f, y * 0.2, 4, 2) - 0.5) * 0.25
                img.putpixel((x, y), _a(ramp[band(v, len(ramp), x, y, 0.3)], 255 if d < corona - 2 else 200))
        frames.append(img)
    return sheet(frames, 4)


def rays(element="luz"):
    """Rayos que salen del centro (para girar detrás de una estrella). 96x96."""
    ramp = RAMPS[element]
    img = canvas(96, 96)
    for y in range(96):
        for x in range(96):
            dx, dy = x + 0.5 - 48, y + 0.5 - 48
            d = math.hypot(dx, dy)
            if d < 6 or d > 47:
                continue
            ang = math.atan2(dy, dx)
            w = abs(math.sin(ang * 8))
            if w > 0.82:
                a = int(220 * (1 - d / 47))
                img.putpixel((x, y), _a(ramp[4 if w > 0.95 else 3], a))
    return img


def shade():
    """Soldado de sombra de la Quiebra: silueta violeta oscura con ojos rojos y espada. 2 cuadros de 24x32."""
    ramp = RAMPS["sombra"]
    frames = []
    rows = ["........oooo............",
            ".......oVVVVo...........",
            "......oVVVVVVo..........",
            "......oVrVVrVo..........",
            "......oVVVVVVo..........",
            ".......oVVVVo...........",
            ".....ooVVVVVVoo.........",
            "....oVVVVVVVVVVo.....o..",
            "...oVVVVVVVVVVVVo...oSo.",
            "...oVVoVVVVVVoVVo..oSo..",
            "...oVVooVVVVooVVo.oSo...",
            "...oVVo.oVVo.oVVooSo....",
            "....oo..oVVo..ooVVo.....",
            "........oVVo....oo......",
            ".......oVVVVo...........",
            "......oVVVVVVo..........",
            "......oVVooVVo..........",
            ".....oVVo..oVVo.........",
            ".....oVVo..oVVo.........",
            "....oVVVo..oVVVo........"]
    pal = {"o": P["outline"], "V": ramp[1], "r": P["red_l"], "S": P["iron_l"]}
    for f in range(2):
        img = canvas(24, 32)
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in pal:
                    c = pal[ch]
                    if ch == "V" and (i + j + f) % 5 == 0:
                        c = ramp[2]
                    img.putpixel((i, j + 10 + (f if j < 12 else 0)), c)
        # humo en los pies
        for x in range(3, 18):
            if (x + f) % 3:
                _put(img, x, 30, _a(ramp[2], 160))
                _put(img, x + 1, 31, _a(ramp[1], 110))
        frames.append(img)
    return sheet(frames, 2)


def dagger():
    """Daga arrojadiza apuntando a la derecha. 16x6."""
    img = canvas(16, 6)
    for x in range(6, 16):
        w = 1 if x < 14 else 0
        for y in range(3 - w, 3 + w + 1):
            img.putpixel((x, y), P["iron_l"] if y <= 2 else P["iron"])
    for y in range(1, 5):
        img.putpixel((5, y), P["gold"])
    for x in range(1, 5):
        img.putpixel((x, 3), P["wood_d"])
        img.putpixel((x, 2), P["wood"])
    return outline(img)


def poster():
    """Cartel de "se busca": pergamino, una mira roja y una moneda. 40x52."""
    W, H = 40, 52
    img = canvas(W, H)
    par = [P["path_d"], P["path"], P["path_l"], P["cream"]]
    for y in range(H):
        for x in range(W):
            v = 0.8 - 0.3 * fbm(x * 0.2, y * 0.2, 2, 2) - 0.25 * (abs(x - 20) / 20 + abs(y - 26) / 26)
            img.putpixel((x, y), par[band(v, 4, x, y, 0.3)])
    # barras de "título" (renglones)
    for y in (5, 6, 9):
        for x in range(8, 32):
            if y != 9 or 12 < x < 28:
                img.putpixel((x, y), P["wood_dd"])
    # mira
    for y in range(14, 40):
        for x in range(6, 34):
            d = math.hypot(x + 0.5 - 20, y + 0.5 - 27)
            if 10 <= d <= 11.2 or (abs(x - 20) < 1 and 13 < y < 41) or (abs(y - 27) < 1 and 5 < x < 35):
                img.putpixel((x, y), P["red_d"])
    # moneda abajo
    for y in range(42, 49):
        for x in range(16, 24):
            if math.hypot(x + 0.5 - 20, y + 0.5 - 45.5) < 3.6:
                img.putpixel((x, y), P["gold"] if x < 20 else P["gold_d"])
    # clavo
    img.putpixel((20, 1), P["iron_d"]); img.putpixel((20, 2), P["iron"])
    return outline(img)


def moon():
    """Luna en cuarto creciente, pálida. 48x48."""
    img = canvas(48, 48)
    m = [P["marble_dd"], P["marble_d"], P["marble"], P["marble_l"], P["white"]]
    for y in range(48):
        for x in range(48):
            d1 = math.hypot(x + 0.5 - 24, y + 0.5 - 24)
            d2 = math.hypot(x + 0.5 - 33, y + 0.5 - 18)
            if d1 <= 20 and d2 > 17:
                v = 0.9 - d1 / 26 - (x - 10) / 60
                img.putpixel((x, y), m[band(v, 5, x, y, 0.3)])
    return img


def feather():
    """Pluma negra que cae (para partículas). 6x10."""
    img = canvas(6, 10)
    for y in range(10):
        half = 2.4 * math.sin(math.pi * (y + 0.5) / 10)
        for x in range(6):
            if abs(x + 0.5 - 3) <= half:
                img.putpixel((x, y), P["outline"] if x < 3 else P["slate_d"])
    for y in range(10):
        img.putpixel((3, y), P["slate_l"])
    return img


# ---------------------------------------------------------------- ultis de los jefes
def slime_drop():
    """Gota gigante de gelatina que cae y salpica. 3 cuadros de 24x24 (gota, aplastada, salpicón)."""
    sl = [P["slime_dd"], P["slime_d"], P["slime"], P["slime_l"], P["slime_hl"]]
    frames = []
    for f in range(3):
        img = canvas(24, 24)
        if f < 2:
            rx, ry, cy = (8, 10, 12) if f == 0 else (11, 6, 18)
            for y in range(24):
                for x in range(24):
                    dx, dy = (x + 0.5 - 12) / rx, (y + 0.5 - cy) / ry
                    top = dy < 0 and f == 0 and abs(dx) < (1 + dy) * 0.6   # punta arriba
                    if dx * dx + dy * dy <= 1 or top:
                        v = 0.75 - 0.4 * dx - 0.3 * dy
                        img.putpixel((x, y), sl[band(v, 5, x, y, 0.3)])
            _put(img, 8, cy - 3, P["white"]); _put(img, 9, cy - 3, P["white"])
        else:
            for k in range(8):
                a = k * math.pi / 4
                for r in range(4, 11):
                    if r > 4 + (k % 3) * 2 + 3:
                        break
                    _put(img, int(12 + math.cos(a) * r), int(16 + math.sin(a) * r * 0.6), sl[2 if r < 8 else 1])
        frames.append(outline(img))
    return sheet(frames, 3)


def rock():
    """Roca que cae del techo de la mina. 16x16."""
    img = canvas(16, 16)
    rc = [P["cave_dd"], P["cave_d"], P["cave"], P["cave_l"]]
    for y in range(16):
        for x in range(16):
            n = fbm(x * 0.4, y * 0.4, 13, 2)
            d = math.hypot((x + 0.5 - 8) / 7, (y + 0.5 - 8) / 6) + (n - 0.5) * 0.35
            if d <= 1:
                img.putpixel((x, y), rc[band(0.85 - 0.5 * x / 16 - 0.35 * y / 16 + (n - 0.5) * 0.3, 4, x, y, 0.3)])
    return outline(img)


def book():
    """Libro volando, abierto, con las hojas en llamas. 2 cuadros de 16x12."""
    frames = []
    for f in range(2):
        img = canvas(16, 12)
        lift = 0 if f == 0 else 2
        for x in range(1, 15):
            y0 = 5 + abs(x - 7.5) * (0.35 if f == 0 else -0.25) - lift * (abs(x - 7.5) > 3)
            for y in range(int(y0), int(y0) + 4):
                c = P["cream"] if y == int(y0) else P["wall_d"]
                if x in (1, 14) or y == int(y0) + 3:
                    c = P["roof_r_d"]
                _put(img, x, y, c)
        for (x, y) in ((4, 2), (7, 1), (10, 2), (12, 3), (5, 3)):
            _put(img, x, y - (f % 2), P["roof_o"]); _put(img, x, y + 1 - (f % 2), P["red"])
        frames.append(outline(img))
    return sheet(frames, 2)


def chalice():
    """El Cáliz roto: copa dorada partida por una grieta roja. 40x48."""
    W, H = 40, 48
    img = canvas(W, H)
    g = [P["gold_d"], P["gold"], P["gold_l"], hexc("fff8d8")]
    for y in range(H):
        for x in range(W):
            dx = x + 0.5 - 20
            inside = False
            if y < 20:                                    # copa
                inside = abs(dx) <= 16 - (y / 20) ** 2 * 8 if y > 2 else abs(dx) <= 16
            elif y < 36:                                  # pie
                inside = abs(dx) <= 2.5
            elif y < 44:                                  # base
                inside = abs(dx) <= 4 + (y - 36) * 1.2
            if inside:
                img.putpixel((x, y), g[band(0.85 - 0.6 * (x / W) - 0.15 * (y / H), 4, x, y, 0.3)])
    # boca de la copa
    for x in range(5, 35):
        img.putpixel((x, 2), P["red_d"] if 8 < x < 32 else g[0])
    # grieta
    x = 21
    for y in range(0, 44):
        x += (1 if y % 7 < 3 else -1) if y % 2 == 0 else 0
        for k in (0, 1):
            if img.getpixel((x + k, y))[3]:
                img.putpixel((x + k, y), P["rift_glow"] if k == 0 else P["rift"])
    return outline(img)


def crystal():
    """Cristal de ferrastral que brota del piso. 16x32."""
    img = canvas(16, 32)
    cr = [P["purple_d"], P["purple"], P["purple_l"], hexc("f0e4ff")]
    for y in range(32):
        half = 6.5 * min(1.0, (y + 1) / 14) if y < 26 else 6.5
        for x in range(16):
            d = x + 0.5 - 8
            if abs(d) <= half:
                c = cr[3 if abs(d) < 1 and y < 20 else 2 if d < 0 else 1 if d < 3 else 0]
                img.putpixel((x, y), c)
    return outline(img)


ELEMENTS = ("fuego", "hielo", "rayo", "sombra", "luz", "neutro", "acero", "sangre", "arcano")


def build(only=None):
    for el in ELEMENTS:
        save(cutin_eyes(el), f"ulti/cutin_eyes_{el}.png")
        save(magic_circle(el), f"ulti/circle_{el}.png")
    save(cutin_lines(), "ulti/cutin_lines.png")
    save(ember(), "ulti/ember.png")
    save(ring(), "ulti/ring.png")
    save(meteor(), "ulti/meteor.png")
    save(explosion(), "ulti/explosion.png")
    save(meteor("luz"), "ulti/meteor_luz.png")
    save(starburst("luz"), "ulti/starburst_luz.png")
    save(tower_shield(), "ulti/tower_shield.png")
    save(dust(), "ulti/dust.png")
    save(slash_line(), "ulti/slash_line.png")
    save(meteor("hielo"), "ulti/meteor_hielo.png")
    save(explosion("hielo"), "ulti/explosion_hielo.png")
    save(crack(), "ulti/crack.png")
    save(light_pillar("luz"), "ulti/pillar_luz.png")
    save(coin(), "ulti/coin.png")
    save(bolt(), "ulti/bolt.png")
    save(shard(), "ulti/shard.png")
    save(thrust(), "ulti/thrust.png")
    save(reticle(), "ulti/reticle.png")
    save(tendril(), "ulti/tendril.png")
    for el in ("fuego", "luz", "sombra", "acero"):
        save(nebula(el), f"ulti/nebula_{el}.png")
    for el in ("fuego", "sombra"):
        save(light_pillar(el), f"ulti/pillar_{el}.png")
        save(starburst(el), f"ulti/starburst_{el}.png")
    save(giant_hammer(), "ulti/giant_hammer.png")
    save(giant_sword(), "ulti/giant_sword.png")
    save(sun(), "ulti/sun.png")
    save(rays("luz"), "ulti/rays_luz.png")
    save(rays("fuego"), "ulti/rays_fuego.png")
    save(shade(), "ulti/shade.png")
    save(dagger(), "ulti/dagger.png")
    save(poster(), "ulti/poster.png")
    save(moon(), "ulti/moon.png")
    save(feather(), "ulti/feather.png")
    save(slime_drop(), "ulti/slime_drop.png")
    save(rock(), "ulti/rock.png")
    save(book(), "ulti/book.png")
    save(chalice(), "ulti/chalice.png")
    save(crystal(), "ulti/crystal.png")


if __name__ == "__main__":
    build()
    print("ultis ok")
