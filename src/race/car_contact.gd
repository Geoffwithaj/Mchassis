class_name CarContact
extends RefCounted

## Two cars touching. Each is a box seen from above, pushed apart and bounced with what its mass and inertia allow.
## Level cars meet at the height of their centres, so a knock alone doesn't tip them. Their tires catching as they are shoved
## sideways can, and so can a car that comes down on another.

const BOUNCE := 0.22            # Share of the closing speed given back, as for a board
const RUB := 0.25               # Friction between bodies
const SOFT_TOUCH := 0.25        # No bounce below this closing speed (m/s), so cars can lean on each other
const ALLOWED := 0.001          # Overlap left alone (m), which keeps a leaning pair touching
const PUSH := 0.5               # Share of the rest undone at each check,
const MOST_PUSH := 0.006        # up to this far (m): a car put down on another eases out instead of jumping
const BODY_HALF_HEIGHT := 0.05  # m
const CLEARS := 0.085           # Centres this far apart in height: one car is over the other


## Settles a touch between two cars. Returns how hard it was: the closing speed (m/s), 0 for a rub, or -1 if they don't touch.
static func settle(a: VehicleState, a_cfg: ChassisConfig, b: VehicleState, b_cfg: ChassisConfig) -> float:
	if absf(a.position.y - b.position.y) > CLEARS:
		return -1.0
	var box_a: Array = get_box(a, a_cfg)
	var box_b: Array = get_box(b, b_cfg)
	var n := Vector2.ZERO # From a to b, the shortest way out
	var depth: float = INF
	var between: Vector2 = box_b[0] - box_a[0]
	for axis in [box_a[1], box_a[2], box_b[1], box_b[2]]:
		var gap: float = between.dot(axis)
		var over: float = _reach(box_a, axis) + _reach(box_b, axis) - absf(gap)
		if over <= 0.0:
			return -1.0
		if over < depth:
			depth = over
			n = axis * (1.0 if gap >= 0.0 else -1.0)

	# Where they touch: the corners of each that are inside the other
	var spots: Array[Vector2] = _corners_inside(box_a, box_b) + _corners_inside(box_b, box_a)
	if spots.is_empty():
		spots.append(box_a[0] + between * 0.5)

	var inv_a: float = 1.0 / a_cfg.mass_kg
	var inv_b: float = 1.0 / b_cfg.mass_kg
	var turn_a := _inverse_inertia(a, a_cfg)
	var turn_b := _inverse_inertia(b, b_cfg)
	var n3 := Vector3(n.x, 0.0, n.y)
	var side := Vector3(-n.y, 0.0, n.x)
	var height: float = (a.position.y + b.position.y) * 0.5
	var points: Array = []
	var hardest: float = 0.0
	for spot in spots:
		var at := Vector3(spot.x, height, spot.y)
		var ra: Vector3 = at - a.position
		var rb: Vector3 = at - b.position
		var closing: float = -_speed_between(a, b, ra, rb).dot(n3)
		hardest = maxf(hardest, closing)
		points.append([ra, rb, _give(ra, n3, inv_a, turn_a) + _give(rb, n3, inv_b, turn_b), _give(ra, side, inv_a, turn_a) + _give(rb, side, inv_b, turn_b),
			closing * BOUNCE if closing > SOFT_TOUCH else 0.0, 0.0, 0.0])
	for _round in range(6): # Several corners share the push, so go over them until they agree
		for p in points:
			var push: float = maxf(p[5] + (p[4] - _speed_between(a, b, p[0], p[1]).dot(n3)) / p[2], 0.0)
			_shove(a, b, p[0], p[1], n3 * (push - p[5]), inv_a, inv_b, turn_a, turn_b)
			p[5] = push
			var rub: float = clampf(p[6] - _speed_between(a, b, p[0], p[1]).dot(side) / p[3], -RUB * push, RUB * push)
			_shove(a, b, p[0], p[1], side * (rub - p[6]), inv_a, inv_b, turn_a, turn_b)
			p[6] = rub

	var apart: Vector3 = n3 * minf(maxf(depth - ALLOWED, 0.0) * PUSH, MOST_PUSH) / (inv_a + inv_b)
	a.position -= apart * inv_a
	b.position += apart * inv_b
	return hardest if hardest > SOFT_TOUCH else 0.0


