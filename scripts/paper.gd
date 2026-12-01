class_name Paper
extends Control
## A slip of thermal paper from the coin changer: 내 기록 영수증.

signal closed

const INK := Color("#2b2723")
const MUTED := Color("#7a7166")

var box: VBoxContainer
var slip: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	slip = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fbfaf6")
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 26
	sb.content_margin_bottom = 22
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 10
	slip.add_theme_stylebox_override("panel", sb)
	slip.custom_minimum_size = Vector2(470, 0)
	slip.rotation_degrees = -1.0
	center.add_child(slip)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	slip.add_child(box)
	slip.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			close())


## rows: a String is a centred line, "-" a dashed rule, [left, right] a two-column line.
func show_slip(rows: Array) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	for r in rows:
		if r is String and r == "-":
			var l := _l("- - - - - - - - - - - - - - - - - - - - - -", MUTED)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		elif r is String:
			var l2 := _l(r, INK)
			l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			var hb := HBoxContainer.new()
			box.add_child(hb)
			var a := _l(str(r[0]), INK, hb)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var b := _l(str(r[1]), INK, hb)
			b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var hint := _l("눌러서 닫기" if Save.mobile() else "Enter · Esc 닫기", MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visible = true
	slip.pivot_offset = slip.size / 2.0
	slip.scale = Vector2(1, 0.2)
	var tw := create_tween()
	tw.tween_property(slip, "scale", Vector2.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _l(t: String, col: Color, parent: Control = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", Mk.ui)
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", col)
	(parent if parent != null else box).add_child(l)
	return l


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("menu") or e.is_action_pressed("leave") or e.is_action_pressed("use") or e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and (e as InputEventJoypadButton).pressed:
		close()
		get_viewport().set_input_as_handled()
