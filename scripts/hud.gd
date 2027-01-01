class_name Hud
extends CanvasLayer
## Screen UI in the machine's own LED-panel style:
## keycap hints, coin counter, crosshair prompt, LED toast, service-menu screen, fades.

signal act(name: String)

const AMBER := Color("#ffb54a")
const AMBER_DIM := Color("#9a6a2e")
const RED := Color("#ff6a4a")
## 1.22: 메뉴는 종이 카드 (주황 점 글씨 화면을 그만 쓴다)
const M_INK := MenuKit.INK
const M_SOFT := MenuKit.SOFT
const M_PAPER := MenuKit.PAPER
const M_EDGE := MenuKit.EDGE
const M_RED := MenuKit.RED
const SCREEN := Color("#0b0e0c")
const BEZEL := Color("#1c1e22")
const KEY_BG := Color("#ecebe6")
const KEY_EDGE := Color("#a8a49a")
const KEY_INK := Color("#1d1c1a")
const TXT := Color("#f3f1ec")
const FRAMES := ["없음", "폴라로이드", "필름", "영수증"]
const DEVNOTE := [
	["1.6.1", "기계는 기계끼리 · 선반은 선반끼리, 새 칠판과 동네 날씨, 디지털 시계, 메뉴 정리, 에그 뽑기 위쪽 계란 고침"],
	["1.6.0", "Google 로그인과 게스트 시작, 폰 · PC 기록 맞추기, 매주 바뀌는 한정판 에그, 시간 선물과 바닥 코인, 동네 날씨와 시간, 더 넓어진 가게, 새로 꾸민 개발자 방, 더 사실적인 기계와 방"],
	["1.5.0", "게임 안에서 바로 업데이트"],
	["1.4.0", "도장 카드, 캡슐 뽑기와 열쇠고리, 봄 · 여름 한정 인형, 내 방, 인형 선물, 꾸미기 가게, 도감 완성 보상, 그래픽 자동 맞춤"],
	["1.3.0", "STAFF 문 너머: 2층 한정 기계, 지하 창고, 개발자 방. 인형 자세히 보기, 연습 모드, 기록 옮기기, 겹친 인형 바꾸기, 영수증, 오늘의 기계, 날씨, 사진 테두리"],
	["1.2.0", "4번 기계 바다 친구들, 사진 찍기와 사진첩"],
	["1.1.0", "계란이 기계, 에그 뽑기 기계와 에그 도감, 배경 음악, 설정, 안드로이드"],
	["1.0.0", "골목 뽑기방을 처음 열었어요"],
]

var root: Control
var keys_bar: HFlowContainer
var coin_box: HBoxContainer
var coin_n: Label
var coin_next: Label
var cross: Control
var prompt: HBoxContainer
var toast: PanelContainer
var alert: Alert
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
var update_bar: MenuKit.Prog
var _up_last := [-1.0, 0]   # [시각, 받은 바이트] 속도 재기용
var _up_speed := 0.0
var shot_layer: Control
var stamp: Label
var flash: ColorRect
var print_box: PanelContainer
var print_tex: TextureRect
var album_list: Array = []
var album_where := ""
var viewer: PlushViewer
var paper: Paper
var gear: Gear
var pads: Pads
var tablet: Tablet  # 운영진 태블릿 (1.19.0)
var booth: PhotoBooth  # 골목 네컷 (1.21.0)
var photos: Photos
var sheet: MenuSheet  # 먹을거리 고르는 화면 (1.14.4)
var treat_all := false  # 먹을거리 메뉴: 켜면 방 사람 모두에게 하나씩 (한턱 쏘기)
var menu_frame: Control
var frame_art: FrameArt
## Set by the game before it opens a page that needs it (기록 옮기기).
var pending: Dictionary = {}
var page_note := ""
var title_l: Label
var gift_edit: LineEdit
var nick_edit: LineEdit
var code_edit: LineEdit
var voice_back := "settings"
var mic_meter: Label
var looks_back := "together"  # 내 캐릭터 고르기를 연 곳: together, main, close(처음 고르기)
const TITLES := {"voice": "마이크 · 스피커", "tag": "운영자 태그", "start": "시작하기", "together": "같이 놀기", "tg_looks": "내 캐릭터", "tg_mem": "같이 있는 사람", "main": "메뉴", "records": "계정 · 기록", "settings": "설정", "help": "조작 방법", "album": "사진첩",
	"changer": "동전 교환기", "shop": "꾸미기 가게", "gift": "선물", "coin_gift": "코인 선물", "giftbox": "선물함",
	"update": "새 버전", "transfer": "기록 옮기기", "transfer_check": "기록 옮기기", "devnote": "개발 노트", "note": "쪽지",
	"reset": "기록 지우기", "prize": "경품 교환소", "vend": "간식 자판기", "cart": "골목 포장마차", "noodle": "모퉁이 국수", "svend": "가게 앞 자판기",
	"su_snack": "골목 슈퍼 · 과자 진열대", "su_fridge": "골목 슈퍼 · 음료 냉장고", "su_case": "골목 슈퍼 · 삼각김밥 칸",
	"su_ramen": "골목 슈퍼 · 컵라면", "su_ice": "골목 슈퍼 · 아이스크림 냉동고", "todo": "오늘의 할 일", "pa": "비상 방송", "radio": "무전기", "tel": "내선 전화", "wxctl": "날씨 제어기", "hvac": "냉난방 · 환기", "ops": "운영 컴퓨터", "tablet": "운영진 태블릿", "booth": "골목 네컷", "desk": "상황실 책상"}
const FOOD_PAGES := ["cart", "noodle", "svend", "su_snack", "su_fridge", "su_case", "su_ramen", "su_ice"]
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


## The border drawn over a photo while it is taken (사진 테두리).
class FrameArt:
	extends Control

	var style := 0
	var date := ""
	var when := ""

	func _draw() -> void:
		var w := size.x
		var h := size.y
		match style:
			1:
				var m := h * 0.035
				var b := h * 0.15
				var c := Color("#fbfaf6")
				draw_rect(Rect2(0, 0, w, m), c)
				draw_rect(Rect2(0, h - b, w, b), c)
				draw_rect(Rect2(0, 0, m, h), c)
				draw_rect(Rect2(w - m, 0, m, h), c)
				draw_rect(Rect2(m, m, w - 2.0 * m, h - m - b), Color(0, 0, 0, 0.18), false, 2.0)
				draw_string(Mk.font_pen, Vector2(m * 1.4, h - b * 0.36), "골목 뽑기방   " + date, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.065 * Mk.PEN_K), Color("#2b2723"))
			2:
				var bh := h * 0.1
				var black := Color("#121212")
				draw_rect(Rect2(0, 0, w, bh), black)
				draw_rect(Rect2(0, h - bh, w, bh), black)
				var hole := Vector2(h * 0.028, bh * 0.32)
				var step := h * 0.06
				var x := step * 0.4
				while x < w:
					draw_rect(Rect2(Vector2(x, bh * 0.12), hole), Color("#d8d2c4"))
					draw_rect(Rect2(Vector2(x, h - bh * 0.12 - hole.y), hole), Color("#d8d2c4"))
					x += step
				var fs := int(bh * 0.3)
				draw_string(Mk.ui_b, Vector2(w * 0.04, bh * 0.86), "GOLMOK 400", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffb54a"))
				draw_string(Mk.ui_b, Vector2(w * 0.04, h - bh * 0.5), "12A    골목 뽑기방    " + date, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffb54a"))
			3:
				var side := h * 0.03
				var top := h * 0.13
				var bot := h * 0.13
				var c := Color("#f7f5ef")
				var ink := Color("#2b2723")
				draw_rect(Rect2(0, 0, w, top), c)
				draw_rect(Rect2(0, h - bot, w, bot), c)
				draw_rect(Rect2(0, 0, side, h), c)
				draw_rect(Rect2(w - side, 0, side, h), c)
				var fs := int(h * 0.042)
				draw_string(Mk.ui_b, Vector2(0, top * 0.48), "골목 뽑기방  사진 영수증", HORIZONTAL_ALIGNMENT_CENTER, w, fs, ink)
				var dash := "- ".repeat(int(w / (fs * 0.62)))
				draw_string(Mk.ui, Vector2(0, top * 0.86), dash, HORIZONTAL_ALIGNMENT_CENTER, w, int(fs * 0.8), Color(ink, 0.5))
				draw_string(Mk.ui, Vector2(side * 1.6, h - bot * 0.42), when + "    찍어 줘서 고마워요", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
				var bx := w - side * 1.6 - h * 0.28
				var rng := RandomNumberGenerator.new()
				rng.seed = 7
				while bx < w - side * 1.6:
					var bw := rng.randf_range(1.0, 4.0)
					draw_rect(Rect2(bx, h - bot * 0.74, bw, bot * 0.5), ink)
					bx += bw + rng.randf_range(1.5, 4.0)


class Scan:
	extends Control

	func _draw() -> void:
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0, 0, 0, 0.1), 1.0)
			y += 4.0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	Mk.load_fonts()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	keys_bar = HFlowContainer.new()
	keys_bar.anchor_top = 1.0
	keys_bar.anchor_bottom = 1.0
	keys_bar.offset_left = 32
	keys_bar.offset_top = -62
	keys_bar.anchor_right = 1.0
	keys_bar.offset_right = -440
	keys_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys_bar.offset_bottom = -26
	keys_bar.add_theme_constant_override("h_separation", 26)
	keys_bar.add_theme_constant_override("v_separation", 8)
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
	# 1.22: 알림은 휴대폰 알림처럼 밝은 카드에 진한 글씨 (전에는 검은 화면에 주황 점 글씨라 읽기 힘들었다)
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color("#fbfaf6")
	tb.border_color = Color("#d6d0c3")
	tb.set_border_width_all(1)
	tb.set_corner_radius_all(12)
	tb.shadow_color = Color(0, 0, 0, 0.28)
	tb.shadow_size = 8
	tb.shadow_offset = Vector2(0, 3)
	tb.content_margin_left = 24
	tb.content_margin_right = 24
	tb.content_margin_top = 12
	tb.content_margin_bottom = 13
	toast.add_theme_stylebox_override("panel", tb)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.visible = false
	root.add_child(toast)
	toast_l = Label.new()
	_style(toast_l, Mk.font_b, 23, Color("#24272c"))
	toast_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_child(toast_l)
	alert = Alert.new()
	root.add_child(alert)

	title_box = Control.new()
	title_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.visible = false
	root.add_child(title_box)
	# the name painted like the shop's own sign, low on the left, so the picture behind it stays open
	var tv := VBoxContainer.new()
	tv.anchor_top = 1.0
	tv.anchor_bottom = 1.0
	tv.offset_left = 76
	tv.offset_right = 1000
	tv.offset_top = -330
	tv.offset_bottom = -60
	tv.alignment = BoxContainer.ALIGNMENT_END
	tv.add_theme_constant_override("separation", 2)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(tv)
	var tl := Label.new()
	tl.text = "골목 뽑기방"
	_style(tl, Mk.font_pen, 138, Color("#fff4df"))
	tl.add_theme_color_override("font_shadow_color", Color(0.08, 0.03, 0.02, 0.75))
	tl.add_theme_constant_override("shadow_offset_x", 3)
	tl.add_theme_constant_override("shadow_offset_y", 6)
	tl.add_theme_constant_override("shadow_outline_size", 14)
	tv.add_child(tl)
	title_sub = Label.new()
	title_sub.text = "아무 키나 누르면 들어가요" if not Save.mobile() else "화면을 누르면 들어가요"
	_style(title_sub, Mk.font_pen, 36, Color("#ffd9a0"))
	title_sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	title_sub.add_theme_constant_override("shadow_offset_y", 2)
	title_sub.add_theme_constant_override("shadow_outline_size", 8)
	tv.add_child(title_sub)
	var credit := Label.new()
	credit.text = "제작 은율 · QA 지우 / 한나 · 투자 TDS / YDS"
	credit.anchor_left = 1.0
	credit.anchor_right = 1.0
	credit.anchor_top = 1.0
	credit.anchor_bottom = 1.0
	credit.offset_left = -560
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
	viewer = PlushViewer.new()
	add_child(viewer)
	paper = Paper.new()
	add_child(paper)
	_build_ending()
	_build_film()
	_build_login()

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
		h.mouse_entered.connect(l.add_theme_color_override.bind("font_color", AMBER))
		h.mouse_exited.connect(l.add_theme_color_override.bind("font_color", TXT))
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
		# a dark backing so the hint stays readable over machine displays and posters
		var pc := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.04, 0.05, 0.07, 0.78)
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 10
		sb.content_margin_right = 12
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		pc.add_theme_stylebox_override("panel", sb)
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(_hint_item(keys, text, ""))
		prompt.add_child(pc)


