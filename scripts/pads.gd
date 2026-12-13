class_name Pads
extends Gear
## 1.15: two more pieces of equipment you use by hand, drawn like the radio and the announcement desk
## (gear.gd). "tel": the wall phone taken off the hook, with the number card or, during a call, the
## memo of what was said; "wxctl": the weather controller on the 상황실 wall. The controller's screen
## on the wall itself is one of these too (wall = true).

const PAPER := Color("#f6f2e6")
const RULE := Color("#cfd9df")
const BLUE := Color("#2867b8")
const SCR := Rect2(268, 116, 1064, 610)

## Set on the one in the wall: draws only the controller's screen, for this shop.
var wall := false
var fl: Floors


func open(k: String) -> void:
	super(k)
	if k == "wxctl":
		sel = maxi(0, Wx.KINDS.find(_floors().weather))


func _floors() -> Floors:
	return fl if fl != null else hud.get_parent().floors


func _tel() -> Tel:
	return hud.get_parent().tel


func _process(dt: float) -> void:
	if wall or not is_visible_in_tree():
		return
	_t += dt
	_down_t = maxf(0.0, _down_t - dt)
	if kind == "tel" or _down_t > 0.0 or fmod(_t, 0.25) < dt:
		queue_redraw()


func _press(id: String) -> void:
	_down = id
	_down_t = 0.14
	if id == "close":
		if kind == "wxctl":
			Sfx.play("click")
		hud.act.emit("resume")
	elif id.begins_with("wx:"):
		sel = int(id.substr(3))
		Sfx.play("click")
		hud.get_parent().set_weather(Wx.KINDS[sel])
	elif id == "real":
		Sfx.play("click")
		hud.get_parent().set_weather("")
	elif id.begins_with("k:"):
		_tel().key(id.substr(2))
	elif id.begins_with("ext:"):
		_tel().dial_ext(int(id.substr(4)))
	elif id.begins_with("say:"):
		_tel().say(int(id.substr(4)))
	elif id == "mic":
		_tel().toggle_mic()
	queue_redraw()


func _move(d: int) -> void:
	if kind == "wxctl":
		sel = posmod(sel + d, Wx.KINDS.size())
		Sfx.play("tick", -8.0)
		queue_redraw()


func _input(e: InputEvent) -> void:
	if wall or not is_visible_in_tree() or not e.is_pressed() or e is InputEventMouse or e is InputEventScreenTouch:
		return
	var key := (e as InputEventKey).physical_keycode if e is InputEventKey else KEY_NONE
	var used := true
	if kind == "wxctl":
		if e.is_action_pressed("ui_left", true):
			_move(-1)
		elif e.is_action_pressed("ui_right", true):
			_move(1)
		elif e.is_action_pressed("ui_up", true):
			_move(-4)
		elif e.is_action_pressed("ui_down", true):
			_move(4)
		elif e.is_action_pressed("ui_accept") and not e.is_echo():
			_press("wx:%d" % sel)
		elif key == KEY_R and not e.is_echo():
			_press("real")
		else:
			used = false
	else:
		var t := _tel()
		var num := -1
		if key >= KEY_0 and key <= KEY_9:
			num = key - KEY_0
		elif key >= KEY_KP_0 and key <= KEY_KP_9:
			num = key - KEY_KP_0
		if e.is_echo():
			used = num >= 0
		elif num >= 0:
			_press(("say:%d" % (num - 1)) if t.st == "talk" else ("k:%d" % num))
		elif key == KEY_BACKSPACE and t.st == "dial":
			t.erase()
		elif key == KEY_M and t.st == "talk":
			_press("mic")
		else:
			used = false
	if used:
		get_viewport().set_input_as_handled()


func _draw() -> void:
	_hits.clear()
	if wall:
		_xf = Transform2D(0.0, -SCR.position)
		draw_set_transform_matrix(_xf)
		_wx_screen()
	elif kind == "wxctl":
		_draw_wx()
	elif kind == "tel":
		_draw_tel()


# --- 날씨 제어기 -------------------------------------------------------------------------------------

