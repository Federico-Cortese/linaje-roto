"""Personajes 16x24 del mapa: jugador (4 direcciones x 3 cuadros), NPCs y Moco.

Hoja de 3 columnas x 4 filas (filas: abajo, arriba, izquierda, derecha; columnas: quieto,
paso A, paso B). tools/godot_gen/gen_assets.gd la corta así: no cambiar el orden.

Leyenda de las plantillas:
  o contorno   h/H/j pelo (medio, sombra, luz)   s/S piel (luz, sombra)   e ojo
  g/G/k ropa (medio, sombra, luz)   v/V chaleco (o ropa si no tiene)   B cinturón   y hebilla
  p/P pantalón (medio, sombra)   b/n botas (medio, sombra)
Luz de arriba a la izquierda: el lado izquierdo del cuerpo va un escalón más claro."""
from lib import *

DOWN = [
    "................",
    ".....oooooo.....",
    "...oojjhhhhoo...",
    "..ojjjhhhhhhho..",
    "..ojhhhhhhhhHo..",
    ".ohhhhhhhhhhHHo.",
    ".ohhHhhhhhHhhHo.",
    ".oHhhsHhhHsshHo.",
    "..oHssssssssHo..",
    "..oSsessssesSo..",
    "..oSsessssesSo..",
    "..oSssssSSssSo..",
    "...oSssssssSo...",
    "...oGgkSSkgGo...",
    "..oGvgkkkkgVGo..",
    "..ogvgkkkkgVGo..",
    "..ogvgGkkGgVGo..",
    "..osBByBBBBBSo..",
    "...opppPPppPo...",
    "...oppPooppPo...",
    "...oppPooppPo...",
    "...obbnoobbno...",
    "...oooo..oooo...",
    "................",
]

UP = DOWN[:7] + [
    ".oHhhhhhhhhhhHo.",
    "..oHhhhhhhhhHo..",
    "..oHhhhhHhhhHo..",
    "..oHhhhhhhhhHo..",
    "..oHHhhhhhhHHo..",
    "...oSssssssSo...",
    "...oGgggggggo...",
    "..oGgggggggGGo..",
    "..oggggggggGGo..",
    "..oggggggggGGo..",
    "..osBBBBBBBBSo..",
] + DOWN[18:]

SIDE = [                                   # mirando a la derecha
    "................",
    ".....oooooo.....",
    "....ojjhhhhoo...",
    "...ojjhhhhhhho..",
    "..ojhhhhhhhhhho.",
    "..ohhhhhhhhhhho.",
    "..ohhhhhhhHhhho.",
    "..oHhhhhhhhhhho.",
    "..oHhhhhhhsssso.",
    "..oHhhsShssseso.",
    "..oHhhSShsssesso",
    "...oHhhhSssssSo.",
    "....oHhSSsssSo..",
    ".....oGkkkkgo...",
    "....oGGkkkgVo...",
    "....oGgkkgVVo...",
    "....oGgskgVVo...",
    "....oBBsByBBo...",
    ".....oppppPo....",
    ".....oppPPpo....",
    ".....opPoppo....",
    ".....onbobbo....",
    ".....oooooooo...",
    "................",
]

# Piernas de perfil al dar el paso (A: la de adelante clara; B: al revés)
SIDE_LEGS_A = [
    ".....oppppPo....",
    "....oppPopPPo...",
    "...oppo..oPPo...",
    "...obbo..onno...",
    "...oooo..oooo...",
]
SIDE_LEGS_B = [
    ".....oPPPPpo....",
    "....oPPpoPppo...",
    "...oPPo..oppo...",
    "...onno..obbo...",
    "...oooo..oooo...",
]

DOWN_HALF = [r[:8] for r in DOWN]          # mitad izquierda de frente (la usa el retrato de combate)


# ---------------------------------------------------------------- paleta
def _light(name):
    """El escalón más claro de un color de la paleta, si existe."""
    for cand in (name + "_l", name[:-2] if name.endswith("_d") else None, name[:-3] + "_d" if name.endswith("_dd") else None):
        if cand and cand in P:
            return P[cand]
    return P[name]


