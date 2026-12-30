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
const MAX_SUBSTEPS_PER_FRAME := 16
const AIR_DENSITY := 1.225
const DRAG_AREA := 0.0115        # Cd*A for 1:10 M-chassis hatchback (~0.55 * 0.021 m^2)
const DOWNFORCE_AREA := 0.0045   # Subtle body/rear-wing aero at high speed

var _accumulator: float = 0.0


func step(
	state: VehicleState,
	cfg: ChassisConfig,
	track: TrackData,
	steer_cmd: float,
	throttle_cmd: float,
	brake_cmd: float,
	frame_dt: float
) -> void:
	_accumulator += min(frame_dt, 0.05)
	var substeps: int = 0
	while _accumulator >= SUBSTEP_DT and substeps < MAX_SUBSTEPS_PER_FRAME:
		_substep(state, cfg, track, steer_cmd, throttle_cmd, brake_cmd, SUBSTEP_DT)
		_accumulator -= SUBSTEP_DT
		substeps += 1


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
	var right_w: Vector3 = basis.x
	var up_w: Vector3 = basis.y
	var back_w: Vector3 = basis.z
	var fwd_w: Vector3 = -back_w

	var mass: float = cfg.mass_kg
	var inv_mass: float = 1.0 / mass
	var inertia: Vector3 = cfg.get_inertia_tensor()
	var inv_inertia := Vector3(1.0 / inertia.x, 1.0 / inertia.y, 1.0 / inertia.z)

	var a_front: float = cfg.get_front_axle_dist_m()
	var b_rear: float = cfg.get_rear_axle_dist_m()
	var half_track: float = cfg.get_track_width_m() * 0.5
	var cg_h: float = cfg.get_cg_height_m()

	var corner_local: Array[Vector3] = [
		Vector3(-half_track, 0.0, -a_front), # FL
		Vector3(half_track, 0.0, -a_front),  # FR
		Vector3(-half_track, 0.0, b_rear),   # RL
		Vector3(half_track, 0.0, b_rear)     # RR
	]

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
		_integrate_body(state, basis, total_force_w, total_torque_w, inv_mass, inv_inertia, dt)
		_resolve_track_walls(state, cfg, track, dt)
		_update_telemetry(state, cfg, basis, total_force_w)
		return
	else:
		state.is_flipped = false
		state.flipped_timer = 0.0

	# 4. Per-corner suspension, droop stops, bump stops & anti-roll bars
	var k_front: float = cfg.get_wheel_rate_n_per_m(true)
	var k_rear: float = cfg.get_wheel_rate_n_per_m(false)
	var static_fz_f: float = 0.5 * mass * GRAVITY * cfg.front_weight_bias
	var static_fz_r: float = 0.5 * mass * GRAVITY * (1.0 - cfg.front_weight_bias)

	var droop_f: float = cfg.droop_front_mm * 0.001
	var droop_r: float = cfg.droop_rear_mm * 0.001
	var ride_f: float = cfg.ride_height_front_mm * 0.001
	var ride_r: float = cfg.ride_height_rear_mm * 0.001

	var dists: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var compressions: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var susp_forces: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var ground_heights: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var grip_scales: Array[float] = [1.0, 1.0, 1.0, 1.0]

	var up_cos: float = max(up_w.y, 0.35)
	var bump_amp: float = float(cfg.surface_data.get("bump_amplitude_mm", 0.2)) * 0.001

	for i in range(4):
		var is_front: bool = i < 2
		var droop_m: float = droop_f if is_front else droop_r
		var ride_m: float = ride_f if is_front else ride_r
		var k_w: float = k_front if is_front else k_rear
		var fz0: float = static_fz_f if is_front else static_fz_r

		var world_attach: Vector3 = state.position + basis * corner_local[i]
		var gh: float = 0.0
		var gz: float = 1.0
		if track != null:
			gh = track.get_ground_height(world_attach.x, world_attach.z)
			gz = track.get_grip_scale(world_attach.x, world_attach.z)
		# Micro surface texture variation (carpet seam / asphalt aggregate)
		if bump_amp > 0.0:
			gh += bump_amp * sin(world_attach.x * 13.7 + world_attach.z * 9.3) * 0.5
		ground_heights[i] = gh
		grip_scales[i] = gz

		var dist_to_ground: float = (world_attach.y - gh) / up_cos
		var max_ext: float = cg_h + droop_m
		dists[i] = dist_to_ground

		if dist_to_ground >= max_ext:
			state.wheel_grounded[i] = false
			compressions[i] = 0.0
			susp_forces[i] = 0.0
			state.wheel_prev_dist[i] = max_ext
			state.wheel_hub_local_y[i] = -(max_ext - cfg.get_tire_radius_m(is_front))
		else:
			state.wheel_grounded[i] = true
			var comp: float = max_ext - dist_to_ground
			compressions[i] = comp
			# Suspension velocity: positive = compressing (dist shrinking)
			var comp_vel: float = (state.wheel_prev_dist[i] - dist_to_ground) / dt
			state.wheel_prev_dist[i] = dist_to_ground

			# Spring calibrated so at static ride height (dist == cg_h), F_spring == fz0
			var f_spring: float = fz0 + k_w * (cg_h - dist_to_ground)
			var c_damp: float = cfg.get_damping_ns_per_m(is_front, comp_vel < 0.0)
			var f_damp: float = c_damp * comp_vel
			var f_total_susp: float = f_spring + f_damp

			# Chassis bottom-out bump stop (when dist_to_ground < cg_h - ride_m)
			var min_dist: float = cg_h - ride_m
			if dist_to_ground < min_dist:
				var pen_bottom: float = min_dist - dist_to_ground
				f_total_susp += pen_bottom * 18000.0 + max(0.0, comp_vel) * 45.0
				state.chassis_bottomed = true

			susp_forces[i] = max(0.0, f_total_susp)
			state.wheel_hub_local_y[i] = -(dist_to_ground - cfg.get_tire_radius_m(is_front))

		state.wheel_compression[i] = compressions[i]

	# Anti-roll bars (sway bars): transfer vertical load between Left and Right on each axle
	var arb_f: float = cfg.get_arb_stiffness_n_per_m(true)
	if state.wheel_grounded[0] and state.wheel_grounded[1] and arb_f > 0.0:
		var f_arb_f: float = arb_f * (compressions[0] - compressions[1])
		susp_forces[0] = max(0.0, susp_forces[0] + f_arb_f)
		susp_forces[1] = max(0.0, susp_forces[1] - f_arb_f)

	var arb_r: float = cfg.get_arb_stiffness_n_per_m(false)
	if state.wheel_grounded[2] and state.wheel_grounded[3] and arb_r > 0.0:
		var f_arb_r: float = arb_r * (compressions[2] - compressions[3])
		susp_forces[2] = max(0.0, susp_forces[2] + f_arb_r)
		susp_forces[3] = max(0.0, susp_forces[3] - f_arb_r)

	# 5. Tire Forces (Combined-Slip Pacejka) + Roll Center & Sidewall Jacking
	var tire_fx_arr: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var local_up_in_horiz: Vector3 = basis.inverse() * Vector3.UP
	var roll_rad: float = atan2(local_up_in_horiz.x, max(local_up_in_horiz.y, 0.01))

	var roll_res_coeff: float = float(cfg.surface_data.get("rolling_resistance", 0.018))
	var sidewall_roll_torque_local_z: float = 0.0

	for i in range(4):
		var is_front: bool = i < 2
		var is_left: bool = (i == 0 or i == 2)
		var fz: float = susp_forces[i]
		state.wheel_load_n[i] = fz

		if not state.wheel_grounded[i] or fz <= 0.001:
			state.wheel_fx[i] = 0.0
			state.wheel_fy[i] = 0.0
			state.wheel_slip_angle[i] = 0.0
			state.wheel_slip_ratio[i] = 0.0
			continue

		# Contact patch world point (directly below attach at ground height)
		var r_cp_local := Vector3(corner_local[i].x, -dists[i], corner_local[i].z)
		var r_cp_world: Vector3 = basis * r_cp_local
		state.wheel_contact_world[i] = state.position + r_cp_world

		# Apply vertical suspension force at corner attach
		var f_normal_w: Vector3 = up_w * fz
		total_force_w += f_normal_w
		var r_susp_world: Vector3 = basis * corner_local[i]
		total_torque_w += r_susp_world.cross(f_normal_w)

		# Contact patch velocity in world frame
		var v_cp_w: Vector3 = state.velocity + state.angular_velocity.cross(r_cp_world)

		# Wheel heading basis projected onto horizontal ground plane
		var steer_r: float = state.wheel_steer_rad[i]
		var w_fwd_local := Vector3(sin(steer_r), 0.0, -cos(steer_r))
		var w_right_local := Vector3(cos(steer_r), 0.0, sin(steer_r))
		var w_fwd_w: Vector3 = (basis * w_fwd_local)
		w_fwd_w.y = 0.0
		w_fwd_w = w_fwd_w.normalized()
		var w_right_w: Vector3 = (basis * w_right_local)
		w_right_w.y = 0.0
		w_right_w = w_right_w.normalized()

		var v_long: float = v_cp_w.dot(w_fwd_w)
		var v_lat: float = v_cp_w.dot(w_right_w)

		# Dynamic camber (static + roll + bump camber gain)
		var static_camber_deg: float = cfg.camber_front_deg if is_front else cfg.camber_rear_deg
		var bump_mm: float = (cg_h - dists[i]) * 1000.0
		# Positive roll_rad = car rolling left (right turn) -> left (outside) wheel tilts more positive
		var roll_sign: float = 1.0 if is_left else -1.0
		var eff_camber_deg: float = static_camber_deg + roll_sign * rad_to_deg(roll_rad) - cfg.camber_gain_deg_per_mm * bump_mm
		var eff_camber_rad: float = deg_to_rad(eff_camber_deg)

		var t_data: Dictionary = cfg.front_tire_data if is_front else cfg.rear_tire_data
		var t_radius: float = cfg.get_tire_radius_m(is_front)

		var res: Dictionary = TireModel.compute_forces(
			fz, v_long, v_lat,
			state.wheel_omega[i], t_radius,
			eff_camber_rad, t_data, cfg.surface_data,
			cfg.front_sidewall_glue, is_front, grip_scales[i]
		)

		var fx: float = float(res["fx"])
		var fy: float = float(res["fy"])
		var jack_t: float = float(res["sidewall_jacking"])

		# Rolling resistance along wheel heading
		if abs(v_long) > 0.05:
			fx -= sign(v_long) * fz * roll_res_coeff

		state.wheel_fx[i] = fx
		state.wheel_fy[i] = fy
		state.wheel_slip_angle[i] = float(res["slip_angle"])
		state.wheel_slip_ratio[i] = float(res["slip_ratio"])
		tire_fx_arr[i] = fx

		# Apply horizontal tire force at contact patch
		# Roll center subtly modifies effective lateral moment arm on sprung body
		var rc_h: float = (cfg.roll_center_front_mm if is_front else cfg.roll_center_rear_mm) * 0.001
		var f_tire_w: Vector3 = w_fwd_w * fx + w_right_w * fy
		total_force_w += f_tire_w

		# Apply longitudinal force at ground height (full pitch transfer),
		# and lateral force at contact patch adjusted slightly by roll center geometry
		var r_lat_local := Vector3(corner_local[i].x, -(dists[i] - rc_h * 0.25), corner_local[i].z)
		var r_long_local := Vector3(corner_local[i].x, -dists[i], corner_local[i].z)
		total_torque_w += (basis * r_long_local).cross(w_fwd_w * fx)
		total_torque_w += (basis * r_lat_local).cross(w_right_w * fy)

		# Sidewall carpet tuck-under overturning torque around chassis +Z (roll axis)
		sidewall_roll_torque_local_z += jack_t

	if abs(sidewall_roll_torque_local_z) > 0.0:
		total_torque_w += back_w * sidewall_roll_torque_local_z

	# 6. Aerodynamic drag & subtle body downforce
	var v_sq: float = state.velocity.length_squared()
	if v_sq > 0.01:
		var v_mag: float = sqrt(v_sq)
		var f_drag: float = 0.5 * AIR_DENSITY * DRAG_AREA * v_sq
		var f_down: float = 0.5 * AIR_DENSITY * DOWNFORCE_AREA * v_sq
		total_force_w -= (state.velocity / v_mag) * f_drag
		total_force_w -= up_w * f_down

	# Chassis bottom scrape friction
	if state.chassis_bottomed:
		var horiz_v := Vector3(state.velocity.x, 0.0, state.velocity.z)
		total_force_w -= horiz_v * 3.5

	# Subtle rotational air/structural damping (prevents micro-ringing at 500 Hz)
	total_torque_w -= state.angular_velocity * 0.00045

	# 7. Step drivetrain (Motor + ESC + Front Diff)
	Drivetrain.step_drivetrain(state, cfg, throttle_cmd, brake_cmd, tire_fx_arr, dt)

	# 8. Integrate 6-DOF rigid body
	_integrate_body(state, basis, total_force_w, total_torque_w, inv_mass, inv_inertia, dt)

	# 9. Resolve analytic 500 Hz track barrier collisions
	_resolve_track_walls(state, cfg, track, dt)

	# 10. Update telemetry snapshot
	_update_telemetry(state, cfg, Basis(state.orientation), total_force_w)


