class_name ChassisConfig
extends RefCounted

## Holds all tunable Tamiya-style setup parameters, presets, and derived SI physics values.

# Real Tamiya Touring/M-Chassis Short Spring Rates (N/mm -> converted to N/m in getter)
const SPRING_RATES_N_PER_MM := {
	"black": 1.67,
	"red": 1.94,
	"gold": 2.04,
	"yellow": 2.43,
	"white": 2.63,
	"blue": 2.77
}

const SAUCE_MAX_GRIP_GAIN := 0.19  # Extra grip when the sauce works well

const CHASSIS_FILES: Array[String] = ["res://data/chassis_presets.json", "res://data/chassis_touring.json", "res://data/chassis_formula.json", "res://data/chassis_rally.json"]
## Removed cars whose saved setups move to the nearest car still in the sim, with the
## internal_gear_numerator they had so the overall gearing carries over (0 = keep the pinion).
const REPLACED_CHASSIS := {
	"m03": ["m05", 0.0], "m04": ["m06", 0.0],
	"a800mmx": ["a800r", 182.4], "t4": ["x4", 209.0], "mtc2r": ["mtc3", 209.0], "mi8": ["mi9", 154.5],
	"bd11": ["bd12", 209.0], "ms1": ["bd12", 209.0], "rs1": ["bd12", 172.0], "sp1": ["x4", 209.0],
	"sp2": ["x4", 209.0], "xq11": ["x4", 209.0], "xq10": ["x4", 182.4], "xq3s": ["x4", 209.0],
	"xq2s": ["x4", 180.5], "cero_ultra": ["x4", 212.8], "cero_sport": ["x4", 212.8], "s64": ["x4", 212.8],
	"tc8": ["x4", 174.8], "tc7_2": ["x4", 174.0], "trf421": ["x4", 214.6], "trf420x": ["x4", 214.6],
	"ta08": ["x4", 131.3], "a12f": ["x1", 80.0], "exotek_f1": ["x1", 80.0], "exotek_f1_cw": ["x1", 80.0],
	"rapide_evo3": ["x1", 80.0], "rapide_evo2": ["x1", 80.0], "trf103": ["f104", 93.0], "yr10f": ["x1", 80.0],
	"rsf1": ["x1", 80.0]
}

# Drag area and downforce area (m^2) by body kind. Minis and FWD cars were tuned first; the rest are estimates
const BODY_AERO := {
	"mini": [0.0115, 0.0045],
	"fwd_touring": [0.0115, 0.0045],
	"touring": [0.0115, 0.0160],
	"gt": [0.0125, 0.0080],
	"rally": [0.0130, 0.0050],
	"formula": [0.0130, 0.0120]
}

# ASSUMPTION: a pan car spring marked "C2.5" is 2.5 N/mm. C is the maker's own scale and nothing found confirms it
const SPRING_C_TO_N_PER_MM := 1.0
# Damping of one side tube: viscous drag of oil in a 0.1 mm gap around a 5 mm rod, 20 mm long. An estimate
const SIDE_TUBE_NS_PER_M_PER_CST := 0.00305
const PAN_SPRINGS := {
	"front": ["C2.0", "C2.3", "C2.5", "C2.7", "C3.0", "C3.3"],
	"rear": ["C1.7", "C1.8", "C2.0", "C2.3", "C2.5", "C2.6", "C2.8"], # Centre spring
	"side": ["C0.5", "C0.6", "C0.7", "C0.8", "C0.9", "C1.0"]
}

const SPRING_ORDER: Array[String] = ["black", "red", "gold", "yellow", "white", "blue"]

const SPRING_LABELS := {
	"black": "Black (1.67 N/mm - X-Soft)",
	"red": "Red (1.94 N/mm - Soft)",
	"gold": "Gold (2.04 N/mm - Med-Soft)",
	"yellow": "Yellow (2.43 N/mm - Med)",
	"white": "White (2.63 N/mm - Med-Hard)",
	"blue": "Blue (2.77 N/mm - Hard)"
}

# Loaded preset catalogs
var chassis_catalog: Dictionary = {}
var motor_catalog: Dictionary = {}
var tire_catalog: Dictionary = {}
var surface_catalog: Dictionary = {}
var class_catalog: Dictionary = {}
var pod_catalog: Dictionary = {}

# Active preset IDs
var class_id: String = "modern_mini"
var chassis_id: String = "m07"
var motor_id: String = "bl_21_5t"
var front_tire_id: String = "tamiya_60d_sgrip"
var rear_tire_id: String = "tamiya_60d_sgrip"
var surface_id: String = "crc_black_carpet"

# Active chassis properties
var chassis_name: String = "Tamiya M-07 Concept / R"
var drivetrain: String = "FWD"  # FWD, RWD, AWD
var is_formula: bool = false    # Open-wheel pan car: solid rear axle in a pod, narrow open body
var pod: Dictionary = {}        # Rear pod layout, from rear_pods.json; empty on cars with independent rear suspension
var length_mm: float = 0.0      # Bumper to bumper; 0 = in proportion to the wheelbase
var wheelbase_options_mm: Array = [225.0, 239.0]
var wheelbase_labels: Array = ["M (225mm)", "L (239mm)"]
var pinion_options: Array = [16, 18, 20, 22, 24]
var internal_gear_numerator: float = 115.56
var body_color: Color = Color(0.90, 0.20, 0.18)
var body_color_id: String = "rally_red"
var body_trim_color: String = "" # "#rrggbb", only with a custom body colour. "" picks one that stands out
var body_style: String = "vw_golf"

