"""Efectos de combate: cortes, impactos, magia, estados."""
import math
from lib import *

def slash():
    frames = []
    for f in range(4):
        img = canvas(32, 32)
        a0 = -2.4 + f * 0.55
        for k in range(14):
            a = a0 + k * 0.09
            r = 13 - abs(k - 7) * 0.4
            x = 16 + math.cos(a) * r
            y = 16 + math.sin(a) * r
            w = 2 if 3 < k < 11 else 1
            rect(img, int(x), int(y), w, w, P["white"] if f < 3 else (230, 240, 255, 120))
            if f < 3:
                px(img, int(x) + 1, int(y) + 1, P["foam"])
        frames.append(img)
    return sheet(frames, 4)

def hit_spark(color="gold"):
    frames = []
    for f in range(3):
        img = canvas(24, 24)
        r = 3 + f * 4
        for i in range(8):
            a = i / 8 * math.tau
            for j in range(3):
                d = r - j
                px(img, int(12 + math.cos(a) * d), int(12 + math.sin(a) * d), P[color + "_l"] if j == 0 else P[color])
        if f == 0:
            ellipse(img, 12, 12, 3, 3, P["white"])
        frames.append(img)
    return sheet(frames, 3)

def orb(color):
    frames = []
    for f in range(2):
        img = canvas(16, 16)
        r = 4.5 + f * 0.7
        ellipse(img, 8, 8, r + 2, r + 2, P[color] [:3] + (90,))
        shade_ellipse(img, 8, 8, r, r, P[color], P[color + "_l"], P[color + "_d"])
        px(img, 6, 6, P["white"])
        frames.append(img)
    return sheet(frames, 2)

def burst(color):
    frames = []
    for f in range(4):
        img = canvas(32, 32)
        r = 4 + f * 4
        a = 255 - f * 55
        ellipse(img, 16, 16, r, r, P[color][:3] + (int(a * 0.5),))
        ellipse(img, 16, 16, max(1, r - 3), max(1, r - 3), P[color + "_l"][:3] + (int(a * 0.6),))
        for i in range(10):
            ang = i / 10 * math.tau + f
            d = r + 2
            px(img, int(16 + math.cos(ang) * d), int(16 + math.sin(ang) * d), P["white"][:3] + (a,))
        frames.append(img)
    return sheet(frames, 4)

def bubbles(color):
    frames = []
    for f in range(3):
        img = canvas(24, 24)
        for (x, y, r) in ((7, 18, 2.5), (14, 14, 3), (18, 20, 2), (10, 9, 2)):
            yy = y - f * 3
            ellipse(img, x, yy, r, r, P[color])
            px(img, int(x - 1), int(yy - 1), P[color + "_l"])
        frames.append(img)
    return sheet(frames, 3)

def rising(color, shape="arrow"):
    frames = []
    for f in range(3):
        img = canvas(24, 32)
        for (x, y0) in ((5, 26), (12, 20), (19, 28)):
            y = y0 - f * 6
            if shape == "arrow":
                vline(img, x, y, 6, P[color])
                hline(img, x - 2, y + 2, 5, P[color])
                px(img, x - 1, y + 1, P[color + "_l"]); px(img, x + 1, y + 1, P[color + "_l"])
            else:  # cruz de curación
                rect(img, x - 1, y, 3, 7, P[color])
                rect(img, x - 3, y + 2, 7, 3, P[color])
                px(img, x, y + 3, P["white"])
        frames.append(img)
    return sheet(frames, 3)

def stun_stars():
    frames = []
    for f in range(2):
        img = canvas(28, 12)
        for i in range(3):
            a = i / 3 * math.tau + f * 1.0
            x = 14 + math.cos(a) * 10
            y = 6 + math.sin(a) * 3
            for (dx, dy) in ((0, -2), (0, 2), (-2, 0), (2, 0), (0, 0), (-1, -1), (1, 1), (1, -1), (-1, 1)):
                px(img, int(x + dx), int(y + dy), P["gold_l"] if (dx, dy) == (0, 0) else P["gold"])
        frames.append(img)
    return sheet(frames, 2)

def shield_bubble():
    img = canvas(40, 44)
    for y in range(44):
        for x in range(40):
            d = ((x - 20) / 19) ** 2 + ((y - 22) / 21) ** 2
            if 0.82 < d <= 1.0:
                px(img, x, y, (150, 200, 255, 170))
            elif d <= 0.82:
                px(img, x, y, (150, 200, 255, 35))
    for i in range(6):
        px(img, 9 + i, 9 + i // 2, (255, 255, 255, 200))
    return img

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
    save(rising("blue", "arrow"), "fx/debuff.png")
    save(rising("green", "cross"), "fx/heal.png")
    save(rising("blue", "cross"), "fx/mana.png")
    save(stun_stars(), "fx/stun.png")
    save(shield_bubble(), "fx/shield.png")

if __name__ == "__main__":
    build()
    print("fx ok")
