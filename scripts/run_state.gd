extends Node
## Autoload "RunState": fuel, coin, loadout, night number and everything else
## that lives for one run. Also owns the rules of the day (shop, actions), the
## dusk forecast and the dawn tally, so the scenes stay thin.

const SHIP_FIRST := ["Maren", "Patient", "Grey", "Saint", "Lucky", "Widow", "North", "Silver", "Old", "Fair",
	"Bright", "Quiet", "Black", "Morning", "Salt", "Little", "Proud", "Winter", "Lady", "Blue"]
const SHIP_LAST := ["Anne", "Gull", "Mercy", "Harbour", "Tide", "Petrel", "Rose", "Lantern", "Heron", "Promise",
	"Ellen", "Star", "Venture", "Margaret", "Kestrel", "Dory", "Hope", "Brine", "Agnes", "Swan"]

const LETTERS := [
	["From the Harbour Office", "Keeper,\n\nYour posting to Wick Rock is confirmed for one week. Your predecessor's last report was dated the third. When the supply boat called, the lamp was lit, the door was open and the kettle was still warm.\n\nHis logbook is yours now. We would be glad of any pages you can add to it."],
	["From a sister", "To whoever keeps the light now,\n\nMy brother Tomas kept Wick Rock before you. He wrote to me every week and then he did not. If you find his pipe, or his good boots, I would like them back. If you find him, tell him supper is on.\n\nHe said the sea out there was patient. I did not like how he said it."],
	["From the Chart Office", "Sir or Madam,\n\nBe advised that Wick Rock is to be removed from the next edition of the coastal charts. The soundings taken off your island no longer agree with one another. Two surveys a month apart differ by forty fathoms.\n\nWe cannot print a depth that will not hold still."],
	["From the master of the Grey Petrel", "Keeper,\n\nMy thanks for the light on Tuesday night. You will think me foolish, but my mate and I both saw a second light under yours. Pale, and very large, and deep down. It kept pace with your beam the way a cat watches a string.\n\nWe did not look at it long."],
	["From a keeper's widow", "Dear keeper,\n\nMy husband had the Rock thirty years ago. He used to say the lamp was never there to show ships the rock. It was there to show the rock was still kept. That something should see a light in the window and decide to wait another night.\n\nBurn it low when you can. Bright things get looked at."],
	["From the Harbour Office", "Keeper,\n\nSeveral masters report that things come ashore at Wick Rock when the lamp burns high. We are told they go for the oil and for nothing else. We would not ask you to burn dim, since the ships need you. We only note that every keeper before you was asked the same thing, and each chose differently."],
	["From a child", "DEAR LIGHTHOUSE,\n\nMy father is on the mail packet and he says you are the last light there is. I saw you from the harbour wall. You blinked at me so I blinked back.\n\nFather says lighthouses do not blink. But something did."],
	["From the Lighthouse Board", "Keeper,\n\nIn answer to your predecessor's question: the tower was raised in 1811 on foundations a good deal older. The first keeper's journal mentions a well beneath the oil store. He writes that he dropped a lantern down it to find the bottom, and the lantern went out, and then, very far down, opened again.\n\nWe have no record of the well being filled."],
	["A letter never posted", "Whoever comes after,\n\nIt looks up because we look down. I have counted. It comes a little nearer each night, and on the seventh it rises to see what the light is.\n\nDo not let the beam rest. It follows where you look. When it closes, wait. When it opens, give it everything you have, right in the black of it.\n\nI am going down to see. — T."],
	["From the Harbour Office", "Keeper,\n\nThe relief boat will call at Wick Rock on the eighth morning, if a light still shows. If it does not, we will send a new keeper and a new logbook, as we always have.\n\nThe sea remembers every one of you. We only keep the names."],
]

const HINTS := [
	"The water off the east reef is warmer than it should be.",
	"I sounded the channel at noon. The lead line came up cut.",
	"The things that come ashore do not want me. Only the oil.",
	"There is a pale patch under the swell that does not move with the tide.",
	"The old log says: bright things get looked at.",
	"I dreamed the island was a lid.",
	"Counted the Drowned tonight. Some wore keepers' coats.",
	"The gulls will not land on the south rocks any more.",
	"When I shutter the lamp I can feel it lose interest. It is very like relief.",
	"The tide went out further than the tide goes. I did not look at what it left.",
	"Whatever is down there, it blinked. I am almost sure it blinked.",
	"Seven nights. They all say seven. Nobody says what comes on the eighth.",
]

