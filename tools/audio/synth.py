"""Sintetizador simple con sonido tipo Super Nintendo: instrumentos sintéticos,
envolventes, eco con filtro (como el DSP de la SNES) y salida a .ogg/.wav.
Todo se genera por código; los archivos quedan guardados en el juego."""
import os, subprocess
import numpy as np
from scipy.signal import lfilter, butter

SR = 32000
rng = np.random.default_rng(7)

def mtof(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)

NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

def nm(name):
    """'C#4' -> número MIDI"""
    n = NOTE[name[0].upper()]
    i = 1
    while i < len(name) and name[i] in "#b":
        n += 1 if name[i] == "#" else -1
        i += 1
    return n + 12 * (int(name[i:]) + 1)

def adsr(n, a, d, s, r, hold):
    """Envolvente en muestras: ataque, caída, sostén, relajación. hold = largo de la nota."""
    env = np.zeros(n)
    a_n = max(1, int(a * SR)); d_n = max(1, int(d * SR)); r_n = max(1, int(r * SR))
    h_n = max(1, int(hold * SR))
    t = np.arange(n)
    env = np.where(t < a_n, t / a_n, 0.0)
    dec = (t >= a_n) & (t < a_n + d_n)
    env = np.where(dec, 1 - (1 - s) * (t - a_n) / d_n, env)
    env = np.where((t >= a_n + d_n), s, env)
    # relajación desde que se suelta la nota
    level_at_release = np.interp(h_n, t, env) if h_n < n else env[-1]
    rel = t >= h_n
    env = np.where(rel, level_at_release * np.clip(1 - (t - h_n) / r_n, 0, 1), env)
    return env

def lowpass(x, cutoff, order=2):
    cutoff = min(cutoff, SR * 0.45)
    b, a = butter(order, cutoff / (SR / 2), "low")
    return lfilter(b, a, x)

def highpass(x, cutoff, order=2):
    b, a = butter(order, cutoff / (SR / 2), "high")
    return lfilter(b, a, x)

def additive(f, t, harmonics, phase_mod=None):
    out = np.zeros_like(t)
    nyq = SR / 2
    for k, amp in harmonics:
        if f * k >= nyq * 0.9:
            continue
        ph = 2 * np.pi * f * k * t
        if phase_mod is not None:
            ph = ph + phase_mod * k
        out += amp * np.sin(ph)
    return out

def vibrato(t, f, depth=0.004, rate=5.5, delay=0.25):
    """Modulación de fase para vibrato que entra de a poco."""
    ramp = np.clip((t - delay) / 0.3, 0, 1)
    # integral de f*depth*sin -> fase
    return ramp * (f * depth / rate) * -np.cos(2 * np.pi * rate * t) * 2 * np.pi / (2 * np.pi)

# ---------------- instrumentos ----------------
# Cada instrumento: fn(freq, dur_seg, vel) -> array mono

def inst_flute(f, dur, vel):
    n = int((dur + 0.25) * SR); t = np.arange(n) / SR
    pm = vibrato(t, 1.0, depth=f * 0.0045, rate=5.2, delay=0.2) * 2 * np.pi
    x = additive(f, t, [(1, 1.0), (2, 0.18), (3, 0.08), (4, 0.03)], pm)
    breath = highpass(rng.standard_normal(n), 2000) * np.exp(-t * 18) * 0.12
    env = adsr(n, 0.04, 0.1, 0.85, 0.12, dur)
    return (x + breath) * env * vel

def inst_oboe(f, dur, vel):
    n = int((dur + 0.2) * SR); t = np.arange(n) / SR
    pm = vibrato(t, 1.0, depth=f * 0.004, rate=5.6, delay=0.25) * 2 * np.pi
    x = additive(f, t, [(1, 0.6), (2, 0.9), (3, 0.7), (4, 0.45), (5, 0.3), (6, 0.18), (7, 0.1)], pm)
    x = lowpass(x, 3500)
    env = adsr(n, 0.03, 0.08, 0.8, 0.1, dur)
    return x * env * vel * 0.55

def inst_clarinet(f, dur, vel):
    n = int((dur + 0.2) * SR); t = np.arange(n) / SR
    pm = vibrato(t, 1.0, depth=f * 0.003, rate=5.0, delay=0.3) * 2 * np.pi
    x = additive(f, t, [(1, 1.0), (3, 0.55), (5, 0.3), (7, 0.18), (9, 0.08)], pm)
    x = lowpass(x, 2600)
    env = adsr(n, 0.035, 0.08, 0.85, 0.1, dur)
    return x * env * vel * 0.6

