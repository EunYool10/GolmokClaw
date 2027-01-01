extends RefCounted
## 1.23.1: 골목 문화회관 부조종실 콘솔 (상황실 책상 컴퓨터와 같은 틀: Tablet.DESKS "aud", 화면 13~16).
## 영상 스위처 · 카메라 · 조명 · 음향과 무대. 장비의 상태는 auditorium.gd에 있고, 여기서는 그리고 누르기만 한다.
## 실제 장비처럼: 위에는 모니터(베젤 · 화면 아래 이름), 아래에는 나사로 조인 금속 판에 빛나는 버튼 · 이름 표시창 ·
## 숫자 표시창 · 페이더(끌어서) · T바 · 조이스틱(끌거나 누르고 있는 동안 카메라가 돈다).

const Aud := preload("res://scripts/auditorium.gd")

const ROOM := Color("#0b0c0e")
const PLATE := Color("#2a2d32")
const CAP := Color("#3a3e44")
const PRINT := Color("#b4bac1")
const TEXT := Color("#e6e9ec")
const DIM := Color("#8e979f")
const RED := Color("#ef4a3c")
const GREEN := Color("#3fd070")
const AMBER := Color("#f0aa35")
const VFD := Color("#7fe8d6")
const OFF := Color(0, 0, 0, 0)
const PAGES := [[13, "영상 스위처"], [14, "카메라"], [15, "조명"], [16, "음향 · 무대"], [17, "인터컴"]]
const HINTS := {13: "1~4 화면    방향키 고르기    Enter 누르기    Space AUTO    T바는 끌어서    Esc 닫기",
	14: "조이스틱은 끌거나 W A S D    Q 넓게    E 가깝게    방향키 고르기    Enter 누르기    Esc 닫기",
	15: "Space GO    페이더는 끌거나, 고른 뒤 위 · 아래 키    1~4 화면    Esc 닫기",
	16: "페이더는 끌거나, 고른 뒤 위 · 아래 키    1~4 화면    Esc 닫기"}
const DIRS := {"l": Vector3(-1, 0, 0), "r": Vector3(1, 0, 0), "u": Vector3(0, 1, 0), "d": Vector3(0, -1, 0), "i": Vector3(0, 0, 1), "o": Vector3(0, 0, -1)}
const RATES := [0.5, 1.0, 2.0]
## 음향 페이더 옆의 눈금 (페이더 높이, 글자)
const DB := [[1.0, "+10"], [0.875, "+5"], [0.75, "0"], [0.625, "-5"], [0.5, "-10"], [0.375, "-20"], [0.25, "-30"], [0.125, "-50"], [0.0, "-∞"]]


static func aud(tb: Tablet) -> Aud:
	return tb._floors().aud


# --- 장비 부품 -----------------------------------------------------------------------------------------

## 나사로 조인 금속 판 (가는 결, 위 · 아래 모서리 빛, 판 이름)
static func plate(tb: Tablet, r: Rect2, title := "") -> void:
	tb._rr(Rect2(r.position + Vector2(0, 4), r.size), Color(0, 0, 0, 0.6), 7)
	tb._rr(r, PLATE, 6)
	var y := r.position.y + 3.0
	while y < r.end.y - 2.0:
		tb.draw_line(Vector2(r.position.x + 3, y), Vector2(r.end.x - 3, y), Color(1, 1, 1, 0.024 if int(y / 3.0) % 3 == 0 else 0.01), 1.0)
		y += 3.0
	tb.draw_line(Vector2(r.position.x + 6, r.position.y + 1), Vector2(r.end.x - 6, r.position.y + 1), Color(1, 1, 1, 0.14), 1.0)
	tb.draw_line(Vector2(r.position.x + 6, r.end.y - 1), Vector2(r.end.x - 6, r.end.y - 1), Color(0, 0, 0, 0.6), 1.0)
	for c: Vector2 in [r.position + Vector2(9, 9), Vector2(r.end.x - 9, r.position.y + 9), Vector2(r.position.x + 9, r.end.y - 9), r.end - Vector2(9, 9)]:
		tb.draw_circle(c, 4.6, Color("#15171a"))
		tb.draw_circle(c, 3.7, Color("#70757c"))
		tb.draw_line(c + Vector2(-2.5, 1.3), c + Vector2(2.5, -1.3), Color("#2a2d31"), 1.4)
	if title != "":
		var w := tb._tx(Vector2(r.position.x + 24, r.position.y + 22), title, Mk.font_b, 15, PRINT)
		tb.draw_line(Vector2(r.position.x + 32 + w, r.position.y + 22), Vector2(r.end.x - 24, r.position.y + 22), Color(1, 1, 1, 0.08), 1.0)


## 판에 찍힌 작은 글씨
static func printed(tb: Tablet, at: Vector2, s: String, col := PRINT, align := 0, px := 14) -> void:
	tb._tx(at, s, Mk.font_b, px, col, align)


## 빛나는 버튼: 판에 난 구멍, 그림자, 윗면의 빛, 켜지면 둘레까지 번지는 빛. 누르면 살짝 내려간다
static func key(tb: Tablet, id: String, r: Rect2, label: String, lit := OFF, px := 18, sub := "") -> void:
	var on := lit.a > 0.0
	var down := tb._is_down(id) or str(tb.get_meta("hold", "")) == id
	if on:
		for g in 3:
			tb._rr(r.grow(5.0 + g * 4.0), Color(lit, 0.13 - g * 0.04), 9 + g * 4)
	tb._rr(r.grow(3), Color("#0e0f12"), 7)
	var cr := Rect2(r.position + (Vector2(0, 2) if down else Vector2.ZERO), r.size - Vector2(0, 2))
	if not down:
		tb._rr(Rect2(r.position + Vector2(0, 2), r.size - Vector2(0, 1)), Color(0, 0, 0, 0.7), 5)
	var body := lit.darkened(0.1) if on else CAP
	if tb._hover == id and not down:
		body = body.lightened(0.09)
	tb._rr(cr, body, 5)
	tb._rr(Rect2(cr.position + Vector2(3, 2), Vector2(cr.size.x - 6, cr.size.y * 0.46)), Color(1, 1, 1, 0.22 if on else 0.07), 4)
	tb.draw_line(cr.position + Vector2(5, 1), Vector2(cr.end.x - 5, cr.position.y + 1), Color(1, 1, 1, 0.3 if on else 0.16), 1.0)
	var tc := Color("#121315") if on and lit.get_luminance() > 0.38 else (Color.WHITE if on else Color("#cdd2d8"))
	var c := cr.get_center()
	if sub == "":
		tb._tx(c, label, Mk.font_b, px, tc, 1)
	else:
		tb._tx(c + Vector2(0, -10), label, Mk.font_b, px, tc, 1)
		tb._tx(c + Vector2(0, 14), sub, Mk.font_b, 12, Color(tc, 0.75), 1)
	_pick(tb, id, r)
	tb._hit(id, r)


