class_name RCPhysicsSolver
extends RefCounted

## Custom 500 Hz 6-DOF rigid-body RC vehicle physics solver.
## Designed specifically for 1:10 M-Chassis & FWD RC cars (1.25-1.35 kg).
##
## Features:
##   - 500 Hz fixed substepping (dt = 0.002 s) for stiff RC wheel rates (~8-11 Hz)
##   - Accurate front/rear weight transfer, droop/downstops, ride height, bump stops
##   - Anti-roll bars, roll center geometry, camber gain, carpet traction roll
##   - Combined-slip Pacejka tires + unconditionally-stable viscous/preload front diff
##   - Smooth 500 Hz analytic barrier collision + apex disc curb disturbances

const SUBSTEP_DT := 0.002        # 500 Hz
const GRAVITY := 9.81
const MAX_FRAME_DT := 0.1        # Longest frame simulated in full (10 fps); slower frames run in slow motion
const AIR_DENSITY := 1.225

var _accumulator: float = 0.0

# Setup-derived constants, refreshed once per step() because the setup cannot change mid-frame.
# Reading them from the config dictionaries every substep dominated the solver's cost.
var _mass: float
var _inertia: Vector3
var _inv_inertia: Vector3
var _half_track: Array[float] = [0.0, 0.0]
var _cg_h: float
var _corner_local: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _bumper_local: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
# Per-axle values, index 0 = front, 1 = rear
var _k_wheel: Array[float] = [0.0, 0.0]
var _static_fz: Array[float] = [0.0, 0.0]
var _droop: Array[float] = [0.0, 0.0]
var _ride: Array[float] = [0.0, 0.0]
var _radius: Array[float] = [0.0, 0.0]
var _damp_bump: Array[float] = [0.0, 0.0]
var _damp_rebound: Array[float] = [0.0, 0.0]
var _arb: Array[float] = [0.0, 0.0]
var _camber: Array[float] = [0.0, 0.0]
var _roll_center: Array[float] = [0.0, 0.0]
var _bump_amp: float
var _roll_res_coeff: float
var _drag_area: float
var _downforce_area: float
# Pan car rear: a solid axle in a pod that pitches and rolls against its own springs. See _pod_loads()
var _pod: bool
var _pod_heave_k: float
var _pod_heave_c: float
var _pod_roll_k: float
var _pod_roll_c: float
var _pod_friction: float
var _pod_thrust_lift: float  # Load added per newton of thrust: the pod pivots above the ground
var _pod_mass_lift: float    # Load added per m/s^2 of forward acceleration, from the pod's own mass
var _pod_roll_axis: float
var _pod_mass_roll: float    # Overturning torque per m/s^2 of sideways acceleration, from the pod's own mass
var _pod_tuck: float         # Overturning torque from the rear sidewalls digging in, previous substep
var _caster_tan: float
var _tires: Array[TireModel] = [TireModel.new(), TireModel.new()]
# Dirt circuits with some asphalt: the same tires on asphalt, and how much of it is under each wheel (0 to 1)
var _paved_tires: Array[TireModel] = [TireModel.new(), TireModel.new()]
var _paved: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _mixed: bool = false
var _paved_bump_amp: float
var _paved_roll_res: float

# Substep scratch buffers, reused to avoid allocating at 500 Hz
var _dists: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _susp: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _grip: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _tire_fx: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _tire_slope: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _settle_speed: float # Below this (m/s) tire force builds up over several substeps. See _prepare()
var _wheel_fwd: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _contact: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _last_force_w: Vector3
# Hilly tracks only: which way the ground faces under each wheel, and how much rough ground holds the wheel back
var _relief: bool = false
var _normal: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
var _soft: Array[float] = [0.0, 0.0, 0.0, 0.0]


## Advances the car by frame_dt and returns the simulated time (s), which the lap clock should use.
## throttle_cmd is 0..1, or below 0 while the reverse button is held.
func step(
	state: VehicleState,
	cfg: ChassisConfig,
	track: TrackData,
	steer_cmd: float,
	throttle_cmd: float,
	brake_cmd: float,
	frame_dt: float
) -> float:
	_accumulator += min(frame_dt, MAX_FRAME_DT)
	var substeps: int = int(_accumulator / SUBSTEP_DT)
	if substeps > 0:
		_relief = track != null and track.has_relief
		_mixed = track != null and track.has_tarmac
		_prepare(cfg, cfg.surface_catalog[track.tarmac_surface_id] if _mixed else {})
		if track != null:
			var reach: float = 0.4 + (state.velocity.length() + 3.0) * substeps * SUBSTEP_DT
			track.set_active_region(state.position.x, state.position.z, reach)
		for _i in range(substeps):
			_substep(state, cfg, track, steer_cmd, throttle_cmd, brake_cmd, SUBSTEP_DT)
		_accumulator -= substeps * SUBSTEP_DT
		_update_telemetry(state, cfg, Basis(state.orientation), _last_force_w)
	state.update_render_pose(_accumulator)
	return substeps * SUBSTEP_DT


