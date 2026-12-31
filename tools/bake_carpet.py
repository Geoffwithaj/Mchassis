#!/usr/bin/env python3
"""Paints the carpet of a CARCAR layout: rubbered line, seams, dust, scuffs, and the light with the shade along the walls.
Needs numpy, scipy and Pillow. Rerun when a layout or a driving line changes:
  python3 tools/bake_carpet.py <godot> carcar_a carcar_b carcar_c carcar_d flowing_carpet
Red is how pale the carpet is (128 = as is), green how shiny, blue the light."""
import json
import os
import subprocess
import sys
import tempfile
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter

HERE = os.path.dirname(os.path.abspath(__file__))
SIZE = (2048, 1024)
ROLL = 1.83  # Width of a roll of carpet (m)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bake(godot, track):
    rng = np.random.default_rng(sum(track.encode()))
    with tempfile.TemporaryDirectory() as d:
        subprocess.run([godot, "--headless", "--path", os.path.join(HERE, ".."), "-s", "tools/dump_track.gd", "--", track, d + "/t.json"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with open(d + "/t.json") as f:
            data = json.load(f)
    half = np.array(data["half"])
    size = SIZE if half[0] < 15 else (3072, 1792)
    w, h = size
    scale = np.array([w, h]) / (half * 2)
    px = lambda p: (np.asarray(p) + half) * scale
    z = (np.arange(h) + 0.5) / scale[1] - half[1]
    soft = lambda sigma, seed_shape=(h, w): (lambda n: n / n.std())(gaussian_filter(rng.standard_normal(seed_shape), sigma, mode="nearest"))

    img = Image.new("L", size, 0)
    draw = ImageDraw.Draw(img)
    for wall in data["walls"]:
        draw.line([tuple(px(p)) for p in wall], fill=255, width=max(1, round(0.07 * scale[0])), joint="curve")
    gap = distance_transform_edt(np.asarray(img) < 128, sampling=(1 / scale[1], 1 / scale[0]))

    # Many laps, each a little different, two tires each
    line = np.array(data["line"])
    legs = np.hypot(*(np.roll(line, -1, 0) - line).T)
    at = np.r_[0, np.cumsum(legs)]
    s = np.arange(0, at[-1], 0.05)
    ring = np.vstack([line, line[:1]])
    mid = np.stack([np.interp(s, at, ring[:, k]) for k in (0, 1)], 1)
    mid = gaussian_filter(mid, (9, 0), mode="wrap")
    ahead = np.roll(mid, -1, 0) - np.roll(mid, 1, 0)
    ahead /= np.hypot(*ahead.T)[:, None]
    side = np.stack([-ahead[:, 1], ahead[:, 0]], 1)
    bend = np.abs(np.arctan2(np.sin(a := np.roll(b := np.arctan2(ahead[:, 1], ahead[:, 0]), -4) - np.roll(b, 4)), np.cos(a))) / 0.4
    work = 0.45 + 0.55 * step(0.1, 0.9, gaussian_filter(bend, 10, mode="wrap"))  # More rubber goes down where the tires work
    rubber = np.zeros((h, w))
    for _ in range(90):
        drift = gaussian_filter(rng.standard_normal(len(s)), 28, mode="wrap")
        off = drift / drift.std() * 0.17 + rng.normal(0, 0.10)
        for tire in (-0.082, 0.082):
            p = px(mid + side * (off + tire)[:, None])
            layer = Image.new("L", size, 0)
            pen = ImageDraw.Draw(layer)
            for k in range(0, len(s), 6):
                pen.line([tuple(q) for q in p.take(range(k, k + 8), axis=0, mode="wrap")], fill=int(255 * work[k] * rng.uniform(0.5, 1.0)), width=2)
            rubber += np.asarray(layer) / 255.0
    rubber = gaussian_filter(rubber, 0.6)
    rubber = 1 - np.exp(-rubber / 6.0)

    tone = 1 + 0.020 * soft(90) + 0.008 * soft(9) + 0.022 * soft(1.2)
    roll = np.floor(z / ROLL + 0.5).astype(int)
    nap = rng.uniform(-0.035, 0.035, 64)  # Rolls laid opposite ways catch the light differently
    tone *= (1 + nap[roll + 32])[:, None]
    seam = np.abs((z / ROLL + 0.5) % 1.0 - 0.0)
    seam = np.minimum(seam, 1 - seam) * ROLL
    ripple = 0.6 + 0.4 * step(-1, 1, soft((1, 40)))
    tone *= 1 - (0.26 * np.exp(-(seam / 0.007) ** 2))[:, None] * ripple
    tone += (0.05 * np.exp(-(np.abs(seam - 0.03) / 0.012) ** 2))[:, None] * ripple

    dust = (1 - step(0.02, 0.35, rubber)) * (0.35 + 0.65 * np.exp(-gap / 0.30)) * (0.6 + 0.4 * step(-1.2, 1.4, soft(14)))
    tone += 0.09 * dust
    tone *= 1 - 0.42 * rubber * (1 + 0.07 * soft(2))

    marks = Image.new("L", size, 0)
    pen = ImageDraw.Draw(marks)
    for _ in range(300):  # Scuffs from slides and marshals' shoes
        k = rng.integers(len(s))
        p = mid[k] + rng.normal(0, 0.45, 2)
        a, r, turn = np.arctan2(*ahead[k][::-1]) + rng.normal(0, 0.5), rng.uniform(0.05, 0.45), rng.uniform(-1, 1)
        t = np.linspace(-1, 1, 12)
        pts = px(p + r * np.stack([t * np.cos(a + turn * t), t * np.sin(a + turn * t)], 1))
        pen.line([tuple(q) for q in pts], fill=int(rng.uniform(40, 190)), width=int(rng.integers(1, 3)))
    marks = gaussian_filter(np.asarray(marks) / 255.0, 0.7)
    tone += np.where(soft(40) > 0.2, 0.05, -0.13) * marks
    lint = gaussian_filter((rng.random((h, w)) > 0.99985) * 1.0, 0.55)
    tone += 0.30 * lint * (1 - rubber)

    direct = np.zeros(h)
    for row in data["tubes"]:
        dz = row - z
        direct += data["tube_y"] / (data["tube_y"] ** 2 + dz ** 2 + 0.3)
    light = 0.48 + 1.1 * direct
    light = 1.42 * light / (1 + 0.42 * light)
    light = np.repeat(light[:, None], w, 1)
    light *= 1 - 0.58 * np.exp(-np.maximum(gap - 0.0, 0) / 0.035) - 0.20 * np.exp(-gap / 0.16)

    out = np.stack([tone * 0.5, 0.10 + 0.75 * rubber * (0.8 + 0.2 * step(-1, 1, soft(5))), np.maximum(light, 0) ** (1 / 2.2) / 1.6], -1)
    path = os.path.join(HERE, "..", "assets", "track", "floor_%s.png" % track)
    Image.fromarray((np.clip(out, 0, 1) * 255 + rng.random(out.shape)).clip(0, 255).astype(np.uint8)).save(path, optimize=True)
    print(track, os.path.getsize(path))


for name in sys.argv[2:]:
    bake(sys.argv[1], name)
