class_name PitGear
extends Node3D

## The pit tables of a hall, in groups. The renderer skips groups outside the view, and a group that is small on the
## screen shows a simpler version of itself.

const GROUP := 4.6   # Width of a group (m)
const SMALL := 2.1   # Half the height of the view at the group's distance (m), above which the simple version does

var _groups: Array[Dictionary] = []


## place(props, group_of) lays everything out. It runs twice, for the full and the simple version, and must do the same
## both times. It calls pick(at) before each table.
func build(place: Callable, tubes: Array, floor_shadows: VenueMesh, gear: Material, shade: Material, seed_number: int) -> void:
	var found: Dictionary = {}
	for plain in [false, true]:
		var props := PitProps.new(null, floor_shadows if not plain else VenueMesh.new(), seed_number)
		place.call(props, func(at: Vector3):
			var key := Vector2i(roundi(at.x / GROUP), roundi(at.z / 20.0))
			if not found.has(key):
				found[key] = {"at": at, "count": 0, "full": VenueMesh.new(tubes), "spots": VenueMesh.new(), "plain": VenueMesh.new(tubes)}
				found[key]["plain"].plain = true
			var g: Dictionary = found[key]
			if not plain:
				g["count"] += 1
				g["at"] = g["at"].lerp(at, 1.0 / g["count"])
			props.set_parts(g["plain" if plain else "full"], null if plain else g["spots"]))
	for key in found:
		var g: Dictionary = found[key]
		var full := Node3D.new()
		add_child(full)
		g["full"].commit(full, gear)
		g["spots"].commit(full, shade)
		var simple: MeshInstance3D = g["plain"].commit(self, gear)
		simple.visible = false
		_groups.append({"at": g["at"], "full": full, "simple": simple})


## Called once a frame.
func update(camera: Camera3D) -> void:
	var spread: float = tan(deg_to_rad(camera.fov * 0.5))
	for g in _groups:
		var limit: float = SMALL * (1.0 if g["full"].visible else 0.88) # A little apart, so it does not flicker between the two
		var full: bool = camera.global_position.distance_to(g["at"]) * spread < limit
		if full != g["full"].visible:
			g["full"].visible = full
			g["simple"].visible = not full