# Tunable geometry & mass (setup sheet)
var wheelbase_mm: float = 225.0
var track_width_mm: float = 138.0     # Tread: tire centre to tire centre
var track_width_rear_mm: float = 138.0
var overall_width_mm: float = 164.0   # Outside to outside
var mass_kg: float = 1.30
var front_weight_bias: float = 0.57
var cg_height_mm: float = 20.0
var roll_center_front_mm: float = 5.5
var roll_center_rear_mm: float = 6.5
var motion_ratio_front: float = 0.70
var motion_ratio_rear: float = 0.70
var inertia_scale: Vector3 = Vector3(0.92, 0.94, 0.95)

# Tunable suspension
var front_spring: String = "white"
var rear_spring: String = "yellow"    # Centre spring on a pan car
var side_spring: String = ""          # Pan cars with a link pod only
var shock_oil_front_cst: float = 450.0
var shock_oil_rear_cst: float = 400.0 # Centre shock on a pan car
var side_tube_cst: float = 0.0        # Pan cars with a link pod only
var ride_height_front_mm: float = 5.0
var ride_height_rear_mm: float = 5.2
var droop_front_mm: float = 2.0
var droop_rear_mm: float = 2.5
var camber_front_deg: float = -1.5
var camber_rear_deg: float = -2.0
var caster_deg: float = 0.0           # Only set for pan cars; leans the front tires into the corner as they steer
var toe_front_deg: float = -0.5       # negative = toe-out, positive = toe-in
var toe_rear_deg: float = 2.5         # positive = toe-in
var swaybar_front: float = 0.45       # 0.0 (none) to 1.0 (stiff)
var swaybar_rear: float = 0.30
var max_steer_deg: float = 30.0
var steering_throw: float = 1.0       # Share of max_steer_deg that full steering gives
var ackermann: float = 0.40
var camber_gain_deg_per_mm: float = 0.28

# Tunable drivetrain & electronics
var pinion_teeth: int = 20
var diff_oil_cst: float = 300000.0    # 1000..1000000+, >= 2000000 = Spool (the rear diff on 4WD cars)
var front_diff_oil_cst: float = 2500000.0 # 4WD only
var front_diff_spool: bool = true         # 4WD only
var diff_spool: bool = false
var diff_preload_nm: float = 0.025
var esc_drag_brake: float = 0.12      # 0.0..0.40
var esc_brake_strength: float = 1.0   # Full-trigger brake; rear-wheel braked formula cars run far less
var esc_punch: float = 0.92           # 0.30..1.00
var esc_reverse_enabled: bool = false # False = true RC Race Mode (Forward / Brake only, no reverse)
var servo_speed_s60: float = 0.08     # seconds per 60 degrees

# Tire options
## How far up the outside of the front sidewalls the glue reaches: 0 none, 1 part way, 2 just short of the tread, 3 to the edge
var front_glue: float = 2.0
var front_sidewall_glue: bool:
	get: return front_glue > 0.0
	set(on): front_glue = (front_glue if front_glue > 0.0 else 2.0) if on else 0.0
var front_insert: float = 1.0 # 0 soft, 1 medium, 2 hard
var rear_insert: float = 1.0
var tire_sauce: float = 0.5  # 0 = none / not working, 1 = working well
var sauce_front_width: float = 1.0 # Share of the front tires sauced, from the inside edge
var sauce_rear_width: float = 1.0  # The same for the rear tires

# Cached active dictionaries
var motor_data: Dictionary = {}
var front_tire_data: Dictionary = {}
var rear_tire_data: Dictionary = {}
var surface_data: Dictionary = {}


func load_catalogs() -> void:
	chassis_catalog = _load_chassis()
	motor_catalog = _load_json("res://data/motor_presets.json")
	tire_catalog = _load_json("res://data/tire_presets.json")
	surface_catalog = _load_json("res://data/surface_presets.json")
	class_catalog = _load_json("res://data/race_classes.json")
	pod_catalog = _load_json("res://data/rear_pods.json")
	apply_class(class_id)
	apply_surface_preset("crc_black_carpet")


## All chassis files merged, each preset filled in from its "base" preset.
func _load_chassis() -> Dictionary:
	var raw: Dictionary = {}
	for path in CHASSIS_FILES:
		raw.merge(_load_json(path))
	var out: Dictionary = {}
	for id in raw:
		var d: Dictionary = raw[id]
		if d.get("abstract", false):
			continue
		if d.has("base"):
			d = d.merged(raw[d["base"]])
			d.erase("abstract")
		out[id] = d
	return out


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing preset file: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	push_error("Invalid JSON in: %s" % path)
	return {}


func get_class_rules() -> Dictionary:
	return class_catalog.get(class_id, {})


