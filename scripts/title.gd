extends Node2D
## Title screen: the island at night with the beam sweeping.

const World := preload("res://scripts/world.gd")
const Beam := preload("res://scripts/beam.gd")
const UI := preload("res://scripts/ui.gd")

var main: Node
var world: Node2D
var beam: Node2D
var t := 0.0


func _ready() -> void:
	world = World.new()
	world.mode = "night"
	add_child(world)
	beam = Beam.new()
	add_child(beam)
	Sfx.only({"loop_sea": 0.5, "loop_drone": 0.3})
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := UI.root(layer)
	UI.label(root, "LAST LIGHT", Vector2(1010, 110), 104, Color("#FFF3C4"), true)
	UI.label(root, "Keep the lamp. Guide them in. Mind what it draws.", Vector2(1016, 236), 26, UI.DIM)
	var y := 330.0
	var first: Button
	var entries: Array = []
	if not MetaState.saved_run.is_empty():
		entries.append(["Continue", _continue])
	entries.append(["New Run", func(): main.goto("setup")])
	entries.append(["Island", func(): main.goto("island")])
	entries.append(["Logbook", func(): main.goto("logbook")])
	entries.append(["Settings", func(): main.goto("settings")])
	entries.append(["Quit", func(): get_tree().quit()])
	for e in entries:
		var b := UI.button(root, e[0], Rect2(1016, y, 380, 66), e[1], 30)
		if first == null:
			first = b
		y += 80.0
	first.grab_focus()
	var glass := UI.panel(root, Rect2(1016, y + 14, 380, 62), false)
	UI.label(glass, "Sea glass   %d" % MetaState.sea_glass, Vector2(22, 12), 26, UI.GOLD)
	var info := "Postings kept: %d     Relieved: %d" % [MetaState.runs, MetaState.wins]
	UI.label(root, info, Vector2(40, 1030), 20, UI.DIM)


func _continue() -> void:
	if RunState.from_dict(MetaState.saved_run):
		main.goto("day")


func _process(delta: float) -> void:
	t += delta
	beam.cursor_dist = 760.0
	beam.step(delta, 0.62 + sin(t * 0.35) * 0.55, 1.2)
