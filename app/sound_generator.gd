class_name SoundGenerator
extends RefCounted

static func create_beep(freq_start: float, freq_end: float, duration: float, volume: float = 0.35, wave_type: String = "square") -> AudioStreamWAV:
	var sample_rate: int = 22050
	var num_samples: int = int(sample_rate * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	
	var phase: float = 0.0
	for i in range(num_samples):
		var t: float = float(i) / float(num_samples)
		var current_freq: float = lerpf(freq_start, freq_end, t)
		phase += current_freq / float(sample_rate)
		while phase >= 1.0:
			phase -= 1.0
		
		var sample_val: float = 0.0
		match wave_type:
			"square":
				sample_val = 0.8 if phase < 0.5 else -0.8
			"sine":
				sample_val = sin(phase * TAU)
			"triangle":
				sample_val = 4.0 * absf(phase - 0.5) - 1.0
			"noise":
				sample_val = randf_range(-0.8, 0.8)
			_:
				sample_val = sin(phase * TAU)
		
		# Envelope
		var env: float = 1.0
		if t < 0.05:
			env = t / 0.05
		elif t > 0.6:
			env = (1.0 - t) / 0.4
		
		var s16: int = int(clampf(sample_val * volume * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s16)
		
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav
