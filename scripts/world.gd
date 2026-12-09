extends Node2D
## The backdrop shared by every screen: sky, three layers of moving sea, Wick
## Rock, the lighthouse, the restored buildings and their rippling reflections.
## `mode` is "night", "dusk" or "day".

const Painter := preload("res://scripts/painter.gd")
const Art := preload("res://scripts/art.gd")
const RIPPLE := preload("res://shaders/ripple.gdshader")

var mode := "night"
var t := 0.0
var lamp_on := true
var lamp_col := Color("#FFD97A")
var lamp_level := 1.0          # flicker multiplier for the lamp glow
var moon := true
var flash := 0.0               # lightning, 0..1
var flood := 0.0               # the tide rising in the boss fight, 0..1
var storm := false
var show_keeper := false
var show_cat := false
var cat_look := 1.0
var window_lit := true
var supply_boat := false
var lanes_shown: Array = ["east", "west"]

var _stars: Array = []
var _facets: Array = []
var _dashes: Array = []
var _clouds: Array = []
var _rain: Array = []
static var ripple_mat: ShaderMaterial


static func ripple() -> ShaderMaterial:
	if ripple_mat == null:
		ripple_mat = ShaderMaterial.new()
		ripple_mat.shader = RIPPLE
	return ripple_mat


## Adds a mirrored, rippling copy of whatever `paint` draws under `node`.
static func add_reflection(node: Node2D, paint: Callable, squash: float = 0.55, alpha: float = 0.4) -> Node2D:
	var r := Painter.new()
	r.paint = paint
	r.scale = Vector2(1, -squash)
	r.modulate = Color(0.5, 0.72, 0.85, alpha)
	r.material = ripple()
	r.show_behind_parent = true
	node.add_child(r)
	return r


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1811
	for i in 230:
		_stars.append([Vector2(rng.randf() * 1920, rng.randf() * 570), rng.randf_range(0.8, 2.3), rng.randf() * TAU, rng.randf()])
	for i in 110:
		var x := rng.randf_range(440, 1100)
		var top := DB.island_y(x) + 5.0
		if top > DB.WATERLINE - 12.0:
			continue
		var y := rng.randf_range(top, DB.WATERLINE - 4.0)
		_facets.append([Vector2(x, y), rng.randf_range(12, 26), rng.randf_range(0.0, 1.0), rng.randi() % 3])
	for layer in 3:
		for i in 46:
			var depth := rng.randf()
			_dashes.append([layer, rng.randf() * 2200.0, depth, rng.randf_range(18, 70), rng.randf() * TAU])
	for i in 9:
		_clouds.append([Vector2(rng.randf() * 1920, rng.randf_range(90, 500)), rng.randf_range(160, 520), rng.randf_range(8, 22), rng.randf()])
	for i in 90:
		_rain.append([rng.randf() * 2100, rng.randf() * 1080, rng.randf_range(0.7, 1.3)])
	_layer(_paint_sky, 0)
	_layer(_paint_sea, 1)
	var refl := _layer(func(ci): paint_island(ci, true), 2)
	refl.position = Vector2(0, DB.WATERLINE * 1.5)
	refl.scale = Vector2(1, -0.5)
	refl.modulate = Color(0.5, 0.72, 0.85, 0.42)
	refl.material = ripple()
	_layer(_paint_rocks, 6)
	_layer(func(ci): paint_island(ci, false), 10)
	_layer(_paint_front, 12)
	_layer(_paint_weather, 40)


func _layer(paint: Callable, z: int) -> Node2D:
	var p := Painter.new()
	p.paint = paint
	p.z_index = z
	add_child(p)
	return p


func _process(delta: float) -> void:
	t += delta


# --------------------------------------------------------------- colours
## Maps a daylight colour to the current time of day.
func tone(col: Color, boost: float = 0.0) -> Color:
	var m := Color(1, 1, 1)
	match mode:
		"night": m = Color(0.26 + boost, 0.33 + boost, 0.5 + boost)
		"dusk": m = Color(0.36 + boost, 0.24 + boost, 0.36 + boost)
	if not moon and mode == "night":
		m = m * Color(0.72, 0.72, 0.78)
	var out := Color(col.r * m.r, col.g * m.g, col.b * m.b, col.a)
	if flash > 0.0:
		out = out.lerp(Color(col.r * 0.85, col.g * 0.9, col.b, col.a), flash * 0.85)
	return out


