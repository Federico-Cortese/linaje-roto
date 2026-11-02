"""Helpers de pixel art: paleta, lienzos, dibujo por plantillas ASCII y formas."""
import os
import random
from PIL import Image

OUT = str(__import__("pathlib").Path(__file__).resolve().parents[2] / "assets" / "art")

def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

# Paleta común (simple, cálida)
P = {
    "outline": hexc("1d1626"),
    "shadow": hexc("1d1626", 70),
    "skin": hexc("f2c19b"), "skin_d": hexc("d39672"),
    "grass": hexc("5fa344"), "grass_l": hexc("7cbf54"), "grass_d": hexc("467f36"), "grass_dd": hexc("33612b"),
    "fgrass": hexc("3e7a3a"), "fgrass_l": hexc("4f8f44"), "fgrass_d": hexc("2f5e30"), "fgrass_dd": hexc("234a27"),
    "path": hexc("c9a26b"), "path_l": hexc("dcb983"), "path_d": hexc("a8824f"), "path_dd": hexc("86653c"),
    "water": hexc("3f7fc9"), "water_l": hexc("6aa5e3"), "water_d": hexc("2f62a3"), "foam": hexc("cfe8ff"),
    "stone": hexc("9a9aa6"), "stone_l": hexc("b8b8c2"), "stone_d": hexc("74747f"), "stone_dd": hexc("55555f"),
    "wood": hexc("9a6234"), "wood_l": hexc("b97d47"), "wood_d": hexc("74461f"), "wood_dd": hexc("54311a"),
    "leaf": hexc("3f8f3a"), "leaf_l": hexc("62b04c"), "leaf_d": hexc("2c6a2e"), "leaf_dd": hexc("1f4d24"),
    "pine": hexc("2f6e4a"), "pine_l": hexc("438a5c"), "pine_d": hexc("214f37"),
    "roof_r": hexc("b5473a"), "roof_r_l": hexc("d0644f"), "roof_r_d": hexc("8a3129"),
    "roof_b": hexc("3f5ea8"), "roof_b_l": hexc("5a7cc4"), "roof_b_d": hexc("2d4580"),
    "roof_p": hexc("6b3f9e"), "roof_p_l": hexc("8a5cc0"), "roof_p_d": hexc("4d2a75"),
    "roof_g": hexc("4a4a58"), "roof_g_l": hexc("63637a"), "roof_g_d": hexc("33333f"),
    "roof_o": hexc("c27a2c"), "roof_o_l": hexc("df9a45"), "roof_o_d": hexc("945a1d"),
    "wall": hexc("e8d8b8"), "wall_l": hexc("f4ead2"), "wall_d": hexc("c8b48f"),
    "window": hexc("f7d774"), "window_d": hexc("c9a33f"),
    "gold": hexc("f2c94c"), "gold_d": hexc("c08f22"), "gold_l": hexc("fff0a0"),
    "iron": hexc("b9c0cc"), "iron_l": hexc("e6ebf2"), "iron_d": hexc("7b8494"), "iron_dd": hexc("565e6d"),
    "red": hexc("d64545"), "red_l": hexc("f07a6a"), "red_d": hexc("9e2d35"),
    "blue": hexc("4573d6"), "blue_l": hexc("7aa3f0"), "blue_d": hexc("2d4c9e"),
    "purple": hexc("8e55c9"), "purple_l": hexc("b685e8"), "purple_d": hexc("61358f"),
    "green": hexc("4fae55"), "green_l": hexc("86d47a"), "green_d": hexc("34793c"),
    "white": hexc("f4f1ea"), "black": hexc("1d1626"),
    "slime": hexc("6cd36b"), "slime_l": hexc("a8f08f"), "slime_d": hexc("3e9a4c"), "slime_dd": hexc("2a6e3a"),
    "sgrass": hexc("6b7a3a"), "sgrass_l": hexc("84924a"), "sgrass_d": hexc("55612d"), "sgrass_dd": hexc("424c23"),
    "mud": hexc("5e4a34"), "mud_l": hexc("75603f"), "mud_d": hexc("49392a"),
    "bog": hexc("3f5c4b"), "bog_l": hexc("5a7d63"), "bog_d": hexc("2d4538"), "bog_foam": hexc("8fae8a"),
    "reed": hexc("8a8a44"), "reed_l": hexc("a9a85a"), "reed_d": hexc("66662f"),
    "witch": hexc("7fae5c"), "witch_d": hexc("5d8a44"),
    "agrass": hexc("5e8f6b"), "agrass_l": hexc("76a983"), "agrass_d": hexc("4a7457"), "agrass_dd": hexc("3a5c46"),
    "gravel": hexc("a9a49a"), "gravel_l": hexc("c4c0b6"), "gravel_d": hexc("8a857c"), "gravel_dd": hexc("6c675f"),
    "ice": hexc("7fc4d9"), "ice_l": hexc("b8e6f2"), "ice_d": hexc("5a9db5"), "ice_foam": hexc("e6f7fb"),
    "cave": hexc("4a4048"), "cave_l": hexc("5c5159"), "cave_d": hexc("3a3239"), "cave_dd": hexc("2b252b"),
    "dirt": hexc("7a6248"), "dirt_l": hexc("8f7556"), "dirt_d": hexc("624e3a"),
    "chasm": hexc("120e16"), "chasm_edge": hexc("2a2230"),
    "snow": hexc("eef3f6"), "snow_d": hexc("c9d6df"),
    "crystal": hexc("6fd3e0"), "crystal_l": hexc("c4f5fa"), "crystal_d": hexc("3a8fa8"),
    "pure": hexc("d9d4c8"), "pure_d": hexc("a8a294"), "pure_red": hexc("8c1f2a"),
    "marble": hexc("d6d0de"), "marble_l": hexc("ebe7f0"), "marble_d": hexc("b3abc0"), "marble_dd": hexc("958ca5"),
    "astral": hexc("3c3f8f"), "astral_l": hexc("5559b3"), "astral_d": hexc("2b2d6b"),
    "void": hexc("0d0b24"), "void_l": hexc("231f4d"),
    "nground": hexc("3f4743"), "nground_l": hexc("4c5651"), "nground_d": hexc("323935"), "nground_dd": hexc("272d2a"),
    "cobble": hexc("7d7f86"), "cobble_l": hexc("9a9ca3"), "cobble_d": hexc("5f6168"),
    "canal": hexc("2f4b55"), "canal_l": hexc("46676f"), "canal_d": hexc("22363d"), "canal_foam": hexc("8fa9ad"),
    "cstone": hexc("5a5560"), "cstone_l": hexc("6e6875"), "cstone_d": hexc("47434c"), "cstone_dd": hexc("37333b"),
    "rcarpet": hexc("8c1f2a"), "rcarpet_l": hexc("a8323e"), "rcarpet_d": hexc("6a1520"),
    "rift": hexc("2a0a10"), "rift_glow": hexc("d23c3c"),
    "ghost": hexc("b8e0e8", 170), "ghost_d": hexc("7fb0c0", 170),
    "cream": hexc("f3e3c3"), "brown": hexc("7a4a2a"), "brown_l": hexc("9c6439"), "brown_d": hexc("57321b"),
}

