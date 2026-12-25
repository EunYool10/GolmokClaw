class_name Elevator
extends Node3D
## 1.21.0: 지하 창고 · 1층 매장 · 2층 · 3층 상황실 · 3.5층을 잇는 엘리베이터.
## 층마다 똑같이 생긴 칸이 하나씩 있다. 문이 닫혀 있는 동안 타고 있는 사람을 다른 층 칸의 같은 자리로 옮기므로,
## 타는 사람에게는 칸이 움직인 것으로 보인다. 문은 지금 칸이 와 있는 층(at)에서만 열린다.
## 칸의 좌표: 문이 달린 벽의 겉면이 z 0, 복도 쪽이 +z, 칸 안은 z -0.2 .. -1.7.
## 1.26.1: 칸을 넓혔다 (안쪽 폭 1.22 → 1.4 m, 깊이 1.27 → 1.5 m). 1층은 바깥 벽 옆과 뒤가 꼭 맞는다.

const STOPS := [
	["B1", "지하 창고", Vector3(-41.1, 0, 2.2), 180.0, "down"],
	["1", "1층 매장", Vector3(4.2, 0, -1.07), 0.0, ""],
	["2", "2층", Vector3(42.6, 0, 1.68), -90.0, "up"],
	["3", "3층 상황실", Vector3(89.95, 0, 3.5), 180.0, "up"],
	["3.5", "3.5층", Vector3(89.95, 2.3, 3.5), 180.0, "up"],
]
## 층 사이의 거리 (걸리는 시간)
const H := [-1.0, 0.0, 1.0, 2.0, 2.6]
const HALF := 0.4  # 문 폭의 절반
const HW := 0.715  # 칸 옆벽 가운데 (예전 0.625)
const BZ := -1.72  # 칸 뒷벽 가운데 (예전 -1.485)
const CZ := -0.96  # 칸 가운데
const DOOR_H := 2.0
const SLIDE := 0.37
const HOLD := 6.0
const PX := -0.513  # 문 옆 단추판의 가운데 (안에서 문을 보면 오른쪽)
const TILE := Vector2(1.28, 1.12)  # 벽 무늬 한 장의 크기
const PLACES := [["창고", "EPS실", "화장실"], ["매장", "골목 나가는 문"], ["한정 기계", "놀이방", "쉼터"], ["상황실", "서버실", "화장실"], ["지도 탁자", "쉬는 자리"]]
## 부르는 단추가 붙는 쪽 (1층은 문 오른쪽이 좁고, 지하는 오른쪽에 전화가 있어서 왼쪽)
const SIDE := [-1.0, -1.0, 1.0, 1.0, 1.0]

var fl: Floors
var main: Node
var at := 1
var to := -1
var phase := "idle"  # idle · close · move · open
var k := 0.0  # 문이 열린 정도 (at 층)
var _next: Array = []  # 다음에 갈 층들
var _hold := 0.0
var _t := 0.0
var _dur := 1.0
var _from := 1
var _moved := false
var _shown := ""
var _fire := false
var _leaves: Array = []  # 층마다 [[왼쪽 문들], [오른쪽 문들]]
var _blocks: Array = []
var _faces: Array = []  # 층 표시 글자: [글자, 원래 크기, 들어갈 폭]
var _scr: Array = []  # 칸마다 문 양옆 화면의 글자들
var _scr_t := 0.0
var _btn: Array = []  # 층 단추의 불 (모든 칸이 같이 쓴다)
var _call_m: Array = []  # 층마다 부르는 단추의 불
var _hum: AudioStreamPlayer
static var _weave_m: StandardMaterial3D
static var _brush_m: StandardMaterial3D
static var _sky_m: StandardMaterial3D
var _bell := -1.0


static func xf(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(STOPS[i][3]))), STOPS[i][2])


## 이 자리가 몇 번째 층의 칸 안인지, 아니면 -1
static func cab_at(p: Vector3) -> int:
	for i in STOPS.size():
		var q: Vector3 = xf(i).affine_inverse() * p
		if absf(q.x) < HW - 0.005 and q.z < -0.2 and q.z > BZ - 0.015 and absf(q.y) < 1.2:
			return i
	return -1


func build() -> void:
	for i in STOPS.size():
		_btn.append(_lamp())
		_call_m.append(_lamp())
	for i in STOPS.size():
		_stop(i)
	_hum = AudioStreamPlayer.new()
	_hum.bus = "Sfx"
	_hum.stream = Sfx.streams["lift_run"]
	_hum.volume_db = -60.0
	add_child(_hum)
	_show()
	_place()
	for i in STOPS.size():
		_screens(i)


func _lamp() -> StandardMaterial3D:
	var m := Mk.mat(Color("#e7e6e0"), 0.35).duplicate() as StandardMaterial3D
	m.emission = Color("#ffb04a")
	m.emission_energy_multiplier = 2.2
	return m


