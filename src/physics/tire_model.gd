class_name TireModel
extends RefCounted

## Combined-slip Pacejka Magic Formula tire model calibrated for 1:10 RC rubber
## (60D treaded, 55D low-profile slicks, 63mm touring slicks) on carpet & asphalt.
##
## Wheel local convention:
##   v_long > 0 : moving forward along wheel heading
##   v_lat  > 0 : moving right relative to wheel heading
##
## One instance per axle: configure() caches the tire/surface lookups, then compute_forces()
## writes its results to the fields below (returning a Dictionary at 500 Hz x 4 is slow).

const V_MIN_SLIP := 0.55       # Low-speed regularization (m/s) prevents 0-speed numerical chatter
const REF_CORNER_LOAD := 3.2   # Nominal static corner load ~3.2 N (1.3 kg * 9.81 / 4)

# Where the load sits across the tire, for sauce on part of its width. Estimates, not measured. See docs/sauce-width.md
const EDGE_LOAD_PER_G := 0.40       # Shift toward the edge on the outside of the turn, per unit of side force over load
const EDGE_LOAD_PER_DEG := 0.15     # Shift toward the outer edge per degree of positive camber
const EDGE_FOLD_MOST_DEG := 3.0      # Leaning further folds it no more
# Glue on the outer sidewall: none, part way, just short of the tread (the usual one), to the edge. Even steps
const GLUE_BITE: Array[float] = [1.0, 0.71, 0.42, 0.13]
const GLUE_SHARP: Array[float] = [1.0, 0.94, 0.88, 0.82]
const GLUE_GRIP: Array[float] = [1.0, 0.97, 0.94, 0.91]
# How much one step of insert changes a tire. Judgements, not measured
const INSERT_FOLD := 0.06
const INSERT_SHARP := 0.02
const INSERT_GRIP := 0.01
const EDGE_BAND := 0.25             # Outermost share of the width that digs in when the sidewall tucks under

## The tuck-under effect follows the grip of the edge that digs in, so a dry edge digs in less. False = only the grip changes
static var edge_tuck: bool = true

# Results of the last compute_forces() call
var fx: float = 0.0
var fy: float = 0.0
var fx_per_omega: float = 0.0      # fx per rad/s between the wheel speed and rolling speed
var slip_ratio: float = 0.0
var slip_angle: float = 0.0
var sidewall_jacking: float = 0.0

var _radius: float
var _mu: float
var _b: float
var _c: float
var _e: float
var _load_sens: float
var _kappa_ref: float
var _tan_alpha_ref: float
var _lat_scale: float
var _jacking_gain: float
var _edge_fold: float = 0.0
var _part_sauced: bool = false
var _sauce_width: float
var _sauce_gain: float
var _dry_mu: float
var _edge_sauce_out: float
var _edge_sauce_in: float

# Loose ground (surfaces with a "loose" entry): grip climbs with slip and levels off, with no peak to fall back from
const LOOSE_GRIP_DEFAULT := 0.72 # For tires without loose_grip: smooth rubber on dirt. An estimate
var _loose: bool = false
var _loose_shape: float
var _plow: float