var active := false
var mode := "standard"      # standard, long, daily
var tide := 0
var seed_value := 0
var rng := RandomNumberGenerator.new()
var night := 1
var fuel := 80.0
var coin := 0
var cracks := 0
var trust := 0
var wick := 1
var color := 0
var lane := "east"
var lens := "fresnel"
var lenses: Array = ["fresnel"]
var fittings: Array = []    # {id, on, blessed}
var tend := false
var wrecks: Array = []      # {name, type, x, y, salvaged}
var mail := 0
var chapel_used := false
var ap := 3
var shop := {}
var forecasts: Array = []
var forecast_pick := 0
var last_night := {}
var stats := {}
var over := false
var won := false
var daily_date := ""


# ------------------------------------------------------------------ setup
func start_run(p_mode: String, p_tide: int, start_lens: String = "fresnel", start_fitting: String = "") -> void:
	active = true
	over = false
	won = false
	mode = p_mode
	tide = p_tide if p_mode == "standard" else 0
	daily_date = Time.get_date_string_from_system()
	seed_value = hash("wick-rock-" + daily_date) if mode == "daily" else int(randi())
	rng.seed = seed_value
	night = 1
	fuel = 60.0 if tide_on("short_measure") else float(DB.bal.fuel_start)
	coin = int(DB.bal.dock_start_coin) if MetaState.has("dock") else 0
	cracks = 1 if tide_on("old_stone") else 0
	trust = 0
	wick = 1
	color = 0
	lane = "east"
	lens = start_lens
	lenses = [start_lens]
	fittings = []
	if start_fitting != "":
		fittings.append({"id": start_fitting, "on": true, "blessed": false})
	tend = false
	wrecks = []
	mail = 0
	chapel_used = false
	last_night = {}
	stats = {"saved": 0, "lost": 0, "lost_names": [], "wick_counts": [0, 0, 0], "nights": 0, "glass": 0,
		"door_hits": 0, "banished": 0, "coin": 0}
	MetaState.runs += 1
	begin_day()


func tide_on(rule: String) -> bool:
	var tides: Array = DB.bal.tides
	for i in mini(tide, tides.size()):
		if tides[i].id == rule:
			return true
	return false


func is_boss_night() -> bool:
	return mode != "long" and night == 7


func night_info() -> Dictionary:
	if mode == "long" and night >= 7:
		var base: Dictionary = DB.bal.nights[5].duplicate()
		base.budget = float(base.budget) * pow(float(DB.bal.long_watch_growth), night - 6)
		base.name = "Black Water, %d fathoms" % (night * 100)
		return base
	return DB.night_info(night)


func total_nights_label() -> String:
	return "Night %d" % night


# ------------------------------------------------------------------- day
func begin_day() -> void:
	ap = int(DB.bal.action_points) - (1 if tide_on("short_days") else 0)
	tend = false
	forecast_pick = 0
	forecasts = [_make_forecast()]
	if MetaState.has("signal_mast") and not is_boss_night():
		forecasts.append(_make_forecast())
	_stock_shop(false)
	shop.rerolls = 0
	shop.free_rerolls = 0
	MetaState.saved_run = to_dict()
	MetaState.save_game()


func _stock_shop(keep_counts: bool) -> void:
	var rerolls: int = shop.get("rerolls", 0) if keep_counts else 0
	var free: int = shop.get("free_rerolls", 0) if keep_counts else 0
	var pool: Array = []
	for id in MetaState.pool_fittings:
		if not has_fitting(id) and DB.fittings.has(id):
			pool.append(id)
	for id in DB.fitting_order:
		var f: Resource = DB.fittings[id]
		if f.needs_building != "" and MetaState.has(f.needs_building) and not pool.has(id) and not has_fitting(id):
			pool.append(id)
	_shuffle(pool)
	var count: int = int(DB.bal.shop_fittings) + (1 if MetaState.has("dock") else 0)
	var mark := 1.25 if tide_on("lean_stock") else 1.0
	var offers: Array = []
	for id in pool.slice(0, count):
		var price := int(round(clampf(DB.fittings[id].price * rng.randf_range(0.88, 1.12), 40, 80) * mark))
		offers.append({"id": id, "price": price, "sold": false})
	var lens_offer := {}
	if night >= int(DB.bal.lens_shop_from_day):
		var lpool: Array = []
		for id in MetaState.pool_lenses:
			if not lenses.has(id):
				lpool.append(id)
		if lpool.size() > 0:
			var lid: String = lpool[rng.randi() % lpool.size()]
			lens_offer = {"id": lid, "price": int(round(clampf(DB.lenses[lid].price, 90, 120) * mark)), "sold": false}
	shop = {"fittings": offers, "lens": lens_offer, "rerolls": rerolls, "free_rerolls": free}


