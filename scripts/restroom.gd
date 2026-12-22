class_name Restroom
extends Node3D
## 1.17.0: 화장실. 1층, 2층, 3층, 지하에 같은 모양으로 하나씩 있고, 저마다 앞방(표시 화면, 내선 전화)과 남자 · 여자 화장실로 나뉜다.
## 센서가 칸마다 누가 쓰는지, 비누 · 휴지 · 종이 타월이 얼마나 남았는지, 공기가 어떤지 알고 있어서 앞방의 화면과 상황실의
## 관리 화면(Pads "wc")에 보이고, 불 · 문 · 물 · 환풍기가 스스로 움직인다.
## 방 번호 i = 층 * 2 + (0 남자, 1 여자). 층: 0 1층, 1 2층, 2 3층, 3 지하.
## 저마다의 좌표: X는 앞방(0..1.3)에서 화장실(1.4..5.0) 안쪽으로, Z는 옆으로(+가 남자, −가 여자 화장실).
## 1.23.0: 층마다 재료(WcLook)와 배치(PLAN)와 하는 일이 다르다.
##  1층 기저귀 교환대 · 2층 불빛 색 바꾸기와 화장대 · 3층 시간과 날씨가 뜨는 거울 · 지하 물소리와 잔잔한 음악
## 칸이 늘어선 줄과 세면대는 저마다의 좌표(줄 틀)에서 만들고 PLAN대로 돌리거나 뒤집어 놓는다: 줄 틀의 x는 옆으로,
## |z|는 앞(ZF)에서 뒤(ZO)로. 줄 틀은 [자리, 부호]이고 부호는 z가 어느 쪽인지.

signal changed
signal bell_rang(i: int, k: int)
## 내가 비상벨을 누르거나 껐다 (화면 위의 비상벨 알림)
signal said_bell(ring: bool, where: String, stall: int)

const FLOORS := ["1층", "2층", "3층", "지하"]
const KIND := ["남자", "여자"]
const AT := [[Vector3(-6.35, 0, 0.08), 90.0], [Vector3(37.3, 0, -1.4), 180.0], [Vector3(75.9, 0, 2.7), 180.0], [Vector3(-38.6, 0, -2.3), 90.0]]
const X0 := 1.4
const X1 := 5.0
## 1.23.1: 층마다 안쪽 끝 벽의 X. 2층 · 3층은 칸 줄 앞에서 청소 도구함을 열 자리가 남도록 0.7 m 더 길다
const XE := [5.0, 5.7, 5.7, 5.0]
const ZO := 3.05
## 층마다의 배치, 저마다 [남자, 여자]. wash 세면대가 붙는 벽 (mid 두 화장실 사이 벽, out 바깥벽), vx 세면대의 X 범위, sinks 물 나오는 X,
## run 칸이 놓인 곳 (out 바깥벽을 따라, mid 가운데 벽을 따라, end_in · end_out 안쪽 끝 벽을 따라), st 칸이 시작하는 자리, ur 소변기의 벽과 X,
## board 안내판의 벽 · 자리 · 높이, dry 손 건조기의 벽 · 자리, tw 종이 타월의 벽 · 자리들, vent 환풍기의 X · Z
const PLAN := [
	{"wash": "out", "vx": [[2.66, 5.0], [1.41, 5.0]], "sinks": [[3.25, 4.4], [2.1, 3.25, 4.4]], "run": "mid", "st": [[2.6, 3.8], [2.6, 3.8]], "ur": ["out", [1.72, 2.28]],
		"board": [["end", 2.0, 1.72], ["end", 2.0, 1.72]], "dry": [["end", 2.0], ["end", 2.0]], "tw": [["out", [3.825]], ["out", [2.675, 3.825]]], "vent": [3.4, 1.98]},
	{"wash": "mid", "vx": [[1.41, 3.56], [1.41, 3.56]], "sinks": [[1.95, 3.0], [1.95, 3.0]], "run": "end_in", "st": [[1.4, 2.6], [1.4, 2.6]], "ur": ["out", [1.72, 2.28]],
		"board": [["out", 3.07, 1.72], ["out", 3.07, 1.72]], "dry": [["out", 3.07], ["out", 3.07]], "tw": [["mid", [2.475]], ["mid", [2.475]]], "vent": [2.6, 1.6]},
	{"wash": "out", "vx": [[1.41, 3.56], [1.41, 3.56]], "sinks": [[1.95, 3.0], [1.95, 3.0]], "run": "end_out", "st": [[1.4, 2.6], [1.4, 2.6]], "ur": ["mid", [2.35, 2.91]],
		"board": [["mid", 2.62, 1.88], ["mid", 3.0, 1.72]], "dry": [["mid", 1.74], ["mid", 3.0]], "tw": [["out", [1.56]], ["out", [1.56]]], "vent": [2.6, 1.5]},
	{"wash": "mid", "vx": [[1.41, 5.0], [1.41, 5.0]], "sinks": [[2.1, 3.25, 4.4], [2.1, 3.25, 4.4]], "run": "out", "st": [[2.6, 3.8], [1.4, 2.6, 3.8]], "ur": ["out", [1.72, 2.28]],
		"board": [["end", 1.12, 1.72], ["end", 1.12, 1.72]], "dry": [["end", 1.12], ["end", 1.12]], "tw": [["mid", [2.675, 3.825]], ["mid", [2.675, 3.825]]], "vent": [3.2, 1.28]},
]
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
	return [f * 2 + g, _stall_at(f, g, q), f]


## 그 층 좌표의 자리 q가 몇 번 칸 안인지, 아니면 -1
static func _stall_at(f: int, g: int, q: Vector3) -> int:
	var F := run_of(f, g)
	var l := (F[0] as Transform3D).affine_inverse() * q
	var st: Array = PLAN[f].st[g]
	if l.z * float(F[1]) > ZF + 0.06 and l.z * float(F[1]) < ZO + 0.1:
		for k in st.size():
			if l.x > float(st[k]) and l.x < float(st[k]) + SW:
				return k
	return -1


## 칸이 늘어선 줄의 틀 [자리, 부호]
static func run_of(f: int, g: int) -> Array:
	var s := 1.0 if g == 0 else -1.0
	match str(PLAN[f].run):
		"mid":
			return [Transform3D(Basis.IDENTITY, Vector3(0, 0, s * 3.1)), -s]
		"end_in":
			return [Transform3D(Basis(Vector3.UP, s * PI / 2.0), Vector3(float(XE[f]) - ZO, 0, s * (ZO + 1.4))), s]
		"end_out":
			return [Transform3D(Basis(Vector3.UP, s * PI / 2.0), Vector3(float(XE[f]) - ZO, 0, s * 3.85)), s]
	return [Transform3D.IDENTITY, s]


## 가운데 벽(mid)이나 바깥벽(out)에 등을 대는 것의 틀. back: 원래 만든 등이 붙는 벽
static func wall_run(where: String, g: int, back := "mid") -> Array:
	var s := 1.0 if g == 0 else -1.0
	return [Transform3D.IDENTITY, s] if where == back else [Transform3D(Basis.IDENTITY, Vector3(0, 0, s * 3.1)), -s]


## 벽에 붙이는 것의 자리: x 벽을 따라 (보는 사람의 오른쪽), y 위, z 벽에서 앞으로. a: 벽을 따라간 자리 (끝 벽이면 |z|)
static func on_wall(where: String, a: float, g: int, y := 0.0) -> Transform3D:
	var s := 1.0 if g == 0 else -1.0
	match where:
		"end":
			return Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(X1, y, s * a))
		"out":
			return Transform3D(Basis(Vector3.UP, PI if s > 0.0 else 0.0), Vector3(a, y, s * ZO))
	return Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(a, y, s * 0.05))


## 칸 문 앞 (건물 좌표). i: 방 번호, k: 칸, away: 문에서 떨어진 거리
static func door_front(i: int, k: int, away := 0.5) -> Vector3:
	var F := run_of(i / 2, i % 2)
	return xf(i / 2) * ((F[0] as Transform3D) * Vector3(float(PLAN[i / 2].st[i % 2][k]) + 0.5, 0, float(F[1]) * (ZF - away)))


## 운영진이 화장실에서 일하는 자리: [서는 곳, 보는 곳, 하는 일]
static func jobs(f: int) -> Array:
	var X := xf(f)
	var out: Array = []
	for g in 2:
		var W := wall_run(str(PLAN[f].wash), g)
		var T: Transform3D = X * (W[0] as Transform3D)
		var x: float = PLAN[f].sinks[g][0]
		out.append([T * Vector3(x, 0, float(W[1]) * 0.9), T * Vector3(x, 1.0, float(W[1]) * 0.3), "wipe"])
		out.append([door_front(f * 2 + g, 0, 0.42), door_front(f * 2 + g, 0, -0.5), "mop"])
	out.append([X * Vector3(0.7, 0, 0), X * Vector3(1.7, 0, 0), "mop"])
	return out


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


## 막는 것. T: 어느 틀의 좌표인지 (층 좌표 기준)
func _solid(f: int, x0: float, x1: float, z0: float, z1: float, h := 2.5, T := Transform3D.IDENTITY) -> StaticBody3D:
	return fl._block(Vector3(x1 - x0, h, absf(z1 - z0)), xf(f) * T * Vector3((x0 + x1) / 2.0, h / 2.0, (z0 + z1) / 2.0), float(AT[f][1]) + rad_to_deg(T.basis.get_euler().y))


func _touch(f: int, id: String, size: Vector3, at: Vector3, T := Transform3D.IDENTITY) -> void:
	fl._usable(id, size, xf(f) * T * at, float(AT[f][1]) + rad_to_deg(T.basis.get_euler().y))


func _floor(f: int) -> void:
	var n := Node3D.new()
	n.transform = xf(f)
	add_child(n)
	floors.append(n)
	var short := f == 0
	var S := WcLook.style(f, 0)
	var b := Node3D.new()
	n.add_child(b)
	_foyer(b, f)
	Mk.merge(b)
	var lamp := Mk.glow(S.lamp, 2.4)
	for z in [-1.1, 0.0, 1.1]:
		Mk.cyl(n, 0.05, 0.004, Vector3(0.6, 2.496, z), lamp, Vector3.ZERO, -1.0, 20)
	_lamp(n, Vector3(0.5, 2.2, 0.0), 2.8, 1.0, S.lamp)
	_signs(n, short)
	for g in 2:
		_room(f, g, n)
		_screen(f, g, rooms[f * 2 + g].node)
	# 막는 것: 앞방의 벽, 가운데 벽, 바깥 벽
	for s in [-1.0, 1.0]:
		_solid(f, 1.3, 1.4, s * 1.5, s * 3.15)
		_solid(f, 1.3, float(XE[f]) + 0.2, s * 3.05, s * 3.25)
		if not (short and s > 0.0):
			_solid(f, -0.1, 1.4, s * 1.7, s * 1.85)
	_solid(f, 1.3, 1.4, -0.7, 0.7)
	_solid(f, float(XE[f]), float(XE[f]) + 0.2, -3.15, 3.15)
	_solid(f, 1.4, float(XE[f]), -0.05, 0.05)
	if short:
		_solid(f, -0.2, 0.0, -1.8, 1.7)
		_solid(f, 0.0, 0.27, 1.68, 1.85)
		_solid(f, 1.09, 1.4, 1.68, 1.85)
	fl._set_layer(n, Floors.SU_LAYER)


func _lamp(n: Node3D, at: Vector3, r: float, e: float, c := Color("#fff0dc")) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = r
	l.light_energy = e
	l.light_color = c
	l.light_cull_mask = Floors.SU_LAYER | Floors.SU_LIT | Mirror.LAYER_FP | Mirror.LAYER_REC | Mirror.LAYER_SELF
	n.add_child(l)
	fl._su_lights.append(l)
	return l


