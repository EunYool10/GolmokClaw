class_name Sacks
extends RefCounted
## 1.14.3: rubbish put out for collection in front of 골목 세탁소: filled plastic bags (sagging on the
## ground, pushed out by what is inside, gathered into pleats under a knot with two loose ends), one
## clear bag of empties and flattened cardboard boxes tied with string.

## The bag's outline from the middle of its bottom up to the knot: radius, height (m).
const PROF := [Vector2(0.0, 0.004), Vector2(0.09, 0.002), Vector2(0.158, 0.006), Vector2(0.198, 0.04), Vector2(0.212, 0.1),
	Vector2(0.206, 0.165), Vector2(0.18, 0.228), Vector2(0.135, 0.28), Vector2(0.083, 0.316), Vector2(0.041, 0.34),
	Vector2(0.021, 0.36), Vector2(0.017, 0.378)]
const SEG := 72
const RINGS := 52
const PET := [Vector2(0, 0), Vector2(0.024, 0), Vector2(0.031, 0.006), Vector2(0.032, 0.06), Vector2(0.029, 0.075), Vector2(0.032, 0.09),
	Vector2(0.032, 0.14), Vector2(0.014, 0.18), Vector2(0.0135, 0.2), Vector2(0, 0.2)]
const CAN := [Vector2(0, 0.002), Vector2(0.024, 0), Vector2(0.032, 0.008), Vector2(0.032, 0.11), Vector2(0.027, 0.12), Vector2(0.026, 0.117), Vector2(0, 0.117)]

static var _nz: FastNoiseLite
static var _crease: NoiseTexture2D


static func _noise() -> FastNoiseLite:
	if _nz == null:
		_nz = FastNoiseLite.new()
		_nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_nz.fractal_type = FastNoiseLite.FRACTAL_NONE
		_nz.frequency = 1.0
		_nz.seed = 7
	return _nz


## Thin plastic film: fine creases running over it.
static func _film_bump() -> NoiseTexture2D:
	if _crease == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		n.fractal_octaves = 3
		n.frequency = 0.014
		_crease = NoiseTexture2D.new()
		_crease.width = 512
		_crease.height = 512
		_crease.seamless = true
		_crease.as_normal_map = true
		_crease.bump_strength = 7.0
		_crease.noise = n
	return _crease


