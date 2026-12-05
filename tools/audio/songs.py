"""Temas originales de Linaje Roto, estilo Super Nintendo. Cada función arma un Song.
Ejecutar: python3 songs.py [nombre ...] -> genera assets/audio/music/<nombre>.ogg"""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from synth import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "music")
if os.environ.get("AUDIO_OUT"):
    OUT = os.environ["AUDIO_OUT"]

def bars(n):
    return n * 4.0

def mel(text, bar, vel=0.8, transpose=0):
    return seq(text, start=bars(bar), vel=vel, transpose=transpose)

# ------------------------------------------------------------------ título
def song_title():
    # Re menor, épico y melancólico: arpa, flauta, cuerdas, metales y timbales
    s = Song(84, bars(28))
    intro = ["Dm", "Bb", "Gm", "A"]
    A = ["Dm", "Bb", "F", "C", "Gm", "Dm", "Bb", "A"]
    B = ["Bb", "C", "Am", "Dm", "Gm", "C", "F", "A"]
    form = intro + A + B + A
    s.add("harp", arp(form, [0, 1, 2, 3, 2, 1, 3, 4], step=0.5, vel=0.55, octave=1), vol=0.9, pan=-0.35, echo=0.5)
    s.add("strings", pad(intro, vel=0.4, octave=1) + pad(A + B + A, start=bars(4), vel=0.5, octave=1), vol=0.8, pan=0.3, echo=0.4)
    s.add("bass", bass_line(form, [(0, 2, "R"), (2, 2, "5")], vel=0.7), vol=0.8)
    melA = ("D5:1.5 E5:.5 F5:1 A5:1  G5:1.5 F5:.5 D5:2  C5:1 F5:1 A5:1.5 G5:.5  G5:3 E5:1 "
            "D5:1.5 E5:.5 F5:1 G5:1  A5:1.5 G5:.5 F5:1 D5:1  F5:1 E5:.5 D5:.5 E5:1 F5:1  E5:3 C#5:1")
    melB = ("F5:1 D5:.5 F5:.5 Bb5:2  A5:1 G5:.5 F5:.5 G5:2  E5:1 C5:.5 E5:.5 A5:1.5 G5:.5  F5:3 r:1 "
            "G5:1 Bb5:1 A5:1 G5:1  E5:1.5 F5:.5 G5:2  A5:1.5 G5:.5 F5:1 E5:1  E5:2 C#5:1 A4:1")
    s.add("flute", mel(melA, 4), vol=1.0, pan=0.1, echo=0.45)
    s.add("brass", mel(melB, 12, vel=0.75, transpose=-12), vol=0.9, pan=-0.1, echo=0.35)
    s.add("strings", mel(melB, 12, vel=0.5), vol=0.5, pan=0.2, echo=0.4)
    s.add("flute", mel(melA, 20), vol=0.9, pan=0.1, echo=0.45)
    s.add("oboe", mel(melA, 20, vel=0.6, transpose=-12), vol=0.7, pan=-0.2, echo=0.4)
    tim = []
    for b in range(4):
        tim += [(bars(b), 1, "m", 0.7), (bars(b) + 3, 0.5, "m", 0.45), (bars(b) + 3.5, 0.5, "m", 0.55)]
    for b in range(12, 20):
        tim += [(bars(b), 1, "m", 0.6), (bars(b) + 2, 1, "M", 0.45)]
    tim += [(bars(12), 1, "c", 0.5), (bars(20), 1, "c", 0.4)]
    s.add("drums", tim, vol=0.8, echo=0.2)
    return s

# ------------------------------------------------------------------ intro (historia)
def song_intro():
    s = Song(72, bars(16))
    A = ["Am", "F", "C", "G", "Am", "F", "Dm", "E"]
    B = ["F", "G", "Em", "Am", "Dm", "G", "C", "E"]
    form = A + B
    s.add("harp", arp(form, [0, 2, 3, 2, 1, 2, 3, 2], step=0.5, vel=0.5), vol=0.85, pan=-0.3, echo=0.55)
    s.add("pad", pad(form, vel=0.45), vol=0.7, pan=0.25, echo=0.5)
    s.add("bass", bass_line(form, [(0, 3.8, "R")], vel=0.55), vol=0.7)
    s.add("oboe", mel("E5:2 C5:1 B4:1  A4:2 C5:1 D5:1  E5:1.5 D5:.5 C5:1 E5:1  D5:4 "
                      "E5:2 A5:1 G5:1  F5:1.5 E5:.5 D5:1 C5:1  D5:1 F5:1 A5:1 G5:1  E5:3 r:1", 0, vel=0.7), vol=0.95, pan=0.1, echo=0.5)
    s.add("flute", mel("C6:1.5 A5:.5 F5:2  D6:1.5 B5:.5 G5:2  E6:1 D6:1 B5:1 G5:1  A5:3 r:1 "
                       "F5:1 A5:1 D6:1.5 C6:.5  B5:1 G5:1 D5:2  E5:1 G5:1 C6:1 E6:1  B5:3 G#5:1", 8, vel=0.7), vol=0.9, pan=0.1, echo=0.55)
    s.add("bell", [(bars(b), 2, n, 0.35) for b, n in [(8, 84), (10, 83), (12, 81), (14, 83)]], vol=0.7, pan=0.5, echo=0.6)
    return s

# ------------------------------------------------------------------ Raíz Baja (pueblo)
def song_town():
    s = Song(112, bars(24), swing=0.06)
    A = ["G", "C", "G", "D", "G", "C", "Am", "G"]
    B = ["Em", "C", "G", "D", "Em", "C", "Am7", "D7"]
    form = A + B + A
    melA = ("B4:.5 D5:.5 G5:1 F#5:.5 G5:.5 A5:1  G5:.5 E5:.5 C5:1 E5:1 G5:1  D5:.5 B4:.5 D5:.5 G5:.5 B5:1 A5:1  "
            "A5:1.5 G5:.5 F#5:1 D5:1  B4:.5 D5:.5 G5:1 F#5:.5 G5:.5 A5:1  B5:.5 C6:.5 B5:.5 A5:.5 G5:1 E5:1  "
            "C5:1 E5:1 D5:.5 F#5:.5 A5:1  G5:3 r:1")
    melB = ("B5:1.5 A5:.5 G5:1 E5:1  E5:1 G5:1 C6:2  B5:1.5 A5:.5 G5:1 D5:1  A5:1 F#5:1 D5:2  "
            "E5:1 G5:.5 A5:.5 B5:1 E6:1  D6:1 C6:1 B5:1 G5:1  A5:1 G5:1 E5:1 C5:1  D5:1 F#5:1 A5:1 C6:1")
    # en Am|G la segunda mitad del compás 7 pasa a D
    chords = form[:]
    s.add("flute", mel(melA, 0), vol=1.0, pan=0.15, echo=0.35)
    s.add("oboe", mel(melB, 8, vel=0.75), vol=1.0, pan=-0.1, echo=0.35)
    s.add("flute", mel(melA, 16), vol=0.9, pan=0.15, echo=0.35)
    s.add("oboe", mel(melA, 16, vel=0.5, transpose=-12), vol=0.7, pan=-0.2, echo=0.3)
    s.add("bass", bass_line(chords, [(0, 1, "R"), (1, 0.5, "5"), (2, 1, "5"), (3, 0.5, "8"), (3.5, 0.5, "5")], vel=0.7), vol=0.85)
    s.add("guitar", stabs(chords, [1, 2.5, 3], vel=0.45, dur=0.3), vol=0.8, pan=-0.4, echo=0.25)
    s.add("pizz", arp(chords, [0, None, 2, None, 1, None, 2, 3], step=0.5, vel=0.5, octave=1), vol=0.8, pan=0.45, echo=0.3)
    s.add("strings", pad(B, start=bars(8), vel=0.35), vol=0.6, pan=0.2, echo=0.4)
    s.add("drums", drums({"x": "x.x.x.x.", "w": "..x...x.", "k": "x...x..."}, 24, step=0.5, vel=0.6), vol=0.7, echo=0.15)
    return s

