extends Node2D
## Before a run: choose the mode and, once the island has them, a Tide level,
## the starting lens (Lens cabinet) and a starting fitting (Workshop).

const World := preload("res://scripts/world.gd")
const UI := preload("res://scripts/ui.gd")

var main: Node
var root: Control
var mode := "standard"
var tide := 0
var lens := "fresnel"
var fitting := ""
var fitting_choices: Array = []


func _ready() -> void:
	var world := World.new()
	world.mode = "dusk"
	add_child(world)
	var layer := CanvasLayer.new()
	add_child(layer)
	root = UI.root(layer)
	if MetaState.has("workshop"):
		var pool: Array = MetaState.pool_fittings.duplicate()
		pool.shuffle()
		fitting_choices = pool.slice(0, 3)
		fitting = fitting_choices[0]
	_build()


func _build() -> void:
	UI.clear(root)
	var p := UI.panel(root, Rect2(360, 90, 1200, 900))
	UI.label(p, "A new posting", Vector2(50, 34), 46, UI.GOLD, true)
	UI.rule(p, Vector2(50, 100), 1100)
	UI.label(p, "You are the new keeper of Wick Rock, the last working light on a coast the charts have stopped naming. The previous keeper left a logbook and no body. Seven nights. Keep the lamp fed.",
		Vector2(50, 116), 22, UI.TEXT, false, 1100)
	var y := 232.0
	UI.label(p, "Posting", Vector2(50, y), 24, UI.GOLD, true)
	var modes: Array = [["standard", "Seven nights"]]
	if MetaState.has("signal_mast"):
		modes.append(["daily", "Daily run"])
	if MetaState.wins > 0:
		modes.append(["long", "Long Watch"])
	var x := 260.0
	for m in modes:
		var b := UI.button(p, m[1], Rect2(x, y - 8, 250, 54), _set_mode.bind(m[0]), 22)
		UI.mark(b, mode == m[0])
		x += 270.0
	y += 62.0
	var notes := {
		"standard": "The week as posted: seven nights, and whatever rises on the last.",
		"daily": "Today's fixed sea: the same forecast, shop and spawns for every keeper. One board, below.",
		"long": "Endless. No relief boat. The creature budget grows 20% a night past the sixth.",
	}
	UI.label(p, notes[mode], Vector2(260, y), 20, UI.DIM, false, 880)
	y += 56.0
	if mode == "standard" and MetaState.max_tide > 0:
		UI.label(p, "Tide", Vector2(50, y), 24, UI.GOLD, true)
		UI.button(p, "−", Rect2(260, y - 8, 54, 54), _set_tide.bind(tide - 1), 26)
		UI.label(p, str(tide), Vector2(314, y), 28, UI.TEXT, true, 70, HORIZONTAL_ALIGNMENT_CENTER)
		UI.button(p, "+", Rect2(384, y - 8, 54, 54), _set_tide.bind(tide + 1), 26)
		var rules: Array = []
		for i in tide:
			rules.append(DB.bal.tides[i].desc)
		UI.label(p, "No extra rules." if rules.is_empty() else "  ".join(rules), Vector2(460, y - 6), 18, UI.DIM, false, 690)
		y += 96.0
	if MetaState.has("lens_cabinet"):
		UI.label(p, "Lens", Vector2(50, y), 24, UI.GOLD, true)
		var lx := 260.0
		var ly := y - 8.0
		for id in MetaState.found_lenses:
			var b := UI.button(p, DB.lenses[id].display_name, Rect2(lx, ly, 210, 48), _set_lens.bind(id), 18, false)
			UI.mark(b, lens == id)
			lx += 220.0
			if lx > 980.0:
				lx = 260.0
				ly += 54.0
		y = ly + 62.0
		UI.label(p, DB.lenses[lens].description, Vector2(260, y - 6), 19, UI.DIM, false, 880)
		y += 50.0
	if not fitting_choices.is_empty():
		UI.label(p, "Fitting", Vector2(50, y), 24, UI.GOLD, true)
		var fx := 260.0
		for id in fitting_choices:
			var b := UI.button(p, DB.fittings[id].display_name, Rect2(fx, y - 8, 250, 48), _set_fitting.bind(id), 19, false)
			UI.mark(b, fitting == id)
			fx += 262.0
		y += 52.0
		UI.label(p, DB.fittings[fitting].description, Vector2(260, y - 4), 19, UI.DIM, false, 880)
		y += 50.0
	if mode == "daily":
		UI.label(p, "Board", Vector2(50, y), 24, UI.GOLD, true)
		var keys: Array = MetaState.daily.keys()
		keys.sort()
		keys.reverse()
		var by := y
		if keys.is_empty():
			UI.label(p, "No daily watches kept yet.", Vector2(260, by), 20, UI.DIM)
		for k in keys.slice(0, 5):
			var e: Dictionary = MetaState.daily[k]
			var line := "%s     %d nights     %d ships saved     %s" % [k, int(e.nights), int(e.saved), "relieved" if e.won else "lamp out"]
			UI.label(p, line, Vector2(260, by), 20, UI.TEXT)
			by += 30.0
	UI.button(p, "Back", Rect2(50, 810, 220, 62), func(): main.goto("title"), 26)
	var go := UI.button(p, "Take the posting", Rect2(790, 800, 360, 72), _begin, 30)
	go.grab_focus()


func _set_mode(m: String) -> void:
	mode = m
	call_deferred("_build")


func _set_tide(v: int) -> void:
	tide = clampi(v, 0, mini(MetaState.max_tide, DB.bal.tides.size()))
	call_deferred("_build")


func _set_lens(id: String) -> void:
	lens = id
	call_deferred("_build")


func _set_fitting(id: String) -> void:
	fitting = id
	call_deferred("_build")


func _begin() -> void:
	RunState.start_run(mode, tide, lens, fitting)
	main.goto("day")