def palette(skin="skin", hair="brown", hair_d="brown_d", cloth="blue", cloth_d="blue_d", pants="slate", pants_d="slate_d",
            belt="wood_dd", boots="brown", boots_d="brown_d", vest=None, hair_l=None, cloth_l=None):
    """Colores de un personaje (nombres de la paleta de lib.py). vest = (medio, sombra) o None."""
    v, V = (P[vest[0]], P[vest[1]]) if vest else (P[cloth], P[cloth_d])
    return {
        "o": P["outline"], "e": P["outline"],
        "h": P[hair], "H": P[hair_d], "j": P[hair_l] if hair_l else _light(hair),
        "s": P[skin], "S": P[skin + "_d"] if skin + "_d" in P else P["skin_d"],
        "g": P[cloth], "G": P[cloth_d], "k": P[cloth_l] if cloth_l else _light(cloth),
        "v": v, "V": V, "B": P[belt], "y": P["gold"],
        "p": P[pants], "P": P[pants_d], "b": P[boots], "n": P[boots_d],
    }


PLAYER_PAL = palette(hair="brown", hair_d="brown_d", cloth="green", cloth_d="green_d", vest=("wood", "wood_d"))


# ---------------------------------------------------------------- caminata
def _shift_body(rows, dy=1, upto=18):
    """Baja dy px la cabeza y el torso (el cuerpo baja cuando el pie apoya)."""
    out = list(rows)
    top = list(rows[:upto + 1])
    for y in range(upto + 1):
        out[y] = "." * 16 if y < dy else top[y - dy]
    return out


def _step_front(rows, lift_right):
    """Paso de frente o de espalda: el cuerpo baja 1 px y una pierna se levanta 1 px."""
    rows = [list(r) for r in _shift_body(rows)]
    cols = range(8, 16) if lift_right else range(0, 8)
    for y in range(19, 22):
        for x in cols:
            rows[y][x] = rows[y + 1][x]
    for x in cols:
        rows[22][x] = "."
        if rows[21][x] in "bn":
            rows[21][x] = "o"
    return ["".join(r) for r in rows]


def _step_side(rows, legs, hand_dx):
    """Paso de perfil: cuerpo 1 px abajo, piernas abiertas y la mano que acompaña."""
    rows = _shift_body(rows)
    rows = [list(r) for r in rows[:18] + legs + rows[23:]]
    for x in range(16):
        if rows[17][x] == "s":
            rows[17][x] = "B"
            rows[17][min(15, max(0, x + hand_dx))] = "s"
            break
    return ["".join(r) for r in rows]


def person_frames(pal, extra=None):
    """12 cuadros en el orden de la hoja: abajo, arriba, izquierda, derecha (quieto, paso A, paso B).
    extra(img, vista) agrega accesorios; vista es 'down', 'up' o 'right' (izquierda = espejo)."""
    sets = {
        "down": [DOWN, _step_front(DOWN, True), _step_front(DOWN, False)],
        "up": [UP, _step_front(UP, False), _step_front(UP, True)],
        "right": [SIDE, _step_side(SIDE, SIDE_LEGS_A, 1), _step_side(SIDE, SIDE_LEGS_B, -1)],
    }
    frames = {}
    for view, rows_list in sets.items():
        frames[view] = []
        for k, rows in enumerate(rows_list):
            img = from_ascii(rows, pal, 16)
            if extra:
                extra(img, view, 1 if k else 0)
            frames[view].append(img)
    frames["left"] = [flip(f) for f in frames["right"]]
    out = []
    for view in ("down", "up", "left", "right"):
        out += frames[view]
    return out


# ---------------------------------------------------------------- accesorios de los NPCs
# Cada accesorio es f(img, vista, dy): dy = 1 en los cuadros de paso (el cuerpo está 1 px más abajo).
def _is(img, x, y, cols):
    return 0 <= x < 16 and 0 <= y < 24 and img.getpixel((x, y)) in cols


