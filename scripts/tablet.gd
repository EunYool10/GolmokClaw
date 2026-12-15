class_name Tablet
extends Pads
## 1.19.0: 운영진 태블릿. 운영진 계정이면 어디서든 G로 (휴대폰은 [태블릿]) 꺼내서 본다. 건물의 조명 · 에어컨 ·
## 환풍기 · 문 · 차단기, 뽑기 기계의 작동과 중지, CCTV, 무전기, 방송과 날씨를 여기서 다루고, 운영진 · 손님 · 친구가
## 어디에 있는지 지도로 보고 그 자리로 바로 간다. 켜 놓은 동안에도 가게는 멈추지 않는다.

const NAMES := ["지도 · 이동", "운영진", "손님", "뽑기 기계", "조명", "에어컨", "환풍기", "문 · 전기", "CCTV", "무전기", "방송 · 날씨"]
const INK2 := Color("#1b242c")
const MUTED := Color("#6d7780")
const LINE := Color("#dfe3e6")
const RED := Color("#b23a30")
const X0 := 458.0
const Y0 := 178.0
const X1 := 1310.0
## 지도: [이름, 길 지도의 층들, 보이는 범위 (x, z)]
const MAPS := [["1층 · 골목", ["f1", "st"], Rect2(-8.7, -5.3, 17.6, 15.4)], ["2층", ["f2"], Rect2(32.0, -8.2, 11.4, 11.0)],
	["3층", ["f3"], Rect2(70.6, -3.9, 22.8, 9.0)], ["지하", ["b1"], Rect2(-46.2, -7.6, 11.8, 9.8)],
	["3.5층", ["f35"], Rect2(86.9, -3.9, 6.5, 7.8)]]
const MAP_R := Rect2(458, 222, 560, 494)
## 바로 가는 곳: [이름, 지도, 서는 곳, 바라보는 방향]
const GO := [["매장", 0, Vector3(1.0, 0, 2.6), 0.0], ["직원 통로", 0, Vector3(-1.4, 0, -1.62), 1.57], ["내 방", 0, Vector3(1.5, 0, -2.0), 0.0],
	["화장실", 0, Vector3(-6.35, 0, -0.62), 1.57], ["골목", 0, Vector3(1.9, 0, 6.2), PI], ["골목 슈퍼", 0, Vector3(6.9, 0, 3.6), 0.0],
	["세탁소", 0, Vector3(-6.2, 0, 3.3), 0.0], ["포장마차", 0, Vector3(0.4, 0, 7.2), PI],
	["홀", 1, Vector3(41.3, 0, 0.2), 1.57], ["쉼터", 1, Vector3(39.4, 0, 0.5), 0.0], ["놀이방", 1, Vector3(40.0, 0, -4.6), 0.0], ["화장실", 1, Vector3(36.6, 0, -1.4), 1.57],
	["상황실", 2, Vector3(77.0, 0, 2.7), -0.5], ["홀", 2, Vector3(85.6, 0, 1.2), 0.0], ["서버실", 2, Vector3(89.15, 0, 1.9), 0.3],
	["3.5층", 4, Vector3(90.2, 2.3, 2.2), 0.6], ["화장실", 2, Vector3(75.2, 0, 2.7), 1.57],
	["창고", 3, Vector3(-38.9, 0, -0.4), 1.57], ["EPS실", 3, Vector3(-36.1, 0, 0.6), 0.0], ["화장실", 3, Vector3(-38.6, 0, -3.0), 0.0]]
const DOOR_NAME := {"staff": "직원 통로 문", "room": "내 방 문", "up": "2층으로 가는 문", "locker_door": "사물함 방 문", "eps": "EPS실 문", "dev": "창고 안쪽 문"}
static var _maps := {}

var _open := 0.0
var _pick := ""  # 고른 사람: "c:번호" 운영진 · 손님, "f:번호" 친구, "p" 지도의 빈 곳
var _spot := Vector3.ZERO
var _map_i := 0
var _mouse := Vector2.ZERO


func main() -> Node:
	return hud.get_parent()


func open(k: String) -> void:
	super(k)
	_open = 0.0
	_pick = ""
	var i := floor_of((main().player as Node3D).global_position)
	_map_i = maxi(0, i)
	_on_tab()


func close() -> void:
	super()
	_cams(false)
	if main().get("comms") != null:
		main().comms.tab_on(false)


func _on_tab() -> void:
	_cams(tab == 8)
	if main().get("comms") != null:
		main().comms.tab_on(visible)


