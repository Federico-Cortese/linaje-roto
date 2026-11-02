"""Personajes 16x24: jugador (4 direcciones x 3 cuadros) y NPCs."""
from lib import *

# Leyenda: o contorno, h pelo, H pelo sombra, s piel, S piel sombra, E ojo,
# c ropa, C ropa sombra, B cinturón, p pantalón, P pantalón sombra, b botas, w blanco
# Mitad izquierda (8 px) de la vista de frente: se espeja.
DOWN_HALF = [
    "........",  # 0
    "....oooo",  # 1
    "...ohhhh",  # 2
    "..ohhhhh",  # 3
    ".ohhhhhh",  # 4
    ".ohhhHhh",  # 5
    ".ohhssss",  # 6
    ".ohsssss",  # 7
    ".ohssEss",  # 8
    ".ohssEss",  # 9
    "..osssss",  # 10
    "...ooSss",  # 11
    "..occccc",  # 12
    ".occcccc",  # 13
    ".occCccc",  # 14
    ".osCcccc",  # 15
    ".osBBBBB",  # 16
    "..oppppp",  # 17
    "..opppPp",  # 18
    "..opppo.",  # 19
    "..opppo.",  # 20
    "..obbbo.",  # 21
    "..ooooo.",  # 22
    "........",  # 23
]

UP_HALF = DOWN_HALF[:6] + [
    ".ohhhhhh",  # 6
    ".ohhhhhh",  # 7
    ".ohhhHhh",  # 8
    ".ohhhhhh",  # 9
    "..ohhhhh",  # 10
    "...ooSss",  # 11
] + [
    "..occccc",
    ".occcccc",
    ".occcccc",
    ".osccccc",
    ".osBBBBB",
] + DOWN_HALF[17:]

SIDE = [
    "................",  # 0
    ".....oooooo.....",  # 1
    "....ohhhhhhoo...",  # 2
    "...ohhhhhhhhho..",  # 3
    "..ohhhhhhhhhhho.",  # 4
    "..ohhhhhHhhhhho.",  # 5
    "..ohhhhhhsssso..",  # 6
    "..ohhhhhssssso..",  # 7
    "..ohhhhssssEso..",  # 8
    "..ohhhhssssEso..",  # 9
    "...ohhhsssssso..",  # 10
    "....ooooSssoo...",  # 11
    "....occcccco....",  # 12
    "...occcccccco...",  # 13
    "...occCcccco....",  # 14
    "...ocCcsscco....",  # 15
    "...oBBBBBBBo....",  # 16
    "....oppppppo....",  # 17
    "....opppPpo.....",  # 18
    "....opppppo.....",  # 19
    "....oppopppo....",  # 20
    "....obbobbbo....",  # 21
    "....oooooooo....",  # 22
    "................",  # 23
]

SIDE_WALK_A = SIDE[:19] + [
    "...opppoppo.....",
    "..oppo..oppo....",
    "..obbo..obbo....",
    "..oooo..oooo....",
    "................",
]
SIDE_WALK_B = SIDE[:19] + [
    "....opppppo.....",
    ".....oppppo.....",
    ".....obbbbo.....",
    ".....oooooo.....",
    "................",
]

def _walk_front(rows, left_up):
    """Paso de frente/espalda: una pierna sube un píxel."""
    rows = [list(r) for r in rows]
    cols = range(0, 8) if left_up else range(8, 16)
    for y in range(19, 23):
        for x in cols:
            rows[y][x] = rows[y + 1][x] if y + 1 < 23 else "."
    for x in cols:
        rows[22][x] = "."
    # cerrar la bota que subió
    for x in cols:
        if rows[21][x] == "b":
            rows[21][x] = "o"
        if rows[20][x] == "p" and rows[21][x] == "o":
            rows[20][x] = "b"
    return ["".join(r) for r in rows]

def palette(skin="skin", hair="brown", hair_d="brown_d", cloth="blue", cloth_d="blue_d", pants="brown_d", pants_d="outline", belt="wood_dd", boots="wood_dd"):
    return {
        "o": P["outline"], "h": P[hair], "H": P[hair_d], "s": P[skin], "S": P[skin + "_d"] if skin + "_d" in P else P["skin_d"],
        "E": P["outline"], "c": P[cloth], "C": P[cloth_d], "B": P[belt], "p": P[pants], "P": P[pants_d], "b": P[boots], "w": P["white"],
    }

