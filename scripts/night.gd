extends Node2D
## One night: 180 seconds of aiming the beam. Owns the island, the beam, the
## spawned ships and creatures, fuel drain, weather and the ending (dawn, or
## the lamp going out).

signal finished

const World := preload("res://scripts/world.gd")
const Beam := preload("res://scripts/beam.gd")
const Ship := preload("res://scripts/ship.gd")
const Creature := preload("res://scripts/creature.gd")
const Director := preload("res://scripts/night_director.gd")
const Boss := preload("res://scripts/boss.gd")
const Hud := preload("res://scripts/hud.gd")
const Painter := preload("res://scripts/painter.gd")
const Art := preload("res://scripts/art.gd")
const UI := preload("res://scripts/ui.gd")
const VIGNETTE := preload("res://shaders/vignette.gdshader")

var world: Node2D
var beam: Node2D
var director: Node
var boss: Node2D
var hud: Control
var things: Node2D
var layer_fx: CanvasLayer
var layer_ui: CanvasLayer
var vignette: ColorRect
var vig_mat: ShaderMaterial
var black: ColorRect
var white: ColorRect
var pause_menu: Control

var time := 0.0
var lane := "east"
var weather := "clear"
var ended := false
var ending := ""               # "", dawn, death
var end_t := 0.0
var boss_done := false
var died := false
var fuel_burned := 0.0
var door_hits := 0
var iron_used := false
var results: Array = []
var saved_now := 0
var lost_now := 0
var blackout := false
var flooded := false
var dark_time := 0.0
var shutter := false
var was_shutter := false
var focus := false
var color_cd := 0.0
var brass_cd := 0.0
var wick_window := 0.0
var slots: Array = []          # equipped fittings: {id, uses, cd}
var shake_t := 0.0
var lightning_t := 25.0
var tick_t := 0.0
var flick_t := 0.0
var crack_off := false
var use_pad := false
var pad_angle := 0.45
var floaters: Array = []
var ripples: Array = []
var stains: Array = []
var banner := {}
var autoplay := false
var bot_flick := 0.0
var bot_target: Node
var bot_slack := 99.0
var wave_seen := 0
var hint_t := 0.0


func _ready() -> void:
	lane = RunState.lane
	var fc: Dictionary = RunState.forecast()
	weather = fc.weather
	world = World.new()
	world.mode = "night"
	world.moon = weather != "moonless"
	world.storm = weather == "storm"
	world.lanes_shown = [lane]
	world.show_cat = RunState.fit("cat")
	add_child(world)
	things = Node2D.new()
	add_child(things)
	var stain_p := Painter.new()
	stain_p.paint = _paint_stains
	stain_p.z_index = 3
	add_child(stain_p)
	beam = Beam.new()
	beam.lens_id = RunState.lens
	beam.color = RunState.color
	beam.patterns = MetaState.settings.get("colorblind", false)
	add_child(beam)
	var fx := Painter.new()
	fx.paint = _paint_fx
	fx.z_index = 50
	add_child(fx)
	layer_fx = CanvasLayer.new()
	layer_fx.layer = 5
	add_child(layer_fx)
	vignette = ColorRect.new()
	vignette.size = DB.VIEW
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_mat = ShaderMaterial.new()
	vig_mat.shader = VIGNETTE
	vignette.material = vig_mat
	layer_fx.add_child(vignette)
	black = _overlay(Color(0, 0.003, 0.012, 0))
	white = _overlay(Color(1, 1, 1, 0))
	layer_ui = CanvasLayer.new()
	layer_ui.layer = 10
	add_child(layer_ui)
	hud = Hud.new()
	hud.night = self
	layer_ui.add_child(hud)
	for id in RunState.equipped():
		var f: Resource = DB.fittings[id]
		slots.append({"id": id, "uses": int(f.uses), "cd": 0.0})
	director = Director.new()
	add_child(director)
	director.setup(self)
	if fc.boss:
		boss = Boss.new()
		add_child(boss)
		boss.setup(self)
	Sfx.only({"loop_sea": 0.5, "loop_drone": 0.45})
	autoplay = OS.get_cmdline_user_args().has("--autoplay")
	announce("Night %d" % RunState.night, RunState.night_info().name)
	if weather == "storm":
		lightning_t = randf_range(8.0, 16.0)
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	get_tree().paused = false