## 벽 한 조각. 아래쪽은 타일(wain), 위쪽은 벽(wall), 그 사이에 얇은 띠. face: 띠가 나오는 쪽 (x0 · x1 · z0 · z1, 없으면 "")
func _wall(b: Node3D, x0: float, x1: float, z0: float, z1: float, s: float, S: Dictionary, y0 := 0.0, y1 := 2.5, face := "") -> void:
	var h: float = S.wh
	if S.wain == null or y0 >= h:
		_bx(b, x0, x1, y0, y1, z0, z1, s, S.wall)
		return
	_bx(b, x0, x1, y0, minf(h, y1), z0, z1, s, S.wain)
	if y1 <= h:
		return
	_bx(b, x0, x1, h, y1, z0, z1, s, S.wall)
	var o := 0.012
	match face:
		"x0":
			_bx(b, x0 - o, x0, h - 0.012, h + 0.012, z0, z1, s, S.rail)
		"x1":
			_bx(b, x1, x1 + o, h - 0.012, h + 0.012, z0, z1, s, S.rail)
		"z0":
			_bx(b, x0, x1, h - 0.012, h + 0.012, z0 - o, z0, s, S.rail)
		"z1":
			_bx(b, x0, x1, h - 0.012, h + 0.012, z1, z1 + o, s, S.rail)


## 앞방: 그 층의 바닥과 벽, 문이 있는 벽. 1층은 옆에서 들어오고, 나머지는 앞에서 들어온다.
func _foyer(b: Node3D, f: int) -> void:
	var short := f == 0
	var S := WcLook.style(f, 0)
	var wood: Material = S.panel
	var dark: Material = S.panel_d
	var black: Material = S.trim
	var core := Mk.mat(Color("#cfc9be"), 0.85)
	Mk.box(b, Vector3(1.4, 0.02, 3.4), Vector3(0.7, -0.01, 0), S.floor)
	# (벽 속에서 끝난다: 1.19.0 전에는 끝이 가게 벽의 겉과 한 면이라 간판 위에 줄로 보였다)
	Mk.box(b, Vector3(1.44, 0.06, 3.5), Vector3(0.68, 2.53, 0), S.ceil)
	# 문 위로 낮춘 천장
	Mk.box(b, Vector3(0.34, 0.1, 3.4), Vector3(1.13, 2.45, 0), dark)
	for s: float in [-1.0, 1.0]:
		if not (short and s > 0.0):
			_wall(b, -0.02, 1.3, 1.7, 1.8, s, S, 0.0, 2.5, "z0")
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
	# 세로로 홈을 낸 띠
	for e: Array in [[-0.672, 2], [0.618, 2]]:
		for q in int(e[1]):
			Mk.cyl(b, 0.011, 2.32, Vector3(1.284, 1.24, float(e[0]) + 0.012 + q * 0.026), dark, Vector3.ZERO, -1.0, 10)
	if short:
		_wall(b, -0.1, 0.0, -1.7, 1.7, 1.0, S, 0.0, 2.5, "x1")
		_bx(b, 0.0, 0.015, 0.0, 0.08, -1.7, 1.685, 1.0, black)
		# 가게 벽 뒤쪽, 들어오는 문 양옆
		_wall(b, 0.0, 0.25, 1.685, 1.7, 1.0, S)
		_wall(b, 1.11, 1.275, 1.685, 1.7, 1.0, S)
		_bx(b, 0.25, 1.11, 2.13, 2.5, 1.685, 1.7, 1.0, S.wall)
	else:
		for s: float in [-1.0, 1.0]:
			_wall(b, 0.0, 0.015, 0.43, 1.7, s, S, 0.0, 2.5, "x1")
			_bx(b, 0.015, 0.03, 0.0, 0.08, 0.43, 1.685, s, black)
		_bx(b, 0.0, 0.015, 2.13, 2.5, -0.43, 0.43, 1.0, S.wall)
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
	Mk.box(e, Vector3(0.8, 0.02, 0.1), Vector3(0, -0.007, -0.05), S.stone)
	# 손 소독제 거치대
	var c := Vector3(0.2, 0, -1.48)
	var metal: Material = S.metal
	Mk.cyl(b, 0.11, 0.015, c + Vector3(0, 0.0075, 0), black, Vector3.ZERO, -1.0, 28)
	Mk.cyl(b, 0.014, 0.98, c + Vector3(0, 0.49, 0), metal, Vector3.ZERO, -1.0, 16)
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
	var P: Dictionary = PLAN[f]
	var S := WcLook.style(f, g)
	var s := 1.0 if g == 0 else -1.0
	var r := Node3D.new()
	n.add_child(r)
	R.node = r
	var b := Node3D.new()
	r.add_child(b)
	_inside(b, f, g)
	Mk.merge(b)
	# 불: 아무도 없으면 어두워진다
	var lm := Mk.glow(S.lamp, 3.0).duplicate() as StandardMaterial3D
	R.lamp = lm
	R.tone = S.lamp
	var lb := Node3D.new()
	r.add_child(lb)
	var W := wall_run(str(P.wash), g)
	var wn := Node3D.new()
	wn.transform = W[0]
	lb.add_child(wn)
	var ws: float = W[1]
	var sk: Array = P.sinks[g]
	var F := run_of(f, g)
	var rn := Node3D.new()
	rn.transform = F[0]
	lb.add_child(rn)
	var rs: float = F[1]
	for x: float in sk:
		Mk.cyl(wn, 0.045, 0.004, Vector3(x, 2.244 if f == 3 else 2.496, ws * 0.5), lm, Vector3.ZERO, -1.0, 20)
	for x: float in P.st[g]:
		Mk.cyl(rn, 0.05, 0.004, Vector3(x + 0.6, 2.496, rs * 2.35), lm, Vector3.ZERO, -1.0, 20)
	var walk := 1.3 if f != 0 else 1.98
	for x: float in ([2.0, 3.2, 4.4] if f in [0, 3] else [2.0, 3.0]):
		Mk.cyl(lb, 0.055, 0.004, Vector3(x, 2.496, s * walk), lm, Vector3.ZERO, -1.0, 20)
	var vx: Array = P.vx[g]
	match f:
		0:
			# 거울 사이의 동그란 벽등
			var xs: Array = [sk[0] - 0.44]
			for q in sk.size():
				xs.append(minf(float(sk[q]) + (0.575 if q < sk.size() - 1 else 0.44), 4.9))
			for x: float in xs:
				Mk.sph(wn, 0.055, Vector3(x, 1.92, ws * 0.15), lm, Vector3.ONE, 20)
		1:
			# 알약 거울 둘레에서 새어 나오는 빛
			for x: float in sk:
				WcLook.rim(_hang(wn, x, 1.56, ws * 0.062, ws), WcLook.pill(0.66, 1.16, 0.0), 0.009, lm)
		2:
			Mk.box(wn, Vector3(1.74, 0.022, 0.03), Vector3(2.63, 2.21, ws * 0.12), lm)
			Mk.box(wn, Vector3(float(vx[1]) - float(vx[0]) - 0.1, 0.008, 0.012), Vector3((float(vx[0]) + float(vx[1])) / 2.0, 0.728, ws * 0.44), lm)
		3:
			for x in [1.632, 2.538, 2.812, 3.688, 3.962, 4.757]:
				Mk.box(wn, Vector3(0.01, 1.24, 0.012), Vector3(x, 1.6, ws * 0.1), lm)
			Mk.box(wn, Vector3(3.56, 0.012, 0.012), Vector3(3.2, 2.262, ws * 0.885), lm)
			Mk.box(wn, Vector3(3.5, 0.01, 0.01), Vector3(3.2, 0.094, ws * 0.49), lm)
	Mk.merge(lb)
	var o1: Vector3 = (W[0] as Transform3D) * Vector3((float(vx[0]) + float(vx[1])) / 2.0, 2.0, ws * 1.05)
	var o3: Vector3 = (F[0] as Transform3D) * Vector3(float(P.st[g][0]) + 1.2, 2.3, rs * 2.35)
	if f == 3:
		R.omni = [_lamp(r, Vector3(2.3, 2.0, s * 1.05), 3.0, 0.8, S.lamp), _lamp(r, Vector3(4.2, 2.0, s * 1.05), 3.0, 0.8, S.lamp), _lamp(r, Vector3(3.4, 2.3, s * 2.35), 2.6, 0.45, S.lamp)]
	else:
		R.omni = [_lamp(r, o1, 3.2, 0.8, S.lamp), _lamp(r, Vector3(2.1, 2.1, s * (1.98 if f == 0 else 1.55)), 3.0, 0.8, S.lamp), _lamp(r, o3, 2.6, 0.45, S.lamp)]
	# 거울
	var M := Vector3.ZERO
	var msz := Vector2.ZERO
	var cut: Array = []
	match f:
		0:
			var x0: float = sk[0]
			var x1: float = sk[-1]
			msz = Vector2(x1 - x0 + 0.62, 0.98)
			M = Vector3((x0 + x1) / 2.0, 1.74, 0.062)  # 1.23.1: 타일 띠(1.2 m) 위로 걸었다
			for x: float in sk:
				cut.append(WcLook.arch(0.6, 0.96, (x - M.x) * ws))
		1:
			msz = Vector2(1.05 + 0.64, 1.14)
			M = Vector3(2.475, 1.56, 0.072)
			for x: float in sk:
				cut.append(WcLook.pill(0.62, 1.12, (x - M.x) * ws))
		2:
			msz = Vector2(1.76, 1.0)
			M = Vector3(2.63, 1.62, 0.066)
		3:
			msz = Vector2(3.3, 1.25)
			M = Vector3(3.2, 1.6, 0.078)
	var wl := Node3D.new()
	wl.transform = W[0]
	r.add_child(wl)
	var mir := Mirror.make(wl, msz, Vector3(M.x, M.y, ws * M.z), 0.0 if ws > 0.0 else 180.0, cut)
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
		Mk.box(d, Vector3(0.032, 0.04, 0.8), Vector3(0, y, 0), S.trim)
	for q: float in [-1.0, 1.0]:
		Mk.box(d, Vector3(0.032, 1.99, 0.03), Vector3(0, 1.045, q * 0.385), S.trim)
		var ph := Node3D.new()
		ph.position = Vector3(q * 0.0125, 1.5, 0)
		ph.rotation_degrees.y = q * 90.0
		d.add_child(ph)
		person(ph, g, Vector3(0, 0, 0.001), 0.34, Mk.mat(MEN if g == 0 else WOMEN, 0.5))
		Mk.box(d, Vector3(0.006, 0.34, 0.022), Vector3(q * 0.015, 1.05, -s * 0.33), S.metal)
	Mk.merge(d)
	R.leaf = d
	# 세면대: 물줄기와 손 씻는 자리
	var wy: Array = [[0.885, 0.13], [1.0, 0.17], [0.885, 0.2], [0.878, 0.3]][f]
	for k in sk.size():
		var x: float = sk[k]
		var w := Mk.cyl(wl, 0.0055, wy[1], Vector3(x, wy[0], ws * 0.262), Mk.glass(Color(0.85, 0.93, 1.0, 0.5)), Vector3.ZERO, 0.007, 10)
		w.visible = false
		(R.sinks as Array).append(w)
		_touch(f, "wc_sink:%d:%d" % [i, k], Vector3(0.62, 0.36, 0.36), Vector3(x, 0.98, ws * 0.36), W[0])
	_solid(f, vx[0], vx[1], 0.0, ws * 0.62, 2.5, W[0])
	for q in (P.tw[g][1] as Array).size():
		_touch(f, "wc_towel:%d:%d" % [i, q], Vector3(0.24, 0.34, 0.16), Vector3(0, 0, 0.17), on_wall(str(P.tw[g][0]), float(P.tw[g][1][q]), g, 1.36))
	var D := on_wall(str(P.dry[g][0]), float(P.dry[g][1]), g)
	_touch(f, "wc_dry:%d" % i, Vector3(0.3, 0.4, 0.22), Vector3(0, 1.14, 0.1), D)
	_solid(f, -0.17, 0.17, 0.0, 0.3, 0.7, D)
	var st: Array = P.st[g]
	for k in st.size():
		_stall(f, i, k, float(st[k]), F, r)
	if g == 0:
		var U := wall_run(str(P.ur[0]), g, "out")
		var us: float = U[1]
		var u0: float = float(P.ur[1][0]) - 0.31
		_solid(f, u0, float(P.ur[1][1]) + 0.32, us * 2.72, us * 3.05, 1.3, U[0])
		for x: float in P.ur[1]:
			_solid(f, x + 0.26, x + 0.3, us * 2.6, us * 2.72, 1.5, U[0])
	_extras(f, g, r)
	# 천장의 새 환풍기
	var was := fl.hvac.get_child_count()
	fl.hvac._vent(4 + i, xf(f) * Vector3(P.vent[0], 2.499, s * float(P.vent[1])), float(AT[f][1]), -13.0)
	R.vent = fl.hvac.get_child(was)
	fl._set_layer(R.vent, Floors.SU_LAYER)
	var snd := AudioStreamPlayer3D.new()
	snd.bus = "Sfx"
	snd.unit_size = 2.2
	snd.max_distance = 9.0
	snd.position = Vector3(3.2, 1.2, s * 1.6)
	n.add_child(snd)
	R.snd = snd


