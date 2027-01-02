"""Mini class bodies. See bodies.py."""
import numpy as np
from bake import *
from bodies import *
from bodies import ALL as DONE

RS200 = DONE["rally_rs200"][0]


def miata(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [640, 690, 1530, 1500], [-560, 590, 560], [2330, 3000, 520], (0, 0), 0, None)
	side.fill(box(z, y, 1440, 735, 44, 17, 14), BLACK, 0.5, lift=-6, edge=8)
	side.fill(box(z, y, 1440, 735, 30, 6, 5), CHROME, 0.9, lift=4, edge=5)
	side.groove(path(z, y, bend([(-800, 520), (-560, 505), (-335, 430)])))
	side.groove(path(z, y, bend([(3100, 505), (2850, 500), (2600, 430)])))
	side.fill(box(z, y, -545, 440, 62, 22, 10), AMBER, 0.85, lift=4, edge=10)
	side.fill(box(z, y, 2840, 440, 62, 22, 10), RED, 0.85, lift=4, edge=10)
	side.groove(path(z, y, [(350, 262), (1920, 262)]), 6)
	x, tz = top.v, top.u
	# Lids of the pop-up lamps
	top.groove(poly(tz, x, [(-560, 395), (-545, 660), (-300, 690), (-270, 420)], 40), 6)
	fx, fy = front.u, front.v
	front.fill(poly(fx, fy, [(-330, 395), (330, 395), (290, 305), (-290, 305)], 44), BLACK, 0.2, lift=-16, edge=26)
	lamp(front, poly(fx, fy, [(400, 520), (610, 520), (620, 468), (415, 458)], 20), [(560, 493, 24)], rim=6)
	front.fill(poly(fx, fy, [(405, 516), (490, 516), (490, 464), (418, 460)], 14), AMBER, 0.85, lift=3, edge=12)
	plate(front, 0, 455, 150, 40)
	rx, ry = rear.u, rear.v
	# Oval lamps: red, with an amber and a clear eye
	d = poly(rx, ry, [(345, 560), (345, 665), (640, 685), (760, 650), (760, 585), (640, 545)], 52)
	tail_lamp(rear, d)
	tail_lamp(rear, np.maximum(d + 8, rx - 470), AMBER)
	rear.fill(circle(rx, ry, 430, 612, 36), (0.68, 0.68, 0.68), 0.92, lift=3, edge=14)
	tail_lamp(side, poly(z, y, [(2955, 585), (2965, 655), (3200, 650), (3200, 585)], 24))
	rear.fill(box(rx, ry, 0, 610, 290, 74, 20), (0, 0, 0), 0.86, lift=-8, edge=14); rear.paint += (1 - rear.paint) * rear.cover(box(rx, ry, 0, 610, 290, 74, 20))
	plate(rear, 0, 610, 190, 46)
	tail_lamp(rear, box(rx, ry, 0, 735, 120, 14, 8))
	rear.groove(path(rx, ry, [(-900, 510), (900, 510)]), 6)
	rear.fill(circle(rx, ry, 430, 262, 38), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 430, 262, 26), BLACK, 0.2)
	# Livery: a stick stripe that kicks up behind the door, and two bands across the hood on the slant
	kick = 380 + 330 * step(1500, 2000, z)
	side.color_with_accent(np.maximum(np.abs(y - kick) - 44 - 14 * step(1500, 1900, z), 370 - z))
	side.color_with_accent(np.maximum(np.abs(y - kick - 78 - 14 * step(1500, 1900, z)) - 10, 370 - z))
	slant = tz - 0.55 * np.abs(x)
	top.color_with_accent(np.maximum(np.abs(slant + 330) - 70, tz - 560)); top.color_with_accent(np.maximum(np.abs(slant + 205) - 22, tz - 560))
	number(side, "7", 960, 610, 230)
	# The soft top, up
	canvas = (0.018, 0.018, 0.020)
	roof = np.maximum(np.maximum(b.fg[1] - 30 - z, z - b.rg[0]), b.belt(z) + 22 - y)
	side.fill(roof, canvas, 0.25)
	window(side, poly(z, y, [(790, 930), (1090, 1155), (1560, 1165), (1640, 935)], 30), 12)
	edge = b.width(tz) - b.s["inset"] - b.s["tumble"] * np.maximum(b.top(tz) - b.belt(tz), 0) * 0.5
	top.fill(np.maximum(np.maximum(b.fg[1] - 10 - tz, tz - b.rg[0] - 60), x - edge), canvas, 0.25)
	window(top, box(tz, x, 0.5 * (b.rg[0] + b.rg[1]) + 10, 0, 130, 400, 60), 10)


def swift(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [510, 520, 1580, 1540], [-640, 320, 600], None, (0, 640), 945, [2320, 880, 60], margin=62)
	# Blacked-out pillars make one band of glass that wraps to the hatch
	window(side, poly(z, y, [(560, 1022), (1010, 1355), (1560, 1412), (1575, 1040)], 30), 13)
	window(side, poly(z, y, [(1650, 1042), (1636, 1412), (2300, 1392), (2470, 1330), (2440, 1090), (2330, 1056)], 34), 13)
	side.fill(poly(z, y, [(1588, 1036), (1573, 1418), (1626, 1418), (1640, 1038)], 6), TRIM, 0.4)
	side.groove(path(z, y, bend([(-560, 860), (-520, 700), (-400, 560)])))
	x, tz = top.v, top.u
	lamp(side, poly(z, y, [(-860, 670), (-640, 690), (-370, 860), (-430, 900), (-640, 850), (-860, 800)], 26), [], rim=6)
	tail_lamp(side, poly(z, y, [(2850, 760), (2790, 940), (2830, 1010), (3100, 990), (3100, 750)], 24))
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(480, 700), (500, 790), (640, 860), (860, 880), (860, 690), (640, 660)], 26), [(640, 755, 58), (760, 775, 40)], rim=7)
	grille(front, poly(fx, fy, [(-430, 770), (430, 770), (400, 715), (-400, 715)], 20), 24)
	front.fill(box(fx, fy, 0, 745, 90, 40, 20), (0.5, 0.5, 0.5), 0.9, lift=4, edge=10)
	grille(front, poly(fx, fy, [(-460, 560), (460, 560), (400, 330), (-400, 330)], 50), 36, "mesh")
	front.fill(poly(fx, fy, [(510, 520), (690, 555), (710, 380), (540, 360)], 40), BLACK, 0.35, lift=-14, edge=20)
	lamp(front, circle(fx, fy, 612, 455, 56), [(612, 455, 44)], rim=6)
	plate(front, 0, 610, 200, 44)
	rx, ry = rear.u, rear.v
	hatch(b, V, 1050, 1340, 610, 540)
	tail_lamp(rear, poly(rx, ry, [(590, 740), (575, 850), (610, 1000), (850, 1010), (870, 740)], 28))
	rear.fill(poly(rx, ry, [(640, 800), (640, 850), (800, 860), (800, 800)], 14), (0.66, 0.66, 0.66), 0.9, lift=3, edge=12)
	plate(rear, 0, 800)
	rear.groove(path(rx, ry, bend([(560, 1340), (610, 1050), (575, 850), (560, 690)]) + [(-560, 690)]), 6)
	rear.fill(poly(rx, ry, [(-560, 210), (-520, 400), (520, 400), (560, 210)], 30), BLACK, 0.4, lift=-10, edge=16)
	rear.fill(circle(rx, ry, 430, 290, 58), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 430, 290, 44), BLACK, 0.2)
	# Livery: roof in the second colour, and blocks that break up towards the tail
	two_tone(b, V, 1005)
	lean = z - 0.5 * (y - 300)
	for c, w in ((1980, 210), (2280, 60), (2400, 30), (2480, 14)):
		side.color_with_accent(np.maximum(np.maximum(np.abs(lean - c) - w, y - 980), 0 * z - 1e3))
	number(side, "81", 1040, 640, 290)