# --- 짓기 -------------------------------------------------------------------------------------------

func _stop(i: int) -> void:
	var X := xf(i)
	var rot: float = STOPS[i][3]
	var n := Node3D.new()
	n.transform = X
	add_child(n)
	var s := Node3D.new()
	n.add_child(s)
	var steel := Mk.mat(Color("#b4b7bb"), 0.34, 0.85)
	var pale := Mk.mat(Color("#c9ccd0"), 0.26, 0.85)
	var dark := Mk.mat(Color("#17181b"), 0.8)
	var black := Mk.mat(Color("#1d1f23"), 0.4, 0.3)
	var wood := Floors._surf("wood", 0.5, 0.4, "wood_n", 0.35, "", Color("#4a382c"), 0.2)
	var brush := _brushed()
	# 복도 쪽: 문틀, 문턱, 벽 속의 어두운 홈
	for sx in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.07, 2.09, 0.13), Vector3(sx * 0.435, 1.045, -0.037), steel)
		Mk.box(s, Vector3(0.02, 2.14, 0.11), Vector3(sx * 0.8, 1.07, -0.156), dark)
	Mk.box(s, Vector3(0.94, 0.09, 0.13), Vector3(0, 2.045, -0.037), steel)
	Mk.box(s, Vector3(1.62, 0.02, 0.11), Vector3(0, 2.13, -0.156), dark)
	# 1.22: 문턱은 문 폭만큼만 벽 앞으로 나온다 (문이 미끄러져 들어가는 넓은 쪽은 벽 속에만 있다)
	var sill := Mk.mat(Color("#9da1a6"), 0.4, 0.8)
	Mk.box(s, Vector3(0.86, 0.012, 0.25), Vector3(0, -0.0035, -0.1), sill)
	Mk.box(s, Vector3(1.62, 0.012, 0.2), Vector3(0, -0.0036, -0.125), sill)
	for z in [-0.06, -0.125, -0.17]:
		Mk.box(s, Vector3(0.8, 0.002, 0.012), Vector3(0, 0.003, z), dark)
	# 칸: 바닥, 벽, 천장
	var fd := -0.215 - BZ
	var fz := (-0.195 + BZ) / 2.0
	var fw := HW + 0.015 - 0.4
	var fx := (0.4 + HW + 0.015) / 2.0
	Mk.box(s, Vector3(2.0 * HW + 0.01, 0.03, fd), Vector3(0, -0.012, fz), Mk.mat(Color("#2c2a28"), 0.5, 0.1))
	for q in [[Vector3(0.03, 2.28, -0.205 - BZ), Vector3(-HW, 1.14, fz)], [Vector3(0.03, 2.28, -0.205 - BZ), Vector3(HW, 1.14, fz)], [Vector3(2.0 * HW + 0.03, 2.28, 0.03), Vector3(0, 1.14, BZ)],
			[Vector3(fw, 2.28, 0.02), Vector3(-fx, 1.14, -0.213)], [Vector3(fw, 2.28, 0.02), Vector3(fx, 1.14, -0.213)], [Vector3(0.8, 0.27, 0.02), Vector3(0, 2.145, -0.213)]]:
		Mk.box(s, q[0], q[1], brush)
	Mk.box(s, Vector3(2.0 * HW + 0.01, 0.03, fd), Vector3(0, 2.275, fz), dark)
	# 은빛 세로 무늬 벽이 뒤쪽 모서리를 둥글게 돌아간다. 아래는 스테인리스 걸레받이, 바닥은 짙은 광택
	_band(s, _ring(HW - 0.021, -0.224, BZ + 0.021, 0.15), 0.0, 2.25, _weave(), false)
	_band(s, _ring(HW - 0.028, -0.224, BZ + 0.028, 0.145), 0.004, 0.075, Mk.chrome(), false)
	_plate(s, _ring(HW - 0.025, -0.205, BZ + 0.025, 0.148), 0.0045, Mk.mat(Color("#474340"), 0.16, 0.25), 1.0)
	# 천장: 짙은 판 둘레로 빛이 새어 나온다
	_plate(s, _ring(HW - 0.022, -0.225, BZ + 0.022, 0.15), 2.243, Mk.glow(Color("#fdfbf6"), 2.4), -1.0)
	_plate(s, _ring(HW - 0.069, -0.272, BZ + 0.069, 0.125), 2.212, Mk.mat(Color("#2b2624"), 0.3, 0.2), -1.0)
	_band(s, _ring(HW - 0.069, -0.272, BZ + 0.069, 0.125), 2.212, 2.236, Mk.chrome(), true)
	Mk.sph(s, 0.032, Vector3(-(HW - 0.205), 2.212, BZ + 0.205), black, Vector3(1, 0.7, 1), 16)
	# 문 쪽: 문틀과 문 위의 넓은 층 표시판
	for sx in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.02, 2.02, 0.016), Vector3(sx * 0.411, 1.01, -0.229), Mk.chrome())
	Mk.box(s, Vector3(0.842, 0.018, 0.016), Vector3(0, 2.02, -0.229), Mk.chrome())
	Mk.box(s, Vector3(0.74, 0.142, 0.006), Vector3(0, 2.113, -0.225), Mk.chrome())
	Mk.box(s, Vector3(0.722, 0.124, 0.006), Vector3(0, 2.113, -0.2272), Mk.mat(Color("#4b4743"), 0.34, 0.6))
	# 양쪽 벽의 둥근 손잡이
	for sx in [-1.0, 1.0]:
		var re := BZ + 0.205
		Mk.cyl(s, 0.0165, -0.36 - re, Vector3(sx * (HW - 0.082), 0.88, (-0.36 + re) / 2.0), pale, Vector3(90, 0, 0), -1.0, 24)
		for z in [-0.36, re]:
			Mk.cyl(s, 0.0195, 0.035, Vector3(sx * (HW - 0.082), 0.88, z), Mk.chrome(), Vector3(90, 0, 0), -1.0, 24)
		for z in [-0.52, re + 0.16]:
			Mk.cyl(s, 0.0205, 0.042, Vector3(sx * (HW - 0.082), 0.88, z), Mk.chrome(), Vector3(90, 0, 0), -1.0, 24)
			Mk.box(s, Vector3(0.052, 0.014, 0.022), Vector3(sx * (HW - 0.049), 0.88, z), Mk.chrome())
			Mk.box(s, Vector3(0.01, 0.062, 0.042), Vector3(sx * (HW - 0.027), 0.88, z), Mk.chrome())
	# 문 오른쪽(안에서 볼 때): 화면과 짙은 나무 단추판. 왼쪽: 화면만
	Mk.box(s, Vector3(0.15, 0.772, 0.006), Vector3(PX, 1.32, -0.2255), Mk.chrome())
	Mk.box(s, Vector3(0.138, 0.532, 0.006), Vector3(PX, 1.208, -0.2275), wood)
	Mk.box(s, Vector3(0.15, 0.226, 0.006), Vector3(-PX, 1.593, -0.2255), Mk.chrome())
	for x: float in [PX, -PX]:
		Mk.box(s, Vector3(0.138, 0.214, 0.006), Vector3(x, 1.593, -0.2275), black)
		Mk.part(s, _glass_quad(), Vector3(x, 1.593, -0.2312), _sky(), Vector3(0, 180, 0))
	for j in 8:
		Mk.cyl(s, 0.0255, 0.006, _pb(j), Mk.chrome(), Vector3(90, 0, 0), -1.0, 24)
	# 들어가서 오른쪽 벽, 손잡이 위: 낮은 단추판
	Mk.box(s, Vector3(0.008, 0.152, 0.352), Vector3(HW - 0.024, 1.085, -0.5), Mk.chrome())
	Mk.box(s, Vector3(0.008, 0.14, 0.34), Vector3(HW - 0.0265, 1.085, -0.5), wood)
	for j in 8:
		Mk.cyl(s, 0.0245, 0.006, _sb(j), Mk.chrome(), Vector3(0, 0, 90), -1.0, 24)
	# 왼쪽 벽: 층 안내
	Mk.box(s, Vector3(0.008, 0.452, 0.386), Vector3(-(HW - 0.024), 1.52, -0.8), Mk.chrome())
	Mk.box(s, Vector3(0.008, 0.442, 0.376), Vector3(-(HW - 0.0265), 1.52, -0.8), Mk.mat(Color("#1b1d21"), 0.25, 0.2))
	# 문 앞 벽: 부르는 단추
	var sd: float = SIDE[i]
	var cx := sd * 0.6
	Mk.box(s, Vector3(0.14, 0.34, 0.012), Vector3(cx, 1.205, 0.006), Mk.mat(Color("#d3d5d8"), 0.22, 0.9))
	Mk.box(s, Vector3(0.122, 0.084, 0.003), Vector3(cx, 1.315, 0.0132), Mk.mat(Color("#060708"), 0.1))
	for y in ([1.19, 1.11] if i in [1, 2, 3] else [1.15]):
		Mk.cyl(s, 0.026, 0.006, Vector3(cx, y, 0.0135), Mk.chrome(), Vector3(90, 0, 0), -1.0, 22)
	if i == 1:
		_outside(s)
	if i != 3:
		# 문 위 이름판 (3층 로비는 천장이 낮아 들어오는 곳 위에 적혀 있다)
		Mk.box(s, Vector3(0.62, 0.13, 0.012), Vector3(0, 2.2, 0.0065), Mk.mat(Color("#24405e"), 0.5))
	Mk.merge(s)
	if i != 3:
		fl._text(n, "엘리베이터", Vector3(0, 2.2, 0.0135), 110, Color("#f4f6f8"), Mk.font_b, 0.0007, 0.0)
	# 거울 (뒷벽)
	Mirror.make(n, Vector2(1.0, 1.2), Vector3(0, 1.56, BZ + 0.0245)).reach = 4.6
	# 글자와 단추: 문 옆 단추판과 낮은 단추판이 똑같이 움직인다
	var num := ["B1", "1", "2", "3", "3.5", "◀ ▶", "▶ ◀", "비상"]
	for j in 8:
		var m: StandardMaterial3D = _btn[j] if j < 5 else Mk.mat([Color("#e7e6e0"), Color("#e7e6e0"), Color("#f2c53d")][j - 5], 0.35)
		var px: int = 46 if j < 4 else (34 if j == 4 else (24 if j < 7 else 28))
		var id: String = "ev:%s:%d" % [("b%d" % j) if j < 5 else ["open", "close", "bell"][j - 5], i]
		for side in 2:
			var bp := _pb(j) if side == 0 else _sb(j)
			var out := Vector3(0, 0, -1) if side == 0 else Vector3(-1, 0, 0)
			Mk.cyl(n, 0.021 if side == 0 else 0.0205, 0.005, bp + out * 0.003, m, Vector3(90, 0, 0) if side == 0 else Vector3(0, 0, 90), -1.0, 24)
			fl._text(n, num[j], bp + out * 0.0062, px, Color("#20242a"), Mk.font_b, 0.0005, 180.0 if side == 0 else -90.0, false).visibility_range_end = 2.6
			_use(id + ("" if side == 0 else ":s"), Vector3(0.062, 0.072, 0.03) if side == 0 else Vector3(0.03, 0.058, 0.054), X * (bp + out * 0.004), rot)
	fl._text(n, "정원 9명 · 600kg", Vector3(PX, 0.968, -0.2312), 22, Color("#d9cfc2"), Mk.font_b, 0.0005, 180.0, false).visibility_range_end = 2.6
	_face(n, Vector3(0, 2.113, -0.2308), 170, 0.0005, 180.0, 0.6, Color("#f5f8fb"), Mk.font_b)
	# 문 양옆 화면: 오른쪽은 시계와 날씨, 왼쪽은 지금 층
	var d := {}
	for q: Array in [["time", PX, 1.655, 70], ["date", PX, 1.615, 23], ["temp", PX, 1.562, 84], ["wx", PX, 1.514, 26], ["to", -PX, 1.668, 22], ["floor", -PX, 1.622, 84], ["place", -PX, 1.545, 26]]:
		d[q[0]] = fl._text(n, "", Vector3(q[1], q[2], -0.2316), q[3], Color("#f3f7fb"), Mk.font_b, 0.0005, 180.0, false)
		(d[q[0]] as Label3D).visibility_range_end = 3.2
	_scr.append(d)
	fl._text(n, "층 안내", Vector3(-(HW - 0.0315), 1.697, -0.8), 58, Color("#f3f5f7"), Mk.font_b, 0.0005, 90.0, false)
	for r in STOPS.size():
		var y := 1.632 - r * 0.065
		var a := fl._text(n, num[4 - r], Vector3(-(HW - 0.0315), y, -0.64), 58, Color("#8fc1f2"), Mk.font_b, 0.00043, 90.0, false)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var b := fl._text(n, " · ".join(PLACES[4 - r]), Vector3(-(HW - 0.0315), y, -0.715), 40, Color("#e3e7eb"), Mk.font_b, 0.00043, 90.0, false)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fl._text(n, "불이 나면 타지 말고 계단으로 대피하세요", Vector3(-(HW - 0.0315), 1.322, -0.8), 30, Color("#ff9a8f"), Mk.font_b, 0.00043, 90.0, false)
	_face(n, Vector3(cx, 1.315, 0.0152), 110, 0.0005, 0.0, 0.108, Color("#ff7a4a"), Mk.dot_b)
	for y in ([1.19, 1.11] if i in [1, 2, 3] else [1.15]):
		Mk.cyl(n, 0.021, 0.005, Vector3(cx, y, 0.0165), _call_m[i], Vector3(90, 0, 0), -1.0, 22)
		var up: bool = y > 1.16 if i in [1, 2, 3] else i == 0
		fl._text(n, "▲" if up else "▼", Vector3(cx, y, 0.0195), 40, Color("#20242a"), Mk.font_b, 0.0005, 0.0, false)
	_use("ev:call:%d" % i, Vector3(0.14, 0.34, 0.04), X * Vector3(cx, 1.2, 0.02), rot)
	# 문짝: 복도 문과 칸 문이 함께 양쪽으로 열린다
	var lv: Array = [[], []]
	for sx in 2:
		var q := -1.0 if sx == 0 else 1.0
		for z in [-0.127, -0.178]:
			var leaf := Node3D.new()
			leaf.position = Vector3(q * 0.2, 0, z)
			n.add_child(leaf)
			Mk.box(leaf, Vector3(0.4, 2.06, 0.026), Vector3(0, 1.035, 0), brush)
			Mk.box(leaf, Vector3(0.006, 2.04, 0.028), Vector3(-q * 0.198, 1.035, 0), dark)
			lv[sx].append(leaf)
	_leaves.append(lv)
	for sx in [-1.0, 1.0]:
		fl._block(Vector3(0.1, 2.3, 1.65), X * Vector3(sx * (HW + 0.035), 1.15, -0.955), rot)
		fl._block(Vector3(HW - 0.325, 2.3, 0.12), X * Vector3(sx * (0.41 + HW + 0.085) / 2.0, 1.15, -0.17), rot)
	fl._block(Vector3(2.0 * HW + 0.2, 2.3, 0.1), X * Vector3(0, 1.15, BZ - 0.035), rot)
	_blocks.append(fl._block(Vector3(0.86, 2.1, 0.12), X * Vector3(0, 1.05, -0.15), rot))
	Mk.probe(n, Vector3(0, 1.12, CZ), Vector3(2.0 * HW - 0.03, 2.24, -0.21 - BZ))
	var om := OmniLight3D.new()
	om.position = Vector3(0, 1.9, CZ)
	om.omni_range = 2.5
	om.light_energy = 0.75
	om.light_specular = 0.12
	om.light_color = Color(1.0, 0.98, 0.95)
	n.add_child(om)