## 벽 앞에 세운 평면: x 옆, y 위, z 앞
func _hang(p: Node3D, x: float, y: float, z: float, s: float) -> Node3D:
	var h := Node3D.new()
	h.position = Vector3(x, y, z)
	h.rotation_degrees.y = 0.0 if s > 0.0 else 180.0
	p.add_child(h)
	return h


func _wall_node(p: Node3D, T: Transform3D) -> Node3D:
	var h := Node3D.new()
	h.transform = T
	p.add_child(h)
	return h


func _stall(f: int, i: int, k: int, x: float, F: Array, root: Node3D) -> void:
	var S := WcLook.style(f, i % 2)
	var T: Transform3D = F[0]
	var s: float = F[1]
	var r := _wall_node(root, T)
	var lamp := Mk.glow(Color("#39d07e"), 2.4).duplicate() as StandardMaterial3D
	var lf := Node3D.new()
	lf.position = Vector3(x + 0.33, 0, s * (ZF + 0.036))
	r.add_child(lf)
	Mk.box(lf, Vector3(0.6, 1.99, 0.024), Vector3(0, 1.015, 0), S.panel)
	for q: float in [-1.0, 1.0]:
		if f == 1:
			# 2층: 동그란 손잡이
			Mk.cyl(lf, 0.032, 0.008, Vector3(-0.24, 1.05, q * 0.016), S.panel_d, Vector3(90, 0, 0), -1.0, 24)
		else:
			Mk.box(lf, Vector3(0.02, 0.26, 0.006), Vector3(-0.25, 1.05, q * 0.0135), S.metal)
	if f == 2:
		# 3층: 철판 문의 테와 가로 이음
		for q: float in [-1.0, 1.0]:
			for y in [0.7, 1.4]:
				Mk.box(lf, Vector3(0.54, 0.006, 0.003), Vector3(0, y, q * 0.0125), S.trim)
	Mk.merge(lf)
	Mk.box(r, Vector3(0.2, 0.024, 0.006), Vector3(x + 0.33, 2.065, s * (ZF - 0.018)), lamp)
	var face := 180.0 if s > 0.0 else 0.0
	fl._text(r, str(k + 1), Vector3(x + 0.91, 1.56, s * (ZF - 0.0165)), 200, S.num, Mk.font_b, 0.0008, face)
	# 비상벨과 비데 조작판의 글씨 (판은 _inside에서 만든다)
	var e := _ends(f, i % 2, k)
	WcLook.bell(_tmp(), fl, _wall_node(r, _side(float(e[0]), 0.98, s * 2.46, 1.0)))
	WcLook.remote(_tmp(), fl, _wall_node(r, _side(float(e[1]), 0.92, s * 2.42, -1.0)))
	# 변기 뚜껑: 들어오면 열리고, 나가면 닫힌다
	var lid := Node3D.new()
	lid.position = Vector3(x + 0.6, 0.437, s * 2.78)
	lid.rotation_degrees.y = 0.0 if s > 0.0 else 180.0
	r.add_child(lid)
	Mk.part(lid, WcLook.lid_mesh(), Vector3.ZERO, Mk.mat(Color("#f4f5f4"), 0.28))
	# 1.23.1: 손님이 쓰는 칸에는 손님이 정말로 앉아 있다 (위로 날아서 보거나 문 아래 틈으로 보인다)
	var sit := MeshInstance3D.new()
	sit.mesh = Plush.mesh(Plush.GUESTS[(i * 3 + k * 2) % Plush.GUESTS.size()])
	var sb := sit.mesh.get_aabb()
	sit.scale = Vector3.ONE * Crew.SCALE * 0.9
	sit.position = Vector3(x + 0.6, 0.42 - sb.position.y * Crew.SCALE * 0.9, s * 2.62)
	sit.rotation.y = PI if s > 0.0 else 0.0
	sit.visible = false
	r.add_child(sit)
	var blk := _solid(f, x + 0.04, x + 0.62, s * (ZF - 0.02), s * (ZF + 0.06), 2.0, T)
	blk.collision_layer = 0
	_solid(f, x + 0.62, x + 1.2, s * (ZF - 0.02), s * (ZF + 0.05), 2.1, T)
	_solid(f, x - 0.02, x + 0.02, s * ZF, s * ZO, 2.1, T)
	_solid(f, x + SW - 0.02, x + SW + 0.02, s * ZF, s * ZO, 2.1, T)
	_solid(f, x + 0.38, x + 0.82, s * 2.33, s * 3.05, 0.5, T)
	var id := "wc_door:%d:%d" % [i, k]
	_touch(f, id, Vector3(0.58, 2.0, 0.1), Vector3(x + 0.33, 1.0, s * (ZF + 0.02)), T)
	var du: StaticBody3D = fl.usables[id]
	du.collision_layer = 0
	_touch(f, id + ":b", Vector3(0.56, 1.0, 0.1), Vector3(x + 0.91, 1.1, s * (ZF + 0.02)), T)
	_touch(f, "wc_bell:%d:%d" % [i, k], Vector3(0.1, 0.22, 0.16), Vector3(float(e[0]) + 0.04, 0.98, s * 2.46), T)
	_touch(f, "wc_bidet:%d:%d" % [i, k], Vector3(0.1, 0.14, 0.26), Vector3(float(e[1]) - 0.04, 0.92, s * 2.42), T)
	_touch(f, "wc_flush:%d:%d" % [i, k], Vector3(0.24, 0.2, 0.1), Vector3(x + 0.6, 0.98, s * 2.89), T)
	(rooms[i].stalls as Array).append({"leaf": lf, "x": lf.position.x, "lamp": lamp, "lid": lid, "blk": blk, "use": du,
		"shut": 0.0, "want": false, "who": "", "t": 0.0, "in": false, "guest": false, "empty": 0.0, "sit": sit})


## 버리는 자리: 글씨만 필요할 때 모양은 여기에 만들고 지운다
func _tmp() -> Node3D:
	var t := Node3D.new()
	t.queue_free()
	return t


## 칸 옆벽에 붙이는 것의 자리 (줄 틀). x: 벽의 겉면, way: 벽에서 나오는 쪽 (+1이면 +x 쪽으로)
func _side(x: float, y: float, z: float, way: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, way * PI / 2.0), Vector3(x, y, z))


## 칸 k의 왼쪽 · 오른쪽 벽의 겉면 (줄 틀의 x). 칸막이면 칸막이의 겉, 방의 벽이면 그 벽
func _ends(f: int, g: int, k: int) -> Array:
	var st: Array = PLAN[f].st[g]
	var x: float = st[k]
	var a := x + 0.0155
	var b := x + SW - 0.0155
	match str(PLAN[f].run):
		"out":
			if x < X0 + 0.01:
				a = X0 + 0.0105
			if x + SW > X1 - 0.05:
				b = X1 - 0.0005
		"mid":
			if x + SW > X1 - 0.05:
				b = X1 - 0.0005
		"end_in":
			if k == 0:
				a = x + 0.0005
		"end_out":
			if k == st.size() - 1:
				b = x + SW - 0.0005
	return [a, b]


## 칸막이가 서는 자리들 (줄 틀의 x): 방의 벽이 대신하는 곳은 빼고
func _parts(f: int, g: int) -> Array:
	var st: Array = PLAN[f].st[g]
	var out: Array = []
	for k in st.size():
		var e := _ends(f, g, k)
		if absf(float(e[0]) - float(st[k])) > 0.0145:
			out.append(float(st[k]))
	if absf(float(_ends(f, g, st.size() - 1)[1]) - float(st[-1]) - SW) > 0.0145:
		out.append(float(st[-1]) + SW)
	return out


## 화장실 안의 움직이지 않는 것들.
func _inside(b: Node3D, f: int, g: int) -> void:
	var P: Dictionary = PLAN[f]
	var S := WcLook.style(f, g)
	var s := 1.0 if g == 0 else -1.0
	var black: Material = S.trim
	var white: Material = S.white
	var panel: Material = S.panel
	var xe := float(XE[f])
	_bx(b, X0, xe, -0.02, 0.0, 0.0, ZO, s, S.floor)
	_bx(b, 1.3, xe + 0.1, 2.5, 2.56, 0.0, 3.15, s, S.ceil)
	if f == 3:
		_bx(b, X0, xe, 0.0, 2.5, 0.0, 0.05, s, Mk.mat(Color("#8c857b"), 0.8))
	else:
		_wall(b, X0, xe, 0.0, 0.05, s, S, 0.0, 2.5, "z1")
	_wall(b, X0, xe + 0.1, ZO, 3.15, s, S, 0.0, 2.5, "z0")
	_wall(b, xe, xe + 0.1, 0.0, ZO, s, S, 0.0, 2.5, "x0")
	# 문이 있는 벽의 안쪽
	_wall(b, 1.4, 1.41, 0.05, 0.678, s, S, 0.0, 2.5, "x1")
	_wall(b, 1.4, 1.41, 1.522, ZO, s, S, 0.0, 2.5, "x1")
	_bx(b, 1.4, 1.41, 2.122, 2.5, 0.678, 1.522, s, S.wall)
	if f == 3:
		_bx(b, 1.41, 1.425, 0.0, 0.08, 1.522, ZO if g == 0 else ZF - 0.015, s, black)
		_bx(b, 4.985, 5.0, 0.0, 0.08, 0.6, ZF - 0.015, s, black)
	# 세면대
	var W := wall_run(str(P.wash), g)
	var wn := _wall_node(b, W[0])
	match f:
		0:
			_wash_1f(wn, W[1], P.vx[g], P.sinks[g], S)
		1:
			_wash_2f(wn, W[1], P.vx[g], P.sinks[g], S)
		2:
			_wash_3f(wn, W[1], P.vx[g], P.sinks[g], S)
		3:
			_vanity(wn, W[1], S.panel, S.panel_d, black, S.stone, white, S.metal)
	# 칸막이
	var F := run_of(f, g)
	var rn := _wall_node(b, F[0])
	var rs: float = F[1]
	var st: Array = P.st[g]
	for x: float in _parts(f, g):
		_bx(rn, x - 0.015, x + 0.015, 0.02 if f != 1 else 0.12, 2.1, ZF + 0.015, ZO, rs, panel)
		if f == 1:
			Mk.cyl(rn, 0.012, 0.12, Vector3(x, 0.06, rs * (ZF + 0.12)), S.metal, Vector3.ZERO, -1.0, 14)
	for k in st.size():
		var x: float = st[k]
		_bx(rn, x, x + 0.04, 0.0, 2.1, ZF - 0.015, ZF + 0.015, rs, panel)
		_bx(rn, x + 0.62, x + SW, 0.02, 2.1, ZF - 0.015, ZF + 0.015, rs, panel)
		_bx(rn, x + 0.04, x + 0.62, 2.03, 2.1, ZF - 0.015, ZF + 0.015, rs, panel)
		_bx(rn, x, x + SW, 2.1, 2.13, ZF - 0.022, ZF + 0.05, rs, black)
		_bx(rn, x + 0.62, x + SW, 0.0, 0.02, ZF - 0.01, ZF + 0.01, rs, black)
		_booth(rn, f, g, k, rs, S)
	# 끝 벽을 따라 칸이 있는 층: 남는 자리는 청소 도구함 (1.23.1: 문은 _closet에서 따로 만들어 E로 연다)
	if f in [1, 2]:
		var cx := 3.8 if f == 1 else 0.8
		_bx(rn, cx + 0.002, cx + 0.6, 2.1, 2.13, ZF - 0.022, ZO, rs, black)
		_closet_in(rn, cx, rs, S)
	if g == 0:
		var U := wall_run(str(P.ur[0]), g, "out")
		_urinals(_wall_node(b, U[0]), U[1], P.ur[1], S)
	for q: float in P.tw[g][1]:
		_towel(_wall_node(b, on_wall(str(P.tw[g][0]), q, g, 1.4)), f, S)
	_dryer(_wall_node(b, on_wall(str(P.dry[g][0]), float(P.dry[g][1]), g)), S)
	# 천장의 사람 감지 센서와 스피커
	var cz := 1.98 if f == 0 else (1.3 if f == 3 else 2.1)
	Mk.cyl(b, 0.04, 0.018, Vector3(2.5 if f != 0 else 2.6, 2.491, s * cz), white, Vector3.ZERO, 0.046, 24)
	Mk.sph(b, 0.014, Vector3(2.5 if f != 0 else 2.6, 2.482, s * cz), Mk.mat(Color("#d7dbdd"), 0.3), Vector3(1, 0.6, 1), 14)
	Mk.cyl(b, 0.075, 0.006, Vector3(3.95 if f in [0, 3] else 1.7, 2.497, s * cz), Mk.tex_mat(Mk.dots(Color("#ececea"), Color("#8b8d90")), 0.6, Vector3(3, 3, 1)), Vector3.ZERO, -1.0, 24)


