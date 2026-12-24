class_name Pads
extends Gear
## 1.15: two more pieces of equipment you use by hand, drawn like the radio and the announcement desk
## (gear.gd). "tel": the wall phone taken off the hook, with the number card or, during a call, the
## memo of what was said; "wxctl": the weather controller on the 상황실 wall. The controller's screen
## on the wall itself is one of these too (wall = true). 1.16.0: "hvac", the panel for every air conditioner
## and exhaust fan, and a line on the memo where you write what you want to say.

const PAPER := Color("#f6f2e6")
const RULE := Color("#cfd9df")
const BLUE := Color("#2867b8")
const SCR := Rect2(268, 116, 1064, 610)

## Set on the one in the wall: draws only the controller's screen, for this shop.
var wall := false
var fl: Floors
## 화살표로 고르고 있는 칸 (hvac), 통화 중에 글을 쓰는 칸
var _cur := ""
## 운영 컴퓨터(ops)의 화면: 0 환풍기, 1 손님, 2 운영진
var tab := 0


func open(k: String) -> void:
	super(k)
	_cur = ""
	if k == "wxctl":
		sel = maxi(0, Wx.KINDS.find(_floors().weather))


func close() -> void:
	super()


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
	if _edit != null and _edit.visible and not (kind == "tel" and _tel().st == "talk" and _tel().peer == 0):
		_edit.visible = false
		_edit.unfocus()


func _press(id: String) -> void:
	_down = id
	_down_t = 0.14
	if id == "close":
		if kind != "tel":
			Sfx.play("click")
		hud.act.emit("resume")
	elif id.begins_with("ac:") or id.begins_with("v:") or id.begins_with("lamp:"):
		_cur = id
		_floors().hvac.press(id)
	elif kind == "ops" and _ops_press(id):
		_cur = id
	elif id == "send":
		_send_words()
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


## hvac: the nearest button that way.
func _step(d: Vector2) -> void:
	var from := Rect2()
	for h in _hits:
		if str(h[0]) == _cur:
			from = h[1]
	var best := ""
	var bd := 1e9
	for h in _hits:
		var id := str(h[0])
		if id == _cur or id == "close":
			continue
		if _cur == "":
			best = id
			break
		var v: Vector2 = (h[1] as Rect2).get_center() - from.get_center()
		var along := v.dot(d)
		var off := absf(v.dot(Vector2(d.y, d.x)))
		if along < 12.0 or off > along * 2.5 + 30.0:
			continue
		var cost := along + off * 2.2
		if cost < bd:
			bd = cost
			best = id
	if best != "":
		_cur = best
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
	elif kind == "ops" and key >= KEY_1 and key <= KEY_3 and not e.is_echo():
		_press("tab:%d" % (key - KEY_1))
	elif kind in ["hvac", "ops"]:
		if e.is_action_pressed("ui_left", true):
			_step(Vector2.LEFT)
		elif e.is_action_pressed("ui_right", true):
			_step(Vector2.RIGHT)
		elif e.is_action_pressed("ui_up", true):
			_step(Vector2.UP)
		elif e.is_action_pressed("ui_down", true):
			_step(Vector2.DOWN)
		elif e.is_action_pressed("ui_accept") and _cur != "" and (not e.is_echo() or ":step:" in _cur):
			_press(_cur)
		else:
			used = false
	elif _edit != null and _edit.visible and _edit.focused():
		# while a line is being written every key belongs to it, but Esc puts the pen down first
		if key == KEY_ESCAPE or e.is_action_pressed("menu") and not (e is InputEventKey):
			_edit.unfocus()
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
		elif key == KEY_M and t.st == "talk" and t.peer > 0:
			_press("mic")
		elif (key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_T) and t.st == "talk" and t.peer == 0 and _edit != null and not e.is_echo():
			_edit.focus()
		else:
			used = false
	if used:
		get_viewport().set_input_as_handled()


func _draw() -> void:
	_hits.clear()
	if wall:
		_xf = Transform2D(0.0, -SCR.position)
		draw_set_transform_matrix(_xf)
		if kind == "hvac":
			_hv_screen()
		else:
			_wx_screen()
	elif kind == "wxctl":
		_draw_wx()
	elif kind == "hvac":
		_draw_hv()
	elif kind == "ops":
		_draw_ops()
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


# --- 냉난방 · 환기 -----------------------------------------------------------------------------------

