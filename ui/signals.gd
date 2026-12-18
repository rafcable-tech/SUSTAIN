## Two quiet radio cues generated once at startup.
extends AudioStreamPlayer

var confirm: AudioStreamWAV
var alert: AudioStreamWAV


func _ready() -> void:
	confirm = _make_cue([660, 880])
	alert = _make_cue([520, 390, 390])


func sound(warning := false) -> void:
	stream = alert if warning else confirm
	play()


func _make_cue(pitches: Array) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var data := PackedByteArray()
	var length := 2000
	data.resize(length * 2 * pitches.size())
	for i in pitches.size():
		for s in length:
			var amplitude := sin(PI * s / length) * exp(-1.5 * s / length)
			var t: float = TAU * pitches[i] * s / wave.mix_rate
			data.encode_s16((i * length + s) * 2, int(10000 * amplitude * (sin(t) + 0.16 * sin(2 * t))))
	wave.data = data
	return wave
