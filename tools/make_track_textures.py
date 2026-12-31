#!/usr/bin/env python3
"""Paints the venue textures in assets/track. Needs numpy and Pillow; rerun after changing anything here."""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "track")
rng = np.random.default_rng(7)


def noise(h, w, beta, lo=1.0, hi=1e9, stretch=(1.0, 1.0)):
    """Seamless noise, mean 0 and deviation 1. Higher beta is smoother; lo..hi limits the detail in cycles per tile."""
    fy, fx = np.meshgrid(np.fft.fftfreq(h) * h * stretch[0], np.fft.fftfreq(w) * w * stretch[1], indexing="ij")
    f = np.hypot(fx, fy)
    amp = np.where((f >= lo) & (f <= hi), np.maximum(f, 1e-6) ** (-beta / 2), 0.0)
    n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((h, w))) * amp).real
    return (n - n.mean()) / n.std()


def save(name, img):
    img = np.asarray(img)
    if img.ndim == 2:
        img = np.repeat(img[..., None], 3, 2)
    Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, name + ".png"), optimize=True)


def mix(a, b, t):
    return np.asarray(a) * (1 - t[..., None]) + np.asarray(b) * t[..., None]


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def carpet():  # Needle-punch fibre; the game multiplies this by the surface colour, 0.5 being neutral
    fibre = 0.6 * noise(512, 512, 0.6, 20) + 0.5 * noise(512, 512, 1.0, 12, stretch=(1.0, 3.0)) + 0.25 * noise(512, 512, 2.0, 3, 20)
    lint = step(3.0, 4.2, noise(512, 512, 0.8, 30)) * 0.25
    save("carpet", 0.5 + 0.105 * fibre + lint)


def grime():  # Large-scale wear: dusty patches, scuffs and tire marks
    n = 0.03 * noise(512, 512, 2.6, 1, 60)
    img = Image.new("L", (1536, 1536), 0)
    d = ImageDraw.Draw(img)
    for _ in range(46):
        x, y = rng.uniform(512, 1024, 2)
        a = rng.uniform(0, np.pi)
        r, bend = rng.uniform(25, 120), rng.uniform(-0.8, 0.8)
        pts = [(x + r * t * np.cos(a + bend * t), y + r * t * np.sin(a + bend * t)) for t in np.linspace(-1, 1, 14)]
        for ox in (-512, 0, 512):
            for oy in (-512, 0, 512):
                d.line([(px + ox, py + oy) for px, py in pts], fill=int(rng.uniform(40, 150)), width=int(rng.integers(1, 4)))
    scuff = np.asarray(img.filter(ImageFilter.GaussianBlur(1.2)).crop((512, 512, 1024, 1024))) / 255.0
    save("grime", 0.5 + n + 0.16 * scuff * step(-0.6, 0.8, noise(512, 512, 1.5, 4)))


def wall():  # Rolled paint over plaster: a fine stipple, patches where it was touched up, runs and scuffs
    n = 512
    img = 0.915 + 0.012 * noise(n, n, 0.6, 60) + 0.022 * noise(n, n, 2.6, 1, 12) - 0.03 * step(0.6, 0.9, noise(n, n, 2.8, 1, 5))
    img -= 0.05 * step(1.8, 3.2, noise(n, n, 1.4, 3, stretch=(0.25, 1.6))) + 0.10 * step(2.3, 3.4, noise(n, n, 1.7, 5, stretch=(1.0, 0.5)))
    save("wall", img)


def pipe():  # 1.5 m of white plastic channel: clean on top, scuffed at the height of a car's bumper, a joint
    h, w = 128, 2048
    y = np.abs(np.arange(h) / (h - 1) * 2 - 1)[:, None]  # 1 at the floor, 0 on top
    img = np.array([0.90, 0.90, 0.88]) * (1 + 0.018 * noise(h, w, 2.2, 1, stretch=(0.2, 1.0)))[..., None]
    img = mix(img, [0.70, 0.685, 0.64], 0.55 * step(0.55, 1.0, y + 0.06 * noise(h, w, 2.0, 2, stretch=(0.3, 1.0))))  # Dust settles low down
    img = mix(img, [0.30, 0.28, 0.26], 0.6 * step(0.88, 1.02, y))
    big = 2  # Marks are drawn larger, then shrunk, so they stay soft
    rub, cut = Image.new("L", (w * big, h * big), 0), Image.new("L", (w * big, h * big), 0)
    a, b = ImageDraw.Draw(rub), ImageDraw.Draw(cut)
    for _ in range(210):
        side = rng.choice([-1, 1])
        x, high = rng.uniform(0, w), h / 2 + side * h / 2 * np.clip(rng.normal(0.60, 0.13), 0.25, 0.9)
        long, turn = rng.uniform(4, 60) ** 1.0, rng.normal(0, 0.10)
        line = [((x + k * long) * big, (high + k * long * turn) * big) for k in (0, 1)]
        if rng.random() < 0.42:  # Tire rubber and shell paint
            a.line(line, fill=int(rng.uniform(70, 230)), width=int(rng.integers(3, 12)))
        else:
            b.line(line, fill=int(rng.uniform(80, 255)), width=int(rng.integers(1, 4)))
    shrink = lambda im, r: np.asarray(im.filter(ImageFilter.GaussianBlur(r)).resize((w, h), Image.LANCZOS)) / 255.0
    img = mix(img, [0.17, 0.17, 0.18], shrink(rub, 2.4) * 0.62 * step(-1.6, 0.6, noise(h, w, 0.8, 8)))
    img = mix(img, [0.50, 0.49, 0.47], shrink(cut, 0.8) * 0.55)
    img[:, :5] *= 0.30
    img[:, 5:9] *= 1.05
    return img


