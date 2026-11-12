"""Gráficos para Google Play: ícono (512), íconos de Android (192 y adaptativos 432)
e imagen destacada (1024x500). Todo en pixel art, escalado sin suavizar."""
import os, random, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from lib import P, hexc

GAME = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_STORE = os.path.join(GAME, "assets/store")
OUT_ICONS = os.path.join(GAME, "assets/icons")

def fondo(w, h, seed=7):
    """Cielo nocturno violeta con estrellas (como el título del juego)."""
    im = Image.new("RGBA", (w, h))
    top, bot = hexc("1a1430"), hexc("3a2457")
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)) + (255,)
        for x in range(w):
            im.putpixel((x, y), c)
    rnd = random.Random(seed)
    for _ in range(w * h // 70):
        x, y = rnd.randrange(w), rnd.randrange(h)
        im.putpixel((x, y), hexc("fff0a0") if rnd.random() < .3 else hexc("cfc6ff"))
    return im

def escudo(im, cx, top, w, h):
    """Escudo de linaje partido en dos por una grieta."""
    d = ImageDraw.Draw(im)
    pts = []
    for i in range(0, 101):
        t = i / 100
        # lado izquierdo de arriba a la punta
        y = top + t * h
        half = w / 2 * (1 if t < .55 else math.cos((t - .55) / .45 * math.pi / 2))
        pts.append((cx - half, y))
    pts += [(cx + (cx - x), y) for x, y in reversed(pts)]
    d.polygon(pts, fill=P["gold_d"])
    inner = [(cx + (x - cx) * .84, top + 2 + (y - top) * .9) for x, y in pts]
    d.polygon(inner, fill=hexc("2d4580"))
    inner2 = [(cx + (x - cx) * .84, top + 2 + (y - top) * .9) for x, y in inner]
    d.polygon(inner2, fill=hexc("3f5ea8"))
    # grieta: zigzag de arriba a abajo, un poco a la derecha
    gx = cx + w * .18
    zig = [(gx, top), (gx - 3, top + h * .25), (gx + 2, top + h * .45), (gx - 2, top + h * .7), (gx + 1, top + h * .95)]
    d.line(zig, fill=P["outline"], width=2)

def espada(im, cx, top, largo):
    """Espada dorada vertical con brillo (Excalibur)."""
    d = ImageDraw.Draw(im)
    hoja_w = 4
    hoja_bot = top + int(largo * .72)
    d.polygon([(cx - hoja_w // 2, top + 4), (cx, top), (cx + hoja_w // 2 - 1, top + 4),
               (cx + hoja_w // 2 - 1, hoja_bot), (cx - hoja_w // 2, hoja_bot)], fill=P["gold"])
    d.line([(cx - 1, top + 3), (cx - 1, hoja_bot - 1)], fill=P["gold_l"])
    d.line([(cx + 1, top + 4), (cx + 1, hoja_bot - 1)], fill=P["gold_d"])
    # guarda
    d.rectangle([cx - 8, hoja_bot + 1, cx + 7, hoja_bot + 3], fill=P["gold_d"])
    d.rectangle([cx - 8, hoja_bot + 1, cx + 7, hoja_bot + 1], fill=P["gold"])
    # empuñadura y pomo
    d.rectangle([cx - 1, hoja_bot + 4, cx, top + largo - 4], fill=hexc("6b3f9e"))
    d.rectangle([cx - 2, top + largo - 3, cx + 1, top + largo - 1], fill=P["gold"])

def moco(scale=1):
    sheet = Image.open(os.path.join(GAME, "assets/art/characters/moco.png")).convert("RGBA")
    f = sheet.crop((0, 0, 16, 16))
    return f.resize((16 * scale, 16 * scale), Image.NEAREST)

def emblema(size=64, fondo_on=True):
    im = fondo(size, size) if fondo_on else Image.new("RGBA", (size, size), (0, 0, 0, 0))
    escudo(im, size // 2, 10, 34, 40)
    espada(im, size // 2, 5, 52)
    m = moco()
    im.alpha_composite(m, (size // 2 + 6, size - 19))
    return im

def outline_text(d, xy, text, font, fill, outline, w):
    x, y = xy
    for dx in range(-w, w + 1):
        for dy in range(-w, w + 1):
            if dx * dx + dy * dy <= w * w:
                d.text((x + dx, y + dy), text, font=font, fill=outline)
    d.text((x, y), text, font=font, fill=fill)

def destacada():
    # 256x125 en pixel art, escalado x4 = 1024x500
    bg = Image.open(os.path.join(GAME, "assets/art/ui/title_bg.png")).convert("RGBA")
    bg = bg.resize((256, 144), Image.NEAREST).crop((0, 10, 256, 135))
    heroe = Image.open(os.path.join(GAME, "assets/art/battle/player_battle_heroe.png")).convert("RGBA").crop((0, 0, 32, 28))
    bg.alpha_composite(heroe.resize((64, 56), Image.NEAREST), (14, 125 - 62))
    bg.alpha_composite(moco(2), (76, 125 - 38))
    big = bg.resize((1024, 500), Image.NEAREST)
    d = ImageDraw.Draw(big)
    f = ImageFont.truetype(os.path.join(GAME, "assets/fonts/CinzelDecorative-Black.ttf"), 92)
    fs = ImageFont.truetype(os.path.join(GAME, "assets/fonts/CinzelDecorative-Bold.ttf"), 28)
    t = "Linaje Roto"
    tw = d.textlength(t, font=f)
    x = 1024 - tw - 70
    outline_text(d, (x, 150), t, f, P["gold"], hexc("1d1626"), 6)
    s = "Un linaje roto puede aprenderlo todo"
    sw = d.textlength(s, font=fs)
    outline_text(d, (1024 - sw - 70, 270), s, fs, hexc("f4f1ff"), hexc("1d1626"), 4)
    return big.convert("RGB")

def main():
    os.makedirs(OUT_STORE, exist_ok=True)
    os.makedirs(OUT_ICONS, exist_ok=True)
    ico = emblema()
    ico.resize((512, 512), Image.NEAREST).convert("RGB").save(os.path.join(OUT_STORE, "icono_512.png"))
    ico.resize((192, 192), Image.NEAREST).save(os.path.join(OUT_ICONS, "icon_192.png"))
    ico.resize((256, 256), Image.NEAREST).save(os.path.join(GAME, "icon.png"))
    # Adaptativo de Android: 432x432; el contenido importante entra en el círculo central (66%)
    fg = Image.new("RGBA", (108, 108), (0, 0, 0, 0))
    fg.alpha_composite(emblema(64, fondo_on=False), (22, 22))
    fg.resize((432, 432), Image.NEAREST).save(os.path.join(OUT_ICONS, "icon_foreground_432.png"))
    fondo(108, 108).resize((432, 432), Image.NEAREST).save(os.path.join(OUT_ICONS, "icon_background_432.png"))
    destacada().save(os.path.join(OUT_STORE, "imagen_destacada_1024x500.png"))
    print("store OK")

if __name__ == "__main__":
    main()
