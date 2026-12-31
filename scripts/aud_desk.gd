extends Node
## 1.26.4: 골목 문화회관 안내 데스크의 컴퓨터 두 대. 받침대에 선 실제 모니터 (얇은 테, 아래 턱의 전원 불, 뒤 덮개 · 목 ·
## 발판)이고, 화면은 실제 컴퓨터처럼 바탕 화면 위에 프로그램 창, 아래 작업 표시줄과 시계, 마우스 화살표가 있다.
## 왼쪽: 예매 관리 (오늘 공연 · 입장한 손님 · 발권 기록) → 공연 일정 (한 주) → 분실물 접수
## 오른쪽: 좌석 현황 (손님이 실제로 앉은 자리, 무대 화면 작은 창) → 공연장 상태 (공연 중 등 · 막 · 조명 · 음악 · 오토 모드)
## 화면을 누르면 다음 프로그램으로 바뀐다 (fx:idesk:mon:0 · 1). 데스크 가까이 있을 때만 1초에 두 번 다시 그린다.

const Show := preload("res://scripts/aud_show.gd")
const O := Vector3(160.0, 0.0, 0.0)
const PROGS := [["예매 관리", "공연 일정", "분실물 접수"], ["좌석 현황", "공연장 상태"]]
const ACC := Color("#2f6fd0")
const INK := Color("#1f2328")
const SUB := Color("#5f6873")
const LINE := Color("#e3e6ea")
## 분실물 (안내 데스크 보관함): [맡은 때, 물건, 찾은 곳, 상태]
const LOST := [["10:12", "검은 우산", "대강당 1층 다 구역 7열", "보관 중"], ["11:40", "어린이 장갑 한 짝 (노란색)", "소강당 앞 복도", "보관 중"],
	["13:05", "교통 카드", "로비 의자", "주인이 찾아감"], ["15:22", "목도리 (회색 줄무늬)", "대강당 2층 사 구역", "보관 중"],
	["16:48", "물병", "로비 계단", "보관 중"], ["18:30", "안경집", "대강당 1층 가 구역 3열", "주인에게 연락함"]]

var a
var fl: Floors
var mats: Array = []
var prog := [0, 0]
var desk_at := Vector3.ZERO
var _t := 0.0
var _redraw_t := 0.0
var _log: Array = []      # [시각, 글]
var _last_n := [-1, -1]
var _cur := Vector2(560, 300)
var _cur_to := Vector2(560, 300)
var task_lamp: OmniLight3D
const PROP_NAMES := ["예매 안내", "손 소독제", "사탕", "카드 단말기", "표 인쇄기", "바코드 읽개",
	"작업등", "분실물 서류", "키보드", "안내 책자", "내선 전화", "컵"]


func _ready() -> void:
	mats = [a._page(Vector2i(960, 540), _draw.bind(0)), a._page(Vector2i(960, 540), _draw.bind(1))]
	fl.fx["idesk"] = self


