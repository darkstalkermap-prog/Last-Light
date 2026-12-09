extends Node2D
## The beam: the only thing the player does at night. It turns toward the
## cursor with lag, and everything else asks it one question, `sample()`:
## "how much light is on this point?"
##
## The design document suggests a PointLight2D and an Area2D cone. Because the
## lenses split, reflect and leave afterglow, the cones are tested with plain
## angle maths instead, and drawn as additive polygons, which behaves the same
## on every renderer.

const Art := preload("res://scripts/art.gd")
const MIRROR_Y := 800.0

var angle := 0.45              # where the beam points, radians (0 = right, PI/2 = down)
var on := true                 # light is leaving the lamp room
var focus := false
var lens_id := "fresnel"
var lens: Resource
var color := 0
var range_mult := 1.0          # halved while a moth swarm sits in the beam
var level := 1.0               # visual flicker
var cursor_dist := 700.0
var beams: Array = []          # {o, a, hw, range, dmg, guide}
var trail: Array = []          # storm glass afterglow: [angle, age]
var twin_angle := PI
var fogs: Array = []           # [{pos, r}] set by the night scene
var patterns := false
var t := 0.0
var _trail_tick := 0.0


func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	z_index = 30
	set_lens(lens_id)


func set_lens(id: String) -> void:
	lens_id = id
	lens = DB.lenses[id]


func light_color() -> Color:
	if lens_id == "red":
		return Color(1.0, 0.24, 0.2)
	return Color(DB.color_info(color).hex)


func core_color() -> Color:
	if lens_id == "red":
		return Color(1.0, 0.6, 0.55)
	return Color(DB.color_info(color).core)


## Turns toward `want` at `speed` radians a second. The lag is the skill test.
func step(delta: float, want: float, speed: float) -> void:
	t += delta
	var diff := angle_difference(angle, want)
	var s := speed * delta
	angle = wrapf(angle + clampf(diff, -s, s), -PI, PI)
	twin_angle = wrapf(twin_angle + delta * 0.62, -PI, PI)
	if lens_id == "storm":
		for e in trail:
			e[1] += delta
		while trail.size() > 0 and trail[0][1] > 2.0:
			trail.pop_front()
		_trail_tick -= delta
		if on and _trail_tick <= 0.0:
			_trail_tick = 0.05
			trail.append([angle, 0.0])
	elif trail.size() > 0:
		trail.clear()
	rebuild()
	queue_redraw()


func rebuild() -> void:
	beams.clear()
	if not on:
		return
	var o := DB.LAMP
	var hw := deg_to_rad(lens.cone_deg) * 0.5 * (float(DB.bal.focus_cone_mult) if focus else 1.0)
	var dmg: float = lens.damage_mult * (float(DB.bal.focus_damage_mult) if focus else 1.0)
	var guide: float = lens.guide_mult
	var reach := float(DB.bal.beam_range) * range_mult
	match lens_id:
		"split":
			for off in [-20.0, 20.0]:
				_add(o, angle + deg_to_rad(off), hw, reach, dmg, guide)
		"mirror":
			_add(o, angle, hw, reach, dmg, guide)
			var dir := Vector2.from_angle(angle)
			if dir.y > 0.08:
				var d := (MIRROR_Y - o.y) / dir.y
				var hit := o + dir * d
				if d < reach and hit.x > 0.0 and hit.x < 1920.0:
					_add(hit, -angle, hw, reach - d, dmg * 0.5, guide * 0.5)
		"twin":
			_add(o, angle, hw, reach, dmg, guide)
			_add(o, twin_angle, hw, reach, dmg * 0.3, guide * 0.3)
		_:
			_add(o, angle, hw, reach, dmg, guide)


func _add(o: Vector2, a: float, hw: float, reach: float, dmg: float, guide: float) -> void:
	# fog banks stop the beam a little way into the bank
	var dir := Vector2.from_angle(a)
	for f in fogs:
		var rel: Vector2 = f.pos - o
		var along := rel.dot(dir)
		if along > 0.0 and absf(rel.cross(dir)) < float(f.r) * 0.75:
			reach = minf(reach, along + float(f.r) * 0.3)
	beams.append({"o": o, "a": a, "hw": hw, "range": reach, "dmg": dmg, "guide": guide})