def person_frames(pal, extra=None):
    """Devuelve 12 cuadros: filas abajo, arriba, izquierda, derecha; 3 cuadros (quieto, paso A, paso B)."""
    down = mirror_rows(DOWN_HALF)
    up = mirror_rows(UP_HALF)
    sets = {
        "down": [down, _walk_front(down, True), _walk_front(down, False)],
        "up": [up, _walk_front(up, True), _walk_front(up, False)],
        "right": [SIDE, SIDE_WALK_A, SIDE_WALK_B],
    }
    frames = {}
    for key, rows_list in sets.items():
        frames[key] = []
        for rows in rows_list:
            img = from_ascii(rows, pal, 16)
            if extra:
                extra(img, key)
            frames[key].append(img)
    frames["left"] = [flip(f) for f in frames["right"]]
    ordered = []
    for key in ("down", "up", "left", "right"):
        ordered += frames[key]
    return ordered

# --- Accesorios de NPCs ---
def add_beard(color):
    def f(img, view):
        if view == "down":
            for y, xs in ((10, range(3, 13)), (11, range(4, 12)), (12, range(5, 11))):
                for x in xs:
                    if img.getpixel((x, y))[3] > 0:
                        img.putpixel((x, y), P[color])
            img.putpixel((7, 10), P["skin_d"]); img.putpixel((8, 10), P["skin_d"])
        elif view == "right":
            for y, xs in ((9, range(8, 13)), (10, range(7, 13)), (11, range(8, 12))):
                for x in xs:
                    if img.getpixel((x, y))[3] > 0 and img.getpixel((x, y)) != P["outline"]:
                        img.putpixel((x, y), P[color])
    return f

def add_wizard_hat(color, color_d, band="gold"):
    def f(img, view):
        # ala del sombrero
        hline(img, 1, 5, 14, P["outline"])
        hline(img, 2, 4, 12, P[color_d])
        # cono
        for i, (x0, w) in enumerate(((4, 8), (5, 6), (6, 4), (7, 3), (8, 2))):
            hline(img, x0, 3 - i, w, P[color])
        hline(img, 4, 3, 8, P[band])
        px(img, 9, -1 + 0, P[color])
        outline_rows = img.copy()
    return f

def add_hood(color, color_d):
    def f(img, view):
        for y in range(1, 12):
            for x in range(16):
                c = img.getpixel((x, y))
                if c == P["brown"] or c == P["brown_d"]:
                    img.putpixel((x, y), P[color] if y < 9 else P[color_d])
        if view == "down":
            # sombra sobre los ojos: mascara
            for x in range(3, 13):
                if img.getpixel((x, 7))[3] > 0 and img.getpixel((x, 7)) != P["outline"]:
                    img.putpixel((x, 7), P[color_d])
            for x in range(3, 13):
                if img.getpixel((x, 10)) not in (P["outline"],) and img.getpixel((x, 10))[3] > 0:
                    img.putpixel((x, 10), P["outline"] if x in (4, 11) else P["roof_g_d"])
    return f

def add_apron(color):
    def f(img, view):
        if view == "down":
            rect(img, 5, 13, 6, 6, P[color])
            hline(img, 5, 13, 6, P["outline"]) if False else None
    return f

def add_dark_circles():
    """Ojeras de no dormir desde la Quiebra."""
    def f(img, view):
        if view == "down":
            for x in (5, 10):
                px(img, x, 10, P["purple_d"])
        elif view == "right":
            px(img, 11, 10, P["purple_d"])
    return f

def add_miner_helmet(lamp=True):
    """Casco de minero amarillo con lámpara."""
    def f(img, view):
        for y in range(1, 6):
            for x in range(16):
                c = img.getpixel((x, y))
                if c[3] > 0 and c != P["outline"]:
                    img.putpixel((x, y), P["gold"] if y > 2 else P["gold_l"])
        hline(img, 1, 6, 14, P["gold_d"])
        if lamp and view == "down":
            rect(img, 7, 2, 2, 2, P["white"])
        elif lamp and view == "right":
            rect(img, 12, 3, 2, 2, P["white"])
    return f

def combine(*fs):
    def f(img, view):
        for g in fs:
            if g:
                g(img, view)
    return f

PLAYER_PAL = palette(hair="brown", hair_d="brown_d", cloth="green", cloth_d="green_d", pants="brown_d", pants_d="wood_dd")