## 모니터 하나 (앞 = +z, 직원 쪽). p는 데스크 노드, at은 발판 가운데
func monitor(p: Node3D, at: Vector3, yaw: float, k: int) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	p.add_child(n)
	var blk := Mk.mat(Color("#131416"), 0.3, 0.25)
	var body := Mk.mat(Color("#2a2c30"), 0.45, 0.35)
	# 발판 (둥근 네모, 위에 얕은 홈), 세운 목 (뒤로 6°), 목 위 돌쩌귀
	Mk.soft(n, Vector3(0.25, 0.014, 0.17), Vector3(0, 0.007, -0.02), body, 0.006)
	Mk.box(n, Vector3(0.12, 0.002, 0.06), Vector3(0, 0.0145, -0.04), Mk.mat(Color("#232528"), 0.5))
	Mk.soft(n, Vector3(0.055, 0.27, 0.022), Vector3(0, 0.145, -0.07), body, 0.008, Vector3(-6, 0, 0))
	var hd := Node3D.new()
	hd.position = Vector3(0, 0.29, -0.03)
	hd.rotation_degrees.x = -4.0
	n.add_child(hd)
	Mk.box(hd, Vector3(0.11, 0.09, 0.035), Vector3(0, -0.01, -0.035), body)
	# 몸: 얇은 검은 테 (아래 턱만 조금 두껍다), 뒤 덮개 (가운데가 불룩)
	Mk.soft(hd, Vector3(0.562, 0.335, 0.014), Vector3(0, 0.0, 0.0), blk, 0.003)
	Mk.soft(hd, Vector3(0.46, 0.25, 0.026), Vector3(0, 0.005, -0.018), body, 0.03)
	Mk.box(hd, Vector3(0.562, 0.016, 0.013), Vector3(0, -0.16, 0.0005), Mk.mat(Color("#1c1d20"), 0.4, 0.3))
	var q := QuadMesh.new()
	q.size = Vector2(0.548, 0.3083)
	Mk.part(hd, q, Vector3(0, 0.0075, 0.0072), mats[k])
	# 화면 앞 유리의 아주 옅은 반사
	Mk.part(hd, q, Vector3(0, 0.0075, 0.0078), Mk.glass(Color(1, 1, 1, 0.035)))
	Mk.sph(hd, 0.0022, Vector3(0.262, -0.16, 0.0075), Mk.glow(Color("#f4f6f8"), 1.6), Vector3.ONE, 6)
	# 뒤로 빠지는 선 둘
	Mk.tube(n, [Vector3(0.02, 0.24, -0.06), Vector3(0.03, 0.12, -0.09), Vector3(0.04, 0.004, -0.13), Vector3(0.1, 0.004, -0.2)], 0.0035, blk)
	Mk.tube(n, [Vector3(-0.02, 0.24, -0.06), Vector3(-0.025, 0.12, -0.09), Vector3(-0.03, 0.004, -0.13), Vector3(-0.08, 0.004, -0.2)], 0.0035, blk)
	var w := Mk.world_of(hd)
	fl._usable("fx:idesk:mon:%d" % k, Vector3(0.56, 0.34, 0.08), w.origin, rad_to_deg(w.basis.get_euler().y))


func fx_prompt(id: String) -> String:
	if id.begins_with("fx:idesk:prop:"):
		var p := int(id.get_slice(":", 3))
		return str(PROP_NAMES[p]) + " 사용" if p >= 0 and p < PROP_NAMES.size() else ""
	var k := int(id.get_slice(":", 3))
	return "안내 데스크 컴퓨터 쓰기 · %s" % str(PROGS[k][prog[k]])


func fx_use(id: String) -> String:
	if id.begins_with("fx:idesk:prop:"):
		var p := int(id.get_slice(":", 3))
		match p:
			1: return "손 소독제를 사용했어요"
			2: return "사탕을 하나 집었어요"
			4:
				ui_page = 0
				ui_row = 0
				ui_action(0)
				return "표 인쇄 · " + ui_note
			6:
				if task_lamp != null:
					task_lamp.visible = not task_lamp.visible
					return "작업등 " + ("켜짐" if task_lamp.visible else "꺼짐")
			11: return "컵을 들었다 놓았어요"
		return ""
	var k := int(id.get_slice(":", 3))
	var ps: Array = PROGS[k]
	prog[k] = (prog[k] + 1) % ps.size()
	_cur_to = Vector2(80, 70 + prog[k] * 44)
	_redraw()
	Sfx.play("click", -6.0)
	return "화면: " + str(ps[prog[k]])


func _process(dt: float) -> void:
	if not a.visible:
		return
	_t += dt
	_track()
	var pl := fl.get_parent().get("player") as Node3D
	if pl == null or pl.global_position.distance_to(O + desk_at) > 7.0:
		return
	# 모니터에도 고른 업무 화면이 나온다
	if ui_page < 3:
		prog[0] = ui_page
	else:
		prog[1] = ui_page - 3
	_cur = _cur.lerp(_cur_to, 1.0 - exp(-3.0 * dt))
	if _cur.distance_to(_cur_to) < 4.0 and randf() < dt * 0.4:
		_cur_to = Vector2(randf_range(200, 900), randf_range(80, 470))
	_redraw_t -= dt
	if _redraw_t <= 0.0:
		_redraw_t = 0.5
		_redraw()


