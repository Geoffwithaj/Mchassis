extends SceneTree
## Two questions about how a car turns, on flat, open carpet:
##   U-turn: how wide is a half turn entered at 4.5 m/s with 70% steering, at four throttle settings?
##   Turn-in: how far does the tail step out when the steering is thrown on at speed, and does the car swap ends?
##   godot --headless --path . -s tools/turn_test.gd -- class=vintage_mini chassis=m05 width=1 sauce=0.5
## Options: turnin=1 or uturn=1 for only one of the two
##          speeds=6,8.5  steers=1,0.9,0.8,0.4  body=<id>  set=<ChassisConfig property>:<value>,...
## What-ifs: front=1.1 rear=0.9 (tire grip)  hold=0.8 (Pacejka C, lower = less grip lost in a big slide)  fronthold=0.8 rearhold=0.8 (one end)  yaw=0.7 (yaw inertia)
##          frontpeak=1.5 rearpeak=1.5 (slip angle where that tire grips most)  drive=AWD (same car, driven by all four)
## Each turn-in shows the largest slide angle of the rear axle. The rear tires grip most at about 8 to 10 degrees.
## "spun" = the car went over 90 degrees sideways, "rolled" = tipped over.

const STEP := 0.004
const MOVES: Array[String] = ["shut", "steady", "lifted", "brake", "flick"]

var _cfg := Car.new()


class Car extends ChassisConfig:
	var yaw: float = 1.0
	func get_inertia_tensor() -> Vector3:
		return super() * Vector3(1.0, yaw, 1.0)


func _initialize() -> void:
	var o := {"class": "vintage_mini", "chassis": "m05", "sauce": "0.5", "speeds": "6,8.5", "steers": "1,0.9,0.8,0.4", "set": ""}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_cfg.load_catalogs()
	_cfg.apply_class(o["class"])
	_cfg.apply_chassis_preset(o["chassis"])
	_cfg._enforce_class()
	_cfg.apply_surface_preset("crc_black_carpet")
	_cfg.tire_sauce = float(o["sauce"])
	if o.has("width"): _cfg.sauce_front_width = float(o["width"])
	for change in o["set"].split(",", false):
		_cfg.set(change.get_slice(":", 0), float(change.get_slice(":", 1)))
	_cfg.front_tire_data = _cfg.front_tire_data.duplicate()
	_cfg.rear_tire_data = _cfg.rear_tire_data.duplicate()
	for end in [["front", _cfg.front_tire_data], ["rear", _cfg.rear_tire_data]]:
		end[1]["grip_multiplier"] = float(end[1].get("grip_multiplier", 1.0)) * float(o.get(end[0], "1"))
		end[1]["pacejka_c"] = float(end[1].get("pacejka_c", 1.48)) * float(o.get("hold", "1")) * float(o.get(end[0] + "hold", "1"))

	if o.has("drive"): _cfg.drivetrain = o["drive"]
	for end in [["frontpeak", _cfg.front_tire_data], ["rearpeak", _cfg.rear_tire_data]]:
		end[1]["peak_slip_angle_deg"] = float(end[1].get("peak_slip_angle_deg", 9.5)) * float(o.get(end[0], "1"))
	_cfg.yaw = float(o.get("yaw", "1"))
	var name: String = "%s w%.2f s%.1f %s" % [o["chassis"], _cfg.sauce_front_width, _cfg.tire_sauce, " ".join(OS.get_cmdline_user_args().slice(2))]
	if not o.has("turnin"):
		var widths: Array[String] = []
		for throttle in [0.0, 0.25, 0.5, 1.0]:
			widths.append(_u_turn(throttle))
		print("U-TURN %s | throttle 0 / 0.25 / 0.5 / 1: %s" % [name, " / ".join(widths)])
	if o.has("uturn"):
		quit()
		return
	for v in o["speeds"].split_floats(","):
		for steer in o["steers"].split_floats(","):
			var out: Array[String] = []
			for move in MOVES:
				out.append("%s %s" % [move, _turn_in(v, steer, move)])
			print("TURN-IN %s | %.1f m/s, steering %3.0f%%: %s" % [name, v, steer * 100.0, "  ".join(out)])
	quit()


func _start(v: float) -> VehicleState:
	var s := VehicleState.new()
	s.reset(Vector3.ZERO, 0.0, _cfg.get_cg_height_m())
	s.velocity = Vector3(0.0, 0.0, -v)
	for i in range(4):
		s.wheel_omega[i] = v / _cfg.get_tire_radius_m(i < 2)
	return s


func _u_turn(throttle: float) -> String:
	var s: VehicleState = _start(4.5)
	var solver := RCPhysicsSolver.new()
	var turned: float = 0.0
	for i in range(int(6.0 / STEP)):
		solver.step(s, _cfg, null, 0.7, throttle, 0.0, STEP)
		turned += absf(s.angular_velocity.y) * STEP
		if s.is_flipped:
			return "rolled"
		if turned >= PI:
			return "%.1f m" % absf(s.position.x)
	return "stopped"


func _turn_in(v: float, steer: float, move: String) -> String:
	var s: VehicleState = _start(v)
	var solver := RCPhysicsSolver.new()
	var most: float = 0.0
	for i in range(int(2.0 / STEP)):
		var t: float = i * STEP
		var throttle: float = 0.5
		var brake: float = 0.0
		var wheel: float = steer if t >= 0.2 else 0.0
		match move:
			"shut":
				throttle = 0.5 if t < 0.2 else 0.0
			"lifted":
				throttle = 0.5 if t < 0.45 else 0.0
			"brake":
				throttle = 0.5 if t < 0.2 else 0.0
				brake = 0.0 if t < 0.2 else 0.5
			"flick":
				throttle = 0.5 if t < 0.2 else 0.0
				wheel = -steer if t >= 0.2 and t < 0.4 else wheel
		solver.step(s, _cfg, null, wheel, throttle, brake, STEP)
		if s.is_flipped:
			return "rolled"
		if s.speed_mps < 1.5: # Tight, slow turns give a big angle without any slide
			break
		var local: Vector3 = s.velocity * Basis(s.orientation)
		if absf(rad_to_deg(atan2(local.x, -local.z))) > 90.0:
			return "spun"
		var tail: float = local.x + s.angular_velocity.y * _cfg.get_rear_axle_dist_m()
		most = maxf(most, absf(rad_to_deg(atan2(tail, -local.z))))
	return "%.0f°" % most
