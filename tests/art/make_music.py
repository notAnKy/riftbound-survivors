"""The fighting music: "Bottom Rung" for the waves, "Meat Hook" for the bosses.

    python tests/art/make_music.py <folder>

Writes combat.wav and boss.wav. There are no samples and no loops in here. The
guitars are plucked strings worked out one sample at a time (Karplus-Strong),
played through an overdriven amplifier and a speaker cabinet, once for each ear;
the drums are swept sines and filtered noise.

Each file runs a little past its end, back into its own beginning. The importer
jumps from BEATS back to LEAD_IN, where the two are the same music, so the loop
has no seam however the file is compressed. Needs numpy and scipy.
"""
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100
LEAD_IN = 4  # beats
LOUDNESS = -17.0  # dB, root mean square
D2 = 73.416


def band(x, low=None, high=None, order=2):
    if low and high:
        sos = butter(order, [low, high], "bandpass", fs=SR, output="sos")
    elif low:
        sos = butter(order, low, "highpass", fs=SR, output="sos")
    else:
        sos = butter(order, high, "lowpass", fs=SR, output="sos")
    return sosfilt(sos, x)


def hz(semitones, root=D2):
    return root * 2.0 ** (semitones / 12.0)


# --- strings -------------------------------------------------------------------

_plucks = {}


