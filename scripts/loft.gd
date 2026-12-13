class_name Loft
extends RefCounted
## 1.14.4: surfaces stretched over rings of points (sinks, baskets, stools, anything with round corners
## and a taper), and signs whose words always fit the board they are on.


## A rectangle with round corners as a ring at height y: half sizes a (x) and b (z), corner radius r,
## n steps a corner. Every ring of one skin needs the same n.
static func rr(a: float, b: float, r: float, y: float, n := 5, c := Vector2.ZERO) -> PackedVector3Array:
	var out := PackedVector3Array()
	r = minf(r, minf(a, b))
	for k in 4:
		var mx := (a - r) * (1.0 if k == 0 or k == 3 else -1.0)
		var mz := (b - r) * (1.0 if k < 2 else -1.0)
		for i in n + 1:
			var t := (k + float(i) / n) * PI / 2.0
			out.append(Vector3(c.x + mx + cos(t) * r, y, c.y + mz + sin(t) * r))
	return out


## A ring shrunk to one point, to close an end: count as many as the rings have.
static func pt(p: Vector3, count: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in count:
		out.append(p)
	return out


## The surface through the rings in order. Going up on the outside shows outwards; going down, inwards.
## sharp: the rings where the surface has an edge (the others are smoothed over).
static func skin(rings: Array, sharp: Array = [], closed := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := 0
	for i in rings.size() - 1:
		if sharp.has(i):
			g += 1
		st.set_smooth_group(g)
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var n := r0.size()
		for j in (n if closed else n - 1):
			var k := (j + 1) % n
			for tri in [[r0[j], r0[k], r1[j]], [r0[k], r1[k], r1[j]]]:
				var a: Vector3 = tri[0]
				var b: Vector3 = tri[1]
				var c: Vector3 = tri[2]
				if (b - a).cross(c - a).length() < 1e-10:
					continue
				for v: Vector3 in [a, b, c]:
					st.set_uv(Vector2(v.x, v.z))
					st.add_vertex(v)
	st.generate_normals()
	st.index()
	return st.commit()


## n places spread evenly along a ring: [point, the way the ring runs there].
static func along(ring: PackedVector3Array, n: int) -> Array:
	var len_all := 0.0
	var m := ring.size()
	for i in m:
		len_all += ring[i].distance_to(ring[(i + 1) % m])
	var out: Array = []
	var i := 0
	var gone := 0.0
	for k in n:
		var want := len_all * (k + 0.5) / n
		while gone + ring[i % m].distance_to(ring[(i + 1) % m]) < want:
			gone += ring[i % m].distance_to(ring[(i + 1) % m])
			i += 1
		var a := ring[i % m]
		var b := ring[(i + 1) % m]
		out.append([a.lerp(b, (want - gone) / maxf(a.distance_to(b), 0.00001)), (b - a).normalized()])
	return out


## Words that fit w x h on their board whatever they say; the size is taken from the font itself.
static func text(p: Node3D, txt: String, at: Vector3, w: float, h: float, col: Color, f: Font = null, yaw := 0.0, lit := true) -> Label3D:
	Mk.load_fonts()
	var ff := f if f != null else Mk.font_b
	var px := 72
	var lines := txt.split("\n")
	var tw := 1.0
	for l in lines:
		tw = maxf(tw, ff.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var th := (ff.get_ascent(px) + ff.get_descent(px)) * lines.size()
	var l3 := Label3D.new()
	l3.text = txt
	l3.font = ff
	l3.font_size = px
	l3.pixel_size = minf(w / tw, h / th)
	l3.modulate = col
	l3.outline_size = 0
	l3.position = at
	l3.rotation_degrees.y = yaw
	l3.double_sided = false
	l3.shaded = lit
	l3.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.add_child(l3)
	return l3
