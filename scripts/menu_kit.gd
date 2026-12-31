class_name MenuKit
extends RefCounted
## 1.23.0: Esc 메뉴의 부품. 사진이 든 넓은 종이 한 장에 얇은 줄로 나눈 목록, 켜고 끄는 스위치, 0–100 눈금, 사진 버튼.

const INK := Color("#1d232a")
const SOFT := Color("#6b7178")
const FAINT := Color("#9aa0a6")
const PAPER := Color("#f9f8f5")
const EDGE := Color("#dfddd7")
const RED := Color("#a8323a")
const LIT := Color("#efece4")

static var _serif: Font
static var _pic := {}


## 제목 글씨 (명조)
static func serif() -> Font:
	if _serif == null:
		_serif = load("res://assets/fonts/tag/SongMyung.ttf") as Font
		if _serif != null:
			_serif.fallbacks = [Mk.font_b]
	return _serif


## 메뉴에 쓰는 가게 사진 (assets/ui). 없으면 null.
static func pic(n: String) -> Texture2D:
	if not _pic.has(n):
		var p := "res://assets/ui/%s.webp" % n
		_pic[n] = load(p) if ResourceLoader.exists(p) else null
	return _pic[n]


## r을 꽉 채우도록 가운데를 잘라 그린다.
static func cover(c: CanvasItem, tex: Texture2D, r: Rect2, up := 0.5) -> void:
	if tex == null:
		c.draw_rect(r, Color("#d9d6cf"))
		return
	var s := tex.get_size()
	var k := maxf(r.size.x / s.x, r.size.y / s.y)
	var src := r.size / k
	c.draw_texture_rect_region(tex, r, Rect2(Vector2((s.x - src.x) / 2.0, (s.y - src.y) * up), src))


static func clip(f: Font, t: String, px: int, w: float) -> String:
	if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= w:
		return t
	while t.length() > 1 and f.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		t = t.left(-1)
	return t + "…"


