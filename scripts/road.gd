class_name Road
extends RefCounted
## 1.14.4: what is set in the road outside: the ground with real holes for the two rain drains, the drains
## (a pit, an iron frame, a grate of flat bars), the manhole cover, the rubber speed bump.

## The road surface: x -8.7..9.3, z 4.5..9.9; the two drains' holes are cut out of it.
const DRAINS := [Vector3(-2.2, 0, 6.11), Vector3(5.1, 0, 6.11)]
const MANHOLE := Vector3(2.6, 0, 7.5)
const HX := 0.26
const HZ := 0.16


## A flat piece of ground (x0..x1, z0..z1) at height y with the drains' holes cut out.
static func sheet(p: Node3D, x0: float, x1: float, z0: float, z1: float, y: float, m: Material, melted := false) -> MeshInstance3D:
	var holes: Array = []
	if melted:
		# snow does not lie on the manhole (warm from below)
		holes.append(Rect2(MANHOLE.x - 0.42 - x0, z1 - (MANHOLE.z + 0.42), 0.84, 0.84))
	for d: Vector3 in DRAINS:
		var r := Rect2(d.x - HX - x0, z1 - (d.z + HZ), HX * 2.0, HZ * 2.0).intersection(Rect2(0, 0, x1 - x0, z1 - z0))
		if r.size.x > 0.0 and r.size.y > 0.0:
			holes.append(r)
	return Mk.part(p, Vendor.face(x1 - x0, z1 - z0, holes), Vector3(x0, y, z1), m, Vector3(-90, 0, 0))


## A rain drain by the kerb: a concrete collar set in the gutter, the pit under it with its wet bottom, an
## iron frame, and the grate: flat bars on edge with two rods through them, one end bar worn bright.
static func drain(p: Node3D, c: Vector3) -> void:
	var conc := Mk.mat(Color("#7f807d"), 0.92)
	var wet := Mk.mat(Color("#3b3c3b"), 0.75)
	var iron := Mk.mat(Color("#3a3b3d"), 0.5, 0.55)
	var worn := Mk.mat(Color("#6d6f72"), 0.35, 0.75)
	# the collar: four strips round the hole, each with its own joint, a little proud of the gutter
	for s in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.09, 0.05, HZ * 2.0 + 0.09), c + Vector3(s * (HX + 0.045), -0.014, 0.0), conc)
		Mk.box(p, Vector3(HX * 2.0 - 0.004, 0.05, 0.05), c + Vector3(0, -0.014, s * (HZ + 0.02)), conc)
	# the pit: four walls and a floor with silt, a film of water in it
	var dp := 0.34
	for s in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.02, dp, HZ * 2.0), c + Vector3(s * (HX - 0.01), -dp / 2.0, 0), wet)
		Mk.box(p, Vector3(HX * 2.0, dp, 0.02), c + Vector3(0, -dp / 2.0, s * (HZ - 0.01)), wet)
	Mk.box(p, Vector3(HX * 2.0, 0.02, HZ * 2.0), c + Vector3(0, -dp, 0), Mk.mat(Color("#1c1b18"), 0.95))
	Mk.box(p, Vector3(HX * 2.0 - 0.04, 0.002, HZ * 2.0 - 0.04), c + Vector3(0, -dp + 0.03, 0), Mk.mat(Color("#10161a"), 0.06, 0.3))
	Mk.cyl(p, 0.07, 0.03, c + Vector3(HX - 0.02, -0.2, 0.02), Mk.mat(Color("#0a0b0c"), 0.9), Vector3(0, 0, 90), -1.0, 20)
	# the frame the grate drops into: an angle iron all round with a ledge
	for s in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.012, 0.036, HZ * 2.0 - 0.004), c + Vector3(s * (HX - 0.008), -0.006, 0), iron)
		Mk.box(p, Vector3(HX * 2.0 - 0.02, 0.036, 0.012), c + Vector3(0, -0.006, s * (HZ - 0.008)), iron)
	# the grate, top flush with the frame
	var gw := HX * 2.0 - 0.044
	var gd := HZ * 2.0 - 0.044
	for s in [-1.0, 1.0]:
		Mk.box(p, Vector3(gw, 0.028, 0.009), c + Vector3(0, -0.003, s * (gd / 2.0 - 0.0045)), worn)
		Mk.box(p, Vector3(0.009, 0.028, gd - 0.018), c + Vector3(s * (gw / 2.0 - 0.0045), -0.003, 0), worn)
	for k in 13:
		Mk.box(p, Vector3(0.007, 0.026, gd - 0.02), c + Vector3(-gw / 2.0 + (k + 1) * gw / 14.0, -0.004, 0), iron)
	for s in [-1.0, 1.0]:
		Mk.cyl(p, 0.004, gw - 0.02, c + Vector3(0, 0.003, s * gd * 0.24), worn, Vector3(0, 0, 90), -1.0, 8)
	# two leaves, one caught across the bars, one slipped half through
	leaf(p, c + Vector3(-0.11, 0.012, 0.03), Color("#9a6a2c"), 25.0, 4.0)
	leaf(p, c + Vector3(0.13, 0.004, -0.04), Color("#7d4f22"), 120.0, 28.0)


