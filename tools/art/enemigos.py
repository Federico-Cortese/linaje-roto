"""Enemigos de combate, redibujados a partir de los de antes (mismo diseño, colores y tamaño).

Cada enemigo deja:
- battle/enemy_<id>.png: tira de 2 cuadros, como siempre (la usan el Bestiario y battle.gd).
- battle/enemy_<id>_anim.png: tira de FRAMES cuadros del mismo tamaño con el loop de quieto.
  scripts/EnemySprite.gd la toma sola cuando battle.gd carga el PNG de 2 cuadros.

Miran a la izquierda (el jugador está a la izquierda). Luz de arriba a la izquierda.
Las formas orgánicas se dibujan a SS veces el tamaño como un campo de luz y se bajan a la
grilla final: cada píxel toma la parte que más lo cubre y el promedio de su luz."""
import math
from lib import *

FRAMES = 8
SS = 4


# ---------------------------------------------------------------- formas
def ell(cx, cy, rx, ry):
    """Elipse: devuelve (adentro, normal x, normal y) para un punto."""
    def f(x, y):
        nx, ny = (x - cx) / rx, (y - cy) / ry
        d = nx * nx + ny * ny
        return d <= 1, nx, ny, d
    return f


def cap(ax, ay, bx, by, ra, rb):
    """Tubo de a a b que se afina de ra a rb."""
    def f(x, y):
        dx, dy = bx - ax, by - ay
        L2 = dx * dx + dy * dy or 1
        u = max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / L2))
        px_, py_ = ax + dx * u, ay + dy * u
        r = ra + (rb - ra) * u
        nx, ny = (x - px_) / r, (y - py_) / r
        d = nx * nx + ny * ny
        return d <= 1, nx, ny, d
    return f


def supell(cx, cy, rx, ry, p=2.6):
    """Superelipse (gota casi cuadrada, como los slimes)."""
    def f(x, y):
        nx, ny = (x - cx) / rx, (y - cy) / ry
        d = abs(nx) ** p + abs(ny) ** p
        return d <= 1, nx, ny, d
    return f


class Field:
    """Lienzo a SS veces: cada parte pinta (nombre, luz 0..1) y al final se baja de tamaño."""
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.part = [[None] * (w * SS) for _ in range(h * SS)]
        self.val = [[0.0] * (w * SS) for _ in range(h * SS)]

    def paint(self, shape, part, shade=None, rough=None):
        """shape(x, y) en coordenadas del sprite final; shade(nx, ny, d, x, y) da la luz."""
        for Y in range(self.h * SS):
            y = (Y + 0.5) / SS
            for X in range(self.w * SS):
                x = (X + 0.5) / SS
                inside, nx, ny, d = shape(x, y)
                if rough and inside and d > 0.75:
                    inside = rough(x, y) > (d - 0.75) * 4
                if inside:
                    self.part[Y][X] = part
                    self.val[Y][X] = shade(nx, ny, d, x, y) if shade else 0.6 + 0.4 * (-nx * 0.55 - ny * 0.7) - 0.3 * d

    def resolve(self, ramps, img=None, strip=0.3):
        img = img or canvas(self.w, self.h)
        for y in range(self.h):
            for x in range(self.w):
                count, vals = {}, {}
                for j in range(SS):
                    for i in range(SS):
                        p = self.part[y * SS + j][x * SS + i]
                        if p is not None:
                            count[p] = count.get(p, 0) + 1
                            vals[p] = vals.get(p, 0.0) + self.val[y * SS + j][x * SS + i]
                total = sum(count.values())
                if total * 2 < SS * SS:
                    continue
                p = max(count, key=count.get)
                v = vals[p] / count[p]
                r = ramps[p]
                img.putpixel((x, y), r[band(v, len(r), x, y, strip)])
        return img


