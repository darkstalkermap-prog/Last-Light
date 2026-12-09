extends Node2D
## The logbook: one page per keeper, plus letters from the mainland. With the
## Keeper's library built, it also holds the bestiary and the ship registry,
## showing the stats of whatever the beam has touched.

const World := preload("res://scripts/world.gd")
const Icon := preload("res://scripts/icon.gd")
const Art := preload("res://scripts/art.gd")
const UI := preload("res://scripts/ui.gd")

var main: Node
var root: Control
var tab := "pages"
var pick := -1
var t := 0.0


func _ready() -> void:
	var world := World.new()
	world.mode = "night"
	add_child(world)
	Sfx.only({"loop_sea": 0.4})
	var layer := CanvasLayer.new()
	add_child(layer)
	root = UI.root(layer)
	pick = MetaState.pages.size() - 1
	_build()


func _process(delta: float) -> void:
	t += delta


func _build() -> void:
	UI.clear(root)
	UI.shade(root, 0.55).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tabs := [["pages", "Logbook"], ["creatures", "Bestiary"], ["ships", "Ship registry"]]
	for i in tabs.size():
		var b := UI.button(root, tabs[i][1], Rect2(60 + i * 270, 40, 256, 60), _tab.bind(tabs[i][0]), 24)
		UI.mark(b, tab == tabs[i][0])
	var back := UI.button(root, "Back", Rect2(1600, 40, 260, 60), func(): main.goto("title"), 24)
	var left := UI.panel(root, Rect2(60, 120, 520, 900))
	var right := UI.panel(root, Rect2(600, 120, 1260, 900))
	if tab != "pages" and not MetaState.has("library"):
		UI.label(right, "The Keeper's library", Vector2(60, 60), 40, UI.GOLD, true)
		UI.label(right, "Restore the Keeper's library on the island to keep a bestiary and a ship registry: the stats of everything your beam has touched.",
			Vector2(60, 130), 24, UI.TEXT, false, 1100)
		back.call_deferred("grab_focus")
		return
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(14, 14)
	scroll.size = Vector2(492, 872)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(474, 0)
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var names: Array = []
	match tab:
		"pages":
			for pg in MetaState.pages:
				names.append(("✉  " if pg.kind == "letter" else "") + String(pg.title))
		"creatures":
			for id in DB.creature_order:
				names.append(DB.creatures[id].display_name if MetaState.seen_creatures.has(id) else "? ? ?")
		"ships":
			for id in DB.ship_order:
				names.append(DB.ships[id].display_name if MetaState.seen_ships.has(id) else "? ? ?")
	pick = clampi(pick, -1, names.size() - 1)
	if pick < 0 and names.size() > 0:
		pick = 0
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		b.custom_minimum_size = Vector2(474, 50)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		UI.style_button(b, 20, false)
		UI.mark(b, i == pick)
		b.pressed.connect(_pick.bind(i))
		list.add_child(b)
		if i == pick:
			b.call_deferred("grab_focus")
			scroll.call_deferred("ensure_control_visible", b)
	if names.is_empty():
		UI.label(right, "The logbook is empty.", Vector2(60, 60), 36, UI.GOLD, true)
		UI.label(right, "The previous keeper left it and no body. Each posting adds a page, and the mail packets bring letters.", Vector2(60, 124), 24, UI.TEXT, false, 1100)
		back.call_deferred("grab_focus")
		return
	match tab:
		"pages":
			var pg: Dictionary = MetaState.pages[pick]
			right.add_theme_stylebox_override("panel", UI.box(Color("#E9E2CF"), Color("#8A7A52"), 3, 4))
			UI.label(right, pg.title, Vector2(80, 60), 38, Color("#2A2418"), true, 1100)
			UI.label(right, pg.text, Vector2(80, 140), 25, Color("#2A2418"), false, 1100)
		"creatures":
			_creature(right, DB.creature_order[pick])
		"ships":
			_ship(right, DB.ship_order[pick])


func _stat(parent: Control, y: float, key: String, value: String) -> void:
	UI.label(parent, key, Vector2(560, y), 24, UI.DIM)
	UI.label(parent, value, Vector2(820, y), 24, UI.TEXT, false, 400)


