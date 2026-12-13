class_name Shopfront
extends RefCounted
## 1.14.4: the front of the empty shop to let: aluminium frames, fixed panes, and a real swing door (its
## own stiles and rails, closer, pull bars on both sides, lock, floor hinge), and the sliding glass lids
## of the ice-cream freezer.


## The front, ow wide, its middle at n's origin on the pavement, facing +z (n is turned to the street).
static func to_let(n: Node3D, ow: float) -> void:
	var alu := Mk.mat(Color("#b1b6bb"), 0.32, 0.6)
	var dk := Mk.mat(Color("#2a2d31"), 0.5, 0.3)
	var gasket := Mk.mat(Color("#17181b"), 0.8)
	var glass := Mk.glass(Color(0.55, 0.62, 0.7, 0.18))
	var hw := ow / 2.0
	var y0 := 0.08
	var yt := 2.3
	var ytr := 1.985
	# the outer frame, the transom bar, the uprights; the door's opening is clear of any bottom rail
	var ms := [-hw, -0.5, 0.5, hw]
	for mx: float in ms:
		Mk.box(n, Vector3(0.06, yt - y0, 0.1), Vector3(clampf(mx, -hw + 0.03, hw - 0.03), (yt + y0) / 2.0, 0.0), alu)
	Mk.box(n, Vector3(ow - 0.12, 0.06, 0.1), Vector3(0, yt - 0.03, 0.0), alu)
	for k in 3:
		var a: float = clampf(ms[k], -hw + 0.03, hw) + 0.03
		var b: float = clampf(ms[k + 1], -hw, hw - 0.03) - 0.03
		var c := (a + b) / 2.0
		var w := b - a
		Mk.box(n, Vector3(w, 0.055, 0.1), Vector3(c, ytr, 0.0), alu)
		Mk.box(n, Vector3(w, yt - 0.06 - ytr - 0.0275, 0.006), Vector3(c, (yt - 0.06 + ytr + 0.0275) / 2.0, 0.0), glass)
		if k < 2:
			# a fixed pane: bottom rail, a low panel, glass in a black gasket
			Mk.box(n, Vector3(w, 0.07, 0.1), Vector3(c, y0 + 0.035, 0.0), alu)
			Mk.box(n, Vector3(w, 0.3, 0.02), Vector3(c, y0 + 0.22, 0.0), Mk.mat(Color("#9aa0a5"), 0.45, 0.45))
			Mk.box(n, Vector3(w, 0.04, 0.07), Vector3(c, y0 + 0.385, 0.0), alu)
			var gy0 := y0 + 0.405
			var gy1 := ytr - 0.0275
			Mk.box(n, Vector3(w, gy1 - gy0, 0.006), Vector3(c, (gy0 + gy1) / 2.0, 0.0), glass)
			for s in [-1.0, 1.0]:
				Mk.box(n, Vector3(0.008, gy1 - gy0, 0.018), Vector3(c + s * (w / 2.0 - 0.004), (gy0 + gy1) / 2.0, 0.0), gasket)
				Mk.box(n, Vector3(w, 0.008, 0.018), Vector3(c, (gy0 + gy1) / 2.0 + s * ((gy1 - gy0) / 2.0 - 0.004), 0.0), gasket)
	# the threshold under the door
	Mk.box(n, Vector3(hw - 0.5 - 0.06, 0.018, 0.14), Vector3((0.5 + hw) / 2.0, y0 + 0.009, 0.0), Mk.mat(Color("#8d9297"), 0.35, 0.7))
	_door(n, 0.53 + 0.004, hw - 0.06 - 0.004, y0 + 0.024, ytr - 0.0275 - 0.005, alu, dk, gasket)