def _saw(f, t, nh=24, detune=0.0):
    return additive(f * (1 + detune), t, [(k, 1.0 / k) for k in range(1, nh)])

def inst_strings(f, dur, vel):
    n = int((dur + 0.35) * SR); t = np.arange(n) / SR
    pm = vibrato(t, 1.0, depth=f * 0.003, rate=5.0, delay=0.15) * 2 * np.pi
    x = _saw(f, t + pm / (2 * np.pi * f), 18, 0.003) + _saw(f, t, 18, -0.004)
    x = lowpass(x, min(4200, f * 9))
    env = adsr(n, 0.12, 0.2, 0.8, 0.3, dur)
    return x * env * vel * 0.28

def inst_pizz(f, dur, vel):
    n = int(0.6 * SR); t = np.arange(n) / SR
    x = _saw(f, t, 14)
    x = lowpass(x, min(3000, f * 6))
    env = np.exp(-t * 9) * np.clip(t / 0.004, 0, 1)
    return x * env * vel * 0.35

def inst_brass(f, dur, vel):
    n = int((dur + 0.15) * SR); t = np.arange(n) / SR
    x = _saw(f, t, 20) + 0.5 * _saw(f, t, 20, 0.005)
    # el brillo abre al atacar (filtro con envolvente aproximado por mezcla)
    bright = lowpass(x, min(5000, f * 10)); dark = lowpass(x, min(1800, f * 3))
    open_env = np.exp(-t * 6)
    x = dark * (1 - open_env) + bright * open_env
    env = adsr(n, 0.03, 0.15, 0.75, 0.1, dur)
    return x * env * vel * 0.3

def inst_harp(f, dur, vel, decay=0.996, bright=0.5):
    """Karplus-Strong: cuerda pulsada."""
    n = int(max(dur, 1.2) * SR)
    N = max(2, int(SR / f))
    exc = rng.uniform(-1, 1, N)
    exc = lowpass(np.concatenate([exc, np.zeros(N)]), 2000 + 6000 * bright)[:N]
    x = np.zeros(n); x[:N] = exc
    g = decay ** (440.0 / max(f, 60))
    a = np.zeros(N + 2); a[0] = 1; a[N] = -g * 0.5; a[N + 1] = -g * 0.5
    y = lfilter([1.0], a, x)
    y = y / (np.max(np.abs(y[:N * 4])) + 1e-9)
    fade = np.ones(n); r = int(0.05 * SR); fade[-r:] = np.linspace(1, 0, r)
    return y * fade * vel * 0.5

def inst_guitar(f, dur, vel):
    return inst_harp(f, dur, vel, decay=0.993, bright=0.2) * 0.9

def inst_bass(f, dur, vel):
    n = int((dur + 0.08) * SR); t = np.arange(n) / SR
    x = additive(f, t, [(1, 1.0), (2, 0.5), (3, 0.25), (4, 0.12), (5, 0.06)])
    x = lowpass(x, 1200)
    env = adsr(n, 0.005, 0.25, 0.55, 0.06, dur) * (0.7 + 0.3 * np.exp(-t * 10))
    return x * env * vel * 0.75

def inst_synbass(f, dur, vel):
    n = int((dur + 0.05) * SR); t = np.arange(n) / SR
    x = _saw(f, t, 16)
    cut = np.exp(-t * 14)
    x = lowpass(x, 600) * (1 - cut) + lowpass(x, 2200) * cut
    env = adsr(n, 0.004, 0.1, 0.7, 0.04, dur)
    return x * env * vel * 0.45

def inst_bell(f, dur, vel):
    n = int(max(dur, 1.6) * SR); t = np.arange(n) / SR
    mod = 2.0 * np.exp(-t * 3) * np.sin(2 * np.pi * f * 3.5 * t)
    x = np.sin(2 * np.pi * f * t + mod) + 0.3 * np.sin(2 * np.pi * f * 2.0 * t)
    env = np.exp(-t * 2.6) * np.clip(t / 0.002, 0, 1)
    return x * env * vel * 0.35

def inst_marimba(f, dur, vel):
    n = int(0.9 * SR); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 30)
    env = np.exp(-t * 7) * np.clip(t / 0.002, 0, 1)
    return x * env * vel * 0.5

def inst_epiano(f, dur, vel):
    n = int((dur + 0.6) * SR); t = np.arange(n) / SR
    mod = 1.2 * np.exp(-t * 4) * np.sin(2 * np.pi * f * t)
    x = np.sin(2 * np.pi * f * t + mod)
    env = adsr(n, 0.003, 1.2, 0.35, 0.35, dur) * np.exp(-t * 0.8)
    return x * env * vel * 0.45

