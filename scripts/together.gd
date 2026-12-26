class_name Together
extends Node
## 같이 놀기: 방 코드로 모인 사람들이 같은 가게에서 서로의 캐릭터를 보고,
## 기계는 한 사람씩 하고 나머지는 옆에서 집게 움직임을 구경한다.
## 코인 · 인형 · 기록은 각자 기기에만 남고, 서버는 위치와 차례만 전한다.
## 방을 만든 사람이 반장: 내보내기 · 반장 넘기기 · 방 잠그기 · 잠긴 곳 출입 권한 주기.
## 운영자는 서버가 로그인을 확인한 경우에만 [운영자] 태그가 붙고, 인원(4명)에 넣지 않는다.

const DEFAULT_URL := "https://golmok-claw-net.onrender.com"
const MAX_PLAYERS := 4
const EMOTES := ["안녕하세요!", "잘했어요!", "아깝다!", "같이 해요", "고마워요", "이쪽이에요"]
const TAG_FONTS := [["도트 굵게", "ui_b"], ["도트", "ui"], ["고딕 굵게", "font_b"], ["손글씨", "font_hand"], ["둥근 글씨", "font_pen"],
	["간판 글씨", "font_sign"], ["아주 굵게", "font_heavy"], ["붓 간판", "font_paint"], ["네모 로고", "Gugi"], ["명조", "SongMyung"], ["삐뚤빼뚤", "KirangHaerang"],
	["가는 손글씨", "HiMelody"], ["멋글씨", "Stylish"], ["붓글씨", "EastSeaDokdo"], ["귀여운 글씨", "CuteFont"], ["크레용", "SingleDay"]]
static var _tag_fonts := {}
const TAG_COLORS := [["빨강", Color("#ff5a4e")], ["주황", Color("#ff9b3d")], ["노랑", Color("#ffd84a")], ["초록", Color("#5fd068")],
	["하늘", Color("#55c3ff")], ["파랑", Color("#5b86ff")], ["보라", Color("#b583ff")], ["분홍", Color("#ff7ab8")], ["흰색", Color("#ffffff")],
	["무지개", Color("#fffffe")]]
const LEADER_COL := Color("#ffd84a")
const AV_SCALE := 6.0
const WAKE_WAIT := 90.0

var main: Node
var url := DEFAULT_URL
var state := "off"  # off, waking, connecting, room
var code := ""
var my_id := 0
var my_adm := false
var leader := 0
var closed := false
var peers := {}  # id -> {n, a, adm, tf, tc, pass}
var avatars := {}  # id -> Node3D
var locks := {}  # 기계 번호 -> 차지한 사람 id
var _ws: WebSocketPeer
var _pending := {}
var _after := {}  # 캐릭터를 고른 뒤 이어서 보낼 방 만들기 · 들어가기
var _http: HTTPRequest
var _open_t := 0.0
var _st_t := 0.0
var _cl_t := 0.0
var _busy := false
var _claw_to := {}  # 기계 번호 -> [car, cable, angle]
var _box: PanelContainer
var chat_ok := true  # 서버가 글자 채팅을 켜 두었는지
var voice_ok := true  # 서버가 음성 채팅을 켜 두었는지
var eat_ok := false  # 서버가 같이 먹기(1.4.0)를 아는지
var tel_ok := false  # 서버가 내선 전화(1.6.0)를 아는지
var tx_ok := false  # 서버가 무전 · 방송에 직접 쓴 글(1.7.0)을 넘겨 주는지
var blocked := {}  # 차단한 사람 id -> true (이 방에 있는 동안). 운영자는 차단할 수 없다.
var _log: VBoxContainer
var _lines: Array = []  # [Label, 남은 시간]
var _edit: HanEdit
var _send_btn: Button
var _mic_btn: Button
# 음성 채팅: 8000Hz 한 줄 소리를 0.1초씩 4비트(IMA ADPCM)로 줄여 보낸다. 서버는 넘겨주기만 한다.
const VOICE_RATE := 8000
const VOICE_FRAME := 800
const IMA_STEP := [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118,
	130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411,
	1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487,
	12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
const IMA_IDX := [-1, -1, -1, -1, 2, 4, 6, 8, -1, -1, -1, -1, 2, 4, 6, 8]
var mic := false
var _mic_player: AudioStreamPlayer
var _cap: AudioEffectCapture
var _vbuf := PackedFloat32Array()
var _vpos := 0.0
var _gate := 0.0
var _enc_pred := 0
var _enc_idx := 0
var _voices := {}  # id -> [AudioStreamPlayer3D, AudioStreamGeneratorPlayback, 마지막으로 받은 시각(ms)]
var _far := {}  # "id:2" 무전 · "id:3" 방송 -> [AudioStreamPlayer, AudioStreamGeneratorPlayback, 시각(ms)]
# 거울 · CCTV에만 보이는 내 캐릭터
var _me: Node3D
var _me_look := ""
static var cur_url := DEFAULT_URL


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply_audio.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net="):
			url = a.substr(6)
	cur_url = url


## version.json의 "net" 칸으로 서버 주소를 바꿀 수 있다 (정해진 곳만).
func set_url(u: String) -> void:
	if u.begins_with("https://") and u.ends_with(".onrender.com"):
		url = u
		cur_url = u


func in_room() -> bool:
	return state == "room"


func is_leader() -> bool:
	return in_room() and leader == my_id


## 반장이거나 반장에게 권한을 받으면 잠긴 곳에도 들어갈 수 있다.
func has_pass() -> bool:
	return in_room() and (leader == my_id or bool(peers.get(my_id, {}).get("pass", false)))


func who(id: int) -> String:
	if id == my_id:
		return "나"
	return str(peers.get(id, {}).get("n", "손님"))


## 인원 표시는 운영자를 빼고 센다.
func head_count() -> int:
	var n := 0 if my_adm else 1
	for id in peers:
		if id != my_id and not bool(peers[id].adm):
			n += 1
	return n


func members() -> Array:
	var out: Array = []
	for id in peers:
		if id != my_id:
			out.append(id)
	return out


static func font_of(i: int) -> Font:
	var key := str(TAG_FONTS[clampi(i, 0, TAG_FONTS.size() - 1)][1])
	var f: Font = null
	match key:
		"ui":
			f = Mk.ui
		"ui_b":
			f = Mk.ui_b
		"font_b":
			f = Mk.font_b
		"font_hand":
			f = Mk.font_hand
		"font_pen":
			f = Mk.font_pen
		"font_sign":
			f = Mk.font_sign
		"font_heavy":
			f = Mk.font_heavy
		"font_paint":
			f = Mk.font_paint
		_:
			# 태그에 쓰는 글자만 담은 글씨체
			if not _tag_fonts.has(key):
				_tag_fonts[key] = load("res://assets/fonts/tag/%s.ttf" % key)
			f = _tag_fonts[key]
	return f if f != null else Mk.ui_b


## 1.23: 서버에 보내는 태그 글씨체 번호. 개발자 계정은 16을 더해 [개발자]로 보이게 한다 (서버는 0–31을 받는다).
static func my_tf() -> int:
	return int(Save.data.get("tag_font", 0)) % 16 + (16 if Save.is_dev() else 0)


static func tag_word(tf: int) -> String:
	return "[개발자]" if tf >= 16 else "[운영자]"


static func color_of(i: int) -> Color:
	return TAG_COLORS[clampi(i, 0, TAG_COLORS.size() - 1)][1]


# --- 캐릭터 ------------------------------------------------------------------------

func look() -> String:
	return str(Save.data.get("look", ""))


static func look_name(id: String) -> String:
	var n := Plush.name_of(id)
	return n if n != "" else "고르기"


## 고양이 · 강아지는 늘 고를 수 있고, 뽑은 인형으로도 바꿀 수 있다. 운영진 인형은 운영진이거나 선물로 받았을 때.
func look_choices() -> Array:
	var out: Array = ["cat", "dog"]
	for t in Plush.STAFF:
		if Save.staff_has(str(t.id)):
			out.append(str(t.id))
	for t in Plush.TYPES:
		if int(Save.data.owned.get(t.id, 0)) > 0 and Plush.avatar_ok(t) and not out.has(str(t.id)):
			out.append(str(t.id))
	return out


## 지금 채팅을 쓰는 중인지 (걷기 · 집게 조작을 멈춘다).
func typing() -> bool:
	if main != null and main.get("crew") != null and (main.crew as Crew).typing():
		return true
	return _edit != null and is_instance_valid(_edit) and _edit.focused()


# --- 연결 --------------------------------------------------------------------------

func start(msg: Dictionary) -> void:
	if state != "off":
		return
	if look() == "":
		Save.data["look"] = "cat"
		Save.save()
	msg.a = look()
	msg.tf = my_tf()
	msg.tc = int(Save.data.get("tag_col", 0))
	_pending = msg
	state = "waking"
	_refresh()
	if Save.is_admin() and str(Save.data.rt) != "" and main.cloud != null:
		# 운영자 태그는 서버가 로그인 토큰을 확인해야 붙는다.
		main.cloud._with_token(func(tok: String) -> void:
			if state != "waking":
				return
			if tok != "":
				_pending.tok = tok
			_wake())
	else:
		_wake()


## 오래 쉬던 무료 서버는 첫 요청에 깨어난다. 먼저 깨우고 나서 연결한다.
func _wake() -> void:
	_http = HTTPRequest.new()
	_http.timeout = WAKE_WAIT
	_http.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_http)
	_http.request_completed.connect(func(result: int, rc: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		if _http != null:
			_http.queue_free()
			_http = null
		if state != "waking":
			return
		if result == HTTPRequest.RESULT_SUCCESS and rc == 200:
			_open()
		else:
			_fail("서버에 연결하지 못했어요. 인터넷을 확인하고 잠시 뒤에 다시 해 주세요"))
	if _http.request(url) != OK:
		_fail("서버에 연결하지 못했어요")


func _open() -> void:
	state = "connecting"
	_open_t = 0.0
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 17
	var w := url.replace("https://", "wss://").replace("http://", "ws://")
	if _ws.connect_to_url(w) != OK:
		_fail("서버에 연결하지 못했어요")
	_refresh()


func _fail(msg: String) -> void:
	_cleanup()
	main.hud.page_note = msg
	main.hud.toast_msg(msg, 4.0)
	_refresh()


func leave() -> void:
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_send({"t": "leave"})
		_ws.close()
	if _http != null:
		_http.cancel_request()
		_http.queue_free()
		_http = null
	_cleanup()
	_refresh()


func _cleanup() -> void:
	if state == "room":
		# back to the weather I had picked for myself
		main.floors.pick_weather(str(Save.data.get("wx_pick", "")) if not main.testing else main.floors.wx_pick)
		main.tel.room_off()
		main.machines_mask(int(Save.data.get("m_off", 0)))
	tel_ok = false
	tx_ok = false
	state = "off"
	code = ""
	my_id = 0
	my_adm = false
	leader = 0
	closed = false
	for id in avatars:
		(avatars[id] as Node3D).queue_free()
	avatars.clear()
	peers.clear()
	for k in locks.keys():
		_unwatch(int(k))
	locks.clear()
	_claw_to.clear()
	_ws = null
	blocked.clear()
	for id in _voices.keys():
		_drop_voice(int(id))
	for k in _far.keys():
		(_far[k][0] as Node).queue_free()
	_far.clear()
	set_mic(false, true)
	if _edit != null:
		_edit.unfocus()
	for ln in _lines:
		(ln[0] as Control).queue_free()
	_lines.clear()
	if _box != null:
		_show_box(false)


## 방송 · 무전 (1.14.2): only while in a room.
func send_msg(d: Dictionary) -> void:
	if in_room():
		_send(d)


func _send(d: Dictionary) -> void:
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(d))