func _prepare(cfg: ChassisConfig, tarmac: Dictionary) -> void:
	_mass = cfg.mass_kg
	_inertia = cfg.get_inertia_tensor()
	_inv_inertia = Vector3(1.0 / _inertia.x, 1.0 / _inertia.y, 1.0 / _inertia.z)
	_half_track[0] = cfg.get_track_width_m() * 0.5
	_half_track[1] = cfg.get_track_width_rear_m() * 0.5
	_cg_h = cfg.get_cg_height_m()

	var a_front: float = cfg.get_front_axle_dist_m()
	var b_rear: float = cfg.get_rear_axle_dist_m()
	_corner_local[0] = Vector3(-_half_track[0], 0.0, -a_front) # FL
	_corner_local[1] = Vector3(_half_track[0], 0.0, -a_front)  # FR
	_corner_local[2] = Vector3(-_half_track[1], 0.0, b_rear)   # RL
	_corner_local[3] = Vector3(_half_track[1], 0.0, b_rear)    # RR

	var half_w: float = cfg.get_overall_width_m() * 0.5
	var half_l: float = cfg.get_half_length_m()
	_bumper_local[0] = Vector3(-half_w, 0.0, -half_l)
	_bumper_local[1] = Vector3(half_w, 0.0, -half_l)
	_bumper_local[2] = Vector3(-half_w, 0.0, half_l)
	_bumper_local[3] = Vector3(half_w, 0.0, half_l)

	var settle := Vector2.ZERO
	for ax in range(2):
		var is_front: bool = ax == 0
		_k_wheel[ax] = cfg.get_wheel_rate_n_per_m(is_front)
		_static_fz[ax] = 0.5 * _mass * GRAVITY * (cfg.front_weight_bias if is_front else 1.0 - cfg.front_weight_bias)
		_droop[ax] = (cfg.droop_front_mm if is_front else cfg.droop_rear_mm) * 0.001
		_ride[ax] = (cfg.ride_height_front_mm if is_front else cfg.ride_height_rear_mm) * 0.001
		_radius[ax] = cfg.get_tire_radius_m(is_front)
		_damp_bump[ax] = cfg.get_damping_ns_per_m(is_front, false)
		_damp_rebound[ax] = cfg.get_damping_ns_per_m(is_front, true)
		_arb[ax] = cfg.get_arb_stiffness_n_per_m(is_front)
		_camber[ax] = cfg.camber_front_deg if is_front else cfg.camber_rear_deg
		_roll_center[ax] = (cfg.roll_center_front_mm if is_front else cfg.roll_center_rear_mm) * 0.001
		_tires[ax].configure(
			cfg.front_tire_data if is_front else cfg.rear_tire_data,
			cfg.surface_data, _radius[ax], is_front, cfg.front_sidewall_glue, cfg.get_sauce_grip(),
			cfg.sauce_front_width if is_front else 1.0
		)
		if _mixed:
			_paved_tires[ax].configure(
				cfg.front_tire_data if is_front else cfg.rear_tire_data,
				tarmac, _radius[ax], is_front, cfg.front_sidewall_glue, cfg.get_sauce_grip(),
				cfg.sauce_front_width if is_front else 1.0
			)
		# The slower the car, the stiffer a tire is against sliding. Below this speed (about walking pace) its force would
		# throw the car back past standing still within one substep, which left coasting cars buzzing and creeping.
		# There the force builds up over the first few millimetres rolled, as on a real tire, only sooner.
		var arm: float = a_front if is_front else b_rear
		var give: float = 1.0 / _mass + arm * arm * _inv_inertia.y + _cg_h * _cg_h * _inv_inertia.z
		var stiffness: Vector2 = _tires[ax].grip_stiffness(_static_fz[ax])
		if _mixed:
			stiffness = stiffness.max(_paved_tires[ax].grip_stiffness(_static_fz[ax]))
		settle += 2.0 * SUBSTEP_DT * stiffness * Vector2(1.0 / _mass, give)
	_settle_speed = max(settle.x, settle.y)
	var aero: Array = cfg.get_aero()
	_drag_area = aero[0]
	_downforce_area = aero[1]
	_caster_tan = tan(deg_to_rad(cfg.caster_deg))
	_pod = not cfg.pod.is_empty()
	if _pod:
		var p: Dictionary = cfg.get_pod_constants()
		_pod_heave_k = p["heave_k"]
		_pod_heave_c = p["heave_c"]
		_pod_roll_k = p["roll_k"]
		_pod_roll_c = p["roll_c"]
		_pod_friction = p["friction"]
		_pod_thrust_lift = p["pivot_height"] / p["reach"]
		_pod_mass_lift = p["mass"] * (p["cg_height"] - p["pivot_height"]) / p["reach"]
		_pod_roll_axis = p["roll_axis"]
		_pod_mass_roll = p["mass"] * (p["cg_height"] - p["roll_axis"])
	_bump_amp = float(cfg.surface_data.get("bump_amplitude_mm", 0.2)) * 0.001
	_roll_res_coeff = float(cfg.surface_data.get("rolling_resistance", 0.018))
	if _mixed:
		_paved_bump_amp = float(tarmac.get("bump_amplitude_mm", 0.2)) * 0.001
		_paved_roll_res = float(tarmac.get("rolling_resistance", 0.018))


