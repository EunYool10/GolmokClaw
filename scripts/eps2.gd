extends Node3D
## 1.26.1: EPS실을 동쪽으로 넓혔다 (지하 창고 OB 기준 x 3.1 .. 9.55, z -2.2 .. 2.2, 천장 2.6).
## 옛 방의 동쪽 벽은 분전반 · 계량기 · 케이블 사다리가 달린 칸막이로 남기고, 그 너머에 서로 다른 장비 14가지를 놓았다.
## 북쪽 벽: 저압 배전반 (ACB) · 자동 전환 개폐기 (ATS) · 비상 발전기 감시반 · UPS와 배터리반.
## 동쪽 벽: 통신 랙 (꺼내는 콘솔 서랍) · 통신 단자함 · 제습기. 남쪽 벽: 공구함 · 비상 조명 · 안전 수칙 · 누전 경보기 ·
## 집수정과 배수 펌프 제어반. 칸막이 동쪽 면: 점검 일지 · 전력 감시 장치 · 서지 보호기.
## 상용 전원이 끊기면 (ACB 차단) 건물 전기가 나가고 (EpsRoom.set_feed) 비상등이 켜지고 UPS가 배터리로 넘어간다.
## 3초 뒤 발전기가 스스로 시동을 걸고, 회전이 오르면 ATS가 발전 전원으로 넘겨 전기가 다시 들어온다.
## ACB를 다시 넣으면 ATS가 상용으로 돌아오고 발전기는 냉각 운전 뒤에 멈춘다.
## 쓰는 곳의 이름은 "fx:eps2:<할 일>:<대상>" (Floors.fx → fx_prompt · fx_use). 좌표는 이 노드 (Floors.OB) 기준.

const X1 := 9.55
const ZN := -2.2
const ZS := 2.2
const DRAWERS := [["맨 위 서랍", "절연 드라이버와 펜치"], ["둘째 서랍", "스패너와 몽키 스패너"], ["셋째 서랍", "멀티미터와 클램프 미터"], ["맨 아래 서랍", "절연 장갑과 검전기"]]
const PAGES := ["수전 현황", "오늘 사용량", "회로 상태", "기록"]

var fl: Floors
var st: Node3D
var live: Node3D

# --- 상태 (저장하지 않는다: 들어올 때마다 평소 상태)
var acb := true
var ats := 0  # 0: 상용, 1: 발전
var gen_run := false
var gen_k := 0.0  # 발전기 회전 (정격 1800 rpm에 대한 비)
var gen_hours := 1284.6
var fuel := 87.0
var supplied := true
var ups_batt := 100.0
var ups_test := 0.0
var kvm_open := false
var mdf_open := false
var dh_on := false
var hum := 61.0
var pump_on := false
var level := 64.0
var eld_t := 0.0
var em_test := 0.0
var drawers: Array = [false, false, false, false]
var log_lines: Array = []
var spd_t := 0.0
var pms_page := 0
var events: Array = []

var _acb_busy := false
var _lost_t := -1.0
var _back_t := -1.0
var _cool_t := -1.0
var _gen_lock := false
var _gen_auto := false
var _t := 0.0
var _blink := 0.0
var _disp := 0.0
var _kwh0 := 0.0
var _today := 0.0

# --- 움직이는 것 · 바뀌는 것
var _lamp_lv: Array = []  # 투입 · 차단 · 전원
var _flag_m: StandardMaterial3D
var _flag_l: Label3D
var _chg_m: StandardMaterial3D
var _chg_l: Label3D
var _acb_h: Node3D
var _needles: Array = []
var _dpm: Label3D
var _ats_blade: Node3D
var _ats_knob: Node3D
var _ats_l: Array = []  # 상용 전원 · 발전 전원 · 상용 투입 · 발전 투입
var _ats_lcd: Label3D
var _gen_scr: Label3D
var _gen_needle: Node3D
var _gen_hr: Label3D
var _gen_l: Array = []  # 운전 · 정지 · 고장
var _ups_lcd: Label3D
var _ups_l: Array = []  # 정상 · 배터리 · 우회 · 고장
var _leds: Array = []
var _kvm: Node3D
var _kvm_lid: Node3D
var _ont_l: Array = []
var _mdf_door: Node3D
var _dh_lcd: Label3D
var _dh_led: StandardMaterial3D
var _dh_flap: Node3D
var _seg: Array = []
var _pump_l: Array = []  # 운전 · 정지
var _pump_lcd: Label3D
var _eld_lcd: Label3D
var _eld_l: Array = []  # 전원 · 경보
var _em_heads: Array = []
var _em_spots: Array = []
var _em_led: StandardMaterial3D
var _drw: Array = []
var _log_l: Label3D
var _spd_m: Array = []
var _pms_t: Label3D
var _bars: Node3D
var _bar_now: MeshInstance3D
var _s_eng: AudioStreamPlayer3D
var _s_pump: AudioStreamPlayer3D
var _s_dh: AudioStreamPlayer3D
var _s_ups: AudioStreamPlayer3D
var _s_eld: AudioStreamPlayer3D

# --- 재질
var g_m := Mk.mat(Color("#d3d1c8"), 0.55, 0.12)
var gd_m := Mk.mat(Color("#5d6066"), 0.5, 0.3)
var dk_m := Mk.mat(Color("#1d1f24"), 0.5)
var blk_m := Mk.mat(Color("#2a2c30"), 0.45, 0.2)
var white_m := Mk.mat(Color("#f3f2ee"), 0.6)
var red_m := Mk.mat(Color("#c8323d"), 0.45, 0.1)
var steel_m := Mk.mat(Color("#a9adb1"), 0.38, 0.75)
var chrome_m := Mk.mat(Color("#c9cbcf"), 0.3, 0.8)
var ylw_m := Mk.mat(Color("#f2c230"), 0.6)


func build() -> void:
	fl.fx["eps2"] = self
	st = Node3D.new()
	add_child(st)
	live = Node3D.new()
	add_child(live)
	_shell()
	_lv_board()
	_ats_cab()
	_gen_panel()
	_ups()
	_rack()
	_mdf()
	_dehum()
	_pump()
	_eld()
	_emerg()
	_poster()
	_tools()
	_logbook()
	_pms()
	_spd()
	_trays()
	Mk.merge(st)
	Mk.probe(fl, position + Vector3(6.35, 1.3, 0), Vector3(6.5, 2.6, 4.5))
	_kwh0 = fl.eps.kwh
	var now := Time.get_unix_time_from_system()
	for k in [3, 2, 1]:
		var d := Time.get_datetime_dict_from_unix_time(int(now) - 86400 * k)
		log_lines.append("%02d/%02d %02d:%02d  이상 없음" % [int(d.month), int(d.day), 8 + k, 10 + k * 7])
	_event("감시 시작 · 상용 전원 정상")
	_vis()
	_displays()


# --- 짓기 도우미 ------------------------------------------------------------------------------

func _pv(at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	st.add_child(n)
	return n


## 같은 자리 · 같은 방향의 움직이는 쪽 노드 (합치지 않는다)
func _twin(a: Node3D) -> Node3D:
	var n := Node3D.new()
	n.transform = a.transform
	live.add_child(n)
	return n


func _use(id: String, size: Vector3, pv: Node3D, lp: Vector3) -> void:
	fl._usable("fx:eps2:" + id, size, position + pv.transform * lp, pv.rotation_degrees.y)


func _blk(size: Vector3, pv: Node3D, lp: Vector3) -> void:
	fl._block(size, position + pv.transform * lp, pv.rotation_degrees.y)


func _t3(p: Node3D, s: String, at: Vector3, px: int, col := Color("#2b2723"), bold := true, lit := true) -> Label3D:
	return fl._text(p, s, at, px, col, Mk.dot_b if bold else Mk.dot, 0.0006, 0.0, lit)


## 화면 글자: 왼쪽 위에서 시작한다
func _scr(p: Node3D, at: Vector3, px: int, col: Color) -> Label3D:
	var l := fl._text(p, "", at, px, col, Mk.dot, 0.0006, 0.0, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return l


func _plate(p: Node3D, at: Vector3, w: float, h: float, s: String, px: int, bg := Color("#fbfaf6"), fg := Color("#2b2723")) -> void:
	Mk.box(p, Vector3(w, h, 0.002), at + Vector3(0, 0, 0.001), Mk.mat(bg, 0.7))
	_t3(p, s, at + Vector3(0, 0, 0.0025), px, fg)


func _lampm(c: Color) -> StandardMaterial3D:
	var m := Mk.glow(c, 2.4).duplicate() as StandardMaterial3D
	m.set_meta("c", c)
	return m


static func _lamp(m: StandardMaterial3D, on: bool) -> void:
	var c: Color = m.get_meta("c", m.albedo_color)
	m.emission_enabled = on
	m.albedo_color = c if on else c.darkened(0.62)


## 판에 박힌 표시등: 크롬 테 + 렌즈
func _pilot(p: Node3D, at: Vector3, r: float, m: Material) -> void:
	Mk.cyl(p, r + 0.004, 0.006, at + Vector3(0, 0, 0.003), chrome_m, Vector3(90, 0, 0), -1.0, 16)
	Mk.cyl(p, r, 0.008, at + Vector3(0, 0, 0.008), m, Vector3(90, 0, 0), -1.0, 16)


## 문짝 둘레의 틈 (앞면에 얇게)
func _seam(p: Node3D, c: Vector3, w: float, h: float) -> void:
	for sy in [-1.0, 1.0]:
		Mk.box(p, Vector3(w, 0.004, 0.002), c + Vector3(0, sy * h / 2.0, 0.001), dk_m)
	for sx in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.004, h, 0.002), c + Vector3(sx * w / 2.0, 0, 0.001), dk_m)


func _snd(at: Vector3, s: AudioStream, db: float, dist := 10.0) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.position = at
	a.bus = "Sfx"
	a.unit_size = 2.0
	a.max_distance = dist
	a.volume_db = db
	a.stream = s
	add_child(a)
	return a


## 서 있는 함 (밑받침 · 몸 · 뚜껑): 앞면은 z = d
func _cabinet(pv: Node3D, w: float, h: float, d: float, m: Material) -> void:
	Mk.box(pv, Vector3(w - 0.04, 0.08, d - 0.04), Vector3(0, 0.04, (d - 0.04) / 2.0), gd_m)
	Mk.box(pv, Vector3(w, h - 0.11, d), Vector3(0, 0.08 + (h - 0.11) / 2.0, d / 2.0), m)
	Mk.box(pv, Vector3(w + 0.02, 0.03, d + 0.02), Vector3(0, h - 0.015, d / 2.0 + 0.01), gd_m)


# --- 방 -----------------------------------------------------------------------------------------

func _shell() -> void:
	var paint := Mk.mat(Color("#c9ccc8"), 0.9)
	var dado := Mk.mat(Color("#a9b2ad"), 0.85)
	var skirt := Mk.mat(Color("#3a3d42"), 0.6)
	# 바닥 (초록 에폭시) · 천장 (노출 슬래브)
	Mk.box(st, Vector3(6.45, 0.02, 4.5), Vector3(6.325, -0.01, 0), Mk.mat(Color("#6f7d74"), 0.32))
	Mk.box(st, Vector3(6.45, 0.06, 4.5), Vector3(6.325, 2.63, 0), Mk.mat(Color("#3a3c3f"), 0.95))
	# 1.26.2: 서쪽 끝이 옆 벽의 바깥 면과 같은 자리라 깜빡였다 → 1.3 mm 안으로
	Mk.box(st, Vector3(6.4487, 2.6, 0.1), Vector3(6.32565, 1.3, -2.25), paint)
	Mk.box(st, Vector3(6.4487, 2.6, 0.1), Vector3(6.32565, 1.3, 2.25), paint)
	Mk.box(st, Vector3(0.1, 2.6, 4.6), Vector3(9.6, 1.3, 0), paint)
	for sd in [-1.0, 1.0]:
		Mk.box(st, Vector3(6.45, 0.1, 0.012), Vector3(6.325, 0.05, sd * 2.194), skirt)
		Mk.box(st, Vector3(6.45, 1.09, 0.004), Vector3(6.325, 0.645, sd * 2.198), dado)
		Mk.box(st, Vector3(6.45, 0.02, 0.006), Vector3(6.325, 1.2, sd * 2.197), skirt)
	Mk.box(st, Vector3(0.012, 0.1, 4.4), Vector3(9.544, 0.05, 0), skirt)
	# 서쪽 벽 (창고와 같은 벽)의 EPS실 쪽 면: 문 양옆과 문 위에 회색 칠
	for zr in [[-2.2, 0.33], [1.17, 2.2]]:
		var z0: float = zr[0]
		var z1: float = zr[1]
		var zc := (z0 + z1) / 2.0
		Mk.box(st, Vector3(0.004, 2.6, z1 - z0), Vector3(3.102, 1.3, zc), paint)
		Mk.box(st, Vector3(0.012, 0.1, z1 - z0), Vector3(3.11, 0.05, zc), skirt)
		Mk.box(st, Vector3(0.004, 1.09, z1 - z0), Vector3(3.106, 0.645, zc), dado)
		Mk.box(st, Vector3(0.006, 0.02, z1 - z0), Vector3(3.107, 1.2, zc), skirt)
	Mk.box(st, Vector3(0.004, 0.58, 0.84), Vector3(3.102, 2.31, 0.75), paint)
	Mk.box(st, Vector3(0.004, 1.09, 4.4), Vector3(9.548, 0.645, 0), dado)
	Mk.box(st, Vector3(0.006, 0.02, 4.4), Vector3(9.547, 1.2, 0), skirt)
	# 바닥의 노란 통로 선
	var yl := Mk.mat(Color("#e2b419"), 0.5)
	Mk.box(st, Vector3(3.4, 0.003, 0.05), Vector3(7.0, 0.0015, -0.7), yl)
	Mk.box(st, Vector3(4.1, 0.003, 0.05), Vector3(7.35, 0.0015, 1.05), yl)
	# 등: 천장에 매단 막대 등 셋 (EPS실 등 묶음 "eps")
	var lm := fl.lamp_glow("eps", Color("#f2f6ff"), 2.2)
	var hous := Mk.mat(Color("#eceae4"), 0.5)
	for x in [4.0, 6.4, 8.6]:
		Mk.box(st, Vector3(0.1, 0.05, 1.2), Vector3(x, 2.575, 0), hous)
		Mk.box(st, Vector3(0.05, 0.012, 1.14), Vector3(x, 2.544, 0), lm)
		fl.lamp_add("eps", fl._light(position + Vector3(x, 2.2, 0), 3.6, 0.62, Color(0.95, 0.97, 1.0)))
	# 감지기 · 스프링클러 · 자동 확산 소화기
	for p in [Vector3(7.5, 2.585, 1.0), Vector3(8.9, 2.585, 0.7)]:
		Mk.cyl(st, 0.06, 0.03, p, Mk.mat(Color("#f2f1ec"), 0.5), Vector3.ZERO, -1.0, 20)
		Mk.sph(st, 0.004, p + Vector3(0.03, -0.017, 0), Mk.glow(Color("#ff4a3d"), 2.0), Vector3.ONE, 6)
	for p in [Vector3(6.4, 2.6, -1.2), Vector3(8.0, 2.6, 0.9)]:
		fl._sprinkler(position + p, Mk.mat(Color("#c9a24a"), 0.3, 0.8))
	Mk.cyl(st, 0.008, 0.2, Vector3(7.3, 2.5, -0.9), steel_m, Vector3.ZERO, -1.0, 8)
	Mk.box(st, Vector3(0.12, 0.012, 0.12), Vector3(7.3, 2.594, -0.9), steel_m)
	Mk.sph(st, 0.12, Vector3(7.3, 2.29, -0.9), red_m, Vector3.ONE, 20)
	Mk.cyl(st, 0.03, 0.03, Vector3(7.3, 2.41, -0.9), Mk.mat(Color("#c9a24a"), 0.3, 0.8), Vector3.ZERO, -1.0, 12)
	Mk.box(st, Vector3(0.12, 0.04, 0.002), Vector3(7.3, 2.29, -0.779), white_m)
	_t3(st, "자동 확산 소화기", Vector3(7.3, 2.29, -0.7775), 14)
	# 벽과 문 막기
	fl._block(Vector3(6.45, 3.0, 0.2), position + Vector3(6.325, 1.5, -2.3))
	fl._block(Vector3(6.45, 3.0, 0.2), position + Vector3(6.325, 1.5, 2.3))
	fl._block(Vector3(0.2, 3.0, 4.8), position + Vector3(9.65, 1.5, 0))