static func _pick(tb: Tablet, id: String, r: Rect2) -> void:
	if tb._cur == id:
		tb._rr(r.grow(6), OFF, 9, 3, Color("#f08c1e"))


## 버튼 위의 작은 이름 표시창 (검은 바탕에 흰 글씨)
static func oled(tb: Tablet, r: Rect2, s: String, col := Color("#eaf2ff")) -> void:
	tb._rr(r, Color("#050607"), 3, 1, Color("#3a3e44"))
	tb._tx(r.get_center(), s, Mk.font_b, 13 if r.size.y < 26 else 15, col, 1)


## 숫자 표시창: 꺼진 칸이 비쳐 보이는 빛나는 숫자
static func digits(tb: Tablet, r: Rect2, s: String, col := AMBER, px := 20) -> void:
	tb._rr(r, Color("#050607"), 3, 1, Color("#3a3e44"))
	tb._tx(r.get_center(), "8".repeat(s.length()), Mk.font_b, px, Color(col, 0.07), 1)
	tb._tx(r.get_center(), s, Mk.font_b, px, col, 1)


## 모니터: 두꺼운 검은 테, 화면, 탤리 테두리, 화면 아래쪽 가운데의 이름(UMD)
static func screen(tb: Tablet, r: Rect2, tex: Texture2D, label: String, tally := OFF) -> void:
	tb.draw_rect(r.grow(2), Color.BLACK)
	if tex != null:
		tb.draw_texture_rect(tex, r, false)
	else:
		tb.draw_rect(r, Color("#020203"))
	if tally.a > 0.0:
		tb.draw_rect(r.grow(-2), tally, false, 4.0)
	if label != "":
		var w := Mk.font_b.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var lr := Rect2(r.get_center().x - w / 2.0 - 10, r.end.y - 28, w + 20, 22)
		tb.draw_rect(lr, Color(0, 0, 0, 0.72))
		tb._tx(lr.get_center(), label, Mk.font_b, 14, Color.WHITE if tally.a <= 0.0 else tally.lightened(0.4), 1)


## 모니터 몸체 (화면 영역 r 둘레의 테, 아래 전원 불)
static func bezel(tb: Tablet, r: Rect2) -> void:
	tb._rr(r.grow(14), Color("#0f1012"), 10, 1, Color("#26292d"), 10)
	tb.draw_rect(r.grow(2), Color("#030304"))
	tb.draw_circle(Vector2(r.end.x - 4, r.end.y + 8), 2.2, Color("#4fd27a"))


## 페이더: 위에 이름 표시창과 숫자, 홈과 눈금, 그림자 진 손잡이 (끌 수 있다)
static func fader(tb: Tablet, id: String, r: Rect2, v: float, name: String, cap := Color("#cfd3d8"), audio := false) -> void:
	if tb._hover == id:
		tb._rr(r, Color(1, 1, 1, 0.03), 5)
	var cx := r.get_center().x
	oled(tb, Rect2(r.position.x + 6, r.position.y, r.size.x - 12, 26), name)
	var txt := "%d" % roundi(v * 100.0)
	if audio:
		txt = "-∞" if v < 0.01 else "%+.0f" % _db(v)
	digits(tb, Rect2(cx - 36, r.position.y + 34, 72, 30), txt, AMBER, 19)
	var top := r.position.y + 92.0
	var bot := r.end.y - 22.0
	tb.draw_rect(Rect2(cx - 5, top - 8, 10, bot - top + 16), Color("#060708"))
	tb.draw_line(Vector2(cx + 5, top - 8), Vector2(cx + 5, bot + 8), Color(1, 1, 1, 0.14), 1.0)
	if audio:
		for m: Array in DB:
			var y := lerpf(bot, top, float(m[0]))
			tb.draw_line(Vector2(cx - 22, y), Vector2(cx - 12, y), PRINT if str(m[1]) == "0" else Color("#6a7077"), 1.0)
			printed(tb, Vector2(cx - 26, y), str(m[1]), PRINT, 2, 11)
	else:
		for k in 11:
			var y := lerpf(bot, top, k / 10.0)
			tb.draw_line(Vector2(cx - 22, y), Vector2(cx - 12, y), Color("#6a7077"), 1.0)
			tb.draw_line(Vector2(cx + 12, y), Vector2(cx + 22, y), Color("#6a7077"), 1.0)
			if k % 2 == 0:
				printed(tb, Vector2(cx - 26, y), str(k * 10), PRINT, 2, 11)
	var hy := lerpf(bot, top, clampf(v, 0.0, 1.0))
	var c := Rect2(cx - 30, hy - 18, 60, 36)
	tb._rr(Rect2(c.position + Vector2(2, 6), c.size), Color(0, 0, 0, 0.55), 5)
	tb._rr(c, cap.darkened(0.3), 5)
	tb._rr(Rect2(c.position + Vector2(2, 2), Vector2(c.size.x - 4, c.size.y * 0.44)), cap.lightened(0.12), 4)
	tb._rr(Rect2(c.position.x + 2, hy + 2, c.size.x - 4, c.size.y * 0.42 - 2), cap.darkened(0.08), 4)
	tb.draw_line(Vector2(c.position.x + 4, hy), Vector2(c.end.x - 4, hy), Color("#111214"), 2.0)
	_pick(tb, id, r)
	tb._hit(id, r)


static func _db(v: float) -> float:
	return linear_to_db(maxf(v / 0.75, 0.0001))


## 소리 크기: 검은 창 안의 LED 막대 (아래부터 초록 · 노랑 · 빨강)
static func meter(tb: Tablet, r: Rect2, v: float) -> void:
	tb._rr(r, Color("#050607"), 3, 1, Color("#3a3e44"))
	var n := 26
	var h := (r.size.y - 8.0) / n
	for s in n:
		var col := GREEN if s < 18 else (AMBER if s < 23 else RED)
		var on := s < int(v * n)
		tb._rr(Rect2(r.position.x + 5, r.end.y - 4 - (s + 1) * h + 1, r.size.x - 10, h - 2), col if on else Color(col, 0.1), 1)


