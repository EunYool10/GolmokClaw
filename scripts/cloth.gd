class_name Cloth
extends RefCounted
## 1.14.3: washing in 골목 세탁소: crumpled clothes behind the round doors and in the baskets, folded towels
## on the table. A garment is a disc pushed into folds; its colours, stripes and checks bend with the folds.

## What a load is made of: colour, second colour, pattern (0 plain, 1 stripes, 2 check, 3 denim, 4 hem band).
const WEAR := [["#3f6ea8", "#eef1f4", 1], ["#f1efe8", "#d9d5ca", 0], ["#b7483f", "#2f2a2c", 2], ["#3b4d68", "#8ea3bd", 3],
	["#e6c25a", "#f6efd9", 4], ["#7f9c86", "#e9ece4", 1], ["#d9a9a4", "#f4ece8", 0], ["#53565c", "#9a9da3", 0]]

static var _nz: FastNoiseLite
static var _m: StandardMaterial3D
static var _in: StandardMaterial3D


static func _noise() -> FastNoiseLite:
	if _nz == null:
		_nz = FastNoiseLite.new()
		_nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_nz.fractal_type = FastNoiseLite.FRACTAL_NONE
		_nz.frequency = 1.0
		_nz.seed = 21
	return _nz


static func mat() -> StandardMaterial3D:
	if _m == null:
		_m = StandardMaterial3D.new()
		_m.vertex_color_use_as_albedo = true
		_m.vertex_color_is_srgb = true
		_m.roughness = 1.0
		_m.metallic_specular = 0.15
		_m.rim_enabled = true
		_m.rim = 0.18
		_m.rim_tint = 0.4
	return _m


## Where a point of the garment lies between the bottom of a fold (0) and its crest (1).
static func _fold(x: float, y: float, sd: float) -> float:
	var n := _noise()
	var wx := x + 0.4 * n.get_noise_2d(x * 1.0 + sd * 9.0, y * 1.0)
	var wy := y + 0.4 * n.get_noise_2d(x * 1.0, y * 1.0 + sd * 9.0 + 40.0)
	# soft rolls of cloth: long ones one way, a few shorter ones across them
	var a := n.get_noise_2d(wx * 0.5 + sd * 3.0, wy * 1.75)
	var b := n.get_noise_2d(wx * 1.5 + 70.0, wy * 0.9 + sd * 5.0)
	a = 1.0 - (sqrt(a * a + 0.02) - 0.14) * 2.0
	b = 1.0 - (sqrt(b * b + 0.03) - 0.17) * 1.7
	return clampf(a * 0.74 + b * 0.26, 0.0, 1.0)