func set_coins(n: int, next_s: float) -> void:
	var t := "× ∞" if bool(Save.data.get("free", false)) else "× %d" % n
	if t == "× ∞":
		next_s = 0.0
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
	if film_fx != null:
		film_fx.visible = mode in ["title", "intro"]


func toast_msg(text: String, dur := 3.0) -> void:
	toast_l.text = _keep_words(text)
	var tw := Mk.font_b.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x if Mk.font_b != null else 23.0 * text.length()
	toast_l.custom_minimum_size = Vector2(minf(760.0, tw + 6.0), 0)
	toast.visible = true
	toast.reset_size()
	toast.call_deferred("reset_size")
	toast_t = dur


func fade_to(a: float, dur: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, dur)
	return tw


func set_fade(a: float) -> void:
	fade.color.a = a


func _update_bar() -> void:
	if update_bar == null or not is_instance_valid(update_bar):
		return
	var up: Updater = get_parent().updater
	var got := up.got_bytes()
	var now := Time.get_ticks_msec() / 1000.0
	if float(_up_last[0]) < 0.0 or got < int(_up_last[1]):
		_up_last = [now, got]
		_up_speed = 0.0
	elif now - float(_up_last[0]) >= 0.5:
		var s := float(got - int(_up_last[1])) / (now - float(_up_last[0]))
		_up_speed = s if _up_speed <= 0.0 else lerpf(_up_speed, s, 0.3)
		_up_last = [now, got]
	update_bar.p = up.progress()
	update_bar.got = got
	update_bar.total = int(up.file.get("size", 0))
	update_bar.speed = _up_speed


func _process(delta: float) -> void:
	_blink += delta
	if menu.visible and page == "update":
		_update_bar()
	if menu.visible and page == "voice" and mic_meter != null and is_instance_valid(mic_meter):
		var lv: float = get_parent().together.mic_level
		mic_meter.text = "들어오는 소리  " + _bar(clampi(int(round(lv * 16.0)), 0, 10))
	if title_box.visible:
		title_sub.modulate.a = 0.45 + 0.55 * absf(sin(_blink * 2.2))
	if toast_t > 0.0:
		toast_t -= delta
		toast.visible = toast_t > 0.0 and not menu_open()
		if toast.visible:
			toast.reset_size()
			toast.position.x = (root.size.x - toast.size.x) / 2.0
			# under the red system notice while that is up
			toast.position.y = 28.0 if not alert.on() else 22.0 + Alert.H * alert.scale.y + 12.0


# --- service-menu screen -------------------------------------------------------------

var menu_foot: Label


