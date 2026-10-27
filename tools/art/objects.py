"""Objetos del mapa: árboles, edificios, decorados."""
import math
from lib import *

def tree(seed=1):
    img = canvas(32, 40)
    # tronco
    rect(img, 13, 26, 6, 11, P["wood"])
    vline(img, 13, 26, 11, P["wood_l"])
    vline(img, 18, 26, 11, P["wood_d"])
    rect(img, 11, 36, 10, 2, P["wood_d"])
    # copa: 5 bolas
    rng = noise_rng(seed)
    for (cx, cy, r) in ((16, 12, 11), (9, 18, 8), (23, 18, 8), (16, 21, 9), (16, 7, 7)):
        shade_ellipse(img, cx, cy, r, r * 0.9, P["leaf"], P["leaf_l"], P["leaf_d"])
    # brillos y hojas sueltas
    for _ in range(18):
        x, y = rng.randrange(6, 26), rng.randrange(3, 26)
        if img.getpixel((x, y))[3] > 0:
            px(img, x, y, P["leaf_l"] if y < 15 else P["leaf_d"])
    outline(img)
    return img

def pine(seed=2):
    img = canvas(28, 44)
    rect(img, 12, 34, 4, 8, P["wood_d"])
    vline(img, 12, 34, 8, P["wood"])
    tiers = ((14, 4, 5, 8), (14, 10, 8, 10), (14, 18, 11, 11), (14, 26, 13, 10))
    for (cx, top, half, h) in tiers:
        for i in range(h):
            w = int(half * (i + 1) / h) + 1
            for x in range(cx - w, cx + w):
                c = P["pine"]
                if x < cx - w + 2 or i < 2:
                    c = P["pine_l"]
                if x > cx + w - 3:
                    c = P["pine_d"]
                if i == h - 1:
                    c = P["pine_d"]
                px(img, x, top + i, c)
    outline(img)
    return img

def bush():
    img = canvas(16, 14)
    for (cx, cy, r) in ((5, 8, 5), (11, 8, 5), (8, 5, 5)):
        shade_ellipse(img, cx, cy, r, r * 0.85, P["leaf"], P["leaf_l"], P["leaf_d"])
    px(img, 6, 5, P["red_l"]); px(img, 11, 7, P["red_l"])
    outline(img)
    return img

def rock():
    img = canvas(16, 12)
    shade_ellipse(img, 8, 7, 7, 4.5, P["stone"], P["stone_l"], P["stone_d"])
    hline(img, 5, 6, 3, P["stone_d"])
    outline(img)
    return img

def stump():
    img = canvas(16, 12)
    rect(img, 3, 4, 10, 6, P["wood"])
    vline(img, 3, 4, 6, P["wood_l"]); vline(img, 12, 4, 6, P["wood_d"])
    ellipse(img, 8, 4, 5, 2, P["wood_l"])
    ellipse(img, 8, 4, 3, 1.2, P["path_l"])
    outline(img)
    return img

def fence_h():
    img = canvas(16, 16)
    for x in (2, 13):
        rect(img, x, 4, 2, 10, P["wood"])
        vline(img, x, 4, 10, P["wood_l"])
    rect(img, 0, 6, 16, 2, P["wood_l"])
    rect(img, 0, 10, 16, 2, P["wood"])
    outline(img)
    return img

def fence_v():
    img = canvas(16, 16)
    rect(img, 7, 0, 2, 16, P["wood"])
    vline(img, 7, 0, 16, P["wood_l"])
    rect(img, 6, 2, 4, 3, P["wood_l"])
    rect(img, 6, 10, 4, 3, P["wood_l"])
    outline(img)
    return img

