extends Node2D
## A creature from the sea. Each behaviour attacks a different part of the
## player's attention: the door, the ships, the beam itself, or the fuel.
## Creatures have Nerve, not health: the beam drains it, darkness restores it.

const Art := preload("res://scripts/art.gd")
const UI := preload("res://scripts/ui.gd")

var night: Node
var data: Resource
var behavior := "walker"
var nerve := 20.0
var state := "surfacing"       # surfacing, active, drinking, fleeing, leaving
var timer := 0.0
var side := -1.0               # -1 = west of the tower, 1 = east
var path_x := 0.0              # walkers: x along the island
var goal_x := 0.0
var lit_now := false
var lit_vis := 0.0
var stun := 0.0
var t := 0.0
var fade := 1.0
var pace := 1.0
var moving := false
var cue_t := 0.0
# behaviour specific
var target_ship: Node
var latched := false
var gnaw := 0.0
var exposure := 0.0
var attached := false
var scatter := 0.0
var home := Vector2.ZERO
var grown := 0.0
var dive := false
var hover := 0.0
var drift := 1.0
var wade_from := 0.0


func setup(p_night: Node, p_data: Resource, p_side: float, index: int = 0) -> void:
	night = p_night
	data = p_data
	behavior = data.behavior
	nerve = float(data.nerve)
	side = p_side
	t = randf() * 10.0
	pace = randf_range(0.9, 1.1)
	timer = float(DB.bal.spawn_warning)
	z_index = 12
	var shore_l := 436.0 if not night.flooded else 520.0
	var shore_r := 1104.0 if not night.flooded else 1020.0
	match behavior:
		"walker":
			path_x = (shore_l if side < 0.0 else shore_r) - side * index * 14.0
			goal_x = DB.DOOR.x + side * (14.0 + index * 5.0)
			timer += index * 0.5
			position = _walk_pos()
		"tall":
			wade_from = 150.0 if side < 0.0 else 1420.0
			path_x = wade_from
			goal_x = DB.DOOR.x + side * 20.0
			position = _walk_pos()
		"gull":
			position = Vector2(DB.LAMP.x + side * randf_range(420, 800), -50)
			home = DB.LAMP + Vector2(side * randf_range(200, 300), randf_range(-240, -170))
			hover = 3.2
			z_index = 26
		"fog":
			var from: float = DB.LANES[night.lane]["fog_from"]
			drift = -from
			position = Vector2(1880.0 if from > 0.0 else 40.0, randf_range(430, 610))
			z_index = 32
			timer = 0.5
			fade = 0.0
		"siren":
			position = DB.LANES[night.lane]["siren"]
			z_index = 9
		"hullbreaker":
			var from2: float = DB.LANES[night.lane]["fog_from"]
			position = Vector2(960.0 + from2 * randf_range(720, 860), randf_range(740, 820))
			z_index = 15
		"moth":
			position = Vector2(DB.LAMP.x + side * randf_range(300, 700), -40)
			z_index = 31
		"tentacle":
			position = Vector2(DB.DOOR.x + side * randf_range(120, 190), DB.WATERLINE - 46.0)
			z_index = 11
	if data.cue != "":
		Sfx.play(data.cue, position.x, 0.85)
	night.ripple(cue_point(), Color(Art.EYES, 0.9))


func is_fog() -> bool:
	return behavior == "fog"


func alive() -> bool:
	return state == "surfacing" or state == "active"


func cue_point() -> Vector2:
	if behavior == "gull" or behavior == "moth":
		return Vector2(clampf(position.x, 40, 1880), 30)
	return position


func target_point() -> Vector2:
	match behavior:
		"walker": return position + Vector2(0, -float(data.radius))
		"tall": return position + Vector2(0, -150)
		"siren": return position + Vector2(0, -40)
		"tentacle": return position + Vector2(0, -170.0 * grown)
		"hullbreaker": return position + Vector2(0, -12)
	return position


