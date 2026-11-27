"""Objetos del mapa de Raíz Baja y el Bosque: árboles, casas, pozo, cercas y decorados.

Cada objeto deja objects/<nombre>.png (un cuadro, igual que antes). Los que se mueven
(árboles, arbustos, flores, farol, pozo y casas con chimenea) dejan además
objects/<nombre>_anim.png: una tira horizontal de cuadros del mismo ancho. El alto puede
ser mayor (el humo de las chimeneas sube por encima del techo); scripts/world/PropAnimator.gd
la toma sola al cargar el mapa y apoya cada cuadro en la misma base.

Las formas orgánicas (copas, troncos, piedras) se dibujan con el campo de luz de
enemigos.py y se sombrean en franjas con las rampas de lib.RAMP. Luz de arriba a la izquierda."""
import math
from lib import *
from lib import _hash01
from enemigos import Field, ell, cap, supell, sel_outline

FRAMES = 8
OUT_C = P["outline"]


def R(name):
    return RAMP[name]


def wv(t, n=FRAMES, k=1, ph=0.0):
    return math.sin(math.tau * (t * k / n) + ph)


def shadow(img, cx, cy, rx, ry, alpha=70):
    """Sombra ovalada en el piso (sólo donde no hay nada dibujado)."""
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if not (0 <= x < img.width and 0 <= y < img.height):
                continue
            nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if nx * nx + ny * ny <= 1 and img.getpixel((x, y))[3] == 0:
                img.putpixel((x, y), (29, 22, 38, alpha))


def grain(x, y, seed, cell=1.5, amp=0.12):
    return (_hash01(int(x / cell), int(y / cell), seed) - 0.5) * amp


def cyl(nx, ny, d, x, y):
    """Luz de un cilindro parado: clara a la izquierda."""
    return 0.62 - 0.42 * nx - 0.1 * d


# ---------------------------------------------------------------- árboles
def _canopy_shade(gcx, gcy, grx, gry, seed):
    def sh(nx, ny, d, x, y):
        gx, gy = (x - gcx) / grx, (y - gcy) / gry
        local = -0.55 * nx - 0.7 * ny
        glob = -0.5 * gx - 0.8 * gy
        return 0.53 + 0.36 * local + 0.28 * glob - 0.1 * d + grain(x, y, seed, 1.5, 0.07)
    return sh


def paint_clump(f, shape, part, shade):
    """Como Field.paint, pero donde la bola tapa follaje ya pintado, su borde de abajo se
    oscurece: así se lee cada mata de hojas encima de la de atrás."""
    S = len(f.part) // f.h
    for Y in range(f.h * S):
        y = (Y + 0.5) / S
        for X in range(f.w * S):
            x = (X + 0.5) / S
            inside, nx, ny, d = shape(x, y)
            if not inside:
                continue
            v = shade(nx, ny, d, x, y)
            if f.part[Y][X] == part and d > 0.6 and ny > 0.1:
                v -= 0.3 * (d - 0.6) / 0.4 + 0.08
            f.part[Y][X] = part
            f.val[Y][X] = v


def tree_frame(seed=1, t=0, n=FRAMES):
    W, H = 32, 40
    rng = noise_rng(seed)
    f = Field(W, H)
    sway = 0.8 * wv(t, n)
    # tronco con raíces y dos ramas que entran en la copa
    def trunk_sh(nx, ny, d, x, y):
        v = 0.62 - 0.45 * nx + grain(x * 2, y * 0.5, seed + 3, 1, 0.18)
        return v - (0.28 if y < 27 else 0)
    f.paint(cap(16, 37.5, 16, 22, 3.3, 2.3), "c", trunk_sh)
    f.paint(cap(15, 35.5, 10.5, 38.2, 1.7, 0.9), "c", trunk_sh)
    f.paint(cap(17, 35.5, 21.5, 38.2, 1.7, 0.9), "c", trunk_sh)
    f.paint(cap(15.5, 27, 10 + sway * 0.4, 21, 1.4, 0.8), "c", trunk_sh)
    f.paint(cap(16.5, 26, 22 + sway * 0.4, 20, 1.4, 0.8), "c", trunk_sh)
    # copa: bolas grandes y bultos en el borde, que se mecen más arriba
    gcx, gcy = 16, 14
    clumps = [(16, 19.5, 8.5), (9, 17, 7), (23, 17, 7), (16, 13, 9.5), (10.5, 9.5, 6.2), (21.5, 9.5, 6.2), (16, 5.8, 5.8)]
    for i in range(11):
        a = math.tau * (i + rng.random() * 0.6) / 11
        clumps.append((gcx + math.cos(a) * 11.5, gcy + math.sin(a) * 9.5 + 1, 3 + rng.random() * 1.4))
    clumps.sort(key=lambda c: -c[1])
    sh = _canopy_shade(gcx, gcy, 13, 11, seed)
    for (cx, cy, r) in clumps:
        k = max(0.0, 1 - (cy - 2) / 24)
        cx += sway * k + 0.3 * wv(t, n, 1, cx * 0.7) * k
        paint_clump(f, ell(cx, cy, r, r * 0.88), "f", sh)
    img = f.resolve({"c": R("corteza")[:5], "f": R("fronda")})
    # frutitas en algunos árboles
    if seed % 2 == 0:
        for (x, y) in ((11, 15), (20, 12), (18, 20), (8, 20)):
            x2 = x + round(sway * max(0.0, 1 - (y - 2) / 24))
            if img.getpixel((x2, y))[3]:
                px(img, x2, y, P["red"]); px(img, x2, y - 1, P["red_l"])
    sel_outline(img, OUT_C, R("fronda")[0])
    shadow(img, 16, 38.5, 10, 1.6)
    return img


