extends Resource
## One fitting.

@export var id := ""
@export var display_name := ""
@export var price := 50
@export var starter := false     # in the pool from the first run
@export var needs_building := "" # building that adds it to the pool
@export var active := false      # used with a key at night
@export var uses := 0            # uses per night, 0 = passive or cooldown based
@export var cooldown := 0.0
@export var short := ""
@export_multiline var description := ""