func oil_price() -> int:
	return 2 if tide_on("dear_oil") else int(DB.bal.oil_price)


func reroll_cost() -> int:
	if int(shop.get("free_rerolls", 0)) > 0:
		return 0
	return int(DB.bal.reroll_base) + int(DB.bal.reroll_step) * int(shop.get("rerolls", 0))


func reroll() -> bool:
	var cost := reroll_cost()
	if coin < cost:
		return false
	coin -= cost
	if int(shop.free_rerolls) > 0:
		shop.free_rerolls = int(shop.free_rerolls) - 1
	else:
		shop.rerolls = int(shop.rerolls) + 1
	_stock_shop(true)
	return true


func buy_oil(units: int) -> int:
	var room := int(floor(tank() - fuel + 0.001))
	var n: int = mini(mini(units, room), coin / oil_price())
	if n <= 0:
		return 0
	coin -= n * oil_price()
	fuel = minf(fuel + n, tank())
	return n


func buy_fitting(i: int) -> bool:
	var o: Dictionary = shop.fittings[i]
	if o.sold or coin < int(o.price):
		return false
	coin -= int(o.price)
	o.sold = true
	add_fitting(o.id, false)
	return true


func buy_lens() -> bool:
	var o: Dictionary = shop.lens
	if o.is_empty() or o.sold or coin < int(o.price):
		return false
	coin -= int(o.price)
	o.sold = true
	lenses.append(o.id)
	lens = o.id
	MetaState.unlock_lens(o.id)
	return true


func add_fitting(id: String, blessed: bool) -> void:
	fittings.append({"id": id, "on": equipped().size() < 3, "blessed": blessed})


func sell_value_fitting(i: int) -> int:
	return int(DB.fittings[fittings[i].id].price * float(DB.bal.sell_fraction))


func sell_fitting(i: int) -> bool:
	if fittings[i].blessed:
		return false
	coin += sell_value_fitting(i)
	fittings.remove_at(i)
	fuel = minf(fuel, tank())
	return true


func sell_lens(id: String) -> bool:
	if id == lens or lenses.size() <= 1 or id == "fresnel":
		return false
	coin += int(DB.lenses[id].price * float(DB.bal.sell_fraction))
	lenses.erase(id)
	return true


func toggle_fitting(i: int) -> void:
	if fittings[i].on:
		fittings[i].on = false
	elif equipped().size() < 3:
		fittings[i].on = true
	fuel = minf(fuel, tank())


func has_fitting(id: String) -> bool:
	for f in fittings:
		if f.id == id:
			return true
	return false


## True when the fitting is owned and switched on.
func fit(id: String) -> bool:
	for f in fittings:
		if f.id == id and f.on:
			return true
	return false


func equipped() -> Array:
	var out: Array = []
	for f in fittings:
		if f.on:
			out.append(f.id)
	return out


func tank() -> float:
	return float(DB.bal.tank_start) + (40.0 if fit("deep_tank") else 0.0)


func open_wrecks() -> Array:
	var out: Array = []
	for i in wrecks.size():
		if not wrecks[i].salvaged:
			out.append(i)
	return out


func act_salvage() -> String:
	var open := open_wrecks()
	if ap <= 0 or open.is_empty():
		return ""
	ap -= 1
	var lines: Array = []
	var n := 2 if MetaState.has("boathouse") else 1
	for k in mini(n, open.size()):
		var w: Dictionary = wrecks[open[k]]
		w.salvaged = true
		var gain := rng.randi_range(int(DB.bal.salvage_min), int(DB.bal.salvage_max))
		var hook := fit("salvage_hook")
		if hook:
			gain *= 2
		coin += gain
		stats.coin += gain
		var line := "The %s gave up %d coin" % [w.name, gain]
		if hook or rng.randf() < float(DB.bal.salvage_fitting_chance):
			var found := _random_find()
			if found != "":
				line += " and a %s" % found
		lines.append(line + ".")
	return "\n".join(lines)


