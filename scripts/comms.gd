class_name Comms
extends Node
## 1.14.2: 비상 방송 and the radios. The 비상 방송 rack in 상황실 plays a chime and an announcement (or,
## in 같이 놀기, your voice) in one zone or everywhere. A radio from the charger in 상황실 hears every
## other radio wherever it is, and 상황실 answers when nobody else can. Calls and announcements also go
## to the room, so the people you play with hear them.

const ZONES := ["전체", "1층 매장", "2층", "3층 상황실", "지하", "골목", "골목 슈퍼"]
## 1.26.2: 상황실이 아는 지금의 이상 (EPS실 · 분전반 · 소방 · 비상벨 …)
const Alarms := preload("res://scripts/alarms.gd")
var _al: RefCounted
var _al_t := 3.0


func alarms() -> RefCounted:
	if _al == null:
		_al = Alarms.new(main)
	return _al

const PA_LINES := [
	["시험 방송", "시험 방송입니다. 지금은 시험 방송 중이에요."],
	["영업 마감 안내", "잠시 후 영업을 마칠 예정이에요. 하던 뽑기는 끝까지 즐겨 주세요."],
	["분실물 안내", "분실물을 보관하고 있어요. 1층 카운터로 와 주세요."],
	["직원 호출", "직원은 3층 상황실로 와 주세요."],
	["비 오는 날 안내", "비가 와서 바닥이 미끄러워요. 천천히 걸어 주세요."],
	["대피 훈련", "대피 훈련입니다. 안내에 따라 천천히 밖으로 나와 주세요."],
]
## 1.19.0: 대피 훈련 방송 (들으면 모두 골목으로 나온다)과 훈련을 끝내는 말
const PA_DRILL := 5
const DRILL_END := "대피 훈련이 끝났어요. 모두 제자리로 돌아가 주세요."
const RD_LINES := ["이상 없음", "확인했어요", "지금 갈게요", "도와주세요", "여기로 와 주세요", "잠시 후 다시 연락할게요"]
## 상황실's answer to each call when you are on your own
const RD_REPLY := ["상황실, 이상 없음 확인했어요.", "상황실, 수고하세요.", "상황실, 알겠어요. 조심히 오세요.",
	"상황실, 카메라로 보고 있어요. 바로 사람 보낼게요.", "상황실, 위치 확인했어요. 카메라 돌려 볼게요.", "상황실, 기다릴게요."]

## 1.17.0: 상황실의 대답은 부른 말마다 세 가지, 운영진 곰(남자)과 운영진 토끼(여자)가 번갈아 받는다 (rr_*_m · rr_*_f)
const RR := [["상황실, 이상 없음 확인했어요.", "네, 확인했어요. 계속 수고해 주세요.", "여기도 이상 없어요. 고생하세요."],
	["네, 상황실도 확인했어요.", "알겠어요. 기록해 둘게요.", "상황실, 수고하세요."],
	["상황실, 알겠어요. 조심히 오세요.", "네, 천천히 오세요. 뛰지 마시고요.", "알겠어요. 문 열어 둘게요."],
	["지금 바로 갈게요. 거기 그대로 계세요.", "무슨 일이에요? 바로 출발할게요.", "카메라로 보고 있어요. 얼른 갈게요."],
	["위치 확인했어요. 지금 갈게요.", "네, 지금 내려갈게요. 조금만 기다려 주세요.", "알겠어요. 금방 갈게요."],
	["상황실, 기다릴게요.", "네, 편할 때 연락 주세요.", "알겠어요. 무전기 켜 두고 있을게요."]]