def tree(seed=1):
    return tree_frame(seed, 0)


def pine_frame(seed=2, t=0, n=FRAMES):
    W, H = 28, 44
    rng = noise_rng(seed)
    f = Field(W, H)
    sway = 0.7 * wv(t, n, 1, 0.8)
    f.paint(cap(14, 41.5, 14, 30, 2.4, 1.8), "c", cyl)
    tiers = ((14, 1.5, 6.5, 9), (14, 7, 9, 10), (14, 14, 11.5, 11), (14, 22, 13.3, 11))
    for (cx, top, half, h) in tiers:
        k = max(0.0, 1 - top / 30)
        cx = cx + sway * k
        ph = rng.random() * 6
        def shape(x, y, cx=cx, top=top, half=half, h=h, ph=ph):
            u = (y - top) / h
            if u < 0:
                return False, 0, 0, 2
            w = half * min(1.0, u) + 0.6
            # borde de abajo con puntas de ramas
            bottom = top + h + 1.2 * abs(math.sin((x - cx) * 0.9 + ph)) - 1.2 * ((x - cx) / half) ** 2
            if y > bottom or abs(x - cx) > w:
                return False, 0, 0, 2
            nx = (x - cx) / w
            return True, nx, u * 2 - 1, abs(nx) ** 2
        def sh(nx, ny, d, x, y, top=top, h=h):
            u = (y - top) / h
            v = 0.6 - 0.45 * nx + 0.18 * (1 - u) - 0.4 * max(0.0, u - 0.75) * 4
            return v + grain(x, y, seed, 1.2, 0.08)
        f.paint(shape, "p", sh)
    img = f.resolve({"c": R("corteza")[:5], "p": R("pino")})
    sel_outline(img, OUT_C, R("pino")[0])
    shadow(img, 14, 42.5, 9, 1.4)
    return img


def pine(seed=2):
    return pine_frame(seed, 0)


def bush_frame(t=0, n=FRAMES, seed=5):
    W, H = 16, 14
    f = Field(W, H)
    s = 0.35 * wv(t, n, 1, 1.3)
    sh = _canopy_shade(8, 7, 8, 6, seed)
    for (cx, cy, r) in ((4.5, 9, 4.2), (11.5, 9, 4.2), (8, 9.5, 4.5), (6, 5.8, 4), (10.5, 5.5, 3.8)):
        paint_clump(f, ell(cx + s * (1 - cy / 12), cy, r, r * 0.85), "f", sh)
    img = f.resolve({"f": R("fronda")})
    for (x, y) in ((5, 6), (11, 8), (8, 10)):
        x2 = x + round(s * (1 - y / 12))
        if img.getpixel((x2, y))[3]:
            px(img, x2, y, P["red"]); px(img, x2 - 1, y - 1, P["red_l"]) if img.getpixel((x2 - 1, y - 1))[3] else None
    sel_outline(img, OUT_C, R("fronda")[0])
    shadow(img, 8, 13, 7, 1)
    return img


def bush():
    return bush_frame(0)


# ---------------------------------------------------------------- piedra, tronco, troncos
def rock():
    f = Field(16, 12)
    def sh(nx, ny, d, x, y):
        # facetas: arriba clara, frente medio, costado derecho oscuro
        v = 0.55 - 0.3 * nx - 0.45 * ny + grain(x, y, 4, 1.5, 0.15)
        return v
    f.paint(supell(8, 7, 7, 4.6, 2.2), "s", sh)
    f.paint(supell(11.5, 8.5, 3, 2.2, 2.2), "s", lambda nx, ny, d, x, y: 0.45 - 0.3 * nx - 0.4 * ny)
    img = f.resolve({"s": R("piedra")})
    # grieta y musgo
    for (x, y) in ((6, 5), (7, 6), (7, 7)):
        px(img, x, y, R("piedra")[1])
    for (x, y) in ((4, 4), (5, 3), (6, 3), (3, 5)):
        if img.getpixel((x, y))[3]:
            px(img, x, y, P["leaf"])
    sel_outline(img, OUT_C, R("piedra")[1])
    shadow(img, 8, 11, 7, 1)
    return img


