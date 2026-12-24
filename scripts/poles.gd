class_name Poles
extends RefCounted
## 1.14.4: the utility poles of the alley and every line overhead. Each line runs from a fitting to a
## fitting: pole to pole on crossarms and racks, or from a pole down to a bracket on a wall and through
## the wall in a sleeve. Two poles stand in the alley, two more in the cross streets at its ends.

const A := Vector3(-1.6, 0.08, 5.46)
const B := Vector3(3.95, 0.08, 11.0)
const C := Vector3(-11.7, 0.08, 4.9)
const D := Vector3(14.0, 0, 8.6)
const H := 9.4


static func _m(k: String) -> StandardMaterial3D:
	match k:
		"conc":
			return Mk.mat(Color("#a6a49d"), 0.85)
		"zinc":
			return Mk.mat(Color("#9ba1a6"), 0.45, 0.6)
		"pot":
			return Mk.mat(Color("#e8e6df"), 0.25)
		"brown":
			return Mk.mat(Color("#5a3626"), 0.25)
		"wire":
			return Mk.mat(Color("#1a1b1e"), 0.6)
	return Mk.mat(Color("#22242a"), 0.7)


## Radius of a pole at height y.
static func _r(y: float) -> float:
	return lerpf(0.135, 0.09, y / H)


## A hanging line between two points: closer to the real curve than a few straight pieces.
static func sag(a: Vector3, b: Vector3, s: float, n := 14) -> Array:
	var out: Array = []
	for i in n + 1:
		var t := float(i) / n
		out.append(a.lerp(b, t) + Vector3(0, -s * 4.0 * t * (1.0 - t), 0))
	return out


## A steel band with its bolt round the pole at height y.
static func _band(n: Node3D, y: float, yaw := 0.0) -> void:
	Mk.cyl(n, _r(y) + 0.005, 0.05, Vector3(0, y, 0), _m("zinc"), Vector3.ZERO, -1.0, 18)
	var d := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	Mk.box(n, Vector3(0.05, 0.04, 0.03), Vector3(0, y, 0) + d * (_r(y) + 0.015), _m("zinc"), Vector3(0, yaw, 0))