def _skin(pal_img, x, y):
    c = pal_img.getpixel((x, y))
    return c in (P["skin"], P["skin_d"])


def _outline_new(img, pts):
    """Contorno de 1 px alrededor de los píxeles nuevos, solo donde está vacío."""
    s = set(pts)
    for (x, y) in pts:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if q not in s and 0 <= q[0] < 16 and 0 <= q[1] < 24 and img.getpixel(q)[3] == 0:
                img.putpixel(q, P["outline"])


def add_beard(color):
    c = P[color]
    def f(img, view, dy):
        if view == "down":
            for y in (10, 11, 12):
                for x in range(3, 13):
                    side = x in (3, 12)                       # patillas
                    if _skin(img, x, y + dy) and (y > 10 or side):
                        img.putpixel((x, y + dy), c)
            img.putpixel((7, 11 + dy), P["outline"]); img.putpixel((8, 11 + dy), P["outline"])   # boca
        elif view == "right":
            for y in (10, 11, 12):
                for x in range(6, 15):
                    if _skin(img, x, y + dy) and not (y == 10 and x >= 12):
                        img.putpixel((x, y + dy), c)
    return f


def add_long_hair(color, color_d):
    """Pelo largo hasta los hombros (a los costados de la cara y atrás)."""
    def f(img, view, dy):
        pts = []
        if view == "down":
            for y in range(8, 15):
                for x in (2, 13):
                    pts.append((x, y + dy))
                if y >= 12:
                    pts += [(3, y + dy), (12, y + dy)]
        elif view == "up":
            for y in range(12, 15):
                for x in range(3, 13):
                    pts.append((x, y + dy))
        else:
            for y in range(11, 15):
                for x in range(3, 7):
                    pts.append((x, y + dy))
        for (x, y) in pts:
            img.putpixel((x, y), P[color] if x < 8 else P[color_d])
        _outline_new(img, pts)
    return f


