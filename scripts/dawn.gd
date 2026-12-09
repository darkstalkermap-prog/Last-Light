extends Node2D
## Dawn: one line per ship, saved or lost, then fuel, coin and sea glass. Also
## the end of a run, when the lamp went out or the relief boat came.

const World := preload("res://scripts/world.gd")
const UI := preload("res://scripts/ui.gd")

var main: Node


func _ready() -> void:
	var world := World.new()
	world.mode = "dusk"            # the same warm sky, on the other side of the night
	world.supply_boat = RunState.won
	world.window_lit = not (RunState.over and not RunState.won)
	add_child(world)
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := UI.root(layer)
	Sfx.only({"loop_sea": 0.4, "loop_day_wind": 0.3})
	var ln: Dictionary = RunState.last_night
	var over: bool = RunState.over
	var p := UI.panel(root, Rect2(360, 60, 1200, 960))
	var title := "Dawn"
	var sub := "Night %d  ·  %s" % [int(ln.night), ln.name]
	if over and RunState.won:
		title = "The relief boat"
		sub = "The Eye Below has closed. Your week is kept."
	elif over:
		title = "The light went out"
		sub = "Night %d  ·  %s" % [int(ln.night), ln.name]
	UI.label(p, title, Vector2(50, 30), 52, UI.GOLD if not (over and not RunState.won) else UI.BAD, true)
	UI.label(p, sub, Vector2(54, 100), 24, UI.DIM)
	UI.rule(p, Vector2(50, 146), 1100)
	var y := 162.0
	var lines: Array = ln.lines
	var shown := mini(lines.size(), 6 if over else 10)
	if lines.is_empty():
		UI.label(p, "No ship came through tonight.", Vector2(54, y), 22, UI.DIM)
		y += 34.0
	for i in shown:
		var l: Dictionary = lines[i]
		UI.label(p, l.text, Vector2(54, y), 22, UI.TEXT)
		UI.label(p, l.note, Vector2(620, y), 22, UI.GOOD if l.good else UI.BAD, false, 520, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 34.0
	if lines.size() > shown:
		UI.label(p, "…and %d more" % (lines.size() - shown), Vector2(54, y), 20, UI.DIM)
		y += 34.0
	y += 8.0
	UI.rule(p, Vector2(50, y), 1100)
	y += 16.0
	var totals := [
		["Ships saved", "%d" % int(ln.saved)], ["Ships lost", "%d" % int(ln.lost)],
		["Fuel burned", "%d" % int(round(float(ln.fuel_burned)))], ["Coin earned", "+%d" % int(ln.income)],
		["Sea glass", "+%d" % int(ln.glass)],
	]
	if not over:
		totals.append(["Harbor trust tomorrow", "%d ships" % RunState.harbor_trust()])
	for i in totals.size():
		var col := i % 2
		var row := i / 2
		UI.label(p, totals[i][0], Vector2(54 + col * 570, y + row * 40), 24, UI.DIM)
		UI.label(p, totals[i][1], Vector2(334 + col * 570, y + row * 40), 26, UI.TEXT if totals[i][0] != "Sea glass" else UI.GOLD, false, 200, HORIZONTAL_ALIGNMENT_RIGHT)
	y += ceil(totals.size() / 2.0) * 40.0 + 12.0
	if over:
		UI.rule(p, Vector2(50, y), 1100)
		var page: Dictionary = MetaState.pages[MetaState.pages.size() - 1] if MetaState.pages.size() > 0 else {}
		if not page.is_empty():
			UI.label(p, "A page for the logbook  ·  " + String(page.title), Vector2(54, y + 12), 22, UI.GOLD, true)
			var body := UI.label(p, page.text, Vector2(54, y + 48), 18, UI.TEXT, false, 1090)
			body.size = Vector2(1090, 838.0 - (y + 48.0))
			body.clip_text = true
			body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var total_line := "This posting: %d ships saved, %d nights, %d sea glass." % [int(RunState.stats.saved), int(RunState.stats.nights), int(RunState.stats.glass)]
		if RunState.won and MetaState.wins == 1:
			total_line += "  Unlocked: the Long Watch and the Tides."
		UI.label(p, total_line, Vector2(54, 874), 20, UI.GOLD, false, 720)
		var b := UI.button(p, "Back to the Rock", Rect2(800, 862, 350, 70), func(): main.goto("title"), 28)
		b.grab_focus()
		Sfx.play("lamp_out" if not RunState.won else "relight", -1.0, 0.5)
	else:
		var b := UI.button(p, "Begin the day", Rect2(800, 862, 350, 70), _next, 28)
		b.grab_focus()


func _next() -> void:
	RunState.begin_day()
	main.goto("day")
