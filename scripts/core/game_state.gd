extends Node
## Global autoload managing active world data, random seed generation,
## saved world metadata, and mobile gameplay settings.

const WORLDS_DIR := "user://worlds"
const WORLDS_INDEX := "user://worlds/index.json"
const SETTINGS_PATH := "user://settings.json"

var active_world_id: String = ""
var active_world_name: String = "New World"
var active_seed: int = 12345

# Mobile-friendly defaults
var render_distance: int = 3
var look_sensitivity: float = 0.0045
var joystick_deadzone: float = 0.14

var worlds: Array[Dictionary] = []

func _ready() -> void:
	randomize()
	DirAccess.make_dir_recursive_absolute(WORLDS_DIR)
	load_settings()
	load_worlds_index()

func generate_random_seed() -> int:
	return int(randi() % 2147483000) + 1

func create_new_world(world_name: String, custom_seed: int = -1) -> Dictionary:
	var clean_name := world_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "World %d" % (worlds.size() + 1)

	var final_seed := custom_seed
	if final_seed <= 0:
		final_seed = generate_random_seed()

	var world_id := "w_%d_%d" % [Time.get_unix_time_from_system(), randi() % 10000]
	var now_str := Time.get_datetime_string_from_system(false, true)
	var entry := {
		"id": world_id,
		"name": clean_name,
		"seed": final_seed,
		"created_at": now_str,
		"last_played": now_str,
	}
	worlds.insert(0, entry)
	save_worlds_index()

	active_world_id = world_id
	active_world_name = clean_name
	active_seed = final_seed
	return entry

func select_world(entry: Dictionary) -> void:
	active_world_id = str(entry.get("id", ""))
	active_world_name = str(entry.get("name", "World"))
	active_seed = int(entry.get("seed", 1))
	entry["last_played"] = Time.get_datetime_string_from_system(false, true)
	save_worlds_index()

func delete_world(world_id: String) -> void:
	var new_list: Array[Dictionary] = []
	for w in worlds:
		if str(w.get("id", "")) != world_id:
			new_list.append(w)
	worlds = new_list
	save_worlds_index()
	var mod_path := "%s/%s_mods.json" % [WORLDS_DIR, world_id]
	if FileAccess.file_exists(mod_path):
		DirAccess.remove_absolute(mod_path)

func get_world_mods_path() -> String:
	if active_world_id.is_empty():
		return ""
	return "%s/%s_mods.json" % [WORLDS_DIR, active_world_id]

func load_worlds_index() -> void:
	worlds.clear()
	if not FileAccess.file_exists(WORLDS_INDEX):
		return
	var f := FileAccess.open(WORLDS_INDEX, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_ARRAY:
		for item in parsed:
			if typeof(item) == TYPE_DICTIONARY:
				worlds.append(item)

func save_worlds_index() -> void:
	DirAccess.make_dir_recursive_absolute(WORLDS_DIR)
	var f := FileAccess.open(WORLDS_INDEX, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(worlds, "\t"))
	f.close()

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		render_distance = clampi(int(parsed.get("render_distance", 3)), 2, 6)
		look_sensitivity = clampf(float(parsed.get("look_sensitivity", 0.0045)), 0.0015, 0.012)

func save_settings() -> void:
	var data := {
		"render_distance": render_distance,
		"look_sensitivity": look_sensitivity,
	}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