## 단추 자리. j: 지하 · 1 · 2 · 3 · 3.5 · 열림 · 닫힘 · 비상
## 문 옆 단추판: 3.5 / 2 · 3 / 지하 · 1 / 열림 · 닫힘 / 비상 (안에서 문을 보면 -x가 오른쪽)
static func _pb(j: int) -> Vector3:
	return Vector3(PX + [0.032, -0.032, 0.032, -0.032, 0.0, 0.032, -0.032, 0.0][j], [1.262, 1.262, 1.342, 1.342, 1.422, 1.142, 1.142, 1.048][j], -0.2325)


## 낮은 단추판 (1.22): 위 줄은 지하 · 1 · 2 · 3 · 3.5 차례로, 아래 줄은 열림 · 닫힘과 오른쪽 끝의 비상
## (벽을 보고 서면 +z가 오른쪽)
static func _sb(j: int) -> Vector3:
	var col: float = [0, 1, 2, 3, 4, 0, 1, 4][j]
	return Vector3(HW - 0.0315, 1.085 + (0.033 if j < 5 else -0.033), -0.5 + (col - 2.0) * 0.058)


## 안쪽 벽이 지나는 길: 문 오른쪽 끝에서 뒤로, 둥근 모서리 둘을 돌아 문 왼쪽 끝까지. [자리(x, z), 안쪽을 보는 방향]
static func _ring(hx: float, zf: float, zb: float, r: float) -> Array:
	var o: Array = [[Vector2(hx, zf), Vector2(-1, 0)]]
	for c in 2:
		var m := Vector2((hx - r) * (1.0 if c == 0 else -1.0), zb + r)
		for a in 11:
			var an := deg_to_rad((0.0 if c == 0 else 90.0) + a * 9.0)
			var d := Vector2(cos(an), -sin(an))
			o.append([m + d * r, -d])
	o.append([Vector2(-hx, zf), Vector2(1, 0)])
	return o


