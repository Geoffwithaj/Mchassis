extends SceneTree
## Trial: does a chassis that twists drive differently from a rigid one?
##   godot --headless --path . -s tools/flex_test.gd -- modern_mini m07 [sauce]
## For each stiffness (N·m per radian, 0 = rigid) prints steady cornering, a quick steering input, a quick left-right,
## lift-off, a curb under the inside wheels, and how much spring, bar and ride height changes still do. "Match" is a
## rigid car whose front/rear roll stiffness was moved until its steady balance equals the medium chassis.

const DT := 0.002

class Curb extends TrackData:
	var height := 0.0
	var centre := Vector2.ZERO
	func set_active_region(_x: float, _z: float, _reach: float) -> void: pass
	func has_active_discs() -> bool: return height > 0.0
	func has_active_walls() -> bool: return false
	func get_grip_scale(_x: float, _z: float) -> float: return 1.0
	func get_ground_height(x: float, z: float) -> float:
		var d: float = Vector2(x, z).distance_to(centre)
		return height * (0.5 + 0.5 * cos(PI * d / 0.12)) if d < 0.12 else 0.0

var _class: String
var _car: String
var _sauce: float


func _car_with(k: float, shift: float, change: String = "") -> ChassisConfig:
	var c := ChassisConfig.new()
	c.load_catalogs()
	c.apply_class(_class)
	c.apply_chassis_preset(_car)
	c.tire_sauce = _sauce
	c.torsion_nm_per_rad = k
	c.trial_roll_shift = shift
	match change:
		"front spring soft": c.front_spring = c.get_spring_options("front")[0][0]
		"front spring hard": c.front_spring = c.get_spring_options("front")[-1][0]
		"front bar off": c.swaybar_front = 0.0
		"front bar full": c.swaybar_front = 1.0
		"rear bar off": c.swaybar_rear = 0.0
		"rear bar full": c.swaybar_rear = 1.0
		"front bar -20%": c.swaybar_front = max(c.swaybar_front - 0.2, 0.0)
		"front bar +20%": c.swaybar_front += 0.2
		"rear bar -20%": c.swaybar_rear = max(c.swaybar_rear - 0.2, 0.0)
		"rear bar +20%": c.swaybar_rear += 0.2
		"rear low": c.ride_height_rear_mm -= 0.5
		"rear high": c.ride_height_rear_mm += 1.0
	return c


func _start(c: ChassisConfig, v: float) -> VehicleState:
	var s := VehicleState.new()
	s.reset(Vector3.ZERO, 0.0, c.get_cg_height_m())
	s.velocity = Vector3(0.0, 0.0, -v)
	for i in range(4):
		s.wheel_omega[i] = v / c.get_tire_radius_m(i < 2)
	return s


func _slide(s: VehicleState) -> float:
	var l: Vector3 = Basis(s.orientation).inverse() * s.velocity
	return rad_to_deg(atan2(l.x, -l.z)) if s.speed_mps > 1.0 else 0.0


func _hold(s: VehicleState, v: float) -> float:
	return clamp((v - s.speed_mps) * 1.2 + 0.12, 0.0, 1.0)


## Balance (front slip angle minus rear, degrees: more = more push), cornering g and roll at a fixed steering angle
func _steady(c: ChassisConfig, steer: float = 0.5, v: float = 4.5) -> Array:
	var s := _start(c, v)
	var p := RCPhysicsSolver.new()
	var push := 0.0
	var g := 0.0
	var share := 0.0
	for i in range(2000):
		p.step(s, c, null, min(i * DT, 1.0) * steer, _hold(s, v), 0.0, DT)
		if s.is_flipped:
			return [99.0, 0.0, 0.0, "ROLLS"]
		if i >= 1500:
			push += rad_to_deg(abs(s.wheel_slip_angle[0] + s.wheel_slip_angle[1]) - abs(s.wheel_slip_angle[2] + s.wheel_slip_angle[3])) * 0.5 / 500.0
			g += abs(s.angular_velocity.y) * s.speed_mps / 9.81 / 500.0
			var f: float = abs(s.wheel_load_n[0] - s.wheel_load_n[1])
			share += 100.0 * f / max(f + abs(s.wheel_load_n[2] - s.wheel_load_n[3]), 0.01) / 500.0
	return [push, g, share, "%.2fg push %.2f° front takes %.0f%%" % [g, push, share]]


func _peak(c: ChassisConfig) -> String:
	var s := _start(c, 5.0)
	var p := RCPhysicsSolver.new()
	var g := 0.0
	var best := 0.0
	for i in range(4500):
		p.step(s, c, null, min(i * DT / 7.0, 1.0), _hold(s, 5.0), 0.0, DT)
		g = lerp(g, abs(s.angular_velocity.y) * s.speed_mps / 9.81, 0.008)
		if s.is_flipped:
			return "%.2fg ROLLS" % best
		best = max(best, g)
	return "%.2fg" % best