func _refresh(keep := "") -> void:
	var hud = main.hud
	if hud.menu_open() and (hud.page == "together" or str(hud.page).begins_with("tg_")):
		var p := str(hud.page)
		if p.begins_with("tg_mem:") and not peers.has(int(p.substr(7))):
			p = "together"
		hud.show_menu(p, "", keep)


# --- 메뉴 ---------------------------------------------------------------------------

func act(a: String) -> void:
	var hud = main.hud
	if a.begins_with("tg_look:"):
		var id := a.substr(8)
		if id == "dog" or Plush.has_id(id) or (Plush.is_staff(id) and Save.staff_has(id)):
			Save.data["look"] = id
			Save.data["look_asked"] = true
			Save.save()
			Sfx.play("click")
			if in_room():
				_send_me()
			if not _after.is_empty():
				var m := _after
				_after = {}
				hud.page_note = ""
				hud.show_menu("together")
				start(m)
				return
			hud.page_note = "캐릭터를 %s(으)로 바꿨어요" % look_name(id)
			match str(hud.looks_back):
				"close":
					hud.looks_back = "together"
					main._unpause()
					hud.toast_msg("%s(으)로 골랐어요. 거울에 비춰 볼 수 있고, 메뉴의 내 캐릭터에서 바꿀 수 있어요" % look_name(id), 5.0)
				"main":
					hud.show_menu("tg_looks", "", "tg_look:" + id)
				_:
					hud.show_menu("together")
		return
	if a.begins_with("tg_block:"):
		var bid := int(a.substr(9))
		if peers.has(bid):
			if bool(peers[bid].adm):
				hud.page_note = "운영자는 차단할 수 없어요"
			elif blocked.has(bid):
				blocked.erase(bid)
				hud.page_note = "%s님 차단을 풀었어요" % who(bid)
			else:
				blocked[bid] = true
				_drop_voice(bid)
				if avatars.has(bid):
					((avatars[bid] as Node3D).get_node("bubble") as Label3D).visible = false
				hud.page_note = "%s님을 차단했어요. 이 방에 있는 동안 채팅 · 인사 · 목소리를 보거나 듣지 않아요" % who(bid)
			hud.show_menu("tg_mem:%d" % bid, "", a)
		return
	if a.begins_with("tg_mem:"):
		hud.page_note = ""
		hud.show_menu(a)
		return
	for cmd in ["tg_kick:", "tg_give:", "tg_perm:"]:
		if a.begins_with(cmd) and is_leader():
			var id := int(a.substr(cmd.length()))
			if not peers.has(id):
				return
			match cmd:
				"tg_kick:":
					_send({"t": "kick", "id": id})
					hud.page_note = "%s님을 방에서 내보냈어요" % who(id)
					hud.show_menu("together")
				"tg_give:":
					_send({"t": "give", "id": id})
					hud.page_note = "%s님에게 반장을 넘겼어요" % who(id)
					hud.show_menu("together")
				"tg_perm:":
					var on := not bool(peers[id].pass)
					_send({"t": "perm", "id": id, "on": on})
					peers[id].pass = on
					hud.page_note = ("%s님에게 잠긴 곳 출입 권한을 줬어요" if on else "%s님의 잠긴 곳 출입 권한을 거뒀어요") % who(id)
					hud.show_menu(a.replace("tg_perm:", "tg_mem:"), "", a)
			return
	if a.begins_with("tg_vc_") and (a.ends_with("+") or a.ends_with("-")):
		var k := a.substr(6, a.length() - 7)
		var d := 1 if a.ends_with("+") else -1
		match k:
			"in", "out":
				var lst: PackedStringArray = AudioServer.get_input_device_list() if k == "in" else AudioServer.get_output_device_list()
				if lst.size() > 0:
					var cur := AudioServer.input_device if k == "in" else AudioServer.output_device
					Save.data["mic_dev" if k == "in" else "out_dev"] = lst[posmod(lst.find(cur) + d, lst.size())]
			"gain":
				Save.data.mic_gain = clampi(int(Save.data.mic_gain) + d * 5, 0, 100)
			"vol":
				Save.data.voice_vol = clampi(int(Save.data.voice_vol) + d * 5, 0, 100)
		Save.save()
		apply_audio()
		Sfx.play("click")
		hud.show_menu("voice", "", a.trim_suffix("+").trim_suffix("-"))
		return
	if a.begins_with("tg_font") or a.begins_with("tg_col"):
		var key := "tag_font" if a.begins_with("tg_font") else "tag_col"
		var n := TAG_FONTS.size() if key == "tag_font" else TAG_COLORS.size()
		Save.data[key] = posmod(int(a.get_slice("=", 1)) if a.contains("=") else int(Save.data.get(key, 0)) + (-1 if a.ends_with("-") else 1), n)
		Save.save()
		Sfx.play("click")
		if in_room():
			_send_me()
		hud.show_menu("tag", "", a if a.contains("=") else "")
		return
	match a:
		"tg_vc_page":
			hud.voice_back = "settings" if hud.page == "settings" else "together"
			hud.page_note = ""
			hud.show_menu("voice")
			return
		"tg_vc_test":
			set_mic_test(not mic_test)
			hud.show_menu("voice", "", "tg_vc_test")
			return
		"tg_vc_listen":
			Save.data["voice_listen"] = not bool(Save.data.get("voice_listen", true))
			Save.save()
			if not bool(Save.data.voice_listen):
				for id in _voices.keys():
					_drop_voice(int(id))
			hud.show_menu("voice", "", "tg_vc_listen")
			return
		"tg_create":
			start({"t": "create", "n": _nick()})
		"tg_join":
			var c := ""
			if hud.code_edit != null and is_instance_valid(hud.code_edit):
				c = (hud.code_edit.text as String).strip_edges().to_upper()
			if c.length() != 4:
				Sfx.play("fail")
				hud.page_note = "받은 방 코드 4자리를 넣어 주세요"
				_refresh()
				return
			start({"t": "join", "c": c, "n": _nick()})
		"tg_leave":
			_after = {}
			leave()
		"tg_copy":
			DisplayServer.clipboard_set(code)
			hud.page_note = "코드를 복사했어요"
			_refresh("tg_copy")
		"tg_looks":
			hud.page_note = ""
			hud.show_menu("tg_looks")
		"tg_back":
			_after = {}
			hud.page_note = ""
			match str(hud.looks_back):
				"close", "main":
					hud.looks_back = "together"
					hud.show_menu("main")
				_:
					hud.show_menu("together")
		"tg_mic":
			set_mic(not mic)
			_refresh("tg_mic")
		"tg_listen":
			Save.data["voice_listen"] = not bool(Save.data.get("voice_listen", true))
			Save.save()
			if not bool(Save.data.voice_listen):
				for id in _voices.keys():
					_drop_voice(int(id))
			_refresh("tg_listen")
		"tg_close":
			if is_leader():
				_send({"t": "close", "on": not closed})
				closed = not closed
				hud.page_note = "방을 잠갔어요. 이제 새로 들어올 수 없어요" if closed else "방을 열었어요. 코드로 다시 들어올 수 있어요"
				_refresh("tg_close")


static func clean_nick(s: String) -> String:
	var re := RegEx.create_from_string("[^0-9A-Za-z가-힣]")
	return re.sub(s, "", true).left(12)


func _nick() -> String:
	var hud = main.hud
	var n := ""
	if hud.nick_edit != null and is_instance_valid(hud.nick_edit):
		n = clean_nick(hud.nick_edit.text)
	if n == "":
		n = clean_nick(str(Save.data.get("nick", "")))
	if n == "":
		n = "손님%d" % randi_range(10, 99)
	Save.data["nick"] = n
	Save.save()
	return n


func _send_me() -> void:
	_send({"t": "me", "a": look(), "tf": my_tf(), "tc": int(Save.data.get("tag_col", 0))})


# --- 매 프레임 ----------------------------------------------------------------------

func _process(dt: float) -> void:
	_move_me(dt)
	_fade_log(dt)
	if mic_test and not mic:
		_mic_step()
	if _ws == null:
		return
	_ws.poll()
	var rs := _ws.get_ready_state()
	if rs == WebSocketPeer.STATE_OPEN:
		if not _pending.is_empty():
			_send(_pending)
			_pending = {}
		while _ws != null and _ws.get_available_packet_count() > 0:
			var pk := _ws.get_packet()
			if _ws != null and not _ws.was_string_packet():
				_voice_in(pk)
				continue
			var j: Variant = JSON.parse_string(pk.get_string_from_utf8())
			if j is Dictionary:
				_msg(j)
	elif rs == WebSocketPeer.STATE_CLOSED:
		var was := state
		_cleanup()
		if was == "room":
			main.hud.toast_msg("같이 놀기 연결이 끊겼어요", 4.0)
			_refresh()
		elif was == "connecting":
			_fail("서버에 연결하지 못했어요")
		return
	elif state == "connecting":
		_open_t += dt
		if _open_t > 20.0:
			_fail("서버에 연결하지 못했어요")
			return
	if state != "room":
		return
	_st_t -= dt
	if _st_t <= 0.0:
		_st_t = 0.1
		_send_state()
	_send_claw(dt)
	_move_avatars(dt)
	_move_claws(dt)
	_mic_step()


func _mode_word() -> String:
	var m := str(main.mode)
	return m if m in ["walk", "machine", "inspect"] else "other"


func _send_state() -> void:
	var p: Vector3 = main.player.global_position
	var k := -1
	if main.mode == "machine":
		k = main.machines.find(main.machine)
	_send({"t": "st", "p": [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)], "y": snappedf(float(main.yaw), 0.001), "m": _mode_word(), "k": k})


func _send_claw(dt: float) -> void:
	if main.mode != "machine":
		_busy = false
		return
	var m: Machine = main.machine
	var k: int = main.machines.find(m)
	if int(locks.get(k, 0)) != my_id:
		return
	var busy := m.state != Machine.S.IDLE
	if not busy and not _busy:
		return
	_cl_t -= dt
	if _cl_t > 0.0 and busy:
		return
	_cl_t = 1.0 / 15.0
	_busy = busy
	var a := (float(m.angles[0]) + float(m.angles[1]) + float(m.angles[2])) / 3.0
	_send({"t": "cl", "k": k, "c": [snappedf(m.car.x, 0.0001), snappedf(m.car.y, 0.0001), snappedf(m.cable, 0.0001), snappedf(a, 0.01), 1 if busy else 0]})


# --- 받은 소식 ----------------------------------------------------------------------

func _peer(d: Dictionary) -> void:
	var id := int(d.id)
	peers[id] = {"n": str(d.get("n", "손님")), "a": str(d.get("a", "cat")), "adm": d.get("adm", false) == true,
		"tf": int(d.get("tf", 0)), "tc": int(d.get("tc", 0)), "pass": d.get("ps", false) == true, "col": int(d.get("col", 0))}
	_build(id)
	if d.get("st") is Dictionary:
		_place(id, d.st, true)


