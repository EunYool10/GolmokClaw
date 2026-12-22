class_name Annex
extends Node3D
const Aud := preload("res://scripts/auditorium.gd")
## 1.20.0: 넓힌 상황실. 예전 방(x -4..4)의 오른쪽 벽을 트고 천장이 높은 홀(x 4.1..8.7)을 붙였다. 홀 뒤쪽은 유리 벽
## 서버실(x 8.75..13), 그 위가 3.5층이고 앞 벽을 따라 올라가는 계단으로 이어진다. 홀 벽에는 돌아가며 나오는 큰 화면과
## 세로 화면 넷, 트인 벽 위에는 글자가 흐르는 긴 전광판, 날씨 화면 옆에는 학교 시설 신고 현황이 있다.
## 좌표는 모두 상황실 기준(ControlRoom.P).

const EDGE := 8.7
const LOFT := 2.3
const TOP := 4.6
const S0 := 5.42
const RUN := 3.12
const Z0 := 2.36
const BACK := -3.5
const BOARD_URL := "https://schoolfix.onrender.com/api/board"
const WORD := {"pending": ["접수", Color("#a87412")], "reviewing": ["검토 중", Color("#a87412")], "assigned": ["담당 배정", Color("#2f6fd0")],
	"scheduled": ["예정", Color("#2f6fd0")], "in_progress": ["처리 중", Color("#2f6fd0")], "completed": ["완료", Color("#2f8f5b")]}

var cr: ControlRoom
var fl: Floors
## 돌아가며 나오는 큰 화면 (set_power가 같이 끈다)
var big: ShaderMaterial
var _big_i := 0
var _big_t := 0.0
var _tiles: Array = []  # [SubViewport, Control]
var _q := 0
var _qt := 0.0
var _http: HTTPRequest
var _sch: Dictionary = {}
var _sch_t := 0.0
var _sch_vp: SubViewport
var _sch_cv: Control
var _sch_fail := 0


static func P(v: Vector3) -> Vector3:
	return ControlRoom.P(v)


# --- 높이 -------------------------------------------------------------------------------------------

## 발 디디는 높이. 계단은 비탈로 치고, 3.5층은 이미 올라가 있을 때만 바닥이다 (밑은 서버실).
static func ground(p: Vector3) -> float:
	if p.x > 140.0:
		return Aud.ground(p)  # 1.23.1: 골목 문화회관
	var x := p.x - ControlRoom.O3.x
	if p.x < 20.0:
		return Street.ground(p)  # 1.23: 골목과 큰길의 인도
	if x < S0:
		return 0.0
	if x < EDGE:
		return clampf((x - S0) / RUN, 0.0, 1.0) * LOFT if p.z > Z0 and p.z < 3.6 else 0.0
	return LOFT if p.y > 1.5 else 0.0


static func is_up(p: Vector3) -> bool:
	return p.x < 140.0 and p.x - ControlRoom.O3.x >= EDGE and p.y > 1.5


## 날 때 발이 올라갈 수 있는 높이
static func top(p: Vector3) -> float:
	if p.x > 140.0:
		return Aud.top(p)
	var x := p.x - ControlRoom.O3.x
	if x >= EDGE:
		return LOFT + 0.55 if p.y > 1.5 else 0.2
	return 2.4 if x > 4.1 else 0.7


# --- 짓기 -------------------------------------------------------------------------------------------

func build() -> void:
	_shell()
	_stairs()
	_loft()
	_wing()
	_servers()
	_screens()
	_school()


func _om(at: Vector3, rng: float, e: float, c := Color(1.0, 0.96, 0.9)) -> void:
	var om := OmniLight3D.new()
	om.position = P(at)
	om.omni_range = rng
	om.light_energy = e
	om.light_color = c
	add_child(om)
	cr._lamps.append(om)


func _shell() -> void:
	var s := Node3D.new()
	s.position = ControlRoom.O3
	add_child(s)
	var wall := Mk.mat(Color("#d9d5cc"), 0.85)
	var back := Mk.mat(Color("#b9ad97"), 0.8)
	var dark := Mk.mat(Color("#1d2024"), 0.8)
	var base := Mk.mat(Color("#3a3d42"), 0.6)
	var trim := Mk.mat(Color("#2b2e33"), 0.55, 0.3)
	var white := Mk.mat(Color("#f0efea"), 0.7)
	Mk.box(s, Vector3(9.1, 0.02, 7.0), Vector3(8.55, -0.01, 0), Mk.tex_mat(Mk.tiles(Color("#3d434b"), Color("#383d45"), Color("#2c3036")), 0.95, Vector3(9.1, 7, 1)))
	# 1.22.0: the old room is open to the hall all the way to the video wall now: only the beam where its wall was,
	# the end post by the front wall, and the dark wall behind the screens running on from one room into the other
	Mk.box(s, Vector3(0.14, 3.0, 0.05), Vector3(4.05, 1.5, 3.475), trim)
	Mk.box(s, Vector3(0.1, 1.72, 7.1), Vector3(4.05, 3.86, 0), dark)
	Mk.box(s, Vector3(0.14, 0.06, 7.1), Vector3(4.05, 3.0, 0), trim)
	Mk.box(s, Vector3(1.17, 2.3, 0.02), Vector3(3.585, 1.55, -3.49), dark)
	# 1.21.0: the front wall has the elevator's two doorways in it (x 9.52..10.38), one above the other
	Mk.box(s, Vector3(5.42, 4.72, 0.1), Vector3(6.81, 2.36, 3.55), wall)
	Mk.box(s, Vector3(2.72, 4.72, 0.1), Vector3(11.74, 2.36, 3.55), wall)
	Mk.box(s, Vector3(0.86, 0.22, 0.1), Vector3(9.95, 2.19, 3.55), wall)
	Mk.box(s, Vector3(0.86, 0.34, 0.1), Vector3(9.95, 4.55, 3.55), wall)
	Mk.box(s, Vector3(9.0, 4.72, 0.1), Vector3(8.6, 2.36, -3.55), back)
	# 1.23.1: 3.5층 높이에 새 구역으로 가는 문 (z 0.9..2.2)
	Mk.box(s, Vector3(0.1, 4.72, 4.4), Vector3(13.05, 2.36, -1.3), wall)
	Mk.box(s, Vector3(0.1, 4.72, 1.3), Vector3(13.05, 2.36, 2.85), wall)
	Mk.box(s, Vector3(0.1, 2.3, 1.3), Vector3(13.05, 1.15, 1.55), wall)
	Mk.box(s, Vector3(0.1, 0.27, 1.3), Vector3(13.05, 4.585, 1.55), wall)
	Mk.box(s, Vector3(4.5, 3.9, 0.02), Vector3(6.42, 2.35, -3.49), dark)
	for b in [[Vector3(1.4, 0.1, 0.02), Vector3(4.8, 0.05, 3.49)], [Vector3(4.6, 0.1, 0.02), Vector3(6.4, 0.05, -3.478)]]:
		Mk.box(s, b[0], b[1], base)
	# the high ceiling: tiles, three long lamps on wires, a slot of light along the display wall
	Mk.box(s, Vector3(9.0, 0.06, 7.2), Vector3(8.6, 4.76, 0), Mk.mat(Color("#1b1e24"), 0.9))
	Mk.box(s, Vector3(8.9, 0.02, 7.0), Vector3(8.55, TOP, 0), Mk.tex_mat(Mk.tiles(Color("#efeee9"), Color("#ebeae4"), Color("#c3c4c0")), 0.85, Vector3(14.6, 11.4, 1)))
	var wire := Mk.mat(Color("#8d9196"), 0.35, 0.6)
	for x in [4.95, 6.85, 8.05]:
		Mk.box(s, Vector3(0.1, 0.06, 4.6), Vector3(x, 4.22, 0.0), trim)
		Mk.box(s, Vector3(0.076, 0.006, 4.54), Vector3(x, 4.188, 0.0), cr._lamp_mat)
		for z in [-1.9, 1.9]:
			Mk.cyl(s, 0.003, 0.36, Vector3(x, 4.42, z), wire, Vector3.ZERO, -1.0, 6)
	Mk.box(s, Vector3(4.4, 0.05, 0.1), Vector3(6.42, 4.5, -3.42), white)
	Mk.box(s, Vector3(4.3, 0.006, 0.05), Vector3(6.42, 4.472, -3.42), cr._lamp_mat)
	Mk.merge(s)
	_om(Vector3(5.6, 3.7, -1.5), 5.6, 0.85)
	_om(Vector3(5.6, 3.7, 1.7), 5.6, 0.8)
	_om(Vector3(7.7, 3.6, 0.2), 4.6, 0.55)
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	for p in [Vector3(6.0, 4.575, -1.7), Vector3(6.0, 4.575, 2.3), Vector3(10.9, 4.575, -2.4), Vector3(10.9, 4.575, 2.6), Vector3(11.0, 2.17, -1.5), Vector3(11.0, 2.17, 2.4)]:
		fl._sprinkler(P(p), brass)
	Mk.probe(self, P(Vector3(6.4, 2.3, 0)), Vector3(4.7, 4.6, 7.0))
	Mk.probe(self, P(Vector3(10.9, 3.4, 0)), Vector3(4.3, 2.3, 7.0))
	for b in [[Vector3(0.12, 1.7, 7.0), Vector3(4.05, 3.87, 0)], [Vector3(5.54, 4.8, 0.2), Vector3(6.76, 2.4, 3.55)], [Vector3(2.84, 4.8, 0.2), Vector3(11.79, 2.4, 3.55)],
			[Vector3(0.84, 0.16, 0.2), Vector3(9.95, 2.2, 3.55)], [Vector3(0.84, 0.4, 0.2), Vector3(9.95, 4.6, 3.55)],
			[Vector3(9.2, 4.8, 0.2), Vector3(8.6, 2.4, -3.55)], [Vector3(0.2, 4.8, 4.5), Vector3(13.05, 2.4, -1.35)],
			[Vector3(0.2, 4.8, 1.4), Vector3(13.05, 2.4, 2.9)], [Vector3(0.2, 2.2, 1.3), Vector3(13.05, 1.1, 1.55)]]:
		fl._block(b[0], P(b[1]))
	# the long sign over the opening: the same words as the one on the video wall
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.albedo_texture = cr._ticker_vp.get_texture()
	cr._panel_mats.append(tm)
	Mk.box(self, Vector3(0.03, 0.46, 6.1), P(Vector3(4.115, 3.5, 0)), Mk.mat(Color("#0b0c0e"), 0.5, 0.2))
	cr._screen(self, Vector2(6.0, 0.4), P(Vector3(4.1315, 3.5, 0)), tm, Vector3(0, 90, 0))
	Loft.text(self, "골목 뽑기방 통합 관제", P(Vector3(4.104, 4.1, 0)), 3.6, 0.34, Color("#e8ecef"), Mk.font_b, 90.0)


# --- 계단 -------------------------------------------------------------------------------------------