def fibre():  # Needle-punched carpet pile close up: slopes in red and green, shade in blue. 0.30 m per tile
    n = 512
    tuft = 0.55 * noise(n, n, 0.2, 90, 230) + 0.55 * noise(n, n, 0.6, 30, 140, stretch=(1.0, 0.30)) + 0.40 * noise(n, n, 0.6, 30, 140, stretch=(0.35, 1.0)) + 0.12 * noise(n, n, 1.0, 5, 30)
    gx = (np.roll(tuft, -1, 1) - np.roll(tuft, 1, 1)) * 0.5
    gy = (np.roll(tuft, -1, 0) - np.roll(tuft, 1, 0)) * 0.5
    s = np.hypot(gx, gy).std() * 6
    save("fibre", np.dstack([0.5 + gx / s, 0.5 + gy / s, 0.5 * (1 + 0.17 * tuft)]))


def props():  # Materials of the pit gear in eight strips, 1 m long each. See PitProps
    h, w = 256, 1024
    y, x = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    grey = lambda v: np.repeat(np.asarray(v)[..., None], 3, 2)
    out = []
    # Fabric: weave, soft creases, a seam near the top and bottom, stitches
    weave = 0.05 * np.sin(x * w * np.pi / 2.5) * np.sin(y * h * np.pi / 2.5)
    v = 0.84 + weave + 0.045 * noise(h, w, 2.4, 2, 40) - 0.05 * step(0.8, 2.6, np.abs(noise(h, w, 2.8, 2, 14, stretch=(0.5, 1.0))))
    for at in (0.13, 0.86):
        v = v - 0.24 * np.exp(-((y - at) / 0.010) ** 2) + 0.07 * np.exp(-((y - at - 0.028) / 0.012) ** 2)
        v = v + 0.14 * np.exp(-((y - at - 0.05) / 0.006) ** 2) * (np.sin(x * w * np.pi / 7) > 0)
    out.append(grey(v))
    # Moulded plastic: fine grain, two ribs, scuffs and rubbed spots
    v = 0.88 + 0.022 * noise(h, w, 0.4, 60) + 0.025 * noise(h, w, 2.4, 1, 20)
    for at in (0.36, 0.66):
        v = v + 0.08 * np.exp(-((y - at) / 0.014) ** 2) - 0.17 * np.exp(-((y - at - 0.035) / 0.014) ** 2)
    v = v - 0.10 * step(1.6, 3.0, noise(h, w, 1.6, 4, stretch=(1.0, 0.4))) + 0.07 * step(1.9, 3.2, noise(h, w, 0.9, 20, stretch=(1.4, 0.3)))
    out.append(grey(v - 0.10 * step(0.80, 1.0, y)))
    # Painted steel, chipped
    v = 0.88 + 0.03 * noise(h, w, 1.8, 2)
    out.append(mix(grey(v), [0.55, 0.50, 0.46], 0.7 * step(1.9, 2.5, noise(h, w, 1.3, 8))))
    # Laminate: pale speckle, rings and scratches
    v = 0.90 + 0.015 * noise(h, w, 0.2, 90) + 0.022 * noise(h, w, 2.6, 1, 12)
    for _ in range(7):
        cx, cy, r = rng.uniform(0.05, 0.95), rng.uniform(0.15, 0.85), rng.uniform(0.028, 0.045)
        v = v - rng.uniform(0.03, 0.09) * np.exp(-((np.hypot(x - cx, (y - cy) * 0.76) - r) / 0.003) ** 2)
    out.append(grey(v - 0.09 * step(2.0, 3.2, noise(h, w, 1.0, 10, stretch=(1.4, 0.25)))))
    # Wood
    ring = noise(h, w, 2.6, 1, 60, stretch=(6.0, 0.35))
    v = 0.80 + 0.09 * np.sin(26 * y + 5 * ring) + 0.05 * noise(h, w, 1.0, 20, stretch=(1.0, 0.15))
    out.append(grey(v))
    # Rubber and road cones: dull, smeared, dirty low down
    v = 0.87 + 0.03 * noise(h, w, 1.2, 8) - 0.13 * step(0.5, 2.6, noise(h, w, 2.0, 2, 60, stretch=(1.0, 0.5)))
    out.append(grey(v) * mix(np.ones((h, w, 3)), np.array([0.62, 0.60, 0.60]), 0.8 * step(0.62, 1.0, y + 0.06 * noise(h, w, 1.8, 3))))
    # Printed: two screens, a keyboard, a charger display, a parts drawer
    art = Image.new("RGB", (w, h), (20, 22, 26))
    d = ImageDraw.Draw(art)
    d.rectangle([0, 0, 188, h], fill=(16, 26, 44))  # Lap times
    d.rectangle([0, 0, 188, 30], fill=(30, 80, 150))
    for r in range(8):
        d.rectangle([12, 48 + r * 24, 26, 60 + r * 24], fill=(255, 140, 40))
        d.rectangle([38, 48 + r * 24, 38 + int(rng.uniform(40, 80)), 58 + r * 24], fill=(190, 205, 220))
        d.rectangle([140, 48 + r * 24, 176, 58 + r * 24], fill=(120, 200, 150))
    d.rectangle([190, 0, 378, h], fill=(226, 230, 234))  # A setup program
    d.rectangle([190, 0, 378, 26], fill=(60, 66, 76))
    d.rectangle([200, 40, 250, 240], fill=(196, 204, 214))
    d.rectangle([262, 40, 368, 140], fill=(250, 250, 250))
    pts = [(264 + k * 3, int(96 - 34 * np.sin(k * 0.23) * np.exp(-k * 0.03))) for k in range(35)]
    d.line(pts, fill=(30, 110, 200), width=4)
    for r in range(4):
        d.rectangle([262, 156 + r * 22, 368 - r * 14, 166 + r * 22], fill=(150, 160, 172))
    d.rectangle([380, 0, 766, h], fill=(70, 72, 78))
    for r in range(5):
        for c in range(14):
            d.rectangle([392 + c * 26, 14 + r * 28, 413 + c * 26, 36 + r * 28], fill=(26, 27, 30))
    d.rectangle([510, 172, 640, 246], fill=(88, 90, 96))
    d.rectangle([768, 0, 888, h], fill=(70, 150, 190))
    for r in range(3):
        d.rectangle([782, 26 + r * 74, 782 + (90, 60, 76)[r], 66 + r * 74], fill=(14, 40, 60))
    d.rectangle([892, 0, w, h], fill=(128, 146, 158))
    d.rectangle([892, 0, w, 34], fill=(176, 192, 202))
    d.rectangle([930, 60, 986, 104], fill=(70, 80, 88))
    for _ in range(90):  # Small parts behind clear plastic
        cx, cy = rng.integers(900, 1014), rng.integers(140, 244)
        g = int(rng.uniform(50, 230))
        d.ellipse([cx, cy, cx + 10, cy + 10], fill=(g, g, int(g * 0.9)))
    out.append(np.asarray(art) / 255.0)
    out.append(grey(np.full((h, w), 0.93) + 0.008 * noise(h, w, 2.0, 2)))
    save("props", np.vstack(out))