## One concrete pole. arm: which way (degrees, 0 = +z) its crossarm sticks out over the street; no: the
## number on its plate; face: the side the plate is on; tr: a transformer hangs on it; box: the comms box.
static func pole(p: Node3D, at: Vector3, arm: float, no: String, face: float, tr: bool, box: bool) -> void:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	var conc := _m("conc")
	var zinc := _m("zinc")
	Mk.part(n, Goods.lathe([Vector2(0.135, 0), Vector2(0.09, H), Vector2(0.09, H), Vector2(0.06, H + 0.02), Vector2(0, H + 0.025)], 24), Vector3.ZERO, conc)
	Mk.cyl(n, 0.19, 0.03, Vector3(0, 0.012, 0), Mk.mat(Color("#8a8984"), 0.95), Vector3.ZERO, 0.17, 24)
	# the lower part: a dark anti-poster sheet with yellow reflective bands, edges held by steel straps
	var y0 := 0.35
	var y1 := 1.95
	Mk.part(n, Goods.lathe([Vector2(_r(y0) + 0.004, y0), Vector2(_r(y1) + 0.004, y1)], 24), Vector3.ZERO, Mk.mat(Color("#26292b"), 0.8))
	for k in 5:
		# slanting yellow stripes: a band whose height climbs once round the pole
		var lo := PackedVector3Array()
		var hi := PackedVector3Array()
		for j in 25:
			var a := TAU * j / 24.0
			var y := y0 + 0.06 + k * 0.32 + absf(fmod(j / 24.0 * 2.0, 2.0) - 1.0) * 0.14
			var r := _r(y) + 0.0068
			lo.append(Vector3(cos(a) * r, minf(y, y1), sin(a) * r))
			hi.append(Vector3(cos(a) * r, minf(y + 0.13, y1), sin(a) * r))
		Mk.part(n, Loft.skin([lo, hi], [], false), Vector3.ZERO, Mk.mat(Color("#e8b41c"), 0.45))
	for y in [y0, y1]:
		Mk.cyl(n, _r(y) + 0.0075, 0.025, Vector3(0, y, 0), zinc, Vector3.ZERO, -1.0, 20)
	# the plate with the pole's number
	var f := Node3D.new()
	f.rotation_degrees.y = face
	n.add_child(f)
	Mk.box(f, Vector3(0.17, 0.26, 0.004), Vector3(0, 2.25, _r(2.25) + 0.008), Mk.mat(Color("#f1efe6"), 0.55))
	Mk.box(f, Vector3(0.17, 0.06, 0.002), Vector3(0, 2.35, _r(2.25) + 0.0105), Mk.mat(Color("#1f5fa8"), 0.5))
	Loft.text(f, "전주", Vector3(0, 2.35, _r(2.25) + 0.0125), 0.09, 0.05, Color.WHITE, Mk.font_b)
	Loft.text(f, no, Vector3(0, 2.23, _r(2.25) + 0.0112), 0.14, 0.12, Color("#1d1f23"), Mk.font_b)
	for y in [2.15, 2.36]:
		Mk.cyl(n, _r(y) + 0.003, 0.012, Vector3(0, y, 0), zinc, Vector3.ZERO, -1.0, 18)
	# step bolts up both sides, from above a person's reach
	for k in 14:
		var y := 2.75 + k * 0.45
		var sg := -1.0 if k % 2 == 0 else 1.0
		var dir := Basis(Vector3.UP, deg_to_rad(face)) * Vector3(sg, 0, 0)
		var s := Mk.cyl(n, 0.009, 0.14, Vector3(0, y, 0) + dir * (_r(y) + 0.06), zinc, Vector3.ZERO, -1.0, 8)
		Mk.aim_y(s, dir)
		var hd := Mk.cyl(n, 0.015, 0.008, Vector3(0, y, 0) + dir * (_r(y) + 0.13), zinc, Vector3.ZERO, -1.0, 8)
		Mk.aim_y(hd, dir)
	# the crossarm, out over the street: angle steel on a band, two braces, three insulators
	var ar := Node3D.new()
	ar.rotation_degrees.y = arm
	n.add_child(ar)
	var ay := H - 0.45
	_band(n, ay, arm)
	_band(n, ay - 0.5, arm)
	Mk.box(ar, Vector3(0.012, 0.075, 1.36), Vector3(_r(ay) + 0.012, ay, 0.5), zinc)
	Mk.box(ar, Vector3(0.07, 0.01, 1.36), Vector3(_r(ay) + 0.045, ay + 0.0375, 0.5), zinc)
	var br := Mk.box(ar, Vector3(0.008, 0.04, 0.78), Vector3(_r(ay) + 0.004, ay - 0.25, 0.4), zinc, Vector3(-39.0, 0, 0))
	br.name = "Brace"
	for z: float in [0.0, 0.55, 1.1]:
		insulator(ar, Vector3(_r(ay) + 0.045, ay + 0.04, z))
	# the rack for the low-voltage lines: a strap with three spools, on the street side
	var lr := Node3D.new()
	lr.rotation_degrees.y = arm
	n.add_child(lr)
	var ry := 6.75
	for y in [ry - 0.25, ry + 0.25]:
		_band(n, y, arm)
	Mk.box(lr, Vector3(0.05, 0.62, 0.01), Vector3(0, ry, _r(ry) + 0.03), zinc)
	for k in 3:
		var y := ry + 0.2 - k * 0.2
		for s in [-1.0, 1.0]:
			Mk.box(lr, Vector3(0.04, 0.006, 0.08), Vector3(0, y + s * 0.045, _r(ry) + 0.07), zinc)
		spool(lr, Vector3(0, y, _r(ry) + 0.085))
	# the clamp for the telephone and internet bundle
	_band(n, 5.4, arm)
	Mk.box(lr, Vector3(0.05, 0.12, 0.07), Vector3(0, 5.4, _r(5.4) + 0.04), zinc)
	if tr:
		# the transformer: a grey drum with cooling ribs, a lid, two bushings, the lead down from the line
		var tn := Node3D.new()
		tn.position = Vector3(0, 7.65, 0)
		tn.rotation_degrees.y = face
		n.add_child(tn)
		var grey := Mk.mat(Color("#9aa3a8"), 0.5, 0.25)
		var tz := -(_r(7.6) + 0.3)
		Mk.part(tn, Goods.lathe([Vector2(0, -0.34), Vector2(0.2, -0.34), Vector2(0.22, -0.32), Vector2(0.22, 0.3), Vector2(0.22, 0.3), Vector2(0.236, 0.305), Vector2(0.236, 0.335), Vector2(0.236, 0.335), Vector2(0.1, 0.375), Vector2(0, 0.38)], 28), Vector3(0, 0, tz), grey)
		for k in 12:
			var a := PI * (0.12 + 0.76 * k / 11.0)
			Mk.box(tn, Vector3(0.05, 0.46, 0.008), Vector3(cos(a) * 0.24, -0.03, tz - sin(a) * 0.24), grey, Vector3(0, rad_to_deg(a), 0))
		for y in [-0.2, 0.2]:
			Mk.box(tn, Vector3(0.09, 0.06, 0.16), Vector3(0, y, -(_r(7.6) + 0.06)), zinc)
			Mk.cyl(n, _r(7.6) + 0.006, 0.06, Vector3(0, 7.65 + y, 0), zinc, Vector3.ZERO, -1.0, 18)
		for s in [-1.0, 1.0]:
			Mk.part(tn, Goods.lathe([Vector2(0.024, 0), Vector2(0.034, 0.02), Vector2(0.018, 0.035), Vector2(0.03, 0.055), Vector2(0.016, 0.07), Vector2(0.024, 0.09), Vector2(0.01, 0.11), Vector2(0, 0.112)], 14), Vector3(s * 0.09, 0.35, tz), _m("brown"))
		Mk.box(tn, Vector3(0.12, 0.12, 0.003), Vector3(0, 0.06, tz - 0.268), Mk.mat(Color("#f0c020"), 0.5), Vector3(0, 0, 45))
		Mk.box(tn, Vector3(0.02, 0.07, 0.002), Vector3(0, 0.07, tz - 0.2705), Mk.mat(Color("#1a1b1e"), 0.6))
		var bt := tn.transform * Vector3(0.09, 0.46, tz)
		var at2 := ar.transform * Vector3(_r(ay) + 0.045, ay + 0.15, 0.0)
		Mk.tube(n, sag(at2, bt, 0.1, 8), 0.007, _m("wire"))
		var bt2 := tn.transform * Vector3(-0.09, 0.46, tz)
		var lv := lr.transform * Vector3(0, ry + 0.2, _r(ry) + 0.085)
		Mk.tube(n, [bt2, bt2 + Vector3(0, 0.05, 0), (bt2 + lv) / 2.0 + Vector3(-0.16, 0.2, 0), lv + Vector3(-0.05, 0.12, 0), lv], 0.009, _m("wire"))
	if box:
		# the comms cabinet strapped to the pole, its cables looping out of the bottom, a ring of spare cable
		var bx := Node3D.new()
		bx.rotation_degrees.y = face
		n.add_child(bx)
		var bz := _r(4.5) + 0.09
		Mk.soft(bx, Vector3(0.34, 0.46, 0.15), Vector3(0, 4.45, bz), Mk.mat(Color("#c9ccc8"), 0.55), 0.015)
		Mk.box(bx, Vector3(0.3, 0.42, 0.004), Vector3(0, 4.45, bz + 0.077), Mk.mat(Color("#bfc3bf"), 0.5))
		Mk.box(bx, Vector3(0.02, 0.05, 0.012), Vector3(0.12, 4.42, bz + 0.083), zinc)
		for y in [4.3, 4.6]:
			Mk.cyl(n, _r(y) + 0.004, 0.03, Vector3(0, y, 0), zinc, Vector3.ZERO, -1.0, 18)
		for k in 3:
			var x := -0.08 + k * 0.08
			Mk.tube(bx, [Vector3(x, 4.24, bz), Vector3(x, 4.1 - k * 0.03, bz), Vector3(x * 0.6 + 0.12, 4.05, bz - 0.03), Vector3(0.19, 4.3, bz - 0.09), Vector3(0.15, 5.0, 0.02), Vector3(0.06, 5.36, 0.1)], 0.008, _m("wire"))
		var coil: Array = []
		for k in 54:
			var a := TAU * k / 18.0
			coil.append(Vector3(cos(a) * (0.16 + 0.004 * (k % 5)), 5.02 + sin(a) * 0.19, _r(5.0) + 0.02 + k * 0.0012))
		Mk.tube(bx, coil, 0.008, _m("wire"))