func _redraw() -> void:
	for m: StandardMaterial3D in mats:
		(m.get_meta("cv") as Control).queue_redraw()
		(m.get_meta("vp") as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## 손님이 늘면 발권 기록에 한 줄 (데스크에서 표를 내준 것처럼)
func _track() -> void:
	if a.shows == null:
		return
	var H: Array = a.shows.get("H")
	for h in 2:
		var n := int(H[h].n)
		if _last_n[h] >= 0 and n > _last_n[h]:
			var tm := Time.get_time_dict_from_system()
			var s: Dictionary = H[h].show
			var sect: String = ["가", "나", "다", "라", "마", "바", "사"][randi() % 7] if h == 0 else ["A", "B", "C"][randi() % 3]
			_log.push_front(["%02d:%02d:%02d" % [tm.hour, tm.minute, tm.second], "%s %s · %s 구역 %d매 발권" % [Show.HALL_NAME[h], Show.title_of(s) if not s.is_empty() else "", sect, n - _last_n[h]]])
			if _log.size() > 7:
				_log.resize(7)
		_last_n[h] = n


# --- 그리기 -----------------------------------------------------------------------------------------

func _tx(cv: Control, at: Vector2, s: String, px: int, c: Color, al := 0, bold := false) -> void:
	var f: Font = Mk.font_b if bold or Mk.font_r == null else Mk.font_r
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	cv.draw_string(f, Vector2(at.x - (w / 2.0 if al == 1 else (w if al == 2 else 0.0)), at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func _rr(cv: Control, r: Rect2, c: Color, rad := 6.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(rad))
	cv.draw_style_box(sb, r)


func _draw(cv: Control, k: int) -> void:
	var W := cv.size.x
	var Hh := cv.size.y
	# 바탕 화면 (짙은 파랑에서 청록으로)
	var top := Color("#123a5c")
	var bot := Color("#1f6f73")
	for i in 18:
		cv.draw_rect(Rect2(0, Hh * i / 18.0, W, Hh / 18.0 + 1.0), top.lerp(bot, i / 17.0))
	# 작업 표시줄
	var tb := Rect2(0, Hh - 40, W, 40)
	cv.draw_rect(tb, Color(0.08, 0.09, 0.11, 0.94))
	cv.draw_circle(Vector2(26, Hh - 20), 12.0, Color("#e8c37a"))
	_tx(cv, Vector2(26, Hh - 14), "골", 13, Color("#3a2a10"), 1, true)
	var apps: Array = PROGS[k]
	for i in apps.size():
		var ar := Rect2(54 + i * 150, Hh - 34, 142, 28)
		_rr(cv, ar, Color(1, 1, 1, 0.16) if i == prog[k] else Color(1, 1, 1, 0.05), 5.0)
		if i == prog[k]:
			cv.draw_rect(Rect2(ar.position.x + 40, ar.end.y - 2, ar.size.x - 80, 2), Color("#7fb6ff"))
		cv.draw_rect(Rect2(ar.position.x + 8, ar.position.y + 7, 14, 14), [ACC, Color("#2f9e55"), Color("#c8853d")][i % 3])
		_tx(cv, Vector2(ar.position.x + 30, ar.position.y + 19), str(apps[i]), 13, Color("#e9edf2"))
	var tm := Time.get_datetime_dict_from_system()
	_tx(cv, Vector2(W - 16, Hh - 23), "%02d:%02d" % [tm.hour, tm.minute], 14, Color("#f2f4f6"), 2, true)
	_tx(cv, Vector2(W - 16, Hh - 7), "%d. %d. %d." % [tm.year, tm.month, tm.day], 11, Color("#c4cbd3"), 2)
	# 소리 · 연결 표시
	cv.draw_arc(Vector2(W - 112, Hh - 18), 7.0, -PI * 0.75, -PI * 0.25, 8, Color("#e9edf2"), 1.6)
	cv.draw_arc(Vector2(W - 112, Hh - 18), 12.0, -PI * 0.75, -PI * 0.25, 10, Color("#e9edf2"), 1.6)
	cv.draw_colored_polygon(PackedVector2Array([Vector2(W - 142, Hh - 22), Vector2(W - 138, Hh - 22), Vector2(W - 133, Hh - 27), Vector2(W - 133, Hh - 9), Vector2(W - 138, Hh - 14), Vector2(W - 142, Hh - 14)]), Color("#e9edf2"))
	# 창 (그림자, 제목 줄, 내용)
	var wr := Rect2(18, 14, W - 36, Hh - 40 - 26)
	_rr(cv, Rect2(wr.position + Vector2(0, 5), wr.size), Color(0, 0, 0, 0.35), 8.0)
	_rr(cv, wr, Color("#ffffff"), 8.0)
	cv.draw_rect(Rect2(wr.position.x, wr.position.y + 8, wr.size.x, 26), Color("#f3f4f6"))
	_rr(cv, Rect2(wr.position, Vector2(wr.size.x, 16)), Color("#f3f4f6"), 8.0)
	cv.draw_rect(Rect2(wr.position.x, wr.position.y + 34, wr.size.x, 1), LINE)
	cv.draw_rect(Rect2(wr.position.x + 12, wr.position.y + 10, 14, 14), [ACC, Color("#2f9e55")][k])
	_tx(cv, Vector2(wr.position.x + 34, wr.position.y + 23), "골목 문화회관 · " + str(apps[prog[k]]), 14, INK, 0, true)
	var gx := wr.end.x - 26
	cv.draw_line(Vector2(gx - 5, wr.position.y + 17), Vector2(gx + 5, wr.position.y + 27), SUB, 1.5)
	cv.draw_line(Vector2(gx + 5, wr.position.y + 17), Vector2(gx - 5, wr.position.y + 27), SUB, 1.5)
	cv.draw_rect(Rect2(gx - 44, wr.position.y + 17, 10, 10), SUB, false, 1.4)
	cv.draw_line(Vector2(gx - 84, wr.position.y + 22), Vector2(gx - 74, wr.position.y + 22), SUB, 1.5)
	var body := Rect2(wr.position.x, wr.position.y + 35, wr.size.x, wr.size.y - 35)
	# 왼쪽 메뉴
	var side := Rect2(body.position, Vector2(170, body.size.y))
	cv.draw_rect(side, Color("#f6f7f9"))
	cv.draw_rect(Rect2(side.end.x, side.position.y, 1, side.size.y), LINE)
	for i in apps.size():
		var y := side.position.y + 14 + i * 40
		if i == prog[k]:
			_rr(cv, Rect2(side.position.x + 8, y, side.size.x - 16, 32), Color("#e6eefb"), 6.0)
			cv.draw_rect(Rect2(side.position.x + 8, y + 6, 3, 20), ACC)
		_tx(cv, Vector2(side.position.x + 24, y + 21), str(apps[i]), 14, ACC if i == prog[k] else INK, 0, i == prog[k])
	_tx(cv, Vector2(side.position.x + 14, side.end.y - 14), "안내 데스크 1번 자리", 11, SUB)
	var c := Rect2(side.end.x + 18, body.position.y + 14, body.end.x - side.end.x - 36, body.size.y - 26)
	match [k, prog[k]]:
		[0, 0]:
			_booking(cv, c)
		[0, 1]:
			_week(cv, c)
		[0, 2]:
			_lost(cv, c)
		[1, 0]:
			_seats(cv, c)
		[1, 1]:
			_status(cv, c)
	# 마우스 화살표
	var p := _cur if k == 0 else Vector2(W - _cur.x * 0.6, _cur.y * 0.8 + 40)
	var arrow := PackedVector2Array([p, p + Vector2(0, 19), p + Vector2(5, 14), p + Vector2(9, 22), p + Vector2(12, 21), p + Vector2(8, 13), p + Vector2(14, 13)])
	cv.draw_colored_polygon(arrow, Color.WHITE)
	cv.draw_polyline(arrow + PackedVector2Array([p]), Color.BLACK, 1.2)


func _table_head(cv: Control, r: Rect2, cols: Array, y: float) -> void:
	cv.draw_rect(Rect2(r.position.x, y, r.size.x, 28), Color("#f3f5f8"))
	for col: Array in cols:
		_tx(cv, Vector2(r.position.x + float(col[1]), y + 19), str(col[0]), 12, SUB, 0, true)


func _booking(cv: Control, r: Rect2) -> void:
	var wd := Show.weekday()
	var t := Show.now_min()
	var tm := Time.get_datetime_dict_from_system()
	_tx(cv, Vector2(r.position.x, r.position.y + 18), "오늘 공연 · %d월 %d일 (%s)" % [tm.month, tm.day, Show.WEEK[wd]], 18, INK, 0, true)
	var H: Array = a.shows.get("H")
	var y := r.position.y + 34
	var cols := [["시간", 8], ["공연", 70], ["강당", 300], ["상태", 370], ["입장", 470]]
	_table_head(cv, r, cols, y)
	y += 30
	for s: Dictionary in Show.today(wd):
		var h := int(s.hall)
		var ph := Show.stage_of(s, t)
		var live := ph != "" and not (H[h].show as Dictionary).is_empty() and str(H[h].show.id) == str(s.id)
		if live:
			cv.draw_rect(Rect2(r.position.x, y, r.size.x, 30), Color("#eef5ff"))
		var st: String = "끝남" if t > float(s.at) + float(s.len) + Show.OUT else ("예매 중" if ph == "" else {"doors": "입장 중", "call": "곧 시작", "dim": "곧 시작", "show": "공연 중", "bow": "인사", "out": "퇴장"}.get(ph, ""))
		_tx(cv, Vector2(r.position.x + 8, y + 20), Show.hhmm(float(s.at)), 13, INK)
		_tx(cv, Vector2(r.position.x + 70, y + 20), Show.title_of(s), 13, INK, 0, live)
		_tx(cv, Vector2(r.position.x + 300, y + 20), str(Show.HALL_NAME[h]), 13, SUB)
		var sc := Color("#c8323d") if st == "공연 중" else (Color("#2f9e55") if st in ["입장 중", "곧 시작"] else SUB)
		_rr(cv, Rect2(r.position.x + 366, y + 6, 74, 20), Color(sc, 0.12), 10.0)
		_tx(cv, Vector2(r.position.x + 403, y + 20), st, 12, sc, 1, true)
		_tx(cv, Vector2(r.position.x + 470, y + 20), ("%d / %d명" % [int(H[h].n), int(H[h].cap)]) if live else "-", 13, INK)
		cv.draw_rect(Rect2(r.position.x, y + 30, r.size.x, 1), LINE)
		y += 31
	y += 14
	_tx(cv, Vector2(r.position.x, y + 14), "발권 기록", 15, INK, 0, true)
	y += 24
	if _log.is_empty():
		_tx(cv, Vector2(r.position.x + 8, y + 16), "아직 오늘 발권한 표가 없어요", 13, SUB)
	for e: Array in _log:
		if y > r.end.y - 22:
			break
		_tx(cv, Vector2(r.position.x + 8, y + 16), str(e[0]), 12, SUB)
		_tx(cv, Vector2(r.position.x + 90, y + 16), str(e[1]), 13, INK)
		y += 22
	# 오른쪽 위 버튼 둘
	_rr(cv, Rect2(r.end.x - 196, r.position.y, 92, 28), ACC, 6.0)
	_tx(cv, Vector2(r.end.x - 150, r.position.y + 19), "표 내주기", 13, Color.WHITE, 1, true)
	_rr(cv, Rect2(r.end.x - 96, r.position.y, 96, 28), Color("#eef0f3"), 6.0)
	_tx(cv, Vector2(r.end.x - 48, r.position.y + 19), "환불 · 교환", 13, INK, 1)


func _week(cv: Control, r: Rect2) -> void:
	var wd := Show.weekday()
	_tx(cv, Vector2(r.position.x, r.position.y + 18), "이번 주 공연 일정", 18, INK, 0, true)
	var cw := r.size.x / 7.0
	var y0 := r.position.y + 34
	for d in 7:
		var x := r.position.x + d * cw
		if d == wd:
			_rr(cv, Rect2(x + 2, y0, cw - 4, r.end.y - y0), Color("#eef5ff"), 6.0)
		_tx(cv, Vector2(x + cw / 2.0, y0 + 20), str(Show.WEEK[d]) + ("  오늘" if d == wd else ""), 13, ACC if d == wd else (Color("#c8323d") if d == 0 else INK), 1, true)
		var y := y0 + 36
		for s: Dictionary in Show.SHOWS:
			if not Show.on_day(s, d):
				continue
			var cr := Rect2(x + 6, y, cw - 12, 58)
			_rr(cv, cr, Color("#ffffff"), 5.0)
			cv.draw_rect(cr, LINE, false, 1.0)
			cv.draw_rect(Rect2(cr.position.x, cr.position.y, 3, cr.size.y), ACC if int(s.hall) == 0 else Color("#2f9e55"))
			_tx(cv, Vector2(cr.position.x + 9, cr.position.y + 18), Show.hhmm(float(s.at)), 12, SUB, 0, true)
			var tt := Show.title_of(s)
			_tx(cv, Vector2(cr.position.x + 9, cr.position.y + 36), tt.left(7) + ("…" if tt.length() > 7 else ""), 12, INK)
			_tx(cv, Vector2(cr.position.x + 9, cr.position.y + 52), str(Show.HALL_NAME[int(s.hall)]), 11, SUB)
			y += 64


func _lost(cv: Control, r: Rect2) -> void:
	_tx(cv, Vector2(r.position.x, r.position.y + 18), "분실물 보관함", 18, INK, 0, true)
	_rr(cv, Rect2(r.end.x - 110, r.position.y, 110, 28), ACC, 6.0)
	_tx(cv, Vector2(r.end.x - 55, r.position.y + 19), "새로 맡기", 13, Color.WHITE, 1, true)
	var y := r.position.y + 40
	var cols := [["맡은 때", 8], ["물건", 80], ["찾은 곳", 300], ["상태", 520]]
	_table_head(cv, r, cols, y)
	y += 30
	var now := Show.now_min()
	if int(str(LOST[0][0]).get_slice(":", 0)) * 60 + int(str(LOST[0][0]).get_slice(":", 1)) > now:
		_tx(cv, Vector2(r.position.x + 8, y + 20), "오늘은 아직 맡은 물건이 없어요", 13, SUB)
	for li in LOST.size():
		var e: Array = LOST[li].duplicate()
		e[3] = str(lost_state.get(li, e[3]))
		var hm := str(e[0]).split(":")
		if int(hm[0]) * 60 + int(hm[1]) > now:
			continue
		_tx(cv, Vector2(r.position.x + 8, y + 20), str(e[0]), 13, SUB)
		_tx(cv, Vector2(r.position.x + 80, y + 20), str(e[1]), 13, INK)
		_tx(cv, Vector2(r.position.x + 300, y + 20), str(e[2]), 13, SUB)
		var sc := Color("#2f9e55") if str(e[3]) == "보관 중" else SUB
		_tx(cv, Vector2(r.position.x + 520, y + 20), str(e[3]), 13, sc, 0, true)
		cv.draw_rect(Rect2(r.position.x, y + 30, r.size.x, 1), LINE)
		y += 31


## 좌석 현황: 대강당 1층 · 2층 (손님이 앉은 자리는 빨강), 오른쪽 위에 무대 화면 (부조종실이 내보내는 화면)
func _seats(cv: Control, r: Rect2) -> void:
	var H: Array = a.shows.get("H")
	var d: Dictionary = H[0]
	var taken := {}
	var order: Array = d.order
	for i in mini(int(d.n), order.size()):
		taken[int(order[i])] = true
	# 2층은 관계자 공간이라 손님 좌석이 없다. 좌석이 있을 때만 그 칸을 그린다
	var gal := order.any(func(kk: int) -> bool: return (Floors.SEATS[kk][0] as Vector3).y - O.y > 4.0)
	_tx(cv, Vector2(r.position.x, r.position.y + 18), "좌석 현황 · 대강당", 18, INK, 0, true)
	_tx(cv, Vector2(r.position.x, r.position.y + 40), "앉은 손님 %d명 · 빈자리 %d" % [int(d.n), int(d.cap) - int(d.n)], 13, SUB)
	var pip := Rect2(r.end.x - 224, r.position.y, 224, 126)
	cv.draw_rect(pip.grow(2), Color("#0b0c0e"))
	var pt: Texture2D = a.pgm_tex()
	if pt != null:
		cv.draw_texture_rect(pt, pip, false)
	cv.draw_rect(Rect2(pip.position.x, pip.end.y - 20, pip.size.x, 20), Color(0, 0, 0, 0.6))
	_tx(cv, Vector2(pip.position.x + 8, pip.end.y - 6), "무대 화면 · 부조종실", 11, Color.WHITE)
	var m1 := Rect2(r.position.x, r.position.y + 140, r.size.x * (0.56 if gal else 1.0), r.size.y - 170)
	var m2 := Rect2(m1.end.x + 20, r.position.y + 140, r.size.x - m1.size.x - 20, r.size.y - 170)
	for mr: Rect2 in ([m1, m2] if gal else [m1]):
		cv.draw_rect(Rect2(mr.get_center().x - 60, mr.position.y - 18, 120, 10), Color("#c9ccd0"))
	_tx(cv, Vector2(m1.get_center().x, m1.position.y - 24), "1층 · 무대", 11, SUB, 1)
	if gal:
		_tx(cv, Vector2(m2.get_center().x, m2.position.y - 24), "2층 발코니", 11, SUB, 1)
	for kk: int in order:
		var p: Vector3 = (Floors.SEATS[kk][0] as Vector3) - O
		var up := p.y > 4.0
		var mr: Rect2 = m2 if up else m1
		var fx := (p.x + 9.3) / 18.6
		var fz := (p.z - 6.3) / 6.2 if up else (p.z + 1.2) / 15.6
		var q := Vector2(mr.position.x + fx * mr.size.x, mr.position.y + fz * mr.size.y)
		cv.draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6) if not up else Vector2(7, 7)), Color("#c8323d") if taken.has(kk) else Color("#9cc7a8"))
	cv.draw_rect(Rect2(r.position.x, r.end.y - 16, 10, 10), Color("#c8323d"))
	_tx(cv, Vector2(r.position.x + 16, r.end.y - 7), "앉은 자리", 12, SUB)
	cv.draw_rect(Rect2(r.position.x + 90, r.end.y - 16, 10, 10), Color("#9cc7a8"))
	_tx(cv, Vector2(r.position.x + 106, r.end.y - 7), "빈자리", 12, SUB)


