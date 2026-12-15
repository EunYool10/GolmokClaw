class_name HanEdit
extends Control
## 1.18.0: 한 줄 글 쓰는 칸. 컴퓨터에서는 윈도우 입력기에 기대지 않고, 누른 키를 받아 게임이 직접 두벌식으로
## 한글을 조합한다 (입력기 상태에 따라 한글이 안 써지던 문제). 한/영 키, 오른쪽 Alt, Shift+Space, 칸 왼쪽의
## 한/A 단추로 바꾼다. 휴대폰에서는 화면 자판을 쓰는 보통 입력 칸을 안에 두고 그대로 넘겨 준다.

signal text_submitted(text: String)

## 마지막으로 고른 한/영 (칸끼리 같이 쓴다)
static var hangul := true

var max_length := 60
var placeholder_text := "":
	set(v):
		placeholder_text = v
		if _line != null:
			_line.placeholder_text = v
		queue_redraw()
var font: Font
var font_size := 22
var ink := Color("#1f5f9c")
var hint_ink := Color("#9b9585")
var bg := Color("#fffdf6")
var edge := Color("#b9b29d")
var edge_on := Color("#2b5a80")
var text: String:
	get:
		return _line.text if _line != null else _compose()
	set(v):
		if _line != null:
			_line.text = v
		else:
			_keys.clear()
			for ch in v:
				_keys.append(["c", ch])
		queue_redraw()

var _keys: Array = []  # [["k", 자판 글자] 또는 ["c", 그대로 쓰는 글자]]
var _line: LineEdit
var _t := 0.0
var _sb: Array = []


func _init(mobile := false) -> void:
	font = Mk.font_b
	mouse_filter = Control.MOUSE_FILTER_STOP
	if mobile:
		_line = LineEdit.new()
		_line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_line.context_menu_enabled = false
		_line.keep_editing_on_text_submit = true
		_line.text_submitted.connect(func(s: String) -> void: text_submitted.emit(s))
		add_child(_line)
	else:
		focus_mode = Control.FOCUS_ALL
		focus_entered.connect(func() -> void:
			# 윈도우 입력기가 따로 글자를 조합하지 않게 (다른 칸이 켜 두었을 수도 있다)
			DisplayServer.window_set_ime_active(false)
			queue_redraw())
		focus_exited.connect(queue_redraw)


## 모양을 정한다 (휴대폰 칸에도 같이)
func style(f: Font, px: int, c: Color, hint: Color) -> void:
	font = f
	font_size = px
	ink = c
	hint_ink = hint
	_sb.clear()
	if _line != null:
		_line.max_length = max_length
		_line.add_theme_font_override("font", f)
		_line.add_theme_font_size_override("font_size", px)
		_line.add_theme_color_override("font_color", c)
		_line.add_theme_color_override("font_placeholder_color", hint)
		_line.add_theme_color_override("caret_color", c)
		for st in ["normal", "focus"]:
			_line.add_theme_stylebox_override(st, _box(st == "focus"))
	queue_redraw()


