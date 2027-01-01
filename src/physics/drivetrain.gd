class_name Drivetrain
extends RefCounted

## Electric RC motor + ESC + unconditionally-stable viscous/preload differential model.
## Supports FWD (M-05, M-07, 1:10 FWD Touring), RWD (M-06, Formula 1) and AWD (touring cars), where the
## belts or shaft tie the front and rear axles together and each has its own diff or spool.

const REVERSE_SPEED := 1.4    # Reverse button: top speed (m/s)
const REVERSE_ENGAGE := 0.4   # Fastest the car may still be rolling forward when it engages (m/s)
const REVERSE_BRAKE := 0.7     # Share of full braking until then
const REVERSE_BRAKE_RWD := 0.35 # Rear wheels alone would lock and spin the car
const REVERSE_TORQUE := 0.45  # Share of the motor's stall torque
const DRIVE_EFFICIENCY := 0.90
const WHEEL_INERTIA_FREE := 0.000018   # Single un-driven wheel+tire rotational inertia (kg*m^2)
const DRIVEN: Dictionary = {"FWD": [0, 1], "RWD": [2, 3], "AWD": [0, 1, 2, 3]}
const BEARING_DRAG_NM := 0.0006        # Free-wheel bearing drag


const FRICTION_BLEND := 0.5             # Dry friction fades out below this speed (rad/s)
const LOCKED := 0.1                     # Ties a spool's wheels together (N*m*s^2/rad, against about 0.0001 for a wheel)

# Scratch values per wheel for step_drivetrain()
static var _hold: Array[float] = [0.0, 0.0, 0.0, 0.0]
static var _push: Array[float] = [0.0, 0.0, 0.0, 0.0]
static var _free: Array[float] = [0.0, 0.0, 0.0, 0.0]
static var _react: Array[float] = [0.0, 0.0, 0.0, 0.0]