# ------------------------------------------------------------------ Bosque Susurrante
def song_forest():
    s = Song(96, bars(24))
    A = ["Em", "D", "C", "D", "Em", "D", "C", "B7"]
    B = ["Am", "Em", "Am", "B", "C", "G", "Am", "B7"]
    form = A + B + A
    melA = ("E5:1 F#5:.5 G5:.5 B5:2  A5:1 G5:.5 F#5:.5 D5:2  E5:1 G5:1 C6:1 B5:.5 A5:.5  F#5:3 r:1  "
            "G5:1 A5:.5 B5:.5 E6:1.5 D6:.5  D6:1 A5:1 F#5:1 A5:1  G5:1.5 F#5:.5 E5:1 G5:1  F#5:3 D#5:1")
    melB = ("C5:1 E5:1 A5:2  G5:1 F#5:.5 E5:.5 B4:2  C5:1 E5:1 A5:1 B5:1  B5:3 F#5:1  "
            "G5:1 E5:1 C5:1 E5:1  D5:1 G5:1 B5:2  A5:1 G5:1 E5:1 C5:1  D#5:2 F#5:2")
    s.add("harp", arp(form, [0, 1, 2, 4, 3, 4, 2, 1], step=0.25 * 2, vel=0.5, octave=1), vol=0.9, pan=-0.35, echo=0.5)
    s.add("harp", arp(form, [None, None, None, 5, None, None, 4, None], step=0.5, vel=0.35, octave=1), vol=0.7, pan=0.4, echo=0.6)
    s.add("flute", mel(melA, 0, vel=0.75), vol=1.0, pan=0.1, echo=0.5)
    s.add("clarinet", mel(melB, 8, vel=0.75), vol=1.0, pan=-0.1, echo=0.45)
    s.add("flute", mel(melA, 16, vel=0.75), vol=0.9, pan=0.1, echo=0.5)
    s.add("pad", pad(form, vel=0.35, octave=0), vol=0.7, pan=0.2, echo=0.5)
    s.add("bass", bass_line(form, [(0, 1.5, "R"), (1.5, 1.5, "5"), (3, 1, "8")], vel=0.65), vol=0.8)
    s.add("drums", drums({"T": "x.......", "t": "......x.", "x": "..x...x.", "k": "x..."}, 24, step=0.5, vel=0.45) , vol=0.7, echo=0.35)
    return s

# ------------------------------------------------------------------ Pantano Lodazal
def song_swamp():
    s = Song(78, bars(16), swing=0.17)
    A = ["Cm", "Cm", "Ab", "G7", "Cm", "Fm", "Ab", "Cm"]
    B = ["Fm", "Cm", "Fm", "G7", "Ab", "Eb", "Fm", "G7"]
    form = A + B
    melA = ("G4:1 C5:.5 Eb5:.5 D5:1 C5:1  Eb5:.5 F5:.5 G5:1 F5:.5 Eb5:.5 D5:1  C5:1.5 Eb5:.5 Ab5:1 G5:1  F5:1 D5:1 B4:2  "
            "G4:1 C5:.5 Eb5:.5 G5:1 Ab5:1  G5:.5 F5:.5 Eb5:1 C5:1 Ab4:1  Eb5:1 C5:1 D5:1 B4:1  C5:3 r:1")
    melB = ("Ab5:1 G5:.5 F5:.5 C5:2  Eb5:1 D5:.5 C5:.5 G4:2  F5:1 Ab5:1 C6:1 Bb5:.5 Ab5:.5  G5:2 F5:1 D5:1  "
            "C5:1 Eb5:1 Ab5:1 G5:1  G5:1.5 F5:.5 Eb5:1 Bb4:1  Ab4:1 C5:1 F5:1 Eb5:1  D5:1 F5:1 G5:1 B4:1")
    s.add("clarinet", mel(melA, 0, vel=0.75, transpose=-12), vol=1.1, pan=0.1, echo=0.4)
    s.add("marimba", mel(melB, 8, vel=0.7), vol=0.9, pan=0.3, echo=0.45)
    s.add("clarinet", mel(melB, 8, vel=0.55, transpose=-12), vol=0.8, pan=-0.2, echo=0.4)
    s.add("marimba", arp(form, [0, 2, 1, 2, 3, 2, 1, 2], step=0.5, vel=0.4, octave=0), vol=0.75, pan=-0.4, echo=0.35)
    s.add("synbass", bass_line(form, [(0, 0.9, "R"), (1, 0.9, "5"), (2, 0.9, "8"), (3, 0.9, "5")], vel=0.65), vol=0.85)
    s.add("choir", pad(form, vel=0.3, octave=1), vol=0.6, pan=0.25, echo=0.5)
    s.add("drums", drums({"w": "..x...x.", "x": "xxxxxxxx", "k": "x...x...", "t": ".......x"}, 16, step=0.5, vel=0.5), vol=0.7, echo=0.25)
    return s