NPCS = {
    "mirta": (palette(hair="stone_l", hair_d="stone", cloth="red", cloth_d="red_d", pants="red_d", pants_d="roof_r_d"), add_apron("cream")),
    "bautista": (palette(hair="black", hair_d="outline", cloth="cream", cloth_d="wall_d", pants="wood_d", pants_d="wood_dd"), combine(add_apron("wood_l"), add_beard("black"))),
    "orvan": (palette(hair="stone_l", hair_d="stone", cloth="roof_r_d", cloth_d="red_d", pants="wood_dd", pants_d="outline"), combine(add_apron("wood_d"), add_beard("stone_l"))),
    "fen": (palette(hair="gold", hair_d="gold_d", cloth="purple", cloth_d="purple_d", pants="purple_d", pants_d="roof_p_d"), add_wizard_hat("purple", "purple_d")),
    "nilo": (palette(hair="brown", hair_d="brown_d", cloth="roof_g", cloth_d="roof_g_d", pants="roof_g_d", pants_d="outline"), add_hood("roof_g_l", "roof_g")),
    "aldeano": (palette(hair="gold_d", hair_d="wood_d", cloth="roof_o", cloth_d="roof_o_d", pants="wood_d", pants_d="wood_dd"), None),
    "aldeana": (palette(hair="red_d", hair_d="brown_d", cloth="blue_l", cloth_d="blue", pants="blue_d", pants_d="roof_b_d"), None),
    "guardia": (palette(hair="iron_d", hair_d="iron_dd", cloth="iron", cloth_d="iron_d", pants="iron_dd", pants_d="outline"), None),
    "ilse": (palette(hair="white", hair_d="stone_l", cloth="roof_b", cloth_d="roof_b_d", pants="roof_b_d", pants_d="outline"), add_dark_circles()),
    # Paso del Cuervo
    "tora": (palette(hair="red", hair_d="red_d", cloth="green_d", cloth_d="leaf_dd", pants="brown_d", pants_d="wood_dd"), add_apron("cream")),
    "brida": (palette(hair="black", hair_d="outline", cloth="roof_r_d", cloth_d="red_d", pants="wood_dd", pants_d="outline"), add_apron("wood_d")),
    "gaspar": (palette(hair="gold_d", hair_d="wood_d", cloth="roof_o", cloth_d="roof_o_d", pants="wood_d", pants_d="wood_dd"), combine(add_hood("purple", "purple_d"), add_beard("gold_d"))),
    "tadeo": (palette(hair="white", hair_d="stone_l", cloth="iron_d", cloth_d="iron_dd", pants="brown_d", pants_d="wood_dd"), combine(add_miner_helmet(False), add_beard("white"))),
    "lina": (palette(hair="brown_l", hair_d="brown", cloth="blue_d", cloth_d="roof_b_d", pants="wood_d", pants_d="wood_dd"), add_hood("stone", "stone_d")),
    "nico": (palette(hair="brown", hair_d="brown_d", cloth="iron_d", cloth_d="iron_dd", pants="brown_d", pants_d="wood_dd"), add_miner_helmet(True)),
}

def make_moco():
    """Moco, el slime parlante: 16x16, 2 cuadros."""
    frames = []
    for squash in (0, 1):
        img = canvas(16, 16)
        ry = 5.5 - squash * 0.5
        rx = 6.5 + squash * 0.5
        cy = 10 + squash * 0.5
        shade_ellipse(img, 8, cy, rx, ry, P["slime"], P["slime_l"], P["slime_d"])
        px(img, 5, int(cy) - 1, P["outline"]); px(img, 5, int(cy), P["outline"])
        px(img, 10, int(cy) - 1, P["outline"]); px(img, 10, int(cy), P["outline"])
        hline(img, 7, int(cy) + 2, 2, P["slime_dd"])
        px(img, 4, int(cy) - 3, P["white"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def build():
    save(sheet(person_frames(PLAYER_PAL), 3), "characters/player.png")
    for name, (pal, extra) in NPCS.items():
        frames = person_frames(pal, extra)
        # NPCs: guardamos solo mirando abajo (3 cuadros) + izquierda/derecha
        save(sheet(frames, 3), f"characters/npc_{name}.png")
    save(make_moco(), "characters/moco.png")

if __name__ == "__main__":
    build()
    print("chars ok")