func _draw_wx() -> void:
	_frame()
	_rr(Rect2(226, 76, 1148, 764), Color("#c9c6bd"), 30, 0, Color.BLACK, 30)
	_rr(Rect2(226, 72, 1148, 762), Color("#eeece5"), 30, 2, Color("#d7d4cb"))
	_rr(SCR.grow(10), Color("#2a2d30"), 12)
	_wx_screen()
	_tx(Vector2(280, 784), "날씨 제어기", Mk.font_b, 28, INK)
	_tx(Vector2(424, 786), "골목 뽑기방 3층 상황실", Mk.font_b, 18, Color("#77756c"))
	draw_circle(Vector2(1130, 785), 6.0, Color("#2fa860"))
	_tx(Vector2(1146, 786), "전원", Mk.font_b, 17, Color("#55544e"))
	_key("close", Rect2(1214, 760, 112, 50), "닫기", Color("#3c3f42"), Color("#f1f2f0"), 20)
	_tx(Vector2(868, 786), "누르면 바로 바뀌어요" if Save.mobile() else "방향키 고르기    Enter 바꾸기    R 실제 날씨    Esc 닫기", Mk.font_b, 16, Color("#8b897f"), 1)


## What the controller's own screen shows: the street's weather now on the left, the twelve to pick
## from on the right.
func _wx_screen() -> void:
	var f := _floors()
	var ink := Color("#1b242c")
	var muted := Color("#6d7780")
	draw_rect(SCR, Color("#fafaf8"))
	var day: bool = f.phase == "day" or f.phase == "dawn"
	var lx := SCR.position.x + 178.0
	_tx(Vector2(lx, 152), "지금 골목", Mk.font_b, 22, muted, 1)
	Wx.icon(self, Vector2(lx, 278), 92.0, f.weather, day, Color("#fafaf8"))
	_tx(Vector2(lx, 414), Wx.title(f.weather), Mk.font_b, 44, ink, 1)
	_tx(Vector2(lx, 458), "직접 고른 날씨" if f.wx_pick != "" else "실제 날씨", Mk.font_b, 21, BLUE if f.wx_pick != "" else muted, 1)
	draw_line(Vector2(SCR.position.x + 34, 496), Vector2(SCR.position.x + 322, 496), Color("#dfe3e6"), 2.0)
	_tx(Vector2(SCR.position.x + 36, 528), "실제 날씨", Mk.font_b, 19, muted)
	var real := Wx.title(f.real_weather)
	if f.live:
		real += "  %d°" % roundi(f.temp)
	_tx(Vector2(SCR.position.x + 320, 528), real, Mk.font_b, 21, ink, 2)
	_tx(Vector2(SCR.position.x + 36, 562), "받은 곳", Mk.font_b, 19, muted)
	_tx(Vector2(SCR.position.x + 320, 562), (f.wx_place if f.wx_place != "" else "우리 동네") if f.live else "아직 못 받음", Mk.font_b, 21, ink, 2)
	var rb := Rect2(SCR.position.x + 34, 620, 288, 72)
	var follow := f.wx_pick == ""
	_rr(rb, BLUE if follow else (Color("#e9eef4") if _hover == "real" else Color("#ffffff")), 8, 2, BLUE if follow else Color("#b9c3cc"))
	_tx(rb.get_center(), "실제 날씨 따르는 중" if follow else "실제 날씨 따르기", Mk.font_b, 23, Color.WHITE if follow else ink, 1)
	_hit("real", rb)
	draw_line(Vector2(SCR.position.x + 356, SCR.position.y), Vector2(SCR.position.x + 356, SCR.end.y), Color("#dfe3e6"), 2.0)
	for i in Wx.KINDS.size():
		var k: String = Wx.KINDS[i]
		var r := Rect2(SCR.position.x + 378 + (i % 4) * 169, SCR.position.y + 20 + floorf(i / 4.0) * 193, 157, 183)
		var id := "wx:%d" % i
		var on: bool = k == f.weather
		var picked: bool = on and f.wx_pick != ""
		_rr(r, Color("#e3eefb") if on else (Color("#f0f2f3") if _hover == id else Color.WHITE), 8, 4 if picked else 2, BLUE if on else (Color("#8c98a3") if i == sel and not wall else Color("#d5dbe0")))
		Wx.icon(self, r.position + Vector2(78.5, 74), 45.0, k, day, Color("#e3eefb") if on else Color.WHITE)
		_tx(r.position + Vector2(78.5, 154), Wx.title(k), Mk.font_b, 23, BLUE if on else ink, 1)
		_hit(id, r)


