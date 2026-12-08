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

var main: Node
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
	_bus("Radio", 1700.0, false)
	_bus("PA", 1500.0, true)
	_slot.call_deferred()


## The voice of a radio (narrow and a little rough) and of the ceiling speakers (narrow, with the room).
static func _bus(nm: String, hz: float, room: bool) -> void:
	if AudioServer.get_bus_index(nm) >= 0:
		return
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, nm)
	AudioServer.set_bus_send(i, "Master")
	var bp := AudioEffectBandPassFilter.new()
	bp.cutoff_hz = hz
	bp.resonance = 0.6
	AudioServer.add_bus_effect(i, bp)
	if room:
		var rv := AudioEffectReverb.new()
		rv.room_size = 0.6
		rv.wet = 0.22
		rv.dry = 0.9
		AudioServer.add_bus_effect(i, rv)
	else:
		var ds := AudioEffectDistortion.new()
		ds.mode = AudioEffectDistortion.MODE_OVERDRIVE
		ds.drive = 0.35
		ds.post_gain = -4.0
		AudioServer.add_bus_effect(i, ds)


## Which zone of ZONES a place is in (never 0, 전체).
static func zone_of(p: Vector3) -> int:
	if p.x > 60.0:
		return 3
	if p.x > 20.0:
		return 2
	if p.x < -20.0:
		return 4
	if p.x > 5.16 and p.x < 8.74 and p.z > 0.4 and p.z < 4.78:
		return 6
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


func _pa_play(z: int, i: int, who: String) -> void:
	var c: ControlRoom = main.floors.ctrl
	c.pa_on(z)
	c._log_add("방송 · %s · %s%s" % [ZONES[z], PA_LINES[i][0], "" if who == "" else " (%s)" % who])
	if not hears_pa(z):
		if who == "":
			main.hud.toast_msg("%s에 방송했어요: %s" % [ZONES[z], PA_LINES[i][0]], 3.0)
		return
	Sfx.play("pa_in", -3.0)
	get_tree().create_timer(1.3).timeout.connect(func() -> void:
		main.hud.toast_msg("[안내 방송] " + str(PA_LINES[i][1]), 6.0))
	get_tree().create_timer(7.6).timeout.connect(func() -> void: Sfx.play("pa_out", -6.0))


func set_pa_mic(on: bool) -> void:
	if on == pa_mic:
		return
	if on:
		if my_zone() != 3 or not _mic_on():
			return
		rd_mic = false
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
	get_tree().create_timer(0.6).timeout.connect(func() -> void: Sfx.play("radio_roger", -4.0))
	main.hud.toast_msg("[무전] 나: " + RD_LINES[i], 3.0)
	var tg: Together = main.together
	tg.send_msg({"t": "rd", "i": i, "z": my_zone()})
	if not tg.in_room() or tg.head_count() <= 1:
		get_tree().create_timer(2.4).timeout.connect(func() -> void: _rd_show("", RD_REPLY[i]))


func rd_hear(id: int, i: int, z: int) -> void:
	if not has_radio or i < 0 or i >= RD_LINES.size():
		return
	_rd_show("%s · %s" % [main.together.who(id), ZONES[clampi(z, 0, ZONES.size() - 1)]], RD_LINES[i])


## A call coming in: the hiss as the radio opens, the words, the end-of-talk beep.
func _rd_show(who: String, text: String) -> void:
	if not has_radio:
		return
	Sfx.play("radio_open", -5.0)
	main.hud.toast_msg(("[무전] %s: %s" % [who, text]) if who != "" else "[무전] " + text, 4.5)
	get_tree().create_timer(1.4).timeout.connect(func() -> void: Sfx.play("radio_roger", -6.0))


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
		return false
	if not tg.mic:
		tg.set_mic(true)
		if not tg.mic:
			return false
		_mic_by_us = true
	return true


func _mic_off() -> void:
	if _mic_by_us and not pa_mic and not rd_mic:
		_mic_by_us = false
		main.together.set_mic(false, true)


func _process(dt: float) -> void:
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
				_rd_show("상황실", str(ControlRoom.LOG_LINES[_rng.randi() % ControlRoom.LOG_LINES.size()]))


func _unhandled_input(e: InputEvent) -> void:
	if not has_radio or main.mode != "walk" or main.hud.menu_open() or main.together.typing():
		return
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_B:
		get_viewport().set_input_as_handled()
		Sfx.play("click")
		main.call("_pause", "radio")


func act(a: String) -> void:
	var hud = main.hud
	if a.begins_with("pa_zone"):
		pa_zone = posmod(pa_zone + (-1 if a.ends_with("-") else 1), ZONES.size())
		Sfx.play("click")
		if pa_mic:
			main.floors.ctrl.pa_on(pa_zone, 3600.0)
		hud.show_menu("pa", "", "pa_zone")
	elif a.begins_with("pa_say:"):
		main.call("_on_act", "resume")
		pa_say(int(a.substr(7)))
	elif a == "pa_mic":
		if my_zone() != 3:
			main.hud.toast_msg("방송은 3층 상황실에서만 할 수 있어요", 3.0)
		set_pa_mic(not pa_mic)
		hud.show_menu("pa", "", "pa_mic")
	elif a.begins_with("rd_say:"):
		main.call("_on_act", "resume")
		rd_say(int(a.substr(7)))
	elif a == "rd_mic":
		set_rd_mic(not rd_mic)
		hud.show_menu("radio", "", "rd_mic")
	elif a == "radio":
		Sfx.play("click")
		hud.show_menu("radio")
