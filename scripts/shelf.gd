class_name Shelf
extends Node3D
## Wall shelf beside the machines. Won plushes sit here; missing ones are dark shapes.
## Bottom row: 바다 친구들 (4번 기계), rows 2–3: 골목 친구들 (1번 기계), top row: 계란이 (2번 기계).

const W := 1.5
const ROWS := [0.52, 0.95, 1.38, 1.81]
const BASE := 0.43
const TOP := 2.27

var slots: Node3D
var stats: Label3D
## [type, world position] for each plush, in shelf order (for the cursor and the close-up).
var items: Array = []
## 도감 완성 트로피, in the top row beside 계란이 once every plush is collected.
var trophy: Node3D


func build() -> void:
	var wood := Mk.mat(Color("#9b6b43"), 0.7)
	var wood_d := Mk.mat(Color("#6c4a2d"), 0.75)
	var h := TOP - BASE
	Mk.box(self, Vector3(W + 0.04, h, 0.02), Vector3(0, BASE + h / 2.0, 0.01), Mk.mat(Color("#d9cdb9"), 0.92))
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.03, h + 0.02, 0.27), Vector3(sx * (W / 2.0 + 0.015), BASE + h / 2.0, 0.135), wood_d)
	for y in ROWS:
		Mk.box(self, Vector3(W, 0.025, 0.26), Vector3(0, y, 0.13), wood)
		Mk.box(self, Vector3(W, 0.03, 0.006), Vector3(0, y - 0.014, 0.262), wood_d)
	Mk.box(self, Vector3(W + 0.07, 0.03, 0.28), Vector3(0, TOP + 0.015, 0.14), wood_d)
	var plaque := Mk.box(self, Vector3(0.5, 0.11, 0.012), Vector3(0, TOP + 0.165, 0.028), Mk.mat(Color("#fbfaf6"), 0.95))
	plaque.rotation_degrees = Vector3(0, 0, 1.5)
	var t := Mk.label(self, "내가 뽑은 인형", Vector3(0, TOP + 0.183, 0.035), 120, Color("#2b2723"), Mk.font_pen, 0.0006)
	t.shaded = true
	t.rotation_degrees = Vector3(0, 0, 1.5)
	stats = Mk.label(self, "", Vector3(0, TOP + 0.133, 0.035), 40, Color("#5a534a"), Mk.font_b, 0.0005)
	stats.shaded = true
	stats.rotation_degrees = Vector3(0, 0, 1.5)
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.06, 0.02, 0.001), Vector3(sx * 0.24, TOP + 0.218, 0.035), Mk.glass(Color(0.95, 0.92, 0.8, 0.75)), Vector3(0, 0, sx * -25))
	slots = Node3D.new()
	add_child(slots)
	# 1.22: 맨 윗칸 오른쪽, 눈높이에 (전에는 선반 지붕 위 2.3 m라 컵 끝만 보이고 화장실 표지판에 붙어 있었다).
	# 그 칸에는 계란이 하나뿐이라 가운데가 비어 있지 않다
	trophy = Node3D.new()
	trophy.position = Vector3(0.5, ROWS[3] + 0.0125, 0.12)
	trophy.rotation_degrees.y = -14.0
	trophy.scale = Vector3.ONE * 1.35
	add_child(trophy)
	var gold := Mk.mat(Color("#e2b84a"), 0.22, 0.95)
	Mk.box(trophy, Vector3(0.1, 0.03, 0.08), Vector3(0, 0.015, 0), Mk.mat(Color("#3a2c1e"), 0.5))
	Mk.cyl(trophy, 0.012, 0.06, Vector3(0, 0.06, 0), gold)
	Mk.cyl(trophy, 0.045, 0.07, Vector3(0, 0.125, 0), gold, Vector3.ZERO, 0.022, 24)
	for sx in [-1.0, 1.0]:
		var hd := TorusMesh.new()
		hd.inner_radius = 0.014
		hd.outer_radius = 0.02
		Mk.part(trophy, hd, Vector3(sx * 0.047, 0.13, 0), gold, Vector3(90, 0, 0))
	var tl := Mk.label(trophy, "도감 완성", Vector3(0, 0.015, 0.041), 36, Color("#e2b84a"), Mk.dot_b, 0.0005)
	tl.shaded = true


