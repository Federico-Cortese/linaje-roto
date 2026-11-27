"""Efectos de combate (tiras de cuadros) y los del Héroe.

La cantidad y el tamaño de los cuadros de cada tira no cambian: tools/godot_gen/gen_assets.gd
los corta así para fx_frames.tres (slash 4, hit 3, orb 2, burst 4, poison/curse 3,
buff/debuff/heal/mana 3, stun 2, shield 1) y hero_aura_frames.tres (2).
Brillos y humo en franjas de opacidad (no degradés lisos), con colores de la paleta."""
import math
from lib import *

FX = {
    "gold": [P["gold_d"], P["gold"], P["gold_l"], P["white"]],
    "red": [P["red_d"], P["red"], P["red_l"], hexc("ffd8c8")],
    "purple": [P["purple_d"], P["purple"], P["purple_l"], hexc("eadcff")],
    "green": [P["green_d"], P["green"], P["green_l"], hexc("e0ffd0")],
    "blue": [P["blue_d"], P["blue"], P["blue_l"], hexc("dceaff")],
    "steel": [P["iron_d"], P["iron"], P["iron_l"], P["white"]],
}


def _a(c, alpha):
    return (c[0], c[1], c[2], alpha)


def _put(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)


def _disc(img, cx, cy, r, ramp, alpha=255, light=True):
    """Esfera chica: más clara arriba a la izquierda, con brillo de 1 px."""
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            d = math.hypot(dx, dy) / r
            if d <= 1:
                v = 0.6 - 0.35 * (dx + dy) / r - 0.25 * d if light else 0.5
                _put(img, x, y, _a(ramp[band(v, len(ramp) - 1, x, y, 0.2)], alpha))
    if light and r >= 1.5:
        _put(img, int(cx - r * 0.4), int(cy - r * 0.4), _a(ramp[-1], alpha))


# ---------------------------------------------------------------- golpes
def slash():
    """Corte: una medialuna que se abre, queda un instante y se deshace en el borde."""
    ramp = FX["steel"]
    frames = []
    for f in range(4):
        img = canvas(32, 32)
        a0, a1 = -2.4, [-1.4, 0.2, 0.9, 1.0][f]
        thick = [1.5, 3.2, 2.6, 1.6][f]
        for y in range(32):
            for x in range(32):
                dx, dy = x + 0.5 - 14, y + 0.5 - 18
                r = math.hypot(dx, dy)
                ang = math.atan2(dy, dx)
                if not a0 <= ang <= a1:
                    continue
                u = (ang - a0) / (a1 - a0)                # 0 en la cola, 1 en la punta
                w = thick * math.sin(math.pi * min(1.0, u * 1.1))
                if abs(r - 12) <= w:
                    core = abs(r - 12.5) < w * 0.35
                    c = ramp[3] if core else ramp[2] if r < 12 else ramp[1]
                    if f == 3 and (x + y) % 2:            # se deshace
                        continue
                    img.putpixel((x, y), _a(c, 255 if f < 3 else 170))
        if f in (1, 2):                                   # rayitas de velocidad
            for k in range(3):
                y = 8 + k * 6
                for x in range(26 - k * 2, 31 - k):
                    _put(img, x, y, _a(ramp[2], 140))
        frames.append(img)
    return sheet(frames, 4)


def hit_spark(color="gold"):
    """Impacto: núcleo blanco, rayos que se alargan, chispas que salen volando y se apagan."""
    ramp = FX[color]
    frames = []
    for f in range(3):
        img = canvas(24, 24)
        c = 12
        ray = [4, 9, 11][f]
        for k in range(8):
            ang = k * math.tau / 8 + (0.2 if f == 2 else 0)
            long_ = ray if k % 2 == 0 else ray * 0.6
            start = [0, 3, 7][f]
            for i in range(int(start), int(long_)):
                x, y = round(c + math.cos(ang) * i), round(c + math.sin(ang) * i)
                col = ramp[3] if i < 3 else ramp[2] if i < long_ * 0.7 else ramp[1]
                _put(img, x, y, _a(col, 255 if f < 2 else 160))
        if f == 0:
            for (dx, dy) in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                _put(img, c + dx, c + dy, ramp[3])
        if f == 1:
            for k in range(12):                           # anillo de choque
                ang = k * math.tau / 12
                _put(img, round(c + math.cos(ang) * 6), round(c + math.sin(ang) * 6), _a(ramp[2], 200))
        frames.append(img)
    return sheet(frames, 3)