## Light falling on a round target. Returns (lit 0..1, damage multiplier,
## guidance multiplier). Colour and wick are applied by the caller.
func sample(p: Vector2, r: float) -> Vector3:
	var out := Vector3.ZERO
	if not on:
		return out
	for b in beams:
		var v: Vector2 = p - b.o
		var d := v.length()
		if d > float(b.range) + r:
			continue
		var off := absf(angle_difference(b.a, v.angle()))
		if off <= float(b.hw) + atan2(r, maxf(d, 1.0)):
			out.x = 1.0
			out.y = maxf(out.y, b.dmg)
			out.z = maxf(out.z, b.guide)
	if out.x < 1.0 and trail.size() > 0:
		var v2 := p - DB.LAMP
		var d2 := v2.length()
		if d2 <= float(DB.bal.beam_range) * range_mult + r:
			var hw := deg_to_rad(lens.cone_deg) * 0.5 + atan2(r, maxf(d2, 1.0))
			var a2 := v2.angle()
			for e in trail:
				if absf(angle_difference(e[0], a2)) <= hw:
					var k: float = 0.65 * (1.0 - float(e[1]) / 2.0)
					out.x = maxf(out.x, k)
					out.y = maxf(out.y, lens.damage_mult * k)
					out.z = maxf(out.z, lens.guide_mult * k)
	return out


func _cone(o: Vector2, a: float, hw: float, reach: float, near: Color, far: Color) -> void:
	# bright near the lamp, fading to nothing at the end of its reach
	var d1 := Vector2.from_angle(a - hw)
	var d2 := Vector2.from_angle(a + hw)
	var r1 := reach * 0.7
	var zero := Color(far, 0.0)
	draw_polygon(PackedVector2Array([o, o + d1 * r1, o + d2 * r1]), PackedColorArray([near, far, far]))
	draw_polygon(PackedVector2Array([o + d1 * r1, o + d1 * reach, o + d2 * reach, o + d2 * r1]), PackedColorArray([far, zero, zero, far]))


func _draw() -> void:
	var col := light_color()
	var core := core_color()
	# afterglow first, so the live beam sits on top
	var n := trail.size()
	for i in range(0, n, 3):
		var e: Array = trail[i]
		var k: float = (1.0 - float(e[1]) / 2.0) * 0.07 * level
		_cone(DB.LAMP, e[0], deg_to_rad(lens.cone_deg) * 0.5, float(DB.bal.beam_range) * range_mult, Color(col, k), Color(col, k * 0.3))
	for b in beams:
		var o: Vector2 = b.o
		var a: float = b.a
		var hw: float = b.hw
		var reach: float = b.range
		var strength: float = level * clampf(0.45 + float(b.dmg) * 0.3 + float(b.guide) * 0.25, 0.35, 1.0)
		if lens_id == "red":
			strength = level * 0.9
		# a soft cone with a hard bright core
		for k in 4:
			var spread := 1.0 + (k + 1) * 0.3
			_cone(o, a, hw * spread + 0.006 * (k + 1), reach, Color(col, 0.05 * strength), Color(col, 0.016 * strength))
		_cone(o, a, hw, reach, Color(col, 0.3 * strength), Color(col, 0.1 * strength))
		_cone(o, a, hw * 0.42, reach, Color(core, 0.5 * strength), Color(core, 0.12 * strength))
		var dir := Vector2.from_angle(a)
		var side := dir.orthogonal()
		# dust drifting in the light
		for i in 22:
			var u := fmod(i * 0.137 + t * (0.015 + 0.01 * fmod(i * 0.61, 1.0)), 1.0)
			var d := 60.0 + u * minf(reach, 1300.0) * 0.9
			var w := tan(hw) * d * (fmod(i * 0.731, 1.0) * 2.0 - 1.0) * 0.9
			var p := o + dir * d + side * (w + sin(t * 0.9 + i) * 4.0)
			draw_circle(p, 1.6 + fmod(i * 0.37, 1.0) * 1.6, Color(core, 0.2 * strength * (1.0 - u * 0.6)))
		if patterns:
			# colour-blind patterns: amber is barred, blue is dotted, white is plain
			if color == 1:
				var d := 120.0
				while d < reach:
					var w := tan(hw) * d
					draw_line(o + dir * d - side * w, o + dir * d + side * w, Color(core, 0.3 * strength), 3.0)
					d += 90.0
			elif color == 2:
				var d := 100.0
				while d < reach:
					draw_circle(o + dir * d, 5.0, Color(core, 0.45 * strength))
					d += 60.0
		# the bright streak the beam leaves on the water
		if b.o == DB.LAMP:
			var spot := o + dir * clampf(cursor_dist, 200.0, reach)
			if spot.y > DB.HORIZON + 14.0:
				var w := 70.0 + tan(hw) * cursor_dist * 2.2
				draw_set_transform(spot, 0.0, Vector2(1.0, 0.22))
				Art.glow(self, Vector2.ZERO, w, Color(col, 0.34 * strength))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_set_transform(o, 0.0, Vector2(1.0, 0.25))
			Art.glow(self, Vector2.ZERO, 80.0, Color(col, 0.5 * strength))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