## 무전에서만 하는 말 (r_*_m · r_*_f 녹음과 같은 순서)
const R_SAY := {
	"r_out": ["밖으로 나가시네요. 어디 가세요?", "상황실이에요. 골목 카메라에 보이는데, 무슨 일로 나가세요?", "어디 가시는 길이에요? 기록에 남겨 둘게요."],
	"r_snack": ["네, 맛있는 거 사 오세요.", "좋겠다. 제 것도 하나만 부탁해요."],
	"r_patrol": ["네, 어두운 데는 조심하세요.", "알겠어요. 카메라로 같이 보고 있을게요."],
	"r_air": ["네, 천천히 쉬다 오세요.", "그럴 때 있죠. 다녀오세요."],
	"r_soon": ["네, 들어오면 알려 주세요.", "알겠어요. 기다리고 있을게요."],
	"r_back": ["다녀오셨어요? 들어오신 거 확인했어요.", "어서 오세요. 밖에는 별일 없었죠?"],
	"r_who": ["상황실입니다. 말씀하세요.", "네, 상황실 듣고 있어요."],
	"r_thx": ["별말씀을요. 언제든 무전 주세요."], "r_bored": ["저도 심심했는데 무전 잘하셨어요."],
	"r_scared": ["무서워하지 마세요. 무전 계속 듣고 있을게요."], "r_love": ["저도 얘기해서 즐거웠어요."],
	"r_bye": ["네, 수고하세요. 상황실은 대기할게요.", "네, 조심히 다니세요."],
	"r_out2": ["지금은 둘 다 나와 있어요. 조금만 기다려 주세요."],
	# 1.18: 사람 부르기 · 손님
	"r_busy": ["지금은 그 사람이 올 수 없어요. 조금 뒤에 다시 불러 주세요."],
	"r_guest": ["알겠어요. 바로 사람 보낼게요.", "카메라로 봤어요. 지금 정리하러 갈게요."],
	"r_noguest": ["손님이 안 보이는데요? 카메라로 다시 볼게요."],
	"r_noone": ["지금 갈 수 있는 사람이 없어요. 조금만 기다려 주세요."]}
const SUF := ["", "_b", "_c", "_d"]
## 밖으로 나갈 때 상황실이 물으면 고르는 대답 → 상황실의 대답
const OUT_LINES := [["간식 사러 가요", "r_snack"], ["골목 순찰 돌아요", "r_patrol"], ["바람 쐬러 가요", "r_air"], ["금방 들어갈게요", "r_soon"]]
const OUT_SUB := ["포장마차나 슈퍼에 들렀다 와요", "가로등 · 실외기 · 자판기를 봐요", "골목에서 잠깐 쉬다 와요", "가게 앞만 보고 바로 와요"]

## 1.21.1: 무전 카드. 같은 말이라도 어디에서 무엇을 보고 하는 말인지까지 같이 보낸다.
## 구역마다 확인한 것 (ZONES 순서: 전체 · 1층 매장 · 2층 · 3층 상황실 · 지하 · 골목 · 골목 슈퍼)
const SEEN := ["둘러본 곳", "뽑기 기계 · 바닥 · 유리문", "한정 기계 · 놀이방 · 쉼터", "영상 벽 · 서버실 · 화장실", "창고 · 전기실 · 배관", "가로등 · 포장마차 · 자판기", "냉장고 · 진열대 · 계산대"]
## 순찰하는 차례: 지금 구역 → 다음에 볼 곳
const NEXT := ["1층 매장", "2층", "3층 상황실", "지하", "골목", "골목 슈퍼", "1층 매장"]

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
## 충전기에서 든 무전기. 운영진 태블릿을 보는 동안 (그리고 대답이 올 잠깐)은 태블릿이 무전기가 된다 (1.19.0).
var _radio := false
var _tab := false
var _tab_until := 0.0
var has_radio: bool:
	get:
		return _radio or _tab or _now() < _tab_until
var pa_zone := 0
var pa_mic := false
var rd_mic := false
var _mic_by_us := false
var _relay_t := -100.0
var _chat_t := 200.0
var _chk := 0.0
var _rng := RandomNumberGenerator.new()
## 1.17.0
var rtalk: RadioTalk
var _rd_fem := false
var _rd_last := {}
## "out": 상황실이 어디 가냐고 물었다 · "gone": 대답하고 나갔다 (들어오면 반긴다)
var rd_ask := ""
var _ask_k := 0
var _ask_t := 0.0
var _out_t := -999.0
var _was_out := false
var _bad_n := 0
var _bad_t := -999.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_radio = bool(Save.data.get("radio", false))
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
	var v := clampi(int(Save.data.get("sfx", 80)), 0, 100)
	return -80.0 if v <= 0 else linear_to_db(v / 80.0)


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


## 구역 → 층 (0 1층, 1 2층, 2 3층, 3 지하): 골목과 슈퍼는 1층
static func floor_of(z: int) -> int:
	return {2: 1, 3: 2, 4: 3}.get(z, 0)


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
		c.radio_slot.visible = not _radio


# --- 비상 방송 ----------------------------------------------------------------------------

## 방송은 3층 상황실의 비상 방송 랙에서만 나간다.
func pa_say(i: int) -> void:
	if my_zone() != 3 and not _tab:
		main.hud.toast_msg("방송은 3층 상황실에서만 할 수 있어요", 3.0)
		return
	if i == PA_DRILL:
		pa_zone = 0  # 대피 훈련은 건물 전체에
	_pa_play(pa_zone, i, "")
	main.together.send_msg({"t": "pa", "z": pa_zone, "i": i})


