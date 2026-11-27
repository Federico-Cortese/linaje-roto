"""Sprites de combate del jugador (de perfil mirando al enemigo) y retrato del HUD.

player_battle_<arma>.png: 6 cuadros de 32x28 en fila, en este orden (lo usan los
player_battle_*_frames.tres): quieto, quieto (respira), preparar, golpe, golpeado, magia.
Usa las mismas plantillas que el protagonista del mapa (chars.py). Los enemigos están en enemigos.py."""
import math
from lib import *
from chars import SIDE, DOWN, PLAYER_PAL, palette

FW, FH = 32, 28

# El Héroe: armadura blanca brillante con detalles dorados
HERO_PAL = palette(hair="brown", hair_d="brown_d", cloth="white", cloth_d="iron_l", pants="iron_l", pants_d="iron",
                   belt="gold", boots="gold", boots_d="gold_d", vest=("gold", "gold_d"))

WEAPONS = {
    #          hoja/vara, sombra, punta, largo, guarda
    "sword": (P["iron_l"], P["iron_d"], P["white"], 10, P["gold_d"]),
    "dagger": (P["iron_l"], P["iron_d"], P["white"], 5, P["gold_d"]),
    "staff": (P["wood_l"], P["wood_d"], None, 13, None),
    "heroe": (P["gold_l"], P["gold"], P["white"], 11, P["gold_d"]),
}


def _line(img, a, b, c):
    """Línea de 1 px (paso a paso) de a a b."""
    (x0, y0), (x1, y1) = a, b
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    pts = []
    for i in range(n + 1):
        p = (round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n))
        if p not in pts:
            pts.append(p)
    pts = [p for p in pts if 0 <= p[0] < FW and 0 <= p[1] < FH]
    for p in pts:
        img.putpixel(p, c)
    return pts


def _outline_new(img, pts, color=None):
    s = set(pts)
    for (x, y) in pts:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if q not in s and 0 <= q[0] < FW and 0 <= q[1] < FH and img.getpixel(q)[3] == 0:
                img.putpixel(q, color or P["outline"])


def _weapon(img, kind, hand, ang, glow=False):
    """Dibuja el arma desde la mano con el ángulo dado (0 = hacia el enemigo, negativo = arriba)."""
    light, dark, tip, length, guard = WEAPONS[kind]
    hx, hy = hand
    ca, sa = math.cos(ang), math.sin(ang)
    if kind == "staff":
        a = (round(hx - ca * 4), round(hy - sa * 4))
        b = (round(hx + ca * (length - 4)), round(hy + sa * (length - 4)))
        pts = _line(img, a, b, light)
        for (x, y) in pts[::3]:
            img.putpixel((x, y), dark)
        _outline_new(img, pts)
        ox, oy = b[0] + round(ca * 1.5), b[1] + round(sa * 1.5)             # orbe violeta
        orb = []
        for y in range(oy - 2, oy + 3):
            for x in range(ox - 2, ox + 3):
                d = math.hypot(x - ox, y - oy)
                if d <= 2.2 and 0 <= x < FW and 0 <= y < FH:
                    c = P["white"] if glow and d < 1 else P["purple_l"] if x - ox + y - oy < -0.5 else P["purple"] if d < 1.6 else P["purple_d"]
                    img.putpixel((x, y), c)
                    orb.append((x, y))
        _outline_new(img, orb)
        return
    b = (round(hx + ca * length), round(hy + sa * length))
    blade = _line(img, (round(hx + ca * 2), round(hy + sa * 2)), b, light)
    shade = [(x + round(-sa), y + round(ca)) for (x, y) in blade[1:-1]]      # canto en sombra de un lado
    for (x, y) in shade:
        if 0 <= x < FW and 0 <= y < FH and img.getpixel((x, y))[3] == 0:
            img.putpixel((x, y), dark)
    if tip:
        img.putpixel(b, tip) if 0 <= b[0] < FW and 0 <= b[1] < FH else None
    gx, gy = round(hx + ca * 1.5), round(hy + sa * 1.5)                     # guarda cruzada
    gpts = _line(img, (round(gx - sa * 2), round(gy + ca * 2)), (round(gx + sa * 2), round(gy - ca * 2)), guard)
    _outline_new(img, blade + shade + gpts)


