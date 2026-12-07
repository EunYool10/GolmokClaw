class_name Dex
extends Control
## 전체 도감: Tab(또는 메뉴의 전체 도감)으로 연다. 모든 인형을 묶음별로 보여 주고,
## 가진 수 · 설명을 보고 선물 코드를 만든다 (운영진은 횟수 제한 없이). 운영진 칸은 운영진 계정에 처음부터 있다.

const INK := Color("#2b2723")
const SUB := Color("#7a7268")
const LINE := Color("#d9d2c5")
const PAPER := Color("#f6f3ec")
const ICON := 128

static var icon_cache := {}  # 인형 id -> Texture2D

var main: Node
var from_menu := false
var cat := "land"
var sel := ""
var _tabs: HFlowContainer
var _grid: GridContainer
var _scroll: ScrollContainer
var _count: Label
var _d_icon: TextureRect
var _d_name: Label
var _d_set: Label
var _d_desc: Label
var _d_have: Label
var _d_gift: Button
var _d_look: Button
var _d_note: Label
var _tex_nodes := {}  # id -> [TextureRect]
var _queue: Array = []
var _rv: Array = []  # [SubViewport, MeshInstance3D, Camera3D, 그리는 중인 id]
var _wait := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var pan := PanelContainer.new()
	pan.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		pan.set("offset_" + ["left", "top", "right", "bottom"][side], [36, 28, -36, -28][side])
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	pan.add_theme_stylebox_override("panel", sb)
	add_child(pan)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	pan.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := _label("전체 도감", 30, INK, Mk.ui_b)
	head.add_child(t)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_count = _label("", 20, SUB)
	head.add_child(_count)
	var close := _flat_button("닫기" if Save.mobile() else "닫기 (Tab)", 20)
	close.pressed.connect(close_dex)
	head.add_child(close)
	_tabs = HFlowContainer.new()
	_tabs.add_theme_constant_override("h_separation", 4)
	_tabs.add_theme_constant_override("v_separation", 4)
	col.add_child(_tabs)
	col.add_child(_hline())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	col.add_child(body)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.resized.connect(_fit_columns)
	body.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	_scroll.add_child(_grid)
	var det := VBoxContainer.new()
	det.custom_minimum_size = Vector2(300, 0)
	det.add_theme_constant_override("separation", 6)
	body.add_child(det)
	_d_icon = TextureRect.new()
	_d_icon.custom_minimum_size = Vector2(220, 220)
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	det.add_child(_d_icon)
	_d_name = _label("", 26, INK, Mk.ui_b)
	det.add_child(_d_name)
	_d_set = _label("", 17, SUB)
	det.add_child(_d_set)
	_d_desc = _label("", 18, INK)
	_d_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_desc.custom_minimum_size = Vector2(300, 0)
	det.add_child(_d_desc)
	_d_have = _label("", 20, INK)
	det.add_child(_d_have)
	_d_gift = _flat_button("선물 코드 만들기", 20, true)
	_d_gift.pressed.connect(_gift)
	det.add_child(_d_gift)
	_d_look = _flat_button("내 캐릭터로 하기", 20, true)
	_d_look.pressed.connect(_use_look)
	det.add_child(_d_look)
	_d_note = _label("", 16, SUB)
	_d_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_note.custom_minimum_size = Vector2(300, 0)
	det.add_child(_d_note)
	for i in 4:
		var vp := SubViewport.new()
		vp.size = Vector2i(ICON, ICON)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
		env.environment.ambient_light_energy = 0.7
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, 30, 0)
		sun.light_energy = 1.25
		vp.add_child(sun)
		var mi := MeshInstance3D.new()
		vp.add_child(mi)
		var cam := Camera3D.new()
		cam.fov = 30.0
		cam.near = 0.01
		vp.add_child(cam)
		_rv.append([vp, mi, cam, ""])


static func cats() -> Array:
	var out: Array = []
	for k in Plush.SETS:
		out.append([str(k), str(Plush.SETS[k])])
	out.append(["food", "음식"])
	out.append(["staff", "운영진"])
	return out


static func items(c: String) -> Array:
	if c == "food":
		return Food.items()
	return Plush.STAFF if c == "staff" else Plush.in_set(c)


static func have(t: Dictionary) -> int:
	if Plush.set_of(t) == "food":
		return Food.count(str(t.id))
	if Plush.set_of(t) == "staff":
		return 1 if Save.is_admin() else int(Save.data.staff_got.get(t.id, 0))
	return int(Save.data.owned.get(t.id, 0))


func open(menu := false) -> void:
	from_menu = menu
	main.get_tree().paused = true
	Sfx.stop_loops()
	if not main.testing and not main.touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_show_cat(cat)
	Sfx.play("click")
	main._todo("dex")


func close_dex() -> void:
	visible = false
	_queue.clear()
	if from_menu:
		main.hud.show_menu("main")
	else:
		main._unpause()


