class_name Tablet
extends Pads
## 1.19.0: 운영진 태블릿. 운영진 계정이면 어디서든 G로 (휴대폰은 [태블릿]) 꺼내서 본다. 건물의 조명 · 에어컨 ·
## 환풍기 · 문 · 차단기, 뽑기 기계의 작동과 중지, CCTV, 무전기, 방송과 날씨를 여기서 다루고, 운영진 · 손님 · 친구가
## 어디에 있는지 지도로 보고 그 자리로 바로 간다. 켜 놓은 동안에도 가게는 멈추지 않는다.

## 13~16은 골목 문화회관 부조종실 콘솔의 화면 (booth_desk.gd가 그린다)
const NAMES := ["지도 · 이동", "운영진", "손님", "뽑기 기계", "조명", "에어컨", "환풍기", "문 · 전기", "CCTV", "무전기", "방송 · 날씨", "화장실", "전기",
	"영상 스위처", "카메라", "조명", "음향 · 무대", "인터컴", "안내 데스크"]
const InfoUI := preload("res://scripts/info_ui.gd")
const BoothDesk := preload("res://scripts/booth_desk.gd")
## 1.22.0: 왼쪽 목록은 여섯 묶음이다. 묶음 안에 화면이 여럿이면 위 띠에서 고른다. [이름, 안에 든 것, 화면들]
const GROUPS := [["지도 · 이동", "누가 어디에 · 바로 가기", [0]], ["사람", "운영진 · 손님", [1, 2]], ["뽑기 기계", "켜고 끄기 · 가 보기", [3]],
	["건물", "조명 · 공기 · 문 · 전기", [4, 5, 6, 7, 11]], ["CCTV", "카메라 화면", [8]], ["무전 · 방송", "무전기 · 방송 · 날씨", [9, 10]]]
## 1.23.1: 3층 상황실 책상의 컴퓨터. 책상마다 태블릿 화면 가운데 맡은 것만 모니터에 띄운다 (누구나 쓴다).
## [책상 이름, 화면들]
const DESKS := {"bms": ["방재 · 전기 원격 제어", [7, 12]], "pa": ["방송 · 무전", [10, 9]], "guest": ["손님 관리", [2]],
	"staff": ["운영진 호출", [1]], "light": ["조명 관리", [4]], "air": ["냉난방 · 환기", [5, 6]], "wc": ["화장실 관리", [11]],
	"aud": ["부조종실 콘솔", [13, 14, 15, 16, 17]], "idesk": ["안내 데스크", [18]]}
## 책상에서 이름이 다른 화면 (방재 책상의 문 · 화재, 날씨가 빠진 방송)
const DESK_NAMES := {7: "문 · 화재", 10: "방송"}
## 태블릿의 화면 수. 12 "전기"는 책상에만 있다 (차단기 스위치 그림)
const TABLET_N := 12
## 책상 화면의 내용 칸 (왼쪽 목록 없이 화면 끝까지)
const DX0 := 292.0
const DX1 := 1308.0
const DY1 := 712.0
const D_GREEN := Color("#2f8f5b")
const D_AMBER := Color("#a87412")
## 카드의 사진으로 쓰는 CCTV (ControlRoom.CAMS 번호, -1이면 그림)
const AC_CAM := [1, 4, 10, 18, 16, 17]
const VENT_CAM := [1, 4, 10, 9]
const PA_CAM := [-1, 1, 4, 10, 3, 7, 18]
const DOOR_CAM := {"staff": 2, "room": -1, "up": 13, "locker_door": 5, "eps": 9, "dev": 12}
const LAMP_CAM := {"ceil": 1, "spot": 0, "hall": 2, "super": 18, "laundry": 16, "cart": 17, "street": 8, "f2": 4, "play": 5,
	"f3": 10, "b1": 3, "eps": 9, "dev": 12}
const INK2 := Color("#1b242c")
const MUTED := Color("#6d7780")
const LINE := Color("#dfe3e6")
const RED := Color("#b23a30")
const X0 := 458.0
const Y0 := 178.0
const X1 := 1310.0
## 지도: [이름, 길 지도의 층들, 보이는 범위 (x, z)]
const MAPS := [["1층 · 골목", ["f1", "st"], Rect2(-12.3, -5.3, 21.2, 16.9)], ["2층", ["f2"], Rect2(32.0, -8.7, 12.4, 11.5)],
	["3층", ["f3"], Rect2(70.6, -3.9, 22.8, 11.4)], ["지하", ["b1"], Rect2(-46.2, -7.6, 16.0, 11.6)],
	["3.5층", ["f35"], Rect2(86.9, -9.4, 45.6, 19.8)], ["문화회관", [], Rect2(141.5, -13.0, 46.5, 38.0)]]
## 1.24.4: 문화회관은 층이 여럿 섞여 (무대 · 로비 · 소강당) 찍은 도면 대신 방 틀을 그린다: [이름, x0, z0, x1, z1, 색]
const AUD_MAP := 5
const AUD_X := 160.0  # Aud.O.x
const AUD_ROOMS := [["로비", -10.0, 16.2, 26.9, 24.0, 0], ["대강당 객석", -10.0, -1.8, 10.0, 16.2, 1], ["대강당 무대", -10.0, -12.3, 10.0, -1.8, 2],
	["옆 복도", 10.0, -2.95, 12.9, 16.2, 0], ["서쪽 복도", -12.0, -12.3, -10.3, -3.0, 3], ["공연자 화장실", -17.5, -12.3, -12.12, -8.66, 3],
	["분장실", -17.5, -8.54, -12.12, -3.0, 3], ["동쪽 복도", 10.3, -12.3, 12.0, -3.0, 3], ["공연 준비실", 12.12, -12.3, 17.5, -7.46, 3],
	["탈의실", 12.12, -7.34, 17.5, -3.0, 3], ["소강당", 13.1, -0.2, 26.9, 14.0, 1], ["소강당 무대 뒤", 13.1, -1.7, 26.9, -0.2, 3],
	["준비실", 17.62, -8.0, 21.4, -1.82, 3], ["탈의실", 21.52, -8.0, 24.2, -1.82, 3], ["화장실", 24.32, -8.0, 26.9, -1.82, 3]]
const AUD_COL := [Color("#ebe6dc"), Color("#e2d2c8"), Color("#d6c3a5"), Color("#dfe4e8")]
const MAP_R := Rect2(458, 222, 560, 494)
## 바로 가는 곳: [이름, 지도, 서는 곳, 바라보는 방향]
const GO := [["매장", 0, Vector3(1.0, 0, 2.6), 0.0], ["엘리베이터", 0, Vector3(4.0, 0, 0.4), 0.0], ["직원 통로", 0, Vector3(-1.4, 0, -1.62), 1.57], ["내 방", 0, Vector3(1.5, 0, -2.0), 0.0],
	["화장실", 0, Vector3(-6.35, 0, -0.62), 1.57], ["골목", 0, Vector3(1.9, 0, 6.2), PI], ["골목 슈퍼", 0, Vector3(6.9, 0, 3.6), 0.0],
	["세탁소", 0, Vector3(-6.2, 0, 3.3), 0.0], ["포장마차", 0, Vector3(0.4, 0, 9.2), PI], ["문화회관", 0, Vector3(-5.55, 0, 10.3), PI], ["큰길", 0, Vector3(-11.0, 0, 7.4), PI / 2.0],
	["홀", 1, Vector3(41.3, 0, 0.2), 1.57], ["엘리베이터", 1, Vector3(41.7, 0, 1.68), -PI / 2.0], ["쉼터", 1, Vector3(39.4, 0, 0.5), 0.0], ["놀이방", 1, Vector3(40.0, 0, -4.6), 0.0], ["화장실", 1, Vector3(36.6, 0, -1.4), 1.57],
	["상황실", 2, Vector3(77.0, 0, 2.7), -0.5], ["홀", 2, Vector3(84.9, 0, 1.75), -0.3], ["서버실", 2, Vector3(89.2, 0, 0.7), 0.0], ["엘리베이터", 2, Vector3(89.9, 0, 2.1), PI],
	["3.5층", 4, Vector3(90.2, 2.3, 2.2), 0.6], ["엘리베이터", 4, Vector3(89.95, 2.3, 2.6), PI],
	["제1회의실", 4, Vector3(95.4, 2.3, -1.0), 0.0], ["제2회의실", 4, Vector3(102.95, 2.3, -1.4), 0.0], ["프로젝트실", 4, Vector3(101.3, 2.3, 4.0), PI], ["세미나실", 4, Vector3(106.7, 2.3, -1.0), 0.0], ["대회의실", 4, Vector3(107.0, 2.3, 3.7), PI], ["창고", 4, Vector3(127.6, 2.3, -1.0), 0.0], ["화장실", 2, Vector3(75.2, 0, 2.7), 1.57],
	["창고", 3, Vector3(-38.9, 0, -0.4), 1.57], ["엘리베이터", 3, Vector3(-41.1, 0, 1.3), PI], ["EPS실", 3, Vector3(-36.1, 0, 0.6), 0.0], ["화장실", 3, Vector3(-38.6, 0, -3.0), 0.0],
	["로비", 5, Vector3(160.0, 2.25, 22.6), 0.0], ["대강당 객석", 5, Vector3(160.0, 2.25, 15.6), 0.0], ["대강당 무대", 5, Vector3(160.0, 1.0, -6.0), PI],
	["분장실", 5, Vector3(146.8, 1.0, -5.5), PI / 2.0], ["서쪽 무대 뒤", 5, Vector3(149.15, 1.0, -6.0), 0.0], ["동쪽 무대 뒤", 5, Vector3(171.15, 1.0, -6.0), 0.0],
	["공연 준비실", 5, Vector3(173.3, 1.0, -8.55), -PI / 2.0], ["소강당", 5, Vector3(180.0, 2.25, 13.2), 0.0], ["소강당 무대", 5, Vector3(180.0, 0.95, 0.6), PI],
	["소강당 무대 뒤", 5, Vector3(177.0, 0.95, -0.95), -PI / 2.0],
	# 1.26.0: 넓힌 3.5층 (사진 g22–g25는 새 방과 달라 뺐다. 사진이 없으면 이름만 나온다)
	["탕비실", 4, Vector3(103.6, 2.3, 3.8), PI], ["회의실 3", 4, Vector3(117.8, 2.3, -1.0), 0.0], ["회의실 4", 4, Vector3(119.3, 2.3, -1.0), 0.0],
	["회의실 8", 4, Vector3(126.0, 2.3, -1.0), 0.0], ["회의실 5", 4, Vector3(116.3, 2.3, 3.6), PI], ["회의실 6", 4, Vector3(121.0, 2.3, 3.6), PI], ["회의실 7", 4, Vector3(124.8, 2.3, 3.6), PI]]
const DOOR_NAME := {"staff": "직원 통로 문", "room": "내 방 문", "up": "2층으로 가는 문", "locker_door": "사물함 방 문", "eps": "EPS실 문", "dev": "창고 안쪽 문"}
## 도면: 바닥에서 이 높이에서 잘라 위에서 내려다본 그림. 1m가 PX점, 벽은 높은 막이에서 그린다
const PX := 88.0


## 1.26.0: 넓힌 3.5층 도면은 1m에 64점 (그림이 너무 커지지 않게)
static func px_of(i: int) -> float:
	return 64.0 if i == 4 else PX