func _box(on: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(2)
	sb.border_color = edge_on if on else edge
	sb.content_margin_left = 12
	sb.content_margin_right = 10
	return sb


func focus() -> void:
	if _line != null:
		_line.grab_focus()
	else:
		grab_focus()


func unfocus() -> void:
	if _line != null:
		_line.release_focus()
	release_focus()


func focused() -> bool:
	return _line.has_focus() if _line != null else has_focus()


## 휴대폰 자판이 조합 중인 글자를 마저 넣는다
func finish() -> void:
	if _line != null and _line.has_ime_text():
		_line.apply_ime()


func _process(dt: float) -> void:
	if _line == null and has_focus() and is_visible_in_tree():
		_t += dt
		if fmod(_t, 0.5) < dt:
			queue_redraw()


# --- 키 ---------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if _line != null:
		return
	if e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if _badge().has_point(e.position):
				toggle()
			grab_focus()
		accept_event()
		return
	if not (e is InputEventKey) or not has_focus():
		return
	accept_event()
	if e.pressed:
		key(e as InputEventKey)


## 키 하나 (테스트에서도 부른다)
func key(k: InputEventKey) -> void:
	var pc := k.physical_keycode
	if _is_toggle(k):
		if not k.echo:
			toggle()
		return
	if k.ctrl_pressed or k.meta_pressed:
		if pc == KEY_V and not k.echo:
			for ch in DisplayServer.clipboard_get().replace("\n", " "):
				_add("c", ch)
		elif pc == KEY_BACKSPACE:
			_keys.clear()
			queue_redraw()
		return
	match pc:
		KEY_ENTER, KEY_KP_ENTER:
			if not k.echo:
				text_submitted.emit(text)
			return
		KEY_BACKSPACE:
			if not _keys.is_empty():
				_keys.pop_back()
				queue_redraw()
			return
		KEY_ESCAPE, KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_HOME, KEY_END, KEY_DELETE, KEY_INSERT:
			return
	if hangul and pc >= KEY_A and pc <= KEY_Z and not k.alt_pressed:
		var ch := String.chr(pc).to_lower()
		if k.shift_pressed and "qwertop".contains(ch):
			ch = ch.to_upper()
		_add("k", ch)
		return
	var u := k.unicode
	if u >= 32 and u != 127:
		_add("c", String.chr(u))


## 한/영 키 (윈도우가 이름 없는 키로 보낸다), 오른쪽 Alt, Shift+Space
static func _is_toggle(k: InputEventKey) -> bool:
	if k.keycode == KEY_UNKNOWN and k.unicode == 0:
		return true
	if k.physical_keycode == KEY_ALT and k.location == KEY_LOCATION_RIGHT:
		return true
	return k.physical_keycode == KEY_SPACE and k.shift_pressed


func toggle() -> void:
	hangul = not hangul
	Sfx.play("tick", -8.0)
	queue_redraw()


func _add(kind: String, ch: String) -> void:
	_keys.append([kind, ch])
	if _compose().length() > max_length:
		_keys.pop_back()
	queue_redraw()


func _compose() -> String:
	var out := ""
	var run := ""
	for t: Array in _keys:
		if str(t[0]) == "k":
			run += str(t[1])
			continue
		if run != "":
			out += Words.from_keys(run, true)
			run = ""
		out += str(t[1])
	if run != "":
		out += Words.from_keys(run, true)
	return out


## 지금 조합하고 있는 마지막 글자가 있는지 (밑줄을 긋는다)
func _composing() -> bool:
	return not _keys.is_empty() and str(_keys[_keys.size() - 1][0]) == "k"


# --- 그리기 ------------------------------------------------------------------------------------

func _badge() -> Rect2:
	return Rect2(6, (size.y - 30.0) / 2.0, 30, 30)


func _draw() -> void:
	if _line != null:
		return
	var on := has_focus()
	if _sb.is_empty():
		_sb = [_box(false), _box(true)]
	draw_style_box(_sb[1 if on else 0], Rect2(Vector2.ZERO, size))
	# 한/A
	var b := _badge()
	draw_style_box(_pill(Color("#2b5a80") if hangul else Color("#6b6658")), b)
	var bt := "한" if hangul else "A"
	var bw := font.get_string_size(bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	draw_string(font, Vector2(b.position.x + (b.size.x - bw) / 2.0, b.position.y + 21), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	var x0 := b.end.x + 10.0
	var room := size.x - x0 - 12.0
	var base := (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	var s := text
	if s == "":
		var ph := placeholder_text
		if on:
			ph = "한/영 키로 바꾸기" if hangul else ph
		draw_string(font, Vector2(x0, base), ph, HORIZONTAL_ALIGNMENT_LEFT, room, font_size, hint_ink)
		if on and fmod(_t, 1.0) < 0.6:
			draw_line(Vector2(x0, base - font_size * 0.85), Vector2(x0, base + 3), ink, 2.0)
		return
	# 길면 끝 부분만
	var cut := 0
	while cut < s.length() - 1 and font.get_string_size(s.substr(cut), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room - 6.0:
		cut += 1
	var shown := s.substr(cut)
	draw_string(font, Vector2(x0, base), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	var w := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if on and _composing():
		var lw := font.get_string_size(shown.right(1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_line(Vector2(x0 + w - lw, base + 4), Vector2(x0 + w, base + 4), ink, 2.0)
	if on and fmod(_t, 1.0) < 0.6:
		draw_line(Vector2(x0 + w + 2, base - font_size * 0.85), Vector2(x0 + w + 2, base + 3), ink, 2.0)


func _pill(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(5)
	return sb
