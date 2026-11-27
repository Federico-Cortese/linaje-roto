"""Controles táctiles: joystick (aro y perilla) y la cruceta vieja (4 botones de 24x24 y la base)."""
from lib import *

S = 24

def _button(pressed):
    img = canvas(S, S)
    fill = hexc("2b2440", 200) if not pressed else hexc("4a3f73", 225)
    light = hexc("4d4470", 200) if not pressed else hexc("7a6bb0", 230)
    for y in range(S):
        for x in range(S):
            # cuadrado con esquinas redondeadas
            cx = min(x, S - 1 - x); cy = min(y, S - 1 - y)
            if cx + cy < 3:
                continue
            img.putpixel((x, y), fill)
    # brillo arriba
    for x in range(4, S - 4):
        img.putpixel((x, 2 if not pressed else 3), light)
    outline(img, hexc("120e1c", 230))
    return img

def _arrow(img, direction, pressed):
    # flecha apuntando hacia arriba, después se rota
    shape = [
        "....w....",
        "...www...",
        "..wwwww..",
        ".wwwwwww.",
        "wwwwwwwww",
        "...www...",
        "...www...",
        "...www...",
    ]
    a = canvas(9, 8)
    for y, row in enumerate(shape):
        for x, c in enumerate(row):
            if c == "w":
                a.putpixel((x, y), P["cream"] if not pressed else P["gold_l"])
    a = outline(a)
    big = canvas(11, 11)
    big.alpha_composite(a, (1, 1))
    rot = {"up": 0, "left": 90, "down": 180, "right": 270}[direction]
    big = big.rotate(rot)
    off = 1 if pressed else 0
    img.alpha_composite(big, ((S - 11) // 2, (S - 11) // 2 + off))
    return img

def joystick_base():
    """Aro del joystick: 48x48 (en pantalla x3)."""
    img = canvas(48, 48)
    for y in range(48):
        for x in range(48):
            d = ((x + 0.5 - 24) ** 2 + (y + 0.5 - 24) ** 2) ** 0.5
            if d <= 23.5:
                img.putpixel((x, y), hexc("120e1c", 110) if d > 21.5 else hexc("2b2440", 70))
            if 19.5 < d <= 21.5:
                img.putpixel((x, y), hexc("4d4470", 150))
    # marcas de las 8 direcciones
    for (x, y) in ((24, 6), (24, 41), (6, 24), (41, 24)):
        rect(img, x - 1, y - 1, 2, 2, hexc("7a6bb0", 160))
    for (x, y) in ((11, 11), (36, 11), (11, 36), (36, 36)):
        px(img, x, y, hexc("7a6bb0", 120))
    return img

def joystick_knob():
    """Perilla: 22x22."""
    img = canvas(22, 22)
    shade_ellipse(img, 11, 11, 9.5, 9.5, hexc("4a3f73", 235), hexc("7a6bb0", 240), hexc("2b2440", 235))
    ellipse(img, 8, 7, 2, 1.5, hexc("b8acdf", 220))
    return outline(img, hexc("120e1c", 230))

def build():
    save(joystick_base(), "ui/joystick_base.png")
    save(joystick_knob(), "ui/joystick_knob.png")
    for d in ("up", "down", "left", "right"):
        save(_arrow(_button(False), d, False), f"ui/dpad_{d}.png")
        save(_arrow(_button(True), d, True), f"ui/dpad_{d}_pressed.png")
    # base: círculo oscuro detrás de la cruceta
    base = canvas(64, 64)
    ellipse(base, 32, 32, 31, 31, hexc("120e1c", 90))
    ellipse(base, 32, 32, 29, 29, hexc("2b2440", 70))
    save(base, "ui/dpad_base.png")

if __name__ == "__main__":
    build()
    print("touch ok")
