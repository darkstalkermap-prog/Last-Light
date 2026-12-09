extends Node2D
## A ship crossing the lit lane. It needs Bearing to pass the reefs, and its
## special rule (if any) changes what the beam should do about it.

const Art := preload("res://scripts/art.gd")
const World := preload("res://scripts/world.gd")
const UI := preload("res://scripts/ui.gd")

var night: Node
var data: Resource
var ship_name := ""
var lane := "east"
var curve: Curve2D
var length := 1.0
var progress := 0.0
var speed := 30.0
var reefs: Array = []
var zone_half := 40.0
var bearing := 0.0
var hull := 2.0
var state := "sail"            # sail, wreck, flee, docked, banished, gone
var revealed := false
var lit_now := false
var sees_light := false
var lit_vis := 0.0
var hold := 0.0                # harbor bell
var smuggle_lit := 0.0
var ghost_hold := 0.0
var in_reef := false
var siren_near := false
var fade := 1.0
var t := 0.0
var bell_t := 0.0
var facing := 1.0
var scl := 1.0
var resolved := false


func setup(p_night: Node, p_data: Resource, p_lane: String) -> void:
	night = p_night
	data = p_data
	lane = p_lane
	ship_name = RunState.ship_name()
	curve = DB.lane_curve(lane)
	length = curve.get_baked_length()
	speed = length / float(data.travel_time)
	reefs = DB.LANES[lane]["reefs"]
	zone_half = length / 25.0 * float(DB.bal.reef_zone_seconds) * 0.5
	if lane == "west":
		zone_half *= float(DB.bal.west_reef_mult)
	hull = float(data.hull)
	t = randf() * 10.0
	_place()
	World.add_reflection(self, func(ci): _paint_body(ci))
	if data.horn:
		Sfx.play("foghorn_far", position.x, 0.6)


func is_ghost() -> bool:
	return data.special == "ghost"


func sailing() -> bool:
	return state == "sail"


func aim_point() -> Vector2:
	return position + Vector2(0, -Art.ship_height(data.art) * 0.38 * scl)


func _place() -> void:
	var p := curve.sample_baked(clampf(progress, 0.0, length))
	var ahead := curve.sample_baked(clampf(progress + 12.0, 0.0, length))
	if absf(ahead.x - p.x) > 0.5:
		facing = 1.0 if ahead.x < p.x else -1.0
	if state == "flee":
		facing = -facing
	scl = clampf(lerpf(0.62, 1.12, (p.y - 620.0) / 260.0), 0.6, 1.15)
	position = p
	scale = Vector2(facing * scl, scl)
	z_index = 8 if p.y < DB.WATERLINE - 2.0 else 14


func _process(delta: float) -> void:
	t += delta
	match state:
		"sail": _sail(delta)
		"flee":
			progress -= speed * 2.6 * delta
			_place()
			if progress <= -40.0:
				queue_free()
		"docked", "banished":
			fade -= delta / 1.4
			if state == "banished":
				position.y -= delta * 26.0
			if fade <= 0.0:
				queue_free()
		"wreck":
			lit_vis = move_toward(lit_vis, _target_lit(), delta * 6.0)
	queue_redraw()


func _target_lit() -> float:
	var s: Vector3 = night.beam.sample(aim_point(), float(data.radius) * scl)
	return maxf(s.x, night.world.ambient())


func _sail(delta: float) -> void:
	var bal: Resource = DB.bal
	var s: Vector3 = night.beam.sample(aim_point(), float(data.radius) * scl)
	lit_now = s.x > 0.0
	sees_light = s.z > 0.0
	if lit_now or night.world.flash > 0.5:
		if not revealed:
			revealed = true
			MetaState.see_ship(data.id)
	lit_vis = move_toward(lit_vis, maxf(s.x, night.world.ambient()), delta * 7.0)
	if hold > 0.0:
		hold -= delta
	else:
		progress += speed * delta * (1.25 if night.weather == "storm" else 1.0)
	_place()
	var frac := progress / length
	if is_ghost():
		if sees_light:
			ghost_hold += delta
			if ghost_hold >= float(bal.ghost_hold_time):
				_resolve("banished")
				state = "banished"
				Sfx.play("banish", position.x)
				night.float_text(aim_point(), "+%d" % int(bal.ghost_banish_coin), UI.GOLD)
				return
		else:
			ghost_hold = maxf(0.0, ghost_hold - delta * 0.5)
		if progress >= length:
			_resolve("ghost_docked")
			state = "docked"
			night.lose_fuel(float(bal.ghost_dock_fuel), position, false)
			night.float_text(aim_point(), "−%d fuel" % int(bal.ghost_dock_fuel), UI.BAD)
		return
	if sees_light:
		var gain := float(bal.bearing_gain) * s.z * float(DB.color_info(night.beam.color).guide)
		if RunState.fit("lodestone"):
			gain *= 1.25
		bearing = minf(100.0, bearing + gain * delta)
		if data.special == "smuggler":
			smuggle_lit += delta
			if smuggle_lit > float(bal.smuggler_light_limit):
				_resolve("fled")
				state = "flee"
				Sfx.play("flee", position.x)
				night.float_text(aim_point(), "fled the light", UI.BAD)
				return
	else:
		bearing = maxf(0.0, bearing - float(bal.bearing_loss) * (2.0 if siren_near else 1.0) * delta)
	in_reef = false
	for r in reefs:
		if absf(frac - float(r)) * length < zone_half:
			in_reef = true
	if in_reef and bearing < float(bal.bearing_safe):
		damage(float(bal.reef_hull_loss) * delta)
		bell_t -= delta
		if bell_t <= 0.0:
			bell_t = 1.1
			# the bell tells the player which side of the screen needs the light
			Sfx.play("bell", position.x, 0.8, 0.85 if position.x < 960.0 else 1.2)
			night.ripple(aim_point(), UI.BAD)
	else:
		bell_t = minf(bell_t, 0.25)
	if data.special == "whaler" and fmod(t, 0.5) < delta:
		night.stain(position + Vector2(facing * 60.0 * scl, 4))
	if state == "sail" and progress >= length:
		_resolve("saved")
		state = "docked"
		Sfx.play("dock", position.x, 0.6)
		var note := "+%d" % int(data.pay) if int(data.pay) > 0 else "blessing"
		if data.special == "mail":
			note += "  mail"
		night.float_text(aim_point(), note, UI.GOLD)


