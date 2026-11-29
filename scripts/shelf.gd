class_name Shelf
extends Node3D
## Wall shelf beside the machine. Won plushes sit here; missing ones are dark shapes.

const W := 1.5
const ROWS := [0.95, 1.40]

var slots: Node3D
var stats: Label3D


func build() -> void:
	var wood := Mk.mat(Color("#9b6b43"), 0.7)
	var wood_d := Mk.mat(Color("#6c4a2d"), 0.75)
	Mk.box(self, Vector3(W + 0.06, 1.06, 0.02), Vector3(0, 1.40, 0.01), Mk.mat(Color("#d9cdb9"), 0.92))
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.03, 1.08, 0.27), Vector3(sx * (W / 2.0 + 0.015), 1.40, 0.135), wood_d)
	for y in ROWS:
		Mk.box(self, Vector3(W, 0.025, 0.26), Vector3(0, y, 0.13), wood)
		Mk.box(self, Vector3(W, 0.03, 0.006), Vector3(0, y - 0.014, 0.262), wood_d)
	Mk.box(self, Vector3(W + 0.06, 0.03, 0.27), Vector3(0, 1.945, 0.135), wood_d)
	var plaque := Mk.box(self, Vector3(0.5, 0.11, 0.012), Vector3(0, 1.84, 0.028), Mk.mat(Color("#fbfaf6"), 0.95))
	plaque.rotation_degrees = Vector3(0, 0, 1.5)
	var t := Mk.label(self, "내가 뽑은 인형", Vector3(0, 1.855, 0.035), 120, Color("#2b2723"), Mk.font_pen, 0.0006)
	t.shaded = true
	t.rotation_degrees = Vector3(0, 0, 1.5)
	stats = Mk.label(self, "", Vector3(0, 1.808, 0.035), 40, Color("#5a534a"), Mk.font_b, 0.0005)
	stats.shaded = true
	stats.rotation_degrees = Vector3(0, 0, 1.5)
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.06, 0.02, 0.001), Vector3(sx * 0.24, 1.895, 0.035), Mk.glass(Color(0.95, 0.92, 0.8, 0.75)), Vector3(0, 0, sx * -25))
	slots = Node3D.new()
	add_child(slots)


func refresh() -> void:
	for c in slots.get_children():
		slots.remove_child(c)
		c.queue_free()
	var owned: Dictionary = Save.data.owned
	var shade := Mk.mat(Color("#4a4540"), 0.95)
	var total := 0
	for i in Plush.TYPES.size():
		var tp: Dictionary = Plush.TYPES[i]
		var n := int(owned.get(tp.id, 0))
		total += n
		var row := int(i / 5.0)
		var col := i % 5
		var x := -W / 2.0 + 0.15 + col * 0.3
		var y: float = ROWS[row] + 0.0125
		var v := Plush.visual(tp)
		slots.add_child(v)
		v.position = Vector3(x, y - Plush.bottom(tp) + 0.001, 0.12)
		v.rotation_degrees = Vector3(0, -12.0 + col * 6.0 + (35.0 if tp.id == "whale" else 0.0), 0)
		if n <= 0:
			v.material_override = shade
		var card := Mk.box(slots, Vector3(0.24, 0.05, 0.003), Vector3(x, y - 0.048, 0.267), Mk.mat(Color("#fbfaf6"), 0.95))
		card.rotation_degrees = Vector3(0, 0, (col - 2) * 0.6)
		var nm: String = tp.name if n > 0 else "???"
		var line2: String = ("%d개" % n) if n > 0 else ("드문 인형" if Plush.rare(tp) else "아직 없어요")
		var l := Mk.label(slots, nm + "\n" + line2, Vector3(x, y - 0.048, 0.2695), 34, Color("#2b2723"), Mk.font_b, 0.0005)
		l.shaded = true
		l.line_spacing = -2
	stats.text = "모은 종류 %d / %d   ·   뽑은 인형 %d개   ·   해 본 횟수 %d번" % [Save.kinds(), Plush.TYPES.size(), total, int(Save.data.plays)]
