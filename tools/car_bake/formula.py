"""Hulls of the formula cars: nose, cockpit with the driver, engine cover, sidepods and floor, at ten times model size.
The wings, suspension, mirrors and halo are separate parts, see src/car/formula_body.gd.
Curves are [z, value], z behind the front axle. The rear axle is at WB.
"""
import numpy as np
from bake import *
from bodies import rounded, louvres, painted

WB = 2640.0


def ellipsoid(cx, cy, cz, rx, ry, rz):
	def f(x, y, z):
		q = np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2)
		return (q - 1) * min(rx, ry, rz)
	return f


class Formula(Body):
	def __init__(self, s):
		self.s = s
		self.nose, self.tail, self.sill, self.wb = s["top"][0][0], s["top"][-1][0], s["sill"], WB
		for k, soft in (("top", 40), ("low", 40), ("half", 50), ("square", 60), ("spine", 40), ("spine_half", 40), ("pod_top", 40), ("pod_out", 40), ("pod_under", 60), ("floor", 30), ("rim", 30)):
			setattr(self, k, curve(s[k], soft))
		self.belt = lambda z: np.full(np.shape(z), -1e9)
		self.arch_r, self.arch_y = 300.0, 300.0

	def wheel_x(self, z):
		return 720.0

	def __call__(self, x, y, z):
		s = self.s
		x = np.maximum(np.abs(x), 1e-3)
		# Tub: rounded box sections from the nose to the gearbox
		low, top, half = self.low(z), self.top(z), self.half(z)
		n = self.square(z)
		cy, hy = 0.5 * (low + top), 0.5 * (top - low)
		q = ((x / half) ** n + (np.abs(y - cy) / hy) ** n) ** (1 / n)
		f = (q - 1) * np.minimum(half, hy) * 0.9
		tip = self.nose + s["tip"] * (x / float(self.half(self.nose))) ** 2 - z
		f = smax(f, tip, 60)
		f = smax(f, z - self.tail, 30)
		# Cockpit sides and headrest
		c = s["cockpit"] # front, back, half width of the opening
		sides = smax(smax(y - self.rim(z), x - self.half(z) * 0.93, 90), np.maximum(300 - y, np.maximum(c[0] - 60 - z, z - c[1] - 160)), 40)
		f = smin(f, sides, 50)
		# Engine cover, narrowing to the spine
		spine = self.spine(z)
		wide = self.spine_half(z)
		cover = smax(y - spine, (x - wide - s["spread"] * np.maximum(spine - y, 0) ** 1.12) * 0.85, 70)
		cover = smax(cover, np.maximum(s["airbox"][0] + s["airbox"][1] * (spine - y) - z, 250 - y), 24)
		f = smin(f, cover, 60)
		a = s["intake"] # y, half width, half height
		f = smax(f, -np.maximum(((x / a[1]) ** 2.4 + (np.abs(y - a[0]) / a[2]) ** 2.4) ** (1 / 2.4) * a[2] - a[2], z - s["airbox"][0] - 150), 12)
		# Opening for the driver
		mid, reach = 0.5 * (c[0] + c[1]), 0.5 * (c[1] - c[0])
		hole = ((x / c[2]) ** 2.6 + (np.abs(z - mid) / reach) ** 2.6) ** (1 / 2.6) - 1
		f = smax(f, -np.maximum(hole * c[2], c[3] - y), 26)
		# Sidepods, undercut below and sloping down behind
		p = s["pod"] # inlet z, sweep, [inlet centre x, y, half width, half height]
		out = self.pod_out(z) - self.pod_under(z) * (1 - step(150, p[2][1], y)) ** 1.5
		roof = self.pod_top(z) - s.get("pod_crown", 30) * np.clip((x - 200) / 450, 0, 1.2) ** 3
		pod = smax(x - out, (y - roof) * 0.94, s.get("pod_round", 110))
		front = p[0] + p[1] * np.clip((x - 250) / 400, 0, 1.2) ** 2 - z + s.get("pod_rake", 0.0) * (roof - y)
		pod = smax(pod, front, 50)
		pod = np.maximum(pod, 100 - x)
		m = p[2]
		inlet = np.maximum(((np.abs(x - m[0]) / m[2]) ** 3.5 + (np.abs(y - m[1]) / m[3]) ** 3.5) ** (1 / 3.5) * m[3] - m[3], z - p[0] - 210)
		pod = smax(pod, -inlet, 22)
		f = smin(f, pod, s.get("pod_melt", 60))
		# Floor and diffuser
		plank = np.maximum(np.maximum(y - 78, x - self.floor(z)), np.maximum(s["floor"][0][0] - z, z - s["floor"][-1][0]))
		f = smin(f, plank, 12)
		rise = 78 + 0.42 * np.maximum(z - WB - 40, 0)
		diffuser = np.maximum(np.maximum(y - rise, x - 330), np.maximum(WB - 60 - z, z - WB - 330))
		f = np.minimum(f, diffuser)
		# Driver
		h = s["helmet"] # y, z
		f = np.minimum(f, smin(ellipsoid(0, h[0], h[1], 118, 138, 142)(x, y, z), ellipsoid(0, h[0] - 60, h[1] - 55, 88, 80, 105)(x, y, z), 30))
		return np.minimum(f, ellipsoid(0, h[0] - 215, h[1] + 20, 165, 120, 110)(x, y, z))


