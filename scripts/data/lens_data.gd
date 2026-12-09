extends Resource
## One lens. The shape logic for each id lives in beam.gd.

@export var id := ""
@export var display_name := ""
@export var cone_deg := 12.0
@export var damage_mult := 1.0
@export var guide_mult := 1.0
@export var fuel_mult := 1.0
@export var price := 100
@export var starter := false     # in the pool from the first run
@export var short := ""
@export_multiline var description := ""
