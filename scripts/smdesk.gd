extends Node3D
## 1.26.1: 대강당 무대 왼쪽 날개의 무대 감독 책상 (프롬프트 데스크). 앞이 -z (무대 쪽), 앉는 사람은 +z 쪽 높은 의자.
## 기울어진 콘솔: 왼쪽 큐 등 여섯 줄 (대기 → 가), 가운데 큰 GO 단추와 초시계 단추, 오른쪽 호출 · 방송 · 객석 등 · 공연 중 단추.
## 위 선반: 무대 화면 (PGM) · 적외선 화면 (카메라 고르기), 가운데 시계 · 초시계 · 오늘 공연 줄.
## 책상 위: 넘기는 대본 철, 인터컴 주국 (전체 호출), 파란 구즈넥 등 (켜고 끄기), 연필 · 바닥 테이프, 오른쪽 서랍.
## 무대 양쪽 날개 (막 뒤 벽)에 큐 등 받는 쪽 둘: 왼쪽 · 오른쪽 줄을 따라 켜진다.
## 큐 등을 "가"로 보내면 그 부서가 실제로 움직인다: 조명 큐 넘김, 배경 음악, 막, 영상 화면 바꾸기 (auditorium.gd).
## 쓰는 곳의 이름은 "fx:sm:<할 일>:<대상>" (Floors.fx → fx_prompt · fx_use). 좌표는 이 노드 기준.

const Show := preload("res://scripts/aud_show.gd")
const O := Vector3(160.0, 0.0, 0.0)
const DEPTS := ["조명", "음향", "막", "왼쪽", "오른쪽", "영상"]
const CALLS := [["30분 전", "공연 30분 전입니다. 모두 준비해 주세요."], ["15분 전", "공연 15분 전입니다. 의상과 소품을 확인해 주세요."],
	["5분 전", "공연 5분 전입니다. 처음 자리로 가 주세요."], ["막 열림", "곧 막이 열립니다. 무대 뒤에서는 조용히 해 주세요."]]
const PH_NAME := {"doors": "입장 중", "call": "곧 시작", "dim": "객석 어둡게", "show": "공연 중", "bow": "인사", "out": "퇴장"}
const SLOPE := 28.3

var fl: Floors
var a  # auditorium.gd
## auditorium.gd의 상수 (그 파일을 preload하면 서로 부르게 되어 build에서 꺼내 둔다)
var CUES: Array = []
var ANN: Array = []
var SRC: Array = []
var CAM_NAME: Array = []
var st: Node3D
var live: Node3D

# --- 상태
var cue_st: Array = [0, 0, 0, 0, 0, 0]   # 0 꺼짐, 1 대기, 2 가
var cue_t: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]  # 대기: 받기 전 깜빡임 남은 때 / 가: 초록 남은 때
var sw_run := false
var sw_acc := 0.0
var sw_from := 0
var lamp_on := true
var page := 12
var mon := 0
var call_i := 0
var ann_i := 0
var drw_open := false
var _flip := false
var _ic_t := 0.0
var _key_t: Array = [0.0, 0.0, 0.0, 0.0]
var _disp := 0.0
var _cam_t := 0.0
var _blink := 0.0

# --- 움직이는 것 · 바뀌는 것
var _red: Array = []
var _grn: Array = []
var _lever: Array = []
var _wing: Array = []  # [[빨강, 초록], [빨강, 초록]] 왼쪽 · 오른쪽 받는 쪽
var _go_cap: Node3D
var _go_m: StandardMaterial3D
var _keys: Array = []  # [노드, 재질]
var _sw_keys: Array = []
var _lcd: Label3D
var _clock: Label3D
var _timer: Label3D
var _status: Label3D
var _ir_m: StandardMaterial3D
var _ir_l: Label3D
var _pg_node: Node3D
var _pg_l: Label3D
var _pg_r: Label3D
var _pg_no: Label3D
var _lamp_m: StandardMaterial3D
var _lamp_l: SpotLight3D
var _ic_m: StandardMaterial3D
var _ic_ch: Array = []
var _drw: Node3D

# --- 재질
var body_m := Mk.mat(Color("#1c1d20"), 0.55)
var panel_m := Mk.mat(Color("#2b2d31"), 0.42, 0.25)
var plate_m := Mk.mat(Color("#3a3d42"), 0.35, 0.5)
var top_m := Mk.mat(Color("#26282c"), 0.5)
var black_m := Mk.mat(Color("#121315"), 0.5)
var chrome_m := Mk.mat(Color("#c9cbcf"), 0.3, 0.8)
var ss_m := Mk.mat(Color("#b8bcc0"), 0.32, 0.85)
var white_m := Mk.mat(Color("#f3f2ee"), 0.6)
var paper_m := Mk.mat(Color("#f6f4ee"), 0.85)
var rubber_m := Mk.mat(Color("#2e2f31"), 0.85)
var ink := Color("#e9eef2")


func build() -> void:
	fl.fx["sm"] = self
	var kc: Dictionary = (a.get_script() as Script).get_script_constant_map()
	CUES = kc["CUES"]
	ANN = kc["ANN"]
	SRC = kc["SRC"]
	CAM_NAME = kc["CAM_NAME"]
	st = Node3D.new()
	add_child(st)
	live = Node3D.new()
	add_child(live)
	_body()
	_console()
	_hutch()
	_script_book()
	_intercom()
	_desk_lamp()
	_odds()
	_drawer()
	_wing_heads()
	Mk.merge(st)
	_cues()
	_keys_apply()
	_show_page()
	_displays()


# --- 돕는 것 ---------------------------------------------------------------------------------------

func _lampm(c: Color) -> StandardMaterial3D:
	var m := Mk.glow(c, 2.4).duplicate() as StandardMaterial3D
	m.set_meta("c", c)
	_lamp(m, false)
	return m


static func _lamp(m: StandardMaterial3D, on: bool, e := 2.4) -> void:
	var c: Color = m.get_meta("c", m.albedo_color)
	m.emission_enabled = on
	m.emission_energy_multiplier = e
	m.albedo_color = c if on else c.darkened(0.68)


## 이 노드 기준 자리 lp의 쓰는 곳 (yaw만 돈다)
func _use(id: String, size: Vector3, lp: Vector3) -> void:
	fl._usable("fx:sm:" + id, size, O + transform * lp, rad_to_deg(rotation.y))


