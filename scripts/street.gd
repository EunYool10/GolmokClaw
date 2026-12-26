class_name Street
extends Node3D
## 1.23.0: 골목 밖. 골목 건너편에도 인도가 있고, 서쪽 끝은 큰길로 이어진다: 왕복 두 차로, 양쪽 인도, 가드레일,
## 횡단보도와 신호등, 가로수, 가로등, 불 켜진 가게들 (차는 traffic.gd).
## 좌표: 골목은 x를 따라, 큰길은 z를 따라 놓인다.

## 골목: 차도는 z 5.87..8.87, 건너편 인도는 z 9.02..11.4 (집들의 앞면)
const NEAR_K := 5.87
const FAR_K := 8.87
const WALL := 11.4
## 건너편에 있던 것들이 넓어진 만큼 물러난 거리
const FAR := 1.8
const UP := 0.08
## 큰길: 모퉁이 집들의 앞면, 우리 쪽 차도 경계, 건너편 차도 경계, 건너편 집들의 앞면
const CORNER := -10.0
const KERB := -12.2
const KERB2 := -19.2
const FRONT := -21.5
const Z0 := -70.0
const Z1 := 84.0
## 걸어 다닐 수 있는 큰길 인도 (x, z). 1.24: 모퉁이 국수 앞에서 들꽃 화원 앞까지
const WALK := Rect2(-11.95, -15.9, 1.75, 48.1)
const ShopIn := preload("res://scripts/shopin.gd")
const ZEBRA := Vector2(17.0, 20.2)
## 1.24: 큰길 양쪽 끝의 터널 입구 (z). 차는 어두운 터널에서 나와 반대쪽 터널로 들어간다
const TUN := [-50.0, 62.0]
## 1.24.4: 골목 동쪽 끝 작은 길 (z를 따라)의 양쪽 터널 입구 (z), 그 길의 치수. 예전에는 양쪽 끝을 집이 막고 있었다
const ETUN := [0.0, 12.0]
## 1.25.1: 동쪽 작은 길을 큰길과 같은 치수로 넓혔다: 서쪽 인도 2.2 m (x 9.3..EK0), 왕복 두 차로 7 m (EK0..EK1),
## 동쪽 인도 2.3 m (EK1..EFRONT, 건너편 집들의 앞면). 터널 입구도 큰길과 같은 크기 (폭 8.4 · 높이 5.9)
const EK0 := 11.5
const EK1 := 18.5
const EFRONT := 20.8
const EBACK := 27.2  # 동쪽 하늘 벽 (집 뒤)
const ELANES := [13.25, 16.75]
const EAST := {"x0": 9.3, "x1": 26.1, "ox0": EK0 - 0.7, "ox1": EK1 + 0.7, "k0": EK0, "k1": EK1, "sign_left": false, "sign_r": 0.36, "block": true,
	"jx": [21.3, 23.7], "jx2": [12.1, 17.9], "name": "밤골 터널", "len": "길이 180 m", "lanes": ELANES, "hx0": 9.3, "hx1": 26.1, "trees": 10}

static var _mats := {}
## 1.24: 들어갈 수 있는 가게의 안 (이름 → x, z 사각형)
static var rooms := {}

var fl: Floors
var traffic: Traffic
var car_l: Array = []  # 차 신호등 유리 [빨강, 노랑, 초록]
var ped_l: Array = []  # 걷는 사람 신호 [빨강, 초록]
var _lamps: Array = []  # 밤에 켜는 재질 [재질, 세기]
var _doors: Array = []  # 자동문 [문짝, 닫힌 x, 열린 x, 문 가운데 (world), 막는 상자, 열린 정도, 남은 시간]
var _gaps: Array = []  # 집 앞면을 막지 않는 문 자리 (z 범위)
var wx_fx: Array = []  # 큰길에 내리는 비와 눈 (내가 큰길을 따라 걸으면 따라온다)
var _wx_z := 7.0


## 이 자리의 땅 높이: 인도는 차도보다 8 cm 높고, 턱에서는 부드럽게 오르내린다.
static func ground(p: Vector3) -> float:
	if p.x < -20.0 or p.x > 9.3 or p.y > 2.0:
		return 0.0
	if p.x < CORNER + 0.02 and Restroom.floor_at(p) < 0:
		if p.x < KERB:
			return 0.0
		return UP * maxf(clampf((NEAR_K - p.z) / 0.15, 0.0, 1.0), clampf((p.z - FAR_K) / 0.15, 0.0, 1.0))
	if p.z < 4.62:
		return 0.0
	return UP * maxf(clampf((NEAR_K - p.z) / 0.15, 0.0, 1.0) * clampf((p.z - 4.62) / 0.12, 0.0, 1.0), clampf((p.z - FAR_K) / 0.15, 0.0, 1.0))


# --- 재료 -------------------------------------------------------------------------------------------

## 벽돌 · 타일 · 미장 벽 (floors.gd의 그림을 어느 면에나 같은 크기로)
func _brick(kind: String) -> StandardMaterial3D:
	var key := "w" + kind
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = fl._wall_tex(kind)
		m.roughness = 0.88
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / float({"tile": 0.45, "render": 1.5}.get(kind, 1.0))
		_mats[key] = m
	return _mats[key]


## 보도블록. old: 골목의 오래된 회색, new: 큰길의 밝은 것 (붉은 블록이 섞인다), far: 건너편 인도
static func pave(kind: String) -> StandardMaterial3D:
	var key := "p" + kind
	if not _mats.has(key):
		var cols: Array = {"old": [Color("#93928b"), Color("#9d9c94"), Color("#88877f"), Color("#a3a199")],
			"far": [Color("#a59c8f"), Color("#ada497"), Color("#9b9285"), Color("#96665a")],
			"new": [Color("#b3aea4"), Color("#bcb7ad"), Color("#a9a499"), Color("#b3aea4"), Color("#a36f60")]}[kind]
		var r: Array = []
		for y in 4:
			for x in 4:
				match posmod(x - y, 4):
					0:
						r.append(Rect2i(x * 64, y * 64, 128, 64))
					3:
						r.append(Rect2i(x * 64, y * 64, 64, 128))
		var m := WcLook._tiled("pave" + kind, 256, 0.4, r, cols, Color("#5f5d57"), 3, 0.92, 0.0, 5.0)
		m.uv1_world_triplanar = true
		_mats[key] = m
	return _mats[key]


static func granite() -> StandardMaterial3D:
	return Mk.mat(Color("#c3c2bb"), 0.8)


## 노란 점자 블록. dots: 멈춤 (동그란 점), 아니면 줄
static func tactile(dots: bool) -> StandardMaterial3D:
	var r: Array = []
	if dots:
		for y in 4:
			for x in 4:
				r.append(Rect2i(x * 32 + 8, y * 32 + 8, 18, 18))
	else:
		for x in 4:
			r.append(Rect2i(x * 32 + 6, 4, 20, 120))
	var m := WcLook._tiled("tact%s" % dots, 128, 0.3, r, [Color("#e2b83c"), Color("#dcb136")], Color("#c99d28"), 0, 0.8, 0.0, 7.0)
	m.uv1_world_triplanar = true
	return m