def boards():  # Brown wood panelling, 2.4 m per tile, with a rail on top and a scuffed skirting
    h, w = 512, 1024
    y, x = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    plank = np.floor(x * 16).astype(int)
    tint = rng.uniform(0.86, 1.10, 16)[plank]
    shift = rng.uniform(0, 1, 16)[plank]
    knot = noise(h, w, 2.4, 1, 60, stretch=(0.35, 6.0))
    grain = 0.5 + 0.5 * np.sin(60 * (x * 16 % 1) + 7 * knot + 9 * shift + 5 * y)
    img = mix([0.42, 0.29, 0.19], [0.60, 0.44, 0.30], 0.6 * grain + 0.25 * step(-1.5, 1.5, noise(h, w, 1.0, 20, stretch=(0.15, 1.0)))) * tint[..., None]
    edge = np.minimum(x * 16 % 1, 1 - x * 16 % 1)
    img *= (0.35 + 0.65 * step(0.0, 0.05, edge))[..., None]
    img *= (1 + 0.12 * np.exp(-((edge - 0.07) / 0.02) ** 2))[..., None]
    img[y > 0.905] = np.array([0.24, 0.20, 0.17])
    img *= (1 - 0.35 * np.exp(-((y - 0.90) / 0.008) ** 2))[..., None]
    img = mix(img, [0.68, 0.62, 0.54], 0.25 * step(1.7, 3.0, noise(h, w, 1.5, 6, stretch=(1.0, 0.4))) * step(0.4, 0.9, y))
    save("boards", img)


def pipes():
    white = pipe()
    save("pipe", white)
    x = np.arange(2048) / 2048 * 8  # Four red and four white blocks per tile
    red = ((x % 2) < 1).astype(float)[None, :].repeat(128, 0)
    white[:, :5] /= 0.30
    white[:, 5:9] /= 1.06
    dark = white.mean(2, keepdims=True) / 0.88
    plastic = np.where(red[..., None] > 0.5, np.array([0.70, 0.075, 0.07]) * dark ** 0.8 + 0.03 * (1 - dark), white)
    plastic = plastic * (1 + 0.05 * rng.uniform(-1, 1, 8)[(x.astype(int)) % 8])[None, :, None]  # No two blocks have aged alike
    joint = np.minimum(x % 1, 1 - x % 1)
    plastic *= (0.42 + 0.58 * step(0.004, 0.022, joint))[None, :, None]
    save("curb", plastic)