func _draw_hv() -> void:
	_frame()
	_rr(Rect2(226, 76, 1148, 764), Color("#c9c6bd"), 30, 0, Color.BLACK, 30)
	_rr(Rect2(226, 72, 1148, 762), Color("#eeece5"), 30, 2, Color("#d7d4cb"))
	_rr(SCR.grow(10), Color("#2a2d30"), 12)
	_hv_screen()
	_tx(Vector2(280, 784), "냉난방 · 환기", Mk.font_b, 28, INK)
	_tx(Vector2(456, 786), "골목 뽑기방 3층 상황실", Mk.font_b, 18, Color("#77756c"))
	draw_circle(Vector2(1130, 785), 6.0, Color("#2fa860"))
	_tx(Vector2(1146, 786), "전원", Mk.font_b, 17, Color("#55544e"))
	_key("close", Rect2(1214, 760, 112, 50), "닫기", Color("#3c3f42"), Color("#f1f2f0"), 20)
	if not Save.mobile():
		_tx(Vector2(880, 786), "방향키 고르기    Enter 누르기    Esc 닫기", Mk.font_b, 16, Color("#8b897f"), 1)


## One button of the panel's screen.
func _hb(id: String, r: Rect2, s: String, on: bool, live := true, px := 20) -> void:
	var c := BLUE if on and live else (Color("#aab4bd") if on else (Color("#e9eef4") if _hover == id else Color.WHITE))
	if _is_down(id):
		c = c.darkened(0.08)
	var pick := id == _cur and not wall
	_rr(r, c, 6, 4 if pick else 2, Color("#e08a1e") if pick else (c if on else Color("#c3ccd4")))
	_tx(r.get_center(), s, Mk.font_b, px, Color.WHITE if on else (Color("#1b242c") if live else Color("#97a1aa")), 1)
	_hit(id, r)


## The panel's own screen: a table of the six air conditioners with a row for all of them on top, under it the
## four exhaust fans and the lights of the alley's shops.
func _hv_screen() -> void:
	draw_rect(SCR, Color("#fafaf8"))
	var hv := _floors().hvac
	if hv == null:
		return
	var ink := Color("#1b242c")
	var muted := Color("#6d7780")
	var rule := Color("#dfe3e6")
	var x0 := SCR.position.x
	var y0 := SCR.position.y
	for c in [[24, "에어컨", 0], [200, "지금 온도", 1], [294, "전원", 1], [470, "운전 모드", 1], [698, "희망 온도", 1], [921, "바람", 1]]:
		_tx(Vector2(x0 + float(c[0]), y0 + 20), str(c[1]), Mk.font_b, 17, muted, int(c[2]))
	draw_line(Vector2(x0 + 18, y0 + 38), Vector2(SCR.end.x - 18, y0 + 38), Color("#aeb8c0"), 2.0)
	var info: Array = []
	for z in Hvac.ZN.size():
		info.append(hv.info(z))
	for i in info.size() + 1:
		var z := i - 1
		var y := y0 + 64.0 + i * 50.0
		var d: Dictionary = info[maxi(z, 0)]
		var same := func(k: String) -> bool: return info.all(func(e: Dictionary) -> bool: return e[k] == info[0][k])
		var pw := true
		var on := false
		if z < 0:
			pw = info.any(func(e: Dictionary) -> bool: return bool(e.pw))
			on = hv.any_on()
		else:
			pw = bool(d.pw)
			on = bool(d.on)
		if z < 0:
			draw_rect(Rect2(x0 + 12, y - 24, SCR.size.x - 24, 48), Color("#eef2f5"))
		_tx(Vector2(x0 + 24, y), "전체" if z < 0 else Hvac.ZN[z], Mk.font_b, 21, ink if pw else muted)
		if z < 0:
			_tx(Vector2(x0 + 200, y), "한 번에", Mk.font_b, 18, muted, 1)
		else:
			_tx(Vector2(x0 + 200, y), "%.1f°" % snappedf(float(d.room), 0.5), Mk.font_b, 23, ink if pw else muted, 1)
		if not pw:
			_tx(Vector2(x0 + 258, y), "차단기가 내려가 있어요. EPS실에서 올리면 다시 켤 수 있어요", Mk.font_b, 20, Color("#b23a30"))
		else:
			_hb("ac:%d:toggle" % z, Rect2(x0 + 252, y - 21, 84, 42), "켜짐" if on else "꺼짐", on)
			for k in 4:
				_hb("ac:%d:mode:%d" % [z, k], Rect2(x0 + 354 + k * 59, y - 21, 55, 42), Floors.AC_MODES[k], (z >= 0 or bool(same.call("mode"))) and int(d.mode) == k, on, 19)
			_hb("ac:%d:step:-1" % z, Rect2(x0 + 608, y - 21, 50, 42), "−", false, on, 26)
			_hb("ac:%d:step:1" % z, Rect2(x0 + 738, y - 21, 50, 42), "+", false, on, 26)
			_tx(Vector2(x0 + 698, y), ("%d°" % int(d.set)) if z >= 0 or bool(same.call("set")) else "제각각", Mk.font_b, 25 if z >= 0 or bool(same.call("set")) else 17, (BLUE if on else muted), 1)
			for k in 4:
				_hb("ac:%d:fan:%d" % [z, k], Rect2(x0 + 806 + k * 59, y - 21, 55, 42), Hvac.BLOW[k], (z >= 0 or bool(same.call("fan"))) and int(d.fan) == k, on, 19)
		if i > 0 and i < info.size():
			draw_line(Vector2(x0 + 18, y + 25), Vector2(SCR.end.x - 18, y + 25), rule, 1.5)
	var vy := y0 + 410.0
	draw_line(Vector2(x0 + 18, vy - 19), Vector2(SCR.end.x - 18, vy - 19), Color("#aeb8c0"), 2.0)
	_tx(Vector2(x0 + 24, vy + 6), "환풍기", Mk.font_b, 21, ink)
	var pv := hv.powered()
	if pv:
		_tx(Vector2(x0 + 804, vy + 6), "한 번에", Mk.font_b, 18, muted, 2)
		for s in 3:
			_hb("v:-1:%d" % s, Rect2(x0 + 820 + s * 75, vy - 12, 70, 36), Hvac.SPEED[s], hv.vent.count(s) == 4, true, 18)
	else:
		_tx(Vector2(x0 + 112, vy + 7), "차단기가 내려가 있어요. EPS실에서 올리면 다시 돌아요", Mk.font_b, 20, Color("#b23a30"))
	for k in 4:
		var r := Rect2(x0 + 20 + k * 258, vy + 32, 250, 100)
		draw_rect(r, Color.WHITE)
		draw_rect(r, Color("#d5dbe0"), false, 2.0)
		_tx(r.position + Vector2(14, 20), Hvac.VN[k], Mk.font_b, 19, ink)
		# a little fan that turns while the real one does
		var c := r.position + Vector2(226, 22)
		var run := hv._run(k)
		draw_arc(c, 15.0, 0, TAU, 32, Color("#aeb8c0"), 2.0, true)
		for b in 5:
			var a := TAU * b / 5.0 + (_t * (2.0 + run * 3.0) if run > 0 and not wall else 0.3)
			draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * 3.0, c + Vector2.from_angle(a - 0.28) * 12.0, c + Vector2.from_angle(a + 0.38) * 12.0]), Color("#2f9a62") if run > 0 else Color("#b5bec6"))
		var ppm := float(hv.co2[k])
		var w := Hvac.air_word(ppm)
		var wc: Color = {"좋음": Color("#2f8f5b"), "보통": Color("#a87412"), "나쁨": Color("#b23a30")}[w]
		_tx(r.position + Vector2(14, 45), "공기 %s  %d ppm" % [w, int(ppm / 10.0) * 10], Mk.font_b, 16, wc)
		for s in 3:
			_hb("v:%d:%d" % [k, s], Rect2(r.position + Vector2(12 + s * 76, 58), Vector2(72, 36)), Hvac.SPEED[s], int(hv.vent[k]) == s, pv, 18)
	var ly := y0 + 580.0
	_tx(Vector2(x0 + 24, ly), "가게 전등", Mk.font_b, 21, ink)
	for k in Hvac.SHOP_LAMPS.size():
		var lx := x0 + 150.0 + k * 226.0
		var on2 := bool(_floors()._lamp(Hvac.SHOP_LAMPS[k][1]).on)
		_tx(Vector2(lx, ly), Hvac.SHOP_LAMPS[k][0], Mk.font_b, 18, muted)
		_hb("lamp:" + str(Hvac.SHOP_LAMPS[k][1]), Rect2(lx + 126, ly - 19, 76, 38), "켜짐" if on2 else "꺼짐", on2, true, 18)


