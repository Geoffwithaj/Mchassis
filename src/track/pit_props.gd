class_name PitProps
extends RefCounted

## Pit tables and what lies on them: pit mats, chargers, toolboxes, tire stacks, cars, lamps, bags. Rounded shapes
## that share one mesh and one picture sheet of materials, props.png. Our own designs, no brands.

const METAL := Color(0.36, 0.37, 0.39)
const DARK := Color(0.09, 0.09, 0.10)
const PAINTS: Array[Color] = [Color(0.80, 0.12, 0.10), Color(0.10, 0.26, 0.60), Color(0.95, 0.46, 0.08), Color(0.92, 0.92, 0.90), Color(0.93, 0.78, 0.10), Color(0.12, 0.48, 0.26), Color(0.12, 0.13, 0.15), Color(0.42, 0.62, 0.78)]
const TOPS: Array[Color] = [Color(0.86, 0.86, 0.84), Color(0.86, 0.86, 0.84), Color(0.60, 0.61, 0.63), Color(0.42, 0.32, 0.24)]
const MATS: Array[Color] = [Color(0.13, 0.20, 0.34), Color(0.20, 0.21, 0.23), Color(0.44, 0.46, 0.48), Color(0.34, 0.10, 0.10)]
const WHITE_CAP := Color(0.93, 0.93, 0.92)
const TOP := 0.75 # Height of a table (m)
const UNDER := 0.62 # Light left under a table

enum {FABRIC, PLASTIC, PAINT, LAMINATE, WOOD, RUBBER, PRINT, PLAIN} # Strips of props.png, from the top

var _parts: VenueMesh
var _shadows: VenueMesh
var _spots: VenueMesh
var _rng := RandomNumberGenerator.new()


## parts takes the props material, which has the picture sheet.
func _init(parts: VenueMesh, shadows: VenueMesh, seed_number: int) -> void:
	_parts = parts
	_shadows = shadows
	_rng.seed = seed_number


## Where the next things go. spots takes the shade on table tops; null leaves it out.
func set_parts(parts: VenueMesh, spots: VenueMesh) -> void:
	_parts = parts
	_spots = spots


func _of(material: int) -> VenueMesh:
	_parts.strip = material
	return _parts


## Shade under something that stands on a table.
func _settle(o: Vector3, size: Vector2, yaw: float) -> void:
	if _spots == null:
		return
	if absf(sin(yaw)) > 0.7:
		size = Vector2(size.y, size.x)
	_spots.shadow_rect(o + Vector3(0, 0.0035, 0), size, 0.035, 0.75)


## A folding table facing +Z of its yaw, with a driver's kit on it.
func add_table(o: Vector3, yaw: float, items: int) -> void:
	var b := Basis(Vector3.UP, yaw)
	var top: Color = TOPS[_rng.randi() % TOPS.size()]
	_of(WOOD if top.r < 0.5 else LAMINATE).rounded(o + Vector3(0, TOP - 0.036, 0), Vector2(1.80, 0.73), Vector2(1.83, 0.76), 0.036, 0.022, top * (1.7 if top.r < 0.5 else 1.0), yaw, 0.7)
	for lx in [-0.72, 0.72]:
		for lz in [-0.30, 0.30]:
			_of(PAINT).box(Vector3(0.026, TOP - 0.03, 0.026), o + b * Vector3(lx, TOP * 0.5 - 0.015, lz), METAL, yaw)
			_of(RUBBER).box(Vector3(0.036, 0.035, 0.036), o + b * Vector3(lx, 0.0175, lz), DARK, yaw)
		_of(PAINT).box(Vector3(0.022, 0.022, 0.60), o + b * Vector3(lx, 0.16, 0), METAL, yaw)
	_shadows.shadow_rect(o + Vector3(0, -0.010, 0), Vector2(1.5, 0.5) if absf(cos(yaw)) > 0.7 else Vector2(0.5, 1.5), 0.45, 0.8)

	# Work mat with the car on it, then the rest wherever there is room
	var mat_x: float = _rng.randf_range(-0.25, 0.25)
	_of(FABRIC).rounded(o + b * Vector3(mat_x, TOP, 0.10), Vector2(0.62, 0.44), Vector2(0.62, 0.44), 0.006, 0.02, MATS[_rng.randi() % MATS.size()] * 1.15, yaw, 0.8)
	if _rng.randf() < 0.75:
		var turned: float = yaw + _rng.randf_range(0.9, 2.2)
		add_car(o + b * Vector3(mat_x + 0.06, TOP + 0.006, 0.10), turned, PAINTS[_rng.randi() % PAINTS.size()])
	var slots: Array = [Vector2(-0.76, 0.16), Vector2(-0.74, -0.20), Vector2(-0.46, -0.25), Vector2(-0.14, -0.26), Vector2(0.18, -0.26), Vector2(0.50, -0.24), Vector2(0.76, -0.18), Vector2(0.72, 0.18)]
	var kinds: Array = [_add_toolbox, _add_charger, _add_tires, _add_bottles, _add_laptop, _add_lamp, _add_drawers, _add_shell_stand]
	var turn: int = _rng.randi() % kinds.size()
	for i in range(mini(items, slots.size())):
		var pick: int = _rng.randi() % slots.size()
		var at: Vector2 = slots[pick]
		slots.remove_at(pick)
		kinds[(turn + i * 3) % kinds.size()].call(o + b * Vector3(at.x, TOP, at.y), yaw + _rng.randf_range(-0.2, 0.2))


