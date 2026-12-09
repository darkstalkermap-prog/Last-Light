#!/usr/bin/env python3
"""Synthesises every sound in the game into audio/*.wav (16-bit mono, 22.05 kHz).

Everything is generated from sine waves and filtered noise so the project has
no third-party audio. Re-run to regenerate:

    python3 tools/gen_audio.py
"""
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
rng = np.random.default_rng(7)


def save(name, x, peak=0.85):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    data = (x * 32767).astype("<i2")
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def t(dur):
    return np.arange(int(SR * dur)) / SR


def noise(dur, lo, hi, soft=0.15):
    """Band-limited noise built in the frequency domain, so it loops cleanly."""
    n = int(SR * dur)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    w_lo = max(lo * soft, 1.0)
    w_hi = max(hi * soft, 1.0)
    mask = 1 / (1 + np.exp(-(f - lo) / w_lo)) * 1 / (1 + np.exp((f - hi) / w_hi))
    x = np.fft.irfft(spec * mask, n)
    return x / (np.max(np.abs(x)) or 1)


def env(dur, a=0.01, d=None, curve=4.0):
    """Fast attack, exponential decay."""
    x = t(dur)
    d = d or dur
    e = np.exp(-curve * x / d)
    e *= np.clip(x / a, 0, 1)
    e *= np.clip((dur - x) / 0.01, 0, 1)
    return e


def swell(dur, a, r):
    x = t(dur)
    return np.clip(x / a, 0, 1) * np.clip((dur - x) / r, 0, 1)


def sine(f, dur, phase=0.0):
    return np.sin(2 * np.pi * f * t(dur) + phase)


def reed(f, dur, vib=5.0, depth=0.004):
    """A wheezy concertina-like tone: odd-heavy harmonics with slow tremolo."""
    x = t(dur)
    ph = 2 * np.pi * f * x + depth * f * np.sin(2 * np.pi * vib * x) / vib * 2 * np.pi
    y = np.zeros_like(x)
    for h, amp in ((1, 1.0), (2, 0.35), (3, 0.5), (4, 0.15), (5, 0.25), (6, 0.08), (7, 0.1)):
        if f * h < SR / 2.2:
            y += amp * np.sin(h * ph)
    return y * (0.85 + 0.15 * np.sin(2 * np.pi * 3.1 * x))


def mix_into(buf, x, at, gain=1.0, wrap=False):
    i = int(at * SR)
    n = len(x)
    if wrap:
        idx = (np.arange(n) + i) % len(buf)
        np.add.at(buf, idx, x * gain)
    else:
        n = min(n, len(buf) - i)
        if n > 0:
            buf[i:i + n] += x[:n] * gain


def note(name):
    names = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    semi = names[name[0]]
    rest = name[1:]
    if rest.startswith("#"):
        semi += 1
        rest = rest[1:]
    if rest.startswith("b"):
        semi -= 1
        rest = rest[1:]
    octave = int(rest)
    return 440.0 * 2 ** ((semi - 9) / 12 + (octave - 4))


# ------------------------------------------------------------------ loops
def sea(dur=12.0):
    x = t(dur)
    a = noise(dur, 150, 1400)
    b = noise(dur, 600, 4000)
    wave1 = 0.55 + 0.45 * np.sin(2 * np.pi * x / 6.0)
    wave2 = 0.5 + 0.5 * np.sin(2 * np.pi * x / 4.0 + 1.3) ** 2
    return a * wave1 * 0.9 + b * wave2 * wave2 * 0.28


def wind_day(dur=12.0):
    x = t(dur)
    w = noise(dur, 250, 900) * (0.5 + 0.3 * np.sin(2 * np.pi * x / 12.0) + 0.2 * np.sin(2 * np.pi * x / 4.0 + 2))
    buf = w * 0.5 + sea(dur) * 0.35
    for at, pitch in ((2.1, 1.0), (2.55, 1.06), (7.9, 0.92)):
        mix_into(buf, gull_cry(pitch) * 0.12, at)
    return buf


def drone(dur=16.0):
    x = t(dur)
    y = np.zeros_like(x)
    for f, amp in ((55.0, 1.0), (55.25, 0.7), (82.5, 0.45), (110.125, 0.3), (164.875, 0.12)):
        y += amp * np.sin(2 * np.pi * f * x + rng.uniform(0, 6.28))
    y *= 0.8 + 0.2 * np.sin(2 * np.pi * x / 8.0)
    return y + noise(dur, 60, 220) * 0.25


def pulse(dur=8.0):
    buf = np.zeros(int(SR * dur))
    for beat in range(8):
        x = t(0.5)
        thump = np.sin(2 * np.pi * (62 * x - 20 * x * x)) * np.exp(-9 * x)
        mix_into(buf, thump, beat * 1.0)
        mix_into(buf, thump * 0.55, beat * 1.0 + 0.28)
    return buf