## A pin insulator standing on an arm: a steel pin, two white sheds, the groove the line is tied in.
static func insulator(p: Node3D, at: Vector3) -> void:
	Mk.cyl(p, 0.011, 0.06, at + Vector3(0, 0.03, 0), _m("zinc"), Vector3.ZERO, -1.0, 10)
	Mk.part(p, Goods.lathe([Vector2(0.02, 0.04), Vector2(0.06, 0.035), Vector2(0.062, 0.045), Vector2(0.034, 0.07), Vector2(0.032, 0.076), Vector2(0.046, 0.08), Vector2(0.046, 0.088), Vector2(0.026, 0.105), Vector2(0.02, 0.112), Vector2(0.028, 0.122), Vector2(0.022, 0.135), Vector2(0, 0.138)], 18), at, _m("pot"))


## A spool insulator on its side of the rack: a waisted white reel on a bolt.
static func spool(p: Node3D, at: Vector3, r := 0.034) -> void:
	Mk.part(p, Goods.lathe([Vector2(0, -0.038), Vector2(r, -0.038), Vector2(r, -0.026), Vector2(r * 0.6, -0.01), Vector2(r * 0.6, 0.01), Vector2(r, 0.026), Vector2(r, 0.038), Vector2(0, 0.038)], 16), at, _m("pot"))
	Mk.cyl(p, 0.006, 0.11, at, _m("zinc"), Vector3.ZERO, -1.0, 8)