## 손 건조기와 그 아래 휴지통. n: 벽 자리 (x 옆, z 앞)
func _dryer(n: Node3D, S: Dictionary) -> void:
	var dk := Mk.mat(Color("#0e1012"), 0.2)
	Mk.soft(n, Vector3(0.24, 0.32, 0.13), Vector3(0, 1.16, 0.065), Mk.mat(Color("#2b2d30"), 0.35, 0.4), 0.025)
	Mk.box(n, Vector3(0.16, 0.05, 0.004), Vector3(0, 1.23, 0.132), dk)
	Mk.sph(n, 0.004, Vector3(0.06, 1.23, 0.133), Mk.glow(Color("#5fb7ff"), 2.0), Vector3.ONE, 8)
	Mk.box(n, Vector3(0.17, 0.006, 0.07), Vector3(0, 0.998, 0.08), Mk.mat(Color("#0e1012"), 0.5))
	Mk.soft(n, Vector3(0.3, 0.66, 0.26), Vector3(0, 0.33, 0.15), S.trim, 0.02)
	Mk.soft(n, Vector3(0.2, 0.012, 0.18), Vector3(0, 0.662, 0.15), Mk.mat(Color("#050506"), 0.8), 0.005)


## 종이 타월 통. n: 통 가운데가 원점, z 앞
func _towel(n: Node3D, f: int, S: Dictionary) -> void:
	var dz := 0.08 if f == 3 else 0.0  # 지하에서는 기둥 앞에 붙는다
	var body: Material = [S.white, S.white, S.trim, _black()][f]
	Mk.soft(n, Vector3(0.2, 0.3, 0.09), Vector3(0, 0, dz + 0.05), body, [0.02, 0.04, 0.006, 0.01][f])
	Mk.box(n, Vector3(0.15, 0.012, 0.03), Vector3(0, -0.1455, dz + 0.06), Mk.mat(Color("#060607"), 0.8))
	Mk.box(n, Vector3(0.11, 0.06, 0.002), Vector3(0, -0.175, dz + 0.06), Mk.mat(Color("#fbfaf7"), 0.95), Vector3(6, 0, 0))
	Mk.box(n, Vector3(0.014, 0.09, 0.002), Vector3(0.07, 0.02, dz + 0.0958), S.metal if f != 3 else Mk.mat(Color("#d8dcdf"), 0.4))


## 1층: 벽에 걸린 도기 세면기, 놋쇠 수전과 배관, 참나무 선반, 놋쇠 테 아치 거울
func _wash_1f(b: Node3D, s: float, vx: Array, sinks: Array, S: Dictionary) -> void:
	var metal: Material = S.metal
	var white: Material = S.white
	_bx(b, vx[0], vx[1], 0.86, 0.885, 0.05, 0.16, s, S.panel)
	_bx(b, vx[0], vx[1], 0.3, 0.33, 0.05, 0.4, s, S.panel)
	for x: float in [float(vx[0]) + 0.02, float(vx[1]) - 0.02]:
		_bx(b, x - 0.015, x + 0.015, 0.0, 0.3, 0.06, 0.39, s, S.panel_d)
	for k in sinks.size():
		var x: float = sinks[k]
		Mk.part(b, WcLook.basin(0.54, 0.42, 0.17, 0.09), Vector3(x, 0.7, s * 0.37), white)
		_bx(b, x - 0.16, x + 0.16, 0.72, 0.84, 0.05, 0.165, s, white)
		Mk.cyl(b, 0.022, 0.004, Vector3(x, 0.728, s * 0.37), metal, Vector3.ZERO, -1.0, 20)
		# 벽에서 나오는 놋쇠 수전, 양옆 손잡이
		Mk.cyl(b, 0.026, 0.008, Vector3(x, 1.0, s * 0.054), metal, Vector3(90, 0, 0), -1.0, 24)
		Mk.tube(b, [Vector3(x, 1.0, s * 0.05), Vector3(x, 1.0, s * 0.2), Vector3(x, 0.996, s * 0.24), Vector3(x, 0.98, s * 0.26), Vector3(x, 0.955, s * 0.262)], 0.0115, metal)
		for q: float in [-1.0, 1.0]:
			Mk.cyl(b, 0.02, 0.007, Vector3(x + q * 0.09, 1.0, s * 0.0535), metal, Vector3(90, 0, 0), -1.0, 20)
			Mk.cyl(b, 0.007, 0.04, Vector3(x + q * 0.09, 1.0, s * 0.075), metal, Vector3(90, 0, 0), -1.0, 12)
			Mk.box(b, Vector3(0.05, 0.009, 0.009), Vector3(x + q * 0.09, 1.0, s * 0.096), metal)
			Mk.box(b, Vector3(0.009, 0.05, 0.009), Vector3(x + q * 0.09, 1.0, s * 0.096), metal)
		# 세면기 밑 배관
		Mk.tube(b, [Vector3(x, 0.71, s * 0.35), Vector3(x, 0.56, s * 0.35), Vector3(x, 0.51, s * 0.33), Vector3(x, 0.505, s * 0.29), Vector3(x, 0.53, s * 0.26), Vector3(x, 0.58, s * 0.24), Vector3(x, 0.59, s * 0.05)], 0.0145, metal)
		Mk.cyl(b, 0.02, 0.05, Vector3(x, 0.6, s * 0.35), metal, Vector3.ZERO, -1.0, 16)
		# 물비누
		var bp := Vector3(x + 0.2, 0.885, s * 0.105)
		Mk.cyl(b, 0.026, 0.12, bp + Vector3(0, 0.06, 0), Mk.mat(Color("#7a4a22"), 0.18), Vector3.ZERO, -1.0, 18)
		Mk.box(b, Vector3(0.036, 0.05, 0.001), bp + Vector3(0, 0.06, s * 0.0262), Mk.mat(Color("#f4efe2"), 0.8))
		Mk.cyl(b, 0.009, 0.035, bp + Vector3(0, 0.137, 0), S.trim, Vector3.ZERO, -1.0, 10)
		Mk.box(b, Vector3(0.012, 0.008, 0.04), bp + Vector3(0, 0.157, s * 0.012), S.trim)
		# 거울 테
		WcLook.rim(_hang(b, x, 1.74, s * 0.062, s), WcLook.arch(0.6, 0.96, 0.0), 0.011, metal)
	# 벽등의 놋쇠 받침
	var xs: Array = [float(sinks[0]) - 0.44]
	for q in sinks.size():
		xs.append(minf(float(sinks[q]) + (0.575 if q < sinks.size() - 1 else 0.44), 4.9))
	for x: float in xs:
		Mk.cyl(b, 0.035, 0.012, Vector3(x, 1.92, s * 0.056), metal, Vector3(90, 0, 0), -1.0, 24)
		Mk.cyl(b, 0.009, 0.06, Vector3(x, 1.92, s * 0.085), metal, Vector3(90, 0, 0), -1.0, 12)
	# 선반 위: 접은 수건, 바구니, 넝쿨 화분
	var sx: float = float(vx[0]) + 0.22
	for k in 3:
		Mk.soft(b, Vector3(0.3, 0.05, 0.24), Vector3(sx, 0.356 + k * 0.05, s * 0.22), Mk.fabric([Color("#f2efe6"), Color("#3a7a61"), Color("#f2efe6")][k]), 0.02)
	var kx: float = (float(sinks[-1]) + float(sinks[-2])) / 2.0
	Mk.cyl(b, 0.13, 0.17, Vector3(kx, 0.416, s * 0.22), Mk.fabric(Color("#c9a877")), Vector3.ZERO, 0.11, 28)
	for k in 5:
		Mk.cyl(b, 0.032, 0.1, Vector3(kx - 0.06 + (k % 3) * 0.06, 0.5, s * (0.17 + int(k / 3.0) * 0.08)), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, 90 if k == 4 else 0), -1.0, 18)
	_pot(b, Vector3(float(vx[1]) - 0.17, 0.885, s * 0.105), 0.042, Mk.mat(Color("#c0714a"), 0.8), Color("#4f8a57"))


## 2층: 테라조 판 위에 얹은 둥근 세면기, 키 큰 수전, 알약 모양 거울, 세로 홈 서랍
func _wash_2f(b: Node3D, s: float, vx: Array, sinks: Array, S: Dictionary) -> void:
	var metal: Material = S.metal
	var a: float = vx[0]
	var e: float = vx[1]
	_bx(b, a, e, 0.78, 0.83, 0.05, 0.58, s, S.stone)
	_bx(b, a, e, 0.83, 0.9, 0.05, 0.065, s, S.stone)
	_bx(b, a, e, 0.3, 0.78, 0.05, 0.52, s, S.panel)
	var n := int((e - a) / 0.043)
	for k in n:
		Mk.cyl(b, 0.0205, 0.46, Vector3(a + (k + 0.5) * (e - a) / n, 0.54, s * 0.52), S.panel, Vector3.ZERO, -1.0, 12)
	for x: float in [a + 0.12, e - 0.12]:
		for z in [0.12, 0.46]:
			Mk.cyl(b, 0.016, 0.3, Vector3(x, 0.15, s * z), S.trim, Vector3.ZERO, 0.011, 14)
	for x: float in sinks:
		Mk.part(b, Goods.lathe([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.1, 0.006), Vector2(0.15, 0.05), Vector2(0.185, 0.1), Vector2(0.196, 0.135), Vector2(0.194, 0.14), Vector2(0.186, 0.14), Vector2(0.18, 0.13), Vector2(0.165, 0.09),
			Vector2(0.12, 0.04), Vector2(0.06, 0.02), Vector2(0.0, 0.018)], 44), Vector3(x, 0.83, s * 0.33), S.white)
		Mk.cyl(b, 0.02, 0.004, Vector3(x, 0.85, s * 0.33), metal, Vector3.ZERO, -1.0, 20)
		Mk.cyl(b, 0.024, 0.01, Vector3(x, 0.835, s * 0.105), metal, Vector3.ZERO, -1.0, 24)
		Mk.tube(b, [Vector3(x, 0.83, s * 0.105), Vector3(x, 1.09, s * 0.105), Vector3(x, 1.13, s * 0.118), Vector3(x, 1.148, s * 0.15), Vector3(x, 1.148, s * 0.21), Vector3(x, 1.136, s * 0.245), Vector3(x, 1.1, s * 0.262), Vector3(x, 1.085, s * 0.262)], 0.0125, metal)
		Mk.cyl(b, 0.0075, 0.07, Vector3(x + 0.035, 1.02, s * 0.105), metal, Vector3(0, 0, 70), -1.0, 12)
		# 분홍 · 하늘 물비누
		var bp := Vector3(x + 0.27, 0.83, s * 0.2)
		Mk.part(b, Goods.lathe([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.038, 0.01), Vector2(0.038, 0.07), Vector2(0.026, 0.095), Vector2(0.012, 0.1), Vector2(0.012, 0.115), Vector2(0.0, 0.115)], 26), bp, S.panel_d)
		Mk.cyl(b, 0.004, 0.025, bp + Vector3(0, 0.127, 0), S.white, Vector3.ZERO, -1.0, 8)
		Mk.box(b, Vector3(0.012, 0.008, 0.045), bp + Vector3(0, 0.14, s * 0.014), S.white)
		# 거울 뒤판
		Mk.part(_hang(b, x, 1.56, s * 0.058, s), Goods.extrude(WcLook.pill(0.64, 1.14, 0.0), 0.016), Vector3.ZERO, S.trim)
	_pot(b, Vector3((float(sinks[0]) + float(sinks[1])) / 2.0 - 0.1, 0.83, s * 0.22), 0.05, S.white, Color("#7fae72"))


