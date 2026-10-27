"""Ilustraciones 320x180: fondo del título y viñetas de la intro."""
import math
from lib import *

W, H = 320, 180

def gradient(img, top, bottom, y0=0, y1=H):
    for y in range(y0, y1):
        t = (y - y0) / max(1, (y1 - y0 - 1))
        c = tuple(int(a * (1 - t) + b * t) for a, b in zip(top, bottom)) + (255,)
        hline(img, 0, y, W, c)

def dither_band(img, y0, y1, c, rng, density=0.5):
    for y in range(y0, y1):
        for x in range(W):
            if rng.random() < density * (1 - (y - y0) / max(1, y1 - y0)):
                px(img, x, y, c)

def stars(img, n, rng, ymax=100):
    for _ in range(n):
        x, y = rng.randrange(W), rng.randrange(ymax)
        px(img, x, y, (255, 250, 220, rng.choice((120, 180, 255))))

def mountains(img, base, amp, color, rng, step=1, seed_phase=0.0):
    for x in range(W):
        h = amp * (0.6 + 0.4 * math.sin(x * 0.021 + seed_phase) + 0.25 * math.sin(x * 0.067 + seed_phase * 2))
        top = int(base - h)
        vline(img, x, top, H - top, color)

def crack(img, x0, y0, length, rng, color=(255, 236, 170, 255), glow=(255, 200, 120, 90)):
    x, y = x0, y0
    pts = []
    for i in range(length):
        pts.append((x, y))
        x += 1
        y += rng.choice((-1, 0, 0, 1))
        if rng.random() < 0.06:  # ramitas
            bx, by = x, y
            for j in range(rng.randrange(4, 10)):
                bx += 1; by += rng.choice((-1, 1))
                pts.append((bx, by))
    for (px_, py_) in pts:
        for dy in range(-3, 4):
            for dx in range(-2, 3):
                if abs(dy) + abs(dx) > 1:
                    px(img, px_ + dx, py_ + dy, glow)
    for (px_, py_) in pts:
        px(img, px_, py_, color)
        px(img, px_, py_ + 1, (255, 255, 255, 255))

def castle(img, x, base, color):
    rect(img, x, base - 30, 40, 30, color)
    for tx, th in ((x - 6, 44), (x + 34, 40), (x + 15, 54)):
        rect(img, tx, base - th, 12, th, color)
        for i in range(3):
            rect(img, tx + i * 4, base - th - 3, 2, 3, color)
    for (wx, wy) in ((x + 19, base - 44), (x + 8, base - 20), (x + 28, base - 18)):
        rect(img, wx, wy, 2, 3, (255, 210, 120, 255))

def village_lights(img, rng, y0, y1):
    for _ in range(14):
        x = rng.randrange(20, 300)
        y = rng.randrange(y0, y1)
        px(img, x, y, (255, 214, 120, 255)); px(img, x + 1, y, (255, 214, 120, 200))

def title_bg():
    img = canvas(W, H)
    rng = noise_rng(11)
    gradient(img, (22, 18, 48), (110, 64, 98), 0, 130)
    stars(img, 90, rng, 90)
    crack(img, 40, 38, 240, rng)
    mountains(img, 130, 34, (52, 40, 76, 255), rng, seed_phase=1.0)
    castle(img, 236, 112, (40, 30, 60, 255))
    mountains(img, 150, 18, (36, 30, 56, 255), rng, seed_phase=3.0)
    village_lights(img, rng, 140, 165)
    rect(img, 0, 165, W, 15, (26, 22, 40, 255))
    return img