func _stairs() -> void:
	var s := Node3D.new()
	s.position = ControlRoom.O3
	add_child(s)
	var steel := Mk.mat(Color("#2b2e33"), 0.5, 0.4)
	var oak := Mk.mat(Color("#a9825a"), 0.55)
	var nose := Mk.mat(Color("#e0b84a"), 0.6)
	var alu := Mk.mat(Color("#b3b8bd"), 0.3, 0.7)
	var zc := 2.93
	var n := 12
	var rise := LOFT / n
	var run := RUN / n
	for k in n:
		var x := S0 + 0.12 + (k + 0.5) * run
		Mk.box(s, Vector3(run + 0.02, 0.045, 1.02), Vector3(x, (k + 1) * rise - 0.0225, zc), oak)
		Mk.box(s, Vector3(0.025, 0.006, 1.0), Vector3(x - run * 0.5 + 0.012, (k + 1) * rise + 0.002, zc), nose)
	# the two sloping beams under the ends of the treads
	var ang := atan2(LOFT, RUN)
	for z in [zc - 0.53, zc + 0.53]:
		Mk.box(s, Vector3(sqrt(LOFT * LOFT + RUN * RUN) - 0.06, 0.24, 0.035), Vector3(S0 + 0.12 + RUN / 2.0, LOFT / 2.0 - 0.04, z), steel, Vector3(0, 0, rad_to_deg(ang)))
	# the rail on the open side: a post on every other tread, three bars, the hand rail; another on the wall
	var up := Vector3(RUN, LOFT, 0) / RUN
	for k in range(0, n, 2):
		var x := S0 + 0.12 + (k + 0.5) * run
		Mk.cyl(s, 0.012, 0.98, Vector3(x, (k + 1) * rise + 0.47, zc - 0.5), alu, Vector3.ZERO, -1.0, 10)
	var a := Vector3(S0 + 0.12 + run * 0.5, rise, zc - 0.5)
	for h in [0.3, 0.52, 0.74]:
		Mk.tube(s, [a + Vector3(0, h, 0), a + up * (run * (n - 2)) + Vector3(0, h, 0)], 0.006, alu)
	Mk.tube(s, [a + Vector3(-0.1, 0.9, 0), a + Vector3(0, 0.95, 0), a + up * (run * (n - 2)) + Vector3(0, 0.95, 0), Vector3(EDGE, LOFT + 1.02, zc - 0.5)], 0.021, steel)
	var w := a + Vector3(0, 0, 0.98)
	Mk.tube(s, [w + Vector3(-0.1, 0.9, 0.03), w + Vector3(0, 0.95, 0), w + up * (run * (n - 2)) + Vector3(0, 0.95, 0)], 0.018, steel)
	for k in [1, 5, 9]:
		var q: Vector3 = w + up * (run * k) + Vector3(0, 0.95, 0)
		Mk.tube(s, [q, q + Vector3(0, -0.06, 0.02), q + Vector3(0, -0.06, 0.09)], 0.006, alu)
	# two filing cabinets in the high end under the steps
	var grey := Mk.mat(Color("#c3c7cc"), 0.55, 0.15)
	for k in 2:
		var cx := 7.92 + k * 0.5
		Mk.box(s, Vector3(0.48, 1.02, 0.6), Vector3(cx, 0.51, 3.1), grey)
		for d in 3:
			Mk.box(s, Vector3(0.45, 0.3, 0.008), Vector3(cx, 0.19 + d * 0.325, 2.797), Mk.mat(Color("#b3b8bd"), 0.5, 0.2))
			Mk.box(s, Vector3(0.13, 0.014, 0.014), Vector3(cx, 0.26 + d * 0.325, 2.788), alu)
	Mk.merge(s)
	Mk.box(self, Vector3(0.36, 0.16, 0.006), P(Vector3(6.06, 2.04, 3.497)), Mk.mat(Color("#2a2d33"), 0.5))
	fl._text(self, "3.5층 ↗", P(Vector3(6.06, 2.04, 3.492)), 84, Color("#eef2f6"), Mk.font_b, 0.001, 180.0)
	for k in 4:
		fl._block(Vector3(0.82, 1.35 + k * 0.6, 0.06), P(Vector3(5.86 + k * 0.8, (1.35 + k * 0.6) / 2.0, 2.4)))


# --- 3.5층 ------------------------------------------------------------------------------------------

func _loft() -> void:
	var s := Node3D.new()
	s.position = ControlRoom.O3
	add_child(s)
	var steel := Mk.mat(Color("#2b2e33"), 0.5, 0.4)
	var alu := Mk.mat(Color("#b3b8bd"), 0.3, 0.7)
	var oak := Mk.tex_mat(Mk.tiles(Color("#a88560"), Color("#9c7a56"), Color("#7d6044")), 0.6, Vector3(6, 14, 1))
	var y := LOFT
	Mk.box(s, Vector3(4.26, 0.1, 7.0), Vector3(10.87, y - 0.056, 0), Mk.mat(Color("#e6e4de"), 0.8))
	Mk.box(s, Vector3(4.26, 0.006, 7.0), Vector3(10.87, y - 0.003, 0), oak)
	Mk.box(s, Vector3(0.06, 0.24, 7.0), Vector3(EDGE, y - 0.122, 0), steel)
	# glass rail along the edge
	for k in 6:
		Mk.box(s, Vector3(0.04, 1.0, 0.04), Vector3(EDGE + 0.04, y + 0.5, -3.46 + k * 1.16), alu)
	for k in 5:
		Mk.box(s, Vector3(0.012, 0.82, 1.08), Vector3(EDGE + 0.04, y + 0.5, -2.88 + k * 1.16), Mk.glass(Color(0.75, 0.84, 0.9, 0.14)))
	Mk.box(s, Vector3(0.06, 0.035, 5.86), Vector3(EDGE + 0.04, y + 1.02, -0.56), steel)
	Mk.box(s, Vector3(0.02, 0.09, 5.86), Vector3(EDGE + 0.07, y + 0.045, -0.56), steel)
	# skirting
	for b in [[Vector3(0.02, 0.1, 4.38), Vector3(12.99, y + 0.05, -1.29)], [Vector3(0.02, 0.1, 1.28), Vector3(12.99, y + 0.05, 2.84)], [Vector3(0.7, 0.1, 0.02), Vector3(9.13, y + 0.05, 3.49)], [Vector3(2.56, 0.1, 0.02), Vector3(11.7, y + 0.05, 3.49)], [Vector3(4.2, 0.1, 0.02), Vector3(10.88, y + 0.05, -3.49)]]:
		Mk.box(s, b[0], b[1], Mk.mat(Color("#3a3d42"), 0.6))
	# downlights
	var rim := Mk.mat(Color("#f4f4f2"), 0.4)
	for x in [9.7, 11.0, 12.3]:
		for z in [-2.4, -0.4, 1.6]:
			if x == 11.0 and z == 1.6:
				continue
			Mk.cyl(s, 0.085, 0.01, Vector3(x, TOP - 0.013, z), rim, Vector3.ZERO, -1.0, 24)
			Mk.cyl(s, 0.066, 0.004, Vector3(x, TOP - 0.019, z), cr._lamp_mat, Vector3.ZERO, -1.0, 24)
	# the meeting table; its top is a lit map under glass
	var tc := Vector3(11.55, y, -1.25)
	Mk.soft(s, Vector3(1.06, 0.05, 1.9), tc + Vector3(0, 0.735, 0), Mk.mat(Color("#34373d"), 0.5), 0.02)
	for z in [-0.62, 0.62]:
		Mk.box(s, Vector3(0.08, 0.7, 0.08), tc + Vector3(0, 0.36, z), steel)
		Mk.box(s, Vector3(0.7, 0.03, 0.1), tc + Vector3(0, 0.016, z), steel)
	# along the front wall: a low cabinet with the coffee machine and cups
	var cab := Vector3(11.95, y, 3.26)
	Mk.box(s, Vector3(1.7, 0.76, 0.42), cab + Vector3(0, 0.38, 0), Mk.mat(Color("#c3c7cc"), 0.6, 0.1))
	Mk.box(s, Vector3(1.74, 0.03, 0.46), cab + Vector3(0, 0.775, 0), Mk.mat(Color("#a9825a"), 0.5))
	for k in 4:
		Mk.box(s, Vector3(0.41, 0.66, 0.006), cab + Vector3(-0.635 + k * 0.423, 0.39, -0.213), Mk.mat(Color("#b3b8bd"), 0.5, 0.15))
		Mk.box(s, Vector3(0.012, 0.12, 0.014), cab + Vector3(-0.635 + k * 0.423 + (0.17 if k % 2 == 0 else -0.17), 0.52, -0.222), alu)
	var blk := Mk.mat(Color("#16171a"), 0.35, 0.3)
	var cm := cab + Vector3(0.45, 0.79, 0.02)
	Mk.soft(s, Vector3(0.28, 0.34, 0.3), cm + Vector3(0, 0.17, 0.02), blk, 0.02)
	Mk.box(s, Vector3(0.2, 0.15, 0.1), cm + Vector3(0, 0.13, -0.14), Mk.mat(Color("#26282c"), 0.4, 0.3))
	Mk.box(s, Vector3(0.18, 0.01, 0.12), cm + Vector3(0, 0.02, -0.17), alu)
	Mk.cyl(s, 0.012, 0.03, cm + Vector3(0, 0.185, -0.17), alu, Vector3.ZERO, -1.0, 12)
	Mk.cyl(s, 0.034, 0.075, cm + Vector3(0, 0.064, -0.17), Mk.mat(Color("#f4f2ec"), 0.4), Vector3.ZERO, 0.04, 20)
	Mk.box(s, Vector3(0.08, 0.02, 0.003), cm + Vector3(0, 0.29, -0.132), Mk.glow(Color("#7fd0ff"), 0.9))
	for k in 3:
		Mk.cyl(s, 0.036, 0.08, cab + Vector3(0.02 + k * 0.095, 0.83, -0.04), Mk.mat([Color("#c8523d"), Color("#3f6f9a"), Color("#e6dcc4")][k], 0.4), Vector3.ZERO, 0.04, 20)
	for k in 5:
		Mk.box(s, Vector3(0.05, 0.27 - (k % 2) * 0.03, 0.2), cab + Vector3(-0.76 + k * 0.056, 0.925 - (k % 2) * 0.015, 0.02), Mk.mat([Color("#3f6f9a"), Color("#3f6f9a"), Color("#8a3a3a"), Color("#4b7a55"), Color("#4b7a55")][k], 0.6))
	# the white board with the week's checks, on the back wall
	var wb := Vector3(10.6, y + 1.42, -3.482)
	Mk.box(s, Vector3(1.7, 1.0, 0.02), wb, Mk.mat(Color("#f7f7f4"), 0.25))
	for g in [[Vector3(1.74, 0.025, 0.03), Vector3(0, 0.505, 0.004)], [Vector3(1.74, 0.025, 0.03), Vector3(0, -0.505, 0.004)], [Vector3(0.025, 1.03, 0.03), Vector3(0.86, 0, 0.004)], [Vector3(0.025, 1.03, 0.03), Vector3(-0.86, 0, 0.004)], [Vector3(0.7, 0.02, 0.07), Vector3(0, -0.515, 0.04)]]:
		Mk.box(s, g[0], wb + g[1], alu)
	Mk.merge(s)
	var ink := Color("#1d2a6b")
	fl._text(self, "이번 주 점검", P(wb + Vector3(-0.42, 0.36, 0.013)), 84, Color("#c8323d"), Mk.font_hand, 0.0012)
	fl._text(self, "월  소화전 · 비상벨\n화  카메라 렌즈 닦기\n수  서버실 온도\n목  에어컨 필터\n금  대피 훈련 안내문", P(wb + Vector3(-0.38, -0.08, 0.013)), 58, ink, Mk.font_hand, 0.0012)
	fl._text(self, "상황실 001\n3.5층 010\n서버실 011", P(wb + Vector3(0.5, 0.1, 0.013)), 60, ink, Mk.font_hand, 0.0012)
	cr._screen(self, Vector2(1.66, 0.92), P(tc + Vector3(0, 0.7625, 0)), cr.map_mat, Vector3(-90, -90, 0))
	# four chairs round it that you can sit on
	for c in [[Vector3(10.72, y, -1.75), -90.0, Vector3(10.2, y, -1.75)], [Vector3(10.72, y, -0.75), -90.0, Vector3(10.2, y, -0.8)], [Vector3(11.55, y, -2.62), 180.0, Vector3(10.85, y, -2.75)], [Vector3(11.55, y, 0.12), 0.0, Vector3(11.55, y, 0.8)]]:
		var n := Node3D.new()
		n.position = P(c[0])
		n.rotation_degrees.y = c[1]
		add_child(n)
		cr._chair(n, Vector3.ZERO)
		Mk.merge(n)
		fl._block(Vector3(0.46, 1.0, 0.46), P(c[0] + Vector3(0, 0.5, 0)))
		Floors.SEATS.append([P(c[0] + Vector3(0, 0.51, 0)), deg_to_rad(c[1]), P(c[2])])
	fl._block(Vector3(1.1, 0.9, 1.94), P(tc + Vector3(0, 0.45, 0)))
	fl._block(Vector3(1.78, 1.1, 0.5), P(cab + Vector3(0, 0.55, 0)))
	fl._block(Vector3(0.1, 1.05, 5.9), P(Vector3(EDGE + 0.04, y + 0.53, -0.57)))
	fl._plant(P(Vector3(9.2, y, -3.1)))
	fl._block(Vector3(0.4, 1.2, 0.4), P(Vector3(9.2, y + 0.6, -3.1)))
	_om(Vector3(10.9, 4.2, -1.3), 4.2, 0.6)
	_om(Vector3(10.6, 4.2, 1.7), 4.2, 0.5)


