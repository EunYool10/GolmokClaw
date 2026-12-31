extends RefCounted

static func desk(tb):
	return tb.main().floors.aud.desk

static func button(tb, id: String, rect: Rect2, label: String, active := false) -> void:
	tb._rr(rect, Color("#dceafb") if active else Color("#f2f4f7"), 6)
	tb._tx(rect.get_center(), label, Mk.font_b, 18, Color("#245ca5") if active else Color("#263341"), 1)
	tb._hit(id, rect)

static func draw(tb) -> void:
	var d = desk(tb)
	tb._frame()
	tb.draw_rect(Rect2(260, 100, 1080, 650), Color("#ffffff"))
	tb._tx(Vector2(290, 135), "골목 문화회관 안내 데스크", Mk.font_b, 24, Color("#253448"))
	for i in 5:
		button(tb, "i:page:%d" % i, Rect2(288 + i * 207, 160, 196, 44), d.APP_NAMES[i], d.ui_page == i)
	var lines: Array = d.ui_lines()
	for i in mini(lines.size(), 10):
		var r := Rect2(290, 225 + i * 40, 1022, 37)
		tb.draw_rect(r, Color("#e8f1ff") if i == d.ui_row else Color("#f5f7fa") if i % 2 == 0 else Color.WHITE)
		tb._tx(Vector2(r.position.x + 14, r.position.y + 23), str(lines[i]), Mk.font_b, 19, Color("#263341"))
		tb._hit("i:row:%d" % i, r)
	if lines.is_empty():
		tb._tx(Vector2(304, 248), "오늘은 아직 맡은 물건이 없어요", Mk.font_b, 19, Color("#566779"))
	var actions: Array = d.ui_actions()
	for i in actions.size():
		button(tb, "i:action:%d" % i, Rect2(290 + i * 248, 655, 234, 48), str(actions[i]))
	tb._tx(Vector2(290, 730), d.ui_note, Mk.font_b, 16, Color("#566779"))
	button(tb, "close", Rect2(1160, 112, 130, 34), "닫기")

static func press(tb, id: String) -> bool:
	if not id.begins_with("i:"):
		return false
	var d = desk(tb)
	var p := id.split(":")
	if p.size() < 3:
		return true
	var n := int(p[2])
	match p[1]:
		"page":
			d.ui_page = clampi(n, 0, 4)
			d.ui_row = 0
			d.ui_note = ""
		"row":
			d.ui_row = n
		"action":
			d.ui_action(n)
	Sfx.play("click", -7.0)
	return true
