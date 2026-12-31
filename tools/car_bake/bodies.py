"""What makes each body itself: finer curves than src/car/body_specs.gd has, and its lamps, grilles, gaps and livery.
All stripes and numbers are made up. No makers' badges, teams or sponsors.

An entry is (shape, details). Shape keys on top of the ones in body_specs.gd:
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