# ------------------------------------------------------------------ combate
def song_battle():
    s = Song(152, bars(34))
    intro = ["Am", "E"]
    A = ["Am", "F", "G", "Am", "Am", "F", "G", "E"]
    B = ["Dm", "Am", "Dm", "E", "F", "G", "Am", "E"]
    form = intro + A + B + A + B
    melA = ("A4:.5 C5:.5 E5:1 D5:.5 C5:.5 E5:1  F5:1.5 E5:.5 C5:1 A4:1  B4:.5 D5:.5 G5:1 F5:.5 E5:.5 D5:1  E5:3 r:1  "
            "A5:.5 G5:.5 E5:1 C5:.5 D5:.5 E5:1  F5:.5 G5:.5 A5:1 C6:1 A5:1  B5:1.5 A5:.5 G5:1 D5:1  E5:2 G#5:1 B5:1")
    melB = ("D5:1 F5:.5 A5:.5 D6:2  C6:1 B5:.5 A5:.5 E5:2  F5:1 A5:.5 D6:.5 F6:1.5 E6:.5  E6:2 D6:1 B5:1  "
            "C6:1 A5:1 F5:1 A5:1  B5:1 G5:1 D5:1 G5:1  A5:1.5 B5:.5 C6:1 E6:1  B5:2 G#5:1 E5:1")
    s.add("brass", mel(melA, 2, vel=0.8, transpose=-12) + mel(melA, 18, vel=0.8), vol=1.0, pan=0.1, echo=0.25)
    s.add("pulse", mel(melA, 18, vel=0.45, transpose=-12), vol=0.6, pan=-0.3, echo=0.2)
    s.add("strings", mel(melB, 10, vel=0.7, transpose=-12) + mel(melB, 26, vel=0.7, transpose=-12), vol=1.0, pan=-0.1, echo=0.3)
    s.add("pulse", mel(melB, 10, vel=0.4) + mel(melB, 26, vel=0.4), vol=0.6, pan=0.35, echo=0.25)
    s.add("synbass", bass_line(form, [(i * 0.5, 0.45, "8" if i in (3, 7) else "R") for i in range(8)], vel=0.75), vol=0.72)
    s.add("strings", stabs(form, [0.5, 1.5, 2.5, 3.5], vel=0.35, dur=0.25), vol=0.6, pan=0.4, echo=0.2)
    pat = {"k": "x.....x.x.......", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."}
    fill = {"k": "x.....x.x.......", "s": "....x.....x.xxxx", "h": "x.x.x.x.x.x....."}
    ev = drums({"T": "x...x...x.x.xxxx", "c": "................"}, 2, vel=0.7)
    for b in range(2, 34):
        ev += drums(fill if b % 8 == 1 else pat, 1, start=bars(b), vel=0.75)
    ev += [(bars(b), 1, "c", 0.6) for b in (2, 10, 18, 26)]
    s.add("drums", ev, vol=0.85, echo=0.15)
    return s, bars(2)

# ------------------------------------------------------------------ jefe
def song_boss():
    s = Song(164, bars(34))
    intro = ["Em", "B7"]
    A = ["Em", "C", "Am", "B7", "Em", "C", "Am6", "B7"]
    B = ["C", "D", "Bm", "Em", "C", "D", "B7", "B7"]
    form = intro + A + B + A + B
    melA = ("E5:.5 F#5:.5 G5:1 B5:1 G5:1  E6:1.5 D6:.5 C6:1 G5:1  A5:.5 B5:.5 C6:1 E6:1 C6:1  B5:2 A5:1 F#5:1  "
            "G5:.5 A5:.5 B5:1 E6:1 B5:1  C6:1 E6:1 G6:1 E6:1  F#5:1 A5:1 C6:1 E6:1  D#6:2 B5:1 F#5:1")
    melB = ("G5:1.5 E5:.5 G5:1 C6:1  F#5:1.5 D5:.5 F#5:1 A5:1  B5:2 D6:1 F#6:1  E6:3 r:1  "
            "E6:1 D6:1 C6:1 G5:1  A5:1 F#5:1 D6:1 A5:1  B5:1 C6:1 D#6:1 F#6:1  B5:2 r:2")
    s.add("organ", [(i * 1.0, 0.9, n, 0.6) for i, n in enumerate([64, 63, 64, 66, 67, 66, 63, 59])], vol=0.9, echo=0.3)
    s.add("organ", mel(melA, 2, vel=0.7, transpose=-12) + mel(melA, 18, vel=0.7, transpose=-12), vol=1.0, pan=-0.15, echo=0.3)
    s.add("brass", mel(melA, 18, vel=0.6, transpose=-12), vol=0.7, pan=0.2, echo=0.25)
    s.add("brass", mel(melB, 10, vel=0.8, transpose=-12) + mel(melB, 26, vel=0.8, transpose=-12), vol=1.0, pan=0.1, echo=0.3)
    s.add("choir", pad(B, start=bars(10), vel=0.45) + pad(B, start=bars(26), vel=0.45), vol=0.8, pan=-0.2, echo=0.45)
    s.add("strings", stabs(form, [0, 0.75, 1.5, 2.5, 3.25], vel=0.35, dur=0.22, octave=0), vol=0.6, pan=0.35, echo=0.2)
    s.add("synbass", bass_line(form, [(i * 0.5, 0.45, ["R", "R", "8", "R", "R", "5", "8", "5"][i]) for i in range(8)], vel=0.8), vol=0.95)
    pat = {"k": "x..x..x.x.x.....", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."}
    fill = {"k": "x..x..x.x.......", "s": "....x.......x...", "T": "........x.x.xx..", "t": "............xxxx"}
    ev = [(bars(0) + i, 1, "m" if i % 2 == 0 else "M", 0.7) for i in range(8)]
    for b in range(2, 34):
        ev += drums(fill if b % 8 == 1 else pat, 1, start=bars(b), vel=0.8)
        if b % 2 == 0:
            ev.append((bars(b), 1, "m", 0.55))
    ev += [(bars(b), 1, "c", 0.6) for b in (2, 10, 18, 26)]
    s.add("drums", ev, vol=0.85, echo=0.15)
    return s, bars(2)

# ------------------------------------------------------------------ victoria / derrota (sin repetición)
def song_victory():
    s = Song(132, bars(5))
    s.add("brass", mel("G4:.5 C5:.5 E5:.5 G5:.5 C6!:2  B5:.5 A5:.5 G5:.5 A5:.5 F5:1 A5:1  G5:.5 F5:.5 E5:.5 F5:.5 D5:1 G5:1  C6!:4", 0, vel=0.85, transpose=-12), vol=1.0, echo=0.35)
    s.add("pulse", mel("G4:.5 C5:.5 E5:.5 G5:.5 C6!:2  B5:.5 A5:.5 G5:.5 A5:.5 F5:1 A5:1  G5:.5 F5:.5 E5:.5 F5:.5 D5:1 G5:1  C6!:4", 0, vel=0.45), vol=0.6, pan=0.3, echo=0.3)
    s.add("strings", pad(["C", "F", "G", "C"], vel=0.5), vol=0.8, pan=-0.3, echo=0.4)
    s.add("harp", arp(["C"], [0, 1, 2, 3, 4, 5, 6, 7], step=0.25, start=bars(3), vel=0.5), vol=0.9, pan=0.4, echo=0.5)
    s.add("bass", bass_line(["C", "F", "G", "C"], [(0, 2, "R"), (2, 2, "5")], vel=0.75), vol=0.8)
    ev = [(0, 1, "m", 0.6), (bars(1) + 2, 1, "m", 0.5), (bars(2) + 2, 1, "M", 0.5)]
    ev += [(bars(3) + i * 0.125, 0.1, "m", 0.3 + i * 0.03) for i in range(8)] + [(bars(3) + 1, 1, "M", 0.8), (bars(3) + 1, 1, "c", 0.6)]
    s.add("drums", ev, vol=0.85, echo=0.25)
    return s

def song_defeat():
    s = Song(66, bars(5))
    s.add("oboe", mel("E5:2 D5:1 C5:1  C5:2 A4:2  D5:1.5 C5:.5 B4:1 A4:1  G#4:4  A4:4", 0, vel=0.7), vol=1.0, echo=0.5)
    s.add("strings", pad(["Am", "F", "Dm6", "E", "Am"], vel=0.45, octave=0), vol=0.85, pan=-0.2, echo=0.5)
    s.add("bass", bass_line(["Am", "F", "Dm", "E", "Am"], [(0, 3.8, "R")], vel=0.5), vol=0.7)
    s.add("harp", arp(["Am"], [0, 1, 2, 3, 4], step=0.5, start=bars(4), vel=0.4), vol=0.8, pan=0.3, echo=0.6)
    return s

# ------------------------------------------------------------------ Paso del Cuervo (vals de montaña, 3/4)
def song_paso():
    s = Song(116, 3 * 24)
    A = ["D", "G", "D", "A", "Bm", "G", "A7", "D"]
    B = ["Bm", "F#m", "G", "D", "Em", "A", "Bm", "A7"]
    form = A + B + A
    melA = ("A4:1 D5:1 F#5:1  G5:1.5 F#5:.5 E5:1  F#5:1 A5:1 D6:1  C#6:2 A5:1  "
            "B5:1.5 A5:.5 F#5:1  G5:1 B5:1 D6:1  E5:1.5 G5:.5 C#5:1  D5:3")
    melB = ("D5:1 F#5:1 B5:1  C#6:1.5 B5:.5 A5:1  B5:1 G5:1 D5:1  F#5:2 A5:1  "
            "G5:1 B5:1 E6:1  C#6:2 E5:1  D6:1 B5:1 F#5:1  E5:1 G5:1 C#6:1")
    s.add("flute", seq(melA, 0, 0.75), vol=1.0, pan=0.1, echo=0.45)
    s.add("oboe", seq(melB, 24, 0.7), vol=1.0, pan=-0.15, echo=0.4)
    s.add("flute", seq(melA, 48, 0.75), vol=0.9, pan=0.1, echo=0.45)
    s.add("clarinet", seq(melA, 48, 0.5, transpose=-12), vol=0.7, pan=-0.25, echo=0.4)
    s.add("bass", bass_line(form, [(0, 1, "R"), (1.5, 0.5, "5")], beats_per_chord=3, vel=0.7), vol=0.8)
    s.add("guitar", stabs(form, [1, 2], beats_per_chord=3, vel=0.4, dur=0.3), vol=0.75, pan=-0.4, echo=0.3)
    s.add("harp", arp(form, [0, 1, 2, 3, 2, 1], step=0.5, beats_per_chord=3, vel=0.4, octave=1), vol=0.7, pan=0.45, echo=0.5)
    s.add("strings", pad(B, beats_per_chord=3, start=24, vel=0.35), vol=0.6, pan=0.25, echo=0.45)
    ev = []
    for bar in range(24):
        ev += [(bar * 3, 0.1, "x", 0.5), (bar * 3 + 1, 0.1, "x", 0.4), (bar * 3 + 2, 0.1, "x", 0.4)]
        if bar % 4 == 0:
            ev.append((bar * 3, 0.1, "k", 0.45))
    s.add("drums", ev, vol=0.7, echo=0.2)
    s.add("bell", [(b * 3, 2, n, 0.3) for b, n in [(0, 86), (8, 83), (16, 86), (24, 81), (32, 78), (40, 81), (48, 86), (56, 83), (64, 86)]], vol=0.6, pan=0.5, echo=0.6)
    return s

# ------------------------------------------------------------------ Minas de Hierroviejo (oscuro, metálico)
def song_mines():
    s = Song(100, bars(26))
    intro = ["Em", "F"]
    A = ["Em", "F", "Em", "D", "Em", "F", "G", "F"]
    B = ["Am", "G", "F", "Em", "Am", "G", "F", "B"]
    form = intro + A + B + A
    melA = ("E4:1.5 F4:.5 G4:1 B4:1  A4:1.5 G4:.5 F4:2  E4:1 G4:1 B4:1 E5:1  D5:2 A4:2  "
            "E5:1.5 D5:.5 B4:1 G4:1  A4:1 C5:1 F5:2  D5:1.5 C5:.5 B4:1 G4:1  A4:3 r:1")
    melB = ("C5:1 E5:1 A5:2  B4:1 D5:1 G5:2  A5:1 G5:1 F5:1 C5:1  B4:3 r:1  "
            "A4:1 C5:1 E5:1 A5:1  G5:1.5 F5:.5 D5:2  F5:1 E5:1 D5:1 C5:1  D#5:2 F#5:1 B4:1")
    s.add("clarinet", mel(melA, 2, vel=0.75) + mel(melA, 18, vel=0.75), vol=1.1, pan=0.1, echo=0.5)
    s.add("oboe", mel(melB, 10, vel=0.7), vol=1.0, pan=-0.1, echo=0.5)
    s.add("marimba", mel(melB, 10, vel=0.45, transpose=12), vol=0.5, pan=0.4, echo=0.6)
    s.add("synbass", bass_line(form, [(0, 0.45, "R"), (0.5, 0.45, "R"), (1, 0.45, "R"), (1.5, 0.45, "1"), (2, 0.45, "R"), (2.5, 0.45, "R"), (3, 0.45, "8"), (3.5, 0.45, "R")], vel=0.6), vol=0.75)
    s.add("choir", pad(form, vel=0.3, octave=0), vol=0.65, pan=-0.25, echo=0.6)
    s.add("strings", pad(B, start=bars(10), vel=0.3), vol=0.5, pan=0.3, echo=0.5)
    ev = []
    for b in range(26):
        ev += [(bars(b), 0.1, "k", 0.6), (bars(b) + 2, 0.1, "k", 0.45)]
        if b >= 2:
            ev += [(bars(b) + 1, 0.1, "a", 0.55), (bars(b) + 3, 0.1, "a", 0.4 + 0.15 * (b % 2))]
            ev += [(bars(b) + i * 0.5 + 0.25, 0.1, "x", 0.3) for i in range(8)]
    ev += [(bars(b), 1, "M", 0.5) for b in (2, 10, 18)]
    s.add("drums", ev, vol=0.75, echo=0.35)
    return s, bars(2)

# ------------------------------------------------------------------ Archivo del Astro (místico)
def song_archivo():
    s = Song(84, bars(24))
    A = ["Am", "Fmaj7", "Dm", "E", "Am", "Fmaj7", "G", "E"]
    B = ["F", "G", "Em", "Am", "Dm", "G", "Cmaj7", "E"]
    form = A + B + A
    melA = ("E5:1 A5:1 C6:1 B5:1  A5:2 E5:2  F5:1 A5:1 D6:1 C6:1  B5:3 G#5:1  "
            "A5:1 C6:1 E6:1 D6:1  C6:1.5 B5:.5 A5:2  B5:1 D6:1 G5:2  G#5:4")
    melB = ("A5:1.5 G5:.5 F5:1 C5:1  D5:1 G5:1 B5:2  B5:1.5 A5:.5 G5:1 E5:1  A5:4  "
            "F5:1 A5:1 D6:2  D6:1.5 C6:.5 B5:2  E5:1 G5:1 B5:1 C6:1  B5:2 G#5:2")
    s.add("bell", arp(form, [0, 2, 4, 3, 5, 3, 4, 2], step=0.5, vel=0.32, octave=1), vol=0.7, pan=0.4, echo=0.6)
    s.add("harp", arp(form, [0, 1, 2, 1], step=1.0, vel=0.45, octave=0), vol=0.75, pan=-0.35, echo=0.55)
    s.add("choir", pad(form, vel=0.38, octave=1), vol=0.7, pan=0.1, echo=0.6)
    s.add("bass", bass_line(form, [(0, 3.8, "R")], vel=0.5), vol=0.7)
    s.add("flute", mel(melA, 0, vel=0.7) + mel(melA, 16, vel=0.7), vol=1.0, pan=0.1, echo=0.55)
    s.add("oboe", mel(melB, 8, vel=0.7), vol=1.0, pan=-0.1, echo=0.5)
    return s

# ------------------------------------------------------------------ Barrios de la Niebla (sigiloso)
def song_barrios():
    s = Song(96, bars(24), swing=0.14)
    A = ["Dm", "Gm", "A7", "Dm", "Bb", "Gm", "E", "A7"]
    B = ["Gm", "Dm", "Bb", "A7", "Gm", "Dm", "E", "A7"]
    form = A + B + A
    melA = ("D5:.5 F5:.5 A5:1 G#5:.5 A5:.5 F5:1  G5:1 Bb5:1 D5:2  C#5:.5 E5:.5 G5:1 F5:.5 E5:.5 C#5:1  D5:3 r:1  "
            "D5:.5 F5:.5 Bb5:1 A5:1 F5:1  G5:.5 Bb5:.5 D6:1 C6:1 Bb5:1  G#5:2 B5:2  A5:1 G5:1 E5:1 C#5:1")
    melB = ("Bb4:1 D5:1 G5:2  F5:1 E5:.5 D5:.5 A4:2  D5:1 F5:1 Bb5:1 A5:1  G5:2 E5:2  "
            "G5:1 A5:.5 Bb5:.5 D6:2  C6:1 A5:1 F5:2  E5:1 G#5:1 B5:2  C#6:2 A5:2")
    s.add("clarinet", mel(melA, 0, vel=0.75) + mel(melA, 16, vel=0.75), vol=1.1, pan=0.1, echo=0.4)
    s.add("oboe", mel(melB, 8, vel=0.7), vol=1.0, pan=-0.1, echo=0.4)
    s.add("bass", bass_line(form, [(0, 0.9, "R"), (1, 0.9, "3"), (2, 0.9, "5"), (3, 0.9, "8")], vel=0.65), vol=0.85)
    s.add("pizz", stabs(form, [0.5, 1.5, 2.5, 3.5], vel=0.35, dur=0.2), vol=0.7, pan=0.4, echo=0.3)
    s.add("epiano", pad(form, vel=0.25, octave=1), vol=0.55, pan=-0.3, echo=0.4)
    s.add("drums", drums({"x": "xxxxxxxx", "k": "x...x...", "s": "..x...x."}, 24, step=0.5, vel=0.4), vol=0.6, echo=0.2)
    return s

# ------------------------------------------------------------------ Ciudadela Altalinaje (marcha oscura)
def song_ciudadela():
    s = Song(92, bars(26))
    intro = ["Cm", "G"]
    A = ["Cm", "Ab", "Fm", "G", "Cm", "Ab", "Bb", "G"]
    B = ["Ab", "Eb", "Fm", "Cm", "Ab", "Bb", "G", "G"]
    form = intro + A + B + A
    melA = ("C5:1.5 D5:.5 Eb5:1 G5:1  Ab5:2 G5:1 F5:1  F5:1 Ab5:1 C6:1.5 Bb5:.5  B5:3 G5:1  "
            "C6:1.5 Bb5:.5 G5:1 Eb5:1  F5:1 Ab5:1 C6:2  D6:1.5 C6:.5 Bb5:1 F5:1  G5:4")
    melB = ("Eb5:1 Ab5:1 C6:2  Bb5:1.5 G5:.5 Eb5:2  F5:1 Ab5:1 C6:1 F6:1  Eb6:3 C6:1  "
            "C6:1 Ab5:1 Eb5:1 Ab5:1  D6:1 Bb5:1 F5:1 D6:1  B5:2 D6:2  G5:4")
    s.add("brass", mel(melA, 2, vel=0.75, transpose=-12) + mel(melA, 18, vel=0.75, transpose=-12), vol=1.0, pan=0.1, echo=0.35)
    s.add("strings", mel(melB, 10, vel=0.6, transpose=-12), vol=0.9, pan=-0.1, echo=0.4)
    s.add("choir", pad(B, start=bars(10), vel=0.4), vol=0.7, pan=0.25, echo=0.5)
    s.add("organ", pad(form, vel=0.3, octave=0), vol=0.7, pan=-0.3, echo=0.4)
    s.add("bass", bass_line(form, [(0, 1.5, "R"), (1.5, 0.5, "R"), (2, 2, "5")], vel=0.7), vol=0.8)
    ev = []
    for b in range(26):
        ev += [(bars(b), 1, "m", 0.6), (bars(b) + 2, 1, "M", 0.45)]
        if b >= 2:
            ev += drums({"s": "x.xx....x.xx...."}, 1, start=bars(b), vel=0.45)
    s.add("drums", ev, vol=0.75, echo=0.3)
    return s, bars(2)

# ------------------------------------------------------------------ jefe final (Varek): vuelve el tema del título
def song_final_boss():
    s = Song(168, bars(34))
    intro = ["Em", "B7"]
    A = ["Em", "C", "G", "D", "Am", "Em", "C", "B"]
    B = ["C", "D", "Em", "Em", "C", "D", "B", "B7"]
    form = intro + A + B + A + B
    melA = ("E5:1.5 F#5:.5 G5:1 B5:1  A5:1.5 G5:.5 E5:2  D5:1 G5:1 B5:1.5 A5:.5  A5:3 F#5:1  "
            "E5:1.5 F#5:.5 G5:1 A5:1  B5:1.5 A5:.5 G5:1 E5:1  G5:1 F#5:.5 E5:.5 F#5:1 G5:1  F#5:3 D#5:1")
    melB = ("E6:.5 D6:.5 C6:1 G5:1 C6:1  F#6:.5 E6:.5 D6:1 A5:1 D6:1  B5:1 E6:1 G6:1 E6:1  B5:4  "
            "C6:1 E6:1 G6:1.5 F#6:.5  F#6:1 D6:1 A5:2  D#6:1 F#6:1 B6:2  A6:2 F#6:2")
    s.add("organ", [(i * 1.0, 0.9, n, 0.6) for i, n in enumerate([64, 67, 71, 76, 75, 71, 66, 63])], vol=0.9, echo=0.3)
    s.add("brass", mel(melA, 2, vel=0.85) + mel(melA, 18, vel=0.85), vol=1.0, pan=0.1, echo=0.3)
    s.add("organ", mel(melA, 18, vel=0.5, transpose=-12), vol=0.7, pan=-0.2, echo=0.3)
    s.add("strings", mel(melB, 10, vel=0.7, transpose=-12) + mel(melB, 26, vel=0.7, transpose=-12), vol=1.0, pan=-0.1, echo=0.3)
    s.add("pulse", mel(melB, 10, vel=0.35, transpose=-12) + mel(melB, 26, vel=0.35, transpose=-12), vol=0.6, pan=0.35, echo=0.25)
    s.add("choir", pad(form, vel=0.4, octave=1), vol=0.75, pan=0.2, echo=0.5)
    s.add("synbass", bass_line(form, [(i * 0.5, 0.45, ["R", "R", "8", "R", "R", "5", "8", "5"][i]) for i in range(8)], vel=0.8), vol=0.9)
    pat = {"k": "x..x..x.x.x.....", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."}
    fill = {"k": "x..x..x.x.......", "s": "....x.......x...", "T": "........x.x.xx..", "t": "............xxxx"}
    ev = [(bars(0) + i, 1, "m" if i % 2 == 0 else "M", 0.75) for i in range(8)]
    for b in range(2, 34):
        ev += drums(fill if b % 8 == 1 else pat, 1, start=bars(b), vel=0.8)
        if b % 2 == 0:
            ev.append((bars(b), 1, "m", 0.6))
    ev += [(bars(b), 1, "c", 0.65) for b in (2, 10, 18, 26)]
    s.add("drums", ev, vol=0.85, echo=0.15)
    return s, bars(2)

# ------------------------------------------------------------------ final: el tema del título, en mayor
def song_ending():
    s = Song(76, bars(17))
    A = ["D", "G", "D", "A", "Bm", "G", "A", "D"]
    B = ["Bm", "F#m", "G", "D", "Em", "A", "G", "D"]
    form = A + B + ["D"]
    melA = ("D5:1.5 E5:.5 F#5:1 A5:1  G5:1.5 F#5:.5 D5:2  B4:1 D5:1 F#5:1.5 E5:.5  E5:3 C#5:1  "
            "D5:1.5 E5:.5 F#5:1 G5:1  A5:1.5 G5:.5 F#5:1 D5:1  G5:1 F#5:.5 E5:.5 C#5:1 E5:1  D5:4")
    melB = ("F#5:1 B5:1 A5:1 F#5:1  C#6:2 A5:2  B5:1.5 A5:.5 G5:1 D5:1  F#5:3 r:1  "
            "E5:1 G5:1 B5:1 E6:1  C#6:2 A5:2  B5:1 A5:1 G5:1 F#5:1  D6:4")
    s.add("flute", mel(melA, 0, vel=0.75), vol=1.0, pan=0.1, echo=0.5)
    s.add("oboe", mel(melB, 8, vel=0.7), vol=1.0, pan=-0.1, echo=0.5)
    s.add("strings", mel(melB, 8, vel=0.45, transpose=-12), vol=0.6, pan=0.3, echo=0.5)
    s.add("harp", arp(form, [0, 1, 2, 3, 4, 3, 2, 1], step=0.5, vel=0.45, octave=1), vol=0.85, pan=-0.35, echo=0.55)
    s.add("strings", pad(form, vel=0.4, octave=1), vol=0.7, pan=0.25, echo=0.5)
    s.add("bass", bass_line(form, [(0, 2, "R"), (2, 2, "5")], vel=0.6), vol=0.75)
    s.add("bell", [(bars(b), 3, n, 0.3) for b, n in [(0, 86), (4, 83), (8, 86), (12, 81), (16, 86)]], vol=0.6, pan=0.5, echo=0.6)
    s.add("drums", [(bars(b), 1, "m", 0.4) for b in (0, 8, 16)] + [(bars(16), 1, "c", 0.4)], vol=0.7, echo=0.3)
    return s

# ------------------------------------------------------------------ el Héroe despierta: el tema del título, heroico
def song_heroe():
    s = Song(150, bars(34))
    intro = ["E", "B"]
    A = ["E", "A", "C#m", "B", "E", "A", "F#m", "E"]
    B = ["C#m", "B", "A", "E", "F#m", "B", "E", "B7"]
    form = intro + A + B + A + B
    melA = ("E5:1.5 F#5:.5 G#5:1 B5:1  A5:1.5 G#5:.5 E5:2  C#5:1 E5:1 G#5:1.5 F#5:.5  F#5:3 D#5:1  "
            "E5:1.5 F#5:.5 G#5:1 A5:1  B5:1.5 A5:.5 G#5:1 E5:1  A5:1 G#5:.5 F#5:.5 D#5:1 F#5:1  E5:4")
    melB = ("C#6:1 B5:.5 A5:.5 G#5:2  F#5:1 B5:1 D#6:2  C#6:1.5 B5:.5 A5:1 E5:1  G#5:3 r:1  "
            "A5:1 C#6:1 F#6:1.5 E6:.5  D#6:1 B5:1 F#5:2  E6:1.5 D#6:.5 B5:1 G#5:1  F#5:2 D#6:2")
    s.add("brass", mel(melA, 2, vel=0.85, transpose=-12) + mel(melA, 18, vel=0.85), vol=1.0, pan=0.1, echo=0.35)
    s.add("flute", mel(melA, 2, vel=0.6) + mel(melB, 10, vel=0.6) + mel(melB, 26, vel=0.6), vol=0.7, pan=0.3, echo=0.4)
    s.add("strings", mel(melB, 10, vel=0.7, transpose=-12) + mel(melB, 26, vel=0.7, transpose=-12), vol=1.0, pan=-0.1, echo=0.35)
    s.add("choir", pad(form, vel=0.45, octave=1), vol=0.8, pan=-0.2, echo=0.5)
    s.add("strings", stabs(form, [0.5, 1.5, 2.5, 3.5], vel=0.3, dur=0.25), vol=0.5, pan=0.4, echo=0.2)
    s.add("bass", bass_line(form, [(i * 0.5, 0.45, "R" if i % 2 == 0 else "5") for i in range(8)], vel=0.75), vol=0.85)
    s.add("bell", [(bars(b), 2, n, 0.35) for b, n in [(2, 88), (10, 85), (18, 88), (26, 85)]], vol=0.6, pan=0.5, echo=0.6)
    pat = {"k": "x.....x.x.......", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."}
    ev = [(bars(0) + i * 0.5, 0.1, "m", 0.4 + i * 0.05) for i in range(8)] + [(bars(1), 1, "M", 0.8), (bars(1), 1, "c", 0.6)]
    for b in range(2, 34):
        ev += drums(pat, 1, start=bars(b), vel=0.75)
        if b % 2 == 0:
            ev.append((bars(b), 1, "m", 0.6))
    ev += [(bars(b), 1, "c", 0.6) for b in (2, 10, 18, 26)]
    s.add("drums", ev, vol=0.85, echo=0.2)
    return s, bars(2)

# ================================================================== temas propios de cada jefe
# Todos: 2 compases de intro + A B A B (8 compases cada parte) y vuelven al compás 2.
def _check(*mels):
    for m in mels:
        tot = sum(float(t.split(":")[1]) for t in m.split())
        assert abs(tot - 32) < 1e-6, (tot, m[:40])

def _boss_frame(s, form, pat, fill, intro_hits, crash=0.6, vel=0.8):
    ev = list(intro_hits)
    for b in range(2, 34):
        ev += drums(fill if b % 8 == 1 else pat, 1, start=bars(b), vel=vel)
    ev += [(bars(b), 1, "c", crash) for b in (2, 10, 18, 26)]
    return ev

def song_jefe_rey_gelatino():
    # Do menor saltarín: marimba, cuadrada y woodblocks. Gracioso pero con peligro.
    s = Song(156, bars(34), swing=0.06)
    A = ["Cm", "Ab", "Bb", "G", "Cm", "Ab", "Fm", "G"]
    B = ["Ab", "Bb", "Gm", "Cm", "Ab", "Bb", "G", "G7"]
    form = ["Cm", "G"] + A + B + A + B
    melA = ("C5:.5 Eb5:.5 G5:.5 Eb5:.5 C6:1 G5:1  Ab5:.5 G5:.5 Eb5:.5 C5:.5 Ab4:1 r:1  "
            "Bb4:.5 D5:.5 F5:.5 Bb5:.5 Ab5:.5 G5:.5 F5:1  G5:1.5 D5:.5 B4:1 G4:1  "
            "C5:.5 C5:.5 Eb5:.5 G5:.5 C6:.5 Bb5:.5 G5:1  Ab5:1 C6:.5 Ab5:.5 Eb5:1 C5:1  "
            "F5:.5 Ab5:.5 C6:.5 Ab5:.5 F5:.5 Eb5:.5 C5:1  D5:.5 F5:.5 G5:.5 B5:.5 D6:2")
    melB = ("Eb6:1.5 C6:.5 Ab5:2  D6:1.5 Bb5:.5 F5:2  G5:.5 Bb5:.5 D6:.5 G6:.5 F6:1 D6:1  Eb6:3 r:1  "
            "C6:.5 Eb6:.5 Ab6:1 G6:.5 F6:.5 Eb6:1  D6:.5 F6:.5 Bb6:1 Ab6:.5 G6:.5 F6:1  "
            "G6:1 F6:.5 Eb6:.5 D6:1 B5:1  G5:1 B5:1 D6:1 F6:1")
    _check(melA, melB)
    s.add("marimba", mel(melA, 2, vel=0.85) + mel(melA, 18, vel=0.85), vol=1.0, pan=-0.15, echo=0.25)
    s.add("pulse", mel(melA, 18, vel=0.35, transpose=12), vol=0.45, pan=0.35, echo=0.2)
    s.add("square", mel(melB, 10, vel=0.55, transpose=-12) + mel(melB, 26, vel=0.55, transpose=-12), vol=0.8, pan=0.15, echo=0.3)
    s.add("pizz", stabs(form, [0.5, 1.5, 2.5, 3.5], vel=0.5, dur=0.2), vol=0.8, pan=0.4, echo=0.15)
    s.add("pad", pad(B, start=bars(10), vel=0.3) + pad(B, start=bars(26), vel=0.3), vol=0.6, pan=-0.3, echo=0.4)
    s.add("synbass", bass_line(form, [(i * 0.5, 0.35, "R" if i % 2 == 0 else "8") for i in range(8)], vel=0.8), vol=0.9)
    pat = {"k": "x.....x...x.....", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x.", "w": "..x...x...x..x.x"}
    fill = {"k": "x.....x...x.....", "s": "....x.....x.xxxx", "w": "x.x.x.x.x.x....."}
    intro = drums({"w": "x.x.x.x.xxx.x.x.", "T": "x.......x.x.x..."}, 2, vel=0.7)
    s.add("drums", _boss_frame(s, form, pat, fill, intro), vol=0.85, echo=0.15)
    return s, bars(2)

def song_jefe_bruja_cenagosa():
    # Re menor armónico, turbio: clarinete y oboe, arpa que burbujea, coro grave y maracas.
    s = Song(132, bars(34))
    A = ["Dm", "Bb", "Gm", "A7", "Dm", "Bb", "Gm6", "A"]
    B = ["Gm", "Dm", "Bb", "A", "Gm", "Dm", "E7", "A7"]
    form = ["Dm", "A7"] + A + B + A + B
    melA = ("D5:1 F5:.5 E5:.5 D5:1 A4:1  Bb4:1.5 C5:.5 D5:1 F5:1  G5:1 Bb5:.5 A5:.5 G5:1 D5:1  C#5:1.5 E5:.5 A5:2  "
            "A5:.5 G5:.5 F5:.5 E5:.5 D5:1 F5:1  Bb5:1 A5:.5 G5:.5 F5:1 D5:1  E5:1 G5:.5 Bb5:.5 E6:1 D6:1  C#6:2 A5:1 E5:1")
    melB = ("G5:.5 A5:.5 Bb5:1 D6:1.5 C6:.5  A5:2 F5:1 D5:1  F5:.5 G5:.5 A5:.5 Bb5:.5 D6:1 F6:1  E6:3 C#6:1  "
            "D6:1 Bb5:.5 G5:.5 D6:1 G6:1  F6:1.5 E6:.5 D6:1 A5:1  G#5:1 B5:.5 D6:.5 E6:1 D6:1  C#6:1 E6:1 G6:1 A6:1")
    _check(melA, melB)
    s.add("clarinet", mel(melA, 2, vel=0.8) + mel(melA, 18, vel=0.8), vol=1.0, pan=-0.1, echo=0.4)
    s.add("oboe", mel(melB, 10, vel=0.75, transpose=-12) + mel(melB, 26, vel=0.75, transpose=-12), vol=1.0, pan=0.15, echo=0.4)
    s.add("flute", mel(melA, 18, vel=0.35, transpose=12), vol=0.5, pan=0.3, echo=0.45)
    s.add("harp", arp(form, [0, 1, 2, 1, 3, 2, 1, 2], step=0.5, vel=0.4, octave=0), vol=0.8, pan=0.35, echo=0.35)
    s.add("choir", pad(form, vel=0.35, octave=0), vol=0.7, pan=-0.25, echo=0.5)
    s.add("bell", [(bars(b) + 3.5, 1.5, n, 0.3) for b, n in zip(range(2, 34, 4), [74, 73, 70, 69, 74, 73, 70, 76])], vol=0.5, pan=-0.4, echo=0.6)
    s.add("synbass", bass_line(form, [(0, 1.4, "R"), (1.5, 0.45, "5"), (2, 1.4, "R"), (3.5, 0.45, "8")], vel=0.8), vol=0.85)
    pat = {"k": "x.......x..x....", "s": "....x.......x...", "x": "xxxxxxxxxxxxxxxx", "t": "..........x....x"}
    fill = {"k": "x.......x.......", "s": "....x.......x.x.", "x": "xxxxxxxxxxxxxxxx", "T": "........x.x.xx.."}
    intro = [(i * 1.0, 1, "m", 0.55) for i in range(0, 8, 2)] + drums({"x": "x.x.x.x.x.x.x.x."}, 2, vel=0.6)
    s.add("drums", _boss_frame(s, form, pat, fill, intro, vel=0.7), vol=0.8, echo=0.2)
    return s, bars(2)

def song_jefe_capataz_brunn():
    # Sol menor de fábrica: metales graves, yunques marcando el ritmo y bajo que no para.
    s = Song(140, bars(34))
    A = ["Gm", "Gm", "Eb", "F", "Gm", "Gm", "Eb", "D"]
    B = ["Cm", "Gm", "Eb", "F", "Cm", "Gm", "Ab", "D7"]
    form = ["Gm", "D"] + A + B + A + B
    melA = ("G4:.5 G4:.5 Bb4:.5 G4:.5 C5:.5 Bb4:.5 G4:1  D5:1 C5:.5 Bb4:.5 A4:.5 Bb4:.5 G4:1  Eb5:1 D5:.5 C5:.5 Bb4:1 G4:1  "
            "F4:.5 A4:.5 C5:.5 F5:.5 Eb5:1 C5:1  G5:1.5 F5:.5 D5:1 Bb4:1  C5:.5 D5:.5 Eb5:.5 D5:.5 C5:.5 Bb4:.5 G4:1  "
            "Bb4:1 Eb5:1 G5:1 Bb5:1  A5:1.5 F#5:.5 D5:2")
    melB = ("G5:1.5 Eb5:.5 C5:1 G5:1  Bb5:1.5 A5:.5 G5:2  G5:.5 Ab5:.5 Bb5:1 Eb6:1 Bb5:1  C6:2 A5:1 F5:1  "
            "Eb6:1 D6:.5 C6:.5 G5:1 Eb5:1  D6:1 Bb5:.5 A5:.5 G5:2  C6:1 Eb6:1 Ab6:1 G6:.5 F6:.5  F#6:2 D6:1 A5:1")
    _check(melA, melB)
    s.add("brass", mel(melA, 2, vel=0.85) + mel(melA, 18, vel=0.85), vol=1.0, pan=0.1, echo=0.25)
    s.add("organ", mel(melA, 18, vel=0.45, transpose=-12), vol=0.6, pan=-0.25, echo=0.25)
    s.add("strings", mel(melB, 10, vel=0.75, transpose=-12) + mel(melB, 26, vel=0.75, transpose=-12), vol=1.0, pan=-0.1, echo=0.3)
    s.add("brass", mel(melB, 26, vel=0.45, transpose=-24), vol=0.6, pan=0.3, echo=0.2)
    s.add("guitar", stabs(form, [0, 0.75, 1.5, 2.5, 3.25], vel=0.45, dur=0.2, octave=0), vol=0.7, pan=0.4, echo=0.15)
    s.add("synbass", bass_line(form, [(i * 0.5, 0.4, "R" if i not in (3, 6) else "8") for i in range(8)], vel=0.85), vol=1.0)
    pat = {"k": "x...x...x...x...", "s": "....x.......x...", "a": "..x.....x.x...x.", "h": "x.x.x.x.x.x.x.x."}
    fill = {"k": "x...x...x...x...", "s": "....x.....xxxxxx", "a": "x.x.x.x.x.x.x.x."}
    intro = drums({"a": "x...x...x...x.x.", "k": "x...x...x...x..."}, 2, vel=0.75)
    s.add("drums", _boss_frame(s, form, pat, fill, intro, vel=0.82), vol=0.9, echo=0.18)
    return s, bars(2)

def song_jefe_la_archivista():
    # La menor barroco: órgano, arpegios que corren como páginas, campanas y coro.
    s = Song(148, bars(34))
    A = ["Am", "Dm", "G", "C", "F", "Dm", "E", "E7"]
    B = ["F", "G", "Em", "Am", "Dm", "G", "C", "E"]
    form = ["Am", "E"] + A + B + A + B
    melA = ("A5:1 E5:.5 A5:.5 C6:1 B5:1  A5:.5 F5:.5 D5:.5 F5:.5 A5:1 D6:1  B5:1 G5:.5 D5:.5 G5:1 B5:1  C6:2 G5:1 E5:1  "
            "F5:.5 A5:.5 C6:.5 A5:.5 F6:1 E6:1  D6:.5 C6:.5 B5:.5 A5:.5 F5:1 D5:1  E5:.5 G#5:.5 B5:.5 E6:.5 D6:1 B5:1  G#5:2 E5:2")
    melB = ("C6:1.5 A5:.5 F5:1 A5:1  D6:1.5 B5:.5 G5:1 B5:1  E6:1 D6:.5 C6:.5 B5:1 G5:1  A5:3 r:1  "
            "F6:1 E6:.5 D6:.5 A5:1 F5:1  G5:.5 A5:.5 B5:.5 D6:.5 G6:2  E6:1 G6:1 C6:1 E6:1  B5:2 G#5:1 E5:1")
    _check(melA, melB)
    s.add("organ", mel(melA, 2, vel=0.75, transpose=-12) + mel(melA, 18, vel=0.75, transpose=-12), vol=1.0, pan=-0.1, echo=0.35)
    s.add("flute", mel(melB, 10, vel=0.8) + mel(melB, 26, vel=0.8), vol=0.9, pan=0.2, echo=0.4)
    s.add("bell", mel(melB, 26, vel=0.4), vol=0.5, pan=-0.35, echo=0.5)
    s.add("harp", arp(form, [0, 1, 2, 3, 4, 3, 2, 1], step=0.25, vel=0.35, octave=0, dur=0.3), vol=0.8, pan=0.35, echo=0.25)
    s.add("choir", pad(B, start=bars(10), vel=0.4) + pad(B, start=bars(26), vel=0.4), vol=0.75, pan=0.0, echo=0.5)
    s.add("bass", bass_line(form, [(0, 0.9, "R"), (1, 0.9, "5"), (2, 0.9, "8"), (3, 0.9, "5")], vel=0.8), vol=0.9)
    pat = {"k": "x.......x.x.....", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."}
    fill = {"k": "x.......x.......", "s": "....x.......xxxx", "T": "........x.x....."}
    intro = [(i * 1.0, 1, "M" if i % 2 else "m", 0.6) for i in range(8)]
    s.add("drums", _boss_frame(s, form, pat, fill, intro, vel=0.7), vol=0.75, echo=0.2)
    return s, bars(2)

def song_jefe_la_centinela():
    # Si bemol menor marcial: fanfarria de metales, redoblante de marcha y timbales enormes.
    s = Song(136, bars(34))
    A = ["Bbm", "Gb", "Db", "Ab", "Bbm", "Gb", "Ab", "F"]
    B = ["Gb", "Ab", "Fm", "Bbm", "Gb", "Ab", "F", "F7"]
    form = ["Bbm", "F"] + A + B + A + B
    melA = ("F5:.5 F5:.5 Bb5:1 Db6:1 C6:1  Bb5:1.5 Gb5:.5 Db5:2  Db5:.5 F5:.5 Ab5:1 Db6:1 F6:1  Eb6:2 C6:1 Ab5:1  "
            "Bb5:.5 C6:.5 Db6:1 F6:1 Eb6:.5 Db6:.5  Db6:1 Bb5:1 Gb5:1 Bb5:1  C6:1 Eb6:.5 C6:.5 Ab5:1 Eb5:1  F5:.5 A5:.5 C6:.5 Eb6:.5 F6:2")
    melB = ("Bb5:2 Db6:1 Gb6:1  F6:2 Eb6:1 C6:1  Ab5:1 C6:1 F6:1.5 Eb6:.5  Db6:3 r:1  "
            "Gb6:1 F6:.5 Eb6:.5 Db6:1 Bb5:1  Ab5:1 C6:.5 Eb6:.5 Ab6:2  A5:1 C6:1 F6:1 A6:1  G6:1 F6:1 Eb6:1 C6:1")
    _check(melA, melB)
    s.add("brass", mel(melA, 2, vel=0.85, transpose=-12) + mel(melA, 18, vel=0.9, transpose=-12), vol=1.0, pan=0.1, echo=0.3)
    s.add("pulse", mel(melA, 18, vel=0.35, transpose=-12), vol=0.5, pan=-0.35, echo=0.25)
    s.add("strings", mel(melB, 10, vel=0.75, transpose=-12) + mel(melB, 26, vel=0.75, transpose=-12), vol=1.0, pan=-0.1, echo=0.35)
    s.add("brass", stabs(form, [0, 2.5, 3], vel=0.4, dur=0.3, octave=0), vol=0.55, pan=0.35, echo=0.2)
    s.add("choir", pad(form, vel=0.35, octave=1), vol=0.65, pan=0.2, echo=0.5)
    s.add("synbass", bass_line(form, [(0, 0.7, "R"), (1, 0.45, "R"), (1.5, 0.45, "5"), (2, 0.7, "R"), (3, 0.45, "8"), (3.5, 0.45, "5")], vel=0.8), vol=0.9)
    pat = {"k": "x.......x.......", "s": "x.xxx.x.x.xxx.x.", "h": "x...x...x...x..."}
    fill = {"k": "x.......x.......", "s": "xxxxxxxxxxxxxxxx", "T": "x...x...x.x.x.x."}
    intro = [(i * 0.25, 0.1, "s", 0.3 + i * 0.02) for i in range(32)] + [(0, 1, "m", 0.7), (4, 1, "M", 0.75), (6, 1, "m", 0.8)]
    ev = _boss_frame(s, form, pat, fill, intro, vel=0.72)
    ev += [(bars(b), 1, "m", 0.65) for b in range(2, 34, 2)] + [(bars(b) + 2, 1, "M", 0.55) for b in range(2, 34, 2)]
    s.add("drums", ev, vol=0.85, echo=0.15)
    return s, bars(2)

def song_jefe_capitana_selene():
    # La frigio, a toda velocidad: cuerdas que esgrimen, guitarra rasgueada y castañuelas.
    s = Song(176, bars(34))
    A = ["Am", "G", "F", "E", "Am", "G", "F", "E"]
    B = ["Dm", "Am", "Bb", "E", "Dm", "Am", "F", "E7"]
    form = ["Am", "E"] + A + B + A + B
    melA = ("E5:.5 F5:.5 E5:.5 D5:.5 C5:.5 B4:.5 A4:1  B4:.5 C5:.5 D5:.5 G5:.5 F5:.5 E5:.5 D5:1  "
            "C5:.5 D5:.5 F5:.5 A5:.5 G5:.5 F5:.5 E5:1  F5:1 E5:.5 D#5:.5 E5:2  "
            "A5:.5 B5:.5 C6:.5 B5:.5 A5:.5 G5:.5 A5:1  G5:.5 A5:.5 B5:.5 A5:.5 G5:.5 F5:.5 G5:1  "
            "F5:.5 G5:.5 A5:.5 G5:.5 F5:.5 E5:.5 F5:1  G#5:1 F5:1 E5:2")
    melB = ("D6:1.5 A5:.5 F5:1 D5:1  E5:1 A5:1 C6:1.5 B5:.5  Bb5:1 D6:1 F6:1.5 D6:.5  E6:2 G#5:1 B5:1  "
            "F6:1 E6:.5 D6:.5 A5:1 F5:1  E6:1 C6:.5 A5:.5 E5:2  F5:.5 A5:.5 C6:.5 F6:.5 E6:1 D6:1  E6:1 D6:.5 C6:.5 B5:1 G#5:1")
    _check(melA, melB)
    s.add("strings", mel(melA, 2, vel=0.8) + mel(melA, 18, vel=0.8), vol=1.0, pan=-0.15, echo=0.25)
    s.add("oboe", mel(melA, 18, vel=0.35, transpose=12), vol=0.45, pan=0.3, echo=0.3)
    s.add("brass", mel(melB, 10, vel=0.8, transpose=-12) + mel(melB, 26, vel=0.8, transpose=-12), vol=1.0, pan=0.15, echo=0.3)
    s.add("guitar", stabs(form, [0, 0.5, 1.5, 2, 2.5, 3.5], vel=0.5, dur=0.18, octave=0), vol=0.85, pan=0.35, echo=0.15)
    s.add("pizz", arp(form, [0, 2, 1, 2], step=0.5, vel=0.45, octave=1), vol=0.6, pan=-0.4, echo=0.2)
    s.add("synbass", bass_line(form, [(0, 0.45, "R"), (0.75, 0.25, "R"), (1.5, 0.45, "5"), (2, 0.45, "R"), (3, 0.45, "8"), (3.5, 0.45, "5")], vel=0.8), vol=0.9)
    pat = {"k": "x.....x...x.....", "s": "....x.......x...", "w": "x.xxx.x.x.xxx.x.", "h": "x.x.x.x.x.x.x.x."}
    fill = {"k": "x.....x.........", "s": "....x.....x.xxxx", "w": "xxxxxxxxxxxxxxxx"}
    intro = drums({"w": "x.xxx.x.x.xxx.x.", "s": "............x.x."}, 2, vel=0.7)
    s.add("drums", _boss_frame(s, form, pat, fill, intro, vel=0.75), vol=0.85, echo=0.15)
    return s, bars(2)

def song_jefe_coloso_ferrastral():
    # Re menor pesado y lento: coro grave, metales, golpes de metal y timbales que retumban.
    s = Song(120, bars(34))
    A = ["Dm", "Dm", "Bb", "C", "Dm", "Dm", "Bb", "A"]
    B = ["Gm", "Dm", "Bb", "A", "Gm", "Dm", "E", "A7"]
    form = ["Dm", "A"] + A + B + A + B
    melA = ("D4:2 F4:1 A4:1  D5:1.5 C5:.5 A4:2  Bb4:2 D5:1 F5:1  E5:1.5 D5:.5 C5:2  "
            "A4:1 D5:1 F5:1 A5:1  G5:1.5 F5:.5 E5:1 D5:1  F5:1 D5:1 Bb4:1 D5:1  C#5:2 E5:1 A5:1")
    melB = ("Bb5:2 A5:1 G5:1  F5:3 D5:1  D5:1 F5:1 Bb5:1.5 A5:.5  A5:3 r:1  "
            "G5:1 Bb5:1 D6:1.5 C6:.5  A5:2 F5:1 D5:1  G#5:1.5 B5:.5 D6:1 E6:1  C#6:1 E6:1 G6:1 A6:1")
    _check(melA, melB)
    s.add("brass", mel(melA, 2, vel=0.85) + mel(melA, 18, vel=0.9), vol=1.0, pan=0.1, echo=0.3)
    s.add("choir", mel(melA, 18, vel=0.5, transpose=-12), vol=0.7, pan=-0.2, echo=0.45)
    s.add("strings", mel(melB, 10, vel=0.8, transpose=-12) + mel(melB, 26, vel=0.8, transpose=-12), vol=1.0, pan=-0.1, echo=0.35)
    s.add("organ", pad(form, vel=0.35, octave=0), vol=0.6, pan=0.25, echo=0.35)
    s.add("choir", pad(B, start=bars(10), vel=0.45, octave=0) + pad(B, start=bars(26), vel=0.45, octave=0), vol=0.7, pan=0.0, echo=0.5)
    s.add("synbass", bass_line(form, [(0, 1.8, "R"), (2, 0.45, "R"), (2.5, 0.45, "R"), (3, 0.9, "8")], vel=0.9), vol=1.0)
    pat = {"k": "x.......x.x.....", "s": "........x.......", "a": "....x.........x.", "h": "x...x...x...x..."}
    fill = {"k": "x.......x.x.....", "s": "........x...xxxx", "T": "x...x...x.x.x.x."}
    intro = [(0, 1, "m", 0.8), (2, 1, "m", 0.7), (4, 1, "M", 0.8), (5, 1, "m", 0.7), (6, 1, "a", 0.8), (7, 1, "a", 0.9)]
    ev = _boss_frame(s, form, pat, fill, intro, vel=0.85, crash=0.7)
    ev += [(bars(b), 1, "m", 0.7) for b in range(2, 34)]
    s.add("drums", ev, vol=0.9, echo=0.2)
    return s, bars(2)

JEFES = {
    "jefe_rey_gelatino": (song_jefe_rey_gelatino, True), "jefe_bruja_cenagosa": (song_jefe_bruja_cenagosa, True),
    "jefe_capataz_brunn": (song_jefe_capataz_brunn, True), "jefe_la_archivista": (song_jefe_la_archivista, True),
    "jefe_la_centinela": (song_jefe_la_centinela, True), "jefe_capitana_selene": (song_jefe_capitana_selene, True),
    "jefe_coloso_ferrastral": (song_jefe_coloso_ferrastral, True),
}

SONGS = {
    "title": (song_title, True), "intro": (song_intro, True), "raiz_baja": (song_town, True),
    "bosque_susurrante": (song_forest, True), "pantano_lodazal": (song_swamp, True),
    "battle": (song_battle, True), "boss": (song_boss, True),
    "victory": (song_victory, False), "defeat": (song_defeat, False),
    "paso_del_cuervo": (song_paso, True), "minas_hierroviejo": (song_mines, True),
    "archivo_astro": (song_archivo, True), "barrios_niebla": (song_barrios, True),
    "ciudadela_altalinaje": (song_ciudadela, True), "final_boss": (song_final_boss, True), "ending": (song_ending, True),
    "heroe": (song_heroe, True),
}
SONGS.update(JEFES)

def build(names=None):
    os.makedirs(OUT, exist_ok=True)
    meta = {}
    for name, (fn, loop) in SONGS.items():
        if names and name not in names:
            continue
        res = fn()
        song, loop_start = res if isinstance(res, tuple) else (res, 0.0)
        out = song.render(loop=loop, loop_start=loop_start, tail=2.5 if loop else 3.0)
        out = normalize(out, rms_target=0.15 if loop else 0.17)
        write_ogg(os.path.join(OUT, name + ".ogg"), out)
        meta[name] = {"loop": loop, "loop_offset": round(song._time(loop_start), 4), "length": round(out.shape[1] / SR, 2)}
        print(name, meta[name])
    # datos de repetición para el juego (AudioManager)
    info_path = os.path.join(OUT, "music_info.json")
    info = json.load(open(info_path)) if os.path.exists(info_path) else {}
    info.update(meta)
    json.dump(info, open(info_path, "w"), indent=1, sort_keys=True)
    return meta

if __name__ == "__main__":
    build(sys.argv[1:] or None)
