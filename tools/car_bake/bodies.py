"""What makes each body itself: finer curves than src/car/body_specs.gd has, and its lamps, grilles, gaps and livery.
All stripes and numbers are made up. No makers' badges, teams or sponsors.

The first five are here, the others in minis.py, race.py and formula.py. An entry is (shape, details). Shape keys on top of the ones in body_specs.gd:
  flank       [y, how far in] of the side below the windows     nose_face / tail_face  [y, how far back] seen from the side
  shoulder    how softly the side turns into the hood           roll  higher = flatter hood with a tighter edge
  flare_shape [flat lip, fade] round the wheels                 swells  raised panels on hood, roof or deck
  solids      extra shapes to melt in                           plate  [z, half width, y, half height] of the door number
"""
import numpy as np
from bake import *


def rounded(cx, cy, cz, hx, hy, hz, r):
	def f(x, y, z):
		a, b, c = np.abs(x - cx) - hx + r, np.abs(y - cy) - hy + r, np.abs(z - cz) - hz + r
		return np.sqrt(np.maximum(a, 0) ** 2 + np.maximum(b, 0) ** 2 + np.maximum(c, 0) ** 2) + np.minimum(np.maximum(np.maximum(a, b), c), 0) - r
	return f


def slab(z0, z1, y0, y1, half, thick, sweep=0.0):
	"""A spoiler lip rising from (z0, y0) to (z1, y1), its ends swept."""
	k = (y1 - y0) / (z1 - z0)
	def f(x, y, z):
		zs = z - sweep * (x / half) ** 2
		a = np.abs(y - y0 - k * (zs - z0)) / np.sqrt(1 + k * k) - thick
		return np.maximum(np.maximum(a, np.abs(zs - 0.5 * (z0 + z1)) - 0.5 * (z1 - z0)), x - half)
	return f


def drum(cx, cy, r, z0, z1):
	"""A lamp housing, or the hole for one, along the car."""
	return lambda x, y, z: np.maximum(np.hypot(x - cx, y - cy) - r, np.abs(z - 0.5 * (z0 + z1)) - 0.5 * (z1 - z0))


def painted(v, d, lift, edge=9.0):
	"""A raised or sunken part in the car's colour."""
	v.fill(d, (0, 0, 0), 0.86, lift=lift, edge=edge)
	v.paint += (1 - v.paint) * v.cover(d)


def louvres(v, u0, u1, v0, v1, n, along_u=True, width=0.42):
	"""Slats across the car: n slots between u0 and u1."""
	for i in range(n):
		c = u0 + (i + 0.5) * (u1 - u0) / n
		v.fill(box(v.u, v.v, c, 0.5 * (v0 + v1), width * 0.5 * (u1 - u0) / n, 0.5 * (v1 - v0), 5), BLACK, 0.3, lift=-7, edge=10)