func configure(tire_data: Dictionary, surface_data: Dictionary, tire_radius: float, is_front: bool, glue: float, sauce_grip: float, sauce_width: float = 1.0, insert: float = 1.0) -> void:
	_radius = tire_radius
	_mu = float(surface_data.get("mu_base", 1.25)) * float(tire_data.get("grip_multiplier", 1.0)) * sauce_grip
	_sauce_width = clamp(sauce_width, 0.0, 1.0)
	_loose = surface_data.has("loose")
	if _loose:
		_configure_loose(tire_data, surface_data)
		return
	_part_sauced = _sauce_width < 1.0
	if _part_sauced:
		_sauce_gain = sauce_grip - 1.0
		_dry_mu = _mu / sauce_grip
		_edge_sauce_out = clamp((_sauce_width - (1.0 - EDGE_BAND)) / EDGE_BAND, 0.0, 1.0)
		if not is_front: # Unglued rears fold over more of their width, so the edge dries out gradually
			_edge_sauce_out = _sauce_width * _sauce_width
		_edge_sauce_in = clamp(_sauce_width / EDGE_BAND, 0.0, 1.0)
	_b = float(tire_data.get("pacejka_b", 1.35)) * float(surface_data.get("cornering_stiffness_scale", 1.0))
	_c = float(tire_data.get("pacejka_c", 1.48))
	_e = float(tire_data.get("pacejka_e", -0.25))
	_load_sens = float(tire_data.get("load_sensitivity", 0.10))
	_kappa_ref = max(float(tire_data.get("peak_slip_ratio", 0.14)), 0.04)
	_tan_alpha_ref = max(tan(deg_to_rad(float(tire_data.get("peak_slip_angle_deg", 9.5)))), 0.05)

	# Front sidewall CA glue rounds off the initial carpet bite spike and prevents sidewall tuck-under
	var sidewall_bite: float = float(tire_data.get("sidewall_bite_factor", 1.0))
	_lat_scale = 1.0
	if glue > 0.0 and is_front:
		var step: int = clampi(roundi(glue), 0, 3)
		sidewall_bite *= GLUE_BITE[step]
		_b *= GLUE_SHARP[step]
		_lat_scale = GLUE_GRIP[step]
	var firmer: float = insert - 1.0 # Insert: 0 soft, 1 medium, 2 hard
	sidewall_bite *= 1.0 - INSERT_FOLD * firmer
	_b *= 1.0 + INSERT_SHARP * firmer
	_mu *= 1.0 - INSERT_GRIP * firmer
	_dry_mu *= 1.0 - INSERT_GRIP * firmer
	_edge_fold = float(tire_data.get("edge_fold", 0.0))
	_jacking_gain = 0.072 * sidewall_bite * float(surface_data.get("traction_roll_bite", 1.0)) * (1.25 if is_front else 0.70)


func _configure_loose(tire_data: Dictionary, surface_data: Dictionary) -> void:
	var ground: Dictionary = surface_data["loose"]
	_part_sauced = false
	_mu = float(surface_data.get("mu_base", 0.8)) * float(tire_data.get("loose_grip", LOOSE_GRIP_DEFAULT))
	_load_sens = float(tire_data.get("load_sensitivity", 0.10))
	_kappa_ref = float(ground["slip_ratio"])
	_tan_alpha_ref = tan(deg_to_rad(float(ground["slip_angle_deg"])))
	_loose_shape = float(ground["shape"])
	_plow = float(ground["plow"]) * float(tire_data.get("loose_plow", 1.0))
	_b = 1.0
	_c = 1.0
	_lat_scale = 1.0


## Force per m/s of slide at 1 m/s, before the tire starts to slip: x = along the wheel, y = sideways.
func grip_stiffness(fz: float) -> Vector2:
	var k: float = _mu * pow(clamp(fz / REF_CORNER_LOAD, 0.25, 3.0), -_load_sens) * fz * _b * _c
	return Vector2(k / _kappa_ref, k * _lat_scale / _tan_alpha_ref)


