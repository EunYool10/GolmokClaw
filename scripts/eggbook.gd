class_name EggBook
extends Node3D
## 에그 도감: a wall board like an egg tray. 30 eggs a page, turned with ← →.
## Eggs you have won show their design; the rest are dark shapes with their number.

const COLS := 6
const PER := 30

var page := 0
var slots: Node3D
var info: Label3D
var items: Array = []


func pages() -> int:
	return maxi(1, ceili(Plush.in_set("eggs").size() / float(PER)))


func build() -> void:
	Mk.box(self, Vector3(1.18, 1.02, 0.03), Vector3(0, 1.45, 0.015), Mk.mat(Color("#6c4a2d"), 0.75))
	Mk.box(self, Vector3(1.1, 0.94, 0.02), Vector3(0, 1.45, 0.032), Mk.mat(Color("#d8c9a8"), 0.95))
	var plaque := Mk.box(self, Vector3(0.44, 0.1, 0.012), Vector3(0, 2.02, 0.03), Mk.mat(Color("#fbfaf6"), 0.95))
	plaque.rotation_degrees = Vector3(0, 0, -1.2)
	var t := Mk.label(self, "에그 도감", Vector3(0, 2.025, 0.037), 110, Color("#5b3f9e"), Mk.font_pen, 0.0006)
	t.shaded = true
	t.rotation_degrees = Vector3(0, 0, -1.2)
	info = Mk.label(self, "", Vector3(0, 0.89, 0.04), 40, Color("#f2efe8"), Mk.dot, 0.0006)
	slots = Node3D.new()
	add_child(slots)


func turn(d: int) -> void:
	page = posmod(page + d, pages())
	refresh()


func refresh() -> void:
	for c in slots.get_children():
		slots.remove_child(c)
		c.queue_free()
	var eggs := Plush.in_set("eggs")
	var owned: Dictionary = Save.data.owned
	var shade := Mk.mat(Color("#4a4540"), 0.95)
	var pocket := Mk.mat(Color("#c5b38d"), 0.95)
	items.clear()
	for k in PER:
		var idx := page * PER + k
		if idx >= eggs.size():
			break
		var tp: Dictionary = eggs[idx]
		var x := -0.45 + (k % COLS) * 0.18
		var y := 1.8 - int(k / float(COLS)) * 0.168
		Mk.sph(slots, 0.058, Vector3(x, y - 0.006, 0.042), pocket, Vector3(1, 1.18, 0.18), 20)
		var v := Plush.visual(tp)
		slots.add_child(v)
		v.position = Vector3(x, y, 0.082)
		v.scale = Vector3.ONE * 0.6
		var got := int(owned.get(tp.id, 0)) > 0
		if not got:
			Plush.silhouette(v)
		items.append([tp, to_global(Vector3(x, y, 0.082))])
		var l := Mk.label(slots, "%03d" % int(tp.no), Vector3(x, y - 0.066, 0.06), 30, Color("#3b2f2a") if got else Color("#7d725f"), Mk.dot, 0.0005)
		l.shaded = true
	var n := 0
	for tp in eggs:
		if int(owned.get(tp.id, 0)) > 0:
			n += 1
	info.text = "모은 계란 %d / %d     %d / %d쪽" % [n, eggs.size(), page + 1, pages()]