## A fitting (sometimes a lens) pulled from a wreck or given as a blessing.
## Finding something for the first time adds it to the shop pool for good.
func _random_find(blessed: bool = false) -> String:
	if not blessed and rng.randf() < 0.22:
		var lpool: Array = []
		for id in DB.lens_order:
			if not lenses.has(id) and not MetaState.pool_lenses.has(id):
				lpool.append(id)
		if lpool.size() > 0:
			var lid: String = lpool[rng.randi() % lpool.size()]
			lenses.append(lid)
			MetaState.unlock_lens(lid)
			return DB.lenses[lid].display_name + " (new lens)"
	var pool: Array = []
	var fresh: Array = []
	for id in DB.fitting_order:
		if has_fitting(id):
			continue
		pool.append(id)
		if not MetaState.pool_fittings.has(id):
			fresh.append(id)
	if pool.is_empty():
		return ""
	var pick: String = pool[rng.randi() % pool.size()]
	if fresh.size() > 0 and rng.randf() < 0.6:
		pick = fresh[rng.randi() % fresh.size()]
	var is_new := MetaState.unlock_fitting(pick)
	add_fitting(pick, blessed)
	return DB.fittings[pick].display_name + (" (new)" if is_new else "")


func act_repair() -> bool:
	if ap <= 0 or cracks <= 0:
		return false
	ap -= 1
	cracks -= 1
	return true


func kelp_amount() -> float:
	return float(DB.bal.kelp_fuel_garden) if MetaState.has("kelp_garden") else float(DB.bal.kelp_fuel)


func act_kelp() -> bool:
	if ap <= 0 or fuel >= tank():
		return false
	ap -= 1
	fuel = minf(fuel + kelp_amount(), tank())
	return true


func act_tend() -> bool:
	if ap <= 0 or tend:
		return false
	ap -= 1
	tend = true
	return true


func act_mail() -> Dictionary:
	if mail <= 0:
		return {}
	mail -= 1
	shop.free_rerolls = int(shop.get("free_rerolls", 0)) + 1
	var i: int = MetaState.letters_read % LETTERS.size()
	MetaState.letters_read += 1
	var letter := {"title": LETTERS[i][0], "text": LETTERS[i][1]}
	MetaState.add_page(letter.title, letter.text, "letter")
	MetaState.save_game()
	return letter


# ------------------------------------------------------------- forecast
func forecast() -> Dictionary:
	return forecasts[clampi(forecast_pick, 0, forecasts.size() - 1)]


func ship_count(w: int = -1) -> int:
	if w < 0:
		w = wick
	var info := night_info()
	var lane_delta := int(DB.bal.west_ship_delta) if lane == "west" else 0
	return maxi(int(DB.bal.trust_min_ships), int(info.ships) + trust + int(DB.wick(w).ships) + lane_delta)


func harbor_trust() -> int:
	return maxi(int(DB.bal.trust_min_ships), int(night_info().ships) + trust)


func ship_list(w: int = -1) -> Array:
	var all: Array = forecast().ships
	return all.slice(0, mini(ship_count(w), all.size()))


func budget(w: int = -1) -> float:
	if w < 0:
		w = wick
	return float(forecast().budget) * wick_budget(w)


## Creature budget multiplier from the wick and the lane.
func wick_budget(w: int) -> float:
	return float(DB.wick(w).budget) * (float(DB.bal.west_budget_mult) if lane == "west" else 1.0)


## The creatures of each wave for a wick setting: [[wave 1], [wave 2], [wave 3], [trickle]].
func waves_for(w: int = -1) -> Array:
	if w < 0:
		w = wick
	var fc := forecast()
	var mult := wick_budget(w)
	var shares: Array = DB.bal.wave_shares.duplicate()
	shares.append(DB.bal.trickle_share)
	var out: Array = []
	for i in 4:
		var limit: float = float(fc.budget) * float(shares[i]) * mult
		var spent := 0.0
		var picked: Array = []
		for id in fc.waves[i]:
			var c := creature_cost(id)
			if picked.size() > 0 and spent + c > limit + 0.01:
				break
			picked.append(id)
			spent += c
		out.append(picked)
	return out