func ambient() -> float:
	if mode == "night":
		return clampf(flash, 0.0, 1.0)
	return 1.0 if mode == "day" else 0.25


func _grad(ci: CanvasItem, y0: float, y1: float, c0: Color, c1: Color) -> void:
	ci.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(1920, y0), Vector2(1920, y1), Vector2(0, y1)]),
		PackedColorArray([c0, c0, c1, c1]))


# ------------------------------------------------------------------- sky
func _paint_sky(ci: CanvasItem) -> void:
	var h := DB.HORIZON
	match mode:
		"night":
			var top := Color("#0B1020").lerp(Color("#5d6f8f"), flash * 0.6)
			var low := Color("#16213A").lerp(Color("#8ea0bd"), flash * 0.6)
			if not moon:
				top = top.darkened(0.35)
				low = low.darkened(0.3)
			_grad(ci, 0, h, top, low)
			for s in _stars:
				var a: float = 0.35 + 0.5 * s[3] + 0.2 * sin(t * (0.6 + s[3]) + s[2])
				ci.draw_circle(s[0], s[1] * 0.75, Color(0.82, 0.88, 1.0, a * (0.75 if moon else 0.5)))
			if moon:
				var mp := Vector2(1590, 178)
				Art.glow(ci, mp, 190, Color(0.6, 0.72, 0.95, 0.2))
				ci.draw_circle(mp, 44, Color("#C9D3E4"))
				ci.draw_circle(mp + Vector2(-13, -9), 10, Color("#AEB9CE"))
				ci.draw_circle(mp + Vector2(14, 10), 13, Color("#AEB9CE"))
				ci.draw_circle(mp + Vector2(8, -20), 6, Color("#B6C1D5"))
				ci.draw_circle(mp + Vector2(-16, 18), 7, Color("#B6C1D5"))
		"dusk":
			_grad(ci, 0, 230, Color("#17122F"), Color("#532A66"))
			_grad(ci, 230, 430, Color("#532A66"), Color("#C4506E"))
			_grad(ci, 430, h, Color("#C4506E"), Color("#FFB45E"))
			for s in _stars:
				if s[0].y < 260:
					ci.draw_circle(s[0], s[1] * 0.6, Color(1, 0.92, 0.9, 0.45 * (1.0 - s[0].y / 260.0)))
			var sp := Vector2(1380, h + 6)
			Art.glow(ci, sp, 330, Color(1.0, 0.8, 0.45, 0.5))
			ci.draw_circle(sp, 78, Color("#FFE08A"))
			for c in _clouds:
				var p: Vector2 = c[0] + Vector2(fmod(t * 3.0 * (0.5 + c[3]), 2400.0), 0)
				p.x = fmod(p.x, 2400.0) - 240.0
				var col := Color("#3A2350").lerp(Color("#E8846A"), clampf((p.y - 120.0) / 380.0, 0, 1))
				col.a = 0.55
				Art.poly(ci, [p + Vector2(-c[1], 0), p + Vector2(-c[1] * 0.4, -c[2]), p + Vector2(c[1] * 0.5, -c[2] * 0.7), p + Vector2(c[1], 0), p + Vector2(c[1] * 0.3, c[2] * 0.5), p + Vector2(-c[1] * 0.5, c[2] * 0.4)], col)
		_:
			_grad(ci, 0, h, Color("#6F9CBC"), Color("#C6D9E0"))
			var sp := Vector2(1200, 150)
			Art.glow(ci, sp, 260, Color(1, 1, 0.92, 0.6))
			ci.draw_circle(sp, 42, Color("#FBF6E2"))
			for c in _clouds:
				var p: Vector2 = c[0] + Vector2(fmod(t * 4.0 * (0.5 + c[3]), 2400.0), 0)
				p.x = fmod(p.x, 2400.0) - 240.0
				p.y = 60.0 + p.y * 0.7
				var col := Color(1, 1, 1, 0.5)
				Art.poly(ci, [p + Vector2(-c[1], 0), p + Vector2(-c[1] * 0.4, -c[2]), p + Vector2(c[1] * 0.5, -c[2] * 0.7), p + Vector2(c[1], 0), p + Vector2(c[1] * 0.3, c[2] * 0.5), p + Vector2(-c[1] * 0.5, c[2] * 0.4)], col)
	# distant birds by day and dusk
	if mode != "night":
		for i in 4:
			var bp := Vector2(fmod(300.0 + i * 420.0 + t * (9.0 + i * 3.0), 2100.0) - 90.0, 300.0 + i * 37.0 + sin(t * 0.7 + i) * 18.0)
			var w := sin(Art.frame(t) * 7.0 + i) * 5.0
			var bc := Color(0.1, 0.1, 0.16, 0.8)
			ci.draw_polyline(PackedVector2Array([bp + Vector2(-11, -w), bp, bp + Vector2(11, -w)]), bc, 2.5)


