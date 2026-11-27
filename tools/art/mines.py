"""Paso del Cuervo (pueblo de montaña) y Minas de Hierroviejo: objetos, enemigos,
jefe (Capataz Brunn), fondo de combate, materiales e íconos de equipo nuevo."""
from lib import *
import math
from lib import _hash01
from objects import building, pine, rock, pine_frame, smoke_frames, FRAMES, R, wv, shadow, grain, cyl, OUT_C
from enemigos import Field, cap, supell, sel_outline
import items as it

# ---------- utilidades ----------
def snow_cap(img, rows=5):
    """Nieve sobre el techo: tiñe de blanco las primeras filas opacas de cada columna."""
    w, h = img.size
    for x in range(w):
        seen = 0
        for y in range(h):
            c = img.getpixel((x, y))
            if c[3] == 0:
                continue
            if c == P["outline"] and seen == 0:
                continue
            if seen < rows - (x * 7 % 3):
                img.putpixel((x, y), P["snow"] if seen < rows - 2 else P["snow_d"])
            seen += 1
            if seen >= rows:
                break
    return img

# ---------- Paso del Cuervo ----------
# Los que se mueven dejan además objects/<nombre>_anim.png (ver objects.py y PropAnimator.gd).
def house(width, height, roof, wall, sign=None, windows=2, chimney=False, roof_h=None, beams=False, seed=0):
    return snow_cap(building(width, height, roof, wall=wall, sign=sign, windows=windows, chimney=chimney, roof_h=roof_h, beams=beams, seed=seed))


def add_snow(img):
    """Nieve sobre cada borde de arriba (ramas, piedras): blanco arriba y celeste abajo."""
    src = img.copy()
    w, h = img.size
    rn = R("nieve")
    for y in range(1, h - 6):
        for x in range(w):
            c = src.getpixel((x, y))
            above = src.getpixel((x, y - 1))
            if c[3] > 200 and c != OUT_C and (above[3] < 200 or above == OUT_C):
                img.putpixel((x, y), rn[2] if x % 5 else rn[3])
                if y + 1 < h and src.getpixel((x, y + 1)) not in (OUT_C,) and src.getpixel((x, y + 1))[3] > 200:
                    img.putpixel((x, y + 1), rn[1])
    return img


def pine_snow_frame(t=0, n=FRAMES, seed=4):
    return add_snow(pine_frame(seed, t, n))


def pine_snow(seed=4):
    return pine_snow_frame(0, seed=seed)


def _rock_field(f, shape, part, seed, k=1.0):
    def sh(nx, ny, d, x, y):
        # facetas: la cara de arriba clara, el costado derecho oscuro
        facet = math.floor((nx * 2.2 + ny * 1.4 + _hash01(int(x / 4), int(y / 4), seed) * 0.8))
        return 0.55 - 0.32 * nx - 0.42 * ny + 0.05 * facet * k + grain(x, y, seed, 1.5, 0.1)
    f.paint(shape, part, sh)


def boulder():
    f = Field(26, 20)
    _rock_field(f, supell(13, 12, 11, 7.5, 2.3), "s", 31)
    _rock_field(f, supell(19, 14.5, 5, 4, 2.2), "s", 32)
    img = f.resolve({"s": R("piedra")})
    for (x, y) in ((12, 11), (13, 12), (13, 13), (14, 14)):
        px(img, x, y, R("piedra")[1])
    add_snow(img)
    sel_outline(img, OUT_C, R("piedra")[1])
    shadow(img, 13, 19, 11, 1)
    return img