def strings(dur=16.0):
    x = t(dur)
    y = np.zeros_like(x)
    chords = [("A2", "E3", "C4"), ("A2", "F3", "C4"), ("G2", "D3", "B3"), ("A2", "E3", "B3")]
    seg = dur / len(chords)
    for i, ch in enumerate(chords):
        e = np.clip((x - i * seg) / 1.2, 0, 1) * np.clip((i * seg + seg + 0.8 - x) / 1.6, 0, 1)
        if i == len(chords) - 1:
            e += np.clip((0.8 - x) / 1.6, 0, 1) * 0  # tail is silent at the loop point
        for n in ch:
            f = round(note(n) * dur) / dur
            for det in (-0.19, 0.0, 0.25):
                ph = 2 * np.pi * (f + det) * x
                y += e * (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.22 * np.sin(3 * ph) + 0.1 * np.sin(4 * ph))
    y *= 0.85 + 0.15 * np.sin(2 * np.pi * 5.5 * x)
    return y


# The keeper's tune, in D dorian. (note, beats)
THEME = [
    ("D4", 2), ("F4", 1), ("A4", 3), ("G4", 1), ("F4", 1), ("E4", 2), ("D4", 2), (None, 2),
    ("C4", 1), ("D4", 1), ("F4", 2), ("G4", 1), ("A4", 1), ("C5", 3), ("B4", 1), ("A4", 4), (None, 2),
    ("A4", 2), ("G4", 1), ("F4", 1), ("E4", 2), ("C4", 2), ("D4", 1), ("E4", 1), ("F4", 2), ("E4", 1),
    ("D4", 5), (None, 4),
]


def theme(beat=0.5, octave=0.0, drop=0.0, bass=True, tail=2.0, seed=3):
    r = np.random.default_rng(seed)
    total = sum(b for _, b in THEME) * beat
    buf = np.zeros(int(SR * (total + tail)))
    at = 0.0
    for n, beats in THEME:
        d = beats * beat
        if n and r.random() >= drop:
            f = note(n) * 2 ** octave
            x = reed(f, d + 0.35) * swell(d + 0.35, 0.06, 0.3)
            mix_into(buf, x, at, 0.6)
            if bass and beats >= 2:
                fb = f / 2 if f / 2 > 60 else f
                mix_into(buf, reed(fb, d + 0.5) * swell(d + 0.5, 0.15, 0.45), at, 0.28)
        at += d
    # fold the tail back onto the start so the loop is seamless
    n_loop = int(SR * total)
    out = buf[:n_loop].copy()
    out[: len(buf) - n_loop] += buf[n_loop:]
    return out


def boss():
    y = theme(beat=0.85, octave=-2.0, bass=False, seed=5)
    dur = len(y) / SR
    x = np.arange(len(y)) / SR
    low = np.sin(2 * np.pi * round(36.7 * dur) / dur * x) * 0.7
    low += np.sin(2 * np.pi * round(55.0 * dur) / dur * x) * 0.4
    beats = np.zeros_like(y)
    n_beats = int(dur / 0.85)
    for b in range(n_beats):
        xx = t(0.4)
        thump = np.sin(2 * np.pi * (70 * xx - 30 * xx * xx)) * np.exp(-10 * xx)
        mix_into(beats, thump, b * dur / n_beats, 0.9 if b % 4 == 0 else 0.45)
    high = theme(beat=0.85, octave=-1.0, drop=0.45, bass=False, seed=9)[: len(y)]
    return y * 0.9 + low * 0.5 + beats * 0.8 + high * 0.3 + np.resize(noise(dur, 80, 300), len(y)) * 0.2


# -------------------------------------------------------------------- sfx
def bell(f=880.0, dur=1.6):
    x = t(dur)
    y = np.zeros_like(x)
    for ratio, amp, dec in ((1.0, 1.0, 3.0), (2.0, 0.5, 4.0), (2.76, 0.45, 5.0), (5.4, 0.25, 8.0), (8.93, 0.12, 12.0)):
        y += amp * np.sin(2 * np.pi * f * ratio * x) * np.exp(-dec * x)
    return y * np.clip(x / 0.002, 0, 1)


def foghorn(f=87.0, dur=2.4):
    x = t(dur)
    y = sum(a * np.sin(2 * np.pi * f * h * x) for h, a in ((1, 1.0), (2, 0.6), (3, 0.4), (4, 0.2), (5, 0.12)))
    return y * swell(dur, 0.25, 0.7)


def footsteps():
    buf = np.zeros(int(SR * 1.5))
    for i in range(3):
        d = 0.22
        squelch = noise(d, 300, 2600) * env(d, 0.01, d, 6)
        thud = sine(90, d) * env(d, 0.005, d, 14)
        mix_into(buf, squelch + thud * 0.8, 0.1 + i * 0.45, 1.0 - i * 0.15)
    return buf


