class_name Dex
extends Control
## 전체 도감: Tab(또는 메뉴의 전체 도감)으로 연다. 1.24.4부터 펼친 책 모양이다.
## 왼쪽 쪽은 고른 묶음의 인형 칸(아직 없는 칸은 빈자리), 오른쪽 쪽은 고른 인형의 큰 그림 · 번호 · 설명 · 정보,
## 책 오른쪽 옆의 색인 탭으로 묶음을 고른다 (Q · E로도 넘긴다). 선물 코드를 만들고 (운영진은 횟수 제한 없이)
## 내 캐릭터로 쓴다. 운영진 칸은 운영진 계정에 처음부터 있다.

const INK := Color("#26231f")
const SUB := Color("#877d70")
const LINE := Color("#ddd4c3")
const PAPER := Color("#f8f4ea")
const CARD := Color("#fffdf8")
const EMPTY := Color("#f1ebdf")
const PICK := Color("#efe5d0")
const COVER := Color("#27342e")
const MAT := Color("#ece4d2")
## 색인 탭 종이 색 (묶음 차례대로 돌려 쓴다)
const TABS := [Color("#d9c9a7"), Color("#c7d1be"), Color("#c6d1d9"), Color("#ddcbc1"), Color("#d3ccdc"), Color("#dad4b9")]
const ICON := 128
const SLOT := Vector2(128, 174)
## 책이 화면 가장자리에서 떨어진 거리 (오른쪽은 색인 탭 자리까지)
const BOOK := [60, 38, 214, 38]

static var icon_cache := {}  # 인형 id -> Texture2D

var main: Node
var from_menu := false
var cat := "land"
var sel := ""
var _tabs: VBoxContainer
var _left: VBoxContainer
var _right: VBoxContainer
var _grid: GridContainer
var _scroll: ScrollContainer
var _count: Label
var _title: Label
var _prog: Label
var _bar: ColorRect
var _sub: Label
var _page: Label
var _prev: Button
var _next: Button
var _d_icon: TextureRect
var _d_no: Label
var _d_set: Label
var _d_name: Label
var _d_desc: Label
var _d_facts: GridContainer
var _d_gift: Button
var _d_look: Button
var _d_note: Label
var _tex_nodes := {}  # id -> [TextureRect]
var _queue: Array = []
var _rv: Array = []  # [SubViewport, MeshInstance3D, Camera3D, 그리는 중인 id]
var _wait := false
var _big: Array = []  # 큰 그림 전용 [SubViewport, MeshInstance3D, Camera3D]: 고를 때마다 다시 찍는다


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.025, 0.68)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# 색인 탭: 책 오른쪽 가장자리 밑에 끼워져 있다 (그래서 책보다 먼저 그린다)
	_tabs = VBoxContainer.new()
	_tabs.anchor_left = 1.0
	_tabs.anchor_right = 1.0
	_tabs.anchor_bottom = 1.0
	_tabs.offset_left = -BOOK[2] - 22
	_tabs.offset_right = -BOOK[2] + 168
	_tabs.offset_top = BOOK[1] + 34
	_tabs.offset_bottom = -BOOK[3] - 20
	_tabs.add_theme_constant_override("separation", 5)
	add_child(_tabs)
	# 책: 짙은 천 표지 위에 두 쪽, 가운데 접히는 곳에 그늘
	var book := PanelContainer.new()
	book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	book.offset_left = BOOK[0]
	book.offset_top = BOOK[1]
	book.offset_right = -BOOK[2]
	book.offset_bottom = -BOOK[3]
	var cs := StyleBoxFlat.new()
	cs.bg_color = COVER
	cs.border_color = Color("#33433b")
	cs.set_border_width_all(3)
	cs.set_corner_radius_all(10)
	cs.shadow_color = Color(0, 0, 0, 0.5)
	cs.shadow_size = 28
	cs.shadow_offset = Vector2(0, 12)
	cs.set_content_margin_all(15)
	book.add_theme_stylebox_override("panel", cs)
	add_child(book)
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 0)
	book.add_child(pages)
	var lp := PanelContainer.new()
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lp.size_flags_stretch_ratio = 1.48
	lp.add_theme_stylebox_override("panel", _page_style(true))
	pages.add_child(lp)
	pages.add_child(_gutter())
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rp.add_theme_stylebox_override("panel", _page_style(false))
	pages.add_child(rp)
	_build_left(lp)
	_build_right(rp)
	_make_viewports()