func _cams(on: bool) -> void:
	var c: ControlRoom = _floors().ctrl if main().get("floors") != null else null
	if c != null:
		c.on_tablet(on)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	_down_t = maxf(0.0, _down_t - dt)
	_open = minf(1.0, _open + dt * 5.0)
	if _open < 1.0 or _down_t > 0.0 or tab in [0, 8, 9, 10] or fmod(_t, 0.25) < dt:
		queue_redraw()
	if _edit != null and _edit.visible and not (tab in [9, 10]):
		_edit.visible = false
		_edit.unfocus()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_mouse = (e as InputEventMouse).position
	super(e)


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e.is_pressed() or e is InputEventMouse or e is InputEventScreenTouch:
		return
	var key := (e as InputEventKey).physical_keycode if e is InputEventKey else KEY_NONE
	var used := true
	if _edit != null and _edit.visible and _edit.focused():
		if key == KEY_ESCAPE or e.is_action_pressed("menu") and not (e is InputEventKey):
			_edit.unfocus()
		else:
			used = false
	elif key == KEY_G and not e.is_echo():
		_press("close")
	elif key == KEY_TAB or key == KEY_PAGEDOWN or e.is_action_pressed("page_next"):
		_press("tab:%d" % posmod(tab + (-1 if key == KEY_TAB and (e as InputEventKey).shift_pressed else 1), NAMES.size()))
	elif key == KEY_PAGEUP or e.is_action_pressed("page_prev"):
		_press("tab:%d" % posmod(tab - 1, NAMES.size()))
	elif key >= KEY_1 and key <= KEY_9 and not e.is_echo():
		_press("tab:%d" % (key - KEY_1))
	elif key == KEY_T and _edit != null and _edit.visible and not e.is_echo():
		_edit.focus()
	elif tab == 8 and key in [KEY_A, KEY_D, KEY_W, KEY_S]:
		_press("cam:" + {KEY_A: "l", KEY_D: "r", KEY_W: "u", KEY_S: "d"}[key])
	elif e.is_action_pressed("ui_left", true):
		_step(Vector2.LEFT)
	elif e.is_action_pressed("ui_right", true):
		_step(Vector2.RIGHT)
	elif e.is_action_pressed("ui_up", true):
		_step(Vector2.UP)
	elif e.is_action_pressed("ui_down", true):
		_step(Vector2.DOWN)
	elif e.is_action_pressed("ui_accept") and _cur != "" and (not e.is_echo() or ":step:" in _cur):
		_press(_cur)
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


func _press(id: String) -> void:
	_down = id
	_down_t = 0.14
	var m := main()
	var cr := _crew()
	var cm: Comms = m.comms
	var p := id.split(":")
	if id != "map":
		_cur = id
	match p[0]:
		"close":
			Sfx.play("click")
			hud.act.emit("resume")
		"tab":
			tab = int(p[1])
			_pick = ""
			Sfx.play("click")
			_on_tab()
		"fl":
			_map_i = int(p[1])
			_pick = ""
			Sfx.play("click")
		"map":
			_map_tap()
		"who":
			_pick = id.substr(4)
			Sfx.play("tick", -3.0)
		"none":
			_pick = ""
			Sfx.play("click")
		"go":
			if tab == 2:  # 손님 화면의 내보내기
				_ops_press(id)
			else:
				var g: Array = GO[int(p[1])]
				m.warp(g[2], float(g[3]))
		"go2":
			Sfx.play("click")
			cr.guest_out(int(p[1]))
		"goto":
			_go_to_pick()
		"pcall", "pfollow", "pback", "paside":
			_tell(p[0])
		"mc":
			Sfx.play("click")
			if p[1] == "go":
				var i := int(p[2])
				var mn: Node3D = m.machines[i]
				m.warp(mn.global_transform * Vector3(0, 0, 1.35), mn.global_rotation.y)
			else:
				m.machine_off(int(p[1]), p[2] == "0")
		"lt":
			m.lamp_set(p[1] if p.size() < 4 else p[1] + ":" + p[2], p[p.size() - 1] == "1")
			Sfx.play("click")
		"door":
			_door(p[1], p[2] == "1")
		"doors":
			_floors().ctrl.doors_all(p[1] == "1")
		"br":
			var k := int(p[1])
			_floors().eps._flip(k, not bool(_floors().eps.on[k]))
		"alarm":
			_floors().eps.alarm_press(true)
		"cam":
			_cam(p[1], p[2] if p.size() > 2 else "")
		"rl":
			cm.rd_say(int(p[1]))
		"rg":
			cm.rd_guest_ask()
		"type":
			_send_words()
		"pz":
			cm.pa_zone = int(p[1])
			Sfx.play("click")
		"pl":
			Sfx.play("click")
			cm.pa_say(int(p[1]))
		"pastop":
			cm.pa_stop()
		"pv":
			Sfx.play("click")
			cm.set_pa_voice(posmod(cm.pa_voice() + 1, cm.pa_voices().size()))
		"wx":
			Sfx.play("click")
			m.set_weather(Wx.KINDS[int(p[1])])
		"real":
			Sfx.play("click")
			m.set_weather("")
		"ac", "v":
			_floors().hvac.press(id)
		_:
			_ops_press(id)
	if cr == null:
		_pick = ""
	queue_redraw()


func _submit(text: String) -> bool:
	if text.strip_edges() == "":
		return false
	return main().comms.pa_type(text) if tab == 10 else main().comms.rd_type(text)


# --- 그리기 ---------------------------------------------------------------------------------------------

func _draw() -> void:
	_hits.clear()
	var off := (1.0 - ease(_open, 0.25)) * 560.0
	_frame(Vector2(0, off))
	# 태블릿: 검은 유리 판, 얇은 금속 테두리, 앞 카메라
	_rr(Rect2(224, 70, 1152, 702), Color("#8f959b"), 38, 0, Color.BLACK, 26)
	_rr(Rect2(227, 73, 1146, 696), Color("#0f1113"), 36)
	draw_circle(Vector2(248, 421), 5.0, Color("#1d2430"))
	draw_circle(Vector2(248, 421), 2.2, Color("#34435c"))
	_screen()
	if not Save.mobile():
		var tip := "1~9 · Tab 화면 바꾸기    방향키 고르기    Enter 누르기    G 닫기"
		if tab == 8:
			tip = "A D W S 카메라 돌리기    " + tip
		elif tab in [9, 10]:
			tip = "T 글쓰기    " + tip
		_tx(Vector2(800, 800), tip, Mk.font_b, 16, Color("#a5a399"), 1)