def tarp():  # Woven plastic sheet, creased from being folded: slopes in red and green, shade in blue. 2.6 m per tile
    n = 1024
    y, x = np.mgrid[0:n, 0:n] / n
    height = 0.007 * noise(n, n, 4.0, 1, 5)
    for _ in range(3):  # Soft wrinkles running different ways
        height -= 0.0022 * np.abs(noise(n, n, 4.0, 1, 9, stretch=tuple(rng.uniform(0.35, 1.0, 2)))) ** 0.8
    for k in range(4):  # The square folds it was packed in
        for c in (x, y):
            d = np.abs((c - k / 4 + 0.5) % 1 - 0.5)
            height += rng.choice([-1, 1]) * 0.0040 * np.exp(-d / 0.014)
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * n / 5.2
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * n / 5.2
    weave = 0.02 * np.sign(np.sin(x * n * np.pi / 4) * np.sin(y * n * np.pi / 4))
    shade = 0.5 * (1 + weave + 0.05 * noise(n, n, 2.2, 2) - 0.16 * step(1.4, 2.8, noise(n, n, 1.8, 4)))
    save("tarp", np.dstack([0.5 + gx / 1.6, 0.5 + gy / 1.6, shade]))


def floor():  # Hall concrete with the club's worn green paint, 8 m per tile
    n = 1024
    y, x = np.mgrid[0:n, 0:n] / n
    img = np.array([0.56, 0.555, 0.525]) * (1 + 0.05 * noise(n, n, 2.2, 1) + 0.035 * noise(n, n, 0.9, 30))[..., None]
    img *= (1 - 0.20 * step(1.0, 2.6, noise(n, n, 2.4, 2, 40)))[..., None]  # Old spills
    crack = np.abs(noise(n, n, 3.0, 2, 90))
    img *= (1 - 0.35 * (1 - step(0.0, 0.012, crack)) * step(0.4, 1.0, noise(n, n, 2.6, 1, 6)))[..., None]
    lane = step(0.10, 0.103, y) * (1 - step(0.247, 0.25, y)) + step(0.60, 0.603, x) * (1 - step(0.697, 0.70, x))
    worn = step(-0.9, 0.5, noise(n, n, 1.7, 3) + 0.25 * noise(n, n, 0.8, 40))
    img = mix(img, np.array([0.19, 0.37, 0.30]), np.clip(lane, 0, 1) * worn * 0.80)
    img *= (1 + 0.03 * noise(n, n, 1.2, 60))[..., None]
    seam = np.minimum(np.minimum(x % 0.5, 0.5 - x % 0.5), np.minimum(y % 0.5, 0.5 - y % 0.5))
    img *= (0.45 + 0.55 * step(0.0008, 0.0022, seam))[..., None]
    save("floor", img)


def ceiling():
    save("ceiling", np.clip(0.22 + 0.06 * noise(256, 256, 0.7, 10) + 0.03 * noise(256, 256, 2.4, 1), 0.05, 1) * np.ones((256, 256)))


def windows():  # Two panes onto the lounge, then a blue door: one 3-part strip
    h, w = 256, 768
    img = Image.new("RGB", (w, h), (232, 233, 232))
    d = ImageDraw.Draw(img)
    for k, x0 in enumerate((0, 256)):
        d.rectangle((x0 + 14, 12, x0 + 242, 244), fill=(84, 92, 98))
        d.rectangle((x0 + 14, 150, x0 + 242, 244), fill=(98, 88, 76))
        for lx in (40, 130):  # Lounge lights
            d.rectangle((x0 + lx, 38, x0 + lx + 66, 45), fill=(236, 240, 236))
        if k == 0:
            d.rectangle((x0 + 60, 96, x0 + 110, 200), fill=(58, 60, 66))
            d.rectangle((x0 + 128, 168, x0 + 226, 178), fill=(176, 160, 130))
        else:
            d.rectangle((x0 + 30, 86, x0 + 92, 126), fill=(190, 184, 160))
            d.rectangle((x0 + 150, 120, x0 + 206, 230), fill=(66, 74, 92))
        d.rectangle((x0 + 122, 12, x0 + 130, 244), fill=(226, 227, 226))
    d.rectangle((512, 0, 767, 255), fill=(44, 66, 122))
    d.rectangle((524, 10, 755, 255), fill=(58, 84, 148))
    d.rectangle((600, 34, 716, 116), fill=(150, 164, 174))
    d.ellipse((538, 134, 552, 148), fill=(190, 192, 196))
    a = np.asarray(img.filter(ImageFilter.GaussianBlur(0.8))) / 255.0
    y, x = np.mgrid[0:h, 0:w]
    streak = step(0.0, 1.0, np.sin((x + y * 0.7) / 41.0)) * (x < 512) * 0.10  # Reflections on the glass
    save("windows", mix(a, [0.85, 0.9, 0.95], streak))


def ridge(w, x0, rough, seed):
    """Jagged skyline: midpoint displacement, wide peaks first."""
    r = np.random.default_rng(seed)
    pts = r.uniform(0.25, 1.0, x0)
    pts[1::2] *= 0.45
    y = np.interp(np.linspace(0, x0 - 1, w), np.arange(x0), pts)
    amp, n = rough, x0 * 2
    while n < w // 2:
        y += np.interp(np.linspace(0, n - 1, w), np.arange(n), r.uniform(-amp, amp, n))
        amp, n = amp * 0.55, n * 2
    return y