## 왼쪽 쪽: 머리글, 묶음 이름과 모은 정도, 인형 칸, 아래쪽 넘기기
func _build_left(lp: PanelContainer) -> void:
	_left = VBoxContainer.new()
	_left.add_theme_constant_override("separation", 10)
	lp.add_child(_left)
	var rh := HBoxContainer.new()
	rh.add_child(_label("골목 뽑기방  인형 도감", 15, SUB))
	rh.add_child(_spacer())
	_count = _label("", 15, SUB)
	rh.add_child(_count)
	_left.add_child(rh)
	_left.add_child(_rule(INK, 2, 0.75))
	var tr := HBoxContainer.new()
	_title = _label("", 36, INK, Mk.font_b)
	_title.size_flags_vertical = Control.SIZE_SHRINK_END
	tr.add_child(_title)
	tr.add_child(_spacer())
	var pv := VBoxContainer.new()
	pv.size_flags_vertical = Control.SIZE_SHRINK_END
	pv.add_theme_constant_override("separation", 6)
	_prog = _label("", 20, INK, Mk.font_b)
	_prog.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pv.add_child(_prog)
	var track := ColorRect.new()
	track.color = LINE
	track.custom_minimum_size = Vector2(180, 4)
	pv.add_child(track)
	_bar = ColorRect.new()
	_bar.color = INK
	_bar.anchor_bottom = 1.0
	track.add_child(_bar)
	tr.add_child(pv)
	_left.add_child(tr)
	_sub = _label("", 15, SUB)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_left.add_child(_sub)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.resized.connect(_fit_columns)
	_style_scroll(_scroll)
	_left.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_scroll.add_child(_grid)
	_left.add_child(_rule(LINE, 2))
	var ft := HBoxContainer.new()
	var keys := not Save.mobile()
	_prev = _button("이전 묶음  Q" if keys else "이전 묶음", 15, "text")
	_prev.pressed.connect(_turn.bind(-1))
	ft.add_child(_prev)
	ft.add_child(_spacer())
	_page = _label("", 15, SUB, Mk.font_b)
	ft.add_child(_page)
	ft.add_child(_spacer())
	_next = _button("E  다음 묶음" if keys else "다음 묶음", 15, "text")
	_next.pressed.connect(_turn.bind(1))
	ft.add_child(_next)
	_left.add_child(ft)