## 공연장 상태: 부조종실 장비와 강당 상태 (실제 값)
func _status(cv: Control, r: Rect2) -> void:
	_tx(cv, Vector2(r.position.x, r.position.y + 18), "공연장 상태", 18, INK, 0, true)
	var H: Array = a.shows.get("H")
	var rows := []
	for h in 2:
		var s: Dictionary = H[h].show
		var ph := str(H[h].ph).get_slice(":", 1)
		rows.append([str(Show.HALL_NAME[h]), (Show.title_of(s) + " · " + {"doors": "입장 중", "call": "곧 시작", "dim": "곧 시작", "show": "공연 중", "bow": "인사", "out": "퇴장"}.get(ph, "")) if not s.is_empty() else "쉬는 중", not s.is_empty()])
	rows.append(["공연 중 등", "켜짐" if a.on_air else "꺼짐", a.on_air])
	var cur := float(a.curtain)
	rows.append(["대강당 막", "열림" if cur < 0.01 else ("닫힘" if cur > 0.99 else "움직이는 중 %d%%" % roundi(cur * 100.0)), cur < 0.01])
	rows.append(["객석 등", "%d%%" % roundi(float(a.lv.house) * 100.0), float(a.lv.house) > 0.5])
	rows.append(["무대 조명", "%d%%" % roundi(float(a.lv.stage) * 100.0) + ("  · 블랙아웃" if a.bo else ""), float(a.lv.stage) > 0.3])
	rows.append(["음악", str(a.piece_name()) + (" · 나오는 중" if a.bgm_on else " · 멈춤"), a.bgm_on])
	var ad := bool(a.crew.get("auto_dir"))
	rows.append(["부조종실", "오토 모드 (직원이 화면을 고름)" if ad else "직접 조작", ad])
	rows.append(["로비 TV", ["무대 화면 (PGM)", "안내 화면", "꺼짐"][int(a.aux)], int(a.aux) != 2])
	var y := r.position.y + 36
	for e: Array in rows:
		cv.draw_rect(Rect2(r.position.x, y, r.size.x, 34), Color("#fafbfc") if int((y - r.position.y) / 35.0) % 2 == 0 else Color.WHITE)
		cv.draw_circle(Vector2(r.position.x + 14, y + 17), 5.0, Color("#2f9e55") if bool(e[2]) else Color("#b8bec6"))
		_tx(cv, Vector2(r.position.x + 30, y + 22), str(e[0]), 14, SUB, 0, true)
		_tx(cv, Vector2(r.position.x + 170, y + 22), str(e[1]), 14, INK)
		y += 35

