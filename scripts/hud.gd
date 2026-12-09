extends Control
## The night HUD. It stays at the screen edges and uses the parchment colour
## so it never competes with the beam.

const Art := preload("res://scripts/art.gd")
const UI := preload("res://scripts/ui.gd")

var night: Node
var panel_style: StyleBoxFlat


func _ready() -> void:
	size = DB.VIEW
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_style = UI.box(Color(0.035, 0.05, 0.1, 0.78), Color(UI.GOLD, 0.85), 3, 8)


func _process(_delta: float) -> void:
	queue_redraw()


func _text(pos: Vector2, text: String, size_px: int, col: Color = UI.TEXT, bold: bool = true, serif: bool = false) -> float:
	var font: Font = UI.serif() if serif else (UI.sans_bold() if bold else UI.sans())
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x


func _centered(center_x: float, y: float, text: String, size_px: int, col: Color = UI.TEXT, serif: bool = true) -> void:
	var font: Font = UI.serif() if serif else UI.sans_bold()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	draw_string(font, Vector2(center_x - w * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)


func _draw() -> void:
	if night == null:
		return
	_fuel()
	_clock()
	_coin_and_ships()
	_wick_and_color()
	_fittings()
	_banner()


func _fuel() -> void:
	# the largest HUD element: a brass tube that drains
	draw_style_box(panel_style, Rect2(30, 28, 440, 74))
	_text(Vector2(54, 74), "FUEL", 22, UI.GOLD)
	var tube := Rect2(128, 48, 250, 34)
	var tank := RunState.tank()
	var frac := clampf(RunState.fuel / tank, 0.0, 1.0)
	var low := RunState.fuel < float(DB.bal.low_fuel)
	draw_style_box(UI.box(Color(0.02, 0.03, 0.06, 0.9), UI.GOLD, 2, 16), tube)
	if frac > 0.01:
		var fill := Rect2(tube.position + Vector2(4, 4), Vector2((tube.size.x - 8) * frac, tube.size.y - 8))
		var col := Art.WARM if not low else Art.WARM.lerp(UI.BAD, 0.5 + 0.5 * sin(night.time * 8.0))
		draw_style_box(UI.box(col, col, 0, 13), fill)
		draw_rect(Rect2(fill.position + Vector2(6, 4), Vector2(maxf(fill.size.x - 12, 0), 6)), Color(1, 1, 0.9, 0.45))
	for i in range(1, 4):
		var x := tube.position.x + tube.size.x * i / 4.0
		draw_line(Vector2(x, tube.position.y + 4), Vector2(x, tube.end.y - 4), Color(0.02, 0.03, 0.06, 0.6), 2.0)
	_text(Vector2(396, 76), str(maxi(0, int(ceil(RunState.fuel)))), 30, UI.TEXT if not low else UI.BAD)


func _clock() -> void:
	draw_style_box(panel_style, Rect2(700, 28, 520, 104))
	var c := Vector2(960, 196)
	var r := 150.0
	var a0 := PI * 1.28
	var a1 := PI * 1.72
	draw_arc(c, r, a0, a1, 40, Color(UI.TEXT, 0.75), 2.0)
	var length := float(DB.bal.night_length)
	for w in DB.bal.wave_times:
		var a := lerpf(a0, a1, float(w) / length)
		var d := Vector2.from_angle(a)
		draw_line(c + d * (r - 8), c + d * (r + 8), UI.GOLD, 3.0)
	var k := clampf(night.time / length, 0.0, 1.0)
	var mp := c + Vector2.from_angle(lerpf(a0, a1, k)) * r
	draw_circle(mp, 11, UI.TEXT)
	draw_circle(mp + Vector2(5, -3), 9, Color(0.05, 0.07, 0.13))
	var title := "NIGHT %d  ·  %s" % [RunState.night, String(RunState.night_info().name).to_upper()]
	_centered(960, 116, title, 22)


func _coin_and_ships() -> void:
	draw_style_box(panel_style, Rect2(1450, 28, 440, 74))
	Art.icon(self, "coin", Vector2(1486, 65), 24, UI.GOLD)
	var w := _text(Vector2(1510, 76), str(RunState.coin), 30)
	var x := 1540.0 + w
	for i in night.saved_now:
		if x > 1860:
			break
		Art.icon(self, "ship", Vector2(x, 64), 26, UI.TEXT)
		x += 30.0
	for i in night.lost_now:
		if x > 1860:
			break
		Art.icon(self, "ship", Vector2(x, 64), 26, Color(UI.BAD, 0.8))
		draw_line(Vector2(x - 12, 52), Vector2(x + 12, 76), UI.BAD, 3.0)
		draw_line(Vector2(x + 12, 52), Vector2(x - 12, 76), UI.BAD, 3.0)
		x += 30.0


func _wick_and_color() -> void:
	draw_style_box(panel_style, Rect2(30, 974, 540, 78))
	_text(Vector2(54, 1022), "WICK", 22, UI.GOLD)
	var wick: Dictionary = DB.wick(RunState.wick)
	for i in 3:
		Art.icon(self, "flame", Vector2(136 + i * 26, 1012), 22, Art.WARM if i < int(wick.flames) else Color(UI.TEXT, 0.2))
	_text(Vector2(216, 1022), String(wick.name).to_upper(), 24)
	for i in 3:
		var info: Dictionary = DB.color_info(i)
		var active: bool = night.beam.color == i
		var c := Vector2(410 + i * 54, 1013 - (6 if active else 0))
		draw_circle(c, 15, Color(info.hex))
		if active:
			draw_arc(c, 21, 0, TAU, 28, UI.TEXT, 3.0)
		elif night.color_cd > 0.0:
			draw_arc(c, 21, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - night.color_cd / float(DB.bal.color_cooldown)), 28, Color(UI.TEXT, 0.5), 3.0)
		if MetaState.settings.get("colorblind", false):
			# the same patterns the beam uses
			if i == 1:
				draw_line(c + Vector2(-9, 0), c + Vector2(9, 0), Color(0, 0, 0, 0.7), 3.0)
			elif i == 2:
				draw_circle(c, 4, Color(0, 0, 0, 0.7))
	if night.lens_label() != "":
		_text(Vector2(54, 966), night.lens_label(), 18, UI.DIM, false)