## 오른쪽 쪽: 닫기, 액자 같은 큰 그림, 번호와 묶음, 이름, 설명, 정보 표, 단추
func _build_right(rp: PanelContainer) -> void:
	_right = VBoxContainer.new()
	_right.add_theme_constant_override("separation", 8)
	rp.add_child(_right)
	var top := HBoxContainer.new()
	top.add_child(_spacer())
	var close := _button("닫기" if Save.mobile() else "닫기  Tab", 15, "line")
	close.pressed.connect(close_dex)
	top.add_child(close)
	_right.add_child(top)
	var plate := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = MAT
	ps.border_color = Color("#d5cab5")
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(3)
	ps.set_content_margin_all(14)
	plate.add_theme_stylebox_override("panel", ps)
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(plate)
	_d_icon = TextureRect.new()
	_d_icon.custom_minimum_size = Vector2(240, 230)
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plate.add_child(_d_icon)
	var cap := HBoxContainer.new()
	_d_no = _label("", 14, SUB, Mk.font_b)
	cap.add_child(_d_no)
	cap.add_child(_spacer())
	_d_set = _label("", 14, SUB)
	cap.add_child(_d_set)
	_right.add_child(cap)
	_d_name = _label("", 32, INK, Mk.font_b)
	_right.add_child(_d_name)
	_right.add_child(_rule(INK, 2, 0.75))
	_d_desc = _label("", 18, INK)
	_d_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_desc.add_theme_constant_override("line_spacing", 4)
	_right.add_child(_d_desc)
	_d_facts = GridContainer.new()
	_d_facts.columns = 2
	_d_facts.add_theme_constant_override("h_separation", 22)
	_d_facts.add_theme_constant_override("v_separation", 7)
	_right.add_child(_d_facts)
	_right.add_child(_rule(LINE, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_d_look = _button("내 캐릭터로 하기", 17, "fill")
	_d_look.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_d_look.pressed.connect(_use_look)
	row.add_child(_d_look)
	_d_gift = _button("선물 코드 만들기", 17, "line")
	_d_gift.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_d_gift.pressed.connect(_gift)
	row.add_child(_d_gift)
	_right.add_child(row)
	_d_note = _label("", 14, SUB)
	_d_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_note.custom_minimum_size = Vector2(0, 40)
	_right.add_child(_d_note)


func _make_viewports() -> void:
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
		env.environment.ambient_light_energy = 0.52
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, 30, 0)
		sun.light_energy = 0.8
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


static func _got(list: Array) -> int:
	var got := 0
	for t in list:
		if have(t) > 0:
			got += 1
	return got


func open(menu := false) -> void:
	from_menu = menu
	main.get_tree().paused = true
	Sfx.stop_loops()
	if not main.testing and not main.touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_show_cat(cat)
	Sfx.play("page", -4.0)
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
			_turn(1 if kc == KEY_E else -1)
			get_viewport().set_input_as_handled()
		return
	if kc == KEY_TAB and main.intro_done and not main.hud.menu_open() and main.mode in ["walk", "machine", "inspect"] \
			and not main.together.typing():
		open(false)
		get_viewport().set_input_as_handled()


## 책장을 넘긴다: 앞(1) 또는 뒤(-1) 묶음으로
func _turn(d: int) -> void:
	var cs := cats()
	var i := 0
	for k in cs.size():
		if cs[k][0] == cat:
			i = k
	_show_cat(str(cs[posmod(i + d, cs.size())][0]))
	Sfx.play("page", -6.0)


func _show_cat(c: String) -> void:
	cat = c
	var cs := cats()
	var at := 0
	for ch in _tabs.get_children():
		ch.queue_free()
	for k in cs.size():
		var cc: Array = cs[k]
		if cc[0] == c:
			at = k
		_tabs.add_child(_tab(cc, k, cc[0] == c))
	var list := items(c)
	var got := _got(list)
	_title.text = str(cs[at][1])
	_prog.text = "%d / %d" % [got, list.size()]
	_bar.anchor_right = float(got) / maxf(1.0, list.size())
	_bar.offset_right = 0.0
	_page.text = "%d  /  %d" % [at + 1, cs.size()]
	_count.text = "모은 인형  %d / %d종" % [Save.kinds(), Plush.TYPES.size()]
	_sub.text = ""
	if c == "food":
		var nx := Save.food_next()
		_count.text = "먹어 본 음식  %d / %d가지" % [Food.tried(), Food.ITEMS.size()]
		_sub.text = ("다음 보상: %d가지를 먹으면 코인 %d개" % [int(nx[0]), int(nx[1])]) if not nx.is_empty() else "먹어 보기 보상을 다 받았어요"
	elif c == "staff":
		_sub.text = "뽑기에서는 나오지 않아요. 운영진이 만든 선물 코드로만 받을 수 있어요."
	_sub.visible = _sub.text != ""
	for ch in _grid.get_children():
		ch.queue_free()
	_tex_nodes.clear()
	_queue.clear()
	for i in list.size():
		_grid.add_child(_card(list[i], i))
	_scroll.scroll_vertical = 0
	_fit_columns()
	var pick := ""
	for t in list:
		if str(t.id) == sel:
			pick = sel
	_select(pick if pick != "" else (str(list[0].id) if not list.is_empty() else ""))
	# 넘긴 쪽이 살짝 떠오른다
	if visible:
		_left.modulate.a = 0.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_left, "modulate:a", 1.0, 0.22)