func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.visible = false
	add_child(menu)
	menu_dim = ColorRect.new()
	menu_dim.color = Color(0.02, 0.025, 0.03, 0.6)
	menu_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(menu_dim)
	var bsh := Shader.new()
	bsh.code = BLUR
	menu_blur = ShaderMaterial.new()
	menu_blur.shader = bsh
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	menu_frame = center
	photos = Photos.new()
	add_child(photos)
	gear = Gear.new()
	gear.hud = self
	menu.add_child(gear)
	pads = Pads.new()
	pads.hud = self
	menu.add_child(pads)
	tablet = Tablet.new()
	tablet.hud = self
	menu.add_child(tablet)
	booth = PhotoBooth.new()
	booth.hud = self
	menu.add_child(booth)
	sheet = MenuSheet.new()
	sheet.hud = self
	menu.add_child(sheet)
	# 1.23: 넓은 종이 한 장. 왼쪽에 가게 사진과 내 모습, 오른쪽에 목록
	menu_card = PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = M_PAPER
	ssb.set_corner_radius_all(4)
	ssb.shadow_color = Color(0, 0, 0, 0.4)
	ssb.shadow_size = 30
	ssb.shadow_offset = Vector2(0, 10)
	ssb.set_content_margin_all(24)
	menu_card.add_theme_stylebox_override("panel", ssb)
	center.add_child(menu_card)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 34)
	menu_card.add_child(hb)
	menu_side = VBoxContainer.new()
	menu_side.custom_minimum_size = Vector2(344, 0)
	menu_side.add_theme_constant_override("separation", 16)
	hb.add_child(menu_side)
	side_pic = TextureRect.new()
	side_pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	side_pic.clip_contents = true
	side_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_side.add_child(side_pic)
	side_me = MenuKit.Me.new()
	menu_side.add_child(side_me)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 0)
	hb.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	vb.add_child(head)
	var h1 := Label.new()
	title_l = h1
	h1.text = "메뉴"
	_style(h1, MenuKit.serif(), 38, M_INK)
	head.add_child(h1)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	menu_sub = Label.new()
	menu_sub.text = "골목 뽑기방"
	menu_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style(menu_sub, Mk.font_r, 18, M_SOFT)
	head.add_child(menu_sub)
	menu_x = MenuKit.Shut.new()
	menu_x.pressed.connect(func() -> void:
		Sfx.play("click")
		act.emit("resume"))
	head.add_child(menu_x)
	var pad1 := Control.new()
	pad1.custom_minimum_size = Vector2(0, 12)
	vb.add_child(pad1)
	vb.add_child(_rule())
	menu_scroll = ScrollContainer.new()
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_scroll.follow_focus = true
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(menu_scroll)
	_thin_bar(menu_scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	menu_scroll.add_child(list)
	list.minimum_size_changed.connect(_fit_menu)
	vb.add_child(_rule())
	var fh := HBoxContainer.new()
	fh.custom_minimum_size = Vector2(0, 50)
	fh.add_theme_constant_override("separation", 20)
	vb.add_child(fh)
	menu_back = Button.new()
	menu_back.flat = true
	menu_back.custom_minimum_size = Vector2(0, 62 if Save.mobile() else 44)
	menu_back.size_flags_vertical = Control.SIZE_SHRINK_END
	_style(menu_back, Mk.font_b, 25 if Save.mobile() else 20, M_INK)
	for st in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		menu_back.add_theme_color_override(st, M_RED)
	for sbn in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		menu_back.add_theme_stylebox_override(sbn, StyleBoxEmpty.new())
	menu_back.mouse_entered.connect(menu_back.grab_focus)
	menu_back.pressed.connect(func() -> void:
		Sfx.play("click")
		act.emit(str(menu_back.get_meta("action", "back"))))
	fh.add_child(menu_back)
	var fs := Control.new()
	fs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fh.add_child(fs)
	var foot := Label.new()
	menu_foot = foot
	foot.size_flags_vertical = Control.SIZE_SHRINK_END
	foot.custom_minimum_size = Vector2(0, 44)
	foot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style(foot, Mk.font_r, 16, M_SOFT)
	fh.add_child(foot)


var menu_dim: ColorRect
var menu_blur: ShaderMaterial
var menu_card: PanelContainer
var menu_side: VBoxContainer
var side_pic: TextureRect
var side_me: MenuKit.Me
var menu_x: Button
var menu_scroll: ScrollContainer
var menu_back: Button
## 목록 안에서 줄을 넣는 곳 (두 줄로 나란히 놓을 때는 그 칸)
var _into: Container
const BLUR := """
shader_type canvas_item;
uniform sampler2D st : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void fragment() {
	vec2 p = SCREEN_PIXEL_SIZE * 9.0;
	vec3 c = textureLod(st, SCREEN_UV, 3.0).rgb * 2.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		c += textureLod(st, SCREEN_UV + vec2(cos(a), sin(a)) * p, 3.0).rgb;
	}
	c /= 10.0;
	COLOR = vec4(mix(c, vec3(0.05, 0.055, 0.065), 0.5), 1.0);
}
"""
## 쪽마다 왼쪽에 두는 가게 사진 (assets/ui)
const SIDE := {"main": "front", "records": "lift", "transfer": "lift", "transfer_check": "lift", "reset": "lift", "settings": "desk", "voice": "desk", "tag": "desk",
	"help": "claw", "album": "booth", "together": "lounge", "tg_mem": "lounge", "tg_looks": "mirror", "gift": "prize", "coin_gift": "prize", "giftbox": "prize",
	"prize": "prize", "update": "road", "todo": "cart", "changer": "changer", "shop": "changer", "devnote": "road", "note": "road"}


const SIDE_LIST_H := 560.0


## 목록 길이에 맞춰 종이의 높이를 정한다 (너무 짧지도, 화면보다 길지도 않게).
func _fit_menu() -> void:
	if menu_scroll == null:
		return
	var h := list.get_combined_minimum_size().y
	# 왼쪽 사진이 있는 화면은 종이 높이를 하나로 둔다: 사진 칸의 비율이 늘 같아 사진이 화면마다 다르게 잘리지 않고,
	# 화면을 넘길 때 종이 크기가 바뀌지 않는다. 더 긴 목록은 안에서 굴린다.
	if Save.mobile():
		var available := maxf(160.0, root.size.y - 190.0)
		menu_scroll.custom_minimum_size.y = clampf(h, 120.0, minf(560.0, available))
	else:
		menu_scroll.custom_minimum_size.y = SIDE_LIST_H if menu_side.visible else clampf(h, 120.0, 640.0)


func _thin_bar(sc: ScrollContainer) -> void:
	var b := sc.get_v_scroll_bar()
	b.custom_minimum_size = Vector2(5, 0)
	var tr := StyleBoxFlat.new()
	tr.bg_color = Color(M_EDGE, 0.6)
	tr.content_margin_left = 5
	var gr := StyleBoxFlat.new()
	gr.bg_color = Color("#b9b5ab")
	gr.content_margin_left = 5
	b.add_theme_stylebox_override("scroll", tr)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		b.add_theme_stylebox_override(k, gr)


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = M_EDGE
	r.custom_minimum_size = Vector2(0, 1)
	return r


func menu_open() -> bool:
	var dx = get_parent().get("dex")
	return menu.visible or viewer.visible or paper.visible or ending.visible or login.visible or (dx != null and (dx as Control).visible)


# --- 도감 완성 엔딩 ---------------------------------------------------------------------

signal ending_closed

var ending: Control
var ending_box: VBoxContainer
var _ending_ready := false


func _build_ending() -> void:
	ending = Control.new()
	ending.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending.mouse_filter = Control.MOUSE_FILTER_STOP
	ending.visible = false
	add_child(ending)
	var bg := ColorRect.new()
	bg.color = Color("#0b0d10")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending.add_child(center)
	ending_box = VBoxContainer.new()
	ending_box.add_theme_constant_override("separation", 22)
	center.add_child(ending_box)
	ending.gui_input.connect(func(e: InputEvent) -> void:
		if _ending_ready and (e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
			_close_ending())


## lines: [text, size]; they come up one after another.
func show_ending(lines: Array) -> void:
	for c in ending_box.get_children():
		ending_box.remove_child(c)
		c.queue_free()
	_ending_ready = false
	ending.visible = true
	ending.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(ending, "modulate:a", 1.0, 1.2)
	for i in lines.size():
		var l := Label.new()
		l.text = str(lines[i][0])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style(l, Mk.ui_b if int(lines[i][1]) >= 44 else Mk.ui, int(lines[i][1]), TXT if i != 0 else AMBER)
		l.modulate.a = 0.0
		ending_box.add_child(l)
		tw.tween_property(l, "modulate:a", 1.0, 0.9)
		tw.tween_interval(0.6)
	var hint := Label.new()
	hint.text = "눌러서 돌아가기" if Save.mobile() else "아무 키나 누르면 돌아가요"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style(hint, Mk.ui, 22, AMBER_DIM)
	hint.modulate.a = 0.0
	ending_box.add_child(hint)
	tw.tween_property(hint, "modulate:a", 1.0, 0.6)
	tw.tween_callback(func() -> void: _ending_ready = true)


func _close_ending() -> void:
	if not ending.visible:
		return
	var tw := create_tween()
	tw.tween_property(ending, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func() -> void:
		ending.visible = false
		ending_closed.emit())


func hide_menu() -> void:
	keys_bar.modulate.a = 1.0
	menu.visible = false
	gear.close()
	pads.close()
	if tablet.visible:
		tablet.close()
	if booth.visible:
		booth.close()
	sheet.close()
	_stop_mic_test()
	if title_sub != null:
		title_sub.visible = true


## context: "walk", "machine", ... decides which rows the main page shows.
## keep: the action of the row that should get focus (after a value changes).
func show_menu(p: String, context := "", keep := "") -> void:
	if p != "voice":
		_stop_mic_test()
	var stay := page == p and menu.visible
	page = p
	_into = list
	menu_back.visible = false
	if title_sub != null:
		title_sub.visible = p != "start"
	if context != "":
		ctx = context
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var first: Button = null
	var mob := Save.mobile()
	var mem := -1
	if p.begins_with("tg_mem:"):
		mem = int(p.substr(7))
		p = "tg_mem"
	if title_l != null:
		title_l.text = str(TITLES.get(p, "메뉴"))
	if menu_foot != null and not mob:
		menu_foot.text = "방향키로 고르기  ·  Enter 확인  ·  Esc 닫기" if p in ["main", "start"] else "방향키로 고르고 바꾸기  ·  Enter 확인  ·  Esc 뒤로"
	_dress_menu(p, stay)
	match p:
		"main":
			# 1.23: 맨 위에 계속하기, 자주 쓰는 여섯은 사진으로, 나머지는 두 줄 목록
			var tg: Together = get_parent().together
			_gap(16)
			var top := HBoxContainer.new()
			top.add_theme_constant_override("separation", 14)
			list.add_child(top)
			first = _big(top, "계속하기", "기계에서 하던 것 이어서" if ctx == "machine" else "가게로 돌아가기", "resume", true)
			if ctx == "machine":
				_big(top, "기계에서 물러나기", "", "leave", false)
			_gap(18)
			var gr := GridContainer.new()
			gr.columns = 3
			gr.add_theme_constant_override("h_separation", 18)
			gr.add_theme_constant_override("v_separation", 14)
			list.add_child(gr)
			_tile(gr, "같이 놀기", ("방 %s · %d/%d명" % [tg.code, tg.head_count(), Together.MAX_PLAYERS]) if tg.in_room() else ("연결하는 중" if tg.state != "off" else "친구와 방 코드로"), "together", "t_together")
			_tile(gr, "전체 도감", "%d종 모았어요" % Save.kinds(), "dex", "t_dex")
			_tile(gr, "오늘의 할 일", "다 했어요" if Save.todo_left() == 0 else "%d개 남았어요" % Save.todo_left(), "todo", "t_todo")
			_tile(gr, "내 캐릭터", Together.look_name(tg.look()) if tg.look() != "" else "고르기", "my_look", "")
			_tile(gr, "사진첩", "%d장" % album_count(), "album", "t_album")
			_tile(gr, "선물", "코인 · 인형 코드 주고받기", "gift", "t_gift")
			_gap(6)
			_two()
			_row(_pair("설정", "소리 · 화면 · 조작"), "settings")
			var acc := str(Save.data.account)
			_row(_pair("계정 · 기록", "로그인 안 함" if acc == "" else acc.get_slice("@", 0)), "records")
			var cm: Comms = get_parent().comms
			if cm != null and cm.has_radio:
				_row(_pair("무전기", "" if mob else "B"), "radio")
			if get_parent().may_tablet() and get_parent().mode == "walk":
				_row(_pair("운영진 태블릿", "" if mob else "G"), "tablet")
			if update_ver != "":
				_row(_pair("새 버전 받기", update_ver), "update_page")
			if not OS.has_feature("web") and not mob:
				_row(_pair("게임 끝내기", "기록은 저장돼 있어요"), "quit")
			_into = list
			_gap(10)
		"records":
			var acc2 := str(Save.data.account)
			first = _row(_pair("계정", ("로그인 안 함" if acc2 == "" else (acc2.get_slice("@", 0) + (" · 운영진" if Save.is_admin() else "")))), "account")
			_row("기록 옮기기", "transfer")
			_row("기록 지우기", "reset", true)
			_row("돌아가기", "back")
		"settings":
			_section("놀이")
			first = _switch("연습 모드", bool(Save.data.practice), "practice")
			_row(_pair("날씨 지역", str(Save.data.region) if str(Save.data.region) != "" else "자동 (지금 위치)"), "region", false, true)
			_switch("운영진이 모르는 말 찾아보기", Mind.wanted(), "web_look")
			_section("소리")
			_volume("배경음", "bgm", "bgm")
			_volume("효과음", "sfx", "sfx")
			_volume("환경 소리", "env", "env")
			_volume("목소리", "voice_vol", "tg_vc_vol")
			_row(_pair("마이크 · 스피커", Together.dev_name(AudioServer.input_device)), "tg_vc_page")
			_section("화면")
			if not mob:
				_switch("전체 화면", bool(Save.data.full), "full")
			_row(_pair("그래픽", ["낮음", "보통", "높음"][int(Save.data.quality)] + ("  (자동으로 맞춤)" if bool(Save.data.q_auto) and not bool(Save.data.q_user) else "")), "quality", false, true)
			_section("조작")
			_volume("화면 끌기 감도" if mob else "마우스 감도", "sens10", "sens")
			_section("사진")
			_row(_pair("사진 테두리", FRAMES[int(Save.data.frame)]), "frame", false, true)
			if page_note != "":
				_note(page_note)
				page_note = ""
			if Save.is_admin():
				_section("관리")
				_row(_pair("운영자 태그", "%s · %s" % [Together.TAG_FONTS[int(Save.data.get("tag_font", 0))][0], Together.TAG_COLORS[int(Save.data.get("tag_col", 0))][0]]), "tag_page")
			_section("그 밖에")
			_row("조작 방법", "help")
			_row("처음 설정으로 되돌리기", "settings_reset")
			_row("돌아가기", "back")
		"tag":
			var tf := int(Save.data.get("tag_font", 0))
			var tc := int(Save.data.get("tag_col", 0))
			var who_ := str(Save.data.get("nick", "")) if str(Save.data.get("nick", "")) != "" else "이름"
			_gap(14)
			var pb := PanelContainer.new()
			var pbs := StyleBoxFlat.new()
			pbs.bg_color = Color("#2a3038")
			pbs.set_content_margin_all(16)
			pb.add_theme_stylebox_override("panel", pbs)
			list.add_child(pb)
			var pv := Label.new()
			pv.text = Together.tag_word(Together.my_tf()) + " " + who_
			pv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_style(pv, Together.font_of(tf), 40, Together.color_of(tc))
			pb.add_child(pv)
			if tc == Together.TAG_COLORS.size() - 1:
				var ptw := pv.create_tween().set_loops()
				ptw.tween_method(func(h: float) -> void: pv.add_theme_color_override("font_color", Color.from_hsv(h, 0.62, 1.0)), 0.0, 1.0, 6.0)
			_section("글씨체")
			_gap(8)
			var fg := GridContainer.new()
			fg.columns = 4
			fg.add_theme_constant_override("h_separation", 12)
			fg.add_theme_constant_override("v_separation", 12)
			list.add_child(fg)
			for i in Together.TAG_FONTS.size():
				var lb := _letter(fg, "tg_font=%d" % i, str(Together.TAG_FONTS[i][0]), i == tf)
				lb.font = Together.font_of(i)
				lb.word = "운영자"
				if i == tf:
					first = lb
			_section("색")
			_gap(8)
			var cg := GridContainer.new()
			cg.columns = 5
			cg.add_theme_constant_override("h_separation", 12)
			cg.add_theme_constant_override("v_separation", 12)
			list.add_child(cg)
			for i in Together.TAG_COLORS.size():
				var lc := _letter(cg, "tg_col=%d" % i, str(Together.TAG_COLORS[i][0]), i == tc)
				lc.col = Together.color_of(i)
			_note("같이 놀기에서 운영자 이름 앞에 붙는 태그예요.")
			_row("돌아가기", "back")
		"help":
			_gap(12)
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 34)
			g.add_theme_constant_override("v_separation", 9)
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
					["인형 자세히 보기", "선반 · 도감에서 인형 누르기"],
				]
			else:
				rows = [
					["걷기", "W A S D · 마우스로 둘러보기"],
					["달리기", "Shift를 누른 채 걷기"],
					["기계 앞에 서기", "E (기계를 바라보고)"],
					["코인 넣기", "E · 코인 넣는 곳 클릭"],
					["집게 옮기기", "방향키 · 조이스틱 끌기"],
					["집게 내리기", "Space · 노란 버튼 클릭"],
					["시점 바꾸기", "C · 옆에서 보면 앞뒤가 잘 보여요"],
					["인형 꺼내기", "F · 꺼내는 곳 클릭"],
					["기계에서 물러나기", "Q"],
					["사진 찍기", "P"],
					["인형 자세히 보기", "선반 · 도감에서 고르고 E"],
					["전체 화면", "F11"],
					["게임패드", "왼쪽 스틱 · A · X 코인 · B 물러나기"],
				]
			if Save.is_admin():
				rows.append(["날기 (운영자)", "[날기] · [위로] · [아래로]" if mob else "Space 두 번 · Space 위로 · Shift 아래로"])
				if not mob:
					rows.append(["관전 (운영자)", "Shift + P · 벽을 지나 자유롭게 둘러보기 · 휠로 빠르기"])
			for pair in rows:
				var a := Label.new()
				a.text = pair[0]
				_style(a, Mk.font_b, 24 if mob else 19, M_INK)
				g.add_child(a)
				var b := Label.new()
				b.text = pair[1]
				_style(b, Mk.font_r, 24 if mob else 19, M_SOFT)
				g.add_child(b)
			list.add_child(g)
			_note("코인은 20초마다 1개씩 생기고 15개까지 모여요. 동전 교환기에서 한 시간마다 코인 5개를 받을 수 있고, 가게 바닥에 떨어진 코인을 주울 수도 있어요. 기계마다 다섯 번 연속으로 놓치면 행운 램프가 다 켜지고, 다음 판은 집게 힘이 세져요. 한 기계의 인형을 다 모으면 코인 10개를 선물로 받아요. 날마다 처음 오면 코인 5개를 드려요. 도감을 모을수록 STAFF 문 너머로 갈 수 있어요.")
			first = _row("돌아가기", "back")
		"album":
			if album_list.is_empty():
				_note("아직 찍은 사진이 없어요. 가게에서 P를 누르면 지금 보이는 모습을 사진으로 남겨요." if not mob else "아직 찍은 사진이 없어요. 오른쪽 위 [사진]을 누르면 지금 보이는 모습을 사진으로 남겨요.")
			else:
				var g2 := GridContainer.new()
				g2.columns = 3
				g2.add_theme_constant_override("h_separation", 16)
				g2.add_theme_constant_override("v_separation", 16)
				_gap(16)
				for path in album_list:
					var im := Image.load_from_file(path)
					if im == null or im.is_empty():
						continue
					var k2 := minf(456.0 / im.get_width(), 256.0 / im.get_height())
					im.resize(maxi(1, int(im.get_width() * k2)), maxi(1, int(im.get_height() * k2)), Image.INTERPOLATE_BILINEAR)
					var fr := PanelContainer.new()
					var fsb2 := StyleBoxFlat.new()
					fsb2.bg_color = Color.WHITE
					fsb2.border_color = M_EDGE
					fsb2.set_border_width_all(1)
					fsb2.set_content_margin_all(7)
					fr.add_theme_stylebox_override("panel", fsb2)
					fr.z_index = 1
					var tr := TextureRect.new()
					tr.texture = ImageTexture.create_from_image(im)
					tr.custom_minimum_size = Vector2(212, 119)
					tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					fr.add_child(tr)
					if not mob:
						var pth: String = path
						fr.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
						fr.tooltip_text = "눌러서 크게 보기"
						fr.gui_input.connect(func(e: InputEvent) -> void:
							if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
								OS.shell_open(pth))
					g2.add_child(fr)
				list.add_child(g2)
				if not mob:
					_note("사진을 누르면 크게 열려요.")
			var wp := album_where.replace("\\", "/").split("/", false)
			_note("저장 위치: " + ("/".join(wp.slice(maxi(0, wp.size() - 2))) if wp.size() > 2 else album_where))
			if not mob and not album_list.is_empty():
				first = _row("사진 폴더 열기", "photos_open")
			var bk := _row("돌아가기", "back")
			if first == null:
				first = bk
		"changer":
			var nx := Save.next_coin()
			_note("내 코인 %d개 · %s" % [int(Save.data.coins), "가득 찼어요" if nx <= 0.0 else "다음 코인까지 %d초" % ceili(nx)])
			var hl := Save.hour_left()
			first = _row(_pair("시간 선물 받기", ("코인 %d개" % Save.HOURLY) if hl <= 0.0 else ("%d분 뒤" % ceili(hl / 60.0))), "hourly")
			var d := Save.dupes()
			_row(_pair("겹친 인형 바꾸기", ("%d개 → 코인 %d개" % [d[0], d[1]]) if int(d[0]) > 0 else "없음"), "exchange")
			_row("내 기록 영수증 뽑기", "receipt")
			_row("도장 카드 보기", "card")
			_row("꾸미기 가게", "shop")
			_row("닫기", "resume")
		"shop":
			_note("내 코인 %d개. 산 것은 언제든 다시 골라 쓸 수 있어요." % int(Save.data.coins))
			if page_note != "":
				_note(page_note)
			for item in Save.SHOP:
				var it: Array = Save.SHOP[item]
				var state := "쓰는 중" if Save.data.style[it[0]] == item else ("쓰기" if Save.owns(item) else "코인 %d" % int(it[2]))
				var b4 := _row(_pair("%s · %s" % [Save.SHOP_KIND[it[0]], it[1]], state), "buy:" + item)
				if first == null:
					first = b4
			_row("돌아가기", "changer")
		"together":
			var tg2: Together = get_parent().together
			if tg2.in_room():
				var cl := Label.new()
				cl.text = "방 코드  " + tg2.code
				_gap(12)
				_style(cl, Mk.font_b, 40, M_INK)
				list.add_child(cl)
				_note("%d/%d명%s%s · %s" % [tg2.head_count(), Together.MAX_PLAYERS, " · 잠김" if tg2.closed else "", " · 내가 반장" if tg2.is_leader() else (" · 출입 권한 받음" if tg2.has_pass() else ""),
					"채팅 · 인사 · 마이크는 오른쪽 [말] 버튼" if mob else "채팅 Enter · 인사 T · 마이크 M"])
				if page_note != "":
					_note(page_note)
					page_note = ""
				first = _row("코드 복사", "tg_copy")
				_section("나")
				_row(_pair("내 캐릭터", Together.look_name(tg2.look())), "tg_looks")
				if tg2.voice_ok:
					_switch("마이크", tg2.mic, "tg_mic", false)
				_row("마이크 · 스피커 설정", "tg_vc_page")
				_section("같이 있는 사람" + ("  · 고르면 권한 · 반장 · 내보내기" if tg2.is_leader() else ""))
				var mems: Array = tg2.members()
				if mems.is_empty():
					_note("아직 아무도 없어요")
				for id in mems:
					var pm: Dictionary = tg2.peers[id]
					var tags: Array = []
					if bool(pm.adm):
						tags.append("운영자")
					if id == tg2.leader:
						tags.append("반장")
					elif bool(pm.pass):
						tags.append("권한 받음")
					if tg2.blocked.has(id):
						tags.append("차단함")
					var mr := _row(_pair(str(pm.n), " · ".join(tags)), "tg_mem:%d" % id) as MenuKit.Row
					mr.face = str(pm.a)
					mr.custom_minimum_size.y = 58
				_section("방")
				if tg2.is_leader():
					_switch("방 잠그기", tg2.closed, "tg_close", false, "잠김", "열림")
				_row("방 나가기", "tg_leave", true)
			elif tg2.state != "off":
				_note("서버에 연결하는 중이에요. 한동안 쉬던 서버는 깨어나는 데 1분쯤 걸려요. 메뉴를 닫고 놀고 있어도 돼요.")
				first = _row("그만두기", "tg_leave")
			else:
				_note("방을 만들면 코드 4자리가 복사돼요. 친구는 그 코드로 들어와요. 기계는 한 사람씩 하고, 코인과 인형은 각자 기록에 남아요.")
				if page_note != "":
					_note(page_note)
					page_note = ""
				first = _row("새 방 만들기", "tg_create")
				_section("친구 방에 들어가기")
				code_edit = _edit("받은 방 코드 4자리", 4)
				code_edit.text = _clip_code()
				code_edit.text_submitted.connect(func(_t: String) -> void: act.emit("tg_join"))
				_row("코드로 들어가기" + ("  (복사한 코드)" if code_edit.text != "" else ""), "tg_join")
				_section("나")
				nick_edit = _edit("내 이름 (비우면 손님 이름)", 12)
				nick_edit.text = str(Save.data.get("nick", ""))
				_row(_pair("내 캐릭터", Together.look_name(tg2.look()) if tg2.look() != "" else "고양이"), "tg_looks")
				_row("마이크 · 스피커 설정", "tg_vc_page")
			_row("돌아가기", "back")
		"voice":
			var tgv: Together = get_parent().together
			_note("같이 놀기에서 쓰는 마이크와 친구 목소리를 맞춰요.")
			if page_note != "":
				_note(page_note)
				page_note = ""
			_section("마이크")
			first = _row(_pair("마이크", Together.dev_name(AudioServer.input_device)), "tg_vc_in", false, true)
			_volume("마이크 크기", "mic_gain", "tg_vc_gain")
			_switch("마이크 시험", tgv.mic_test, "tg_vc_test", false, "소리 보는 중", "꺼짐")
			mic_meter = null
			if tgv.mic_test:
				mic_meter = Label.new()
				_style(mic_meter, Mk.font_r, 22, M_INK)
				mic_meter.text = "들어오는 소리  " + _bar(0)
				list.add_child(mic_meter)
			_section("스피커")
			_row(_pair("소리 나오는 곳", Together.dev_name(AudioServer.output_device)), "tg_vc_out", false, true)
			_volume("친구 목소리 크기", "voice_vol", "tg_vc_vol")
			_switch("친구 목소리 듣기", bool(Save.data.get("voice_listen", true)), "tg_vc_listen", false)
			_row("돌아가기", "back")
		"start":
			var multi := bool(Save.data.get("start_multi", false))
			var me := str(Save.data.get("look", ""))
			if me == "" or (Plush.is_staff(me) and not Save.staff_has(me)):
				me = "cat"
			var other := "dog" if me != "dog" else "cat"
			var cards := HBoxContainer.new()
			cards.alignment = BoxContainer.ALIGNMENT_CENTER
			cards.add_theme_constant_override("separation", 18)
			var solo_b := _start_card("혼자 놀기", "일반", "내 가게에서 혼자 뽑기를 해요", [me], "start_solo")
			var multi_b := _start_card("같이 놀기", "멀티", "방 코드로 친구와 같은 가게에 모여 이야기도 나눠요", [me, other], "start_multi")
			cards.add_child(solo_b)
			cards.add_child(multi_b)
			_gap(6)
			list.add_child(cards)
			_gap(10)
			for pr in [[solo_b, multi_b], [multi_b, solo_b]]:
				var fa: Button = pr[0]
				var fb2: Button = pr[1]
				for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
					fa.set_focus_neighbor(side, fa.get_path_to(fb2))
			first = multi_b if multi else solo_b
		"tg_looks":
			var tg4: Together = get_parent().together
			if looks_back == "close":
				_note("내 캐릭터를 골라 주세요. 거울에 비치고, 같이 놀기에서 친구에게 이 모습으로 보여요. 인형을 뽑으면 그 인형으로도 바꿀 수 있고, 메뉴의 내 캐릭터에서 언제든 바꿔요.")
			if page_note != "":
				_note(page_note)
				page_note = ""
			elif looks_back != "close":
				_note("고양이 · 강아지나 뽑은 인형 중에서 골라요. 거울에 비치고, 같이 놀기에서 이 모습으로 보여요.")
			var cur := tg4.look()
			var ids := tg4.look_choices()
			var big := ids.size() <= 3
			var px := 168 if big else 104
			var cols := mini(ids.size(), 3 if big else 4)
			var grid := GridContainer.new()
			grid.columns = cols
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 12)
			for id in ids:
				var card := _look_card(str(id), str(id) == cur, px)
				grid.add_child(card)
				if first == null or str(id) == cur:
					first = card
			var cc := CenterContainer.new()
			cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cc.add_child(grid)
			_gap(6)
			list.add_child(cc)
			_gap(14)
			_leave(("이대로 할게요" if cur != "" else "나중에 고르기") if looks_back == "close" else "돌아가기", "tg_back")
		"tg_mem":
			var tg3: Together = get_parent().together
			var pm3: Dictionary = tg3.peers.get(mem, {})
			_gap(16)
			var who3 := MenuKit.Me.new()
			who3.face = str(pm3.get("a", "cat"))
			who3.title = ((Together.tag_word(int(pm3.get("tf", 0))) + " ") if bool(pm3.get("adm", false)) else "") + ("[반장] " if mem == tg3.leader else "") + str(pm3.get("n", ""))
			who3.sub = Together.look_name(who3.face)
			list.add_child(who3)
			_gap(10)
			if page_note != "":
				_note(page_note)
				page_note = ""
			if bool(pm3.get("adm", false)):
				_note("운영자는 방에서 내보내거나 차단할 수 없어요. 잠긴 곳에도 늘 들어갈 수 있어요.")
				if tg3.is_leader():
					first = _row("반장 넘기기", "tg_give:%d" % mem)
			else:
				if tg3.is_leader():
					first = _switch("잠긴 곳 출입 권한", bool(pm3.get("pass", false)), "tg_perm:%d" % mem, false, "줬어요", "안 줬어요")
					_row("반장 넘기기", "tg_give:%d" % mem)
					_row("방에서 내보내기", "tg_kick:%d" % mem, true)
				var bl := _row(_pair("차단 풀기", "차단함") if tg3.blocked.has(mem) else _pair("차단하기", "채팅 · 인사 · 목소리 안 보기"), "tg_block:%d" % mem)
				if first == null:
					first = bl
			var mb := _row("돌아가기", "together")
			if first == null:
				first = mb
		"gift":
			_note("인형이나 코인을 선물 코드로 만들어 친구에게 보내요. 받은 코드는 선물함에 넣어요.")
			if page_note != "":
				_note(page_note)
			first = _row("인형 선물하기", "gift_pick")
			_row("코인 선물하기", "coin_gift")
			_row("선물함", "giftbox")
			_row("돌아가기", "back")
		"coin_gift":
			var admin := Save.is_admin()
			_note("운영진은 코인이 없어도 얼마든지 만들 수 있어요." if admin else "내 코인 %d개. 고른 만큼 내 코인에서 빠지고, 코드를 넣은 사람이 받아요." % int(Save.data.coins))
			if page_note != "":
				_note(page_note)
			var amounts := [5, 10, 20, 50]
			if admin:
				amounts.append(Save.COIN_CAP)
			for n in amounts:
				var b5 := _row(_pair("코인 %d개" % n, "" if admin or int(Save.data.coins) >= n else "모자라요"), "coin_gift:%d" % n)
				if first == null:
					first = b5
			_row("돌아가기", "gift")
		"giftbox":
			_note("받은 선물 코드를 넣어요. 코인 코드는 직접 쳐도 되고, 인형 코드는 길어서 복사해 붙여 넣는 게 편해요.")
			if page_note != "":
				_note(page_note)
			gift_edit = LineEdit.new()
			gift_edit.placeholder_text = "예: CN-10-ABCDEF-1A2B3C"
			gift_edit.custom_minimum_size = Vector2(0, 52)
			gift_edit.add_theme_font_override("font", Mk.font_r)
			gift_edit.add_theme_font_size_override("font_size", 22)
			_paper_edit(gift_edit)
			gift_edit.text_submitted.connect(func(_t: String) -> void: act.emit("gift_redeem"))
			list.add_child(gift_edit)
			first = _row("넣은 코드로 받기", "gift_redeem")
			_row("복사한 코드 붙여 넣고 받기", "gift_take")
			_row("돌아가기", "gift")
		"update":
			var up: Updater = get_parent().updater
			match up.state:
				"found":
					_note("새 버전 %s이 나왔어요." % up.ver + (" " + up.notes if up.notes != "" else ""))
					if up.can_self_update():
						_note("게임 안에서 바로 받아 바꿀 수 있어요. 받을 크기 %s. 기록은 그대로 남아요." % up.size_mb())
						first = _row("지금 업데이트", "update_go")
					else:
						_note("내려받기 페이지에서 새 파일을 받아 주세요.")
				"downloading":
					_note("새 버전 %s 받는 중이에요. 메뉴를 닫아도 계속 받아요." % up.ver)
					update_bar = MenuKit.Prog.new()
					_up_last = [-1.0, 0]
					list.add_child(update_bar)
					_update_bar()
					first = _row("그만두기", "update_cancel")
				"ready":
					if up.platform() == "android":
						_note("다 받았어요. '설치하기'를 누르면 휴대폰 설치 화면이 열려요. '업데이트'를 누르면 끝나요.")
						first = _row("설치하기", "update_apply")
					else:
						_note("다 받았어요. 다시 시작하면 %s으로 바뀌어요. 기록은 그대로예요." % up.ver)
						first = _row("지금 다시 시작", "update_apply")
				"error":
					_note("새 버전을 받지 못했어요. " + up.error)
					first = _row("다시 해 보기", "update_go")
			if page_note != "":
				_note(page_note)
			var pg := _row("내려받기 페이지 열기", "update")
			if first == null:
				first = pg
			_row("돌아가기", "back")
		"transfer":
			_note("기록을 글자 코드로 만들어 다른 기기로 옮겨요. 코드를 복사해서 메모나 메신저로 보내고, 다른 기기의 같은 메뉴에서 붙여 넣으면 돼요. 설정은 옮기지 않아요.")
			if page_note != "":
				_note(page_note)
			first = _row("기록 코드 복사하기", "copy_code")
			_row("복사한 코드로 가져오기", "paste_code")
			_row("돌아가기", "back")
		"transfer_check":
			_note(page_note)
			first = _row("그대로 두기", "transfer")
			_row("가져오기", "import_yes", true)
		"devnote":
			var g3 := GridContainer.new()
			g3.columns = 2
			g3.add_theme_constant_override("h_separation", 24)
			g3.add_theme_constant_override("v_separation", 6)
			for pair in DEVNOTE:
				var a3 := Label.new()
				a3.text = pair[0]
				_style(a3, Mk.font_b, 19, M_INK)
				g3.add_child(a3)
				var b3 := Label.new()
				b3.text = _keep_words(pair[1])
				b3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				b3.custom_minimum_size = Vector2(600, 0)
				_style(b3, Mk.font_r, 19, M_SOFT)
				g3.add_child(b3)
			list.add_child(g3)
			first = _row("닫기", "resume")
			if bool(Save.data.get("complete", false)):
				_row("엔딩 다시 보기", "ending")
		"note":
			_note("여기까지 와 줘서 고마워요. 이 방에서 골목 뽑기방의 인형과 기계를 하나씩 만들었어요. 선반에 있는 건 처음 만든 인형들이에요. 앞으로도 재미있는 인형을 많이 넣어 둘게요.")
			_note("— YOOL")
			first = _row("닫기", "resume")
		"prize":
			_note("겹친 인형 %d개가 있어요. 바꿔도 한 종류에 하나씩은 남아요." % int(Save.dupes()[0]))
			if page_note != "":
				_note(page_note)
				page_note = ""
			first = _row(_pair("처음 보는 인형 받기", "겹친 인형 %d개" % Arcade.NEW_COST), "prize_new")
			_row(_pair("큰 인형 받기", "겹친 인형 %d개" % Arcade.BIG_COST), "prize_big")
			_row("닫기", "resume")
		"todo":
			var td := Save.todo()
			_note("하루에 세 가지예요. 하나 끝낼 때마다 코인 %d개, 셋 다 끝내면 %d개를 더 드려요. 내일이 되면 새로 바뀌어요." % [Save.TODO_GIFT, Save.TODO_ALL])
			for id in td.ids:
				var gd: Array = Save.TODO[id]
				var dn := Save.todo_done(id)
				var r := _row(_pair(str(gd[2]), "끝났어요" if dn else "%d / %d" % [int((td.prog as Dictionary).get(id, 0)), int(gd[1])]), "resume")
				if first == null:
					first = r
			if bool(td.all):
				_note("오늘 할 일을 다 했어요. 내일 또 만나요!")
			_row("닫기", "resume")
		"reset":
			_note("뽑은 인형, 코인, 행운 램프가 모두 처음 상태로 돌아가요. 설정은 그대로예요. 지운 기록은 되돌릴 수 없어요.")
			first = _row("그대로 두기", "back")
			_row("모두 지우기", "reset_yes", true)
	menu.visible = true
	_fit_menu()
	# 무전기 · 비상 방송 are drawn as the equipment itself (1.14.3)
	var dev := p == "radio" or p == "pa"
	var pad := p in ["tel", "wxctl", "hvac", "ops"]
	# 먹을거리 고르기는 사진이 든 종이 메뉴 (1.14.4)
	var food := p == "vend" or p in FOOD_PAGES
	var tb := p == "tablet" or p == "booth" or p == "desk"
	menu_frame.visible = not dev and not food and not pad and not tb
	menu_dim.material = menu_blur if menu_frame.visible and not mob and int(Save.data.quality) > 0 else null
	if p == "tablet" or p == "desk":
		tablet.open(p)
	elif tablet.visible:
		tablet.close()
	if p == "booth":
		booth.open(p)
	elif booth.visible:
		booth.close()
	keys_bar.modulate.a = 0.0 if pad or tb else 1.0  # 기기 아래에 적힌 조작법과 겹치지 않게
	if pad:
		pads.open(p)
	else:
		pads.close()
	if dev:
		gear.open(p)
	else:
		gear.close()
	if food:
		sheet.open(p, keep)
	else:
		sheet.close()
	if keep != "":
		for bc in list.find_children("*", "Button", true, false):
			if bc.get_meta("action", "") == keep:
				first = bc
	if first == null and menu_back.visible:
		first = menu_back
	if first != null:
		# 단추 대신 번호를 넘긴다: 그 사이 다른 화면으로 바뀌어 단추가 지워져도 오류가 나지 않게
		_focus_later.call_deferred(first.get_instance_id())


