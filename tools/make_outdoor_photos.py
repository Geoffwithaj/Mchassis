#!/usr/bin/env python3
"""Makes the photographic pictures of the tracks from Poly Haven scans and photos (all CC0, see assets/track/SOURCES.md).

    python3 tools/make_outdoor_photos.py <folder> [trees] [sky] [ground] [asphalt] [kerb] [floor]

The folder holds the downloads: tree_0.png to tree_11.png and turf.png from tools/render_trees.gd, alps_field.jpg (the tone-mapped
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
         (1024, 0, 512, 512), (1024, 512, 512, 512), (1536, 0, 256, 512), (1536, 512, 256, 512),
         (1792, 0, 256, 256), (1792, 256, 256, 256), (1792, 512, 256, 256), (1792, 768, 256, 256)]

# The cylinder it is painted on, as in outdoor_scene.gd
REACH, FOOT, TOP, EYE = 52.0, -0.6, 25.0, 1.5
SUN = np.degrees(np.arctan2(0.40, 0.32)) - 40.0  # About where the light comes from (VenueMesh.light_at), turned to put the mountain in front of the stand


def tufts(src: Path, count: int, flowers: int, seed: int) -> Image.Image:
    """A strip of long grass, 0.60 m wide and 0.22 m high, put together from single plants."""
    rng = np.random.default_rng(seed)
    out = Image.new("RGBA", (1500, 550))  # 2500 pixels per metre
    plants = [(8, 0.119), (9, 0.262), (10, 0.356)]
    for k in range(count + flowers):
        which, wide = plants[rng.integers(3)] if k < count else (11, 0.170)
        im = Image.open(src / f"tree_{which}.png").convert("RGBA")
        im = im.crop(im.getbbox())
        size = wide * 2500 * rng.uniform(0.45, 0.85) * (0.75 if which == 10 else 1.0)
        im = im.resize((int(size), int(size * im.height / im.width)), Image.LANCZOS)
        if rng.random() < 0.5:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        shade = rng.uniform(0.55, 1.05)
        im = Image.merge("RGBA", [c.point(lambda v: int(min(v * shade, 255))) for c in im.split()[:3]] + [im.split()[3]])
        x = int(np.clip(rng.normal(750, 330), im.width // 2, 1500 - im.width // 2) - im.width / 2)
        out.alpha_composite(im, (max(x, 0), max(550 - im.height, 0)), (0, max(im.height - 550, 0)))
    return out


def trees(src: Path) -> None:
    sheet = np.zeros((SHEET[1], SHEET[0], 4), np.float32)
    for i, (x, y, w, h) in enumerate(CELLS):
        im = Image.open(src / f"tree_{i}.png").convert("RGBA") if i < 8 else tufts(src, 34, 3 * (i == 11), i)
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
    long = np.clip(0.42 + grey * 0.55, 0, 1)[..., None] * (np.array([0.62, 0.80, 0.34], np.float32) + 0.30 * (colour - grey[..., None]))
    colour[:, 1792:] = long[:, 1792:] * 1.25  # The grass comes out grey, with black tips
    colour = (grey[..., None] + (colour - grey[..., None]) * 0.8) * np.array([0.80, 0.76, 0.78], np.float32)  # Down to the tones of the painted hills
    out = np.dstack([np.clip(colour, 0, 1), np.clip(alpha * np.where(np.arange(SHEET[0]) >= 1792, 2.2, 1.35)[None, :], 0, 1)])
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
    near = (height[:rows] > 0.2) & (height[:rows] < 1.1)
    field = np.concatenate([half[near] for half in halves]).reshape(-1, 3).mean(axis=0)
    rng = np.random.default_rng(3)
    ragged = ndimage.gaussian_filter(rng.standard_normal((rows * 2, cols)), (1.2, 5), mode="wrap")
    ragged = ragged / ragged.std() * 0.22
    fade = np.clip((1.0 - np.tile(height, 2)[:, None] - ragged) / 1.3, 0, 1)[..., None]  # Its foot melts into the lawn
    out = out * (1 - fade) + field * (1 + ragged[..., None] * 0.35) * fade
    print("haze for ground.gdshader", (field / 255).round(3))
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

    turf = np.asarray(Image.open(src / "turf.png").convert("RGB"), np.float32) @ np.array([0.3, 0.55, 0.15], np.float32)
    turf = np.sqrt(ndimage.gaussian_filter(turf, 0.8, mode="wrap"))
    clumps = ndimage.gaussian_filter(turf, 14, mode="wrap") - ndimage.gaussian_filter(turf, 110, mode="wrap")  # Still there from the stand
    turf = (turf - turf.mean()) / turf.std() * 0.8 + clumps / clumps.std() * 0.45 + even("forrest_ground_01") * 0.3
    packed = even("dirt_floor") * 0.6 + smaller(even("dry_mud_field_001"), 4) * 0.5 + np.roll(smaller(even("brown_mud_dry"), 2), 300) * 0.45
    loose = smaller(even("brown_mud_dry"), 2)
    out = []
    for a, spread in [(packed, 0.15), (loose, 0.21), (turf, 0.34)]:
        a = a / a.std()
        out.append(np.clip(0.5 + a * spread * 0.5 / (1 + np.abs(a) * np.where(a < 0, 0.45, 0.12)), 0, 1))
    Image.fromarray((np.dstack(out) * 255 + 0.5).astype(np.uint8)).save(OUT / "ground.png", optimize=True)


def _even(path: Path, broad: float) -> np.ndarray:
    a = np.asarray(Image.open(path).convert("RGB"), np.float32) @ np.array([0.3, 0.55, 0.15], np.float32)
    a = a - ndimage.gaussian_filter(a, broad, mode="wrap") * 0.9
    return (a - a.mean()) / a.std()


def _save(name: str, a: np.ndarray) -> None:
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / (name + ".png"), optimize=True)


def asphalt(src: Path) -> None:
    """Brightness of tarmac, 0.5 being neutral. 1.5 m per tile."""
    a = _even(src / "asphalt_pit_lane_2k.jpg", 120)
    a = a.reshape(1024, 2, 1024, 2).mean(axis=(1, 3))
    a /= a.std()
    _save("asphalt", 0.5 + a * 0.105 / (1 + np.abs(a) * 0.10))


def kerb(src: Path) -> None:
    """Paint on concrete, worn and rubbered by tires. Multiplied by the colour of the paint. 1 m per tile."""
    n = 512
    rng = np.random.default_rng(5)
    soft = lambda s: (lambda x: x / x.std())(ndimage.gaussian_filter(rng.standard_normal((n, n)), s, mode="wrap"))
    a = _even(src / "white_plaster_02_1k.jpg", 90).reshape(n, 2, n, 2).mean(axis=(1, 3))
    img = 0.90 + 0.045 * a / a.std() + 0.02 * soft(30)
    img -= 0.30 * np.clip((soft((1.2, 26)) - 1.0) * 0.8, 0, 1) * np.clip(soft(24) + 0.6, 0, 1)
    img -= 0.30 * np.clip((soft((26, 1.2)) - 1.1) * 0.8, 0, 1) * np.clip(soft(24) + 0.4, 0, 1)
    chips = np.clip((soft(2.2) + 0.5 * soft(12) - 2.5) * 3, 0, 1)
    _save("kerb", img * (1 - 0.5 * chips))


def floor(src: Path) -> None:
    """Hall concrete with the club's worn green paint, 8 m per tile."""
    n = 2048
    concrete = _even(src / "concrete_floor_worn_02_2k.jpg", 260)
    concrete = np.tile(concrete.reshape(n // 2, 2, n // 2, 2).mean(axis=(1, 3)), (2, 2))
    old = np.asarray(Image.open(src / "worn_concrete_floor_2k.jpg").convert("RGB"), np.float32) / 255
    left = np.clip((old[..., 1] - old[..., 0] + 0.03) / 0.07, 0, 1)  # Where that floor has kept its green
    shade = old @ np.array([0.3, 0.55, 0.15], np.float32)
    rng = np.random.default_rng(9)
    soft = lambda s: (lambda x: x / x.std())(ndimage.gaussian_filter(rng.standard_normal((n, n)), s, mode="wrap"))
    y, x = np.mgrid[0:n, 0:n] / n
    img = np.array([0.56, 0.555, 0.525]) * (1 + 0.075 * concrete + 0.045 * soft(60) - 0.10 * np.clip(soft(45) - 1.2, 0, 1))[..., None]
    lane = ((y > 0.10) & (y < 0.25)) | ((x > 0.60) & (x < 0.70))
    paint = np.where(lane, np.clip(left + 0.35, 0, 1) * 0.86, left * np.clip(soft(80) - 0.7, 0, 1) * 0.6)[..., None]
    img = img * (1 - paint) + np.array([0.20, 0.36, 0.29]) * (0.86 + 0.9 * (shade - shade.mean()))[..., None] * paint
    seam = np.minimum(np.minimum(x % 0.5, 0.5 - x % 0.5), np.minimum(y % 0.5, 0.5 - y % 0.5))
    img *= (0.42 + 0.58 * np.clip((seam - 0.0005) / 0.0012, 0, 1) - 0.10 * np.exp(-seam / 0.004))[..., None]
    _save("floor", img)


if __name__ == "__main__":
    wanted = sys.argv[2:] or ["trees", "sky", "ground", "asphalt", "kerb", "floor"]
    for name in wanted:
        {"trees": trees, "sky": sky, "ground": ground, "asphalt": asphalt, "kerb": kerb, "floor": floor}[name](Path(sys.argv[1]))