## 길을 따라 세운 벽. 무늬는 실제 길이에 맞는다. out: 바깥쪽을 본다 (앞쪽도 막는다)
static func _band(s: Node3D, ring: Array, y0: float, y1: float, m: Material, out: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 0.0
	var pts := ring.duplicate()
	if out:
		pts.append([ring[ring.size() - 1][0], Vector2(0, -1)])
		pts.append([ring[0][0], Vector2(0, -1)])
	for i in pts.size() - 1:
		var a: Vector2 = pts[i][0]
		var b: Vector2 = pts[i + 1][0]
		var w := a.distance_to(b)
		if w < 0.0001:
			continue
		var k := -1.0 if out else 1.0
		var na := Vector3((pts[i][1] as Vector2).x, 0, (pts[i][1] as Vector2).y) * k
		var nb := Vector3((pts[i + 1][1] as Vector2).x, 0, (pts[i + 1][1] as Vector2).y) * k
		var p := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]
		var v := [Vector2(u, -y0) / TILE, Vector2(u + w, -y0) / TILE, Vector2(u + w, -y1) / TILE, Vector2(u, -y1) / TILE]
		Mk._tri_n(st, [p[0], p[1], p[2]], [na, nb, nb], [v[0], v[1], v[2]], na + nb)
		Mk._tri_n(st, [p[0], p[2], p[3]], [na, nb, na], [v[0], v[2], v[3]], na + nb)
		u += w
	Mk.part(s, st.commit(), Vector3.ZERO, m)