static func _arrow(tb: Tablet, c: Vector2, d: Vector2, col := TEXT, s := 1.0) -> void:
	var p := Vector2(-d.y, d.x)
	tb.draw_colored_polygon(PackedVector2Array([c + d * 14.0 * s, c - d * 9.0 * s + p * 13.0 * s, c - d * 9.0 * s - p * 13.0 * s]), col)


# --- 화면 ---------------------------------------------------------------------------------------------

static func draw(tb: Tablet) -> void:
	var a := aud(tb)
	if a == null:
		return
	a.desk_t = 0.3
	tb._frame()
	tb.draw_rect(Rect2(-400, -200, 2400, 1300), Color(ROOM, 0.94))
	plate(tb, Rect2(20, 12, 1560, 78))
	tb._tx(Vector2(44, 42), "부조종실 콘솔", Mk.font_b, 22, TEXT)
	printed(tb, Vector2(44, 68), "골목 문화회관 대강당", DIM, 0, 13)
	for i in PAGES.size():
		var t: int = PAGES[i][0]
		var r := Rect2(270 + i * 126, 30, 118, 46)
		tb.draw_circle(Vector2(r.position.x + 14, r.position.y - 9), 3.0, AMBER if tb.tab == t else Color("#3a2a10"))
		key(tb, "tab:%d" % t, r, "%d  %s" % [i + 1, PAGES[i][1]], AMBER if tb.tab == t else OFF, 15)
	# 1.26.3: 바로 시작하기 (두 강당 모두 지금 시작하고 손님을 부른다)
	key(tb, "b:now", Rect2(912, 30, 178, 46), "바로 시작하기", GREEN if a.shows_on() else OFF, 16)
	# 1.26.4: 오토 모드 (부조종실 직원이 화면 · 효과 조명을 알아서)
	var ad := bool(a.crew.get("auto_dir"))
	key(tb, "b:autod", Rect2(1100, 30, 178, 46), "오토 모드 " + ("켜짐" if ad else "꺼짐"), AMBER if ad else OFF, 16)
	var tm := Time.get_time_dict_from_system()
	digits(tb, Rect2(1288, 28, 140, 48), "%02d:%02d:%02d" % [tm.hour, tm.minute, tm.second], VFD, 19)
	key(tb, "close", Rect2(1438, 30, 118, 46), "닫기")
	match tb.tab:
		13:
			_video(tb, a)
		14:
			_camera(tb, a)
		15:
			_light(tb, a)
		16:
			_sound(tb, a)
		17:
			_intercom(tb, a)
	if not Save.mobile():
		tb._tx(Vector2(800, 880), str(HINTS.get(tb.tab, "")), Mk.font_b, 14, DIM, 1)


static func _intercom(tb: Tablet, a: Aud) -> void:
	plate(tb, Rect2(44, 112, 1512, 740), "인터컴")
	tb._tx(Vector2(72, 170), "채널을 선택해 담당자를 호출합니다", Mk.font_b, 22, TEXT)
	for i in 4:
		key(tb, "b:ic:%d" % i, Rect2(72 + i * 360, 204, 338, 96), str(Aud.IC_NAMES[i]) + " 호출", AMBER if a.ic_channel == i else OFF, 22)
	tb._tx(Vector2(72, 350), "선택한 채널에 전달", Mk.font_b, 18, DIM)
	for i in 4:
		key(tb, "b:icmsg:%d" % i, Rect2(72 + i * 360, 374, 338, 64), str(Aud.IC_MESSAGES[i]), OFF, 20)
	tb._tx(Vector2(72, 500), "최근 수신", Mk.font_b, 18, DIM)
	tb._tx(Vector2(72, 544), a.ic_log if a.ic_log != "" else "수신한 호출이 없습니다", Mk.font_b, 22, TEXT)

