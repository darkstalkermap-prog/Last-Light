extends Node
## Autoload "Sfx": one-shot effects (optionally panned to a screen position),
## the ambient loops, and the layered night music.

var streams := {}
var loops := {}            # name -> AudioStreamPlayer
var targets := {}          # name -> target linear volume
var enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	var dir := DirAccess.open("res://audio")
	if dir:
		for f in dir.get_files():
			var file: String = f.trim_suffix(".import").trim_suffix(".remap")
			if file.ends_with(".wav") and not streams.has(file.get_basename()):
				var s = load("res://audio/" + file)
				if s is AudioStreamWAV:
					if file.begins_with("loop_") or file.begins_with("music_"):
						s.loop_mode = AudioStreamWAV.LOOP_FORWARD
						s.loop_begin = 0
						s.loop_end = int(s.get_length() * s.mix_rate)
					streams[file.get_basename()] = s
	apply_volumes()


func apply_volumes() -> void:
	var st: Dictionary = MetaState.settings
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(st.get("vol_master", 0.8)), 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(float(st.get("vol_music", 0.8)), 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effects"), linear_to_db(maxf(float(st.get("vol_sfx", 0.9)), 0.0001)))


## Plays an effect. x is a screen position in 0..1920 and pans the sound.
func play(sound: String, x: float = -1.0, volume: float = 1.0, pitch: float = 1.0) -> void:
	if not enabled or not streams.has(sound):
		return
	var p: Node
	if x >= 0.0:
		var p2 := AudioStreamPlayer2D.new()
		p2.position = Vector2(clampf(x, 0, 1920), 540)
		p2.max_distance = 6000
		p2.attenuation = 0.0001
		p2.panning_strength = 1.6
		p = p2
	else:
		p = AudioStreamPlayer.new()
	p.stream = streams[sound]
	p.volume_db = linear_to_db(maxf(volume, 0.0001))
	p.pitch_scale = pitch
	p.bus = "Effects"
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## Fades a loop toward a volume (0 stops it).
func loop(sound: String, volume: float) -> void:
	if not streams.has(sound):
		return
	targets[sound] = volume
	if not loops.has(sound) and volume > 0.0:
		var p := AudioStreamPlayer.new()
		p.stream = streams[sound]
		p.volume_db = -60.0
		p.bus = "Music"
		add_child(p)
		p.play()
		loops[sound] = p


func only(wanted: Dictionary) -> void:
	for sound in targets.keys():
		if not wanted.has(sound):
			targets[sound] = 0.0
	for sound in wanted:
		loop(sound, wanted[sound])


func _process(delta: float) -> void:
	for sound in loops.keys():
		var p: AudioStreamPlayer = loops[sound]
		var cur := db_to_linear(p.volume_db)
		var goal: float = targets.get(sound, 0.0)
		cur = move_toward(cur, goal, delta * 0.7)
		p.volume_db = linear_to_db(maxf(cur, 0.0001))
		if goal <= 0.0 and cur <= 0.001:
			p.queue_free()
			loops.erase(sound)
