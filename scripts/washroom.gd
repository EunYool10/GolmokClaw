class_name Washroom
extends RefCounted
## 1.14.4: the right-hand corner of 골목 세탁소, piece by piece after real ones: the detergent machine, the
## coin changer on the wall, the how-to board, the folding table with slotted laundry baskets, a moulded
## plastic stool. Everything stands clear of its neighbours.


## A plastic laundry basket, its floor at `at`: a solid foot and rim, upright slats between them with gaps
## you can see the washing through, the sides leaning out, a handle moulded into each short side.
## a, b: half sizes at the rim (x, z); h: its height.
static func basket(p: Node3D, at: Vector3, a: float, b: float, h: float, col: Color) -> void:
	var m := Mk.mat(col, 0.5)
	var lean := 0.82
	var lv := func(y: float) -> float: return lerpf(lean, 1.0, y / h)
	var ring := func(y: float, inset: float) -> PackedVector3Array:
		var k: float = lv.call(y)
		return Loft.rr(a * k - inset, b * k - inset, 0.06 * k, y)
	var foot := h * 0.2
	var rim := h * 0.82
	var t := 0.004
	var c := (ring.call(0.0, 0.0) as PackedVector3Array).size()
	# the foot: outside, over its edge, inside, the floor
	Mk.part(p, Loft.skin([ring.call(0.0, 0.004), ring.call(0.006, 0.0), ring.call(foot, 0.0), ring.call(foot, t), ring.call(0.006, t), Loft.pt(Vector3(0, 0.006, 0), c)], [2, 3, 4]), at, m)
	# the rim: a band with a rolled lip
	Mk.part(p, Loft.skin([ring.call(rim, t), ring.call(rim, 0.0), ring.call(h - 0.008, 0.0), ring.call(h - 0.008, -0.01), ring.call(h, -0.012), ring.call(h + 0.005, -0.006), ring.call(h + 0.003, t), ring.call(rim, t)], [1, 2, 3, 6]), at, m)
	# the slats
	var lo := Loft.along(ring.call(foot - 0.004, t / 2.0), 38)
	var hi := Loft.along(ring.call(rim + 0.004, t / 2.0), 38)
	for i in lo.size():
		var q0: Vector3 = lo[i][0]
		var q1: Vector3 = hi[i][0]
		var d := q1 - q0
		var along: Vector3 = lo[i][1]
		var out := along.cross(d).normalized()
		var s := MeshInstance3D.new()
		s.mesh = Mk.bevel_box(Vector3(0.019, d.length(), t), 0.0012)
		s.material_override = m
		s.transform = Transform3D(Basis(along, d.normalized(), out).orthonormalized(), at + (q0 + q1) / 2.0)
		p.add_child(s)
	# the handles: a loop standing on each short side of the rim
	for sg in [-1.0, 1.0]:
		var z: float = sg * (b + 0.004)
		Mk.tube(p, [at + Vector3(-0.07, h - 0.01, z), at + Vector3(-0.065, h + 0.022, z + sg * 0.006), at + Vector3(-0.045, h + 0.034, z + sg * 0.008), at + Vector3(0.045, h + 0.034, z + sg * 0.008), at + Vector3(0.065, h + 0.022, z + sg * 0.006), at + Vector3(0.07, h - 0.01, z)], 0.0075, m)