## 1 영상 스위처: 멀티뷰 모니터, 프로그램 · 미리 보기 줄과 이름 표시창, 전환(CUT · AUTO · T바), 로비 TV
static func _video(tb: Tablet, a: Aud) -> void:
	var mv := Rect2(48, 112, 1504, 446)
	bezel(tb, mv)
	tb.draw_rect(mv, Color("#050505"))
	var pv := Rect2(60, 122, 480, 270)
	var pg := Rect2(552, 122, 480, 270)
	screen(tb, pv, a.src_tex(a.pvw), "PVW · " + str(Aud.SRC[a.pvw]), GREEN)
	screen(tb, pg, a.pgm_tex(), "PGM · " + str(Aud.SRC[a.pgm]), RED)
	var st := ""
	if a.ftb > 0.0:
		st = "검게 하기 %d%%" % roundi(a.ftb * 100.0)
	elif a.auto_on:
		st = "AUTO 바꾸는 중"
	elif a.mix > 0.0:
		st = "T바 %d%%" % roundi(a.mix * 100.0)
	tb._tx(Vector2(64, 418), "로비 TV · " + ["PGM과 같은 화면", "안내 화면", "꺼짐"][a.aux], Mk.font_b, 16, Color("#9aa3ab"))
	tb._tx(Vector2(1030, 418), st, Mk.font_b, 17, AMBER, 2)
	# 1.26.4: 오토 모드 상태와 나가는 · 다음 카메라의 기사가 잡는 것
	var ad := bool(a.crew.get("auto_dir"))
	var wt := float(a.crew.call("waiting"))
	var al := "오토 모드 꺼짐 · 화면은 직접 고르세요"
	if ad:
		al = "오토 모드 · 손으로 바꿔서 %d초 기다려요" % ceili(wt) if wt > 0.0 else "오토 모드 · 부조종실 직원이 화면을 고르는 중"
	tb._tx(Vector2(64, 452), al, Mk.font_b, 16, AMBER if ad else Color("#9aa3ab"))
	var sh := ""
	for k in 2:
		var i: int = a.pgm if k == 0 else a.pvw
		var so := str(a.crew.call("shot_of", i))
		sh += ("PGM " if k == 0 else "     PVW ") + str(Aud.SRC[i]) + (" · " + so if so != "" else "")
	tb._tx(Vector2(64, 486), sh, Mk.font_b, 15, Color("#c8d0d8"))
	tb._tx(Vector2(64, 528), "%s  ·  전환 %s초  ·  카메라 %d대 (기사 4 · 미니 6 · 원격 16 · 고정 15 · 외부 4)" % ["골목 문화회관 대강당", str(a.rate).trim_suffix(".0"), a.cams.size()], Mk.font_b, 14, Color("#5f676e"))
	for slot in 12:
		var i := a.src_page * 12 + slot
		if i >= Aud.SRC.size():
			break
		var tl := RED if i == a.pgm else (GREEN if i == a.pvw else OFF)
		var tr2 := Rect2(1046 + (slot % 3) * 166, 122 + int(slot / 3.0) * 96, 160, 90)
		screen(tb, tr2, a.src_tex(i), str(Aud.SRC_S[i]) if i >= a.cams.size() else str(Aud.SRC[i]), tl)
	# 프로그램 · 미리 보기
	var me := Rect2(44, 578, 836, 284)
	plate(tb, me, "프로그램 · 미리 보기")
	for slot in 12:
		var i := a.src_page * 12 + slot
		if i >= Aud.SRC.size():
			break
		var x := 140.0 + slot * 56.0
		key(tb, "b:pgm:%d" % i, Rect2(x, 614, 50, 58), "", RED if i == a.pgm else OFF)
		oled(tb, Rect2(x, 682, 50, 24), str(Aud.SRC_S[i]), RED if i == a.pgm else (GREEN if i == a.pvw else Color("#eaf2ff")))
		key(tb, "b:pvw:%d" % i, Rect2(x, 716, 50, 58), "", GREEN if i == a.pvw else OFF)
	tb._tx(Vector2(64, 643), "PGM", Mk.font_b, 22, RED)
	printed(tb, Vector2(64, 664), "나가는", DIM, 0, 12)
	tb._tx(Vector2(64, 745), "PVW", Mk.font_b, 22, GREEN)
	printed(tb, Vector2(64, 766), "다음", DIM, 0, 12)
	printed(tb, Vector2(68, 820), "전환 시간", PRINT, 0, 14)
	for k in 3:
		key(tb, "b:rate:%d" % k, Rect2(176 + k * 100, 798, 88, 44), ["0.5초", "1초", "2초"][k], AMBER if is_equal_approx(a.rate, float(RATES[k])) else OFF, 16)
	key(tb, "b:ftb", Rect2(500, 798, 170, 44), "검게 하기", RED if a.ftb_on and fmod(tb._t, 0.9) < 0.6 else OFF, 16)
	key(tb, "b:srcpage", Rect2(64, 782, 100, 30), "목록 %d/4" % (a.src_page + 1), OFF, 13)
	# 전환
	var tr := Rect2(892, 578, 368, 284)
	plate(tb, tr, "전환")
	key(tb, "b:cut", Rect2(916, 616, 140, 92), "CUT", OFF, 24, "바로 바꾸기")
	key(tb, "b:auto", Rect2(916, 728, 140, 92), "AUTO", AMBER if a.auto_on else OFF, 24, "천천히 바꾸기")
	# T바: 홈, 옆의 LED 줄, 손잡이 (아래로 끝까지 밀면 PVW가 나간다)
	var bar := Rect2(1080, 604, 160, 244)
	tb._rr(bar, Color("#1c1e22"), 6, 1, Color("#101114"))
	var top := 622.0
	var bot := 830.0
	tb.draw_rect(Rect2(1150, top - 6, 14, bot - top + 12), Color("#060708"))
	for s in 16:
		var y := lerpf(top, bot, (s + 0.5) / 16.0)
		tb._rr(Rect2(1182, y - 4, 16, 8), AMBER if (s + 0.5) / 16.0 <= a.mix else Color(AMBER, 0.12), 2)
	var hy := lerpf(top, bot, a.mix)
	tb._rr(Rect2(1153, top - 6, 8, hy - top + 6), Color("#9aa0a7"), 2)
	tb._rr(Rect2(1094, hy - 15 + 5, 118, 30), Color(0, 0, 0, 0.5), 6)
	tb._rr(Rect2(1094, hy - 15, 118, 30), Color("#8f959c"), 6)
	tb._rr(Rect2(1096, hy - 13, 114, 12), Color("#d8dce0"), 5)
	printed(tb, Vector2(1122, 616), "T바", PRINT, 1, 13)
	_pick(tb, "b:tbar", bar)
	tb._hit("b:tbar", bar)
	# 로비 TV
	var ax := Rect2(1272, 578, 284, 284)
	plate(tb, ax, "로비 TV")
	oled(tb, Rect2(1296, 610, 236, 28), ["PGM 그대로", "안내 화면", "꺼짐"][a.aux], AMBER)
	for k in 3:
		key(tb, "b:aux:%d" % k, Rect2(1296, 654 + k * 66, 236, 54), str(Aud.AUX[k]), AMBER if a.aux == k else OFF, 17)