func _msg(d: Dictionary) -> void:
	var hud = main.hud
	match str(d.get("t", "")):
		"joined":
			state = "room"
			code = str(d.c)
			my_id = int(d.id)
			my_adm = d.get("adm", false) == true
			leader = int(d.get("ld", 0))
			closed = d.get("rc", false) == true
			chat_ok = d.get("ch", false) == true
			voice_ok = d.get("vo", false) == true
			eat_ok = d.get("ea", false) == true
			tel_ok = d.get("tl", false) == true
			tx_ok = d.get("tx", false) == true
			peers[my_id] = {"n": str(Save.data.nick), "a": look(), "adm": my_adm, "tf": 0, "tc": 0, "pass": false, "col": int(d.get("col", 0))}
			for p in d.ps:
				if p is Dictionary:
					_peer(p)
			for k in (d.lk as Dictionary):
				locks[int(k)] = int(d.lk[k])
			hud.page_note = ""
			if d.get("wx") is String:
				main.floors.pick_weather(str(d.wx))
			if d.get("mo") is float or d.get("mo") is int:
				main.machines_mask(int(d.mo))
			if not (d.get("wx") is String) and leader == my_id and main.floors.wx_pick != "":
				_send({"t": "wx", "k": main.floors.wx_pick})
			if leader == my_id:
				DisplayServer.clipboard_set(code)
				hud.toast_msg("방을 만들었어요. 코드 %s를 복사했으니 친구에게 보내 주세요" % code, 6.0)
			else:
				hud.toast_msg("방에 들어왔어요 (코드 %s)" % code, 5.0)
			Sfx.play("click")
			_refresh()
		"err":
			var e := str(d.get("e", ""))
			var msg: String = {"no_room": "그 코드의 방이 없어요. 코드를 다시 확인해 주세요",
				"full": "방이 꽉 찼어요. 한 방에 %d명까지 들어갈 수 있어요" % MAX_PLAYERS,
				"closed": "반장이 방을 잠가서 들어갈 수 없어요"}.get(e, "지금은 방을 만들 수 없어요. 잠시 뒤에 다시 해 주세요")
			Sfx.play("fail")
			if _ws != null:
				_ws.close()
			_fail(msg)
		"pj":
			_peer(d)
			hud.toast_msg("%s님이 들어왔어요" % who(int(d.id)), 3.0)
			_refresh()
		"pl":
			var id := int(d.id)
			hud.toast_msg("%s님이 나갔어요" % who(id), 3.0)
			_drop_voice(id)
			main.tel.gone(id)
			blocked.erase(id)
			if avatars.has(id):
				(avatars[id] as Node3D).queue_free()
				avatars.erase(id)
			peers.erase(id)
			_refresh()
		"pf":
			var id2 := int(d.id)
			if peers.has(id2):
				peers[id2].a = str(d.get("a", "cat"))
				peers[id2].tf = int(d.get("tf", 0))
				peers[id2].tc = int(d.get("tc", 0))
				_build(id2)
		"ld":
			leader = int(d.id)
			for id3 in avatars:
				_tags(id3)
			hud.toast_msg("이제 내가 반장이에요" if leader == my_id else "%s님이 반장이 됐어요" % who(leader), 3.5)
			_refresh()
		"pm":
			var id4 := int(d.id)
			if peers.has(id4):
				peers[id4].pass = d.get("on", false) == true
			if id4 == my_id:
				hud.toast_msg("반장이 잠긴 곳 출입 권한을 줬어요" if bool(peers[id4].pass) else "반장이 잠긴 곳 출입 권한을 거뒀어요", 3.5)
			_refresh()
		"rc":
			closed = d.get("on", false) == true
			_refresh()
		"kicked":
			_cleanup()
			hud.page_note = "반장이 방에서 내보냈어요"
			hud.toast_msg("반장이 방에서 내보냈어요", 4.0)
			_refresh()
		"st":
			_place(int(d.id), d, false)
		"chat":
			var cid := int(d.id)
			var s := str(d.get("s", "")).left(80)
			if blocked.has(cid) or s == "":
				return
			var nm := "나" if cid == my_id else who(cid)
			if cid != my_id and peers.has(cid) and bool(peers[cid].adm):
				nm = tag_word(int(peers[cid].tf)) + " " + nm
			_log_line(nm, s, cid == my_id)
			if cid != my_id:
				_bubble(cid, s, clampf(3.0 + s.length() * 0.12, 3.5, 9.0))
		"chatwait":
			hud.toast_msg("채팅은 조금 천천히 보내 주세요", 2.5)
		"em":
			if blocked.has(int(d.id)):
				return
			var i := clampi(int(d.i), 0, EMOTES.size() - 1)
			_bubble(int(d.id), EMOTES[i])
			hud.toast_msg("%s: %s" % [who(int(d.id)), EMOTES[i]], 2.5)
		"lk":
			var k := int(d.k)
			var lid := int(d.id)
			if lid == 0:
				locks.erase(k)
				_unwatch(k)
			else:
				locks[k] = lid
		"lockfail":
			locks[int(d.k)] = int(d.id)
			hud.toast_msg("%s님이 먼저 시작했어요" % who(int(d.id)), 3.0)
		"cl":
			_claw(int(d.k), d.c)
		"win":
			var n := str(d.get("n", "인형"))
			hud.toast_msg("%s님이 %s 뽑았어요!" % [who(int(d.id)), main._josa(n)], 4.0)
			_bubble(int(d.id), "뽑았어요!")
		"eat":
			_got_eat(int(d.get("id", 0)), str(d.get("f", "")), d.get("tr", false) == true)
		"pa":
			main.comms.pa_hear(int(d.get("z", 0)), int(d.get("i", 0)), int(d.get("id", 0)), str(d.get("s", "")))
		"tel":
			main.tel.hear(d)
		"wx":
			main.floors.pick_weather(str(d.get("k", "")))
			hud.toast_msg("%s님이 날씨를 바꿨어요: %s" % [who(int(d.get("id", 0))), Wx.title(main.floors.weather)], 3.5)
		"mo":
			# 운영진이 태블릿에서 기계를 멈추거나 다시 켰다
			main.machines_mask(int(d.get("m", 0)))
			hud.toast_msg("운영진 %s님이 뽑기 기계를 %s" % [who(int(d.get("id", 0))), "멈췄어요" if int(d.get("m", 0)) != 0 else "다시 켰어요"], 3.5)
		"rd":
			main.comms.rd_hear(int(d.get("id", 0)), int(d.get("i", 0)), int(d.get("z", 0)), str(d.get("s", "")))


# --- 기계 차례 ----------------------------------------------------------------------

## 코인을 넣기 전에 부른다. 다른 사람이 하는 중이면 막는다.
func may_play(m: Machine) -> bool:
	if not in_room():
		return true
	var k: int = main.machines.find(m)
	var o := int(locks.get(k, 0))
	if o != 0 and o != my_id:
		main.hud.toast_msg("%s님이 하는 중이에요. 끝나면 할 수 있어요" % who(o), 3.0)
		Sfx.play("fail")
		return false
	_take(k)
	return true


func on_enter(m: Machine) -> void:
	if not in_room():
		return
	var k: int = main.machines.find(m)
	var o := int(locks.get(k, 0))
	if o != 0 and o != my_id:
		main.hud.toast_msg("%s님이 하는 중이에요. 옆에서 구경할 수 있어요" % who(o), 3.5)
	else:
		_take(k)


func on_leave(m: Machine) -> void:
	if not in_room():
		return
	var k: int = main.machines.find(m)
	if int(locks.get(k, 0)) == my_id:
		locks.erase(k)
		_send({"t": "unlock", "k": k})


func on_win(m: Machine, plush_name: String) -> void:
	if in_room():
		_send({"t": "win", "k": main.machines.find(m), "n": plush_name})


func _take(k: int) -> void:
	for kk in locks.keys():
		if int(locks[kk]) == my_id and int(kk) != k:
			locks.erase(kk)
	locks[k] = my_id
	_unwatch(k)
	_send({"t": "lock", "k": k})


func _claw(k: int, c: Variant) -> void:
	if not (c is Array) or (c as Array).size() != 5 or k < 0 or k >= main.machines.size():
		return
	var m: Machine = main.machines[k]
	if m == main.machine and main.mode == "machine" and m.state != Machine.S.IDLE:
		return  # 내가 하는 판은 건드리지 않는다
	m.remote = true
	_claw_to[k] = [Vector2(float(c[0]), float(c[1])), float(c[2]), float(c[3])]


func _unwatch(k: int) -> void:
	_claw_to.erase(k)
	if k >= 0 and k < main.machines.size():
		(main.machines[k] as Machine).remote = false


