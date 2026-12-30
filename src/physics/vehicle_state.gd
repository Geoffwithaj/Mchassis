class_name VehicleState
extends RefCounted

## Complete rigid-body, wheel, electronics, and telemetry state for one RC car.
## Coordinate convention (Godot standard right-handed Y-up):
##   +X = Right, +Y = Up, -Z = Forward, +Z = Rear

# Rigid-body kinematics (world space, SI units: m, m/s, rad/s)
var position: Vector3 = Vector3(0.0, 0.03, 0.0)
var velocity: Vector3 = Vector3.ZERO
var orientation: Quaternion = Quaternion.IDENTITY
var angular_velocity: Vector3 = Vector3.ZERO

# Pose to draw: the physics pose carried forward by the leftover time that did not fill a whole
# 2 ms substep. Without this, motion visibly judders at high refresh rates.
var render_position: Vector3 = position
var render_orientation: Quaternion = Quaternion.IDENTITY

# Electronics filtered state
var steer_angle_norm: float = 0.0     # Filtered servo output [-1 = Left, +1 = Right]
var esc_output: float = 0.0           # Filtered ESC throttle/brake [-1, +1]
var motor_rpm: float = 0.0

# Per-wheel state (index: 0=FL, 1=FR, 2=RL, 3=RR)
var wheel_omega: Array[float] = [0.0, 0.0, 0.0, 0.0]         # rad/s
var wheel_angle: Array[float] = [0.0, 0.0, 0.0, 0.0]         # visual spin angle (rad)
var wheel_steer_rad: Array[float] = [0.0, 0.0, 0.0, 0.0]     # steer + static toe (rad)
var wheel_compression: Array[float] = [0.0, 0.0, 0.0, 0.0]   # m above full droop
var wheel_prev_dist: Array[float] = [0.025, 0.025, 0.025, 0.025]
var wheel_grounded: Array[bool] = [true, true, true, true]
var wheel_load_n: Array[float] = [0.0, 0.0, 0.0, 0.0]        # Normal load Fz (N)
var wheel_slip_angle: Array[float] = [0.0, 0.0, 0.0, 0.0]    # rad
var wheel_slip_ratio: Array[float] = [0.0, 0.0, 0.0, 0.0]    # dimensionless
var wheel_fx: Array[float] = [0.0, 0.0, 0.0, 0.0]            # Longitudinal tire force (N)
var wheel_fy: Array[float] = [0.0, 0.0, 0.0, 0.0]            # Lateral tire force (N)
var wheel_contact_world: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var wheel_hub_local_y: Array[float] = [0.0, 0.0, 0.0, 0.0]   # Visual hub offset relative to chassis origin

# Telemetry & status flags
var speed_mps: float = 0.0
var speed_kmh: float = 0.0
var lateral_g: float = 0.0
var longitudinal_g: float = 0.0
var front_load_pct: float = 59.0
var diff_delta_rpm: float = 0.0
var roll_deg: float = 0.0
var pitch_deg: float = 0.0
var traction_roll_warning: float = 0.0   # 0..1 (1 = inside wheel lifted)
var is_flipped: bool = false
var flipped_timer: float = 0.0
var wall_contact: bool = false
var chassis_bottomed: bool = false


func reset(spawn_pos: Vector3, spawn_yaw_rad: float, cg_height_m: float) -> void:
	position = Vector3(spawn_pos.x, spawn_pos.y + cg_height_m, spawn_pos.z)
	velocity = Vector3.ZERO
	orientation = Quaternion(Vector3.UP, spawn_yaw_rad).normalized()
	angular_velocity = Vector3.ZERO
	steer_angle_norm = 0.0
	esc_output = 0.0
	motor_rpm = 0.0
	for i in range(4):
		wheel_omega[i] = 0.0
		wheel_angle[i] = 0.0
		wheel_steer_rad[i] = 0.0
		wheel_compression[i] = 0.0
		wheel_prev_dist[i] = cg_height_m
		wheel_grounded[i] = true
		wheel_load_n[i] = 0.0
		wheel_slip_angle[i] = 0.0
		wheel_slip_ratio[i] = 0.0
		wheel_fx[i] = 0.0
		wheel_fy[i] = 0.0
		wheel_hub_local_y[i] = 0.0
	speed_mps = 0.0
	speed_kmh = 0.0
	lateral_g = 0.0
	longitudinal_g = 0.0
	diff_delta_rpm = 0.0
	roll_deg = 0.0
	pitch_deg = 0.0
	traction_roll_warning = 0.0
	is_flipped = false
	flipped_timer = 0.0
	wall_contact = false
	chassis_bottomed = false
	update_render_pose(0.0)


func update_render_pose(lead_time: float) -> void:
	render_position = position + velocity * lead_time
	var spin: float = angular_velocity.length()
	render_orientation = orientation
	if spin * lead_time > 0.00001:
		render_orientation = (Quaternion(angular_velocity / spin, spin * lead_time) * orientation).normalized()
