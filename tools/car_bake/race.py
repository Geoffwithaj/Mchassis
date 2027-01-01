"""Touring, FWD touring, GT and rally bodies. See bodies.py."""
import numpy as np
from bake import *
from bodies import *


def fwd(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [560, 580, 1665, 1640], [-700, 300, 660], None, (560, 520), 860, [2330, 850, 52], margin=66)
	window(side, poly(z, y, [(660, 942), (1130, 1222), (1600, 1256), (1630, 966)], 28), 11)
	window(side, poly(z, y, [(1716, 970), (1690, 1256), (2260, 1234), (2660, 1090), (2620, 1012), (2540, 1000)], 28), 11)
	side.fill(y - 190, BLACK, 0.45, lift=9, edge=14)
	grille(side, poly(z, y, [(400, 420), (385, 600), (470, 640), (490, 450)], 18), 44, frame=False)
	x, tz = top.v, top.u
	lamp(top, poly(tz, x, [(-800, 560), (-790, 720), (-470, 850), (-440, 800), (-600, 640)], 18), [(-690, 690, 42)], rim=6)
	for cx in (250,):
		grille(top, poly(tz, x, [(-300, 200), (-270, 430), (-90, 400), (-110, 220)], 22), 44, frame=False)
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(480, 630), (540, 700), (860, 760), (880, 680), (760, 620)], 16), [(640, 665, 36), (750, 680, 36)], rim=6)
	grille(front, poly(fx, fy, [(-560, 520), (560, 520), (470, 240), (-470, 240)], 46), 42, "mesh")
	painted(front, box(fx, fy, 0, 400, 560, 14, 8), 8)
	grille(front, poly(fx, fy, [(640, 470), (820, 490), (830, 290), (670, 260)], 30), 36)
	front.fill(fy - 190, BLACK, 0.45, lift=9, edge=14)
	rx, ry = rear.u, rear.v
	hatch(b, V, 1010, 1200, 640, 560)
	tail_lamp(rear, poly(rx, ry, [(540, 800), (560, 900), (900, 920), (900, 780), (700, 780)], 20), (0.75, 0.02, 0.02), ribs=22)
	tail_lamp(side, poly(z, y, [(3180, 790), (3130, 880), (3180, 920), (3500, 900), (3500, 780)], 16), (0.75, 0.02, 0.02), ribs=22)
	plate(rear, 0, 820, 190, 44)
	grille(rear, poly(rx, ry, [(-660, 130), (-600, 340), (600, 340), (660, 130)], 30), 300)
	for px in (0, 200, 400):
		rear.fill(box(rx, ry, px, 230, 7, 95, 4), TRIM, 0.4, lift=10, edge=8)
	# Livery: the tail half in the second colour, split on a steep slant with a gap line
	lean = z - 0.9 * (y - 300)
	side.color_with_accent(1700 - lean); side.cut_accent(np.abs(lean - 1810) - 24); side.cut_accent(np.abs(lean - 1900) - 10)
	top.color_with_accent(1230 + 0.35 * np.abs(x) - tz + 0.0)
	rear.color_with_accent(ry * 0 - 1e3)
	top.color_with_accent(np.maximum(np.abs(np.abs(x) - 330) - 22, tz - 330))
	number(side, "36", 1060, 580, 300)


def coupe(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [380, 420, 1500, 1470], [-660, 30, 640], [2870, 3390, 690], (0, 0), 0, None, margin=66)
	window(side, poly(z, y, [(400, 852), (880, 1140), (1420, 1184), (1455, 912)], 30), 10)
	window(side, poly(z, y, [(1530, 916), (1495, 1184), (1790, 1166), (2350, 985), (2300, 950)], 30), 10)
	side.fill(box(z, y, 1385, 830, 55, 13, 9), BLACK, 0.5, lift=-6, edge=8)
	side.fill(y - 165, BLACK, 0.45, lift=9, edge=14)
	side.fill(poly(z, y, [(1700, 560), (2080, 690), (2150, 500), (1960, 420)], 40), BLACK, 0.3, lift=-16, edge=30) # Intake ahead of the rear wheel
	louvres(side, -190, 190, 700, 740, 7)
	x, tz = top.v, top.u
	louvres(top, -190, 190, 700, 800, 6)
	lamp(top, poly(tz, x, [(-790, 500), (-780, 660), (-430, 830), (-420, 780), (-600, 600)], 16), [(-680, 620, 42)], rim=6)
	grille(top, poly(tz, x, [(-420, 60), (-420, 300), (-230, 340), (-230, 40)], 30), 46, frame=False)
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(430, 520), (500, 590), (840, 660), (850, 590), (740, 520)], 14), [(600, 552, 32), (710, 570, 32)], rim=6)
	grille(front, poly(fx, fy, [(-300, 460), (300, 460), (420, 215), (-420, 215)], 50), 38, "mesh")
	grille(front, poly(fx, fy, [(480, 440), (800, 480), (820, 240), (540, 215)], 40), 38)
	front.fill(fy - 165, BLACK, 0.45, lift=9, edge=14)
	rx, ry = rear.u, rear.v
	rear.fill(poly(rx, ry, [(-1000, 750), (-1000, 840), (1000, 840), (1000, 750)], 8), BLACK, 0.55, lift=-6, edge=10)
	for px in (520, 700):
		tail_lamp(rear, circle(rx, ry, px, 795, 64), (0.75, 0.02, 0.02))
		rear.fill(circle(rx, ry, px, 795, 24), BLACK, 0.5, lift=-3, edge=8)
	plate(rear, 0, 690, 190, 40)
	grille(rear, poly(rx, ry, [(-620, 120), (-560, 330), (560, 330), (620, 120)], 30), 300)
	for px in (0, 190, 380):
		rear.fill(box(rx, ry, px, 215, 7, 95, 4), TRIM, 0.4, lift=10, edge=8)
	# Livery: a jagged flash from nose to tail, chevrons on the hood
	step1 = 385 + 255 * step(1180, 1420, z) + 150 * step(2380, 2560, z)
	side.color_with_accent(np.abs(y - step1) - 62)
	side.color_with_accent(np.abs(y - step1 - 96) - 11)
	for c, w in ((-330, 62), (-190, 24)):
		top.color_with_accent(np.maximum(np.abs(tz - c + 0.7 * np.abs(x)) - w, tz - 30))
	top.color_with_accent(np.maximum(np.abs(tz - 1250 + 0.7 * np.abs(x)) - 90, 860 - tz))
	number(side, "09", 900, 655, 230)