func creature_cost(id: String) -> float:
	var c: Resource = DB.creatures[id]
	return float(c.cost) * int(c.pack)


func _make_forecast() -> Dictionary:
	var info := night_info()
	var boss := is_boss_night()
	var weather := "clear"
	if not boss:
		var r := rng.randf()
		if night == 6 or (mode == "long" and night > 6 and r > 0.7):
			weather = "moonless"
		elif night >= 4 and r < 0.25:
			weather = "storm"
		elif night >= 2 and r < 0.55:
			weather = "fog"
	# Ships: enough for the brightest wick, the dimmer settings use a prefix.
	var want := int(info.ships) + maxi(trust, 0) + 3
	var types: Array = []
	var counts := {}
	for id in DB.ship_order:
		var s: Resource = DB.ships[id]
		if s.weight > 0.0 and s.first_night <= night:
			types.append(s)
			if s.first_night == night and night > 1:
				counts[id] = 1
	var list: Array = counts.keys()
	var guard := 0
	while list.size() < want and guard < 400:
		guard += 1
		var s: Resource = _weighted(types)
		if int(counts.get(s.id, 0)) >= int(s.max_per_night):
			continue
		counts[s.id] = int(counts.get(s.id, 0)) + 1
		list.append(s.id)
	_shuffle(list)
	var ghosts := 0
	if night >= 4 and not boss:
		ghosts = 1 + (1 if night >= 6 and rng.randf() < 0.6 else 0)
	# Creatures.
	var pool: Array = []
	for id in DB.creature_order:
		var c: Resource = DB.creatures[id]
		if c.weight > 0.0 and c.first_night <= night:
			pool.append(c)
	var certain: String = _weighted(pool).id
	for c in pool:
		if c.first_night == night and night > 1 and rng.randf() < 0.75:
			certain = c.id
	var talls := 0
	if night >= int(DB.creatures["tall"].first_night) and not boss:
		talls = 2 if tide_on("two_tall") else 1
		if night == int(DB.creatures["tall"].first_night):
			certain = "tall"
	var base := float(info.budget) * (1.2 if tide_on("restless") else 1.0)
	var shares: Array = DB.bal.wave_shares.duplicate()
	shares.append(DB.bal.trickle_share)
	var limits := {"siren": 2, "fog": 2, "hullbreaker": 3, "moth": 3}
	var used := {}
	var waves: Array = []
	for i in 4:
		var cap: float = base * 1.5 * float(DB.bal.west_budget_mult) * float(shares[i])
		var spent := 0.0
		var wave: Array = []
		if i == 1 and talls >= 1:
			wave.append("tall")
			spent += creature_cost("tall") * 0.5
		if i == 2 and talls >= 2:
			wave.append("tall")
			spent += creature_cost("tall") * 0.5
		if i == 0 and certain != "tall":
			wave.append(certain)
			spent += creature_cost(certain)
			used[certain] = 1
		var tries := 0
		while tries < 60:
			tries += 1
			var c: Resource = _weighted(pool)
			if i == 3 and not (c.id in ["drowned", "gull", "crab"]):
				continue
			if limits.has(c.id) and int(used.get(c.id, 0)) >= int(limits[c.id]):
				continue
			var cost := creature_cost(c.id)
			if spent + cost > cap + 0.01:
				continue
			wave.append(c.id)
			spent += cost
			used[c.id] = int(used.get(c.id, 0)) + 1
		waves.append(wave)
	return {"weather": weather, "ships": list, "ghosts": ghosts, "certain": certain, "waves": waves,
		"budget": base, "boss": boss}


func _weighted(items: Array) -> Resource:
	var total := 0.0
	for it in items:
		total += float(it.weight)
	var r := rng.randf() * total
	for it in items:
		r -= float(it.weight)
		if r <= 0.0:
			return it
	return items[items.size() - 1]


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


func ship_name() -> String:
	return "%s %s" % [SHIP_FIRST[rng.randi() % SHIP_FIRST.size()], SHIP_LAST[rng.randi() % SHIP_LAST.size()]]


func describe_ships(list: Array) -> String:
	var counts := {}
	for id in list:
		counts[id] = int(counts.get(id, 0)) + 1
	var parts: Array = []
	for id in DB.ship_order:
		if counts.has(id):
			var s: Resource = DB.ships[id]
			var n: int = counts[id]
			var label: String = s.plural if n > 1 else s.display_name.to_lower()
			parts.append("%d %s" % [n, label.replace("merchant ", "").replace("fishing ", "").replace("passenger ", "")])
	return ", ".join(parts)


