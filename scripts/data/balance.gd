extends Resource
## Every balancing number from the design document lives here (data/balance.tres).

@export_group("Night")
@export var night_length := 180.0
@export var wave_times: Array = [30.0, 90.0, 140.0]
@export var wave_shares: Array = [0.24, 0.30, 0.31]
@export var trickle_share := 0.15
@export var spawn_warning := 2.0
@export var ship_interval_min := 15.0
@export var ship_interval_max := 25.0
@export var max_ships_on_screen := 3
@export var nights: Array = []
@export var long_watch_growth := 1.2

@export_group("Beam")
@export var cone_deg := 12.0
@export var beam_range := 1500.0
@export var turn_speed_deg := 120.0
@export var burn_damage := 10.0
@export var focus_cone_mult := 0.5
@export var focus_damage_mult := 1.5
@export var focus_fuel_mult := 1.5
@export var shutter_forget_time := 2.0
@export var color_cooldown := 3.0
@export var crack_interval := 10.0
@export var crack_off_time := 0.5
@export var max_cracks := 5
@export var wicks: Array = []
@export var colors: Array = []

@export_group("Ships and creatures")
@export var bearing_gain := 40.0
@export var bearing_loss := 15.0
@export var bearing_safe := 50.0
@export var reef_hull_loss := 1.0
@export var reef_zone_seconds := 3.0
@export var nerve_regen := 3.0
@export var smuggler_light_limit := 3.0
@export var ghost_hold_time := 3.0
@export var ghost_banish_coin := 15
@export var ghost_dock_fuel := 20.0
@export var siren_range := 520.0
@export var hullbreaker_interval := 3.0
@export var trust_min_ships := 2
@export var west_ship_delta := -2       # the west lane: fewer ships...
@export var west_reef_mult := 0.7       # ...shorter reefs...
@export var west_budget_mult := 1.2     # ...and deeper water, so more comes out of it

@export_group("Fuel and economy")
@export var tank_start := 100.0
@export var fuel_start := 80.0
@export var low_fuel := 20.0
@export var action_points := 3
@export var salvage_min := 10
@export var salvage_max := 30
@export var salvage_fitting_chance := 0.25
@export var kelp_fuel := 12.0
@export var kelp_fuel_garden := 18.0
@export var tend_bonus := 0.25
@export var oil_price := 1
@export var reroll_base := 15
@export var reroll_step := 10
@export var sell_fraction := 0.5
@export var shop_fittings := 3
@export var lens_shop_from_day := 3
@export var chapel_fuel := 15.0
@export var dock_start_coin := 20

@export_group("Meta")
@export var glass_ship := 1
@export var glass_night := 5
@export var glass_clean_night := 3
@export var glass_boss := 25
@export var buildings: Array = []
@export var tides: Array = []