## 2 카메라: 고른 카메라의 모니터, 카메라 고르기 · 내보내기, 조이스틱 · 줌 · 빠르기 · 저장한 앵글
static func _camera(tb: Tablet, a: Aud) -> void:
	var c: Dictionary = a.cams[a.sel_cam]
	var mr := Rect2(52, 116, 976, 549)
	bezel(tb, mr)
	var tl := RED if a.sel_cam == a.pgm else (GREEN if a.sel_cam == a.pvw else OFF)
	var so := str(a.crew.call("shot_of", a.sel_cam))
	screen(tb, mr, a.src_tex(a.sel_cam), str(Aud.CAM_NAME[a.sel_cam]) + (" · " + so if so != "" else "") + (" · PGM 나가는 중" if a.sel_cam == a.pgm else (" · PVW 다음 화면" if a.sel_cam == a.pvw else "")), tl)
	var cc := mr.get_center()
	tb.draw_line(cc - Vector2(22, 0), cc + Vector2(22, 0), Color(1, 1, 1, 0.5), 1.5)
	tb.draw_line(cc - Vector2(0, 22), cc + Vector2(0, 22), Color(1, 1, 1, 0.5), 1.5)
	for k in 4:
		var corner := Vector2(mr.position.x + (40 if k % 2 == 0 else mr.size.x - 40), mr.position.y + (40 if k < 2 else mr.size.y - 60))
		var sx := 1.0 if k % 2 == 0 else -1.0
		var sy := 1.0 if k < 2 else -1.0
		tb.draw_line(corner, corner + Vector2(26 * sx, 0), Color(1, 1, 1, 0.35), 1.5)
		tb.draw_line(corner, corner + Vector2(0, 26 * sy), Color(1, 1, 1, 0.35), 1.5)
	var home: Array = c.home
	var pan := roundi(rad_to_deg(angle_difference(float(c.yaw), float(home[0]))))
	var tilt := roundi(rad_to_deg(float(c.pitch)))
	plate(tb, Rect2(44, 690, 992, 172), "카메라 고르기 · 내보내기")
	# 1.26.4: 카메라 열한 대 (두 줄), 마지막 칸은 고른 카메라를 기사에게 돌려주기
	for slot in 12:
		var i := a.cam_page * 12 + slot
		if i >= a.cams.size():
			break
		var r := Rect2(62.0 + (slot % 6) * 78.0, 726.0 + int(slot / 6.0) * 56.0, 72, 48)
		var tl2 := RED if i == a.pgm else (GREEN if i == a.pvw else OFF)
		if tl2.a > 0.0:
			tb._rr(Rect2(r.position.x, r.position.y - 6, r.size.x, 3), tl2, 1)
		key(tb, "b:cam:%d" % i, r, "CAM %d" % (i + 1), AMBER if i == a.sel_cam else OFF, 15, str(Aud.CAM_AT[i]))
	var man := a.sel_cam >= int(a.crew.get("first"))
	key(tb, "b:campage", Rect2(540, 718, 84, 44), "%d/4 다음" % (a.cam_page + 1), OFF, 13)
	key(tb, "b:free", Rect2(540, 778, 84, 52), "기사에게", Color(GREEN, 0.7) if man and float((a.cams[a.sel_cam] as Dictionary).get("hold", 0.0)) > 0.0 else OFF, 14, "맡기기")
	key(tb, "b:topvw", Rect2(640, 756, 180, 76), "PVW로", GREEN if a.sel_cam == a.pvw else OFF, 20, "다음 화면에 올리기")
	key(tb, "b:topgm", Rect2(834, 756, 180, 76), "바로 내보내기", RED if a.sel_cam == a.pgm else OFF, 18, "PGM으로")
	oled(tb, Rect2(640, 722, 374, 24), "고른 카메라를 스위처로", Color("#9aa3ab"))
	# 조작 판
	var p := Rect2(1052, 104, 504, 758)
	plate(tb, p, "카메라 조작")
	if bool(c.get("fixed", false)):
		printed(tb, Vector2(1076, 164), "고정 카메라 · 방향 변경 불가")
		return
	var jc := Vector2(1304, 290)
	tb.draw_circle(jc, 142.0, Color("#15171a"))
	tb.draw_arc(jc, 142.0, 0.0, TAU, 72, Color("#3a3e44"), 2.0)
	for d: Array in [["u", Vector2(0, -1)], ["d", Vector2(0, 1)], ["l", Vector2(-1, 0)], ["r", Vector2(1, 0)]]:
		var at: Vector2 = jc + (d[1] as Vector2) * 116.0
		var id := "b:ptz:" + str(d[0])
		var held := str(tb.get_meta("hold", "")) == id or (a.ptz.x if absf((d[1] as Vector2).x) > 0.0 else -a.ptz.y) * ((d[1] as Vector2).x + (d[1] as Vector2).y) > 0.3
		tb.draw_circle(at, 22.0, Color("#0e0f12"))
		tb.draw_circle(at, 19.0, Color("#4a3a18") if held else CAP)
		_arrow(tb, at, d[1], AMBER if held else TEXT, 0.8)
		_pick(tb, id, Rect2(at - Vector2(22, 22), Vector2(44, 44)))
		tb._hit(id, Rect2(at - Vector2(24, 24), Vector2(48, 48)))
	# 고무 덮개와 스틱 (기울어진 만큼 움직여 보인다)
	for k in 6:
		tb.draw_circle(jc, 88.0 - k * 9.0, Color("#101113").lerp(Color("#24262a"), k / 6.0))
	var j: Vector2 = tb.get_meta("joy", Vector2.ZERO)
	if j == Vector2.ZERO:
		j = Vector2(a.ptz.x, -a.ptz.y) * 0.8
	var kc := jc + j * 40.0
	tb.draw_line(jc, kc, Color("#0a0b0c"), 16.0)
	tb.draw_circle(kc + Vector2(3, 5), 34.0, Color(0, 0, 0, 0.45))
	tb.draw_circle(kc, 34.0, Color("#2b2e33"))
	tb.draw_circle(kc + Vector2(-7, -8), 22.0, Color("#3d4147"))
	tb.draw_circle(kc + Vector2(-11, -12), 9.0, Color("#575c63"))
	key(tb, "b:home", Rect2(jc + Vector2(78, 92), Vector2(64, 40)), "처음", OFF, 14)
	_pick(tb, "b:joy", Rect2(jc - Vector2(90, 90), Vector2(180, 180)))
	tb._hit("b:joy", Rect2(jc - Vector2(90, 90), Vector2(180, 180)))
	digits(tb, Rect2(1076, 446, 456, 34), "팬 %s%d°   틸트 %s%d°   줌 %.1f배" % ["+" if pan > 0 else "", pan, "+" if tilt > 0 else "", tilt, a.zoom_x(a.sel_cam)], VFD, 17)
	# 줌 시소 버튼
	var zr := Rect2(1076, 496, 456, 58)
	tb._rr(zr.grow(3), Color("#0e0f12"), 30)
	for k in 2:
		var id := "b:ptz:o" if k == 0 else "b:ptz:i"
		var hr := Rect2(zr.position.x + k * zr.size.x / 2.0, zr.position.y, zr.size.x / 2.0, zr.size.y)
		var held := str(tb.get_meta("hold", "")) == id or (a.ptz.z < -0.3 if k == 0 else a.ptz.z > 0.3)
		tb._rr(Rect2(hr.position + Vector2(0, 2 if held else 0), hr.size - Vector2(0, 2)), CAP.darkened(0.25) if held else (CAP.lightened(0.08) if tb._hover == id else CAP), 28)
		tb._tx(hr.get_center() + Vector2(0, -8), "넓게" if k == 0 else "가깝게", Mk.font_b, 18, TEXT, 1)
		printed(tb, hr.get_center() + Vector2(0, 14), "W · Q" if k == 0 else "T · E", DIM, 1, 12)
		_pick(tb, id, hr)
		tb._hit(id, hr)
	tb.draw_line(Vector2(zr.get_center().x, zr.position.y + 8), Vector2(zr.get_center().x, zr.end.y - 8), Color("#101114"), 2.0)
	printed(tb, Vector2(1076, 580), "돌리는 빠르기")
	for k in 3:
		key(tb, "b:spd:%d" % k, Rect2(1076 + k * 154, 596, 146, 42), str(Aud.SPEEDS[k]), AMBER if a.ptz_speed == k else OFF, 16)
	printed(tb, Vector2(1076, 664), "저장한 앵글" + ("  ·  저장할 번호를 누르세요" if a.store else ""), AMBER if a.store else PRINT)
	for k in 6:
		var r := Rect2(1076 + (k % 3) * 154, 680 + int(k / 3.0) * 58, 146, 50)
		key(tb, "b:pre:%d" % k, r, "%d  %s" % [k + 1, str(Aud.PRESETS[k][0])], Color(AMBER, 0.55) if a.store else OFF, 15)
	key(tb, "b:store", Rect2(1076, 800, 456, 44), "지금 앵글 저장", AMBER if a.store and fmod(tb._t, 0.9) < 0.6 else OFF, 16)


