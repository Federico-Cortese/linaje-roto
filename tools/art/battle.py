"""Sprites de combate: jugador de perfil con espada, enemigos del Bosque, fondos y retrato."""
import math
from lib import *
from chars import SIDE, PLAYER_PAL, palette

# El Héroe: armadura blanca brillante con detalles dorados
HERO_PAL = palette(hair="brown", hair_d="brown_d", cloth="white", cloth_d="iron_l", pants="iron_l", pants_d="iron", belt="gold", boots="gold_d")

def player_battle(weapon="sword"):
    """6 cuadros 32x28: quieto, quieto, preparar, golpe, golpeado, lanzar magia."""
    base = from_ascii(SIDE, HERO_PAL if weapon == "heroe" else PLAYER_PAL, 16)
    BLADE = {"sword": (P["iron_l"], P["iron_d"], 9), "dagger": (P["iron_l"], P["iron_d"], 5), "staff": (P["wood_l"], P["wood"], 13),
             "heroe": (P["gold_l"], P["gold"], 10)}
    light, dark, length = BLADE[weapon]

    def draw_weapon(img, pose, dx, dy):
        if weapon == "staff":
            if pose == "rest":
                for i in range(length):
                    px(img, 19 + dx, 6 + dy + i, light if i % 4 else dark)
                shade_ellipse(img, 19.5 + dx, 5 + dy, 2.5, 2.5, P["purple"], P["purple_l"], P["purple_d"])
            elif pose == "up":
                for i in range(length):
                    px(img, 13 + dx - i // 4, 16 + dy - i, light)
                shade_ellipse(img, 10 + dx, 3 + dy, 2.5, 2.5, P["purple"], P["purple_l"], P["purple_d"])
            else:  # golpe / magia: bastón hacia adelante con el orbe brillando
                for i in range(length):
                    px(img, 18 + dx + i, 16 + dy - i // 3, light)
                shade_ellipse(img, 31 + dx, 11 + dy, 3, 3, P["purple_l"], P["white"], P["purple"])
            return
        if pose == "rest":
            for i in range(length):
                px(img, 17 + dx + i // 2, 16 + dy + i, light if i < length - 2 else dark)
            hline(img, 15 + dx, 16 + dy, 5 if weapon in ("sword", "heroe") else 3, P["gold_d"])
        elif pose == "up":
            for i in range(length + 1):
                px(img, 12 + dx - i // 3, 14 + dy - i, light)
                px(img, 13 + dx - i // 3, 14 + dy - i, dark)
            hline(img, 10 + dx, 15 + dy, 5 if weapon in ("sword", "heroe") else 3, P["gold_d"])
        else:
            n = 12 if weapon in ("sword", "heroe") else 7
            for i in range(n):
                px(img, 19 + dx + i, 16 + dy - i // 4, light)
                px(img, 19 + dx + i, 17 + dy - i // 4, dark)
            vline(img, 18 + dx, 14 + dy, 5, P["gold_d"])

    def frame(body_dy=0, pose="rest", tint=None, dx=0, glow=False):
        img = canvas(32, 28)
        img.alpha_composite(base, (6 + dx, 3 + body_dy))
        draw_weapon(img, pose, dx, body_dy)
        if glow:
            for (x, y) in ((24, 6), (27, 9), (22, 3), (28, 4)):
                px(img, x + dx, y, P["gold_l"])
        img = outline(img)
        if tint:
            for y in range(img.height):
                for x in range(img.width):
                    c = img.getpixel((x, y))
                    if c[3] > 0:
                        img.putpixel((x, y), (min(255, c[0] + 90), c[1] // 2, c[2] // 2, c[3]))
        return img
    frames = [
        frame(0, "rest"), frame(1, "rest"), frame(0, "up", dx=-1), frame(0, "strike", dx=2),
        frame(0, "rest", tint=True, dx=-2), frame(-1, "strike" if weapon == "staff" else "up", glow=True),
    ]
    return sheet(frames, 6)

def slime(rx=11, ry=8, w=32, h=24, crown=False, colors=("slime", "slime_l", "slime_d")):
    frames = []
    for f in range(2):
        img = canvas(w, h)
        sq = f * 1.0
        cx, cy = w / 2, h - ry - 1 + sq * 0.5
        shade_ellipse(img, cx, cy, rx + sq, ry - sq * 0.6, P[colors[0]], P[colors[1]], P[colors[2]])
        # base plana
        hline(img, int(cx - rx + 2), h - 2, int(rx * 2 - 4), P[colors[2]])
        # ojos (mirando a la izquierda)
        ey = int(cy - ry * 0.2)
        for ex in (int(cx - rx * 0.55), int(cx - rx * 0.05)):
            rect(img, ex, ey - 1, 2, 3, P["outline"])
            px(img, ex, ey - 1, P["white"])
        # boca
        hline(img, int(cx - rx * 0.35), ey + 3, 3, P["slime_dd"])
        # brillo
        px(img, int(cx - rx * 0.6), int(cy - ry * 0.6), P["white"])
        px(img, int(cx - rx * 0.6) + 1, int(cy - ry * 0.6), P["white"])
        if crown:
            top = int(cy - ry + sq * 0.6) - 1
            cx0 = int(cx - 8)
            rect(img, cx0, top - 4, 16, 5, P["gold"])
            for i in range(4):
                px(img, cx0 + 1 + i * 5, top - 6, P["gold"]); px(img, cx0 + 1 + i * 5, top - 5, P["gold"])
            hline(img, cx0, top, 16, P["gold_d"])
            px(img, cx0 + 4, top - 2, P["red"]); px(img, cx0 + 10, top - 2, P["blue_l"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def mushroom():
    frames = []
    for f in range(2):
        img = canvas(26, 30)
        dy = -3 if f == 1 else 0
        # pie
        rect(img, 9, 15 + dy, 8, 11, P["cream"])
        vline(img, 16, 15 + dy, 11, P["wall_d"])
        # piernitas
        if f == 0:
            rect(img, 9, 26, 3, 2, P["wood_d"]); rect(img, 14, 26, 3, 2, P["wood_d"])
        else:
            rect(img, 8, 25 + dy, 3, 2, P["wood_d"]); rect(img, 15, 25 + dy, 3, 2, P["wood_d"])
        # sombrero
        for y in range(11):
            half = int(12 * math.sqrt(max(0, 1 - ((10 - y) / 11) ** 2)))
            for x in range(13 - half, 13 + half):
                c = P["red"]
                if x > 13 + half - 4 or y > 8:
                    c = P["red_d"]
                if y < 3 and x < 13:
                    c = P["red_l"]
                px(img, x, 4 + y + dy, c)
        for (x, y) in ((8, 7), (15, 6), (11, 10), (19, 10)):
            rect(img, x, y + dy, 2, 2, P["white"])
        # cara
        px(img, 10, 19 + dy, P["outline"]); px(img, 10, 20 + dy, P["outline"])
        px(img, 13, 19 + dy, P["outline"]); px(img, 13, 20 + dy, P["outline"])
        hline(img, 11, 22 + dy, 2, P["red_d"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def wolf():
    frames = []
    for f in range(2):
        img = canvas(44, 30)
        dy = f
        fur, fur_l, fur_d = P["stone"], P["stone_l"], P["stone_d"]
        # cola
        for i in range(8):
            px(img, 36 + i // 2, 12 + i - (i // 3) + dy, fur_d); px(img, 37 + i // 2, 12 + i - (i // 3) + dy, fur)
        # patas
        for (x, off) in ((12, 0), (16, 1), (28, 1), (32, 0)):
            o = off if f == 0 else 1 - off
            rect(img, x, 19 + dy, 3, 8 - o, fur_d if x in (16, 32) else fur)
            hline(img, x - 1, 26 + dy - o, 4, P["outline"]) if False else None
        # cuerpo
        shade_ellipse(img, 24, 15 + dy, 13, 7, fur, fur_l, fur_d)
        # manchas de sarna
        for (x, y) in ((22, 13), (28, 16), (19, 17)):
            px(img, x, y + dy, P["skin_d"]); px(img, x + 1, y + dy, P["skin_d"])
        # cabeza
        shade_ellipse(img, 10, 11 + dy, 7, 6, fur, fur_l, fur_d)
        # hocico
        rect(img, 2, 12 + dy, 6, 4, fur_l)
        px(img, 2, 12 + dy, P["outline"])
        hline(img, 3, 15 + dy, 4, P["outline"])
        px(img, 4, 16 + dy, P["white"])
        # orejas
        for (x0) in (8, 13):
            for i in range(4):
                hline(img, x0 + i // 2, 2 + i + dy, 3 - i // 2, fur_d if i < 2 else fur)
        # ojo
        px(img, 8, 9 + dy, P["red"]); px(img, 7, 9 + dy, P["gold"])
        outline(img)
        frames.append(img)
    return sheet(frames, 2)

def battle_bg_forest():
    w, h = 320, 180
    img = canvas(w, h)
    rng = noise_rng(5)
    # cielo
    for y in range(h):
        t = y / 110
        c = tuple(int(a * (1 - t) + b * t) for a, b in zip((120, 186, 230), (196, 228, 222))) + (255,)
        hline(img, 0, y, w, c if y < 110 else P["fgrass"])
    # lejanos: siluetas de árboles
    for layer, (base_y, col, step) in enumerate(((100, (92, 140, 120), 18), (113, (63, 110, 82), 14))):
        for x0 in range(-10, w + 10, step):
            hh = rng.randrange(26, 44)
            for i in range(hh):
                half = int((i + 1) * 0.35) + 2
                hline(img, x0 + 8 - half, base_y - hh + i, half * 2, col + (255,))
    # suelo
    for y in range(110, h):
        for x in range(w):
            r = rng.random()
            c = P["fgrass"] if r > 0.1 else (P["fgrass_l"] if r > 0.05 else P["fgrass_d"])
            if y > 150:
                c = P["fgrass_d"] if r > 0.12 else P["fgrass"]
            px(img, x, y, c)
    # sendero claro en el medio
    for y in range(118, 170):
        half = 40 + (y - 118) * 2
        for x in range(w // 2 - half, w // 2 + half):
            if rng.random() > 0.15:
                px(img, x, y, P["path"] if rng.random() > 0.1 else P["path_d"])
    # árboles cercanos a los costados
    from objects import tree, pine
    for (x, y, k) in ((-6, 84, 0), (24, 96, 1), (270, 86, 0), (296, 100, 1)):
        t = pine(3 + x) if k else tree(9 + x)
        img.alpha_composite(scale(t, 2), (x, y - 40))
    return img

def portrait():
    from chars import DOWN_HALF
    rows = mirror_rows(DOWN_HALF)[:13]
    img = from_ascii(rows + ["................"] * 3, PLAYER_PAL, 16)
    bg = canvas(16, 16, P["roof_g_d"])
    bg.alpha_composite(img, (0, 2))
    return bg

def build():
    for w in ("sword", "staff", "dagger", "heroe"):
        save(player_battle(w), f"battle/player_battle_{w}.png")
    save(slime(), "battle/enemy_slime.png")
    save(mushroom(), "battle/enemy_hongo_saltarin.png")
    save(wolf(), "battle/enemy_lobo_sarnoso.png")
    save(slime(rx=22, ry=16, w=56, h=48, crown=True, colors=("slime", "slime_l", "slime_d")), "battle/enemy_rey_gelatino.png")
    save(battle_bg_forest(), "battle/bg_forest.png")
    save(portrait(), "battle/portrait.png")
    # el Rey Gelatino también aparece en el mapa (más chico)
    save(slime(rx=11, ry=8, w=30, h=26, crown=True), "objects/rey_gelatino_map.png")

if __name__ == "__main__":
    build()
    print("battle ok")