## 대피 훈련을 시작하고 끝낸다 (운영 컴퓨터 · 태블릿 · 말 · 무전). 방송이 나가고, 같이 노는 친구들의 화면에서도 똑같이 한다.
func drill(on: bool) -> void:
	var tg: Together = main.together
	if on:
		_pa_play(0, PA_DRILL, "")
		tg.send_msg({"t": "pa", "z": 0, "i": PA_DRILL})
		return
	_pa_play(0, -1, "", DRILL_END)
	if tg.in_room() and tg.tx_ok:
		tg.send_msg({"t": "pa", "z": 0, "i": -1, "s": DRILL_END})


## 1.17.0: 직접 쓴 글을 방송한다. 띵동댕동 뒤에 기기의 목소리로 읽고, 화면에도 띄운다.
func pa_type(text: String) -> bool:
	text = text.strip_edges().left(80)
	if text == "":
		return false
	if my_zone() != 3 and not _tab:
		main.hud.toast_msg("방송은 3층 상황실에서만 할 수 있어요", 3.0)
		return false
	set_pa_mic(false)
	_pa_play(pa_zone, -1, "", text)
	var tg: Together = main.together
	if tg.in_room():
		if tg.tx_ok:
			tg.send_msg({"t": "pa", "z": pa_zone, "i": -1, "s": text})
		elif tg.chat_ok:
			tg.send_msg({"t": "chat", "s": ("[방송] " + text).left(80)})
	return true


func pa_hear(z: int, i: int, id: int, s := "") -> void:
	var pd: Dictionary = main.together.peers.get(id, {})
	if z < 0 or z >= ZONES.size() or not (in_ctrl(id) or bool(pd.get("adm", false))):
		return
	if i == -1 and s != "":
		_pa_play(z, -1, main.together.who(id), s)
	elif i >= 0 and i < PA_LINES.size():
		_pa_play(z, i, main.together.who(id))


## 지금 방송하는 글
func pa_text() -> String:
	if pa_now.is_empty():
		return ""
	return str(pa_now.get("s", "")) if int(pa_now.i) < 0 else str(PA_LINES[int(pa_now.i)][1])


## 방송 목소리 (1.19.0). 0은 녹음된 기본 목소리 (직접 쓴 글은 기기의 첫 목소리로 읽는다),
## 그다음은 기기에 있는 한국어 목소리를 높낮이와 빠르기를 바꿔 가며. [[이름, 목소리 id, 높낮이, 빠르기]]
const PA_TONES := [["보통", 1.0, 1.0], ["낮게", 0.72, 0.95], ["높게", 1.35, 1.05], ["천천히", 1.0, 0.75], ["빠르게", 1.05, 1.3]]
var _voices: Array = []


func pa_voices() -> Array:
	if _voices.is_empty():
		_voices = [["기본 목소리", "", 1.0, 1.0]]
		if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
			var vs := DisplayServer.tts_get_voices_for_language("ko")
			var tones := PA_TONES.size() if vs.size() <= 1 else (3 if vs.size() == 2 else 2)
			for v in mini(4, vs.size()):
				for t in tones:
					_voices.append(["%s · %s" % ["기기 목소리" if vs.size() == 1 else "기기 목소리 %d" % (v + 1), PA_TONES[t][0]], vs[v], PA_TONES[t][1], PA_TONES[t][2]])
	return _voices


func pa_voice() -> int:
	return clampi(int(Save.data.get("pa_voice", 0)), 0, pa_voices().size() - 1)


func _can_tts() -> bool:
	return pa_voices().size() > 1


## 고르면 그 목소리로 한마디 들려준다
func set_pa_voice(i: int) -> void:
	Save.data["pa_voice"] = clampi(i, 0, pa_voices().size() - 1)
	Save.save()
	if not pa_now.is_empty():
		return
	_pa_say.stop()
	if pa_voice() == 0:
		if _can_tts() and not tts_off:
			DisplayServer.tts_stop()
		_play(_pa_say, clip("pa_0"), linear_to_db(0.5))
	else:
		_tts("안녕하세요. 골목 뽑기방입니다.", 0.6)