func _screen() -> void:
	var m := main()
	draw_rect(SCR, Color("#fafaf8"))
	var x0 := SCR.position.x
	var y0 := SCR.position.y
	draw_rect(Rect2(SCR.position, Vector2(SCR.size.x, 46)), Color("#24384a"))
	_tx(Vector2(x0 + 20, y0 + 24), "운영진 태블릿", Mk.font_b, 20, Color("#eef3f6"))
	_tx(Vector2(X0, y0 + 24), NAMES[tab], Mk.font_b, 18, Color("#b9c6d0"))
	var fl2 := _floors()
	if fl2.eps != null and (bool(fl2.eps.alarm_btn) or bool(fl2.eps.alarm_valve)):
		_tx(Vector2(SCR.end.x - 200, y0 + 24), "화재 경보가 울리고 있어요", Mk.font_b, 17, Color("#ff9d92"), 2)
	var tm := Time.get_time_dict_from_system()
	_tx(Vector2(SCR.end.x - 118, y0 + 24), "%02d:%02d" % [tm.hour, tm.minute], Mk.font_b, 18, Color("#b9c6d0"), 2)
	var cb := Rect2(SCR.end.x - 102, y0 + 8, 88, 30)
	_rr(cb, Color("#3a5368") if _hover != "close" else Color("#4a6a84"), 5)
	_tx(cb.get_center(), "닫기", Mk.font_b, 16, Color.WHITE, 1)
	_hit("close", cb)
	draw_rect(Rect2(x0, y0 + 46, 168, SCR.size.y - 46), Color("#e9edf0"))
	for i in NAMES.size():
		var r := Rect2(x0, y0 + 50 + i * 50.5, 168, 48)
		var id := "tab:%d" % i
		if i == tab:
			draw_rect(r, Color.WHITE)
			draw_rect(Rect2(r.position, Vector2(5, 48)), BLUE)
		elif _hover == id:
			draw_rect(r, Color("#dfe6eb"))
		_tx(r.position + Vector2(22, 24), NAMES[i], Mk.font_b, 19, INK2 if i == tab else MUTED)
		_hit(id, r)
	if m.get("crew") == null:
		return
	match tab:
		0:
			_map_tab()
		1:
			_ops_staff(X0, Y0, INK2, MUTED)
		2:
			_ops_guests(X0, Y0, INK2, MUTED)
		3:
			_machines_tab()
		4:
			_lights_tab()
		5:
			_air_tab()
		6:
			_ops_fans(X0, Y0, INK2, MUTED)
		7:
			_doors_tab()
		8:
			_cam_tab()
		9:
			_radio_tab()
		10:
			_pa_tab()


## 켬 · 끔 한 쌍
func _pair_b(id: String, at: Vector2, on: bool, a := "켜기", b := "끄기", w := 62.0, live := true) -> void:
	_hb(id + ":1", Rect2(at.x, at.y - 17, w, 34), a, on, live, 16)
	_hb(id + ":0", Rect2(at.x + w + 5, at.y - 17, w, 34), b, not on, live, 16)


# --- 지도 ----------------------------------------------------------------------------------------------

func floor_of(p: Vector3) -> int:
	var cr := _crew()
	if cr == null:
		return 0
	return int({"f1": 0, "st": 0, "f2": 1, "f3": 2, "b1": 3, "f35": 4}.get(cr.region_of(p), 0))


## 개발자 방은 찾은 사람에게만 지도에 나온다
func _hidden(p: Vector3) -> bool:
	return _floors().in_dev_room(p) and not bool(Save.data.dev)


func _free_at(r: String, p: Vector3) -> bool:
	var G: Dictionary = _crew()._grids[r]
	var o: Vector2 = G.o
	var q := Vector2i(floori((p.x - o.x) / Crew.CELL), floori((p.z - o.y) / Crew.CELL))
	if q.x < 0 or q.y < 0 or q.x >= int(G.w) or q.y >= int(G.h):
		return false
	return not (G.g as AStarGrid2D).is_point_solid(q)


## 걸어 다닐 수 있는 바닥을 그대로 지도로 만든다 (길 찾기에 쓰는 격자를 부드럽게 다듬는다)
func _map_tex(i: int) -> ImageTexture:
	var key := "%d%s" % [i, "d" if bool(Save.data.dev) else ""]
	if _maps.has(key):
		return _maps[key]
	var cr := _crew()
	for r in MAPS[i][1]:
		if not cr._grids.has(r):
			cr._want(r)
			return null
	var R: Rect2 = MAPS[i][2]
	var w := ceili(R.size.x / Crew.CELL)
	var h := ceili(R.size.y / Crew.CELL)
	var im := Image.create(w, h, false, Image.FORMAT_L8)
	for y in h:
		for x in w:
			var p := Vector3(R.position.x + (x + 0.5) * Crew.CELL, 0, R.position.y + (y + 0.5) * Crew.CELL)
			var free := false
			for r in MAPS[i][1]:
				free = free or _free_at(r, p)
			if free and not _hidden(p):
				im.set_pixel(x, y, Color.WHITE)
	im.resize(w * 6, h * 6, Image.INTERPOLATE_CUBIC)
	var d := im.get_data()
	var out := PackedByteArray()
	out.resize(d.size() * 4)
	for k in d.size():
		var v := d[k]
		if v > 150:
			out[k * 4] = 255
			out[k * 4 + 1] = 255
			out[k * 4 + 2] = 255
			out[k * 4 + 3] = 255
		elif v > 45:
			out[k * 4] = 120
			out[k * 4 + 1] = 136
			out[k * 4 + 2] = 148
			out[k * 4 + 3] = 255
	_maps[key] = ImageTexture.create_from_image(Image.create_from_data(w * 6, h * 6, false, Image.FORMAT_RGBA8, out))
	return _maps[key]