def gt3(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [640, 690, 1700, 1665], [-640, 440, 470], None, (0, 0), 860, [120, 790, 56], margin=58)
	window(side, poly(z, y, [(720, 880), (1110, 1158), (1600, 1196), (1642, 950)], 28), 10)
	window(side, poly(z, y, [(1718, 954), (1690, 1192), (1880, 1168), (2370, 1010), (2300, 980)], 30), 10)
	side.fill(poly(z, y, [(2090, 700), (2190, 840), (2250, 800), (2150, 610)], 20), BLACK, 0.3, lift=-14, edge=20)
	side.fill(poly(z, y, [(350, 150), (350, 205), (2120, 215), (2120, 150)], 10), BLACK, 0.45, lift=9, edge=14)
	side.groove(path(z, y, bend([(-900, 560), (-640, 560), (-400, 470)])))
	side.groove(path(z, y, bend([(3560, 560), (3150, 600), (2800, 480)])))
	x, tz = top.v, top.u
	top.fill(poly(tz, x, [(-500, 130), (-540, 330), (-400, 370), (-350, 150)], 30), BLACK, 0.3, lift=-14, edge=20) # Air outlets in the nose
	louvres(top, 2660, 3080, -330, 330, 7, width=0.5)
	fx, fy = front.u, front.v
	grille(front, box(fx, fy, 0, 320, 330, 64, 26), 34, "mesh")
	grille(front, poly(fx, fy, [(410, 390), (720, 400), (740, 270), (440, 250)], 30), 34, "mesh")
	front.fill(box(fx, fy, 590, 440, 150, 13, 8), (0.8, 0.82, 0.85), 0.9, lift=3, edge=6)
	front.fill(fy - 185, BLACK, 0.45, lift=9, edge=14)
	rx, ry = rear.u, rear.v
	rear.fill(box(rx, ry, 0, 655, 1000, 38, 10), BLACK, 0.6, lift=-5, edge=8)
	tail_lamp(rear, box(rx, ry, 0, 660, 1000, 15, 6), (0.75, 0.02, 0.02))
	tail_lamp(rear, box(rx, ry, 640, 655, 170, 32, 14), (0.75, 0.02, 0.02))
	tail_lamp(side, poly(z, y, [(3200, 645), (3180, 700), (3600, 690), (3600, 625)], 12), (0.75, 0.02, 0.02))
	plate(rear, 0, 520, 200, 46)
	rear.fill(poly(rx, ry, [(-640, 160), (-600, 360), (600, 360), (640, 160)], 30), BLACK, 0.4, lift=-10, edge=16)
	for px in (75,):
		rear.fill(circle(rx, ry, px, 300, 58), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, px, 300, 45), BLACK, 0.2)
	for v in (0,):
		grille(rear, poly(rx, ry, [(620, 500), (780, 520), (790, 400), (640, 380)], 20), 30)
	# Livery: arcs that open from the front wheel over the doors to the tail
	for r, w in ((800, 150), (985, 20), (1028, 8)):
		side.color_with_accent(np.maximum(np.abs(np.hypot((z - 2457) * 0.75, y + 160) - r) - w, 370 - z))
	for c, w in ((0, 26), (70, 14)):
		top.color_with_accent(np.abs(np.abs(x) - c) - w)
	number(side, "44", 985, 540, 235)