CARBON = (0.022, 0.023, 0.025)


def surface(b, v):
	"""Where the surface is under every pixel of a view, as x, y, z. The same rule can then colour all views, so they meet cleanly."""
	u, w = v.u[::3, ::3], v.v[::3, ::3]
	near, far, sign = {"side": (900, 0, -1), "top": (1000, 0, -1), "front": (b.nose - 20, b.tail, 1), "rear": (b.tail + 20, b.nose, -1)}[v.name]
	at = np.full(u.shape, float(near)); todo = np.ones(u.shape, bool); step_by = 9.0
	place = lambda t, k: {"side": (t, w[k], u[k]), "top": (np.abs(w[k]), t, u[k]), "front": (np.abs(u[k]), w[k], t), "rear": (np.abs(u[k]), w[k], t)}[v.name]
	for _ in range(600):
		if not todo.any():
			break
		d = b(*place(at[todo], todo))
		at[todo] += sign * np.clip(d * 0.6, 1.5, 60)
		k = np.nonzero(todo)
		done = (d < 1.5) | ((at[todo] - far) * sign > 0)
		todo[k[0][done], k[1][done]] = False
	full = np.asarray(Image.fromarray(at.astype(np.float32)).resize(v.u.shape[::-1], Image.BILINEAR), float)
	return {"side": (full, v.v, v.u), "top": (np.abs(v.v), full, v.u), "front": (np.abs(v.u), v.v, full), "rear": (np.abs(v.u), v.v, full)}[v.name]