func _creature(parent: Control, id: String) -> void:
	var c: Resource = DB.creatures[id]
	var seen: bool = MetaState.seen_creatures.has(id)
	UI.label(parent, c.display_name if seen else "Not yet seen", Vector2(60, 40), 44, UI.GOLD, true)
	var view := Icon.new()
	view.position = Vector2(60, 130)
	view.size = Vector2(440, 520)
	view.live = true
	view.paint = _paint_creature.bind(c, seen)
	parent.add_child(view)
	if not seen:
		UI.label(parent, "Light it with the beam to learn what it is.", Vector2(560, 150), 24, UI.DIM, false, 620)
		return
	_stat(parent, 150, "First night", str(int(c.first_night)))
	_stat(parent, 196, "Nerve", "cannot be burned" if not c.burnable else (("%d each" if c.pack > 1 else "%d") % int(c.nerve)))
	_stat(parent, 242, "Speed", c.speed_label)
	_stat(parent, 288, "Fuel lost at the door", str(int(c.fuel_loss)) if c.fuel_loss > 0 else "none")
	_stat(parent, 334, "Budget cost", str(c.cost * c.pack))
	UI.label(parent, c.description, Vector2(560, 400), 24, UI.TEXT, false, 640)


func _paint_creature(ci: CanvasItem, c: Resource, seen: bool) -> void:
	ci.draw_style_box(UI.box(Color(0.05, 0.09, 0.14, 0.9), Color(UI.GOLD, 0.3), 2, 6), Rect2(Vector2.ZERO, ci.size))
	var lit := (0.55 + 0.45 * sin(t * 1.2)) if seen else 0.0
	var s := 4.2
	var origin := Vector2(220, 440)
	if c.id == "crab":
		s = 7.0
	match c.behavior:
		"siren": s = 3.6
		"tall": s = 1.6
		"fog":
			s = 1.3
			origin = Vector2(220, 260)
		"gull", "moth":
			s = 3.0
			origin = Vector2(220, 260)
		"hullbreaker": s = 2.6
		"tentacle": s = 1.2
	Art.begin(ci, origin, s)
	Art.creature(ci, c.art, lit, t, 1.0, true)
	Art.end(ci)


func _ship(parent: Control, id: String) -> void:
	var s: Resource = DB.ships[id]
	var seen: bool = MetaState.seen_ships.has(id)
	UI.label(parent, s.display_name if seen else "Not yet seen", Vector2(60, 40), 44, UI.GOLD, true)
	var view := Icon.new()
	view.position = Vector2(60, 130)
	view.size = Vector2(440, 520)
	view.live = true
	view.paint = _paint_ship.bind(s, seen)
	parent.add_child(view)
	if not seen:
		UI.label(parent, "A lantern in the dark. Its type is only clear once the beam touches it.", Vector2(560, 150), 24, UI.DIM, false, 620)
		return
	_stat(parent, 150, "First night", str(int(s.first_night)))
	_stat(parent, 196, "Hull", "—" if s.special == "ghost" else str(int(s.hull)))
	_stat(parent, 242, "Speed", s.speed_label)
	_stat(parent, 288, "Pays at dawn", "—" if s.special == "ghost" else "%d coin" % int(s.pay))
	UI.label(parent, s.description, Vector2(560, 360), 24, UI.TEXT, false, 640)


func _paint_ship(ci: CanvasItem, s: Resource, seen: bool) -> void:
	ci.draw_style_box(UI.box(Color(0.05, 0.09, 0.14, 0.9), Color(UI.GOLD, 0.3), 2, 6), Rect2(Vector2.ZERO, ci.size))
	ci.draw_rect(Rect2(2, 400, 436, 118), Color(0.07, 0.2, 0.26, 0.9))
	var lit := (0.6 + 0.4 * sin(t * 1.2)) if seen else 0.0
	var k := 1.7 if s.art != "steamer" and s.art != "whaler" else 1.35
	Art.begin(ci, Vector2(220, 404), k)
	Art.ship(ci, s.art if seen else "cog", lit, t)
	Art.tf(ci)
	if s.has_lantern:
		var lp := Art.lantern_pos(s.art if seen else "cog")
		Art.glow(ci, lp, 30.0, Color(1.0, 0.85, 0.48, 0.55))
		ci.draw_circle(lp, 4.0, Art.CORE)
	Art.end(ci)


func _tab(name: String) -> void:
	tab = name
	pick = MetaState.pages.size() - 1 if name == "pages" else 0
	call_deferred("_build")


func _pick(i: int) -> void:
	pick = i
	Sfx.play("page", -1.0, 0.5)
	call_deferred("_build")