def mural():  # Snow-capped Rockies over dark pines
    h, w = 256, 2048
    y, x = np.mgrid[0:h, 0:w]
    up = 1 - y / h
    cloud = step(0.1, 1.6, noise(h, w, 2.8, 0.7, stretch=(1.0, 0.22)))
    img = mix(mix(np.full((h, w, 3), [0.62, 0.80, 0.93]), [0.20, 0.48, 0.80], step(0.4, 1.0, up)), [0.95, 0.96, 0.97], cloud * 0.8)
    for base, tall, peaks, seed, haze in ((0.40, 0.38, 26, 3, 0.45), (0.26, 0.52, 18, 11, 0.0)):
        top = base + tall * ridge(w, peaks, 0.13, seed)
        inside = up < top[None, :]
        slope = np.gradient(np.convolve(top, np.ones(5) / 5, "same"))[None, :] * 90
        depth = top[None, :] - up
        rock = noise(h, w, 2.0, 3, stretch=(1.0, 0.16))
        sun = step(-0.9, 0.9, slope + 0.8 * rock + 0.5 * np.sin((x + depth * 900) / 23.0))
        snow = step(-0.2, 0.5, 0.75 * rock + 1.5 * (0.24 - depth) / 0.24)
        stone = mix(np.full((h, w, 3), [0.24, 0.27, 0.33]), [0.56, 0.56, 0.57], sun)
        face = mix(stone, [0.95, 0.96, 0.98], snow * (0.45 + 0.55 * sun))
        face = face * (1 - haze) + np.array([0.60, 0.74, 0.87]) * haze
        img = np.where(inside[..., None], face, img)
    trees = 0.17 + 0.05 * ridge(w, 40, 0.3, 5) + 0.035 * np.abs(((np.arange(w) / 9.0) % 1) - 0.5)
    img = np.where((up < trees[None, :])[..., None], np.array([0.10, 0.27, 0.17]) * (1 + 0.28 * noise(h, w, 1.0, 20, stretch=(1.0, 0.125)))[..., None], img)
    save("mural", img)


def flags():  # Simple cloth banners in the colours of the row hanging over the club
    n, w, h = 10, 102, 160
    img = Image.new("RGB", (n * w, h), "white")
    d = ImageDraw.Draw(img)
    red, blue, gold, green, white = (206, 32, 40), (28, 62, 150), (244, 196, 40), (18, 112, 62), (242, 242, 242)
    def leaf(cx, cy, s, c):
        d.polygon([(cx, cy - s), (cx + s * .3, cy - s * .4), (cx + s, cy - s * .3), (cx + s * .6, cy + s * .2), (cx + s * .55, cy + s * .55),
                   (cx + s * .08, cy + s * .5), (cx, cy + s), (cx - s * .08, cy + s * .5), (cx - s * .55, cy + s * .55), (cx - s * .6, cy + s * .2),
                   (cx - s, cy - s * .3), (cx - s * .3, cy - s * .4)], fill=c)
    for k in range(n):
        x = k * w
        box = (x, 0, x + w - 1, h)
        cx = x + w // 2
        if k in (0, 6):
            d.rectangle(box, fill=red); d.rectangle((x, 40, x + w, 120), fill=white); leaf(cx, 80, 28, red)
        elif k == 1:
            d.rectangle(box, fill=blue); d.ellipse((cx - 24, 56, cx + 24, 104), fill=gold)
        elif k == 2:
            d.rectangle(box, fill=blue); d.rectangle((cx - 9, 0, cx + 9, h), fill=white); d.rectangle((x, 70, x + w, 90), fill=white)
        elif k == 3:
            d.rectangle(box, fill=green); d.rectangle((x, 80, x + w, h), fill=gold); d.ellipse((cx - 18, 62, cx + 18, 98), fill=red)
        elif k == 4:
            d.rectangle(box, fill=red); d.rectangle((x + 8, 8, cx, 60), fill=blue); d.ellipse((cx - 6, 84, cx + 34, 130), fill=green)
        elif k == 5:
            d.rectangle(box, fill=white); d.line((x, 0, x + w, h), fill=blue, width=20); d.line((x + w, 0, x, h), fill=blue, width=20); d.ellipse((cx - 18, 62, cx + 18, 98), fill=gold)
        elif k == 7:
            d.rectangle(box, fill=gold); d.rectangle((x, 0, x + w, 50), fill=red); d.rectangle((x + 16, 90, x + w - 16, 116), fill=blue)
        elif k == 8:
            d.rectangle(box, fill=white); d.rectangle((x, 0, x + 30, h), fill=green); d.rectangle((x + w - 30, 0, x + w, h), fill=blue)
        else:
            d.rectangle(box, fill=gold); d.rectangle((x, 80, x + w, h), fill=white); leaf(cx, 80, 24, red)
    fold = 0.86 + 0.14 * np.sin(np.arange(n * w) / w * 2 * np.pi * 2.5 + 0.8)
    save("flags", np.asarray(img) / 255.0 * fold[None, :, None])