def inst_organ(f, dur, vel):
    n = int((dur + 0.1) * SR); t = np.arange(n) / SR
    x = additive(f, t, [(0.5, 0.5), (1, 1.0), (2, 0.7), (3, 0.35), (4, 0.3), (6, 0.15), (8, 0.12)])
    trem = 1 + 0.06 * np.sin(2 * np.pi * 6.2 * t)
    env = adsr(n, 0.01, 0.05, 0.9, 0.08, dur)
    return x * env * trem * vel * 0.22

def inst_pad(f, dur, vel):
    n = int((dur + 0.6) * SR); t = np.arange(n) / SR
    x = sum(additive(f * (1 + d), t, [(1, 1.0), (2, 0.35), (3, 0.15)]) for d in (-0.006, 0.0, 0.007))
    env = adsr(n, 0.35, 0.3, 0.85, 0.6, dur)
    return x * env * vel * 0.18

def inst_choir(f, dur, vel):
    n = int((dur + 0.5) * SR); t = np.arange(n) / SR
    pm = vibrato(t, 1.0, depth=f * 0.004, rate=4.8, delay=0.2) * 2 * np.pi
    x = sum(additive(f * (1 + d), t, [(1, 1.0), (2, 0.5), (3, 0.6), (4, 0.2), (5, 0.12)], pm) for d in (-0.005, 0.005))
    x = lowpass(x, 2400)
    env = adsr(n, 0.2, 0.3, 0.85, 0.4, dur)
    return x * env * vel * 0.16

def inst_square(f, dur, vel, duty=0.5):
    n = int((dur + 0.03) * SR); t = np.arange(n) / SR
    k = np.arange(1, 30)
    amps = np.sin(np.pi * k * duty) / k
    x = additive(f, t, list(zip(k, amps)))
    env = adsr(n, 0.004, 0.08, 0.7, 0.03, dur)
    return x * env * vel * 0.3

# --- percusión ---
def drum_kick(vel):
    n = int(0.35 * SR); t = np.arange(n) / SR
    f = 50 + 110 * np.exp(-t * 35)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-t * 11) * vel * 1.0

def drum_snare(vel):
    n = int(0.3 * SR); t = np.arange(n) / SR
    noise = highpass(rng.standard_normal(n), 1200) * np.exp(-t * 18)
    tone = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25)
    return (noise * 0.55 + tone * 0.6) * vel * 0.7

def drum_hat(vel, open_=False):
    n = int((0.3 if open_ else 0.08) * SR); t = np.arange(n) / SR
    x = highpass(rng.standard_normal(n), 7000, 3) * np.exp(-t * (10 if open_ else 55))
    return lowpass(x, 10000) * vel * 0.17

def drum_tom(vel, f=110):
    n = int(0.4 * SR); t = np.arange(n) / SR
    ff = f * (1 + 0.5 * np.exp(-t * 20))
    return np.sin(2 * np.pi * np.cumsum(ff) / SR) * np.exp(-t * 9) * vel * 0.8

def drum_timpani(vel, f=73):
    n = int(1.4 * SR); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.5 * t) + 0.3 * np.sin(2 * np.pi * f * 1.99 * t)
    x += lowpass(rng.standard_normal(n), 800) * np.exp(-t * 30) * 0.8
    return x * np.exp(-t * 3) * vel * 0.6

def drum_crash(vel):
    n = int(1.8 * SR); t = np.arange(n) / SR
    x = highpass(rng.standard_normal(n), 4000, 2) * np.exp(-t * 2.2)
    return x * vel * 0.3

def drum_shaker(vel):
    n = int(0.09 * SR); t = np.arange(n) / SR
    env = np.clip(t / 0.02, 0, 1) * np.exp(-t * 40)
    return highpass(rng.standard_normal(n), 5000) * env * vel * 0.25

def drum_wood(vel):
    n = int(0.12 * SR); t = np.arange(n) / SR
    return np.sin(2 * np.pi * 900 * t) * np.exp(-t * 60) * vel * 0.4

def drum_anvil(vel):
    """Golpe metálico de yunque/pico (parciales inarmónicos)."""
    n = int(0.6 * SR); t = np.arange(n) / SR
    x = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in ((830, 1.0, 9), (1340, 0.6, 12), (2210, 0.4, 16), (3120, 0.25, 22)))
    x += highpass(rng.standard_normal(n), 3000) * np.exp(-t * 80) * 0.5
    return x * vel * 0.3

