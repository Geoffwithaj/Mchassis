#!/usr/bin/env python3
"""Makes the pictures of the outdoor tracks from Poly Haven scans and photos (all CC0, see assets/track/SOURCES.md).

    python3 tools/make_outdoor_photos.py <folder> [trees] [sky] [ground]

The folder holds the downloads: tree_0.png to tree_7.png from tools/render_trees.gd, alps_field.jpg (the tone-mapped
panorama) and the 2k colour maps of the four grounds. Needs numpy, scipy and Pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(__file__).resolve().parent.parent / "assets" / "track"
Image.MAX_IMAGE_PIXELS = None

# Where each tree sits on the sheet: x, y, width, height. The same as TREE_KINDS in outdoor_scene.gd
SHEET = (2048, 1024)
CELLS = [(0, 0, 256, 1024), (256, 0, 256, 1024), (512, 0, 256, 1024), (768, 0, 256, 1024),
         (1024, 0, 512, 512), (1024, 512, 512, 512), (1536, 0, 512, 512), (1536, 512, 512, 512)]

# The cylinder it is painted on, as in outdoor_scene.gd
REACH, FOOT, TOP, EYE = 52.0, -0.6, 25.0, 1.5
SUN = np.degrees(np.arctan2(0.40, 0.32)) - 40.0  # About where the light comes from (VenueMesh.light_at), turned to put the mountain in front of the stand


def trees(src: Path) -> None:
    sheet = np.zeros((SHEET[1], SHEET[0], 4), np.float32)
    for i, (x, y, w, h) in enumerate(CELLS):
        im = Image.open(src / f"tree_{i}.png").convert("RGBA")
        im = im.crop(im.getchannel("A").point(lambda v: 255 * (v > 60)).getbbox())
        a = np.asarray(im, np.float32) / 255.0
        a[..., :3] *= a[..., 3:]
        size = (w - 8, h - 8)  # A gap all round, so neighbours do not show from far away
        small = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize(size, Image.BOX)) for k in range(4)])
        sheet[y + 4:y + h, x + 4:x + w - 4][:h - 8] = small
    alpha = sheet[..., 3]
    # Colour spreads into the empty parts, or edges would go dark
    colour, weight = sheet[..., :3].copy(), alpha.copy()
    for blur in (1.5, 4, 12, 40):
        c = np.dstack([ndimage.gaussian_filter(sheet[..., k], blur) for k in range(3)])
        a = ndimage.gaussian_filter(alpha, blur)
        share = np.clip(1.0 - weight * 4.0, 0, 1)
        colour += c * share[..., None] * 0.05
        weight += a * share * 0.05
    colour /= np.maximum(weight, 1e-5)[..., None]
    grey = colour @ np.array([0.3, 0.55, 0.15], np.float32)
    colour = (grey[..., None] + (colour - grey[..., None]) * 0.8) * np.array([0.80, 0.76, 0.78], np.float32)  # Down to the tones of the painted hills
    out = np.dstack([np.clip(colour, 0, 1), np.clip(alpha * 1.35, 0, 1)])
    Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / "trees.png", optimize=True)


def sky(src: Path) -> None:
    """All the way round in two rows of half a turn, so that no side is over 4096 pixels."""
    pan = Image.open(src / "alps_field.jpg").convert("RGB")
    a = np.asarray(pan, np.float32)
    h, w = a.shape[:2]
    top = ndimage.uniform_filter(a[: h // 2].sum(axis=2), 41)
    sun = np.unravel_index(np.argmax(top), top.shape)[1] / w
    print("sun at", round(float(sun), 3))
    rows, cols = 512, 4096
    height = TOP + (FOOT - TOP) * (np.arange(rows) + 0.5) / rows
    v = (0.5 - np.arctan((height - EYE) / REACH) / np.pi) * h - 0.5
    halves = []
    for half in range(2):
        turn = (np.arange(cols) + 0.5) / cols * 0.5 + half * 0.5
        u = (turn - SUN / 360.0 + sun) % 1.0 * w - 0.5
        gy, gx = np.meshgrid(v, u, indexing="ij")
        halves.append(np.dstack([ndimage.map_coordinates(a[..., k], [gy, gx], order=1, mode="grid-wrap") for k in range(3)]))
    out = np.vstack(halves)
    print("field below the horizon", (out[rows - 8:rows].mean(axis=(0, 1)) / 255).round(3), (out[-8:].mean(axis=(0, 1)) / 255).round(3))
    Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8)).save(OUT / "sky.png", optimize=True)


def ground(src: Path) -> None:
    """Brightness of packed dirt, loose dirt and grass in red, green and blue. The game gives them their colours."""
    def even(name: str) -> np.ndarray:
        a = np.asarray(Image.open(src / f"{name}_2k.jpg").convert("RGB"), np.float32) @ np.array([0.3, 0.55, 0.15], np.float32)
        a = a - ndimage.gaussian_filter(a, 110, mode="wrap") * 0.85  # Large blotches would show that it repeats
        return (a - a.mean()) / a.std()

    def smaller(a: np.ndarray, times: int) -> np.ndarray:
        n = a.shape[0] // times
        return np.tile(a[: n * times, : n * times].reshape(n, times, n, times).mean(axis=(1, 3)), (times, times))

    packed = even("dirt_floor") * 0.6 + smaller(even("dry_mud_field_001"), 4) * 0.5 + np.roll(smaller(even("brown_mud_dry"), 2), 300) * 0.45
    loose = smaller(even("brown_mud_dry"), 2)
    out = []
    for a, spread in [(packed, 0.15), (loose, 0.21), (even("forrest_ground_01"), 0.21)]:
        a = a / a.std()
        out.append(np.clip(0.5 + a * spread * 0.5 / (1 + np.abs(a) * 0.12), 0, 1))
    Image.fromarray((np.dstack(out) * 255 + 0.5).astype(np.uint8)).save(OUT / "ground.png", optimize=True)


if __name__ == "__main__":
    wanted = sys.argv[2:] or ["trees", "sky", "ground"]
    for name in wanted:
        {"trees": trees, "sky": sky, "ground": ground}[name](Path(sys.argv[1]))
