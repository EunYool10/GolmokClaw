class_name Comms
extends Node
## 1.14.2: 비상 방송 and the radios. The 비상 방송 rack in 상황실 plays a chime and an announcement (or,
## in 같이 놀기, your voice) in one zone or everywhere. A radio from the charger in 상황실 hears every
## other radio wherever it is, and 상황실 answers when nobody else can. Calls and announcements also go
## to the room, so the people you play with hear them.

const ZONES := ["전체", "1층 매장", "2층", "3층 상황실", "지하", "골목", "골목 슈퍼"]
const PA_LINES := [
	["시험 방송", "시험 방송입니다. 지금은 시험 방송 중이에요."],
	["영업 마감 안내", "잠시 후 영업을 마칠 예정이에요. 하던 뽑기는 끝까지 즐겨 주세요."],
	["분실물 안내", "분실물을 보관하고 있어요. 1층 카운터로 와 주세요."],
	["직원 호출", "직원은 3층 상황실로 와 주세요."],
	["비 오는 날 안내", "비가 와서 바닥이 미끄러워요. 천천히 걸어 주세요."],
	["대피 훈련", "대피 훈련입니다. 안내에 따라 천천히 밖으로 나와 주세요."],
]
const RD_LINES := ["이상 없음", "확인했어요", "지금 갈게요", "도와주세요", "여기로 와 주세요", "잠시 후 다시 연락할게요"]
## 상황실's answer to each call when you are on your own
const RD_REPLY := ["상황실, 이상 없음 확인했어요.", "상황실, 수고하세요.", "상황실, 알겠어요. 조심히 오세요.",
	"상황실, 카메라로 보고 있어요. 바로 사람 보낼게요.", "상황실, 위치 확인했어요. 카메라 돌려 볼게요.", "상황실, 기다릴게요."]

## The chime's four notes (sfx.gd pa_in) and how long it lasts before the words
const CHIME_GAP := 0.42
const CHIME_LEN := 2.5

## true in the tests: nothing is played aloud
static var tts_off := false

var main: Node
## What is on the air: {z, i, who, stage: chime · talk · end, t0, t1 (stage start), est (seconds), loud}; empty when quiet
var pa_now := {}
var pa_note := ""
var rd_log: Array = []  # [who ("" = me), words]
var rd_tx_until := 0.0
var rd_rx_until := 0.0
var rd_lit_until := 0.0
var _pa_n := 0
var _pa_say: AudioStreamPlayer
var _rd_say: AudioStreamPlayer
var _bed: AudioStreamPlayer  # the static while somebody is on the air
var _bed_until := 0.0
var has_radio := false
var pa_zone := 0
var pa_mic := false
var rd_mic := false
var _mic_by_us := false
var _relay_t := -100.0
var _chat_t := 200.0
var _chk := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	has_radio = bool(Save.data.get("radio", false))
	make_buses()
	_pa_say = _player("PA")
	_rd_say = _player("Radio")
	_bed = _player("Sfx")
	var hs: AudioStreamWAV = load("res://assets/audio/radio_hiss.wav")
	hs.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hs.loop_begin = 0
	hs.loop_end = int(hs.get_length() * hs.mix_rate)
	_bed.stream = hs
	_bed.volume_db = -9.0
	_slot.call_deferred()


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


## A recorded line (assets/voice, see LICENSES.txt); null when there is none.
static func clip(nm: String) -> AudioStream:
	var f := "res://assets/voice/%s.wav" % nm
	return load(f) if nm != "" and ResourceLoader.exists(f) else null


## Voices follow the 효과음 volume of the settings.
static func sfx_db() -> float:
	var v := clampi(int(Save.data.get("sfx", 8)), 0, 10)
	return -80.0 if v <= 0 else linear_to_db(v / 8.0)


## How a voice sounds over a radio (narrow and a little rough), from the ceiling speakers (clear and
## loud, with the room: 1.15 made them louder) and in a telephone.
static func make_buses() -> void:
	for nm in ["Radio", "PA", "Tel"]:
		if AudioServer.get_bus_index(nm) >= 0:
			continue
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, nm)
		AudioServer.set_bus_send(i, "Master")
		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = {"Radio": 420.0, "PA": 300.0, "Tel": 320.0}[nm]
		AudioServer.add_bus_effect(i, hp)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = {"Radio": 3000.0, "PA": 5200.0, "Tel": 3400.0}[nm]
		AudioServer.add_bus_effect(i, lp)
		if nm == "Radio":
			var ds := AudioEffectDistortion.new()
			ds.mode = AudioEffectDistortion.MODE_OVERDRIVE
			ds.drive = 0.22
			ds.post_gain = -2.0
			AudioServer.add_bus_effect(i, ds)
		# quiet words are brought up to the loud ones, then everything is lifted
		var cp := AudioEffectCompressor.new()
		cp.threshold = -22.0
		cp.ratio = 4.0
		cp.attack_us = 1500.0
		cp.release_ms = 140.0
		cp.gain = {"Radio": 8.0, "PA": 17.0, "Tel": 17.0}[nm]
		AudioServer.add_bus_effect(i, cp)
		if nm == "PA":
			var rv := AudioEffectReverb.new()
			rv.room_size = 0.55
			rv.wet = 0.14
			rv.dry = 1.0
			AudioServer.add_bus_effect(i, rv)
		var lm := AudioEffectHardLimiter.new()
		lm.ceiling_db = -1.0
		AudioServer.add_bus_effect(i, lm)


