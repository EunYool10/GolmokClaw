class_name PlushViewer
extends Control
## A close look at one plush: it turns slowly on a little stand (drag to turn it yourself),
## with its name, a line about it, when you first won it and how many you have.

signal closed
signal step(d: int)
## Pick mode (내 방, 선물): ↑ ↓ change the set, and the action buttons say what to do with this plush.
signal step_set(d: int)
signal action(name: String)

const INK := Color("#2b2723")
const MUTED := Color("#6f665b")
const PAPER := Color("#f4f1ea")

var sv: SubViewport
var pivot: Node3D
var cam: Camera3D
var stand: MeshInstance3D
var set_l: Label
var name_l: Label
var tag_l: Label
var desc_l: Label
var info_l: Label
var count_l: Label
var head_l: Label
var act_box: HBoxContainer
var hint_l: Label
var acts: Array = []
var _drag := false
var _spin_v := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.03, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.border_color = Color("#3a332c")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 28
	sb.content_margin_right = 34
	sb.content_margin_top = 26
	sb.content_margin_bottom = 26
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 12
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 30)
	panel.add_child(hb)

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(430, 430)
	svc.mouse_filter = Control.MOUSE_FILTER_STOP
	svc.gui_input.connect(_drag_input)
	hb.add_child(svc)
	sv = SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.size = Vector2i(430, 430)
	sv.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	svc.add_child(sv)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9a39a")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	we.environment = env
	sv.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, -32, 0)
	key.light_energy = 1.25
	key.light_color = Color(1.0, 0.96, 0.9)
	sv.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 0.5
	rim.light_color = Color("#c9d6ff")
	sv.add_child(rim)
	pivot = Node3D.new()
	sv.add_child(pivot)
	stand = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.04
	cm.radial_segments = 40
	stand.mesh = cm
	stand.material_override = Mk.mat(Color("#d9cdb9"), 0.9)
	sv.add_child(stand)
	cam = Camera3D.new()
	cam.fov = 30.0
	sv.add_child(cam)
	cam.current = true

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(380, 0)
	vb.add_theme_constant_override("separation", 10)
	hb.add_child(vb)
	head_l = _label(vb, Mk.ui_b, 22, Color("#c8323d"))
	set_l = _label(vb, Mk.ui, 22, MUTED)
	name_l = _label(vb, Mk.ui_b, 44, INK)
	tag_l = _label(vb, Mk.ui_b, 22, Color("#c8323d"))
	var rule := ColorRect.new()
	rule.color = Color(INK, 0.35)
	rule.custom_minimum_size = Vector2(0, 2)
	vb.add_child(rule)
	desc_l = _label(vb, Mk.ui, 22, INK)
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_l = _label(vb, Mk.ui, 22, MUTED)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)
	count_l = _label(vb, Mk.ui, 22, MUTED)
	act_box = HBoxContainer.new()
	act_box.add_theme_constant_override("separation", 10)
	vb.add_child(act_box)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	vb.add_child(btns)
	for b in [["◀ 이전", -1], ["다음 ▶", 1], ["닫기", 0]]:
		var d: int = b[1]
		btns.add_child(_button(b[0], func() -> void:
			if d == 0:
				close()
			else:
				step.emit(d), false))
	hint_l = _label(vb, Mk.ui, 22, MUTED)


func _button(text: String, cb: Callable, strong: bool) -> Button:
	var bt := Button.new()
	bt.text = text
	bt.focus_mode = Control.FOCUS_NONE
	bt.add_theme_font_override("font", Mk.ui_b if strong else Mk.ui)
	bt.add_theme_font_size_override("font_size", 22)
	var n := StyleBoxFlat.new()
	n.bg_color = Color("#c8323d") if strong else Color("#e6e0d5")
	n.border_color = Color("#3a332c")
	n.set_border_width_all(1)
	n.set_corner_radius_all(3)
	n.content_margin_left = 14
	n.content_margin_right = 14
	n.content_margin_top = 6
	n.content_margin_bottom = 6
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color("#a92631") if strong else Color("#d8cfc0")
	bt.add_theme_stylebox_override("normal", n)
	bt.add_theme_stylebox_override("hover", h)
	bt.add_theme_stylebox_override("pressed", h)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		bt.add_theme_color_override(c, Color("#fbfaf6") if strong else INK)
	bt.pressed.connect(func() -> void:
		Sfx.play("click")
		cb.call())
	return bt