def well():
    img = canvas(32, 34)
    # base de piedra
    for y in range(18, 31):
        for x in range(5, 27):
            c = P["stone"] if ((x // 4 + (y // 3) % 2) % 2) else P["stone_l"]
            if y % 3 == 2:
                c = P["stone_d"]
            px(img, x, y, c)
    ellipse(img, 16, 18, 11, 3.5, P["stone_d"])
    ellipse(img, 16, 18, 8, 2.2, P["water_d"])
    # postes y techito
    rect(img, 6, 6, 2, 13, P["wood"]); rect(img, 24, 6, 2, 13, P["wood"])
    for i in range(6):
        hline(img, 3 + i, 6 - i, 26 - 2 * i, P["roof_r"] if i % 2 else P["roof_r_l"])
    hline(img, 15, 10, 2, P["wood_d"]); vline(img, 16, 10, 6, P["iron_d"])
    rect(img, 14, 14, 5, 3, P["wood_l"])
    outline(img)
    return img

def lamp():
    img = canvas(12, 32)
    rect(img, 5, 8, 2, 22, P["iron_dd"])
    rect(img, 3, 28, 6, 3, P["iron_d"])
    rect(img, 2, 2, 8, 7, P["iron_dd"])
    rect(img, 3, 3, 6, 5, P["window"])
    px(img, 4, 4, P["white"])
    hline(img, 1, 1, 10, P["iron_d"])
    outline(img)
    return img

def signpost():
    img = canvas(20, 22)
    rect(img, 9, 8, 2, 13, P["wood_d"])
    rect(img, 1, 3, 18, 7, P["wood_l"])
    hline(img, 1, 9, 18, P["wood"])
    # flecha
    hline(img, 5, 6, 8, P["wood_dd"]); px(img, 12, 5, P["wood_dd"]); px(img, 12, 7, P["wood_dd"]); px(img, 13, 6, P["wood_dd"])
    outline(img)
    return img

def barrel():
    img = canvas(14, 16)
    shade_ellipse(img, 7, 8, 6, 7, P["wood"], P["wood_l"], P["wood_d"])
    hline(img, 1, 4, 12, P["iron_d"]); hline(img, 1, 11, 12, P["iron_d"])
    ellipse(img, 7, 2.5, 5, 1.6, P["wood_d"])
    outline(img)
    return img

def crate():
    img = canvas(14, 14)
    rect(img, 1, 1, 12, 12, P["wood_l"])
    rect(img, 1, 1, 12, 2, P["wood"]); rect(img, 1, 11, 12, 2, P["wood"])
    for i in range(10):
        px(img, 2 + i, 2 + i, P["wood_d"])
    outline(img)
    return img

def log():
    img = canvas(28, 12)
    rect(img, 3, 3, 22, 7, P["wood"])
    hline(img, 3, 3, 22, P["wood_l"]); hline(img, 3, 9, 22, P["wood_d"])
    ellipse(img, 25, 6.5, 2.5, 3.5, P["wood_l"]); px(img, 25, 6, P["wood_d"])
    outline(img)
    return img

def flower_patch():
    img = canvas(16, 10)
    for (x, y, c) in ((3, 4, "red_l"), (8, 2, "gold"), (12, 5, "white"), (6, 7, "purple_l")):
        px(img, x, y, P[c]); px(img, x - 1, y, P[c]); px(img, x + 1, y, P[c]); px(img, x, y - 1, P[c]); px(img, x, y + 1, P["leaf_d"])
    return img

# ---------- Edificios ----------
SIGN_ICONS = {
    "mug": ["........", ".oooooo.", ".owwwwoo", ".ogggggo", ".oggggoo", ".oggggo.", "..oooo..", "........"],
    "anvil": ["........", "........", ".ooooooo", "oiiiiiio", ".oiiiio.", "..oiio..", ".oiiiio.", ".oooooo."],
    "bag": ["...oo...", "..oggo..", ".oooooo.", "obbbbbbo", "obbggbbo", "obbbbbbo", ".oooooo.", "........"],
    "star": ["...oo...", "...yy...", "..oyyo..", "oyyyyyyo", ".oyyyyo.", ".oyooyo.", ".oo..oo.", "........"],
    "dagger": [".......o", "......oi", ".....oio", "....oio.", ".o.oio..", "..oio...", ".oboo...", "o.o.....", ],
}
SIGN_PAL = {"o": P["outline"], "w": P["white"], "g": P["gold"], "i": P["iron_l"], "b": P["brown_l"], "y": P["gold_l"]}

def building(width, height, roof, wall="wall", door_x=None, windows=2, chimney=False, sign=None, roof_h=None, beams=True, seed=0):
    img = canvas(width, height)
    roof_h = roof_h or int(height * 0.52)
    wall_top = roof_h - 4
    # paredes
    rect(img, 3, wall_top, width - 6, height - wall_top - 1, P[wall])
    vline(img, 3, wall_top, height - wall_top - 1, P[wall + "_l"] if wall + "_l" in P else P[wall])
    rect(img, 3, height - 4, width - 6, 3, P[wall + "_d"] if wall + "_d" in P else P[wall])
    if beams:
        for x in (3, width - 5):
            rect(img, x, wall_top, 2, height - wall_top - 1, P["wood_d"])
        hline(img, 3, wall_top + 1, width - 6, P["wood_d"])
    # techo
    for y in range(roof_h):
        inset = max(0, 3 - y) if y < 3 else 0
        x0, x1 = 0 + inset, width - inset
        for x in range(x0, x1):
            c = P[roof]
            if (y % 5) == 4:
                c = P[roof + "_d"]
            elif (y % 5) == 0 and ((x + (y // 5) * 3) % 6) < 3:
                c = P[roof + "_l"]
            if (x + (y // 5) * 4) % 8 == 0 and y % 5 != 4:
                c = P[roof + "_d"]
            px(img, x, y, c)
    hline(img, 0, roof_h - 1, width, P[roof + "_d"])
    hline(img, 2, 0, width - 4, P[roof + "_l"])
    if chimney:
        rect(img, width - 18, -2 + 2, 7, 9, P["stone"])
        hline(img, width - 18, 0, 7, P["stone_l"])
        rect(img, width - 19, 0, 9, 2, P["stone_d"])
    # puerta
    dx = door_x if door_x is not None else width // 2 - 6
    rect(img, dx - 1, height - 18, 14, 17, P["wood_dd"])
    rect(img, dx, height - 17, 12, 16, P["wood"])
    for x in range(dx + 2, dx + 12, 3):
        vline(img, x, height - 17, 16, P["wood_d"])
    px(img, dx + 9, height - 9, P["gold"])
    # ventanas
    spots = []
    if windows >= 2:
        spots = [(dx - 18, height - 18), (dx + 18, height - 18)]
    if windows == 4:
        spots += [(dx - 34, height - 18), (dx + 34, height - 18)]
    for (wx, wy) in spots:
        if 6 <= wx <= width - 16:
            rect(img, wx - 1, wy - 1, 12, 10, P["wood_dd"])
            rect(img, wx, wy, 10, 8, P["window"])
            vline(img, wx + 5, wy, 8, P["wood_d"]); hline(img, wx, wy + 4, 10, P["wood_d"])
            px(img, wx + 1, wy + 1, P["white"])
            rect(img, wx - 1, wy + 8, 12, 2, P["wood_l"])
    # cartel colgante
    if sign:
        sx = dx + 15 if dx + 26 < width else dx - 15
        sy = height - 30
        hline(img, sx - 1, sy - 2, 12, P["wood_dd"])
        rect(img, sx, sy, 10, 10, P["wood_l"])
        hline(img, sx, sy + 9, 10, P["wood"])
        icon = from_ascii(SIGN_ICONS[sign], SIGN_PAL, 8)
        img.alpha_composite(icon, (sx + 1, sy + 1))
    outline(img)
    return img

def tavern():
    img = building(112, 84, "roof_o", windows=4, chimney=True, sign="mug", roof_h=44)
    return img

def build():
    objs = {
        "tree": tree(1), "tree2": tree(7), "pine": pine(), "bush": bush(), "rock": rock(), "stump": stump(),
        "fence_h": fence_h(), "fence_v": fence_v(), "well": well(), "lamp": lamp(), "signpost": signpost(),
        "barrel": barrel(), "crate": crate(), "log": log(), "flowers": flower_patch(),
        "house_tavern": tavern(),
        "house_store": building(72, 68, "roof_r", sign="bag", seed=1),
        "house_smithy": building(80, 68, "roof_g", wall="stone", chimney=True, sign="anvil", seed=2, beams=False),
        "house_mage": building(64, 76, "roof_p", sign="star", roof_h=44, seed=3),
        "house_rogue": building(64, 64, "roof_g", wall="wood", sign="dagger", windows=0, seed=4, beams=False),
        "house_home": building(64, 60, "roof_b", seed=5),
        "house_home2": building(64, 60, "roof_r", seed=6),
    }
    for name, img in objs.items():
        save(img, f"objects/{name}.png")

if __name__ == "__main__":
    build()
    print("objects ok")
