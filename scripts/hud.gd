class_name Hud
extends CanvasLayer
## Screen UI in the machine's own LED-panel style:
## keycap hints, coin counter, crosshair prompt, LED toast, service-menu screen, fades.

signal act(name: String)

const AMBER := Color("#ffb54a")
const AMBER_DIM := Color("#9a6a2e")
const RED := Color("#ff6a4a")
const SCREEN := Color("#0b0e0c")
const BEZEL := Color("#1c1e22")
const KEY_BG := Color("#ecebe6")
const KEY_EDGE := Color("#a8a49a")
const KEY_INK := Color("#1d1c1a")
const TXT := Color("#f3f1ec")

var root: Control
var keys_bar: HBoxContainer
var coin_box: HBoxContainer
var coin_n: Label
var coin_next: Label
var cross: Control
var prompt: HBoxContainer
var toast: PanelContainer
var toast_l: Label
var toast_t := 0.0
var title_box: Control
var title_sub: Label
var menu: Control
var list: VBoxContainer
var page := ""
var ctx := ""
var fade: ColorRect
var touch: TouchPad
var menu_sub: Label
var update_ver := ""
var shot_layer: Control
var stamp: Label
var flash: ColorRect
var print_box: PanelContainer
var print_tex: TextureRect
var album_list: Array = []
var album_where := ""
var _blink := 0.0
var _keys_sig := ""
var _prompt_sig := ""


class Token:
	extends Control

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 13.0, Color("#8d9096"))
		draw_circle(c, 12.0, Color("#d3d6db"))
		draw_arc(c, 8.5, 0.0, TAU, 28, Color("#9a9da3"), 2.0)
		draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Color("#9a9da3"))


class Cross:
	extends Control

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 3.5, Color(0, 0, 0, 0.45))
		draw_circle(c, 2.2, Color(1, 1, 1, 0.9))


class Scan:
	extends Control

	func _draw() -> void:
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0, 0, 0, 0.22), 1.0)
			y += 3.0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	Mk.load_fonts()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	keys_bar = HBoxContainer.new()
	keys_bar.anchor_top = 1.0
	keys_bar.anchor_bottom = 1.0
	keys_bar.offset_left = 32
	keys_bar.offset_top = -62
	keys_bar.offset_right = 1300
	keys_bar.offset_bottom = -26
	keys_bar.add_theme_constant_override("separation", 26)
	keys_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(keys_bar)

	coin_box = HBoxContainer.new()
	coin_box.anchor_left = 1.0
	coin_box.anchor_right = 1.0
	coin_box.anchor_top = 1.0
	coin_box.anchor_bottom = 1.0
	coin_box.offset_left = -420
	coin_box.offset_right = -32
	coin_box.offset_top = -66
	coin_box.offset_bottom = -24
	coin_box.alignment = BoxContainer.ALIGNMENT_END
	coin_box.add_theme_constant_override("separation", 10)
	coin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(coin_box)
	coin_next = Label.new()
	_style(coin_next, Mk.ui, 22, Color(0.95, 0.94, 0.9, 0.75))
	_outline(coin_next)
	coin_box.add_child(coin_next)
	var tk := Token.new()
	tk.custom_minimum_size = Vector2(30, 30)
	tk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_box.add_child(tk)
	coin_n = Label.new()
	_style(coin_n, Mk.ui_b, 33, TXT)
	_outline(coin_n)
	coin_box.add_child(coin_n)

	cross = Cross.new()
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.custom_minimum_size = Vector2(12, 12)
	cross.offset_left = -6
	cross.offset_top = -6
	cross.offset_right = 6
	cross.offset_bottom = 6
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross)
	prompt = HBoxContainer.new()
	prompt.set_anchors_preset(Control.PRESET_CENTER)
	prompt.offset_left = -300
	prompt.offset_right = 300
	prompt.offset_top = 26
	prompt.offset_bottom = 60
	prompt.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt.add_theme_constant_override("separation", 8)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt)

	toast = PanelContainer.new()
	toast.anchor_left = 0.5
	toast.anchor_right = 0.5
	toast.offset_top = 28
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.add_theme_stylebox_override("panel", _lcd_box(2, 22, 10))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.visible = false
	root.add_child(toast)
	toast_l = Label.new()
	_style(toast_l, Mk.ui, 22, AMBER)
	toast.add_child(toast_l)

	title_box = Control.new()
	title_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.visible = false
	root.add_child(title_box)
	var tv := VBoxContainer.new()
	tv.anchor_left = 0.0
	tv.anchor_right = 1.0
	tv.anchor_top = 0.0
	tv.anchor_bottom = 0.0
	tv.offset_top = 36
	tv.offset_bottom = 150
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 18)
	title_box.add_child(tv)
	var tl := Label.new()
	tl.text = "골목 뽑기방"
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style(tl, Mk.ui_b, 88, TXT)
	tl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	tl.add_theme_constant_override("shadow_offset_x", 4)
	tl.add_theme_constant_override("shadow_offset_y", 4)
	tv.add_child(tl)
	title_sub = Label.new()
	title_sub.text = "아무 키나 누르면 들어가요"
	title_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_sub.anchor_left = 0.0
	title_sub.anchor_right = 1.0
	title_sub.anchor_top = 1.0
	title_sub.anchor_bottom = 1.0
	title_sub.offset_top = -120
	title_sub.offset_bottom = -80
	_style(title_sub, Mk.ui, 33, AMBER)
	_outline(title_sub)
	title_box.add_child(title_sub)
	var credit := Label.new()
	credit.text = "YOOL 제작"
	credit.anchor_left = 1.0
	credit.anchor_right = 1.0
	credit.anchor_top = 1.0
	credit.anchor_bottom = 1.0
	credit.offset_left = -200
	credit.offset_right = -32
	credit.offset_top = -56
	credit.offset_bottom = -26
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style(credit, Mk.ui, 22, Color(0.95, 0.94, 0.9, 0.6))
	title_box.add_child(credit)

	if Save.mobile():
		touch = TouchPad.new()
		touch.visible = false
		root.add_child(touch)

	_build_shot_layer()
	_build_menu()

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)