def common(b, V, livery):
	"""Livery (colour where livery(x, y, z) < 0), openings, floor, driver and panel gaps."""
	s = b.s
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	c, h, p = s["cockpit"], s["helmet"], s["pod"]
	mid, reach = 0.5 * (c[0] + c[1]), 0.5 * (c[1] - c[0])
	helmet = lambda x, y, z: np.minimum(ellipsoid(0, h[0], h[1], 118, 138, 142)(x, y, z), ellipsoid(0, h[0] - 60, h[1] - 55, 88, 80, 105)(x, y, z))
	m, a = p[2], s["intake"]
	for v in V.values():
		x, y, z = surface(b, v)
		x = np.abs(x)
		v.color_with_accent(livery(x, y, z))
		v.fill(y - 95, CARBON, 0.45)
		v.fill(np.maximum(np.maximum(y - 92 - 0.42 * np.maximum(z - WB - 40, 0), x - 342), WB - 60 - z), CARBON, 0.35)
		head = helmet(x, y, z) - 9
		hole = (((x / c[2]) ** 2.6 + (np.abs(z - mid) / reach) ** 2.6) ** (1 / 2.6) - 1) * c[2]
		if v.name in ("top", "front"):
			v.fill(np.maximum(hole - 14, c[3] - y), TRIM, 0.4)
			v.fill(np.maximum(hole, c[3] - 40 - y), BLACK, 0.12)
			suit = np.maximum(ellipsoid(0, h[0] - 215, h[1] + 20, 165, 120, 110)(x, y, z) - 6, hole)
			v.fill(suit, (0.07, 0.07, 0.08), 0.15)
			v.fill(np.maximum(suit, np.abs(x - 66) - 15), (0.55, 0.56, 0.58), 0.2)
		# Helmet: a dark visor, and a stripe over the top
		painted(v, head, 0)
		v.cut_accent(head)
		v.color_with_accent(np.maximum(head, np.minimum(26 - x, h[0] - 62 - y)))
		visor = np.maximum(np.abs(y - h[0] - 4) - 38, z - h[1] - 12 - 0.7 * (y - h[0]))
		v.fill(np.maximum(head, visor - 7), TRIM, 0.4); v.fill(np.maximum(head, visor), PANE, 0.98)
	# Inlets
	fx, fy = front.u, front.v
	d = (((np.abs(fx - m[0]) / m[2]) ** 3.5 + (np.abs(fy - m[1]) / m[3]) ** 3.5) ** (1 / 3.5) - 1) * m[3]
	front.fill(d - 5, CARBON, 0.4); front.fill(d + 3, (0.004,) * 3, 0.05)
	d = np.maximum((((np.abs(fx) / a[1]) ** 2.4 + (np.abs(fy - a[0]) / a[2]) ** 2.4) ** (1 / 2.4) - 1) * a[2], 40 - helmet(np.abs(fx), fy, h[1]))
	front.fill(d - 4, CARBON, 0.4); front.fill(d + 2, (0.004,) * 3, 0.05)
	# Gaps: nose joint, engine cover
	n = s["seams"]
	side.groove(z_line(side, n[0], 120, 900), 5)
	top.groove(z_line(top, n[0], -400, 400), 5)
	side.groove(path(side.u, side.v, bend([(n[1], float(b.top(n[1])) + 20), (n[1] + 70, float(b.top(n[1])) - 30), (WB - 300, 420), (WB + 60, 330)])), 5)
	# Diffuser strakes and the rain light
	for i in range(-2, 3):
		rear.fill(np.maximum(np.abs(rear.u - 130 * i) - 5, rear.v - 200), CARBON, 0.6, lift=5, edge=5)
	rear.fill(box(rear.u, rear.v, 0, s["light"], 46, 34, 8), BLACK, 0.4, lift=6, edge=6)
	tail_lamp(rear, box(rear.u, rear.v, 0, s["light"], 36, 25, 6), ribs=14)


def z_line(v, z, a, b):
	return path(v.u, v.v, [(z, a), (z, b)])


def modern(b, V):
	def livery(x, y, z):
		# The rear is parted from the front along a line that leans over the pods, with a thin one ahead of it
		lean = z - 1640 + 0.55 * (y - 500) - 0.30 * x + 90 * np.sin(y / 130)
		d = np.minimum(-lean, np.abs(lean + 62) - 17)
		spear = np.maximum(x - np.interp(z, [-900, -500, 760], [34, 60, 6]), np.maximum(z - 760, b.top(z) * 0.93 - y))
		flank = np.maximum(np.abs(y - np.interp(z, [-900, 0, 1000], [180, 330, 420])) - np.interp(z, [-900, 300, 900], [6, 16, 2]), z - 900)
		return np.minimum(np.minimum(d, spear), flank)
	common(b, V, livery)
	louvres(V["top"], 1360, 1640, 340, 480, 5)
	number(V["side"], "16", 2140, 565, 150, 0.15, cut=True)