# --- 운영 컴퓨터 (1.18) --------------------------------------------------------------------------------
## 상황실장 책상의 컴퓨터. 벽에 달린 환풍기와 화장실 천장의 새 환풍기를 같이 다루고, 손님에게 경고 · 내보내기 ·
## 출입 금지를 하고, 운영진이 어디서 무엇을 하는지 보고 부른다.

const TABS := ["환풍기", "손님", "운영진"]
const FAN4 := ["자동", "끔", "약", "강"]


func _crew() -> Crew:
	return hud.get_parent().get("crew")


func _ops_press(id: String) -> bool:
	var fl2 := _floors()
	var cr := _crew()
	if id.begins_with("tab:"):
		tab = int(id.substr(4))
		Sfx.play("click")
		return true
	if id.begins_with("wf:"):
		var p := id.substr(3).split(":")
		Sfx.play("click")
		fl2.wc.set_fan(int(p[0]), int(p[1]))
		return true
	if cr == null:
		return false
	if id == "drill":
		Sfx.play("click")
		hud.get_parent().comms.drill(cr.drill_t < 0.0)
		return true
	if id == "gw":
		Sfx.play("click")
		cr.guest_warn()
		return true
	if id.begins_with("gs:"):
		Sfx.play("click")
		var s := cr.guest_send_staff(int(id.substr(3)))
		hud.toast_msg("%s 손님에게 가고 있어요" % hud.get_parent()._josa(cr.nm(s), "이", "가") if s >= 0 else "지금 갈 수 있는 사람이 없어요", 3.0)
		return true
	if id.begins_with("go:"):
		Sfx.play("click")
		cr.guest_out(int(id.substr(3)))
		return true
	if id.begins_with("gb:"):
		var q := id.substr(3).split(":")
		Sfx.play("click")
		cr.set_ban(int(q[0]), int(q[1]) == 1)
		return true
	if id.begins_with("call:"):
		Sfx.play("click")
		var k := cr.send((hud.get_parent().player as Node3D).global_position, int(id.substr(5)))
		hud.toast_msg("%s 불렀어요" % hud.get_parent()._josa(cr.nm(k)) if k >= 0 else "지금은 올 수 없어요", 3.0)
		return true
	return false