## A moulded plastic stool: a round seat with a dished top and a finger hole, an apron, four splayed legs
## with a rib down each, a brace ring between them.
static func stool(p: Node3D, at: Vector3, col: Color) -> void:
	var m := Mk.mat(col, 0.45)
	var hs := 0.45
	Mk.part(p, Goods.lathe([Vector2(0.142, hs - 0.07), Vector2(0.148, hs - 0.07), Vector2(0.15, hs - 0.064), Vector2(0.153, hs - 0.012), Vector2(0.149, hs - 0.002), Vector2(0.14, hs),
		Vector2(0.118, hs - 0.003), Vector2(0.1, hs - 0.007), Vector2(0.02, hs - 0.008), Vector2(0.02, hs - 0.008), Vector2(0.017, hs - 0.012), Vector2(0.017, hs - 0.02)], 36), at, m)
	Mk.cyl(p, 0.0175, 0.002, at + Vector3(0, hs - 0.02, 0), Mk.mat(col.darkened(0.7), 0.9), Vector3.ZERO, -1.0, 16)
	Mk.cyl(p, 0.142, 0.004, at + Vector3(0, hs - 0.066, 0), Mk.mat(col.darkened(0.25), 0.7), Vector3.ZERO, -1.0, 28)
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		var dir := Vector3(cos(a), 0, sin(a))
		var top := dir * 0.118 + Vector3(0, hs - 0.05, 0)
		var foot := dir * 0.168 + Vector3(0, 0.006, 0)
		var side := Vector3(-sin(a), 0, cos(a))
		var up := (top - foot).normalized()
		var out := side.cross(up).normalized()
		if out.dot(dir) < 0.0:
			out = -out
		for pc in [[Vector3(0.056, (top - foot).length(), 0.012), 0.0], [Vector3(0.012, (top - foot).length() - 0.02, 0.026), -0.016]]:
			var s := MeshInstance3D.new()
			s.mesh = Mk.bevel_box(pc[0], 0.003)
			s.material_override = m
			s.transform = Transform3D(Basis(up.cross(out).normalized(), up, out), at + (top + foot) / 2.0 + out * float(pc[1]))
			p.add_child(s)
		Mk.cyl(p, 0.03, 0.012, at + dir * 0.168 + Vector3(0, 0.006, 0), Mk.mat(Color("#3a3d42"), 0.8), Vector3.ZERO, 0.033, 14)
	var br: Array = []
	for k in 28:
		br.append(at + Vector3(cos(TAU * k / 28.0) * 0.139, 0.2, sin(TAU * k / 28.0) * 0.139))
	Mk.tube(p, br, 0.008, m, true)


## Detergent and the rest, as they stand behind the machine's window; base centre at `at`, front +z.
static func item(p: Node3D, kind: String, at: Vector3, col: Color) -> void:
	var m := Mk.mat(col, 0.35)
	var wh := Mk.mat(Color("#f7f7f4"), 0.45)
	var lab := Mk.mat(col.lerp(Color.WHITE, 0.82), 0.6)
	match kind:
		"jug":
			Mk.soft(p, Vector3(0.068, 0.095, 0.04), at + Vector3(0, 0.0475, 0), m, 0.014)
			Mk.part(p, Goods.lathe([Vector2(0.018, 0), Vector2(0.014, 0.014), Vector2(0, 0.014)], 14), at + Vector3(0.012, 0.092, 0), m)
			Mk.part(p, Goods.lathe([Vector2(0.0165, 0), Vector2(0.0165, 0.022), Vector2(0.0165, 0.022), Vector2(0.014, 0.025), Vector2(0, 0.025)], 14), at + Vector3(0.012, 0.102, 0), wh)
			Mk.tube(p, [at + Vector3(-0.004, 0.092, 0), at + Vector3(-0.016, 0.112, 0), at + Vector3(-0.03, 0.106, 0), at + Vector3(-0.031, 0.08, 0)], 0.006, m)
			Mk.box(p, Vector3(0.046, 0.05, 0.001), at + Vector3(0, 0.044, 0.0204), lab)
			drop_mark(p, at + Vector3(0, 0.046, 0.0212), 0.013, col)
		"pouch":
			Mk.part(p, Goods.bag_mesh(0.07, 0.115, 0.04), at + Vector3(0, 0.0575, 0), m)
			Mk.part(p, Goods.bag_patch(0.07, 0.115, 0.04), at + Vector3(0, 0.0575, 0), lab)
			drop_mark(p, at + Vector3(0, 0.054, 0.0225), 0.012, col)
		"tub":
			Mk.part(p, Goods.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.033, 0.004), Vector2(0.033, 0.062), Vector2(0.03, 0.066), Vector2(0, 0.066)], 22), at, wh)
			Mk.part(p, Goods.lathe([Vector2(0.0345, 0.062), Vector2(0.0345, 0.078), Vector2(0.032, 0.081), Vector2(0, 0.081)], 22), at, m)
			Mk.part(p, Goods.lathe([Vector2(0.0335, 0.014), Vector2(0.0335, 0.05)], 22), at, m)
			drop_mark(p, at + Vector3(0, 0.032, 0.0342), 0.011, Color.WHITE)
		_:
			Mk.box(p, Vector3(0.07, 0.1, 0.036), at + Vector3(0, 0.05, 0), m)
			Mk.box(p, Vector3(0.07, 0.042, 0.001), at + Vector3(0, 0.05, 0.0184), wh)
			for k in 3:
				Mk.cyl(p, 0.008, 0.001, at + Vector3(-0.02 + k * 0.02, 0.05, 0.0192), m, Vector3(90, 0, 0), -1.0, 12)