## Where a line meets a pole: the arm's insulators (hv 0..2), the rack's spools (lv 0..2), the clamp (tel).
static func at_pole(o: Vector3, arm: float, what: String, k := 0) -> Vector3:
	var b := Basis(Vector3.UP, deg_to_rad(arm))
	match what:
		"hv":
			return o + b * Vector3(_r(H - 0.45) + 0.045, H - 0.41 + 0.114, k * 0.55)
		"lv":
			return o + b * Vector3(0, 6.95 - k * 0.2, _r(6.75) + 0.085)
	return o + b * Vector3(0, 5.4, _r(5.4) + 0.08)


## A line from a pole into a house. w: the point on the wall (its face looks along +z if s > 0, else -z):
## a steel bracket with two spools, the two wires made off on them, then down into a sleeve in the wall.
static func drop(p: Node3D, from: Vector3, w: Vector3, s: float, tel: Vector3, sg := 0.22) -> void:
	var zinc := _m("zinc")
	var n := Node3D.new()
	n.position = w
	n.rotation_degrees.y = 0.0 if s > 0.0 else 180.0
	p.add_child(n)
	Mk.box(n, Vector3(0.07, 0.3, 0.008), Vector3(0, 0, 0.004), zinc)
	for y in [-0.11, 0.11]:
		Mk.cyl(n, 0.008, 0.01, Vector3(0, y, 0.012), zinc, Vector3(90, 0, 0), -1.0, 6)
	Mk.box(n, Vector3(0.035, 0.008, 0.15), Vector3(0, 0.075, 0.08), zinc)
	Mk.box(n, Vector3(0.035, 0.008, 0.15), Vector3(0, -0.075, 0.08), zinc)
	Mk.cyl(n, 0.006, 0.2, Vector3(0, 0, 0.13), zinc, Vector3.ZERO, -1.0, 8)
	for y in [-0.035, 0.035]:
		Mk.part(n, Goods.lathe([Vector2(0, -0.028), Vector2(0.027, -0.028), Vector2(0.027, -0.018), Vector2(0.016, -0.006), Vector2(0.016, 0.006), Vector2(0.027, 0.018), Vector2(0.027, 0.028), Vector2(0, 0.028)], 14), Vector3(0, y, 0.13), _m("pot"))
	var f: Vector3 = n.transform * Vector3(0, 0, 0.15)
	for k in 2:
		var e := f + Vector3(0, 0.035 - k * 0.07, 0)
		Mk.tube(p, sag(from + Vector3(0, -k * 0.2, 0), e, sg + k * 0.03), 0.0085, _m("wire"))
	# from the spools down in a loop, into a sleeve with a hood that keeps the rain out
	Mk.tube(n, [Vector3(0.0, 0.035, 0.15), Vector3(0.05, -0.04, 0.14), Vector3(0.05, -0.2, 0.1), Vector3(0.02, -0.27, 0.07), Vector3(0.0, -0.24, 0.02)], 0.008, _m("wire"))
	Mk.tube(n, [Vector3(0.0, -0.035, 0.15), Vector3(0.03, -0.09, 0.135), Vector3(0.03, -0.2, 0.09), Vector3(0.0, -0.25, 0.06), Vector3(0.0, -0.235, 0.02)], 0.008, _m("wire"))
	Mk.cyl(n, 0.032, 0.05, Vector3(0, -0.235, 0.02), Mk.mat(Color("#d8d6cf"), 0.6), Vector3(90, 0, 0), 0.026, 16)
	# the thin telephone line beside it, to its own little box
	if tel != Vector3.ZERO:
		var tb := Vector3(0.12, -0.12, 0.03)
		Mk.soft(n, Vector3(0.09, 0.12, 0.05), tb, Mk.mat(Color("#e3e2dc"), 0.55), 0.01)
		Mk.tube(p, sag(tel, n.transform * (tb + Vector3(0, 0.055, 0.02)), sg + 0.1), 0.006, _m("wire"))


