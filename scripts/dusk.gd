extends Node2D
## Dusk: read the forecast, then set the wick, the light colour and the lane.
## These choices lock when night falls.

const World := preload("res://scripts/world.gd")
const Icon := preload("res://scripts/icon.gd")
const Art := preload("res://scripts/art.gd")
const UI := preload("res://scripts/ui.gd")

var main: Node
var root: Control
var focus_key := "go"


func _ready() -> void:
	var world := World.new()
	world.mode = "dusk"
	world.show_cat = RunState.has_fitting("cat")
	add_child(world)
	var layer := CanvasLayer.new()
	add_child(layer)
	root = UI.root(layer)
	Sfx.only({"loop_sea": 0.35, "music_dusk": 0.5})
	_build()


func _pair(parent: Control, y: float, key: String, value: String, value_w: float = 340.0) -> void:
	UI.label(parent, key, Vector2(28, y), 23, UI.DIM)
	UI.label(parent, value, Vector2(200, y), 23, UI.TEXT, false, value_w)


func _build() -> void:
	UI.clear(root)
	var fc: Dictionary = RunState.forecast()
	var info: Dictionary = RunState.night_info()
	# ---- forecast card
	var two := RunState.forecasts.size() > 1
	var fp := UI.panel(root, Rect2(44, 44, 580, 400 + (58 if two else 0)))
	UI.label(fp, "TONIGHT'S FORECAST", Vector2(28, 20), 28, UI.GOLD, true)
	UI.rule(fp, Vector2(28, 66), 524)
	var y := 82.0
	_pair(fp, y, "Night", "%d  ·  %s" % [RunState.night, info.name])
	y += 44.0
	_pair(fp, y, "Weather", String(fc.weather).capitalize())
	y += 44.0
	var ship_text := RunState.describe_ships(RunState.ship_list())
	if int(fc.ghosts) > 0:
		ship_text += ", and something unlit"
	if fc.boss:
		ship_text += ". None after the first minute"
	_pair(fp, y, "Ships", ship_text)
	y += 88.0
	var certain: String = DB.creatures[fc.certain].plural
	if fc.boss:
		certain = "The Eye Below"
	_pair(fp, y, "Certain", certain)
	y += 44.0
	_pair(fp, y, "Harbor trust", "%d ships" % RunState.harbor_trust())
	y += 44.0
	UI.label(fp, "New tonight: " + String(info.new), Vector2(28, y), 17, UI.DIM, false, 524)
	if two:
		for i in 2:
			var b := UI.button(fp, "Forecast %s" % ["A", "B"][i], Rect2(28 + i * 268, 388, 256, 50), _choose.bind("forecast", i), 20)
			UI.mark(b, RunState.forecast_pick == i)
	# ---- lane
	var ly := 466.0 + (58.0 if two else 0.0)
	var lp := UI.panel(root, Rect2(44, ly, 580, 132))
	UI.label(lp, "LANE", Vector2(28, 32), 22, UI.GOLD)
	var lanes := [["east", "EAST"], ["west", "WEST"]]
	for i in 2:
		var b := UI.button(lp, lanes[i][1], Rect2(128 + i * 216, 18, 204, 54), _choose.bind("lane", lanes[i][0]), 22, false)
		UI.mark(b, RunState.lane == lanes[i][0])
		_keep_focus(b, "lane_" + lanes[i][0])
	var lane_note := "More ships, more reefs." if RunState.lane == "east" else "Fewer ships, shorter reefs. Deeper water: more comes out of it."
	UI.label(lp, lane_note, Vector2(128, 86), 18, UI.DIM)
	# ---- tide charts
	if RunState.fit("tide_charts"):
		var waves: Array = RunState.waves_for()
		var tp := UI.panel(root, Rect2(650, 44, 520, 250), false)
		UI.label(tp, "TIDE CHARTS", Vector2(24, 16), 22, UI.GOLD, true)
		var names := ["0:30", "1:30", "2:20", "Between"]
		for i in 4:
			UI.label(tp, names[i], Vector2(24, 56 + i * 46), 19, UI.DIM)
			UI.label(tp, _wave_text(waves[i]), Vector2(120, 56 + i * 46), 19, UI.TEXT, false, 380)
	# ---- light colour
	var cp := UI.panel(root, Rect2(44, 742, 384, 296))
	UI.label(cp, "LIGHT COLOR", Vector2(28, 18), 22, UI.GOLD)
	for i in 3:
		var c: Dictionary = DB.color_info(i)
		var b := UI.button(cp, "", Rect2(20, 62 + i * 74, 344, 66), _choose.bind("color", i), 20, false)
		UI.mark(b, RunState.color == i)
		_keep_focus(b, "color_%d" % i)
		var sw := Icon.new()
		sw.position = Vector2(14, 13)
		sw.size = Vector2(40, 40)
		sw.paint = _paint_swatch.bind(Color(c.hex), i)
		b.add_child(sw)
		UI.label(b, c.name, Vector2(70, 6), 23)
		UI.label(b, c.note, Vector2(70, 36), 16, UI.DIM)
	# ---- wick cards
	for i in 3:
		var w: Dictionary = DB.wick(i)
		var b := UI.button(root, "", Rect2(456 + i * 482, 742, 464, 296), _choose.bind("wick", i), 20, false)
		UI.mark(b, RunState.wick == i)
		_keep_focus(b, "wick_%d" % i)
		UI.label(b, String(w.name).to_upper(), Vector2(30, 24), 32, UI.GOLD if RunState.wick == i else UI.TEXT, true)
		for k in 3:
			var fl := Icon.new()
			fl.icon_id = "flame"
			fl.color = Art.WARM if k < int(w.flames) else Color(UI.TEXT, 0.2)
			fl.position = Vector2(340 + k * 34, 26)
			fl.size = Vector2(30, 34)
			b.add_child(fl)
		UI.rule(b, Vector2(30, 82), 404)
		var burn := float(w.burn) * float(DB.bal.night_length) * (0.8 if RunState.fit("whale_oil") else 1.0) * float(DB.lenses[RunState.lens].fuel_mult)
		var rows := [["Fuel burned", "%d" % int(round(burn))], ["Ships tonight", "%d" % RunState.ship_count(i)],
			["Creatures", "×%.1f" % RunState.wick_budget(i)], ["Burn damage", "×%.1f" % float(w.damage)]]
		for r in rows.size():
			UI.label(b, rows[r][0], Vector2(30, 100 + r * 46), 23, UI.DIM)
			UI.label(b, rows[r][1], Vector2(234, 98 + r * 46), 26, UI.TEXT, false, 200, HORIZONTAL_ALIGNMENT_RIGHT)
	# ---- go
	var go := UI.button(root, "LIGHT THE LAMP", Rect2(1480, 44, 396, 92), func(): main.goto("night"), 32)
	_keep_focus(go, "go")
	var burn_now := float(DB.wick(RunState.wick).burn) * float(DB.bal.night_length)
	var note := "Fuel in the tank: %d" % int(ceil(RunState.fuel))
	var warn := RunState.fuel < burn_now
	if warn:
		note += ". Not enough to burn until dawn."
	var np := UI.panel(root, Rect2(1480, 150, 396, 84 if warn else 56), false)
	UI.label(np, note, Vector2(18, 12), 20, UI.BAD if warn else UI.TEXT, false, 360)