func _substep(
	state: VehicleState,
	cfg: ChassisConfig,
	track: TrackData,
	steer_cmd: float,
	throttle_cmd: float,
	brake_cmd: float,
	dt: float
) -> void:
	# 1. Servo transit speed (rate-limited steering)
	var max_steer_rad: float = deg_to_rad(cfg.max_steer_deg)
	var rad_per_sec: float = deg_to_rad(60.0) / max(cfg.servo_speed_s60, 0.02)
	var norm_rate: float = rad_per_sec / max(max_steer_rad, 0.1)
	state.steer_angle_norm = move_toward(state.steer_angle_norm, clamp(steer_cmd, -1.0, 1.0), norm_rate * dt)

	# 2. Basis & chassis geometry
	var basis := Basis(state.orientation)
	var up_w: Vector3 = basis.y
	var back_w: Vector3 = basis.z

	var mass: float = _mass
	var inv_mass: float = 1.0 / mass

	# Steering angles with Ackermann + static toe
	var base_steer: float = state.steer_angle_norm * max_steer_rad
	var toe_f_rad: float = deg_to_rad(cfg.toe_front_deg)
	var toe_r_rad: float = deg_to_rad(cfg.toe_rear_deg)
	# Positive steer = turning Right -> FR is inner wheel (turns tighter), FL is outer
	var ack_boost: float = 1.0 + cfg.ackermann * 0.28 * abs(state.steer_angle_norm)
	var ack_reduce: float = 1.0 - cfg.ackermann * 0.14 * abs(state.steer_angle_norm)
	var fl_steer: float = base_steer * (ack_boost if base_steer < 0.0 else ack_reduce) + toe_f_rad
	var fr_steer: float = base_steer * (ack_boost if base_steer > 0.0 else ack_reduce) - toe_f_rad
	# Rear toe-in (+): RL points slightly right (+), RR points slightly left (-)
	state.wheel_steer_rad[0] = fl_steer
	state.wheel_steer_rad[1] = fr_steer
	state.wheel_steer_rad[2] = toe_r_rad
	state.wheel_steer_rad[3] = -toe_r_rad

	# 3. Check flipped / roof contact state
	var total_force_w := Vector3(0.0, -mass * GRAVITY, 0.0)
	var total_torque_w := Vector3.ZERO
	state.chassis_bottomed = false
	state.wall_contact = false

	if up_w.y < 0.30:
		state.is_flipped = true
		state.flipped_timer += dt
		# Roof / body tumble ground collision so car slides realistically to a halt
		var roof_radius: float = 0.052
		var ground_y: float = track.get_ground_height(state.position.x, state.position.z) if track != null else 0.0
		var pen: float = (ground_y + roof_radius) - state.position.y
		if pen > 0.0:
			var f_roof: float = pen * 950.0 - state.velocity.y * 28.0
			total_force_w.y += max(0.0, f_roof)
			# Body sliding friction & angular damping on carpet
			var horiz_v := Vector3(state.velocity.x, 0.0, state.velocity.z)
			total_force_w -= horiz_v * 6.5
			total_torque_w -= state.angular_velocity * 0.08
		for i in range(4):
			state.wheel_grounded[i] = false
			state.wheel_load_n[i] = 0.0
			state.wheel_fx[i] = 0.0
			state.wheel_fy[i] = 0.0
		_integrate_body(state, basis, total_force_w, total_torque_w, inv_mass, dt)
		_resolve_track_walls(state, track)
		_last_force_w = total_force_w
		return
	else:
		state.is_flipped = false
		state.flipped_timer = 0.0

	# 4. Per-corner suspension, droop stops, bump stops & anti-roll bars
	var up_cos: float = max(up_w.y, 0.35)

	for i in range(4):
		var ax: int = i >> 1
		var fz0: float = _static_fz[ax]

		var world_attach: Vector3 = state.position + basis * _corner_local[i]
		var gh: float = 0.0
		_grip[i] = 1.0
		if track != null and track.has_active_discs():
			gh = track.get_ground_height(world_attach.x, world_attach.z)
			_grip[i] = track.get_grip_scale(world_attach.x, world_attach.z)
			if _relief: # Measure along the car's own upright to the slope, not to level ground
				_normal[i] = track.ground_normal
				_soft[i] = track.ground_drag
				_paved[i] = track.ground_paved
				gh = world_attach.y - (world_attach.y - gh) * _normal[i].y / max(up_w.dot(_normal[i]), 0.35) * up_cos
		# Micro surface texture variation (carpet seam / asphalt aggregate)
		if _bump_amp > 0.0:
			gh += (lerp(_bump_amp, _paved_bump_amp, _paved[i]) if _mixed else _bump_amp) * sin(world_attach.x * 13.7 + world_attach.z * 9.3) * 0.5

		var dist_to_ground: float = (world_attach.y - gh) / up_cos
		var max_ext: float = _cg_h + _droop[ax]
		_dists[i] = dist_to_ground
		if _pod and ax == 1:
			continue

		if dist_to_ground >= max_ext:
			state.wheel_grounded[i] = false
			state.wheel_compression[i] = 0.0
			_susp[i] = 0.0
			state.wheel_prev_dist[i] = max_ext
			state.wheel_hub_local_y[i] = -(max_ext - _radius[ax])
		else:
			state.wheel_grounded[i] = true
			state.wheel_compression[i] = max_ext - dist_to_ground
			# Suspension velocity: positive = compressing (dist shrinking)
			var comp_vel: float = (state.wheel_prev_dist[i] - dist_to_ground) / dt
			state.wheel_prev_dist[i] = dist_to_ground

			# Spring calibrated so at static ride height (dist == cg_h), F_spring == fz0
			var f_spring: float = fz0 + _k_wheel[ax] * (_cg_h - dist_to_ground)
			var f_damp: float = (_damp_rebound[ax] if comp_vel < 0.0 else _damp_bump[ax]) * comp_vel
			var f_total_susp: float = f_spring + f_damp

			# Chassis bottom-out bump stop (when dist_to_ground < cg_h - ride height)
			var min_dist: float = _cg_h - _ride[ax]
			if dist_to_ground < min_dist:
				f_total_susp += (min_dist - dist_to_ground) * 18000.0 + max(0.0, comp_vel) * 45.0
				state.chassis_bottomed = true

			_susp[i] = max(0.0, f_total_susp)
			state.wheel_hub_local_y[i] = -(dist_to_ground - _radius[ax])

	if _pod:
		_pod_loads(state, basis, inv_mass, dt)

	# Anti-roll bars (sway bars): transfer vertical load between Left and Right on each axle
	for ax in range(2):
		var l: int = ax * 2
		if state.wheel_grounded[l] and state.wheel_grounded[l + 1] and _arb[ax] > 0.0 and not (_pod and ax == 1):
			var f_arb: float = _arb[ax] * (state.wheel_compression[l] - state.wheel_compression[l + 1])
			_susp[l] = max(0.0, _susp[l] + f_arb)
			_susp[l + 1] = max(0.0, _susp[l + 1] - f_arb)

	# 5. Tire Forces (Combined-Slip Pacejka) + Roll Center & Sidewall Jacking
	var ground_up := Vector3.UP
	if _relief:
		ground_up = (_normal[0] + _normal[1] + _normal[2] + _normal[3]).normalized()
	var local_up_in_horiz: Vector3 = basis.inverse() * ground_up
	var roll_rad: float = atan2(local_up_in_horiz.x, max(local_up_in_horiz.y, 0.01))

	var sidewall_roll_torque_local_z: float = 0.0
	var rear_tuck: float = 0.0

	for i in range(4):
		var ax: int = i >> 1
		var is_left: bool = (i & 1) == 0
		var fz: float = _susp[i]
		_tire_fx[i] = 0.0
		_tire_slope[i] = 0.0
		state.wheel_load_n[i] = fz

		if not state.wheel_grounded[i] or fz <= 0.001:
			state.wheel_fx[i] = 0.0
			state.wheel_fy[i] = 0.0
			state.wheel_slip_angle[i] = 0.0
			state.wheel_slip_ratio[i] = 0.0
			continue

		# Contact patch world point (directly below attach at ground height)
		var r_cp_local := Vector3(_corner_local[i].x, -_dists[i], _corner_local[i].z)
		var r_cp_world: Vector3 = basis * r_cp_local
		state.wheel_contact_world[i] = state.position + r_cp_world

		# Apply vertical suspension force at corner attach
		var f_normal_w: Vector3 = up_w * fz
		total_force_w += f_normal_w
		var r_susp_world: Vector3 = basis * _corner_local[i]
		total_torque_w += r_susp_world.cross(f_normal_w)

		# Contact patch velocity in world frame
		var v_cp_w: Vector3 = state.velocity + state.angular_velocity.cross(r_cp_world)

		# Wheel heading basis projected onto horizontal ground plane
		var steer_r: float = state.wheel_steer_rad[i]
		var w_fwd_local := Vector3(sin(steer_r), 0.0, -cos(steer_r))
		var w_right_local := Vector3(cos(steer_r), 0.0, sin(steer_r))
		var w_fwd_w: Vector3 = (basis * w_fwd_local)
		var w_right_w: Vector3 = (basis * w_right_local)
		if _relief:
			w_fwd_w -= _normal[i] * w_fwd_w.dot(_normal[i])
			w_right_w -= _normal[i] * w_right_w.dot(_normal[i])
			if _soft[i] > 0.0: # Grass and soft ground hold the wheel back
				var slide_v: Vector3 = v_cp_w - _normal[i] * v_cp_w.dot(_normal[i])
				var hold: Vector3 = slide_v * (-_soft[i] * fz / max(slide_v.length(), 0.5))
				total_force_w += hold
				total_torque_w += r_cp_world.cross(hold)
		else:
			w_fwd_w.y = 0.0
			w_right_w.y = 0.0
		w_fwd_w = w_fwd_w.normalized()
		w_right_w = w_right_w.normalized()

		var v_long: float = v_cp_w.dot(w_fwd_w)
		var v_lat: float = v_cp_w.dot(w_right_w)

		# Dynamic camber (static + roll + bump camber gain)
		var bump_mm: float = (_cg_h - _dists[i]) * 1000.0
		# Positive roll_rad = car rolling left (right turn) -> left (outside) wheel tilts more positive
		var roll_sign: float = 1.0 if is_left else -1.0
		var eff_camber_deg: float = _camber[ax] + roll_sign * rad_to_deg(roll_rad) - cfg.camber_gain_deg_per_mm * bump_mm
		if _pod and ax == 1:
			eff_camber_deg = _camber[ax] # The axle stays square to the ground
		elif _caster_tan > 0.0 and ax == 0:
			# Steering right (+) leans both tires right: the left, outside one gains negative camber
			eff_camber_deg -= roll_sign * rad_to_deg(sin(steer_r)) * _caster_tan

		var tire: TireModel = _tires[ax]
		tire.compute_forces(fz, v_long, v_lat, state.wheel_omega[i], eff_camber_deg, _grip[i], is_left)
		var fx: float = tire.fx
		var fy: float = tire.fy
		var slope: float = tire.fx_per_omega
		var tuck: float = tire.sidewall_jacking
		if _mixed and _paved[i] > 0.0: # Across a join the tire goes over from one surface to the other gradually
			var paved_tire: TireModel = _paved_tires[ax]
			paved_tire.compute_forces(fz, v_long, v_lat, state.wheel_omega[i], eff_camber_deg, _grip[i], is_left)
			fx = lerp(fx, paved_tire.fx, _paved[i])
			fy = lerp(fy, paved_tire.fy, _paved[i])
			slope = lerp(slope, paved_tire.fx_per_omega, _paved[i])
			tuck = lerp(tuck, paved_tire.sidewall_jacking, _paved[i])
		# Slip is against the ground speed at the end of the substep, going by the car's last acceleration
		fx -= slope * _last_force_w.dot(w_fwd_w) * inv_mass * dt / _radius[ax]
		var rolling: float = max(abs(v_long), TireModel.V_MIN_SLIP)
		if rolling < _settle_speed:
			var share: float = rolling / _settle_speed
			fx = lerp(state.wheel_fx[i], fx, share)
			fy = lerp(state.wheel_fy[i], fy, share)
			slope *= share

		state.wheel_fy[i] = fy
		state.wheel_slip_angle[i] = tire.slip_angle
		state.wheel_slip_ratio[i] = tire.slip_ratio
		_tire_fx[i] = fx
		_tire_slope[i] = slope
		_wheel_fwd[i] = w_fwd_w

		# Apply horizontal tire force at contact patch
		# Roll center subtly modifies effective lateral moment arm on sprung body
		var rc_h: float = 0.0 if _pod and ax == 1 else _roll_center[ax] # _pod_loads() has the pod's roll axis
		total_force_w += w_right_w * fy

		# Lateral force at contact patch adjusted slightly by roll center geometry. Longitudinal force follows below
		var r_lat_local := Vector3(_corner_local[i].x, -(_dists[i] - rc_h * 0.25), _corner_local[i].z)
		_contact[i] = r_cp_world
		total_torque_w += (basis * r_lat_local).cross(w_right_w * fy)

		# Sidewall carpet tuck-under overturning torque around chassis +Z (roll axis)
		sidewall_roll_torque_local_z += tuck
		if ax == 1:
			rear_tuck += tuck

	_pod_tuck = rear_tuck
	if abs(sidewall_roll_torque_local_z) > 0.0:
		total_torque_w += back_w * sidewall_roll_torque_local_z

	# 6. Aerodynamic drag & subtle body downforce
	var v_sq: float = state.velocity.length_squared()
	if v_sq > 0.01:
		var v_mag: float = sqrt(v_sq)
		var f_drag: float = 0.5 * AIR_DENSITY * _drag_area * v_sq
		var f_down: float = 0.5 * AIR_DENSITY * _downforce_area * v_sq
		total_force_w -= (state.velocity / v_mag) * f_drag
		total_force_w -= up_w * f_down

	# Chassis bottom scrape friction
	if state.chassis_bottomed:
		var horiz_v := Vector3(state.velocity.x, 0.0, state.velocity.z)
		total_force_w -= horiz_v * 3.5

	# Subtle rotational air/structural damping (prevents micro-ringing at 500 Hz)
	total_torque_w -= state.angular_velocity * 0.00045

	# 7. Step drivetrain (Motor + ESC + Front Diff)
	# The car is pushed by the same tire forces that the wheels felt, at ground height (full pitch transfer)
	var roll_res: float = _roll_res_coeff
	if _mixed:
		roll_res = lerp(roll_res, _paved_roll_res, 0.25 * (_paved[0] + _paved[1] + _paved[2] + _paved[3]))
	Drivetrain.step_drivetrain(state, cfg, throttle_cmd, brake_cmd, _tire_fx, _tire_slope, roll_res, dt)
	for i in range(4):
		var fx: float = _tire_fx[i]
		state.wheel_fx[i] = fx
		if fx != 0.0:
			total_force_w += _wheel_fwd[i] * fx
			total_torque_w += _contact[i].cross(_wheel_fwd[i] * fx)

	# 8. Integrate 6-DOF rigid body
	_integrate_body(state, basis, total_force_w, total_torque_w, inv_mass, dt)

	# 9. Resolve analytic 500 Hz track barrier collisions
	_resolve_track_walls(state, track)

	_last_force_w = total_force_w