func _walk_pos() -> Vector2:
	var y := DB.island_y(path_x) + 5.0
	if path_x < DB.ISLAND_CX - DB.ISLAND_HALF or path_x > DB.ISLAND_CX + DB.ISLAND_HALF:
		y = DB.WATERLINE + 34.0
	return Vector2(path_x, minf(y, DB.WATERLINE + 34.0))


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if state == "fleeing" or state == "leaving":
		fade -= delta / (0.9 if state == "fleeing" else 1.3)
		if state == "leaving" and behavior != "fog":
			position.y += delta * 10.0
		if fade <= 0.0:
			queue_free()
		return
	if state == "surfacing":
		timer -= delta
		_approach(delta)
		if timer <= 0.0:
			state = "active"
		return
	if state == "drinking":
		timer -= delta
		if timer <= 0.0:
			state = "leaving"
		return
	# ---- active
	var bal: Resource = DB.bal
	var beam: Node = night.beam
	var s: Vector3 = beam.sample(target_point(), float(data.radius))
	lit_now = s.x > 0.0
	var immune: bool = (behavior == "moth" and attached) or not data.burnable
	if lit_now:
		MetaState.see_creature(data.id)
		if not immune and s.y > 0.0:
			nerve -= float(bal.burn_damage) * s.y * night.damage_mult() * delta
	else:
		var regen := float(bal.nerve_regen) * (2.0 if RunState.tide_on("iron_nerve") else 1.0)
		nerve = minf(float(data.nerve), nerve + regen * delta)
	lit_vis = move_toward(lit_vis, maxf(s.x, night.world.ambient()), delta * 8.0)
	if nerve <= 0.0 and data.burnable:
		flee()
		return
	# how fast it may move this frame
	var f := pace
	if lit_now:
		f *= 1.0 - float(DB.color_info(beam.color).slow)
		if beam.lens_id == "wide":
			f *= 0.6
		if beam.lens_id == "red" and behavior != "tall":
			f = -2.0
	if RunState.tide_on("swift_water"):
		f *= 1.15
	if night.blackout:
		f *= 1.5
	if night.dark_time > float(bal.shutter_forget_time) and behavior != "tall" and not night.blackout:
		f = 0.0                 # the light is gone: it has nothing to walk toward
	if stun > 0.0:
		stun -= delta
		f = 0.0
	moving = f != 0.0
	match behavior:
		"walker": _walker(delta, f)
		"tall": _tall(delta, f)
		"gull": _gull(delta, f)
		"fog": _fog(delta)
		"siren": _siren(delta)
		"hullbreaker": _hullbreaker(delta, f)
		"moth": _moth(delta, f)
		"tentacle": _tentacle(delta, f)


func _approach(delta: float) -> void:
	match behavior:
		"gull", "moth":
			position = position.move_toward(home if behavior == "gull" else DB.LAMP + Vector2(side * 260, -200), 190.0 * delta)
		"fog":
			fade = minf(1.0, fade + delta * 2.0)


func _walker(delta: float, f: float) -> void:
	path_x += -side * float(data.speed) * f * delta
	var shore := 432.0 if side < 0.0 else 1108.0
	if side < 0.0:
		path_x = maxf(path_x, shore - 20.0)
	else:
		path_x = minf(path_x, shore + 20.0)
	position = _walk_pos()
	scale.x = -side
	cue_t -= delta
	if cue_t <= 0.0 and moving and f > 0.0:
		cue_t = 2.6 if data.id == "drowned" else 1.7
		Sfx.play(data.cue, position.x, 0.35)
	if (side < 0.0 and path_x >= goal_x) or (side > 0.0 and path_x <= goal_x):
		_reach_door()


func _tall(delta: float, f: float) -> void:
	# only moves while it is unlit; it cannot be burned away, only held
	moving = not lit_now and f > 0.0
	if moving:
		path_x += -side * float(data.speed) * f * delta
	position = _walk_pos()
	scale.x = -side
	if (side < 0.0 and path_x >= goal_x) or (side > 0.0 and path_x <= goal_x):
		_reach_door()


func _reach_door() -> void:
	if night.door_blocked(self):
		Sfx.play("knock", position.x)
		night.float_text(position + Vector2(0, -80), "turned away", UI.GOOD)
		flee()
		return
	state = "drinking"
	timer = 1.3
	Sfx.play("glug", position.x)
	night.lose_fuel(float(data.fuel_loss), position + Vector2(0, -60), true)
	night.door_hit(self)


