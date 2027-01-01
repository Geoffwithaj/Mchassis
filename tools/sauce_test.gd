extends SceneTree
## How a car behaves with sauce on part of the front tires' width. One line per width.
##   godot --headless --path . -s tools/sauce_test.gd -- vintage_mini m05 0.5 0,0.25,0.5,0.75,1
## Arguments: class, chassis, sauce, widths, "rear=0.5" for the rear width, and "tuckfull" to leave the sidewall effect as if the whole width were sauced.
## Lap times come from tools/pace_test.gd with width=0.5.

const DT := 0.01


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	TireModel.edge_tuck = not "tuckfull" in a
	for w in a[3].split(","):
		var width := float(w)
		var sauce := float(a[2])
		var corner: Array = _corner(_car(a, sauce, width))
		var rolls := "never"
		for level in range(0, 11):
			if _corner(_car(a, level * 0.1, width))[1] == "rolls":
				rolls = "%d%%" % (level * 10)
				break
		print("W %s sauce %d%% front width %.2f | %.2fg %s | push %.1f° | rolls from sauce %s | throttle spins %s" % [a[1], sauce * 100.0, width, corner[0], corner[1], _push(_car(a, sauce, width)), rolls, _spin(a, sauce, width)])
	quit()


func _car(a: PackedStringArray, sauce: float, width: float) -> ChassisConfig:
	var c := ChassisConfig.new()
	c.load_catalogs()
	c.apply_class(a[0])
	c.apply_chassis_preset(a[1])
	c.tire_sauce = sauce
	c.sauce_front_width = width
	for x in a:
		if x.begins_with("rear="): c.sauce_rear_width = float(x.trim_prefix("rear="))
	return c


func _new_state(c: ChassisConfig) -> VehicleState:
	var s := VehicleState.new()
	s.reset(Vector3.ZERO, 0.0, c.get_cg_height_m())
	return s


func _hold(s: VehicleState, v: float) -> float:
	return clamp((v - s.speed_mps) * 1.2 + 0.12, 0.0, 1.0)


func _slide(s: VehicleState) -> float:
	var l: Vector3 = Basis(s.orientation).inverse() * s.velocity
	return abs(rad_to_deg(atan2(l.x, -l.z))) if s.speed_mps > 1.0 else 0.0


## 5 m/s, slowly winding on full lock: the most it holds and how it ends
func _corner(c: ChassisConfig) -> Array:
	var s := _new_state(c)
	var p := RCPhysicsSolver.new()
	var g := 0.0
	var best := 0.0
	for i in range(900):
		p.step(s, c, null, clamp((i * DT - 1.5) / 7.0, 0.0, 1.0), _hold(s, 5.0), 0.0, DT)
		g = lerp(g, abs(s.angular_velocity.y) * s.speed_mps / 9.81, 0.04)
		if s.is_flipped:
			return [best, "rolls"]
		if _slide(s) > 40.0:
			return [best, "spins"]
		if i > 150:
			best = max(best, g)
	return [best, "holds"]


## Front slip angle minus rear at half lock and 4.5 m/s. Positive = pushes, negative = loose
func _push(c: ChassisConfig) -> float:
	var s := _new_state(c)
	var p := RCPhysicsSolver.new()
	var sum := 0.0
	for i in range(600):
		p.step(s, c, null, clamp(i * DT - 1.5, 0.0, 1.0) * 0.5, _hold(s, 4.5), 0.0, DT)
		if s.is_flipped:
			return NAN
		if i >= 400:
			sum += rad_to_deg(abs(s.wheel_slip_angle[0] + s.wheel_slip_angle[1]) - abs(s.wheel_slip_angle[2] + s.wheel_slip_angle[3])) * 0.5 / 200.0
	return sum


## 60% lock at 5 m/s, then this much throttle: the least that spins it, in 2% steps
func _spin(a: PackedStringArray, sauce: float, width: float) -> String:
	for pct in range(30, 101, 2):
		var c := _car(a, sauce, width)
		var s := _new_state(c)
		var p := RCPhysicsSolver.new()
		for i in range(550):
			var t: float = i * DT
			p.step(s, c, null, 0.6 * clamp(t - 1.5, 0.0, 1.0), pct * 0.01 if t >= 4.0 else clamp((5.0 - s.speed_mps) * 0.8 + 0.1, 0.0, 1.0), 0.0, DT)
			if s.is_flipped:
				return "rolls at %d%%" % pct
			if t >= 4.0 and _slide(s) > 40.0:
				return "%d%%" % pct
	return "never"