# --- 3.5층 새 구역 (1.23.1) ---------------------------------------------------------------------------------
## 3.5층 오른쪽 벽(x 13.05)의 문으로 들어가는 복도와 방 셋. 복도 위쪽에 가운데가 빈 둥근 탁자의 제1회의실과
## 복도 쪽 벽이 유리인 제2회의실, 아래쪽에 작업 책상 넷 · 할 일 판 · 모형 탁자가 있는 프로젝트실.
## 바닥은 3.5층과 같은 높이이고 밑은 비어 있다 (3층에서는 벽 너머라 보이지 않는다).

const WX0 := 13.1
const WX1 := 23.0
const WN := -5.0
const WS := 6.0
const WDOOR := Vector2(0.9, 2.2)


## 가운데가 빈 타원 판: 바깥 반지름 a × b, 폭 w, 두께 h
static func ring_mesh(a: float, b: float, w: float, h: float, seg := 56) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3(0, h / 2.0, 0)
	var sz := Vector3(a * 2.0, h, b * 2.0)
	for i in seg:
		var t0 := TAU * i / seg
		var t1 := TAU * (i + 1) / seg
		var o0 := Vector3(cos(t0) * a, 0, sin(t0) * b)
		var o1 := Vector3(cos(t1) * a, 0, sin(t1) * b)
		var i0 := Vector3(cos(t0) * (a - w), 0, sin(t0) * (b - w))
		var i1 := Vector3(cos(t1) * (a - w), 0, sin(t1) * (b - w))
		Mk._quad(st, [o0 + up, o1 + up, i1 + up, i0 + up], Vector3.UP, sz)
		Mk._quad(st, [o0 - up, o1 - up, i1 - up, i0 - up], Vector3.DOWN, sz)
		var n0 := Vector3(cos(t0) / a, 0, sin(t0) / b).normalized()
		var n1 := Vector3(cos(t1) / a, 0, sin(t1) / b).normalized()
		var fo := (n0 + n1).normalized()
		var u0 := float(i) / seg
		var u1 := float(i + 1) / seg
		Mk._tri_n(st, [o0 - up, o1 - up, o1 + up], [n0, n1, n1], [Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0)], fo)
		Mk._tri_n(st, [o0 - up, o1 + up, o0 + up], [n0, n1, n0], [Vector2(u0, 1), Vector2(u1, 0), Vector2(u0, 0)], fo)
		Mk._tri_n(st, [i0 - up, i1 - up, i1 + up], [-n0, -n1, -n1], [Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0)], -fo)
		Mk._tri_n(st, [i0 - up, i1 + up, i0 + up], [-n0, -n1, -n0], [Vector2(u0, 1), Vector2(u1, 0), Vector2(u0, 0)], -fo)
	st.generate_tangents()
	return Mk.from_arrays(st.commit_to_arrays())