func _input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var kc := (e as InputEventKey).physical_keycode
	if visible:
		if kc == KEY_TAB or kc == KEY_ESCAPE:
			close_dex()
			get_viewport().set_input_as_handled()
		elif kc == KEY_Q or kc == KEY_E:
			var cs := cats()
			var i := 0
			for k in cs.size():
				if cs[k][0] == cat:
					i = k
			_show_cat(str(cs[posmod(i + (1 if kc == KEY_E else -1), cs.size())][0]))
			get_viewport().set_input_as_handled()
		return
	if kc == KEY_TAB and main.intro_done and not main.hud.menu_open() and main.mode in ["walk", "machine", "inspect"] \
			and not main.together.typing():
		open(false)
		get_viewport().set_input_as_handled()


func _show_cat(c: String) -> void:
	cat = c
	for ch in _tabs.get_children():
		ch.queue_free()
	for cc in cats():
		var list := items(cc[0])
		var got := 0
		for t in list:
			if have(t) > 0:
				got += 1
		var b := _flat_button("%s  %d/%d" % [cc[1], got, list.size()], 18)
		b.set_meta("on", cc[0] == c)
		_style_tab(b, cc[0] == c)
		b.pressed.connect(_show_cat.bind(str(cc[0])))
		_tabs.add_child(b)
	_count.text = "모은 인형  %d / %d종   " % [Save.kinds(), Plush.TYPES.size()]
	if c == "food":
		var nx := Save.food_next()
		_count.text = "먹어 본 음식  %d / %d가지" % [Food.tried(), Food.ITEMS.size()] + ("  ·  다음 보상 %d가지 → 코인 %d개   " % [int(nx[0]), int(nx[1])] if not nx.is_empty() else "  ·  보상을 다 받았어요   ")
	for ch in _grid.get_children():
		ch.queue_free()
	_tex_nodes.clear()
	_queue.clear()
	var list2 := items(c)
	for t in list2:
		_grid.add_child(_card(t))
	_scroll.scroll_vertical = 0
	_fit_columns()
	var pick := ""
	for t in list2:
		if str(t.id) == sel:
			pick = sel
	_select(pick if pick != "" else (str(list2[0].id) if not list2.is_empty() else ""))


func _fit_columns() -> void:
	if _grid != null and _scroll != null:
		_grid.columns = maxi(2, int((_scroll.size.x - 12) / 132.0))


func _card(t: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(126, 168)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = str(t.name)
	for st in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("#efeae0") if st == "hover" else Color(1, 1, 1, 0.0)
		s.border_color = LINE
		s.set_border_width_all(1)
		b.add_theme_stylebox_override(st, s)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	b.add_child(v)
	var n := have(t)
	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(110, 110)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.modulate = Color(1, 1, 1, 1.0 if n > 0 else 0.3)
	v.add_child(ic)
	_icon_for(str(t.id), ic)
	var nl := _label(str(t.name), 15, INK if n > 0 else SUB)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.clip_text = true
	nl.custom_minimum_size = Vector2(118, 0)
	v.add_child(nl)
	var cl := _label(("%d개" % n) if n > 0 else "아직 없음", 14, SUB)
	if Plush.set_of(t) == "food":
		cl.text = ("%d번 먹었어요" % n) if n > 0 else "아직 안 먹어 봄"
	if Plush.set_of(t) == "staff":
		cl.text = ("운영진 소속" if Save.is_admin() else ("선물 %d개" % n)) if n > 0 else "운영진 전용"
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cl)
	b.pressed.connect(_select.bind(str(t.id)))
	return b


func _find(id: String) -> Dictionary:
	if Food.has(id):
		return Food.by_id(id)
	return Plush.staff_by(id) if Plush.is_staff(id) else Plush.by_id(id)


func _select(id: String) -> void:
	sel = id
	_d_note.text = ""
	if id == "":
		return
	var t := _find(id)
	var n := have(t)
	_icon_for(id, _d_icon)
	_d_icon.modulate = Color(1, 1, 1, 1.0 if n > 0 else 0.35)
	_d_name.text = str(t.name)
	if Plush.set_of(t) == "food":
		_d_set.text = Food.place(t)
		_d_desc.text = str(t.desc)
		_d_have.text = ("%d번 먹었어요" % n) if n > 0 else "아직 안 먹어 봤어요. 사 먹으면 여기에 들어와요"
		_d_gift.visible = false
		_d_look.visible = false
		return
	var staff := Plush.set_of(t) == "staff"
	_d_set.text = "운영진" if staff else str(Plush.SETS.get(Plush.set_of(t), ""))
	_d_desc.text = "운영진 인형이에요. 뽑기에서는 나오지 않고, 운영진이 만든 선물 코드로 받을 수 있어요." if staff else Plush.desc(t)
	if staff:
		if Save.is_admin():
			_d_have.text = "운영진 계정에 있어요"
		else:
			_d_have.text = ("선물로 받았어요  %d개" % n) if n > 0 else "아직 없어요"
	else:
		_d_have.text = ("가진 수  %d개" % n) if n > 0 else "아직 없어요"
	var admin := Save.is_admin()
	_d_gift.visible = not staff or admin
	_d_gift.disabled = not (admin or n >= 2)
	_d_look.visible = (staff and n > 0) or (not staff and Plush.avatar_ok(t) and (n > 0 or id == "cat"))
	if _d_gift.visible:
		_d_note.text = "운영진은 횟수 제한 없이 만들 수 있어요. 도감에서 빠지지 않아요." if admin \
			else "2개 이상 있을 때 하나를 선물 코드로 만들어요. 만들면 내 기록에서 하나 빠져요."