## Switches racing class but keeps the car and its setup, changing only what the new class
## does not allow. Returns a line for each thing it changed.
func change_class(id: String) -> Array[String]:
	var changes: Array[String] = []
	if not class_catalog.has(id) or id == class_id:
		return changes
	if not chassis_id in class_catalog[id]["chassis"]:
		var old_name: String = chassis_name
		apply_class(id)
		changes.append("%s isn't in this class, so you have the %s with its class setup" % [old_name, chassis_name])
		return changes
	class_id = id
	var before: Dictionary = to_setup_dict()
	_enforce_class()
	if motor_id != before["motor_id"]:
		changes.append("motor to %s, with its usual ESC settings" % motor_data["name"])
	if pinion_teeth != int(before["pinion_teeth"]):
		changes.append("pinion to %dT" % pinion_teeth)
	if front_tire_id != before["front_tire_id"] or rear_tire_id != before["rear_tire_id"]:
		changes.append("tires to %s" % front_tire_data["name"])
	if body_style != before["body_style"]:
		changes.append("body to %s" % BodyBuilder.get_body_label(body_style))
	if not is_equal_approx(mass_kg, float(before["mass_kg"])):
		changes.append("weight to %d g" % roundi(mass_kg * 1000.0))
	if not is_equal_approx(ride_height_front_mm, float(before["ride_height_front_mm"])) or not is_equal_approx(ride_height_rear_mm, float(before["ride_height_rear_mm"])):
		changes.append("ride height to %.1f mm front, %.1f mm rear" % [ride_height_front_mm, ride_height_rear_mm])
	if not is_equal_approx(wheelbase_mm, float(before["wheelbase_mm"])):
		changes.append("wheelbase to %d mm" % roundi(wheelbase_mm))
	return changes


## Switches racing class, moving to the class's first legal chassis and motor if the current ones are not.
func apply_class(id: String) -> void:
	if not class_catalog.has(id):
		return
	class_id = id
	var rules: Dictionary = get_class_rules()
	apply_chassis_preset(chassis_id if chassis_id in rules["chassis"] else rules["chassis"][0])
	apply_motor_preset(motor_id if motor_id in rules["motors"] else rules["motors"][0])


## Pinion limits are for Tamiya gears. A chassis with "fixed_gears" lists the one set the club allows for it.
func get_legal_pinions() -> Array:
	if chassis_catalog.get(chassis_id, {}).get("fixed_gears", false):
		return pinion_options
	var max_pinion: int = int(get_class_rules().get("max_pinion", 99))
	return pinion_options.filter(func(p): return int(p) <= max_pinion)


## Tires the class allows that fit the wheels on this axle.
func get_legal_tires(is_front: bool) -> Array:
	return get_class_rules().get("tires", []).filter(func(t):
		var d: Dictionary = tire_catalog.get(t, {})
		return bool(d.get("formula", false)) == is_formula and str(d.get("axle", "front" if is_front else "rear")) == ("front" if is_front else "rear"))


## Bodies the class allows that are made for one of this chassis's wheelbases.
func get_legal_bodies() -> Array:
	var banned: Array = get_class_rules().get("banned_bodies", [])
	var kinds: Array = get_class_rules().get("body_kinds", [])
	return BodySpecs.get_ids().filter(func(b):
		var kind: String = BodySpecs.get_kind(b)
		if b in banned or (not kinds.is_empty() and not kind in kinds) or (kind == "formula") != is_formula:
			return false
		return is_formula or wheelbase_options_mm.any(func(w): return abs(float(w) - BodySpecs.get_fit_mm(b)) < 1.0))


## Fits a body, setting the wheelbase it is made for (or the nearest the chassis has).
## Paint changes with it, unless the driver has picked their own.
func apply_body(id: String) -> void:
	var usual: Dictionary = BodyBuilder.USUAL_PAINT
	if body_color_id in [usual.get(body_style, ""), str(chassis_catalog.get(chassis_id, {}).get("body_color_id", ""))]:
		body_color_id = usual.get(BodyBuilder.resolve_body(id), body_color_id)
	body_style = BodyBuilder.resolve_body(id)
	if is_formula: # Formula bodies are trimmed to suit any wheelbase
		return
	var fits: float = BodySpecs.get_fit_mm(body_style)
	for option in wheelbase_options_mm:
		if abs(float(option) - fits) < abs(wheelbase_mm - fits):
			wheelbase_mm = float(option)


func get_min_mass_kg() -> float:
	return float(get_class_rules().get("min_weight_g", 1100)) * 0.001


## Top of a setup slider: the usual limit, or further for a car whose starting value is near or above it.
func get_setup_limit(key: String, usual: float) -> float:
	var start: float = float(chassis_catalog.get(chassis_id, {}).get(key, 0.0))
	return usual if start < usual * 0.95 else snappedf(start * 1.4, 0.5)


func get_min_ride_height_mm() -> float:
	return float(get_class_rules().get("min_ride_height_mm", 4.0))


