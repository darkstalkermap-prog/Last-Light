extends Node2D
## Day: untimed. Spend three action points on island jobs, buy fuel and
## upgrades from the supply boat, arrange the lamp room, then wait for dusk.

const World := preload("res://scripts/world.gd")
const Painter := preload("res://scripts/painter.gd")
const Icon := preload("res://scripts/icon.gd")
const Art := preload("res://scripts/art.gd")
const UI := preload("res://scripts/ui.gd")

var main: Node
var world: Node2D
var root: Control
var message := ""
var letter := {}
var t := 0.0
var focus_key := ""


func _ready() -> void:
	world = World.new()
	world.mode = "day"
	world.show_keeper = true
	world.supply_boat = true
	world.show_cat = RunState.has_fitting("cat")
	add_child(world)
	var wp := Painter.new()
	wp.paint = _paint_wrecks
	wp.z_index = 9
	add_child(wp)
	var layer := CanvasLayer.new()
	add_child(layer)
	root = UI.root(layer)
	Sfx.only({"loop_day_wind": 0.5, "music_day": 0.5})
	if RunState.night == 1 and RunState.stats.get("nights", 0) == 0:
		message = "First day on the Rock. Press kelp oil, tend the lamp, and wait for dusk."
	_build()


func _process(delta: float) -> void:
	t += delta


func _paint_wrecks(ci: CanvasItem) -> void:
	for w in RunState.wrecks:
		var p := Vector2(float(w.x), float(w.y))
		Art.begin(ci, p)
		Art.wreck(ci, 1.0)
		Art.end(ci)
		if not w.salvaged:
			var bob := sin(t * 3.0) * 5.0
			var top := p + Vector2(0, -150 + bob)
			Art.poly(ci, [top + Vector2(-16, 0), top + Vector2(16, 0), top + Vector2(0, 20)], UI.GOLD)
			var font := UI.sans_bold()
			var width := font.get_string_size("SALVAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			ci.draw_string(font, top + Vector2(-width * 0.5, -10), "SALVAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)


func _row(parent: Control, rect: Rect2, key: String, title: String, sub: String, right: String, cb: Callable, enabled: bool, icon_id: String = "", chosen: bool = false) -> Button:
	var b := UI.button(parent, "", rect, cb, 20, false)
	b.disabled = not enabled
	b.set_meta("key", key)
	if chosen:
		UI.mark(b, true)
	var x := 16.0
	var dim := 1.0 if enabled else 0.4
	if icon_id != "":
		var ic := Icon.new()
		ic.icon_id = icon_id
		ic.color = Color(UI.GOLD, dim)
		ic.position = Vector2(10, (rect.size.y - 40.0) * 0.5)
		ic.size = Vector2(40, 40)
		b.add_child(ic)
		x = 62.0
	UI.label(b, title, Vector2(x, 7 if sub != "" else (rect.size.y - 30.0) * 0.5), 22, Color(UI.TEXT, dim))
	if sub != "":
		UI.label(b, sub, Vector2(x, 35), 16, Color(UI.TEXT, 0.6 * dim))
	if right != "":
		UI.label(b, right, Vector2(rect.size.x - 166, (rect.size.y - 28.0) * 0.5), 21, Color(UI.GOLD, dim), false, 150, HORIZONTAL_ALIGNMENT_RIGHT)
	if key == focus_key and enabled:
		b.call_deferred("grab_focus")
	return b


