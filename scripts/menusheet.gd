class_name MenuSheet
extends Control
## 1.14.4: choosing something to eat or drink. A printed menu with photos, not the amber display the other
## pages use: the 포장마차 has a laminated sheet under a striped awning, the vending machines a panel with
## numbered buttons, the 슈퍼 a shelf rail with price tickets. Picking a photo shows it large at the right;
## 사기 (or the same photo again, or Enter) buys it.

const INK := Color("#26282b")
const SOFT := Color("#6d7176")
const LINE := Color("#d5d8da")
const LOOK := {
	"cart": {"bg": Color("#fdfaf3"), "main": Color("#c4302b"), "tint": Color("#fbe9e3"), "kind": "awning"},
	"noodle": {"bg": Color("#fbf7ef"), "main": Color("#8a3a1c"), "tint": Color("#f4e6da"), "kind": "awning"},
	"vend": {"bg": Color("#f7f9fa"), "main": Color("#2463a6"), "tint": Color("#e4eef8"), "kind": "machine"},
	"svend": {"bg": Color("#f7f9fa"), "main": Color("#2463a6"), "tint": Color("#e4eef8"), "kind": "machine"},
	"super": {"bg": Color("#ffffff"), "main": Color("#1c7a47"), "tint": Color("#e3f3e9"), "kind": "rail"},
}

var hud: Node
var page := ""
var sel := -1
var items: Array = []
var cards: Array = []
var buy: Button
var _th: Dictionary = {}
var _hold: CenterContainer
var _big: TextureRect
var _name: Label
var _taste: Label
var _desc: Label
var _price: Label
var _had: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_hold = CenterContainer.new()
	_hold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hold)


func close() -> void:
	visible = false
	page = ""


# --- what is on the page --------------------------------------------------------------------------

func _gather(p: String) -> Array:
	var out: Array = []
	if p == "vend":
		var tried: Array = Save.data.get("drinks", [])
		for i: int in [0, 4, 1, 5, 2, 3]:  # as they stand in the window
			var dk: Array = Arcade.DRINKS[i]
			var d := Food.by_id("food_" + str(dk[0]))
			out.append({"id": str(d.id), "photo": str(d.id) + "_shelf", "act": "drink:%d" % i, "name": str(d.name), "price": 1, "tag": "",
				"had": tried.has(dk[0]), "taste": str(dk[3]), "desc": str(d.get("desc", "")), "no": int(Arcade.SLOT.get(d.id, 0))})
		for id in Arcade.SNACKS:
			var sn := Food.by_id(str(id))
			out.append({"id": str(id), "photo": str(id) + "_shelf", "act": "snack:" + str(id), "name": str(sn.name), "price": int(sn.price), "tag": "",
				"had": Food.count(str(id)) > 0, "taste": str(sn.taste), "desc": str(sn.get("desc", "")), "no": int(Arcade.SLOT.get(id, 0))})
		return out
	var treat: bool = hud.treat_all
	for t in Food.sold_at(p):
		if not Food.open_now(t):
			continue
		var tag := ""
		if t.has("season"):
			tag = str(Food.SEASON_NAME[str(t.season)]) + " 메뉴"
		elif t.has("time"):
			tag = "아침 메뉴" if str(t.time) == "morning" else "밤 메뉴"
		var price := int(t.price)
		out.append({"id": str(t.id), "photo": str(t.id) + ("_shelf" if p in ["svend", "su_fridge"] else ""), "act": ("treat:" if treat and price > 0 else "eat:") + str(t.id),
			"name": str(t.name), "price": price, "tag": tag, "had": Food.count(str(t.id)) > 0, "taste": str(t.get("taste", "")), "desc": str(t.get("desc", "")), "no": out.size() + 1 if p == "svend" else 0})
	return out