## 같은 모양의 평평한 판 (up 1: 위를 본다, -1: 아래를 본다)
static func _plate(s: Node3D, ring: Array, y: float, m: Material, up: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := Vector3(0, up, 0)
	var c := Vector3(0, y, CZ)
	for i in ring.size():
		var a: Vector2 = ring[i][0]
		var b: Vector2 = ring[(i + 1) % ring.size()][0]
		Mk._tri_n(st, [c, Vector3(a.x, y, a.y), Vector3(b.x, y, b.y)], [n, n, n], [Vector2(0, CZ), a, b], n)
	Mk.part(s, st.commit(), Vector3.ZERO, m)


## 벽의 세로 무늬: 폭이 다른 은빛 띠들이 칸마다 엇갈린다
static func _weave() -> StandardMaterial3D:
	if _weave_m != null:
		return _weave_m
	var w := 640
	var h := 560
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var x := 0
	var g := 0
	while x < w:
		var cw := mini(rng.randi_range(44, 72), w - x)
		if w - x - cw < 30:
			cw = w - x
		var off: int = [0, 70, 35][g % 3]
		for r in 5:
			var y := r * 140 - off
			var base := rng.randf_range(0.6, 0.74)
			var sx := 0
			while sx < cw:
				var sw := mini(rng.randi_range(5, 17), cw - sx)
				var v := base + rng.randf_range(-0.1, 0.11)
				for px in sw:
					var q := v + rng.randf_range(-0.014, 0.014) - (0.07 if px == 0 else 0.0)
					img.fill_rect(Rect2i(x + sx + px, y, 1, 139), Color(q, q * 0.992, q * 0.975))
					img.fill_rect(Rect2i(x + sx + px, y + 139, 1, 1), Color(q * 0.8, q * 0.79, q * 0.78))
				sx += sw
		x += cw
		g += 1
	img.generate_mipmaps()
	_weave_m = StandardMaterial3D.new()
	_weave_m.albedo_texture = ImageTexture.create_from_image(img)
	_weave_m.metallic = 0.5
	_weave_m.roughness = 0.36
	return _weave_m


## 문과 문 옆 벽: 세로로 곱게 간 스테인리스
static func _brushed() -> StandardMaterial3D:
	if _brush_m != null:
		return _brush_m
	var img := Image.create(256, 64, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for x in 256:
		var q := 0.76 + rng.randf_range(-0.03, 0.03)
		img.fill_rect(Rect2i(x, 0, 1, 64), Color(q, q * 0.995, q * 0.985))
	img.generate_mipmaps()
	_brush_m = StandardMaterial3D.new()
	_brush_m.albedo_texture = ImageTexture.create_from_image(img)
	_brush_m.metallic = 0.6
	_brush_m.roughness = 0.34
	return _brush_m


static func _glass_quad() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(0.126, 0.202)
	return q


## 화면 바탕: 짙은 남색에서 푸른색으로
static func _sky() -> StandardMaterial3D:
	if _sky_m != null:
		return _sky_m
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("#0b1830"), Color("#1d3f70")])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 8
	gt.height = 64
	gt.fill_to = Vector2(0, 1)
	_sky_m = StandardMaterial3D.new()
	_sky_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sky_m.albedo_texture = gt
	return _sky_m


