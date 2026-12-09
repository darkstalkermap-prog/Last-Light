extends Resource
## One ship type. Adding a ship is adding one of these as a .tres file.

@export var id := ""
@export var display_name := ""
@export var plural := ""
@export var first_night := 1
@export var hull := 2.0
@export var travel_time := 25.0
@export var speed_label := "Medium"
@export var pay := 0
@export var special := ""        # "", mail, whaler, smuggler, hospital, steamer, ghost
@export var art := "cog"         # key into the ship painter
@export var radius := 45.0       # how large a target it is for the beam
@export var weight := 1.0        # how often it shows up in a forecast
@export var max_per_night := 99
@export var has_lantern := true
@export var horn := false        # announces itself with a far foghorn
@export_multiline var description := ""
