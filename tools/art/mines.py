"""Paso del Cuervo (pueblo de montaña) y Minas de Hierroviejo: objetos, enemigos,
jefe (Capataz Brunn), fondo de combate, materiales e íconos de equipo nuevo."""
from lib import *
from objects import building, pine, rock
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
def house(width, height, roof, wall, sign=None, windows=2, chimney=False, roof_h=None, beams=False, seed=0):
    return snow_cap(building(width, height, roof, wall=wall, sign=sign, windows=windows, chimney=chimney, roof_h=roof_h, beams=beams, seed=seed))

def pine_snow(seed=4):
    """Pino con nieve: cada borde de arriba de las ramas queda blanco."""
    img = pine(seed)
    src = img.copy()
    w, h = img.size
    for y in range(1, h - 8):
        for x in range(w):
            c = src.getpixel((x, y))
            above = src.getpixel((x, y - 1))
            if c[3] > 0 and c != P["outline"] and (above[3] == 0 or above == P["outline"]):
                img.putpixel((x, y), P["snow"])
                if y + 1 < h and src.getpixel((x, y + 1)) != P["outline"]:
                    img.putpixel((x, y + 1), P["snow_d"])
    return img

def boulder():
    img = canvas(26, 20)
    shade_ellipse(img, 13, 12, 11, 7.5, P["stone"], P["stone_l"], P["stone_d"])
    ellipse(img, 9, 7, 5, 2, P["snow"])
    px(img, 15, 13, P["stone_dd"]); px(img, 16, 14, P["stone_dd"])
    return outline(img)