func _fittings() -> void:
	var slots: Array = night.slots
	if slots.is_empty():
		return
	var w := 28.0 + slots.size() * 100.0
	var x0 := 1890.0 - w
	draw_style_box(panel_style, Rect2(x0, 954, w, 98))
	for i in slots.size():
		var s: Dictionary = slots[i]
		var f: Resource = DB.fittings[s.id]
		var r := Rect2(x0 + 18 + i * 100, 968, 84, 70)
		var ready := true
		if f.active and int(s.uses) <= 0 and not (s.id == "second_wick" and night.wick_window > 0.0):
			ready = false
		if s.id == "brass_shutter" and night.brass_cd > 0.0:
			ready = false
		if s.id == "iron_door" and night.iron_used:
			ready = false
		draw_style_box(UI.box(Color(0.06, 0.08, 0.15, 0.9), Color(UI.GOLD, 0.7 if ready else 0.25), 2, 6), r)
		Art.icon(self, s.id, r.get_center() + Vector2(4, 0), 40, UI.GOLD if ready else Color(UI.TEXT, 0.25))
		if f.active:
			_text(r.position + Vector2(7, 20), str(i + 1), 16, UI.DIM)
			_text(r.position + Vector2(54, 62), "x%d" % int(s.uses), 17)
		if s.id == "brass_shutter" and night.brass_cd > 0.0:
			draw_arc(r.get_center() + Vector2(4, 0), 30, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - night.brass_cd / 8.0), 28, UI.TEXT, 3.0)


func _banner() -> void:
	var b: Dictionary = night.banner
	if not b.is_empty():
		var a := clampf(float(b.t), 0.0, 1.0) * clampf((4.5 - float(b.t)) * 3.0, 0.0, 1.0)
		_centered(960, 200, b.title, 44, Color(UI.TEXT, a))
		if b.sub != "":
			_centered(960, 240, b.sub, 24, Color(UI.GOLD, a))
	if RunState.night == 1 and night.hint_t < 26.0 and MetaState.wins == 0:
		var a := clampf(26.0 - night.hint_t, 0.0, 1.0) * 0.85
		_centered(960, 1000, "Aim with the mouse.  Light ships before the reefs, burn back what comes ashore.", 22, Color(UI.TEXT, a), false)
		_centered(960, 1032, "Hold left button: Focus     Hold right button or Space: Shutter     Q / E: light colour", 19, Color(UI.DIM, a * 0.7), false)
	if night.crack_off and night.ending == "":
		_centered(960, 290, "the lamp gutters", 20, Color(UI.BAD, 0.8), false)
