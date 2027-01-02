"""Bakes a car body: a smooth shell, and textures with its colours, panel gaps, lamps and traced soft shading.

  godot --headless --path . -s tools/car_bake/export_specs.gd -- /tmp/specs.json
  pip install numpy scipy scikit-image embreex fast-simplification pillow
  python tools/car_bake/bake.py /tmp/specs.json honda_crx rally_wrx ...
  godot --headless --path . --import && godot --headless --path . -s tools/car_bake/save_meshes.gd

A body is a solid described by curves in real-car millimetres (x from the centreline, y up, z behind the front axle):
the same ones src/car/body_specs.gd uses, sharpened by an entry in bodies.py, minis.py, race.py or formula.py, which also draws the details. Only the right half is made; the left mirrors it.

Textures (2048 square for colour, 1024 for the rest), holding a side, a top, a front and a rear view:
  <id>_color   rgb = fixed colours, black where painted   a = how much of the paint colour shows
  <id>_finish  r = distance to the accent colour (128 = its edge)  g = gloss  b = glass  a = how open to the light
  <id>_relief  rgb = what to add to the mesh normal to get the true surface direction. 128 = nothing, and the scale is
               squared, so the small corrections that matter in shiny paint are stored finely
"""
import json, sys, os
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter, gaussian_filter1d, distance_transform_edt, map_coordinates
from skimage.measure import marching_cubes
from PIL import Image
import fast_simplification
from embreex.mesh_construction import TriangleMesh
from embreex.rtcore_scene import EmbreeScene

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../src/car/baked")
SIZE = 2048
HALF_WIDTH = 1040.0
SOFT = 10.0  # Bends tighter than this are rounded off in what the paint mirrors, or they would show as thin wiggly lines
FINE = 0.003  # Smallest step of the relief. Finer ones would only make the files bigger
RANGE = 15.0  # Millimetres of accent distance on either side of the edge


def curve(pts, r=25.0, smooth=True):
	p = np.array(pts, float)
	z = np.arange(p[0, 0] - 400, p[-1, 0] + 400, 2.0)
	c = np.clip(z, p[0, 0], p[-1, 0])
	y = PchipInterpolator(p[:, 0], p[:, 1])(c) if smooth and len(p) > 2 else np.interp(c, p[:, 0], p[:, 1])
	if r > 0:
		y = gaussian_filter1d(y, r / 2.0, mode="nearest")
	return lambda q: np.interp(q, z, y)


def slope(f):
	return lambda q: (f(q + 4.0) - f(q - 4.0)) / 8.0


def step(a, b, x):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


def smax(a, b, r):
	h = np.maximum(r - np.abs(a - b), 0) / r
	return np.maximum(a, b) + h * h * r * 0.25


def smin(a, b, r):
	return -smax(-a, -b, r)


def box(u, v, cu, cv, hu, hv, r=0.0):
	a = np.abs(u - cu) - hu + r
	b = np.abs(v - cv) - hv + r
	return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r


def circle(u, v, cu, cv, r):
	return np.hypot(u - cu, v - cv) - r


def path(u, v, pts):
	d = np.full(u.shape, 1e9)
	for (a, b) in zip(pts[:-1], pts[1:]):
		ab = np.subtract(b, a, dtype=float)
		if not ab.any():
			continue
		t = np.clip(((u - a[0]) * ab[0] + (v - a[1]) * ab[1]) / (ab @ ab), 0, 1)
		d = np.minimum(d, np.hypot(u - a[0] - t * ab[0], v - a[1] - t * ab[1]))
	return d


def bend(pts, n=12):
	"""A flowing line through the points."""
	p = np.array(pts, float)
	if len(p) < 3:
		return [tuple(q) for q in p]
	t = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
	s = np.linspace(0, t[-1], n * (len(p) - 1) + 1)
	return list(zip(PchipInterpolator(t, p[:, 0])(s), PchipInterpolator(t, p[:, 1])(s)))


def poly(u, v, pts, r=0.0):
	"""Inside is negative. r rounds the corners, keeping the size."""
	p = np.array(pts, float)
	area = 0.5 * np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1])
	if area < 0:
		p = p[::-1]
	if r > 0: # Shrink, then grow back round
		n = len(p)
		q = []
		for i in range(n):
			e0 = p[i] - p[i - 1]; e1 = p[(i + 1) % n] - p[i]
			n0 = np.array([-e0[1], e0[0]]) / np.hypot(*e0); n1 = np.array([-e1[1], e1[0]]) / np.hypot(*e1)
			m = n0 + n1
			q.append(p[i] + m * r / max(0.3, 1 + n0 @ n1))
		p = np.array(q)
	d = path(u, v, [tuple(a) for a in p] + [tuple(p[0])])
	inside = np.zeros(u.shape, bool)
	for a, b in zip(p, np.roll(p, -1, axis=0)):
		hit = (a[1] > v) != (b[1] > v)
		with np.errstate(divide="ignore", invalid="ignore"):
			inside ^= hit & (u < (b[0] - a[0]) * (v - a[1]) / (b[1] - a[1]) + a[0])
	return np.where(inside, -d, d) - r


