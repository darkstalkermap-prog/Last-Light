#!/usr/bin/env python3
"""Writes the data/*.tres resources from the tables in the design document.

The .tres files are the source of truth at runtime and can be edited in the
Godot inspector. Re-run this only to regenerate them all from scratch:

    python3 tools/gen_data.py
"""
import json
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")


def val(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, list):
        return "[" + ", ".join(val(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{" + ", ".join(f"{json.dumps(k)}: {val(x)}" for k, x in v.items()) + "}"
    raise TypeError(v)


def write(folder, name, script, props):
    path = os.path.join(ROOT, folder, name + ".tres") if folder else os.path.join(ROOT, name + ".tres")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    lines = [
        '[gd_resource type="Resource" load_steps=2 format=3]',
        "",
        f'[ext_resource type="Script" path="res://scripts/data/{script}.gd" id="1"]',
        "",
        "[resource]",
        'script = ExtResource("1")',
    ]
    for k, v in props.items():
        lines.append(f"{k} = {val(v)}")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


# ----------------------------------------------------------------- ships
ships = [
    dict(id="skiff", display_name="Fishing skiff", plural="skiffs", first_night=1, hull=1.0,
         travel_time=20.0, speed_label="Fast", pay=10, special="", art="skiff", radius=30.0,
         weight=3.0, description="Small and quick. Teaches the basics."),
    dict(id="cog", display_name="Merchant cog", plural="cogs", first_night=1, hull=2.0,
         travel_time=25.0, speed_label="Medium", pay=25, special="", art="cog", radius=46.0,
         weight=4.0, description="The standard ship."),
    dict(id="mail", display_name="Mail packet", plural="mail packets", first_night=2, hull=1.0,
         travel_time=20.0, speed_label="Fast", pay=15, special="mail", art="mail", radius=34.0,
         weight=1.2, max_per_night=1,
         description="Delivers mail: one logbook page and one free shop reroll."),
    dict(id="whaler", display_name="Whaler", plural="whalers", first_night=2, hull=3.0,
         travel_time=32.0, speed_label="Slow", pay=40, special="whaler", art="whaler", radius=52.0,
         weight=1.6, horn=True, max_per_night=2,
         description="Trails blood. Spawns 2 extra creatures while on screen."),
    dict(id="smuggler", display_name="Smuggler", plural="smugglers", first_night=3, hull=2.0,
         travel_time=25.0, speed_label="Medium", pay=50, special="smuggler", art="smuggler",
         radius=42.0, weight=1.5, max_per_night=2,
         description="Hates the light. Flees with no payment if lit for more than 3 seconds in total. Guide it with short flashes."),
    dict(id="hospital", display_name="Hospital ship", plural="hospital ships", first_night=3,
         hull=2.0, travel_time=32.0, speed_label="Slow", pay=0, special="hospital", art="hospital",
         radius=50.0, weight=0.9, max_per_night=1,
         description="Pays nothing. Grants a Blessing: a random free fitting that cannot be sold."),
    dict(id="steamer", display_name="Passenger steamer", plural="steamers", first_night=4,
         hull=4.0, travel_time=40.0, speed_label="Very slow", pay=60, special="steamer",
         art="steamer", radius=62.0, weight=1.4, horn=True, max_per_night=2,
         description="On screen for 40 seconds. If it wrecks, Harbor trust drops by 2 instead of 1."),
    dict(id="ghost", display_name="Ghost ship", plural="ghost ships", first_night=4, hull=99.0,
         travel_time=25.0, speed_label="Medium", pay=0, special="ghost", art="ghost", radius=46.0,
         weight=0.0, has_lantern=False,
         description="Looks like a cog with no lanterns. Hold the beam on it for 3 seconds to banish it for 15 coin. If it reaches the dock, lose 20 fuel."),
]
for s in ships:
    write("ships", s["id"], "ship_data", s)

# ------------------------------------------------------------- creatures
creatures = [
    dict(id="drowned", display_name="Drowned", plural="Drowned", first_night=1, nerve=20.0,
         speed=21.0, speed_label="Slow", fuel_loss=8.0, cost=5.0, pack=1, behavior="walker",
         art="drowned", radius=26.0, cue="footsteps", weight=4.0,
         description="Walks out of the surf straight to the door. The basic threat."),
    dict(id="crab", display_name="Skitter crab", plural="Skitter crabs", first_night=1, nerve=8.0,
         speed=44.0, speed_label="Fast", fuel_loss=5.0, cost=2.0, pack=4, behavior="walker",
         art="crab", radius=16.0, cue="crabs", weight=2.5,
         description="Arrive in packs of 4 and spread out, so one sweep cannot hold them all."),
    dict(id="gull", display_name="Lamp gull", plural="Lamp gulls", first_night=2, nerve=12.0,
         speed=150.0, speed_label="Fast, flying", fuel_loss=5.0, cost=3.0, pack=1, behavior="gull",
         art="gull", radius=24.0, cue="gull", weight=2.5,
         description="Dives at the lamp room from above. Forces the beam upward, away from the water."),
    dict(id="fog", display_name="Fog bank", plural="Fog banks", first_night=2, nerve=4.0,
         speed=13.0, speed_label="Drifting", fuel_loss=0.0, cost=5.0, pack=1, behavior="fog",
         art="fog", radius=105.0, cue="", weight=1.6, burnable=False,
         description="Cannot be burned. Blocks the beam. Clears after 4 seconds of beam, or 1 second of blue light."),
    dict(id="siren", display_name="Siren", plural="Sirens", first_night=3, nerve=30.0, speed=0.0,
         speed_label="Stationary", fuel_loss=0.0, cost=7.5, pack=1, behavior="siren", art="siren",
         radius=30.0, cue="siren", weight=1.6,
         description="Sits on a far rock and sings. Ships within range lose Bearing twice as fast."),
    dict(id="hullbreaker", display_name="Hull-breaker", plural="Hull-breakers", first_night=4,
         nerve=40.0, speed=58.0, speed_label="Medium", fuel_loss=0.0, cost=10.0, pack=1,
         behavior="hullbreaker", art="hullbreaker", radius=36.0, cue="surface", weight=1.5,
         description="Ignores the tower. Latches onto a ship and removes 1 Hull every 3 seconds."),
    dict(id="moth", display_name="Moth swarm", plural="Moth swarms", first_night=4, nerve=15.0,
         speed=170.0, speed_label="Fast", fuel_loss=0.0, cost=3.75, pack=1, behavior="moth",
         art="moth", radius=40.0, cue="moths", weight=1.6,
         description="Flies into the beam and halves its range. Flick the shutter to shake it off, then burn it."),
    dict(id="tall", display_name="The Tall One", plural="Tall Ones", first_night=5, nerve=1.0,
         speed=11.0, speed_label="Slow", fuel_loss=30.0, cost=25.0, pack=1, behavior="tall",
         art="tall", radius=46.0, cue="", weight=0.0, burnable=False,
         description="Only moves while it is unlit. Cannot be burned away, only held in place. One per night at most."),
    dict(id="tentacle", display_name="Tentacle", plural="Tentacles", first_night=99, nerve=25.0,
         speed=1.0, speed_label="Slow", fuel_loss=10.0, cost=0.0, pack=1, behavior="tentacle",
         art="tentacle", radius=40.0, cue="surface", weight=0.0,
         description="A limb of the Eye Below. Burn it back before it reaches the tower."),
]
for c in creatures:
    write("creatures", c["id"], "creature_data", c)

# ---------------------------------------------------------------- lenses
lenses = [
    dict(id="fresnel", display_name="Keeper's Fresnel", cone_deg=12.0, damage_mult=1.0,
         guide_mult=1.0, price=0, starter=True, short="12° beam, no drawbacks",
         description="The starting lens. No drawbacks."),
    dict(id="split", display_name="Split prism", cone_deg=10.0, damage_mult=0.6, guide_mult=0.6,
         price=100, starter=True, short="Two 10° beams, 40° apart",
         description="Two 10° beams, 40° apart. Each beam does 60% damage and guidance."),
    dict(id="wide", display_name="Wide glass", cone_deg=30.0, damage_mult=0.5, guide_mult=1.0,
         price=90, starter=True, short="30° beam, 50% burn, slows",
         description="30° cone. 50% damage, but lit creatures move 40% slower."),
    dict(id="needle", display_name="Needle lens", cone_deg=4.0, damage_mult=2.5, guide_mult=1.0,
         price=110, starter=True, short="4° beam, 250% burn",
         description="4° cone. 250% damage. Very hard to keep on a moving ship."),
    dict(id="red", display_name="Red glass", cone_deg=12.0, damage_mult=0.0, guide_mult=0.0,
         price=110, starter=False, short="Ships blind to it; creatures flee",
         description="12° red cone. Ships cannot see it at all. Creatures take no damage but flee from it at double speed."),
    dict(id="mirror", display_name="Mirror array", cone_deg=12.0, damage_mult=1.0, guide_mult=1.0,
         price=120, starter=False, short="Reflects once off the water",
         description="12° cone that reflects once off the water. The reflection does 50% damage. Rewards low, flat angles."),
    dict(id="storm", display_name="Storm glass", cone_deg=12.0, damage_mult=1.0, guide_mult=1.0,
         fuel_mult=1.2, price=115, starter=False, short="2 s afterglow, fuel +20%",
         description="12° cone with a 2-second afterglow. Where the beam has been keeps working briefly. Fuel burn +20%."),
    dict(id="twin", display_name="Clockwork twin", cone_deg=12.0, damage_mult=1.0, guide_mult=1.0,
         price=105, starter=False, short="A weak second beam sweeps alone",
         description="Main beam plus a weak second beam that sweeps on its own. The second beam does 30% and cannot be aimed."),
]
for l in lenses:
    write("lenses", l["id"], "lens_data", l)

# -------------------------------------------------------------- fittings
fittings = [
    dict(id="deep_tank", display_name="Deep tank", price=55, starter=True, short="Tank size +40",
         description="Tank size +40."),
    dict(id="whale_oil", display_name="Whale oil", price=60, starter=True, short="Fuel burn −20%",
         description="Fuel burn −20%."),
    dict(id="oiled_gears", display_name="Oiled gears", price=45, starter=True,
         short="Turn speed +50%", description="Turn speed +50%."),
    dict(id="brass_shutter", display_name="Brass shutter", price=70, starter=True, cooldown=8.0,
         short="Shutter flash stuns",
         description="Releasing the shutter fires a flash that stuns all creatures for 1.5 seconds. 8-second cooldown."),
    dict(id="foghorn", display_name="Foghorn", price=65, starter=False, needs_building="bell_tower",
         active=True, uses=3, short="Push creatures back",
         description="Press to push every creature back 3 seconds of travel. 3 uses per night."),
    dict(id="harbor_bell", display_name="Harbor bell", price=60, starter=False,
         needs_building="bell_tower", active=True, uses=2, short="Ships hold 5 s",
         description="Press to make all ships hold position for 5 seconds. 2 uses per night."),
    dict(id="salvage_hook", display_name="Salvage hook", price=50, starter=False,
         short="Wrecks pay double",
         description="Wrecks give double coin and always drop a fitting."),
    dict(id="cat", display_name="Keeper's cat", price=40, starter=False,
         short="Warns of spawns early",
         description="The cat faces the next creature spawn 4 seconds early."),
    dict(id="iron_door", display_name="Iron door", price=65, starter=True,
         short="Turns away the first",
         description="The first creature to reach the door each night is turned away."),
    dict(id="second_wick", display_name="Second wick", price=75, starter=False, active=True,
         uses=1, short="Switch wick once a night",
         description="Switch wick setting once during the night. Press again within 2 seconds to keep cycling."),
    dict(id="tide_charts", display_name="Tide charts", price=45, starter=False,
         short="Exact wave forecast",
         description="The dusk forecast shows the exact wave composition."),
    dict(id="lodestone", display_name="Lodestone", price=55, starter=True,
         short="Bearing +25% faster", description="Ships gain Bearing 25% faster from any light."),
]
for f in fittings:
    write("fittings", f["id"], "fitting_data", f)

# --------------------------------------------------------------- balance
balance = dict(
    west_ship_delta=-2, west_reef_mult=0.7, west_budget_mult=1.2,
    nights=[
        dict(name="The Shallows", ships=5, budget=20.0, new="Drowned, skitter crabs, skiffs and cogs"),
        dict(name="The Kelp Line", ships=6, budget=32.0, new="Lamp gulls, fog banks, mail packet, whaler"),
        dict(name="The Shelf", ships=6, budget=46.0, new="Sirens, smugglers, hospital ship"),
        dict(name="The Drowned Road", ships=7, budget=62.0, new="Hull-breakers, moth swarms, steamers, ghost ships"),
        dict(name="The Trench Lip", ships=7, budget=80.0, new="The Tall One"),
        dict(name="Black Water", ships=8, budget=100.0, new="Moonless: ship lanterns are invisible until the beam touches them"),
        dict(name="The Deep", ships=3, budget=60.0, new="The Eye Below"),
    ],
    wicks=[
        dict(id="dim", name="Dim", burn=0.15, ships=-2, budget=0.7, damage=0.8, flames=1),
        dict(id="steady", name="Steady", burn=0.25, ships=0, budget=1.0, damage=1.0, flames=2),
        dict(id="blazing", name="Blazing", burn=0.40, ships=3, budget=1.5, damage=1.3, flames=3),
    ],
    colors=[
        dict(id="white", name="White", note="balanced", guide=1.0, damage=1.0, slow=0.0, hex="#FFD97A", core="#FFF3C4"),
        dict(id="amber", name="Amber", note="guides ships", guide=1.5, damage=0.7, slow=0.0, hex="#FF9E3D", core="#FFD9A0"),
        dict(id="blue", name="Blue", note="burns creatures", guide=0.5, damage=1.5, slow=0.3, hex="#8FD3FF", core="#DDF2FF"),
    ],
    buildings=[
        dict(id="dock", name="Dock", cost=30, desc="Start each run with 20 coin. The supply boat offers 4 fittings instead of 3."),
        dict(id="kelp_garden", name="Kelp garden", cost=40, desc="Pressing kelp oil gives 18 fuel instead of 12."),
        dict(id="workshop", name="Workshop", cost=60, desc="Choose 1 of 3 random starting fittings."),
        dict(id="bell_tower", name="Bell tower", cost=60, desc="Adds the Harbor bell and Foghorn to the shop pool."),
        dict(id="lens_cabinet", name="Lens cabinet", cost=90, desc="Choose the starting lens from any lens already found in a past run."),
        dict(id="boathouse", name="Boathouse", cost=90, desc="Salvage two wrecks with one action point."),
        dict(id="signal_mast", name="Signal mast", cost=120, desc="Daily run with a fixed seed and a results board. See two forecasts at dusk and pick one."),
        dict(id="chapel", name="Chapel", cost=150, desc="Once per run, when fuel hits 0, the lamp relights with 15 fuel."),
        dict(id="library", name="Keeper's library", cost=200, desc="Shows the logbook, a bestiary and ship registry with the stats you have discovered."),
    ],
    tides=[
        dict(id="dear_oil", name="Dear oil", desc="Fuel costs 2 coin."),
        dict(id="restless", name="Restless sea", desc="Creature budget +20%."),
        dict(id="short_measure", name="Short measure", desc="Start the run with 60 fuel."),
        dict(id="hard_bargain", name="Hard bargain", desc="Ships pay 20% less."),
        dict(id="iron_nerve", name="Iron nerve", desc="Nerve regenerates twice as fast."),
        dict(id="short_days", name="Short days", desc="One fewer action point each day."),
        dict(id="old_stone", name="Old stone", desc="The tower starts every run with 1 Crack."),
        dict(id="lean_stock", name="Lean stock", desc="Fittings and lenses cost 25% more."),
        dict(id="swift_water", name="Swift water", desc="Creatures move 15% faster."),
        dict(id="two_tall", name="Two Tall Ones", desc="From Night 5, two Tall Ones come instead of one."),
    ],
)
write("", "balance", "balance", balance)
print("data written")