## 앉을 수 있는 의자 하나 (yaw: 앉은 사람이 보는 쪽, stand: 일어나 서는 곳)
func _seat(par: Node3D, at: Vector3, yaw: float, stand: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	par.add_child(n)
	cr._chair(n, Vector3.ZERO)
	fl._block(Vector3(0.46, 1.0, 0.46), P(at + Vector3(0, 0.5, 0)), rad_to_deg(yaw))
	Floors.SEATS.append([P(at + Vector3(0, 0.51, 0)), yaw, P(stand)])


func _downlight(s: Node3D, x: float, z: float) -> void:
	Mk.cyl(s, 0.085, 0.01, Vector3(x, TOP - 0.013, z), Mk.mat(Color("#f4f4f2"), 0.4), Vector3.ZERO, -1.0, 24)
	Mk.cyl(s, 0.066, 0.004, Vector3(x, TOP - 0.019, z), cr._lamp_mat, Vector3.ZERO, -1.0, 24)


func _left(l: Label3D) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _wing() -> void:
	var s := Node3D.new()
	s.position = ControlRoom.O3
	add_child(s)
	var y := LOFT
	var h := TOP - LOFT
	var cx := (WX0 + WX1) / 2.0
	var wx := WX1 - WX0
	var cz := (WN + WS) / 2.0
	var dz := WS - WN
	var wall := Mk.mat(Color("#d9d5cc"), 0.85)
	var base := Mk.mat(Color("#3a3d42"), 0.6)
	var alu := Mk.mat(Color("#b3b8bd"), 0.3, 0.7)
	var steel := Mk.mat(Color("#2b2e33"), 0.5, 0.4)
	var blk := Mk.mat(Color("#16171a"), 0.4, 0.3)
	var white := Mk.mat(Color("#f2f1ed"), 0.5)
	var wood := Mk.mat(Color("#c9a77c"), 0.5)
	var door := Mk.mat(Color("#b08a62"), 0.55)
	var grey := Mk.mat(Color("#c3c7cc"), 0.6, 0.1)
	var gl := Mk.glass(Color(0.72, 0.82, 0.9, 0.13))
	var frost := Mk.glass(Color(0.95, 0.97, 1.0, 0.55))
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	var ink := Color("#1d2a6b")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3535
	# 바닥판, 복도 마루, 회의실 카펫, 프로젝트실 바닥, 들어오는 문턱
	Mk.box(s, Vector3(wx + 0.2, 0.1, dz + 0.2), Vector3(cx, y - 0.056, cz), Mk.mat(Color("#e6e4de"), 0.8))
	Mk.box(s, Vector3(wx, 0.006, 1.7), Vector3(cx, y - 0.003, 1.55), Mk.tex_mat(Mk.tiles(Color("#a88560"), Color("#9c7a56"), Color("#7d6044")), 0.6, Vector3(14, 2.4, 1)))
	Mk.box(s, Vector3(wx, 0.006, 0.7 - WN), Vector3(cx, y - 0.003, (WN + 0.7) / 2.0), Mk.tex_mat(Mk.tiles(Color("#5b6470"), Color("#56606b"), Color("#4c545e")), 0.95, Vector3(wx * 2.0, (0.7 - WN) * 2.0, 1)))
	Mk.box(s, Vector3(wx, 0.006, WS - 2.4), Vector3(cx, y - 0.003, (2.4 + WS) / 2.0), Mk.tex_mat(Mk.tiles(Color("#8f9399"), Color("#8a8e94"), Color("#7b7f85")), 0.9, Vector3(wx * 1.6, (WS - 2.4) * 1.6, 1)))
	Mk.box(s, Vector3(0.12, 0.008, WDOOR.y - WDOOR.x), Vector3(13.05, y + 0.001, (WDOOR.x + WDOOR.y) / 2.0), alu)
	# 천장
	Mk.box(s, Vector3(wx + 0.2, 0.06, dz + 0.2), Vector3(cx, TOP + 0.16, cz), Mk.mat(Color("#1b1e24"), 0.9))
	Mk.box(s, Vector3(wx, 0.02, dz), Vector3(cx, TOP, cz), Mk.tex_mat(Mk.tiles(Color("#efeee9"), Color("#ebeae4"), Color("#c3c4c0")), 0.85, Vector3(wx * 1.64, dz * 1.63, 1)))
	# 벽: 바깥 네 벽, 복도 양쪽 벽 (문 자리는 비운다), 두 회의실 사이 벽
	var segs := [[13.0, WX1 + 0.1, WN - 0.1, WN], [13.0, WX1 + 0.1, WS, WS + 0.1], [WX1, WX1 + 0.1, WN - 0.1, WS + 0.1],
		[13.0, WX0, WN - 0.1, -3.6], [13.0, WX0, 3.6, WS + 0.1],
		[WX0, 14.2, 0.65, 0.75], [15.1, 19.05, 0.65, 0.75], [18.95, 19.05, WN, 0.65], [WX0, 19.9, 2.35, 2.45], [20.8, WX1, 2.35, 2.45]]
	for g: Array in segs:
		var sz := Vector3(float(g[1]) - float(g[0]), h + 0.02, float(g[3]) - float(g[2]))
		var at := Vector3((float(g[0]) + float(g[1])) / 2.0, y + h / 2.0, (float(g[2]) + float(g[3])) / 2.0)
		Mk.box(s, sz, at, wall)
		fl._block(sz, P(at))
	for g: Array in [[14.2, 15.1, 0.7], [19.9, 20.8, 2.4]]:
		Mk.box(s, Vector3(0.9, TOP - y - 2.15, 0.1), Vector3((float(g[0]) + float(g[1])) / 2.0, (y + 2.15 + TOP) / 2.0, float(g[2])), wall)
	# 걸레받이
	for b: Array in [[WX0, 18.95, WN + 0.01], [19.05, WX1, WN + 0.01], [WX0, 14.2, 0.64], [15.1, 18.95, 0.64], [WX0, 14.2, 0.76], [15.1, 19.05, 0.76],
			[WX0, 19.9, 2.34], [20.8, WX1, 2.34], [WX0, 19.9, 2.46], [20.8, WX1, 2.46], [WX0, WX1, WS - 0.01]]:
		Mk.box(s, Vector3(float(b[1]) - float(b[0]), 0.1, 0.02), Vector3((float(b[0]) + float(b[1])) / 2.0, y + 0.05, float(b[2])), base)
	for b: Array in [[WN, 0.65, WX0 + 0.01], [2.45, WS, WX0 + 0.01], [WN, 0.65, WX1 - 0.01], [0.75, 2.35, WX1 - 0.01], [2.45, WS, WX1 - 0.01], [WN, 0.65, 18.94], [WN, 0.65, 19.06]]:
		Mk.box(s, Vector3(0.02, 0.1, float(b[1]) - float(b[0])), Vector3(float(b[2]), y + 0.05, (float(b[0]) + float(b[1])) / 2.0), base)
	# 들어오는 문틀 (3.5층 쪽과 복도 쪽)
	for z in [WDOOR.x - 0.025, WDOOR.y + 0.025]:
		Mk.box(s, Vector3(0.16, 2.15, 0.05), Vector3(13.05, y + 1.075, z), steel)
	Mk.box(s, Vector3(0.16, 0.05, WDOOR.y - WDOOR.x + 0.1), Vector3(13.05, y + 2.175, (WDOOR.x + WDOOR.y) / 2.0), steel)
	# 나무 문 둘: 문틀과 활짝 열어 벽 쪽에 붙인 문짝
	for d: Array in [[14.2, 0.7, -1.0], [19.9, 2.4, 1.0]]:
		var x0 := float(d[0])
		var z := float(d[1])
		for x in [x0, x0 + 0.9]:
			Mk.box(s, Vector3(0.05, 2.15, 0.14), Vector3(x, y + 1.075, z), steel)
		Mk.box(s, Vector3(0.95, 0.05, 0.14), Vector3(x0 + 0.45, y + 2.175, z), steel)
		var lz := z + float(d[2]) * 0.48
		Mk.box(s, Vector3(0.04, 2.1, 0.86), Vector3(x0 + 0.05, y + 1.06, lz), door)
		Mk.box(s, Vector3(0.05, 0.02, 0.12), Vector3(x0 + 0.05, y + 1.02, lz + float(d[2]) * 0.34), alu)
		fl._block(Vector3(0.06, 2.1, 0.86), P(Vector3(x0 + 0.05, y + 1.06, lz)))
	# 제2회의실의 유리 벽 (복도 쪽): 유리 셋, 눈높이 띠, 미닫이 유리문은 열려서 옆 유리 앞에
	var gz := 0.7
	for p: Array in [[19.05, 19.6], [20.5, 21.75], [21.75, WX1]]:
		var pw := float(p[1]) - float(p[0]) - 0.05
		var px := (float(p[0]) + float(p[1])) / 2.0
		Mk.box(s, Vector3(pw, h - 0.06, 0.012), Vector3(px, y + h / 2.0, gz), gl)
		Mk.box(s, Vector3(pw, 0.22, 0.002), Vector3(px, y + 1.2, gz + 0.008), frost)
	for x in [19.075, 19.6, 20.5, 21.75, WX1 - 0.025]:
		Mk.box(s, Vector3(0.05, h, 0.06), Vector3(x, y + h / 2.0, gz), alu)
	for yy in [y + 0.03, TOP - 0.03]:
		Mk.box(s, Vector3(WX1 - 19.05, 0.06, 0.06), Vector3((19.05 + WX1) / 2.0, yy, gz), alu)
	Mk.box(s, Vector3(0.9, 0.05, 0.06), Vector3(20.05, y + 2.17, gz), alu)
	Mk.box(s, Vector3(0.85, TOP - y - 2.2, 0.012), Vector3(20.05, (y + 2.2 + TOP) / 2.0, gz), gl)
	Mk.box(s, Vector3(1.9, 0.04, 0.05), Vector3(20.5, y + 2.17, gz + 0.07), alu)
	var dx := 20.98
	Mk.box(s, Vector3(0.86, 2.08, 0.012), Vector3(dx, y + 1.07, gz + 0.07), gl)
	for x in [dx - 0.43, dx + 0.43]:
		Mk.box(s, Vector3(0.04, 2.12, 0.03), Vector3(x, y + 1.07, gz + 0.07), alu)
	for yy in [y + 0.04, y + 2.11]:
		Mk.box(s, Vector3(0.9, 0.04, 0.03), Vector3(dx, yy, gz + 0.07), alu)
	Mk.cyl(s, 0.011, 0.5, Vector3(dx - 0.36, y + 1.05, gz + 0.11), Mk.chrome(), Vector3.ZERO, -1.0, 12)
	for p: Array in [[19.05, 19.6], [20.5, WX1]]:
		fl._block(Vector3(float(p[1]) - float(p[0]), h, 0.1), P(Vector3((float(p[0]) + float(p[1])) / 2.0, y + h / 2.0, gz)))
	fl._block(Vector3(0.9, 2.1, 0.06), P(Vector3(dx, y + 1.06, gz + 0.07)))
	# 방 이름판
	Mk.box(s, Vector3(0.44, 0.13, 0.006), Vector3(15.5, y + 1.55, 0.753), Mk.mat(Color("#2a2d33"), 0.5))
	Mk.box(s, Vector3(0.44, 0.13, 0.006), Vector3(21.25, y + 1.55, 2.347), Mk.mat(Color("#2a2d33"), 0.5))
	Mk.box(s, Vector3(0.56, 0.13, 0.003), Vector3(22.35, y + 1.55, gz + 0.012), Mk.mat(Color("#f4f6f8"), 0.4))
	Mk.box(s, Vector3(0.006, 0.13, 0.66), Vector3(12.997, y + 1.55, 0.5), Mk.mat(Color("#2a2d33"), 0.5))
	# --- 제1회의실: 가운데가 빈 둥근 탁자, 그 위의 둥근 등, 의자 열둘 ---
	var ta := Vector3(16.0, y, -2.2)
	var ra := 1.7
	var rb := 1.25
	var rw := 0.58
	Mk.part(s, ring_mesh(ra, rb, rw, 0.045), ta + Vector3(0, 0.74, 0), wood)
	Mk.part(s, ring_mesh(ra - rw + 0.07, rb - rw + 0.07, 0.025, 0.6), ta + Vector3(0, 0.42, 0), Mk.mat(Color("#4a4e55"), 0.6))
	for k in 10:
		var t := TAU * k / 10.0
		Mk.cyl(s, 0.028, 0.7, ta + Vector3(cos(t) * (ra - rw * 0.45), 0.36, sin(t) * (rb - rw * 0.45)), steel, Vector3.ZERO, -1.0, 12)
	Mk.part(s, ring_mesh(1.25, 0.85, 0.07, 0.05), ta + Vector3(0, 1.75, 0), steel)
	Mk.part(s, ring_mesh(1.24, 0.84, 0.05, 0.004), ta + Vector3(0, 1.723, 0), cr._lamp_mat)
	for k in 4:
		var t := TAU * k / 4.0 + PI / 4.0
		Mk.cyl(s, 0.003, h - 1.78, ta + Vector3(cos(t) * 1.21, (1.78 + h) / 2.0, sin(t) * 0.81), alu, Vector3.ZERO, -1.0, 6)
	for k in 12:
		var t := TAU * (k + 0.5) / 12.0
		var at := ta + Vector3(cos(t) * (ra + 0.42), 0, sin(t) * (rb + 0.42))
		var d := (ta - at).normalized()
		_seat(s, at, atan2(-d.x, -d.z), at - d * 0.62)
	fl._block(Vector3(ra * 2.0 + 0.04, 1.0, rb * 2.0 + 0.04), P(ta + Vector3(0, 0.5, 0)))
	# 북쪽 벽의 큰 화면 (회의 자료)
	Mk.box(s, Vector3(2.5, 1.45, 0.05), Vector3(16.0, y + 1.5, WN + 0.025), blk)
	Mk.box(s, Vector3(2.4, 1.35, 0.004), Vector3(16.0, y + 1.5, WN + 0.052), Mk.glow(Color("#e9eef2"), 0.3))
	Mk.box(s, Vector3(2.4, 0.2, 0.002), Vector3(16.0, y + 2.075, WN + 0.055), Mk.glow(Color("#24384a"), 0.4))
	# 서쪽 벽 화이트보드, 동쪽 벽 낮은 장 (물병 · 컵), 구석 화분
	var wb := Vector3(WX0 + 0.015, y + 1.45, -2.2)
	Mk.box(s, Vector3(0.02, 1.0, 1.8), wb, Mk.mat(Color("#f7f7f4"), 0.25))
	for g: Array in [[Vector3(0.03, 0.025, 1.84), Vector3(0.004, 0.505, 0)], [Vector3(0.03, 0.025, 1.84), Vector3(0.004, -0.505, 0)], [Vector3(0.03, 1.03, 0.025), Vector3(0.004, 0, 0.91)], [Vector3(0.03, 1.03, 0.025), Vector3(0.004, 0, -0.91)], [Vector3(0.07, 0.02, 0.7), Vector3(0.04, -0.515, 0)]]:
		Mk.box(s, g[0], wb + g[1], alu)
	var cb := Vector3(18.7, y, -2.2)
	Mk.box(s, Vector3(0.45, 0.74, 1.8), cb + Vector3(0, 0.37, 0), grey)
	Mk.box(s, Vector3(0.48, 0.03, 1.84), cb + Vector3(0, 0.755, 0), wood)
	for k in 4:
		Mk.box(s, Vector3(0.006, 0.64, 0.43), cb + Vector3(-0.228, 0.37, -0.66 + k * 0.44), Mk.mat(Color("#b3b8bd"), 0.5, 0.15))
	for k in 4:
		Mk.cyl(s, 0.032, 0.22, cb + Vector3(0.02, 0.88, 0.35 + k * 0.08), Mk.glass(Color(0.7, 0.85, 0.95, 0.4)), Vector3.ZERO, -1.0, 14)
		Mk.cyl(s, 0.018, 0.03, cb + Vector3(0.02, 1.005, 0.35 + k * 0.08), Mk.mat(Color("#2f6fd6"), 0.5), Vector3.ZERO, -1.0, 10)
	for k in 6:
		Mk.cyl(s, 0.036, 0.08, cb + Vector3(-0.06 + (k % 2) * 0.1, 0.81, -0.5 + floori(k / 2.0) * 0.1), Mk.mat(Color("#f4f2ec"), 0.4), Vector3.ZERO, 0.03, 16)
	fl._block(Vector3(0.5, 1.0, 1.84), P(cb + Vector3(0, 0.5, 0)))
	fl._plant(P(Vector3(13.5, y, -4.6)))
	fl._block(Vector3(0.4, 1.2, 0.4), P(Vector3(13.5, y + 0.6, -4.6)))
	fl._plant(P(ta))
	for p: Array in [[14.0, -4.1], [18.0, -4.1], [14.0, -0.35], [18.0, -0.35]]:
		_downlight(s, p[0], p[1])
	# --- 제2회의실: 긴 탁자와 의자 여섯, 화상 회의 화면, 작은 화이트보드 ---
	var tb := Vector3(21.0, y, -2.3)
	Mk.soft(s, Vector3(1.1, 0.04, 2.5), tb + Vector3(0, 0.74, 0), white, 0.015)
	for z in [-0.95, 0.95]:
		Mk.box(s, Vector3(0.08, 0.72, 0.08), tb + Vector3(0, 0.36, z), steel)
		Mk.box(s, Vector3(0.8, 0.03, 0.08), tb + Vector3(0, 0.015, z), steel)
	Mk.box(s, Vector3(0.06, 0.05, 1.9), tb + Vector3(0, 0.69, 0), steel)
	Mk.cyl(s, 0.13, 0.03, tb + Vector3(0, 0.775, 0), blk, Vector3.ZERO, -1.0, 3)
	Mk.cyl(s, 0.05, 0.004, tb + Vector3(0, 0.792, 0), Mk.mat(Color("#3a3d42"), 0.6), Vector3.ZERO, -1.0, 16)
	for z in [-3.2, -2.3, -1.4]:
		_seat(s, Vector3(20.08, y, z), -PI / 2.0, Vector3(19.5, y, z))
		_seat(s, Vector3(21.92, y, z), PI / 2.0, Vector3(22.5, y, z))
	fl._block(Vector3(1.14, 1.0, 2.54), P(tb + Vector3(0, 0.5, 0)))
	Mk.box(s, Vector3(1.7, 0.98, 0.05), Vector3(21.0, y + 1.5, WN + 0.025), blk)
	Mk.box(s, Vector3(1.62, 0.9, 0.004), Vector3(21.0, y + 1.5, WN + 0.052), Mk.glow(Color("#1c2733"), 0.3))
	for k in 3:
		Mk.box(s, Vector3(0.46, 0.26, 0.002), Vector3(20.5 + k * 0.5, y + 1.24, WN + 0.055), Mk.glow([Color("#3b5068"), Color("#4b5d48"), Color("#5d4b48")][k], 0.35))
	var wb2 := Vector3(19.065, y + 1.45, -2.3)
	Mk.box(s, Vector3(0.02, 0.85, 1.3), wb2, Mk.mat(Color("#f7f7f4"), 0.25))
	for g: Array in [[Vector3(0.03, 0.025, 1.34), Vector3(0.004, 0.43, 0)], [Vector3(0.03, 0.025, 1.34), Vector3(0.004, -0.43, 0)]]:
		Mk.box(s, g[0], wb2 + g[1], alu)
	fl._plant(P(Vector3(22.55, y, -4.55)))
	fl._block(Vector3(0.4, 1.2, 0.4), P(Vector3(22.55, y + 0.6, -4.55)))
	for p: Array in [[20.2, -4.0], [21.9, -4.0], [20.2, -0.6], [21.9, -0.6]]:
		_downlight(s, p[0], p[1])
	# --- 프로젝트실: 작업 책상 넷, 할 일 판, 모형 탁자, 선반 ---
	var mons := [-2, -3, -8, -9, -5, -10, -4, -6]
	for k in 4:
		var x := 14.35 + k * 1.5
		var dk := Vector3(x, y, 5.6)
		Mk.box(s, Vector3(1.4, 0.035, 0.7), dk + Vector3(0, 0.735, 0), white)
		for sx in [-0.67, 0.67]:
			Mk.box(s, Vector3(0.03, 0.72, 0.66), dk + Vector3(sx, 0.36, 0), grey)
		Mk.box(s, Vector3(1.32, 0.4, 0.02), dk + Vector3(0, 0.52, 0.32), grey)
		for m in 2:
			var mx := x - 0.3 + m * 0.6
			Mk.box(s, Vector3(0.22, 0.012, 0.16), Vector3(mx, y + 0.759, 5.78), blk)
			Mk.box(s, Vector3(0.04, 0.26, 0.03), Vector3(mx, y + 0.89, 5.83), blk)
			Mk.box(s, Vector3(0.56, 0.33, 0.025), Vector3(mx, y + 1.07, 5.81), blk)
			cr._screen(self, Vector2(0.53, 0.3), P(Vector3(mx, y + 1.07, 5.796)), cr._mat_for(int(mons[(k * 2 + m) % mons.size()])), Vector3(0, 180, 0))
		Mk.box(s, Vector3(0.42, 0.015, 0.14), dk + Vector3(0, 0.76, -0.16), blk)
		Mk.box(s, Vector3(0.06, 0.02, 0.1), dk + Vector3(0.32, 0.762, -0.15), blk)
		if rng.randf() < 0.75:
			Mk.cyl(s, 0.036, 0.09, dk + Vector3(-0.5, 0.797, -0.12), Mk.mat([Color("#c8523d"), Color("#3f6f9a"), Color("#e6dcc4")][k % 3], 0.4), Vector3.ZERO, 0.032, 16)
		_seat(s, Vector3(x, y, 4.95), PI, Vector3(x, y, 4.35))
		fl._block(Vector3(1.44, 1.0, 0.74), P(dk + Vector3(0, 0.5, 0)))
	Mk.box(s, Vector3(5.6, 0.04, 0.16), Vector3(16.6, TOP - 0.02, 5.1), white)
	Mk.box(s, Vector3(5.5, 0.004, 0.1), Vector3(16.6, TOP - 0.042, 5.1), cr._lamp_mat)
	# 할 일 판 (복도 쪽 벽 안쪽): 세 칸에 붙임쪽지
	var kb := Vector3(16.3, y + 1.5, 2.46)
	Mk.box(s, Vector3(3.6, 1.2, 0.02), kb, Mk.mat(Color("#f7f7f4"), 0.3))
	for g: Array in [[Vector3(3.64, 0.025, 0.03), Vector3(0, 0.6, 0.004)], [Vector3(3.64, 0.025, 0.03), Vector3(0, -0.6, 0.004)], [Vector3(0.025, 1.22, 0.03), Vector3(1.81, 0, 0.004)], [Vector3(0.025, 1.22, 0.03), Vector3(-1.81, 0, 0.004)]]:
		Mk.box(s, g[0], kb + g[1], alu)
	for x in [-0.6, 0.6]:
		Mk.box(s, Vector3(0.008, 1.1, 0.004), kb + Vector3(x, -0.02, 0.012), Mk.mat(Color("#8d949b"), 0.6))
	Mk.box(s, Vector3(3.5, 0.006, 0.004), kb + Vector3(0, 0.4, 0.012), Mk.mat(Color("#8d949b"), 0.6))
	var notes := [Color("#f5d76e"), Color("#f2a7b8"), Color("#9fd3e8"), Color("#b9e0a5")]
	for c in 3:
		var n: int = [5, 3, 4][c]
		for j in n:
			var nx := -1.2 + c * 1.2 + (-0.34 + (j % 3) * 0.34)
			var ny := 0.24 - floori(j / 3.0) * 0.26
			Mk.box(s, Vector3(0.2, 0.17, 0.004), kb + Vector3(nx, ny, 0.014), Mk.mat(notes[rng.randi() % notes.size()], 0.8), Vector3(0, 0, rng.randf_range(-5.0, 5.0)))
	# 모형 탁자: 큰 도면과 골목 모형
	var tp := Vector3(21.6, y, 4.2)
	Mk.soft(s, Vector3(1.9, 0.04, 1.1), tp + Vector3(0, 0.74, 0), wood, 0.012)
	for p: Array in [[-0.88, -0.48], [0.88, -0.48], [-0.88, 0.48], [0.88, 0.48]]:
		Mk.box(s, Vector3(0.05, 0.72, 0.05), tp + Vector3(p[0], 0.36, p[1]), steel)
	Mk.box(s, Vector3(0.9, 0.002, 0.62), tp + Vector3(-0.42, 0.761, 0.05), Mk.mat(Color("#f4f6f8"), 0.8))
	var plan := Mk.mat(Color("#3a6ea8"), 0.7)
	for l: Array in [[Vector3(0.8, 0.001, 0.006), Vector3(-0.42, 0.7625, -0.2)], [Vector3(0.8, 0.001, 0.006), Vector3(-0.42, 0.7625, 0.3)], [Vector3(0.006, 0.001, 0.5), Vector3(-0.82, 0.7625, 0.05)],
			[Vector3(0.006, 0.001, 0.5), Vector3(-0.02, 0.7625, 0.05)], [Vector3(0.006, 0.001, 0.5), Vector3(-0.42, 0.7625, 0.05)], [Vector3(0.4, 0.001, 0.006), Vector3(-0.62, 0.7625, 0.05)]]:
		Mk.box(s, l[0], tp + l[1], plan)
	Mk.box(s, Vector3(0.62, 0.02, 0.42), tp + Vector3(0.5, 0.77, 0.0), Mk.mat(Color("#d8cfc0"), 0.8))
	Mk.box(s, Vector3(0.62, 0.002, 0.08), tp + Vector3(0.5, 0.781, 0.02), Mk.mat(Color("#55595f"), 0.8))
	for k in 7:
		var bh := rng.randf_range(0.05, 0.17)
		var bz := -0.12 if k < 4 else 0.13
		Mk.box(s, Vector3(0.11, bh, 0.1), tp + Vector3(0.27 + (k % 4) * 0.15, 0.78 + bh / 2.0, bz), Mk.mat([Color("#f2f1ed"), Color("#d9d5cc"), Color("#c3c7cc")][k % 3], 0.7))
	_seat(s, Vector3(21.0, y, 3.32), PI, Vector3(21.0, y, 2.8))
	_seat(s, Vector3(22.2, y, 3.32), PI, Vector3(22.2, y, 2.8))
	_seat(s, Vector3(21.6, y, 5.08), 0.0, Vector3(21.6, y, 5.6))
	fl._block(Vector3(1.94, 1.0, 1.14), P(tp + Vector3(0, 0.5, 0)))
	# 서쪽 벽 선반: 상자와 서류철
	var sh := Vector3(13.32, y, 3.7)
	for z in [-0.8, 0.8]:
		Mk.box(s, Vector3(0.4, 1.9, 0.03), sh + Vector3(0, 0.95, z), grey)
	Mk.box(s, Vector3(0.02, 1.9, 1.6), sh + Vector3(-0.19, 0.95, 0), grey)
	for k in 5:
		Mk.box(s, Vector3(0.4, 0.025, 1.6), sh + Vector3(0, 0.02 + k * 0.465, 0), grey)
	var cols := [Color("#2d5d8a"), Color("#8a3a3a"), Color("#3f6b4a"), Color("#c49a2c"), Color("#3c3f46")]
	for k in 4:
		var by := 0.035 + k * 0.465
		if k % 2 == 0:
			var z := -0.74
			while z < 0.7:
				var bw := rng.randf_range(0.05, 0.08)
				var bh := rng.randf_range(0.28, 0.34)
				Mk.box(s, Vector3(0.3, bh, bw - 0.006), sh + Vector3(0.02, by + bh / 2.0, z + bw / 2.0), Mk.mat(cols[rng.randi() % cols.size()], 0.6))
				z += bw
		else:
			for j in 3:
				Mk.box(s, Vector3(0.34, 0.24, 0.44), sh + Vector3(0.02, by + 0.12, -0.5 + j * 0.5), Mk.mat(Color("#c8a77a"), 0.85))
	fl._block(Vector3(0.42, 1.9, 1.64), P(sh + Vector3(0, 0.95, 0)))
	fl._plant(P(Vector3(22.6, y, 5.6)))
	fl._block(Vector3(0.4, 1.2, 0.4), P(Vector3(22.6, y + 0.6, 5.6)))
	for p: Array in [[14.6, 3.3], [18.0, 3.3], [21.0, 4.2], [22.2, 4.2]]:
		_downlight(s, p[0], p[1])
	# --- 복도: 등, 끝의 정수기 ---
	for x in [14.6, 17.3, 20.0, 22.0]:
		_downlight(s, x, 1.55)
	# 복도 남쪽 벽의 액자 셋 (색 면 그림), 북쪽 벽의 층 안내판
	var arts := [[Color("#d8c9a8"), Color("#3f6f9a"), Color("#c8523d")], [Color("#e3e0d6"), Color("#4b7a55"), Color("#e0b84a")], [Color("#d6dde3"), Color("#8a3a3a"), Color("#2b2e33")]]
	for k in 3:
		var ax := 14.9 + k * 1.75
		var ar: Array = arts[k]
		Mk.box(s, Vector3(0.66, 0.5, 0.03), Vector3(ax, y + 1.55, 2.335), blk)
		Mk.box(s, Vector3(0.58, 0.42, 0.004), Vector3(ax, y + 1.55, 2.318), Mk.mat(ar[0], 0.8))
		Mk.box(s, Vector3(0.22, 0.26, 0.003), Vector3(ax - 0.1 + k * 0.04, y + 1.52, 2.315), Mk.mat(ar[1], 0.8))
		Mk.box(s, Vector3(0.14, 0.14, 0.003), Vector3(ax + 0.14 - k * 0.05, y + 1.6 - k * 0.04, 2.314), Mk.mat(ar[2], 0.8))
	var gd := Vector3(17.6, y + 1.5, 0.755)
	Mk.box(s, Vector3(0.9, 0.62, 0.012), gd, Mk.mat(Color("#2a2d33"), 0.5))
	Mk.box(s, Vector3(0.84, 0.004, 0.004), gd + Vector3(0, 0.17, 0.008), Mk.mat(Color("#8d949b"), 0.6))
	var wd := Vector3(22.78, y, 1.55)
	Mk.soft(s, Vector3(0.36, 1.12, 0.4), wd + Vector3(0, 0.56, 0), white, 0.03)
	Mk.box(s, Vector3(0.004, 0.36, 0.28), wd + Vector3(-0.182, 0.92, 0), Mk.mat(Color("#2a2d33"), 0.4))
	Mk.box(s, Vector3(0.12, 0.02, 0.22), wd + Vector3(-0.24, 0.62, 0), alu)
	Mk.box(s, Vector3(0.05, 0.05, 0.03), wd + Vector3(-0.2, 0.86, 0.0), alu)
	Mk.cyl(s, 0.04, 0.3, wd + Vector3(-0.05, 0.75, 0.24), Mk.mat(Color("#e8e6e0"), 0.4), Vector3.ZERO, -1.0, 16)
	fl._block(Vector3(0.4, 1.12, 0.44), P(wd + Vector3(0, 0.56, 0)))
	Mk.merge(s)
	# 글씨
	fl._text(self, "제1회의실", P(Vector3(15.5, y + 1.55, 0.757)), 80, Color("#eef2f6"), Mk.font_b, 0.001)
	fl._text(self, "프로젝트실", P(Vector3(21.25, y + 1.55, 2.343)), 80, Color("#eef2f6"), Mk.font_b, 0.001, 180.0)
	fl._text(self, "제2회의실", P(Vector3(22.35, y + 1.55, gz + 0.015)), 80, Color("#2b2723"), Mk.font_b, 0.001)
	fl._text(self, "회의실 · 프로젝트실", P(Vector3(12.992, y + 1.55, 0.5)), 70, Color("#eef2f6"), Mk.font_b, 0.001, -90.0)
	fl._text(self, "3.5층 안내", P(Vector3(17.6, y + 1.73, 0.763)), 74, Color("#eef2f6"), Mk.font_b, 0.001)
	_left(fl._text(self, "← 3.5층 · 엘리베이터\n제1회의실   둥근 탁자 · 12명\n제2회의실   화상 회의 · 6명\n프로젝트실   작업 책상 · 모형", P(Vector3(17.22, y + 1.42, 0.763)), 54, Color("#c9d4de"), Mk.font_b, 0.001))
	fl._text(self, "주간 운영 회의", P(Vector3(16.0, y + 2.075, WN + 0.058)), 90, Color("#eef3f6"), Mk.font_b, 0.0011)
	_left(fl._text(self, "1   지난주 신고 정리하기\n2   카메라 점검 결과 보기\n3   대피 훈련 날짜 정하기\n4   새 회의실 예약하는 법", P(Vector3(15.0, y + 1.4, WN + 0.058)), 74, Color("#1b242c"), Mk.font_b, 0.0011))
	fl._text(self, "화상 회의 · 연결을 기다리는 중", P(Vector3(21.0, y + 1.7, WN + 0.058)), 62, Color("#c9d4de"), Mk.font_b, 0.0011)
	fl._text(self, "회의 순서", P(wb + Vector3(0.013, 0.36, 0.5)), 84, Color("#c8323d"), Mk.font_hand, 0.0012, 90.0)
	_left(fl._text(self, "1. 지난주에 한 일\n2. 이번 주에 할 일\n3. 도움이 필요한 일\n4. 다음 회의 날짜", P(wb + Vector3(0.013, -0.06, 0.78)), 62, ink, Mk.font_hand, 0.0012, 90.0))
	for c in 3:
		fl._text(self, ["할 일", "하는 중", "끝"][c], P(kb + Vector3(-1.2 + c * 1.2, 0.5, 0.016)), 74, Color("#2b2723"), Mk.font_b, 0.0012)
	fl._text(self, "다음 주 화요일 10시\n본사 연결 확인", P(wb2 + Vector3(0.013, 0.1, 0)), 60, ink, Mk.font_hand, 0.0012, 90.0)
	for p: Array in [[16.0, -3.6], [21.0, -3.4], [16.3, 4.2], [21.5, 4.2], [17.0, 1.55]]:
		fl._sprinkler(P(Vector3(p[0], TOP - 0.025, p[1])), brass)
	Mk.probe(self, P(Vector3(cx, y + 1.15, cz)), Vector3(wx, h, dz))
	_om(Vector3(16.0, y + 1.9, -2.2), 5.0, 0.75)
	_om(Vector3(21.0, y + 1.9, -2.2), 4.2, 0.6)
	_om(Vector3(16.5, y + 1.9, 4.3), 5.5, 0.7)
	_om(Vector3(21.5, y + 1.9, 4.2), 4.2, 0.55)
	_om(Vector3(18.0, y + 1.95, 1.55), 5.5, 0.45)


# --- 서버실 -----------------------------------------------------------------------------------------

## 랙 네 가지를 한 번씩만 만들고, 같은 것끼리 한꺼번에 그린다 (MultiMesh).
func _servers() -> void:
	var s := Node3D.new()
	s.position = ControlRoom.O3
	add_child(s)
	var wall := Mk.mat(Color("#d9d5cc"), 0.85)
	var alu := Mk.mat(Color("#8d9196"), 0.35, 0.6)
	var dark := Mk.mat(Color("#25282d"), 0.6, 0.2)
	var gx := 8.78
	Mk.box(s, Vector3(4.2, 0.012, 7.0), Vector3(10.9, 0.006, 0), Mk.tex_mat(Mk.tiles(Color("#c9cdd0"), Color("#c3c7ca"), Color("#9ea3a7")), 0.5, Vector3(7, 11.5, 1)))
	Mk.box(s, Vector3(0.08, 2.1, 1.25), Vector3(gx, 1.05, 2.875), wall)
	# the glass front: four panes, a frosted band, the doorway with its leaf slid open
	var gl := Mk.glass(Color(0.72, 0.82, 0.9, 0.13))
	for k in 4:
		Mk.box(s, Vector3(0.012, 1.98, 1.17), Vector3(gx, 1.05, -2.894 + k * 1.2125), gl)
	for k in 5:
		Mk.box(s, Vector3(0.05, 2.1, 0.045), Vector3(gx, 1.05, -3.478 + k * 1.2125), alu)
	for y in [0.03, 2.08]:
		Mk.box(s, Vector3(0.06, 0.06, 4.85), Vector3(gx, y, -1.075), alu)
	Mk.box(s, Vector3(0.002, 0.2, 4.8), Vector3(gx - 0.008, 1.22, -1.075), Mk.glass(Color(0.95, 0.97, 1.0, 0.55)))
	Mk.box(s, Vector3(0.05, 2.1, 0.05), Vector3(gx, 1.05, 2.26), alu)
	Mk.box(s, Vector3(0.06, 0.06, 0.9), Vector3(gx, 2.08, 1.82), alu)
	# 1.21.0: the doorway leads into the elevator's lobby (x 8.82..11.2, z 1.3..3.5); glass on its two inner sides,
	# with the server room's own door in the near one, its leaf slid open over the next pane
	Mk.box(s, Vector3(2.36, 0.004, 2.18), Vector3(10.0, 0.0145, 2.4), Mk.tex_mat(Mk.tiles(Color("#3d434b"), Color("#383d45"), Color("#2c3036")), 0.95, Vector3(2.4, 2.2, 1)))
	var zp := 1.3
	for p in [[0.72, 10.14], [0.66, 10.87]]:
		Mk.box(s, Vector3(p[0], 1.98, 0.012), Vector3(p[1], 1.05, zp), gl)
	for k in 2:
		Mk.box(s, Vector3(0.012, 1.98, 1.04), Vector3(11.2, 1.05, 1.86 + k * 1.09), gl)
	for x in [8.83, 9.75, 10.52, 11.2]:
		Mk.box(s, Vector3(0.045, 2.1, 0.05), Vector3(x, 1.05, zp), alu)
	for z in [2.405, 3.478]:
		Mk.box(s, Vector3(0.05, 2.1, 0.045), Vector3(11.2, 1.05, z), alu)
	Mk.box(s, Vector3(1.42, 0.06, 0.06), Vector3(10.475, 0.03, zp), alu)
	Mk.box(s, Vector3(2.4, 0.06, 0.06), Vector3(10.0, 2.08, zp), alu)
	for y in [0.03, 2.08]:
		Mk.box(s, Vector3(0.06, 0.06, 2.1), Vector3(11.2, y, 2.4), alu)
	Mk.box(s, Vector3(1.4, 0.2, 0.002), Vector3(10.475, 1.22, zp + 0.008), Mk.glass(Color(0.95, 0.97, 1.0, 0.55)))
	var dx := 10.24
	Mk.box(s, Vector3(0.82, 1.94, 0.012), Vector3(dx, 1.03, zp - 0.07), gl)
	for x in [dx - 0.43, dx + 0.43]:
		Mk.box(s, Vector3(0.04, 2.0, 0.03), Vector3(x, 1.03, zp - 0.07), alu)
	for y in [0.05, 2.01]:
		Mk.box(s, Vector3(0.88, 0.05, 0.03), Vector3(dx, y, zp - 0.07), alu)
	Mk.cyl(s, 0.011, 0.5, Vector3(dx - 0.36, 1.05, zp - 0.11), Mk.chrome(), Vector3.ZERO, -1.0, 12)
	# a bench for whoever waits, along the lobby's far glass
	Mk.soft(s, Vector3(0.4, 0.07, 1.2), Vector3(10.92, 0.43, 2.2), Mk.fabric(Color("#3f5a78")), 0.025)
	for z in [1.72, 2.68]:
		Mk.box(s, Vector3(0.34, 0.39, 0.04), Vector3(10.92, 0.205, z), dark)
	# a cable tray over each row with its cables, blue-white strip lamps in the aisles
	for x in [10.0, 12.05]:
		var tl := 3.9 if x < 11.0 else 6.8
		var tz := -1.48 if x < 11.0 else -0.03
		Mk.box(s, Vector3(0.34, 0.008, tl), Vector3(x, 2.07, tz), alu)
		for q in [-0.17, 0.17]:
			Mk.box(s, Vector3(0.006, 0.05, tl), Vector3(x + q, 2.09, tz), alu)
		for k in 5:
			Mk.cyl(s, 0.011, tl - 0.1, Vector3(x - 0.1 + k * 0.05, 2.088, tz), Mk.mat([Color("#2f6fd6"), Color("#e0b84a"), Color("#2a2b2e"), Color("#2f6fd6"), Color("#d6331d")][k], 0.6), Vector3(90, 0, 0), -1.0, 8)
	for x in [9.15, 11.0]:
		Mk.box(s, Vector3(0.12, 0.02, 4.2), Vector3(x, 2.185, -1.1), alu)
		Mk.box(s, Vector3(0.09, 0.006, 4.1), Vector3(x, 2.173, -1.1), cr._lamp_mat)
	Mk.box(s, Vector3(1.5, 0.02, 0.12), Vector3(9.95, 2.185, 2.55), alu)
	Mk.box(s, Vector3(1.4, 0.006, 0.09), Vector3(9.95, 2.173, 2.55), cr._lamp_mat)
	Mk.merge(s)
	Mk.box(self, Vector3(0.006, 0.13, 0.86), P(Vector3(EDGE - 0.034, LOFT - 0.12, 1.8)), Mk.mat(Color("#f4f1e6"), 0.6))
	fl._text(self, "엘리베이터 · 서버실", P(Vector3(EDGE - 0.04, LOFT - 0.12, 1.8)), 84, Color("#2b2723"), Mk.font_b, 0.001, -90.0)
	fl._text(self, "서버실   ·   관계자만 들어가요", P(Vector3(10.48, 1.22, 1.3105)), 62, Color("#39424c"), Mk.font_b, 0.001, 0.0)
	fl._text(self, "서버실   ·   음료를 들고 들어가지 마세요", P(Vector3(gx - 0.012, 1.22, -1.07)), 74, Color("#39424c"), Mk.font_b, 0.0012, -90.0)
	fl._block(Vector3(0.1, 2.12, 4.85), P(Vector3(gx, 1.06, -1.075)))
	fl._block(Vector3(0.1, 2.12, 1.25), P(Vector3(gx, 1.06, 2.875)))
	fl._block(Vector3(1.5, 2.12, 0.1), P(Vector3(10.48, 1.06, 1.28)))
	fl._block(Vector3(0.1, 2.12, 2.2), P(Vector3(11.2, 1.06, 2.4)))
	fl._block(Vector3(0.42, 0.6, 1.2), P(Vector3(10.95, 0.3, 2.2)))
	_om(Vector3(9.9, 1.9, 1.6), 3.4, 0.55, Color(0.86, 0.93, 1.0))
	_om(Vector3(11.0, 1.9, -1.2), 4.4, 0.75, Color(0.86, 0.93, 1.0))
	# [x, z, kind, label]
	var rows: Array = []
	var front := [[0, "녹화기 · 네트워크"], [1, "서버 1"], [2, "서버 2"], [3, "저장 장치 1"], [1, "서버 3"], [2, "서버 4"]]
	for k in front.size():
		rows.append([10.0, -3.14 + k * 0.62, front[k][0], front[k][1]])
	var rear := [[0, "예비 녹화기"], [2, "서버 5"], [1, "서버 6"], [2, "서버 7"], [1, "서버 8"], [3, "백업 1"], [3, "백업 2"], [2, "같이 놀기"], [1, "날씨 · 방송"], [0, "예비 전원"], [3, "저장 장치 2"]]
	for k in rear.size():
		rows.append([12.05, -3.14 + k * 0.62, rear[k][0], rear[k][1]])
	var q := Basis(Vector3.UP, deg_to_rad(-90.0))
	for kind in 4:
		var tmp := Node3D.new()
		cr._rack_build(tmp, ControlRoom.RACKS[kind])
		var mesh: Mesh = Mk.merge(tmp).mesh
		tmp.free()
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		var here := rows.filter(func(r: Array) -> bool: return int(r[2]) == kind)
		mm.instance_count = here.size()
		for k in here.size():
			mm.set_instance_transform(k, Transform3D(q, P(Vector3(here[k][0], 0.012, here[k][1]))))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		add_child(mi)
	for r in rows:
		var l := Mk.label(self, r[3], P(Vector3(float(r[0]) - 0.413, 1.892, float(r[1]) - 0.1)), 40, Color("#2b2723"), Mk.font_b, 0.0008)
		l.rotation_degrees.y = -90.0
		l.visibility_range_end = 7.0
	fl._block(Vector3(0.84, 2.05, 3.74), P(Vector3(10.0, 1.02, -1.59)))
	fl._block(Vector3(0.84, 2.05, 6.84), P(Vector3(12.05, 1.02, -0.04)))


# --- 화면들 -----------------------------------------------------------------------------------------

func _tile(size: Vector2i, draw: Callable) -> StandardMaterial3D:
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var cv := Control.new()
	cv.size = Vector2(size)
	vp.add_child(cv)
	cv.draw.connect(draw.bind(cv))
	_tiles.append([vp, cv])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	cr._panel_mats.append(m)
	return m


func _screens() -> void:
	var bez := Mk.mat(Color("#0b0c0e"), 0.5, 0.2)
	var lamp := Mk.glow(Color("#4aa3ff"), 2.0)
	# the big one that goes round all the cameras
	var c := Vector3(6.42, 3.43, -3.47)
	Mk.box(self, Vector3(3.26, 1.86, 0.06), P(c + Vector3(0, 0, 0.01)), bez)
	big = cr._feed_mat((cr.feeds[0].vp as SubViewport).get_texture(), 41.0)
	cr._screen(self, Vector2(3.2, 1.8), P(c + Vector3(0, 0, 0.0415)), big)
	# four upright ones under it: 화장실, 운영진, 냉난방 · 공기, 전기 · 문
	var kinds: Array = [_draw_wc, _draw_crew, _draw_air, _draw_power]
	var names := ["화장실", "운영진", "냉난방 · 공기", "전기 · 문"]
	for k in 4:
		var at := Vector3(4.83 + k * 1.06, 1.62, -3.47)
		Mk.box(self, Vector3(0.79, 1.36, 0.05), P(at + Vector3(0, 0, 0.005)), bez)
		cr._screen(self, Vector2(0.75, 1.32), P(at + Vector3(0, 0, 0.0315)), _tile(Vector2i(500, 880), kinds[k]))
		Mk.sph(self, 0.004, P(at + Vector3(0.36, -0.67, 0.031)), lamp, Vector3.ONE, 6)
		Mk.box(self, Vector3(0.4, 0.07, 0.004), P(at + Vector3(0, -0.76, 0.0)), Mk.mat(Color("#2a2d33"), 0.5))
		Mk.label(self, names[k], P(at + Vector3(0, -0.76, 0.0035)), 44, Color("#eef2f6"), Mk.font_b, 0.0007)
		fl._usable("hall_s%d" % k, Vector3(0.79, 1.36, 0.06), P(at + Vector3(0, 0, 0.03)))
	# 3.5층: the building in section, on the right wall
	var d := Vector3(12.99, LOFT + 1.4, -1.0)
	Mk.box(self, Vector3(0.05, 1.5, 2.62), P(d + Vector3(-0.02, 0, 0)), bez)
	cr._screen(self, Vector2(2.56, 1.44), P(d + Vector3(-0.0465, 0, 0)), _tile(Vector2i(1280, 720), _draw_section), Vector3(0, -90, 0))
	fl._usable("section", Vector3(0.06, 1.5, 2.62), P(d + Vector3(-0.04, 0, 0)))


func _crew() -> Crew:
	return fl.get_parent().get("crew") as Crew


func _t(cv: Control, at: Vector2, s: String, px: int, c: Color, al := 0, bold := true) -> void:
	var f: Font = Mk.font_b if bold or Mk.font_r == null else Mk.font_r
	var w := 0.0 if al == 0 else f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	cv.draw_string(f, at - Vector2(w if al == 2 else w / 2.0, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


const INK := Color("#16202a")
const MUTED := Color("#55606b")
const LINE := Color("#e3e7eb")
const BLUE := Color("#2f6fd0")
const GREEN := Color("#2f8f5b")
const AMBER := Color("#c07a10")
const RED := Color("#c8323d")


func _sheet(cv: Control, title: String) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#fbfbf9"))
	_t(cv, Vector2(24, 58), title, 38, INK)
	_t(cv, Vector2(476, 56), ControlRoom._now().substr(11, 5), 28, MUTED, 2)
	cv.draw_line(Vector2(24, 80), Vector2(476, 80), INK, 3.0)


## 1.22: 글이 너비를 넘으면 뒤를 줄인다.
func _fit(s: String, px: int, w: float) -> String:
	while s.length() > 2 and Mk.font_r != null and Mk.font_r.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		s = s.left(-2) + "…"
	return s


# (1.22: 글씨를 키웠다. 멀리서는 제목과 색만, 가까이 와서 E를 누르면 화면 하나를 크게 본다)
func _draw_wc(cv: Control) -> void:
	_sheet(cv, "화장실 현황")
	if fl.wc == null or fl.wc.rooms.is_empty():
		return
	for i in 8:
		var y := 84.0 + i * 99.0
		var R: Dictionary = fl.wc.rooms[i]
		var ring: bool = (R.bells as Array).has(true)
		if ring:
			cv.draw_rect(Rect2(12, y + 3, 476, 93), Color("#f6d3d3") if fl.wc.bell_on() else Color("#fbeaea"))
		_t(cv, Vector2(24, y + 40), "%s %s" % [Restroom.FLOORS[i / 2], Restroom.KIND[i % 2]], 30, INK)
		if ring:
			_t(cv, Vector2(476, y + 40), "비상벨", 30, RED, 2)
		else:
			var v := int(fl.wc.vacant(i))
			_t(cv, Vector2(476, y + 40), ("빈칸 %d" % v) if v > 0 else "모두 사용 중", 27, GREEN if v > 0 else AMBER, 2)
		for q in 3:
			var val := int(R[["paper", "soap", "towel"][q]])
			var x := 24.0 + q * 154.0
			var c := GREEN if val >= 50 else (AMBER if val >= 20 else RED)
			_t(cv, Vector2(x, y + 80), ["휴지", "비누", "타월"][q], 22, MUTED, 0, false)
			_t(cv, Vector2(x + 52, y + 80), "%d%%" % val, 25, c)
		cv.draw_line(Vector2(24, y + 98), Vector2(476, y + 98), LINE, 2.0)


func _draw_crew(cv: Control) -> void:
	_sheet(cv, "운영진")
	var w := _crew()
	if w == null or w.c.is_empty():
		return
	for k in Crew.G0:
		var y := 84.0 + k * 80.0
		_t(cv, Vector2(24, y + 34), str(Crew.NAMES[k]).get_slice(" ", 1), 30, INK)
		_t(cv, Vector2(476, y + 34), w.place_of(k), 25, BLUE, 2)
		_t(cv, Vector2(24, y + 67), _fit(w.doing_of(k), 21, 452.0), 21, MUTED, 0, false)
		cv.draw_line(Vector2(24, y + 79), Vector2(476, y + 79), LINE, 2.0)
	var n := 0
	for k in range(Crew.G0, w.c.size()):
		if (w.c[k].n as Node3D).visible:
			n += 1
	_t(cv, Vector2(24, 850), "지금 건물 안 손님", 26, INK)
	_t(cv, Vector2(476, 850), "%d명" % n, 30, BLUE, 2)


func _draw_air(cv: Control) -> void:
	_sheet(cv, "냉난방 · 공기")
	if fl.hvac == null:
		return
	for z in Hvac.ZN.size():
		var y := 84.0 + z * 84.0
		var d: Dictionary = fl.hvac.info(z)
		_t(cv, Vector2(24, y + 36), Hvac.ZN[z], 27, INK)
		_t(cv, Vector2(476, y + 40), "%.1f°" % snappedf(float(d.room), 0.5), 34, INK, 2)
		var on := bool(d.on)
		_t(cv, Vector2(24, y + 70), ("%s %d°  ·  바람 %s" % [Floors.AC_MODES[int(d.mode)], int(d.set), Hvac.BLOW[int(d.fan)]]) if on else ("꺼짐" if bool(d.pw) else "차단기 내려감"), 22, BLUE if on else (MUTED if bool(d.pw) else RED), 0, false)
		_t(cv, Vector2(476, y + 70), "습도 %d%%" % roundi(float(d.hum)), 21, MUTED, 2, false)
		cv.draw_line(Vector2(24, y + 83), Vector2(476, y + 83), LINE, 2.0)
	_t(cv, Vector2(24, 628), "공기", 27, INK)
	_t(cv, Vector2(476, 628), "이산화탄소 ppm", 21, MUTED, 2, false)
	for k in 4:
		var y := 640.0 + k * 58.0
		var ppm := float(fl.hvac.co2[k])
		var wd := Hvac.air_word(ppm)
		var c: Color = {"좋음": GREEN, "보통": AMBER, "나쁨": RED}[wd]
		_t(cv, Vector2(24, y + 32), Hvac.VN[k], 22, INK, 0, false)
		cv.draw_rect(Rect2(196, y + 17, 130, 16), LINE)
		cv.draw_rect(Rect2(196, y + 17, 130.0 * clampf((ppm - 400.0) / 1000.0, 0.02, 1.0), 16), c)
		_t(cv, Vector2(476, y + 33), "%s %d" % [wd, roundi(ppm)], 22, c, 2)


func _draw_power(cv: Control) -> void:
	_sheet(cv, "전기 · 문")
	if fl.eps == null or fl.eps.on.is_empty():
		return
	for k in EpsRoom.CIRCUITS.size():
		var y := 84.0 + k * 42.0
		var up := bool(fl.eps.on[k])
		cv.draw_rect(Rect2(26, y + 10, 18, 26), LINE)
		cv.draw_rect(Rect2(26, y + (10 if up else 23), 18, 13), GREEN if up else RED)
		_t(cv, Vector2(56, y + 32), EpsRoom.CIRCUITS[k], 23, INK, 0, false)
		_t(cv, Vector2(476, y + 32), "올라감" if up else "내려감", 22, GREEN if up else RED, 2)
	var y1 := 94.0 + EpsRoom.CIRCUITS.size() * 42.0
	cv.draw_line(Vector2(24, y1), Vector2(476, y1), INK, 2.0)
	var i := 0
	for id in ControlRoom.DOOR_NAMES:
		var y := y1 + 4.0 + i * 42.0
		var open := fl.is_open(id)
		_t(cv, Vector2(24, y + 31), str(ControlRoom.DOOR_NAMES[id]), 23, INK, 0, false)
		_t(cv, Vector2(476, y + 31), "열림" if open else "닫힘", 22, AMBER if open else GREEN, 2)
		i += 1
	var ring := bool(fl.eps.alarm_btn)
	cv.draw_rect(Rect2(24, 810, 452, 54), RED if ring else Color("#e6f1ea"))
	_t(cv, Vector2(250, 847), "화재 경보 울림" if ring else "화재 경보 없음", 27, Color.WHITE if ring else GREEN, 1)


## 건물을 옆에서 자른 그림: 층마다 불이 켜졌는지, 누가 있는지, 몇 도인지.
## 1.22: 층 상자를 같은 간격 · 같은 왼쪽 끝으로 맞추고 (3.5층만 상황실 위 오른쪽 반), 1층 옆에 골목,
## 땅 밑에 지하. 글씨를 키웠다.
func _draw_section(cv: Control) -> void:
	cv.draw_rect(Rect2(0, 0, 1280, 720), Color("#101a24"))
	var pale := Color("#e6eef5")
	var dim := Color("#8ea2b4")
	var edge := Color("#5a7187")
	_t(cv, Vector2(40, 60), "건물 한눈에 보기", 38, pale)
	var w := _crew()
	var main := fl.get_parent()
	var by := {"f1": [], "f2": [], "f3": [], "f35": [], "b1": [], "st": []}
	if w != null and not w.c.is_empty():
		for k in w.c.size():
			var n: Node3D = w.c[k].n
			if n.visible:
				by[w.region_of(n.position)].append([str(Crew.NAMES[k]).get_slice(" ", 1) if k < Crew.G0 else "손님", Color("#5ec98a") if k < Crew.G0 else Color("#e0b84a")])
		if main.get("player") != null:
			by[w.region_of((main.player as Node3D).global_position)].append(["나", Color("#ff8a5c")])
	# [곳, 이름, 불, 위쪽 y, 왼쪽 x, 냉난방 구역]
	const X0 := 200.0
	const X1 := 820.0
	const H := 112.0
	var rows := [["f35", "3.5층", "f3", 86.0, 520.0, 2], ["f3", "3층 상황실", "f3", 204.0, X0, 2], ["f2", "2층 놀이방", "f2", 322.0, X0, 1],
		["f1", "1층 매장", "ceil", 440.0, X0, 0], ["b1", "지하 창고", "b1", 572.0, X0, -1]]
	for r: Array in rows:
		var y: float = r[3]
		var x: float = r[4]
		var lit: bool = main.has_method("lamp_on") and bool(main.call("lamp_on", r[2]))
		cv.draw_rect(Rect2(x, y, X1 - x, H), Color("#2d3c49") if lit else Color("#17212b"))
		cv.draw_rect(Rect2(x, y, X1 - x, H), edge, false, 2.0)
		_t(cv, Vector2(x + 18, y + 40), r[1], 30, pale)
		var right := ""
		if int(r[5]) >= 0 and fl.hvac != null:
			right = "%.0f°" % float(fl.hvac.info(int(r[5])).room)
		_t(cv, Vector2(X1 - 18, y + 40), right, 28, pale, 2)
		_t(cv, Vector2(X1 - 18 - (60.0 if right != "" else 0.0), y + 38), "불 켜짐" if lit else "불 꺼짐", 21, Color("#f2cf6a") if lit else dim, 2, false)
		_people(cv, by[r[0]], x + 22, y + 84, X1 - 16)
	# 땅: 1층 바닥 높이의 선, 그 왼쪽이 골목
	var gy := 440.0 + H + 10.0
	cv.draw_line(Vector2(40, gy), Vector2(X1 + 10, gy), Color("#9aa9b6"), 3.0)
	cv.draw_rect(Rect2(40, 440.0, X0 - 52.0, H), Color("#1b2732"))
	_t(cv, Vector2(56, 480), "골목", 30, pale)
	_people(cv, by.st, 56.0, 524.0, X0 - 16.0)
	# 오른쪽: 시각, 날씨, 최근 기록
	var now := ControlRoom._now()
	_t(cv, Vector2(868, 112), now.substr(11, 5), 76, pale)
	_t(cv, Vector2(1244, 74), now.substr(0, 10).replace("-", "."), 24, dim, 2)
	_t(cv, Vector2(1244, 110), "골목 %s  %d°" % [Wx.title(fl.weather), roundi(fl.temp)], 26, pale, 2)
	cv.draw_line(Vector2(868, 140), Vector2(1244, 140), edge, 2.0)
	_t(cv, Vector2(868, 182), "최근 기록", 28, pale)
	for i in mini(cr._log.size(), 8):
		var y := 226.0 + i * 60.0
		_t(cv, Vector2(868, y), str(cr._log[i][0]), 22, dim, 0, false)
		var ln := str(cr._log[i][1])
		while ln.length() > 4 and Mk.font_b.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x > 296.0:
			ln = ln.left(-1)
		_t(cv, Vector2(948, y), ln, 23, pale if i == 0 else Color("#bccbd8"))
		cv.draw_line(Vector2(868, y + 22), Vector2(1244, y + 22), Color("#223140"), 2.0)


## 사람마다 점 하나와 이름. 자리가 모자라면 남은 수만 적는다.
func _people(cv: Control, list: Array, x0: float, y: float, x1: float) -> void:
	var x := x0
	var x_end := x1
	for i in list.size():
		var s := str(list[i][0])
		var tw := Mk.font_b.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 34.0
		if x + tw > x_end - (54.0 if i < list.size() - 1 else 0.0):
			_t(cv, Vector2(x, y + 8), "+%d" % (list.size() - i), 23, Color("#bccbd8"))
			return
		cv.draw_circle(Vector2(x + 8, y), 8.0, list[i][1])
		_t(cv, Vector2(x + 22, y + 8), s, 23, Color("#e6eef5"))
		x += tw


# --- 학교 시설 신고 현황 --------------------------------------------------------------------------------

## 날씨 화면 옆에 따로 단 화면. 1분마다 새로 받고, 못 받으면 마지막에 받은 것을 그대로 둔다.
func _school() -> void:
	var at := Vector3(5.02, 1.72, 3.47)
	var n := Node3D.new()
	n.position = P(at)
	n.rotation_degrees.y = 180.0
	add_child(n)
	Mk.box(n, Vector3(1.4, 0.805, 0.035), Vector3.ZERO, Mk.mat(Color("#141518"), 0.4, 0.2))
	Mk.box(n, Vector3(0.4, 0.3, 0.012), Vector3(0, 0, -0.022), Mk.mat(Color("#2a2c30"), 0.5, 0.4))
	_sch_vp = SubViewport.new()
	_sch_vp.size = Vector2i(960, 540)
	_sch_vp.disable_3d = true
	_sch_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_sch_vp)
	_sch_cv = Control.new()
	_sch_cv.size = Vector2(960, 540)
	_sch_vp.add_child(_sch_cv)
	_sch_cv.draw.connect(_draw_school)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _sch_vp.get_texture()
	cr._panel_mats.append(m)
	cr._screen(n, Vector2(1.35, 0.76), Vector3(0, 0.004, 0.0181), m)
	Mk.sph(n, 0.004, Vector3(0.66, -0.388, 0.018), Mk.glow(Color("#4aa3ff"), 2.0), Vector3.ONE, 6)
	Mk.box(self, Vector3(0.42, 0.075, 0.004), P(Vector3(4.95, 1.2, 3.498)), Mk.mat(Color("#2a2d33"), 0.5))
	Mk.label(self, "학교 시설 신고", P(Vector3(4.95, 1.2, 3.4955)), 46, Color("#eef2f6"), Mk.font_b, 0.0007).rotation_degrees.y = 180.0
	_http = HTTPRequest.new()
	_http.timeout = 60.0
	add_child(_http)
	_http.request_completed.connect(_sch_done)


func _sch_draw() -> void:
	_sch_cv.queue_redraw()
	_sch_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _sch_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var j: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if j is Dictionary and (j as Dictionary).get("data") is Dictionary:
		_sch = j.data
		_sch_fail = 0
	else:
		_sch_fail += 1
		_sch_t = minf(_sch_t, 20.0)
	_sch_draw()


static func _day(iso: String) -> String:
	if iso.length() < 19:
		return ""
	var d := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_datetime_string(iso.left(19))) + 9 * 3600)
	return "%d월 %d일" % [d.month, d.day]