## Loads on the two rear tires of a pan car. The ground sets where the solid axle sits, so how far the pod has pitched
## and rolled against the chassis follows from the chassis position and nothing extra has to be integrated.
##   Pitch: centre spring and shock (or the T-bar bending). Thrust at the ground pushes below the pod's pivot, which
##   presses the tires down before the chassis has squatted.
##   Roll: side springs and tubes (or the T-bar twisting), far softer than the front springs, plus the sideways force
##   acting below the roll axis and the pod's own mass leaning on the outside tire.
func _pod_loads(state: VehicleState, basis: Basis, inv_mass: float, dt: float) -> void:
	var left: float = _dists[2]
	var right: float = _dists[3]
	var dist: float = 0.5 * (left + right)
	var width: float = 2.0 * _half_track[1]
	var speed_l: float = clamp((state.wheel_prev_dist[2] - left) / dt, -3.0, 3.0)
	var speed_r: float = clamp((state.wheel_prev_dist[3] - right) / dt, -3.0, 3.0)
	state.wheel_prev_dist[2] = left
	state.wheel_prev_dist[3] = right

	# Tire forces and acceleration are from the previous substep
	var accel: Vector3 = _last_force_w * inv_mass
	var thrust: float = state.wheel_fx[2] + state.wheel_fx[3]
	var side_force: float = state.wheel_fy[2] + state.wheel_fy[3]
	var load: float = 2.0 * _static_fz[1] + _pod_heave_k * (_cg_h - dist) + _pod_heave_c * 0.5 * (speed_l + speed_r)
	load += _pod_thrust_lift * thrust - _pod_mass_lift * accel.dot(basis.z)
	var stretch: float = dist - (_cg_h + _droop[1])
	if stretch > 0.0: # Droop stop: the chassis starts to lift the pod
		load -= stretch * 18000.0
	var squash: float = (_cg_h - _ride[1]) - dist
	if squash > 0.0:
		load += squash * 18000.0 + max(0.0, 0.5 * (speed_l + speed_r)) * 45.0
		state.chassis_bottomed = true
	load = max(load, 0.0)

	# Positive = more load on the left
	var twist_rate: float = (speed_l - speed_r) / width
	var torque: float = _pod_roll_k * (right - left) / width + _pod_roll_c * twist_rate
	if _pod_friction > 0.0:
		torque += _pod_friction * clamp(twist_rate / 0.2, -1.0, 1.0)
	torque += _pod_roll_axis * side_force + _pod_mass_roll * accel.dot(basis.x) + _pod_tuck
	var shift: float = clamp(torque / width, -0.5 * load, 0.5 * load) # At the limit the inside wheel has lifted
	_susp[2] = 0.5 * load + shift
	_susp[3] = 0.5 * load - shift
	for i in [2, 3]:
		state.wheel_grounded[i] = _susp[i] > 0.001
		state.wheel_compression[i] = max(0.0, _cg_h + _droop[1] - _dists[i])
		state.wheel_hub_local_y[i] = -(min(_dists[i], _cg_h + _droop[1] + 0.003) - _radius[1])