def cliff(seed=0):
    """Pared de roca de 32x48 para el borde norte de la montaña. Los costados empalman
    con el bloque de al lado (el ruido se repite cada 32 px)."""
    W, H = 32, 48
    img = canvas(W, H)
    rp = R("piedra")
    for x in range(W):
        top = 4 + int(3 * abs(((x + seed * 5) % 16) - 8) / 8)
        for y in range(top, H):
            # estratos inclinados y grietas verticales
            u = (x + 32) / W
            strata = math.sin((y + 0.35 * x) * 0.55 + seed) * 0.5 + 0.5
            crack = _hash01(x // 5 % 7, 0, seed + 9)
            v = 0.62 - 0.35 * (y - top) / (H - top) + 0.18 * strata + (_hash01(x // 4 % 8, y // 3, 300 + seed) - 0.5) * 0.2
            if (y + x // 3) % 7 == 0:
                v -= 0.25
            if x % 8 == int(crack * 8) and y > top + 6:
                v -= 0.35
            if y >= H - 3:
                v -= 0.2
            img.putpixel((x, y), rp[band(v, 6, x, y, 0.2)])
        rn = R("nieve")
        for y in range(top, top + 4):
            img.putpixel((x, y), rn[3] if y == top else (rn[2] if y < top + 3 else rn[1]))
        # carámbanos que cuelgan de la nieve
        if (x * 7 + seed) % 9 == 0:
            for j in range(1, 1 + (x + seed) % 3 + 1):
                img.putpixel((x, top + 3 + j), R("cristal")[3] if j == 1 else R("cristal")[2])
    outline(img)
    return img


def mine_entrance():
    """Boca de la mina: roca nevada con el túnel apuntalado, cartel y rieles. 80x64."""
    W, H = 80, 64
    img = canvas(W, H)
    rp = R("piedra")
    for x in range(W):
        top = 8 + int(4 * abs(((x + 3) % 20) - 10) / 10) + max(0, 6 - min(x, W - 1 - x)) * 2
        for y in range(top, H):
            nx = (x - 40) / 40
            v = 0.5 - 0.3 * nx - 0.2 * (y - top) / (H - top) + (_hash01(x // 3, y // 3, 77) - 0.5) * 0.22
            if (y + x // 4) % 6 == 0:
                v -= 0.2
            img.putpixel((x, y), rp[band(v, 6, x, y, 0.2)])
        rn = R("nieve")
        for y in range(top, top + 3):
            img.putpixel((x, y), rn[3] if y == top else rn[2])
    # túnel: negro al fondo, se aclara hacia la boca
    rcu = R("cueva")
    for y in range(28, H):
        for x in range(26, 54):
            if y > 34 or (x - 40) ** 2 / 196 + (y - 34) ** 2 / 36 <= 1:
                rim = min(x - 26, 53 - x)
                c = P["chasm"]
                if rim < 2:
                    c = rcu[2] if rim == 0 else rcu[1]
                elif y > 54:
                    c = rcu[0]
                img.putpixel((x, y), c)
    # marco de madera
    rc = R("corteza")
    for x0 in (23, 53):
        for y in range(29, H):
            for i in range(4):
                img.putpixel((x0 + i, y), rc[(4, 3, 3, 1)[i]])
    for y in range(26, 31):
        for x in range(21, 59):
            img.putpixel((x, y), rc[(5, 4, 3, 3, 1)[y - 26]])
    for x in (25, 55):
        img.putpixel((x, 28), R("hierro")[3])
    # cartel con un pico
    for y in range(16, 24):
        for x in range(32, 48):
            img.putpixel((x, y), rc[4] if y < 18 else (rc[3] if y < 23 else rc[1]))
    for (x, y) in ((36, 18), (37, 18), (38, 18), (39, 18), (40, 18), (41, 18), (43, 19), (35, 19), (38, 19), (38, 20), (38, 21)):
        img.putpixel((x, y), R("hierro")[1])
    vline(img, 34, 24, 3, rc[2]); vline(img, 45, 24, 3, rc[2])
    # rieles saliendo
    for y in range(50, H):
        for xr in (35, 44):
            img.putpixel((xr, y), R("hierro")[4]); img.putpixel((xr + 1, y), R("hierro")[2])
        if y % 3 == 0:
            hline(img, 33, y, 15, rc[2])
            hline(img, 35, y, 2, R("hierro")[4]); hline(img, 44, y, 2, R("hierro")[4])
    outline(img)
    return img


def tent_frame(t=0, n=FRAMES):
    """Carpa de lona con una banderita que flamea."""
    W, H = 40, 30
    img = canvas(W, H)
    rl = R("lona")
    for y in range(4, 28):
        half = (y - 4) * 0.8 + 1
        for x in range(W):
            dx = x + 0.5 - 20
            if abs(dx) > half:
                continue
            u = dx / half
            v = 0.8 - 0.25 * (y - 4) / 24 if u < 0 else 0.42 - 0.12 * u
            if abs(math.sin((dx / half) * 7)) < 0.18 and y > 8:
                v -= 0.2
            img.putpixel((x, y), rl[band(v, 4, x, y, 0.2)])
    # entrada abierta
    for y in range(13, 28):
        half = (y - 13) * 0.38
        for x in range(W):
            dx = x + 0.5 - 20.5
            if abs(dx) <= half + 0.5:
                img.putpixel((x, y), R("cueva")[1] if abs(dx) < half - 0.5 else rl[0])
    # costura y estacas
    hline(img, 2, 27, 36, rl[0])
    for (x, y) in ((1, 27), (38, 27)):
        img.putpixel((x, y), R("corteza")[2])
    vline(img, 20, 0, 5, R("corteza")[3])
    # bandera
    for i in range(6):
        for j in range(3):
            yy = j + int(round(0.8 * wv(t, n, 1, -i * 0.9) * (i / 5)))
            if 0 <= yy < 5:
                img.putpixel((21 + i, yy), P["red_l"] if j == 0 else (P["red"] if j == 1 else P["red_d"]))
    outline(img)
    shadow(img, 20, 28.5, 19, 1.2)
    return img


def tent():
    return tent_frame(0)


def campfire_frame(t=0, n=FRAMES, top=8):
    """Fogata: llamas que bailan, chispas que suben y un ronda de piedras."""
    W, H = 18, 16
    base = canvas(W, H)
    rc, rp, rf = R("corteza"), R("piedra"), R("fuego")
    # leños cruzados
    for i in range(7):
        px(base, 4 + i, 12 - i // 3, rc[3] if i < 5 else rc[5]); px(base, 4 + i, 13 - i // 3, rc[1])
        px(base, 13 - i, 12 - i // 3, rc[2] if i < 5 else rc[5]); px(base, 13 - i, 13 - i // 3, rc[1])
    # piedras
    for (x, y) in ((2, 13), (5, 14), (9, 14), (12, 14), (15, 13)):
        rect(base, x, y, 2, 2, rp[3]); px(base, x, y, rp[5]); px(base, x + 1, y + 1, rp[1])
    fr = canvas(W, H + top)
    # llamas: campo de calor que sube y se mueve en el tiempo
    for y in range(0, H + top):
        for x in range(W):
            yy = y - top
            u = (12 - yy) / 11  # 0 en la base, 1 arriba
            if u < 0 or u > 1.3:
                continue
            sway = 1.2 * math.sin(math.tau * t / n + u * 3) * u
            dx = (x + 0.5 - 9 - sway)
            width = 4.2 * max(0.0, 1 - u) ** 0.8 + 0.3
            lick = 0.6 * math.sin(math.tau * (t / n) * 2 + x * 1.3) * u
            heat = 1 - abs(dx) / width - u * 0.55 + lick * 0.3
            if heat <= 0:
                continue
            v = min(1.0, heat * 1.3)
            fr.putpixel((x, y), rf[band(v, 5, x, y, 0.25)])
    lay = canvas(W, H + top)
    lay.alpha_composite(base, (0, top))
    # la llama tapa la parte de atrás de los leños
    for y in range(H + top):
        for x in range(W):
            c = fr.getpixel((x, y))
            if c[3] and (y - top < 11 or lay.getpixel((x, y))[3] == 0):
                lay.putpixel((x, y), c)
    sel_outline(lay, OUT_C)
    # chispas (sin contorno)
    for p in range(3):
        age = ((t + p * n / 3) % n) / n
        x = int(7 + p * 2 + 2 * math.sin(age * 7 + p * 2))
        y = int(top + 2 - age * (top + 2))
        if age < 0.9 and 0 <= y:
            lay.putpixel((x, y), rf[4] if age < 0.4 else rf[2])
    shadow(lay, 9, top + 15, 8, 0.8)
    return lay


def campfire():
    return campfire_frame(0).crop((0, 8, 18, 24))


# ---------- Minas de Hierroviejo ----------
def cave_wall(seed=0):
    """Columna de roca de 32x40 para los bordes de la cueva, con vetas de cristal."""
    W, H = 32, 40
    f = Field(W, H)
    def shape(x, y):
        bulge = 2.5 * abs(((y + seed * 7) % 14) - 7) / 7 + 1.2 * math.sin(y * 0.5 + seed)
        x0, x1 = 1 + bulge, 31 - bulge
        inside = x0 <= x <= x1
        nx = (x - 16) / ((x1 - x0) / 2)
        return inside, nx, 0, nx * nx
    def sh(nx, ny, d, x, y):
        blk = _hash01(int(x / 5), int(y / 4 + (x // 5) * 0.5), 400 + seed)
        v = 0.6 - 0.4 * nx + (blk - 0.5) * 0.35 - 0.12 * (y / H)
        if (y + (x // 5) * 2) % 8 < 1:
            v -= 0.25
        return v
    f.paint(shape, "c", sh)
    img = f.resolve({"c": R("cueva")})
    rng = noise_rng(400 + seed)
    rcr = R("cristal")
    for _ in range(3):
        x = rng.randrange(7, 24); y = rng.randrange(6, 34)
        px(img, x, y, rcr[1]); px(img, x + 1, y - 1, rcr[2]); px(img, x + 1, y, rcr[1]); px(img, x + 2, y - 2, rcr[3])
    outline(img)
    return img


def stalagmite():
    W, H = 14, 24
    f = Field(W, H)
    def shape(x, y):
        u = (y - 1.5) / 22
        if u < 0:
            return False, 0, 0, 2
        half = 0.4 + 5.6 * u ** 1.3
        nx = (x - 7) / half
        return abs(nx) <= 1, nx, 0, nx * nx
    f.paint(shape, "c", lambda nx, ny, d, x, y: 0.62 - 0.45 * nx + (0.15 if int(y) % 5 == 0 else 0) - 0.15 * y / H)
    img = f.resolve({"c": R("cueva")})
    px(img, 6, 3, R("cueva")[5])
    sel_outline(img, OUT_C, R("cueva")[0])
    shadow(img, 7, 23, 6, 0.9)
    return img


CRYSTALS = ((4.5, 12, 1.8, -0.25), (9.5, 17, 2.3, 0.0), (14, 10, 1.8, 0.3))


def crystal_frame(t=0, n=FRAMES):
    """Racimo de cristales con facetas; un destello recorre cada uno."""
    W, H = 18, 20
    img = canvas(W, H)
    rc = R("cristal")
    for i, (cx, h, w, lean) in enumerate(CRYSTALS):
        for y in range(H - h, H):
            u = (y - (H - h)) / h
            mid = cx + lean * (H - y) * 0.6
            half = w if u > 0.22 else w * u / 0.22
            for x in range(W):
                dx = x + 0.5 - mid
                if abs(dx) > half + 0.3:
                    continue
                c = rc[3] if dx < -half * 0.35 else (rc[2] if dx < half * 0.3 else rc[1])
                if u < 0.22 and dx > 0:
                    c = rc[1]
                # destello que baja por la arista
                glint = (t * 3 + i * 7) % (n * 2)
                if abs((y - (H - h)) - glint) < 1 and dx < 0:
                    c = rc[4]
                img.putpixel((x, y), c)
    sel_outline(img, OUT_C)
    for (x, y) in ((9, 19), (4, 19), (14, 19)):
        px(img, x, y, rc[0])
    shadow(img, 9, 19.5, 8, 0.6)
    if t % n in (2, 3):
        px(img, 8, 2 + (t % n) - 2, rc[4])
    return img


def crystal():
    return crystal_frame(0)


def ore_rock():
    f = Field(20, 15)
    _rock_field(f, supell(10, 9, 9, 5.5, 2.2), "s", 51)
    img = f.resolve({"s": R("cueva")})
    for (x, y) in ((6, 7), (12, 10), (14, 6), (9, 11)):
        px(img, x, y, P["gold"]); px(img, x + 1, y, P["gold_l"]); px(img, x, y + 1, P["gold_d"])
    sel_outline(img, OUT_C, R("cueva")[0])
    shadow(img, 10, 14.3, 8, 0.8)
    return img


def mine_cart():
    W, H = 26, 20
    img = canvas(W, H)
    rh = R("hierro")
    for y in range(4, 14):
        inset = (y - 4) // 4
        for x in range(2 + inset, 24 - inset):
            v = 0.7 - 0.45 * (x - 2) / 22 - 0.1 * (y - 4) / 10
            if (x - 2) % 7 == 0:
                v += 0.2
            c = rh[band(v, 5, x, y, 0.2)]
            if y in (6, 11):
                c = rh[1]
            img.putpixel((x, y), c)
    hline(img, 2, 4, 22, rh[4])
    # carga de mineral
    for (x, y) in ((6, 3), (10, 2), (15, 3), (19, 2), (13, 3)):
        for yy in range(y - 2, y + 2):
            for xx in range(x - 3, x + 3):
                if 0 <= xx < W and 0 <= yy < H and ((xx - x) / 2.6) ** 2 + ((yy - y) / 1.7) ** 2 <= 1:
                    img.putpixel((xx, yy), R("cueva")[4] if yy < y else R("cueva")[2])
        px(img, x, y - 1, P["gold"]); px(img, x + 1, y - 1, P["gold_l"])
    for cx in (7, 19):
        for yy in range(13, 20):
            for xx in range(cx - 3, cx + 4):
                d = ((xx - cx) ** 2 + (yy - 16) ** 2) ** 0.5
                if d <= 3.2:
                    img.putpixel((xx, yy), rh[0] if d > 2.3 else (rh[3] if d < 1 else rh[1]))
    outline(img)
    shadow(img, 13, 19.5, 12, 0.6)
    return img


def support_beam():
    W, H = 36, 40
    img = canvas(W, H)
    rc = R("corteza")
    def post(x0):
        for y in range(6, H):
            for i in range(5):
                c = rc[(4, 3, 3, 2, 1)[i]]
                if (y * 3 + i * 5) % 17 == 0:
                    c = rc[1]
                img.putpixel((x0 + i, y), c)
    post(2); post(29)
    for y in range(2, 8):
        for x in range(W):
            c = rc[(5, 4, 3, 3, 2, 1)[y - 2]]
            if (x * 5 + y) % 19 == 0 and 3 < y < 7:
                c = rc[1]
            img.putpixel((x, y), c)
    # cuñas y clavos
    for x0 in (7, 25):
        for i in range(4):
            hline(img, x0 + (0 if x0 < 20 else 3 - i), 8 + i, i + 1 if x0 < 20 else i + 1, rc[3])
    for x in (4, 31):
        px(img, x, 4, R("hierro")[4]); px(img, x, 5, R("hierro")[1])
    outline(img)
    return img


def lantern_frame(t=0, n=FRAMES):
    """Farol de mina colgado que titila."""
    img = canvas(10, 18)
    rh, rl = R("hierro"), R("lamp")
    vline(img, 5, 0, 4, rh[2])
    rect(img, 3, 3, 5, 1, rh[3])
    lvl = (3, 4, 4, 3, 2, 4, 3, 4)[t % 8]
    for y in range(5, 12):
        for x in range(3, 8):
            d = math.sqrt(((x + 0.5 - 5.5) * 1.2) ** 2 + (y + 0.5 - 8.8) ** 2)
            v = (0.35 + 0.65 * lvl / 4) * (1.3 - d / 3.6)
            img.putpixel((x, y), rl[max(0, min(4, band(v, 5, x, y)))])
    rect(img, 2, 4, 7, 1, rh[1]); rect(img, 2, 12, 7, 2, rh[1]); hline(img, 2, 12, 7, rh[3])
    vline(img, 2, 5, 7, rh[2]); vline(img, 8, 5, 7, rh[0])
    outline(img)
    if lvl == 4:
        for (x, y) in ((0, 7), (9, 7), (0, 9), (9, 9)):
            px(img, x, y, rl[1])
    return img


def lantern():
    return lantern_frame(0)


def chains():
    """Grilletes en la pared, donde estaban los mineros presos."""
    img = canvas(20, 22)
    rh = R("hierro")
    for x in (5, 14):
        rect(img, x - 1, 0, 4, 2, rh[1]); px(img, x, 0, rh[3])
        for i, y in enumerate(range(2, 14, 2)):
            if i % 2:
                rect(img, x, y, 2, 2, rh[3]); px(img, x + 1, y + 1, rh[1])
            else:
                px(img, x, y, rh[4]); px(img, x + 1, y, rh[2]); px(img, x, y + 1, rh[2]); px(img, x + 1, y + 1, rh[1])
        for yy in range(14, 21):
            for xx in range(x - 3, x + 5):
                d = math.sqrt(((xx + 0.5 - x - 1) / 3.2) ** 2 + ((yy + 0.5 - 17.5) / 2.8) ** 2)
                if 0.55 <= d <= 1:
                    img.putpixel((xx, yy), rh[4] if yy < 16 and xx <= x else (rh[2] if yy < 19 else rh[1]))
    outline(img)
    return img


# ---------- enemigos (hojas de 2 cuadros) ----------
# ---------- materiales ----------
def mat_ala_murcielago():
    img = canvas(16, 16)
    for i in range(12):
        for j in range(5 - i // 3):
            px(img, 2 + i, 5 + i // 3 + j, P["purple_d"] if j else P["roof_p_d"])
    return outline(img)

def mat_nucleo():
    img = canvas(16, 16)
    rect(img, 3, 3, 10, 10, P["iron_d"])
    shade_ellipse(img, 8, 8, 3.5, 3.5, P["crystal"], P["crystal_l"], P["crystal_d"])
    return outline(img)

def mat_insignia():
    img = canvas(16, 16)
    shade_ellipse(img, 8, 8, 6, 6, P["pure"], P["white"], P["pure_d"])
    rect(img, 6, 5, 5, 2, P["pure_red"]); rect(img, 7, 7, 3, 2, P["pure_red"]); rect(img, 6, 10, 5, 1, P["pure_red"])
    return outline(img)

def mat_latigo():
    img = canvas(16, 16)
    rect(img, 2, 11, 4, 3, P["wood_dd"])
    pts = [(5, 10), (7, 8), (9, 7), (11, 7), (13, 5), (13, 3), (11, 2)]
    for (x, y) in pts:
        rect(img, x, y, 2, 2, P["brown_d"])
    return outline(img)

def potion_big(c):
    return it.potion(c, True)

ICONS = {
    "ala_murcielago": mat_ala_murcielago, "nucleo_golem": mat_nucleo, "insignia_casa_pura": mat_insignia,
    "latigo_brunn": mat_latigo,
    "espada_acero": lambda: it.sword(blade="iron", guard="pure_red", length=12),
    "baston_runico": lambda: it.staff("crystal", "wood_d", big=True),
    "dagas_cuervo": lambda: it.dagger(True),
    "mazo_brunn": lambda: it.axe(),
    "coraza_acero": lambda: it.chest("plate"),
    "capa_cuervo": lambda: it.chest("linen"),
    "tunica_runica": lambda: it.chest("arcane"),
    "yelmo_acero": lambda: it.helmet("fancy"),
    "grebas_acero": lambda: it.pants("silver"),
    "botas_montana": lambda: it.boots("old"),
    "escudo_acero": lambda: it.shield("iron"),
    "amuleto_carbon": lambda: it.ring("red", "iron"),
    "anillo_cuarzo": lambda: it.ring("crystal", "iron"),
    "colgante_cuervo": lambda: it.amulet("feather"),
    "pocion_grande": lambda: potion_big("red"),
    "eter": lambda: potion_big("blue"),
}

def build():
    objs = {
        "house_buhonero": house(64, 62, "roof_o", "wood", sign="bag", seed=13),
        "house_tadeo": house(64, 60, "roof_b", "stone", seed=14),
        "house_paso": house(64, 60, "roof_g", "wood", seed=15),
        "boulder": boulder(), "mine_entrance": mine_entrance(), "cliff": cliff(0), "cliff2": cliff(1),
        "cave_wall": cave_wall(0), "cave_wall2": cave_wall(3), "stalagmite": stalagmite(),
        "ore_rock": ore_rock(), "mine_cart": mine_cart(), "support_beam": support_beam(), "chains": chains(),
    }
    for name, img in objs.items():
        save(img, f"objects/{name}.png")
    anim = {"pine_snow": pine_snow_frame, "tent": tent_frame, "campfire": campfire_frame,
            "crystal": crystal_frame, "lantern": lantern_frame}
    stills = {"campfire": campfire}
    for name, fn in anim.items():
        frames = [fn(t) for t in range(FRAMES)]
        save(stills[name]() if name in stills else frames[0], f"objects/{name}.png")
        save(sheet(frames, FRAMES), f"objects/{name}_anim.png")
    for name, img in (("house_posada", house(104, 80, "roof_g", "stone", sign="mug", windows=4, chimney=True, roof_h=42, seed=11)),
                      ("house_fragua", house(80, 70, "roof_r", "stone", sign="anvil", chimney=True, seed=12))):
        save(img, f"objects/{name}.png")
        save(sheet(smoke_frames(img, img.width - 14.5), FRAMES), f"objects/{name}_anim.png")
    for name, fn in ICONS.items():
        save(fn(), f"items/{name}.png")

if __name__ == "__main__":
    build()
    print("mines ok")
