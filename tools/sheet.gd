extends Node2D
## Contact sheet of every ship and creature, half lit and half dark. Dev only.

const Art := preload("res://scripts/art.gd")
var t := 0.0


func _ready() -> void:
	z_index = 200


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.07, 0.19, 0.25))
	var x := 130.0
	for id in DB.ship_order:
		var s: Resource = DB.ships[id]
		Art.begin(self, Vector2(x, 260))
		Art.ship(self, s.art, 1.0, t)
		Art.begin(self, Vector2(x, 480))
		Art.ship(self, s.art, 0.0, t)
		x += 235.0
	x = 110.0
	for id in DB.creature_order + ["tentacle"]:
		var c: Resource = DB.creatures[id]
		for row in 2:
			Art.begin(self, Vector2(x, 780 + row * 270))
			Art.creature(self, c.art, 1.0 - row, t, 1.0 - row * 0.7, true)
		x += 210.0
	Art.end(self)
