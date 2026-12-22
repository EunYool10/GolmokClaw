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
## 걸어 다닐 수 있는 큰길 인도 (x, z)
const WALK := Rect2(-11.95, -1.4, 1.75, 14.8)
const ZEBRA := Vector2(17.0, 20.2)

static var _mats := {}

var fl: Floors
var traffic: Traffic
var car_l: Array = []  # 차 신호등 유리 [빨강, 노랑, 초록]
var ped_l: Array = []  # 걷는 사람 신호 [빨강, 초록]
var _lamps: Array = []  # 밤에 켜는 재질 [재질, 세기]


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
	var b := Node3D.new()
	add_child(b)
	_ground(b)
	_corners(b)
	Mk.merge(b)
	_rows()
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
			bx(b, Vector3(mx + s - 0.05, 0.001, z[0]), Vector3(mx + s + 0.05, 0.004, z[1]), yel)
	for q: Array in [[KERB - 0.45, Z0, NEAR_K - 0.4], [KERB - 0.45, FAR_K + 0.4, ZEBRA.x - 0.4], [KERB - 0.45, ZEBRA.y + 0.4, Z1], [KERB2 + 0.45, Z0, ZEBRA.x - 0.4], [KERB2 + 0.45, ZEBRA.y + 0.4, Z1]]:
		bx(b, Vector3(float(q[0]) - 0.05, 0.001, q[1]), Vector3(float(q[0]) + 0.05, 0.004, q[2]), wh)
	for k in 8:
		var x := KERB2 + 0.3 + (k + 0.25) * (KERB - KERB2 - 0.6) / 8.0
		bx(b, Vector3(x, 0.001, ZEBRA.x), Vector3(x + 0.45, 0.005, ZEBRA.y), wh)
	bx(b, Vector3(KERB2 + 0.3, 0.001, ZEBRA.x - 1.3), Vector3(mx - 0.25, 0.005, ZEBRA.x - 0.95), wh)
	bx(b, Vector3(mx + 0.25, 0.001, ZEBRA.y + 0.95), Vector3(KERB - 0.3, 0.005, ZEBRA.y + 1.3), wh)
	# 골목 어귀의 볼라드
	var post := Mk.mat(Color("#e6b21e"), 0.5)
	for z: float in [6.25, 8.5]:
		var c := Vector3(-10.35, 0, z)
		Mk.cyl(b, 0.055, 0.7, c + Vector3(0, 0.35, 0), post, Vector3.ZERO, -1.0, 18)
		for y in [0.42, 0.56]:
			Mk.cyl(b, 0.0565, 0.05, c + Vector3(0, y, 0), Mk.glow(Color("#f4f2e8"), 0.25), Vector3.ZERO, -1.0, 18)
		Mk.sph(b, 0.055, c + Vector3(0, 0.7, 0), post, Vector3(1, 0.5, 1), 18)
		Mk.cyl(b, 0.085, 0.02, c + Vector3(0, 0.01, 0), Mk.mat(Color("#3a3c40"), 0.6, 0.3), Vector3.ZERO, -1.0, 20)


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
	[8.0, 3, "tile", "flower", "꽃집 봄날", "#7d3f5a"], [8.6, 4, "brick", "food", "은하 식당", "#a8321f"], [8.2, 3, "render", "shut", "", ""], [8.4, 4, "tile", "book", "두루 문구", "#274a7a"]]
const ROW_N := [[8.6, 4, "tile", "drug", "맑은 안경", "#1f5f8a"], [8.0, 3, "brick", "shut", "", ""], [8.4, 4, "render", "food", "모퉁이 국수", "#8a3a1c"]]
const ROW_S := [[8.4, 4, "brick", "cafe", "새벽 빵집", "#8a5a24"], [8.2, 3, "tile", "shut", "", ""], [8.6, 4, "render", "flower", "들꽃 화원", "#4a6a3a"]]


