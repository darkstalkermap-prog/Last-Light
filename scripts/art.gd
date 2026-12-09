extends RefCounted
## Every ship, creature and icon is painted from flat shapes here: one lit side,
## one shadow side, no outlines. `lit` blends from a black silhouette (0) to
## full detail (1), which is how the beam "reveals" things.

const SIL := Color(0.022, 0.035, 0.07)
const EYES := Color("#B8F2C8")
const WARM := Color("#FFD97A")
const CORE := Color("#FFF3C4")


## Painters position their parts with tf(), which is relative to `base`, so a
## caller can draw any of them at any place and size with begin() / end().
static var base := Transform2D.IDENTITY


static func tf(ci: CanvasItem, pos: Vector2 = Vector2.ZERO, rot: float = 0.0, scl: Vector2 = Vector2.ONE) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(rot, scl, 0.0, pos))


static func begin(ci: CanvasItem, origin: Vector2, s: float = 1.0) -> void:
	base = Transform2D(0.0, Vector2(s, s), 0.0, origin)
	tf(ci)


static func end(ci: CanvasItem) -> void:
	base = Transform2D.IDENTITY
	tf(ci)


static func poly(ci: CanvasItem, pts: Array, col: Color) -> void:
	if col.a <= 0.003:
		return
	ci.draw_colored_polygon(PackedVector2Array(pts), col)


static func shade(col: Color, lit: float, sil: Color = SIL) -> Color:
	var c := sil.lerp(col, clampf(lit, 0.0, 1.0))
	c.a = lerpf(sil.a, col.a, clampf(lit, 0.0, 1.0))
	return c


static func glow(ci: CanvasItem, pos: Vector2, radius: float, col: Color) -> void:
	ci.draw_texture_rect(DB.soft, Rect2(pos - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)


static func frame(t: float) -> float:
	return floor(t * 12.0) / 12.0       # characters animate at 12 frames a second


# ------------------------------------------------------------------ ships
## Painted facing left (bow at -x) with the waterline at y = 0.
static func ship(ci: CanvasItem, art: String, lit: float, t: float, sil: Color = SIL) -> void:
	var bob := sin(t * 1.7) * 1.5
	tf(ci, Vector2(0, bob), sin(t * 1.1) * 0.015, Vector2.ONE)
	match art:
		"skiff": _skiff(ci, lit, sil)
		"mail": _mail(ci, lit, sil)
		"whaler": _whaler(ci, lit, sil)
		"smuggler": _smuggler(ci, lit, sil)
		"hospital": _hospital(ci, lit, sil)
		"steamer": _steamer(ci, lit, t, sil)
		"ghost": _ghost(ci, lit, t)
		_: _cog(ci, lit, sil)
	tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)


static func lantern_pos(art: String) -> Vector2:
	match art:
		"skiff": return Vector2(-36, -20)
		"mail": return Vector2(-48, -26)
		"whaler": return Vector2(-88, -42)
		"smuggler": return Vector2(-62, -22)
		"hospital": return Vector2(-78, -40)
		"steamer": return Vector2(-104, -42)
	return Vector2(-70, -40)


static func ship_height(art: String) -> float:
	match art:
		"skiff": return 78.0
		"mail": return 110.0
		"whaler": return 170.0
		"smuggler": return 112.0
		"steamer": return 120.0
	return 170.0


static func _cog(ci: CanvasItem, lit: float, sil: Color, hull := Color("#8A5A3C"), hull_dark := Color("#5B3B2B"), sail := Color("#D8D3C4"), sail_dark := Color("#A9A596"), flag := Color("#8E3B3B")) -> void:
	poly(ci, [Vector2(-3, -165), Vector2(3, -165), Vector2(3, -24), Vector2(-3, -24)], shade(hull_dark, lit, sil))
	poly(ci, [Vector2(-52, -150), Vector2(50, -150), Vector2(57, -58), Vector2(-58, -58)], shade(sail, lit, sil))
	poly(ci, [Vector2(4, -150), Vector2(50, -150), Vector2(57, -58), Vector2(4, -58)], shade(sail_dark, lit, sil))
	poly(ci, [Vector2(3, -168), Vector2(30, -160), Vector2(3, -152)], shade(flag, lit, sil))
	poly(ci, [Vector2(42, -46), Vector2(74, -46), Vector2(72, -26), Vector2(42, -26)], shade(hull, lit, sil))
	poly(ci, [Vector2(-76, -30), Vector2(74, -28), Vector2(60, 6), Vector2(-54, 6)], shade(hull, lit, sil))
	poly(ci, [Vector2(-66, -12), Vector2(67, -12), Vector2(60, 6), Vector2(-54, 6)], shade(hull_dark, lit, sil))