class Body:
	def __init__(self, spec):
		s = self.s = spec
		self.nose, self.tail = s["top"][0][0], s["top"][-1][0]
		self.sill = s["sill"]
		self.wb = s["wheelbase"]
		self.top = curve(s["top"], s.get("top_soft", 22))
		self.width = curve(s["width"], 60)
		self.belt = curve(s["belt"], 40)
		self.dtop = slope(self.top)
		self.fg, self.rg = s["front_glass"], s["rear_glass"]
		self.closed = self.fg[1] > self.fg[0]
		z = np.arange(self.nose, self.tail + 1, 10.0)
		y = self.top(z)
		if self.closed: # Hood and deck only
			cab = (z > self.fg[0] - 15) & (z < self.rg[0] + 15)
			y = np.interp(z, z[~cab], y[~cab]) if (~cab).any() else y
		self.deck = curve(np.c_[z, y], 10, False)
		self.ddeck = slope(self.deck)
		h = float(self.belt(self.wb * 0.45)) - self.sill
		flank = s.get("flank", [[0, 0.055], [0.15, 0.026], [0.4, 0.004], [0.55, 0], [0.75, 0.006], [1, 0.035]])
		if flank[-1][0] <= 2: # Fractions of the height and width
			flank = [[self.sill + a * h, b * 850] for a, b in flank]
		self.flank = curve(flank, s.get("flank_soft", 9))
		mid = 0.5 * (self.sill + s["top"][0][1])
		self.nose_face = curve(s.get("nose_face", [[self.sill, 50], [mid - 60, 6], [mid, 0], [mid + 60, 10], [s["top"][0][1], 40]]), 7)
		mid = 0.45 * self.sill + 0.55 * s["top"][-1][1]
		self.tail_face = curve(s.get("tail_face", [[self.sill, 60], [mid - 120, 6], [mid - 20, 0], [mid + 10, 16], [s["top"][-1][1], 30]]), 7)
		self.arch_r, self.arch_y = s["arch"]
		self.flare = s["flare"] / s["map"][1] * s.get("flare_scale", 1.0)

	def wheel_x(self, z):
		return self.width(z) - 140

	def arch(self, y, z):
		dz = np.minimum(np.abs(z), np.abs(z - self.wb))
		return np.hypot(dz, np.maximum(y - self.arch_y, 0)) - self.arch_r

	def __call__(self, x, y, z):
		s = self.s
		x = np.abs(x)
		w = self.width(z)
		u = np.clip(x / w, 0, 1.15)
		# Side, with flares round the wheels
		a = self.arch(y, z)
		lip, reach = s.get("flare_shape", [18, 120])
		swell = 1 - step(lip, lip + reach, a)
		side = x - (w - self.flank(y) + self.flare * swell)
		# Hood and deck, rolling over into the sides
		deck, belt = self.deck(z), self.belt(z)
		roll = s.get("roll", 5.0)
		high = deck - (deck - belt) * u ** roll
		if "crest" in s:
			c = s["crest"]
			t = np.where(z < 0, z / c[1], z / c[2])
			high = high + c[0] * np.maximum(1 - t * t, 0) ** 2 * step(c[3], c[4], x)
		for f in s.get("swells", []): # Raised or sunken panel: height, x from, x to, z from, z to, softness
			high = high + f[0] * step(f[1] - f[5], f[1] + f[5], x) * (1 - step(f[2] - f[5], f[2] + f[5], x)) * step(f[3] - f[5], f[3] + f[5], z) * (1 - step(f[4] - f[5], f[4] + f[5], z))
		up = (y - high) / np.sqrt(1 + self.ddeck(z) ** 2)
		lower = smax(side, up, s.get("shoulder", 55))
		# Ends
		b0, b1, b2 = s["bow"]
		c0, c1 = s["corners"]
		front = (self.nose + b0 * u ** 2 + c0 * u ** 8 + self.nose_face(y)) - z
		rear = z - (self.tail - b1 * u ** 2 - c1 * u ** 8 - self.tail_face(y))
		r0, r1 = s["round"]
		lower = smax(lower, front * 0.95, r0 * 1.6)
		lower = smax(lower, rear * 0.95, r1 * 1.6)
		if self.closed:
			# Cabin
			zs = z - b2 * u ** 2 * (1 - step(self.fg[1], self.fg[1] + 500, z)) + s.get("bow_rear", 50) * u ** 2 * step(self.rg[1] - 500, self.rg[1], z)
			roof = (y - (self.top(zs) - s["crown"] * u ** 2 * 1.6)) / np.sqrt(1 + self.dtop(zs) ** 2)
			rise = np.maximum(y - belt, 0)
			wall = x - (w - self.flank(np.minimum(y, belt)) - s["inset"] * step(0, 40, y - belt) - s["tumble"] * rise - s.get("curl", 0.00012) * rise ** 2)
			wall = wall / np.sqrt(1 + s["tumble"] ** 2)
			cab = smax(roof, wall, s["corner"] * 1.6)
			cab = np.maximum(cab, belt - 60 - y)
			cab = np.maximum(np.maximum(cab, rear), self.fg[0] - 60 - zs)
			lower = smin(lower, cab, s.get("cowl", 22))
		for f in s.get("solids", []):
			lower = smin(lower, f[0](x, y, z), f[1])
		for f in s.get("cuts", []):
			lower = smax(lower, -f[0](x, y, z), f[1])
		return lower

	def gradient(self, p, e=2.5):
		g = np.empty(p.shape)
		for i in range(3):
			d = np.zeros(3); d[i] = e
			g[:, i] = self(*(p + d).T) - self(*(p - d).T)
		return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)