func _draw_ops() -> void:
	_frame()
	# the monitor: a thin dark bezel on a stand, the screen inside
	_rr(Rect2(252, 92, 1096, 660), Color("#16181a"), 18, 0, Color.BLACK, 24)
	draw_rect(Rect2(744, 752, 112, 46), Color("#1d2023"))
	_rr(Rect2(640, 790, 320, 22), Color("#26292c"), 8)
	_ops_screen()
	if not Save.mobile():
		_tx(Vector2(800, 832), "1 · 2 · 3 화면 바꾸기    방향키 고르기    Enter 누르기    Esc 닫기", Mk.font_b, 16, Color("#8b897f"), 1)


func _ops_screen() -> void:
	draw_rect(SCR, Color("#fafaf8"))
	var ink := Color("#1b242c")
	var muted := Color("#6d7780")
	var x0 := SCR.position.x
	var y0 := SCR.position.y
	draw_rect(Rect2(SCR.position, Vector2(SCR.size.x, 46)), Color("#24384a"))
	_tx(Vector2(x0 + 20, y0 + 24), "골목 뽑기방 운영 관리", Mk.font_b, 20, Color("#eef3f6"))
	var tm := Time.get_time_dict_from_system()
	_tx(Vector2(SCR.end.x - 118, y0 + 24), "%02d:%02d" % [tm.hour, tm.minute], Mk.font_b, 18, Color("#b9c6d0"), 2)
	var cb := Rect2(SCR.end.x - 102, y0 + 8, 88, 30)
	_rr(cb, Color("#3a5368") if _hover != "close" else Color("#4a6a84"), 5)
	_tx(cb.get_center(), "닫기", Mk.font_b, 16, Color.WHITE, 1)
	_hit("close", cb)
	draw_rect(Rect2(x0, y0 + 46, 168, SCR.size.y - 46), Color("#e9edf0"))
	for i in 3:
		var r := Rect2(x0, y0 + 60 + i * 58, 168, 54)
		if i == tab:
			draw_rect(r, Color.WHITE)
			draw_rect(Rect2(r.position, Vector2(5, 54)), BLUE)
		elif _hover == "tab:%d" % i:
			draw_rect(r, Color("#dfe6eb"))
		_tx(r.position + Vector2(24, 27), TABS[i], Mk.font_b, 22, ink if i == tab else muted)
		_tx(r.position + Vector2(146, 27), str(i + 1), Mk.font_b, 14, muted, 1)
		_hit("tab:%d" % i, r)
	var cx := x0 + 190.0
	match tab:
		0:
			_ops_fans(cx, y0 + 62.0, ink, muted)
		1:
			_ops_guests(cx, y0 + 62.0, ink, muted)
		2:
			_ops_staff(cx, y0 + 62.0, ink, muted)


func _rule(x: float, y: float) -> void:
	draw_line(Vector2(x, y), Vector2(SCR.end.x - 22, y), Color("#dfe3e6"), 1.5)