## 3 조명: 무대 모니터, 큐 화면과 GO · BACK, 페이더 여섯, 호리존트 색 · 핀 조명 자리 · 블랙아웃
static func _light(tb: Tablet, a: Aud) -> void:
	var bank := bool(tb.get_meta("stage_bank", false))
	if bank:
		plate(tb, Rect2(44, 104, 592, 758), "무대 장비")
		key(tb, "b:stagebank", Rect2(410, 110, 208, 30), "큐 화면으로", OFF, 14)
		var venue = a.fl.fx.get("venue")
		if venue != null:
			for k in 32:
				var d: Dictionary = venue.devices[k]
				key(tb, "b:venue:%d" % k, Rect2(62 + (k % 4) * 140, 158 + int(k / 4.0) * 84, 132, 72), str(d.name), AMBER if d.on else OFF, 13)
	else:
		var mr := Rect2(56, 118, 568, 320)
		bezel(tb, mr)
		screen(tb, mr, a.src_tex(0), "CAM 1 · 무대")
		var cp := Rect2(44, 466, 592, 396)
		plate(tb, cp, "큐")
		var lcd := Rect2(64, 496, 552, 252)
		tb._rr(lcd, Color("#07131a"), 4, 2, Color("#0e0f12"))
		tb._tx(Vector2(78, 514), "큐 목록", Mk.font_b, 14, Color("#6fb6c8"))
		tb._tx(Vector2(602, 514), "블랙아웃" if a.bo else "", Mk.font_b, 14, RED, 2)
		for k in Aud.CUES.size():
			var y := 528.0 + k * 30.0
			var now := k == a.cue
			if now:
				tb.draw_rect(Rect2(68, y, 544, 28), Color("#1f4a5a"))
			tb._tx(Vector2(80, y + 14), "Q%d" % (k + 1), Mk.font_b, 15, AMBER if now else Color("#6fb6c8"))
			tb._tx(Vector2(130, y + 14), str(Aud.CUES[k][0]), Mk.font_b, 16, Color("#dff4fb"))
			var note := "지금" if now else ("다음" if k == (a.cue + 1) % Aud.CUES.size() else "")
			tb._tx(Vector2(530, y + 14), note, Mk.font_b, 14, AMBER if now else Color("#9fd0ff"), 2)
			tb._tx(Vector2(602, y + 14), "%.0f초" % float(Aud.CUES[k][2]), Mk.font_b, 14, Color("#6fb6c8"), 2)
		key(tb, "b:go", Rect2(64, 764, 340, 82), "GO", GREEN, 30, "다음 큐 Q%d" % ((a.cue + 1) % Aud.CUES.size() + 1))
		key(tb, "b:back", Rect2(418, 764, 198, 82), "BACK", OFF, 22, "앞 큐로")
		key(tb, "b:stagebank", Rect2(410, 470, 208, 28), "무대 장비", OFF, 14)
	plate(tb, Rect2(652, 104, 904, 388), "조명 페이더")
	# 1.26.4: 효과 조명 (무대 뒤 바닥의 움직이는 머리 여덟 · 앞 봉의 번쩍이 둘)
	plate(tb, Rect2(652, 504, 904, 108), "효과 조명")
	var fm := int(a.crew.get("fx_mode"))
	var fnames: Array = a.crew.get("FX_NAMES") if a.crew.get("FX_NAMES") != null else ["끄기", "차례로", "번쩍", "숨쉬기", "색 돌기"]
	for k in 5:
		key(tb, "b:efx:%d" % k, Rect2(674 + k * 126, 538, 116, 58), str(fnames[k]), (Color("#ff6ad5") if k > 0 else AMBER) if fm == k else OFF, 16)
	var fs := int(a.crew.get("fx_spd"))
	key(tb, "b:efs", Rect2(1316, 538, 218, 58), "빠르기 · " + ["느리게", "보통", "빠르게"][fs], OFF, 16)
	for i in Aud.LV_KEYS.size():
		var k: String = Aud.LV_KEYS[i]
		fader(tb, "b:fd:" + k, Rect2(672 + i * 146, 138, 136, 344), float(a.lv[k]), str(Aud.LV_NAMES[i]), Color("#d65046") if k == "gm" else Color("#cfd3d8"))
	plate(tb, Rect2(652, 624, 904, 238), "호리존트 색 · 핀 조명")
	for k in Aud.CYC_COLS.size():
		var cs: Array = Aud.CYC_COLS[k][1]
		var col := Color(str(cs[1])).lightened(0.15)
		key(tb, "b:cyc:%d" % k, Rect2(674 + k * 146, 660, 132, 56), str(Aud.CYC_COLS[k][0]), col if a.cyc_col == k else OFF, 16)
		if a.cyc_col != k:
			tb.draw_rect(Rect2(686 + k * 146, 704, 108, 5), col)
	printed(tb, Vector2(676, 752), "핀 조명 자리")
	for k in Aud.PIN_AT.size():
		key(tb, "b:pin:%d" % k, Rect2(674 + k * 146, 772, 132, 64), str(Aud.PIN_AT[k][0]), AMBER if a.pin_at == k else OFF, 17)
	key(tb, "b:bo", Rect2(1262, 748, 272, 88), "블랙아웃", RED if a.bo and fmod(tb._t, 0.9) < 0.6 else OFF, 22, "무대 조명 한 번에 끄기 · 켜기")


