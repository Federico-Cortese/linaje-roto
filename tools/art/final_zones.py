"""Archivo del Astro, Barrios de la Niebla y Ciudadela Altalinaje: objetos, enemigos,
jefes (Archivista, Selene, Varek), NPCs, fondos de combate, íconos e imágenes de los finales."""
import math
from lib import *
from objects import building
import items as it

# =============================================================== objetos
def bookshelf(seed=0):
    img = canvas(32, 44)
    rng = noise_rng(600 + seed)
    rect(img, 1, 2, 30, 42, P["wood_d"])
    rect(img, 1, 0, 30, 3, P["wood"])
    for row in range(4):
        y0 = 5 + row * 10
        rect(img, 3, y0, 26, 8, P["wood_dd"])
        x = 3
        while x < 28:
            w = rng.choice((2, 2, 3))
            h = rng.choice((6, 7, 8))
            col = rng.choice(("red_d", "blue_d", "green_d", "purple_d", "roof_o_d", "astral", "brown"))
            rect(img, x, y0 + 8 - h, w, h, P[col])
            px(img, x, y0 + 8 - h + 1, P["gold"]) if rng.random() < 0.3 else None
            x += w
        hline(img, 1, y0 + 8, 30, P["wood"])
    return outline(img)

def reading_desk():
    img = canvas(28, 22)
    rect(img, 1, 8, 26, 4, P["wood"]); hline(img, 1, 8, 26, P["wood_l"])
    rect(img, 3, 12, 3, 9, P["wood_d"]); rect(img, 22, 12, 3, 9, P["wood_d"])
    rect(img, 7, 3, 12, 6, P["cream"]); vline(img, 13, 3, 6, P["wall_d"])
    for y in (4, 6):
        hline(img, 8, y, 4, P["stone_d"]); hline(img, 14, y, 4, P["stone_d"])
    rect(img, 20, 4, 2, 5, P["white"]); px(img, 20, 3, P["gold_l"])
    return outline(img)

def candelabra():
    img = canvas(14, 26)
    vline(img, 7, 6, 18, P["gold_d"]); rect(img, 4, 23, 7, 3, P["gold_d"])
    hline(img, 2, 8, 11, P["gold"])
    for x in (2, 7, 12):
        rect(img, x - 1 if x else x, 4, 2, 4, P["white"])
        px(img, x - (1 if x else 0), 2, P["gold_l"]); px(img, x - (1 if x else 0), 3, P["gold"])
    return outline(img)

def astral_globe():
    img = canvas(22, 28)
    rect(img, 9, 18, 4, 7, P["wood_d"]); rect(img, 5, 24, 12, 3, P["wood"])
    shade_ellipse(img, 11, 10, 8, 8, P["astral"], P["astral_l"], P["astral_d"])
    for (x, y) in ((8, 7), (13, 9), (10, 13), (15, 6)):
        px(img, x, y, P["gold_l"])
    for i in range(18):
        px(img, 2 + i, int(10 + 4 * math.sin(i / 3)), P["gold"])
    return outline(img)

def column(color="marble"):
    img = canvas(18, 44)
    rect(img, 1, 0, 16, 4, P[color + "_l"]); rect(img, 1, 40, 16, 4, P[color + "_d"])
    rect(img, 3, 4, 12, 36, P[color])
    for x in (5, 9, 13):
        vline(img, x, 5, 34, P[color + "_d"])
    return outline(img)

def statue_astro():
    img = canvas(22, 40)
    rect(img, 2, 32, 18, 8, P["marble_d"]); hline(img, 2, 32, 18, P["marble"])
    for y in range(12, 32):
        half = 4 + (y - 12) // 4
        hline(img, 11 - half, y, half * 2, P["marble"] if y % 6 else P["marble_d"])
    shade_ellipse(img, 11, 8, 4, 4.5, P["marble"], P["marble_l"], P["marble_d"])
    # estrella en las manos
    for (x, y) in ((11, 14), (10, 15), (12, 15), (11, 16), (11, 13)):
        px(img, x, y, P["gold_l"])
    return outline(img)

def row_house(roof, wall, seed):
    return building(64, 64, roof, wall=wall, windows=2, beams=True, seed=seed)

def refugio():
    return building(96, 72, "roof_g", wall="wood", sign="star", windows=4, chimney=True, roof_h=38, seed=21)

def clock_tower():
    img = canvas(48, 104)
    rect(img, 6, 30, 36, 74, P["cstone"])
    for y in range(32, 104, 8):
        hline(img, 6, y, 36, P["cstone_d"])
    vline(img, 6, 30, 74, P["cstone_l"])
    # techo
    for y in range(0, 32):
        half = 2 + y * 22 // 32
        hline(img, 24 - half, y, half * 2, P["roof_g"] if y % 5 else P["roof_g_d"])
    # reloj
    shade_ellipse(img, 24, 46, 9, 9, P["cream"], P["white"], P["wall_d"])
    vline(img, 24, 39, 7, P["outline"]); hline(img, 24, 46, 5, P["outline"])
    # puerta
    rect(img, 18, 84, 12, 20, P["wood_dd"]); rect(img, 19, 85, 10, 19, P["wood_d"])
    return outline(img)