static func _skiff(ci: CanvasItem, lit: float, sil: Color) -> void:
	poly(ci, [Vector2(-1.5, -74), Vector2(1.5, -74), Vector2(1.5, -10), Vector2(-1.5, -10)], shade(Color("#5B3B2B"), lit, sil))
	poly(ci, [Vector2(3, -72), Vector2(34, -16), Vector2(3, -16)], shade(Color("#A9A596"), lit, sil))
	poly(ci, [Vector2(-3, -62), Vector2(-3, -16), Vector2(-27, -16)], shade(Color("#D8D3C4"), lit, sil))
	poly(ci, [Vector2(-40, -14), Vector2(38, -13), Vector2(28, 4), Vector2(-27, 4)], shade(Color("#6F8FA0"), lit, sil))
	poly(ci, [Vector2(-33, -4), Vector2(33, -4), Vector2(28, 4), Vector2(-27, 4)], shade(Color("#48657A"), lit, sil))


static func _mail(ci: CanvasItem, lit: float, sil: Color) -> void:
	for mx in [-14.0, 18.0]:
		poly(ci, [Vector2(mx - 1.5, -106), Vector2(mx + 1.5, -106), Vector2(mx + 1.5, -14), Vector2(mx - 1.5, -14)], shade(Color("#3B4252"), lit, sil))
		poly(ci, [Vector2(mx + 3, -100), Vector2(mx + 28, -22), Vector2(mx + 3, -22)], shade(Color("#B9C4CC"), lit, sil))
		poly(ci, [Vector2(mx - 3, -88), Vector2(mx - 3, -22), Vector2(mx - 24, -22)], shade(Color("#E4E8EA"), lit, sil))
	poly(ci, [Vector2(-12.5, -110), Vector2(8, -104), Vector2(-12.5, -98)], shade(Color("#8FD3FF"), lit, sil))
	poly(ci, [Vector2(-54, -18), Vector2(50, -16), Vector2(38, 5), Vector2(-38, 5)], shade(Color("#34506B"), lit, sil))
	poly(ci, [Vector2(-50, -12), Vector2(47, -11), Vector2(45, -7), Vector2(-47, -8)], shade(Color("#E4E8EA"), lit, sil))
	poly(ci, [Vector2(-44, -3), Vector2(42, -3), Vector2(38, 5), Vector2(-38, 5)], shade(Color("#22384D"), lit, sil))


static func _whaler(ci: CanvasItem, lit: float, sil: Color) -> void:
	for mx in [-34.0, 30.0]:
		poly(ci, [Vector2(mx - 3, -166), Vector2(mx + 3, -166), Vector2(mx + 3, -28), Vector2(mx - 3, -28)], shade(Color("#3A2E2A"), lit, sil))
		poly(ci, [Vector2(mx - 30, -150), Vector2(mx + 30, -150), Vector2(mx + 34, -102), Vector2(mx - 34, -102)], shade(Color("#B7B0A0"), lit, sil))
		poly(ci, [Vector2(mx + 4, -150), Vector2(mx + 30, -150), Vector2(mx + 34, -102), Vector2(mx + 4, -102)], shade(Color("#8C877B"), lit, sil))
		poly(ci, [Vector2(mx - 34, -96), Vector2(mx + 34, -96), Vector2(mx + 37, -50), Vector2(mx - 37, -50)], shade(Color("#A7A192"), lit, sil))
	poly(ci, [Vector2(-92, -34), Vector2(90, -32), Vector2(74, 7), Vector2(-72, 7)], shade(Color("#3F3A40"), lit, sil))
	poly(ci, [Vector2(-90, -32), Vector2(88, -30), Vector2(86, -24), Vector2(-87, -26)], shade(Color("#8E3B3B"), lit, sil))
	poly(ci, [Vector2(-80, -10), Vector2(80, -10), Vector2(74, 7), Vector2(-72, 7)], shade(Color("#27242A"), lit, sil))
	poly(ci, [Vector2(52, -44), Vector2(86, -44), Vector2(80, -34), Vector2(56, -34)], shade(Color("#D8D3C4"), lit, sil))


static func _smuggler(ci: CanvasItem, lit: float, sil: Color) -> void:
	poly(ci, [Vector2(-8, -108), Vector2(-4, -108), Vector2(4, -12), Vector2(0, -12)], shade(Color("#22252E"), lit, sil))
	poly(ci, [Vector2(-46, -104), Vector2(36, -34), Vector2(-34, -24)], shade(Color("#454B60"), lit, sil))
	poly(ci, [Vector2(-10, -72), Vector2(36, -34), Vector2(-34, -24)], shade(Color("#343949"), lit, sil))
	poly(ci, [Vector2(-70, -16), Vector2(62, -14), Vector2(50, 5), Vector2(-52, 5)], shade(Color("#2B2F3C"), lit, sil))
	poly(ci, [Vector2(-58, -4), Vector2(56, -4), Vector2(50, 5), Vector2(-52, 5)], shade(Color("#1B1E28"), lit, sil))
	poly(ci, [Vector2(10, -26), Vector2(40, -26), Vector2(40, -15), Vector2(10, -15)], shade(Color("#3A4052"), lit, sil))


