class_name DirtSpray
extends MultiMeshInstance3D

## The rooster tail: clods and light dust off the tires on loose ground. A fixed number of them, drawn in one go.
## A clod is written once, when it is thrown; the shader flies it from there. See dirt_spray.gdshader.

const POOL := 96
const PUFF_SHARE := 0.4      # Of what is thrown, how much is dust
const PER_SECOND := Vector2(75.0, 150.0) # Digging hard at a standstill and at speed. The oldest have landed before they are needed again
const FEW_BELOW := 0.05      # Efforts smaller than this throw nothing

var _clock: float = 0.0
var _next: int = 0
var _due: float = 0.0
var _mat := ShaderMaterial.new()
var _effort: Array[float] = [0.0, 0.0, 0.0, 0.0]


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_mat.shader = preload("res://src/render/dirt_spray.gdshader")
	quad.material = _mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad
	multimesh.instance_count = POOL
	custom_aabb = AABB(Vector3(-100.0, -5.0, -100.0), Vector3(200.0, 20.0, 200.0))
	clear()


func set_surface(surface: Dictionary) -> void:
	visible = surface.has("loose")
	var c: Array = surface.get("surface_color", [0.4, 0.3, 0.2])
	_mat.set_shader_parameter("dirt", Vector3(c[0], c[1], c[2]))
	clear()


func clear() -> void:
	for i in range(POOL):
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3(-9.0, 0.0, 0.0), Vector3.ZERO), Vector3.ZERO))


## Moves on by dt and throws what the wheels dig up. Call it only while the car is being simulated.
func throw_dirt(state: VehicleState, cfg: ChassisConfig, track: TrackData, dt: float) -> void:
	if not visible:
		return
	_clock += dt
	_mat.set_shader_parameter("now", _clock)
	var basis := Basis(state.render_orientation)
	var total: float = 0.0
	for i in range(4):
		_effort[i] = _get_effort(state, cfg, basis, i)
		if track.has_tarmac and _effort[i] > 0.0:
			track.get_ground_height(state.wheel_contact_world[i].x, state.wheel_contact_world[i].z)
			_effort[i] *= 1.0 - track.ground_paved
		total += _effort[i]
	if total < FEW_BELOW:
		_due = 0.0
		return
	_due = min(_due + min(total, 1.0) * lerp(PER_SECOND.x, PER_SECOND.y, min(state.speed_mps / 7.0, 1.0)) * dt, 8.0)
	while _due >= 1.0:
		_due -= 1.0
		var pick: float = randf() * total
		var wheel: int = 0
		while wheel < 3 and pick > _effort[wheel]:
			pick -= _effort[wheel]
			wheel += 1
		_throw(state, cfg, basis, wheel, min(total, 1.0))


## How hard a wheel digs, 0 to about 0.5: spinning, driving hard at speed, or being dragged sideways.
func _get_effort(state: VehicleState, cfg: ChassisConfig, basis: Basis, i: int) -> float:
	if not state.wheel_grounded[i]:
		return 0.0
	var slip: Vector2 = _get_slip(state, cfg, basis, i)
	var pull: float = clamp(state.wheel_fx[i] * 2.0, 0.0, 1.0) # None when coasting
	var effort: float = pull * (max(slip.x, 0.0) * 0.12 + max(state.esc_output, 0.0) * state.speed_mps * 0.032)
	return min(effort + max(absf(slip.y) - 0.35, 0.0) * 0.07, 0.5)


## How fast the tread moves over the ground: backwards (spinning) and to the right (m/s).
func _get_slip(state: VehicleState, cfg: ChassisConfig, basis: Basis, i: int) -> Vector2:
	var ahead: Vector3 = -basis.z.rotated(basis.y, -state.wheel_steer_rad[i])
	var v: Vector3 = state.velocity + state.angular_velocity.cross(state.wheel_contact_world[i] - state.position)
	return Vector2(state.wheel_omega[i] * cfg.get_tire_radius_m(i < 2) - v.dot(ahead), v.dot(ahead.cross(basis.y)))


func _throw(state: VehicleState, cfg: ChassisConfig, basis: Basis, i: int, effort: float) -> void:
	var slip: Vector2 = _get_slip(state, cfg, basis, i)
	var ahead: Vector3 = -basis.z
	var right: Vector3 = basis.x
	var puff: bool = randf() < PUFF_SHARE
	var up: float = randf_range(0.5, 1.0) * lerp(0.9, 2.8, effort) * (0.6 if puff else 1.0)
	var launch: Vector3 = -ahead * (clamp(slip.x, 0.0, 5.0) * randf_range(0.2, 0.6) + 0.10 * state.speed_mps) \
			+ right * (clamp(slip.y, -4.0, 4.0) * randf_range(0.3, 0.7) + randf_range(-0.35, 0.35)) + Vector3.UP * up
	var life: float = randf_range(0.45, 0.75) if puff else up / 4.9 + 0.04 # A clod is gone when it lands
	var size: float = randf_range(0.07, 0.11) if puff else randf_range(0.014, 0.034)
	var from: Vector3 = state.wheel_contact_world[i] + state.render_position - state.position - ahead * 0.02 + Vector3.UP * 0.008
	multimesh.set_instance_transform(_next, Transform3D(Basis(launch, Vector3(_clock - randf() * 0.016, life, size),
			Vector3(1.0 if puff else 0.0, randf_range(1.55, 1.8) if puff else randf_range(0.55, 1.05), randf() * TAU)), from))
	_next = (_next + 1) % POOL