def delta(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [500, 540, 1530, 1520], [-710, 350, 680], None, (0, 0), 900, [2720, 930, 48], margin=56)
	window(side, poly(z, y, [(620, 962), (1010, 1300), (1480, 1336), (1488, 994)], 20), 12)
	window(side, poly(z, y, [(1590, 998), (1584, 1336), (2230, 1316), (2330, 1050), (2325, 1030)], 20), 12)
	window(side, poly(z, y, [(2375, 1050), (2290, 1306), (2350, 1300), (2560, 1062)], 14), 9)
	side.groove(path(z, y, [(1540, 340), (2060, 340)] + bend([(2060, 340), (2110, 640), (2330, 860), (2365, 1040)])))
	side.fill(box(z, y, 2200, 900, 60, 20, 10), BLACK, 0.5, lift=-7, edge=8)
	side.groove(path(z, y, [(-700, 790), (3080, 850)]), 6, 4)
	side.fill(np.maximum(np.abs(y - 505) - 20, np.minimum(np.abs(z + 700) - 330, np.abs(z - 3090) - 260)), TRIM, 0.4, lift=9, edge=12)
	x, tz = top.v, top.u
	louvres(top, -90, 10, -260, 260, 3)
	fx, fy = front.u, front.v
	d = box(fx, fy, 0, 700, 710, 98, 14)
	front.fill(d, BLACK, 0.3, lift=-9, edge=14)
	grille(front, box(fx, fy, 0, 700, 310, 80, 10), 26, "mesh", frame=False); front.fill(np.abs(box(fx, fy, 0, 700, 310, 82, 10)) - 6, CHROME, 0.9, lift=6, edge=7)
	for cx, r in ((620, 80), (425, 74)):
		lamp(front, circle(fx, fy, cx, 700, r), [(cx, 700, r - 9)], rim=9)
	front.fill(np.abs(fy - 505) - 20, TRIM, 0.4, lift=9, edge=12)
	lamp(front, box(fx, fy, 600, 445, 100, 28, 8), [], rim=5); front.fill(box(fx, fy, 600, 445, 94, 24, 6), AMBER, 0.85)
	grille(front, box(fx, fy, 0, 345, 420, 52, 12), 28)
	lamp(front, box(fx, fy, 570, 345, 84, 40, 14), [(570, 345, 34)], rim=7)
	plate(front, 0, 560, 200, 34)
	rx, ry = rear.u, rear.v
	hatch(b, V, 1075, 1350, 590, 520)
	tail_lamp(rear, box(rx, ry, 655, 790, 118, 92, 10), ribs=28); tail_lamp(rear, box(rx, ry, 655, 845, 116, 34, 8), AMBER, ribs=28)
	tail_lamp(side, box(z, y, 3090, 790, 70, 92, 10), ribs=28)
	rear.fill(box(rx, ry, 565, 740, 26, 38, 6), (0.68, 0.68, 0.68), 0.88, lift=4, edge=8)
	plate(rear, 0, 790, 215, 50)
	rear.fill(np.abs(ry - 505) - 20, TRIM, 0.4, lift=9, edge=12)
	# Livery: three slashes that lean forward across the rear doors, a ladder on the hood
	lean = z - 0.55 * (y - 300)
	for c, w in ((2090, 130), (1890, 46), (1780, 20)):
		side.color_with_accent(np.maximum(np.maximum(np.abs(lean - c) - w, y - 985), 285 - y))
	for i, c in enumerate((-520, -400, -290, -190)):
		top.color_with_accent(np.maximum(np.abs(tz - c) - 34 + 7 * i, x - 330))
	number(side, "73", 1080, 660, 290)


def impreza(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [590, 625, 1640, 1625], [-720, 440, 660], [2900, 3420, 630], (0, 640), 930, [2700, 930, 60], margin=58)
	window(side, poly(z, y, [(700, 985), (1110, 1312), (1575, 1362), (1590, 1020)], 24), 12)
	window(side, poly(z, y, [(1690, 1026), (1674, 1362), (2150, 1330), (2480, 1100), (2440, 1068)], 34), 12)
	side.groove(path(z, y, bend([(-820, 660), (-600, 640), (-390, 540)])))
	x, tz = top.v, top.u
	fx, fy = front.u, front.v
	grille(top, poly(tz, x, [(-330, 350), (-310, 500), (-110, 520), (-100, 370)], 20), 32, frame=False)
	d = poly(fx, fy, [(430, 640), (440, 770), (760, 790), (860, 740), (850, 650), (700, 625)], 26)
	lamp(front, d, [(560, 706, 54), (690, 712, 46)], rim=9); front.fill(np.maximum(d, 765 - fx), AMBER, 0.85)
	grille(front, poly(fx, fy, [(-370, 770), (370, 770), (360, 660), (-360, 660)], 34), 30, "mesh")
	painted(front, box(fx, fy, 0, 716, 370, 9, 7), 8)
	grille(front, box(fx, fy, 0, 972, 210, 30, 16), 30, "mesh") # Scoop
	grille(front, poly(fx, fy, [(-390, 540), (390, 540), (360, 330), (-360, 330)], 30), 34, "mesh")
	d = circle(fx, fy, 620, 430, 118) # The big lamps in the bumper
	front.fill(d, BLACK, 0.4, lift=-10, edge=14); lamp(front, circle(fx, fy, 620, 430, 98), [(620, 430, 84)], rim=8)
	plate(front, 0, 590, 200, 40)
	rx, ry = rear.u, rear.v
	d = poly(rx, ry, [(440, 780), (440, 930), (860, 930), (860, 790), (760, 775)], 22)
	tail_lamp(rear, d, ribs=30); tail_lamp(rear, np.maximum(d, 700 - rx), AMBER); rear.fill(box(rx, ry, 520, 815, 60, 26, 8), (0.68, 0.68, 0.68), 0.88, lift=3, edge=8)
	tail_lamp(side, poly(z, y, [(3370, 790), (3370, 925), (3560, 925), (3560, 790)], 16), AMBER)
	plate(rear, 0, 840, 215, 52)
	rear.fill(poly(rx, ry, [(-560, 230), (-520, 350), (520, 350), (560, 230)], 26), BLACK, 0.4, lift=-9, edge=16)
	rear.fill(circle(rx, ry, 450, 295, 64), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 450, 295, 49), BLACK, 0.2)
	# Livery: hexagon cells that thin out from the tail forward
	r = 74.0
	w, h = r * 1.732, r * 1.5
	best = np.full(z.shape, 1e3)
	for k in range(2):
		row = 2 * np.round((y / h - k) / 2) + k
		cz = (np.round(z / w - 0.5 * k) + 0.5 * k) * w; cy = row * h
		dz, dy = np.abs(z - cz), np.abs(y - cy)
		d = np.maximum(dz, 0.5 * dz + 0.866 * dy)
		grow = np.clip((cz + 0.5 * (cy - 500) - 1480) / 1250, 0, 1)
		best = np.minimum(best, np.where(grow > 0, d - r * 0.866 * (0.25 + 0.72 * grow), 1e3))
	side.color_with_accent(np.maximum(np.maximum(best, y - 985), 262 - y))
	top.color_with_accent(np.maximum(np.maximum(np.abs(x - 640) - 60, tz - 430), -640 - tz)); two_tone(b, V)
	number(side, "64", 1000, 690, 300)