## All the poles and lines.
static func build(p: Node3D) -> void:
	# the arms: out over the street on the near side (+z), on the far side (-z)
	pole(p, A, 18.0, "1204", 0.0, false, true)
	pole(p, B, 198.0, "1205", 180.0, true, false)
	pole(p, C, 0.0, "1203", 90.0, false, false)
	pole(p, D, 180.0, "1206", -90.0, false, false)
	var w := _m("wire")
	var runs := [[C, 0.0, A, 18.0], [A, 18.0, B, 198.0], [B, 198.0, D, 180.0]]
	for r in runs:
		var o1: Vector3 = r[0]
		var o2: Vector3 = r[2]
		# crossing from one side of the street to the other, the lines swap order so that they do not touch
		var same := absf(float(r[1]) - float(r[3])) < 90.0
		# 1.22: 전선 정리 — three high lines, two low ones (the third was spare), and the telephone lines
		# lashed into one bundle with a single cable beside it (four loose cables hung everywhere before)
		for k in 3:
			Mk.tube(p, sag(at_pole(o1, r[1], "hv", k), at_pole(o2, r[3], "hv", k if same else 2 - k), 0.22 if same else 0.16), 0.011, w)
		for k in 2:
			Mk.tube(p, sag(at_pole(o1, r[1], "lv", k), at_pole(o2, r[3], "lv", k), 0.2 if same else 0.14), 0.0095, w)
		var t1 := at_pole(o1, r[1], "tel")
		var t2 := at_pole(o2, r[3], "tel")
		Mk.tube(p, sag(t1, t2, 0.16 if same else 0.12), 0.021, w)
		Mk.tube(p, sag(t1 + Vector3(0, -0.045, 0.02), t2 + Vector3(0, -0.045, 0.02), 0.19 if same else 0.14), 0.008, w)
		# a splice case hanging in the bundle near its first pole
		var pts := sag(t1, t2, 0.2 if same else 0.14, 20)
		var a: Vector3 = pts[3]
		var b: Vector3 = pts[4]
		var sc := Mk.cyl(p, 0.045, 0.34, (a + b) / 2.0 + Vector3(0, -0.06, 0), Mk.mat(Color("#26282c"), 0.7), Vector3.ZERO, -1.0, 16)
		Mk.aim_y(sc, b - a)
	# into the houses
	# (1.22: 여섯 집 → 세 집. the shop, the 슈퍼, the house across from the pole by the 슈퍼)
	drop(p, at_pole(A, 18.0, "lv", 1), Vector3(-0.6, 5.35, 4.805), 1.0, at_pole(A, 18.0, "tel"), 0.06)
	drop(p, at_pole(B, 198.0, "lv", 1), Vector3(5.555, 5.3, Street.WALL), -1.0, at_pole(B, 198.0, "tel"), 0.06)
	drop(p, at_pole(B, 198.0, "lv", 1), Vector3(5.6, 5.0, 4.85), 1.0, Vector3.ZERO, 0.16)
	# the feed to the street lamp's pole
	var top := Vector3(0.0, 3.36, 5.6)
	Mk.cyl(p, 0.05, 0.1, Vector3(0.0, 3.33, 5.6), Mk.mat(Color("#2c2f36"), 0.5, 0.4), Vector3.ZERO, -1.0, 14)
	Mk.tube(p, sag(at_pole(A, 18.0, "tel") + Vector3(0.02, -0.08, 0), top, 0.1), 0.007, w)