static func _film(clear: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.2 if clear else 0.46
	m.metallic_specular = 0.6 if clear else 0.42
	m.normal_enabled = true
	m.normal_texture = _film_bump()
	m.normal_scale = 0.7 if clear else 0.32
	m.uv1_scale = Vector3(3, 2, 1)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if clear:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _sm(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


static func _prof(v: float) -> Vector2:
	var f := clampf(v, 0.0, 1.0) * (PROF.size() - 1)
	var i := mini(int(f), PROF.size() - 2)
	var t := f - i
	var a: Vector2 = PROF[maxi(i - 1, 0)]
	var b: Vector2 = PROF[i]
	var c: Vector2 = PROF[i + 1]
	var d: Vector2 = PROF[mini(i + 2, PROF.size() - 1)]
	return b.cubic_interpolate(c, a, d, t)


## Deepness of the pleat at this angle (0 ridge, 1 bottom of the fold) and how far up the bag it counts.
static func _pleat(th: float, y: float, sd: float) -> Vector2:
	var n := _noise()
	var j := n.get_noise_3d(sin(th) * 1.4, y * 2.0, cos(th) * 1.4 + sd * 3.1) * 2.6
	var a := absf(sin(th * 7.0 + j))
	var b := absf(sin(th * 11.0 - j * 1.7 + sd))
	return Vector2(1.0 - (a * 0.65 + b * 0.35), _sm(0.15, 0.345, y))


## A point of the bag: angle (0 = front, +z), v 0 (bottom) .. 1 (knot), sd: which bag.
static func pt(th: float, v: float, sd: float) -> Vector3:
	var n := _noise()
	var p := _prof(v)
	var y := p.y
	var dx := sin(th)
	var dz := cos(th)
	var belly := _sm(0.0, 0.06, y) * (1.0 - _sm(0.25, 0.35, y))
	# what is inside pushes it out in a few big lumps, the film between them is drawn tight
	var big := n.get_noise_3d(dx * 0.95 + sd * 5.3, y * 5.5, dz * 0.95)
	var mid := n.get_noise_3d(dx * 2.3, y * 13.0 + sd * 2.0, dz * 2.3 + sd)
	var ridge := 1.0 - 2.0 * absf(n.get_noise_3d(dx * 2.9 + sd, y * 17.0, dz * 2.9))
	var r := p.x * (1.0 + belly * (0.13 * big + 0.05 * mid)) + belly * 0.0045 * ridge
	var pl := _pleat(th, y, sd)
	r *= 1.0 - pl.x * pl.y * 0.34
	# the foot spreads unevenly over the ground
	r *= 1.0 + 0.05 * (1.0 - _sm(0.0, 0.05, y)) * n.get_noise_2d(dx * 1.6 + sd * 2.0, dz * 1.6)
	var lean := v * v * v
	return Vector3(dx * r * 1.05 + 0.035 * sin(sd * 2.7) * lean, y + belly * 0.008 * mid, dz * r * 0.95 + 0.025 * cos(sd * 1.9) * lean)


static func _shade(c: Color, th: float, v: float, sd: float) -> Color:
	var n := _noise()
	var y := _prof(v).y
	# darker things show through the thin film, the pleats are in shadow, the foot picks up dust
	var blot := _sm(0.05, 0.55, n.get_noise_3d(sin(th) * 1.5 + sd * 4.0, y * 8.0, cos(th) * 1.5))
	var tight := _sm(0.05, 0.6, n.get_noise_3d(sin(th) * 2.1, y * 10.0 + sd * 7.0, cos(th) * 2.1))
	var o := c.lerp(Color(c.r * 0.8, c.g * 0.82, c.b * 0.84, c.a), blot * 0.5 * (1.0 - _sm(0.26, 0.34, y)))
	o = o.lerp(Color(1, 1, 1, c.a), tight * 0.15)
	var pl := _pleat(th, y, sd)
	o = o.darkened(pl.x * pl.y * 0.24)
	o = o.darkened(0.26 * (1.0 - _sm(0.0, 0.045, y)))
	if c.a < 1.0:
		# film seen edge-on and folded over itself is whiter and less clear
		o.a = clampf(c.a + pl.y * 0.45 + 0.12 * tight, 0.0, 0.92)
	return o


static func _skin(c: Color, sd: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RINGS + 1:
		var v := float(i) / RINGS
		for j in SEG + 1:
			var th := TAU * j / SEG + PI
			var e := 0.004
			var a := pt(th + 0.02, v, sd) - pt(th - 0.02, v, sd)
			var b := pt(th, minf(v + e, 1.0), sd) - pt(th, maxf(v - e, 0.0), sd)
			var nm := b.cross(a)
			if i == 0 or nm.length_squared() < 1e-12:
				nm = Vector3.DOWN
			else:
				nm = nm.normalized()
				var out := Vector3(sin(th), 0.0, cos(th))
				if i > 4 and nm.dot(out) < -0.2:
					nm = -nm
			st.set_color(_shade(c, th, v, sd))
			st.set_normal(nm)
			st.set_uv(Vector2(float(j) / SEG, v))
			st.add_vertex(pt(th, v, sd))
	for i in RINGS:
		for j in SEG:
			var a0 := i * (SEG + 1) + j
			for k in [a0, a0 + SEG + 1, a0 + 1, a0 + 1, a0 + SEG + 1, a0 + SEG + 2]:
				st.add_index(k)
	st.generate_tangents()
	return st.commit()


## One loose end above the knot: the gathered mouth of the bag, opening out like a crumpled leaf.
static func _ear(c: Color, side: float, sd: float, big: float) -> ArrayMesh:
	var n := _noise()
	var nu := 16
	var nw := 12
	var f := func(u: float, w: float) -> Vector3:
		var wide := (0.006 + 0.046 * _sm(0.0, 0.55, u)) * big
		var tip := 1.0 + 0.16 * n.get_noise_2d(w * 1.7 + sd * 3.0, side * 5.0)
		var l := u * tip
		var fold := sin(w * 8.0 + sd + side) * 0.0085 * _sm(0.1, 0.7, u) + n.get_noise_2d(u * 2.6 + sd, w * 1.8 + side * 3.0) * 0.011 * u
		var x := side * (0.004 + 0.088 * l * big) + fold * 0.6
		var y := 0.376 + (0.078 * sin(l * 1.9) - 0.018 * l * l) * big + fold * 0.8 + absf(w) * 0.008 * u
		return Vector3(x, y, w * wide * (1.0 - 0.12 * u) + 0.018 * sin(sd * 3.0 + side) * l)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nu + 1:
		for j in nw + 1:
			var u := float(i) / nu
			var w := float(j) / nw * 2.0 - 1.0
			var a: Vector3 = (f.call(u + 0.01, w) as Vector3) - (f.call(u - 0.01, w) as Vector3)
			var b: Vector3 = (f.call(u, w + 0.02) as Vector3) - (f.call(u, w - 0.02) as Vector3)
			var nm := (b.cross(a) * side).normalized()
			var crease := 0.5 - 0.5 * sin(w * 8.0 + sd + side)
			var o := c.darkened(0.2 * crease * (1.0 - u * 0.5) + 0.12 * (1.0 - u))
			if c.a < 1.0:
				o.a = 0.62
			st.set_color(o)
			st.set_normal(nm)
			st.set_uv(Vector2(u * 0.35, w * 0.2))
			st.add_vertex(f.call(u, w))
	for i in nu:
		for j in nw:
			var a0 := i * (nw + 1) + j
			var q := [a0, a0 + 1, a0 + nw + 1, a0 + 1, a0 + nw + 2, a0 + nw + 1]
			if side < 0.0:
				q = [a0, a0 + nw + 1, a0 + 1, a0 + 1, a0 + nw + 1, a0 + nw + 2]
			for k in q:
				st.add_index(k)
	st.generate_tangents()
	return st.commit()


## Ink on the bag: flat triangles (metres, x right, y up from the bag's foot) laid over its front.
static func _on_skin(flat: PackedVector3Array, sd: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in flat:
		var v := _v_at(p.y)
		var th := p.x / 0.205
		var q := pt(th, v, sd)
		var a := pt(th + 0.02, v, sd) - pt(th - 0.02, v, sd)
		var b := pt(th, v + 0.004, sd) - pt(th, v - 0.004, sd)
		var nm := b.cross(a).normalized()
		if nm.dot(Vector3(sin(th), 0, cos(th))) < 0.0:
			nm = -nm
		st.set_normal(nm)
		st.add_vertex(q + nm * 0.0032)
	return st.commit()


## v of the profile at height y (above its widest foot).
static func _v_at(y: float) -> float:
	var lo := 0.2
	var hi := 1.0
	for i in 18:
		var m := (lo + hi) / 2.0
		if _prof(m).y < y:
			lo = m
		else:
			hi = m
	return (lo + hi) / 2.0


static func _letters(out: PackedVector3Array, text: String, x: float, y: float, h: float) -> void:
	var t := TextMesh.new()
	t.text = text
	t.font = Mk.font_b
	t.font_size = 48
	t.pixel_size = h / 48.0
	t.depth = 0.0
	t.curve_step = 1.0
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if t.get_surface_count() == 0:
		return
	var ar := t.surface_get_arrays(0)
	var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if ix.is_empty():
		for i in vs.size():
			ix.append(i)
	for i in ix:
		if ns[i].z > 0.5:
			out.append(vs[i] + Vector3(x, y, 0))


static func _bar(out: PackedVector3Array, x0: float, x1: float, y0: float, y1: float) -> void:
	var nx := maxi(1, ceili((x1 - x0) / 0.012))
	var ny := maxi(1, ceili((y1 - y0) / 0.012))
	for i in nx:
		for j in ny:
			var a := Vector3(lerpf(x0, x1, float(i) / nx), lerpf(y0, y1, float(j) / ny), 0)
			var c := Vector3(lerpf(x0, x1, float(i + 1) / nx), lerpf(y0, y1, float(j + 1) / ny), 0)
			var b := Vector3(c.x, a.y, 0)
			var d := Vector3(a.x, c.y, 0)
			out.append_array(PackedVector3Array([a, d, c, a, c, b]))


## One bag. kind: "general" / "food" (printed, for paid collection) or "clear" (empties inside).
static func sack(p: Node3D, at: Vector3, yaw: float, s: float, kind: String, sd: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * s
	p.add_child(n)
	var clear := kind == "clear"
	var c := Color("#eef0ec")
	if kind == "food":
		c = Color("#f0dc83")
	elif clear:
		c = Color(0.93, 0.955, 0.96, 0.27)
	var film := _film(clear)
	if clear:
		_empties(n, sd)
	Mk.part(n, _skin(c, sd), Vector3.ZERO, film)
	for side in [-1.0, 1.0]:
		Mk.part(n, _ear(c, side, sd, 1.0 if side > 0.0 else 0.86), _lean(sd), film)
	# the knot: the neck wound once round itself
	var k := Mk.mat(Color(c.r, c.g, c.b).darkened(0.1), 0.4)
	var kn := _lean(sd) + Vector3(0, 0.374, 0)
	Mk.sph(n, 0.019, kn, k, Vector3(1.15, 0.72, 1.0), 14)
	var loop: Array = []
	for i in 15:
		var t := TAU * i / 14.0
		loop.append(kn + Vector3(cos(t) * 0.021, 0.006 * sin(t * 2.0 + sd), sin(t) * 0.019))
	Mk.tube(n, loop, 0.0065, k)
	if clear:
		return
	var ink := PackedVector3Array()
	if kind == "general":
		_bar(ink, -0.115, 0.115, 0.243, 0.2455)
		_letters(ink, "종량제 봉투", 0.0, 0.215, 0.036)
		_bar(ink, -0.115, 0.115, 0.189, 0.1915)
		_letters(ink, "일반 쓰레기용", -0.035, 0.165, 0.0185)
		_letters(ink, "20L", 0.085, 0.158, 0.036)
		_letters(ink, "묶는 선 아래까지만 담아 주세요", 0.0, 0.125, 0.0115)
		_letters(ink, "해 진 뒤 집 앞에 내놓아 주세요", 0.0, 0.108, 0.0115)
	else:
		_letters(ink, "음식물 전용", 0.0, 0.2, 0.034)
		_bar(ink, -0.09, 0.09, 0.172, 0.1745)
		_letters(ink, "물기를 꼭 짜서 버려 주세요", 0.0, 0.153, 0.013)
		_letters(ink, "5L", 0.0, 0.118, 0.032)
	Mk.part(n, _on_skin(ink, sd), Vector3.ZERO, Mk.mat(Color("#2c6b52") if kind == "general" else Color("#a8432c"), 0.45))


static func _lean(sd: float) -> Vector3:
	return Vector3(0.035 * sin(sd * 2.7), 0, 0.025 * cos(sd * 1.9))


## Empty bottles and cans showing through the clear bag.
static func _empties(n: Node3D, sd: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sd * 100.0) + 5
	var water := Mk.mat(Color("#cfe3ea"), 0.15)
	var capm := [Mk.mat(Color("#2f6fd0"), 0.4), Mk.mat(Color("#f2f3f1"), 0.4), Mk.mat(Color("#3a9a55"), 0.4)]
	var band := [Mk.mat(Color("#4b93cf"), 0.5), Mk.mat(Color("#5fae6b"), 0.5), Mk.mat(Color("#e3e6e4"), 0.5)]
	var cans := [Mk.mat(Color("#c8463c"), 0.3, 0.3), Mk.mat(Color("#2f7a4c"), 0.3, 0.3), Mk.mat(Color("#e0a52e"), 0.3, 0.3), Mk.mat(Color("#39639c"), 0.3, 0.3)]
	var tin := Mk.mat(Color("#c3c8cd"), 0.3, 0.7)
	# [x, y, z, pitch, yaw, what]: hand-placed so that nothing sticks through the film
	var at := [[-0.07, 0.045, 0.06, 88, 70, 0], [0.07, 0.04, 0.05, 90, 15, 1], [-0.02, 0.045, -0.08, 92, 95, 0], [0.1, 0.1, -0.04, 70, 160, 0],
		[-0.1, 0.11, -0.02, 62, 10, 1], [0.0, 0.11, 0.095, 85, -80, 1], [-0.05, 0.16, 0.03, 74, 120, 0], [0.06, 0.17, 0.04, 80, 40, 1], [0.0, 0.2, -0.04, 60, -30, 1]]
	var k := 0
	for a in at:
		var b := Node3D.new()
		b.basis = Basis.from_euler(Vector3(deg_to_rad(a[3]), deg_to_rad(a[4]), 0))
		var h := 0.2 if a[5] == 0 else 0.117
		b.position = Vector3(a[0], a[1], a[2]) - b.basis.y * h / 2.0
		n.add_child(b)
		if a[5] == 0:
			Mk.part(b, Goods.lathe(PET, 16), Vector3.ZERO, water)
			Mk.part(b, Goods.lathe([Vector2(0.0326, 0.088), Vector2(0.0326, 0.138)], 16), Vector3.ZERO, band[k % 3])
			Mk.cyl(b, 0.0145, 0.016, Vector3(0, 0.205, 0), capm[k % 3], Vector3.ZERO, -1.0, 14)
		else:
			Mk.part(b, Goods.lathe(CAN, 18), Vector3.ZERO, tin)
			Mk.part(b, Goods.lathe([Vector2(0.0325, 0.012), Vector2(0.0325, 0.106)], 18), Vector3.ZERO, cans[k % 4])
		k += 1


## Flattened cardboard boxes standing in a bundle, tied both ways with string. The bundle leans back
## (towards -z) by tilt degrees; p's origin is the foot of its back sheet.
static func cardboard(p: Node3D, at: Vector3, yaw: float, tilt: float) -> void:
	var foot := Node3D.new()
	foot.position = at
	foot.rotation_degrees.y = yaw
	p.add_child(foot)
	var n := Node3D.new()
	n.rotation_degrees.x = -tilt
	foot.add_child(n)
	var tones := [Color("#b58d5f"), Color("#c19a6b"), Color("#ad8556"), Color("#bd9566"), Color("#b38a5a")]
	var core := Mk.mat(Color("#8d6a42"), 0.95)
	var tape := Mk.mat(Color("#cdb180"), 0.35)
	var ink := Mk.mat(Color("#5b4128"), 0.9)
	var sizes := [[0.56, 0.5, 0.0], [0.52, 0.47, 0.012], [0.58, 0.42, -0.015], [0.46, 0.49, 0.02], [0.5, 0.4, -0.01]]
	var z := 0.0
	var i := 0
	for s in sizes:
		var m := Mk.mat(tones[i], 0.92)
		# a folded box is two sheets with the flutes showing dark at the edge
		for k in 2:
			Mk.box(n, Vector3(s[0] - k * 0.006, s[1] - k * 0.004, 0.0032), Vector3(s[2], s[1] / 2.0, z + 0.0016 + k * 0.0052), m)
		Mk.box(n, Vector3(s[0] - 0.008, s[1] - 0.008, 0.0024), Vector3(s[2], s[1] / 2.0, z + 0.0042), core)
		z += 0.0112
		i += 1
	var f: Array = sizes[-1]
	var fz := z - 0.0026
	# the front box: the line between its flaps and its side, brown tape, printed arrows and a glass mark
	Mk.box(n, Vector3(f[0] - 0.006, 0.0016, 0.0006), Vector3(f[2], 0.285, fz), core)
	Mk.box(n, Vector3(0.0016, 0.115, 0.0006), Vector3(f[2] + 0.04, 0.343, fz), core)
	Mk.box(n, Vector3(0.052, 0.17, 0.0007), Vector3(f[2] - 0.11, 0.315, fz), tape)
	for sx in [0.13, 0.175]:
		Mk.box(n, Vector3(0.007, 0.05, 0.0006), Vector3(f[2] + sx, 0.215, fz), ink)
		for r in [-1.0, 1.0]:
			Mk.box(n, Vector3(0.006, 0.026, 0.0006), Vector3(f[2] + sx + r * 0.0075, 0.2345, fz), ink, Vector3(0, 0, r * 45.0))
	Mk.box(n, Vector3(0.062, 0.004, 0.0006), Vector3(f[2] + 0.152, 0.18, fz), ink)
	# string round the bundle, crossed and knotted at the front
	var str_m := Mk.mat(Color("#e9e6dc"), 0.8)
	var th := z + 0.001
	for x in [0.0]:
		Mk.tube(n, [Vector3(x, 0.004, -0.002), Vector3(x + 0.003, 0.2, -0.003), Vector3(x, 0.503, -0.002), Vector3(x, 0.504, 0.008),
			Vector3(x - 0.002, 0.404, th + 0.002), Vector3(x + 0.002, 0.2, th + 0.002), Vector3(x, 0.003, th)], 0.0018, str_m)
	Mk.tube(n, [Vector3(-0.306, 0.19, 0.0), Vector3(-0.306, 0.192, 0.026), Vector3(-0.262, 0.198, th + 0.002), Vector3(0.0, 0.2, th + 0.003),
		Vector3(0.243, 0.198, th + 0.002), Vector3(0.277, 0.192, 0.026), Vector3(0.283, 0.19, 0.0)], 0.0018, str_m)
	Mk.sph(n, 0.005, Vector3(0.001, 0.2, th + 0.004), str_m, Vector3(1.2, 1, 0.8), 8)
	for sx in [-1.0, 1.0]:
		Mk.tube(n, [Vector3(0.001, 0.2, th + 0.005), Vector3(sx * 0.016, 0.188, th + 0.009), Vector3(sx * 0.024, 0.16, th + 0.005)], 0.0016, str_m)
