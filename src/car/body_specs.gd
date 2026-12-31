class_name BodySpecs
extends RefCounted

## Body shell shapes in real-car millimetres: Z behind the front axle, Y above ground, X from the centreline.
##   top      centreline silhouette [Z, Y]          belt   shoulder line [Z, Y]
##   width    half width in plan view [Z, X]        tumble how fast the cabin narrows with height
##   bow      [nose, tail, windscreen] curvature seen from above
##   round    [nose, tail] edge radius              scale  real mm per model mm (the wheelbase is stretched to fit)
##   fits_mm  chassis wheelbase the RC body is sold for
##   parts    pieces standing proud of the shell, see BodyBuilder._add_parts()
##   A body with files in src/car/baked is drawn from those instead: tools/car_bake makes them from these numbers
##   decals   [face, x or z, y or z, half w, half h, corner radius, kind, outline width]

const FRONT := 0
const REAR := 1
const TOP := 2
const SIDE := 3

const BLACK := 0
const LAMP := 1
const CHROME := 2
const AMBER := 3
const TAIL := 4
const ACCENT := 5
const WHITE := 6
const GLASS := 7
const RED := 8
const GAP := 9
const GRILLE := 10

const ALL := {
	"mini_cooper": {
		"wheelbase": 2036.0, "fits_mm": 210.0, "scale": 9.7, "sill": 190.0, "tumble": 0.26, "inset": 22.0, "crown": 26.0, "corner": 60.0,
		"bow": [70.0, 60.0, 50.0], "round": [70.0, 80.0], "flare": 0.0055, "arch_trim": 0.0035,
		"top": [[-530, 790], [-420, 825], [330, 925], [650, 1290], [1000, 1346], [1800, 1325], [2060, 1280], [2310, 925], [2440, 890], [2516, 850]],
		"belt": [[-530, 720], [-400, 755], [330, 850], [2300, 865], [2516, 780]],
		"width": [[-530, 610], [-380, 675], [0, 700], [1900, 705], [2300, 680], [2516, 600]],
		"window_a": [[600, 915], [800, 1225], [1255, 1240], [1255, 915]],
		"window_b": [[1330, 915], [1330, 1240], [1900, 1225], [2090, 915]],
		"front_glass": [350, 650], "rear_glass": [2290, 2070],
		"stripes": [90, 190, -520, 335], "roof_zone": [655, 2065],
		"lines": [[540, 260, 540, 900], [1290, 260, 1290, 890], [540, 260, 1290, 260]],
		"decals": [
			[FRONT, 0, 600, 365, 118, 85, CHROME, 0], [FRONT, 0, 600, 345, 98, 70, GRILLE, 0],
			[FRONT, 490, 690, 104, 104, 104, CHROME, 0], [FRONT, 490, 690, 88, 88, 88, LAMP, 0],
			[FRONT, 495, 505, 40, 40, 40, AMBER, 0],
			[FRONT, 0, 400, 600, 36, 30, CHROME, 0],
			[REAR, 0, 400, 600, 36, 30, CHROME, 0], [REAR, 0, 690, 390, 175, 60, GAP, 3],
			[REAR, 520, 650, 50, 100, 25, TAIL, 0], [REAR, 520, 725, 50, 28, 20, AMBER, 0],
			[REAR, 0, 610, 210, 52, 8, WHITE, 0], [REAR, 0, 800, 60, 12, 10, CHROME, 0],
			[SIDE, 1190, 790, 45, 9, 9, CHROME, 0], [TOP, 0, -100, 560, 400, 60, GAP, 3]
		],
		"name": "Classic Mini", "rim": "minilite", "parts": [["mirrors", 620, 930, "chrome"]]
	},
	"honda_crx": {
		"wheelbase": 2300.0, "fits_mm": 225.0, "scale": 10.3, "sill": 165.0, "tumble": 0.36, "inset": 20.0, "crown": 26.0, "corner": 55.0,
		"bow": [110.0, 60.0, 90.0], "round": [60.0, 45.0], "flare": 0.0035, "arch_trim": 0.0,
		"top": [[-830, 665], [-740, 705], [430, 905], [1080, 1235], [1380, 1270], [1850, 1240], [2760, 985], [2900, 965], [2945, 955]],
		"belt": [[-830, 600], [-700, 640], [430, 830], [1500, 865], [2760, 890], [2945, 880]],
		"width": [[-830, 720], [-600, 800], [0, 832], [2300, 837], [2700, 815], [2945, 765]],
		"window_a": [[640, 905], [1105, 1165], [1470, 1192], [1470, 912]],
		"window_b": [[1545, 914], [1545, 1190], [1830, 1165], [2300, 1010], [2230, 925]],
		"front_glass": [455, 1075], "rear_glass": [2740, 1900],
		"stripes": [0, 0, 0, 0], "roof_zone": [0, 0], "side_band": [300, 345, -760, 2880],
		"lines": [[560, 300, 560, 880], [1510, 300, 1510, 900], [560, 300, 1510, 300], [-760, 520, -330, 520], [2640, 520, 2900, 520]],
		"decals": [
			[FRONT, 0, 625, 640, 60, 20, BLACK, 0], [FRONT, 540, 625, 165, 46, 14, LAMP, 0], [FRONT, 0, 625, 60, 16, 14, CHROME, 0],
			[FRONT, 0, 500, 720, 3, 2, GAP, 0], [FRONT, 580, 425, 105, 24, 10, AMBER, 0], [FRONT, 0, 330, 430, 55, 20, BLACK, 0],
			[REAR, 0, 885, 560, 42, 14, GLASS, 0], [REAR, 0, 730, 690, 80, 16, BLACK, 0],
			[REAR, 520, 730, 165, 66, 12, TAIL, 0], [REAR, 415, 730, 45, 66, 8, WHITE, 0], [REAR, 620, 700, 62, 30, 8, AMBER, 0],
			[REAR, 0, 725, 210, 52, 8, WHITE, 0], [REAR, 0, 590, 720, 3, 2, GAP, 0],
			[TOP, 0, -140, 640, 570, 60, GAP, 3], [SIDE, 1410, 800, 55, 16, 8, BLACK, 0], [TOP, 0, 1290, 300, 160, 40, GAP, 3]
		],
		"name": "Honda CR-X", "rim": "tri", "parts": [["mirrors", 760, 930, "paint"]]
	},
	"mazda_miata": {
		"wheelbase": 2266.0, "fits_mm": 225.0, "scale": 10.2, "sill": 165.0, "tumble": 0.5, "inset": 0.0, "crown": 34.0, "corner": 70.0,
		"bow": [240.0, 200.0, 0.0], "round": [130.0, 130.0], "flare": 0.0035, "arch_trim": 0.0,
		"top": [[-835, 640], [-700, 690], [-300, 765], [560, 885], [700, 890], [1850, 895], [2300, 900], [2900, 850], [3136, 770]],
		"belt": [[-835, 540], [-600, 640], [560, 815], [1500, 815], [2300, 830], [2900, 770], [3136, 660]],
		"width": [[-835, 640], [-600, 760], [0, 832], [1000, 812], [2266, 837], [2700, 800], [3136, 660]],
		"window_a": [], "window_b": [], "front_glass": [0, 0], "rear_glass": [0, 0],
		"stripes": [60, 190, -800, 3100], "roof_zone": [0, 0],
		"lines": [[620, 290, 620, 800], [1560, 290, 1560, 800], [620, 290, 1560, 290]],
		"decals": [
			[FRONT, 0, 355, 330, 62, 60, BLACK, 0], [FRONT, 545, 480, 105, 27, 26, WHITE, 0], [FRONT, 610, 480, 45, 27, 26, AMBER, 0],
			[REAR, 505, 640, 135, 58, 56, TAIL, 0], [REAR, 425, 640, 40, 40, 38, WHITE, 0], [REAR, 580, 640, 34, 40, 34, AMBER, 0],
			[REAR, 0, 590, 230, 62, 25, BLACK, 0], [REAR, 0, 590, 205, 50, 8, WHITE, 0],
			[TOP, 530, -490, 135, 115, 30, GAP, 3],
			[TOP, 0, 50, 430, 500, 80, GAP, 3], [TOP, 0, 2480, 500, 320, 80, GAP, 3], [SIDE, 1440, 745, 50, 13, 12, BLACK, 0]
		],
		"name": "Mazda Eunos Roadster / Miata", "rim": "seven", "open": [620, 940, 850, 1185], "parts": [["mirrors", 800, 920, "paint"]]
	},
	"vw_golf": {
		"wheelbase": 2475.0, "fits_mm": 239.0, "scale": 10.5, "sill": 170.0, "tumble": 0.27, "inset": 24.0, "crown": 26.0, "corner": 55.0,
		"bow": [55.0, 55.0, 60.0], "round": [45.0, 60.0], "flare": 0.004, "arch_trim": 0.0028,
		"top": [[-830, 810], [-770, 835], [330, 955], [860, 1345], [1300, 1405], [2450, 1385], [2760, 1340], [3040, 965], [3110, 935], [3155, 915]],
		"belt": [[-830, 750], [-700, 775], [330, 880], [2800, 915], [3155, 850]],
		"width": [[-830, 770], [-650, 808], [0, 830], [2475, 832], [2900, 812], [3155, 770]],
		"window_a": [[610, 945], [915, 1290], [1500, 1320], [1500, 950]],
		"window_b": [[1590, 952], [1590, 1320], [2290, 1308], [2470, 960]],
		"front_glass": [350, 860], "rear_glass": [3025, 2770],
		"stripes": [0, 0, 0, 0], "roof_zone": [0, 0], "side_band": [0, 0, 0, 0],
		"lines": [[560, 260, 560, 920], [1545, 260, 1545, 930], [560, 260, 1545, 260]],
		"decals": [
			[FRONT, 0, 690, 725, 88, 14, BLACK, 0], [FRONT, 0, 690, 712, 76, 10, GRILLE, 0], [FRONT, 0, 690, 720, 82, 10, RED, 5],
			[FRONT, 595, 690, 82, 82, 82, CHROME, 0], [FRONT, 595, 690, 74, 74, 74, LAMP, 0],
			[FRONT, 400, 690, 62, 62, 62, CHROME, 0], [FRONT, 400, 690, 55, 55, 55, LAMP, 0], [FRONT, 0, 690, 52, 52, 52, CHROME, 7],
			[FRONT, 0, 455, 900, 90, 10, BLACK, 0], [FRONT, 560, 470, 95, 26, 8, AMBER, 0], [FRONT, 0, 505, 900, 6, 2, RED, 0],
			[REAR, 0, 455, 900, 95, 10, BLACK, 0], [REAR, 0, 505, 900, 6, 2, RED, 0],
			[REAR, 615, 735, 120, 92, 14, TAIL, 0], [REAR, 615, 790, 120, 32, 10, AMBER, 0], [REAR, 535, 700, 38, 40, 6, WHITE, 0],
			[REAR, 0, 700, 215, 52, 8, WHITE, 0], [REAR, 0, 830, 45, 45, 45, CHROME, 7],
			[SIDE, 1237, 455, 2100, 46, 6, BLACK, 0], [SIDE, 1237, 505, 2100, 6, 2, RED, 0],
			[SIDE, 1460, 850, 55, 14, 8, BLACK, 0], [TOP, 0, -230, 620, 530, 40, GAP, 3]
		],
		"name": "VW Golf GTI Mk2", "rim": "mesh", "parts": [["mirrors", 720, 990, "trim"], ["blade", 2800, 1352, 540, 130, 10, "trim"]]
	},
	"ford_rs200": {
		"wheelbase": 2530.0, "fits_mm": 225.0, "scale": 11.0, "sill": 160.0, "tumble": 0.38, "inset": 50.0, "crown": 30.0, "corner": 60.0,
		"bow": [170.0, 70.0, 130.0], "round": [90.0, 55.0], "flare": 0.006, "arch_trim": 0.0,
		"top": [[-780, 640], [-660, 700], [180, 890], [760, 1270], [1050, 1321], [1500, 1305], [1750, 1255], [2420, 1040], [3100, 1000], [3210, 985]],
		"belt": [[-780, 550], [-560, 630], [180, 815], [1300, 885], [2400, 930], [3210, 900]],
		"width": [[-780, 690], [-560, 800], [0, 850], [1100, 815], [2530, 855], [3210, 800]],
		"window_a": [[420, 925], [800, 1200], [1290, 1235], [1400, 935]],
		"window_b": [[1475, 940], [1370, 1232], [1520, 1215], [1880, 1050], [1880, 960]],
		"front_glass": [200, 755], "rear_glass": [2350, 1790],
		"stripes": [-20, 260, -760, 180], "roof_zone": [0, 0], "side_band": [420, 600, -700, 3150],
		"lines": [[380, 300, 330, 850], [1430, 300, 1450, 900], [380, 300, 1430, 300], [1950, 300, 1950, 900]],
		"decals": [
			[FRONT, 520, 590, 140, 74, 45, BLACK, 0], [FRONT, 520, 590, 126, 60, 36, LAMP, 0],
			[FRONT, 0, 590, 300, 40, 20, BLACK, 0], [FRONT, 0, 350, 460, 72, 25, GRILLE, 0], [FRONT, 590, 400, 80, 26, 12, AMBER, 0],
			[TOP, 280, -200, 170, 110, 20, GRILLE, 0], [TOP, 0, -170, 640, 480, 60, GAP, 3],
			[SIDE, 1800, 770, 95, 100, 20, GRILLE, 0], [SIDE, 1370, 790, 50, 14, 8, BLACK, 0],
			[REAR, 0, 740, 720, 95, 20, BLACK, 0], [REAR, 580, 740, 115, 72, 12, TAIL, 0], [REAR, 430, 740, 30, 72, 8, AMBER, 0],
			[REAR, 0, 740, 215, 54, 8, WHITE, 0], [REAR, 0, 340, 560, 90, 20, GRILLE, 0],
			[TOP, 0, 2790, 460, 210, 30, GRILLE, 0]
		],
		"name": "Ford RS200", "rim": "cross", "parts": [["mirrors", 640, 960, "trim"],
			["wedge", 300, 1290, 1230, 270, 1395, 1290, 230, 1190, 1840, "paint"], ["ends", 0, 1352, 1262, 45, 5.7, 1.5, "trim"],
			["blade", 3080, 1210, 770, 250, 9, "paint"], ["ends", 740, 1100, 3070, 3.5, 26, 26, "paint"],
			["lamp", 330, 765, -700, 100, "trim"], ["lamp", 115, 765, -700, 100, "trim"]]
	},
	"touring_fwd": {
		"wheelbase": 2650.0, "fits_mm": 257.0, "scale": 10.3, "sill": 120.0, "tumble": 0.42, "inset": 24.0, "crown": 30.0, "corner": 65.0,
		"bow": [190.0, 110.0, 130.0], "round": [80.0, 70.0], "flare": 0.005, "arch_trim": 0.0,
		"top": [[-880, 690], [-740, 750], [330, 930], [1120, 1300], [1500, 1340], [2300, 1310], [2750, 1235], [3230, 985], [3330, 960], [3380, 930]],
		"belt": [[-880, 610], [-650, 690], [330, 860], [2700, 950], [3380, 860]],
		"width": [[-880, 760], [-600, 880], [0, 940], [2650, 945], [3000, 915], [3380, 800]],
		"window_a": [[640, 940], [1130, 1225], [1600, 1255], [1640, 965]],
		"window_b": [[1720, 968], [1690, 1255], [2250, 1235], [2650, 1090], [2600, 1000]],
		"front_glass": [350, 1110], "rear_glass": [3200, 2790],
		"stripes": [40, 170, -860, 3350], "roof_zone": [0, 0], "side_band": [250, 330, -760, 3280],
		"lines": [[590, 260, 590, 910], [1680, 260, 1680, 940], [590, 260, 1680, 260], [2400, 420, 2400, 950]],
		"decals": [
			[FRONT, 560, 655, 180, 40, 28, LAMP, 0], [FRONT, 0, 610, 330, 40, 25, BLACK, 0], [FRONT, 0, 330, 620, 130, 50, GRILLE, 0],
			[REAR, 590, 800, 170, 48, 26, TAIL, 0], [REAR, 0, 280, 620, 100, 30, BLACK, 0], [REAR, 0, 640, 215, 54, 8, WHITE, 0],
			[TOP, 0, -230, 640, 560, 80, GAP, 3]
		],
		"name": "1:10 FWD Touring Hatch", "rim": "ten", "parts": [["mirrors", 780, 960, "trim"], ["blade", 3290, 1240, 830, 240, 9, "trim"],
			["ends", 830, 1230, 3290, 2, 20, 28, "accent"], ["ends", 420, 1100, 3270, 3, 28, 12, "trim"]]
	}
}


