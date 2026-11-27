"""Archivo del Astro, Barrios de la Niebla y Ciudadela Altalinaje: objetos, enemigos,
jefes (Archivista, Selene, Varek), NPCs, fondos de combate, íconos e imágenes de los finales."""
import math
from lib import *
from lib import _hash01
from objects import building, smoke_frames, FRAMES, R, wv, shadow, cyl, OUT_C
from enemigos import Field, ell, cap, supell, sel_outline
import items as it

# =============================================================== objetos
# Los que se mueven dejan además objects/<nombre>_anim.png (ver objects.py y PropAnimator.gd).
def candle_flame(img, x, y, t, k=0):
    """Llamita de vela de 1x3 que titila (x, y es la punta de la mecha)."""
    rf = R("fuego")
    h = (3, 2, 3, 3, 2, 3, 3, 2)[(t + k * 3) % 8]
    lean = (0, 0, 1, 0, 0, -1, 0, 0)[(t + k * 5) % 8]
    for j in range(h):
        c = rf[4] if j == 0 else (rf[3] if j == 1 else rf[2])
        px(img, x + (lean if j == h - 1 else 0), y - j, c)


def fire(img, cx, base_y, width, height, t, n=FRAMES, seed=0):
    """Fuego de brasero: campo de calor que sube y baila."""
    rf = R("fuego")
    for y in range(int(base_y - height * 1.3), int(base_y) + 1):
        for x in range(int(cx - width - 2), int(cx + width + 3)):
            if not (0 <= x < img.width and 0 <= y < img.height):
                continue
            u = (base_y - y) / height
            if u < 0 or u > 1.3:
                continue
            sway = 1.0 * math.sin(math.tau * t / n + u * 3 + seed) * u
            dx = x + 0.5 - cx - sway
            w = width * max(0.0, 1 - u) ** 0.8 + 0.3
            lick = 0.6 * math.sin(math.tau * (t / n) * 2 + x * 1.3 + seed) * u
            heat = 1 - abs(dx) / w - u * 0.55 + lick * 0.3
            if heat > 0:
                img.putpixel((x, y), rf[band(min(1.0, heat * 1.3), 5, x, y, 0.25)])