func _move_claws(dt: float) -> void:
	var w := 1.0 - exp(-14.0 * dt)
	for k in _claw_to:
		var m: Machine = main.machines[k]
		var t: Array = _claw_to[k]
		m.car = m.car.lerp(t[0], w)
		m.cable = lerpf(m.cable, t[1], w)
		m.set_all_angles(lerpf(float(m.angles[0]), t[2], w))


# --- 다른 사람 모습 -----------------------------------------------------------------

## 인형 캐릭터와 이름표를 (다시) 만든다.
func _build(id: int) -> void:
	var old: Node3D = avatars.get(id)
	var a := Node3D.new()
	main.add_child(a)
	if old != null:
		a.transform = old.transform
		for mk in ["to", "yaw", "shown", "seen"]:
			if old.has_meta(mk):
				a.set_meta(mk, old.get_meta(mk))
		old.queue_free()
	else:
		a.visible = false
	var body := Node3D.new()
	body.name = "body"
	a.add_child(body)
	var mi := MeshInstance3D.new()
	mi.mesh = Plush.avatar_mesh(str(peers[id].a))
	var bb := mi.mesh.get_aabb()
	mi.scale = Vector3.ONE * AV_SCALE
	mi.rotation.y = PI  # 인형은 +Z를 보고, 사람 시점은 -Z를 본다
	mi.position.y = -bb.position.y * AV_SCALE
	body.add_child(mi)
	var top := bb.size.y * AV_SCALE
	var row := Node3D.new()
	row.name = "tags"
	row.position = Vector3(0, top + 0.16, 0)
	a.add_child(row)
	var bub := Label3D.new()
	bub.name = "bubble"
	bub.font = Mk.ui_b
	bub.font_size = 44
	bub.pixel_size = 0.0024
	bub.modulate = Color(1.0, 0.95, 0.7)
	bub.outline_size = 14
	bub.outline_modulate = Color(0, 0, 0, 0.85)
	bub.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bub.position = Vector3(0, top + 0.27, 0)
	bub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	bub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bub.width = 560.0
	bub.visible = false
	a.add_child(bub)
	var spk := Label3D.new()
	spk.name = "spk"
	spk.text = "말하는 중"
	spk.font = Mk.ui_b
	spk.font_size = 28
	spk.pixel_size = 0.0024
	spk.modulate = Color("#7dff9a")
	spk.outline_size = 12
	spk.outline_modulate = Color(0, 0, 0, 0.85)
	spk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spk.position = Vector3(0, top + 0.07, 0)
	spk.visible = false
	a.add_child(spk)
	avatars[id] = a
	_relayer(a, false)  # 반사경에도 비치게 (RoadMirror.PEOPLE)
	_tags(id)


## 이름표: [운영자] (운영자가 고른 글씨체 · 색) [반장] 이름. 한 줄로 가운데 맞춘다.
func _tags(id: int) -> void:
	if not avatars.has(id) or not peers.has(id):
		return
	var row: Node3D = (avatars[id] as Node3D).get_node("tags")
	for c in row.get_children():
		c.queue_free()
	var p: Dictionary = peers[id]
	var parts: Array = []
	if bool(p.adm):
		parts.append([tag_word(int(p.tf)), font_of(int(p.tf) % 16), color_of(int(p.tc))])
	if id == leader:
		parts.append(["[반장]", Mk.ui_b, LEADER_COL])
	parts.append([str(p.n), Mk.ui_b, Color(1, 1, 1)])
	_tag_row(row, parts, 1)


## 이름표 한 줄: [글자, 글씨체, 색] 조각을 가운데 맞춰 늘어놓는다. 줄은 카메라를 보게 돌린다.
func _tag_row(row: Node3D, parts: Array, layer: int) -> void:
	var px := 40
	var ps := 0.0024
	var gap := 0.035
	var widths: Array = []
	var total := 0.0
	for part in parts:
		var w := (part[1] as Font).get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * ps
		widths.append(w)
		total += w
	total += gap * (parts.size() - 1)
	var x := -total * 0.5
	for i in parts.size():
		var l := Label3D.new()
		l.text = parts[i][0]
		l.font = parts[i][1]
		l.font_size = px
		l.pixel_size = ps
		l.modulate = parts[i][2]
		l.outline_size = 14
		l.outline_modulate = Color(0, 0, 0, 0.85)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.position = Vector3(x, 0, 0)
		l.layers = layer
		row.add_child(l)
		if l.modulate == TAG_COLORS[-1][1]:
			l.add_to_group("rainbow")  # 색은 crew.gd가 바꾼다
		x += float(widths[i]) + gap


func _place(id: int, d: Variant, snap: bool) -> void:
	if not avatars.has(id) or not (d is Dictionary):
		return
	var p: Variant = (d as Dictionary).get("p")
	if not (p is Array) or (p as Array).size() != 3:
		return
	var a: Node3D = avatars[id]
	var to := Vector3(float(p[0]), float(p[1]), float(p[2]))
	a.set_meta("to", to)
	a.set_meta("yaw", float((d as Dictionary).get("y", 0.0)))
	a.set_meta("shown", str((d as Dictionary).get("m", "other")) != "other")
	if snap or not a.has_meta("seen"):
		a.set_meta("seen", true)
		a.position = to
		a.rotation.y = float(a.get_meta("yaw"))


func _move_avatars(dt: float) -> void:
	var w := 1.0 - exp(-12.0 * dt)
	var cam: Camera3D = main.cam
	var eye := cam.global_position
	for id in avatars:
		var a: Node3D = avatars[id]
		if not a.has_meta("to"):
			continue
		var before := a.position
		a.position = a.position.lerp(a.get_meta("to"), w)
		a.rotation.y = lerp_angle(a.rotation.y, float(a.get_meta("yaw")), w)
		# inside 골목 슈퍼 only its own lamps light them (see Floors.SU_LIT)
		var su: bool = main.floors.area_of(a.position) in Floors.SU_IN
		if su != bool(a.get_meta("su", false)):
			a.set_meta("su", su)
			_relayer(a, su)
		var near := Vector2(a.position.x - eye.x, a.position.z - eye.z).length() < 0.55
		a.visible = bool(a.get_meta("shown")) and not near
		# 걸을 때 통통 튀며 좌우로 흔들린다
		var body: Node3D = a.get_node("body")
		var speed := Vector2(a.position.x - before.x, a.position.z - before.z).length() / maxf(dt, 0.001)
		var ph := float(a.get_meta("ph", 0.0))
		if speed > 0.25:
			ph += dt * 11.0
			body.position.y = absf(sin(ph)) * 0.06
			body.rotation.z = sin(ph) * 0.09
		else:
			body.position.y = lerpf(body.position.y, 0.0, w)
			body.rotation.z = lerpf(body.rotation.z, 0.0, w)
		a.set_meta("ph", ph)
		if a.visible:
			(a.get_node("tags") as Node3D).global_basis = cam.global_basis
		var vv: Array = _voices.get(id, [])
		(a.get_node("spk") as Label3D).visible = a.visible and not vv.is_empty() and Time.get_ticks_msec() - int(vv[2]) < 350
		if not vv.is_empty():
			(vv[0] as Node3D).global_position = a.global_position + Vector3(0, 0.5, 0)
		var bub: Label3D = a.get_node("bubble")
		if bub.visible:
			var left := float(bub.get_meta("left", 0.0)) - dt
			bub.set_meta("left", left)
			if left <= 0.0:
				bub.visible = false


func _bubble(id: int, t: String, secs := 3.5) -> void:
	if not avatars.has(id) or blocked.has(id):
		return
	var bub: Label3D = (avatars[id] as Node3D).get_node("bubble")
	bub.text = t
	bub.visible = true
	bub.set_meta("left", secs)


# --- 같이 먹기 (1.14.0) ---------------------------------------------------------------

## 한턱 쏘면 같이 받을 사람 수 (나와 운영자를 뺀 방 사람). 서버가 모르면 0.
## When each friend last treated the room (ticks), so a flood of treats does not fill the 음식 도감.
var _treat_at: Dictionary = {}