## 기기에 있는 한국어 목소리로 읽는다. 없으면 글만 화면에 나온다.
func _tts(text: String, loud: float) -> float:
	if tts_off or not _can_tts():
		return 0.0
	var e: Array = pa_voices()[maxi(1, pa_voice())]
	DisplayServer.tts_stop()
	var v := clampf(loud * db_to_linear(sfx_db()), 0.0, 1.0)
	DisplayServer.tts_speak(text, str(e[1]), int(v * 100.0), float(e[2]), float(e[3]))
	return (1.0 + text.length() * 0.2) / float(e[3])


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Seconds since the announcement on the air began / since its present part began.
func pa_time() -> float:
	return _now() - float(pa_now.get("t0", _now()))


func pa_stage_time() -> float:
	return _now() - float(pa_now.get("t1", _now()))


## 띵동댕동, then the words read aloud (and written on the screen), then the chime going down.
func _pa_play(z: int, i: int, who: String, typed := "") -> void:
	var cw: Crew = main.get("crew")
	if cw != null and i == PA_DRILL:
		get_tree().create_timer(CHIME_LEN + 1.0).timeout.connect(cw.drill_start)
	elif cw != null and i < 0 and typed == DRILL_END:
		get_tree().create_timer(CHIME_LEN + 1.0).timeout.connect(cw.drill_stop)
	_pa_n += 1
	var n := _pa_n
	var c: ControlRoom = main.floors.ctrl
	var line := typed if i < 0 else str(PA_LINES[i][1])
	var title := "직접 쓴 방송" if i < 0 else str(PA_LINES[i][0])
	var near := hears_pa(z)
	# whoever made it hears it softly on the desk's own speaker, whatever zone it goes to
	var loud := 1.0 if near else (0.35 if who == "" else 0.0)
	pa_note = ""
	# 기기의 목소리를 골랐으면 안내 방송도 그 목소리로 읽는다
	var voice := clip("pa_%d" % i) if i >= 0 and (pa_voice() == 0 or who != "") else null
	if voice == null and i >= 0 and (tts_off or not _can_tts()):
		voice = clip("pa_%d" % i)
	var est := voice.get_length() if voice != null else 1.0 + line.length() * 0.17
	pa_now = {"z": z, "i": i, "who": who, "stage": "chime", "t0": _now(), "t1": _now(), "est": est, "loud": loud, "s": line}
	c.pa_on(0, 0.0)
	c.pa_on(z, 40.0)
	c._log_add("방송 · %s · %s%s" % [ZONES[z], title, "" if who == "" else " (%s)" % who])
	if not near and who == "":
		main.hud.toast_msg("%s에 방송했어요: %s" % [ZONES[z], title if i >= 0 else line], 3.0)
	if loud > 0.0:
		Sfx.play("pa_in", linear_to_db(loud))
	await get_tree().create_timer(CHIME_LEN).timeout
	if n != _pa_n:
		return
	pa_now.stage = "talk"
	pa_now.t1 = _now()
	if near:
		main.hud.toast_msg("[안내 방송] " + line, est + 3.0)
	if loud > 0.0 and voice != null:
		_play(_pa_say, voice, linear_to_db(loud))
	elif loud > 0.0:
		est = maxf(est, _tts(line, loud))
		pa_now.est = est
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
	if not tts_off and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()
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


func tab_on(on: bool) -> void:
	if _tab and not on:
		_tab_until = _now() + 20.0
	_tab = on


# --- 무전기 ------------------------------------------------------------------------------

func take_toggle() -> void:
	_radio = not _radio
	Save.data["radio"] = _radio
	Save.save()
	_slot()
	if _radio:
		Sfx.play("radio_key", -4.0)
		_chat_t = _rng.randf_range(60.0, 120.0)
		main.hud.toast_msg("무전기를 들었어요. 무전기를 든 사람끼리는 어디서든 들려요 (%s)" % ("메뉴 → 무전기" if Save.mobile() else "B로 무전기"), 5.0)
	else:
		set_rd_mic(false)
		Sfx.play("click")
		main.hud.toast_msg("무전기를 충전기에 꽂았어요", 2.5)


## 지금 시각 (무전에서는 24시로 말한다)
static func _hm() -> String:
	var t := Time.get_time_dict_from_system()
	return "%d시 %d분" % [t.hour, t.minute]