# --- 1. 저압 배전반 (ACB 칸 + 분기 차단기 칸) ------------------------------------------------

func _lv_board() -> void:
	var pv := _pv(Vector3(6.2, 0, ZN), 0.0)
	var lv := _twin(pv)
	Mk.box(pv, Vector3(1.56, 0.1, 0.54), Vector3(0, 0.05, 0.27), gd_m)
	Mk.box(pv, Vector3(1.6, 2.0, 0.58), Vector3(0, 1.1, 0.29), g_m)
	Mk.box(pv, Vector3(1.64, 0.04, 0.62), Vector3(0, 2.12, 0.31), gd_m)
	_t3(pv, "LV-1  저압 배전반  ·  380V 3상 4선식", Vector3(0, 2.12, 0.6215), 26, Color("#f4f6fa"))
	for k in 2:
		var dx := -0.4 + k * 0.8
		Mk.box(pv, Vector3(0.79, 1.94, 0.02), Vector3(dx, 1.1, 0.59), g_m)
		Mk.box(pv, Vector3(0.5, 0.2, 0.003), Vector3(dx, 0.34, 0.6015), dk_m)
		for i in 6:
			Mk.box(pv, Vector3(0.5, 0.012, 0.014), Vector3(dx, 0.26 + i * 0.032, 0.607), g_m, Vector3(-30, 0, 0))
		Mk.box(pv, Vector3(0.024, 0.16, 0.03), Vector3(dx + (0.33 if k == 0 else -0.33), 0.95, 0.615), chrome_m)
		for hy in [0.35, 1.85]:
			Mk.cyl(pv, 0.008, 0.07, Vector3(dx + (-0.39 if k == 0 else 0.39), hy, 0.6), chrome_m, Vector3.ZERO, -1.0, 8)
	Mk.box(pv, Vector3(0.01, 1.94, 0.02), Vector3(0, 1.1, 0.59), dk_m)
	_plate(pv, Vector3(-0.4, 1.9, 0.6), 0.46, 0.06, "주 차단기 · ACB", 28)
	_plate(pv, Vector3(0.4, 1.9, 0.6), 0.46, 0.06, "분기 차단기 · MCCB", 28)
	# 모선 그림 (빨간 줄)
	var bus := Mk.mat(Color("#c8323d"), 0.5)
	Mk.box(pv, Vector3(1.5, 0.01, 0.002), Vector3(0, 1.8, 0.601), bus)
	for x in [-0.4, 0.4]:
		Mk.box(pv, Vector3(0.01, 0.05, 0.002), Vector3(x, 1.77, 0.601), bus)
	# 계기 셋 (전압 · 전류 · 전력): 바늘은 움직인다
	for i in 3:
		var mx := -0.62 + i * 0.22
		Mk.box(pv, Vector3(0.1, 0.1, 0.03), Vector3(mx, 1.62, 0.615), dk_m)
		Mk.box(pv, Vector3(0.086, 0.086, 0.002), Vector3(mx, 1.622, 0.631), white_m)
		for j in 5:
			var a := deg_to_rad(-50.0 + j * 25.0)
			Mk.box(pv, Vector3(0.002, 0.008, 0.001), Vector3(mx + sin(a) * 0.034, 1.598 + cos(a) * 0.034, 0.6325), dk_m, Vector3(0, 0, -rad_to_deg(a)))
		_t3(pv, ["V", "A", "kW"][i], Vector3(mx, 1.592, 0.6325), 18)
		_t3(pv, ["전압계", "전류계", "전력계"][i], Vector3(mx, 1.555, 0.6), 14)
		var nd := Node3D.new()
		nd.position = Vector3(mx, 1.598, 0.633)
		lv.add_child(nd)
		Mk.box(nd, Vector3(0.0016, 0.036, 0.001), Vector3(0, 0.018, 0), Mk.mat(Color("#b8322e"), 0.5))
		_needles.append(nd)
	# 전압 · 전류 전환 스위치
	for i in 2:
		var sx := -0.62 + i * 0.12
		Mk.cyl(pv, 0.018, 0.02, Vector3(sx, 1.48, 0.61), dk_m, Vector3(90, 0, 0), -1.0, 14)
		Mk.box(pv, Vector3(0.004, 0.026, 0.004), Vector3(sx, 1.48, 0.621), white_m, Vector3(0, 0, -30))
		_t3(pv, ["VS", "AS"][i], Vector3(sx, 1.448, 0.6), 16)
	# 표시등: 투입 (빨강) · 차단 (초록) · 전원 (흰색)
	for i in 3:
		var m := _lampm([Color("#ff3b30"), Color("#35d36a"), Color("#fff4dc")][i])
		_lamp_lv.append(m)
		_pilot(pv, Vector3(-0.36 + i * 0.09, 1.48, 0.6), 0.013, m)
		_t3(pv, ["투입", "차단", "전원"][i], Vector3(-0.36 + i * 0.09, 1.448, 0.6), 16)
	# ACB 창: 검은 앞판, 투입 · 차단 단추, 상태 창 둘, 스프링 감는 손잡이
	for sy in [0.96, 1.36]:
		Mk.box(pv, Vector3(0.46, 0.02, 0.02), Vector3(-0.4, sy, 0.61), dk_m)
	for sx in [-0.62, -0.18]:
		Mk.box(pv, Vector3(0.02, 0.38, 0.02), Vector3(sx, 1.16, 0.61), dk_m)
	Mk.box(pv, Vector3(0.42, 0.38, 0.006), Vector3(-0.4, 1.16, 0.603), Mk.mat(Color("#2b2d31"), 0.45))
	Mk.cyl(pv, 0.017, 0.012, Vector3(-0.53, 1.25, 0.612), Mk.mat(Color("#141518"), 0.4), Vector3(90, 0, 0), -1.0, 16)
	Mk.cyl(pv, 0.017, 0.012, Vector3(-0.45, 1.25, 0.612), red_m, Vector3(90, 0, 0), -1.0, 16)
	_t3(pv, "I", Vector3(-0.53, 1.25, 0.6185), 22, Color("#f4f6fa"))
	_t3(pv, "O", Vector3(-0.45, 1.25, 0.6185), 22, Color("#f4f6fa"))
	_t3(pv, "투입", Vector3(-0.53, 1.222, 0.6065), 14, Color("#e8e9ec"))
	_t3(pv, "차단", Vector3(-0.45, 1.222, 0.6065), 14, Color("#e8e9ec"))
	_flag_m = Mk.mat(Color("#c8323d"), 0.5).duplicate() as StandardMaterial3D
	Mk.box(pv, Vector3(0.075, 0.03, 0.002), Vector3(-0.29, 1.255, 0.607), _flag_m)
	_flag_l = _t3(lv, "투입", Vector3(-0.29, 1.255, 0.6085), 18, Color("#fbfaf6"))
	_chg_m = Mk.mat(Color("#f2c230"), 0.5).duplicate() as StandardMaterial3D
	Mk.box(pv, Vector3(0.075, 0.026, 0.002), Vector3(-0.29, 1.21, 0.607), _chg_m)
	_chg_l = _t3(lv, "충전", Vector3(-0.29, 1.21, 0.6085), 16, Color("#2b2723"))
	var rate := _t3(pv, "ACB 3P 1600AF / 1250AT\nAC 380V  50kA", Vector3(-0.4, 1.12, 0.6065), 13, Color("#c9ccd2"), false)
	rate.line_spacing = -2.0
	_acb_h = Node3D.new()
	_acb_h.position = Vector3(-0.4, 1.02, 0.607)
	lv.add_child(_acb_h)
	Mk.box(_acb_h, Vector3(0.12, 0.02, 0.026), Vector3(0, 0, 0.013), Mk.mat(Color("#141518"), 0.4))
	Mk.box(_acb_h, Vector3(0.05, 0.024, 0.03), Vector3(0, -0.004, 0.03), Mk.mat(Color("#141518"), 0.4))
	# 분기 차단기 칸: 투명 창 너머 차단기 여섯, 디지털 계기
	Mk.box(pv, Vector3(0.58, 0.46, 0.003), Vector3(0.4, 1.2, 0.6015), dk_m)
	var names := ["분전반", "1층", "2층", "3층", "승강기", "충전기"]
	for i in 6:
		var x := 0.15 + i * 0.1
		Mk.box(pv, Vector3(0.08, 0.15, 0.04), Vector3(x, 1.24, 0.623), Mk.mat(Color("#18191c"), 0.45))
		Mk.box(pv, Vector3(0.022, 0.03, 0.02), Vector3(x, 1.262, 0.652), white_m)
		Mk.box(pv, Vector3(0.05, 0.012, 0.002), Vector3(x, 1.19, 0.644), Mk.mat(Color("#3a3c41"), 0.5))
		Mk.box(pv, Vector3(0.076, 0.024, 0.002), Vector3(x, 1.1, 0.6035), white_m)
		_t3(pv, str(names[i]), Vector3(x, 1.1, 0.605), 13)
	Mk.box(pv, Vector3(0.6, 0.48, 0.004), Vector3(0.4, 1.2, 0.668), Mk.glass(Color(0.8, 0.85, 0.9, 0.14))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sy in [0.955, 1.445]:
		Mk.box(pv, Vector3(0.62, 0.02, 0.07), Vector3(0.4, sy, 0.635), gd_m)
	for sx in [0.09, 0.71]:
		Mk.box(pv, Vector3(0.02, 0.51, 0.07), Vector3(sx, 1.2, 0.635), gd_m)
	Mk.box(pv, Vector3(0.22, 0.1, 0.03), Vector3(0.4, 1.63, 0.615), dk_m)
	Mk.box(pv, Vector3(0.18, 0.05, 0.002), Vector3(0.4, 1.64, 0.631), Mk.mat(Color("#0d1f14"), 0.25))
	_dpm = _t3(lv, "", Vector3(0.4, 1.64, 0.6325), 22, Color("#8cff9e"), false, false)
	_t3(pv, "디지털 계기", Vector3(0.4, 1.597, 0.6305), 12, Color("#c9ccd2"), false)
	_plate(pv, Vector3(0.4, 0.75, 0.6), 0.2, 0.07, "고압 · 감전 주의", 18, Color("#f2c230"))
	# 앞의 절연 매트
	Mk.box(pv, Vector3(1.8, 0.01, 0.8), Vector3(0, 0.005, 1.0), Mk.mat(Color("#1b1c1e"), 0.9))
	for z in [0.615, 1.385]:
		Mk.box(pv, Vector3(1.8, 0.012, 0.03), Vector3(0, 0.006, z), ylw_m)
	_blk(Vector3(1.64, 2.2, 0.64), pv, Vector3(0, 1.1, 0.32))
	_use("acb", Vector3(0.48, 0.44, 0.12), pv, Vector3(-0.4, 1.16, 0.66))


# --- 2. 자동 전환 개폐기 (ATS) ---------------------------------------------------------------

func _ats_cab() -> void:
	var pv := _pv(Vector3(7.45, 0, ZN), 0.0)
	var lv := _twin(pv)
	_cabinet(pv, 0.6, 1.93, 0.45, g_m)
	_seam(pv, Vector3(0, 1.0, 0.45), 0.56, 1.74)
	Mk.box(pv, Vector3(0.024, 0.14, 0.03), Vector3(0.24, 1.0, 0.465), chrome_m)
	_plate(pv, Vector3(0, 1.78, 0.45), 0.46, 0.06, "ATS · 자동 전환 개폐기", 26)
	# 단선도: 상용 · 발전 두 줄이 날개 하나로 부하에 이어진다
	var bus := Mk.mat(Color("#c8323d"), 0.5)
	for sx in [-0.12, 0.12]:
		Mk.box(pv, Vector3(0.008, 0.16, 0.002), Vector3(sx, 1.55, 0.451), bus)
		Mk.cyl(pv, 0.008, 0.003, Vector3(sx, 1.47, 0.4515), bus, Vector3(90, 0, 0), -1.0, 10)
	Mk.box(pv, Vector3(0.008, 0.12, 0.002), Vector3(0, 1.25, 0.451), bus)
	Mk.cyl(pv, 0.008, 0.003, Vector3(0, 1.31, 0.4515), bus, Vector3(90, 0, 0), -1.0, 10)
	_t3(pv, "상용", Vector3(-0.12, 1.66, 0.4515), 18)
	_t3(pv, "발전", Vector3(0.12, 1.66, 0.4515), 18)
	_t3(pv, "부하", Vector3(0, 1.165, 0.4515), 18)
	var bl := Node3D.new()
	bl.position = Vector3(0, 1.31, 0.4535)
	lv.add_child(bl)
	Mk.box(bl, Vector3(0.008, 0.2, 0.002), Vector3(0, 0.1, 0), Mk.mat(Color("#2b2d31"), 0.5))
	_ats_blade = bl
	for i in 4:
		var m := _lampm([Color("#fff4dc"), Color("#ffb020"), Color("#ff3b30"), Color("#ff3b30")][i])
		_ats_l.append(m)
		_pilot(pv, Vector3(-0.18 + i * 0.12, 1.08, 0.45), 0.012, m)
		_t3(pv, ["상용 전원", "발전 전원", "상용 투입", "발전 투입"][i], Vector3(-0.18 + i * 0.12, 1.052, 0.4515), 11)
	# 전환 선택 손잡이
	Mk.box(pv, Vector3(0.12, 0.12, 0.003), Vector3(0, 0.92, 0.4515), dk_m)
	_t3(pv, "상용", Vector3(-0.075, 0.99, 0.4515), 15)
	_t3(pv, "발전", Vector3(0.075, 0.99, 0.4515), 15)
	_t3(pv, "전환 선택", Vector3(0, 0.845, 0.4515), 13)
	var kn := Node3D.new()
	kn.position = Vector3(0, 0.92, 0.453)
	lv.add_child(kn)
	Mk.cyl(kn, 0.03, 0.03, Vector3(0, 0, 0.015), Mk.mat(Color("#141518"), 0.4), Vector3(90, 0, 0), -1.0, 18)
	Mk.box(kn, Vector3(0.008, 0.052, 0.008), Vector3(0, 0.0, 0.033), white_m)
	Mk.box(kn, Vector3(0.006, 0.012, 0.004), Vector3(0, 0.03, 0.033), white_m)
	_ats_knob = kn
	Mk.box(pv, Vector3(0.22, 0.06, 0.002), Vector3(0, 0.74, 0.451), Mk.mat(Color("#0d1f14"), 0.25))
	_ats_lcd = _t3(lv, "", Vector3(0, 0.74, 0.4525), 18, Color("#8cff9e"), false, false)
	_blk(Vector3(0.62, 2.0, 0.47), pv, Vector3(0, 1.0, 0.235))
	_use("ats", Vector3(0.2, 0.2, 0.1), pv, Vector3(0, 0.92, 0.48))


# --- 3. 비상 발전기 감시반 --------------------------------------------------------------------

func _gen_panel() -> void:
	var pv := _pv(Vector3(8.07, 0, ZN), 0.0)
	var lv := _twin(pv)
	_cabinet(pv, 0.6, 1.93, 0.4, g_m)
	_seam(pv, Vector3(0, 1.0, 0.4), 0.56, 1.74)
	_plate(pv, Vector3(0, 1.8, 0.4), 0.5, 0.06, "비상 발전기 감시반 · 500 kW", 24)
	Mk.box(pv, Vector3(0.44, 0.27, 0.01), Vector3(0, 1.56, 0.405), dk_m)
	Mk.box(pv, Vector3(0.4, 0.23, 0.002), Vector3(0, 1.56, 0.411), Mk.mat(Color("#0b1612"), 0.2))
	_gen_scr = _scr(lv, Vector3(-0.185, 1.668, 0.4125), 23, Color("#9fe8b0"))
	_gen_scr.line_spacing = 1.0
	# 회전계
	Mk.cyl(pv, 0.065, 0.02, Vector3(-0.14, 1.28, 0.41), dk_m, Vector3(90, 0, 0), -1.0, 28)
	Mk.cyl(pv, 0.056, 0.002, Vector3(-0.14, 1.28, 0.4205), white_m, Vector3(90, 0, 0), -1.0, 28)
	for j in 11:
		var a := deg_to_rad(-125.0 + j * 25.0)
		var red := j >= 9
		Mk.box(pv, Vector3(0.002, 0.01 if j % 2 == 0 else 0.006, 0.001), Vector3(-0.14 + sin(a) * 0.045, 1.28 + cos(a) * 0.045, 0.422), bus_or(red), Vector3(0, 0, -rad_to_deg(a)))
	_t3(pv, "rpm ×100", Vector3(-0.14, 1.255, 0.4215), 11)
	_t3(pv, "0", Vector3(-0.172, 1.258, 0.4215), 11)
	_t3(pv, "20", Vector3(-0.106, 1.258, 0.4215), 11)
	_gen_needle = Node3D.new()
	_gen_needle.position = Vector3(-0.14, 1.28, 0.423)
	lv.add_child(_gen_needle)
	Mk.box(_gen_needle, Vector3(0.002, 0.046, 0.001), Vector3(0, 0.02, 0), Mk.mat(Color("#b8322e"), 0.5))
	Mk.cyl(pv, 0.006, 0.004, Vector3(-0.14, 1.28, 0.4245), dk_m, Vector3(90, 0, 0), -1.0, 10)
	# 운전 시간계
	Mk.box(pv, Vector3(0.16, 0.05, 0.02), Vector3(0.14, 1.3, 0.41), dk_m)
	Mk.box(pv, Vector3(0.13, 0.03, 0.002), Vector3(0.14, 1.3, 0.4205), Mk.mat(Color("#11140f"), 0.3))
	_gen_hr = _t3(lv, "", Vector3(0.14, 1.3, 0.422), 16, Color("#ffb64a"), false, false)
	_t3(pv, "운전 시간", Vector3(0.14, 1.262, 0.4005), 12)
	# 표시등 · 단추 · 비상 정지
	for i in 3:
		var m := _lampm([Color("#ff3b30"), Color("#35d36a"), Color("#ffb020")][i])
		_gen_l.append(m)
		_pilot(pv, Vector3(-0.15 + i * 0.15, 1.15, 0.4), 0.013, m)
		_t3(pv, ["운전", "정지", "고장"][i], Vector3(-0.15 + i * 0.15, 1.12, 0.4005), 13)
	Mk.cyl(pv, 0.02, 0.016, Vector3(-0.15, 1.02, 0.408), Mk.mat(Color("#2f9a55"), 0.4), Vector3(90, 0, 0), -1.0, 16)
	Mk.cyl(pv, 0.02, 0.016, Vector3(0.0, 1.02, 0.408), red_m, Vector3(90, 0, 0), -1.0, 16)
	Mk.cyl(pv, 0.018, 0.012, Vector3(0.15, 1.02, 0.406), chrome_m, Vector3(90, 0, 0), -1.0, 16)
	Mk.box(pv, Vector3(0.004, 0.016, 0.002), Vector3(0.15, 1.02, 0.4125), dk_m)
	for i in 3:
		_t3(pv, ["시동", "정지", "원격 · 현장"][i], Vector3(-0.15 + i * 0.15, 0.988, 0.4005), 13)
	Mk.cyl(pv, 0.05, 0.004, Vector3(0, 0.82, 0.402), ylw_m, Vector3(90, 0, 0), -1.0, 24)
	Mk.cyl(pv, 0.012, 0.02, Vector3(0, 0.82, 0.414), dk_m, Vector3(90, 0, 0), -1.0, 10)
	Mk.sph(pv, 0.034, Vector3(0, 0.82, 0.43), red_m, Vector3(1, 1, 0.55), 18)
	_t3(pv, "비상 정지", Vector3(0, 0.755, 0.4005), 14)
	_t3(pv, "발전기실 · 지하 2층", Vector3(0, 0.6, 0.4005), 14, Color("#5d6066"), false)
	_blk(Vector3(0.62, 2.0, 0.42), pv, Vector3(0, 1.0, 0.21))
	_use("gen", Vector3(0.44, 0.24, 0.1), pv, Vector3(0, 1.06, 0.43))
	_s_eng = _snd(position + pv.transform * Vector3(0, 1.0, -0.4), _engine_wav(), -60.0, 14.0)


func bus_or(red: bool) -> Material:
	return Mk.mat(Color("#c8323d"), 0.5) if red else dk_m


# --- 4. UPS와 배터리반 ---------------------------------------------------------------------------

func _ups() -> void:
	var blkm := Mk.mat(Color("#26282c"), 0.45, 0.2)
	var silver := Mk.mat(Color("#b9bcc0"), 0.4, 0.5)
	var pv := _pv(Vector3(8.6, 0, ZN), 0.0)
	var lv := _twin(pv)
	Mk.box(pv, Vector3(0.4, 1.2, 0.75), Vector3(0, 0.6, 0.375), blkm)
	Mk.box(pv, Vector3(0.38, 0.5, 0.004), Vector3(0, 0.92, 0.752), silver)
	_t3(pv, "UPS  10 kVA", Vector3(0, 1.135, 0.7545), 20, Color("#2b2d31"))
	Mk.box(pv, Vector3(0.18, 0.1, 0.002), Vector3(0, 1.045, 0.7545), Mk.mat(Color("#0b1a24"), 0.25))
	_ups_lcd = _scr(lv, Vector3(-0.084, 1.088, 0.756), 12, Color("#8fd3ff"))
	for i in 4:
		var m := _lampm([Color("#35d36a"), Color("#ffb020"), Color("#ffb020"), Color("#ff3b30")][i])
		_ups_l.append(m)
		Mk.box(pv, Vector3(0.014, 0.007, 0.002), Vector3(-0.075 + i * 0.05, 0.975, 0.7545), m)
		_t3(pv, ["정상", "배터리", "우회", "고장"][i], Vector3(-0.075 + i * 0.05, 0.962, 0.7545), 9, Color("#2b2d31"), false)
	for i in 3:
		Mk.cyl(pv, 0.011, 0.006, Vector3(-0.05 + i * 0.05, 0.915, 0.756), Mk.mat(Color("#55585e"), 0.4), Vector3(90, 0, 0), -1.0, 14)
	_t3(pv, "시험", Vector3(-0.05, 0.893, 0.7545), 10, Color("#2b2d31"), false)
	for i in 9:
		Mk.box(pv, Vector3(0.3, 0.008, 0.002), Vector3(0, 0.14 + i * 0.05, 0.751), Mk.mat(Color("#101113"), 0.6))
	# 배터리반
	var pb := _pv(Vector3(9.07, 0, ZN), 0.0)
	Mk.box(pb, Vector3(0.5, 1.2, 0.75), Vector3(0, 0.6, 0.375), blkm)
	_seam(pb, Vector3(0, 0.6, 0.75), 0.46, 1.12)
	Mk.box(pb, Vector3(0.02, 0.14, 0.03), Vector3(0.19, 0.65, 0.765), silver)
	_plate(pb, Vector3(0, 1.05, 0.75), 0.3, 0.06, "배터리반 · 192V 100Ah", 16, Color("#b9bcc0"))
	Mk.box(pb, Vector3(0.08, 0.035, 0.002), Vector3(-0.12, 0.92, 0.751), Mk.mat(Color("#11140f"), 0.3))
	_t3(pb, "24 도", Vector3(-0.12, 0.92, 0.7525), 14, Color("#ffb64a"), false, false)
	for i in 6:
		Mk.box(pb, Vector3(0.36, 0.008, 0.002), Vector3(0, 0.12 + i * 0.05, 0.751), Mk.mat(Color("#101113"), 0.6))
	# 판에서 천장 선반으로 오르는 굵은 선
	for k in 2:
		Mk.tube(st, [Vector3(8.55 + k * 0.08, 1.2, -1.9), Vector3(8.55 + k * 0.08, 1.6, -1.9), Vector3(8.55 + k * 0.08, 2.33, -1.85)], 0.014, Mk.mat(Color("#1b1c1f"), 0.6))
	_blk(Vector3(0.92, 1.25, 0.76), pv, Vector3(0.235, 0.62, 0.38))
	_use("ups", Vector3(0.36, 0.3, 0.1), pv, Vector3(0, 1.0, 0.8))
	_s_ups = _snd(position + pv.transform * Vector3(0, 1.0, 0.75), _beep_wav(2100.0, 0.12, 2.0), -14.0, 9.0)


# --- 5. 통신 랙 (콘솔 서랍) ----------------------------------------------------------------------

func _rack() -> void:
	var pv := _pv(Vector3(X1, 0, -0.6), -90.0)
	var lv := _twin(pv)
	var frame := Mk.mat(Color("#17181b"), 0.45, 0.3)
	for sx in [-0.28, 0.28]:
		for sz in [0.02, 0.78]:
			Mk.box(pv, Vector3(0.04, 1.96, 0.04), Vector3(sx, 1.0, sz), frame)
	Mk.box(pv, Vector3(0.6, 0.04, 0.8), Vector3(0, 2.0, 0.4), frame)
	Mk.box(pv, Vector3(0.6, 0.06, 0.8), Vector3(0, 0.03, 0.4), frame)
	for sx in [-0.29, 0.29]:
		Mk.box(pv, Vector3(0.012, 1.9, 0.72), Vector3(sx, 1.0, 0.4), Mk.mat(Color("#222428"), 0.5, 0.2))
	Mk.box(pv, Vector3(0.56, 1.9, 0.01), Vector3(0, 1.0, 0.045), Mk.mat(Color("#222428"), 0.5, 0.2))
	for sx in [-0.235, 0.235]:
		Mk.box(pv, Vector3(0.018, 1.88, 0.02), Vector3(sx, 1.0, 0.71), Mk.mat(Color("#3a3c41"), 0.4, 0.5))
	for x in [-0.12, 0.12]:
		Mk.cyl(pv, 0.05, 0.006, Vector3(x, 2.023, 0.4), Mk.mat(Color("#0c0d0f"), 0.6), Vector3.ZERO, -1.0, 20)
	_t3(pv, "통신 랙 1", Vector3(0, 2.0, 0.8205), 22, Color("#e8e9ec"))
	# LED 재질 넷: 섞어서 깜박이면 데이터가 흐르는 것처럼 보인다
	for c in [Color("#39d353"), Color("#39d353"), Color("#7cf08a"), Color("#f5a524")]:
		_leds.append(_lampm(c))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var body := Mk.mat(Color("#2a2d33"), 0.4, 0.4)
	var port := Mk.mat(Color("#0d0e10"), 0.6)
	# 패치 패널 + 꽂힌 선
	Mk.box(pv, Vector3(0.48, 0.044, 0.04), Vector3(0, 1.76, 0.7), Mk.mat(Color("#141518"), 0.5))
	var cords := [Color("#3a72c8"), Color("#e8e6df"), Color("#e0b23a"), Color("#c8323d"), Color("#4f9a3a"), Color("#3a72c8")]
	for i in 24:
		var px := -0.2 + i * 0.0174
		Mk.box(pv, Vector3(0.012, 0.01, 0.002), Vector3(px, 1.758, 0.7205), port)
		if i % 3 != 2:
			var cm := Mk.mat(cords[i % cords.size()], 0.55)
			Mk.tube(pv, [Vector3(px, 1.758, 0.722), Vector3(px, 1.75, 0.745), Vector3(px * 0.6, 1.67, 0.75), Vector3(px * 0.8, 1.6, 0.74), Vector3(px, 1.56, 0.722)], 0.0025, cm)
	Mk.box(pv, Vector3(0.48, 0.04, 0.05), Vector3(0, 1.66, 0.7), Mk.mat(Color("#141518"), 0.5))
	for i in 5:
		Mk.box(pv, Vector3(0.03, 0.03, 0.02), Vector3(-0.18 + i * 0.09, 1.66, 0.73), Mk.mat(Color("#141518"), 0.5))
	# 스위치 둘
	for s in 2:
		var y := 1.56 - s * 0.1
		Mk.box(pv, Vector3(0.48, 0.044, 0.32), Vector3(0, y, 0.56), body)
		for i in 24:
			var px := -0.2 + i * 0.0165
			Mk.box(pv, Vector3(0.011, 0.009, 0.002), Vector3(px, y - 0.006, 0.7205), port)
			Mk.box(pv, Vector3(0.004, 0.003, 0.001), Vector3(px, y + 0.012, 0.7205), _leds[rng.randi() % 4])
		Mk.box(pv, Vector3(0.03, 0.02, 0.002), Vector3(0.215, y, 0.7205), Mk.mat(Color("#c9cbcf"), 0.4))
	# 라우터 · 서버
	Mk.box(pv, Vector3(0.48, 0.044, 0.35), Vector3(0, 1.36, 0.545), Mk.mat(Color("#33363d"), 0.4, 0.4))
	for i in 8:
		Mk.box(pv, Vector3(0.005, 0.004, 0.001), Vector3(-0.18 + i * 0.03, 1.365, 0.7205), _leds[rng.randi() % 4])
	_t3(pv, "방화벽", Vector3(0.15, 1.36, 0.7205), 12, Color("#c9ccd2"), false)
	Mk.box(pv, Vector3(0.48, 0.088, 0.6), Vector3(0, 0.84, 0.42), Mk.mat(Color("#2a2d33"), 0.4, 0.4))
	for i in 4:
		Mk.box(pv, Vector3(0.1, 0.03, 0.002), Vector3(-0.16 + i * 0.105, 0.86, 0.7205), Mk.mat(Color("#4a4d55"), 0.4, 0.3))
		Mk.box(pv, Vector3(0.006, 0.004, 0.001), Vector3(-0.2 + i * 0.105, 0.86, 0.7215), _leds[rng.randi() % 4])
	_t3(pv, "golmok-b1-01", Vector3(0, 0.82, 0.7205), 12, Color("#c9ccd2"), false)
	for y in [0.45, 0.6]:
		Mk.box(pv, Vector3(0.48, 0.13, 0.01), Vector3(0, y, 0.715), Mk.mat(Color("#141518"), 0.5))
	# 앞문: 망사 유리문이 열려 있다
	var dr := Node3D.new()
	dr.position = Vector3(-0.3, 0, 0.8)
	dr.rotation_degrees.y = -110.0
	pv.add_child(dr)
	for sy in [0.06, 1.94]:
		Mk.box(dr, Vector3(0.6, 0.03, 0.02), Vector3(0.3, sy, 0), frame)
	for sx in [0.015, 0.585]:
		Mk.box(dr, Vector3(0.03, 1.9, 0.02), Vector3(sx, 1.0, 0), frame)
	Mk.box(dr, Vector3(0.54, 1.85, 0.004), Vector3(0.3, 1.0, 0), Mk.glass(Color(0.08, 0.09, 0.1, 0.55))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Mk.box(dr, Vector3(0.02, 0.16, 0.03), Vector3(0.56, 1.0, 0.02), chrome_m)
	# 콘솔 서랍 (1U): 꺼내면 화면이 일어난다
	for sx in [-0.225, 0.225]:
		Mk.box(pv, Vector3(0.01, 0.03, 0.5), Vector3(sx, 1.04, 0.46), Mk.mat(Color("#3a3c41"), 0.4, 0.5))
	_kvm = Node3D.new()
	_kvm.position = Vector3(0, 1.05, 0)
	lv.add_child(_kvm)
	var kb := Node3D.new()
	_kvm.add_child(kb)
	Mk.box(kb, Vector3(0.44, 0.016, 0.5), Vector3(0, -0.012, 0.47), Mk.mat(Color("#222428"), 0.5, 0.3))
	Mk.box(kb, Vector3(0.48, 0.042, 0.02), Vector3(0, 0, 0.73), Mk.mat(Color("#18191c"), 0.45, 0.3))
	for sx in [-0.21, 0.21]:
		Mk.box(kb, Vector3(0.016, 0.03, 0.03), Vector3(sx, 0, 0.75), chrome_m)
	Mk.box(kb, Vector3(0.36, 0.006, 0.13), Vector3(0, -0.001, 0.63), Mk.mat(Color("#2f3136"), 0.5))
	for r in 4:
		Mk.box(kb, Vector3(0.33, 0.004, 0.022), Vector3(0, 0.003, 0.585 + r * 0.03), Mk.mat(Color("#55585e"), 0.5))
	Mk.box(kb, Vector3(0.07, 0.003, 0.04), Vector3(0.12, 0.002, 0.69), Mk.mat(Color("#45484e"), 0.3))
	Mk.merge(kb)
	_kvm_lid = Node3D.new()
	_kvm_lid.position = Vector3(0, 0.008, 0.25)
	_kvm.add_child(_kvm_lid)
	var ld := Node3D.new()
	_kvm_lid.add_child(ld)
	Mk.box(ld, Vector3(0.42, 0.008, 0.31), Vector3(0, 0.004, 0.155), Mk.mat(Color("#222428"), 0.5, 0.3))
	Mk.box(ld, Vector3(0.38, 0.002, 0.25), Vector3(0, -0.0005, 0.15), Mk.mat(Color("#0a1420"), 0.2))
	Mk.merge(ld)
	var kt := _scr(_kvm_lid, Vector3(-0.175, -0.002, 0.27), 12, Color("#a8d8ff"))
	kt.rotation_degrees.x = 90.0
	kt.text = "골목 뽑기방 서버 콘솔\n\n서버  golmok-b1-01\n가동  41일 6시간\nCPU 온도  47 도\n디스크  61% 사용\n\nlogin: _"
	_blk(Vector3(0.62, 2.05, 0.82), pv, Vector3(0, 1.02, 0.41))
	_use("kvm", Vector3(0.5, 0.16, 0.16), pv, Vector3(0, 1.05, 0.8))


# --- 6. 통신 단자함 -----------------------------------------------------------------------------

func _mdf() -> void:
	var pv := _pv(Vector3(X1, 0, 0.55), -90.0)
	var lv := _twin(pv)
	var cg := Mk.mat(Color("#dcdad2"), 0.6, 0.1)
	Mk.box(pv, Vector3(0.8, 1.0, 0.01), Vector3(0, 1.3, 0.005), cg)
	for sx in [-0.395, 0.395]:
		Mk.box(pv, Vector3(0.01, 1.0, 0.22), Vector3(sx, 1.3, 0.11), cg)
	for sy in [0.805, 1.795]:
		Mk.box(pv, Vector3(0.78, 0.01, 0.22), Vector3(0, sy, 0.11), cg)
	# 안: 단자 블록 세 줄 (색 선), 광 단자함, 광 모뎀
	var wires := [Color("#3a72c8"), Color("#e07a2a"), Color("#4f9a3a"), Color("#8a5a3a"), Color("#8d9196")]
	for r in 3:
		var y := 1.62 - r * 0.12
		Mk.box(pv, Vector3(0.6, 0.03, 0.03), Vector3(0, y, 0.025), Mk.mat(Color("#f2f1ec"), 0.6))
		for i in 20:
			Mk.box(pv, Vector3(0.006, 0.004, 0.004), Vector3(-0.28 + i * 0.03, y + 0.017, 0.035), Mk.mat(wires[i % wires.size()], 0.5))
		Mk.tube(pv, [Vector3(-0.31, y, 0.03), Vector3(-0.35, y - 0.05, 0.05), Vector3(-0.35, 0.86, 0.05)], 0.008, Mk.mat(Color("#8d9196"), 0.6))
	Mk.box(pv, Vector3(0.32, 0.12, 0.08), Vector3(-0.16, 1.06, 0.05), Mk.mat(Color("#3a3d44"), 0.5, 0.3))
	Mk.tube(pv, [Vector3(-0.2, 1.12, 0.06), Vector3(-0.24, 1.2, 0.09), Vector3(0.1, 1.23, 0.09), Vector3(0.15, 1.1, 0.12)], 0.003, Mk.mat(Color("#f2c230"), 0.5))
	Mk.box(pv, Vector3(0.18, 0.04, 0.13), Vector3(0.2, 1.06, 0.075), white_m)
	for i in 3:
		var m := _lampm([Color("#39d353"), Color("#39d353"), Color("#39d353")][i])
		_ont_l.append(m)
		Mk.box(pv, Vector3(0.008, 0.005, 0.002), Vector3(0.16 + i * 0.03, 1.07, 0.1405), m)
		_t3(pv, ["광", "인터넷", "LAN"][i], Vector3(0.16 + i * 0.03, 1.058, 0.1405), 8, Color("#5d6066"), false)
	_plate(pv, Vector3(0.2, 0.92, 0.01), 0.3, 0.05, "회선 3 · 광 1", 16)
	# 문: 오른쪽 경첩, 앞으로 연다
	_mdf_door = Node3D.new()
	_mdf_door.position = Vector3(0.4, 0.8, 0.22)
	lv.add_child(_mdf_door)
	var dn := Node3D.new()
	_mdf_door.add_child(dn)
	Mk.box(dn, Vector3(0.8, 1.0, 0.015), Vector3(-0.4, 0.5, 0.0075), cg)
	Mk.box(dn, Vector3(0.02, 0.1, 0.02), Vector3(-0.74, 0.5, 0.025), chrome_m)
	Mk.box(dn, Vector3(0.36, 0.08, 0.002), Vector3(-0.4, 0.82, 0.016), Mk.mat(Color("#1f3b6e"), 0.5))
	Mk.box(dn, Vector3(0.3, 0.05, 0.002), Vector3(-0.4, 0.7, 0.016), ylw_m)
	Mk.merge(dn)
	_t3(_mdf_door, "통신 단자함", Vector3(-0.4, 0.82, 0.0175), 34, Color("#f4f6fa"))
	_t3(_mdf_door, "관계자 외 개폐 금지", Vector3(-0.4, 0.7, 0.0175), 22)
	_blk(Vector3(0.8, 1.0, 0.24), pv, Vector3(0, 1.3, 0.12))
	_use("mdf", Vector3(0.8, 1.0, 0.1), pv, Vector3(0, 1.3, 0.26))


# --- 7. 제습기 -----------------------------------------------------------------------------------

func _dehum() -> void:
	var pv := _pv(Vector3(X1, 0, 1.75), -90.0)
	var lv := _twin(pv)
	var wm := Mk.mat(Color("#eeeeea"), 0.45)
	Mk.soft(pv, Vector3(0.44, 0.64, 0.3), Vector3(0, 0.38, 0.21), wm, 0.03)
	Mk.box(pv, Vector3(0.4, 0.04, 0.28), Vector3(0, 0.04, 0.21), Mk.mat(Color("#55585e"), 0.5))
	for sx in [-0.16, 0.16]:
		for sz in [0.1, 0.32]:
			Mk.cyl(pv, 0.02, 0.02, Vector3(sx, 0.02, sz), dk_m, Vector3(0, 0, 90), -1.0, 12)
	Mk.box(pv, Vector3(0.44, 0.004, 0.002), Vector3(0, 0.26, 0.3605), Mk.mat(Color("#b9bcc0"), 0.5))
	Mk.box(pv, Vector3(0.12, 0.03, 0.002), Vector3(0, 0.2, 0.3605), Mk.mat(Color("#b9bcc0"), 0.5))
	_t3(pv, "물통", Vector3(0, 0.2, 0.362), 14)
	Mk.box(pv, Vector3(0.18, 0.06, 0.002), Vector3(0, 0.6, 0.3605), Mk.mat(Color("#0b1a24"), 0.25))
	_dh_lcd = _t3(lv, "", Vector3(0, 0.6, 0.3625), 26, Color("#8fd3ff"), false, false)
	_dh_led = _lampm(Color("#39d353"))
	Mk.sph(pv, 0.006, Vector3(0.12, 0.6, 0.361), _dh_led, Vector3(1, 1, 0.5), 8)
	Mk.cyl(pv, 0.014, 0.006, Vector3(0.12, 0.555, 0.363), Mk.mat(Color("#55585e"), 0.4), Vector3(90, 0, 0), -1.0, 14)
	_t3(pv, "제습기", Vector3(-0.1, 0.52, 0.361), 18)
	Mk.box(pv, Vector3(0.3, 0.004, 0.16), Vector3(0, 0.702, 0.2), Mk.mat(Color("#2a2c30"), 0.6))
	_dh_flap = Node3D.new()
	_dh_flap.position = Vector3(0, 0.705, 0.12)
	lv.add_child(_dh_flap)
	Mk.box(_dh_flap, Vector3(0.3, 0.006, 0.16), Vector3(0, 0.003, 0.08), Mk.mat(Color("#dcdcd8"), 0.45))
	_blk(Vector3(0.46, 0.75, 0.34), pv, Vector3(0, 0.37, 0.21))
	_use("dh", Vector3(0.46, 0.72, 0.36), pv, Vector3(0, 0.37, 0.21))
	_s_dh = _snd(position + pv.transform * Vector3(0, 0.6, 0.2), _fan_wav(), -16.0, 8.0)


# --- 8. 집수정과 배수 펌프 제어반 -----------------------------------------------------------------

func _pump() -> void:
	# 집수정 덮개: 무늬 철판, 둘레 앵글, 손잡이
	var pit := Vector3(7.9, 0, 1.5)
	Mk.box(st, Vector3(0.9, 0.012, 0.7), pit + Vector3(0, 0.006, 0), steel_m)
	for i in 8:
		for j in 6:
			Mk.box(st, Vector3(0.03, 0.003, 0.008), pit + Vector3(-0.39 + i * 0.11 + (j % 2) * 0.05, 0.0135, -0.28 + j * 0.11), steel_m, Vector3(0, 45 if (i + j) % 2 == 0 else -45, 0))
	for sz in [-0.36, 0.36]:
		Mk.box(st, Vector3(0.94, 0.016, 0.02), pit + Vector3(0, 0.008, sz), Mk.mat(Color("#55585e"), 0.5, 0.4))
	for sx in [-0.46, 0.46]:
		Mk.box(st, Vector3(0.02, 0.016, 0.7), pit + Vector3(sx, 0.008, 0), Mk.mat(Color("#55585e"), 0.5, 0.4))
	Mk.tube(st, [pit + Vector3(-0.08, 0.012, -0.2), pit + Vector3(-0.08, 0.03, -0.2), pit + Vector3(0.08, 0.03, -0.2), pit + Vector3(0.08, 0.012, -0.2)], 0.006, steel_m)
	_t3(st, "집수정", pit + Vector3(0.2, 0.0151, 0.1), 40, Color("#2b2d31")).rotation_degrees = Vector3(-90, 0, 0)
	# 토출관: 덮개에서 올라와 벽을 따라 천장으로 (역지 밸브 · 게이트 밸브)
	var pipe := Mk.mat(Color("#6d7f86"), 0.4, 0.5)
	var px := 7.62
	Mk.tube(st, [Vector3(px, 0.012, 1.8), Vector3(px, 0.4, 1.8), Vector3(px, 0.5, 1.9), Vector3(px, 0.6, 2.1), Vector3(px, 2.6, 2.1)], 0.04, pipe)
	Mk.cyl(st, 0.06, 0.02, Vector3(px, 0.02, 1.8), Mk.mat(Color("#55585e"), 0.5, 0.4), Vector3.ZERO, -1.0, 18)
	Mk.cyl(st, 0.055, 0.14, Vector3(px, 1.0, 2.1), Mk.mat(Color("#3f5f8f"), 0.4, 0.3), Vector3.ZERO, -1.0, 18)
	_t3(st, "역지 밸브", Vector3(px, 1.0, 2.04), 13).rotation_degrees.y = 180.0
	Mk.cyl(st, 0.05, 0.1, Vector3(px, 1.45, 2.1), Mk.mat(Color("#3f5f8f"), 0.4, 0.3), Vector3.ZERO, -1.0, 18)
	Mk.cyl(st, 0.012, 0.12, Vector3(px, 1.45, 2.03), steel_m, Vector3(90, 0, 0), -1.0, 10)
	var ring: Array = []
	for k in 16:
		ring.append(Vector3(px + cos(k * TAU / 16.0) * 0.07, 1.45 + sin(k * TAU / 16.0) * 0.07, 1.965))
	Mk.tube(st, ring, 0.007, red_m, true)
	for k in 2:
		Mk.box(st, Vector3(0.14, 0.008, 0.008), Vector3(px, 1.45, 1.965), red_m, Vector3(0, 0, k * 90.0))
	for fy in [0.75, 1.75, 2.3]:
		Mk.box(st, Vector3(0.1, 0.03, 0.06), Vector3(px, fy, 2.17), steel_m)
	# 제어반
	var pv := _pv(Vector3(8.75, 0, ZS), 180.0)
	var lv := _twin(pv)
	Mk.box(pv, Vector3(0.4, 0.55, 0.18), Vector3(0, 1.45, 0.09), Mk.mat(Color("#d9d7ce"), 0.55, 0.1))
	_seam(pv, Vector3(0, 1.45, 0.18), 0.37, 0.52)
	_plate(pv, Vector3(0, 1.67, 0.18), 0.3, 0.045, "배수 펌프 제어반", 20)
	Mk.box(pv, Vector3(0.05, 0.31, 0.004), Vector3(-0.12, 1.42, 0.182), dk_m)
	for i in 10:
		var m := _lampm(Color("#3fa9ff") if i < 8 else Color("#ff6a3d"))
		_seg.append(m)
		Mk.box(pv, Vector3(0.032, 0.022, 0.003), Vector3(-0.12, 1.29 + i * 0.029, 0.1855), m)
	_t3(pv, "만수", Vector3(-0.06, 1.57, 0.1805), 12)
	_t3(pv, "저수", Vector3(-0.06, 1.29, 0.1805), 12)
	for i in 2:
		var m := _lampm([Color("#ff3b30"), Color("#35d36a")][i])
		_pump_l.append(m)
		_pilot(pv, Vector3(0.05 + i * 0.08, 1.56, 0.18), 0.012, m)
		_t3(pv, ["운전", "정지"][i], Vector3(0.05 + i * 0.08, 1.532, 0.1805), 12)
	Mk.cyl(pv, 0.016, 0.014, Vector3(0.05, 1.45, 0.187), Mk.mat(Color("#141518"), 0.4), Vector3(90, 0, 0), -1.0, 14)
	Mk.cyl(pv, 0.016, 0.014, Vector3(0.13, 1.45, 0.187), red_m, Vector3(90, 0, 0), -1.0, 14)
	_t3(pv, "수동 운전", Vector3(0.05, 1.42, 0.1805), 11)
	_t3(pv, "정지", Vector3(0.13, 1.42, 0.1805), 11)
	Mk.box(pv, Vector3(0.14, 0.04, 0.002), Vector3(0.09, 1.33, 0.181), Mk.mat(Color("#0d1f14"), 0.25))
	_pump_lcd = _t3(lv, "", Vector3(0.09, 1.33, 0.1825), 18, Color("#8cff9e"), false, false)
	_t3(pv, "자동: 수위 85%에서 돌아요", Vector3(0, 1.22, 0.1805), 11, Color("#5d6066"), false)
	Mk.tube(st, [Vector3(8.75, 1.175, 2.12), Vector3(8.75, 0.3, 2.12), Vector3(8.3, 0.02, 1.85)], 0.01, Mk.mat(Color("#2b2d31"), 0.6))
	_blk(Vector3(0.4, 0.55, 0.2), pv, Vector3(0, 1.45, 0.1))
	_use("pump", Vector3(0.4, 0.55, 0.1), pv, Vector3(0, 1.45, 0.22))
	_s_pump = _snd(position + pit + Vector3(0, 0.2, 0), _hum_wav(), -12.0, 10.0)


# --- 9. 누전 경보기 -----------------------------------------------------------------------------

func _eld() -> void:
	var pv := _pv(Vector3(7.1, 0, ZS), 180.0)
	var lv := _twin(pv)
	Mk.box(pv, Vector3(0.22, 0.3, 0.09), Vector3(0, 1.5, 0.045), Mk.mat(Color("#e3e2dc"), 0.5))
	_t3(pv, "누전 경보기", Vector3(0, 1.625, 0.0905), 20)
	Mk.box(pv, Vector3(0.14, 0.045, 0.002), Vector3(0, 1.57, 0.091), Mk.mat(Color("#11140f"), 0.3))
	_eld_lcd = _t3(lv, "", Vector3(0, 1.57, 0.0925), 22, Color("#ff7a5a"), false, false)
	for i in 2:
		var m := _lampm([Color("#35d36a"), Color("#ff3b30")][i])
		_eld_l.append(m)
		_pilot(pv, Vector3(-0.05 + i * 0.1, 1.505, 0.09), 0.011, m)
		_t3(pv, ["전원", "경보"][i], Vector3(-0.05 + i * 0.1, 1.48, 0.0905), 12)
	Mk.cyl(pv, 0.018, 0.012, Vector3(0, 1.415, 0.096), ylw_m, Vector3(90, 0, 0), -1.0, 16)
	_t3(pv, "시험", Vector3(0, 1.385, 0.0905), 13)
	for i in 5:
		Mk.cyl(pv, 0.003, 0.002, Vector3(-0.08 + i * 0.006, 1.39, 0.0905), dk_m, Vector3(90, 0, 0), -1.0, 8)
	Mk.box(pv, Vector3(0.025, 0.4, 0.025), Vector3(0, 1.85, 0.03), Mk.mat(Color("#8d9196"), 0.5))
	_use("eld", Vector3(0.22, 0.3, 0.1), pv, Vector3(0, 1.5, 0.1))
	_s_eld = _snd(position + pv.transform * Vector3(0, 1.5, 0.1), _beep_wav(2700.0, 0.22, 0.45), -12.0, 9.0)


# --- 10. 비상 조명 --------------------------------------------------------------------------------

func _emerg() -> void:
	var pv := _pv(Vector3(6.0, 0, ZS), 180.0)
	var lv := _twin(pv)
	Mk.box(pv, Vector3(0.36, 0.13, 0.1), Vector3(0, 2.33, 0.05), white_m)
	_t3(pv, "비상 조명", Vector3(0, 2.35, 0.1005), 16)
	_em_led = _lampm(Color("#39d353"))
	Mk.box(pv, Vector3(0.012, 0.006, 0.002), Vector3(0.09, 2.31, 0.1005), _em_led)
	_t3(pv, "충전", Vector3(0.09, 2.298, 0.1005), 9)
	for sx in [-1.0, 1.0]:
		var hd := Node3D.new()
		hd.position = Vector3(sx * 0.13, 2.25, 0.1)
		hd.rotation_degrees = Vector3(35, sx * 20.0, 0)
		pv.add_child(hd)
		Mk.cyl(hd, 0.045, 0.07, Vector3(0, 0, 0.03), white_m, Vector3(90, 0, 0), 0.05, 18)
		var m := _lampm(Color("#fff3d6"))
		_em_heads.append(m)
		Mk.cyl(hd, 0.044, 0.004, Vector3(0, 0, 0.066), m, Vector3(90, 0, 0), -1.0, 18)
		var sp := SpotLight3D.new()
		sp.position = position + pv.transform * (hd.transform * Vector3(0, 0, 0.08))
		sp.rotation = (pv.basis * hd.basis).get_euler()
		sp.rotate_object_local(Vector3.UP, PI)
		sp.spot_range = 6.0
		sp.spot_angle = 50.0
		sp.light_energy = 1.4
		sp.light_color = Color(1.0, 0.95, 0.85)
		sp.visible = false
		fl.add_child(sp)
		_em_spots.append(sp)
	Mk.tube(pv, [Vector3(0.0, 2.265, 0.06), Vector3(0.0, 2.0, 0.07)], 0.0015, Mk.mat(Color("#e8e6df"), 0.6))
	Mk.cyl(pv, 0.012, 0.03, Vector3(0, 1.985, 0.07), red_m, Vector3.ZERO, -1.0, 12)
	_t3(pv, "시험", Vector3(0, 1.95, 0.08), 12)
	_use("em", Vector3(0.4, 0.45, 0.2), pv, Vector3(0, 2.15, 0.1))


# --- 안전 수칙 (벽 게시물) ------------------------------------------------------------------------

func _poster() -> void:
	var pv := _pv(Vector3(6.55, 0, ZS), 180.0)
	Mk.box(pv, Vector3(0.42, 0.56, 0.006), Vector3(0, 1.52, 0.003), Mk.mat(Color("#1f3b6e"), 0.6))
	Mk.box(pv, Vector3(0.39, 0.44, 0.002), Vector3(0, 1.49, 0.007), Mk.mat(Color("#fbfaf6"), 0.9))
	_t3(pv, "EPS실 안전 수칙", Vector3(0, 1.77, 0.0065), 30, Color("#f4f6fa"))
	var tx := _t3(pv, "1. 혼자 작업하지 않아요\n2. 절연 장갑과 안전모를 써요\n3. 차단한 뒤 검전기로 확인해요\n4. 젖은 손으로 만지지 않아요\n5. 작업 중 표지를 걸어 둬요\n6. 끝나면 점검 일지에 적어요", Vector3(-0.175, 1.69, 0.0085), 18)
	tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tx.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tx.line_spacing = 6.0


# --- 11. 공구함 ------------------------------------------------------------------------------------

func _tools() -> void:
	var pv := _pv(Vector3(5.75, 0, ZS), 180.0)
	var lv := _twin(pv)
	var rm := Mk.mat(Color("#b8322e"), 0.4, 0.3)
	var rd := Mk.mat(Color("#a02a26"), 0.4, 0.3)
	Mk.box(pv, Vector3(0.68, 0.88, 0.46), Vector3(0, 0.52, 0.25), rm)
	Mk.box(pv, Vector3(0.7, 0.015, 0.48), Vector3(0, 0.9675, 0.25), Mk.mat(Color("#1b1c1e"), 0.85))
	for sx in [-0.28, 0.28]:
		for sz in [0.08, 0.42]:
			Mk.cyl(pv, 0.035, 0.03, Vector3(sx, 0.04, sz), dk_m, Vector3(0, 0, 90), -1.0, 14)
			Mk.box(pv, Vector3(0.04, 0.04, 0.05), Vector3(sx, 0.07, sz), steel_m)
	Mk.tube(pv, [Vector3(0.34, 0.75, 0.1), Vector3(0.39, 0.78, 0.1), Vector3(0.39, 0.78, 0.4), Vector3(0.34, 0.75, 0.4)], 0.01, chrome_m)
	_plate(pv, Vector3(0, 0.89, 0.48), 0.2, 0.03, "절연 공구", 14)
	# 위에 놓인 것: 검전기, 클램프 미터
	Mk.cyl(pv, 0.012, 0.18, Vector3(-0.18, 0.99, 0.2), Mk.mat(Color("#f2c230"), 0.5), Vector3(0, 0, 90), -1.0, 12)
	Mk.cyl(pv, 0.005, 0.05, Vector3(-0.295, 0.99, 0.2), red_m, Vector3(0, 0, 90), -1.0, 8)
	Mk.box(pv, Vector3(0.08, 0.035, 0.2), Vector3(0.15, 0.995, 0.25), Mk.mat(Color("#e0b23a"), 0.5))
	Mk.box(pv, Vector3(0.05, 0.004, 0.04), Vector3(0.15, 1.014, 0.22), Mk.mat(Color("#0d1f14"), 0.3))
	Mk.tube(pv, [Vector3(0.15, 0.995, 0.35), Vector3(0.2, 0.995, 0.41), Vector3(0.15, 0.995, 0.46), Vector3(0.1, 0.995, 0.41), Vector3(0.15, 0.995, 0.35)], 0.008, Mk.mat(Color("#1b1c1e"), 0.5))
	# 서랍 넷 (위에서부터)
	var hs := [0.12, 0.12, 0.18, 0.28]
	var y := 0.9
	for k in 4:
		var h: float = hs[k]
		var cy := y - h / 2.0
		y -= h
		var d := Node3D.new()
		d.position = Vector3(0, cy, 0)
		lv.add_child(d)
		var dn := Node3D.new()
		d.add_child(dn)
		Mk.box(dn, Vector3(0.64, h - 0.012, 0.016), Vector3(0, 0, 0.488), rd)
		Mk.box(dn, Vector3(0.5, 0.016, 0.022), Vector3(0, h / 2.0 - 0.03, 0.506), chrome_m)
		Mk.box(dn, Vector3(0.6, h - 0.03, 0.42), Vector3(0, -0.004, 0.27), Mk.mat(Color("#3a3c41"), 0.6))
		var top := (h - 0.03) / 2.0 - 0.004
		match k:
			0:
				for i in 6:
					var hc := Mk.mat([Color("#e0b23a"), Color("#c8323d"), Color("#3a72c8")][i % 3], 0.5)
					Mk.cyl(dn, 0.012, 0.1, Vector3(-0.22 + i * 0.07, top + 0.012, 0.2), hc, Vector3(90, 0, 0), -1.0, 10)
					Mk.cyl(dn, 0.003, 0.12, Vector3(-0.22 + i * 0.07, top + 0.012, 0.31), steel_m, Vector3(90, 0, 0), -1.0, 6)
				Mk.box(dn, Vector3(0.05, 0.015, 0.16), Vector3(0.22, top + 0.008, 0.25), Mk.mat(Color("#c8323d"), 0.5))
			1:
				for i in 7:
					Mk.box(dn, Vector3(0.025 + i * 0.002, 0.006, 0.16 + i * 0.015), Vector3(-0.24 + i * 0.07, top + 0.003, 0.27), steel_m)
					Mk.cyl(dn, 0.018 + i * 0.001, 0.006, Vector3(-0.24 + i * 0.07, top + 0.003, 0.18 - i * 0.008), steel_m, Vector3.ZERO, -1.0, 12)
			2:
				Mk.box(dn, Vector3(0.1, 0.04, 0.18), Vector3(-0.15, top + 0.02, 0.27), Mk.mat(Color("#f2c230"), 0.5))
				Mk.box(dn, Vector3(0.07, 0.003, 0.05), Vector3(-0.15, top + 0.041, 0.22), Mk.mat(Color("#0d1f14"), 0.3))
				Mk.cyl(dn, 0.018, 0.01, Vector3(-0.15, top + 0.045, 0.3), dk_m, Vector3.ZERO, -1.0, 14)
				Mk.box(dn, Vector3(0.08, 0.035, 0.22), Vector3(0.1, top + 0.018, 0.27), Mk.mat(Color("#e0b23a"), 0.5))
				Mk.tube(dn, [Vector3(-0.1, top + 0.01, 0.38), Vector3(0.0, top + 0.01, 0.42), Vector3(0.2, top + 0.01, 0.4)], 0.004, red_m)
				Mk.tube(dn, [Vector3(-0.12, top + 0.01, 0.38), Vector3(-0.02, top + 0.01, 0.44), Vector3(0.2, top + 0.01, 0.43)], 0.004, dk_m)
			3:
				for i in 2:
					Mk.soft(dn, Vector3(0.12, 0.03, 0.3), Vector3(-0.16 + i * 0.14, top + 0.015, 0.27), Mk.mat(Color("#e8742a"), 0.8), 0.012)
				Mk.cyl(dn, 0.015, 0.2, Vector3(0.18, top + 0.016, 0.27), Mk.mat(Color("#f2c230"), 0.5), Vector3(90, 0, 0), -1.0, 12)
				Mk.sph(dn, 0.1, Vector3(0.18, top + 0.06, 0.12), Mk.mat(Color("#f2f1ec"), 0.4), Vector3(1, 0.6, 1), 16)
		Mk.merge(dn)
		_drw.append(d)
		_use("dr:%d" % k, Vector3(0.64, h, 0.08), pv, Vector3(0, cy, 0.52))
	_blk(Vector3(0.72, 1.0, 0.5), pv, Vector3(0, 0.5, 0.25))


# --- 12. 점검 일지 (칸막이 동쪽 면) ----------------------------------------------------------------

func _logbook() -> void:
	var pv := _pv(Vector3(5.2, 0, -0.15), 90.0)
	var lv := _twin(pv)
	Mk.box(pv, Vector3(0.24, 0.33, 0.004), Vector3(0, 1.42, 0.002), Mk.mat(Color("#8a6a4a"), 0.7))
	Mk.box(pv, Vector3(0.21, 0.28, 0.001), Vector3(0, 1.4, 0.0045), Mk.mat(Color("#fbfaf6"), 0.95))
	Mk.box(pv, Vector3(0.1, 0.03, 0.012), Vector3(0, 1.575, 0.008), chrome_m)
	Mk.cyl(pv, 0.004, 0.012, Vector3(0, 1.62, 0.006), steel_m, Vector3(90, 0, 0), -1.0, 8)
	_t3(pv, "EPS실 점검 일지", Vector3(0, 1.528, 0.0056), 22)
	Mk.box(pv, Vector3(0.19, 0.001, 0.0005), Vector3(0, 1.51, 0.0052), dk_m)
	for i in 9:
		Mk.box(pv, Vector3(0.19, 0.0008, 0.0004), Vector3(0, 1.48 - i * 0.022, 0.0052), Mk.mat(Color("#b9c6d6"), 0.8))
	_log_l = _scr(lv, Vector3(-0.095, 1.502, 0.0056), 15, Color("#1f2a44"))
	_log_l.shaded = true
	_log_l.line_spacing = 3.0
	# 줄에 매단 볼펜
	Mk.tube(pv, [Vector3(0.11, 1.58, 0.006), Vector3(0.13, 1.45, 0.012), Vector3(0.14, 1.32, 0.012)], 0.0012, Mk.mat(Color("#2b2d31"), 0.6))
	Mk.cyl(pv, 0.004, 0.13, Vector3(0.14, 1.26, 0.012), Mk.mat(Color("#1f3b6e"), 0.4), Vector3.ZERO, -1.0, 8)
	_use("log", Vector3(0.26, 0.35, 0.06), pv, Vector3(0, 1.42, 0.03))


# --- 13. 전력 감시 장치 (칸막이 동쪽 면) -----------------------------------------------------------

func _pms() -> void:
	var pv := _pv(Vector3(5.2, 0, 0.6), 90.0)
	var lv := _twin(pv)
	Mk.box(pv, Vector3(0.54, 0.38, 0.04), Vector3(0, 1.5, 0.02), Mk.mat(Color("#18191c"), 0.4, 0.3))
	Mk.box(pv, Vector3(0.5, 0.32, 0.002), Vector3(0, 1.51, 0.041), Mk.mat(Color("#0b1622"), 0.15))
	# 1.26.2: 머리띠가 둘째 · 셋째 줄까지 덮고 글과 같은 깊이라 기록 첫 줄이 잘렸다 → 띠를 제목 줄만큼, 글은 띠 앞으로
	Mk.box(pv, Vector3(0.5, 0.024, 0.001), Vector3(0, 1.658, 0.0425), Mk.mat(Color("#1f3b6e"), 0.4))
	_t3(pv, "전력 감시 장치", Vector3(0, 1.335, 0.0405), 14, Color("#c9ccd2"), false)
	Mk.sph(pv, 0.004, Vector3(0.24, 1.335, 0.041), Mk.glow(Color("#39d353"), 2.0), Vector3(1, 1, 0.5), 8)
	Mk.tube(pv, [Vector3(0.2, 1.31, 0.02), Vector3(0.2, 0.9, 0.02), Vector3(0.2, 0.1, 0.02)], 0.01, Mk.mat(Color("#b9bcc0"), 0.5))
	_pms_t = _scr(lv, Vector3(-0.235, 1.664, 0.0438), 19, Color("#d5e6ff"))
	_pms_t.line_spacing = 2.0
	# 수전 화면의 아래쪽에 얇은 부하 그래프와 눈금이 보이도록 만든다.
	Mk.box(pv, Vector3(0.43, 0.002, 0.001), Vector3(0, 1.371, 0.0437), Mk.mat(Color("#294052"), 0.5))
	for i in 4:
		Mk.box(pv, Vector3(0.0015, 0.084, 0.001), Vector3(-0.18 + i * 0.12, 1.415, 0.0438), Mk.mat(Color("#203143"), 0.55))
	# 오늘 사용량 그래프 (두 번째 화면에서만)
	_bars = Node3D.new()
	_bars.position = Vector3(0, 0, 0.0425)
	lv.add_child(_bars)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bm := Mk.glow(Color("#3fa9ff"), 0.9)
	for i in 12:
		var h := rng.randf_range(0.025, 0.078) if i < 11 else 0.06
		var b := Mk.box(_bars, Vector3(0.026, h, 0.001), Vector3(-0.2 + i * 0.036, 1.375 + h / 2.0, 0), bm if i < 11 else Mk.glow(Color("#ffb020"), 1.0))
		if i == 11:
			_bar_now = b
	_bars.visible = false
	_use("pms", Vector3(0.54, 0.38, 0.06), pv, Vector3(0, 1.5, 0.05))


# --- 14. 서지 보호기 (칸막이 동쪽 면) ---------------------------------------------------------------

func _spd() -> void:
	var pv := _pv(Vector3(5.2, 0, 1.25), 90.0)
	Mk.box(pv, Vector3(0.3, 0.26, 0.11), Vector3(0, 1.55, 0.055), Mk.mat(Color("#d9d7ce"), 0.55, 0.1))
	_t3(pv, "서지 보호기 (SPD)", Vector3(0, 1.66, 0.1105), 16)
	Mk.box(pv, Vector3(0.24, 0.12, 0.003), Vector3(0, 1.56, 0.1115), dk_m)
	for i in 4:
		var x := -0.09 + i * 0.06
		Mk.box(pv, Vector3(0.05, 0.1, 0.03), Vector3(x, 1.56, 0.125), Mk.mat(Color("#f2f1ec"), 0.5))
		var m := Mk.mat(Color("#35d36a"), 0.5).duplicate() as StandardMaterial3D
		_spd_m.append(m)
		Mk.box(pv, Vector3(0.02, 0.012, 0.002), Vector3(x, 1.58, 0.141), m)
		_t3(pv, ["L1", "L2", "L3", "N"][i], Vector3(x, 1.54, 0.1405), 12)
	Mk.cyl(pv, 0.012, 0.01, Vector3(0.1, 1.455, 0.112), ylw_m, Vector3(90, 0, 0), -1.0, 14)
	_t3(pv, "시험", Vector3(0.04, 1.455, 0.1105), 12)
	Mk.tube(pv, [Vector3(-0.1, 1.42, 0.05), Vector3(-0.1, 0.8, 0.03), Vector3(-0.1, 0.05, 0.03)], 0.006, Mk.mat(Color("#4f9a3a"), 0.5))
	_use("spd", Vector3(0.3, 0.26, 0.14), pv, Vector3(0, 1.55, 0.08))


# --- 천장 케이블 선반 -----------------------------------------------------------------------------

func _trays() -> void:
	var galv := Mk.mat(Color("#a9adb1"), 0.38, 0.75)
	var cab := [Mk.mat(Color("#1b1c1f"), 0.6), Mk.mat(Color("#3a3d44"), 0.6), Mk.mat(Color("#1b1c1f"), 0.6)]
	# [시작, 끝]: 분전반 칸막이 옆 짧은 선반 → 북쪽 긴 선반 → 동쪽 랙 쪽 선반
	for seg in [[Vector3(4.9, 2.35, -0.35), Vector3(4.9, 2.35, -1.95)], [Vector3(4.75, 2.35, -1.8), Vector3(9.35, 2.35, -1.8)], [Vector3(9.2, 2.35, -1.65), Vector3(9.2, 2.35, 0.25)]]:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var along_x := absf(b.x - a.x) > absf(b.z - a.z)
		var ln := a.distance_to(b)
		var mid := (a + b) / 2.0
		for sd in [-1.0, 1.0]:
			var off := Vector3(0, 0, sd * 0.15) if along_x else Vector3(sd * 0.15, 0, 0)
			Mk.box(st, Vector3(ln, 0.06, 0.012) if along_x else Vector3(0.012, 0.06, ln), mid + off, galv)
		var n := int(ln / 0.3)
		for i in n + 1:
			var p := a.lerp(b, float(i) / maxf(1.0, float(n)))
			Mk.box(st, Vector3(0.02, 0.012, 0.3) if along_x else Vector3(0.3, 0.012, 0.02), p + Vector3(0, -0.024, 0), galv)
		for c in 3:
			var o := Vector3(0, -0.006, -0.08 + c * 0.08) if along_x else Vector3(-0.08 + c * 0.08, -0.006, 0)
			Mk.cyl(st, 0.016, ln, mid + o, cab[c], Vector3(0, 0, 90) if along_x else Vector3(90, 0, 0), -1.0, 10)
		var hn := int(ln / 1.2) + 1
		for i in hn + 1:
			var p := a.lerp(b, float(i) / float(hn))
			for sd in [-1.0, 1.0]:
				var off := Vector3(0, 0, sd * 0.17) if along_x else Vector3(sd * 0.17, 0, 0)
				Mk.cyl(st, 0.005, 0.28, p + off + Vector3(0, 0.12, 0), galv, Vector3.ZERO, -1.0, 6)
			Mk.box(st, Vector3(0.04, 0.02, 0.38) if along_x else Vector3(0.38, 0.02, 0.04), p + Vector3(0, -0.04, 0), galv)
	# 선반에서 배전반 · 랙 · 단자함으로 내려가는 선
	for x in [5.65, 5.75, 6.65]:
		Mk.tube(st, [Vector3(x, 2.33, -1.8), Vector3(x, 2.25, -1.85), Vector3(x, 2.14, -1.9)], 0.016, cab[0])
	Mk.tube(st, [Vector3(9.2, 2.33, -0.7), Vector3(9.25, 2.2, -0.65), Vector3(9.3, 2.02, -0.6)], 0.018, cab[1])
	Mk.tube(st, [Vector3(9.2, 2.33, 0.2), Vector3(9.35, 2.1, 0.3), Vector3(9.45, 1.81, 0.35)], 0.014, cab[0])


# --- 쓰기 -----------------------------------------------------------------------------------------

func fx_prompt(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := p[3] if p.size() > 3 else ""
	match act:
		"acb":
			return "ACB 차단하기 · 건물 전기를 끊어요" if acb else "ACB 투입하기 · 상용 전원 넣기"
		"ats":
			return "ATS 발전 전원으로 넘기기" if ats == 0 else "ATS 상용 전원으로 넘기기"
		"gen":
			return "비상 발전기 멈추기" if gen_run else "비상 발전기 시험 운전"
		"ups":
			return "UPS 배터리 시험 멈추기" if ups_test > 0.0 else "UPS 배터리 시험 (15초)"
		"kvm":
			return "콘솔 서랍 넣기" if kvm_open else "콘솔 서랍 꺼내기"
		"mdf":
			return "통신 단자함 닫기" if mdf_open else "통신 단자함 열기"
		"dh":
			return ("제습기 끄기 · 습도 %d%%" if dh_on else "제습기 켜기 · 습도 %d%%") % roundi(hum)
		"pump":
			return ("배수 펌프 멈추기 · 수위 %d%%" if pump_on else "배수 펌프 수동 운전 · 수위 %d%%") % roundi(level)
		"eld":
			return "누전 경보기 시험"
		"em":
			return "비상 조명 시험 (8초)"
		"dr":
			var k := int(arg)
			return ("공구함 %s 닫기" if bool(drawers[k]) else "공구함 %s 열기") % str(DRAWERS[k][0])
		"log":
			return "점검 일지에 서명하기"
		"spd":
			return "서지 보호기 시험"
		"pms":
			return "전력 감시 화면 넘기기 · 다음: %s" % PAGES[(pms_page + 1) % PAGES.size()]
	return ""


func fx_use(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := p[3] if p.size() > 3 else ""
	var s := ""
	match act:
		"acb":
			s = _acb_use()
		"ats":
			s = _ats_use()
		"gen":
			s = _gen_use()
		"ups":
			if not supplied:
				s = "정전이라 UPS가 이미 배터리로 버티고 있어요"
			elif ups_test > 0.0:
				ups_test = 0.0
				s = "UPS 배터리 시험을 멈췄어요"
			else:
				ups_test = 15.0
				Sfx.play("click", -10.0)
				_event("UPS 배터리 시험")
				s = "UPS 배터리 시험 · 15초 동안 배터리로 버텨요"
		"kvm":
			kvm_open = not kvm_open
			var tw := create_tween().set_parallel()
			tw.tween_property(_kvm, "position:z", 0.52 if kvm_open else 0.0, 0.45).set_trans(Tween.TRANS_CUBIC)
			tw.tween_property(_kvm_lid, "rotation_degrees:x", -92.0 if kvm_open else 0.0, 0.4).set_delay(0.3 if kvm_open else 0.0)
			Sfx.play("slide", -9.0, 0.9)
			s = "콘솔 서랍을 꺼냈어요 · 서버 상태가 보여요" if kvm_open else "콘솔 서랍을 넣었어요"
		"mdf":
			mdf_open = not mdf_open
			create_tween().tween_property(_mdf_door, "rotation_degrees:y", 100.0 if mdf_open else 0.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			Sfx.play("door", -6.0, 1.4)
			s = "통신 단자함을 열었어요 · 회선 셋과 광 모뎀이 정상이에요" if mdf_open else "통신 단자함을 닫았어요"
		"dh":
			if not supplied and not dh_on:
				s = "정전이라 제습기를 켤 수 없어요"
			else:
				dh_on = not dh_on
				Sfx.play("click", -10.0)
				create_tween().tween_property(_dh_flap, "rotation_degrees:x", -40.0 if dh_on else 0.0, 0.5)
				s = ("제습기를 켰어요 · 지금 습도 %d%%" if dh_on else "제습기를 껐어요 · 지금 습도 %d%%") % roundi(hum)
		"pump":
			if pump_on:
				pump_on = false
				s = "배수 펌프를 멈췄어요 · 수위 %d%%" % roundi(level)
			elif not supplied:
				s = "정전이라 펌프를 돌릴 수 없어요"
			elif level < 18.0:
				s = "집수정에 물이 거의 없어요 · 수위 %d%%" % roundi(level)
			else:
				pump_on = true
				_event("배수 펌프 수동 운전")
				s = "배수 펌프를 돌려요 · 낮은 수위에서 스스로 멈춰요"
				Sfx.play("click", -9.0, 0.8)
		"eld":
			if eld_t > 0.0:
				s = "시험 중이에요"
			else:
				eld_t = 3.0
				Sfx.play("click", -10.0)
				_event("누전 경보기 시험")
				s = "누전 경보기 시험 · 경보음과 빨간 등이 정상이에요"
		"em":
			if not supplied:
				s = "정전이라 비상 조명이 이미 켜져 있어요"
			else:
				em_test = 8.0
				Sfx.play("click", -10.0, 1.0)
				_event("비상 조명 시험")
				s = "비상 조명 시험 · 8초 동안 일반 등을 끄고 비상등만 켜요"
		"dr":
			var k := int(arg)
			drawers[k] = not bool(drawers[k])
			var d: Node3D = _drw[k]
			create_tween().tween_property(d, "position:z", 0.32 if bool(drawers[k]) else 0.0, 0.35).set_trans(Tween.TRANS_CUBIC)
			Sfx.play("slide", -10.0, 1.0)
			s = ("공구함 %s을 열었어요 · %s" % [DRAWERS[k][0], DRAWERS[k][1]]) if bool(drawers[k]) else "공구함 %s을 닫았어요" % str(DRAWERS[k][0])
		"log":
			var d := Time.get_datetime_dict_from_system()
			var ok := "이상 없음" if supplied and acb else "정전 대응"
			var line := "%02d/%02d %02d:%02d  %s" % [int(d.month), int(d.day), int(d.hour), int(d.minute), ok]
			log_lines.append(line)
			while log_lines.size() > 8:
				log_lines.pop_front()
			Sfx.play("rustle", -11.0)
			s = "점검 일지에 서명했어요 · %s" % line
		"spd":
			spd_t = 1.6
			Sfx.play("click", -10.0)
			_event("서지 보호기 시험")
			s = "서지 보호기 시험 · L1 L2 L3 N 모두 정상이에요"
		"pms":
			pms_page = (pms_page + 1) % PAGES.size()
			Sfx.play("tick", -6.0, 1.3)
			s = "전력 감시 화면 · %s" % PAGES[pms_page]
	_vis()
	_displays()
	return s


func _acb_use() -> String:
	if _acb_busy:
		return "ACB가 움직이는 중이에요"
	if acb:
		acb = false
		Sfx.play("clunk", -2.0, 0.8)
		_event("ACB 차단 · 상용 전원 끊김")
		_gen_lock = false
		_back_t = -1.0
		_cool_t = -1.0
		if gen_run:
			_gen_auto = true
		else:
			_lost_t = 3.0
		return "ACB를 차단했어요 · 건물 전기가 끊겨 비상등이 켜지고, 곧 발전기가 스스로 돌아요"
	# 투입: 스프링을 세 번 감고 넣는다
	_acb_busy = true
	var tw := create_tween()
	for i in 3:
		tw.tween_callback(func() -> void: Sfx.play("tick", -4.0, 0.7))
		tw.tween_property(_acb_h, "rotation_degrees:x", 35.0, 0.16)
		tw.tween_property(_acb_h, "rotation_degrees:x", 0.0, 0.16)
	tw.tween_callback(_acb_close)
	return "스프링을 감아 ACB를 투입해요"


func _acb_close() -> void:
	_acb_busy = false
	acb = true
	_lost_t = -1.0
	Sfx.play("clunk", 0.0, 1.0)
	_event("ACB 투입 · 상용 전원 들어옴")
	if ats == 1:
		_back_t = 3.0
	elif _gen_auto and gen_run:
		_cool_t = 8.0
	_vis()
	_displays()
	fl.eps.note.emit("ACB를 투입했어요 · 상용 전원이 들어와요" + (" (3초 뒤 ATS가 상용으로 넘겨요)" if ats == 1 else ""))


func _ats_use() -> String:
	if ats == 0:
		if not gen_run or gen_k < 0.95:
			return "발전기가 돌고 있지 않아 넘길 수 없어요 · 먼저 발전기를 시험 운전해 주세요"
		ats = 1
		_back_t = -1.0
		Sfx.play("clunk", -3.0, 1.1)
		_event("ATS 발전 전원으로 전환")
		return "ATS를 발전 전원으로 넘겼어요 · 건물이 발전기 전기로 움직여요"
	if not acb:
		return "상용 전원이 끊겨 있어 넘길 수 없어요 · ACB를 먼저 투입해 주세요"
	ats = 0
	_back_t = -1.0
	Sfx.play("clunk", -3.0, 1.1)
	_event("ATS 상용 전원으로 전환")
	if _gen_auto and gen_run:
		_cool_t = 8.0
	return "ATS를 상용 전원으로 넘겼어요"


func _gen_use() -> String:
	if gen_run:
		var s := "비상 발전기를 멈췄어요"
		if ats == 1 and acb:
			ats = 0
			s = "ATS를 상용으로 돌린 뒤 비상 발전기를 멈췄어요"
		elif ats == 1:
			_gen_lock = true
			s = "비상 발전기를 멈췄어요 · 상용 전원도 끊겨 있어 건물이 어두워져요"
		gen_run = false
		_gen_auto = false
		_cool_t = -1.0
		Sfx.play("click", -2.0, 0.8)
		_event("발전기 정지")
		return s
	if fuel <= 1.0:
		return "연료가 바닥나 시동을 걸 수 없어요"
	gen_run = true
	_gen_lock = false
	_gen_auto = not acb
	_lost_t = -1.0
	Sfx.play("clunk", -6.0, 0.6)
	_event("발전기 시동 (손으로)")
	return "비상 발전기 시동 · 회전이 오르고 있어요" + (" · 시험 운전이라 ATS는 상용 그대로예요" if acb else "")


func _event(s: String) -> void:
	var d := Time.get_datetime_dict_from_system()
	events.push_front("%02d:%02d  %s" % [int(d.hour), int(d.minute), s])
	while events.size() > 8:
		events.pop_back()


# --- 매 프레임 ------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if st == null:
		return
	_t += dt
	_blink -= dt
	if _blink <= 0.0:
		_blink = 0.08
		var lit := supplied or ups_batt > 1.0
		for m in _leds:
			(m as StandardMaterial3D).emission_enabled = lit and randf() < 0.72
		(_ont_l[2] as StandardMaterial3D).emission_enabled = lit and randf() < 0.6
	# 정전 → 발전기 자동 기동 → ATS 전환
	if _lost_t > 0.0:
		_lost_t -= dt
		if _lost_t <= 0.0 and not acb and not gen_run and not _gen_lock and fuel > 1.0:
			gen_run = true
			_gen_auto = true
			Sfx.play("clunk", -6.0, 0.6)
			_event("정전 감지 · 발전기 자동 기동")
			fl.eps.note.emit("정전 감지 · 비상 발전기가 스스로 시동을 걸었어요")
	gen_k = move_toward(gen_k, 1.0 if gen_run else 0.0, dt / (5.0 if gen_run else 7.0))
	if gen_run:
		gen_hours += dt / 3600.0
		fuel = maxf(0.0, fuel - dt * 0.002)
	if gen_run and gen_k >= 1.0 and not acb and ats == 0 and not _gen_lock:
		ats = 1
		Sfx.play("clunk", -3.0, 1.1)
		_event("ATS 발전 전원으로 자동 전환")
		fl.eps.note.emit("ATS가 발전 전원으로 넘겼어요 · 전기가 다시 들어와요")
	if _back_t > 0.0:
		_back_t -= dt
		if _back_t <= 0.0 and acb and ats == 1:
			ats = 0
			Sfx.play("clunk", -3.0, 1.1)
			_event("ATS 상용 전원으로 복귀")
			fl.eps.note.emit("상용 전원이 돌아와 ATS가 상용으로 넘겼어요")
			if _gen_auto:
				_cool_t = 8.0
	if _cool_t > 0.0:
		_cool_t -= dt
		if _cool_t <= 0.0 and gen_run and ats == 0:
			gen_run = false
			_gen_auto = false
			_event("발전기 냉각 운전 끝 · 정지")
			fl.eps.note.emit("비상 발전기가 냉각 운전을 마치고 멈췄어요")
	var sup := (ats == 0 and acb) or (ats == 1 and gen_run and gen_k >= 0.95)
	if sup != supplied:
		_set_supply(sup)
	if _s_eng != null:
		if gen_k > 0.01 and not _s_eng.playing:
			_s_eng.play()
		elif gen_k <= 0.01 and _s_eng.playing:
			_s_eng.stop()
		_s_eng.volume_db = linear_to_db(maxf(0.0005, gen_k)) - 9.0
		_s_eng.pitch_scale = 0.55 + 0.45 * gen_k
	# UPS
	var batt := ups_test > 0.0 or not supplied
	if ups_test > 0.0:
		ups_test -= dt
		if ups_test <= 0.0:
			fl.eps.note.emit("UPS 배터리 시험이 끝났어요 · 배터리 상태 좋음")
	ups_batt = maxf(3.0, ups_batt - dt * 0.35) if batt else minf(100.0, ups_batt + dt * 0.4)
	if batt != _s_ups.playing:
		if batt:
			_s_ups.play()
		else:
			_s_ups.stop()
	# 제습기
	if dh_on and not supplied:
		dh_on = false
		create_tween().tween_property(_dh_flap, "rotation_degrees:x", 0.0, 0.5)
	hum = maxf(42.0, hum - dt * 0.25) if dh_on else minf(62.0, hum + dt * 0.02)
	if dh_on != _s_dh.playing:
		if dh_on:
			_s_dh.play()
		else:
			_s_dh.stop()
	# 배수 펌프
	if pump_on and not supplied:
		pump_on = false
	if pump_on:
		level = maxf(12.0, level - dt * 4.5)
		if level <= 12.5:
			pump_on = false
			_event("배수 펌프 저수위 정지")
			fl.eps.note.emit("집수정이 비어 배수 펌프가 스스로 멈췄어요")
	else:
		level = minf(90.0, level + dt * 0.06)
		if level >= 85.0 and supplied:
			pump_on = true
			_event("배수 펌프 자동 운전")
	if pump_on != _s_pump.playing:
		if pump_on:
			_s_pump.play()
		else:
			_s_pump.stop()
	# 누전 경보기
	if eld_t > 0.0:
		eld_t -= dt
		_lamp(_eld_l[1], fmod(_t, 0.4) < 0.2)
		if not _s_eld.playing:
			_s_eld.play()
		if eld_t <= 0.0:
			_s_eld.stop()
			_lamp(_eld_l[1], false)
	# 비상 조명 시험
	if em_test > 0.0:
		em_test -= dt
		if em_test <= 0.0:
			_em_apply()
	if spd_t > 0.0:
		spd_t -= dt
		for i in _spd_m.size():
			var m: StandardMaterial3D = _spd_m[i]
			m.albedo_color = Color("#35d36a") if spd_t <= 0.0 or fmod(_t * 6.0 + i, 2.0) < 1.0 else Color("#e8e9ec")
	_disp -= dt
	if _disp <= 0.0:
		_disp = 0.25
		_vis()
		_displays()


func _set_supply(v: bool) -> void:
	supplied = v
	fl.eps.set_feed(v)
	_event("전원 들어옴" if v else "정전 · 비상등 켜짐")
	_em_apply()


func _em_apply() -> void:
	var em := em_test > 0.0 or not supplied
	if em_test <= 0.0:
		em_test = 0.0
	fl.lamp_power("eps", not em)
	for m in _em_heads:
		_lamp(m, em)
	for sp in _em_spots:
		(sp as SpotLight3D).visible = em
	_lamp(_em_led, not em)


# --- 보이는 것 맞추기 -------------------------------------------------------------------------------

func _vis() -> void:
	_lamp(_lamp_lv[0], acb)
	_lamp(_lamp_lv[1], not acb)
	_lamp(_lamp_lv[2], true)
	_flag_m.albedo_color = Color("#c8323d") if acb else Color("#2f9a55")
	_flag_l.text = "투입" if acb else "차단"
	_chg_m.albedo_color = Color("#f2c230") if acb or _acb_busy else Color("#e8e9ec")
	_chg_l.text = "충전" if acb or _acb_busy else "방전"
	var gen_v := gen_k >= 0.95
	_lamp(_ats_l[0], acb)
	_lamp(_ats_l[1], gen_v)
	_lamp(_ats_l[2], ats == 0 and acb)
	_lamp(_ats_l[3], ats == 1 and gen_v)
	_ats_blade.rotation_degrees.z = 37.0 if ats == 0 else -37.0
	_ats_knob.rotation_degrees.z = 40.0 if ats == 0 else -40.0
	_lamp(_gen_l[0], gen_run)
	_lamp(_gen_l[1], not gen_run)
	_lamp(_gen_l[2], fuel < 10.0)
	var batt := ups_test > 0.0 or not supplied
	_lamp(_ups_l[0], not batt)
	_lamp(_ups_l[1], batt)
	_lamp(_ups_l[2], false)
	_lamp(_ups_l[3], false)
	_lamp(_ont_l[0], true)
	_lamp(_ont_l[1], supplied or ups_batt > 1.0)
	_lamp(_dh_led, dh_on)
	_lamp(_pump_l[0], pump_on)
	_lamp(_pump_l[1], not pump_on)
	for i in _seg.size():
		_lamp(_seg[i], level >= 5.0 + i * 9.5)
	_lamp(_eld_l[0], supplied)
	if eld_t <= 0.0:
		_lamp(_eld_l[1], false)
	_bars.visible = pms_page in [0, 1]
	_em_apply()


func _amps() -> float:
	if not supplied:
		return 0.0
	return 12.0 + fl.eps._load() * 23.0 + sin(_t * 0.7) * 3.0 + (8.0 if pump_on else 0.0) + (3.0 if dh_on else 0.0)


func _displays() -> void:
	var a := _amps()
	var v := 380.0 + sin(_t * 0.31) * 1.6
	var kw := 1.732 * v * a * 0.94 / 1000.0
	var acb_a := a if acb and ats == 0 else 0.0
	var acb_v := v if acb else 0.0
	(_needles[0] as Node3D).rotation_degrees.z = lerpf(50.0, -50.0, clampf(acb_v / 500.0, 0.0, 1.0))
	(_needles[1] as Node3D).rotation_degrees.z = lerpf(50.0, -50.0, clampf(acb_a / 400.0, 0.0, 1.0))
	(_needles[2] as Node3D).rotation_degrees.z = lerpf(50.0, -50.0, clampf((kw if acb and ats == 0 else 0.0) / 250.0, 0.0, 1.0))
	_dpm.text = "R-S %5.1f V" % acb_v if fmod(_t, 6.0) < 3.0 else "R %5.1f A" % acb_a
	var gv := gen_k * 380.0 if gen_k < 0.95 else 380.0 + sin(_t * 0.9) * 2.0
	if ats == 0:
		_ats_lcd.text = "상용 %3d V" % roundi(acb_v) if acb else "상용 무전압"
	else:
		_ats_lcd.text = "발전 %3d V %4.1f Hz" % [roundi(gv), gen_k * 60.0]
	var state := "정지"
	if gen_run:
		state = "기동 중" if gen_k < 0.95 else ("냉각 운전" if _cool_t > 0.0 else "운전")
	elif gen_k > 0.01:
		state = "멈추는 중"
	_gen_scr.text = "발전기  %s\n회전    %4d rpm\n주파수  %4.1f Hz\n전압    %3d V\n냉각수  %2d 도\n연료    %d %%\n부하    %d kW" % [state, roundi(gen_k * 1800.0), gen_k * 60.0, roundi(gv if gen_k > 0.01 else 0.0), roundi(31.0 + gen_k * 46.0), roundi(fuel), roundi(kw if ats == 1 else 0.0)]
	_gen_needle.rotation_degrees.z = 125.0 - gen_k * 1800.0 / 2000.0 * 250.0
	_gen_hr.text = "%07.1f h" % gen_hours
	var batt := ups_test > 0.0 or not supplied
	if batt:
		_ups_lcd.text = "배터리 운전\n입력   0V  출력 220V\n남은 시간 %d분  %d%%" % [roundi(ups_batt * 0.4), roundi(ups_batt)]
	else:
		_ups_lcd.text = "상용 운전\n입력 220V  출력 220V\n부하 34%%  배터리 %d%%" % roundi(ups_batt)
	_dh_lcd.text = "습도 %d%%" % roundi(hum) if supplied or dh_on else ""
	_pump_lcd.text = "수위 %d%%" % roundi(level)
	_eld_lcd.text = ("%5.1f mA" % (200.0 if eld_t > 0.0 else 1.6 + sin(_t * 0.4) * 0.3)) if supplied else ""
	var lines := ""
	for l in log_lines:
		lines += str(l) + "\n"
	_log_l.text = lines
	var kwh: float = fl.eps.kwh
	_bar_now.scale.y = clampf(0.6 + (kwh - _kwh0) * 0.5, 0.3, 1.4)
	var src := "상용" if ats == 0 and acb else ("발전기" if ats == 1 else "정전")
	match pms_page:
		0:
			_pms_t.text = "수전 · %s\n전압  %4.0f V\n전류  %4.0f A\n전력  %5.1f kW\n역률  0.94 · %4.1f Hz\nUPS · 배터리 %d%%" % [src, v if supplied else 0.0, a, kw, 60.0 if supplied else 0.0, roundi(ups_batt)]
		1:
			_pms_t.text = "오늘 사용량                %7.1f kWh\n\n\n\n\n\n\n\n                최근 12시간 (주황: 지금)" % (kwh - _kwh0 + 812.4)
		2:
			var cs := "회로 상태 (분전반)\n\n"
			var e: EpsRoom = fl.eps
			for k in range(1, EpsRoom.CIRCUITS.size()):
				cs += "%2d %-14s %s\n" % [k, EpsRoom.CIRCUITS[k], "켜짐" if e.powered(k) else "꺼짐"]
			_pms_t.text = cs
		3:
			var es := "기록\n\n"
			for l in events:
				es += str(l) + "\n"
			_pms_t.text = es


# --- 소리 (EpsRoom._wav로 고리 소리를 만든다) ---------------------------------------------------

## 벽 너머 디젤 발전기: 낮은 폭발음 (초당 45번)과 배기 잡음
static func _engine_wav() -> AudioStreamWAV:
	var rate := 22050
	var n := rate * 2
	var a := PackedFloat32Array()
	a.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var lp := 0.0
	for i in n:
		var tt := float(i) / rate
		var ph := fmod(tt * 45.0, 1.0)
		var pulse := exp(-ph * 9.0)
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.08
		a[i] = 0.42 * pulse * sin(TAU * 90.0 * tt) + 0.22 * sin(TAU * 45.0 * tt) + 0.5 * lp * (0.6 + pulse)
	return EpsRoom._wav(a, rate)


## 펌프 모터의 웅 소리와 물 흐르는 소리
static func _hum_wav() -> AudioStreamWAV:
	var rate := 22050
	var n := rate
	var a := PackedFloat32Array()
	a.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var lp := 0.0
	for i in n:
		var tt := float(i) / rate
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.2
		a[i] = 0.25 * sin(TAU * 120.0 * tt) + 0.12 * sin(TAU * 240.0 * tt) + 0.06 * sin(TAU * 360.0 * tt) + 0.55 * lp
	return EpsRoom._wav(a, rate)


## 제습기 바람 소리 (낮은 잡음에 압축기 웅 소리)
static func _fan_wav() -> AudioStreamWAV:
	var rate := 22050
	var n := rate
	var a := PackedFloat32Array()
	a.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var tt := float(i) / rate
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.12
		lp2 += (lp - lp2) * 0.3
		a[i] = 0.9 * lp2 + 0.08 * sin(TAU * 100.0 * tt)
	return EpsRoom._wav(a, rate)


## 삑 소리: 한 바퀴 (period초)에 앞쪽 on초만 운다
static func _beep_wav(f: float, on: float, period: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * period)
	var a := PackedFloat32Array()
	a.resize(n)
	var m := int(rate * on)
	for i in n:
		if i < m:
			var env := minf(1.0, minf(i, m - i) / 200.0)
			a[i] = 0.5 * env * signf(sin(TAU * f * float(i) / rate)) * 0.6
	return EpsRoom._wav(a, rate)