## Which zone of ZONES a place is in (never 0, 전체).
static func zone_of(p: Vector3) -> int:
	if p.x > 60.0:
		return 3
	if p.x > 20.0:
		return 2
	if p.x < -20.0:
		return 4
	if p.x > 5.16 and p.x < 8.74 and p.z > -1.45 and p.z < 4.78:
		return 6
	if p.x < -4.75 and p.z > 1.3:
		return 5
	return 5 if p.z > 4.6 else 1


func my_zone() -> int:
	return zone_of((main.player as Node3D).global_position)


func hears_pa(z: int) -> bool:
	return z == 0 or z == my_zone()


## Whether someone in the room is in 상황실 now (only there can they speak on the speakers).
func in_ctrl(id: int) -> bool:
	var av: Node3D = main.together.avatars.get(id)
	return av != null and zone_of(av.global_position) == 3


func _slot() -> void:
	var c: ControlRoom = main.floors.ctrl
	if c != null and c.radio_slot != null:
		c.radio_slot.visible = not has_radio


# --- 비상 방송 ----------------------------------------------------------------------------

## 방송은 3층 상황실의 비상 방송 랙에서만 나간다.
func pa_say(i: int) -> void:
	if my_zone() != 3:
		main.hud.toast_msg("방송은 3층 상황실에서만 할 수 있어요", 3.0)
		return
	_pa_play(pa_zone, i, "")
	main.together.send_msg({"t": "pa", "z": pa_zone, "i": i})


func pa_hear(z: int, i: int, id: int) -> void:
	if z < 0 or z >= ZONES.size() or i < 0 or i >= PA_LINES.size() or not in_ctrl(id):
		return
	_pa_play(z, i, main.together.who(id))


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Seconds since the announcement on the air began / since its present part began.
func pa_time() -> float:
	return _now() - float(pa_now.get("t0", _now()))


func pa_stage_time() -> float:
	return _now() - float(pa_now.get("t1", _now()))


## 띵동댕동, then the words read aloud (and written on the screen), then the chime going down.
func _pa_play(z: int, i: int, who: String) -> void:
	_pa_n += 1
	var n := _pa_n
	var c: ControlRoom = main.floors.ctrl
	var line := str(PA_LINES[i][1])
	var near := hears_pa(z)
	# whoever made it hears it softly on the desk's own speaker, whatever zone it goes to
	var loud := 1.0 if near else (0.35 if who == "" else 0.0)
	pa_note = ""
	var voice := clip("pa_%d" % i)
	var est := voice.get_length() if voice != null else 1.0 + line.length() * 0.17
	pa_now = {"z": z, "i": i, "who": who, "stage": "chime", "t0": _now(), "t1": _now(), "est": est, "loud": loud}
	c.pa_on(0, 0.0)
	c.pa_on(z, 40.0)
	c._log_add("방송 · %s · %s%s" % [ZONES[z], PA_LINES[i][0], "" if who == "" else " (%s)" % who])
	if not near and who == "":
		main.hud.toast_msg("%s에 방송했어요: %s" % [ZONES[z], PA_LINES[i][0]], 3.0)
	if loud > 0.0:
		Sfx.play("pa_in", linear_to_db(loud))
	await get_tree().create_timer(CHIME_LEN).timeout
	if n != _pa_n:
		return
	pa_now.stage = "talk"
	pa_now.t1 = _now()
	if near:
		main.hud.toast_msg("[안내 방송] " + line, est + 3.0)
	if loud > 0.0:
		_play(_pa_say, voice, linear_to_db(loud))
	await get_tree().create_timer(est + 0.5).timeout
	_pa_end(n)


static func _play(p: AudioStreamPlayer, s: AudioStream, db: float) -> void:
	p.stop()
	if s == null or tts_off:
		return
	p.stream = s
	p.volume_db = sfx_db() + db
	p.play()