## A dry leaf: a pointed oval bent along its rib, with a stalk.
static func leaf(p: Node3D, at: Vector3, col: Color, yaw: float, tip := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	for s in [-1.0, 1.0]:
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			var w0 := sin(PI * pow(t0, 0.8)) * 0.019
			var w1 := sin(PI * pow(t1, 0.8)) * 0.019
			var a := Vector3(-0.035 + t0 * 0.07, sin(t0 * PI) * 0.005, 0)
			var b := Vector3(-0.035 + t1 * 0.07, sin(t1 * PI) * 0.005, 0)
			var c := b + Vector3(0, 0.006 * w1 / 0.019, s * w1)
			var d := a + Vector3(0, 0.006 * w0 / 0.019, s * w0)
			var q: Array = [a, b, c, a, c, d] if s < 0.0 else [a, c, b, a, d, c]
			for v: Vector3 in q:
				st.add_vertex(v)
	st.generate_normals()
	var m := Mk.mat(col, 0.85).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var h := Node3D.new()
	h.position = at
	h.rotation_degrees = Vector3(tip, yaw, 0)
	p.add_child(h)
	Mk.part(h, st.commit(), Vector3.ZERO, m)
	Mk.cyl(h, 0.0011, 0.026, Vector3(-0.046, 0.001, 0), Mk.mat(col.darkened(0.3), 0.9), Vector3(0, 0, 90), -1.0, 5)


## A cast-iron manhole cover: the patch of newer asphalt round it, the frame ring, a dark joint, the cover
## with its cast pattern of short bars set crosswise, a toothed rim, the name on a plain disc in the
## middle, two lifting slots and the hinge.
static func manhole(p: Node3D, c: Vector3) -> void:
	var iron := Mk.mat(Color("#48494b"), 0.6, 0.4)
	var worn := Mk.mat(Color("#7b7d80"), 0.42, 0.55)
	var hole := Mk.mat(Color("#08090a"), 0.95)
	# the patch: a square with round corners cut into the road when the frame was set
	Mk.part(p, Loft.skin([Loft.rr(0.56, 0.56, 0.06, 0.0), Loft.rr(0.555, 0.555, 0.055, 0.004), Loft.pt(Vector3(0, 0.004, 0), 24)], [1]), c, Mk.mat(Color("#2e3035"), 0.95))
	# frame ring, joint, cover
	Mk.part(p, Goods.lathe([Vector2(0.405, 0.003), Vector2(0.4, 0.009), Vector2(0.4, 0.009), Vector2(0.357, 0.009), Vector2(0.357, 0.009), Vector2(0.354, 0.004)], 56), c, worn)
	Mk.cyl(p, 0.358, 0.003, c + Vector3(0, 0.0055, 0), hole, Vector3.ZERO, -1.0, 56)
	Mk.part(p, Goods.lathe([Vector2(0.347, 0.005), Vector2(0.345, 0.0085), Vector2(0.345, 0.0085), Vector2(0.0, 0.0085)], 56), c, iron)
	# the toothed rim and the two rings
	for k in 48:
		var a := k * TAU / 48.0
		Mk.box(p, Vector3(0.026, 0.004, 0.02), c + Vector3(cos(a) * 0.325, 0.0105, sin(a) * 0.325), worn, Vector3(0, -rad_to_deg(a), 0))
	for r in [0.302, 0.118]:
		Mk.part(p, Goods.lathe([Vector2(r + 0.006, 0.008), Vector2(r + 0.004, 0.0125), Vector2(r - 0.004, 0.0125), Vector2(r - 0.006, 0.008)], 48), c, worn)
	# the pattern: pairs of short bars, every other pair turned a quarter
	for i in range(-7, 8):
		for j in range(-7, 8):
			var x := i * 0.04
			var z := j * 0.04
			var d := Vector2(x, z).length()
			if d > 0.272 or d < 0.146 or (absf(z) < 0.03 and absf(absf(x) - 0.2) < 0.035):
				continue
			var turn := (i + j) % 2 == 0
			for s in [-1.0, 1.0]:
				Mk.box(p, Vector3(0.03, 0.004, 0.008) if turn else Vector3(0.008, 0.004, 0.03), c + Vector3(x + (0.0 if turn else s * 0.009), 0.0103, z + (s * 0.009 if turn else 0.0)), worn)
	# lifting slots with a raised lip, the hinge's two knuckles
	for s in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.058, 0.004, 0.03), c + Vector3(s * 0.2, 0.0098, 0), worn)
		Mk.box(p, Vector3(0.042, 0.002, 0.014), c + Vector3(s * 0.2, 0.0116, 0), hole)
		Mk.box(p, Vector3(0.03, 0.005, 0.03), c + Vector3(s * 0.04, 0.0105, -0.372), iron)
	Mk.cyl(p, 0.005, 0.11, c + Vector3(0, 0.0115, -0.372), worn, Vector3(0, 0, 90), -1.0, 8)
	# the name cast into the middle
	for k in 2:
		var t := Loft.text(p, "하수", c + Vector3(0, 0.0093 + k * 0.0006, 0.0), 0.15, 0.12, Color("#0f1011") if k == 0 else Color("#7a7d81"), Mk.font_heavy)
		t.rotation_degrees = Vector3(-90, 0, 0)
		t.position += Vector3(0.0015, 0, 0.0015) if k == 0 else Vector3.ZERO


