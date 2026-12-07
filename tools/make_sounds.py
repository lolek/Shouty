#!/usr/bin/env python3
"""Synthesizes Shouty's sound packs into Resources/Sounds/<pack>-on.wav / -off.wav.

Every sound is generated from scratch here (no samples), so the files are
original and covered by the project's MIT license.
Requires numpy + scipy.  Usage: python3 tools/make_sounds.py
"""
from pathlib import Path
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "Resources" / "Sounds"
rng = np.random.default_rng(7)


# ---------- helpers ----------

def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, attack=0.01, release=0.05, curve=1.0):
    e = np.ones(n)
    a = max(1, int(SR * attack))
    r = max(1, int(SR * release))
    e[:a] = np.linspace(0, 1, a)
    e[-r:] *= np.linspace(1, 0, r) ** curve
    return e


def phase(freq):
    """Integrate an instantaneous-frequency curve into phase."""
    return 2 * np.pi * np.cumsum(freq) / SR


def saw(ph):
    return 2 * ((ph / (2 * np.pi)) % 1.0) - 1


def square(ph, duty=0.5):
    return np.where(((ph / (2 * np.pi)) % 1.0) < duty, 1.0, -1.0)


def lowpass(x, cutoff, order=4):
    return sosfilt(butter(order, cutoff, fs=SR, output="sos"), x)


def bandpass(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def silence(dur):
    return np.zeros(int(SR * dur))


def finish(x, rms=0.24, peak=0.89):
    """Even out loudness across packs (RMS target), never exceeding the peak."""
    x = x - np.mean(x)
    x = x * (rms / (np.sqrt(np.mean(x ** 2)) + 1e-9))
    x = x * min(1.0, peak / (np.max(np.abs(x)) + 1e-9))
    fade = int(SR * 0.004)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    return x


# ---------- Slide whistle ----------

def whistle(f0, f1, dur):
    t = t_axis(dur)
    k = t / dur
    glide = f0 * (f1 / f0) ** (k ** 0.8)                  # exponential glide
    vib = 1 + 0.012 * np.sin(2 * np.pi * 7 * t)            # slight wobble
    ph = phase(glide * vib)
    tone = np.sin(ph) + 0.18 * np.sin(2 * ph) + 0.05 * np.sin(3 * ph)
    breath = bandpass(rng.standard_normal(len(t)), 1500, 6000) * 0.06
    return (tone + breath) * env(len(t), 0.015, 0.06)


# ---------- Air horn / sad trombone ----------

def horn_blast(dur, base=415.0):
    t = t_axis(dur)
    droop = 1 - 0.03 * (t / dur)                           # pitch sags a bit
    x = np.zeros(len(t))
    for ratio, detune in ((1.0, 0.0), (1.26, 1.5), (1.5, -1.2), (2.0, 0.8)):
        x += saw(phase(base * ratio * droop + detune))
    x = lowpass(x, 3200)
    x = np.tanh(2.2 * x / 4)                               # a bit of grit
    return x * env(len(t), 0.008, 0.04)


def trombone_note(freq, dur, wah=True, vibrato=False):
    t = t_axis(dur)
    f = np.full(len(t), float(freq))
    if vibrato:
        f *= 1 + 0.025 * np.sin(2 * np.pi * 6 * t) * np.clip(t / 0.15, 0, 1)
    x = saw(phase(f)) + 0.5 * saw(phase(f * 1.003))
    # "wah": filter opens then closes over the note
    out = np.zeros(len(t))
    block = 128
    zi = np.zeros((1, 2))
    for i in range(0, len(t), block):
        k = i / len(t)
        cutoff = 500 + (1800 * np.sin(np.pi * k) if wah else 1200)
        sos = butter(2, cutoff, fs=SR, output="sos")
        out[i:i + block], zi = sosfilt(sos, x[i:i + block], zi=zi)
    return out * env(len(t), 0.02, 0.08)


# ---------- Arcade (8-bit) ----------

def arcade(notes, step=0.055, last=0.16):
    parts = []
    for i, n in enumerate(notes):
        d = last if i == len(notes) - 1 else step
        t = t_axis(d)
        f = 440 * 2 ** ((n - 69) / 12)
        x = square(phase(np.full(len(t), f)), 0.25) * 0.6
        parts.append(x * env(len(t), 0.002, 0.02 if i < len(notes) - 1 else 0.1))
    return np.concatenate(parts)


# ---------- Boing / bloop ----------

def boing(dur=0.55):
    t = t_axis(dur)
    f = 180 * (1 + 0.9 * np.exp(-t * 9))                   # pitch drops in
    f *= 1 + 0.35 * np.exp(-t * 5) * np.sin(2 * np.pi * 14 * t)   # springy wobble
    ph = phase(f)
    x = np.sin(ph) + 0.3 * np.sin(2 * ph)
    return x * np.exp(-t * 4.5) * env(len(t), 0.003, 0.05)


def bloop(dur=0.22):
    t = t_axis(dur)
    f = 1100 * np.exp(-t * 14) + 220
    x = np.sin(phase(f))
    return x * np.exp(-t * 12) * env(len(t), 0.002, 0.03)


# ---------- build packs ----------

def packs():
    return {
        "whistle": (
            whistle(650, 2100, 0.34),                      # fiiiuuup!
            whistle(1900, 420, 0.42),                      # fiuuuuu…
        ),
        "horn": (
            np.concatenate([horn_blast(0.11), silence(0.045), horn_blast(0.32)]),   # BWAP-BWAAAP
            np.concatenate([trombone_note(311, 0.15), trombone_note(294, 0.15),
                            trombone_note(277, 0.15), trombone_note(262, 0.42, vibrato=True)]),  # wah-wah-wah-waaah
        ),
        "arcade": (
            arcade([72, 76, 79, 84]),                      # power-up
            arcade([84, 79, 76, 67], last=0.2),            # power-down
        ),
        "boing": (
            boing(),
            bloop(),
        ),
    }


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (on, off) in packs().items():
        for kind, x in (("on", on), ("off", off)):
            path = OUT / f"{name}-{kind}.wav"
            wavfile.write(path, SR, (finish(x) * 32767).astype(np.int16))
            print(f"{path.name}: {len(x) / SR:.2f}s")


if __name__ == "__main__":
    main()