## 문 양옆 화면의 글자: 시계 · 날짜 · 바깥 기온과 날씨, 지금 층이나 가는 층
func _screens(i: int) -> void:
	if i >= _scr.size():
		return
	var d: Dictionary = _scr[i]
	var t := Time.get_datetime_dict_from_system()
	(d.time as Label3D).text = "%02d:%02d" % [t.hour, t.minute]
	(d.date as Label3D).text = "%d월 %d일 %s요일" % [t.month, t.day, ["일", "월", "화", "수", "목", "금", "토"][int(t.weekday)]]
	(d.temp as Label3D).text = ("%d°" % roundi(fl.temp)) if fl.live else Wx.title(fl.weather)
	(d.temp as Label3D).pixel_size = 0.0005 if fl.live else 0.00028
	(d.wx as Label3D).text = Wx.title(fl.weather) if fl.live else "골목 날씨"
	var go_ := phase == "move" and i == at
	var j := to if go_ else i
	(d.to as Label3D).text = ("올라가요" if float(H[to]) > float(H[_from]) else "내려가요") if go_ else "지금 층"
	(d.floor as Label3D).text = str(STOPS[j][0])
	(d.place as Label3D).text = "\n".join(PLACES[j])


func _use(id: String, size: Vector3, pos: Vector3, rot: float) -> void:
	fl._usable(id, size, pos, rot)


