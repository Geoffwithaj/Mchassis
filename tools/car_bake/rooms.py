"""Draws what the car's paint mirrors: a race hall and open sky, as octahedral maps (y up, the fold at the horizon).
Brightness is stored as sqrt(light / 6)."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
N, K = 256, 4
s = (np.arange(N * K) + 0.5) / (N * K) * 2 - 1
u, v = np.meshgrid(s, s)
y = 1 - abs(u) - abs(v)
t = np.maximum(-y, 0)
x = u - np.sign(u) * t; z = v - np.sign(v) * t
d = np.stack([x, y, z], -1); d /= np.linalg.norm(d, axis=-1, keepdims=True)
x, y, z = d[..., 0], d[..., 1], d[..., 2]
rng = np.random.default_rng(4)

def step(a, b, x):
	q = np.clip((x - a) / (b - a), 0, 1); return q * q * (3 - 2 * q)

def rgb(*c): return np.array(c, float)

def hall():
	W, L, H = 7.0, 10.0, 3.6
	with np.errstate(divide="ignore", invalid="ignore"):
		tx = np.where(x != 0, W / abs(x), 1e9); tz = np.where(z != 0, L / abs(z), 1e9)
		ty = np.where(y > 0, H / np.maximum(y, 1e-6), 0.06 / np.maximum(-y, 1e-6))
	w = np.minimum(tx, tz); up = (y > 0) & (ty < w); down = (y <= 0) & (ty < w)
	k = np.minimum(w, ty)
	px, py, pz = x * k, y * k, z * k
	along = np.where(tx < tz, pz, px + 40)
	h = py
	wall = np.empty(x.shape + (3,)); wall[:] = rgb(0.34, 0.32, 0.29)
	wall *= (0.75 + 0.35 * step(0, 3.6, h))[..., None]
	# Tables with cars and boxes, people-high dark shapes, a bright door
	cell = np.floor(along * 1.3).astype(int); r = rng.random(400)[(cell + 200) % 400]; r2 = rng.random(400)[(cell + 77) % 400]
	table = (h > 0.70) & (h < 0.76)
	wall[(h < 0.70)] *= 0.35
	wall[table] = 0.45
	stuff = (h > 0.76) & (h < 0.80 + 0.5 * r) & (r2 > 0.3)
	tints = np.array([[.5, .08, .06], [.06, .16, .45], [.45, .36, .05], [.1, .1, .1], [.08, .3, .12], [.5, .5, .5]])
	wall[stuff] = tints[(cell % 6)][stuff] * 0.7
	door = (np.abs(along - 2.0) < 1.6) & (h < 2.6) & (h > 0.9)
	wall[door] = rgb(1.5, 1.65, 1.8)
	ceil = np.empty_like(wall); ceil[:] = rgb(0.21, 0.21, 0.21)
	tile = (np.abs((px / 0.6) % 1 - 0.5) > 0.47) | (np.abs((pz / 1.2) % 1 - 0.5) > 0.48)
	ceil[tile] *= 0.7
	tube = (np.abs((px + 0.0) % 2.4 - 1.2) < 0.24) & (np.abs(pz % 2.6 - 1.3) < 0.95)
	ceil[tube] = rgb(6.0, 6.0, 5.8)
	floor = np.empty_like(wall); floor[:] = rgb(0.028, 0.029, 0.033)
	board = (np.abs(px - 1.1) < 0.05) | (np.abs(px + 1.4) < 0.05)
	floor[board] = 0.30
	return np.where(up[..., None], ceil, np.where(down[..., None], floor, wall))

def sky():
	c = np.empty(x.shape + (3,))
	up = np.clip(y, 0, 1)
	c[:] = rgb(0.62, 0.74, 0.90)[None, None] + (rgb(0.10, 0.24, 0.55) - rgb(0.62, 0.74, 0.90)) * (up ** 0.45)[..., None]
	px, pz = x / (up + 0.15), z / (up + 0.15)
	n = np.zeros_like(x)
	for f, a in ((1.1, 1.0), (2.3, 0.5), (4.9, 0.28), (9.7, 0.14)):
		n += a * np.sin(px * f * 1.3 + 1.7 * np.sin(pz * f)) * np.sin(pz * f * 1.1 + 1.3 * np.sin(px * f * 0.8) + f)
	cloud = step(0.15, 0.9, n) * step(0.05, 0.3, y)
	c += (1.35 - c) * (cloud * 0.8)[..., None]
	sun = d @ (np.array([0.39, 0.83, 0.41]) / np.linalg.norm([0.39, 0.83, 0.41]))
	c += (rgb(1, 0.95, 0.85) * 1.2)[None, None] * (np.maximum(sun, 0) ** 60)[..., None] + 6 * (sun > 0.9985)[..., None]
	a = np.arctan2(z, x)
	trees = 0.10 + 0.045 * np.sin(a * 9) + 0.03 * np.sin(a * 23 + 1) + 0.02 * np.sin(a * 57)
	c[y < trees] = rgb(0.045, 0.075, 0.035)
	low = y < 0.012
	c[low] = (rgb(0.16, 0.115, 0.075)[None, None] * (0.7 + 0.5 * step(-1, 0, y))[..., None])[low]
	return c

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../src/car/baked")
for name, img in (("room_hall", hall()), ("room_sky", sky())):
	img = gaussian_filter(img, (2.5, 2.5, 0))
	img = np.clip(img.reshape(N, K, N, K, 3).mean((1, 3)), 0, 6)
	Image.fromarray((np.sqrt(img / 6) * 255 + 0.5).astype(np.uint8)).save(os.path.join(out, name + ".png"))