## 지금 있는 곳에서 제일 가까운 이름난 자리 ("1층 매장 3번 기계 앞")
func rd_place() -> String:
	var me: Vector3 = (main.player as Node3D).global_position
	var z := my_zone()
	var wf := Restroom.floor_at(me)
	if wf >= 0:
		return Restroom.FLOORS[wf] + " 화장실"
	if Elevator.cab_at(me) >= 0:
		return "엘리베이터 안"
	if Annex.is_up(me):
		return "3.5층"
	var best := ""
	var bd := 1.9
	for m: Machine in main.machines:
		var d := Vector2(m.global_position.x - me.x, m.global_position.z - me.z).length()
		if d < bd:
			bd = d
			best = "%d번 기계 앞" % int(m.th.no)
	for q: Array in Tablet.SPOTS:
		var p: Vector3 = q[2]
		var d := Vector2(p.x - me.x, p.z - me.z).length()
		if d < bd:
			bd = d
			best = {"계산대 쪽 의자": "계산대 앞", "지하 계단": "지하 계단 앞", "2층 계단": "2층 계단 앞"}.get(str(q[0]), str(q[0]) + " 앞")
	return (ZONES[z] + " " + best).strip_edges()


## 무전 카드의 작은 글씨: 지금 보내면 나가는 내용
func rd_sub(i: int) -> String:
	var z := my_zone()
	match i:
		0:
			return SEEN[z] + " 확인"
		1:
			return "%s, %s 기준" % [ZONES[z], _hm()]
		2:
			return "상황실 앞이에요. 바로 들어가요" if z == 3 else "%s에서 상황실로 출발" % ZONES[z]
		3:
			return "%s, 한 사람 보내 달라고" % rd_place()
		4:
			return rd_place()
		5:
			return "%s 확인을 마치고 다시 무전" % ZONES[z]
	return ""


## 무전으로 나가는 말 전체
func rd_full(i: int) -> String:
	var z := my_zone()
	var josa := func(w: String, a: String, b: String) -> String: return main._josa(w, a, b)
	match i:
		0:
			if bool(main.floors.fire_open):
				return "%s입니다. 경보가 울려서 둘러보고 있어요. 아직 불은 안 보여요." % ZONES[z]
			return "%s 이상 없어요. %s 확인했어요." % [ZONES[z], josa.call(SEEN[z].replace(" · ", ", "), "을", "를")]
		1:
			return "확인했어요. 지금 %s, %s이에요." % [ZONES[z], _hm()]
		2:
			return "상황실 앞이에요. 바로 들어갈게요." if z == 3 else "지금 갈게요. %s에서 상황실로 출발해요." % ZONES[z]
		3:
			return "도와주세요. 여기 %s. 한 사람 보내 주세요." % josa.call(rd_place(), "이에요", "예요")
		4:
			return "여기로 와 주세요. %s에서 기다릴게요." % rd_place()
		5:
			return "지금은 %s 보는 중이에요. 잠시 후 다시 연락할게요." % josa.call(ZONES[z], "을", "를")
	return RD_LINES[i]


## 상황실의 대답에 덧붙이는 자세한 말 (녹음된 첫마디 다음에 이어진다). k: 대답하는 사람, went: 보낸 사람
func _rd_more(i: int, went := -1) -> String:
	var z := my_zone()
	var cr: Crew = main.get("crew")
	match i:
		0:
			if bool(main.floors.fire_open):
				return "경보가 켜져 있으니 먼저 밖으로 나가 주세요."
			var n := 0
			if cr != null:
				for g: Array in cr.guests_now():
					if zone_of((cr.c[g[0]].n as Node3D).global_position) == z:
						n += 1
			var eye := "카메라에도 손님 %d명만 보여요." % n if n > 0 else "카메라에도 이상한 건 없어요."
			return "%s %s, %s에 확인한 걸로 적어 둘게요." % [eye, ZONES[z], _hm()]
		1:
			return "다음은 %s 쪽을 봐 주세요." % NEXT[z]
		2:
			var lf: Elevator = main.floors.lift
			if z != 3 and lf != null:
				return "엘리베이터는 지금 %s층에 있어요." % Elevator.STOPS[lf.at][0]
			return "문은 열려 있어요."
		3, 4:
			if cr != null and went >= 0:
				var to := (cr.c[went].n as Node3D).global_position.distance_to((main.player as Node3D).global_position)
				return "%s 맞죠? 층이 달라서 조금 걸려요." % rd_place() if to > 25.0 else "%s 맞죠? 금방 도착해요." % rd_place()
		5:
			return "10분 안에 소식이 없으면 제가 먼저 부를게요."
	return ""