## 고정 글 (새기거나 붙인 이름표): 가로 w, 세로 h 안에 맞춘다
func _tx(p: Node3D, s: String, at: Vector3, w: float, h: float, c: Color, flat := false, lit := true) -> Label3D:
	var l := Loft.text(p, s, at, w, h, c, Mk.font_b, 0.0, lit)
	if flat:
		l.rotation_degrees.x = -90.0
	return l


## 바뀌는 글 (화면): 글자 크기 고정
func _scr(p: Node3D, at: Vector3, px: int, c: Color, ps := 0.0006) -> Label3D:
	var l := fl._text(p, "", at, px, c, Mk.dot, ps, 0.0, false)
	return l


## 콘솔 면 노드 (기울어진 판 위, y = 0이 판 윗면, -z가 위쪽 · 무대 쪽)
func _slope(p: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(0, 1.07, -0.19)
	n.rotation_degrees.x = SLOPE
	p.add_child(n)
	return n


# --- 몸통 ------------------------------------------------------------------------------------------

func _body() -> void:
	# 양옆 판 (아래는 바퀴 받침), 무대 쪽 가림판, 아래 선반, 발 받침 봉
	for sx: float in [-1.0, 1.0]:
		Mk.box(st, Vector3(0.03, 0.88, 0.6), Vector3(sx * 0.565, 0.56, 0.0), body_m)
		Mk.box(st, Vector3(0.05, 0.04, 0.62), Vector3(sx * 0.555, 0.1, 0.0), black_m)
		for sz: float in [-1.0, 1.0]:
			# 잠금 바퀴: 포크 · 바퀴 · 발로 누르는 잠금
			Mk.box(st, Vector3(0.05, 0.012, 0.05), Vector3(sx * 0.53, 0.074, sz * 0.26), chrome_m)
			Mk.box(st, Vector3(0.036, 0.04, 0.008), Vector3(sx * 0.53, 0.05, sz * 0.26 - 0.016), chrome_m)
			Mk.box(st, Vector3(0.036, 0.04, 0.008), Vector3(sx * 0.53, 0.05, sz * 0.26 + 0.016), chrome_m)
			Mk.cyl(st, 0.034, 0.024, Vector3(sx * 0.53, 0.034, sz * 0.26), rubber_m, Vector3(90, 0, 0), -1.0, 16)
			Mk.box(st, Vector3(0.022, 0.006, 0.03), Vector3(sx * 0.53 - sx * 0.03, 0.06, sz * 0.26), Mk.mat(Color("#c8323d"), 0.5), Vector3(0, 0, sx * 12.0))
	Mk.box(st, Vector3(1.1, 0.88, 0.02), Vector3(0, 0.56, -0.29), body_m)
	Mk.box(st, Vector3(1.1, 0.025, 0.56), Vector3(0, 0.14, 0.0), body_m)
	Mk.cyl(st, 0.012, 1.1, Vector3(0, 0.3, 0.2), chrome_m, Vector3(0, 0, 90), -1.0, 12)
	# 책상 판 (쓰는 곳): 무광 검정 판 · 앞의 둥근 팔 받침
	Mk.soft(st, Vector3(1.16, 0.035, 0.38), Vector3(0, 0.9825, 0.12), top_m, 0.006)
	Mk.soft(st, Vector3(1.16, 0.04, 0.06), Vector3(0, 0.985, 0.3), Mk.mat(Color("#1a1b1d"), 0.45), 0.018)
	# 기운 콘솔: 앞 턱 · 뒤 벽 · 옆 볼 (위 선반까지)
	Mk.box(st, Vector3(1.1, 0.03, 0.02), Vector3(0, 1.0, -0.06), panel_m)
	Mk.box(st, Vector3(1.1, 0.16, 0.02), Vector3(0, 1.06, -0.31), body_m)
	for sx: float in [-1.0, 1.0]:
		Mk.box(st, Vector3(0.025, 0.33, 0.27), Vector3(sx * 0.5675, 1.135, -0.185), body_m)
	var cs := _slope(st)
	Mk.box(cs, Vector3(1.11, 0.02, 0.3), Vector3(0, -0.01, 0), panel_m)
	# 콘솔 판의 칸 나누는 띠
	for x: float in [-0.095, 0.115]:
		Mk.box(cs, Vector3(0.006, 0.002, 0.28), Vector3(x, 0.001, 0), black_m)
	# 아래로 떨어지는 줄 (인터컴 · 큐 등 · 전원), 바닥에서 한 번 감는다
	var cab := Mk.mat(Color("#141416"), 0.7)
	for i in 3:
		var x := -0.2 + i * 0.07
		Mk.tube(st, [Vector3(x, 0.9, -0.3), Vector3(x, 0.4, -0.32), Vector3(x + 0.02, 0.05, -0.36), Vector3(x + 0.12, 0.01, -0.42)], 0.006, cab)
	# 무대 쪽 면의 이름판
	Mk.box(st, Vector3(0.28, 0.06, 0.002), Vector3(0, 0.8, -0.301), white_m)
	_tx(st, "무대 감독", Vector3(0, 0.8, -0.3025), 0.24, 0.04, Color("#2b2723")).rotation_degrees.y = 180.0
	fl._block(Vector3(1.16, 1.62, 0.62), O + transform * Vector3(0, 0.81, 0), rad_to_deg(rotation.y))


# --- 콘솔 ------------------------------------------------------------------------------------------

func _console() -> void:
	var cs := _slope(st)
	var lv := _slope(live)
	# 왼쪽: 큐 등 판 (여섯 줄)
	Mk.box(cs, Vector3(0.44, 0.004, 0.27), Vector3(-0.318, 0.002, 0), plate_m)
	_tx(cs, "큐 등", Vector3(-0.318, 0.0045, -0.122), 0.1, 0.018, Color("#c9ced4"), true)
	for i in 6:
		var cx := -0.505 + i * 0.075
		_tx(cs, str(i + 1), Vector3(cx, 0.0045, -0.098), 0.02, 0.014, Color("#9aa1a8"), true)
		for j in 2:
			var z := -0.07 + j * 0.042
			Mk.cyl(cs, 0.0155, 0.006, Vector3(cx, 0.005, z), chrome_m, Vector3.ZERO, -1.0, 16)
			var m := _lampm(Color("#ff3b30") if j == 0 else Color("#34c759"))
			Mk.cyl(lv, 0.012, 0.01, Vector3(cx, 0.009, z), m, Vector3.ZERO, 0.011, 16)
			(_red if j == 0 else _grn).append(m)
		# 스위치: 받침 판 · 둥근 목 · 움직이는 막대
		Mk.box(cs, Vector3(0.03, 0.004, 0.042), Vector3(cx, 0.006, 0.03), chrome_m)
		Mk.cyl(cs, 0.008, 0.01, Vector3(cx, 0.012, 0.03), chrome_m, Vector3.ZERO, -1.0, 12)
		var pv := Node3D.new()
		pv.position = Vector3(cx, 0.016, 0.03)
		lv.add_child(pv)
		Mk.cyl(pv, 0.0035, 0.032, Vector3(0, 0.016, 0), ss_m, Vector3.ZERO, 0.0045, 10)
		Mk.sph(pv, 0.006, Vector3(0, 0.033, 0), ss_m, Vector3.ONE, 10)
		_lever.append(pv)
		# 이름 띠 (흰 바탕에 검은 글)
		Mk.box(cs, Vector3(0.066, 0.002, 0.024), Vector3(cx, 0.005, 0.09), white_m)
		_tx(cs, DEPTS[i], Vector3(cx, 0.0062, 0.09), 0.058, 0.016, Color("#1f2226"), true)
		_use("cue:%d" % i, Vector3(0.068, 0.07, 0.24), _slope_at(Vector3(cx, 0.02, 0.0)))
	# 가운데: 큰 GO 단추 · 초시계 단추 둘
	Mk.box(cs, Vector3(0.19, 0.004, 0.27), Vector3(0.01, 0.002, 0), plate_m)
	Mk.cyl(cs, 0.048, 0.012, Vector3(0.01, 0.008, -0.055), black_m, Vector3.ZERO, -1.0, 28)
	Mk.cyl(cs, 0.043, 0.014, Vector3(0.01, 0.01, -0.055), chrome_m, Vector3.ZERO, -1.0, 28)
	_go_cap = Node3D.new()
	_go_cap.position = Vector3(0.01, 0.017, -0.055)
	lv.add_child(_go_cap)
	_go_m = _lampm(Color("#2fd06a"))
	Mk.cyl(_go_cap, 0.036, 0.018, Vector3(0, 0.009, 0), _go_m, Vector3.ZERO, 0.033, 28)
	_tx(_go_cap, "GO", Vector3(0, 0.0185, 0), 0.04, 0.022, Color("#0d3d1d"), true)
	_use("go", Vector3(0.1, 0.07, 0.1), _slope_at(Vector3(0.01, 0.02, -0.055)))
	var swn := ["시작 · 멈춤", "0으로"]
	for i in 2:
		var x := -0.03 + i * 0.08
		Mk.box(cs, Vector3(0.05, 0.006, 0.04), Vector3(x, 0.005, 0.045), black_m)
		var key := Node3D.new()
		key.position = Vector3(x, 0.009, 0.045)
		lv.add_child(key)
		var m := _lampm(Color("#ffb340") if i == 0 else Color("#e8ecef"))
		Mk.box(key, Vector3(0.042, 0.01, 0.032), Vector3(0, 0.004, 0), m)
		_sw_keys.append([key, m])
		_tx(cs, swn[i], Vector3(x, 0.0045, 0.09), 0.07, 0.013, Color("#c9ced4"), true)
		_use("sw" if i == 0 else "swr", Vector3(0.06, 0.06, 0.07), _slope_at(Vector3(x, 0.02, 0.055)))
	_tx(cs, "초시계", Vector3(0.01, 0.0045, 0.012), 0.06, 0.013, Color("#9aa1a8"), true)
	# 오른쪽: 단추 넷 (무대 뒤 호출 · 안내 방송 · 객석 등 · 공연 중) 과 작은 글 화면
	Mk.box(cs, Vector3(0.42, 0.004, 0.27), Vector3(0.33, 0.002, 0), plate_m)
	var kn := ["무대 뒤\n호출", "객석\n안내 방송", "객석 등", "공연 중\n등"]
	var kc := [Color("#ffb340"), Color("#4c9be8"), Color("#fff0c8"), Color("#ff3b30")]
	var ka := ["call", "ann", "house", "air"]
	for i in 4:
		var x := 0.18 + i * 0.1
		_tx(cs, kn[i], Vector3(x, 0.0045, -0.1), 0.08, 0.03, Color("#c9ced4"), true)
		Mk.box(cs, Vector3(0.078, 0.008, 0.078), Vector3(x, 0.006, -0.035), black_m)
		var key := Node3D.new()
		key.position = Vector3(x, 0.01, -0.035)
		lv.add_child(key)
		var m := _lampm(kc[i])
		Mk.soft(key, Vector3(0.066, 0.014, 0.066), Vector3(0, 0.005, 0), m, 0.004)
		_keys.append([key, m])
		_use(ka[i], Vector3(0.09, 0.07, 0.11), _slope_at(Vector3(x, 0.02, -0.04)))
	Mk.box(cs, Vector3(0.36, 0.006, 0.07), Vector3(0.33, 0.005, 0.075), black_m)
	Mk.box(cs, Vector3(0.34, 0.002, 0.056), Vector3(0.33, 0.0085, 0.075), Mk.mat(Color("#0d1a12"), 0.3))
	_lcd = _scr(lv, Vector3(0.175, 0.0105, 0.075), 26, Color("#8fe3a8"), 0.0005)
	_lcd.rotation_degrees.x = -90.0
	_lcd.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_lcd.line_spacing = 1.0


## 콘솔 면 위 자리를 이 노드 기준으로
func _slope_at(p: Vector3) -> Vector3:
	var t := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(SLOPE)), Vector3(0, 1.07, -0.19))
	return t * p


