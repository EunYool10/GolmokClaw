class_name Tel
extends Node3D
## 1.15: 내선 전화. Five wall phones that really call each other: 001 상황실, 002 1층, 003 2층,
## 004 지하, 005 EPS실. Dial three numbers (or tap the card), the other phone rings, somebody picks
## up: a friend standing there, or the person on duty, who answers in their own voice. Friends can
## talk to each other with the microphone; only the two of them hear it.

const EXT := [["001", "3층 상황실"], ["002", "1층 매장"], ["003", "2층"], ["004", "지하 창고"], ["005", "EPS실"],
	["006", "1층 화장실"], ["007", "2층 화장실"], ["008", "3층 화장실"], ["009", "지하 화장실"],
	["010", "3.5층"], ["011", "서버실"], ["012", "대강당 무대 뒤"], ["013", "소강당 무대 뒤"], ["014", "문화회관 안내 데스크"], ["015", "부조종실"]]
## 1.24.4: 문화회관 무대 뒤 두 곳 (UP + 2, UP + 3). 아무도 안 받으면 상황실 자리로 넘어가고, 거기로 걸려 오는 전화는 없다
## 1.17.0: 화장실 전화는 지나가던 사람이 받을 수도 있지만, 보통은 아무도 받지 않는다
## 1.20.0: 3.5층과 서버실 전화. 아무도 안 받으면 상황실 자리로 넘어간다
const UP := 9
const NOANS := "지금은 받는 사람이 없어요. 잠시 후 다시 걸어 주세요."
## What you can say without a microphone
const LINES := ["거기 이상 없나요?", "네, 이상 없어요", "지금 뭐 하고 있어요?", "밖에 날씨 어때요?", "여기로 와 주세요", "수고하세요"]
const RATE := 22050
## How long a phone rings before the person on duty takes it, when friends are in the room
const WAIT_FRIEND := 14.0
const RING_FOR := 26.0
## How long after the answer begins the thing you asked for is done
const JOB_AT := 1.1

var main: Node
var fl: Floors
## off · idle (dial tone) · dial · out (ringing there) · talk · busy · none (no such number) · ended
var st := "off"
var me := -1
var other := -1
var places := {}  # 전화기 자리 (태블릿 지도)
var peer := 0  # 0: the person on duty, otherwise the friend's id
var digits := ""
var log: Array = []  # [0 the other · 1 me · 2 what was done, words]
var talk: Talk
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
var _reply: Array = []  # [seconds left, clip, words, hang up after, job]
var _job := Callable()
var _job_t := 0.0
## 전기가 나갔다고 걸려 온 횟수와 다음까지 남은 시간, 화재 때 걸 곳
var out_calls := 0
var _out_t := 12.0
var _fire_to := -1
var _fire_t := 0.0
var _fire_n := 0
var _was_k := -1
var _bye := false
var _tone: AudioStreamPlayer
var _say: AudioStreamPlayer
var _tones := {}
var _call_t := 210.0
var _lamp_on: StandardMaterial3D
var _lamp_off: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
## 화장실 비상벨: 몇 초 뒤 상황실이 그 층 화장실 전화로 건다
var _bell_f := -1
var _bell_t := 0.0
var _bell_q: Array = []  # 울린 순서대로 [화장실 번호, 칸]: 칸마다 따로 전화한다
var bell_at := [-1, -1]  # 지금 이야기하는 비상벨
var _fem_next := false


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	talk = Talk.new(self)
	fl.eps.pulled.connect(_on_pulled)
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
	_phone(0, ControlRoom.O3 + Vector3(-0.92, 1.42, ControlRoom.FRONT), 0.0)
	_phone(1, Vector3(-3.94, 1.42, 4.45), 0.0)
	_phone(2, Floors.O2 + Vector3(2.6, 1.42, -0.37), 90.0)
	_phone(3, Floors.OB + Vector3(-1.95, 1.42, 2.2), 0.0)
	# 1.26.2: EPS실을 넓히면서 옛 북쪽 벽이 없어져 전화기가 허공 (배전반 앞)에 떠 있었다: 문 옆 서쪽 벽으로
	_phone(4, Floors.OB + Vector3(3.1, 1.42, -0.3), -90.0)
	for f in 4:
		_phone(5 + f, Restroom.xf(f) * Vector3(1.283, 1.42, 0.0), float(Restroom.AT[f][1]) + 90.0)
	_phone(UP, ControlRoom.P(Vector3(10.75, Annex.LOFT + 1.42, 3.5)), 0.0)
	_phone(UP + 1, ControlRoom.P(Vector3(10.8, 1.42, 3.5)), 0.0)
	_phone(UP + 2, Vector3(148.0, 2.42, -7.65), -90.0)
	_phone(UP + 3, Vector3(178.2, 2.37, -0.206), 0.0)
	_phone(UP + 4, Vector3(168.348, 3.2, 22.5), 90.0)
	_phone(UP + 5, Vector3(161.48, 8.07, 16.19), 0.0)
	fl.wc.bell_rang.connect(func(i: int, k: int) -> void:
		_bell_q.append([i, k])
		if _bell_f < 0:
			_bell_f = i / 2
			_bell_t = 5.0)