def quattro(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [620, 660, 1700, 1690], [-840, 450, 690], [2860, 3400, 660], (0, 0), 890, [2480, 880, 50], margin=54)
	window(side, poly(z, y, [(730, 958), (1120, 1272), (1620, 1312), (1632, 984)], 20), 12)
	window(side, poly(z, y, [(1745, 988), (1738, 1312), (1970, 1302), (2370, 1040), (2355, 1016)], 24), 12)
	louvres(side, 2440, 2560, 1050, 1120, 4, along_u=False)
	side.groove(path(z, y, [(-840, 760), (3440, 835)]), 6, 4)
	for v in (side,):
		v.fill(np.maximum(np.abs(y - 520) - 48, np.minimum(np.abs(z + 830) - 440, np.abs(z - 3470) - 580)), TRIM, 0.42, lift=10, edge=16)
	side.fill(box(z, y, -470, 640, 48, 17, 5), AMBER, 0.85, lift=4, edge=8)
	x, tz = top.v, top.u
	fx, fy = front.u, front.v
	d = box(fx, fy, 0, 700, 735, 82, 10)
	front.fill(d, BLACK, 0.3, lift=-9, edge=14); grille(front, box(fx, fy, 0, 700, 330, 76, 8), 22, frame=False)
	lamp(front, box(fx, fy, 545, 700, 180, 70, 10), [(630, 700, 58), (460, 700, 50)], rim=8); front.fill(np.maximum(np.abs(fx - 548) - 6, np.abs(fy - 700) - 70), BLACK, 0.4)
	front.fill(np.abs(fy - 520) - 48, TRIM, 0.42, lift=10, edge=16)
	lamp(front, box(fx, fy, 590, 420, 120, 34, 8), [], rim=5); front.fill(box(fx, fy, 650, 420, 56, 30, 6), AMBER, 0.85)
	grille(front, box(fx, fy, 0, 400, 380, 44, 10), 26)
	grille(front, box(fx, fy, 0, 300, 560, 26, 10), 26)
	plate(front, 0, 522, 200, 40)
	rx, ry = rear.u, rear.v
	rear.fill(box(rx, ry, 0, 790, 790, 84, 10), BLACK, 0.5, lift=-5, edge=10)
	tail_lamp(rear, box(rx, ry, 610, 790, 178, 78, 8), ribs=26); tail_lamp(rear, box(rx, ry, 720, 790, 66, 76, 8), AMBER, ribs=26)
	rear.fill(box(rx, ry, 460, 760, 30, 40, 6), (0.68, 0.68, 0.68), 0.88, lift=3, edge=8)
	tail_lamp(side, box(z, y, 3470, 790, 70, 76, 8), AMBER, ribs=26)
	plate(rear, 0, 790, 230, 54)
	rear.fill(np.abs(ry - 520) - 48, TRIM, 0.42, lift=10, edge=16)
	for cx in (380,):
		rear.fill(circle(rx, ry, cx, 290, 44), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, cx, 290, 33), BLACK, 0.2)
	# Livery: a two-step block along the lower half and a wedge on the hood
	edge = 640 + 0.03 * z
	side.color_with_accent(np.maximum(np.abs(y - edge) - 30, -420 - z)); side.color_with_accent(np.maximum(y - edge + 60, -0.6 * (y - 300) + 1560 - z))
	top.color_with_accent(np.maximum(np.abs(x) - 60 - 0.42 * (430 - tz).clip(0), tz - 430)); top.cut_accent(np.maximum(np.abs(np.abs(x) - 0.42 * (430 - tz)) - 14, tz - 430))
	number(side, "11", 1150, 812, 170)