## Brings anything the class does not allow back within the rules.
func _enforce_class() -> void:
	var rules: Dictionary = get_class_rules()
	if rules.is_empty():
		return
	mass_kg = max(mass_kg, get_min_mass_kg())
	ride_height_front_mm = max(ride_height_front_mm, get_min_ride_height_mm())
	ride_height_rear_mm = max(ride_height_rear_mm, get_min_ride_height_mm())
	var pinions: Array = get_legal_pinions().map(func(p): return int(p))
	if not pinion_teeth in pinions: # Nearest size, the larger of two equally near
		pinion_teeth = pinions.reduce(func(best, p): return p if abs(p - pinion_teeth) <= abs(best - pinion_teeth) else best)
	if not body_style in get_legal_bodies():
		var usual: String = str(chassis_catalog.get(chassis_id, {}).get("body_style", ""))
		apply_body(usual if usual in get_legal_bodies() else get_legal_bodies()[0])
	if not front_tire_id in get_legal_tires(true):
		apply_front_tire_preset(get_legal_tires(true)[0])
	if not rear_tire_id in get_legal_tires(false):
		apply_rear_tire_preset(get_legal_tires(false)[0])
	if not motor_id in rules["motors"]:
		apply_motor_preset(rules["motors"][0])


func apply_chassis_preset(id: String) -> void:
	if not chassis_catalog.has(id):
		return
	chassis_id = id
	# A class may start a car differently: "car_setups": {"x4": {"default_front_spring": "white"}}
	var class_setup: Dictionary = get_class_rules().get("car_setups", {}).get(id, {})
	var d: Dictionary = class_setup.merged(chassis_catalog[id])
	chassis_name = str(d.get("name", id))
	drivetrain = str(d.get("drivetrain", "FWD"))
	is_formula = bool(d.get("formula", false))
	length_mm = float(d.get("length_mm", 0.0))
	wheelbase_options_mm = d.get("wheelbase_options_mm", [225.0])
	wheelbase_labels = d.get("wheelbase_labels", ["M (225mm)"])
	wheelbase_mm = float(d.get("default_wheelbase_mm", 225.0))
	track_width_mm = float(d.get("track_width_mm", 138.0))
	track_width_rear_mm = float(d.get("track_width_rear_mm", track_width_mm))
	overall_width_mm = float(d.get("overall_width_mm", 164.0))
	mass_kg = float(d.get("mass_kg", 1.30))
	front_weight_bias = float(d.get("front_weight_bias", 0.57))
	cg_height_mm = float(d.get("cg_height_mm", 20.0))
	roll_center_front_mm = float(d.get("roll_center_front_mm", 5.5))
	roll_center_rear_mm = float(d.get("roll_center_rear_mm", 6.5))
	motion_ratio_front = float(d.get("motion_ratio_front", 0.70))
	motion_ratio_rear = float(d.get("motion_ratio_rear", 0.70))
	var isc: Array = d.get("inertia_scale", [1.0, 1.0, 1.0])
	inertia_scale = Vector3(float(isc[0]), float(isc[1]), float(isc[2]))
	internal_gear_numerator = float(d.get("internal_gear_numerator", 115.56))
	pinion_options = d["pinion_options"] if d.has("pinion_options") else _get_pinion_range(d)
	pinion_teeth = int(d.get("default_pinion", 20))

	front_spring = str(d.get("default_front_spring", "yellow"))
	rear_spring = str(d.get("default_rear_spring", "red"))
	shock_oil_front_cst = float(d.get("default_shock_oil_front", 400.0))
	shock_oil_rear_cst = float(d.get("default_shock_oil_rear", 350.0))
	_apply_pod(d)
	ride_height_front_mm = float(d.get("default_ride_height_front_mm", 5.5))
	ride_height_rear_mm = float(d.get("default_ride_height_rear_mm", 5.5))
	droop_front_mm = float(d.get("default_droop_front_mm", 2.5))
	droop_rear_mm = float(d.get("default_droop_rear_mm", 3.0))
	camber_front_deg = float(d.get("default_camber_front_deg", -1.5))
	camber_rear_deg = float(d.get("default_camber_rear_deg", -1.5))
	toe_front_deg = float(d.get("default_toe_front_deg", -0.5))
	toe_rear_deg = float(d.get("default_toe_rear_deg", 2.0))
	swaybar_front = float(d.get("default_swaybar_front", 0.35))
	swaybar_rear = float(d.get("default_swaybar_rear", 0.20))
	diff_oil_cst = float(d.get("default_diff_oil_cst", 100000.0))
	diff_spool = false
	front_diff_oil_cst = float(d.get("default_front_diff_oil_cst", 2500000.0))
	front_diff_spool = bool(d.get("default_front_diff_spool", false))
	diff_preload_nm = float(d.get("default_diff_preload_nm", 0.02))
	max_steer_deg = float(d.get("max_steer_deg", 28.0))
	steering_throw = float(d.get("steering_throw", 1.0))
	ackermann = float(d.get("ackermann", 0.38))
	camber_gain_deg_per_mm = float(d.get("camber_gain_deg_per_mm", 0.25))
	front_glue = 2.0
	front_insert = 1.0
	rear_insert = 1.0
	sauce_front_width = float(d.get("default_sauce_front_width", 1.0))
	sauce_rear_width = 1.0

	var col: Array = d.get("body_color", [0.85, 0.2, 0.2])
	body_color = Color(float(col[0]), float(col[1]), float(col[2]))
	body_color_id = str(d.get("body_color_id", "rally_red"))
	body_trim_color = ""
	body_style = str(d.get("body_style", "vw_golf"))

	var def_tire: String = str(d.get("default_tire_preset", "tamiya_60d_sgrip"))
	apply_front_tire_preset(str(d.get("default_front_tire", def_tire)))
	apply_rear_tire_preset(str(d.get("default_rear_tire", def_tire)))
	_apply_esc_defaults()
	_gear_for_motor()

	# In a spec class cars are built down to the weight limit
	if class_id != "open" and not class_setup.has("mass_kg"):
		mass_kg = get_min_mass_kg()
	_enforce_class()


