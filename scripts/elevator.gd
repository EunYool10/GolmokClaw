class_name Elevator
extends Node3D
## 1.21.0: 지하 창고 · 1층 매장 · 2층 · 3층 상황실 · 3.5층을 잇는 엘리베이터.
## 층마다 똑같이 생긴 칸이 하나씩 있다. 문이 닫혀 있는 동안 타고 있는 사람을 다른 층 칸의 같은 자리로 옮기므로,
## 타는 사람에게는 칸이 움직인 것으로 보인다. 문은 지금 칸이 와 있는 층(at)에서만 열린다.
## 칸의 좌표: 문이 달린 벽의 겉면이 z 0, 복도 쪽이 +z, 칸 안은 z -0.2 .. -1.46.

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
const DOOR_H := 2.0
const SLIDE := 0.37
const HOLD := 6.0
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
var _faces: Array = []  # 층 표시 글자
var _btn: Array = []  # 층 단추의 불 (모든 칸이 같이 쓴다)
var _call_m: Array = []  # 층마다 부르는 단추의 불
var _hum: AudioStreamPlayer
var _bell := -1.0


static func xf(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(STOPS[i][3]))), STOPS[i][2])


## 이 자리가 몇 번째 층의 칸 안인지, 아니면 -1
static func cab_at(p: Vector3) -> int:
	for i in STOPS.size():
		var q: Vector3 = xf(i).affine_inverse() * p
		if absf(q.x) < 0.62 and q.z < -0.2 and q.z > -1.5 and absf(q.y) < 1.2:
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
	var wood := Floors._surf("wood", 0.8, 0.45, "wood_n", 0.35, "", Color("#8a6446"), 0.2)
	# 복도 쪽: 문틀, 문턱, 벽 속의 어두운 홈
	for sx in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.07, 2.09, 0.13), Vector3(sx * 0.435, 1.045, -0.037), steel)
		Mk.box(s, Vector3(0.02, 2.14, 0.11), Vector3(sx * 0.8, 1.07, -0.156), dark)
	Mk.box(s, Vector3(0.94, 0.09, 0.13), Vector3(0, 2.045, -0.037), steel)
	Mk.box(s, Vector3(1.62, 0.02, 0.11), Vector3(0, 2.13, -0.156), dark)
	Mk.box(s, Vector3(1.62, 0.012, 0.25), Vector3(0, -0.0035, -0.1), Mk.mat(Color("#9da1a6"), 0.4, 0.8))
	for z in [-0.06, -0.125, -0.17]:
		Mk.box(s, Vector3(0.8, 0.002, 0.012), Vector3(0, 0.003, z), dark)
	# 칸: 바닥, 벽, 천장
	Mk.box(s, Vector3(1.26, 0.03, 1.27), Vector3(0, -0.012, -0.84), Mk.mat(Color("#4a4b4e"), 0.32, 0.1))
	Mk.box(s, Vector3(0.98, 0.002, 1.0), Vector3(0, 0.004, -0.84), Mk.mat(Color("#85817a"), 0.3, 0.05))
	for q in [[Vector3(0.03, 2.28, 1.28), Vector3(-0.625, 1.14, -0.84)], [Vector3(0.03, 2.28, 1.28), Vector3(0.625, 1.14, -0.84)], [Vector3(1.28, 2.28, 0.03), Vector3(0, 1.14, -1.485)],
			[Vector3(0.24, 2.28, 0.02), Vector3(-0.52, 1.14, -0.213)], [Vector3(0.24, 2.28, 0.02), Vector3(0.52, 1.14, -0.213)], [Vector3(0.8, 0.27, 0.02), Vector3(0, 2.145, -0.213)]]:
		Mk.box(s, q[0], q[1], steel)
	for sx in [-1.0, 1.0]:
		for c in 3:
			var z := -0.42 - c * 0.415
			Mk.box(s, Vector3(0.008, 0.72, 0.4), Vector3(sx * 0.608, 0.47, z), wood)
			Mk.box(s, Vector3(0.008, 1.24, 0.4), Vector3(sx * 0.608, 1.56, z), pale)
		Mk.box(s, Vector3(0.012, 0.1, 1.25), Vector3(sx * 0.604, 0.055, -0.84), black)
	for c in 3:
		Mk.box(s, Vector3(0.385, 0.72, 0.008), Vector3(-0.395 + c * 0.395, 0.47, -1.468), wood)
	for sx in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.15, 1.24, 0.008), Vector3(sx * 0.52, 1.56, -1.468), pale)
	Mk.box(s, Vector3(1.2, 0.1, 0.012), Vector3(0, 0.055, -1.464), black)
	# 손잡이 (뒤와 왼쪽)
	Mk.tube(s, [Vector3(-0.55, 0.88, -0.5), Vector3(-0.55, 0.88, -1.37), Vector3(-0.51, 0.88, -1.41), Vector3(0.5, 0.88, -1.41)], 0.016, Mk.chrome())
	for p in [Vector3(-0.58, 0.88, -0.62), Vector3(-0.58, 0.88, -1.15)]:
		Mk.cyl(s, 0.007, 0.06, p, Mk.chrome(), Vector3(0, 0, 90), -1.0, 8)
	for x in [-0.3, 0.3]:
		Mk.cyl(s, 0.007, 0.06, Vector3(x, 0.88, -1.44), Mk.chrome(), Vector3(90, 0, 0), -1.0, 8)
	# 천장: 우유빛 조명판과 테두리, 환기 틈, 작은 카메라
	Mk.box(s, Vector3(1.26, 0.03, 1.27), Vector3(0, 2.275, -0.84), Mk.mat(Color("#e6e6e2"), 0.5))
	Mk.box(s, Vector3(0.9, 0.02, 0.92), Vector3(0, 2.253, -0.84), steel)
	Mk.box(s, Vector3(0.84, 0.008, 0.86), Vector3(0, 2.241, -0.84), Mk.glow(Color("#fff6e8"), 1.7))
	for x in [-0.53, 0.53]:
		for j in 5:
			Mk.box(s, Vector3(0.04, 0.002, 0.012), Vector3(x, 2.2585, -0.6 - j * 0.03), dark)
	Mk.sph(s, 0.035, Vector3(-0.54, 2.25, -1.38), black, Vector3(1, 0.7, 1), 16)
	# 조작반 (들어가서 오른쪽 벽, 문 쪽)
	var cp := Vector3(0.6, 0, -0.52)
	Mk.box(s, Vector3(0.012, 1.06, 0.27), cp + Vector3(-0.004, 1.3, 0), Mk.mat(Color("#d3d5d8"), 0.22, 0.9))
	Mk.box(s, Vector3(0.004, 0.13, 0.21), cp + Vector3(-0.012, 1.71, 0), Mk.mat(Color("#060708"), 0.1))
	for j in 24:
		Mk.box(s, Vector3(0.002, 0.004, 0.004), cp + Vector3(-0.0105, 0.84 + int(j / 8.0) * 0.012, -0.042 + (j % 8) * 0.012), dark)
	for j in 8:
		var bp := cp + Vector3(-0.012, _by(j), _bz(j))
		Mk.cyl(s, 0.033, 0.008, bp, Mk.chrome(), Vector3(0, 0, 90), -1.0, 24)
	# 왼쪽 벽: 층 안내
	Mk.box(s, Vector3(0.012, 0.62, 0.44), Vector3(-0.6, 1.5, -0.84), black)
	Mk.box(s, Vector3(0.004, 0.58, 0.4), Vector3(-0.592, 1.5, -0.84), Mk.mat(Color("#f7f5ef"), 0.8))
	# 문 앞 벽: 부르는 단추
	var sd: float = SIDE[i]
	var cx := sd * 0.6
	Mk.box(s, Vector3(0.115, 0.31, 0.012), Vector3(cx, 1.2, 0.006), Mk.mat(Color("#d3d5d8"), 0.22, 0.9))
	Mk.box(s, Vector3(0.088, 0.07, 0.003), Vector3(cx, 1.3, 0.0132), Mk.mat(Color("#060708"), 0.1))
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
	Mirror.make(n, Vector2(0.86, 1.2), Vector3(0, 1.56, -1.462)).reach = 2.6
	# 글자와 단추
	var num := ["B1", "1", "2", "3", "3.5"]
	for j in 8:
		var bp := cp + Vector3(-0.016, _by(j), _bz(j))
		var m: StandardMaterial3D = _btn[j] if j < 5 else Mk.mat([Color("#e7e6e0"), Color("#e7e6e0"), Color("#f2c53d")][j - 5], 0.35)
		Mk.cyl(n, 0.027, 0.006, bp, m, Vector3(0, 0, 90), -1.0, 24)
		var t: String = num[j] if j < 5 else ["◀ ▶", "▶ ◀", "비상"][j - 5]
		var l := fl._text(n, t, bp + Vector3(-0.0035, 0, 0), 62 if j < 4 else (46 if j == 4 else (30 if j < 7 else 34)), Color("#20242a"), Mk.font_b, 0.0005, -90.0, false)
		l.visibility_range_end = 2.6
		_use("ev:%s" % (("b%d" % j) if j < 5 else ["open", "close", "bell"][j - 5]) + ":%d" % i, Vector3(0.03, 0.094, 0.094), X * (cp + Vector3(-0.012, _by(j), _bz(j))), rot)
	_face(n, Vector3(0.6, 1.71, -0.52) + Vector3(-0.0145, 0, 0), 190, 0.0005, -90.0)
	fl._text(n, "정원 6명 · 450kg", cp + Vector3(-0.0105, 1.6, 0), 40, Color("#33383e"), Mk.font_b, 0.0005, -90.0, false).visibility_range_end = 2.6
	var rows := [["3.5", "지도 탁자 · 쉬는 자리"], ["3", "상황실 · 서버실 · 화장실"], ["2", "한정 기계 · 놀이방 · 쉼터"], ["1", "매장 · 골목 나가는 문"], ["B1", "창고 · EPS실 · 화장실"]]
	fl._text(n, "층 안내", Vector3(-0.589, 1.735, -0.84), 70, Color("#20242a"), Mk.font_b, 0.0006, 90.0, false)
	for r in rows.size():
		var y := 1.645 - r * 0.088
		var a := fl._text(n, rows[r][0], Vector3(-0.589, y, -0.675), 62, Color("#1f5fa8"), Mk.font_b, 0.0005, 90.0, false)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		a.offset = Vector2(0, 0)
		var b := fl._text(n, rows[r][1], Vector3(-0.589, y, -0.76), 40, Color("#33383e"), Mk.font_b, 0.0005, 90.0, false)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fl._text(n, "불이 나면 타지 말고 계단으로 대피하세요", Vector3(-0.589, 1.235, -0.84), 30, Color("#c8323d"), Mk.font_b, 0.0005, 90.0, false)
	_face(n, Vector3(cx, 1.3, 0.0152), 110, 0.0005, 0.0)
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
			Mk.box(leaf, Vector3(0.4, 2.06, 0.026), Vector3(0, 1.035, 0), pale)
			for fz in [-1.0, 1.0]:
				Mk.box(leaf, Vector3(0.004, 1.96, 0.002), Vector3(q * 0.15, 1.03, fz * 0.0135), steel)
				Mk.box(leaf, Vector3(0.004, 1.96, 0.002), Vector3(q * 0.04, 1.03, fz * 0.0135), steel)
			Mk.box(leaf, Vector3(0.006, 2.04, 0.028), Vector3(-q * 0.198, 1.035, 0), dark)
			lv[sx].append(leaf)
	_leaves.append(lv)
	for sx in [-1.0, 1.0]:
		fl._block(Vector3(0.1, 2.3, 1.4), X * Vector3(sx * 0.66, 1.15, -0.87), rot)
		fl._block(Vector3(0.3, 2.3, 0.12), X * Vector3(sx * 0.56, 1.15, -0.17), rot)
	fl._block(Vector3(1.4, 2.3, 0.1), X * Vector3(0, 1.15, -1.52), rot)
	_blocks.append(fl._block(Vector3(0.86, 2.1, 0.12), X * Vector3(0, 1.05, -0.15), rot))
	Mk.probe(n, Vector3(0, 1.12, -0.84), Vector3(1.22, 2.24, 1.26))
	var om := OmniLight3D.new()
	om.position = Vector3(0, 1.95, -0.84)
	om.omni_range = 1.7
	om.light_energy = 0.55
	om.light_color = Color(1.0, 0.96, 0.9)
	n.add_child(om)