func refresh() -> void:
	for c in slots.get_children():
		slots.remove_child(c)
		c.queue_free()
	var owned: Dictionary = Save.data.owned
	var total := 0
	items.clear()
	var land := Plush.in_set("land")
	var egg := Plush.in_set("egg")
	var sea := Plush.in_set("sea")
	var places: Array = []
	for i in land.size():
		places.append([land[i], int(i / 5.0) + 1, i % 5, 5])
	for i in egg.size():
		places.append([egg[i], 3, i, egg.size()])
	for i in sea.size():
		places.append([sea[i], 0, i, sea.size()])
	for p in places:
		var tp: Dictionary = p[0]
		var row: int = p[1]
		var col: int = p[2]
		var per: int = p[3]
		var step := W / per
		var n := int(owned.get(tp.id, 0))
		total += n
		var x := -W / 2.0 + step / 2.0 + col * step
		var y: float = ROWS[row] + 0.0125
		var v := Plush.visual(tp)
		slots.add_child(v)
		v.position = Vector3(x, y - Plush.bottom(tp) + 0.001, 0.12)
		var turn := 35.0 if tp.id == "whale" else 0.0
		v.rotation_degrees = Vector3(0, -12.0 + col * 6.0 + turn, 0)
		if tp.id == "egg":
			# flat: stand it up on a little easel so its face looks at you
			v.rotation_degrees = Vector3(62, 0, 0)
			v.scale = Vector3.ONE * 1.3
			v.position = Vector3(x, y + 0.085, 0.11)
			Mk.box(slots, Vector3(0.012, 0.11, 0.012), Vector3(x, y + 0.055, 0.06), Mk.mat(Color("#6c4a2d"), 0.75), Vector3(-25, 0, 0))
		else:
			# big plushes shrink to their slot, so neighbours and the shelf above don't cut into them
			_fit(v, Vector3(x, y, 0.13), Vector3(step - 0.035, 0.33, 0.2))
		if n <= 0:
			Plush.silhouette(v)
		items.append([tp, to_global(Vector3(x, y + 0.065, 0.12))])
		var card := Mk.box(slots, Vector3(minf(0.24, step - 0.03), 0.05, 0.003), Vector3(x, y - 0.048, 0.267), Mk.mat(Color("#fbfaf6"), 0.95))
		card.rotation_degrees = Vector3(0, 0, (col - 2) * 0.6)
		var nm: String = tp.name if n > 0 else "???"
		var line2: String = ("%d개" % n) if n > 0 else ("드문 인형" if Plush.rare(tp) else "아직 없어요")
		var l := Mk.label(slots, nm + "\n" + line2, Vector3(x, y - 0.048, 0.2695), 34, Color("#2b2723"), Mk.font_b, 0.0005)
		l.shaded = true
		l.line_spacing = -2
	trophy.visible = bool(Save.data.get("complete", false))
	_set_tag("land", ROWS[2] + 0.385, Save.data.done.has("land"))
	_set_tag("egg", ROWS[3] + 0.385, Save.data.done.has("egg"))
	_set_tag("sea", ROWS[0] + 0.385, Save.data.done.has("sea"))
	stats.text = "모은 종류 %d / %d   ·   뽑은 인형 %d개   ·   해 본 횟수 %d번" % [Save.kinds("land") + Save.kinds("egg") + Save.kinds("sea"), land.size() + egg.size() + sea.size(), total, int(Save.data.plays)]


## Shrinks a plush that is too big for its slot (never grows it) and stands it on the shelf at p.
func _fit(v: MeshInstance3D, p: Vector3, room: Vector3) -> void:
	var tb := Transform3D(v.basis.orthonormalized(), Vector3.ZERO) * v.get_aabb()
	var k := minf(1.0, minf(room.x / maxf(tb.size.x, 0.001), minf(room.y / maxf(tb.size.y, 0.001), room.z / maxf(tb.size.z, 0.001))))
	v.scale = Vector3.ONE * k
	var c := tb.get_center()
	v.position = p + Vector3(-c.x * k, -tb.position.y * k + 0.001, -c.z * k)


## A paper tag on the left post naming the row's set; a red stamp when it is complete.
func _set_tag(s: String, y: float, done: bool) -> void:
	var x := -W / 2.0 + 0.11
	var tag := Mk.box(slots, Vector3(0.2, 0.05, 0.002), Vector3(x, y, 0.022), Mk.mat(Color("#fbfaf6"), 0.95))
	tag.rotation_degrees = Vector3(0, 0, -2)
	var l := Mk.label(slots, Plush.SETS[s], Vector3(x, y + 0.002, 0.0245), 64, Color("#2b2723"), Mk.font_pen, 0.0005)
	l.shaded = true
	l.rotation_degrees = Vector3(0, 0, -2)
	if done:
		var st := Mk.label(slots, "다 모았어요", Vector3(x + 0.16, y + 0.004, 0.026), 40, Color("#c8323d"), Mk.dot_b, 0.0005)
		st.shaded = true
		st.rotation_degrees = Vector3(0, 0, 8)