def orb(color):
    """Orbe de magia (vuela hacia el enemigo): esfera con brillo y una estela de chispas que titila."""
    ramp = FX[color]
    frames = []
    for f in range(2):
        img = canvas(16, 16)
        for k in range(3):                                # estela hacia atrás (izquierda)
            x = 3 - k + (f if k % 2 else 0)
            _put(img, x, 8 + (k % 2) - f, _a(ramp[1], 200 - k * 50))
        for y in range(16):
            for x in range(16):
                d = math.hypot(x + 0.5 - 9, y + 0.5 - 8)
                if 5.2 + 0.4 * f < d <= 6.2 + 0.4 * f and (x + y + f) % 2 == 0:
                    img.putpixel((x, y), _a(ramp[2], 110))
        _disc(img, 9, 8, 4.4 + 0.3 * f, ramp)
        _put(img, 8, 6, ramp[3]); _put(img, 7, 6, ramp[3])
        frames.append(img)
    return sheet(frames, 2)


def burst(color):
    """Estallido: chispazo, bola que crece con anillo, anillo grande y humo que se deshace."""
    ramp = FX[color]
    smoke = [P["roof_g_d"], P["roof_g"], P["roof_g_l"]]
    frames = []
    for f in range(4):
        img = canvas(32, 32)
        c = 16
        if f < 3:
            core_r = [3, 7, 9][f]
            for y in range(32):
                for x in range(32):
                    d = math.hypot(x + 0.5 - c, y + 0.5 - c)
                    if d <= core_r:
                        v = 1 - d / core_r + (0.2 if f == 0 else 0) - (0.35 if f == 2 else 0)
                        col = ramp[min(3, max(0, int(v * 4)))]
                        if f == 2 and d > core_r * 0.6 and (x + y) % 2:
                            continue
                        img.putpixel((x, y), _a(col, 255 if f < 2 else 200))
        ring = [0, 10, 13, 15][f]
        if ring:
            for k in range(40):
                ang = k * math.tau / 40
                x, y = round(c + math.cos(ang) * ring), round(c + math.sin(ang) * ring)
                if f < 3 or k % 2:
                    _put(img, x, y, _a(ramp[2] if f < 3 else smoke[1], 220 if f < 3 else 120))
        if f >= 2:                                        # humo que sube y se abre
            rng = noise_rng(7)
            for k in range(14):
                ang = rng.uniform(0, math.tau)
                r = rng.uniform(6, 12) + f * 1.5
                x, y = round(c + math.cos(ang) * r), round(c + math.sin(ang) * r - f)
                rr = 2 if f == 2 else 1.5
                for yy in range(y - 2, y + 3):
                    for xx in range(x - 2, x + 3):
                        if math.hypot(xx - x, yy - y) <= rr and (f == 2 or (xx + yy) % 2 == 0):
                            _put(img, xx, yy, _a(smoke[1 if yy < y else 0], 170 if f == 2 else 110))
        frames.append(img)
    return sheet(frames, 4)


# ---------------------------------------------------------------- estados
def bubbles(color):
    """Veneno (verde) o maldición (violeta): burbujas con brillo que suben y revientan."""
    ramp = FX[color]
    frames = []
    spots = [(7, 18, 2.5), (14, 14, 3.2), (18, 20, 2.0), (10, 9, 1.8)]
    for f in range(3):
        img = canvas(24, 24)
        for k, (x, y, r) in enumerate(spots):
            yy = y - f * 3 - (k % 2)
            if f == 2 and k == 1:                         # una revienta: anillito de gotas
                for a in range(6):
                    ang = a * math.tau / 6
                    _put(img, round(x + math.cos(ang) * 4), round(yy + math.sin(ang) * 3), _a(ramp[2], 200))
                continue
            for py in range(int(yy - r) - 1, int(yy + r) + 2):
                for px_ in range(int(x - r) - 1, int(x + r) + 2):
                    d = math.hypot(px_ + 0.5 - x, py + 0.5 - yy)
                    if d <= r:
                        c = ramp[0] if d > r - 0.9 else ramp[1]
                        _put(img, px_, py, _a(c, 230))
            _put(img, int(x - r * 0.4), int(yy - r * 0.45), ramp[3])
        if color == "purple":                             # maldición: runitas que flotan
            for (x, y) in ((4, 6 - f), (19, 5 - f)):
                for (dx, dy) in ((0, 0), (1, 1), (2, 0), (1, -1)):
                    _put(img, x + dx, y + dy, _a(ramp[2], 200))
        frames.append(img)
    return sheet(frames, 3)