def stratos(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	window(side, poly(z, y, [(330, 772), (560, 885), (880, 1062), (1190, 1080), (1385, 1045), (1505, 985), (1200, 878), (900, 826)], 22), 9)
	side.groove(path(z, y, bend([(300, 745), (330, 560), (390, 330), (440, 285)]) + [(1440, 285)] + bend([(1440, 285), (1490, 560), (1530, 960)])))
	side.fill(box(z, y, 1385, 870, 50, 26, 8), BLACK, 0.5, lift=-8, edge=8)
	side.fill(box(z, y, 1700, 800, 62, 62, 16), BLACK, 0.3, lift=-8, edge=10)
	side.fill(box(z, y, 1700, 800, 62, 5, 2), TRIM, 0.4); side.fill(box(z, y, 1700, 770, 62, 5, 2), TRIM, 0.4); side.fill(box(z, y, 1700, 830, 62, 5, 2), TRIM, 0.4)
	side.groove(path(z, y, bend([(1560, 1010), (1610, 700), (1700, 520), (1880, 420)])), 6)
	side.groove(path(z, y, bend([(170, 715), (200, 600), (330, 520)])), 6)
	side.fill(box(z, y, -560, 480, 46, 17, 8), AMBER, 0.85, lift=4, edge=10)
	x, tz = top.v, top.u
	screens(b, V, 22, 13, rear=False)
	# Hood: two banks of louvres between square lamp lids
	louvres(top, -560, -60, 45, 330, 13)
	top.groove(box(tz, x, -505, 520, 115, 118, 14), 6)
	top.groove(path(tz, x, bend([(-690, 0), (-685, 340), (-600, 660)]) + bend([(-600, 690), (-420, 780)])), 6)
	top.groove(path(tz, x, bend([(120, 0), (150, 300), (175, 440)]) + [(-560, 385)]), 5)
	# Engine cover: wide slats over the glassless rear
	louvres(top, 1560, 2330, -480, 480, 8, width=0.55)
	top.groove(path(tz, x, [(1510, -560), (1510, 560), (2620, 600), (2620, -600)]), 7)
	fx, fy = front.u, front.v
	front.fill(poly(fx, fy, [(-560, 365), (560, 365), (500, 262), (-500, 262)], 24), BLACK, 0.2, lift=-12, edge=16)
	lamp(front, box(fx, fy, 640, 322, 92, 34, 10), [(600, 322, 28), (670, 322, 28)], rim=7)
	rx, ry = rear.u, rear.v
	rear.fill(box(rx, ry, 0, 738, 505, 78, 20), BLACK, 0.3, lift=-8, edge=12)
	for i in range(4):
		rear.fill(box(rx, ry, 0, 692 + 31 * i, 490, 6, 3), TRIM, 0.45, lift=4, edge=5)
	tail_lamp(rear, circle(rx, ry, 645, 738, 92))
	rear.fill(circle(rx, ry, 645, 738, 34), (0.62, 0.62, 0.62), 0.9, lift=2, edge=14)
	rear.groove(np.abs(circle(rx, ry, 645, 738, 64)), 4, 2)
	plate(rear, 0, 545)
	rear.groove(path(rx, ry, [(-900, 455), (900, 455)]), 6)
	for px in (150,):
		rear.fill(circle(rx, ry, px, 300, 52), CHROME, 1.0, lift=8, edge=10)
		rear.fill(circle(rx, ry, px, 300, 38), BLACK, 0.2, lift=-10, edge=8)
	# Livery: a wedge that opens from the nose to the tail, with a thin line over it, and a broad stripe over the roof
	low = 330 + 40 * step(-700, 2800, z)
	high = 372 + 330 * step(400, 2900, z)
	side.color_with_accent(np.maximum(np.maximum(low - y, y - high), 330 - z))
	side.color_with_accent(np.maximum(np.abs(y - high - 42) - 9, 330 - z))
	rear.color_with_accent(np.maximum(370 - ry, ry - 640))
	top.color_with_accent(np.maximum(np.maximum(np.abs(x) - 300, 860 - tz), tz - 2620))
	number(side, "28", 985, 632, 270)


def rs200(b, V, rally=True):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	window(side, poly(z, y, [(470, 915), (830, 1190), (1300, 1232), (1405, 925)], 24), 10)
	window(side, poly(z, y, [(1480, 930), (1385, 1230), (1500, 1216), (1880, 1040), (1905, 955)], 20), 9)
	for i in range(6): # Slats over the rear quarter
		side.fill(np.maximum(np.abs(y - 968 - 42 * i) - 7, poly(z, y, [(1500, 940), (1405, 1215), (1500, 1200), (1870, 1035), (1890, 965)], 10)), TRIM, 0.45, lift=5, edge=6)
	side.groove(path(z, y, bend([(440, 895), (380, 760), (372, 520), (410, 290)]) + [(1400, 275)] + bend([(1400, 275), (1440, 560), (1440, 915)])))
	side.groove(path(z, y, [(-640, 596), (3140, 640)]), 7, 4) # The waist line round the car
	side.fill(box(z, y, 1355, 800, 40, 24, 8), BLACK, 0.5, lift=-7, edge=8)
	side.groove(path(z, y, bend([(1960, 1000), (1990, 800), (2060, 645)])), 5)
	side.groove(box(z, y, 1690, 800, 58, 58, 14), 4)
	side.fill(box(z, y, 330, 540, 34, 14, 6), AMBER, 0.85, lift=4, edge=8)
	side.groove(path(z, y, [(410, 288), (2170, 300)]), 5)
	tail_lamp(side, poly(z, y, [(3085, 700), (3085, 795), (3300, 795), (3300, 700)], 10), AMBER, ribs=20)
	side.fill(poly(z, y, [(-900, 452), (-900, 498), (-600, 498), (-600, 452)], 8), AMBER, 0.85, lift=4, edge=10)
	x, tz = top.v, top.u
	screens(b, V, 60)
	top.groove(path(tz, x, bend([(-640, 0), (-630, 380), (-560, 690)]) + bend([(-560, 690), (-200, 735), (190, 725)])), 6)
	top.groove(path(tz, x, [(188, -700), (188, 720)]), 8, 4)
	top.fill(poly(tz, x, [(-330, 330), (-180, 215), (-150, 330), (-250, 440)], 10), BLACK, 0.3, lift=-10, edge=14)
	painted(top, poly(tz, x, [(-500, -260), (-500, 260), (-330, 210), (-330, -210)], 30), 7, 60)
	louvres(top, 2390, 2640, -420, 420, 4)
	top.fill(box(tz, x, -640, 560, 175, 112, 10), BLACK, 0.3) # Hollow round the headlamp
	fx, fy = front.u, front.v
	lamp(front, circle(fx, fy, 560, 640, 90), [(560, 640, 78)], rim=12)
	front.fill(box(fx, fy, 0, 545, 760, 24, 10), BLACK, 0.3, lift=-10, edge=12)
	front.fill(box(fx, fy, 690, 478, 118, 26, 8), AMBER, 0.85, lift=4, edge=12)
	grille(front, box(fx, fy, 0, 330, 340, 50, 18), 32)
	grille(front, box(fx, fy, 600, 350, 130, 30, 12), 28, frame=False)
	plate(front, 0, 455, 215, 46)
	front.fill(box(fx, fy, 0, 1352, 300, 17, 10), BLACK, 0.3, lift=-6, edge=8) # Roof scoop
	rx, ry = rear.u, rear.v
	rear.fill(box(rx, ry, 0, 1338, 300, 26, 12), BLACK, 0.3, lift=-6, edge=8)
	rear.fill(box(rx, ry, 0, 748, 1000, 62, 8), BLACK, 0.5, lift=-6, edge=10)
	tail_lamp(rear, box(rx, ry, 700, 748, 105, 52, 8), AMBER, ribs=20)
	tail_lamp(rear, box(rx, ry, 505, 748, 82, 52, 8), ribs=20)
	rear.fill(box(rx, ry, 385, 748, 32, 52, 6), (0.62, 0.62, 0.62), 0.85, lift=4, edge=10)
	plate(rear, 0, 748)
	for cx, w in ((0, 175), (420, 185)): # Mesh in the bumper
		grille(rear, box(rx, ry, cx, 450, w, 62, 12), 30, "mesh")
	for cx, w in ((0, 290), (535, 195)): # Openings under the tail spoiler
		rear.fill(box(rx, ry, cx, 1036, w, 32, 10), BLACK, 0.3, lift=-9, edge=12)
	rear.groove(path(rx, ry, [(-900, 600), (900, 600)]), 6)
	rear.fill(poly(rx, ry, [(-560, 200), (-520, 290), (520, 290), (560, 200)], 20), BLACK, 0.4, lift=-10, edge=14)
	if not rally: # The Mini has its own
		return
	# Livery: three leaning bars over the rear wheel, two on the hood and a line along the sill
	lean = z + 0.62 * (y - 300)
	for c, w in ((2300, 120), (2560, 70), (2745, 34)):
		side.color_with_accent(np.maximum(np.maximum(np.abs(lean - c) - w, 330 - y), y - 900))
	side.color_with_accent(np.maximum(np.abs(y - 345) - 28, z - 2300))
	slant = tz + 0.45 * x
	for c, w in ((-20, 60), (120, 26)):
		top.color_with_accent(np.maximum(np.abs(slant - c) - w, tz - 175))
	number(side, "52", 915, 610, 270)


def basics(b, V, door, hood=None, boot=None, seams=(0, 0), handle=0, filler=None, margin=60, frame=14, rear=True):
	"""The gaps every car has. door = z of its edges [front low, front high, rear high, rear low], hood / boot = [z from, z to, half width],
	seams = height of the gap above the front and rear bumper, handle = its height, filler = [z, y, radius]."""
	side, top = V["side"], V["top"]
	z, y = side.u, side.v
	if door:
		low = b.sill + 85
		f, r = float(b.belt(door[1])) + 20, float(b.belt(door[2])) + 20
		side.groove(path(z, y, bend([(door[1], f), (0.5 * (door[0] + door[1]) - 12, 0.5 * (f + low)), (door[0], low + 40), (door[0] + 40, low)]) + [(door[3] - 40, low)] + bend([(door[3] - 40, low), (door[3], low + 40), (0.5 * (door[2] + door[3]) + 6, 0.5 * (r + low)), (door[2], r)])))
		if handle:
			side.fill(box(z, y, door[2] - 100, handle, 60, 20, 10), BLACK, 0.5, lift=-7, edge=8)
			painted(side, box(z, y, door[2] - 100, handle + 5, 66, 11, 9), 9, 8)
	if filler:
		side.groove(circle(z, y, *filler), 4)
	if seams[0]:
		side.groove(path(z, y, bend([(b.nose - 20, seams[0]), (b.nose + 200, seams[0] - 5), (-b.arch_r * 0.93, seams[0] - 60)])))
		V["front"].groove(np.abs(V["front"].v - seams[0]) + 0.0, 6)
	if seams[1]:
		side.groove(path(z, y, bend([(b.tail + 20, seams[1]), (b.tail - 200, seams[1] - 5), (b.wb + b.arch_r * 0.93, seams[1] - 60)])))
		V["rear"].groove(np.abs(V["rear"].v - seams[1]) + 0.0, 6)
	x, tz = top.v, top.u
	if b.closed:
		screens(b, V, margin, frame, rear)
	if hood:
		a, c, w = hood
		top.groove(path(tz, x, bend([(a, 0), (a + 10, w * 0.5), (a + 70, w * 0.92), (a + 160, w)]) + bend([(a + 160, w), (0.5 * (a + c), w * 1.04), (c, w * 1.05)]) + [(c, 0)]))
	if boot:
		a, c, w = boot
		top.groove(path(tz, x, [(a, 0), (a, w), (c, w * 0.96)] + ([(c, 0)] if c < b.tail - 20 else [])), 6)


def hatch(b, V, y0, y1, x0, x1, frame=14):
	"""Rear window of a hatchback, steep enough to be seen from behind."""
	v = V["rear"]
	window(v, poly(v.u, v.v, [(-x0, y0), (x0, y0), (x1, y1), (-x1, y1)], 40), frame)


def two_tone(b, V, y_side=None):
	"""Everything above y_side in the accent colour, or the roof alone."""
	side, top = V["side"], V["top"]
	if y_side is None:
		line = lambda z: b.top(z) - 62
		side.color_with_accent(np.maximum(line(side.u) - side.v, np.maximum(b.fg[1] - 30 - side.u, side.u - b.rg[1] - 40)))
		edge = b.width(top.u) - b.s["inset"] - b.s["tumble"] * (b.top(top.u) - b.belt(top.u)) * 0.6
		top.color_with_accent(np.maximum(np.maximum(b.fg[1] - 30 - top.u, top.u - b.rg[1] - 40), top.v - edge))
		return
	side.color_with_accent(y_side - side.v)
	top.color_with_accent(np.maximum(b.fg[0] + 20 - top.u, top.u - b.rg[0]))
	V["rear"].color_with_accent(y_side - V["rear"].v)


def crx(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	# Greenhouse: one dark band, with a thin body-colour frame left between the panes
	window(side, poly(z, y, [(668, 902), (1105, 1158), (1462, 1186), (1478, 912)], 26), 11)
	window(side, poly(z, y, [(1552, 914), (1540, 1186), (1840, 1152), (2310, 1005), (2235, 928)], 30), 11)
	side.fill(poly(z, y, [(1486, 905), (1472, 1190), (1532, 1190), (1545, 905)], 6), TRIM, 0.35)
	door = bend([(640, 905), (585, 800), (575, 560), (590, 330), (640, 292)]) + bend([(640, 292), (1450, 292), (1505, 330)], 4) + bend([(1505, 330), (1518, 600), (1500, 905)])
	side.groove(path(z, y, door))
	side.fill(box(z, y, 1410, 800, 62, 20, 10), BLACK, 0.5, lift=-7, edge=8)
	side.fill(box(z, y, 1405, 806, 50, 7, 6), TRIM, 0.6, lift=5, edge=6)
	side.groove(circle(z, y, 2350, 790, 62), 4)
	# Bumpers, side rubbing strip, lamps running round the corners
	side.groove(path(z, y, bend([(-420, 700), (-400, 610), (-345, 520), (-330, 400)])))
	side.groove(path(z, y, bend([(2945, 575), (2720, 575), (2690, 540), (2650, 400)])))
	side.fill(box(z, y, 1150, 452, 2400, 15, 6), TRIM, 0.35, lift=6, edge=8)
	side.fill(poly(z, y, [(-760, 572), (-760, 655), (-560, 672), (-585, 590)], 12), AMBER, 0.85, lift=4, edge=14)
	tail_lamp(side, poly(z, y, [(2790, 655), (2800, 800), (2980, 800), (2980, 655)], 14))
	# Hood, sunroof, hatch
	x = top.v; tz = top.u
	screens(b, V, 58)
	top.groove(path(tz, x, bend([(-690, 0), (-685, 400), (-650, 640), (-600, 690)]) + bend([(-600, 690), (0, 730), (415, 715)]) + [(415, 715)]))
	top.groove(path(tz, x, [(432, 720), (432, -720)]), 9, 5)
	top.groove(box(tz, x, 1330, 0, 150, 330, 45), 6)
	top.groove(path(tz, x, [(1830, -700), (1830, 640)]), 5)
	for side_x in (-1, 1): # Raised hood edges
		top.h += 5 * np.exp(-((x - 0.62 * 832) / 70) ** 2) * step(-700, -500, tz) * (1 - step(250, 430, tz)) * (side_x > 0)
	# Nose
	fx, fy = front.u, front.v
	front.fill(poly(fx, fy, [(-900, 560), (-900, 678), (690, 676), (790, 662), (790, 560)], 10), BLACK, 0.4, lift=-6, edge=8)
	lamp(front, poly(fx, fy, [(318, 572), (330, 664), (640, 664), (730, 650), (720, 575)], 14), [(430, 618, 42), (560, 617, 42)], rim=4)
	front.fill(poly(fx, fy, [(670, 576), (676, 655), (790, 648), (790, 578)], 10), AMBER, 0.85, lift=5, edge=16)
	front.fill(box(fx, fy, 0, 640, 300, 9, 6), TRIM, 0.6, lift=6, edge=8)
	front.groove(path(fx, fy, [(-900, 548), (900, 548)]), 6)
	front.fill(box(fx, fy, 0, 452, 900, 15, 6), TRIM, 0.35, lift=6, edge=8)
	grille(front, poly(fx, fy, [(-470, 330), (470, 330), (430, 232), (-430, 232)], 24), 26)
	for sx in (1,):
		tail_lamp(front, poly(fx, fy, [(520, 345), (690, 345), (680, 292), (530, 292)], 14), AMBER, ribs=14)
	plate(front, 0, 398, 180, 40)
	# Tail: glass panel over a full-width band
	rx, ry = rear.u, rear.v
	window(rear, poly(rx, ry, [(-590, 832), (-590, 925), (590, 925), (640, 832)], 22), 12)
	rear.fill(box(rx, ry, 0, 728, 745, 84, 18), BLACK, 0.55, lift=-4, edge=8)
	tail_lamp(rear, box(rx, ry, 560, 735, 165, 62, 12), ribs=24)
	tail_lamp(rear, box(rx, ry, 640, 698, 84, 24, 8), AMBER, ribs=14)
	rear.fill(box(rx, ry, 352, 728, 36, 66, 8), (0.62, 0.62, 0.62), 0.85, lift=4, edge=12)
	plate(rear, 0, 722)
	rear.groove(path(rx, ry, [(-900, 588), (900, 588)]), 6)
	rear.groove(path(rx, ry, [(-900, 622), (900, 622)]), 5)
	rear.fill(box(rx, ry, 0, 452, 900, 15, 6), TRIM, 0.35, lift=6, edge=8)
	rear.fill(box(rx, ry, 0, 230, 330, 34, 20), BLACK, 0.4, lift=-6, edge=10)
	# Livery: a white lower half that climbs to the tail, and a pinstripe over it
	climb = 372 + 235 * step(1300, 2900, z) ** 1.2
	side.color_with_accent(y - climb)
	side.color_with_accent(np.abs(y - climb - 52) - 9)
	front.color_with_accent(fy - 372); front.color_with_accent(np.abs(fy - 424) - 9)
	rear.color_with_accent(ry - 607)
	number(side, "45", 1050, 660, 290)


def wrx(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	window(side, poly(z, y, [(735, 1040), (1130, 1338), (1540, 1388), (1556, 1066)], 24), 12)
	window(side, poly(z, y, [(1640, 1068), (1624, 1390), (2030, 1378), (2255, 1330), (2330, 1112), (2318, 1086)], 26), 12)
	window(side, poly(z, y, [(2385, 1100), (2350, 1270), (2520, 1160), (2560, 1122)], 14), 9)
	side.fill(poly(z, y, [(1566, 1060), (1552, 1392), (1614, 1392), (1630, 1060)], 5), TRIM, 0.35)
	a = bend([(735, 1035), (650, 900), (632, 620), (650, 330)]) + [(1560, 322)]
	side.groove(path(z, y, a))
	side.groove(path(z, y, [(1566, 1058), (1600, 700), (1600, 330)]))
	side.groove(path(z, y, [(1560, 322), (2060, 330)] + bend([(2060, 330), (2160, 560), (2330, 800), (2372, 1088)])))
	for hz in (1480, 2235):
		side.fill(box(z, y, hz, 950, 68, 22, 12), BLACK, 0.4, lift=-7, edge=10)
		side.fill(box(z, y, hz, 955, 78, 13, 10), (0, 0, 0), 0.86, lift=10, edge=9)
		m = side.cover(box(z, y, hz, 955, 78, 13, 10)); side.paint += (1 - side.paint) * m
	side.groove(path(z, y, bend([(-520, 880), (-470, 760), (-420, 640), (-400, 420)])))
	side.groove(path(z, y, bend([(3520, 700), (3240, 690), (3040, 640), (2960, 420)])))
	side.groove(box(z, y, 2760, 940, 66, 60, 16), 4)
	side.fill(box(z, y, 480, 740, 42, 16, 8), AMBER, 0.85, lift=5, edge=10)
	side.fill(poly(z, y, [(330, 205), (330, 285), (2170, 285), (2170, 205)], 20), (0, 0, 0), 0.86, lift=12, edge=26)
	m = side.cover(poly(z, y, [(330, 205), (330, 285), (2170, 285), (2170, 205)], 20)); side.paint += (1 - side.paint) * m
	tail_lamp(side, poly(z, y, [(3330, 800), (3345, 975), (3560, 985), (3560, 800)], 24))
	# The lamps run a little way round onto the fender
	lamp(side, poly(z, y, [(-900, 600), (-900, 822), (-770, 822), (-690, 740), (-730, 610)], 50), [], rim=7)
	x, tz = top.v, top.u
	screens(b, V, 62)
	top.groove(path(tz, x, bend([(-770, 0), (-765, 330), (-735, 470), (-640, 560)]) + bend([(-640, 560), (-200, 690), (480, 752)])))
	top.groove(path(tz, x, [(505, -740), (505, 740)]), 10, 5)
	top.groove(path(tz, x, bend([(2960, 690), (3200, 700), (3440, 680)]) + [(3440, -680)]))
	top.groove(path(tz, x, [(2955, -690), (2955, 690)]), 7)
	for sx in (430,): # Vents either side of the scoop
		grille(top, poly(tz, x, [(-60, 370), (-40, 500), (120, 520), (130, 380)], 16), 30, frame=False)
	for sx in (90, 270): # Roof ribs
		top.h += 6 * np.exp(-((x - sx) / 22) ** 2) * step(1120, 1300, tz) * (1 - step(2250, 2420, tz))
	top.groove(path(tz, x, [(1060, 640), (2480, 620)]), 9, 5)
	fx, fy = front.u, front.v
	# Bug eyes
	d = np.minimum(circle(fx, fy, 610, 712, 134), poly(fx, fy, [(610, 600), (610, 838), (800, 800), (830, 640)], 60))
	lamp(front, d, [(612, 716, 92), (742, 700, 40)], rim=12)
	front.fill(np.maximum(d, circle(fx, fy, 742, 700, 38)), AMBER, 0.85)
	grille(front, poly(fx, fy, [(-405, 712), (-395, 800), (395, 800), (405, 712), (360, 672), (-360, 672)], 22), 34, "mesh")
	front.fill(box(fx, fy, 0, 742, 390, 11, 8), (0, 0, 0), 0.86, lift=8, edge=10)
	front.paint += (1 - front.paint) * front.cover(box(fx, fy, 0, 742, 390, 11, 8))
	grille(front, box(fx, fy, 0, 1052, 222, 36, 16), 30, "mesh") # Hood scoop
	front.groove(path(fx, fy, [(-470, 618), (470, 618)] + bend([(470, 618), (520, 580), (900, 570)])), 6)
	grille(front, poly(fx, fy, [(-420, 515), (420, 515), (380, 300), (-380, 300)], 30), 34, "mesh")
	front.fill(box(fx, fy, 0, 425, 420, 16, 8), (0, 0, 0), 0.86, lift=8, edge=10)
	front.paint += (1 - front.paint) * front.cover(box(fx, fy, 0, 425, 420, 16, 8))
	front.fill(poly(fx, fy, [(500, 520), (770, 530), (800, 330), (520, 300)], 50), BLACK, 0.4, lift=-14, edge=22)
	lamp(front, circle(fx, fy, 640, 418, 88), [(640, 418, 74)], rim=9)
	plate(front, 0, 565, 200, 44)
	rx, ry = rear.u, rear.v
	tail_lamp(rear, poly(rx, ry, [(455, 800), (470, 985), (760, 985), (840, 940), (840, 800)], 26))
	rear.fill(circle(rx, ry, 560, 860, 42), (0.62, 0.62, 0.62), 0.9, lift=3, edge=16)
	tail_lamp(rear, circle(rx, ry, 560, 940, 36), AMBER)
	rear.groove(path(rx, ry, bend([(700, 1060), (450, 1040), (430, 900), (415, 740)]) + [(415, 700), (-400, 700)]))
	rear.fill(box(rx, ry, 0, 830, 235, 76, 16), (0, 0, 0), 0.86, lift=-9, edge=14)
	rear.paint += (1 - rear.paint) * rear.cover(box(rx, ry, 0, 830, 235, 76, 16))
	plate(rear, 0, 822)
	rear.groove(path(rx, ry, [(-900, 672), (900, 672)]), 7)
	rear.fill(poly(rx, ry, [(-560, 205), (-520, 330), (520, 330), (560, 205)], 26), BLACK, 0.4, lift=-10, edge=16)
	for px in (430,):
		rear.fill(circle(rx, ry, px, 262, 62), CHROME, 1.0, lift=8, edge=12)
		rear.fill(circle(rx, ry, px, 262, 46), BLACK, 0.2, lift=-10, edge=10)
	# Livery: a sweeping wave behind the front wheel and over the rear haunch
	low = 400 + 400 * step(900, 2900, z)
	wide = 24 + 215 * step(900, 3300, z) ** 1.3
	side.color_with_accent(np.maximum(np.abs(y - low - wide * 0.6) - wide, 330 - z))
	side.color_with_accent(np.maximum(np.abs(y - low + 40 + wide * 0.55) - 12, 330 - z))
	top.color_with_accent(np.maximum(np.abs(x - 560 - 0.06 * (tz + 700)) - 34, tz - 470))
	number(side, "97", 1090, 700, 320)


def tc_sedan(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	window(side, poly(z, y, [(560, 862), (1140, 1128), (1650, 1160), (1690, 938)], 26), 10)
	window(side, poly(z, y, [(1752, 942), (1716, 1160), (2050, 1140), (2440, 1000), (2400, 962)], 26), 10)
	side.groove(path(z, y, bend([(560, 850), (500, 700), (500, 480), (540, 300)]) + [(1680, 270)] + bend([(1680, 270), (1740, 560), (1722, 940)])))
	side.groove(path(z, y, bend([(1740, 560), (2060, 330)]) + [(2060, 270), (1680, 270)]), 5)
	side.groove(path(z, y, bend([(2060, 330), (2180, 560), (2390, 760), (2420, 960)])), 5)
	for hz in (1600, 2290):
		side.fill(box(z, y, hz, 845 if hz < 2000 else 880, 60, 14, 10), BLACK, 0.5, lift=-6, edge=8)
	# Vent behind the front wheel, splitter and side skirt
	grille(side, poly(z, y, [(400, 380), (385, 560), (455, 610), (480, 420)], 16), 44, frame=False)
	side.fill(np.maximum(y - 172, np.abs(z - 1270) - 5000), BLACK, 0.45, lift=9, edge=14)
	side.groove(path(z, y, bend([(-420, 760), (-400, 560), (-400, 300)])), 5)
	side.groove(path(z, y, bend([(3400, 620), (3130, 620), (3060, 420)])), 5)
	# Swept lamps run from the nose far up the fender
	lamp(side, poly(z, y, [(-900, 500), (-900, 580), (-420, 690), (-470, 610), (-700, 505)], 14), [], rim=5)
	tail_lamp(side, poly(z, y, [(3240, 712), (3270, 790), (3420, 790), (3420, 700)], 10))
	x, tz = top.v, top.u
	screens(b, V, 66)
	lamp(top, poly(tz, x, [(-800, 560), (-790, 690), (-420, 850), (-400, 800), (-560, 640)], 18), [(-690, 650, 44)], rim=6)
	top.groove(path(tz, x, bend([(-690, 0), (-680, 380), (-560, 560), (-300, 690)]) + bend([(-300, 690), (0, 720), (270, 690)])))
	top.groove(path(tz, x, [(262, -700), (262, 700)]), 8, 5)
	top.groove(path(tz, x, [(2830, -700), (2830, 700)]), 6)
	grille(top, poly(tz, x, [(-330, 250), (-300, 470), (-60, 440), (-90, 270)], 24), 46, frame=False)
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(470, 505), (560, 575), (860, 640), (870, 560), (760, 500)], 14), [(610, 540, 34), (720, 556, 34)], rim=6)
	grille(front, poly(fx, fy, [(-430, 470), (430, 470), (360, 215), (-360, 215)], 40), 40, "mesh")
	front.fill(box(fx, fy, 0, 402, 440, 15, 8), (0, 0, 0), 0.86, lift=8, edge=10)
	front.paint += (1 - front.paint) * front.cover(box(fx, fy, 0, 402, 440, 15, 8))
	grille(front, poly(fx, fy, [(520, 420), (780, 440), (800, 250), (560, 215)], 34), 36)
	front.fill(fy - 172, BLACK, 0.45, lift=9, edge=14)
	rx, ry = rear.u, rear.v
	rear.fill(poly(rx, ry, [(-1000, 690), (-1000, 800), (1000, 800), (1000, 690)], 10), BLACK, 0.55, lift=-6, edge=10)
	lit = poly(rx, ry, [(420, 706), (445, 784), (1000, 784), (1000, 706)], 14)
	rear.fill(lit - 16, BLACK, 0.5)
	tail_lamp(rear, lit, (0.75, 0.02, 0.02), ribs=24)
	rear.fill(box(rx, ry, 0, 780, 420, 8, 6), RED, 0.8, lift=4, edge=8)
	plate(rear, 0, 735, 190, 42)
	rear.groove(path(rx, ry, [(-900, 560), (900, 560)]), 6)
	grille(rear, poly(rx, ry, [(-620, 120), (-560, 330), (560, 330), (620, 120)], 30), 300)
	for px in (0, 190, 380): # Diffuser fins
		rear.fill(box(rx, ry, px, 215, 7, 95, 4), TRIM, 0.4, lift=10, edge=8)
	rear.fill(poly(rx, ry, [(690, 470), (820, 480), (830, 330), (720, 320)], 24), BLACK, 0.4, lift=-9, edge=12)
	# Livery: a broad centre band with thin outriggers, and slashes over the rear wheel
	for v, across, ends in ((top, x, np.maximum(-5000 - tz, tz - 5000)), (front, fx, fy * 0 - 1e3), (rear, rx, fy[:rx.shape[0], :rx.shape[1]] * 0 - 1e3)):
		v.color_with_accent(np.maximum(across - 205, ends)); v.color_with_accent(np.maximum(np.abs(across - 262) - 16, ends))
	lean = z - 0.75 * (y - 300)
	for c, w in ((2230, 78), (2440, 48), (2590, 28), (2690, 14)):
		side.color_with_accent(np.maximum(np.abs(lean - c) - w, y - 860 + 0.0 * z))
	number(side, "63", 1120, 565, 310)


ALL = {
	"rally_stratos": ({
		"rg": [1900, 1480], "rear_glass": [1900, 1480], "top_soft": 20,
		"flank": [[205, 55], [260, 22], [400, 4], [560, 0], [700, 8], [860, 34]],
		"nose_face": [[205, 120], [262, 66], [350, 40], [378, 10], [405, 0], [440, 14]],
		"tail_face": [[205, 150], [350, 60], [520, 34], [640, 30], [820, 14], [905, 0]],
		"corners": [95, 60], "bow": [90, 40, 330], "round": [16, 22], "shoulder": 60, "roll": 5.5, "corner": 46, "inset": 14, "flare_shape": [30, 150], "cowl": 16,
		"solids": [(slab(2640, 2882, 945, 1070, 815, 28, -40), 60)], "extra_height": 60,
		"plate": [985, 260, 632, 150]}, stratos),
	"rally_rs200": ({
		"top": [[-790, 575], [-720, 628], [-560, 715], [-200, 808], [180, 890], [760, 1270], [1050, 1321], [1500, 1305], [1750, 1255], [2420, 1040], [2700, 1010], [3210, 985]], "top_soft": 18,
		"flank": [[200, 48], [250, 20], [400, 6], [560, 0], [596, 3], [700, 6], [850, 24], [940, 40]],
		"nose_face": [[200, 80], [260, 26], [340, 4], [430, 0], [505, 4], [530, 26], [560, 30], [600, 46], [660, 90]],
		"tail_face": [[200, 120], [280, 50], [400, 6], [520, 0], [590, 10], [660, 44], [850, 44], [985, 30]],
		"corners": [90, 50], "round": [30, 26], "shoulder": 60, "roll": 4.6, "corner": 58, "inset": 34, "tumble": 0.40, "crown": 28, "flare_shape": [28, 130], "cowl": 26,
		"front_reach": 2700, "rear_reach": 2000,
		"cuts": [(drum(560, 640, 108, -1000, -480), 14)],
		"solids": [(rounded(0, 1318, 1600, 330, 56, 250, 24), 40), (slab(2760, 3225, 1005, 1105, 790, 17, -30), 40), (rounded(765, 1030, 2990, 26, 62, 220, 16), 30), (rounded(0, 1000, 2960, 750, 78, 170, 14), 20), (drum(560, 640, 92, -625, -300), 4)], "hollow": [560, 640, 109.5, -800, -481],
		"extra_height": 80, "plate": [915, 260, 610, 150]}, rs200),
	"honda_crx": ({
		"top": [[-830, 655], [-800, 700], [-640, 742], [-200, 805], [430, 908], [560, 985], [1060, 1222], [1300, 1262], [1450, 1264], [1850, 1225], [2350, 1105], [2740, 1002], [2860, 992], [2945, 998]],
		"top_soft": 16, "belt": [[-830, 600], [-700, 668], [430, 840], [1500, 872], [2760, 912], [2945, 900]], "width": [[-830, 735], [-600, 806], [0, 832], [1100, 836], [2300, 834], [2700, 812], [2945, 770]],
		"flank": [[165, 62], [220, 34], [330, 14], [520, 3], [640, 0], [668, 5], [780, 10], [870, 26], [920, 34]],
		"nose_face": [[165, 85], [230, 30], [330, 6], [440, 0], [520, 6], [552, 26], [620, 36], [700, 62]],
		"tail_face": [[165, 95], [230, 30], [330, 6], [440, 0], [560, 8], [600, 34], [720, 34], [880, 40], [960, 22], [1000, 14]],
		"bow": [120, 60, 95], "corners": [95, 60], "round": [26, 24], "shoulder": 48, "roll": 5.5, "corner": 40, "tumble": 0.40, "inset": 12, "crown": 24, "flare_shape": [22, 85], "cowl": 14,
		"plate": [1050, 270, 660, 160]}, crx),
	"rally_wrx": ({
		"flank": [[215, 60], [270, 26], [400, 12], [560, 4], [700, 0], [800, 4], [860, 0], [900, 14], [1010, 32], [1110, 48]], "flank_soft": 7,
		"nose_face": [[215, 80], [270, 26], [330, 6], [480, 0], [590, 8], [625, 34], [760, 60], [860, 102], [930, 152]],
		"tail_face": [[215, 95], [270, 40], [400, 8], [560, 0], [660, 6], [690, 34], [820, 40], [1000, 46], [1080, 66]],
		"front_reach": 1000, "corners": [105, 40], "round": [44, 28], "shoulder": 62, "roll": 5.0, "corner": 46, "inset": 14, "flare_shape": [34, 150], "cowl": 18, "top_soft": 20,
		"swells": [[16, 150, 470, -640, 380, 60]],
		"solids": [(rounded(0, 1050, 250, 262, 62, 215, 40), 50)],
		"plate": [1090, 290, 700, 175]}, wrx),
	"tc_sedan": ({
		"top": [[-880, 470], [-850, 520], [-700, 590], [-300, 700], [250, 838], [420, 920], [1080, 1190], [1400, 1238], [1650, 1238], [2100, 1185], [2500, 1080], [2850, 990], [3200, 975], [3400, 985]],
		"top_soft": 24, "belt": [[-880, 430], [-700, 560], [-350, 705], [0, 770], [280, 800], [1500, 890], [2500, 960], [2900, 940], [3270, 915], [3400, 905]],
		"width": [[-880, 830], [-640, 905], [0, 940], [900, 905], [1700, 905], [2650, 940], [3140, 920], [3400, 870]],
		"flank": [[110, 30], [170, 8], [200, 34], [330, 46], [520, 26], [650, 6], [720, 0], [800, 16], [960, 40]],
		"nose_face": [[110, 0], [165, 4], [200, 46], [330, 30], [480, 34], [560, 90], [640, 150]],
		"tail_face": [[110, 120], [240, 70], [340, 20], [480, 0], [640, 14], [760, 22], [880, 14], [985, 6]],
		"bow": [240, 110, 190], "corners": [60, 80], "round": [30, 14], "shoulder": 90, "roll": 3.2, "corner": 70, "tumble": 0.50, "inset": 26, "crown": 30, "flare_shape": [26, 210], "cowl": 60,
		"swells": [[26, 0, 210, -640, 180, 90]],
		"plate": [1120, 290, 565, 170]}, tc_sedan),
}

import minis, race, formula  # They use the tools above
ALL.update(minis.ALL)
ALL.update(race.ALL)
ALL.update(formula.ALL)