## A wall phone: the wall plate, the body with its little display, twelve keys and a ringing lamp,
## the handset hanging on the left with its coiled cord, the number card above it. Front towards -z.
func _phone(k: int, at: Vector3, rot: float) -> void:
	places[k] = at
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
	rg.unit_size = 7.0
	rg.max_distance = 30.0
	rg.volume_db = 5.0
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
	# Original call-progress tone: a soft dual-tone burst with a clear pause between rings.
	# _call() starts this while the other handset rings, and _connect() stops it.
	_tones.back = _wav(6.0, true, func(t: float) -> float:
		var phase := fposmod(t, 6.0)
		if phase >= 1.8:
			return 0.0
		var edge := minf(clampf(phase * 48.0, 0.0, 1.0), clampf((1.8 - phase) * 48.0, 0.0, 1.0))
		return 0.105 * (sin(TAU * 440.0 * t) + sin(TAU * 480.0 * t)) * edge)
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
		_tone.volume_db = Comms.sfx_db() - 13.0
		_tone.play()


# --- using a phone --------------------------------------------------------------------------------

## Which room a phone speaks for: the two new ones belong to 상황실.
static func role(k: int) -> int:
	if k >= UP + 2:
		return -1  # 1.24.4: 문화회관은 어느 방 대신 받지도, 거기로 걸려 오지도 않는다
	return 0 if k >= UP else k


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
	if peer > 0:
		return main.together.who(peer)
	if other == 0 and st == "talk":
		return "%s · %s" % [place_name(other), Crew.NAMES[1 if talk.fem else 0]]
	return place_name(other)


## 상황실에서 받는 사람: 둘 다 자리에 있으면 번갈아, 한 사람이 나가 있으면 남은 사람이. 둘 다 없으면 null.
func _desk() -> Variant:
	var cr: Crew = main.get("crew")
	var both: bool = cr == null or cr.at_desk(0) and cr.at_desk(1)
	if both:
		_fem_next = not _fem_next
		return _fem_next
	if cr.at_desk(0):
		return false
	if cr.at_desk(1):
		return true
	return null