## 3층: 콘크리트 물받이 하나, 벽에서 나오는 구리 수전, 검은 철 다리
func _wash_3f(b: Node3D, s: float, vx: Array, sinks: Array, S: Dictionary) -> void:
	var metal: Material = S.metal
	var st: Material = S.stone
	var dk: Material = S.trim
	var a: float = vx[0]
	var e: float = vx[1]
	# 물받이: 앞뒤 · 양옆 · 바닥
	_bx(b, a, e, 0.74, 0.9, 0.05, 0.12, s, st)
	_bx(b, a, e, 0.74, 0.9, 0.51, 0.58, s, st)
	_bx(b, a, a + 0.08, 0.74, 0.9, 0.12, 0.51, s, st)
	_bx(b, e - 0.08, e, 0.74, 0.9, 0.12, 0.51, s, st)
	_bx(b, a + 0.08, e - 0.08, 0.74, 0.775, 0.12, 0.51, s, st)
	_bx(b, a + 0.2, e - 0.2, 0.775, 0.777, 0.3, 0.32, s, dk)
	for x: float in [a + 0.06, (a + e) / 2.0, e - 0.06]:
		_bx(b, x - 0.015, x + 0.015, 0.0, 0.74, 0.5, 0.53, s, dk)
		_bx(b, x - 0.015, x + 0.015, 0.71, 0.74, 0.05, 0.5, s, dk)
	_bx(b, a + 0.05, e - 0.05, 0.22, 0.245, 0.06, 0.53, s, dk)
	for x: float in sinks:
		Mk.cyl(b, 0.03, 0.01, Vector3(x, 1.02, s * 0.055), metal, Vector3(90, 0, 0), -1.0, 28)
		Mk.cyl(b, 0.012, 0.2, Vector3(x, 1.02, s * 0.15), metal, Vector3(90, 0, 0), -1.0, 18)
		Mk.cyl(b, 0.012, 0.035, Vector3(x, 1.0045, s * 0.25), metal, Vector3.ZERO, -1.0, 18)
		Mk.cyl(b, 0.019, 0.03, Vector3(x + 0.1, 1.02, s * 0.065), metal, Vector3(90, 0, 0), -1.0, 24)
		Mk.box(b, Vector3(0.008, 0.05, 0.01), Vector3(x + 0.1, 1.04, s * 0.083), metal)
		# 벽에 붙은 비누 통
		Mk.cyl(b, 0.028, 0.15, Vector3(x + 0.3, 1.02, s * 0.095), dk, Vector3.ZERO, -1.0, 22)
		Mk.cyl(b, 0.006, 0.03, Vector3(x + 0.3, 0.93, s * 0.095), metal, Vector3.ZERO, -1.0, 10)
	# 네모 거울의 검은 테
	for y in [1.112, 2.128]:
		_bx(b, 1.742, 3.518, y - 0.008, y + 0.008, 0.05, 0.075, s, dk)
	for x in [1.742, 3.518]:
		_bx(b, x - 0.008, x + 0.008, 1.12, 2.12, 0.05, 0.075, s, dk)
	_bx(b, 1.72, 3.54, 2.2, 2.235, 0.05, 0.14, s, dk)
	# 선반: 말아 둔 수건과 철제 상자
	for k in 4:
		Mk.cyl(b, 0.05, 0.34, Vector3(a + 0.3 + (k % 3) * 0.105 + (0.052 if k == 3 else 0.0), 0.296 + (0.088 if k == 3 else 0.0), s * 0.3), Mk.fabric([Color("#8a8d90"), Color("#d9d9d5"), Color("#5d6063"), Color("#d9d9d5")][k]), Vector3(90, 0, 0), -1.0, 22)
	Mk.soft(b, Vector3(0.44, 0.2, 0.32), Vector3(e - 0.45, 0.346, s * 0.3), Mk.mat(Color("#3a3d41"), 0.5, 0.5), 0.01)
	Mk.box(b, Vector3(0.14, 0.05, 0.003), Vector3(e - 0.45, 0.37, s * 0.4615), Mk.mat(Color("#e8e6df"), 0.8))


## 작은 화분: 통통한 잎들
func _pot(b: Node3D, at: Vector3, r: float, m: Material, green: Color) -> void:
	Mk.cyl(b, r, r * 1.6, at + Vector3(0, r * 0.8, 0), m, Vector3.ZERO, r * 0.82, 22)
	Mk.cyl(b, r * 0.9, 0.005, at + Vector3(0, r * 1.58, 0), Mk.mat(Color("#3b2a1f"), 1.0), Vector3.ZERO, -1.0, 16)
	for k in 11:
		var a := k * 2.4
		var t := k / 11.0
		var lf := Mk.sph(b, r * 0.72, at + Vector3(cos(a) * r * (1.1 - t * 0.7), r * (1.9 + t * 1.5), sin(a) * r * (1.1 - t * 0.7)), Mk.mat(green.lerp(green.lightened(0.25), t), 0.5), Vector3(0.62, 1.0, 0.22), 10)
		lf.rotation = Vector3(sin(a) * (1.0 - t * 0.6), -a + PI / 2.0, cos(a) * (1.0 - t * 0.6))


## 칸 안에 붙는 것들
func _booth(b: Node3D, f: int, g: int, k: int, s: float, S: Dictionary) -> void:
	var x: float = PLAN[f].st[g][k]
	var c := x + 0.6
	var e := _ends(f, g, k)
	var metal: Material = S.metal
	# 물통을 숨긴 낮은 벽과 그 위 선반
	var x0 := maxf(x + 0.0, float(e[0]) - 0.001)
	var x1 := minf(x + SW, float(e[1]) + 0.001)
	_bx(b, x0, x1, 0.0, 1.12, 2.93, ZO, s, S.stone if S.wain == null else S.wain)
	_bx(b, x0, x1, 1.12, 1.14, 2.9, ZO, s, S.stone if S.rail == null else S.rail)
	WcLook.toilet(b, c, s, S.white, metal)
	# 물 내리는 판
	Mk.soft(b, Vector3(0.22, 0.14, 0.012), Vector3(c, 0.98, s * 2.926), metal, 0.004)
	for q: float in [-1.0, 1.0]:
		Mk.cyl(b, 0.038 if q < 0.0 else 0.03, 0.006, Vector3(c + q * 0.047, 0.98, s * 2.919), Mk.mat(Color("#e4e7e8"), 0.18, 0.7), Vector3(90, 0, 0), -1.0, 28)
	# 비데 조작판, 비상벨 (글씨는 _stall)
	WcLook.remote(_wall_node(b, _side(float(e[1]), 0.92, s * 2.42, -1.0)), fl, _tmp())
	WcLook.bell(_wall_node(b, _side(float(e[0]), 0.98, s * 2.46, 1.0)), fl, _tmp())
	# 두루마리 휴지: 선반이 달린 걸이
	var rx: float = e[1]
	Mk.soft(b, Vector3(0.12, 0.01, 0.17), Vector3(rx - 0.06, 0.79, s * 2.42), metal, 0.004)
	Mk.box(b, Vector3(0.006, 0.09, 0.05), Vector3(rx - 0.003, 0.75, s * 2.42), metal)
	Mk.cyl(b, 0.008, 0.14, Vector3(rx - 0.062, 0.725, s * 2.42), metal, Vector3(90, 0, 0), -1.0, 12)
	Mk.cyl(b, 0.052, 0.105, Vector3(rx - 0.062, 0.725, s * 2.42), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(90, 0, 0), -1.0, 28)
	Mk.cyl(b, 0.02, 0.108, Vector3(rx - 0.062, 0.725, s * 2.42), Mk.mat(Color("#b59a78"), 0.9), Vector3(90, 0, 0), -1.0, 16)
	Mk.box(b, Vector3(0.001, 0.08, 0.1), Vector3(rx - 0.114, 0.69, s * 2.42), Mk.mat(Color("#fbfaf6"), 0.95))
	# 옷걸이와 작은 휴지통
	var lx: float = e[0]
	Mk.cyl(b, 0.018, 0.006, Vector3(lx + 0.003, 1.65, s * 2.1), metal, Vector3(0, 0, 90), -1.0, 16)
	Mk.cyl(b, 0.006, 0.05, Vector3(lx + 0.028, 1.65, s * 2.1), metal, Vector3(0, 0, 90), -1.0, 10)
	Mk.sph(b, 0.01, Vector3(lx + 0.055, 1.65, s * 2.1), metal, Vector3.ONE, 10)
	Mk.cyl(b, 0.085, 0.24, Vector3(x + SW - 0.14, 0.12, s * 2.8), S.trim, Vector3.ZERO, 0.092, 24)
	Mk.cyl(b, 0.093, 0.012, Vector3(x + SW - 0.14, 0.246, s * 2.8), metal, Vector3.ZERO, -1.0, 24)


## 세면대: 긴 테라조 판에 네모난 개수대 셋, 얇은 크롬 수전, 홈을 판 어두운 기둥, 낮춘 천장.
func _vanity(b: Node3D, s: float, wood: Material, dark: Material, black: Material, stone: Material, white: Material, chrome: Material) -> void:
	_bx(b, 1.41, X1, 0.84, 0.88, 0.05, 0.17, s, stone)
	_bx(b, 1.41, X1, 0.84, 0.88, 0.49, 0.6, s, stone)
	_bx(b, 1.41, X1, 0.7, 0.84, 0.56, 0.6, s, stone)
	var edge := 1.41
	for x: float in [2.1, 3.25, 4.4]:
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
	# 낮춘 천장
	_bx(b, 1.41, X1, 2.25, 2.5, 0.05, 0.88, s, dark)
	var rim := Mk.mat(Color("#c9ccce"), 0.3, 0.8)
	for x: float in [2.1, 3.25, 4.4]:
		Mk.cyl(b, 0.056, 0.004, Vector3(x, 2.2485, s * 0.5), rim, Vector3.ZERO, -1.0, 24)


## 소변기 두 대. xs: 자리 (줄 틀), 등은 바깥벽 쪽
func _urinals(b: Node3D, s: float, xs: Array, S: Dictionary) -> void:
	var white: Material = S.white
	var a: float = float(xs[0]) - 0.31
	var e: float = float(xs[1]) + 0.305
	# 칸막이: 소변기마다 오른쪽, 앞방 쪽에 자리가 있으면 첫 소변기 왼쪽에도 (1.23.1). 위 선반은 칸막이에서 끊긴다
	var ds: Array = []
	if float(xs[0]) - 0.292 > X0 + 0.25:
		ds.append(float(xs[0]) - 0.28)
	for x: float in xs:
		ds.append(x + 0.28)
	var cut := a
	for dx: float in ds:
		if dx > cut and dx < e:
			if dx - 0.012 - cut > 0.05:
				_bx(b, cut, dx - 0.012, 1.2, 1.22, 2.95, ZO, s, S.panel)
			cut = dx + 0.012
	if e - cut > 0.05:
		_bx(b, cut, e, 1.2, 1.22, 2.95, ZO, s, S.panel)
	for dx: float in ds:
		_bx(b, dx - 0.012, dx + 0.012, 0.45, 1.5, 2.62, ZO, s, S.panel)
	for x: float in xs:
		Mk.soft(b, Vector3(0.36, 0.74, 0.07), Vector3(x, 0.78, s * 3.018), white, 0.03)
		var bowl := [Vector2(0.0, 0.0), Vector2(0.05, 0.004), Vector2(0.11, 0.04), Vector2(0.155, 0.12), Vector2(0.168, 0.21), Vector2(0.163, 0.22), Vector2(0.148, 0.215), Vector2(0.135, 0.13), Vector2(0.09, 0.07), Vector2(0.0, 0.05)]
		Mk.part(b, Goods.lathe(bowl, 32), Vector3(x, 0.4, s * 2.92), white, Vector3.ZERO, Vector3(1.0, 1.0, 1.12))
		for q: float in [-1.0, 1.0]:
			Mk.soft(b, Vector3(0.034, 0.56, 0.15), Vector3(x + q * 0.158, 0.85, s * 2.965), white, 0.015)
		Mk.cyl(b, 0.02, 0.003, Vector3(x, 0.456, s * 2.92), S.metal, Vector3.ZERO, -1.0, 16)
		Mk.box(b, Vector3(0.11, 0.07, 0.016), Vector3(x, 1.32, s * 3.042), S.metal)
		Mk.cyl(b, 0.012, 0.004, Vector3(x, 1.32, s * 3.032), S.trim, Vector3(90, 0, 0), -1.0, 16)