# --- 위 선반: 화면 둘 · 시계 ----------------------------------------------------------------------------

func _hutch() -> void:
	Mk.box(st, Vector3(1.16, 0.025, 0.24), Vector3(0, 1.3125, -0.215), body_m)
	Mk.box(st, Vector3(1.16, 0.006, 0.01), Vector3(0, 1.3, -0.092), Mk.mat(Color("#3a3d42"), 0.35, 0.5))
	# 무대 화면 (PGM) 과 적외선 화면
	_ir_m = StandardMaterial3D.new()
	_ir_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ir_m.albedo_color = Color(0.62, 0.74, 0.64)
	for i in 2:
		var mx := -0.36 if i == 0 else 0.36
		var k := Node3D.new()
		k.position = Vector3(mx, 1.465, -0.22)
		k.rotation_degrees.x = -8.0
		st.add_child(k)
		Mk.box(k, Vector3(0.36, 0.215, 0.026), Vector3(0, 0, 0), black_m)
		Mk.box(k, Vector3(0.12, 0.08, 0.02), Vector3(0, 0, -0.022), black_m)
		Mk.box(st, Vector3(0.05, 0.13, 0.03), Vector3(mx, 1.38, -0.25), black_m)
		Mk.box(st, Vector3(0.16, 0.008, 0.12), Vector3(mx, 1.329, -0.23), black_m)
		var q := QuadMesh.new()
		q.size = Vector2(0.336, 0.189)
		var sk := Node3D.new()
		sk.transform = k.transform
		live.add_child(sk)
		Mk.part(sk, q, Vector3(0, 0.006, 0.0145), a._pgm_m if i == 0 else _ir_m)
		# 아래 이름 띠
		Mk.box(k, Vector3(0.36, 0.016, 0.004), Vector3(0, -0.1, 0.014), Mk.mat(Color("#0b0c0e"), 0.5))
		if i == 0:
			_tx(k, "무대 · PGM", Vector3(0, -0.1, 0.0165), 0.1, 0.011, Color("#8fd7a6"), false, false)
		else:
			_ir_l = _scr(sk, Vector3(0, -0.1, 0.0165), 18, Color("#8fd7a6"), 0.0005)
		# 빨간 탤리 점
		Mk.cyl(k, 0.004, 0.003, Vector3(0.16, -0.1, 0.0165), Mk.glow(Color("#ff3b30"), 1.6), Vector3(90, 0, 0), -1.0, 10)
	_use("mon", Vector3(0.38, 0.24, 0.07), Vector3(0.36, 1.465, -0.2))
	# 가운데 시계 상자: 지금 시각 · 초시계 · 오늘 공연
	Mk.soft(st, Vector3(0.3, 0.2, 0.08), Vector3(0, 1.425, -0.2), black_m, 0.008)
	Mk.box(st, Vector3(0.28, 0.18, 0.002), Vector3(0, 1.425, -0.159), Mk.mat(Color("#070708"), 0.25))
	_clock = _scr(live, Vector3(0, 1.488, -0.157), 40, Color("#ffd9a0"))
	_timer = fl._text(live, "00:00:00", Vector3(0, 1.43, -0.157), 64, Color("#ff4a3d"), Mk.dot_b, 0.0006, 0.0, false)
	_status = _scr(live, Vector3(0, 1.365, -0.157), 20, Color("#a6c8e0"), 0.00045)
	# 선반 앞 모서리의 붙임 쪽지
	var notes := [[-0.12, Color("#f6e27a"), -4.0], [0.13, Color("#f7b4c6"), 3.0]]
	for n: Array in notes:
		Mk.box(st, Vector3(0.05, 0.05, 0.002), Vector3(float(n[0]), 1.295, -0.085), Mk.mat(n[1], 0.85), Vector3(0, 0, float(n[2])))