func _ops_fans(x: float, y: float, ink: Color, muted: Color) -> void:
	var fl2 := _floors()
	var hv := fl2.hvac
	var right := SCR.end.x - 22.0
	_tx(Vector2(x, y + 14), "일반 환풍기", Mk.font_b, 21, ink)
	_tx(Vector2(x + 128, y + 15), "벽에 달린 것", Mk.font_b, 15, muted)
	if hv == null or not hv.powered():
		_tx(Vector2(x, y + 60), "차단기가 내려가 있어요. EPS실에서 올리면 다시 돌아요", Mk.font_b, 18, Color("#b23a30"))
	else:
		for s in 3:
			_hb("v:-1:%d" % s, Rect2(right - 3 * 72 + s * 72, y - 4, 66, 36), Hvac.SPEED[s], hv.vent.count(s) == 4, true, 17)
		_tx(Vector2(right - 3 * 72 - 12, y + 14), "한 번에", Mk.font_b, 15, muted, 2)
		for k in 4:
			var ry := y + 58.0 + k * 44.0
			_rule(x, ry + 21)
			_tx(Vector2(x, ry), Hvac.VN[k], Mk.font_b, 19, ink)
			var ppm := float(hv.co2[k])
			_tx(Vector2(x + 250, ry), "공기 %s · 이산화탄소 %d" % [Hvac.air_word(ppm), int(ppm / 10.0) * 10], Mk.font_b, 15, muted)
			for s in 3:
				_hb("v:%d:%d" % [k, s], Rect2(right - 3 * 72 + s * 72, ry - 17, 66, 34), Hvac.SPEED[s], int(hv.vent[k]) == s, true, 17)
	var y2 := y + 252.0
	_tx(Vector2(x, y2 + 14), "새 환풍기", Mk.font_b, 21, ink)
	_tx(Vector2(x + 108, y2 + 15), "화장실 천장 · 사람이 있으면 저절로 돌아요 (자동)", Mk.font_b, 15, muted)
	var wc := fl2.wc
	if wc == null:
		return
	for v in 4:
		_hb("wf:-1:%d" % (v - 1), Rect2(right - 4 * 62 + v * 62, y2 - 4, 57, 34), FAN4[v], wc.rooms.all(func(r: Dictionary) -> bool: return int(r.mode) == v - 1), true, 16)
	for i in wc.rooms.size():
		var col := i % 2
		var row := floori(i / 2.0)
		var w := (right - x - 18.0) / 2.0
		var rx := x + col * (w + 18.0)
		var ry2 := y2 + 58.0 + row * 46.0
		if col == 0:
			_rule(x, ry2 + 22)
		_tx(Vector2(rx, ry2), "%s %s" % [Restroom.FLOORS[floori(i / 2.0)], Restroom.KIND[i % 2]], Mk.font_b, 18, ink)
		var sp := wc.fan(i)
		if int(wc.rooms[i].bell) >= 0:
			_tx(Vector2(rx + 88, ry2), "비상벨 " + wc.bell_word(i).replace("번 칸", "번"), Mk.font_b, 14, Color("#d0342c"))
		else:
			_tx(Vector2(rx + 88, ry2), Restroom.FAN_WORD[sp] if sp > 0 else "멈춤", Mk.font_b, 14, Color("#2f8f5b") if sp > 0 else muted)
		for v in 4:
			_hb("wf:%d:%d" % [i, v - 1], Rect2(rx + w - 4 * 54 + v * 54, ry2 - 16, 50, 32), FAN4[v], int(wc.rooms[i].mode) == v - 1, true, 15)


## 사진 한 장: 옅은 바탕에 얼굴과 어깨까지 (증명사진처럼)
const BACKS := [Color("#dfe7ec"), Color("#ece4d8"), Color("#e2e8dc"), Color("#e9dfe2")]

func _face(r: Rect2, id: String) -> void:
	draw_rect(r, BACKS[absi(hash(id)) % BACKS.size()])
	var tex := LookShot.face(id, self)
	if tex != null:
		var s := float(LookShot.SIZE)
		var h := 0.66 * r.size.y / r.size.x
		draw_texture_rect_region(tex, r, Rect2(s * 0.17, s * 0.09, s * 0.66, s * h))
	draw_rect(r, Color("#b9c1c7"), false, 1.0)


func _ops_guests(x: float, y: float, ink: Color, muted: Color) -> void:
	var cr := _crew()
	var right := SCR.end.x - 22.0
	_tx(Vector2(x, y + 14), "지금 온 손님", Mk.font_b, 21, ink)
	if cr == null:
		return
	var gs: Array = cr.guests_now()
	_hb("gw", Rect2(right - 130, y - 4, 130, 36), "경고 방송", false, not gs.is_empty(), 17)
	var ry := y + 62.0
	if gs.is_empty():
		_tx(Vector2(x, ry), "가게에 손님이 없어요.", Mk.font_b, 18, muted)
		ry += 46.0
	for g: Array in gs:
		_rule(x, ry + 29)
		_face(Rect2(x, ry - 25, 46, 50), str(Plush.GUESTS[int(g[0]) - Crew.G0].id))
		_tx(Vector2(x + 60, ry - 10), str(g[1]), Mk.font_b, 19, ink)
		_tx(Vector2(x + 60, ry + 13), ("%d번 기계 · %s" % [int(g[2]), str(g[3])]) if int(g[2]) > 0 else str(g[3]), Mk.font_b, 15, muted)
		var live := str(g[3]) != "나가는 중"
		_hb("gs:%d" % int(g[0]), Rect2(right - 344, ry - 18, 118, 36), "운영진 보내기", false, live, 15)
		_hb("go:%d" % int(g[0]), Rect2(right - 220, ry - 18, 92, 36), "내보내기", false, live, 15)
		_hb("gb:%d:1" % (int(g[0]) - Crew.G0), Rect2(right - 122, ry - 18, 122, 36), "출입 금지", false, true, 15)
		ry += 60.0
	ry += 14.0
	_tx(Vector2(x, ry), "출입 금지 손님", Mk.font_b, 21, ink)
	ry += 46.0
	var any := false
	for g in Crew.GN:
		if not cr.banned(g):
			continue
		any = true
		_rule(x, ry + 29)
		_face(Rect2(x, ry - 25, 46, 50), str(Plush.GUESTS[g].id))
		_tx(Vector2(x + 60, ry - 10), str(Plush.GUESTS[g].name), Mk.font_b, 19, ink)
		_tx(Vector2(x + 60, ry + 13), "가게에 다시 오지 않아요", Mk.font_b, 15, muted)
		_hb("gb:%d:0" % g, Rect2(right - 122, ry - 18, 122, 36), "풀어 주기", false, true, 15)
		ry += 60.0
	if not any:
		_tx(Vector2(x, ry), "없어요.", Mk.font_b, 18, muted)
	_tx(Vector2(x, SCR.end.y - 30), "1층에는 가끔, 2층에는 늘 두세 명이 와요. 안 비켜 주면 경고 방송이나 운영진을 먼저 보내 주세요.", Mk.font_b, 16, muted)