# --- 안내판 -----------------------------------------------------------------------------------------

## 화장실 안의 안내판 (1.23.0: 자리는 층마다 다르다, PLAN의 board)
func _screen(f: int, g: int, n: Node3D) -> void:
	var B: Array = PLAN[f].board[g]
	var h := _wall_node(n, on_wall(str(B[0]), float(B[1]), g, float(B[2])))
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
## (1.23.0: 안내판이 붙은 벽마다 지도도 그쪽으로 돌려 그린다. 위가 보고 있는 벽 쪽이다).
const B_BG := Color("#15181c")
const B_LINE := Color("#3b4249")
const B_OK := Color("#39c46d")
const B_USE := Color("#f39a2b")
const B_RED := Color("#ef4637")
const B_YEL := Color("#f5c842")
const MAP_O := Vector2(786, 404)
const MAP_K := 106.0
## 지도에서 위로 가는 쪽 (x, z): 안내판을 보고 선 사람의 앞
var _mup := Vector2(1, 0)


## 지도 위의 자리: x 안쪽으로, z 옆으로 (m)
func _mp(x: float, z: float) -> Vector2:
	var v := Vector2(x - 2.5, z)
	return MAP_O + Vector2(v.dot(Vector2(-_mup.y, _mup.x)), -v.dot(_mup)) * MAP_K


func _mr(cv: Control, x0: float, x1: float, z0: float, z1: float, c: Color, fill := true, w := 2.0) -> Rect2:
	var r := Rect2(_mp(x0, z0), Vector2.ZERO).expand(_mp(x1, z1))
	cv.draw_rect(r, c, fill, -1.0 if fill else w)
	return r


## 줄 틀 F 안의 자리 (x, |z|)를 지도 위로
func _mf(F: Array, x: float, v: float) -> Vector2:
	var p: Vector3 = (F[0] as Transform3D) * Vector3(x, 0, float(F[1]) * v)
	return _mp(p.x, p.z)


func _mfr(cv: Control, F: Array, x0: float, x1: float, v0: float, v1: float, c: Color) -> Rect2:
	var r := Rect2(_mf(F, x0, v0), Vector2.ZERO).expand(_mf(F, x1, v1))
	cv.draw_rect(r, c)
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
	var P: Dictionary = PLAN[f]
	var B: Array = P.board[me_g]
	var to := on_wall(str(B[0]), float(B[1]), me_g)
	_mup = Vector2(-to.basis.z.x, -to.basis.z.z).round()
	# 바닥: 앞방, 남자 · 여자 화장실
	_mr(cv, 0.0, 1.3, -1.9, 1.9, Color("#2a3036"))
	for g in 2:
		var s := 1.0 if g == 0 else -1.0
		_mr(cv, X0, float(XE[f]), s * 0.03, s * ZO, Color("#1f3247") if g == 0 else Color("#3d2430"))
	for g in 2:
		var i := f * 2 + g
		var s := 1.0 if g == 0 else -1.0
		var R: Dictionary = rooms[i]
		# 세면대
		var W := wall_run(str(P.wash), g)
		_mfr(cv, W, float(P.vx[g][0]) + 0.06, float(P.vx[g][1]) - 0.06, 0.08, 0.58, Color("#59636c"))
		for x: float in P.sinks[g]:
			var sp := _mf(W, x, 0.34)
			_oval(cv, sp, 18.0, 18.0, Color("#cfe6f5"))
			_oval(cv, sp, 11.0, 11.0, Color("#7fb6d8"))
		# 칸
		var F := run_of(f, g)
		var st: Array = P.st[g]
		var back := (_mf(F, 0.0, 1.0) - _mf(F, 0.0, 0.0)).normalized()
		for k in st.size():
			var x0: float = st[k]
			var used := str(R.stalls[k].who) != ""
			var bell := bool(R.bells[k])
			var c := B_USE if used else B_OK
			if bell:
				c = B_RED if blink else Color("#8f241b")
			var r := _mfr(cv, F, x0 + 0.05, x0 + SW - 0.05, ZF + 0.06, ZO - 0.05, c)
			# 문 (칸의 통로 쪽)
			if used:
				cv.draw_line(_mf(F, x0 + 0.08, ZF + 0.02), _mf(F, x0 + 0.6, ZF + 0.02), Color.WHITE, 5.0)
			_toilet_mark(cv, r.get_center() + back * 28.0, back)
			_s(cv, r.get_center() - back * 38.0 + Vector2(0, 14), str(k + 1), 38, Color("#0f1215"), 1)
			if bell:
				_beacon(cv, r.get_center() - back * 4.0 + Vector2(absf(back.y) * 42.0, -absf(back.x) * 40.0 - 6.0), blink)
		if f in [1, 2]:
			# 청소 도구함
			var cx := 3.8 if f == 1 else 0.8
			_mfr(cv, F, cx + 0.05, cx + 0.57, ZF + 0.06, ZO - 0.05, Color("#454e56"))
		if g == 0:
			# 소변기
			var U := wall_run(str(P.ur[0]), g, "out")
			for x: float in P.ur[1]:
				var up := _mf(U, x, 2.84)
				cv.draw_rect(Rect2(up - Vector2(15, 15), Vector2(30, 30)), Color("#e9eef2"))
				_oval(cv, up, 9.0, 9.0, Color("#9fb4c2"))
		# 벽
		_mr(cv, X0, float(XE[f]), s * 0.03, s * ZO, wall, false, 4.0)
		# 들어가는 문
		cv.draw_line(_mp(X0, s * 0.72), _mp(X0, s * 1.48), Color("#1c2126"), 9.0)
		_s(cv, _mp(0.66, s * 1.12) + Vector2(0, 11), KIND[g], 32, Color("#7fb4ee") if g == 0 else Color("#ee8fa5"), 1)
	_mr(cv, 0.0, 1.3, -1.9, 1.9, wall, false, 4.0)
	if f == 0:
		cv.draw_line(_mp(0.25, 1.9), _mp(1.1, 1.9), B_BG, 9.0)
	else:
		cv.draw_line(_mp(0.0, -0.45), _mp(0.0, 0.45), B_BG, 9.0)
	# 지금 있는 곳 (안내판 앞)과, 가장 가까운 빈 칸까지의 길
	var F2 := run_of(f, me_g)
	var at: Vector3 = to * Vector3(0, 0, 0.62)
	var l: Vector3 = (F2[0] as Transform3D).affine_inverse() * at
	var v := l.z * float(F2[1])
	var go := -1
	var far := 99.0
	for k in (P.st[me_g] as Array).size():
		var dx := absf(float(P.st[me_g][k]) + 0.33 - l.x)
		if str(rooms[f * 2 + me_g].stalls[k].who) == "" and not bool(rooms[f * 2 + me_g].bells[k]) and dx < far:
			far = dx
			go = k
	if go >= 0:
		var xk := float(P.st[me_g][go]) + 0.33
		if far > 0.3:
			_path_mark(cv, [_mf(F2, l.x - 0.16 * signf(l.x - xk), v), _mf(F2, xk, v), _mf(F2, xk, ZF - 0.09)])
		else:
			_path_mark(cv, [_mf(F2, xk, v + 0.16), _mf(F2, xk, ZF - 0.09)])
	var me := _mp(at.x, at.z)
	cv.draw_circle(me + Vector2(0, -15), 13.0, B_RED)
	cv.draw_colored_polygon(PackedVector2Array([me + Vector2(-11, -8), me + Vector2(11, -8), me + Vector2(0, 11)]), B_RED)
	cv.draw_circle(me + Vector2(0, -15), 5.0, Color.WHITE)
	_s(cv, me + Vector2(0, 32), "현위치", 19, Color.WHITE, 1)
	# 색이 뜻하는 것
	for q in 3:
		var p := Vector2(404 + q * 124, 40)
		cv.draw_rect(Rect2(p - Vector2(0, 17), Vector2(22, 22)), [B_OK, B_USE, B_RED][q])
		_s(cv, p + Vector2(30, 2), ["비어 있음", "사용 중", "비상벨"][q], 20, Color("#dfe4e8"))


## 위에서 본 변기. back: 물통이 있는 쪽
func _toilet_mark(cv: Control, at: Vector2, back: Vector2) -> void:
	var side := back.orthogonal()
	var a := at + back * 15.0
	cv.draw_colored_polygon(PackedVector2Array([a - side * 17.0, a + side * 17.0, a + side * 17.0 + back * 13.0, a - side * 17.0 + back * 13.0]), Color.WHITE)
	var lie := absf(back.x) > 0.5
	_oval(cv, at - back * 2.0, 20.0 if lie else 14.0, 14.0 if lie else 20.0, Color.WHITE)
	_oval(cv, at - back * 3.0, 13.0 if lie else 8.5, 8.5 if lie else 13.0, Color("#9fb4c2"))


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
			here.append([str(ppl[q][1])])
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
			(R.omni[k] as OmniLight3D).light_color = Color("#ff2418") if red else R.tone
			(R.omni[k] as OmniLight3D).light_energy = [1.5, 1.5, 1.0][k] if red else [0.8, 0.8, 0.45][k] * lit
		var lm2 := R.lamp as StandardMaterial3D
		lm2.emission = Color("#ff3a2a") if red else R.tone
		lm2.emission_energy_multiplier = 2.2 if red else 3.0 * lit
	if f == 3 and bool(R.get("see", false)) != see:
		R.see = see
		_tune(i)
	if f == 2 and see and beat:
		_smart(i)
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
		if (st.sit as Node3D).visible != bool(st.guest):
			(st.sit as Node3D).visible = bool(st.guest)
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
		var up := 98.0 if bool(st["in"]) or bool(st.guest) else 0.0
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
		"wc_bidet":
			var bd := (int(rooms[i].stalls[int(a[2])].get("bd", 0)) + 1) % BIDET.size()
			return "비데 끄기" if bd == 0 else "비데 단추 · " + str(BIDET[bd])
		"wc_nurse":
			return "기저귀 교환대 접기" if bool(rooms[i].open) else "기저귀 교환대 펴기"
		"wc_mood":
			return "불빛 색 바꾸기"
		"wc_closet":
			return "청소 도구함 닫기" if bool(rooms[i].get("copen", false)) else "청소 도구함 열기"
		"wc_smart":
			return "거울 화면 바꾸기"
		"wc_tune":
			return "소리 바꾸기 · 지금 %s" % TUNE[int(rooms[i].tune)]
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
		"wc_bidet":
			var sb: Dictionary = R.stalls[int(a[2])]
			sb.bd = (int(sb.get("bd", 0)) + 1) % BIDET.size()
			Sfx.play("click", -8.0, 1.3)
			if int(sb.bd) == 3:
				_play(i, "dryer", -17.0, 1.3)
			return ["비데를 껐어요", "따뜻한 물로 씻어요. 물 온도는 38도예요", "물줄기가 앞쪽으로 옮겨 가요", "따뜻한 바람으로 말려요"][int(sb.bd)]
		"wc_nurse":
			R.open = not bool(R.open)
			Sfx.play("thud", -10.0, 1.2 if bool(R.open) else 1.45)
			create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(R.fold, "rotation_degrees:x", 90.0 if bool(R.open) else 0.0, 0.55)
			return "교환대를 폈어요" if bool(R.open) else "교환대를 접었어요"
		"wc_closet":
			R.copen = not bool(R.copen)
			Sfx.play("thud", -12.0, 1.3 if bool(R.copen) else 1.5)
			create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(R.closet, "rotation_degrees:y", float(R.cturn) if bool(R.copen) else 0.0, 0.6)
			return "청소 도구함을 열었어요. 대걸레와 휴지, 세제가 들어 있어요" if bool(R.copen) else "청소 도구함을 닫았어요"
		"wc_mood":
			R.mood = (int(R.get("mood", 0)) + 1) % MOOD.size()
			R.tone = Color(str(MOOD[R.mood][1]))
			if not bool(R.get("red", false)):
				for k in 3:
					(R.omni[k] as OmniLight3D).light_color = R.tone
				(R.lamp as StandardMaterial3D).emission = R.tone
			Sfx.play("click", -8.0, 1.1)
			return "불빛을 %s 색으로 바꿨어요" % MOOD[R.mood][0]
		"wc_smart":
			R.show = (int(R.show) + 1) % 3
			Sfx.play("click", -10.0, 1.4)
			_smart(i)
			return ["거울에 시간과 날씨를 띄웠어요", "거울에 화장실 상태를 띄웠어요", "거울 화면을 껐어요"][int(R.show)]
		"wc_tune":
			R.tune = (int(R.tune) + 1) % 3
			Sfx.play("click", -10.0, 0.9)
			_tune(i)
			return ["소리를 껐어요", "물소리를 틀었어요", "잔잔한 음악을 틀었어요"][int(R.tune)]
		"wc_bell":
			Sfx.play("click")
			var bk := int(a[2])
			if bool(R.bells[bk]):
				bell_off(i, bk)
				said_bell.emit(false, title(i), bk + 1)
				return ""
			R.bells[bk] = true
			R.bell = R.bells.find(true)
			R.bell_t = 0.0
			R.bell_n = (bk + 2) % 3
			fl.ctrl._log_add("비상벨 · %s %d번 칸" % [title(i), bk + 1])
			bell_rang.emit(i, bk)
			changed.emit()
			said_bell.emit(true, title(i), bk + 1)
		"wc_door":
			var st: Dictionary = R.stalls[int(a[2])]
			if str(st.who) != "" and str(st.who) != "나":
				Sfx.play("thud", -8.0, 1.5)
				return "똑똑. 사용 중이에요 (%s)" % str(st.who)
			st.want = not bool(st.want)
			st.empty = 0.0
	return ""