def golf(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [560, 575, 1548, 1540], [-740, 330, 700], None, (0, 0), 860, None, margin=52)
	window(side, poly(z, y, [(660, 942), (965, 1262), (1500, 1318), (1500, 950)], 20), 12)
	window(side, poly(z, y, [(1590, 952), (1590, 1322), (2270, 1306), (2480, 985), (2460, 962)], 22), 12)
	side.groove(path(z, y, [(-740, 800), (3000, 838)]), 5, 3) # Crease along the shoulder
	side.groove(box(z, y, 2560, 720, 70, 70, 16), 4)
	for d in (np.maximum(np.abs(y - 455) - 86, np.where(z < 1200, z + 352, 2827 - z)), np.maximum(np.abs(y - 452) - 40, np.abs(z - 1237) - 900)): # Bumpers and side strips
		side.fill(d, TRIM, 0.4, lift=9, edge=16)
	side.color_with_accent(np.abs(y - 505) - 7); side.paint += (1 - side.paint) * side.cover(np.abs(y - 505) - 7) # Thin line all round
	side.fill(np.maximum(circle(z, y, 0, 315, 386), -circle(z, y, 0, 315, 340)) + np.where(y < 200, 99, 0), TRIM, 0.4, lift=6, edge=8)
	side.fill(np.maximum(circle(z, y, 2475, 315, 386), -circle(z, y, 2475, 315, 340)) + np.where(y < 200, 99, 0), TRIM, 0.4, lift=6, edge=8)
	side.fill(box(z, y, -600, 640, 60, 18, 6), AMBER, 0.85, lift=4, edge=8)
	x, tz = top.v, top.u
	louvres(top, 268, 330, -330, 330, 2)
	fx, fy = front.u, front.v
	grille(front, box(fx, fy, 0, 690, 700, 92, 12), 30)
	for cx, r in ((595, 84), (400, 64)):
		lamp(front, circle(fx, fy, cx, 690, r), [(cx, 690, r * 0.9)], rim=9)
	d = np.abs(box(fx, fy, 0, 690, 706, 98, 14)) - 5
	front.color_with_accent(d); front.paint += (1 - front.paint) * front.cover(d)
	for v in (front, rear):
		v.fill(np.abs(v.v - 455) - 86, TRIM, 0.4, lift=10, edge=16)
		d = np.abs(v.v - 505) - 7
		v.color_with_accent(d); v.paint += (1 - v.paint) * v.cover(d)
	front.fill(box(fx, fy, 575, 452, 100, 24, 6), AMBER, 0.85, lift=4, edge=8)
	plate(front, 0, 452, 210, 46)
	grille(front, box(fx, fy, 0, 285, 480, 34, 12), 26)
	rx, ry = rear.u, rear.v
	hatch(b, V, 985, 1300, 600, 530)
	tail_lamp(rear, poly(rx, ry, [(470, 650), (470, 825), (740, 825), (740, 650)], 14), ribs=26)
	tail_lamp(rear, box(rx, ry, 655, 790, 80, 30, 6), AMBER, ribs=26)
	rear.fill(box(rx, ry, 530, 690, 52, 34, 6), (0.62, 0.62, 0.62), 0.85, lift=3, edge=8)
	plate(rear, 0, 720, 215, 52)
	rear.groove(path(rx, ry, bend([(545, 1310), (640, 985), (640, 860)]) + [(445, 850), (445, 580), (-445, 580)]), 6)
	tail_lamp(side, poly(z, y, [(3030, 655), (3030, 825), (3200, 825), (3200, 655)], 10), AMBER, ribs=26)
	# Livery: a run of checks along the doors
	size = 66
	cells = ((np.floor(z / size) + np.floor((y - 552) / size)) % 2 == 0)
	k = np.minimum(np.abs((z / size) % 1 - 0.5), np.abs(((y - 552) / size) % 1 - 0.5))
	edge = (0.5 - np.maximum(np.abs((z / size) % 1 - 0.5), np.abs(((y - 552) / size) % 1 - 0.5))) * size
	run = np.maximum(np.abs(y - 552 - size) - size, np.abs(z - 2010) - 330 - 1.0 * (y - 552))
	side.color_with_accent(np.maximum(np.where(cells, -edge, edge), run))
	number(side, "18", 1040, 690, 260)


def ring(z, y, r, wide):
	"""Band round both wheel openings, for trims."""
	return lambda b: np.minimum(*(np.maximum(np.abs(np.hypot(z - c, np.maximum(y - b.arch_y, 0)) - r) - wide, b.sill - 20 - y) for c in (0, b.wb)))


def mini(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [455, 480, 1300, 1290], [-440, 300, 540], None, (0, 0), 0, [2130, 790, 50], margin=52, rear=False)
	window(side, poly(z, y, [(600, 915), (795, 1205), (1250, 1238), (1250, 915)], 30), 12, CHROME)
	window(side, poly(z, y, [(1335, 915), (1335, 1238), (1860, 1222), (2060, 930), (2040, 915)], 34), 12, CHROME)
	side.fill(box(z, y, 1190, 800, 50, 9, 8), CHROME, 1.0, lift=8, edge=6)
	for pts in ([(330, 835), (330, 600), (400, 420), (380, 190)], [(2130, 860), (2170, 560), (2260, 380)]): # Outside seams of the body
		side.raise_by(path(z, y, bend(pts)) - 7, 9, 8)
	x, tz = top.v, top.u
	fx, fy = front.u, front.v
	lamp(front, circle(fx, fy, 470, 640, 96), [(470, 640, 84)], rim=11)
	grille(front, poly(fx, fy, [(-345, 610), (-290, 710), (290, 710), (345, 610), (290, 480), (-290, 480)], 40), 32)
	d = np.abs(poly(fx, fy, [(-345, 610), (-290, 710), (290, 710), (345, 610), (290, 480), (-290, 480)], 40)) - 9
	front.fill(d, CHROME, 1.0, lift=8, edge=8)
	lamp(front, circle(fx, fy, 500, 490, 36), [], rim=5); front.fill(circle(fx, fy, 500, 490, 31), AMBER, 0.85)
	for v in (front, rear):
		v.fill(box(v.u, v.v, 0, 385, 590, 30, 26), CHROME, 1.0, lift=14, edge=20)
	plate(front, 0, 430, 200, 44)
	rx, ry = rear.u, rear.v
	hatch(b, V, 960, 1190, 480, 425)
	tail_lamp(rear, poly(rx, ry, [(470, 560), (455, 740), (545, 730), (565, 560)], 40))
	tail_lamp(rear, box(rx, ry, 505, 700, 40, 26, 12), AMBER)
	rear.groove(np.maximum(np.abs(box(rx, ry, 0, 650, 380, 190, 40)), 0) + 0.0)
	plate(rear, 0, 640, 215, 52)
	side.fill(box(z, y, -470, 385, 90, 30, 20), CHROME, 1.0, lift=12, edge=16); side.fill(box(z, y, 2460, 385, 90, 30, 20), CHROME, 1.0, lift=12, edge=16)
	# Livery: roof and two hood stripes
	two_tone(b, V, 893)
	top.color_with_accent(np.maximum(np.abs(np.abs(x) - 235) - 62, tz - 330))
	roundel = circle(z, y, 860, 590, 178)
	side.color_with_accent(roundel)
	number(side, "34", 860, 590, 165, cut=True)


def alpine(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [470, 520, 1440, 1410], [-520, 330, 430], [2230, 2930, 470], (0, 0), 720, None, margin=48, frame=10)
	window(side, poly(z, y, [(590, 785), (950, 1008), (1330, 1035), (1340, 800)], 26), 9, CHROME)
	window(side, poly(z, y, [(1400, 802), (1392, 1034), (1510, 1020), (1810, 838), (1760, 815)], 28), 9, CHROME)
	side.fill(box(z, y, 1930, 690, 70, 40, 14), BLACK, 0.35, lift=-10, edge=14) # Intake behind the window
	x, tz = top.v, top.u
	louvres(top, 2330, 2760, -290, 290, 9)
	fx, fy = front.u, front.v
	lamp(front, circle(fx, fy, 520, 508, 88), [(520, 508, 78)], rim=9)
	lamp(front, circle(fx, fy, 300, 452, 72), [(300, 452, 63)], rim=9)
	top.fill(box(tz, x, -700, 520, 70, 100, 40), CHROME, 0.95)
	lamp(front, box(fx, fy, 520, 372, 58, 24, 16), [], rim=5); front.fill(box(fx, fy, 545, 372, 30, 22, 10), AMBER, 0.85)
	grille(front, poly(fx, fy, [(-330, 330), (330, 330), (300, 230), (-300, 230)], 30), 30, "mesh")
	plate(front, 0, 370, 170, 36)
	rx, ry = rear.u, rear.v
	for cx, c in ((520, AMBER), (430, RED), (340, (0.66, 0.66, 0.66))):
		tail_lamp(rear, box(rx, ry, cx, 520, 43, 36, 10), c)
	grille(rear, poly(rx, ry, [(-430, 440), (430, 440), (400, 290), (-400, 290)], 24), 28)
	plate(rear, 0, 520, 190, 42)
	for v in (rear,):
		v.fill(box(rx, ry, 480, 400, 100, 20, 16), CHROME, 1.0, lift=12, edge=16)
		v.fill(circle(rx, ry, 150, 245, 34), CHROME, 1.0, lift=8, edge=10); v.fill(circle(rx, ry, 150, 245, 24), BLACK, 0.2)
	lamp(side, box(z, y, -500, 430, 34, 14, 10), [], rim=4); side.fill(box(z, y, -500, 430, 30, 11, 8), AMBER, 0.85)
	# Livery: one broad band and a thin one off centre on top, a long wedge along the sill
	top.color_with_accent(np.abs(np.abs(x) - 0) - 70); top.color_with_accent(np.abs(np.abs(x) - 118) - 12)
	side.color_with_accent(np.maximum(y - 262 - 150 * step(300, 1700, z), np.abs(z - 1050) - 1000))
	number(side, "62", 960, 555, 240)


