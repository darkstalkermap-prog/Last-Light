extends Control
## A small control that paints one of the vector icons (or any callable).

const Art := preload("res://scripts/art.gd")

var icon_id := ""
var color := Color("#D9B25F")
var paint: Callable
var live := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if live:
		queue_redraw()


func _draw() -> void:
	if paint.is_valid():
		paint.call(self)
	elif icon_id != "":
		Art.icon(self, icon_id, size * 0.5, minf(size.x, size.y) * 0.8, color)