## One garment lying in the x-y plane with its folds towards +z. rad: half its size, depth: how high its
## folds are lit as, flat: how much of that depth it really has (behind a washer's door there is little
## room), keep: Callable(Vector3) -> Vector3 that keeps its points inside the drum or basket.
static func garment(ctr: Vector3, rad: Vector2, turn: float, w: Array, sd: float, depth: float, flat: float, keep: Callable, seg := 40, rings := 18) -> ArrayMesh:
	var n := _noise()
	var base := Color(str(w[0]))
	var second := Color(str(w[1]))
	var pat := int(w[2])
	var shape := PackedVector3Array()
	var lit := PackedVector3Array()
	var cols := PackedColorArray()
	var ct := cos(turn)
	var stn := sin(turn)
	for i in rings + 1:
		var rho := float(i) / rings
		for j in seg:
			var ph := TAU * j / seg
			var edge := 1.0 + 0.24 * n.get_noise_2d(cos(ph) * 1.2 + sd * 2.0, sin(ph) * 1.2) + 0.08 * n.get_noise_2d(cos(ph) * 3.6, sin(ph) * 3.6 + sd)
			var x := cos(ph) * rho * edge
			var y := sin(ph) * rho * edge
			var f := _fold(x, y, sd)
			var hh := (0.3 + 0.7 * f) * pow(maxf(0.0, 1.0 - rho * rho), 0.4)
			var px := x * rad.x
			var py := y * rad.y
			var q := ctr + Vector3(px * ct - py * stn, px * stn + py * ct, hh * depth)
			lit.append(q)
			q.z = ctr.z + hh * depth * flat
			shape.append(keep.call(q))
			# the cloth's own pattern, carried along by the folds
			var u := y + 0.28 * n.get_noise_2d(x * 1.5 + sd, y * 1.5) + 0.05 * f
			var v := x + 0.28 * n.get_noise_2d(x * 1.5, y * 1.5 + sd)
			var c := base
			match pat:
				1:
					c = base.lerp(second, smoothstep(0.3, 0.42, absf(fposmod(u * 4.2, 1.0) - 0.5)))
				2:
					var s1 := smoothstep(0.28, 0.36, absf(fposmod(u * 3.0, 1.0) - 0.5))
					var s2 := smoothstep(0.28, 0.36, absf(fposmod(v * 3.0, 1.0) - 0.5))
					c = base.lerp(second, (s1 + s2) * 0.42)
				3:
					c = base.lerp(second, 0.3 * f * f + 0.12 * n.get_noise_2d(x * 9.0, y * 9.0))
				4:
					c = base.lerp(second, smoothstep(0.5, 0.56, u) - smoothstep(0.68, 0.74, u))
			var deep := pow(1.0 - f, 1.4)
			c = c.darkened(clampf(0.62 * deep + 0.42 * pow(rho, 5.0), 0.0, 0.85))
			cols.append(c.lightened(0.07 * f * f))
	var nor := PackedVector3Array()
	nor.resize(lit.size())
	var tri := PackedInt32Array()
	for i in rings:
		for j in seg:
			var a := i * seg + j
			var b := i * seg + (j + 1) % seg
			var c := a + seg
			var d := b + seg
			for t in [[a, b, c], [b, d, c]]:
				var fn := (lit[t[2]] - lit[t[0]]).cross(lit[t[1]] - lit[t[0]])
				if fn.z < 0.0:
					fn = -fn
				for k in t:
					nor[k] += fn
				tri.append_array(PackedInt32Array([t[0], t[1], t[2]]))
	var mid := Vector3.ZERO
	for j in seg:
		mid += nor[j] + nor[seg + j]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in shape.size():
		st.set_color(cols[i])
		st.set_normal((mid if i < seg else nor[i]).normalized())
		st.add_vertex(shape[i])
	for k in tri:
		st.add_index(k)
	return st.commit()


## A load lying at the bottom of a round door of radius r. n's origin is the middle of the door, +z out.
static func load_in(n: Node3D, r: float, sd: int, count: int, seg := 40, rings := 18) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 77 + 3
	var lim := r - 0.012
	var keep := func(q: Vector3) -> Vector3:
		var l := Vector2(q.x, q.y).length()
		if l > lim:
			q.x *= lim / l
			q.y *= lim / l
			l = lim
		# under the bulging glass (door_glass below)
		q.z = minf(q.z, 0.008 + BULGE * sqrt(maxf(0.0, 1.0 - (l / r) * (l / r))) * 0.86)
		return q
	for k in count:
		var t := float(k) / maxf(1.0, count - 1)
		var row := k % 3
		var at := Vector3((row - 1) * r * 0.5 + rng.randf_range(-0.03, 0.03), -r * 0.62 + (k / 3) * r * 0.4 + rng.randf_range(-0.02, 0.02) + absf(row - 1) * 0.03, 0.0006 + t * 0.004)
		var rad := Vector2(rng.randf_range(0.42, 0.54), rng.randf_range(0.3, 0.4)) * r
		Mk.part(n, garment(at, rad, rng.randf_range(-1.1, 1.1), WEAR[(sd * 3 + k) % WEAR.size()], float(sd) * 1.7 + k * 2.3, 0.085, 0.42, keep, seg, rings), Vector3.ZERO, mat())


const BULGE := 0.05


## The door's glass, bulging outwards like a bowl. p's origin: the middle of the door, +z out.
static func door_glass(p: Node3D, r: float, z: float) -> void:
	var s := SphereMesh.new()
	s.is_hemisphere = true
	s.radius = r
	s.height = r
	s.radial_segments = 32
	s.rings = 8
	Mk.part(p, s, Vector3(0, 0, z), Mk.glass(Color(0.75, 0.85, 0.95, 0.14)), Vector3(90, 0, 0), Vector3(1, BULGE / r, 1))