## Advances the wheels. tire_fx holds each tire's force if its wheel kept its speed, and is replaced by the force the
## wheels really felt, which is the one to push the car with. tire_slope is its change per rad/s of wheel speed.
static func step_drivetrain(
	state: VehicleState,
	cfg: ChassisConfig,
	throttle_cmd: float,
	brake_cmd: float,
	tire_fx: Array[float],
	tire_slope: Array[float],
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
	if throttle_cmd < 0.0: # Reverse button: the motor stops pushing forward at once
		state.esc_output = minf(state.esc_output, 0.0)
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
	if throttle_cmd < 0.0:
		# Reverse button: brakes while the car rolls forward, and backs up once it has nearly stopped
		var wheel_speed: float = avg_wheel_omega * (r_front if driven_indices[0] < 2 else r_rear)
		var rolling: float = -state.velocity.dot(Basis(state.orientation).z)
		if maxf(wheel_speed, rolling) < REVERSE_ENGAGE:
			motor_torque = state.esc_output * stall_torque * REVERSE_TORQUE * clamp(1.0 + wheel_speed / REVERSE_SPEED, 0.0, 1.0)
		else:
			holding_torque = brake_torque * max(cfg.esc_drag_brake, REVERSE_BRAKE_RWD if cfg.drivetrain == "RWD" else REVERSE_BRAKE)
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

	# Everything turning is solved together for the end of the substep: wheels, diffs, belts, motor and the tire forces that
	# push back on them. A tire is far too stiff for the wheel and the car to work out its force separately: wheels tied
	# by a spool or belts then kept some of the push that the car had already felt, or the other way round.
	#   i * w + drag * w = i * w_old + (motor and diff torque - r * fx) * dt,  fx = tire_fx + tire_slope * (w - w_old)
	for idx in range(4):
		var r: float = r_front if idx < 2 else r_rear
		var w: float = state.wheel_omega[idx]
		var friction: float = (BEARING_DRAG_NM + state.wheel_load_n[idx] * rolling_resistance * r) * dt
		_hold[idx] = WHEEL_INERTIA_FREE + r * tire_slope[idx] * dt + friction / max(abs(w), FRICTION_BLEND)
		_push[idx] = WHEEL_INERTIA_FREE * w + r * (tire_slope[idx] * w - tire_fx[idx]) * dt
		_free[idx] = _push[idx] / _hold[idx]

	var awd: bool = cfg.drivetrain == "AWD"
	var first: int = driven_indices[0]
	var last: int = driven_indices[-2] # Rear diff on AWD
	if awd:
		_solve_axle(state, 0, cfg.front_diff_oil_cst, cfg.diff_preload_nm, cfg.front_diff_spool, dt)
	_solve_axle(state, last, cfg.diff_oil_cst, cfg.diff_preload_nm, cfg.diff_spool, dt)

	# The motor turns at the average speed of its axle, and belts turn both axles at the same one. "give" is how much an
	# axle's average speed changes per unit of angular impulse on each of its wheels.
	var motor_side: float = 0.5 * rotor_inertia * fdr * fdr
	var stiff: float = motor_side
	var impulse: float = motor_side * avg_wheel_omega + 0.5 * motor_torque * fdr * DRIVE_EFFICIENCY * dt
	for a in range(first, last + 1, 2):
		var give: float = 0.5 * (_react[a] + _react[a + 1])
		stiff += 1.0 / give
		impulse += 0.5 * (_free[a] + _free[a + 1]) / give
	var speed: float = impulse / stiff
	if holding_torque > 0.0: # A brake can stop the wheels, never turn them back
		speed = move_toward(speed, 0.0, 0.5 * holding_torque * fdr * DRIVE_EFFICIENCY * dt / stiff)
	for a in range(first, last + 1, 2):
		var x: float = (speed - 0.5 * (_free[a] + _free[a + 1])) / (0.5 * (_react[a] + _react[a + 1]))
		_free[a] += _react[a] * x
		_free[a + 1] += _react[a + 1] * x

	for idx in range(4):
		var w: float = _free[idx]
		tire_fx[idx] += tire_slope[idx] * (w - state.wheel_omega[idx])
		state.wheel_omega[idx] = w
		state.wheel_angle[idx] = fmod(state.wheel_angle[idx] + w * dt, TAU)
	state.diff_delta_rpm = abs(state.wheel_omega[last] - state.wheel_omega[last + 1]) * 60.0 / TAU


## Left and right wheel speeds of an axle with its diff but no drive, into _free, and what each gains per unit of angular
## impulse on both, into _react.
static func _solve_axle(state: VehicleState, left: int, oil_cst: float, preload_nm: float, is_spool: bool, dt: float) -> void:
	var tie: float = LOCKED
	if not is_spool and oil_cst < 2000000.0:
		# Map silicone oil cSt (1,000 -> 1,000,000) to viscous coupling coefficient C_oil (N*m*s/rad):
		#   1k cSt   -> 0.00012 (very open: inside tire spins up freely on hard corner exit)
		#   5k cSt   -> 0.00040 (light oil)
		#   100k cSt -> 0.0040  (classic M-05 club oil)
		#   300k cSt -> 0.0092
		#   500k cSt -> 0.0138  (heavy lock)
		#   1M cSt   -> 0.0235  (putty / near-spool)
		var c_oil: float = 0.00012 * pow(max(oil_cst, 500.0) / 1000.0, 0.765)
		var slip: float = abs(state.wheel_omega[left] - state.wheel_omega[left + 1])
		tie = min((c_oil + preload_nm / max(slip, FRICTION_BLEND)) * dt, LOCKED)
	var hl: float = _hold[left]
	var hr: float = _hold[left + 1]
	var det: float = hl * hr + tie * (hl + hr)
	var pl: float = _push[left]
	var pr: float = _push[left + 1]
	_free[left] = (pl * (hr + tie) + pr * tie) / det
	_free[left + 1] = (pr * (hl + tie) + pl * tie) / det
	_react[left] = (hr + 2.0 * tie) / det
	_react[left + 1] = (hl + 2.0 * tie) / det