## 와 달라는 부탁: 상황실의 두 사람 중 한 명이 이 전화가 있는 곳으로 걸어온다.
func come(to := Vector3.INF) -> void:
	var cr: Crew = main.get("crew")
	if cr == null:
		return
	if to == Vector3.INF:
		to = place(me) * Vector3(0, -1.42, -0.7) if me >= 0 else (main.player as Node3D).global_position
	# 1.18: 적은 말에 이름이 있으면 그 사람이 온다
	var pk := -1
	for i in range(log.size() - 1, -1, -1):
		if int(log[i][0]) == 1:
			pk = cr.pick_in(str(log[i][1]))
			break
	if pk >= 2 and pk < Crew.G0 and cr.send(to, pk) >= 0:
		log.append([2, "%s 보냄" % Crew.NAMES[pk]])
		return
	cr.send(to, 1 if talk.fem else 0)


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
	talk.begin()
	Sfx.play("tel_up", -2.0)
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
			talk.fem = bool(c.get("fem", false))
			talk.begin(str(c.get("menu", "main")), c.get("ask", []))
			bell_at = c.get("at", [-1, -1])
			answer(str(c.get("clip", "tel_call_0")), str(c.get("words", Talk.CALLS[0][3])))
			_reply[0] = 0.5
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
	if not (st in ["idle", "dial", "ended", "busy", "none", "noans"]) or digits.length() >= 3 and st == "dial":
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
	if not (st in ["idle", "dial", "ended", "busy", "none", "noans"]) or _go > 0.0:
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
	if _net() and e < UP:
		_send({"op": "ring", "a": role(me) if role(me) >= 0 else me, "b": e})
		_pick_at = WAIT_FRIEND
	else:
		_pick_at = _rng.randf_range(3.3, 6.2) if e < 5 else (6.2 if e >= UP and role(me) != 0 else 9.0)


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


## What can be said now: [words, whether it leads to more]. A friend hears only the six lines.
func options() -> Array:
	if peer == 0:
		return talk.options()
	return LINES.map(func(l: String) -> Array: return [l, false])


func _wait() -> bool:
	return st != "talk" or (peer == 0 and (not _reply.is_empty() or _say.playing))


## Say one of them.
func say(i: int) -> void:
	if _wait() or i < 0 or i >= options().size():
		return
	Sfx.play("tick", -8.0)
	if peer > 0:
		log.append([1, LINES[i]])
		_send({"op": "say", "to": peer, "i": i})
		return
	talk.pick(i)


## 메모지에 직접 적은 말 (근무 중인 사람과 통화할 때만).
func type_in(s: String) -> bool:
	s = s.strip_edges()
	if s == "" or _wait() or peer != 0:
		return false
	Sfx.play("tick", -8.0)
	talk.understand(s)
	return true


## The person on duty is about to say this; job runs just after they begin.
func answer(clip: String, words: String, hang_up := false, job := Callable()) -> void:
	_reply = [0.75, clip, words, hang_up, job]


func _do_job() -> void:
	if not _job.is_valid():
		return
	var j := _job
	_job = Callable()
	var note := str(j.call())
	if note != "":
		log.append([2, note])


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
	# whatever was promised is done even when the handset goes down first
	_do_job()
	if not _reply.is_empty() and (_reply[4] as Callable).is_valid():
		_job = _reply[4]
		_do_job()
	_reply = []
	_auto = []
	_set_mic(false)
	Sfx.play("tel_down", -2.0)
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
	# 상황실의 여자 목소리 (운영진 토끼)
	if talk.fem and other == 0 and clip.begins_with("tel_") and Comms.clip("f_" + clip) != null:
		clip = "f_" + clip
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


## Someone calls the phone k: a friend (id) or the person on duty (0), who has something to say (more: clip,
## words, menu, ask).
func incoming(k: int, from: int, id: int, more := {}) -> void:
	if k == me or incs.has(k):
		if id > 0:
			_send({"op": "busy", "to": id})
		return
	incs[k] = {"a": from, "id": id}
	incs[k].merge(more)
	_ring(k, true)
	if near() == k or (k in [3, 4] and main.comms.my_zone() == 4):
		main.hud.toast_msg("%s 전화가 울려요" % place_name(k), 3.5)


## The phone of the place you are in, -1 in the street and the shops there.
func near() -> int:
	var pp := (main.player as Node3D).global_position
	if pp.x > 140.0:
		var q := pp - Vector3(160, 0, 0)
		if q.x > -2.5 and q.x < 6.0 and q.z > 13.0 and q.z < 16.2 and q.y > 5.0:
			return UP + 5
		if q.z >= 16.2 and q.y < 4.5:
			return UP + 4
		# 소강당 쪽, 대강당 무대 뒤
		if pp.x - 160.0 > 12.9 and pp.z < 14.0:
			return UP + 3
		return UP + 2 if pp.z < 16.2 else -1
	var wf := Restroom.floor_at((main.player as Node3D).global_position)
	if wf >= 0:
		return 5 + wf
	var z: int = main.comms.my_zone()
	if z == 4:
		# EPS실 is at the end of the storage room
		return 4 if (main.player as Node3D).global_position.x - Floors.OB.x > 3.1 else 3
	if z == 3:
		var p := (main.player as Node3D).global_position
		return UP if Annex.is_up(p) else (UP + 1 if p.x - ControlRoom.O3.x > 8.78 else 0)
	return int({1: 1, 2: 2}.get(z, -1))