static func _hospital(ci: CanvasItem, lit: float, sil: Color) -> void:
	_cog(ci, lit, sil, Color("#DADFDF"), Color("#9DAAB0"), Color("#EEF0EC"), Color("#C4CAC8"), Color("#6FC2B4"))
	var cross := shade(Color("#3E9C90"), lit, sil)
	poly(ci, [Vector2(-34, -116), Vector2(-10, -116), Vector2(-10, -98), Vector2(-34, -98)], cross)
	poly(ci, [Vector2(-28, -128), Vector2(-16, -128), Vector2(-16, -86), Vector2(-28, -86)], cross)
	poly(ci, [Vector2(-74, -22), Vector2(72, -20), Vector2(70, -15), Vector2(-71, -16)], cross)


static func _steamer(ci: CanvasItem, lit: float, t: float, sil: Color) -> void:
	var q := frame(t)
	for i in 4:
		var age := fmod(q * 0.35 + i * 0.25, 1.0)
		var c := shade(Color(0.55, 0.6, 0.66, 0.5 * (1.0 - age)), maxf(lit, 0.25), Color(0.1, 0.13, 0.2, 0.35 * (1.0 - age)))
		ci.draw_circle(Vector2(6 + age * 70, -112 - age * 60), 9 + age * 16, c)
	poly(ci, [Vector2(-8, -104), Vector2(16, -104), Vector2(16, -52), Vector2(-8, -52)], shade(Color("#2E3445"), lit, sil))
	poly(ci, [Vector2(-8, -96), Vector2(16, -96), Vector2(16, -84), Vector2(-8, -84)], shade(Color("#8E3B3B"), lit, sil))
	poly(ci, [Vector2(-74, -56), Vector2(72, -56), Vector2(72, -30), Vector2(-74, -30)], shade(Color("#D8D3C4"), lit, sil))
	poly(ci, [Vector2(10, -56), Vector2(72, -56), Vector2(72, -30), Vector2(10, -30)], shade(Color("#B0AB9C"), lit, sil))
	poly(ci, [Vector2(-114, -34), Vector2(110, -32), Vector2(96, 7), Vector2(-98, 7)], shade(Color("#31405A"), lit, sil))
	poly(ci, [Vector2(-104, -10), Vector2(102, -10), Vector2(96, 7), Vector2(-98, 7)], shade(Color("#1F2A3D"), lit, sil))
	for i in 7:
		var x := -62.0 + i * 20.0
		poly(ci, [Vector2(x, -48), Vector2(x + 9, -48), Vector2(x + 9, -39), Vector2(x, -39)], Color(WARM, 0.9))


static func _ghost(ci: CanvasItem, lit: float, t: float) -> void:
	# The same outline as a cog, but once lit it is pale, torn and see-through.
	var a := lerpf(1.0, 0.62 + 0.1 * sin(t * 3.0), lit)
	var sil := Color(SIL, 1.0)
	var pale := Color(0.62, 0.86, 0.84, a)
	var pale_dark := Color(0.38, 0.6, 0.62, a)
	poly(ci, [Vector2(-3, -165), Vector2(3, -165), Vector2(3, -24), Vector2(-3, -24)], shade(pale_dark, lit, sil))
	if lit < 0.3:
		poly(ci, [Vector2(-52, -150), Vector2(50, -150), Vector2(57, -58), Vector2(-58, -58)], shade(pale, lit, sil))
	else:
		poly(ci, [Vector2(-52, -150), Vector2(50, -150), Vector2(54, -92), Vector2(20, -100), Vector2(-10, -84), Vector2(-56, -96)], shade(pale, lit, sil))
		poly(ci, [Vector2(-56, -90), Vector2(-14, -76), Vector2(-20, -58), Vector2(-58, -58)], shade(pale_dark, lit, sil))
		poly(ci, [Vector2(24, -92), Vector2(55, -84), Vector2(57, -58), Vector2(30, -58)], shade(pale_dark, lit, sil))
	poly(ci, [Vector2(42, -46), Vector2(74, -46), Vector2(72, -26), Vector2(42, -26)], shade(pale, lit, sil))
	poly(ci, [Vector2(-76, -30), Vector2(74, -28), Vector2(60, 6), Vector2(-54, 6)], shade(pale, lit, sil))
	poly(ci, [Vector2(-66, -12), Vector2(67, -12), Vector2(60, 6), Vector2(-54, 6)], shade(pale_dark, lit, sil))


static func wreck(ci: CanvasItem, lit: float, sil: Color = SIL) -> void:
	tf(ci, Vector2.ZERO, -0.42, Vector2.ONE)
	poly(ci, [Vector2(-3, -92), Vector2(3, -92), Vector2(3, -10), Vector2(-3, -10)], shade(Color("#5B3B2B"), lit, sil))
	poly(ci, [Vector2(4, -84), Vector2(36, -70), Vector2(40, -40), Vector2(4, -34)], shade(Color("#C9C4B4"), lit, sil))
	poly(ci, [Vector2(-56, -26), Vector2(52, -22), Vector2(40, 10), Vector2(-40, 10)], shade(Color("#7A5038"), lit, sil))
	poly(ci, [Vector2(-48, -8), Vector2(46, -6), Vector2(40, 10), Vector2(-40, 10)], shade(Color("#4E3325"), lit, sil))
	tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)
	rock(ci, Vector2(-34, 8), 30.0, lit * 0.6 + 0.4, 3)
	rock(ci, Vector2(30, 12), 22.0, lit * 0.6 + 0.4, 5)