## 칸 수는 쪽 너비에 맞추고, 남는 너비는 칸마다 나눠 가져서 줄 끝이 쪽 끝에 맞는다
func _fit_columns() -> void:
	if _grid == null or _scroll == null:
		return
	var w := _scroll.size.x - 14.0
	var cols := maxi(2, int((w + 10.0) / (SLOT.x + 10.0)))
	_grid.columns = cols
	var cw := floorf((w - (cols - 1) * 10.0) / cols)
	for ch in _grid.get_children():
		(ch as Control).custom_minimum_size.x = maxf(SLOT.x, cw)


func _card(t: Dictionary, idx: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = SLOT
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = str(t.name)
	b.set_meta("id", str(t.id))
	var n := have(t)
	b.set_meta("got", n > 0)
	_style_card(b, false)
	var no := _label("%02d" % (idx + 1), 12, SUB, Mk.font_b)
	no.position = Vector2(10, 7)
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(no)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 22
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 3)
	b.add_child(v)
	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(104, 98)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 아직 없는 것은 빈자리에 흐린 그림자로만
	ic.modulate = Color.WHITE if n > 0 else Color(0.3, 0.28, 0.26, 0.3)
	v.add_child(ic)
	_icon_for(str(t.id), ic)
	var nl := _label(str(t.name), 14, INK if n > 0 else SUB, Mk.font_b)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.clip_text = true
	nl.custom_minimum_size = Vector2(SLOT.x - 12, 0)
	nl.size_flags_horizontal = Control.SIZE_FILL
	v.add_child(nl)
	var cl := _label(("%d개" % n) if n > 0 else "아직 없음", 12, SUB)
	if Plush.set_of(t) == "food":
		cl.text = ("%d번 먹음" % n) if n > 0 else "아직 안 먹어 봄"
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


func _fact(k: String, v: String) -> void:
	_d_facts.add_child(_label(k, 15, SUB))
	var l := _label(v, 15, INK, Mk.font_b)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_d_facts.add_child(l)


func _select(id: String) -> void:
	sel = id
	_d_note.text = ""
	for ch in _d_facts.get_children():
		ch.queue_free()
	for ch in _grid.get_children():
		if ch is Button and ch.has_meta("id"):
			_style_card(ch as Button, str(ch.get_meta("id")) == id)
	if id == "":
		return
	var t := _find(id)
	var n := have(t)
	var list := items(cat)
	_big_icon(id, t)
	_d_icon.modulate = Color.WHITE if n > 0 else Color(0.3, 0.28, 0.26, 0.35)
	_d_icon.pivot_offset = _d_icon.size / 2.0
	_d_icon.scale = Vector2(0.96, 0.96)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_d_icon, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_d_name.text = str(t.name)
	_d_no.text = "No. %02d" % (list.find(t) + 1)
	if Plush.set_of(t) == "food":
		_d_set.text = "음식"
		_d_desc.text = str(t.desc)
		_fact("먹은 횟수", ("%d번" % n) if n > 0 else "아직 안 먹어 봤어요")
		_fact("파는 곳", Food.place(t))
		_d_note.text = "" if n > 0 else "사 먹으면 여기에 들어와요."
		_d_gift.visible = false
		_d_look.visible = false
		return
	var staff := Plush.set_of(t) == "staff"
	_d_set.text = "운영진" if staff else str(Plush.SETS.get(Plush.set_of(t), ""))
	_d_desc.text = "운영진 인형이에요. 뽑기에서는 나오지 않고, 운영진이 만든 선물 코드로 받을 수 있어요." if staff else Plush.desc(t)
	if staff:
		_fact("상태", "운영진 계정에 있어요" if Save.is_admin() else (("선물로 받았어요  %d개" % n) if n > 0 else "아직 없어요"))
	else:
		_fact("가진 수", ("%d개" % n) if n > 0 else "아직 없어요")
		var w := int(t.get("w", 0))
		if w > 0:
			_fact("나오는 정도", "자주 나와요" if w >= 10 else ("가끔 나와요" if w >= 5 else "잘 안 나와요"))
	_fact("이 묶음", "%d / %d 모음" % [_got(list), list.size()])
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