func _focus_later(id: int) -> void:
	var c := instance_from_id(id) as Control if id != 0 else null
	if c != null and c.is_inside_tree():
		c.grab_focus()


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
	frame_art = FrameArt.new()
	frame_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_art.visible = false
	shot_layer.add_child(frame_art)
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
	if Save.mobile():
		print_box.anchor_left = 0.0
		print_box.anchor_right = 0.0
		print_box.anchor_top = 0.0
		print_box.anchor_bottom = 0.0
		var pw := minf(336.0, maxf(220.0, root.size.x - 32.0))
		print_box.offset_left = (root.size.x - pw) * 0.5
		print_box.offset_right = (root.size.x + pw) * 0.5
		print_box.offset_top = maxf(16.0, root.size.y * 0.06)
		print_box.offset_bottom = print_box.offset_top + pw * 0.64 + 42.0
	print_box.rotation_degrees = -3.0
	print_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_box.visible = false
	shot_layer.add_child(print_box)
	print_tex = TextureRect.new()
	var photo_w := 320.0 if not Save.mobile() else minf(320.0, maxf(200.0, root.size.x - 48.0))
	print_tex.custom_minimum_size = Vector2(photo_w, photo_w * 0.5625)
	print_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	print_box.add_child(print_tex)


## While a photo is taken: hide the usual screen text and show the date stamp.
func photo_prepare(on: bool) -> void:
	root.visible = not on
	print_box.visible = false if on else print_box.visible
	var fr := int(Save.data.frame)
	if on:
		var t := Time.get_datetime_dict_from_system()
		var d := "%04d.%02d.%02d" % [t.year, t.month, t.day]
		stamp.text = "골목 뽑기방 · " + d
		frame_art.style = fr
		frame_art.date = d
		frame_art.when = "%s  %02d:%02d" % [d, t.hour, t.minute]
		frame_art.queue_redraw()
	stamp.visible = on and fr == 0
	frame_art.visible = on and fr > 0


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