def renault(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [430, 470, 1420, 1410], [-560, 300, 590], None, (0, 0), 800, None, margin=54)
	window(side, poly(z, y, [(560, 902), (940, 1200), (1375, 1240), (1375, 905)], 28), 12)
	window(side, poly(z, y, [(1462, 906), (1462, 1240), (2020, 1226), (2300, 930), (2280, 910)], 40), 12)
	grille(side, poly(z, y, [(1835, 470), (1835, 800), (1985, 830), (1985, 470)], 16), 34) # Intakes ahead of the wide rear arches
	side.fill(box(z, y, 1360, 760, 34, 44, 10), BLACK, 0.4, lift=-6, edge=8)
	x, tz = top.v, top.u
	grille(top, box(tz, x, -60, 0, 62, 170, 12), 30)
	fx, fy = front.u, front.v
	lamp(front, box(fx, fy, 520, 655, 122, 86, 16), [(520, 655, 70)], rim=9)
	grille(front, box(fx, fy, 0, 650, 390, 62, 10), 27)
	for v in (front, rear, side): # Deep plastic bumpers in the second colour
		d = v.v - 470 if v is not side else np.maximum(y - 470, np.minimum(np.abs(z + 650) - 230, np.abs(z - 3010) - 300))
		v.color_with_accent(d); v.groove(np.abs(v.v - 474) if v is not side else np.maximum(np.abs(y - 474), np.minimum(np.abs(z + 650) - 230, np.abs(z - 3010) - 190)), 6, 8)
	side.color_with_accent(y - 262)
	lamp(front, box(fx, fy, 440, 415, 130, 27, 8), [], rim=5); front.fill(box(fx, fy, 510, 415, 60, 25, 6), AMBER, 0.85, lift=2, edge=6)
	for cx in (0, 175): # Slots
		front.fill(box(fx, fy, cx, 415, 66, 25, 8), BLACK, 0.3, lift=-12, edge=16)
	front.fill(box(fx, fy, 0, 268, 520, 58, 16), BLACK, 0.3, lift=-12, edge=16)
	lamp(front, box(fx, fy, 420, 275, 82, 44, 16), [(420, 275, 38)], rim=6)
	plate(front, 0, 285, 200, 44)
	rx, ry = rear.u, rear.v
	hatch(b, V, 915, 1200, 500, 440)
	tail_lamp(rear, poly(rx, ry, [(560, 590), (545, 850), (625, 850), (655, 590)], 8))
	tail_lamp(rear, poly(rx, ry, [(550, 750), (545, 850), (625, 850), (636, 750)], 8), AMBER)
	grille(rear, poly(rx, ry, [(675, 610), (650, 820), (740, 800), (800, 700), (800, 610)], 16), 30)
	rear.fill(box(rx, ry, 330, 700, 60, 50, 10), (0.7, 0.7, 0.7), 0.85, lift=6, edge=8)
	plate(rear, 0, 700, 215, 50)
	grille(rear, box(rx, ry, 0, 255, 560, 45, 14), 32)
	number(side, "15", 960, 610, 270)
	two_tone(b, V)


def silvia(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [560, 600, 1770, 1745], [-720, 400, 640], [2700, 3400, 600], (0, 0), 800, [2330, 790, 62], margin=60)
	window(side, poly(z, y, [(640, 886), (1140, 1160), (1650, 1190), (1690, 922)], 30), 10)
	window(side, poly(z, y, [(1760, 926), (1722, 1188), (1950, 1172), (2370, 985), (2330, 950)], 34), 10)
	side.groove(path(z, y, bend([(-420, 640), (900, 660), (2300, 760), (3400, 800)])), 7, 3)
	side.fill(box(z, y, 480, 590, 34, 15, 12), AMBER, 0.85, lift=4, edge=8)
	side.groove(path(z, y, bend([(-900, 480), (-640, 470), (-400, 420)])))
	side.groove(path(z, y, bend([(3540, 540), (3200, 540), (2900, 440)])))
	lamp(side, poly(z, y, [(-900, 560), (-900, 630), (-520, 705), (-440, 700), (-560, 620)], 20), [], rim=6)
	tail_lamp(side, poly(z, y, [(3150, 760), (3180, 845), (3500, 840), (3500, 700), (3330, 690)], 20))
	x, tz = top.v, top.u
	lamp(top, poly(tz, x, [(-850, 400), (-770, 470), (-420, 745), (-470, 800), (-900, 720)], 20), [(-690, 640, 48)], rim=6)
	grille(top, poly(tz, x, [(-250, 170), (-220, 420), (60, 380), (40, 210)], 20), 38) # Vents in the hood
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(310, 615), (330, 655), (520, 700), (900, 700), (900, 590), (640, 545), (420, 560)], 24), [(520, 612, 42), (650, 622, 42)], rim=7)
	front.fill(poly(fx, fy, [(-280, 650), (280, 650), (300, 608), (-300, 608)], 14), BLACK, 0.3, lift=-10, edge=14)
	grille(front, poly(fx, fy, [(-380, 470), (380, 470), (330, 280), (-330, 280)], 44), 34, "mesh")
	front.fill(poly(fx, fy, [(450, 450), (680, 440), (690, 340), (420, 300)], 36), BLACK, 0.3, lift=-14, edge=22)
	plate(front, 0, 540, 190, 42)
	rx, ry = rear.u, rear.v
	tail_lamp(rear, poly(rx, ry, [(385, 700), (430, 815), (760, 850), (800, 720), (740, 670), (450, 660)], 36), ribs=30)
	for cx in (540, 660):
		tail_lamp(rear, circle(rx, ry, cx, 745, 44))
	rear.fill(poly(rx, ry, [(400, 700), (470, 700), (460, 672), (430, 672)], 8), (0.7, 0.7, 0.7), 0.85)
	plate(rear, 0, 560, 200, 60)
	rear.fill(poly(rx, ry, [(-560, 210), (-520, 330), (520, 330), (560, 210)], 24), BLACK, 0.4, lift=-9, edge=16)
	rear.fill(circle(rx, ry, 440, 285, 66), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 440, 285, 52), BLACK, 0.2)
	# Livery: brush strokes that sweep back and up from the front wheel
	for a, c, w in ((0.30, 330, 58), (0.36, 455, 30), (0.24, 220, 26), (0.42, 540, 9)):
		side.color_with_accent(np.maximum(np.abs(y - c - a * (z - 1650) - 0.00005 * (z - 1650) ** 2) - w * step(450, 1900, z) - 3, 420 - z))
	top.color_with_accent(np.maximum(np.abs(tz + 0.9 * np.abs(x) + 60) - 45, tz - 380)); top.color_with_accent(np.maximum(np.abs(tz + 0.9 * np.abs(x) - 60) - 15, tz - 380))
	number(side, "96", 1010, 610, 250)


def gta(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [540, 580, 1600, 1580], [-660, 440, 610], [2560, 3270, 560], (0, 0), 0, [2470, 780, 48], margin=48, frame=11)
	window(side, poly(z, y, [(680, 890), (1070, 1184), (1515, 1226), (1515, 905)], 26), 11, CHROME)
	window(side, poly(z, y, [(1600, 906), (1600, 1226), (1860, 1208), (2110, 960), (2080, 918)], 34), 11, CHROME)
	side.fill(box(z, y, 1490, 770, 56, 10, 8), CHROME, 1.0, lift=8, edge=7)
	side.groove(path(z, y, [(-600, 700), (3300, 735)]), 5, 3)
	side.fill(box(z, y, -430, 590, 40, 13, 10), AMBER, 0.85, lift=5, edge=8)
	x, tz = top.v, top.u
	fx, fy = front.u, front.v
	d = poly(fx, fy, [(-660, 700), (660, 700), (640, 560), (-640, 560)], 40)
	grille(front, d, 24, "mesh", frame=False); front.fill(np.abs(d) - 6, CHROME, 1.0, lift=6, edge=8)
	lamp(front, circle(fx, fy, 530, 632, 98), [(530, 632, 86)], rim=11)
	d = poly(fx, fy, [(-98, 712), (98, 712), (0, 500)], 24)
	grille(front, d, 26, frame=False); front.fill(np.abs(d) - 8, CHROME, 1.0, lift=10, edge=8)
	for cx in (260,):
		grille(front, box(fx, fy, cx, 470, 120, 28, 24), 24, "mesh")
	lamp(front, box(fx, fy, 640, 478, 40, 30, 10), [], rim=5); front.fill(box(fx, fy, 640, 478, 34, 25, 8), AMBER, 0.85)
	plate(front, 0, 385, 200, 42)
	rx, ry = rear.u, rear.v
	tail_lamp(rear, box(rx, ry, 545, 640, 92, 46, 12)); tail_lamp(rear, box(rx, ry, 600, 640, 36, 44, 10), AMBER)
	rear.fill(box(rx, ry, 415, 640, 30, 40, 8), (0.7, 0.7, 0.7), 0.88, lift=4, edge=8)
	plate(rear, 0, 610, 215, 50)
	rear.fill(box(rx, ry, 0, 440, 640, 34, 28), CHROME, 1.0, lift=14, edge=20)
	side.fill(box(z, y, 3260, 440, 130, 34, 24), CHROME, 1.0, lift=12, edge=18)
	rear.fill(circle(rx, ry, 420, 270, 34), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 420, 270, 25), BLACK, 0.2)
	# Livery: the nose in the second colour, a white-edged square for the number
	front.color_with_accent(0 * fy - 1e3); side.color_with_accent(z + 470 - 0.25 * (y - 400)); top.color_with_accent(tz + 560)
	side.color_with_accent(box(z, y, 1085, 560, 230, 190, 26))
	side.color_with_accent(np.maximum(np.abs(y - 262) - 22, 0 * z - 1e3))
	number(side, "57", 1085, 560, 250, cut=True)


