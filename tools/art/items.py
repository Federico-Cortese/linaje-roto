"""Íconos de ítems 16x16 (uno por id del catálogo + genéricos por espacio)."""
from lib import *

def _done(img):
    return outline(img)

def sword(blade="iron", hilt="wood", guard="gold_d", length=11, wide=False):
    img = canvas(16, 16)
    for i in range(length):
        x, y = 4 + i, 11 - i
        px(img, x, y, P[blade + "_l"] if blade + "_l" in P else P[blade])
        px(img, x + 1, y, P[blade])
        if wide:
            px(img, x + 1, y + 1, P[blade + "_d"] if blade + "_d" in P else P[blade])
    for i in range(3):
        px(img, 2 + i, 12 + i - 1, P[hilt])
    px(img, 2, 14, P[hilt])
    for (x, y) in ((3, 9), (4, 10), (6, 12), (7, 13)):
        px(img, x, y, P[guard])
    return _done(img)

def axe():
    img = canvas(16, 16)
    for i in range(12):
        px(img, 3 + i, 14 - i, P["wood"])
    for y in range(2, 9):
        for x in range(9, 15):
            if (x - 12) ** 2 * 0.8 + (y - 5) ** 2 < 10:
                px(img, x, y, P["iron"] if x > 10 else P["iron_l"])
    vline(img, 14, 3, 5, P["iron_d"])
    return _done(img)