## Returns yaw rate over time (sampled every 10 ms) plus the peak slide and whether it rolled
func _drive(c: ChassisConfig, kind: String) -> Dictionary:
	var v: float = 6.0 if kind != "curb" else 4.5
	var s := _start(c, v)
	var p := RCPhysicsSolver.new()
	var track: Curb = null
	var out := {"yaw": [], "slide": 0.0, "end": "", "low": 99.0}
	if kind == "curb":
		track = Curb.new()
	for i in range(1500):
		var t: float = i * DT
		var steer := 0.0
		var gas: float = _hold(s, v)
		var brake := 0.0
		match kind:
			"step": steer = 0.4 if t > 0.2 else 0.0
			"flick": steer = 0.0 if t < 0.2 else (0.7 if t < 0.6 else (-0.7 if t < 1.2 else 0.0))
			"lift":
				steer = min(t, 1.0) * 0.5
				if t > 1.6: gas = 0.0
			"curb":
				steer = min(t, 1.0) * 0.45
				if track.height == 0.0 and t > 1.6: # Right turn: right wheels are inside. Place it just ahead of the front one
					var b := Basis(s.orientation)
					var at: Vector3 = s.wheel_contact_world[1] - b.z * 0.16
					track.centre = Vector2(at.x, at.z)
					track.height = 0.006
		p.step(s, c, track, steer, gas, brake, DT)
		if s.is_flipped:
			out["end"] = " ROLLS"
			break
		if i % 5 == 0:
			out["yaw"].append(-s.angular_velocity.y)
		if t > 1.65 or kind in ["step", "flick"]:
			out["slide"] = max(out["slide"], abs(_slide(s)))
	return out


func _text(d: Dictionary, kind: String) -> String:
	var y: Array = d["yaw"]
	if d["end"] != "":
		return "rolls"
	var o := "slide %.1f°" % d["slide"]
	if kind == "step":
		var final: float = 0.0
		for i in range(100, 140): final += y[i] / 40.0
		var top := 0.0
		var t90 := -1
		for i in range(20, y.size()):
			top = max(top, y[i])
			if t90 < 0 and y[i] > final * 0.9: t90 = (i - 20) * 10
		o = "90%% in %dms, overshoot %.0f%%, " % [t90, 100.0 * (top / final - 1.0)] + o
	return o


## Largest and average difference between two cars doing the same thing, as a share of the largest yaw rate
func _apart(a: Dictionary, b: Dictionary) -> String:
	var n: int = min(a["yaw"].size(), b["yaw"].size())
	var top := 0.0
	var sum := 0.0
	var size := 0.01
	for i in range(n):
		var e: float = abs(a["yaw"][i] - b["yaw"][i])
		top = max(top, e)
		sum += e / n
		size = max(size, abs(a["yaw"][i]))
	return "%.1f%%/%.1f%%" % [100.0 * top / size, 100.0 * sum / size]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_class = a[0]
	_car = a[1]
	_sauce = float(a[2]) if a.size() > 2 else 0.5
	var levels := [["rigid", 0.0, 0.0], ["stiff 200", 200.0, 0.0], ["medium 60", 60.0, 0.0], ["soft 20", 20.0, 0.0]]
	# Rigid car with the medium chassis's steady balance
	for want in [["match 60", 60.0], ["match 20", 20.0]]:
		var target: float = _steady(_car_with(want[1], 0.0))[2]
		var lo := -500.0 # Small shifts only: far from the kit setup the inside wheels lift and the balance jumps
		var hi := 500.0
		for _i in range(16):
			var mid: float = (lo + hi) * 0.5
			if _steady(_car_with(0.0, mid))[2] < target: lo = mid
			else: hi = mid
		levels.append([want[0], 0.0, (lo + hi) * 0.5])
	var runs := {}
	for l in levels:
		var c := _car_with(l[1], l[2])
		runs[l[0]] = {}
		var line := "F %s | %-9s | %s, peak %s" % [_car, l[0], _steady(c)[3], _peak(c)]
		for kind in ["step", "flick", "lift", "curb"]:
			var d := _drive(c, kind)
			runs[l[0]][kind] = d
			line += " | %s: %s" % [kind, _text(d, kind)]
		print(line + (" | shift %d N/m" % l[2] if l[2] != 0.0 else ""))
	for pair in [["rigid", "stiff 200"], ["rigid", "medium 60"], ["match 60", "medium 60"], ["rigid", "soft 20"], ["match 20", "soft 20"]]:
		var line := "D %s | %s vs %s yaw apart (largest/average)" % [_car, pair[0], pair[1]]
		for kind in ["step", "flick", "lift", "curb"]:
			line += " %s %s" % [kind, _apart(runs[pair[0]][kind], runs[pair[1]][kind])]
		print(line)
	for change in [["front spring soft", "front spring hard"], ["front bar off", "front bar full"], ["rear bar off", "rear bar full"], ["front bar -20%", "front bar +20%"], ["rear bar -20%", "rear bar +20%"], ["rear low", "rear high"]]:
		var line := "C %s | %s to %s changes push by" % [_car, change[0], change[1]]
		for k in [0.0, 200.0, 60.0, 20.0]:
			var x := _steady(_car_with(k, 0.0, change[0]))
			var y := _steady(_car_with(k, 0.0, change[1]))
			line += " | %s %+.2f° (%.2f to %.2f, %.2fg to %.2fg, load share %+.0f)" % ["rigid" if k == 0.0 else str(int(k)), y[0] - x[0], x[0], y[0], x[1], y[1], y[2] - x[2]]
		print(line)
	quit()