func _ops_staff(x: float, y: float, ink: Color, muted: Color) -> void:
	var cr := _crew()
	if cr == null:
		return
	var right := SCR.end.x - 22.0
	_tx(Vector2(x, y + 14), "운영진", Mk.font_b, 21, ink)
	_tx(Vector2(x + 78, y + 15), "부르면 지금 있는 곳으로 걸어와요" if cr.drill_t < 0.0 else "대피 훈련 중이에요. 모두 골목으로 나가고 있어요", Mk.font_b, 15, muted)
	_hb("drill", Rect2(right - 168, y - 4, 168, 36), "대피 훈련 시작" if cr.drill_t < 0.0 else "대피 훈련 끝내기", cr.drill_t >= 0.0, true, 16)
	var rows: Array = cr.roster()
	var w := (right - x - 20.0) / 2.0
	for i in rows.size():
		var r: Array = rows[i]
		var rx := x + (i % 2) * (w + 20.0)
		var ry := y + 92.0 + floori(i / 2.0) * 88.0
		draw_line(Vector2(rx, ry + 44), Vector2(rx + w, ry + 44), Color("#dfe3e6"), 1.5)
		_face(Rect2(rx, ry - 37, 66, 74), str(Crew.LOOK[int(r[0])]))
		_tx(Vector2(rx + 80, ry - 22), str(r[1]).replace("운영진 ", ""), Mk.font_b, 20, ink)
		_tx(Vector2(rx + 80, ry + 3), str(r[2]), Mk.font_b, 15, Color(ink, 0.8))
		_tx(Vector2(rx + 80, ry + 23), str(r[3]) if str(r[3]) != "" else "대기 중", Mk.font_b, 14, muted)
		_hb("call:%d" % i, Rect2(rx + w - 82, ry - 19, 82, 38), "부르기", false, true, 16)


# --- 내선 전화 -----------------------------------------------------------------------------------------