## "label    value" with the value lined up.
func _pair(label: String, value: String) -> String:
	return label + "\t" + value


# --- intro: film bars and a caption -----------------------------------------------------

var bars: Array = []
var caption: Label


const FILM := """
shader_type canvas_item;
uniform float vig = 0.5;
uniform float grain = 0.022;
void fragment() {
	vec2 u = (UV - 0.5) * vec2(1.0, 0.9);
	float v = smoothstep(0.1, 0.52, dot(u, u)) * vig;
	float n = fract(sin(dot(floor(FRAGCOORD.xy * 0.5) + fract(TIME * 7.0) * vec2(91.7, 37.3), vec2(12.9898, 78.233))) * 43758.5453);
	float g = grain * (1.0 - v);
	float a = v + g;
	COLOR = vec4(vec3(n) * g / max(a, 0.001), a * COLOR.a);
}
"""
var film_fx: ColorRect
var melt: TextureRect
var _melt_tw: Tween


## Keeps the picture on the screen and lets it melt away over what comes next.
func dissolve(dur := 0.7) -> void:
	if melt == null:
		return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	melt.texture = ImageTexture.create_from_image(img)
	melt.modulate.a = 1.0
	melt.visible = true
	if _melt_tw != null and _melt_tw.is_valid():
		_melt_tw.kill()
	_melt_tw = create_tween()
	_melt_tw.tween_interval(0.03)
	_melt_tw.tween_property(melt, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_SINE)
	_melt_tw.tween_callback(func() -> void:
		melt.visible = false
		melt.texture = null)