func damage(amount: float) -> void:
	if state != "sail" or is_ghost():
		return
	hull -= amount
	if hull <= 0.0:
		state = "wreck"
		_resolve("lost")
		Sfx.play("crash", position.x)
		night.float_text(aim_point(), "%s lost" % ship_name, UI.BAD)
		night.shake(0.12)
		z_index = 7
		position += Vector2(randf_range(-46, 46), randf_range(-14, 18))
		scale = Vector2(facing * scl * 0.85, scl * 0.85)


func _resolve(outcome: String) -> void:
	if resolved:
		return
	resolved = true
	night.report_ship(self, outcome)


func _paint_body(ci: CanvasItem) -> void:
	if state == "wreck":
		Art.wreck(ci, lit_vis)
		return
	if night.weather == "moonless" and not revealed and night.world.flash < 0.3:
		return
	# until the beam touches it, every ship is the same dark shape
	var art: String = data.art if revealed else "cog"
	Art.ship(ci, art, lit_vis, t)


func _draw() -> void:
	modulate.a = fade if state != "wreck" else 1.0
	_paint_body(self)
	if state == "wreck":
		return
	# the lantern: a dot in the dark, the first thing the player reads
	var show_lantern: bool = data.has_lantern and (night.weather != "moonless" or revealed)
	if show_lantern and state != "flee":
		var lp := Art.lantern_pos(data.art if revealed else "cog")
		Art.glow(self, lp, 58.0, Color(1.0, 0.85, 0.48, 0.5))
		Art.glow(self, lp, 20.0, Color(1.0, 0.92, 0.7, 0.9))
		draw_circle(lp, 5.0, Art.CORE)
	if state != "sail":
		return
	# Bearing arc and hull pips, shown only while the ship is lit
	if lit_now and not is_ghost():
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0) / scl)
		var top := Vector2(0, -(Art.ship_height(data.art) + 26.0) * scl)
		var safe := bearing >= float(DB.bal.bearing_safe)
		var col := UI.GOLD if safe else UI.BAD
		draw_arc(top + Vector2(0, 26), 44.0, PI * 1.15, PI * 1.85, 20, Color(UI.TEXT, 0.25), 5.0)
		draw_arc(top + Vector2(0, 26), 44.0, PI * 1.15, PI * (1.15 + 0.7 * bearing / 100.0), 20, col, 5.0)
		var tick := Vector2.from_angle(PI * 1.5) * 44.0
		draw_line(top + Vector2(0, 26) + tick * 0.86, top + Vector2(0, 26) + tick * 1.14, Color(UI.TEXT, 0.8), 2.0)
		var pips := int(ceil(float(data.hull)))
		for i in pips:
			var px := (i - (pips - 1) * 0.5) * 13.0
			var full := hull > float(i) + 0.05
			draw_circle(top + Vector2(px, 4), 4.0, UI.TEXT if full else Color(UI.BAD, 0.5))
		if data.special == "smuggler":
			var left := clampf(1.0 - smuggle_lit / float(DB.bal.smuggler_light_limit), 0.0, 1.0)
			draw_rect(Rect2(top + Vector2(-30, -12), Vector2(60.0 * left, 4)), UI.BAD)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif is_ghost() and ghost_hold > 0.05:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0) / scl)
		var top := Vector2(0, -(Art.ship_height("cog") + 10.0) * scl)
		draw_arc(top, 30.0, -PI * 0.5, -PI * 0.5 + TAU * ghost_hold / float(DB.bal.ghost_hold_time), 24, Color(Art.EYES, 0.9), 5.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if in_reef and bearing < float(DB.bal.bearing_safe) and not is_ghost():
		# a visible ring for players without sound
		var pulse := fmod(t * 1.4, 1.0)
		draw_arc(Vector2(0, -20), 30.0 + pulse * 50.0, 0, TAU, 28, Color(UI.BAD, 0.6 * (1.0 - pulse)), 3.0)