# --- 내선 전화 -----------------------------------------------------------------------------------------

func _draw_tel() -> void:
	var t := _tel()
	var mob := Save.mobile()
	_frame()
	# the body on the wall
	_rr(Rect2(250, 92, 690, 720), Color("#bdb8ab"), 40, 0, Color.BLACK, 30)
	_rr(Rect2(250, 86, 690, 718), Color("#dedace"), 40, 2, Color("#c8c3b5"))
	draw_line(Vector2(292, 92), Vector2(898, 92), Color(1, 1, 1, 0.65), 3.0)
	# the empty cradle on the left, its hook up
	_rr(Rect2(286, 130, 148, 626), Color("#c4bfb1"), 26, 2, Color("#aaa598"))
	for y: float in [226.0, 660.0]:
		draw_circle(Vector2(360, y), 56.0, Color("#a9a497"))
		draw_circle(Vector2(360, y + 3), 50.0, Color("#33363a"))
		draw_circle(Vector2(360, y + 3), 34.0, Color("#26292c"))
	_rr(Rect2(338, 302, 44, 34), Color("#2a2d30"), 6)
	_rr(Rect2(342, 298, 36, 26), Color("#4a4e53"), 5)
	# display
	_rr(Rect2(466, 130, 440, 156), Color("#2d3034"), 10)
	var lcd := Rect2(478, 142, 416, 132)
	_rr(lcd, Color("#c5d1c6"), 4)
	var ink := Color("#1a251e")
	_tx(Vector2(492, 162), "내선 %s" % (Tel.EXT[t.me][0] if t.me >= 0 else "---"), Mk.dot_b, 19, ink)
	_tx(Vector2(880, 162), Tel.EXT[t.me][1] if t.me >= 0 else "", Mk.dot, 19, Color(ink, 0.8), 2)
	draw_line(Vector2(488, 178), Vector2(884, 178), Color(ink, 0.4), 1.5)
	var big := ""
	var small := ""
	match t.st:
		"idle":
			big = "번호를 누르세요"
			small = "세 자리 내선 번호"
		"dial":
			big = "  ".join(Array((t.digits + "___").substr(0, 3).split("")))
			small = "거는 중" if t.digits.length() == 3 else "번호 누르는 중"
		"out":
			big = "%s  %s" % [Tel.EXT[t.other][0], t.place_name(t.other)]
			small = "신호 가는 중" + ".".repeat(1 + int(fmod(_t * 2.0, 3.0)))
		"talk":
			var s := int(Comms._now() - t.talk_from)
			big = t.who()
			small = "통화 중  %d:%02d" % [s / 60, s % 60]
		"busy":
			big = "통화 중이에요"
			small = "잠시 뒤에 다시 걸어 주세요"
		"none":
			big = "없는 번호예요"
			small = "번호 표를 보고 다시 눌러 주세요"
		"ended":
			big = "통화가 끝났어요"
			small = "통화 시간  %d:%02d" % [int(t.talk_len) / 60, int(t.talk_len) % 60]
	var px := 34
	while px > 20 and Mk.dot_b.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 390.0:
		px -= 1
	_tx(Vector2(686, 212), big, Mk.dot_b, px, ink, 1)
	_tx(Vector2(686, 252), small, Mk.dot, 20, Color(ink, 0.85), 1)
	# keys
	var names := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]
	for i in 12:
		var r := Rect2(466 + (i % 3) * 151, 312 + floorf(i / 3.0) * 88.0, 138, 74)
		var id := "k:" + str(names[i])
		_rr(Rect2(r.position + Vector2(0, 5), r.size), Color("#a39e90"), 14)
		if _is_down(id):
			r.position.y += 4
		_rr(r, Color("#fbfaf6") if _hover == id else Color("#f1eee5"), 14, 1, Color("#cbc6b8"))
		_tx(r.get_center(), str(names[i]), Mk.font_b, 34, Color("#22262a"), 1)
		_hit(id, Rect2(r.position - Vector2(6, 6), r.size + Vector2(12, 14)))
	# hang up
	var hr := Rect2(466, 672, 440, 78)
	_rr(Rect2(hr.position + Vector2(0, 5), hr.size), Color("#7c241d"), 14)
	if _is_down("close"):
		hr.position.y += 4
	_rr(hr, Color("#cf4436") if _hover == "close" else Color("#bd382c"), 14)
	_tx(hr.get_center(), "수화기 내려놓기", Mk.font_b, 26, Color.WHITE, 1)
	_hit("close", hr)
	# the handset in your hand, its cord back to the body
	var cord := PackedVector2Array()
	for i in 260:
		var u := i / 259.0
		var c := Vector2(340, 800).lerp(Vector2(96, 760), u) + Vector2(0, sin(u * PI) * 150.0)
		var a := u * TAU * 24.0
		cord.append(c + Vector2(cos(a) * 11.0, sin(a) * 15.0))
	draw_polyline(cord, Color("#8f8a7c"), 7.0, true)
	draw_polyline(cord, Color("#cdc8ba"), 4.0, true)
	_frame(Vector2(112, 480), 0.1)
	_rr(Rect2(-44, -270, 88, 560), Color("#bdb8aa"), 40, 0, Color.BLACK, 18)
	_rr(Rect2(-42, -274, 78, 556), Color("#e9e5da"), 38)
	for y: float in [-226.0, 232.0]:
		_rr(Rect2(-62, y - 62, 124, 124), Color("#e9e5da"), 44, 2, Color("#cfcabd"))
		draw_circle(Vector2(0, y), 40.0, Color("#34373b"))
		for q in 7:
			var d := Vector2.ZERO if q == 0 else Vector2.from_angle(q * PI / 3.0) * 20.0
			draw_circle(Vector2(0, y) + d, 5.0, Color("#15171a"))
	if t.st == "talk":
		_memo(t, mob)
	else:
		_card(t, mob)