def cooper_s(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [540, 550, 1520, 1500], [-560, 380, 640], None, (0, 0), 860, None, margin=56, rear=False)
	window(side, poly(z, y, [(640, 988), (930, 1276), (1500, 1326), (1500, 994)], 26), 11)
	window(side, poly(z, y, [(1555, 995), (1555, 1326), (2470, 1290), (2650, 1040), (2620, 1008)], 32), 11)
	side.fill(np.maximum(np.abs(y - 962 - 0.012 * (z - 600)) - 9, np.abs(z - 1660) - 1080), CHROME, 1.0, lift=7, edge=7)
	side.fill(circle(z, y, 2330, 830, 62), CHROME, 0.95, lift=6, edge=8)
	side.fill(poly(z, y, [(330, 790), (330, 840), (480, 850), (460, 800)], 10), BLACK, 0.35, lift=-8, edge=10)
	arches = ring(z, y, b.arch_r + 30, 50)(b)
	side.fill(np.minimum(arches, y - 262), TRIM, 0.4, lift=9, edge=16) # Black arches and sills
	x, tz = top.v, top.u
	fx, fy = front.u, front.v
	lamp(front, np.hypot((fx - 560) / 0.84, (fy - 705)) - 118, [(550, 722, 58), (575, 650, 28)], rim=11)
	d = poly(fx, fy, [(-350, 660), (-300, 790), (300, 790), (350, 660), (320, 630), (-320, 630)], 36)
	grille(front, d, 32); front.fill(np.abs(d) - 9, CHROME, 1.0, lift=8, edge=8)
	grille(front, poly(fx, fy, [(-420, 470), (420, 470), (360, 330), (-360, 330)], 40), 34, "mesh")
	front.fill(fy - 262, TRIM, 0.4, lift=9, edge=16)
	lamp(front, circle(fx, fy, 545, 540, 40), [(545, 540, 30)], rim=7)
	plate(front, 0, 545, 200, 44)
	rx, ry = rear.u, rear.v
	hatch(b, V, 1040, 1270, 560, 490)
	tail_lamp(rear, poly(rx, ry, [(600, 640), (590, 870), (690, 890), (735, 860), (720, 660)], 28)); rear.fill(box(rx, ry, 660, 730, 36, 26, 8), (0.7, 0.7, 0.7), 0.88, lift=3, edge=8)
	d = poly(rx, ry, [(600, 640), (590, 870), (690, 890), (735, 860), (720, 660)], 28); rear.fill(np.abs(d - 5) - 7, CHROME, 1.0, lift=6, edge=6)
	plate(rear, 0, 800, 215, 50)
	rear.fill(fy * 0 + ry - 300, TRIM, 0.4, lift=9, edge=16)
	for cx in (70,):
		rear.fill(circle(rx, ry, cx, 290, 44), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, cx, 290, 33), BLACK, 0.2)
	# Livery: roof and a pair of hood stripes that narrow to the nose, stripes low on the doors
	two_tone(b, V, 965)
	top.color_with_accent(np.maximum(np.abs(np.abs(x) - 300 - 0.05 * tz) - 92 - 0.04 * tz, tz - 420))
	top.fill(box(tz, x, -250, 0, 60, 170, 50), BLACK, 0.3)
	side.color_with_accent(np.maximum(np.abs(y - 420) - 36, np.abs(z - 1230) - 1200)); side.color_with_accent(np.maximum(np.abs(y - 480) - 8, np.abs(z - 1230) - 1200))
	number(side, "23", 1030, 690, 280)


def escort(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [530, 565, 1490, 1480], [-640, 390, 660], [2570, 3240, 620], (0, 0), 860, [2440, 800, 52], margin=50, frame=11)
	window(side, poly(z, y, [(650, 930), (980, 1260), (1420, 1312), (1430, 948)], 24), 11, CHROME)
	window(side, poly(z, y, [(1515, 950), (1505, 1312), (1920, 1298), (2170, 1010), (2150, 970)], 30), 11, CHROME)
	for i in range(3):
		side.fill(box(z, y, 2300, 1005 + 34 * i, 70, 8, 6), BLACK, 0.4, lift=-5, edge=6)
	side.groove(path(z, y, [(-640, 700), (3200, 770)]), 5, 3)
	fx, fy = front.u, front.v
	d = box(fx, fy, 0, 645, 690, 98, 34)
	front.fill(d, BLACK, 0.3, lift=-10, edge=16); grille(front, box(fx, fy, 0, 645, 440, 86, 10), 24, frame=False)
	front.fill(np.abs(d) - 5, CHROME, 1.0, lift=5, edge=6)
	lamp(front, circle(fx, fy, 570, 645, 90), [(570, 645, 80)], rim=9)
	for v, u0 in ((front, fx), (rear, rear.u)):
		v.fill(np.maximum(box(u0, v.v, 0, 480, 700, 40, 18), 300 - np.abs(u0)), TRIM, 0.45, lift=12, edge=18) # Corner bumpers
	side.fill(box(z, y, -660, 480, 150, 40, 16), TRIM, 0.45, lift=12, edge=18); side.fill(box(z, y, 3240, 480, 150, 40, 16), TRIM, 0.45, lift=12, edge=18)
	lamp(front, box(fx, fy, 580, 385, 80, 24, 10), [], rim=5); front.fill(box(fx, fy, 580, 385, 74, 20, 8), AMBER, 0.85)
	grille(front, box(fx, fy, 0, 300, 330, 42, 14), 26)
	plate(front, 0, 465, 210, 44)
	rx, ry = rear.u, rear.v
	tail_lamp(rear, box(rx, ry, 590, 690, 118, 68, 10)); tail_lamp(rear, box(rx, ry, 652, 690, 54, 66, 8), AMBER)
	rear.fill(box(rx, ry, 500, 662, 26, 34, 6), (0.68, 0.68, 0.68), 0.88, lift=4, edge=8)
	plate(rear, 0, 660, 215, 50)
	rear.fill(box(rx, ry, 0, 820, 610, 12, 6), BLACK, 0.4, lift=-5, edge=8)
	rear.fill(circle(rx, ry, 420, 270, 40), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 420, 270, 30), BLACK, 0.2)
	# Livery: lower half in the second colour, stepped at the door, with a hood panel
	split = 425 + 0.09 * z
	side.color_with_accent(np.maximum(y - split, -1e3 + 0 * z)); side.color_with_accent(np.abs(y - split - 40) - 9)
	front.color_with_accent(fy - 366); rear.color_with_accent(ry - 715); rear.color_with_accent(np.abs(ry - 755) - 9)
	number(side, "41", 1010, 745, 235)
	x, tz = top.v, top.u
	top.color_with_accent(np.maximum(np.abs(x) - 250 - 0.12 * (tz + 600), tz - 330)); top.color_with_accent(np.maximum(np.abs(np.abs(x) - 300 - 0.12 * (tz + 600)) - 12, tz - 330))


def pod(cx, cy, cz, rx, ry, rz, lean):
	"""A rounded headlamp bucket on top of a fender, its face leaning back."""
	def f(x, y, z):
		zs = z - cz - lean * (y - cy)
		k = np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + (zs / rz) ** 2)
		return np.maximum((k - 1) * min(rx, ry, rz) * 0.8, -zs - 0.55 * rz) # Cut off in front: the glass
	return f


def p911(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [590, 640, 1610, 1590], [-700, 420, 440], [2620, 3130, 560], (0, 0), 0, [240, 700, 52], margin=52, frame=11)
	window(side, poly(z, y, [(610, 905), (940, 1255), (1460, 1305), (1490, 925)], 26), 10)
	window(side, poly(z, y, [(1575, 928), (1550, 1300), (1800, 1270), (2230, 1055), (2130, 1000), (1830, 960)], 30), 10)
	side.fill(box(z, y, 1510, 800, 56, 11, 8), BLACK, 0.5, lift=-6, edge=7)
	for v, u0, n in ((front, front.u, 0), (rear, rear.u, 0)): # Bumpers with a rubber strip and bellows
		v.groove(np.abs(v.v - 490), 8, 5); v.fill(np.abs(v.v - 440) - 15, TRIM, 0.4, lift=6, edge=10)
	for c, w in ((-660, 250), (3030, 250)):
		side.groove(np.maximum(np.abs(y - 490), np.abs(z - c) - w), 8, 5); side.fill(np.maximum(np.abs(y - 440) - 15, np.abs(z - c) - w), TRIM, 0.4, lift=6, edge=10)
	side.fill(np.maximum(y - 212, np.abs(z - 1175) - 900), TRIM, 0.4, lift=6, edge=12)
	x, tz = top.v, top.u
	louvres(top, 2700, 2860, -300, 300, 5)
	fx, fy = front.u, front.v
	lamp(front, circle(fx, fy, 600, 718, 118), [(600, 718, 104)], rim=14)
	lamp(front, box(fx, fy, 560, 385, 130, 30, 10), [(500, 385, 24)], rim=6); front.fill(box(fx, fy, 625, 385, 60, 27, 8), AMBER, 0.85)
	grille(front, box(fx, fy, 0, 270, 330, 38, 16), 26)
	lamp(front, box(fx, fy, 430, 275, 66, 34, 14), [(430, 275, 28)], rim=6)
	plate(front, 0, 350, 205, 42)
	front.fill(np.abs(fy - 492) - 17, BLACK, 0.4, lift=5, edge=7)
	for c in (-660, 3030):
		side.fill(np.maximum(np.abs(y - 492) - 17, np.abs(z - c) - 290), BLACK, 0.4, lift=5, edge=7)
	rx, ry = rear.u, rear.v
	rear.fill(np.abs(ry - 492) - 17, BLACK, 0.4, lift=5, edge=7)
	tail_lamp(rear, box(rx, ry, 0, 668, 800, 58, 14), (0.6, 0.02, 0.02))
	rear.fill(np.abs(np.abs(rx) - 370) - 6, BLACK, 0.5); tail_lamp(rear, box(rx, ry, 650, 668, 120, 56, 10), AMBER)
	tail_lamp(side, box(z, y, 3030, 575, 90, 44, 12), AMBER)
	rear.fill(np.where(np.abs(ry - 668) > 60, 99, np.abs(np.abs(rx) - 370) - 6), BLACK, 0.5)
	plate(rear, 0, 345, 205, 44)
	rear.fill(box(rx, ry, 260, 440, 28, 60, 10), TRIM, 0.4, lift=14, edge=14)
	rear.fill(circle(rx, ry, 420, 250, 40), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 420, 250, 29), BLACK, 0.2)
	# Livery: the broad low side band of the old racers, and one down the middle
	for yy, w in ((330, 44), (392, 9)):
		side.color_with_accent(np.maximum(np.abs(y - yy) - w, np.abs(z - 1175) - 800))
	number(side, "88", 1100, 600, 270)