# ------------------------------------------------------------ dawn tally
## Called by the night scene when dawn comes (or the lamp goes out).
## result: {ships: [{name, type, outcome}], fuel_burned, door_hits, boss, died}
func finish_night(result: Dictionary) -> void:
	var lines: Array = []
	var income := 0
	var saved := 0
	var lost := 0
	var trust_loss := 0
	var glass := 0
	var blessings: Array = []
	wrecks = []
	var pay_mult := 0.8 if tide_on("hard_bargain") else 1.0
	for s in result.ships:
		var data: Resource = DB.ships[s.type]
		var title := "%s, %s" % [s.name, data.display_name.to_lower()]
		match s.outcome:
			"saved":
				saved += 1
				var pay := int(round(data.pay * pay_mult))
				income += pay
				var note := "saved   +%d coin" % pay
				if data.special == "mail":
					mail += 1
					note += "   mail"
				if data.special == "hospital":
					var b := _random_find(true)
					note = "saved   blessing: " + (b if b != "" else "a prayer")
					if b != "":
						blessings.append(b)
				lines.append({"text": title, "note": note, "good": true})
			"lost":
				lost += 1
				trust_loss += 2 if data.special == "steamer" else 1
				stats.lost_names.append(s.name)
				wrecks.append({"name": s.name, "type": s.type, "x": s.x, "y": s.y, "salvaged": false})
				lines.append({"text": title, "note": "lost on the reef", "good": false})
			"fled":
				lines.append({"text": title, "note": "fled the light, no payment", "good": false})
			"banished":
				income += int(DB.bal.ghost_banish_coin)
				stats.banished += 1
				lines.append({"text": "A ship with no lanterns", "note": "banished   +%d coin" % int(DB.bal.ghost_banish_coin), "good": true})
			"ghost_docked":
				lines.append({"text": "A ship with no lanterns", "note": "docked. It drank 20 fuel", "good": false})
	var died: bool = result.get("died", false)
	if not died:
		glass += saved * int(DB.bal.glass_ship) + int(DB.bal.glass_night)
		if lost == 0:
			glass += int(DB.bal.glass_clean_night)
		if result.get("boss", false):
			glass += int(DB.bal.glass_boss)
		coin += income
		stats.nights += 1
		if lost == 0:
			trust = mini(trust + 1, 3)
		else:
			trust = maxi(trust - trust_loss, -6)
	else:
		glass += saved * int(DB.bal.glass_ship)
	stats.saved += saved
	stats.lost += lost
	stats.coin += income
	stats.glass += glass
	stats.door_hits += int(result.get("door_hits", 0))
	stats.wick_counts[wick] += 1
	MetaState.sea_glass += glass
	last_night = {"lines": lines, "saved": saved, "lost": lost, "income": income, "glass": glass,
		"fuel_burned": result.get("fuel_burned", 0.0), "door_hits": result.get("door_hits", 0),
		"died": died, "boss": result.get("boss", false), "night": night, "name": night_info().name,
		"blessings": blessings, "fuel_left": fuel, "trust": harbor_trust()}
	if died:
		end_run(false)
	elif result.get("boss", false):
		end_run(true)
	else:
		night += 1
		begin_day()             # the run is parked here: leaving now resumes at this day


func end_run(victory: bool) -> void:
	over = true
	won = victory
	active = false
	if victory:
		MetaState.wins += 1
		if mode == "standard":
			MetaState.max_tide = maxi(MetaState.max_tide, tide + 1)
	if mode == "long":
		MetaState.best_long = maxi(MetaState.best_long, int(stats.nights))
	if mode == "daily":
		var prev: Dictionary = MetaState.daily.get(daily_date, {})
		var entry := {"nights": int(stats.nights), "saved": int(stats.saved), "won": victory, "glass": int(stats.glass)}
		if prev.is_empty() or int(entry.saved) + int(entry.nights) * 10 > int(prev.get("saved", 0)) + int(prev.get("nights", 0)) * 10:
			MetaState.daily[daily_date] = entry
	var page := write_page(victory)
	MetaState.add_page(page.title, page.text, "final" if victory else "log")
	MetaState.saved_run = {}
	MetaState.save_game()