func _label(parent: Control, f: Font, size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


## headline: a red line above the name ("캡슐에서 나왔어요!"). actions: [[button text, name], ...].
func show_plush(t: Dictionary, n: int, first: String, pos: int, total: int, headline := "", actions: Array = []) -> void:
	head_l.text = headline
	head_l.visible = headline != ""
	acts = actions
	for c0 in act_box.get_children():
		act_box.remove_child(c0)
		c0.queue_free()
	for a in actions:
		var nm: String = a[1]
		act_box.add_child(_button(a[0], func() -> void: action.emit(nm), act_box.get_child_count() == 0))
	act_box.visible = not actions.is_empty()
	if Save.mobile():
		hint_l.text = ""
	elif actions.is_empty():
		hint_l.text = "← → 다른 인형    끌어서 돌리기    Q 닫기"
	else:
		hint_l.text = "← → 다른 인형    ↑ ↓ 다른 묶음    Enter %s    Q 닫기" % str(actions[0][0])
	for c in pivot.get_children():
		pivot.remove_child(c)
		c.queue_free()
	var v := Plush.visual(t)
	if n <= 0:
		Plush.silhouette(v)
	var box := v.mesh.get_aabb()
	var c := box.get_center()
	var holder := Node3D.new()
	pivot.add_child(holder)
	holder.add_child(v)
	if t.id == "egg":
		holder.rotation_degrees.x = 62.0
	v.position = -c
	var r := maxf(box.size.length() * 0.5, 0.05)
	pivot.position = Vector3(0, c.y - box.position.y, 0)
	stand.scale = Vector3(r * 0.9, 1.0, r * 0.9)
	(stand.mesh as CylinderMesh).height = r * 0.12
	stand.position = Vector3(0, -r * 0.06, 0)
	var dist := r / tan(deg_to_rad(cam.fov * 0.5)) * 1.08
	var look := Vector3(0, pivot.position.y, 0)
	cam.position = look + Vector3(0, r * 0.35, dist)
	cam.look_at(look)
	pivot.rotation.y = deg_to_rad(-20.0)
	_spin_v = 0.0
	var staff := Plush.set_of(t) == "staff"
	set_l.text = str(Plush.SETS.get(Plush.set_of(t), "운영진")) + "    %d / %d" % [pos + 1, total]
	if n > 0:
		name_l.text = str(t.name)
		desc_l.text = "운영진 인형이에요. 뽑기에서는 나오지 않고, 운영진이 만든 선물 코드로 받을 수 있어요." if staff else Plush.desc(t)
		info_l.text = "운영진 선물" if staff else "처음 뽑은 날  %s" % (first if first != "" else "기록 전")
		count_l.text = "가지고 있는 개수  %d개" % n
	else:
		name_l.text = "???"
		desc_l.text = "아직 뽑지 못한 인형이에요. 어떤 인형일까요?"
		info_l.text = ""
		count_l.text = ""
	tag_l.text = "잘 안 나오는 인형" if not staff and Plush.rare(t) else ""
	tag_l.visible = tag_l.text != ""
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _process(dt: float) -> void:
	if not visible:
		return
	if _drag:
		return
	_spin_v = lerpf(_spin_v, 0.55, minf(1.0, dt * 1.5))
	pivot.rotation.y += _spin_v * dt


func _drag_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_drag = (e as InputEventMouseButton).pressed
	elif e is InputEventScreenTouch:
		_drag = (e as InputEventScreenTouch).pressed
	elif e is InputEventMouseMotion and _drag:
		pivot.rotation.y += (e as InputEventMouseMotion).relative.x * 0.012
		_spin_v = 0.0
	elif e is InputEventScreenDrag:
		pivot.rotation.y += (e as InputEventScreenDrag).relative.x * 0.012
		_spin_v = 0.0


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("ui_left") or e.is_action_pressed("m_left"):
		step.emit(-1)
	elif e.is_action_pressed("ui_right") or e.is_action_pressed("m_right"):
		step.emit(1)
	elif not acts.is_empty() and (e.is_action_pressed("ui_up") or e.is_action_pressed("m_fwd")):
		step_set.emit(-1)
	elif not acts.is_empty() and (e.is_action_pressed("ui_down") or e.is_action_pressed("m_back")):
		step_set.emit(1)
	elif not acts.is_empty() and (e.is_action_pressed("ui_accept") or e.is_action_pressed("use") or e.is_action_pressed("drop")):
		action.emit(str(acts[0][1]))
	elif e.is_action_pressed("menu") or e.is_action_pressed("leave") or e.is_action_pressed("use") or e.is_action_pressed("ui_cancel"):
		close()
	elif e is InputEventJoypadButton and (e as InputEventJoypadButton).pressed and (e as InputEventJoypadButton).button_index == JOY_BUTTON_B:
		close()
	else:
		return
	get_viewport().set_input_as_handled()