func _act(key: String, arg) -> void:
	focus_key = key
	match key:
		"salvage":
			message = RunState.act_salvage()
			Sfx.play("coin")
		"repair":
			RunState.act_repair()
			message = "You mortar a crack shut."
			Sfx.play("knock")
		"kelp":
			RunState.act_kelp()
			message = "The press gives %d units of green, stinking oil." % int(RunState.kelp_amount())
			Sfx.play("glug", -1.0, 0.6)
		"tend":
			RunState.act_tend()
			message = "You clean the lens and grease the turning gear."
			Sfx.play("click")
		"mail":
			letter = RunState.act_mail()
			message = "A letter for the logbook. The boat will reshuffle its stock once for free."
			Sfx.play("page")
		"close_letter":
			letter = {}
			focus_key = "mail"
		"lens":
			RunState.lens = arg
			focus_key = "lens_" + str(arg)
			Sfx.play("click")
		"sell_lens":
			RunState.sell_lens(arg)
			focus_key = ""
			Sfx.play("coin")
		"fit":
			RunState.toggle_fitting(arg)
			focus_key = "fit_%d" % arg
			Sfx.play("click")
		"sell_fit":
			RunState.sell_fitting(arg)
			focus_key = ""
			Sfx.play("coin")
		"oil10":
			_bought(RunState.buy_oil(10) > 0)
		"oilfill":
			_bought(RunState.buy_oil(999) > 0)
		"buyfit":
			focus_key = "buyfit_%d" % arg
			_bought(RunState.buy_fitting(arg))
		"buylens":
			_bought(RunState.buy_lens())
		"reroll":
			_bought(RunState.reroll())
	call_deferred("_build")