## keep: the action that should stay chosen (after a refusal, or when 한턱 쏘기 is switched).
func open(p: String, keep := "") -> void:
	page = p
	visible = true
	for c in _hold.get_children():
		_hold.remove_child(c)
		c.queue_free()
	_th = LOOK["super" if p.begins_with("su_") else p]
	var tg: Together = hud.get_parent().together
	var fr := tg.eat_friends()
	if keep == "" or fr == 0:
		hud.treat_all = false
	items = _gather(p)
	cards = []
	sel = -1
	var main: Color = _th.main
	var n := items.size()
	var cols := 3 if n <= 3 else (4 if n == 4 else 5)
	var cw := 236 if n <= 3 else (204 if n == 4 else 172)
	var sheet := PanelContainer.new()
	var sb := _box(_th.bg, 12)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 8)
	if str(_th.kind) == "awning":  # the clear edge of the laminate
		sb.border_color = Color(1, 1, 1, 0.55)
		sb.set_border_width_all(7)
		sb.set_expand_margin_all(7)
	sheet.add_theme_stylebox_override("panel", sb)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_hold.add_child(sheet)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	sheet.add_child(vb)
	var head := Head.new()
	head.kind = str(_th.kind)
	head.col = main
	head.title = str(hud.TITLES.get(p, "메뉴"))
	head.coins = int(Save.data.coins)
	head.custom_minimum_size = Vector2(0, 104 if head.kind == "awning" else 84)
	vb.add_child(head)
	var shut := _button("닫기", Color(1, 1, 1, 0.0), Color.WHITE, 22)
	shut.set_meta("action", "resume")
	shut.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	shut.offset_left = -112
	shut.offset_right = -22
	shut.offset_top = 18
	shut.offset_bottom = 64
	shut.pressed.connect(func() -> void:
		Sfx.play("click")
		hud.act.emit("resume"))
	head.add_child(shut)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 30)
	pad.add_theme_constant_override("margin_right", 30)
	pad.add_theme_constant_override("margin_top", 20)
	pad.add_theme_constant_override("margin_bottom", 22)
	vb.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	pad.add_child(row)
	# left: the photos and the small print under them
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	left.custom_minimum_size.x = maxi(mini(n, cols) * (cw + 10) - 10, 482)
	row.add_child(left)
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 12)
	left.add_child(grid)
	for k in n:
		_card(grid, k, cw)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(fill)
	if fr > 0:
		left.add_child(_treat_row(fr))
	var later: Array = []
	if p != "vend":
		for t in Food.sold_at(p):
			if not Food.open_now(t):
				later.append("%s %s" % [str(t.name), Food.when(t).trim_suffix("에만")])
	if later.size() > 0:
		left.add_child(_words("다른 때 나오는 메뉴: " + " · ".join(later), 18, SOFT))
	var note := "음식 도감 %d / %d" % [Food.tried(), Food.ITEMS.size()]
	var nx: Array = Save.food_next()
	if not nx.is_empty():
		note += " · %d가지를 먹어 보면 코인 %d개를 드려요" % [int(nx[0]), int(nx[1])]
	left.add_child(_words(note, 18, SOFT))
	# right: the chosen one
	var bar := ColorRect.new()
	bar.color = LINE
	bar.custom_minimum_size.x = 1
	row.add_child(bar)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(290, 0)
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	_big = TextureRect.new()
	_big.custom_minimum_size = Vector2(290, 246)
	_big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_big.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_big.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	right.add_child(_big)
	_name = _words("", 30, INK, Mk.font_b)
	right.add_child(_name)
	_taste = _words("", 20, main, Mk.font_b)
	right.add_child(_taste)
	_desc = _words("", 18, SOFT)
	_desc.custom_minimum_size.y = 76
	right.add_child(_desc)
	var rf := Control.new()
	rf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(rf)
	_had = _words("", 18, SOFT)
	right.add_child(_had)
	_price = _words("", 26, INK, Mk.font_b)
	right.add_child(_price)
	buy = _button("사기", main, Color.WHITE, 26)
	buy.custom_minimum_size.y = 62
	buy.set_meta("action", "buy")
	buy.pressed.connect(_buy)
	right.add_child(buy)
	var want := 0
	for k in n:
		if str(items[k].act) == keep:
			want = k
	if n == 0:
		_name.text = "지금은 파는 게 없어요"
		buy.disabled = true
		(func() -> void: shut.grab_focus()).call_deferred()
		return
	_pick(want)
	if hud.page_note != "":  # why the last try did not work
		_had.text = str(hud.page_note)
		_had.add_theme_color_override("font_color", Color("#c4302b"))
		hud.page_note = ""
	var f: Control = cards[want]
	if keep == "food_treat":
		f = find_child("Treat", true, false)
	(func() -> void:
		if is_instance_valid(f) and f.is_inside_tree():
			f.grab_focus()).call_deferred()


