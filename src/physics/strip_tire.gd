class_name StripTire
extends TireModel

## CONCEPT TEST. A Mini tire as strips across its width, each pressed down and gripping on its own, on a sidewall that
## bends under side force and folds when pushed too far. Replaces the tuck-under effect, the camber factor and the flat glue loss.
##
## Everything is seen from the tire: "out" = toward its outer edge, "in" = toward the car. Side force on the ground patch
## that points in is what a hard-working outside tire feels.
## NONE OF THESE NUMBERS IS MEASURED. They are judgements, and fold_in_mm is further than a real wall can go. See docs/strip-tire.md

static var enabled: bool = true
static var P := {
	"insert": 0.17,      # Foam and carcass support, N per mm of squash per mm of width
	"wall": 0.3,         # Extra support in each corner band, N/mm
	"glue_wall": 0.15,   # More of it in the outer band per step of glue
	"corner": 1.5,       # Width of a corner band, mm
	"bend_mm": 0.15,     # The patch moves in under the wheel, mm per N of side force (60D)
	"bend_deg": 0.25,    # and the tread tips toward its outer edge, degrees per N
	"hold": 6.0,         # Side force (N) an unglued 60D wall holds before it starts to fold
	"hold_glue": 1.6,    # More per step of glue, up to the edge
	"hold_lean": 0.05,   # Share of that lost per degree the tire leans out
	"hold_range": 3.0,   # Folded right over this many N later
	"fold_in_mm": 24.0,  # Folded right over: support point this far in
	"fold_drop_mm": 6.0, # and the wheel this much lower
	"fold_width": 5.0,   # mm of width still carrying load
	"bite": 1.3,         # Grip of a bare corner digging into carpet, against the tread
	"slick": 0.6,        # Grip of a corner covered in glue
	"fold_s": 0.06,      # Seconds to fold
	"unfold_s": 0.05,
	"mu": 0.94,          # Grip level, to keep lap times where they were
}
const DT := 0.002


## For test scripts: TIRE="hold:7,bite:1.2" in the environment changes the numbers above, TIRE=off brings the old tire back
static func _static_init() -> void:
	for change in OS.get_environment("TIRE").split(",", false):
		if change == "off":
			enabled = false
		else:
			P[change.get_slice(":", 0)] = float(change.get_slice(":", 1))


var squash_n_per_m: float
var folded: Array[float] = [0.0, 0.0] # Left, right: 0 standing .. 1 folded right over

var _side: Array[float] = [0.0, 0.0]  # Side force pointing in, last substep
var _fold_rate: Array[float] = [0.0, 0.0]
var _drop: Array[float] = [0.0, 0.0]
var _y: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _w: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _k: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _strip_mu: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _p_ref: float
var _glue: float = 0.0
var _hold: float
var _tall: float
var _fold_mu: float


func set_glue(reach: float) -> void:
	_glue = reach


func get_drop_m(is_left: bool) -> float:
	return _drop[0 if is_left else 1]


func configure(tire_data: Dictionary, surface_data: Dictionary, tire_radius: float, is_front: bool, _glued: bool, sauce_grip: float, sauce_width: float = 1.0) -> void:
	super(tire_data, surface_data, tire_radius, is_front, false, sauce_grip, sauce_width)
	var dry: float = _mu / sauce_grip * P["mu"]
	_mu *= P["mu"]
	_part_sauced = false # The strips see to it
	var width: float = tire_data.get("width_mm", 24.0)
	var corner: float = P["corner"]
	var mid: float = (width - 2.0 * corner) / 3.0
	_tall = float(tire_data["wall_height_mm"]) / 10.0
	_p_ref = REF_CORNER_LOAD / width
	var at: float = -0.5 * width
	var total: float = 0.0
	for j in 5:
		_w[j] = corner if j == 0 or j == 4 else mid
		_y[j] = at + 0.5 * _w[j]
		_k[j] = P["insert"] * _w[j]
		if j == 0 or j == 4:
			_k[j] += P["wall"] / _tall
		var sauced: float = clamp((sauce_width * width - (at + 0.5 * width)) / _w[j], 0.0, 1.0)
		_strip_mu[j] = dry * lerp(1.0, sauce_grip, sauced)
		at += _w[j]
	_k[4] += P["glue_wall"] * _glue
	for j in 5:
		total += _k[j]
	squash_n_per_m = total * 1000.0
	var bite: float = lerp(1.0, float(P["bite"]), clamp(float(surface_data.get("traction_roll_bite", 1.0)), 0.0, 1.2))
	var slick: float = lerp(bite, float(P["slick"]), clamp((_glue - 2.0) * 0.5, 0.0, 1.0))
	_fold_mu = _strip_mu[4] * slick
	_strip_mu[4] *= slick
	_hold = (float(P["hold"]) + float(P["hold_glue"]) * minf(_glue, 3.0)) / _tall