## A car's outline from above: [middle, unit vector along, unit vector across, half length, half width]. A car on its side is as wide as it is tall.
static func get_box(state: VehicleState, cfg: ChassisConfig) -> Array:
	var turn := Basis(state.orientation)
	var along := Vector2(turn.z.x, turn.z.z)
	if along.length_squared() < 0.04: # Standing on its nose or tail
		along = Vector2(turn.y.x, turn.y.z)
	along = along.normalized()
	var across := Vector2(-along.y, along.x)
	var half := Vector3(cfg.get_overall_width_m() * 0.5, BODY_HALF_HEIGHT, cfg.get_half_length_m())
	var reach := Vector2.ZERO
	for k in range(3):
		var edge := Vector2(turn[k].x, turn[k].z)
		reach += Vector2(absf(edge.dot(along)), absf(edge.dot(across))) * half[k]
	return [Vector2(state.position.x, state.position.z), along, across, reach.x, reach.y]


## How deep two cars are in each other (m), 0 when they are apart.
static func get_overlap(a: VehicleState, a_cfg: ChassisConfig, b: VehicleState, b_cfg: ChassisConfig) -> float:
	if absf(a.position.y - b.position.y) > CLEARS:
		return 0.0
	var box_a: Array = get_box(a, a_cfg)
	var box_b: Array = get_box(b, b_cfg)
	var depth: float = INF
	for axis in [box_a[1], box_a[2], box_b[1], box_b[2]]:
		depth = minf(depth, _reach(box_a, axis) + _reach(box_b, axis) - absf((box_b[0] - box_a[0]).dot(axis)))
	return maxf(depth, 0.0)


static func _reach(box: Array, axis: Vector2) -> float:
	return absf(axis.dot(box[1])) * box[3] + absf(axis.dot(box[2])) * box[4]


static func _corners_inside(box: Array, other: Array) -> Array[Vector2]:
	var inside: Array[Vector2] = []
	for corner in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		var p: Vector2 = box[0] + box[1] * box[3] * corner.x + box[2] * box[4] * corner.y
		var off: Vector2 = p - other[0]
		if absf(off.dot(other[1])) <= other[3] and absf(off.dot(other[2])) <= other[4]:
			inside.append(p)
	return inside


static func _speed_between(a: VehicleState, b: VehicleState, ra: Vector3, rb: Vector3) -> Vector3:
	return b.velocity + b.angular_velocity.cross(rb) - a.velocity - a.angular_velocity.cross(ra)


## Inverse inertia in world directions.
static func _inverse_inertia(state: VehicleState, cfg: ChassisConfig) -> Basis:
	var turn := Basis(state.orientation)
	var i: Vector3 = cfg.get_inertia_tensor()
	return turn * Basis.from_scale(Vector3(1.0 / i.x, 1.0 / i.y, 1.0 / i.z)) * turn.transposed()


## Speed a car gains at r for a unit push along way.
static func _give(r: Vector3, way: Vector3, inv_mass: float, inv_inertia: Basis) -> float:
	return inv_mass + (inv_inertia * r.cross(way)).cross(r).dot(way)


static func _shove(a: VehicleState, b: VehicleState, ra: Vector3, rb: Vector3, push: Vector3, inv_a: float, inv_b: float, turn_a: Basis, turn_b: Basis) -> void:
	a.velocity -= push * inv_a
	a.angular_velocity -= turn_a * ra.cross(push)
	b.velocity += push * inv_b
	b.angular_velocity += turn_b * rb.cross(push)