def _arm(img, pal, shoulder, hand):
    """Brazo (manga y mano) del hombro a la mano, por encima del cuerpo."""
    pts = _line(img, shoulder, hand, pal["g"])
    if len(pts) > 1:
        for (x, y) in pts[:len(pts) // 2]:
            if 0 <= x < FW and 0 <= y + 1 < FH:
                img.putpixel((x, y + 1), pal["G"])
    if 0 <= hand[0] < FW and 0 <= hand[1] < FH:
        img.putpixel(hand, pal["s"])
    _outline_new(img, pts)


def _tint_hurt(img):
    """Golpeado: todo pasa a la rampa roja según su luz (se ve el destello sin perder la forma)."""
    ramp = [P["rift"], P["red_d"], P["red"], P["red_l"], hexc("ffc0b0")]
    for y in range(FH):
        for x in range(FW):
            c = img.getpixel((x, y))
            if c[3]:
                lum = (c[0] * 0.3 + c[1] * 0.55 + c[2] * 0.15) / 255
                img.putpixel((x, y), ramp[min(4, int(lum * 5))][:3] + (c[3],))
    return img


def player_battle(weapon="sword"):
    pal = HERO_PAL if weapon == "heroe" else PLAYER_PAL
    body = from_ascii(SIDE, pal, 16)

    def frame(dx=0, dy=0, pose="rest", hurt=False, glow=False):
        img = canvas(FW, FH)
        ox, oy = 8 + dx, 3 + dy
        img.alpha_composite(body, (ox, oy))
        shoulder = (ox + 9, oy + 14)
        if pose == "rest":
            hand = (ox + 11, oy + 18)
            ang = 1.05 if weapon != "staff" else -1.45
        elif pose == "up":
            hand = (ox + 7, oy + 11)
            ang = -2.1 if weapon != "staff" else -2.0
        elif pose == "strike":
            hand = (ox + 14, oy + 16)
            ang = -0.05 if weapon != "staff" else -0.25
        else:                                                    # magia: el arma en alto hacia adelante
            hand = (ox + 13, oy + 13)
            ang = -0.95 if weapon != "staff" else -0.6
        if weapon == "staff" and pose == "rest":
            hand = (ox + 15, oy + 17)
        _weapon(img, weapon, hand, ang, glow)
        _arm(img, pal, shoulder, hand)
        if pose == "strike":                                     # estela del golpe
            light = WEAPONS[weapon][0]
            for k in range(6):
                a = -1.4 + k * 0.25
                r = WEAPONS[weapon][3] - 1
                x, y = round(hand[0] + math.cos(a) * r), round(hand[1] + math.sin(a) * r)
                if 0 <= x < FW and 0 <= y < FH and img.getpixel((x, y))[3] == 0:
                    img.putpixel((x, y), (light[0], light[1], light[2], 150 if k % 2 else 90))
        if glow:                                                 # chispas de la magia
            for (x, y, c) in ((26, 4, "gold_l"), (29, 7, "white"), (24, 1, "gold"), (30, 2, "gold_l"), (27, 9, "gold")):
                if img.getpixel((x, y))[3] == 0:
                    img.putpixel((x, y), P[c])
        if hurt:
            _tint_hurt(img)
        return img

    frames = [frame(0, 0, "rest"), frame(0, 1, "rest"), frame(-1, 0, "up"), frame(2, 0, "strike"),
              frame(-2, 0, "rest", hurt=True), frame(0, -1, "cast", glow=True)]
    return sheet(frames, 6)


def portrait():
    """Retrato 16x16 del HUD: la cabeza del protagonista de frente sobre fondo gris."""
    head = from_ascii(DOWN[:14] + ["." * 16] * 2, PLAYER_PAL, 16)
    bg = canvas(16, 16, P["roof_g_d"])
    for y in range(16):
        for x in range(16):
            if (x + y) % 2 == 0 and y > 11:
                bg.putpixel((x, y), P["roof_g"])
    bg.alpha_composite(head, (0, 2))
    return bg


def build():
    for w in ("sword", "staff", "dagger", "heroe"):
        save(player_battle(w), f"battle/player_battle_{w}.png")
    save(portrait(), "battle/portrait.png")


if __name__ == "__main__":
    build()
    print("battle ok")
