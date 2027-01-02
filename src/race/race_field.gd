class_name RaceField
extends RefCounted

## All the cars on a track at once. Cars near each other move in short slices, with a look at who touches whom after each,
## as two cars can meet faster than a body is wide in one frame. The rest take the whole frame in one go, which is cheaper.

const SLICE := 0.004            # s
const NEAR := 0.55              # Cars closer than this could touch: twice from the middle of a car to its corner, and a bit (m)

var cars: Array[RaceCar] = []
var touches: int = 0            # Knocks between cars so far, not counting rubbing


func step(dt: float) -> void:
	dt = minf(dt, RCPhysicsSolver.MAX_FRAME_DT)
	var seen: Array = cars.map(func(c): return c.seen())
	for k in range(cars.size()):
		cars[k].think(seen.slice(0, k) + seen.slice(k + 1), dt)

	var pairs: Array = _find_near(dt)
	var close: Array[RaceCar] = []
	for pair in pairs:
		for car in pair:
			if not car in close:
				close.append(car)
	for car in cars:
		if not car in close:
			car.move(dt)
	if not pairs.is_empty():
		var slices: int = ceili(dt / SLICE)
		for _i in range(slices):
			for car in close:
				car.move(dt / slices)
			for pair in pairs:
				_touch(pair[0], pair[1])
		for car in close: # Draw them where they were pushed to
			car.state.update_render_pose(car.solver._accumulator)

	for k in range(cars.size()):
		cars[k].finish(cars.slice(0, k) + cars.slice(k + 1), dt)


func _find_near(dt: float) -> Array:
	var pairs: Array = []
	for i in range(cars.size()):
		for j in range(i + 1, cars.size()):
			var a: VehicleState = cars[i].state
			var b: VehicleState = cars[j].state
			if a.position.distance_to(b.position) < NEAR + ((a.velocity - b.velocity).length() + 1.0) * dt:
				pairs.append([cars[i], cars[j]])
	return pairs


func _touch(a: RaceCar, b: RaceCar) -> void:
	var hit: float = CarContact.settle(a.state, a.cfg, b.state, b.cfg)
	if hit < 0.0:
		return
	if hit > 0.0 and a.since_touch > 0.3 and b.since_touch > 0.3:
		touches += 1
	for car in [a, b]:
		car.touched(hit)