func _gull(delta: float, f: float) -> void:
	if f < 0.0:
		dive = false
		hover = 2.0
		position += (position - DB.LAMP).normalized() * 160.0 * delta
		return
	if not dive:
		hover -= delta * f
		var around := home + Vector2(cos(t * 2.0) * 60.0, sin(t * 2.6) * 26.0)
		position = position.move_toward(around, 170.0 * delta * maxf(f, 0.2))
		if hover <= 0.0:
			dive = true
			Sfx.play("gull", position.x, 0.7, 1.15)
	else:
		position = position.move_toward(DB.LAMP, float(data.speed) * f * delta)
		if position.distance_to(DB.LAMP) < 14.0:
			Sfx.play("glug", position.x, 0.7)
			night.lose_fuel(float(data.fuel_loss), DB.LAMP + Vector2(0, -50), true)
			state = "leaving"
	scale.x = 1.0 if position.x > DB.LAMP.x else -1.0


func _fog(delta: float) -> void:
	position.x += drift * float(data.speed) * delta
	if lit_now:
		exposure += delta * (4.0 if night.beam.color == 2 else 1.0)
	else:
		exposure = maxf(0.0, exposure - delta * 0.25)
	if exposure >= 4.0 or absf(position.x - DB.TOWER_X) < 230.0:
		state = "leaving"


func _siren(delta: float) -> void:
	cue_t -= delta
	if cue_t <= 0.0:
		cue_t = 6.0
		Sfx.play("siren", position.x, 0.4)


func _hullbreaker(delta: float, f: float) -> void:
	if target_ship == null or not is_instance_valid(target_ship) or not target_ship.sailing():
		target_ship = null
		latched = false
		var best := 1e9
		for sh in night.ships():
			if sh.sailing() and not sh.is_ghost():
				var d: float = position.distance_to(sh.position)
				if d < best:
					best = d
					target_ship = sh
	if f < 0.0:
		latched = false
		position.x += signf(position.x - 960.0) * 100.0 * delta
		return
	if target_ship == null:
		position.x += sin(t * 0.7) * 20.0 * delta
		return
	var want: Vector2 = target_ship.position + Vector2(target_ship.facing * 50.0 * target_ship.scl, 6)
	if latched:
		position = want
		gnaw += delta
		if gnaw >= float(DB.bal.hullbreaker_interval):
			gnaw = 0.0
			target_ship.damage(1.0)
			Sfx.play("knock", position.x)
			night.ripple(position, UI.BAD)
	else:
		position = position.move_toward(want, float(data.speed) * f * delta)
		if position.distance_to(want) < 10.0:
			latched = true
			gnaw = 0.0
			Sfx.play("knock", position.x, 0.6)
	scale.x = 1.0 if target_ship.position.x < position.x + 1.0 else -1.0
	z_index = 15


func _moth(delta: float, f: float) -> void:
	var beam: Node = night.beam
	var in_beam := DB.LAMP + Vector2.from_angle(beam.angle) * 210.0
	if attached:
		position = in_beam + Vector2(sin(t * 9.0), cos(t * 7.0)) * 10.0
		if not beam.on:
			# the shutter shakes them loose
			attached = false
			scatter = 4.5
			var away := Vector2.from_angle(beam.angle).orthogonal() * (1.0 if randf() < 0.5 else -1.0)
			if away.y > 0.3:
				away = -away
			home = DB.LAMP + away * 230.0 + Vector2(0, -60)
			Sfx.play("moths", position.x, 0.6)
		return
	if scatter > 0.0:
		scatter -= delta
		position = position.move_toward(home + Vector2(sin(t * 5.0) * 22.0, cos(t * 4.0) * 16.0), 320.0 * delta)
		return
	if f <= 0.0:
		return
	position = position.move_toward(in_beam, float(data.speed) * f * delta)
	if beam.on and position.distance_to(in_beam) < 16.0:
		attached = true
		Sfx.play("moths", position.x, 0.7)


func _tentacle(delta: float, f: float) -> void:
	grown = clampf(grown + f * delta / 7.0, 0.0, 1.0)
	if grown >= 1.0:
		Sfx.play("tentacle", position.x)
		night.lose_fuel(float(data.fuel_loss), DB.DOOR + Vector2(0, -90), true)
		night.door_hit(self)
		state = "leaving"