# ------------------------------------------------------------------- sea
func sea_colors() -> Array:
	match mode:
		"night":
			var far := Color("#12303F").darkened(0.25)
			var near := Color("#1C4A5A").darkened(0.3)
			if not moon:
				far = far.darkened(0.35)
				near = near.darkened(0.35)
			return [far.lerp(Color("#6f8ea3"), flash * 0.5), near.lerp(Color("#7fa0b2"), flash * 0.5)]
		"dusk":
			return [Color("#B0607A"), Color("#2B2247")]
		_:
			return [Color("#5FA8BC"), Color("#1F6F8A")]


func _paint_sea(ci: CanvasItem) -> void:
	var h := DB.HORIZON
	var cols := sea_colors()
	_grad(ci, h, 1080, cols[0], cols[1])
	# haze on the horizon
	_grad(ci, h - 3, h + 26, Color(cols[0].lightened(0.25), 0.55), Color(cols[0], 0.0))
	# light on the water: moon by night, sun at dusk and by day
	var streak_x := -1.0
	var streak_col := Color(1, 1, 1, 0)
	if mode == "night" and moon:
		streak_x = 1590.0
		streak_col = Color(0.72, 0.82, 1.0, 0.3)
	elif mode == "dusk":
		streak_x = 1380.0
		streak_col = Color(1.0, 0.82, 0.5, 0.6)
	elif mode == "day":
		streak_x = 1200.0
		streak_col = Color(1.0, 1.0, 0.95, 0.25)
	if streak_x > 0.0:
		for i in 26:
			var f := i / 26.0
			var y := h + 6.0 + f * f * 470.0
			var w := (26.0 + f * 120.0) * (0.6 + 0.4 * sin(t * 1.7 + i * 1.9))
			var x := streak_x + sin(t * 0.8 + i * 2.3) * (6.0 + f * 26.0)
			ci.draw_line(Vector2(x - w, y), Vector2(x + w, y), Color(streak_col, streak_col.a * (1.0 - f * 0.7)), 2.0 + f * 3.0)
	# three layers of waves scrolling at different speeds
	var speeds := [7.0, 16.0, 30.0]
	var light: Color = cols[1].lightened(0.5 if mode == "day" else 0.3)
	for d in _dashes:
		var layer: int = d[0]
		var depth: float = (d[2] + layer) / 3.0
		var y := h + 8.0 + depth * depth * 480.0
		var x := fmod(d[1] + t * speeds[layer], 2200.0) - 140.0
		var w: float = d[3] * (0.4 + depth)
		var a: float = (0.1 + 0.16 * depth) * (0.6 + 0.4 * sin(t * 1.3 + d[4]))
		ci.draw_line(Vector2(x - w, y + sin(t + d[4]) * 2.0), Vector2(x + w, y + sin(t + d[4]) * 2.0), Color(light, a), 1.5 + depth * 2.0)


