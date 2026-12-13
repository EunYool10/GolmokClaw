extends Node
## Every sound is synthesised once at start-up, so the game ships no audio files.

const RATE := 22050

var streams: Dictionary = {}
var pool: Array = []
var loops: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _lp := 0.0


var bgm: AudioStreamPlayer
var room: AudioStreamPlayer
var rain: AudioStreamPlayer
var wind: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 11
	for b in ["Music", "Sfx"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	_build()
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		pool.append(p)
	for k in ["motor", "whir"]:
		var lp := AudioStreamPlayer.new()
		lp.stream = streams[k]
		lp.volume_db = -60.0
		lp.bus = "Sfx"
		add_child(lp)
		loops[k] = lp
	bgm = _music("res://assets/audio/bgm.wav", -4.0)
	room = _music("res://assets/audio/room.wav", -14.0)
	rain = _music("res://assets/audio/rain.wav", -9.0)
	wind = _music("res://assets/audio/wind.wav", -12.0)
	for k in 4:
		streams["thunder_%d" % k] = load("res://assets/audio/thunder_%d.wav" % k)
	apply_sound()


func _music(path: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamWAV = load(path)
	if s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.volume_db = db
	p.bus = "Music"
	add_child(p)
	return p


func start_music() -> void:
	if not bgm.playing:
		bgm.play()
	if not room.playing:
		room.play()


## Rain outside: on rainy days only, quieter the further you are from the front door.
func set_rain(on: bool, db: float) -> void:
	_outside(rain, on, db)


## Wind along the alley (1.15), the same way.
func set_wind(on: bool, db: float) -> void:
	_outside(wind, on, db)


func _outside(p: AudioStreamPlayer, on: bool, db: float) -> void:
	if not on or db <= -50.0:
		if p.playing:
			p.stop()
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, 0.6)
	if not p.playing:
		p.volume_db = db
		p.play()


## Volumes are 0–10 steps; 0 mutes the bus.
func apply_sound() -> void:
	for pair in [["Music", int(Save.data.get("bgm", 6))], ["Sfx", int(Save.data.get("sfx", 8))]]:
		var i := AudioServer.get_bus_index(pair[0])
		var v: int = pair[1]
		AudioServer.set_bus_mute(i, v <= 0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 1) / 10.0))


func play(sname: String, db := 0.0, pitch := 1.0) -> void:
	if not streams.has(sname):
		return
	var pick: AudioStreamPlayer = pool[0]
	for p in pool:
		var ap: AudioStreamPlayer = p
		if not ap.playing:
			pick = ap
			break
	pick.stream = streams[sname]
	pick.volume_db = db
	pick.pitch_scale = pitch
	pick.play()


func loop(sname: String, vol: float, pitch := 1.0) -> void:
	var lp: AudioStreamPlayer = loops[sname]
	if vol <= 0.01:
		if lp.playing:
			lp.stop()
		return
	lp.volume_db = linear_to_db(vol)
	lp.pitch_scale = pitch
	if not lp.playing:
		lp.play()


func stop_loops() -> void:
	for k in loops:
		(loops[k] as AudioStreamPlayer).stop()


# --- synthesis ---------------------------------------------------------------

func _buf(dur: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(dur * RATE))
	return a