# --- helpers -----------------------------------------------------------------------

func _style(c: Control, f: Font, size: int, col: Color) -> void:
	c.add_theme_font_override("font", f)
	c.add_theme_font_size_override("font_size", size)
	c.add_theme_color_override("font_color", col)


func _outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.06, 0.85))
	l.add_theme_constant_override("outline_size", 6)


func _lcd_box(border: int, mx: int, my: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = SCREEN
	sb.border_color = BEZEL
	sb.set_border_width_all(border)
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	return sb


func _keycap(key: String) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = KEY_BG
	sb.border_color = KEY_EDGE
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(30, 32)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = key
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style(l, Mk.ui_b, 22, KEY_INK)
	p.add_child(l)
	return p


## One hint: keycaps, then what they do. Clickable when it has an action.
func _hint_item(keys: Array, text: String, action: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	for k in keys:
		h.add_child(_keycap(k))
	var l := Label.new()
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style(l, Mk.ui, 22, TXT)
	_outline(l)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(4, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(gap)
	h.add_child(l)
	if action != "":
		h.mouse_filter = Control.MOUSE_FILTER_STOP
		h.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		h.mouse_entered.connect(func() -> void: l.add_theme_color_override("font_color", AMBER))
		h.mouse_exited.connect(func() -> void: l.add_theme_color_override("font_color", TXT))
		h.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				Sfx.play("click")
				act.emit(action))
	else:
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


# --- in-game layer -----------------------------------------------------------------

## items: [[keys:Array, text, action], ...]
func set_keys(items: Array) -> void:
	var sig := str(items)
	if sig == _keys_sig:
		return
	_keys_sig = sig
	for c in keys_bar.get_children():
		keys_bar.remove_child(c)
		c.queue_free()
	for it in items:
		keys_bar.add_child(_hint_item(it[0], it[1], it[2]))


func set_prompt(keys: Array, text: String) -> void:
	var sig := str(keys) + text
	if sig == _prompt_sig:
		return
	_prompt_sig = sig
	for c in prompt.get_children():
		prompt.remove_child(c)
		c.queue_free()
	if text != "":
		prompt.add_child(_hint_item(keys, text, ""))


func set_coins(n: int, next_s: float) -> void:
	var t := "× %d" % n
	if coin_n.text != t:
		coin_n.text = t
	var s := "" if next_s <= 0.0 else "다음 코인 %d초" % ceili(next_s)
	if coin_next.text != s:
		coin_next.text = s


func show_layer(mode: String) -> void:
	var play := mode == "walk" or mode == "machine" or mode == "inspect"
	keys_bar.visible = play and touch == null
	if touch != null:
		touch.visible = play
		touch.look_on = mode == "walk"
		touch.reset()
	coin_box.visible = play
	cross.visible = mode == "walk"
	prompt.visible = mode == "walk"
	title_box.visible = mode == "title"


func toast_msg(text: String, dur := 3.0) -> void:
	toast_l.text = text
	toast.visible = true
	toast.reset_size()
	toast_t = dur


func fade_to(a: float, dur: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, dur)
	return tw


func set_fade(a: float) -> void:
	fade.color.a = a


func _process(delta: float) -> void:
	_blink += delta
	if title_box.visible:
		title_sub.modulate.a = 0.45 + 0.55 * absf(sin(_blink * 2.2))
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.0:
			toast.visible = false


# --- service-menu screen -------------------------------------------------------------

func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.visible = false
	add_child(menu)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.03, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var frame := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = BEZEL
	fsb.border_color = Color("#3a3d44")
	fsb.set_border_width_all(1)
	fsb.set_corner_radius_all(4)
	fsb.content_margin_left = 16
	fsb.content_margin_right = 16
	fsb.content_margin_top = 16
	fsb.content_margin_bottom = 16
	frame.add_theme_stylebox_override("panel", fsb)
	center.add_child(frame)
	var screen := PanelContainer.new()
	var ssb := _lcd_box(1, 36, 26)
	ssb.border_color = Color("#27302a")
	screen.add_theme_stylebox_override("panel", ssb)
	screen.custom_minimum_size = Vector2(620, 0)
	frame.add_child(screen)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	screen.add_child(vb)
	var scan := Scan.new()
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(scan)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var h1 := Label.new()
	h1.text = "점검 메뉴"
	_style(h1, Mk.ui_b, 33, AMBER)
	head.add_child(h1)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	menu_sub = Label.new()
	menu_sub.text = "골목 뽑기방"
	menu_sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_style(menu_sub, Mk.ui, 22, AMBER_DIM)
	head.add_child(menu_sub)
	vb.add_child(_rule())
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	vb.add_child(list)
	vb.add_child(_rule())
	var foot := Label.new()
	foot.text = "눌러서 고르기" if Save.mobile() else "↑↓ 고르기    ←→ 바꾸기    Enter 확인    Esc 닫기"
	_style(foot, Mk.ui, 22, AMBER_DIM)
	vb.add_child(foot)


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(AMBER_DIM, 0.55)
	r.custom_minimum_size = Vector2(0, 2)
	return r


func menu_open() -> bool:
	return menu.visible


func hide_menu() -> void:
	menu.visible = false


## context: "walk", "machine", ... decides which rows the main page shows.
## keep: the action of the row that should get focus (after a value changes).
func show_menu(p: String, context := "", keep := "") -> void:
	page = p
	if context != "":
		ctx = context
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var first: Button = null
	var mob := Save.mobile()
	match p:
		"main":
			first = _row("계속하기", "resume")
			if ctx == "machine":
				_row("기계에서 물러나기", "leave")
			_row("설정", "settings")
			_row("조작 방법", "help")
			_row("사진첩", "album")
			if update_ver != "":
				_row("새 버전 받기  " + update_ver, "update")
			_row("기록 지우기", "reset")
			if not OS.has_feature("web") and not mob:
				_row("게임 끝내기", "quit")
		"settings":
			first = _row("배경음  " + _bar(int(Save.data.bgm)), "bgm", false, true)
			_row("효과음  " + _bar(int(Save.data.sfx)), "sfx", false, true)
			if not mob:
				_row("화면  " + ("전체 화면" if bool(Save.data.full) else "창"), "full", false, true)
			_row("그래픽  " + ["낮음", "보통", "높음"][int(Save.data.quality)], "quality", false, true)
			_row(("화면 끌기 감도  " if mob else "마우스 감도  ") + ["느리게", "보통", "빠르게"][int(Save.data.sens)], "sens", false, true)
			_row("돌아가기", "back")
		"help":
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 30)
			g.add_theme_constant_override("v_separation", 8)
			var rows: Array
			if mob:
				rows = [
					["걷기", "왼쪽 아래를 누른 채 움직이기"],
					["둘러보기", "오른쪽 화면 끌기"],
					["기계 앞에 서기", "기계를 보고 [사용]"],
					["집게 옮기기", "왼쪽 아래를 누른 채 움직이기"],
					["집게 내리기", "[내리기] · 노란 버튼 누르기"],
					["시점 바꾸기", "[시점] · 옆에서 보면 앞뒤가 잘 보여요"],
					["인형 꺼내기", "[꺼내기] · 꺼내는 곳 누르기"],
					["사진 찍기", "[사진]"],
				]
			else:
				rows = [
					["걷기", "W A S D · 마우스로 둘러보기"],
					["기계 앞에 서기", "E (기계를 바라보고)"],
					["코인 넣기", "E · 코인 넣는 곳 클릭"],
					["집게 옮기기", "방향키 · 조이스틱 끌기"],
					["집게 내리기", "Space · 노란 버튼 클릭"],
					["시점 바꾸기", "C · 옆에서 보면 앞뒤가 잘 보여요"],
					["인형 꺼내기", "F · 꺼내는 곳 클릭"],
					["기계에서 물러나기", "Q"],
					["사진 찍기", "P"],
					["전체 화면", "F11"],
					["게임패드", "왼쪽 스틱 · A · X 코인 · B 물러나기"],
				]
			for pair in rows:
				var a := Label.new()
				a.text = pair[0]
				_style(a, Mk.ui, 22, AMBER)
				g.add_child(a)
				var b := Label.new()
				b.text = pair[1]
				_style(b, Mk.ui, 22, AMBER_DIM)
				g.add_child(b)
			list.add_child(g)
			_note("코인은 30초마다 1개씩 생기고 10개까지 모여요. 기계마다 다섯 번 연속으로 놓치면 행운 램프가 다 켜지고, 다음 판은 집게 힘이 세져요. 한 기계의 인형을 다 모으면 코인 10개를 선물로 받아요.")
			first = _row("돌아가기", "back")
		"album":
			if album_list.is_empty():
				_note("아직 찍은 사진이 없어요. 가게에서 P를 누르면 지금 보이는 모습을 사진으로 남겨요." if not mob else "아직 찍은 사진이 없어요. 오른쪽 위 [사진]을 누르면 지금 보이는 모습을 사진으로 남겨요.")
			else:
				var g2 := GridContainer.new()
				g2.columns = 3
				g2.add_theme_constant_override("h_separation", 10)
				g2.add_theme_constant_override("v_separation", 10)
				for path in album_list:
					var im := Image.load_from_file(path)
					if im == null or im.is_empty():
						continue
					im.resize(176, 99, Image.INTERPOLATE_BILINEAR)
					var tr := TextureRect.new()
					tr.texture = ImageTexture.create_from_image(im)
					tr.custom_minimum_size = Vector2(176, 99)
					g2.add_child(tr)
				list.add_child(g2)
			_note("저장 위치: " + album_where)
			if not mob and not album_list.is_empty():
				first = _row("사진 폴더 열기", "photos_open")
			var bk := _row("돌아가기", "back")
			if first == null:
				first = bk
		"reset":
			_note("뽑은 인형, 코인, 행운 램프가 모두 처음 상태로 돌아가요. 설정은 그대로예요. 지운 기록은 되돌릴 수 없어요.")
			first = _row("그대로 두기", "back")
			_row("모두 지우기", "reset_yes", true)
	menu.visible = true
	if keep != "":
		for c in list.get_children():
			if c is Button and c.get_meta("action", "") == keep:
				first = c
	if first != null:
		first.call_deferred("grab_focus")


func show_album(paths: Array, where: String) -> void:
	album_list = paths
	album_where = where
	show_menu("album")


func _build_shot_layer() -> void:
	shot_layer = Control.new()
	shot_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	shot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shot_layer)
	stamp = Label.new()
	stamp.anchor_left = 1.0
	stamp.anchor_right = 1.0
	stamp.anchor_top = 1.0
	stamp.anchor_bottom = 1.0
	stamp.offset_left = -520
	stamp.offset_right = -30
	stamp.offset_top = -64
	stamp.offset_bottom = -26
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style(stamp, Mk.ui_b, 22, Color("#ffd486"))
	_outline(stamp)
	stamp.visible = false
	shot_layer.add_child(stamp)
	flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shot_layer.add_child(flash)
	print_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fbfaf6")
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 26
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 8
	print_box.add_theme_stylebox_override("panel", sb)
	print_box.anchor_left = 1.0
	print_box.anchor_right = 1.0
	print_box.anchor_top = 1.0
	print_box.anchor_bottom = 1.0
	print_box.offset_left = -400
	print_box.offset_right = -64
	print_box.offset_top = -340
	print_box.offset_bottom = -126
	print_box.rotation_degrees = -3.0
	print_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_box.visible = false
	shot_layer.add_child(print_box)
	print_tex = TextureRect.new()
	print_tex.custom_minimum_size = Vector2(320, 180)
	print_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	print_box.add_child(print_tex)