def canvas(w, h, color=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), color)

def save(img, rel):
    path = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    return path

def px(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height and c is not None:
        base = img.getpixel((x, y))
        if len(c) == 4 and c[3] < 255 and c[3] > 0 and base[3] > 0:
            a = c[3] / 255.0
            c = (int(base[0] * (1 - a) + c[0] * a), int(base[1] * (1 - a) + c[1] * a), int(base[2] * (1 - a) + c[2] * a), max(base[3], c[3]))
        img.putpixel((x, y), c)

def rect(img, x, y, w, h, c):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            px(img, xx, yy, c)

def hline(img, x, y, w, c):
    rect(img, x, y, w, 1, c)

def vline(img, x, y, h, c):
    rect(img, x, y, 1, h, c)

def ellipse(img, cx, cy, rx, ry, c):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                px(img, x, y, c)

def in_ellipse(x, y, cx, cy, rx, ry):
    return ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0

def outline(img, c=None):
    """Agrega contorno de 1px alrededor de todo lo opaco."""
    c = c or P["outline"]
    src = img.copy()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] > 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3] > 200:
                    img.putpixel((x, y), c)
                    break
    return img

def from_ascii(rows, palette, w=None):
    w = w or max(len(r) for r in rows)
    img = canvas(w, len(rows))
    for y, row in enumerate(rows):
        assert len(row) == w, f"fila {y} mide {len(row)} y no {w}: {row!r}"
        for x, ch in enumerate(row):
            if ch in (".", " "):
                continue
            c = palette.get(ch)
            if c is None:
                raise KeyError(f"color '{ch}' sin definir")
            img.putpixel((x, y), c)
    return img

def mirror_rows(half_rows):
    return [r + r[::-1] for r in half_rows]

def paste(dst, src, x, y):
    dst.alpha_composite(src, (x, y))

def flip(img):
    return img.transpose(Image.FLIP_LEFT_RIGHT)

def sheet(frames, cols):
    fw, fh = frames[0].size
    rows = (len(frames) + cols - 1) // cols
    out = canvas(fw * cols, fh * rows)
    for i, f in enumerate(frames):
        out.alpha_composite(f, ((i % cols) * fw, (i // cols) * fh))
    return out

def noise_rng(seed):
    return random.Random(seed)

def shade_ellipse(img, cx, cy, rx, ry, base, light, dark, outline_c=None, light_dir=(-0.45, -0.55)):
    """Elipse con luz arriba-izquierda y sombra abajo-derecha (estilo pixel simple)."""
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            nx = (x + 0.5 - cx) / rx
            ny = (y + 0.5 - cy) / ry
            d = nx * nx + ny * ny
            if d > 1.0:
                continue
            lit = nx * light_dir[0] + ny * light_dir[1]
            c = base
            if lit > 0.45 and d < 0.7:
                c = light
            elif lit < -0.35 or d > 0.82 and lit < 0.1:
                c = dark
            px(img, x, y, c)
    if outline_c:
        outline(img, outline_c)

def scale(img, k):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)
