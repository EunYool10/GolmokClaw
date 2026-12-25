extends Node3D
## 1.26.1: 3층 상황실 가구 상호작용. 좌표는 상황실 기준 (이 노드가 ControlRoom.O3에 있다).
## 낮은 장 셋 (오른쪽 벽 · 앞 벽 · 왼쪽 벽 프린터 밑) 은 속이 빈 몸과 여닫는 문, 안에 든 것까지 여기서 만든다.
## 서류철 선반 줄마다 꺼내 보는 서류철, 교대 메모 판 확인 표시, 근무 일지 서명지, 상황 테이블 점검표 서명,
## 구급함, 탁상 달력, 서류함, 업무 책상 셋 밑의 서랍장 (서랍 셋), 화분 물 주기, 스탠드 에어컨, 프린터 인쇄.
## 쓰는 곳의 이름은 "fx:f3:<할 일>:<대상>" (Floors.fx → fx_prompt · fx_use).

const O3 := Vector3(80, 0, 0)
const FRONT := 7.0
const BINDERS := [["교대 일지", "12월 · 주간 1조, 야간 2조 · 무전기 여섯 대 충전 확인"], ["시설 점검 기록", "소화기 압력 정상 · 비상등 시험 통과 · 다음 점검은 다음 달 첫째 주"],
	["비상 연락망", "상황실 → 실장 → 운영진 순서 · 화재는 방재 자리에서 바로 방송"], ["카메라 설치 도면", "층마다 카메라 자리와 보는 쪽 · 회의실 카메라는 3.5층 도면에"]]
const MEMO_N := 4
const DESK_X := [-1.15, 0.85, 2.85]
const DRAWERS := [["맨 위 서랍", "볼펜, 붙임 쪽지, 스테이플러"], ["가운데 서랍", "수첩, 충전 줄, 무전기 여분 배터리"], ["맨 아래 서랍", "걸어 둔 서류철 (근무표 · 점검표)"]]

var fl: Floors
var cr  # control.gd

var doors := {}       # id -> {pv, ang, open, what}
var drawers := {}     # id -> {n, z0, open, what}
var binder_out: Array = [false, false, false, false]
var _binder_n: Array = []
var memo := 0
var _memo_v: Array = []
var duty: Array = []
var _duty_l: Label3D
var chk: Array = []
var _chk_l: Label3D
var cal_m := 0
var _cal_l: Label3D
var _cal_pg: Node3D
var _tray: Node3D
var tray_out := false
var _print: Node3D
var printed := false
var _print_busy := false
var water := 0

# --- 재질
var grey := Mk.mat(Color("#c3c7cc"), 0.6, 0.1)
var door_m := Mk.mat(Color("#b3b8bd"), 0.5, 0.15)
var inner := Mk.mat(Color("#d9dcdf"), 0.7)
var alu := Mk.mat(Color("#8d9196"), 0.35, 0.6)
var blk := Mk.mat(Color("#16171a"), 0.45, 0.2)
var paper := Mk.mat(Color("#f6f4ee"), 0.9)
var card := Mk.mat(Color("#b98d5a"), 0.85)
var red := Mk.mat(Color("#c8323d"), 0.5)


func build() -> void:
	fl.fx["f3"] = self
	# 오른쪽 벽 낮은 장 (무전기 충전대 밑): 문 셋
	var rc := _node(Vector3(3.77, 0, 5.65), -90.0)
	_cabinet(rc, "rc", 1.4, 0.76, 0.44, 0.465, 3, "v", [["여분 건전지 상자와 충전기", ["box", "box2", "batt"]], ["손전등과 반사 조끼", ["torch", "vest", "vest"]], ["감은 전선과 공구 상자", ["coil", "tool", "box"]]])
	_aid(rc)
	# 앞 벽 화면 밑 낮은 장: 문 일곱
	var fc := _node(Vector3(1.2, 0, FRONT - 0.23), 180.0)
	_cabinet(fc, "fc", 3.4, 0.74, 0.44, 0.49, 7, "h", [["복사 용지 묶음", ["ream", "ream", "ream"]], ["지난 근무 일지", ["file", "file", "file"]],
		["토너와 프린터 부품", ["toner", "toner", "box"]], ["비상 담요와 생수", ["blanket", "water", "water"]], ["여분 키보드와 마우스", ["box", "coil", "kbd"]],
		["바닥 표시 테이프와 견출지", ["tape", "box2", "file"]], ["교체용 형광 조끼", ["vest", "vest", "box"]]])
	_calendar(fc)
	_trays()
	# 왼쪽 벽 프린터 밑 낮은 장: 양쪽으로 여는 문 둘
	var mc := _node(Vector3(-3.74, 0, 0.2), 90.0)
	_cabinet(mc, "mc", 0.84, 0.73, 0.5, 0.42, 2, "d", [["복사 용지와 토너", ["ream", "toner", "ream"]], ["무전기 충전 줄과 여분 배터리", ["batt", "coil", "box2"]]])
	_printer()
	_binders()
	_memo()
	_duty()
	_clipboard()
	for i in DESK_X.size():
		_pedestal(i)
	fl._usable("fx:f3:plant", Vector3(0.5, 1.0, 0.5), O3 + Vector3(3.62, 0.5, 6.62))
	fl._usable("fx:f3:stand", Vector3(0.36, 1.0, 0.06), O3 + Vector3(3.66, 1.2, -1.27), -90.0)