func _process(dt: float) -> void:
	if main.player == null:
		return
	for k in _ringing.keys():
		_ringing[k] = float(_ringing[k]) + dt
		var lit := fmod(float(_ringing[k]), 3.0) < 1.05 and fmod(float(_ringing[k]), 0.3) < 0.17
		(_phones[k].lamp as MeshInstance3D).material_override = _lamp_on if lit else _lamp_off
		if incs.has(k) and float(_ringing[k]) > RING_FOR:
			if str(incs[k].get("menu", "")) == "bell" and main.get("crew") != null:
				bell_come(incs[k].get("at", [-1, -1]), bool(incs[k].get("fem", false)))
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
	# 3.5층과 서버실에는 늘 있는 사람이 없어 상황실에서 받는다
	if st == "out" and _t >= _pick_at and other in [UP, UP + 1] and role(me) != 0:
		_ring(other, false)
		other = 0
		log.append([2, "상황실 자리로 넘어갔어요"])
	if st == "out" and _t >= _pick_at:
		if _net():
			_send({"op": "stop"})
		var fem: Variant = _desk() if other == 0 else false
		if (other >= 5 and other < UP + 2) or fem == null:
			# nobody there to pick it up
			_ring(other, false)
			_hum("")
			st = "noans"
			_speak("tel_noans")
		else:
			talk.fem = bool(fem)
			_connect()
			var h := talk.hi(other)
			answer(h[0], h[1])
			_reply[0] = 0.25
	if _job.is_valid():
		_job_t -= dt
		if _job_t <= 0.0:
			_do_job()
	if st == "talk" and not _reply.is_empty():
		_reply[0] = float(_reply[0]) - dt
		if float(_reply[0]) <= 0.0:
			var r := _reply
			_reply = []
			log.append([0, str(r[2])])
			_bye = bool(r[3])
			if (r[4] as Callable).is_valid():
				_do_job()
				_job = r[4]
				_job_t = JOB_AT
			_speak(str(r[1]))
			if _bye and not _say.playing:
				_said()


## 화재 발신기: 4초 뒤에 상황실이 누른 곳의 전화로 무슨 일인지 묻는다. 상황실에서 눌렀으면 1층이 상황실로 건다.
func _on_pulled(on: bool, at: int, remote: bool) -> void:
	_fire_to = -1
	if not on:
		for k in incs.keys():
			if str(incs[k].get("menu", "")) == "fire":
				incs.erase(k)
				_ring(k, false)
		return
	_fire_to = 0 if remote or at == 2 else int({0: 1, 1: 2, 3: 3}.get(at, 4))
	_fire_t = 4.0
	_fire_n = 0


func _fire_call() -> void:
	var k := _fire_to
	_fire_n += 1
	_fire_t = RING_FOR + 14.0
	if _fire_n >= 3 or k < 0:
		_fire_to = -1
	if k < 0 or not incs.is_empty():
		return
	var w: int = {0: 2, 1: 0, 2: 1, 3: 3, 4: 4}[k]
	var v := talk.vary("tel_al_%d" % w, [Talk.ALARM[w]] + Talk.AL2[w])
	incoming(k, 1 if k == 0 else 0, 0, {"clip": v[0], "words": v[1], "menu": "fire"})


## 화장실 비상벨: 상황실이 그 층 화장실 전화로 묻는다. 아무도 안 받으면 한 사람이 가 본다.
func _bell_call(at: Array) -> void:
	var k := 5 + int(at[0]) / 2
	var fem: Variant = _desk()
	var f := bool(fem) if fem != null else false
	var v := talk.vary("bell_ask", Talk.BELL.ask)
	incoming(k, 0, 0, {"clip": "%s_%s" % [v[0], "f" if f else "m"], "words": v[1], "menu": "bell", "fem": f, "at": at})