class View:
	"""One side of the car in the texture. u and v are its two axes in millimetres."""
	def __init__(self, name, rect, u0, u1, v0, v1):
		self.name, self.rect = name, rect
		x, y, w, h = rect
		self.u0, self.u1, self.v0, self.v1 = u0, u1, v0, v1
		self.px = (u1 - u0) / w
		self.u, self.v = np.meshgrid(u0 + (np.arange(w) + 0.5) * (u1 - u0) / w, v0 + (np.arange(h) + 0.5) * (v1 - v0) / h)
		shape = self.u.shape
		self.rgb = np.zeros(shape + (3,)); self.paint = np.ones(shape); self.accent = np.full(shape, 1e3)
		self.gloss = np.full(shape, 0.86); self.glass = np.zeros(shape); self.h = np.zeros(shape)

	def cover(self, d):
		return np.clip(0.5 - d / self.px, 0, 1)

	def fill(self, d, rgb, gloss=0.5, lift=0.0, edge=5.0, glass=0.0, amount=1.0):
		"""Covers d < 0 with a fixed colour, raised (or sunk) by lift over an edge that wide."""
		m = self.cover(d) * amount
		for a, value in ((self.gloss, gloss), (self.glass, glass), (self.paint, 0.0)):
			a += (value - a) * m
		rgb = np.asarray(rgb, float)
		self.rgb += (rgb - self.rgb) * m[..., None]
		self.raise_by(d, lift, edge)

	def raise_by(self, d, lift, edge=5.0):
		if lift:
			self.h += lift * (1 - step(-edge, 0, d))

	def groove(self, d, width=5.0, depth=3.5, dark=0.85):
		"""Gap between two panels along d = 0, with rolled edges."""
		w = max(width, self.px * 1.1)
		k = np.exp(-(d / (w * 0.55)) ** 4) * dark * min(1, width / w * 1.15)
		self.paint *= 1 - k
		self.rgb *= (1 - k)[..., None]
		self.gloss *= 1 - k
		self.h -= depth * np.exp(-np.abs(d) / (w * 1.1))

	def color_with_accent(self, d):
		self.accent = np.minimum(self.accent, d)

	def cut_accent(self, d):
		"""Back to the paint colour."""
		self.accent = np.maximum(self.accent, -d)


BLACK, TRIM, CHROME, AMBER, RED, WHITE = (0.012,) * 3, (0.035, 0.035, 0.038), (0.80, 0.82, 0.85), (0.90, 0.30, 0.02), (0.50, 0.010, 0.014), (0.86, 0.86, 0.84)
PANE = (0.006, 0.007, 0.009)


def window(v, d, frame=13.0, rgb=TRIM):
	v.fill(d - frame, rgb, 0.35 if rgb is TRIM else 1.0, lift=-3, edge=8)
	v.fill(d, PANE, 0.97, lift=-3, edge=5, glass=1.0)