def i20(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [500, 540, 1640, 1610], [-690, 320, 660], None, (0, 0), 920, [2420, 960, 60], margin=60)
	window(side, poly(z, y, [(600, 1036), (1080, 1362), (1570, 1398), (1584, 1050)], 26), 12)
	window(side, poly(z, y, [(1690, 1052), (1676, 1398), (2290, 1354), (2620, 1130), (2560, 1078)], 36), 12)
	side.groove(path(z, y, [(1650, 360), (2100, 360)] + bend([(2100, 360), (2180, 660), (2440, 900), (2480, 1060)])))
	side.groove(path(z, y, bend([(-300, 820), (900, 830), (2300, 880), (3150, 960)])), 8, 5)
	side.fill(y - 262, BLACK, 0.4, lift=8, edge=14)
	grille(side, poly(z, y, [(385, 560), (380, 760), (470, 780), (470, 590)], 14), 40, frame=False)
	tail_lamp(side, poly(z, y, [(2960, 850), (3010, 920), (3300, 930), (3300, 830)], 12))
	x, tz = top.v, top.u
	grille(top, poly(tz, x, [(-250, 260), (-230, 460), (-40, 480), (-50, 300)], 20), 36, frame=False)
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(470, 690), (520, 755), (900, 850), (900, 780), (720, 690)], 18), [(620, 728, 34), (720, 750, 32)], rim=7)
	d = poly(fx, fy, [(-440, 700), (440, 700), (560, 500), (470, 330), (-470, 330), (-560, 500)], 26)
	front.fill(d - 14, BLACK, 0.5, lift=4, edge=8); grille(front, d, 40, "mesh", frame=False)
	front.fill(poly(fx, fy, [(640, 600), (820, 640), (820, 400), (690, 360)], 20), BLACK, 0.4, lift=-12, edge=18)
	front.fill(fy - 262, BLACK, 0.4, lift=8, edge=14)
	rx, ry = rear.u, rear.v
	hatch(b, V, 1060, 1290, 600, 530)
	tail_lamp(rear, poly(rx, ry, [(500, 860), (560, 930), (900, 950), (900, 800), (700, 800)], 18)); tail_lamp(rear, box(rx, ry, 0, 878, 520, 11, 6))
	plate(rear, 0, 770, 215, 48)
	rear.fill(poly(rx, ry, [(-740, 230), (-650, 420), (650, 420), (740, 230)], 26), BLACK, 0.4, lift=-9, edge=16)
	rear.fill(circle(rx, ry, 0, 320, 52), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, 0, 320, 40), BLACK, 0.2)
	# Livery: shards that burst from the front wheel
	for a, w, c in ((0.62, 74, 330), (0.36, 60, 430), (0.14, 46, 500), (0.86, 30, 260)):
		reach = z - 420
		side.color_with_accent(np.maximum(np.maximum(np.abs(y - c - a * reach * 0.42) - w * np.clip(reach / 1500, 0, 1.25), 1400 + 0.5 * (y - 600) - z), z - 2560))
	top.color_with_accent(np.maximum(np.maximum(np.abs(np.abs(x) - 0.5 * (tz + 700)) - 60, tz - 330), -650 - tz)); two_tone(b, V)
	number(side, "45", 1090, 690, 300)


def mustang(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [780, 830, 2050, 2020], [-830, 580, 700], [3030, 3700, 640], (0, 0), 880, [2880, 930, 64], margin=62)
	window(side, poly(z, y, [(870, 1008), (1380, 1268), (1880, 1292), (1895, 1046)], 24), 11)
	window(side, poly(z, y, [(1990, 1050), (1975, 1288), (2190, 1268), (2560, 1090), (2500, 1070)], 26), 11)
	side.groove(path(z, y, bend([(500, 830), (1300, 850), (2300, 890), (2500, 940)])), 9, 6)
	side.groove(path(z, y, [(420, 330), (2280, 380)]), 9, 6)
	side.fill(y - 200, BLACK, 0.42, lift=8, edge=14)
	x, tz = top.v, top.u
	grille(top, poly(tz, x, [(-60, 230), (-40, 420), (150, 400), (130, 250)], 20), 40, frame=False)
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(500, 720), (520, 790), (880, 830), (890, 740), (780, 700)], 14), [(630, 752, 40), (740, 762, 36)], rim=8)
	d = poly(fx, fy, [(-470, 790), (470, 790), (520, 690), (430, 560), (-430, 560), (-520, 690)], 22)
	front.fill(d - 10, BLACK, 0.5, lift=3, edge=8); grille(front, d, 40, "mesh", frame=False)
	grille(front, poly(fx, fy, [(-520, 440), (520, 440), (460, 300), (-460, 300)], 26), 30)
	front.fill(poly(fx, fy, [(600, 520), (780, 540), (790, 400), (640, 380)], 26), BLACK, 0.35, lift=-12, edge=18)
	front.fill(fy - 200, BLACK, 0.42, lift=8, edge=14)
	plate(front, 0, 500, 200, 42)
	rx, ry = rear.u, rear.v
	rear.fill(box(rx, ry, 0, 860, 760, 110, 26), BLACK, 0.6, lift=-6, edge=12)
	for cx in (700, 580, 460): # Three upright bars a side
		tail_lamp(rear, poly(rx, ry, [(cx - 42, 768), (cx - 42, 945), (cx + 34, 955), (cx + 34, 768)], 12))
	painted(rear, circle(rx, ry, 0, 860, 82), 6, 10); rear.fill(np.abs(circle(rx, ry, 0, 860, 82)) - 6, CHROME, 1.0, lift=5, edge=6)
	plate(rear, 0, 600, 215, 52)
	rear.fill(poly(rx, ry, [(-700, 200), (-640, 400), (640, 400), (700, 200)], 30), BLACK, 0.4, lift=-9, edge=16)
	for cx in (520, 630):
		rear.fill(circle(rx, ry, cx, 300, 50), CHROME, 1.0, lift=8, edge=10); rear.fill(circle(rx, ry, cx, 300, 38), BLACK, 0.2)
	# Livery: twin stripes from nose to tail with thin edges, and a rocker stripe that ends in a hook
	top.color_with_accent(np.abs(np.abs(x) - 165) - 105); top.color_with_accent(np.abs(np.abs(x) - 300) - 9)
	hook = 300 + 540 * step(2300, 2560, z)
	side.color_with_accent(np.maximum(np.abs(y - hook) - 46 - 20 * step(2300, 2560, z), np.maximum(400 - z, z - 3400)))
	number(side, "67", 1320, 640, 310)