def crabs():
    buf = np.zeros(int(SR * 1.2))
    r = np.random.default_rng(11)
    at = 0.02
    while at < 1.1:
        d = 0.025
        click = noise(d, 2500, 7000) * env(d, 0.001, d, 5)
        mix_into(buf, click, at, r.uniform(0.5, 1.0))
        at += r.uniform(0.03, 0.09)
    return buf


def gull_cry(pitch=1.0, dur=0.5):
    x = t(dur)
    f = (1500 - 500 * (x / dur) ** 2 + 120 * np.sin(2 * np.pi * 22 * x)) * pitch
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph)
    return y * swell(dur, 0.04, 0.2)


def gull():
    buf = np.zeros(int(SR * 1.3))
    mix_into(buf, gull_cry(1.0), 0.0)
    mix_into(buf, gull_cry(1.08), 0.42)
    mix_into(buf, gull_cry(0.96, 0.4), 0.84)
    return buf


def siren_note(dur=2.6):
    x = t(dur)
    f = note("A4")
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * x) * np.clip(x / 0.8, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    y = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph) + 0.4 * np.sin(1.5 * ph) * np.clip(x - 1.0, 0, 1)
    return y * swell(dur, 0.3, 1.0)


def glug():
    buf = np.zeros(int(SR * 1.3))
    for i in range(3):
        d = 0.16
        x = t(d)
        g = np.sin(2 * np.pi * (240 * x + 900 * x * x)) * np.sin(np.pi * x / d) ** 2
        mix_into(buf, g, i * 0.2, 0.7)
    d = 0.5
    thud = sine(55, d) * env(d, 0.004, d, 9) + noise(d, 40, 300) * env(d, 0.004, d, 14) * 0.6
    mix_into(buf, thud, 0.72, 1.4)
    return buf


def surface():
    d = 1.1
    x = t(d)
    bub = np.zeros_like(x)
    r = np.random.default_rng(5)
    for _ in range(9):
        at = r.uniform(0, 0.7)
        dd = 0.07
        xx = t(dd)
        f0 = r.uniform(350, 800)
        b = np.sin(2 * np.pi * (f0 * xx + 2500 * xx * xx)) * np.sin(np.pi * xx / dd) ** 2
        mix_into(bub, b, at, 0.5)
    return bub + noise(d, 200, 1800) * swell(d, 0.3, 0.6) * 0.5


def foam():
    d = 0.9
    return noise(d, 1500, 8000) * env(d, 0.05, d, 4)


def flash():
    d = 0.7
    x = t(d)
    y = noise(d, 2000, 9000) * np.exp(-9 * x) + np.sin(2 * np.pi * (1800 - 1400 * x / d) * x) * np.exp(-7 * x) * 0.5
    return y


def click(f=1400, d=0.07):
    return (noise(d, f, f * 3) * 0.7 + sine(f * 0.5, d) * 0.5) * env(d, 0.001, d, 8)


def shutter():
    buf = np.zeros(int(SR * 0.18))
    mix_into(buf, click(700, 0.06), 0.0)
    mix_into(buf, click(1100, 0.05), 0.07, 0.7)
    return buf


def color_switch():
    d = 0.3
    x = t(d)
    return np.sin(2 * np.pi * (500 + 900 * x / d) * x) * env(d, 0.01, d, 5)


def coin():
    buf = np.zeros(int(SR * 0.6))
    mix_into(buf, bell(1760, 0.4), 0.0, 0.7)
    mix_into(buf, bell(2637, 0.5), 0.08, 0.7)
    return buf


def crash():
    d = 1.6
    x = t(d)
    y = noise(d, 80, 1200) * np.exp(-3.5 * x)
    r = np.random.default_rng(2)
    for _ in range(7):
        dd = 0.09
        crack = noise(dd, 500, 3000) * env(dd, 0.002, dd, 6)
        mix_into(y, crack, r.uniform(0, 0.8), r.uniform(0.4, 0.9))
    return y + sine(48, d) * np.exp(-5 * x) * 0.9


def dock():
    buf = np.zeros(int(SR * 1.2))
    for i, n in enumerate(("D5", "A5")):
        mix_into(buf, bell(note(n), 0.9), i * 0.16, 0.7)
    return buf


def thunder():
    d = 3.2
    x = t(d)
    y = noise(d, 30, 400) * np.exp(-1.4 * x) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * x + np.sin(3 * x)))
    y[: int(0.08 * SR)] += noise(0.08, 800, 6000) * env(0.08, 0.001, 0.08, 4) * 0.8
    return y


