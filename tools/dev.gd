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
		"boss": await _boss_log()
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
	_start(7, {"fuel": 100})
	main.goto("night")
	night = main.current
	Engine.time_scale = 8.0
	await wait(8.2)
	Engine.time_scale = 1.0
	RunState.fuel = 100.0
	night.beam.angle = 1.0
	await wait(2.6)
	await shot("09_boss_gaze")
	night.boss._set_phase(2)
	await wait(3.0)
	await shot("10_boss_dark")
	await wait(4.0)
	await shot("10_boss_blink")
	night.boss.hits = 3
	night.boss._set_phase(3)
	RunState.fuel = 100.0
	Engine.time_scale = 8.0
	await wait(1.6)
	Engine.time_scale = 1.0
	RunState.fuel = 100.0
	await wait(0.3)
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
	Sfx.enabled = false
	var runs := 1
	var buy := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = int(a.trim_prefix("--runs="))
		if a == "--nobuy":
			buy = false
	var wins := 0
	var reached: Array = []
	for r in runs:
		RunState.start_run("standard", 0, "fresnel", "")
		var guard := 0
		while guard < 40:
			guard += 1
			_bot_day(buy)
			main.goto("night")
			await main.current.finished
			var ln: Dictionary = RunState.last_night
			print("  night %d %s: saved %d lost %d burned %.0f door %d fuel %.0f coin %d cracks %d fit %s" % [int(ln.night), RunState.forecast().weather if not RunState.over else "", int(ln.saved), int(ln.lost),
				float(ln.fuel_burned), int(ln.door_hits), RunState.fuel, RunState.coin, RunState.cracks, str(RunState.equipped())])
			if RunState.over:
				break
		if RunState.won:
			wins += 1
		reached.append(int(RunState.last_night.night))
		print("run %d over. won=%s nights=%d saved=%d glass=%d" % [r + 1, str(RunState.won), int(RunState.stats.nights), int(RunState.stats.saved), int(RunState.stats.glass)])
	print("SUMMARY wins %d / %d   last night reached %s" % [wins, runs, str(reached)])
	get_tree().quit()


## A plain, sensible day: fix cracks, top up oil, buy what is affordable.
func _bot_day(buy: bool) -> void:
	RunState.wick = 1
	RunState.lane = "east"
	while RunState.ap > 0 and RunState.cracks > 0:
		RunState.act_repair()
	while RunState.ap > 0 and RunState.open_wrecks().size() > 0:
		RunState.act_salvage()
	var need := 75.0 if not RunState.is_boss_night() else 100.0
	while RunState.ap > 0 and RunState.fuel < RunState.tank() - 10.0:
		RunState.act_kelp()
	if RunState.ap > 0:
		RunState.act_tend()
	if RunState.fuel < need:
		RunState.buy_oil(int(ceil(need - RunState.fuel)))
	if buy:
		var offers: Array = RunState.shop.fittings
		for i in offers.size():
			if RunState.equipped().size() < 3 and RunState.coin - int(offers[i].price) >= 30:
				RunState.buy_fitting(i)
	RunState.buy_oil(100)


func _boss_log() -> void:
	Sfx.enabled = false
	_start(7, {"fuel": 100})
	main.goto("night")
	var night: Node = main.current
	night.autoplay = true
	while is_instance_valid(night) and not night.ended:
		await wait(10.0)
		if not is_instance_valid(night):
			break
		print("t=%3.0f phase %d blink %s hits %d fuel %.0f door %d creatures %d" % [night.time, night.boss.phase, night.boss.blink, night.boss.hits, RunState.fuel, night.door_hits, night.creatures().size()])
	print("won=", RunState.won)
	get_tree().quit()