## A drop of water as a flat mark, r big, facing +z.
static func drop_mark(p: Node3D, at: Vector3, r: float, col: Color) -> void:
	var q := PackedVector2Array([Vector2(0, r * 1.7)])
	for k in 15:
		var a := deg_to_rad(150.0 + k * 240.0 / 14.0)
		q.append(Vector2(cos(a), sin(a)) * r)
	Mk.part(p, Goods.extrude(q, 0.0008), at, Mk.mat(col, 0.5))


## The detergent machine, its back on the wall, feet at p's origin, front +z (0.56 x 1.74 x 0.46): a white
## cabinet with a blue door, a window cut into it with three lit shelves behind, prices, a keypad with a
## coin slot beside the window, a flap below, the lit name set flush over the window.
static func detergent(p: Node3D) -> void:
	var w := 0.56
	var h := 1.74
	var d := 0.46
	var wh := Mk.mat(Color("#eef0f0"), 0.4)
	var blue := Mk.mat(Color("#2463bd"), 0.4)
	var dark := Mk.mat(Color("#1b1d21"), 0.4, 0.2)
	var steel := Mk.mat(Color("#b9bec4"), 0.3, 0.7)
	# the cabinet: back, sides, top, the foot set back
	Mk.box(p, Vector3(w, h - 0.08, 0.02), Vector3(0, 0.08 + (h - 0.08) / 2.0, 0.01), wh)
	for s in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.02, h - 0.08, d - 0.03), Vector3(s * (w / 2.0 - 0.01), 0.08 + (h - 0.08) / 2.0, (d - 0.03) / 2.0), wh)
	Mk.box(p, Vector3(w, 0.02, d - 0.03), Vector3(0, h - 0.01, (d - 0.03) / 2.0), wh)
	Mk.box(p, Vector3(w - 0.06, 0.08, d - 0.08), Vector3(0, 0.04, d / 2.0 - 0.02), dark)
	# the door: a front with its openings cut out, its edge, the reveals behind the window and the flap
	var win := Rect2(0.045, 0.66, 0.345, 0.76)
	var tray := Rect2(0.075, 0.24, 0.285, 0.15)
	Mk.part(p, Vendor.face(w, h - 0.08, [Rect2(win.position - Vector2(0, 0.08), win.size), Rect2(tray.position - Vector2(0, 0.08), tray.size)]), Vector3(-w / 2.0, 0.08, d), blue)
	for s in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.006, h - 0.08, 0.03), Vector3(s * (w / 2.0 - 0.003), 0.08 + (h - 0.08) / 2.0, d - 0.0155), blue)
		Mk.box(p, Vector3(w, 0.006, 0.03), Vector3(0, (0.083 if s < 0.0 else h - 0.003), d - 0.0155), blue)
	for r: Rect2 in [win, tray]:
		var c := r.get_center() - Vector2(w / 2.0, 0)
		for s in [-1.0, 1.0]:
			Mk.box(p, Vector3(0.008, r.size.y, 0.05), Vector3(c.x + s * (r.size.x / 2.0 + 0.0035), c.y, d - 0.0255), steel if r == win else dark)
			Mk.box(p, Vector3(r.size.x + 0.014, 0.008, 0.05), Vector3(c.x, c.y + s * (r.size.y / 2.0 + 0.0035), d - 0.0255), steel if r == win else dark)
	# behind the window
	var wc := win.get_center() - Vector2(w / 2.0, 0)
	Mk.box(p, Vector3(win.size.x + 0.03, win.size.y + 0.03, 0.01), Vector3(wc.x, wc.y, 0.24), Mk.glow(Color("#f3f7ff"), 0.7))
	for s in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.01, win.size.y + 0.03, 0.19), Vector3(wc.x + s * (win.size.x / 2.0 + 0.012), wc.y, 0.335), wh)
	Mk.box(p, Vector3(win.size.x, 0.012, 0.02), Vector3(wc.x, win.end.y - 0.012, d - 0.05), Mk.glow(Color("#ffffff"), 2.2))
	var cols := [Color("#2f7fd0"), Color("#3fa56a"), Color("#e58aa6"), Color("#f0a52e")]
	for r in 3:
		var y := win.position.y + 0.012 + r * 0.245
		Mk.box(p, Vector3(win.size.x + 0.01, 0.012, 0.17), Vector3(wc.x, y, 0.335), steel)
		Mk.box(p, Vector3(win.size.x + 0.005, 0.034, 0.004), Vector3(wc.x, y - 0.004, 0.4225), Mk.mat(Color("#fbfaf4"), 0.6))
		for c in 4:
			var x := wc.x - 0.129 + c * 0.086
			var col: Color = cols[(c + r * 3) % 4]
			for b in 2:
				item(p, ["box", "pouch", "jug"][r] if not (r == 0 and c > 1) else "tub", Vector3(x, y + 0.006, 0.392 - b * 0.075), col)
			Loft.text(p, "%d%d" % [3 - r, c + 1], Vector3(x - 0.02, y - 0.004, 0.4248), 0.02, 0.026, Color("#1d1f23"), Mk.font_b)
			Mk.box(p, Vector3(0.032, 0.016, 0.001), Vector3(x + 0.015, y - 0.004, 0.425), Mk.mat(Color("#c8323d"), 0.6))
	Mk.box(p, Vector3(win.size.x, win.size.y, 0.004), Vector3(wc.x, wc.y, d - 0.012), Mk.glass(Color(0.85, 0.92, 1.0, 0.09)))
	# the keypad column: screen, keys, coin slot, return
	var kx := w / 2.0 - 0.085
	Mk.box(p, Vector3(0.1, 0.62, 0.008), Vector3(kx, 1.08, d + 0.004), dark)
	Mk.box(p, Vector3(0.08, 0.045, 0.002), Vector3(kx, 1.345, d + 0.009), Mk.mat(Color("#0e2a1c"), 0.3))
	Loft.text(p, "번호를 눌러요", Vector3(kx, 1.345, d + 0.0105), 0.07, 0.03, Color("#7fe6a8"), Mk.font_b, 0.0, false)
	for k in 12:
		var kp := Vector3(kx - 0.026 + (k % 3) * 0.026, 1.285 - (k / 3) * 0.027, d + 0.0105)
		Mk.box(p, Vector3(0.021, 0.021, 0.005), kp, Mk.mat(Color("#d9dcdf") if k < 9 or k == 10 else (Color("#c8323d") if k == 9 else Color("#3fa56a")), 0.5))
		if k < 9 or k == 10:
			Loft.text(p, str((k + 1) % 11), kp + Vector3(0, 0, 0.0032), 0.012, 0.016, Color("#1d1f23"), Mk.font_b)
	Mk.box(p, Vector3(0.05, 0.05, 0.006), Vector3(kx, 1.135, d + 0.0105), steel)
	Mk.box(p, Vector3(0.005, 0.03, 0.002), Vector3(kx, 1.135, d + 0.0142), dark)
	Loft.text(p, "동전", Vector3(kx, 1.092, d + 0.0095), 0.04, 0.022, Color("#f1efe6"), Mk.font_b)
	Mk.box(p, Vector3(0.07, 0.012, 0.004), Vector3(kx, 1.05, d + 0.0095), Mk.glow(Color("#4ade80"), 1.0))
	Mk.part(p, Loft.skin([Loft.rr(0.034, 0.026, 0.01, 0.0), Loft.rr(0.034, 0.026, 0.01, 0.012), Loft.rr(0.027, 0.019, 0.007, 0.012), Loft.rr(0.024, 0.016, 0.006, 0.002), Loft.pt(Vector3(0, 0.002, 0), 24)], [1, 2, 3]), Vector3(kx, 0.83, d + 0.004), steel, Vector3(90, 0, 0))
	# the flap: dark, hinged at the top, with its word
	Mk.box(p, Vector3(tray.size.x - 0.006, tray.size.y - 0.006, 0.008), Vector3(tray.get_center().x - w / 2.0, tray.get_center().y, d - 0.03), Mk.mat(Color("#2b2e33"), 0.35, 0.3), Vector3(-5, 0, 0))
	Mk.box(p, Vector3(0.12, 0.014, 0.012), Vector3(tray.get_center().x - w / 2.0, tray.position.y + 0.022, d - 0.02), steel)
	Loft.text(p, "나오는 곳", Vector3(tray.get_center().x - w / 2.0, tray.get_center().y + 0.018, d - 0.0245), 0.11, 0.035, Color("#e9ecef"), Mk.font_b)
	# the name, lit, flush with the door
	Mk.box(p, Vector3(0.47, 0.17, 0.006), Vector3(0, 1.58, d + 0.002), Mk.mat(Color("#dfe3e6"), 0.4, 0.3))
	Mk.box(p, Vector3(0.454, 0.154, 0.002), Vector3(0, 1.58, d + 0.0058), Mk.glow(Color("#fbfdff"), 0.75))
	drop_mark(p, Vector3(-0.185, 1.568, d + 0.0075), 0.026, Color("#2f7fd0"))
	Loft.text(p, "세제 · 유연제", Vector3(0.03, 1.6, d + 0.0075), 0.34, 0.075, Color("#1f5fb8"), Mk.font_sign, 0.0, false)
	Loft.text(p, "한 번 쓸 만큼씩", Vector3(0.03, 1.535, d + 0.0075), 0.22, 0.036, Color("#5b6168"), Mk.font_b, 0.0, false)


