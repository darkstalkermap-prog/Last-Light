extends Node
## Autoload "MetaState": everything that survives a run. One JSON file holds sea
## glass, buildings, the unlocked pool, the logbook, discoveries and settings.

const SAVE_PATH := "user://last_light_save.json"

var sea_glass := 0
var buildings := {}            # id -> true
var pool_lenses: Array = []
var pool_fittings: Array = []
var found_lenses: Array = ["fresnel"]
var pages: Array = []          # {title, text, kind}
var letters_read := 0
var seen_creatures: Array = []
var seen_ships: Array = []
var runs := 0
var wins := 0
var max_tide := 0              # highest Tide level beaten
var best_long := 0
var daily := {}                # date -> {nights, saved, won, glass}
var saved_run := {}            # a run parked at the start of a day
var saving := true
var settings := {
	"aim_assist": false, "colorblind": false, "shake": true, "flicker": true,
	"toggle_hold": false, "fullscreen": false,
	"vol_master": 0.8, "vol_music": 0.8, "vol_sfx": 0.9,
}


func _ready() -> void:
	for id in DB.lens_order:
		if DB.lenses[id].starter:
			pool_lenses.append(id)
	for id in DB.fitting_order:
		if DB.fittings[id].starter:
			pool_fittings.append(id)
	load_game()
	apply_window()


func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.get("fullscreen", false) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


func has(building: String) -> bool:
	return buildings.get(building, false)


func buy(building: Dictionary) -> bool:
	if has(building.id) or sea_glass < int(building.cost):
		return false
	sea_glass -= int(building.cost)
	buildings[building.id] = true
	save_game()
	return true


func unlock_fitting(id: String) -> bool:
	if pool_fittings.has(id):
		return false
	pool_fittings.append(id)
	return true


func unlock_lens(id: String) -> bool:
	if not found_lenses.has(id):
		found_lenses.append(id)
	if pool_lenses.has(id):
		return false
	pool_lenses.append(id)
	return true


func see_creature(id: String) -> void:
	if not seen_creatures.has(id):
		seen_creatures.append(id)


func see_ship(id: String) -> void:
	if not seen_ships.has(id):
		seen_ships.append(id)


func add_page(title: String, text: String, kind: String = "log") -> void:
	pages.append({"title": title, "text": text, "kind": kind})


## The development harness plays with a throwaway state and must not save it.
func set_script_save_disabled() -> void:
	saving = false
	saved_run = {}


func save_game() -> void:
	if not saving:
		return
	var data := {
		"version": 1, "sea_glass": sea_glass, "buildings": buildings,
		"pool_lenses": pool_lenses, "pool_fittings": pool_fittings, "found_lenses": found_lenses,
		"pages": pages, "letters_read": letters_read,
		"seen_creatures": seen_creatures, "seen_ships": seen_ships,
		"runs": runs, "wins": wins, "max_tide": max_tide, "best_long": best_long,
		"daily": daily, "saved_run": saved_run, "settings": settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	sea_glass = int(data.get("sea_glass", 0))
	buildings = data.get("buildings", {})
	for id in data.get("pool_lenses", []):
		if DB.lenses.has(id) and not pool_lenses.has(id):
			pool_lenses.append(id)
	for id in data.get("pool_fittings", []):
		if DB.fittings.has(id) and not pool_fittings.has(id):
			pool_fittings.append(id)
	for id in data.get("found_lenses", []):
		if DB.lenses.has(id) and not found_lenses.has(id):
			found_lenses.append(id)
	pages = data.get("pages", [])
	letters_read = int(data.get("letters_read", 0))
	seen_creatures = data.get("seen_creatures", [])
	seen_ships = data.get("seen_ships", [])
	runs = int(data.get("runs", 0))
	wins = int(data.get("wins", 0))
	max_tide = int(data.get("max_tide", 0))
	best_long = int(data.get("best_long", 0))
	daily = data.get("daily", {})
	saved_run = data.get("saved_run", {})
	var st: Dictionary = data.get("settings", {})
	for k in st:
		settings[k] = st[k]


func wipe() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