# --- 층마다 다른 것 (1.23.0) -----------------------------------------------------------------------------

## 청소 도구함 문: 벽 쪽에 경첩이 있어 E로 열고 닫는다 (1.23.1)
func _closet(f: int, g: int, r: Node3D, S: Dictionary) -> void:
	var i := f * 2 + g
	var R: Dictionary = rooms[i]
	var F := run_of(f, g)
	var cx := 3.8 if f == 1 else 0.8
	var rs: float = F[1]
	var w := -1.0 if f == 1 else 1.0  # 경첩에서 문 끝으로 가는 쪽 (벽은 2층이 cx + 0.6 쪽, 3층이 cx 쪽)
	var hx := cx + 0.57 if f == 1 else cx + 0.03
	var d := _wall_node(r, (F[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(hx, 0, rs * ZF)))
	var h := _wall_node(d, Transform3D.IDENTITY)
	var b := _wall_node(h, Transform3D.IDENTITY)
	var a := cx + 0.002 - hx
	var e := cx + 0.6 - hx
	var mid := (a + e) / 2.0
	_bx(b, a, e, 0.0, 2.1, -0.015, 0.02, rs, S.panel_d)
	_bx(b, w * 0.02 - 0.002, w * 0.02 + 0.002, 0.06, 2.04, -0.0165, -0.0145, rs, S.trim)
	Mk.box(b, Vector3(0.016, 0.16, 0.02), Vector3(w * 0.49, 1.05, rs * -0.026), S.metal)
	for q in 5:
		_bx(b, mid - 0.12, mid + 0.12, 1.8 + q * 0.03, 1.81 + q * 0.03, -0.018, -0.014, rs, S.trim)
	Mk.merge(b)
	fl._text(h, "청소 도구함", Vector3(mid, 1.6, rs * -0.0165), 46, Color("#f4efe4") if f == 1 else S.num, Mk.font_b, 0.0008, 180.0 if rs > 0.0 else 0.0)
	R.closet = h
	R.copen = false
	R.cturn = 90.0 * signf(rs * w)
	_solid(f, cx, cx + 0.6, rs * (ZF - 0.02), rs * ZO, 2.1, F[0])
	_touch(f, "wc_closet:%d" % i, Vector3(0.58, 1.6, 0.12), Vector3(cx + 0.3, 1.0, rs * (ZF - 0.08)), F[0])


## 청소 도구함 안: 선반 두 칸 (두루마리 휴지 · 세제 · 수건), 노란 물통과 대걸레, 빗자루, 접은 미끄럼 주의 판, 작은 등
func _closet_in(b: Node3D, cx: float, s: float, S: Dictionary) -> void:
	var white := Mk.mat(Color("#f6f6f2"), 0.9)
	var yellow := Mk.mat(Color("#f2c230"), 0.45)
	var grey := Mk.mat(Color("#7d8287"), 0.5, 0.3)
	for y: float in [1.2, 1.6]:
		_bx(b, cx + 0.02, cx + 0.58, y - 0.02, y, ZO - 0.36, ZO, s, S.panel)
		_bx(b, cx + 0.02, cx + 0.58, y - 0.05, y - 0.02, ZO - 0.36, ZO - 0.34, s, S.trim)
	for q in 8:
		Mk.cyl(b, 0.054, 0.1, Vector3(cx + 0.1 + (q % 4) * 0.13, 1.23, s * (ZO - 0.1 - int(q / 4.0) * 0.13)), white, Vector3.ZERO, -1.0, 20)
		Mk.cyl(b, 0.018, 0.101, Vector3(cx + 0.1 + (q % 4) * 0.13, 1.23, s * (ZO - 0.1 - int(q / 4.0) * 0.13)), Mk.mat(Color("#c9b9a0"), 0.9), Vector3.ZERO, -1.0, 12)
	for q in 3:
		var bx := cx + 0.09 + q * 0.1
		var bc: Color = [Color("#3b7dd8"), Color("#47a86b"), Color("#e07a9b")][q]
		Mk.soft(b, Vector3(0.075, 0.2, 0.06), Vector3(bx, 1.7, s * (ZO - 0.14)), Mk.mat(bc, 0.35), 0.02)
		Mk.cyl(b, 0.014, 0.04, Vector3(bx, 1.82, s * (ZO - 0.14)), white, Vector3.ZERO, -1.0, 12)
	for q in 3:
		Mk.soft(b, Vector3(0.2, 0.045, 0.24), Vector3(cx + 0.45, 1.623 + q * 0.046, s * (ZO - 0.15)), Mk.fabric([Color("#e9e5dc"), Color("#9cc7d9"), Color("#e9e5dc")][q]), 0.015)
	# 바닥: 바퀴 달린 노란 물통, 짜는 틀, 대걸레
	var bz := ZF + 0.5
	Mk.soft(b, Vector3(0.36, 0.26, 0.3), Vector3(cx + 0.3, 0.17, s * bz), yellow, 0.03)
	Mk.box(b, Vector3(0.3, 0.004, 0.24), Vector3(cx + 0.3, 0.3, s * bz), Mk.mat(Color("#5d7f8f"), 0.1))
	Mk.soft(b, Vector3(0.14, 0.1, 0.26), Vector3(cx + 0.38, 0.35, s * bz), grey, 0.01)
	for q in 4:
		Mk.cyl(b, 0.022, 0.02, Vector3(cx + 0.16 + (q % 2) * 0.28, 0.022, s * (bz - 0.11 + int(q / 2.0) * 0.22)), Mk.mat(Color("#222428"), 0.6), Vector3(0, 0, 90), -1.0, 14)
	Mk.tube(b, [Vector3(cx + 0.24, 0.2, s * bz), Vector3(cx + 0.26, 1.42, s * (ZO - 0.06))], 0.011, Mk.mat(Color("#3e6fb0"), 0.4))
	Mk.soft(b, Vector3(0.14, 0.08, 0.14), Vector3(cx + 0.24, 0.24, s * bz), Mk.fabric(Color("#d8d3c7")), 0.03)
	# 빗자루와 쓰레받기
	Mk.tube(b, [Vector3(cx + 0.08, 0.12, s * (ZF + 1.0)), Vector3(cx + 0.07, 1.38, s * (ZO - 0.03))], 0.01, Mk.mat(Color("#2f6e4e"), 0.4))
	Mk.soft(b, Vector3(0.05, 0.12, 0.24), Vector3(cx + 0.08, 0.07, s * (ZF + 0.98)), Mk.mat(Color("#c98a3a"), 0.85), 0.01)
	Mk.box(b, Vector3(0.24, 0.006, 0.2), Vector3(cx + 0.42, 0.004, s * (ZF + 1.15)), Mk.mat(Color("#3e6fb0"), 0.4))
	# 접어 세워 둔 미끄럼 주의 판
	Mk.box(b, Vector3(0.025, 0.6, 0.3), Vector3(cx + 0.56, 0.31, s * (ZF + 0.95)), yellow, Vector3(0, 0, 3))
	# 작은 등
	Mk.box(b, Vector3(0.3, 0.01, 0.08), Vector3(cx + 0.3, 2.094, s * (ZF + 0.7)), Mk.glow(Color("#fff3dc"), 1.4))


## 2층 불빛 색
const MOOD := [["햇살", "#ffeedd"], ["복숭아", "#ffb9a0"], ["바다", "#9ad4ff"], ["라벤더", "#cdb0ff"], ["풀잎", "#b4f0bd"]]
## 지하 소리판
const TUNE := ["끔", "물소리", "잔잔한 음악"]
## 비데 단추
const BIDET := ["정지", "세정", "비데", "건조"]
## 2층 여자 화장실의 화장대 의자 (Floors.SEATS에 더한다)
var seats: Array = []


func _extras(f: int, g: int, r: Node3D) -> void:
	var i := f * 2 + g
	var R: Dictionary = rooms[i]
	var S := WcLook.style(f, g)
	if f in [1, 2]:
		_closet(f, g, r, S)
	match f:
		0:
			_nurse(f, g, r, S)
		1:
			# 불빛 색을 고르는 동그란 판
			var T := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(1.41, 1.22, 1.72 if g == 0 else -1.72))
			var n := _wall_node(r, T)
			var b := _wall_node(n, Transform3D.IDENTITY)
			Mk.cyl(b, 0.085, 0.014, Vector3(0, 0, 0.007), S.white, Vector3(90, 0, 0), 0.082, 40)
			Mk.cyl(b, 0.03, 0.01, Vector3(0, 0, 0.018), S.metal, Vector3(90, 0, 0), 0.028, 32)
			for q in MOOD.size():
				var a := PI / 2.0 - TAU * q / MOOD.size()
				Mk.cyl(b, 0.0125, 0.008, Vector3(cos(a) * 0.055, sin(a) * 0.055, 0.016), Mk.glow(Color(str(MOOD[q][1])).darkened(0.05), 0.9), Vector3(90, 0, 0), 0.011, 24)
			Mk.merge(b)
			fl._text(n, "불빛", Vector3(0, -0.105, 0.002), 40, S.num, Mk.font_b, 0.0006)
			_touch(f, "wc_mood:%d" % i, Vector3(0.22, 0.22, 0.06), Vector3(0, 0, 0.03), T)
			if g == 1:
				_powder(f, r, S)
		2:
			var T := on_wall("out", 2.63, g, 1.62)
			var n := _wall_node(r, T)
			R.smart = [fl._text(n, "", Vector3(-0.8, 0.375, 0.02), 150, Color("#f6fbff"), Mk.font_b, 0.0007, 0.0, false), fl._text(n, "", Vector3(-0.8, 0.275, 0.02), 54, Color("#e2ecf4"), Mk.font_b, 0.0007, 0.0, false),
				fl._text(n, "", Vector3(-0.8, 0.205, 0.02), 54, Color("#e2ecf4"), Mk.font_b, 0.0007, 0.0, false)]
			for lb: Label3D in R.smart:
				lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			R.show = 0
			_touch(f, "wc_smart:%d" % i, Vector3(1.7, 0.7, 0.05), Vector3(0, 0.14, 0.025), T)
			_smart(i)
			if g == 1:
				# 전신 거울
				var L := on_wall("mid", 2.06, g, 1.0)
				var m := _wall_node(r, L)
				var b := _wall_node(m, Transform3D.IDENTITY)
				for q: float in [-1.0, 1.0]:
					Mk.box(b, Vector3(0.022, 1.784, 0.03), Vector3(q * 0.331, 0, 0.015), S.trim)
					Mk.box(b, Vector3(0.64, 0.022, 0.03), Vector3(0, q * 0.881, 0.015), S.trim)
				Mk.merge(b)
				var fm := Mirror.make(m, Vector2(0.64, 1.74), Vector3(0, 0, 0.012))
				fm.reach = 2.6
		3:
			# 물소리 · 잔잔한 음악을 고르는 유리판
			var T := on_wall("end", 1.43, g, 1.18)
			var n := _wall_node(r, T)
			var b := _wall_node(n, Transform3D.IDENTITY)
			Mk.soft(b, Vector3(0.13, 0.19, 0.012), Vector3(0, 0, 0.006), Mk.mat(Color("#14171a"), 0.1), 0.005)
			Mk.box(b, Vector3(0.1, 0.001, 0.001), Vector3(0, 0.05, 0.0125), S.metal)
			Mk.merge(b)
			fl._text(n, "소리", Vector3(0, 0.0725, 0.0128), 40, Color("#e9ddc8"), Mk.font_b, 0.0005, 0.0, false)
			R.tune = 1
			R.dots = []
			for q in 3:
				var y := 0.022 - q * 0.042
				fl._text(n, ["물소리", "잔잔한 음악", "끔"][q], Vector3(0.012, y, 0.0128), 32, Color("#cfd5d9"), Mk.font_b, 0.0005, 0.0, false)
				var dm := Mk.glow(Color("#e9b65c"), 1.6).duplicate() as StandardMaterial3D
				Mk.cyl(n, 0.0045, 0.002, Vector3(-0.047, y, 0.0128), dm, Vector3(90, 0, 0), -1.0, 16)
				(R.dots as Array).append(dm)
			_touch(f, "wc_tune:%d" % i, Vector3(0.16, 0.22, 0.06), Vector3(0, 0, 0.03), T)
			var p := AudioStreamPlayer3D.new()
			p.bus = "Env"
			p.unit_size = 2.0
			p.max_distance = 6.0
			p.position = Vector3(3.95, 2.4, 1.3 if g == 0 else -1.3)
			r.add_child(p)
			R.tune_p = p
			_tune(i)