## 4 음향 · 무대: 주 막, 공연 중 등, 안내 방송, 믹서(채널 넷), 배경 음악
static func _sound(tb: Tablet, a: Aud) -> void:
	plate(tb, Rect2(44, 104, 560, 380), "주 막")
	var st := "열림" if a.curtain <= 0.001 else ("닫힘" if a.curtain >= 0.999 else "")
	if st == "":
		st = ("닫히는 중 %d%%" if a.curtain_to > a.curtain else ("열리는 중 %d%%" if a.curtain_to < a.curtain else "멈춤 %d%%")) % roundi(a.curtain * 100.0)
	var pr := Rect2(66, 140, 516, 156)
	tb._rr(pr, Color("#07131a"), 4, 2, Color("#0e0f12"))
	var op := Rect2(pr.position.x + 46, pr.position.y + 30, pr.size.x - 92, pr.size.y - 56)
	tb.draw_rect(op, Color("#16304a"))
	tb.draw_rect(Rect2(op.position.x, op.end.y - 6, op.size.x, 6), Color("#6a5038"))
	var half := op.size.x / 2.0
	var cw := lerpf(0.08, 1.0, ease(a.curtain, -1.8)) * half
	for sx in 2:
		var cr := Rect2(op.position.x if sx == 0 else op.end.x - cw, op.position.y, cw, op.size.y)
		tb.draw_rect(cr, Color("#8c1622"))
		var fx := cr.position.x + 6.0
		while fx < cr.end.x - 3.0:
			tb.draw_line(Vector2(fx, cr.position.y + 2), Vector2(fx, cr.end.y - 2), Color("#5e0d16"), 2.0)
			fx += maxf(5.0, cw / 9.0)
	tb.draw_rect(Rect2(op.position.x - 10, op.position.y - 12, op.size.x + 20, 14), Color("#6e1019"))
	tb._tx(Vector2(pr.end.x - 12, pr.position.y + 15), st, Mk.font_b, 14, AMBER, 2)
	key(tb, "b:cur:open", Rect2(66, 312, 160, 58), "열기", GREEN if a.curtain_to == 0.0 and a.curtain > 0.0 else OFF, 19)
	key(tb, "b:cur:stop", Rect2(244, 312, 160, 58), "멈춤", OFF, 19)
	key(tb, "b:cur:close", Rect2(422, 312, 160, 58), "닫기", AMBER if a.curtain_to == 1.0 and a.curtain < 1.0 else OFF, 19)
	key(tb, "b:air", Rect2(66, 392, 516, 66), "공연 중 등 · " + ("켜짐" if a.on_air else "꺼짐"), RED if a.on_air else OFF, 19, "로비 문 위와 부조종실 문 위")
	plate(tb, Rect2(44, 498, 560, 364), "안내 방송")
	key(tb, "b:annstop", Rect2(470, 508, 112, 32), "방송 멈춤", OFF, 14)
	for k in Aud.ANN.size():
		var line := str(Aud.ANN[k][1])
		key(tb, "b:ann:%d" % k, Rect2(66, 552 + k * 60, 516, 52), str(Aud.ANN[k][0]), AMBER if a.ann == k else OFF, 17, line.left(26) + ("…" if line.length() > 26 else ""))
	plate(tb, Rect2(620, 104, 936, 610), "믹서")
	for i in Aud.CH.size():
		var k: String = Aud.CH[i]
		var x := 640.0 + i * 228.0
		meter(tb, Rect2(x + 4, 232, 40, 380), a.meter(k))
		fader(tb, "b:mx:" + k, Rect2(x + 58, 138, 150, 482), float(a.ch[k]), str(Aud.CH_NAMES[i]), Color("#d65046") if k == "main" else Color("#cfd3d8"), true)
		key(tb, "b:on:" + k, Rect2(x + 6, 640, 202, 52), "켜짐" if a.ch_on[k] else "꺼짐 (MUTE)", GREEN if a.ch_on[k] else RED, 17)
		if i < 3:
			tb.draw_line(Vector2(x + 220, 140), Vector2(x + 220, 694), Color(0, 0, 0, 0.45), 2.0)
	plate(tb, Rect2(620, 726, 936, 136), "배경 음악 · %s (반복)" % a.piece_name())
	key(tb, "b:play", Rect2(644, 762, 170, 80), "재생", GREEN if a.bgm_on else OFF, 22)
	key(tb, "b:stop", Rect2(828, 762, 170, 80), "정지", OFF, 22)
	key(tb, "b:nextpiece", Rect2(1012, 762, 182, 80), "다음 곡", OFF, 22)
	var bp := a.bgm_pos()
	digits(tb, Rect2(1200, 768, 140, 46), "%d:%02d" % [int(bp.x) / 60, int(bp.x) % 60], VFD, 20)
	var br := Rect2(1350, 784, 178, 14)
	tb._rr(br, Color("#050607"), 3)
	if bp.y > 0.0:
		tb._rr(Rect2(br.position, Vector2(br.size.x * bp.x / bp.y, br.size.y)), GREEN, 3)
	printed(tb, Vector2(1350, 822), "길이 %d:%02d" % [int(bp.y) / 60, int(bp.y) % 60], DIM, 0, 13)


# --- 누르기 · 끌기 · 키 --------------------------------------------------------------------------------