## 조작반 단추 자리: 3.5 / 2 · 3 / 지하 · 1 / 열림 · 닫힘 / 비상
static func _by(j: int) -> float:
	return [1.31, 1.31, 1.405, 1.405, 1.5, 1.19, 1.19, 1.085][j]


static func _bz(j: int) -> float:
	return [-0.052, 0.052, -0.052, 0.052, 0.0, -0.052, 0.052, 0.0][j]


func _use(id: String, size: Vector3, pos: Vector3, rot: float) -> void:
	fl._usable(id, size, pos, rot)


func _face(n: Node3D, at_: Vector3, px: int, ps: float, rot: float) -> void:
	var l := fl._text(n, "1", at_, px, Color("#ff6a3c"), Mk.dot_b, ps, rot, false)
	l.modulate = Color("#ff7a4a")
	_faces.append(l)


## 1층 칸의 바깥 벽 (내 방 창밖으로 옆이 보인다)
func _outside(s: Node3D) -> void:
	var wall := Mk.mat(Color("#5b5e62"), 0.92)
	for sx in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.06, 3.1, 1.62), Vector3(sx * 0.7, 1.55, -0.94), wall)
	Mk.box(s, Vector3(1.46, 3.1, 0.06), Vector3(0, 1.55, -1.73), wall)
	Mk.box(s, Vector3(1.56, 0.08, 1.76), Vector3(0, 3.12, -0.93), Mk.mat(Color("#3d4044"), 0.8))
	Mk.cyl(s, 0.035, 3.0, Vector3(-0.765, 1.5, -1.55), Mk.mat(Color("#8b9098"), 0.5, 0.4), Vector3.ZERO, -1.0, 12)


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


## 문이 지나가는 자리에 서 있으면 닫지 않는다
func _in_door(p: Vector3) -> bool:
	var q: Vector3 = xf(at).affine_inverse() * p
	return absf(q.x) < 0.62 and q.z > -0.45 and q.z < 0.2 and absf(q.y) < 1.2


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
	for l: Label3D in _faces:
		l.text = s