def add_dress(color, color_d):
    """Pollera larga: tapa el pantalón y se abre un poco abajo."""
    def f(img, view, dy):
        pts = []
        y0 = 18 + dy
        for y in range(y0, 21):
            w = (y - y0)
            lo, hi = (4 - w, 12 + w) if view != "right" else (5 - w // 2, 12 + w // 2)
            for x in range(lo, hi):
                pts.append((x, y))
        for (x, y) in pts:
            img.putpixel((x, y), P[color] if x < 8 or view == "right" and x < 9 else P[color_d])
        for (x, y) in pts:                                # borde de abajo
            if (x, y + 1) not in pts:
                img.putpixel((x, y), P[color_d])
        _outline_new(img, pts)
    return f


def add_wizard_hat(color, color_d, band="gold"):
    """Sombrero de mago: cono con la punta doblada, banda y ala ancha."""
    def f(img, view, dy):
        rows = {0: (9, 11), 1: (7, 11), 2: (6, 10), 3: (5, 11), 4: (4, 12)}
        pts = []
        for y, (a, b) in rows.items():
            for x in range(a, b):
                pts.append((x, y + dy, P[band] if y == 4 else P[color] if x < 9 else P[color_d]))
        for x in range(1, 15):
            pts.append((x, 5 + dy, P[color_d]))
        for (x, y, c) in pts:
            if 0 <= y < 24:
                img.putpixel((x, y), c)
        _outline_new(img, [(x, y) for (x, y, _) in pts if 0 <= y < 24])
    return f


def add_hood(color, color_d):
    """Capucha: el pelo pasa a ser tela y la frente queda en sombra."""
    def f(img, view, dy):
        for y in range(1, 13):
            for x in range(16):
                c = img.getpixel((x, y))
                if c[3] and c not in (P["outline"], P["skin"], P["skin_d"]):
                    img.putpixel((x, y), P[color] if x < 8 else P[color_d])
        if view == "down":
            for x in range(3, 13):
                if _skin(img, x, 8 + dy):
                    img.putpixel((x, 8 + dy), P[color_d])
        elif view == "right":
            for x in range(8, 15):
                if _skin(img, x, 8 + dy):
                    img.putpixel((x, 8 + dy), P[color_d])
    return f


def add_apron(color):
    def f(img, view, dy):
        if view == "down":
            for y in range(14, 21):
                for x in range(5, 11):
                    if img.getpixel((x, y + dy))[3] and img.getpixel((x, y + dy)) != P["outline"]:
                        img.putpixel((x, y + dy), P[color] if y < 20 else P["wall_d"])
        elif view == "right":
            for y in range(14, 21):
                for x in (10, 11):
                    c = img.getpixel((x, y + dy))
                    if c[3] and c != P["outline"]:
                        img.putpixel((x, y + dy), P[color])
    return f


def add_dark_circles():
    """Ojeras de no dormir desde la Quiebra."""
    def f(img, view, dy):
        if view == "down":
            for x in (5, 10):
                img.putpixel((x, 11 + dy), P["purple_d"])
        elif view == "right":
            img.putpixel((12, 11 + dy), P["purple_d"])
    return f


def add_miner_helmet(lamp=True):
    """Casco de minero amarillo con ala y lámpara."""
    def f(img, view, dy):
        for y in range(1, 6):
            for x in range(16):
                c = img.getpixel((x, y + dy))
                if c[3] and c != P["outline"]:
                    img.putpixel((x, y + dy), P["gold_l"] if y < 3 and x < 9 else P["gold"] if x < 11 else P["gold_d"])
        for x in range(1, 15):
            c = img.getpixel((x, 6 + dy))
            if c[3]:
                img.putpixel((x, 6 + dy), P["gold_d"])
        if lamp and view == "down":
            for (x, y) in ((7, 3), (8, 3), (7, 4), (8, 4)):
                img.putpixel((x, y + dy), P["white"] if y == 3 else P["foam"])
        elif lamp and view == "right":
            img.putpixel((13, 3 + dy), P["white"]); img.putpixel((13, 4 + dy), P["foam"])
    return f


def add_helmet(color, color_d):
    """Yelmo de guardia: casco que tapa el pelo, con nasal."""
    def f(img, view, dy):
        for y in range(1, 9):
            for x in range(16):
                c = img.getpixel((x, y + dy))
                if c[3] and c != P["outline"] and c not in (P["skin"], P["skin_d"]):
                    img.putpixel((x, y + dy), P[color] if x < 8 else P[color_d])
        if view == "down":
            for y in range(7, 10):
                img.putpixel((7, y + dy), P[color_d]); img.putpixel((8, y + dy), P[color_d])
    return f


def combine(*fs):
    def f(img, view, dy=0):
        for g in fs:
            if g:
                g(img, view, dy)
    return f


# ---------------------------------------------------------------- NPCs
NPCS = {
    # Raíz Baja
    "mirta": (palette(hair="stone_l", hair_d="stone", cloth="red", cloth_d="red_d"), combine(add_long_hair("stone_l", "stone"), add_dress("red_d", "roof_r_d"), add_apron("cream"))),
    "bautista": (palette(hair="black", hair_d="outline", hair_l="roof_g", cloth="cream", cloth_d="wall_d", pants="wood_d", pants_d="wood_dd"), combine(add_apron("wood_l"), add_beard("black"))),
    "orvan": (palette(hair="stone_l", hair_d="stone", cloth="roof_r_d", cloth_d="red_d", pants="wood_dd", pants_d="outline"), combine(add_apron("wood_d"), add_beard("stone_l"))),
    "fen": (palette(hair="gold", hair_d="gold_d", cloth="purple", cloth_d="purple_d", pants="purple_d", pants_d="roof_p_d"), add_wizard_hat("purple", "purple_d")),
    "nilo": (palette(hair="brown", hair_d="brown_d", cloth="roof_g", cloth_d="roof_g_d", pants="roof_g_d", pants_d="outline"), add_hood("roof_g_l", "roof_g")),
    "aldeano": (palette(hair="gold_d", hair_d="wood_d", cloth="roof_o", cloth_d="roof_o_d", pants="wood_d", pants_d="wood_dd"), None),
    "aldeana": (palette(hair="red_d", hair_d="brown_d", cloth="blue_l", cloth_d="blue"), combine(add_long_hair("red_d", "brown_d"), add_dress("blue", "blue_d"))),
    "guardia": (palette(hair="iron_d", hair_d="iron_dd", cloth="iron", cloth_d="iron_d", pants="iron_dd", pants_d="outline"), add_helmet("iron_l", "iron_d")),
    "ilse": (palette(hair="white", hair_d="stone_l", cloth="roof_b", cloth_d="roof_b_d"), combine(add_long_hair("white", "stone_l"), add_dress("roof_b", "roof_b_d"), add_dark_circles())),
    # Paso del Cuervo
    "tora": (palette(hair="red", hair_d="red_d", cloth="green_d", cloth_d="leaf_dd", pants="brown_d", pants_d="wood_dd"), combine(add_long_hair("red", "red_d"), add_apron("cream"))),
    "brida": (palette(hair="black", hair_d="outline", hair_l="roof_g", cloth="roof_r_d", cloth_d="red_d", pants="wood_dd", pants_d="outline"), add_apron("wood_d")),
    "gaspar": (palette(hair="gold_d", hair_d="wood_d", cloth="roof_o", cloth_d="roof_o_d", pants="wood_d", pants_d="wood_dd"), combine(add_hood("purple", "purple_d"), add_beard("gold_d"))),
    "tadeo": (palette(hair="white", hair_d="stone_l", cloth="iron_d", cloth_d="iron_dd", pants="brown_d", pants_d="wood_dd"), combine(add_miner_helmet(False), add_beard("white"))),
    "lina": (palette(hair="brown_l", hair_d="brown", cloth="blue_d", cloth_d="roof_b_d", pants="wood_d", pants_d="wood_dd"), add_hood("stone", "stone_d")),
    "nico": (palette(hair="brown", hair_d="brown_d", cloth="iron_d", cloth_d="iron_dd", pants="brown_d", pants_d="wood_dd"), add_miner_helmet(True)),
}


# ---------------------------------------------------------------- Moco
def _moco_frame(squash):
    """Moco, el slime parlante: gota casi cuadrada ('demasiado sólido'), ojos grandes con brillo."""
    img = canvas(16, 16)
    ramp = [P["slime_dd"], P["slime_d"], P["slime"], P["slime_l"], P["slime_hl"]]
    cx, cy = 8, 10.5 + squash * 0.5
    rx, ry = 6.6 + squash * 0.6, 5.2 - squash * 0.6
    for y in range(16):
        for x in range(16):
            nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            d = abs(nx) ** 2.6 + abs(ny) ** 2.6           # superelipse: más cuadrado que una gota
            if d <= 1:
                v = 0.6 - 0.35 * nx - 0.45 * ny - 0.25 * d
                img.putpixel((x, y), ramp[band(v, 5, x, y, 0.3)])
    top = int(cy - ry) + 1
    px(img, 4, top + 1, ramp[4]); px(img, 5, top, ramp[4]); px(img, 4, top + 2, ramp[3])
    ey = int(cy) - 2
    for ex in (5, 9):
        px(img, ex, ey, P["white"]); px(img, ex + 1, ey, P["outline"])
        px(img, ex, ey + 1, P["outline"]); px(img, ex + 1, ey + 1, P["outline"])
    px(img, 7, ey + 2, P["slime_dd"]); px(img, 8, ey + 2, P["slime_dd"])
    px(img, 4, ey + 2, ramp[3]); px(img, 11, ey + 2, ramp[1])
    return outline(img)


def make_moco():
    """2 cuadros de 16x16 (quieto y aplastado) en una tira de 32x16."""
    return sheet([_moco_frame(0), _moco_frame(1)], 2)


def build():
    save(sheet(person_frames(PLAYER_PAL), 3), "characters/player.png")
    for name, (pal, extra) in NPCS.items():
        save(sheet(person_frames(pal, extra), 3), f"characters/npc_{name}.png")
    save(make_moco(), "characters/moco.png")


if __name__ == "__main__":
    build()
    print("chars ok")