## The number card: five phones, yours marked.
func _card(t: Tel, mob: bool) -> void:
	_frame(Vector2(1256, 440), 0.012)
	var w := 480.0
	var h := 620.0
	_rr(Rect2(-w / 2.0, -h / 2.0, w, h), PAPER, 6, 0, Color.BLACK, 18)
	_rr(Rect2(-40, -h / 2.0 - 16, 80, 34), Color(0.93, 0.9, 0.78, 0.8), 2)
	_tx(Vector2(-w / 2.0 + 34, -h / 2.0 + 66), "내선 번호", Mk.font_b, 36, INK)
	_tx(Vector2(w / 2.0 - 34, -h / 2.0 + 70), "눌러서 걸기", Mk.font_b, 18, Color("#7d776a"), 2)
	draw_line(Vector2(-w / 2.0 + 30, -h / 2.0 + 100), Vector2(w / 2.0 - 30, -h / 2.0 + 100), INK, 2.5)
	for i in Tel.EXT.size():
		var y := -h / 2.0 + 142.0 + i * 70.0
		var id := "ext:%d" % i
		var mine := i == t.me
		if _hover == id and not mine:
			draw_rect(Rect2(-w / 2.0 + 24, y - 32, w - 48, 64), Color(0, 0, 0, 0.05))
		_tx(Vector2(-w / 2.0 + 40, y), str(Tel.EXT[i][0]), Mk.font_b, 34, Color("#a9a596") if mine else BLUE)
		_tx(Vector2(-w / 2.0 + 140, y), str(Tel.EXT[i][1]), Mk.font_b, 28, Color("#a9a596") if mine else INK)
		if mine:
			_tx(Vector2(w / 2.0 - 40, y), "여기", Mk.font_b, 20, Color("#a9a596"), 2)
		else:
			_hit(id, Rect2(-w / 2.0 + 20, y - 34, w - 40, 68))
		draw_line(Vector2(-w / 2.0 + 30, y + 35), Vector2(w / 2.0 - 30, y + 35), Color("#d9d3c2"), 1.5)
	var ny := h / 2.0 - 92.0
	_tx(Vector2(-w / 2.0 + 36, ny), "아무도 없으면 근무 중인 사람이 받아요.", Mk.font_b, 19, Color("#5d584c"))
	_tx(Vector2(-w / 2.0 + 36, ny + 34), "같이 놀 때는 친구가 받을 수도 있어요.", Mk.font_b, 19, Color("#5d584c"))
	if not mob:
		_tx(Vector2(-w / 2.0 + 36, h / 2.0 + 34), "숫자 키로 걸기      Esc 내려놓기", Mk.font_b, 19, Color("#e9e7df"))