const CUT := 2.02
const WALL := Color("#4d5b67")
## 작은 자리 이름 (확대하면 보인다): [이름, 지도, 자리]
const SPOTS := [["계산대 쪽 의자", 0, Vector3(1.9, 0, 3.9)], ["도감 · 진열장", 0, Vector3(-4.1, 0, 2.6)], ["지하 계단", 0, Vector3(-3.3, 0, -2.0)], ["2층 계단", 0, Vector3(-2.6, 0, -3.2)],
	["골목 네컷", 1, Vector3(38.12, 0, -7.7)], ["경품 교환소", 1, Vector3(40.05, 0, -7.7)], ["펀치 머신", 1, Vector3(42.2, 0, -3.45)], ["박자 맞추기", 1, Vector3(42.2, 0, -4.85)], ["캡슐 뽑기", 1, Vector3(37.7, 0, -3.9)],
	["사물함 방", 1, Vector3(34.6, 0, -5.4)], ["영상 벽", 2, Vector3(80.0, 0, -2.6)], ["관제 콘솔", 2, Vector3(85.95, 0, -2.75)], ["방재 제어반", 2, Vector3(87.6, 0, -2.75)], ["서버 랙", 2, Vector3(91.0, 0, -1.6)], ["주 차단기", 3, Vector3(-36.1, 0, 1.2)]]
static var _maps := {}
static var _busy := {}

var _open := 0.0
var _pick := ""  # 고른 사람: "c:번호" 운영진 · 손님, "f:번호" 친구, "p" 지도의 빈 곳
var _spot := Vector3.ZERO
var _map_i := 0
var _mouse := Vector2.ZERO
var _zoom := 1.0
var _ctr := Vector2.ZERO  # 지도 가운데 (x, z)
var _grab := Vector2.INF  # 지도를 누르고 있는 자리
var _dragged := false
var _taken: Array = []  # 이번에 그린 이름표 자리 (겹치지 않게)
var _last := {}  # 묶음마다 마지막으로 본 화면
## 책상 컴퓨터로 열려 있으면 그 책상 (DESKS의 열쇠). 태블릿으로 볼 때의 화면은 따로 둔다
var desk := ""
var _tab_tb := 0


## 도면 위에 벽을 칠한다: 사람을 막는 높은 막이를 그대로 위에서 본 모양
class Walls:
	extends Control
	var polys: Array = []
	var veil := Color(1, 1, 1, 0.24)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), veil)
		for p: Array in polys:
			draw_colored_polygon(p[0], p[1])


func main() -> Node:
	return hud.get_parent()


func open(k: String) -> void:
	if k == "desk":
		if kind != "desk" and not DESKS.has(str(get_meta("was", ""))):
			_tab_tb = tab
		if not DESKS.has(desk):
			desk = "bms"
		tab = int(DESKS[desk][1][0])
		set_meta("was", desk)
	else:
		if DESKS.has(str(get_meta("was", ""))):
			tab = _tab_tb
		desk = ""
		set_meta("was", "")
	super(k)
	_open = 0.0
	_pick = ""
	var i := floor_of((main().player as Node3D).global_position)
	_map_i = maxi(0, i)
	_fit()
	_on_tab()


func close() -> void:
	super()
	_cams(false)
	set_meta("drag", "")
	set_meta("hold", "")
	if main().get("comms") != null:
		main().comms.tab_on(false)


func _group_of(t: int) -> int:
	for g in GROUPS.size():
		if t in GROUPS[g][2]:
			return g
	return 0


func _on_tab() -> void:
	if kind != "desk":
		_last[_group_of(tab)] = tab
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
	if _open < 1.0 or _down_t > 0.0 or tab in [0, 8, 9, 10] or kind == "desk" or fmod(_t, 0.25) < dt:
		queue_redraw()
	if kind == "desk" and desk == "aud":
		BoothDesk.tick(self)
	if _edit != null and _edit.visible and not (tab in [9, 10]):
		_edit.visible = false
		_edit.unfocus()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_mouse = (e as InputEventMouse).position
	if kind == "desk" and desk == "aud" and BoothDesk.input(self, e):
		accept_event()
		return
	if tab == 0 and _map_input(e):
		accept_event()
		return
	super(e)


## 지도 위에서: 휠로 확대, 끌면 움직이고, 끌지 않고 떼면 그 자리를 고른다
func _map_input(e: InputEvent) -> bool:
	var v := _xf.affine_inverse() * _mouse
	if e is InputEventMouseButton and e.pressed and MAP_R.has_point(v) and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_at(v, 1.18 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18)
		return true
	if _grab == Vector2.INF:
		return false
	if e is InputEventMouseMotion:
		if _dragged or v.distance_to(_grab) > 7.0:
			_dragged = true
			_ctr -= (v - _grab) / _map_k()
			_grab = v
			_keep()
			queue_redraw()
		return true
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		_grab = Vector2.INF
		if not _dragged:
			_map_tap()
		return true
	return false


func _fit() -> void:
	_zoom = 1.0
	_grab = Vector2.INF
	_ctr = (MAPS[_map_i][2] as Rect2).get_center()


## 화면의 v에 있는 자리를 그대로 두고 확대한다
func _zoom_at(v: Vector2, f: float) -> void:
	var a := _from_map(v)
	_zoom = clampf(_zoom * f, 1.0, 5.0)
	var b := _from_map(v)
	_ctr += Vector2(a.x - b.x, a.z - b.z)
	_keep()
	queue_redraw()


func _keep() -> void:
	var R: Rect2 = MAPS[_map_i][2]
	var half := MAP_R.size / _map_k() / 2.0
	for q in 2:
		if half[q] * 2.0 >= R.size[q]:
			_ctr[q] = R.get_center()[q]
		else:
			_ctr[q] = clampf(_ctr[q], R.position[q] + half[q], R.end[q] - half[q])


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
	elif kind == "desk" and desk == "aud" and BoothDesk.key_in(self, e, key):
		pass
	elif key == KEY_G and not e.is_echo() and kind != "desk":
		_press("close")
	elif key == KEY_TAB or key == KEY_PAGEDOWN or e.is_action_pressed("page_next"):
		_press("tab:%d" % _next_tab(-1 if key == KEY_TAB and (e as InputEventKey).shift_pressed else 1))
	elif key == KEY_PAGEUP or e.is_action_pressed("page_prev"):
		_press("tab:%d" % _next_tab(-1))
	elif kind == "desk" and key >= KEY_1 and key < KEY_1 + (DESKS[desk][1] as Array).size() and not e.is_echo():
		_press("tab:%d" % int(DESKS[desk][1][key - KEY_1]))
	elif kind != "desk" and key >= KEY_1 and key < KEY_1 + GROUPS.size() and not e.is_echo():
		_press("grp:%d" % (key - KEY_1))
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


## 다음 화면 (책상에서는 그 책상의 화면들 안에서만)
func _next_tab(d: int) -> int:
	if kind != "desk":
		return posmod(tab + d, TABLET_N)
	var ts: Array = DESKS[desk][1]
	return int(ts[posmod(ts.find(tab) + d, ts.size())])


func _press(id: String) -> void:
	_down = id
	_down_t = 0.14
	if kind == "desk" and desk == "idesk" and InfoUI.press(self, id):
		_cur = id
		return
	if kind == "desk" and desk == "aud" and BoothDesk.press(self, id):
		_cur = id
		return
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
		"grp":
			var gs: Array = GROUPS[int(p[1])][2]
			tab = int(_last.get(int(p[1]), gs[0]))
			_pick = ""
			Sfx.play("click")
			_on_tab()
		"fl":
			_map_i = int(p[1])
			_fit()
			_pick = ""
			Sfx.play("click")
		"map":
			_grab = _xf.affine_inverse() * _mouse
			_dragged = false
		"mz":
			if p[1] == "all":
				_fit()
			else:
				_zoom_at(MAP_R.get_center(), 1.5 if p[1] == "in" else 1.0 / 1.5)
			Sfx.play("tick", -5.0)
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
		"valve":
			_floors().eps.valve(true)
		"brup":
			var e2: EpsRoom = _floors().eps
			var nb := 0
			for k in e2.on.size():
				if not bool(e2.on[k]):
					e2._flip(k, true, true)
					nb += 1
			hud.toast_msg(("내려가 있던 차단기 %d개를 올렸어요" % nb) if nb > 0 else "차단기가 모두 올라가 있어요", 2.5)
		"wcr":
			Sfx.play("click")
			var i := int(p[1])
			_floors().wc.refill(i)
			hud.toast_msg(("%s 비품을 채웠어요" % _floors().wc.title(i)) if i >= 0 else "모든 화장실의 비품을 채웠어요", 2.5)
		"wcb":
			Sfx.play("click")
			_floors().wc.bell_off(int(p[1]))
		"wcs":
			Sfx.play("click")
			var i := int(p[1])
			var bells: Array = _floors().wc.rooms[i].bells
			m.tel.bell_come([i, maxi(0, bells.find(true))], i % 2 == 1)
			hud.toast_msg("%s에 운영진을 보냈어요" % _floors().wc.title(i), 3.0)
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
	if kind == "desk":
		_draw_desk()
		return
	var off := (1.0 - ease(_open, 0.25)) * 560.0
	_frame(Vector2(0, off))
	# 태블릿: 검은 유리 판, 얇은 금속 테두리, 앞 카메라
	_rr(Rect2(224, 70, 1152, 702), Color("#8f959b"), 38, 0, Color.BLACK, 26)
	_rr(Rect2(227, 73, 1146, 696), Color("#0f1113"), 36)
	draw_circle(Vector2(248, 421), 5.0, Color("#1d2430"))
	draw_circle(Vector2(248, 421), 2.2, Color("#34435c"))
	_screen()
	if not Save.mobile():
		var tip := "1~6 묶음 고르기    Tab 다음 화면    방향키 고르기    Enter 누르기    G 닫기"
		if tab == 8:
			tip = "A D W S 카메라 돌리기    " + tip
		elif tab in [9, 10]:
			tip = "T 글쓰기    " + tip
		_tx(Vector2(800, 800), tip, Mk.font_b, 16, Color("#a5a399"), 1)


## 1.23.1: 책상 컴퓨터. 운영 컴퓨터처럼 받침대에 선 모니터 안에 그 책상의 화면만
func _draw_desk() -> void:
	if desk == "idesk":
		InfoUI.draw(self)
		return
	if desk == "aud":
		BoothDesk.draw(self)
		return
	_frame()
	_rr(Rect2(252, 92, 1096, 660), Color("#16181a"), 18, 0, Color.BLACK, 24)
	draw_rect(Rect2(744, 752, 112, 46), Color("#1d2023"))
	_rr(Rect2(640, 790, 320, 22), Color("#26292c"), 8)
	_desk_screen()
	if not Save.mobile():
		var n := (DESKS[desk][1] as Array).size()
		_tx(Vector2(800, 832), ("T 글쓰기    " if tab in [9, 10] else "") + ("1 · 2 화면 바꾸기    " if n > 1 else "") + "방향키 고르기    Enter 누르기    Esc 닫기", Mk.font_b, 16, Color("#8b897f"), 1)