## The words are over.
func _pa_end(n: int) -> void:
	if n != _pa_n or str(pa_now.get("stage", "")) != "talk":
		return
	pa_now.stage = "end"
	pa_now.t1 = _now()
	await get_tree().create_timer(0.5).timeout
	if n != _pa_n:
		return
	if float(pa_now.loud) > 0.0:
		Sfx.play("pa_out", -6.0 + linear_to_db(float(pa_now.loud)))
	await get_tree().create_timer(2.2).timeout
	if n == _pa_n:
		main.floors.ctrl.pa_on(int(pa_now.z), 0.0)
		pa_now = {}


## Cut the announcement short (방송 멈춤 on the desk).
func pa_stop() -> void:
	if pa_now.is_empty():
		return
	_pa_n += 1
	_pa_say.stop()
	if float(pa_now.loud) > 0.0:
		Sfx.play("pa_out", -8.0 + linear_to_db(float(pa_now.loud)))
	main.floors.ctrl.pa_on(int(pa_now.z), 0.0)
	pa_now = {}


func set_pa_mic(on: bool) -> void:
	if on == pa_mic:
		return
	if on:
		if my_zone() != 3 or not _mic_on():
			return
		rd_mic = false
		pa_stop()
		pa_mic = true
		Sfx.play("pa_in", -6.0)
		main.hud.toast_msg("%s에 마이크로 방송하는 중이에요" % ZONES[pa_zone], 4.0)
	else:
		pa_mic = false
		_mic_off()
		Sfx.play("pa_out", -6.0)
	main.floors.ctrl.pa_on(pa_zone, 3600.0 if pa_mic else 0.0)


# --- 무전기 ------------------------------------------------------------------------------

func take_toggle() -> void:
	has_radio = not has_radio
	Save.data["radio"] = has_radio
	Save.save()
	_slot()
	if has_radio:
		Sfx.play("radio_key", -4.0)
		_chat_t = _rng.randf_range(60.0, 120.0)
		main.hud.toast_msg("무전기를 들었어요. 무전기를 든 사람끼리는 어디서든 들려요 (%s)" % ("메뉴 → 무전기" if Save.mobile() else "B로 무전기"), 5.0)
	else:
		set_rd_mic(false)
		Sfx.play("click")
		main.hud.toast_msg("무전기를 충전기에 꽂았어요", 2.5)


func rd_say(i: int) -> void:
	if not has_radio or i < 0 or i >= RD_LINES.size():
		return
	Sfx.play("radio_key", -4.0)
	get_tree().create_timer(0.8).timeout.connect(func() -> void: Sfx.play("radio_roger", -4.0))
	main.hud.toast_msg("[무전] 나: " + RD_LINES[i], 3.0)
	rd_tx_until = _now() + 1.2
	_rd_note("", RD_LINES[i])
	var tg: Together = main.together
	tg.send_msg({"t": "rd", "i": i, "z": my_zone()})
	if not tg.in_room() or tg.head_count() <= 1:
		get_tree().create_timer(2.4).timeout.connect(func() -> void: _rd_show("", RD_REPLY[i], "rr_%d" % i))


func rd_hear(id: int, i: int, z: int) -> void:
	if not has_radio or i < 0 or i >= RD_LINES.size():
		return
	_rd_show("%s · %s" % [main.together.who(id), ZONES[clampi(z, 0, ZONES.size() - 1)]], RD_LINES[i])


## Kept for the radio's own display.
func _rd_note(who: String, text: String) -> void:
	rd_log.append([who, text])
	if rd_log.size() > 8:
		rd_log.pop_front()
	rd_lit_until = _now() + 6.0


## Somebody is on the air for this long (a new piece of voice makes it longer): static under the words, and
## the end-of-talk tones when it stops.
func on_air(sec: float) -> void:
	if not has_radio:
		return
	_bed_until = maxf(_bed_until, _now() + sec)
	rd_rx_until = maxf(rd_rx_until, _bed_until)
	if not _bed.playing and not tts_off:
		_bed.play(_rng.randf_range(0.0, 2.0))


func _bed_tick() -> void:
	# the words may start late on a busy machine: never close over them
	if _bed_until > 0.0 and _rd_say.playing:
		_bed_until = maxf(_bed_until, _now() + 0.2)
		rd_rx_until = maxf(rd_rx_until, _bed_until)
	if _bed_until <= 0.0 or (has_radio and _now() < _bed_until):
		return
	_bed_until = 0.0
	_bed.stop()
	if not has_radio:
		_rd_say.stop()
	else:
		Sfx.play("radio_roger", -5.0)