func _build_film() -> void:
	melt = TextureRect.new()
	melt.set_anchors_preset(Control.PRESET_FULL_RECT)
	melt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	melt.stretch_mode = TextureRect.STRETCH_SCALE
	melt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	melt.visible = false
	add_child(melt)
	move_child(melt, 0)
	film_fx = ColorRect.new()
	film_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	film_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = FILM
	var sm := ShaderMaterial.new()
	sm.shader = sh
	film_fx.material = sm
	film_fx.visible = false
	add_child(film_fx)
	move_child(film_fx, 1)
	for top in [true, false]:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.anchor_left = 0.0
		r.anchor_right = 1.0
		r.anchor_top = 0.0 if top else 1.0
		r.anchor_bottom = 0.0 if top else 1.0
		add_child(r)
		bars.append(r)
	caption = Label.new()
	caption.anchor_left = 0.0
	caption.anchor_right = 1.0
	caption.anchor_top = 1.0
	caption.anchor_bottom = 1.0
	caption.offset_top = -170
	caption.offset_bottom = -110
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style(caption, Mk.font_pen, 42, Color("#f2efe6"))
	caption.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	caption.add_theme_constant_override("shadow_offset_x", 2)
	caption.add_theme_constant_override("shadow_offset_y", 2)
	caption.modulate.a = 0.0
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	set_bars(0.0)


## h: bar height as a share of the screen height (0 hides them).
func set_bars(h: float) -> void:
	var px := h * 900.0
	(bars[0] as ColorRect).offset_top = 0.0
	(bars[0] as ColorRect).offset_bottom = px
	(bars[1] as ColorRect).offset_top = -px
	(bars[1] as ColorRect).offset_bottom = 0.0


func film(on: bool, dur := 0.8) -> void:
	var tw := create_tween()
	tw.tween_method(set_bars, 0.11 if not on else 0.0, 0.11 if on else 0.0, dur).set_trans(Tween.TRANS_SINE)


func show_caption(text: String, dur: float) -> void:
	caption.text = text
	var tw := create_tween()
	tw.tween_property(caption, "modulate:a", 1.0, 0.8)
	tw.tween_interval(maxf(0.2, dur - 1.6))
	tw.tween_property(caption, "modulate:a", 0.0, 0.8)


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
	_gap(12)
	var l := Label.new()
	l.text = _keep_words(t)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("line_spacing", 5)
	_style(l, Mk.font_r, 23 if Save.mobile() else 19, M_SOFT)
	list.add_child(l)
	_gap(10)


var _shot: LookShot


## 캐릭터 고르기 카드: 그림 위, 이름 아래. 누르면 그 캐릭터로 바꾼다.
## 찍은 사진 수 (메뉴의 사진첩 줄에 보인다).
func album_count() -> int:
	var d := DirAccess.open(get_parent()._photo_dir())
	if d == null:
		return 0
	var n := 0
	for f in d.get_files():
		if f.ends_with(".png"):
			n += 1
	return n


func _stop_mic_test() -> void:
	var tg = get_parent().get("together")
	if tg != null and tg.mic_test:
		tg.set_mic_test(false)


## 복사해 둔 글이 방 코드 모양이면 코드 칸에 미리 넣는다.
func _clip_code() -> String:
	var c := DisplayServer.clipboard_get().strip_edges().to_upper()
	if c.length() == 4 and RegEx.create_from_string("^[A-HJ-NP-Z2-9]{4}$").search(c) != null:
		return c
	return ""


func _shots() -> LookShot:
	if _shot == null:
		_shot = LookShot.new()
		add_child(_shot)
	return _shot


## 시작하기 카드: 큰 글자와 캐릭터 그림. 고른 카드는 밝고 굵은 테두리, 다른 카드는 흐리게.
func _start_card(title: String, tag: String, desc: String, ids: Array, action: String) -> Button:
	var b := Button.new()
	b.set_meta("action", action)
	b.custom_minimum_size = Vector2(288, 330)
	var base := StyleBoxFlat.new()
	base.bg_color = Color(M_INK, 0.04)
	base.border_color = Color(M_SOFT, 0.45)
	base.set_border_width_all(2)
	base.set_corner_radius_all(4)
	var lit := base.duplicate() as StyleBoxFlat
	lit.bg_color = Color(M_INK, 0.1)
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color(M_INK, 0.13)
	ring.border_color = M_INK
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("hover_pressed", lit)
	b.add_theme_stylebox_override("focus", ring)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 14
	vb.offset_right = -14
	vb.offset_top = 14
	vb.offset_bottom = -14
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.modulate = Color(1, 1, 1, 0.6)
	b.add_child(vb)
	var pics := HBoxContainer.new()
	pics.alignment = BoxContainer.ALIGNMENT_CENTER
	pics.add_theme_constant_override("separation", -14)
	pics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(pics)
	for id in ids:
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(136, 136) if ids.size() == 1 else Vector2(120, 136)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.z_index = 1
		pics.add_child(tr)
		_shots().show_on(str(id), tr)
	var tl := Label.new()
	tl.text = title
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(tl, Mk.font_b, 42, M_INK)
	vb.add_child(tl)
	var gl := Label.new()
	gl.text = tag
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(gl, Mk.font_r, 24, M_SOFT)
	vb.add_child(gl)
	var dl := Label.new()
	dl.text = _keep_words(desc)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.custom_minimum_size = Vector2(250, 0)
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(dl, Mk.font_r, 20, M_INK)
	vb.add_child(dl)
	# vb의 함수에 묶어 둔다: 메뉴를 지울 때 vb가 먼저 사라지면 연결도 같이 끊긴다
	b.focus_entered.connect(vb.set_modulate.bind(Color.WHITE))
	b.focus_exited.connect(vb.set_modulate.bind(Color(1, 1, 1, 0.6)))
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		act.emit(action))
	return b


func _look_card(id: String, now: bool, px: int) -> Button:
	_shots()
	var b := Button.new()
	b.set_meta("action", "tg_look:" + id)
	b.custom_minimum_size = Vector2(px + 64, px + 74)
	var base := StyleBoxFlat.new()
	base.bg_color = Color(M_INK, 0.1 if now else 0.03)
	base.border_color = Color(M_INK, 0.75) if now else Color(M_SOFT, 0.35)
	base.set_border_width_all(1)
	base.set_corner_radius_all(3)
	var lit := base.duplicate() as StyleBoxFlat
	lit.bg_color = Color(M_INK, 0.14)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = M_INK
	ring.set_border_width_all(3)
	ring.set_corner_radius_all(3)
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("hover_pressed", lit)
	b.add_theme_stylebox_override("focus", ring)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 6
	vb.offset_right = -6
	vb.offset_top = 8
	vb.offset_bottom = -6
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.z_index = 1
	vb.add_child(tr)
	_shot.show_on(id, tr)
	var nl := Label.new()
	nl.text = Together.look_name(id)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.clip_text = true
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(nl, Mk.font_b if px > 120 else Mk.font_r, 26 if px > 120 else 21, M_INK)
	vb.add_child(nl)
	var ml := Label.new()
	ml.text = "지금 모습" if now else ("운영진" if Plush.is_staff(id) else " ")
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(ml, Mk.font_r, 17, M_SOFT)
	vb.add_child(ml)
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		act.emit("tg_look:" + id))
	return b


func _wire(b: Button, action: String) -> void:
	b.set_meta("action", action)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		act.emit(action))