def sel_outline(img, dark, lit=None):
    """Contorno de 1 px: 'lit' del lado de la luz (arriba a la izquierda), 'dark' en el resto."""
    src = img.copy()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3]:
                continue
            nb = [(dx, dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                  if 0 <= x + dx < w and 0 <= y + dy < h and src.getpixel((x + dx, y + dy))[3] > 200]
            if nb:
                facing_light = all(dx >= 0 and dy >= 0 for dx, dy in nb) and lit is not None
                img.putpixel((x, y), lit if facing_light else dark)
    return img


def ground_shadow(img, cx, y, rx):
    """Sombra chata en el piso, transparente."""
    for x in range(int(cx - rx), int(cx + rx) + 1):
        k = 1 - abs(x - cx) / rx
        if 0 <= x < img.width and img.getpixel((x, y))[3] == 0:
            img.putpixel((x, y), (29, 22, 38, int(60 + 50 * k)))


def wave(t, k=1, ph=0.0):
    return math.sin(math.tau * (t * k / FRAMES) + ph)


# ---------------------------------------------------------------- Bosque Susurrante
SLIME = [P["slime_dd"], P["slime_d"], P["slime"], P["slime_l"], P["slime_hl"]]


def _jelly(w, h, t, rx0, ry0, crown=False, seed=1):
    """Slime: gelatina que se aplasta y estira, con burbujas que suben por dentro y cejas de enojo."""
    f = Field(w, h)
    s = wave(t)                                         # -1 estirado .. 1 aplastado
    rx, ry = rx0 * (1 + 0.07 * s), ry0 * (1 - 0.09 * s)
    cx, cy = w / 2 + 1, h - 1.5 - ry
    f.paint(supell(cx, cy, rx, ry, 2.4), "body",
            lambda nx, ny, d, x, y: 0.5 - 0.3 * nx - 0.45 * ny - 0.2 * d + (0.3 if (nx + 0.45) ** 2 + (ny + 0.5) ** 2 < (0.02 if crown else 0.05) else 0))
    img = f.resolve({"body": SLIME}, strip=0.12)
    rng = noise_rng(seed)
    for k in range(4 if not crown else 7):              # burbujas: suben un tramo por loop
        bx = cx + rng.uniform(-rx * 0.5, rx * 0.6)
        span = ry * 1.2
        by = cy + ry * 0.6 - ((t / FRAMES + k * 0.27) % 1.0) * span
        if f.part[int(by * SS)][int(bx * SS)] == "body" if 0 <= by < h and 0 <= bx < w else False:
            px(img, int(bx), int(by), SLIME[3])
            if crown:
                px(img, int(bx) + 1, int(by) + 1, SLIME[1])
    # cara mirando a la izquierda: ojos con brillo y cejas enojadas
    ey = int(cy - ry * 0.15)
    ex1, ex2 = int(cx - rx * 0.62), int(cx - rx * 0.05)
    big = 3 if crown else 2
    for k, ex in enumerate((ex1, ex2)):
        rect(img, ex, ey, big, big + 1, P["outline"])
        px(img, ex, ey, P["white"])
        # cejas de enojo: bajan hacia el medio de la cara
        for i in range(big + 1):
            yb = ey - 3 + (i * 2 // (big + 1) if k == 0 else (big - i) * 2 // (big + 1))
            px(img, ex - 1 + i + (1 if k else 0), yb, P["slime_dd"])
    hline(img, (ex1 + ex2) // 2, ey + big + 2, 3, P["slime_dd"])
    if crown:
        top = int(cy - ry) - 1
        c0 = int(cx - 9)
        bob = 1 if s > 0.5 else 0
        rect(img, c0, top - 5 + bob, 18, 5, P["gold"])
        hline(img, c0, top - 5 + bob, 18, P["gold_l"])
        for i in range(4):
            px(img, c0 + 1 + i * 5, top - 7 + bob, P["gold_l"]); px(img, c0 + 1 + i * 5, top - 6 + bob, P["gold"])
            px(img, c0 + 2 + i * 5, top - 6 + bob, P["gold_d"])
        hline(img, c0, top + bob, 18, P["gold_d"])
        for (jx, col) in ((4, "red"), (9, "blue_l"), (14, "green_l")):
            glint = (t + jx) % FRAMES == 0
            px(img, c0 + jx, top - 3 + bob, P["white"] if glint else P[col])
            px(img, c0 + jx, top - 2 + bob, P[col + "_d"] if col + "_d" in P else P["blue"])
    img = sel_outline(img, P["slime_dd"] if not crown else P["outline"], P["slime_d"])
    ground_shadow(img, cx, h - 1, rx * 0.9)
    return img


def slime_frames(rx=11, ry=8, w=32, h=24, crown=False):
    return [_jelly(w, h, t, rx, ry, crown, seed=3 if crown else 1) for t in range(FRAMES)]


def hongo_frames():
    """Hongo saltarín: sombrero rojo con lunares, pie con cara, salta en el lugar."""
    W_, H_ = 26, 30
    hop = [0, -1, 1, 4, 5, 3, -1, 0]                   # cuánto sube (negativo = se agacha)
    out = []
    cap_r = [P["red_d"], P["red"], P["red_l"], hexc("ff9a8a")]
    stem_r = [P["wall_d"], P["cream"], P["wall_l"]]
    for t in range(FRAMES):
        up = hop[t]
        squash = 1 if up < 0 else 0
        f = Field(W_, H_)
        base_y = 26 - max(0, up)
        # pie
        f.paint(cap(13, base_y - 10 + squash, 13, base_y - 1, 4.2 + squash * 0.6, 4.6 + squash * 0.6), "stem",
                lambda nx, ny, d, x, y: 0.55 - 0.45 * nx)
        # sombrero: cúpula con ala
        cy = base_y - 13 + squash
        f.paint(lambda x, y: (lambda r: (r[0] and y <= cy + 2.5, r[1], r[2], r[3]))(ell(13, cy + 2, 12.5, 10)(x, y)), "cap",
                lambda nx, ny, d, x, y: 0.5 - 0.35 * nx - 0.55 * ny - 0.2 * d)
        f.paint(lambda x, y: (lambda r: (r[0] and y > cy + 1.5, r[1], r[2], r[3]))(ell(13, cy + 2.2, 11.5, 2.2)(x, y)), "gill",
                lambda nx, ny, d, x, y: 0.4 - 0.2 * nx)
        img = f.resolve({"stem": stem_r, "cap": cap_r, "gill": [P["wall_d"], P["path_d"]]})
        # lunares blancos que siguen la curva del sombrero
        for (sx, sy, r) in ((7, -6, 1.6), (14, -8, 1.8), (19, -4, 1.4), (10, -2, 1.3), (22, 0, 1.0), (4, -1, 1.0)):
            for yy in range(int(cy + sy - 2), int(cy + sy + 3)):
                for xx in range(sx - 2, sx + 3):
                    if math.hypot(xx + 0.5 - sx, (yy + 0.5 - (cy + sy)) * 1.2) <= r and img.getpixel((xx, yy)) in cap_r:
                        img.putpixel((xx, yy), P["white"] if xx < sx + 1 else P["wall_l"])
        # cara (mirando a la izquierda): ojos y boca
        fy = base_y - 7 + squash
        for ex in (9, 12):
            px(img, ex, fy, P["outline"]); px(img, ex, fy + 1, P["outline"])
        px(img, 9, fy - 1, P["white"]) if t in (3, 4) else None
        hline(img, 10, fy + 3, 2 + (1 if up > 2 else 0), P["red_d"])
        # piecitos
        lift = 1 if up > 1 else 0
        for (lx, dl) in ((9, 0), (15, 0)):
            rect(img, lx, base_y + 0 - lift, 3, 2, P["wood_d"]); hline(img, lx, base_y - lift, 3, P["wood"])
        img = sel_outline(img, P["outline"], P["red_d"])
        ground_shadow(img, 13, H_ - 2, 8 - min(4, max(0, up)))
        out.append(img)
    return out


def lobo_frames():
    """Lobo sarnoso: flaco, con calvas de sarna, gruñe mostrando los dientes; respira y mueve la cola."""
    W_, H_ = 44, 30
    fur = [P["stone_dd"], P["stone_d"], P["stone"], P["stone_l"]]
    far = [P["outline"], P["stone_dd"], P["stone_d"]]
    mange = [P["skin_d"], hexc("e0a090")]
    out = []
    for t in range(FRAMES):
        br = 0.35 * wave(t)                              # respiración
        growl = t in (4, 5, 6)
        hd = 1 if t in (5, 6) else 0                     # baja la cabeza al gruñir
        f = Field(W_, H_)
        rough = lambda x, y: fbm(x / 1.3, y / 1.3, 9)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.5 * ny - 0.25 * d
        # patas del fondo (más oscuras)
        f.paint(cap(17, 19, 16, 27.5, 1.6, 1.2), "far", lambda *a: 0.6)
        f.paint(cap(33, 17, 35, 22, 2.2, 1.4), "far", lambda *a: 0.6)
        f.paint(cap(35, 22, 34, 27.5, 1.3, 1.1), "far", lambda *a: 0.6)
        # cola caída que se mece
        ta = 0.5 + 0.25 * wave(t, 1, 1.0)
        tx, ty = 38 + math.cos(ta) * 5, 13 + math.sin(ta) * 6
        f.paint(cap(36, 13, tx, ty, 2.0, 0.9), "fur", sh, rough)
        f.paint(cap(tx, ty, tx + 1.5, ty + 4, 0.9, 0.6), "fur", sh, rough)
        # cuerpo flaco con el lomo arqueado
        f.paint(ell(26, 15.5 - br * 0.5, 11.5, 6.0 + br * 0.4), "fur", sh, rough)
        f.paint(ell(16, 15.5 - br * 0.3, 6.5, 6.2), "fur", sh, rough)
        # patas de adelante
        f.paint(cap(13, 18, 12, 27.5, 2.0, 1.4), "fur", lambda nx, ny, d, x, y: 0.55 - 0.4 * nx, rough)
        f.paint(cap(30, 16, 32, 22, 2.6, 1.6), "fur", sh, rough)
        f.paint(cap(32, 22, 31, 27.5, 1.5, 1.2), "fur", lambda nx, ny, d, x, y: 0.5 - 0.4 * nx)
        # cabeza, hocico y mandíbula
        hy = 11 + hd
        f.paint(ell(9.5, hy, 5.5, 4.6), "fur", sh, rough)
        f.paint(cap(6, hy + 1.2, 1.2, hy + 2.6, 2.4, 1.5), "fur", sh)
        jaw = 1.6 if growl else 0.3
        f.paint(cap(6, hy + 3.6 + jaw * 0.3, 1.8, hy + 4.2 + jaw, 1.4, 0.9), "fur", lambda *a: 0.35)
        # orejas
        for ox in (7.5, 11):
            f.paint(lambda x, y, ox=ox: (abs(x - ox) < (y - (hy - 9)) * 0.45 and hy - 9 < y < hy - 3, 0, 0, 0.5), "fur",
                    lambda nx, ny, d, x, y: 0.45)
        img = f.resolve({"fur": fur, "far": far})
        # sarna: calvas rosadas con borde oscuro
        for (mx, my) in ((22, 13), (28, 17), (18, 18), (31, 12)):
            my = int(my - br * 0.5)
            for (dx, dy, c) in ((0, 0, 1), (1, 0, 0), (0, 1, 0)):
                if img.getpixel((mx + dx, my + dy))[3]:
                    img.putpixel((mx + dx, my + dy), mange[c])
        # costillas marcadas
        for k in range(3):
            x = 21 + k * 3
            for y in (16, 17):
                if img.getpixel((x, y + int(-br * 0.5)))[3]:
                    img.putpixel((x, y + int(-br * 0.5)), fur[1])
        # ojo rojo, nariz, dientes
        px(img, 8, hy - 1, P["red_l"]); px(img, 7, hy - 1, P["red"]); px(img, 8, hy - 2, P["outline"])
        px(img, 1, hy + 1, P["outline"]); px(img, 2, hy + 1, P["outline"])
        if growl:
            for x in range(2, 7):
                px(img, x, hy + 3, P["red_d"])
            for x in (2, 4, 6):
                px(img, x, hy + 3, P["white"])
            px(img, 3, hy + 4 + 1, P["white"])
        else:
            px(img, 3, hy + 3, P["white"])
        img = sel_outline(img, P["outline"], P["stone_dd"])
        ground_shadow(img, 22, H_ - 1, 15)
        out.append(img)
    return out


# ---------------------------------------------------------------- Pantano Lodazal
def _tri(ax, ay, bx, by, cx, cy):
    """Triángulo como forma (normal aproximada desde el centro)."""
    mx, my = (ax + bx + cx) / 3, (ay + by + cy) / 3
    def f(x, y):
        def side(px1, py1, px2, py2):
            return (x - px2) * (py1 - py2) - (px1 - px2) * (y - py2)
        d1, d2, d3 = side(ax, ay, bx, by), side(bx, by, cx, cy), side(cx, cy, ax, ay)
        inside = not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))
        return inside, (x - mx) / 8, (y - my) / 8, 0.3
    return f


def rana_frames():
    """Rana venenosa: verde con manchas violetas, panza crema; infla el buche y parpadea."""
    W_, H_ = 32, 26
    skin = [P["green_d"], P["green"], P["green_l"], hexc("c8f0a0")]
    belly = [P["wall_d"], P["cream"], P["wall_l"]]
    sac = [P["purple_d"], P["purple"], P["purple_l"]]
    out = []
    for t in range(FRAMES):
        puff = max(0.0, wave(t, 1, -1.2))                # el buche se infla y se desinfla
        crouch = 1 if t in (6, 7) else 0
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.35 * nx - 0.5 * ny - 0.25 * d
        f.paint(ell(23, 19 + crouch, 6, 4.5), "skin", sh)                         # muslo de atrás
        f.paint(cap(25, 22, 30, 23.5, 2.2, 1.6), "skin", sh)                    # pata de atrás
        f.paint(ell(17, 16.5 + crouch, 11, 6.5), "skin", sh)                      # cuerpo
        f.paint(ell(9, 18 + crouch * 0.5, 4.5 + puff * 1.6, 3.2 + puff * 1.4), "sac", sh)   # buche
        f.paint(ell(17, 20 + crouch, 7, 2.6), "belly", lambda nx, ny, d, x, y: 0.5 - 0.3 * nx)
        f.paint(cap(9, 20, 6, 24, 1.6, 1.4), "skin", sh)                         # mano de adelante
        for ex in (10, 16):                                                       # ojos saltones
            f.paint(ell(ex, 10 + crouch, 3.4, 3.2), "skin", sh)
        img = f.resolve({"skin": skin, "belly": belly, "sac": sac}, strip=0.2)
        for k, ex in enumerate((10, 16)):
            blink = t == 3
            if blink:
                hline(img, ex - 1, 10 + crouch, 3, P["green_d"])
            else:
                rect(img, ex - 1, 9 + crouch, 2, 2, P["outline"]); px(img, ex - 1, 9 + crouch, P["gold_l"])
        for (mx, my) in ((14, 13), (21, 15), (18, 11), (25, 18), (12, 16)):      # manchas venenosas
            px(img, mx, my + crouch, P["purple"]); px(img, mx + 1, my + crouch, P["purple_l"]); px(img, mx, my + 1 + crouch, P["purple_d"])
        hline(img, 5, 16 + crouch, 5, P["green_d"])                               # boca
        if t in (2, 3, 4):                                                        # gota de veneno
            px(img, 6, 17 + crouch + (t - 2), P["purple_l"])
        img = sel_outline(img, P["outline"], P["green_d"])
        ground_shadow(img, 17, H_ - 1, 12)
        out.append(img)
    return out


def mosquito_frames():
    """Mosquito colosal: aletea rápido (alas arriba/abajo), flota, el abdomen lleno de sangre late."""
    W_, H_ = 34, 30
    gray = [P["stone_dd"], P["stone_d"], P["stone"], P["stone_l"]]
    blood = [P["red_d"], P["red"], P["red_l"]]
    out = []
    for t in range(FRAMES):
        hover = round(1.5 * wave(t))
        wing_up = t % 2 == 0
        pulse = 0.4 * wave(t, 2)
        img = canvas(W_, H_)
        # alas translúcidas por detrás
        for (cx, side) in ((14, 0), (20, 1)):
            for y in range(H_):
                for x in range(W_):
                    wy = (6 if wing_up else 13) + hover
                    rx, ry = (6, 3.4) if wing_up else (7, 2.4)
                    d = ((x + 0.5 - cx - side * 2) / rx) ** 2 + ((y + 0.5 - wy) / ry) ** 2
                    if d <= 1:
                        img.putpixel((x, y), (210, 228, 250, 120 if d > 0.6 else 160))
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.35 * nx - 0.5 * ny - 0.2 * d
        for (lx, ly) in ((13, 17), (17, 18), (21, 18)):                          # patas colgando
            f.paint(cap(lx, ly + hover, lx - 1, ly + 7 + hover, 0.7, 0.5), "leg", lambda *a: 0.3)
            f.paint(cap(lx - 1, ly + 7 + hover, lx + 1, ly + 10 + hover, 0.5, 0.4), "leg", lambda *a: 0.3)
        f.paint(ell(26, 18 + hover, 5.5 + pulse, 4.2 + pulse), "blood", sh)       # abdomen
        f.paint(ell(17, 15 + hover, 6.5, 4), "gray", sh)                          # tórax
        f.paint(ell(9, 13 + hover, 3.8, 3.6), "gray", sh)                         # cabeza
        f.paint(cap(6, 15 + hover, 1, 20 + hover, 0.8, 0.5), "leg", lambda *a: 0.3)   # aguijón
        img = f.resolve({"gray": gray, "blood": blood, "leg": [P["outline"], P["stone_dd"]]}, img, 0.2)
        rect(img, 7, 12 + hover, 2, 2, P["red"]); px(img, 7, 12 + hover, P["red_l"])   # ojo compuesto
        for k in range(3):                                                         # anillos del abdomen
            x = 24 + k * 2
            for y in range(16 + hover, 21 + hover):
                if img.getpixel((x, y)) in blood:
                    img.putpixel((x, y), P["red_d"])
        img = sel_outline(img, P["outline"], P["stone_dd"])
        out.append(img)
    return out


def espantapajaros_frames():
    """Espantapájaros encantado: se balancea en el poste, la paja se mueve y los ojos brillan."""
    W_, H_ = 34, 46
    shirt = [P["blue_d"], P["blue"], P["blue_l"]]
    sack = [P["path_dd"], P["path_d"], P["path"], P["path_l"]]
    hat = [P["brown_d"], P["brown"], P["brown_l"]]
    out = []
    for t in range(FRAMES):
        tilt = 0.06 * wave(t)                          # balanceo alrededor del poste
        def rot(x, y, ox=17, oy=40):
            c, s_ = math.cos(-tilt), math.sin(-tilt)
            return ox + (x - ox) * c - (y - oy) * s_, oy + (x - ox) * s_ + (y - oy) * c
        def R(shape):
            return lambda x, y: shape(*rot(x, y))
        f = Field(W_, H_)
        flat = lambda nx, ny, d, x, y: 0.55 - 0.3 * nx - 0.2 * ny
        f.paint(cap(17.5, 18, 17.5, 45.5, 1.6, 1.6), "post", lambda nx, ny, d, x, y: 0.5 - 0.4 * nx)
        f.paint(R(cap(3, 21.5, 31, 21.5, 1.5, 1.5)), "post", lambda nx, ny, d, x, y: 0.6 - 0.4 * ny)
        f.paint(R(lambda x, y: (10 <= x <= 25 and 18 <= y <= 34 + (x % 3 == 0), (x - 17.5) / 8, (y - 26) / 8, 0.3)), "shirt", flat)
        f.paint(R(cap(5, 21.5, 11, 21.5, 2.6, 2.4)), "shirt", flat)
        f.paint(R(cap(24, 21.5, 30, 21.5, 2.4, 2.6)), "shirt", flat)
        f.paint(R(ell(17.5, 12, 7, 6.8)), "sack", lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d)
        f.paint(R(lambda x, y: (8 <= x <= 27 and 5.5 <= y <= 7.5, 0, 0, 0)), "hat", lambda *a: 0.35)
        f.paint(R(lambda x, y: (11.5 <= x <= 23.5 and 0 <= y <= 6, (x - 17.5) / 6, (y - 3) / 6, 0.2)), "hat", flat)
        img = f.resolve({"post": [P["wood_dd"], P["wood_d"], P["wood"], P["wood_l"]], "shirt": shirt, "sack": sack, "hat": hat}, strip=0.15)

        def P_(x, y):
            gx, gy = rot(x, y)                         # inversa aproximada: girar al revés
            c, s_ = math.cos(tilt), math.sin(tilt)
            return round(17 + (x - 17) * c - (y - 40) * s_), round(40 + (x - 17) * s_ + (y - 40) * c)
        # parches, cinta del sombrero, costuras de la boca, ojos encantados
        for (x, y, c) in ((12, 24, "red_d"), (13, 24, "red_d"), (12, 25, "red"), (13, 25, "red_d"),
                          (20, 28, "red_d"), (21, 28, "red"), (20, 29, "red_d"), (21, 29, "red_d")):
            img.putpixel(P_(x, y), P[c])
        for x in range(12, 24):
            img.putpixel(P_(x, 5), P["green"])
        for i in range(7):
            img.putpixel(P_(14 + i, 15 + (i % 2)), P["outline"])
        glow = P["gold_l"] if wave(t, 1, 0.5) > 0 else P["gold"]
        for (ex, ey) in ((14, 10), (20, 10)):
            img.putpixel(P_(ex, ey), glow); img.putpixel(P_(ex + 1, ey), P["outline"])
            img.putpixel(P_(ex, ey + 1), P["outline"]); img.putpixel(P_(ex + 1, ey + 1), P["outline"])
        # paja que asoma de las mangas y de abajo, se mueve con el viento
        for (bx, by, n) in ((3, 20, 4), (30, 20, 4)):
            for k in range(n):
                sw = round(wave(t, 1, k + bx) * 0.8)
                img.putpixel(P_(bx + (k % 2) * (1 if bx > 17 else -1) + sw, by + 2 + k), P["gold"] if k % 2 else P["gold_l"])
        for x in range(11, 25, 2):
            sw = round(wave(t, 1, x * 0.5) * 0.8)
            for k in range(3):
                img.putpixel(P_(x + (sw if k == 2 else 0), 35 + k), P["gold"] if k < 2 else P["gold_d"])
        img = sel_outline(img, P["outline"], P["wood_dd"])
        ground_shadow(img, 17.5, H_ - 1, 6)
        out.append(img)
    return out


def bruja_frames():
    """Bruja Cenagosa: flota sobre la escoba; el ruedo del vestido ondea y un hechizo verde gira en su mano."""
    W_, H_ = 48, 56
    dress = [P["roof_p_d"], P["purple_d"], P["purple"], P["purple_l"]]
    face = [P["witch_d"], P["witch"], P["green_l"]]
    hatc = [P["black"], P["roof_g_d"], P["roof_g"]]
    out = []
    for t in range(FRAMES):
        bob = round(1.2 * wave(t))
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d
        # escoba por detrás, cruzada
        f.paint(cap(6, 47 + bob, 36, 39 + bob, 1.1, 1.1), "broom", lambda nx, ny, d, x, y: 0.6 - 0.4 * ny)
        for k in range(-3, 4):                                                       # cerdas de paja en abanico
            f.paint(cap(35, 39.5 + bob, 44, 39 + bob + k * 1.6, 0.9, 0.6), "straw", lambda nx, ny, d, x, y, k=k: 0.6 - 0.08 * k)
        # vestido acampanado con ruedo que ondea
        def skirt(x, y):
            top, bot = 22 + bob, 46 + bob + 1.2 * math.sin(x * 0.6 + t * math.tau / FRAMES)
            if not top <= y <= bot:
                return False, 0, 0, 1
            u = (y - top) / (bot - top)
            half = 5 + 11 * u
            return abs(x - 21) <= half, (x - 21) / half, u * 2 - 1, (abs(x - 21) / half) ** 2
        f.paint(skirt, "dress", lambda nx, ny, d, x, y: 0.55 - 0.45 * nx - 0.15 * ny)
        # brazo hacia adelante (la mano con el hechizo)
        f.paint(cap(26, 25 + bob, 33, 28 + bob, 2.4, 1.8), "dress", sh)
        f.paint(ell(34.5, 28 + bob, 1.9, 1.9), "face", sh)
        # pelo gris largo, cara verde con nariz ganchuda
        for (hx, top_y, ln) in ((15, 13, 16), (16.5, 13, 13), (27.5, 13, 15), (29, 14, 12)):     # mechones grises a los costados
            sway = 0.8 * wave(t, 1, hx)
            f.paint(cap(hx, top_y + bob, hx + sway + (1 if hx > 21 else -1), top_y + ln + bob, 1.1, 0.6), "hair",
                    lambda nx, ny, d, x, y: 0.45 - 0.3 * nx)
        f.paint(ell(21.5, 18 + bob, 6, 6.2), "face", sh)
        f.paint(cap(16.5, 18 + bob, 13.5, 21 + bob, 1.4, 0.8), "face", lambda *a: 0.45)
        # sombrero: ala ancha y cono con la punta doblada hacia atrás
        f.paint(ell(21.5, 11.5 + bob, 13, 1.8), "hat", lambda nx, ny, d, x, y: 0.4 - 0.3 * nx)
        f.paint(_tri(14, 11 + bob, 29, 11 + bob, 25, -2 + bob), "hat", lambda nx, ny, d, x, y: 0.5 - 0.5 * nx)
        f.paint(cap(25, -1 + bob, 30, 2 + bob, 1.3, 0.8), "hat", lambda *a: 0.3)
        img = f.resolve({"broom": [P["wood_dd"], P["wood_d"], P["wood"]], "straw": [P["gold_d"], P["gold"], P["gold_l"]],
                         "dress": dress, "face": face, "hair": [P["stone_dd"], P["stone_d"], P["stone"]], "hat": hatc}, strip=0.15)
        straw = [P["gold_d"], P["gold"], P["gold_l"]]
        for y in range(30, 50):                                                      # cerdas separadas
            for x in range(34, 46):
                if img.getpixel((x, y)) in straw and (y - bob) % 2:
                    img.putpixel((x, y), P["gold_d"])
        for x in range(15, 29):                                                      # cinta verde del sombrero
            if img.getpixel((x, 9 + bob)) in hatc:
                img.putpixel((x, 9 + bob), P["green"])
        for y in range(28 + bob, 47 + bob, 5):                                       # pliegues del vestido
            for x in range(10, 34):
                if img.getpixel((x, y)) in dress[1:]:
                    img.putpixel((x, y), dress[0])
        glow = P["gold_l"] if t % 4 < 2 else P["green_l"]                            # ojos
        for ex in (18, 22):
            px(img, ex, 17 + bob, glow); px(img, ex + 1, 17 + bob, P["outline"])
        hline(img, 18, 21 + bob, 4, P["black"])                                      # boca torcida
        px(img, 22, 22 + bob, P["black"])
        # hechizo: tres chispas que giran alrededor de la mano (una vuelta por loop)
        for k in range(3):
            a = math.tau * (t / FRAMES + k / 3)
            x, y = round(36 + math.cos(a) * 4), round(26 + bob + math.sin(a) * 3)
            px(img, x, y, P["green_l"]); px(img, x + 1, y, P["green"])
        px(img, 37, 24 + bob - (t % 4), P["slime_hl"])
        img = sel_outline(img, P["outline"], P["roof_p_d"])
        ground_shadow(img, 21, H_ - 2, 12)
        out.append(img)
    return out


# ---------------------------------------------------------------- Minas de Hierroviejo
def _rect(x0, y0, x1, y1):
    """Rectángulo como forma: la 'normal' sale de la posición relativa (para luz de caja)."""
    def f(x, y):
        inside = x0 <= x <= x1 and y0 <= y <= y1
        return inside, (x - (x0 + x1) / 2) / max(1, (x1 - x0) / 2), (y - (y0 + y1) / 2) / max(1, (y1 - y0) / 2), 0.3
    return f


def box_shade(nx, ny, d, x, y):
    """Luz de caja: cara plana, canto de arriba y de la izquierda claros, derecha y abajo oscuros."""
    v = 0.55
    if ny < -0.8 or nx < -0.85:
        v += 0.25
    if nx > 0.8 or ny > 0.85:
        v -= 0.25
    return v


def murcielago_frames():
    """Murciélago de mina con casco de minero: aletea, flota y la lámpara titila."""
    W_, H_ = 40, 28
    body = [P["roof_g_dd"] if "roof_g_dd" in P else P["outline"], P["roof_g_d"], P["roof_g"], P["roof_g_l"]]
    wing = [P["roof_p_d"], P["purple_d"], P["purple"]]
    flap = [-6, -3, 1, 4, 6, 4, 1, -3]                  # punta del ala: negativo = arriba
    out = []
    for t in range(FRAMES):
        bob = round(1.5 * wave(t, 1, 1.5))
        tip = flap[t]
        f = Field(W_, H_)
        for side in (-1, 1):                           # alas: tres dedos con la membrana entre medio
            sx, sy = 20 + side * 5, 14 + bob
            pts = [(20 + side * 19, 12 + tip + bob), (20 + side * 16, 18 + tip * 0.6 + bob), (20 + side * 10, 21 + tip * 0.3 + bob)]
            for (ex, ey) in pts:
                f.paint(cap(sx, sy, ex, ey, 1.0, 0.6), "bone", lambda *a: 0.3)
            for k in range(len(pts) - 1):
                (ax, ay), (bx, by) = pts[k], pts[k + 1]
                f.paint(_tri(sx, sy, ax, ay, bx, by), "wing", lambda nx, ny, d, x, y: 0.5 - 0.3 * ny)
            f.paint(_tri(sx, sy, pts[-1][0], pts[-1][1], 20, 20 + bob), "wing", lambda *a: 0.4)
        f.paint(ell(20, 15 + bob, 6, 6), "body", lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d)
        for side in (-1, 1):                           # orejas
            f.paint(_tri(20 + side * 2, 11 + bob, 20 + side * 6, 10 + bob, 20 + side * 5, 5 + bob), "body", lambda *a: 0.5)
        img = f.resolve({"body": body, "wing": wing, "bone": [P["roof_g_d"], P["roof_g_d"]]}, strip=0.15)
        # casco amarillo con la lámpara
        rect(img, 15, 8 + bob, 11, 3, P["gold"]); hline(img, 15, 8 + bob, 11, P["gold_l"]); hline(img, 14, 10 + bob, 13, P["gold_d"])
        lamp = P["white"] if t % 3 else P["window"]
        rect(img, 19, 6 + bob, 3, 2, P["window"]); px(img, 20, 6 + bob, lamp)
        # ojos rojos y colmillos
        for ex in (17, 22):
            rect(img, ex, 13 + bob, 2, 2, P["red"]); px(img, ex, 13 + bob, P["red_l"])
        px(img, 18, 18 + bob, P["white"]); px(img, 22, 18 + bob, P["white"])
        hline(img, 18, 17 + bob, 5, P["outline"])
        img = sel_outline(img, P["outline"], P["roof_p_d"])
        out.append(img)
    return out


def golem_frames():
    """Gólem de hierro: placas remachadas, brazos de piedra y un núcleo de cristal que late."""
    W_, H_ = 44, 50
    iron = [P["iron_dd"], P["iron_d"], P["iron"], P["iron_l"]]
    stone = [P["stone_dd"], P["stone_d"], P["stone"], P["stone_l"]]
    out = []
    for t in range(FRAMES):
        br = 1 if wave(t) > 0.3 else 0                 # al respirar el torso sube 1 px
        f = Field(W_, H_)
        f.paint(_rect(12, 38, 19, 49), "iron", box_shade)
        f.paint(_rect(24, 38, 31, 49), "iron", box_shade)
        f.paint(_rect(8, 16 - br, 35, 39 - br), "iron", box_shade)
        f.paint(_rect(14, 5 - br, 29, 16 - br), "stone", box_shade)
        sw = round(0.6 * wave(t, 1, 0.8))
        f.paint(_rect(1, 18 - br + sw, 8, 37 - br + sw), "stone", box_shade)
        f.paint(_rect(0, 36 - br + sw, 9, 43 - br + sw), "stone", box_shade)
        f.paint(_rect(35, 18 - br - sw, 42, 37 - br - sw), "stone", box_shade)
        f.paint(_rect(34, 36 - br - sw, 43, 43 - br - sw), "stone", box_shade)
        img = f.resolve({"iron": iron, "stone": stone}, strip=0)
        # juntas entre placas y remaches
        for x in range(9, 35):
            img.putpixel((x, 27 - br), P["iron_d"])
        for y in range(17 - br, 39 - br):
            img.putpixel((21, y), P["iron_d"]) if not (23 - br <= y <= 32 - br) else None
        for (x, y) in ((10, 18), (33, 18), (10, 37), (33, 37), (10, 29), (33, 29)):
            px(img, x, y - br, P["iron_l"]); px(img, x + 1, y + 1 - br, P["iron_dd"])
        # grietas en la piedra
        for (x, y) in ((3, 24), (4, 25), (4, 26), (38, 22), (39, 23), (17, 8), (18, 9)):
            px(img, x, y - br, P["stone_dd"])
        # núcleo de cristal que late, con brillo alrededor
        k = (wave(t) + 1) / 2
        core = [P["crystal_d"], P["crystal"], P["crystal_l"], P["white"]]
        for y in range(22, 35):
            for x in range(16, 28):
                d = math.hypot(x + 0.5 - 22, (y + 0.5 - 28.5) * 1.1)
                if d < 4.8:
                    v = 0.9 - d / 6 + 0.2 * k - 0.15 * ((x - 22) + (y - 28) * 0.5) / 5
                    img.putpixel((x, y - br), core[band(v, 4, x, y, 0.3)])
                elif d < 5.8:
                    img.putpixel((x, y - br), P["iron_dd"])
        # ojos de cristal
        for ex in (17, 24):
            rect(img, ex, 9 - br, 3, 2, P["crystal_l"] if k > 0.3 else P["crystal"]); px(img, ex, 9 - br, P["white"])
        # polvo que cae del hombro
        for (dx_, ph) in ((5, 0), (38, 4)):
            a = (t + ph) % FRAMES
            if a < 5:
                px(img, dx_, 44 + a, P["stone_l"])
        img = sel_outline(img, P["outline"], P["iron_dd"])
        ground_shadow(img, 22, H_ - 1, 14)
        out.append(img)
    return out


def guardia_frames():
    """Guardia de la Casa Pura: yelmo con pluma roja, tabardo blanco con el sello del cáliz, lanza."""
    W_, H_ = 36, 48
    iron = [P["iron_dd"], P["iron_d"], P["iron"], P["iron_l"]]
    pure = [P["pure_d"], P["pure"], P["white"]]
    out = []
    for t in range(FRAMES):
        br = 1 if wave(t) > 0.3 else 0
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d
        f.paint(cap(28, 4, 28, 46, 0.7, 0.7), "wood", lambda nx, ny, d, x, y: 0.5 - 0.4 * nx)
        f.paint(_rect(12, 33, 16, 46), "iron", box_shade); f.paint(_rect(19, 33, 23, 46), "iron", box_shade)
        f.paint(_rect(11, 44, 17, 47), "boot", box_shade); f.paint(_rect(18, 44, 24, 47), "boot", box_shade)
        f.paint(cap(7, 18 - br, 6, 29 - br, 2.4, 2.0), "iron", sh)           # brazo izquierdo
        f.paint(cap(29, 18 - br, 28, 26 - br, 2.4, 2.0), "iron", sh)         # brazo con la lanza
        f.paint(ell(18, 18 - br, 9.5, 3), "iron", sh)                        # hombreras
        f.paint(lambda x, y: (9 <= x <= 26 and 17 - br <= y <= 36 - br + (1 if (x - 9) % 4 < 2 else 0), (x - 17.5) / 9, (y - 26) / 10, 0.3), "pure",
                lambda nx, ny, d, x, y: 0.6 - 0.35 * nx)
        f.paint(ell(18, 10 - br, 6, 6.5), "iron", sh)                        # yelmo
        img = f.resolve({"iron": iron, "pure": pure, "wood": [P["wood_dd"], P["wood_d"], P["wood"]], "boot": [P["wood_dd"], P["brown_d"], P["brown"]]}, strip=0.15)
        # punta de la lanza
        for i in range(5):
            hline(img, 28 - i // 2, 0 + i, 1 + (i // 2) * 2, P["iron_l"] if i < 3 else P["iron"])
        # visera y ojos
        hline(img, 13, 10 - br, 10, P["outline"])
        if t in (2, 3):
            px(img, 15, 10 - br, P["red_l"]); px(img, 20, 10 - br, P["red_l"])
        # pluma roja que se mece
        sw = round(wave(t, 1, 0.5))
        for k in range(5):
            px(img, 18 + (sw if k < 2 else 0) + (k // 2), 1 + k - br, P["pure_red"] if k else P["red"])
        # sello del cáliz en el tabardo y cinturón
        for (x, y) in ((15, 22), (16, 22), (17, 22), (18, 22), (19, 22), (20, 22), (16, 23), (17, 23), (18, 23), (19, 23),
                       (17, 24), (18, 24), (17, 25), (18, 25), (16, 26), (17, 26), (18, 26), (19, 26)):
            px(img, x, y - br, P["pure_red"])
        hline(img, 9, 31 - br, 18, P["wood_d"]); px(img, 17, 31 - br, P["gold"])
        img = sel_outline(img, P["outline"], P["iron_dd"])
        ground_shadow(img, 18, H_ - 1, 9)
        out.append(img)
    return out


def brunn_frames():
    """Capataz Brunn: grandote, pelado, bigote, saco de la Casa Pura; revolea el látigo."""
    W_, H_ = 52, 58
    skin = [P["skin_d"], P["skin"], hexc("ffd8b8")]
    pure = [P["pure_d"], P["pure"], P["white"]]
    out = []
    for t in range(FRAMES):
        br = 1 if wave(t) > 0.3 else 0
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.25 * d
        f.paint(_rect(15, 42, 23, 54), "pants", box_shade); f.paint(_rect(27, 42, 35, 54), "pants", box_shade)
        f.paint(_rect(13, 53, 24, 57), "boot", box_shade); f.paint(_rect(26, 53, 37, 57), "boot", box_shade)
        f.paint(ell(25, 31 - br, 15.5, 14 + br * 0.4), "pure", lambda nx, ny, d, x, y: 0.6 - 0.35 * nx - 0.3 * ny)   # panza
        f.paint(cap(8, 21 - br, 7, 36 - br, 3.4, 3.0), "pure", sh)                     # brazo izquierdo
        f.paint(ell(7, 38 - br, 3.2, 3), "skin", sh)                                   # puño
        f.paint(cap(42, 21 - br, 43, 30 - br, 3.4, 3.0), "pure", sh)                   # brazo del látigo
        f.paint(ell(43, 32 - br, 3.2, 3), "skin", sh)
        f.paint(ell(25, 11 - br, 9, 9.2), "skin", sh)                                  # cabeza pelada
        img = f.resolve({"pure": pure, "skin": skin, "pants": [P["outline"], P["roof_g_d"], P["roof_g"]], "boot": [P["outline"], P["black"], P["roof_g_d"]]}, strip=0.15)
        # brillo de la pelada y gota de sudor
        px(img, 21, 5 - br, P["white"]); px(img, 22, 4 - br, P["white"])
        if t in (5, 6, 7):
            px(img, 31, 7 + (t - 5) - br, P["ice_l"])
        # cejas enojadas, ojos, bigote grande
        for (x0, d_) in ((19, 1), (28, -1)):
            for i in range(4):
                px(img, x0 + i, 8 - br + (i * d_ // 2 if d_ > 0 else (3 - i) // 2), P["brown_d"])
        rect(img, 20, 10 - br, 3, 2, P["outline"]); rect(img, 28, 10 - br, 3, 2, P["outline"])
        px(img, 20, 10 - br, P["white"]); px(img, 28, 10 - br, P["white"])
        hline(img, 19, 15 - br, 13, P["brown_d"]); hline(img, 17, 16 - br, 5, P["brown_d"]); hline(img, 29, 16 - br, 5, P["brown_d"])
        px(img, 17, 17 - br, P["brown_d"]); px(img, 33, 17 - br, P["brown_d"])
        # cinturón con hebilla, sello y botones
        for x in range(11, 40):
            if img.getpixel((x, 38 - br)) in pure:
                img.putpixel((x, 38 - br), P["brown_d"])
        rect(img, 23, 37 - br, 4, 3, P["gold"]); px(img, 24, 38 - br, P["gold_d"])
        for (x, y) in ((15, 24), (16, 24), (17, 24), (18, 24), (16, 25), (17, 25), (16, 26), (17, 26), (15, 27), (18, 27)):
            px(img, x, y - br, P["pure_red"])
        for y in (24, 29, 33):
            px(img, 25, y - br, P["pure_d"])
        # látigo: una onda que corre por la cuerda (de la mano a la punta)
        hx, hy = 44, 33 - br
        pts = []
        for k in range(16):
            u = k / 15
            x = hx + 2 + u * 5 - u * u * 6
            y = hy + u * 22
            x += 3.5 * u * math.sin(math.tau * (u * 1.2 - t / FRAMES))
            pts.append((round(x), round(y)))
        for (x, y) in pts:
            if 0 <= x < W_ and 0 <= y < H_:
                img.putpixel((x, y), P["brown_d"])
                if x + 1 < W_ and img.getpixel((x + 1, y))[3] == 0:
                    img.putpixel((x + 1, y), P["brown"])
        img = sel_outline(img, P["outline"], P["pure_d"])
        ground_shadow(img, 25, H_ - 1, 14)
        out.append(img)
    return out


# ---------------------------------------------------------------- Archivo del Astro
def libro_frames():
    """Grimorio volador: tapas violetas que aletean, páginas con runas, ojos dorados y chispas que giran."""
    W_, H_ = 32, 28
    cover = [P["roof_p_d"], P["purple_d"], P["purple"], P["purple_l"]]
    page = [P["wall_d"], P["cream"], P["wall_l"]]
    flap = [0, 3, 6, 8, 6, 3, 0, -2]
    out = []
    for t in range(FRAMES):
        bob = round(1.5 * wave(t, 1, 0.7))
        a = flap[t]
        f = Field(W_, H_)
        for side in (-1, 1):                          # tapas como alas: bisagra en el lomo
            hx, hy = 16, 20 + bob
            tip = (16 + side * 15, 15 - a + bob)
            low = (16 + side * 14, 24 - a * 0.5 + bob)
            f.paint(_tri(hx, hy - 7, tip[0], tip[1], low[0], low[1]), "cover", lambda nx, ny, d, x, y: 0.55 - 0.4 * ny)
            f.paint(_tri(hx, hy, tip[0], tip[1], low[0], low[1]), "cover", lambda nx, ny, d, x, y: 0.4 - 0.3 * ny)
        f.paint(_rect(8, 12 + bob, 24, 22 + bob), "page", lambda nx, ny, d, x, y: 0.6 - 0.25 * abs(nx) - 0.2 * ny)
        img = f.resolve({"cover": cover, "page": page}, strip=0.15)
        vline(img, 16, 12 + bob, 11, P["wall_d"])                                # lomo
        for (y, w) in ((14, 6), (16, 5), (18, 6), (20, 4)):                     # renglones de runas
            for x in range(9, 9 + w):
                if (x + y + t) % 3:
                    img.putpixel((x, y + bob), P["astral_l"] if y == 16 and t % 4 < 2 else P["stone_d"])
            for x in range(17, 17 + w):
                if (x * 2 + y) % 3:
                    img.putpixel((x, y + bob), P["stone_d"])
        for ex in (11, 20):                                                     # ojos rúnicos arriba de las páginas
            rect(img, ex, 9 + bob, 2, 2, P["gold_l"] if t % 4 else P["white"]); px(img, ex + 1, 10 + bob, P["gold_d"])
        for (cx, cy) in ((8, 12), (24, 12)):                                    # esquineros dorados
            px(img, cx, cy + bob, P["gold"])
        for k in range(3):                                                      # chispas que giran alrededor
            ang = math.tau * (t / FRAMES + k / 3)
            x, y = round(16 + math.cos(ang) * 14), round(14 + bob + math.sin(ang) * 6)
            if 0 <= x < W_ and 0 <= y < H_:
                img.putpixel((x, y), P["gold"] if k else P["gold_l"])
        img = sel_outline(img, P["outline"], P["roof_p_d"])
        out.append(img)
    return out


def armadura_frames():
    """Armadura vacía: placas de hierro con runas astrales que laten, adentro del yelmo solo vacío y dos luces."""
    W_, H_ = 40, 50
    iron = [P["iron_dd"], P["iron_d"], P["iron"], P["iron_l"]]
    out = []
    for t in range(FRAMES):
        bob = 1 if wave(t) > 0.3 else 0                # flota un poquito: las piezas no se tocan
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d
        f.paint(_rect(12, 35, 16, 48), "iron", box_shade); f.paint(_rect(20, 35, 24, 48), "iron", box_shade)
        f.paint(_rect(11, 46, 17, 49), "iron", box_shade); f.paint(_rect(19, 46, 25, 49), "iron", box_shade)
        f.paint(_rect(10, 17 - bob, 26, 34 - bob), "iron", lambda nx, ny, d, x, y: 0.6 - 0.35 * nx - 0.25 * ny)
        f.paint(ell(18, 17 - bob, 10, 3.5), "iron", sh)                         # hombreras
        f.paint(cap(7, 18 - bob, 6, 30 - bob, 2.6, 2.2), "iron", sh)
        f.paint(cap(29, 18 - bob, 31, 28 - bob, 2.6, 2.2), "iron", sh)
        f.paint(cap(34, 3 - bob, 34, 31 - bob, 1.1, 1.1), "blade", lambda nx, ny, d, x, y: 0.7 - 0.5 * nx)
        f.paint(ell(18, 9 - bob * 2, 6.5, 7), "iron", sh)                       # yelmo (flota más)
        img = f.resolve({"iron": iron, "blade": [P["iron_d"], P["iron"], P["iron_l"], P["white"]]}, strip=0.15)
        hline(img, 30, 30 - bob, 9, P["gold_d"]); hline(img, 30, 29 - bob, 9, P["gold"])   # guarda de la espada
        rect(img, 33, 31 - bob, 3, 3, P["wood_d"])
        for y in range(19 - bob, 34 - bob):                                     # canto del peto
            img.putpixel((18, y), P["iron_d"])
        rect(img, 13, 8 - bob * 2, 11, 4, P["void"])                            # el vacío de adentro
        lt = P["astral_l"] if t % 4 != 3 else P["void_l"]
        px(img, 15, 9 - bob * 2, lt); px(img, 21, 9 - bob * 2, lt)
        k = (wave(t) + 1) / 2
        for (x, y) in ((13, 22), (23, 26), (14, 30), (22, 20)):               # runas que laten
            c = P["astral_l"] if k > 0.5 else P["astral"]
            px(img, x, y - bob, c); px(img, x + 1, y - bob + 1, c); px(img, x, y - bob + 2, c)
        for j in range(3):                                                      # hilos de luz por el cuello
            a = (t + j * 3) % FRAMES
            if a < 5:
                px(img, 16 + j * 2, 15 - bob - a, P["astral_l"] if a < 3 else P["astral"])
        img = sel_outline(img, P["outline"], P["iron_dd"])
        ground_shadow(img, 18, H_ - 1, 9)
        out.append(img)
    return out


def espectro_frames():
    """Espectro erudito: fantasma con anteojos y un libro rojo; translúcido, el ruedo deshilachado ondea."""
    W_, H_ = 34, 46
    ghost = [P["ghost_d"], P["ghost"], (230, 250, 255, 190)]
    out = []
    for t in range(FRAMES):
        bob = round(1.5 * wave(t))
        f = Field(W_, H_)

        def body(x, y):
            if not 10 + bob <= y <= 44:
                return False, 0, 0, 1
            half = 8 + (y - 10 - bob) / 4.5
            sway = 1.6 * math.sin(y / 4 + t * math.tau / FRAMES)
            hem = y > 37 and (int(x + t) % 4 >= 2) and y > 40 - (x % 3)
            inside = abs(x - 17 - sway) <= half and not hem
            return inside, (x - 17 - sway) / half, 0, ((x - 17 - sway) / half) ** 2
        f.paint(body, "ghost", lambda nx, ny, d, x, y: 0.6 - 0.45 * nx - (y - 10) * 0.008)
        f.paint(ell(17, 11 + bob, 7, 7), "ghost", lambda nx, ny, d, x, y: 0.6 - 0.4 * nx - 0.45 * ny - 0.15 * d)
        f.paint(cap(24, 18 + bob, 26, 24 + bob, 1.8, 1.5), "ghost", lambda *a: 0.4)   # brazo con el libro
        img = f.resolve({"ghost": ghost}, strip=0.2)
        rect(img, 13, 9 + bob, 3, 3, P["void"]); rect(img, 19, 9 + bob, 3, 3, P["void"])   # ojos huecos
        if t in (3, 4):
            px(img, 14, 10 + bob, P["astral_l"]); px(img, 20, 10 + bob, P["astral_l"])
        rect(img, 15, 14 + bob, 4, 2 + (1 if t in (5, 6) else 0), P["void"])                  # boca que suspira
        hline(img, 12, 9 + bob, 11, P["gold_d"]); px(img, 16, 9 + bob, P["gold"])           # anteojos
        rect(img, 23, 22 + bob, 7, 6, P["red_d"]); rect(img, 23, 22 + bob, 7, 1, P["red"]); vline(img, 26, 22 + bob, 6, P["gold"])
        if t == 2:
            px(img, 24, 23 + bob, P["white"])
        img = sel_outline(img, (60, 90, 110, 200), (140, 180, 200, 200))
        out.append(img)
    return out


def archivista_frames():
    """La Archivista: túnica astral con botones dorados, rodete gris, anteojos; cuatro libros giran a su alrededor."""
    W_, H_ = 48, 58
    robe = [P["astral_d"], P["astral"], P["astral_l"]]
    skin = [P["skin_d"], P["skin"], hexc("ffd8b8")]
    hair = [P["stone"], P["stone_l"], P["white"]]
    out = []
    for t in range(FRAMES):
        bob = 1 if wave(t) > 0.3 else 0
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d

        def robe_shape(x, y):
            if not 19 + bob <= y <= 56:
                return False, 0, 0, 1
            half = 8 + (y - 19 - bob) / 2.8 + (0.8 * math.sin(x * 0.7 + t * math.tau / FRAMES) if y > 52 else 0)
            return abs(x - 24) <= half, (x - 24) / half, 0, ((x - 24) / half) ** 2
        f.paint(robe_shape, "robe", lambda nx, ny, d, x, y: 0.62 - 0.45 * nx)
        f.paint(cap(30, 22 + bob, 33, 28 + bob, 2.4, 2.0), "robe", sh)          # brazo con el fragmento
        f.paint(ell(33, 28 + bob, 1.8, 1.8), "skin", sh)
        f.paint(ell(24, 13 + bob, 6, 7), "skin", sh)                             # cara
        f.paint(ell(24, 6 + bob, 6.5, 3.4), "hair", sh)                          # pelo y rodete
        f.paint(ell(24, 2.8 + bob, 3.2, 2.6), "hair", sh)
        f.paint(cap(18, 7 + bob, 18, 15 + bob, 1.2, 0.9), "hair", sh)
        f.paint(cap(30, 7 + bob, 30, 15 + bob, 1.2, 0.9), "hair", sh)
        img = f.resolve({"robe": robe, "skin": skin, "hair": hair}, strip=0.15)
        for y in range(22, 56, 6):                                                # botones dorados
            px(img, 24, y + (bob if y < 50 else 0), P["gold"])
        for y in range(26, 56, 6):                                                # pliegues
            for x in range(10, 38):
                if img.getpixel((x, y)) == robe[1] and (x * 3 + y) % 5 == 0:
                    img.putpixel((x, y), robe[0])
        rect(img, 21, 12 + bob, 2, 2, P["outline"]); rect(img, 26, 12 + bob, 2, 2, P["outline"])   # ojos
        hline(img, 20, 11 + bob, 9, P["gold_d"]); px(img, 24, 12 + bob, P["gold_d"])            # anteojos
        hline(img, 22, 17 + bob, 4, P["skin_d"])
        # fragmento del Cáliz brillando en la mano
        k = (wave(t, 2) + 1) / 2
        for (x, y, c) in ((35, 26, 3), (36, 27, 2), (35, 28, 2), (34, 27, 3), (35, 27, 4)):
            px(img, x, y + bob, RAMP["logo"][min(5, c + (1 if k > 0.5 else 0))])
        # libros que orbitan (una vuelta por loop); los de atrás se tapan con ella
        books = []
        for b, col in enumerate(("red", "blue", "green", "purple")):
            ang = math.tau * (t / FRAMES + b / 4)
            bx, by = 24 + math.cos(ang) * 21, 30 + math.sin(ang) * 9
            books.append((math.sin(ang), bx, by, col))
        for (depth, bx, by, col) in sorted(books):
            x0, y0 = round(bx) - 3, round(by) - 3
            for y in range(y0, y0 + 6):
                for x in range(x0, x0 + 7):
                    if not (0 <= x < W_ and 0 <= y < H_):
                        continue
                    if depth < 0 and img.getpixel((x, y))[3]:
                        continue                                                    # pasa por detrás
                    c = P[col + "_d"] if x > x0 + 4 or y == y0 + 5 else P[col]
                    if x == x0 + 3:
                        c = P["gold"]
                    img.putpixel((x, y), c)
        img = sel_outline(img, P["outline"], P["astral_d"])
        ground_shadow(img, 24, H_ - 1, 14)
        out.append(img)
    return out


# ---------------------------------------------------------------- Barrios de la Niebla
def ladron_frames():
    """Ladrón de la Niebla: capucha gris, pañuelo rojo, bolsa robada; hace girar el cuchillo y mira de reojo."""
    W_, H_ = 34, 46
    cloak = [P["roof_g_d"], P["roof_g"], P["roof_g_l"]]
    out = []
    for t in range(FRAMES):
        bob = 1 if wave(t) > 0.3 else 0
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d
        f.paint(_rect(11, 34, 15, 45), "pants", box_shade); f.paint(_rect(19, 34, 23, 45), "pants", box_shade)

        def cl(x, y):                                      # capa acampanada que tapa el cuerpo
            if not 15 + bob <= y <= 37:
                return False, 0, 0, 1
            half = 7 + (y - 15 - bob) / 4
            return abs(x - 17) <= half, (x - 17) / half, 0, ((x - 17) / half) ** 2
        f.paint(cl, "cloak", lambda nx, ny, d, x, y: 0.6 - 0.45 * nx)
        f.paint(ell(17, 10 + bob, 7, 7.5), "cloak", sh)                          # capucha
        f.paint(ell(7, 30 + bob, 4, 4), "bag", sh)                               # bolsa robada
        f.paint(cap(25, 24 + bob, 28, 28 + bob, 2.0, 1.6), "cloak", sh)          # brazo del cuchillo
        img = f.resolve({"cloak": cloak, "pants": [P["outline"], P["nground_d"], P["nground"]], "bag": [P["brown"], P["brown_l"], P["path_l"]]}, strip=0.15)
        rect(img, 12, 8 + bob, 10, 4, P["skin"]); hline(img, 12, 8 + bob, 10, P["skin_d"])   # cara en sombra
        look = (0, -1, -1, 0, 1, 1, 0, 0)[t]
        rect(img, 13 + look + 1, 9 + bob, 2, 1, P["outline"]); rect(img, 18 + look + 1, 9 + bob, 2, 1, P["outline"])
        rect(img, 11, 12 + bob, 12, 3, P["red_d"]); hline(img, 11, 12 + bob, 12, P["red"])           # pañuelo
        flut = round(wave(t, 2))
        for k in range(4):                                                        # punta del pañuelo al viento
            px(img, 23 + k, 13 + bob + (flut if k > 1 else 0), P["red"] if k < 2 else P["red_d"])
        for y in range(18, 37, 4):                                                # pliegues de la capa
            px(img, 17, y + bob, cloak[0])
        hline(img, 5, 27 + bob, 4, P["brown_d"]); px(img, 7, 26 + bob, P["gold"])                     # atadura y moneda
        # cuchillo que gira en la mano
        ang = -1.1 + 0.5 * wave(t, 1)
        hx, hy = 28, 28 + bob
        for k in range(1, 7):
            x, y = round(hx + math.cos(ang) * k), round(hy + math.sin(ang) * k)
            px(img, x, y, P["iron_l"] if k < 6 else P["white"])
        rect(img, 27, 28 + bob, 2, 2, P["skin"])
        img = sel_outline(img, P["outline"], P["roof_g_d"])
        ground_shadow(img, 17, H_ - 1, 8)
        out.append(img)
    return out


def perro_frames():
    """Perro de guerra de la Casa Pura: moloso marrón con collar de púas; gruñe, babea y mueve la cola."""
    W_, H_ = 44, 30
    fur = [P["wood_dd"], P["brown_d"], P["brown"], P["brown_l"]]
    far = [P["outline"], P["wood_dd"], P["brown_d"]]
    out = []
    for t in range(FRAMES):
        br = 0.4 * wave(t)
        growl = t in (3, 4, 5)
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.5 * ny - 0.25 * d
        f.paint(cap(17, 20, 16, 28, 1.9, 1.6), "far", lambda *a: 0.6)
        f.paint(cap(33, 19, 34, 28, 2.1, 1.6), "far", lambda *a: 0.6)
        wag = 2 * wave(t, 2)
        f.paint(cap(38, 13 - br, 42, 8 + wag, 1.4, 0.9), "fur", sh)              # cola corta
        f.paint(ell(26, 16 - br * 0.5, 12, 6.8 + br * 0.3), "fur", sh)          # cuerpo ancho
        f.paint(ell(14, 15 - br * 0.3, 7.5, 7.2), "fur", sh)                     # pecho
        f.paint(cap(12, 19, 11, 28, 2.4, 1.9), "fur", lambda nx, ny, d, x, y: 0.55 - 0.4 * nx)
        f.paint(cap(30, 18, 31, 28, 2.4, 1.9), "fur", lambda nx, ny, d, x, y: 0.5 - 0.4 * nx)
        hy = 11
        f.paint(ell(9, hy, 6, 5.2), "fur", sh)                                   # cabeza
        f.paint(cap(5, hy + 1.5, 1.5, hy + 2.5, 3.0, 2.4), "fur", sh)            # hocico ancho
        f.paint(cap(5, hy + 4.5 + (1 if growl else 0), 2, hy + 5 + (1.5 if growl else 0), 1.6, 1.2), "fur", lambda *a: 0.3)
        for ox in (7, 11):                                                        # orejas cortadas
            f.paint(_tri(ox - 1.5, hy - 4, ox + 1.5, hy - 4, ox, hy - 7.5), "fur", lambda *a: 0.4)
        img = f.resolve({"fur": fur, "far": far}, strip=0.15)
        # collar de púas
        for y in range(hy + 3, hy + 9):
            x = 13 + (y - hy - 3) // 3
            px(img, x, y, P["iron_dd"]); px(img, x + 1, y, P["iron"])
            if y % 2:
                px(img, x - 1, y, P["iron_l"])
        px(img, 7, hy - 1, P["red_l"]); px(img, 8, hy - 1, P["outline"])         # ojo
        px(img, 0, hy + 1, P["outline"]); px(img, 1, hy + 1, P["outline"])       # nariz
        if growl:
            for x in range(1, 7):
                px(img, x, hy + 4, P["red_d"])
            for x in (1, 3, 5):
                px(img, x, hy + 4, P["white"])
            px(img, 2, hy + 6 + (t - 3), P["foam"])                              # baba
        else:
            px(img, 2, hy + 4, P["white"]); px(img, 5, hy + 4, P["white"])
        img = sel_outline(img, P["outline"], P["wood_dd"])
        ground_shadow(img, 22, H_ - 1, 15)
        out.append(img)
    return out


def alquimista_frames():
    """Alquimista de la Casa Pura: máscara de pico, gafas verdes, guardapolvo blanco; los frascos burbujean."""
    W_, H_ = 36, 48
    coat = [P["pure_d"], P["pure"], P["white"]]
    mask = [P["stone_d"], P["pure_d"], P["pure"]]
    out = []
    for t in range(FRAMES):
        bob = 1 if wave(t) > 0.3 else 0
        lift = round(2 * max(0.0, wave(t, 1, 1.0)))       # levanta el frasco violeta
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d
        f.paint(_rect(12, 36, 16, 46), "boot", box_shade); f.paint(_rect(19, 36, 23, 46), "boot", box_shade)

        def coat_shape(x, y):
            if not 16 + bob <= y <= 39:
                return False, 0, 0, 1
            half = 9 + (y - 16 - bob) / 7
            return abs(x - 17.5) <= half, (x - 17.5) / half, 0, 0.3
        f.paint(coat_shape, "coat", lambda nx, ny, d, x, y: 0.62 - 0.4 * nx)
        f.paint(cap(7, 18 + bob, 6, 27 + bob, 2.4, 2.0), "coat", sh)
        f.paint(cap(28, 18 + bob, 30, 23 + bob - lift, 2.4, 2.0), "coat", sh)
        f.paint(ell(18, 10 + bob, 6, 6.5), "mask", sh)
        f.paint(cap(14, 11 + bob, 7, 16 + bob, 2.0, 0.6), "beak", lambda nx, ny, d, x, y: 0.55 - 0.4 * ny)   # pico hacia el jugador
        img = f.resolve({"coat": coat, "mask": mask, "beak": [P["wood_dd"], P["wood_d"], P["wood"]], "boot": [P["outline"], P["iron_dd"], P["iron_d"]]}, strip=0.15)
        g = P["green_l"] if t % 4 else P["slime_hl"]                              # gafas
        for ex in (14, 19):
            rect(img, ex, 8 + bob, 3, 3, P["green"]); px(img, ex, 8 + bob, g); px(img, ex + 2, 10 + bob, P["green_d"])
        for (x, y) in ((15, 22), (16, 22), (17, 22), (18, 22), (19, 22), (20, 22), (17, 23), (18, 23), (17, 24), (18, 24), (16, 25), (19, 25), (17, 26), (18, 26)):
            px(img, x, y + bob, P["pure_red"])
        for y in range(19, 38, 5):
            px(img, 17, y + bob, P["pure_d"])
        # frascos: verde en la izquierda, violeta arriba a la derecha; burbujas que suben
        for (fx, fy, c) in ((3, 27 + bob, "green"), (30, 18 + bob - lift, "purple")):
            rect(img, fx, fy, 5, 6, P[c]); hline(img, fx, fy, 5, P[c + "_l"]); vline(img, fx + 4, fy, 6, P[c + "_d"])
            rect(img, fx + 1, fy - 2, 3, 2, P["cream"])
            for k in range(2):
                a = (t + k * 4) % FRAMES
                if a < 5:
                    px(img, fx + 1 + k * 2, fy - 3 - a, P[c + "_l"] if a < 3 else P[c])
        img = sel_outline(img, P["outline"], P["pure_d"])
        ground_shadow(img, 18, H_ - 1, 9)
        out.append(img)
    return out


def selene_frames():
    """Capitana Selene: pelo plateado largo, cicatriz, peto con el sello, capa azul al viento y el estoque en guardia."""
    W_, H_ = 50, 58
    cape = [P["astral_d"], P["roof_b_d"], P["roof_b"], P["roof_b_l"]]
    iron = [P["iron_dd"], P["iron_d"], P["iron"], P["iron_l"]]
    skin = [P["skin_d"], P["skin"], hexc("ffd8b8")]
    hair = [P["iron_d"], P["iron_l"], P["white"]]
    out = []
    for t in range(FRAMES):
        bob = 1 if wave(t) > 0.3 else 0
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d

        def cape_shape(x, y):                              # capa que se abre y flamea hacia la derecha
            if not 16 + bob <= y <= 52:
                return False, 0, 0, 1
            u = (y - 16 - bob) / 36
            billow = 3 * u * (0.5 + 0.5 * math.sin(y * 0.35 - t * math.tau / FRAMES))
            lo, hi = 22 - 9 - u * 7, 22 + 9 + u * 9 + billow
            return lo <= x <= hi, (x - 22) / 12, 0, 0.3
        f.paint(cape_shape, "cape", lambda nx, ny, d, x, y: 0.5 - 0.35 * nx + (0.15 if int(y + x * 0.3) % 6 == 0 else 0))
        f.paint(_rect(16, 40, 20, 54), "iron", box_shade); f.paint(_rect(23, 40, 27, 54), "iron", box_shade)
        f.paint(_rect(15, 17 + bob, 29, 40 + bob), "iron", lambda nx, ny, d, x, y: 0.6 - 0.35 * nx - 0.2 * ny)
        f.paint(cap(30, 20 + bob, 34, 28 + bob, 2.3, 2.0), "iron", sh)          # brazo del estoque
        f.paint(ell(22, 11 + bob, 6, 7), "skin", sh)
        for (hx, sw) in ((15.5, -1), (28.5, 1)):                                   # pelo largo plateado
            f.paint(cap(hx, 6 + bob, hx + sw * 0.5 + 0.8 * wave(t, 1, hx), 24 + bob, 1.6, 1.0), "hair", sh)
        f.paint(ell(22, 5.5 + bob, 7, 3.2), "hair", sh)
        img = f.resolve({"cape": cape, "iron": iron, "skin": skin, "hair": hair}, strip=0.15)
        rect(img, 19, 10 + bob, 2, 2, P["outline"]); rect(img, 24, 10 + bob, 2, 2, P["outline"])
        px(img, 19, 9 + bob, P["iron_d"]); px(img, 25, 9 + bob, P["iron_d"])        # cejas
        px(img, 25, 13 + bob, P["red_d"]); px(img, 26, 14 + bob, P["red_d"])        # cicatriz
        hline(img, 21, 15 + bob, 3, P["skin_d"])
        for (x, y) in ((19, 24), (20, 24), (21, 24), (22, 24), (23, 24), (24, 24), (21, 25), (22, 25), (21, 26), (22, 26), (20, 27), (23, 27)):
            px(img, x, y + bob, P["pure_red"])
        hline(img, 15, 34 + bob, 15, P["wood_dd"]); px(img, 22, 34 + bob, P["gold"])
        # estoque en guardia: la punta dibuja un circulito
        ang = -0.35 + 0.12 * wave(t)
        hx, hy = 35, 28 + bob
        rect(img, 34, 27 + bob, 3, 3, P["gold"]); px(img, 34, 27 + bob, P["gold_l"])
        for k in range(1, 15):
            x, y = round(hx + math.cos(ang) * k), round(hy + math.sin(ang) * k)
            px(img, x, y, P["iron_l"] if k < 14 else P["white"])
        if t in (2, 3):
            ex, ey = round(hx + math.cos(ang) * 14), round(hy + math.sin(ang) * 14)
            px(img, ex, ey - 1, P["white"]); px(img, ex + 1, ey, P["white"])
        img = sel_outline(img, P["outline"], P["astral_d"])
        ground_shadow(img, 22, H_ - 1, 14)
        out.append(img)
    return out


# ---------------------------------------------------------------- Ciudadela Altalinaje
CHALICE_SEAL = ((0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (5, 0), (1, 1), (2, 1), (3, 1), (4, 1), (2, 2), (3, 2), (2, 3), (3, 3), (1, 4), (2, 4), (3, 4), (4, 4))


def caballero_frames():
    """Caballero de la Casa Pura: armadura blanca y plata, cimera roja, escudo con el cáliz y espada."""
    W_, H_ = 40, 54
    iron = [P["iron_d"], P["iron"], P["iron_l"], P["white"]]
    shield = [P["rcarpet_d"], P["rcarpet"], P["rcarpet_l"]]
    out = []
    for t in range(FRAMES):
        bob = 1 if wave(t) > 0.3 else 0
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d
        f.paint(cap(35, 8 - bob, 35, 37 - bob, 1.0, 1.0), "blade", lambda nx, ny, d, x, y: 0.7 - 0.5 * nx)
        f.paint(_rect(14, 38, 19, 52), "iron", box_shade); f.paint(_rect(22, 38, 27, 52), "iron", box_shade)
        f.paint(_rect(10, 17 - bob, 30, 39 - bob), "iron", lambda nx, ny, d, x, y: 0.62 - 0.35 * nx - 0.2 * ny)
        f.paint(ell(20, 18 - bob, 11, 3.6), "iron", sh)
        f.paint(cap(31, 19 - bob, 33, 34 - bob, 2.6, 2.2), "iron", sh)
        f.paint(ell(20, 10 - bob, 7, 7.5), "iron", sh)
        def kite(x, y):                                    # escudo en punta, del lado del jugador
            top, bot = 18 - bob, 38 - bob
            if not top <= y <= bot:
                return False, 0, 0, 1
            u = (y - top) / (bot - top)
            half = 7 if u < 0.55 else 7 * (1 - (u - 0.55) / 0.45)
            return abs(x - 9) <= half, (x - 9) / 7, u * 2 - 1, ((x - 9) / 7) ** 2
        f.paint(kite, "shield", lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.25 * ny)
        img = f.resolve({"iron": iron, "shield": shield, "blade": [P["iron_d"], P["iron"], P["iron_l"], P["white"]]}, strip=0.15)
        src = img.copy()
        for y in range(18 - bob, 39 - bob):                                       # borde dorado del escudo
            for x in range(1, 17):
                if src.getpixel((x, y)) in shield and (src.getpixel((x - 1, y)) not in shield or src.getpixel((x + 1, y)) not in shield
                                                     or src.getpixel((x, y - 1)) not in shield):
                    img.putpixel((x, y), P["gold_d"])
        for (dx, dy) in CHALICE_SEAL:                                              # cáliz dorado en el escudo
            px(img, 6 + dx, 23 + dy - bob, P["gold"] if dx < 3 else P["gold_d"])
        hline(img, 14, 10 - bob, 12, P["outline"])                               # visera
        px(img, 17, 10 - bob, P["red_l"] if t in (4, 5) else P["outline"])
        sw = round(wave(t, 1, 0.6))                                                # cimera roja
        for k in range(7):
            x = 19 + k // 2 + (sw if k > 3 else 0)
            px(img, x, 2 + k // 3 - bob, P["red"]); px(img, x + 1, 2 + k // 3 - bob, P["red_d"])
        for (dx, dy) in CHALICE_SEAL:                                              # sello en el peto
            px(img, 18 + dx, 23 + dy - bob, P["pure_red"])
        hline(img, 31, 34 - bob, 8, P["gold"]); hline(img, 31, 35 - bob, 8, P["gold_d"])   # guarda
        if t in (1, 2):
            px(img, 35, 9 - bob + t * 6, P["white"])                               # destello que baja por la hoja
        if t == 6:
            px(img, 4, 21 - bob, P["white"])                                       # brillo del escudo
        img = sel_outline(img, P["outline"], P["iron_d"])
        ground_shadow(img, 20, H_ - 1, 11)
        out.append(img)
    return out


def mago_frames():
    """Mago de la Casa Pura: mitra roja, túnica blanca con guarda dorada; un escudo de runas gira junto a su mano."""
    W_, H_ = 38, 52
    robe = [P["pure_d"], P["pure"], P["white"]]
    skin = [P["skin_d"], P["skin"], hexc("ffd8b8")]
    hat = [P["rcarpet_d"], P["pure_red"], P["rcarpet"], P["rcarpet_l"]]
    out = []
    for t in range(FRAMES):
        bob = 1 if wave(t) > 0.3 else 0
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d

        def robe_shape(x, y):
            if not 16 + bob <= y <= 50:
                return False, 0, 0, 1
            half = 7 + (y - 16 - bob) / 3.6 + (0.7 * math.sin(x * 0.8 + t * math.tau / FRAMES) if y > 47 else 0)
            return abs(x - 18) <= half, (x - 18) / half, 0, 0.3
        f.paint(robe_shape, "robe", lambda nx, ny, d, x, y: 0.62 - 0.45 * nx)
        f.paint(cap(24, 19 + bob, 28, 25 + bob, 2.3, 1.9), "robe", sh)
        f.paint(ell(29, 25.5 + bob, 1.8, 1.8), "skin", sh)
        f.paint(ell(18, 10 + bob, 6, 7), "skin", sh)
        f.paint(_tri(11.5, 5.5 + bob, 24.5, 5.5 + bob, 18, -3 + bob), "hat", lambda nx, ny, d, x, y: 0.55 - 0.5 * nx)
        f.paint(_rect(12, 3.5 + bob, 24, 5.5 + bob), "hat", lambda nx, ny, d, x, y: 0.4 - 0.3 * nx)
        img = f.resolve({"robe": robe, "skin": skin, "hat": hat}, strip=0.15)
        for y in range(17 + bob, 51):                                             # guarda dorada al medio
            img.putpixel((18, y), P["gold"] if y % 3 else P["gold_d"])
        hline(img, 12, 5 + bob, 13, P["gold"])
        hline(img, 12, 26 + bob, 13, P["pure_red"]); hline(img, 12, 27 + bob, 13, P["rcarpet_d"])  # faja
        for y in range(30, 50, 6):
            for x in range(6, 31):
                if img.getpixel((x, y)) == robe[1] and (x + y) % 4 == 0:
                    img.putpixel((x, y), robe[0])
        hline(img, 15, 10 + bob, 2, P["outline"]); hline(img, 20, 10 + bob, 2, P["outline"])     # ojos entrecerrados
        hline(img, 17, 14 + bob, 3, P["skin_d"])
        # escudo de runas: hexágono que gira 1/6 de vuelta por loop (vuelve igual) y runas que titilan
        cx, cy = 32, 23 + bob
        rot = math.tau / 6 * t / FRAMES
        pts = [(cx + 5.5 * math.cos(rot + k * math.tau / 6), cy + 5.5 * math.sin(rot + k * math.tau / 6)) for k in range(6)]
        for k in range(6):
            (ax, ay), (bx, by) = pts[k], pts[(k + 1) % 6]
            for j in range(8):
                u = j / 8
                x, y = round(ax + (bx - ax) * u), round(ay + (by - ay) * u)
                if 0 <= x < W_:
                    img.putpixel((x, y), P["gold_l"] if (j + t) % 4 else P["gold"])
        px(img, cx, cy, P["astral_l"]); px(img, cx - 1, cy, P["astral"]); px(img, cx + 1, cy, P["astral"])
        for k in range(3):
            a = (t + k * 3) % FRAMES
            if a < 4:
                px(img, 27 + k * 3, 30 + bob - a, P["astral_l"])
        img = sel_outline(img, P["outline"], P["pure_d"])
        ground_shadow(img, 18, H_ - 1, 12)
        out.append(img)
    return out


def quimera_frames():
    """Quimera del Cáliz: cuerpo carmesí con la grieta del Cáliz que brilla; cabeza de león, de cabra y cola de serpiente."""
    W_, H_ = 62, 50
    body = [P["rift"], P["rcarpet_d"], P["rcarpet"], P["rcarpet_l"]]
    far = [P["outline"], P["rift"], P["rcarpet_d"]]
    lion = [P["gold_d"], P["roof_o"], P["gold"], P["gold_l"]]
    mane = [P["brown_d"], P["roof_o_d"], P["roof_o"]]
    goat = [P["stone_d"], P["stone"], P["stone_l"], P["white"]]
    snake = [P["green_d"], P["green"], P["green_l"]]
    out = []
    for t in range(FRAMES):
        br = 0.5 * wave(t)
        lb = round(wave(t, 1, 0.0))                     # cada cabeza se mueve a su ritmo
        gb = round(wave(t, 1, 2.1))
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.5 * ny - 0.25 * d
        for (x0, x1) in ((24, 23), (46, 47)):                                          # patas del fondo
            f.paint(cap(x0, 36, x1, 48, 2.3, 2.0), "far", lambda *a: 0.6)
        sx = [(52 + i * 1.0, 28 - 6 * math.sin(i * 0.6 + t * math.tau / FRAMES) - i * 1.2) for i in range(9)]
        for k in range(len(sx) - 1):                                                    # cola de serpiente
            f.paint(cap(sx[k][0], sx[k][1], sx[k + 1][0], sx[k + 1][1], 2.2 - k * 0.15, 2.0 - k * 0.15), "snake", sh)
        tx, ty = sx[-1]
        f.paint(ell(tx + 1, ty - 1.5, 3, 2.3), "snake", sh)
        f.paint(ell(34, 30 - br * 0.5, 20, 10.5 + br * 0.4), "body", sh)               # cuerpo
        f.paint(cap(18, 36, 17, 48, 2.8, 2.3), "body", lambda nx, ny, d, x, y: 0.55 - 0.4 * nx)
        f.paint(cap(40, 36, 41, 48, 2.8, 2.3), "body", lambda nx, ny, d, x, y: 0.5 - 0.4 * nx)
        f.paint(ell(25, 15 + gb, 5, 4.4), "goat", sh)                                   # cabeza de cabra (arriba)
        f.paint(cap(21, 16 + gb, 17, 18 + gb, 2.4, 1.6), "goat", sh)
        f.paint(ell(14, 25 + lb, 9, 8), "mane", lambda nx, ny, d, x, y: 0.5 - 0.3 * nx - 0.3 * ny)   # melena
        f.paint(ell(11, 25 + lb, 6, 5.4), "lion", sh)                                   # cabeza de león
        f.paint(cap(8, 27 + lb, 4, 28 + lb, 2.8, 2.2), "lion", sh)
        img = f.resolve({"body": body, "far": far, "lion": lion, "mane": mane, "goat": goat, "snake": snake}, strip=0.15)
        # cuernos de la cabra
        for k in range(6):
            px(img, 25 + k // 2, 10 + gb - k, P["stone_l"] if k % 2 else P["stone"])
        px(img, 22, 13 + gb, P["rift_glow"])                                            # ojos que brillan
        px(img, 8, 24 + lb, P["rift_glow"]); px(img, 9, 24 + lb, P["outline"])
        px(img, round(tx), round(ty - 2), P["rift_glow"])
        for x in range(3, 8):                                                           # boca del león
            px(img, x, 29 + lb, P["outline"])
        px(img, 4, 30 + lb, P["white"]); px(img, 6, 30 + lb, P["white"])
        # grieta del Cáliz en el lomo, que late
        k = (wave(t, 2) + 1) / 2
        for j in range(14):
            x = 24 + j * 2
            y = round(21 - br * 0.5 + (j % 3) - (1 if j % 5 == 0 else 0))
            px(img, x, y, P["rift_glow"] if k > 0.4 or j % 2 else P["red_d"])
            if k > 0.7:
                px(img, x + 1, y, P["red_l"])
        img = sel_outline(img, P["outline"], P["rift"])
        ground_shadow(img, 32, H_ - 1, 22)
        out.append(img)
    return out


def varek_frames():
    """Duque Varek: corona, barba negra, ojos rojos; armadura blanca y dorada con el corazón del Cáliz latiendo
    en el pecho, capa carmesí al viento y espada negra con runas rojas."""
    W_, H_ = 58, 66
    cape = [P["rift"], P["rcarpet_d"], P["rcarpet"], P["rcarpet_l"]]
    armor = [P["pure_d"], P["pure"], P["white"]]
    gold = [P["gold_d"], P["gold"], P["gold_l"]]
    skin = [P["skin_d"], P["skin"], hexc("ffd8b8")]
    out = []
    for t in range(FRAMES):
        bob = 1 if wave(t) > 0.3 else 0
        f = Field(W_, H_)
        sh = lambda nx, ny, d, x, y: 0.55 - 0.4 * nx - 0.45 * ny - 0.2 * d

        def cape_shape(x, y):
            if not 18 + bob <= y <= 64:
                return False, 0, 0, 1
            u = (y - 18 - bob) / 46
            wave_ = 2.5 * u * math.sin(y * 0.3 - t * math.tau / FRAMES)
            lo, hi = 28 - 14 - u * 10 + wave_ * 0.5, 28 + 14 + u * 12 + wave_
            return lo <= x <= hi, (x - 28) / 18, 0, 0.3
        f.paint(cape_shape, "cape", lambda nx, ny, d, x, y: 0.5 - 0.3 * nx + (0.18 if int(x * 0.5 + y * 0.15) % 4 == 0 else 0))
        f.paint(_rect(19, 46, 25, 63), "legs", box_shade); f.paint(_rect(30, 46, 36, 63), "legs", box_shade)
        f.paint(_rect(17, 20 + bob, 38, 46 + bob), "armor", lambda nx, ny, d, x, y: 0.62 - 0.35 * nx - 0.2 * ny)
        f.paint(cap(42, 23 + bob, 45, 36 + bob, 3.0, 2.5), "armor", sh)                 # brazo de la espada
        f.paint(ell(15, 22 + bob, 6, 4.2), "gold", sh); f.paint(ell(41, 22 + bob, 6, 4.2), "gold", sh)
        f.paint(ell(28, 11 + bob, 7, 8), "skin", sh)
        img = f.resolve({"cape": cape, "legs": [P["outline"], P["iron_dd"], P["iron_d"]], "armor": armor, "gold": gold, "skin": skin}, strip=0.15)
        for x in (17, 38):                                                               # bordes dorados de la armadura
            for y in range(20 + bob, 47 + bob):
                img.putpixel((x, y), P["gold"] if x == 17 else P["gold_d"])
        hline(img, 17, 46 + bob, 22, P["gold"])
        # corazón del Cáliz: late (crece el halo) con grietas rojas que salen de él
        k = (wave(t, 2) + 1) / 2
        heart = [P["rift"], P["red_d"], P["rift_glow"], P["red_l"], P["gold_l"], P["white"]]
        for y in range(23, 40):
            for x in range(20, 37):
                d = math.hypot(x + 0.5 - 28, y + 0.5 - 31.5)
                rr = 4.5 + 2 * k
                if d < rr:
                    v = 1 - d / rr
                    img.putpixel((x, y + bob), heart[min(5, int(v * 6 + k))])
        for i in range(5):
            px(img, 22 + i, 27 - i + bob, P["rift_glow"]); px(img, 34 - i, 36 + i + bob, P["rift_glow"])
        # cara: ojos rojos, barba negra, corona
        glow = P["rift_glow"] if t % 4 else P["red_l"]
        rect(img, 24, 10 + bob, 3, 2, glow); rect(img, 30, 10 + bob, 3, 2, glow)
        hline(img, 23, 8 + bob, 4, P["black"]); hline(img, 30, 8 + bob, 4, P["black"])
        for y in range(14, 21):
            hline(img, 22 + (y - 14) // 2, y + bob, 13 - (y - 14), P["black"] if y < 19 else P["roof_g_d"])
        hline(img, 26, 15 + bob, 5, P["rift"])
        rect(img, 21, 2 + bob, 15, 4, P["gold"]); hline(img, 21, 2 + bob, 15, P["gold_l"]); hline(img, 21, 5 + bob, 15, P["gold_d"])
        for x in (21, 26, 31, 35):
            rect(img, x, 0 + bob, 2, 3, P["gold_l"])
        px(img, 28, 3 + bob, P["red"])
        # espada negra con runas que se encienden una tras otra
        sx = 47
        for y in range(10, 46):
            img.putpixel((sx, y + bob), P["black"])
            on = (y - 10) // 6 == t % 6 and y % 6 == 0
            img.putpixel((sx + 1, y + bob), P["rift_glow"] if on or y % 6 == 0 and t % 2 == 0 else P["roof_g_d"])
        for i in range(3):
            hline(img, sx - 1 + i // 2, 9 - i + bob, 3 - i, P["roof_g_d"])
        hline(img, 43, 40 + bob, 9, P["gold"]); hline(img, 43, 41 + bob, 9, P["gold_d"])
        # chispas oscuras que suben a su alrededor
        for j in range(5):
            a = (t + j * 3) % FRAMES
            x = (8, 50, 12, 46, 30)[j]
            if a < 6:
                px(img, x, 52 - a * 4, P["rift_glow"] if a < 3 else P["red_d"])
        img = sel_outline(img, P["outline"], P["rift"])
        ground_shadow(img, 28, H_ - 1, 18)
        out.append(img)
    return out


# ---------------------------------------------------------------- armado
ENEMIES = {
    "slime": lambda: slime_frames(),
    "hongo_saltarin": hongo_frames,
    "lobo_sarnoso": lobo_frames,
    "rey_gelatino": lambda: slime_frames(rx=24, ry=17, w=56, h=48, crown=True),
    "rana_venenosa": rana_frames,
    "mosquito_colosal": mosquito_frames,
    "espantapajaros": espantapajaros_frames,
    "bruja_cenagosa": bruja_frames,
    "murcielago_minero": murcielago_frames,
    "golem_hierro": golem_frames,
    "guardia_casa_pura": guardia_frames,
    "capataz_brunn": brunn_frames,
    "libro_volador": libro_frames,
    "armadura_vacia": armadura_frames,
    "espectro_erudito": espectro_frames,
    "la_archivista": archivista_frames,
    "ladron_niebla": ladron_frames,
    "perro_guerra": perro_frames,
    "alquimista_pura": alquimista_frames,
    "capitana_selene": selene_frames,
    "caballero_puro": caballero_frames,
    "mago_puro": mago_frames,
    "quimera_caliz": quimera_frames,
    "duque_varek": varek_frames,
}


def build(only=None):
    for name, fn in ENEMIES.items():
        if only and name not in only:
            continue
        fr = fn()
        save(sheet([fr[0], fr[FRAMES // 2]], 2), f"battle/enemy_{name}.png")
        save(sheet(fr, len(fr)), f"battle/enemy_{name}_anim.png")
    # el Rey Gelatino también aparece en el mapa (más chico)
    if not only or "rey_gelatino" in only:
        fr = slime_frames(rx=12, ry=9, w=30, h=26, crown=True)
        save(sheet([fr[0], fr[FRAMES // 2]], 2), "objects/rey_gelatino_map.png")
    # la Bruja también aparece en el mapa, igual que en combate
    if not only or "bruja_cenagosa" in only:
        fr = bruja_frames()
        save(sheet([fr[0], fr[FRAMES // 2]], 2), "objects/bruja_map.png")
    if not only or "capataz_brunn" in only:
        fr = brunn_frames()
        save(sheet([fr[0], fr[FRAMES // 2]], 2), "objects/brunn_map.png")
    if not only or "la_archivista" in only:
        fr = archivista_frames()
        save(sheet([fr[0], fr[FRAMES // 2]], 2), "objects/archivista_map.png")
    if not only or "capitana_selene" in only:
        fr = selene_frames()
        save(sheet([fr[0], fr[FRAMES // 2]], 2), "objects/selene_map.png")
    if not only or "duque_varek" in only:
        fr = varek_frames()
        save(sheet([fr[0], fr[FRAMES // 2]], 2), "objects/varek_map.png")


if __name__ == "__main__":
    import sys
    build(sys.argv[1:] or None)
    print("enemigos ok")