## The foghorn fitting: three seconds of travel, undone.
func push_back() -> void:
	if not alive():
		return
	match behavior:
		"walker", "tall":
			path_x += side * float(data.speed) * 3.0
			if behavior == "tall":
				path_x = clampf(path_x, minf(wade_from, goal_x), maxf(wade_from, goal_x))
		"gull":
			dive = false
			hover = 3.0
		"hullbreaker":
			latched = false
			target_ship = null
			position.x += signf(position.x - 960.0) * float(data.speed) * 3.0
		"moth":
			attached = false
			scatter = 4.5
			home = DB.LAMP + Vector2(side * 260, -210)
		"tentacle":
			grown = maxf(0.0, grown - 3.0 / 7.0)
		"fog":
			position.x -= drift * float(data.speed) * 3.0


func flee() -> void:
	if state == "fleeing":
		return
	state = "fleeing"
	latched = false
	attached = false
	Sfx.play("foam", position.x, 0.5)


func _draw() -> void:
	if state == "surfacing" and behavior != "gull" and behavior != "moth" and behavior != "fog":
		# two seconds of ripple before it can act: the careful player's warning
		var k := 1.0 - timer / (float(DB.bal.spawn_warning) + 0.5)
		for i in 3:
			var r := fmod(k * 2.0 + i * 0.33, 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
			draw_arc(Vector2.ZERO, 12.0 + r * 46.0, 0, TAU, 24, Color(0.8, 0.95, 1.0, 0.5 * (1.0 - r)), 2.5)
		Art.begin(self, Vector2(0, (1.0 - clampf(k, 0, 1)) * 30.0))
		modulate.a = clampf(k * 1.5, 0.0, 1.0)
		if behavior == "tentacle":
			Art.tentacle(self, 0.0, t, 0.05, 1.0)
		elif behavior != "siren" or k > 0.3:
			Art.creature(self, data.art, 0.0, t, 1.0, false)
		Art.end(self)
		return
	var frac := clampf(nerve / maxf(float(data.nerve), 0.01), 0.0, 1.0)
	modulate.a = 1.0
	if state == "fleeing":
		# no gore: it comes apart into foam
		modulate.a = clampf(fade, 0.0, 1.0)
		for i in 9:
			var a := i * 0.7 + t
			var d := (1.0 - fade) * (20.0 + i * 5.0)
			draw_circle(Vector2(cos(a) * d, -float(data.radius) * 0.6 + sin(a) * d * 0.6 - (1.0 - fade) * 14.0), 5.0 + fmod(i * 1.7, 4.0), Color(0.85, 0.96, 1.0, 0.6 * fade))
		frac = 0.0
	elif state == "leaving":
		modulate.a = clampf(fade, 0.0, 1.0)
	match behavior:
		"fog":
			Art.fog(self, lit_vis, t, float(data.radius), fade * (1.0 - 0.5 * exposure / 4.0))
			if lit_now and state == "active":
				draw_arc(Vector2.ZERO, 26.0, -PI * 0.5, -PI * 0.5 + TAU * exposure / 4.0, 24, Color(UI.TEXT, 0.7), 4.0)
		"tentacle":
			Art.tentacle(self, lit_vis, t, grown, frac)
		"moth":
			Art.moth(self, lit_vis, t, 16.0 if attached else 36.0)
		"gull":
			Art.gull(self, lit_vis, t, frac, dive)
		"hullbreaker":
			Art.hullbreaker(self, lit_vis, t, frac, latched)
		"siren":
			Art.siren(self, lit_vis, t, frac)
			if state == "active":
				for i in 3:
					var r := fmod(t * 0.5 + i * 0.33, 1.0)
					draw_arc(Vector2(0, -50), 20.0 + r * 90.0, -PI * 0.9, -PI * 0.1, 18, Color(Art.EYES, 0.45 * (1.0 - r)), 2.5)
		"tall":
			Art.tall(self, lit_vis, t, moving)
		_:
			Art.creature(self, data.art, lit_vis, t, frac if state != "drinking" else 0.35, moving and state == "active")
	if stun > 0.0 and state == "active":
		for i in 3:
			var a := t * 6.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 14.0, -float(data.radius) * 2.2 + sin(a) * 5.0), 2.5, Color(Art.CORE, 0.9))