def yaris(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [500, 530, 1660, 1620], [-650, 310, 640], None, (0, 0), 860, [2330, 900, 62], margin=60)
	window(side, poly(z, y, [(590, 1002), (1060, 1326), (1590, 1356), (1610, 1018)], 32), 12)
	window(side, poly(z, y, [(1690, 1020), (1670, 1354), (2250, 1310), (2560, 1130), (2500, 1050)], 60), 12)
	side.fill(poly(z, y, [(1585, 1010), (1570, 1362), (1700, 1362), (1715, 1012)], 6), TRIM, 0.4)
	window(side, poly(z, y, [(1690, 1020), (1670, 1354), (2250, 1310), (2560, 1130), (2500, 1050)], 60), 1)
	side.fill(y - 205, BLACK, 0.4, lift=8, edge=14)
	tail_lamp(side, poly(z, y, [(2790, 905), (2990, 960), (3300, 960), (3300, 860), (2960, 840)], 14))
	lamp(side, poly(z, y, [(-900, 700), (-700, 730), (-430, 830), (-470, 780), (-640, 680), (-900, 650)], 14), [], rim=6)
	x, tz = top.v, top.u
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(400, 700), (430, 740), (860, 800), (880, 730), (640, 655)], 18), [(560, 706, 28), (650, 716, 28)], rim=7)
	front.fill(poly(fx, fy, [(-400, 730), (400, 730), (390, 700), (-390, 700)], 8), BLACK, 0.4, lift=-6, edge=10)
	d = poly(fx, fy, [(-430, 620), (430, 620), (540, 470), (480, 250), (-480, 250), (-540, 470)], 30)
	front.fill(d - 12, BLACK, 0.55, lift=4, edge=8); grille(front, d, 34, "mesh", frame=False)
	painted(front, np.maximum(np.abs(fy - 520) - 8, d), 8)
	front.fill(poly(fx, fy, [(610, 560), (770, 570), (760, 520), (700, 330), (630, 330)], 14), BLACK, 0.45, lift=-10, edge=16)
	lamp(front, circle(fx, fy, 680, 400, 34), [(680, 400, 27)], rim=5)
	front.fill(fy - 205, BLACK, 0.4, lift=8, edge=14)
	plate(front, 0, 455, 200, 44)
	rx, ry = rear.u, rear.v
	hatch(b, V, 1010, 1220, 600, 530)
	rear.fill(poly(rx, ry, [(-900, 1000), (900, 1000), (900, 930), (560, 845), (-560, 845), (-900, 930)], 20), BLACK, 0.7)
	tail_lamp(rear, poly(rx, ry, [(520, 960), (900, 985), (900, 850), (640, 800), (560, 830)], 20)); rear.fill(poly(rx, ry, [(580, 935), (740, 945), (720, 850), (610, 850)], 20), BLACK, 0.8)
	tail_lamp(rear, box(rx, ry, 0, 868, 600, 10, 6))
	plate(rear, 0, 745, 215, 50)
	rear.fill(poly(rx, ry, [(-700, 190), (-620, 370), (620, 370), (700, 190)], 26), BLACK, 0.4, lift=-9, edge=16)
	rear.fill(circle(rx, ry, 470, 275, 62), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 470, 275, 48), BLACK, 0.2)
	# Livery: roof, and large corner blocks that step down behind the door
	two_tone(b, V)
	lean = z - 0.75 * (y - 500)
	side.color_with_accent(np.maximum(np.maximum(y - 330 - 170 * step(1690, 1700, lean) - 170 * step(2040, 2050, lean), 395 - z), z - 2230))
	top.color_with_accent(np.maximum(np.abs(np.abs(x) - 430) - 40, tz - 300)); top.color_with_accent(np.maximum(np.abs(np.abs(x) - 350) - 12, tz - 300))
	number(side, "19", 1050, 680, 280)


def s2000(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [755, 790, 1700, 1680], [-640, 600, 610], [2280, 3160, 540], (0, 0), 0, None)
	side.fill(box(z, y, 1590, 790, 54, 15, 10), BLACK, 0.5, lift=-6, edge=8); painted(side, box(z, y, 1590, 795, 60, 9, 8), 8, 8)
	side.groove(path(z, y, bend([(-400, 640), (700, 690), (2100, 720), (3300, 760)])), 7, 3)
	side.fill(box(z, y, 500, 600, 40, 13, 10), AMBER, 0.85, lift=4, edge=8)
	side.groove(path(z, y, bend([(3320, 520), (3000, 520), (2740, 430)])))
	side.groove(path(z, y, bend([(-810, 440), (-560, 440), (-340, 390)])))
	lamp(side, poly(z, y, [(-820, 510), (-820, 590), (-480, 650), (-520, 590)], 14), [], rim=6)
	tail_lamp(side, poly(z, y, [(3080, 690), (3060, 790), (3320, 800), (3320, 670)], 16))
	x, tz = top.v, top.u
	for d in (box(tz, x, 1350, 0, 440, 640, 90), box(tz, x, 1960, 0, 130, 600, 70)):
		top.fill(d, TRIM, 0.3)
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(390, 515), (430, 585), (880, 640), (880, 555), (640, 495)], 18), [(550, 545, 38), (650, 557, 33)], rim=7)
	grille(front, poly(fx, fy, [(-420, 440), (420, 440), (500, 300), (430, 235), (-430, 235), (-500, 300)], 30), 38, "mesh")
	front.fill(poly(fx, fy, [(590, 420), (740, 440), (740, 340), (610, 310)], 24), BLACK, 0.3, lift=-10, edge=18)
	plate(front, 0, 480, 195, 42)
	rx, ry = rear.u, rear.v
	d = poly(rx, ry, [(400, 690), (420, 790), (820, 800), (820, 690), (640, 670)], 26)
	rear.fill(d - 6, BLACK, 0.5, lift=-3, edge=6)
	for cx, r, c in ((470, 44, (0.7, 0.7, 0.7)), (575, 50, (0.72, 0.02, 0.02)), (690, 52, AMBER)):
		tail_lamp(rear, circle(rx, ry, cx, 738, r), c)
	tail_lamp(rear, box(rx, ry, 0, 838, 170, 14, 10))
	plate(rear, 0, 560, 205, 56)
	rear.groove(np.abs(ry - 450) + 0.0, 6)
	for cx in (500,):
		rear.fill(circle(rx, ry, cx, 270, 58), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, cx, 270, 45), BLACK, 0.2)
	# Livery: a flash that thins from the nose to the tail, and a hood blaze
	low = 330 + 0.05 * (z - 400)
	side.color_with_accent(np.maximum(np.abs(y - low) - 46, np.abs(z - 1200) - 830)); side.color_with_accent(np.maximum(np.abs(y - low - 72) - 9, np.abs(z - 1200) - 830))
	top.color_with_accent(np.maximum(np.abs(x) - 60 - 0.32 * (tz + 700).clip(0), tz - 560)); top.cut_accent(np.maximum(np.abs(x) - 0.2 * (tz + 400), -tz - 380))
	number(side, "71", 1210, 605, 235)