## 고른 인형을 큰 화면(384픽셀)으로 한 번 찍어 그대로 보여 준다 (저장해 두지 않는다)
func _big_icon(id: String, t: Dictionary) -> void:
	if _big.is_empty():
		var vp := SubViewport.new()
		vp.size = Vector2i(384, 384)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(vp)
		var src: SubViewport = _rv[0][0]
		for c in src.get_children():
			if c is WorldEnvironment or c is DirectionalLight3D:
				vp.add_child(c.duplicate())
		var mi := MeshInstance3D.new()
		vp.add_child(mi)
		var cam := Camera3D.new()
		cam.fov = 30.0
		cam.near = 0.01
		vp.add_child(cam)
		_big = [vp, mi, cam]
	var bmi: MeshInstance3D = _big[1]
	if Food.has(id):
		bmi.mesh = Food.mesh(id)
	else:
		bmi.mesh = Plush.avatar_mesh(id) if Plush.is_staff(id) else Plush.mesh(t)
	var bb := bmi.mesh.get_aabb()
	var c := bb.get_center()
	var rad := maxf(bb.size.length() * 0.5, 0.01)
	var bcam: Camera3D = _big[2]
	bcam.position = c + Vector3(0, 1.3 if id in ["ray", "f_ray"] else 0.3, 1).normalized() * (rad / tan(deg_to_rad(bcam.fov * 0.5)) * 0.95)
	bcam.look_at(c)
	var bvp: SubViewport = _big[0]
	bvp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_d_icon.texture = bvp.get_texture()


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
		cam.position = c + Vector3(0, 1.3 if id in ["ray", "f_ray"] else 0.3, 1).normalized() * (rad / tan(deg_to_rad(cam.fov * 0.5)) * 0.95)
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
	_wait = false


# --- 모양 --------------------------------------------------------------------------------

func _label(t: String, px: int, c: Color, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f != null else Mk.font_r)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	return l


func _spacer() -> Control:
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return sp