func eat_friends() -> int:
	if not in_room() or not eat_ok:
		return 0
	var n := 0
	for id in peers:
		if id != my_id and not blocked.has(id):
			n += 1
	return n


## 내가 먹은 것: 친구들 화면에서 내 캐릭터가 들고 먹는다. treat 이면 친구들 도감에도 하나씩.
func on_eat(food: String, treat: bool) -> void:
	if _me != null:
		_hold(_me, food, Mirror.LAYER_SELF)
	if in_room() and eat_ok:
		_send({"t": "eat", "f": food, "tr": treat})


func _got_eat(id: int, food: String, treat: bool) -> void:
	if id == my_id or blocked.has(id) or not Food.has(food):
		return
	# one treat from the same friend every 15 seconds at most: more than that is shown, not given
	if treat:
		var now := Time.get_ticks_msec()
		if now - int(_treat_at.get(id, -100000)) < 15000:
			treat = false
		else:
			_treat_at[id] = now
	var t := Food.by_id(food)
	var nm := str(t.name)
	if avatars.has(id):
		_hold(avatars[id], food, 1)
	_bubble(id, "냠냠, %s!" % nm if not Food.is_drink(t) else "꿀꺽, %s!" % nm)
	if treat:
		var first := Food.eat(food)
		Sfx.play("coin", -6.0, 1.2)
		main.hud.toast_msg("%s님이 한턱 쐈어요! %s 같이 %s" % [who(id), main._josa(nm), "마셨어요" if Food.is_drink(t) else "먹었어요"]
			+ (" · 음식 도감에 새로 들어갔어요" if first else ""), 4.5)
		main._after_eat(food)
	else:
		main.hud.toast_msg("%s님이 %s %s" % [who(id), main._josa(nm), "마셔요" if Food.is_drink(t) else "먹어요"], 3.0)


## An avatar's meshes onto Floors.SU_LIT while it is inside 골목 슈퍼, back to layer 1 when it comes out.
func _relayer(nd: Node, su: bool) -> void:
	for c in nd.get_children():
		if c is GeometryInstance3D and not (c is Label3D):
			var g := c as GeometryInstance3D
			if (g.layers & ~RoadMirror.PEOPLE) in [1, Floors.SU_LIT]:
				preload("res://scripts/render_layers.gd").set_mask(g, (Floors.SU_LIT if su else 1) | RoadMirror.PEOPLE)
		_relayer(c, su)


## The food in an avatar's paw for a few seconds (the avatar looks along its -Z).
func _hold(a: Node3D, food: String, layer: int) -> void:
	var old := a.get_node_or_null("held")
	if old != null:
		old.free()
	var mi := MeshInstance3D.new()
	mi.name = "held"
	mi.mesh = Food.mesh(food)
	mi.layers = Floors.SU_LIT if layer == 1 and bool(a.get_meta("su", false)) else layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * 1.3
	mi.position = Vector3(0.1, 0.28, -0.2)
	a.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "position:y", 0.4, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mi, "position:y", 0.3, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mi, "position:y", 0.42, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(1.6)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.4)
	tw.tween_callback(mi.queue_free)


# --- 짧은 인사 ----------------------------------------------------------------------

func emote(i: int) -> void:
	if not in_room():
		return
	_send({"t": "em", "i": i})
	main.hud.toast_msg("나: %s" % EMOTES[i], 2.0)
	if _box != null:
		_show_box(false)


## T: 인사 · 채팅 상자를 열고 닫는다. Enter(chat): 열고 바로 채팅을 쓴다.
func toggle_box(chat := false) -> void:
	if not in_room():
		return
	if _box == null:
		_build_box()
	_update_box()
	_show_box(chat or not _box.visible)
	if _box.visible and chat and chat_ok:
		_edit.focus()
	elif not _box.visible:
		_edit.unfocus()


## 채팅 상자를 열면 마우스를 풀어 버튼을 누를 수 있게 하고, 닫으면 다시 시점 조작으로 돌린다.
func _show_box(v: bool) -> void:
	if _box == null:
		return
	_box.visible = v
	if main.touch_mode or main.testing or main.mode != "walk":
		return
	if v:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not main.hud.menu_open():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _update_box() -> void:
	if _box == null:
		return
	_edit.visible = chat_ok
	_send_btn.visible = chat_ok
	_mic_btn.visible = voice_ok
	_mic_btn.text = "마이크 켜짐" if mic else "마이크"
	TalkUI.paint(_mic_btn, false, mic)


func _build_box() -> void:
	_box = TalkUI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(TalkUI.W, 0)
	_box.add_child(col)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 7)
	row.add_theme_constant_override("v_separation", 7)
	col.add_child(row)
	for i in EMOTES.size():
		var b := TalkUI.button(("%d  %s" % [i + 1, EMOTES[i]]) if not Save.mobile() else EMOTES[i])
		b.pressed.connect(emote.bind(i))
		row.add_child(b)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)
	_edit = HanEdit.new(Save.mobile())
	_edit.placeholder_text = "친구에게 할 말"
	_edit.max_length = 80
	_edit.custom_minimum_size = Vector2(0, 50)
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.bg = Color.WHITE
	_edit.edge = TalkUI.LINE
	_edit.edge_on = TalkUI.INK
	_edit.style(Mk.ui, 21, TalkUI.INK, TalkUI.MUTED)
	_edit.text_submitted.connect(_send_chat)
	top.add_child(_edit)
	_send_btn = TalkUI.button("보내기", true, 20)
	_send_btn.pressed.connect(func() -> void: _send_chat())
	top.add_child(_send_btn)
	_mic_btn = TalkUI.button("마이크", false, 20)
	_mic_btn.pressed.connect(func() -> void: set_mic(not mic))
	top.add_child(_mic_btn)
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_bottom = -150
	_box.visible = false
	main.hud.add_child(_box)


func _send_chat(_t := "") -> void:
	_edit.finish()
	var s := _edit.text.strip_edges().left(80)
	_edit.text = ""
	_edit.unfocus()
	_show_box(false)
	if s == "" or not chat_ok or not in_room():
		return
	_send({"t": "chat", "s": s})
	# 1.18: 가까운 운영진 · 손님도 듣는다
	if main.get("crew") != null:
		get_tree().create_timer(0.6).timeout.connect((main.crew as Crew).hear.bind(s))


# --- 채팅 기록 (화면 왼쪽 아래) --------------------------------------------------------

func _log_line(nm: String, s: String, mine: bool) -> void:
	if _log == null:
		_log = VBoxContainer.new()
		_log.anchor_top = 1.0
		_log.anchor_bottom = 1.0
		_log.offset_left = 24
		_log.offset_bottom = -300 if Save.mobile() else -230
		_log.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_log.add_theme_constant_override("separation", 5)
		main.hud.add_child(_log)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", TalkUI.flat(Color(0.07, 0.075, 0.09, 0.62), 8, 11, 5))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var who := TalkUI.text(nm, 18, Color("#ffd98a") if mine else Color("#a9d2f5"), true)
	who.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(who)
	var l := TalkUI.text(s, 19, Color.WHITE)
	TalkUI.fit(l, 340.0)
	h.add_child(l)
	_log.add_child(p)
	_lines.append([p, 12.0, l])
	while _lines.size() > 8:
		(_lines[0][0] as Control).queue_free()
		_lines.pop_front()


func _fade_log(dt: float) -> void:
	if _lines.is_empty():
		return
	var open := _box != null and _box.visible
	for ln in _lines:
		ln[1] = float(ln[1]) - dt
		(ln[0] as Control).modulate.a = 1.0 if open else clampf(float(ln[1]), 0.0, 1.0)


# --- 음성 채팅 ---------------------------------------------------------------------------