## 안내 데스크에서 사용하는 업무 화면
const APP_NAMES := ["예매 관리", "공연 일정", "분실물 접수", "좌석 현황", "공연장 상태"]
var ui_page := 0
var ui_row := 0
var ui_note := ""
var ui_day := Show.weekday()
var ui_hall := 0
var tickets := {}
var lost_state: Dictionary = {}

func ui_lines() -> Array:
	var out: Array = []
	match ui_page:
		0:
			for sh: Dictionary in Show.today(Show.weekday()):
				out.append("%s   %s   %s   발권 %d매" % [Show.hhmm(float(sh.at)), Show.title_of(sh), Show.HALL_NAME[int(sh.hall)], int(tickets.get(sh.id, 0))])
		1:
			for sh: Dictionary in Show.today(ui_day):
				out.append("%s요일   %s   %s   %s · %s" % [str(Show.WEEK[ui_day]), Show.hhmm(float(sh.at)), Show.HALL_NAME[int(sh.hall)], Show.title_of(sh), Show.sub_of(sh)])
		2:
			for i in LOST.size():
				var hm := str(LOST[i][0]).split(":")
				if int(hm[0]) * 60 + int(hm[1]) > Show.now_min():
					break
				out.append("%s   %s   %s   %s" % [LOST[i][0], LOST[i][1], LOST[i][2], str(lost_state.get(i, LOST[i][3]))])
		3:
			var h: Dictionary = a.shows.H[ui_hall]
			out.append("%s · 입장 %d명 / %d석" % [Show.HALL_NAME[ui_hall], int(h.n), int(h.cap)])
			var nx := {}
			for sh: Dictionary in Show.today(Show.weekday()):
				if nx.is_empty() and int(sh.hall) == ui_hall and float(sh.at) > Show.now_min():
					nx = sh
			out.append("다음 공연 · " + ("%s %s" % [Show.hhmm(float(nx.at)), Show.title_of(nx)] if not nx.is_empty() else "오늘은 더 없어요"))
			var order: Array = h.order
			for j in mini(int(h.n), 8):
				out.append("좌석 %d · %s" % [int(order[j]) + 1, "자리 비움" if (h.hid as Dictionary).has(j) else "착석"])
		4:
			out = ["무대 막 · %.0f%%" % (float(a.curtain) * 100.0), "공연 음악 · " + ("재생 중" if a.bgm_on else "정지"),
				"오토 모드 · " + ("켜짐" if a.crew.auto_dir else "꺼짐"), "영상 · " + str(a.SRC[a.pgm])]
	return out