func _face(n: Node3D, at_: Vector3, px: int, ps: float, rot: float, w: float, col: Color, f: Font) -> void:
	_faces.append([fl._text(n, "1", at_, px, col, f, ps, rot, false), ps, w])


## 1층 칸의 바깥 벽 (내 방 창밖으로 옆이 보인다)
func _outside(s: Node3D) -> void:
	var wall := Mk.mat(Color("#5b5e62"), 0.92)
	for sx in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.06, 3.1, 1.69), Vector3(sx * (HW + 0.05), 1.55, -0.975), wall)
	Mk.box(s, Vector3(2.0 * HW + 0.17, 3.1, 0.06), Vector3(0, 1.55, BZ - 0.07), wall)
	Mk.box(s, Vector3(2.0 * HW + 0.27, 0.08, 1.83), Vector3(0, 3.12, -0.965), Mk.mat(Color("#3d4044"), 0.8))
	Mk.cyl(s, 0.035, 3.0, Vector3(-(HW + 0.12), 1.5, BZ + 0.17), Mk.mat(Color("#8b9098"), 0.5, 0.4), Vector3.ZERO, -1.0, 12)


# --- 누르기 -----------------------------------------------------------------------------------------

func prompt(id: String) -> String:
	var p := id.split(":")
	match p[1]:
		"call":
			return "엘리베이터 문 열기" if int(p[2]) == at and phase == "idle" else "엘리베이터 부르기"
		"open":
			return "문 열기"
		"close":
			return "문 닫기"
		"bell":
			return "비상 통화"
	var j := int(p[1].substr(1))
	var g: String = STOPS[j][4]
	if g != "" and not main._gate(g):
		return "%s · 도감 %d종 필요" % [STOPS[j][1], int(Save.GATES[g])]
	return "%s 누르기" % STOPS[j][1]


func press(id: String) -> void:
	var p := id.split(":")
	Sfx.play("click", -3.0, 1.2)
	match p[1]:
		"open":
			if phase != "move":
				_open()
			return
		"close":
			if phase == "idle" and k > 0.5:
				phase = "close"
			return
		"bell":
			if _bell < 0.0:
				_bell = 2.2
				Sfx.play("chime", -4.0, 0.8)
				main.hud.toast_msg("상황실을 부르고 있어요", 2.0)
			return
	if fl.fire_open:
		main.hud.toast_msg("불이 났을 때는 엘리베이터를 쓸 수 없어요. 계단으로 대피하세요", 3.5)
		return
	if fl.eps != null and not fl.eps.powered(0):
		main.hud.toast_msg("전기가 나가서 엘리베이터가 멈췄어요. 지하 EPS실 주 차단기를 확인해 주세요", 3.5)
		return
	var j := int(p[2]) if p[1] == "call" else int(p[1].substr(1))
	if p[1] != "call":
		var g: String = STOPS[j][4]
		if g != "" and not main._gate(g):
			Sfx.play("lock")
			main.hud.toast_msg("%s 도감 %d종부터 갈 수 있어요 (지금 %d종)" % [["지하 창고는", "", "2층은", "3층은", "3.5층은"][j], int(Save.GATES[g]), Save.kinds()], 3.5)
			return
	go(j)


func go(j: int) -> void:
	if j == at and phase != "move":
		_open()
		return
	if not _next.has(j) and j != to:
		_next.append(j)
	_light(j, true)
	if phase == "idle":
		_depart()


func _depart() -> void:
	if _next.is_empty():
		return
	if k > 0.0:
		phase = "close"
		return
	to = _next.pop_front()
	_from = at
	_moved = false
	_t = 0.0
	_dur = 1.7 + 1.2 * absf(float(H[to]) - float(H[at]))
	phase = "move"
	_hum.pitch_scale = 0.9
	_hum.play()


func _open() -> void:
	if phase == "move":
		return
	if k < 0.05:
		Sfx.play("lift_door", _near_db(-9.0))
	phase = "open"
	_hold = HOLD


func _light(j: int, on: bool) -> void:
	for m: StandardMaterial3D in [_btn[j], _call_m[j]]:
		m.emission_enabled = on


