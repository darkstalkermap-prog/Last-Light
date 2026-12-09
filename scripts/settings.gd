extends Node2D
## Settings and accessibility: aim assist, colour-blind beam patterns, screen
## shake, flicker, hold-to-toggle, volumes and fullscreen.

const World := preload("res://scripts/world.gd")
const UI := preload("res://scripts/ui.gd")

const TOGGLES := [
	["aim_assist", "Beam aim assist", "The beam snaps to a ship or creature near the cursor."],
	["colorblind", "Colour-blind light patterns", "Amber is barred and blue is dotted, in the beam and on the HUD."],
	["shake", "Screen shake", "Door hits and tentacle strikes shake the screen."],
	["flicker", "Low-fuel flicker", "The beam flickers when fuel is under 20."],
	["toggle_hold", "Toggle Focus and Shutter", "Press once to switch on, again to switch off, instead of holding."],
	["fullscreen", "Fullscreen", ""],
]
const VOLUMES := [["vol_master", "Master volume"], ["vol_music", "Music and ambience"], ["vol_sfx", "Sound cues"]]

var main: Node
var root: Control
var focus_key := "aim_assist"
var confirm_wipe := false


func _ready() -> void:
	var world := World.new()
	world.mode = "night"
	add_child(world)
	var layer := CanvasLayer.new()
	add_child(layer)
	root = UI.root(layer)
	_build()


func _build() -> void:
	UI.clear(root)
	var p := UI.panel(root, Rect2(410, 70, 1100, 940))
	UI.label(p, "Settings", Vector2(50, 28), 46, UI.GOLD, true)
	UI.rule(p, Vector2(50, 96), 1000)
	var y := 116.0
	for tg in TOGGLES:
		var on: bool = MetaState.settings.get(tg[0], false)
		var b := UI.button(p, "On" if on else "Off", Rect2(50, y, 130, 58), _toggle.bind(tg[0]), 24)
		UI.mark(b, on)
		if tg[0] == focus_key:
			b.call_deferred("grab_focus")
		UI.label(p, tg[1], Vector2(204, y + 2), 25)
		UI.label(p, tg[2], Vector2(204, y + 34), 17, UI.DIM)
		y += 74.0
	y += 10.0
	for v in VOLUMES:
		UI.label(p, v[1], Vector2(50, y + 6), 24)
		var s := HSlider.new()
		s.position = Vector2(420, y + 6)
		s.size = Vector2(520, 32)
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(MetaState.settings.get(v[0], 0.8))
		s.value_changed.connect(_volume.bind(v[0]))
		p.add_child(s)
		y += 56.0
	UI.label(p, "Controls:  aim with the mouse or right stick.  Focus: left button / RT.  Shutter: right button, Space / LT.\nLight colour: wheel, Q and E / bumpers.  Fittings: 1 2 3 / X Y B.  Pause: Esc / Start.",
		Vector2(50, y + 12), 18, UI.DIM, false, 1000)
	UI.button(p, "Back", Rect2(50, 846, 260, 66), _back, 26)
	var wipe := UI.button(p, "Really erase everything?" if confirm_wipe else "Erase all progress", Rect2(700, 846, 350, 66), _wipe, 22)
	if confirm_wipe:
		wipe.add_theme_color_override("font_color", UI.BAD)


func _toggle(key: String) -> void:
	MetaState.settings[key] = not MetaState.settings.get(key, false)
	focus_key = key
	if key == "fullscreen":
		MetaState.apply_window()
	call_deferred("_build")


func _volume(value: float, key: String) -> void:
	MetaState.settings[key] = value
	Sfx.apply_volumes()


func _wipe() -> void:
	if not confirm_wipe:
		confirm_wipe = true
		call_deferred("_build")
		return
	var keep: Dictionary = MetaState.settings.duplicate()
	MetaState.wipe()
	MetaState.sea_glass = 0
	MetaState.buildings = {}
	MetaState.pages = []
	MetaState.letters_read = 0
	MetaState.seen_creatures = []
	MetaState.seen_ships = []
	MetaState.runs = 0
	MetaState.wins = 0
	MetaState.max_tide = 0
	MetaState.best_long = 0
	MetaState.daily = {}
	MetaState.saved_run = {}
	MetaState.found_lenses = ["fresnel"]
	MetaState.pool_lenses = []
	MetaState.pool_fittings = []
	for id in DB.lens_order:
		if DB.lenses[id].starter:
			MetaState.pool_lenses.append(id)
	for id in DB.fitting_order:
		if DB.fittings[id].starter:
			MetaState.pool_fittings.append(id)
	MetaState.settings = keep
	MetaState.save_game()
	confirm_wipe = false
	call_deferred("_build")


func _back() -> void:
	MetaState.save_game()
	main.goto("title")