## While a photo is taken: hide the usual screen text and show the date stamp.
func photo_prepare(on: bool) -> void:
	root.visible = not on
	print_box.visible = false if on else print_box.visible
	if on:
		var t := Time.get_date_dict_from_system()
		stamp.text = "골목 뽑기방 · %04d.%02d.%02d" % [t.year, t.month, t.day]
	stamp.visible = on


func photo_flash(img: Image) -> void:
	var small := img.duplicate() as Image
	small.resize(320, int(320.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	print_tex.texture = ImageTexture.create_from_image(small)
	flash.color.a = 0.85
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.35)
	print_box.visible = true
	print_box.modulate.a = 0.0
	var tp := create_tween()
	tp.tween_property(print_box, "modulate:a", 1.0, 0.2)
	tp.tween_interval(2.4)
	tp.tween_property(print_box, "modulate:a", 0.0, 0.4)
	tp.tween_callback(func() -> void: print_box.visible = false)


func _bar(v: int) -> String:
	return "■".repeat(v) + "□".repeat(10 - v)


## Joins Hangul syllables with a word joiner so lines only break at spaces.
func _keep_words(t: String) -> String:
	var out := ""
	for i in t.length():
		var ch := t[i]
		out += ch
		if i + 1 < t.length() and ch != " " and t[i + 1] != " ":
			out += "⁠"
	return out


func _note(t: String) -> void:
	_gap(6)
	var l := Label.new()
	l.text = _keep_words(t)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(548, 0)
	_style(l, Mk.ui, 22, AMBER_DIM)
	list.add_child(l)
	_gap(6)


func _gap(h: int) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	list.add_child(c)


## adjust: Enter/click/→ sends "<action>+", ← sends "<action>-".
func _row(text: String, action: String, danger := false, adjust := false) -> Button:
	var b := Button.new()
	b.text = "   " + text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.set_meta("action", action)
	var col := RED if danger else AMBER
	_style(b, Mk.ui, 33, Color(col, 0.62))
	for st in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, col)
	for sbn in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(sbn, StyleBoxEmpty.new())
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func() -> void: b.text = "▶ " + text)
	b.focus_exited.connect(func() -> void: b.text = "   " + text)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		act.emit(action + "+" if adjust else action))
	if adjust:
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
				b.accept_event()
				Sfx.play("click")
				act.emit(action + ("-" if e.is_action_pressed("ui_left") else "+")))
	list.add_child(b)
	return b


func _unhandled_input(e: InputEvent) -> void:
	if not menu.visible:
		return
	if e.is_action_pressed("menu") or e.is_action_pressed("leave"):
		get_viewport().set_input_as_handled()
		if page != "main":
			show_menu("main")
		else:
			act.emit("resume")
