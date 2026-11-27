"""Pantano Lodazal: objetos del mapa, enemigos, fondo de combate, materiales y marcas de misión."""
import math
from lib import *
from objects import building, FRAMES, R, wv, shadow, grain, cyl, OUT_C
from enemigos import Field, ell, cap, sel_outline

# ---------- objetos del mapa ----------
# Los que se mueven dejan además objects/<nombre>_anim.png (ver objects.py y PropAnimator.gd).
def dead_tree_frame(seed=3, t=0, n=FRAMES):
    """Árbol muerto retorcido con musgo colgante que se mece."""
    W, H = 32, 42
    rng = noise_rng(seed)
    f = Field(W, H)
    def wood(nx, ny, d, x, y):
        return 0.6 - 0.45 * nx + grain(x * 2, y * 0.6, seed, 1, 0.2)
    f.paint(cap(16, 40, 15.5, 20, 3.6, 2.2), "w", wood)
    f.paint(cap(14.5, 39, 9.5, 41.2, 1.8, 0.8), "w", wood)
    f.paint(cap(17.5, 39, 23, 41.2, 1.8, 0.8), "w", wood)
    # ramas: cada una dobla una vez y termina en puntas finas
    tips = []
    for (x0, y0, ang, L, r) in ((15, 24, -2.65, 15, 2.0), (16.5, 21, -0.5, 15, 1.9), (15.5, 21, -1.7, 13, 1.7), (17, 29, -0.15, 9, 1.4), (15, 30, -3.0, 8, 1.3)):
        ang += (rng.random() - 0.5) * 0.4
        x1, y1 = x0 + math.cos(ang) * L * 0.55, y0 + math.sin(ang) * L * 0.55
        a2 = ang + (0.5 if math.cos(ang) < 0 else -0.5) * (rng.random() + 0.3)
        x2, y2 = x1 + math.cos(a2) * L * 0.5, y1 + math.sin(a2) * L * 0.5
        f.paint(cap(x0, y0, x1, y1, r, r * 0.7), "w", wood)
        f.paint(cap(x1, y1, x2, y2, r * 0.7, 0.55), "w", wood)
        x3, y3 = x1 + math.cos(a2 - 0.9) * 3.5, y1 + math.sin(a2 - 0.9) * 3.5
        f.paint(cap(x1, y1, x3, y3, 0.7, 0.45), "w", wood)
        tips += [(x1, y1), ((x1 + x2) / 2, (y1 + y2) / 2), (x0 + (x1 - x0) * 0.5, y0 + (y1 - y0) * 0.5)]
    img = f.resolve({"w": R("seco")})
    # hueco en el tronco
    for (x, y) in ((15, 30), (16, 30), (15, 31), (16, 31), (16, 32)):
        px(img, x, y, R("seco")[0])
    px(img, 15, 29, R("seco")[1])
    # musgo colgante: cuelga de las ramas y se mece
    rm = R("musgo")
    for i, (x, y) in enumerate(tips):
        L = 3 + (i * 5 + seed) % 5
        for j in range(L):
            sw = 0.9 * wv(t, n, 1, i * 0.9) * (j / L)
            xx, yy = int(x + sw + 0.5), int(y) + 1 + j
            if 0 <= xx < W and yy < H - 3:
                px(img, xx, yy, rm[5 - min(5, j * 5 // L)] if j < L - 1 else rm[1])
                if j < L // 2 and (i + j) % 2 == 0 and xx + 1 < W:
                    px(img, xx + 1, yy, rm[2])
    sel_outline(img, OUT_C, R("seco")[0])
    shadow(img, 16, 40.5, 10, 1.4)
    return img


def dead_tree(seed=3):
    return dead_tree_frame(seed, 0)


def reeds_frame(t=0, n=FRAMES):
    """Juncos con espigas que se mecen con el viento."""
    img = canvas(16, 20)
    rng = noise_rng(9)
    rj = R("junco")
    for i in range(7):
        x = 2 + i * 2
        h = rng.randrange(9, 16)
        lean = 0.5 * (i % 3 - 1)
        for j in range(h):
            k = j / h
            sw = (1.3 * wv(t, n, 1, i * 0.7) + lean) * k * k
            xx = int(x + sw + 0.5)
            c = rj[3] if j > h * 0.6 else rj[2]
            if j < 3:
                c = rj[1]
            px(img, xx, 19 - j, c)
        if i % 2 == 0:
            sw = 1.3 * wv(t, n, 1, i * 0.7) + lean
            xx = int(x + sw + 0.5)
            for j in range(3):
                px(img, xx, 19 - h - j, P["brown"] if j else P["brown_l"])
                px(img, xx + 1, 19 - h - j, P["brown_d"])
        else:
            # hoja que se dobla
            hx = int(x + 1 + wv(t, n, 1, i))
            px(img, hx, 19 - h // 2, rj[3]); px(img, hx + 1, 19 - h // 2 + 1, rj[2])
    sel_outline(img, OUT_C)
    return img


def reeds():
    return reeds_frame(0)


def toadstools_frame(t=0, n=FRAMES):
    """Hongos violetas con lunares; sueltan esporas que brillan y suben."""
    W, H = 16, 12
    f = Field(W, H)
    rh = R("hongo")
    for (x, y, r) in ((5, 5.5, 3.6), (11, 7, 2.8)):
        f.paint(cap(x, y + 5, x, y, 1.2, 1.1), "s", cyl)
        def capsh(nx, ny, d, xx, yy):
            return 0.62 - 0.35 * nx - 0.45 * ny
        f.paint(lambda xx, yy, x=x, y=y, r=r: (ell(x, y, r + 1, r * 0.75)(xx, yy)[0] and yy < y + 1.2,) + ell(x, y, r + 1, r * 0.75)(xx, yy)[1:], "c", capsh)
    img = f.resolve({"s": [P["wall_d"], P["cream"], P["white"]], "c": rh})
    for (x, y) in ((4, 3), (6, 4), (10, 6), (3, 5)):
        if img.getpixel((x, y))[3]:
            px(img, x, y, P["cream"])
    sel_outline(img, OUT_C, rh[0])
    shadow(img, 8, 11, 6, 0.9)
    for p in range(2):
        age = ((t + p * n / 2) % n) / n
        x = int(5 + p * 6 + 1.2 * math.sin(age * 6 + p))
        y = int(4 - age * 5)
        if 0 <= y < H and age < 0.85:
            px(img, x, y, rh[4] if age < 0.5 else rh[3])
    return img


def toadstools():
    return toadstools_frame(0)


def hut():
    """Casa de Ilse sobre pilotes, con escalera y el agua del pantano mojando los postes."""
    img = building(72, 64, "roof_p", wall="wood", sign="star", windows=2, roof_h=34, beams=False, seed=8)
    out = canvas(72, 74)
    out.alpha_composite(img, (0, 0))
    rc = R("corteza")
    for x in range(4, 68):
        px(out, x, 62, rc[3]); px(out, x, 63, rc[1])
    for x in (6, 22, 48, 64):
        for y in range(64, 73):
            px(out, x, y, rc[3]); px(out, x + 1, y, rc[2]); px(out, x + 2, y, rc[1])
        hline(out, x - 1, 70, 5, P["bog_l"])
        px(out, x - 1, 69, P["sgrass"])
    # escalera hasta la puerta
    for i, y in enumerate(range(64, 73, 3)):
        hline(out, 30 - i, y, 12 + 2 * i, rc[4]); hline(out, 30 - i, y + 1, 12 + 2 * i, rc[1])
    vline(out, 29, 64, 9, rc[2]); vline(out, 42, 64, 9, rc[2])
    outline(out)
    return out


def cauldron_frame(t=0, n=FRAMES, top=10):
    """Caldero de la bruja: caldo verde que burbujea y echa vapor."""
    W, H = 20, 16
    f = Field(W, H)
    f.paint(ell(10, 9.5, 8.5, 6.2), "i", lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.3 * ny + (0.25 if d > 0.85 and nx < -0.3 else 0))
    f.paint(cap(4.5, 13, 3.5, 15.5, 1.2, 0.9), "i", cyl)
    f.paint(cap(15.5, 13, 16.5, 15.5, 1.2, 0.9), "i", cyl)
    body = f.resolve({"i": R("hierro")})
    rc = R("caldo")
    for y in range(3, 7):
        for x in range(1, 20):
            nx, ny = (x + 0.5 - 10) / 8.4, (y + 0.5 - 4.8) / 1.9
            d = nx * nx + ny * ny
            if d <= 1:
                c = R("hierro")[3] if d > 0.72 and ny < 0 else (R("hierro")[1] if d > 0.72 else rc[2])
                if d <= 0.72 and ((x * 5 + t * 3) % 11) < 2:
                    c = rc[3]
                px(body, x, y, c)
    sel_outline(body, OUT_C)
    # brasas abajo
    for (x, y) in ((8, 15), (10, 15), (12, 15)):
        px(body, x, y, P["red_l"] if (x + t) % 3 else P["gold"])
    fr = canvas(W, H + top)
    shadow(body, 10, 15, 8, 0.8)
    fr.alpha_composite(body, (0, top))
    # burbujas que revientan y vapor que sube
    for p in range(3):
        age = ((t + p * n / 3) % n) / n
        bx = 6 + p * 4
        if age < 0.35:
            r = 0.6 + age * 3
            px(fr, bx, top + 4 - int(age * 4), rc[4])
            if r > 1.2:
                px(fr, bx + 1, top + 4, rc[3])
        else:
            a2 = (age - 0.35) / 0.65
            y = int(top + 2 - a2 * (top + 2))
            x = int(bx + 2 * math.sin(a2 * 5 + p))
            r = 1.4 + 2.2 * a2
            for yy in range(int(y - r), int(y + r) + 1):
                for xx in range(int(x - r), int(x + r) + 1):
                    if not (0 <= xx < W and 0 <= yy < top + 3) or (xx - x) ** 2 + (yy - y) ** 2 > r * r:
                        continue
                    if (bayer(xx, yy) + 0.5) / 16 < (a2 - 0.6) * 2.5:
                        continue
                    c = rc[4] if a2 < 0.3 else (R("humo")[4] if yy < y else R("humo")[3])
                    px(fr, xx, yy, c)
    return fr


def cauldron():
    return cauldron_frame(0).crop((0, 10, 20, 26))


# (los enemigos del pantano están en enemigos.py)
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
def build():
    save(hut(), "objects/house_ilse.png")
    anim = {"dead_tree": lambda t: dead_tree_frame(3, t), "dead_tree2": lambda t: dead_tree_frame(11, t),
            "reeds": reeds_frame, "toadstools": toadstools_frame, "cauldron": cauldron_frame}
    for name, fn in anim.items():
        frames = [fn(t) for t in range(FRAMES)]
        still = frames[0] if name != "cauldron" else cauldron()
        save(still, f"objects/{name}.png")
        save(sheet(frames, FRAMES), f"objects/{name}_anim.png")
    for name, fn in MATERIALS.items():
        save(fn(), f"items/{name}.png")

if __name__ == "__main__":
    build()
    print("swamp ok")
