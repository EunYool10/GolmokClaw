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


## 소방시설 일일점검표: 이번 달, 어제까지 펜으로 ○를 쳐 둔다.
static func fire_check(parent: Node) -> StandardMaterial3D:
	var f := Forms.new()
	parent.add_child(f)
	f._make()
	return f.mat


func _make() -> void:
	Mk.load_fonts()
	_vp = SubViewport.new()
	_vp.size = Vector2i(W, H)
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	var cv := Control.new()
	cv.size = Vector2(W, H)
	_vp.add_child(cv)
	cv.draw.connect(_draw_fire.bind(cv))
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
	_cell(cv, pen, 1652, 208, 1773, 317, "은율", 32, PEN)
	_cell(cv, pen, 1773, 208, 1896, 317, "확인", 26, PEN)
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
	_cell(cv, pen, 1168, top, 1470, mid, "관리인", 28, PEN)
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
