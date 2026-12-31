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
var _overhead_height: float = 16.5
var _smooth_target: Vector3 = Vector3.ZERO
var _initialized: bool = false
var _hills: TrackData = null # The track, if it has any: the chase camera then lets the car rise and drop
var _chase_height: float = 0.0


func configure_for_track(track: TrackData) -> void:
	_rostrum_pos = track.rostrum_pos
	_rostrum_center = track.rostrum_look_center
	_hills = track if track.has_relief else null
	_overhead_height = 1.12 * max(track.half_width / 0.867, track.half_depth / 0.488)
	_initialized = false


## On upright screens the zoom follows the width, and the overhead view turns to run the carpet up the screen.
func set_portrait(on: bool) -> void:
	keep_aspect = Camera3D.KEEP_WIDTH if on else Camera3D.KEEP_HEIGHT


func cycle_mode() -> String:
	mode = (mode + 1) % 3
	_initialized = false
	return MODE_NAMES[mode]


func get_mode_name() -> String:
	return MODE_NAMES[mode]


func update_camera(state: VehicleState, dt: float) -> void:
	var car_pos: Vector3 = state.render_position
	if not _initialized:
		_smooth_target = car_pos
		_chase_height = car_pos.y
		_initialized = true

	match mode:
		Mode.ROSTRUM:
			# Lead slightly ahead of car velocity for natural human eye tracking from the stand
			var lead_target: Vector3 = car_pos + Vector3(state.velocity.x, 0.0, state.velocity.z) * 0.14
			# Blend slightly toward track center so the view doesn't whip wildly right in front of the stand
			var desired_look: Vector3 = lead_target.lerp(_rostrum_center, 0.12)
			if _hills != null: # Stay with the car and look a little further up the road
				desired_look = car_pos + Vector3(state.velocity.x, 0.0, state.velocity.z) * 0.28
			_smooth_target = _smooth_target.lerp(desired_look, 1.0 - exp((-10.0 if _hills == null else -6.0) * dt))

			global_position = _rostrum_pos
			if _hills != null:
				# On dirt the stand slides along with the car. Turning to follow it would tilt every straight on the screen
				global_position.x = _smooth_target.x
			look_at(_smooth_target, Vector3.UP)

			if auto_zoom:
				var dist: float = global_position.distance_to(car_pos)
				# VRC-Pro style auto-zoom calibrated to real stand proximity (~3.5m near -> ~14m far corner):
				var target_fov: float = clamp(lerp(38.0, 18.0, clamp((dist - 3.5) / 11.5, 0.0, 1.0)), 17.0, 44.0)
				if _hills != null: # The car stays the same size from the near side to the far side
					target_fov = rad_to_deg(2.0 * atan(3.6 / max(dist, 4.0)))
				fov = lerp(fov, target_fov, 1.0 - exp(-6.0 * dt))
			else:
				fov = lerp(fov, 32.0, 1.0 - exp(-6.0 * dt))

		Mode.CHASE:
			var basis := Basis(state.render_orientation)
			var back_flat: Vector3 = Vector3(basis.z.x, 0.0, basis.z.z)
			if back_flat.length_squared() < 0.01:
				back_flat = Vector3(0.0, 0.0, 1.0)
			else:
				back_flat = back_flat.normalized()
			var desired_pos: Vector3 = car_pos + back_flat * 0.68 + Vector3(0.0, 0.30, 0.0)
			var look: Vector3 = car_pos + Vector3(0.0, 0.055, 0.0)
			if _hills != null:
				# Follow the ground's height lazily, and back off a little, so crests and drops show against the view
				_chase_height = lerp(_chase_height, car_pos.y, 1.0 - exp(-3.5 * dt))
				desired_pos += back_flat * 0.22
				desired_pos.y = max(_chase_height + 0.30, _hills.get_drawn_height(Vector2(desired_pos.x, desired_pos.z)) + 0.17)
				look.y = lerp(_chase_height, car_pos.y, 0.35) + 0.055
			global_position = global_position.lerp(desired_pos, 1.0 - exp(-12.0 * dt))
			_smooth_target = _smooth_target.lerp(look, 1.0 - exp(-16.0 * dt))
			look_at(_smooth_target, Vector3.UP)
			fov = lerp(fov, 48.0, 1.0 - exp(-8.0 * dt))

		Mode.OVERHEAD:
			# Fixed height that fits the whole carpet at 16:9 and the 52 degree FOV below
			var desired_pos := Vector3(0.0, _overhead_height, 0.0 if keep_aspect == Camera3D.KEEP_WIDTH else 1.5)
			global_position = global_position.lerp(desired_pos, 1.0 - exp(-6.0 * dt))
			_smooth_target = _smooth_target.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * dt))
			look_at(_smooth_target, Vector3.RIGHT if keep_aspect == Camera3D.KEEP_WIDTH else Vector3.UP)
			fov = lerp(fov, 52.0, 1.0 - exp(-8.0 * dt))
