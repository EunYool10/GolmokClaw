class_name Gear
extends Control
## 1.14.3: the two pages that are a piece of equipment instead of a list. "radio": the radio held up in
## front of you with its display, keys and a card of calls; "pa": the announcement desk from the 상황실
## rack with the building's zones, message keys, a level meter and the big start button. Both stay open
## while something is being said, so the whole exchange happens on the device.

const BASE := Vector2(1600, 900)
const INK := Color("#2a2c2e")
const VFD := Color("#79efdd")
const LCD_INK := Color("#1c2615")

var hud: Node
var kind := ""
var sel := 0
var _voices := false  # 방송 목소리 고르는 칸이 열려 있는지
var _roster := false  # 1.18: 무전 카드의 사람 부르기
var _rsel := 0
var _hits: Array = []
var _xf := Transform2D.IDENTITY
var _hover := ""
var _down := ""
var _down_t := 0.0
var _needle := 0.0
var _t := 0.0
var _boxes := {}
## 1.17.0: 글을 적는 칸 (내선 전화 메모, 무전 카드, 방송 장비가 같이 쓴다). 1.18.0: 게임이 직접 한글을 조합하는 HanEdit
var _edit: HanEdit
var _sending := false
var _edit_at: Array = []  # where it was last put: [position, size, scale]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open(k: String) -> void:
	if kind != k:
		sel = 0
	_roster = false
	kind = k
	visible = true
	_hover = ""
	_down = ""
	queue_redraw()


func close() -> void:
	visible = false
	kind = ""
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	if _edit != null:
		_edit.visible = false
		_edit.unfocus()


func _comms() -> Comms:
	return hud.get_parent().comms


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	_down_t = maxf(0.0, _down_t - dt)
	var cm := _comms()
	var want := 0.0
	var tg: Together = hud.get_parent().together
	if cm.pa_mic:
		want = clampf(tg.mic_level * 2.4, 0.0, 1.0)
	elif str(cm.pa_now.get("stage", "")) == "talk":
		want = 0.45 + 0.3 * absf(sin(_t * 9.0)) + 0.2 * sin(_t * 23.0)
	elif str(cm.pa_now.get("stage", "")) == "chime":
		want = 0.72 * exp(-fmod(cm.pa_time(), Comms.CHIME_GAP) * 3.0)
	_needle = lerpf(_needle, want, 1.0 - exp(-dt * 12.0))
	queue_redraw()


# --- input ------------------------------------------------------------------------------------

func _press(id: String) -> void:
	_down = id
	_down_t = 0.14
	var cm := _comms()
	var asking: bool = kind == "radio" and cm.rd_ask == "out"
	if id.begins_with("call:"):
		sel = int(id.substr(5))
		if asking and sel < Comms.OUT_LINES.size():
			hud.act.emit("rd_out:%d" % sel)
		else:
			hud.act.emit("rd_say:%d" % sel)
	elif id.begins_with("msg:"):
		sel = int(id.substr(4))
		Sfx.play("click")
	elif id.begins_with("zone:"):
		hud.act.emit("pa_set:" + id.substr(5))
	elif id == "send":
		hud.act.emit(("rd_out:%d" % clampi(sel, 0, Comms.OUT_LINES.size() - 1)) if asking else ("rd_say:%d" % sel))
	elif id.begins_with("out:"):
		hud.act.emit("rd_out:" + id.substr(4))
	elif id == "roster":
		_roster = not _roster
		Sfx.play("click")
	elif id.begins_with("pick:"):
		_rsel = int(id.substr(5))
		hud.act.emit("rd_call:%d" % _rsel)
	elif id == "guest":
		hud.act.emit("rd_guest")
	elif id == "type":
		_send_words()
	elif id == "start":
		hud.act.emit("pa_stop" if not cm.pa_now.is_empty() else "pa_say:%d" % sel)
	elif id == "voices" or id == "vclose":
		_voices = not _voices
		Sfx.play("click")
	elif id.begins_with("voice:"):
		cm.set_pa_voice(int(id.substr(6)))
	elif id == "mic":
		hud.act.emit("rd_mic" if kind == "radio" else "pa_mic")
	elif id == "close":
		Sfx.play("click")
		hud.act.emit("resume")
	queue_redraw()


func _at(p: Vector2) -> String:
	for i in range(_hits.size() - 1, -1, -1):
		var h: Array = _hits[i]
		if (h[1] as Rect2).has_point((h[2] as Transform2D).affine_inverse() * p):
			return str(h[0])
	return ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_hover = _at(e.position)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover != "" else Control.CURSOR_ARROW
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			var id := _at(e.position)
			if id != "":
				accept_event()
				_press(id)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_move(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)


