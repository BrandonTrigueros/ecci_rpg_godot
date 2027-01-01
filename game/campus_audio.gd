class_name CampusAudio extends Node
## Mezcla continua. El cambio de sala no reinicia el tema.
var channels := {}
var enabled := true
var profile := ""
var wet := false
var indoor := true
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	# Las capturas automáticas no necesitan crear seis pistas que nunca se oyen.
	if not enabled:
		set_process(false)
		return
	rng.seed = 926
	var music: AudioStreamOggVorbis = load("res://assets/audio/campo.ogg")
	music.loop = true
	_track("music", music)
	for id: String in ["rain", "wind", "fans", "keys", "hall"]:
		_track(id, _texture(id))


func _track(id: String, sound: AudioStream) -> void:
	var channel := AudioStreamPlayer.new()
	channel.stream = sound
	channel.volume_db = -70
	add_child(channel)
	channel.play()
	channels[id] = channel


func _process(delta: float) -> void:
	var lab := profile.begins_with("lab") or profile == "ti-room"
	var levels := {
		"music":-25 if Game.is_busy() else (-17 if Progress.episode.step in ["end", "bus"] else -21),
		"rain":(-27 if indoor else -16) if wet else -70,
		"wind":-42 if indoor else -21, "fans":-22 if lab else -45,
		"keys":-18 if lab else -52, "hall":-24 if profile.begins_with("hall") else -48
	}
	for id: String in channels:
		var track: AudioStreamPlayer = channels[id]
		track.volume_db = move_toward(track.volume_db, levels[id] if enabled else -80.0, delta * 36.0)


## Texturas de ruido filtrado, impulsos de teclado y zumbido de ventilación.
func _texture(id: String) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	var rate := 12000
	var size := rate * 6
	var bytes := PackedByteArray()
	bytes.resize(size * 2)
	var slow := 0.0
	var quick := 0.0
	var tap := 0.0
	for i in size:
		var t := i / float(rate)
		var noise := rng.randf_range(-1, 1)
		slow = lerpf(slow, noise, 0.04)
		quick = lerpf(quick, noise, 0.45)
		var sample := 0.0
		match id:
			"wind": sample = slow * (1.1 + 0.5 * sin(t * TAU / 3))
			"rain": sample = quick * 0.65 + slow
			"fans": sample = slow + 0.09 * sin(t * TAU * 96) + 0.03 * sin(t * TAU * 191)
			"keys", "hall":
				if rng.randf() < (0.00045 if id == "keys" else 0.00013):
					tap = rng.randf_range(0.4, 1.0)
				sample = tap * (noise if id == "keys" else slow * 3.0)
				tap *= 0.988 if id == "keys" else 0.999
		bytes.encode_s16(i * 2, int(clampf(sample, -1, 1) * 30000 * minf(1, minf(i, size - i) / 200.0)))
	stream.data = bytes
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = size
	return stream