func set_mic(on: bool, quiet := false) -> void:
	var hud = main.hud
	if on and not (in_room() and voice_ok):
		hud.toast_msg("같이 놀기 방에서만 마이크를 켤 수 있어요" if not in_room() else "이 서버는 음성 채팅이 꺼져 있어요", 3.0)
		return
	if on and OS.get_name() == "Android" and not OS.get_granted_permissions().has("android.permission.RECORD_AUDIO"):
		OS.request_permission("android.permission.RECORD_AUDIO")
		hud.toast_msg("마이크 권한을 허용한 뒤 한 번 더 눌러 주세요", 4.0)
		return
	if on == mic:
		return
	mic = on
	if on:
		_mic_setup()
		_vbuf.clear()
		_vpos = 0.0
		_gate = 0.0
		_cap.clear_buffer()
		_mic_player.play()
		hud.toast_msg("마이크를 켰어요. 이어폰을 쓰면 소리가 울리지 않아요" + ("" if Save.mobile() else " (M으로 끄기)"), 4.0)
	else:
		if _mic_player != null:
			_mic_player.stop()
		if not quiet:
			hud.toast_msg("마이크를 껐어요", 2.0)
	_update_box()


# --- 마이크 · 스피커 설정 ------------------------------------------------------------------

var mic_test := false
var mic_level := 0.0  # 마이크 시험 중 들어오는 소리 크기 (0~1)


static func dev_name(n: String) -> String:
	if n == "" or n == "Default":
		return "기본 장치"
	return n.left(22) + ("…" if n.length() > 22 else "")


## 저장된 마이크 · 소리 나오는 곳 · 크기를 적용한다 (없어진 장치면 기본 장치).
func apply_audio() -> void:
	var want_in := str(Save.data.get("mic_dev", "Default"))
	AudioServer.input_device = want_in if want_in in AudioServer.get_input_device_list() else "Default"
	var want_out := str(Save.data.get("out_dev", "Default"))
	AudioServer.output_device = want_out if want_out in AudioServer.get_output_device_list() else "Default"
	if _mic_player != null:
		_mic_player.volume_db = _gain_db()
	for id in _voices:
		var p: AudioStreamPlayer3D = _voices[id][0]
		p.volume_db = _vol_db()
		p.max_db = 4.0 + maxf(0.0, _vol_db())
	for k in _far:
		(_far[k][0] as AudioStreamPlayer).volume_db = _vol_db() + _far_db(int(str(k).get_slice(":", 1)))


## A microphone is much quieter than a recording: the speakers get the most (1.15).
static func _far_db(ty: int) -> float:
	return float({2: 5.0, 3: 12.0, 4: 6.0}.get(ty, 2.0))


func _gain_db() -> float:
	return (int(Save.data.get("mic_gain", 50)) - 50) * 0.24


func _vol_db() -> float:
	var v := int(Save.data.get("voice_vol", 70))
	return -80.0 if v <= 0 else (v - 70) * 0.25


## 마이크 시험: 방에 없어도 마이크를 켜서 소리 크기만 보여 준다 (아무 데도 보내지 않는다).
func set_mic_test(on: bool) -> void:
	if on and OS.get_name() == "Android" and not OS.get_granted_permissions().has("android.permission.RECORD_AUDIO"):
		OS.request_permission("android.permission.RECORD_AUDIO")
		main.hud.page_note = "마이크 권한을 허용한 뒤 한 번 더 눌러 주세요"
		return
	mic_test = on
	mic_level = 0.0
	if on:
		_mic_setup()
		_cap.clear_buffer()
		if not _mic_player.playing:
			_mic_player.play()
	elif not mic and _mic_player != null:
		_mic_player.stop()


func _mic_setup() -> void:
	if _mic_player != null:
		return
	var bi := AudioServer.bus_count
	AudioServer.add_bus(bi)
	AudioServer.set_bus_name(bi, "VoiceMic")
	AudioServer.set_bus_mute(bi, true)  # 내 목소리가 내 스피커로 나오지 않게. 효과(잡기)는 그래도 돈다.
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 3400.0
	AudioServer.add_bus_effect(bi, lp)
	_cap = AudioEffectCapture.new()
	_cap.buffer_length = 0.5
	AudioServer.add_bus_effect(bi, _cap)
	_mic_player = AudioStreamPlayer.new()
	_mic_player.stream = AudioStreamMicrophone.new()
	_mic_player.bus = "VoiceMic"
	_mic_player.volume_db = _gain_db()
	add_child(_mic_player)


func _mic_step() -> void:
	if (not mic and not mic_test) or _cap == null:
		return
	var n := _cap.get_frames_available()
	if n <= 0:
		return
	var buf := _cap.get_buffer(n)
	if mic_test:
		var pk := 0.0
		for f in buf:
			pk = maxf(pk, absf(f.x))
		mic_level = maxf(pk, mic_level * 0.85)
	if not mic:
		return
	var ratio := AudioServer.get_mix_rate() / float(VOICE_RATE)
	while _vpos < buf.size():
		var f := buf[int(_vpos)]
		_vbuf.append((f.x + f.y) * 0.5)
		_vpos += ratio
	_vpos -= buf.size()
	while _vbuf.size() >= VOICE_FRAME:
		var fr := _vbuf.slice(0, VOICE_FRAME)
		_vbuf = _vbuf.slice(VOICE_FRAME)
		_voice_out(fr)


## 조용할 때는 보내지 않는다 (말이 끝나고 0.6초 뒤까지는 보낸다).
func _voice_out(fr: PackedFloat32Array) -> void:
	var e := 0.0
	for v in fr:
		e += v * v
	if sqrt(e / fr.size()) > 0.012:
		_gate = 0.6
	else:
		_gate -= float(VOICE_FRAME) / VOICE_RATE
	if _gate <= 0.0:
		return
	# 1 = to people nearby, 2 = over the radio, 3 = through the speakers of one zone (its number next)
	var cm: Comms = main.comms
	var pk := PackedByteArray([1])
	if main.tel.mic:
		# 내선 통화: 전화기 너머의 한 사람에게만
		pk = PackedByteArray([4, 0, 0, 0, 0])
		pk.encode_u32(1, main.tel.peer)
	elif cm != null and cm.pa_mic:
		pk = PackedByteArray([3, cm.pa_zone])
	elif cm != null and cm.rd_mic:
		pk = PackedByteArray([2])
	var hd := PackedByteArray([0, 0, 0])
	hd.encode_s16(0, _enc_pred)
	hd[2] = _enc_idx
	pk.append_array(hd)
	pk.append_array(_encode(fr))
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send(pk, WebSocketPeer.WRITE_MODE_BINARY)