func _move(d: int) -> void:
	if _voices and kind == "pa":
		_comms().set_pa_voice(posmod(_comms().pa_voice() + d, _comms().pa_voices().size()))
		return
	if _roster and kind == "radio":
		_rsel = posmod(_rsel + d, Crew.NAMES.size())
		Sfx.play("tick", -8.0)
		return
	var n := Comms.RD_LINES.size() if kind == "radio" else Comms.PA_LINES.size()
	if kind == "radio" and _comms().rd_ask == "out":
		n = Comms.OUT_LINES.size()
	sel = posmod(sel + d, n)
	Sfx.play("tick", -8.0)


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e.is_pressed() or e is InputEventMouse or e is InputEventScreenTouch:
		return
	var used := true
	var key := (e as InputEventKey).physical_keycode if e is InputEventKey else KEY_NONE
	var asking: bool = kind == "radio" and _comms().rd_ask == "out"
	if _edit != null and _edit.visible and _edit.focused():
		# while a line is being written every key belongs to it, but Esc puts the pen down first
		if key == KEY_ESCAPE or e.is_action_pressed("menu") and not (e is InputEventKey):
			_edit.unfocus()
		else:
			used = false
	elif _roster and kind == "radio" and (e.is_action_pressed("ui_left", true) or e.is_action_pressed("ui_right", true)):
		_rsel = posmod(_rsel + (9 if e.is_action_pressed("ui_right", true) else -9), Crew.NAMES.size())
		Sfx.play("tick", -8.0)
	elif _roster and kind == "radio" and e.is_action_pressed("ui_accept") and not e.is_echo():
		_press("pick:%d" % _rsel)
	elif key == KEY_R and kind == "radio" and not asking and not e.is_echo():
		_press("roster")
	elif _roster and kind == "radio" and key >= KEY_1 and key <= KEY_6:
		used = false
	elif key == KEY_T and _edit != null and _edit.visible and not e.is_echo():
		_edit.focus()
	elif asking and key >= KEY_1 and key <= KEY_4 and not e.is_echo():
		_press("out:%d" % (key - KEY_1))
	elif e.is_action_pressed("ui_up", true):
		_move(-1)
	elif e.is_action_pressed("ui_down", true):
		_move(1)
	elif e.is_action_pressed("ui_left", true) and kind == "pa":
		hud.act.emit("pa_zone-")
	elif e.is_action_pressed("ui_right", true) and kind == "pa":
		hud.act.emit("pa_zone+")
	elif e.is_action_pressed("ui_accept") and not e.is_echo():
		_press(("out:%d" % sel if asking else "send") if kind == "radio" else "start")
	elif key >= KEY_1 and key <= KEY_6 and not e.is_echo():
		_press(("call:%d" if kind == "radio" else "msg:%d") % (key - KEY_1))
	elif key == KEY_V and kind == "pa" and not e.is_echo():
		_press("voices")
	elif key == KEY_M and not e.is_echo():
		_press("mic")
	elif key == KEY_B and kind == "radio" and not e.is_echo():
		_press("close")
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


# --- 글 적는 칸 -------------------------------------------------------------------------------

## A real text field laid over the drawing (the drawing must not be turned there).
func _place_edit(r: Rect2, wait: bool, hint := "직접 적어서 말하기") -> void:
	if _edit == null:
		_edit = HanEdit.new(Save.mobile())
		_edit.max_length = 60
		_edit.style(Mk.font_b, 22, Color("#1f5f9c"), Color("#9b9585"))
		add_child(_edit)
		_edit.text_submitted.connect(func(_s: String) -> void: _send_words())
	if _edit.placeholder_text != hint:
		_edit.placeholder_text = hint
	# the page is drawn again every frame, but the field is only touched when something about it changes: touching it
	# makes it lay out its text and take hold of the keyboard again, which breaks off a 한글 syllable being put together
	var s := _xf.get_scale().x
	var at := [_xf * r.position, r.size, s]
	if at != _edit_at:
		_edit_at = at
		_edit.scale = Vector2(s, s)
		_edit.position = at[0]
		_edit.size = r.size
	if not _edit.visible:
		_edit.visible = true
	var a := 0.6 if wait else 1.0
	if _edit.modulate.a != a:
		_edit.modulate.a = a


func _send_words() -> void:
	if _edit == null or _sending:
		return
	# on phones the keyboard may still be putting the last syllable together when you press the button
	if Save.mobile():
		_sending = true
		await get_tree().process_frame
		await get_tree().process_frame
		_sending = false
	_edit.finish()
	if _submit(_edit.text):
		_edit.text = ""
	if Save.mobile():
		_edit.unfocus()
	elif _edit.is_visible_in_tree():
		_edit.focus()


## Where the written words go: true when they were taken.
func _submit(text: String) -> bool:
	if kind == "radio":
		return _comms().rd_type(text)
	if kind == "pa":
		return _comms().pa_type(text)
	return false


# --- drawing helpers --------------------------------------------------------------------------

func _frame(at := Vector2.ZERO, rot := 0.0) -> void:
	var s := minf(size.x / BASE.x, size.y / BASE.y)
	var base := Transform2D(0.0, Vector2(s, s), 0.0, (size - BASE * s) / 2.0)
	_xf = base * Transform2D(rot, at)
	draw_set_transform_matrix(_xf)


func _hit(id: String, r: Rect2) -> void:
	_hits.append([id, r, _xf])


func _rr(r: Rect2, c: Color, rad := 0.0, bw := 0, bc := Color.BLACK, shadow := 0) -> void:
	var key := "%s%.1f_%d%s%d" % [c.to_html(), rad, bw, bc.to_html(), shadow]
	if not _boxes.has(key):
		if _boxes.size() > 300:  # blinking lamps make new colours all the time
			_boxes.clear()
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(int(rad))
		sb.corner_detail = 10
		sb.set_border_width_all(bw)
		sb.border_color = bc
		if shadow > 0:
			sb.shadow_color = Color(0, 0, 0, 0.45)
			sb.shadow_size = shadow
			sb.shadow_offset = Vector2(0, shadow * 0.5)
		_boxes[key] = sb
	draw_style_box(_boxes[key], r)