def lamp(v, d, bulbs, tint=(0.74, 0.77, 0.80), rim=8.0):
	"""Headlamp: a clear cover over a chrome housing with bowls [u, v, radius]."""
	v.fill(d - rim, BLACK, 0.4, lift=-3, edge=6)
	v.fill(d, np.array(tint) * 0.42, 0.86)
	shade = np.clip(-d / 45, 0, 1)
	v.rgb += (np.array(tint) * 0.30)[None, None] * (shade * v.cover(d))[..., None]
	for (cu, cv, r) in bulbs:
		q = np.hypot(v.u - cu, v.v - cv) / r
		b = np.maximum(d, circle(v.u, v.v, cu, cv, r))
		v.fill(b - 5, np.array(tint) * 0.16, 0.8)
		# Bowl: dark above, bright below, as it mirrors the floor and the lights
		tone = np.clip(0.34 + 0.55 * np.clip((cv - v.v) / r, -1, 1) * q, 0.05, 1) * np.array(tint)[:, None, None]
		v.fill(b, tone.transpose(1, 2, 0), 0.92)
		v.fill(np.maximum(b, circle(v.u, v.v, cu, cv, r * 0.40)), (0.95, 0.95, 0.90), 0.95)
		v.fill(np.maximum(b, circle(v.u, v.v, cu, cv, r * 0.20)), (1.0, 0.98, 0.92), 0.95)
	v.raise_by(d, 7, 28)


def tail_lamp(v, d, rgb=RED, ribs=0.0):
	v.fill(d - 6, BLACK, 0.4, lift=-2, edge=5)
	inner = np.clip(-d / 30, 0, 1)
	c = np.array(rgb)[None, None] * (0.65 + 0.6 * inner)[..., None]
	if ribs:
		c = c * (0.86 + 0.14 * np.cos(v.v / ribs * 2 * np.pi))[..., None]
	v.fill(d, c, 0.8)
	v.raise_by(d, 5, 22)


def grille(v, d, pitch=30.0, style="bars", frame=True):
	if frame:
		v.fill(d - 9, TRIM, 0.35, lift=4, edge=8)
	v.fill(d, BLACK, 0.1, lift=-8, edge=8)
	if style == "bars":
		k = np.abs((v.v / pitch) % 1 - 0.5) * 2
		bar = step(0.45, 0.75, k)
	else: # Honeycomb-like mesh
		a = np.abs(((v.u + v.v) / pitch) % 1 - 0.5) * 2
		b = np.abs(((v.u - v.v) / pitch) % 1 - 0.5) * 2
		bar = np.maximum(step(0.62, 0.85, a), step(0.62, 0.85, b))
	m = bar * v.cover(d + 4)
	v.rgb += 0.055 * m[..., None]
	v.gloss += 0.3 * m
	v.h += 5 * m


def plate(v, cu, cv, hu=205.0, hv=48.0):
	d = box(v.u, v.v, cu, cv, hu, hv, 8)
	v.fill(d - 5, TRIM, 0.4, lift=4, edge=5)
	v.fill(d, (0.66, 0.67, 0.66), 0.45)


def number(v, text, cu, cv, height, slant=0.0, cut=False):
	"""A race number in the accent colour, or cut out of it. It reads right on the right-hand side of the car. The left shows the area given by "plate" turned round."""
	from PIL import ImageDraw, ImageFont
	big = 200
	font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", big)
	x0, y0, x1, y1 = font.getbbox(text)
	img = Image.new("L", (x1 - x0, y1 - y0)); ImageDraw.Draw(img).text((-x0, -y0), text, fill=255, font=font)
	a = np.asarray(img, float) / 255
	k = height / a.shape[0]
	fu = (cu - v.u - slant * (v.v - cv)) / k + a.shape[1] / 2
	fv = (cv - v.v) / k + a.shape[0] / 2
	soft = blur(a, max(v.px / k * 0.4, 0.1))
	m = map_coordinates(soft, [fv.ravel(), fu.ravel()], order=1, cval=0).reshape(v.u.shape)
	ink = m > 0.5
	(v.cut_accent if cut else v.color_with_accent)((distance_transform_edt(~ink) - distance_transform_edt(ink) + np.where(ink, 0.5, -0.5)) * v.px)