# --- pieces -----------------------------------------------------------------------------------------

func _box(c: Color, rad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rad)
	return s


## Lines break between words, not in the middle of one (a joiner goes between the letters).
static func _keep(t: String) -> String:
	var out := ""
	for i in t.length():
		out += t[i]
		if i + 1 < t.length() and t[i] != " " and t[i + 1] != " " and t[i] != "\n":
			out += "\u2060"
	return out


func _words(t: String, px: int, c: Color, f: Font = null) -> Label:
	var l := Label.new()
	l.text = _keep(t)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", f if f != null else Mk.font_r)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	return l


func _button(t: String, bg: Color, ink: Color, px: int) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", Mk.font_b)
	b.add_theme_font_size_override("font_size", px)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, ink)
	b.add_theme_color_override("font_disabled_color", Color("#9aa0a5"))
	var off := _box(bg, 6)
	var on := _box(bg.darkened(0.14) if bg.a > 0.0 else Color(1, 1, 1, 0.2), 6)
	var ring := _box(Color(0, 0, 0, 0), 6)
	ring.border_color = INK if bg.a > 0.0 else Color.WHITE
	ring.set_border_width_all(3)
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", on)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_stylebox_override("disabled", _box(Color("#e6e8ea"), 6))
	b.add_theme_stylebox_override("focus", ring)
	return b


func _cost(it: Dictionary) -> String:
	if int(it.price) <= 0:
		return "그냥 드려요"
	var tg: Together = hud.get_parent().together
	var heads := tg.eat_friends() + 1 if hud.treat_all else 1
	return "코인 %d개" % (int(it.price) * heads)