## Fits the rear pod and its kit springs and oils. Cars with independent rear suspension have none.
func _apply_pod(d: Dictionary) -> void:
	pod = {}
	side_spring = ""
	side_tube_cst = 0.0
	caster_deg = float(d.get("caster_deg", 0.0))
	if not is_formula:
		return
	pod = pod_catalog[str(d.get("rear_pod", "link_pod"))].merged(d.get("pod", {}), true)
	front_spring = str(pod["front_spring"])
	rear_spring = str(pod["centre_spring"])
	side_spring = str(pod["side_spring"])
	shock_oil_rear_cst = float(pod["centre_oil_cst"])
	side_tube_cst = float(pod["side_tube_cst"])


## [id, label] of every spring that fits: which is "front", "rear" (centre spring on a pan car) or "side".
func get_spring_options(which: String) -> Array:
	if is_formula:
		return PAN_SPRINGS[which].map(func(s): return [s, s]) if which != "side" or has_side_springs() else []
	return SPRING_ORDER.map(func(s): return [s, SPRING_LABELS[s]]) if which != "side" else []


func has_side_springs() -> bool:
	return float(pod.get("side_springs_working", 0.0)) > 0.0


func apply_motor_preset(id: String) -> void:
	if not motor_catalog.has(id):
		return
	motor_id = id
	motor_data = motor_catalog[id]
	_apply_esc_defaults()
	_gear_for_motor()


## Every pinion that gives a final drive within the range the chassis is used with.
func _get_pinion_range(d: Dictionary) -> Array:
	var fdr_range: Array = d.get("pinion_fdr_range", [3.3, 9.5])
	var largest: int = min(int(internal_gear_numerator / float(fdr_range[0])), int(d.get("max_pinion_fitted", 99)))
	return range(int(ceil(internal_gear_numerator / float(fdr_range[1]))), largest + 1)


## Touring and formula cars are geared to the motor, so a new motor gets its usual final drive.
func _gear_for_motor() -> void:
	if not chassis_catalog.get(chassis_id, {}).has("pinion_fdr_range"):
		return
	var target: float = float(motor_data.get("formula_fdr" if is_formula else "touring_fdr", 4.0))
	# Cars geared for something else, such as dirt, list their own
	target = float(chassis_catalog[chassis_id].get("fdr_by_motor", {}).get(motor_id, target))
	for p in pinion_options:
		if abs(internal_gear_numerator / float(p) - target) < abs(get_fdr() - target) or not pinion_teeth in pinion_options:
			pinion_teeth = int(p)


func _apply_esc_defaults() -> void:
	# Rear-wheel drive runs far less drag brake: braking only the rear axle spins the car
	var scale: float = float(chassis_catalog.get(chassis_id, {}).get("drag_brake_scale", 1.0))
	esc_drag_brake = float(motor_data.get("default_drag_brake", 0.12)) * scale
	esc_punch = float(motor_data.get("default_punch", 0.92))
	esc_brake_strength = float(chassis_catalog.get(chassis_id, {}).get("brake_strength", 1.0))


func apply_front_tire_preset(id: String) -> void:
	if not tire_catalog.has(id):
		return
	front_tire_id = id
	front_tire_data = tire_catalog[id]
	if not uses_tire_prep():
		front_sidewall_glue = false


func apply_rear_tire_preset(id: String) -> void:
	if not tire_catalog.has(id):
		return
	rear_tire_id = id
	rear_tire_data = tire_catalog[id]


func apply_surface_preset(id: String) -> void:
	if not surface_catalog.has(id):
		return
	surface_id = id
	surface_data = surface_catalog[id]


# --- Derived SI Helpers ---

func get_wheelbase_m() -> float:
	return wheelbase_mm * 0.001


func get_steer_lock_deg() -> float:
	return max_steer_deg * steering_throw


func get_track_width_m() -> float:
	return track_width_mm * 0.001


func get_track_width_rear_m() -> float:
	return track_width_rear_mm * 0.001


func get_overall_width_m() -> float:
	return overall_width_mm * 0.001


func get_half_length_m() -> float:
	return length_mm * 0.0005 if length_mm > 0.0 else get_wheelbase_m() * 0.68


## Drag area and downforce area (m^2) of the fitted body.
func get_aero() -> Array:
	return BODY_AERO[BodySpecs.get_kind(body_style)]


