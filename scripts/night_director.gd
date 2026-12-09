extends Node
## Reads tonight's budget, wick and weather and schedules every spawn: three
## waves at 30, 90 and 140 seconds, a trickle between them, and the ships.

var night: Node
var events: Array = []         # {t, kind, id, side}
var ships_left: Array = []
var next_ship := 4.0
var ship_gap := 20.0
var wave_index := 0


func setup(p_night: Node) -> void:
	night = p_night
	var bal: Resource = DB.bal
	var rng: RandomNumberGenerator = RunState.rng
	var fc: Dictionary = RunState.forecast()
	_schedule_waves(0.0)
	if fc.weather == "fog":
		for at in [18.0, 72.0, 126.0]:
			events.append({"t": at, "kind": "creature", "id": "fog", "side": 0.0})
	for i in int(fc.ghosts):
		events.append({"t": rng.randf_range(35.0, 135.0), "kind": "ship", "id": "ghost", "side": 0.0})
	ships_left = RunState.ship_list().duplicate()
	var n := maxi(ships_left.size(), 1)
	if fc.boss:
		ship_gap = 17.0         # the last night has no ships after the first minute
	else:
		ship_gap = clampf(138.0 / n, 7.0, float(bal.ship_interval_max))
	events.sort_custom(func(a, b): return a.t < b.t)


func _schedule_waves(after: float) -> void:
	var bal: Resource = DB.bal
	var rng: RandomNumberGenerator = RunState.rng
	var waves: Array = RunState.waves_for()
	var times: Array = bal.wave_times
	for i in 3:
		if float(times[i]) <= after:
			continue
		var j := 0
		for id in waves[i]:
			events.append({"t": float(times[i]) + j * 1.6, "kind": "creature", "id": id, "side": 0.0})
			j += 1
	for id in waves[3]:
		var at := rng.randf_range(12.0, 172.0)
		for w in times:
			if absf(at - float(w)) < 9.0:
				at += 14.0
		if at > after:
			events.append({"t": at, "kind": "creature", "id": id, "side": 0.0})


## The Second wick fitting changes the wick mid-night: the waves still to come
## are rescheduled for the new budget, and the ship queue grows or shrinks.
func rewick(old_wick: int, new_wick: int) -> void:
	var kept: Array = []
	for e in events:
		if e.kind != "creature" or e.id == "fog" or e.t <= night.time + 0.5 or e.has("extra"):
			kept.append(e)
	events = kept
	_schedule_waves(night.time + 0.5)
	events.sort_custom(func(a, b): return a.t < b.t)
	var diff := int(DB.wick(new_wick).ships) - int(DB.wick(old_wick).ships)
	while diff < 0 and ships_left.size() > 0:
		ships_left.pop_back()
		diff += 1
	while diff > 0:
		ships_left.append("cog" if RunState.rng.randf() < 0.6 else "skiff")
		diff -= 1


func add_extra(id: String, delay: float) -> void:
	events.append({"t": night.time + delay, "kind": "creature", "id": id, "side": 0.0, "extra": true})
	events.sort_custom(func(a, b): return a.t < b.t)


func _pick_side() -> float:
	# creatures prefer the side of the island the beam is pointing away from
	var beam_right: bool = cos(night.beam.angle) > 0.0
	var away := -1.0 if beam_right else 1.0
	return away if RunState.rng.randf() < 0.75 else -away


func _process(_delta: float) -> void:
	if night == null or night.ended:
		return
	var now: float = night.time
	for e in events:
		if e.kind == "creature" and float(e.side) == 0.0 and e.t - now <= 4.0:
			e.side = _pick_side()
	while events.size() > 0 and events[0].t <= now:
		var e: Dictionary = events.pop_front()
		if e.kind == "creature":
			night.spawn_creature(e.id, e.side if float(e.side) != 0.0 else _pick_side())
		elif night.sailing_count() < int(DB.bal.max_ships_on_screen):
			night.spawn_ship(e.id)
		else:
			e.t = now + 3.0
			events.append(e)
			events.sort_custom(func(a, b): return a.t < b.t)
			break
	if ships_left.size() > 0 and now >= next_ship:
		var limit: float = 62.0 if RunState.forecast().boss else float(DB.bal.night_length) - 42.0
		if now > limit:
			ships_left.clear()
		elif night.sailing_count() < int(DB.bal.max_ships_on_screen):
			night.spawn_ship(ships_left.pop_front())
			next_ship = now + ship_gap * RunState.rng.randf_range(0.85, 1.15)


## For the keeper's cat: the side of the next creature due within `seconds`.
func next_side(seconds: float) -> float:
	for e in events:
		if e.kind == "creature" and e.id != "fog" and e.t - night.time <= seconds:
			return float(e.side)
	return 0.0


func next_wave_in() -> float:
	for w in DB.bal.wave_times:
		if float(w) > night.time:
			return float(w) - night.time
	return -1.0
