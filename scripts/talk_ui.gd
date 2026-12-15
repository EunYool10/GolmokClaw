class_name TalkUI
## 이야기하는 칸의 모양 (1.19.0). 운영진 · 손님과 이야기하는 칸과 친구 채팅 칸이 같이 쓴다.
## 밝은 종이 위에 말풍선: 상대가 한 말은 왼쪽에 흰색, 내가 한 말은 오른쪽에 옅은 파랑.

const PAPER := Color("#f6f3ea")
const INK := Color("#23262b")
const MUTED := Color("#7a7668")
const LINE := Color("#d9d3c3")
const MINE := Color("#cfe3f5")
const WARM := Color("#f3d9a6")
const W := 620.0


static func flat(c: Color, r: int, mx: float, my: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(r)
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	return sb


static func card() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := flat(Color(PAPER, 0.97), 10, 16, 14)
	sb.shadow_color = Color(0, 0, 0, 0.32)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", sb)
	return p


static func text(t: String, px: int, c: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", Mk.ui_b if bold else Mk.ui)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	return l


## 누르는 말 · 단추. on: 고른 것 (옅은 노랑), dark: 보내기처럼 하나뿐인 진한 단추
static func button(t: String, dark := false, px := 19) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Mk.ui_b if dark else Mk.ui)
	b.add_theme_font_size_override("font_size", px)
	paint(b, dark)
	return b


static func paint(b: Button, dark := false, on := false) -> void:
	for st in ["normal", "hover", "pressed"]:
		var c := INK if dark else (WARM if on else Color.WHITE)
		if st == "hover":
			c = c.lightened(0.14) if dark else c.darkened(0.05)
		elif st == "pressed":
			c = c.lightened(0.24) if dark else c.darkened(0.1)
		var sb := flat(c, 7, 13, 7)
		if not dark:
			sb.set_border_width_all(1)
			sb.border_color = Color("#c79a45") if on else LINE
		b.add_theme_stylebox_override(st, sb)
	for st in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(st, Color.WHITE if dark else INK)


## 말풍선 한 줄. 글이 짧으면 글만큼만, 길면 줄을 바꾼다.
static func bubble(t: String, mine: bool, px := 20, room := 440.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END if mine else BoxContainer.ALIGNMENT_BEGIN
	var p := PanelContainer.new()
	var sb := flat(MINE if mine else Color.WHITE, 10, 13, 7)
	if mine:
		sb.corner_radius_bottom_right = 3
	else:
		sb.corner_radius_bottom_left = 3
		sb.set_border_width_all(1)
		sb.border_color = LINE
	p.add_theme_stylebox_override("panel", sb)
	var l := text(t, px, INK)
	fit(l, room)
	p.add_child(l)
	row.add_child(p)
	return row


static func fit(l: Label, room: float) -> void:
	var f := l.get_theme_font("font")
	var px := l.get_theme_font_size("font_size")
	if f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(room, 0)