## 타고 있거나 문 앞에 있으면 크게, 멀면 작게
func _near_db(v: float) -> float:
	var d: float = ((main.player as Node3D).global_position - xf(at) * Vector3(0, 0, -0.4)).length()
	return v - clampf((d - 1.5) * 5.0, 0.0, 60.0)


# --- 매 순간 ----------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if main == null or main.get("player") == null or _blocks.is_empty():
		return
	var me: Vector3 = (main.player as Node3D).global_position
	if _bell >= 0.0:
		_bell -= dt
		if _bell < 0.0:
			main.hud.toast_msg("상황실: 네, 확인했어요. 문을 열어 드릴게요", 3.0)
			if phase != "move":
				_open()
	if fl.fire_open != _fire:
		_fire = fl.fire_open
		if _fire:
			_next.clear()
			for j in STOPS.size():
				_light(j, false)
			if at == 1 and phase != "move":
				_open()
			else:
				_next.append(1)
				if phase == "idle":
					_depart()
	var was := k
	match phase:
		"open":
			k = minf(1.0, k + dt / 0.95)
			if k >= 1.0:
				phase = "idle"
		"close":
			if _in_door(me):
				_open()
			else:
				if k >= 1.0:
					Sfx.play("lift_door", _near_db(-9.0), 0.94)
				k = maxf(0.0, k - dt / 1.15)
				if k <= 0.0:
					phase = "idle"
					_depart()
		"idle":
			if k > 0.0 and not _fire:
				_hold -= dt
				if not _next.is_empty():
					_hold = minf(_hold, 1.2)
				if _hold <= 0.0 and not _in_door(me):
					phase = "close"
			elif k <= 0.0 and not _next.is_empty():
				_depart()
		"move":
			_t += dt
			var u := clampf(_t / _dur, 0.0, 1.0)
			_hum.volume_db = (-13.0 if cab_at(me) == at else _near_db(-22.0)) - 30.0 * maxf(0.0, u - 0.9) * 10.0
			_hum.pitch_scale = 0.7 + 0.35 * minf(1.0, minf(u, 1.0 - u) * 5.0)
			if u >= 0.5 and not _moved:
				_moved = true
				_carry(me)
			if u >= 1.0:
				_hum.stop()
				_light(to, false)
				at = to
				to = -1
				phase = "idle"  # _open()은 움직이는 동안에는 아무것도 하지 않는다
				Sfx.play("lift_ding", _near_db(-5.0))
				_open()
				k = 0.001
	if was != k:
		_place()
	_show()
	_scr_t -= dt
	if _scr_t <= 0.0:
		_scr_t = 0.5
		if me.distance_to(xf(at).origin) < 4.0:
			_screens(at)


## 문이 닫힌 사이에 칸 안의 사람을 다음 층 칸의 같은 자리로
func _carry(me: Vector3) -> void:
	var r := cab_at(me) == at
	var a := xf(at)
	at = to
	if not r:
		return
	var b := xf(to)
	var pl: CharacterBody3D = main.player
	pl.global_position = b * (a.affine_inverse() * me)
	pl.velocity = Vector3.ZERO
	main.yaw = float(main.yaw) + deg_to_rad(float(STOPS[to][3]) - float(STOPS[_from][3]))
	main.cam_k = 1.0
	main.cam.global_transform = main._eye_xf()
	_screens(at)


## 문이 지나가는 자리에 서 있으면 닫지 않는다
func _in_door(p: Vector3) -> bool:
	var q: Vector3 = xf(at).affine_inverse() * p
	return absf(q.x) < HW - 0.005 and q.z > -0.45 and q.z < 0.2 and absf(q.y) < 1.2


func _place() -> void:
	for i in _leaves.size():
		var o := (smoothstep(0.0, 1.0, k) if i == at else 0.0) * SLIDE
		for sx in 2:
			for leaf: Node3D in _leaves[i][sx]:
				leaf.position.x = (-1.0 if sx == 0 else 1.0) * (0.2 + o)
		(_blocks[i] as CollisionObject3D).collision_layer = 0 if i == at and k > 0.82 else 8


func _show() -> void:
	var s: String = STOPS[at][0]
	if phase == "move":
		var h := lerpf(float(H[_from]), float(H[to]), smoothstep(0.0, 1.0, _t / _dur))
		var best := 0
		for j in H.size():
			if absf(float(H[j]) - h) < absf(float(H[best]) - h):
				best = j
		s = ("▲ " if float(H[to]) > float(H[_from]) else "▼ ") + str(STOPS[best][0])
	if s == _shown:
		return
	_shown = s
	for q: Array in _faces:
		var l: Label3D = q[0]
		l.text = s
		# "▲ 3.5"처럼 긴 글자도 화면 폭 안에 들어가게
		var w := l.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * float(q[1])
		l.pixel_size = float(q[1]) * minf(1.0, float(q[2]) / maxf(w, 0.001))