static func rock(ci: CanvasItem, pos: Vector2, size: float, light: float, seed_value: int, tint: Color = Color("#5A6478")) -> void:
	var h := size * (0.9 + 0.3 * fmod(seed_value * 0.37, 1.0))
	var lean := size * (fmod(seed_value * 0.61, 1.0) - 0.5) * 0.5
	var lit_col := SIL.lerp(tint, light)
	var dark_col := SIL.lerp(tint.darkened(0.45), light)
	poly(ci, [pos + Vector2(-size, 0), pos + Vector2(lean, -h), pos + Vector2(size * 0.25, 0)], lit_col)
	poly(ci, [pos + Vector2(lean, -h), pos + Vector2(size, 0), pos + Vector2(size * 0.25, 0)], dark_col)
	poly(ci, [pos + Vector2(size * 0.5, 0), pos + Vector2(size * 0.95, -h * 0.5), pos + Vector2(size * 1.5, 0)], dark_col)
	poly(ci, [pos + Vector2(size * 0.2, 0), pos + Vector2(size * 0.95, -h * 0.5), pos + Vector2(size * 0.9, 0)], lit_col.darkened(0.15))


# -------------------------------------------------------------- creatures
static func eyes(ci: CanvasItem, pos: Vector2, gap: float, r: float, open: float = 1.0) -> void:
	var col := Color(EYES, 0.95)
	glow(ci, pos, r * 5.0, Color(EYES, 0.22))
	for s in [-1.0, 1.0]:
		var p := pos + Vector2(s * gap * 0.5, 0)
		poly(ci, [p + Vector2(-r, 0), p + Vector2(0, -r * open), p + Vector2(r, 0), p + Vector2(0, r * open)], col)


## nerve: 1 = bold, 0 = about to break. Posture sags as it drops.
static func drowned(ci: CanvasItem, lit: float, t: float, nerve: float, moving: bool) -> void:
	var q := frame(t)
	var cower := 1.0 - nerve
	var step := sin(q * 7.0) if moving else 0.0
	var body := shade(Color("#7C9A96"), lit)
	var dark := shade(Color("#4B6468"), lit)
	var kelp := shade(Color("#2F5A4A"), lit)
	var lean := 0.12 + cower * 0.35
	# legs
	poly(ci, [Vector2(-7, -26), Vector2(-1, -26), Vector2(-2 + step * 5, 0), Vector2(-9 + step * 5, 0)], dark)
	poly(ci, [Vector2(1, -26), Vector2(7, -26), Vector2(9 - step * 5, 0), Vector2(2 - step * 5, 0)], body)
	tf(ci, Vector2(0, -24), lean, Vector2(1, 1.0 - cower * 0.12))
	poly(ci, [Vector2(-10, -26), Vector2(10, -26), Vector2(9, 2), Vector2(-9, 2)], body)
	poly(ci, [Vector2(-10, -26), Vector2(-1, -26), Vector2(-2, 2), Vector2(-9, 2)], dark)
	poly(ci, [Vector2(-4, -26), Vector2(3, -18), Vector2(-1, -6), Vector2(-7, -12)], kelp)
	# arms: hang low when bold, come up over the face when the beam hurts
	var arm := lerpf(0.25, -2.1, cower)
	tf(ci, Vector2(0, -24) + Vector2(7, -22).rotated(lean), lean + arm + step * 0.08, Vector2.ONE)
	poly(ci, [Vector2(-3, 0), Vector2(3, 0), Vector2(2.5, 36), Vector2(-2.5, 36)], body)
	tf(ci, Vector2(0, -24) + Vector2(-7, -22).rotated(lean), lean + arm * 0.8 - step * 0.08, Vector2.ONE)
	poly(ci, [Vector2(-3, 0), Vector2(3, 0), Vector2(2.5, 34), Vector2(-2.5, 34)], dark)
	var head := Vector2(0, -24) + Vector2(3, -36).rotated(lean)
	tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)
	ci.draw_circle(head, 9.5, body)
	poly(ci, [head + Vector2(-9, -3), head + Vector2(-2, -10), head + Vector2(-4, 8), head + Vector2(-10, 12)], kelp)
	eyes(ci, head + Vector2(3, -1), 8.0, 2.6, lerpf(1.0, 0.35, cower * lit))