## A 1/10 car, seen from metres away: body, dark glass, roof and wheels.
func add_car(o: Vector3, yaw: float, paint: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	_settle(o + Vector3(0, 0.003, 0), Vector2(0.15, 0.34), yaw)
	_of(PLAIN).rounded(o + Vector3(0, 0.014, 0), Vector2(0.172, 0.39), Vector2(0.166, 0.375), 0.048, 0.026, paint, yaw, 0.6)
	_of(PLAIN).rounded(o + b * Vector3(0, 0.057, 0.02), Vector2(0.150, 0.215), Vector2(0.118, 0.125), 0.036, 0.012, Color(0.10, 0.12, 0.15), yaw, 1.0)
	_of(PLAIN).rounded(o + b * Vector3(0, 0.090, 0.02), Vector2(0.122, 0.130), Vector2(0.112, 0.115), 0.009, 0.009, paint, yaw, 1.0)
	for x in [-1.0, 1.0]:
		for z in [-0.115, 0.115]:
			var at: Vector3 = o + b * Vector3(x * 0.0875, 0.031, z)
			_of(RUBBER).disc(at, b * Vector3(x, 0, 0), 0.031, DARK, 10)
			_of(PLAIN).disc(at + b * Vector3(x * 0.001, 0, 0), b * Vector3(x, 0, 0), 0.018, Color(0.80, 0.80, 0.78), 8)


func add_chair(o: Vector3, yaw: float, bright: bool) -> void:
	var b := Basis(Vector3.UP, yaw)
	var seat := Color(0.86, 0.36, 0.12) if bright else Color(0.34, 0.36, 0.40)
	_of(PLASTIC if bright else FABRIC).rounded(o + Vector3(0, 0.42, 0), Vector2(0.40, 0.38), Vector2(0.43, 0.41), 0.05, 0.035, seat, yaw, 0.7)
	_of(PLASTIC if bright else FABRIC).rounded(o + b * Vector3(0, 0.63, -0.20), Vector2(0.42, 0.05), Vector2(0.38, 0.045), 0.27, 0.05, seat, yaw, 0.8)
	for lx in [-0.20, 0.20]:
		_of(PAINT).box(Vector3(0.022, 0.66, 0.022), o + b * Vector3(lx, 0.33, -0.20), METAL * 1.2, yaw)
		_of(PAINT).box(Vector3(0.022, 0.43, 0.022), o + b * Vector3(lx, 0.215, 0.17), METAL * 1.2, yaw)
	_shadows.shadow_rect(o + Vector3(0, -0.010, 0), Vector2(0.3, 0.3), 0.2, 0.7)


## Hauler bag, cooler or crate on the floor under a table.
func add_floor_item(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	match _rng.randi() % 3:
		0: # Soft bag with a zipped lid, straps and a grab handle
			var c: Color = [Color(0.15, 0.16, 0.18), Color(0.13, 0.20, 0.36), Color(0.42, 0.10, 0.10)][_rng.randi() % 3] * UNDER * 1.35
			_of(FABRIC).rounded(o, Vector2(0.58, 0.34), Vector2(0.60, 0.36), 0.27, 0.030, c, yaw)
			_of(FABRIC).rounded(o + Vector3(0, 0.262, 0), Vector2(0.605, 0.365), Vector2(0.57, 0.33), 0.145, 0.065, c * 1.08, yaw, 0.35)
			for x in [-0.17, 0.17]:
				_of(FABRIC).rounded(o + b * Vector3(x, 0.02, 0), Vector2(0.04, 0.372), Vector2(0.04, 0.376), 0.392, 0.03, DARK * 1.3, yaw)
			_of(FABRIC).rounded(o + b * Vector3(0, 0.05, 0.172), Vector2(0.27, 0.03), Vector2(0.25, 0.025), 0.17, 0.02, c * 0.92, yaw)
			_of(RUBBER).rounded(o + Vector3(0, 0.405, 0), Vector2(0.20, 0.035), Vector2(0.15, 0.03), 0.025, 0.012, DARK, yaw, 1.0)
		1: # Cooler
			var c: Color = [Color(0.14, 0.33, 0.64), Color(0.74, 0.14, 0.12)][_rng.randi() % 2] * UNDER * 1.3
			var lid := Color(0.90, 0.90, 0.87) * UNDER * 1.35
			_of(PLASTIC).rounded(o, Vector2(0.49, 0.31), Vector2(0.54, 0.35), 0.31, 0.035, c, yaw)
			_of(PLASTIC).rounded(o + Vector3(0, 0.305, 0), Vector2(0.565, 0.375), Vector2(0.545, 0.355), 0.075, 0.035, lid, yaw, 0.6)
			for x in [-1.0, 1.0]:
				_of(PLASTIC).rounded(o + b * Vector3(x * 0.275, 0.22, 0), Vector2(0.03, 0.17), Vector2(0.03, 0.17), 0.035, 0.014, lid, yaw, 0.6)
			_of(PLASTIC).rounded(o + b * Vector3(0, 0.255, 0.176), Vector2(0.06, 0.014), Vector2(0.06, 0.014), 0.075, 0.007, lid, yaw, 0.8)
		2: # Open crate with bodies and bags in it
			var c := Color(0.17, 0.18, 0.20)
			_of(PLASTIC).rounded(o, Vector2(0.42, 0.32), Vector2(0.45, 0.35), 0.24, 0.025, c, yaw)
			_of(PLASTIC).rounded(o + Vector3(0, 0.215, 0), Vector2(0.475, 0.375), Vector2(0.475, 0.375), 0.035, 0.014, c * 1.2, yaw, 0.6)
			for i in range(3):
				_of(FABRIC if i == 1 else PLAIN).rounded(o + b * Vector3(-0.13 + i * 0.13, 0.24, 0.02), Vector2(0.115, 0.25), Vector2(0.095, 0.21), _rng.randf_range(0.05, 0.12), 0.03, PAINTS[_rng.randi() % PAINTS.size()] * UNDER * 1.2, yaw + _rng.randf_range(-0.1, 0.1), 0.5)
	_shadows.shadow_rect(o + Vector3(0, -0.010, 0), Vector2(0.5, 0.3) if absf(cos(yaw)) > 0.7 else Vector2(0.3, 0.5), 0.16)


func _add_toolbox(o: Vector3, yaw: float) -> void:
	var c: Color = PAINTS[[0, 1, 6, 2][_rng.randi() % 4]]
	var b := Basis(Vector3.UP, yaw)
	_settle(o, Vector2(0.36, 0.17), yaw)
	_of(PLASTIC).rounded(o, Vector2(0.375, 0.185), Vector2(0.40, 0.20), 0.13, 0.014, c, yaw)
	_of(PLASTIC).rounded(o + Vector3(0, 0.128, 0), Vector2(0.415, 0.215), Vector2(0.37, 0.16), 0.055, 0.022, DARK * 1.7, yaw, 0.7)
	_of(RUBBER).rounded(o + Vector3(0, 0.183, 0), Vector2(0.19, 0.030), Vector2(0.15, 0.026), 0.026, 0.012, DARK * 1.2, yaw, 0.4)
	for x in [-0.11, 0.11]:
		_of(PAINT).rounded(o + b * Vector3(x, 0.092, 0.102), Vector2(0.035, 0.012), Vector2(0.035, 0.010), 0.05, 0.005, METAL * 1.9, yaw, 1.0)


func _add_charger(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_settle(o, Vector2(0.16, 0.14), yaw)
	_of(PLASTIC).rounded(o, Vector2(0.17, 0.15), Vector2(0.16, 0.12), 0.07, 0.012, Color(0.16, 0.17, 0.19), yaw)
	_of(PRINT).quad(o + b * Vector3(-0.055, 0.016, 0.0765), b * Vector3(0.11, 0, 0), b * Vector3(0, 0.040, -0.008), b * Vector3(0, 0.2, 1), Color(1.0, 1.0, 1.0), Rect2(0.755, 1, 0.105, -1), 1.3)
	for i in range(_rng.randi_range(1, 3)): # Batteries waiting
		_of(PLASTIC).rounded(o + b * Vector3(0.12 + i * 0.055, 0, 0.02), Vector2(0.046, 0.138), Vector2(0.046, 0.138), 0.025, 0.006, PAINTS[_rng.randi() % PAINTS.size()], yaw + _rng.randf_range(-0.2, 0.2))


func _add_tires(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_settle(o, Vector2(0.11, 0.11), yaw)
	for i in range(4):
		var high: int = _rng.randi_range(1, 3)
		var at: Vector3 = o + b * Vector3(-0.035 + (i % 2) * 0.07, 0, -0.035 + (i / 2) * 0.07)
		for k in range(high):
			_of(RUBBER).turned(at + Vector3(0, 0.026 * k, 0), [[0.028, 0.0, 0.4], [0.032, 0.006, 1.0], [0.032, 0.020, 1.0], [0.028, 0.026, 1.1]], DARK * 1.15, 10)
		_of(PLAIN).cone(at + Vector3(0, 0.026 * high - 0.001, 0), 0.020, 0.018, 0.003, Color(0.90, 0.90, 0.88), 8)


func _add_bottles(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in range(_rng.randi_range(2, 5)):
		var at: Vector3 = o + b * Vector3(-0.09 + i * 0.055, 0, _rng.randf_range(-0.05, 0.05))
		var tall: float = _rng.randf_range(0.07, 0.19)
		_settle(at, Vector2(0.03, 0.03), yaw)
		_of(PLASTIC).turned(at, [[0.020, 0.0, 0.5], [0.022, 0.012, 1.0], [0.022, tall * 0.85, 1.0], [0.012, tall, 1.0]], PAINTS[_rng.randi() % PAINTS.size()], 10)
		_of(PLAIN).turned(at + Vector3(0, tall, 0), [[0.013, 0.0, 0.8], [0.012, 0.024, 1.0], [0.008, 0.030, 1.0]], WHITE_CAP if i % 2 == 0 else DARK, 8)


func _add_laptop(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var shell := Color(0.32, 0.33, 0.35)
	_settle(o + b * Vector3(0, 0, 0.06), Vector2(0.32, 0.21), yaw)
	_of(PLAIN).rounded(o + b * Vector3(0, 0, 0.06), Vector2(0.33, 0.22), Vector2(0.33, 0.22), 0.015, 0.010, shell, yaw)
	_of(PRINT).quad(o + b * Vector3(-0.150, 0.0156, -0.035), b * Vector3(0.30, 0, 0), b * Vector3(0, 0, 0.18), Vector3.UP, Color.WHITE, Rect2(0.38, 0, 0.36, 1))
	var tilt := Vector3(0, 0.21, -0.06)
	var screen: int = _rng.randi() % 2
	_of(PLAIN).quad(o + b * Vector3(-0.165, 0.015, -0.05), b * Vector3(0.33, 0, 0), b * tilt, b * Vector3(0, 0.27, 1), DARK)
	_of(PRINT).quad(o + b * Vector3(-0.155, 0.026, -0.0515), b * Vector3(0.31, 0, 0), b * (tilt * 0.90), b * Vector3(0, 0.27, 1), Color.WHITE, Rect2(0.005 + 0.185 * screen, 1, 0.175, -1), 1.05)
	_of(PLAIN).quad(o + b * Vector3(-0.165, 0.015, -0.058), b * Vector3(0.33, 0, 0), b * tilt, b * Vector3(0, -0.27, -1), shell)


func _add_lamp(o: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_settle(o, Vector2(0.11, 0.11), yaw)
	_of(PLASTIC).turned(o, [[0.070, 0.0, 0.6], [0.070, 0.012, 1.0], [0.050, 0.022, 1.0]], DARK * 1.5, 14)
	_of(PAINT).box(Vector3(0.013, 0.40, 0.013), o + Vector3(0, 0.21, 0), METAL * 1.4, yaw)
	_of(PLAIN).rounded(o + b * Vector3(0.06, 0.40, 0.06), Vector2(0.36, 0.045), Vector2(0.35, 0.035), 0.022, 0.012, Color(0.86, 0.87, 0.88), yaw, 1.0)


func _add_drawers(o: Vector3, yaw: float) -> void:
	_settle(o, Vector2(0.28, 0.16), yaw)
	_of(PLASTIC).rounded(o, Vector2(0.30, 0.18), Vector2(0.30, 0.18), 0.24, 0.010, Color(0.20, 0.21, 0.24), yaw)
	for row in range(3):
		for col in range(3):
			_of(PRINT).quad(o + Basis(Vector3.UP, yaw) * Vector3(-0.140 + col * 0.096, 0.014 + row * 0.075, 0.0915), Basis(Vector3.UP, yaw) * Vector3(0.088, 0, 0), Vector3(0, 0.064, 0), Basis(Vector3.UP, yaw) * Vector3.BACK, Color.WHITE, Rect2(0.875, 1, 0.115, -1))


func _add_shell_stand(o: Vector3, yaw: float) -> void:
	_settle(o, Vector2(0.10, 0.16), yaw)
	_of(PLASTIC).rounded(o, Vector2(0.12, 0.18), Vector2(0.10, 0.16), 0.08, 0.012, DARK * 1.8, yaw)
	add_car(o + Vector3(0, 0.07, 0), yaw + 1.2, PAINTS[_rng.randi() % PAINTS.size()])