func _paint_rocks(ci: CanvasItem) -> void:
	var light := 0.5 if mode == "night" else (0.4 if mode == "dusk" else 1.0)
	light = maxf(light, flash)
	var i := 0
	for lane in lanes_shown:
		for r in DB.LANES[lane]["rocks"]:
			i += 1
			var size: float = 20.0 + fmod(i * 7.3, 14.0) + (r.y - 640.0) * 0.06
			Art.rock(ci, r, size, light, i, Color("#3E4A60") if mode != "day" else Color("#8C96A6"))
			ci.draw_line(r + Vector2(-size * 1.2, 2), r + Vector2(size * 1.7, 2), Color(1, 1, 1, 0.12), 2.0)
		var sp: Vector2 = DB.LANES[lane]["siren"]
		Art.rock(ci, sp + Vector2(0, 6), 26.0, light, 11, Color("#3E4A60") if mode != "day" else Color("#6F7888"))


# ---------------------------------------------------------------- island
func paint_island(ci: CanvasItem, reflection: bool) -> void:
	var w := DB.WATERLINE
	var cx := DB.TOWER_X
	var rock_lit := tone(Color("#7C8596"), 0.04)
	var rock_dark := tone(Color("#4A5263"))
	# the mound
	var pts: Array = []
	var x := 425.0
	while x <= 1116.0:
		pts.append(Vector2(x, DB.island_y(x)))
		x += 23.0
	pts.append(Vector2(1130, w + 8))
	pts.append(Vector2(415, w + 8))
	Art.poly(ci, pts, rock_dark)
	for f in _facets:
		var p: Vector2 = f[0]
		var s: float = f[1]
		var col := rock_dark.lerp(rock_lit, f[2])
		match f[3]:
			0: Art.poly(ci, [p + Vector2(-s, 0), p + Vector2(-s * 0.2, -s * 0.6), p + Vector2(s * 0.7, -s * 0.1), p + Vector2(s * 0.3, s * 0.4)], col)
			1: Art.poly(ci, [p + Vector2(-s * 0.7, -s * 0.2), p + Vector2(s * 0.4, -s * 0.5), p + Vector2(s, s * 0.2), p + Vector2(-s * 0.3, s * 0.4)], col)
			_: Art.poly(ci, [p + Vector2(-s * 0.6, 0), p + Vector2(0, -s * 0.5), p + Vector2(s * 0.8, 0)], col)
	if reflection:
		_tower(ci, cx)
		return
	_buildings_back(ci)
	_dock(ci)
	_cottage(ci)
	_tower(ci, cx)
	_buildings_front(ci)
	if show_keeper:
		Art.keeper(ci, Vector2(1010, DB.island_y(1010) + 3), t, 1.0 if mode == "day" else 0.3)
	if show_cat:
		Art.cat(ci, Vector2(1046, DB.island_y(1046) + 3), cat_look, t, 1.0 if mode == "day" else 0.5)
	# the tide rising over the lower path
	if flood > 0.0:
		var cols := sea_colors()
		var level := w - 52.0 * flood
		var far: Color = cols[0].lerp(cols[1], (level - DB.HORIZON) / 490.0)
		var near: Color = cols[0].lerp(cols[1], (w + 10.0 - DB.HORIZON) / 490.0)
		far.a = 0.94
		near.a = 0.94
		ci.draw_polygon(PackedVector2Array([Vector2(400, level), Vector2(1140, level), Vector2(1140, w + 10), Vector2(400, w + 10)]),
			PackedColorArray([far, far, near, near]))
		for i in 9:
			var fx := 430.0 + i * 82.0 + sin(t * 0.9 + i) * 16.0
			ci.draw_line(Vector2(fx, level + 2 + (i % 3) * 9), Vector2(fx + 60, level + 2 + (i % 3) * 9), Color(0.8, 0.95, 1.0, 0.22), 2.0)


