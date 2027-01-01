class_name LapRecords
extends RefCounted

## Best clean laps, kept on this device. One per track, class, chassis, motor and game version: changes to the physics
## make older times unfair, so each version has its own.

const SAVE_PATH := "user://lap_records.json"
const KEY: Array[String] = ["track", "class", "chassis", "motor", "version"]

static var _laps: Array = []
static var _loaded: bool = false


static func get_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "?"))


## Every record on a track, quickest first. class_id "" = all classes.
static func get_board(track_id: String, class_id: String = "") -> Array:
	_load()
	var board: Array = _laps.filter(func(r): return r["track"] == track_id and (class_id == "" or r["class"] == class_id))
	board.sort_custom(func(a, b): return a["time"] < b["time"])
	return board


## Keeps the lap if it's the car's quickest. True if it beat an earlier record.
static func add(track_id: String, cfg: ChassisConfig, time: float) -> bool:
	_load()
	var lap := {"track": track_id, "class": cfg.class_id, "chassis": cfg.chassis_id, "motor": cfg.motor_id, "version": get_version(),
		"time": snappedf(time, 0.001), "date": Time.get_date_string_from_system(), "setup": cfg.to_setup_dict()}
	for i in range(_laps.size()):
		if KEY.all(func(k): return _laps[i][k] == lap[k]):
			if lap["time"] >= _laps[i]["time"]:
				return false
			_laps[i] = lap
			_save()
			return true
	_laps.append(lap)
	_save()
	return false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if saved is Array:
		_laps = saved.filter(func(r): return r is Dictionary and KEY.all(func(k): return r.get(k) is String) and r.get("time") is float and r.get("setup") is Dictionary)
	else: # Unreadable: put it aside instead of writing over it
		DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH + ".bad")


static func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_laps))