func _screen() -> void:
	var m := main()
	draw_rect(SCR, Color("#fafaf8"))
	var x0 := SCR.position.x
	var y0 := SCR.position.y
	draw_rect(Rect2(SCR.position, Vector2(SCR.size.x, 46)), Color("#24384a"))
	_tx(Vector2(x0 + 20, y0 + 24), "운영진 태블릿", Mk.font_b, 20, Color("#eef3f6"))
	var g := _group_of(tab)
	var gs: Array = GROUPS[g][2]
	if gs.size() == 1:
		_tx(Vector2(X0, y0 + 24), NAMES[tab], Mk.font_b, 18, Color("#b9c6d0"))
	else:
		# 묶음 안의 화면: 위 띠의 글자 단추
		var sx := X0 - 12.0
		for t: int in gs:
			var w := Mk.font_b.get_string_size(NAMES[t], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 28.0
			var r := Rect2(sx, y0 + 8, w, 30)
			var tid := "tab:%d" % t
			if t == tab:
				_rr(r, Color("#3a5368"), 5)
			elif _hover == tid:
				_rr(r, Color("#30475a"), 5)
			_tx(r.get_center(), NAMES[t], Mk.font_b, 17, Color.WHITE if t == tab else Color("#9fb0bd"), 1)
			_hit(tid, r)
			sx += w + 6.0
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
	for i in GROUPS.size():
		var r := Rect2(x0, y0 + 52 + i * 92.0, 168, 88)
		var id := "grp:%d" % i
		if i == g:
			draw_rect(r, Color.WHITE)
			draw_rect(Rect2(r.position, Vector2(5, 88)), BLUE)
		elif _hover == id:
			draw_rect(r, Color("#dfe6eb"))
		_tx(r.position + Vector2(22, 34), GROUPS[i][0], Mk.font_b, 20, INK2 if i == g else Color("#4a545c"))
		_tx(r.position + Vector2(22, 62), GROUPS[i][1], Mk.font_b, 13, MUTED)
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
		11:
			_wc_tab()


# --- 상황실 책상 화면 (1.23.1 대개편) ----------------------------------------------------------------------
## 왼쪽 목록 없이 화면을 다 쓴다. 화면이 둘이면 제목 밑의 큰 칸 두 개로 고르고, 곳마다 카메라 사진을 붙인
## 카드 하나에 지금 상태와 단추 한두 개만 둔다.

func _desk_screen() -> void:
	var x0 := SCR.position.x
	var y0 := SCR.position.y
	draw_rect(SCR, Color("#f3f4f5"))
	draw_rect(Rect2(SCR.position, Vector2(SCR.size.x, 46)), Color("#24384a"))
	_tx(Vector2(x0 + 20, y0 + 24), str(DESKS[desk][0]), Mk.font_b, 21, Color("#eef3f6"))
	var fl2 := _floors()
	if fl2.eps != null and (bool(fl2.eps.alarm_btn) or bool(fl2.eps.alarm_valve)):
		_tx(Vector2(SCR.end.x - 200, y0 + 24), "화재 경보가 울리고 있어요", Mk.font_b, 17, Color("#ff9d92"), 2)
	var tm := Time.get_time_dict_from_system()
	_tx(Vector2(SCR.end.x - 118, y0 + 24), "%02d:%02d" % [tm.hour, tm.minute], Mk.font_b, 18, Color("#b9c6d0"), 2)
	var cb := Rect2(SCR.end.x - 102, y0 + 8, 88, 30)
	_rr(cb, Color("#3a5368") if _hover != "close" else Color("#4a6a84"), 5)
	_tx(cb.get_center(), "닫기", Mk.font_b, 16, Color.WHITE, 1)
	_hit("close", cb)
	var ds: Array = DESKS[desk][1]
	var top := y0 + 70.0
	if ds.size() > 1:
		draw_rect(Rect2(x0, y0 + 46, SCR.size.x, 56), Color("#e3e8ec"))
		for i in ds.size():
			var t: int = ds[i]
			var r := Rect2(x0 + 24 + i * 222, y0 + 52, 214, 50)
			var tid := "tab:%d" % t
			if t == tab:
				draw_rect(r, Color("#f3f4f5"))
				draw_rect(Rect2(r.position.x, r.end.y - 4, r.size.x, 4), BLUE)
			elif _hover == tid:
				draw_rect(r, Color("#edf1f4"))
			_tx(r.get_center() + Vector2(0, -1), str(DESK_NAMES.get(t, NAMES[t])), Mk.font_b, 20, INK2 if t == tab else MUTED, 1)
			_tx(Vector2(r.end.x - 12, r.get_center().y), str(i + 1), Mk.font_b, 13, MUTED, 2)
			if tid == _cur:
				draw_rect(r.grow(-1.5), Color("#e08a1e"), false, 3.0)
			_hit(tid, r)
		top = y0 + 122.0
	if main().get("crew") == null:
		return
	match tab:
		1:
			_d_staff(top)
		2:
			_d_guests(top)
		4:
			_d_lights(top)
		5:
			_d_air(top)
		6:
			_d_vents(top)
		7:
			_d_doors(top)
		9:
			_d_radio(top)
		10:
			_d_pa(top)
		11:
			_d_wc(top)
		12:
			_d_power(top)


## 카드 바탕. id가 있으면 카드 전체가 단추다 (방향키로 고르면 주황 테두리)
func _dcard(r: Rect2, id := "", on := false) -> void:
	var bg := Color.WHITE
	if id != "" and _is_down(id):
		bg = Color("#e4ebf1")
	elif id != "" and _hover == id:
		bg = Color("#f0f4f7")
	var pick := id != "" and id == _cur
	_rr(r, bg, 6, 3 if pick or on else 1, Color("#e08a1e") if pick else (BLUE if on else Color("#d3d9de")))
	if id != "":
		_hit(id, r)


## 카메라 사진 (가운데를 잘라 비율을 지킨다). 카메라가 없거나 영상 전원이 꺼졌으면 회색 판에 그림
func _pic(r: Rect2, cam: int, icon := "", dark := false) -> void:
	var fl2 := _floors()
	var c: ControlRoom = fl2.ctrl
	var live: bool = fl2.eps == null or fl2.eps.powered(7)
	if cam >= 0 and c != null and cam < c.feeds.size() and live:
		var tex: Texture2D = (c.feeds[cam].vp as SubViewport).get_texture()
		var ts := tex.get_size()
		var src := Rect2(Vector2.ZERO, ts)
		var want := r.size.x / r.size.y
		if ts.x / ts.y > want:
			src.size.x = ts.y * want
			src.position.x = (ts.x - src.size.x) / 2.0
		else:
			src.size.y = ts.x / want
			src.position.y = (ts.y - src.size.y) / 2.0
		draw_texture_rect_region(tex, r, src)
	else:
		draw_rect(r, Color("#dde3e7"))
		_icon(r.get_center() + Vector2(0, -6 if cam >= 0 else 0), minf(r.size.x, r.size.y) * 0.3, "cam" if cam >= 0 else icon)
		if cam >= 0:
			_tx(Vector2(r.get_center().x, r.end.y - 14), "영상 전원 꺼짐", Mk.font_b, 13, MUTED, 1)
	if dark:
		draw_rect(r, Color(0.03, 0.04, 0.05, 0.55))
	draw_rect(r, Color("#b9c1c7"), false, 1.0)


## 작은 그림: cam 카메라, room 침대 (내 방), wc 화장실, bldg 건물 전체
func _icon(c: Vector2, s: float, what: String) -> void:
	var col := Color("#8a959e")
	match what:
		"room":
			draw_rect(Rect2(c.x - s, c.y, s * 2.0, s * 0.36), col)
			draw_rect(Rect2(c.x - s, c.y - s * 0.6, s * 0.2, s * 1.2), col)
			draw_rect(Rect2(c.x + s * 0.86, c.y - s * 0.1, s * 0.14, s * 0.7), col)
			_rr(Rect2(c.x - s * 0.72, c.y - s * 0.3, s * 0.52, s * 0.26), col, s * 0.08)
			draw_rect(Rect2(c.x - s * 0.12, c.y - s * 0.24, s * 0.98, s * 0.24), col)
		"wc":
			for j in 2:
				var hx := c.x + (-0.5 + j) * s
				draw_circle(Vector2(hx, c.y - s * 0.62), s * 0.2, col)
				if j == 0:
					draw_rect(Rect2(hx - s * 0.24, c.y - s * 0.34, s * 0.48, s * 0.62), col)
					draw_rect(Rect2(hx - s * 0.2, c.y + s * 0.28, s * 0.16, s * 0.6), col)
					draw_rect(Rect2(hx + s * 0.04, c.y + s * 0.28, s * 0.16, s * 0.6), col)
				else:
					draw_colored_polygon(PackedVector2Array([Vector2(hx - s * 0.12, c.y - s * 0.34), Vector2(hx + s * 0.12, c.y - s * 0.34),
						Vector2(hx + s * 0.36, c.y + s * 0.34), Vector2(hx - s * 0.36, c.y + s * 0.34)]), col)
					draw_rect(Rect2(hx - s * 0.18, c.y + s * 0.34, s * 0.12, s * 0.54), col)
					draw_rect(Rect2(hx + s * 0.06, c.y + s * 0.34, s * 0.12, s * 0.54), col)
			draw_line(Vector2(c.x, c.y - s * 0.9), Vector2(c.x, c.y + s * 0.9), col, 2.0)
		"bldg":
			draw_rect(Rect2(c.x - s * 0.62, c.y - s * 0.95, s * 1.24, s * 1.9), col)
			for a in 3:
				for b in 4:
					draw_rect(Rect2(c.x - s * 0.44 + a * s * 0.32, c.y - s * 0.78 + b * s * 0.36, s * 0.22, s * 0.2), Color("#dde3e7"))
			draw_rect(Rect2(c.x - s * 0.14, c.y + s * 0.62, s * 0.28, s * 0.33), Color("#dde3e7"))
		_:
			draw_rect(Rect2(c.x - s * 0.8, c.y - s * 0.4, s * 1.2, s * 0.8), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.4, -s * 0.14), c + Vector2(s * 0.9, -s * 0.4),
				c + Vector2(s * 0.9, s * 0.4), c + Vector2(s * 0.4, s * 0.14)]), col)


## 글이 칸보다 길면 뒤를 줄인다
func _clip(s: String, px: int, w: float) -> String:
	if Mk.font_b.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= w:
		return s
	var t := s
	while t.length() > 1 and Mk.font_b.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		t = t.left(t.length() - 1)
	return t + "…"


## 제목 줄: 큰 제목, 옆에 한 줄 설명
func _d_head(top: float, title: String, note: String, warn := false) -> void:
	var w := _tx(Vector2(DX0, top + 14), title, Mk.font_b, 22, INK2)
	_tx(Vector2(DX0 + w + 16, top + 15), note, Mk.font_b, 16, RED if warn else MUTED)


# 화장실 ---------------------------------------------------------------------------------------------------

func _d_wc(top: float) -> void:
	var wc: Restroom = _floors().wc
	if wc == null or wc.rooms.is_empty():
		return
	var n := wc.rooms.size()
	var free := 0
	var bells := 0
	var lows := 0
	for i in n:
		free += wc.vacant(i)
		bells += 1 if int(wc.rooms[i].bell) >= 0 else 0
		lows += 1 if wc.low(i) else 0
	var note := "빈 칸 %d개" % free
	if bells > 0:
		note += " · 비상벨 %d곳" % bells
	if lows > 0:
		note += " · 비품 모자람 %d곳" % lows
	_d_head(top, "화장실 %d곳" % n, note, bells > 0)
	_hb("wf:-1:-1", Rect2(DX1 - 340, top - 4, 166, 38), "환풍기 모두 자동", false, true, 16)
	_hb("wcr:-1", Rect2(DX1 - 166, top - 4, 166, 38), "비품 모두 채우기", false, true, 16)
	var cw := (DX1 - DX0 - 3 * 14.0) / 4.0
	var y1 := top + 50.0
	var ch := (DY1 - y1 - 14.0) / 2.0
	for i in n:
		_wc_card(Rect2(DX0 + floori(i / 2.0) * (cw + 14.0), y1 + (i % 2) * (ch + 14.0), cw, ch), i)