func _tower(ci: CanvasItem, cx: float) -> void:
	var base := DB.TOWER_BASE + 4.0
	var top := 300.0
	var bone := tone(Color("#D8D3C4"), 0.16)
	var bone_dark := tone(Color("#8F8C86"), 0.04)
	var red := tone(Color("#8E3B3B"), 0.14)
	var red_dark := tone(Color("#5E2A2E"), 0.04)
	var slate := tone(Color("#2A3142"), 0.06)
	var bands := [0.0, 0.16, 0.36, 0.56, 0.76, 1.0]
	for i in 5:
		var f0: float = bands[i]
		var f1: float = bands[i + 1]
		var y0 := lerpf(top, base, f0)
		var y1 := lerpf(top, base, f1)
		var h0 := lerpf(36.0, 56.0, f0)
		var h1 := lerpf(36.0, 56.0, f1)
		var is_red := i % 2 == 1
		Art.poly(ci, [Vector2(cx - h0, y0), Vector2(cx + 4, y0), Vector2(cx + 6, y1), Vector2(cx - h1, y1)], red if is_red else bone)
		Art.poly(ci, [Vector2(cx + 4, y0), Vector2(cx + h0, y0), Vector2(cx + h1, y1), Vector2(cx + 6, y1)], red_dark if is_red else bone_dark)
	# door and windows
	Art.poly(ci, [Vector2(cx - 13, base), Vector2(cx - 13, base - 30), Vector2(cx - 8, base - 40), Vector2(cx + 8, base - 40), Vector2(cx + 13, base - 30), Vector2(cx + 13, base)], tone(Color("#3B2A22")))
	Art.poly(ci, [Vector2(cx + 6, 392), Vector2(cx + 14, 392), Vector2(cx + 14, 414), Vector2(cx + 6, 414)], slate)
	var win := Color("#FFD97A") if (window_lit and mode != "day") else tone(Color("#40506A"))
	Art.poly(ci, [Vector2(cx + 8, 492), Vector2(cx + 17, 492), Vector2(cx + 17, 516), Vector2(cx + 8, 516)], win)
	if window_lit and mode != "day":
		Art.glow(ci, Vector2(cx + 12, 504), 26, Color(1, 0.85, 0.5, 0.3))
	# gallery and rail
	Art.poly(ci, [Vector2(cx - 58, 290), Vector2(cx + 58, 290), Vector2(cx + 50, 302), Vector2(cx - 50, 302)], slate)
	for i in 9:
		var rx := cx - 56.0 + i * 14.0
		ci.draw_line(Vector2(rx, 290), Vector2(rx, 272), slate, 2.0)
	ci.draw_line(Vector2(cx - 57, 272), Vector2(cx + 57, 272), slate, 2.5)
	# lamp room
	var lit := lamp_on and mode != "day"
	var glass := lamp_col.lerp(Color("#FFF3C4"), 0.6) if lit else tone(Color("#9FC0D4"), 0.1)
	if lit:
		glass = glass.darkened(0.35 * (1.0 - lamp_level))
	Art.poly(ci, [Vector2(cx - 27, 222), Vector2(cx + 27, 222), Vector2(cx + 27, 290), Vector2(cx - 27, 290)], glass)
	if not lit:
		ci.draw_circle(Vector2(cx, 256), 13, tone(Color("#E6D8A0"), 0.1))
	for i in 4:
		var mx := cx - 27.0 + i * 18.0
		ci.draw_line(Vector2(mx, 222), Vector2(mx, 290), slate, 3.0)
	Art.poly(ci, [Vector2(cx - 34, 224), Vector2(cx - 20, 196), Vector2(cx + 20, 196), Vector2(cx + 34, 224)], slate)
	Art.poly(ci, [Vector2(cx - 8, 196), Vector2(cx, 182), Vector2(cx + 8, 196)], slate)
	ci.draw_line(Vector2(cx, 184), Vector2(cx, 166), slate, 2.5)
	if lit:
		Art.glow(ci, DB.LAMP, 150.0 * lamp_level, Color(lamp_col, 0.5))
		Art.glow(ci, DB.LAMP, 56.0, Color(1, 0.97, 0.85, 0.8 * lamp_level))
		ci.draw_line(DB.LAMP + Vector2(-130, 0), DB.LAMP + Vector2(130, 0), Color(lamp_col, 0.28 * lamp_level), 2.0)


