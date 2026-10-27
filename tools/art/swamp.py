"""Pantano Lodazal: objetos del mapa, enemigos, fondo de combate, materiales y marcas de misión."""
import math
from lib import *
from objects import building, tree

# ---------- objetos del mapa ----------
def dead_tree(seed=3):
    img = canvas(32, 42)
    rng = noise_rng(seed)
    rect(img, 13, 18, 6, 22, P["brown_d"])
    vline(img, 13, 18, 22, P["brown"])
    rect(img, 10, 38, 12, 3, P["brown_d"])
    # ramas retorcidas
    for (x0, y0, dx, dy, n) in ((15, 20, -1, -1, 9), (17, 16, 1, -1, 10), (16, 10, -1, -1, 6), (18, 24, 1, -1, 7)):
        x, y = x0, y0
        for i in range(n):
            rect(img, x, y, 2, 2, P["brown_d"] if i % 3 else P["brown"])
            x += dx
            y += dy if i % 2 == 0 else 0
    # musgo colgante
    for _ in range(8):
        x = rng.randrange(6, 26)
        y = rng.randrange(6, 18)
        if img.getpixel((x, y))[3] > 0:
            for j in range(rng.randrange(2, 5)):
                px(img, x, y + j, P["sgrass_l"] if j < 2 else P["sgrass"])
    outline(img)
    return img

def reeds():
    img = canvas(16, 20)
    rng = noise_rng(9)
    for i in range(7):
        x = 2 + i * 2
        h = rng.randrange(9, 16)
        for j in range(h):
            px(img, x + (1 if j > h * 0.7 and i % 2 else 0), 19 - j, P["reed_l"] if j > h - 3 else P["reed"])
        if i % 2 == 0:
            rect(img, x, 19 - h - 2, 2, 3, P["brown"])
    outline(img)
    return img

def toadstools():
    img = canvas(16, 12)
    for (x, y, r) in ((5, 6, 3), (11, 7, 2.5)):
        rect(img, int(x) - 1, y, 2, 5, P["cream"])
        ellipse(img, x, y, r + 1, r * 0.7, P["purple"])
        px(img, int(x) - 1, y - 1, P["white"])
    outline(img)
    return img

def hut():
    """Casa de Ilse sobre pilotes."""
    img = building(72, 64, "roof_p", wall="wood", sign="star", windows=2, roof_h=34, beams=False, seed=8)
    out = canvas(72, 74)
    out.alpha_composite(img, (0, 0))
    for x in (8, 30, 50, 62):
        rect(out, x, 62, 3, 11, P["wood_dd"])
    rect(out, 4, 62, 64, 2, P["wood_d"])
    return out

def cauldron():
    img = canvas(20, 16)
    ellipse(img, 10, 9, 8, 6, P["iron_dd"])
    ellipse(img, 10, 5, 8, 2, P["green"])
    px(img, 8, 4, P["green_l"]); px(img, 12, 5, P["green_l"])
    rect(img, 3, 13, 2, 3, P["iron_dd"]); rect(img, 15, 13, 2, 3, P["iron_dd"])
    outline(img)
    return img