def staff(orb="purple", wood="wood", big=False):
    img = canvas(16, 16)
    for i in range(11):
        px(img, 3 + i // 1 * 0 + i, 14 - i, P[wood]) if False else px(img, 3 + i, 14 - i, P[wood])
    r = 3 if big else 2.4
    shade_ellipse(img, 12, 4, r, r, P[orb], P[orb + "_l"], P[orb + "_d"])
    px(img, 11, 3, P["white"])
    if big:
        for (x, y) in ((8, 2), (15, 7), (14, 1)):
            px(img, x, y, P["gold_l"])
    return _done(img)

def wand():
    img = canvas(16, 16)
    for i in range(9):
        px(img, 3 + i, 14 - i, P["wood_l"])
    for (x, y, c) in ((12, 2, "blue_l"), (13, 3, "blue"), (11, 3, "blue_l"), (12, 4, "blue"), (13, 1, "white"), (12, 3, "white"), (14, 4, "blue_d"), (11, 5, "blue_d")):
        px(img, x, y, P[c])
    return _done(img)

def dagger(twin=False):
    img = canvas(16, 16)
    def one(ox, oy):
        for i in range(6):
            px(img, ox + 5 + i, oy + 9 - i, P["iron_l"]); px(img, ox + 6 + i, oy + 9 - i, P["iron_d"])
        hline(img, ox + 3, oy + 9, 4, P["gold_d"])
        px(img, ox + 3, oy + 11, P["brown"]); px(img, ox + 4, oy + 10, P["brown"])
    if twin:
        one(-2, 3); one(1, -1)
    else:
        one(0, 1)
    return _done(img)

def bow():
    img = canvas(16, 16)
    for y in range(1, 15):
        x = 4 + int(5 * (1 - ((y - 8) / 7) ** 2))
        px(img, x, y, P["wood"]); px(img, x + 1, y, P["wood_l"])
    vline(img, 4, 1, 14, P["white"])
    for i in range(10):
        px(img, 2 + i, 8, P["iron_d"] if i > 7 else P["wood_l"])
    return _done(img)

def shield(kind="wood"):
    img = canvas(16, 16)
    if kind == "wood":
        shade_ellipse(img, 8, 8, 6.5, 6.5, P["wood"], P["wood_l"], P["wood_d"])
        vline(img, 8, 2, 12, P["wood_d"]); vline(img, 5, 3, 10, P["wood_d"]); vline(img, 11, 3, 10, P["wood_d"])
        rect(img, 7, 7, 3, 3, P["iron"])
    else:
        for y in range(2, 15):
            half = 6 if y < 9 else max(1, 6 - (y - 8))
            for x in range(8 - half, 8 + half):
                px(img, x, y, P["iron_l"] if x < 7 else P["iron"])
        vline(img, 8, 3, 10, P["blue"]); hline(img, 4, 6, 8, P["blue"])
    return _done(img)

def helmet(kind="iron"):
    img = canvas(16, 16)
    if kind == "hood":
        for y in range(2, 14):
            half = min(6, 2 + y // 2)
            for x in range(8 - half, 8 + half):
                px(img, x, y, P["brown_l"] if x < 8 else P["brown"])
        rect(img, 5, 7, 6, 5, P["outline"])
        return _done(img)
    for y in range(3, 12):
        half = int(6 * (1 - ((11 - y) / 9) ** 2) ** 0.5) + 1
        for x in range(8 - half, 8 + half):
            px(img, x, y, P["iron_l"] if x < 7 and y < 7 else P["iron"])
    hline(img, 2, 11, 12, P["iron_d"])
    rect(img, 5, 8, 6, 2, P["outline"])
    vline(img, 8, 9, 3, P["iron_d"])
    if kind == "fancy":
        for i in range(4):
            px(img, 8 + i, 2 - i // 2 + 1, P["red"])
    return _done(img)

def chest(kind="linen"):
    img = canvas(16, 16)
    cols = {"linen": ("cream", "wall_d"), "mail": ("iron", "iron_d"), "arcane": ("purple", "purple_d"), "plate": ("iron_l", "iron")}[kind]
    rect(img, 4, 3, 8, 11, P[cols[0]])
    rect(img, 2, 3, 3, 5, P[cols[0]]); rect(img, 11, 3, 3, 5, P[cols[0]])
    vline(img, 11, 4, 10, P[cols[1]])
    rect(img, 6, 3, 4, 2, P["outline"])
    if kind == "mail":
        for y in range(6, 13, 2):
            for x in range(5 + (y // 2) % 2, 11, 2):
                px(img, x, y, P["iron_d"])
    if kind == "arcane":
        vline(img, 8, 5, 9, P["gold"]); px(img, 7, 9, P["gold"]); px(img, 9, 9, P["gold"])
    if kind == "linen":
        hline(img, 4, 10, 8, P["wood"])
    return _done(img)

def pants(kind="leather"):
    img = canvas(16, 16)
    c, d = {"leather": ("brown_l", "brown"), "iron": ("iron", "iron_d"), "silver": ("iron_l", "iron")}[kind]
    rect(img, 4, 2, 8, 4, P[c])
    rect(img, 4, 6, 3, 8, P[c]); rect(img, 9, 6, 3, 8, P[d])
    hline(img, 4, 2, 8, P["wood_dd"] if kind == "leather" else P["iron_d"])
    if kind != "leather":
        hline(img, 4, 9, 3, P[d]); hline(img, 9, 9, 3, P["iron_dd"])
    return _done(img)

def boots(kind="old"):
    img = canvas(16, 16)
    c, d = {"old": ("brown", "brown_d"), "wind": ("green_l", "green")}[kind]
    for ox in (2, 8):
        rect(img, ox + 1, 3, 4, 8, P[c])
        rect(img, ox + 1, 10, 6, 3, P[c])
        hline(img, ox + 1, 12, 6, P[d])
    if kind == "wind":
        for (x, y) in ((1, 4), (2, 6), (7, 4)):
            px(img, x, y, P["white"])
    return _done(img)

def ring(gem="red", band="gold"):
    img = canvas(16, 16)
    ellipse(img, 8, 10, 5, 4, P[band])
    ellipse(img, 8, 10, 3, 2.2, (0, 0, 0, 0))
    for y in range(16):
        for x in range(16):
            if in_ellipse(x, y, 8, 10, 3, 2.2):
                img.putpixel((x, y), (0, 0, 0, 0))
    shade_ellipse(img, 8, 5, 2.6, 2.6, P[gem], P[gem + "_l"], P[gem + "_d"])
    return _done(img)

def amulet(kind="fang"):
    img = canvas(16, 16)
    for i in range(7):
        px(img, 3 + i // 1 if False else 3 + i, 2 + i // 2 * 1 + (1 if i > 3 else 0), P["brown"])
        px(img, 12 - i, 2 + i // 2 + (1 if i > 3 else 0), P["brown"])
    if kind == "fang":
        for i in range(5):
            hline(img, 7, 7 + i, max(1, 3 - i // 2), P["cream"])
    elif kind == "feather":
        for i in range(7):
            px(img, 8, 6 + i, P["white"]); px(img, 7, 7 + i, P["foam"]); px(img, 9, 6 + i, P["foam"])
    else:  # cáliz
        shade_ellipse(img, 8, 9, 3, 3, P["purple"], P["purple_l"], P["purple_d"])
        px(img, 6, 9, P["red_l"]); px(img, 10, 9, P["blue_l"]); px(img, 8, 11, P["green_l"])
    return _done(img)

def potion(c="red", big=False):
    img = canvas(16, 16)
    rect(img, 6, 2, 4, 2, P["wood_l"])
    rect(img, 7, 4, 2, 2, P["foam"])
    r = 5 if big else 4.5
    shade_ellipse(img, 8, 10, r, r, P[c], P[c + "_l"], P[c + "_d"])
    px(img, 6, 8, P["white"])
    if big:
        px(img, 10, 11, P["gold_l"]); px(img, 7, 12, P["gold_l"])
    return _done(img)

ICONS = {
    "espada_oxidada": lambda: sword(blade="path", hilt="wood"),
    "hacha_lenador": axe,
    "espada_hierro": lambda: sword(),
    "mandoble_yunque": lambda: sword(length=12, wide=True, guard="red"),
    "baston_aprendiz": lambda: staff("green"),
    "vara_cristal": wand,
    "baston_astral": lambda: staff("purple", "wood_d", big=True),
    "daga_gastada": lambda: dagger(),
    "dagas_gemelas": lambda: dagger(True),
    "arco_niebla": bow,
    "escudo_madera": lambda: shield("wood"),
    "escudo_hierro": lambda: shield("iron"),
    "capucha_cuero": lambda: helmet("hood"),
    "casco_hierro": lambda: helmet("iron"),
    "tunica_lino": lambda: chest("linen"),
    "cota_malla": lambda: chest("mail"),
    "tunica_arcana": lambda: chest("arcane"),
    "pantalon_cuero": lambda: pants("leather"),
    "grebas_hierro": lambda: pants("iron"),
    "botas_gastadas": lambda: boots("old"),
    "botas_viento": lambda: boots("wind"),
    "anillo_vigor": lambda: ring("red"),
    "anillo_mente": lambda: ring("blue"),
    "amuleto_colmillo": lambda: amulet("fang"),
    "colgante_pluma": lambda: amulet("feather"),
    "anillo_caliz": lambda: amulet("caliz"),
    "pocion_vida": lambda: potion("red"),
    "pocion_mana": lambda: potion("blue"),
    "elixir": lambda: potion("purple", True),
    # genéricos por espacio (para ítems cargados en el backoffice sin ícono propio)
    "_weapon": lambda: sword(),
    "_shield": lambda: shield("iron"),
    "_head": lambda: helmet("fancy"),
    "_chest": lambda: chest("plate"),
    "_legs": lambda: pants("silver"),
    "_feet": lambda: boots("old"),
    "_accessory": lambda: ring("green"),
    "_none": lambda: potion("green"),
}

def build():
    for name, fn in ICONS.items():
        save(fn(), f"items/{name}.png")

if __name__ == "__main__":
    build()
    print("items ok")