## The door leaf between xa and xb, hinged at xb, shut.
static func _door(n: Node3D, xa: float, xb: float, ya: float, yb: float, alu: Material, dk: Material, gasket: Material) -> void:
	var w := xb - xa
	var h := yb - ya
	var d := Node3D.new()
	d.position = Vector3(xa, ya, 0.0)
	n.add_child(d)
	var leaf := Mk.mat(Color("#c3c8cc"), 0.28, 0.65)
	var st := 0.075
	# stiles full height, rails between them: the bottom one tall enough for the hinge and the kicks
	for x: float in [st / 2.0, w - st / 2.0]:
		Mk.box(d, Vector3(st, h, 0.045), Vector3(x, h / 2.0, 0), leaf)
	Mk.box(d, Vector3(w - st * 2.0, 0.19, 0.045), Vector3(w / 2.0, 0.095, 0), leaf)
	Mk.box(d, Vector3(w - st * 2.0, 0.085, 0.045), Vector3(w / 2.0, h - 0.0425, 0), leaf)
	var gh := h - 0.19 - 0.085
	var gy := 0.19 + gh / 2.0
	Mk.box(d, Vector3(w - st * 2.0, gh, 0.008), Vector3(w / 2.0, gy, 0), Mk.glass(Color(0.6, 0.67, 0.74, 0.14)))
	for s in [-1.0, 1.0]:
		Mk.box(d, Vector3(0.009, gh, 0.022), Vector3(w / 2.0 + s * (w / 2.0 - st - 0.0045), gy, 0), gasket)
		Mk.box(d, Vector3(w - st * 2.0, 0.009, 0.022), Vector3(w / 2.0, gy + s * (gh / 2.0 - 0.0045), 0), gasket)
	# pull bars on both sides, each on two standoffs through the stile
	for s in [-1.0, 1.0]:
		Mk.cyl(d, 0.0145, 0.62, Vector3(st / 2.0, 0.98, s * 0.078), Mk.chrome(), Vector3.ZERO, -1.0, 18)
		for y in [0.74, 1.22]:
			Mk.cyl(d, 0.009, 0.056, Vector3(st / 2.0, y, s * 0.05), Mk.chrome(), Vector3(90, 0, 0), -1.0, 12)
			Mk.cyl(d, 0.019, 0.004, Vector3(st / 2.0, y, s * 0.0245), Mk.chrome(), Vector3(90, 0, 0), -1.0, 18)
	# the lock under the bar: a steel plate and a cylinder; a chain through the bar with a padlock
	Mk.box(d, Vector3(0.042, 0.1, 0.004), Vector3(st / 2.0, 0.56, 0.0245), Mk.mat(Color("#8d9297"), 0.3, 0.75))
	Mk.cyl(d, 0.012, 0.008, Vector3(st / 2.0, 0.575, 0.029), Mk.chrome(), Vector3(90, 0, 0), -1.0, 18)
	Mk.box(d, Vector3(0.003, 0.012, 0.002), Vector3(st / 2.0, 0.575, 0.0335), dk)
	# the closer at the top on the street side: body, spindle, two arms to the frame
	Mk.soft(d, Vector3(0.24, 0.052, 0.045), Vector3(w - 0.22, h - 0.045, 0.046), Mk.mat(Color("#d3d6d9"), 0.35, 0.45), 0.008)
	Mk.cyl(d, 0.012, 0.02, Vector3(w - 0.16, h - 0.01, 0.046), dk, Vector3.ZERO, -1.0, 12)
	Mk.box(d, Vector3(0.22, 0.006, 0.02), Vector3(w - 0.26, h + 0.002, 0.075), Mk.mat(Color("#b1b6bb"), 0.32, 0.6), Vector3(0, 14, 0))
	# hinges: the top pivot and the floor hinge with its steel cover
	Mk.box(d, Vector3(0.09, 0.03, 0.052), Vector3(w - 0.05, 0.018, 0), Mk.chrome())
	Mk.cyl(d, 0.011, 0.02, Vector3(w - 0.035, h + 0.002, 0), Mk.chrome(), Vector3.ZERO, -1.0, 12)
	Mk.box(n, Vector3(0.2, 0.003, 0.1), Vector3(xb - 0.1, 0.0995, 0.0), Mk.mat(Color("#8d9297"), 0.3, 0.75))
	# the sticker by the bar and the dots that keep people from walking into the glass
	Mk.box(d, Vector3(0.085, 0.085, 0.001), Vector3(st + 0.075, 1.13, 0.005), Mk.mat(Color("#1f5fc4"), 0.5))
	Loft.text(d, "당기세요", Vector3(st + 0.075, 1.13, 0.0062), 0.072, 0.05, Color.WHITE, Mk.font_b)
	for k in 9:
		Mk.box(d, Vector3(0.022, 0.022, 0.001), Vector3(st + 0.07 + k * (w - st * 2.0 - 0.14) / 8.0, 1.36, 0.005), Mk.mat(Color("#e9ecee"), 0.6), Vector3(0, 0, 45))
	# bills pushed into the gap over the threshold, and one slipped in by the lock stile
	for k in 3:
		Mk.box(n, Vector3(0.1, 0.0015, 0.15), Vector3(xa + 0.28 + k * 0.1, 0.1005 + k * 0.001, 0.09 + (k % 2) * 0.02), Mk.mat([Color("#f3e3a8"), Color("#f4f2ea"), Color("#e9b7a6")][k], 0.9), Vector3(0, -18 + k * 22, 0))
	Mk.box(d, Vector3(0.002, 0.15, 0.1), Vector3(-0.002, 0.8, 0.05), Mk.mat(Color("#f3e3a8"), 0.9), Vector3(0, 12, 0))


## One sliding lid of the freezer, its middle at p's origin: an aluminium frame, glass, a grip on the outer end.
static func lid(p: Node3D, w: float, d: float, grip: float) -> void:
	var alu := Mk.mat(Color("#c6cbd0"), 0.28, 0.65)
	var dk := Mk.mat(Color("#2f3338"), 0.55)
	Mk.box(p, Vector3(w - 0.03, 0.005, d - 0.03), Vector3.ZERO, Mk.glass(Color(0.85, 0.93, 1.0, 0.16)))
	for s in [-1.0, 1.0]:
		Mk.box(p, Vector3(w, 0.016, 0.026), Vector3(0, 0, s * (d / 2.0 - 0.013)), alu)
		Mk.box(p, Vector3(0.026, 0.016, d - 0.052), Vector3(s * (w / 2.0 - 0.013), 0, 0), alu)
		Mk.box(p, Vector3(w - 0.052, 0.004, 0.004), Vector3(0, 0.004, s * (d / 2.0 - 0.028)), dk)
		Mk.box(p, Vector3(0.004, 0.004, d - 0.056), Vector3(s * (w / 2.0 - 0.028), 0.004, 0), dk)
	# the grip: a black bar with rounded ends standing on the outer rail
	var gx := grip * (w / 2.0 - 0.016)
	Mk.soft(p, Vector3(0.026, 0.022, 0.2), Vector3(gx, 0.017, 0), dk, 0.009)
	Mk.box(p, Vector3(0.006, 0.004, 0.16), Vector3(gx - grip * 0.006, 0.0285, 0), Mk.mat(Color("#4a4f56"), 0.5))
