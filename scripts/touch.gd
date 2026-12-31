class_name TouchPad
extends Control
## Phone and tablet controls: left = move stick, right = drag to look,
## bottom right = context buttons, top right = menu. Short taps elsewhere go to the 3D scene.

signal pressed(id: String)
signal look(rel: Vector2)
signal tap(pos: Vector2)

const STICK_R := 96.0

var move := Vector2.ZERO
var blocked := false
var look_on := true
var buttons: Array = []
var stick_id := -1
var stick_base := Vector2.ZERO
var stick_pos := Vector2.ZERO
var look_id := -1
var down: Dictionary = {}
var _rects: Array = []
var _ui_scale := 1.0
var _stick_r := STICK_R


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## items: [[id, label], ...]; the first one is the big main button.
func set_buttons(items: Array) -> void:
	if str(items) == str(buttons):
		return
	buttons = items
	queue_redraw()


func _layout() -> void:
	_rects.clear()
	var s := size
	# Scale the controls with the viewport while preserving thumb-sized hit targets.
	_ui_scale = clampf(minf(s.x / 1600.0, s.y / 900.0), 0.58, 1.0)
	_stick_r = 96.0 * _ui_scale
	var safe := maxf(16.0, 28.0 * _ui_scale)
	var cut := _cutout()
	s -= Vector2(cut.z, cut.w)
	var mw := 200.0 * _ui_scale
	var mh := 130.0 * _ui_scale
	var sw := 160.0 * _ui_scale
	var sh := 92.0 * _ui_scale
	var gap := maxf(7.0, 12.0 * _ui_scale)
	var main := Rect2(s.x - safe - mw, s.y - safe - mh, mw, mh)
	for i in buttons.size():
		var r: Rect2
		if i == 0:
			r = main
		elif s.x < 700.0:
			# Narrow portrait screens use a vertical action stack on the right.
			var n := i - 1
			r = Rect2(s.x - safe - sw, main.position.y - gap - sh * float(n + 1), sw, sh)
		else:
			# 1.27.2: 첫 버튼 왼쪽에 하나, 그 위로 두 줄씩 (에어컨 · CCTV처럼 여덟아홉 개여도 겹치지 않는다)
			var n := i - 2
			var at := Vector2(main.position.x - sw - gap, main.end.y - sh)
			if n >= 0:
				at = Vector2(main.end.x - sw - (n % 2) * (sw + gap), main.position.y - (sh + gap) * (1 + int(n / 2.0)))
			r = Rect2(at, Vector2(sw, sh))
		_rects.append([buttons[i][0], r, buttons[i][1]])
	var top_w := 120.0 * _ui_scale
	var top_h := 70.0 * _ui_scale
	_rects.append(["menu", Rect2(s.x - safe - top_w, safe + cut.y, top_w, top_h), "메뉴"])
	_rects.append(["photo", Rect2(s.x - safe - top_w * 2.0 - gap, safe + cut.y, top_w, top_h), "사진"])


## 휴대폰의 카메라 구멍 · 둥근 모서리가 가리는 만큼 (왼쪽, 위, 오른쪽, 아래)
func _cutout() -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var w := Vector2(DisplayServer.window_get_size())
	var sa := Rect2(DisplayServer.get_display_safe_area())
	if w.x <= 0.0 or w.y <= 0.0 or not sa.has_area():
		return Vector4.ZERO
	var k := size / w
	var lim := size * 0.08
	return Vector4(clampf(sa.position.x * k.x, 0.0, lim.x), clampf(sa.position.y * k.y, 0.0, lim.y),
		clampf((w.x - sa.end.x) * k.x, 0.0, lim.x), clampf((w.y - sa.end.y) * k.y, 0.0, lim.y))


func _hit(p: Vector2) -> String:
	for r in _rects:
		if (r[1] as Rect2).grow(10).has_point(p):
			return r[0]
	return ""