def intro_chalice():
    img = canvas(W, H)
    rng = noise_rng(21)
    gradient(img, (18, 14, 30), (44, 34, 62))
    # columnas
    for x in (40, 90, 230, 280):
        rect(img, x - 6, 30, 12, 130, (58, 50, 82, 255))
        rect(img, x - 8, 26, 16, 6, (72, 62, 100, 255))
        vline(img, x - 6, 30, 130, (74, 66, 104, 255))
    # haces de las tres líneas
    for (dx, col) in ((-40, (214, 69, 69)), (0, (69, 115, 214)), (40, (79, 174, 85))):
        for y in range(0, 110):
            spread = 4 + y // 18
            for x in range(-spread, spread):
                a = 60 if abs(x) < spread - 2 else 25
                px(img, 160 + dx + x + int(dx * (110 - y) / 110 * -0.8), y, col + (a,))
    # altar y cáliz
    rect(img, 120, 140, 80, 20, (90, 80, 110, 255)); hline(img, 120, 140, 80, (120, 110, 140, 255))
    for y in range(0, 26):
        half = int(16 * (1 - (y / 26) ** 1.5)) if y < 18 else 3
        hline(img, 160 - half, 92 + y, half * 2, P["gold"] if y % 7 else P["gold_d"])
    rect(img, 150, 118, 20, 4, P["gold_d"]); rect(img, 146, 122, 28, 4, P["gold"])
    ellipse(img, 160, 93, 16, 3, P["gold_l"])
    for _ in range(40):
        x, y = rng.randrange(110, 210), rng.randrange(40, 100)
        px(img, x, y, (255, 240, 200, rng.choice((80, 160, 255))))
    rect(img, 0, 160, W, 20, (30, 24, 46, 255))
    return img

def intro_quiebra():
    img = canvas(W, H)
    rng = noise_rng(31)
    gradient(img, (40, 16, 30), (110, 40, 40))
    # explosión
    for r in range(70, 0, -6):
        a = int(40 + (70 - r) * 2.5)
        ellipse(img, 160, 90, r * 1.3, r, (255, 200 - r, 120 - r // 2, min(255, a)))
    # rayos
    for i in range(16):
        ang = i / 16 * math.tau + 0.2
        for d in range(20, 150):
            x = int(160 + math.cos(ang) * d)
            y = int(90 + math.sin(ang) * d * 0.7)
            if d % 3:
                px(img, x, y, (255, 230, 160, max(0, 200 - d)))
    # fragmentos del cáliz volando, de los tres colores
    for i in range(18):
        ang = rng.random() * math.tau
        d = rng.randrange(40, 120)
        x = int(160 + math.cos(ang) * d)
        y = int(90 + math.sin(ang) * d * 0.6)
        col = (P["red"], P["blue"], P["green"], P["gold"])[i % 4]
        s = rng.randrange(2, 5)
        for k in range(s):
            hline(img, x - k, y + k, k * 2 + 1, col)
        px(img, x, y, P["white"])
    # silueta del duque
    rect(img, 154, 120, 12, 38, (20, 10, 20, 255))
    ellipse(img, 160, 116, 5, 6, (20, 10, 20, 255))
    for i in range(10):
        hline(img, 150 - i // 2, 128 + i * 3, 20 + i, (20, 10, 20, 255))
    rect(img, 0, 160, W, 20, (30, 12, 20, 255))
    return img

def intro_village():
    img = canvas(W, H)
    rng = noise_rng(41)
    gradient(img, (255, 186, 120), (150, 200, 230), 0, 70)
    gradient(img, (150, 200, 230), (120, 186, 230), 70, 100)
    ellipse(img, 250, 64, 14, 14, (255, 236, 170, 255))
    mountains(img, 104, 20, (110, 150, 140, 255), rng, seed_phase=2.0)
    # pasto
    for y in range(100, H):
        for x in range(W):
            r = rng.random()
            px(img, x, y, P["grass"] if r > 0.08 else P["grass_l"] if r > 0.04 else P["grass_d"])
    # camino
    for y in range(110, H):
        half = 6 + (y - 110)
        for x in range(150 - half, 150 + half):
            if rng.random() > 0.1:
                px(img, x, y, P["path"])
    from PIL import Image
    obj = lambda n: Image.open(OUT + f"/objects/{n}.png")
    for (n, x, y) in (("tree", 8, 64), ("house_home", 40, 52), ("house_tavern", 186, 40), ("pine", 296, 70), ("house_store", 98, 60), ("tree2", 270, 80), ("well", 150, 104)):
        img.alpha_composite(obj(n), (x, y))
    return img

def build():
    save(title_bg(), "ui/title_bg.png")
    save(intro_chalice(), "ui/intro_1.png")
    save(intro_quiebra(), "ui/intro_2.png")
    save(intro_village(), "ui/intro_3.png")

if __name__ == "__main__":
    build()
    print("scenes ok")