# --- 대본 철 --------------------------------------------------------------------------------------------

func _script_book() -> void:
	var bk := Node3D.new()
	bk.position = Vector3(-0.06, 1.0, 0.13)
	bk.rotation_degrees.y = 2.0
	st.add_child(bk)
	Mk.box(bk, Vector3(0.46, 0.008, 0.27), Vector3(0, 0.004, 0), black_m)
	for sx: float in [-1.0, 1.0]:
		Mk.box(bk, Vector3(0.212, 0.018, 0.245), Vector3(sx * 0.113, 0.017, 0), paper_m, Vector3(0, 0, sx * 1.5))
	# 고리 셋
	for z: float in [-0.08, 0.0, 0.08]:
		Mk.cyl(bk, 0.012, 0.004, Vector3(0, 0.03, z), chrome_m, Vector3(0, 90, 90), -1.0, 12)
	# 색 붙임표 (큐 표시)
	var tabs := [Color("#f2c14e"), Color("#e4572e"), Color("#4c9be8"), Color("#7bd389")]
	for i in 4:
		Mk.box(bk, Vector3(0.022, 0.003, 0.03), Vector3(0.232, 0.022, -0.09 + i * 0.055), Mk.mat(tabs[i], 0.5))
	Mk.cyl(bk, 0.004, 0.15, Vector3(-0.03, 0.03, 0.15), Mk.mat(Color("#f2c14e"), 0.5), Vector3(0, 20, 90), -1.0, 6)
	Mk.cyl(bk, 0.0045, 0.13, Vector3(0.05, 0.03, 0.16), Mk.mat(Color("#2a6fd6"), 0.4), Vector3(0, -15, 90), -1.0, 6)
	# 글 (바뀌는 쪽): 왼쪽 쪽 대사, 오른쪽 쪽 큐 표시, 쪽 번호
	var lb := Node3D.new()
	lb.transform = bk.transform
	live.add_child(lb)
	_pg_l = fl._text(lb, "", Vector3(-0.113, 0.0275, -0.005), 20, Color("#2b2723"), Mk.dot, 0.0004, 0.0, true)
	_pg_l.rotation_degrees.x = -90.0
	_pg_r = fl._text(lb, "", Vector3(0.113, 0.0275, -0.005), 20, Color("#2b2723"), Mk.dot, 0.0004, 0.0, true)
	_pg_r.rotation_degrees.x = -90.0
	_pg_no = fl._text(lb, "", Vector3(0.19, 0.0275, 0.105), 18, Color("#6a6f75"), Mk.dot, 0.0004, 0.0, true)
	_pg_no.rotation_degrees.x = -90.0
	# 넘어가는 종이 (넘길 때만 보인다): 등에서 돈다
	_pg_node = Node3D.new()
	_pg_node.position = Vector3(0, 0.027, 0)
	lb.add_child(_pg_node)
	Mk.box(_pg_node, Vector3(0.21, 0.0015, 0.24), Vector3(0.107, 0, 0), paper_m)
	_pg_node.visible = false
	_use("page", Vector3(0.46, 0.08, 0.27), bk.position + Vector3(0, 0.03, 0))


# --- 인터컴 주국 ------------------------------------------------------------------------------------------