func ui_actions() -> Array:
	match ui_page:
		0: return ["표 발권", "환불", "다음 공연으로 교환"]
		1: return ["이전 요일", "다음 요일"]
		2: return ["보관 처리", "주인에게 반환"]
		3: return ["강당 바꾸기", "새로고침"]
		4: return ["막 열기·닫기", "음악 재생·정지", "오토 모드"]
	return []

func _note_log(sh: Dictionary, what: String) -> void:
	var tm := Time.get_time_dict_from_system()
	_log.push_front(["%02d:%02d:%02d" % [tm.hour, tm.minute, tm.second], "%s %s · %s" % [Show.HALL_NAME[int(sh.hall)], Show.title_of(sh), what]])
	if _log.size() > 7:
		_log.resize(7)


func ui_action(n: int) -> void:
	var lines := ui_lines()
	if ui_page == 0:
		var shows := Show.today(Show.weekday())
		if ui_row >= shows.size():
			return
		var sh: Dictionary = shows[ui_row]
		var count := int(tickets.get(sh.id, 0))
		var over := Show.now_min() > float(sh.at) + float(sh.len)
		if n == 0 and over:
			ui_note = "이미 끝난 공연이에요"
		elif n == 0:
			tickets[sh.id] = count + 1
			ui_note = "표를 발권했어요"
			_note_log(sh, "1매 발권")
		elif n == 1:
			if count > 0:
				tickets[sh.id] = count - 1
				ui_note = "발권한 표를 환불했어요"
				_note_log(sh, "1매 환불")
			else:
				ui_note = "환불할 발권 기록이 없어요"
		elif n == 2:
			if count > 0 and ui_row + 1 >= shows.size():
				ui_note = "오늘은 다음 공연이 없어요"
			elif count > 0:
				var other: Dictionary = shows[ui_row + 1]
				tickets[sh.id] = count - 1
				tickets[other.id] = int(tickets.get(other.id, 0)) + 1
				ui_note = "다음 공연으로 교환했어요"
				_note_log(other, "1매로 교환")
			else:
				ui_note = "교환할 발권 기록이 없어요"
	elif ui_page == 1:
		ui_day = (ui_day + (6 if n == 0 else 1)) % 7
		ui_row = 0
		ui_note = str(Show.WEEK[ui_day]) + "요일 일정"
	elif ui_page == 2 and ui_row < lines.size():
		lost_state[ui_row] = "보관 중" if n == 0 else "주인에게 반환"
		ui_note = str(lost_state[ui_row])
	elif ui_page == 3:
		if n == 0:
			ui_hall = 1 - ui_hall
		ui_row = 0
		ui_note = "좌석 현황을 갱신했어요"
	elif ui_page == 4:
		match n:
			0: a.curtain_go(0.0 if a.curtain_to > 0.5 else 1.0)
			1: a.play_bgm(not a.bgm_on)
			2: a.crew.call("set_auto", not bool(a.crew.get("auto_dir")))
		ui_note = "공연장 상태를 변경했어요"
	_redraw()