func _map_k() -> float:
	var R: Rect2 = MAPS[_map_i][2]
	return minf(MAP_R.size.x / R.size.x, MAP_R.size.y / R.size.y)


func _to_map(p: Vector3) -> Vector2:
	var R: Rect2 = MAPS[_map_i][2]
	var k := _map_k()
	var o := MAP_R.position + (MAP_R.size - R.size * k) / 2.0
	return o + Vector2(p.x - R.position.x, p.z - R.position.y) * k


func _from_map(v: Vector2) -> Vector3:
	var R: Rect2 = MAPS[_map_i][2]
	var k := _map_k()
	var o := MAP_R.position + (MAP_R.size - R.size * k) / 2.0
	return Vector3((v.x - o.x) / k + R.position.x, Annex.LOFT if _map_i == 4 else 0.0, (v.y - o.y) / k + R.position.y)


func _map_tap() -> void:
	var v := _xf.affine_inverse() * _mouse
	var p := _from_map(v)
	var ok := false
	for r in MAPS[_map_i][1]:
		ok = ok or (_crew()._grids.has(r) and _free_at(r, p))
	if not ok or _hidden(p):
		_pick = ""
		return
	_spot = p
	_pick = "p"
	Sfx.play("tick", -3.0)


## 지금 있는 사람들: [id, 이름, 자리, 종류(staff · guest · friend), 하는 일]
func people() -> Array:
	var out: Array = []
	var cr := _crew()
	for k in cr.c.size():
		var n: Node3D = cr.c[k].n
		if str(cr.c[k].st) == "gone" or _hidden(n.position):
			continue
		out.append(["c:%d" % k, cr.nm(k), n.position, "guest" if k >= Crew.G0 else "staff", cr.doing_of(k), n.visible])
	var tg: Together = main().together
	if tg.in_room():
		for id in tg.members():
			if tg.avatars.has(id):
				var a: Node3D = tg.avatars[id]
				out.append(["f:%d" % int(id), tg.who(id), a.position, "friend", "같이 놀기 중", true])
	return out


