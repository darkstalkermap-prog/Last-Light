extends Node2D
## The Eye Below, the Night 7 boss. It has no health bar: the pupil narrows
## with each hit, which shows progress on the creature itself.
##
## Phase 1, the Gaze: it follows the beam, and strikes wherever the beam rests.
## Phase 2, the Blink: it closes and the screen goes dark; hit the pupil with
##   Focus when it opens.
## Phase 3, the Rise: the tide floods the lower path; three long Focus hits end it.

const Art := preload("res://scripts/art.gd")
const UI := preload("res://scripts/ui.gd")

const RISE_AT := 60.0
const GAZE_TIME := 45.0
const HITS_PER_PHASE := 3

var night: Node
var phase := 0                 # 0 below, 1 gaze, 2 blink, 3 rise, 4 beaten
var t := 0.0
var phase_t := 0.0
var shown := 0.0               # 0 hidden .. 1 fully risen into view
var lid := 1.0                 # 0 closed .. 1 open
var hits := 0
var eye := Vector2(960, 925)
var look := Vector2.ZERO
var rest_angle := 0.0
var rest_time := 0.0
var strike := {}               # {angle, timer}
var lash := 0.0
var lash_angle := 0.0
var blink := "open"            # dark, vuln, open, closing
var blink_t := 0.0
var focus_t := 0.0
var recoil := 0.0
var extra_t := 8.0
var tentacle_t := 6.0
var sink := 0.0


func setup(p_night: Node) -> void:
	night = p_night
	z_index = 5


func pupil_pos() -> Vector2:
	return eye + look


func vulnerable() -> bool:
	if phase == 2:
		return blink == "vuln"
	return phase == 3 and recoil <= 0.0


func _process(delta: float) -> void:
	if night == null or night.ended:
		return
	t += delta
	queue_redraw()
	var beam: Node = night.beam
	if phase == 0:
		if night.time >= RISE_AT - 6.0:
			shown = clampf((night.time - (RISE_AT - 6.0)) / 6.0, 0.0, 1.0)
		if night.time >= RISE_AT:
			_set_phase(1)
		return
	if phase == 4:
		sink += delta
		shown = clampf(1.0 - sink / 3.0, 0.0, 1.0)
		lid = move_toward(lid, 0.0, delta)
		night.world.flood = move_toward(night.world.flood, 0.0, delta * 0.4)
		if sink > 3.4:
			night.boss_beaten()
		return
	phase_t += delta
	shown = 1.0
	# the pupil follows the beam the way a cat watches a string
	var aim := DB.LAMP + Vector2.from_angle(beam.angle) * clampf(beam.cursor_dist, 200.0, 1200.0)
	var want := (aim - eye).limit_length(260.0) * Vector2(0.3, 0.16)
	if phase == 3:
		want = Vector2(sin(t * 0.9) * 78.0, sin(t * 1.7) * 14.0)
	look = look.lerp(want, clampf(delta * 3.0, 0.0, 1.0))
	lash = maxf(0.0, lash - delta)
	recoil = maxf(0.0, recoil - delta)
	# more Drowned keep coming for as long as the fight lasts
	extra_t -= delta
	if extra_t <= 0.0:
		extra_t = 15.0 if phase < 3 else 12.0
		night.spawn_creature("drowned" if randf() < 0.65 else "crab", 0.0)
	match phase:
		1: _gaze(delta, beam)
		2: _blink(delta, beam)
		3: _rise(delta, beam)


func _set_phase(p: int) -> void:
	phase = p
	phase_t = 0.0
	focus_t = 0.0
	match p:
		1:
			Sfx.play("eye_blink", 960.0)
			night.announce("It has seen the light", "Do not let the beam rest.")
			Sfx.only({"music_boss": 0.85, "loop_sea": 0.3})
		2:
			blink = "closing"
			blink_t = 1.2
			night.announce("The Blink", "Focus on the pupil when it opens.")
		3:
			night.blackout = false
			blink = "open"
			lid = 1.0
			night.flooded = true
			night.announce("The Rise", "Hold Focus on the pupil. Three times.")
		4:
			night.blackout = false
			Sfx.play("eye_hit", 960.0, 1.0, 0.6)
			Sfx.only({"loop_sea": 0.5})