def tentacle():
    d = 1.0
    x = t(d)
    whoosh = noise(d, 150, 1500) * np.sin(np.pi * np.clip(x / 0.5, 0, 1)) ** 2 * (x < 0.5)
    slam = (sine(42, d) + noise(d, 40, 500) * 0.8) * np.exp(-6 * np.clip(x - 0.45, 0, 9)) * (x >= 0.45)
    return whoosh * 0.6 + slam


def eye_hit():
    d = 1.5
    x = t(d)
    f = 300 * np.exp(-2.2 * x) + 40
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + 0.5 * np.sin(2.01 * ph)) * np.exp(-2.5 * x) + noise(d, 1000, 5000) * np.exp(-8 * x) * 0.4


def eye_blink():
    d = 1.2
    x = t(d)
    return sine(38, d) * swell(d, 0.3, 0.7) + noise(d, 60, 250) * swell(d, 0.4, 0.6) * 0.6


def harbor_bell():
    buf = np.zeros(int(SR * 2.4))
    mix_into(buf, bell(330, 2.2), 0.0)
    mix_into(buf, bell(330, 1.8), 0.5, 0.8)
    return buf


def moths():
    d = 1.0
    x = t(d)
    return noise(d, 900, 4500) * (0.5 + 0.5 * np.sin(2 * np.pi * 34 * x)) * swell(d, 0.2, 0.4)


def knock():
    buf = np.zeros(int(SR * 0.5))
    for i in range(2):
        d = 0.18
        mix_into(buf, (sine(120, d) + noise(d, 100, 900) * 0.7) * env(d, 0.002, d, 10), i * 0.2)
    return buf


def banish():
    d = 1.4
    x = t(d)
    f = 400 + 900 * (x / d) ** 2
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) * 0.6 + noise(d, 2000, 7000) * 0.5) * swell(d, 0.1, 0.9)


def relight():
    buf = np.zeros(int(SR * 1.6))
    for i, n in enumerate(("D4", "A4", "D5", "F5")):
        mix_into(buf, bell(note(n), 1.1), i * 0.12, 0.6)
    return buf


def lamp_out():
    d = 2.5
    x = t(d)
    f = 220 * np.exp(-1.2 * x) + 30
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + 0.3 * np.sin(3 * ph)) * swell(d, 0.05, 1.8)


def page():
    d = 0.45
    x = t(d)
    return noise(d, 1200, 7000) * np.sin(np.pi * x / d) ** 2 * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * x))


def buy():
    buf = np.zeros(int(SR * 0.5))
    mix_into(buf, click(900, 0.06), 0.0)
    mix_into(buf, bell(1320, 0.4), 0.04, 0.6)
    return buf


def deny():
    d = 0.25
    return (sine(140, d) + 0.5 * sine(147, d)) * env(d, 0.005, d, 5)


def tick():
    d = 0.09
    return (noise(d, 1800, 5000) * 0.6 + sine(900, d) * 0.5) * env(d, 0.001, d, 9)


def flee():
    d = 0.8
    x = t(d)
    return noise(d, 300, 2500) * swell(d, 0.05, 0.6) * (0.6 + 0.4 * np.sin(2 * np.pi * 12 * x))


def dawn():
    buf = np.zeros(int(SR * 3.0))
    for i, n in enumerate(("D4", "A4", "F5")):
        d = 2.4
        mix_into(buf, reed(note(n), d) * swell(d, 0.4, 1.4), i * 0.25, 0.5)
    return buf


def main():
    loops = {
        "loop_sea": sea(), "loop_day_wind": wind_day(), "loop_drone": drone(), "loop_pulse": pulse(),
        "loop_strings": strings(), "music_day": theme(), "music_dusk": theme(beat=0.8, drop=0.3, bass=False),
        "music_boss": boss(),
    }
    for k, v in loops.items():
        save(k, v, 0.8)
    sfx = {
        "bell": bell(), "foghorn_far": foghorn(), "foghorn": foghorn(110.0, 1.8), "footsteps": footsteps(),
        "crabs": crabs(), "gull": gull(), "siren": siren_note(), "glug": glug(), "surface": surface(),
        "foam": foam(), "flash": flash(), "shutter": shutter(), "color": color_switch(), "coin": coin(),
        "crash": crash(), "dock": dock(), "thunder": thunder(), "tentacle": tentacle(), "eye_hit": eye_hit(),
        "eye_blink": eye_blink(), "harbor_bell": harbor_bell(), "moths": moths(), "knock": knock(),
        "banish": banish(), "relight": relight(), "lamp_out": lamp_out(), "page": page(), "buy": buy(),
        "deny": deny(), "tick": tick(), "flee": flee(), "click": click(), "dawn": dawn(),
    }
    for k, v in sfx.items():
        save(k, v)
    print(f"{len(loops)} loops, {len(sfx)} effects written")


if __name__ == "__main__":
    main()
