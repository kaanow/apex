class_name Sfx extends Node
# Every sound is synthesised at start-up, so there are no audio files.
var bank := {}
var pool: Array[AudioStreamPlayer] = []
var i := 0

func _ready() -> void:
	for n in 10:
		var p := AudioStreamPlayer.new()
		add_child(p); pool.append(p)
	bank.swipe = make(0.13, func(t, u): return (randf() * 2 - 1) * sin(u * PI) * 0.35)
	bank.hit = make(0.16, func(t, u): return (sin(t * TAU * (150 - u * 90)) * 0.8 + (randf() - 0.5) * 0.7) * (1 - u) * (1 - u))
	bank.squelch = make(0.42, func(t, u): return (randf() - 0.5) * (0.5 + 0.5 * sin(t * 90 + sin(t * 31) * 5)) * (1 - u) * 1.3 + sin(t * TAU * 70) * 0.3 * (1 - u))
	bank.crunch = make(0.3, func(t, u): return (randf() - 0.5) * 1.9 * (1.0 if fmod(t * 27, 1.0) < 0.35 else 0.08) * (1 - u))
	bank.growl = make(0.8, func(t, u): return (fmod(t * (62 + sin(t * 19) * 7), 1.0) - 0.5) * (0.6 + 0.4 * sin(t * 140)) * sin(u * PI) * 0.8)
	bank.roar = make(1.5, func(t, u): return ((fmod(t * (88 - u * 34 + sin(t * 23) * 6), 1.0) - 0.5) + (randf() - 0.5) * 0.6) * (0.65 + 0.35 * sin(t * 170)) * minf(1, u * 9) * (1 - u) * 1.1)
	bank.jump = make(0.1, func(t, u): return sin(t * TAU * (170 + u * 160)) * (1 - u) * 0.22)
	bank.dash = make(0.24, func(t, u): return (randf() - 0.5) * (1 - u) * 0.8 * sin(minf(1, u * 5) * PI / 2))
	bank.hurt = make(0.35, func(t, u): return (sin(t * TAU * (300 - u * 190)) * 0.5 + (randf() - 0.5) * 0.4) * (1 - u))
	bank.heal = make(0.55, func(t, u): return (sin(t * TAU * 330) + sin(t * TAU * 495)) * 0.2 * sin(u * PI))
	bank.boom = make(0.55, func(t, u): return (sin(t * TAU * (62 - u * 26)) + (randf() - 0.5) * 0.4) * (1 - u) * (1 - u))

func make(secs: float, f: Callable) -> AudioStreamWAV:
	var rate := 11025
	var n := int(secs * rate)
	var b := PackedByteArray()
	b.resize(n * 2)
	for k in n:
		b.encode_s16(k * 2, int(clampf(f.call(float(k) / rate, float(k) / n), -1, 1) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = b
	return w

func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	i = (i + 1) % pool.size()
	pool[i].stream = bank[n]
	pool[i].volume_db = vol - 4
	pool[i].pitch_scale = pitch * randf_range(0.92, 1.08)
	pool[i].play()
