extends Node
## Short sounds are synthesised once at start-up; music, weather and the radio are recordings in assets/audio.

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
	# 여러 소리가 겹칠 때 출력이 잘리지 않도록 제한한다.
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.5
	AudioServer.add_bus_effect(0, limiter)
	for b in ["Music", "Sfx", "Env"]:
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
	bgm = _music("res://assets/audio/bgm_warm.wav", -1.0)
	bgm.stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	bgm.finished.connect(_next_bgm)
	# 1.23.0: 방 안의 잔잔한 소리 · 비 · 바람은 환경 소리로 (배경음을 줄여도 비 소리는 남는다)
	room = _music("res://assets/audio/room.wav", -16.5, "Env")
	rain = _music("res://assets/audio/rain.wav", -11.5, "Env")
	wind = _music("res://assets/audio/wind.wav", -14.5, "Env")
	for k in 4:
		streams["thunder_%d" % k] = load("res://assets/audio/thunder_%d.wav" % k)
	# 무전기: the talk button, a call coming in, the end of talk (and radio_hiss, which Comms lays under a call)
	for k in ["radio_key", "radio_open", "radio_roger"]:
		streams[k] = load("res://assets/audio/%s.wav" % k)
	# 1.26.9: 사용자가 제공한 무전기 효과음 원본을 수신 개방음으로 쓴다.
	streams["radio_user"] = load("res://assets/audio/radio_user.wav")
	streams["radio_open"] = streams["radio_user"]
	apply_sound()


func _music(path: String, db: float, to := "Music") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamWAV = load(path)
	if s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.volume_db = db
	p.bus = to
	add_child(p)
	return p


## 1.26.3: 골목 문화회관 안에서는 배경 음악을 줄였다가 멈춘다 (나오면 이어서)
var _quiet := false
var _qt: Tween


func hall(on: bool) -> void:
	if on == _quiet or bgm == null:
		return
	_quiet = on
	if _qt != null:
		_qt.kill()
	_qt = create_tween()
	if on:
		_qt.tween_property(bgm, "volume_db", -60.0, 0.8)
		_qt.tween_callback(func() -> void: bgm.stream_paused = true)
	else:
		bgm.stream_paused = false
		_qt.tween_property(bgm, "volume_db", -1.0, 0.8)


const BGM_TRACKS := ["res://assets/audio/bgm_warm.wav", "res://assets/audio/bgm_strings.wav", "res://assets/audio/bgm_guitar.wav", "res://assets/audio/bgm_winds.wav"]
var _bgm_index := 0

func _next_bgm() -> void:
	_bgm_index = (_bgm_index + 1) % BGM_TRACKS.size()
	bgm.stream = load(BGM_TRACKS[_bgm_index])
	if not _quiet:
		bgm.play()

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


## Volumes are 0–100 (1.23.0); 0 mutes the bus. Env: 비 · 바람 · 환풍기 · 냉난방 · 물 · 큰길의 차.
func apply_sound() -> void:
	for pair in [["Music", int(Save.data.get("bgm", 85))], ["Sfx", int(Save.data.get("sfx", 80))], ["Env", int(Save.data.get("env", 80))]]:
		var i := AudioServer.get_bus_index(pair[0])
		var v: int = pair[1]
		AudioServer.set_bus_mute(i, v <= 0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 1) / 100.0))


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