static var _expanded: Dictionary = {}


## Every body id, shortest wheelbase first, then by name.
static func get_ids() -> Array:
	var ids: Array = ALL.keys() + BodyCatalog.ALL.keys() + TouringBodies.ALL.keys() + RallyBodies.ALL.keys() + FormulaBody.ALL.keys()
	ids.sort_custom(func(a, b):
		if get_fit_mm(a) != get_fit_mm(b):
			return get_fit_mm(a) < get_fit_mm(b)
		return get_display_name(a) < get_display_name(b))
	return ids


static func has(id: String) -> bool:
	return ALL.has(id) or not _get_compact(id).is_empty()


## Entry of a body kept outside this file, or an empty dictionary.
static func _get_compact(id: String) -> Dictionary:
	for catalog in [BodyCatalog.ALL, TouringBodies.ALL, RallyBodies.ALL, FormulaBody.ALL]:
		if catalog.has(id):
			return catalog[id]
	return {}


## "mini", "fwd_touring", "touring", "gt", "rally" or "formula".
static func get_kind(id: String) -> String:
	return "fwd_touring" if id == "touring_fwd" else str(_get_compact(id).get("kind", "mini"))


static func get_display_name(id: String) -> String:
	return ALL[id]["name"] if ALL.has(id) else _get_compact(id)["name"]


