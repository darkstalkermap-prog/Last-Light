extends Node2D
## A node that draws whatever its `paint` callable draws. Used for layers and
## for the mirrored water reflections.

var paint: Callable
var live := true


func _process(_delta: float) -> void:
	if live:
		queue_redraw()


func _draw() -> void:
	if paint.is_valid():
		paint.call(self)
