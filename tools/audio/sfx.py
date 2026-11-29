"""Efectos de sonido estilo SNES. python3 sfx.py -> assets/audio/sfx/<nombre>.wav"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from synth import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx")
if os.environ.get("AUDIO_OUT"):
    OUT = os.environ["AUDIO_OUT"]

def T(sec):
    return np.arange(int(sec * SR)) / SR

def tone(freqs, sec, shape="sine", decay=8.0, attack=0.003):
    """freqs: número o array (barrido)"""
    t = T(sec)
    if np.ndim(freqs):
        fa = np.asarray(freqs, dtype=float)
        f = np.interp(np.linspace(0, 1, len(t)), np.linspace(0, 1, len(fa)), fa)
    else:
        f = np.full(t.shape, float(freqs))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if shape == "sine":
        x = np.sin(ph)
    elif shape == "square":
        x = np.sign(np.sin(ph)) * 0.6
    elif shape == "tri":
        x = 2 / np.pi * np.arcsin(np.sin(ph))
    elif shape == "saw":
        x = 2 * ((ph / (2 * np.pi)) % 1) - 1
    env = np.clip(t / attack, 0, 1) * np.exp(-t * decay)
    return x * env

def noise(sec, lo=None, hi=None, decay=10.0, attack=0.002):
    t = T(sec)
    x = rng.standard_normal(len(t))
    if hi: x = lowpass(x, hi)
    if lo: x = highpass(x, lo)
    return x * np.clip(t / attack, 0, 1) * np.exp(-t * decay)

def at(parts, total=None):
    """parts: lista de (segundo, señal)"""
    n = max(int(s * SR) + len(x) for s, x in parts)
    if total: n = max(n, int(total * SR))
    out = np.zeros(n)
    for s, x in parts:
        i = int(s * SR); out[i:i + len(x)] += x
    return out

def notes(seq_, step, inst=inst_square, dur=None, vel=0.8):
    return at([(i * step, inst(mtof(nm(n)), dur or step, vel)) for i, n in enumerate(seq_)])

def echo(x, delay=0.12, fb=0.35, times=4):
    d = int(delay * SR); out = np.concatenate([x, np.zeros(d * times)])
    for k in range(1, times + 1):
        out[d * k:d * k + len(x)] += x * fb ** k
    return out

def sweep(f0, f1, sec, curve=2.0):
    t = T(sec) / sec
    return f0 + (f1 - f0) * t ** curve

SFX = {}
def sfx(fn):
    SFX[fn.__name__] = fn
    return fn

# --- interfaz ---
@sfx
def ui_move(): return tone(1800, 0.05, "square", 60) * 0.35
@sfx
def ui_confirm(): return at([(0, tone(1320, 0.07, "square", 40)), (0.05, tone(1980, 0.09, "square", 35))]) * 0.4
@sfx
def ui_cancel(): return at([(0, tone(880, 0.07, "square", 40)), (0.05, tone(590, 0.1, "square", 30))]) * 0.4
@sfx
def ui_open(): return tone(sweep(500, 1400, 0.12), 0.12, "tri", 12) * 0.6
@sfx
def ui_close(): return tone(sweep(1400, 500, 0.12), 0.12, "tri", 12) * 0.6
@sfx
def ui_error(): return at([(0, tone(220, 0.09, "square", 15)), (0.1, tone(180, 0.14, "square", 12))]) * 0.4
@sfx
def dialog_blip(): return tone(720, 0.035, "square", 70) * 0.22
@sfx
def moco_blip():  # Moco habla: un "blop" de gelatina
    return tone(sweep(260, 520, 0.07, 0.5), 0.07, "sine", 30) * 0.5
@sfx
def save(): return echo(notes(["C6", "E6", "G6", "C7"], 0.06, inst_bell, 0.4, 0.7), 0.1, 0.3)

# --- mundo ---
@sfx
def coin():
    hi = inst_square(mtof(nm("E7")), 0.25, 0.6)
    hi = hi * np.exp(-np.arange(len(hi)) / SR * 8)
    return at([(0, inst_square(mtof(nm("B6")), 0.06, 0.6)), (0.06, hi)]) * 0.45
@sfx
def buy(): return echo(at([(0, coin()), (0.09, tone(1568, 0.15, "sine", 18) * 0.4)]), 0.08, 0.25, 2)
@sfx
def equip():
    return at([(0, noise(0.12, 2000, None, 25) * 0.4), (0.02, tone(sweep(900, 1500, 0.08), 0.08, "square", 25) * 0.3), (0.08, tone(2600, 0.12, "sine", 30) * 0.35)])
@sfx
def heal(): return echo(notes(["C5", "E5", "G5", "C6", "E6"], 0.07, inst_bell, 0.5, 0.6), 0.09, 0.35)
@sfx
def level_up():
    a = notes(["C5", "E5", "G5", "C6"], 0.08, inst_square, 0.08, 0.6)
    b = notes(["D5", "F#5", "A5", "D6"], 0.08, inst_square, 0.08, 0.6)
    c = inst_square(mtof(nm("E6")), 0.5, 0.65) + inst_square(mtof(nm("G#5")), 0.5, 0.4)
    return echo(at([(0, a), (0.34, b), (0.68, c), (0.68, inst_bell(mtof(nm("E7")), 0.6, 0.4))]), 0.12, 0.3) * 0.7
@sfx
def quest_accept():
    return echo(at([(0, inst_square(mtof(nm("G5")), 0.09, 0.6)), (0.09, inst_square(mtof(nm("C6")), 0.09, 0.6)), (0.18, inst_square(mtof(nm("E6")), 0.25, 0.6))]), 0.1, 0.3) * 0.6
@sfx
def quest_ready():
    return echo(at([(0, inst_bell(mtof(nm("E6")), 0.3, 0.6)), (0.12, inst_bell(mtof(nm("G6")), 0.3, 0.6)), (0.24, inst_bell(mtof(nm("C7")), 0.8, 0.7))]), 0.12, 0.35) * 0.8
@sfx
def quest_claim():
    a = at([(i * 0.1, inst_square(mtof(nm(n)), 0.1, 0.55)) for i, n in enumerate(["C6", "G5", "C6", "E6"])])
    return echo(at([(0, a), (0.42, inst_square(mtof(nm("G6")), 0.45, 0.6) + inst_square(mtof(nm("C6")), 0.45, 0.4)), (0.42, coin())]), 0.11, 0.3) * 0.65
@sfx
def item_get(): return echo(at([(0, inst_bell(mtof(nm("A6")), 0.2, 0.5)), (0.07, inst_bell(mtof(nm("E7")), 0.5, 0.5))]), 0.09, 0.3) * 0.8
@sfx
def fragment():
    shimmer = sum(inst_bell(mtof(nm(n)), 1.4, 0.35) for n in ["C6", "G6", "E7"])
    return echo(at([(0, tone(sweep(200, 1600, 0.6), 0.6, "sine", 2) * 0.3), (0.45, shimmer)]), 0.15, 0.4)
@sfx
def map_enter(): return noise(0.35, 300, 2500, 6) * np.sin(np.linspace(0, np.pi, int(0.35 * SR))) * 0.4
@sfx
def encounter():
    swish = tone(sweep(300, 2400, 0.45, 1.5), 0.45, "saw", 1.5) * 0.25 + noise(0.45, 1500, None, 3) * 0.2
    return at([(0, swish), (0.4, drum_crash(0.6) * 0.7), (0.4, drum_kick(0.9))])
@sfx
def step(): return noise(0.05, 200, 1200, 70) * 0.25

# --- combate ---
@sfx
def swing(): return noise(0.18, 600, 4000, 6) * np.sin(np.linspace(0, np.pi, int(0.18 * SR))) * 0.6
@sfx
def hit(): return at([(0, drum_kick(0.8) * 0.8), (0, noise(0.12, 800, 6000, 30) * 0.7), (0, tone(sweep(400, 120, 0.1), 0.1, "square", 25) * 0.25)])
@sfx
def hit_crit(): return at([(0, hit() * 1.1), (0.04, noise(0.3, 1500, None, 12) * 0.4), (0, tone(sweep(1400, 300, 0.25), 0.25, "square", 10) * 0.25)])
@sfx
def hurt(): return at([(0, drum_kick(0.9) * 0.7), (0, tone(sweep(300, 90, 0.18), 0.18, "square", 12) * 0.35), (0, noise(0.1, 500, 3000, 30) * 0.5)])
@sfx
def dodge(): return at([(0, tone(sweep(1200, 2400, 0.12), 0.12, "sine", 20) * 0.25), (0, noise(0.15, 2500, None, 15) * 0.25)])
@sfx
def magic_cast(): return echo(at([(i * 0.04, tone(1200 + i * 220, 0.12, "sine", 20) * 0.35) for i in range(6)]), 0.07, 0.35)
@sfx
def fire_cast(): return at([(0, noise(0.45, 300, 3000, 4) * 0.45), (0, tone(sweep(150, 400, 0.4), 0.45, "saw", 4) * 0.2)])
@sfx
def magic_hit(): return echo(at([(0, tone(sweep(2000, 400, 0.25), 0.25, "sine", 8) * 0.5), (0, noise(0.2, 2000, None, 15) * 0.3), (0, drum_kick(0.5) * 0.5)]), 0.08, 0.3, 3)
@sfx
def fire_hit(): return at([(0, noise(0.5, 150, 2500, 5) * 0.7), (0, drum_kick(0.9) * 0.8), (0.05, noise(0.3, 1000, 5000, 9) * 0.3)])
@sfx
def poison(): return at([(i * 0.07, tone(sweep(300 + i * 60, 180, 0.08), 0.08, "sine", 25) * 0.45) for i in range(5)])
@sfx
def curse(): return echo(tone(sweep(600, 150, 0.6, 1), 0.6, "tri", 3) * 0.4 + tone(sweep(615, 155, 0.6, 1), 0.6, "tri", 3) * 0.3, 0.13, 0.4)
@sfx
def buff(): return echo(at([(i * 0.06, tone(500 * 2 ** (i / 4), 0.14, "square", 25) * 0.25) for i in range(6)]), 0.08, 0.3)
@sfx
def debuff(): return echo(at([(i * 0.06, tone(900 * 2 ** (-i / 4), 0.14, "square", 25) * 0.25) for i in range(6)]), 0.08, 0.3)
@sfx
def stun(): return at([(i * 0.09, tone(2200 if i % 2 == 0 else 1650, 0.08, "sine", 30) * 0.35) for i in range(6)])
@sfx
def shield(): return echo(at([(0, tone(sweep(400, 900, 0.2), 0.3, "tri", 6) * 0.5), (0.05, inst_bell(mtof(nm("A5")), 0.5, 0.4))]), 0.1, 0.3)
@sfx
def mana(): return echo(at([(i * 0.06, inst_bell(mtof(nm(n)), 0.3, 0.4)) for i, n in enumerate(["E6", "B6", "E7"])]), 0.09, 0.3)
@sfx
def enemy_die(): return at([(0, noise(0.6, 200, 3000, 5) * 0.5), (0, tone(sweep(700, 60, 0.6, 0.6), 0.6, "square", 4) * 0.25)])
@sfx
def flee(): return at([(i * 0.06, noise(0.08, 400, 2000, 40) * 0.5) for i in range(5)] + [(0.3, tone(sweep(400, 1600, 0.2), 0.2, "sine", 10) * 0.3)])
@sfx
def potion(): return at([(0, tone(sweep(300, 700, 0.15, 0.5), 0.15, "sine", 10) * 0.4), (0.15, heal() * 0.8)])

@sfx
def ulti():
    """Carga de la ulti: subida con acorde."""
    rise = tone(sweep(200, 1600, 0.6, 1.5), 0.6, "saw", 1.2) * 0.25
    chord = sum(inst_bell(mtof(nm(n)), 0.8, 0.4) for n in ["C6", "E6", "G6"])
    return echo(at([(0, rise), (0, noise(0.6, 1500, None, 2) * 0.15), (0.55, chord), (0.55, drum_kick(0.9))]), 0.12, 0.3)
@sfx
def awakening():
    """Moco se vuelve luz: acorde mayor que crece y brilla."""
    notes_ = ["E5", "G#5", "B5", "E6", "G#6", "B6"]
    parts = [(i * 0.12, inst_bell(mtof(nm(n)), 2.0, 0.45)) for i, n in enumerate(notes_)]
    pad_ = sum(inst_choir(mtof(nm(n)), 2.2, 0.6) for n in ["E4", "B4", "G#5"])
    return echo(at(parts + [(0, pad_ * 0.8), (0, tone(sweep(300, 2400, 1.5, 1.2), 1.5, "sine", 0.8) * 0.2)]), 0.18, 0.4)
@sfx
def excalibur_charge():
    swell = sum(inst_choir(mtof(nm(n)), 1.8, 0.7) for n in ["E4", "B4", "E5", "G#5"])
    rise = tone(sweep(150, 1200, 1.8, 1.4), 1.8, "saw", 0.6) * 0.18
    return echo(at([(0, swell * 0.7), (0, rise), (0, noise(1.8, 2000, None, 0.8) * 0.08)]), 0.2, 0.35)
@sfx
def excalibur_slash():
    boom = at([(0, drum_kick(1.0) * 1.2), (0, drum_timpani(1.0) * 0.7)])
    whoosh = noise(0.5, 400, 6000, 4) * 0.6
    ring = sum(inst_bell(mtof(nm(n)), 1.6, 0.4) for n in ["E5", "B5", "E6"])
    return echo(at([(0, whoosh), (0.15, boom), (0.15, drum_crash(1.0) * 0.8), (0.2, ring)]), 0.16, 0.35)

# --- cinemáticas de las ultis ---
@sfx
def cutin():
    """El cut-in de los ojos: latigazo de aire y un "shing" metálico."""
    whoosh = noise(0.35, 800, 7000, 7) * np.sin(np.linspace(0, np.pi, int(0.35 * SR))) * 0.7
    shing = at([(0, inst_bell(mtof(nm("E6")), 0.9, 0.45)), (0, inst_bell(mtof(nm("B6")), 0.9, 0.45)), (0, tone(sweep(3000, 5200, 0.25), 0.4, "sine", 6) * 0.2)])
    return echo(at([(0, whoosh), (0.12, shing), (0.12, drum_kick(0.6) * 0.5)]), 0.11, 0.3, 3)
@sfx
def ulti_charge():
    """Carga larga y grave: el aire se junta alrededor del héroe."""
    rise = tone(sweep(70, 420, 1.6, 1.6), 1.6, "saw", 0.5) * 0.2
    swell = at([(0, inst_choir(mtof(nm(n)), 1.6, 0.6)) for n in ["A3", "E4", "A4", "C5"]])
    return at([(0, rise), (0, swell * 0.55), (0, noise(1.6, 300, 3000, 0.6) * 0.15)])
@sfx
def meteor_fall():
    """La estrella cae: rugido de fuego que baja."""
    roar = noise(1.1, 120, 2500, 1.2) * np.linspace(0.3, 1.0, int(1.1 * SR)) * 0.7
    whistle = tone(sweep(1800, 300, 1.1, 1.2), 1.1, "sine", 1.0) * 0.25
    return at([(0, roar), (0, whistle)])
@sfx
def explosion_big():
    boom = at([(0, drum_kick(1.0) * 1.3), (0, drum_timpani(1.0, 55) * 0.9), (0.02, drum_crash(1.0) * 0.7)])
    body = noise(1.4, 60, 1800, 2.2) * 0.9
    return echo(at([(0, boom), (0, body), (0.1, noise(0.8, 1200, 6000, 4) * 0.3)]), 0.18, 0.3, 3)

@sfx
def anvil_slam():
    """El escudo torre se clava: yunque, bombo y polvo."""
    clang = at([(0, drum_anvil(1.0) * 0.9), (0.03, drum_anvil(0.8) * 0.4)])
    return echo(at([(0, drum_kick(1.0) * 1.2), (0, clang), (0, noise(0.6, 100, 1500, 4) * 0.6), (0.02, drum_crash(0.7) * 0.4)]), 0.14, 0.3, 3)
@sfx
def star_hit():
    """Una estrella que pega: destello de campanitas y golpe."""
    sparkle = at([(i * 0.03, inst_bell(mtof(nm(n)), 0.5, 0.35)) for i, n in enumerate(["E6", "G#6", "B6", "E7"])])
    return echo(at([(0, drum_kick(0.8) * 0.8), (0, noise(0.3, 1500, None, 10) * 0.35), (0, sparkle)]), 0.09, 0.3, 3)
@sfx
def blade_cut():
    """Tajo rapidísimo: silbido agudo y corte."""
    return at([(0, noise(0.12, 3000, None, 25) * 0.6), (0, tone(sweep(5000, 1800, 0.1), 0.12, "sine", 20) * 0.3), (0.02, drum_kick(0.4) * 0.3)])

@sfx
def thunder():
    """Rayo: chasquido seco y trueno que rueda."""
    crack = noise(0.08, 2000, None, 40) * 1.0
    roll = noise(1.5, 40, 900, 2.0) * 0.8
    return at([(0, crack), (0.02, drum_kick(1.0) * 0.8), (0.05, roll)])
@sfx
def drain():
    """La sombra chupa la vida: remolino grave que sube."""
    a = tone(sweep(90, 320, 1.2, 1.5), 1.2, "saw", 1.0) * 0.25
    b = tone(sweep(95, 330, 1.2, 1.5), 1.2, "saw", 1.0) * 0.2
    return echo(at([(0, a + b), (0, noise(1.2, 200, 1500, 1.5) * 0.25)]), 0.12, 0.35, 3)

@sfx
def time_stop():
    """El tiempo se detiene: barrido que baja y una campana que queda sonando."""
    down = tone(sweep(1600, 120, 0.6, 0.6), 0.6, "sine", 3) * 0.4
    bell = at([(0, inst_bell(mtof(nm("A5")), 1.6, 0.5)), (0, inst_bell(mtof(nm("E6")), 1.6, 0.3))])
    return echo(at([(0, down), (0.25, bell), (0, noise(0.5, 2000, None, 6) * 0.2)]), 0.2, 0.4, 4)
@sfx
def divine():
    """Coro que se abre: para las apariciones grandes de luz."""
    ch = at([(0, inst_choir(mtof(nm(n)), 2.0, 0.7)) for n in ["D4", "A4", "D5", "F#5", "A5"]])
    return echo(at([(0, ch * 0.8), (0, noise(2.0, 3000, None, 1.0) * 0.06)]), 0.22, 0.35, 3)

def build():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in SFX.items():
        x = fn()
        x = x / (np.max(np.abs(x)) + 1e-9) * min(0.9, np.max(np.abs(x)) * 1.6 + 0.2)
        fade = min(len(x), int(0.01 * SR)); x[-fade:] *= np.linspace(1, 0, fade)
        write_wav(os.path.join(OUT, name + ".wav"), x)
    print(len(SFX), "efectos")

if __name__ == "__main__":
    build()