def rising(color, shape="arrow", down=False):
    """Mejoras y bajas (flechas que suben o bajan), curación (cruces) y maná (gotas), con chispitas."""
    ramp = FX[color]
    frames = []
    cols = [(5, 0), (12, 6), (19, 3)]
    for f in range(3):
        img = canvas(24, 32)
        for k, (x, off) in enumerate(cols):
            y = (28 - off - f * 6) if not down else (4 + off + f * 6)
            if shape == "arrow":
                art = ["..x..", ".xxx.", "xxxxx", ".xxx.", ".xxx.", ".xxx."]
                if down:
                    art = art[::-1]
                top = y - 5 if not down else y
                for j, row in enumerate(art):
                    for i, ch in enumerate(row):
                        if ch == "x":
                            c = ramp[2] if i < 2 else ramp[1] if i < 4 else ramp[0]
                            if (j == 0 and not down) or (j == 5 and down):
                                c = ramp[3]
                            _put(img, x - 2 + i, top + j, c)
            elif shape == "cross":
                for (dx, dy) in ((0, -2), (0, -1), (-2, 0), (-1, 0), (0, 0), (1, 0), (2, 0), (0, 1), (0, 2)):
                    _put(img, x + dx, y + dy, ramp[3] if (dx, dy) == (0, 0) else ramp[2] if dx + dy < 0 else ramp[1])
            else:                                         # gota
                for (dx, dy) in ((0, -3), (0, -2), (-1, -1), (0, -1), (1, -1), (-1, 0), (0, 0), (1, 0), (0, 1)):
                    _put(img, x + dx, y + dy, ramp[2] if dx < 0 or dy < -1 else ramp[1])
                _put(img, x - 1, y - 1, ramp[3])
            if (f + k) % 2 == 0:                          # chispita al costado
                _put(img, x + 3, y + (2 if not down else -2), _a(ramp[3], 220))
        frames.append(img)
    return sheet(frames, 3)


def stun_stars():
    """Aturdido: tres estrellitas que dan vueltas (medio giro por cuadro)."""
    ramp = FX["gold"]
    frames = []
    for f in range(2):
        img = canvas(28, 12)
        for k in range(3):
            ang = k * math.tau / 3 + f * math.pi / 3
            x, y = round(14 + math.cos(ang) * 10), round(6 + math.sin(ang) * 3.5)
            front = math.sin(ang) > -0.2
            c = ramp[2] if front else ramp[0]
            for (dx, dy) in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                _put(img, x + dx, y + dy, c)
            _put(img, x, y, ramp[3] if front else ramp[1])
        frames.append(img)
    return sheet(frames, 2)