const BW := 0.17
const BH := 0.048


## How high the bump stands at x from its middle line: a small upright edge, a ramp, a flat crown.
static func _bh(x: float) -> float:
	var u := clampf(absf(x) / BW, 0.0, 1.0)
	return 0.007 + (BH - 0.007) * (1.0 - smoothstep(0.25, 1.0, u))


## A piece of the bump's surface between x0 and x1, z0 and z1, lifted by up; bevel sinks its ends.
static func _bump_skin(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, up: float, bevel: float, slant := 0.0) -> void:
	var nx := 14
	var zs := [z0, z0 + bevel, z1 - bevel, z1] if bevel > 0.0 else [z0, z1]
	for j in zs.size() - 1:
		for i in nx:
			var q: Array = []
			for uv in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var x := lerpf(x0, x1, float(uv[0]) / nx)
				var lo: float = bevel if bevel > 0.0 and (int(uv[1]) == 0 or int(uv[1]) == zs.size() - 1) else 0.0
				q.append(Vector3(x, maxf(0.0, _bh(x) - lo) + up, float(zs[uv[1]]) + slant * absf(x)))
			for v: Vector3 in [q[0], q[3], q[2], q[0], q[2], q[1]]:
				st.add_vertex(v)


## A rubber speed bump across the road at x, from z0 to z1: modules in turns of yellow and black with a
## joint between them, arrow heads let into both slopes, ribs over the crown, sunk bolts, and a half-round
## end module at each side that runs down to the road.
static func bump(p: Node3D, x: float, z0: float, z1: float) -> void:
	var yel := Mk.mat(Color("#e6b21e"), 0.7)
	var blk := Mk.mat(Color("#1d1e20"), 0.88)
	var pit := Mk.mat(Color("#0b0c0d"), 0.95)
	var bolt := Mk.mat(Color("#8b8f94"), 0.35, 0.75)
	var glassy := Mk.glow(Color("#f7f3e2"), 0.25)
	var n := roundi((z1 - z0 - BW * 2.0) / 0.48)
	var seg := (z1 - z0 - BW * 2.0) / n
	var pn := Node3D.new()
	pn.position = Vector3(x, 0.001, 0)
	p.add_child(pn)
	for k in n:
		var za := z0 + BW + k * seg
		var body := yel if k % 2 == 0 else blk
		var mark := blk if k % 2 == 0 else yel
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_bump_skin(st, -BW, BW, za + 0.002, za + seg - 0.002, 0.0, 0.006)
		# the upright edges along the road
		for s in [-1.0, 1.0]:
			var e0 := Vector3(s * BW, 0, za + 0.002)
			var e1 := Vector3(s * BW, 0, za + seg - 0.002)
			var h := Vector3(0, 0.007, 0)
			var q: Array = [e0, e1 + h, e1, e0, e0 + h, e1 + h] if s > 0.0 else [e0, e1, e1 + h, e0, e1 + h, e0 + h]
			for v: Vector3 in q:
				st.add_vertex(v)
		st.generate_normals()
		Mk.part(pn, st.commit(), Vector3.ZERO, body)
		# the arrow heads: two bands a slope, slanting back from the middle of the module
		var zm := za + seg / 2.0
		for s in [-1.0, 1.0]:
			for dz in [-1.0, 1.0]:
				var am := SurfaceTool.new()
				am.begin(Mesh.PRIMITIVE_TRIANGLES)
				var a: float = 0.062 * s
				var b: float = 0.152 * s
				_bump_skin(am, minf(a, b), maxf(a, b), zm + (0.0 if dz > 0.0 else -0.055) + dz * 0.1 , zm + (0.055 if dz > 0.0 else 0.0) + dz * 0.1, 0.0008, 0.0, -dz * 0.6)
				am.generate_normals()
				Mk.part(pn, am.commit(), Vector3.ZERO, mark)
			# a glass-bead stud in the middle of each slope
			var sy := _bh(s * 0.107)
			Mk.cyl(pn, 0.017, 0.004, Vector3(s * 0.107, sy + 0.0005, zm), pit, Vector3(0, 0, -s * 26.0), -1.0, 18)
			Mk.sph(pn, 0.013, Vector3(s * 0.107, sy + 0.002, zm), glassy, Vector3(1, 0.45, 1), 12)
		# ribs across the crown for grip, two bolts sunk in round pits
		for i in 9:
			if i == 1 or i == 7:
				continue
			Mk.box(pn, Vector3(0.066, 0.0025, 0.009), Vector3(0, BH + 0.0005, za + seg * (i + 0.5) / 9.0), body)
		for i: int in [1, 7]:
			var bz := za + seg * (i + 0.5) / 9.0
			Mk.cyl(pn, 0.018, 0.002, Vector3(0, BH + 0.0002, bz), pit, Vector3.ZERO, -1.0, 18)
			Mk.cyl(pn, 0.009, 0.004, Vector3(0, BH + 0.0015, bz), bolt, Vector3.ZERO, -1.0, 6)
	# the ends: the same cross-section turned half a circle, so it meets the last module with no step
	for e in [[z0 + BW + 0.002, -1.0], [z1 - BW - 0.002, 1.0]]:
		var rings: Array = []
		for i in 10:
			var r := BW * (1.0 - i / 9.0)
			var ring := PackedVector3Array()
			for j in 19:
				var a := PI * j / 18.0
				ring.append(Vector3(cos(a) * r * float(e[1]), _bh(r), sin(a) * r * float(e[1])))
			rings.append(ring)
		var foot := PackedVector3Array()
		for j in 19:
			var a := PI * j / 18.0
			foot.append(Vector3(cos(a) * BW * float(e[1]), 0.0, sin(a) * BW * float(e[1])))
		rings.push_front(foot)
		Mk.part(pn, Loft.skin(rings, [1], false), Vector3(0, 0, float(e[0])), blk)
		for i in 3:
			var a := PI * (0.25 + i * 0.25)
			var pz := Vector3(cos(a) * 0.112 * float(e[1]), _bh(0.112) + 0.0012, float(e[0]) + sin(a) * 0.112 * float(e[1]))
			Mk.sph(pn, 0.012, pz, Mk.mat(Color("#e6b21e"), 0.5), Vector3(1, 0.35, 1), 10)
		Mk.cyl(pn, 0.015, 0.002, Vector3(0, BH + 0.0002, float(e[0]) + 0.05 * float(e[1])), pit, Vector3.ZERO, -1.0, 16)
		Mk.cyl(pn, 0.009, 0.004, Vector3(0, BH + 0.0015, float(e[0]) + 0.05 * float(e[1])), bolt, Vector3.ZERO, -1.0, 6)