static func _n(v: Variant) -> int:
	return int(v) if v is float or v is int else 0


## 학생이 적은 제목과 자세한 자리는 싣지 않고, 학교 · 장소 종류 · 분류 · 날짜 · 상태만 보여 준다.
func _draw_school() -> void:
	var cv := _sch_cv
	cv.draw_rect(Rect2(0, 0, 960, 540), Color.WHITE)
	_t(cv, Vector2(48, 54), "학교 시설 신고 현황", 27, INK)
	if _sch.is_empty():
		_t(cv, Vector2(480, 262), "신고 현황을 불러오는 중이에요" if _sch_fail < 2 else "신고 현황을 아직 받지 못했어요", 38, INK, 1)
		_t(cv, Vector2(480, 308), "처음에는 1분쯤 걸릴 수 있어요" if _sch_fail < 2 else "인터넷에 연결되면 다시 받아 와요", 22, MUTED, 1, false)
		return
	var up := str(_sch.get("updatedAt", ""))
	if up.length() >= 19:
		var d := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_datetime_string(up.left(19))) + 9 * 3600)
		_t(cv, Vector2(912, 53), "%02d:%02d 기준" % [d.hour, d.minute], 20, MUTED, 2, false)
	cv.draw_line(Vector2(48, 78), Vector2(912, 78), LINE, 2.0)
	var avg: Variant = _sch.get("avgDays")
	var mon := _n(str(_sch.get("month", "")).get_slice("-", 1).to_int())
	var heads := ["%d월 접수" % mon if mon > 0 else "이번 달 접수", "%d월 완료" % mon if mon > 0 else "이번 달 완료", "처리할 신고", "평균 처리 기간"]
	var vals := ["%d건" % _n(_sch.get("received")), "%d건" % _n(_sch.get("fixed")), "%d건" % _n(_sch.get("open")), ("%.1f일" % float(avg)) if avg is float or avg is int else "-"]
	for k in 4:
		var x := 48.0 + k * 220.0
		if k > 0:
			cv.draw_line(Vector2(x - 20, 100), Vector2(x - 20, 178), LINE, 2.0)
		_t(cv, Vector2(x, 118), heads[k], 20, MUTED, 0, false)
		_t(cv, Vector2(x, 172), vals[k], 46, BLUE if k == 2 else INK)
	cv.draw_line(Vector2(48, 200), Vector2(912, 200), LINE, 2.0)
	var work: Array = _sch.get("working") if _sch.get("working") is Array else []
	_t(cv, Vector2(48, 234), "진행 중인 신고", 21, INK)
	if work.is_empty():
		_t(cv, Vector2(48, 286), "지금은 처리할 신고가 없어요", 22, MUTED, 0, false)
	for i in mini(work.size(), 5):
		if not (work[i] is Dictionary):
			continue
		var r: Dictionary = work[i]
		var y := 246.0 + i * 57.0
		cv.draw_line(Vector2(48, y), Vector2(590, y), LINE, 1.0)
		_t(cv, Vector2(48, y + 25), str(r.get("schoolName", "")), 21, INK)
		_t(cv, Vector2(48, y + 48), "%s  ·  %s  ·  %s" % [r.get("locationType", "기타"), r.get("category", "기타"), _day(str(r.get("createdAt", "")))], 16, MUTED, 0, false)
		var st: Array = WORD.get(str(r.get("status", "")), ["확인 중", MUTED])
		_t(cv, Vector2(590, y + 37), st[0], 21, st[1], 2)
	cv.draw_line(Vector2(620, 218), Vector2(620, 520), LINE, 2.0)
	_t(cv, Vector2(650, 234), "학교별 처리할 신고", 21, INK)
	var sch: Array = (_sch.get("schools") if _sch.get("schools") is Array else []).filter(func(e: Variant) -> bool: return e is Dictionary and _n(e.get("open")) > 0)
	sch.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _n(a.get("open")) > _n(b.get("open")))
	var done: Array = _sch.get("recentFixed") if _sch.get("recentFixed") is Array else []
	var rows := 5 if done.is_empty() else 3
	for i in mini(sch.size(), rows):
		var y := 246.0 + i * 46.0
		cv.draw_line(Vector2(650, y), Vector2(912, y), LINE, 1.0)
		_t(cv, Vector2(650, y + 31), str(sch[i].get("name", "")).left(11), 19, INK, 0, false)
		_t(cv, Vector2(912, y + 32), "%d건" % _n(sch[i].get("open")), 22, BLUE, 2)
	if sch.size() > rows:
		_t(cv, Vector2(912, 234), "외 %d곳" % (sch.size() - rows), 16, MUTED, 2, false)
	if not done.is_empty():
		_t(cv, Vector2(650, 416), "최근에 고친 곳", 21, INK)
		for i in mini(done.size(), 2):
			if done[i] is Dictionary:
				var y := 428.0 + i * 46.0
				cv.draw_line(Vector2(650, y), Vector2(912, y), LINE, 1.0)
				_t(cv, Vector2(650, y + 31), str(done[i].get("schoolName", "")).left(9), 19, INK, 0, false)
				_t(cv, Vector2(912, y + 31), _day(str(done[i].get("completedAt", ""))), 17, GREEN, 2)