func get_front_axle_dist_m() -> float:
	# Front axle distance forward of CG: a = (1 - front_bias) * L
	return (1.0 - front_weight_bias) * get_wheelbase_m()


func get_rear_axle_dist_m() -> float:
	# Rear axle distance behind CG: b = front_bias * L
	return front_weight_bias * get_wheelbase_m()


func get_fdr() -> float:
	return internal_gear_numerator / max(float(pinion_teeth), 1.0)


func get_tire_radius_m(is_front: bool) -> float:
	var td: Dictionary = front_tire_data if is_front else rear_tire_data
	return float(td.get("diameter_mm", 60.0)) * 0.0005


func get_tire_width_m(is_front: bool) -> float:
	var td: Dictionary = front_tire_data if is_front else rear_tire_data
	return float(td.get("width_mm", 24.0)) * 0.001


func get_cg_height_m() -> float:
	var avg_ride_mm: float = 0.5 * (ride_height_front_mm + ride_height_rear_mm)
	var front_off: float = float(front_tire_data.get("cg_offset_mm", 0.0))
	var rear_off: float = float(rear_tire_data.get("cg_offset_mm", 0.0))
	var tire_cg_mm: float = 0.5 * (front_off + rear_off)
	return (cg_height_mm + (avg_ride_mm - 5.0) + tire_cg_mm) * 0.001


## Carpet tires are sauced and have glued front sidewalls; tires marked "no_prep" have neither.
func uses_tire_prep() -> bool:
	return not front_tire_data.get("no_prep", false)


## Inserts are a choice for the Mini tires only; the others keep the medium they were tuned with
func has_inserts(is_front: bool) -> bool:
	return uses_tire_prep() and (front_tire_data if is_front else rear_tire_data).has("edge_fold")


func get_sauce_grip() -> float:
	if not uses_tire_prep():
		return 1.0
	return 1.0 + SAUCE_MAX_GRIP_GAIN * clamp(tire_sauce, 0.0, 1.0)


func _get_spring_n_per_mm(id: String) -> float:
	if id.begins_with("C"):
		return float(id.trim_prefix("C")) * SPRING_C_TO_N_PER_MM
	return float(SPRING_RATES_N_PER_MM.get(id, 2.43))


## What the solver needs to know about the pod, in SI units. Pitch figures are per metre at the axle, for both wheels
## together; roll figures are torque per radian between the pod and the chassis.
func get_pod_constants() -> Dictionary:
	var reach: float = float(pod["pivot_to_axle_mm"]) * 0.001
	var lever: float = float(pod["centre_lever_mm"]) / float(pod["pivot_to_axle_mm"])
	var side_arm: float = float(pod["side_spring_arm_mm"]) * 0.001
	var tube_arm: float = float(pod["side_tube_arm_mm"]) * 0.001
	var side_rate: float = _get_spring_n_per_mm(side_spring) * 1000.0 * float(pod["side_springs_working"]) if has_side_springs() else 0.0
	return {
		"heave_k": _get_spring_n_per_mm(rear_spring) * 1000.0 * lever * lever + float(pod["bend_stiffness_nm_per_rad"]) / (reach * reach),
		"heave_c": (11.0 + (shock_oil_rear_cst - 200.0) * 0.042) * 2.04 * lever * lever,
		"roll_k": side_rate * side_arm * side_arm + float(pod["twist_stiffness_nm_per_rad"]),
		"roll_c": 2.0 * side_tube_cst * SIDE_TUBE_NS_PER_M_PER_CST * tube_arm * tube_arm,
		"friction": float(pod["friction_nm"]),
		"pivot_height": float(pod["pivot_height_mm"]) * 0.001,
		"reach": reach,
		"roll_axis": float(pod["roll_axis_height_mm"]) * 0.001,
		"mass": float(pod["mass_kg"]),
		"cg_height": float(pod["cg_height_mm"]) * 0.001
	}


func get_wheel_rate_n_per_m(is_front: bool) -> float:
	var sp_key: String = front_spring if is_front else rear_spring
	var k_n_mm: float = _get_spring_n_per_mm(sp_key)
	var mr: float = motion_ratio_front if is_front else motion_ratio_rear
	return k_n_mm * 1000.0 * mr * mr


func get_damping_ns_per_m(is_front: bool, is_rebound: bool) -> float:
	# Maps silicone oil cSt (200..600) to physically realistic RC wheel damping (N*s/m)
	# Critical damping for ~0.325 kg corner & ~1100 N/m is ~37.8 N*s/m; target zeta ~0.38..0.82
	var oil_cst: float = shock_oil_front_cst if is_front else shock_oil_rear_cst
	var mr: float = motion_ratio_front if is_front else motion_ratio_rear
	var base_c: float = (11.0 + (oil_cst - 200.0) * 0.042) * mr * mr * 2.04
	return base_c * (1.12 if is_rebound else 0.92)


func get_arb_stiffness_n_per_m(is_front: bool) -> float:
	var lvl: float = swaybar_front if is_front else swaybar_rear
	# Max swaybar adds ~480 N/m roll stiffness difference between left and right
	return clamp(lvl, 0.0, 1.0) * 480.0


