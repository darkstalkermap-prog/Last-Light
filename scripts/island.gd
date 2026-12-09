extends Node2D
## Island restoration: spend sea glass between runs to rebuild Wick Rock. Each
## building shows up on the island and unlocks options rather than raw power.

const World := preload("res://scripts/world.gd")
const UI := preload("res://scripts/ui.gd")

var main: Node
var root: Control
var focus_id := ""


func _ready() -> void:
	var world := World.new()
	world.mode = "day"
	world.show_keeper = true
	add_child(world)
	Sfx.only({"loop_day_wind": 0.5, "music_day": 0.35})
	var layer := CanvasLayer.new()
	add_child(layer)
	root = UI.root(layer)
	_build()


func _build() -> void:
	UI.clear(root)
	var p := UI.panel(root, Rect2(1180, 40, 710, 1000))
	UI.label(p, "WICK ROCK", Vector2(30, 20), 34, UI.GOLD, true)
	UI.label(p, "Sea glass  %d" % MetaState.sea_glass, Vector2(380, 30), 26, UI.TEXT, false, 300, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.rule(p, Vector2(30, 76), 650)
	var y := 88.0
	var first: Button
	for b in DB.bal.buildings:
		var owned: bool = MetaState.has(b.id)
		var can: bool = not owned and MetaState.sea_glass >= int(b.cost)
		var btn := UI.button(p, "", Rect2(20, y, 670, 90), _buy.bind(b), 20, false)
		btn.disabled = not can
		if owned:
			UI.mark(btn, true)
		var dim := 1.0 if (can or owned) else 0.55
		UI.label(btn, b.name, Vector2(18, 8), 24, Color(UI.GOLD if owned else UI.TEXT, dim), true)
		UI.label(btn, b.desc, Vector2(18, 40), 16, Color(UI.TEXT, 0.7 * dim), false, 520)
		UI.label(btn, "built" if owned else str(int(b.cost)), Vector2(540, 28), 24, Color(UI.GOOD if owned else UI.GOLD, dim), false, 112, HORIZONTAL_ALIGNMENT_RIGHT)
		if can and (first == null or b.id == focus_id):
			first = btn
		y += 96.0
	var back := UI.button(root, "Back", Rect2(40, 960, 260, 70), func(): main.goto("title"), 28)
	if first != null:
		first.call_deferred("grab_focus")
	else:
		back.call_deferred("grab_focus")
	var total := 0
	var have := 0
	for b in DB.bal.buildings:
		total += 1
		if MetaState.has(b.id):
			have += 1
	var np := UI.panel(root, Rect2(40, 40, 520, 110), false)
	UI.label(np, "Restored: %d of %d" % [have, total], Vector2(22, 14), 26, UI.TEXT, true)
	UI.label(np, "Buildings widen your choices and soften mistakes. None of them is needed to see the seventh night through.", Vector2(22, 50), 16, UI.DIM, false, 480)


func _buy(b: Dictionary) -> void:
	if MetaState.buy(b):
		Sfx.play("relight", -1.0, 0.6)
		focus_id = b.id
	else:
		Sfx.play("deny", -1.0, 0.5)
	call_deferred("_build")