static func crab(ci: CanvasItem, lit: float, t: float, nerve: float, moving: bool) -> void:
	var q := frame(t)
	var body := shade(Color("#7D90A6"), lit)
	var dark := shade(Color("#4C5B70"), lit)
	var squat := lerpf(1.0, 0.6, 1.0 - nerve)
	for i in 3:
		var w := sin(q * 22.0 + i * 2.0) * (3.0 if moving else 0.0)
		for s in [-1.0, 1.0]:
			var x: float = s * (6.0 + i * 4.0)
			ci.draw_line(Vector2(x, -6 * squat), Vector2(x + s * (9.0 + w), -11 * squat), dark, 2.0)
			ci.draw_line(Vector2(x + s * (9.0 + w), -11 * squat), Vector2(x + s * (13.0 + w), 0), dark, 2.0)
	poly(ci, [Vector2(-13, -6 * squat), Vector2(-8, -14 * squat), Vector2(8, -14 * squat), Vector2(13, -6 * squat), Vector2(8, -2), Vector2(-8, -2)], body)
	poly(ci, [Vector2(0, -14 * squat), Vector2(8, -14 * squat), Vector2(13, -6 * squat), Vector2(8, -2), Vector2(0, -2)], dark)
	for s in [-1.0, 1.0]:
		poly(ci, [Vector2(s * 12, -9 * squat), Vector2(s * 21, -16 * squat), Vector2(s * 19, -7 * squat)], body)
	eyes(ci, Vector2(0, -17 * squat), 8.0, 1.8)


static func gull(ci: CanvasItem, lit: float, t: float, nerve: float, diving: bool) -> void:
	var q := frame(t)
	var flap := sin(q * (20.0 if not diving else 6.0)) * (0.7 if not diving else 0.15) - (0.5 if diving else 0.0)
	var body := shade(Color("#DDE2E6"), lit)
	var dark := shade(Color("#8C98A4"), lit)
	for s in [-1.0, 1.0]:
		var tip := Vector2(s * 30, -4).rotated(s * -flap)
		var mid := Vector2(s * 14, -6).rotated(s * -flap * 0.6)
		poly(ci, [Vector2(s * 3, -3), mid + Vector2(0, -3), tip, mid + Vector2(0, 5), Vector2(s * 3, 4)], body if s < 0 else dark)
	poly(ci, [Vector2(-12, 0), Vector2(-2, -5), Vector2(10, -1), Vector2(15, 3), Vector2(-2, 5)], body)
	poly(ci, [Vector2(-12, 0), Vector2(-18, 1), Vector2(-12, 3)], shade(Color("#C9A24A"), lit))
	eyes(ci, Vector2(-8, -1), 5.0, 1.5, lerpf(1.0, 0.5, 1.0 - nerve))


static func fog(ci: CanvasItem, lit: float, t: float, radius: float, alpha: float) -> void:
	var col := Color(0.5, 0.6, 0.7, 0.33 * alpha).lerp(Color(0.86, 0.9, 0.93, 0.5 * alpha), lit)
	for i in 7:
		var a := i * 0.9 + t * 0.12
		var off := Vector2(cos(a) * radius * 0.55, sin(a * 1.3) * radius * 0.22)
		var r := radius * (0.62 + 0.18 * sin(i * 2.1 + t * 0.3))
		ci.draw_texture_rect(DB.soft, Rect2(off - Vector2(r, r * 0.6), Vector2(r * 2.0, r * 1.2)), false, col)


static func siren(ci: CanvasItem, lit: float, t: float, nerve: float) -> void:
	var q := frame(t)
	rock(ci, Vector2(-6, 6), 34.0, 0.35 + lit * 0.5, 7)
	var skin := shade(Color("#A6C8C2"), lit)
	var skin_dark := shade(Color("#6C9390"), lit)
	var hair := shade(Color("#2D5560"), lit)
	var sway := sin(q * 2.0) * 0.06 + (1.0 - nerve) * 0.3
	# tail draped over the rock
	poly(ci, [Vector2(-4, -22), Vector2(10, -24), Vector2(34, -8), Vector2(44, -16), Vector2(42, 2), Vector2(26, 0)], skin_dark)
	tf(ci, Vector2(2, -24), sway, Vector2.ONE)
	poly(ci, [Vector2(-8, -30), Vector2(7, -30), Vector2(9, 2), Vector2(-8, 2)], skin)
	poly(ci, [Vector2(0, -30), Vector2(7, -30), Vector2(9, 2), Vector2(0, 2)], skin_dark)
	poly(ci, [Vector2(-12, -44), Vector2(4, -48), Vector2(12, -34), Vector2(10, -4), Vector2(2, -26), Vector2(-10, -28)], hair)
	ci.draw_circle(Vector2(-2, -38), 8.0, skin)
	tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)
	eyes(ci, Vector2(2, -24) + Vector2(-4, -39).rotated(sway), 7.0, 2.0, lerpf(1.0, 0.4, 1.0 - nerve))