func _gift() -> void:
	var t := _find(sel)
	if t.is_empty() or (Plush.set_of(t) == "staff" and not Save.is_admin()):
		return
	var code := Save.gift_code_admin(sel) if Save.is_admin() else Save.gift_code(sel)
	if code == "":
		Sfx.play("fail")
		_d_note.text = "2개 이상 있어야 선물할 수 있어요."
		return
	DisplayServer.clipboard_set(code)
	Sfx.play("chime")
	var keep := sel
	_show_cat(cat)
	_select(keep)
	_d_note.text = "%s 선물 코드를 복사했어요. 메신저나 메모에 붙여 넣어 친구에게 보내 주세요.%s" % [str(t.name), "" if Save.is_admin() else " (내 기록에서 하나 빠졌어요)"]


func _use_look() -> void:
	var id := sel
	if not (id == "cat" or Plush.has_id(id) or (Plush.is_staff(id) and Save.staff_has(id))):
		return
	Save.data["look"] = id
	Save.save()
	if main.together.in_room():
		main.together._send_me()
	Sfx.play("click")
	_d_note.text = "내 캐릭터를 %s(으)로 바꿨어요. 거울에 비춰 볼 수 있어요." % str(_find(id).name)


# --- 인형 그림: 작은 화면 네 개로 한 장씩 찍어 두고 다시 쓴다 ----------------------------------

func _icon_for(id: String, tr: TextureRect) -> void:
	if icon_cache.has(id):
		tr.texture = icon_cache[id]
		return
	tr.texture = null
	if not _tex_nodes.has(id):
		_tex_nodes[id] = []
		_queue.append(id)
	(_tex_nodes[id] as Array).append(tr)


func _process(_dt: float) -> void:
	if not visible or _wait or _queue.is_empty():
		return
	var any := false
	for r in _rv:
		if _queue.is_empty():
			break
		var id: String = _queue.pop_front()
		var t := _find(id)
		var mi: MeshInstance3D = r[1]
		if Food.has(id):
			mi.mesh = Food.mesh(id)
		else:
			mi.mesh = Plush.avatar_mesh(id) if Plush.is_staff(id) else Plush.mesh(t)
		var bb := mi.mesh.get_aabb()
		var c := bb.get_center()
		var rad := maxf(bb.size.length() * 0.5, 0.01)
		var cam: Camera3D = r[2]
		cam.position = c + Vector3(0, 0.3, 1).normalized() * (rad / tan(deg_to_rad(cam.fov * 0.5)) * 0.95)
		cam.look_at(c)
		(r[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		r[3] = id
		any = true
	if not any:
		return
	_wait = true
	await RenderingServer.frame_post_draw
	for r in _rv:
		var id2 := str(r[3])
		if id2 == "":
			continue
		r[3] = ""
		var img := (r[0] as SubViewport).get_texture().get_image()
		if img == null:
			continue
		var tex := ImageTexture.create_from_image(img)
		icon_cache[id2] = tex
		for tr in _tex_nodes.get(id2, []):
			if is_instance_valid(tr):
				(tr as TextureRect).texture = tex
		if id2 == sel and is_instance_valid(_d_icon):
			_d_icon.texture = tex
	_wait = false


# --- 모양 --------------------------------------------------------------------------------

func _label(t: String, px: int, c: Color, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f != null else Mk.ui)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	return l


func _hline() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINE
	r.custom_minimum_size = Vector2(0, 1)
	return r


func _flat_button(t: String, px: int, boxed := false) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Mk.ui)
	b.add_theme_font_size_override("font_size", px)
	for st in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(st, INK)
	b.add_theme_color_override("font_disabled_color", Color(SUB, 0.6))
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("#e9e3d7") if st == "hover" else Color(1, 1, 1, 0.0)
		s.border_color = LINE if boxed else Color(0, 0, 0, 0)
		s.set_border_width_all(1 if boxed else 0)
		s.content_margin_left = 12
		s.content_margin_right = 12
		s.content_margin_top = 6
		s.content_margin_bottom = 6
		b.add_theme_stylebox_override(st, s)
	return b


func _style_tab(b: Button, on: bool) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.0)
	s.border_color = INK if on else Color(0, 0, 0, 0)
	s.border_width_bottom = 2
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", s)
	b.add_theme_color_override("font_color", INK if on else SUB)