func rd_say(i: int) -> void:
	if not has_radio or i < 0 or i >= RD_LINES.size():
		return
	var full := rd_full(i)
	Sfx.play("radio_key", -4.0)
	get_tree().create_timer(0.8).timeout.connect(func() -> void: Sfx.play("radio_roger", -4.0))
	main.hud.toast_msg("[무전] 나: " + full, 4.0)
	rd_tx_until = _now() + 1.2
	_rd_note("", full)
	var tg: Together = main.together
	if tg.tx_ok:
		tg.send_msg({"t": "rd", "i": -1, "z": my_zone(), "s": full.left(80)})
	else:
		tg.send_msg({"t": "rd", "i": i, "z": my_zone()})
	# 혼자일 때는 상황실이 늘 대답한다. 같이 놀 때는 친구들이 듣고, 와 달라는 말에만 상황실이 대답한다.
	if _alone() or i == 3 or i == 4:
		get_tree().create_timer(2.4).timeout.connect(_rd_answer.bind(i))


func _alone() -> bool:
	var tg: Together = main.together
	return not tg.in_room() or tg.head_count() <= 1


## 상황실에서 무전을 받을 사람: 둘 다 자리에 있으면 번갈아, 한 사람만 있으면 그 사람 (걸어가는 중에도 무전은 받는다)
func _rd_pick() -> int:
	var cr: Crew = main.get("crew")
	if cr != null and cr.at_desk(0) != cr.at_desk(1):
		return 0 if cr.at_desk(0) else 1
	_rd_fem = not _rd_fem
	return 1 if _rd_fem else 0


## One of several, never the one said last.
func _vary(key: String, n: int) -> int:
	var j := _rng.randi_range(0, n - 1)
	if n > 1 and int(_rd_last.get(key, -1)) == j:
		j = (j + 1 + _rng.randi_range(0, n - 2)) % n
	_rd_last[key] = j
	return j


func _rd_answer(i: int) -> void:
	var k := _rd_pick()
	var went := -1
	if i == 3 or i == 4:
		var cr: Crew = main.get("crew")
		went = cr.send((main.player as Node3D).global_position, k) if cr != null else -1
		if went < 0:
			crew_say(k, "r_out2")
			return
		k = went
	var j := _vary("rr_%d" % i, RR[i].size())
	_rd_show(Crew.NAMES[k], (str(RR[i][j]) + " " + _rd_more(i, went)).strip_edges(), "rr_%d%s_%s" % [i, SUF[j], "f" if k == 1 else "m"])


## 운영진이 무전으로 하는 말 (R_SAY)
func crew_say(k: int, key: String) -> void:
	var lines: Array = R_SAY[key]
	var j := _vary(key, lines.size())
	_rd_show(Crew.NAMES[k], lines[j], key + SUF[j] + ("_f" if k == 1 else "_m"))


## 무전기에 직접 적은 말. 같이 놀 때는 친구들도 보고, 상황실은 혼자일 때 · 상황실을 부를 때 대답한다.
func rd_type(text: String) -> bool:
	text = text.strip_edges().left(80)
	if not has_radio or text == "":
		return false
	Sfx.play("radio_key", -4.0)
	get_tree().create_timer(0.8).timeout.connect(func() -> void: Sfx.play("radio_roger", -4.0))
	main.hud.toast_msg("[무전] 나: " + text, 3.0)
	rd_tx_until = _now() + 1.2
	_rd_note("", text)
	var tg: Together = main.together
	var alone := _alone()
	if not alone:
		if tg.tx_ok:
			tg.send_msg({"t": "rd", "i": -1, "z": my_zone(), "s": text})
		elif tg.chat_ok:
			# 글을 넘겨 주지 않는 옛 서버: 채팅으로
			tg.send_msg({"t": "chat", "s": ("[무전] " + text).left(80)})
	var bad := Chat.bad(text)
	if bad != "":
		_rd_bad(bad)
		return true
	if rd_ask == "out":
		_out_words(text)
		return true
	var w: String = Words.read(text)[0]
	if "훈련" in w and Talk._has(w, "대피|시작|끝|그만|종료|중지"):
		var on := not Talk._has(w, "끝|그만|종료|중지")
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			_rd_show(Crew.NAMES[_rd_pick()], "네, 대피 훈련 방송할게요." if on else "네, 훈련 끝낼게요.")
			drill(on))
		return true
	# 1.18: 이름을 부르면 그 사람이, 손님이 안 비켜 준다고 하면 상황실이 사람을 보낸다
	var cr: Crew = main.get("crew")
	if cr != null:
		if _guest_words(w, text):
			get_tree().create_timer(2.2).timeout.connect(rd_guest)
			return true
		var pk := cr.pick_in(text)
		var it := cr.intent(text)
		if pk >= 0 and pk < Crew.G0 and (it in ["come", "follow"] or Talk._has(w, "와|오세|불러|부탁")):
			get_tree().create_timer(2.0).timeout.connect(_send_staff.bind(pk))
			return true
	# 1.26.2: 게임 안의 이상 (EPS실 · 분전반 · 소방 · 비상벨): 상황실 화면으로 보고 대답하고, 끄라면 원격으로 끈다
	if cr != null and (alone or Talk._has(w, "상황실|운영진")):
		var al := str(alarms().call("answer", w))
		if al != "":
			get_tree().create_timer(2.2).timeout.connect(_rd_show.bind(Crew.NAMES[_rd_pick()], al))
			return true
	# 1.21.1: 코인 · 도감 · 가는 길 · 다른 운영진이 있는 곳 같은 것은 보고 대답한다
	if cr != null and alone and not Talk._has(w, "도와|도움|살려|불이|화재|다쳤|와주|와줘") and not cr.mind().playing(0) and not cr.mind().playing(1):
		var kk := _rd_pick()
		var fact := cr.more().facts(kk, w, text, Chat.asks(text))
		if fact != "":
			get_tree().create_timer(2.2).timeout.connect(_rd_show.bind(Crew.NAMES[kk], fact))
			return true
	if alone or Talk._has(w, "상황실|운영진|곰|토끼|와주|와줘|와봐|도와|도움|살려|불이|화재|다쳤"):
		if rtalk == null:
			rtalk = RadioTalk.new(self)
		rtalk.hear(text, _rd_pick())
	return true


