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
const EDGE_BAND := 0.25             # Outermost share of the width that digs in when the sidewall tucks under

## The tuck-under effect follows the grip of the edge that digs in, so a dry edge digs in less. False = only the grip changes
static var edge_tuck: bool = true

# Results of the last compute_forces() call
var fx: float = 0.0
var fy: float = 0.0
var fx_per_omega: float = 0.0      # Stiffness of fx to wheel speed (N per rad/s), for implicit wheel integration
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
var _part_sauced: bool = false
var _sauce_width: float
var _sauce_gain: float
var _dry_mu: float
var _edge_sauce_out: float
var _edge_sauce_in: float


func configure(tire_data: Dictionary, surface_data: Dictionary, tire_radius: float, is_front: bool, sidewall_glued: bool, sauce_grip: float, sauce_width: float = 1.0) -> void:
	_radius = tire_radius
	_mu = float(surface_data.get("mu_base", 1.25)) * float(tire_data.get("grip_multiplier", 1.0)) * sauce_grip
	_sauce_width = clamp(sauce_width, 0.0, 1.0)
	_part_sauced = _sauce_width < 1.0
	if _part_sauced:
		_sauce_gain = sauce_grip - 1.0
		_dry_mu = _mu / sauce_grip
		_edge_sauce_out = clamp((_sauce_width - (1.0 - EDGE_BAND)) / EDGE_BAND, 0.0, 1.0)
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
	if sidewall_glued and is_front:
		sidewall_bite *= 0.42
		_b *= 0.88
		_lat_scale = 0.94
	_jacking_gain = 0.072 * sidewall_bite * float(surface_data.get("traction_roll_bite", 1.0)) * (1.25 if is_front else 0.70)


## Side force per radian of slip angle at a given load, before the tire starts to slide.
func side_stiffness(fz: float) -> float:
	return _mu * pow(clamp(fz / REF_CORNER_LOAD, 0.25, 3.0), -_load_sens) * fz * _b * _c * _lat_scale / _tan_alpha_ref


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

	# Slope of fx along the slip ratio, from the derivative of the Magic Formula above. Past the peak
	# (wheelspin / lock-up) it is zero or negative and needs no implicit treatment.
	var u: float = bs - _e * (bs - atan(bs))
	var du: float = _b * (1.0 - _e + _e / (1.0 + bs * bs))
	var dp: float = cos(_c * atan(u)) * _c / (1.0 + u * u) * du
	var along: float = (sx * sx) / (s_mag * s_mag)
	var fx_per_sx: float = mu_eff * fz * (dp * along + p_norm / s_mag * (1.0 - along))
	fx_per_omega = max(0.0, fx_per_sx) / _kappa_ref * _radius / denom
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

	# Low-speed static velocity damping so car comes cleanly to a halt without drifting
	var speed_blend: float = clamp(sqrt(v_long * v_long + v_lat * v_lat) / 0.25, 0.0, 1.0)
	if speed_blend < 1.0 and abs(v_wheel) < 0.15:
		var damp_scale: float = 1.0 - speed_blend
		fx -= v_long * fz * 0.8 * damp_scale
		fy -= v_lat * fz * 0.8 * damp_scale