func _intercom() -> void:
	var k := Node3D.new()
	k.position = Vector3(0.42, 1.0, 0.115)
	k.rotation_degrees.y = -6.0
	st.add_child(k)
	Mk.soft(k, Vector3(0.21, 0.07, 0.16), Vector3(0, 0.035, 0), Mk.mat(Color("#2b2d31"), 0.4, 0.2), 0.008)
	Mk.box(k, Vector3(0.19, 0.002, 0.14), Vector3(0, 0.071, 0), Mk.mat(Color("#383b40"), 0.35, 0.4))
	# 스피커 구멍 판
	for r in 5:
		for c in 6:
			Mk.cyl(k, 0.0035, 0.002, Vector3(-0.075 + c * 0.012, 0.0725, -0.05 + r * 0.012), black_m, Vector3.ZERO, -1.0, 6)
	# 채널 단추 넷 (조명실 · 음향 · 무대 · 영상) 과 위 작은 등
	var chn := ["조명", "음향", "무대", "영상"]
	var kl := Node3D.new()
	kl.transform = k.transform
	live.add_child(kl)
	for i in 4:
		var x := 0.012 + i * 0.022
		Mk.box(k, Vector3(0.017, 0.008, 0.02), Vector3(x, 0.075, -0.02), Mk.mat(Color("#55585d"), 0.4))
		var m := _lampm(Color("#ffb340"))
		Mk.cyl(kl, 0.0035, 0.004, Vector3(x, 0.074, -0.045), m, Vector3.ZERO, -1.0, 8)
		_ic_ch.append(m)
		_tx(k, chn[i], Vector3(x, 0.0725, 0.0), 0.02, 0.008, Color("#c9ced4"), true)
	# 말하기 단추 (켜지면 빨강) · 소리 손잡이
	_ic_m = _lampm(Color("#ff4a3d"))
	Mk.soft(kl, Vector3(0.06, 0.012, 0.03), Vector3(0.045, 0.076, 0.045), _ic_m, 0.004)
	_tx(k, "말하기", Vector3(0.045, 0.0725, 0.066), 0.04, 0.009, Color("#c9ced4"), true)
	Mk.cyl(k, 0.014, 0.018, Vector3(-0.065, 0.08, 0.045), black_m, Vector3.ZERO, 0.012, 16)
	Mk.box(k, Vector3(0.002, 0.003, 0.01), Vector3(-0.065, 0.09, 0.04), white_m)
	# 구즈넥 마이크
	Mk.cyl(k, 0.012, 0.012, Vector3(-0.06, 0.076, -0.055), chrome_m, Vector3.ZERO, -1.0, 12)
	Mk.tube(k, [Vector3(-0.06, 0.08, -0.055), Vector3(-0.06, 0.2, -0.04), Vector3(-0.09, 0.27, 0.02), Vector3(-0.13, 0.27, 0.08)], 0.0045, black_m)
	Mk.sph(k, 0.014, Vector3(-0.14, 0.268, 0.095), Mk.fabric(Color("#202124")), Vector3(1, 1, 1.5), 10)
	Mk.cyl(k, 0.005, 0.004, Vector3(-0.06, 0.21, -0.038), _lampm(Color("#ff4a3d")), Vector3.ZERO, -1.0, 8)
	_use("ic", Vector3(0.22, 0.12, 0.17), k.position + Vector3(0, 0.05, 0))


# --- 파란 구즈넥 등 ----------------------------------------------------------------------------------------

func _desk_lamp() -> void:
	# 선반 왼쪽 앞에 물린 집게, 굽은 목, 대본 위로 향한 머리
	Mk.box(st, Vector3(0.05, 0.056, 0.05), Vector3(-0.52, 1.3, -0.11), black_m)
	Mk.cyl(st, 0.008, 0.03, Vector3(-0.52, 1.27, -0.11), chrome_m, Vector3.ZERO, -1.0, 10)
	Mk.tube(st, [Vector3(-0.52, 1.32, -0.11), Vector3(-0.51, 1.43, -0.06), Vector3(-0.44, 1.47, 0.03), Vector3(-0.33, 1.43, 0.07)], 0.0055, black_m)
	var head_at := Vector3(-0.31, 1.415, 0.075)
	var aim := Vector3(-0.08, 1.0, 0.13)
	var hd := Node3D.new()
	hd.transform = Transform3D(Basis.looking_at(aim - head_at), head_at)
	live.add_child(hd)
	# 머리: 원통 갓 (뒤쪽이 좁다), 앞 렌즈 (켜지면 파랗게)
	Mk.cyl(hd, 0.022, 0.08, Vector3(0, 0, -0.01), black_m, Vector3(90, 0, 0), 0.014, 16)
	_lamp_m = _lampm(Color("#4a6cf0"))
	Mk.cyl(hd, 0.019, 0.003, Vector3(0, 0, -0.051), _lamp_m, Vector3(90, 0, 0), -1.0, 16)
	_lamp_l = SpotLight3D.new()
	_lamp_l.position = Vector3(0, 0, -0.06)
	_lamp_l.light_color = Color(0.42, 0.52, 1.0)
	_lamp_l.light_energy = 0.5
	_lamp_l.spot_range = 1.1
	_lamp_l.spot_angle = 34.0
	_lamp_l.spot_attenuation = 0.8
	_lamp_l.shadow_enabled = false
	hd.add_child(_lamp_l)
	_use("lamp", Vector3(0.09, 0.09, 0.09), head_at)


# --- 그 밖의 작은 것: 연필 통 · 바닥 테이프 · 손전등 · 헤드셋 ----------------------------------------------------