func _encode(fr: PackedFloat32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(fr.size() / 2)
	var pred := _enc_pred
	var idx := _enc_idx
	var step: int = IMA_STEP[idx]
	for i in fr.size():
		var diff := clampi(int(fr[i] * 32767.0), -32768, 32767) - pred
		var code := 0
		if diff < 0:
			code = 8
			diff = -diff
		var dq := step >> 3
		if diff >= step:
			code |= 4
			diff -= step
			dq += step
		if diff >= (step >> 1):
			code |= 2
			diff -= step >> 1
			dq += step >> 1
		if diff >= (step >> 2):
			code |= 1
			dq += step >> 2
		pred = clampi(pred - dq if (code & 8) != 0 else pred + dq, -32768, 32767)
		idx = clampi(idx + int(IMA_IDX[code]), 0, 88)
		step = IMA_STEP[idx]
		if (i & 1) == 0:
			out[i >> 1] = code
		else:
			out[i >> 1] = out[i >> 1] | (code << 4)
	_enc_pred = pred
	_enc_idx = idx
	return out


func _voice_in(pk: PackedByteArray) -> void:
	if pk.size() < 10 or not (pk[0] in [1, 2, 3, 4]) or not bool(Save.data.get("voice_listen", true)):
		return
	var id := int(pk.decode_u32(1))
	if id == my_id or blocked.has(id) or not peers.has(id):
		return
	var ty := int(pk[0])
	var off := 5
	if ty == 3:
		off = 6
		if not main.comms.hears_pa(int(pk[5])) or not main.comms.in_ctrl(id):
			return
	elif ty == 2 and not main.comms.has_radio:
		return
	elif ty == 4 and (main.tel.st != "talk" or main.tel.peer != id):
		return
	var v: Array = _voices.get(id, []) if ty == 1 else _far_voice(id, ty)
	if v.is_empty():
		var p := AudioStreamPlayer3D.new()
		var g := AudioStreamGenerator.new()
		g.mix_rate = VOICE_RATE
		g.buffer_length = 0.6
		p.stream = g
		p.unit_size = 6.0
		p.volume_db = _vol_db()
		p.max_db = 4.0 + maxf(0.0, _vol_db())
		p.panning_strength = 0.6
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		main.add_child(p)
		if avatars.has(id):
			p.global_position = (avatars[id] as Node3D).global_position + Vector3(0, 0.5, 0)
		p.play()
		v = [p, p.get_stream_playback(), 0]
		_voices[id] = v
	v[2] = Time.get_ticks_msec()
	var pred := pk.decode_s16(off)
	var idx := clampi(pk[off + 2], 0, 88)
	var step: int = IMA_STEP[idx]
	var n := (pk.size() - off - 3) * 2
	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		var b := pk[off + 3 + (i >> 1)]
		var code := (b & 15) if (i & 1) == 0 else (b >> 4)
		var dq := step >> 3
		if (code & 4) != 0:
			dq += step
		if (code & 2) != 0:
			dq += step >> 1
		if (code & 1) != 0:
			dq += step >> 2
		pred = clampi(pred - dq if (code & 8) != 0 else pred + dq, -32768, 32767)
		idx = clampi(idx + int(IMA_IDX[code]), 0, 88)
		step = IMA_STEP[idx]
		var s := pred / 32768.0
		out[i] = Vector2(s, s)
	var pb: AudioStreamGeneratorPlayback = v[1]
	if pb.get_frames_available() >= n:
		pb.push_buffer(out)


func _drop_voice(id: int) -> void:
	var v: Array = _voices.get(id, [])
	if not v.is_empty():
		(v[0] as Node).queue_free()
	_voices.erase(id)
	for k in ["%d:2" % id, "%d:3" % id, "%d:4" % id]:
		if _far.has(k):
			(_far[k][0] as Node).queue_free()
			_far.erase(k)


## A voice over the radio (2) or the speakers (3): heard the same wherever you are, through its own
## sound (Comms makes the buses). A new call opens with the radio's hiss or the chime.
func _far_voice(id: int, ty: int) -> Array:
	var k := "%d:%d" % [id, ty]
	var v: Array = _far.get(k, [])
	if v.is_empty():
		var p := AudioStreamPlayer.new()
		var g := AudioStreamGenerator.new()
		g.mix_rate = VOICE_RATE
		g.buffer_length = 0.6
		p.stream = g
		p.bus = str({2: "Radio", 3: "PA", 4: "Tel"}[ty])
		p.volume_db = _vol_db() + _far_db(ty)
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		main.add_child(p)
		p.play()
		v = [p, p.get_stream_playback(), 0]
		_far[k] = v
	if ty == 2:
		main.comms.on_air(0.8)
	if ty != 4 and Time.get_ticks_msec() - int(v[2]) > 1200:
		Sfx.play("radio_open" if ty == 2 else "pa_in", -6.0 if ty == 2 else -10.0)
	return v


# --- 거울에 비치는 내 캐릭터 ---------------------------------------------------------------

## 내 눈(카메라)에는 보이지 않고 거울 · CCTV에만 보인다. 다른 사람이 보는 모습과 같다.
func _move_me(dt: float) -> void:
	if main.player == null:
		return
	var lk := look() if look() != "" else "cat"
	if Plush.is_staff(lk) and not Save.staff_has(lk):
		lk = "cat"
	if _me == null or lk != _me_look:
		if _me != null:
			_me.queue_free()
		_me_look = lk
		_me = Node3D.new()
		main.add_child(_me)
		var mi := MeshInstance3D.new()
		mi.name = "body"
		mi.mesh = Plush.avatar_mesh(lk)
		var bb := mi.mesh.get_aabb()
		mi.scale = Vector3.ONE * AV_SCALE
		mi.rotation.y = PI
		mi.position.y = -bb.position.y * AV_SCALE
		mi.layers = Mirror.LAYER_SELF
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_me.add_child(mi)
		_me.set_meta("y0", mi.position.y)
		var row := Node3D.new()
		row.name = "tags"
		row.position = Vector3(0, bb.size.y * AV_SCALE + 0.16, 0)
		_me.add_child(row)
		_me.set_meta("sig", "")
	_my_tags()
	var before := _me.global_position
	_me.global_position = (main.player as Node3D).global_position
	_me.rotation.y = float(main.yaw)
	var body: MeshInstance3D = _me.get_node("body")
	var y0 := float(_me.get_meta("y0"))
	var speed := Vector2(_me.global_position.x - before.x, _me.global_position.z - before.z).length() / maxf(dt, 0.001)
	var ph := float(_me.get_meta("ph", 0.0))
	if speed > 0.25 and speed < 20.0:
		ph += dt * 11.0
		body.position.y = y0 + absf(sin(ph)) * 0.06
		body.rotation.z = sin(ph) * 0.09
	else:
		body.position.y = lerpf(body.position.y, y0, 0.2)
		body.rotation.z = lerpf(body.rotation.z, 0.0, 0.2)
	_me.set_meta("ph", ph)


## 거울에 비치는 내 이름표: 같이 놀기에서 친구가 보는 것과 같다 ([운영자] [반장] 이름). 혼자일 때는
## 운영진 계정이면 [운영자]와 이름만. 거울 쪽 카메라가 뒷면을 보고 좌우를 뒤집으므로 글자가 바로 읽힌다.
func _my_tags() -> void:
	var row: Node3D = _me.get_node("tags")
	var adm := my_adm if in_room() else Save.is_admin()
	var tf := my_tf()
	var tc := int(Save.data.get("tag_col", 0))
	var lead := in_room() and leader == my_id
	var nm := str(Save.data.nick)
	var sig := "%s|%s|%d|%d|%s" % [adm, lead, tf, tc, nm]
	if sig != str(_me.get_meta("sig")):
		_me.set_meta("sig", sig)
		for c in row.get_children():
			c.queue_free()
		var parts: Array = []
		if adm:
			parts.append([tag_word(tf), font_of(tf % 16), color_of(tc)])
		if lead:
			parts.append(["[반장]", Mk.ui_b, LEADER_COL])
		if nm != "":
			parts.append([nm, Mk.ui_b, Color(1, 1, 1)])
		if not parts.is_empty():
			_tag_row(row, parts, Mirror.LAYER_SELF_TAG)
	row.global_basis = (main.cam as Camera3D).global_basis


func _input(e: InputEvent) -> void:
	if _box != null and _box.visible and e is InputEventKey and e.pressed and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
		_edit.unfocus()
		_show_box(false)
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	# 한글을 조합하는 동안의 키(ㅅ=T, ㅡ=M ...)가 단축키로 새지 않게
	if typing():
		return
	if not in_room() or main.hud.menu_open() or not (main.mode in ["walk", "machine"]):
		return
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var kc := (e as InputEventKey).physical_keycode
	if kc == KEY_T:
		toggle_box()
		get_viewport().set_input_as_handled()
	elif (kc == KEY_ENTER or kc == KEY_KP_ENTER) and main.mode == "walk" and chat_ok:
		toggle_box(true)
		get_viewport().set_input_as_handled()
	elif kc == KEY_M and voice_ok:
		set_mic(not mic)
		get_viewport().set_input_as_handled()
	elif _box != null and _box.visible and kc >= KEY_1 and kc < KEY_1 + EMOTES.size():
		emote(kc - KEY_1)
		get_viewport().set_input_as_handled()