def signs():  # Left: shields and horseshoe painted on the wall. Right: timing screen. Bottom: stand banners
    k = 2
    img = Image.new("RGBA", (1024 * k, 512 * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    def font(size):
        try:
            return ImageFont.truetype("DejaVuSans-Bold.ttf", size * k)
        except OSError:
            return ImageFont.load_default(size * k)
    def s(*v):
        return tuple(a * k for a in v)
    def shield(cx, fill):
        d.polygon([s(cx + dx, y) for dx, y in ((-70, 40), (0, 26), (70, 40), (74, 130), (52, 190), (0, 226), (-52, 190), (-74, 130))], fill=fill, outline=(60, 58, 56), width=3 * k)
    d.rectangle(s(0, 0, 512, 256), fill=(226, 221, 206))
    shield(88, (40, 92, 170)); shield(424, (204, 42, 46))
    d.polygon([s(20 + x, y) for x, y in ((12, 150), (40, 108), (58, 130), (84, 92), (108, 134), (128, 116), (124, 160), (14, 160))], fill=(236, 240, 244))
    d.rectangle(s(26, 160, 150, 172), fill=(214, 178, 60))
    d.polygon([s(424 + x * 46, 126 + y * 46) for x, y in ((0, -1), (.3, -.4), (1, -.3), (.6, .2), (.55, .55), (.08, .5), (.05, 1), (-.05, 1), (-.08, .5), (-.55, .55), (-.6, .2), (-1, -.3), (-.3, -.4))], fill=(240, 240, 238))
    d.arc(s(182, 60, 330, 236), 0, 180, fill=(70, 62, 58), width=34 * k)
    for x in (182, 296):
        d.rectangle(s(x, 34, x + 34, 150), fill=(70, 62, 58))
        for y in (60, 92, 124):
            d.ellipse(s(x + 12, y, x + 22, y + 10), fill=(206, 200, 186))
    d.rectangle(s(512, 0, 1024, 288), fill=(18, 19, 21)); d.rectangle(s(522, 10, 1014, 278), fill=(238, 244, 247))
    d.rectangle(s(522, 10, 1014, 50), fill=(24, 104, 160)); d.text(s(536, 14), "MODERN MINI   A MAIN", font=font(24), fill="white")
    for r in range(7):
        y = 58 + r * 31
        if r % 2:
            d.rectangle(s(522, y - 3, 1014, y + 27), fill=(220, 230, 236))
        d.text(s(534, y), str(r + 1), font=font(19), fill=(20, 30, 40)); d.text(s(570, y), "CAR %d" % (r * 7 % 9 + 1), font=font(19), fill=(20, 30, 40))
        d.text(s(760, y), "%d" % (21 - r // 3), font=font(19), fill=(20, 30, 40)); d.text(s(850, y), "%.3f" % (14.512 + r * 0.187), font=font(19), fill=(20, 30, 40))
    d.rectangle(s(0, 300, 512, 512), fill=(248, 212, 32)); d.text(s(256, 406), "MINI CLASS", font=font(70), fill=(20, 20, 24), anchor="mm")
    d.rectangle(s(512, 300, 1024, 512), fill=(36, 104, 190)); d.text(s(768, 406), "CARCAR", font=font(94), fill="white", anchor="mm")
    save("signs", np.asarray(img.convert("RGB").resize((1024, 512), Image.LANCZOS)) / 255.0)


def stones(n, count, lo, hi, light=(-0.6, -0.8)):
    """Seamless field of little lumps lit from one side: 0 where there is none."""
    out = np.zeros((n, n))
    for _ in range(count):
        r = lo * (hi / lo) ** (rng.random() ** 2.2)
        cx, cy, squash, turn = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(0.6, 1.0), rng.uniform(0, np.pi)
        k = int(np.ceil(r)) + 1
        yy, xx = np.mgrid[-k:k + 1, -k:k + 1]
        u, v = xx * np.cos(turn) + yy * np.sin(turn), (yy * np.cos(turn) - xx * np.sin(turn)) / squash
        d = np.hypot(u, v) / r
        lit = 0.62 + 0.38 * (xx * light[0] + yy * light[1]) / r + rng.uniform(-0.12, 0.12)
        iy, ix = np.ix_((yy[:, 0] + int(cy)) % n, (xx[0] + int(cx)) % n)
        out[iy, ix] = np.where(d < 1, np.maximum(lit, 0.08), out[iy, ix])
    return out


def level(a, mean=0.5):
    return a * mean / a.mean()


def ground():  # Red: packed dirt. Green: loose crumbs. Blue: grass. One texture, 2.2 m per tile
    n = 1024
    packed = 0.5 + 0.045 * noise(n, n, 1.2, 8) + 0.03 * noise(n, n, 2.4, 2, 40)
    crack = np.abs(noise(n, n, 2.6, 5, 60))
    packed -= 0.10 * (1 - step(0.0, 0.05, crack)) * step(0.3, 1.4, noise(n, n, 2.0, 2, 10))
    grit = stones(n, 2600, 1.2, 5.0)
    packed = np.where(grit > 0, 0.30 + 0.42 * grit, packed)
    loose = 0.36 + 0.07 * noise(n, n, 1.0, 10)
    lumps = stones(n, 17000, 1.6, 8.5)
    loose = np.where(lumps > 0, 0.22 + 0.50 * lumps, loose)
    k = 2
    img = Image.new("L", (n * k, n * k), 70)
    d = ImageDraw.Draw(img)
    clump = noise(n, n, 2.2, 2, 30)
    for i in range(60000):  # Blades, the later ones on top and lighter
        x, y = rng.uniform(0, n, 2)
        long = rng.uniform(8, 20) * (1 + 0.25 * clump[int(y), int(x)])
        a = rng.normal(-np.pi / 2, 0.75)
        tip = (x + long * np.cos(a), y + long * np.sin(a))
        shade = int(np.clip(62 + 88 * i / 60000 + rng.normal(0, 24) + 12 * clump[int(y), int(x)], 20, 230))
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                if -24 < x + ox < n + 24 and -24 < y + oy < n + 24:
                    d.line([((x + ox) * k, (y + oy) * k), ((tip[0] + ox) * k, (tip[1] + oy) * k)], fill=shade, width=k + (i % 3 == 0))
    grass = np.asarray(img.resize((n, n), Image.LANCZOS)) / 255.0
    img = np.dstack([level(packed), level(loose), level(grass)]).clip(0, 1)
    save("ground", img.reshape(n // 2, 2, n // 2, 2, 3).mean((1, 3)))


def sky():  # Painted panorama: late-summer sky, far foothills, a line of trees. Bottom edge is eye level at the ground
    h, w = 512, 2048
    y, x = np.mgrid[0:h, 0:w]
    up = 1 - (y + 0.5) / h
    img = mix(np.full((h, w, 3), [0.80, 0.88, 0.93]), [0.36, 0.60, 0.86], step(0.08, 0.95, up) ** 0.8)
    puff = noise(h, w, 3.0, 1, stretch=(1.0, 0.30)) + 0.20 * noise(h, w, 2.6, 6, stretch=(1.0, 0.5))
    band = np.exp(-((up - 0.48) / 0.24) ** 2)
    cover = step(0.55, 1.7, puff + 0.5 * band - 0.15)
    below = np.roll(cover, -9, 0)
    cloud = mix(np.full((h, w, 3), [0.99, 0.98, 0.96]), [0.74, 0.79, 0.86], step(0.1, 1.0, below) * 0.75)
    img = mix(img, cloud, cover * 0.92 * step(0.10, 0.25, up) * (1 - step(0.80, 0.98, up)))
    for base, tall, peaks, seed, colour in ((0.105, 0.075, 14, 21, (0.60, 0.70, 0.80)), (0.095, 0.045, 22, 22, (0.45, 0.57, 0.60))):
        top = base + tall * (ridge(w, peaks, 0.05, seed) - 0.4)
        blend = np.minimum(np.arange(w), w - np.arange(w)) / 200.0  # The two ends meet
        top = base + (top - base) * np.clip(blend, 0, 1)
        img = mix(img, colour, step(-0.004, 0.004, top[None, :] - up))
    for base, size, count, colour in ((0.055, 0.050, 420, (0.30, 0.42, 0.33)), (0.030, 0.062, 330, (0.19, 0.31, 0.20))):
        k = 2
        layer = Image.new("L", (w * k, h * k), 0)
        d = ImageDraw.Draw(layer)
        for _ in range(count):
            cx, tall = rng.uniform(0, w), size * rng.uniform(0.55, 1.35) * h
            foot = h * (1 - base) + 6
            for ox in (-w, 0, w):
                if not -60 < cx + ox < w + 60:
                    continue
                if int(cx) % 5 < 3:  # Pine
                    wide = tall * 0.20
                    pts = []
                    for t in np.linspace(0, 1, 9):
                        pts += [(cx + ox - wide * (1 - t), foot - tall * t), (cx + ox - wide * (1 - t) * 0.62, foot - tall * (t + 0.05))]
                    pts += [(2 * (cx + ox) - px, py) for px, py in reversed(pts)]
                    d.polygon([(px * k, py * k) for px, py in pts], fill=255)
                else:
                    for _ in range(7):
                        r = tall * rng.uniform(0.14, 0.26)
                        px, py = cx + ox + rng.normal(0, tall * 0.20), foot - tall * rng.uniform(0.3, 0.85)
                        d.ellipse([(px - r) * k, (py - r) * k, (px + r) * k, (py + r) * k], fill=255)
        mask = np.asarray(layer.resize((w, h), Image.LANCZOS)) / 255.0
        mask = np.maximum(mask, step(base + 0.004, base - 0.004, up))
        tone = 1 + 0.16 * noise(h, w, 1.2, 12, stretch=(1.0, 0.25)) + 0.9 * (up - base) / size * 0.25
        img = mix(img, np.clip(np.array(colour) * tone[..., None], 0, 1), np.clip(mask, 0, 1))
    save("sky", img)


def trees():  # Four pines, two leafy trees and two bushes, side by side with clear air round them
    k, cell, h = 3, 256, 512
    sheet = Image.new("RGBA", (8 * cell, h))
    for t in range(8):
        img = Image.new("RGBA", (cell * k, h * k), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        cx = cell * k / 2
        def tuft(px, py, r, light):
            c = np.array([[44, 74, 46], [52, 84, 48], [38, 68, 48], [58, 88, 52], [74, 106, 46], [88, 112, 50], [70, 98, 44], [84, 108, 56]][t])
            c = np.clip(c * light + rng.normal(0, 5, 3), 8, 250).astype(int)
            return tuple(c) + (255,)
        if t < 4:
            tall, wide = h * k * (0.97 - 0.06 * t), cell * k * (0.44 + 0.02 * (t % 2))
            d.polygon([(cx - 9 * k, h * k), (cx + 9 * k, h * k), (cx + 2 * k, h * k - tall * 0.9), (cx - 2 * k, h * k - tall * 0.9)], fill=(74, 56, 42, 255))
            rows = 46
            for r in range(rows):  # From the bottom up, so higher branches lie over lower ones
                f = r / (rows - 1)
                py = h * k - tall * (0.10 + 0.89 * f)
                reach = wide * (1 - f) ** 0.85 * rng.uniform(0.80, 1.08) + 2 * k
                for _ in range(int(16 + 30 * (1 - f))):
                    side = rng.uniform(-1, 1)
                    ex = cx + side * reach
                    drop = tall * 0.045 * (0.5 + abs(side)) + abs(ex - cx) * 0.16
                    sx, sy = cx + side * reach * 0.25, py - tall * 0.012
                    light = 0.62 + 0.42 * f + 0.34 * (0.35 - side * 0.7) + 0.20 * abs(side)
                    ends = np.linspace(0.15, 1, 6)
                    for e in ends:  # Needles hanging off the branch
                        bx, by = sx + (ex - sx) * e, sy + drop * e
                        ln = tall * 0.026 * rng.uniform(0.6, 1.2)
                        d.line([(bx, by), (bx + side * ln * 0.8, by + ln)], fill=tuft(bx, by, 0, light * rng.uniform(0.8, 1.15)), width=int(1.7 * k))
        else:
            bush = t >= 6
            tall, wide = h * k * (0.40 if bush else 0.93), cell * k * (0.47 if bush else 0.45)
            foot = h * k
            if not bush:
                d.polygon([(cx - 8 * k, foot), (cx + 8 * k, foot), (cx + 4 * k, foot - tall * 0.5), (cx - 4 * k, foot - tall * 0.5)], fill=(84, 66, 50, 255))
                for a in (-0.6, -0.25, 0.3, 0.65):
                    d.line([(cx, foot - tall * 0.30), (cx + a * wide, foot - tall * 0.62)], fill=(78, 60, 46, 255), width=4 * k)
            mid = foot - tall * (0.45 if bush else 0.62)
            ry = tall * (0.46 if bush else 0.36)
            lobes = [(np.clip(rng.normal(0, 0.36), -0.62, 0.62), np.clip(rng.normal(0, 0.38), -0.66, 0.66), rng.uniform(0.26, 0.40)) for _ in range(30)]
            lobes.sort(key=lambda l: -l[1])
            for lx, ly, lr in lobes:
                for _ in range(330):
                    a, q = rng.uniform(0, 2 * np.pi), np.sqrt(rng.random())
                    px, py = cx + (lx + lr * q * np.cos(a)) * wide, mid + (ly + lr * q * np.sin(a)) * ry
                    if py > foot - 2 * k:
                        continue
                    light = 0.86 - 0.50 * q * np.sin(a) - 0.22 * q * np.cos(a) - 0.18 * ly
                    r = rng.uniform(2.0, 4.6) * k
                    d.ellipse([px - r, py - r * 0.7, px + r, py + r * 0.7], fill=tuft(px, py, r, light * rng.uniform(0.86, 1.12)))
        sheet.paste(img.resize((cell, h), Image.LANCZOS), (t * cell, 0))
    a = np.asarray(sheet).astype(float)
    solid = a[..., 3:] / 255.0
    for _ in range(8):  # Leaf colour spreads into the clear parts, so no dark rim shows
        blur = Image.fromarray(np.dstack([a[..., :3] * solid, solid[..., 0] * 255]).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))
        b = np.asarray(blur).astype(float)
        fill = b[..., :3] / np.maximum(b[..., 3:] / 255.0, 0.02)
        a[..., :3] = np.where(solid > 0.5, a[..., :3], np.where(b[..., 3:] > 6, fill, a[..., :3]))
        solid = np.maximum(solid, (b[..., 3:] > 6) * 1.0)
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).resize((1024, 256), Image.LANCZOS).save(os.path.join(OUT, "trees.png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    chosen = sys.argv[1:]  # Names to paint; all of them without any
    for make in (carpet, grime, wall, pipes, tarp, floor, ceiling, windows, mural, flags, signs):
        if not chosen or make.__name__ in chosen:
            make()
    for seed, make in enumerate((ground, sky, trees, fibre, boards, props)):  # Each with its own numbers, so one can be repainted alone
        rng = np.random.default_rng(100 + seed)
        if not chosen or make.__name__ in chosen:
            make()