func get_inertia_tensor() -> Vector3:
	# Rectangular prism approximation adjusted for component layout
	var L: float = get_wheelbase_m() * 1.18
	var W: float = get_overall_width_m() * 0.92
	var H: float = 0.065
	var ix: float = (1.0 / 12.0) * mass_kg * (L * L + H * H) * inertia_scale.x
	var iy: float = (1.0 / 12.0) * mass_kg * (L * L + W * W) * inertia_scale.y
	var iz: float = (1.0 / 12.0) * mass_kg * (W * W + H * H) * inertia_scale.z
	return Vector3(ix, iy, iz)


func get_theoretical_top_speed_kmh() -> float:
	var no_load_rpm: float = float(motor_data.get("no_load_rpm", 17200.0))
	var wheel_rpm: float = no_load_rpm / get_fdr()
	var circ_m: float = TAU * get_tire_radius_m(drivetrain != "RWD")
	var mps: float = (wheel_rpm / 60.0) * circ_m
	return mps * 3.6


## The saved spring if it fits this car, otherwise the one it has now.
func _pick_spring(which: String, saved, current: String) -> String:
	return str(saved) if get_spring_options(which).any(func(o): return o[0] == str(saved)) else current


func to_setup_dict() -> Dictionary:
	return {
		"class_id": class_id,
		"chassis_id": chassis_id,
		"mass_kg": mass_kg,
		"front_weight_bias": front_weight_bias,
		"motor_id": motor_id,
		"front_tire_id": front_tire_id,
		"rear_tire_id": rear_tire_id,
		"surface_id": surface_id,
		"wheelbase_mm": wheelbase_mm,
		"pinion_teeth": pinion_teeth,
		"front_spring": front_spring,
		"rear_spring": rear_spring,
		"side_spring": side_spring,
		"side_tube_cst": side_tube_cst,
		"caster_deg": caster_deg,
		"shock_oil_front_cst": shock_oil_front_cst,
		"shock_oil_rear_cst": shock_oil_rear_cst,
		"ride_height_front_mm": ride_height_front_mm,
		"ride_height_rear_mm": ride_height_rear_mm,
		"droop_front_mm": droop_front_mm,
		"droop_rear_mm": droop_rear_mm,
		"camber_front_deg": camber_front_deg,
		"camber_rear_deg": camber_rear_deg,
		"toe_front_deg": toe_front_deg,
		"toe_rear_deg": toe_rear_deg,
		"swaybar_front": swaybar_front,
		"swaybar_rear": swaybar_rear,
		"diff_oil_cst": diff_oil_cst,
		"diff_spool": diff_spool,
		"front_diff_oil_cst": front_diff_oil_cst,
		"front_diff_spool": front_diff_spool,
		"diff_preload_nm": diff_preload_nm,
		"esc_drag_brake": esc_drag_brake,
		"esc_punch": esc_punch,
		"esc_brake_strength": esc_brake_strength,
		"esc_reverse_enabled": esc_reverse_enabled,
		"servo_speed_s60": servo_speed_s60,
		"steering_throw": steering_throw,
		"front_sidewall_glue": front_sidewall_glue,
		"front_glue": front_glue,
		"front_insert": front_insert,
		"rear_insert": rear_insert,
		"tire_sauce": tire_sauce,
		"sauce_front_width": sauce_front_width,
		"sauce_rear_width": sauce_rear_width,
		"body_style": body_style,
		"body_color_id": body_color_id,
		"body_trim_color": body_trim_color
	}


