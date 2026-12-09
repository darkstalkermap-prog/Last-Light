extends Resource
## One creature type.

@export var id := ""
@export var display_name := ""
@export var plural := ""
@export var first_night := 1
@export var nerve := 20.0
@export var speed := 20.0        # pixels per second
@export var speed_label := "Slow"
@export var fuel_loss := 8.0
@export var cost := 5.0          # creature budget cost
@export var pack := 1
@export var behavior := "walker" # walker, gull, fog, siren, hullbreaker, moth, tall, tentacle
@export var art := "drowned"
@export var radius := 26.0
@export var cue := ""            # sound cue played when it surfaces
@export var weight := 1.0
@export var burnable := true
@export_multiline var description := ""