func _odds() -> void:
	# 연필 통
	Mk.cyl(st, 0.028, 0.08, Vector3(-0.5, 1.04, 0.22), Mk.mat(Color("#3a3d42"), 0.4, 0.5), Vector3.ZERO, -1.0, 18)
	var pc := [Color("#f2c14e"), Color("#e4572e"), Color("#2a6fd6")]
	for i in 3:
		var t := i * TAU / 3.0
		Mk.cyl(st, 0.0035, 0.15, Vector3(-0.5 + cos(t) * 0.01, 1.1, 0.22 + sin(t) * 0.01), Mk.mat(pc[i], 0.5), Vector3(sin(t) * 8.0, 0, cos(t) * 8.0), -1.0, 6)
	# 바닥 표시 테이프 (색 셋) 를 고리에 꿴 것
	var tc := [Color("#f2c14e"), Color("#4c9be8"), Color("#e85d9a")]
	for i in 3:
		Mk.cyl(st, 0.032, 0.018, Vector3(-0.42 + i * 0.012, 1.02 + i * 0.002, 0.03 + i * 0.03), Mk.mat(tc[i], 0.55), Vector3(0, 0, 0), 0.032, 20)
		Mk.cyl(st, 0.02, 0.0185, Vector3(-0.42 + i * 0.012, 1.02 + i * 0.002, 0.03 + i * 0.03), Mk.mat(Color("#d9c9a8"), 0.8), Vector3.ZERO, -1.0, 14)
	# 손전등 (책상 앞쪽에 눕혀 둠)
	Mk.cyl(st, 0.013, 0.14, Vector3(0.22, 1.013, 0.24), black_m, Vector3(0, 0, 90), -1.0, 12)
	Mk.cyl(st, 0.017, 0.03, Vector3(0.3, 1.017, 0.24), black_m, Vector3(0, 0, 90), -1.0, 12)
	# 오른쪽 볼에 건 헤드셋
	Mk.box(st, Vector3(0.012, 0.05, 0.012), Vector3(0.586, 0.86, 0.1), ss_m)
	var hs: Array = []
	for i in 13:
		var t := PI * i / 12.0
		hs.append(Vector3(0.61, 0.86 - sin(t) * 0.09, 0.1 + cos(t) * 0.08))
	Mk.tube(st, hs, 0.008, black_m)
	for sz: float in [-1.0, 1.0]:
		Mk.cyl(st, 0.04, 0.025, Vector3(0.61, 0.86, 0.1 + sz * 0.085), Mk.mat(Color("#2a2b2e"), 0.6), Vector3(90, 0, 0), -1.0, 14)
	Mk.tube(st, [Vector3(0.61, 0.86, 0.19), Vector3(0.625, 0.8, 0.22), Vector3(0.625, 0.75, 0.18)], 0.004, black_m)
	# 왼쪽 볼에 붙인 진행 순서표
	Mk.box(st, Vector3(0.002, 0.28, 0.2), Vector3(-0.581, 0.68, 0.05), paper_m)
	var ro := _tx(st, "진행 순서\n\n1  입장\n2  곧 시작 · 객석 반\n3  객석 끄기\n4  무대 밝게\n5  핀 조명\n6  인사\n7  퇴장", Vector3(-0.5825, 0.68, -0.035), 0.17, 0.25, Color("#2b2723"))
	ro.rotation_degrees.y = -90.0
	ro.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


# --- 서랍 (책상 판 아래 오른쪽, 사람 쪽으로 나온다) ---------------------------------------------------------------

func _drawer() -> void:
	Mk.box(st, Vector3(0.42, 0.012, 0.36), Vector3(0.33, 0.84, 0.12), body_m)
	_drw = Node3D.new()
	_drw.position = Vector3(0.33, 0.85, 0.12)
	live.add_child(_drw)
	Mk.box(_drw, Vector3(0.4, 0.1, 0.012), Vector3(0, 0.05, 0.174), body_m)
	Mk.box(_drw, Vector3(0.38, 0.008, 0.34), Vector3(0, 0.004, 0), panel_m)
	for sx: float in [-1.0, 1.0]:
		Mk.box(_drw, Vector3(0.008, 0.07, 0.34), Vector3(sx * 0.19, 0.035, 0), panel_m)
	Mk.box(_drw, Vector3(0.38, 0.07, 0.008), Vector3(0, 0.035, -0.166), panel_m)
	Mk.box(_drw, Vector3(0.14, 0.012, 0.016), Vector3(0, 0.055, 0.188), chrome_m)
	# 안에 든 것: 연필 몇 자루, 바닥 테이프 롤, 야광 테이프, 건전지 묶음, 여분 대본 쪽지
	for i in 4:
		Mk.cyl(_drw, 0.0035, 0.15, Vector3(-0.15 + i * 0.012, 0.012, 0.05), Mk.mat([Color("#f2c14e"), Color("#2a6fd6"), Color("#e4572e"), Color("#f2c14e")][i], 0.5), Vector3(90, 0, 0), -1.0, 6)
	Mk.cyl(_drw, 0.035, 0.024, Vector3(-0.02, 0.02, 0.06), Mk.mat(Color("#7bd389"), 0.55), Vector3.ZERO, 0.035, 18)
	Mk.cyl(_drw, 0.03, 0.02, Vector3(0.07, 0.018, 0.08), Mk.glow(Color("#c8f5c0"), 0.5), Vector3.ZERO, 0.03, 18)
	for i in 4:
		Mk.cyl(_drw, 0.007, 0.05, Vector3(0.12 + i * 0.015, 0.009, -0.05), Mk.mat(Color("#2b2d31") if i % 2 == 0 else Color("#c79b3c"), 0.4, 0.3), Vector3(90, 0, 0), -1.0, 8)
	Mk.box(_drw, Vector3(0.2, 0.01, 0.14), Vector3(-0.06, 0.009, -0.08), paper_m, Vector3(0, 6, 0))
	_use("drw", Vector3(0.4, 0.1, 0.08), Vector3(0.33, 0.9, 0.31))


# --- 날개의 큐 등 받는 쪽 (막 뒤 벽, 무대 쪽을 본다) -----------------------------------------------------------

func _wing_heads() -> void:
	# 이 노드 밖 (문화회관 기준) 에 둔다: 부모 (무대 뒤) 의 자리로. 합쳐도 등 재질은 따로 남는다
	var wk := Node3D.new()
	get_parent().add_child(wk)
	for sx: float in [-1.0, 1.0]:
		var k := Node3D.new()
		k.position = Vector3(sx * 7.32, 1.0 + 1.75, -4.401)
		k.rotation_degrees.y = 180.0
		wk.add_child(k)
		Mk.box(k, Vector3(0.11, 0.22, 0.05), Vector3(0, 0, 0.025), black_m)
		Mk.box(k, Vector3(0.012, 0.06, 0.02), Vector3(0, 0.13, 0.01), ss_m)
		var pair: Array = []
		for j in 2:
			var y := 0.05 - j * 0.07
			Mk.cyl(k, 0.032, 0.03, Vector3(0, y, 0.06), black_m, Vector3(90, 0, 0), 0.036, 18)
			var m := _lampm(Color("#ff3b30") if j == 0 else Color("#34c759"))
			Mk.cyl(k, 0.026, 0.004, Vector3(0, y, 0.0755), m, Vector3(90, 0, 0), -1.0, 18)
			pair.append(m)
		_tx(k, "큐 · " + ("왼쪽" if sx < 0.0 else "오른쪽"), Vector3(0, -0.085, 0.0505), 0.09, 0.016, Color("#e9eef2"))
		_wing.append(pair)
	Mk.merge(wk)


# --- 상태를 보이게 ---------------------------------------------------------------------------------------