## The coin changer hung on the wall: its back at p's origin, the middle of the box, front +z.
static func changer(p: Node3D) -> void:
	var w := 0.38
	var h := 0.62
	var d := 0.15
	var body := Mk.mat(Color("#dfe2e4"), 0.4, 0.25)
	var dark := Mk.mat(Color("#1b1d21"), 0.4, 0.2)
	var steel := Mk.mat(Color("#b9bec4"), 0.3, 0.7)
	Mk.soft(p, Vector3(w, h, d), Vector3(0, 0, d / 2.0), body, 0.014)
	Mk.box(p, Vector3(w - 0.03, h - 0.03, 0.005), Vector3(0, 0, d + 0.0015), Mk.mat(Color("#eceeef"), 0.35, 0.2))
	# blue name strip, the screen, the note slot in a green-lit mouth, coin cup, the lock
	Mk.box(p, Vector3(w - 0.03, 0.12, 0.003), Vector3(0, h / 2.0 - 0.076, d + 0.005), Mk.mat(Color("#2463bd"), 0.4))
	Loft.text(p, "동전 교환기", Vector3(0, h / 2.0 - 0.076, d + 0.0072), 0.27, 0.085, Color.WHITE, Mk.font_sign)
	Mk.box(p, Vector3(0.22, 0.085, 0.005), Vector3(-0.05, 0.11, d + 0.006), dark)
	Mk.box(p, Vector3(0.2, 0.067, 0.002), Vector3(-0.05, 0.11, d + 0.0095), Mk.glow(Color("#9fd8ff"), 0.5))
	Loft.text(p, "지폐를 넣어 주세요", Vector3(-0.05, 0.11, d + 0.0112), 0.18, 0.035, Color("#0c2a3a"), Mk.font_b, 0.0, false)
	Mk.soft(p, Vector3(0.18, 0.06, 0.024), Vector3(-0.05, 0.015, d + 0.01), dark, 0.01)
	Mk.box(p, Vector3(0.13, 0.008, 0.004), Vector3(-0.05, 0.015, d + 0.0215), Mk.mat(Color("#050506"), 0.9))
	Mk.box(p, Vector3(0.15, 0.003, 0.003), Vector3(-0.05, 0.029, d + 0.0215), Mk.glow(Color("#4ade80"), 1.6))
	for k in 3:
		Mk.box(p, Vector3(0.012, 0.01, 0.002), Vector3(-0.07 + k * 0.02, -0.032, d + 0.005), Mk.glow(Color("#4ade80"), 0.8), Vector3(0, 0, 45))
	Mk.cyl(p, 0.012, 0.008, Vector3(0.13, 0.11, d + 0.007), steel, Vector3(90, 0, 0), -1.0, 18)
	Mk.box(p, Vector3(0.003, 0.012, 0.002), Vector3(0.13, 0.11, d + 0.0115), dark)
	# the cup the coins drop into: a steel bowl set in the face
	Mk.part(p, Loft.skin([Loft.rr(0.085, 0.05, 0.02, 0.0), Loft.rr(0.085, 0.05, 0.02, 0.014), Loft.rr(0.076, 0.041, 0.016, 0.014), Loft.rr(0.062, 0.03, 0.02, 0.002), Loft.pt(Vector3(0, 0.001, 0), 24)], [1, 2]), Vector3(0, -0.155, d + 0.004), steel, Vector3(90, 0, 0))
	for k in 3:
		Mk.cyl(p, 0.012, 0.003, Vector3(-0.024 + k * 0.021, -0.175, d + 0.0085 + k * 0.0012), Mk.mat(Color("#cfd2d6"), 0.25, 0.8), Vector3(84, 0, k * 14.0), -1.0, 18)
	Loft.text(p, "동전 나오는 곳", Vector3(0, -0.25, d + 0.0046), 0.15, 0.03, Color("#3a3d42"), Mk.font_b)


