extends Node
## Autoload "DB": loads every data resource, registers input, and holds the
## palette and the fixed geometry of the island that all scenes share.

const VIEW := Vector2(1920, 1080)
const HORIZON := 590.0
const WATERLINE := 715.0            # where the island meets the sea
const LAMP := Vector2(765, 252)     # centre of the lamp room
const TOWER_X := 765.0
const TOWER_BASE := 625.0
const DOOR := Vector2(765, 622)
const ISLAND_CX := 770.0
const ISLAND_HALF := 345.0
const ISLAND_H := 92.0
const DOCK_END := Vector2(1262, 704)

const PAL := {
	"sky_top": Color("#0B1020"), "sky_horizon": Color("#16213A"),
	"sea_far": Color("#12303F"), "sea_near": Color("#1C4A5A"),
	"slate": Color("#2A3142"), "bone": Color("#D8D3C4"), "stripe": Color("#8E3B3B"),
	"beam": Color("#FFD97A"), "core": Color("#FFF3C4"),
	"amber": Color("#FF9E3D"), "blue": Color("#8FD3FF"),
	"eyes": Color("#B8F2C8"), "day_sky": Color("#9DB7C4"), "ui": Color("#E9E2CF"),
	"gold": Color("#D9B25F"), "panel": Color(0.035, 0.05, 0.1, 0.9),
	"dark": Color(0.02, 0.035, 0.07),
}

## Shipping lanes. Each is a path from the screen edge to the dock, with two reef
## zones given as the centre of the zone along the path (0..1).
const LANES := {
	"east": {
		"points": [Vector2(2010, 632), Vector2(1790, 712), Vector2(1560, 690), Vector2(1400, 742), Vector2(1262, 712)],
		"reefs": [0.27, 0.66],
		"rocks": [Vector2(1820, 760), Vector2(1730, 668), Vector2(1700, 772), Vector2(1470, 772), Vector2(1425, 692), Vector2(1350, 790)],
		"siren": Vector2(1650, 622), "fog_from": 1.0, "dir": -1.0,
	},
	"west": {
		"points": [Vector2(-90, 640), Vector2(170, 705), Vector2(400, 800), Vector2(720, 868), Vector2(1040, 850), Vector2(1215, 770), Vector2(1262, 716)],
		"reefs": [0.2, 0.47],
		"rocks": [Vector2(120, 745), Vector2(215, 668), Vector2(300, 800), Vector2(560, 900), Vector2(640, 800), Vector2(760, 915)],
		"siren": Vector2(330, 640), "fog_from": -1.0, "dir": 1.0,
	},
}

var bal: Resource
var ships := {}
var creatures := {}
var lenses := {}
var fittings := {}
var ship_order: Array = ["skiff", "cog", "mail", "whaler", "smuggler", "hospital", "steamer", "ghost"]
var creature_order: Array = ["drowned", "crab", "gull", "fog", "siren", "hullbreaker", "moth", "tall"]
var lens_order: Array = ["fresnel", "split", "wide", "needle", "red", "mirror", "storm", "twin"]
var fitting_order: Array = ["deep_tank", "whale_oil", "oiled_gears", "brass_shutter", "foghorn", "harbor_bell",
	"salvage_hook", "cat", "iron_door", "second_wick", "tide_charts", "lodestone"]
var soft: GradientTexture2D        # soft round glow used for lanterns, fog and halos


func _ready() -> void:
	bal = load("res://data/balance.tres")
	ships = _load_dir("res://data/ships")
	creatures = _load_dir("res://data/creatures")
	lenses = _load_dir("res://data/lenses")
	fittings = _load_dir("res://data/fittings")
	for pair in [[ships, ship_order], [creatures, creature_order], [lenses, lens_order], [fittings, fitting_order]]:
		for id in pair[0]:
			if not pair[1].has(id) and id != "tentacle":
				pair[1].append(id)      # data added later needs no code change
	_make_soft()
	_register_input()


func _load_dir(path: String) -> Dictionary:
	var out := {}
	var dir := DirAccess.open(path)
	if dir == null:
		push_error("Missing data folder " + path)
		return out
	for f in dir.get_files():
		var file: String = f.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var res: Resource = load(path + "/" + file)
		if res and res.get("id"):
			out[res.id] = res
	return out


func _make_soft() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	soft = GradientTexture2D.new()
	soft.gradient = g
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 128
	soft.height = 128


func _register_input() -> void:
	_action("focus", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT)])
	_action("shutter", [_mouse(MOUSE_BUTTON_RIGHT), _key(KEY_SPACE), _axis(JOY_AXIS_TRIGGER_LEFT)])
	_action("color_next", [_mouse(MOUSE_BUTTON_WHEEL_UP), _key(KEY_E), _joy(JOY_BUTTON_RIGHT_SHOULDER)])
	_action("color_prev", [_mouse(MOUSE_BUTTON_WHEEL_DOWN), _key(KEY_Q), _joy(JOY_BUTTON_LEFT_SHOULDER)])
	_action("fit1", [_key(KEY_1), _joy(JOY_BUTTON_X)])
	_action("fit2", [_key(KEY_2), _joy(JOY_BUTTON_Y)])
	_action("fit3", [_key(KEY_3), _joy(JOY_BUTTON_B)])
	_action("pause", [_key(KEY_ESCAPE), _joy(JOY_BUTTON_START)])
	# WASD also drives the menus, next to the arrow keys and the left stick.
	for pair in [["ui_up", KEY_W], ["ui_down", KEY_S], ["ui_left", KEY_A], ["ui_right", KEY_D]]:
		InputMap.action_add_event(pair[0], _key(pair[1]))


func _action(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.4)
	for e in events:
		InputMap.action_add_event(action, e)


func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _mouse(button: int) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


func _joy(button: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _axis(axis: int) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = 1.0
	return e


## Height of the island's surface at x. Creatures walk along this line.
func island_y(x: float) -> float:
	var t := (x - ISLAND_CX) / ISLAND_HALF
	var k: float = maxf(0.0, 1.0 - t * t)
	return WATERLINE - ISLAND_H * pow(k, 0.6)


func lane_curve(lane: String) -> Curve2D:
	var pts: Array = LANES[lane]["points"]
	var c := Curve2D.new()
	for i in pts.size():
		var prev: Vector2 = pts[maxi(i - 1, 0)]
		var next: Vector2 = pts[mini(i + 1, pts.size() - 1)]
		var h: Vector2 = (next - prev) / 6.0
		c.add_point(pts[i], -h, h)
	return c


func night_info(n: int) -> Dictionary:
	var nights: Array = bal.nights
	if n <= nights.size():
		return nights[n - 1]
	return nights[5]


func wick(i: int) -> Dictionary:
	return bal.wicks[clampi(i, 0, 2)]


func color_info(i: int) -> Dictionary:
	return bal.colors[clampi(i, 0, 2)]