func _build() -> void:
	UI.clear(root)
	var bal: Resource = DB.bal
	# top bar, laid out like the night HUD
	var fp := UI.panel(root, Rect2(30, 28, 440, 74))
	UI.label(fp, "FUEL", Vector2(24, 20), 22, UI.GOLD)
	var tube := Icon.new()
	tube.position = Vector2(98, 20)
	tube.size = Vector2(250, 34)
	tube.paint = _paint_tube
	fp.add_child(tube)
	UI.label(fp, "%d / %d" % [int(ceil(RunState.fuel)), int(RunState.tank())], Vector2(350, 21), 22, UI.TEXT, false, 84, HORIZONTAL_ALIGNMENT_RIGHT)
	var cp := UI.panel(root, Rect2(745, 28, 430, 74))
	UI.label(cp, "DAY %d  ·  WICK ROCK" % RunState.night, Vector2(0, 20), 26, UI.TEXT, true, 430, HORIZONTAL_ALIGNMENT_CENTER)
	var mp := UI.panel(root, Rect2(1450, 28, 440, 74))
	var coin := Icon.new()
	coin.icon_id = "coin"
	coin.position = Vector2(20, 18)
	coin.size = Vector2(38, 38)
	mp.add_child(coin)
	UI.label(mp, str(RunState.coin), Vector2(68, 16), 30)
	UI.label(mp, "Sea glass %d" % MetaState.sea_glass, Vector2(220, 22), 20, UI.DIM, false, 200, HORIZONTAL_ALIGNMENT_RIGHT)

	# ---- today's jobs
	var open: Array = RunState.open_wrecks()
	var tp := UI.panel(root, Rect2(30, 124, 540, 392))
	UI.label(tp, "TODAY", Vector2(26, 16), 28, UI.GOLD, true)
	var total := int(bal.action_points) - (1 if RunState.tide_on("short_days") else 0)
	for i in total:
		var pip := Icon.new()
		pip.position = Vector2(540 - 44 - (total - 1 - i) * 30, 22)
		pip.size = Vector2(24, 24)
		pip.icon_id = "coin"
		pip.color = UI.GOLD if i < RunState.ap else Color(UI.TEXT, 0.2)
		tp.add_child(pip)
	UI.rule(tp, Vector2(26, 60), 488)
	var can := RunState.ap > 0
	var y := 72.0
	var salvage_note := "10–30 coin" if not RunState.fit("salvage_hook") else "20–60 coin + fitting"
	if MetaState.has("boathouse") and open.size() > 1:
		salvage_note += ", two wrecks"
	_row(tp, Rect2(20, y, 500, 58), "salvage", "Salvage a wreck", "%d on the reef" % open.size() if open.size() > 0 else "No wrecks from last night", salvage_note,
		_act.bind("salvage", 0), can and open.size() > 0)
	y += 62.0
	_row(tp, Rect2(20, y, 500, 58), "repair", "Repair the tower", "Each Crack blinks the beam off" if RunState.cracks > 0 else "The stone is sound", "fix 1 crack",
		_act.bind("repair", 0), can and RunState.cracks > 0)
	y += 62.0
	_row(tp, Rect2(20, y, 500, 58), "kelp", "Press kelp oil", "Free fuel, slowly", "+%d fuel" % int(RunState.kelp_amount()),
		_act.bind("kelp", 0), can and RunState.fuel < RunState.tank())
	y += 62.0
	_row(tp, Rect2(20, y, 500, 58), "tend", "Tend the lamp", "Tonight only" if not RunState.tend else "Done: the gears run sweet tonight", "turn +25%",
		_act.bind("tend", 0), can and not RunState.tend)
	y += 62.0
	_row(tp, Rect2(20, y, 500, 58), "mail", "Read the mail", "A packet came in last night" if RunState.mail > 0 else "No mail today", "free",
		_act.bind("mail", 0), RunState.mail > 0)

	# ---- the lamp room: one lens, up to three fittings
	var lp := UI.panel(root, Rect2(30, 534, 540, 430))
	UI.label(lp, "LAMP ROOM", Vector2(26, 14), 28, UI.GOLD, true)
	UI.label(lp, "1 lens, up to 3 fittings", Vector2(290, 22), 18, UI.DIM, false, 224, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.rule(lp, Vector2(26, 58), 488)
	y = 68.0
	for id in RunState.lenses:
		var l: Resource = DB.lenses[id]
		var on: bool = RunState.lens == id
		_row(lp, Rect2(20, y, 388 if RunState.lenses.size() > 1 and not on and id != "fresnel" else 500, 46), "lens_" + id, l.display_name, "", "fitted" if on else "fit",
			_act.bind("lens", id), not on, "lens", on)
		if RunState.lenses.size() > 1 and not on and id != "fresnel":
			UI.button(lp, "sell %d" % int(l.price * float(bal.sell_fraction)), Rect2(414, y, 106, 46),
				_act.bind("sell_lens", id), 17, false)
		y += 50.0
	if RunState.fittings.is_empty():
		UI.label(lp, "No fittings yet. The supply boat sells them.", Vector2(26, y + 8), 19, UI.DIM)
	for i in RunState.fittings.size():
		if y > 372.0:
			UI.label(lp, "…and %d more stowed" % (RunState.fittings.size() - i), Vector2(26, y + 6), 18, UI.DIM)
			break
		var f: Dictionary = RunState.fittings[i]
		var fd: Resource = DB.fittings[f.id]
		var can_toggle: bool = f.on or RunState.equipped().size() < 3
		_row(lp, Rect2(20, y, 388 if not f.blessed else 500, 46), "fit_%d" % i, fd.display_name + ("  ✚" if f.blessed else ""), "", "fitted" if f.on else "stowed",
			_act.bind("fit", i), can_toggle, f.id, f.on)
		if not f.blessed:
			UI.button(lp, "sell %d" % RunState.sell_value_fitting(i), Rect2(414, y, 106, 46),
				_act.bind("sell_fit", i), 17, false)
		y += 50.0

	# ---- the supply boat
	var sp := UI.panel(root, Rect2(1320, 124, 570, 760))
	UI.label(sp, "SUPPLY BOAT", Vector2(26, 16), 28, UI.GOLD, true)
	UI.rule(sp, Vector2(26, 60), 518)
	y = 74.0
	var price := RunState.oil_price()
	var room := int(floor(RunState.tank() - RunState.fuel + 0.001))
	_row(sp, Rect2(20, y, 262, 66), "oil10", "Lamp oil ×10", "", str(10 * price),
		_act.bind("oil10", 0), room > 0 and RunState.coin >= price, "oil")
	_row(sp, Rect2(288, y, 262, 66), "oilfill", "Fill the tank", "", str(mini(room, RunState.coin / price) * price),
		_act.bind("oilfill", 0), room > 0 and RunState.coin >= price, "oil")
	y += 76.0
	var offers: Array = RunState.shop.fittings
	for i in offers.size():
		var o: Dictionary = offers[i]
		var fd: Resource = DB.fittings[o.id]
		_row(sp, Rect2(20, y, 530, 70), "buyfit_%d" % i, fd.display_name, fd.short if not o.sold else "Sold", "" if o.sold else str(int(o.price)),
			_act.bind("buyfit", i), not o.sold and RunState.coin >= int(o.price), o.id)
		y += 76.0
	var lo: Dictionary = RunState.shop.lens
	if not lo.is_empty():
		var ld: Resource = DB.lenses[lo.id]
		_row(sp, Rect2(20, y, 530, 70), "buylens", ld.display_name, ld.short if not lo.sold else "Sold", "" if lo.sold else str(int(lo.price)),
			_act.bind("buylens", 0), not lo.sold and RunState.coin >= int(lo.price), "lens")
		y += 76.0
	elif RunState.night < int(bal.lens_shop_from_day):
		UI.label(sp, "The boat carries lenses from Day %d." % int(bal.lens_shop_from_day), Vector2(30, y + 8), 18, UI.DIM)
		y += 44.0
	var rc := RunState.reroll_cost()
	_row(sp, Rect2(20, y, 530, 62), "reroll", "Reroll stock", "", "free" if rc == 0 else str(rc),
		_act.bind("reroll", 0), RunState.coin >= rc, "reroll")
	y += 72.0
	UI.label(sp, "Sells back at half price. A fitting marked ✚ is a blessing and cannot be sold.", Vector2(28, y), 17, UI.DIM, false, 514)

	# ---- status and the way on
	var st := UI.panel(root, Rect2(30, 982, 540, 70), false)
	UI.label(st, "Tower: %s" % ("sound" if RunState.cracks == 0 else "%d crack%s" % [RunState.cracks, "" if RunState.cracks == 1 else "s"]), Vector2(24, 18), 22)
	UI.label(st, "Harbor trust: %d ships" % RunState.harbor_trust(), Vector2(250, 18), 22, UI.TEXT, false, 266, HORIZONTAL_ALIGNMENT_RIGHT)
	if RunState.fuel <= 0.0 and RunState.ap <= 0 and RunState.coin < RunState.oil_price():
		RunState.fuel = 5.0
		message = "You scrape five units of oil from the lamp's own reservoir."
		call_deferred("_build")
	var ready := RunState.fuel > 0.0
	var go := UI.button(root, "WAIT FOR DUSK", Rect2(1320, 904, 570, 118), func(): main.goto("dusk"), 36)
	go.disabled = not ready
	if focus_key == "":
		go.call_deferred("grab_focus")
	if not ready:
		message = "The tank is dry. Buy or press oil before dusk."
	if message != "":
		var mp2 := UI.panel(root, Rect2(600, 982, 690, 70), false)
		UI.label(mp2, message, Vector2(20, 8), 19, UI.TEXT, false, 650, HORIZONTAL_ALIGNMENT_CENTER)
	if not letter.is_empty():
		_show_letter()


func _bought(ok: bool) -> void:
	Sfx.play("buy" if ok else "deny", -1.0, 0.7)
	message = ""


func _paint_tube(ci: CanvasItem) -> void:
	var r := Rect2(Vector2.ZERO, Vector2(250, 34))
	ci.draw_style_box(UI.box(Color(0.02, 0.03, 0.06, 0.9), UI.GOLD, 2, 16), r)
	var frac := clampf(RunState.fuel / RunState.tank(), 0.0, 1.0)
	if frac > 0.01:
		ci.draw_style_box(UI.box(Art.WARM, Art.WARM, 0, 13), Rect2(Vector2(4, 4), Vector2(242.0 * frac, 26)))
	for i in range(1, 4):
		ci.draw_line(Vector2(250.0 * i / 4.0, 4), Vector2(250.0 * i / 4.0, 30), Color(0.02, 0.03, 0.06, 0.6), 2.0)


func _show_letter() -> void:
	var shade := UI.shade(root, 0.72)
	var p := UI.panel(shade, Rect2(510, 170, 900, 740))
	p.add_theme_stylebox_override("panel", UI.box(Color("#E9E2CF"), Color("#8A7A52"), 3, 4))
	UI.label(p, letter.title, Vector2(60, 46), 34, Color("#2A2418"), true, 780)
	UI.label(p, letter.text, Vector2(60, 120), 24, Color("#2A2418"), false, 780)
	var b := UI.button(p, "Put it in the logbook", Rect2(280, 640, 340, 64), _act.bind("close_letter", 0), 24)
	b.call_deferred("grab_focus")