## The back of the drum seen through the door: dark steel with rings of small holes.
static func drum_back(p: Node3D, r: float, z: float) -> void:
	if _in == null:
		var holes := ""
		for ring in 6:
			var rr := 26.0 + ring * 17.0
			var cnt := 8 + ring * 7
			for k in cnt:
				var a := TAU * k / cnt + ring * 0.21
				holes += "<circle cx='%.1f' cy='%.1f' r='2.6'/>" % [128.0 + cos(a) * rr, 128.0 + sin(a) * rr]
		var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256'><defs><radialGradient id='g' cx='50%' cy='42%' r='60%'><stop offset='0' stop-color='#7b858e'/><stop offset='0.6' stop-color='#4b545c'/><stop offset='1' stop-color='#171c21'/></radialGradient></defs><rect width='256' height='256' fill='url(#g)'/><g fill='#14181c'>" + holes + "</g><circle cx='128' cy='128' r='13' fill='#5d666e' stroke='#22272c' stroke-width='3'/></svg>"
		_in = Vendor.svg_mat("lw_drum_back", svg, false, 0.4)
		_in.metallic = 0.35
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.001
	m.radial_segments = 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 40
	for j in seg:
		for q in [Vector2.ZERO, Vector2(cos(TAU * (j + 1) / seg), sin(TAU * (j + 1) / seg)), Vector2(cos(TAU * j / seg), sin(TAU * j / seg))]:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2(0.5 + q.x * 0.5, 0.5 - q.y * 0.5))
			st.add_vertex(Vector3(q.x * r, q.y * r, 0))
	Mk.part(p, st.commit(), Vector3(0, 0, z), _in)


## Clothes thrown into a basket w × d (inside), heaped up to about h over the basket's floor.
static func heap(p: Node3D, at: Vector3, w: float, d: float, h: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 31 + 8
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.x = -90.0
	p.add_child(n)
	var keep := func(q: Vector3) -> Vector3:
		return Vector3(clampf(q.x, -w / 2.0, w / 2.0), clampf(q.y, -d / 2.0, d / 2.0), q.z)
	for k in 5:
		var c := Vector3(([-0.2, 0.22, 0.0, -0.16, 0.14][k]) * w, ([-0.24, 0.2, 0.0, 0.26, -0.22][k]) * d, h * (0.28 + 0.09 * k))
		var rad := Vector2(w * rng.randf_range(0.4, 0.5), d * rng.randf_range(0.32, 0.4))
		Mk.part(n, garment(c, rad, rng.randf_range(-1.2, 1.2), WEAR[(sd + k * 3) % WEAR.size()], sd * 2.9 + k * 1.9, h * 0.5, 0.5, keep, 48, 20), Vector3.ZERO, mat())
	# what lies under the top ones
	Mk.box(p, Vector3(w - 0.01, h * 0.3, d - 0.01), at + Vector3(0, h * 0.15, 0), Mk.fabric(Color("#8f8c86")))


## Towels folded in three and stacked: each one a soft slab whose front edge shows its folds.
static func towels(p: Node3D, at: Vector3, cols: Array) -> void:
	var y := 0.0
	var k := 0
	for c in cols:
		var m := Mk.fabric(Color(str(c)))
		var dk := Mk.fabric(Color(str(c)).darkened(0.35))
		var ox := [0.0, 0.006, -0.005, 0.004][k % 4] as float
		for f in 3:
			Mk.soft(p, Vector3(0.3 - f * 0.002, 0.0145, 0.215), at + Vector3(ox, y + 0.0075 + f * 0.013, 0), m, 0.007)
		Mk.box(p, Vector3(0.285, 0.038, 0.2), at + Vector3(ox, y + 0.0205, 0), dk)
		# the woven band near the end
		Mk.box(p, Vector3(0.018, 0.0006, 0.212), at + Vector3(ox - 0.11, y + 0.0413, 0), dk)
		y += 0.0425
		k += 1