const STEP := ["빨래를 넣고", "문을 닫고", "동전을 넣고", "시작 버튼"]


## The how-to board: a white panel on four steel stand-offs, a blue head, four numbered steps with a
## picture each, the times along the bottom. Middle of its back at p's origin, front +z.
static func board(p: Node3D, w: float, h: float) -> void:
	var steel := Mk.mat(Color("#b9bec4"), 0.3, 0.7)
	var blue := Mk.mat(Color("#2463bd"), 0.45)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			Mk.cyl(p, 0.009, 0.022, Vector3(sx * (w / 2.0 - 0.025), sy * (h / 2.0 - 0.025), 0.011), steel, Vector3(90, 0, 0), -1.0, 14)
			Mk.cyl(p, 0.012, 0.005, Vector3(sx * (w / 2.0 - 0.025), sy * (h / 2.0 - 0.025), 0.0245), steel, Vector3(90, 0, 0), -1.0, 16)
	Mk.box(p, Vector3(w, h, 0.005), Vector3(0, 0, 0.0185), Mk.mat(Color("#fcfcfa"), 0.35))
	Mk.box(p, Vector3(w - 0.11, 0.075, 0.002), Vector3(0, h / 2.0 - 0.055, 0.0215), blue)
	Loft.text(p, "이렇게 쓰세요", Vector3(0, h / 2.0 - 0.055, 0.023), 0.3, 0.058, Color.WHITE, Mk.font_sign)
	var cw := (w - 0.06) / 4.0
	for k in 4:
		var c := Vector3(-w / 2.0 + 0.03 + (k + 0.5) * cw, 0.015, 0.0215)
		Mk.cyl(p, 0.062, 0.002, c, Mk.mat(Color("#e4edf9"), 0.6), Vector3(90, 0, 0), -1.0, 36)
		Mk.part(p, _quad(0.094), c + Vector3(0, 0, 0.0016), Vendor.svg_mat("wash_step%d" % k, _icon(k), true, 0.6))
		Mk.cyl(p, 0.018, 0.002, c + Vector3(-0.05, 0.05, 0.001), blue, Vector3(90, 0, 0), -1.0, 20)
		Loft.text(p, str(k + 1), c + Vector3(-0.05, 0.05, 0.0025), 0.014, 0.026, Color.WHITE, Mk.font_b)
		Loft.text(p, STEP[k], c + Vector3(0, -0.09, 0.0), cw - 0.035, 0.034, Color("#23262b"), Mk.font_b)
		if k < 3:
			Mk.box(p, Vector3(0.018, 0.0035, 0.001), c + Vector3(cw / 2.0, 0.0045, 0), Mk.mat(Color("#9db4d4"), 0.6), Vector3(0, 0, -38))
			Mk.box(p, Vector3(0.018, 0.0035, 0.001), c + Vector3(cw / 2.0, -0.0055, 0), Mk.mat(Color("#9db4d4"), 0.6), Vector3(0, 0, 38))
	Mk.box(p, Vector3(w - 0.11, 0.002, 0.001), Vector3(0, -h / 2.0 + 0.075, 0.0215), Mk.mat(Color("#c9d3e0"), 0.6))
	Loft.text(p, "세탁 40분 · 건조 30분 · 세제는 자동으로 들어가요", Vector3(0, -h / 2.0 + 0.046, 0.0215), w - 0.16, 0.032, Color("#2463bd"), Mk.font_b)


