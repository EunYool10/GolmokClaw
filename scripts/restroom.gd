class_name Restroom
extends Node3D
## 1.17.0: 화장실. 1층, 2층, 3층, 지하에 같은 모양으로 하나씩 있고, 저마다 앞방(표시 화면, 내선 전화)과 남자 · 여자 화장실로 나뉜다.
## 센서가 칸마다 누가 쓰는지, 비누 · 휴지 · 종이 타월이 얼마나 남았는지, 공기가 어떤지 알고 있어서 앞방의 화면과 상황실의
## 관리 화면(Pads "wc")에 보이고, 불 · 문 · 물 · 환풍기가 스스로 움직인다.
## 방 번호 i = 층 * 2 + (0 남자, 1 여자). 층: 0 1층, 1 2층, 2 3층, 3 지하.
## 저마다의 좌표: X는 앞방(0..1.3)에서 화장실(1.4..5.0) 안쪽으로, Z는 옆으로(+가 남자, −가 여자 화장실).

signal changed
signal bell_rang(i: int, k: int)

const FLOORS := ["1층", "2층", "3층", "지하"]
const KIND := ["남자", "여자"]
const AT := [[Vector3(-6.35, 0, 0.08), 90.0], [Vector3(37.3, 0, -1.4), 180.0], [Vector3(75.9, 0, 2.7), 180.0], [Vector3(-38.6, 0, -2.3), 90.0]]
const X0 := 1.4
const X1 := 5.0
const ZO := 3.05
const SINKS := [2.1, 3.25, 4.4]
## 칸이 시작하는 X (남자 2칸과 소변기 2개, 여자 3칸)
const STALLS := [[2.6, 3.8], [1.4, 2.6, 3.8]]
const URINALS := [1.72, 2.28]
const SW := 1.2
const ZF := 1.65
## 칸 문이 열리며 움직이는 거리
const SLIDE := 0.55
const MEN := Color("#27456b")
const WOMEN := Color("#8a3346")
const FAN_WORD := ["끔", "약", "강"]
## 한 번 쓸 때마다 줄어드는 양
const USE := {"soap": 4.0, "towel": 6.0, "paper": 9.0}
const SCR := Vector2(1200, 750)
## 물을 튼 채로 두면 저절로 잠기는 시간, 세면대에서 떨어지면 잠기는 거리 (1.19.0)
const TAP_FOR := 12.0
const TAP_FAR := 1.5

var fl: Floors
var floors: Array = []  # 층마다 Node3D
var rooms: Array = []
var _scr: Array = []  # 방마다 {vp, cv, sig} (sig는 층의 첫 방 것만 쓴다)
var _t := 0.0
var _sec := 0.0
var _sh_room: Array = [null, null]
var _sh_foyer := {}
var _glass_m: StandardMaterial3D


func build() -> void:
	for i in 8:
		rooms.append({"stalls": [], "sinks": [], "soap": 92.0 - i * 5.0, "paper": 88.0 - (i * 13) % 40, "towel": 95.0 - (i * 17) % 50,
			"smell": 0.1, "mode": -1, "fan": 0, "here": [], "busy": 0, "bells": [false, false, false], "bell": -1, "bell_t": 0.0, "bell_n": 0, "count": 6 + (i * 7) % 11, "lit": 0.3,
			"door": 0.0, "hold": 0.0, "wash": -1, "wash_t": 0.0})
	for f in 4:
		_floor(f)
	tick(0.0)


func title(i: int) -> String:
	return "%s %s 화장실" % [FLOORS[i / 2], KIND[i % 2]]


static func xf(f: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(AT[f][1]))), AT[f][0])


## 이 자리가 몇 층 화장실인지 (앞방까지), 아니면 -1.
static func floor_at(p: Vector3) -> int:
	if p.x > 60.0:
		return 2 if p.x < 75.9 else -1
	if p.x > 20.0:
		return 1 if p.x < 37.3 else -1
	if p.x < -20.0:
		return 3 if p.z < -2.3 and p.x > -42.0 else -1
	# 1층: 앞방은 가게 왼쪽 벽 밖, 화장실 두 칸은 가게 뒤로 x -3.1까지 (1.18.0: 남자 화장실 안쪽도 화장실로)
	if p.x > -9.7 and p.z < 0.3 and p.z > -5.3:
		if p.x < -4.62 or (p.x < -3.0 and p.z < -1.25):
			return 0
	return -1


## [방 번호 또는 -1(앞방), 칸 번호 또는 -1, 층]. 화장실이 아니면 빈 배열.
static func spot(p: Vector3) -> Array:
	var f := floor_at(p)
	if f < 0:
		return []
	var q := xf(f).affine_inverse() * p
	if q.x < X0 - 0.05:
		return [-1, -1, f]
	var g := 0 if q.z > 0.0 else 1
	var st: Array = STALLS[g]
	if absf(q.z) > ZF + 0.06:
		for k in st.size():
			if q.x > float(st[k]) and q.x < float(st[k]) + SW:
				return [f * 2 + g, k, f]
	return [f * 2 + g, -1, f]


func place_at(p: Vector3) -> String:
	var s := spot(p)
	if s.is_empty():
		return ""
	return title(int(s[0])) if int(s[0]) >= 0 else "%s 화장실" % FLOORS[int(s[2])]


# --- 짓기 -------------------------------------------------------------------------------------------

static func _walnut() -> StandardMaterial3D:
	return Floors._surf("wood", 0.9, 0.5, "wood_n", 0.35, "", Color("#6a4632"), 0.12)


static func _walnut_d() -> StandardMaterial3D:
	return Floors._surf("wood", 0.9, 0.55, "wood_n", 0.35, "", Color("#452d20"), 0.08)


static func _marble() -> StandardMaterial3D:
	return Floors._surf("marble", 0.834, 0.16, "", 1.0, "", Color("#f2f0ec"), 0.25)


static func _tile() -> StandardMaterial3D:
	return Floors._surf("marble", 0.834, 0.34, "", 1.0, "", Color("#e6e2da"), 0.1)


static func _stone() -> StandardMaterial3D:
	# 1.22: finer chips (the big ones looked like spots)
	return Floors._surf("terrazzo", 3.4, 0.28, "", 1.0, "", Color.WHITE, 0.2)


static func _white() -> StandardMaterial3D:
	return Mk.mat(Color("#f8f8f6"), 0.14)


static func _black() -> StandardMaterial3D:
	return Mk.mat(Color("#191a1c"), 0.42, 0.35)


## 한 상자를 X · Y · |Z| 범위로. s: 어느 쪽 화장실인지 (1, -1).
func _bx(b: Node3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, s: float, m: Material) -> MeshInstance3D:
	return Mk.box(b, Vector3(x1 - x0, y1 - y0, z1 - z0), Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, s * (z0 + z1) / 2.0), m)


func _solid(f: int, x0: float, x1: float, z0: float, z1: float, h := 2.5) -> StaticBody3D:
	return fl._block(Vector3(x1 - x0, h, absf(z1 - z0)), xf(f) * Vector3((x0 + x1) / 2.0, h / 2.0, (z0 + z1) / 2.0), float(AT[f][1]))


func _touch(f: int, id: String, size: Vector3, at: Vector3) -> void:
	fl._usable(id, size, xf(f) * at, float(AT[f][1]))


func _floor(f: int) -> void:
	var n := Node3D.new()
	n.transform = xf(f)
	add_child(n)
	floors.append(n)
	var short := f == 0
	if not _sh_foyer.has(short):
		var b := Node3D.new()
		_foyer(b, short)
		_sh_foyer[short] = Mk.merge(b).mesh
		b.free()
	var fm := MeshInstance3D.new()
	fm.mesh = _sh_foyer[short]
	n.add_child(fm)
	var lamp := Mk.glow(Color("#fff1da"), 2.4)
	for z in [-1.1, 0.0, 1.1]:
		Mk.cyl(n, 0.05, 0.004, Vector3(0.6, 2.496, z), lamp, Vector3.ZERO, -1.0, 20)
	_lamp(n, Vector3(0.5, 2.2, 0.0), 2.8, 1.0)
	_signs(n, short)
	for g in 2:
		_room(f, g, n)
		_screen(f, g, rooms[f * 2 + g].node)
	# 막는 것: 앞방의 벽, 가운데 벽과 세면대, 바깥 벽
	for s in [-1.0, 1.0]:
		_solid(f, 1.3, 1.4, s * 1.5, s * 3.15)
		_solid(f, 1.3, 5.2, s * 3.05, s * 3.25)
		if not (short and s > 0.0):
			_solid(f, -0.1, 1.4, s * 1.7, s * 1.85)
	_solid(f, 1.3, 1.4, -0.7, 0.7)
	_solid(f, 5.0, 5.2, -3.15, 3.15)
	_solid(f, 1.4, 5.0, -0.62, 0.62)
	if short:
		_solid(f, -0.2, 0.0, -1.8, 1.7)
		_solid(f, 0.0, 0.27, 1.68, 1.85)
		_solid(f, 1.09, 1.4, 1.68, 1.85)
	fl._set_layer(n, Floors.SU_LAYER)