def bookshelf(seed=0):
    W, H = 32, 44
    img = canvas(W, H)
    rng = noise_rng(600 + seed)
    rc = R("corteza")
    # mueble
    for y in range(H):
        for x in range(W):
            v = 0.5 - 0.3 * x / W
            px(img, x, y, rc[band(v, 6, x, y, 0.2)])
    for y in range(0, 3):
        hline(img, 0, y, W, rc[(5, 4, 2)[y]])
    for x in range(2):
        vline(img, x, 3, H - 3, rc[4 - x])
        vline(img, W - 1 - x, 3, H - 3, rc[1 + x])
    cols = (("alfombra", 2), ("astral", 2), ("caldo", 1), ("hongo", 1), ("tejas_o", 1), ("tejas_b", 1), ("seco", 3))
    for row in range(4):
        y0 = 5 + row * 10
        rect(img, 2, y0, W - 4, 8, rc[0])
        x = 3
        while x < W - 4:
            w = rng.choice((2, 2, 3, 3))
            h = rng.choice((6, 7, 7, 8))
            if rng.random() < 0.12 and x < W - 9:
                # libro tumbado
                name, k = cols[rng.randrange(len(cols))]
                r = R(name)
                for i in range(2):
                    hline(img, x, y0 + 6 + i, 5, r[k + 1 - i])
                px(img, x + 4, y0 + 6, P["gold"])
                x += 6
                continue
            name, k = cols[rng.randrange(len(cols))]
            r = R(name)
            lean = 1 if rng.random() < 0.1 else 0
            for i in range(w):
                for j in range(h):
                    yy = y0 + 8 - h + j
                    c = r[min(len(r) - 1, k + 1)] if i == 0 else (r[k] if i < w - 1 else r[max(0, k - 1)])
                    px(img, min(W - 4, x + i + (lean if j < h // 2 else 0)), yy, c)
                if rng.random() < 0.35:
                    px(img, x + i, y0 + 8 - h + 2, P["gold"])
            x += w
        hline(img, 1, y0 + 8, W - 2, rc[4]); hline(img, 1, y0 + 9, W - 2, rc[2])
    outline(img)
    return img


def reading_desk_frame(t=0, n=FRAMES):
    W, H = 28, 22
    img = canvas(W, H)
    rc = R("corteza")
    # tablero y patas
    for y in range(8, 12):
        for x in range(1, 27):
            px(img, x, y, rc[(5, 4, 3, 1)[y - 8]])
    for x0 in (3, 22):
        for y in range(12, 21):
            px(img, x0, y, rc[3]); px(img, x0 + 1, y, rc[2]); px(img, x0 + 2, y, rc[1])
    hline(img, 4, 17, 20, rc[1])
    # libro abierto con renglones
    for y in range(3, 9):
        for x in range(6, 20):
            c = P["cream"] if x < 13 else P["wall_d"]
            if y == 3 and x in (6, 19):
                continue
            px(img, x, y, c)
    vline(img, 13, 3, 6, R("lona")[0])
    for y in (4, 6):
        hline(img, 7, y, 5, R("piedra")[2]); hline(img, 14, y, 5, R("piedra")[2])
    hline(img, 6, 8, 14, R("alfombra")[1])
    # vela
    rect(img, 22, 4, 2, 5, P["white"]); px(img, 23, 4, P["cream"]); px(img, 22, 8, P["cream"])
    px(img, 22, 3, P["outline"])
    outline(img)
    candle_flame(img, 22, 2, t)
    shadow(img, 14, 21, 13, 0.9)
    return img


def reading_desk():
    return reading_desk_frame(0)


def candelabra_frame(t=0, n=FRAMES):
    W, H = 14, 26
    img = canvas(W, H)
    ro = R("oro")
    for y in range(8, 23):
        px(img, 7, y, ro[2]); px(img, 6, y, ro[3])
    for y in (12, 16):
        hline(img, 5, y, 4, ro[1])
    for y in range(22, 26):
        w = (y - 21) * 2 + 1
        for x in range(7 - w // 2 - 1, 7 + w // 2 + 1):
            px(img, x, y, ro[3] if x < 7 else ro[1])
    # brazos curvos
    for i in range(6):
        y = 9 - (1 if i in (0, 5) else 0)
        px(img, 1 + i, 9 + (1 if 1 <= i <= 4 else 0), ro[2])
        px(img, 7 + i, 9 + (1 if 1 <= i <= 4 else 0), ro[2])
    for x in (1, 7, 12):
        hline(img, x - 1, 8, 3, ro[3])
        rect(img, x, 4, 1, 4, P["white"]); px(img, x - 1 if x > 1 else x + 1, 5, P["cream"]) if False else None
        px(img, x, 3, P["outline"])
    outline(img)
    for k, x in enumerate((1, 7, 12)):
        candle_flame(img, x, 2, t, k)
    shadow(img, 7, 25.5, 5, 0.6)
    return img


def candelabra():
    return candelabra_frame(0)


def astral_globe_frame(t=0, n=FRAMES):
    """Globo celeste: las estrellas giran y el aro dorado lo cruza."""
    W, H = 22, 28
    f = Field(W, H)
    f.paint(ell(11, 10, 8, 8), "a", lambda nx, ny, d, x, y: 0.6 - 0.35 * nx - 0.4 * ny - 0.2 * d)
    f.paint(cap(11, 18, 11, 24, 1.6, 2.2), "w", cyl)
    f.paint(supell(11, 25, 6, 1.8, 3), "w", cyl)
    img = f.resolve({"a": R("astral"), "w": R("corteza")})
    # estrellas en la esfera que giran con el tiempo
    rng = noise_rng(42)
    for i in range(9):
        lon = rng.random() * math.tau + math.tau * t / n * 0.25
        lat = (rng.random() - 0.5) * 2.6
        z = math.cos(lon) * math.cos(lat)
        if z <= 0.05:
            continue
        x = 11 + 7.2 * math.sin(lon) * math.cos(lat)
        y = 10 + 7.2 * math.sin(lat) * 0.95
        px(img, int(x), int(y), P["gold_l"] if z > 0.5 else P["gold"])
    # meridiano y eclíptica dorados
    for i in range(40):
        a = math.tau * i / 40
        x, y = 11 + 9 * math.cos(a), 10 + 3 * math.sin(a) - 2.5 * math.cos(a) * 0.5
        if 0 <= int(y) < H and (math.sin(a) > 0 or not (2 < x < 19)) :
            px(img, int(x), int(y), R("oro")[2] if math.sin(a) > 0 else R("oro")[1])
    sel_outline(img, OUT_C)
    shadow(img, 11, 27, 7, 0.8)
    return img


def astral_globe():
    return astral_globe_frame(0)


def column(color="marble"):
    """Columna estriada con capitel y basa."""
    W, H = 18, 44
    img = canvas(W, H)
    r = R("marmol") if color == "marble" else R("sillar")
    n = len(r)
    for y in range(4, 40):
        for x in range(3, 15):
            nx = (x + 0.5 - 9) / 6
            v = 0.62 - 0.45 * nx
            if (x - 3) % 3 == 2:
                v -= 0.25
            if (x - 3) % 3 == 0:
                v += 0.12
            px(img, x, y, r[band(v, n, x, y, 0.15)])
    for (y0, rows) in ((0, (0.95, 0.75, 0.6, 0.35)), (40, (0.85, 0.65, 0.45, 0.3))):
        for j, v0 in enumerate(rows):
            inset = 1 if (y0 == 0 and j == 3) or (y0 == 40 and j == 0) else 0
            for x in range(1 + inset, 17 - inset):
                v = v0 - 0.3 * (x - 1) / 16
                px(img, x, y0 + j, r[band(v, n, x, y0 + j, 0.15)])
    if color != "marble":
        for (x, y) in ((6, 15), (7, 16), (7, 17), (8, 18), (11, 28), (11, 29), (12, 30)):
            px(img, x, y, r[0])
    outline(img)
    return img


def statue_astro_frame(t=0, n=FRAMES):
    """Estatua del Astro: figura de túnica con una estrella entre las manos que destella."""
    W, H = 22, 40
    f = Field(W, H)
    rm = R("marmol")
    def robe(x, y):
        if not (11.5 <= y <= 32):
            return False, 0, 0, 2
        u = (y - 11.5) / 20.5
        half = 3.6 + 4.6 * u
        nx = (x - 11) / half
        return abs(nx) <= 1, nx, 0, nx * nx
    def robe_sh(nx, ny, d, x, y):
        fold = 0.15 * math.sin((x - 11) * 1.3 + (y - 12) * 0.08)
        return 0.62 - 0.4 * nx + fold - 0.12 * (y - 12) / 20
    f.paint(robe, "m", robe_sh)
    f.paint(ell(11, 7.5, 3.8, 4.4), "m", lambda nx, ny, d, x, y: 0.7 - 0.35 * nx - 0.35 * ny)
    f.paint(cap(7.5, 13, 10.5, 16, 1.5, 1.4), "m", lambda nx, ny, d, x, y: 0.75 - 0.3 * ny)
    f.paint(cap(14.5, 13, 11.5, 16, 1.5, 1.4), "m", lambda nx, ny, d, x, y: 0.5 - 0.3 * ny)
    img = f.resolve({"m": rm})
    # pedestal
    for y in range(32, 40):
        for x in range(2, 20):
            v = 0.7 - 0.4 * (x - 2) / 18 - (0.35 if y == 32 + 1 else 0) - (0.2 if y > 37 else 0)
            px(img, x, y, rm[band(v, 6, x, y, 0.15)])
    hline(img, 2, 32, 18, rm[5])
    # capucha y estrella
    hline(img, 8, 4, 6, rm[2]); px(img, 8, 5, rm[2])
    outline(img)
    ro = R("oro")
    for (x, y) in ((11, 14), (10, 15), (12, 15), (11, 16), (11, 13), (11, 15)):
        px(img, x, y, ro[3] if (x, y) != (11, 15) else ro[4])
    k = t % n
    if k in (0, 1):
        px(img, 11, 12 - k, ro[4]); px(img, 9 - k, 15, ro[3]); px(img, 13 + k, 15, ro[3]); px(img, 11, 17 + k, ro[3])
    shadow(img, 11, 39.5, 10, 0.7)
    return img


def statue_astro():
    return statue_astro_frame(0)


def row_house(roof, wall, seed):
    return building(64, 64, roof, wall=wall, windows=2, beams=True, seed=seed)


def refugio():
    return building(96, 72, "roof_g", wall="wood", sign="star", windows=4, chimney=True, roof_h=38, seed=21)


def clock_tower():
    """Torre del reloj de los Barrios: piedra, techo en punta, reloj y ventanita encendida."""
    W, H = 48, 104
    img = canvas(W, H)
    rs = R("sillar")
    for y in range(30, H):
        for x in range(6, 42):
            row = (y - 30) // 6
            off = 4 if row % 2 else 0
            v = 0.66 - 0.4 * (x - 6) / 36 + (_hash01((x + off) // 8, row, 91) - 0.5) * 0.22
            if (y - 30) % 6 == 5 or (x + off) % 8 == 0:
                v -= 0.28
            px(img, x, y, rs[band(v, 6, x, y, 0.15)])
    # cornisas
    for y0 in (30, 60):
        for x in range(4, 44):
            px(img, x, y0, rs[5]); px(img, x, y0 + 1, rs[3]); px(img, x, y0 + 2, rs[1])
    # techo en punta de pizarra
    rt = R("tejas_g")
    for y in range(0, 32):
        half = 2 + y * 22 / 32
        for x in range(W):
            dx = x + 0.5 - 24
            if abs(dx) > half:
                continue
            u = dx / half
            v = 0.75 - 0.45 * (u + 1) / 2 - (0.3 if y % 4 == 3 else 0) + (0.1 if y % 4 == 0 else 0)
            px(img, x, y, rt[band(v, 5, x, y, 0.15)])
    vline(img, 24, 0, 2, R("oro")[2]); px(img, 24, 0, R("oro")[3])
    # reloj
    ro = R("oro")
    for y in range(36, 57):
        for x in range(14, 35):
            d = math.hypot(x + 0.5 - 24.5, y + 0.5 - 46.5)
            if d <= 10:
                if d > 8.6:
                    c = ro[2] if (x + y) % 2 or x < 24 else ro[1]
                else:
                    c = P["cream"] if (x - 24) + (y - 46) * 0.3 < 3 else P["wall_d"]
                px(img, x, y, c)
    for i in range(12):
        a = math.tau * i / 12
        px(img, int(24.5 + 7 * math.sin(a)), int(46.5 - 7 * math.cos(a)), R("sillar")[1])
    vline(img, 24, 40, 7, P["outline"]); hline(img, 24, 46, 5, P["outline"])
    # ventana encendida y puerta
    rl = R("lamp")
    for y in range(66, 76):
        for x in range(21, 28):
            if y == 66 and x in (21, 27):
                continue
            px(img, x, y, rl[3] if y < 70 else rl[2])
    vline(img, 24, 66, 10, R("corteza")[1])
    rc = R("corteza")
    for y in range(84, H):
        for x in range(17, 31):
            if y == 84 and x in (17, 30):
                continue
            px(img, x, y, rc[1] if x in (17, 30) else (rc[3] if (x - 17) % 3 else rc[2]))
    px(img, 27, 94, P["gold"])
    outline(img)
    return img


def _masonry(img, x0, y0, x1, y1, r, bh, bw, seed):
    """Sillería: bloques escalonados con junta, cada uno con un tono propio. Se repite cada 16 px."""
    n = len(r)
    for y in range(y0, y1):
        row = (y - y0) // bh
        off = bw // 2 if row % 2 else 0
        for x in range(x0, x1):
            bx = ((x + off) // bw) % (16 // bw * 2)
            v = 0.58 + (_hash01(bx, row, seed) - 0.5) * 0.26
            if (y - y0) % bh == 0:
                v += 0.15
            if (y - y0) % bh == bh - 1 or (x + off) % bw == 0:
                v -= 0.3
            px(img, x, y, r[band(v, n, x, y, 0.05)])


def city_wall(seed=0):
    W, H = 32, 40
    img = canvas(W, H)
    rs = R("sillar")
    _masonry(img, 0, 6, W, H, rs, 6, 8, 800 + seed)
    # almenas
    for x in range(0, W, 8):
        for y in range(0, 6):
            for i in range(5):
                px(img, x + i, y, rs[5] if y == 0 else (rs[4] if i < 2 else rs[3]))
    for x in range(W):
        px(img, x, 6, rs[1])
    # musgo o hiedra en una
    if seed % 2:
        rm = R("musgo")
        for (x, y0, L) in ((5, 7, 9), (6, 7, 6), (22, 7, 12), (23, 7, 7)):
            for j in range(L):
                px(img, x + (j // 4) % 2, y0 + j, rm[4] if j % 3 else rm[2])
    outline(img)
    return img


def castle_wall(seed=0):
    W, H = 32, 44
    img = canvas(W, H)
    rs = R("sillar")
    _masonry(img, 0, 0, W, H, rs[:5], 8, 8, 700 + seed)
    if seed % 2 == 0:
        # tapiz de la Casa Pura
        ra = R("alfombra")
        for y in range(8, 26):
            for x in range(11, 21):
                if y > 22 and abs(x + 0.5 - 16) < (y - 22) * 1.6:
                    continue
                px(img, x, y, ra[3] if x < 13 else (ra[2] if x < 19 else ra[1]))
        hline(img, 10, 8, 12, R("oro")[2])
        for (x, y) in ((15, 12), (16, 12), (14, 13), (17, 13), (15, 14), (16, 14), (15, 15), (16, 15), (15, 16), (16, 16), (14, 17), (17, 17)):
            px(img, x, y, P["pure"])
    else:
        # antorcha apagada en la pared
        rh = R("hierro")
        rect(img, 15, 18, 3, 2, rh[2]); vline(img, 16, 12, 6, R("corteza")[2]); px(img, 16, 11, R("seco")[0])
    outline(img)
    return img


def banner_frame(t=0, n=FRAMES):
    """Estandarte de la Casa Pura colgado de una barra; flamea suave."""
    W, H = 20, 42
    img = canvas(W, H)
    ra, ro = R("alfombra"), R("oro")
    hline(img, 0, 1, W, ro[2]); hline(img, 0, 2, W, ro[1])
    px(img, 0, 1, ro[3]); px(img, W - 1, 1, ro[3])
    for y in range(3, 38):
        u = (y - 3) / 35
        w = 16 if y < 32 else 16 - (y - 32) * 2.4
        sh = 1.2 * u * wv(t, n, 1, u * 3)
        x0 = 10 - w / 2 + sh
        for x in range(W):
            if not (x0 <= x + 0.5 <= x0 + w):
                continue
            fx = (x + 0.5 - x0) / w
            ripple = math.sin(fx * 7 + math.tau * t / n) * 0.2 * u
            v = 0.6 - 0.25 * fx + ripple
            c = ra[band(v, 5, x, y, 0.06)]
            if fx < 0.1 or fx > 0.9:
                c = ro[1]
            px(img, x, y, c)
    # emblema
    sx = round(1.2 * 0.35 * wv(t, n, 1, 1.0))
    emb = [(x, y) for y in (12, 13, 14) for x in range(7, 13) if not (y == 14 and x in (7, 12))]
    emb += [(x, y) for y in range(15, 19) for x in (9, 10)] + [(x, 19) for x in range(7, 13)]
    for (x, y) in emb:
        px(img, x + sx, y, P["pure"] if y > 12 else P["white"])
    for x in range(W):
        if img.getpixel((x, 37))[3]:
            pass
    outline(img)
    return img


def banner():
    return banner_frame(0)


def brazier_frame(t=0, n=FRAMES, top=8):
    W, H = 18, 26
    img = canvas(W, H + top)
    rh = R("hierro")
    for y in range(12, 24):
        px(img, 8, y + top, rh[3]); px(img, 9, y + top, rh[1])
    for i in range(4):
        hline(img, 5 - i // 2, 22 + i + top, 8 + i, rh[2] if i < 2 else rh[0])
    # cuenco
    for y in range(8, 13):
        w = 14 - (y - 8) * 2
        for x in range(9 - w // 2, 9 + w // 2):
            v = 0.7 - 0.5 * (x - (9 - w // 2)) / max(1, w)
            px(img, x, y + top, rh[band(v, 5, x, y, 0.2)])
    hline(img, 2, 8 + top, 14, rh[4])
    for x in range(3, 15):
        px(img, x, 7 + top, P["red_d"] if x % 2 else R("seco")[1])
    sel_outline(img, OUT_C)
    fire(img, 9, 7 + top, 5, 9, t, n)
    # chispa
    age = (t % n) / n
    px(img, int(8 + 3 * math.sin(age * 6)), int(top - 2 - age * 5) % (top + 4), R("fuego")[4])
    shadow(img, 9, H + top - 0.5, 6, 0.7)
    return img


def brazier():
    return brazier_frame(0).crop((0, 8, 18, 34))


def throne():
    """Trono de Varek: respaldo de terciopelo, marco dorado y el cáliz roto tallado."""
    W, H = 44, 52
    img = canvas(W, H)
    ra, ro, rs = R("alfombra"), R("oro"), R("sillar")
    # gradas
    for y in range(42, 52):
        for x in range(2, 42):
            v = 0.6 - 0.35 * (x - 2) / 40 - (0.3 if (y - 42) % 5 == 4 else 0) + (0.2 if (y - 42) % 5 == 0 else 0)
            px(img, x, y, rs[band(v, 6, x, y, 0.15)])
    # respaldo
    for y in range(2, 40):
        for x in range(8, 36):
            fx = (x - 8) / 28
            v = 0.55 - 0.3 * fx - 0.15 * y / 40
            # capitoné
            if (x - 10) % 6 == 0 and (y - 6) % 6 == 0:
                v -= 0.35
            elif ((x - 10) % 6 in (1, 5)) and ((y - 6) % 6 in (1, 5)):
                v += 0.12
            px(img, x, y, ra[band(v, 5, x, y, 0.06)])
    # marco dorado y patas
    for x0 in (4, 36):
        for y in range(0, 52):
            for i in range(4):
                px(img, x0 + i, y, ro[(3, 2, 2, 1)[i]])
        for y in (0, 1):
            hline(img, x0 - 1, y, 6, ro[3])
    for y in range(36, 42):
        for x in range(4, 40):
            px(img, x, y, ro[3] if y == 36 else (ro[2] if y < 40 else ro[1]))
    # remates
    for (x, y) in ((5, 0), (21, 0), (37, 0)):
        rect(img, x, y, 3, 3, ro[3]); px(img, x + 1, y, ro[4])
    hline(img, 8, 2, 28, ro[2])
    # el cáliz roto tallado, con la grieta brillando
    for (x, y, w) in ((17, 12, 10), (18, 13, 8), (19, 14, 6), (21, 15, 2), (21, 16, 2), (21, 17, 2), (21, 18, 2), (19, 19, 6), (18, 20, 8)):
        hline(img, x, y, w, ro[2])
    hline(img, 17, 12, 10, ro[3])
    rg = R("grieta")
    for (x, y) in ((22, 12), (21, 13), (22, 14), (21, 15)):
        px(img, x, y, rg[2])
    outline(img)
    return img


def broken_altar_frame(t=0, n=FRAMES):
    """El altar donde estaba el Cáliz: piedra partida y la grieta que late."""
    W, H = 36, 30
    img = canvas(W, H)
    rs, ro, rg = R("sillar"), R("oro"), R("grieta")
    for y in range(16, 30):
        for x in range(2, 34):
            v = 0.62 - 0.35 * (x - 2) / 32 + (0.25 if y == 16 else 0) - (0.25 if y > 27 else 0)
            v += (_hash01(x // 6, (y - 16) // 5, 55) - 0.5) * 0.2
            if (y - 16) % 5 == 4:
                v -= 0.25
            px(img, x, y, rs[band(v, 6, x, y, 0.15)])
    # la losa partida en dos: grieta que baja por el medio
    pulse = 0.5 + 0.5 * wv(t, n)
    for y in range(16, 30):
        x = 17 + int(1.5 * math.sin(y * 0.9))
        px(img, x, y, rg[2 + round(pulse)]); px(img, x + 1, y, rg[1])
    # pedazos dorados del cáliz caídos
    for (x, y) in ((10, 11), (15, 7), (22, 9), (26, 12)):
        for k in range(3):
            hline(img, x - k, y + k, k * 2 + 1, ro[3] if k == 0 else (ro[2] if k < 2 else ro[1]))
    outline(img)
    # chispas rojas que suben de la grieta
    for p in range(4):
        age = ((t + p * 2) % n) / n
        x = int(8 + p * 6 + 1.5 * math.sin(age * 5 + p))
        y = int(15 - age * 14)
        if 0 <= y:
            px(img, x, y, rg[4] if age < 0.4 else rg[3] if age < 0.7 else rg[2])
    shadow(img, 18, 29.5, 16, 0.6)
    return img


def broken_altar():
    return broken_altar_frame(0)


# =============================================================== NPCs (se suman a chars.NPCS)
def extra_npcs():
    from chars import palette, add_apron, add_hood, add_beard, combine, add_long_hair, add_dress
    def ghost(img, view, dy=0):
        for y in range(img.height):
            for x in range(img.width):
                c = img.getpixel((x, y))
                if c[3] > 0:
                    g = (c[0] + c[1] + c[2]) // 3
                    img.putpixel((x, y), (min(255, g // 2 + 110), min(255, g // 2 + 150), min(255, g // 2 + 170), 175))
    return {
        "ozias": (palette(hair="stone_l", hair_d="stone", cloth="astral", cloth_d="astral_d", pants="astral_d", pants_d="outline"), combine(add_beard("stone_l"), ghost)),
        "mora": (palette(hair="purple_d", hair_d="roof_p_d", cloth="roof_o_d", cloth_d="brown_d", pants="brown_d", pants_d="wood_dd"),
                 combine(add_long_hair("purple_d", "roof_p_d"), add_dress("brown_d", "wood_dd"), add_apron("cream"))),
        # Sor Alba: toca blanca y hábito gris
        "alba": (palette(hair="stone_d", hair_d="roof_g_d", cloth="stone_d", cloth_d="roof_g_d", pants="roof_g_d", pants_d="outline"),
                 combine(add_hood("white", "stone_l"), add_dress("stone_d", "roof_g_d"))),
        "pip": (palette(hair="gold", hair_d="gold_d", cloth="red", cloth_d="red_d", pants="blue_d", pants_d="roof_b_d"), None),
    }

# =============================================================== íconos
ICONS = {
    "espada_runica": lambda: it.sword(blade="iron", guard="astral_l", length=12),
    "baston_estelar": lambda: it.staff("astral", "wood_d", big=True),
    "dagas_espectrales": lambda: it.dagger(True),
    "armadura_runica": lambda: it.chest("plate"),
    "tunica_estelar": lambda: it.chest("arcane"),
    "capa_sombra": lambda: it.chest("linen"),
    "corona_saber": lambda: it.helmet("fancy"),
    "anillo_estelar": lambda: it.ring("astral", "gold"),
    "hoja_bruma": lambda: it.sword(blade="iron", guard="canal_l", length=12, wide=True),
    "vara_lunar": lambda: it.staff("crystal", "iron_d", big=True),
    "estiletes_niebla": lambda: it.dagger(True),
    "coraza_plata": lambda: it.chest("plate"),
    "manto_niebla": lambda: it.chest("mail"),
    "toga_lunar": lambda: it.chest("arcane"),
    "yelmo_plata": lambda: it.helmet("iron"),
    "grebas_plata": lambda: it.pants("silver"),
    "botas_sigilo": lambda: it.boots("wind"),
    "escudo_plata": lambda: it.shield("iron"),
    "tomo_archivista": lambda: _tome(),
    "estoque_selene": lambda: it.sword(blade="iron", guard="gold", length=13),
    "pocion_suprema": lambda: _flask("red"),
    "eter_grande": lambda: _flask("blue"),
    "elixir_mayor": lambda: it.potion("gold", True),
    "pagina_astral": lambda: _page(),
    "placa_armadura": lambda: _plate(),
    "ectoplasma": lambda: _ecto(),
    "bolsa_robada": lambda: _bag(),
    "collar_puas": lambda: _collar(),
    "frasco_alquimia": lambda: it.potion("green", False),
    "colmillo_quimera": lambda: _fang(),
    "tonico_purificador": lambda: it.potion("green", False),
    "polvo_disipador": lambda: _dust(),
}

def _flask(c):
    """Poción grande: frasco ancho con aro dorado (la chica y la mediana usan items.potion)."""
    img = canvas(16, 16)
    rect(img, 6, 0, 4, 2, P["wood_l"]); rect(img, 6, 2, 4, 2, P["foam"])
    hline(img, 5, 4, 6, P["gold"])
    shade_ellipse(img, 8, 10, 6.6, 5.6, P[c], P[c + "_l"], P[c + "_d"])
    hline(img, 3, 9, 10, P["gold_d"])
    px(img, 5, 7, P["white"]); px(img, 6, 6, P["white"])
    px(img, 10, 12, P["gold_l"]); px(img, 7, 13, P["gold_l"]); px(img, 11, 7, P["gold_l"])
    return outline(img)

def _dust():
    """Polvo disipador: bolsita abierta con polvo brillante."""
    img = canvas(16, 16)
    shade_ellipse(img, 8, 11, 5, 3.6, P["cream"], P["white"], P["path_d"])
    rect(img, 6, 6, 4, 3, P["cream"]); hline(img, 5, 8, 6, P["purple_d"])
    for (x, y, c) in ((7, 3, "purple_l"), (10, 2, "white"), (5, 4, "purple"), (11, 5, "purple_l"), (8, 1, "white")):
        px(img, x, y, P[c])
    return outline(img)

def _tome():
    img = canvas(16, 16)
    rect(img, 3, 3, 10, 11, P["astral"]); rect(img, 3, 3, 2, 11, P["astral_d"])
    rect(img, 7, 6, 4, 4, P["gold"]); px(img, 8, 7, P["gold_l"])
    return outline(img)

def _page():
    img = canvas(16, 16)
    rect(img, 4, 2, 9, 12, P["cream"])
    for y in (4, 6, 8, 10):
        hline(img, 5, y, 6, P["stone_d"])
    px(img, 10, 11, P["astral_l"])
    return outline(img)

def _plate():
    img = canvas(16, 16)
    for y in range(3, 13):
        hline(img, 3 + (y % 3 == 0), y, 10, P["iron"] if y < 10 else P["iron_d"])
    px(img, 6, 6, P["astral_l"]); px(img, 10, 9, P["astral_l"])
    return outline(img)

def _ecto():
    img = canvas(16, 16)
    shade_ellipse(img, 8, 9, 5, 5, P["ghost"], (230, 250, 255, 220), P["ghost_d"])
    px(img, 6, 8, P["void"]); px(img, 10, 8, P["void"])
    return outline(img)

def _bag():
    img = canvas(16, 16)
    shade_ellipse(img, 8, 10, 5.5, 4.5, P["brown_l"], P["path_l"], P["brown"])
    rect(img, 6, 3, 4, 3, P["brown_l"]); hline(img, 5, 5, 6, P["gold_d"])
    px(img, 8, 10, P["gold"])
    return outline(img)

def _collar():
    img = canvas(16, 16)
    ellipse(img, 8, 8, 6, 5, P["brown_d"])
    for y in range(16):
        for x in range(16):
            if in_ellipse(x, y, 8, 8, 4, 3):
                img.putpixel((x, y), (0, 0, 0, 0))
    for (x, y) in ((2, 8), (14, 8), (8, 3), (8, 13), (4, 4), (12, 4)):
        px(img, x, y, P["iron_l"])
    return outline(img)

def _fang():
    img = canvas(16, 16)
    for i in range(12):
        hline(img, 5 + i // 4, 2 + i, max(1, 5 - i // 3), P["white"] if i < 9 else P["rift_glow"])
    return outline(img)

# =============================================================== build
def build():
    objs = {
        "bookshelf": bookshelf(0), "bookshelf2": bookshelf(5), "column": column(),
        "row_house": row_house("roof_g", "wood", 31), "row_house2": row_house("roof_b", "stone", 32), "row_house3": row_house("roof_p", "wall", 33),
        "clock_tower": clock_tower(), "city_wall": city_wall(0), "city_wall2": city_wall(1),
        "castle_wall": castle_wall(0), "castle_wall2": castle_wall(1), "pillar": column("cstone"), "throne": throne(),
    }
    for name, img in objs.items():
        save(img, f"objects/{name}.png")
    anim = {"reading_desk": reading_desk_frame, "candelabra": candelabra_frame, "astral_globe": astral_globe_frame,
            "statue_astro": statue_astro_frame, "banner": banner_frame, "brazier": brazier_frame, "broken_altar": broken_altar_frame}
    stills = {"brazier": brazier}
    for name, fn in anim.items():
        frames = [fn(t) for t in range(FRAMES)]
        save(stills[name]() if name in stills else frames[0], f"objects/{name}.png")
        save(sheet(frames, FRAMES), f"objects/{name}_anim.png")
    img = refugio()
    save(img, "objects/refugio.png")
    save(sheet(smoke_frames(img, img.width - 14.5), FRAMES), "objects/refugio_anim.png")
    # los enemigos y jefes están en enemigos.py
    for name, fn in ICONS.items():
        save(fn(), f"items/{name}.png")
    from chars import person_frames
    for name, (pal, extra) in extra_npcs().items():
        save(sheet(person_frames(pal, extra), 3), f"characters/npc_{name}.png")

if __name__ == "__main__":
    build()
    print("final zones ok")