## 하면 안 되는 말: 상황실 곰은 능글맞게 받아넘기고 (되풀이할수록 당황한다), 자리에 없으면 다른 사람이 거절한다
func _rd_bad(what: String) -> void:
	if _now() - _bad_t > 150.0:
		_bad_n = 0
	_bad_t = _now()
	_bad_n += 1
	var cr: Crew = main.get("crew")
	var k := Crew.JOKER_K if cr == null or cr.at_desk(Crew.JOKER_K) else _rd_pick()
	if rd_ask == "out":
		rd_ask = "gone"
	var line := Chat.refuse(what, k, _bad_n, true)
	get_tree().create_timer(2.2).timeout.connect(_rd_show.bind(Crew.NAMES[k], line))


func _guest_words(w: String, raw: String) -> bool:
	var g := Talk._has(w, "손님") or "guest" in raw.to_lower()
	return g and (Talk._has(w, "비켜|안비|방해|안나가|안나와|오래|독차지|양보|안가|안해|버텨|막고") or "move" in raw.to_lower() or "won't" in raw.to_lower())


## 사람 부르기에서 고른 운영진 (1.18): 그 사람이 무전으로 대답하고 걸어온다
func rd_call(k: int) -> void:
	if not has_radio or k < 0 or k >= Crew.NAMES.size():
		return
	var line := "%s, 이리 와 주세요" % Crew.NAMES[k]
	_rd_send_line(line)
	get_tree().create_timer(2.0).timeout.connect(_send_staff.bind(k))


## 손님이 안 비켜 준다는 무전
func rd_guest_ask() -> void:
	if not has_radio:
		return
	_rd_send_line("손님이 안 비켜요")
	get_tree().create_timer(2.2).timeout.connect(rd_guest)


func _rd_send_line(line: String) -> void:
	Sfx.play("radio_key", -4.0)
	get_tree().create_timer(0.8).timeout.connect(func() -> void: Sfx.play("radio_roger", -4.0))
	main.hud.toast_msg("[무전] 나: " + line, 3.0)
	rd_tx_until = _now() + 1.2
	_rd_note("", line)
	var tg: Together = main.together
	if not _alone() and tg.tx_ok:
		tg.send_msg({"t": "rd", "i": -1, "z": my_zone(), "s": line})


func _send_staff(k: int) -> void:
	var cr: Crew = main.get("crew")
	if cr == null:
		return
	var went := cr.send((main.player as Node3D).global_position, k)
	if went < 0:
		crew_say(_rd_pick(), "r_busy")
		return
	var lines: Array = Crew.SAY["c_come"]
	var j := _vary("c_come", lines.size())
	_rd_show(Crew.NAMES[went], lines[j], "c_come" + SUF[j] + ("_f" if Crew.FEM[went] else "_m"))