func _map_tab() -> void:
	for i in MAPS.size():
		_hb("fl:%d" % i, Rect2(X0 + i * 84, Y0 - 6, 79, 36), MAPS[i][0], i == _map_i, true, 15)
	var me: Vector3 = (main().player as Node3D).global_position
	var mine := floor_of(me)
	var here_t := "내 위치  %s" % MAPS[mine][0]
	_tx(Vector2(X0 + 560, Y0 + 12), here_t, Mk.font_b, 15, MUTED, 2)
	draw_rect(MAP_R, Color("#e3e8ec"))
	var tex := _map_tex(_map_i)
	if tex == null:
		_tx(MAP_R.get_center(), "지도를 그리는 중이에요", Mk.font_b, 18, MUTED, 1)
	else:
		var R: Rect2 = MAPS[_map_i][2]
		draw_texture_rect(tex, Rect2(_to_map(Vector3(R.position.x, 0, R.position.y)), R.size * _map_k()), false)
	_hit("map", MAP_R)
	for g: Array in GO:
		if int(g[1]) == _map_i:
			# 벽 선 위에 겹쳐도 읽히게 흰 바탕을 깐다
			var gp := _to_map(g[2]) + Vector2(0, -16)
			var gw := Mk.font_b.get_string_size(str(g[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_rect(Rect2(gp - Vector2(gw / 2.0 + 3, 9), Vector2(gw + 6, 18)), Color(1, 1, 1, 0.82))
			_tx(gp, str(g[0]), Mk.font_b, 14, Color("#5f6c77"), 1)
	var all := people()
	for p: Array in all:
		if floor_of(p[2]) != _map_i or not bool(p[5]):
			continue
		var at := _to_map(p[2])
		var col: Color = {"staff": Color("#2867b8"), "guest": Color("#d2691e"), "friend": Color("#2f8f5b")}[p[3]]
		if _pick == str(p[0]):
			draw_arc(at, 13.0, 0, TAU, 32, col, 2.5, true)
		draw_circle(at, 8.0, Color.WHITE)
		draw_circle(at, 6.5, col)
		_tx(at + Vector2(0, 17), str(p[1]).replace("운영진 ", "").replace(" 손님", ""), Mk.font_b, 14, INK2, 1)
		_hit("who:" + str(p[0]), Rect2(at - Vector2(20, 14), Vector2(40, 40)))
	if mine == _map_i:
		var at2 := _to_map(me)
		var f := -Vector2(sin(main().yaw), cos(main().yaw))
		var s := Vector2(-f.y, f.x)
		draw_colored_polygon(PackedVector2Array([at2 + f * 14.0, at2 - f * 8.0 + s * 8.5, at2 - f * 4.0, at2 - f * 8.0 - s * 8.5]), Color("#d0342c"))
		_tx(at2 + Vector2(0, 20), "나", Mk.font_b, 14, Color("#d0342c"), 1)
	if _pick == "p":
		var at3 := _to_map(_spot)
		draw_line(at3 - Vector2(9, 0), at3 + Vector2(9, 0), Color("#d0342c"), 2.5)
		draw_line(at3 - Vector2(0, 9), at3 + Vector2(0, 9), Color("#d0342c"), 2.5)
	_map_side(all)


func _map_side(all: Array) -> void:
	var x := MAP_R.end.x + 20.0
	var w := X1 - x
	var y := Y0 + 12.0
	if _pick == "p":
		_tx(Vector2(x, y), "고른 곳", Mk.font_b, 21, INK2)
		_tx(Vector2(x, y + 28), str(MAPS[_map_i][0]), Mk.font_b, 16, MUTED)
		_hb("goto", Rect2(x, y + 56, w, 46), "여기로 순간이동", true, true, 18)
		_hb("none", Rect2(x, y + 110, w, 40), "취소", false, true, 16)
		return
	for p: Array in all:
		if str(p[0]) != _pick:
			continue
		_tx(Vector2(x, y), str(p[1]), Mk.font_b, 21, INK2)
		_tx(Vector2(x, y + 28), "%s%s" % [MAPS[floor_of(p[2])][0], "" if bool(p[5]) else " · 계단"], Mk.font_b, 16, MUTED)
		_tx(Vector2(x, y + 50), str(p[4]), Mk.font_b, 16, MUTED)
		_hb("goto", Rect2(x, y + 76, w, 46), "이 사람에게 가기", true, bool(p[5]), 18)
		var yy := y + 130.0
		if p[3] == "staff":
			for b in [["pcall", "여기로 부르기"], ["pfollow", "따라오게 하기"], ["pback", "하던 일로 돌려보내기"]]:
				_hb(b[0], Rect2(x, yy, w, 42), b[1], false, true, 17)
				yy += 50.0
		elif p[3] == "guest":
			var k := str(p[0]).substr(2)
			for b in [["gs:" + k, "운영진 보내기"], ["go2:" + k, "내보내기"]]:
				_hb(b[0], Rect2(x, yy, w, 42), b[1], false, true, 17)
				yy += 50.0
		_hb("none", Rect2(x, yy + 8, w, 38), "장소 목록 보기", false, true, 16)
		return
	_pick = ""
	_tx(Vector2(x, y), "바로 가기", Mk.font_b, 21, INK2)
	y += 40.0
	for i in GO.size():
		if int(GO[i][1]) != _map_i:
			continue
		draw_line(Vector2(x, y + 22), Vector2(X1, y + 22), LINE, 1.5)
		_tx(Vector2(x, y), str(GO[i][0]), Mk.font_b, 18, INK2)
		_hb("go:%d" % i, Rect2(X1 - 78, y - 16, 78, 33), "이동", false, true, 16)
		y += 44.0
	_tx(Vector2(x, 690), "지도를 누르면 그 자리로 갈 수 있어요.", Mk.font_b, 14, MUTED)
	_tx(Vector2(x, 709), "사람을 누르면 부를 수 있어요.", Mk.font_b, 14, MUTED)


func _picked() -> Array:
	for p: Array in people():
		if str(p[0]) == _pick:
			return p
	return []


func _go_to_pick() -> void:
	if _pick == "p":
		main().warp(_spot, main().yaw)
		return
	var p := _picked()
	if p.is_empty() or not bool(p[5]):
		return
	# 그 사람 바로 앞의 빈 곳으로, 마주 보고
	var cr := _crew()
	var at := Vector3(p[2].x, 0, p[2].z)
	var G := cr._grid(cr.region_of(at))
	var best := at
	for rr in [1.3, 1.0, 1.7]:
		for a in 12:
			var q := at + Vector3(sin(TAU * a / 12.0), 0, cos(TAU * a / 12.0)) * float(rr)
			if not cr._solid(G, q) and cr._clear(G, at, q):
				best = q
				break
		if best != at:
			break
	main().warp(best, atan2(best.x - at.x, best.z - at.z))


func _tell(what: String) -> void:
	var cr := _crew()
	var k := int(_pick.substr(2))
	if not _pick.begins_with("c:") or k >= Crew.G0:
		return
	Sfx.play("click")
	match what:
		"pcall":
			var s := cr.send((main().player as Node3D).global_position, k)
			hud.toast_msg("%s 불렀어요" % main()._josa(cr.nm(s)) if s >= 0 else "지금은 올 수 없어요", 3.0)
		"pfollow":
			cr.follow_me(k)
			hud.toast_msg("%s 따라와요" % main()._josa(cr.nm(k), "이", "가"), 3.0)
		"pback":
			if not cr.at_desk(k):
				cr.go_back(k)
			hud.toast_msg("%s 하던 일로 돌아가요" % main()._josa(cr.nm(k), "이", "가"), 3.0)


# --- 뽑기 기계 -------------------------------------------------------------------------------------------

func _machines_tab() -> void:
	var m := main()
	var ms: Array = m.machines
	var any_on := ms.any(func(a: Machine) -> bool: return not a.off)
	var any_off := ms.any(func(a: Machine) -> bool: return a.off)
	_tx(Vector2(X0, Y0 + 14), "뽑기 기계", Mk.font_b, 21, INK2)
	_tx(Vector2(X0 + 104, Y0 + 15), "중지한 기계는 코인을 넣을 수 없어요", Mk.font_b, 15, MUTED)
	_hb("mc:-1:1", Rect2(X1 - 216, Y0 - 4, 104, 36), "모두 작동", not any_off, true, 16)
	_hb("mc:-1:0", Rect2(X1 - 104, Y0 - 4, 104, 36), "모두 중지", not any_on, true, 16)
	for i in ms.size():
		var mc: Machine = ms[i]
		var y := Y0 + 84.0 + i * 84.0
		draw_line(Vector2(X0, y + 42), Vector2(X1, y + 42), LINE, 1.5)
		_tx(Vector2(X0, y - 12), "%d번" % int(mc.th.no), Mk.font_b, 22, INK2)
		_tx(Vector2(X0 + 62, y - 12), str(mc.th.title), Mk.font_b, 22, INK2)
		_tx(Vector2(X0 + 62, y + 14), "%s · %s" % [MAPS[floor_of(mc.global_position)][0].get_slice(" ", 0), m.machine_state(i)], Mk.font_b, 16, RED if mc.off else MUTED)
		_hb("mc:go:%d" % i, Rect2(X1 - 310, y - 20, 92, 40), "가 보기", false, true, 16)
		_hb("mc:%d:1" % i, Rect2(X1 - 198, y - 20, 96, 40), "작동", not mc.off, true, 17)
		_hb("mc:%d:0" % i, Rect2(X1 - 96, y - 20, 96, 40), "중지", mc.off, true, 17)
	if m.together.in_room():
		_tx(Vector2(X0, 706), "같이 노는 친구들의 기계에도 똑같이 적용돼요.", Mk.font_b, 15, MUTED)


# --- 조명 ----------------------------------------------------------------------------------------------

func _lights_tab() -> void:
	var rows: Array = main().lamp_list()
	_tx(Vector2(X0, Y0 + 14), "조명", Mk.font_b, 21, INK2)
	_tx(Vector2(X0 + 56, Y0 + 15), "%d곳 가운데 %d곳이 켜져 있어요" % [rows.size(), rows.filter(func(r: Array) -> bool: return bool(r[2]) and bool(r[3])).size()], Mk.font_b, 15, MUTED)
	_hb("lt:all:1", Rect2(X1 - 216, Y0 - 4, 104, 36), "모두 켜기", false, true, 16)
	_hb("lt:all:0", Rect2(X1 - 104, Y0 - 4, 104, 36), "모두 끄기", false, true, 16)
	var w := (X1 - X0 - 30.0) / 2.0
	var half := ceili(rows.size() / 2.0)
	for i in rows.size():
		var r: Array = rows[i]
		var x := X0 + floori(i / float(half)) * (w + 30.0)
		var y := Y0 + 72.0 + (i % half) * 52.0
		draw_line(Vector2(x, y + 26), Vector2(x + w, y + 26), LINE, 1.5)
		_tx(Vector2(x, y - (0.0 if bool(r[3]) else 8.0)), str(r[1]), Mk.font_b, 18, INK2)
		if not bool(r[3]):
			_tx(Vector2(x, y + 13), "차단기가 내려가 있어요", Mk.font_b, 13, RED)
		_pair_b("lt:" + str(r[0]), Vector2(x + w - 129, y), bool(r[2]))


# --- 에어컨 ---------------------------------------------------------------------------------------------

func _air_tab() -> void:
	var hv := _floors().hvac
	_tx(Vector2(X0, Y0 + 14), "에어컨", Mk.font_b, 21, INK2)
	_hb("ac:-1:on", Rect2(X1 - 216, Y0 - 4, 104, 36), "모두 켜기", false, true, 16)
	_hb("ac:-1:off", Rect2(X1 - 104, Y0 - 4, 104, 36), "모두 끄기", false, true, 16)
	for z in Hvac.ZN.size():
		var d: Dictionary = hv.info(z)
		var on := bool(d.on)
		var y := Y0 + 66.0 + z * 80.0
		_tx(Vector2(X0, y - 10), Hvac.ZN[z], Mk.font_b, 19, INK2)
		_tx(Vector2(X0, y + 15), "%.1f° · %d%%" % [snappedf(float(d.room), 0.5), roundi(float(d.hum))], Mk.font_b, 15, MUTED)
		if not bool(d.pw):
			_tx(Vector2(X0 + 132, y), "차단기가 내려가 있어요. 문 · 전기에서 올리면 다시 켤 수 있어요", Mk.font_b, 17, RED)
		else:
			_hb("ac:%d:toggle" % z, Rect2(X0 + 128, y - 22, 70, 44), "켜짐" if on else "꺼짐", on, true, 16)
			_hb("ac:%d:step:-1" % z, Rect2(X0 + 210, y - 22, 42, 44), "−", false, on, 24)
			_tx(Vector2(X0 + 280, y), "%d°" % int(d.set), Mk.font_b, 24, BLUE if on else MUTED, 1)
			_hb("ac:%d:step:1" % z, Rect2(X0 + 308, y - 22, 42, 44), "+", false, on, 24)
			for k in 4:
				_hb("ac:%d:mode:%d" % [z, k], Rect2(X0 + 364 + k * 62, y - 22, 58, 44), Floors.AC_MODES[k], int(d.mode) == k, on, 16)
				_hb("ac:%d:fan:%d" % [z, k], Rect2(X1 - 4 * 58 + k * 58, y - 22, 54, 44), Hvac.BLOW[k], int(d.fan) == k, on, 16)
		draw_line(Vector2(X0, y + 38), Vector2(X1, y + 38), LINE, 1.5)


# --- 문 · 전기 -------------------------------------------------------------------------------------------

func _door(id: String, want: bool) -> void:
	var fl2 := _floors()
	if fl2.is_open(id) == want:
		return
	if want:
		if id == "eps":
			fl2.eps_open(true)
		else:
			fl2.open_door(id)
		return
	if fl2.fire_open:
		Sfx.play("fail", -6.0)
		hud.toast_msg("화재 경보가 울리는 동안에는 문이 닫히지 않아요", 3.0)
	elif not fl2.door_clear(id, (main().player as Node3D).global_position):
		Sfx.play("fail", -6.0)
		hud.toast_msg("문 앞에 서 있어서 닫을 수 없어요", 3.0)
	else:
		fl2.close_door(id)


func _doors_tab() -> void:
	var fl2 := _floors()
	var w := 400.0
	_tx(Vector2(X0, Y0 + 14), "문", Mk.font_b, 21, INK2)
	_hb("doors:1", Rect2(X0 + w - 196, Y0 - 4, 94, 36), "모두 열기", false, true, 15)
	_hb("doors:0", Rect2(X0 + w - 96, Y0 - 4, 96, 36), "모두 닫기", false, true, 15)
	var y := Y0 + 70.0
	for id in DOOR_NAME:
		if not fl2.doors.has(id) or (id == "dev" and not bool(Save.data.dev)):
			continue
		draw_line(Vector2(X0, y + 26), Vector2(X0 + w, y + 26), LINE, 1.5)
		_tx(Vector2(X0, y), str(DOOR_NAME[id]), Mk.font_b, 18, INK2)
		_pair_b("door:" + id, Vector2(X0 + w - 129, y), fl2.is_open(id), "열림", "닫힘")
		y += 52.0
	var ring: bool = bool(fl2.eps.alarm_btn)
	y = maxf(y + 22.0, 600.0)
	_tx(Vector2(X0, y), "화재 경보", Mk.font_b, 21, INK2)
	_tx(Vector2(X0, y + 26), "울리면 모든 문이 열리고 스프링클러가 나와요", Mk.font_b, 14, MUTED)
	_hb("alarm", Rect2(X0 + w - 124, y - 18, 124, 40), "경보 끄기" if ring else "경보 울리기", ring, true, 16)
	var x := X0 + w + 34.0
	_tx(Vector2(x, Y0 + 14), "차단기", Mk.font_b, 21, INK2)
	_tx(Vector2(x + 76, Y0 + 15), "EPS실 분전반", Mk.font_b, 15, MUTED)
	for k in EpsRoom.CIRCUITS.size():
		var yy := Y0 + 60.0 + k * 45.0
		var up: bool = bool(fl2.eps.on[k])
		draw_line(Vector2(x, yy + 22), Vector2(X1, yy + 22), LINE, 1.5)
		_tx(Vector2(x, yy), EpsRoom.CIRCUITS[k], Mk.font_b, 17, INK2 if up else RED)
		_hb("br:%d" % k, Rect2(X1 - 96, yy - 16, 96, 33), "올라감" if up else "내려감", up, true, 15)


# --- CCTV ----------------------------------------------------------------------------------------------

func _cam(what: String, v: String) -> void:
	var c := _floors().ctrl
	if what == "sel":
		c.select(int(v))
	elif what in ["l", "r", "u", "d", "zoom", "home", "next", "prev"]:
		c.press(what)


func _cam_tab() -> void:
	var c := _floors().ctrl
	var big := Rect2(X0, Y0, 620, 349)
	draw_rect(big, Color("#0b0d0f"))
	if not _floors().eps.powered(7):
		_tx(big.get_center(), "영상 전원이 꺼져 있어요. 문 · 전기에서 7번 차단기를 올려 주세요", Mk.font_b, 17, Color("#c9d1d8"), 1)
	else:
		draw_texture_rect((c.feeds[c.sel].vp as SubViewport).get_texture(), big, false)
	var y := big.end.y + 44.0
	_tx(Vector2(X0, y), str(ControlRoom.CAMS[c.sel][0]), Mk.font_b, 22, INK2)
	_tx(Vector2(X0, y + 28), "%d번 카메라 · 전체 %d대" % [c.sel + 1, ControlRoom.CAMS.size()], Mk.font_b, 15, MUTED)
	var fixed := float(c.feeds[c.sel].range) <= 0.0
	var bx := X0 + 270.0
	for b in [["l", "왼쪽"], ["r", "오른쪽"], ["u", "위"], ["d", "아래"]]:
		_hb("cam:" + b[0], Rect2(bx, y - 20, 82, 44), b[1], false, not fixed, 16)
		bx += 88.0
	_hb("cam:zoom", Rect2(X0 + 270, y + 32, 126, 44), "확대  ×%d" % int(c.feeds[c.sel].zoom), false, true, 16)
	_hb("cam:home", Rect2(X0 + 402, y + 32, 126, 44), "처음 방향", false, true, 16)
	if fixed:
		_tx(Vector2(X0, y + 54), "방향이 고정된 카메라예요", Mk.font_b, 15, MUTED)
	_hb("cam:prev", Rect2(X0, y + 78, 110, 40), "이전", false, true, 16)
	_hb("cam:next", Rect2(X0 + 116, y + 78, 110, 40), "다음", false, true, 16)
	var x := big.end.x + 18.0
	for i in ControlRoom.CAMS.size():
		var r := Rect2(x, Y0 - 4 + i * 26.0, X1 - x, 25)
		var id := "cam:sel:%d" % i
		if i == c.sel:
			draw_rect(r, Color("#e3eefb"))
			draw_rect(Rect2(r.position, Vector2(4, r.size.y)), BLUE)
		elif _hover == id:
			draw_rect(r, Color("#eef1f3"))
		_tx(r.position + Vector2(14, 13), str(ControlRoom.CAMS[i][0]), Mk.font_b, 16, INK2 if i == c.sel else MUTED)
		_hit(id, r)


# --- 무전기 ---------------------------------------------------------------------------------------------

func _radio_tab() -> void:
	var cm: Comms = main().comms
	_tx(Vector2(X0, Y0 + 14), "무전기", Mk.font_b, 21, INK2)
	_tx(Vector2(X0 + 76, Y0 + 15), "무전기를 든 사람과 상황실에 들려요", Mk.font_b, 15, MUTED)
	var box := Rect2(X0, Y0 + 44, X1 - X0, 300)
	draw_rect(box, Color.WHITE)
	draw_rect(box, Color("#d5dbe0"), false, 1.5)
	var log: Array = cm.rd_log
	if log.is_empty():
		_tx(box.get_center(), "아직 주고받은 무전이 없어요", Mk.font_b, 17, MUTED, 1)
	for i in log.size():
		var e: Array = log[i]
		var y := box.position.y + 24.0 + i * 36.0
		var mine := str(e[0]) == ""
		_tx(Vector2(box.position.x + 16, y), "나" if mine else str(e[0]).left(14), Mk.font_b, 16, BLUE if mine else Color("#2f8f5b"))
		_tx(Vector2(box.position.x + 170, y), str(e[1]).left(46), Mk.font_b, 16, INK2)
	var bw := (X1 - X0 - 5 * 8.0) / 6.0
	for i in Comms.RD_LINES.size():
		_hb("rl:%d" % i, Rect2(X0 + i * (bw + 8), box.end.y + 18, bw, 42), Comms.RD_LINES[i] if i != 5 else "다시 연락할게요", false, true, 15)
	_tx(Vector2(X0, box.end.y + 88), "이름을 적으면 그 사람이 와요. 예: 여우 이리 와 줘", Mk.font_b, 15, MUTED)
	_hb("rg", Rect2(X1 - 250, box.end.y + 70, 250, 38), "손님이 안 비켜요", false, not _crew().guests_now().is_empty(), 15)
	var er := Rect2(X0, 662, X1 - X0 - 130, 48)
	_place_edit(er, false, "직접 적어서 무전하기")
	_hb("type", Rect2(X1 - 120, 662, 120, 48), "보내기", true, true, 18)


# --- 방송 · 날씨 ------------------------------------------------------------------------------------------

func _pa_tab() -> void:
	var m := main()
	var cm: Comms = m.comms
	var busy: bool = not cm.pa_now.is_empty()
	_tx(Vector2(X0, Y0 + 14), "방송", Mk.font_b, 21, INK2)
	_tx(Vector2(X0 + 56, Y0 + 15), ("방송하는 중: " + cm.pa_text()).left(26) if busy else "나갈 곳을 고르고 누르면 바로 나가요", Mk.font_b, 15, RED if busy else MUTED)
	_hb("pastop", Rect2(X1 - 110, Y0 - 4, 110, 36), "방송 멈춤", false, busy, 16)
	_hb("pv", Rect2(X1 - 372, Y0 - 4, 252, 36), "목소리: %s" % str(cm.pa_voices()[cm.pa_voice()][0]), false, cm.pa_voices().size() > 1, 15)
	var zw := (X1 - X0 - 6 * 6.0) / 7.0
	for i in Comms.ZONES.size():
		_hb("pz:%d" % i, Rect2(X0 + i * (zw + 6), Y0 + 46, zw, 38), Comms.ZONES[i], cm.pa_zone == i, true, 15)
	var lw := (X1 - X0 - 4 * 6.0) / 5.0
	for i in mini(10, Comms.PA_LINES.size()):
		_hb("pl:%d" % i, Rect2(X0 + (i % 5) * (lw + 6), Y0 + 96 + floori(i / 5.0) * 44, lw, 38), str(Comms.PA_LINES[i][0]), false, true, 15)
	_place_edit(Rect2(X0, Y0 + 188, X1 - X0 - 130, 44), false, "방송할 말을 직접 적기")
	_hb("type", Rect2(X1 - 120, Y0 + 188, 120, 44), "방송하기", true, true, 17)
	var f := _floors()
	var y := Y0 + 270.0
	draw_line(Vector2(X0, y - 18), Vector2(X1, y - 18), LINE, 1.5)
	_tx(Vector2(X0, y + 10), "날씨", Mk.font_b, 21, INK2)
	_tx(Vector2(X0 + 56, y + 11), "지금 골목은 %s" % Wx.title(f.weather), Mk.font_b, 15, MUTED)
	_hb("real", Rect2(X1 - 160, y - 8, 160, 36), "실제 날씨 따르기", f.wx_pick == "", true, 16)
	var ww := (X1 - X0 - 5 * 8.0) / 6.0
	var day: bool = f.phase == "day" or f.phase == "dawn"
	for i in Wx.KINDS.size():
		var r := Rect2(X0 + (i % 6) * (ww + 8), y + 42 + floori(i / 6.0) * 112, ww, 104)
		var id := "wx:%d" % i
		var on: bool = Wx.KINDS[i] == f.weather
		var bg := Color("#e3eefb") if on else (Color("#f0f2f3") if _hover == id else Color.WHITE)
		_rr(r, bg, 6, 2, Color("#e08a1e") if id == _cur else (BLUE if on else Color("#d5dbe0")))
		Wx.icon(self, r.position + Vector2(ww / 2.0, 40), 27.0, Wx.KINDS[i], day, bg)
		_tx(r.position + Vector2(ww / 2.0, 84), Wx.title(Wx.KINDS[i]), Mk.font_b, 16, BLUE if on else INK2, 1)
		_hit(id, r)