def pluck(freq, seconds, muted, seed):
    key = (round(freq, 3), int(seconds * 1000), muted, seed)
    if key in _plucks:
        return _plucks[key]
    rng = np.random.default_rng(seed * 7919 + int(freq * 10))
    n = int(seconds * SR)
    period = SR / freq
    whole = int(period - 0.5)
    frac = period - 0.5 - whole
    x = np.zeros(n)
    burst = band(rng.uniform(-1, 1, whole + 1), high=2600 if muted else 5200, order=1)
    # Picked near the bridge, which hollows the tone out.
    burst = burst - 0.7 * np.roll(burst, max(1, whole // 7))
    x[: whole + 1] = burst[:n] if n < whole + 1 else burst
    # A palm on the bridge is a string that forgets faster.
    keep = 0.5 ** (1.0 / (freq * (0.036 if muted else 1.6)))
    a = np.zeros(whole + 3)
    a[0] = 1.0
    a[whole] -= keep * 0.5 * (1 - frac)
    a[whole + 1] -= keep * 0.5
    a[whole + 2] -= keep * 0.5 * frac
    y = lfilter([1.0], a, x)
    y /= np.max(np.abs(y)) + 1e-9
    fade = min(n, 1100 if muted else 260)
    y[-fade:] *= np.linspace(1, 0, fade)
    _plucks[key] = y
    return y


class Track:
    def __init__(self, steps, step):
        self.step = step
        self.size = steps * step
        self.buf = np.zeros(self.size + SR * 4)

    def add(self, at, sound, gain=1.0):
        i = max(0, int(at * self.step))
        end = min(len(self.buf), i + len(sound))
        self.buf[i:end] += sound[: end - i] * gain

    # Whatever rang on past the end belongs to the beginning.
    def wrapped(self):
        out = self.buf[: self.size].copy()
        tail = self.buf[self.size:]
        out[: len(tail)] += tail
        return out


def cabinet(x):
    y = band(x, low=95, order=2)
    y = y + 0.9 * band(y, 1500, 3400, 1) - 0.45 * band(y, 380, 640, 1)
    return band(y, high=4700, order=4)


def amp(x, drive):
    # Two stages, like a real one, with the mud taken out between them.
    y = np.tanh(band(x, low=110, order=1) * drive)
    return cabinet(np.tanh((y + 0.12) * 2.4) - np.tanh(0.12 * 2.4))


# A bar of riff is sixteen cells: a number is a palm-muted chug on that fret, a
# number with "o" is let ring, "-" holds it, "." is silence.
def riff_notes(bars):
    cells = [c for bar in bars for c in bar.split()]
    i = 0
    while i < len(cells):
        cell = cells[i]
        if cell in ".-":
            i += 1
            continue
        length = 1
        while i + length < len(cells) and cells[i + length] == "-":
            length += 1
        yield i, int(cell.rstrip("o")), "o" in cell, length
        i += length


def guitar(track, start, bars, seed, tight, root=D2):
    rng = np.random.default_rng(seed)
    for at, fret, ring, length in riff_notes(bars):
        seconds = (length * track.step) / SR + (0.03 if ring else 0.0)
        late = rng.uniform(-0.02, 0.05) * (1 - tight)
        size = rng.uniform(0.88, 1.0)
        for add, gain in ((0, 1.0), (7, 0.85), (12, 0.55 if ring else 0.25)):
            track.add(start + at + late, pluck(hz(fret + add, root) * (1 + (seed % 5 - 2) * 0.0009), seconds if ring else seconds * 0.74, not ring, seed + add), gain * size)


# --- everything else -------------------------------------------------------------

def env(n, fall):
    return np.exp(-np.arange(n) / SR / fall)


def drums(seed=5):
    rng = np.random.default_rng(seed)
    kit = {}
    n = int(0.34 * SR)
    t = np.arange(n) / SR
    sweep = 54 + 160 * np.exp(-t / 0.022)
    body = np.sin(2 * np.pi * np.cumsum(sweep) / SR) * env(n, 0.105)
    click = band(rng.uniform(-1, 1, n), 2200, 7000) * env(n, 0.006)
    kit["kick"] = np.tanh((body * 1.5 + click * 1.3) * 1.7)
    n = int(0.42 * SR)
    t = np.arange(n) / SR
    shell = np.sin(2 * np.pi * (188 * t + 6 * (1 - np.exp(-t / 0.02)))) * env(n, 0.06) + 0.5 * np.sin(2 * np.pi * 331 * t) * env(n, 0.04)
    wires = band(rng.normal(0, 1, n), 900, 9000, 1) * env(n, 0.085)
    room = band(rng.normal(0, 1, n), 300, 4200, 1) * env(n, 0.20) * 0.30
    kit["snare"] = np.tanh((shell * 0.95 + wires * 0.42 + room) * 1.6)
    n = int(0.07 * SR)
    kit["hat"] = band(rng.normal(0, 1, n), low=7200, order=3) * env(n, 0.016) * 0.5
    n = int(0.36 * SR)
    kit["open"] = band(rng.normal(0, 1, n), low=6200, order=3) * env(n, 0.11) * 0.5
    n = int(2.0 * SR)
    kit["crash"] = band(rng.normal(0, 1, n), low=3600, order=2) * env(n, 0.52) * 0.5
    for i, f in enumerate((150, 112, 82)):
        n = int(0.42 * SR)
        t = np.arange(n) / SR
        kit["tom%d" % i] = np.tanh(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.8 * np.exp(-t / 0.03))) / SR) * env(n, 0.13) * 1.8)
    # Somebody downstairs has a hammer.
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    kit["anvil"] = sum(np.sin(2 * np.pi * f * t + i) * env(n, d) for i, (f, d) in enumerate(((523, 0.20), (1187, 0.26), (1741, 0.15), (2689, 0.10), (4133, 0.05)))) * 0.24
    return kit


GROOVES = {
    #         1 e & a 2 e & a 3 e & a 4 e & a
    "drive": {"kick": "x..x..x.x..x..x.", "snare": "....x.......x...", "hat": "x.x.x.x.x.x.x.x."},
    "gallop": {"kick": "x.xxx.xxx.xxx.xx", "snare": "....x.......x...", "open": "x...x...x...x..."},
    "blast": {"kick": "x.x.x.x.x.x.x.x.", "snare": "..x...x...x...x.", "open": "x...x...x...x..."},
    "half": {"kick": "x.....x...x.....", "snare": "........x.......", "open": "x...x...x...x...", "anvil": "............x..."},
    "stomp": {"kick": "x...x...x...x...", "snare": "....x.......x..x", "hat": "..x...x...x...x.", "anvil": "..x.......x....."},
    "fill": {"kick": "x...x...x...x...", "snare": "x..xx.x.........", "tom0": "........xx......", "tom1": "..........xx....", "tom2": "............xxxx"},
}
LEVEL = {"kick": 0.78, "snare": 0.88, "hat": 0.34, "open": 0.36, "crash": 0.62, "tom0": 0.7, "tom1": 0.75, "tom2": 0.8, "anvil": 0.42}