func _wc_card(r: Rect2, i: int) -> void:
	var wc: Restroom = _floors().wc
	var R: Dictionary = wc.rooms[i]
	var ring := int(R.bell) >= 0
	if ring:
		_rr(r, Color("#fbe1dd") if wc.bell_on() else Color("#fdf0ee"), 6, 2, RED)
	else:
		_dcard(r)
	var x := r.position.x + 14.0
	var w := r.size.x - 28.0
	var y := r.position.y
	_tx(Vector2(x, y + 22), "%s %s" % [Restroom.FLOORS[floori(i / 2.0)], Restroom.KIND[i % 2]], Mk.font_b, 20, INK2)
	var v := wc.vacant(i)
	var nst := (R.stalls as Array).size()
	var st := "비상벨 " + wc.bell_word(i) if ring else (("빈 칸 %d / %d" % [v, nst]) if v > 0 else "모두 사용 중")
	_tx(Vector2(x + w, y + 22), st, Mk.font_b, 16, RED if ring else (D_GREEN if v > 0 else D_AMBER), 2)
	_stalls(Rect2(x, y + 42, w, 74), i)
	var bw := (w - 2 * 10.0) / 3.0
	for q in 3:
		var val := int(R[["paper", "soap", "towel"][q]])
		var vc := D_GREEN if val >= 50 else (D_AMBER if val >= 20 else RED)
		var bx := x + q * (bw + 10.0)
		_tx(Vector2(bx, y + 132), ["휴지", "비누", "타월"][q], Mk.font_b, 14, MUTED)
		_tx(Vector2(bx + bw, y + 132), "%d%%" % val, Mk.font_b, 14, vc, 2)
		draw_rect(Rect2(bx, y + 144, bw, 6), Color("#e3e7ea"))
		draw_rect(Rect2(bx, y + 144, bw * clampf(val / 100.0, 0.0, 1.0), 6), vc)
	var a := wc.air(i)
	_tx(Vector2(x, y + 170), "공기 " + a, Mk.font_b, 15, D_GREEN if a == "좋음" else (D_AMBER if a == "보통" else RED))
	_tx(Vector2(x + w, y + 170), "환풍기 " + ("도는 중" if wc.fan(i) > 0 else "멈춤"), Mk.font_b, 15, MUTED, 2)
	var by := r.end.y - 50.0
	if ring:
		_hb("wcb:%d" % i, Rect2(x, by, 84, 40), "벨 끄기", false, true, 15)
		_hb("wcs:%d" % i, Rect2(x + 90, by, w - 90, 40), "운영진 보내기", true, true, 15)
	else:
		var full := int(R.paper) >= 100 and int(R.soap) >= 100 and int(R.towel) >= 100
		_hb("wcr:%d" % i, Rect2(x, by, w - 106, 40), "비품 가득" if full else "비품 채우기", false, not full, 15)
		var md := int(R.mode)
		_hb("wf:%d:%d" % [i, posmod(md + 2, 4) - 1], Rect2(x + w - 100, by, 100, 40), "환풍기 " + FAN4[md + 1], false, true, 14)


## 칸 그림: 빈 칸은 초록, 쓰는 칸은 문 위로 사람 머리, 비상벨이 울리는 칸은 빨강
func _stalls(r: Rect2, i: int) -> void:
	var wc: Restroom = _floors().wc
	var R: Dictionary = wc.rooms[i]
	var st: Array = R.stalls
	var bl: Array = R.bells
	var n := maxi(1, st.size())
	draw_rect(r, Color("#eef1f3"))
	var gap := 7.0
	var w := (r.size.x - gap * (n + 1)) / n
	for j in st.size():
		var d := Rect2(r.position.x + gap + j * (w + gap), r.position.y + 7, w, r.size.y - 14)
		var who := str(st[j].who) != ""
		var bell := j < bl.size() and bool(bl[j])
		var col := Color("#d3eadb") if not who else Color("#d9dee2")
		if bell:
			col = Color("#e8665b") if wc.bell_on() else Color("#f2b1aa")
		draw_rect(d, col)
		draw_rect(d, Color("#9aa5ae"), false, 1.0)
		if who:
			var hc := Vector2(d.get_center().x, d.position.y + d.size.y * 0.22)
			var hr := minf(w, d.size.y) * 0.12
			draw_circle(hc, hr, Color("#59646d"))
			_rr(Rect2(hc.x - hr * 1.6, hc.y + hr * 1.25, hr * 3.2, hr * 1.7), Color("#59646d"), hr * 0.8)
		else:
			draw_rect(Rect2(d.end.x - 9, d.get_center().y - 8, 4, 12), Color("#7fa58d"))
		var lab := "비상벨" if bell else ("사용 중" if who else "빈 칸")
		_tx(Vector2(d.get_center().x, d.end.y - 11), lab, Mk.font_b, 13, Color.WHITE if bell else (INK2 if who else D_GREEN), 1)


# 손님 · 운영진 ---------------------------------------------------------------------------------------------

func _d_guests(top: float) -> void:
	var cr := _crew()
	var gs: Array = cr.guests_now()
	_d_head(top, "지금 온 손님", ("%d명" % gs.size()) if gs.size() > 0 else "없어요")
	_hb("gw", Rect2(DX1 - 150, top - 4, 150, 38), "경고 방송", false, not gs.is_empty(), 16)
	var cw := (DX1 - DX0 - 14.0) / 2.0
	var y := top + 50.0
	if gs.is_empty():
		var er := Rect2(DX0, y, DX1 - DX0, 96)
		_dcard(er)
		_tx(er.get_center() + Vector2(0, -13), "가게에 손님이 없어요", Mk.font_b, 19, MUTED, 1)
		_tx(er.get_center() + Vector2(0, 15), "1층에는 가끔, 2층에는 늘 두세 명이 와요", Mk.font_b, 15, MUTED, 1)
		y += 110.0
	for i in gs.size():
		var g: Array = gs[i]
		var r := Rect2(DX0 + (i % 2) * (cw + 14.0), y + floori(i / 2.0) * 112.0, cw, 100)
		_dcard(r)
		_face(Rect2(r.position + Vector2(10, 10), Vector2(72, 80)), str(Plush.GUESTS[int(g[0]) - Crew.G0].id))
		var tx := r.position.x + 96.0
		_tx(Vector2(tx, r.position.y + 24), str(g[1]), Mk.font_b, 19, INK2)
		_tx(Vector2(r.end.x - 12, r.position.y + 24), ("%d번 기계 · %s" % [int(g[2]), str(g[3])]) if int(g[2]) > 0 else str(g[3]), Mk.font_b, 15, MUTED, 2)
		var live := str(g[3]) != "나가는 중"
		var bw := (r.end.x - 10.0 - tx - 12.0) / 3.0
		var by := r.end.y - 50.0
		_hb("gs:%d" % int(g[0]), Rect2(tx, by, bw, 40), "운영진 보내기", false, live, 15)
		_hb("go:%d" % int(g[0]), Rect2(tx + bw + 6.0, by, bw, 40), "내보내기", false, live, 15)
		_hb("gb:%d:1" % (int(g[0]) - Crew.G0), Rect2(tx + 2.0 * (bw + 6.0), by, bw, 40), "출입 금지", false, true, 15)
	if not gs.is_empty():
		y += ceili(gs.size() / 2.0) * 112.0
	y += 12.0
	_tx(Vector2(DX0, y + 14), "출입 금지 손님", Mk.font_b, 20, INK2)
	y += 42.0
	var bn: Array = []
	for g in Crew.GN:
		if cr.banned(g):
			bn.append(g)
	if bn.is_empty():
		_tx(Vector2(DX0, y + 12), "없어요. 출입 금지를 누르면 그 손님은 가게에 다시 오지 않아요", Mk.font_b, 16, MUTED)
	var w6 := (DX1 - DX0 - 5 * 10.0) / 6.0
	for j in bn.size():
		var g: int = bn[j]
		var r := Rect2(DX0 + j * (w6 + 10.0), y, w6, 76)
		_dcard(r)
		_face(Rect2(r.position + Vector2(8, 8), Vector2(52, 60)), str(Plush.GUESTS[g].id))
		_tx(Vector2(r.position.x + 70, r.position.y + 20), _clip(str(Plush.GUESTS[g].name), 15, w6 - 78), Mk.font_b, 15, INK2)
		_hb("gb:%d:0" % g, Rect2(r.position.x + 70, r.position.y + 38, w6 - 78, 30), "풀어 주기", false, true, 14)


func _d_staff(top: float) -> void:
	var cr := _crew()
	var drill := cr.drill_t >= 0.0
	_d_head(top, "운영진", "대피 훈련 중이에요. 모두 골목으로 나가고 있어요" if drill else "부르면 지금 있는 곳으로 걸어와요", drill)
	_hb("drill", Rect2(DX1 - 180, top - 4, 180, 38), "대피 훈련 끝내기" if drill else "대피 훈련 시작", drill, true, 16)
	var rows: Array = cr.roster()
	var cw := (DX1 - DX0 - 2 * 14.0) / 3.0
	var y1 := top + 50.0
	var nr := maxi(1, ceili(rows.size() / 3.0))
	var ch := (DY1 - y1 - (nr - 1) * 14.0) / nr
	for i in rows.size():
		var R: Array = rows[i]
		var r := Rect2(DX0 + (i % 3) * (cw + 14.0), y1 + floori(i / 3.0) * (ch + 14.0), cw, ch)
		_dcard(r)
		var fh := ch - 20.0
		_face(Rect2(r.position + Vector2(10, 10), Vector2(fh * 0.88, fh)), str(Crew.LOOK[int(R[0])]))
		var tx := r.position.x + 10.0 + fh * 0.88 + 14.0
		var tw := r.end.x - tx - 12.0
		_tx(Vector2(tx, r.position.y + 27), str(R[1]).replace("운영진 ", ""), Mk.font_b, 21, INK2)
		_tx(Vector2(tx, r.position.y + 54), _clip(str(R[2]), 16, tw), Mk.font_b, 16, INK2)
		_tx(Vector2(tx, r.position.y + 77), _clip(str(R[3]) if str(R[3]) != "" else "대기 중", 14, tw), Mk.font_b, 14, MUTED)
		_hb("call:%d" % i, Rect2(tx, r.end.y - 50, tw, 40), "부르기", false, true, 16)


# 문 · 화재 -------------------------------------------------------------------------------------------------