## Chassis wheelbase in mm the body is made for.
static func get_fit_mm(id: String) -> float:
	return ALL[id]["fits_mm"] if ALL.has(id) else float(_get_compact(id)["fits"])


static func get_spec(id: String) -> Dictionary:
	if FormulaBody.ALL.has(id):
		return FormulaBody.ALL[id]
	if not _expanded.has(id):
		var spec: Dictionary = ALL[id].duplicate() if ALL.has(id) else _expand(_get_compact(id))
		if spec.has("open"): # Cockpit opening
			spec["decals"] = spec["decals"] + [[TOP, 0, float(spec["open"][0]) + 650.0, 560, 520, 150, BLACK, 0]]
		_expanded[id] = spec
	return _expanded[id]


static func _expand(c: Dictionary) -> Dictionary:
	if c.has("like"):
		return c.merged(ALL[c["like"]]).merged({"fits_mm": float(c["fits"])}, true)
	var spec := {
		"sill": 180.0, "tumble": 0.3, "inset": 22.0, "crown": 28.0, "corner": 58.0, "bow": [90, 60, 80], "round": [60.0, 60.0],
		"flare": 0.0045, "arch_trim": 0.0, "stripes": [0, 0, 0, 0], "roof_zone": [0, 0], "side_band": [0, 0, 0, 0],
		"window_a": [], "window_b": [], "front_glass": [0, 0], "rear_glass": [0, 0], "parts": []
	}
	spec.merge(c, true)
	var top: Array = c["top"]
	var wb: float = c["wb"]
	var nose: float = top[0][0]
	var tail: float = top[-1][0]
	spec["wheelbase"] = wb
	spec["fits_mm"] = float(c["fits"])
	spec["scale"] = wb / float(c["fits"])
	if c.has("stripes"): # Stripes end at the edges of the nose and tail
		spec["stripes"] = [c["stripes"][0], c["stripes"][1], max(c["stripes"][2], nose + 25.0), min(c["stripes"][3], tail - 25.0)]
	spec["front_glass"] = c.get("fg", [0, 0])
	spec["rear_glass"] = c.get("rg", [0, 0])

	var w: Array = c["w"]
	spec["width"] = c["width"] if c.has("width") else [[nose, w[0]], [nose + 220.0, lerp(float(w[0]), float(w[1]), 0.72)], [0, w[1]], [wb, w[1]], [tail - 260.0, lerp(float(w[2]), float(w[1]), 0.75)], [tail, w[2]]]

	# The shoulder runs just below the hood and deck, straight along the cabin
	var cowl: float = c["fg"][0] if c.has("fg") else float(c["open"][0]) - 40.0
	var deck: float = c["rg"][0] if c.has("rg") else wb
	var belt: Array = [[nose, height(top, nose) - 70.0], [nose + 140.0, height(top, nose + 140.0) - 75.0]]
	belt.append([cowl, height(top, cowl) - 78.0])
	belt.append([deck, height(top, deck) - 55.0])
	if tail - deck > 200.0:
		belt.append([tail - 130.0, height(top, tail - 130.0) - 65.0])
	belt.append([tail, height(top, tail) - 65.0])
	belt = c.get("belt", belt)
	spec["belt"] = belt

	if c.has("glass_a"):
		spec["window_a"] = c["glass_a"]
	elif c.has("win"):
		var g: Array = c["win"]
		var low := func(z: float) -> Array: return [z, height(belt, z) + 34.0]
		var high := func(z: float) -> Array: return [z, height(top, z) - float(spec["crown"]) - 48.0]
		if g[2] > 0:
			spec["window_a"] = [low.call(g[0]), high.call(g[1]), high.call(g[2] - 38.0), low.call(g[2] - 38.0)]
			spec["window_b"] = [low.call(g[2] + 38.0), high.call(g[2] + 38.0), high.call(g[3]), low.call(g[4])]
		else:
			spec["window_a"] = [low.call(g[0]), high.call(g[1]), high.call(g[3]), low.call(g[4])]

	var sill: float = float(spec["sill"]) + 90.0
	var d: Array = c["door"]
	spec["lines"] = [[d[0], sill, d[0], height(belt, d[0]) + 15.0], [d[1], sill, d[1], height(belt, d[1]) + 15.0], [d[0], sill, d[1], sill]]
	if c.has("rear_door"): # Where a four-door's rear door ends
		var r: float = c["rear_door"]
		spec["lines"] += [[r, sill + 230.0, r, height(belt, r) + 15.0], [d[1], sill, r - 160.0, sill], [r - 160.0, sill, r, sill + 230.0]]

	var decals: Array = []
	for key in ["hood", "deck"]:
		if c.has(key):
			var h: Array = c[key]
			decals.append([TOP, 0, 0.5 * (h[0] + h[1]), h[2], 0.5 * (h[1] - h[0]), 60, GAP, 3])
	var bright: bool = c.get("chrome", false)
	if c.get("bumper", 0) > 0:
		for face in [FRONT, REAR]:
			decals.append([face, 0, c["bumper"], 900, 34 if bright else 52, 12, CHROME if bright else BLACK, 0])
	if c.has("grille"):
		var r: Array = c["grille"]
		if bright:
			decals.append([FRONT, r[0], r[1], r[2] + 12.0, r[3] + 12.0, 30, CHROME, 0])
		decals.append([FRONT, r[0], r[1], r[2], r[3], 20, GRILLE, 0])
	for l in c["lamps"]:
		var is_round: bool = l[2] == l[3]
		decals.append([FRONT, l[0], l[1], l[2] + 10.0, l[3] + 10.0, l[3] + 10.0 if is_round else 30.0, CHROME if is_round else BLACK, 0])
		decals.append([FRONT, l[0], l[1], l[2], l[3], l[3] if is_round else 24.0, LAMP, 0])
	for l in c["tails"]:
		var is_round: bool = l[2] == l[3]
		decals.append([REAR, l[0], l[1], l[2] + 8.0, l[3] + 8.0, l[3] + 8.0 if is_round else 20.0, BLACK, 0])
		decals.append([REAR, l[0], l[1], l[2], l[3], l[3] if is_round else 14.0, TAIL, 0])
		if l[2] > 100: # Wide lamps carry an indicator at the outer end
			decals.append([REAR, l[0] + l[2] * 0.72, l[1], l[2] * 0.28, l[3], 10, AMBER, 0])
	decals.append([REAR, 0, c["plate"], 205, 50, 8, WHITE, 0])
	decals.append([SIDE, d[1] - 95.0, height(belt, d[1]) - 45.0, 48, 11, 8, CHROME if bright else BLACK, 0])
	if c.has("rear_door"):
		decals.append([SIDE, c["rear_door"] - 95.0, height(belt, c["rear_door"]) - 45.0, 48, 11, 8, CHROME if bright else BLACK, 0])
	spec["decals"] = decals + c.get("extra", [])
	return spec


## Height of a [z, y] curve at z.
static func height(pts: Array, z: float) -> float:
	if z <= pts[0][0]:
		return pts[0][1]
	for i in range(1, pts.size()):
		if z <= pts[i][0]:
			return lerp(float(pts[i - 1][1]), float(pts[i][1]), (z - pts[i - 1][0]) / float(pts[i][0] - pts[i - 1][0]))
	return pts[-1][1]
