class_name Drivetrain
extends RefCounted

## Electric RC motor + ESC + unconditionally-stable viscous/preload differential model.
## Supports FWD (M-05, M-07, 1:10 FWD Touring), RWD (M-06, Formula 1) and AWD (touring cars), where the
## belts or shaft tie the front and rear axles together and each has its own diff or spool.

const REVERSE_SPEED := 1.4    # Reverse button: top speed (m/s)
const REVERSE_ENGAGE := 0.4   # Fastest the car may still be rolling forward when it engages (m/s)
const REVERSE_BRAKE := 0.35    # Share of full braking while it waits for that
const REVERSE_TORQUE := 0.45  # Share of the motor's stall torque
const DRIVE_EFFICIENCY := 0.90
const WHEEL_INERTIA_FREE := 0.000018   # Single un-driven wheel+tire rotational inertia (kg*m^2)
const DRIVEN: Dictionary = {"FWD": [0, 1], "RWD": [2, 3], "AWD": [0, 1, 2, 3]}
const BEARING_DRAG_NM := 0.0006        # Free-wheel bearing drag


static func step_drivetrain(
	state: VehicleState,
	cfg: ChassisConfig,
	throttle_cmd: float,
	brake_cmd: float,
	tire_fx: Array[float],
	tire_fx_per_omega: Array[float],
	rolling_omega: Array[float],
	rolling_step: Array[float],
	rolling_resistance: float,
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
	var driven_indices: Array = DRIVEN.get(cfg.drivetrain, DRIVEN["FWD"])

	var avg_wheel_omega: float = 0.0
	for idx in driven_indices:
		avg_wheel_omega += state.wheel_omega[idx]
	avg_wheel_omega /= float(driven_indices.size())

	var motor_omega: float = avg_wheel_omega * fdr
	var no_load_omega: float = no_load_rpm * TAU / 60.0
	state.motor_rpm = abs(motor_omega) * 60.0 / TAU

	# Motor shaft torque: motor_torque drives the axle, holding_torque only ever opposes its rotation
	# (brake / drag brake). They are kept apart because a brake must stop a wheel, never reverse it.
	var motor_torque: float = 0.0
	var holding_torque: float = 0.0
	if throttle_cmd < 0.0 and state.esc_output < 0.0:
		# Reverse button: slows the car lightly, and backs up once it has nearly stopped
		var wheel_speed: float = avg_wheel_omega * (r_front if driven_indices[0] < 2 else r_rear)
		if wheel_speed < REVERSE_ENGAGE:
			motor_torque = state.esc_output * stall_torque * REVERSE_TORQUE * clamp(1.0 + wheel_speed / REVERSE_SPEED, 0.0, 1.0)
		else:
			holding_torque = brake_torque * max(cfg.esc_drag_brake, REVERSE_BRAKE)
	elif state.esc_output > 0.01:
		var back_emf_frac: float = clamp(motor_omega / max(no_load_omega, 1.0), -0.5, 1.2)
		var raw_t: float = state.esc_output * stall_torque * (1.0 - back_emf_frac)
		motor_torque = clamp(raw_t, -brake_torque, max_torque * cfg.esc_punch)
	elif state.esc_output < -0.01:
		var brk_strength: float = abs(state.esc_output)
		if not cfg.esc_reverse_enabled or avg_wheel_omega > 1.5:
			# Race Mode (Forward / Brake only): proportional stopping force, holds at 0 RPM
			holding_torque = brk_strength * brake_torque * cfg.esc_brake_strength
		else:
			# Optional Practice Mode reverse (capped at 45% speed)
			var rev_frac: float = clamp(-motor_omega / max(no_load_omega * 0.45, 1.0), 0.0, 1.1)
			motor_torque = state.esc_output * stall_torque * 0.55 * (1.0 - rev_frac)
	else:
		# Neutral throttle -> ESC Drag Brake (critical for FWD corner-entry pitch & rotation!)
		holding_torque = brake_torque * cfg.esc_drag_brake

	var torque_per_wheel: float = fdr * DRIVE_EFFICIENCY / float(driven_indices.size())
	var drive_torque: float = motor_torque * torque_per_wheel

	# Effective rotational inertia per driven wheel (includes half of reflected motor+geartrain inertia)
	var reflected_inertia: float = rotor_inertia * fdr * fdr
	var i_driven_wheel: float = WHEEL_INERTIA_FREE + reflected_inertia / float(driven_indices.size())

	# 1. Integrate wheel speeds. The tire force is treated implicitly: near standstill it is far too
	#    stiff for an explicit step, which left parked wheels buzzing and braked cars creeping.
	#    Only wheel speed change relative to the accelerating car alters slip, hence rolling_step.
	#    For the same reason tire force may bring a wheel up to rolling speed, but not past it.
	var max_w_omega: float = (no_load_omega / fdr) * 1.15
	var driven_response: float = 0.0
	for idx in range(4):
		var driven: bool = idx in driven_indices
		var r: float = r_front if idx < 2 else r_rear
		var response: float = dt / ((i_driven_wheel if driven else WHEEL_INERTIA_FREE) + tire_fx_per_omega[idx] * r * dt)
		var w: float = state.wheel_omega[idx]
		var to_rolling: float = abs(rolling_omega[idx] + rolling_step[idx] - w)
		w += clamp((tire_fx_per_omega[idx] * rolling_step[idx] - tire_fx[idx]) * r * response, -to_rolling, to_rolling)
		if driven:
			w += drive_torque * response
		w = move_toward(w, 0.0, (BEARING_DRAG_NM + state.wheel_load_n[idx] * rolling_resistance * r) * response)
		if driven:
			driven_response += response
			w = clamp(w, -max_w_omega * 0.5, max_w_omega) # Prevent overshoot past motor speed cap
		else:
			w = clamp(w, -450.0, 450.0)
		state.wheel_omega[idx] = w

	# The brake holds the motor, i.e. the average speed of the driven wheels (the diff can still differentiate)
	if holding_torque > 0.0:
		var avg_after: float = 0.0
		for idx in driven_indices:
			avg_after += state.wheel_omega[idx]
		avg_after /= float(driven_indices.size())
		var max_change: float = holding_torque * torque_per_wheel * driven_response / float(driven_indices.size())
		var change: float = move_toward(avg_after, 0.0, max_change) - avg_after
		for idx in driven_indices:
			state.wheel_omega[idx] += change

	# 2. Apply exact unconditionally-stable viscous + preload differential coupling!
	#    Works cleanly from 1,000 cSt (light oil) up to 1,000,000+ cSt (putty) or locked Spool.
	if cfg.drivetrain == "AWD":
		# The belts turn both axles at the same speed, passing torque to whichever end has grip
		var lead: float = 0.25 * (state.wheel_omega[0] + state.wheel_omega[1] - state.wheel_omega[2] - state.wheel_omega[3])
		for idx in range(4):
			state.wheel_omega[idx] += -lead if idx < 2 else lead
		_solve_axle_diff(state, 0, 1, i_driven_wheel, cfg.front_diff_oil_cst, cfg.diff_preload_nm, cfg.front_diff_spool, dt)
		_solve_axle_diff(state, 2, 3, i_driven_wheel, cfg.diff_oil_cst, cfg.diff_preload_nm, cfg.diff_spool, dt)
	else:
		_solve_axle_diff(state, driven_indices[0], driven_indices[1], i_driven_wheel, cfg.diff_oil_cst, cfg.diff_preload_nm, cfg.diff_spool, dt)
	var l: int = driven_indices[-2] # Rear diff on AWD
	state.diff_delta_rpm = abs(state.wheel_omega[l] - state.wheel_omega[l + 1]) * 60.0 / TAU

	# 3. Update visual wheel spin angles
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