func _rule(c: Color, h: int, a := 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(c, a)
	r.custom_minimum_size = Vector2(0, h)
	return r


## 종이 한 쪽: 바깥 모서리만 둥글고, 바깥 가장자리에 겹친 종이 결 (책장 두께)
func _page_style(left: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PAPER
	s.border_color = Color("#e3dbc9")
	if left:
		s.border_width_left = 5
		s.corner_radius_top_left = 6
		s.corner_radius_bottom_left = 6
	else:
		s.border_width_right = 5
		s.corner_radius_top_right = 6
		s.corner_radius_bottom_right = 6
	s.content_margin_left = 34 if left else 26
	s.content_margin_right = 26 if left else 34
	s.content_margin_top = 26
	s.content_margin_bottom = 20
	return s


## 가운데 접히는 곳: 종이가 안으로 말려 들어가며 어두워진다
func _gutter() -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(34, 0)
	var base := ColorRect.new()
	base.color = PAPER
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.add_child(base)
	var steps := [0.012, 0.022, 0.035, 0.05, 0.07, 0.1]
	for i in steps.size():
		for sd in [-1, 1]:
			var r := ColorRect.new()
			r.color = Color(0.2, 0.15, 0.08, steps[i])
			r.anchor_left = 0.5
			r.anchor_right = 0.5
			r.anchor_bottom = 1.0
			var x0 := 17.0 - (i + 1) * 2.5
			r.offset_left = -x0 - 2.5 if sd < 0 else x0
			r.offset_right = -x0 if sd < 0 else x0 + 2.5
			g.add_child(r)
	var mid := ColorRect.new()
	mid.color = Color("#c9bea9")
	mid.anchor_left = 0.5
	mid.anchor_right = 0.5
	mid.anchor_bottom = 1.0
	mid.offset_left = -1
	mid.offset_right = 1
	g.add_child(mid)
	return g


## kind: "fill" 먹색 단추, "line" 테두리 단추, "text" 글자만
func _button(t: String, px: int, kind: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Mk.font_b)
	b.add_theme_font_size_override("font_size", px)
	var fc := PAPER if kind == "fill" else (SUB if kind == "text" else INK)
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", PAPER if kind == "fill" else INK)
	b.add_theme_color_override("font_pressed_color", PAPER if kind == "fill" else INK)
	b.add_theme_color_override("font_disabled_color", Color("#f4efe4") if kind == "fill" else Color(SUB, 0.55))
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(3)
		s.content_margin_left = 16 if kind != "text" else 4
		s.content_margin_right = 16 if kind != "text" else 4
		s.content_margin_top = 9 if kind != "text" else 4
		s.content_margin_bottom = 9 if kind != "text" else 4
		match kind:
			"fill":
				s.bg_color = {"normal": INK, "hover": Color("#3b3630"), "pressed": Color("#14120f"), "disabled": Color("#c2b9aa")}[st]
			"line":
				s.bg_color = Color("#efe7d6") if st in ["hover", "pressed"] else Color(1, 1, 1, 0)
				s.border_color = LINE if st == "disabled" else INK
				s.set_border_width_all(2)
			_:
				s.bg_color = Color(1, 1, 1, 0)
		b.add_theme_stylebox_override(st, s)
	return b


## 색인 탭 하나: 책 밑에 끼운 쪽(왼쪽 22픽셀)은 가려진다. 고른 묶음은 종이색, 모은 수는 오른쪽에
func _tab(cc: Array, k: int, on: bool) -> Button:
	var list := items(str(cc[0]))
	var got := _got(list)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 40)
	b.tooltip_text = str(cc[1])
	for st in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		var base: Color = PAPER if on else TABS[k % TABS.size()]
		s.bg_color = base.lightened(0.18) if st == "hover" and not on else base
		s.corner_radius_top_right = 6
		s.corner_radius_bottom_right = 6
		s.shadow_color = Color(0, 0, 0, 0.18)
		s.shadow_size = 3
		s.shadow_offset = Vector2(1, 1)
		b.add_theme_stylebox_override(st, s)
	# 두 줄: 묶음 이름, 그 밑에 모은 수 (다 모은 묶음은 먹색)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 36
	v.offset_right = -10
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var nm := _label(str(cc[1]), 15, INK if on else Color(INK, 0.8), Mk.font_b if on else Mk.font_r)
	nm.clip_text = true
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nm)
	var done := got == list.size() and got > 0
	var n := _label((("%d / %d  다 먹어 봄" if cc[0] == "food" else "%d / %d  다 모음") if done else "%d / %d") % [got, list.size()], 12, INK if done else SUB, Mk.font_b if done else Mk.font_r)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	b.pressed.connect(func() -> void:
		if str(cc[0]) != cat:
			_show_cat(str(cc[0]))
			Sfx.play("page", -6.0))
	return b


## 인형 칸: 가진 것은 흰 카드, 없는 것은 빈자리. 고른 칸은 먹색 테두리.
## 테두리는 2픽셀: 화면이 줄어도 선이 사라지지 않게
func _style_card(b: Button, on: bool) -> void:
	var got := bool(b.get_meta("got", true))
	for st in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		var base := CARD if got else EMPTY
		s.bg_color = PICK if on else (base.darkened(0.025) if st != "normal" else base)
		s.border_color = INK if on else (Color("#e2d9c7") if got else Color("#e6dece"))
		s.set_border_width_all(2)
		s.set_corner_radius_all(3)
		b.add_theme_stylebox_override(st, s)


func _style_scroll(sc: ScrollContainer) -> void:
	var bar := sc.get_v_scroll_bar()
	var tr := StyleBoxFlat.new()
	tr.bg_color = Color(LINE, 0.6)
	tr.set_corner_radius_all(3)
	tr.content_margin_left = 3
	tr.content_margin_right = 3
	bar.add_theme_stylebox_override("scroll", tr)
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := StyleBoxFlat.new()
		g.bg_color = Color(INK, 0.55 if st == "grabber" else 0.8)
		g.set_corner_radius_all(3)
		bar.add_theme_stylebox_override(st, g)