func _cottage(ci: CanvasItem) -> void:
	var gy := DB.island_y(905) + 6.0
	var wall := tone(Color("#E4DCC8"), 0.1)
	var wall_dark := tone(Color("#A9A292"), 0.02)
	var roof := tone(Color("#3D4A66"), 0.05)
	Art.poly(ci, [Vector2(852, gy - 50), Vector2(920, gy - 50), Vector2(920, gy), Vector2(852, gy)], wall)
	Art.poly(ci, [Vector2(920, gy - 50), Vector2(960, gy - 50), Vector2(960, gy), Vector2(920, gy)], wall_dark)
	Art.poly(ci, [Vector2(842, gy - 48), Vector2(866, gy - 86), Vector2(946, gy - 86), Vector2(970, gy - 48)], roof)
	Art.poly(ci, [Vector2(916, gy - 86), Vector2(928, gy - 86), Vector2(928, gy - 106), Vector2(916, gy - 106)], wall_dark)
	var warm := window_lit and mode != "day"
	var win := Color("#FFD97A") if warm else tone(Color("#40506A"))
	Art.poly(ci, [Vector2(866, gy - 38), Vector2(890, gy - 38), Vector2(890, gy - 16), Vector2(866, gy - 16)], win)
	ci.draw_line(Vector2(878, gy - 38), Vector2(878, gy - 16), wall_dark, 2.0)
	ci.draw_line(Vector2(866, gy - 27), Vector2(890, gy - 27), wall_dark, 2.0)
	if warm:
		Art.glow(ci, Vector2(878, gy - 27), 40, Color(1, 0.85, 0.5, 0.35))
	Art.poly(ci, [Vector2(930, gy - 34), Vector2(948, gy - 34), Vector2(948, gy), Vector2(930, gy)], tone(Color("#7A5038")))
	if mode == "day":
		for i in 4:
			var a := fmod(t * 0.2 + i * 0.25, 1.0)
			ci.draw_circle(Vector2(922 + a * 36, gy - 112 - a * 90), 7 + a * 12, Color(0.9, 0.92, 0.95, 0.35 * (1.0 - a)))


func _dock(ci: CanvasItem) -> void:
	var wood := tone(Color("#8A5F40"), 0.05)
	var wood_dark := tone(Color("#5B3B2B"))
	var y := 700.0
	Art.poly(ci, [Vector2(1078, y - 6), Vector2(1264, y - 6), Vector2(1264, y + 2), Vector2(1078, y + 2)], wood)
	for i in 5:
		var px := 1100.0 + i * 40.0
		Art.poly(ci, [Vector2(px - 4, y - 14), Vector2(px + 4, y - 14), Vector2(px + 4, y + 26), Vector2(px - 4, y + 26)], wood_dark)
	if MetaState.has("dock"):
		Art.poly(ci, [Vector2(1264, y - 6), Vector2(1330, y - 6), Vector2(1330, y + 2), Vector2(1264, y + 2)], wood)
		for px in [1290.0, 1326.0]:
			Art.poly(ci, [Vector2(px - 4, y - 14), Vector2(px + 4, y - 14), Vector2(px + 4, y + 26), Vector2(px - 4, y + 26)], wood_dark)
		for c in [Vector2(1118, y - 6), Vector2(1140, y - 6), Vector2(1128, y - 24)]:
			Art.poly(ci, [c + Vector2(-10, -18), c + Vector2(10, -18), c + Vector2(10, 0), c + Vector2(-10, 0)], tone(Color("#A9774F"), 0.05))
			ci.draw_line(c + Vector2(-10, -9), c + Vector2(10, -9), wood_dark, 2.0)
		ci.draw_line(Vector2(1322, y - 6), Vector2(1322, y - 58), wood_dark, 4.0)
		if mode != "day":
			ci.draw_circle(Vector2(1322, y - 60), 5, Color("#FFD97A"))
			Art.glow(ci, Vector2(1322, y - 60), 34, Color(1, 0.85, 0.5, 0.4))
	if supply_boat:
		var bp := Vector2(1305, 708 + sin(t * 1.5) * 1.5)
		Art.poly(ci, [bp + Vector2(-44, -16), bp + Vector2(44, -16), bp + Vector2(34, 6), bp + Vector2(-36, 6)], tone(Color("#6B4B36")))
		Art.poly(ci, [bp + Vector2(-2, -84), bp + Vector2(2, -84), bp + Vector2(2, -16), bp + Vector2(-2, -16)], wood_dark)
		Art.poly(ci, [bp + Vector2(-30, -78), bp + Vector2(30, -78), bp + Vector2(34, -26), bp + Vector2(-34, -26)], tone(Color("#E4DCC8")))
		Art.poly(ci, [bp + Vector2(4, -78), bp + Vector2(30, -78), bp + Vector2(34, -26), bp + Vector2(4, -26)], tone(Color("#B9B2A0")))
		Art.poly(ci, [bp + Vector2(2, -92), bp + Vector2(20, -87), bp + Vector2(2, -82)], tone(Color("#8E3B3B")))