func _d_doors(top: float) -> void:
	var fl2 := _floors()
	var ids: Array = []
	for id: String in DOOR_NAME:
		if fl2.doors.has(id) and (id != "dev" or bool(Save.data.dev)):
			ids.append(id)
	var lw := 680.0
	var shut := ids.filter(func(d: String) -> bool: return not fl2.is_open(d)).size()
	_d_head(top, "문", "%d곳 가운데 %d곳이 닫혀 있어요" % [ids.size(), shut])
	_hb("doors:1", Rect2(DX0 + lw - 220, top - 4, 106, 38), "모두 열기", false, true, 16)
	_hb("doors:0", Rect2(DX0 + lw - 108, top - 4, 108, 38), "모두 닫기", false, true, 16)
	var cw := (lw - 2 * 14.0) / 3.0
	var y1 := top + 50.0
	var ch := (DY1 - y1 - 14.0) / 2.0
	for k in ids.size():
		var id: String = ids[k]
		var r := Rect2(DX0 + (k % 3) * (cw + 14.0), y1 + floori(k / 3.0) * (ch + 14.0), cw, ch)
		var open := fl2.is_open(id)
		_dcard(r)
		var pr := Rect2(r.position + Vector2(10, 10), Vector2(cw - 20, ch - 106))
		_pic(pr, int(DOOR_CAM.get(id, -1)), "room")
		_tx(Vector2(r.position.x + 12, pr.end.y + 22), str(DOOR_NAME[id]), Mk.font_b, 18, INK2)
		_tx(Vector2(r.end.x - 12, pr.end.y + 22), "열림" if open else "닫힘", Mk.font_b, 16, D_GREEN if open else MUTED, 2)
		_hb("door:%s:%d" % [id, 0 if open else 1], Rect2(r.position.x + 10, r.end.y - 52, cw - 20, 42), "닫기" if open else "열기", false, true, 17)
	if ids.size() % 3 != 0:
		var k2 := ids.size()
		var nr := Rect2(DX0 + (k2 % 3) * (cw + 14.0), y1 + floori(k2 / 3.0) * (ch + 14.0), cw, ch)
		draw_rect(nr, Color("#e8ecef"))
		var ly := nr.get_center().y - 38.0
		for s in ["화재 경보가 울리면", "모든 문이 저절로 열려요", "", "열 수 없는 문은", "눌러도 열리지 않아요"]:
			_tx(Vector2(nr.get_center().x, ly), s, Mk.font_b, 15, MUTED, 1)
			ly += 17.0 if s == "" else 20.0
	# 오른쪽: 화재 경보와 알람 밸브 시험
	var fx := DX0 + lw + 24.0
	var fw := DX1 - fx
	var eps: EpsRoom = fl2.eps
	var ring := bool(eps.alarm_btn) or bool(eps.alarm_valve)
	var fr := Rect2(fx, top - 4, fw, 226)
	if ring:
		_rr(fr, Color("#fbe1dd"), 6, 2, RED)
	else:
		_dcard(fr)
	_tx(Vector2(fx + 18, fr.position.y + 28), "화재 경보", Mk.font_b, 21, INK2)
	var bc := Vector2(fr.end.x - 42, fr.position.y + 36)
	draw_circle(bc, 22.0, Color("#c8372c") if not ring or fmod(_t, 0.6) < 0.3 else Color("#f06a5d"))
	draw_circle(bc, 13.0, Color("#e9ecee"))
	draw_circle(bc, 5.0, Color("#8a959e"))
	_tx(Vector2(fx + 18, fr.position.y + 70), "경보가 울리고 있어요" if ring else "조용해요", Mk.font_b, 19, RED if ring else D_GREEN)
	_tx(Vector2(fx + 18, fr.position.y + 102), "울리면 모든 문이 열리고", Mk.font_b, 15, MUTED)
	_tx(Vector2(fx + 18, fr.position.y + 124), "스프링클러가 나와요", Mk.font_b, 15, MUTED)
	var on := bool(eps.alarm_btn)
	_hb("alarm", Rect2(fx + 16, fr.end.y - 70, fw - 32, 54), "경보 끄기" if on else "경보 울리기", on, true, 19)
	var vo := bool(eps.valve_open)
	var vr := Rect2(fx, fr.end.y + 14, fw, DY1 - fr.end.y - 14)
	_dcard(vr)
	_tx(Vector2(fx + 18, vr.position.y + 28), "알람 밸브 시험", Mk.font_b, 20, INK2)
	_tx(Vector2(fx + 18, vr.position.y + 64), "밸브가 열려 있어요" if vo else "밸브가 잠겨 있어요", Mk.font_b, 17, D_AMBER if vo else MUTED)
	_tx(Vector2(fx + 18, vr.position.y + 94), "열면 물이 빠지며 압력이 내려가요", Mk.font_b, 14, MUTED)
	_hb("valve", Rect2(fx + 16, vr.end.y - 66, fw - 32, 50), "밸브 잠그기" if vo else "밸브 열기", vo, true, 18)


# 전기 (차단기 스위치) ---------------------------------------------------------------------------------------

func _d_power(top: float) -> void:
	var eps: EpsRoom = _floors().eps
	var n := EpsRoom.CIRCUITS.size()
	var down := 0
	for k in n:
		down += 0 if bool(eps.on[k]) else 1
	var main_up := bool(eps.on[0])
	_d_head(top, "전기", "스위치를 누르면 올리고 내려요 · EPS실 분전반" if main_up else "주 차단기가 내려가 있어서 건물 전기가 모두 꺼졌어요", not main_up)
	_hb("brup", Rect2(DX1 - 150, top - 4, 150, 38), "모두 올리기", false, down > 0, 16)
	var y1 := top + 50.0
	_breaker(Rect2(DX0, y1, 200, DY1 - y1), 0)
	var gx := DX0 + 214.0
	var cw := (DX1 - gx - 4 * 12.0) / 5.0
	var ch := (DY1 - y1 - 12.0) / 2.0
	for k in range(1, n):
		var j := k - 1
		_breaker(Rect2(gx + (j % 5) * (cw + 12.0), y1 + floori(j / 5.0) * (ch + 12.0), cw, ch), k)


func _breaker(r: Rect2, k: int) -> void:
	var eps: EpsRoom = _floors().eps
	var up := bool(eps.on[k])
	var big := k == 0
	_dcard(r, "br:%d" % k)
	var px := 20 if big else 17
	var lines: Array = _wrap_px(EpsRoom.CIRCUITS[k], Mk.font_b, px, r.size.x - 20)
	if lines.size() > 1:
		px = 15
		lines = _wrap_px(EpsRoom.CIRCUITS[k], Mk.font_b, px, r.size.x - 20)
	for j in mini(2, lines.size()):
		_tx(Vector2(r.get_center().x, r.position.y + 24 + j * 19), str(lines[j]), Mk.font_b, px, INK2, 1)
	var sw := Vector2(76, 134) if big else Vector2(48, 76)
	var c := Vector2(r.get_center().x, r.position.y + (150.0 if big else r.size.y * 0.58))
	var body := Rect2(c - sw / 2.0, sw)
	_rr(body, Color("#e8ebee"), 6, 2, Color("#aeb7bf"))
	var slot := Rect2(c.x - sw.x * 0.2, body.position.y + sw.y * 0.13, sw.x * 0.4, sw.y * 0.74)
	_rr(slot, Color("#3b4148"), 4)
	var lh := slot.size.y * 0.46
	_rr(Rect2(slot.position.x - 5, slot.position.y + (0.0 if up else slot.size.y - lh), slot.size.x + 10, lh), D_GREEN if up else Color("#9aa3ab"), 4)
	_tx(Vector2(c.x, body.position.y - 9), "ON", Mk.font_b, 11, D_GREEN if up else MUTED, 1)
	_tx(Vector2(c.x, body.end.y + 9), "OFF", Mk.font_b, 11, MUTED if up else RED, 1)
	var live: bool = eps.powered(k)
	var st := ("켜짐" if live else "켜짐 · 전기 없음") if up else "꺼짐"
	_tx(Vector2(c.x, r.end.y - 18), st, Mk.font_b, 17 if big else 15,(D_GREEN if live else D_AMBER) if up else RED, 1)
	if big:
		var y := body.end.y + 44.0
		for s in ["내리면 건물 전기가", "모두 꺼져요"]:
			_tx(Vector2(c.x, y), s, Mk.font_b, 15, MUTED, 1)
			y += 22.0


# 조명 ------------------------------------------------------------------------------------------------------

func _d_lights(top: float) -> void:
	var rows: Array = main().lamp_list()
	var on_n := rows.filter(func(L: Array) -> bool: return bool(L[2]) and bool(L[3])).size()
	_d_head(top, "조명", "%d곳 가운데 %d곳이 켜져 있어요 · 사진을 누르면 켜고 꺼요" % [rows.size(), on_n])
	_hb("lt:all:1", Rect2(DX1 - 220, top - 4, 106, 38), "모두 켜기", false, true, 16)
	_hb("lt:all:0", Rect2(DX1 - 108, top - 4, 108, 38), "모두 끄기", false, true, 16)
	var cols := 6
	var nrow := ceili(rows.size() / float(cols))
	var cw := (DX1 - DX0 - (cols - 1) * 12.0) / cols
	var y1 := top + 50.0
	var ch := minf(170.0, (DY1 - y1 - (nrow - 1) * 12.0) / nrow)
	for i in rows.size():
		var L: Array = rows[i]
		var lid := str(L[0])
		var r := Rect2(DX0 + (i % cols) * (cw + 12.0), y1 + floori(i / float(cols)) * (ch + 12.0), cw, ch)
		var lit := bool(L[2]) and bool(L[3])
		_dcard(r, "lt:%s:%d" % [lid, 0 if bool(L[2]) else 1], lit)
		var pr := Rect2(r.position + Vector2(8, 8), Vector2(cw - 16, ch - 60))
		_pic(pr, int(LAMP_CAM.get(lid, -1)), "wc" if lid.begins_with("wc") else "room", not lit)
		_tx(Vector2(r.position.x + 10, pr.end.y + 17), _clip(str(L[1]), 16, cw - 20), Mk.font_b, 16, INK2)
		var st := ("켜짐" if lit else "꺼짐") if bool(L[3]) else "차단기 내려감"
		_tx(Vector2(r.position.x + 10, pr.end.y + 39), st, Mk.font_b, 14, D_GREEN if lit else (MUTED if bool(L[3]) else RED))
		draw_circle(Vector2(r.end.x - 18, pr.end.y + 39), 6.0, Color("#f2c14e") if lit else Color("#c3cad0"))


# 에어컨 · 환풍기 ---------------------------------------------------------------------------------------------

func _d_air(top: float) -> void:
	var hv := _floors().hvac
	var on_n := 0
	for z in Hvac.ZN.size():
		on_n += 1 if bool(hv.info(z).on) else 0
	_d_head(top, "에어컨", "%d곳 가운데 %d곳이 켜져 있어요" % [Hvac.ZN.size(), on_n])
	_hb("ac:-1:on", Rect2(DX1 - 220, top - 4, 106, 38), "모두 켜기", false, true, 16)
	_hb("ac:-1:off", Rect2(DX1 - 108, top - 4, 108, 38), "모두 끄기", false, true, 16)
	var cw := (DX1 - DX0 - 2 * 14.0) / 3.0
	var y1 := top + 50.0
	var ch := (DY1 - y1 - 14.0) / 2.0
	for z in Hvac.ZN.size():
		_ac_card(Rect2(DX0 + (z % 3) * (cw + 14.0), y1 + floori(z / 3.0) * (ch + 14.0), cw, ch), z)


func _ac_card(r: Rect2, z: int) -> void:
	var d: Dictionary = _floors().hvac.info(z)
	var on := bool(d.on)
	_dcard(r, "", on)
	var x := r.position.x + 12.0
	var y := r.position.y + 12.0
	var w := r.size.x - 24.0
	var pr := Rect2(x, y, 136, 77)
	_pic(pr, AC_CAM[z])
	var tx := pr.end.x + 14.0
	_tx(Vector2(tx, y + 13), Hvac.ZN[z], Mk.font_b, 19, INK2)
	_tx(Vector2(tx, y + 40), "지금 %.1f° · 습도 %d%%" % [snappedf(float(d.room), 0.5), roundi(float(d.hum))], Mk.font_b, 15, MUTED)
	_tx(Vector2(tx, y + 65), (str(Floors.AC_MODES[int(d.mode)]) + " 중") if on else "쉬는 중", Mk.font_b, 16, BLUE if on else MUTED)
	var by := pr.end.y + 14.0
	if not bool(d.pw):
		_tx(Vector2(x, by + 24), "차단기가 내려가 있어요", Mk.font_b, 17, RED)
		_tx(Vector2(x, by + 52), "방재 · 전기 책상의 전기에서 올려 주세요", Mk.font_b, 14, MUTED)
		return
	_hb("ac:%d:toggle" % z, Rect2(x, by, 116, 46), "전원 켜짐" if on else "전원 꺼짐", on, true, 17)
	_hb("ac:%d:step:-1" % z, Rect2(x + w - 168, by, 46, 46), "−", false, on, 24)
	_tx(Vector2(x + w - 84, by + 23), "%d°" % int(d.set), Mk.font_b, 26, BLUE if on else MUTED, 1)
	_hb("ac:%d:step:1" % z, Rect2(x + w - 46, by, 46, 46), "+", false, on, 24)
	var mw := (w - 3 * 6.0) / 4.0
	for k in 4:
		_hb("ac:%d:mode:%d" % [z, k], Rect2(x + k * (mw + 6.0), by + 56, mw, 38), Floors.AC_MODES[k], on and int(d.mode) == k, true, 15)