def corvette(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [800, 860, 2090, 2050], [-600, 610, 640], None, (0, 0), 0, [2950, 850, 60], margin=62)
	window(side, poly(z, y, [(930, 892), (1440, 1126), (1980, 1144), (1992, 928)], 26), 11)
	window(side, poly(z, y, [(2070, 930), (2062, 1140), (2230, 1118), (2660, 960), (2600, 946)], 24), 11)
	side.fill(poly(z, y, [(470, 780), (540, 790), (680, 560), (640, 480)], 16), BLACK, 0.35, lift=-14, edge=20) # Gill behind the wheel
	side.groove(path(z, y, bend([(640, 500), (1300, 520), (2200, 700)])), 9, 6)
	side.fill(y - 172, BLACK, 0.42, lift=8, edge=14)
	side.fill(box(z, y, -470, 470, 12, 60, 8), AMBER, 0.85, lift=4, edge=8)
	x, tz = top.v, top.u
	louvres(top, -10, 260, -190, 190, 6)
	lamp(top, poly(tz, x, [(-780, 540), (-790, 650), (-360, 850), (-330, 800), (-520, 640)], 18), [(-660, 650, 46)], rim=9)
	grille(top, poly(tz, x, [(2520, 660), (2500, 780), (2700, 800), (2720, 700)], 18), 36, frame=False) # Rear cooler intakes
	fx, fy = front.u, front.v
	d = poly(fx, fy, [(-560, 405), (560, 405), (620, 360), (470, 280), (-470, 280), (-620, 360)], 24)
	grille(front, d, 34, "mesh"); front.fill(np.maximum(np.abs(fy - 345) - 7, d + 8), CHROME, 0.9, lift=8, edge=7)
	front.fill(poly(fx, fy, [(680, 400), (800, 420), (800, 320), (710, 300)], 20), BLACK, 0.35, lift=-10, edge=16)
	front.fill(fy - 172, BLACK, 0.42, lift=8, edge=14)
	rx, ry = rear.u, rear.v
	for cx in (690, 480):
		d = poly(rx, ry, [(cx - 88, 730), (cx - 78, 820), (cx + 78, 830), (cx + 88, 740)], 26)
		rear.fill(d - 10, BLACK, 0.5, lift=-4, edge=8); tail_lamp(rear, d, (0.75, 0.02, 0.02))
	rear.fill(poly(rx, ry, [(-820, 160), (-800, 520), (-560, 560), (560, 560), (800, 520), (820, 160)], 30), BLACK, 0.4, lift=-6, edge=14)
	for cx in (62, 178): # Four pipes in the middle
		rear.fill(circle(rx, ry, cx, 300, 52), CHROME, 1.0, lift=10, edge=10); rear.fill(circle(rx, ry, cx, 300, 40), BLACK, 0.2)
	plate(rear, 0, 640, 205, 50)
	# Livery: a broad spear that follows the gill and widens over the hips
	c = 400 + 330 * step(700, 2900, z)
	side.color_with_accent(np.maximum(np.abs(y - c) - 14 - 105 * step(420, 2900, z), 380 - z)); side.color_with_accent(np.maximum(np.abs(y - c - 40 - 125 * step(420, 2900, z)) - 9, 380 - z))
	top.color_with_accent(np.maximum(np.abs(np.abs(x) - 300 - 0.12 * tz) - 36, tz - 620)); top.color_with_accent(np.maximum(np.abs(np.abs(x) - 380 - 0.12 * tz) - 11, tz - 620))
	number(side, "05", 1290, 660, 250)