DRUMS = {"k": drum_kick, "s": drum_snare, "h": drum_hat, "o": lambda v: drum_hat(v, True),
         "t": drum_tom, "T": lambda v: drum_tom(v, 75), "m": drum_timpani, "M": lambda v: drum_timpani(v, 98),
         "c": drum_crash, "x": drum_shaker, "w": drum_wood, "a": drum_anvil}

INSTR = {"flute": inst_flute, "oboe": inst_oboe, "clarinet": inst_clarinet, "strings": inst_strings,
         "pizz": inst_pizz, "brass": inst_brass, "harp": inst_harp, "guitar": inst_guitar, "bass": inst_bass,
         "synbass": inst_synbass, "bell": inst_bell, "marimba": inst_marimba, "epiano": inst_epiano,
         "organ": inst_organ, "pad": inst_pad, "choir": inst_choir, "square": inst_square,
         "pulse": lambda f, d, v: inst_square(f, d, v, 0.25)}

# Ganancia de cada instrumento para que suenen parejos antes de mezclar
GAIN = {"flute": 0.4, "oboe": 0.5, "clarinet": 0.55, "strings": 0.8, "pizz": 2.0, "brass": 1.0, "harp": 2.3,
        "guitar": 2.3, "bass": 0.75, "synbass": 1.0, "bell": 1.2, "marimba": 1.4, "epiano": 1.0, "organ": 1.0,
        "pad": 1.0, "choir": 1.1, "square": 1.0, "pulse": 1.1}

# ---------------- secuenciador ----------------
class Song:
    def __init__(self, bpm, beats, swing=0.0):
        self.bpm = bpm
        self.beats = beats
        self.swing = swing
        self.tracks = []  # (instr, events, vol, pan, echo)

    def spb(self):
        return 60.0 / self.bpm

    def add(self, instr, events, vol=1.0, pan=0.0, echo=0.3):
        self.tracks.append((instr, events, vol, pan, echo))

    def _time(self, beat):
        if self.swing:
            whole = np.floor(beat); frac = beat - whole
            if abs(frac - 0.5) < 1e-6:
                beat = whole + 0.5 + self.swing
        return beat * self.spb()

    def render(self, loop=True, tail=2.5, echo_delay=None, echo_fb=0.38, echo_mix=0.35, loop_start=0.0):
        length = self.beats * self.spb()
        n = int((length + tail) * SR)
        dry = np.zeros((2, n)); send = np.zeros((2, n))
        for instr, events, vol, pan, echo in self.tracks:
            for (beat, dur, pitch, vel) in events:
                start = int(self._time(beat) * SR)
                if start >= n:
                    continue
                if instr == "drums":
                    x = DRUMS[pitch](vel)
                else:
                    x = INSTR[instr](mtof(pitch), dur * self.spb(), vel) * GAIN.get(instr, 1.0)
                end = min(n, start + len(x))
                seg = x[:end - start] * vol
                l = np.sqrt((1 - pan) / 2); r = np.sqrt((1 + pan) / 2)
                dry[0, start:end] += seg * l; dry[1, start:end] += seg * r
                send[0, start:end] += seg * l * echo; send[1, start:end] += seg * r * echo
        # Eco estilo SNES: repeticiones con filtro, rebotando entre canales
        d = int((echo_delay if echo_delay else self.spb() * 0.75) * SR)
        wet = np.zeros((2, n)); buf = send.copy()
        for k in range(1, 9):
            buf = np.stack([lowpass(buf[1], 3000, 1), lowpass(buf[0], 3000, 1)]) * echo_fb
            if d * k >= n:
                break
            wet[:, d * k:] += buf[:, :n - d * k]
        out = dry + wet * echo_mix
        # sonido "SNES": filtro gaussiano suave y un poco de pérdida de agudos
        out = np.stack([highpass(lowpass(c, 11000, 2), 25, 1) for c in out])
        L = int(length * SR)
        if loop:
            # la cola (eco, notas que siguen sonando) se suma al punto donde vuelve a empezar
            body = out[:, :L].copy()
            t = out[:, L:]
            ls = int(self._time(loop_start) * SR)
            m = min(t.shape[1], L - ls)
            body[:, ls:ls + m] += t[:, :m]
            out = body
        return out

def normalize(x, peak=0.89, rms_target=0.16):
    rms = np.sqrt(np.mean(x ** 2)) + 1e-9
    x = x * min(rms_target / rms, peak / (np.max(np.abs(x)) + 1e-9))
    # limitador suave
    return np.tanh(x * 1.1) / np.tanh(1.1)