## x: 왼쪽 끝 (al 0) · 가운데 (1) · 오른쪽 끝 (2), y: 글자의 가운데
static func say(c: CanvasItem, f: Font, t: String, x: float, y: float, px: int, col: Color, al := 0) -> float:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	c.draw_string(f, Vector2(x - (0.0 if al == 0 else (w / 2.0 if al == 1 else w)), y + (f.get_ascent(px) - f.get_descent(px)) / 2.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	return w


static func chevron(c: CanvasItem, at: Vector2, s: float, col: Color, w := 1.8) -> void:
	c.draw_polyline(PackedVector2Array([at + Vector2(-3.5 * s, -7), at + Vector2(3.5 * s, 0), at + Vector2(-3.5 * s, 7)]), col, w, true)


## 목록 한 줄. kind: go (들어가기) · pick (‹ 값 ›) · slide (눈금) · switch (켜고 끄기) · say (누르면 하는 일만)
class Row:
	extends Button
	var hud: Hud
	var action := ""
	var kind := "go"
	var label := ""
	var value := ""
	var danger := false
	var face := ""
	var on := false
	## ←→ 가 "이름-" · "이름+"를 보내는지 (아니면 누른 것과 같다)
	var both := true
	var v := 0.0
	var lo := 0.0
	var hi := 100.0
	var step := 5.0
	var on_set := Callable()
	var on_end := Callable()
	var _drag := false

	func _init() -> void:
		flat = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var none := StyleBoxEmpty.new()
		for n in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(n, none)
		mouse_entered.connect(grab_focus)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _track() -> Rect2:
		return Rect2(size.x - (346.0 if Save.mobile() else 330.0), size.y / 2.0 - 16.0, 262.0, 32.0)

	func _pick() -> Rect2:
		return Rect2(size.x - 300.0, 0, 300.0, size.y)

	func _draw() -> void:
		var h := size.y
		var y := h / 2.0
		var u := 5 if Save.mobile() else 0  # 1.27.2: 휴대폰은 글자를 더 크게
		var lit := has_focus()
		if lit:
			draw_rect(Rect2(0, 0, size.x, h - 1.0), LIT)
			draw_rect(Rect2(0, 0, 3, h - 1.0), RED)
		draw_line(Vector2(0, h - 0.5), Vector2(size.x, h - 0.5), EDGE, 1.0)
		var x := 14.0
		var ink := RED if danger else INK
		if face != "":
			var r := Rect2(x, y - 21.0, 38.0, 42.0)
			draw_rect(r, Color("#e3e6e4"))
			var tex := LookShot.face(face, self)
			if tex != null:
				var s := float(LookShot.SIZE)
				draw_texture_rect_region(tex, r, Rect2(s * 0.17, s * 0.09, s * 0.66, s * 0.73))
			x += 52.0
		MenuKit.say(self, Mk.font_b, label, x, y, 21 + u, ink)
		match kind:
			"go":
				MenuKit.chevron(self, Vector2(size.x - 14.0, y), 1.0, ink if lit else FAINT)
				if value != "":
					MenuKit.say(self, Mk.font_r, MenuKit.clip(Mk.font_r, value, 18 + u, size.x * 0.55), size.x - 32.0, y, 18 + u, SOFT, 2)
			"say":
				if value != "":
					MenuKit.say(self, Mk.font_r, MenuKit.clip(Mk.font_r, value, 18 + u, size.x * 0.55), size.x - 14.0, y, 18 + u, SOFT, 2)
			"pick":
				var p := _pick()
				MenuKit.chevron(self, Vector2(p.position.x + 14.0, y), -1.0, ink if lit else FAINT)
				MenuKit.chevron(self, Vector2(size.x - 14.0, y), 1.0, ink if lit else FAINT)
				MenuKit.say(self, Mk.font_r, MenuKit.clip(Mk.font_r, value, 18 + u, p.size.x - 60.0), p.get_center().x, y, 18 + u, INK if lit else SOFT, 1)
			"switch":
				MenuKit.say(self, Mk.font_r, value, size.x - 74.0, y, 18 + u, SOFT, 2)
				var c := INK if on else Color("#c6c3bb")
				var a := Vector2(size.x - 47.0, y)
				var b := Vector2(size.x - 25.0, y)
				draw_circle(a, 12.0, c, true, -1.0, true)
				draw_circle(b, 12.0, c, true, -1.0, true)
				draw_rect(Rect2(a.x, y - 12.0, b.x - a.x, 24.0), c)
				draw_circle(b if on else a, 9.0, Color.WHITE, true, -1.0, true)
			"slide":
				var t := _track()
				var k := clampf((v - lo) / (hi - lo), 0.0, 1.0)
				var px := t.position.x + t.size.x * k
				draw_line(Vector2(t.position.x, y), Vector2(t.end.x, y), Color("#cfccc4"), 3.0)
				draw_line(Vector2(t.position.x, y), Vector2(px, y), INK, 3.0)
				draw_circle(Vector2(px, y), 9.5, INK, true, -1.0, true)
				draw_circle(Vector2(px, y), 7.5 if not lit else 6.0, Color.WHITE, true, -1.0, true)
				MenuKit.say(self, Mk.font_b, value if value != "" else str(roundi(v)), size.x - 14.0, y, 19 + u, INK, 2)

	func _put(nv: float) -> void:
		nv = clampf(snappedf(nv, step if not _drag else minf(step, 1.0)), lo, hi)
		if is_equal_approx(nv, v):
			return
		v = nv
		queue_redraw()
		if on_set.is_valid():
			on_set.call(v)

	func _gui_input(e: InputEvent) -> void:
		if kind == "slide":
			var t := _track()
			if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				var mb := e as InputEventMouseButton
				if mb.pressed and mb.position.x > t.position.x - 20.0:
					_drag = true
					grab_focus()
					_put(lo + (hi - lo) * (mb.position.x - t.position.x) / t.size.x)
				elif not mb.pressed and _drag:
					_drag = false
					if on_end.is_valid():
						on_end.call()
				accept_event()
			elif e is InputEventMouseMotion and _drag:
				_put(lo + (hi - lo) * ((e as InputEventMouseMotion).position.x - t.position.x) / t.size.x)
				accept_event()
			elif e.is_action_pressed("ui_left", true) or e.is_action_pressed("ui_right", true):
				_put(v + (step if e.is_action_pressed("ui_right", true) else -step))
				if on_end.is_valid():
					on_end.call()
				accept_event()
			elif e.is_action("ui_accept"):
				accept_event()
		elif kind == "pick" or kind == "switch":
			if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
				accept_event()
				Sfx.play("click")
				hud.act.emit(action + (("-" if e.is_action_pressed("ui_left") else "+") if both else ""))
			elif kind == "pick" and e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not (e as InputEventMouseButton).pressed:
				var p := _pick()
				var mx := (e as InputEventMouseButton).position.x
				if mx > p.position.x and mx < p.position.x + 60.0:
					accept_event()
					Sfx.play("click")
					hud.act.emit(action + "-")


## 메뉴 첫 쪽의 사진 버튼: 사진, 그 밑에 이름과 지금 상태
class Tile:
	extends Button
	const Shot := preload("res://scripts/tileshot.gd")
	var tex: Texture2D
	var face := ""
	var shot := ""  # 1.24: 밝은 바탕에 물건 하나 (tileshot.gd)
	var title := ""
	var sub := ""
	const FOOT := 56.0

	func _init() -> void:
		flat = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var none := StyleBoxEmpty.new()
		for n in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(n, none)
		mouse_entered.connect(grab_focus)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void:
		var lit := has_focus()
		var r := Rect2(0, 0, size.x, size.y - FOOT)
		if face != "" or shot != "":
			draw_rect(r, Color("#e1e5e4"))
			draw_rect(Rect2(0, r.end.y - 22.0, r.size.x, 22.0), Color("#d3d8d7"))
			if face != "":
				var ft := LookShot.face(face, self)
				if ft != null:
					var h := r.size.y * 0.98
					draw_texture_rect(ft, Rect2(r.get_center().x - h / 2.0, r.end.y - h - 1.0, h, h), false)
			else:
				# 칸 높이에 맞추고 가운데에 (넓은 칸이면 양옆은 바탕)
				var st: Texture2D = Shot.pic(shot, self)
				if st != null:
					var k := minf(r.size.y / st.get_height(), r.size.x / st.get_width())
					var sz := st.get_size() * k
					draw_texture_rect(st, Rect2(r.get_center().x - sz.x / 2.0, r.end.y - sz.y, sz.x, sz.y), false)
		else:
			MenuKit.cover(self, tex, r)
		if lit:
			draw_rect(r.grow(-1.5), RED, false, 3.0)
		var y := r.end.y + 18.0
		var u := 3 if Save.mobile() else 0
		MenuKit.say(self, Mk.font_b, title, 1.0, y, 20 + u, RED if lit else INK)
		MenuKit.say(self, Mk.font_r, MenuKit.clip(Mk.font_r, sub, 16 + u, size.x - 4.0), 1.0, y + 23.0 + u, 16 + u, SOFT)


## 첫 쪽 맨 위의 진한 버튼 (계속하기)
class Big:
	extends Button
	var title := ""
	var sub := ""
	var dark := true

	func _init() -> void:
		flat = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var none := StyleBoxEmpty.new()
		for n in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(n, none)
		mouse_entered.connect(grab_focus)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void:
		var lit := has_focus()
		var r := Rect2(Vector2.ZERO, size)
		if dark:
			draw_rect(r, Color("#2b333c") if lit else INK)
		else:
			draw_rect(r, LIT if lit else PAPER)
			draw_rect(r.grow(-0.5), INK, false, 1.0)
		if lit:
			draw_rect(Rect2(0, 0, 5, size.y), RED)
		var col := Color("#f9f8f5") if dark else INK
		var y := size.y / 2.0
		var w := MenuKit.say(self, Mk.font_b, title, 24.0, y, 23, col)
		if size.x > 420.0:
			MenuKit.say(self, Mk.font_r, sub, 24.0 + w + 20.0, y + 1.0, 17, Color(col, 0.7))
		MenuKit.chevron(self, Vector2(size.x - 24.0, y), 1.0, col, 2.0)


## 닫기 (×)
class Shut:
	extends Button

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(44, 44)
		var none := StyleBoxEmpty.new()
		for n in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			add_theme_stylebox_override(n, none)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void:
		var c := size / 2.0
		var col := RED if is_hovered() else INK
		draw_line(c + Vector2(-8, -8), c + Vector2(8, 8), col, 2.0, true)
		draw_line(c + Vector2(8, -8), c + Vector2(-8, 8), col, 2.0, true)


## 새 버전 받기 막대: Windows 파일 받기 창처럼 회색 홈 안을 초록 막대가 채운다.
## 위 줄은 "n% 완료"와 남은 시간, 아래 줄은 받은 크기와 속도.
class Prog:
	extends Control

	const GREEN := Color("#06b025")
	const TRACK := Color("#e6e6e6")
	const LINE := Color("#bcbcbc")
	var p := 0.0          # 0 ~ 1
	var got := 0          # 받은 바이트
	var total := 0        # 전체 바이트
	var speed := 0.0      # 초당 바이트 (0이면 아직 모름)
	var _t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 112)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	static func _mb(b: float) -> String:
		return "%.1fMB" % (b / 1048576.0)

	static func _left(sec: float) -> String:
		if sec < 60.0:
			return "남은 시간 약 %d초" % maxi(1, int(ceil(sec / 5.0)) * 5) if sec > 10.0 else "남은 시간 몇 초"
		if sec < 3600.0:
			return "남은 시간 약 %d분" % int(round(sec / 60.0))
		return "남은 시간 약 %d시간 %d분" % [int(sec / 3600.0), int(fmod(sec, 3600.0) / 60.0)]

	func _draw() -> void:
		var w := size.x
		var fb := Mk.font_b
		var fr := Mk.font_r
		MenuKit.say(self, fb, "%d%% 완료" % int(p * 100.0), 0, 16, 26, INK)
		if speed > 0.0 and total > got:
			MenuKit.say(self, fr, _left(float(total - got) / speed), w, 16, 20, SOFT, 2)
		# 홈과 막대
		var r := Rect2(0, 40, w, 24)
		draw_rect(r, TRACK)
		var fw := floorf((w - 2.0) * clampf(p, 0.0, 1.0))
		if fw > 0.0:
			var f := Rect2(r.position + Vector2(1, 1), Vector2(fw, r.size.y - 2.0))
			draw_rect(f, GREEN)
			# 막대 위를 천천히 지나가는 밝은 띠 (받는 중이라는 표시)
			var band := 90.0
			var x := fmod(_t * 160.0, fw + band * 2.0) - band
			var a := maxf(f.position.x, f.position.x + x)
			var b := minf(f.end.x, f.position.x + x + band)
			if b > a:
				for i in 6:
					var t0 := float(i) / 6.0
					var t1 := float(i + 1) / 6.0
					var xa := lerpf(f.position.x + x, f.position.x + x + band, t0)
					var xb := lerpf(f.position.x + x, f.position.x + x + band, t1)
					xa = maxf(xa, a)
					xb = minf(xb, b)
					if xb > xa:
						draw_rect(Rect2(xa, f.position.y, xb - xa, f.size.y), Color(1, 1, 1, 0.22 * sin(PI * (t0 + t1) / 2.0)))
		draw_rect(r, LINE, false, 1.0)
		var info := "%s / %s" % [_mb(got), _mb(total)] if total > 0 else "받을 준비 중"
		if speed > 0.0:
			info += "  ·  초당 " + _mb(speed)
		MenuKit.say(self, fr, info, 0, 88, 20, SOFT)


## 왼쪽 사진 밑의 내 모습: 얼굴, 이름, 코인과 도감
class Me:
	extends Control
	var face := "cat"
	var title := ""
	var sub := ""

	func _init() -> void:
		custom_minimum_size = Vector2(0, 74)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(0, 0, 64, 74)
		draw_rect(r, Color("#e1e5e4"))
		var tex := LookShot.face(face, self)
		if tex != null:
			var s := float(LookShot.SIZE)
			draw_texture_rect_region(tex, r, Rect2(s * 0.17, s * 0.09, s * 0.66, s * 0.66 * 74.0 / 64.0))
		MenuKit.say(self, Mk.font_b, MenuKit.clip(Mk.font_b, title, 21, size.x - 84.0), 80.0, 25.0, 21, INK)
		MenuKit.say(self, Mk.font_r, MenuKit.clip(Mk.font_r, sub, 17, size.x - 84.0), 80.0, 52.0, 17, SOFT)


## 운영자 태그 글씨체 하나 (고르는 칸)
class Letter:
	extends Button
	var font: Font
	var word := ""
	var title := ""
	var col := Color.WHITE
	var now := false

	func _init() -> void:
		flat = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var none := StyleBoxEmpty.new()
		for n in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			add_theme_stylebox_override(n, none)
		mouse_entered.connect(grab_focus)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void:
		var r := Rect2(0, 0, size.x, size.y - 24.0)
		draw_rect(r, Color("#2a3038"))
		if font != null:
			var px := 27
			while px > 14 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x - 16.0:
				px -= 1
			MenuKit.say(self, font, word, r.get_center().x, r.get_center().y, px, col, 1)
		else:
			draw_rect(r.grow(-8.0), col)
		if now or has_focus():
			draw_rect(r.grow(-1.5), RED if has_focus() else PAPER, false, 3.0)
		MenuKit.say(self, Mk.font_b if now else Mk.font_r, title + ("  쓰는 중" if now else ""), r.get_center().x, size.y - 11.0, 15, INK if now or has_focus() else SOFT, 1)
