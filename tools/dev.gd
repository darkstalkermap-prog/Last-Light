extends Node
## Development harness, never used in normal play. Run with for example:
##   godot --path . -- --dev=shots      (walks every screen and saves PNGs)
##   godot --path . --headless -- --dev=run --autoplay   (plays a whole run)

var main: Node
var scenario := ""
var out_dir := "user://shots"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	call_deferred("_run")


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("shot ", name)


func _run() -> void:
	MetaState.set_script_save_disabled()
	match scenario:
		"night": await _night()
		"shots": await _shots()
		"run": await _full_run()
		_: main.goto("title")


func _start(night_no: int, opts: Dictionary = {}) -> void:
	RunState.start_run(opts.get("mode", "standard"), 0, opts.get("lens", "fresnel"), "")
	RunState.night = night_no
	RunState.coin = int(opts.get("coin", 140))
	RunState.fuel = float(opts.get("fuel", 80))
	for f in opts.get("fittings", []):
		RunState.add_fitting(f, false)
	RunState.wick = int(opts.get("wick", 1))
	RunState.lane = opts.get("lane", "east")
	RunState.begin_day()
	if opts.has("weather"):
		RunState.forecasts[0].weather = opts.weather


func _night() -> void:
	var n := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = int(a.trim_prefix("--n="))
	_start(n)
	main.goto("night")
	for i in 6:
		await wait(4.0)
		await shot("night_%d" % i)
	get_tree().quit()


func _shots() -> void:
	Sfx.enabled = false
	main.goto("title")
	await wait(1.5)
	await shot("01_title")
	main.goto("setup")
	await wait(0.6)
	await shot("02_setup")
	# a day with a wreck, mail and a few things owned
	_start(3, {"coin": 185, "fuel": 34, "fittings": ["oiled_gears", "cat"]})
	RunState.wrecks = [{"name": "Grey Petrel", "type": "cog", "x": 1700.0, "y": 772.0, "salvaged": false}]
	RunState.mail = 1
	RunState.cracks = 1
	RunState.begin_day()
	main.goto("day")
	await wait(0.6)
	await shot("03_day")
	main.goto("dusk")
	await wait(0.6)
	await shot("04_dusk")
	# a night with a bit of everything on screen
	_start(4, {"fuel": 100, "fittings": ["foghorn", "harbor_bell", "brass_shutter"], "wick": 1})
	main.goto("night")
	var night: Node = main.current
	night.autoplay = true
	await wait(1.0)
	night.spawn_ship("cog")
	night.spawn_creature("drowned", -1.0)
	night.spawn_creature("crab", -1.0)
	Engine.time_scale = 6.0
	await wait(9.0)
	Engine.time_scale = 1.0
	night.spawn_ship("steamer")
	night.spawn_creature("gull", 1.0)
	await wait(0.3)
	await shot("05_night")
	Engine.time_scale = 6.0
	night.spawn_creature("siren", 1.0)
	night.spawn_creature("fog", 1.0)
	night.spawn_creature("hullbreaker", 1.0)
	night.spawn_creature("tall", -1.0)
	night.spawn_ship("whaler")
	RunState.fuel = 90.0
	await wait(14.0)
	RunState.fuel = 62.0
	Engine.time_scale = 1.0
	await wait(0.3)
	await shot("06_night_busy")
	night.autoplay = false
	night.beam.angle = 2.2
	await wait(0.2)
	await shot("07_night_dark_side")
	# every ship and creature, lit, as a contact sheet
	main.goto("title")
	await wait(0.3)
	var sheet: Node2D = load("res://tools/sheet.gd").new()
	main.current.add_child(sheet)
	await wait(0.4)
	await shot("08_sheet")
	sheet.queue_free()
	# boss
	_start(7, {"fuel": 90})
	main.goto("night")
	night = main.current
	Engine.time_scale = 8.0
	await wait(40.0)
	RunState.fuel = 100.0
	await wait(32.0)
	Engine.time_scale = 1.0
	await wait(0.3)
	await shot("09_boss_gaze")
	Engine.time_scale = 8.0
	night.boss.phase_t = 44.0
	RunState.fuel = 100.0
	await wait(9.0)
	Engine.time_scale = 1.0
	await wait(0.2)
	await shot("10_boss_blink")
	night.boss.hits = 3
	night.boss._set_phase(3)
	RunState.fuel = 100.0
	Engine.time_scale = 8.0
	await wait(8.0)
	Engine.time_scale = 1.0
	await wait(0.2)
	await shot("11_boss_rise")
	RunState.fuel = 0.4
	await wait(2.2)
	await shot("12_lamp_out")
	await wait(4.0)
	await shot("13_run_over")
	# dawn after an ordinary night
	_start(2, {"fuel": 50})
	RunState.finish_night({"ships": [
		{"name": "Maren Gull", "type": "cog", "outcome": "saved", "x": 0, "y": 0},
		{"name": "Patient Anne", "type": "skiff", "outcome": "saved", "x": 0, "y": 0},
		{"name": "North Star", "type": "mail", "outcome": "saved", "x": 0, "y": 0},
		{"name": "Old Heron", "type": "whaler", "outcome": "lost", "x": 1700, "y": 760},
	], "fuel_burned": 47.0, "door_hits": 1, "boss": false, "died": false})
	main.goto("dawn")
	await wait(0.6)
	await shot("14_dawn")
	MetaState.sea_glass = 400
	for b in ["dock", "kelp_garden", "workshop", "bell_tower", "lens_cabinet", "boathouse", "signal_mast", "chapel", "library"]:
		MetaState.buildings[b] = true
	MetaState.buildings.erase("chapel")
	main.goto("island")
	await wait(0.6)
	await shot("15_island")
	MetaState.seen_creatures = ["drowned", "crab", "gull", "siren", "tall"]
	MetaState.seen_ships = ["cog", "skiff", "steamer"]
	main.goto("logbook")
	await wait(0.5)
	await shot("16_logbook")
	main.current._tab("creatures")
	await wait(0.5)
	await shot("17_bestiary")
	main.goto("settings")
	await wait(0.5)
	await shot("18_settings")
	MetaState.wins = 1
	MetaState.max_tide = 3
	main.goto("setup")
	await wait(0.5)
	await shot("19_setup_unlocked")
	get_tree().quit()


func _full_run() -> void:
	Engine.time_scale = 8.0
	Sfx.enabled = false
	_start(1)
	var guard := 0
	while guard < 40:
		guard += 1
		main.goto("night")
		await main.current.finished
		var ln: Dictionary = RunState.last_night
		print("night %d: saved %d lost %d fuel left %.0f coin %d died %s boss %s" % [int(ln.night), int(ln.saved), int(ln.lost), RunState.fuel, RunState.coin, str(ln.died), str(ln.boss)])
		if RunState.over:
			break
		RunState.begin_day()
		RunState.buy_oil(100)
		while RunState.ap > 0 and RunState.act_kelp():
			pass
	print("run over. won=", RunState.won, " glass=", RunState.stats.glass)
	get_tree().quit()
