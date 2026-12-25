#!/usr/bin/env python3
"""Synthesises all sound effects and music. Original work; rerun after editing."""
import subprocess, tempfile, wave
from pathlib import Path
import numpy as np

SR = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(2002)

def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, p=4.0):
    e = (1 - np.linspace(0, 1, n)) ** p
    k = max(1, int(a * SR)); e[:k] *= np.linspace(0, 1, k); return e
def sine(f, d): return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(f, t(d).shape)) / SR)
def noise(d): return rng.uniform(-1, 1, len(t(d)))
def lowpass(x, k):
    c = np.cumsum(np.insert(x, 0, 0)); y = (c[k:] - c[:-k]) / k
    return np.pad(y, (0, len(x) - len(y)))
def sweep(a, b, d): return np.linspace(a, b, len(t(d)))

def write(name, x, peak=0.85):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        with wave.open(f.name, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-c:a", "libvorbis",
                        "-q:a", "3", str(OUT / f"{name}.ogg")], check=True)

def fx():
    def hit(f0, d, nz): return (sine(sweep(f0, 40, d), d) + nz * lowpass(noise(d), 4)) * env(len(t(d)))
    write("punch", hit(170, .12, 1.2)); write("heavy", hit(110, .3, 1.6))
    write("hurt", hit(300, .2, .6)); write("land", hit(80, .15, .8), .6)
    write("step", lowpass(noise(.06), 10) * env(len(t(.06))), .35)
    write("jump", sine(sweep(160, 420, .14), .14) * env(len(t(.14)), p=2), .4)
    write("web", (noise(.18) - lowpass(noise(.18), 3)) * env(len(t(.18))) + .4 * sine(sweep(1500, 300, .18), .18) * env(len(t(.18))), .6)
    write("whoosh", lowpass(noise(.45), 8) * np.sin(np.linspace(0, np.pi, len(t(.45)))) ** 2, .5)
    write("climb", lowpass(noise(.07), 5) * env(len(t(.07))), .25)
    write("gun", noise(.22) * env(len(t(.22)), p=7) + sine(sweep(300, 50, .22), .22) * env(len(t(.22))), .7)
    write("boom", (lowpass(noise(.9), 14) * 3 + sine(sweep(90, 30, .9), .9)) * env(len(t(.9)), p=3))
    write("pickup", np.concatenate([sine(f, .07) * env(len(t(.07)), p=1) for f in (660, 880, 1320)]), .5)
    write("danger", np.concatenate([sine(f, .06) for f in (1240, 1660)]), .35)
    write("move", sine(520, .04) * env(len(t(.04))), .35)
    write("select", np.concatenate([sine(f, .06) * env(len(t(.06)), p=1) for f in (440, 740)]), .45)
    write("blip", np.sign(sine(300, .035)) * env(len(t(.035)), p=1), .18)
    write("machine", np.sign(sine(55, .8)) * .4 + lowpass(noise(.8), 20), .4)
    write("alien", sine(400 + 250 * sine(7, .7), .7) * env(len(t(.7)), .05, 1.5), .45)

def note(n): return 440 * 2 ** ((n - 69) / 12)
def saw(f, d): return 2 * ((t(d) * f) % 1) - 1

def place(buf, x, at):
    i = int(at * SR) % len(buf); idx = (i + np.arange(len(x))) % len(buf)
    np.add.at(buf, idx, x)

def song(name, bpm, bars, drums, bass, lead, pad, seed):
    r = np.random.default_rng(seed)
    beat = 60 / bpm; step = beat / 4; buf = np.zeros(int(SR * beat * 4 * bars))
    kick = sine(sweep(130, 40, .2), .2) * env(len(t(.2)), p=3)
    snare = (noise(.18) * .8 + sine(190, .18) * .5) * env(len(t(.18)), p=4)
    hat = (noise(.05) - lowpass(noise(.05), 3)) * env(len(t(.05)))
    drum = (sine(sweep(220, 110, .25), .25) + .3 * noise(.25)) * env(len(t(.25)), p=5)
    # Phrygian dominant on D: the ceremonial colour of the score.
    scale = [0, 1, 4, 5, 7, 8, 10, 12]
    roots = [0, 0, 1, 0, 5, 4, 1, 0]
    motif = [int(x) for x in r.integers(0, 8, 8)]
    for bar in range(bars):
        t0 = bar * beat * 4; root = 38 + roots[bar % 8]
        for s in range(16):
            at = t0 + s * step
            if drums == "break":
                if s in (0, 3, 10): place(buf, kick * .9, at)
                if s in (4, 12) or (s == 15 and bar % 2): place(buf, snare * .55, at)
                if s % 2 == 0: place(buf, hat * .22, at)
            elif drums == "industrial":
                if s % 4 == 0: place(buf, kick, at)
                if s in (4, 12): place(buf, np.round(snare * 3) / 3 * .6, at)
                place(buf, hat * (.3 if s % 4 == 2 else .12), at)
                if s in (7, 14): place(buf, sine(sweep(900, 700, .09), .09) * env(len(t(.09))) * .3, at)
            elif drums == "ritual":
                if s in (0, 6, 8): place(buf, drum * .6, at)
                if s in (11, 14): place(buf, drum * .25, at)
            if bass and s in bass:
                f = note(root - 0); d = step * 1.6
                place(buf, lowpass(saw(f, d), 9) * env(len(t(d)), p=1) * .55, at)
            if lead and s % 2 == 0 and (bar % 4) >= 2:
                k = motif[(s // 2 + bar) % 8]
                if r.random() < .7:
                    f = note(62 + scale[k]); d = step * 2.4
                    x = (sine(f, d) + .35 * sine(f * 2, d) + .15 * saw(f * 1.005, d)) * env(len(t(d)), .02, 1.5) * lead
                    place(buf, x, at); place(buf, x * .35, at + step * 3)
        if pad:
            d = beat * 4
            x = sum(lowpass(saw(note(root + 12 + i) * det, d), 14) for i in (0, 7, 13 if roots[bar % 8] == 1 else 12) for det in (1, 1.006))
            place(buf, x * np.sin(np.linspace(0, np.pi, len(x))) ** .5 * pad, t0)
    buf = np.tanh(buf * 1.3)
    write(name, np.round(buf * 90) / 90, .6)

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    fx()
    song("music_menu", 72, 8, "ritual", (0, 8), .22, .11, 3)
    song("music_sanctuary", 84, 8, "ritual", (0, 6, 8), .3, .09, 7)
    song("music_city", 138, 16, "break", (0, 3, 6, 10, 13), .22, .04, 11)
    song("music_boss", 150, 16, "industrial", (0, 2, 3, 6, 8, 10, 11, 14), .2, .05, 23)
