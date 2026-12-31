class_name PitProps
extends RefCounted

## Pit tables and what lies on them: pit mats, chargers, toolboxes, tire stacks, cars, lamps, bags. Built from a few plain
## shapes each, all in the venue's one mesh. Our own designs, no brands.

const METAL := Color(0.36, 0.37, 0.39)
const DARK := Color(0.09, 0.09, 0.10)
const PAINTS: Array[Color] = [Color(0.80, 0.12, 0.10), Color(0.10, 0.26, 0.60), Color(0.95, 0.46, 0.08), Color(0.92, 0.92, 0.90), Color(0.93, 0.78, 0.10), Color(0.12, 0.48, 0.26), Color(0.12, 0.13, 0.15), Color(0.42, 0.62, 0.78)]
const TOPS: Array[Color] = [Color(0.86, 0.86, 0.84), Color(0.86, 0.86, 0.84), Color(0.60, 0.61, 0.63), Color(0.42, 0.32, 0.24)]
const MATS: Array[Color] = [Color(0.13, 0.20, 0.34), Color(0.20, 0.21, 0.23), Color(0.44, 0.46, 0.48), Color(0.34, 0.10, 0.10)]
const WHITE_CAP := Color(0.93, 0.93, 0.92)
const TOP := 0.75 # Height of a table (m)

var _parts: VenueMesh
var _shadows: VenueMesh
var _rng := RandomNumberGenerator.new()


func _init(parts: VenueMesh, shadows: VenueMesh, seed_number: int) -> void:
	_parts = parts
	_shadows = shadows
	_rng.seed = seed_number


## A folding table facing +Z of its yaw, with a driver's kit on it.
func add_table(o: Vector3, yaw: float, items: int) -> void:
	var b := Basis(Vector3.UP, yaw)
	_parts.box(Vector3(1.83, 0.035, 0.76), o + Vector3(0, TOP - 0.018, 0), TOPS[_rng.randi() % TOPS.size()], yaw)
	for lx in [-0.72, 0.72]:
		for lz in [-0.30, 0.30]:
			_parts.box(Vector3(0.028, TOP - 0.03, 0.028), o + b * Vector3(lx, TOP * 0.5 - 0.015, lz), METAL, yaw)
		_parts.box(Vector3(0.022, 0.022, 0.60), o + b * Vector3(lx, 0.16, 0), METAL, yaw)
	_shadows.shadow_rect(o + Vector3(0, -0.010, 0), Vector2(1.5, 0.5) if absf(cos(yaw)) > 0.7 else Vector2(0.5, 1.5), 0.45, 0.8)

	# Work mat with the car on it, then the rest wherever there is room
	var mat_x: float = _rng.randf_range(-0.25, 0.25)
	_parts.box(Vector3(0.62, 0.006, 0.44), o + b * Vector3(mat_x, TOP + 0.003, 0.10), MATS[_rng.randi() % MATS.size()], yaw)
	if _rng.randf() < 0.75:
		add_car(o + b * Vector3(mat_x + 0.06, TOP + 0.02, 0.10), yaw + _rng.randf_range(0.9, 2.2), PAINTS[_rng.randi() % PAINTS.size()])
	var slots: Array = [Vector2(-0.76, 0.16), Vector2(-0.74, -0.20), Vector2(-0.46, -0.25), Vector2(-0.14, -0.26), Vector2(0.18, -0.26), Vector2(0.50, -0.24), Vector2(0.76, -0.18), Vector2(0.72, 0.18)]
	var kinds: Array = [_add_toolbox, _add_charger, _add_tires, _add_bottles, _add_laptop, _add_lamp, _add_drawers, _add_shell_stand]
	var turn: int = _rng.randi() % kinds.size()
	for i in range(mini(items, slots.size())):
		var pick: int = _rng.randi() % slots.size()
		var at: Vector2 = slots[pick]
		slots.remove_at(pick)
		kinds[(turn + i * 3) % kinds.size()].call(o + b * Vector3(at.x, TOP, at.y), yaw + _rng.randf_range(-0.2, 0.2))