def r35(b, V):
	side, top, front, rear = V["side"], V["top"], V["front"], V["rear"]
	z, y = side.u, side.v
	basics(b, V, [690, 730, 1990, 1960], [-800, 470, 690], [3060, 3560, 660], (0, 0), 0, [2820, 910, 62], margin=62)
	window(side, poly(z, y, [(780, 980), (1320, 1258), (1800, 1284), (1812, 1024)], 26), 11)
	window(side, poly(z, y, [(1910, 1028), (1896, 1282), (2170, 1254), (2560, 1092), (2700, 1058)], 18), 11)
	side.fill(box(z, y, 1870, 880, 70, 14, 8), BLACK, 0.5, lift=-6, edge=8)
	side.fill(poly(z, y, [(410, 640), (425, 800), (500, 810), (500, 600)], 14), BLACK, 0.35, lift=-14, edge=18)
	side.groove(path(z, y, bend([(500, 420), (1500, 400), (2250, 480)])), 9, 6)
	side.fill(y - 190, BLACK, 0.42, lift=8, edge=14)
	x, tz = top.v, top.u
	for d in (poly(tz, x, [(-190, 330), (-60, 380), (90, 420), (90, 300), (-60, 310)], 16),): # Ducts in the hood
		top.fill(d, BLACK, 0.3, lift=-12, edge=16)
	fx, fy = front.u, front.v
	lamp(front, poly(fx, fy, [(505, 585), (520, 735), (610, 815), (900, 880), (900, 765), (765, 725), (725, 580)], 18), [(615, 655, 56), (665, 752, 46)], rim=9)
	d = poly(fx, fy, [(-400, 600), (400, 600), (470, 300), (-470, 300)], 30)
	front.fill(d - 14, BLACK, 0.5, lift=4, edge=8); grille(front, d, 42, "mesh", frame=False)
	painted(front, np.maximum(poly(fx, fy, [(-420, 560), (0, 520), (420, 560), (420, 510), (0, 470), (-420, 510)], 10), d - 10), 10) # Bar across the mouth
	front.fill(poly(fx, fy, [(590, 480), (780, 500), (790, 300), (560, 280)], 30), BLACK, 0.35, lift=-14, edge=20)
	front.fill(fy - 190, BLACK, 0.42, lift=8, edge=14)
	plate(front, 0, 400, 200, 42)
	rx, ry = rear.u, rear.v
	for cx, r in ((690, 88), (470, 74)): # Four round lamps
		rear.fill(circle(rx, ry, cx, 840, r + 9), BLACK, 0.5, lift=-5, edge=8)
		tail_lamp(rear, np.abs(circle(rx, ry, cx, 840, r * 0.72)) - r * 0.26, (0.78, 0.02, 0.02)); rear.fill(circle(rx, ry, cx, 840, r * 0.4), (0.25, 0.01, 0.01), 0.9)
	plate(rear, 0, 620, 215, 54)
	rear.fill(poly(rx, ry, [(-820, 180), (-760, 430), (760, 430), (820, 180)], 34), BLACK, 0.4, lift=-9, edge=16)
	for cx in (520, 660):
		rear.fill(circle(rx, ry, cx, 330, 62), CHROME, 1.0, lift=10, edge=10); rear.fill(circle(rx, ry, cx, 330, 48), BLACK, 0.2)
	# Livery: slats that lean back, close together at the tail and wide apart at the door
	lean = z - 0.8 * (y - 300)
	pos, w = 3150.0, 74.0
	for k in range(9):
		side.color_with_accent(np.maximum(np.maximum(np.abs(lean - pos) - w, y - 930), 215 - y))
		pos -= 2 * w + 34; w *= 0.8
	top.color_with_accent(np.maximum(np.abs(x - 560 - 0.05 * tz) - 46, tz - 460))
	number(side, "83", 1240, 640, 310)


