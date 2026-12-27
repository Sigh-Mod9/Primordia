extends Node

var _player: AudioStreamPlayer

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	add_child(_player)


func play_eat() -> void:
	_play_tone(620.0, 0.07, 0.18)


func play_hit() -> void:
	_play_tone(140.0, 0.16, 0.28)


func play_level() -> void:
	_play_tone(440.0, 0.08, 0.2)
	await get_tree().create_timer(0.08).timeout
	_play_tone(660.0, 0.12, 0.2)


func play_evolve() -> void:
	_play_tone(330.0, 0.1, 0.22)
	await get_tree().create_timer(0.1).timeout
	_play_tone(495.0, 0.1, 0.22)
	await get_tree().create_timer(0.1).timeout
	_play_tone(740.0, 0.18, 0.22)


func play_ui() -> void:
	_play_tone(520.0, 0.05, 0.12)


func _play_tone(freq: float, duration: float, volume: float) -> void:
	_player.stream = _make_tone(freq, duration, volume)
	_player.play()


func _make_tone(freq: float, duration: float, volume: float) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * duration)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / float(rate)
		var env := 1.0 - (t / duration)
		var sample := int(clampf(sin(TAU * freq * t) * env * volume, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream
