class_name Tel
extends Node3D
## 1.15: 내선 전화. Five wall phones that really call each other: 001 상황실, 002 1층, 003 2층,
## 004 지하, 005 EPS실. Dial three numbers (or tap the card), the other phone rings, somebody picks
## up: a friend standing there, or the person on duty, who answers in their own voice. Friends can
## talk to each other with the microphone; only the two of them hear it.

const EXT := [["001", "3층 상황실"], ["002", "1층 매장"], ["003", "2층"], ["004", "지하 창고"], ["005", "EPS실"]]
## What you can say without a microphone
const LINES := ["거기 이상 없나요?", "네, 이상 없어요", "지금 뭐 하고 있어요?", "밖에 날씨 어때요?", "여기로 와 주세요", "수고하세요"]
## What the person on duty says back (the clips are assets/voice/tel_*)
const HI := ["네, 3층 상황실입니다.", "네, 1층 가게입니다.", "네, 2층 홀입니다.", "네, 지하 창고입니다.", "네, EPS실입니다."]
const OK := ["네, 카메라로 보고 있는데 이상 없어요.", "네, 조용하고 이상 없어요.", "네, 2층도 이상 없어요.", "네, 창고도 이상 없어요.", "네, 전기 설비 모두 정상이에요."]
const DOING := ["카메라 화면을 하나씩 돌려 보고 있어요.", "동전 교환기에 동전을 채우고 있어요.", "쉼터 자판기를 채우고 있어요.", "인형 상자를 정리하고 있어요.", "차단기를 하나씩 점검하고 있어요."]
const SKY := {"clear": "밖은 맑아요. 걷기 좋은 날씨예요.", "few": "구름이 조금 있지만 맑은 편이에요.", "cloudy": "하늘이 잔뜩 흐려요.", "wind": "바람이 꽤 세게 불어요. 낙엽이 날려요.",
	"fog": "안개가 껴서 골목 끝이 잘 안 보여요.", "dust": "황사가 심해요. 나갈 때 마스크 쓰세요.", "drizzle": "이슬비가 조금씩 내려요.", "rain": "비가 와요. 우산 챙기세요.",
	"storm": "천둥 번개가 쳐요. 밖에 나가지 마세요.", "sleet": "진눈깨비가 내려요. 길이 질척거려요.", "snow": "눈이 와요. 길이 하얘졌어요.", "blizzard": "눈보라가 쳐요. 앞이 잘 안 보여요."}
const CALLS := ["상황실입니다. 그쪽은 이상 없나요?", "1층입니다. 지금 손님이 없어서 조용하네요. 위에는 어때요?"]
const RATE := 22050
## How long a phone rings before the person on duty takes it, when friends are in the room
const WAIT_FRIEND := 14.0
const RING_FOR := 20.0

var main: Node
var fl: Floors
## off · idle (dial tone) · dial · out (ringing there) · talk · busy · none (no such number) · ended
var st := "off"
var me := -1
var other := -1
var peer := 0  # 0: the person on duty, otherwise the friend's id
var digits := ""
var log: Array = []  # [mine, words]
var mic := false
var talk_from := 0.0
var talk_len := 0.0
## Phones ringing now for someone to pick up: ext → {a: from which ext, id: whose call, t: seconds}
var incs := {}
var _phones: Array = []  # {ring: AudioStreamPlayer3D, hand: Node3D, lamp: MeshInstance3D}
var _ringing := {}  # ext → seconds it has been ringing
var _busy := {}  # ext → true while friends talk on it
var _t := 0.0
var _pick_at := 0.0
var _go := 0.0
var _auto: Array = []
var _auto_t := 0.0
var _reply: Array = []  # [seconds left, clip, words, hang up after]
var _bye := false
var _tone: AudioStreamPlayer
var _say: AudioStreamPlayer
var _tones := {}
var _call_t := 210.0
var _lamp_on: StandardMaterial3D
var _lamp_off: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_make_sounds()
	_tone = AudioStreamPlayer.new()
	_tone.bus = "Tel"
	add_child(_tone)
	_say = AudioStreamPlayer.new()
	_say.bus = "Tel"
	add_child(_say)
	_say.finished.connect(_said)
	_lamp_on = Mk.glow(Color("#ff4a34"), 3.0)
	_lamp_off = Mk.mat(Color("#7a2a22"), 0.4)
	_phone(0, ControlRoom.O3 + Vector3(-0.92, 1.42, 3.5), 0.0)
	_phone(1, Vector3(-3.94, 1.42, 4.45), 0.0)
	_phone(2, Floors.O2 + Vector3(2.6, 1.42, -0.37), 90.0)
	_phone(3, Floors.OB + Vector3(-1.46, 1.42, 2.2), 0.0)
	_phone(4, Floors.OB + Vector3(4.56, 1.42, -0.45), 180.0)


## A wall phone: the wall plate, the body with its little display, twelve keys and a ringing lamp,
## the handset hanging on the left with its coiled cord, the number card above it. Front towards -z.
func _phone(k: int, at: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = rot
	add_child(n)
	var body := Mk.mat(Color("#dedace"), 0.5)
	var dark := Mk.mat(Color("#33363a"), 0.5)
	var s := Node3D.new()
	n.add_child(s)
	Mk.box(s, Vector3(0.15, 0.2, 0.01), Vector3(0, 0, -0.005), Mk.mat(Color("#b9b5aa"), 0.6))
	Mk.soft(s, Vector3(0.19, 0.25, 0.042), Vector3(0, 0, -0.031), body, 0.012)
	Mk.soft(s, Vector3(0.062, 0.236, 0.012), Vector3(0.06, 0, -0.054), Mk.mat(Color("#cbc6b9"), 0.55), 0.005)
	for sy in [-0.082, 0.082]:
		Mk.cyl(s, 0.024, 0.01, Vector3(0.06, sy, -0.0625), dark, Vector3(90, 0, 0), -1.0, 20)
	Mk.box(s, Vector3(0.014, 0.012, 0.016), Vector3(0.06, 0.046, -0.064), dark)
	Mk.box(s, Vector3(0.098, 0.048, 0.003), Vector3(-0.036, 0.082, -0.0525), dark)
	Mk.box(s, Vector3(0.088, 0.038, 0.002), Vector3(-0.036, 0.082, -0.0545), Mk.glow(Color("#b9c9bb"), 0.45))
	for i in 12:
		Mk.soft(s, Vector3(0.024, 0.0165, 0.008), _key_at(i), Mk.mat(Color("#f2f0ea") if i != 9 and i != 11 else Color("#c9c6bd"), 0.5), 0.003)
	Mk.box(s, Vector3(0.098, 0.012, 0.004), Vector3(-0.036, -0.101, -0.053), Mk.mat(Color("#3f7d56"), 0.5))
	Mk.box(s, Vector3(0.2, 0.05, 0.003), Vector3(0, 0.16, -0.0015), Mk.mat(Color("#fbfaf6"), 0.85))
	Mk.merge(s)
	var names := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]
	for i in 12:
		var l := fl._text(n, names[i], _key_at(i) + Vector3(0, 0, -0.0046), 34, Color("#24272b"), Mk.font_b, 0.0003, 180.0)
		l.visibility_range_end = 2.2
	fl._text(n, str(EXT[k][0]), Vector3(-0.036, 0.083, -0.0562), 74, Color("#18241c"), Mk.dot_b, 0.0004, 180.0, false)
	fl._text(n, "내선 %s   %s" % [EXT[k][0], EXT[k][1]], Vector3(0, 0.16, -0.0036), 46, Color("#22303c"), Mk.font_b, 0.00042, 180.0)
	var lamp := Mk.cyl(n, 0.007, 0.008, Vector3(-0.078, 0.114, -0.054), _lamp_off, Vector3(90, 0, 0), -1.0, 14)
	var hand := Node3D.new()
	hand.position = Vector3(0.06, 0, -0.084)
	n.add_child(hand)
	var hc := Mk.mat(Color("#e6e2d7"), 0.45)
	Mk.soft(hand, Vector3(0.036, 0.15, 0.02), Vector3(0, 0, -0.008), hc, 0.009)
	for sy in [-0.082, 0.082]:
		Mk.cyl(hand, 0.026, 0.026, Vector3(0, sy, 0.0), hc, Vector3(90, 0, 0), 0.022, 22)
		Mk.cyl(hand, 0.018, 0.002, Vector3(0, sy, 0.0135), dark, Vector3(90, 0, 0), -1.0, 18)
	var pts: Array = []
	for i in 90:
		var u := i / 89.0
		var c := Vector3(0.06 + 0.045 * sin(u * PI), -0.108 - 0.15 * sin(u * PI) + 0.01 * u, -0.078 + 0.04 * u)
		var a := u * TAU * 16.0
		pts.append(c + Vector3(cos(a) * 0.0055, sin(a) * 0.0055, 0.0))
	Mk.tube(n, pts, 0.0016, Mk.mat(Color("#d2cec2"), 0.5))
	var rg := AudioStreamPlayer3D.new()
	rg.stream = _tones.ring
	rg.bus = "Sfx"
	rg.unit_size = 3.5
	rg.max_distance = 22.0
	rg.volume_db = -3.0
	rg.position = Vector3(0, 0, -0.06)
	n.add_child(rg)
	_phones.append({"node": n, "ring": rg, "hand": hand, "lamp": lamp})
	var q := Basis(Vector3.UP, deg_to_rad(rot))
	fl._usable("tel:%d" % k, Vector3(0.26, 0.36, 0.1), at + q * Vector3(0, -0.02, -0.06), rot)


static func _key_at(i: int) -> Vector3:
	return Vector3(-0.004 - (i % 3) * 0.032, 0.037 - floorf(i / 3.0) * 0.0335, -0.0555)


## Where a phone hangs (tests, and the direction of a ringing one).
func place(k: int) -> Transform3D:
	return (_phones[k].node as Node3D).global_transform


# --- sounds ------------------------------------------------------------------------------------

func _make_sounds() -> void:
	_tones.ring = _wav(3.0, true, func(t: float) -> float:
		if t > 1.05:
			return 0.0
		var f := 1050.0 if fmod(t, 0.09) < 0.045 else 1320.0
		return tanh(1.8 * sin(TAU * f * t)) * 0.24 * minf(1.0, t * 90.0) * clampf((1.05 - t) * 40.0, 0.0, 1.0))
	_tones.dial = _wav(1.0, true, func(t: float) -> float: return 0.1 * (sin(TAU * 350.0 * t) + sin(TAU * 440.0 * t)))
	_tones.back = _wav(3.0, true, func(t: float) -> float:
		return 0.1 * (sin(TAU * 440.0 * t) + sin(TAU * 480.0 * t)) * clampf(t * 80.0, 0.0, 1.0) * clampf((1.0 - t) * 80.0, 0.0, 1.0))
	_tones.busy = _wav(1.0, true, func(t: float) -> float:
		return 0.1 * (sin(TAU * 480.0 * t) + sin(TAU * 620.0 * t)) * clampf(t * 120.0, 0.0, 1.0) * clampf((0.5 - t) * 120.0, 0.0, 1.0))
	var lo := [697.0, 770.0, 852.0, 941.0]
	var hi := [1209.0, 1336.0, 1477.0]
	for i in 12:
		var a: float = lo[i / 3]
		var b: float = hi[i % 3]
		Sfx.streams["tel_k%d" % i] = _wav(0.15, false, func(t: float) -> float:
			return 0.13 * (sin(TAU * a * t) + sin(TAU * b * t)) * clampf(t * 300.0, 0.0, 1.0) * clampf((0.15 - t) * 200.0, 0.0, 1.0))
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for nm in ["tel_up", "tel_down"]:
		var at: float = 0.02 if nm == "tel_up" else 0.07
		Sfx.streams[nm] = _wav(0.22, false, func(t: float) -> float:
			var v := r.randf_range(-1.0, 1.0) * exp(-t * 120.0) * 0.5
			if t > at:
				v += r.randf_range(-1.0, 1.0) * exp(-(t - at) * 90.0) * 0.35 + sin(TAU * 210.0 * t) * exp(-(t - at) * 60.0) * 0.4
			return v)


func _wav(dur: float, looped: bool, f: Callable) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		b.encode_s16(i * 2, int(clampf(float(f.call(float(i) / RATE)), -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = b
	if looped:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = n
	return s


func _hum(nm: String) -> void:
	_tone.stop()
	if nm != "":
		_tone.stream = _tones[nm]
		_tone.volume_db = Comms.sfx_db() - 4.0
		_tone.play()


# --- using a phone --------------------------------------------------------------------------------

func _net() -> bool:
	var tg: Together = main.together
	return tg.in_room() and tg.tel_ok and tg.head_count() > 1


func _send(d: Dictionary) -> void:
	d.t = "tel"
	main.together.send_msg(d)


func place_name(k: int) -> String:
	return str(EXT[k][1]) if k >= 0 and k < EXT.size() else ""


## Who is at the other end.
func who() -> String:
	return main.together.who(peer) if peer > 0 else place_name(other)


## E at a phone: pick it up. If it rings, that is the answer.
func use(k: int) -> void:
	me = k
	digits = ""
	log = []
	_reply = []
	_auto = []
	_go = 0.0
	mic = false
	_bye = false
	Sfx.play("tel_up", -4.0)
	if incs.has(k):
		var c: Dictionary = incs[k]
		incs.erase(k)
		_ring(k, false)
		other = int(c.a)
		peer = int(c.id)
		if peer > 0:
			_send({"op": "pick", "to": peer})
		_connect()
		if peer == 0:
			var w := 1 if other == 1 else 0
			_reply = [0.5, "tel_call_%d" % w, CALLS[w], false]
	elif _busy.has(k):
		st = "busy"
		_hum("busy")
	else:
		st = "idle"
		other = -1
		peer = 0
		_hum("dial")
	_hands()
	if main.has_method("_pause"):
		main.call("_pause", "tel")


func key(c: String) -> void:
	if not (st in ["idle", "dial", "ended", "busy", "none"]) or digits.length() >= 3 and st == "dial":
		return
	if st != "dial":
		digits = ""
		_say.stop()
		st = "dial"
		log = []
	_hum("")
	var i := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"].find(c)
	Sfx.play("tel_k%d" % maxi(i, 0), -6.0)
	digits += c
	if digits.length() == 3:
		_go = 0.45


func erase() -> void:
	if st == "dial" and _go <= 0.0 and digits != "":
		digits = digits.substr(0, digits.length() - 1)
		Sfx.play("tick", -8.0)


## From the number card: the three keys go down one after another.
func dial_ext(e: int) -> void:
	if not (st in ["idle", "dial", "ended", "busy", "none"]) or _go > 0.0:
		return
	if st == "dial":
		digits = ""
	_auto = Array(str(EXT[e][0]).split(""))
	_auto_t = 0.0


func _call() -> void:
	var e := -1
	for i in EXT.size():
		if str(EXT[i][0]) == digits:
			e = i
	_t = 0.0
	if e < 0:
		st = "none"
		_speak("tel_none")
		return
	other = e
	peer = 0
	if e == me or _busy.has(e) or incs.has(e):
		st = "busy"
		_hum("busy")
		return
	st = "out"
	_hum("back")
	_ring(e, true)
	if _net():
		_send({"op": "ring", "a": me, "b": e})
		_pick_at = WAIT_FRIEND
	else:
		_pick_at = _rng.randf_range(3.3, 6.2)


func _connect() -> void:
	st = "talk"
	talk_from = Comms._now()
	_hum("")
	_ring(other, false)
	fl.ctrl._log_add("내선 · %s → %s" % [EXT[me][0], EXT[other][0]] if other >= 0 else "내선 통화")


func _over() -> void:
	talk_len = Comms._now() - talk_from
	st = "ended"
	digits = ""
	_reply = []
	_set_mic(false)
	_hum("busy")


## Say one of the six lines.
func say(i: int) -> void:
	if st != "talk" or i < 0 or i >= LINES.size() or (peer == 0 and (not _reply.is_empty() or _say.playing)):
		return
	log.append([true, LINES[i]])
	Sfx.play("tick", -8.0)
	if peer > 0:
		_send({"op": "say", "to": peer, "i": i})
		return
	var k := other
	var clip := ""
	var words := ""
	match i:
		0:
			clip = "tel_ok_%d" % k
			words = OK[k]
			if fl.fire.ringing:
				clip = "tel_fire_%d" % k
				words = "지금 화재 경보가 울리고 있어요. 어서 확인해 주세요!"
		1:
			clip = "tel_ack_%d" % k
			words = "네, 확인했어요. 고마워요."
		2:
			clip = "tel_do_%d" % k
			words = DOING[k]
		3:
			if k <= 1:
				clip = "tel_wx_%s_%d" % [fl.weather, k]
				words = str(SKY.get(fl.weather, SKY.clear))
			else:
				clip = "tel_blind_%d" % k
				words = "여기서는 밖이 안 보여요. 1층에 물어봐 주세요."
		4:
			clip = "tel_come_%d" % k
			words = "네, 지금 바로 갈게요."
		5:
			clip = "tel_bye_%d" % k
			words = "네, 수고하세요."
	_reply = [0.75, clip, words, i == 5]


## Put the handset back.
func hang() -> void:
	if st == "off":
		return
	if st == "out":
		_ring(other, false)
		if _net():
			_send({"op": "stop"})
	elif st == "talk" and peer > 0:
		_send({"op": "end", "to": peer})
	_hum("")
	_say.stop()
	_reply = []
	_auto = []
	_set_mic(false)
	Sfx.play("tel_down", -4.0)
	st = "off"
	me = -1
	other = -1
	peer = 0
	_hands()


func toggle_mic() -> void:
	if st != "talk" or peer <= 0:
		Sfx.play("fail", -6.0)
		return
	_set_mic(not mic)


func _set_mic(on: bool) -> void:
	if on == mic:
		return
	var cm: Comms = main.comms
	if on:
		mic = cm._mic_on()
	else:
		mic = false
		cm._mic_off()


func _speak(clip: String) -> void:
	_say.stop()
	_say.stream = Comms.clip(clip)
	_say.volume_db = Comms.sfx_db()
	if _say.stream != null and not Comms.tts_off:
		_say.play()


func _said() -> void:
	if _bye and st == "talk" and peer == 0:
		_bye = false
		_over()


# --- ringing ----------------------------------------------------------------------------------------

func _ring(k: int, on: bool) -> void:
	if k < 0 or k >= _phones.size():
		return
	var p: AudioStreamPlayer3D = _phones[k].ring
	if on:
		_ringing[k] = 0.0
		p.play()
	else:
		_ringing.erase(k)
		p.stop()
		(_phones[k].lamp as MeshInstance3D).material_override = _lamp_off


func ringing(k: int) -> bool:
	return incs.has(k)


func _hands() -> void:
	for k in _phones.size():
		(_phones[k].hand as Node3D).visible = k != me and not _busy.has(k)


## Someone calls the phone k: a friend (id) or the person on duty (0).
func incoming(k: int, from: int, id: int) -> void:
	if k == me or incs.has(k):
		if id > 0:
			_send({"op": "busy", "to": id})
		return
	incs[k] = {"a": from, "id": id}
	_ring(k, true)
	if int({1: 1, 2: 2, 3: 0, 4: 3}.get(main.comms.my_zone(), -1)) == k or (k == 4 and main.comms.my_zone() == 4):
		main.hud.toast_msg("%s 전화가 울려요" % place_name(k), 3.0)


func _process(dt: float) -> void:
	if main.player == null:
		return
	for k in _ringing.keys():
		_ringing[k] = float(_ringing[k]) + dt
		var lit := fmod(float(_ringing[k]), 3.0) < 1.05 and fmod(float(_ringing[k]), 0.3) < 0.17
		(_phones[k].lamp as MeshInstance3D).material_override = _lamp_on if lit else _lamp_off
		if incs.has(k) and float(_ringing[k]) > RING_FOR:
			incs.erase(k)
			_ring(k, false)
	if st == "off":
		_duty(dt)
		return
	# the page was closed some other way: the handset goes back too
	if not main.hud.menu_open() or str(main.hud.page) != "tel":
		hang()
		return
	_t += dt
	if not _auto.is_empty():
		_auto_t -= dt
		if _auto_t <= 0.0:
			_auto_t = 0.17
			key(str(_auto.pop_front()))
	if _go > 0.0:
		_go -= dt
		if _go <= 0.0:
			_call()
	if st == "out" and _t >= _pick_at:
		if _net():
			_send({"op": "stop"})
		_connect()
		_reply = [0.25, "tel_hi_%d" % other, HI[other], false]
	if st == "talk" and not _reply.is_empty():
		_reply[0] = float(_reply[0]) - dt
		if float(_reply[0]) <= 0.0:
			var r := _reply
			_reply = []
			log.append([false, str(r[2])])
			_bye = bool(r[3])
			_speak(str(r[1]))
			if _bye and not _say.playing:
				_said()


## On a quiet shift the 상황실 (or the shop, when you sit upstairs) rings you now and then.
func _duty(dt: float) -> void:
	if main.mode != "walk" or get_tree().paused or main.together.in_room() or not incs.is_empty():
		return
	_call_t -= dt
	if _call_t > 0.0:
		return
	_call_t = _rng.randf_range(260.0, 420.0)
	var k := int({1: 1, 2: 2, 3: 0, 4: 3}.get(main.comms.my_zone(), -1))
	if k >= 0:
		incoming(k, 1 if k == 0 else 0, 0)


# --- 같이 놀기 ------------------------------------------------------------------------------------

func hear(d: Dictionary) -> void:
	var id := int(d.get("id", 0))
	var tg: Together = main.together
	if tg.blocked.has(id) or not tg.peers.has(id):
		return
	var to := int(d.get("to", 0))
	match str(d.get("op", "")):
		"ring":
			var a := clampi(int(d.get("a", 0)), 0, EXT.size() - 1)
			_busy[a] = true
			incoming(clampi(int(d.get("b", 0)), 0, EXT.size() - 1), a, id)
		"stop":
			_drop(id)
		"pick":
			for k in incs.keys():
				if int(incs[k].id) == to:
					_busy[k] = true
					incs.erase(k)
					_ring(k, false)
			if to == tg.my_id:
				if st == "out":
					peer = id
					_busy[other] = true
					_connect()
				elif not (st == "talk" and peer == id):
					_send({"op": "busy", "to": id})
		"end":
			_busy.clear()
			if to == tg.my_id and st == "talk" and peer == id:
				_over()
		"busy":
			if to == tg.my_id and (st == "out" or st == "talk" and peer == id):
				_ring(other, false)
				_set_mic(false)
				st = "busy"
				_hum("busy")
		"say":
			if st == "talk" and peer == id:
				log.append([false, LINES[clampi(int(d.get("i", 0)), 0, LINES.size() - 1)]])
				Sfx.play("pop" if Sfx.streams.has("pop") else "tick", -8.0)
	_hands()


## A friend stopped calling, or left.
func _drop(id: int) -> void:
	for k in incs.keys():
		if int(incs[k].id) == id:
			_busy.erase(int(incs[k].a))
			incs.erase(k)
			_ring(k, false)


func gone(id: int) -> void:
	_drop(id)
	_busy.clear()
	if st == "talk" and peer == id:
		_over()
	_hands()


func room_off() -> void:
	for k in incs.keys():
		if int(incs[k].id) > 0:
			incs.erase(k)
			_ring(k, false)
	_busy.clear()
	if st == "talk" and peer > 0:
		_over()
	_hands()