func _integrate_body(
	state: VehicleState,
	basis: Basis,
	force_w: Vector3,
	torque_w: Vector3,
	inv_mass: float,
	dt: float
) -> void:
	# Linear semi-implicit Euler
	state.velocity += force_w * inv_mass * dt
	state.position += state.velocity * dt

	# Angular integration in body-local principal axes (includes gyroscopic cross term)
	var omega_l: Vector3 = basis.inverse() * state.angular_velocity
	var torque_l: Vector3 = basis.inverse() * torque_w
	var gyro: Vector3 = omega_l.cross(Vector3(_inertia.x * omega_l.x, _inertia.y * omega_l.y, _inertia.z * omega_l.z))
	var alpha_l := Vector3(
		(torque_l.x - gyro.x) * _inv_inertia.x,
		(torque_l.y - gyro.y) * _inv_inertia.y,
		(torque_l.z - gyro.z) * _inv_inertia.z
	)
	omega_l += alpha_l * dt
	state.angular_velocity = basis * omega_l

	# Integrate quaternion orientation: dq/dt = 0.5 * (0, omega) * q
	var w: Vector3 = state.angular_velocity
	var q: Quaternion = state.orientation
	var dq := Quaternion(w.x, w.y, w.z, 0.0) * q
	state.orientation = Quaternion(
		q.x + 0.5 * dq.x * dt,
		q.y + 0.5 * dq.y * dt,
		q.z + 0.5 * dq.z * dt,
		q.w + 0.5 * dq.w * dt
	).normalized()


