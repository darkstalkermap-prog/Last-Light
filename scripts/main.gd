extends Node
## The state machine: Title, Day, Dusk, Night, Dawn and the menus between runs.

const SCREENS := {
	"title": "res://scripts/title.gd",
	"setup": "res://scripts/run_setup.gd",
	"day": "res://scenes/day/day.tscn",
	"dusk": "res://scenes/dusk/dusk.tscn",
	"night": "res://scenes/night/night.tscn",
	"dawn": "res://scripts/dawn.gd",
	"island": "res://scripts/island.gd",
	"logbook": "res://scripts/logbook.gd",
	"settings": "res://scripts/settings.gd",
}

var current: Node
var state := ""
var fade: ColorRect


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color(0.01, 0.015, 0.035, 1)
	fade.size = DB.VIEW
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	var dev := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dev="):
			dev = a.trim_prefix("--dev=")
	if dev != "":
		var d: Node = load("res://tools/dev.gd").new()
		d.main = self
		d.scenario = dev
		add_child(d)
	else:
		goto("title")


func goto(screen: String) -> void:
	if current != null:
		current.queue_free()
		current = null
	state = screen
	var res = load(SCREENS[screen])
	var node: Node = res.instantiate() if res is PackedScene else res.new()
	if "main" in node:
		node.main = self
	current = node
	add_child(node)
	move_child(node, 0)
	if screen == "night":
		node.finished.connect(func(): goto("dawn"))
	fade.color.a = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	match state:
		"day", "dusk":
			# leaving mid-day keeps the day as it stands
			MetaState.saved_run = RunState.to_dict()
			MetaState.save_game()
			goto("title")
		"setup", "island", "logbook", "settings":
			MetaState.save_game()
			goto("title")


func _process(delta: float) -> void:
	fade.color.a = move_toward(fade.color.a, 0.0, delta * 2.2)