def write_wav(path, x):
    import wave
    x = np.clip(x, -1, 1)
    if x.ndim == 1:
        x = np.stack([x, x])
    data = (x.T * 32767).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data)

def write_ogg(path, x, q=6):
    tmp = path + ".tmp.wav"
    write_wav(tmp, x)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
    os.remove(tmp)

# ---------------- helpers de composición ----------------
def seq(text, start=0.0, vel=0.8, transpose=0):
    """'E5:1 D5:.5 r:.5 C5:2' -> eventos. Acento con '!' (E5!:1)."""
    ev = []; b = start
    for tok in text.split():
        name, dur = tok.split(":")
        dur = float(dur)
        v = vel
        if name.endswith("!"):
            name = name[:-1]; v = min(1.0, vel * 1.25)
        if name.endswith("?"):
            name = name[:-1]; v = vel * 0.6
        if name != "r":
            ev.append((b, dur, nm(name) + transpose, v))
        b += dur
    return ev

def chord_notes(sym):
    """'Am', 'F', 'G7', 'Dm7', 'Esus4', 'Bb', 'C/E'... -> (raíz MIDI en octava 3, intervalos)"""
    bass = None
    if "/" in sym:
        sym, bass = sym.split("/")
    root = sym[0]; i = 1
    if i < len(sym) and sym[i] in "#b":
        root += sym[i]; i += 1
    q = sym[i:]
    table = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "maj7": [0, 4, 7, 11],
             "sus4": [0, 5, 7], "sus2": [0, 2, 7], "dim": [0, 3, 6], "aug": [0, 4, 8], "add9": [0, 4, 7, 14],
             "m9": [0, 3, 7, 10, 14], "6": [0, 4, 7, 9], "m6": [0, 3, 7, 9]}
    r = nm(root + "3")
    b = nm(bass + "2") if bass else r - 12
    return r, table[q], b

def bass_line(chords, pattern, beats_per_chord=4, start=0.0, vel=0.8, octave=0):
    """pattern: lista de (beat, dur, grado) con grado 'R','5','8','3' o semitonos"""
    ev = []
    for ci, sym in enumerate(chords):
        r, iv, b = chord_notes(sym)
        base = start + ci * beats_per_chord
        for (bt, dur, deg) in pattern:
            if bt >= beats_per_chord:
                continue
            p = {"R": b, "5": r - 12 + iv[2], "8": b + 12, "3": r - 12 + iv[1]}.get(deg, None)
            if p is None:
                p = b + int(deg)
            ev.append((base + bt, dur, p + 12 * octave, vel))
    return ev

def arp(chords, pattern, step=0.5, beats_per_chord=4, start=0.0, vel=0.6, octave=1, dur=None):
    """pattern: índices sobre las notas del acorde (con octavas extra: 3 = raíz +8va, etc)"""
    ev = []
    for ci, sym in enumerate(chords):
        r, iv, _ = chord_notes(sym)
        notes = [r + x + 12 * octave for x in iv]
        ext = notes + [x + 12 for x in notes] + [x + 24 for x in notes]
        steps = int(beats_per_chord / step)
        for s in range(steps):
            idx = pattern[s % len(pattern)]
            if idx is None:
                continue
            ev.append((start + ci * beats_per_chord + s * step, dur or step * 1.6, ext[idx], vel))
    return ev

def pad(chords, beats_per_chord=4, start=0.0, vel=0.5, octave=1, voices=3):
    ev = []
    for ci, sym in enumerate(chords):
        r, iv, _ = chord_notes(sym)
        for x in iv[:voices]:
            ev.append((start + ci * beats_per_chord, beats_per_chord * 0.98, r + x + 12 * octave, vel))
    return ev

def stabs(chords, hits, beats_per_chord=4, start=0.0, vel=0.6, octave=1, dur=0.4):
    ev = []
    for ci, sym in enumerate(chords):
        r, iv, _ = chord_notes(sym)
        for h in hits:
            for x in iv[:3]:
                ev.append((start + ci * beats_per_chord + h, dur, r + x + 12 * octave, vel))
    return ev

def drums(pattern, bars, beats_per_bar=4, start=0.0, vel=0.8, step=0.25):
    """pattern: dict instrumento -> string con un carácter por paso ('x' golpe, 'X' acento, '.' nada)"""
    ev = []
    for bar in range(bars):
        for inst, line in pattern.items():
            for i, c in enumerate(line):
                if c in "xX":
                    ev.append((start + bar * beats_per_bar + i * step, 0.1, inst, vel * (1.2 if c == "X" else 1.0)))
    return ev