## 비상벨이 울린 칸 앞으로 한 사람이 걸어간다 (그 칸 문 앞, 사람이 화장실에 없으면 앞방까지)
func bell_come(at: Array, fem: bool) -> void:
	var cr: Crew = main.get("crew")
	var i := int(at[0])
	if cr == null or i < 0:
		return
	var f := i / 2
	var to := Restroom.xf(f) * Vector3(0.7, 0, 0.0)
	var me: Array = Restroom.spot((main.player as Node3D).global_position)
	if not me.is_empty() and int(me[2]) == f and int(me[0]) >= 0:
		to = Restroom.door_front(i, int(at[1]))
	if cr.send(to, 1 if fem else 0, -1, "bell") < 0:
		for j in [3, 4, 8]:
			if cr.send(to, j, -1, "bell") >= 0:
				return


## 차단기가 내려가 있으면 12초쯤 뒤에 전기가 꺼졌다고 전화가 온다 (그래도 그대로면 한 번 더).
func _out_call(dt: float) -> bool:
	var d: Array = fl.eps.down()
	if d.is_empty():
		out_calls = 0
		_out_t = 12.0
		return false
	var k := near()
	if k < 0 or out_calls >= 2:
		return false
	_out_t -= dt
	if _out_t > 0.0:
		return false
	out_calls += 1
	_out_t = 90.0
	var from: int = Talk.OUT_FROM[clampi(int(d[0]), 0, Talk.OUT_FROM.size() - 1)]
	if from == role(k):
		from = 4 if k != 4 else 0
	incoming(k, from, 0, {"clip": "tel_out_%d" % from, "words": Talk.OUT[from], "menu": "out"})
	return true


## The phone near you rings now and then, in 상황실 and EPS실 often: somebody wants something, or just tells you
## how things are. (Over 5000 seconds means a test wants it quiet.)
func _duty(dt: float) -> void:
	if not (main.mode in ["walk", "inspect"]) or get_tree().paused or _call_t > 5000.0:
		return
	if main.together.in_room() and main.together.head_count() > 1:
		return
	if _bell_f >= 0:
		_bell_t -= dt
		if _bell_t <= 0.0:
			if not incs.is_empty():
				_bell_t = 3.0
				return
			# 아직 울리는 벨만, 울린 순서대로 하나씩
			_bell_f = -1
			while not _bell_q.is_empty():
				var at: Array = _bell_q.pop_front()
				if bool(fl.wc.rooms[at[0]].bells[at[1]]):
					_bell_call(at)
					break
			if not _bell_q.is_empty():
				_bell_f = int(_bell_q[0][0]) / 2
				_bell_t = 8.0
		return
	if _fire_to >= 0 and fl.eps.alarm_btn:
		_fire_t -= dt
		if _fire_t <= 0.0:
			_fire_call()
		return
	if not incs.is_empty() or fl.fire.ringing or _out_call(dt):
		return
	var k := near()
	var busy := k >= 0 and role(k) in [0, 4]
	if k != _was_k:
		_was_k = k
		if busy:
			_call_t = minf(_call_t, _rng.randf_range(14.0, 26.0))
	_call_t -= dt
	if _call_t > 0.0 or (main.mode == "inspect" and not busy):
		return
	_call_t = _rng.randf_range(50.0, 90.0) if busy else _rng.randf_range(200.0, 320.0)
	if k < 0:
		return
	var i := talk.next_call(role(k))
	if i >= 0:
		var c: Array = Talk.CALLS[i]
		var fem: Variant = _desk() if int(c[1]) == 0 else false
		incoming(k, int(c[1]), 0, {"clip": c[2], "words": c[3], "ask": c[4], "fem": bool(fem) if fem != null else false})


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
				log.append([0, LINES[clampi(int(d.get("i", 0)), 0, LINES.size() - 1)]])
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