func _d_vents(top: float) -> void:
	var hv := _floors().hvac
	_d_head(top, "환풍기", "벽에 달린 환풍기 네 대")
	if hv == null or not hv.powered():
		_tx(Vector2(DX0, top + 76), "차단기가 내려가 있어요. 방재 · 전기 책상의 전기에서 올리면 다시 돌아요", Mk.font_b, 18, RED)
		return
	_tx(Vector2(DX1 - 3 * 72 - 12, top + 15), "한 번에", Mk.font_b, 15, MUTED, 2)
	for s in 3:
		_hb("v:-1:%d" % s, Rect2(DX1 - 3 * 72 + s * 72, top - 4, 66, 38), Hvac.SPEED[s], hv.vent.count(s) == 4, true, 17)
	var cw := (DX1 - DX0 - 14.0) / 2.0
	var y1 := top + 50.0
	var ch := (DY1 - 40.0 - y1 - 14.0) / 2.0
	for k in 4:
		var r := Rect2(DX0 + (k % 2) * (cw + 14.0), y1 + floori(k / 2.0) * (ch + 14.0), cw, ch)
		var sp := int(hv.vent[k])
		_dcard(r, "", sp > 0)
		var pr := Rect2(r.position + Vector2(12, 12), Vector2(250, ch - 24))
		_pic(pr, VENT_CAM[k])
		var tx := pr.end.x + 16.0
		var ppm := float(hv.co2[k])
		var aw := Hvac.air_word(ppm)
		_tx(Vector2(tx, r.position.y + 30), Hvac.VN[k], Mk.font_b, 20, INK2)
		_tx(Vector2(tx, r.position.y + 62), "공기 " + aw, Mk.font_b, 18, D_GREEN if aw == "좋음" else (D_AMBER if aw == "보통" else RED))
		_tx(Vector2(tx, r.position.y + 88), "이산화탄소 %d" % (int(ppm / 10.0) * 10), Mk.font_b, 14, MUTED)
		var bw := (r.end.x - 12.0 - tx - 2 * 6.0) / 3.0
		for s in 3:
			_hb("v:%d:%d" % [k, s], Rect2(tx + s * (bw + 6.0), r.end.y - 58, bw, 46), Hvac.SPEED[s], sp == s, true, 17)
	_tx(Vector2(DX0, DY1 - 14), "화장실 천장의 환풍기는 사람이 있으면 저절로 돌아요. 화장실 관리 책상에서 바꿀 수 있어요", Mk.font_b, 15, MUTED)


# 방송 · 무전 -------------------------------------------------------------------------------------------------

func _d_pa(top: float) -> void:
	var cm: Comms = main().comms
	var busy: bool = not cm.pa_now.is_empty()
	_tx(Vector2(DX0, top + 14), "1  어디에 방송할까요", Mk.font_b, 20, INK2)
	_hb("pv", Rect2(DX1 - 252, top - 4, 252, 36), "목소리: %s" % str(cm.pa_voices()[cm.pa_voice()][0]), false, cm.pa_voices().size() > 1, 15)
	var n := Comms.ZONES.size()
	var zw := (DX1 - DX0 - (n - 1) * 10.0) / n
	var zy := top + 40.0
	for i in n:
		var r := Rect2(DX0 + i * (zw + 10.0), zy, zw, 116)
		var on := cm.pa_zone == i
		_dcard(r, "pz:%d" % i, on)
		_pic(Rect2(r.position + Vector2(6, 6), Vector2(zw - 12, 76)), PA_CAM[i], "bldg")
		_tx(Vector2(r.get_center().x, r.end.y - 17), Comms.ZONES[i], Mk.font_b, 16, BLUE if on else INK2, 1)
	var my := zy + 116.0 + 32.0
	_tx(Vector2(DX0, my), "2  무엇을 말할까요", Mk.font_b, 20, INK2)
	_tx(Vector2(DX0 + 196, my + 1), "누르면 바로 나가요", Mk.font_b, 15, MUTED)
	var lw := (DX1 - DX0 - 2 * 10.0) / 3.0
	for i in mini(6, Comms.PA_LINES.size()):
		var r := Rect2(DX0 + (i % 3) * (lw + 10.0), my + 24 + floori(i / 3.0) * 62, lw, 54)
		_dcard(r, "pl:%d" % i)
		_tx(Vector2(r.position.x + 14, r.position.y + 18), str(Comms.PA_LINES[i][0]), Mk.font_b, 17, INK2)
		_tx(Vector2(r.position.x + 14, r.position.y + 39), _clip(str(Comms.PA_LINES[i][1]), 13, lw - 28), Mk.font_b, 13, MUTED)
	var ey := my + 160.0
	_place_edit(Rect2(DX0, ey, DX1 - DX0 - 140, 46), false, "방송할 말을 직접 적기")
	_hb("type", Rect2(DX1 - 130, ey, 130, 46), "방송하기", true, true, 18)
	var sr := Rect2(DX0, ey + 60, DX1 - DX0, DY1 - ey - 60)
	if busy:
		draw_rect(sr, Color("#fbe1dd"))
		_tx(Vector2(DX0 + 16, sr.get_center().y), _clip("방송하는 중: " + cm.pa_text(), 17, sr.size.x - 180), Mk.font_b, 17, RED)
		_hb("pastop", Rect2(DX1 - 140, sr.position.y + 6, 132, sr.size.y - 12), "멈추기", false, true, 17)
	else:
		draw_rect(sr, Color("#e8ecef"))
		_tx(Vector2(DX0 + 16, sr.get_center().y), "지금 고른 곳: %s · 그곳 스피커에서만 들려요" % Comms.ZONES[cm.pa_zone], Mk.font_b, 16, MUTED)


func _d_radio(top: float) -> void:
	var cm: Comms = main().comms
	_d_head(top, "무전기", "무전기를 든 사람과 상황실에 들려요")
	_hb("rg", Rect2(DX1 - 220, top - 4, 220, 38), "손님이 안 비켜요", false, not _crew().guests_now().is_empty(), 16)
	var box := Rect2(DX0, top + 46, DX1 - DX0, 256)
	draw_rect(box, Color.WHITE)
	draw_rect(box, Color("#d5dbe0"), false, 1.5)
	var log: Array = cm.rd_log
	if log.is_empty():
		_tx(box.get_center(), "아직 주고받은 무전이 없어요", Mk.font_b, 17, MUTED, 1)
	for i in log.size():
		var e: Array = log[i]
		var y := box.position.y + 18.0 + i * 31.0
		var who := str(e[0])
		var k := Crew.NAMES.find(who)
		if k < 0:
			k = Crew.NAMES.find("운영진 " + who)
		if k >= 0 and k < Crew.LOOK.size():
			_face(Rect2(box.position.x + 12, y - 13, 24, 26), str(Crew.LOOK[k]))
		_tx(Vector2(box.position.x + 46, y), "나" if who == "" else who.left(14), Mk.font_b, 16, BLUE if who == "" else D_GREEN)
		_tx(Vector2(box.position.x + 200, y), _clip(str(e[1]), 16, box.size.x - 216), Mk.font_b, 16, INK2)
	var by := box.end.y + 16.0
	var bw := (DX1 - DX0 - 5 * 10.0) / 6.0
	for i in Comms.RD_LINES.size():
		_hb("rl:%d" % i, Rect2(DX0 + i * (bw + 10.0), by, bw, 50), Comms.RD_LINES[i] if i != 5 else "다시 연락할게요", false, true, 16)
	_tx(Vector2(DX0, by + 74), "이름을 적으면 그 사람이 와요. 예: 여우 이리 와 줘", Mk.font_b, 15, MUTED)
	_place_edit(Rect2(DX0, DY1 - 48, DX1 - DX0 - 140, 48), false, "직접 적어서 무전하기")
	_hb("type", Rect2(DX1 - 130, DY1 - 48, 130, 48), "보내기", true, true, 18)


## 켬 · 끔 한 쌍
func _pair_b(id: String, at: Vector2, on: bool, a := "켜기", b := "끄기", w := 62.0, live := true) -> void:
	_hb(id + ":1", Rect2(at.x, at.y - 17, w, 34), a, on, live, 16)
	_hb(id + ":0", Rect2(at.x + w + 5, at.y - 17, w, 34), b, not on, live, 16)


# --- 지도 ----------------------------------------------------------------------------------------------

func floor_of(p: Vector3) -> int:
	if p.x > 140.0:
		return AUD_MAP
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


## 층마다 한 번, 천장을 걷어 낸 건물을 바로 위에서 찍어 도면으로 쓴다. 다 되기 전에는 null
func _map_tex(i: int) -> ImageTexture:
	if i == AUD_MAP:
		return null
	var key := "%d%s" % [i, "d" if bool(Save.data.dev) else ""]
	var cr := _crew()
	for r in MAPS[i][1]:
		if not cr._grids.has(r):
			cr._want(r)  # 누른 자리가 설 수 있는 곳인지 볼 때 쓴다
	if _maps.has(key):
		return _maps[key]
	if not _busy.has(key):
		_busy[key] = true
		_plan(i, key)
	return null


func _plan(i: int, key: String) -> void:
	var R: Rect2 = MAPS[i][2]
	var base := Annex.LOFT if i == 4 else 0.0
	var top := base + CUT
	var vp := SubViewport.new()
	var px := px_of(i)
	vp.size = Vector2i(R.size * px)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED  # 낮이든 밤이든, 불이 꺼져 있어도 같은 그림
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = R.size.y
	cam.near = 0.01
	cam.far = CUT + (0.12 if i == 4 else 0.6)
	cam.cull_mask = 0xFFFFF & ~(1 << 10)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.background_mode = Environment.BG_CLEAR_COLOR
	cam.environment = env
	vp.add_child(cam)
	add_child(vp)
	cam.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(R.get_center().x, top, R.get_center().y))
	cam.current = true
	# 사람과 문은 그때그때 따로 그리니 도면에는 넣지 않는다
	for c: Dictionary in _crew().c:
		_aside(c.n)
	for id in main().together.avatars:
		_aside(main().together.avatars[id])
	for id in _floors().doors:
		_aside(_floors().doors[id].pivot)
	var w := Walls.new()
	w.size = Vector2(vp.size)
	for b: StaticBody3D in main().find_children("*", "StaticBody3D", true, false):
		if b.collision_layer != 8 or b.get_child_count() == 0 or not (b.get_child(0) is CollisionShape3D):
			continue
		var sh := (b.get_child(0) as CollisionShape3D).shape as BoxShape3D
		if sh == null:
			continue
		var h := sh.size / 2.0
		var at := b.global_position
		if at.y + h.y < top or at.y - h.y > top - 0.1 or not R.grow(0.5).has_point(Vector2(at.x, at.z)):
			continue
		# 벽: 천장까지 닿는 것, 또는 키가 크고 얇은 것 (기계와 진열장은 도면에 그림으로 보인다)
		if sh.size.y < 2.7 and not (sh.size.y >= 2.25 and minf(sh.size.x, sh.size.z) < 0.36):
			continue
		var pts := PackedVector2Array()
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p := b.global_transform * Vector3(q.x * h.x, 0, q.y * h.z)
			pts.append((Vector2(p.x, p.z) - R.position) * px)
		w.polys.append([pts, WALL])
	if i == 3 and not bool(Save.data.dev):
		var o := (Vector2(Floors.OB.x - 7.2, -2.4) - R.position) * PX
		w.polys.append([PackedVector2Array([o, o + Vector2(4.0, 0) * PX, o + Vector2(4.0, 4.8) * PX, o + Vector2(0, 4.8) * PX]), WALL])
	vp.add_child(w)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in 3:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.generate_mipmaps()
	_maps[key] = ImageTexture.create_from_image(im)
	_busy.erase(key)
	vp.queue_free()
	queue_redraw()