func _resolve_track_walls(state: VehicleState, track: TrackData) -> void:
	if track == null or not track.has_active_walls():
		return
	var basis := Basis(state.orientation)

	for pt_local in _bumper_local:
		var r_w: Vector3 = basis * pt_local
		var p_w: Vector3 = state.position + r_w
		var hit: Dictionary = track.query_wall_collision(Vector2(p_w.x, p_w.z), 0.018)
		if bool(hit.get("hit", false)):
			var n2: Vector2 = hit["normal"]
			_hit_wall(state, r_w, Vector3(n2.x, 0.0, n2.y), float(hit["penetration"]))

	# The bumper corners alone would let a pipe end slide in between them and trap the car
	var half: Vector3 = _bumper_local[3]
	var reach := Vector2(half.x, half.z) + Vector2.ONE * TrackData.BARRIER_HALF_WIDTH
	for pt in track.get_active_wall_points():
		var dx: float = pt.x - state.position.x
		var dz: float = pt.y - state.position.z
		var x: float = basis.x.x * dx + basis.x.z * dz
		var z: float = basis.z.x * dx + basis.z.z * dz
		var pen_x: float = reach.x - abs(x)
		var pen_z: float = reach.y - abs(z)
		if pen_x <= 0.0 or pen_z <= 0.0:
			continue
		var n_w: Vector3 = basis.x * -signf(x) if pen_x < pen_z else basis.z * -signf(z)
		n_w.y = 0.0
		_hit_wall(state, basis * Vector3(clamp(x, -half.x, half.x), 0.0, clamp(z, -half.z, half.z)), n_w.normalized(), min(pen_x, pen_z))