# --- 매 순간 (3층에 있는 동안만) -------------------------------------------------------------------------

func wake() -> void:
	_qt = 0.0
	_q = 0
	for t in _tiles:
		(t[1] as Control).queue_redraw()
		(t[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


func tick(dt: float) -> void:
	_qt -= dt
	if _qt <= 0.0 and not _tiles.is_empty():
		_qt = 0.4
		_q = (_q + 1) % _tiles.size()
		(_tiles[_q][1] as Control).queue_redraw()
		(_tiles[_q][0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	# 1.21.1: 관제 콘솔에 앉아 있는 동안에는 고른 카메라를 큰 화면에 띄운다
	if cr.ins and not cr.rp:
		_big_t = 4.0
		if _big_i != cr.sel:
			_big_i = cr.sel
			big.set_shader_parameter("feed", (cr.feeds[_big_i].vp as SubViewport).get_texture())
	_big_t -= dt
	if _big_t <= 0.0:
		_big_t = 7.0
		_big_i = (_big_i + 1) % cr.feeds.size()
		big.set_shader_parameter("feed", (cr.feeds[_big_i].vp as SubViewport).get_texture())
	_sch_t -= dt
	if _sch_t <= 0.0:
		_sch_t = 60.0
		if _http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED and not _quiet():
			if _http.request(BOARD_URL) != OK:
				_sch_fail += 1
				_sch_draw()


## 시험 실행에서는 밖으로 물어보지 않는다 (--board를 주면 물어본다).
func _quiet() -> bool:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if str(a) == "--board":
			return false
	return bool(fl.get_parent().get("testing"))
