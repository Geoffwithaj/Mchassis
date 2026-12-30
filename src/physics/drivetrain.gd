class_name Drivetrain
extends RefCounted

## Electric RC motor + ESC + unconditionally-stable viscous/preload differential model.
## Supports FWD (M-05, M-07, 1:10 FWD Touring) and easily extends to RWD / AWD.

const DRIVE_EFFICIENCY := 0.90
const WHEEL_INERTIA_FREE := 0.000018   # Single un-driven wheel+tire rotational inertia (kg*m^2)
const BEARING_DRAG_NM := 0.0006        # Free-wheel bearing drag


static func step_drivetrain(
	state: VehicleState,
	cfg: ChassisConfig,
	throttle_cmd: float,
	brake_cmd: float,
	tire_fx: Array[float],
	dt: float
) -> void:
	var fdr: float = cfg.get_fdr()
	var r_front: float = cfg.get_tire_radius_m(true)
	var r_rear: float = cfg.get_tire_radius_m(false)

	var no_load_rpm: float = float(cfg.motor_data.get("no_load_rpm", 17200.0))
	var stall_torque: float = float(cfg.motor_data.get("stall_torque_nm", 0.165))
	var max_torque: float = float(cfg.motor_data.get("max_torque_nm", 0.145))
	var brake_torque: float = float(cfg.motor_data.get("brake_torque_nm", 0.180))
	var rotor_inertia: float = float(cfg.motor_data.get("rotor_inertia", 0.000005))

	# ESC punch (slew-rate / current ramp)
	var target_esc: float = throttle_cmd - brake_cmd
	var punch_rate: float = lerp(4.0, 22.0, clamp(cfg.esc_punch, 0.2, 1.0))
	state.esc_output = move_toward(state.esc_output, target_esc, punch_rate * dt)

	# Determine driven axle average speed
	var driven_indices: Array[int] = [0, 1]
	var free_indices: Array[int] = [2, 3]
	if cfg.drivetrain == "RWD":
		driven_indices = [2, 3]
		free_indices = [0, 1]
	elif cfg.drivetrain == "AWD":
		driven_indices = [0, 1, 2, 3]
		free_indices = []

	var avg_wheel_omega: float = 0.0
	for idx in driven_indices:
		avg_wheel_omega += state.wheel_omega[idx]
	avg_wheel_omega /= float(driven_indices.size())

	var motor_omega: float = avg_wheel_omega * fdr
	var no_load_omega: float = no_load_rpm * TAU / 60.0
	state.motor_rpm = abs(motor_omega) * 60.0 / TAU

	# Compute motor shaft torque (forward drive, drag brake at neutral, active brake / reverse)
	var motor_torque: float = 0.0
	if state.esc_output > 0.01:
		var back_emf_frac: float = clamp(motor_omega / max(no_load_omega, 1.0), -0.5, 1.2)
		var raw_t: float = state.esc_output * stall_torque * (1.0 - back_emf_frac)
		motor_torque = clamp(raw_t, -brake_torque, max_torque * cfg.esc_punch)
	elif state.esc_output < -0.01:
		var brk_strength: float = abs(state.esc_output)
		if not cfg.esc_reverse_enabled or avg_wheel_omega > 1.5:
			# Race Mode (Forward / Brake only): proportional stopping force, holds smoothly at 0 RPM
			if abs(avg_wheel_omega) > 0.35:
				motor_torque = -sign(avg_wheel_omega) * brk_strength * brake_torque
			else:
				motor_torque = -avg_wheel_omega * brk_strength * brake_torque * 3.0
		else:
			# Optional Practice Mode reverse (capped at 45% speed)
			var rev_frac: float = clamp(-motor_omega / max(no_load_omega * 0.45, 1.0), 0.0, 1.1)
			motor_torque = state.esc_output * stall_torque * 0.55 * (1.0 - rev_frac)
	else:
		# Neutral throttle -> ESC Drag Brake (critical for FWD corner-entry pitch & rotation!)
		if abs(avg_wheel_omega) > 0.25:
			motor_torque = -sign(avg_wheel_omega) * brake_torque * cfg.esc_drag_brake
		else:
			motor_torque = -avg_wheel_omega * brake_torque * cfg.esc_drag_brake * 4.0

	var total_axle_torque: float = motor_torque * fdr * DRIVE_EFFICIENCY
	var per_wheel_drive_torque: float = total_axle_torque / float(driven_indices.size())

	# Effective rotational inertia per driven wheel (includes half of reflected motor+geartrain inertia)
	var reflected_inertia: float = rotor_inertia * fdr * fdr
	var i_driven_wheel: float = WHEEL_INERTIA_FREE + reflected_inertia / float(driven_indices.size())

	# 1. Integrate provisional wheel angular velocities for driven wheels
	for idx in driven_indices:
		var r: float = r_front if idx < 2 else r_rear
		var ground_reaction_torque: float = tire_fx[idx] * r
		var drag_t: float = -sign(state.wheel_omega[idx]) * BEARING_DRAG_NM if abs(state.wheel_omega[idx]) > 0.1 else 0.0
		var net_t: float = per_wheel_drive_torque - ground_reaction_torque + drag_t
		state.wheel_omega[idx] += (net_t / i_driven_wheel) * dt
		# Prevent overshoot past motor speed cap
		var max_w_omega: float = (no_load_omega / fdr) * 1.15
		state.wheel_omega[idx] = clamp(state.wheel_omega[idx], -max_w_omega * 0.5, max_w_omega)

	# 2. Apply exact unconditionally-stable viscous + preload front differential coupling!
	#    Works cleanly from 1,000 cSt (light oil) up to 1,000,000+ cSt (putty) or locked Spool.
	if cfg.drivetrain == "FWD" or cfg.drivetrain == "AWD":
		_solve_axle_diff(state, 0, 1, i_driven_wheel, cfg.diff_oil_cst, cfg.diff_preload_nm, cfg.diff_spool, dt)
		state.diff_delta_rpm = abs(state.wheel_omega[0] - state.wheel_omega[1]) * 60.0 / TAU
	if cfg.drivetrain == "RWD" or cfg.drivetrain == "AWD":
		_solve_axle_diff(state, 2, 3, i_driven_wheel, 5000.0, 0.008, false, dt)

	# 3. Free-spinning (undriven) wheels
	for idx in free_indices:
		var r: float = r_front if idx < 2 else r_rear
		var ground_reaction_torque: float = tire_fx[idx] * r
		var drag_t: float = -sign(state.wheel_omega[idx]) * BEARING_DRAG_NM if abs(state.wheel_omega[idx]) > 0.1 else 0.0
		state.wheel_omega[idx] += ((-ground_reaction_torque + drag_t) / WHEEL_INERTIA_FREE) * dt
		state.wheel_omega[idx] = clamp(state.wheel_omega[idx], -450.0, 450.0)

	# 4. Update visual wheel spin angles
	for i in range(4):
		state.wheel_angle[i] = fmod(state.wheel_angle[i] + state.wheel_omega[i] * dt, TAU)