## Pushes the car out of a barrier along n_w and bounces it at the contact point r_w (from the car's centre).
func _hit_wall(state: VehicleState, r_w: Vector3, n_w: Vector3, pen: float) -> void:
	var inv_mass: float = 1.0 / _mass
	var inv_iy: float = _inv_inertia.y
	var restitution: float = 0.22
	var wall_friction: float = 0.30
	state.wall_contact = true

	# Positional separation
	state.position += n_w * pen * 0.85

	# Relative velocity at the contact
	var v_pt: Vector3 = state.velocity + state.angular_velocity.cross(r_w)
	var vn: float = v_pt.dot(n_w)
	if vn < 0.0:
		var r_cross_n: float = r_w.x * n_w.z - r_w.z * n_w.x
		var denom: float = inv_mass + (r_cross_n * r_cross_n) * inv_iy
		var j: float = -(1.0 + restitution) * vn / max(denom, 0.0001)
		var imp: Vector3 = n_w * j
		state.velocity += imp * inv_mass
		state.angular_velocity.y += (r_w.cross(imp)).y * inv_iy

		# Tangential PVC board scrub (smooth sliding, no snagging)
		var v_tan: Vector3 = Vector3(v_pt.x, 0.0, v_pt.z) - n_w * vn
		var vt_mag: float = v_tan.length()
		if vt_mag > 0.02:
			var jt: float = min(j * wall_friction, vt_mag / max(inv_mass, 0.0001) * 0.4)
			var t_dir: Vector3 = v_tan / vt_mag
			state.velocity -= t_dir * (jt * inv_mass)