def stump():
    f = Field(16, 12)
    f.paint(cap(8, 9, 8, 5, 5, 5), "c", lambda nx, ny, d, x, y: cyl(nx, ny, d, x, y) + grain(x * 2, y * 0.4, 9, 1, 0.2))
    f.paint(cap(4, 9.5, 1.5, 10.8, 1.3, 0.6), "c", cyl)
    f.paint(cap(12, 9.5, 14.5, 10.8, 1.3, 0.6), "c", cyl)
    img = f.resolve({"c": R("corteza")[:5]})
    # cara de corte con anillos finos
    rc = R("corteza")
    for y in range(2, 7):
        for x in range(2, 15):
            nx, ny = (x + 0.5 - 8) / 5.2, (y + 0.5 - 4.4) / 2.1
            d = nx * nx + ny * ny
            if d <= 1:
                rr = math.sqrt(d)
                c = rc[3] if rr > 0.86 else P["path_l"]
                if 0.45 < rr < 0.62 and (x + y) % 3:
                    c = rc[5]
                px(img, x, y, c)
    px(img, 8, 4, R("corteza")[2])
    sel_outline(img, OUT_C, R("corteza")[1])
    shadow(img, 8, 11, 7, 1)
    return img


def log():
    W, H = 28, 12
    img = canvas(W, H)
    rc = R("corteza")
    for y in range(3, 10):
        for x in range(3, 24):
            u = (y - 3) / 6
            v = 0.75 - 0.6 * u + grain(x * 0.4, y * 2, 13, 1, 0.2)
            c = rc[band(v, 5, x, y)]
            if (x * 3 + y * 7) % 11 == 0 and 4 < y < 9:
                c = rc[1]
            px(img, x, y, c)
    # punta cortada a la derecha con anillos, nudo y rama a la izquierda
    for y in range(2, 11):
        for x in range(21, 28):
            nx, ny = (x + 0.5 - 24.5) / 2.6, (y + 0.5 - 6.5) / 3.8
            d = nx * nx + ny * ny
            if d <= 1:
                px(img, x, y, rc[3] if d > 0.7 else (P["path_l"] if int(math.sqrt(d) * 3) % 2 == 0 else rc[5]))
    px(img, 24, 6, rc[2])
    rect(img, 1, 5, 3, 3, rc[2]); px(img, 1, 5, rc[3])
    px(img, 10, 5, rc[1]); px(img, 11, 5, rc[1]); px(img, 15, 7, rc[1])
    for x in (8, 9, 16, 17):
        px(img, x, 3, P["leaf"])
    sel_outline(img, OUT_C, rc[1])
    shadow(img, 14, 11, 12, 1)
    return img


# ---------------------------------------------------------------- cercas
def _post(img, x, y0, y1):
    rc = R("corteza")
    for y in range(y0, y1):
        px(img, x, y, rc[4]); px(img, x + 1, y, rc[3]); px(img, x + 2, y, rc[2])
    px(img, x + 1, y0 - 1, rc[4])
    px(img, x, y1 - 1, rc[1]); px(img, x + 1, y1 - 1, rc[1]); px(img, x + 2, y1 - 1, rc[1])