def screens(b, V, margin=60.0, frame=16.0, rear=True):
	"""Windscreen and rear window on the top view, following the pillars."""
	v = V["top"]
	z, x = v.u, v.v
	for i, g in enumerate((b.fg, b.rg)):
		if i == 1 and not rear:
			continue
		bow = b.s["bow"][2] * 0.8 if i == 0 else -b.s.get("bow_rear", 50) * 0.8
		zs = z - bow * (x / 800) ** 2
		half = []
		for zz in (g[0], g[1]):
			y = b.top(zz)
			half.append(b.width(zz) - b.s["inset"] - b.s["tumble"] * max(float(y) - float(b.belt(zz)), 0) - margin)
		low, high = (g[0], half[0]), (g[1], half[1])
		d = poly(zs, x, [(low[0], -low[1]), (low[0], low[1]), (high[0], high[1]), (high[0], -high[1])], 40)
		window(v, d, frame)
		if i == 0: # Wipers
			for a in ([(g[0] + 12, 560), (g[0] + 70, 60)], [(g[0] + 12, 20), (g[0] + 60, -400)]):
				v.fill(path(zs, x, a) - 6, BLACK, 0.3, lift=8, edge=5)


def bake(id, spec, detail):
	b = spec.get("solid", Body)(spec)
	nose, tail, sill = b.nose, b.tail, b.sill
	z0, z1 = nose - 20 - spec.get("pad", 0), tail + 20 + spec.get("pad", 0)  # pad: for bumpers that stand clear
	ytop = max(p[1] for p in spec["top"]) + 60
	ytop += spec.get("extra_height", 0)

	# Shell
	h = 9.0
	X = np.arange(0, HALF_WIDTH + 80, h); Y = np.arange(sill, ytop + 2 * h, h); Z = np.arange(z0 - h, z1 + 2 * h, h)
	gx, gy, gz = np.meshgrid(X, Y, Z, indexing="ij")
	f = b(gx.ravel(), gy.ravel(), gz.ravel()).reshape(gx.shape)
	v, t, _, _ = marching_cubes(f, 0.0, spacing=(h, h, h))
	v = v + [0, Y[0], Z[0]]
	v, t = settle(b, v, sill), t
	lv, lt = v.astype(np.float64), t.astype(np.int32)
	goal = spec.get("triangles", 6500)
	for _ in range(12): # Gently, a little at a time, so the triangles stay well shaped
		if len(lt) <= goal:
			break
		lv, lt = fast_simplification.simplify(lv, lt.astype(np.int32), target_count=max(goal, len(lt) // 2), agg=5)
	lv = settle(b, lv, sill)
	lt = lt[np.linalg.norm(np.cross(lv[lt[:, 1]] - lv[lt[:, 0]], lv[lt[:, 2]] - lv[lt[:, 0]]), axis=1) > 1.0]
	n = b.gradient(np.maximum(lv, [0.01, -1e9, -1e9]), SOFT)
	n[lv[:, 0] < 0.5, 0] = 0
	n /= np.linalg.norm(n, axis=1, keepdims=True)
	face = np.cross(lv[lt[:, 1]] - lv[lt[:, 0]], lv[lt[:, 2]] - lv[lt[:, 0]])
	if np.mean(np.einsum("ij,ij->i", face, n[lt[:, 0]])) > 0: # Godot wants clockwise fronts
		lt = lt[:, ::-1]

	# Views
	length = z1 - z0
	hs = int((ytop - sill) / length * SIZE)
	ht = int(HALF_WIDTH / length * SIZE)
	hf = SIZE - hs - ht - 24
	mid = SIZE // 2
	V = {
		"side": View("side", (0, 0, SIZE, hs), z0, z1, sill - 5, ytop),
		"top": View("top", (0, hs + 8, SIZE, ht), z0, z1, -40, HALF_WIDTH),
		"front": View("front", (0, hs + ht + 16, mid - 4, hf), -40, HALF_WIDTH, sill - 5, max(ytop, 0)),
		"rear": View("rear", (mid + 4, hs + ht + 16, mid - 4, hf), -40, HALF_WIDTH, sill - 5, max(ytop, 0)),
	}
	detail(b, V)

	# Ray scene: the whole car, its wings, the wheels and the ground
	full_v = np.r_[v, v * [-1, 1, 1]]
	full_t = np.r_[t, t[:, ::-1] + len(v)]
	verts, tris = [full_v], [full_t]
	def add_box(c, hx, hy, hz):
		k = np.array([[i, j, l] for i in (-1, 1) for j in (-1, 1) for l in (-1, 1)], float) * [hx, hy, hz] + c
		q = [[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]]
		tris.append(np.array(q) + sum(len(a) for a in verts)); verts.append(k)
	add_box([0, -12, 1000], 6000, 10, 8000)
	for p in spec["parts"]:
		if p[0] == "blade":
			add_box([0, p[2], p[1]], p[3], 10, p[4] / 2)
	for zz in (0, b.wb):
		for sx in (-1, 1):
			add_box([sx * (b.wheel_x(zz)), b.arch_y, zz], 120, b.arch_r * 0.8, b.arch_r * 0.8)
	scene = EmbreeScene()
	allv, allt = np.concatenate(verts).astype(np.float32), np.concatenate(tris).astype(np.int32)
	TriangleMesh(scene, allv[allt])
	nbody = len(full_t)

	color = np.zeros((SIZE, SIZE, 4)); fin = np.zeros((SIZE, SIZE, 4)); rel = np.zeros((SIZE, SIZE, 3)); diff = np.zeros((SIZE // 2, SIZE // 2, 3)); mark = np.zeros((SIZE // 2, SIZE // 2), np.uint8)
	fin[..., 0] = 1
	for name, w in V.items():
		x, y, cw, ch = w.rect
		us, vs = w.u[::4, ::4].ravel(), w.v[::4, ::4].ravel()
		if name == "side": o = np.c_[np.full(us.shape, 1500.0), vs, us]; d = [-1, 0, 0]
		elif name == "top": o = np.c_[np.maximum(vs, 0.5), np.full(us.shape, 2500.0), us]; d = [0, -1, 0]
		elif name == "front": o = np.c_[np.maximum(us, 0.5), vs, np.full(us.shape, nose - 500)]; d = [0, 0, 1]
		else: o = np.c_[np.maximum(us, 0.5), vs, np.full(us.shape, tail + 500)]; d = [0, 0, -1]
		only = EmbreeScene(); TriangleMesh(only, full_v[full_t].astype(np.float32))
		dirs = np.tile(np.array(d, np.float32), (len(o), 1))
		hit = only.run(o.astype(np.float32), dirs, query="DISTANCE")
		ok = (hit < 1e6)
		p = o + dirs * np.where(ok, hit, 0)[:, None]
		nn = b.gradient(p)
		# Light from the sky half of the room, gathered over 96 directions
		ao = np.zeros(len(p))
		rng = np.random.default_rng(1)
		N = 96
		for i in range(N):
			r1, r2 = (i + 0.5) / N, (i * 0.61803398875) % 1
			ph = 2 * np.pi * ((r2 + rng.random(len(p)) * 0.35) % 1)
			sn = np.sqrt(r1)
			loc = np.c_[sn * np.cos(ph), sn * np.sin(ph), np.full(len(p), np.sqrt(1 - r1))]
			t1 = np.cross(nn, np.where(np.abs(nn[:, 1:2]) < 0.9, [[0, 1, 0]], [[1, 0, 0]])); t1 /= np.linalg.norm(t1, axis=1, keepdims=True)
			t2 = np.cross(nn, t1)
			dr = t1 * loc[:, :1] + t2 * loc[:, 1:2] + nn * loc[:, 2:]
			dist = scene.run((p + nn * 6).astype(np.float32), dr.astype(np.float32), query="DISTANCE")
			ao += np.clip(dist / 900, 0, 1) ** 0.7
		ao = np.where(ok, ao / N, 1).reshape(w.u[::4, ::4].shape)
		n4 = nn.reshape(w.u[::4, ::4].shape + (3,))
		near = distance_transform_edt(~ok.reshape(ao.shape), return_distances=False, return_indices=True) # Beyond the outline the edge goes on
		n4, ao = n4[tuple(near)], ao[tuple(near)]
		grow = lambda a: np.asarray(Image.fromarray(a.astype(np.float32)).resize((cw, ch), Image.BICUBIC))
		ao = grow(blur(ao, 1.5))
		ng = np.stack([grow(n4[..., i]) for i in range(3)], -1)
		ng /= np.linalg.norm(ng, axis=-1, keepdims=True)
		# Slopes of the painted-on relief, laid onto the real surface
		dv, du = np.gradient(np.clip(w.h, -30, 30), w.px)
		ax = {"side": (0, 1, 2, 1), "top": (1, 2, 0, 1), "front": (2, 0, 1, -1), "rear": (2, 0, 1, 1)}[name] # facing axis, u axis, v axis, outward sign
		axu, axv = (2, 1) if name == "side" else ((2, 0) if name == "top" else (0, 1))
		steep = np.maximum(np.abs(ng[..., ax[0]]), 0.35)
		nd = np.zeros_like(ng)
		nd[..., axu] = -du * steep; nd[..., axv] = -dv * steep
		# Tight bends and the edges of details mirror softly. Sharp ones would turn the lamps into thin scribbles
		bend_by = blur(np.sqrt(sum(g ** 2 for i in range(3) for g in np.gradient(ng[..., i], w.px))), 10 / w.px)
		tilt = blur(np.hypot(du, dv), 5 / w.px)
		soft = (1 - 0.78 * step(1 / 700, 1 / 160, bend_by)) * (1 - 0.7 * step(0.02, 0.15, tilt))
		w.gloss *= np.where(w.paint > 0.5, soft, 1 - 0.5 * (1 - soft))
		sl = (slice(y, y + ch), slice(x, x + cw))
		color[sl] = np.dstack([w.rgb, w.paint])
		cavity = np.clip(1 + (w.h - blur(w.h, 14 / w.px)) * 0.05, 0.45, 1) # Sunken details are darker
		fin[sl] = np.dstack([np.clip(0.5 + w.accent / RANGE / 2, 0, 1), w.gloss, w.glass, ao * cavity])
		rel[sl] = nd
	for a in (color, fin): # No black gaps between the views, which would creep in from a distance
		a[hs:hs + 4] = a[hs - 1]; a[hs + 4:hs + 8] = a[hs + 8]
		k = hs + 8 + ht
		a[k:k + 4] = a[k - 1]; a[k + 4:k + 8] = a[k + 8]
	os.makedirs(OUT, exist_ok=True)
	color[..., :3] = np.clip(color[..., :3], 0, 1) ** (1 / 2.2)
	save(color, id + "_color")
	fin = half(fin)
	fin[..., 1:] = np.round(fin[..., 1:] * [32, 32, 64]) / [32, 32, 64] # Smaller file, and no visible steps
	save(fin, id + "_finish")
	# One set of vertices per view, split where the views meet
	fn = np.cross(lv[lt[:, 1]] - lv[lt[:, 0]], lv[lt[:, 2]] - lv[lt[:, 0]]); fn *= -1
	fn /= np.linalg.norm(fn, axis=1, keepdims=True)
	mid_z = lv[lt].mean(1)[:, 2]
	score = np.c_[fn[:, 0], fn[:, 1] * 1.25, np.where(mid_z < nose + spec.get("front_reach", 500), -fn[:, 2], -1), np.where(mid_z > tail - spec.get("rear_reach", 700), fn[:, 2], -1)]
	low = lv[lt].mean(1)[:, 1] < b.belt(mid_z) - 45 # Ledges and flares belong to the view they are seen in
	score[low, 1] = -1
	if "hollow" in spec: # Walls of a sunken headlamp: x, y, radius, z from, z to. They are painted in the top view
		c, (hx, hy, r, z0a, z1a) = lv[lt].mean(1), spec["hollow"]
		score[(np.hypot(c[:, 0] - hx, c[:, 1] - hy) < r) & (c[:, 2] > z0a) & (c[:, 2] < z1a) & (fn[:, 2] > -0.6), 1] = 9
	score[lv[lt].mean(1)[:, 1] < spec.get("floor_top", -1e9), 0] = 9
	# What lies under a spoiler can't be drawn in the top view, where the spoiler is
	only = EmbreeScene(); TriangleMesh(only, full_v[full_t].astype(np.float32))
	under = only.run((lv[lt].mean(1) + fn * 6 + [0, 8, 0]).astype(np.float32), np.tile(np.array([0, 1, 0], np.float32), (len(lt), 1)), query="DISTANCE") < 1e6
	score[under & (score[:, 3] > 0.15), 1] = -1
	pick = score.argmax(1)
	pos, nor, uv, idx = [], [], [], []
	base = 0
	rel = half(rel)
	for k, name in enumerate(("side", "top", "front", "rear")):
		tri = lt[pick == k]
		if len(tri) == 0: continue
		used, inv = np.unique(tri, return_inverse=True)
		p = lv[used]
		a, c = {"side": (p[:, 2], p[:, 1]), "top": (p[:, 2], p[:, 0]), "front": (p[:, 0], p[:, 1]), "rear": (p[:, 0], p[:, 1])}[name]
		w = V[name]; x, y, cw, ch = w.rect
		uv.append(np.c_[x + (a - w.u0) / (w.u1 - w.u0) * cw, y + (c - w.v0) / (w.v1 - w.v0) * ch] / SIZE)
		interpolate(b, {"side": 0, "top": 1, "front": 2, "rear": 2}[name], rel, diff, mark, uv[-1] * SIZE / 2, p, n[used], inv.reshape(-1, 3))
		pos.append(p); nor.append(n[used]); idx.append(inv.reshape(-1, 3) + base); base += len(used)
	r = np.clip(diff, -1, 1)
	r = np.sign(r) * np.sqrt(np.abs(r))
	save((r * 127 + 128) / 255, id + "_relief")
	plate = spec.get("plate", [0, 0, 0, 0])
	w = V["side"]
	plate = [(plate[0] - w.u0) / (w.u1 - w.u0) * w.rect[2] / SIZE, plate[1] / (w.u1 - w.u0) * w.rect[2] / SIZE, (plate[2] - plate[3] - w.v0) / (w.v1 - w.v0) * w.rect[3] / SIZE, (plate[2] + plate[3] - w.v0) / (w.v1 - w.v0) * w.rect[3] / SIZE]
	data = {"plate": plate, "vertices": np.concatenate(pos).round(2).ravel().tolist(), "normals": np.concatenate(nor).round(4).ravel().tolist(),
		"uvs": np.concatenate(uv).round(6).ravel().tolist(), "indices": np.concatenate(idx).ravel().tolist()}
	json.dump(data, open(os.path.join("/tmp" if len(sys.argv) < 3 else os.path.dirname(sys.argv[1]), id + "_mesh.json"), "w"))
	print(id, len(lt) * 2, "triangles", base, "vertices per half")


def interpolate(b, facing, slopes, diff, mark, at, pos, n, tris):
	"""Fills diff with the true normals, tilted by the slopes, less those the mesh itself will show. Goes a little past the edges too."""
	todo = []
	for t in tris:
		p, q = at[t], n[t]
		x0, y0 = np.maximum(np.floor(p.min(0)).astype(int) - 4, 0); x1, y1 = np.minimum(np.ceil(p.max(0)).astype(int) + 5, len(diff))
		e1, e2 = p[1] - p[0], p[2] - p[0]
		det = e1[0] * e2[1] - e1[1] * e2[0]
		if abs(det) < 1e-6 or x1 <= x0 or y1 <= y0:
			continue
		gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5 - p[0, 0], np.arange(y0, y1) + 0.5 - p[0, 1])
		a = (gx * e2[1] - gy * e2[0]) / det
		c = (gy * e1[0] - gx * e1[1]) / det
		past = 3.0 * max(np.hypot(*e1), np.hypot(*e2), np.hypot(*(p[2] - p[1]))) / abs(det)
		inside = (a >= -1e-6) & (c >= -1e-6) & (a + c <= 1 + 1e-6)
		m = mark[y0:y1, x0:x1]
		use = inside | ((m == 0) & (a >= -past) & (c >= -past) & (a + c <= 1 + past))
		a, c = a[use, None], c[use, None]
		mesh = q[0] + a * (q[1] - q[0]) + c * (q[2] - q[0])
		mesh /= np.maximum(np.linalg.norm(mesh, axis=1, keepdims=True), 1e-6)
		o = pos[t]
		iy, ix = np.nonzero(use)
		todo.append((iy + y0, ix + x0, mesh, o[0] + a * (o[1] - o[0]) + c * (o[2] - o[0])))
		m[inside] = 1
	iy, ix, mesh, o = (np.concatenate(k) for k in zip(*todo))
	true = b.gradient(np.maximum(o, [0.01, -1e9, -1e9]), SOFT)
	mid = np.clip(o[:, 0] / SOFT, 0, 1) # Straight across at the centreline
	true[:, 0] *= mid
	true += slopes[iy, ix]
	true /= np.maximum(np.linalg.norm(true, axis=1, keepdims=True), 1e-9)
	# The length doesn't matter, so where possible only two of the three numbers are used, which halves the file
	k = np.where(true[:, facing] * mesh[:, facing] > 0.06, mesh[:, facing] / np.where(true[:, facing] == 0, 1, true[:, facing]), 1.0)
	diff[iy, ix] = np.round((true * np.where(k < 2.5, k, 1.0)[:, None] - mesh) / FINE) * FINE


def settle(b, v, sill):
	"""Moves vertices exactly onto the surface, keeping the open edges at the centreline and sill."""
	v = v.copy()
	mid, low = v[:, 0] < 2.0, v[:, 1] < sill + 2.0
	for _ in range(3):
		p = np.maximum(v, [0.01, -1e9, -1e9])
		g = b.gradient(p)
		g[mid, 0] = 0; g[low, 1] = 0
		v -= g * np.clip(b(*p.T), -15, 15)[:, None] * 0.9
	v[mid, 0] = 0
	v[low, 1] = sill
	return v


def blur(a, s):
	return gaussian_filter(a, s)


def half(a):
	return a.reshape(SIZE // 2, 2, SIZE // 2, 2, -1).mean((1, 3))


def save(a, name):
	Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
	import bodies
	specs = json.load(open(sys.argv[1]))
	for id in sys.argv[2:]:
		spec = specs.get(id, {}) # The formula cars have their whole shape in formula.py
		extra, detail = bodies.ALL[id]
		spec.update(extra)
		bake(id, spec, detail)