## 1.23: 메뉴 첫 쪽의 사진 버튼. pic이 비면 지금 내 캐릭터의 사진.
func _tile(par: Control, title: String, sub: String, action: String, pic: String) -> Button:
	var b := MenuKit.Tile.new()
	b.custom_minimum_size = Vector2(216, 166)
	b.title = title
	b.sub = sub
	if pic == "":
		b.face = _my_face()
	else:
		# 1.24: 장면을 잘라 쓰지 않고, 밝은 바탕에 물건 하나를 칸 높이에 맞춰 (사진첩도 늘 같은 그림)
		b.shot = pic
	_wire(b, action)
	par.add_child(b)
	return b


func _big(par: Control, title: String, sub: String, action: String, dark: bool) -> Button:
	var b := MenuKit.Big.new()
	b.custom_minimum_size = Vector2(0, 62)
	b.title = title
	b.sub = sub
	b.dark = dark
	if not dark:
		b.size_flags_stretch_ratio = 0.62
	_wire(b, action)
	par.add_child(b)
	return b


func _letter(par: Control, action: String, title: String, now: bool) -> MenuKit.Letter:
	var b := MenuKit.Letter.new()
	b.custom_minimum_size = Vector2(120, 84)
	b.title = title
	b.now = now
	_wire(b, action)
	par.add_child(b)
	return b


func _my_face() -> String:
	var id := str(Save.data.get("look", ""))
	return "cat" if id == "" or (Plush.is_staff(id) and not Save.staff_has(id)) else id


## 왼쪽 사진과 내 모습, 닫기 버튼, 종이의 너비
func _dress_menu(p: String, stay: bool) -> void:
	var plain := p == "start" or (p == "tg_looks" and looks_back == "close")
	var mobile := Save.mobile()
	menu_side.visible = not plain and not mobile
	var target_w := 820.0 if plain else 1190.0
	if mobile:
		target_w = minf(maxf(280.0, root.size.x - 28.0), target_w)
	menu_card.custom_minimum_size.x = 0.0 if p == "start" else target_w
	menu_card.custom_minimum_size.y = maxf(360.0, root.size.y - 24.0) if mobile and p != "start" else 0.0
	var card_style := menu_card.get_theme_stylebox("panel") as StyleBoxFlat
	if card_style != null:
		var margin := 14.0 if mobile else 24.0
		card_style.content_margin_left = margin
		card_style.content_margin_right = margin
		card_style.content_margin_top = margin
		card_style.content_margin_bottom = margin
	(menu_card.get_child(0) as HBoxContainer).add_theme_constant_override("separation", 0 if mobile else 34)
	menu_x.visible = p != "start"
	menu_sub.visible = p == "main" or p == "start"
	if not stay:
		menu_scroll.scroll_vertical = 0
	if plain:
		return
	side_pic.texture = MenuKit.pic(str(SIDE.get(p, "front")))
	side_me.face = _my_face()
	var nk := str(Save.data.get("nick", ""))
	side_me.title = nk if nk != "" else Together.look_name(side_me.face)
	side_me.sub = "코인 %d개 · 도감 %d종" % [int(Save.data.coins), Save.kinds()]
	side_me.queue_redraw()


## 두 줄로 나란히 놓는 목록을 시작한다.
func _two() -> void:
	var g := GridContainer.new()
	g.columns = 1 if Save.mobile() and root.size.x < 900.0 else 2
	g.add_theme_constant_override("h_separation", 28)
	g.add_theme_constant_override("v_separation", 0)
	list.add_child(g)
	_into = g


## 아래 왼쪽의 돌아가기 · 닫기
func _leave(text: String, action: String) -> Button:
	menu_back.text = text
	menu_back.set_meta("action", action)
	menu_back.visible = true
	return menu_back


## 켜고 끄는 줄. adj: ←→ 로도 바꾸는 줄 ("이름+" · "이름-"), 아니면 누를 때마다 "이름".
func _switch(text: String, on: bool, action: String, adj := true, yes := "켜짐", no := "꺼짐") -> Button:
	var b := _row(_pair(text, yes if on else no), action, false, adj) as MenuKit.Row
	b.kind = "switch"
	b.on = on
	b.both = adj
	return b


## 0–100 눈금. key: 저장하는 이름, action: 줄의 이름 (←→ 는 5씩, 끌면 1씩)
func _volume(text: String, key: String, action: String) -> Button:
	var b := _row(text, action) as MenuKit.Row
	b.kind = "slide"
	var main := get_parent()
	if key == "sens10":
		b.lo = 10.0
		b.step = 10.0
		b.v = int(Save.data.sens10) * 10.0
		b.on_set = func(v: float) -> void:
			Save.data.sens10 = clampi(roundi(v / 10.0), 1, 10)
		b.on_end = Save.save
	else:
		b.v = float(Save.data[key])
		b.on_set = func(v: float) -> void:
			main.set_volume(key, int(v), false)
		b.on_end = func() -> void:
			Save.save()
			if key != "bgm":
				Sfx.play("click")
	return b


func _gap(h: int) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(c)


## adjust: Enter/click/→ sends "<action>+", ← sends "<action>-".
func _row(text: String, action: String, danger := false, adjust := false) -> Button:
	if text == "돌아가기" or text == "닫기":
		return _leave(text, action)
	var b := MenuKit.Row.new()
	b.hud = self
	b.action = action
	b.label = text.get_slice("\t", 0)
	b.value = text.get_slice("\t", 1) if text.contains("\t") else ""
	b.danger = danger
	b.kind = "pick" if adjust else "go"
	b.custom_minimum_size = Vector2(0, 74 if Save.mobile() else 48)
	b.set_meta("action", action)
	b.pressed.connect(func() -> void:
		if b.kind == "slide":
			return
		Sfx.play("click")
		act.emit(action + "+" if adjust else action))
	_into.add_child(b)
	return b


func _unhandled_input(e: InputEvent) -> void:
	if ending.visible:
		if _ending_ready and (e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed():
			get_viewport().set_input_as_handled()
			_close_ending()
		return
	if login.visible:
		if e.is_action_pressed("menu") or e.is_action_pressed("leave") or e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			if login_waiting:
				login_choice.emit("cancel")
			elif login_cancel != "":
				login_choice.emit(login_cancel)
			elif login_ctx == "menu":
				login_choice.emit("close")
		return
	if not menu.visible:
		return
	# 이름 · 방 코드 칸에 쓰는 중에는 Q(ㅂ) · Backspace로 뒤로 가지 않는다
	if get_viewport().gui_get_focus_owner() is LineEdit and not e.is_action_pressed("menu"):
		return
	if e.is_action_pressed("menu") or e.is_action_pressed("leave"):
		get_viewport().set_input_as_handled()
		if page in ["changer", "devnote", "note", "main", "prize", "vend", "start", "todo", "pa", "radio", "tel", "wxctl", "hvac", "ops", "tablet", "booth", "desk"] or page in FOOD_PAGES:
			act.emit("resume")
		else:
			show_menu(back_page())


## Where 돌아가기 / Esc leads from the page that is open.
func back_page() -> String:
	if page == "tg_looks" and looks_back != "together":
		looks_back = "together"
		return "main"
	if str(page).begins_with("tg_"):
		return "together"
	match page:
		"transfer", "reset":
			return "records"
		"help", "tag":
			return "settings"
		"transfer_check":
			return "transfer"
		"shop":
			return "changer"
		"coin_gift", "giftbox":
			return "gift"
		"tg_looks", "tg_mem":
			return "together"
		"voice":
			return voice_back
	return "main"


func _edit(hint: String, n: int) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = hint
	le.max_length = n
	le.custom_minimum_size = Vector2(0, 52)
	le.add_theme_font_override("font", Mk.font_r)
	le.add_theme_font_size_override("font_size", 22)
	_paper_edit(le)
	list.add_child(le)
	return le


## 1.22: 종이 카드 위의 글 쓰는 칸: 흰 칸, 옅은 테두리, 진한 글씨.
func _paper_edit(le: LineEdit) -> void:
	var a := StyleBoxFlat.new()
	a.bg_color = Color.WHITE
	a.border_color = M_EDGE
	a.set_border_width_all(1)
	a.set_corner_radius_all(2)
	a.content_margin_left = 14
	a.content_margin_right = 14
	var f := a.duplicate() as StyleBoxFlat
	f.border_color = M_RED
	f.set_border_width_all(2)
	le.add_theme_stylebox_override("normal", a)
	le.add_theme_stylebox_override("focus", f)
	le.add_theme_color_override("font_color", M_INK)
	le.add_theme_color_override("font_placeholder_color", Color("#a99e8c"))
	le.add_theme_color_override("caret_color", M_RED)
	le.add_theme_color_override("selection_color", Color("#e9d7b8"))


## A small heading between groups of rows.
func _section(t: String) -> void:
	var l := Label.new()
	l.text = t
	_style(l, Mk.font_b, 19 if Save.mobile() else 16, MenuKit.FAINT)
	_gap(18)
	list.add_child(l)
	_gap(4)


# --- 로그인 -------------------------------------------------------------------------------------

## What the player chose on the login card: google, reopen, cancel, guest, start, logout, close,
## agree_go, agree_no, leave, leave_ok, back, terms, privacy.
signal login_choice(kind: String)

const INK := Color("#2b2723")
const PAPER := Color("#f4efe3")
const STAMP := Color("#c8323d")

var login: Control
var login_box: VBoxContainer
## "title" (the game starts after a choice) or "menu" (opened from the menu's 계정 row).
var login_ctx := "title"
var login_waiting := false
## Esc로 나갈 때의 선택 ("" 이면 로그인 카드의 기본)
var login_cancel := ""
var consent_all: Button
var consent_go: Button
var consent_no: Button


func _build_login() -> void:
	login = Control.new()
	login.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	login.visible = false
	add_child(login)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	login.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	login.add_child(center)
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.set_corner_radius_all(3)
	sb.shadow_color = Color(0, 0, 0, 0.42)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 8)
	sb.content_margin_left = 46.0
	sb.content_margin_right = 46.0
	sb.content_margin_top = 34.0
	sb.content_margin_bottom = 38.0
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(660, 0)
	center.add_child(card)
	login_box = VBoxContainer.new()
	login_box.add_theme_constant_override("separation", 12)
	card.add_child(login_box)