static func hullbreaker(ci: CanvasItem, lit: float, t: float, nerve: float, latched: bool) -> void:
	var q := frame(t)
	var body := shade(Color("#62758E"), lit)
	var dark := shade(Color("#39475C"), lit)
	var rise := (6.0 if latched else 0.0) + sin(q * 3.0) * 3.0 - (1.0 - nerve) * 8.0
	poly(ci, [Vector2(-46, 2), Vector2(-30, -14 - rise), Vector2(0, -22 - rise), Vector2(30, -14 - rise), Vector2(48, 2)], body)
	poly(ci, [Vector2(0, -22 - rise), Vector2(30, -14 - rise), Vector2(48, 2), Vector2(0, 2)], dark)
	for i in 4:
		var x := -22.0 + i * 15.0
		poly(ci, [Vector2(x, -17 - rise), Vector2(x + 6, -34 - rise), Vector2(x + 11, -17 - rise)], dark)
	# jaw
	poly(ci, [Vector2(-46, 2), Vector2(-62, -8 - rise * 0.5), Vector2(-44, -10 - rise * 0.5), Vector2(-30, -6)], body)
	for i in 3:
		poly(ci, [Vector2(-58 + i * 7, -3), Vector2(-55 + i * 7, 4), Vector2(-52 + i * 7, -3)], shade(Color("#D8D3C4"), maxf(lit, 0.15)))
	eyes(ci, Vector2(-34, -12 - rise), 9.0, 2.4)


static func moth(ci: CanvasItem, lit: float, t: float, spread: float, count: int = 16) -> void:
	var q := frame(t)
	var col := shade(Color("#D6CFB6"), lit, Color(0.12, 0.15, 0.22))
	for i in count:
		var a := i * 2.399 + t * (1.2 + fmod(i * 0.37, 1.0))
		var r := spread * (0.25 + 0.75 * fmod(i * 0.618, 1.0)) * (0.8 + 0.2 * sin(t * 3.0 + i))
		var p := Vector2(cos(a) * r, sin(a * 1.4) * r * 0.7)
		var w := 5.0 * absf(sin(q * 30.0 + i))
		poly(ci, [p, p + Vector2(-5, -w), p + Vector2(-1, 2)], col)
		poly(ci, [p, p + Vector2(5, -w), p + Vector2(1, 2)], col)
	eyes(ci, Vector2.ZERO, 6.0, 1.4)


static func tall(ci: CanvasItem, lit: float, t: float, moving: bool) -> void:
	var q := frame(t)
	var body := shade(Color("#5C6878"), lit)
	var dark := shade(Color("#353E4C"), lit)
	var step := sin(q * 2.4) if moving else 0.0
	poly(ci, [Vector2(-9, -130), Vector2(-2, -130), Vector2(-3 + step * 8, 0), Vector2(-10 + step * 8, 0)], dark)
	poly(ci, [Vector2(2, -130), Vector2(9, -130), Vector2(11 - step * 8, 0), Vector2(4 - step * 8, 0)], body)
	poly(ci, [Vector2(-13, -222), Vector2(13, -222), Vector2(9, -128), Vector2(-9, -128)], body)
	poly(ci, [Vector2(-13, -222), Vector2(-1, -222), Vector2(-2, -128), Vector2(-9, -128)], dark)
	for i in 5:
		var y := -206.0 + i * 13.0
		ci.draw_line(Vector2(0, y), Vector2(10, y + 3), dark, 2.0)
	for s in [-1.0, 1.0]:
		var sw: float = step * 0.05 * s
		tf(ci, Vector2(s * 12, -218), s * -0.06 + sw, Vector2.ONE)
		poly(ci, [Vector2(-3, 0), Vector2(3, 0), Vector2(2, 150), Vector2(-2, 150)], dark if s < 0 else body)
		poly(ci, [Vector2(-2, 150), Vector2(2, 150), Vector2(5, 172), Vector2(0, 166), Vector2(-5, 172)], dark if s < 0 else body)
	tf(ci, Vector2.ZERO, 0.0, Vector2.ONE)
	poly(ci, [Vector2(-4, -224), Vector2(4, -224), Vector2(3, -236), Vector2(-3, -236)], dark)
	poly(ci, [Vector2(-9, -236), Vector2(9, -236), Vector2(7, -262), Vector2(-7, -262)], body)
	eyes(ci, Vector2(0, -250), 9.0, 3.0)


static func tentacle(ci: CanvasItem, lit: float, t: float, grown: float, nerve: float) -> void:
	var body := shade(Color("#8A9DB2"), lit)
	var dark := shade(Color("#4E5E74"), lit)
	var segs := 12
	var height := 330.0 * clampf(grown, 0.05, 1.0)
	var prev_l := Vector2(-22, 6)
	var prev_r := Vector2(22, 6)
	for i in range(1, segs + 1):
		var f := float(i) / segs
		var sway := sin(t * 2.0 + f * 4.0) * 26.0 * f + (1.0 - nerve) * 40.0 * f * f
		var c := Vector2(sway, -height * f)
		var w := lerpf(22.0, 4.0, f)
		var l := c + Vector2(-w, 0)
		var r := c + Vector2(w, 0)
		poly(ci, [prev_l, l, c, (prev_l + prev_r) * 0.5], dark)
		poly(ci, [(prev_l + prev_r) * 0.5, c, r, prev_r], body)
		if i % 2 == 0 and lit > 0.2:
			ci.draw_circle(c + Vector2(w * 0.45, w * 0.5), w * 0.22, shade(Color("#C7D2DC"), lit))
		prev_l = l
		prev_r = r