func _integrate_body(
	state: VehicleState,
	basis: Basis,
	force_w: Vector3,
	torque_w: Vector3,
	inv_mass: float,
	inv_inertia: Vector3,
	dt: float
) -> void:
	# Linear semi-implicit Euler
	state.velocity += force_w * inv_mass * dt
	state.position += state.velocity * dt

	# Angular integration in body-local principal axes (includes gyroscopic cross term)
	var omega_l: Vector3 = basis.inverse() * state.angular_velocity
	var torque_l: Vector3 = basis.inverse() * torque_w
	var I := Vector3(1.0 / inv_inertia.x, 1.0 / inv_inertia.y, 1.0 / inv_inertia.z)
	var gyro: Vector3 = omega_l.cross(Vector3(I.x * omega_l.x, I.y * omega_l.y, I.z * omega_l.z))
	var alpha_l := Vector3(
		(torque_l.x - gyro.x) * inv_inertia.x,
		(torque_l.y - gyro.y) * inv_inertia.y,
		(torque_l.z - gyro.z) * inv_inertia.z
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


func _resolve_track_walls(state: VehicleState, cfg: ChassisConfig, track: TrackData, _dt: float) -> void:
	if track == null:
		return
	var basis := Basis(state.orientation)
	var half_w: float = cfg.get_track_width_m() * 0.52
	var half_l: float = cfg.get_wheelbase_m() * 0.68
	var bumper_pts: Array[Vector3] = [
		Vector3(-half_w, 0.0, -half_l),
		Vector3(half_w, 0.0, -half_l),
		Vector3(-half_w, 0.0, half_l),
		Vector3(half_w, 0.0, half_l)
	]

	var inertia_y: float = cfg.get_inertia_tensor().y
	var inv_mass: float = 1.0 / cfg.mass_kg
	var inv_iy: float = 1.0 / inertia_y
	var restitution: float = 0.22
	var wall_friction: float = 0.30

	for pt_local in bumper_pts:
		var r_w: Vector3 = basis * pt_local
		var p_w: Vector3 = state.position + r_w
		var hit: Dictionary = track.query_wall_collision(Vector2(p_w.x, p_w.z), 0.018)
		if bool(hit.get("hit", false)):
			state.wall_contact = true
			var n2: Vector2 = hit["normal"]
			var pen: float = float(hit["penetration"])
			var n_w := Vector3(n2.x, 0.0, n2.y)

			# Positional separation
			state.position += n_w * pen * 0.85

			# Relative velocity at bumper corner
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