func _buildings_back(ci: CanvasItem) -> void:
	var wood := tone(Color("#8A5F40"), 0.05)
	var wood_dark := tone(Color("#5B3B2B"))
	var stone := tone(Color("#B9B4A8"), 0.08)
	var stone_dark := tone(Color("#7E7A72"), 0.02)
	var roof := tone(Color("#3D4A66"), 0.05)
	if MetaState.has("chapel"):
		var g := DB.island_y(585) + 8.0
		Art.poly(ci, [Vector2(558, g - 44), Vector2(600, g - 44), Vector2(600, g), Vector2(558, g)], stone)
		Art.poly(ci, [Vector2(600, g - 44), Vector2(622, g - 44), Vector2(622, g), Vector2(600, g)], stone_dark)
		Art.poly(ci, [Vector2(552, g - 42), Vector2(579, g - 74), Vector2(628, g - 42)], roof)
		Art.poly(ci, [Vector2(570, g - 60), Vector2(588, g - 60), Vector2(588, g - 96), Vector2(570, g - 96)], stone)
		Art.poly(ci, [Vector2(566, g - 96), Vector2(579, g - 128), Vector2(592, g - 96)], roof)
		ci.draw_line(Vector2(579, g - 128), Vector2(579, g - 146), stone_dark, 3.0)
		ci.draw_line(Vector2(572, g - 138), Vector2(586, g - 138), stone_dark, 3.0)
		var cw := Color("#FFD97A") if mode != "day" else tone(Color("#40506A"))
		Art.poly(ci, [Vector2(574, g - 30), Vector2(584, g - 30), Vector2(584, g - 8), Vector2(574, g - 8)], cw)
	if MetaState.has("bell_tower"):
		var g := DB.island_y(668) + 6.0
		for px in [652.0, 684.0]:
			ci.draw_line(Vector2(px, g), Vector2(px + (668.0 - px) * 0.35, g - 84), wood_dark, 5.0)
		Art.poly(ci, [Vector2(646, g - 82), Vector2(668, g - 104), Vector2(690, g - 82)], roof)
		Art.poly(ci, [Vector2(660, g - 58), Vector2(662, g - 74), Vector2(674, g - 74), Vector2(676, g - 58)], tone(Color("#C9A24A"), 0.12))
	if MetaState.has("signal_mast"):
		var g := DB.island_y(1030) + 6.0
		ci.draw_line(Vector2(1030, g), Vector2(1030, g - 170), wood_dark, 5.0)
		ci.draw_line(Vector2(1004, g - 128), Vector2(1056, g - 128), wood_dark, 3.0)
		var flags := [Color("#8E3B3B"), Color("#E4DCC8"), Color("#3D6A8A")]
		for i in 3:
			var fy := g - 164.0 + i * 16.0
			var wv := sin(t * 3.0 + i) * 3.0
			Art.poly(ci, [Vector2(1033, fy), Vector2(1058, fy + 5 + wv), Vector2(1033, fy + 12)], tone(flags[i], 0.1))
		ci.draw_line(Vector2(1030, g - 128), Vector2(1008, g), wood_dark, 1.5)
		ci.draw_line(Vector2(1030, g - 128), Vector2(1052, g), wood_dark, 1.5)
	if MetaState.has("library"):
		var g := DB.island_y(905) + 6.0
		Art.poly(ci, [Vector2(872, g - 126), Vector2(912, g - 126), Vector2(912, g - 80), Vector2(872, g - 80)], tone(Color("#E4DCC8"), 0.1))
		Art.poly(ci, [Vector2(864, g - 124), Vector2(892, g - 150), Vector2(920, g - 124)], roof)
		var lw := Color("#FFD97A") if mode != "day" else tone(Color("#40506A"))
		ci.draw_circle(Vector2(892, g - 104), 9, lw)
	if MetaState.has("workshop"):
		var g := DB.island_y(992) + 6.0
		Art.poly(ci, [Vector2(968, g - 36), Vector2(1016, g - 36), Vector2(1016, g), Vector2(968, g)], wood)
		Art.poly(ci, [Vector2(962, g - 34), Vector2(972, g - 54), Vector2(1022, g - 46), Vector2(1022, g - 34)], wood_dark)
		Art.poly(ci, [Vector2(984, g - 24), Vector2(1000, g - 24), Vector2(1000, g), Vector2(984, g)], wood_dark)