static func _quad(s: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(s, s)
	return q


## Line drawings for the board: a shirt, a washer's door, a coin, a start button.
static func _icon(k: int) -> String:
	var body := ""
	match k:
		0:
			body = "<path d='M34 22 L18 32 L26 48 L33 44 L33 80 L67 80 L67 44 L74 48 L82 32 L66 22 C62 31 38 31 34 22 Z'/>"
		1:
			body = "<rect x='20' y='16' width='60' height='68' rx='5'/><circle cx='50' cy='56' r='20'/><path d='M34 58 C40 52 46 64 52 58 S62 54 66 58'/><path d='M27 26 H42 M66 26 H72'/>"
		2:
			body = "<circle cx='50' cy='38' r='18'/><path d='M44 38 H56 M50 32 V44'/><path d='M28 72 H72 M40 80 H60'/>"
		3:
			body = "<circle cx='50' cy='50' r='28'/><path d='M43 37 L64 50 L43 63 Z' fill='#2463bd'/>"
	return "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100' viewBox='0 0 100 100'><g fill='none' stroke='#2463bd' stroke-width='5' stroke-linejoin='round' stroke-linecap='round'>" + body + "</g></svg>"


## The whole corner. x1: the right wall's face, z0: the back wall's, y: the floor.
static func corner(n: Node3D, x1: float, z0: float, y: float) -> void:
	var steel := Mk.mat(Color("#c3c8cd"), 0.3, 0.7)
	var dm := Node3D.new()
	dm.position = Vector3(x1 - 0.33, y, z0 + 0.012)
	n.add_child(dm)
	detergent(dm)
	# on the right wall: local +x runs towards the street
	var cc := Node3D.new()
	cc.position = Vector3(x1 - 0.01, y + 1.22, 2.42)
	cc.rotation_degrees.y = -90.0
	n.add_child(cc)
	changer(cc)
	var bd := Node3D.new()
	bd.position = Vector3(x1 - 0.01, y + 1.5, 3.4)
	bd.rotation_degrees.y = -90.0
	n.add_child(bd)
	board(bd, 0.98, 0.42)
	# the table: a laminate top with a rounded edge, a steel frame with a lower shelf, levelling feet
	var tb := Vector3(x1 - 0.3, y, 3.4)
	var tl := 1.3
	Mk.soft(n, Vector3(0.56, 0.035, tl), tb + Vector3(0, 0.842, 0), Mk.mat(Color("#efeae0"), 0.4), 0.012)
	for sx in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.025, 0.045, tl - 0.1), tb + Vector3(sx * 0.235, 0.802, 0), steel)
		for sz in [-1.0, 1.0]:
			Mk.box(n, Vector3(0.03, 0.8, 0.03), tb + Vector3(sx * 0.235, 0.422, sz * (tl / 2.0 - 0.045)), steel)
			Mk.cyl(n, 0.018, 0.02, tb + Vector3(sx * 0.235, 0.012, sz * (tl / 2.0 - 0.045)), Mk.mat(Color("#2a2c30"), 0.7), Vector3.ZERO, 0.022, 14)
	for sz in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.44, 0.045, 0.025), tb + Vector3(0, 0.802, sz * (tl / 2.0 - 0.045)), steel)
	Mk.box(n, Vector3(0.45, 0.015, tl - 0.1), tb + Vector3(0, 0.26, 0), steel)
	# on it, from the back: a basket, the folded towels, another basket, all with room between them
	for k in 2:
		var bk := tb + Vector3(0.0, 0.86, [-0.4, 0.4][k])
		basket(n, bk, 0.19, 0.2, 0.23, [Color("#4f86d2"), Color("#eceae3")][k])
		Cloth.heap(n, bk + Vector3(0, 0.012, 0), 0.3, 0.32, 0.22, 2 + k * 3)
	Cloth.towels(n, tb + Vector3(0.02, 0.86, 0.0), ["#e9e4d8", "#8fb0cf", "#f4f2ec", "#c98f86"])
	# under it: a third basket, empty, pushed in
	basket(n, tb + Vector3(0.0, 0.268, 0.32), 0.19, 0.2, 0.23, Color("#4f86d2"))
	# the stool by the window, out of the way of the door
	stool(n, Vector3(-6.14, y, 4.28), Color("#3f7fc8"))