## Text with p at its vertical middle; align 0 left, 1 centre, 2 right.
func _tx(p: Vector2, s: String, f: Font, px: int, c: Color, align := 0) -> float:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := p.x - (w * 0.5 if align == 1 else (w if align == 2 else 0.0))
	draw_string(f, Vector2(x, p.y + (f.get_ascent(px) - f.get_descent(px)) * 0.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
	return w


## Cut-in line on metal.
func _groove(a: Vector2, b: Vector2) -> void:
	draw_line(a, b, Color(0, 0, 0, 0.28), 1.5)
	var o := Vector2(0, 1.5) if absf(a.y - b.y) < 1.0 else Vector2(1.5, 0)
	draw_line(a + o, b + o, Color(1, 1, 1, 0.4), 1.5)


func _is_down(id: String) -> bool:
	return _down == id and _down_t > 0.0


func _draw() -> void:
	_hits.clear()
	match kind:
		"radio":
			_draw_radio()
		"pa":
			_draw_pa()


# --- 무전기 -------------------------------------------------------------------------------------

func _draw_radio() -> void:
	var cm := _comms()
	var tg: Together = hud.get_parent().together
	var now := Time.get_ticks_msec() / 1000.0
	var tx: bool = now < cm.rd_tx_until or cm.rd_mic
	var rx: bool = now < cm.rd_rx_until and not tx
	_frame()
	var body := Color("#26282b")
	# antenna, knobs
	draw_colored_polygon(PackedVector2Array([Vector2(520, 170), Vector2(527, -60), Vector2(551, -60), Vector2(558, 170)]), Color("#17181a"))
	draw_colored_polygon(PackedVector2Array([Vector2(526, 170), Vector2(531, -60), Vector2(535, -60), Vector2(534, 170)]), Color("#2c2e32"))
	_rr(Rect2(512, 136, 54, 30), Color("#17181a"), 5)
	_rr(Rect2(512, 144, 54, 7), Color("#d9752b"), 0)
	for kb: Array in [[Rect2(646, 100, 62, 62), 9], [Rect2(732, 112, 52, 50), 8]]:
		var r: Rect2 = kb[0]
		_rr(r, Color("#1b1c1f"), 7)
		for k in int(kb[1]):
			var x := r.position.x + 5.0 + k * (r.size.x - 10.0) / (int(kb[1]) - 1.0)
			draw_line(Vector2(x, r.position.y + 6), Vector2(x, r.end.y - 4), Color(1, 1, 1, 0.09), 2.0)
	draw_line(Vector2(690, 104), Vector2(690, 122), Color("#e8e6df"), 3.0)
	draw_line(Vector2(758, 116), Vector2(758, 130), Color("#e8e6df"), 3.0)
	# the talk button on its side
	var pd := 5.0 if tx or _is_down("send") else 0.0
	_rr(Rect2(454 + pd, 318, 40, 176), Color("#b85f1f"), 9)
	_rr(Rect2(458 + pd, 324, 34, 164), Color("#d9752b"), 7)
	for k in 5:
		draw_line(Vector2(463 + pd, 372 + k * 17), Vector2(474 + pd, 372 + k * 17), Color(0, 0, 0, 0.3), 3.0)
	_hit("send", Rect2(430, 310, 48, 192))
	_rr(Rect2(454, 520, 30, 46), Color("#17181a"), 8)
	# the body
	_rr(Rect2(474, 152, 344, 840), body, 36, 2, Color("#0e0f10"), 26)
	_rr(Rect2(486, 164, 320, 820), Color("#313437"), 28)
	draw_line(Vector2(488, 200), Vector2(488, 900), Color(1, 1, 1, 0.06), 2.0)
	draw_line(Vector2(804, 200), Vector2(804, 900), Color(0, 0, 0, 0.25), 2.0)
	# light, grille
	var led := Color("#ff4a3a") if tx else (Color("#ffb02e") if rx else Color("#3fce6b"))
	if not tx and not rx and fmod(_t, 2.0) > 0.18:
		led = Color("#1d4a2c")
	draw_circle(Vector2(774, 192), 9.0, Color("#141516"))
	draw_circle(Vector2(774, 192), 6.0, led)
	if tx or rx:
		draw_circle(Vector2(774, 192), 13.0, Color(led, 0.25))
	_tx(Vector2(512, 192), "골목무전", Mk.font_b, 18, Color("#c9ccce"))
	for r in 6:
		var inset: float = [26.0, 10.0, 0.0, 0.0, 10.0, 26.0][r]
		_rr(Rect2(532 + inset, 222 + r * 18, 228 - inset * 2.0, 8), Color("#0f1011"), 4)
		draw_line(Vector2(536 + inset, 231 + r * 18), Vector2(756 - inset, 231 + r * 18), Color(1, 1, 1, 0.07), 1.0)
	# the display
	_rr(Rect2(500, 344, 292, 236), Color("#121315"), 12)
	var lit: bool = tx or rx or cm.rd_lit_until > now
	_rr(Rect2(512, 356, 268, 212), Color("#bccb98") if lit else Color("#9fad86"), 4)
	for k in 4:
		draw_rect(Rect2(520 + k * 7, 378 - k * 4, 5, 4 + k * 4), LCD_INK)
	_tx(Vector2(646, 372), "보내는 중" if tx else ("받는 중" if rx else "대기"), Mk.dot_b, 18, LCD_INK, 1)
	draw_rect(Rect2(744, 364, 24, 14), LCD_INK, false, 2.0)
	draw_rect(Rect2(768, 368, 3, 6), LCD_INK)
	for k in 3:
		draw_rect(Rect2(748 + k * 6, 368, 4, 6), LCD_INK)
	draw_line(Vector2(518, 388), Vector2(774, 388), Color(LCD_INK, 0.7), 1.5)
	# what was said, newest at the bottom
	var y := 550.0
	var rows: Array = []
	for k in range(cm.rd_log.size() - 1, -1, -1):
		var en: Array = cm.rd_log[k]
		var ls := _wrap_px(("나: " if str(en[0]) == "" else "") + str(en[1]), Mk.dot, 18, 250.0)
		for j in range(ls.size() - 1, -1, -1):
			rows.append([ls[j], k == cm.rd_log.size() - 1])
		rows.append(["", false])
		if rows.size() > 9:
			break
	if rows.is_empty():
		_tx(Vector2(646, 456), "상황실 채널", Mk.dot_b, 24, LCD_INK, 1)
		_tx(Vector2(646, 490), "카드에서 골라 보내세요", Mk.dot, 18, Color(LCD_INK, 0.8), 1)
	for rw: Array in rows:
		if y < 404.0:
			break
		if str(rw[0]) == "":
			y -= 7.0
			continue
		_tx(Vector2(520, y), str(rw[0]), Mk.dot, 18, Color(LCD_INK, 1.0 if bool(rw[1]) else 0.6))
		y -= 22.0
	for k in 35:
		draw_line(Vector2(512, 359 + k * 6), Vector2(780, 359 + k * 6), Color(0, 0, 0, 0.035), 1.0)
	# keys 1-6, then 마이크 · 보내기 · 닫기
	for k in 9:
		var r := Rect2(504 + (k % 3) * 97, 602 + floorf(k / 3.0) * 70.0, 90, 58)
		var id: String = ("call:%d" % k) if k < 6 else str(["mic", "send", "close"][k - 6])
		_rr(Rect2(r.position + Vector2(0, 5), r.size), Color("#141516"), 11)
		if _is_down(id):
			r.position.y += 3
		var kc := Color("#44484c") if _hover != id else Color("#52575c")
		if k == 7:
			kc = Color("#d9752b") if _hover != id else Color("#e68a42")
		elif k == 6 and cm.rd_mic:
			kc = Color("#a8362c")
		_rr(r, kc, 11)
		var c := r.get_center()
		if k < 6:
			_tx(c, str(k + 1), Mk.font_b, 28, Color("#f1f2f0"), 1)
		else:
			_tx(c, str(["마이크", "보내기", "닫기"][k - 6]), Mk.font_b, 20, Color("#f1f2f0"), 1)
		_hit(id, Rect2(r.position - Vector2(3, 4), r.size + Vector2(7, 11)))
	_tx(Vector2(646, 842), "골목 뽑기방 3층 상황실", Mk.font_b, 17, Color("#8d9194"), 1)
	# the card of calls on its cord (1.17.0: straight, with a line to write on; 1.21.1: 지금 상황과 나가는 내용까지)
	_frame(Vector2(1085, 462), 0.0)
	var w := 460.0
	var h := 790.0
	var top := -h / 2.0
	var asking: bool = cm.rd_ask == "out"
	if asking:
		_roster = false
	draw_polyline(_cord(Vector2(0, top + 24), Vector2(120, -620)), Color("#1f3f6b"), 7.0, true)
	draw_polyline(_cord(Vector2(0, top + 24), Vector2(60, -620)), Color("#2b5690"), 7.0, true)
	_rr(Rect2(-w / 2.0 - 10, top - 10, w + 20, h + 20), Color(0.93, 0.95, 0.96, 0.5), 16, 1, Color(1, 1, 1, 0.6), 18)
	_rr(Rect2(-w / 2.0, top, w, h), Color("#f4efdf"), 8)
	_rr(Rect2(-24, top + 12, 48, 14), Color("#3a3c3e"), 7)
	_tx(Vector2(-w / 2.0 + 30, top + 62), "상황실이 물어요" if asking else ("사람 부르기" if _roster else "무전 카드"), Mk.font_pen, 36, Color("#9a3b2c") if asking else INK)
	if asking:
		_tx(Vector2(w / 2.0 - 30, top + 66), "어디 가세요?", Mk.font_b, 18, Color("#7d776a"), 2)
	else:
		var tr := Rect2(w / 2.0 - 176, top + 42, 148, 40)
		_rr(tr, Color("#2b5a80") if _hover != "roster" else Color("#33688f"), 6)
		_tx(tr.get_center(), "무전 카드로" if _roster else "사람 부르기", Mk.font_b, 19, Color.WHITE, 1)
		_hit("roster", tr)
	draw_line(Vector2(-w / 2.0 + 26, top + 92), Vector2(w / 2.0 - 26, top + 92), INK, 2.0)
	if _roster and not asking:
		_draw_roster(w, h)
		return
	# 지금: 받는 사람 · 내 위치 · 골목 상황
	var soft := Color("#7d776a")
	for k in 3:
		var iy := top + 113.0 + k * 24.0
		_tx(Vector2(-w / 2.0 + 30, iy), ["받는 곳", "내 위치", "지금"][k], Mk.font_b, 16, soft)
		_fit_tx(Vector2(-w / 2.0 + 100, iy), [_rd_who(), cm.rd_place(), _rd_state()][k], 17, INK, w - 130.0)
	draw_dashed_line(Vector2(-w / 2.0 + 26, top + 182), Vector2(w / 2.0 - 26, top + 182), Color(INK, 0.5), 1.5, 6.0)
	var n := Comms.OUT_LINES.size() if asking else Comms.RD_LINES.size()
	var cur := clampi(sel, 0, n - 1)
	for i in n:
		var ry := top + 215.0 + i * 58.0
		var id := ("out:%d" % i) if asking else ("call:%d" % i)
		if i == cur:
			draw_colored_polygon(PackedVector2Array([Vector2(-w / 2.0 + 74, ry - 25), Vector2(w / 2.0 - 30, ry - 27), Vector2(w / 2.0 - 25, ry + 24), Vector2(-w / 2.0 + 70, ry + 26)]), Color("#ffe25c"))
		elif _hover == id:
			draw_rect(Rect2(-w / 2.0 + 20, ry - 27, w - 40, 54), Color(0, 0, 0, 0.05))
		draw_arc(Vector2(-w / 2.0 + 46, ry), 17.0, 0, TAU, 32, INK, 2.2, true)
		_tx(Vector2(-w / 2.0 + 46, ry), str(i + 1), Mk.font_b, 21, INK, 1)
		_tx(Vector2(-w / 2.0 + 84, ry - 10), str(Comms.OUT_LINES[i][0] if asking else Comms.RD_LINES[i]), Mk.font_b, 23, INK)
		_fit_tx(Vector2(-w / 2.0 + 84, ry + 14), str(Comms.OUT_SUB[i]) if asking else cm.rd_sub(i), 16, Color("#5d584c"), w - 122.0)
		_hit(id, Rect2(-w / 2.0 + 18, ry - 29, w - 36, 58))
	# a line to write on, and its send key
	var er := Rect2(-w / 2.0 + 22, top + 545, w - 44 - 96, 48)
	_place_edit(er, false, "어디 가는지 적기" if asking else "직접 적어서 무전하기")
	var sr := Rect2(er.end.x + 8, er.position.y, 88, 48)
	_rr(sr, Color("#33688f") if _hover == "type" else Color("#2b5a80"), 6)
	_tx(sr.get_center(), "보내기", Mk.font_b, 20, Color.WHITE, 1)
	_hit("type", sr)
	var ny := top + 628.0
	var mic_line := "방에서는 마이크로 직접 말할 수도 있어요." if tg.in_room() and tg.voice_ok else "혼자일 때는 상황실이 대답해요."
	if tg.in_room() and tg.head_count() > 1:
		mic_line = "상황실을 부르면 상황실도 대답해요."
	var notes := ["이렇게도 적어 보세요: \"엘리베이터 어디예요?\"", "\"여우 이리 와 줘\"  \"코인 몇 개예요?\"", mic_line + " 어디서든 들려요.", "다 쓰면 3층 상황실 충전기에 꽂아 주세요."]
	for k in notes.size():
		_fit_tx(Vector2(-w / 2.0 + 28, ny + k * 26), str(notes[k]), 17, Color("#5d584c"), w - 56.0)
	_tx(Vector2(-w / 2.0 + 28, h / 2.0 - 26), "눌러서 바로 보내기" if Save.mobile() else "숫자 · Enter 보내기    T 적기    ↑↓ 고르기    B · Esc 내려놓기", Mk.font_b, 16, Color("#9a3b2c"))


## 폭이 넘치면 글씨를 줄여서 한 줄에 넣는다
func _fit_tx(p: Vector2, s: String, px: int, col: Color, w: float) -> void:
	while px > 11 and Mk.font_b.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 1
	_tx(p, s, Mk.font_b, px, col)


func _rd_who() -> String:
	var cr: Crew = hud.get_parent().get("crew")
	if cr == null:
		return "3층 상황실"
	var on: Array = []
	for k in 2:
		if cr.at_desk(k):
			on.append(Crew.NAMES[k].trim_prefix("운영진 "))
	return "3층 상황실 · " + ("%s 자리에 있음" % " · ".join(on) if not on.is_empty() else "잠깐 자리 비움")


func _rd_state() -> String:
	var m := hud.get_parent()
	var cr: Crew = m.get("crew")
	var out: Array = []
	if bool(m.floors.fire_open):
		out.append("경보 울리는 중")
	if cr != null:
		var g := cr.guests_now().size()
		out.append("손님 %d명" % g if g > 0 else "손님 없음")
	if m.floors.lift != null:
		out.append("엘리베이터 %s층" % Elevator.STOPS[m.floors.lift.at][0])
	out.append(Wx.title(m.floors.weather))
	return " · ".join(out)


## 1.18: 부를 사람을 고른다. 이름과 지금 있는 곳 · 하는 일. 손님이 와 있으면 맨 위에 알리기.
func _draw_roster(w: float, h: float) -> void:
	if _edit != null and _edit.visible:
		_edit.visible = false
		_edit.unfocus()
	var cr: Crew = hud.get_parent().get("crew")
	if cr == null:
		return
	var y0 := -h / 2.0 + 112.0
	var gs: Array = cr.guests_now()
	var gr := Rect2(-w / 2.0 + 22, y0, w - 44, 46)
	if gs.is_empty():
		_tx(Vector2(-w / 2.0 + 30, y0 + 23), "부르면 그 사람이 걸어와요. 층이 다르면 조금 걸려요.", Mk.font_b, 18, Color("#7d776a"))
	else:
		_rr(gr, Color("#b5402f") if _hover != "guest" else Color("#c64c39"), 6)
		_tx(gr.get_center(), "손님이 안 비켜요 · 상황실에 알리기", Mk.font_b, 20, Color.WHITE, 1)
		_hit("guest", gr)
	var rows: Array = cr.roster()
	for i in rows.size():
		var r: Array = rows[i]
		var col := floori(i / 9.0)
		var ry := y0 + 80.0 + (i % 9) * 46.0
		var rx := -w / 2.0 + 22 + col * 202.0
		var rr := Rect2(rx, ry - 21, 194 if rows.size() > 9 else w - 44, 42)
		var id := "pick:%d" % i
		if i == _rsel:
			_rr(rr, Color("#ffe25c"), 5)
		elif _hover == id:
			_rr(rr, Color(0, 0, 0, 0.06), 5)
		# 1.23.1: 운영진 얼굴 사진
		var fr := Rect2(rx + 5, ry - 19, 34, 38)
		draw_rect(fr, [Color("#dfe7ec"), Color("#ece4d8"), Color("#e2e8dc"), Color("#e9dfe2")][int(r[0]) % 4])
		var ft := LookShot.face(str(Crew.LOOK[int(r[0])]), self)
		if ft != null:
			var fs := float(LookShot.SIZE)
			draw_texture_rect_region(ft, fr, Rect2(fs * 0.17, fs * 0.09, fs * 0.66, fs * 0.66 * fr.size.y / fr.size.x))
		draw_rect(fr, Color("#b9c1c7"), false, 1.0)
		_tx(Vector2(rx + 48, ry - 6), str(r[1]).trim_prefix("운영진 "), Mk.font_b, 22, INK)
		_tx(Vector2(rx + 48, ry + 12), str(r[2]), Mk.font_b, 14, Color("#7d776a"))
		_tx(Vector2(rr.end.x - 8, ry), str(r[3]), Mk.font_b, 14, Color("#3f7a4d") if "와 있" in str(r[3]) else Color("#8d8678"), 2)
		_hit(id, rr)
	var ny := h / 2.0 - 70.0
	draw_dashed_line(Vector2(-w / 2.0 + 26, ny - 14), Vector2(w / 2.0 - 26, ny - 14), Color(INK, 0.5), 1.5, 6.0)
	_tx(Vector2(-w / 2.0 + 28, ny + 8), "이름을 적어서 불러도 돼요. 예: 여우 이리 와 줘", Mk.font_b, 18, Color("#5d584c"))
	_tx(Vector2(-w / 2.0 + 28, ny + 38), "눌러서 부르기" if Save.mobile() else "↑↓←→ 고르기    Enter 부르기    R 무전 카드    B 내려놓기", Mk.font_b, 16, Color("#9a3b2c"))


func _cord(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 17:
		var t := k / 16.0
		out.append(a.lerp(b, t) + Vector2(sin(t * PI) * -26.0, 0))
	return out


func _wrap_px(s: String, f: Font, px: int, w: float) -> Array:
	var out: Array = []
	var line := ""
	for word in s.split(" "):
		var t := word if line == "" else line + " " + word
		if line != "" and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
			out.append(line)
			line = word
		else:
			line = t
	out.append(line)
	return out


# --- 비상 방송 -----------------------------------------------------------------------------------

func _draw_pa() -> void:
	var cm := _comms()
	var tg: Together = hud.get_parent().together
	var st := str(cm.pa_now.get("stage", ""))
	var live: bool = st != "" or cm.pa_mic
	_frame()
	# the face plate: brushed metal in a rack, screws, handles
	_rr(Rect2(128, 72, 1344, 756), Color("#1a1b1d"), 4, 0, Color.BLACK, 30)
	_rr(Rect2(146, 84, 1308, 732), Color("#c6c4bd"), 3)
	for k in 91:
		var a := 0.05 + 0.04 * sin(k * 2.7)
		draw_line(Vector2(148, 88 + k * 8), Vector2(1452, 88 + k * 8), Color(1, 1, 1, a + 0.05) if k % 2 == 0 else Color(0, 0, 0, a), 1.0)
	draw_line(Vector2(146, 85), Vector2(1454, 85), Color(1, 1, 1, 0.6), 2.0)
	for p: Vector2 in [Vector2(172, 120), Vector2(172, 780), Vector2(1428, 120), Vector2(1428, 780)]:
		_rr(Rect2(p - Vector2(17, 10), Vector2(34, 20)), Color("#222426"), 10)
		draw_circle(p, 12.0, Color("#8f9295"))
		draw_circle(p, 10.0, Color("#b9bcbf"))
		draw_line(p - Vector2(6, 4), p + Vector2(6, 4), Color("#3c3e40"), 2.5)
		draw_line(p - Vector2(-4, 6), p + Vector2(-4, 6), Color("#3c3e40"), 2.5)
	for x: float in [164.0, 1420.0]:
		_rr(Rect2(x + 5, 262, 18, 384), Color(0, 0, 0, 0.25), 9)
		_rr(Rect2(x, 256, 18, 384), Color("#74777a"), 9)
		draw_line(Vector2(x + 6, 266), Vector2(x + 6, 630), Color("#d5d7d9"), 3.0)
	_tx(Vector2(218, 126), "비상 방송", Mk.font_b, 32, INK)
	_tx(Vector2(374, 131), "골목 뽑기방 3층 상황실", Mk.font_b, 18, Color("#55544e"))
	draw_circle(Vector2(1176, 127), 6.0, Color("#35c46a"))
	_tx(Vector2(1190, 128), "전원", Mk.font_b, 17, INK)
	_key("close", Rect2(1276, 106, 104, 42), "닫기", Color("#3c3f42"), Color("#f1f2f0"), 19)
	# the display
	_rr(Rect2(212, 160, 1176, 124), Color("#6f6d67"), 8)
	_rr(Rect2(216, 164, 1168, 116), Color("#08110f"), 6)
	var dim := Color(VFD, 0.55)
	var zname: String = Comms.ZONES[int(cm.pa_now.get("z", cm.pa_zone))]
	_tx(Vector2(240, 190), "구역", Mk.dot, 22, dim)
	_tx(Vector2(296, 190), zname, Mk.dot_b, 22, VFD)
	var state := "대기"
	if cm.pa_mic:
		state = "마이크 방송 중"
	elif st != "":
		state = "방송 중  %d:%02d" % [int(cm.pa_time() / 60.0), int(cm.pa_time()) % 60]
	_tx(Vector2(1360, 190), state, Mk.dot_b, 22, Color("#ff8a5c") if live else dim, 2)
	draw_line(Vector2(236, 210), Vector2(1364, 210), Color(VFD, 0.25), 1.0)
	var said := str(Comms.PA_LINES[sel][1])
	match st:
		"chime":
			said = "띵  동  댕  동".substr(0, mini(10, int(cm.pa_time() / Comms.CHIME_GAP) * 3 + 1))
		"talk":
			var full := cm.pa_text()
			said = full.substr(0, ceili(full.length() * clampf(cm.pa_stage_time() / maxf(0.5, float(cm.pa_now.est)), 0.06, 1.0)))
		"end":
			said = "방송이 끝났어요"
	if cm.pa_mic:
		said = "지금 말하는 소리가 나가고 있어요"
	elif st == "" and _edit != null and _edit.visible and _edit.text.strip_edges() != "":
		said = _edit.text.strip_edges()
	elif cm.pa_note != "" and st == "":
		said = cm.pa_note
	var px := 33
	while px > 18 and Mk.dot_b.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 1110.0:
		px -= 1
	_tx(Vector2(240, 246), said, Mk.dot_b, px, VFD if live else Color(VFD, 0.75))
	for k in 29:
		draw_line(Vector2(216, 166 + k * 4), Vector2(1384, 166 + k * 4), Color(0, 0, 0, 0.16), 1.0)
	_groove(Vector2(656, 306), Vector2(656, 746))
	_groove(Vector2(1086, 306), Vector2(1086, 746))
	# zones: the building cut open, the alley and the 슈퍼 beside it
	_tx(Vector2(218, 322), "방송 구역", Mk.font_b, 20, INK)
	draw_polyline(PackedVector2Array([Vector2(214, 368), Vector2(322, 344), Vector2(430, 368)]), INK, 3.0, true)
	draw_line(Vector2(214, 368), Vector2(214, 690), INK, 3.0)
	draw_line(Vector2(430, 368), Vector2(430, 690), INK, 3.0)
	draw_line(Vector2(214, 690), Vector2(430, 690), INK, 3.0)
	draw_line(Vector2(206, 606), Vector2(638, 606), INK, 4.0)
	for k in 14:
		draw_line(Vector2(446 + k * 14, 608), Vector2(438 + k * 14, 618), Color(INK, 0.6), 1.5)
	_zone(3, Rect2(224, 380, 196, 64), cm)
	_zone(2, Rect2(224, 454, 196, 64), cm)
	_zone(1, Rect2(224, 528, 196, 68), cm)
	_zone(4, Rect2(224, 616, 196, 64), cm)
	_zone(5, Rect2(444, 528, 84, 68), cm)
	_zone(6, Rect2(544, 528, 92, 68), cm)
	draw_line(Vector2(540, 520), Vector2(640, 520), INK, 3.0)
	for k in 5:
		draw_rect(Rect2(540 + k * 20, 506, 20, 13), Color("#b8322e") if k % 2 == 0 else Color("#efece2"))
	_zone(0, Rect2(444, 628, 192, 62), cm)
	# messages
	_tx(Vector2(676, 322), "안내 방송", Mk.font_b, 20, INK)
	for i in Comms.PA_LINES.size():
		var r := Rect2(680 + (i % 2) * 202, 350 + floorf(i / 2.0) * 118.0, 186, 98)
		var id := "msg:%d" % i
		var on := i == (int(cm.pa_now.i) if st != "" else sel)
		_rr(Rect2(r.position - Vector2(4, 4), r.size + Vector2(8, 8)), Color("#4a4b4c"), 8)
		if _is_down(id):
			r.position.y += 2
		_rr(r, Color("#fff3c4") if on else (Color("#e9e7e0") if _hover != id else Color("#f4f2ec")), 5, 2, Color("#e0a93a") if on else Color("#a6a49c"))
		_tx(r.position + Vector2(16, 24), str(i + 1), Mk.font_b, 20, Color("#8a5a10") if on else Color("#77756d"))
		draw_circle(r.position + Vector2(164, 24), 6.0, Color("#f08a1c") if on else Color("#b7b4aa"))
		_tx(r.position + Vector2(93, 62), str(Comms.PA_LINES[i][0]), Mk.font_b, 23, INK, 1)
		_hit(id, r)
	# level meter, the four chime lamps
	var mr := Rect2(1112, 312, 272, 134)
	_rr(mr, Color("#222426"), 8)
	_rr(Rect2(mr.position + Vector2(8, 8), mr.size - Vector2(16, 16)), Color("#f6efd2"), 4)
	var pv := Vector2(1248, 470)
	draw_arc(pv, 112.0, deg_to_rad(-139), deg_to_rad(-70), 40, INK, 2.5, true)
	draw_arc(pv, 112.0, deg_to_rad(-70), deg_to_rad(-41), 20, Color("#c8322a"), 5.0, true)
	for k in 11:
		var an := deg_to_rad(-139.0 + k * 9.8)
		var d := Vector2(cos(an), sin(an))
		draw_line(pv + d * 112.0, pv + d * (124.0 if k % 2 == 0 else 119.0), INK if k < 8 else Color("#c8322a"), 2.0)
	_tx(Vector2(1248, 416), "소리 크기", Mk.font_b, 15, INK, 1)
	var na := deg_to_rad(-139.0 + 98.0 * _needle)
	var nd := Vector2(cos(na), sin(na))
	draw_line(pv + nd * 42.0, pv + nd * 118.0, Color("#b02a22"), 3.0, true)
	for k in 4:
		var cx := 1152.0 + k * 64.0
		var hot := st == "chime" and int(cm.pa_time() / Comms.CHIME_GAP) == k
		draw_circle(Vector2(cx, 474), 10.0, Color("#4a4b4c"))
		draw_circle(Vector2(cx, 474), 7.5, Color("#ffd24a") if hot else Color("#7c6a36"))
		_tx(Vector2(cx, 499), str(["띵", "동", "댕", "동"][k]), Mk.font_b, 16, INK, 1)
	# the start button in its ring
	var bc := Vector2(1190, 620)
	var on_air := st != ""
	draw_circle(bc + Vector2(0, 5), 74.0, Color(0, 0, 0, 0.25))
	draw_circle(bc, 74.0, Color("#8c8f92"))
	draw_circle(bc, 70.0, Color("#d3d5d7"))
	draw_circle(bc, 62.0, Color("#3a1410"))
	var up := 0.0 if _is_down("start") or on_air else 4.0
	var blink := 0.5 + 0.5 * sin(_t * 6.0)
	draw_circle(bc - Vector2(0, up), 58.0, Color("#d8352a").lerp(Color("#ff6a4a"), blink) if on_air else (Color("#c22d24") if _hover != "start" else Color("#d43a30")))
	draw_arc(bc - Vector2(0, up), 50.0, deg_to_rad(200), deg_to_rad(320), 24, Color(1, 1, 1, 0.28), 4.0, true)
	_tx(bc - Vector2(0, up + 13), "방송", Mk.font_b, 25, Color.WHITE, 1)
	_tx(bc - Vector2(0, up - 17), "멈춤" if on_air else "시작", Mk.font_b, 25, Color.WHITE, 1)
	_hit("start", Rect2(bc - Vector2(72, 72), Vector2(144, 144)))
	# the microphone lever
	var ready: bool = tg.in_room() and tg.voice_ok
	var mp := Vector2(1330, 620)
	_tx(mp - Vector2(0, 80), "마이크", Mk.font_b, 18, INK, 1)
	_rr(Rect2(mp - Vector2(30, 62), Vector2(60, 124)), Color("#3a3c3e"), 8)
	_rr(Rect2(mp - Vector2(12, 40), Vector2(24, 80)), Color("#111213"), 12)
	var ly := -34.0 if cm.pa_mic else 34.0
	draw_line(mp, mp + Vector2(0, ly), Color("#9da0a3"), 15.0, true)
	draw_circle(mp + Vector2(0, ly), 15.0, Color("#e9ebec") if ready else Color("#9b9d9f"))
	draw_circle(mp + Vector2(-3, ly - 4), 5.0, Color(1, 1, 1, 0.7))
	_tx(mp + Vector2(0, 82), "켜짐" if cm.pa_mic else ("꺼짐" if ready else "같이 놀 때만"), Mk.font_b, 16, Color("#b02a22") if cm.pa_mic else Color("#55544e"), 1)
	_hit("mic", Rect2(mp - Vector2(46, 96), Vector2(92, 190)))
	_groove(Vector2(206, 752), Vector2(1394, 752))
	# 1.17.0: a line to write an announcement of your own
	# 1.22: 입력 칸과 단추를 줄이고 글쇠 안내는 오른쪽에 두 줄로 (한 줄일 때 목소리 고르기 단추 위로 겹쳤다)
	var er := Rect2(212, 762, 460, 46)
	_place_edit(er, live, "방송할 말을 직접 적기")
	_key("type", Rect2(682, 762, 130, 46), "방송하기", Color("#b8322e"), Color("#ffffff"), 20)
	_key("voices", Rect2(820, 762, 176, 46), "목소리 고르기", Color("#f1c24a") if _voices else Color("#3c3f42"), INK if _voices else Color("#f1f2f0"), 19)
	if Save.mobile():
		_tx(Vector2(1380, 785), "안내 · 구역을 고르고 시작", Mk.font_b, 14, Color("#45443f"), 2)
	else:
		_tx(Vector2(1380, 774), "←→ 구역   ↑↓ 안내   Enter 시작", Mk.font_b, 14, Color("#45443f"), 2)
		_tx(Vector2(1380, 797), "M 마이크   T 적기   V 목소리", Mk.font_b, 14, Color("#45443f"), 2)
	if _voices:
		_draw_voices(cm)


## 1.19.0: 방송 목소리 고르기. 누르면 그 목소리로 한마디 들려준다.
func _draw_voices(cm: Comms) -> void:
	var box := Rect2(664, 300, 414, 446)
	_rr(box, Color("#2a2c2e"), 8, 0, Color.BLACK, 14)
	_hit("vbox", box)
	_tx(box.position + Vector2(20, 28), "방송 목소리", Mk.font_b, 22, Color("#f1f2f0"))
	_key("vclose", Rect2(box.end.x - 88, box.position.y + 10, 74, 34), "닫기", Color("#4a4d50"), Color("#f1f2f0"), 17)
	var vs := cm.pa_voices()
	var n := vs.size()
	var rh := minf(44.0, 360.0 / n)
	for i in n:
		var r := Rect2(box.position.x + 14, box.position.y + 56 + i * rh, box.size.x - 28, rh - 5)
		var id := "voice:%d" % i
		var on := cm.pa_voice() == i
		_rr(r, Color("#f1c24a") if on else (Color("#4a4d50") if _hover == id else Color("#383b3e")), 5)
		_tx(Vector2(r.position.x + 14, r.get_center().y), str(vs[i][0]), Mk.font_b, 18, INK if on else Color("#e6e7e5"))
		_tx(Vector2(r.end.x - 14, r.get_center().y), "쓰는 중" if on else "들어 보기", Mk.font_b, 14, INK if on else Color("#a9acae"), 2)
		_hit(id, r)
	if n <= 1:
		_tx(box.position + Vector2(20, 130), "이 기기에는 다른 한국어 목소리가 없어요.", Mk.font_b, 16, Color("#c9cbc9"))


func _key(id: String, r: Rect2, t: String, c: Color, tc: Color, px: int) -> void:
	_rr(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.35), 6)
	_rr(Rect2(r.position + Vector2(0, 2 if _is_down(id) else 0), r.size), c.lightened(0.12) if _hover == id else c, 6)
	_tx(r.get_center(), t, Mk.font_b, px, tc, 1)
	_hit(id, r)


## One lit zone key: green when picked, red while it is on the air.
func _zone(z: int, r: Rect2, cm: Comms) -> void:
	var id := "zone:%d" % z
	var air := false
	if not cm.pa_now.is_empty():
		air = int(cm.pa_now.z) == z or int(cm.pa_now.z) == 0
	elif cm.pa_mic:
		air = cm.pa_zone == z or cm.pa_zone == 0
	var c := Color("#aeb1ad") if _hover != id else Color("#bcbfbb")
	if air:
		c = Color("#e0503c").lerp(Color("#ff8a6a"), snappedf(0.5 + 0.5 * sin(_t * 6.0), 0.1))
	elif cm.pa_zone == z:
		c = Color("#b9f2b0")
	_rr(r, Color("#4a4b4c"), 5)
	var q := Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 6))
	if _is_down(id):
		q.position.y += 2
	_rr(q, c, 4)
	draw_line(q.position + Vector2(5, 3), Vector2(q.end.x - 5, q.position.y + 3), Color(1, 1, 1, 0.5), 2.0)
	if z == 6:
		_tx(q.get_center() - Vector2(0, 11), "골목", Mk.font_b, 18, INK, 1)
		_tx(q.get_center() + Vector2(0, 11), "슈퍼", Mk.font_b, 18, INK, 1)
	else:
		_tx(q.get_center(), str(Comms.ZONES[z]), Mk.font_b, 21, INK, 1)
	_hit(id, r)