func _wav(a: PackedFloat32Array, looped := false) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(a.size() * 2)
	for i in a.size():
		b.encode_s16(i * 2, int(clampf(a[i], -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = b
	if looped:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = a.size()
	return s


func _noise() -> float:
	return _rng.randf_range(-1.0, 1.0)


## One-pole low-pass noise; k near 0 = darker.
func _dark(k: float) -> float:
	_lp += (_noise() - _lp) * k
	return _lp


func _saw(x: float) -> float:
	return 2.0 * (x - floor(x + 0.5))


func _tone(f: float, t: float) -> float:
	return sin(TAU * f * t) + 0.3 * sin(TAU * 2.0 * f * t) + 0.12 * sin(TAU * 3.0 * f * t)


func _clink(t: float, at: float, amp: float) -> float:
	var u := t - at
	if u < 0.0:
		return 0.0
	var e := exp(-u * 30.0)
	return amp * e * (0.5 * sin(TAU * 2680.0 * u) + 0.3 * sin(TAU * 4020.0 * u) + 0.2 * sin(TAU * 6150.0 * u))


func _notes(seq: Array, each: float, tail: float, vol: float) -> PackedFloat32Array:
	var a := _buf(each * seq.size() + tail)
	for i in a.size():
		var t := float(i) / RATE
		var k := mini(int(t / each), seq.size() - 1)
		var u := t - k * each
		var env := minf(1.0, u * 200.0) * exp(-u * (3.0 if k == seq.size() - 1 else 9.0))
		a[i] = _tone(seq[k], t) * env * vol
	return a


func _build() -> void:
	var a: PackedFloat32Array

	a = _buf(0.5)
	for i in a.size():
		var t := float(i) / RATE
		var v := _clink(t, 0.0, 1.0) + _clink(t, 0.10, 0.55) + _clink(t, 0.17, 0.3)
		if t > 0.32:
			v += _dark(0.3) * exp(-(t - 0.32) * 55.0) * 0.7
		a[i] = v * 0.45
	streams["coin"] = _wav(a)

	a = _buf(0.07)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = _noise() * exp(-t * 120.0) * 0.4 + sin(TAU * 1700.0 * t) * exp(-t * 80.0) * 0.3
	streams["click"] = _wav(a)

	a = _buf(0.34)
	for i in a.size():
		var t := float(i) / RATE
		var f := 784.0 if t < 0.12 else 1175.0
		var u := t if t < 0.12 else t - 0.12
		a[i] = _tone(f, t) * minf(1.0, u * 300.0) * exp(-u * 8.0) * 0.22
	streams["start"] = _wav(a)

	a = _buf(0.07)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = sin(TAU * 1320.0 * t) * exp(-t * 45.0) * 0.35
	streams["tick"] = _wav(a)

	a = _buf(0.22)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = sin(TAU * 120.0 * t) * exp(-t * 25.0) * 0.5 + _dark(0.4) * exp(-t * 40.0) * 0.5
	streams["drop"] = _wav(a)

	a = _buf(0.5)
	for i in a.size():
		var t := float(i) / RATE
		var f := 220.0 + 200.0 * t / 0.5
		var env := minf(1.0, t * 30.0) * minf(1.0, (0.5 - t) * 20.0)
		a[i] = (signf(sin(TAU * f * t)) * 0.10 + sin(TAU * 2.0 * f * t) * 0.08 + _noise() * 0.03) * env
	streams["servo"] = _wav(a)

	a = _buf(0.2)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = sin(TAU * 340.0 * t) * exp(-t * 30.0) * 0.35 + _noise() * exp(-t * 70.0) * 0.3
	streams["clunk"] = _wav(a)

	a = _buf(0.32)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = sin(TAU * (90.0 - 40.0 * t) * t) * exp(-t * 14.0) * 0.55 + _dark(0.15) * exp(-t * 20.0) * 0.6
	streams["thud"] = _wav(a)

	a = _buf(0.5)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = _dark(0.08) * minf(1.0, t * 12.0) * exp(-t * 6.0) * 0.9
	streams["rustle"] = _wav(a)

	streams["win"] = _wav(_notes([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.09, 0.55, 0.2))
	streams["fail"] = _wav(_notes([392.0, 293.66], 0.17, 0.25, 0.18))

	a = _buf(0.12)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = sin(TAU * 1568.0 * t) * exp(-t * 30.0) * 0.3 + sin(TAU * 2349.0 * t) * exp(-t * 40.0) * 0.15
	streams["lamp"] = _wav(a)

	a = _buf(0.12)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = _noise() * exp(-t * 80.0) * 0.45 + sin(TAU * 600.0 * t) * exp(-t * 50.0) * 0.3
	streams["take"] = _wav(a)

	a = _buf(0.22)
	for i in a.size():
		var t := float(i) / RATE
		var v := _noise() * exp(-t * 140.0) * 0.5 + sin(TAU * 2200.0 * t) * exp(-t * 90.0) * 0.18
		if t > 0.09:
			var u := t - 0.09
			v += _noise() * exp(-u * 120.0) * 0.35 + sin(TAU * 1500.0 * u) * exp(-u * 80.0) * 0.14
		a[i] = v
	streams["shutter"] = _wav(a)

	# a heavy door swinging open
	a = _buf(0.7)
	for i in a.size():
		var t := float(i) / RATE
		var f := 180.0 + 90.0 * sin(TAU * 3.0 * t) + 60.0 * t
		var env := minf(1.0, t * 20.0) * exp(-t * 3.2)
		a[i] = (_saw(f * t) * 0.07 + _dark(0.2) * 0.12) * env
		if t > 0.55:
			a[i] += sin(TAU * 95.0 * (t - 0.55)) * exp(-(t - 0.55) * 30.0) * 0.4
	streams["door"] = _wav(a)

	# locked: two dull knocks on a metal lock
	a = _buf(0.3)
	for i in a.size():
		var t := float(i) / RATE
		var v := 0.0
		for at in [0.0, 0.13]:
			var u: float = t - at
			if u >= 0.0:
				v += (sin(TAU * 210.0 * u) * 0.5 + _noise() * 0.25) * exp(-u * 45.0)
		a[i] = v * 0.55
	streams["lock"] = _wav(a)

	# footsteps on stairs
	a = _buf(0.75)
	for i in a.size():
		var t := float(i) / RATE
		var v := 0.0
		for k in 4:
			var u := t - k * 0.17
			if u >= 0.0:
				v += (sin(TAU * (110.0 - 30.0 * u) * u) * 0.5 + _dark(0.3) * 0.5) * exp(-u * 38.0)
		a[i] = v * 0.5
	streams["steps"] = _wav(a)

	# something opened up: a small bright chime
	streams["chime"] = _wav(_notes([1046.5, 1318.5, 1568.0, 2093.0], 0.07, 0.6, 0.15))
	streams["note"] = _wav(_notes([523.25], 0.05, 0.45, 0.32))
	a = _buf(0.35)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = sin(TAU * (120.0 - 70.0 * t) * t) * exp(-t * 11.0) * 0.8 + _dark(0.5) * exp(-t * 35.0) * 0.9
	streams["punch"] = _wav(a)

	# a rubber stamp on paper
	a = _buf(0.25)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = (sin(TAU * 150.0 * t) * 0.6 + _dark(0.35) * 0.5) * exp(-t * 28.0) * 0.7
	streams["stamp"] = _wav(a)

	# receipt printer
	a = _buf(0.9)
	for i in a.size():
		var t := float(i) / RATE
		var tick := 0.5 + 0.5 * signf(sin(TAU * 38.0 * t))
		var env := minf(1.0, t * 30.0) * minf(1.0, (0.9 - t) * 12.0)
		a[i] = (_noise() * 0.12 * tick + sin(TAU * 520.0 * t) * 0.05) * env
	streams["print"] = _wav(a)

	a = _buf(0.5)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = 0.26 * _saw(100.0 * t) + 0.12 * sin(TAU * 200.0 * t) + 0.05 * _noise()
	streams["motor"] = _wav(a, true)

	a = _buf(0.5)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = 0.2 * sin(TAU * 150.0 * t) * (0.7 + 0.3 * sin(TAU * 8.0 * t)) + 0.1 * _saw(300.0 * t) + 0.04 * _noise()
	streams["whir"] = _wav(a, true)

	a = _buf(2.0)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = 0.22 * _dark(0.05) + 0.025 * sin(TAU * 60.0 * t)
	streams["air"] = _wav(a, true)

	# 1.14.2: 비상 방송 chimes (딩동댕동 up before, down after) and the radio's sounds: the talk
	# permit chirp, the two-note end-of-talk beep, the short hiss when a call comes in, the call tone
	for k in 2:
		var seq: Array = [392.0, 493.9, 587.3, 784.0] if k == 0 else [784.0, 587.3, 493.9, 392.0]
		a = _buf(Comms.CHIME_GAP * 4 + 1.4)
		for i in a.size():
			var t := float(i) / RATE
			var v := 0.0
			for n in 4:
				var u := t - n * Comms.CHIME_GAP
				if u >= 0.0:
					var f: float = seq[n]
					v += (sin(TAU * f * u) + 0.25 * sin(TAU * 2.0 * f * u) + 0.08 * sin(TAU * 3.01 * f * u)) * minf(1.0, u * 300.0) * exp(-u * 2.2)
			a[i] = v * 0.16 * minf(1.0, (a.size() - i) / (RATE * 0.2))
		streams["pa_in" if k == 0 else "pa_out"] = _wav(a)

	a = _buf(0.09)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = tanh(3.0 * sin(TAU * 1450.0 * t)) * minf(1.0, t * 400.0) * minf(1.0, (0.09 - t) * 200.0) * 0.16
	streams["radio_key"] = _wav(a)

	a = _buf(0.2)
	for i in a.size():
		var t := float(i) / RATE
		var f := 1250.0 if t < 0.07 else 940.0
		var gate := 0.0 if (t > 0.065 and t < 0.085) else 1.0
		a[i] = tanh(3.0 * sin(TAU * f * t)) * gate * minf(1.0, t * 400.0) * minf(1.0, (0.2 - t) * 120.0) * 0.15
	streams["radio_roger"] = _wav(a)

	a = _buf(0.22)
	_lp = 0.0
	for i in a.size():
		var t := float(i) / RATE
		var hiss := _noise() - _dark(0.25)
		a[i] = hiss * 0.22 * minf(1.0, t * 150.0) * exp(-t * 9.0) + (0.25 * exp(-t * 260.0) * sin(TAU * 900.0 * t))
	streams["radio_open"] = _wav(a)

	a = _buf(0.75)
	for i in a.size():
		var t := float(i) / RATE
		var k2 := int(t / 0.125) % 3
		var u := fmod(t, 0.125)
		var f: float = [1046.5, 1318.5, 1568.0][k2]
		a[i] = tanh(2.5 * sin(TAU * f * t)) * minf(1.0, u * 300.0) * exp(-u * 14.0) * 0.13
	streams["radio_call"] = _wav(a)