## The keeper's page for this run, built from what happened.
func write_page(victory: bool) -> Dictionary:
	var number: int = MetaState.runs
	var wick_names := ["low", "steady", "as high as it would go"]
	var most := 1
	for i in 3:
		if int(stats.wick_counts[i]) > int(stats.wick_counts[most]):
			most = i
	var text := "Posting %d at Wick Rock.\n\n" % number
	text += "I guided in %d ships" % int(stats.saved)
	var names: Array = stats.lost_names
	if names.is_empty():
		text += " and the reef took none of them. "
	elif names.size() == 1:
		text += ". The reef took the %s. " % names[0]
	else:
		var shown: Array = names.slice(0, 4)
		text += ". The reef took the %s and the %s" % [", the ".join(shown.slice(0, shown.size() - 1)), shown[shown.size() - 1]]
		text += ", and others. " if names.size() > 4 else ". "
	text += "Most nights I kept the wick %s. " % wick_names[most]
	if int(stats.door_hits) > 0:
		text += "They reached the door %d times and drank what they came for. " % int(stats.door_hits)
	if int(stats.banished) > 0:
		text += "I turned back %d ships that carried no lanterns. " % int(stats.banished)
	text += "\n\n"
	if victory:
		text += "On the seventh night it rose to look at the light, and I looked back until it closed. The relief boat came at dawn. The mate asked what I had seen. I said: a keeper. A very old one, keeping something of its own.\n\nThe lamp is trimmed for whoever comes next."
	elif mode == "long":
		text += "The watch went on %d nights. Then the oil ran out, the way oil does." % int(stats.nights)
	else:
		text += "On night %d the oil ran out. The window stayed lit a little while after the lamp, and then it did not." % night
		text += "\n\n" + HINTS[(number + int(stats.saved)) % HINTS.size()]
	var title := "Keeper %d" % number
	if victory:
		title += ", relieved"
	elif mode == "long":
		title += ", the Long Watch"
	else:
		title += ", night %d" % night
	return {"title": title, "text": text}


# ------------------------------------------------------- save and resume
func to_dict() -> Dictionary:
	return {"mode": mode, "tide": tide, "seed": str(seed_value), "rng": str(rng.state), "night": night,
		"fuel": fuel, "coin": coin, "cracks": cracks, "trust": trust, "wick": wick, "color": color,
		"lane": lane, "lens": lens, "lenses": lenses, "fittings": fittings, "wrecks": wrecks, "mail": mail,
		"chapel_used": chapel_used, "stats": stats, "daily_date": daily_date, "last_night": last_night,
		"ap": ap, "tend": tend, "shop": shop, "forecasts": forecasts}


func from_dict(d: Dictionary) -> bool:
	if d.is_empty():
		return false
	mode = d.get("mode", "standard")
	tide = int(d.get("tide", 0))
	seed_value = int(str(d.get("seed", "0")))
	rng.seed = seed_value
	rng.state = int(str(d.get("rng", "0")))
	night = int(d.get("night", 1))
	fuel = float(d.get("fuel", 80))
	coin = int(d.get("coin", 0))
	cracks = int(d.get("cracks", 0))
	trust = int(d.get("trust", 0))
	wick = int(d.get("wick", 1))
	color = int(d.get("color", 0))
	lane = d.get("lane", "east")
	lens = d.get("lens", "fresnel")
	lenses = d.get("lenses", ["fresnel"])
	fittings = d.get("fittings", [])
	wrecks = d.get("wrecks", [])
	mail = int(d.get("mail", 0))
	chapel_used = d.get("chapel_used", false)
	stats = d.get("stats", {})
	for k in ["saved", "lost", "nights", "glass", "door_hits", "banished", "coin"]:
		stats[k] = int(stats.get(k, 0))
	var wc: Array = stats.get("wick_counts", [0, 0, 0])
	stats.wick_counts = [int(wc[0]), int(wc[1]), int(wc[2])]
	if not stats.has("lost_names"):
		stats.lost_names = []
	daily_date = d.get("daily_date", "")
	last_night = d.get("last_night", {})
	ap = int(d.get("ap", 3))
	tend = d.get("tend", false)
	shop = d.get("shop", {})
	forecasts = d.get("forecasts", [])
	forecast_pick = 0
	if forecasts.is_empty() or shop.is_empty():
		begin_day()
	active = true
	over = false
	won = false
	return true