func _lamp(n: Node3D, at: Vector3, r: float, e: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = r
	l.light_energy = e
	l.light_color = Color("#fff0dc")
	l.light_cull_mask = Floors.SU_LAYER | Floors.SU_LIT | Mirror.LAYER_FP | Mirror.LAYER_REC | Mirror.LAYER_SELF
	n.add_child(l)
	fl._su_lights.append(l)
	return l


## 앞방: 대리석 바닥, 호두나무 벽, 어두운 천장. short: 옆에서 들어온다 (1층), 아니면 앞에서.
func _foyer(b: Node3D, short: bool) -> void:
	var wood := _walnut()
	var dark := _walnut_d()
	var black := _black()
	var tile := _tile()
	var core := Mk.mat(Color("#cfc9be"), 0.85)
	Mk.box(b, Vector3(1.4, 0.02, 3.4), Vector3(0.7, -0.01, 0), _marble())
	# (벽 속에서 끝난다: 1.19.0 전에는 끝이 가게 벽의 겉과 한 면이라 간판 위에 줄로 보였다)
	Mk.box(b, Vector3(1.44, 0.06, 3.5), Vector3(0.68, 2.53, 0), Mk.mat(Color("#e8e5de"), 0.85))
	# 문 위로 낮춘 천장
	Mk.box(b, Vector3(0.34, 0.1, 3.4), Vector3(1.13, 2.45, 0), dark)
	for s: float in [-1.0, 1.0]:
		if not (short and s > 0.0):
			_bx(b, -0.02, 1.3, 0.0, 2.5, 1.7, 1.8, s, tile)
			_bx(b, 0.015, 1.284, 0.0, 0.08, 1.685, 1.7, s, black)
		# 두 화장실과 나누는 벽, 문은 이 벽 속으로 미끄러져 들어간다
		_bx(b, 1.3, 1.4, 0.0, 2.5, 1.5, 3.15, s, core)
		_bx(b, 1.3, 1.4, 2.1, 2.5, 0.7, 1.5, s, core)
		_bx(b, 1.284, 1.3, 0.08, 2.4, 1.522, 1.7, s, wood)
		_bx(b, 1.284, 1.3, 2.122, 2.4, 0.678, 1.522, s, dark)
		# 문틀은 벽이 뚫린 자리보다 안으로 들어와 선다 (1.21.1: 벽의 끝과 한 면이면 흰 줄이 비친다)
		for z: Array in [[0.678, 0.722], [1.478, 1.522]]:
			_bx(b, 1.268, 1.42, 0.0, 2.078, z[0], z[1], s, black)
		_bx(b, 1.268, 1.42, 2.078, 2.122, 0.678, 1.522, s, black)
		_bx(b, 1.275, 1.3, 0.0, 0.08, 1.522, 1.7, s, black)
		# 문 앞의 노란 점자 블록
		_bx(b, 0.95, 1.2, 0.0, 0.005, 0.8, 1.4, s, Mk.mat(Color("#d9b43a"), 0.7))
		for gx in 4:
			for gz in 9:
				Mk.cyl(b, 0.011, 0.004, Vector3(0.982 + gx * 0.062, 0.006, s * (0.835 + gz * 0.066)), Mk.mat(Color("#c9a32e"), 0.7), Vector3.ZERO, 0.009, 8)
	Mk.box(b, Vector3(0.1, 2.5, 1.4), Vector3(1.35, 1.25, 0), core)
	Mk.box(b, Vector3(0.016, 2.32, 1.356), Vector3(1.292, 1.24, 0), wood)
	Mk.box(b, Vector3(0.026, 0.08, 1.356), Vector3(1.287, 0.04, 0), black)
	# 세로로 홈을 낸 나무 띠
	for e: Array in [[-0.672, 2], [0.36, 1], [0.618, 2]]:
		for q in int(e[1]):
			Mk.cyl(b, 0.011, 2.32, Vector3(1.284, 1.24, float(e[0]) + 0.012 + q * 0.026), dark, Vector3.ZERO, -1.0, 10)
	if short:
		Mk.box(b, Vector3(0.1, 2.5, 3.4), Vector3(-0.05, 1.25, 0.0), tile)
		_bx(b, 0.0, 0.015, 0.0, 0.08, -1.7, 1.685, 1.0, black)
		# 가게 벽 뒤쪽, 들어오는 문 양옆
		_bx(b, 0.0, 0.25, 0.0, 2.5, 1.685, 1.7, 1.0, tile)
		_bx(b, 1.11, 1.275, 0.0, 2.5, 1.685, 1.7, 1.0, tile)
		_bx(b, 0.25, 1.11, 2.13, 2.5, 1.685, 1.7, 1.0, tile)
	else:
		for s: float in [-1.0, 1.0]:
			_bx(b, 0.0, 0.015, 0.0, 2.5, 0.43, 1.7, s, tile)
			_bx(b, 0.015, 0.03, 0.0, 0.08, 0.43, 1.685, s, black)
		_bx(b, 0.0, 0.015, 2.13, 2.5, -0.43, 0.43, 1.0, tile)
	# 벽을 지나는 문틀
	var e := Node3D.new()
	b.add_child(e)
	if short:
		e.position = Vector3(0.68, 0, 1.8)
	else:
		e.position = Vector3(-0.1, 0, 0)
		e.rotation_degrees.y = -90.0
	for q: float in [-0.415, 0.415]:
		Mk.box(e, Vector3(0.03, 2.13, 0.145), Vector3(q, 1.065, -0.0525), black)
	Mk.box(e, Vector3(0.8, 0.03, 0.145), Vector3(0, 2.115, -0.0525), black)
	# 1.22: 문턱 돌은 바깥 바닥보다 3 mm 높다 (0.5 mm였을 때 매장 바닥과 번갈아 깜빡였다)
	Mk.box(e, Vector3(0.8, 0.02, 0.1), Vector3(0, -0.007, -0.05), _marble())
	# 손 소독제 거치대
	var c := Vector3(0.2, 0, -1.48)
	Mk.cyl(b, 0.11, 0.015, c + Vector3(0, 0.0075, 0), black, Vector3.ZERO, -1.0, 28)
	Mk.cyl(b, 0.014, 0.98, c + Vector3(0, 0.49, 0), Mk.chrome(), Vector3.ZERO, -1.0, 16)
	Mk.soft(b, Vector3(0.12, 0.24, 0.1), c + Vector3(0.0, 1.08, 0), _white(), 0.02)
	Mk.box(b, Vector3(0.004, 0.09, 0.05), c + Vector3(0.062, 1.11, 0), Mk.mat(Color("#8fb8d8"), 0.2))
	Mk.box(b, Vector3(0.11, 0.012, 0.09), c + Vector3(0.03, 0.9, 0), black)


## 문 위의 안내판: 앞방 안의 남자 · 여자, 바깥의 화장실.
func _signs(n: Node3D, short: bool) -> void:
	var lit := Mk.glow(Color("#fdfbf4"), 0.9)
	for g in 2:
		var s := 1.0 if g == 0 else -1.0
		var h := Node3D.new()
		h.position = Vector3(1.262, 2.255, s * 1.1)
		h.rotation_degrees.y = -90.0
		n.add_child(h)
		Mk.box(h, Vector3(0.62, 0.17, 0.03), Vector3(0, 0, 0), Mk.mat(MEN if g == 0 else WOMEN, 0.5))
		person(h, g, Vector3(-0.225, 0.004, 0.0165), 0.12, lit)
		fl._text(h, "%s 화장실" % KIND[g], Vector3(0.045, 0.002, 0.0165), 120, Color("#fdfbf4"), Mk.font_b, 0.0006, 0.0, false)
	var o := Node3D.new()
	if short:
		o.position = Vector3(0.68, 2.3, 1.815)
	else:
		o.position = Vector3(-0.115, 2.3, 0)
		o.rotation_degrees.y = -90.0
	n.add_child(o)
	Mk.box(o, Vector3(0.74, 0.2, 0.03), Vector3.ZERO, Mk.mat(Color("#26292d"), 0.5))
	# 1.22: 안에서 보는 순서와 같게 여자가 왼쪽, 남자가 오른쪽
	person(o, 1, Vector3(-0.285, 0.004, 0.0165), 0.14, Mk.glow(Color("#f0a0ac"), 1.0))
	Mk.box(o, Vector3(0.004, 0.13, 0.002), Vector3(-0.225, 0, 0.0155), lit)
	person(o, 0, Vector3(-0.165, 0.004, 0.0165), 0.14, Mk.glow(Color("#8fb6e6"), 1.0))
	fl._text(o, "화장실", Vector3(0.1, 0.002, 0.0165), 150, Color("#fdfbf4"), Mk.font_b, 0.0006, 0.0, false)


## 사람 그림: 동그란 머리, 어깨가 둥근 몸, 몸에서 조금 떨어진 두 팔, 두 다리 (여자는 치마).
## 공공 안내 그림처럼 조각 사이에 가는 틈을 둔다. h: 키.
func person(p: Node3D, g: int, at: Vector3, h: float, m: Material) -> void:
	var r := Node3D.new()
	r.position = at
	r.scale = Vector3(h, h, 0.004)
	p.add_child(r)
	Mk.cyl(r, 0.105, 0.5, Vector3(0, 0.395, 0), m, Vector3(90, 0, 0), -1.0, 28)
	if g == 0:
		Mk.part(r, Goods.extrude(Hvac._rounded(0.27, 0.36, 0.06), 0.5), Vector3(0, 0.085, 0), m)
		for x in [-0.187, 0.187]:
			Mk.part(r, Goods.extrude(Hvac._rounded(0.068, 0.31, 0.034), 0.5), Vector3(x, 0.09, 0), m)
		for x in [-0.068, 0.068]:
			Mk.part(r, Goods.extrude(Hvac._rounded(0.12, 0.42, 0.04), 0.5), Vector3(x, -0.315, 0), m)
	else:
		var top := 0.265
		var bot := -0.17
		Mk.part(r, Goods.extrude(PackedVector2Array([Vector2(-0.1, top), Vector2(-0.24, bot), Vector2(0.24, bot), Vector2(0.1, top)]), 0.5), Vector3.ZERO, m)
		# 팔: 치마 옆선과 나란히, 가는 틈을 두고
		for sx: float in [-1.0, 1.0]:
			var d := Vector2(0.14, bot - top).normalized()
			var nrm := Vector2(-d.y, d.x)
			var a := Vector2(0.1, top - 0.012) + nrm * 0.016
			var b := a + d * 0.27
			var arm := PackedVector2Array([a, b, b + nrm * 0.062, a + nrm * 0.062 + Vector2(0, -0.01)])
			for i in arm.size():
				arm[i].x *= sx
			if sx < 0.0:
				arm.reverse()
			Mk.part(r, Goods.extrude(arm, 0.5), Vector3.ZERO, m)
		for x in [-0.068, 0.068]:
			Mk.part(r, Goods.extrude(Hvac._rounded(0.095, 0.33, 0.04), 0.5), Vector3(x, -0.345, 0), m)


# --- 화장실 하나 --------------------------------------------------------------------------------------

func _room(f: int, g: int, n: Node3D) -> void:
	var i := f * 2 + g
	var R: Dictionary = rooms[i]
	var s := 1.0 if g == 0 else -1.0
	var r := Node3D.new()
	n.add_child(r)
	R.node = r
	if _sh_room[g] == null:
		var b := Node3D.new()
		_inside(b, g, s)
		_sh_room[g] = Mk.merge(b).mesh
		b.free()
	var rm := MeshInstance3D.new()
	rm.mesh = _sh_room[g]
	r.add_child(rm)
	# 불: 거울 위와 천장, 아무도 없으면 어두워진다
	var lm := Mk.glow(Color("#fff1da"), 3.0).duplicate() as StandardMaterial3D
	R.lamp = lm
	var lb := Node3D.new()
	r.add_child(lb)
	for x: float in SINKS:
		Mk.cyl(lb, 0.045, 0.004, Vector3(x, 2.244, s * 0.5), lm, Vector3.ZERO, -1.0, 20)
	for x in [2.0, 3.2, 4.4]:
		Mk.cyl(lb, 0.055, 0.004, Vector3(x, 2.496, s * 1.3), lm, Vector3.ZERO, -1.0, 20)
	for x: float in STALLS[g]:
		Mk.cyl(lb, 0.05, 0.004, Vector3(x + 0.6, 2.496, s * 2.35), lm, Vector3.ZERO, -1.0, 20)
	for x in [1.632, 2.538, 2.812, 3.688, 3.962, 4.757]:
		Mk.box(lb, Vector3(0.01, 1.24, 0.012), Vector3(x, 1.6, s * 0.1), lm)
	Mk.box(lb, Vector3(3.56, 0.012, 0.012), Vector3(3.2, 2.262, s * 0.885), lm)
	Mk.box(lb, Vector3(3.5, 0.01, 0.01), Vector3(3.2, 0.094, s * 0.49), lm)
	Mk.merge(lb)
	R.omni = [_lamp(r, Vector3(2.3, 2.0, s * 1.05), 3.0, 0.8), _lamp(r, Vector3(4.2, 2.0, s * 1.05), 3.0, 0.8), _lamp(r, Vector3(3.4, 2.3, s * 2.35), 2.6, 0.45)]
	# 긴 거울 하나가 기둥 뒤로 이어진다
	var mir := Mirror.make(r, Vector2(3.3, 1.25), Vector3(3.2, 1.6, s * 0.078), 0.0 if s > 0.0 else 180.0)
	mir.reach = 3.6
	R.mirror = mir
	# 문: 뿌연 유리 한 장, 사람이 오면 벽 속으로 들어간다
	if _glass_m == null:
		_glass_m = Mk.mat(Color("#d7dfe0"), 0.5).duplicate() as StandardMaterial3D
		_glass_m.emission_enabled = true
		_glass_m.emission = Color("#c8d2d2")
		_glass_m.emission_energy_multiplier = 0.22
	var d := Node3D.new()
	d.position = Vector3(1.35, 0, s * 1.1)
	n.add_child(d)
	Mk.box(d, Vector3(0.024, 2.06, 0.79), Vector3(0, 1.045, 0), _glass_m)
	for y in [0.03, 2.06]:
		Mk.box(d, Vector3(0.032, 0.04, 0.8), Vector3(0, y, 0), _black())
	for q: float in [-1.0, 1.0]:
		Mk.box(d, Vector3(0.032, 1.99, 0.03), Vector3(0, 1.045, q * 0.385), _black())
		var ph := Node3D.new()
		ph.position = Vector3(q * 0.0125, 1.5, 0)
		ph.rotation_degrees.y = q * 90.0
		d.add_child(ph)
		person(ph, g, Vector3(0, 0, 0.001), 0.34, Mk.mat(MEN if g == 0 else WOMEN, 0.5))
		Mk.box(d, Vector3(0.006, 0.34, 0.022), Vector3(q * 0.015, 1.05, -s * 0.33), Mk.chrome())
	Mk.merge(d)
	R.leaf = d
	# 세면대: 물줄기와 손 씻는 자리
	for k in SINKS.size():
		var x: float = SINKS[k]
		var w := Mk.cyl(r, 0.0055, 0.3, Vector3(x, 0.878, s * 0.262), Mk.glass(Color(0.85, 0.93, 1.0, 0.5)), Vector3.ZERO, 0.007, 10)
		w.visible = false
		(R.sinks as Array).append(w)
		_touch(f, "wc_sink:%d:%d" % [i, k], Vector3(0.62, 0.36, 0.36), Vector3(x, 0.98, s * 0.36))
	for q in 2:
		_touch(f, "wc_towel:%d:%d" % [i, q], Vector3(0.24, 0.34, 0.16), Vector3([2.675, 3.825][q], 1.36, s * 0.22))
	_touch(f, "wc_dry:%d" % i, Vector3(0.22, 0.4, 0.3), Vector3(4.9, 1.14, s * 1.12))
	var st: Array = STALLS[g]
	for k in st.size():
		_stall(f, i, k, float(st[k]), s, r)
	if g == 0:
		_solid(f, 1.4, 2.6, s * 2.72, s * 3.05, 1.3)
		for x: float in [2.0, 2.56]:
			_solid(f, x - 0.02, x + 0.02, s * 2.6, s * 2.72, 1.5)
	_solid(f, 4.7, 5.0, s * 0.95, s * 1.29, 0.7)
	# 천장의 새 환풍기
	var was := fl.hvac.get_child_count()
	fl.hvac._vent(4 + i, xf(f) * Vector3(3.2, 2.499, s * 1.28), float(AT[f][1]), -13.0)
	R.vent = fl.hvac.get_child(was)
	fl._set_layer(R.vent, Floors.SU_LAYER)
	var snd := AudioStreamPlayer3D.new()
	snd.bus = "Sfx"
	snd.unit_size = 2.2
	snd.max_distance = 9.0
	snd.position = Vector3(3.2, 1.2, s * 1.6)
	n.add_child(snd)
	R.snd = snd


func _stall(f: int, i: int, k: int, x: float, s: float, r: Node3D) -> void:
	var lamp := Mk.glow(Color("#39d07e"), 2.4).duplicate() as StandardMaterial3D
	var lf := Node3D.new()
	lf.position = Vector3(x + 0.33, 0, s * (ZF + 0.036))
	r.add_child(lf)
	Mk.box(lf, Vector3(0.6, 1.99, 0.024), Vector3(0, 1.015, 0), _walnut())
	for q: float in [-1.0, 1.0]:
		Mk.box(lf, Vector3(0.02, 0.26, 0.006), Vector3(-0.25, 1.05, q * 0.0135), Mk.chrome())
	Mk.merge(lf)
	Mk.box(r, Vector3(0.2, 0.024, 0.006), Vector3(x + 0.33, 2.065, s * (ZF - 0.018)), lamp)
	var face := 180.0 if s > 0.0 else 0.0
	fl._text(r, str(k + 1), Vector3(x + 0.91, 1.56, s * (ZF - 0.0165)), 200, Color("#e9ddc8"), Mk.font_b, 0.0008, face)
	var lx := maxf(x + 0.016, X0 + 0.011)
	fl._text(r, "비상벨", Vector3(lx + 0.0165, 0.905, s * 2.62), 46, Color("#b3241c"), Mk.font_b, 0.0005, 90.0)
	# 변기 뚜껑: 들어오면 열리고, 나가면 닫힌다
	var lid := Node3D.new()
	lid.position = Vector3(x + 0.6, 0.458, s * 2.79)
	lid.rotation_degrees.y = 0.0 if s > 0.0 else 180.0
	r.add_child(lid)
	var el := PackedVector2Array()
	for q in 28:
		el.append(Vector2(cos(TAU * q / 28.0) * 0.19, sin(TAU * q / 28.0) * 0.235))
	Mk.part(lid, Goods.extrude(el, 0.018), Vector3(0, 0.0, -0.225), _white(), Vector3(90, 0, 0))
	Mk.merge(lid)
	var blk := _solid(f, x + 0.04, x + 0.62, s * (ZF - 0.02), s * (ZF + 0.06), 2.0)
	blk.collision_layer = 0
	_solid(f, x + 0.62, x + 1.2, s * (ZF - 0.02), s * (ZF + 0.05), 2.1)
	_solid(f, x - 0.02, x + 0.02, s * ZF, s * ZO, 2.1)
	_solid(f, x + 0.38, x + 0.82, s * 2.38, s * 3.05, 0.5)
	var id := "wc_door:%d:%d" % [i, k]
	_touch(f, id, Vector3(0.58, 2.0, 0.1), Vector3(x + 0.33, 1.0, s * (ZF + 0.02)))
	var du: StaticBody3D = fl.usables[id]
	du.collision_layer = 0
	_touch(f, id + ":b", Vector3(0.56, 1.0, 0.1), Vector3(x + 0.91, 1.1, s * (ZF + 0.02)))
	_touch(f, "wc_bell:%d:%d" % [i, k], Vector3(0.1, 0.16, 0.14), Vector3(x + 0.06, 0.86, s * 2.62))
	_touch(f, "wc_flush:%d:%d" % [i, k], Vector3(0.24, 0.2, 0.1), Vector3(x + 0.6, 0.98, s * 2.89))
	(rooms[i].stalls as Array).append({"leaf": lf, "x": lf.position.x, "lamp": lamp, "lid": lid, "blk": blk, "use": du,
		"shut": 0.0, "want": false, "who": "", "t": 0.0, "in": false, "guest": false, "empty": 0.0})


## 화장실 안의 움직이지 않는 것들. 남자 · 여자 것을 하나씩 만들어 네 층이 같이 쓴다.
func _inside(b: Node3D, g: int, s: float) -> void:
	var wood := _walnut()
	var black := _black()
	var tile := _tile()
	var stone := _stone()
	var white := _white()
	var chrome := Mk.chrome()
	_bx(b, X0, X1, -0.02, 0.0, 0.0, ZO, s, _marble())
	_bx(b, 1.3, 5.1, 2.5, 2.56, 0.0, 3.15, s, Mk.mat(Color("#ece9e2"), 0.85))
	_bx(b, X0, X1, 0.0, 2.5, 0.0, 0.05, s, Mk.mat(Color("#8c857b"), 0.8))
	_bx(b, X0, 5.1, 0.0, 2.5, ZO, 3.15, s, tile)
	_bx(b, X1, 5.1, 0.0, 2.5, 0.0, ZO, s, tile)
	# 문이 있는 벽의 안쪽
	_bx(b, 1.4, 1.41, 0.0, 2.5, 0.05, 0.678, s, tile)
	_bx(b, 1.4, 1.41, 0.0, 2.5, 1.522, ZO, s, tile)
	_bx(b, 1.4, 1.41, 2.122, 2.5, 0.678, 1.522, s, tile)
	_bx(b, 1.41, 1.425, 0.0, 0.08, 1.522, ZO if g == 0 else ZF - 0.015, s, black)
	_bx(b, 4.985, 5.0, 0.0, 0.08, 0.6, ZF - 0.015, s, black)
	_vanity(b, s, wood, _walnut_d(), black, stone, white, chrome)
	# 칸막이
	var st: Array = STALLS[g]
	for k in st.size():
		var x: float = st[k]
		if not (g == 1 and k == 0):
			_bx(b, x - 0.015, x + 0.015, 0.02, 2.1, ZF + 0.015, ZO, s, wood)
		_bx(b, x, x + 0.04, 0.0, 2.1, ZF - 0.015, ZF + 0.015, s, wood)
		_bx(b, x + 0.62, x + SW, 0.02, 2.1, ZF - 0.015, ZF + 0.015, s, wood)
		_bx(b, x + 0.04, x + 0.62, 2.03, 2.1, ZF - 0.015, ZF + 0.015, s, wood)
		_bx(b, x, x + SW, 2.1, 2.13, ZF - 0.022, ZF + 0.05, s, black)
		_bx(b, x + 0.62, x + SW, 0.0, 0.02, ZF - 0.01, ZF + 0.01, s, black)
		_toilet(b, x, s, stone, white, chrome, black)
	if g == 0:
		_urinals(b, s, wood, white, chrome, black)
	# 끝 벽: 손 건조기, 그 아래 휴지통
	var dz := 1.12
	Mk.soft(b, Vector3(0.13, 0.32, 0.24), Vector3(4.935, 1.16, s * dz), Mk.mat(Color("#2b2d30"), 0.35, 0.4), 0.025)
	Mk.box(b, Vector3(0.004, 0.05, 0.16), Vector3(4.868, 1.23, s * dz), Mk.mat(Color("#0e1012"), 0.2))
	Mk.sph(b, 0.004, Vector3(4.867, 1.23, s * (dz + 0.06)), Mk.glow(Color("#5fb7ff"), 2.0), Vector3.ONE, 8)
	Mk.box(b, Vector3(0.07, 0.006, 0.17), Vector3(4.92, 0.998, s * dz), Mk.mat(Color("#0e1012"), 0.5))
	Mk.soft(b, Vector3(0.26, 0.66, 0.3), Vector3(4.85, 0.33, s * dz), black, 0.02)
	Mk.soft(b, Vector3(0.18, 0.012, 0.2), Vector3(4.85, 0.662, s * dz), Mk.mat(Color("#050506"), 0.8), 0.005)
	# 천장의 사람 감지 센서와 스피커
	Mk.cyl(b, 0.04, 0.018, Vector3(2.5, 2.491, s * 1.3), white, Vector3.ZERO, 0.046, 24)
	Mk.sph(b, 0.014, Vector3(2.5, 2.482, s * 1.3), Mk.mat(Color("#d7dbdd"), 0.3), Vector3(1, 0.6, 1), 14)
	Mk.cyl(b, 0.075, 0.006, Vector3(3.95, 2.497, s * 1.3), Mk.tex_mat(Mk.dots(Color("#ececea"), Color("#8b8d90")), 0.6, Vector3(3, 3, 1)), Vector3.ZERO, -1.0, 24)


## 세면대: 긴 테라조 판에 네모난 개수대 셋, 얇은 크롬 수전, 홈을 판 어두운 기둥, 낮춘 천장.
func _vanity(b: Node3D, s: float, wood: Material, dark: Material, black: Material, stone: Material, white: Material, chrome: Material) -> void:
	_bx(b, 1.41, X1, 0.84, 0.88, 0.05, 0.17, s, stone)
	_bx(b, 1.41, X1, 0.84, 0.88, 0.49, 0.6, s, stone)
	_bx(b, 1.41, X1, 0.7, 0.84, 0.56, 0.6, s, stone)
	var edge := 1.41
	for x: float in SINKS:
		_bx(b, edge, x - 0.25, 0.84, 0.88, 0.17, 0.49, s, stone)
		edge = x + 0.25
		_bx(b, x - 0.262, x + 0.262, 0.712, 0.722, 0.158, 0.502, s, white)
		for e: Array in [[x - 0.262, x - 0.25, 0.158, 0.502], [x + 0.25, x + 0.262, 0.158, 0.502], [x - 0.25, x + 0.25, 0.158, 0.17], [x - 0.25, x + 0.25, 0.49, 0.502]]:
			_bx(b, e[0], e[1], 0.722, 0.84, e[2], e[3], s, white)
		Mk.cyl(b, 0.026, 0.004, Vector3(x, 0.7235, s * 0.33), chrome, Vector3.ZERO, -1.0, 20)
		Mk.cyl(b, 0.016, 0.003, Vector3(x, 0.7255, s * 0.33), black, Vector3.ZERO, -1.0, 16)
		# 수전과 비누
		Mk.cyl(b, 0.021, 0.008, Vector3(x, 0.884, s * 0.115), chrome, Vector3.ZERO, -1.0, 20)
		Mk.tube(b, [Vector3(x, 0.88, s * 0.115), Vector3(x, 1.0, s * 0.115), Vector3(x, 1.035, s * 0.121), Vector3(x, 1.053, s * 0.146), Vector3(x, 1.05, s * 0.2), Vector3(x, 1.036, s * 0.262)], 0.0115, chrome)
		Mk.sph(b, 0.005, Vector3(x, 1.0, s * 0.1275), black, Vector3.ONE, 8)
		Mk.cyl(b, 0.016, 0.008, Vector3(x + 0.17, 0.884, s * 0.115), chrome, Vector3.ZERO, -1.0, 18)
		Mk.tube(b, [Vector3(x + 0.17, 0.88, s * 0.115), Vector3(x + 0.17, 0.95, s * 0.115), Vector3(x + 0.17, 0.968, s * 0.13), Vector3(x + 0.17, 0.968, s * 0.19)], 0.0075, chrome)
	_bx(b, edge, X1, 0.84, 0.88, 0.17, 0.49, s, stone)
	# 1.22: 판 아래 따뜻한 줄 조명, 판 위의 작은 화분 · 비누 · 휴지 상자
	_bx(b, 1.41, X1, 0.694, 0.699, 0.515, 0.555, s, Mk.glow(Color("#ffe2b8"), 1.4))
	var pot := Vector3(1.75, 0.88, s * 0.32)
	Mk.cyl(b, 0.05, 0.085, pot + Vector3(0, 0.0425, 0), Mk.mat(Color("#e9e5dc"), 0.5), Vector3.ZERO, 0.042, 20)
	Mk.cyl(b, 0.045, 0.006, pot + Vector3(0, 0.083, 0), Mk.mat(Color("#3b2a1f"), 1.0), Vector3.ZERO, -1.0, 16)
	var leafm := Mk.mat(Color("#6f9a6a"), 0.5)
	for k in 7:
		var a := k * TAU / 7.0
		var lf := Mk.sph(b, 0.028, pot + Vector3(cos(a) * 0.025, 0.1 + (k % 2) * 0.012, sin(a) * 0.025), leafm, Vector3(0.55, 1.0, 0.35), 10)
		lf.rotation = Vector3(sin(a) * 0.5, -a, cos(a) * 0.5)
	Mk.sph(b, 0.022, pot + Vector3(0, 0.12, 0), leafm, Vector3(0.6, 1.0, 0.6), 10)
	var bott := Vector3(4.6, 0.88, s * 0.3)
	for q in 2:
		var bp := bott + Vector3(q * 0.075, 0, q * s * 0.03)
		Mk.cyl(b, 0.027, 0.13, bp + Vector3(0, 0.065, 0), Mk.mat([Color("#b8763a"), Color("#f1eee8")][q], 0.25), Vector3.ZERO, -1.0, 18)
		Mk.cyl(b, 0.01, 0.03, bp + Vector3(0, 0.145, 0), black, Vector3.ZERO, -1.0, 10)
		Mk.box(b, Vector3(0.012, 0.008, 0.04), bp + Vector3(0, 0.162, s * 0.012), black)
	Mk.soft(b, Vector3(0.13, 0.075, 0.12), Vector3(3.0, 0.9175, s * 0.33), Mk.mat(Color("#f4f2ec"), 0.6), 0.008)
	Mk.box(b, Vector3(0.06, 0.002, 0.012), Vector3(3.0, 0.956, s * 0.33), Mk.mat(Color("#2b2723"), 0.8))
	Mk.box(b, Vector3(0.05, 0.03, 0.002), Vector3(3.0, 0.97, s * 0.33), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(80, 0, 0))
	# 판 아래: 호두나무 문짝, 안으로 들어간 검은 굽
	_bx(b, 1.41, X1, 0.1, 0.7, 0.05, 0.5, s, dark)
	_bx(b, 1.41, X1, 0.0, 0.1, 0.05, 0.43, s, black)
	for k in 6:
		_bx(b, 1.418 + k * 0.597, 1.418 + (k + 1) * 0.597 - 0.006, 0.125, 0.69, 0.5, 0.514, s, wood)
	_bx(b, 1.41, X1, 0.88, 0.975, 0.05, 0.07, s, stone)
	_bx(b, 1.41, X1, 2.225, 2.25, 0.05, 0.09, s, black)
	# 홈을 판 기둥 (가운데 둘, 끝에 반쪽 둘)
	for c: Array in [[2.675, 0.26], [3.825, 0.26], [1.5175, 0.215], [4.8825, 0.235]]:
		var x: float = c[0]
		var w: float = c[1]
		_bx(b, x - w / 2.0, x + w / 2.0, 0.88, 2.25, 0.05, 0.13, s, dark)
		var q := int(w / 0.0325)
		for j in q:
			Mk.cyl(b, 0.0145, 1.37, Vector3(x - w / 2.0 + (j + 0.5) * w / q, 1.565, s * 0.133), dark, Vector3.ZERO, -1.0, 12)
	# 가운데 기둥의 종이 타월
	for x: float in [2.675, 3.825]:
		Mk.soft(b, Vector3(0.2, 0.3, 0.09), Vector3(x, 1.4, s * 0.19), black, 0.01)
		Mk.box(b, Vector3(0.15, 0.012, 0.03), Vector3(x, 1.2545, s * 0.2), Mk.mat(Color("#060607"), 0.8))
		Mk.box(b, Vector3(0.11, 0.06, 0.002), Vector3(x, 1.225, s * 0.2), Mk.mat(Color("#fbfaf7"), 0.95), Vector3(6.0 * s, 0, 0))
		Mk.box(b, Vector3(0.014, 0.09, 0.002), Vector3(x + 0.07, 1.42, s * 0.2358), Mk.mat(Color("#d8dcdf"), 0.4))
	# 낮춘 천장
	_bx(b, 1.41, X1, 2.25, 2.5, 0.05, 0.88, s, dark)
	var rim := Mk.mat(Color("#c9ccce"), 0.3, 0.8)
	for x: float in SINKS:
		Mk.cyl(b, 0.056, 0.004, Vector3(x, 2.2485, s * 0.5), rim, Vector3.ZERO, -1.0, 24)


func _toilet(b: Node3D, x: float, s: float, stone: Material, white: Material, chrome: Material, black: Material) -> void:
	var c := x + 0.6
	# 물통을 숨긴 낮은 벽과 그 위 선반
	_bx(b, x + 0.015, x + SW - 0.015, 0.0, 1.12, 2.93, ZO, s, stone)
	_bx(b, x + 0.015, x + SW - 0.015, 1.12, 1.14, 2.9, ZO, s, stone)
	var bowl := [Vector2(0.0, 0.0), Vector2(0.105, 0.0), Vector2(0.11, 0.02), Vector2(0.108, 0.12), Vector2(0.135, 0.26), Vector2(0.175, 0.37), Vector2(0.185, 0.41),
		Vector2(0.18, 0.42), Vector2(0.15, 0.42), Vector2(0.142, 0.405), Vector2(0.125, 0.33), Vector2(0.085, 0.25), Vector2(0.0, 0.225)]
	Mk.part(b, Goods.lathe(bowl, 36), Vector3(c, 0, s * 2.575), white, Vector3.ZERO, Vector3(1, 1, 1.24))
	Mk.soft(b, Vector3(0.3, 0.4, 0.22), Vector3(c, 0.21, s * 2.83), white, 0.05)
	Mk.soft(b, Vector3(0.37, 0.05, 0.16), Vector3(c, 0.425, s * 2.85), white, 0.02)
	Mk.cyl(b, 0.1, 0.003, Vector3(c, 0.262, s * 2.575), Mk.mat(Color("#cfe3ec"), 0.05), Vector3.ZERO, -1.0, 28).scale = Vector3(1, 1, 1.24)
	var ring: Array = []
	for q in 36:
		ring.append(Vector3(c + cos(TAU * q / 36.0) * 0.162, 0.428, s * 2.575 + sin(TAU * q / 36.0) * 0.205))
	Mk.tube(b, ring, 0.019, white, true)
	# 물 내리는 판, 비데 리모컨
	Mk.box(b, Vector3(0.2, 0.12, 0.008), Vector3(c, 0.98, s * 2.926), chrome)
	for q: float in [-1.0, 1.0]:
		Mk.cyl(b, 0.032, 0.004, Vector3(c + q * 0.045, 0.98, s * 2.92), Mk.mat(Color("#dfe2e4"), 0.2, 0.7), Vector3(90, 0, 0), -1.0, 24)
	var rx := x + SW - 0.016
	if x + SW > X1 - 0.05:
		rx = X1
	Mk.soft(b, Vector3(0.018, 0.1, 0.24), Vector3(rx - 0.009, 0.86, s * 2.52), white, 0.006)
	for q in 4:
		Mk.cyl(b, 0.014, 0.004, Vector3(rx - 0.0195, 0.862, s * (2.445 + q * 0.05)), Mk.mat([Color("#c94f42"), Color("#4d86b8"), Color("#4d86b8"), Color("#8b9298")][q], 0.5), Vector3(0, 0, 90), -1.0, 16)
	# 두루마리 휴지
	Mk.soft(b, Vector3(0.11, 0.012, 0.15), Vector3(rx - 0.055, 0.745, s * 2.52), chrome, 0.004)
	Mk.cyl(b, 0.05, 0.105, Vector3(rx - 0.06, 0.68, s * 2.52), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(90, 0, 0), -1.0, 24)
	Mk.cyl(b, 0.019, 0.108, Vector3(rx - 0.06, 0.68, s * 2.52), Mk.mat(Color("#b59a78"), 0.9), Vector3(90, 0, 0), -1.0, 16)
	Mk.box(b, Vector3(0.001, 0.07, 0.1), Vector3(rx - 0.11, 0.645, s * 2.52), Mk.mat(Color("#fbfaf6"), 0.95))
	# 비상벨
	var lx := maxf(x + 0.016, X0 + 0.011)
	Mk.soft(b, Vector3(0.016, 0.13, 0.1), Vector3(lx + 0.007, 0.87, s * 2.62), Mk.mat(Color("#f4f3ee"), 0.4), 0.005)
	Mk.cyl(b, 0.026, 0.014, Vector3(lx + 0.02, 0.85, s * 2.62), Mk.mat(Color("#d02b22"), 0.35), Vector3(0, 0, 90), -1.0, 22)
	# 옷걸이와 작은 휴지통
	Mk.cyl(b, 0.018, 0.006, Vector3(lx + 0.003, 1.65, s * 2.2), chrome, Vector3(0, 0, 90), -1.0, 16)
	Mk.cyl(b, 0.006, 0.05, Vector3(lx + 0.028, 1.65, s * 2.2), chrome, Vector3(0, 0, 90), -1.0, 10)
	Mk.sph(b, 0.01, Vector3(lx + 0.055, 1.65, s * 2.2), chrome, Vector3.ONE, 10)
	Mk.cyl(b, 0.085, 0.24, Vector3(x + SW - 0.14, 0.12, s * 2.78), black, Vector3.ZERO, 0.092, 24)
	Mk.cyl(b, 0.093, 0.012, Vector3(x + SW - 0.14, 0.246, s * 2.78), chrome, Vector3.ZERO, -1.0, 24)


func _urinals(b: Node3D, s: float, wood: Material, white: Material, chrome: Material, black: Material) -> void:
	_bx(b, 1.41, 2.585, 1.2, 1.22, 2.98, ZO, s, wood)
	for x: float in URINALS:
		Mk.soft(b, Vector3(0.36, 0.74, 0.07), Vector3(x, 0.78, s * 3.018), white, 0.03)
		var bowl := [Vector2(0.0, 0.0), Vector2(0.05, 0.004), Vector2(0.11, 0.04), Vector2(0.155, 0.12), Vector2(0.168, 0.21), Vector2(0.163, 0.22), Vector2(0.148, 0.215), Vector2(0.135, 0.13), Vector2(0.09, 0.07), Vector2(0.0, 0.05)]
		Mk.part(b, Goods.lathe(bowl, 32), Vector3(x, 0.4, s * 2.92), white, Vector3.ZERO, Vector3(1.0, 1.0, 1.12))
		for q: float in [-1.0, 1.0]:
			Mk.soft(b, Vector3(0.034, 0.56, 0.15), Vector3(x + q * 0.158, 0.85, s * 2.965), white, 0.015)
		Mk.cyl(b, 0.02, 0.003, Vector3(x, 0.456, s * 2.92), chrome, Vector3.ZERO, -1.0, 16)
		Mk.box(b, Vector3(0.11, 0.07, 0.016), Vector3(x, 1.32, s * 3.042), chrome)
		Mk.cyl(b, 0.012, 0.004, Vector3(x, 1.32, s * 3.032), black, Vector3(90, 0, 0), -1.0, 16)
	for x: float in [2.0, 2.56]:
		_bx(b, x - 0.012, x + 0.012, 0.45, 1.5, 2.62, ZO, s, wood)


# --- 안내판 -----------------------------------------------------------------------------------------

## 화장실 안쪽, 들어가면 마주 보이는 끝 벽의 손 건조기 위 (1.19.0: 앞방에 있던 것을 안으로 옮겼다)
func _screen(f: int, g: int, n: Node3D) -> void:
	var h := Node3D.new()
	h.position = Vector3(X1, 1.72, 1.12 if g == 0 else -1.12)
	h.rotation_degrees.y = -90.0
	n.add_child(h)
	Mk.soft(h, Vector3(0.92, 0.59, 0.03), Vector3(0, 0, 0.015), _black(), 0.01)
	var vp := SubViewport.new()
	vp.size = Vector2i(SCR * 0.8)
	vp.size_2d_override = Vector2i(SCR)
	vp.size_2d_override_stretch = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var cv := Control.new()
	cv.size = SCR
	vp.add_child(cv)
	cv.draw.connect(_draw_floor.bind(cv, f, g))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	# 손님 눈높이보다 조금 위라 살짝 어둡게 (불 켜진 방에서 눈부시지 않게)
	m.albedo_color = Color(0.94, 0.94, 0.94)
	var q := QuadMesh.new()
	q.size = Vector2(0.89, 0.556)
	var mi := Mk.part(h, q, Vector3(0, 0, 0.0308), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scr.append({"vp": vp, "cv": cv, "sig": ""})


func _s(cv: Control, at: Vector2, t: String, px: int, c: Color, al := 0) -> void:
	var w := Mk.font_b.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	cv.draw_string(Mk.font_b, at - Vector2([0.0, w / 2.0, w][al], 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


## 1.19.0: 휴게소 화장실 안내판처럼. 왼쪽은 빈자리 · 사용 중 · 비품, 오른쪽은 그 층 화장실의 지도다.
## 빈 칸은 초록, 쓰는 칸은 주황, 비상벨이 울리는 칸은 빨간 경고등이 깜빡인다. 화면을 보고 섰을 때의 방향과 같게 그린다
## (왼쪽이 여자, 오른쪽이 남자, 위가 안쪽).
const B_BG := Color("#15181c")
const B_LINE := Color("#3b4249")
const B_OK := Color("#39c46d")
const B_USE := Color("#f39a2b")
const B_RED := Color("#ef4637")
const B_YEL := Color("#f5c842")
const MAP_O := Vector2(806, 700)
const MAP_K := 112.0
## 안내판 앞에 선 사람의 자리 (x 안쪽으로)
const ME_X := 4.2


## 지도 위의 자리: x 안쪽으로, z 옆으로 (m)
func _mp(x: float, z: float) -> Vector2:
	return MAP_O + Vector2(z * MAP_K, -x * MAP_K)


func _mr(cv: Control, x0: float, x1: float, z0: float, z1: float, c: Color, fill := true, w := 2.0) -> Rect2:
	var r := Rect2(_mp(x1, minf(z0, z1)), Vector2(absf(z1 - z0), x1 - x0) * MAP_K)
	cv.draw_rect(r, c, fill, -1.0 if fill else w)
	return r


func _draw_floor(cv: Control, f: int, me_g: int) -> void:
	var blink := int(_t * 2.0) % 2 == 0
	cv.draw_rect(Rect2(Vector2.ZERO, SCR), B_BG)
	# 왼쪽: 제목, 빈자리와 사용 중
	cv.draw_rect(Rect2(0, 0, 372, 104), Color("#b3261e"))
	_s(cv, Vector2(24, 40), "골목 뽑기방", 24, Color(1, 1, 1, 0.85))
	_s(cv, Vector2(24, 86), "%s 화장실" % FLOORS[f], 42, Color.WHITE)
	var t := Time.get_time_dict_from_system()
	_s(cv, Vector2(352, 40), "%02d:%02d" % [t.hour, t.minute], 24, Color(1, 1, 1, 0.85), 2)
	cv.draw_line(Vector2(372, 0), Vector2(372, SCR.y), B_LINE, 2.0)
	for g in 2:
		var i := f * 2 + (1 - g)  # 여자 먼저
		var R: Dictionary = rooms[i]
		var y := 104.0 + g * 258.0
		var n: int = (R.stalls as Array).size()
		var left := vacant(i)
		var col := Color("#e0738c") if i % 2 == 1 else Color("#5c9be0")
		cv.draw_rect(Rect2(0, y, 372, 46), Color("#22272d"))
		cv.draw_rect(Rect2(0, y, 8, 46), col)
		_s(cv, Vector2(24, y + 34), KIND[i % 2], 28, Color.WHITE)
		_s(cv, Vector2(352, y + 33), "공기 %s · %d°" % [air(i), roundi(temp(i))], 20, Color("#a9b2ba"), 2)
		_s(cv, Vector2(24, y + 86), "빈자리", 25, Color("#dfe4e8"))
		_s(cv, Vector2(178, y + 102), str(left), 60, B_OK if left > 0 else Color("#6d757d"), 2)
		_s(cv, Vector2(212, y + 86), "사용 중", 25, Color("#dfe4e8"))
		_s(cv, Vector2(352, y + 102), str(n - left), 60, B_USE if n > left else Color("#6d757d"), 2)
		# 비품: 그림과 남은 양
		for q in 3:
			var key: String = ["paper", "soap", "towel"][q]
			var v := float(R[key])
			var c := B_OK if v >= 50.0 else (B_YEL if v >= 20.0 else B_RED)
			var at := Vector2(68 + q * 118, y + 160)
			_supply(cv, key, at, c)
			_s(cv, at + Vector2(0, 62), "%d%%" % int(v), 25, c, 1)
			_s(cv, at + Vector2(0, 86), ["휴지", "물비누", "종이 타월"][q], 17, Color("#a9b2ba"), 1)
	# 아래: 비상벨, 아니면 색이 뜻하는 것
	var rings: Array = []
	for g in 2:
		var i2 := f * 2 + (1 - g)
		if int(rooms[i2].bell) >= 0:
			rings.append("%s %s" % [KIND[i2 % 2], bell_word(i2)])
	if not rings.is_empty():
		cv.draw_rect(Rect2(0, 620, 372, 130), B_RED if blink else Color("#7d1d16"))
		_s(cv, Vector2(186, 670), "비상벨", 34, Color.WHITE, 1)
		var w := ", ".join(rings)
		var px := 25
		while px > 15 and Mk.font_b.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 350.0:
			px -= 1
		_s(cv, Vector2(186, 712), w, px, Color.WHITE, 1)
	else:
		cv.draw_line(Vector2(0, 620), Vector2(372, 620), B_LINE, 2.0)
		for q in 3:
			var c2: Color = [B_OK, B_YEL, B_RED][q]
			cv.draw_rect(Rect2(24, 642 + q * 33, 20, 20), c2)
			_s(cv, Vector2(54, 660 + q * 33), ["비품이 넉넉해요", "곧 모자랄 수 있어요", "모자라요"][q], 20, Color("#dfe4e8"))
	_draw_map(cv, f, blink, me_g)


## 비품 그림: 두루마리 휴지, 물비누 통, 종이 타월
func _supply(cv: Control, key: String, at: Vector2, c: Color) -> void:
	var dk := c.darkened(0.45)
	match key:
		"paper":
			cv.draw_rect(Rect2(at + Vector2(-22, -16), Vector2(40, 34)), c)
			_oval(cv, at + Vector2(18, 1), 9.0, 17.0, c)
			_oval(cv, at + Vector2(-22, 1), 9.0, 17.0, c.lightened(0.35))
			_oval(cv, at + Vector2(-22, 1), 3.5, 6.0, dk)
			cv.draw_rect(Rect2(at + Vector2(9, 12), Vector2(18, 20)), c.lightened(0.2))
		"soap":
			cv.draw_rect(Rect2(at + Vector2(-15, -6), Vector2(30, 36)), c)
			cv.draw_rect(Rect2(at + Vector2(-6, -16), Vector2(12, 10)), c.lightened(0.2))
			cv.draw_line(at + Vector2(0, -16), at + Vector2(0, -23), c, 4.0)
			cv.draw_line(at + Vector2(2, -23), at + Vector2(-18, -23), c, 5.0)
			cv.draw_line(at + Vector2(-17, -23), at + Vector2(-17, -15), c, 4.0)
			cv.draw_rect(Rect2(at + Vector2(-10, 4), Vector2(20, 14)), dk)
		"towel":
			cv.draw_rect(Rect2(at + Vector2(-22, -22), Vector2(44, 34)), c)
			cv.draw_rect(Rect2(at + Vector2(-14, 6), Vector2(28, 4)), dk)
			cv.draw_colored_polygon(PackedVector2Array([at + Vector2(-12, 10), at + Vector2(12, 10), at + Vector2(9, 30), at + Vector2(-3, 26), at + Vector2(-13, 30)]), c.lightened(0.35))


func _oval(cv: Control, at: Vector2, rx: float, ry: float, c: Color) -> void:
	var p := PackedVector2Array()
	for k in 24:
		p.append(at + Vector2(cos(TAU * k / 24.0) * rx, sin(TAU * k / 24.0) * ry))
	cv.draw_colored_polygon(p, c)


func _draw_map(cv: Control, f: int, blink: bool, me_g: int) -> void:
	var wall := Color("#8c959d")
	# 바닥: 앞방, 남자 · 여자 화장실
	_mr(cv, 0.0, 1.3, -1.9, 1.9, Color("#2a3036"))
	for g in 2:
		var s := 1.0 if g == 0 else -1.0
		_mr(cv, X0, X1, s * 0.03, s * ZO, Color("#1f3247") if g == 0 else Color("#3d2430"))
	for g in 2:
		var i := f * 2 + g
		var s := 1.0 if g == 0 else -1.0
		var R: Dictionary = rooms[i]
		# 세면대와 거울, 종이 타월
		_mr(cv, 1.5, X1 - 0.06, s * 0.07, s * 0.6, Color("#59636c"))
		for x: float in SINKS:
			var sp := _mp(x, s * 0.35)
			_oval(cv, sp, 17.0, 20.0, Color("#cfe6f5"))
			_oval(cv, sp, 10.0, 13.0, Color("#7fb6d8"))
		# 칸
		var st: Array = STALLS[g]
		for k in st.size():
			var x0: float = st[k]
			var used := str(R.stalls[k].who) != ""
			var bell := bool(R.bells[k])
			var c := B_USE if used else B_OK
			if bell:
				c = B_RED if blink else Color("#8f241b")
			var r := _mr(cv, x0 + 0.05, x0 + SW - 0.05, s * (ZF + 0.06), s * (ZO - 0.05), c)
			# 문 (칸의 통로 쪽)
			var d0 := _mp(x0 + 0.08, s * (ZF + 0.02))
			var d1 := _mp(x0 + 0.6, s * (ZF + 0.02))
			if used:
				cv.draw_line(d0, d1, Color.WHITE, 5.0)
			_toilet_mark(cv, r.get_center() + Vector2(s * 26.0, 0), s)
			_s(cv, r.get_center() + Vector2(-s * 38.0, 14), str(k + 1), 40, Color("#0f1215"), 1)
			if bell:
				_beacon(cv, Vector2(r.get_center().x - s * 4.0, r.position.y + 24), blink)
		if g == 0:
			# 소변기
			for q in URINALS.size():
				var up := _mp(URINALS[q], s * 2.86)
				cv.draw_rect(Rect2(up - Vector2(13, 17), Vector2(26, 34)), Color("#e9eef2"))
				_oval(cv, up - Vector2(5, 0), 7.0, 10.0, Color("#9fb4c2"))
		# 벽
		_mr(cv, X0, X1, s * 0.03, s * ZO, wall, false, 4.0)
		# 들어가는 문
		cv.draw_line(_mp(X0, s * 0.72), _mp(X0, s * 1.48), Color("#1c2126"), 9.0)
		var nm: String = KIND[g]
		_s(cv, _mp(0.66, s * 1.1) + Vector2(0, 10), nm, 34, Color("#7fb4ee") if g == 0 else Color("#ee8fa5"), 1)
		if g != me_g:
			continue
		# 가장 가까운 빈 칸까지의 길
		var go := -1
		for k in st.size():
			if str(R.stalls[k].who) == "" and not bool(R.bells[k]):
				go = k
				break
		if go >= 0:
			var xk := float(st[go]) + 0.33
			if absf(xk - ME_X) > 0.3:
				_path_mark(cv, [_mp(ME_X - 0.16 * signf(ME_X - xk), s * 1.12), _mp(xk, s * 1.12), _mp(xk, s * 1.56)])
			else:
				_path_mark(cv, [_mp(xk, s * 1.26), _mp(xk, s * 1.56)])
	_mr(cv, 0.0, 1.3, -1.9, 1.9, wall, false, 4.0)
	cv.draw_line(_mp(0.0, -0.45), _mp(0.0, 0.45), B_BG, 9.0)
	# 지금 있는 곳
	var me := _mp(ME_X, 1.12 if me_g == 0 else -1.12)
	cv.draw_circle(me + Vector2(0, -15), 13.0, B_RED)
	cv.draw_colored_polygon(PackedVector2Array([me + Vector2(-11, -8), me + Vector2(11, -8), me + Vector2(0, 11)]), B_RED)
	cv.draw_circle(me + Vector2(0, -15), 5.0, Color.WHITE)
	_s(cv, me + Vector2(0, -34), "현위치", 20, Color.WHITE, 1)
	# 색이 뜻하는 것
	for q in 3:
		var at := Vector2(404 + q * 124, 40)
		cv.draw_rect(Rect2(at - Vector2(0, 17), Vector2(22, 22)), [B_OK, B_USE, B_RED][q])
		_s(cv, at + Vector2(30, 2), ["비어 있음", "사용 중", "비상벨"][q], 20, Color("#dfe4e8"))


func _toilet_mark(cv: Control, at: Vector2, s: float) -> void:
	cv.draw_rect(Rect2(at + Vector2(s * 22.0 - 7.0, -17), Vector2(14, 34)), Color.WHITE)
	_oval(cv, at + Vector2(-s * 2.0, 0), 20.0, 14.0, Color.WHITE)
	_oval(cv, at + Vector2(-s * 3.0, 0), 13.0, 8.5, Color("#9fb4c2"))


func _beacon(cv: Control, at: Vector2, on: bool) -> void:
	var c := Color("#ffe36a") if on else Color("#ffffff")
	cv.draw_rect(Rect2(at + Vector2(-16, 8), Vector2(32, 7)), Color("#0f1215"))
	var p := PackedVector2Array()
	for k in 13:
		p.append(at + Vector2(-cos(PI * k / 12.0) * 12.0, 8.0 - sin(PI * k / 12.0) * 19.0))
	cv.draw_colored_polygon(p, c)
	if on:
		for a: float in [-150.0, -120.0, -90.0, -60.0, -30.0]:
			var d := Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a)))
			cv.draw_line(at + d * 19.0, at + d * 27.0, c, 3.0)


func _path_mark(cv: Control, pts: Array) -> void:
	var col := Color("#ffb347")
	for q in pts.size() - 1:
		cv.draw_dashed_line(pts[q], pts[q + 1], col, 5.0, 12.0)
	var a: Vector2 = pts[-1]
	var d := (a - (pts[-2] as Vector2)).normalized()
	var n := Vector2(-d.y, d.x)
	cv.draw_colored_polygon(PackedVector2Array([a + d * 12.0, a + n * 10.0 - d * 4.0, a - n * 10.0 - d * 4.0]), col)


## 지금 이 화장실에 있는 사람들, 칸까지 모두 (상황실 화면).
func who_in(i: int) -> String:
	var out: Array = []
	for k in (rooms[i].stalls as Array).size():
		var w := str(rooms[i].stalls[k].who)
		if w != "":
			out.append("%d번 %s" % [k + 1, w])
	for h in rooms[i].here:
		out.append(str(h[0]))
	return ", ".join(out)


func vacant(i: int) -> int:
	var n := 0
	for st in rooms[i].stalls:
		if str(st.who) == "":
			n += 1
	return n


func low(i: int) -> bool:
	var R: Dictionary = rooms[i]
	return minf(float(R.soap), minf(float(R.paper), float(R.towel))) < 20.0


func _stock_word(i: int) -> String:
	var R: Dictionary = rooms[i]
	return "물비누 %d%%   휴지 %d%%   종이 타월 %d%%" % [int(R.soap), int(R.paper), int(R.towel)]


# --- 센서 -------------------------------------------------------------------------------------------

func air(i: int) -> String:
	var v := float(rooms[i].smell)
	return "좋음" if v < 0.35 else ("보통" if v < 0.65 else "나쁨")


func temp(i: int) -> float:
	return 23.4 + sin(_t * 0.01 + i * 1.7) * 0.8 + float(rooms[i].busy) * 0.3 if i < rooms.size() else 23.0


func fan(i: int) -> int:
	if i >= rooms.size():
		return 0
	var R: Dictionary = rooms[i]
	if int(R.mode) >= 0:
		return int(R.mode)
	var v := float(R.smell)
	if v > 0.5 or int(R.busy) > 2:
		return 2
	return 1 if int(R.busy) > 0 or v > 0.2 else 0


## 지금 건물에 있는 사람들: [자리, 이름, 나인지]
func _people() -> Array:
	var m: Node = fl.get_parent()
	var out: Array = []
	if m == null or m.get("player") == null:
		return out
	out.append([(m.get("player") as Node3D).global_position, "나", true])
	var tg: Together = m.get("together")
	if tg != null:
		for id in tg.avatars:
			var a: Node3D = tg.avatars[id]
			if bool(a.get_meta("shown", a.visible)):
				out.append([a.global_position, tg.who(int(id)), false])
	var cr: Variant = m.get("crew")
	if cr != null:
		for c in cr.where():
			out.append([c[0], c[1], false])
	return out


## 아무도 안 볼 때 다녀가는 손님: 시간과 칸 번호로 정해서 같이 노는 친구의 화면에도 똑같이 나온다.
static func guest(i: int, k: int, sec: int) -> bool:
	return hash("%d/%d/%d" % [i, k, (sec + i * 13 + k * 29) / 55]) % 7 == 0


func tick(dt: float) -> void:
	_t += dt
	var ppl := _people()
	var near: Array = [false, false, false, false]  # 나와 가까운 층
	var at: Array = []
	for p in ppl:
		at.append(spot(p[0]))
	if not ppl.is_empty():
		for f in 4:
			var d: Vector3 = (ppl[0][0] as Vector3) - (AT[f][0] as Vector3)
			near[f] = absf(d.x) < 13.0 and absf(d.z) < 11.0
	_sec += dt
	var beat := _sec >= 0.5 or dt == 0.0
	if beat:
		_sec = 0.0
	for f in 4:
		var n: Node3D = floors[f]
		if n.visible != near[f]:
			n.visible = near[f]
		for g in 2:
			_room_tick(f * 2 + g, ppl, at, dt, near[f], beat)
	if not beat:
		return
	var moved := false
	for i in 8:
		var v := fan(i)
		if v != int(rooms[i].fan):
			rooms[i].fan = v
			moved = true
	if moved and fl.hvac != null:
		fl.hvac.power_changed()
	for f in 4:
		_show(f, near[f])


func _show(f: int, near: bool) -> void:
	var e: Dictionary = _scr[f * 2]
	var t := Time.get_time_dict_from_system()
	var sg := "%d:%d" % [t.hour, t.minute]
	for g in 2:
		var i := f * 2 + g
		sg += "|%s%s%d%s%s%d" % [bell_word(i), air(i), int(rooms[i].fan), _stock_word(i), who_in(i), roundi(temp(i))]
		if int(rooms[i].bell) >= 0:
			sg += str(int(_t * 2.0) % 2)  # 경고등이 깜빡인다
	if sg == str(e.sig):
		return
	if near:
		e.sig = sg
		for g in 2:
			var e2: Dictionary = _scr[f * 2 + g]
			(e2.cv as Control).queue_redraw()
			(e2.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	var plain := sg if int(rooms[f * 2].bell) < 0 and int(rooms[f * 2 + 1].bell) < 0 else "bell" + bell_word(f * 2) + "/" + bell_word(f * 2 + 1)
	if plain != str(e.get("told", "")):
		e.told = plain
		changed.emit()


func _room_tick(i: int, ppl: Array, at: Array, dt: float, near: bool, beat: bool) -> void:
	var R: Dictionary = rooms[i]
	var f := i / 2
	var g := i % 2
	var s := 1.0 if g == 0 else -1.0
	var inv := xf(f).affine_inverse()
	var by := false
	var mine := false
	var here: Array = []
	var ins := {}
	for q in ppl.size():
		var a: Array = at[q]
		if a.is_empty() or int(a[2]) != f:
			continue
		var l: Vector3 = inv * (ppl[q][0] as Vector3)
		if absf(l.x - 1.35) < 1.15 and absf(l.z - s * 1.1) < 0.75:
			by = true
		if int(a[0]) != i:
			continue
		if bool(ppl[q][2]):
			mine = true
		if int(a[1]) >= 0:
			ins[int(a[1])] = [str(ppl[q][1]), bool(ppl[q][2])]
		else:
			here.append([str(ppl[q][1]), -2 if g == 0 and l.x < 2.6 and absf(l.z) > 2.1 else -1])
	# 문: 사람이 가까이 오면 열리고, 지나가면 닫힌다
	R.hold = 0.9 if by or fl.fire_open else float(R.hold) - dt
	var want := float(R.hold) > 0.0
	if want and float(R.door) < 0.01 and near:
		_play(i, "slide", -9.0)
	R.door = move_toward(float(R.door), 1.0 if want else 0.0, dt * 2.6)
	var e := float(R.door)
	e = e * e * (3.0 - 2.0 * e)
	(R.leaf as Node3D).position.z = s * (1.1 + e * 0.79)
	# 안은 들어가 있거나 문이 열려 있을 때만 그린다
	var see := near and (mine or float(R.door) > 0.0)
	var nd: Node3D = R.node
	if nd.visible != see or dt == 0.0:
		nd.visible = see
		(R.vent as Node3D).visible = see
	_stalls(i, ins, dt, mine, beat)
	R.here = here
	R.busy = here.size()
	for st in R.stalls:
		if str(st.who) != "":
			R.busy = int(R.busy) + 1
	# 불
	# lt 0: 태블릿에서 껐다 (1.19.0), 아니면 사람이 있을 때 밝아진다
	var lit := move_toward(float(R.lit), 0.0 if int(R.get("lt", -1)) == 0 else (1.0 if int(R.busy) > 0 or by else 0.3), dt * 1.6)
	if lit != float(R.lit) or dt == 0.0:
		R.lit = lit
		(R.lamp as StandardMaterial3D).emission_energy_multiplier = 3.0 * lit
		for k in 3:
			(R.omni[k] as OmniLight3D).light_energy = [0.8, 0.8, 0.45][k] * lit
	# 비상벨이 울리는 동안 불이 빨갛게 깜빡인다
	var red := int(R.bell) >= 0 and bell_on()
	if red != bool(R.get("red", false)):
		R.red = red
		for k in 3:
			(R.omni[k] as OmniLight3D).light_color = Color("#ff2418") if red else Color("#fff0dc")
			(R.omni[k] as OmniLight3D).light_energy = [1.5, 1.5, 1.0][k] if red else [0.8, 0.8, 0.45][k] * lit
		var lm2 := R.lamp as StandardMaterial3D
		lm2.emission = Color("#ff3a2a") if red else Color("#fff1da")
		lm2.emission_energy_multiplier = 2.2 if red else 3.0 * lit
	# 공기
	var v := float(R.smell)
	v += dt * (0.006 * int(R.busy) - [0.002, 0.007, 0.016][int(R.fan)] * (v - 0.06))
	R.smell = clampf(v, 0.05, 1.0)
	if int(R.wash) >= 0:
		R.wash_t = float(R.wash_t) - dt
		var sk: Node3D = R.sinks[int(R.wash)]
		var me: Vector3 = ppl[0][0] if not ppl.is_empty() else sk.global_position
		if float(R.wash_t) <= 0.0 or Vector2(me.x - sk.global_position.x, me.z - sk.global_position.z).length() > TAP_FAR:
			tap_off(i)
	if int(R.bell) >= 0:
		R.bell_t = float(R.bell_t) - dt
		if float(R.bell_t) <= 0.0:
			# 울리는 칸을 돌아가며, 칸마다 다른 높이로
			R.bell_t = 1.4
			for j in 3:
				R.bell_n = (int(R.bell_n) + 1) % 3
				if bool(R.bells[R.bell_n]):
					break
			if near:
				_play(i, "wcbell", -4.0, [1.0, 1.19, 0.84][int(R.bell_n)])


func _stalls(i: int, ins: Dictionary, dt: float, mine: bool, beat: bool) -> void:
	var R: Dictionary = rooms[i]
	var sec := int(Time.get_unix_time_from_system())
	for k in (R.stalls as Array).size():
		var st: Dictionary = R.stalls[k]
		var who := ""
		var was := bool(st["in"])
		st["in"] = ins.has(k)
		if ins.has(k):
			st.guest = false
			st.empty = 0.0
			who = str(ins[k][0])
			if not was:
				st.t = 0.0
			st.t = float(st.t) + dt
			if not bool(ins[k][1]):
				# 친구나 운영진이 들어가 서 있으면 문이 닫힌다
				st.want = float(st.t) > 1.3
		else:
			if was:
				# 칸에서 나왔다: 물이 저절로 내려간다
				st.want = false
				st.t = 4.0
				_play(i, "flush", -2.0)
				_used(i)
			st.t = maxf(0.0, float(st.t) - dt)
			# 손님은 내가 이 화장실에 없을 때만 오고 간다
			if not mine and beat:
				var gs := guest(i, k, sec) and float(st.t) <= 0.0
				if bool(st.guest) and not gs:
					st.want = false
					_used(i)
				st.guest = gs
			if bool(st.guest):
				who = "손님"
				st.want = true
				st.empty = 0.0
			elif bool(st.want):
				# 빈 칸의 문이 닫혀 있으면 조금 뒤에 열린다
				st.empty = float(st.empty) + dt
				if float(st.empty) > 5.0:
					st.want = false
					st.empty = 0.0
		st.who = who
		var to := 1.0 if bool(st.want) else 0.0
		if float(st.shut) != to or dt == 0.0:
			if mine and float(st.shut) == 1.0 - to:
				_play(i, "slide", -8.0, 1.25)
			st.shut = move_toward(float(st.shut), to, dt * 2.4) if dt > 0.0 else to
			var e := float(st.shut)
			e = e * e * (3.0 - 2.0 * e)
			(st.leaf as Node3D).position.x = float(st.x) + SLIDE * (1.0 - e)
			(st.blk as StaticBody3D).collision_layer = 8 if float(st.shut) > 0.6 else 0
			(st.use as StaticBody3D).collision_layer = 16 if float(st.shut) > 0.6 else 0
		var lm: StandardMaterial3D = st.lamp
		var c := Color("#ff4434") if who != "" or bool(st.want) else Color("#39d07e")
		if bool(R.bells[k]):
			c = Color("#ff2a1c") if bell_on() else Color("#2c0604")  # 비상벨이 울리는 칸의 등은 빨갛게 깜빡인다
		if lm.emission != c:
			lm.emission = c
			lm.albedo_color = c
		var lid: Node3D = st.lid
		var up := 98.0 if bool(st["in"]) else 0.0
		if lid.rotation_degrees.x != up:
			lid.rotation_degrees.x = move_toward(lid.rotation_degrees.x, up, dt * 130.0)


func _used(i: int) -> void:
	_spend(i, "paper")
	rooms[i].smell = minf(1.0, float(rooms[i].smell) + 0.14)
	rooms[i].count = int(rooms[i].count) + 1


func _spend(i: int, what: String) -> void:
	rooms[i][what] = maxf(0.0, float(rooms[i][what]) - float(USE[what]))


func _play(i: int, nm: String, db := 0.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer3D = rooms[i].snd
	if not Sfx.streams.has(nm) or not p.is_inside_tree():
		return
	p.stream = Sfx.streams[nm]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


# --- 쓰기 -------------------------------------------------------------------------------------------

func prompt(id: String) -> String:
	var a := id.split(":")
	var i := int(a[1])
	match a[0]:
		"wc_sink":
			return "물 잠그기" if int(rooms[i].wash) == int(a[2]) else "손 씻기"
		"wc_towel":
			return "종이 타월 뽑기"
		"wc_dry":
			return "손 말리기"
		"wc_bell":
			return ("%d번 칸 비상벨 끄기" if bool(rooms[i].bells[int(a[2])]) else "%d번 칸 비상벨 누르기") % (int(a[2]) + 1)
		"wc_flush":
			return "물 내리기"
		"wc_door":
			var st: Dictionary = rooms[i].stalls[int(a[2])]
			if str(st.who) == "나":
				return "문 열기" if bool(st.want) else "문 닫고 잠그기"
			if str(st.who) != "":
				return "노크하기"
			return "문 열기" if bool(st.want) else "문 닫기"
	return ""


## E로 썼을 때. 보여 줄 말을 돌려준다 ("" 없음).
func use(id: String) -> String:
	var a := id.split(":")
	var i := int(a[1])
	var R: Dictionary = rooms[i]
	match a[0]:
		"wc_sink":
			if int(R.wash) == int(a[2]):
				tap_off(i)
				Sfx.play("click", -10.0, 0.8)
				return "물을 잠갔어요"
			tap_off(i)
			R.wash = int(a[2])
			R.wash_t = TAP_FOR
			(R.sinks[int(a[2])] as Node3D).visible = true
			_tap_snd(i, int(a[2]))
			if float(R.soap) < 1.0:
				return "물비누가 떨어져서 물로만 씻었어요. 상황실에서 채울 수 있어요"
			_spend(i, "soap")
			return "손을 씻고 있어요. 한 번 더 누르면 물이 잠겨요"
		"wc_towel":
			if float(R.towel) < 1.0:
				Sfx.play("fail", -8.0)
				return "종이 타월이 떨어졌어요. 상황실에서 채울 수 있어요"
			_spend(i, "towel")
			Sfx.play("rustle", -4.0, 1.4)
			return "종이 타월로 손을 닦았어요"
		"wc_dry":
			_play(i, "dryer", -5.0)
			return "따뜻한 바람으로 손을 말려요"
		"wc_flush":
			_play(i, "flush", -2.0)
		"wc_bell":
			Sfx.play("click")
			var bk := int(a[2])
			if bool(R.bells[bk]):
				bell_off(i, bk)
				return "%d번 칸 비상벨을 껐어요" % (bk + 1)
			R.bells[bk] = true
			R.bell = R.bells.find(true)
			R.bell_t = 0.0
			R.bell_n = (bk + 2) % 3
			fl.ctrl._log_add("비상벨 · %s %d번 칸" % [title(i), bk + 1])
			bell_rang.emit(i, bk)
			changed.emit()
			return "%d번 칸 비상벨이 울려요. 상황실에서 이 층 화장실 전화로 전화하고, 안 받으면 사람이 와요" % (bk + 1)
		"wc_door":
			var st: Dictionary = R.stalls[int(a[2])]
			if str(st.who) != "" and str(st.who) != "나":
				Sfx.play("thud", -8.0, 1.5)
				return "똑똑. 사용 중이에요 (%s)" % str(st.who)
			st.want = not bool(st.want)
			st.empty = 0.0
	return ""


## 비상벨 끄기. k: 칸 번호, -1이면 그 화장실 전부.
func bell_off(i: int, k := -1) -> void:
	var R: Dictionary = rooms[i]
	var any := false
	for j in 3:
		if bool(R.bells[j]) and (k < 0 or j == k):
			R.bells[j] = false
			any = true
			fl.ctrl._log_add("비상벨 끔 · %s %d번 칸" % [title(i), j + 1])
	R.bell = R.bells.find(true)
	if any:
		changed.emit()


## 울리는 칸들의 이름 ("1 · 3번 칸")
## 깜빡임: 켜져 있는 때 (1초에 한 번)
func bell_on() -> bool:
	return fmod(_t, 1.0) < 0.5


## 지금 울리는 곳들: ["1층 여자 화장실", "2번 칸"] …
func ringing() -> Array:
	var out: Array = []
	for i in rooms.size():
		if int(rooms[i].bell) >= 0:
			out.append([title(i), bell_word(i)])
	return out


func bell_word(i: int) -> String:
	var out: Array = []
	for j in 3:
		if bool(rooms[i].bells[j]):
			out.append(str(j + 1))
	return "" if out.is_empty() else " · ".join(out) + "번 칸"


## 물을 잠근다 (소리도)
func tap_off(i: int) -> void:
	var R: Dictionary = rooms[i]
	if int(R.wash) >= 0:
		(R.sinks[int(R.wash)] as Node3D).visible = false
	R.wash = -1
	R.wash_t = 0.0
	if R.has("tap"):
		(R.tap as AudioStreamPlayer3D).stop()


## 물소리는 잠글 때까지 이어진다
func _tap_snd(i: int, k: int) -> void:
	var R: Dictionary = rooms[i]
	if not R.has("tap"):
		var p := AudioStreamPlayer3D.new()
		p.bus = "Sfx"
		p.unit_size = 1.8
		p.max_distance = 7.0
		p.volume_db = -6.0
		p.pitch_scale = 1.7
		p.stream = EpsRoom._water_wav()
		add_child(p)
		R.tap = p
	(R.tap as AudioStreamPlayer3D).global_position = (R.sinks[k] as Node3D).global_position
	(R.tap as AudioStreamPlayer3D).play()


func any_bell() -> int:
	for i in rooms.size():
		if int(rooms[i].bell) >= 0:
			return i
	return -1


## 상황실에서 비품을 채운다. i < 0: 전부.
func refill(i := -1) -> void:
	for k in rooms.size():
		if i < 0 or i == k:
			for w in USE:
				rooms[k][w] = 100.0
	changed.emit()


## 환풍기: -1 자동, 0 끔, 1 약, 2 강. i < 0: 전부.
func set_fan(i: int, v: int) -> void:
	for k in rooms.size():
		if i < 0 or i == k:
			rooms[k].mode = v
	_sec = 1.0
	changed.emit()