func _gaze(delta: float, beam: Node) -> void:
	if beam.on and absf(angle_difference(beam.angle, rest_angle)) < deg_to_rad(7.0):
		rest_time += delta
	else:
		rest_angle = beam.angle
		rest_time = 0.0
	if strike.is_empty() and rest_time > 2.0:
		strike = {"angle": beam.angle, "timer": 0.9}
		rest_time = 0.0
		rest_angle = beam.angle + 1.0
		Sfx.play("surface", 960.0, 0.9)
	_strikes(delta, beam)
	if phase_t >= GAZE_TIME and strike.is_empty():
		_set_phase(2)


func _strikes(delta: float, beam: Node) -> void:
	if strike.is_empty():
		return
	strike.timer -= delta
	if strike.timer <= 0.0:
		lash = 0.5
		lash_angle = strike.angle
		Sfx.play("tentacle", 960.0)
		if beam.on and absf(angle_difference(beam.angle, float(strike.angle))) < deg_to_rad(11.0):
			night.lose_fuel(10.0, DB.LAMP + Vector2(0, 60), true)
			night.door_hit(null)
		strike = {}


func _blink(delta: float, beam: Node) -> void:
	blink_t -= delta
	match blink:
		"closing":
			lid = move_toward(lid, 0.0, delta / 1.0)
			if blink_t <= 0.0:
				blink = "dark"
				blink_t = 5.0
				night.blackout = true
				Sfx.play("eye_blink", 960.0)
		"dark":
			lid = 0.0
			if blink_t <= 0.0:
				blink = "vuln"
				blink_t = 3.0
				focus_t = 0.0
				night.blackout = false
				lid = 1.0
				Sfx.play("flash", 960.0, 0.5, 0.7)
		"vuln":
			if _focused(beam):
				focus_t += delta
				if focus_t >= 1.4:
					_hit()
					blink = "open"
					blink_t = 6.0
			if blink == "vuln" and blink_t <= 0.0:
				blink = "open"
				blink_t = 6.0
		"open":
			if blink_t <= 0.0:
				blink = "closing"
				blink_t = 1.2
				Sfx.play("eye_blink", 960.0, 0.6, 1.3)
	if hits >= HITS_PER_PHASE and blink == "open":
		_set_phase(3)


func _rise(delta: float, beam: Node) -> void:
	eye.y = move_toward(eye.y, 835.0, delta * 30.0)
	night.world.flood = move_toward(night.world.flood, 1.0, delta * 0.25)
	lid = move_toward(lid, 0.15 if recoil > 0.0 else 1.0, delta * 3.0)
	tentacle_t -= delta
	if tentacle_t <= 0.0:
		tentacle_t = 11.0
		night.spawn_creature("tentacle", 0.0)
	if recoil > 0.0:
		return
	if _focused(beam):
		focus_t += delta
		if focus_t >= 3.0:
			_hit()
			recoil = 2.5
			focus_t = 0.0
	else:
		focus_t = maxf(0.0, focus_t - delta * 1.5)


func _focused(beam: Node) -> bool:
	if not beam.on or not beam.focus:
		return false
	return beam.sample(pupil_pos(), 34.0).x > 0.0