def lead(notes, step, seed):
    """[(step, length, semitones above D4)] sung on two detuned saws."""
    total = max(a + b for a, b, _ in notes) * step + SR
    out = np.zeros(total)
    for at, length, tone in notes:
        n = int(length * step * 0.97)
        t = np.arange(n) / SR
        wobble = 1 + 0.006 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 0.14) / 0.2, 0, 1)
        f = hz(tone, D2 * 4) * wobble * (1 - 0.03 * np.exp(-t / 0.02))
        wave = np.zeros(n)
        for k, off in enumerate((0.9965, 1.0, 1.0042)):
            phase = np.cumsum(f * off) / SR + 0.31 * k * (seed + 1)
            wave += 2 * (phase % 1.0) - 1
        shape = np.minimum(1, t / 0.008) * np.minimum(1, (n - np.arange(n)) / (0.03 * SR))
        out[at * step: at * step + n] += wave * shape * 0.33
    return band(np.tanh(out * 2.6), 260, 3300, 2)


def choir(chords, step, seed):
    """[(step, length, [semitones])]: a lot of low voices, a long way off."""
    rng = np.random.default_rng(seed)
    total = max(a + b for a, b, _ in chords) * step + SR
    out = np.zeros(total)
    for at, length, tones in chords:
        n = int(length * step)
        t = np.arange(n) / SR
        wave = np.zeros(n)
        for tone in tones:
            for _ in range(4):
                f = hz(tone, D2 * 2) * (1 + rng.uniform(-0.006, 0.006))
                phase = f * t + 0.12 * np.sin(2 * np.pi * rng.uniform(4.3, 5.6) * t + rng.uniform(0, 6)) + rng.uniform()
                wave += 2 * (phase % 1.0) - 1
        shape = np.minimum(1, t / 0.12) * np.minimum(1, (n - np.arange(n)) / (0.14 * SR))
        out[at * step: at * step + n] += wave * shape / (4 * len(tones))
    return band(out, 420, 760, 1) + 0.7 * band(out, 950, 1350, 1) + 0.25 * band(out, 2300, 3000, 1)


def hall(x, seconds, seed):
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    tail = band(rng.normal(0, 1, n), 220, 5200, 1) * env(n, seconds / 5.0)
    tail[: int(0.012 * SR)] = 0
    tail /= np.sqrt(np.sum(tail ** 2))
    return fftconvolve(x, tail)


# --- the songs -------------------------------------------------------------------

A1 = "0 0 0o - 0 0 3o - 0 0 0 1o - - 0 0"
A2 = "0 0 0o - 0 0 6o - 5o - - 3o - - 1o -"
B1 = "0 . 0 0 0 . 0 0 8o - - - 7o - - -"
B2 = "0 . 0 0 0 . 0 0 1o - - - 3o - 1o -"
C = ["0o - - - 0 0 0 0 0o - - - 0 0 0 0", "8o - - - 8 8 8 8 8o - - - 8 8 8 8", "3o - - - 3 3 3 3 3o - - - 3 3 3 3", "1o - - - 1 1 1 1 1o - - - 6o - 5o -"]
HALF = ["0o - - - - - . 0 0 . 1o - - - - -", "0o - - - - - . 0 0 . 6o - - - 5o -"]