static func at_node(p: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	p.add_child(n)
	return n


## 두 자리 사이를 채운 상자
static func bx(p: Node3D, a: Vector3, b: Vector3, m: Material) -> MeshInstance3D:
	return Mk.box(p, (b - a).abs(), (a + b) / 2.0, m)


## 밤에만 켜지는 불
func night_glow(c: Color, e: float) -> StandardMaterial3D:
	var m := Mk.glow(c, e).duplicate() as StandardMaterial3D
	_lamps.append([m, e])
	return m


# --- 짓기 -------------------------------------------------------------------------------------------

func build() -> void:
	rooms.clear()
	_gaps.clear()
	var b := Node3D.new()
	add_child(b)
	_ground(b)
	_corners(b)
	_east_ground(b)
	Mk.merge(b)
	_rows()
	_tunnels()
	_furniture()
	_sky()
	_snow()
	_blocks()
	traffic = Traffic.new()
	traffic.st = self
	add_child(traffic)
	traffic.build()


func _ground(b: Node3D) -> void:
	# 골목 건너편 인도, 화강석 턱 (1 m마다 이음매)
	bx(b, Vector3(CORNER, 0, FAR_K + 0.15), Vector3(9.3, UP, WALL + 0.02), pave("far"))
	for k in 19:
		var x0 := CORNER + k * 1.0158 + 0.004
		bx(b, Vector3(x0, -0.02, FAR_K), Vector3(x0 + 1.0078, UP + 0.006, FAR_K + 0.15), granite())
		bx(b, Vector3(x0, -0.02, NEAR_K - 0.15), Vector3(x0 + 1.0078, UP + 0.006, NEAR_K), granite())
	# 큰길의 인도: 골목 어귀에서 끊긴다
	for z: Array in [[Z0, NEAR_K - 0.15], [FAR_K + 0.15, Z1]]:
		bx(b, Vector3(KERB + 0.15, 0, z[0]), Vector3(CORNER, UP, z[1]), pave("new"))
	bx(b, Vector3(FRONT, 0, Z0), Vector3(KERB2 - 0.15, UP, Z1), pave("new"))
	# 턱: 가까운 곳은 돌 하나하나, 먼 곳은 길게
	for k in 60:
		var z := -23.0 + k
		bx(b, Vector3(KERB2 - 0.15, -0.02, z + 0.004), Vector3(KERB2, UP + 0.006, z + 0.996), granite())
		if z < 5.0 or z >= 9.0:
			bx(b, Vector3(KERB, -0.02, z + 0.004), Vector3(KERB + 0.15, UP + 0.006, z + 0.996), granite())
	bx(b, Vector3(KERB, -0.02, 5.004), Vector3(KERB + 0.15, UP + 0.006, NEAR_K), granite())
	bx(b, Vector3(KERB, -0.02, FAR_K), Vector3(KERB + 0.15, UP + 0.006, 8.996), granite())
	for q: float in [NEAR_K - 0.15, FAR_K]:
		bx(b, Vector3(KERB + 0.154, -0.02, q), Vector3(CORNER, UP + 0.006, q + 0.15), granite())
	for z: Array in [[Z0, -23.0], [37.0, Z1]]:
		bx(b, Vector3(KERB, -0.02, z[0]), Vector3(KERB + 0.15, UP + 0.006, z[1]), granite())
		bx(b, Vector3(KERB2 - 0.15, -0.02, z[0]), Vector3(KERB2, UP + 0.006, z[1]), granite())
	# 점자 블록: 인도를 따라 줄, 어귀에서는 점
	var tl := tactile(false)
	var td := tactile(true)
	for z: Array in [[-24.0, NEAR_K - 0.76], [FAR_K + 0.76, 36.0]]:
		bx(b, Vector3(-11.05, UP, z[0]), Vector3(-10.75, UP + 0.005, z[1]), tl)
	for z: float in [NEAR_K - 0.76, FAR_K + 0.155]:
		bx(b, Vector3(-11.8, UP, z), Vector3(-10.15, UP + 0.005, z + 0.6), td)
	# 도로 그림: 가운데 노란 두 줄, 길 가장자리 흰 줄, 횡단보도, 정지선
	var yel := Mk.mat(Color("#d9a92c"), 0.75)
	var wh := Mk.mat(Color("#e8e6df"), 0.72)
	var mx := (KERB + KERB2) / 2.0
	for s: float in [-0.12, 0.12]:
		for z: Array in [[Z0, ZEBRA.x - 1.4], [ZEBRA.y + 1.4, Z1]]:
			bx(b, Vector3(mx + s - 0.05, 0.012, z[0]), Vector3(mx + s + 0.05, 0.017, z[1]), yel)
	for q: Array in [[KERB - 0.45, Z0, NEAR_K - 0.4], [KERB - 0.45, FAR_K + 0.4, ZEBRA.x - 0.4], [KERB - 0.45, ZEBRA.y + 0.4, Z1], [KERB2 + 0.45, Z0, ZEBRA.x - 0.4], [KERB2 + 0.45, ZEBRA.y + 0.4, Z1]]:
		bx(b, Vector3(float(q[0]) - 0.05, 0.012, q[1]), Vector3(float(q[0]) + 0.05, 0.017, q[2]), wh)
	for k in 8:
		var x := KERB2 + 0.3 + (k + 0.25) * (KERB - KERB2 - 0.6) / 8.0
		bx(b, Vector3(x, 0.012, ZEBRA.x), Vector3(x + 0.45, 0.018, ZEBRA.y), wh)
	bx(b, Vector3(KERB2 + 0.3, 0.012, ZEBRA.x - 1.3), Vector3(mx - 0.25, 0.018, ZEBRA.x - 0.95), wh)
	bx(b, Vector3(mx + 0.25, 0.012, ZEBRA.y + 0.95), Vector3(KERB - 0.3, 0.018, ZEBRA.y + 1.3), wh)
	# Drain grates sit in the curb gutter; a patched manhole sits between the traffic lanes.
	Road.drain(b, Vector3(KERB - 0.38, 0.0, -28.0))
	Road.drain(b, Vector3(KERB2 + 0.38, 0.0, 34.0))
	Road.manhole(b, Vector3(mx, 0.0, 31.0))
	var stud := Mk.mat(Color("#9c9a91"), 0.38, 0.55)
	for z in range(-62, 78, 8):
		if z > int(ZEBRA.x) - 3 and z < int(ZEBRA.y) + 3:
			continue
		for x: float in [KERB - 0.65, KERB2 + 0.65]:
			Mk.soft(b, Vector3(0.075, 0.014, 0.05), Vector3(x, 0.02, float(z)), stud, 0.006)
	# 골목 어귀의 볼라드
	var post := Mk.mat(Color("#e6b21e"), 0.5)
	for z: float in [6.25, 8.5]:
		var c := Vector3(-10.35, 0, z)
		Mk.cyl(b, 0.055, 0.7, c + Vector3(0, 0.35, 0), post, Vector3.ZERO, -1.0, 18)
		for y in [0.42, 0.56]:
			Mk.cyl(b, 0.0565, 0.05, c + Vector3(0, y, 0), Mk.glow(Color("#f4f2e8"), 0.25), Vector3.ZERO, -1.0, 18)
		Mk.sph(b, 0.055, c + Vector3(0, 0.7, 0), post, Vector3(1, 0.5, 1), 18)
		Mk.cyl(b, 0.085, 0.02, c + Vector3(0, 0.01, 0), Mk.mat(Color("#3a3c40"), 0.6, 0.3), Vector3.ZERO, -1.0, 20)


## 1.25.1: 넓어진 동쪽 작은 길 (z 0..12, 양 끝이 터널): 큰길과 같은 인도 돌 · 화강석 턱 · 점자 블록, 가운데 노란 두 줄,
## 가장자리 흰 줄, 골목 어귀의 정지선. 서쪽 인도는 골목 어귀(z NEAR_K..FAR_K)에서 끊긴다
func _east_ground(b: Node3D) -> void:
	var z0 := float(ETUN[0])
	var z1 := float(ETUN[1])
	# 서쪽 인도 (골목 양쪽 인도와 같은 높이로 이어진다), 동쪽 인도
	for zz: Array in [[z0, NEAR_K - 0.15], [FAR_K + 0.15, z1]]:
		bx(b, Vector3(9.3, 0, float(zz[0])), Vector3(EK0 - 0.15, UP, float(zz[1])), pave("new"))
	bx(b, Vector3(EK1 + 0.15, 0, z0), Vector3(EFRONT, UP, z1), pave("new"))
	# 턱: 차도를 따라 1 m 돌, 골목 어귀에서는 모퉁이를 따라 돈다
	for k in 12:
		var z := z0 + k * 1.0
		bx(b, Vector3(EK1, -0.02, z + 0.004), Vector3(EK1 + 0.15, UP + 0.006, z + 0.996), granite())
		if z + 1.0 <= NEAR_K - 0.15 + 0.001 or z >= FAR_K + 0.15 - 0.001:
			bx(b, Vector3(EK0 - 0.15, -0.02, z + 0.004), Vector3(EK0, UP + 0.006, z + 0.996), granite())
	bx(b, Vector3(EK0 - 0.15, -0.02, 5.004), Vector3(EK0, UP + 0.006, NEAR_K), granite())
	bx(b, Vector3(EK0 - 0.15, -0.02, FAR_K), Vector3(EK0, UP + 0.006, 8.996), granite())
	for q: float in [NEAR_K - 0.15, FAR_K]:
		bx(b, Vector3(9.3, -0.02, q), Vector3(EK0 - 0.154, UP + 0.006, q + 0.15), granite())
	# 점자 블록: 서쪽 인도는 줄과 어귀의 점, 동쪽 인도는 줄
	var tl := tactile(false)
	var td := tactile(true)
	for zz: Array in [[z0, NEAR_K - 0.76], [FAR_K + 0.76, z1]]:
		bx(b, Vector3(9.9, UP, float(zz[0])), Vector3(10.2, UP + 0.005, float(zz[1])), tl)
	for z: float in [NEAR_K - 0.76, FAR_K + 0.155]:
		bx(b, Vector3(9.4, UP, z), Vector3(EK0 - 0.2, UP + 0.005, z + 0.6), td)
	bx(b, Vector3(EFRONT - 0.85, UP, z0), Vector3(EFRONT - 0.55, UP + 0.005, z1), tl)
	# 차선: 가운데 노란 두 줄 (어귀 앞은 비운다), 가장자리 흰 줄, 골목에서 나오는 차의 정지선
	var yel := Mk.mat(Color("#d9a92c"), 0.75)
	var wh := Mk.mat(Color("#e8e6df"), 0.72)
	var mx := (EK0 + EK1) / 2.0
	for s: float in [-0.12, 0.12]:
		for zz: Array in [[z0, NEAR_K - 0.6], [FAR_K + 0.6, z1]]:
			bx(b, Vector3(mx + s - 0.05, 0.001, float(zz[0])), Vector3(mx + s + 0.05, 0.004, float(zz[1])), yel)
	for q: Array in [[EK0 + 0.45, z0, NEAR_K - 0.4], [EK0 + 0.45, FAR_K + 0.4, z1], [EK1 - 0.45, z0, z1]]:
		bx(b, Vector3(float(q[0]) - 0.05, 0.001, q[1]), Vector3(float(q[0]) + 0.05, 0.004, q[2]), wh)


## 골목 양쪽 모퉁이 집의 옆벽: 세탁소와 문구점이 끝나는 곳에서 큰길까지
func _corners(b: Node3D) -> void:
	var h := 11.6
	var stone := Mk.mat(Color("#55524d"), 0.75)
	var conc := Mk.mat(Color("#8d8880"), 0.85)
	for e: Array in [["render", 0.45, 4.55, -8.27], ["brick", WALL, WALL + 4.0, -8.72]]:
		var z0: float = e[1]
		var z1: float = e[2]
		var xe: float = e[3]
		bx(b, Vector3(CORNER + 0.001, 2.9, z0), Vector3(xe, h, z1), _brick(e[0]))
		bx(b, Vector3(CORNER + 0.001, 0, z0), Vector3(xe, 2.9, z1), stone)
		var f := z1 if z0 < 5.0 else z0
		var o := 1.0 if z0 < 5.0 else -1.0
		bx(b, Vector3(CORNER - 0.03, 2.75, f), Vector3(xe, 3.05, f + o * 0.09), conc)
		bx(b, Vector3(CORNER - 0.03, h, z0 - 0.04), Vector3(xe + 0.04, h + 0.1, z1 + 0.04), conc)
		Mk.cyl(b, 0.045, h - 0.2, Vector3(xe - 0.14, (h - 0.2) / 2.0, f + o * 0.06), Mk.mat(Color("#9a958d"), 0.6), Vector3.ZERO, -1.0, 12)
		for y in [4.3, 7.0, 9.7]:
			fl._win(b, Vector3(CORNER + 0.72, y, f), 0.8, 1.15, o, {"lit": 1 if y > 5.0 and y < 8.0 else 0, "curtain": true, "trim": Mk.mat(Color("#cfc8b8"), 0.7), "seed": int(z0 * 10.0 + y * 7.0)})
	# 길 이름판과 게시판
	var sg := at_node(b, Vector3(CORNER + 0.55, 2.35, 4.552))
	Mk.soft(sg, Vector3(0.78, 0.24, 0.012), Vector3(0, 0, 0.012), Mk.mat(Color("#1f58a8"), 0.5), 0.006)
	Mk.box(sg, Vector3(0.7, 0.004, 0.002), Vector3(0, -0.028, 0.0185), Mk.mat(Color("#f4f6f8"), 0.6))
	var bd := at_node(b, Vector3(-9.1, 1.35, 4.552))
	Mk.box(bd, Vector3(1.2, 0.9, 0.04), Vector3(0, 0, 0.02), Mk.mat(Color("#7a5a3a"), 0.7))
	Mk.box(bd, Vector3(1.1, 0.8, 0.004), Vector3(0, 0, 0.0415), Mk.mat(Color("#c9b48c"), 0.95))
	for q: Array in [[-0.34, 0.07, 0.3, 0.38, "#f4f1e6", 2.0], [0.02, 0.09, 0.26, 0.34, "#dfeaf4", -1.5], [0.36, 0.05, 0.28, 0.38, "#f7e7c4", 1.0], [-0.2, -0.27, 0.34, 0.18, "#f6d9d2", -2.0], [0.22, -0.27, 0.3, 0.18, "#e2efdc", 2.5]]:
		Mk.box(bd, Vector3(q[2], q[3], 0.002), Vector3(q[0], q[1], 0.0445), Mk.mat(Color(str(q[4])), 0.9), Vector3(0, 0, q[5]))
		for k in 4:
			Mk.box(bd, Vector3(float(q[2]) * (0.7 - (k % 2) * 0.15), 0.008, 0.001), Vector3(q[0], float(q[1]) + float(q[3]) * (0.3 - k * 0.17), 0.0465), Mk.mat(Color("#5a5f66"), 0.9), Vector3(0, 0, q[5]))


# --- 큰길의 집들 --------------------------------------------------------------------------------------

## 줄마다 [너비, 층, 벽, 가게, 이름, 간판 색]
const ROW_FAR := [[8.4, 3, "brick", "shut", "", ""], [7.8, 4, "tile", "book", "책방 낮달", "#2f4a3c"], [8.6, 3, "render", "drug", "큰길 약국", "#1f7a4a"], [8.8, 4, "brick_b", "cafe", "카페 달무리", "#3a2a20"],
	[8.0, 3, "tile", "flower", "꽃집 봄날", "#7d3f5a"], [8.6, 4, "brick", "food", "은하 식당", "#a8321f"], [8.2, 3, "render", "shut", "", ""], [8.4, 4, "tile", "stat", "두루 문구", "#274a7a"]]
## 1.24: 우리 쪽 두 줄은 모퉁이 집 (골목 어귀의 좁은 집) 옆에서 시작한다. 모퉁이 바로 옆은 1층 화장실이 뒤에 있어
## 셔터 내린 집, 국수집은 그 다음. 빵집과 꽃집, 국수집 (1.24.1)은 들어갈 수 있다.
const ROW_N := [[8.6, 4, "tile", "optic", "맑은 안경", "#1f5f8a"], [8.4, 4, "render", "noodle", "모퉁이 국수", "#8a3a1c"], [8.0, 3, "brick", "shut", "", ""]]
const ROW_S := [[8.4, 3, "brick", "bakery", "새벽 빵집", "#8a5a24"], [8.6, 4, "render", "flower", "들꽃 화원", "#4a6a3a"], [8.2, 3, "tile", "shut", "", ""]]
const NOODLE_MENU := ["잔치국수 6,000", "비빔국수 7,000", "칼국수 8,000", "콩국수 9,000", "김밥 3,500", "만두 5,000"]
const SNACK_MENU := ["떡볶이 4,000", "순대 4,000", "튀김 3,000", "김밥 3,500", "라면 4,500", "어묵 1,000"]
const FOOD_MENU := ["김치찌개 8,000", "된장찌개 8,000", "제육볶음 9,000", "돈가스 9,500", "비빔밥 8,500", "공기밥 1,000"]


func _rows() -> void:
	# 건너편: 카페가 골목에서 마주 보인다. +x를 보는 줄은 -z 쪽으로 자란다 (집의 오른쪽이 -z)
	_row(FRONT, 1.0, -28.6, ROW_FAR, 11)
	_row(CORNER, -1.0, 0.45 - 25.0, ROW_N, 41)
	_row(CORNER, -1.0, WALL + 4.0, ROW_S, 71)
	# 먼 곳은 간단하게
	var far := Node3D.new()
	add_child(far)
	for e: Array in [[FRONT - 0.15, TUN[0], -28.6, 5], [FRONT - 0.15, 38.2, TUN[1], 6], [CORNER + 0.15, TUN[0], -24.55, 7], [CORNER + 0.15, WALL + 29.2, TUN[1], 8]]:
		var rng := RandomNumberGenerator.new()
		rng.seed = e[3]
		var z: float = e[1]
		while z < float(e[2]) - 0.1:
			var w := minf(rng.randf_range(8.0, 13.0), float(e[2]) - z)
			var h := rng.randf_range(11.0, 19.0)
			bx(far, Vector3(float(e[0]) - 0.15, 0, z + 0.02), Vector3(float(e[0]) + 0.15, h, z + w - 0.02), _far_wall(rng.randi() % 3))
			z += w
	Mk.merge(far)


## 1.24: 큰길 양쪽 끝의 터널 (1.24.4: 아치 입구로 다시, _tunnel). 콘크리트 입구 벽과 앞으로 나온 테, 이름판, 높이 제한 표지, 들어가는 차로 위의 신호,
## 위 난간과 뒤로 올라가는 언덕 · 소나무. 안쪽은 벽 · 천장 · 좁은 보도와 주황 등이 이어지다 깜깜해진다
## 1.24.4: 골목 동쪽 끝 작은 길도 양쪽 끝이 터널이다 (EAST)
func _tunnels() -> void:
	for e in 2:
		var b := Node3D.new()
		add_child(b)
		_tunnel(b, float(TUN[e]), -1.0 if e == 0 else 1.0, e)
		Mk.merge(b)
	for e in 2:
		var b := Node3D.new()
		add_child(b)
		_tunnel(b, float(ETUN[e]), -1.0 if e == 0 else 1.0, 10 + e, EAST)
		Mk.merge(b)


## pz: 입구 앞면, s: 터널 안쪽으로 가는 z 방향, g: 길마다 다른 치수 (없으면 큰길)
## 1.24.4: 실제 터널처럼: 네모 구멍 대신 아치 입구 (벽은 ys까지 곧게, 그 위는 납작한 반원), 앞으로 나온 아치 테와 아래 받침,
## 갓돌과 울타리, 검은 화강석 이름판, 높이 제한 표지와 보조판, CCTV. 안쪽은 밝은 벽 판과 아치 천장, 입구 쪽에 촘촘한 등,
## 차로마다 신호 (들어가는 차로 초록 화살표 · 나오는 차로 빨간 X), 제트 팬, 시선 유도등 · 피난 유도등, 소화전함
func _tunnel(b: Node3D, pz: float, s: float, e: int, g := {}) -> void:
	var con := Floors._surf("", 1.0, 0.88, "paper_n", 0.35, "", Color("#a9a69d"))
	var con2 := Floors._surf("", 1.0, 0.85, "paper_n", 0.3, "", Color("#c4c1b8"))
	var base := Mk.mat(Color("#7c7973"), 0.9)
	var joint := Mk.mat(Color("#77746d"), 0.9)
	var rail := Mk.mat(Color("#8f989c"), 0.45, 0.6)
	var x0: float = g.get("x0", -26.8)
	var x1: float = g.get("x1", CORNER + 0.3)
	var ox0: float = g.get("ox0", KERB2 - 0.7)
	var ox1: float = g.get("ox1", KERB + 0.7)
	var k0: float = g.get("k0", KERB2)
	var k1: float = g.get("k1", KERB)
	var oh: float = g.get("oh", 5.9)
	var ys: float = g.get("ys", 2.7)
	var rw: float = g.get("rw", 0.6)
	var top: float = g.get("top", 8.8)
	var th := 0.8
	var yaw := 0.0 if s < 0.0 else 180.0
	var cx := (ox0 + ox1) / 2.0
	var ax := (ox1 - ox0) / 2.0
	var rv := oh - ys
	var z_a := minf(pz, pz + s * th)
	var z_b := maxf(pz, pz + s * th)
	var na := 40
	# 입구 벽: 아치 양옆은 통으로, 아치 위는 아치를 따라 잘게 (계단 진 아랫면은 아치 테와 안쪽 천장이 덮는다)
	if ox0 - x0 > 0.01:
		bx(b, Vector3(x0, 0, z_a), Vector3(ox0, top, z_b), con)
	bx(b, Vector3(ox1, 0, z_a), Vector3(x1, top, z_b), con)
	for i in na:
		var p0 := _apt(cx, ax, ys, rv, PI * i / na)
		var p1 := _apt(cx, ax, ys, rv, PI * (i + 1) / na)
		bx(b, Vector3(p0.x, maxf(p0.y, p1.y), z_a), Vector3(p1.x, top, z_b), con)
	# 아치 테: 앞으로 25 cm 나온 띠 (양쪽은 땅까지 곧게), 아래는 짙은 받침
	var f0 := minf(pz, pz - s * 0.25)
	var f1 := maxf(pz, pz - s * 0.25)
	for i in na:
		_aseg(b, _apt(cx, ax, ys, rv, PI * i / na), _apt(cx, ax, ys, rv, PI * (i + 1) / na), rw, f0, f1, con2)
	bx(b, Vector3(ox0 - rw, 0.45, f0), Vector3(ox0, ys, f1), con2)
	bx(b, Vector3(ox1, 0.45, f0), Vector3(ox1 + rw, ys, f1), con2)
	var g0 := minf(pz, pz - s * 0.3)
	var g1 := maxf(pz, pz - s * 0.3)
	bx(b, Vector3(ox0 - rw - 0.04, 0, g0), Vector3(ox0, 0.45, g1), base)
	bx(b, Vector3(ox1, 0, g0), Vector3(ox1 + rw + 0.04, 0.45, g1), base)
	# 벽 아래 받침 띠
	var zf := minf(pz, pz - s * 0.05)
	var zg := maxf(pz, pz - s * 0.05)
	for sg: Array in [[x0, ox0 - rw - 0.04], [ox1 + rw + 0.04, x1]]:
		if float(sg[1]) - float(sg[0]) > 0.05:
			bx(b, Vector3(float(sg[0]), 0, zf), Vector3(float(sg[1]), 0.35, zg), base)
	# 벽 판 이음매 (아치 테 밖에서만)
	var jz := pz - s * 0.004
	var ra := ax + rw
	var rb := rv + rw
	for y: float in g.get("rows", [1.6, 3.2, 4.8, 6.4, 8.0]):
		var xo := ra
		if y > ys:
			xo = ra * sqrt(maxf(0.0, 1.0 - pow((y - ys) / rb, 2.0)))
		var segs: Array = [[x0, cx - xo], [cx + xo, x1]] if y < oh + rw else [[x0, x1]]
		for sg: Array in segs:
			if float(sg[1]) - float(sg[0]) > 0.1:
				bx(b, Vector3(float(sg[0]), y - 0.012, jz - 0.002), Vector3(float(sg[1]), y + 0.012, jz + 0.002), joint)
	for x: float in g.get("jx", [-24.4, -22.0, -10.6]):
		bx(b, Vector3(x - 0.012, 0.35, jz - 0.002), Vector3(x + 0.012, top - 0.3, jz + 0.002), joint)
	for x: float in g.get("jx2", [-18.6, -12.8]):
		var yo := ys + rb * sqrt(maxf(0.0, 1.0 - pow((x - cx) / ra, 2.0)))
		bx(b, Vector3(x - 0.012, yo, jz - 0.002), Vector3(x + 0.012, top - 0.3, jz + 0.002), joint)
	# 갓돌 (앞으로 10 cm), 위 낮은 턱과 울타리 (기둥 · 두 줄 난간 · 촘촘한 살)
	bx(b, Vector3(x0, top - 0.3, minf(pz - s * 0.1, pz + s * 0.35)), Vector3(x1, top, maxf(pz - s * 0.1, pz + s * 0.35)), con2)
	var pa0 := minf(pz, pz + s * 0.35)
	var pa1 := maxf(pz, pz + s * 0.35)
	bx(b, Vector3(x0, top, pa0), Vector3(x1, top + 0.55, pa1), con2)
	var rz := pz + s * 0.17
	var n := int((x1 - x0) / 1.6)
	for k in n + 1:
		var x := lerpf(x0 + 0.2, x1 - 0.2, float(k) / n)
		Mk.box(b, Vector3(0.06, 0.95, 0.06), Vector3(x, top + 0.55 + 0.475, rz), rail)
	for y: float in [0.12, 0.5, 0.92]:
		Mk.cyl(b, 0.03 if y > 0.2 else 0.02, x1 - x0 - 0.3, Vector3((x0 + x1) / 2.0, top + 0.55 + y, rz), rail, Vector3(0, 0, 90), -1.0, 10)
	var nb := int((x1 - x0 - 0.4) / 0.26)
	for k in nb:
		var x := x0 + 0.33 + k * 0.26
		bx(b, Vector3(x - 0.01, top + 0.67, rz - 0.01), Vector3(x + 0.01, top + 1.47, rz + 0.01), rail)
	# 이름판: 스테인리스 테 안의 검은 화강석, 흰 새김 글씨
	var py: float = g.get("plate_y", 7.6)
	var pw: float = g.get("plate_w", 2.2)
	var pf := pz - s * 0.06
	bx(b, Vector3(cx - pw - 0.06, py - 0.61, minf(pz, pf)), Vector3(cx + pw + 0.06, py + 0.61, maxf(pz, pf)), Mk.mat(Color("#9aa0a4"), 0.3, 0.7))
	bx(b, Vector3(cx - pw, py - 0.55, minf(pz, pf - s * 0.012)), Vector3(cx + pw, py + 0.55, maxf(pz, pf - s * 0.012)), Mk.mat(Color("#2b2d30"), 0.18))
	fl._text(b, str(g.get("name", "솔고개 터널")), Vector3(cx, py + 0.12, pf - s * 0.022), 200, Color("#f1eee6"), Mk.font_b, 0.0028 * pw / 2.2, yaw)
	fl._text(b, str(g.get("len", "길이 420 m")), Vector3(cx, py - 0.3, pf - s * 0.022), 96, Color("#b8bbbe"), Mk.font_b, 0.0022 * pw / 2.2, yaw)
	# 높이 제한 표지와 보조판 (아치 테 옆 벽에)
	var sl: bool = g.get("sign_left", true)
	var sr: float = g.get("sign_r", 0.36 if sl else 0.25)
	var big := sr > 0.3
	var hs := Vector3(ox0 - rw - 0.65, ys + 1.1, pz - s * 0.03) if sl else Vector3(ox1 + rw + 0.2 + sr, ys + 1.0, pz - s * 0.03)
	Mk.cyl(b, sr, 0.03, hs, Mk.mat(Color("#d2232a"), 0.45), Vector3(90, 0, 0), -1.0, 28)
	Mk.cyl(b, sr * 0.8, 0.03, hs - Vector3(0, 0, s * 0.004), Mk.mat(Color("#f6f5f0"), 0.5), Vector3(90, 0, 0), -1.0, 28)
	fl._text(b, str(g.get("limit", "4.5m")), hs - Vector3(0, 0, s * 0.022), 120, Color("#1b1b1b"), Mk.font_b, 0.0022 if big else 0.0016, yaw)
	var sp := hs - Vector3(0, sr + 0.24, 0)
	var spw := 0.62 if big else 0.46
	bx(b, sp - Vector3(spw, 0.15, 0.012), sp + Vector3(spw, 0.15, 0.012), Mk.mat(Color("#f6f5f0"), 0.5))
	bx(b, sp - Vector3(spw - 0.03, 0.12, 0.014), sp + Vector3(spw - 0.03, 0.12, 0.014), Mk.mat(Color("#1b1b1b"), 0.5))
	bx(b, sp - Vector3(spw - 0.05, 0.1, 0.016), sp + Vector3(spw - 0.05, 0.1, 0.016), Mk.mat(Color("#f6f5f0"), 0.5))
	fl._text(b, "터널 안 진로 변경 금지", sp - Vector3(0, 0, s * 0.02), 64, Color("#1b1b1b"), Mk.font_b, 0.0015 if big else 0.0011, yaw)
	# CCTV (아치 테 오른쪽 위, 들어오는 차를 내려다본다)
	var cc := Vector3(ox1 + rw + 0.45, oh + 0.05, pz)
	if not sl:
		cc = Vector3(ox0 - rw - 0.45, oh + 0.05, pz) if ox0 - rw - x0 > 0.6 else Vector3(ox1 + rw + 0.45, oh + 0.35, pz)
	var white := Mk.mat(Color("#e9e9e6"), 0.4)
	bx(b, cc + Vector3(-0.08, -0.12, 0), cc + Vector3(0.08, 0.12, -s * 0.04), rail)
	Mk.box(b, Vector3(0.04, 0.04, 0.3), cc + Vector3(0, 0, -s * 0.18), rail)
	Mk.box(b, Vector3(0.15, 0.15, 0.36), cc + Vector3(0, -0.08, -s * 0.4), white, Vector3(-s * 20.0, 0, 0))
	Mk.cyl(b, 0.05, 0.02, cc + Vector3(0, -0.15, -s * 0.58), Mk.mat(Color("#101214"), 0.2, 0.3), Vector3(90 - s * 20.0, 0, 0), -1.0, 14)
	# 차로마다 신호: 들어가는 차로는 초록 아래 화살표, 나오는 차로는 빨간 X
	var lanes: Array = g.get("lanes", Traffic.LANES)
	var lin: float = lanes[1 if s < 0.0 else 0]
	var sz := pz + s * 1.0
	var house := Mk.mat(Color("#18191b"), 0.5)
	var green := Mk.glow(Color("#35d07f"), 2.4)
	var red := Mk.glow(Color("#ff3b30"), 2.4)
	for lx: float in lanes:
		var vy := _avy(cx, ax, ys, rv, lx)
		var sy := vy - 0.67
		bx(b, Vector3(lx - 0.03, sy + 0.38, sz - 0.03), Vector3(lx + 0.03, vy + 0.05, sz + 0.03), rail)
		bx(b, Vector3(lx - 0.38, sy - 0.38, sz - 0.14), Vector3(lx + 0.38, sy + 0.38, sz + 0.14), house)
		bx(b, Vector3(lx - 0.4, sy + 0.38, sz - 0.2), Vector3(lx + 0.4, sy + 0.41, sz + 0.16), house)
		var fz := sz - s * 0.145
		if is_equal_approx(lx, lin):
			bx(b, Vector3(lx - 0.035, sy - 0.14, fz - 0.004), Vector3(lx + 0.035, sy + 0.24, fz + 0.004), green)
			for sd: float in [-1.0, 1.0]:
				Mk.box(b, Vector3(0.22, 0.07, 0.008), Vector3(lx + sd * 0.065, sy - 0.09, fz), green, Vector3(0, 0, sd * 54.0))
		else:
			for sd: float in [-1.0, 1.0]:
				Mk.box(b, Vector3(0.5, 0.07, 0.008), Vector3(lx, sy, fz), red, Vector3(0, 0, sd * 45.0))
	# 안쪽: 곧은 벽 (밝은 벽 판) · 아치 천장 · 관리용 보도 · 길. 안으로 갈수록 어두워진다, 끝은 검은 막
	var depth := 22.0
	var bands := [[0.0, 4.0, Color("#cfccc3"), Color("#64625d"), Color("#2a2a2c")], [4.0, 10.0, Color("#5a5955"), Color("#302f2d"), Color("#141415")],
		[10.0, depth, Color("#1c1c1b"), Color("#131312"), Color("#070707")]]
	for bd: Array in bands:
		var za := minf(pz + s * float(bd[0]), pz + s * float(bd[1]))
		var zb := maxf(pz + s * float(bd[0]), pz + s * float(bd[1]))
		var wm := Mk.mat(bd[2], 0.7)
		var vm := Mk.mat(bd[3], 0.9)
		bx(b, Vector3(ox0 - 0.3, 0, za), Vector3(ox0, ys, zb), wm)
		bx(b, Vector3(ox1, 0, za), Vector3(ox1 + 0.3, ys, zb), wm)
		for i in na:
			_aseg(b, _apt(cx, ax, ys, rv, PI * i / na), _apt(cx, ax, ys, rv, PI * (i + 1) / na), 0.3, za, zb, vm)
		var wk := Mk.mat((bd[3] as Color).lightened(0.08), 0.9)
		# 1.26.2: 큰길 연석이 터널 안까지 이어져 길 쪽 면이 같은 자리에서 깜빡였다 → 터널 인도를 1.3 mm 길 쪽으로
		if k0 - ox0 > 0.05:
			bx(b, Vector3(ox0, 0, za), Vector3(k0 + 0.0013, 0.25, zb), wk)
		bx(b, Vector3(k1 - 0.0013, 0, za), Vector3(ox1, 0.25, zb), wk)
		bx(b, Vector3(maxf(k0, ox0), 0.0, za), Vector3(k1, 0.007, zb), Mk.mat(bd[4], 0.95))
		# 벽 판 이음매, 판 위 끝의 띠
		var dk := Mk.mat((bd[2] as Color).darkened(0.35), 0.8)
		var zz := float(bd[0])
		while zz < float(bd[1]) - 0.01:
			var z := pz + s * zz
			for xw: float in [ox0 + 0.002, ox1 - 0.002]:
				bx(b, Vector3(xw - 0.004, 0.25, z - 0.01), Vector3(xw + 0.004, ys - 0.2, z + 0.01), dk)
			zz += 1.25
		for xw: float in [ox0, ox1]:
			bx(b, Vector3(xw - 0.006, ys - 0.22, za), Vector3(xw + 0.006, ys - 0.14, zb), dk)
	# 길 표시: 가장자리 흰 실선, 가운데 노란 두 줄 (안으로 갈수록 어둡게)
	for bd: Array in [[0.0, 4.0, 1.0], [4.0, 10.0, 0.45], [10.0, depth, 0.15]]:
		var za := minf(pz + s * float(bd[0]), pz + s * float(bd[1]))
		var zb := maxf(pz + s * float(bd[0]), pz + s * float(bd[1]))
		var lw := Mk.mat(Color("#d9d9d4").darkened(1.0 - float(bd[2])), 0.8)
		for x: float in [maxf(k0, ox0) + 0.25, k1 - 0.25]:
			bx(b, Vector3(x - 0.06, 0.007, za), Vector3(x + 0.06, 0.009, zb), lw)
		if g.get("center", true):
			var mx := (k1 + k0) / 2.0
			var yl := Mk.mat(Color("#8a6f26").darkened(1.0 - float(bd[2])), 0.8)
			for o: float in [-0.12, 0.12]:
				bx(b, Vector3(mx + o - 0.05, 0.007, za), Vector3(mx + o + 0.05, 0.009, zb), yl)
	# 등: 양 어깨의 줄 등, 입구 쪽 8 m는 두 배로 촘촘하게
	var lamp := Mk.glow(Color("#ffe2b0"), 2.4)
	var lamp_dark := Mk.mat(Color("#2a2b2d"), 0.6, 0.3)
	var lz := 0.9
	while lz < depth - 1.0:
		for t: float in [0.3 * PI, 0.7 * PI]:
			var p := _apt(cx, ax, ys, rv, t)
			var d := Vector2(ax * sin(t), rv * cos(t)).normalized()
			var inw := Vector2(d.y, -d.x)
			var ang := rad_to_deg(atan2(d.y, d.x))
			var z := pz + s * lz
			Mk.box(b, Vector3(0.26, 0.06, 1.05), Vector3(p.x + inw.x * 0.03, p.y + inw.y * 0.03, z), lamp_dark, Vector3(0, 0, ang))
			Mk.box(b, Vector3(0.18, 0.04, 0.95), Vector3(p.x + inw.x * 0.065, p.y + inw.y * 0.065, z), lamp, Vector3(0, 0, ang))
		lz += 1.2 if lz < 8.0 else 2.4
	# 제트 팬 (천장에 매단 원통, 큰 터널은 둘)
	var fz0 := pz + s * 7.2
	var fan := Mk.mat(Color("#74777a"), 0.4, 0.5)
	var fan_rim := Mk.mat(Color("#45474a"), 0.5, 0.4)
	var fxs: Array = [cx - 1.4, cx + 1.4] if ax > 3.5 else [cx]
	for fx: float in fxs:
		var vy := _avy(cx, ax, ys, rv, fx)
		var fy := vy - 0.85
		Mk.cyl(b, 0.42, 3.2, Vector3(fx, fy, fz0), fan, Vector3(90, 0, 0), -1.0, 20)
		for sd: float in [-1.0, 1.0]:
			Mk.cyl(b, 0.45, 0.14, Vector3(fx, fy, fz0 + sd * 1.55), fan_rim, Vector3(90, 0, 0), -1.0, 20)
			Mk.cyl(b, 0.36, 0.02, Vector3(fx, fy, fz0 + sd * 1.63), Mk.mat(Color("#141516"), 0.8), Vector3(90, 0, 0), -1.0, 20)
			bx(b, Vector3(fx - 0.035, fy + 0.4, fz0 + sd * 0.9 - 0.035), Vector3(fx + 0.035, vy + 0.05, fz0 + sd * 0.9 + 0.035), rail)
			bx(b, Vector3(fx - 0.3, fy + 0.4, fz0 + sd * 0.9 - 0.04), Vector3(fx + 0.3, fy + 0.46, fz0 + sd * 0.9 + 0.04), rail)
	# 벽의 시선 유도등 (호박색 작은 등), 피난 유도등 (초록)
	var amber := Mk.glow(Color("#ffb347"), 1.8)
	var exitg := Mk.glow(Color("#3fd27a"), 1.8)
	for k in 7:
		var z := pz + s * (3.0 + k * 3.0)
		for xw: float in [ox0, ox1]:
			var en := 1.0 if xw < cx else -1.0
			bx(b, Vector3(xw, 1.15, z - 0.05), Vector3(xw + en * 0.025, 1.25, z + 0.05), amber)
	for d: float in [9.0, 15.0, 21.0]:
		var z := pz + s * d
		for xw: float in [ox0, ox1]:
			var en := 1.0 if xw < cx else -1.0
			bx(b, Vector3(xw, 0.75, z - 0.28), Vector3(xw + en * 0.03, 0.98, z + 0.28), exitg)
	var zend := pz + s * depth
	bx(b, Vector3(ox0 - 0.3, 0, minf(zend, zend + s * 0.2)), Vector3(ox1 + 0.3, oh + 0.35, maxf(zend, zend + s * 0.2)), Mk.mat(Color.BLACK, 1.0))
	# 소화전함 · 비상전화 (입구 안쪽 벽, 빨간 테 안의 흰 문 둘, 위 빨간 띠와 표시등)
	var ex := ox1 if s < 0.0 else ox0
	var en2 := -1.0 if s < 0.0 else 1.0
	var ez := pz + s * 2.6
	bx(b, Vector3(ex, 0.75, ez - 0.5), Vector3(ex + en2 * 0.1, 1.95, ez + 0.5), Mk.mat(Color("#c8281f"), 0.5))
	bx(b, Vector3(ex, 0.8, ez - 0.45), Vector3(ex + en2 * 0.115, 1.58, ez + 0.45), Mk.mat(Color("#eceae4"), 0.45))
	bx(b, Vector3(ex, 1.62, ez - 0.45), Vector3(ex + en2 * 0.115, 1.9, ez + 0.45), Mk.mat(Color("#d63a2c"), 0.45))
	bx(b, Vector3(ex + en2 * 0.112, 0.82, ez - 0.004), Vector3(ex + en2 * 0.12, 1.56, ez + 0.004), Mk.mat(Color("#55585c"), 0.6))
	for sd: float in [-1.0, 1.0]:
		bx(b, Vector3(ex + en2 * 0.115, 1.15, ez + sd * 0.06 - 0.012), Vector3(ex + en2 * 0.135, 1.27, ez + sd * 0.06 + 0.012), rail)
	fl._text(b, "소화전 · 비상전화", Vector3(ex + en2 * 0.12, 1.76, ez), 64, Color("#ffffff"), Mk.font_b, 0.0015, 90.0 * en2)
	fl._text(b, "119", Vector3(ex + en2 * 0.12, 1.3, ez - 0.25), 56, Color("#c8281f"), Mk.font_b, 0.0021, 90.0 * en2)
	Mk.sph(b, 0.05, Vector3(ex + en2 * 0.07, 2.02, ez), Mk.glow(Color("#ff4030"), 2.6))
	# 동쪽 작은 길은 사람이 걸어 들어올 수 있다: 입구 안 1.5 m에서 막는다
	if g.get("block", false):
		fl._block(Vector3(ox1 - x0, 3.0, 0.3), Vector3((x0 + ox1) / 2.0, 1.5, pz + s * 1.5))
	# 위 언덕: 입구 위에서 뒤로 올라가는 겨울 풀 비탈 (눈이 오면 흰 덮개), 소나무
	var hx0: float = g.get("hx0", x0)
	var hx1: float = g.get("hx1", x1)
	var hl := 24.0
	var rise := 9.0
	var ang := atan2(rise, hl)
	var hlen := sqrt(hl * hl + rise * rise)
	var rot := Vector3(rad_to_deg(-s * ang), 0, 0)
	var hc := Vector3((hx0 + hx1) / 2.0, top + 0.55 + rise / 2.0 - 0.5, pz + s * (0.35 + hl / 2.0))
	Mk.box(b, Vector3(hx1 - hx0, 1.0, hlen), hc, Mk.mat(Color("#5f5b43"), 0.95), rot)
	var nrm := Basis.from_euler(Vector3(deg_to_rad(rot.x), 0, 0)) * Vector3.UP
	fl.snow_cover.append(Mk.box(self, Vector3(hx1 - hx0, 0.02, hlen), hc + nrm * 0.515, Mk.mat(Color("#e8edf4"), 0.9), rot))
	var rng := RandomNumberGenerator.new()
	rng.seed = 501 + e
	var pine := Mk.mat(Color("#2c4632"), 0.85)
	var bark := Mk.mat(Color("#4a3426"), 0.9)
	for k in int(g.get("trees", 16)):
		var t := rng.randf_range(0.12, 0.95)
		var x := rng.randf_range(hx0 + 0.8, hx1 - 0.6)
		var gy := top + 0.55 + t * rise
		var p := Vector3(x, gy, pz + s * (0.35 + t * hl))
		var h := rng.randf_range(3.2, 5.6)
		Mk.cyl(b, 0.09, h * 0.35, p + Vector3(0, h * 0.17, 0), bark, Vector3.ZERO, 0.12, 8)
		for c in 3:
			var cy := h * (0.3 + c * 0.22)
			var cr := h * (0.26 - c * 0.06)
			Mk.cyl(b, 0.0, h * 0.34, p + Vector3(0, cy + h * 0.17, 0), pine, Vector3(0, rng.randf() * 60.0, 0), cr, 10)


## 1.24.4: 터널 아치 위의 점 (t 0: 왼쪽 벽 위 끝, PI: 오른쪽). 가로 반지름 ax, 세로 rv, 벽이 곧게 서는 높이 ys
func _apt(cx: float, ax: float, ys: float, rv: float, t: float) -> Vector2:
	return Vector2(cx - ax * cos(t), ys + rv * sin(t))


## 1.24.4: x에서의 아치 천장 높이
func _avy(cx: float, ax: float, ys: float, rv: float, x: float) -> float:
	return ys + rv * sqrt(maxf(0.0, 1.0 - pow((x - cx) / ax, 2.0)))


## 1.24.4: 아치 한 토막: p0 → p1 줄에서 바깥으로 두께 t, z0..z1
func _aseg(b: Node3D, p0: Vector2, p1: Vector2, t: float, z0: float, z1: float, m: Material) -> void:
	var d := p1 - p0
	var ln := d.length()
	d = d / ln
	var nn := Vector2(-d.y, d.x)
	var c := (p0 + p1) / 2.0 + nn * t / 2.0
	Mk.box(b, Vector3(ln + 0.03, t, absf(z1 - z0)), Vector3(c.x, c.y, (z0 + z1) / 2.0), m, Vector3(0, 0, rad_to_deg(atan2(d.y, d.x))))


## 멀리 있는 집의 벽: 창이 그려진 그림, 몇은 불이 켜져 있다
func _far_wall(k: int) -> StandardMaterial3D:
	var key := "far%d" % k
	if not _mats.has(key):
		var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
		var em := Image.create(256, 256, false, Image.FORMAT_RGB8)
		img.fill([Color("#8f8779"), Color("#74503f"), Color("#a5a29a")][k])
		em.fill(Color.BLACK)
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + k
		for y in 4:
			for x in 4:
				var r := Rect2i(x * 64 + 12, y * 64 + 12, 40, 34)
				img.fill_rect(r.grow(3), Color("#cfcac0"))
				img.fill_rect(r, Color("#222830"))
				img.fill_rect(Rect2i(x * 64 + 31, y * 64 + 12, 2, 34), Color("#aab0b5"))
				if rng.randf() < 0.45:
					em.fill_rect(r, [Color("#ffd79a"), Color("#ffe6bd"), Color("#cfe3ff")][rng.randi() % 3])
		img.generate_mipmaps()
		em.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.emission_enabled = true
		m.emission_texture = ImageTexture.create_from_image(em)
		m.emission_energy_multiplier = 0.7
		m.roughness = 0.9
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / 11.0
		_mats[key] = m
		_lamps.append([m, 0.7])
	return _mats[key]


## 한 줄의 집들. x: 앞면, s: 보는 쪽 (+1이면 +x), z: 시작하는 곳
func _row(x: float, s: float, z: float, list: Array, sd: int) -> void:
	for k in list.size():
		var w: float = list[k][0]
		_house(at_node(self, Vector3(x, 0, z + w / 2.0), 90.0 * s), list[k], sd + k, s)
		z += w


## 집 하나: 앞이 +z, 가운데가 원점
func _house(n: Node3D, d: Array, sd: int, s: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 31
	var w: float = d[0]
	var nf: int = d[1]
	var h := 2.9 + nf * 2.75 + 0.6
	var b := at_node(n, Vector3.ZERO)
	var stone := Mk.mat([Color("#55524d"), Color("#6a6258"), Color("#4a4d50")][sd % 3], 0.75)
	var conc := Mk.mat(Color("#8d8880"), 0.85)
	bx(b, Vector3(-w / 2.0, 2.9, -0.2), Vector3(w / 2.0, h, 0), _brick(d[2]))
	bx(b, Vector3(-w / 2.0, 2.75, -0.18), Vector3(w / 2.0, 3.05, 0.09), conc)
	bx(b, Vector3(-w / 2.0, h, -0.2), Vector3(w / 2.0, h + 0.1, 0.14), conc)
	for f in range(1, nf):
		bx(b, Vector3(-w / 2.0, 2.92 + f * 2.75, 0), Vector3(w / 2.0, 3.0 + f * 2.75, 0.045), conc)
	Mk.cyl(b, 0.045, h - 0.2, Vector3(w / 2.0 - 0.16, (h - 0.2) / 2.0, 0.07), Mk.mat(Color("#9a958d"), 0.6), Vector3.ZERO, -1.0, 12)
	var cols := 4 if w > 8.3 else 3
	for f in nf:
		for c in cols:
			var roll := rng.randf()
			fl._win(b, Vector3(-w / 2.0 + 0.4 + (c + 0.5) * (w - 0.8) / cols, 4.4 + f * 2.75, 0), 1.1, 1.3, 1.0, {
				"lit": 1 if roll < 0.42 else (2 if roll < 0.52 else 0), "curtain": rng.randf() < 0.6, "grille": f == 0 and c == 0, "ac": f > 0 and rng.randf() < 0.34,
				"trim": Mk.mat([Color("#cfc8b8"), Color("#8f8a82"), Color("#dcd6ca")][sd % 3], 0.7), "seed": sd * 100 + f * 10 + c})
	# 1층: 가게 하나와 옆의 현관
	var ow := w - 2.6
	var ox := -0.75
	bx(b, Vector3(-w / 2.0, 0, -0.2), Vector3(ox - ow / 2.0, 2.75, 0), stone)
	bx(b, Vector3(ox + ow / 2.0, 0, -0.2), Vector3(w / 2.0, 2.75, 0), stone)
	var dx := w / 2.0 - 0.85
	bx(b, Vector3(dx - 0.45, 0, 0), Vector3(dx + 0.45, 2.1, 0.02), Mk.mat(Color("#3a3d42"), 0.45, 0.4))
	bx(b, Vector3(dx - 0.38, 0.9, 0.02), Vector3(dx + 0.38, 2.02, 0.026), Mk.mat(Color("#1a2028"), 0.15, 0.3))
	Mk.box(b, Vector3(0.02, 0.3, 0.03), Vector3(dx - 0.32, 1.05, 0.045), Mk.mat(Color("#b9bec3"), 0.35, 0.7))
	if str(d[3]) == "shut":
		bx(b, Vector3(ox - ow / 2.0, 0, -0.2), Vector3(ox + ow / 2.0, 2.75, 0), stone)
		fl._shutter(b, Vector3(ox - ow / 4.0, 0, 0), ow / 2.0 - 0.3, 2.0, 1.0)
		fl._shutter(b, Vector3(ox + ow / 4.0, 0, 0), ow / 2.0 - 0.3, 2.0, 1.0)
	else:
		_shop(b, n, ox, ow, str(d[3]), str(d[4]), Color(str(d[5])), rng, s)
	Mk.merge(b)


## 불 켜진 가게: 깊이가 있는 안 (shopin.gd, 그 등만 비춘다), 유리 앞면, 간판과 줄등.
## 1.24: 우리 쪽 빵집 (자동문)과 꽃집 (열어 둔 문)은 들어갈 수 있다. 나머지는 문이 닫혀 있다.
func _shop(b: Node3D, n: Node3D, ox: float, ow: float, kind: String, nm: String, col: Color, rng: RandomNumberGenerator, s: float) -> void:
	var near := s < 0.0
	var open := near and kind in ["bakery", "flower", "noodle"]
	var fr := Mk.mat(Color("#d9dde0") if kind in ["drug", "optic"] else Color("#26282b"), 0.4, 0.4)
	var a := ox - ow / 2.0
	var e := ox + ow / 2.0
	var dp := (5.0 if kind == "bakery" else 4.6) if near else 3.4
	var inn := at_node(n, Vector3.ZERO)
	var bl: Array = []
	var lights: Array = []
	match kind:
		"bakery":
			lights = ShopIn.bakery(inn, a, e, dp, rng, bl, fl)
		"flower":
			lights = ShopIn.florist(inn, a, e, dp, rng, bl, fl, open)
		"noodle":
			lights = ShopIn.eatery(inn, a, e, dp, rng, bl, fl, NOODLE_MENU, "#eee3cf", "#d9b98a")
		"food":
			lights = ShopIn.eatery(inn, a, e, dp, rng, bl, fl, FOOD_MENU, "#f0e6d8", "#e8e2d6")
		"optic":
			lights = ShopIn.optic(inn, a, e, dp, rng, bl, fl)
		"book", "stat":
			lights = ShopIn.books(inn, a, e, dp, rng, bl, fl, kind == "stat")
		"drug":
			lights = ShopIn.pharmacy(inn, a, e, dp, rng, bl, fl)
		"salon":
			lights = ShopIn.salon(inn, a, e, dp, rng, bl, fl)
		"snack":
			lights = ShopIn.eatery(inn, a, e, dp, rng, bl, fl, SNACK_MENU, "#f6ead8", "#f0e2c8")
		_:
			lights = ShopIn.cafe(inn, a, e, dp, rng, bl, fl)
	Mk.merge(inn)
	fl.su_more.append(inn)
	fl._su_lights.append_array(lights)
	var gl := Mk.glass(Color(0.75, 0.85, 0.92, 0.1))
	var d0 := e - 1.25
	var d1 := e - 0.25
	var yaw := n.rotation_degrees.y
	if open:
		for q: Array in bl:
			fl._block(q[0], n.to_global(q[1]), yaw)
		var c0 := n.to_global(Vector3(a, 0, 0))
		var c1 := n.to_global(Vector3(e, 0, -dp))
		rooms[{"bakery": "bakery", "flower": "florist", "noodle": "noodle"}[kind]] = Rect2(minf(c0.x, c1.x), minf(c0.z, c1.z), absf(c1.x - c0.x), absf(c1.z - c0.z))
		var g0 := n.to_global(Vector3(d0, 0, 0))
		var g1 := n.to_global(Vector3(d1, 0, 0))
		_gaps.append(Vector2(minf(g0.z, g1.z), maxf(g0.z, g1.z)))
		# 고정 유리 둘과 문 자리: 창살, 아래 · 가운데 · 위 띠, 문턱
		for x: float in [a, (a + d0) / 2.0, d0, d1, e]:
			bx(b, Vector3(maxf(a, x - 0.03), 0.02, -0.05), Vector3(minf(e, x + 0.03), 2.53, 0.0), fr)
		for q: Array in [[a, d0, 0.02, 0.14], [d1, e, 0.02, 0.14], [a, e, 2.05, 2.1], [a, e, 2.46, 2.56]]:
			bx(b, Vector3(q[0], q[2], -0.049), Vector3(q[1], q[3], -0.001), fr)
		for q: Array in [[a, d0, 0.14, 2.05], [d1, e, 0.14, 2.05], [a, e, 2.1, 2.46]]:
			bx(b, Vector3(q[0], q[2], -0.028), Vector3(q[1], q[3], -0.022), gl)
		bx(b, Vector3(d0 + 0.03, UP - 0.004, -0.07), Vector3(d1 - 0.03, UP + 0.004, 0.0), Mk.mat(Color("#9aa2aa"), 0.35, 0.7))
		if kind == "flower":
			_swing_open(n, d0, d1, fr, gl)
		else:
			_slide_door(n, d0, d1, fr, gl)
		if kind == "noodle":
			_noodle_in(n, a, e, dp, yaw)
	else:
		for k in 5:
			var x := a + k * ow / 4.0
			bx(b, Vector3(maxf(a, x - 0.03), 0.02, -0.05), Vector3(minf(e, x + 0.03), 2.53, 0.0), fr)
		for y: Array in [[0.02, 0.14], [2.05, 2.1], [2.46, 2.56]]:
			bx(b, Vector3(a, y[0], -0.049), Vector3(e, y[1], -0.001), fr)
		bx(b, Vector3(a, 0.14, -0.028), Vector3(e, 2.46, -0.022), gl)
		Mk.cyl(b, 0.012, 0.5, Vector3(a + ow * 0.75 - 0.1, 1.1, 0.03), Mk.mat(Color("#c9cdd0"), 0.3, 0.8), Vector3.ZERO, -1.0, 10)
	match kind:
		"drug":
			for q in [Vector3(0.36, 0.12, 0.05), Vector3(0.12, 0.36, 0.052)]:
				Mk.box(b, q, Vector3(e - 0.35, 2.02, 0.05), night_glow(Color("#3fd07a"), 1.8))
		"noodle":
			# 문 옆 고정 유리 안쪽에 매단 판 (1.24.1부터 문을 열었다)
			var hx := d0 - 0.45 if open else a + ow * 0.875
			Mk.box(b, Vector3(0.4, 0.22, 0.012), Vector3(hx, 1.55, -0.045), Mk.mat(Color("#2e2620"), 0.7))
			for q: float in [-1.0, 1.0]:
				Mk.box(b, Vector3(0.004, 0.16, 0.003), Vector3(hx + q * 0.07, 1.72, -0.045), Mk.mat(Color("#c9b48c"), 0.8), Vector3(0, 0, q * 35.0))
			fl._text(n, "영업 중" if open else "준비 중", Vector3(hx, 1.58, -0.037), 70, Color("#f4ead8"), Mk.font_sign, 0.0011)
			fl._text(n, "어서 오세요" if open else "15:00 - 17:00", Vector3(hx, 1.49, -0.037), 40, Color("#d9cbb4"), Mk.font_b, 0.0011)
		"flower":
			var hues: Array = ["#e58aa0", "#f3c95f", "#f4f0e6", "#b06ac0", "#e8604a", "#f0a8b8"]
			var x1 := (d0 - 0.3) if open else (e - 0.2)
			var k := 0
			var x := a + 0.35
			while x < x1:
				var t := Vector3(x, UP, 0.28 + (k % 2) * 0.14)
				Mk.cyl(b, 0.12, 0.26, t + Vector3(0, 0.13, 0), Mk.mat(Color("#8f9498"), 0.4, 0.5), Vector3.ZERO, 0.095, 18)
				for q in 9:
					var o := Vector3(cos(q * 2.4) * 0.09, 0.42 + (q % 3) * 0.05, sin(q * 2.4) * 0.09)
					Mk.sph(b, 0.045, t + o, Mk.mat(Color(str(hues[(k + (1 if q > 5 else 0)) % hues.size()])), 0.8), Vector3(1, 0.8, 1), 8)
					Mk.cyl(b, 0.006, 0.22, t + o * Vector3(0.7, 1, 0.7) - Vector3(0, 0.12, 0), Mk.mat(Color("#4f8a4a"), 0.8), Vector3.ZERO, -1.0, 5)
				x += 0.42
				k += 1
			if near:
				fl._block(Vector3(x - 0.42 - a + 0.3, 0.7, 0.5), n.to_global(Vector3((a + x - 0.42) / 2.0 + 0.15, 0.35, 0.35)), yaw)
	# 간판과 간판을 비추는 줄등
	bx(b, Vector3(a - 0.1, 2.58, 0.0), Vector3(e + 0.1, 3.08, 0.2), Mk.mat(col.darkened(0.35), 0.5))
	bx(b, Vector3(a - 0.05, 2.63, 0.2), Vector3(e + 0.05, 3.03, 0.212), Mk.mat(col, 0.55))
	var lb := fl._text(n, nm, Vector3(ox, 2.83, 0.218), 230, Color("#fbf6ea"), Mk.font_sign, 0.0013)
	lb.shaded = false
	bx(b, Vector3(a, 3.14, 0.3), Vector3(e, 3.17, 0.34), night_glow(Color("#ffe9c4"), 2.0))
	for k in 3:
		var x := a + 0.3 + k * (ow - 0.6) / 2.0
		bx(b, Vector3(x - 0.012, 3.08, 0.1), Vector3(x + 0.012, 3.14, 0.32), fr)


## 1.24: 골목 동쪽 끝 건너편 집의 1층 가게 (poles.gd의 집 앞면 n, 가운데 x bx, 폭 bw). 왼쪽 0.3 m와 오른쪽
## 위층 현관 자리는 돌벽으로 남는다. 들어갈 수 없다.
func front_shop(n: Node3D, hx: float, bw: float, kind: String, nm: String, col: Color, rng: RandomNumberGenerator) -> void:
	# 큰길 쪽에 같은 자리의 노드를 두고 짓는다 (poles.gd는 집들을 한 덩이로 합치는데, 가게 안은 따로 남아야 한다)
	var hn := at_node(self, n.global_position, n.global_rotation_degrees.y)
	var b := at_node(hn, Vector3.ZERO)
	var stone := Mk.mat(Color("#55524d"), 0.75)
	var a := hx - bw / 2.0 + 0.3
	var e := hx + bw / 2.0 - 1.4
	bx(b, Vector3(hx - bw / 2.0, 0, -0.2), Vector3(a, 2.9, 0), stone)
	bx(b, Vector3(e, 0, -0.2), Vector3(hx + bw / 2.0, 2.9, 0), stone)
	bx(b, Vector3(a, 2.56, -0.2), Vector3(e, 2.9, 0), stone)
	var dx := hx + bw / 2.0 - 0.75
	bx(b, Vector3(dx - 0.42, 0, 0), Vector3(dx + 0.42, 2.1, 0.02), Mk.mat(Color("#3a3d42"), 0.45, 0.4))
	bx(b, Vector3(dx - 0.36, 0.9, 0.02), Vector3(dx + 0.36, 2.02, 0.026), Mk.mat(Color("#1a2028"), 0.15, 0.3))
	_shop(b, hn, (a + e) / 2.0, e - a, kind, nm, col, rng, 1.0)
	Mk.merge(b)


## 빵집 자동문: 문짝 하나가 왼쪽 고정 유리 뒤로 밀려난다
func _slide_door(n: Node3D, d0: float, d1: float, fr: Material, gl: Material) -> void:
	var w := d1 - d0
	var c := (d0 + d1) / 2.0
	var lf := at_node(n, Vector3(c, 0, -0.078))
	Mk.box(lf, Vector3(w, 0.08, 0.04), Vector3(0, UP + 0.04, 0), fr)
	Mk.box(lf, Vector3(w, 0.05, 0.04), Vector3(0, 2.02, 0), fr)
	for q: float in [-1.0, 1.0]:
		Mk.box(lf, Vector3(0.045, 1.92, 0.04), Vector3(q * (w / 2.0 - 0.0225), UP + 1.0, 0), fr)
	Mk.box(lf, Vector3(w - 0.09, 1.88, 0.008), Vector3(0, UP + 1.0, 0), gl)
	fl._auto_door(lf, 0.46)
	var sb := fl._block(Vector3(w, 2.2, 0.12), n.to_global(Vector3(c, 1.1, -0.05)), n.rotation_degrees.y)
	_doors.append([lf, c, c - w + 0.04, n.to_global(Vector3(c, 0, -0.05)), sb, 0.0, 0.0])


## 국수집 안 (1.24.1): 주방 앞 선반이 주문하는 곳 (E), 오른쪽 끝 주방 틈은 천 가림막으로 막았다
func _noodle_in(n: Node3D, a: float, e: float, dp: float, yaw: float) -> void:
	var pz := -dp + 1.1
	var p0 := a + 0.3
	var p1 := e - 0.9
	fl._usable("noodle", Vector3(p1 - p0, 1.1, 0.12), n.to_global(Vector3((p0 + p1) / 2.0, 1.0, pz + 0.27)), yaw)
	fl._block(Vector3(e - p1, 2.2, 0.12), n.to_global(Vector3((p1 + e) / 2.0, 1.1, pz)), yaw)
	# 주방 틈의 가림막: 위 막대에 매단 천 석 장과 "주방"
	var cl := Mk.mat(Color("#e9dfcb"), 0.85)
	Mk.cyl(n, 0.012, e - p1, Vector3((p1 + e) / 2.0, 2.02, pz), Mk.mat(Color("#5a3a24"), 0.5), Vector3(0, 0, 90), -1.0, 10)
	var cw := (e - p1 - 0.04) / 3.0
	for k in 3:
		Mk.box(n, Vector3(cw - 0.02, 0.62, 0.008), Vector3(p1 + 0.02 + cw * (k + 0.5), 1.7, pz), cl)
	fl._text(n, "주방", Vector3((p1 + e) / 2.0, 1.78, pz + 0.006), 64, Color("#7a2a1a"), Mk.font_sign, 0.0011)
	# 선반 위 작은 안내
	fl._text(n, "주문은 여기서", Vector3((p0 + p1) / 2.0, 1.3, pz + 0.205), 44, Color("#7a2a1a"), Mk.font_b, 0.0011)


## 꽃집 문: 안쪽으로 활짝 열어 오른쪽 벽을 따라 세워 두었다 (문 멈춤쇠)
func _swing_open(n: Node3D, d0: float, d1: float, fr: Material, gl: Material) -> void:
	var w := d1 - d0 - 0.04
	var lf := at_node(n, Vector3(d1 - 0.03, 0, -0.07), -90.0)
	Mk.box(lf, Vector3(w, 0.1, 0.04), Vector3(-w / 2.0, UP + 0.05, 0), fr)
	Mk.box(lf, Vector3(w, 0.06, 0.04), Vector3(-w / 2.0, 2.02, 0), fr)
	for x: float in [-0.025, -w + 0.025]:
		Mk.box(lf, Vector3(0.05, 1.89, 0.04), Vector3(x, UP + 1.03, 0), fr)
	Mk.box(lf, Vector3(w - 0.1, 1.86, 0.008), Vector3(-w / 2.0, UP + 1.03, 0), gl)
	for q: float in [-1.0, 1.0]:
		Mk.cyl(lf, 0.012, 0.36, Vector3(-w + 0.1, 1.05, q * 0.045), Mk.mat(Color("#c9cdd0"), 0.3, 0.8), Vector3.ZERO, -1.0, 10)
	Mk.box(n, Vector3(0.06, 0.04, 0.06), Vector3(d1 - 0.1, UP + 0.02, -0.07 - w - 0.04), Mk.mat(Color("#5a5f66"), 0.5, 0.4))
	fl._block(Vector3(0.08, 2.1, w), n.to_global(Vector3(d1 - 0.03, 1.05, -0.07 - w / 2.0)), n.rotation_degrees.y)


## 자동문: 누가 문 가까이 있으면 열리고, 모두 떠나면 조금 뒤에 닫힌다
func door_tick(points: Array, dt: float) -> void:
	for d: Array in _doors:
		var c: Vector3 = d[3]
		var near := false
		for p in points:
			var v: Vector3 = p
			if absf(v.z - c.z) < 0.95 and absf(v.x - c.x) < 1.6 and v.y < 2.0:
				near = true
		var hold: float = 0.8 if near else float(d[6]) - dt
		d[6] = hold
		var o: float = d[5]
		if hold > 0.0 and o < 0.01:
			Sfx.play("door", -14.0, 1.6)
		o = move_toward(o, 1.0 if hold > 0.0 else 0.0, dt * 2.2)
		d[5] = o
		var ee := o * o * (3.0 - 2.0 * o)
		(d[0] as Node3D).position.x = lerpf(float(d[1]), float(d[2]), ee)
		(d[4] as StaticBody3D).collision_layer = 0 if o > 0.85 else 8


## 들어갈 수 있는 가게 안이면 그 이름 ("" 아님)
static func room_at(p: Vector3) -> String:
	for k: String in rooms:
		if (rooms[k] as Rect2).has_point(Vector2(p.x, p.z)) and p.y < 2.5:
			return k
	return ""


## 큰길의 비와 눈이 내 쪽으로 따라온다 (2 m씩). 가게 안 (x CORNER..FRONT 밖)에는 떨어지지 않는다
func weather_setup() -> void:
	for q in wx_fx:
		var mt := ((q as GPUParticles3D).draw_pass_1 as PrimitiveMesh).material as ShaderMaterial
		mt.set_shader_parameter("xhi", CORNER)
		mt.set_shader_parameter("xlo", FRONT)


func weather_follow(p: Vector3) -> void:
	if wx_fx.is_empty():
		return
	var z := 7.0
	if p.x < CORNER + 5.0 and p.x > FRONT and p.y < 2.5:
		z = snappedf(clampf(p.z, -6.0, 22.0), 2.0)
	if is_equal_approx(z, _wx_z):
		return
	_wx_z = z
	for q in wx_fx:
		var g := q as GPUParticles3D
		var at: Vector3 = g.get_meta("at")
		at.z = z
		g.set_meta("at", at)
		g.position.z = z
		((g.draw_pass_1 as PrimitiveMesh).material as ShaderMaterial).set_shader_parameter("wall", z - 9.98)


# --- 길 위의 것들 --------------------------------------------------------------------------------------

func _furniture() -> void:
	var b := Node3D.new()
	add_child(b)
	# 가드레일: 골목 어귀와 횡단보도에서 끊긴다
	var rail := Mk.mat(Color("#59645f"), 0.5, 0.4)
	for z: Array in [[-23.0, 5.3], [9.4, ZEBRA.x - 0.4], [ZEBRA.y + 0.4, 37.0]]:
		var za: float = z[0]
		var zb: float = z[1]
		for y in [0.42, 0.62, 0.86]:
			Mk.cyl(b, 0.022 if y > 0.8 else 0.015, zb - za, Vector3(-11.98, UP + y, (za + zb) / 2.0), rail, Vector3(90, 0, 0), -1.0, 10)
		var n := maxi(1, roundi((zb - za) / 1.9))
		for k in n + 1:
			var q := lerpf(za, zb, float(k) / n)
			Mk.cyl(b, 0.032, 0.9, Vector3(-11.98, UP + 0.45, q), rail, Vector3.ZERO, -1.0, 12)
			Mk.sph(b, 0.034, Vector3(-11.98, UP + 0.91, q), rail, Vector3(1, 0.6, 1), 12)
	for p: Array in [[-11.72, -13.0, -1.0], [-11.72, 3.2, -1.0], [-11.72, 22.6, -1.0], [-19.7, -4.0, 1.0], [-19.7, 13.0, 1.0], [-19.7, 31.0, 1.0]]:
		_street_lamp(b, Vector3(p[0], UP, p[1]), p[2])
	# 나무 자리는 턱과 가드레일에서 떨어진 인도 안쪽, 가지는 가게 쪽으로 덜 뻗는다
	for p: Array in [[-11.55, -7.0, 1], [-11.55, 11.6, 2], [-11.55, 27.0, 3], [-19.88, -10.0, 4], [-19.88, 4.4, 5], [-19.88, 24.0, 6]]:
		_tree(b, Vector3(p[0], UP, p[1]), p[2], 1.0 if float(p[0]) > -15.0 else -1.0)
	# 신호등: 우리 쪽 인도와 건너편 인도, 차 신호는 팔을 뻗어 차로 위에
	for c in [Color("#ff3b2c"), Color("#ffb62e"), Color("#35d07f")]:
		car_l.append(Mk.glow(c, 2.6).duplicate())
	for c in [Color("#ff3b2c"), Color("#35d07f")]:
		ped_l.append(Mk.glow(c, 2.4).duplicate())
	_signal(b, Vector3(-11.8, UP, ZEBRA.x - 0.55), -1.0)
	_signal(b, Vector3(-19.6, UP, ZEBRA.y + 0.55), 1.0)
	# 우체통 (1.24): 볼트로 박은 받침, 둥근 지붕, 보통 · 빠른 우편 투입구와 빗물 덮개, 아래 문의 틈과 자물쇠, 수거 시간 판
	var pb := at_node(b, Vector3(-10.35, UP, 1.4), -90.0)
	var red := Mk.mat(Color("#c8281f"), 0.35)
	var dred := Mk.mat(Color("#8a1a14"), 0.5)
	var slot := Mk.mat(Color("#141414"), 0.6)
	var bolt := Mk.mat(Color("#b9bec2"), 0.3, 0.8)
	var card := Mk.mat(Color("#f4f1e8"), 0.7)
	Mk.box(pb, Vector3(0.44, 0.08, 0.38), Vector3(0, 0.04, 0), dred)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		Mk.cyl(pb, 0.016, 0.02, Vector3(q.x * 0.18, 0.09, q.y * 0.15), bolt, Vector3.ZERO, -1.0, 8)
	Mk.soft(pb, Vector3(0.48, 0.94, 0.42), Vector3(0, 0.55, 0), red, 0.035)
	Mk.soft(pb, Vector3(0.53, 0.07, 0.47), Vector3(0, 1.045, 0), red, 0.03)
	Mk.soft(pb, Vector3(0.47, 0.07, 0.41), Vector3(0, 1.1, 0), red, 0.033)
	Mk.soft(pb, Vector3(0.38, 0.03, 0.32), Vector3(0, 1.14, 0), red, 0.015)
	for x: float in [-0.11, 0.11]:
		Mk.box(pb, Vector3(0.17, 0.026, 0.01), Vector3(x, 0.86, 0.212), slot)
		Mk.box(pb, Vector3(0.2, 0.022, 0.07), Vector3(x, 0.893, 0.236), dred, Vector3(-18, 0, 0))
		Mk.box(pb, Vector3(0.19, 0.055, 0.004), Vector3(x, 0.965, 0.212), card)
	for p: Array in [[Vector3(0.37, 0.006, 0.004), Vector3(0, 0.76, 0.212)], [Vector3(0.37, 0.006, 0.004), Vector3(0, 0.15, 0.212)], [Vector3(0.006, 0.61, 0.004), Vector3(-0.185, 0.455, 0.212)], [Vector3(0.006, 0.61, 0.004), Vector3(0.185, 0.455, 0.212)]]:
		Mk.box(pb, p[0], p[1], slot)
	Mk.cyl(pb, 0.022, 0.02, Vector3(0.13, 0.69, 0.214), bolt, Vector3(90, 0, 0), -1.0, 14)
	Mk.box(pb, Vector3(0.004, 0.016, 0.004), Vector3(0.13, 0.69, 0.225), slot)
	Mk.box(pb, Vector3(0.28, 0.17, 0.004), Vector3(0, 0.45, 0.212), card)
	# 벤치
	var wood := Mk.mat(Color("#9a6a3e"), 0.6)
	var steel := Mk.mat(Color("#2b2d31"), 0.5, 0.4)
	for z in [-0.6, 12.2]:
		var bn := at_node(b, Vector3(-10.42, UP, z), -90.0)
		for k in 4:
			Mk.box(bn, Vector3(1.5, 0.03, 0.09), Vector3(0, 0.43, -0.14 + k * 0.105), wood)
		for k in 3:
			Mk.box(bn, Vector3(1.5, 0.09, 0.025), Vector3(0, 0.56 + k * 0.12, -0.2 - k * 0.018), wood, Vector3(-9, 0, 0))
		for q: float in [-0.6, 0.6]:
			for g: Array in [[Vector3(0.04, 0.415, 0.04), Vector3(q, 0.2075, 0.16)], [Vector3(0.04, 0.86, 0.04), Vector3(q, 0.43, -0.245)], [Vector3(0.04, 0.03, 0.36), Vector3(q, 0.4, -0.04)]]:
				Mk.box(bn, g[0], g[1], steel)
	Mk.merge(b)
	fl._text(self, "골목길", Vector3(CORNER + 0.55, 2.4, 4.573), 150, Color("#f7f9fb"), Mk.font_b, 0.0007)
	fl._text(self, "12번길", Vector3(CORNER + 0.55, 2.28, 4.573), 90, Color("#f7f9fb"), Mk.font_b, 0.0007)
	fl._text(self, "동네 게시판", Vector3(-9.1, 1.688, 4.597), 78, Color("#5a3d22"), Mk.font_b, 0.0008)
	var pt := at_node(self, Vector3(-10.35, UP, 1.4), -90.0)
	for q: Array in [["보통 우편", -0.11], ["빠른 우편", 0.11]]:
		fl._text(pt, str(q[0]), Vector3(float(q[1]), 0.965, 0.2155), 40, Color("#b0201a"), Mk.font_b, 0.0008)
	fl._text(pt, "수거 시간", Vector3(0, 0.505, 0.2155), 40, Color("#2a2a2a"), Mk.font_b, 0.0008)
	fl._text(pt, "평일 11:00 · 16:00", Vector3(0, 0.455, 0.2155), 32, Color("#2a2a2a"), Mk.font_b, 0.0008)
	fl._text(pt, "토요일 11:00", Vector3(0, 0.415, 0.2155), 32, Color("#2a2a2a"), Mk.font_b, 0.0008)
	for q: float in [-1.0, 1.0]:
		fl._text(pt, "우편", Vector3(q * 0.243, 0.6, 0), 110, Color("#f7f2e8"), Mk.font_b, 0.0011, 90.0 * q)


func _street_lamp(b: Node3D, at: Vector3, s: float) -> void:
	var dk := Mk.mat(Color("#3a3f42"), 0.45, 0.5)
	var n := at_node(b, at)
	Mk.cyl(n, 0.05, 6.4, Vector3(0, 3.2, 0), dk, Vector3.ZERO, 0.075, 16)
	Mk.cyl(n, 0.1, 0.5, Vector3(0, 0.25, 0), dk, Vector3.ZERO, 0.13, 18)
	Mk.tube(n, [Vector3(0, 6.3, 0), Vector3(s * 0.12, 6.75, 0), Vector3(s * 0.45, 7.0, 0), Vector3(s * 1.0, 7.1, 0), Vector3(s * 1.5, 7.08, 0)], 0.035, dk)
	Mk.soft(n, Vector3(0.75, 0.08, 0.24), Vector3(s * 1.7, 7.06, 0), dk, 0.03)
	Mk.box(n, Vector3(0.6, 0.012, 0.18), Vector3(s * 1.72, 7.014, 0), night_glow(Color("#ffe2b4"), 4.0))
	var l := OmniLight3D.new()
	l.position = at + Vector3(s * 1.7, 6.2, 0)
	l.omni_range = 11.0
	l.omni_attenuation = 0.8
	l.light_energy = 2.2
	l.light_color = Color("#ffdcae")
	l.light_cull_mask = 2
	l.distance_fade_enabled = true
	l.distance_fade_begin = 26.0
	l.distance_fade_length = 8.0
	add_child(l)
	fl.night_lights.append([l, 2.2])


## 가로수: 은행나무. 겨울에는 가지만, 봄 · 여름에는 푸르고 가을에는 노랗다.
func _tree(b: Node3D, at: Vector3, sd: int, side := 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 97
	var mo := int(Time.get_date_dict_from_system().month)
	var bark := Mk.mat(Color("#5b5046"), 0.95)
	# 네모난 나무 자리: 화강석 테두리 안에 흙, 그 위에 둥근 쇠 덮개
	var pit := 0.72
	var gr := granite()
	Mk.box(b, Vector3(pit - 0.1, 0.006, pit - 0.1), at + Vector3(0, 0.001, 0), Mk.mat(Color("#3d342b"), 1.0))
	for q: float in [-1.0, 1.0]:
		Mk.box(b, Vector3(pit, 0.014, 0.05), at + Vector3(0, 0.003, q * (pit / 2.0 - 0.025)), gr)
		Mk.box(b, Vector3(0.05, 0.014, pit - 0.1), at + Vector3(q * (pit / 2.0 - 0.025), 0.003, 0), gr)
	rng.randf()
	var n := at_node(b, at)
	var iron := Mk.mat(Color("#3f4245"), 0.6, 0.4)
	for r in [0.13, 0.2, 0.27]:
		var ring: Array = []
		for k in 24:
			ring.append(Vector3(cos(TAU * k / 24.0) * r, 0.006, sin(TAU * k / 24.0) * r))
		Mk.tube(n, ring, 0.008, iron, true)
	for k in 8:
		var a0 := TAU * (k + 0.5) / 8.0
		Mk.box(n, Vector3(0.15, 0.008, 0.016), Vector3(cos(a0) * 0.2, 0.006, sin(a0) * 0.2), iron, Vector3(0, -rad_to_deg(a0), 0))
	Mk.cyl(n, 0.085, 2.7, Vector3(0, 1.35, 0), bark, Vector3.ZERO, 0.12, 12)
	Mk.tube(n, [Vector3(0, 2.6, 0), Vector3(0.05, 3.6, 0.03), Vector3(0, 5.0, 0.02)], 0.05, bark)
	var tips: Array = []
	for k in 9:
		var a := k * 2.4 + rng.randf_range(-0.3, 0.3)
		var ln := rng.randf_range(0.9, 1.5) * (1.0 - k * 0.055)
		var p0 := Vector3(0, 2.3 + k * 0.24, 0)
		var ca := cos(a) * (0.45 if cos(a) * side > 0.0 else 1.0)
		var p1 := p0 + Vector3(ca * ln * 0.55, ln * 0.5, sin(a) * ln * 0.55)
		var p2 := p0 + Vector3(ca * ln, ln * 1.15, sin(a) * ln)
		Mk.tube(n, [p0, p1, p2], 0.028, bark)
		tips.append(p2)
		for q in 4:
			var c := a + rng.randf_range(-1.1, 1.1)
			var t := p1.lerp(p2, 0.2 + q * 0.25)
			var e := t + Vector3(cos(c) * (0.2 if cos(c) * side > 0.0 else 0.5), rng.randf_range(0.3, 0.6), sin(c) * 0.5)
			Mk.tube(n, [t, e], 0.011, bark)
			tips.append(e)
	if mo in [12, 1, 2]:
		return
	var cols: Array = [Color("#7fae55"), Color("#8fbc62"), Color("#6f9f4a")] if mo in [3, 4, 5] else ([Color("#4f8a3f"), Color("#5c9849"), Color("#437a36")] if mo in [6, 7, 8] else [Color("#e2b22e"), Color("#edc24a"), Color("#d6a022")])
	for c: Color in cols:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 420:
			var o: Vector3 = tips[rng.randi() % tips.size()]
			o += Vector3(rng.randfn(0.0, 0.3), rng.randfn(0.0, 0.26), rng.randfn(0.0, 0.3))
			if o.x * side > 1.0:
				o.x = side
			var bs := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
			var sz := rng.randf_range(0.05, 0.085)
			for v: Vector3 in [Vector3(0, -1, 0), Vector3(1, 0.7, 0), Vector3(-1, 0.7, 0)]:
				st.set_normal((o - Vector3(0, 3.6, 0)).normalized())
				st.add_vertex(o + bs * v * sz)
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		Mk.part(n, st.commit(), Vector3.ZERO, m)


## 신호등 기둥. s: 차로 쪽 (-1이면 -x로 팔을 뻗는다)
func _signal(b: Node3D, at: Vector3, s: float) -> void:
	var dk := Mk.mat(Color("#8d9398"), 0.45, 0.5)
	var blk := Mk.mat(Color("#1b1d20"), 0.5)
	var n := at_node(b, at)
	Mk.cyl(n, 0.075, 5.7, Vector3(0, 2.85, 0), dk, Vector3.ZERO, 0.1, 16)
	Mk.cyl(n, 0.055, 4.6, Vector3(s * 2.3, 5.5, 0), dk, Vector3(0, 0, 90), -1.0, 14)
	# 차 신호: 가까운 차로는 +z에서 -z로 달려오니 +z를 보고, 건너편 차로는 -z를 본다
	var f := 1.0 if s < 0.0 else -1.0
	var h := at_node(n, Vector3(s * 2.12, 5.5, f * 0.14), 0.0 if f > 0.0 else 180.0)
	Mk.soft(h, Vector3(1.14, 0.4, 0.16), Vector3.ZERO, blk, 0.05)
	for k in 3:
		Mk.cyl(h, 0.13, 0.02, Vector3(-0.35 + k * 0.35, 0, 0.082), car_l[k], Vector3(90, 0, 0), -1.0, 28)
		Mk.part(h, Floors._visor_mesh(0.15, 0.14, 10.0, 170.0), Vector3(-0.35 + k * 0.35, 0, 0.08), _two(blk))
	# 걷는 사람 신호: 길 건너를 본다
	var g := at_node(n, Vector3(0, 2.75, 0), 90.0 * s)
	Mk.soft(g, Vector3(0.36, 0.74, 0.16), Vector3(0, 0, 0.17), blk, 0.04)
	for k in 2:
		var c := Vector3(0, 0.17 - k * 0.34, 0.252)
		var m: Material = ped_l[k]
		Mk.cyl(g, 0.032, 0.006, c + Vector3(0, 0.085, 0), m, Vector3(90, 0, 0), -1.0, 18)
		Mk.box(g, Vector3(0.066, 0.1, 0.006), c + Vector3(0, -0.005, 0), m)
		for q: float in [-1.0, 1.0]:
			Mk.box(g, Vector3(0.026, 0.09, 0.006), c + Vector3(q * (0.018 if k == 0 else 0.034), -0.095, 0), m, Vector3(0, 0, 0.0 if k == 0 else q * 24.0))
		Mk.part(g, Floors._visor_mesh(0.16, 0.12, 20.0, 160.0), c - Vector3(0, 0, 0.004), _two(blk))


static func _two(m: StandardMaterial3D) -> StandardMaterial3D:
	if not _mats.has("two"):
		var t := m.duplicate() as StandardMaterial3D
		t.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats["two"] = t
	return _mats["two"]


func _sky() -> void:
	# 하늘: 방향으로 칠하는 재질이라 벽을 어디에 세워도 이어져 보인다 (다른 층의 방은 이 바깥에 있다)
	# 1.24: 동쪽 벽은 x 18.8, 골목 끝 집 1층 가게 안(깊이 3.4)보다 뒤에 선다
	# 1.24.4: 동쪽 끝 작은 길이 터널로 이어지면서 x 24, 남북 z -27 · 41까지 물렸다 (x 9.3 서쪽은 그대로). 1.25.1: 길을 넓혀 x EBACK
	for q: Array in [[Vector3(0.1, 34, 176), Vector3(-27.0, 13, 7)], [Vector3(20, 34, 0.1), Vector3(-18.0, 13, Z0 - 4.0)], [Vector3(20, 34, 0.1), Vector3(-18.0, 13, Z1 + 4.0)], [Vector3(47, 0.1, 176), Vector3(-4.6, 26, 7)],
			[Vector3(19.4, 34, 0.1), Vector3(-0.4, 13, 14.2)], [Vector3(19.7, 20, 0.1), Vector3(-0.55, 16.8, 0.0)],
			[Vector3(0.1, 34, 68.0), Vector3(EBACK, 13, 7.0)], [Vector3(EBACK - 9.25, 34, 0.1), Vector3((EBACK + 9.25) / 2.0, 13, -27.0)], [Vector3(EBACK - 9.25, 34, 0.1), Vector3((EBACK + 9.25) / 2.0, 13, 41.0)],
			[Vector3(0.1, 30, 27.0), Vector3(9.3, 19, -13.5)], [Vector3(0.1, 30, 26.8), Vector3(9.3, 19, 27.6)],
			[Vector3(0.1, 20, 76), Vector3(-9.6, 21.6, -37.8)], [Vector3(0.1, 20, 74), Vector3(-9.6, 21.6, 51.0)]]:
		var sb := Mk.box(self, q[0], q[1], Mk.glow(fl._sky_col(), 0.35))
		sb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fl.skies.append(sb)


func _snow() -> void:
	var white := Mk.mat(Color("#e8edf4"), 0.9)
	for q: Array in [[Vector3(CORNER, UP, FAR_K + 0.02), Vector3(9.3, UP + 0.018, WALL)], [Vector3(KERB2, 0.001, TUN[0]), Vector3(KERB, 0.02, TUN[1])], [Vector3(KERB, 0.001, NEAR_K), Vector3(CORNER, 0.016, FAR_K)],
			[Vector3(KERB + 0.02, UP, Z0), Vector3(CORNER, UP + 0.018, NEAR_K - 0.02)], [Vector3(KERB + 0.02, UP, FAR_K + 0.02), Vector3(CORNER, UP + 0.018, Z1)], [Vector3(FRONT, UP, Z0), Vector3(KERB2 - 0.02, UP + 0.018, Z1)],
			[Vector3(9.3, UP, 0.0), Vector3(EK0 - 0.17, UP + 0.018, NEAR_K - 0.17)], [Vector3(9.3, UP, FAR_K + 0.17), Vector3(EK0 - 0.17, UP + 0.018, 12.0)], [Vector3(EK1 + 0.17, UP, 0.0), Vector3(EFRONT, UP + 0.018, 12.0)]]:
		fl.snow_cover.append(bx(self, q[0], q[1], white))


## 사람을 막는 것: 큰길 인도의 끝, 차도 쪽 턱, 모퉁이 집의 벽
func _blocks() -> void:
	var z0 := WALK.position.y
	var z1 := WALK.end.y
	fl._block(Vector3(0.3, 3.0, z1 - z0 + 1.2), Vector3(KERB + 0.05, 1.5, (z0 + z1) / 2.0))
	for z: float in [z0 - 0.35, z1 + 0.35]:
		fl._block(Vector3(2.6, 3.0, 0.3), Vector3(-11.1, 1.5, z))
	fl._block(Vector3(0.3, 3.0, 6.3), Vector3(CORNER + 0.15, 1.5, 1.4))
	fl._block(Vector3(0.3, 3.0, 2.6), Vector3(CORNER + 0.15, 1.5, WALL + 1.2))
	# 큰길 쪽 집들의 앞면: 들어갈 수 있는 가게의 문 자리만 빼고
	for c: Vector2 in [Vector2(z0 - 0.6, -1.75), Vector2(WALL + 2.5, z1 + 0.6)]:
		var za := c.x
		for g: Vector2 in _gaps:
			if g.x > c.x and g.y < c.y:
				_face(za, g.x)
				za = g.y
		_face(za, c.y)
	fl._block(Vector3(1.9, 3.0, 0.3), Vector3(-9.1, 1.5, 4.42))
	fl._block(Vector3(0.44, 1.2, 0.52), Vector3(-10.35, 0.6, 1.4))
	for z in [-0.6, 12.2]:
		fl._block(Vector3(0.5, 0.9, 1.5), Vector3(-10.4, 0.45, z))
	# 가로등 · 가로수 · 신호등 기둥
	for q: Vector2 in [Vector2(-11.72, -13.0), Vector2(-11.72, 3.2), Vector2(-11.72, 22.6), Vector2(-11.55, -7.0), Vector2(-11.55, 11.6), Vector2(-11.55, 27.0), Vector2(-11.8, ZEBRA.x - 0.55)]:
		if q.y > z0 - 0.5 and q.y < z1 + 0.5:
			fl._block(Vector3(0.26, 3.0, 0.26), Vector3(q.x, 1.5, q.y))
	for z in [6.25, 8.5]:
		fl._block(Vector3(0.12, 0.8, 0.12), Vector3(-10.35, 0.4, z))
	# 1.25.1: 넓어진 동쪽 길 건너편 집들의 앞면 (가게 유리 안으로 걸어 들어가지 않는다)
	fl._block(Vector3(0.3, 3.0, 12.0), Vector3(EFRONT + 0.15, 1.5, 6.0))


func _face(za: float, zb: float) -> void:
	if zb - za > 0.05:
		fl._block(Vector3(0.3, 3.0, zb - za), Vector3(CORNER + 0.15, 1.5, (za + zb) / 2.0))


## 날씨나 시간이 바뀐 뒤: 어두우면 켜지는 것들
func night(on: bool) -> void:
	for q: Array in _lamps:
		(q[0] as StandardMaterial3D).emission_energy_multiplier = float(q[1]) if on else float(q[1]) * 0.06
	if traffic != null:
		traffic.night(on)


## 큰길 인도의 끝이나 턱에 닿았을 때 알려 줄 말 ("" 없음)
static func edge_word(p: Vector3) -> String:
	if p.x > CORNER + 0.1 or p.x < -20.0:
		return ""
	if p.z < WALK.position.y + 0.12 or p.z > WALK.end.y - 0.12:
		return "여기부터는 다른 동네예요"
	if p.x < WALK.position.x + 0.25 and p.z > NEAR_K - 0.4 and p.z < FAR_K + 0.4:
		return "차가 다니는 길이에요. 인도로 걸어 주세요"
	return ""


# --- 실외기 ------------------------------------------------------------------------------------------

## 아파트 실외기. at: 몸통 가운데 (벽 쪽이 -z), 폭 82 · 높이 56 · 깊이 30 cm. back: 벽까지의 거리.
static func condenser(n: Node3D, at: Vector3, back: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 13 + 5
	var u := at_node(n, at)
	var body := Mk.mat([Color("#e4e1d8"), Color("#dddcd6"), Color("#d6d2c6")][sd % 3], 0.5)
	var lid := Mk.mat([Color("#d5d2c9"), Color("#cfcec8"), Color("#c6c2b6")][sd % 3], 0.5)
	var dk := Mk.mat(Color("#1b1d20"), 0.7)
	var blade := Mk.mat(Color("#3b3f44"), 0.45)
	var wire := Mk.mat(Color("#d9d7cf"), 0.45, 0.2)
	var steel := Mk.mat(Color("#8b9094"), 0.45, 0.6)
	var fx := -0.13
	# 몸통: 앞판은 바람 나오는 구멍을 두고 네 조각
	Mk.soft(u, Vector3(0.82, 0.56, 0.25), Vector3(0, 0, -0.025), body, 0.012)
	Mk.box(u, Vector3(0.82, 0.045, 0.05), Vector3(0, 0.2575, 0.125), body)
	Mk.box(u, Vector3(0.82, 0.045, 0.05), Vector3(0, -0.2575, 0.125), body)
	Mk.box(u, Vector3(0.055, 0.47, 0.05), Vector3(-0.3825, 0, 0.125), body)
	Mk.box(u, Vector3(0.3, 0.47, 0.05), Vector3(0.26, 0, 0.125), body)
	Mk.box(u, Vector3(0.465, 0.47, 0.004), Vector3(-0.1225, 0, 0.103), dk)
	# 날개 셋과 가운데
	var turn := rng.randf() * 120.0
	for k in 3:
		var h := at_node(u, Vector3(fx, 0, 0.125))
		h.rotation_degrees.z = turn + k * 120.0
		Mk.part(h, Goods.extrude(PackedVector2Array([Vector2(-0.035, 0.03), Vector2(0.045, 0.03), Vector2(0.105, 0.1), Vector2(0.1, 0.185), Vector2(0.03, 0.2), Vector2(-0.045, 0.16)]), 0.004), Vector3.ZERO, blade, Vector3(0, 14, 0))
	Mk.cyl(u, 0.038, 0.03, Vector3(fx, 0, 0.128), blade, Vector3(90, 0, 0), 0.045, 20)
	# 철망: 동그란 줄과 살, 가운데 판
	for r: float in [0.075, 0.115, 0.155, 0.195, 0.228]:
		var ring: Array = []
		for k in 26:
			ring.append(Vector3(fx + cos(TAU * k / 26.0) * r, sin(TAU * k / 26.0) * r, 0.157))
		Mk.tube(u, ring, 0.0026 if r < 0.22 else 0.005, wire, true)
	for k in 12:
		var a := k * TAU / 12.0
		Mk.box(u, Vector3(0.0045, 0.19, 0.0035), Vector3(fx + sin(a) * 0.135, cos(a) * 0.135, 0.155), wire, Vector3(0, 0, -rad_to_deg(a)))
	Mk.cyl(u, 0.045, 0.006, Vector3(fx, 0, 0.157), body, Vector3(90, 0, 0), -1.0, 22)
	# 오른쪽: 가로 홈, 이름표, 주의 딱지
	for k in 7:
		Mk.box(u, Vector3(0.2, 0.007, 0.003), Vector3(0.265, 0.17 - k * 0.022, 0.1505), dk)
	Mk.box(u, Vector3(0.1, 0.06, 0.002), Vector3(0.26, -0.06, 0.151), Mk.mat(Color("#f4f4f0"), 0.5))
	for k in 4:
		Mk.box(u, Vector3(0.07 - k * 0.008, 0.003, 0.001), Vector3(0.252, -0.043 - k * 0.011, 0.1525), Mk.mat(Color("#7d8288"), 0.7))
	Mk.box(u, Vector3(0.022, 0.034, 0.002), Vector3(0.345, -0.185, 0.151), Mk.mat(Color("#e8b923"), 0.6))
	# 뚜껑과 발
	Mk.soft(u, Vector3(0.85, 0.022, 0.32), Vector3(0, 0.289, 0), lid, 0.008)
	for q: float in [-0.28, 0.28]:
		Mk.box(u, Vector3(0.05, 0.03, 0.34), Vector3(q, -0.294, 0), steel)
		for z: float in [-0.13, 0.13]:
			Mk.cyl(u, 0.024, 0.024, Vector3(q, -0.32, z), dk, Vector3.ZERO, -1.0, 12)
	# 옆의 밸브 덮개, 감싼 배관 둘, 물 빼는 호스
	Mk.soft(u, Vector3(0.05, 0.2, 0.13), Vector3(0.43, -0.12, -0.02), lid, 0.012)
	var bz := -back
	var tape := Mk.mat(Color("#eceae2"), 0.75)
	Mk.tube(u, [Vector3(0.45, -0.1, 0.0), Vector3(0.5, -0.1, 0.0), Vector3(0.53, -0.06, -0.01), Vector3(0.535, 0.12, -0.02), Vector3(0.53, 0.2, bz * 0.55), Vector3(0.525, 0.22, bz)], 0.021, tape)
	Mk.tube(u, [Vector3(0.45, -0.16, 0.0), Vector3(0.52, -0.16, 0.0), Vector3(0.56, -0.12, -0.01), Vector3(0.565, 0.1, -0.03), Vector3(0.56, 0.17, bz * 0.55), Vector3(0.555, 0.18, bz)], 0.015, Mk.mat(Color("#2a2c2f"), 0.8))
	for k in 5:
		Mk.cyl(u, 0.0225, 0.012, Vector3(0.5345, -0.04 + k * 0.035, -0.014), Mk.mat(Color("#d2cfc4"), 0.8), Vector3.ZERO, -1.0, 14)
	Mk.tube(u, [Vector3(0.44, -0.2, 0.02), Vector3(0.46, -0.3, 0.02), Vector3(0.45, -0.5, bz * 0.7), Vector3(0.44, -0.72, bz + 0.01)], 0.0085, Mk.mat(Color("#b9c4c9"), 0.6))
	Mk.cyl(u, 0.035, 0.01, Vector3(0.54, 0.2, bz + 0.004), tape, Vector3(90, 0, 0), -1.0, 16)
	# 벽에 단 거치대: 바닥 틀, 버팀대, 앞과 옆을 두른 난간
	var fr := Mk.mat([Color("#e6e6e2"), Color("#6d7378"), Color("#b9bdc0")][int(sd / 3.0) % 3], 0.5, 0.35)
	var x0 := -0.5
	var x1 := 0.6
	var y0 := -0.345
	for z: float in [bz + 0.02, 0.22]:
		Mk.box(u, Vector3(x1 - x0, 0.03, 0.03), Vector3((x0 + x1) / 2.0, y0, z), fr)
	for x: float in [x0, -0.28, 0.28, x1]:
		Mk.box(u, Vector3(0.028, 0.028, 0.22 - bz), Vector3(x, y0, (0.22 + bz) / 2.0), fr)
	for x: float in [x0, x1]:
		var dz := 0.2 - bz
		Mk.box(u, Vector3(0.026, 0.026, Vector2(dz, 0.38).length()), Vector3(x, y0 - 0.19, (0.2 + bz) / 2.0), fr, Vector3(-rad_to_deg(atan2(0.38, dz)), 0, 0))
		Mk.box(u, Vector3(0.05, 0.5, 0.012), Vector3(x, y0 - 0.2, bz + 0.006), fr)
		for y: float in [y0 + 0.24, y0 + 0.48]:
			Mk.cyl(u, 0.009, dz + 0.02, Vector3(x, y, (0.22 + bz) / 2.0), fr, Vector3(90, 0, 0), -1.0, 8)
		Mk.box(u, Vector3(0.024, 0.5, 0.024), Vector3(x, y0 + 0.24, 0.22), fr)
	for y: float in [y0 + 0.24, y0 + 0.48]:
		Mk.cyl(u, 0.009, x1 - x0, Vector3((x0 + x1) / 2.0, y, 0.22), fr, Vector3(0, 0, 90), -1.0, 8)
	# 물 자국
	Mk.box(u, Vector3(0.05, 0.5, 0.0012), Vector3(0.44, -0.98, bz + 0.0012), Mk.mat(Color("#7d776c"), 0.95))
