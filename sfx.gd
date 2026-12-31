class_name Sfx extends Node
# Every sound is synthesised at start-up, so there are no audio files.
var bank := {}
var pool: Array[AudioStreamPlayer] = []
var i := 0
var on := true
var bed: AudioStreamPlayer
var beds := {}
var bed_now := ""

func _ready() -> void:
	for n in 10:
		var p := AudioStreamPlayer.new()
		add_child(p); pool.append(p)
	bed = AudioStreamPlayer.new(); add_child(bed)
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
	bank.ulla = make(1.7, func(t, u): return (sin(t * TAU * (196 if fmod(t, 0.85) < 0.42 else 147) + sin(t * 34) * 0.8) * 0.5 + (fmod(t * 98, 1.0) - 0.5) * 0.25) * sin(u * PI) * 0.9)   # two sobbing notes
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

# Background: a low drone per area, and a heartbeat for guardians. Built the first time each is needed.
func music(n: String) -> void:
	if n == bed_now: return
	bed_now = n
	if not beds.has(n):
		if n == "hunt":   # 1.6 s, two heartbeats over a snarl
			beds[n] = make(1.6, func(t, _u):
				var h := 0.0
				for b in [0.0, 0.28, 0.8, 1.08]:
					var q: float = t - b
					if q >= 0 and q < 0.25: h += sin(q * TAU * (72 - q * 120)) * (1 - q * 4) * 0.9
				return h + sin(t * TAU * 45) * 0.12 * (0.6 + 0.4 * sin(t * TAU * 5)))
		else:   # whole cycles in 6 s, so the loop has no click
			var f: float = {"0": 55.0, "1": 49.0, "2": 73.5, "3": 41.0, "4": 65.4, "5": 58.3, "6": 43.7, "7": 61.7, "8": 51.9, "9": 38.9, "10": 69.3, "11": 46.2, "12": 36.7, "13": 77.8, "14": 55.0, "15": 41.2}[n]
			beds[n] = make(6.0, func(t, _u): return (sin(t * TAU * f) * 0.3 + sin(t * TAU * f * 1.5) * 0.17 * (0.5 + 0.5 * sin(t * TAU / 6)) + sin(t * TAU * f * 2 + sin(t * TAU / 3) * 2) * 0.1 + sin(t * TAU * f * (6 if int(n) > 12 else 4)) * (0.09 if int(n) > 12 else 0.05) * (0.5 - 0.5 * cos(t * TAU / 3))) * 0.8)
		beds[n].loop_mode = AudioStreamWAV.LOOP_FORWARD
		beds[n].loop_end = beds[n].data.size() / 2
	bed.stream = beds[n]
	bed.volume_db = -9
	if on: bed.play()

func switch(v: bool) -> void:
	on = v
	if on and bed.stream: bed.play()
	else: bed.stop()

func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	if not on: return
	i = (i + 1) % pool.size()
	pool[i].stream = bank[n]
	pool[i].volume_db = vol - 4
	pool[i].pitch_scale = pitch * randf_range(0.92, 1.08)
	pool[i].play()