## A call coming in: the tones as the radio opens, the words (spoken, when it is 상황실), the end-of-talk tones.
func _rd_show(who: String, text: String, voice := "") -> void:
	if not has_radio:
		return
	Sfx.play("radio_open", -5.0)
	var s := clip(voice)
	var long := 1.6 if s == null else s.get_length() + 0.75
	on_air(long)
	_rd_note(who if who != "" else "상황실", text if who == "" else "%s: %s" % [who, text])
	main.hud.toast_msg(("[무전] %s: %s" % [who, text]) if who != "" else "[무전] " + text, maxf(4.5, long + 1.5))
	if s != null:
		get_tree().create_timer(0.5).timeout.connect(func() -> void: _play(_rd_say, s, 0.0))


## 상황실's own news (alarms, doors opened from the panel) over the radio, not too often.
func ctrl_event(text: String) -> void:
	if not has_radio or text.begins_with("방송") or my_zone() == 3:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _relay_t < 40.0 and not text.begins_with("경보"):
		return
	_relay_t = now
	_rd_show("상황실", text)


func set_rd_mic(on: bool) -> void:
	if on == rd_mic:
		return
	if on:
		if not has_radio or not _mic_on():
			return
		pa_mic = false
		rd_mic = true
		Sfx.play("radio_key", -4.0)
		main.hud.toast_msg("무전으로 말하는 중이에요. 무전기를 든 사람에게만 들려요", 4.0)
	else:
		rd_mic = false
		_mic_off()
		Sfx.play("radio_roger", -4.0)


func _mic_on() -> bool:
	var tg: Together = main.together
	if not (tg.in_room() and tg.voice_ok):
		main.hud.toast_msg("같이 놀기 방에서만 마이크로 말할 수 있어요", 3.0)
		Sfx.play("fail")
		pa_note = "마이크는 같이 놀기 방에서만 쓸 수 있어요"
		return false
	if not tg.mic:
		tg.set_mic(true)
		if not tg.mic:
			return false
		_mic_by_us = true
	return true


func _mic_off() -> void:
	if _mic_by_us and not pa_mic and not rd_mic and not main.tel.mic:
		_mic_by_us = false
		main.together.set_mic(false, true)


func _process(dt: float) -> void:
	_bed_tick()
	_chk -= dt
	if _chk > 0.0 or main.player == null:
		return
	_chk = 0.5
	var tg: Together = main.together
	if pa_mic and (my_zone() != 3 or not tg.mic):
		_mic_by_us = _mic_by_us and tg.mic
		set_pa_mic(false)
	if rd_mic and (not tg.mic or not has_radio):
		_mic_by_us = _mic_by_us and tg.mic
		set_rd_mic(false)
	# now and then 상황실 checks in, like a real shift
	if has_radio and main.mode == "walk" and not get_tree().paused:
		_chat_t -= 0.5
		if _chat_t <= 0.0:
			_chat_t = _rng.randf_range(150.0, 240.0)
			if my_zone() != 3:
				var k := _rng.randi() % ControlRoom.LOG_LINES.size()
				_rd_show("상황실", str(ControlRoom.LOG_LINES[k]), "log_%d" % k)


func _unhandled_input(e: InputEvent) -> void:
	if not has_radio or main.mode != "walk" or main.hud.menu_open() or main.together.typing():
		return
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_B:
		get_viewport().set_input_as_handled()
		Sfx.play("click")
		main.call("_pause", "radio")


func act(a: String) -> void:
	if a.begins_with("pa_zone") or a.begins_with("pa_set:"):
		pa_zone = clampi(int(a.substr(7)), 0, ZONES.size() - 1) if a.begins_with("pa_set:") else posmod(pa_zone + (-1 if a.ends_with("-") else 1), ZONES.size())
		pa_note = ""
		Sfx.play("click")
		if pa_mic:
			main.floors.ctrl.pa_on(0, 0.0)
			main.floors.ctrl.pa_on(pa_zone, 3600.0)
	elif a.begins_with("pa_say:"):
		set_pa_mic(false)
		Sfx.play("click")
		pa_say(int(a.substr(7)))
	elif a == "pa_stop":
		Sfx.play("click")
		pa_stop()
	elif a == "pa_mic":
		if my_zone() != 3:
			main.hud.toast_msg("방송은 3층 상황실에서만 할 수 있어요", 3.0)
		set_pa_mic(not pa_mic)
	elif a.begins_with("rd_say:"):
		rd_say(int(a.substr(7)))
	elif a == "rd_mic":
		set_rd_mic(not rd_mic)
	elif a == "radio":
		Sfx.play("click")
		main.hud.show_menu("radio")