## The login card. ctx "title": the game starts after a choice; "menu": opened from the menu.
func show_login(ctx := "menu", err := "", note := "") -> void:
	login_ctx = ctx
	login_waiting = false
	_login_clear()
	var acc := str(Save.data.account)
	_login_head("어서 오세요" if ctx == "title" else "계정")
	if note != "":
		_login_err(note, INK)
	var first: Control
	if acc == "":
		_login_text("Google 계정으로 로그인하거나, 게스트로 바로 시작할 수 있어요. 로그인은 이 기기에만 기억돼요." if ctx == "title" else "Google 계정으로 로그인할 수 있어요. 로그인은 이 기기에만 기억돼요.")
		_login_err(err)
		first = _login_btn("Google 계정으로 로그인", "google", true)
		_login_btn("게스트로 시작" if ctx == "title" else "닫기", "guest" if ctx == "title" else "close", false)
		_login_links([["이용약관", "terms"], ["개인정보 처리방침", "privacy"]])
	else:
		var who := Label.new()
		who.text = acc + ("  · 운영진" if Save.is_admin() else "")
		_style(who, Mk.ui_b, 28, INK)
		login_box.add_child(who)
		var cl: Variant = get_parent().get("cloud") if get_parent() != null else null
		var sync := ""
		if cl != null and (cl as Cloud).on():
			sync = " 기록은 같은 계정으로 로그인한 폰·PC와 맞춰져요." + ("" if str((cl as Cloud).last) == "" else " (" + str((cl as Cloud).last) + ")")
		# 1.28.0: 로그인 유지가 끝난 계정은 기록이 맞춰지지 않는다 → 다시 연결하는 단추
		var off := str(Save.data.uid) == "" or str(Save.data.rt) == ""
		_login_text("로그인이 끝나서 기록이 맞춰지지 않고 있어요. 다시 연결하면 계정의 기록이 이 기기에 적용돼요." if off else "이 계정으로 로그인되어 있어요." + sync)
		_login_err(err)
		if off:
			_login_btn("Google 계정 다시 연결", "google_re", true)
		first = _login_btn("이 계정으로 시작" if ctx == "title" else "닫기", "start" if ctx == "title" else "close", not off)
		_login_btn("로그아웃", "logout", false)
		_login_links([["이용약관", "terms"], ["개인정보 처리방침", "privacy"], ["기록 지우고 탈퇴", "leave"]])
	_login_show(first)


## 1.19.0: 로그인하기 전에 받는 동의. 미리 체크된 것은 없고, 세 가지를 하나씩 또는 한 번에 고른다.
func show_consent(ctx := "menu") -> void:
	login_ctx = ctx
	login_waiting = false
	_login_clear()
	var old := str(Save.data.account) != ""
	_login_head("로그인 전에 확인해 주세요" if not old else "약관과 개인정보 안내가 생겼어요")
	if old:
		_login_text("%s 계정으로 계속하려면 아래 내용에 동의해 주세요. 동의하지 않으면 로그아웃돼요." % str(Save.data.account))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 5)
	for r in [["쓰는 목적", "로그인, 기기끼리 기록 맞추기, 운영진 확인"], ["받는 정보", "Google 계정의 이메일 주소 · 이름 · 프로필 사진 주소 · 계정 번호, 로그인 유지 정보, 게임 기록"],
			["두는 기간", "탈퇴하거나 지워 달라고 할 때까지"], ["저장하는 곳", "게임 기록은 서울, 로그인 정보는 미국에 있는 Google 서버"],
			["안 해도 돼요", "동의하지 않으면 게스트로 똑같이 놀 수 있어요. 기기끼리 기록만 맞춰지지 않아요"]]:
		for i in 2:
			var l := Label.new()
			l.text = _keep_words(str(r[i]))
			_style(l, Mk.ui_b if i == 0 or str(r[0]) in ["받는 정보", "두는 기간"] else Mk.ui, 20, Color(INK, 0.6) if i == 0 else INK)
			l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			if i == 1:
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.custom_minimum_size = Vector2(440, 0)
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(l)
	login_box.add_child(grid)
	var rule := ColorRect.new()
	rule.color = Color(INK, 0.18)
	rule.custom_minimum_size = Vector2(0, 1)
	login_box.add_child(rule)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	login_box.add_child(col)
	var boxes: Array[Button] = []
	var all := _check_row(col, "모두 동의해요", "", true)
	boxes.append(_check_row(col, "(필수) 만 14세 이상이에요", ""))
	boxes.append(_check_row(col, "(필수) 이용약관에 동의해요", "terms"))
	boxes.append(_check_row(col, "(필수) 개인정보를 위와 같이 모으고 쓰는 데 동의해요", "privacy"))
	var go := _login_btn("동의하고 계속하기" if old else "동의하고 Google 계정으로 로그인", "agree_go", true)
	go.disabled = true
	var no := _login_btn("동의하지 않고 로그아웃" if old else "로그인하지 않기", "agree_no", false)
	if old:
		_login_links([["온라인에 저장된 기록 지우고 탈퇴", "leave"]])
	var sync := func() -> void:
		var ok := boxes.all(func(b: Button) -> bool: return b.button_pressed)
		all.set_pressed_no_signal(ok)
		all.queue_redraw()
		go.disabled = not ok
		go.focus_mode = Control.FOCUS_ALL if ok else Control.FOCUS_NONE
	for b in boxes:
		b.toggled.connect(func(_on: bool) -> void: sync.call())
	all.toggled.connect(func(on: bool) -> void:
		for b in boxes:
			b.set_pressed_no_signal(on)
			b.queue_redraw()
		sync.call())
	go.focus_mode = Control.FOCUS_NONE
	_login_show(all)
	login_cancel = "agree_no" if not old else ""
	consent_all = all
	consent_go = go
	consent_no = no


## 동의 한 줄: 네모 칸과 글, 오른쪽에 내용 보기
func _check_row(par: Control, text: String, page_kind: String, strong := false) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	par.add_child(row)
	var b := Button.new()
	b.toggle_mode = true
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 45)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style(b, Mk.ui_b if strong else Mk.ui, 23 if strong else 22, INK)
	for st in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, INK)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(INK, 0.06 if st.begins_with("hover") else 0.0)
		sb.draw_center = st != "focus"
		sb.set_corner_radius_all(3)
		if st == "focus":
			sb.border_color = Color(INK, 0.55)
			sb.set_border_width_all(2)
		sb.content_margin_left = 46.0
		sb.content_margin_right = 8.0
		b.add_theme_stylebox_override(st, sb)
	b.draw.connect(func() -> void:
		var r := Rect2(9, b.size.y / 2.0 - 13.0, 26, 26)
		if b.button_pressed:
			b.draw_rect(r, INK)
			b.draw_polyline(PackedVector2Array([r.position + Vector2(6, 13.5), r.position + Vector2(11, 18.5), r.position + Vector2(20.5, 7.5)]), PAPER, 3.2, true)
		else:
			b.draw_rect(r, Color.WHITE)
			b.draw_rect(r, Color(INK, 0.6), false, 2.0))
	b.toggled.connect(func(_on: bool) -> void:
		b.queue_redraw()
		Sfx.play("click", -6.0))
	row.add_child(b)
	if page_kind != "":
		row.add_child(_link_btn("내용 보기", page_kind))
	return b


func _link_btn(text: String, kind: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	_style(b, Mk.ui, 20, Color(INK, 0.72))
	for st in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, INK)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.content_margin_left = 4.0
		sb.content_margin_right = 4.0
		if st == "focus":
			sb.border_color = Color(INK, 0.55)
			sb.set_border_width_all(2)
		b.add_theme_stylebox_override(st, sb)
	b.draw.connect(func() -> void:
		var y := b.size.y / 2.0 + 13.0
		b.draw_line(Vector2(5, y), Vector2(b.size.x - 5, y), Color(INK, 0.4), 1.0))
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		login_choice.emit(kind))
	return b


func _login_links(list: Array) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	for it in list:
		row.add_child(_link_btn(str(it[0]), str(it[1])))
	login_box.add_child(row)


## 탈퇴: 무엇이 지워지는지 알리고 한 번 더 묻는다.
func show_leave(working := false, err := "") -> void:
	_login_clear()
	login_cancel = "" if working else "back"
	_login_head("기록 지우고 탈퇴")
	if working:
		_login_text("온라인에 저장된 기록을 지우는 중이에요…")
		login.visible = true
		return
	_login_text("온라인에 저장된 게임 기록을 지우고 로그아웃해요. 지운 기록은 되돌릴 수 없어요.")
	_login_text("이 기기의 기록은 그대로 남아요. 그것도 지우려면 메뉴의 ‘계정 · 기록 › 기록 지우기’를 눌러 주세요. 다른 기기에도 로그인해 두었다면 거기서도 로그아웃해 주세요.")
	_login_err(err)
	var first := _login_btn("돌아가기", "back", true)
	_login_btn("지우고 탈퇴", "leave_ok", false)
	_login_show(first)


## While the browser is open for Google.
func login_wait() -> void:
	login_waiting = true
	_login_clear()
	_login_head("브라우저에서 로그인 중")
	_login_text("열린 브라우저 창에서 Google 계정을 고르면 게임으로 자동으로 돌아와요. 휴대폰에서는 로그인을 마친 뒤 게임으로 돌아와 주세요.")
	var first := _login_btn("브라우저 다시 열기", "reopen", true)
	_login_btn("취소", "cancel", false)
	_login_show(first)


func hide_login() -> void:
	login.visible = false
	login_waiting = false
	var m: Node = get_parent()
	if m != null and m.get("mode") == "walk" and m.get("touch_mode") == false and m.get("testing") == false and not menu.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _login_clear() -> void:
	login_cancel = ""
	for c in login_box.get_children():
		login_box.remove_child(c)
		c.queue_free()


func _login_head(t: String) -> void:
	var shop := Label.new()
	shop.text = "골목 뽑기방 회원 명부"
	_style(shop, Mk.ui_b, 20, STAMP)
	login_box.add_child(shop)
	var h := Label.new()
	h.text = t
	_style(h, Mk.font_pen, 42, INK)
	login_box.add_child(h)
	var rule := ColorRect.new()
	rule.color = Color(INK, 0.18)
	rule.custom_minimum_size = Vector2(0, 2)
	login_box.add_child(rule)


func _login_text(t: String) -> void:
	var l := Label.new()
	l.text = _keep_words(t)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(568, 0)
	_style(l, Mk.ui, 23, Color(INK, 0.78))
	login_box.add_child(l)


func _login_err(t: String, col := STAMP) -> void:
	if t == "":
		return
	var l := Label.new()
	l.text = _keep_words(t)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(568, 0)
	_style(l, Mk.ui_b, 22, col)
	login_box.add_child(l)


func _login_btn(text: String, kind: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 62)
	b.focus_mode = Control.FOCUS_ALL
	var fc := Color("#1f1f1f") if primary else INK
	_style(b, Mk.ui_b, 26, fc)
	for st in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, fc)
	var base := StyleBoxFlat.new()
	base.bg_color = Color.WHITE if primary else Color(PAPER, 0.0)
	base.border_color = Color("#c9c4b8") if primary else Color(INK, 0.45)
	base.set_border_width_all(1)
	base.set_corner_radius_all(4)
	base.content_margin_left = 18.0
	base.content_margin_right = 18.0
	var hover := base.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#f2f2f2") if primary else Color(INK, 0.06)
	var focus := base.duplicate() as StyleBoxFlat
	focus.border_color = INK
	focus.set_border_width_all(3)
	focus.draw_center = false
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("hover_pressed", hover)
	b.add_theme_stylebox_override("focus", focus)
	var off := base.duplicate() as StyleBoxFlat
	off.bg_color = Color(INK, 0.05)
	off.border_color = Color(INK, 0.12)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.4))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		login_choice.emit(kind))
	if login_box.get_child_count() > 0 and not (login_box.get_child(login_box.get_child_count() - 1) is Button):
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 6)
		login_box.add_child(gap)
	login_box.add_child(b)
	return b


func _login_show(first: Control) -> void:
	login.visible = true
	if get_parent() != null and get_parent().get("touch_mode") == false:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_focus_later.call_deferred(first.get_instance_id() if first != null else 0)