func _draw_tel() -> void:
	var t := _tel()
	var mob := Save.mobile()
	_frame()
	# 1.22: 다시 그림 — a slimmer body, a soft handset rest (not two black holes), smaller keys, the
	# handset fully on the screen, its cord coiled back to the body
	var body := Rect2(312, 112, 600, 680)
	_rr(Rect2(body.position + Vector2(0, 8), body.size), Color("#b3aea0"), 44, 0, Color.BLACK, 28)
	_rr(body, Color("#e2ded3"), 44, 2, Color("#cbc6b8"))
	draw_line(Vector2(body.position.x + 44, body.position.y + 5), Vector2(body.end.x - 44, body.position.y + 5), Color(1, 1, 1, 0.7), 3.0)
	# the rest for the handset: a raised strip with two shallow cups and the hook switch between them
	var rest := Rect2(340, 146, 122, 612)
	_rr(rest, Color("#d3cec1"), 30, 2, Color("#bdb8aa"))
	for y: float in [236.0, 668.0]:
		_rr(Rect2(352, y - 62, 98, 124), Color("#c8c3b5"), 40, 1, Color("#b2ad9f"))
		_rr(Rect2(360, y - 50, 82, 100), Color("#bfbaac"), 34)
	_rr(Rect2(381, 434, 40, 54), Color("#b2ad9f"), 8)
	_rr(Rect2(385, 428, 32, 46), Color("#f1eee5"), 7, 1, Color("#c5c0b2"))
	# display
	_rr(Rect2(486, 146, 400, 146), Color("#2d3034"), 12)
	var lcd := Rect2(498, 158, 376, 122)
	_rr(lcd, Color("#c5d1c6"), 5)
	var ink := Color("#1a251e")
	_tx(Vector2(512, 178), "내선 %s" % (Tel.EXT[t.me][0] if t.me >= 0 else "---"), Mk.dot_b, 19, ink)
	_tx(Vector2(860, 178), Tel.EXT[t.me][1] if t.me >= 0 else "", Mk.dot, 19, Color(ink, 0.8), 2)
	draw_line(Vector2(508, 194), Vector2(864, 194), Color(ink, 0.4), 1.5)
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
		"noans":
			big = "받는 사람이 없어요"
			small = "잠시 후 다시 걸어 주세요"
		"none":
			big = "없는 번호예요"
			small = "번호 표를 보고 다시 눌러 주세요"
		"ended":
			big = "통화가 끝났어요"
			small = "통화 시간  %d:%02d" % [int(t.talk_len) / 60, int(t.talk_len) % 60]
	var px := 34
	while px > 20 and Mk.dot_b.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 350.0:
		px -= 1
	_tx(Vector2(686, 226), big, Mk.dot_b, px, ink, 1)
	_tx(Vector2(686, 262), small, Mk.dot, 20, Color(ink, 0.85), 1)
	# keys
	var names := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]
	for i in 12:
		var r := Rect2(486 + (i % 3) * 138, 318 + floorf(i / 3.0) * 82.0, 124, 68)
		var id := "k:" + str(names[i])
		_rr(Rect2(r.position + Vector2(0, 5), r.size), Color("#a8a395"), 16)
		if _is_down(id):
			r.position.y += 4
		_rr(r, Color("#fbfaf6") if _hover == id else Color("#f3f0e8"), 16, 1, Color("#cfcabc"))
		_tx(r.get_center(), str(names[i]), Mk.font_b, 32, Color("#22262a"), 1)
		_hit(id, Rect2(r.position - Vector2(6, 6), r.size + Vector2(12, 14)))
	# hang up: one red key with a handset on it
	var hr := Rect2(486, 660, 400, 72)
	_rr(Rect2(hr.position + Vector2(0, 5), hr.size), Color("#7c241d"), 16)
	if _is_down("close"):
		hr.position.y += 4
	_rr(hr, Color("#cf4436") if _hover == "close" else Color("#bd382c"), 16)
	var hc := hr.get_center() + Vector2(-58, 0)
	draw_line(hc + Vector2(-16, 4), hc + Vector2(16, 4), Color.WHITE, 7.0, true)
	draw_circle(hc + Vector2(-16, 6), 6.0, Color.WHITE)
	draw_circle(hc + Vector2(16, 6), 6.0, Color.WHITE)
	_tx(hr.get_center() + Vector2(14, 0), "끊기", Mk.font_b, 28, Color.WHITE, 1)
	_hit("close", hr)
	# the handset in your hand, tipped a little, and its coiled cord back to the bottom of the body
	var hp := Vector2(168, 452)
	var ha := -0.12
	var bottom := hp + Vector2(0, 268).rotated(ha)
	var cord := PackedVector2Array()
	for i in 240:
		var u := i / 239.0
		var cc := bottom.lerp(Vector2(352, 770), u) + Vector2(0, sin(u * PI) * 70.0)
		var a := u * TAU * 20.0
		cord.append(cc + Vector2(cos(a) * 9.0, sin(a) * 12.0))
	draw_polyline(cord, Color("#9a9587"), 6.0, true)
	draw_polyline(cord, Color("#d4cfc1"), 3.0, true)
	_frame(hp, ha)
	_rr(Rect2(-40, -262, 80, 524), Color("#b8b3a5"), 38, 0, Color.BLACK, 16)
	_rr(Rect2(-38, -266, 72, 520), Color("#ebe7dc"), 36)
	for y: float in [-212.0, 216.0]:
		_rr(Rect2(-58, y - 58, 116, 116), Color("#ebe7dc"), 42, 2, Color("#d2cdc0"))
		draw_circle(Vector2(0, y), 36.0, Color("#d8d3c6"))
		for q in 7:
			var dd := Vector2.ZERO if q == 0 else Vector2.from_angle(q * PI / 3.0) * 17.0
			draw_circle(Vector2(0, y) + dd, 4.5, Color("#5a5e63"))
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
	var step := minf(70.0, 400.0 / Tel.EXT.size())
	for i in Tel.EXT.size():
		var y := -h / 2.0 + 132.0 + i * step
		var id := "ext:%d" % i
		var mine := i == t.me
		if _hover == id and not mine:
			draw_rect(Rect2(-w / 2.0 + 24, y - step / 2.0 + 2.0, w - 48, step - 4.0), Color(0, 0, 0, 0.05))
		var fs := int(minf(28.0, step * 0.82))
		_tx(Vector2(-w / 2.0 + 40, y), str(Tel.EXT[i][0]), Mk.font_b, fs, Color("#a9a596") if mine else BLUE)
		_tx(Vector2(-w / 2.0 + 130, y), str(Tel.EXT[i][1]), Mk.font_b, fs - 3, Color("#a9a596") if mine else INK)
		if mine:
			_tx(Vector2(w / 2.0 - 40, y), "여기", Mk.font_b, 20, Color("#a9a596"), 2)
		else:
			_hit(id, Rect2(-w / 2.0 + 20, y - step / 2.0, w - 40, step))
		draw_line(Vector2(-w / 2.0 + 30, y + step / 2.0), Vector2(w / 2.0 - 30, y + step / 2.0), Color("#d9d3c2"), 1.5)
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
	# 0 the other, 1 you, 2 what was done about it
	var rows: Array = []
	for k in range(t.log.size() - 1, -1, -1):
		var en: Array = t.log[k]
		var ls := _wrap_px(str(en[1]), Mk.font_b, 21, w - 160.0)
		for j in range(ls.size() - 1, -1, -1):
			rows.append([ls[j], int(en[0]), j == 0, k >= t.log.size() - 2])
		if rows.size() >= 8:
			break
	rows = rows.slice(0, 8)
	rows.reverse()
	for k in rows.size():
		var rw: Array = rows[k]
		var y := -h / 2.0 + 105.0 + k * 33.0
		var side := int(rw[1])
		var col: Color = [INK, Color("#1f5f9c"), Color("#2a7d4c")][side]
		if bool(rw[2]):
			_tx(Vector2(x0, y), ["상대", "나", "처리"][side], Mk.font_b, 18, Color(col, 0.75))
		_tx(Vector2(x0 + 62, y), str(rw[0]), Mk.font_b, 21, Color(col, 1.0 if bool(rw[3]) else 0.72))
	if t.log.is_empty():
		_tx(Vector2(x0, -h / 2.0 + 105), "연결됐어요", Mk.font_b, 21, Color("#8b8678"))
	var wait: bool = t.peer == 0 and (not t._reply.is_empty() or t._say.playing)
	var ops := t.options()
	var room := 268.0 if t.peer == 0 else 282.0
	var step := minf(46.0, room / maxf(ops.size(), 1.0))
	var px := 24 if step > 40.0 else 21
	for i in ops.size():
		var y := -h / 2.0 + 396.0 + i * step
		var id := "say:%d" % i
		if _hover == id and not wait:
			draw_rect(Rect2(-w / 2.0 + 22, y - step * 0.48, w - 44, step * 0.96), Color(0, 0, 0, 0.06))
		var c := Color(INK, 0.4) if wait else INK
		var cr := minf(15.0, step * 0.42)
		draw_arc(Vector2(x0 + 16, y), cr, 0, TAU, 28, c, 2.0, true)
		_tx(Vector2(x0 + 16, y), str(i + 1), Mk.font_b, 18 if cr > 14.0 else 16, c, 1)
		var aw := _tx(Vector2(x0 + 48, y), str(ops[i][0]), Mk.font_b, px, c)
		if bool(ops[i][1]):
			# it leads to more to pick from
			var ax := x0 + 48 + aw + 12.0
			draw_polyline(PackedVector2Array([Vector2(ax, y - 6), Vector2(ax + 7, y), Vector2(ax, y + 6)]), c, 2.2, true)
		_hit(id, Rect2(-w / 2.0 + 20, y - step / 2.0, w - 40, step))
	var fy := h / 2.0 - 32.0
	if t.peer > 0:
		var mr := Rect2(x0 - 4, fy - 24, w - 60, 46)
		_rr(mr, Color("#bd382c") if t.mic else Color("#33414b"), 8)
		_tx(mr.get_center(), "마이크로 말하는 중 · 눌러서 끄기" if t.mic else "마이크로 직접 말하기", Mk.font_b, 20, Color.WHITE, 1)
		_hit("mic", mr)
	else:
		var er := Rect2(x0 - 6, h / 2.0 - 92.0, w - 148.0, 48)
		_place_edit(er, wait)
		var sr := Rect2(er.end.x + 8, er.position.y, 84, 48)
		_rr(sr, Color("#8e9aa3") if wait else (Color("#33688f") if _hover == "send" else Color("#2b5a80")), 6)
		_tx(sr.get_center(), "말하기", Mk.font_b, 20, Color.WHITE, 1)
		_hit("send", sr)
		_tx(Vector2(x0 - 4, h / 2.0 - 22.0), "고르거나, 하고 싶은 말을 직접 적어 보세요" if mob else ("Enter 말하기   한/영 바꾸기   Esc 그만 쓰기" if _edit.focused() else "숫자로 고르기      Enter 직접 적기      Esc 끊기"), Mk.font_b, 17, Color("#8b8678"))


## 적은 말은 통화하는 곳에 (입력 칸은 Gear에 있다)
func _submit(text: String) -> bool:
	return _tel().type_in(text)