func _cues() -> void:
	var on := _blink < 0.5
	for i in 6:
		var s := int(cue_st[i])
		var t := float(cue_t[i])
		var red := s == 1 and (t <= 0.0 or on)
		var grn := s == 2
		_lamp(_red[i], red)
		_lamp(_grn[i], grn)
		(_lever[i] as Node3D).rotation_degrees.x = -28.0 if s == 1 else 28.0
		if i == 3 or i == 4:
			var w: Array = _wing[i - 3]
			_lamp(w[0], red)
			_lamp(w[1], grn)


func _keys_apply() -> void:
	var lit := [_key_t[0] > 0.0, a.ann >= 0, float(a.lv_to.house) < 0.99, bool(a.on_air)]
	for i in 4:
		_lamp(_keys[i][1], bool(lit[i]) or _key_t[i] > 0.0, 1.6)
		(_keys[i][0] as Node3D).position.y = 0.007 if _key_t[i] > 0.0 else 0.01
	_lamp(_sw_keys[0][1], sw_run, 1.4)
	_lamp(_sw_keys[1][1], false)
	var standby := cue_st.has(1)
	_lamp(_go_m, standby and _blink < 0.5, 2.0)
	_lamp(_lamp_m, lamp_on, 2.2)
	_lamp_l.visible = lamp_on
	_lamp(_ic_m, _ic_t > 0.0)
	for i in 4:
		_lamp(_ic_ch[i], _ic_t > 0.0, 1.4)


func _sw_now() -> float:
	return sw_acc + ((Time.get_ticks_msec() - sw_from) / 1000.0 if sw_run else 0.0)


func _displays() -> void:
	var t := Time.get_datetime_dict_from_system()
	_clock.text = "%02d:%02d:%02d" % [int(t.hour), int(t.minute), int(t.second)]
	var s := int(_sw_now())
	_timer.text = "%02d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	_status.text = _show_line()
	var nq: int = 0 if int(a.cue) >= CUES.size() - 1 else int(a.cue) + 1
	_lcd.text = "다음 조명 큐 %d %s\n다음 호출 %s · 안내 %s\n객석 등 %d%%" % [nq + 1, str(CUES[nq][0]), str(CALLS[call_i][0]), str(ANN[ann_i][0]), roundi(float(a.lv.house) * 100.0)]
	_ir_l.text = "적외선 · " + str(CAM_NAME[mon])
	_ir_m.albedo_texture = a.src_tex(mon)


## 오늘 대강당 공연: 지금 하는 것이나 다음 것
func _show_line() -> String:
	var now := Show.now_min()
	var next: Dictionary = {}
	for sh: Dictionary in Show.today(Show.weekday()):
		if int(sh.hall) != 0:
			continue
		var ph := Show.stage_of(sh, now)
		if ph != "":
			return "%s %s · %s" % [Show.title_of(sh), Show.hhmm(float(sh.at)), str(PH_NAME.get(ph, ""))]
		if float(sh.at) > now and next.is_empty():
			next = sh
	if next.is_empty():
		return "오늘 대강당 공연은 다 끝났어요"
	var left := int(float(next.at) - now)
	return "다음 %s %s · %d시간 %d분 전" % [Show.title_of(next), Show.hhmm(float(next.at)), left / 60, left % 60] if left >= 60 else "다음 %s %s · %d분 전" % [Show.title_of(next), Show.hhmm(float(next.at)), left]


func _show_page() -> void:
	var lines := ["", "", "", "", "", ""]
	var sd := page * 7
	var words := ["(불이 천천히 밝아진다)", "곰: 눈이 와!", "토끼: 목도리를 두고 왔어.", "(피아노가 들어온다)", "곰: 같이 두르자.", "(바람 소리)", "토끼: 저기 불빛 좀 봐.", "(둘이 걸어 나간다)", "곰: 조금만 더 가자.", "(막 뒤에서 종소리)"]
	for i in 6:
		lines[i] = words[(sd + i * 3) % words.size()]
	_pg_l.text = "\n".join(lines)
	var nq: int = (page - 12) % CUES.size()
	_pg_r.text = "● 조명 큐 %d\n  %s\n\n● 음향 대기\n  배경 음악\n\n● 막 · 왼쪽 등장" % [nq + 1, str(CUES[nq][0])]
	_pg_no.text = "%d쪽" % page


# --- 쓰기 ------------------------------------------------------------------------------------------