func reset() -> void:
	stick_id = -1
	look_id = -1
	down.clear()
	move = Vector2.ZERO
	queue_redraw()


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or blocked:
		if stick_id != -1 or look_id != -1 or not down.is_empty():
			reset()
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		_layout()
		if t.pressed:
			var b := _hit(t.position)
			if b != "":
				down[t.index] = {"id": b, "at": t.position}
				Sfx.play("click")
				pressed.emit(b)
			elif t.position.x < size.x * 0.42 and stick_id == -1:
				stick_id = t.index
				stick_base = t.position
				stick_pos = t.position
			else:
				down[t.index] = {"id": "", "at": t.position, "t": Time.get_ticks_msec(), "moved": 0.0}
				if look_id == -1:
					look_id = t.index
		else:
			if t.index == stick_id:
				stick_id = -1
				move = Vector2.ZERO
			if t.index == look_id:
				look_id = -1
			if down.has(t.index):
				var d: Dictionary = down[t.index]
				if d.id == "" and float(d.get("moved", 0.0)) < 14.0 and Time.get_ticks_msec() - int(d.get("t", 0)) < 350:
					tap.emit(t.position)
				down.erase(t.index)
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif e is InputEventScreenDrag:
		var g := e as InputEventScreenDrag
		if g.index == stick_id:
			stick_pos = g.position
			var v := (stick_pos - stick_base) / _stick_r
			if v.length() > 1.0:
				stick_base = stick_pos - v.normalized() * _stick_r
				v = v.normalized()
			move = v
		elif g.index == look_id:
			if down.has(g.index):
				down[g.index].moved = float(down[g.index].get("moved", 0.0)) + g.relative.length()
			if look_on:
				look.emit(g.relative)
		get_viewport().set_input_as_handled()
		queue_redraw()


func _draw() -> void:
	_layout()
	var font := Mk.ui_b
	for r in _rects:
		var rect: Rect2 = r[1]
		var on := false
		for k in down:
			if down[k].id == r[0]:
				on = true
		var primary: bool = not buttons.is_empty() and str(r[0]) == str(buttons[0][0])
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#d8b36f") if primary and on else (Color("#bd9555") if primary else Color("#222c35") if on else Color("#f3efe6"))
		sb.border_color = Color("#f1d59e") if primary else Color("#687682" if on else "#9d988e")
		sb.set_border_width_all(maxi(1, roundi(2.0 * _ui_scale)))
		sb.border_width_bottom = maxi(2, roundi((5.0 if not on else 2.0) * _ui_scale))
		sb.set_corner_radius_all(maxi(7, roundi(12.0 * _ui_scale)))
		draw_style_box(sb, rect)
		var label: String = r[2]
		var fs := maxi(15, roundi((29.0 if primary else 21.0) * _ui_scale))
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, rect.position + Vector2((rect.size.x - w) / 2.0, rect.size.y / 2.0 + fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#231b0d") if primary else (Color("#f3efe6") if on else Color("#192128")))
	var safe := maxf(12.0, 18.0 * _ui_scale)
	var base_default := Vector2(_cutout().x + maxf(_stick_r + safe, minf(size.x * 0.14, 168.0 * _ui_scale)), size.y - maxf(_stick_r + safe, size.y * 0.18))
	var base := stick_base if stick_id != -1 else base_default
	draw_circle(base, _stick_r + 11.0 * _ui_scale, Color(0.03, 0.045, 0.06, 0.12 if stick_id == -1 else 0.24))
	draw_arc(base, _stick_r, 0, TAU, 48, Color(1, 1, 1, 0.5 if stick_id != -1 else 0.34), maxf(2.0, 4.0 * _ui_scale))
	var knob := stick_pos if stick_id != -1 else base
	draw_circle(knob, 40.0 * _ui_scale, Color("#e6dfcf") if stick_id != -1 else Color(0.93, 0.92, 0.9, 0.48))
	draw_arc(knob, 40.0 * _ui_scale, 0, TAU, 32, Color("#5e6870", 0.85), maxf(1.0, 2.0 * _ui_scale))