## 1.17.0: 화장실: 물 내리는 소리, 수도, 손 건조기, 미닫이문, 비상벨
func _restroom() -> void:
	var a := _buf(4.2)
	var lo := 0.0
	var hi := 0.0
	for i in a.size():
		var t := float(i) / RATE
		var w := _noise()
		lo += (w - lo) * 0.09
		hi += (w - hi) * 0.4
		var rush := clampf(t * 9.0, 0.0, 1.0) * clampf((2.1 - t) * 1.3, 0.0, 1.0)
		var fill := clampf((t - 1.2) * 1.2, 0.0, 1.0) * clampf((4.1 - t) * 1.1, 0.0, 1.0)
		a[i] = rush * (lo * 0.95 + (hi - lo) * 0.2) * (1.0 + 0.35 * sin(TAU * (5.0 - t) * t)) + fill * (hi - lo) * 0.07 + (0.3 * sin(TAU * 70.0 * t) * exp(-t * 30.0))
	streams["flush"] = _wav(a)
	a = _buf(3.5)
	lo = 0.0
	hi = 0.0
	for i in a.size():
		var t := float(i) / RATE
		var w := _noise()
		lo += (w - lo) * 0.12
		hi += (w - hi) * 0.55
		a[i] = ((hi - lo) * 0.2 + lo * 0.12 * (0.7 + 0.3 * sin(TAU * 13.0 * t + 3.0 * sin(TAU * 2.1 * t)))) * clampf(t * 12.0, 0.0, 1.0) * clampf((3.4 - t) * 8.0, 0.0, 1.0)
	streams["tap"] = _wav(a)
	a = _buf(3.6)
	lo = 0.0
	for i in a.size():
		var t := float(i) / RATE
		lo += (_noise() - lo) * 0.3
		var on := clampf(t * 2.2, 0.0, 1.0) * clampf((3.6 - t) * 1.9, 0.0, 1.0)
		a[i] = on * (lo * 0.5 + 0.06 * _saw(190.0 * on * t) + 0.04 * sin(TAU * 385.0 * t))
	streams["dryer"] = _wav(a)
	a = _buf(0.55)
	_lp = 0.0
	for i in a.size():
		var t := float(i) / RATE
		a[i] = _dark(0.14) * 0.5 * sin(PI * minf(1.0, t / 0.45)) + 0.28 * sin(TAU * 120.0 * t) * exp(-absf(t - 0.43) * 70.0)
	streams["slide"] = _wav(a)
	a = _buf(0.9)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = tanh(2.2 * sin(TAU * (960.0 if fmod(t, 0.3) < 0.15 else 770.0) * t)) * 0.2 * clampf((0.9 - t) * 30.0, 0.0, 1.0) * clampf(t * 200.0, 0.0, 1.0)
	streams["wcbell"] = _wav(a)
	# 1.24.4: 도감 책장 넘기는 소리 (종이가 스치고, 끝에 살짝 내려앉는다)
	a = _buf(0.34)
	lo = 0.0
	hi = 0.0
	for i in a.size():
		var t := float(i) / RATE
		var w := _noise()
		lo += (w - lo) * 0.18
		hi += (w - hi) * 0.6
		var sw := sin(PI * minf(1.0, t / 0.26)) * (0.6 + 0.4 * sin(TAU * 23.0 * t))
		a[i] = ((hi - lo) * 0.3 + lo * 0.16) * sw + _dark(0.08) * 0.35 * exp(-absf(t - 0.27) * 60.0)
	streams["page"] = _wav(a)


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
		a[i] = 0.16 * sin(TAU * 100.0 * t) + 0.09 * sin(TAU * 200.0 * t) + 0.035 * sin(TAU * 300.0 * t)
	streams["motor"] = _wav(a, true)

	a = _buf(0.5)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = 0.16 * sin(TAU * 150.0 * t) * (0.7 + 0.3 * sin(TAU * 8.0 * t)) + 0.06 * sin(TAU * 300.0 * t)
	streams["whir"] = _wav(a, true)

	# 엘리베이터: 문이 미끄러지는 소리, 도착 종, 올라가고 내려가는 소리
	a = _buf(1.0)
	for i in a.size():
		var t := float(i) / RATE
		var env := minf(1.0, t * 12.0) * minf(1.0, (1.0 - t) * 9.0)
		a[i] = (_dark(0.16) * 0.55 + 0.05 * sin(TAU * 92.0 * t) + 0.03 * sin(TAU * 187.0 * t)) * env
		if t > 0.9:
			a[i] += _dark(0.3) * exp(-(t - 0.9) * 60.0) * 0.5
	streams["lift_door"] = _wav(a)
	a = _buf(1.5)
	for i in a.size():
		var t := float(i) / RATE
		var v := 0.0
		for q: Array in [[0.0, 987.8], [0.32, 784.0]]:
			var w := t - float(q[0])
			if w > 0.0:
				v += (sin(TAU * float(q[1]) * w) + 0.35 * sin(TAU * float(q[1]) * 2.01 * w) * exp(-w * 6.0)) * exp(-w * 3.6) * minf(1.0, w * 400.0)
		a[i] = v * 0.22
	streams["lift_ding"] = _wav(a)
	a = _buf(2.0)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = 0.07 * sin(TAU * 55.0 * t) + 0.035 * sin(TAU * 110.0 * t) * (0.8 + 0.2 * sin(TAU * 3.0 * t)) + 0.012 * sin(TAU * 440.0 * t)
	streams["lift_run"] = _wav(a, true)

	a = _buf(2.0)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = 0.025 * sin(TAU * 60.0 * t) + 0.012 * sin(TAU * 120.0 * t)
	streams["air"] = _wav(a, true)

	# an exhaust fan (Hvac): the motor's hum, the rush of air, the beat of the blades. Three seconds that close on
	# themselves: every tone fits a whole number of times, the noise is faded into its own beginning
	a = _buf(3.0)
	var xf := int(0.25 * RATE)
	var air := PackedFloat32Array()
	air.resize(a.size() + xf)
	_lp = 0.0
	var mid := 0.0
	for i in air.size():
		var w := _noise()
		_lp += (w - _lp) * 0.32
		mid += (_lp - mid) * 0.045
		air[i] = (_lp - mid) * 0.34 + mid * 0.5
	for i in a.size():
		var t := float(i) / RATE
		var w := air[i + xf]
		if i >= a.size() - xf:
			var u := float(i - a.size() + xf) / xf
			w = w * sqrt(1.0 - u) + air[i - a.size() + xf] * sqrt(u)
		a[i] = w * (1.0 + 0.22 * sin(TAU * 41.0 * t)) * (1.0 + 0.06 * sin(TAU * t * 2.0 / 3.0)) + 0.034 * sin(TAU * 120.0 * t) + 0.022 * sin(TAU * 240.0 * t) + 0.012 * sin(TAU * 205.0 * t)
	streams["fan"] = _wav(a, true)

	_restroom()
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