def high_nose(b, V):
	wave = curve([[-950, 330], [-300, 370], [500, 340], [1050, 270], [1500, 250], [2000, 330], [2640, 330], [3000, 260]], 60)
	def livery(x, y, z):
		w = wave(z)
		d = np.minimum(y - w, np.abs(y - w - 28) - 7)
		d = np.minimum(d, z + 745) # Nose tip
		pair = np.maximum(np.abs(x - np.interp(z, [-950, 760], [16, 130])) - 15, np.maximum(z - 760, b.top(z) * 0.85 - y))
		ridge = np.maximum(b.spine(z) - 95 - y, 1500 - z) # Back of the engine cover
		return np.minimum(np.minimum(d, pair), ridge)
	common(b, V, livery)
	side = V["side"]
	for i in range(5): # Gills in the pods
		side.fill(poly(side.u, side.v, [(1800 + 62 * i, 400), (1815 + 62 * i, 470), (1837 + 62 * i, 470), (1822 + 62 * i, 400)], 5), BLACK, 0.3, lift=-7, edge=8)
	number(side, "31", 1420, 420, 120)


def low_nose(b, V):
	def livery(x, y, z):
		bend_back = z - 0.9 * x - 0.3 * (b.top(z) - y)
		d = np.minimum(np.abs(bend_back + 150) - 140, np.abs(bend_back - 65) - 26)
		d = np.where(z < 640, d, 1e3)
		d = np.minimum(d, np.maximum(np.minimum(y - 235, np.abs(y - 275) - 11), 860 - z))
		return np.minimum(d, np.maximum(1445 - z, 790 - 0.32 * (z - 1450) - y))
	common(b, V, livery)
	number(V["side"], "03", 1450, 375, 105)