func _buildings_front(ci: CanvasItem) -> void:
	var wood := tone(Color("#8A5F40"), 0.05)
	var wood_dark := tone(Color("#5B3B2B"))
	if MetaState.has("kelp_garden"):
		var green := tone(Color("#4F8A5A"), 0.05)
		for i in 7:
			var kx := 612.0 + i * 13.0
			var g := DB.island_y(kx) + 10.0
			var sway := sin(t * 1.6 + i) * 3.0
			Art.poly(ci, [Vector2(kx - 4, g), Vector2(kx + sway, g - 26), Vector2(kx + 4, g)], green)
			ci.draw_line(Vector2(kx - 6, g), Vector2(kx - 6, g - 14), wood_dark, 2.0)
		ci.draw_line(Vector2(606, DB.island_y(606) + 2), Vector2(698, DB.island_y(698) + 2), wood_dark, 2.0)
	if MetaState.has("lens_cabinet"):
		var g := DB.island_y(826) + 6.0
		Art.poly(ci, [Vector2(812, g - 34), Vector2(840, g - 34), Vector2(840, g), Vector2(812, g)], wood)
		Art.poly(ci, [Vector2(808, g - 34), Vector2(826, g - 46), Vector2(844, g - 34)], wood_dark)
		ci.draw_circle(Vector2(826, g - 17), 8, tone(Color("#9FC0D4"), 0.2))
		ci.draw_arc(Vector2(826, g - 17), 8, 0, TAU, 16, tone(Color("#C9A24A"), 0.15), 2.0)
	if MetaState.has("boathouse"):
		var g := DB.WATERLINE + 4.0
		Art.poly(ci, [Vector2(470, g - 40), Vector2(536, g - 40), Vector2(536, g), Vector2(470, g)], wood)
		Art.poly(ci, [Vector2(462, g - 38), Vector2(503, g - 66), Vector2(544, g - 38)], tone(Color("#3D4A66"), 0.05))
		Art.poly(ci, [Vector2(484, g - 26), Vector2(522, g - 26), Vector2(522, g), Vector2(484, g)], tone(Color("#1B2230")))
		Art.poly(ci, [Vector2(430, g - 2), Vector2(470, g - 2), Vector2(464, g + 8), Vector2(436, g + 8)], wood_dark)


func _paint_front(_ci: CanvasItem) -> void:
	pass


func _paint_weather(ci: CanvasItem) -> void:
	if storm:
		for r in _rain:
			var y := fmod(r[1] + t * 1500.0 * r[2], 1160.0) - 40.0
			var x := fmod(r[0] - t * 380.0 * r[2], 2100.0)
			if x < 0.0:
				x += 2100.0
			ci.draw_line(Vector2(x, y), Vector2(x - 9, y + 34), Color(0.7, 0.8, 0.95, 0.22), 1.5)
	if flash > 0.0:
		ci.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.75, 0.82, 1.0, flash * 0.16))