func fx_prompt(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := p[3] if p.size() > 3 else ""
	match act:
		"cue":
			var i := int(arg)
			match int(cue_st[i]):
				1:
					return "%s 큐 가! · %s" % [DEPTS[i], _what(i)]
				_:
					return "%s 큐 등 대기 켜기" % DEPTS[i]
		"go":
			return "GO · 대기한 큐 모두 보내기" if cue_st.has(1) else "GO · 먼저 큐 등을 대기로 켜요"
		"sw":
			return "초시계 멈추기" if sw_run else "초시계 시작"
		"swr":
			return "초시계 0으로"
		"call":
			return "무대 뒤 호출 · %s" % str(CALLS[call_i][0])
		"ann":
			return "객석 안내 방송 · %s" % str(ANN[ann_i][0])
		"house":
			return "객석 등 %s" % _house_next()[1]
		"air":
			return "공연 중 등 끄기" if a.on_air else "공연 중 등 켜기"
		"page":
			return "대본 넘기기 · %d쪽" % (page + 1)
		"ic":
			return "인터컴 전체 호출"
		"lamp":
			return "파란 작업등 끄기" if lamp_on else "파란 작업등 켜기"
		"mon":
			return "적외선 화면 카메라 바꾸기"
		"drw":
			return "서랍 닫기" if drw_open else "서랍 열기"
	return ""


## "가"를 보내면 그 부서가 하는 일
func _what(i: int) -> String:
	match i:
		0:
			var nq: int = 0 if int(a.cue) >= CUES.size() - 1 else int(a.cue) + 1
			return "조명 큐 %d %s" % [nq + 1, str(CUES[nq][0])]
		1:
			return "배경 음악 멈추기" if a.bgm_on else "배경 음악 틀기"
		2:
			return "막 열기" if float(a.curtain_to) > 0.5 else "막 닫기"
		3:
			return "왼쪽에서 등장"
		4:
			return "오른쪽에서 등장"
		5:
			return "영상 %s로" % str(SRC[(int(a.pgm) + 1) % (CAM_NAME.size() + 1)])
	return ""


## 객석 등: 켜짐 → 반 → 끄기 → 켜짐
func _house_next() -> Array:
	var h := float(a.lv_to.house)
	if h > 0.75:
		return [0.5, "반으로 줄이기"]
	if h > 0.25:
		return [0.0, "끄기"]
	return [1.0, "켜기"]


func fx_use(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := p[3] if p.size() > 3 else ""
	var s := ""
	match act:
		"cue":
			var i := int(arg)
			if int(cue_st[i]) == 1:
				s = _go(i)
			else:
				cue_st[i] = 1
				cue_t[i] = 1.2
				Sfx.play("click", -6.0, 1.1)
				s = "%s 큐 대기 · 받는 쪽에 빨간 등이 깜빡여요" % DEPTS[i]
		"go":
			if not cue_st.has(1):
				Sfx.play("tap", -10.0, 0.8)
				s = "대기한 큐가 없어요 · 왼쪽 큐 등 스위치로 먼저 대기를 켜요"
			else:
				var done: Array = []
				for i in 6:
					if int(cue_st[i]) == 1:
						done.append(_go(i))
				s = "GO · " + " · ".join(done)
			var tw := create_tween()
			tw.tween_property(_go_cap, "position:y", 0.009, 0.06)
			tw.tween_property(_go_cap, "position:y", 0.017, 0.15)
			Sfx.play("clunk", -10.0, 1.3)
		"sw":
			if sw_run:
				sw_acc = _sw_now()
				sw_run = false
				s = "초시계를 멈췄어요 · %s" % _timer.text
			else:
				sw_from = Time.get_ticks_msec()
				sw_run = true
				s = "초시계를 시작했어요"
			Sfx.play("tap", -8.0)
		"swr":
			sw_acc = 0.0
			sw_from = Time.get_ticks_msec()
			Sfx.play("tap", -8.0, 1.2)
			s = "초시계를 0으로 돌렸어요"
		"call":
			var c: Array = CALLS[call_i]
			call_i = (call_i + 1) % CALLS.size()
			_key_t[0] = 2.5
			Sfx.play("pa_in", -12.0)
			s = "[무대 뒤 호출] " + str(c[1])
		"ann":
			a.announce(ann_i)
			s = "객석 안내 방송 · %s" % str(ANN[ann_i][0])
			ann_i = (ann_i + 1) % ANN.size()
			Sfx.play("click", -8.0)
		"house":
			var hn := _house_next()
			a.lv_to["house"] = float(hn[0])
			a.fade = 3.0
			Sfx.play("click", -8.0)
			s = "객석 등을 %s" % ["껐어요", "반으로 줄였어요", "켰어요"][int(float(hn[0]) * 2.0)]
		"air":
			a.set_air(not a.on_air)
			Sfx.play("click", -8.0)
			s = "문 위 '공연 중' 등을 켰어요" if a.on_air else "문 위 '공연 중' 등을 껐어요"
		"page":
			s = _turn()
		"ic":
			_ic_t = 2.2
			Sfx.play("click", -6.0, 0.9)
			var q := int(a.cue)
			s = "인터컴 · 조명: %s · 음향: %s · 영상: %s 나가요" % ["큐 %d %s" % [q + 1, str(CUES[q][0])] if q >= 0 else "준비됐어요", "음악 나오는 중" if a.bgm_on else "준비됐어요", str(SRC[int(a.pgm)])]
		"lamp":
			lamp_on = not lamp_on
			Sfx.play("lamp", -8.0)
			s = "파란 작업등을 켰어요" if lamp_on else "파란 작업등을 껐어요"
		"mon":
			mon = (mon + 1) % CAM_NAME.size()
			Sfx.play("click", -10.0)
			s = "적외선 화면 · " + str(CAM_NAME[mon])
		"drw":
			drw_open = not drw_open
			create_tween().tween_property(_drw, "position:z", 0.12 + (0.26 if drw_open else 0.0), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			Sfx.play("slide", -6.0, 1.1)
			s = "서랍 · 연필, 바닥 테이프, 야광 테이프, 건전지" if drw_open else "서랍을 닫았어요"
	_cues()
	_keys_apply()
	_displays()
	return s


## 그 부서로 "가": 초록 등 2초, 실제로 움직인다
func _go(i: int) -> String:
	cue_st[i] = 2
	cue_t[i] = 2.0
	match i:
		0:
			a.go_cue(1)
			return "조명 큐 %d %s" % [int(a.cue) + 1, str(CUES[int(a.cue)][0])]
		1:
			a.play_bgm(not a.bgm_on)
			return "배경 음악 시작" if a.bgm_on else "배경 음악 멈춤"
		2:
			var open := float(a.curtain_to) > 0.5
			a.curtain_go(0.0 if open else 1.0)
			return "막이 열려요" if open else "막이 닫혀요"
		3:
			return "왼쪽 날개에 등장 신호"
		4:
			return "오른쪽 날개에 등장 신호"
		5:
			a.cut_to((int(a.pgm) + 1) % (CAM_NAME.size() + 1))
			return "영상 %s" % str(SRC[int(a.pgm)])
	return ""


func _turn() -> String:
	if _flip:
		return ""
	_flip = true
	_pg_node.visible = true
	_pg_node.rotation_degrees.z = 0.0
	Sfx.play("rustle", -12.0, 1.6)
	var tw := create_tween()
	tw.tween_property(_pg_node, "rotation_degrees:z", 180.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		_pg_node.visible = false
		_flip = false)
	page += 1
	if page > 48:
		page = 12
	_show_page()
	return "대본 %d쪽" % page


func _process(dt: float) -> void:
	if a == null or not a.visible:
		return
	var busy := false
	for i in 6:
		if float(cue_t[i]) > 0.0:
			cue_t[i] = float(cue_t[i]) - dt
			busy = true
			if float(cue_t[i]) <= 0.0 and int(cue_st[i]) == 2:
				cue_st[i] = 0
	for i in 4:
		if _key_t[i] > 0.0:
			_key_t[i] -= dt
			busy = true
	if _ic_t > 0.0:
		_ic_t -= dt
		busy = true
	var was := _blink < 0.5
	_blink = fmod(_blink + dt * 2.5, 1.0)
	if busy or was != (_blink < 0.5):
		_cues()
		_keys_apply()
	_disp -= dt
	if _disp <= 0.0:
		_disp = 0.25
		_displays()
		_keys_apply()
	# 적외선 화면이 보는 카메라: 가까이 있으면 1초에 다섯 번 새로 찍는다
	_cam_t -= dt
	if _cam_t <= 0.0:
		_cam_t = 0.2
		var pl := fl.get_parent().get("player") as Node3D
		if pl != null and pl.global_position.distance_to(O + position) < 5.0 and mon < a.cams.size():
			(a.cams[mon].vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