ALL = {
	"f1_modern": ({"solid": Formula, "sill": 40.0, "floor_top": 98.0, "parts": [["blade", 1, 1, 1, 1]], "extra_height": 340, "front_reach": 4000, "rear_reach": 500, "light": 262, "plate": [2140, 140, 565, 95],
		"top": [[-870, 215], [-760, 262], [-400, 372], [0, 478], [400, 566], [800, 622], [1100, 630], [1500, 610], [2000, 530], [2640, 400], [3000, 310]],
		"low": [[-870, 152], [-700, 146], [-300, 175], [100, 150], [500, 100], [800, 70], [2000, 70], [2640, 110], [3000, 200]],
		"half": [[-870, 88], [-700, 108], [-300, 128], [100, 160], [500, 215], [850, 275], [1300, 295], [1700, 270], [2200, 190], [2640, 105], [3000, 58]],
		"square": [[-870, 2.6], [0, 3.2], [800, 3.6], [2000, 3.0], [3000, 2.6]], "tip": 45,
		"rim": [[700, 600], [900, 640], [1150, 690], [1400, 730], [1600, 720]], "cockpit": [815, 1385, 172, 470],
		"spine": [[1300, 915], [1450, 935], [1620, 925], [1900, 845], [2300, 700], [2640, 560], [3000, 390]], "spine_half": [[1300, 62], [1600, 52], [2000, 22], [2500, 9], [3000, 7]], "spread": 0.30,
		"airbox": [1400, 0.16], "intake": [842, 96, 62],
		"pod_top": [[900, 560], [1200, 568], [1500, 545], [1900, 440], [2300, 270], [2560, 150], [2700, 90]],
		"pod_out": [[900, 660], [1300, 676], [1700, 655], [2050, 560], [2300, 420], [2560, 250], [2700, 150]],
		"pod_under": [[900, 270], [1300, 235], [1800, 120], [2300, 30], [2700, 0]], "pod": [975, 110, [455, 455, 165, 62]], "pod_rake": -0.25, "pod_round": 120, "pod_crown": 45, "pod_melt": 90,
		"floor": [[800, 330], [900, 480], [1050, 640], [1400, 690], [2080, 690], [2240, 590], [2320, 480], [2900, 440]],
		"helmet": [742, 1205], "seams": [-330, 1470]}, modern),
	"f1_2000s": ({"solid": Formula, "sill": 40.0, "floor_top": 98.0, "parts": [["blade", 1, 1, 1, 1]], "extra_height": 340, "front_reach": 4000, "rear_reach": 500, "light": 250, "plate": [1420, 120, 420, 80],
		"top": [[-930, 372], [-800, 425], [-400, 492], [0, 540], [500, 578], [900, 592], [1200, 596], [1500, 580], [2000, 500], [2640, 370], [2960, 290]],
		"low": [[-930, 300], [-700, 285], [-300, 262], [100, 215], [500, 130], [800, 75], [2000, 70], [2640, 110], [2960, 200]],
		"half": [[-930, 74], [-700, 104], [-300, 138], [100, 172], [500, 208], [850, 245], [1300, 262], [1700, 235], [2200, 165], [2640, 98], [2960, 55]],
		"square": [[-930, 2.3], [0, 3.0], [800, 3.6], [2000, 2.8], [2960, 2.5]], "tip": 60,
		"rim": [[700, 570], [900, 600], [1150, 655], [1400, 720], [1600, 715]], "cockpit": [850, 1415, 162, 450],
		"spine": [[1300, 905], [1480, 930], [1640, 915], [1900, 800], [2200, 640], [2640, 465], [2960, 340]], "spine_half": [[1300, 58], [1600, 46], [2000, 24], [2500, 14], [2960, 12]], "spread": 0.27,
		"airbox": [1450, 0.10], "intake": [848, 88, 64],
		"pod_top": [[950, 530], [1300, 545], [1700, 520], [2100, 400], [2400, 260], [2560, 170], [2680, 100]],
		"pod_out": [[950, 655], [1300, 660], [1750, 640], [2100, 500], [2350, 330], [2560, 215], [2680, 130]],
		"pod_under": [[950, 210], [1300, 150], [1800, 60], [2300, 10], [2680, 0]], "pod": [1050, 60, [440, 370, 165, 112]], "pod_rake": 0.0, "pod_round": 80, "pod_crown": 20, "pod_melt": 50,
		"floor": [[1000, 300], [1100, 560], [1250, 650], [2100, 650], [2250, 560], [2330, 460], [2880, 420]],
		"helmet": [728, 1255], "seams": [-380, 1520]}, high_nose),
	"f1_1990s": ({"solid": Formula, "sill": 40.0, "floor_top": 98.0, "parts": [["blade", 1, 1, 1, 1]], "extra_height": 340, "front_reach": 4000, "rear_reach": 500, "light": 230, "plate": [1450, 110, 375, 70],
		"top": [[-910, 178], [-780, 225], [-400, 330], [0, 425], [400, 500], [800, 540], [1200, 548], [1500, 540], [2000, 470], [2640, 350], [2940, 270]],
		"low": [[-910, 112], [-700, 104], [-300, 96], [300, 78], [800, 70], [2000, 70], [2640, 110], [2940, 190]],
		"half": [[-910, 92], [-700, 128], [-300, 165], [100, 200], [500, 238], [850, 275], [1300, 290], [1700, 270], [2200, 200], [2640, 125], [2940, 75]],
		"square": [[-910, 2.4], [0, 2.8], [800, 3.2], [2000, 2.8], [2940, 2.5]], "tip": 60,
		"rim": [[700, 540], [900, 565], [1150, 600], [1400, 650], [1600, 640]], "cockpit": [780, 1375, 182, 410],
		"spine": [[1300, 835], [1480, 862], [1650, 850], [1950, 745], [2250, 600], [2640, 450], [2940, 330]], "spine_half": [[1300, 82], [1600, 68], [2000, 42], [2500, 26], [2940, 22]], "spread": 0.24,
		"airbox": [1430, 0.0], "intake": [762, 108, 78],
		"pod_top": [[800, 452], [1200, 470], [1700, 455], [2100, 385], [2450, 270], [2600, 190], [2700, 120]],
		"pod_out": [[800, 660], [1200, 676], [1800, 665], [2150, 560], [2400, 410], [2600, 270], [2700, 170]],
		"pod_under": [[800, 40], [2700, 0]], "pod": [880, 30, [450, 290, 180, 125]], "pod_round": 60, "pod_crown": 12, "pod_melt": 40,
		"floor": [[840, 300], [900, 640], [1000, 690], [2120, 690], [2260, 580], [2330, 470], [2860, 440]],
		"helmet": [668, 1195], "seams": [-360, 1510]}, low_nose),
}