func _wave_text(ids: Array) -> String:
	if ids.is_empty():
		return "nothing"
	var counts := {}
	for id in ids:
		counts[id] = int(counts.get(id, 0)) + 1
	var parts: Array = []
	for id in counts:
		var c: Resource = DB.creatures[id]
		var n: int = counts[id] * int(c.pack)
		parts.append("%d %s" % [n, c.plural if n > 1 else c.display_name])
	return ", ".join(parts)


func _paint_swatch(ci: CanvasItem, col: Color, index: int) -> void:
	ci.draw_circle(Vector2(20, 20), 17, col)
	if RunState.color == index:
		ci.draw_arc(Vector2(20, 20), 21, 0, TAU, 28, UI.TEXT, 3.0)
	if MetaState.settings.get("colorblind", false):
		if index == 1:
			ci.draw_line(Vector2(9, 20), Vector2(31, 20), Color(0, 0, 0, 0.7), 4.0)
		elif index == 2:
			ci.draw_circle(Vector2(20, 20), 5, Color(0, 0, 0, 0.7))


func _keep_focus(b: Button, key: String) -> void:
	if key == focus_key:
		b.call_deferred("grab_focus")


func _choose(what: String, value) -> void:
	match what:
		"lane":
			RunState.lane = value
			focus_key = "lane_" + str(value)
		"color":
			RunState.color = value
			focus_key = "color_%d" % value
		"wick":
			RunState.wick = value
			focus_key = "wick_%d" % value
		"forecast":
			RunState.forecast_pick = value
			focus_key = "go"
	call_deferred("_build")