func _rows() -> void:
	# 건너편: 카페가 골목에서 마주 보인다. +x를 보는 줄은 -z 쪽으로 자란다 (집의 오른쪽이 -z)
	_row(FRONT, 1.0, -28.6, ROW_FAR, 11)
	_row(CORNER, -1.0, 4.55 - 25.0, ROW_N, 41)
	_row(CORNER, -1.0, WALL, ROW_S, 71)
	# 먼 곳은 간단하게
	var far := Node3D.new()
	add_child(far)
	for e: Array in [[FRONT - 0.15, Z0, -28.6, 5], [FRONT - 0.15, 38.2, Z1, 6], [CORNER + 0.15, Z0, -20.45, 7], [CORNER + 0.15, WALL + 25.2, Z1, 8]]:
		var rng := RandomNumberGenerator.new()
		rng.seed = e[3]
		var z: float = e[1]
		while z < float(e[2]) - 0.1:
			var w := minf(rng.randf_range(8.0, 13.0), float(e[2]) - z)
			var h := rng.randf_range(11.0, 19.0)
			bx(far, Vector3(float(e[0]) - 0.15, 0, z + 0.02), Vector3(float(e[0]) + 0.15, h, z + w - 0.02), _far_wall(rng.randi() % 3))
			z += w
	Mk.merge(far)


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
		_house(at_node(self, Vector3(x, 0, z + w / 2.0), 90.0 * s), list[k], sd + k)
		z += w


## 집 하나: 앞이 +z, 가운데가 원점
func _house(n: Node3D, d: Array, sd: int) -> void:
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
		_shop(b, n, ox, ow, str(d[3]), str(d[4]), Color(str(d[5])), rng)
	Mk.merge(b)