def cliff(seed=0):
    """Pared de roca de 32x48 para el borde norte de la montaña."""
    img = canvas(32, 48)
    rng = noise_rng(300 + seed)
    for y in range(6, 48):
        for x in range(32):
            c = P["stone_d"] if (x + y // 3) % 9 else P["stone_dd"]
            if (y // 6 + x // 8) % 3 == 0 and rng.random() < 0.6:
                c = P["stone"]
            img.putpixel((x, y), c)
    for x in range(32):
        top = 4 + int(3 * abs(((x + seed * 5) % 16) - 8) / 8)
        for y in range(top, top + 4):
            img.putpixel((x, y), P["snow"] if y < top + 2 else P["snow_d"])
        for y in range(0, top):
            img.putpixel((x, y), (0, 0, 0, 0))
    return outline(img)

def mine_entrance():
    """Boca de la mina: roca con un túnel y marco de madera. 80x64."""
    img = canvas(80, 64)
    for y in range(10, 64):
        half = 40 - max(0, 12 - y)
        for x in range(40 - half, 40 + half):
            img.putpixel((x, y), P["stone_d"] if (x * 3 + y) % 11 else P["stone_dd"])
    for x in range(80):
        top = 8 + int(4 * abs(((x + 3) % 20) - 10) / 10)
        for y in range(top, top + 3):
            img.putpixel((x, y), P["snow"])
        for y in range(0, top):
            img.putpixel((x, y), (0, 0, 0, 0))
    # túnel
    for y in range(28, 64):
        for x in range(26, 54):
            if y > 34 or (x - 40) ** 2 / 196 + (y - 34) ** 2 / 36 <= 1:
                img.putpixel((x, y), P["chasm"] if y > 36 else P["cave_dd"])
    # marco de madera
    rect(img, 23, 30, 4, 34, P["wood"]); rect(img, 53, 30, 4, 34, P["wood"])
    rect(img, 21, 27, 38, 4, P["wood_l"]); hline(img, 21, 30, 38, P["wood_d"])
    vline(img, 23, 30, 34, P["wood_d"]); vline(img, 56, 30, 34, P["wood_d"])
    # cartel
    rect(img, 33, 18, 14, 7, P["wood_l"]); hline(img, 33, 24, 14, P["wood_d"])
    for x in range(35, 45, 2):
        px(img, x, 21, P["wood_dd"])
    # rieles saliendo
    for y in range(52, 64):
        px(img, 36, y, P["iron_d"]); px(img, 44, y, P["iron_d"])
        if y % 3 == 0:
            hline(img, 35, y, 11, P["wood_d"])
    return outline(img)

def tent():
    img = canvas(40, 30)
    for y in range(4, 28):
        half = int((y - 4) * 0.8) + 1
        for x in range(20 - half, 20 + half):
            img.putpixel((x, y), P["cream"] if x < 20 else P["wall_d"])
    for y in range(14, 28):
        half = int((y - 14) * 0.35)
        for x in range(20 - half, 20 + half + 1):
            img.putpixel((x, y), P["wood_dd"])
    vline(img, 20, 1, 4, P["wood"])
    rect(img, 18, 0, 6, 2, P["red"])
    return outline(img)

def campfire():
    img = canvas(18, 16)
    for (x0, y0) in ((3, 12), (9, 13)):
        rect(img, x0, y0, 7, 2, P["wood_d"])
    for (x, y, c) in ((8, 6, "gold_l"), (9, 5, "gold"), (7, 8, "gold"), (10, 8, "red_l"), (8, 9, "red"), (9, 10, "red"), (11, 10, "gold"), (6, 10, "red_l"), (9, 7, "gold_l"), (8, 11, "red_d")):
        px(img, x, y, P[c])
    for (x, y) in ((4, 13), (13, 12)):
        px(img, x, y, P["stone"])
    return outline(img)

# ---------- Minas de Hierroviejo ----------
def cave_wall(seed=0):
    """Columna de roca de 32x40 para los bordes de la cueva."""
    img = canvas(32, 40)
    rng = noise_rng(400 + seed)
    for y in range(40):
        bulge = int(3 * abs(((y + seed * 7) % 14) - 7) / 7)
        for x in range(1 + bulge, 31 - bulge):
            c = P["cave_d"] if rng.random() > 0.15 else P["cave_dd"]
            if x < 8 + bulge and rng.random() < 0.5:
                c = P["cave_l"]
            img.putpixel((x, y), c)
    for _ in range(3):
        x = rng.randrange(6, 26); y = rng.randrange(6, 34)
        px(img, x, y, P["crystal"]); px(img, x + 1, y - 1, P["crystal_l"])
    return outline(img)

def stalagmite():
    img = canvas(14, 24)
    for y in range(2, 24):
        half = max(1, int((y - 2) * 0.28))
        for x in range(7 - half, 7 + half + 1):
            img.putpixel((x, y), P["cave_l"] if x < 7 else P["cave_d"])
    return outline(img)

def crystal():
    img = canvas(18, 20)
    for (x0, h, w) in ((4, 12, 3), (8, 17, 4), (13, 10, 3)):
        for y in range(20 - h, 20):
            for x in range(x0, x0 + w):
                tip = y < 20 - h + 2 and x not in (x0 + w // 2,)
                if not tip:
                    img.putpixel((x, y), P["crystal_l"] if x == x0 else (P["crystal"] if x < x0 + w - 1 else P["crystal_d"]))
    return outline(img)

def ore_rock():
    img = canvas(20, 15)
    shade_ellipse(img, 10, 9, 9, 5.5, P["cave_l"], P["stone"], P["cave_d"])
    for (x, y) in ((6, 7), (12, 10), (14, 6), (9, 11)):
        px(img, x, y, P["gold"]); px(img, x + 1, y, P["gold_l"])
    return outline(img)

def mine_cart():
    img = canvas(26, 20)
    for y in range(4, 14):
        inset = (y - 4) // 4
        hline(img, 2 + inset, y, 22 - inset * 2, P["iron_d"] if y % 4 else P["iron_dd"])
    hline(img, 2, 4, 22, P["iron"])
    for (x, y) in ((6, 3), (10, 2), (15, 3), (19, 2), (13, 3)):
        ellipse(img, x, y, 2.5, 1.6, P["cave_l"])
        px(img, x, y - 1, P["gold"])
    for cx in (7, 19):
        ellipse(img, cx, 16, 3, 3, P["iron_dd"]); px(img, cx, 16, P["iron"])
    return outline(img)

def support_beam():
    img = canvas(36, 40)
    rect(img, 2, 6, 5, 34, P["wood"]); rect(img, 29, 6, 5, 34, P["wood"])
    vline(img, 6, 6, 34, P["wood_d"]); vline(img, 33, 6, 34, P["wood_d"])
    rect(img, 0, 2, 36, 6, P["wood_l"]); hline(img, 0, 7, 36, P["wood_d"])
    for x in (4, 31):
        px(img, x, 4, P["iron_d"])
    return outline(img)

def lantern():
    img = canvas(10, 18)
    vline(img, 5, 0, 4, P["iron_d"])
    rect(img, 2, 4, 7, 9, P["iron_dd"])
    rect(img, 3, 5, 5, 7, P["window"])
    px(img, 4, 6, P["white"])
    rect(img, 2, 13, 7, 2, P["iron_dd"])
    outline(img)
    # brillo suave alrededor
    glow = canvas(10, 18)
    return img

def chains():
    """Grilletes en la pared, donde estaban los mineros presos."""
    img = canvas(20, 22)
    for x in (5, 14):
        for y in range(0, 14, 2):
            rect(img, x, y, 2, 2, P["iron_d"] if y % 4 else P["iron"])
        ellipse(img, x + 1, 17, 3, 2.5, P["iron_dd"])
        ellipse(img, x + 1, 17, 1.6, 1.2, (0, 0, 0, 0))
        for yy in range(16, 19):
            for xx in range(x, x + 3):
                if in_ellipse(xx, yy, x + 1, 17, 1.6, 1.2):
                    img.putpixel((xx, yy), (0, 0, 0, 0))
    return outline(img)

# ---------- enemigos (hojas de 2 cuadros) ----------
def bat():
    """Murciélago de mina, con un casquito con lámpara."""
    frames = []
    for f in range(2):
        img = canvas(40, 28)
        dy = 2 if f else 0
        wing_up = f == 0
        for side in (-1, 1):
            for i in range(14):
                yy = (6 + i // 2) if wing_up else (14 + i // 3)
                for j in range(5 - i // 4):
                    px(img, 20 + side * (6 + i), yy + j + dy - (2 if wing_up and i > 9 else 0), P["purple_d"] if j else P["roof_p_d"])
        shade_ellipse(img, 20, 15 + dy, 6, 6, P["roof_g"], P["roof_g_l"], P["roof_g_d"])
        # orejas y ojos
        for side in (-1, 1):
            px(img, 20 + side * 4, 9 + dy, P["roof_g"]); px(img, 20 + side * 4, 8 + dy, P["roof_g"])
            rect(img, 20 + side * 2 - (1 if side < 0 else 0), 14 + dy, 2, 2, P["red_l"])
        px(img, 18, 18 + dy, P["white"]); px(img, 22, 18 + dy, P["white"])
        # casquito con lámpara
        rect(img, 15, 7 + dy, 11, 3, P["gold_d"]); hline(img, 15, 7 + dy, 11, P["gold"])
        rect(img, 19, 5 + dy, 3, 3, P["window"]); px(img, 20, 5 + dy, P["white"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def golem():
    frames = []
    for f in range(2):
        img = canvas(44, 50)
        dy = 1 if f else 0
        # piernas
        rect(img, 12, 38, 8, 12, P["iron_d"]); rect(img, 24, 38, 8, 12, P["iron_d"])
        # torso
        rect(img, 8, 16 + dy, 28, 24, P["iron"])
        rect(img, 8, 16 + dy, 28, 3, P["iron_l"])
        rect(img, 33, 16 + dy, 3, 24, P["iron_dd"])
        for (x, y) in ((10, 20), (33, 20), (10, 36), (33, 36)):
            px(img, x, y + dy, P["iron_dd"])
        # núcleo
        shade_ellipse(img, 22, 28 + dy, 5, 5, P["crystal"], P["crystal_l"], P["crystal_d"])
        if f:
            px(img, 21, 27 + dy, P["white"])
        # brazos de piedra
        rect(img, 1, 18 + dy, 8, 20, P["stone_d"]); rect(img, 35, 18 + dy, 8, 20, P["stone_d"])
        rect(img, 0, 36 + dy, 10, 7, P["stone"]); rect(img, 34, 36 + dy, 10, 7, P["stone"])
        # cabeza
        rect(img, 14, 6 + dy, 16, 11, P["stone"])
        hline(img, 14, 6 + dy, 16, P["stone_l"])
        rect(img, 17, 10 + dy, 3, 2, P["crystal_l"]); rect(img, 24, 10 + dy, 3, 2, P["crystal_l"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def guard():
    """Guardia de la Casa Pura: tabardo blanco con el sello rojo y lanza."""
    frames = []
    for f in range(2):
        img = canvas(36, 48)
        dy = 1 if f else 0
        # lanza
        for y in range(2, 46):
            px(img, 28, y, P["wood_d"])
        for i in range(5):
            hline(img, 28 - i // 2, 1 + i, 1 + i, P["iron_l"])
        # piernas
        rect(img, 12, 34, 5, 13, P["iron_d"]); rect(img, 19, 34, 5, 13, P["iron_d"])
        rect(img, 11, 44, 7, 3, P["wood_dd"]); rect(img, 18, 44, 7, 3, P["wood_dd"])
        # tabardo
        rect(img, 9, 16 + dy, 18, 20, P["pure"])
        vline(img, 26, 16 + dy, 20, P["pure_d"])
        # sello: cáliz rojo
        rect(img, 15, 21 + dy, 6, 3, P["pure_red"]); rect(img, 17, 24 + dy, 2, 3, P["pure_red"]); rect(img, 15, 27 + dy, 6, 1, P["pure_red"])
        # brazos
        rect(img, 5, 17 + dy, 4, 12, P["iron"]); rect(img, 27, 17 + dy, 4, 10, P["iron"])
        # cabeza con yelmo
        shade_ellipse(img, 18, 10 + dy, 6, 6.5, P["iron"], P["iron_l"], P["iron_d"])
        rect(img, 13, 10 + dy, 10, 2, P["outline"])
        rect(img, 17, 2 + dy, 2, 4, P["pure_red"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def brunn():
    """Capataz Brunn: grandote, pelado, bigote, saco de la Casa Pura y látigo."""
    frames = []
    for f in range(2):
        img = canvas(52, 58)
        dy = 1 if f else 0
        # látigo
        pts = [(40, 30), (44, 34), (47, 39), (49, 45), (47, 51), (43, 54), (38, 55)] if f == 0 else [(40, 30), (45, 28), (49, 24), (51, 18), (50, 12), (47, 8)]
        for (x, y) in pts:
            rect(img, x, y + dy, 2, 2, P["brown_d"])
        # piernas
        rect(img, 15, 42, 8, 15, P["roof_g_d"]); rect(img, 27, 42, 8, 15, P["roof_g_d"])
        rect(img, 13, 54, 11, 4, P["outline"]); rect(img, 26, 54, 11, 4, P["outline"])
        # cuerpo grande
        for y in range(18, 44):
            half = 15 if y < 36 else 15 - (y - 36) // 3
            hline(img, 25 - half, y + dy, half * 2, P["pure"])
        vline(img, 25, 20 + dy, 22, P["pure_d"])
        hline(img, 10, 36 + dy, 30, P["brown_d"])  # cinturón
        rect(img, 23, 35 + dy, 4, 3, P["gold"])
        # sello en el pecho
        rect(img, 15, 23 + dy, 5, 2, P["pure_red"]); rect(img, 16, 25 + dy, 3, 2, P["pure_red"])
        # brazos
        rect(img, 5, 20 + dy, 6, 16, P["pure_d"]); rect(img, 39, 20 + dy, 6, 12, P["pure_d"])
        rect(img, 5, 35 + dy, 6, 5, P["skin"]); rect(img, 39, 29 + dy, 6, 5, P["skin"])
        # cabeza pelada
        shade_ellipse(img, 25, 11 + dy, 9, 9, P["skin"], P["skin"], P["skin_d"])
        px(img, 21, 5 + dy, P["white"]); px(img, 22, 5 + dy, P["white"])
        rect(img, 20, 10 + dy, 3, 2, P["outline"]); rect(img, 28, 10 + dy, 3, 2, P["outline"])
        hline(img, 19, 9 + dy, 4, P["brown_d"]); hline(img, 28, 9 + dy, 4, P["brown_d"])
        # bigote
        hline(img, 19, 15 + dy, 13, P["brown_d"]); hline(img, 18, 16 + dy, 4, P["brown_d"]); hline(img, 29, 16 + dy, 4, P["brown_d"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def battle_bg_mine():
    w, h = 320, 180
    img = canvas(w, h)
    rng = noise_rng(31)
    for y in range(h):
        for x in range(w):
            if y < 112:
                c = P["cave_dd"] if rng.random() > 0.2 else P["cave_d"]
                if (x // 23 + y // 17) % 4 == 0 and rng.random() < 0.3:
                    c = P["cave_d"]
            else:
                r = rng.random()
                c = P["dirt"] if r > 0.12 else (P["dirt_d"] if r > 0.05 else P["dirt_l"])
            img.putpixel((x, y), c)
    # vigas
    for x0 in (30, 150, 270):
        rect(img, x0, 30, 8, 82, P["wood_d"]); rect(img, x0 + 48, 30, 8, 82, P["wood_d"])
        rect(img, x0 - 4, 24, 64, 8, P["wood"]); hline(img, x0 - 4, 31, 64, P["wood_dd"])
        # farol con luz
        cx, cy = x0 + 28, 40
        for r in range(26, 0, -2):
            ellipse(img, cx, cy, r, r * 0.8, (255, 200, 110, 6))
        rect(img, cx - 3, cy - 4, 6, 8, P["window"])
    # cristales
    for (x, y) in ((100, 96), (210, 90), (8, 80), (300, 100)):
        for k in range(3):
            for yy in range(y - 10 + k * 3, y + 6):
                px(img, x + k * 3, yy, P["crystal"] if k != 1 else P["crystal_l"])
    # rieles en el piso
    for y in (140, 150):
        hline(img, 0, y, w, P["iron_d"])
    for x in range(0, w, 10):
        rect(img, x, 138, 4, 15, P["wood_d"])
    for y in (140, 150):
        hline(img, 0, y, w, P["iron"])
    return img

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
        "house_posada": house(104, 80, "roof_g", "stone", sign="mug", windows=4, chimney=True, roof_h=42, seed=11),
        "house_fragua": house(80, 70, "roof_r", "stone", sign="anvil", chimney=True, seed=12),
        "house_buhonero": house(64, 62, "roof_o", "wood", sign="bag", seed=13),
        "house_tadeo": house(64, 60, "roof_b", "stone", seed=14),
        "house_paso": house(64, 60, "roof_g", "wood", seed=15),
        "pine_snow": pine_snow(), "boulder": boulder(), "mine_entrance": mine_entrance(), "tent": tent(),
        "campfire": campfire(), "cliff": cliff(0), "cliff2": cliff(1),
        "cave_wall": cave_wall(0), "cave_wall2": cave_wall(3), "stalagmite": stalagmite(), "crystal": crystal(),
        "ore_rock": ore_rock(), "mine_cart": mine_cart(), "support_beam": support_beam(), "lantern": lantern(),
        "chains": chains(),
    }
    for name, img in objs.items():
        save(img, f"objects/{name}.png")
    save(bat(), "battle/enemy_murcielago_minero.png")
    save(golem(), "battle/enemy_golem_hierro.png")
    save(guard(), "battle/enemy_guardia_casa_pura.png")
    save(brunn(), "battle/enemy_capataz_brunn.png")
    save(brunn(), "objects/brunn_map.png")
    save(battle_bg_mine(), "battle/bg_mine.png")
    for name, fn in ICONS.items():
        save(fn(), f"items/{name}.png")

if __name__ == "__main__":
    build()
    print("mines ok")