## 1층: 벽에서 내려 펴는 기저귀 교환대
func _nurse(f: int, g: int, r: Node3D, S: Dictionary) -> void:
	var i := f * 2 + g
	var T := on_wall("mid", 2.0, g, 1.02)
	var n := _wall_node(r, T)
	var shell := Mk.mat(Color("#f3f2ec"), 0.4)
	var grey := Mk.mat(Color("#cfd2cd"), 0.5)
	var b := _wall_node(n, Transform3D.IDENTITY)
	Mk.soft(b, Vector3(0.86, 0.5, 0.05), Vector3(0, 0, 0.025), shell, 0.018)
	Mk.box(b, Vector3(0.74, 0.38, 0.002), Vector3(0, 0, 0.0505), grey)
	Mk.box(b, Vector3(0.3, 0.05, 0.03), Vector3(0, 0.15, 0.06), S.panel)
	Mk.cyl(b, 0.012, 0.8, Vector3(0, -0.225, 0.058), S.metal, Vector3(0, 0, 90), -1.0, 16)
	Mk.merge(b)
	# 내려오는 판: 닫으면 겉이, 펴면 푹신한 안쪽이 보인다
	var lf := Node3D.new()
	lf.position = Vector3(0, -0.225, 0.058)
	n.add_child(lf)
	Mk.soft(lf, Vector3(0.86, 0.46, 0.036), Vector3(0, 0.235, 0.026), shell, 0.016)
	Mk.soft(lf, Vector3(0.72, 0.34, 0.012), Vector3(0, 0.23, 0.005), Mk.mat(Color("#a9cbb8"), 0.7), 0.006)
	for q: float in [-1.0, 1.0]:
		Mk.box(lf, Vector3(0.03, 0.4, 0.024), Vector3(q * 0.4, 0.23, 0.0), shell)
		Mk.box(lf, Vector3(0.26, 0.04, 0.004), Vector3(q * 0.15, 0.22, -0.003), Mk.mat(Color("#2f6e57"), 0.8))
	Mk.soft(lf, Vector3(0.07, 0.056, 0.01), Vector3(0, 0.22, -0.006), Mk.mat(Color("#e8e6de"), 0.5), 0.004)
	Mk.box(lf, Vector3(0.12, 0.02, 0.012), Vector3(0, 0.425, 0.047), S.metal)
	# 겉의 아기 그림
	var ink := Mk.mat(Color("#2f6e57"), 0.5)
	Mk.cyl(lf, 0.036, 0.003, Vector3(-0.2, 0.285, 0.0445), ink, Vector3(90, 0, 0), -1.0, 28)
	Mk.part(lf, Goods.extrude(Hvac._rounded(0.076, 0.088, 0.03), 0.003), Vector3(-0.2, 0.198, 0.0445), ink)
	for q: float in [-1.0, 1.0]:
		Mk.part(lf, Goods.extrude(Hvac._rounded(0.024, 0.07, 0.012), 0.003), Vector3(-0.2 + q * 0.054, 0.208, 0.0445), ink, Vector3(0, 0, q * 42.0))
		Mk.part(lf, Goods.extrude(Hvac._rounded(0.028, 0.062, 0.013), 0.003), Vector3(-0.2 + q * 0.03, 0.14, 0.0445), ink, Vector3(0, 0, q * 24.0))
	Mk.merge(lf)
	fl._text(lf, "기저귀 교환대", Vector3(0.09, 0.235, 0.0445), 78, Color("#2f6e57"), Mk.font_b, 0.0006)
	rooms[i].fold = lf
	rooms[i].open = false
	_touch(f, "wc_nurse:%d" % i, Vector3(0.88, 0.52, 0.14), Vector3(0, 0, 0.07), T)
	_solid(f, -0.43, 0.43, 0.0, 0.1, 1.3, Transform3D(T.basis, Vector3(T.origin.x, 0, T.origin.z)))


## 2층 여자 화장실의 화장대: 낮은 테라조 판, 전구를 두른 거울, 동그란 의자 둘
func _powder(f: int, r: Node3D, S: Dictionary) -> void:
	var T := on_wall("out", 2.03, 1, 0.0)
	var n := _wall_node(r, T)
	var b := _wall_node(n, Transform3D.IDENTITY)
	var pink := Mk.fabric(Color("#e6a595"))
	Mk.soft(b, Vector3(1.1, 0.04, 0.32), Vector3(0, 0.75, 0.16), S.stone, 0.012)
	Mk.box(b, Vector3(1.0, 0.09, 0.26), Vector3(0, 0.685, 0.14), S.panel)
	for q: float in [-1.0, 1.0]:
		Mk.box(b, Vector3(0.12, 0.012, 0.012), Vector3(q * 0.25, 0.69, 0.276), S.trim)
		Mk.cyl(b, 0.014, 0.64, Vector3(q * 0.47, 0.32, 0.26), S.trim, Vector3.ZERO, 0.011, 14)
		Mk.cyl(b, 0.014, 0.64, Vector3(q * 0.47, 0.32, 0.04), S.trim, Vector3.ZERO, 0.011, 14)
		# 의자
		var c := Vector3(q * 0.27, 0, 0.56)
		Mk.cyl(b, 0.165, 0.012, c + Vector3(0, 0.006, 0), S.trim, Vector3.ZERO, 0.16, 36)
		Mk.cyl(b, 0.022, 0.38, c + Vector3(0, 0.2, 0), S.trim, Vector3.ZERO, -1.0, 18)
		Mk.part(b, Goods.lathe([Vector2(0.0, 0.0), Vector2(0.155, 0.0), Vector2(0.17, 0.012), Vector2(0.174, 0.04), Vector2(0.166, 0.066), Vector2(0.14, 0.08), Vector2(0.0, 0.086)], 40), c + Vector3(0, 0.385, 0), pink)
		Mk.cyl(b, 0.173, 0.012, c + Vector3(0, 0.41, 0), S.trim, Vector3.ZERO, -1.0, 40)
		_solid(f, c.x - 0.15, c.x + 0.15, 0.42, 0.7, 0.44, T)
		var at: Vector3 = xf(f) * (T * (c + Vector3(0, 0.5, 0)))
		seats.append([at, wrapf(deg_to_rad(float(AT[f][1])) + T.basis.get_euler().y, -PI, PI), xf(f) * (T * Vector3(c.x, 0, 1.0))])
	# 거울 테와 전구
	WcLook.rim(_wall_node(b, Transform3D(Basis.IDENTITY, Vector3(0, 1.32, 0.012))), WcLook.rrect(1.0, 0.72, 0.1), 0.014, S.white)
	var bulb: StandardMaterial3D = rooms[f * 2 + 1].lamp
	for q in 5:
		Mk.sph(b, 0.022, Vector3(-0.4 + q * 0.2, 1.715, 0.03), bulb, Vector3.ONE, 16)
	# 화장 솜 통, 휴지 상자, 작은 꽃병
	Mk.cyl(b, 0.035, 0.06, Vector3(-0.12, 0.8, 0.13), Mk.glass(Color(0.95, 0.98, 1.0, 0.35)), Vector3.ZERO, -1.0, 24)
	for q in 5:
		Mk.cyl(b, 0.027, 0.007, Vector3(-0.12, 0.777 + q * 0.0085, 0.13), Mk.mat(Color("#fbfaf6"), 0.95), Vector3.ZERO, -1.0, 20)
	Mk.soft(b, Vector3(0.22, 0.07, 0.115), Vector3(0.12, 0.805, 0.12), S.panel_d, 0.01)
	Mk.box(b, Vector3(0.07, 0.04, 0.002), Vector3(0.12, 0.855, 0.12), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(70, 0, 0))
	Mk.part(b, Goods.lathe([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.036, 0.03), Vector2(0.024, 0.075), Vector2(0.014, 0.1), Vector2(0.018, 0.115), Vector2(0.0, 0.11)], 24), Vector3(0.43, 0.77, 0.11), S.white)
	for q in 3:
		var a := Vector3([-0.03, 0.03, 0.0][q], [0.2, 0.22, 0.26][q], [0.0, 0.012, -0.012][q])
		Mk.tube(b, [Vector3(0.43, 0.87, 0.11), Vector3(0.43, 0.87, 0.11) + a * 0.5, Vector3(0.43, 0.8, 0.11) + a], 0.002, Mk.mat(Color("#6f9a6a"), 0.6))
		Mk.sph(b, 0.022, Vector3(0.43, 0.805, 0.11) + a, Mk.mat([Color("#f3c1b4"), Color("#f7e3a8"), Color("#e99a9a")][q], 0.7), Vector3(1, 0.75, 1), 12)
	Mk.merge(b)
	var pm := Mirror.make(n, Vector2(1.0, 0.72), Vector3(0, 1.32, 0.014), 0.0, [WcLook.rrect(1.0, 0.72, 0.1)])
	pm.reach = 2.6
	_solid(f, -0.55, 0.55, 0.0, 0.3, 0.8, T)


## 3층 거울에 뜨는 글
func _smart(i: int) -> void:
	var R: Dictionary = rooms[i]
	var t := Time.get_datetime_dict_from_system()
	var out: Array = ["", "", ""]
	match int(R.show):
		0:
			out = ["%02d:%02d" % [t.hour, t.minute], "%d월 %d일 %s요일" % [t.month, t.day, ["일", "월", "화", "수", "목", "금", "토"][t.weekday]],
				Wx.title(fl.weather) + ("  %d°" % roundi(fl.temp) if fl.real_weather == fl.weather and fl.temp != 0.0 else "")]
		1:
			out = ["%d칸 비어 있음" % vacant(i), "공기 %s · 실내 %d°" % [air(i), roundi(temp(i))], "휴지 %d%% · 물비누 %d%%" % [int(R.paper), int(R.soap)]]
	for k in 3:
		var lb: Label3D = R.smart[k]
		if lb.text != str(out[k]):
			lb.text = str(out[k])


## 지하 소리판: 안에 있을 때만 들린다
func _tune(i: int) -> void:
	var R: Dictionary = rooms[i]
	var k := int(R.tune)
	for q in 3:
		(R.dots[q] as StandardMaterial3D).emission_energy_multiplier = 1.8 if [1, 2, 0][q] == k else 0.0
		(R.dots[q] as StandardMaterial3D).albedo_color = Color("#e9b65c") if [1, 2, 0][q] == k else Color("#3a3f43")
	var p: AudioStreamPlayer3D = R.tune_p
	if k == 0 or not bool(R.get("see", false)) or not p.is_inside_tree():
		p.stop()
		return
	if k == 1:
		p.stream = EpsRoom._water_wav()
		p.pitch_scale = 0.62
		p.volume_db = -19.0
	else:
		var w: AudioStreamWAV = load("res://assets/audio/calm.wav")
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		p.stream = w
		p.pitch_scale = 1.0
		p.volume_db = -11.0
	p.play()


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