def f131(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [530, 565, 1520, 1510], [-700, 380, 670], [2700, 3380, 640], (0, 0), 850, None, margin=50, frame=11)
	window(side, poly(z, y, [(650, 912), (1000, 1232), (1455, 1280), (1460, 930)], 20), 11)
	window(side, poly(z, y, [(1545, 932), (1535, 1280), (2020, 1268), (2320, 970), (2300, 955)], 22), 11)
	side.groove(path(z, y, [(-740, 735), (3400, 780)]), 6, 4)
	for c in (0, b.wb): # Bolted-on square arches
		d = poly(z, y, [(c - 440, 170), (c - 420, 560), (c - 300, 690), (c + 300, 690), (c + 420, 560), (c + 440, 170)], 40)
		side.raise_by(d, 16, 16); side.groove(d + 4, 5, 3, 0.8)
	grille(side, box(z, y, 2010, 560, 80, 50, 12), 28)
	x, tz = top.v, top.u
	top.fill(box(tz, x, 60, 0, 50, 260, 10), BLACK, 0.35, lift=-8, edge=12)
	fx, fy = front.u, front.v
	d = box(fx, fy, 0, 645, 745, 98, 18)
	front.fill(d, BLACK, 0.3, lift=-10, edge=16); grille(front, box(fx, fy, 0, 645, 330, 86, 8), 26, frame=False)
	for cx in (630, 440):
		lamp(front, circle(fx, fy, cx, 645, 84), [(cx, 645, 74)], rim=9)
	lamp(front, box(fx, fy, 600, 455, 90, 30, 8), [], rim=5); front.fill(box(fx, fy, 600, 455, 84, 26, 6), AMBER, 0.85)
	for cx, w in ((0, 270), (580, 90)):
		front.fill(box(fx, fy, cx, 300, w, 34, 10), BLACK, 0.3, lift=-10, edge=14)
	plate(front, 0, 490, 210, 44)
	rx, ry = rear.u, rear.v
	tail_lamp(rear, box(rx, ry, 610, 700, 150, 76, 8), ribs=26); tail_lamp(rear, box(rx, ry, 610, 742, 148, 32, 6), AMBER, ribs=26)
	rear.fill(box(rx, ry, 490, 668, 30, 34, 6), (0.68, 0.68, 0.68), 0.88, lift=4, edge=8)
	plate(rear, 0, 700, 215, 50)
	rear.fill(np.abs(ry - 480) - 46, TRIM, 0.45, lift=12, edge=16)
	side.fill(np.maximum(np.abs(y - 480) - 46, 3100 - z), TRIM, 0.45, lift=12, edge=16)
	rear.fill(circle(rx, ry, 500, 260, 48), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 500, 260, 36), BLACK, 0.2)
	# Livery: roof and skirts in the second colour, a big kinked arrow on the flank and hood
	two_tone(b, V, 935)
	side.color_with_accent(y - 285 - 100 * (z < -330) + 900 * (z > 2850)); front.color_with_accent(fy - 385)
	for c, w in ((1960, 90), (1790, 30), (1700, 12)):
		side.color_with_accent(np.maximum(np.maximum(np.abs(z + 0.8 * np.abs(y - 560) - c) - w, np.abs(y - 560) - 260), z - 2130))
	for c, w in ((-60, 60), (70, 20)):
		top.color_with_accent(np.maximum(np.abs(tz - 0.7 * np.abs(x) - c + 200) - w, tz - 330))
	number(side, "26", 990, 580, 280)


def ghia(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [600, 650, 1610, 1590], [-560, 450, 470], [2470, 3040, 440], (0, 0), 0, None, margin=44, frame=11)
	window(side, poly(z, y, [(690, 905), (990, 1195), (1290, 1268), (1520, 1272), (1535, 925)], 26), 11, CHROME)
	window(side, poly(z, y, [(1600, 935), (1588, 1262), (1730, 1232), (1990, 1050), (1950, 955)], 30), 11, CHROME)
	side.fill(box(z, y, 1500, 800, 58, 11, 9), CHROME, 1.0, lift=8, edge=7)
	side.fill(np.maximum(np.abs(y - 445) - 9, np.abs(z - 1200) - 800), CHROME, 1.0, lift=6, edge=6)
	crease = path(z, y, bend([(-350, 805), (600, 800), (1250, 735), (1550, 690), (1800, 790), (2250, 900), (2850, 840), (3250, 720)]))
	side.groove(crease, 7, 5, 0.25)
	for c in (-600, 3160): # The bumpers wrap round
		side.fill(box(z, y, c, 372, 190, 34, 30), CHROME, 1.0, lift=16, edge=24)
	x, tz = top.v, top.u
	louvres(top, 2560, 2860, -10, 140, 4) # Engine vents, in the middle of the lid
	fx, fy = front.u, front.v
	lamp(front, circle(fx, fy, 585, 665, 100), [(585, 665, 90)], rim=5); front.fill(np.abs(circle(fx, fy, 585, 665, 104)) - 10, CHROME, 1.0, lift=8, edge=8)
	d = poly(fx, fy, [(165, 545), (200, 590), (400, 575), (395, 520), (190, 505)], 22) # The nostrils
	grille(front, d, 24, frame=False); front.fill(np.abs(d) - 6, CHROME, 1.0, lift=6, edge=7)
	for k in (-22, 2, 26):
		front.fill(np.maximum(np.abs(fy - 545 - k) - 4, d + 6), CHROME, 1.0, lift=5, edge=5)
	front.fill(circle(fx, fy, 0, 610, 34), CHROME, 1.0, lift=8, edge=10) # A plain disc in place of the badge
	lamp(front, box(fx, fy, 590, 470, 66, 24, 20), [], rim=5); front.fill(box(fx, fy, 590, 470, 60, 19, 16), AMBER, 0.85)
	rx, ry = rear.u, rear.v
	for v in (front, rear):
		v.fill(np.abs(v.v - 372) - 34, CHROME, 1.0, lift=16, edge=24)
		v.fill(box(v.u, v.v, 290, 400, 24, 66, 22), CHROME, 1.0, lift=26, edge=18)
	plate(front, 0, 430, 200, 42)
	d = poly(rx, ry, [(500, 480), (490, 640), (540, 670), (585, 640), (590, 480)], 30)
	tail_lamp(rear, d); tail_lamp(rear, np.maximum(d, 580 - ry), AMBER); rear.fill(np.abs(d) - 7, CHROME, 1.0, lift=6, edge=7)
	plate(rear, 0, 545, 205, 50)
	rear.fill(box(rx, ry, 0, 620, 60, 13, 10), CHROME, 1.0, lift=10, edge=10)
	rear.fill(circle(rx, ry, 240, 262, 32), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 240, 262, 23), BLACK, 0.2)


def rs200_mini(b, V):
	rs200(b, V, False)
	side, top = V["side"], V["top"]
	z, y = side.u, side.v
	# Livery: the waist down in the second colour behind the front wheel, rising in two steps, and a pair of lines on the hood
	edge = 430 + 85 * step(1400, 1490, z) + 85 * step(1700, 1790, z)
	side.color_with_accent(np.maximum(np.maximum(y - edge, 372 - z), z - 2190)); side.color_with_accent(np.maximum(np.maximum(np.abs(y - edge - 40) - 11, 372 - z), z - 2170))
	x, tz = top.v, top.u
	top.color_with_accent(np.maximum(np.abs(np.abs(x) - 520 + 0.25 * (tz + 500)) - 44, np.abs(tz + 160) - 320)); top.color_with_accent(np.maximum(np.abs(np.abs(x) - 440 + 0.25 * (tz + 500)) - 12, np.abs(tz + 160) - 320))
	number(side, "30", 900, 670, 230)


# Side outlines of the Beetle's four wings [z, y], traced from a side photo of the RC shell
BUG_FRONT = [(-470, 330), (-440, 490), (-365, 630), (-220, 730), (0, 765), (200, 715), (370, 580), (500, 400), (600, 190), (400, 170), (-360, 220)]
BUG_REAR = [(1790, 190), (1870, 430), (2030, 650), (2220, 775), (2420, 815), (2660, 765), (2810, 640), (2905, 480), (2990, 320), (2860, 260), (2400, 170)]


class Beetle(Body):
	"""A narrow rounded body with four separate wings, running boards and bumpers standing clear."""
	def __call__(self, x, y, z):
		f = Body.__call__(self, x, y, z)
		x = np.abs(x)
		for outline in (BUG_FRONT, BUG_REAR):
			wing = np.full(f.shape, 1e5)
			near = (z > outline[0][0] - 150) & (z < max(p[0] for p in outline) + 150) & (x > 300)
			if near.any():
				side = poly(z[near], y[near], outline, 14) - 0.0
				out = x[near] - (790 - 110 * step(420, 820, y[near]))
				wing[near] = np.maximum(smax(side, out, 130), 430 - x[near])
			f = smin(f, wing, 22)
		f = smin(f, rounded(690, 215, 1190, 95, 32, 700, 24)(x, y, z), 12)
		for cz, cy, turn in ((-545, 375, 1), (3115, 395, -1)):
			bar = np.maximum(np.hypot(y - cy, z - cz - turn * 150 * (x / 700) ** 2) - 36, x - 690)
			post = rounded(300, cy + 35, cz + turn * 30, 24, 95, 24, 20)(x, y, z)
			stay = rounded(300, cy, cz + turn * 110, 20, 20, 120, 12)(x, y, z)
			f = np.minimum(f, smin(np.minimum(bar, post), stay, 8))
		return f