## During a call: what was said so far on ruled paper, and six things to say.
func _memo(t: Tel, mob: bool) -> void:
	_frame(Vector2(1256, 450), 0.0)
	var w := 560.0
	var h := 740.0
	var x0 := -w / 2.0 + 34.0
	_rr(Rect2(-w / 2.0, -h / 2.0, w, h), PAPER, 6, 0, Color.BLACK, 18)
	_rr(Rect2(-w / 2.0, -h / 2.0, w, 18), Color("#3a6d8c"), 3)
	_tx(Vector2(x0, -h / 2.0 + 56), "통화 메모", Mk.font_b, 30, INK)
	_tx(Vector2(w / 2.0 - 34, -h / 2.0 + 60), t.who(), Mk.font_b, 20, Color("#7d776a"), 2)
	for k in 9:
		var ly := -h / 2.0 + 88.0 + k * 33.0
		draw_line(Vector2(-w / 2.0 + 24, ly), Vector2(w / 2.0 - 24, ly), RULE, 1.5)
	var rows: Array = []
	for k in range(t.log.size() - 1, -1, -1):
		var en: Array = t.log[k]
		var ls := _wrap_px(str(en[1]), Mk.font_b, 21, w - 160.0)
		for j in range(ls.size() - 1, -1, -1):
			rows.append([ls[j], bool(en[0]), j == 0, k == t.log.size() - 1])
		if rows.size() >= 8:
			break
	rows = rows.slice(0, 8)
	rows.reverse()
	for k in rows.size():
		var rw: Array = rows[k]
		var y := -h / 2.0 + 105.0 + k * 33.0
		var col := Color("#1f5f9c") if bool(rw[1]) else INK
		if bool(rw[2]):
			_tx(Vector2(x0, y), "나" if bool(rw[1]) else "상대", Mk.font_b, 18, Color(col, 0.75))
		_tx(Vector2(x0 + 62, y), str(rw[0]), Mk.font_b, 21, Color(col, 1.0 if bool(rw[3]) else 0.72))
	if t.log.is_empty():
		_tx(Vector2(x0, -h / 2.0 + 105), "연결됐어요", Mk.font_b, 21, Color("#8b8678"))
	var wait: bool = t.peer == 0 and (not t._reply.is_empty() or t._say.playing)
	for i in Tel.LINES.size():
		var y := -h / 2.0 + 396.0 + i * 46.0
		var id := "say:%d" % i
		if _hover == id and not wait:
			draw_rect(Rect2(-w / 2.0 + 22, y - 22, w - 44, 44), Color(0, 0, 0, 0.06))
		var c := Color(INK, 0.4) if wait else INK
		draw_arc(Vector2(x0 + 16, y), 15.0, 0, TAU, 28, c, 2.0, true)
		_tx(Vector2(x0 + 16, y), str(i + 1), Mk.font_b, 18, c, 1)
		_tx(Vector2(x0 + 48, y), str(Tel.LINES[i]), Mk.font_b, 24, c)
		_hit(id, Rect2(-w / 2.0 + 20, y - 23, w - 40, 46))
	var fy := h / 2.0 - 32.0
	if t.peer > 0:
		var mr := Rect2(x0 - 4, fy - 24, w - 60, 46)
		_rr(mr, Color("#bd382c") if t.mic else Color("#33414b"), 8)
		_tx(mr.get_center(), "마이크로 말하는 중 · 눌러서 끄기" if t.mic else "마이크로 직접 말하기", Mk.font_b, 20, Color.WHITE, 1)
		_hit("mic", mr)
	else:
		_tx(Vector2(x0, fy), "말할 것을 눌러 주세요" if mob else "숫자 1~6 말하기      Esc 끊기", Mk.font_b, 18, Color("#8b8678"))