## What closes the alley at its ends: the road goes on into a cross street, its kerb and pavement, and a
## building over there with shutters down and some windows lit. x: the building's front; s: which way it
## faces (+1 towards +x).
static func street_end(fl: Floors, p: Node3D, x: float, s: float, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	# local +z is the building's front, local x runs along the cross street
	var n := Node3D.new()
	n.position = Vector3(x, 0, 6.0)
	n.rotation_degrees.y = 90.0 * s
	p.add_child(n)
	var pave := Mk.mat(Color("#4a4c52"), 0.8)
	Mk.box(n, Vector3(12.0, 0.08, 1.1), Vector3(0, 0.04, 0.55), pave)
	Mk.box(n, Vector3(12.0, 0.1, 0.08), Vector3(0, 0.05, 1.14), Mk.mat(Color("#6a6c70"), 0.7))
	Mk.box(n, Vector3(12.0, 0.003, 0.1), Vector3(0, 0.0025, 1.5), Mk.mat(Color("#d9b43a"), 0.75))
	# 1.24: 두 집 1층은 불 켜진 가게 (안이 보인다, 들어갈 수 없다)
	var walls := [["tile", 5.9, 3, -3.05, ["salon", "봄 미용실", "#b0607a"]], ["brick_b", 6.1, 4, 2.95, ["snack", "달빛 분식", "#c8502a"]]]
	for b in walls:
		_front(fl, n, str(b[0]), float(b[1]), int(b[2]), float(b[3]), rng, seed_n, b[4])
	# 1.22: the cross street's own two ends were closed by a house across each; 1.24.4: they run into a tunnel at
	# each end instead, like the main road (Street._tunnels, Street.ETUN)


## One house front in n (local +z out of the front, x0 its middle): a stone ground floor with two shutters,
## upper floors of tex with three windows each, the cornices, a down pipe.
static func _front(fl: Floors, n: Node3D, tex: String, bw: float, nf: int, bx: float, rng: RandomNumberGenerator, seed_n: int, shop: Array = []) -> void:
	var stone := Mk.mat(Color("#55524d"), 0.75)
	var conc := Mk.mat(Color("#8d8880"), 0.85)
	var h := 2.9 + nf * 2.7 + 0.6
	var sc := Vector3(bw / 0.45, (h - 2.9) / 0.45, 1) if tex == "tile" else Vector3(bw, h - 2.9, 1)
	Mk.box(n, Vector3(bw, h - 2.9, 0.2), Vector3(bx, 2.9 + (h - 2.9) / 2.0, -0.1), Mk.tex_mat(fl._wall_tex(tex), 0.8, sc))
	if shop.is_empty():
		Mk.box(n, Vector3(bw, 2.9, 0.2), Vector3(bx, 1.45, -0.1), stone)
	Mk.box(n, Vector3(bw + 0.04, 0.3, 0.3), Vector3(bx, 2.9, 0.03), conc)
	Mk.box(n, Vector3(bw + 0.04, 0.1, 0.34), Vector3(bx, h + 0.04, 0.0), conc)
	# 1.24.4: 옆벽 둘과 지붕 (6 m 깊이). 길 끝이 터널로 트이면서 집 옆이 보인다
	var dp := 6.0
	var sm := Mk.tex_mat(fl._wall_tex(tex), 0.8, Vector3(dp / 0.45, h / 0.45, 1) if tex == "tile" else Vector3(dp, h, 1))
	for sx: float in [bx - bw / 2.0 + 0.1, bx + bw / 2.0 - 0.1]:
		Mk.box(n, Vector3(0.2, h, dp), Vector3(sx, h / 2.0, -0.2 - dp / 2.0), sm)
	Mk.box(n, Vector3(bw - 0.4, 0.2, dp), Vector3(bx, h - 0.1, -0.2 - dp / 2.0), conc)
	Mk.box(n, Vector3(bw, h, 0.2), Vector3(bx, h / 2.0, -0.2 - dp), sm)
	Mk.cyl(n, 0.045, h - 0.2, Vector3(bx + bw / 2.0 - 0.16, (h - 0.2) / 2.0, 0.07), Mk.mat(Color("#9a958d"), 0.6), Vector3.ZERO, -1.0, 10)
	for f in nf:
		for c in 3:
			var roll := rng.randf()
			fl._win(n, Vector3(bx - bw / 2.0 + 0.4 + (c + 0.5) * (bw - 0.8) / 3.0, 4.25 + f * 2.7, 0.0), 1.15, 1.25, 1.0, {
				"lit": 1 if roll < 0.4 else (2 if roll < 0.5 else 0), "curtain": rng.randf() < 0.6, "grille": f == 0 and c == 0,
				"ac": f > 0 and c == 1, "ac_dx": 0.0, "trim": Mk.mat(Color("#cfc8b8"), 0.7), "seed": seed_n + f * 10 + c})
	if not shop.is_empty():
		fl.street.front_shop(n, bx, bw, str(shop[0]), str(shop[1]), Color(str(shop[2])), rng)
		return
	for c in 2:
		fl._shutter(n, Vector3(bx - bw / 4.0 + c * bw / 2.0, 0.0, 0.0), 2.3, 2.0, 1.0)


## The road and the pavements of the two cross streets, and the houses across them.
static func ends(fl: Floors, p: Node3D, road: Material) -> Array:
	var out: Array = []
	# (1.23: only the east end; at the west the alley meets the main road, see Street)
	out.append(Mk.part(p, Vendor.face(5.9, 12.0, []), Vector3(9.3, 0, 12.0), road, Vector3(-90, 0, 0)))
	street_end(fl, p, 15.05, -1.0, 402)
	return out