ALL = {
	"touring_fwd": ({
		"top_soft": 24, "flank": [[120, 30], [175, 8], [205, 34], [340, 44], [540, 22], [680, 2], [760, 0], [880, 22], [980, 44]], "nose_face": [[120, 0], [180, 4], [215, 40], [360, 22], [540, 30], [620, 80], [760, 160]],
		"tail_face": [[120, 130], [250, 70], [350, 14], [500, 0], [700, 24], [800, 34], [940, 16]],
		"corners": [90, 70], "round": [30, 20], "shoulder": 80, "roll": 3.8, "corner": 60, "flare_shape": [26, 200], "cowl": 40, "swells": [[20, 0, 190, -600, 260, 80]],
		"plate": [1060, 270, 580, 165]}, fwd),
	"tc_coupe": ({
		"top_soft": 26, "flank": [[110, 30], [170, 8], [200, 32], [330, 48], [520, 30], [660, 6], [740, 0], [860, 18], [960, 42]], "nose_face": [[110, 0], [165, 4], [200, 46], [330, 26], [470, 34], [560, 90], [660, 160]],
		"tail_face": [[110, 120], [240, 70], [340, 20], [480, 0], [640, 14], [860, 20], [950, 8]],
		"corners": [70, 80], "round": [32, 18], "shoulder": 90, "roll": 3.0, "corner": 72, "inset": 26, "flare_shape": [26, 210], "cowl": 60, "swells": [[24, 0, 180, -600, 20, 80]],
		"plate": [900, 240, 655, 125]}, coupe),
	"gt_911_gt3": ({
		"top_soft": 30, "flank": [[150, 40], [205, 12], [300, 30], [430, 22], [600, 4], [720, 0], [860, 22], [980, 46]], "nose_face": [[150, 10], [195, 6], [230, 40], [330, 16], [430, 0], [520, 30], [600, 90]],
		"tail_face": [[150, 130], [260, 60], [380, 8], [500, 0], [620, 16], [700, 40]],
		"corners": [100, 110], "round": [60, 60], "shoulder": 100, "roll": 3.2, "corner": 66, "flare_shape": [24, 190], "cowl": 40, "front_reach": 500, "rear_reach": 420,
		"plate": [985, 250, 540, 130]}, gt3),
	"rally_delta": ({
		"flank": [[235, 40], [280, 12], [400, 4], [600, 0], [790, 0], [815, 8], [960, 24]], "nose_face": [[235, 60], [285, 14], [400, 0], [520, 0], [560, 16], [800, 10], [830, 26]],
		"tail_face": [[235, 90], [300, 36], [420, 4], [540, 0], [575, 20], [850, 26], [1000, 34]],
		"corners": [36, 40], "round": [22, 26], "shoulder": 40, "roll": 6.0, "corner": 42, "flare_shape": [70, 70], "flare_scale": 1.4, "cowl": 16, "top_soft": 14,
		"plate": [1080, 270, 660, 160]}, delta),
	"rally_impreza": ({
		"flank": [[235, 50], [285, 16], [400, 6], [600, 0], [780, 0], [900, 14], [1040, 36]], "nose_face": [[235, 70], [285, 18], [400, 0], [570, 0], [600, 18], [700, 34], [790, 70]],
		"tail_face": [[235, 90], [300, 36], [420, 4], [620, 0], [655, 24], [850, 30], [1060, 30]],
		"corners": [80, 60], "round": [36, 28], "shoulder": 60, "roll": 4.6, "corner": 50, "flare_shape": [34, 130], "flare_scale": 1.25, "cowl": 20, "front_reach": 900,
		"solids": [(rounded(0, 965, 240, 245, 62, 200, 40), 60)],
		"plate": [1000, 270, 690, 165]}, impreza),
	"rally_quattro": ({
		"flank": [[235, 40], [280, 12], [400, 4], [600, 0], [760, 0], [785, 9], [960, 26]], "nose_face": [[235, 70], [285, 20], [400, 10], [460, 10], [480, -6], [560, -6], [585, 20], [780, 8], [830, 24]],
		"tail_face": [[235, 90], [300, 40], [450, 20], [475, 0], [560, 0], [585, 26], [880, 10], [1000, 10]],
		"corners": [30, 36], "round": [20, 24], "shoulder": 36, "roll": 7.0, "corner": 40, "flare_shape": [44, 80], "flare_scale": 1.5, "cowl": 14, "top_soft": 14,
		"plate": [1150, 190, 812, 95]}, quattro),
	"rally_i20": ({
		"flank": [[220, 30], [262, 6], [380, 14], [560, 10], [760, 0], [840, 2], [960, 18], [1060, 36]], "nose_face": [[220, 20], [262, 6], [300, 16], [500, 0], [700, 26], [800, 70], [900, 120]],
		"tail_face": [[220, 80], [300, 30], [430, 4], [640, 0], [840, 30], [900, 14], [1000, 40]],
		"corners": [90, 80], "round": [32, 30], "shoulder": 70, "roll": 4.0, "corner": 50, "flare_shape": [50, 130], "flare_scale": 1.7, "cowl": 20, "front_reach": 500, "rear_reach": 420,
		"plate": [1090, 270, 690, 165]}, i20),
	"gt_mustang": ({
		"flank": [[160, 30], [205, 6], [330, 16], [480, 14], [700, 0], [840, 0], [900, 12], [1040, 36]], "nose_face": [[160, 40], [205, 4], [330, 0], [470, 6], [560, 30], [700, 16], [800, 20], [850, 50]],
		"tail_face": [[160, 90], [240, 40], [420, 4], [600, 6], [740, 30], [950, 14], [1060, 20]],
		"corners": [70, 60], "round": [30, 26], "shoulder": 66, "roll": 4.4, "corner": 56, "flare_shape": [24, 180], "cowl": 26, "front_reach": 340,
		"swells": [[18, 0, 330, -700, 560, 60]],
		"plate": [1320, 290, 640, 170]}, mustang),
	"gt_corvette": ({
		"top_soft": 28, "flank": [[130, 30], [178, 6], [300, 22], [460, 30], [620, 10], [760, 0], [860, 12], [960, 40]], "nose_face": [[130, 20], [178, 0], [260, 10], [340, 4], [420, 0], [480, 40], [580, 110]],
		"tail_face": [[130, 80], [240, 36], [420, 8], [560, 4], [620, 14], [760, 10], [880, 0], [940, 16]],
		"corners": [90, 50], "round": [40, 22], "shoulder": 84, "roll": 3.8, "corner": 62, "flare_shape": [26, 210], "cowl": 30, "front_reach": 380,
		"plate": [1290, 240, 660, 140]}, corvette),
	"gt_r35": ({
		"flank": [[150, 30], [195, 6], [320, 18], [480, 18], [660, 4], [800, 0], [900, 12], [1030, 36]], "nose_face": [[150, 30], [195, 0], [320, 6], [480, 0], [600, 20], [720, 46], [800, 90]],
		"tail_face": [[150, 80], [240, 30], [430, 0], [620, 4], [720, 20], [900, 16], [1040, 6]],
		"corners": [80, 44], "round": [34, 22], "shoulder": 66, "roll": 4.2, "corner": 52, "flare_shape": [24, 190], "cowl": 26, "front_reach": 440,
		"plate": [1240, 290, 640, 170]}, r35),
}