## A 1/10 car, seen from metres away: body, cabin, dark glass and wheels.
func add_car(o: Vector3, yaw: float, paint: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	_parts.taper(o + Vector3(0, 0.012, 0), Vector2(0.17, 0.38), Vector2(0.155, 0.35), 0.045, paint, yaw)
	_parts.taper(o + b * Vector3(0, 0.057, 0.02), Vector2(0.145, 0.20), Vector2(0.115, 0.12), 0.036, Color(0.10, 0.12, 0.15), yaw)
	_parts.box(Vector3(0.112, 0.004, 0.115), o + b * Vector3(0, 0.095, 0.02), paint, yaw)
	for x in [-1.0, 1.0]:
		for z in [-0.115, 0.115]:
			_parts.disc(o + b * Vector3(x * 0.088, 0.03, z), b * Vector3(x, 0, 0), 0.031, DARK, 8)


func add_chair(o: Vector3, yaw: float, bright: bool) -> void:
	var b := Basis(Vector3.UP, yaw)
	var seat := Color(0.86, 0.36, 0.12) if bright else Color(0.34, 0.36, 0.40)
	_parts.box(Vector3(0.42, 0.03, 0.40), o + Vector3(0, 0.44, 0), seat, yaw)
	_parts.box(Vector3(0.42, 0.24, 0.03), o + b * Vector3(0, 0.76, -0.20), seat, yaw)
	for lx in [-0.20, 0.20]:
		_parts.box(Vector3(0.025, 0.88, 0.025), o + b * Vector3(lx, 0.44, -0.20), Color(0.40, 0.38, 0.35), yaw)
		_parts.box(Vector3(0.025, 0.44, 0.025), o + b * Vector3(lx, 0.22, 0.18), Color(0.40, 0.38, 0.35), yaw)
	_shadows.shadow_rect(o + Vector3(0, -0.010, 0), Vector2(0.3, 0.3), 0.2, 0.7)


## Hauler bag, cooler or crate on the floor.
func add_floor_item(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	match _rng.randi() % 3:
		0:
			var c: Color = [Color(0.12, 0.13, 0.15), Color(0.12, 0.18, 0.32), Color(0.40, 0.09, 0.09)][_rng.randi() % 3]
			_parts.taper(o, Vector2(0.60, 0.36), Vector2(0.56, 0.33), 0.40, c, yaw)
			for y in [0.13, 0.26]:
				_parts.box(Vector3(0.585, 0.012, 0.36), o + Vector3(0, y, 0), c * 1.9, yaw)
			_parts.box(Vector3(0.20, 0.03, 0.04), o + Vector3(0, 0.42, 0), DARK, yaw)
		1:
			_parts.taper(o, Vector2(0.50, 0.32), Vector2(0.54, 0.35), 0.32, [Color(0.12, 0.30, 0.62), Color(0.72, 0.13, 0.11)][_rng.randi() % 2], yaw)
			_parts.taper(o + Vector3(0, 0.32, 0), Vector2(0.56, 0.37), Vector2(0.53, 0.34), 0.07, Color(0.92, 0.92, 0.90), yaw)
		2:
			_parts.box(Vector3(0.44, 0.26, 0.34), o + Vector3(0, 0.13, 0), Color(0.16, 0.17, 0.19), yaw)
			for i in range(3):
				_parts.taper(o + b * Vector3(-0.13 + i * 0.13, 0.26, 0.02), Vector2(0.10, 0.22), Vector2(0.09, 0.20), _rng.randf_range(0.04, 0.12), PAINTS[_rng.randi() % PAINTS.size()], yaw)
	_shadows.shadow_rect(o + Vector3(0, -0.010, 0), Vector2(0.5, 0.3) if absf(cos(yaw)) > 0.7 else Vector2(0.3, 0.5), 0.16)


func _add_toolbox(o: Vector3, yaw: float) -> void:
	var c: Color = PAINTS[[0, 1, 6, 2][_rng.randi() % 4]]
	_parts.taper(o, Vector2(0.38, 0.19), Vector2(0.40, 0.20), 0.13, c, yaw)
	_parts.taper(o + Vector3(0, 0.13, 0), Vector2(0.41, 0.21), Vector2(0.36, 0.15), 0.05, DARK * 1.6, yaw)
	_parts.box(Vector3(0.16, 0.02, 0.025), o + Vector3(0, 0.20, 0), DARK, yaw)
	_parts.box(Vector3(0.04, 0.05, 0.006), o + Basis(Vector3.UP, yaw) * Vector3(0, 0.12, 0.104), METAL * 1.9, yaw)


func _add_charger(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_parts.taper(o, Vector2(0.17, 0.15), Vector2(0.16, 0.12), 0.07, Color(0.14, 0.15, 0.17), yaw)
	_parts.quad(o + b * Vector3(-0.055, 0.018, 0.077), b * Vector3(0.11, 0, 0), b * Vector3(0, 0.040, -0.010), b * Vector3(0, 0.2, 1), Color(0.35, 0.75, 0.95), Rect2(0, 0, 1, 1), 1.3)
	for i in range(_rng.randi_range(1, 3)): # Batteries waiting
		_parts.box(Vector3(0.046, 0.025, 0.138), o + b * Vector3(0.12 + i * 0.055, 0.0125, 0.02), PAINTS[_rng.randi() % PAINTS.size()], yaw + _rng.randf_range(-0.2, 0.2))


func _add_tires(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in range(4):
		var high: int = _rng.randi_range(1, 3)
		var at: Vector3 = o + b * Vector3(-0.035 + (i % 2) * 0.07, 0, -0.035 + (i / 2) * 0.07)
		_parts.cone(at, 0.031, 0.031, 0.026 * high, DARK, 9)
		_parts.cone(at + Vector3(0, 0.026 * high - 0.001, 0), 0.020, 0.018, 0.003, Color(0.90, 0.90, 0.88), 8)


func _add_bottles(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in range(_rng.randi_range(2, 5)):
		var at: Vector3 = o + b * Vector3(-0.09 + i * 0.055, 0, _rng.randf_range(-0.05, 0.05))
		var tall: float = _rng.randf_range(0.07, 0.19)
		_parts.cone(at, 0.021, 0.021, tall, PAINTS[_rng.randi() % PAINTS.size()], 8)
		_parts.cone(at + Vector3(0, tall, 0), 0.014, 0.010, 0.03, WHITE_CAP if i % 2 == 0 else DARK, 7)


func _add_laptop(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_parts.box(Vector3(0.33, 0.015, 0.22), o + b * Vector3(0, 0.008, 0.06), Color(0.30, 0.31, 0.33), yaw)
	_parts.quad(o + b * Vector3(-0.165, 0.015, -0.05), b * Vector3(0.33, 0, 0), b * Vector3(0, 0.21, -0.06), b * Vector3(0, 0.27, 1), DARK)
	_parts.quad(o + b * Vector3(-0.150, 0.028, -0.050), b * Vector3(0.30, 0, 0), b * Vector3(0, 0.18, -0.052), b * Vector3(0, 0.27, 1), Color(0.45, 0.66, 0.85), Rect2(0, 0, 1, 1), 1.1)
	_parts.quad(o + b * Vector3(-0.165, 0.015, -0.055), b * Vector3(0.33, 0, 0), b * Vector3(0, 0.21, -0.06), b * Vector3(0, -0.27, -1), Color(0.30, 0.31, 0.33))


func _add_lamp(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_parts.cone(o, 0.07, 0.06, 0.02, DARK * 1.5, 10)
	_parts.box(Vector3(0.015, 0.40, 0.015), o + Vector3(0, 0.21, 0), METAL * 1.4, yaw)
	_parts.box(Vector3(0.36, 0.022, 0.05), o + b * Vector3(0.06, 0.41, 0.06), Color(0.86, 0.87, 0.88), yaw)


func _add_drawers(o: Vector3, yaw: float) -> void:
	_parts.box(Vector3(0.30, 0.24, 0.18), o + Vector3(0, 0.12, 0), Color(0.20, 0.21, 0.24), yaw)
	for row in range(3):
		for col in range(3):
			_parts.box(Vector3(0.088, 0.062, 0.01), o + Basis(Vector3.UP, yaw) * Vector3(-0.096 + col * 0.096, 0.045 + row * 0.075, 0.092), Color(0.60, 0.68, 0.74), yaw)


func _add_shell_stand(o: Vector3, yaw: float) -> void:
	_parts.taper(o, Vector2(0.12, 0.18), Vector2(0.10, 0.16), 0.08, DARK * 1.8, yaw)
	add_car(o + Vector3(0, 0.07, 0), yaw + 1.2, PAINTS[_rng.randi() % PAINTS.size()])