## 상황실이 손님에게 사람을 보낸다 (가장 가까운 손님)
func rd_guest() -> void:
	var cr: Crew = main.get("crew")
	var a := _rd_pick()
	if cr == null:
		return
	var gs: Array = cr.guests_now()
	var me: Vector3 = (main.player as Node3D).global_position
	var best := -1
	var bd := 1e9
	for g: Array in gs:
		var d := (cr.c[g[0]].n as Node3D).position.distance_to(me)
		if d < bd and str(g[3]) != "나가는 중":
			bd = d
			best = int(g[0])
	if best < 0:
		crew_say(a, "r_noguest")
		return
	if cr.guest_send_staff(best) < 0:
		crew_say(a, "r_noone")
		return
	crew_say(a, "r_guest")


func rd_hear(id: int, i: int, z: int, s := "") -> void:
	if not has_radio:
		return
	var who := "%s · %s" % [main.together.who(id), ZONES[clampi(z, 0, ZONES.size() - 1)]]
	if i == -1 and s != "":
		_rd_show(who, s)
	elif i >= 0 and i < RD_LINES.size():
		_rd_show(who, RD_LINES[i])


# --- 밖으로 나가면 상황실이 묻는다 (1.17.0) ---------------------------------------------------

func _out_tick() -> void:
	var out := my_zone() in [5, 6]
	if rd_ask == "out" and _now() - _ask_t > 60.0:
		rd_ask = "gone"
	if out and not _was_out and has_radio and rd_ask == "" and _now() - _out_t > 120.0:
		_out_t = _now()
		get_tree().create_timer(2.5).timeout.connect(_ask_out)
	elif not out and _was_out and rd_ask != "":
		var back := rd_ask == "gone" and has_radio
		rd_ask = ""
		if back:
			get_tree().create_timer(1.5).timeout.connect(crew_say.bind(_ask_k, "r_back"))
	_was_out = out


func _ask_out() -> void:
	if not has_radio or not (my_zone() in [5, 6]):
		return
	_ask_k = _rd_pick()
	rd_ask = "out"
	_ask_t = _now()
	crew_say(_ask_k, "r_out")
	if not main.hud.menu_open():
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if rd_ask == "out":
				main.hud.toast_msg("무전기로 대답해 보세요 (%s)" % ("메뉴 → 무전기" if Save.mobile() else "B"), 3.5))


## 어디 가냐는 물음에 고른 대답
func rd_out(i: int) -> void:
	if rd_ask != "out" or i < 0 or i >= OUT_LINES.size():
		return
	Sfx.play("radio_key", -4.0)
	get_tree().create_timer(0.8).timeout.connect(func() -> void: Sfx.play("radio_roger", -4.0))
	rd_tx_until = _now() + 1.2
	_rd_note("", OUT_LINES[i][0])
	main.hud.toast_msg("[무전] 나: " + str(OUT_LINES[i][0]), 3.0)
	rd_ask = "gone"
	get_tree().create_timer(2.2).timeout.connect(crew_say.bind(_ask_k, str(OUT_LINES[i][1])))


## 적어서 한 대답
func _out_words(text: String) -> void:
	var s: String = Words.read(text)[0]
	var key := "r_soon"
	for e in [["r_snack", "간식|먹|사러|편의|슈퍼|배고|음료|마실|포장마차|오뎅|어묵|떡볶이"], ["r_patrol", "순찰|둘러|살펴|확인|보러|점검"],
			["r_air", "바람|쉬|산책|답답|머리|공기"], ["r_soon", "금방|곧|잠깐|바로|잠시|빨리"]]:
		if Talk._has(s, e[1]):
			key = e[0]
			break
	rd_ask = "gone"
	get_tree().create_timer(2.2).timeout.connect(crew_say.bind(_ask_k, key))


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
	_out_tick()
	# 1.26.2: 새로 생긴 큰 이상은 상황실이 무전으로 먼저 알린다
	_al_t -= 0.5
	if _al_t <= 0.0:
		_al_t = 3.0
		var news := str(alarms().call("watch"))
		if news != "":
			ctrl_event(news)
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
	elif a.begins_with("rd_out:"):
		rd_out(int(a.substr(7)))
	elif a.begins_with("rd_call:"):
		rd_call(int(a.substr(8)))
	elif a == "rd_guest":
		rd_guest_ask()
	elif a == "rd_mic":
		set_rd_mic(not rd_mic)
	elif a == "radio":
		Sfx.play("click")
		main.hud.show_menu("radio")