## 도면을 찍는 카메라만 못 보는 층으로 옮긴다 (다른 카메라 · 거울 · 불빛에는 그대로 보인다)
func _aside(n: Node) -> void:
	if n is VisualInstance3D and not (n is Light3D):
		preload("res://scripts/render_layers.gd").set_mask(n as VisualInstance3D, 1 << 10)
	for c in n.get_children():
		_aside(c)


func _map_k() -> float:
	var R: Rect2 = MAPS[_map_i][2]
	return minf(MAP_R.size.x / R.size.x, MAP_R.size.y / R.size.y) * _zoom


func _to_map(p: Vector3) -> Vector2:
	return MAP_R.get_center() + (Vector2(p.x, p.z) - _ctr) * _map_k()


func _from_map(v: Vector2) -> Vector3:
	var q := (v - MAP_R.get_center()) / _map_k() + _ctr
	return Vector3(q.x, Annex.LOFT if _map_i == 4 else 0.0, q.y)


## 1.24.4: 문화회관 도면: 방마다 칠한 틀 (지도 칸 밖은 잘라 낸다)과 방 이름
func _aud_plan() -> void:
	var clip := PackedVector2Array([MAP_R.position, Vector2(MAP_R.end.x, MAP_R.position.y), MAP_R.end, Vector2(MAP_R.position.x, MAP_R.end.y)])
	for r: Array in AUD_ROOMS:
		var o := AUD_X
		var a := _to_map(Vector3(o + float(r[1]), 0, float(r[2])))
		var b := _to_map(Vector3(o + float(r[3]), 0, float(r[4])))
		var poly := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
		for q: PackedVector2Array in Geometry2D.intersect_polygons(poly, clip):
			draw_colored_polygon(q, AUD_COL[int(r[5])])
			var line := q.duplicate()
			line.append(q[0])
			draw_polyline(line, WALL, 2.0, true)
	var named := []
	for g: Array in GO:
		if int(g[1]) == AUD_MAP:
			named.append(str(g[0]))
	if _map_k() > 9.0:
		for r: Array in AUD_ROOMS:
			if str(r[0]) in named:
				continue
			var c := _to_map(Vector3(AUD_X + (float(r[1]) + float(r[3])) / 2.0, 0, (float(r[2]) + float(r[4])) / 2.0))
			if _on_map(c, 20.0):
				_tx(c, str(r[0]), Mk.font_b, 13 if _map_k() < 16.0 else 15, Color("#5f6c77"), 1)


## 지도 밖으로 나간 표시는 그리지 않는다
func _on_map(v: Vector2, pad := 8.0) -> bool:
	return MAP_R.grow(-pad).has_point(v)


## 도면 위의 표시: 문(지금 열린 모양 그대로) · 엘리베이터 · 기계 번호 · 전화 · 소화전 · 카메라
func _marks() -> void:
	var m := main()
	var fl2 := _floors()
	var k := _map_k()
	for id in fl2.doors:
		var d: Dictionary = fl2.doors[id]
		var pv: Node3D = d.pivot
		if floor_of(pv.global_position) != _map_i or _hidden(pv.global_position - Vector3(0.3, 0, 0)) and id != "dev":
			continue
		var a := _to_map(pv.global_position)
		var b := _to_map(pv.global_transform * Vector3(float(d.w), 0, 0))
		if _on_map(a, 2.0) and _on_map(b, 2.0):
			draw_line(a, b, Color("#2f8f5b") if bool(d.open) else Color("#a8662a"), maxf(2.5, 0.06 * k), true)
			draw_circle(a, maxf(2.0, 0.045 * k), INK2)
	var big := k > 38.0
	for i in Elevator.STOPS.size():
		if [3, 0, 1, 2, 4][i] != _map_i:
			continue
		var q: Transform3D = Elevator.xf(i)
		var c := _to_map(q * Vector3(0, 0, Elevator.CZ))
		if _on_map(c, 14.0):
			var s2 := maxf(13.0, 0.36 * k)
			_rr(Rect2(c - Vector2(s2, s2), Vector2(s2, s2) * 2.0), Color("#24384a"), 3)
			_tx(c, "EV", Mk.font_b, int(s2 * 0.95), Color.WHITE, 1)
	for i in m.machines.size():
		var g: Vector3 = (m.machines[i] as Node3D).global_position
		var c2 := _to_map(g)
		if floor_of(g) == _map_i and _on_map(c2, 12.0):
			_rr(Rect2(c2 - Vector2(11, 11), Vector2(22, 22)), Color("#f2c14e"), 4, 1, Color("#8a6a1c"))
			_tx(c2, str(i + 1), Mk.font_b, 15, INK2, 1)
	for id in m.tel.places:
		_sign(m.tel.places[id], "전", Color("#2f8f5b"), big)
	for c3: Array in FireSys.CABINETS:
		_sign(c3[0], "소", Color("#c5362c"), big)
	_sign(Floors.OB + Vector3(4.4, 0, 2.05), "소", Color("#c5362c"), big)
	for f: Dictionary in fl2.ctrl.feeds:
		_sign((f.head as Node3D).global_position, "카", Color("#5b6670"), big)


func _sign(at: Vector3, s: String, col: Color, big: bool) -> void:
	var y := 2.6 if at.y > 4.3 or (at.y > 3.2 and at.x > 86.0) else 0.0
	if floor_of(Vector3(at.x, y, at.z)) != _map_i:
		return
	var v := _to_map(at)
	if not _on_map(v, 9.0):
		return
	if not big:
		draw_circle(v, 3.6, Color.WHITE)
		draw_circle(v, 2.7, col)
		return
	draw_circle(v, 9.5, Color.WHITE, true, -1.0, true)
	draw_circle(v, 8.2, col, true, -1.0, true)
	_tx(v, s, Mk.font_b, 11, Color.WHITE, 1)


func _plate(v: Vector2, s: String, px: int, col: Color) -> void:
	var w := Mk.font_b.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var sz := Vector2(w + 10, px * 1.36)
	for dy in [0.0, 1.0, -1.0, 2.0, -2.0]:
		var r := Rect2(v + Vector2(0, float(dy) * (sz.y + 1.0)) - sz / 2.0, sz)
		if not MAP_R.encloses(r):
			continue
		var free := true
		for q: Rect2 in _taken:
			free = free and not q.intersects(r)
		if free:
			_taken.append(r)
			_rr(r, Color(1, 1, 1, 0.92), 4)
			_tx(r.get_center(), s, Mk.font_b, px, col, 1)
			return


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
		out.append(["c:%d" % k, cr.nm(k), n.position, "guest" if k >= Crew.G0 else "staff", cr.doing_of(k), n.visible, str(Crew.LOOK[k]) if k < Crew.G0 else str(Plush.GUESTS[k - Crew.G0].id)])
	var tg: Together = main().together
	if tg.in_room():
		for id in tg.members():
			if tg.avatars.has(id):
				var a: Node3D = tg.avatars[id]
				out.append(["f:%d" % int(id), tg.who(id), a.position, "friend", "같이 놀기 중", true, str(tg.peers[id].a)])
	return out