## 불 켜진 가게: 유리 앞면, 얕은 안쪽, 간판
func _shop(b: Node3D, n: Node3D, ox: float, ow: float, kind: String, nm: String, col: Color, rng: RandomNumberGenerator) -> void:
	var fr := Mk.mat(Color("#26282b") if kind != "drug" else Color("#d9dde0"), 0.4, 0.4)
	var a := ox - ow / 2.0
	var e := ox + ow / 2.0
	var dp := 1.5
	var warm := kind != "drug"
	var wall := Mk.glow(Color(str({"cafe": "#c99a6a", "book": "#d8b88a", "drug": "#eef4f4", "flower": "#e6d3c4", "food": "#e8c08a"}[kind])), 0.42)
	bx(b, Vector3(a, 0.02, -dp), Vector3(e, 0.06, -0.05), Mk.mat(Color("#8a6a4a") if warm else Color("#c9cdd0"), 0.5))
	bx(b, Vector3(a, 0, -dp - 0.04), Vector3(e, 2.75, -dp), wall)
	bx(b, Vector3(a - 0.04, 0, -dp), Vector3(a, 2.75, -0.21), wall)
	bx(b, Vector3(e, 0, -dp), Vector3(e + 0.04, 2.75, -0.21), wall)
	bx(b, Vector3(a, 2.53, -dp), Vector3(e, 2.75, -0.05), Mk.mat(Color("#3a3734") if warm else Color("#e4e6e6"), 0.8))
	for k in 3:
		var x := a + (k + 0.5) * ow / 3.0
		if warm:
			Mk.cyl(b, 0.004, 0.45, Vector3(x, 2.3, -0.6), fr, Vector3.ZERO, -1.0, 6)
			Mk.cyl(b, 0.13, 0.12, Vector3(x, 2.02, -0.6), Mk.mat(Color("#2b2723"), 0.5), Vector3.ZERO, 0.03, 20)
			Mk.sph(b, 0.055, Vector3(x, 1.96, -0.6), Mk.glow(Color("#ffd9a0"), 3.0), Vector3.ONE, 12)
		else:
			bx(b, Vector3(x - 0.5, 2.51, -0.9), Vector3(x + 0.5, 2.53, -0.6), Mk.glow(Color("#f4fbff"), 2.2))
	# 안쪽: 벽 선반과 물건, 가게마다 다른 것
	var wood := Mk.mat(Color("#7a5232") if warm else Color("#dfe3e4"), 0.55)
	var hues: Array = {"book": ["#a8412f", "#2f5f7a", "#d9b45a", "#3f6f4f", "#e2dccb", "#5a4a7a"], "drug": ["#f4f6f6", "#7fc2a2", "#e06a5a", "#6fa8d8", "#f0d27a", "#f4f6f6"], "flower": ["#e58aa0", "#f3c95f", "#f4f0e6", "#b06ac0", "#e8604a", "#f0a8b8"],
		"cafe": ["#e8dcc8", "#8a5a34", "#2f2a26", "#c9a878", "#f1ece0", "#5a3a24"], "food": ["#c8323d", "#e2b84a", "#4f7f4a", "#f1ece0", "#8a5a34", "#c8323d"]}[kind]
	for r in 3:
		var y := 0.75 + r * 0.5
		if kind == "food" and r < 2:
			continue
		bx(b, Vector3(a + 0.2, y - 0.03, -dp), Vector3(e - 0.2, y, -dp + 0.26), wood)
		var x := a + 0.28
		while x < e - 0.36:
			var bw := rng.randf_range(0.03, 0.06) if kind == "book" else rng.randf_range(0.09, 0.2)
			var bh := rng.randf_range(0.2, 0.34) if kind != "cafe" else rng.randf_range(0.1, 0.24)
			if rng.randf() < 0.86:
				bx(b, Vector3(x, y, -dp + 0.05), Vector3(x + bw * 0.94, y + bh, -dp + 0.22), Mk.mat(Color(str(hues[rng.randi() % hues.size()])), 0.7))
			x += bw + (0.0 if kind == "book" else 0.04)
	match kind:
		"cafe":
			bx(b, Vector3(a + 0.3, 0.06, -1.05), Vector3(ox + 0.2, 1.02, -0.6), Mk.mat(Color("#5a3a24"), 0.5))
			bx(b, Vector3(a + 0.26, 1.02, -1.09), Vector3(ox + 0.24, 1.06, -0.56), Mk.mat(Color("#e9e4da"), 0.25))
			Mk.soft(b, Vector3(0.5, 0.36, 0.34), Vector3(a + 0.8, 1.24, -0.85), Mk.mat(Color("#c9cdd0"), 0.25, 0.8), 0.03)
			for k in 2:
				var t := Vector3(ox + 0.8 + k * 0.95, 0, -0.55)
				Mk.cyl(b, 0.28, 0.025, t + Vector3(0, 0.74, 0), Mk.mat(Color("#8a5a34"), 0.4), Vector3.ZERO, -1.0, 24)
				Mk.cyl(b, 0.02, 0.68, t + Vector3(0, 0.39, 0), fr, Vector3.ZERO, -1.0, 10)
				Mk.cyl(b, 0.03, 0.08, t + Vector3(0.06, 0.79, 0.02), Mk.mat(Color("#f4f1e8"), 0.3), Vector3.ZERO, 0.04, 14)
		"drug":
			bx(b, Vector3(ox - 0.9, 0.06, -0.95), Vector3(ox + 0.9, 1.0, -0.5), Mk.mat(Color("#f4f6f6"), 0.3))
			for q in [Vector3(0.36, 0.12, 0.05), Vector3(0.12, 0.36, 0.052)]:
				Mk.box(b, q, Vector3(e - 0.35, 2.02, 0.05), night_glow(Color("#3fd07a"), 1.8))
		"flower":
			for k in 7:
				var t := Vector3(a + 0.35 + k * 0.42, UP, 0.28 + (k % 2) * 0.14)
				Mk.cyl(b, 0.12, 0.26, t + Vector3(0, 0.13, 0), Mk.mat(Color("#8f9498"), 0.4, 0.5), Vector3.ZERO, 0.095, 18)
				for q in 9:
					var o := Vector3(cos(q * 2.4) * 0.09, 0.42 + (q % 3) * 0.05, sin(q * 2.4) * 0.09)
					Mk.sph(b, 0.045, t + o, Mk.mat(Color(str(hues[(k + (1 if q > 5 else 0)) % hues.size()])), 0.8), Vector3(1, 0.8, 1), 8)
					Mk.cyl(b, 0.006, 0.22, t + o * Vector3(0.7, 1, 0.7) - Vector3(0, 0.12, 0), Mk.mat(Color("#4f8a4a"), 0.8), Vector3.ZERO, -1.0, 5)
		"food":
			for k in 2:
				var t := Vector3(a + 1.1 + k * 1.9, 0, -0.7)
				Mk.box(b, Vector3(1.0, 0.04, 0.6), t + Vector3(0, 0.74, 0), Mk.mat(Color("#b98a54"), 0.4))
				Mk.cyl(b, 0.03, 0.66, t + Vector3(0, 0.39, 0), fr, Vector3.ZERO, -1.0, 10)
				for q: float in [-0.75, 0.75]:
					Mk.cyl(b, 0.15, 0.04, t + Vector3(q, 0.45, 0), Mk.mat(Color("#c8323d"), 0.5), Vector3.ZERO, -1.0, 20)
					Mk.cyl(b, 0.02, 0.37, t + Vector3(q, 0.245, 0), fr, Vector3.ZERO, -1.0, 8)
	# 앞: 창살, 유리, 손잡이
	for k in 5:
		var x := a + k * ow / 4.0
		bx(b, Vector3(maxf(a, x - 0.03), 0.02, -0.05), Vector3(minf(e, x + 0.03), 2.53, 0.0), fr)
	for y: Array in [[0.02, 0.14], [2.05, 2.1], [2.46, 2.56]]:
		bx(b, Vector3(a, y[0], -0.049), Vector3(e, y[1], -0.001), fr)
	bx(b, Vector3(a, 0.14, -0.028), Vector3(e, 2.46, -0.022), Mk.glass(Color(0.75, 0.85, 0.92, 0.1)))
	Mk.cyl(b, 0.012, 0.5, Vector3(a + ow * 0.75 - 0.1, 1.1, 0.03), Mk.mat(Color("#c9cdd0"), 0.3, 0.8), Vector3.ZERO, -1.0, 10)
	# 간판과 간판을 비추는 줄등
	bx(b, Vector3(a - 0.1, 2.58, 0.0), Vector3(e + 0.1, 3.08, 0.2), Mk.mat(col.darkened(0.35), 0.5))
	bx(b, Vector3(a - 0.05, 2.63, 0.2), Vector3(e + 0.05, 3.03, 0.212), Mk.mat(col, 0.55))
	var lb := fl._text(n, nm, Vector3(ox, 2.83, 0.218), 230, Color("#fbf6ea"), Mk.font_sign, 0.0013)
	lb.shaded = false
	bx(b, Vector3(a, 3.14, 0.3), Vector3(e, 3.17, 0.34), night_glow(Color("#ffe9c4"), 2.0))
	for k in 3:
		var x := a + 0.3 + k * (ow - 0.6) / 2.0
		bx(b, Vector3(x - 0.012, 3.08, 0.1), Vector3(x + 0.012, 3.14, 0.32), fr)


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
	for p: Array in [[-11.72, -7.0, 1], [-11.72, 11.6, 2], [-11.72, 27.0, 3], [-19.7, -10.0, 4], [-19.7, 4.4, 5], [-19.7, 24.0, 6]]:
		_tree(b, Vector3(p[0], UP, p[1]), p[2])
	# 신호등: 우리 쪽 인도와 건너편 인도, 차 신호는 팔을 뻗어 차로 위에
	for c in [Color("#ff3b2c"), Color("#ffb62e"), Color("#35d07f")]:
		car_l.append(Mk.glow(c, 2.6).duplicate())
	for c in [Color("#ff3b2c"), Color("#35d07f")]:
		ped_l.append(Mk.glow(c, 2.4).duplicate())
	_signal(b, Vector3(-11.8, UP, ZEBRA.x - 0.55), -1.0)
	_signal(b, Vector3(-19.6, UP, ZEBRA.y + 0.55), 1.0)
	# 우체통과 벤치
	var pb := at_node(b, Vector3(-10.35, UP, 1.4), -90.0)
	Mk.soft(pb, Vector3(0.46, 0.86, 0.36), Vector3(0, 0.68, 0), Mk.mat(Color("#c8281f"), 0.35), 0.05)
	Mk.box(pb, Vector3(0.36, 0.25, 0.28), Vector3(0, 0.125, 0), Mk.mat(Color("#8a1a14"), 0.5))
	Mk.box(pb, Vector3(0.28, 0.022, 0.01), Vector3(0, 0.95, 0.178), Mk.mat(Color("#1a1a1a"), 0.6))
	Mk.box(pb, Vector3(0.3, 0.16, 0.004), Vector3(0, 0.62, 0.1815), Mk.mat(Color("#f4f1e8"), 0.7))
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
	fl._text(self, "우편", Vector3(-10.35 - 0.186, UP + 0.62, 1.4), 90, Color("#c8281f"), Mk.font_b, 0.0011, -90.0)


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
func _tree(b: Node3D, at: Vector3, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 97
	var mo := int(Time.get_date_dict_from_system().month)
	var bark := Mk.mat(Color("#5b5046"), 0.95)
	# 네모난 흙 자리와 쇠 덮개
	Mk.box(b, Vector3(0.8, 0.012, 0.8), at, Mk.mat(Color("#3d342b"), 1.0))
	var n := at_node(b, at, rng.randf() * 360.0)
	for r in [0.2, 0.28, 0.36]:
		var ring: Array = []
		for k in 24:
			ring.append(Vector3(cos(TAU * k / 24.0) * r, 0.01, sin(TAU * k / 24.0) * r))
		Mk.tube(n, ring, 0.012, Mk.mat(Color("#4a4d50"), 0.6, 0.4), true)
	Mk.cyl(n, 0.085, 2.7, Vector3(0, 1.35, 0), bark, Vector3.ZERO, 0.12, 12)
	Mk.tube(n, [Vector3(0, 2.6, 0), Vector3(0.05, 3.6, 0.03), Vector3(0, 5.0, 0.02)], 0.05, bark)
	var tips: Array = []
	for k in 9:
		var a := k * 2.4 + rng.randf_range(-0.3, 0.3)
		var ln := rng.randf_range(0.9, 1.5) * (1.0 - k * 0.055)
		var p0 := Vector3(0, 2.3 + k * 0.24, 0)
		var p1 := p0 + Vector3(cos(a) * ln * 0.55, ln * 0.5, sin(a) * ln * 0.55)
		var p2 := p0 + Vector3(cos(a) * ln, ln * 1.15, sin(a) * ln)
		Mk.tube(n, [p0, p1, p2], 0.028, bark)
		tips.append(p2)
		for q in 4:
			var c := a + rng.randf_range(-1.1, 1.1)
			var t := p1.lerp(p2, 0.2 + q * 0.25)
			var e := t + Vector3(cos(c) * 0.5, rng.randf_range(0.3, 0.6), sin(c) * 0.5)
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
	for q: Array in [[Vector3(0.1, 34, 176), Vector3(-27.0, 13, 7)], [Vector3(20, 34, 0.1), Vector3(-18.0, 13, Z0 - 4.0)], [Vector3(20, 34, 0.1), Vector3(-18.0, 13, Z1 + 4.0)], [Vector3(45, 0.1, 176), Vector3(-5.6, 26, 7)],
			[Vector3(27, 34, 0.1), Vector3(3.4, 13, 14.2)], [Vector3(0.1, 34, 17.0), Vector3(15.3, 13, 6.0)], [Vector3(26, 20, 0.1), Vector3(2.6, 16.8, 0.0)], [Vector3(5.9, 8.8, 0.1), Vector3(12.35, 2.4, 0.0)],
			[Vector3(0.1, 20, 76), Vector3(-9.6, 21.6, -37.8)], [Vector3(0.1, 20, 74), Vector3(-9.6, 21.6, 51.0)]]:
		var sb := Mk.box(self, q[0], q[1], Mk.glow(fl._sky_col(), 0.35))
		sb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fl.skies.append(sb)


func _snow() -> void:
	var white := Mk.mat(Color("#e8edf4"), 0.9)
	for q: Array in [[Vector3(CORNER, UP, FAR_K + 0.02), Vector3(9.3, UP + 0.018, WALL)], [Vector3(KERB2, 0.001, Z0), Vector3(KERB, 0.02, Z1)], [Vector3(KERB, 0.001, NEAR_K), Vector3(CORNER, 0.016, FAR_K)],
			[Vector3(KERB + 0.02, UP, Z0), Vector3(CORNER, UP + 0.018, NEAR_K - 0.02)], [Vector3(KERB + 0.02, UP, FAR_K + 0.02), Vector3(CORNER, UP + 0.018, Z1)], [Vector3(FRONT, UP, Z0), Vector3(KERB2 - 0.02, UP + 0.018, Z1)]]:
		fl.snow_cover.append(bx(self, q[0], q[1], white))


## 사람을 막는 것: 큰길 인도의 끝, 차도 쪽 턱, 모퉁이 집의 벽
func _blocks() -> void:
	fl._block(Vector3(0.3, 3.0, 16.6), Vector3(KERB + 0.05, 1.5, 6.0))
	for z in [-1.75, 13.75]:
		fl._block(Vector3(2.6, 3.0, 0.3), Vector3(-11.1, 1.5, z))
	fl._block(Vector3(0.3, 3.0, 6.3), Vector3(CORNER + 0.15, 1.5, 1.4))
	fl._block(Vector3(0.3, 3.0, 2.6), Vector3(CORNER + 0.15, 1.5, WALL + 1.2))
	fl._block(Vector3(1.9, 3.0, 0.3), Vector3(-9.1, 1.5, 4.42))
	fl._block(Vector3(0.4, 1.2, 0.5), Vector3(-10.35, 0.6, 1.4))
	for z in [-0.6, 12.2]:
		fl._block(Vector3(0.5, 0.9, 1.5), Vector3(-10.4, 0.45, z))
	for z in [3.2, 11.6]:
		fl._block(Vector3(0.24, 3.0, 0.24), Vector3(-11.72, 1.5, z))
	for z in [6.25, 8.5]:
		fl._block(Vector3(0.12, 0.8, 0.12), Vector3(-10.35, 0.4, z))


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