def shield_bubble():
    """Escudo: burbuja con borde de dos tonos, panal tenue adentro y un reflejo arriba a la izquierda."""
    ramp = FX["blue"]
    img = canvas(40, 44)
    for y in range(44):
        for x in range(40):
            nx, ny = (x + 0.5 - 20) / 19, (y + 0.5 - 22) / 21
            d = nx * nx + ny * ny
            if d > 1:
                continue
            if d > 0.86:
                img.putpixel((x, y), _a(ramp[2] if nx + ny < 0 else ramp[1], 200))
            elif d > 0.74:
                img.putpixel((x, y), _a(ramp[2], 90))
            elif (x % 6 == 0 and y % 2 == 0) or (y % 7 == 0 and (x // 3) % 2 == 0):
                img.putpixel((x, y), _a(ramp[2], 60))
            else:
                img.putpixel((x, y), _a(ramp[1], 30))
    for i in range(7):
        _put(img, 8 + i, 9 + i // 2 - (1 if i > 4 else 0), _a(ramp[3], 220))
    _put(img, 8, 13, _a(ramp[3], 200)); _put(img, 8, 14, _a(ramp[3], 160))
    return img


# ---------------------------------------------------------------- el Héroe
def hero_aura():
    """Aura dorada detrás del Héroe: 2 cuadros de 40x40 que laten, en franjas de opacidad, con rayos y motas."""
    ramp = FX["gold"]
    frames = []
    for f in range(2):
        img = canvas(40, 40)
        grow = 1.0 if f == 0 else 1.06
        for y in range(40):
            for x in range(40):
                nx, ny = (x + 0.5 - 20) / (15 * grow), (y + 0.5 - 21) / (18 * grow)
                d = math.hypot(nx, ny)
                if d >= 1:
                    continue
                step = band(1 - d, 4, x, y, 0.4)       # 0 afuera .. 3 adentro
                alpha = (70, 120, 170, 210)[step]
                ang = math.atan2(ny, nx)
                ray = (0.5 + 0.5 * math.cos(8 * ang + f * 0.4)) ** 6
                c = ramp[2] if ray > 0.5 or step == 3 else ramp[1]
                img.putpixel((x, y), _a(c, alpha + (40 if ray > 0.5 else 0)))
        for k in range(8):
            ang = k * math.tau / 8 + f * 0.4
            _put(img, round(20 + 16 * grow * math.cos(ang)), round(21 + 18 * grow * math.sin(ang)), _a(ramp[3], 255))
        frames.append(img)
    return sheet(frames, 2)


def excalibur():
    """La espada de luz: 28x128, empuñadura abajo (el punto de giro). Hoja con bisel, canal y runas; halo en franjas."""
    img = canvas(28, 128)
    gold = [P["gold_d"], P["gold"], P["gold_l"], P["white"]]
    for y in range(4, 104):
        half = 7 if y > 16 else max(1, (y - 2) * 7 // 14)
        for x in range(14 - half, 14 + half):
            u = (x + 0.5 - 14) / half                     # -1 izquierda .. 1 derecha
            c = gold[3] if -0.15 < u < 0.15 else gold[2] if u < 0 else gold[1]
            if abs(u) > 0.82:
                c = gold[3] if u < 0 else gold[0]         # filos: el de la luz blanco
            img.putpixel((x, y), c)
    for y in range(20, 98):                               # canal central
        img.putpixel((15, y), P["gold"])
    for y in range(26, 96, 10):                           # runas que brillan
        for (dx, dy) in ((0, 0), (-1, 1), (1, 1), (0, 2)):
            img.putpixel((14 + dx, y + dy), P["astral_l"])
    rect(img, 2, 104, 24, 5, P["gold"]); hline(img, 2, 104, 24, P["gold_l"]); hline(img, 2, 108, 24, P["gold_d"])
    for x in (2, 25):
        vline(img, x, 103, 7, P["gold_d"])
    rect(img, 11, 109, 6, 13, P["wood_d"]); vline(img, 11, 109, 13, P["wood"])
    for y in range(110, 122, 3):
        hline(img, 11, y, 6, P["gold_d"])
    for y in range(121, 128):
        for x in range(10, 18):
            d = math.hypot(x + 0.5 - 14, y + 0.5 - 124.5)
            if d <= 3.6:
                img.putpixel((x, y), P["gold_l"] if x + y < 136 else P["gold"] if d < 2.6 else P["gold_d"])
    rect(img, 12, 105, 4, 3, P["blue_l"]); img.putpixel((12, 105), P["white"])   # gema
    halo = canvas(28, 128)
    src = img
    for y in range(128):
        for x in range(28):
            if src.getpixel((x, y))[3]:
                continue
            near = min((abs(dx) + abs(dy) for dx in range(-3, 4) for dy in range(-3, 4)
                        if 0 <= x + dx < 28 and 0 <= y + dy < 128 and src.getpixel((x + dx, y + dy))[3]), default=9)
            if near <= 3:
                halo.putpixel((x, y), _a(P["gold_l"], (150, 100, 55)[near - 1]))
    halo.alpha_composite(img)
    return halo


def build():
    save(slash(), "fx/slash.png")
    save(hit_spark("gold"), "fx/hit.png")
    save(hit_spark("red"), "fx/hit_enemy.png")
    save(orb("purple"), "fx/orb_magic.png")
    save(orb("red"), "fx/orb_fire.png")
    save(burst("purple"), "fx/burst_magic.png")
    save(burst("red"), "fx/burst_fire.png")
    save(bubbles("green"), "fx/poison.png")
    save(bubbles("purple"), "fx/curse.png")
    save(rising("gold", "arrow"), "fx/buff.png")
    save(rising("blue", "arrow", down=True), "fx/debuff.png")
    save(rising("green", "cross"), "fx/heal.png")
    save(rising("blue", "drop"), "fx/mana.png")
    save(stun_stars(), "fx/stun.png")
    save(shield_bubble(), "fx/shield.png")
    save(hero_aura(), "fx/hero_aura.png")
    save(excalibur(), "fx/excalibur.png")


if __name__ == "__main__":
    build()
    print("fx ok")