def _rail_h(img, x0, x1, y):
    rc = R("corteza")
    for x in range(x0, x1):
        px(img, x, y, rc[4] if (x // 5) % 3 else rc[5])
        px(img, x, y + 1, rc[3])
        px(img, x, y + 2, rc[1])


def fence_h():
    img = canvas(16, 16)
    _rail_h(img, 0, 16, 6)
    _rail_h(img, 0, 16, 10)
    for x in (2, 11):
        _post(img, x, 4, 15)
    sel_outline(img, OUT_C)
    return img


def fence_v():
    img = canvas(16, 16)
    rc = R("corteza")
    for y in range(16):
        px(img, 7, y, rc[4]); px(img, 8, y, rc[3]); px(img, 9, y, rc[1])
        if y % 6 == 3:
            px(img, 8, y, rc[2])
    for y0 in (2, 10):
        rect(img, 6, y0, 5, 3, rc[3]); hline(img, 6, y0, 5, rc[5]); hline(img, 6, y0 + 2, 5, rc[1])
    sel_outline(img, OUT_C)
    return img


# ---------------------------------------------------------------- pozo
def well_frame(t=0, n=FRAMES):
    W, H = 32, 34
    img = canvas(W, H)
    rp, rc = R("piedra"), R("corteza")
    # aro de piedra (cilindro de bloques)
    for y in range(19, 32):
        for x in range(5, 27):
            nx = (x + 0.5 - 16) / 11
            row = (y - 19) // 3
            off = 3 if row % 2 else 0
            bx = (x + off) // 6
            v = 0.62 - 0.45 * nx - 0.04 * row + (_hash01(bx, row, 7) - 0.5) * 0.25
            c = rp[band(v, 6, x, y)]
            if (y - 19) % 3 == 2 or (x + off) % 6 == 0:
                c = rp[1] if nx > -0.6 else rp[2]
            px(img, x, y, c)
    for x in range(5, 27):
        px(img, x, 31, rp[0])
    # boca del pozo con agua que brilla
    for y in range(16, 22):
        for x in range(4, 28):
            nx, ny = (x + 0.5 - 16) / 11.8, (y + 0.5 - 19) / 3.4
            d = nx * nx + ny * ny
            if d <= 1:
                if d > 0.55:
                    c = rp[5] if ny < 0 else rp[4]
                else:
                    c = P["water_d"] if ny < 0.1 else P["water"]
                    g = (x * 3 + t * 2) % 16
                    if ny > -0.2 and g in (0, 1) and d < 0.4:
                        c = P["water_l"]
                    if ny < -0.4:
                        c = R("hierro")[1]
                px(img, x, y, c)
    # postes, travesaño con manivela, soga y balde
    for x in (6, 24):
        for y in range(6, 20):
            px(img, x, y, rc[4]); px(img, x + 1, y, rc[2])
    hline(img, 6, 10, 20, rc[3]); hline(img, 6, 11, 20, rc[1])
    rect(img, 26, 9, 2, 2, R("hierro")[3]); px(img, 28, 10, R("hierro")[2]); vline(img, 28, 11, 3, rc[2])
    bob = round(0.6 * wv(t, n))
    vline(img, 16, 12, 2 + bob, P["path_l"])
    by = 14 + bob
    rect(img, 14, by, 5, 3, rc[3]); hline(img, 14, by, 5, rc[5]); hline(img, 14, by + 2, 5, R("hierro")[2])
    # techito a dos aguas de tejas
    rt = R("tejas_r")
    for i in range(7):
        y = 7 - i
        x0, x1 = 2 + i * 2, 30 - i * 2
        for x in range(x0, x1):
            u = (x - x0) / max(1, x1 - x0)
            v = 0.8 - 0.55 * u + (0.12 if i % 2 else 0)
            c = rt[band(v, 5, x, y)]
            if (x + i * 2) % 5 == 0:
                c = rt[1]
            px(img, x, y, c)
    hline(img, 2, 8, 28, rt[0])
    hline(img, 14, 0, 4, rt[4])
    sel_outline(img, OUT_C)
    shadow(img, 16, 32.5, 13, 1.5)
    return img


def well():
    return well_frame(0)


# ---------------------------------------------------------------- farol
FLICKER = (3, 4, 3, 4, 4, 2, 3, 4)


def lamp_frame(t=0, n=FRAMES):
    img = canvas(12, 32)
    rh, rl = R("hierro"), R("lamp")
    # poste con base
    for y in range(9, 29):
        px(img, 5, y, rh[3]); px(img, 6, y, rh[1])
    rect(img, 3, 28, 6, 3, rh[2]); hline(img, 3, 28, 6, rh[3]); hline(img, 3, 30, 6, rh[0])
    px(img, 4, 14, rh[3]); px(img, 7, 14, rh[1])
    # farol: techito, vidrio con llama que titila
    hline(img, 2, 1, 8, rh[2]); hline(img, 3, 0, 6, rh[3])
    rect(img, 2, 2, 8, 1, rh[1])
    lvl = FLICKER[t % len(FLICKER)]
    for y in range(3, 8):
        for x in range(3, 9):
            dx, dy = x + 0.5 - 6, y + 0.5 - 5.6
            d = math.sqrt(dx * dx * 1.4 + dy * dy)
            v = (lvl / 4) * (1.05 - d / 3.6)
            px(img, x, y, rl[max(0, min(4, band(v, 5, x, y)))])
    vline(img, 2, 3, 5, rh[2]); vline(img, 9, 3, 5, rh[1])
    vline(img, 6, 3, 5, rh[1]) if lvl < 3 else None
    hline(img, 2, 8, 8, rh[1])
    px(img, 6, 9, rh[2])
    sel_outline(img, OUT_C)
    # halo cálido en el contorno cuando la llama sube
    if lvl == 4:
        for (x, y) in ((1, 4), (10, 4), (1, 5), (10, 5)):
            px(img, x, y, rl[1])
    shadow(img, 6, 31, 4, 0.9)
    return img


def lamp():
    return lamp_frame(0)


# ---------------------------------------------------------------- cartel, barril, cajón, flores
def signpost():
    img = canvas(20, 22)
    rc = R("corteza")
    for y in range(9, 21):
        px(img, 9, y, rc[4]); px(img, 10, y, rc[2])
    # tabla con forma de flecha
    for y in range(3, 10):
        for x in range(1, 19):
            tip = 18 - abs(y - 6)
            if x > tip:
                continue
            v = 0.8 - 0.5 * (y - 3) / 6 + grain(x * 0.3, y, 21, 1, 0.15)
            c = rc[band(v, 6, x, y)]
            if y == 6 and (x * 7) % 9 == 0:
                c = rc[2]
            px(img, x, y, c)
    hline(img, 1, 9, 17, rc[1])
    # letras talladas
    for x in (4, 5, 7, 9, 10, 12, 13):
        px(img, x, 5, rc[1])
    for x in (4, 6, 7, 9, 11, 12):
        px(img, x, 7, rc[1])
    px(img, 3, 4, R("hierro")[3]); px(img, 15, 4, R("hierro")[3])
    sel_outline(img, OUT_C)
    shadow(img, 10, 21, 4, 0.9)
    return img


def barrel():
    img = canvas(14, 16)
    rc, rh = R("corteza"), R("hierro")
    for y in range(2, 15):
        bulge = 0.8 * math.sin(math.pi * (y - 2) / 12)
        x0, x1 = 1.4 - bulge, 12.6 + bulge
        for x in range(0, 14):
            if not (x0 <= x + 0.5 <= x1):
                continue
            nx = (x + 0.5 - 7) / ((x1 - x0) / 2)
            v = 0.6 - 0.45 * nx
            c = rc[band(v, 5, x, y)]
            if x % 3 == 0 and abs(nx) < 0.8:
                c = rc[max(0, band(v, 5, x, y) - 1)]
            if y in (4, 5, 11, 12):
                c = rh[band(v + (0.15 if y in (4, 11) else -0.1), 5, x, y)]
            px(img, x, y, c)
    for y in range(0, 4):
        for x in range(1, 13):
            nx, ny = (x + 0.5 - 7) / 5.6, (y + 0.5 - 2.4) / 1.8
            if nx * nx + ny * ny <= 1:
                px(img, x, y, rc[2] if ny > 0.2 or nx > 0.5 else rc[3])
    px(img, 5, 2, rc[1]); px(img, 8, 2, rc[1])
    sel_outline(img, OUT_C)
    shadow(img, 7, 15, 6, 0.9)
    return img


def crate():
    img = canvas(14, 14)
    rc = R("corteza")
    rect(img, 1, 1, 12, 12, rc[3])
    for y in (4, 7, 10):
        hline(img, 2, y, 10, rc[2])
    for y in range(1, 13):
        px(img, 1, y, rc[4]); px(img, 2, y, rc[4]); px(img, 11, y, rc[2]); px(img, 12, y, rc[1])
    hline(img, 1, 1, 12, rc[5]); hline(img, 1, 2, 12, rc[4])
    hline(img, 1, 11, 12, rc[2]); hline(img, 1, 12, 12, rc[1])
    for i in range(8):
        px(img, 3 + i, 3 + i, rc[4]); px(img, 4 + i, 3 + i, rc[2])
    for (x, y) in ((2, 2), (11, 2), (2, 11), (11, 11)):
        px(img, x, y, R("hierro")[3])
    sel_outline(img, OUT_C)
    shadow(img, 7, 13, 6, 0.9)
    return img


FLOWERS = ((3, 4, "red", "red_l"), (8, 2, "gold", "gold_l"), (12, 5, "wall", "white"), (6, 7, "purple", "purple_l"))


def flowers_frame(t=0, n=FRAMES):
    img = canvas(16, 10)
    for i, (x, y, c, cl) in enumerate(FLOWERS):
        s = round(0.6 * wv(t, n, 1, i * 1.7))
        for yy in range(y + 1, 10):
            k = (10 - yy) / (10 - y)
            px(img, x + round(s * k), yy, P["leaf_d"] if yy > y + 2 else P["leaf"])
        hx = x + s
        px(img, hx - 1, y, P[c]); px(img, hx + 1, y, P[c]); px(img, hx, y - 1, P[cl]); px(img, hx, y + 1, P[c])
        px(img, hx, y, P["gold_l"] if c != "gold" else P["wood_l"])
        px(img, x + 1 + round(s * 0.3), 8, P["leaf_l"])
    return img


def flower_patch():
    return flowers_frame(0)


# ---------------------------------------------------------------- edificios
SIGN_ICONS = {
    "mug": ["........", ".oooooo.", ".owwwwoo", ".ogggggo", ".oggggoo", ".oggggo.", "..oooo..", "........"],
    "anvil": ["........", "........", ".ooooooo", "oiiiiiio", ".oiiiio.", "..oiio..", ".oiiiio.", ".oooooo."],
    "bag": ["...oo...", "..oggo..", ".oooooo.", "obbbbbbo", "obbggbbo", "obbbbbbo", ".oooooo.", "........"],
    "star": ["...oo...", "...yy...", "..oyyo..", "oyyyyyyo", ".oyyyyo.", ".oyooyo.", ".oo..oo.", "........"],
    "dagger": [".......o", "......oi", ".....oio", "....oio.", ".o.oio..", "..oio...", ".oboo...", "o.o.....", ],
}
SIGN_PAL = {"o": P["outline"], "w": P["white"], "g": P["gold"], "i": P["iron_l"], "b": P["brown_l"], "y": P["gold_l"]}

WALL_RAMP = {"wall": "revoque", "stone": "piedra", "wood": "corteza"}


def _ramp_of(name, prefix):
    key = prefix + name.split("_")[-1] if name.startswith("roof_") else None
    if key and key in RAMP:
        return R(key)
    return [P.get(name + "_d", P[name]), P[name], P.get(name + "_l", P[name])]


def _wall(img, x0, y0, x1, y1, wall, beams, seed):
    """Pared de revoque, piedra o tablas; más oscura bajo el alero."""
    if wall in WALL_RAMP:
        r = R(WALL_RAMP[wall])
    else:
        r = [P.get(wall + "_d", P[wall]), P[wall], P.get(wall + "_l", P[wall])]
    n = len(r)
    for y in range(y0, y1):
        for x in range(x0, x1):
            u = (y - y0) / max(1, y1 - y0)
            v = 0.72 - 0.18 * (x - x0) / max(1, x1 - x0) - (0.35 if y < y0 + 3 else 0)
            if wall == "stone":
                row = (y - y0) // 4
                off = 4 if row % 2 else 0
                bx = (x + off) // 8
                v += (_hash01(bx, row, seed) - 0.5) * 0.3 - 0.05
                if (y - y0) % 4 == 3 or (x + off) % 8 == 0:
                    v -= 0.3
            elif wall == "wood":
                v += 0.08 - (0.28 if (y - y0) % 4 == 3 else 0) + grain(x * 0.25, y, seed, 1, 0.18)
                if (x * 7 + (y // 4) * 13) % 23 == 0 and (y - y0) % 4 == 1:
                    v -= 0.3
            else:
                v = 0.62 - (0.35 if y < y0 + 3 else 0)
                if _hash01(x // 2, y // 2, seed) > 0.93:
                    v -= 0.3
            px(img, x, y, r[band(v, n, x, y, 0.12 if wall != "wood" else 0.3)])
    if beams:
        rc = R("corteza")
        for x in (x0, x1 - 2):
            for y in range(y0, y1):
                px(img, x, y, rc[3] if x == x0 else rc[2]); px(img, x + 1, y, rc[2] if x == x0 else rc[1])
        for x in range(x0, x1):
            px(img, x, y0 + 1, rc[2]); px(img, x, y0 + 2, rc[1])


def _roof(img, W, roof_h, roof, seed):
    """Techo de tejas en hileras escalonadas: luz arriba a la izquierda, sombra en cada hilera."""
    r = _ramp_of(roof, "tejas_")
    n = len(r)
    for y in range(roof_h):
        inset = max(0, 3 - y)
        course = y // 4
        k = y % 4
        for x in range(inset, W - inset):
            off = 3 if course % 2 else 0
            sx = (x + off) % 6
            # cada teja tiene un solo valor (según dónde está su centro), más el borde
            tx = (x + off) // 6 * 6 - off + 3
            ty = course * 4 + 2
            v = 0.74 - 0.42 * ty / roof_h - 0.16 * tx / W
            v += (_hash01((x + off) // 6, course, seed) - 0.5) * 0.14
            if k == 0:
                v += 0.13
            if k == 3:
                v -= 0.3
            if sx == 0 and k < 3:
                v -= 0.2
            px(img, x, y, r[band(v, n, x, y, 0.08)])
    # cumbrera clara y borde del alero
    for x in range(3, W - 3):
        px(img, x, 0, r[-1] if x < W * 0.6 else r[-2])
    for x in range(W):
        px(img, x, roof_h - 1, r[0])


def _window(img, wx, wy, seed, flowers=True, shutters=True):
    rc, rl = R("corteza"), R("lamp")
    rect(img, wx - 1, wy - 1, 12, 10, rc[1])
    for y in range(wy, wy + 8):
        for x in range(wx, wx + 10):
            v = 0.85 - 0.5 * (y - wy) / 8 + 0.2 * (x - wx) / 10
            px(img, x, y, rl[band(v, 5, x, y)])
    vline(img, wx + 5, wy, 8, rc[2]); hline(img, wx, wy + 4, 10, rc[2])
    px(img, wx + 1, wy + 1, rl[4]); px(img, wx + 2, wy + 1, rl[4]); px(img, wx + 1, wy + 2, rl[4])
    # postigos
    for sx in ((wx - 3, wx + 10) if shutters else ()):
        for y in range(wy - 1, wy + 9):
            px(img, sx, y, rc[3] if sx < wx else rc[2]); px(img, sx + 1, y, rc[2] if sx < wx else rc[1])
        px(img, sx, wy + 3, rc[1]); px(img, sx + 1, wy + 3, rc[1])
    # alféizar y maceta con flores
    hline(img, wx - 2, wy + 8, 14, rc[4]); hline(img, wx - 2, wy + 9, 14, rc[1])
    if flowers:
        rng = noise_rng(seed + wx)
        cols = (("red", "red_l"), ("gold", "gold_l"), ("purple", "purple_l"))
        for x in range(wx, wx + 10):
            px(img, x, wy + 7, P["leaf_d"] if x % 2 else P["leaf"])
            if rng.random() < 0.45:
                c = cols[(seed + x) % 3]
                px(img, x, wy + 6, P[c[1]] if x % 3 == 0 else P[c[0]])


def _door(img, dx, H):
    rc = R("corteza")
    rp = R("piedra")
    # marco de piedra con arco
    for y in range(H - 19, H - 1):
        for x in range(dx - 2, dx + 14):
            top = H - 17 + (0 if 1 <= x - dx <= 10 else 1)
            if y < top - 2:
                continue
            px(img, x, y, rp[4] if x < dx + 6 else rp[3])
    for y in range(H - 17, H - 1):
        for x in range(dx, dx + 12):
            if y == H - 17 and (x == dx or x == dx + 11):
                continue
            v = 0.65 - 0.35 * (x - dx) / 12 + grain(x * 0.5, y * 0.2, 3, 1, 0.12)
            c = rc[band(v, 5, x, y)]
            if (x - dx) % 3 == 2:
                c = rc[1]
            px(img, x, y, c)
    for y in (H - 13, H - 6):
        hline(img, dx, y, 12, R("hierro")[1])
    px(img, dx + 9, H - 9, P["gold"]); px(img, dx + 9, H - 10, P["gold_l"])
    # escalón
    hline(img, dx - 1, H - 1, 14, rp[4]); hline(img, dx - 2, H - 2, 1, rp[3])


def building(width, height, roof, wall="wall", door_x=None, windows=2, chimney=False, sign=None, roof_h=None, beams=True, seed=0):
    W, H = width, height
    img = canvas(W, H)
    roof_h = roof_h or int(H * 0.52)
    wall_top = roof_h - 4
    _wall(img, 3, wall_top, W - 3, H - 1, wall, beams, seed)
    # zócalo de piedra
    rp = R("piedra")
    for y in range(H - 4, H):
        for x in range(3, W - 3):
            row = y - (H - 4)
            c = rp[3] if ((x + (row % 2) * 3) % 6) else rp[1]
            if row == 0:
                c = rp[4]
            if row == 3:
                c = rp[1]
            px(img, x, y, c)
    _roof(img, W, roof_h, roof, seed)
    # sombra del alero sobre la pared
    for x in range(3, W - 3):
        for y in (roof_h, roof_h + 1):
            c = img.getpixel((x, y))
            if c[3]:
                img.putpixel((x, y), tuple(int(v * (0.72 if y == roof_h else 0.86)) for v in c[:3]) + (255,))
    if chimney:
        cx0 = W - 18
        for y in range(0, 10):
            for x in range(cx0, cx0 + 7):
                row = y // 3
                v = 0.7 - 0.5 * (x - cx0) / 7 + (_hash01((x + (row % 2) * 2) // 4, row, seed) - 0.5) * 0.3
                if y % 3 == 2:
                    v -= 0.25
                px(img, x, y, rp[band(v, 6, x, y)])
        rect(img, cx0 - 1, 0, 9, 2, rp[2]); hline(img, cx0 - 1, 0, 9, rp[4])
        hline(img, cx0 + 1, 0, 5, R("hierro")[0])
    dx = door_x if door_x is not None else W // 2 - 6
    _door(img, dx, H)
    spots = []
    if windows >= 2:
        spots = [(dx - 18, H - 18), (dx + 18, H - 18)]
    if windows == 4:
        spots += [(dx - 34, H - 18), (dx + 34, H - 18)]
    for (wx, wy) in spots:
        if 6 <= wx <= W - 16:
            _window(img, wx, wy, seed, flowers=wall != "stone", shutters=windows < 4)
    if sign:
        sx = dx + 15 if dx + 26 < W else dx - 15
        sy = H - 30
        rc = R("corteza")
        hline(img, sx - 2, sy - 3, 13, R("hierro")[2]); px(img, sx - 2, sy - 2, R("hierro")[2])
        px(img, sx + 1, sy - 2, R("hierro")[3]); px(img, sx + 8, sy - 2, R("hierro")[3]); px(img, sx + 1, sy - 1, R("hierro")[3]); px(img, sx + 8, sy - 1, R("hierro")[3])
        for y in range(sy, sy + 10):
            for x in range(sx, sx + 10):
                v = 0.75 - 0.4 * (y - sy) / 10 - 0.15 * (x - sx) / 10
                px(img, x, y, rc[band(v, 6, x, y)])
        hline(img, sx, sy + 9, 10, rc[1])
        icon = from_ascii(SIGN_ICONS[sign], SIGN_PAL, 8)
        img.alpha_composite(icon, (sx + 1, sy + 1))
    outline(img)
    return img


SMOKE_TOP = 26


def smoke_frames(img, cx, n=FRAMES, top=SMOKE_TOP):
    """Cuadros de la casa con humo saliendo de la chimenea (el cuadro es 'top' px más alto)."""
    W, H = img.size
    rh = R("humo")
    frames = []
    for t in range(n):
        fr = canvas(W, H + top)
        fr.alpha_composite(img, (0, top))
        for p in range(4):
            age = ((t + p * n / 4) % n) / n
            y = top - 1 - age * (top + 1)
            x = cx + 7 * age ** 1.4 + 0.8 * math.sin(age * 6 + p)
            r = 2.4 + 4.2 * age
            for yy in range(int(y - r) - 1, int(y + r) + 2):
                for xx in range(int(x - r) - 1, int(x + r) + 2):
                    if not (0 <= xx < W and 0 <= yy < top + 2):
                        continue
                    nx, ny = (xx + 0.5 - x) / r, (yy + 0.5 - y) / r
                    d = nx * nx + ny * ny
                    if d > 1:
                        continue
                    # se desvanece con la edad: tramado cada vez más ralo
                    if (bayer(xx, yy) + 0.5) / 16 < (age - 0.55) * 2.2 + max(0.0, d - 0.75) * 2 * age:
                        continue
                    v = 0.75 - 0.35 * nx - 0.35 * ny - 0.35 * age
                    if fr.getpixel((xx, yy))[3] and yy >= top:
                        continue
                    fr.putpixel((xx, yy), rh[band(v, 5, xx, yy)])
        frames.append(fr)
    return frames


def tavern():
    return building(112, 84, "roof_o", windows=4, chimney=True, sign="mug", roof_h=44)


ANIMATED = {
    "tree": lambda t: tree_frame(1, t), "tree2": lambda t: tree_frame(8, t), "pine": lambda t: pine_frame(2, t),
    "bush": bush_frame, "flowers": flowers_frame, "lamp": lamp_frame, "well": well_frame,
}


def build():
    objs = {
        "rock": rock(), "stump": stump(),
        "fence_h": fence_h(), "fence_v": fence_v(), "signpost": signpost(),
        "barrel": barrel(), "crate": crate(), "log": log(),
        "house_store": building(72, 68, "roof_r", sign="bag", seed=1),
        "house_mage": building(64, 76, "roof_p", sign="star", roof_h=44, seed=3),
        "house_rogue": building(64, 64, "roof_g", wall="wood", sign="dagger", windows=0, seed=4, beams=False),
        "house_home": building(64, 60, "roof_b", seed=5),
        "house_home2": building(64, 60, "roof_r", seed=6),
    }
    for name, img in objs.items():
        save(img, f"objects/{name}.png")
    for name, fn in ANIMATED.items():
        frames = [fn(t) for t in range(FRAMES)]
        save(frames[0], f"objects/{name}.png")
        save(sheet(frames, FRAMES), f"objects/{name}_anim.png")
    for name, img, cx in (("house_tavern", tavern(), 112 - 14.5),
                          ("house_smithy", building(80, 68, "roof_g", wall="stone", chimney=True, sign="anvil", seed=2, beams=False), 80 - 14.5)):
        save(img, f"objects/{name}.png")
        save(sheet(smoke_frames(img, cx), FRAMES), f"objects/{name}_anim.png")


if __name__ == "__main__":
    build()
    print("objects ok")