def city_wall(seed=0):
    img = canvas(32, 40)
    for y in range(4, 40):
        for x in range(32):
            bx = (x + (8 if (y // 6) % 2 else 0)) % 16
            c = P["cstone_d"] if (y % 6 == 5 or bx == 15) else P["cstone"]
            img.putpixel((x, y), c)
    for x in range(0, 32, 8):
        rect(img, x, 0, 5, 5, P["cstone_l"])
    return outline(img)

def castle_wall(seed=0):
    img = canvas(32, 44)
    rng = noise_rng(700 + seed)
    for y in range(44):
        for x in range(32):
            bx = (x + (8 if (y // 8) % 2 else 0)) % 16
            c = P["cstone_dd"] if (y % 8 == 7 or bx == 15) else (P["cstone_d"] if rng.random() > 0.1 else P["cstone"])
            img.putpixel((x, y), c)
    if seed % 2 == 0:
        rect(img, 12, 10, 8, 14, P["rcarpet"]); rect(img, 14, 14, 4, 4, P["gold"])
    return outline(img)

def banner():
    img = canvas(20, 42)
    hline(img, 0, 1, 20, P["gold_d"])
    for y in range(3, 38):
        w = 16 if y < 32 else 16 - (y - 32) * 2
        hline(img, 10 - w // 2, y, w, P["rcarpet"] if y % 9 else P["rcarpet_d"])
    rect(img, 7, 12, 6, 3, P["pure"]); rect(img, 9, 15, 2, 4, P["pure"]); rect(img, 7, 19, 6, 1, P["pure"])
    return outline(img)

def brazier():
    img = canvas(18, 26)
    rect(img, 7, 12, 4, 12, P["iron_d"]); rect(img, 4, 23, 10, 3, P["iron_dd"])
    rect(img, 2, 8, 14, 5, P["iron"])
    for (x, y, c) in ((5, 6, "red"), (8, 3, "gold"), (11, 5, "red_l"), (9, 6, "gold_l"), (7, 1, "red_l"), (12, 2, "gold")):
        rect(img, x, y, 2, 3, P[c])
    return outline(img)

def throne():
    img = canvas(44, 52)
    rect(img, 6, 0, 32, 40, P["rcarpet_d"]); rect(img, 9, 3, 26, 34, P["rcarpet"])
    for x in (4, 38):
        rect(img, x, 0, 4, 52, P["gold_d"])
    rect(img, 4, 36, 36, 6, P["gold"]); rect(img, 2, 42, 40, 10, P["cstone_d"])
    for (x, y) in ((6, -1), (21, -3), (36, -1)):
        rect(img, x, max(0, y), 3, 4, P["gold_l"])
    # el cáliz roto tallado
    rect(img, 18, 12, 8, 3, P["gold"]); rect(img, 20, 15, 4, 6, P["gold"]); rect(img, 18, 21, 8, 2, P["gold"])
    px(img, 22, 13, P["rift_glow"])
    return outline(img)

def broken_altar():
    """El altar donde estaba el Cáliz."""
    img = canvas(36, 30)
    rect(img, 2, 16, 32, 14, P["cstone"]); hline(img, 2, 16, 32, P["cstone_l"])
    for (x, y) in ((10, 10), (15, 6), (21, 8), (25, 11)):
        for k in range(3):
            hline(img, x - k, y + k, k * 2 + 1, P["gold"] if k < 2 else P["gold_d"])
    for i in range(8):
        px(img, 6 + i * 3, 14 - (i % 3), P["rift_glow"])
    return outline(img)

# =============================================================== enemigos y jefes
def _frames(draw, w, h):
    frames = []
    for f in range(2):
        img = canvas(w, h)
        draw(img, f)
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def flying_book():
    def d(img, f):
        dy = -2 if f else 0
        ang = 6 if f else 2
        # tapas abiertas como alas
        for i in range(12):
            hline(img, 4 + i, 12 - (i * ang) // 12 + dy, 2, P["purple_d"])
            hline(img, 26 - i, 12 - (i * ang) // 12 + dy, 2, P["purple_d"])
        rect(img, 8, 12 + dy, 16, 10, P["cream"])
        vline(img, 16, 12 + dy, 10, P["wall_d"])
        for y in (14, 16, 18):
            hline(img, 9, y + dy, 6, P["stone_d"]); hline(img, 17, y + dy, 6, P["stone_d"])
        # ojos rúnicos
        rect(img, 11, 9 + dy, 2, 2, P["gold_l"]); rect(img, 19, 9 + dy, 2, 2, P["gold_l"])
        for (x, y) in ((4, 4), (28, 6), (16, 2)):
            px(img, x, y + (0 if f else 3), P["gold"])
    return _frames(d, 32, 28)

def empty_armor():
    def d(img, f):
        dy = 1 if f else 0
        rect(img, 12, 36, 5, 13, P["iron_d"]); rect(img, 19, 36, 5, 13, P["iron_d"])
        rect(img, 9, 16 + dy, 18, 21, P["iron"]); rect(img, 9, 16 + dy, 18, 3, P["iron_l"])
        vline(img, 18, 19 + dy, 16, P["iron_d"])
        for (x, y) in ((12, 22), (23, 28), (14, 31)):
            px(img, x, y + dy, P["astral_l"])  # runas
        rect(img, 4, 17 + dy, 5, 14, P["iron_d"]); rect(img, 27, 17 + dy, 5, 14, P["iron_d"])
        # espada grande
        for y in range(4, 34):
            px(img, 33, y + dy, P["iron_l"]); px(img, 34, y + dy, P["iron"])
        hline(img, 30, 30 + dy, 8, P["gold_d"])
        # yelmo vacío: adentro oscuro con dos luces
        shade_ellipse(img, 18, 10 + dy, 6.5, 7, P["iron"], P["iron_l"], P["iron_d"])
        rect(img, 13, 9 + dy, 11, 4, P["void"])
        px(img, 15, 10 + dy, P["astral_l"]); px(img, 21, 10 + dy, P["astral_l"])
    return _frames(d, 40, 50)

def specter():
    def d(img, f):
        dy = -1 if f else 1
        for y in range(10, 44):
            half = 8 + (y - 10) // 5
            wav = int(2 * math.sin(y / 3 + f))
            for x in range(17 - half + wav, 17 + half + wav):
                if y < 40 or (x + f) % 4 < 2:
                    px(img, x, y + dy, P["ghost"] if x < 17 else P["ghost_d"])
        shade_ellipse(img, 17, 10 + dy, 7, 7, P["ghost"], (230, 250, 255, 200), P["ghost_d"])
        rect(img, 13, 9 + dy, 3, 3, P["void"]); rect(img, 19, 9 + dy, 3, 3, P["void"])
        rect(img, 15, 14 + dy, 4, 2, P["void"])
        # librito y anteojos
        rect(img, 23, 22 + dy, 7, 6, P["red_d"]); vline(img, 26, 22 + dy, 6, P["gold"])
        hline(img, 12, 9 + dy, 11, P["gold_d"])
    return _frames(d, 34, 46)

def archivista():
    def d(img, f):
        dy = 1 if f else 0
        # túnica
        for y in range(20, 56):
            half = 8 + (y - 20) // 3
            hline(img, 24 - half, y, half * 2, P["astral"] if y % 6 else P["astral_d"])
        for y in range(22, 56, 6):
            px(img, 24, y, P["gold"])
        # manos y cara
        shade_ellipse(img, 24, 13 + dy, 6, 7, P["skin"], P["skin"], P["skin_d"])
        rect(img, 21, 12 + dy, 2, 2, P["outline"]); rect(img, 26, 12 + dy, 2, 2, P["outline"])
        hline(img, 20, 11 + dy, 9, P["gold_d"])  # anteojos
        # pelo gris recogido
        for x in range(17, 32):
            px(img, x, 7 + dy, P["stone_l"])
        shade_ellipse(img, 24, 4 + dy, 5, 3.5, P["stone_l"], P["white"], P["stone"])
        for x in (17, 18, 30, 31):
            vline(img, x, 8 + dy, 8, P["stone_l"])
        # libros flotando
        for (bx, by, c) in ((4, 16, "red_d"), (40, 22, "blue_d"), (6, 34, "green_d"), (38, 40, "purple_d")):
            yy = by + (2 if f else -2) * (1 if bx < 20 else -1)
            rect(img, bx, yy, 7, 6, P[c]); vline(img, bx + 3, yy, 6, P["gold"])
        # fragmento brillando en la mano
        for (x, y) in ((33, 26), (34, 27), (33, 28), (32, 27)):
            px(img, x, y + dy, P["gold_l"])
        rect(img, 30, 27 + dy, 3, 3, P["skin"])
    return _frames(d, 48, 58)

def thief():
    def d(img, f):
        dy = 1 if f else 0
        rect(img, 12, 34, 4, 12, P["nground_d"]); rect(img, 19, 34, 4, 12, P["nground_d"])
        for y in range(16, 36):
            half = 7 + (y - 16) // 6
            hline(img, 17 - half, y + dy, half * 2, P["roof_g"] if y % 5 else P["roof_g_d"])
        # capucha y pañuelo
        shade_ellipse(img, 17, 10 + dy, 7, 7.5, P["roof_g_d"], P["roof_g"], P["outline"])
        rect(img, 12, 9 + dy, 10, 4, P["skin"])
        rect(img, 13, 10 + dy, 2, 1, P["outline"]); rect(img, 19, 10 + dy, 2, 1, P["outline"])
        rect(img, 11, 13 + dy, 12, 3, P["red_d"])
        # cuchillo
        for i in range(7):
            px(img, 28 + i // 2, 26 - i + (0 if f else 3), P["iron_l"])
        rect(img, 26, 26 + (0 if f else 3), 3, 3, P["skin"])
        # bolsa robada
        shade_ellipse(img, 7, 30 + dy, 4, 4, P["brown_l"], P["path_l"], P["brown"])
    return _frames(d, 34, 46)

def war_dog():
    def d(img, f):
        dy = 1 if f else 0
        shade_ellipse(img, 18, 16 + dy, 13, 7, P["brown_d"], P["brown"], P["wood_dd"])
        for (x, lift) in ((8, 0), (13, 2), (22, 0), (27, 2)):
            rect(img, x, 20, 3, 9 - (lift if f else 0), P["brown_d"])
        shade_ellipse(img, 33, 11 + dy, 6, 5, P["brown"], P["brown_l"], P["brown_d"])
        rect(img, 36, 13 + dy, 5, 3, P["brown_d"])
        for x in (36, 38, 40):
            px(img, x, 16 + dy, P["white"])
        rect(img, 31, 6 + dy, 2, 3, P["brown_d"]); rect(img, 34, 5 + dy, 2, 3, P["brown_d"])
        px(img, 35, 10 + dy, P["red_l"])
        # collar de púas
        for x in range(28, 34):
            px(img, x, 15 + dy, P["iron"])
            if x % 2 == 0:
                px(img, x, 14 + dy, P["iron_l"])
        # cola
        for i in range(6):
            px(img, 5 - i // 2, 12 - i + dy, P["brown_d"])
    return _frames(d, 44, 30)

def alchemist():
    def d(img, f):
        dy = 1 if f else 0
        rect(img, 12, 36, 5, 11, P["iron_dd"]); rect(img, 19, 36, 5, 11, P["iron_dd"])
        rect(img, 9, 16 + dy, 18, 21, P["pure"]); vline(img, 26, 16 + dy, 21, P["pure_d"])
        rect(img, 15, 22 + dy, 6, 2, P["pure_red"]); rect(img, 17, 24 + dy, 2, 3, P["pure_red"])
        # máscara de pico
        shade_ellipse(img, 18, 10 + dy, 6, 6.5, P["pure_d"], P["pure"], P["stone_d"])
        for i in range(6):
            hline(img, 22 + i, 11 + i // 2 + dy, 2, P["wood_dd"])
        rect(img, 14, 8 + dy, 3, 3, P["green_l"]); rect(img, 19, 8 + dy, 3, 3, P["green_l"])
        # frascos
        for (x, y, c) in ((4, 26, "green"), (30, 22, "purple")):
            yy = y + (0 if f else -3) if x > 20 else y
            rect(img, x, yy, 4, 6, P[c]); rect(img, x + 1, yy - 2, 2, 2, P["cream"])
    return _frames(d, 36, 48)

def selene():
    def d(img, f):
        dy = 1 if f else 0
        # capa
        for y in range(16, 50):
            half = 10 + (y - 16) // 4
            hline(img, 22 - half, y, half * 2, P["roof_b_d"] if y % 6 else P["astral_d"])
        rect(img, 15, 18 + dy, 14, 22, P["iron"]); rect(img, 15, 18 + dy, 14, 2, P["iron_l"])
        rect(img, 19, 24 + dy, 6, 2, P["pure_red"]); rect(img, 21, 26 + dy, 2, 3, P["pure_red"])
        rect(img, 16, 40, 5, 14, P["iron_dd"]); rect(img, 23, 40, 5, 14, P["iron_dd"])
        # cara y pelo plateado largo
        shade_ellipse(img, 22, 11 + dy, 6, 7, P["skin"], P["skin"], P["skin_d"])
        rect(img, 19, 10 + dy, 2, 2, P["outline"]); rect(img, 24, 10 + dy, 2, 2, P["outline"])
        px(img, 25, 13 + dy, P["red_d"])  # cicatriz
        for x in range(15, 30):
            px(img, x, 4 + dy, P["iron_l"])
        for x in (15, 16, 28, 29):
            vline(img, x, 5 + dy, 18, P["iron_l"])
        # estoque
        for i in range(18):
            px(img, 30 + i, 30 - i // 3 - (6 if f else 0), P["iron_l"])
        rect(img, 28, 29 - (6 if f else 0), 3, 3, P["gold"])
    return _frames(d, 50, 58)

def pure_knight():
    def d(img, f):
        dy = 1 if f else 0
        rect(img, 13, 38, 6, 14, P["iron_d"]); rect(img, 21, 38, 6, 14, P["iron_d"])
        rect(img, 9, 17 + dy, 22, 22, P["iron_l"]); vline(img, 30, 17 + dy, 22, P["iron"])
        rect(img, 12, 20 + dy, 16, 14, P["pure"])
        rect(img, 17, 22 + dy, 6, 2, P["pure_red"]); rect(img, 19, 24 + dy, 2, 4, P["pure_red"]); rect(img, 17, 28 + dy, 6, 1, P["pure_red"])
        # escudo
        for y in range(18, 36):
            half = 6 if y < 30 else 6 - (y - 30)
            hline(img, 6 - half + 6, y + dy, half * 2, P["rcarpet"])
        rect(img, 9, 24 + dy, 6, 3, P["gold"])
        # yelmo con cimera
        shade_ellipse(img, 20, 10 + dy, 7, 7.5, P["iron_l"], P["white"], P["iron"])
        rect(img, 14, 10 + dy, 12, 2, P["outline"])
        for i in range(6):
            rect(img, 19 + i, 1 + i // 2 + dy, 2, 2, P["red"])
        # espada
        for y in range(10, 38):
            px(img, 34, y + dy, P["iron_l"])
        hline(img, 31, 34 + dy, 7, P["gold"])
    return _frames(d, 40, 54)

def pure_mage():
    def d(img, f):
        dy = 1 if f else 0
        for y in range(16, 50):
            half = 7 + (y - 16) // 4
            hline(img, 18 - half, y, half * 2, P["pure"] if y % 7 else P["pure_d"])
        vline(img, 18, 18, 30, P["gold"])
        rect(img, 15, 24 + dy, 6, 2, P["pure_red"])
        shade_ellipse(img, 18, 10 + dy, 6, 7, P["skin"], P["skin"], P["skin_d"])
        rect(img, 15, 10 + dy, 2, 1, P["outline"]); rect(img, 20, 10 + dy, 2, 1, P["outline"])
        # sombrero alto
        for i in range(10):
            hline(img, 14 + i // 3, 3 - i // 3 + dy, 9 - i // 2 * 0, P["pure_red"]) if False else None
        rect(img, 12, 3 + dy, 13, 3, P["pure_red"]); rect(img, 15, 0, 7, 4, P["pure_red"])
        # escudo de runas (hexágono que gira)
        for k in range(6):
            ang = k / 6 * math.tau + (0.5 if f else 0)
            x = int(30 + 5 * math.cos(ang)); y = int(26 + 5 * math.sin(ang))
            px(img, x, y, P["gold_l"])
        px(img, 30, 26, P["astral_l"])
    return _frames(d, 38, 52)

def chimera():
    def d(img, f):
        dy = 1 if f else 0
        shade_ellipse(img, 30, 30 + dy, 20, 11, P["rcarpet_d"], P["rcarpet"], P["rift"])
        for (x, lift) in ((14, 0), (22, 2), (36, 0), (44, 2)):
            rect(img, x, 36, 5, 12 - (lift if f else 0), P["rcarpet_d"])
        # tres cabezas: león, cabra, serpiente
        heads = [(48, 16, "gold_d"), (34, 12, "stone_l"), (54, 26, "green_d")]
        for (hx, hy, c) in heads:
            shade_ellipse(img, hx, hy + dy, 6, 5, P[c], P[c], P["outline"])
            px(img, hx + 2, hy - 1 + dy, P["rift_glow"])
        for i in range(5):
            px(img, 30 + i, 10 - i // 2 + dy, P["stone"])  # cuerno
        # melena
        for k in range(10):
            ang = k / 10 * math.tau
            px(img, int(48 + 8 * math.cos(ang)), int(16 + 7 * math.sin(ang)) + dy, P["roof_o_d"])
        # grieta del cáliz en el lomo
        for i in range(10):
            px(img, 20 + i * 2, 22 + (i % 3) + dy, P["rift_glow"])
        # cola de serpiente
        for i in range(10):
            px(img, 10 - i, 26 - int(4 * math.sin(i / 2 + f)) + dy, P["green_d"])
    return _frames(d, 62, 50)

def varek():
    def d(img, f):
        dy = 1 if f else 0
        # capa
        for y in range(18, 64):
            half = 14 + (y - 18) // 4
            hline(img, 28 - half, y, half * 2, P["rcarpet_d"] if y % 7 else P["rift"])
        # armadura dorada y blanca
        rect(img, 17, 20 + dy, 22, 26, P["pure"]); rect(img, 17, 20 + dy, 22, 3, P["white"])
        for x in (17, 38):
            vline(img, x, 20 + dy, 26, P["gold"])
        hline(img, 17, 44 + dy, 22, P["gold"])
        rect(img, 19, 46, 7, 17, P["iron_d"]); rect(img, 30, 46, 7, 17, P["iron_d"])
        # el corazón del Cáliz en el pecho
        for r in (6, 4, 2):
            ellipse(img, 28, 31 + dy, r, r, (210, 60, 60, 90 + (6 - r) * 30))
        rect(img, 26, 29 + dy, 4, 4, P["gold_l"])
        for i in range(5):
            px(img, 22 + i, 28 - i + dy, P["rift_glow"]); px(img, 34 - i, 35 + i + dy, P["rift_glow"])
        # hombreras
        shade_ellipse(img, 15, 22 + dy, 6, 4, P["gold"], P["gold_l"], P["gold_d"])
        shade_ellipse(img, 41, 22 + dy, 6, 4, P["gold"], P["gold_l"], P["gold_d"])
        # cabeza, barba negra y corona
        shade_ellipse(img, 28, 11 + dy, 7, 8, P["skin"], P["skin"], P["skin_d"])
        rect(img, 24, 10 + dy, 3, 2, P["rift_glow"]); rect(img, 30, 10 + dy, 3, 2, P["rift_glow"])
        for y in range(14, 20):
            hline(img, 22 + (y - 14) // 2, y + dy, 12 - (y - 14), P["black"])
        rect(img, 21, 2 + dy, 15, 4, P["gold"])
        for x in (21, 26, 31, 35):
            rect(img, x, 0 + dy, 2, 3, P["gold_l"])
        # espada negra
        for y in range(16, 50):
            px(img, 48, y - (8 if f else 0), P["black"]); px(img, 49, y - (8 if f else 0), P["rift_glow"] if y % 6 == 0 else P["roof_g_d"])
        hline(img, 45, 44 - (8 if f else 0), 8, P["gold"])
    return _frames(d, 58, 66)

# =============================================================== fondos de combate
def _sky(img, top, bottom, y1):
    for y in range(y1):
        t = y / max(1, y1 - 1)
        hline(img, 0, y, 320, tuple(int(a * (1 - t) + b * t) for a, b in zip(top, bottom)) + (255,))

def bg_archivo():
    img = canvas(320, 180)
    rng = noise_rng(51)
    _sky(img, (24, 20, 52), (60, 52, 96), 112)
    # estanterías al fondo
    for x0 in range(-6, 320, 34):
        img.alpha_composite(scale(bookshelf(x0), 2) if False else bookshelf(x0).resize((32, 64)), (x0, 46))
    # ventanal con estrellas
    for x0 in (60, 228):
        rect(img, x0, 8, 32, 34, P["void"])
        for _ in range(12):
            px(img, x0 + rng.randrange(32), 8 + rng.randrange(34), P["white"])
        rect(img, x0 + 15, 8, 2, 34, P["marble_d"]); hline(img, x0, 24, 32, P["marble_d"])
    for y in range(110, 180):
        for x in range(320):
            px(img, x, y, P["marble_d"] if (x % 20 == 0 or y % 14 == 0) else (P["marble"] if rng.random() > 0.06 else P["marble_l"]))
    for y in range(124, 170):
        half = 40 + (y - 124)
        hline(img, 160 - half, y, half * 2, P["astral"])
    return img

def bg_barrios():
    img = canvas(320, 180)
    rng = noise_rng(61)
    _sky(img, (20, 26, 40), (70, 84, 96), 112)
    ellipse(img, 260, 30, 12, 12, (220, 225, 230, 255))
    # siluetas de casas
    for x0 in range(-10, 330, 44):
        h = rng.randrange(40, 70)
        rect(img, x0, 112 - h, 40, h, (34, 40, 52, 255))
        for k in range(14):
            hline(img, x0 + k, 112 - h - 14 + k, 40 - 2 * k, (28, 32, 44, 255))
        for wx in (x0 + 8, x0 + 26):
            if rng.random() < 0.6:
                rect(img, wx, 112 - h + 14, 6, 6, P["window_d"])
    for y in range(110, 180):
        for x in range(320):
            bx = (x + (6 if (y // 7) % 2 else 0)) % 12
            px(img, x, y, P["cobble_d"] if (y % 7 == 6 or bx == 11) else P["cobble"])
    # faroles y niebla
    for x0 in (40, 280):
        rect(img, x0, 70, 3, 42, P["iron_dd"]); rect(img, x0 - 3, 64, 9, 8, P["window"])
        for r in range(20, 0, -2):
            ellipse(img, x0 + 1, 68, r, r * 0.8, (255, 210, 130, 6))
    for y in range(90, 140):
        a = int(60 * (1 - abs(y - 115) / 25))
        hline(img, 0, y, 320, (200, 210, 220, max(0, a)))
    return img

def bg_ciudadela():
    img = canvas(320, 180)
    rng = noise_rng(71)
    _sky(img, (30, 10, 16), (70, 26, 34), 112)
    for x0 in (20, 92, 214, 286):
        img.alpha_composite(column("cstone").resize((18, 88)), (x0, 24))
        img.alpha_composite(banner(), (x0 + 30, 30))
    # vitral roto con el cáliz
    shade_ellipse(img, 160, 40, 26, 26, P["astral_d"], P["astral"], P["void"])
    for i in range(8):
        ang = i / 8 * math.tau
        for d in range(4, 26):
            px(img, int(160 + d * math.cos(ang)), int(40 + d * math.sin(ang)), P["gold_d"])
    for (x, y) in ((152, 34), (160, 30), (168, 34), (160, 44)):
        rect(img, x - 2, y - 2, 4, 4, P["rift_glow"])
    for y in range(110, 180):
        for x in range(320):
            bx = (x + (8 if (y // 9) % 2 else 0)) % 16
            px(img, x, y, P["cstone_dd"] if (y % 9 == 8 or bx == 15) else P["cstone"])
    for y in range(116, 180):
        half = 30 + (y - 116) // 2
        hline(img, 160 - half, y, half * 2, P["rcarpet"])
    return img

# =============================================================== finales (320x180, como la intro)
def ending_true():
    img = canvas(320, 180)
    rng = noise_rng(81)
    _sky(img, (255, 196, 120), (140, 190, 235), 110)
    ellipse(img, 160, 108, 40, 30, (255, 236, 170, 160))
    for y in range(100, 180):
        for x in range(320):
            r = rng.random()
            px(img, x, y, P["grass"] if r > 0.08 else (P["grass_l"] if r > 0.04 else P["grass_d"]))
    # el cáliz restaurado, con las tres líneas
    for (dx, col) in ((-30, P["red"]), (0, P["blue"]), (30, P["green"])):
        for y in range(10, 90):
            for k in range(-2, 3):
                px(img, 160 + dx + k + int(dx * (y - 90) / 90 * -0.6), y, col[:3] + (70,))
    for y in range(0, 24):
        half = int(14 * (1 - (y / 24) ** 1.5)) if y < 16 else 3
        hline(img, 160 - half, 70 + y, half * 2, P["gold"] if y % 6 else P["gold_d"])
    ellipse(img, 160, 71, 14, 3, P["gold_l"])
    rect(img, 150, 94, 20, 4, P["gold"])
    # gente: el héroe y Moco
    from chars import person_frames, palette, make_moco
    HERO = palette(hair="brown", hair_d="brown_d", cloth="white", cloth_d="iron_l", pants="iron_l", pants_d="iron", belt="gold", boots="gold_d")
    hero = person_frames(HERO)[0]
    img.alpha_composite(scale(hero, 2), (144, 112))
    moco = make_moco().crop((0, 0, 16, 16))
    img.alpha_composite(scale(moco, 2), (178, 130))
    for _ in range(30):
        px(img, rng.randrange(320), rng.randrange(90), (255, 250, 220, 200))
    return img

def ending_normal():
    img = canvas(320, 180)
    rng = noise_rng(91)
    _sky(img, (60, 54, 90), (190, 130, 120), 110)
    for y in range(100, 180):
        for x in range(320):
            r = rng.random()
            px(img, x, y, P["fgrass"] if r > 0.08 else P["fgrass_d"])
    # la Ciudadela a lo lejos, apagada
    for x0 in range(110, 210, 16):
        h = 30 + (abs(160 - x0) < 20) * 20
        rect(img, x0, 100 - h, 12, h, (50, 40, 60, 255))
        for k in range(0, 12, 4):
            rect(img, x0 + k, 100 - h - 3, 2, 3, (50, 40, 60, 255))
    # fragmentos del cáliz, apagados, en el suelo
    for i in range(5):
        x = 60 + i * 50; y = 140 + (i % 2) * 10
        for k in range(3):
            hline(img, x - k, y + k, k * 2 + 1, P["gold_d"])
    from chars import person_frames, PLAYER_PAL
    hero = person_frames(PLAYER_PAL)[3]
    img.alpha_composite(scale(hero, 2), (150, 112))
    return img

# =============================================================== NPCs (se suman a chars.NPCS)
def extra_npcs():
    from chars import palette, add_apron, add_hood, add_beard, combine, add_wizard_hat
    def ghost(img, view):
        for y in range(img.height):
            for x in range(img.width):
                c = img.getpixel((x, y))
                if c[3] > 0:
                    g = (c[0] + c[1] + c[2]) // 3
                    img.putpixel((x, y), (min(255, g // 2 + 110), min(255, g // 2 + 150), min(255, g // 2 + 170), 175))
    def veil(img, view):
        for y in range(1, 9):
            for x in range(16):
                c = img.getpixel((x, y))
                if c[3] > 0 and c != P["outline"] and c not in (P["skin"], P["skin_d"]):
                    img.putpixel((x, y), P["white"] if y < 4 else P["stone_l"])
    return {
        "ozias": (palette(hair="stone_l", hair_d="stone", cloth="astral", cloth_d="astral_d", pants="astral_d", pants_d="outline"), combine(add_beard("stone_l"), ghost)),
        "mora": (palette(hair="purple_d", hair_d="roof_p_d", cloth="roof_o_d", cloth_d="brown_d", pants="brown_d", pants_d="wood_dd"), add_apron("cream")),
        "alba": (palette(hair="black", hair_d="outline", cloth="stone_d", cloth_d="roof_g_d", pants="roof_g_d", pants_d="outline"), veil),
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

# =============================================================== el Héroe
def hero_aura():
    """Aura de luz alrededor del Héroe: 2 cuadros de 40x40, se pone detrás del sprite."""
    frames = []
    for f in range(2):
        img = canvas(40, 40)
        ry = 19.0 if f == 0 else 18.0
        rx = 16.0 if f == 0 else 17.0
        for y in range(40):
            for x in range(40):
                d = ((x + 0.5 - 20) / rx) ** 2 + ((y + 0.5 - 20) / ry) ** 2
                if d < 1.0:
                    a = int(190 * (1 - d) ** 1.4)
                    img.putpixel((x, y), (255, 222 + int(30 * (1 - d)), 110 + int(120 * (1 - d)), a))
        for k in range(10):
            ang = k / 10 * math.tau + f * 0.3
            img.putpixel((int(20 + 15 * math.cos(ang)), int(20 + 17 * math.sin(ang))), (255, 255, 230, 255))
        frames.append(img)
    return sheet(frames, 2)

def excalibur():
    """La espada de luz: 28x128, la empuñadura abajo (el punto de giro)."""
    img = canvas(28, 128)
    # hoja
    for y in range(4, 104):
        half = 7 if y > 14 else max(1, (y - 2) // 2)
        for x in range(14 - half, 14 + half):
            c = P["gold_l"] if x < 13 else (P["gold"] if x < 16 else P["gold_d"])
            if x == 14 - half or x == 14 + half - 1:
                c = P["white"]
            img.putpixel((x, y), c)
    vline(img, 14, 8, 94, P["white"]); vline(img, 13, 10, 92, P["gold_l"])
    # guarda, puño y pomo
    rect(img, 2, 104, 24, 5, P["gold"]); hline(img, 2, 104, 24, P["gold_l"])
    rect(img, 11, 109, 6, 13, P["wood_d"])
    for y in range(110, 122, 3):
        hline(img, 11, y, 6, P["gold_d"])
    shade_ellipse(img, 14, 124, 4, 3.5, P["gold"], P["gold_l"], P["gold_d"])
    rect(img, 12, 105, 4, 3, P["blue_l"])  # gema
    # brillo alrededor
    glow = canvas(28, 128)
    for y in range(128):
        for x in range(28):
            if img.getpixel((x, y))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < 28 and 0 <= ny < 128 and img.getpixel((nx, ny))[3] > 0:
                        glow.putpixel((x, y), (255, 240, 160, 120))
                        break
    glow.alpha_composite(img)
    return glow

# =============================================================== build
def build():
    objs = {
        "bookshelf": bookshelf(0), "bookshelf2": bookshelf(5), "reading_desk": reading_desk(), "candelabra": candelabra(),
        "astral_globe": astral_globe(), "column": column(), "statue_astro": statue_astro(),
        "row_house": row_house("roof_g", "wood", 31), "row_house2": row_house("roof_b", "stone", 32), "row_house3": row_house("roof_p", "wall", 33),
        "refugio": refugio(), "clock_tower": clock_tower(), "city_wall": city_wall(0), "city_wall2": city_wall(1),
        "castle_wall": castle_wall(0), "castle_wall2": castle_wall(1), "pillar": column("cstone"), "banner": banner(),
        "brazier": brazier(), "throne": throne(), "broken_altar": broken_altar(),
    }
    for name, img in objs.items():
        save(img, f"objects/{name}.png")
    sprites = {
        "libro_volador": flying_book(), "armadura_vacia": empty_armor(), "espectro_erudito": specter(), "la_archivista": archivista(),
        "ladron_niebla": thief(), "perro_guerra": war_dog(), "alquimista_pura": alchemist(), "capitana_selene": selene(),
        "caballero_puro": pure_knight(), "mago_puro": pure_mage(), "quimera_caliz": chimera(), "duque_varek": varek(),
    }
    for name, img in sprites.items():
        save(img, f"battle/enemy_{name}.png")
    save(sprites["la_archivista"], "objects/archivista_map.png")
    save(sprites["capitana_selene"], "objects/selene_map.png")
    save(sprites["duque_varek"], "objects/varek_map.png")
    save(bg_archivo(), "battle/bg_archivo.png")
    save(bg_barrios(), "battle/bg_barrios.png")
    save(bg_ciudadela(), "battle/bg_ciudadela.png")
    save(hero_aura(), "fx/hero_aura.png")
    save(excalibur(), "fx/excalibur.png")
    save(ending_true(), "ui/ending_true.png")
    save(ending_normal(), "ui/ending_normal.png")
    for name, fn in ICONS.items():
        save(fn(), f"items/{name}.png")
    from chars import person_frames
    for name, (pal, extra) in extra_npcs().items():
        save(sheet(person_frames(pal, extra), 3), f"characters/npc_{name}.png")

if __name__ == "__main__":
    build()
    print("final zones ok")