## Tablet._press보다 먼저 (b:로 시작하는 것만)
static func press(tb: Tablet, id: String) -> bool:
	if not id.begins_with("b:"):
		return false
	var a := aud(tb)
	var p := id.split(":")
	var arg := p[2] if p.size() > 2 else ""
	var n := int(arg) if arg.is_valid_int() else 0
	match p[1]:
		"stagebank":
			tb.set_meta("stage_bank", not bool(tb.get_meta("stage_bank", false)))
		"venue":
			a.fl.fx_use("fx:venue:%d" % n)
		"pgm":
			a.cut_to(n)
			a.crew.call("manual")
		"pvw":
			a.preview(n)
			a.crew.call("manual")
		"cut":
			a.cut()
			a.crew.call("manual")
		"auto", "tbar":
			a.auto()
			a.crew.call("manual")
		"autod":
			a.crew.call("set_auto", not bool(a.crew.get("auto_dir")))
		"efx":
			a.crew.call("set_fx", n)
		"efs":
			a.crew.set("fx_spd", (int(a.crew.get("fx_spd")) + 1) % 3)
		"free":
			var fc: Dictionary = a.cams[a.sel_cam]
			if fc.has("man"):
				fc.hold = 0.0
				fc.next = 0.0
		"rate":
			a.rate = RATES[n]
		"ftb":
			a.set_ftb()
		"aux":
			a.set_aux(n)
		"cam":
			a.pick_cam(n)
		"ic":
			a.intercom_call(n)
		"icmsg":
			a.intercom_send(n)
		"srcpage":
			a.src_page = (a.src_page + 1) % 4
		"campage":
			a.cam_page = (a.cam_page + 1) % 4
		"ptz":
			a.ptz = DIRS[arg]
			a.ptz_t = 0.15
		"joy", "home":
			a.goto_home()
		"spd":
			a.ptz_speed = n
		"pre":
			a.goto_preset(n)
		"store":
			a.store = not a.store
		"topvw":
			a.preview(a.sel_cam)
			a.crew.call("manual")
		"topgm":
			a.cut_to(a.sel_cam)
			a.crew.call("manual")
		"fd":
			a.set_level(arg, 0.0 if float(a.lv[arg]) > 0.5 else 1.0)
		"go":
			a.go_cue(1)
		"back":
			a.go_cue(-1)
		"cyc":
			a.set_cyc(n)
		"pin":
			a.set_pin(n)
		"bo":
			a.set_bo()
		"cur":
			if arg == "stop":
				a.curtain_to = a.curtain
			else:
				a.curtain_go(1.0 if arg == "close" else 0.0)
		"air":
			a.set_air(not a.on_air)
		"ann":
			a.announce(n)
		"annstop":
			a.ann_stop()
		"mx":
			a.ch[arg] = 0.0 if float(a.ch[arg]) > 0.4 else 0.75
		"on":
			a.ch_on[arg] = not bool(a.ch_on[arg])
		"now":
			var said := str(a.shows.call("start_now", [0, 1]))
			var m := a.fl.get_parent()
			if said != "" and m.get("hud") != null:
				m.hud.toast_msg(said, 4.0)
		"play":
			a.play_bgm(true)
		"stop":
			a.play_bgm(false)
		"nextpiece":
			a.next_piece()
	Sfx.play("click", -6.0)
	return true


## 마우스 · 터치: 페이더 · T바 · 조이스틱은 끌고, 카메라 방향 버튼은 누르고 있는 동안
static func input(tb: Tablet, e: InputEvent) -> bool:
	var a := aud(tb)
	if a == null:
		return false
	var drag := str(tb.get_meta("drag", ""))
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			var id := tb._at(mb.position)
			if id.begins_with("b:fd:") or id.begins_with("b:mx:") or id == "b:tbar" or id == "b:joy":
				tb.set_meta("drag", id)
				tb._cur = id
				_drag(tb, a, id, mb.position)
				return true
			if id.begins_with("b:ptz:"):
				tb.set_meta("hold", id)
				tb._cur = id
				Sfx.play("click", -8.0)
				return true
		elif drag != "" or str(tb.get_meta("hold", "")) != "":
			tb.set_meta("drag", "")
			tb.set_meta("hold", "")
			tb.set_meta("joy", Vector2.ZERO)
			return true
	elif e is InputEventMouseMotion and drag != "":
		_drag(tb, a, drag, (e as InputEventMouseMotion).position)
		return true
	return false


static func _drag(tb: Tablet, a: Aud, id: String, pos: Vector2) -> void:
	for h: Array in tb._hits:
		if str(h[0]) != id:
			continue
		var r: Rect2 = h[1]
		var lp: Vector2 = (h[2] as Transform2D).affine_inverse() * pos
		if id == "b:joy":
			var j := (lp - r.get_center()) / (r.size.x / 2.0)
			tb.set_meta("joy", j.limit_length(1.0))
			return
		if id == "b:tbar":
			a.crew.call("manual")
			if a.tbar(clampf((lp.y - r.position.y - 18.0) / (r.size.y - 36.0), 0.0, 1.0)):
				tb.set_meta("drag", "")
			return
		var top := r.position.y + 92.0
		var bot := r.end.y - 22.0
		var v := clampf((bot - lp.y) / (bot - top), 0.0, 1.0)
		if id.begins_with("b:fd:"):
			a.set_level(id.substr(5), v)
		else:
			a.ch[id.substr(5)] = v
		return


## 키보드 (Tablet._input에서 먼저): 고른 페이더 · T바는 위 아래 키로, Space는 GO · AUTO, 카메라 화면의 W A S D Q E
static func key_in(tb: Tablet, e: InputEvent, k: Key) -> bool:
	var a := aud(tb)
	if a == null:
		return false
	if tb.tab == 14 and k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E]:
		return true
	var cur := tb._cur
	if cur.begins_with("b:fd:") or cur.begins_with("b:mx:") or cur == "b:tbar":
		var d := 0.0
		if e.is_action_pressed("ui_up", true):
			d = 0.05
		elif e.is_action_pressed("ui_down", true):
			d = -0.05
		if d != 0.0:
			if cur == "b:tbar":
				a.tbar(a.mix - d)
			elif cur.begins_with("b:fd:"):
				a.set_level(cur.substr(5), float(a.lv[cur.substr(5)]) + d)
			else:
				a.ch[cur.substr(5)] = clampf(float(a.ch[cur.substr(5)]) + d, 0.0, 1.0)
			Sfx.play("tick", -10.0)
			return true
	if k == KEY_SPACE and not e.is_echo() and tb.tab in [13, 15]:
		press(tb, "b:go" if tb.tab == 15 else "b:auto")
		return true
	return false


## 매 프레임 (Tablet._process): 누르고 있는 카메라 방향 · 조이스틱 · W A S D Q E
static func tick(tb: Tablet) -> void:
	var a := aud(tb)
	if a == null:
		return
	a.desk_t = 0.3
	var d := Vector3.ZERO
	var h := str(tb.get_meta("hold", ""))
	if h.begins_with("b:ptz:"):
		d = DIRS[h.substr(6)]
	var j: Vector2 = tb.get_meta("joy", Vector2.ZERO)
	if str(tb.get_meta("drag", "")) == "b:joy" and j.length() > 0.12:
		d += Vector3(j.x, -j.y, 0.0)
	if tb.tab == 14:
		d += Vector3(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)),
			float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q)))
	if d != Vector3.ZERO:
		a.ptz = d.clamp(-Vector3.ONE, Vector3.ONE)
		a.ptz_t = 0.1
