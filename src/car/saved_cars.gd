class_name SavedCars
extends RefCounted

## The player's saved cars, kept on this device: a name and a whole setup each.

const SAVE_PATH := "user://saved_cars.json"
const OLD_PATH := "user://m_chassis_setup.json" # Held the one car that could be saved before

static var _cars: Array = []
static var _loaded: bool = false
static var current: String = ""  # The saved car being driven, which Save brings up to date


## All of them, or those of one class, as {"name", "setup"}.
static func get_all(class_id: String = "") -> Array:
	_load()
	return _cars.filter(func(c): return class_id == "" or c["setup"].get("class_id", "open") == class_id)


static func find(name: String) -> Dictionary:
	_load()
	for c in _cars:
		if c["name"] == name:
			return c
	return {}


## Saves over the car being driven if it came from a saved one of the same kind, or else as a new one. Returns its name.
static func save(cfg: ChassisConfig, as_new: bool = false) -> String:
	var old: Dictionary = find(current)
	var setup: Dictionary = cfg.to_setup_dict()
	if as_new or old.is_empty() or old["setup"].get("chassis_id") != cfg.chassis_id or old["setup"].get("class_id", "open") != cfg.class_id:
		current = _free_name("%s, %s" % [cfg.chassis_name.get_slice(" (", 0), cfg.get_class_rules().get("title", cfg.class_id)])
		_cars.append({"name": current, "setup": setup})
	else:
		old["setup"] = setup
	_store()
	return current


## False if the name is empty or taken.
static func rename(name: String, to: String) -> bool:
	to = to.strip_edges().left(40)
	var car: Dictionary = find(name)
	if car.is_empty() or to == "" or (to != name and not find(to).is_empty()):
		return false
	car["name"] = to
	if current == name:
		current = to
	_store()
	return true


static func remove(name: String) -> void:
	_cars.erase(find(name))
	if current == name:
		current = ""
	_store()


static func _free_name(base: String) -> String:
	var name: String = base
	var n: int = 2
	while not find(name).is_empty():
		name = "%s %d" % [base, n]
		n += 1
	return name


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(SAVE_PATH):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if saved is Array:
			_cars = saved.filter(func(c): return c is Dictionary and c.get("name") is String and c.get("setup") is Dictionary)
		else: # Unreadable: put it aside instead of writing over it
			DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH + ".bad")
	elif FileAccess.file_exists(OLD_PATH):
		var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(OLD_PATH))
		if old is Dictionary:
			_cars = [{"name": "My saved car", "setup": old}]
			_store()


static func _store() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_cars))
