"""Botones con diseño medieval: marco de hierro remachado, bisel y franjas de luz y sombra.

Cada variación del Theme (BtnSave, BtnMagia...) conserva su color; acá se dibuja una placa
de 18x18 (escalada x3 = 54x54) por estado, para usar como StyleBoxTexture con márgenes de 18 px.
Deja assets/ui/buttons/<variación>_<estado>.png. tools/ui/tema_medieval.py los conecta al Theme.
El centro es liso para que se pueda estirar; todo el detalle va en los bordes."""
import colorsys
from lib import *

SCALE = 3
N = 18
MARGIN = 6  # en píxeles de arte (18 px en pantalla)

# Colores de fondo de cada variación (los del Theme de antes): normal, hover, pressed, disabled
COLORS = {
    "BtnAttack": {"normal": (0.7882, 0.2902, 0.251), "hover": (0.8136, 0.3754, 0.3409), "pressed": (0.67, 0.2467, 0.2133), "disabled": (0.3547, 0.1306, 0.1129)},
    "BtnBasico": {"normal": (0.4196, 0.4196, 0.502), "hover": (0.4893, 0.4893, 0.5617), "pressed": (0.3567, 0.3567, 0.4267), "disabled": (0.1888, 0.1888, 0.2259)},
    "BtnBasicoDark": {"normal": (0.3567, 0.3567, 0.4267), "hover": (0.4339, 0.4339, 0.4955), "pressed": (0.3032, 0.3032, 0.3627), "disabled": (0.1605, 0.1605, 0.192)},
    "BtnBasicoLocked": {"normal": (0.1888, 0.1888, 0.2259), "hover": (0.2862, 0.2862, 0.3188), "pressed": (0.1605, 0.1605, 0.192), "disabled": (0.085, 0.085, 0.1016)},
    "BtnEmpty": {"normal": (0.3047, 0.2976, 0.3541), "hover": (0.3881, 0.3819, 0.4316), "pressed": (0.259, 0.253, 0.301), "disabled": (0.1371, 0.1339, 0.1594)},
    "BtnFlee": {"normal": (0.3569, 0.3725, 0.451), "hover": (0.434, 0.4478, 0.5169), "pressed": (0.3033, 0.3167, 0.3833), "disabled": (0.1606, 0.1676, 0.2029)},
    "BtnGold": {"normal": (0.6643, 0.5298, 0.2141), "hover": (0.7046, 0.5862, 0.3084), "pressed": (0.5647, 0.4503, 0.182), "disabled": (0.2989, 0.2384, 0.0964)},
    "BtnGoogle": {"normal": (1.0, 1.0, 1.0), "hover": (0.9451, 0.9412, 0.9686), "pressed": (0.8902, 0.8824, 0.9333), "disabled": (0.5608, 0.549, 0.6275)},
    "BtnInventory": {"normal": (0.7216, 0.451, 0.1804), "hover": (0.755, 0.5169, 0.2787), "pressed": (0.6133, 0.3833, 0.1533), "disabled": (0.3247, 0.2029, 0.0812)},
    "BtnItem": {"normal": (0.1843, 0.5608, 0.5255), "hover": (0.2822, 0.6135, 0.5824), "pressed": (0.1567, 0.4767, 0.4467), "disabled": (0.0829, 0.2524, 0.2365)},
    "BtnLocked": {"normal": (0.2275, 0.2196, 0.2824), "hover": (0.3202, 0.3133, 0.3685), "pressed": (0.1933, 0.1867, 0.24), "disabled": (0.1024, 0.0988, 0.1271)},
    "BtnMagia": {"normal": (0.2275, 0.4353, 0.8471), "hover": (0.3202, 0.5031, 0.8654), "pressed": (0.1933, 0.37, 0.72), "disabled": (0.1024, 0.1959, 0.3812)},
    "BtnMagiaDark": {"normal": (0.1933, 0.37, 0.72), "hover": (0.2901, 0.4456, 0.7536), "pressed": (0.1643, 0.3145, 0.612), "disabled": (0.087, 0.1665, 0.324)},
    "BtnMagiaLocked": {"normal": (0.1024, 0.1959, 0.3812), "hover": (0.2101, 0.2924, 0.4554), "pressed": (0.087, 0.1665, 0.324), "disabled": (0.0461, 0.0881, 0.1715)},
    "BtnSave": {"normal": (0.2471, 0.6039, 0.3098), "hover": (0.3374, 0.6515, 0.3926), "pressed": (0.21, 0.5133, 0.2633), "disabled": (0.1112, 0.2718, 0.1394)},
    "BtnSkills": {"normal": (0.4784, 0.3098, 0.7882), "hover": (0.541, 0.3926, 0.8136), "pressed": (0.4067, 0.2633, 0.67), "disabled": (0.2153, 0.1394, 0.3547)},
    "BtnSlotEmpty": {"normal": (0.182, 0.1757, 0.2259), "hover": (0.2801, 0.2746, 0.3188), "pressed": (0.1547, 0.1493, 0.192), "disabled": (0.0819, 0.0791, 0.1016)},
    "BtnTecnica": {"normal": (0.8784, 0.5412, 0.1176), "hover": (0.893, 0.5962, 0.2235), "pressed": (0.7467, 0.46, 0.1), "disabled": (0.3953, 0.2435, 0.0529)},
    "BtnTecnicaDark": {"normal": (0.7467, 0.46, 0.1), "hover": (0.7771, 0.5248, 0.208), "pressed": (0.6347, 0.391, 0.085), "disabled": (0.336, 0.207, 0.045)},
    "BtnTecnicaLocked": {"normal": (0.3953, 0.2435, 0.0529), "hover": (0.4679, 0.3343, 0.1666), "pressed": (0.336, 0.207, 0.045), "disabled": (0.1779, 0.1096, 0.0238)},
    "Button": {"normal": (0.4784, 0.3098, 0.7882), "hover": (0.541, 0.3926, 0.8136), "pressed": (0.4067, 0.2633, 0.67), "disabled": (0.2153, 0.1394, 0.3547)},
}
# Remaches dorados en las de oro; plateados en el resto
GOLD_RIVETS = {"BtnGold", "BtnInventory", "BtnTecnica", "BtnTecnicaDark"}


