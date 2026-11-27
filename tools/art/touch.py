"""Interfaz sobre el mapa: controles táctiles (joystick y cruceta) y las marcas de misión de los NPCs.
Los controles son semitransparentes para no tapar el mapa; mismos tamaños de siempre."""
import math
from lib import *

S = 24
UI = {   # tonos violetas de la interfaz, del más oscuro al más claro (con su opacidad)
    "edge": hexc("120e1c", 230), "fill": hexc("2b2440", 190), "fill_p": hexc("4a3f73", 225),
    "lit": hexc("4d4470", 210), "lit_p": hexc("7a6bb0", 235), "hl": hexc("b8acdf", 230),
}


def _button(pressed):
    """Botón de la cruceta: cuadrado redondeado con bisel (luz arriba a la izquierda); apretado se hunde."""
    img = canvas(S, S)
    fill = UI["fill_p"] if pressed else UI["fill"]
    lit = UI["lit_p"] if pressed else UI["lit"]
    for y in range(1, S - 1):
        for x in range(1, S - 1):
            cx, cy = min(x - 1, S - 2 - x), min(y - 1, S - 2 - y)
            if cx + cy < 3:
                continue
            c = fill
            if not pressed and (y == 2 or x == 2) and cx + cy >= 4:
                c = lit                                   # bisel claro arriba/izquierda
            if not pressed and (y == S - 3 or x == S - 3) and cx + cy >= 4:
                c = UI["edge"]                            # sombra abajo/derecha
            if pressed and (y == 2 or x == 2) and cx + cy >= 4:
                c = UI["edge"]                            # hundido: la sombra pasa arriba
            img.putpixel((x, y), c)
    return outline(img, UI["edge"])


def _arrow(img, direction, pressed):
    """Flecha de 7x6 con sombra de 1 px, rotada según la dirección."""
    art = ["...x...", "..xxx..", ".xxxxx.", "xxxxxxx", "..xxx..", "..xxx.."]
    a = canvas(11, 11)
    col = P["gold_l"] if pressed else P["cream"]
    for y, row in enumerate(art):
        for x, ch in enumerate(row):
            if ch == "x":
                a.putpixel((x + 2, y + 3), hexc("120e1c", 200))      # sombra
    for y, row in enumerate(art):
        for x, ch in enumerate(row):
            if ch == "x":
                a.putpixel((x + 2, y + 2), col if x < 4 else (P["gold"] if pressed else P["wall_d"]))
    rot = {"up": 0, "left": 90, "down": 180, "right": 270}[direction]
    a = a.rotate(rot)
    off = 1 if pressed else 0
    img.alpha_composite(a, ((S - 11) // 2 + off, (S - 11) // 2 + off))
    return img


def joystick_base():
    """Aro del joystick (48x48): anillo con bisel y marcas en las 8 direcciones."""
    img = canvas(48, 48)
    for y in range(48):
        for x in range(48):
            dx, dy = x + 0.5 - 24, y + 0.5 - 24
            d = math.hypot(dx, dy)
            if d > 23.5:
                continue
            if d > 22:
                c = UI["edge"]
            elif d > 19:
                c = UI["lit_p"] if dx + dy < -8 else UI["lit"] if dx + dy < 8 else hexc("2b2440", 200)
            else:
                c = hexc("2b2440", 70)
            img.putpixel((x, y), c)
    for k in range(8):
        ang = k * math.tau / 8
        r = 16 if k % 2 == 0 else 15
        x, y = round(24 + math.cos(ang) * r - 0.5), round(24 + math.sin(ang) * r - 0.5)
        img.putpixel((x, y), UI["hl"] if k % 2 == 0 else UI["lit_p"])
        if k % 2 == 0:
            img.putpixel((x + (1 if math.cos(ang) < 0.5 else 0), y + (1 if math.sin(ang) < 0.5 else 0)), UI["lit_p"])
    return img


def joystick_knob():
    """Perilla (22x22): botón redondo con volumen, brillo y borde oscuro."""
    img = canvas(22, 22)
    ramp = [hexc("2b2440", 240), hexc("4a3f73", 240), hexc("7a6bb0", 245), hexc("b8acdf", 245)]
    for y in range(22):
        for x in range(22):
            dx, dy = (x + 0.5 - 11) / 9.5, (y + 0.5 - 11) / 9.5
            d = dx * dx + dy * dy
            if d <= 1:
                v = 0.55 - 0.4 * dx - 0.45 * dy - 0.25 * d
                img.putpixel((x, y), ramp[band(v, 4, x, y, 0.25)])
    for (x, y) in ((7, 6), (8, 6), (7, 7)):
        img.putpixel((x, y), hexc("eae4ff", 250))
    return outline(img, UI["edge"])


def dpad_base():
    """Círculo oscuro detrás de la cruceta (64x64), con un aro tenue."""
    img = canvas(64, 64)
    for y in range(64):
        for x in range(64):
            d = math.hypot(x + 0.5 - 32, y + 0.5 - 32)
            if d <= 31:
                img.putpixel((x, y), hexc("120e1c", 110) if d > 29 else hexc("4d4470", 60) if d > 28 else hexc("2b2440", 70))
    return img


def quest_marks():
    """Marcas de misión (3 de 12x16): '!' dorado (hay misión), '?' dorado (lista para entregar), '?' gris (en curso)."""
    excl = ["....xxx.....", "...xxxxx....", "...xxxxx....", "...xxxxx....", "....xxx.....", "....xxx.....",
            "....xxx.....", ".....x......", "............", "....xxx.....", "...xxxxx....", "....xxx....."]
    ques = ["...xxxxx....", "..xxx.xxx...", "..xx...xxx..", ".......xxx..", "......xxx...", ".....xxx....",
            ".....xx.....", ".....xx.....", "............", "....xxx.....", "...xxxxx....", "....xxx....."]
    frames = []
    for art, ramp in ((excl, [P["gold_d"], P["gold"], P["gold_l"]]), (ques, [P["gold_d"], P["gold"], P["gold_l"]]),
                      (ques, [P["stone_dd"], P["stone_d"], P["stone_l"]])):
        img = canvas(12, 16)
        for y, row in enumerate(art):
            for x, ch in enumerate(row):
                if ch == "x":
                    left = x == 0 or row[x - 1] != "x"
                    up = y == 0 or art[y - 1][x] != "x"
                    c = ramp[2] if left or up else ramp[1]
                    if y + 1 < len(art) and art[y + 1][x] != "x" and not up:
                        c = ramp[0]
                    img.putpixel((x, y + 2), c)
        frames.append(outline(img))
    return sheet(frames, 3)


def build():
    save(joystick_base(), "ui/joystick_base.png")
    save(joystick_knob(), "ui/joystick_knob.png")
    for d in ("up", "down", "left", "right"):
        save(_arrow(_button(False), d, False), f"ui/dpad_{d}.png")
        save(_arrow(_button(True), d, True), f"ui/dpad_{d}_pressed.png")
    save(dpad_base(), "ui/dpad_base.png")
    save(quest_marks(), "ui/quest_marks.png")


if __name__ == "__main__":
    build()
    print("touch ok")
