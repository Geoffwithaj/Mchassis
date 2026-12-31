class_name BodySpecs
extends RefCounted

## Body shell shapes in real-car millimetres: Z behind the front axle, Y above ground, X from the centreline.
##   top      centreline silhouette [Z, Y]          belt   shoulder line [Z, Y]
##   width    half width in plan view [Z, X]        tumble how fast the cabin narrows with height
##   bow      [nose, tail, windscreen] curvature seen from above
##   round    [nose, tail] edge radius              scale  real mm per model mm (the wheelbase is stretched to fit)
##   fits_mm  chassis wheelbase the RC body is sold for
##   parts    pieces standing proud of the shell, see BodyBuilder._add_parts()
##   open     roadster screen [z base, z top, y base, y top]
## tools/car_bake turns these numbers, with finer ones of its own, into the files in src/car/baked. Bake a body again after changing them.

const ALL := {
	"mini_cooper": {"wheelbase": 2036.0, "fits_mm": 210.0, "scale": 9.7, "sill": 190.0, "tumble": 0.26, "inset": 22.0, "crown": 26.0, "corner": 60.0, "bow": [70.0, 60.0, 50.0], "round": [70.0, 80.0],
		"flare": 0.0055, "top": [[-530, 790], [-420, 825], [330, 925], [650, 1290], [1000, 1346], [1800, 1325], [2060, 1280], [2310, 925], [2440, 890], [2516, 850]],
		"belt": [[-530, 720], [-400, 755], [330, 850], [2300, 865], [2516, 780]], "width": [[-530, 610], [-380, 675], [0, 700], [1900, 705], [2300, 680], [2516, 600]], "front_glass": [350, 650],
		"rear_glass": [2290, 2070], "name": "Classic Mini", "rim": "minilite", "parts": [["mirrors", 620, 930, "chrome"]]},
	"honda_crx": {"wheelbase": 2300.0, "fits_mm": 225.0, "scale": 10.3, "sill": 165.0, "tumble": 0.36, "inset": 20.0, "crown": 26.0, "corner": 55.0, "bow": [110.0, 60.0, 90.0], "round": [60.0, 45.0],
		"flare": 0.0035, "top": [[-830, 665], [-740, 705], [430, 905], [1080, 1235], [1380, 1270], [1850, 1240], [2760, 985], [2900, 965], [2945, 955]],
		"belt": [[-830, 600], [-700, 640], [430, 830], [1500, 865], [2760, 890], [2945, 880]], "width": [[-830, 720], [-600, 800], [0, 832], [2300, 837], [2700, 815], [2945, 765]],
		"front_glass": [455, 1075], "rear_glass": [2740, 1900], "name": "Honda CR-X", "rim": "tri", "parts": [["mirrors", 760, 930, "paint"]]},
	"mazda_miata": {"wheelbase": 2266.0, "fits_mm": 225.0, "scale": 10.2, "sill": 165.0, "tumble": 0.5, "inset": 0.0, "crown": 34.0, "corner": 70.0, "bow": [240.0, 200.0, 0.0], "round": [130.0, 130.0],
		"flare": 0.0035, "top": [[-835, 640], [-700, 690], [-300, 765], [560, 885], [700, 890], [1850, 895], [2300, 900], [2900, 850], [3136, 770]],
		"belt": [[-835, 540], [-600, 640], [560, 815], [1500, 815], [2300, 830], [2900, 770], [3136, 660]],
		"width": [[-835, 640], [-600, 760], [0, 832], [1000, 812], [2266, 837], [2700, 800], [3136, 660]], "front_glass": [0, 0], "rear_glass": [0, 0], "name": "Mazda Eunos Roadster / Miata",
		"rim": "seven", "open": [620, 940, 850, 1185], "parts": [["mirrors", 800, 920, "paint"]]},
	"vw_golf": {"wheelbase": 2475.0, "fits_mm": 239.0, "scale": 10.5, "sill": 170.0, "tumble": 0.27, "inset": 24.0, "crown": 26.0, "corner": 55.0, "bow": [55.0, 55.0, 60.0], "round": [45.0, 60.0],
		"flare": 0.004, "top": [[-830, 810], [-770, 835], [330, 955], [860, 1345], [1300, 1405], [2450, 1385], [2760, 1340], [3040, 965], [3110, 935], [3155, 915]],
		"belt": [[-830, 750], [-700, 775], [330, 880], [2800, 915], [3155, 850]], "width": [[-830, 770], [-650, 808], [0, 830], [2475, 832], [2900, 812], [3155, 770]], "front_glass": [350, 860],
		"rear_glass": [3025, 2770], "name": "VW Golf GTI Mk2", "rim": "mesh", "parts": [["mirrors", 720, 990, "trim"], ["blade", 2800, 1352, 540, 130, 10, "trim"]]},
	"ford_rs200": {"wheelbase": 2530.0, "fits_mm": 225.0, "scale": 11.0, "sill": 160.0, "tumble": 0.38, "inset": 50.0, "crown": 30.0, "corner": 60.0, "bow": [170.0, 70.0, 130.0], "round": [90.0, 55.0],
		"flare": 0.006, "top": [[-780, 640], [-660, 700], [180, 890], [760, 1270], [1050, 1321], [1500, 1305], [1750, 1255], [2420, 1040], [3100, 1000], [3210, 985]],
		"belt": [[-780, 550], [-560, 630], [180, 815], [1300, 885], [2400, 930], [3210, 900]], "width": [[-780, 690], [-560, 800], [0, 850], [1100, 815], [2530, 855], [3210, 800]],
		"front_glass": [200, 755], "rear_glass": [2350, 1790], "name": "Ford RS200", "rim": "cross",
		"parts": [["mirrors", 640, 960, "trim"], ["lamp", 330, 765, -700, 100, "trim"], ["lamp", 115, 765, -700, 100, "trim"]]},
	"touring_fwd": {"wheelbase": 2650.0, "fits_mm": 257.0, "scale": 10.3, "sill": 120.0, "tumble": 0.42, "inset": 24.0, "crown": 30.0, "corner": 65.0, "bow": [190.0, 110.0, 130.0], "round": [80.0, 70.0],
		"flare": 0.005, "top": [[-880, 690], [-740, 750], [330, 930], [1120, 1300], [1500, 1340], [2300, 1310], [2750, 1235], [3230, 985], [3330, 960], [3380, 930]],
		"belt": [[-880, 610], [-650, 690], [330, 860], [2700, 950], [3380, 860]], "width": [[-880, 760], [-600, 880], [0, 940], [2650, 945], [3000, 915], [3380, 800]], "front_glass": [350, 1110],
		"rear_glass": [3200, 2790], "name": "1:10 FWD Touring Hatch", "rim": "ten",
		"parts": [["mirrors", 780, 960, "trim"], ["blade", 3290, 1240, 830, 240, 9, "trim"], ["ends", 830, 1230, 3290, 2, 20, 28, "accent"], ["ends", 420, 1100, 3270, 3, 28, 12, "trim"]]}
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
		_expanded[id] = spec
	return _expanded[id]


static func _expand(c: Dictionary) -> Dictionary:
	if c.has("like"):
		return c.merged(ALL[c["like"]]).merged({"fits_mm": float(c["fits"])}, true)
	var spec := {
		"sill": 180.0, "tumble": 0.3, "inset": 22.0, "crown": 28.0, "corner": 58.0, "bow": [90, 60, 80], "round": [60.0, 60.0],
		"flare": 0.0045, "front_glass": [0, 0], "rear_glass": [0, 0], "parts": []
	}
	spec.merge(c, true)
	var top: Array = c["top"]
	var wb: float = c["wb"]
	var nose: float = top[0][0]
	var tail: float = top[-1][0]
	spec["wheelbase"] = wb
	spec["fits_mm"] = float(c["fits"])
	spec["scale"] = wb / float(c["fits"])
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
	spec["belt"] = c.get("belt", belt)
	return spec


## Height of a [z, y] curve at z.
static func height(pts: Array, z: float) -> float:
	if z <= pts[0][0]:
		return pts[0][1]
	for i in range(1, pts.size()):
		if z <= pts[i][0]:
			return lerp(float(pts[i - 1][1]), float(pts[i][1]), (z - pts[i - 1][0]) / float(pts[i][0] - pts[i - 1][0]))
	return pts[-1][1]