func compute_forces(fz: float, v_long: float, v_lat: float, wheel_omega: float, camber_deg: float, grip_zone_scale: float, is_left: bool = true) -> void:
	# Tire load sensitivity: heavier vertical load slightly lowers peak friction coefficient
	var load_ratio: float = clamp(fz / REF_CORNER_LOAD, 0.25, 3.0)
	var mu_eff: float = (_dry_mu if _part_sauced else _mu) * grip_zone_scale * pow(load_ratio, -_load_sens)

	# Slip ratio & slip angle with smooth low-speed denominator
	var v_wheel: float = wheel_omega * _radius
	var denom: float = max(abs(v_long), V_MIN_SLIP)
	slip_ratio = clamp((v_wheel - v_long) / denom, -2.5, 2.5)
	slip_angle = -atan2(v_lat, denom)

	# Normalized combined slip vector (friction circle coupling)
	var sx: float = slip_ratio / _kappa_ref
	var sy: float = tan(clamp(slip_angle, -1.25, 1.25)) / _tan_alpha_ref
	var s_mag: float = sqrt(sx * sx + sy * sy)

	if s_mag < 0.00001:
		fx = 0.0
		fy = 0.0
		fx_per_omega = 0.0
		sidewall_jacking = 0.0
		return

	if _loose:
		var f: float = mu_eff * fz * s_mag / pow(1.0 + pow(s_mag, _loose_shape), 1.0 / _loose_shape)
		fx = f * sx / s_mag
		fx_per_omega = f / (s_mag * _kappa_ref) * _radius / denom
		# Sliding sideways, the tire also shoves the loose top layer ahead of it
		var side: float = sin(slip_angle)
		fy = f * sy / s_mag + _plow * fz * side * absf(side)
		sidewall_jacking = 0.0
		_damp_standstill(fz, v_long, v_lat, v_wheel)
		return

	# Pacejka Magic Formula normalized force magnitude
	var bs: float = _b * s_mag
	var p_norm: float = sin(_c * atan(bs - _e * (bs - atan(bs))))

	# Sauce on part of the width, from the inside edge: it helps in proportion to the load on the sauced part. Pressure is
	# taken as a straight line across the tire, tilted by "lean" (-1 all on the inner edge .. +1 all on the outer edge)
	var sauce_mu: float = 1.0
	if _part_sauced:
		var side: float = mu_eff * p_norm * sy / s_mag * (1.0 if is_left else -1.0)
		var lean: float = EDGE_LOAD_PER_G * side + EDGE_LOAD_PER_DEG * camber_deg
		lean /= sqrt(1.0 + lean * lean)
		sauce_mu = 1.0 + _sauce_gain * _sauce_width * (1.0 - lean * (1.0 - _sauce_width))
		mu_eff *= sauce_mu

	# Optimal camber (~1.5-2.0 deg negative on outside wheel) preserves contact patch;
	# positive camber from excessive roll hurts lateral grip
	var camber_factor: float = clamp(1.0 - 0.018 * abs(camber_deg + 1.5), 0.80, 1.03)

	var f_total: float = mu_eff * fz * p_norm
	fx = f_total * (sx / s_mag)

	fx_per_omega = f_total / (s_mag * _kappa_ref) * _radius / denom
	fy = f_total * (sy / s_mag) * camber_factor * _lat_scale

	# Carpet sidewall tuck-under overturning moment (primary driver of RC black-carpet traction roll):
	# Tall unglued 60D sidewalls catch carpet weave above ~1.05G, creating a sharp overturning couple
	# that CA sidewall glue, lower CG (M-07), lower ride height, or 55D low-profile slicks tame.
	var lat_g_local: float = abs(fy) / max(fz, 0.5)
	if _part_sauced and edge_tuck:
		var edge: float = _edge_sauce_out if (fy > 0.0) == is_left else _edge_sauce_in
		lat_g_local *= (1.0 + _sauce_gain * edge) / sauce_mu
	var tuck_onset: float = max(0.0, lat_g_local - 1.04)
	sidewall_jacking = sign(fy) * tuck_onset * fz * _jacking_gain
	if _edge_fold > 0.0 and (fy > 0.0) == is_left: # The outside tire folds further the more it leans on its outer edge
		sidewall_jacking *= 1.0 + _edge_fold * clamp(camber_deg, 0.0, EDGE_FOLD_MOST_DEG)

	_damp_standstill(fz, v_long, v_lat, v_wheel)


## Low-speed static velocity damping so car comes cleanly to a halt without drifting
func _damp_standstill(fz: float, v_long: float, v_lat: float, v_wheel: float) -> void:
	var speed_blend: float = clamp(sqrt(v_long * v_long + v_lat * v_lat) / 0.25, 0.0, 1.0)
	if speed_blend < 1.0 and abs(v_wheel) < 0.15:
		var damp_scale: float = 1.0 - speed_blend
		fx -= v_long * fz * 0.8 * damp_scale
		fy -= v_lat * fz * 0.8 * damp_scale