func compute_forces(fz: float, v_long: float, v_lat: float, wheel_omega: float, camber_deg: float, grip_zone_scale: float, is_left: bool = true) -> void:
	var n: int = 0 if is_left else 1
	var side: float = _side[n]
	var lean: float = camber_deg + float(P["bend_deg"]) * _tall * side

	# The wall folds under over a short range of side force, and stands up again when the force goes
	var hold: float = _hold * maxf(1.0 - float(P["hold_lean"]) * maxf(lean, 0.0), 0.3)
	var target: float = smoothstep(hold, hold + float(P["hold_range"]), side)
	var f: float = folded[n]
	# with a little inertia, so that wheel load and fold don't chase each other from one substep to the next
	var w: float = 2.0 / float(P["fold_s"] if target > f else P["unfold_s"])
	_fold_rate[n] += ((target - f) * w * w - 2.0 * w * _fold_rate[n]) * DT
	f = clamp(f + _fold_rate[n] * DT, 0.0, 1.0)
	folded[n] = f
	_drop[n] = f * float(P["fold_drop_mm"]) * _tall * 0.001

	# How far each strip is pressed down, so that together they carry the load
	var tilt: float = tan(deg_to_rad(lean))
	var squash: float = 0.0
	var k_sum: float = squash_n_per_m * 0.001
	var ky_sum: float = 0.0
	for j in 5:
		ky_sum += _k[j] * _y[j]
	for _pass in 3:
		squash = (fz - tilt * ky_sum) / k_sum
		k_sum = 0.0
		ky_sum = 0.0
		for j in 5:
			if squash + tilt * _y[j] > 0.0:
				k_sum += _k[j]
				ky_sum += _k[j] * _y[j]
		if k_sum <= 0.0:
			break
	var grip: float = 0.0
	var moment: float = 0.0
	for j in 5:
		var load: float = _k[j] * (squash + tilt * _y[j])
		if load > 0.0:
			grip += load * _strip_mu[j] * pow(clamp(load / (_w[j] * _p_ref), 0.25, 12.0), -_load_sens)
			moment += load * _y[j]
	var per_n: float = 1.0 / maxf(fz, 0.01)
	var mu_strips: float = grip * per_n
	var mu_fold: float = _fold_mu * pow(clamp(fz / (float(P["fold_width"]) * _p_ref), 0.25, 12.0), -_load_sens)
	var load_ratio: float = clamp(fz / REF_CORNER_LOAD, 0.25, 3.0)
	# The shared curve does the rest: it takes grip off for load itself, so hand it the grip before that
	var keep: float = _mu
	_mu = lerp(mu_strips, mu_fold, f) * pow(load_ratio, _load_sens)
	super(fz, v_long, v_lat, wheel_omega, -1.5, grip_zone_scale, is_left)
	_mu = keep

	side = fy if is_left else -fy
	_side[n] = side
	var inward: float = float(P["bend_mm"]) * _tall * side + f * float(P["fold_in_mm"]) * _tall - (1.0 - f) * moment * per_n
	sidewall_jacking = (1.0 if is_left else -1.0) * fz * inward * 0.001
