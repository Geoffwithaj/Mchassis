#!/usr/bin/env python3
"""Makes the sounds in assets/sound. Needs numpy and ffmpeg.
  python3 tools/make_sounds.py                    the car's own sounds, all worked out here
  python3 tools/make_sounds.py <folder>           also the two backgrounds, from recordings 523394.mp3 and 717573.mp3 in that folder
Both recordings are CC0 from freesound.org: see assets/sound/SOURCES.md. The voices are layered until no words can be made out."""
import os
import subprocess
import sys
import tempfile
import wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sound")
rng = np.random.default_rng(5)


def write(path, x):
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def save(name, x, peak=0.85):
    write(os.path.join(OUT, name + ".wav"), x / np.abs(x).max() * peak)


def band(n, curve):
    """Noise that repeats without a seam. curve gives the strength at each frequency."""
    f = np.fft.rfftfreq(n, 1 / SR)
    x = np.fft.irfft(curve(np.maximum(f, 1.0)) * np.exp(2j * np.pi * rng.random(len(f))), n)
    return x / x.std()


def hump(f, centre, width):
    return np.exp(-(np.log2(f / centre) / width) ** 2)


def tones(n, base, parts):
    t = np.arange(n) / SR
    return sum(a * np.sin(2 * np.pi * base * k * t + rng.uniform(0, 6.28)) for k, a in parts)


def motor():  # A two-pole rotor at 200 turns a second. Six switching steps a turn give the whine
    n = SR
    x = tones(n, 200, [(1, .30), (2, .55), (3, .22), (4, .20), (6, .85), (8, .12), (12, .38), (18, .16), (24, .08)])
    flutter = 1 + 0.10 * band(n, lambda f: hump(f, 14, 1.0)) * 0.5
    save("motor", x * flutter + 0.10 * band(n, lambda f: hump(f, 2600, 0.8)))


def strain():  # The growl of a motor pulling hard: lower, rougher
    n = SR
    x = tones(n, 200, [(1, .7), (2, .9), (3, .7), (4, .5), (5, .35), (6, .5), (7, .2)])
    save("strain", np.tanh(1.6 * x * (1 + 0.25 * band(n, lambda f: hump(f, 40, 0.8)))))


def gears():  # Plastic teeth meeting 1600 times a second
    n = SR
    turn = 1 + 0.35 * np.sin(2 * np.pi * 80 * np.arange(n) / SR) + 0.15 * np.sin(2 * np.pi * 27 * np.arange(n) / SR)
    x = tones(n, 1600, [(1, .8), (2, .35), (3, .15)]) * turn
    save("gears", x + 0.55 * band(n, lambda f: hump(f, 1900, 0.7)) * turn)


def rolling():
    n = SR * 2
    save("roll_carpet", band(n, lambda f: hump(f, 420, 1.3) + 0.10 * hump(f, 3000, 1.2)) * (1 + 0.12 * band(n, lambda f: hump(f, 20, 1.0))))
    save("roll_asphalt", band(n, lambda f: hump(f, 900, 1.3) + 0.25 * hump(f, 4200, 1.0)) * (1 + 0.15 * band(n, lambda f: hump(f, 35, 1.0))))
    dirt = 0.45 * band(n, lambda f: hump(f, 260, 1.2) + 0.12 * hump(f, 2600, 1.2)) * (1 + 0.3 * band(n, lambda f: hump(f, 12, 1.0)))
    for _ in range(900):  # Grit under the tires and against the shell
        k, long = rng.integers(n), rng.integers(40, 260)
        f0, a = rng.uniform(1500, 6500), rng.uniform(0.1, 1.0) ** 3 * 3.0
        t = np.arange(long)
        dirt[(k + t) % n] += a * np.sin(2 * np.pi * f0 * t / SR) * np.exp(-6.0 * t / long)
    save("roll_dirt", dirt)


def sliding():
    n = SR
    t = np.arange(n) / SR
    wob = 0.6 * np.sin(2 * np.pi * 7 * t) + 0.4 * np.sin(2 * np.pi * 11 * t + 1)
    scrub = band(n, lambda f: hump(f, 1100, 0.55) + 0.5 * hump(f, 2400, 0.5)) * (1 + 0.45 * np.sin(2 * np.pi * 63 * t) * (0.6 + 0.4 * wob))
    save("skid_carpet", scrub)
    tone = sum(a * np.sin(2 * np.pi * f * t + 5.0 * wob * f / 1000) for f, a in ((980, 1.0), (1960, .45), (1310, .5), (2940, .2)))
    save("skid_asphalt", tone * (1 + 0.3 * band(n, lambda f: hump(f, 60, 0.8))) + 0.8 * band(n, lambda f: hump(f, 1500, 0.8)))
    n = SR * 2
    spray = 0.5 * band(n, lambda f: hump(f, 1700, 1.4)) * (1 + 0.4 * band(n, lambda f: hump(f, 18, 1.0)))
    for _ in range(3500):
        k, long = rng.integers(n), rng.integers(30, 160)
        tt = np.arange(long)
        spray[(k + tt) % n] += rng.uniform(0.1, 1.0) ** 3 * 3.5 * np.sin(2 * np.pi * rng.uniform(2000, 8000) * tt / SR) * np.exp(-6.0 * tt / long)
    save("skid_dirt", spray)