func _overlay(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.size = DB.VIEW
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer_fx.add_child(r)
	return r


# ------------------------------------------------------------- helpers
func ships() -> Array:
	return get_tree().get_nodes_in_group("ships")


func creatures() -> Array:
	return get_tree().get_nodes_in_group("creatures")


func sailing_count() -> int:
	var n := 0
	for s in ships():
		if s.sailing():
			n += 1
	return n


func damage_mult() -> float:
	return float(DB.wick(RunState.wick).damage) * float(DB.color_info(beam.color).damage)


func spawn_ship(type: String) -> void:
	var s := Ship.new()
	s.add_to_group("ships")
	things.add_child(s)
	s.setup(self, DB.ships[type], lane)
	if DB.ships[type].special == "whaler":
		director.add_extra("drowned", 6.0)
		director.add_extra("crab" if RunState.rng.randf() < 0.5 else "drowned", 15.0)


func spawn_creature(id: String, side: float) -> void:
	var data: Resource = DB.creatures[id]
	if side == 0.0:
		side = director._pick_side()
	for i in int(data.pack):
		var c := Creature.new()
		c.add_to_group("creatures")
		things.add_child(c)
		# packs split across both shores so one sweep cannot hold them all
		var s := side if i % 2 == 0 else -side
		c.setup(self, data, s, i / 2)


func report_ship(ship: Node, outcome: String) -> void:
	results.append({"name": ship.ship_name, "type": ship.data.id, "outcome": outcome, "x": ship.position.x, "y": ship.position.y})
	if outcome == "saved" or outcome == "banished":
		saved_now += 1
	elif outcome == "lost":
		lost_now += 1


func lose_fuel(amount: float, at: Vector2, shake_it: bool) -> void:
	if ended:
		return
	RunState.fuel = maxf(0.0, RunState.fuel - amount)
	float_text(at, "−%d fuel" % int(round(amount)), UI.BAD)
	if shake_it:
		shake(0.2)


func door_blocked(_creature: Node) -> bool:
	if RunState.fit("iron_door") and not iron_used:
		iron_used = true
		return true
	return false


func door_hit(creature: Node) -> void:
	door_hits += 1
	shake(0.2)
	var chance := 0.5
	if creature != null:
		match creature.data.id:
			"tall": chance = 1.0
			"drowned": chance = 0.3
			"tentacle": chance = 0.5
			_: chance = 0.0
	if randf() < chance and RunState.cracks < int(DB.bal.max_cracks):
		RunState.cracks += 1
		float_text(DB.LAMP + Vector2(0, 150), "the tower cracks", UI.BAD)
		Sfx.play("crash", DB.TOWER_X, 0.4, 1.6)


func shake(duration: float) -> void:
	if MetaState.settings.get("shake", true):
		shake_t = maxf(shake_t, duration)


func flash_screen(amount: float) -> void:
	white.color.a = maxf(white.color.a, amount)


func float_text(at: Vector2, text: String, col: Color) -> void:
	floaters.append({"pos": at, "text": text, "col": col, "age": 0.0})


func ripple(at: Vector2, col: Color) -> void:
	ripples.append({"pos": at, "col": col, "age": 0.0})


func stain(at: Vector2) -> void:
	stains.append({"pos": at, "age": 0.0})


func announce(title: String, sub: String = "") -> void:
	banner = {"title": title, "sub": sub, "t": 4.5}


func lens_label() -> String:
	return beam.lens.display_name if beam.lens_id != "fresnel" else ""


func boss_beaten() -> void:
	if ended or ending != "":
		return
	boss_done = true
	ending = "dawn"
	end_t = 0.0
	Sfx.play("dawn")


# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		use_pad = false
	if event.is_action_pressed("pause") and ending == "":
		_toggle_pause()
		return
	if ended or ending != "" or get_tree().paused:
		return
	if event.is_action_pressed("color_next"):
		_cycle_color(1)
	elif event.is_action_pressed("color_prev"):
		_cycle_color(-1)
	for i in 3:
		if event.is_action_pressed("fit%d" % (i + 1)):
			use_slot(i)
	if MetaState.settings.get("toggle_hold", false):
		if event.is_action_pressed("focus"):
			focus = not focus
		if event.is_action_pressed("shutter"):
			shutter = not shutter


func _cycle_color(step: int) -> void:
	if color_cd > 0.0:
		Sfx.play("deny", -1.0, 0.4)
		return
	beam.color = posmod(beam.color + step, 3)
	RunState.color = beam.color
	color_cd = float(DB.bal.color_cooldown)
	Sfx.play("color", -1.0, 0.6)


func use_slot(i: int) -> void:
	if i >= slots.size():
		return
	var s: Dictionary = slots[i]
	match s.id:
		"foghorn":
			if int(s.uses) <= 0:
				Sfx.play("deny", -1.0, 0.4)
				return
			s.uses = int(s.uses) - 1
			Sfx.play("foghorn", DB.TOWER_X)
			for c in creatures():
				c.push_back()
			ripple(DB.LAMP, UI.TEXT)
		"harbor_bell":
			if int(s.uses) <= 0:
				Sfx.play("deny", -1.0, 0.4)
				return
			s.uses = int(s.uses) - 1
			Sfx.play("harbor_bell", DB.TOWER_X)
			for sh in ships():
				if sh.sailing():
					sh.hold = 5.0
			ripple(DB.LAMP, UI.GOLD)
		"second_wick":
			if int(s.uses) <= 0 and wick_window <= 0.0:
				Sfx.play("deny", -1.0, 0.4)
				return
			s.uses = 0
			wick_window = 2.0
			var old := RunState.wick
			RunState.wick = (old + 1) % 3
			director.rewick(old, RunState.wick)
			Sfx.play("relight", -1.0, 0.5)
			announce("Wick: " + DB.wick(RunState.wick).name)
		_:
			pass


func _toggle_pause() -> void:
	if pause_menu != null:
		pause_menu.queue_free()
		pause_menu = null
		get_tree().paused = false
		return
	get_tree().paused = true
	pause_menu = UI.root(layer_ui)
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	UI.shade(pause_menu, 0.7)
	var p := UI.panel(pause_menu, Rect2(660, 300, 600, 480))
	UI.label(p, "The watch is paused", Vector2(0, 36), 40, UI.GOLD, true, 600, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(p, "Aim: mouse or right stick     Focus: hold left button / RT\nShutter: hold right button, Space / LT\nLight colour: wheel, Q and E / bumpers     Fittings: 1 2 3 / X Y B",
		Vector2(30, 104), 20, UI.DIM, false, 540, HORIZONTAL_ALIGNMENT_CENTER)
	var b := UI.button(p, "Resume", Rect2(150, 220, 300, 64), _toggle_pause)
	UI.button(p, "Abandon the posting", Rect2(150, 304, 300, 64), _abandon, 24)
	var sc := Shortcut.new()
	sc.events = InputMap.action_get_events("pause")
	b.shortcut = sc
	b.grab_focus()


func _abandon() -> void:
	get_tree().paused = false
	pause_menu.queue_free()
	pause_menu = null
	RunState.fuel = 0.0
	_start_death()


# --------------------------------------------------------------- frame
func _process(delta: float) -> void:
	if ended:
		return
	_tick_fx(delta)
	if ending != "":
		_ending(delta)
		return
	time += delta
	hint_t += delta
	var bal: Resource = DB.bal
	# input state
	if not MetaState.settings.get("toggle_hold", false):
		focus = Input.is_action_pressed("focus")
		shutter = Input.is_action_pressed("shutter")
	var want := _aim()
	if autoplay:
		want = _bot(delta)
	# cracks: each one blinks the beam off for half a second every ten
	crack_off = false
	if RunState.cracks > 0 and time > 4.0:
		var period := float(bal.crack_interval) / RunState.cracks
		crack_off = fmod(time, period) < float(bal.crack_off_time)
	beam.focus = focus and not shutter
	beam.on = not shutter and not crack_off and not blackout
	dark_time = 0.0 if beam.on or crack_off else dark_time + delta
	# fuel is health, ammunition and the main expense at once
	if not shutter:
		var rate := float(DB.wick(RunState.wick).burn) * float(beam.lens.fuel_mult)
		if beam.focus:
			rate *= float(bal.focus_fuel_mult)
		if RunState.fit("whale_oil"):
			rate *= 0.8
		RunState.fuel -= rate * delta
		fuel_burned += rate * delta
	# brass shutter: releasing the shutter fires a stunning flash
	brass_cd = maxf(0.0, brass_cd - delta)
	if was_shutter and not shutter and RunState.fit("brass_shutter") and brass_cd <= 0.0:
		brass_cd = 8.0
		flash_screen(0.4)
		Sfx.play("flash", DB.TOWER_X)
		for c in creatures():
			if c.alive():
				c.stun = 1.5
	if was_shutter != shutter:
		Sfx.play("shutter", DB.TOWER_X, 0.5)
	was_shutter = shutter
	color_cd = maxf(0.0, color_cd - delta)
	wick_window = maxf(0.0, wick_window - delta)
	# things that change the beam itself
	var fogs: Array = []
	var moths := false
	var tall_here := false
	var sirens: Array = []
	for c in creatures():
		if c.state != "active":
			continue
		if c.is_fog():
			fogs.append({"pos": c.position, "r": float(c.data.radius)})
		elif c.behavior == "moth" and c.attached:
			moths = true
		elif c.behavior == "tall":
			tall_here = true
		elif c.behavior == "siren":
			sirens.append(c.position)
	beam.fogs = fogs
	beam.range_mult = 0.5 if moths else 1.0
	for s in ships():
		s.siren_near = false
		for sp in sirens:
			if s.position.distance_to(sp) < float(bal.siren_range):
				s.siren_near = true
	var speed := deg_to_rad(float(bal.turn_speed_deg))
	if RunState.fit("oiled_gears"):
		speed *= 1.5
	if RunState.tend:
		speed *= 1.0 + float(bal.tend_bonus)
	beam.step(delta, want, speed)
	# low fuel: the beam flickers, the edges close in, the music drops out
	var low := RunState.fuel < float(bal.low_fuel)
	var level := 1.0
	if low and MetaState.settings.get("flicker", true):
		flick_t -= delta
		if flick_t <= 0.0:
			flick_t = randf_range(0.04, 0.12)
			beam.level = randf_range(0.45, 1.0)
		level = beam.level
	else:
		beam.level = 1.0
	world.lamp_on = not shutter and not blackout
	world.lamp_level = level if not crack_off else 0.4
	world.lamp_col = beam.light_color()
	var k := clampf(RunState.fuel / float(bal.low_fuel), 0.0, 1.0)
	vig_mat.set_shader_parameter("radius", lerpf(0.78, 1.2, k) if low else 1.2)
	vig_mat.set_shader_parameter("strength", lerpf(0.9, 0.55, k) if low else 0.5)
	black.color.a = move_toward(black.color.a, 0.97 if blackout else 0.0, delta * 3.0)
	_weather(delta)
	_music(delta, low, tall_here)
	if world.show_cat:
		var ns: float = director.next_side(4.0)
		if ns != 0.0:
			world.cat_look = ns
	if wave_seen < 3 and time >= float(bal.wave_times[wave_seen]):
		wave_seen += 1
		if boss == null or boss.phase == 0:
			announce("Wave %d" % wave_seen, "")
	# endings
	if RunState.fuel <= 0.0:
		if MetaState.has("chapel") and not RunState.chapel_used:
			RunState.chapel_used = true
			RunState.fuel = float(bal.chapel_fuel)
			Sfx.play("relight")
			flash_screen(0.4)
			announce("The chapel bell rings", "The lamp relights, once.")
		else:
			RunState.fuel = 0.0
			_start_death()
	elif boss == null and time >= float(bal.night_length):
		ending = "dawn"
		end_t = 0.0
		Sfx.play("dawn")


func _aim() -> float:
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.4:
		use_pad = true
		pad_angle = stick.angle()
	var want := pad_angle
	if use_pad:
		beam.cursor_dist = 700.0
	else:
		var m := get_global_mouse_position()
		want = (m - DB.LAMP).angle()
		beam.cursor_dist = (m - DB.LAMP).length()
	if MetaState.settings.get("aim_assist", false):
		var best := deg_to_rad(9.0)
		var snapped_to := want
		for n in ships() + creatures():
			var p: Vector2
			if n.is_in_group("ships"):
				if not n.sailing():
					continue
				p = n.aim_point()
			else:
				if n.state != "active" or n.is_fog():
					continue
				p = n.target_point()
			var a := (p - DB.LAMP).angle()
			var off := absf(angle_difference(want, a))
			if off < best:
				best = off
				snapped_to = a
				if use_pad:
					beam.cursor_dist = (p - DB.LAMP).length()
		want = snapped_to
	return want


func _weather(delta: float) -> void:
	world.flash = maxf(0.0, world.flash - delta * 2.0)
	if weather != "storm":
		return
	lightning_t -= delta
	if lightning_t <= 0.0:
		lightning_t = randf_range(20.0, 30.0)
		world.flash = 1.0          # lights the whole screen for half a second
		Sfx.play("thunder", randf_range(300, 1600), 0.9)


func _music(delta: float, low: bool, tall_here: bool) -> void:
	tick_t -= delta
	if tick_t <= 0.0:
		# the lamp mechanism ticks in time, and slows as the fuel falls
		tick_t = 1.0 if not low else lerpf(2.4, 1.0, clampf(RunState.fuel / float(DB.bal.low_fuel), 0.0, 1.0))
		Sfx.play("tick", DB.TOWER_X, 0.3)
	if boss != null and boss.phase >= 1:
		return
	var mix := {"loop_sea": 0.5, "loop_drone": 0.45}
	if time >= float(DB.bal.wave_times[1]):
		mix["loop_pulse"] = 0.5
	if time >= float(DB.bal.wave_times[2]):
		mix["loop_strings"] = 0.4
	if low:
		mix = {"loop_sea": 0.35}
	if tall_here:
		mix = {}                 # silence, with the sea cut out: the Tall One is here
	Sfx.only(mix)


func _tick_fx(delta: float) -> void:
	if shake_t > 0.0:
		shake_t -= delta
		position = Vector2(randf_range(-4, 4), randf_range(-4, 4))
	else:
		position = Vector2.ZERO
	white.color.a = maxf(0.0, white.color.a - delta * 1.8)
	for f in floaters:
		f.age += delta
	for r in ripples:
		r.age += delta
	for s in stains:
		s.age += delta
	floaters = floaters.filter(func(f): return f.age < 1.8)
	ripples = ripples.filter(func(r): return r.age < 1.2)
	stains = stains.filter(func(s): return s.age < 9.0)
	if not banner.is_empty():
		banner.t -= delta
		if banner.t <= 0.0:
			banner = {}


func _start_death() -> void:
	if ending != "":
		return
	ending = "death"
	died = true
	end_t = 0.0
	beam.on = false
	beam.rebuild()
	beam.queue_redraw()
	Sfx.only({})
	Sfx.play("lamp_out")


func _ending(delta: float) -> void:
	end_t += delta
	if ending == "death":
		# fade to black from the edges inward, leaving only the lamp room window lit
		var k := clampf(end_t / 2.6, 0.0, 1.0)
		vig_mat.set_shader_parameter("center", Vector2(0.5, 0.5).lerp(Vector2(DB.LAMP.x / 1920.0, DB.LAMP.y / 1080.0), k))
		vig_mat.set_shader_parameter("radius", lerpf(1.2, 0.07, k * k))
		vig_mat.set_shader_parameter("softness", lerpf(0.75, 0.05, k))
		vig_mat.set_shader_parameter("strength", lerpf(0.6, 1.0, minf(1.0, k * 2.0)))
		world.lamp_on = end_t < 3.4
		world.lamp_level = 0.7
		if end_t >= 3.4:
			black.color.a = 1.0     # then that goes out
		if end_t >= 4.6:
			_finish()
	else:
		beam.level = maxf(0.0, 1.0 - end_t / 1.6)
		beam.queue_redraw()
		white.color = Color(0.85, 0.8, 0.78, clampf(end_t / 2.2, 0.0, 1.0) * 0.95)
		if end_t >= 2.4:
			_finish()


func _finish() -> void:
	ended = true
	for s in ships():
		if s.sailing() and not s.resolved and not s.is_ghost():
			report_ship(s, "saved")      # dawn brings in whoever is still afloat
	RunState.finish_night({"ships": results, "fuel_burned": fuel_burned, "door_hits": door_hits,
		"boss": boss_done, "died": died})
	finished.emit()


# ------------------------------------------------------------- drawing
func _paint_stains(ci: CanvasItem) -> void:
	for s in stains:
		var age: float = s.age
		ci.draw_set_transform(s.pos, 0.0, Vector2(1.0, 0.3))
		Art.glow(ci, Vector2.ZERO, 24.0 + age * 5.0, Color(0.32, 0.05, 0.1, 0.42 * (1.0 - age / 9.0)))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint_fx(ci: CanvasItem) -> void:
	for r in ripples:
		var k: float = r.age / 1.2
		ci.draw_arc(r.pos, 14.0 + k * 60.0, 0, TAU, 28, Color(r.col, 0.8 * (1.0 - k)), 3.0)
	var font := UI.sans_bold()
	for f in floaters:
		var k: float = f.age / 1.8
		var p: Vector2 = f.pos + Vector2(0, -30.0 - k * 46.0)
		var w := font.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		ci.draw_string(font, p + Vector2(-w * 0.5 + 2, 2), f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0, 0, 0, 0.6 * (1.0 - k)))
		ci.draw_string(font, p + Vector2(-w * 0.5, 0), f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(f.col, 1.0 - k * k))
	if world.show_cat and director.next_side(4.0) != 0.0:
		var cp := Vector2(1046, DB.island_y(1046) - 40.0)
		ci.draw_string(font, cp, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Art.EYES)


# ------------------------------------------------------------ autoplay
## A simple keeper used by the automated playtest (`-- --autoplay`).
func _bot(delta: float) -> float:
	shutter = false
	focus = false
	for c in creatures():
		if c.behavior == "moth" and c.attached and bot_flick <= -1.0:
			bot_flick = 0.25
	bot_flick -= delta
	if bot_flick > 0.0:
		shutter = true
	if boss != null and boss.phase >= 2 and boss.vulnerable():
		focus = true
		return (boss.pupil_pos() - DB.LAMP).angle()
	# Work on whatever has the least slack: seconds left before it is too
	# late, minus the seconds of beam it still needs.
	var best := 1e9
	var pick: Node = null
	var target := DB.LAMP + Vector2(500, 380)
	var dps := float(DB.bal.burn_damage) * damage_mult() * float(beam.lens.damage_mult)
	var turn := deg_to_rad(float(DB.bal.turn_speed_deg))
	for c in creatures():
		if not c.alive():
			continue
		var p: Vector2 = c.target_point()
		var need: float = float(c.nerve) / maxf(dps, 0.1) + absf(angle_difference(beam.angle, (p - DB.LAMP).angle())) / turn + 0.4
		var slack := 99.0
		var wait_t: float = c.timer if c.state == "surfacing" else 0.0
		match c.behavior:
			"walker": slack = wait_t + absf(c.path_x - c.goal_x) / (float(c.data.speed) * c.pace) - need
			"gull": slack = wait_t + (0.0 if c.dive else c.hover) + c.position.distance_to(DB.LAMP) / float(c.data.speed) - need
			"tentacle": slack = wait_t + (1.0 - c.grown) * 7.0 - need
			"hullbreaker": slack = (0.5 if c.latched else 4.0)
			"siren": slack = 7.0
			"moth": slack = 1.0 if c.scatter > 0.0 else 99.0
			"tall": slack = maxf(absf(c.path_x - c.goal_x) / float(c.data.speed) - 4.0, 0.0) + 2.5
			"fog": slack = 9.0
		if c.state == "surfacing" and c.behavior != "walker":
			slack += 2.0
		if c == bot_target:
			slack -= 1.5         # stay on a target rather than letting its Nerve grow back
		if slack < best:
			best = slack
			target = p
			pick = c
	for s in ships():
		if not s.sailing():
			continue
		var p: Vector2 = s.aim_point()
		var swing := absf(angle_difference(beam.angle, (p - DB.LAMP).angle())) / turn
		var slack := 99.0
		var guide: float = maxf(float(DB.color_info(beam.color).guide) * float(beam.lens.guide_mult), 0.05)
		if s.is_ghost():
			slack = (s.length - s.progress) / s.speed - (3.0 - s.ghost_hold) - swing - 1.5
		else:
			var next_reef := 1e9
			for r in s.reefs:
				var start: float = float(r) * s.length - s.zone_half
				var finish: float = float(r) * s.length + s.zone_half
				if s.progress < finish:
					next_reef = minf(next_reef, maxf(start - s.progress, 0.0))
			var until_reef: float = next_reef / s.speed
			var fill: float = maxf(0.0, 100.0 - s.bearing) / (float(DB.bal.bearing_gain) * guide)
			if next_reef >= 1e8:
				slack = 99.0
			elif s.data.special == "smuggler":
				if s.smuggle_lit < 2.75 and s.bearing < 56.0 and until_reef < 0.2:
					slack = -1.0
			elif s.in_reef:
				slack = (s.bearing - 62.0) / float(DB.bal.bearing_loss) - swing
			else:
				slack = until_reef - fill - swing - 0.6
		if s == bot_target:
			slack -= 0.8
		if slack < best:
			best = slack
			target = p
			pick = s
	bot_target = pick
	var a := (target - DB.LAMP).angle()
	if boss != null and boss.phase == 1:
		a += sin(time * 2.4) * 0.22        # never let the beam rest under the Gaze
	beam.cursor_dist = (target - DB.LAMP).length()
	return a
