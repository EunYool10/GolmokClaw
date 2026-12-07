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
const TAG_FONTS := [["도트 굵게", "ui_b"], ["도트", "ui"], ["고딕 굵게", "font_b"], ["손글씨", "font_hand"], ["펜글씨", "font_pen"]]
const TAG_COLORS := [["빨강", Color("#ff5a4e")], ["주황", Color("#ff9b3d")], ["노랑", Color("#ffd84a")], ["초록", Color("#5fd068")],
	["하늘", Color("#55c3ff")], ["파랑", Color("#5b86ff")], ["보라", Color("#b583ff")], ["분홍", Color("#ff7ab8")], ["흰색", Color("#ffffff")]]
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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net="):
			url = a.substr(6)


## version.json의 "net" 칸으로 서버 주소를 바꿀 수 있다 (정해진 곳만).
func set_url(u: String) -> void:
	if u.begins_with("https://") and u.ends_with(".onrender.com"):
		url = u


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
	var f: Font = null
	match str(TAG_FONTS[clampi(i, 0, TAG_FONTS.size() - 1)][1]):
		"ui":
			f = Mk.ui
		"font_b":
			f = Mk.font_b
		"font_hand":
			f = Mk.font_hand
		"font_pen":
			f = Mk.font_pen
	return f if f != null else Mk.ui_b


static func color_of(i: int) -> Color:
	return TAG_COLORS[clampi(i, 0, TAG_COLORS.size() - 1)][1]


# --- 캐릭터 ------------------------------------------------------------------------

func look() -> String:
	return str(Save.data.get("look", ""))


static func look_name(id: String) -> String:
	if id == "dog":
		return "강아지"
	return str(Plush.by_id(id).name) if Plush.has_id(id) else "고르기"


## 뽑은 인형 중에서 고른다. 아직 인형이 없으면 고양이와 강아지 중에서 고른다.
func look_choices() -> Array:
	var out: Array = []
	for t in Plush.TYPES:
		if int(Save.data.owned.get(t.id, 0)) > 0 and Plush.avatar_ok(t):
			out.append(str(t.id))
	if out.is_empty():
		return ["cat", "dog"]
	var cur := look()
	if cur != "" and not out.has(cur):
		out.push_front(cur)
	return out


# --- 연결 --------------------------------------------------------------------------

func start(msg: Dictionary) -> void:
	if state != "off":
		return
	if look() == "":
		_after = msg
		main.hud.page_note = "처음이라 캐릭터를 먼저 골라요. 고양이나 강아지 중에서 고르고, 인형을 뽑으면 그 인형으로도 바꿀 수 있어요."
		main.hud.show_menu("tg_looks")
		return
	msg.a = look()
	msg.tf = int(Save.data.get("tag_font", 0))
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
	if _box != null:
		_box.visible = false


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
		if id == "dog" or Plush.has_id(id):
			Save.data["look"] = id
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
			hud.show_menu("together")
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
	if a.begins_with("tg_font") or a.begins_with("tg_col"):
		var key := "tag_font" if a.begins_with("tg_font") else "tag_col"
		var n := TAG_FONTS.size() if key == "tag_font" else TAG_COLORS.size()
		Save.data[key] = posmod(int(Save.data.get(key, 0)) + (-1 if a.ends_with("-") else 1), n)
		Save.save()
		Sfx.play("click")
		if in_room():
			_send_me()
		hud.show_menu("settings", "", a.trim_suffix("+").trim_suffix("-"))
		return
	match a:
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
			hud.show_menu("together")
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
	_send({"t": "me", "a": look(), "tf": int(Save.data.get("tag_font", 0)), "tc": int(Save.data.get("tag_col", 0))})


# --- 매 프레임 ----------------------------------------------------------------------

func _process(dt: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var rs := _ws.get_ready_state()
	if rs == WebSocketPeer.STATE_OPEN:
		if not _pending.is_empty():
			_send(_pending)
			_pending = {}
		while _ws != null and _ws.get_available_packet_count() > 0:
			var j: Variant = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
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
			peers[my_id] = {"n": str(Save.data.nick), "a": look(), "adm": my_adm, "tf": 0, "tc": 0, "pass": false, "col": int(d.get("col", 0))}
			for p in d.ps:
				if p is Dictionary:
					_peer(p)
			for k in (d.lk as Dictionary):
				locks[int(k)] = int(d.lk[k])
			hud.page_note = ""
			hud.toast_msg(("방을 만들었어요 (코드 %s). 내가 반장이에요" if leader == my_id else "방에 들어왔어요 (코드 %s)") % code, 5.0)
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
		"em":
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
	bub.position = Vector3(0, top + 0.32, 0)
	bub.visible = false
	a.add_child(bub)
	avatars[id] = a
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
		parts.append(["[운영자]", font_of(int(p.tf)), color_of(int(p.tc))])
	if id == leader:
		parts.append(["[반장]", Mk.ui_b, LEADER_COL])
	parts.append([str(p.n), Mk.ui_b, Color(1, 1, 1)])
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
		row.add_child(l)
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
		var bub: Label3D = a.get_node("bubble")
		if bub.visible:
			var left := float(bub.get_meta("left", 0.0)) - dt
			bub.set_meta("left", left)
			if left <= 0.0:
				bub.visible = false


func _bubble(id: int, t: String) -> void:
	if not avatars.has(id):
		return
	var bub: Label3D = (avatars[id] as Node3D).get_node("bubble")
	bub.text = t
	bub.visible = true
	bub.set_meta("left", 3.5)


# --- 짧은 인사 ----------------------------------------------------------------------

func emote(i: int) -> void:
	if not in_room():
		return
	_send({"t": "em", "i": i})
	main.hud.toast_msg("나: %s" % EMOTES[i], 2.0)
	if _box != null:
		_box.visible = false


func toggle_box() -> void:
	if not in_room():
		return
	if _box == null:
		_build_box()
	_box.visible = not _box.visible


func _build_box() -> void:
	_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.1, 0.88)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_box.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	for i in EMOTES.size():
		var b := Button.new()
		b.text = ("%d  %s" % [i + 1, EMOTES[i]]) if not Save.mobile() else EMOTES[i]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Mk.ui)
		b.add_theme_font_size_override("font_size", 22)
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(emote.bind(i))
		row.add_child(b)
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_bottom = -150
	_box.visible = false
	main.hud.add_child(_box)


func _unhandled_input(e: InputEvent) -> void:
	if not in_room() or main.hud.menu_open() or not (main.mode in ["walk", "machine"]):
		return
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var kc := (e as InputEventKey).physical_keycode
	if kc == KEY_T:
		toggle_box()
		get_viewport().set_input_as_handled()
	elif _box != null and _box.visible and kc >= KEY_1 and kc < KEY_1 + EMOTES.size():
		emote(kc - KEY_1)
		get_viewport().set_input_as_handled()