def _c(rgb, k=1.0, a=255):
    r, g, b = rgb
    return (max(0, min(255, int(r * 255 * k))), max(0, min(255, int(g * 255 * k))), max(0, min(255, int(b * 255 * k))), a)


def _desat(rgb, amount=0.6):
    h, s, v = colorsys.rgb_to_hsv(*rgb)
    return colorsys.hsv_to_rgb(h, s * (1 - amount), v)


def plate(var, state):
    rgb = COLORS[var][state]
    pressed = state == "pressed"
    disabled = state == "disabled"
    if disabled:
        rgb = _desat(rgb)
    img = canvas(N, N)
    rim_l, rim, rim_d, bracket = (P["iron"], P["iron_d"], P["iron_dd"], P["slate_d"]) if not disabled \
        else (P["iron_d"], P["iron_dd"], P["slate_d"], P["slate_d"])
    rivet, rivet_l = ((P["gold"], P["gold_l"]) if var in GOLD_RIVETS else (P["iron_l"], P["white"])) if not disabled \
        else (P["iron_dd"], P["iron_d"])
    for y in range(N):
        for x in range(N):
            edge = min(x, y, N - 1 - x, N - 1 - y)
            corner = (x < 6 or x > N - 7) and (y < 6 or y > N - 7)
            if (x in (0, N - 1) and y in (0, 1, N - 2, N - 1)) or (y in (0, N - 1) and x in (0, 1, N - 2, N - 1)):
                continue                                   # esquinas ochavadas
            if edge == 0:
                c = P["outline"]
            elif edge in (1, 2):                            # marco de hierro de 2 px
                if corner:
                    c = bracket                             # escuadra de las esquinas
                elif edge == 1:
                    c = rim_l if (y == 1 or x == 1) else rim_d
                else:
                    c = rim if (y == 2 or x == 2) else rim_d
            elif edge == 3:                                 # bisel de la placa
                top_left = (y == 3 or x == 3) and not (y == N - 4 or x == N - 4)
                c = _c(rgb, 1.3 if top_left != pressed else 0.62)
            else:
                k = 1.0
                if y in (4, 5):
                    k = 0.9 if pressed else 1.12              # franja de luz
                elif y in (N - 6, N - 5):
                    k = 1.08 if pressed else 0.84             # franja de sombra
                c = _c(rgb, k)
            img.putpixel((x, y), c)
    # remaches de 2x2 en las escuadras
    for (x, y) in ((2, 2), (N - 4, 2), (2, N - 4), (N - 4, N - 4)):
        for dx in (0, 1):
            for dy in (0, 1):
                img.putpixel((x + dx, y + dy), rivet)
        img.putpixel((x, y), rivet_l)
        img.putpixel((x + 1, y + 1), P["outline"] if not disabled else P["slate_d"])
    # vetas apenas marcadas en las franjas (no en el centro)
    for x in range(5, N - 5, 3):
        img.putpixel((x, 4), _c(rgb, 1.22 if not pressed else 0.85))
        img.putpixel((x + 1, N - 5), _c(rgb, 0.72 if not pressed else 1.0))
    return img.resize((N * SCALE, N * SCALE), 0)


def build():
    for var in COLORS:
        for state in ("normal", "hover", "pressed", "disabled"):
            save(plate(var, state), f"../ui/buttons/{var}_{state}.png")


if __name__ == "__main__":
    build()
    print("botones ok")
