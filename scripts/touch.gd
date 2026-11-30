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
	for i in buttons.size():
		var r: Rect2
		if i == 0:
			r = Rect2(s.x - 250, s.y - 236, 200, 130)
		else:
			var slots := [Vector2(s.x - 450, s.y - 206), Vector2(s.x - 210, s.y - 366), Vector2(s.x - 410, s.y - 366)]
			r = Rect2(slots[mini(i - 1, 2)], Vector2(160, 92))
		_rects.append([buttons[i][0], r, buttons[i][1]])
	_rects.append(["menu", Rect2(s.x - 150, 24, 120, 70), "메뉴"])
	_rects.append(["photo", Rect2(s.x - 290, 24, 120, 70), "사진"])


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
			var v := (stick_pos - stick_base) / STICK_R
			if v.length() > 1.0:
				stick_base = stick_pos - v.normalized() * STICK_R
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
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.93, 0.92, 0.9, 0.9 if on else 0.78)
		sb.border_color = Color(0.62, 0.6, 0.56, 0.9)
		sb.border_width_bottom = 2 if on else 5
		sb.set_corner_radius_all(8)
		draw_style_box(sb, rect)
		var label: String = r[2]
		var fs := 33 if rect.size.x >= 200 else 22
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, rect.position + Vector2((rect.size.x - w) / 2.0, rect.size.y / 2.0 + fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#1d1c1a"))
	var base := stick_base if stick_id != -1 else Vector2(200, size.y - 200)
	draw_arc(base, STICK_R, 0, TAU, 48, Color(1, 1, 1, 0.45 if stick_id != -1 else 0.22), 4.0)
	var knob := stick_pos if stick_id != -1 else base
	draw_circle(knob, 40.0, Color(0.93, 0.92, 0.9, 0.8 if stick_id != -1 else 0.35))