static func creature(ci: CanvasItem, art: String, lit: float, t: float, nerve: float, flag: bool) -> void:
	match art:
		"drowned": drowned(ci, lit, t, nerve, flag)
		"crab": crab(ci, lit, t, nerve, flag)
		"gull": gull(ci, lit, t, nerve, flag)
		"siren": siren(ci, lit, t, nerve)
		"hullbreaker": hullbreaker(ci, lit, t, nerve, flag)
		"moth": moth(ci, lit, t, 34.0)
		"tall": tall(ci, lit, t, flag)
		"tentacle": tentacle(ci, lit, t, 1.0, nerve)
		"fog": fog(ci, lit, t, 100.0, 1.0)


# ---------------------------------------------------------- island folk
static func keeper(ci: CanvasItem, pos: Vector2, t: float, light: float = 1.0) -> void:
	var coat := SIL.lerp(Color("#2F4A68"), light)
	var coat_dark := SIL.lerp(Color("#213650"), light)
	var skin := SIL.lerp(Color("#D9B38C"), light)
	var bob := sin(frame(t) * 2.0) * 0.8
	poly(ci, [pos + Vector2(-7, -22), pos + Vector2(-1, -22), pos + Vector2(-1, 0), pos + Vector2(-8, 0)], coat_dark)
	poly(ci, [pos + Vector2(1, -22), pos + Vector2(7, -22), pos + Vector2(8, 0), pos + Vector2(1, 0)], coat_dark)
	poly(ci, [pos + Vector2(-10, -44 + bob), pos + Vector2(10, -44 + bob), pos + Vector2(9, -18), pos + Vector2(-9, -18)], coat)
	poly(ci, [pos + Vector2(0, -44 + bob), pos + Vector2(10, -44 + bob), pos + Vector2(9, -18), pos + Vector2(0, -18)], coat_dark)
	ci.draw_circle(pos + Vector2(0, -50 + bob), 6.5, skin)
	poly(ci, [pos + Vector2(-9, -52 + bob), pos + Vector2(9, -52 + bob), pos + Vector2(6, -59 + bob), pos + Vector2(-6, -59 + bob)], SIL.lerp(Color("#D9B25F"), light))


static func cat(ci: CanvasItem, pos: Vector2, look: float, t: float, light: float = 1.0) -> void:
	var c := SIL.lerp(Color("#1A1C24"), light)
	var s := -1.0 if look < 0 else 1.0
	poly(ci, [pos + Vector2(-9, 0), pos + Vector2(-7, -13), pos + Vector2(6, -14), pos + Vector2(9, 0)], c)
	var head := pos + Vector2(s * 7, -18)
	ci.draw_circle(head, 6.0, c)
	poly(ci, [head + Vector2(-6, -2), head + Vector2(-5, -10), head + Vector2(-1, -5)], c)
	poly(ci, [head + Vector2(6, -2), head + Vector2(5, -10), head + Vector2(1, -5)], c)
	var tail := sin(frame(t) * 3.0) * 4.0
	ci.draw_polyline(PackedVector2Array([pos + Vector2(-s * 8, -3), pos + Vector2(-s * 15, -8), pos + Vector2(-s * 16 + tail * 0.3, -18 + tail * 0.2)]), c, 2.5)
	for e in [-1.0, 1.0]:
		ci.draw_circle(head + Vector2(e * 2.4 + s * 1.0, -0.5), 1.2, Color(EYES, 0.9))