func _card(into: Control, k: int, cw: int) -> void:
	var it: Dictionary = items[k]
	var ph := int(cw * 0.8)
	var b := Button.new()
	b.name = "Card%d" % k
	b.custom_minimum_size = Vector2(cw, ph + 72)
	b.set_meta("action", str(it.act))
	into.add_child(b)
	cards.append(b)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.position = Vector2(6, 6)
	pic.size = Vector2(cw - 12, ph - 6)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	hud.photos.fill(str(it.photo), pic)
	var put := func(t: String, r: Rect2, f: Font, px: int, c: Color) -> Label:
		var l := _words(t, px, c, f)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = r.position
		l.size = r.size
		b.add_child(l)
		return l
	var corner := func(r: Rect2, c: Color, t: String) -> void:
		var plate := ColorRect.new()
		plate.color = c
		plate.position = r.position
		plate.size = r.size
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(plate)
		put.call(t, r, Mk.font_b, 15, Color.WHITE)
	if str(it.tag) != "":
		corner.call(Rect2(6, 6, 82, 26), _th.main, str(it.tag))
	if int(it.no) > 0:
		corner.call(Rect2(6, 6, 34, 26), _th.main, str(it.no))
	if bool(it.had):
		corner.call(Rect2(cw - 72, ph - 26, 66, 26), Color("#4a4f54"), "먹어 봄" if not str(it.act).begins_with("drink:") else "마셔 봄")
	var px := 22
	while px > 15 and Mk.font_b.get_string_size(str(it.name), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > cw - 12.0:
		px -= 1
	put.call(str(it.name), Rect2(4, ph + 4, cw - 8, 34), Mk.font_b, px, INK)
	put.call(_cost(it), Rect2(4, ph + 36, cw - 8, 28), Mk.font_r, 19, SOFT)
	# a click or a tap on another photo only picks it; on the picked one it buys
	b.focus_entered.connect(func() -> void:
		if sel != k:
			b.set_meta("fresh", Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
			_pick(k)
			Sfx.play("tick", -8.0))
	b.pressed.connect(func() -> void:
		if sel != k:
			_pick(k)
		elif bool(b.get_meta("fresh", false)):
			b.set_meta("fresh", false)
		else:
			_buy())


func _treat_row(fr: int) -> Button:
	var on: bool = hud.treat_all
	var b := _button("한턱 쏘기: 방에 있는 %d명 모두에게 하나씩" % (fr + 1) + ("   켜짐" if on else "   꺼짐"), _th.tint, INK, 20)
	b.name = "Treat"
	b.set_meta("action", "food_treat")
	b.custom_minimum_size.y = 46
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		hud.act.emit("food_treat"))
	return b


func _pick(k: int) -> void:
	sel = k
	var main: Color = _th.main
	for i in cards.size():
		var b: Button = cards[i]
		var on := i == k
		var s := _box(_th.tint if on else Color(_th.tint, 0.0), 6)
		s.border_color = main if on else LINE
		s.set_border_width_all(3 if on else 1)
		var h := s.duplicate() as StyleBoxFlat
		if not on:
			h.bg_color = Color(_th.tint, 0.6)
			h.border_color = main.lightened(0.3)
		for st in ["normal", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, s)
		for st in ["hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, h)
	var it: Dictionary = items[k]
	hud.photos.fill(str(it.photo), _big)
	_name.text = str(it.name)
	_taste.text = _keep(str(it.taste))
	_desc.text = _keep(str(it.desc))
	_had.text = ("마셔 봤어요" if str(it.act).begins_with("drink:") else "먹어 봤어요") if bool(it.had) else "아직 안 " + ("마셔 봤어요" if str(it.act).begins_with("drink:") else "먹어 봤어요")
	_had.add_theme_color_override("font_color", SOFT)
	_price.text = _cost(it)
	buy.text = "받기" if int(it.price) <= 0 else ("한턱 쏘기" if hud.treat_all else "사기")


func _buy() -> void:
	if sel < 0 or sel >= items.size():
		return
	Sfx.play("click")
	hud.act.emit(str(items[sel].act))


# --- the top of the sheet ------------------------------------------------------------------------------

class Head extends Control:
	var kind := ""
	var col := Color.RED
	var title := ""
	var coins := 0

	func _ready() -> void:
		resized.connect(queue_redraw)

	func _say(x: float, y: float, t: String, f: Font, px: int, c: Color, right := false) -> void:
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(f, Vector2(x - (w if right else 0.0), y + (f.get_ascent(px) - f.get_descent(px)) * 0.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

	func _draw() -> void:
		var top := StyleBoxFlat.new()
		top.bg_color = col
		top.corner_radius_top_left = 12
		top.corner_radius_top_right = 12
		var band := 84.0 if kind != "awning" else 78.0
		draw_style_box(top, Rect2(0, 0, size.x, band))
		match kind:
			"awning":  # the edge of the stall's awning: scallops, red and white in turn
				var n := int(size.x / 44.0)
				var w := size.x / n
				for k in n:
					var c := col if k % 2 == 0 else Color("#f3ded7")
					var pts := PackedVector2Array([Vector2(k * w, band), Vector2((k + 1) * w, band)])
					for a in 13:
						pts.append(Vector2((k + 0.5) * w + cos(a * PI / 12.0) * w * 0.5, band + 6.0 + sin(a * PI / 12.0) * 16.0))
					draw_colored_polygon(pts, c)
				_say(34, band * 0.5 + 1.0, title, Mk.font_paint, 44, Color.WHITE)
			"machine":  # a coin slot beside the name, as on the machine's own panel
				_say(34, band * 0.5, title, Mk.font_sign, 38, Color.WHITE)
			"rail":
				draw_rect(Rect2(0, band - 7, size.x, 7), Color("#f2c53a"))
				_say(34, band * 0.5 - 3.0, title, Mk.font_sign, 38, Color.WHITE)
		_say(size.x - 134, 41.0, "내 코인 %d개" % coins, Mk.font_b, 22, Color.WHITE, true)
