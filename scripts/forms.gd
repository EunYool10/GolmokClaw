class_name Forms
extends Node
## 벽에 붙이는 종이 양식. 한 번 그려 그림(밉맵 포함)으로 바꿔 두고 그리는 화면은 지운다.

const W := 1600
const H := 1131
const K := 1600.0 / 2339.0  # 원본 양식(2339 × 1654) 좌표를 이 크기로
const PINK := Color("#fbe9ef")
const GRID := Color("#8f8f8f")
const INK := Color("#1d1d1f")
const PEN := Color("#22325a")
const ITEMS := [
	"소화기 정위치 및 약재 충전 여부", "옥내 소화전 설비 이상 유무", "호스 및 노즐의 격납상태의 유무", "소화전 펌프 정상 작동 유무",
	"스프링클러 설비 이상 유무", "밸브류의 누수 및 개폐위치 확인", "소화용수 적정 수위 상태 확인", "연결송수관설비 유지 상태",
	"소방자동차의 접근 장애물의 유무", "스위치 정위치 확인", "표시등 점등확인", "감지기회로 단선 및 이상 여부", "감지기 이상 여부",
	"발신기 이상 여부", "수신반 정류회로 및 축전지 이상 여부", "비상방송 및 경보설비 이상 유무", "자동화재 속보설비 이상 유무",
]

var mat: StandardMaterial3D
var _vp: SubViewport
## A little glow of its own, for paper on a wall the room lights only from the side.
var lift := false

const MAP_W := 1600
const MAP_H := 1108
## The map's drawing area (pixels) and scale: world x, z → map, 46 px a metre, north (−z) up.
const MAP_R := Rect2(40, 140, 960, 920)
const MAP_PX := 44.0
const MAP_O := Vector2(604, 140 + 6.0 * 44.0)
const CAM_KIND := {"bullet": "고정형", "dome": "돔형", "turret": "터렛형", "pinhole": "핀홀형", "housing": "하우징"}


## 소방시설 일일점검표: 이번 달, 어제까지 펜으로 ○를 쳐 둔다.
static func fire_check(parent: Node) -> StandardMaterial3D:
	var f := Forms.new()
	parent.add_child(f)
	f._make(Vector2i(W, H), f._draw_fire)
	return f.mat


## 상황실 오른쪽 벽의 관할 구역 안내도 (1.12.1).
static func area_map(parent: Node) -> StandardMaterial3D:
	var f := Forms.new()
	parent.add_child(f)
	f._make(Vector2i(MAP_W, MAP_H), f._draw_map)
	f.lift = true
	return f.mat


func _make(sz: Vector2i, fn: Callable) -> void:
	Mk.load_fonts()
	_vp = SubViewport.new()
	_vp.size = sz
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	var cv := Control.new()
	cv.size = Vector2(sz)
	_vp.add_child(cv)
	cv.draw.connect(fn.bind(cv))
	mat = StandardMaterial3D.new()
	mat.albedo_texture = _vp.get_texture()
	mat.roughness = 0.95
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_bake.call_deferred()


func _bake() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	if img != null and not img.is_empty():
		img.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		if lift:
			mat.emission_enabled = true
			mat.emission_texture = mat.albedo_texture
			mat.emission = Color.WHITE
			mat.emission_energy_multiplier = 0.14
		_vp.queue_free()


static func _r(x0: float, y0: float, x1: float, y1: float) -> Rect2:
	return Rect2(x0 * K, y0 * K, (x1 - x0) * K, (y1 - y0) * K)