def bug(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	window(side, poly(z, y, [(755, 895), (868, 1170), (945, 1238), (1455, 1248), (1470, 895)], 34), 12, CHROME)
	side.fill(np.maximum(np.abs(z - 990) - 7, np.maximum(895 - y, y - 1225)), CHROME, 1.0, amount=0.9)
	window(side, poly(z, y, [(1580, 895), (1582, 1250), (1880, 1235), (2090, 1130), (2220, 975), (2190, 895)], 55), 12, CHROME)
	screens(b, V, 45, 14)
	for edge in ([(668, 870), (668, 250)], [(1535, 880), (1535, 250)]):
		side.groove(path(z, y, edge), 6)
	side.fill(box(z, y, 1410, 760, 90, 13, 10), CHROME, 1.0, lift=8, edge=7)
	# Cream sides between the wings, under the chrome line
	panel = np.maximum(np.maximum(y - 818, 225 - y), np.maximum(-150 - z, z - 2300))
	panel = np.maximum(panel, -np.minimum(poly(z, y, BUG_FRONT, 14), poly(z, y, BUG_REAR, 14)))
	side.color_with_accent(panel)
	side.fill(np.maximum(np.abs(y - 830) - 9, np.maximum(-200 - z, z - 2200)), CHROME, 1.0, lift=6, edge=6)
	for c in (0, b.wb): # Where each wing meets the body
		side.groove(np.maximum(np.abs(poly(z, y, BUG_FRONT if c == 0 else BUG_REAR, 14)), 230 - y), 6, 4, 0.5)
	side.fill(np.maximum(np.abs(y - 220) - 34, np.abs(z - 1190) - 640), TRIM, 0.4)
	side.fill(np.maximum(np.abs(y - 222) - 7, np.abs(z - 1190) - 640), CHROME, 1.0)
	side.fill(box(z, y, -110, 775, 45, 16, 12), AMBER, 0.85, lift=6, edge=10)
	x, tz = top.v, top.u
	louvres(top, 2630, 2730, 40, 260, 4)
	fx, fy = front.u, front.v
	lamp(front, circle(fx, fy, 575, 615, 98), [(575, 615, 86)], rim=12)
	plate(front, 0, 505, 170, 34)
	rx, ry = rear.u, rear.v
	tail_lamp(rear, box(rx, ry, 615, 585, 48, 90, 44))
	plate(rear, 0, 640, 205, 55)
	for v, cy in ((front, 375), (rear, 395)):
		v.fill(np.abs(v.v - cy) - 40, CHROME, 1.0)
		v.fill(box(v.u, v.v, 300, cy + 35, 28, 100, 24), CHROME, 1.0)
	for cz in (-470, 3040):
		side.fill(box(z, y, cz, 385, 110, 40, 30), CHROME, 1.0)
	side.fill(np.maximum(box(z, y, -515, 410, 40, 100, 20), 300 - y), CHROME, 1.0)
	side.fill(np.maximum(box(z, y, 3085, 430, 40, 100, 20), 320 - y), CHROME, 1.0)
	for c in (-520, 3090):
		top.fill(box(tz, x, c, 0, 110, 690, 30), CHROME, 1.0)


def bus(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	# Cab door and four side windows
	window(side, poly(z, y, [(-560, 1270), (-440, 1730), (230, 1740), (230, 1270)], 50), 14, CHROME)
	for c in (650, 1300, 1950, 2600):
		window(side, box(z, y, c, 1505, 265, 235, 55), 14, CHROME)
	side.groove(path(z, y, [(-520, 1230), (300, 1230)]) , 6); side.groove(path(z, y, [(300, 380), (300, 1790)]), 6); side.groove(path(z, y, [(-620, 1150), (-390, 330)]), 5)
	side.groove(path(z, y, [(960, 360), (960, 1790)]), 5); side.groove(path(z, y, [(2270, 360), (2270, 1790)]), 5)
	side.fill(box(z, y, 130, 1110, 60, 16, 10), CHROME, 1.0, lift=8, edge=7)
	side.fill(np.maximum(np.abs(y - 1190) - 11, -z - 850), CHROME, 1.0, lift=6, edge=6)
	louvres(side, 2900, 3220, 960, 1120, 5)
	fx, fy = front.u, front.v
	window(front, poly(fx, fy, [(45, 1300), (45, 1720), (420, 1720), (680, 1660), (760, 1300)], 60), 16, CHROME)
	lamp(front, circle(fx, fy, 590, 760, 110), [(590, 760, 98)], rim=10)
	front.fill(circle(fx, fy, 640, 1010, 38), AMBER, 0.85, lift=8, edge=12)
	front.fill(circle(fx, fy, 0, 960, 105), CHROME, 1.0, lift=8, edge=12); front.fill(circle(fx, fy, 0, 960, 84), (0.80, 0.78, 0.70), 0.86) # A plain disc in place of the badge
	rx, ry = rear.u, rear.v
	window(rear, box(rx, ry, 0, 1520, 520, 170, 90), 14, CHROME)
	rear.groove(box(rx, ry, 0, 740, 480, 300, 80), 6)
	tail_lamp(rear, circle(rx, ry, 680, 780, 60))
	for v in (front, rear):
		v.fill(np.abs(v.v - 450) - 45, CHROME, 1.0, lift=20, edge=30)
	plate(front, 0, 600, 200, 44)
	plate(rear, 0, 640, 200, 55)
	# Two tone: the upper half in the second colour, coming down to a point on the nose
	side.color_with_accent(1190 - y)
	front.color_with_accent(650 + 0.72 * np.abs(fx) - fy)
	rear.color_with_accent(1190 - ry)
	x, tz = top.v, top.u
	top.color_with_accent(np.full(x.shape, -100.0))


ALL = {
	"vw_beetle": ({
		"solid": Beetle, "pad": 200,
		"width": [[-440, 430], [-200, 510], [200, 575], [600, 635], [1500, 660], [2200, 625], [2700, 530], [3010, 370]],
		"top_soft": 30, "flank": [[190, 60], [300, 20], [500, 0], [700, 0], [850, 14], [950, 40]], "nose_face": [[190, 90], [300, 30], [420, 0], [600, 10], [700, 40]],
		"tail_face": [[190, 150], [320, 50], [460, 0], [600, 10], [700, 40]],
		"shoulder": 150, "roll": 2.4, "cowl": 24, "front_reach": 380, "rear_reach": 380,
		"solids": [(pod(575, 615, -255, 112, 118, 210, 0.45), 40)], "extra_height": 0,
		"plate": [1100, 170, 560, 110]}, bug),
	"vw_type2_t1": ({
		"top_soft": 40, "flank": [[260, 50], [340, 14], [500, 0], [900, 0], [1100, 8], [1250, 20]], "nose_face": [[260, 90], [360, 30], [500, 6], [700, 0], [1000, 6], [1200, 24], [1400, 50]],
		"tail_face": [[260, 90], [380, 24], [600, 0], [1200, 10], [1600, 40], [1900, 110]],
		"round": [110, 90], "shoulder": 40, "roll": 8.0, "corner": 130, "flare_shape": [16, 60], "cowl": 30, "curl": 0.00004, "front_reach": 420, "rear_reach": 420, "triangles": 6500,
		"plate": [600, 240, 780, 170]}, bus),
	"mazda_miata": ({
		"top_soft": 30, "flank": [[165, 40], [215, 14], [330, 6], [480, 0], [600, 4], [720, 16], [815, 40]], "nose_face": [[165, 90], [230, 36], [330, 6], [420, 0], [520, 14], [600, 50], [660, 110]],
		"tail_face": [[165, 110], [250, 40], [380, 6], [480, 0], [510, 14], [600, 22], [720, 26], [790, 60]],
		"corners": [90, 90], "round": [60, 60], "shoulder": 100, "roll": 3.4, "flare_shape": [20, 130], "swells": [[-14, 0, 250, -400, 540, 90]],
		"plate": [960, 200, 610, 130]}, miata),
	"swift_sport": ({
		"flank": [[180, 40], [230, 14], [330, 0], [480, 14], [620, 10], [800, 0], [960, 24]], "nose_face": [[180, 80], [240, 30], [330, 4], [440, 0], [560, 14], [660, 40], [800, 90]],
		"tail_face": [[180, 100], [260, 30], [400, 0], [600, 6], [650, 34], [800, 40], [1000, 50]],
		"corners": [130, 90], "round": [46, 40], "shoulder": 70, "roll": 4.0, "corner": 48, "flare_shape": [24, 140], "cowl": 24, "top_soft": 20, "front_reach": 420,
		"plate": [1040, 270, 640, 160]}, swift),
	"vw_golf": ({
		"flank": [[170, 40], [215, 14], [330, 4], [500, 0], [700, 2], [820, 8], [900, 24]], "nose_face": [[170, 90], [230, 40], [345, 20], [362, -22], [545, -22], [562, 12], [700, 14], [800, 34]],
		"tail_face": [[170, 90], [230, 40], [345, 22], [362, -18], [545, -18], [562, 14], [700, 18], [915, 26]],
		"corners": [70, 50], "round": [22, 26], "shoulder": 34, "roll": 7.0, "corner": 40, "flare_shape": [16, 70], "cowl": 14, "top_soft": 14,
		"plate": [1040, 250, 690, 145]}, golf),
	"mini_cooper": ({
		"flank": [[190, 26], [235, 8], [330, 2], [480, 0], [640, 4], [800, 14], [880, 30]], "nose_face": [[190, 80], [240, 24], [330, 6], [420, 0], [470, 14], [560, 6], [700, 10], [800, 46]],
		"tail_face": [[190, 110], [260, 50], [360, 20], [460, 4], [600, 0], [740, 12], [850, 40]],
		"corners": [90, 90], "round": [50, 50], "shoulder": 60, "roll": 4.0, "corner": 56, "flare_shape": [20, 50], "cowl": 16, "front_reach": 330, "rear_reach": 420,
		"solids": [(drum(470, 640, 100, -510, -300), 40)],
		"plate": [860, 200, 590, 110]}, mini),
	"alpine_a110": ({
		"top_soft": 30, "flank": [[180, 40], [230, 14], [330, 2], [450, 0], [560, 8], [680, 22], [780, 44]], "nose_face": [[180, 110], [230, 50], [330, 8], [400, 0], [470, 18], [560, 70]],
		"tail_face": [[180, 170], [280, 80], [420, 14], [500, 0], [570, 8], [640, 40]],
		"corners": [70, 90], "round": [60, 40], "shoulder": 110, "roll": 3.0, "corner": 74, "flare_shape": [22, 120], "cowl": 26, "front_reach": 260, "rear_reach": 400,
		"solids": [(drum(520, 508, 92, -725, -380), 40)],
		"plate": [960, 250, 555, 130]}, alpine),
	"renault_5_turbo": ({
		"width": [[-650, 660], [-430, 753], [0, 796], [1500, 800], [2750, 800], [3010, 790]],
		"flank": [[180, 26], [225, 0], [250, 0], [270, 16], [400, 4], [560, 0], [740, 4], [850, 22]], "nose_face": [[180, 30], [230, 4], [300, 0], [455, 0], [478, 26], [600, 30], [740, 52], [800, 90]],
		"tail_face": [[180, 90], [260, 30], [340, 0], [455, 0], [478, 30], [640, 40], [830, 52]],
		"corners": [40, 30], "round": [22, 24], "shoulder": 46, "roll": 5.0, "corner": 46, "flare_shape": [24, 110], "cowl": 16,
		"solids": [(rounded(690, 500, 2395, 185, 310, 545, 80), 40)],
		"plate": [960, 250, 610, 150]}, renault),
	"nissan_s15": ({
		"top_soft": 26, "flank": [[180, 24], [225, 4], [300, 14], [420, 16], [600, 4], [740, 0], [860, 16], [950, 40]], "nose_face": [[180, 40], [220, 14], [290, 10], [400, 0], [520, 10], [600, 40], [700, 110]],
		"tail_face": [[180, 90], [260, 34], [380, 6], [520, 0], [560, 16], [700, 22], [880, 14]],
		"corners": [110, 80], "round": [46, 26], "shoulder": 80, "roll": 3.8, "corner": 62, "flare_shape": [22, 130], "cowl": 34, "front_reach": 460,
		"plate": [1010, 260, 610, 140]}, silvia),
	"alfa_giulia_gta": ({
		"top_soft": 24, "flank": [[180, 40], [225, 16], [330, 4], [480, 0], [640, 2], [740, 6], [860, 30]], "nose_face": [[180, 120], [240, 60], [330, 26], [450, 8], [545, 0], [700, 6], [760, 26]],
		"tail_face": [[180, 120], [260, 56], [400, 18], [560, 4], [700, 0], [780, 26]],
		"corners": [70, 70], "round": [40, 34], "shoulder": 70, "roll": 4.2, "corner": 58, "flare_shape": [18, 80], "cowl": 26, "front_reach": 300,
		"plate": [1085, 230, 560, 140]}, gta),
	"mini_cooper_s": ({
		"flank": [[180, 24], [230, 4], [330, 2], [480, 0], [680, 0], [850, 10], [980, 36]], "nose_face": [[180, 50], [230, 14], [330, 0], [480, 0], [600, 12], [720, 30], [840, 80]],
		"tail_face": [[180, 70], [250, 20], [340, 0], [470, 0], [600, 16], [800, 30], [940, 50]],
		"corners": [110, 90], "round": [54, 50], "shoulder": 76, "roll": 3.8, "corner": 48, "flare_shape": [24, 60], "cowl": 22, "front_reach": 400, "rear_reach": 460, "extra_height": 0,
		"solids": [(rounded(0, 905, -120, 190, 60, 140, 40), 46)],
		"plate": [1030, 260, 690, 155]}, cooper_s),
	"ford_escort_mk2": ({
		"flank": [[180, 40], [220, 14], [330, 4], [480, 0], [660, 2], [720, 8], [900, 26]], "nose_face": [[180, 60], [225, 10], [330, 0], [420, 6], [450, 30], [540, 30], [565, 14], [760, 6], [820, 26]],
		"tail_face": [[180, 100], [260, 44], [420, 26], [560, 20], [800, 6], [890, 0]],
		"corners": [40, 44], "round": [22, 24], "shoulder": 40, "roll": 6.0, "corner": 44, "flare_shape": [54, 66], "flare_scale": 1.25, "cowl": 16, "top_soft": 14,
		"plate": [1010, 240, 740, 130]}, escort),
	"porsche_911": ({
		"top_soft": 30, "flank": [[180, 40], [230, 14], [330, 4], [470, 0], [620, 0], [760, 14], [880, 44]], "nose_face": [[180, 90], [260, 30], [370, 0], [510, 0], [535, 46], [640, 90], [740, 150], [840, 250]],
		"tail_face": [[180, 120], [270, 45], [380, 8], [520, 0], [545, 32], [700, 30], [850, 50], [950, 110]],
		"round": [50, 50], "shoulder": 95, "roll": 2.8, "corner": 70, "flare_shape": [26, 110], "cowl": 26, "front_reach": 420, "rear_reach": 400,
		"swells": [[55, 580, 1100, 1800, 2850, 130]],
		"solids": [(pod(600, 715, -500, 140, 150, 230, 0.35), 50), (slab(2780, 3130, 950, 1045, 600, 24, -60), 60)], "extra_height": 0,
		"plate": [1100, 270, 600, 150]}, p911),
	"toyota_gr_yaris": ({
		"flank": [[180, 24], [220, 4], [300, 12], [430, 14], [620, 2], [760, 0], [900, 10], [1010, 34]], "nose_face": [[180, 40], [220, 6], [330, 0], [500, 4], [640, 16], [740, 50], [860, 110]],
		"tail_face": [[180, 80], [260, 24], [400, 0], [640, 4], [800, 30], [860, 20], [940, 40]],
		"corners": [90, 80], "round": [36, 34], "shoulder": 76, "roll": 4.0, "corner": 52, "flare_shape": [26, 170], "flare_scale": 1.3, "cowl": 20, "front_reach": 420, "rear_reach": 420,
		"plate": [1050, 260, 680, 155]}, yaris),
	"honda_s2000": ({
		"top_soft": 26, "flank": [[180, 24], [220, 4], [330, 12], [470, 10], [620, 0], [720, 2], [820, 20], [900, 44]], "nose_face": [[180, 50], [225, 16], [330, 4], [430, 0], [540, 24], [600, 56], [680, 130]],
		"tail_face": [[180, 100], [260, 36], [380, 4], [520, 0], [600, 24], [760, 26], [860, 10]],
		"corners": [90, 80], "round": [44, 30], "shoulder": 80, "roll": 4.0, "flare_shape": [22, 130], "front_reach": 420,
		"cuts": [(rounded(0, 1010, 1350, 600, 310, 400, 70), 24)], "solids": [(rounded(0, 885, 1960, 580, 46, 120, 44), 14)],
		"plate": [1210, 220, 605, 130]}, s2000),
	"fiat_131_abarth": ({
		"flank": [[180, 24], [220, 8], [330, 4], [520, 0], [735, 0], [760, 10], [890, 24]], "nose_face": [[180, 20], [225, 0], [330, 0], [400, 20], [540, 26], [560, 10], [740, 6], [800, 26]],
		"tail_face": [[180, 90], [260, 40], [400, 24], [430, 10], [530, 10], [560, 24], [820, 14], [900, 0]],
		"corners": [30, 40], "round": [20, 22], "shoulder": 36, "roll": 7.0, "corner": 40, "flare_shape": [80, 60], "flare_scale": 1.4, "cowl": 14, "top_soft": 12,
		"plate": [990, 260, 580, 155]}, f131),
	"vw_karmann_ghia": ({
		"top_soft": 34, "flank": [[180, 60], [230, 26], [330, 8], [470, 0], [600, 4], [720, 18], [850, 44], [930, 70]], "nose_face": [[180, 170], [280, 70], [370, 20], [470, 0], [560, 20], [640, 60], [720, 120], [820, 230]],
		"tail_face": [[180, 180], [270, 80], [370, 20], [460, 0], [560, 16], [660, 60], [780, 140]],
		"round": [70, 70], "shoulder": 120, "roll": 2.6, "corner": 80, "flare_shape": [12, 60], "cowl": 34, "front_reach": 420, "rear_reach": 420,
		"swells": [[120, 520, 1100, 1750, 3150, 170], [40, -200, 100, -760, 250, 80]],
		"solids": [(pod(585, 665, -500, 122, 128, 240, 0.35), 70), (rounded(0, 585, -600, 150, 115, 175, 105), 90)],
		"plate": [1105, 195, 645, 120]}, ghia),
	"ford_rs200": (dict(RS200, sill=160, plate=[900, 240, 670, 125], flank=[[160, 48], [210, 20], [400, 6], [560, 0], [596, 3], [700, 6], [850, 24], [940, 40]]), rs200_mini),
}