# ---------- enemigos (hojas de 2 cuadros) ----------
def frog():
    frames = []
    for f in range(2):
        img = canvas(32, 26)
        dy = -3 if f else 0
        shade_ellipse(img, 16, 17 + dy, 11, 7, P["green"], P["green_l"], P["green_d"])
        ellipse(img, 16, 19 + dy, 7, 3, P["cream"])
        # patas
        if f:
            rect(img, 4, 18, 5, 3, P["green_d"]); rect(img, 23, 18, 5, 3, P["green_d"])
        else:
            rect(img, 5, 21, 6, 3, P["green_d"]); rect(img, 21, 21, 6, 3, P["green_d"])
        # ojos saltones
        for ex in (10, 17):
            ellipse(img, ex + 1.5, 10 + dy, 3, 3, P["green_l"])
            rect(img, ex + 1, 9 + dy, 2, 2, P["black"])
        # manchas venenosas
        for (x, y) in ((12, 14), (20, 15), (16, 12)):
            px(img, x, y + dy, P["purple"]); px(img, x + 1, y + dy, P["purple_l"])
        hline(img, 9, 16 + dy, 6, P["red_d"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def mosquito():
    frames = []
    for f in range(2):
        img = canvas(34, 30)
        dy = 1 if f else 0
        # alas
        wy = 5 if f else 9
        for (cx,) in ((12,), (20,)):
            ellipse(img, cx, wy, 6, 4, (220, 235, 255, 150))
        # cuerpo
        shade_ellipse(img, 17, 15 + dy, 7, 4, P["stone_d"], P["stone"], P["stone_dd"])
        shade_ellipse(img, 25, 18 + dy, 5, 4, P["red_d"], P["red"], P["outline"])  # abdomen lleno
        shade_ellipse(img, 9, 13 + dy, 4, 4, P["stone_d"], P["stone"], P["stone_dd"])
        rect(img, 7, 11 + dy, 2, 2, P["red"])
        # aguijón
        for i in range(7):
            px(img, 4 - i // 2, 15 + i // 2 + dy, P["outline"])
        # patas
        for x in (12, 16, 20):
            for j in range(6):
                px(img, x + j // 3, 18 + j + dy, P["outline"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def scarecrow():
    frames = []
    for f in range(2):
        img = canvas(34, 46)
        lean = 1 if f else 0
        # poste
        rect(img, 16, 18, 3, 28, P["wood_d"])
        # brazos (palo)
        rect(img, 3, 20 + lean, 28, 3, P["wood"])
        # ropa
        rect(img, 10, 18, 14, 16, P["blue_d"])
        rect(img, 10, 18, 14, 2, P["blue"])
        for (x, y) in ((12, 24), (19, 28)):
            rect(img, x, y, 3, 3, P["red_d"])  # parches
        # paja de las mangas y abajo
        for x in (3, 4, 29, 30):
            for j in range(4):
                px(img, x, 23 + j + lean, P["gold"])
        for x in range(11, 23, 2):
            vline(img, x, 34, 3, P["gold"])
        # cabeza de bolsa
        shade_ellipse(img, 17, 12, 7, 7, P["path"], P["path_l"], P["path_d"])
        rect(img, 13, 10, 2, 2, P["black"]); rect(img, 19, 10, 2, 2, P["black"])
        for i in range(6):
            px(img, 14 + i, 15 + (i % 2), P["black"])
        # sombrero
        rect(img, 7, 5, 20, 2, P["brown_d"])
        rect(img, 11, 0, 12, 6, P["brown"])
        # ojos que brillan (encantado)
        if f:
            px(img, 13, 10, P["gold_l"]); px(img, 19, 10, P["gold_l"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def witch():
    frames = []
    for f in range(2):
        img = canvas(48, 56)
        bob = 1 if f else 0
        # escoba
        for i in range(30):
            px(img, 8 + i, 44 - i // 6 + bob, P["wood"])
        for j in range(7):
            hline(img, 34, 37 + j + bob, 8, P["gold_d"] if j % 2 else P["gold"])
        # vestido
        for y in range(22, 46):
            half = 6 + (y - 22) // 2
            hline(img, 22 - half, y + bob, half * 2, P["purple_d"] if y % 5 else P["roof_p_d"])
        # cara verde
        shade_ellipse(img, 22, 17 + bob, 6, 6, P["witch"], P["green_l"], P["witch_d"])
        rect(img, 18, 16 + bob, 2, 2, P["gold_l"]); rect(img, 23, 16 + bob, 2, 2, P["gold_l"])
        rect(img, 15, 18 + bob, 3, 2, P["witch_d"])  # nariz
        hline(img, 19, 21 + bob, 5, P["black"])
        # pelo
        for x in (15, 16, 28, 29):
            vline(img, x, 14 + bob, 12, P["stone_d"])
        # sombrero
        hline(img, 10, 11 + bob, 24, P["black"]); hline(img, 11, 12 + bob, 22, P["roof_g_d"])
        for i in range(10):
            hline(img, 16 + i // 2, 10 - i + bob, 12 - i, P["black"] if i % 3 else P["roof_g_d"])
        rect(img, 17, 9 + bob, 10, 2, P["green"])  # cinta
        # mano con chispa
        rect(img, 33, 26 + bob, 3, 3, P["witch"])
        if f:
            for (x, y) in ((37, 23), (39, 25), (36, 21)):
                px(img, x, y, P["green_l"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def battle_bg_swamp():
    w, h = 320, 180
    img = canvas(w, h)
    rng = noise_rng(17)
    for y in range(h):
        t = y / 110
        c = tuple(int(a * (1 - t) + b * t) for a, b in zip((120, 140, 120), (170, 186, 150))) + (255,)
        hline(img, 0, y, w, c if y < 110 else P["sgrass"])
    # niebla lejana: árboles muertos en silueta
    for x0 in range(-10, w + 10, 26):
        hh = rng.randrange(30, 52)
        col = (96, 112, 92, 255)
        rect(img, x0 + 10, 108 - hh, 4, hh, col)
        for k in range(3):
            yy = 108 - hh + 6 + k * 9
            hline(img, x0 + 4 + k * 2, yy, 16 - k * 3, col)
    for y in range(110, h):
        for x in range(w):
            r = rng.random()
            px(img, x, y, P["sgrass"] if r > 0.1 else (P["sgrass_l"] if r > 0.05 else P["sgrass_d"]))
    # charcos del pantano
    for (cx, cy, rx, ry) in ((60, 150, 40, 8), (250, 160, 55, 10), (170, 130, 30, 5)):
        ellipse(img, cx, cy, rx, ry, P["bog"])
        ellipse(img, cx - 5, cy - 1, rx * 0.6, ry * 0.5, P["bog_l"])
    # barro en el medio
    for y in range(120, 170):
        half = 36 + (y - 120) * 2
        for x in range(w // 2 - half, w // 2 + half):
            if rng.random() > 0.2:
                px(img, x, y, P["mud"] if rng.random() > 0.15 else P["mud_d"])
    # niebla baja
    for y in range(96, 122):
        a = int(70 * (1 - abs(y - 108) / 14))
        hline(img, 0, y, w, (210, 225, 205, max(0, a)))
    for (x, y) in ((-8, 70), (276, 74)):
        img.alpha_composite(scale(dead_tree(x + 40), 2), (x, y))
    return img

# ---------- materiales (íconos 16x16) ----------
def _icon():
    return canvas(16, 16)

def mat_gel():
    img = _icon()
    shade_ellipse(img, 8, 10, 6, 4.5, P["slime"], P["slime_l"], P["slime_d"])
    px(img, 6, 8, P["white"])
    return outline(img)

def mat_espora():
    img = _icon()
    for (x, y, r) in ((5, 6, 2.5), (11, 5, 2), (8, 11, 3)):
        shade_ellipse(img, x, y, r, r, P["purple_l"], P["white"], P["purple"])
    return outline(img)

def mat_colmillo():
    img = _icon()
    for i in range(10):
        hline(img, 6 + i // 4, 3 + i, max(1, 4 - i // 3), P["cream"] if i < 8 else P["wall_d"])
    return outline(img)

def mat_corona():
    img = _icon()
    rect(img, 2, 8, 12, 5, P["gold"])
    for i in range(4):
        rect(img, 2 + i * 3 + (1 if i else 0), 5, 2, 3, P["gold"])
    hline(img, 2, 12, 12, P["gold_d"])
    px(img, 5, 10, P["red"]); px(img, 10, 10, P["blue_l"])
    return outline(img)

def mat_anca():
    img = _icon()
    for i in range(9):
        rect(img, 3 + i, 11 - i // 2, 3, 3, P["green"] if i < 7 else P["cream"])
    rect(img, 11, 5, 3, 2, P["cream"])
    return outline(img)

def mat_ala():
    img = _icon()
    ellipse(img, 8, 8, 6, 3.5, (210, 230, 255, 200))
    for i in range(10):
        px(img, 3 + i, 8 - (i % 3 == 0), P["stone_d"])
    return outline(img)

def mat_paja():
    img = _icon()
    for i in range(6):
        for j in range(11):
            px(img, 4 + i + (j // 5), 3 + j, P["gold"] if (i + j) % 3 else P["gold_d"])
    hline(img, 4, 8, 8, P["red_d"])
    px(img, 6, 5, P["gold_l"]); px(img, 9, 12, P["green_l"])
    return outline(img)

def mat_escoba():
    img = _icon()
    for i in range(10):
        px(img, 2 + i, 2 + i, P["wood"])
    for j in range(5):
        hline(img, 10, 10 + j, 5, P["gold"] if j % 2 else P["gold_d"])
    return outline(img)

MATERIALS = {
    "gel_slime": mat_gel, "espora_hongo": mat_espora, "colmillo_lobo": mat_colmillo, "corona_gelatina": mat_corona,
    "anca_rana": mat_anca, "ala_mosquito": mat_ala, "paja_encantada": mat_paja, "escoba_bruja": mat_escoba,
    "_material": mat_gel,
}

# ---------- marcas de misión (3 cuadros de 12x16: !, ? listo, ? en curso) ----------
def quest_marks():
    frames = []
    for kind in ("avail", "ready", "progress"):
        img = canvas(12, 16)
        fill = P["gold"] if kind != "progress" else P["stone"]
        light = P["gold_l"] if kind != "progress" else P["stone_l"]
        if kind == "avail":
            rect(img, 4, 1, 4, 9, fill)
            vline(img, 4, 1, 9, light)
            rect(img, 4, 12, 4, 3, fill)
        else:
            rect(img, 3, 1, 6, 2, fill)
            rect(img, 7, 2, 3, 4, fill)
            rect(img, 5, 6, 3, 3, fill)
            rect(img, 5, 12, 3, 3, fill)
            hline(img, 3, 1, 6, light)
            px(img, 2, 3, fill); px(img, 2, 4, fill)
        outline(img)
        frames.append(img)
    return sheet(frames, 3)

def build():
    for name, fn in (("dead_tree", dead_tree), ("reeds", reeds), ("toadstools", toadstools), ("house_ilse", hut), ("cauldron", cauldron)):
        save(fn(), f"objects/{name}.png")
    save(dead_tree(11), "objects/dead_tree2.png")
    save(frog(), "battle/enemy_rana_venenosa.png")
    save(mosquito(), "battle/enemy_mosquito_colosal.png")
    save(scarecrow(), "battle/enemy_espantapajaros.png")
    save(witch(), "battle/enemy_bruja_cenagosa.png")
    w = witch()
    save(w, "objects/bruja_map.png")
    save(battle_bg_swamp(), "battle/bg_swamp.png")
    for name, fn in MATERIALS.items():
        save(fn(), f"items/{name}.png")
    save(quest_marks(), "ui/quest_marks.png")

if __name__ == "__main__":
    build()
    print("swamp ok")