# ------------------------------------------------------------------ icons
static func icon(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color) -> void:
	var u := s / 20.0
	match id:
		"oil", "whale_oil":
			poly(ci, [c + Vector2(0, -10) * u, c + Vector2(6.5, 1) * u, c + Vector2(4.5, 7) * u, c + Vector2(0, 9) * u, c + Vector2(-4.5, 7) * u, c + Vector2(-6.5, 1) * u], col)
			if id == "whale_oil":
				ci.draw_arc(c + Vector2(0, 1) * u, 11 * u, -0.6, 0.6, 8, col, 1.6 * u)
		"deep_tank":
			ci.draw_rect(Rect2(c + Vector2(-7, -9) * u, Vector2(14, 18) * u), col, false, 2 * u)
			ci.draw_rect(Rect2(c + Vector2(-5, -1) * u, Vector2(10, 8) * u), col)
		"oiled_gears":
			ci.draw_arc(c, 6.5 * u, 0, TAU, 20, col, 2.4 * u)
			ci.draw_circle(c, 2 * u, col)
			for i in 8:
				var d := Vector2.RIGHT.rotated(i * TAU / 8.0)
				ci.draw_line(c + d * 7 * u, c + d * 10 * u, col, 2.4 * u)
		"brass_shutter":
			for i in 4:
				ci.draw_rect(Rect2(c + Vector2(-9, -9 + i * 5) * u, Vector2(18, 3) * u), col)
		"foghorn":
			poly(ci, [c + Vector2(-9, -3) * u, c + Vector2(-2, -3) * u, c + Vector2(9, -9) * u, c + Vector2(9, 9) * u, c + Vector2(-2, 3) * u, c + Vector2(-9, 3) * u], col)
		"harbor_bell":
			poly(ci, [c + Vector2(-9, 6) * u, c + Vector2(-6, 2) * u, c + Vector2(-5, -5) * u, c + Vector2(0, -9) * u, c + Vector2(5, -5) * u, c + Vector2(6, 2) * u, c + Vector2(9, 6) * u], col)
			ci.draw_circle(c + Vector2(0, 8.5) * u, 2 * u, col)
		"salvage_hook":
			ci.draw_line(c + Vector2(0, -10) * u, c + Vector2(0, 2) * u, col, 2.4 * u)
			ci.draw_arc(c + Vector2(-4, 2) * u, 4 * u, 0, PI, 10, col, 2.4 * u)
			ci.draw_arc(c + Vector2(0, -8) * u, 2.5 * u, 0, TAU, 10, col, 1.6 * u)
		"cat":
			ci.draw_circle(c + Vector2(0, 2) * u, 7 * u, col)
			poly(ci, [c + Vector2(-7, 0) * u, c + Vector2(-7, -10) * u, c + Vector2(-1, -4) * u], col)
			poly(ci, [c + Vector2(7, 0) * u, c + Vector2(7, -10) * u, c + Vector2(1, -4) * u], col)
		"iron_door":
			poly(ci, [c + Vector2(-7, 10) * u, c + Vector2(-7, -4) * u, c + Vector2(-4, -9) * u, c + Vector2(4, -9) * u, c + Vector2(7, -4) * u, c + Vector2(7, 10) * u], col)
			ci.draw_circle(c + Vector2(3, 2) * u, 1.6 * u, Color(0.05, 0.07, 0.13))
		"second_wick":
			for dx in [-5.0, 5.0]:
				poly(ci, [c + Vector2(dx, -9) * u, c + Vector2(dx + 4, 2) * u, c + Vector2(dx, 7) * u, c + Vector2(dx - 4, 2) * u], col)
		"tide_charts":
			for i in 3:
				var pts := PackedVector2Array()
				for k in 9:
					pts.append(c + Vector2(-10 + k * 2.5, -6 + i * 6 + sin(k * 1.4) * 2.0) * u)
				ci.draw_polyline(pts, col, 2 * u)
		"lodestone":
			ci.draw_arc(c + Vector2(0, -1) * u, 6.5 * u, PI, TAU, 12, col, 4 * u)
			ci.draw_rect(Rect2(c + Vector2(-8.5, -1) * u, Vector2(4, 9) * u), col)
			ci.draw_rect(Rect2(c + Vector2(4.5, -1) * u, Vector2(4, 9) * u), col)
		"reroll":
			ci.draw_arc(c, 7 * u, 0.6, TAU - 0.3, 16, col, 2.4 * u)
			poly(ci, [c + Vector2(4, -9) * u, c + Vector2(10, -4) * u, c + Vector2(3, -2) * u], col)
		"coin":
			ci.draw_circle(c, 8 * u, col)
			ci.draw_circle(c, 5 * u, col.darkened(0.25))
		"glass":
			poly(ci, [c + Vector2(0, -9) * u, c + Vector2(7, -2) * u, c + Vector2(4, 8) * u, c + Vector2(-5, 7) * u, c + Vector2(-7, -3) * u], col)
		"ship":
			poly(ci, [c + Vector2(-9, 3) * u, c + Vector2(9, 3) * u, c + Vector2(6, 8) * u, c + Vector2(-6, 8) * u], col)
			poly(ci, [c + Vector2(-1, -9) * u, c + Vector2(-1, 1) * u, c + Vector2(-8, 1) * u], col)
			poly(ci, [c + Vector2(1, -7) * u, c + Vector2(7, 1) * u, c + Vector2(1, 1) * u], col)
		"flame":
			poly(ci, [c + Vector2(0, -10) * u, c + Vector2(6, 2) * u, c + Vector2(3.5, 8) * u, c + Vector2(-3.5, 8) * u, c + Vector2(-6, 2) * u], col)
		_:
			# any lens
			ci.draw_arc(c, 8 * u, 0, TAU, 24, col, 2 * u)
			poly(ci, [c + Vector2(0, -8) * u, c + Vector2(4, 0) * u, c + Vector2(0, 8) * u, c + Vector2(-4, 0) * u], Color(col, col.a * 0.6))
