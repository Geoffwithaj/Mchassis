class_name CameraRig
extends Camera3D

## Multi-mode RC simulator camera:
##   0 = Driver's Stand (Rostrum) with smooth pan & automatic distance zoom (like VRC Pro)
##   1 = Chase / Follow Cam (close-up view of suspension travel, body roll, and tire slip)
##   2 = Overhead / Top-Down Cam (racing line analysis)

enum Mode {
	ROSTRUM = 0,
	CHASE = 1,
	OVERHEAD = 2
}

const MODE_NAMES: Array[String] = [
	"Driver's Stand (Rostrum)",
	"Chase Cam",
	"Overhead Cam"
]

var mode: int = Mode.ROSTRUM
var auto_zoom: bool = true

var _rostrum_pos: Vector3 = Vector3(0.0, 3.0, 10.6)
var _rostrum_center: Vector3 = Vector3.ZERO
var _smooth_target: Vector3 = Vector3.ZERO
var _initialized: bool = false


func configure_for_track(track: TrackData) -> void:
	_rostrum_pos = track.rostrum_pos
	_rostrum_center = track.rostrum_look_center
	_initialized = false


func cycle_mode() -> String:
	mode = (mode + 1) % 3
	_initialized = false
	return MODE_NAMES[mode]


func get_mode_name() -> String:
	return MODE_NAMES[mode]


func update_camera(state: VehicleState, dt: float) -> void:
	var car_pos: Vector3 = state.position
	if not _initialized:
		_smooth_target = car_pos
		_initialized = true

	match mode:
		Mode.ROSTRUM:
			# Lead slightly ahead of car velocity for natural human eye tracking from the stand
			var lead_target: Vector3 = car_pos + Vector3(state.velocity.x, 0.0, state.velocity.z) * 0.14
			# Blend slightly toward track center so the view doesn't whip wildly right in front of the stand
			var desired_look: Vector3 = lead_target.lerp(_rostrum_center, 0.12)
			_smooth_target = _smooth_target.lerp(desired_look, clamp(10.0 * dt, 0.0, 1.0))

			global_position = _rostrum_pos
			look_at(_smooth_target, Vector3.UP)

			if auto_zoom:
				var dist: float = _rostrum_pos.distance_to(car_pos)
				# VRC-Pro style auto-zoom calibrated to real stand proximity (~3.5m near -> ~14m far corner):
				var target_fov: float = clamp(lerp(38.0, 18.0, clamp((dist - 3.5) / 11.5, 0.0, 1.0)), 17.0, 44.0)
				fov = lerp(fov, target_fov, clamp(6.0 * dt, 0.0, 1.0))
			else:
				fov = lerp(fov, 32.0, clamp(6.0 * dt, 0.0, 1.0))

		Mode.CHASE:
			var basis := Basis(state.orientation)
			var back_flat: Vector3 = Vector3(basis.z.x, 0.0, basis.z.z)
			if back_flat.length_squared() < 0.01:
				back_flat = Vector3(0.0, 0.0, 1.0)
			else:
				back_flat = back_flat.normalized()
			var desired_pos: Vector3 = car_pos + back_flat * 0.68 + Vector3(0.0, 0.30, 0.0)
			global_position = global_position.lerp(desired_pos, clamp(12.0 * dt, 0.0, 1.0))
			_smooth_target = _smooth_target.lerp(car_pos + Vector3(0.0, 0.055, 0.0), clamp(16.0 * dt, 0.0, 1.0))
			look_at(_smooth_target, Vector3.UP)
			fov = lerp(fov, 48.0, clamp(8.0 * dt, 0.0, 1.0))

		Mode.OVERHEAD:
			var desired_pos := Vector3(car_pos.x * 0.35, 16.5, car_pos.z * 0.35 + 1.5)
			global_position = global_position.lerp(desired_pos, clamp(6.0 * dt, 0.0, 1.0))
			_smooth_target = _smooth_target.lerp(Vector3(car_pos.x * 0.35, 0.0, car_pos.z * 0.35), clamp(6.0 * dt, 0.0, 1.0))
			look_at(_smooth_target, Vector3.UP)
			fov = lerp(fov, 52.0, clamp(8.0 * dt, 0.0, 1.0))