func from_setup_dict(d: Dictionary) -> void:
	# Setups saved before classes existed may hold any combination of parts
	class_id = str(d.get("class_id", "open"))
	if not class_catalog.has(class_id):
		class_id = "open"
	var saved_chassis: String = str(d.get("chassis_id", chassis_id))
	if REPLACED_CHASSIS.has(saved_chassis):
		var old_numerator: float = REPLACED_CHASSIS[saved_chassis][1]
		saved_chassis = REPLACED_CHASSIS[saved_chassis][0]
		var car: Dictionary = chassis_catalog[saved_chassis]
		d = d.duplicate()
		d.erase("front_weight_bias")
		if d.has("pinion_teeth") and old_numerator > 0.0:
			d["pinion_teeth"] = roundi(float(d["pinion_teeth"]) * float(car["internal_gear_numerator"]) / old_numerator)
		if not car["wheelbase_options_mm"].any(func(w): return is_equal_approx(float(w), float(d.get("wheelbase_mm", 0.0)))):
			d.erase("wheelbase_mm")
	if not chassis_catalog.has(saved_chassis):
		# The car has since been removed, and the rest of the setup only suited it
		apply_class(class_id)
		return
	apply_chassis_preset(saved_chassis)
	if d.has("motor_id"):
		if not motor_catalog.has(str(d["motor_id"])):
			# The motor has since been removed, and the saved gearing and ESC settings only suited it
			d = d.duplicate()
			d["motor_id"] = "bl_21_5t"
			for key in ["pinion_teeth", "esc_drag_brake", "esc_punch"]:
				d.erase(key)
		apply_motor_preset(str(d["motor_id"]))
	if d.has("front_tire_id"):
		apply_front_tire_preset(str(d["front_tire_id"]))
	if d.has("rear_tire_id"):
		apply_rear_tire_preset(str(d["rear_tire_id"]))
	if d.has("surface_id"):
		apply_surface_preset(str(d["surface_id"]))
	mass_kg = float(d.get("mass_kg", mass_kg))
	front_weight_bias = clamp(float(d.get("front_weight_bias", front_weight_bias)), 0.30, 0.70)
	wheelbase_mm = float(d.get("wheelbase_mm", wheelbase_mm))
	pinion_teeth = int(d.get("pinion_teeth", pinion_teeth))
	front_spring = _pick_spring("front", d.get("front_spring"), front_spring)
	rear_spring = _pick_spring("rear", d.get("rear_spring"), rear_spring)
	side_spring = _pick_spring("side", d.get("side_spring"), side_spring)
	side_tube_cst = float(d.get("side_tube_cst", side_tube_cst))
	caster_deg = float(d.get("caster_deg", caster_deg))
	shock_oil_front_cst = float(d.get("shock_oil_front_cst", shock_oil_front_cst))
	if pod.is_empty() or d.has("side_spring"): # Older pan car setups held an oil for shocks these cars don't have
		shock_oil_rear_cst = float(d.get("shock_oil_rear_cst", shock_oil_rear_cst))
	ride_height_front_mm = float(d.get("ride_height_front_mm", ride_height_front_mm))
	ride_height_rear_mm = float(d.get("ride_height_rear_mm", ride_height_rear_mm))
	droop_front_mm = float(d.get("droop_front_mm", droop_front_mm))
	droop_rear_mm = float(d.get("droop_rear_mm", droop_rear_mm))
	camber_front_deg = float(d.get("camber_front_deg", camber_front_deg))
	camber_rear_deg = float(d.get("camber_rear_deg", camber_rear_deg))
	toe_front_deg = float(d.get("toe_front_deg", toe_front_deg))
	toe_rear_deg = float(d.get("toe_rear_deg", toe_rear_deg))
	swaybar_front = float(d.get("swaybar_front", swaybar_front))
	swaybar_rear = float(d.get("swaybar_rear", swaybar_rear))
	diff_oil_cst = float(d.get("diff_oil_cst", diff_oil_cst))
	diff_spool = bool(d.get("diff_spool", diff_spool))
	front_diff_oil_cst = float(d.get("front_diff_oil_cst", front_diff_oil_cst))
	front_diff_spool = bool(d.get("front_diff_spool", front_diff_spool))
	diff_preload_nm = float(d.get("diff_preload_nm", diff_preload_nm))
	esc_drag_brake = float(d.get("esc_drag_brake", esc_drag_brake))
	esc_punch = float(d.get("esc_punch", esc_punch))
	esc_brake_strength = float(d.get("esc_brake_strength", esc_brake_strength))
	esc_reverse_enabled = bool(d.get("esc_reverse_enabled", esc_reverse_enabled))
	servo_speed_s60 = float(d.get("servo_speed_s60", servo_speed_s60))
	steering_throw = clamp(float(d.get("steering_throw", 1.0)), 0.5, 1.0) # Full throw in setups saved before it could be changed
	front_sidewall_glue = bool(d.get("front_sidewall_glue", front_sidewall_glue))
	if d.has("front_glue"):
		front_glue = clamp(float(d["front_glue"]), 0.0, 3.0)
	front_insert = clamp(float(d.get("front_insert", front_insert)), 0.0, 2.0)
	rear_insert = clamp(float(d.get("rear_insert", rear_insert)), 0.0, 2.0)
	tire_sauce = clamp(float(d.get("tire_sauce", tire_sauce)), 0.0, 1.0)
	sauce_front_width = clamp(float(d.get("sauce_front_width", sauce_front_width)), 0.0, 1.0) # Older setups: the car's default
	sauce_rear_width = clamp(float(d.get("sauce_rear_width", sauce_rear_width)), 0.0, 1.0)
	body_color_id = str(d.get("body_color_id", body_color_id))
	body_trim_color = str(d.get("body_trim_color", ""))
	var saved_body: String = str(d.get("body_style", body_style))
	saved_body = BodyBuilder.BODY_ALIASES.get(saved_body, saved_body)
	if BodySpecs.has(saved_body):
		body_style = saved_body
	var gone: bool = not BodySpecs.has(saved_body) and absf(BodySpecs.get_fit_mm(body_style) - wheelbase_mm) > 1.0
	var moved: bool = BodySpecs.has(saved_body) and not body_style in get_legal_bodies() # To another class
	if not is_formula and (gone or moved):
		# The chassis's usual body if it suits this wheelbase, or else one that does
		var usual: String = str(chassis_catalog.get(chassis_id, {}).get("body_style", ""))
		for id in [usual] + get_legal_bodies():
			if id in get_legal_bodies() and absf(BodySpecs.get_fit_mm(id) - wheelbase_mm) < 1.0:
				body_style = id
				break
	_enforce_class()