COMBAT = {
    "name": "combat", "step": 4410, "root": D2,
    "parts": [
        # bars, groove, riff, extras
        (8, "drive", [A1, A2], ()),
        (8, "gallop", [A1, A2], ("anvil",)),
        (16, "gallop", C, ("lead", "choir")),
        (8, "drive", [B1, B2], ("anvil",)),
        (8, "half", HALF, ("choir",)),
        (8, "blast", [A1, A2], ("lead2",)),
        (8, "gallop", C, ("lead", "choir")),
    ],
    "lead": [(0, 12, 0), (12, 4, 2), (16, 12, 3), (28, 4, 0), (32, 12, 7), (44, 4, 5), (48, 8, 3), (56, 8, 1),
             (64, 12, 0), (76, 4, 2), (80, 12, 8), (92, 4, 7), (96, 8, 5), (104, 8, 3), (112, 12, 6), (124, 4, 1)],
    "lead2": [(i * 8 + k * 2, 2, tone) for i in range(16) for k, tone in enumerate(([0, 3, 7, 8], [0, 3, 6, 5])[i // 2 % 2])],
    "choir": [(0, 16, [0, 7, 12]), (16, 16, [-4, 3, 8]), (32, 16, [3, 7, 10]), (48, 16, [1, 5, 8])],
}

M1 = "0 0 0 0 0o - 1o - 0 0 0 0 0o - 6o -"
M2 = "0 0 0 0 0o - 1o - 5o - 3o - 1o - 0 0"
N1 = "0o - 0 0 3o - 0 0 5o - 0 0 6o - 5o -"
N2 = "0o - 0 0 3o - 0 0 8o - - - 7o - 6o -"

BOSS = {
    "name": "boss", "step": 3969, "root": D2 * 2 ** (-2 / 12.0),
    "parts": [
        (8, "stomp", [M1, M2], ("choir",)),
        (8, "gallop", [M1, M2], ("anvil", "choir")),
        (8, "blast", [N1, N2], ("lead2",)),
        (8, "half", HALF, ("choir", "lead")),
        (8, "gallop", [N1, N2], ("lead2", "anvil")),
        (16, "gallop", C, ("lead", "choir")),
        (8, "blast", [M1, M2], ("choir",)),
    ],
    "lead": [(0, 8, 12), (8, 8, 11), (16, 12, 8), (28, 4, 7), (32, 8, 6), (40, 8, 5), (48, 16, 1),
             (64, 8, 0), (72, 8, 3), (80, 12, 8), (92, 4, 11), (96, 16, 12), (112, 8, 6), (120, 8, 1)],
    "lead2": [(i * 4 + k, 1, tone) for i in range(32) for k, tone in enumerate(([0, 6, 12, 6], [1, 7, 13, 7], [0, 6, 12, 6], [3, 8, 11, 8])[i // 4 % 4])],
    "choir": [(0, 16, [0, 6, 12]), (16, 16, [1, 7, 13]), (32, 16, [0, 6, 12]), (48, 16, [-1, 5, 8])],
}


def make(song):
    step = song["step"]
    bars = sum(p[0] for p in song["parts"])
    steps = bars * 16
    kit = drums()
    left, right, bass = (Track(steps, step) for _ in range(3))
    hits = {k: Track(steps, step) for k in kit}
    sing, voices = Track(steps, step), Track(steps, step)
    at = 0
    for index, (count, groove, riff, extras) in enumerate(song["parts"]):
        lines = [riff[i % len(riff)] for i in range(count)]
        guitar(left, at, lines, 11, 0.4, song["root"])
        guitar(right, at, lines, 23, 0.4, song["root"])
        for cell, fret, ring, length in riff_notes(lines):
            n = int(length * step * (1.0 if ring else 0.8))
            t = np.arange(n) / SR
            f = hz(fret, song["root"]) * 0.5
            wave = np.sin(2 * np.pi * f * t) + 0.55 * np.sin(4 * np.pi * f * t) + 0.3 * np.sin(6 * np.pi * f * t)
            bass.add(at + cell, np.tanh(wave * 1.3) * np.minimum(1, t / 0.004) * np.minimum(1, (n - np.arange(n)) / 300))
        for bar in range(count):
            last = bar == count - 1
            for name, line in GROOVES["fill" if last else groove].items():
                for k, mark in enumerate(line):
                    if mark == "x" and not (name == "anvil" and "anvil" not in extras and groove != "half"):
                        accent = 1.0 if k % 4 == 0 or name in ("snare", "kick") else 0.72
                        hits[name].add(at + bar * 16 + k, kit[name], accent)
            if "anvil" in extras and bar % 2 == 1:
                hits["anvil"].add(at + bar * 16 + 14, kit["anvil"])
            if bar == 0 or (bar % 4 == 0 and groove in ("gallop", "blast")):
                hits["crash"].add(at + bar * 16, kit["crash"])
        for name in ("lead", "lead2"):
            if name in extras:
                phrase = song[name]
                for again in range(0, count, 8):
                    sing.add(at + again * 16, lead(phrase, step, 1) * (0.62 if name == "lead2" else 1.0))
        if "choir" in extras:
            for again in range(0, count, 4):
                voices.add(at + again * 16, choir(song["choir"], step, 3 + again), 1.0)
        at += count * 16

    def ready(track, gain):
        x = track.wrapped()
        return x * gain / (np.sqrt(np.mean(x ** 2)) + 1e-9)

    # Filters and reverb have memory too, so everything is run twice round and
    # the second lap is kept.
    def lap(x, work):
        return work(np.concatenate([x, x]))[len(x): 2 * len(x)]

    mix = np.zeros((left.size, 2))
    kick = hits["kick"].wrapped()
    dip = 1.0 - 0.45 * np.clip(lap(np.abs(kick), lambda x: band(x, high=9, order=1)) * 3.2, 0, 1)
    guitars = [lap(ready(t, 0.22), lambda x: amp(x, 5.5)) for t in (left, right)]
    for side, g in enumerate(guitars):
        g = g / np.sqrt(np.mean(g ** 2))
        mix[:, side] += g * 0.205 * dip
        mix[:, 1 - side] += g * 0.034 * dip
    low = lap(ready(bass, 1.0), lambda x: band(x, high=420, order=2))
    mix += (low * 0.092 * dip)[:, None]
    drum = np.zeros(left.size)
    for name, track in hits.items():
        x = track.wrapped() * LEVEL[name] * 0.62
        pan = {"hat": 0.25, "open": -0.3, "tom0": 0.3, "tom2": -0.3, "anvil": 0.45, "crash": -0.2}.get(name, 0.0)
        mix[:, 0] += x * (1 - max(0, pan))
        mix[:, 1] += x * (1 + min(0, pan))
        if name in ("snare", "tom0", "tom1", "tom2", "anvil"):
            drum += x
    wet = [lap(drum, lambda x, s=s: hall(x, 0.9, s)) for s in (1, 2)]
    line, sung = ready(sing, 1.0), ready(voices, 1.0)
    echo = np.roll(line, 6 * step) * 0.38 + np.roll(line, 12 * step) * 0.16
    for side in range(2):
        mix[:, side] += wet[side] * 0.16
        mix[:, side] += (line * 0.115 + (echo if side else np.roll(echo, 3 * step)) * 0.085) * dip
        mix[:, side] += (sung * 0.075 + lap(sung, lambda x: hall(x, 1.8, 7 + side)) * 0.075) * dip
    # Glue: one slow hand on the fader, then a soft ceiling.
    level = np.sqrt(np.maximum(lap(np.mean(mix ** 2, axis=1), lambda x: band(x, high=4, order=1)), 1e-6))
    mix *= np.minimum(1.0, (0.26 / level) ** 0.45)[:, None]
    for side in range(2):
        mix[:, side] = lap(mix[:, side], lambda x: band(x, low=46))
    mix = np.tanh(mix * 1.15)
    # Same loudness for every song, with the room to breathe left in.
    mix *= 10 ** (LOUDNESS / 20) / np.sqrt(np.mean(mix ** 2))
    assert np.max(np.abs(mix)) < 0.95
    beats = bars * 4
    over = (LEAD_IN + 2) * 4 * step
    whole = np.concatenate([mix, mix[:over]])
    return whole, beats, 60.0 * SR / (4 * step)


if __name__ == "__main__":
    folder = sys.argv[1]
    for song in (COMBAT, BOSS):
        audio, beats, bpm = make(song)
        wavfile.write("%s/%s.wav" % (folder, song["name"]), SR, (audio * 32767).astype(np.int16))
        print("%s: %.1f s, loop at beat %d back to %d, %.4f bpm, offset %.4f s" % (song["name"], len(audio) / SR, beats + LEAD_IN, LEAD_IN, bpm, LEAD_IN * 60.0 / bpm))