static func _solve_axle_diff(
	state: VehicleState,
	left_idx: int,
	right_idx: int,
	i_wheel: float,
	oil_cst: float,
	preload_nm: float,
	is_spool: bool,
	dt: float
) -> void:
	var wl: float = state.wheel_omega[left_idx]
	var wr: float = state.wheel_omega[right_idx]
	var avg_w: float = 0.5 * (wl + wr)

	if is_spool or oil_cst >= 2000000.0:
		state.wheel_omega[left_idx] = avg_w
		state.wheel_omega[right_idx] = avg_w
		return

	var dw: float = wl - wr
	# Map silicone oil cSt (1,000 -> 1,000,000) to viscous coupling coefficient C_oil (N*m*s/rad):
	#   1k cSt   -> 0.00012 (very open: inside tire spins up freely on hard corner exit)
	#   5k cSt   -> 0.00040 (light oil)
	#   100k cSt -> 0.0040  (classic M-05 club oil)
	#   300k cSt -> 0.0092  (M-07 carpet oil)
	#   500k cSt -> 0.0138  (heavy lock)
	#   1M cSt   -> 0.0235  (putty / near-spool)
	var c_oil: float = 0.00012 * pow(max(oil_cst, 500.0) / 1000.0, 0.765)

	# Exact analytical exponential decay of speed difference (conserves angular momentum)
	var decay: float = exp((-2.0 * c_oil / i_wheel) * dt)
	var dw_visc: float = dw * decay

	# Apply small O-ring/seal Coulomb preload, clamped so it cannot reverse sign
	var preload_dw: float = (2.0 * preload_nm / i_wheel) * dt
	var dw_final: float = sign(dw_visc) * max(0.0, abs(dw_visc) - preload_dw)

	state.wheel_omega[left_idx] = avg_w + 0.5 * dw_final
	state.wheel_omega[right_idx] = avg_w - 0.5 * dw_final