func _map_tab() -> void:
	for i in MAPS.size():
		# 1.24.4: 문화회관 단추가 생겨 여섯 개 (내 위치 글자와 겹치지 않게 조금 좁게)
		_hb("fl:%d" % i, Rect2(X0 + i * 70, Y0 - 6, 66, 36), MAPS[i][0], i == _map_i, true, 14 if str(MAPS[i][0]).length() < 4 else 13)
	var me: Vector3 = (main().player as Node3D).global_position
	var mine := floor_of(me)
	var here_t := "내 위치  %s" % MAPS[mine][0]
	_tx(Vector2(X0 + 560, Y0 + 12), here_t, Mk.font_b, 15, MUTED, 2)
	draw_rect(MAP_R, Color("#cfd6db"))
	var tex := _map_tex(_map_i)
	if _map_i == AUD_MAP:
		_aud_plan()
		_marks()
	elif tex == null:
		_tx(MAP_R.get_center(), "지도를 그리는 중이에요", Mk.font_b, 18, MUTED, 1)
	else:
		# 지도 칸에 들어오는 만큼만 잘라 그린다
		var R: Rect2 = MAPS[_map_i][2]
		var k := _map_k()
		var see := Rect2(_ctr - MAP_R.size / k / 2.0, MAP_R.size / k).intersection(R)
		var a := _to_map(Vector3(see.position.x, 0, see.position.y))
		var px := px_of(_map_i)
		draw_texture_rect_region(tex, Rect2(a, see.size * k), Rect2((see.position - R.position) * px, see.size * px))
		_marks()
	_hit("map", MAP_R)
	_taken = [Rect2(MAP_R.end.x - 46.0, MAP_R.position.y + 6.0, 42.0, 124.0)]
	var all := people()
	if mine == _map_i:
		_taken.append(Rect2(_to_map(me) - Vector2(14, 14), Vector2(28, 46)))
	for p: Array in all:
		if floor_of(p[2]) == _map_i and bool(p[5]):
			_taken.append(Rect2(_to_map(p[2]) - Vector2(9, 9), Vector2(18, 18)))
	for p: Array in all:
		if floor_of(p[2]) != _map_i or not bool(p[5]):
			continue
		var at := _to_map(p[2])
		if not _on_map(at, 12.0):
			continue
		var col: Color = {"staff": Color("#2867b8"), "guest": Color("#d2691e"), "friend": Color("#2f8f5b")}[p[3]]
		if _pick == str(p[0]):
			draw_arc(at, 13.0, 0, TAU, 32, col, 2.5, true)
		draw_circle(at, 8.0, Color.WHITE)
		draw_circle(at, 6.5, col)
		_plate(at + Vector2(0, 19), str(p[1]).replace("운영진 ", "").replace(" 손님", ""), 13, col.darkened(0.25))
		_hit("who:" + str(p[0]), Rect2(at - Vector2(20, 14), Vector2(40, 40)))
	for g: Array in GO:
		if int(g[1]) == _map_i and g[0] != "엘리베이터":
			_plate(_to_map(g[2]) + Vector2(0, -16), str(g[0]), 14, Color("#33414c"))
	if _map_k() > 52.0:
		for g: Array in SPOTS:
			if int(g[1]) == _map_i:
				_plate(_to_map(g[2]), str(g[0]), 13, Color("#5f6c77"))
	if mine == _map_i and _on_map(_to_map(me), 10.0):
		var at2 := _to_map(me)
		var f := -Vector2(sin(main().yaw), cos(main().yaw))
		var s := Vector2(-f.y, f.x)
		draw_colored_polygon(PackedVector2Array([at2 + f * 14.0, at2 - f * 8.0 + s * 8.5, at2 - f * 4.0, at2 - f * 8.0 - s * 8.5]), Color("#d0342c"))
		_tx(at2 + Vector2(0, 20), "나", Mk.font_b, 14, Color("#d0342c"), 1)
	var zx := MAP_R.end.x - 44.0
	for b in [["mz:in", "+", 0.0], ["mz:out", "−", 42.0], ["mz:all", "전체", 84.0]]:
		_hb(b[0], Rect2(zx, MAP_R.position.y + 8.0 + float(b[2]), 36, 36), b[1], false, true, 13 if b[0] == "mz:all" else 22)
	if _pick == "p" and _on_map(_to_map(_spot)):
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
		_face(Rect2(x, y - 14, 84, 94), str(p[6]))
		_tx(Vector2(x + 98, y), str(p[1]).replace("운영진 ", ""), Mk.font_b, 21, INK2)
		_tx(Vector2(x + 98, y + 28), "%s%s" % [MAPS[floor_of(p[2])][0], "" if bool(p[5]) else " · 계단"], Mk.font_b, 16, MUTED)
		_tx(Vector2(x + 98, y + 50), str(p[4]), Mk.font_b, 16, MUTED)
		y += 24.0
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
	# 1.24.4: 장소가 많으면 줄 간격을 줄여 아래 표시 설명(668) 위에서 끝낸다. 전에는 11번째 줄이 겹쳤다
	var n := 0
	for g: Array in GO:
		if int(g[1]) == _map_i:
			n += 1
	var step := minf(44.0, (646.0 - y) / maxf(1.0, float(n)))
	var ph := minf(35.0, step - 4.0)
	var bh := minf(33.0, step - 6.0)
	for i in GO.size():
		if int(GO[i][1]) != _map_i:
			continue
		draw_line(Vector2(x, y + step / 2.0), Vector2(X1, y + step / 2.0), LINE, 1.5)
		var gp := MenuKit.pic("place/g%02d" % i)
		if gp != null:
			draw_texture_rect(gp, Rect2(x, y - ph / 2.0, ph * 1.6, ph), false)
			draw_rect(Rect2(x, y - ph / 2.0, ph * 1.6, ph), Color(0, 0, 0, 0.12), false, 1.0)
		_tx(Vector2(x + (ph * 1.6 + 10.0 if gp != null else 0.0), y), str(GO[i][0]), Mk.font_b, 18 if step >= 40.0 else 17, INK2)
		_hb("go:%d" % i, Rect2(X1 - 78, y - bh / 2.0, 78, bh), "이동", false, true, 16 if step >= 40.0 else 15)
		y += step
	var lx := x
	for g in [["전", "전화", Color("#2f8f5b")], ["소", "소화전", Color("#c5362c")], ["카", "카메라", Color("#5b6670")]]:
		draw_circle(Vector2(lx + 8, 668), 8.2, g[2], true, -1.0, true)
		_tx(Vector2(lx + 8, 668), g[0], Mk.font_b, 11, Color.WHITE, 1)
		lx += 22.0 + _tx(Vector2(lx + 20, 668), g[1], Mk.font_b, 14, MUTED) + 12.0
	_tx(Vector2(x, 692), "지도를 누르면 그 자리로, 사람을 누르면 부르기.", Mk.font_b, 13, MUTED)
	_tx(Vector2(x, 710), "두 손가락 대신 + − 로 확대, 끌어서 옮겨요." if Save.mobile() else "휠로 확대하고, 끌어서 옮겨요.", Mk.font_b, 13, MUTED)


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
	var at := Vector3(p[2].x, Annex.LOFT if Annex.is_up(p[2]) else 0.0, p[2].z)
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
		var mp := MenuKit.pic("m%d" % int(mc.th.no))
		var tx := X0
		if mp != null:
			var r := Rect2(X0, y - 32, 112, 63)
			draw_texture_rect(mp, r, false, Color(1, 1, 1, 0.55) if mc.off else Color.WHITE)
			draw_rect(r, Color(0, 0, 0, 0.14), false, 1.0)
			tx += 126.0
		_tx(Vector2(tx, y - 12), "%d번" % int(mc.th.no), Mk.font_b, 22, INK2)
		_tx(Vector2(tx + 62, y - 12), str(mc.th.title), Mk.font_b, 22, INK2)
		_tx(Vector2(tx + 62, y + 14), "%s · %s" % [MAPS[floor_of(mc.global_position)][0].get_slice(" ", 0), m.machine_state(i)], Mk.font_b, 16, RED if mc.off else MUTED)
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
		# 책상 컴퓨터는 누구나 쓰니, 운영진이 아니면 직접 열 수 있는 문만 연다
		if kind == "desk" and not main().may_tablet() and not fl2.ctrl.may_open(id):
			Sfx.play("fail", -6.0)
			hud.toast_msg("아직 열 수 없는 문이에요", 3.0)
			return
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
	y = maxf(y + 10.0, 580.0)
	_tx(Vector2(X0, y), "화재 경보", Mk.font_b, 21, INK2)
	_tx(Vector2(X0, y + 26), "울리면 모든 문이 열리고 스프링클러가 나와요", Mk.font_b, 14, MUTED)
	_hb("alarm", Rect2(X0 + w - 124, y - 18, 124, 40), "경보 끄기" if ring else "경보 울리기", ring, true, 16)
	# 1.23.1: 방재 제어반에 있던 알람 밸브 시험도 여기서
	var vo: bool = bool(fl2.eps.valve_open)
	draw_line(Vector2(X0, y + 42), Vector2(X0 + w, y + 42), LINE, 1.5)
	_tx(Vector2(X0, y + 68), "알람 밸브 시험", Mk.font_b, 21, INK2)
	_tx(Vector2(X0, y + 94), "열면 물이 빠지며 압력이 내려가요", Mk.font_b, 14, MUTED)
	_hb("valve", Rect2(X0 + w - 124, y + 50, 124, 40), "밸브 잠그기" if vo else "밸브 열기", vo, true, 16)
	var x := X0 + w + 34.0
	_tx(Vector2(x, Y0 + 14), "차단기", Mk.font_b, 21, INK2)
	_tx(Vector2(x + 76, Y0 + 15), "EPS실 분전반", Mk.font_b, 15, MUTED)
	for k in EpsRoom.CIRCUITS.size():
		var yy := Y0 + 60.0 + k * 45.0
		var up: bool = bool(fl2.eps.on[k])
		draw_line(Vector2(x, yy + 22), Vector2(X1, yy + 22), LINE, 1.5)
		_tx(Vector2(x, yy), EpsRoom.CIRCUITS[k], Mk.font_b, 17, INK2 if up else RED)
		_hb("br:%d" % k, Rect2(X1 - 96, yy - 16, 96, 33), "올라감" if up else "내려감", up, true, 15)


# --- 화장실 (1.23.1) -----------------------------------------------------------------------------------
## 여덟 곳의 빈 칸 · 비상벨 · 비품 · 공기 · 환풍기. 비상벨이 울리면 그 줄이 빨갛게 깜빡이고 벨 끄기 · 운영진 보내기가 나온다.

func _wc_tab() -> void:
	var wc: Restroom = _floors().wc
	if wc == null or wc.rooms.is_empty():
		return
	var green := Color("#2f8f5b")
	var amber := Color("#a87412")
	_tx(Vector2(X0, Y0 + 14), "화장실", Mk.font_b, 21, INK2)
	_tx(Vector2(X0 + 70, Y0 + 15), "빈 칸 · 비상벨 · 비품 · 환풍기", Mk.font_b, 15, MUTED)
	_hb("wcr:-1", Rect2(X1 - 156, Y0 - 4, 156, 36), "비품 모두 채우기", false, true, 15)
	_tx(Vector2(X1 - 4 * 50 + 98, Y0 + 44), "환풍기", Mk.font_b, 14, MUTED, 1)
	for i in wc.rooms.size():
		var R: Dictionary = wc.rooms[i]
		var y := Y0 + 86.0 + i * 60.0
		var ring := int(R.bell) >= 0
		if ring:
			draw_rect(Rect2(X0 - 10, y - 29, X1 - X0 + 20, 58), Color("#f8d9d6") if wc.bell_on() else Color("#fcefee"))
		draw_line(Vector2(X0, y + 30), Vector2(X1, y + 30), LINE, 1.5)
		_tx(Vector2(X0, y - 10), "%s %s" % [Restroom.FLOORS[floori(i / 2.0)], Restroom.KIND[i % 2]], Mk.font_b, 19, INK2)
		var v := wc.vacant(i)
		var n := (R.stalls as Array).size()
		var st := ("비상벨 " + wc.bell_word(i)) if ring else (("빈 칸 %d / %d" % [v, n]) if v > 0 else "모두 사용 중")
		_tx(Vector2(X0, y + 14), st, Mk.font_b, 15, RED if ring else (MUTED if v > 0 else amber))
		var sx := X0 + 150.0
		for q in 3:
			var val := int(R[["paper", "soap", "towel"][q]])
			_tx(Vector2(sx + q * 70, y - 10), ["휴지", "비누", "타월"][q], Mk.font_b, 13, MUTED)
			_tx(Vector2(sx + q * 70, y + 13), "%d%%" % val, Mk.font_b, 18, green if val >= 50 else (amber if val >= 20 else RED))
		var a := wc.air(i)
		_tx(Vector2(sx + 214, y - 10), "공기", Mk.font_b, 13, MUTED)
		_tx(Vector2(sx + 214, y + 13), a, Mk.font_b, 17, green if a == "좋음" else (amber if a == "보통" else RED))
		var bx := X1 - 4 * 50 - 236.0
		if ring:
			_hb("wcb:%d" % i, Rect2(bx, y - 18, 96, 36), "벨 끄기", false, true, 15)
			_hb("wcs:%d" % i, Rect2(bx + 102, y - 18, 122, 36), "운영진 보내기", false, true, 15)
		else:
			_hb("wcr:%d" % i, Rect2(bx + 102, y - 18, 122, 36), "비품 채우기", false, wc.low(i) or int(R.paper) < 100 or int(R.soap) < 100 or int(R.towel) < 100, 15)
		for k in 4:
			_hb("wf:%d:%d" % [i, k - 1], Rect2(X1 - 4 * 50 + k * 50, y - 17, 46, 34), FAN4[k], int(R.mode) == k - 1, true, 14)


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
	# 1.24.4: 카메라가 많아져 두 줄로
	var two := ControlRoom.CAMS.size() > 21
	var per := ceili(ControlRoom.CAMS.size() / 2.0) if two else ControlRoom.CAMS.size()
	var lw := (X1 - x) / (2.0 if two else 1.0)
	# 1.26.0: 카메라가 48대라 줄 높이를 줄인다 (아래 끝 700점 안)
	var rh := minf(26.0, (700.0 - Y0 + 4.0) / float(per))
	for i in ControlRoom.CAMS.size():
		var r := Rect2(x + int(i / per) * lw, Y0 - 4 + (i % per) * rh, lw - (3.0 if two else 0.0), rh - 1.0)
		var id := "cam:sel:%d" % i
		if i == c.sel:
			draw_rect(r, Color("#e3eefb"))
			draw_rect(Rect2(r.position, Vector2(4, r.size.y)), BLUE)
		elif _hover == id:
			draw_rect(r, Color("#eef1f3"))
		_tx(r.position + Vector2(10 if two else 14, rh / 2.0), str(ControlRoom.CAMS[i][0]), Mk.font_b, 13 if two else 16, INK2 if i == c.sel else MUTED)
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
