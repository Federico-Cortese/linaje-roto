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
    "slime": hexc("6cd36b"), "slime_l": hexc("a8f08f"), "slime_d": hexc("3e9a4c"), "slime_dd": hexc("2a6e3a"), "slime_hl": hexc("e6ffd0"),
    "slate": hexc("5a4a6a"), "slate_d": hexc("3e3450"), "slate_l": hexc("76688a"),
    "sgrass": hexc("6b7a3a"), "sgrass_l": hexc("84924a"), "sgrass_d": hexc("55612d"), "sgrass_dd": hexc("424c23"),
    "mud": hexc("5e4a34"), "mud_l": hexc("75603f"), "mud_d": hexc("49392a"),
    "bog": hexc("3f5c4b"), "bog_l": hexc("5a7d63"), "bog_d": hexc("2d4538"), "bog_foam": hexc("8fae8a"),
    "reed": hexc("8a8a44"), "reed_l": hexc("a9a85a"), "reed_d": hexc("66662f"),
    "witch": hexc("7fae5c"), "witch_d": hexc("5d8a44"),
    "agrass": hexc("5e8f6b"), "agrass_l": hexc("76a983"), "agrass_d": hexc("4a7457"), "agrass_dd": hexc("3a5c46"),
    "gravel": hexc("a9a49a"), "gravel_l": hexc("c4c0b6"), "gravel_d": hexc("8a857c"), "gravel_dd": hexc("6c675f"),
    "ice": hexc("7fc4d9"), "ice_l": hexc("b8e6f2"), "ice_d": hexc("5a9db5"), "ice_foam": hexc("e6f7fb"),
    "cave": hexc("4a4048"), "cave_l": hexc("5c5159"), "cave_d": hexc("3a3239"), "cave_dd": hexc("2b252b"),
    "dirt": hexc("7a6248"), "dirt_l": hexc("8f7556"), "dirt_d": hexc("624e3a"), "dirt_dd": hexc("4e3c2c"),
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
    "dim": hexc("0d081a"),  # velo de los menús (se usa con transparencia)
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


# ---------------------------------------------------------------------------
# Rampas con corrimiento de tono (de oscuro a claro): lo oscuro tira a azul,
# lo claro tira a cálido. Se usan con band() para sombrear en franjas planas.
# ---------------------------------------------------------------------------
RAMP = {
    # cielo nocturno: del cenit (casi negro índigo) al horizonte (violeta magenta)
    "night": ["0c0a1f", "13102d", "1c163e", "281d50", "3a2560", "4f2d6a", "673670"],
    # colinas violetas: de la falda en sombra a la cresta iluminada
    "hill": ["110c22", "1a1430", "251c40", "332652", "443163", "583d72"],
    # piedra de la Ciudadela de noche
    "citadel": ["0d0a19", "171224", "221b33", "2f2743", "40375a", "5a5178", "8178a6"],
    # rayo: del brillo exterior al núcleo
    "bolt": ["5b4fb0", "8c86e0", "c8c8f6", "f6f6ff"],
    # luz de ventana: del halo sobre la piedra al centro de la llama
    "lamp": ["4a2a3a", "8a5a3c", "c9a33f", "f7d774", "fff0a0"],
    # logo dorado del título: del contorno al brillo
    "logo": ["2a1424", "6a3420", "a85a24", "d98c30", "f2bf4c", "ffe89a"],
    # las tres líneas del Cáliz (el centro de cada una es el color que ya usaba el juego)
    "yunque": ["6a1a2a", "9e2d35", "d64545", "f07a6a", "ffc8b4"],
    "astro": ["1f2f73", "2d4c9e", "4573d6", "7aa3f0", "c8dcff"],
    "niebla": ["1e5236", "34793c", "4fae55", "86d47a", "d4f5c0"],
    # la Quiebra: fondo rojo oscuro y estallido
    "quiebra": ["12060f", "1f0a17", "33101f", "4c1726", "6a1f2b", "8e2b2e"],
    "blast": ["b2402e", "dc7036", "f0a24a", "f8d27a", "fff4d0"],
    # objetos del mapa: follaje, corteza, piedra, revoque, tejas y humo
    "fronda": ["163628", "1f4d24", "2c6a2e", "3f8f3a", "62b04c", "a3d16a"],
    "pino": ["132b2a", "214f37", "2f6e4a", "438a5c", "6fae6c"],
    "corteza": ["3a2318", "54311a", "74461f", "9a6234", "b97d47", "d6a66c"],
    "piedra": ["3e3d4b", "55555f", "74747f", "9a9aa6", "b8b8c2", "dcdad6"],
    "revoque": ["a89474", "c8b48f", "e8d8b8", "f4ead2"],
    "tejas_r": ["5a2230", "8a3129", "b5473a", "d0644f", "ec9a7a"],
    "tejas_o": ["5e3420", "945a1d", "c27a2c", "df9a45", "f2c47a"],
    "tejas_g": ["24222f", "33333f", "4a4a58", "63637a", "8e8ea3"],
    "tejas_b": ["1f264f", "2d4580", "3f5ea8", "5a7cc4", "8fb0e0"],
    "tejas_p": ["2e1a48", "4d2a75", "6b3f9e", "8a5cc0", "b593e0"],
    "hierro": ["24222f", "3a3a48", "565e6d", "7b8494", "b9c0cc"],
    "humo": ["5d5868", "7f7a88", "a6a1ab", "cfcad0", "ece9ea"],
    "seco": ["231a22", "3a2a2a", "554036", "735a48", "927660"],
    "musgo": ["2f3a1e", "424c23", "55612d", "6b7a3a", "84924a", "a3ad62"],
    "junco": ["4a4a26", "66662f", "8a8a44", "a9a85a", "c9c57c"],
    "caldo": ["1f4a2c", "34793c", "4fae55", "86d47a", "d4f5c0"],
    "hongo": ["3b1f5c", "61358f", "8e55c9", "b685e8", "e0c4fa"],
    "fuego": ["9e2d35", "d64545", "f0a24a", "f8d27a", "fff4d0"],
    "cueva": ["1a1519", "2b252b", "3a3239", "4a4048", "5c5159", "7a6e74"],
    "cristal": ["1f5468", "3a8fa8", "6fd3e0", "c4f5fa", "ffffff"],
    "nieve": ["8fa3b8", "c9d6df", "eef3f6", "ffffff"],
    "lona": ["8c7458", "c8b48f", "e2d0ae", "f3e3c3"],
    "marmol": ["6f6680", "958ca5", "b3abc0", "d6d0de", "ebe7f0", "fbf9ff"],
    "sillar": ["242129", "37333b", "47434c", "5a5560", "6e6875", "8a8492"],
    "alfombra": ["3e0c16", "6a1520", "8c1f2a", "a8323e", "c9574f"],
    "astral": ["1a1b4a", "2b2d6b", "3c3f8f", "5559b3", "8a8fe0"],
    "oro": ["7a4e14", "c08f22", "f2c94c", "fff0a0", "fffbe0"],
    "grieta": ["2a0a10", "6a1520", "d23c3c", "f07a6a", "ffc8b4"],
    # intro_3: amanecer sobre Raíz Baja
    "alba": ["3b4a8a", "5a63a6", "8a7fb8", "c890b0", "eea89a", "f8c890", "ffe6b0"],
    "lejos": ["6c78a8", "8290b8", "9eaac6", "bcc2d6"],
    "colina": ["2c5a3a", "3a7442", "4f8f4a", "6aa852", "8cc062"],
}
for _name, _cols in RAMP.items():
    RAMP[_name] = [hexc(c) for c in _cols]
    for _i, _c in enumerate(RAMP[_name]):
        P[f"{_name}_{_i}"] = _c

_BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def bayer(x, y):
    """Umbral ordenado 4x4 en (0, 1)."""
    return (_BAYER4[y & 3][x & 3] + 0.5) / 16.0

def band(v, n, x, y, strip=0.35):
    """Pasa un valor 0..1 a uno de n escalones. Cada escalón es una franja plana;
    solo una tira angosta (strip, en fracción de escalón) alrededor del borde se
    mezcla con tramado ordenado."""
    v = min(1.0, max(0.0, v))
    pos = v * (n - 1)
    i = int(pos)
    if i >= n - 1:
        return n - 1
    f = pos - i
    if strip <= 0:
        return i + (1 if f >= 0.5 else 0)
    t = (f - 0.5) / strip + 0.5
    if t <= 0:
        return i
    if t >= 1:
        return i + 1
    return i + 1 if t > bayer(x, y) else i

def _hash01(ix, iy, seed):
    h = (ix * 374761393 + iy * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / float(0xFFFFFF)

def vnoise(x, y, seed=0):
    """Ruido de valor suave en 0..1."""
    ix, iy = int(x // 1), int(y // 1)
    fx, fy = x - ix, y - iy
    sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = _hash01(ix, iy, seed), _hash01(ix + 1, iy, seed)
    c, d = _hash01(ix, iy + 1, seed), _hash01(ix + 1, iy + 1, seed)
    return (a + (b - a) * sx) + ((c + (d - c) * sx) - (a + (b - a) * sx)) * sy

def fbm(x, y, seed=0, octaves=4):
    tot, amp, norm = 0.0, 1.0, 0.0
    for o in range(octaves):
        tot += vnoise(x, y, seed + o * 17) * amp
        norm += amp
        x, y, amp = x * 2.03, y * 2.03, amp * 0.5
    return tot / norm


def tnoise(x, y, period_y, seed=0):
    """Ruido de valor suave que se repite en y cada period_y (entero): sirve para
    texturas que suben o bajan y vuelven al mismo lugar al cerrar un loop."""
    ix, iy = int(x // 1), int(y // 1)
    fx, fy = x - ix, y - iy
    sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    y0, y1 = iy % period_y, (iy + 1) % period_y
    a, b = _hash01(ix, y0, seed), _hash01(ix + 1, y0, seed)
    c, d = _hash01(ix, y1, seed), _hash01(ix + 1, y1, seed)
    return (a + (b - a) * sx) + ((c + (d - c) * sx) - (a + (b - a) * sx)) * sy