func _update_telemetry(state: VehicleState, cfg: ChassisConfig, basis: Basis, total_force_w: Vector3) -> void:
	var horiz_v := Vector3(state.velocity.x, 0.0, state.velocity.z)
	state.speed_mps = horiz_v.length()
	state.speed_kmh = state.speed_mps * 3.6

	var accel_w: Vector3 = (total_force_w - Vector3(0.0, -cfg.mass_kg * GRAVITY, 0.0)) / cfg.mass_kg
	var fwd_w: Vector3 = -basis.z
	var right_w: Vector3 = basis.x
	state.longitudinal_g = accel_w.dot(fwd_w) / GRAVITY
	state.lateral_g = accel_w.dot(right_w) / GRAVITY

	var f_load: float = state.wheel_load_n[0] + state.wheel_load_n[1]
	var r_load: float = state.wheel_load_n[2] + state.wheel_load_n[3]
	var tot_load: float = f_load + r_load
	if tot_load > 0.05:
		state.front_load_pct = (f_load / tot_load) * 100.0

	var local_up: Vector3 = basis.inverse() * Vector3.UP
	state.roll_deg = rad_to_deg(atan2(local_up.x, max(abs(local_up.y), 0.01)))
	state.pitch_deg = rad_to_deg(atan2(local_up.z, max(abs(local_up.y), 0.01)))

	# Traction roll warning: rises as minimum load on either side approaches 0 N while cornering
	var min_front: float = min(state.wheel_load_n[0], state.wheel_load_n[1])
	var min_rear: float = min(state.wheel_load_n[2], state.wheel_load_n[3])
	var min_corner: float = min(min_front, min_rear)
	if abs(state.lateral_g) > 0.5:
		state.traction_roll_warning = clamp(1.0 - (min_corner / 1.4), 0.0, 1.0)
	else:
		state.traction_roll_warning = 0.0