func _hit() -> void:
	hits += 1
	focus_t = 0.0
	Sfx.play("eye_hit", 960.0)
	night.shake(0.2)
	night.flash_screen(0.5)
	if hits >= HITS_PER_PHASE * 2:
		_set_phase(4)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, from: float = 0.0, to: float = TAU) -> void:
	if ry < 1.0 or rx < 1.0:
		return
	var pts := PackedVector2Array()
	var n := 36
	for i in n:
		var a := lerpf(from, to, float(i) / (n - 1) if to - from < TAU - 0.01 else float(i) / n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _draw() -> void:
	if shown <= 0.0:
		return
	var above := clampf((925.0 - eye.y) / 90.0, 0.0, 1.0)      # 0 under water, 1 risen
	var a := shown * lerpf(0.55, 0.95, above)
	if night.blackout:
		a *= 0.0
	var rx := 190.0
	var ry := 98.0
	# the mass of it, under the surface
	Art.glow(self, eye, 420.0, Color(0.55, 0.8, 0.85, 0.16 * shown))
	_ellipse(eye, rx + 26.0, ry + 18.0, Color(0.03, 0.07, 0.11, 0.8 * shown))
	if lid > 0.02 and a > 0.0:
		_ellipse(eye, rx, ry * lid, Color(0.78, 0.86, 0.84, a))
		_ellipse(eye + Vector2(0, ry * 0.12 * lid), rx * 0.92, ry * 0.8 * lid, Color(0.62, 0.74, 0.76, a))
		var p := pupil_pos()
		var iris := 70.0
		_ellipse(p, iris, minf(iris, ry * lid * 0.94), Color(0.32, 0.5, 0.5, a))
		_ellipse(p, iris * 0.8, minf(iris * 0.8, ry * lid * 0.9), Color(0.2, 0.36, 0.38, a))
		# the pupil narrows with each hit
		var open := lerpf(1.0, 0.16, float(hits) / float(HITS_PER_PHASE * 2))
		_ellipse(p, 44.0 * open, minf(52.0, ry * lid * 0.86), Color(0.0, 0.01, 0.03, minf(1.0, a * 1.3)))
		draw_circle(p + Vector2(-16, -18), 7.0, Color(1, 1, 1, 0.5 * a))
		if vulnerable():
			var pulse := 0.5 + 0.5 * sin(t * 9.0)
			draw_arc(p, 74.0 + pulse * 6.0, 0, TAU, 40, Color(Art.CORE, 0.5 + 0.4 * pulse), 4.0)
			var need := 1.4 if phase == 2 else 3.0
			if focus_t > 0.0:
				draw_arc(p, 86.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(focus_t / need, 0.0, 1.0), 40, Art.WARM, 7.0)
	# lids
	if lid < 0.98:
		_ellipse(eye, rx + 4.0, ry + 3.0, Color(0.05, 0.1, 0.14, shown * (1.0 - lid) * 0.95))
		draw_line(eye + Vector2(-rx, 0), eye + Vector2(rx, 0), Color(0.3, 0.45, 0.5, shown * (1.0 - lid)), 3.0)
	# the water over it while it is still below
	if above < 1.0:
		var k := (1.0 - above) * shown
		for i in 7:
			var y := eye.y - ry + i * (ry * 2.0 / 6.0)
			var w := rx * sqrt(maxf(0.0, 1.0 - pow((y - eye.y) / ry, 2.0))) + 20.0
			draw_line(Vector2(eye.x - w + sin(t * 1.3 + i) * 14.0, y), Vector2(eye.x + w + sin(t * 1.1 + i * 2.0) * 14.0, y), Color(0.1, 0.3, 0.38, 0.4 * k), 5.0)
	# warning and strike of a tentacle along the line where the beam rested
	if not strike.is_empty():
		var dir := Vector2.from_angle(float(strike.angle))
		var k2: float = 1.0 - float(strike.timer) / 0.9
		for i in 5:
			var p2 := DB.LAMP + dir * (140.0 + i * 120.0)
			draw_set_transform(p2, 0.0, Vector2(1, 0.4))
			draw_arc(Vector2.ZERO, 16.0 + k2 * 34.0, 0, TAU, 20, Color(UI.BAD, 0.75 * k2), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if lash > 0.0:
		var dir2 := Vector2.from_angle(lash_angle)
		var from := eye + Vector2(0, -40)
		var to := DB.LAMP + dir2 * 90.0
		var mid := (from + to) * 0.5 + dir2.orthogonal() * 160.0 * sin(lash * TAU)
		var pts := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			pts.append(from.lerp(mid, u).lerp(mid.lerp(to, u), u))
		draw_polyline(pts, Color(0.55, 0.66, 0.76, lash * 2.0), 16.0)
		draw_polyline(pts, Color(0.3, 0.38, 0.48, lash * 2.0), 8.0)