def struck(long, modes, click, dull):
    t = np.arange(int(SR * long)) / SR
    x = sum(a * np.exp(-t / d) * np.sin(2 * np.pi * f * t) for f, a, d in modes)
    hit = rng.standard_normal(len(t)) * np.exp(-t / 0.004)
    hit = np.convolve(hit, np.ones(dull) / dull, "same")
    return x + click * hit / np.abs(hit).max()


def in_room(x, long=0.9, wet=0.30):
    """The same knock heard in a hall: a few early echoes and a short tail."""
    n = int(SR * long)
    t = np.arange(n) / SR
    tail = np.convolve(rng.standard_normal(n), np.ones(7) / 7, "same") * np.exp(-t / 0.17) * (t > 0.03) * 0.05
    for at, a in ((0.019, .5), (0.031, .4), (0.047, .35), (0.071, .25)):
        tail[int(at * SR)] += a
    size = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)
    y *= wet * np.abs(x).max() / np.abs(y).max()
    y[:len(x)] += x
    return y * np.minimum(1, (size - np.arange(size)) / (0.05 * SR))


def knocks():
    for i, up in enumerate((1.0, 1.12, 0.90)):  # Car shell against a hollow plastic wall
        x = struck(0.35, [(165 * up, 1.0, .045), (410 * up, .8, .030), (760 * up, .55, .020), (1290 * up, .35, .012), (2300 * up, .2, .007)], 0.9, 5)
        save("knock_%d" % (i + 1), in_room(x))
        save("knock_dry_%d" % (i + 1), x * np.minimum(1, (len(x) - np.arange(len(x))) / (0.02 * SR)))
    land = struck(0.4, [(74, 1.2, .060), (128, .8, .045), (310, .30, .025), (930, .16, .014), (1900, .10, .009)], 0.35, 9)
    for at in (0.045, 0.075):  # Suspension settling
        k = int(at * SR)
        land[k:] += 0.25 * struck(0.4, [(210, .8, .015), (1450, .3, .008)], 0.5, 3)[:len(land) - k]
    save("landing", land)


def bumps():
    for i, up in enumerate((1.0, 1.15, 0.88)):  # Two thin car shells: duller and shorter than a board, with the plastic's crackle
        x = struck(0.30, [(118 * up, 1.0, .030), (245 * up, .9, .022), (520 * up, .45, .014), (980 * up, .22, .008)], 0.55, 9)
        for at, a in ((0.011, .35), (0.024, .22)):
            k = int((at + 0.003 * i) * SR)
            x[k:] += a * struck(0.30, [(690 * up, .5, .007), (1750 * up, .35, .004)], 0.8, 3)[:len(x) - k]
        save("bump_%d" % (i + 1), x * np.minimum(1, (len(x) - np.arange(len(x))) / (0.02 * SR)))


def fetch(folder, number):
    with tempfile.TemporaryDirectory() as d:
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", os.path.join(folder, number + ".mp3"), "-ac", "1", "-ar", str(SR), d + "/x.wav"], check=True)
        with wave.open(d + "/x.wav") as w:
            return np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768.0


def shape(x, curve):
    return np.fft.irfft(np.fft.rfft(x) * curve(np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1.0)), len(x))


def loop(x, start, long, fade=3.0):
    a, n, f = int(start * SR), int(long * SR), int(fade * SR)
    y = x[a:a + n].copy()
    t = np.arange(f) / f
    y[:f] = y[:f] * np.sqrt(t) + x[a + n:a + n + f] * np.sqrt(1 - t)
    return y


def even(x, seconds=2.0):
    """Evens out loud and quiet stretches."""
    k = int(SR * seconds)
    around = np.sqrt(np.convolve(np.r_[x[-k:], x, x[:k]] ** 2, np.ones(k) / k, "same")[k:-k])
    return x / np.maximum(around, 0.3 * around.max()) ** 0.6


def save_ogg(name, x, peak=0.7):
    with tempfile.TemporaryDirectory() as d:
        write(d + "/x.wav", x / np.abs(x).max() * peak)
        subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", d + "/x.wav", "-c:a", "libvorbis", "-q:a", "2", os.path.join(OUT, name + ".ogg")], check=True)


def backgrounds(folder):
    raw = shape(fetch(folder, "523394"), lambda f: 1 / (1 + (120 / f) ** 4) / (1 + (f / 1900) ** 4))
    crowd = sum(np.interp(np.arange(0, 32 * SR) * r + s * SR, np.arange(len(raw)), raw) for r, s in ((1.0, 2), (0.94, 30), (1.07, 52), (0.97, 58)))
    crowd = even(loop(crowd, 0, 28))
    n = len(crowd)
    air = band(n, lambda f: (60 / f) ** 0.9 / (1 + (30 / f) ** 4) / (1 + (f / 900) ** 2)) + 0.15 * np.sin(2 * np.pi * 120 * np.arange(n) / SR)
    save_ogg("hall", crowd / crowd.std() + 0.55 * air)
    birds = shape(fetch(folder, "717573"), lambda f: 1 / (1 + (700 / f) ** 4) / (1 + (f / 12000) ** 6))
    birds = loop(birds, 40, 40)
    n = len(birds)
    wind = band(n, lambda f: hump(f, 230, 1.4)) * (1 + 0.5 * band(n, lambda f: hump(f, 0.25, 0.8)))
    save_ogg("outdoors", birds / birds.std() + 0.45 * wind)


if __name__ == "__main__":
    for make in (motor, strain, gears, rolling, sliding, knocks, bumps):
        make()
    if len(sys.argv) > 1:
        backgrounds(sys.argv[1])