## 칸 가운데에 글자 (원본 좌표).
static func _cell(cv: Control, f: Font, x0: float, y0: float, x1: float, y1: float, t: String, px: int, c := INK, left := false) -> void:
	var r := _r(x0, y0, x1, y1)
	var y := r.position.y + r.size.y * 0.5 + px * 0.36
	if left:
		cv.draw_string(f, Vector2(r.position.x + 14 * K, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
	else:
		cv.draw_string(f, Vector2(r.position.x, y), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px, c)


func _draw_fire(cv: Control) -> void:
	var fr: Font = Mk.font_r if Mk.font_r != null else Mk.ui
	var fb: Font = Mk.font_b if Mk.font_b != null else fr
	var pen: Font = Mk.font_pen if Mk.font_pen != null else fr
	var d := Time.get_date_dict_from_system()
	cv.draw_rect(Rect2(0, 0, W, H), Color("#fdfcf8"))
	cv.draw_string(fb, Vector2(_r(0, 0, 0, 0).position.x + 650 * K, 262 * K), "소방시설  일일점검표", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, INK)
	# 결재 칸
	var ax := [1652.0, 1773.0, 1896.0, 2018.0, 2140.0]
	cv.draw_rect(_r(1652, 162, 2140, 317), Color.WHITE)
	for i in 4:
		cv.draw_line(Vector2(ax[i + 1] * K, 162 * K), Vector2(ax[i + 1] * K, 317 * K), GRID, 1.0)
	cv.draw_line(Vector2(1652 * K, 208 * K), Vector2(2140 * K, 208 * K), GRID, 1.0)
	cv.draw_rect(_r(1652, 162, 2140, 317), INK, false, 1.5)
	_cell(cv, fr, 1652, 162, 1773, 208, "담  당", 18)
	_cell(cv, fr, 1773, 162, 1896, 208, "검  토", 18)
	_cell(cv, fr, 1896, 162, 2018, 208, "확  인", 18)
	_cell(cv, pen, 1652, 208, 1773, 317, "Yool", 30, PEN)
	_cell(cv, pen, 1773, 208, 1896, 317, "J.W", 30, PEN)
	_cell(cv, pen, 1896, 208, 2018, 317, "Gu", 30, PEN)
	# 표
	var top := 368.0
	var mid := 430.0
	var head := 486.0
	var rh := (1428.0 - head) / ITEMS.size()
	var dx0 := 800.0
	var dw := (2140.0 - dx0) / 31.0
	for r in [[158, 382], [944, 1168], [1470, 1688]]:
		cv.draw_rect(_r(r[0], top, r[1], mid), PINK)
	cv.draw_rect(_r(158, mid, 2140, head), PINK)
	_cell(cv, fr, 158, top, 382, mid, "점검일", 19)
	_cell(cv, fr, 944, top, 1168, mid, "점검자", 19)
	_cell(cv, fr, 1470, top, 1688, mid, "상태", 19)
	_cell(cv, fr, 1688, top, 2140, mid, "양호(○),  정비요(△),  불량(×)", 18)
	_cell(cv, fr, 520, top, 570, mid, "20", 19)
	_cell(cv, pen, 568, top, 618, mid, "%02d" % (int(d.year) % 100), 26, PEN)
	_cell(cv, fr, 618, top, 660, mid, "년", 19)
	_cell(cv, pen, 660, top, 712, mid, str(d.month), 26, PEN)
	_cell(cv, fr, 712, top, 754, mid, "월", 19)
	_cell(cv, fr, 800, top, 842, mid, "일", 19)
	_cell(cv, pen, 1168, top, 1470, mid, "은율 / 지우 / 한나", 24, PEN)
	_cell(cv, fr, 158, mid, 310, head, "항목", 19)
	_cell(cv, fr, 310, mid, 800, head, "점검내용", 19)
	for i in 31:
		_cell(cv, fr, dx0 + i * dw, mid, dx0 + (i + 1) * dw, head, str(i + 1), 16)
	var groups := [[0, 9, ["소화설비·", "기구"]], [9, 17, ["자동", "화재경보", "설비"]]]
	for g in groups:
		var y0: float = head + int(g[0]) * rh
		var y1: float = head + int(g[1]) * rh
		var lines: Array = g[2]
		for k in lines.size():
			var cy := (y0 + y1) * 0.5 + (k - (lines.size() - 1) * 0.5) * 40.0
			_cell(cv, fr, 158, cy - 20, 310, cy + 20, str(lines[k]), 19)
	var days_in: int = [31, 29 if int(d.year) % 4 == 0 else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][int(d.month) - 1]
	for i in ITEMS.size():
		var y0 := head + i * rh
		_cell(cv, fr, 310, y0, 800, y0 + rh, ITEMS[i], 19, INK, true)
		for day in range(1, mini(int(d.day), days_in + 1)):
			var mark := "△" if (i == 2 and day == 3) or (i == 12 and day == 17) else "○"
			_cell(cv, pen, dx0 + (day - 1) * dw, y0, dx0 + day * dw, y0 + rh, mark, 22, PEN)
	# 선
	for i in ITEMS.size() + 1:
		var y := head + i * rh
		var x0 := 310.0 if i != 0 and i != 9 and i != ITEMS.size() else 158.0
		cv.draw_line(Vector2(x0 * K, y * K), Vector2(2140 * K, y * K), GRID, 1.0)
	cv.draw_line(Vector2(158 * K, mid * K), Vector2(2140 * K, mid * K), GRID, 1.0)
	for x in [382.0, 944.0, 1168.0, 1470.0, 1688.0]:
		cv.draw_line(Vector2(x * K, top * K), Vector2(x * K, mid * K), GRID, 1.0)
	cv.draw_line(Vector2(310 * K, mid * K), Vector2(310 * K, 1428 * K), GRID, 1.0)
	for i in 32:
		var x := dx0 + i * dw
		cv.draw_line(Vector2(x * K, mid * K), Vector2(x * K, 1428 * K), GRID, 1.0)
	cv.draw_rect(_r(158, top, 2140, 1428), INK, false, 2.0)
	cv.draw_string(fr, Vector2(0, 1540 * K), "- 1 -", HORIZONTAL_ALIGNMENT_CENTER, W, 18, INK)


# --- 관할 구역 안내도 ---------------------------------------------------------------------------

static func _mp(x: float, z: float) -> Vector2:
	return MAP_O + Vector2(x, z) * MAP_PX


static func _mr(x0: float, z0: float, x1: float, z1: float) -> Rect2:
	var a := _mp(x0, z0)
	return Rect2(a, _mp(x1, z1) - a)


## 골목 한 블록을 위에서 본 그림: 가게 건물과 이웃, 골목길과 보도, 골목에 있는 것들, 카메라 위치와
## 보는 방향(1층 · 골목 카메라), 오른쪽에 모든 카메라 표, 아래에 범례.
func _draw_map(cv: Control) -> void:
	var fr: Font = Mk.font_r if Mk.font_r != null else Mk.ui
	var fb: Font = Mk.font_b if Mk.font_b != null else fr
	var ink := Color("#1f2328")
	var muted := Color("#69707a")
	var paper := Color("#fbfaf5")
	var ground := Color("#eceee4")
	var bld := Color("#dcd6c6")
	var bld_l := Color("#a39a86")
	var walk := Color("#e4e2da")
	var road := Color("#ffffff")
	var cam_c := Color("#1d3f8f")
	var fire_c := Color("#c8323d")
	cv.draw_rect(Rect2(0, 0, MAP_W, MAP_H), paper)
	# title
	cv.draw_string(fb, Vector2(40, 92), "관할 구역 안내", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, ink)
	cv.draw_string(fb, Vector2(0, 66), "골목 뽑기방 통합 관제 상황실", HORIZONTAL_ALIGNMENT_RIGHT, MAP_W - 40, 26, ink)
	cv.draw_string(fr, Vector2(0, 100), "카메라 %d대 · 위쪽이 북쪽" % ControlRoom.CAMS.size(), HORIZONTAL_ALIGNMENT_RIGHT, MAP_W - 40, 22, muted)
	cv.draw_rect(Rect2(40, 116, MAP_W - 80, 4), ink)
	# the map: ground, the back lane, buildings, the sidewalk and the alley
	var R := MAP_R
	cv.draw_rect(R, ground)
	var x0 := (R.position.x - MAP_O.x) / MAP_PX
	var x1 := (R.end.x - MAP_O.x) / MAP_PX
	cv.draw_rect(_mr(x0, -5.6, x1, -4.75), walk)
	cv.draw_string(fr, _mp(-9.6, -5.0), "뒷길 (보행자 전용)", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, muted)
	cv.draw_rect(_mr(x0, 4.55, x1, 5.86), walk)
	cv.draw_rect(_mr(x0, Street.FAR_K, x1, Street.WALL), walk)
	cv.draw_rect(_mr(x0, Street.NEAR_K, x1, Street.FAR_K), road)
	# 1.23: the main road in the west with its pavement
	var zt := (R.position.y - MAP_O.y) / MAP_PX
	var zb := (R.end.y - MAP_O.y) / MAP_PX
	for q: Array in [[zt, Street.NEAR_K], [Street.FAR_K, zb]]:
		cv.draw_rect(_mr(Street.KERB, q[0], Street.CORNER, q[1]), walk)
		cv.draw_line(_mp(Street.KERB, q[0]), _mp(Street.KERB, q[1]), Color("#b9b8b0"), 2.0)
	cv.draw_rect(_mr(x0, zt, Street.KERB, zb), road)
	for z: float in [Street.NEAR_K, Street.FAR_K]:
		cv.draw_line(_mp(Street.KERB, z), _mp(x1, z), Color("#b9b8b0"), 2.0)
	cv.draw_line(_mp(0.5, 6.2), _mp(8.5, 6.2), Color("#cfcdc4"), 3.0)
	cv.draw_string(fb, _mp(4.0, 8.4), "골  목  길", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#a7a69f"))
	cv.draw_string(fr, _mp(-9.7, 7.5), "← 큰길", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, muted)
	cv.draw_string(fr, _mp(x1 - 3.0, 7.3), "주택가 방향 →", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, muted)
	cv.draw_string(fr, _mp(-12.1, 12.9), "큰길 인도", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, muted)
	var blocks := [
		[-10.0, -4.6, -8.3, 4.5, "주택", false], [-8.25, -4.6, -4.7, 4.5, "골목 세탁소", false],
		[5.0, -4.6, 8.95, 4.5, "골목 슈퍼", false], [9.0, -4.6, 11.0, 4.5, "주택", false],
		[-10.0, 11.4, -2.45, 14.4, "골목 문화회관", false], [-2.35, 11.4, 3.3, 14.4, "골목 철물", false], [3.4, 11.4, 9.3, 14.4, "빈 상가", false],
	]
	for b in blocks:
		var r := _mr(float(b[0]), float(b[1]), float(b[2]), float(b[3])).intersection(R)
		if r.size.x <= 2.0 or r.size.y <= 2.0:
			continue
		cv.draw_rect(r, bld)
		cv.draw_rect(r, bld_l, false, 2.0)
		cv.draw_string(fr, Vector2(r.position.x, r.get_center().y + 8), str(b[4]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, muted)
	# our building: the shop floor plan inside it
	var shop := _mr(-4.65, -4.6, 4.95, 4.5)
	cv.draw_rect(shop, Color("#f3dcae"))
	cv.draw_rect(shop, Color("#a8742a"), false, 4.0)
	var inner := Color("#c9a46a")
	cv.draw_line(_mp(-4.65, -1.2), _mp(4.95, -1.2), inner, 2.0)
	cv.draw_line(_mp(0.05, -4.6), _mp(0.05, -1.2), inner, 2.0)
	cv.draw_string(fr, _mp(-4.4, -2.8), "직원 통로 · 계단", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#8a6a3a"))
	cv.draw_string(fr, _mp(0.4, -2.8), "직원 방", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#8a6a3a"))
	for m in [Vector2(0, -0.52), Vector2(-1.15, -0.55), Vector2(2.15, -0.52), Vector2(3.85, -0.52)]:
		cv.draw_rect(Rect2(_mp(m.x - 0.36, m.y - 0.3), Vector2(0.72, 0.6) * MAP_PX), Color("#e5c48a"))
		cv.draw_rect(Rect2(_mp(m.x - 0.36, m.y - 0.3), Vector2(0.72, 0.6) * MAP_PX), inner, false, 1.5)
	cv.draw_string(fr, _mp(-1.5, 0.35), "뽑기 기계", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#8a6a3a"))
	cv.draw_string(fb, _mp(-3.3, 1.25), "골목 뽑기방", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#5a3d12"))
	cv.draw_string(fr, _mp(-3.3, 1.95), "1층 매장 · 2층 놀이방 · 3층 상황실 · 지하 창고", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#7a5a2a"))
	# you are here (3층 상황실)
	var here := _mp(2.6, 3.0)
	cv.draw_circle(here, 15, Color("#d23b2f"))
	cv.draw_circle(here, 6, Color.WHITE)
	cv.draw_string(fb, here + Vector2(-60, 40), "현 위치 (3층)", HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color("#b02a20"))
	# the entrance
	var door := _mp(1.9, 4.55)
	cv.draw_rect(Rect2(door - Vector2(0.45 * MAP_PX, 4), Vector2(0.9 * MAP_PX, 8)), Color("#2f7d3a"))
	cv.draw_colored_polygon(PackedVector2Array([door + Vector2(-10, 30), door + Vector2(10, 30), door + Vector2(0, 14)]), Color("#2f7d3a"))
	cv.draw_string(fr, door + Vector2(16, 34), "출입구", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#2f7d3a"))
	# things in the alley: speed bump, manhole, drain, mirror, the pole, rubbish point
	for k in 5:
		var c := _mp(-3.6, 6.2 + k * 0.56)
		cv.draw_rect(Rect2(c - Vector2(0.2, 0.14) * MAP_PX, Vector2(0.4, 0.28) * MAP_PX), Color("#e8b923") if k % 2 == 0 else Color("#3a3b3e"))
	cv.draw_string(fr, _mp(-3.3, 8.6), "과속 방지턱", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, muted)
	cv.draw_circle(_mp(2.6, 7.5), 0.34 * MAP_PX, Color("#8d8e90"))
	cv.draw_arc(_mp(2.6, 7.5), 0.34 * MAP_PX, 0, TAU, 28, Color("#5a5b5e"), 2.0)
	cv.draw_string(fr, _mp(3.05, 7.6), "맨홀", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, muted)
	cv.draw_rect(_mr(-2.5, 5.91, -1.9, 6.17), Color("#55565a"))
	cv.draw_string(fr, _mp(-2.45, 6.65), "빗물받이", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, muted)
	cv.draw_circle(_mp(-9.4, 9.4), 7, Color("#e8731c"))
	cv.draw_string(fr, _mp(-9.1, 9.55), "반사경", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, muted)
	for q: Array in [[Poles.A, "전봇대", 0.25], [Poles.B, "전봇대", 0.25], [Vector3(0.0, 0, 5.6), "가로등", 0.2]]:
		cv.draw_circle(_mp(q[0].x, q[0].z), 8, Color("#2c2f36"))
		cv.draw_string(fr, _mp(q[0].x + float(q[2]), q[0].z + 0.12), str(q[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, muted)
	cv.draw_rect(_mr(-7.6, 4.8, -5.9, 5.7), Color("#efe39a"))
	cv.draw_string(fr, _mp(-7.7, 6.35), "쓰레기 배출", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, muted)
	# 1.13: the 포장마차 across the alley, the drinks machine by the door
	var cart := _mr(-0.85, 9.85, 1.65, 11.05)
	cv.draw_rect(cart, Color("#f2b48a"))
	cv.draw_rect(cart, Color("#c4521f"), false, 2.0)
	cv.draw_string(fb, Vector2(cart.position.x, cart.get_center().y + 7), "포장마차", HORIZONTAL_ALIGNMENT_CENTER, cart.size.x, 18, Color("#8a3410"))
	var vend := _mr(-1.4, 4.62, -0.5, 5.34)
	cv.draw_rect(vend, Color("#8fb3e0"))
	cv.draw_rect(vend, Color("#2f62a3"), false, 2.0)
	cv.draw_string(fr, _mp(-1.75, 5.8), "자판기", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, muted)
	# hydrant cabinet of the 1st floor
	var hp := _mp(float(FireSys.CABINETS[0][0].x), float(FireSys.CABINETS[0][0].z) - 0.3)
	cv.draw_rect(Rect2(hp - Vector2(11, 11), Vector2(22, 22)), fire_c)
	cv.draw_string(fb, hp + Vector2(-11, 8), "소", HORIZONTAL_ALIGNMENT_CENTER, 22, 16, Color.WHITE)
	# cameras on this block: where they are; for the ones outside, which way they look
	var on_map: Array = []
	for i in ControlRoom.CAMS.size():
		var cm: Array = ControlRoom.CAMS[i]
		var p: Vector3 = cm[2]
		if absf(p.x) > 20.0:
			continue
		on_map.append(i)
		if p.z < 4.5:
			continue
		var t: Vector3 = cm[4]
		var a := _mp(p.x, p.z)
		var dir := Vector2(t.x - p.x, t.z - p.z)
		var ln := clampf(dir.length(), 2.0, 6.0) * MAP_PX
		var ang := dir.angle()
		var half := deg_to_rad(26.0)
		var pts := PackedVector2Array([a])
		for k in 9:
			var aa := ang - half + half * 2.0 * k / 8.0
			pts.append(a + Vector2(cos(aa), sin(aa)) * ln)
		cv.draw_colored_polygon(pts, Color(0.16, 0.38, 0.86, 0.16))
		cv.draw_polyline(PackedVector2Array([pts[1], a, pts[pts.size() - 1]]), Color(0.16, 0.38, 0.86, 0.5), 2.0)
	# the number sits a little toward where the camera looks, so two cameras on one pole both show
	for i in on_map:
		var p: Vector3 = ControlRoom.CAMS[i][2]
		var t: Vector3 = ControlRoom.CAMS[i][4]
		var a := _mp(p.x, p.z) + Vector2(t.x - p.x, t.z - p.z).normalized() * 18.0
		cv.draw_circle(a, 13, cam_c)
		cv.draw_arc(a, 13, 0, TAU, 24, Color.WHITE, 2.0)
		cv.draw_string(fb, a + Vector2(-15, 6), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 30, 15, Color.WHITE)
	# compass and scale
	var nc := Vector2(R.end.x - 52, R.position.y + 58)
	cv.draw_circle(nc, 30, Color(1, 1, 1, 0.85))
	cv.draw_arc(nc, 30, 0, TAU, 32, ink, 2.0)
	cv.draw_colored_polygon(PackedVector2Array([nc + Vector2(0, -24), nc + Vector2(9, 4), nc + Vector2(0, -2), nc + Vector2(-9, 4)]), ink)
	cv.draw_string(fb, nc + Vector2(-15, 26), "북", HORIZONTAL_ALIGNMENT_CENTER, 30, 16, ink)
	var sb := Vector2(R.position.x + 24, R.end.y - 30)
	cv.draw_rect(Rect2(sb, Vector2(5.0 * MAP_PX, 8)), Color.WHITE)
	cv.draw_rect(Rect2(sb, Vector2(2.5 * MAP_PX, 8)), ink)
	cv.draw_rect(Rect2(sb, Vector2(5.0 * MAP_PX, 8)), ink, false, 2.0)
	cv.draw_string(fr, sb + Vector2(-4, -8), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	cv.draw_string(fr, sb + Vector2(5.0 * MAP_PX - 18, -8), "5 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	cv.draw_rect(R, ink, false, 3.0)
	# the right column: every camera, then the legend
	var cx := 1040.0
	var cw := float(MAP_W) - 40.0 - cx
	cv.draw_string(fb, Vector2(cx, 168), "카메라 설치 현황", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
	cv.draw_rect(Rect2(cx, 182, cw, 3), ink)
	# 1.24.4: 카메라가 많으면 두 줄 (종류는 뺀다). 1.26.0: 48대라 줄 높이를 줄여 범례가 종이 안에 남게
	var two := ControlRoom.CAMS.size() > 20
	var per := ceili(ControlRoom.CAMS.size() / 2.0) if two else ControlRoom.CAMS.size()
	var rh := minf(35.0, 690.0 / float(per))
	var cwc := cw / (2.0 if two else 1.0)
	for i in ControlRoom.CAMS.size():
		var cm: Array = ControlRoom.CAMS[i]
		var y := 186.0 + (i % per) * rh
		var cx2 := cx + int(i / per) * cwc
		if (i % per) % 2 == 1:
			cv.draw_rect(Rect2(cx2, y, cwc - (6.0 if two else 0.0), rh), Color("#f1efe6"))
		var cc := Vector2(cx2 + 22, y + rh * 0.5)
		cv.draw_circle(cc, minf(14.0, rh * 0.44), cam_c if on_map.has(i) else Color("#7c8592"))
		cv.draw_string(fb, cc + Vector2(-15, 5), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 30, 15 if rh > 30.0 else 13, Color.WHITE)
		cv.draw_string(fr, Vector2(cx2 + 48, y + rh * 0.68), str(cm[0]), HORIZONTAL_ALIGNMENT_LEFT, cwc - 56.0, 19 if two else 21, ink)
		if two:
			continue
		var kind := str(CAM_KIND.get(str(cm[1]), "고정형"))
		if float(cm[5]) > 0.0:
			kind += " · 회전"
		cv.draw_string(fr, Vector2(cx, y + rh * 0.68), kind, HORIZONTAL_ALIGNMENT_RIGHT, cw - 10, 18, muted)
	var ly := 186.0 + per * rh
	cv.draw_line(Vector2(cx, ly), Vector2(cx + cw, ly), ink, 2.0)
	cv.draw_string(fr, Vector2(cx, ly + 26), "회색 번호는 다른 층 카메라예요", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, muted)
	var lg := ly + 50.0
	cv.draw_string(fb, Vector2(cx, lg + 6), "범례", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	var items := [["cam", "카메라 (번호)"], ["view", "카메라가 보는 쪽"], ["fire", "옥내 소화전"], ["door", "출입구"], ["here", "현 위치"]]
	for k in items.size():
		var col := k % 2
		var row := k / 2
		var p := Vector2(cx + 14 + col * 250, lg + 34 + row * 34)
		match str(items[k][0]):
			"cam":
				cv.draw_circle(p, 11, cam_c)
			"view":
				cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 0), p + Vector2(12, -10), p + Vector2(12, 10)]), Color(0.16, 0.38, 0.86, 0.35))
			"fire":
				cv.draw_rect(Rect2(p - Vector2(10, 10), Vector2(20, 20)), fire_c)
			"door":
				cv.draw_rect(Rect2(p - Vector2(12, 4), Vector2(24, 8)), Color("#2f7d3a"))
			"here":
				cv.draw_circle(p, 11, Color("#d23b2f"))
				cv.draw_circle(p, 4, Color.WHITE)
		cv.draw_string(fr, p + Vector2(22, 7), str(items[k][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	cv.draw_string(fr, Vector2(40, MAP_H - 16), "이상이 보이면 현장 확인 후 근무 일지에 적고, 위급하면 112 · 119에 먼저 신고하세요.", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, muted)
