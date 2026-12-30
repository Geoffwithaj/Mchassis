class_name TireModel
extends RefCounted

## Combined-slip Pacejka Magic Formula tire model calibrated for 1:10 RC rubber
## (60D treaded, 55D low-profile slicks, 63mm touring slicks) on carpet & asphalt.
##
## Wheel local convention:
##   v_long > 0 : moving forward along wheel heading
##   v_lat  > 0 : moving right relative to wheel heading
##   Returns Dictionary: {fx, fy, slip_ratio, slip_angle, sidewall_jacking_nm}

const V_MIN_SLIP := 0.55       # Low-speed regularization (m/s) prevents 0-speed numerical chatter
const REF_CORNER_LOAD := 3.2   # Nominal static corner load ~3.2 N (1.3 kg * 9.81 / 4)


static func compute_forces(
	fz: float,
	v_long: float,
	v_lat: float,
	wheel_omega: float,
	tire_radius: float,
	effective_camber_rad: float,
	tire_data: Dictionary,
	surface_data: Dictionary,
	sidewall_glued: bool,
	is_front: bool,
	grip_zone_scale: float
) -> Dictionary:
	if fz <= 0.001:
		return {
			"fx": 0.0,
			"fy": 0.0,
			"slip_ratio": 0.0,
			"slip_angle": 0.0,
			"sidewall_jacking": 0.0
		}

	var mu_base: float = float(surface_data.get("mu_base", 1.25))
	var stiff_scale: float = float(surface_data.get("cornering_stiffness_scale", 1.0))
	var roll_bite: float = float(surface_data.get("traction_roll_bite", 1.0))

	var tire_grip: float = float(tire_data.get("grip_multiplier", 1.0))
	var peak_alpha_rad: float = deg_to_rad(float(tire_data.get("peak_slip_angle_deg", 9.5)))
	var peak_kappa: float = float(tire_data.get("peak_slip_ratio", 0.14))
	var B: float = float(tire_data.get("pacejka_b", 1.35)) * stiff_scale
	var C: float = float(tire_data.get("pacejka_c", 1.48))
	var E: float = float(tire_data.get("pacejka_e", -0.25))
	var load_sens: float = float(tire_data.get("load_sensitivity", 0.10))
	var sidewall_bite: float = float(tire_data.get("sidewall_bite_factor", 1.0))

	# Front sidewall CA glue rounds off the initial carpet bite spike and prevents sidewall tuck-under
	var glue_lat_scale: float = 1.0
	if sidewall_glued and is_front:
		sidewall_bite *= 0.42
		B *= 0.88
		glue_lat_scale = 0.94

	# Tire load sensitivity: heavier vertical load slightly lowers peak friction coefficient
	var load_ratio: float = clamp(fz / REF_CORNER_LOAD, 0.25, 3.0)
	var mu_eff: float = mu_base * tire_grip * grip_zone_scale * pow(load_ratio, -load_sens)

	# Slip ratio & slip angle with smooth low-speed denominator
	var v_wheel: float = wheel_omega * tire_radius
	var denom: float = max(abs(v_long), V_MIN_SLIP)
	var slip_ratio: float = clamp((v_wheel - v_long) / denom, -2.5, 2.5)
	var slip_angle: float = -atan2(v_lat, denom)

	# Normalized combined slip vector (friction circle coupling)
	var sx: float = slip_ratio / max(peak_kappa, 0.04)
	var sy: float = tan(clamp(slip_angle, -1.25, 1.25)) / max(tan(peak_alpha_rad), 0.05)
	var s_mag: float = sqrt(sx * sx + sy * sy)

	if s_mag < 0.00001:
		return {
			"fx": 0.0,
			"fy": 0.0,
			"slip_ratio": slip_ratio,
			"slip_angle": slip_angle,
			"sidewall_jacking": 0.0
		}

	# Pacejka Magic Formula normalized force magnitude
	var bs: float = B * s_mag
	var p_norm: float = sin(C * atan(bs - E * (bs - atan(bs))))

	# Optimal camber (~1.5-2.0 deg negative on outside wheel) preserves contact patch;
	# positive camber from excessive roll hurts lateral grip
	var camber_deg: float = rad_to_deg(effective_camber_rad)
	var camber_factor: float = clamp(1.0 - 0.018 * abs(camber_deg + 1.5), 0.80, 1.03)

	var f_total: float = mu_eff * fz * p_norm
	var fx: float = f_total * (sx / s_mag)
	var fy: float = f_total * (sy / s_mag) * camber_factor * glue_lat_scale

	# Carpet sidewall tuck-under overturning moment (primary driver of RC black-carpet traction roll):
	# Tall unglued 60D sidewalls catch carpet weave above ~1.05G, creating a sharp overturning couple
	# that CA sidewall glue, lower CG (M-07), lower ride height, or 55D low-profile slicks tame.
	var lat_g_local: float = abs(fy) / max(fz, 0.5)
	var tuck_onset: float = max(0.0, lat_g_local - 1.04)
	var sidewall_jacking: float = sign(fy) * tuck_onset * fz * 0.072 * sidewall_bite * roll_bite * (1.25 if is_front else 0.70)

	# Low-speed static velocity damping so car comes cleanly to a halt without drifting
	var speed_blend: float = clamp(sqrt(v_long * v_long + v_lat * v_lat) / 0.25, 0.0, 1.0)
	if speed_blend < 1.0 and abs(v_wheel) < 0.15:
		var damp_scale: float = 1.0 - speed_blend
		fx -= v_long * fz * 0.8 * damp_scale
		fy -= v_lat * fz * 0.8 * damp_scale

	return {
		"fx": fx,
		"fy": fy,
		"slip_ratio": slip_ratio,
		"slip_angle": slip_angle,
		"sidewall_jacking": sidewall_jacking
	}