# --- 돕는 것 ------------------------------------------------------------------------------------------

func _node(at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	add_child(n)
	return n


func _use(id: String, size: Vector3, n: Node3D, lp: Vector3) -> void:
	fl._usable("fx:f3:" + id, size, O3 + n.transform * lp, n.rotation_degrees.y)


func _hand(p: Node3D, s: String, at: Vector3, px: int, c: Color) -> Label3D:
	return fl._text(p, s, at, px, c, Mk.font_hand, 0.0011, 0.0, true)


# --- 낮은 장: 속이 빈 몸 (옆판 · 뒤판 · 바닥 · 받침 · 가운데 선반 · 칸막이), 앞에 덮는 문, 안의 물건 ---------------------
## n: 앞이 +z인 노드 (바닥 가운데). pitch: 문 하나 몫, k: 문 수, hd: 손잡이 (v 세로 · h 가로 위 · d 가운데로 마주 보는 양문)

func _cabinet(n: Node3D, id: String, w: float, h: float, d: float, pitch: float, k: int, hd: String, bays: Array) -> void:
	var t := 0.018
	var z0 := -d / 2.0
	var z1 := d / 2.0
	var st := Node3D.new()
	n.add_child(st)
	for sx: float in [-1.0, 1.0]:
		Mk.box(st, Vector3(t, h, d), Vector3(sx * (w / 2.0 - t / 2.0), h / 2.0, 0), grey)
	Mk.box(st, Vector3(w - 2.0 * t, h - 0.06, 0.01), Vector3(0, 0.06 + (h - 0.06) / 2.0, z0 + 0.005), inner)
	Mk.box(st, Vector3(w - 2.0 * t, t, d - 0.01), Vector3(0, 0.06 + t / 2.0, 0.005), inner)
	Mk.box(st, Vector3(w - 2.0 * t, t, d), Vector3(0, h - t / 2.0, 0), grey)
	Mk.box(st, Vector3(w - 2.0 * t, 0.06, 0.016), Vector3(0, 0.03, z1 - 0.04), Mk.mat(Color("#3a3d42"), 0.6))
	var sy := 0.06 + (h - 0.06) * 0.52
	Mk.box(st, Vector3(w - 2.0 * t - 0.004, 0.016, d - 0.04), Vector3(0, sy, -0.01), inner)
	# 칸막이: 문 사이마다 (양문은 없음)
	if hd != "d":
		for i in range(1, k):
			var xb := -k * pitch / 2.0 + i * pitch
			Mk.box(st, Vector3(t, h - 0.06 - 2.0 * t, d - 0.01), Vector3(xb, 0.06 + (h - 0.06) / 2.0, 0.005), inner)
	# 안의 물건: 칸마다 바닥과 선반 위
	var nb := bays.size()
	for i in nb:
		var bw := w / nb if hd == "d" else pitch
		var xc := -w / 2.0 + bw * (i + 0.5) if hd == "d" else -k * pitch / 2.0 + pitch * (i + 0.5)
		var items: Array = bays[i][1]
		for j in items.size():
			var lv := 0.06 + t if j < 2 else sy + 0.008
			var xo := (-0.25 + j * 0.5) * bw if j < 2 else 0.0
			_item(st, str(items[j]), Vector3(xc + xo, lv, -0.02), bw)
	Mk.merge(st)
	# 문: 조금씩 틈을 두고 앞에 덮는다
	for i in k:
		var xc := -k * pitch / 2.0 + pitch * (i + 0.5)
		var dw := pitch - 0.006
		var left := hd != "d" or i == 0
		if hd == "d":
			left = i == 0
		var hx := xc - dw / 2.0 if left else xc + dw / 2.0
		var pv := Node3D.new()
		pv.position = Vector3(hx, 0, z1)
		n.add_child(pv)
		var sgn := 1.0 if left else -1.0
		var dh := h - 0.08
		Mk.box(pv, Vector3(dw, dh, t), Vector3(sgn * dw / 2.0, 0.065 + dh / 2.0, t / 2.0), door_m)
		match hd:
			"v", "d":
				Mk.box(pv, Vector3(0.012, 0.12, 0.014), Vector3(sgn * (dw - 0.04), 0.065 + dh * 0.62, t + 0.009), alu)
			"h":
				Mk.box(pv, Vector3(0.12, 0.014, 0.014), Vector3(sgn * dw / 2.0, 0.065 + dh - 0.05, t + 0.009), alu)
		var did := "%s:%d" % [id, i]
		var what: String = bays[mini(i, nb - 1) if hd != "d" else i][0]
		doors[did] = {"pv": pv, "ang": -100.0 * sgn, "open": false, "what": what}
		_use("door:" + did, Vector3(dw, dh, 0.05), n, Vector3(xc, 0.065 + dh / 2.0, z1 + 0.03))


## 장 안에 두는 것 하나 (at: 바닥 가운데, bw: 칸 폭)
func _item(p: Node3D, kind: String, at: Vector3, bw: float) -> void:
	var s := minf(bw, 0.5)
	match kind:
		"box":
			Mk.box(p, Vector3(s * 0.4, 0.16, 0.26), at + Vector3(0, 0.08, 0), card)
			Mk.box(p, Vector3(s * 0.4 + 0.002, 0.03, 0.262), at + Vector3(0, 0.12, 0), Mk.mat(Color("#d9c08f"), 0.8))
		"box2":
			Mk.box(p, Vector3(s * 0.32, 0.1, 0.2), at + Vector3(0, 0.05, 0), Mk.mat(Color("#e8e4d8"), 0.7))
			Mk.box(p, Vector3(s * 0.2, 0.03, 0.002), at + Vector3(0, 0.06, 0.101), red)
		"batt":
			for i in 6:
				Mk.cyl(p, 0.007, 0.05, at + Vector3(-0.04 + i * 0.016, 0.025, 0.04), Mk.mat(Color("#2b2d31") if i % 2 == 0 else Color("#c79b3c"), 0.4, 0.3), Vector3.ZERO, -1.0, 8)
		"torch":
			for i in 2:
				Mk.cyl(p, 0.018, 0.2, at + Vector3(-0.03 + i * 0.06, 0.018 + i * 0.0, 0.0), blk, Vector3(90, 0, 0), -1.0, 12)
		"vest":
			Mk.soft(p, Vector3(s * 0.38, 0.05, 0.24), at + Vector3(0, 0.025, 0), Mk.fabric(Color("#d6e832")), 0.015)
			Mk.box(p, Vector3(s * 0.38, 0.004, 0.03), at + Vector3(0, 0.051, 0.04), Mk.mat(Color("#c9ccce"), 0.3, 0.6))
		"coil":
			Mk.cyl(p, 0.07, 0.05, at + Vector3(0, 0.025, 0), Mk.mat(Color("#2a2c30"), 0.7), Vector3.ZERO, 0.07, 18)
			Mk.cyl(p, 0.035, 0.052, at + Vector3(0, 0.025, 0), inner, Vector3.ZERO, -1.0, 14)
		"tool":
			Mk.box(p, Vector3(s * 0.42, 0.12, 0.2), at + Vector3(0, 0.06, 0), red)
			Mk.box(p, Vector3(0.1, 0.014, 0.02), at + Vector3(0, 0.13, 0), blk)
		"ream":
			for i in 3:
				Mk.box(p, Vector3(s * 0.4, 0.05, 0.21), at + Vector3(0, 0.025 + i * 0.05, 0), Mk.mat([Color("#f3f1ea"), Color("#e7eef6"), Color("#f3f1ea")][i], 0.8))
				Mk.box(p, Vector3(0.08, 0.05, 0.002), at + Vector3(0, 0.025 + i * 0.05, 0.106), Mk.mat(Color("#2d5d8a"), 0.6))
		"file":
			for i in 3:
				Mk.box(p, Vector3(0.05, 0.28, 0.24), at + Vector3(-0.052 + i * 0.052, 0.14, 0), Mk.mat([Color("#2d5d8a"), Color("#8a3a3a"), Color("#3f6b4a")][i], 0.6))
		"toner":
			Mk.box(p, Vector3(s * 0.4, 0.09, 0.12), at + Vector3(0, 0.045, 0), Mk.mat(Color("#e8e4d8"), 0.6))
			Mk.box(p, Vector3(0.12, 0.03, 0.002), at + Vector3(0, 0.05, 0.061), blk)
		"blanket":
			for i in 3:
				Mk.soft(p, Vector3(s * 0.4, 0.06, 0.24), at + Vector3(0, 0.03 + i * 0.06, 0), Mk.fabric([Color("#7a8a9a"), Color("#a35d4a"), Color("#7a8a9a")][i]), 0.02)
		"water":
			for i in 3:
				Mk.cyl(p, 0.032, 0.21, at + Vector3(-0.07 + i * 0.07, 0.105, 0), Mk.glass(Color(0.8, 0.9, 1.0, 0.5)), Vector3.ZERO, -1.0, 14)
				Mk.cyl(p, 0.014, 0.02, at + Vector3(-0.07 + i * 0.07, 0.22, 0), Mk.mat(Color("#2a6fd6"), 0.5), Vector3.ZERO, -1.0, 10)
		"kbd":
			Mk.box(p, Vector3(s * 0.9, 0.025, 0.13), at + Vector3(0, 0.013, 0), blk)
		"tape":
			for i in 3:
				Mk.cyl(p, 0.035, 0.024, at + Vector3(-0.07 + i * 0.07, 0.012, 0.02), Mk.mat([Color("#f2c14e"), Color("#4c9be8"), Color("#e85d9a")][i], 0.55), Vector3.ZERO, 0.035, 18)


# --- 구급함 (오른쪽 장 위): 앞문이 왼쪽 경첩으로 열리고 안에 칸 셋 -------------------------------------------

func _aid(rc: Node3D) -> void:
	var c := Vector3(0.46, 0.79, 0.0)
	var wm := Mk.mat(Color("#eeece6"), 0.55)
	var st := Node3D.new()
	rc.add_child(st)
	Mk.box(st, Vector3(0.24, 0.3, 0.012), c + Vector3(0, 0.15, -0.094), wm)
	for sx: float in [-1.0, 1.0]:
		Mk.box(st, Vector3(0.012, 0.3, 0.2), c + Vector3(sx * 0.114, 0.15, 0), wm)
	for y: float in [0.006, 0.294]:
		Mk.box(st, Vector3(0.216, 0.012, 0.2), c + Vector3(0, y, 0), wm)
	Mk.box(st, Vector3(0.216, 0.008, 0.17), c + Vector3(0, 0.15, -0.01), wm)
	# 안: 반창고 상자, 소독약 병, 붕대, 체온계, 일회용 장갑
	Mk.box(st, Vector3(0.08, 0.05, 0.06), c + Vector3(-0.05, 0.037, -0.02), Mk.mat(Color("#f2c14e"), 0.6))
	Mk.cyl(st, 0.018, 0.08, c + Vector3(0.05, 0.052, -0.02), Mk.mat(Color("#8a3a2a"), 0.4), Vector3.ZERO, -1.0, 12)
	Mk.cyl(st, 0.01, 0.014, c + Vector3(0.05, 0.099, -0.02), Mk.mat(Color("#f3f3f0"), 0.4), Vector3.ZERO, -1.0, 10)
	Mk.cyl(st, 0.025, 0.06, c + Vector3(-0.05, 0.185, -0.02), Mk.mat(Color("#f6f4ee"), 0.9), Vector3(0, 0, 90), -1.0, 14)
	Mk.box(st, Vector3(0.012, 0.11, 0.02), c + Vector3(0.04, 0.21, -0.02), Mk.mat(Color("#4c9be8"), 0.4), Vector3(0, 0, 12))
	Mk.box(st, Vector3(0.07, 0.03, 0.08), c + Vector3(0.07, 0.172, -0.02), Mk.mat(Color("#7fb4e0"), 0.6))
	Mk.merge(st)
	var pv := Node3D.new()
	pv.position = c + Vector3(-0.12, 0, 0.1)
	rc.add_child(pv)
	Mk.box(pv, Vector3(0.24, 0.3, 0.012), Vector3(0.12, 0.15, 0.006), wm)
	Mk.box(pv, Vector3(0.2, 0.06, 0.004), Vector3(0.12, 0.21, 0.014), red)
	Mk.label(pv, "구급함", Vector3(0.12, 0.21, 0.0165), 40, Color.WHITE, Mk.font_b, 0.0007)
	Mk.box(pv, Vector3(0.05, 0.014, 0.004), Vector3(0.12, 0.13, 0.014), red)
	Mk.box(pv, Vector3(0.014, 0.05, 0.004), Vector3(0.12, 0.13, 0.014), red)
	Mk.box(pv, Vector3(0.012, 0.05, 0.012), Vector3(0.215, 0.12, 0.018), alu)
	doors["aid"] = {"pv": pv, "ang": -105.0, "open": false, "what": "반창고, 소독약, 붕대, 체온계, 일회용 장갑"}
	_use("door:aid", Vector3(0.26, 0.32, 0.06), rc, c + Vector3(0, 0.15, 0.13))


# --- 탁상 달력 (앞 장 위): 세운 판에 이달과 오늘, 넘기면 다음 달 ------------------------------------------------

func _calendar(fc: Node3D) -> void:
	# 앞 장 노드는 yaw 180 (앞이 방 쪽). 달력은 장 위 오른쪽 끝 (방에서 보아 오른쪽)
	var k := Node3D.new()
	k.position = Vector3(-1.4, 0.77, 0.06)
	fc.add_child(k)
	var bm := Mk.mat(Color("#2b2d31"), 0.5)
	Mk.box(k, Vector3(0.2, 0.004, 0.1), Vector3(0, 0.002, 0), bm)
	var fr := Node3D.new()
	fr.position = Vector3(0, 0.004, 0.0)
	fr.rotation_degrees.x = -14.0
	k.add_child(fr)
	Mk.box(fr, Vector3(0.2, 0.15, 0.004), Vector3(0, 0.075, 0.0), bm)
	for i in 5:
		Mk.cyl(fr, 0.004, 0.012, Vector3(-0.08 + i * 0.04, 0.152, 0.004), alu, Vector3(0, 0, 90), -1.0, 8)
	Mk.box(fr, Vector3(0.18, 0.13, 0.002), Vector3(0, 0.071, 0.003), paper)
	Mk.box(fr, Vector3(0.18, 0.024, 0.0005), Vector3(0, 0.124, 0.0043), red)
	_cal_l = fl._text(fr, "", Vector3(0, 0.07, 0.0046), 40, Color("#2b2723"), Mk.font_b, 0.0006, 0.0, true)
	_cal_pg = Node3D.new()
	_cal_pg.position = Vector3(0, 0.15, 0.005)
	fr.add_child(_cal_pg)
	Mk.box(_cal_pg, Vector3(0.18, 0.13, 0.001), Vector3(0, -0.065, 0), paper)
	_cal_pg.visible = false
	_cal_show()
	_use("cal", Vector3(0.22, 0.18, 0.14), fc, k.position + Vector3(0, 0.08, 0))


func _cal_show() -> void:
	var t := Time.get_datetime_dict_from_system()
	var m := (int(t.month) - 1 + cal_m) % 12 + 1
	var y := int(t.year) + int((int(t.month) - 1 + cal_m) / 12.0)
	if cal_m == 0:
		_cal_l.text = "%d월\n%d" % [m, int(t.day)]
		_cal_l.font_size = 40
	else:
		_cal_l.text = "%d년\n%d월" % [y, m]
		_cal_l.font_size = 34


# --- 서류함 (앞 장 위, 세 칸): 맨 위 서류를 앞으로 빼 본다 --------------------------------------------------

func _trays() -> void:
	_tray = Node3D.new()
	_tray.position = Vector3(1.9, 0.952, FRONT - 0.23)
	add_child(_tray)
	Mk.box(_tray, Vector3(0.28, 0.002, 0.2), Vector3(0, 0.001, 0), paper)
	for i in 6:
		Mk.box(_tray, Vector3(0.2, 0.0005, 0.004), Vector3(0, 0.0022, -0.07 + i * 0.024), Mk.mat(Color("#8a8f96"), 0.6))
	fl._usable("fx:f3:tray", Vector3(0.36, 0.24, 0.3), O3 + Vector3(1.9, 0.88, FRONT - 0.23))


# --- 프린터 (왼쪽 장 위): 누르면 앞으로 종이가 나온다 ----------------------------------------------------------

func _printer() -> void:
	# 프린터 노드: 상황실 (-3.72, 0.755, 0.0), yaw 90 (앞이 +x)
	var pn := _node(Vector3(-3.72, 0.755, 0.0), 90.0)
	_print = Node3D.new()
	_print.position = Vector3(0, 0.07, -0.05)
	pn.add_child(_print)
	Mk.box(_print, Vector3(0.21, 0.002, 0.29), Vector3.ZERO, paper)
	for i in 7:
		Mk.box(_print, Vector3(0.16, 0.0005, 0.005), Vector3(0, 0.0012, -0.11 + i * 0.03), Mk.mat(Color("#5a6068"), 0.6))
	_print.visible = false
	_use("print", Vector3(0.44, 0.3, 0.4), pn, Vector3(0, 0.13, 0.0))


# --- 서류철 선반: 줄마다 맨 왼쪽 철을 꺼낸다 --------------------------------------------------------------

func _binders() -> void:
	var sh := _node(Vector3(-2.1, 0, 6.0), 90.0)
	for r in cr.binders.size():
		var b: Array = cr.binders[r]
		var at: Vector3 = b[0]
		var sz: Vector2 = b[1]
		var n := Node3D.new()
		n.position = at
		sh.add_child(n)
		Mk.box(n, Vector3(sz.x, sz.y, 0.28), Vector3(0, sz.y / 2.0, 0), Mk.mat(b[2], 0.6))
		Mk.box(n, Vector3(sz.x * 0.55, 0.09, 0.004), Vector3(0, sz.y * 0.62, 0.142), paper)
		Mk.box(n, Vector3(0.016, 0.05, 0.004), Vector3(0, sz.y * 0.25, 0.142), Mk.mat(Color("#d9dcdf"), 0.4, 0.5))
		_binder_n.append(n)
		_use("binder:%d" % r, Vector3(1.16, 0.33, 0.06), sh, Vector3(0, at.y + 0.16, 0.2))


# --- 교대 메모 판: 줄마다 확인 표시 (빨간 V) --------------------------------------------------------------

func _memo() -> void:
	var wb := Vector3(-2.288, 1.55, 4.45)
	for i in MEMO_N:
		var v := Node3D.new()
		v.position = wb + Vector3(0.012, -0.08 + (1.5 - i) * 0.066 - 0.008, 0.44)
		v.rotation_degrees.y = 90.0
		add_child(v)
		var rm := Mk.mat(Color("#c8323d"), 0.5)
		Mk.box(v, Vector3(0.006, 0.022, 0.002), Vector3(-0.009, -0.004, 0), rm, Vector3(0, 0, 40))
		Mk.box(v, Vector3(0.006, 0.042, 0.002), Vector3(0.008, 0.006, 0), rm, Vector3(0, 0, -28))
		v.visible = false
		_memo_v.append(v)
	fl._usable("fx:f3:memo", Vector3(0.06, 0.9, 1.3), O3 + wb + Vector3(0.04, 0, 0))


# --- 근무 일지 판 옆 서명지: 서명하면 시각과 이름 줄이 하나씩 ---------------------------------------------------

func _duty() -> void:
	var at := Vector3(-3.972, 1.48, 0.9)
	Mk.box(self, Vector3(0.002, 0.34, 0.22), at, paper)
	Mk.box(self, Vector3(0.006, 0.02, 0.06), at + Vector3(0.002, 0.17, 0), Mk.mat(Color("#2b2d31"), 0.4))
	fl._text(self, "출근 서명", at + Vector3(0.002, 0.14, 0), 36, Color("#2b2723"), Mk.font_b, 0.0006, 90.0, true)
	for i in 6:
		Mk.box(self, Vector3(0.0005, 0.001, 0.18), at + Vector3(0.0015, 0.1 - i * 0.04, 0), Mk.mat(Color("#9aa1a8"), 0.6))
	_duty_l = _hand(self, "", at + Vector3(0.002, 0.103, 0.09), 30, Color("#1d2a6b"))
	_duty_l.rotation_degrees.y = 90.0
	_duty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_duty_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_duty_l.line_spacing = 10.0
	fl._usable("fx:f3:duty", Vector3(0.24, 0.36, 0.05), O3 + at + Vector3(0.03, 0, 0), 90.0)


# --- 상황 테이블 점검표: 확인할 때마다 시각 줄이 붙는다 -----------------------------------------------------------

func _clipboard() -> void:
	var at := Vector3(0.35 + 0.62, 0.9732, 2.45 + 0.245)
	_chk_l = _hand(self, "", at + Vector3(-0.085, 0, -0.07), 28, Color("#1d2a6b"))
	_chk_l.rotation_degrees = Vector3(-90, -8, 0)
	_chk_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_chk_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	fl._usable("fx:f3:chk", Vector3(0.26, 0.1, 0.33), O3 + at + Vector3(0, 0.03, 0), -8.0)
	_chk_show()


func _chk_show() -> void:
	var s := "점검표\n"
	for c: String in chk:
		s += c + "\n"
	_chk_l.text = s


# --- 업무 책상 밑 서랍장 (바퀴 달린 셋 서랍), 앞이 +z (앉는 쪽) ----------------------------------------------------

func _pedestal(i: int) -> void:
	var n := _node(Vector3(DESK_X[i] + 0.33, 0, 4.3 - 0.02), 0.0)
	var st := Node3D.new()
	n.add_child(st)
	var w := 0.4
	var d := 0.46
	var y0 := 0.05
	var h := 0.56
	for sx: float in [-1.0, 1.0]:
		Mk.box(st, Vector3(0.016, h, d), Vector3(sx * (w / 2.0 - 0.008), y0 + h / 2.0, 0), grey)
	Mk.box(st, Vector3(w, 0.016, d), Vector3(0, y0 + h - 0.008, 0), grey)
	Mk.box(st, Vector3(w - 0.032, 0.016, d), Vector3(0, y0 + 0.008, 0), grey)
	Mk.box(st, Vector3(w - 0.032, h - 0.032, 0.01), Vector3(0, y0 + h / 2.0, -d / 2.0 + 0.005), inner)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.cyl(st, 0.022, 0.02, Vector3(sx * 0.16, 0.024, sz * 0.18), blk, Vector3(90, 0, 0), -1.0, 12)
			Mk.box(st, Vector3(0.03, 0.012, 0.03), Vector3(sx * 0.16, 0.044, sz * 0.18), alu)
	Mk.merge(st)
	var hs := [0.13, 0.16, 0.24]
	var y := y0 + h - 0.016
	for k in 3:
		var dh: float = hs[k]
		y -= dh
		var dn := Node3D.new()
		dn.position = Vector3(0, y, 0)
		n.add_child(dn)
		var fh := dh - 0.006
		Mk.box(dn, Vector3(w - 0.006, fh, 0.018), Vector3(0, fh / 2.0 + 0.003, d / 2.0 + 0.009), door_m)
		Mk.box(dn, Vector3(0.12, 0.014, 0.014), Vector3(0, fh - 0.03, d / 2.0 + 0.025), alu)
		# 서랍 통 (옆 · 뒤 · 바닥)
		var bd := d - 0.04
		for sx: float in [-1.0, 1.0]:
			Mk.box(dn, Vector3(0.01, fh - 0.03, bd), Vector3(sx * (w / 2.0 - 0.03), (fh - 0.03) / 2.0 + 0.01, d / 2.0 - bd / 2.0), inner)
		Mk.box(dn, Vector3(w - 0.07, fh - 0.03, 0.01), Vector3(0, (fh - 0.03) / 2.0 + 0.01, d / 2.0 - bd), inner)
		Mk.box(dn, Vector3(w - 0.07, 0.008, bd), Vector3(0, 0.012, d / 2.0 - bd / 2.0), inner)
		match k:
			0:
				Mk.cyl(dn, 0.008, 0.006, Vector3(0.13, fh - 0.03, d / 2.0 + 0.019), alu, Vector3(90, 0, 0), -1.0, 10)
				for j in 3:
					Mk.cyl(dn, 0.004, 0.14, Vector3(-0.1 + j * 0.012, 0.02, 0.05), Mk.mat([Color("#1d4fd6"), Color("#d6331d"), Color("#1d1f23")][j], 0.5), Vector3(90, 0, 0), -1.0, 6)
				Mk.box(dn, Vector3(0.07, 0.015, 0.07), Vector3(0.02, 0.024, 0.04), Mk.mat(Color("#f6e27a"), 0.85))
				Mk.box(dn, Vector3(0.04, 0.03, 0.13), Vector3(0.11, 0.031, 0.02), Mk.mat(Color("#2a2c30"), 0.4, 0.3))
			1:
				Mk.box(dn, Vector3(0.15, 0.014, 0.21), Vector3(-0.05, 0.023, 0.02), Mk.mat(Color("#2d5d8a"), 0.6))
				Mk.cyl(dn, 0.04, 0.02, Vector3(0.1, 0.026, 0.06), Mk.mat(Color("#f3f3f0"), 0.6), Vector3.ZERO, 0.04, 16)
				Mk.box(dn, Vector3(0.05, 0.03, 0.1), Vector3(0.1, 0.031, -0.1), blk)
			2:
				for j in 5:
					Mk.box(dn, Vector3(0.3, 0.2, 0.006), Vector3(0, 0.11, -0.12 + j * 0.06), Mk.mat([Color("#c49a2c"), Color("#5a6f86"), Color("#3f6b4a"), Color("#c49a2c"), Color("#8a3a3a")][j], 0.7))
				for sx: float in [-1.0, 1.0]:
					Mk.box(dn, Vector3(0.006, 0.006, bd - 0.02), Vector3(sx * 0.155, 0.21, d / 2.0 - bd / 2.0), alu)
		var id := "%d:%d" % [i, k]
		drawers[id] = {"n": dn, "z0": 0.0, "open": false, "what": DRAWERS[k]}
		_use("drw:" + id, Vector3(w, fh, 0.05), n, Vector3(0, y + fh / 2.0, d / 2.0 + 0.03))


# --- 쓰기 ------------------------------------------------------------------------------------------

func fx_prompt(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := ":".join(p.slice(3)) if p.size() > 3 else ""
	match act:
		"door":
			var d: Dictionary = doors.get(arg, {})
			if d.is_empty():
				return ""
			if arg == "aid":
				return "구급함 닫기" if d.open else "구급함 열기"
			return "장 문 닫기" if d.open else "장 문 열기"
		"drw":
			var d: Dictionary = drawers.get(arg, {})
			if d.is_empty():
				return ""
			return ("%s 닫기" if d.open else "%s 열기") % str(d.what[0])
		"binder":
			var r := int(arg)
			return ("서류철 꽂기 · %s" if bool(binder_out[r]) else "서류철 꺼내 보기 · %s") % str(BINDERS[r][0])
		"memo":
			return "교대 메모 확인 표시 지우기" if memo >= MEMO_N else "교대 메모에 확인 표시"
		"duty":
			return "출근 서명지에 서명하기"
		"chk":
			return "점검표에 확인 시각 적기"
		"cal":
			return "달력 넘기기" if cal_m < 11 else "달력을 이달로"
		"tray":
			return "서류 다시 넣기" if tray_out else "서류함의 서류 보기"
		"print":
			return "인쇄물 꺼내기" if printed else "근무표 한 장 인쇄"
		"plant":
			return "화분에 물 주기"
		"stand":
			var on := fl.hvac != null and bool(fl.hvac.info(2).on)
			return "스탠드 에어컨 끄기" if on else "스탠드 에어컨 켜기"
	return ""


func fx_use(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := ":".join(p.slice(3)) if p.size() > 3 else ""
	match act:
		"door":
			var d: Dictionary = doors.get(arg, {})
			if d.is_empty():
				return ""
			d.open = not bool(d.open)
			create_tween().tween_property(d.pv, "rotation_degrees:y", float(d.ang) if d.open else 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			Sfx.play("door", -12.0, 1.6)
			if arg == "aid":
				return "구급함 · " + str(d.what) if d.open else "구급함을 닫았어요"
			return "장 안 · " + str(d.what) if d.open else "장 문을 닫았어요"
		"drw":
			var d: Dictionary = drawers.get(arg, {})
			if d.is_empty():
				return ""
			d.open = not bool(d.open)
			create_tween().tween_property(d.n, "position:z", 0.28 if d.open else 0.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			Sfx.play("slide", -8.0, 1.2)
			return "%s · %s" % [str(d.what[0]), str(d.what[1])] if d.open else "%s을 닫았어요" % str(d.what[0])
		"binder":
			var r := int(arg)
			binder_out[r] = not bool(binder_out[r])
			create_tween().tween_property(_binder_n[r], "position:z", 0.02 + (0.2 if binder_out[r] else 0.0), 0.3).set_trans(Tween.TRANS_CUBIC)
			Sfx.play("rustle", -12.0, 1.3)
			return "%s · %s" % [str(BINDERS[r][0]), str(BINDERS[r][1])] if binder_out[r] else "서류철을 다시 꽂았어요"
		"memo":
			if memo >= MEMO_N:
				memo = 0
				for v: Node3D in _memo_v:
					v.visible = false
				Sfx.play("rustle", -14.0, 1.8)
				return "확인 표시를 지웠어요 · 다음 교대가 다시 확인해요"
			(_memo_v[memo] as Node3D).visible = true
			memo += 1
			Sfx.play("tap", -12.0, 1.4)
			return "교대 메모 %d줄 확인" % memo + (" · 다 확인했어요" if memo == MEMO_N else "")
		"duty":
			var t := Time.get_datetime_dict_from_system()
			var who := str(Save.data.get("nick", ""))
			if who == "":
				who = "나"
			duty.append("%02d:%02d  %s" % [int(t.hour), int(t.minute), who])
			while duty.size() > 6:
				duty.pop_front()
			_duty_l.text = "\n".join(duty)
			Sfx.play("tap", -12.0, 1.2)
			return "출근 서명지에 서명했어요 · %02d:%02d" % [int(t.hour), int(t.minute)]
		"chk":
			var t := Time.get_datetime_dict_from_system()
			chk.append("%02d:%02d 이상 없음" % [int(t.hour), int(t.minute)])
			while chk.size() > 5:
				chk.pop_front()
			_chk_show()
			Sfx.play("tap", -12.0, 1.2)
			return "점검표에 적었어요 · %02d:%02d 이상 없음" % [int(t.hour), int(t.minute)]
		"cal":
			cal_m = (cal_m + 1) % 12
			_cal_pg.visible = true
			_cal_pg.rotation_degrees.x = 0.0
			var tw := create_tween()
			tw.tween_property(_cal_pg, "rotation_degrees:x", -200.0, 0.4).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(func() -> void: _cal_pg.visible = false)
			_cal_show()
			Sfx.play("rustle", -14.0, 1.7)
			return "달력 · " + _cal_l.text.replace("\n", " ")
		"tray":
			tray_out = not tray_out
			create_tween().tween_property(_tray, "position:z", FRONT - 0.23 - (0.14 if tray_out else 0.0), 0.3).set_trans(Tween.TRANS_CUBIC)
			Sfx.play("rustle", -12.0, 1.5)
			return "서류함 · 비품 신청서, 점검 보고서, 결재 기다리는 휴가 신청 둘" if tray_out else "서류를 다시 넣었어요"
		"print":
			if _print_busy:
				return ""
			if printed:
				printed = false
				_print.visible = false
				_print.position.z = -0.05
				Sfx.play("rustle", -12.0, 1.4)
				return "인쇄물을 꺼냈어요 · 오늘 근무표"
			_print_busy = true
			_print.visible = true
			_print.position.z = -0.05
			Sfx.play("print", -6.0)
			var tw := create_tween()
			tw.tween_property(_print, "position:z", 0.22, 2.2).set_delay(0.6)
			tw.tween_callback(func() -> void:
				printed = true
				_print_busy = false)
			return "근무표를 인쇄해요"
		"plant":
			water += 1
			Sfx.play("rustle", -10.0, 0.7)
			return "화분에 물을 줬어요 · 흙이 촉촉해요" if water < 3 else "물은 충분해요 · 며칠 뒤에 다시 줘요"
		"stand":
			if fl.hvac == null:
				return ""
			if not fl.hvac.ac_do(2, "toggle"):
				return "전기가 나가서 켤 수 없어요"
			var on := bool(fl.hvac.info(2).on)
			Sfx.play("click", -8.0)
			return "스탠드 에어컨을 켰어요 · %d°" % int(fl.hvac.info(2).set) if on else "스탠드 에어컨을 껐어요"
	return ""
