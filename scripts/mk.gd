class_name Mk
extends RefCounted
## Small helpers for building meshes, materials and labels in code.

static var _mats: Dictionary = {}
static var _fuzz: NoiseTexture2D
static var font_b: Font
static var font_r: Font
static var font_pen: Font
## Handwriting (개구체): chalkboards and the developer's room.
static var font_hand: Font
## 1.14.3, shop signs: cut-vinyl lettering (도현), heavy lit letters (검은고딕), hand-painted ones (연성).
static var font_sign: Font
static var font_heavy: Font
static var font_paint: Font
## Pixel font for the machine displays (smooth, for 3D) and for the screen UI (crisp).
static var dot: Font
static var dot_b: Font
static var ui: Font
static var ui_b: Font
## Debug (autotest --ovl): every merged part's world box, so overlaps can be listed.
static var recording := OS.is_debug_build() and OS.get_cmdline_user_args().has("--ovl")
static var rec: Array = []
## 겹친 면 찾기 (tools): 만든 곳을 부품마다 적어 두고, 합치지 않는다
static var tracing := OS.is_debug_build() and OS.get_cmdline_user_args().has("--trace")
## 1.24.1: 그래픽이 보통 · 낮음(휴대폰 기본은 보통)이면 둥근 모양을 덜 잘게 나눈다. 세상을 짓기 전에 main이 정한다
static var lod := 1.0


## 둥글게 나누는 조각 수 (lod가 1보다 작으면 줄이되 lo보다는 적게 하지 않는다)
static func segs(n: int, lo := 8) -> int:
	return n if lod >= 1.0 or n <= lo else maxi(lo, roundi(n * lod))


## 낮음·보통 그래픽에서는 작은 물건을 멀리서 안 그린다: 크기 × K 보다 멀면 숨긴다 (높음은 다 그린다).
## 손으로 정해 둔 거리(visibility_range_end)가 있으면 그대로 둔다. 바뀐 수를 돌려준다
static func far_cull(root: Node, q: int) -> int:
	var k: float = [110.0, 170.0, 0.0][clampi(q, 0, 2)]
	var lo: float = [9.0, 13.0, 0.0][clampi(q, 0, 2)]
	var n := 0
	var st: Array[Node] = [root]
	while not st.is_empty():
		var nd: Node = st.pop_back()
		if nd is SubViewport or nd is CanvasLayer:
			continue
		st.append_array(nd.get_children())
		if not (nd is GeometryInstance3D) or nd is GPUParticles3D or nd is CPUParticles3D:
			continue
		var g := nd as GeometryInstance3D
		# 사람과 군중은 작은 소품의 거리 제한을 적용하지 않는다.
		var keep := g.has_meta("keep_distance")
		if g is MeshInstance3D:
			var mesh := (g as MeshInstance3D).mesh
			keep = keep or (mesh != null and mesh.has_meta("character"))
		if keep:
			if g.has_meta("far"):
				g.visibility_range_end = 0.0
				g.remove_meta("far")
			continue
		var auto := g.has_meta("far")
		if (g.visibility_range_end > 0.0 and not auto) or not g.is_inside_tree():
			continue
		if k <= 0.0:
			if auto:
				g.visibility_range_end = 0.0
				g.remove_meta("far")
			continue
		g.visibility_range_end = maxf(lo, size_of(g) * k)
		g.set_meta("far", true)
		n += 1
	return n


## 물건 크기(대각선, m). 글씨는 글자 수로 어림한다
static func size_of(g: GeometryInstance3D) -> float:
	var sc := g.global_transform.basis.get_scale().abs()
	if g is Label3D:
		var l := g as Label3D
		var lines := l.text.split("\n")
		var w := 0
		for ln in lines:
			w = maxi(w, ln.length())
		var em := l.font_size * l.pixel_size
		return (Vector2(w * em, lines.size() * em * 1.2) * Vector2(sc.x, sc.y)).length()
	return (g.get_aabb().size * sc).length()


static func _src() -> String:
	var out: Array = []
	for bt in Engine.capture_script_backtraces(false):
		for k in bt.get_frame_count():
			var f := bt.get_frame_file(k).get_file()
			if f != "mk.gd":
				out.append("%s:%d" % [f, bt.get_frame_line(k)])
				if out.size() >= 3:
					return "<".join(out)
	return "<".join(out)


static func load_fonts() -> void:
	if font_b != null:
		return
	font_b = load("res://assets/fonts/NanumGothic-Bold.ttf")
	font_r = load("res://assets/fonts/NanumGothic-Regular.ttf")
	font_pen = load("res://assets/fonts/Jua-Regular.ttf")
	font_hand = load("res://assets/fonts/Gaegu-Bold.ttf")
	font_sign = load("res://assets/fonts/DoHyeon-Regular.ttf")
	font_heavy = load("res://assets/fonts/BlackHanSans-Regular.ttf")
	font_paint = load("res://assets/fonts/YeonSung-Regular.ttf")
	# the first two have no middle dot
	font_sign.fallbacks = [font_b]
	font_heavy.fallbacks = [font_b]
	dot = load("res://assets/fonts/Galmuri11.ttf")
	dot_b = load("res://assets/fonts/Galmuri11-Bold.ttf")
	ui = _crisp(dot)
	ui_b = _crisp(dot_b)


static func _crisp(f: Font) -> Font:
	var c: FontFile = (f as FontFile).duplicate()
	c.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	c.hinting = TextServer.HINTING_NONE
	c.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	c.generate_mipmaps = false
	return c


static func mat(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var key := "m%s_%.2f_%.2f" % [c.to_html(), rough, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if rough <= 0.65 and metal < 0.5:
		# painted, lacquered and plastic surfaces get a thin glossy coat
		m.clearcoat_enabled = true
		m.clearcoat = 0.35
		m.clearcoat_roughness = 0.18
	_mats[key] = m
	return m


static func chrome() -> StandardMaterial3D:
	return mat(Color(0.80, 0.82, 0.85), 0.24, 0.9)


static func fuzz() -> NoiseTexture2D:
	if _fuzz == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX
		n.frequency = 0.12
		_fuzz = NoiseTexture2D.new()
		_fuzz.width = 256
		_fuzz.height = 256
		_fuzz.seamless = true
		_fuzz.as_normal_map = true
		_fuzz.bump_strength = 5.0
		_fuzz.noise = n
	return _fuzz


static func fabric(c: Color) -> StandardMaterial3D:
	var key := "f" + c.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.metallic_specular = 0.2
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.3
	m.normal_enabled = true
	m.normal_texture = fuzz()
	m.normal_scale = 0.35
	m.uv1_scale = Vector3(4, 4, 4)
	_mats[key] = m
	return m


static func glow(c: Color, e := 2.0) -> StandardMaterial3D:
	var key := "g%s_%.2f" % [c.to_html(), e]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	_mats[key] = m
	return m


static func glass(c: Color) -> StandardMaterial3D:
	var key := "q" + c.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.roughness = 0.04
	m.metallic_specular = 1.0
	_mats[key] = m
	return m


static func tex_mat(t: Texture2D, rough := 0.7, uv := Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.roughness = rough
	m.uv1_scale = uv
	return m


static func part(parent: Node3D, mesh: Mesh, pos: Vector3, m: Material, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	if tracing:
		mi.set_meta("src", _src())
	return mi


## Boxes get chamfered edges (so their outline catches the light); very thin parts and
## UV-textured ones stay plain.
static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	# 1.26.2: 끝을 거꾸로 준 상자 (크기가 음수)는 면이 뒤집혀 뒤의 판과 깜빡였다 (문화회관 계단 옆 걸레받이)
	if size.x < 0.0 or size.y < 0.0 or size.z < 0.0:
		if recording:
			print("NEG box %s at %s" % [str(size.snapped(Vector3.ONE * 0.001)), str(pos.snapped(Vector3.ONE * 0.001))])
		size = size.abs()
	var thin := minf(size.x, minf(size.y, size.z))
	var bv := bevel_of(thin)
	# 벽 조각 (8–20 cm 두께의 넓은 판)은 모서리를 깎지 않는다: 문 위아래로 이어 붙인 자리에 줄이 보였다 (1.19.0)
	if thin >= 0.08 and thin <= 0.2 and size.y >= 0.5 and size.x * size.y * size.z / thin >= 0.55 and maxf(size.x, size.z) > 0.0 and minf(size.x, size.z) == thin:
		bv = 0.0
	var sm := m as StandardMaterial3D
	var mi: MeshInstance3D
	if bv > 0.0 and (sm == null or sm.albedo_texture == null or sm.uv1_triplanar):
		mi = part(parent, bevel_box(size, bv), pos, m, rot)
	else:
		var b := BoxMesh.new()
		b.size = size
		mi = part(parent, b, pos, m, rot)
	mi.set_meta("box", true)
	return mi


## Edge size for a part whose thinnest side is t (0: too thin, keep it sharp).
static func bevel_of(t: float) -> float:
	if t < 0.012:
		return 0.0
	return minf(t * 0.18, 0.012)


static var _bev: Dictionary = {}


static func bevel_box(size: Vector3, bv: float) -> ArrayMesh:
	var key := "b%.4f,%.4f,%.4f,%.4f" % [size.x, size.y, size.z, bv]
	if _bev.has(key):
		return _bev[key]
	if _bev_ref.is_empty():
		_bevel_ref()
	# every bevelled box is the same pattern of corners: h (the outer size) or i (inside the bevel) on each axis
	var h := size / 2.0
	var i := h - Vector3(bv, bv, bv)
	var s := size.max(Vector3(0.001, 0.001, 0.001))
	var outer: PackedVector3Array = _bev_ref[1]
	var inner: PackedVector3Array = _bev_ref[2]
	var ax: PackedByteArray = _bev_ref[3]
	var n := outer.size()
	var vs := PackedVector3Array()
	var uv := PackedVector2Array()
	vs.resize(n)
	uv.resize(n)
	for k in n:
		var p := outer[k] * h + inner[k] * i
		vs[k] = p
		var a := ax[k]
		uv[k] = Vector2(p.z / s.z + 0.5, 0.5 - p.y / s.y) if a == 0 else (Vector2(p.x / s.x + 0.5, p.z / s.z + 0.5) if a == 1 else Vector2(p.x / s.x + 0.5, 0.5 - p.y / s.y))
	var arr: Array = (_bev_ref[0] as Array).duplicate()
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uv
	_bev[key] = from_arrays(arr)
	return _bev[key]


## 1.23.0: a mesh from ready arrays; they are kept for Mk.merge (reading them back from the graphics card was
## what made the game slow to start).
static func from_arrays(arr: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_arr[mesh] = arr
	return mesh


static var _arr := {}
## [배열, 바깥 크기를 따르는 부호, 안쪽 크기를 따르는 부호, 그림 좌표의 축]
static var _bev_ref: Array = []


static var _unit: Array = []

static func arrays_of(mesh: Mesh) -> Array:
	if mesh is BoxMesh:
		# every sharp box is the unit box stretched
		if _unit.is_empty():
			_unit = BoxMesh.new().get_mesh_arrays()
		var arr := _unit.duplicate()
		arr[Mesh.ARRAY_VERTEX] = Transform3D(Basis.from_scale((mesh as BoxMesh).size), Vector3.ZERO) * (_unit[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		return arr
	if not _arr.has(mesh):
		_arr[mesh] = (mesh as PrimitiveMesh).get_mesh_arrays() if mesh is PrimitiveMesh else mesh.surface_get_arrays(0)
	return _arr[mesh]


## After the shop is built: the kept arrays are not needed any more.
static func drop_arrays() -> void:
	_arr.clear()


static func _bevel_ref() -> void:
	const bv := 0.1
	const size := Vector3.ONE
	var h := size / 2.0
	var i := h - Vector3(bv, bv, bv)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var q: Array = []
			for c in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var p := Vector3.ZERO
				p[ax] = sg * h[ax]
				p[u] = float(c[0]) * i[u]
				p[v] = float(c[1]) * i[v]
				q.append(p)
			_quad(st, q, n, size)
		for su in [-1.0, 1.0]:
			for sv in [-1.0, 1.0]:
				var a := Vector3.ZERO
				var b := Vector3.ZERO
				var c2 := Vector3.ZERO
				var d := Vector3.ZERO
				a[ax] = -i[ax]
				b[ax] = i[ax]
				c2[ax] = i[ax]
				d[ax] = -i[ax]
				a[u] = su * h[u]
				a[v] = sv * i[v]
				b[u] = su * h[u]
				b[v] = sv * i[v]
				c2[u] = su * i[u]
				c2[v] = sv * h[v]
				d[u] = su * i[u]
				d[v] = sv * h[v]
				var en := Vector3.ZERO
				en[u] = su
				en[v] = sv
				_quad(st, [a, b, c2, d], en.normalized(), size)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_tri(st, Vector3(sx * h.x, sy * i.y, sz * i.z), Vector3(sx * i.x, sy * h.y, sz * i.z), Vector3(sx * i.x, sy * i.y, sz * h.z), Vector3(sx, sy, sz).normalized(), size)
	st.generate_tangents()
	var arr := st.commit_to_arrays()
	var outer := PackedVector3Array()
	var inner := PackedVector3Array()
	var axs := PackedByteArray()
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for p: Vector3 in arr[Mesh.ARRAY_VERTEX]:
		var o := Vector3.ZERO
		var q := Vector3.ZERO
		for k in 3:
			if absf(p[k]) > 0.45:
				o[k] = signf(p[k])
			else:
				q[k] = signf(p[k])
		var an := ns[outer.size()].abs()
		axs.append(0 if an.x >= an.y - 0.001 and an.x >= an.z - 0.001 else (1 if an.y >= an.z - 0.001 else 2))
		outer.append(o)
		inner.append(q)
	_bev_ref = [arr, outer, inner, axs]


## A soft box: edges rounded with radius r, faces that can puff out a little (cushions, moulded
## cabinets, pillows). Cached by size. steps/mids: rows round each edge and across the middle
## (fewer for things there are hundreds of, like theatre seats).
static func soft_mesh(size: Vector3, r: float, puff := 0.0, steps := 4, mids := 5) -> ArrayMesh:
	if lod < 1.0 and steps >= 3:
		steps -= 1
	var key := "s%.4f,%.4f,%.4f,%.4f,%.4f" % [size.x, size.y, size.z, r, puff]
	if steps != 4 or mids != 5:
		key += ",%d,%d" % [steps, mids]
	if _bev.has(key):
		return _bev[key]
	var h := size / 2.0
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.98)
	var ins := h - Vector3.ONE * r
	var cs: Array = []
	var da := 45.0 / (steps - 1)
	for ax in 3:
		var a: Array = []
		for k in steps:
			a.append(-(ins[ax] + r * tan(deg_to_rad(45.0 - da * k))))
		for k in mids:
			a.append(-ins[ax] + 2.0 * ins[ax] * (k + 1) / float(mids + 1))
		for k in steps:
			a.append(ins[ax] + r * tan(deg_to_rad(da * k)))
		cs.append(a)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vi := 0
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		var cu: Array = cs[u]
		var cv: Array = cs[v]
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var start := vi
			for j in cv.size():
				for i in cu.size():
					var p := Vector3.ZERO
					p[ax] = sg * h[ax]
					p[u] = float(cu[i])
					p[v] = float(cv[j])
					var q := p.clamp(-ins, ins)
					var d := p - q
					var pos := q + d.normalized() * r if d.length() > 0.000001 else p
					var nrm := d.normalized() if d.length() > 0.000001 else n
					if puff != 0.0:
						var fu := clampf(absf(p[u]) / h[u], 0.0, 1.0)
						var fv := clampf(absf(p[v]) / h[v], 0.0, 1.0)
						pos[ax] += sg * puff * (1.0 - fu * fu) * (1.0 - fv * fv)
						if d.length() <= 0.000001:
							var g := Vector3.ZERO
							g[u] = -2.0 * p[u] / (h[u] * h[u]) * puff * (1.0 - fv * fv)
							g[v] = -2.0 * p[v] / (h[v] * h[v]) * puff * (1.0 - fu * fu)
							nrm = (n - g).normalized()
					st.set_normal(nrm)
					st.set_uv(Vector2(p[u], p[v]) * 2.0)
					st.add_vertex(pos)
					vi += 1
			var nu := cu.size()
			for j in cv.size() - 1:
				for i in nu - 1:
					var a0 := start + j * nu + i
					var tri := [[a0, a0 + 1, a0 + nu + 1], [a0, a0 + nu + 1, a0 + nu]]
					for t in tri:
						st.add_index(t[0])
						st.add_index(t[2] if sg > 0.0 else t[1])
						st.add_index(t[1] if sg > 0.0 else t[2])
	st.generate_tangents()
	_bev[key] = from_arrays(st.commit_to_arrays())
	return _bev[key]


static func soft(parent: Node3D, size: Vector3, pos: Vector3, m: Material, r := 0.02, rot := Vector3.ZERO, puff := 0.0) -> MeshInstance3D:
	return part(parent, soft_mesh(size, r, puff), pos, m, rot)


## A pillow: two puffed faces t thick in the middle that meet in a seam all round (w wide, h high,
## facing +z), the corners pulled into soft points.
static func pillow_mesh(w: float, h: float, t: float) -> ArrayMesh:
	var key := "p%.4f,%.4f,%.4f" % [w, h, t]
	if _bev.has(key):
		return _bev[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 18
	var ny := 12
	for s in [1.0, -1.0]:
		var start: int = 0 if s > 0.0 else (nx + 1) * (ny + 1)
		for j in ny + 1:
			for i in nx + 1:
				var p := pillow_pt(w, h, t, -1.0 + 2.0 * i / nx, -1.0 + 2.0 * j / ny, s)
				st.set_uv(Vector2(p.x, p.y) * 4.0)
				st.add_vertex(p)
		for j in ny:
			for i in nx:
				var a0 := start + j * (nx + 1) + i
				var tri := [[a0, a0 + 1, a0 + nx + 2], [a0, a0 + nx + 2, a0 + nx + 1]]
				for tr in tri:
					st.add_index(tr[0])
					st.add_index(tr[2] if s > 0.0 else tr[1])
					st.add_index(tr[1] if s > 0.0 else tr[2])
	st.generate_normals()
	st.generate_tangents()
	_bev[key] = from_arrays(st.commit_to_arrays())
	return _bev[key]


static func pillow_pt(w: float, h: float, t: float, u: float, v: float, s := 1.0) -> Vector3:
	var x := w * 0.5 * u * (1.0 - 0.07 * (1.0 - v * v))
	var y := h * 0.5 * v * (1.0 - 0.1 * (1.0 - u * u))
	var z := s * t * 0.5 * pow(maxf(0.0, (1.0 - pow(absf(u), 4.0)) * (1.0 - pow(absf(v), 4.0))), 0.45)
	return Vector3(x, y, z)


## A round tube through the points (closed: back to the first), for seams, piping and wires.
static func tube(parent: Node3D, pts: Array, r: float, m: Material, closed := false) -> MeshInstance3D:
	var n := pts.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := Vector3.ZERO
	for i in n:
		var a: Vector3 = pts[(i - 1 + n) % n] if (closed or i > 0) else pts[i]
		var b: Vector3 = pts[(i + 1) % n] if (closed or i < n - 1) else pts[i]
		var tan := (b - a).normalized()
		if side == Vector3.ZERO:
			side = tan.cross(Vector3.UP if absf(tan.y) < 0.9 else Vector3.RIGHT).normalized()
		side = (side - tan * side.dot(tan)).normalized()
		var up := tan.cross(side)
		for k in 6:
			var an := TAU * k / 6.0
			st.add_vertex((pts[i] as Vector3) + (side * cos(an) + up * sin(an)) * r)
	var segs := n if closed else n - 1
	for i in segs:
		var i2 := (i + 1) % n
		for k in 6:
			var a := i * 6 + k
			var b := i * 6 + (k + 1) % 6
			var c := i2 * 6 + (k + 1) % 6
			var d := i2 * 6 + k
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(a)
			st.add_index(c)
			st.add_index(d)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = from_arrays(st.commit_to_arrays())
	mi.material_override = both_sides(m) if m is StandardMaterial3D else m
	parent.add_child(mi)
	return mi


static var _both := {}

## The same material seen from both sides: one copy for each material (1.23.0; every tube had a copy of its
## own, so a merged thing full of wires was drawn in hundreds of pieces).
static func both_sides(m: StandardMaterial3D) -> StandardMaterial3D:
	var id := m.get_instance_id()
	if not _both.has(id):
		var t := m.duplicate() as StandardMaterial3D
		t.cull_mode = BaseMaterial3D.CULL_DISABLED
		_both[id] = [m, t]
	return _both[id][1]


static func _quad(st: SurfaceTool, q: Array, n: Vector3, size: Vector3) -> void:
	_tri(st, q[0], q[1], q[2], n, size)
	_tri(st, q[0], q[2], q[3], n, size)


## One flat triangle; Godot's front faces wind clockwise.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, size: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for p in [a, b, c]:
		st.set_normal(n)
		st.set_uv(_box_uv(p, n, size))
		st.add_vertex(p)


static func _box_uv(p: Vector3, n: Vector3, size: Vector3) -> Vector2:
	var s := size.max(Vector3(0.001, 0.001, 0.001))
	var an := n.abs()
	if an.x >= an.y and an.x >= an.z:
		return Vector2(p.z / s.z + 0.5, 0.5 - p.y / s.y)
	if an.y >= an.z:
		return Vector2(p.x / s.x + 0.5, p.z / s.z + 0.5)
	return Vector2(p.x / s.x + 0.5, 0.5 - p.y / s.y)


## A cylinder (or tapered one) with chamfered rims.
static func bevel_cyl(rt: float, rb: float, h: float, bv: float, seg: int) -> ArrayMesh:
	var key := "c%.4f,%.4f,%.4f,%.4f,%d" % [rt, rb, h, bv, seg]
	if _bev.has(key):
		return _bev[key]
	var hh := h / 2.0
	var prof: Array = [Vector2(0.0, hh), Vector2(rt - bv, hh), Vector2(rt, hh - bv), Vector2(rb, -hh + bv), Vector2(rb - bv, -hh), Vector2(0.0, -hh)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in prof.size() - 1:
		var p0: Vector2 = prof[k]
		var p1: Vector2 = prof[k + 1]
		var d := (p1 - p0).normalized()
		var n2 := Vector2(-d.y, d.x)
		for s in seg:
			var a0 := TAU * s / seg
			var a1 := TAU * (s + 1) / seg
			var am := (a0 + a1) / 2.0
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v01 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v10 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			var n0 := Vector3(cos(a0) * n2.x, n2.y, sin(a0) * n2.x)
			var n1 := Vector3(cos(a1) * n2.x, n2.y, sin(a1) * n2.x)
			var fn := Vector3(cos(am) * n2.x, n2.y, sin(am) * n2.x)
			var u0 := float(s) / seg
			var u1 := float(s + 1) / seg
			var w0 := float(k) / (prof.size() - 1)
			var w1 := float(k + 1) / (prof.size() - 1)
			_tri_n(st, [v00, v10, v11], [n0, n0, n1], [Vector2(u0, w0), Vector2(u0, w1), Vector2(u1, w1)], fn)
			_tri_n(st, [v00, v11, v01], [n0, n1, n1], [Vector2(u0, w0), Vector2(u1, w1), Vector2(u1, w0)], fn)
	st.generate_tangents()
	_bev[key] = from_arrays(st.commit_to_arrays())
	return _bev[key]


static func _tri_n(st: SurfaceTool, ps: Array, ns: Array, uvs: Array, fn: Vector3) -> void:
	var order := [0, 1, 2]
	if ((ps[1] as Vector3) - (ps[0] as Vector3)).cross((ps[2] as Vector3) - (ps[0] as Vector3)).dot(fn) > 0.0:
		order = [0, 2, 1]
	for j in order:
		st.set_normal(ns[j])
		st.set_uv(uvs[j])
		st.add_vertex(ps[j])


## A reflection probe filling a room, so glossy surfaces show the room around them.
static func probe(parent: Node3D, center: Vector3, size: Vector3) -> ReflectionProbe:
	var rp := ReflectionProbe.new()
	rp.size = size
	rp.position = center
	rp.box_projection = true
	rp.interior = true
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.intensity = 0.85
	parent.add_child(rp)
	return rp


static func cyl(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, r2 := -1.0, seg := 28) -> MeshInstance3D:
	seg = segs(seg)
	var rb := r if r2 < 0.0 else r2
	var bv := bevel_of(minf(minf(r, rb), h))
	var sm := m as StandardMaterial3D
	if bv > 0.0 and (sm == null or sm.albedo_texture == null or sm.uv1_triplanar):
		return part(parent, bevel_cyl(r, rb, h, minf(bv, 0.008), seg), pos, m, rot)
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r if r2 < 0.0 else r2
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return part(parent, c, pos, m, rot)


static func cone(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = segs(18)
	c.rings = 2
	return part(parent, c, pos, m, rot)


static func sph(parent: Node3D, r: float, pos: Vector3, m: Material, scl := Vector3.ONE, seg := 22) -> MeshInstance3D:
	seg = segs(seg)
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = int(seg / 2.0)
	return part(parent, s, pos, m, Vector3.ZERO, scl)


static func cap(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = segs(16)
	c.rings = 6 if lod >= 1.0 else 4
	return part(parent, c, pos, m, rot)


## Turns a node so its local +Y points along d (keeps its scale).
static func aim_y(n: Node3D, d: Vector3) -> void:
	var s := n.scale
	n.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(s)


## Turns a node so its local +Z points along d, then rolls it around that axis.
static func aim_z(n: Node3D, d: Vector3, roll := 0.0) -> void:
	var s := n.scale
	n.basis = Basis(Quaternion(Vector3.BACK, d.normalized())) * Basis(Vector3.BACK, deg_to_rad(roll)) * Basis.from_scale(s)


## 1.14.2: the sign font (font_pen) is 주아, an even round hand, in place of the quick pen. It runs about a
## third wider, so it is set this much smaller wherever the old pen sizes were tuned to fit.
const PEN_K := 0.76


static func label(parent: Node3D, text: String, pos: Vector3, px: int, c: Color, f: Font = null, ps := 0.0005) -> Label3D:
	load_fonts()
	var l := Label3D.new()
	# an empty line keeps its height only with something on it
	l.text = text.replace("\n\n", "\n \n").replace("\n\n", "\n \n")
	l.font = f if f != null else font_b
	l.font_size = int(px * PEN_K) if f != null and f == font_pen else px
	l.pixel_size = ps
	l.modulate = c
	l.outline_size = 0
	l.position = pos
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(l)
	return l


static func solid(parent: Node3D, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = pos
	sb.rotation_degrees = rot
	parent.add_child(sb)
	return sb


## Many meshes of one material put together into one surface. The points and directions are moved whole arrays
## at a time (1.23.0, about ten times as fast as SurfaceTool.append_from, which reads each mesh back from the card).
class Batch:
	var m: Material
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ix := PackedInt32Array()
	static var line := PackedInt32Array()

	func _init(mat_: Material) -> void:
		m = mat_

	## Tangents matter only where a normal map is wrapped by the mesh's own coordinates.
	static func bent(mat_: Material) -> bool:
		var b := mat_ as BaseMaterial3D
		return b == null or b.anisotropy_enabled or (b.normal_enabled and not b.uv1_triplanar)

	## Which arrays there are: only meshes with the same ones go into one surface.
	static func kind(arr: Array, mat_: Material) -> int:
		return (1 if arr[Mesh.ARRAY_NORMAL] != null else 0) | (2 if arr[Mesh.ARRAY_TANGENT] != null and bent(mat_) else 0) \
			| (4 if arr[Mesh.ARRAY_COLOR] != null else 0) | (8 if arr[Mesh.ARRAY_TEX_UV] != null else 0) | (16 if arr[Mesh.ARRAY_TEX_UV2] != null else 0)

	static func upto(k: int) -> void:
		var had := line.size()
		if had < k:
			line.resize(maxi(k, had * 2))
			for i in range(had, line.size()):
				line[i] = i

	## paint: 알파가 0이 아니면 꼭짓점마다 이 색을 칠하고 UV는 버린다 (Mk.paint_of 재질용)
	func add(arr: Array, xf: Transform3D, paint := Color(0, 0, 0, 0)) -> void:
		var base := v.size()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var painted := paint.a > 0.0
		var plain := xf.basis == Basis.IDENTITY
		v.append_array(xf * vs)
		var det := xf.basis.determinant()
		if arr[Mesh.ARRAY_NORMAL] != null:
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			n.append_array(ns if plain else Transform3D(xf.basis.inverse().transposed() if absf(det) > 1e-9 else xf.basis, Vector3.ZERO) * ns)
		if arr[Mesh.ARRAY_TANGENT] != null and bent(m):
			var ts: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			if plain:
				t.append_array(ts)
			else:
				for k in range(0, ts.size(), 4):
					var d := (xf.basis * Vector3(ts[k], ts[k + 1], ts[k + 2])).normalized()
					t.append(d.x)
					t.append(d.y)
					t.append(d.z)
					t.append(ts[k + 3])
		if painted:
			var cs := PackedColorArray()
			cs.resize(vs.size())
			cs.fill(paint)
			c.append_array(cs)
		else:
			if arr[Mesh.ARRAY_COLOR] != null:
				c.append_array(arr[Mesh.ARRAY_COLOR])
			if arr[Mesh.ARRAY_TEX_UV] != null:
				u.append_array(arr[Mesh.ARRAY_TEX_UV])
			if arr[Mesh.ARRAY_TEX_UV2] != null:
				u2.append_array(arr[Mesh.ARRAY_TEX_UV2])
		if arr[Mesh.ARRAY_INDEX] == null or (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			if not ix.is_empty():
				upto(v.size())
				ix.append_array(line.slice(base, v.size()))
			return
		if ix.is_empty() and base > 0:
			upto(base)
			ix.append_array(line.slice(0, base))
		var src: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if base == 0:
			ix.append_array(src)
			return
		var at := ix.size()
		ix.resize(at + src.size())
		for k in src.size():
			ix[at + k] = src[k] + base

	func put(am: ArrayMesh) -> void:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		if not n.is_empty():
			arr[Mesh.ARRAY_NORMAL] = n
		if not t.is_empty():
			arr[Mesh.ARRAY_TANGENT] = t
		if not c.is_empty():
			arr[Mesh.ARRAY_COLOR] = c
		if not u.is_empty():
			arr[Mesh.ARRAY_TEX_UV] = u
		if not u2.is_empty():
			arr[Mesh.ARRAY_TEX_UV2] = u2
		if not ix.is_empty():
			arr[Mesh.ARRAY_INDEX] = ix
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, m)


static var _paint := {}
static var _no_paint := OS.is_debug_build() and OS.get_cmdline_user_args().has("--nopaint")  # 사진 비교용


## Mk.mat()이 만든 바로 그 (같이 쓰는) 재질이면 꼭짓점 색으로 그릴 재질을 준다. 복사해서 고친 재질은 null.
## 같이 쓰는 재질은 아무도 고치지 않으니, 색을 꼭짓점에 옮겨도 모양이 같다
static func paint_of(m: Material) -> StandardMaterial3D:
	var sm := m as StandardMaterial3D
	if _no_paint or sm == null or sm.emission_enabled or sm.albedo_texture != null or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.albedo_color.a <= 0.0:
		return null
	if _mats.get("m%s_%.2f_%.2f" % [sm.albedo_color.to_html(), sm.roughness, sm.metallic]) != sm:
		return null
	var pk := "%.2f_%.2f" % [sm.roughness, sm.metallic]
	if not _paint.has(pk):
		var p := sm.duplicate() as StandardMaterial3D
		p.albedo_color = Color.WHITE
		p.vertex_color_use_as_albedo = true
		p.vertex_color_is_srgb = true
		_paint[pk] = p
	return _paint[pk]


## Merges every MeshInstance3D under root into one mesh (one surface per material).
static func merge(root: Node3D) -> MeshInstance3D:
	var groups := {}
	var kids: Array = []
	_collect(root, Transform3D.IDENTITY, kids)
	if tracing:
		var none := MeshInstance3D.new()
		root.add_child(none)
		return none
	var t0 := Time.get_ticks_usec()
	if not unfight_off:
		_unfight(kids)
	unfight_us += Time.get_ticks_usec() - t0
	for k in kids:
		var mi: MeshInstance3D = k[0]
		var m: Material = mi.material_override
		var arr := arrays_of(mi.mesh)
		var p := paint_of(m)
		if p != null:
			# 1.24.1: 같이 쓰는 단색 재질은 색을 꼭짓점에 칠해서, 거칠기·금속감이 같은 것끼리 한 번에 그린다
			var id := "p%d:%d" % [p.get_instance_id(), 1 if arr[Mesh.ARRAY_NORMAL] != null else 0]
			if not groups.has(id):
				groups[id] = Batch.new(p)
			(groups[id] as Batch).add(arr, k[1], (m as StandardMaterial3D).albedo_color)
			continue
		var id := "%d:%d" % [m.get_instance_id(), Batch.kind(arr, m)]
		if not groups.has(id):
			groups[id] = Batch.new(m)
		(groups[id] as Batch).add(arr, k[1])
	if recording:
		var w := world_of(root)
		for k in kids:
			var mi: MeshInstance3D = k[0]
			var sm := mi.material_override as BaseMaterial3D
			var wt := w * (k[1] as Transform3D)
			rec.append([wt * mi.get_aabb(), sm.albedo_color.to_html(false) if sm != null else "?", str(mi.mesh.get_class()) if not mi.has_meta("box") else "box", false, mi.get_aabb().get_volume() * absf(wt.basis.determinant())])
	for i in range(kids.size() - 1, -1, -1):
		(kids[i][0] as Node).free()
	var am := ArrayMesh.new()
	for id in groups:
		(groups[id] as Batch).put(am)
	merge_us += Time.get_ticks_usec() - t0
	var out := MeshInstance3D.new()
	out.mesh = am
	root.add_child(out)
	return out


## 1.26.2: 합치는 상자 가운데 색이 다른 둘이 같은 평면에 같은 쪽을 보는 면을 겹쳐 가지면 (벽 위 띠,
## 판에 박은 줄 같은 것) 화면에서 서로 깜빡인다. 그 면을 가진 두꺼운 쪽 상자의 면만 FIGHT_D 안으로
## 들여서 얇은 쪽이 앞에 보이게 한다. 바로 선 상자 (돌려도 90도씩)만 본다.
const FIGHT_D := 0.0013
static var unfight_n := 0
static var unfight_us := 0
static var merge_us := 0
static var unfight_off := OS.get_cmdline_user_args().has("--nounfight")


static func _unfight(kids: Array) -> void:
	var bbs: Array[AABB] = []
	var mats: Array = []
	var who: PackedInt32Array = []
	for i in kids.size():
		var mi: MeshInstance3D = kids[i][0]
		if not mi.has_meta("box"):
			continue
		var t: Transform3D = kids[i][1]
		var la := mi.get_aabb()
		var bb := t * la
		var v := la.get_volume() * absf(t.basis.determinant())
		if v <= 0.0 or absf(bb.get_volume() - v) > v * 0.002:
			continue
		bbs.append(bb)
		mats.append(mi.material_override)
		who.append(i)
	if bbs.size() < 2:
		return
	# 면마다 평면 칸 (축 · 쪽 · 0.6 mm 칸)에 넣고, 같은 칸과 옆 칸끼리만 본다
	# 면마다 열쇠 (0.6 mm 평면 칸 * 8 + 축 * 2 + 쪽)와 상자 번호를 한 정수에 담아 엔진이 정렬한다.
	# 같은 열쇠 줄과 바로 다음 칸 줄끼리만 견준다.
	var keys := PackedInt64Array()
	keys.resize(bbs.size() * 6)
	var n := 0
	for b in bbs.size():
		var bb: AABB = bbs[b]
		var p0 := bb.position
		var p1 := bb.end
		for ax in 3:
			keys[n] = ((floori(p0[ax] / 0.0006) * 8 + ax * 2) << 20) | b
			keys[n + 1] = ((floori(p1[ax] / 0.0006) * 8 + ax * 2 + 1) << 20) | b
			n += 2
	keys.sort()
	var cut := {}
	var lst: Array[int] = []
	var i := 0
	var m := keys.size()
	while i < m:
		var key := keys[i] >> 20
		var j := i
		while j < m and keys[j] >> 20 == key:
			j += 1
		# 바로 다음 칸 (같은 축 · 쪽) 줄: 사이에 다른 축 열쇠가 끼므로 찾아서
		var s1 := keys.bsearch((key + 8) << 20)
		var e1 := s1
		while e1 < m and keys[e1] >> 20 == key + 8:
			e1 += 1
		if j - i + e1 - s1 < 2:
			i = j
			continue
		lst.clear()
		for q in range(i, j):
			lst.append(keys[q] & 0xFFFFF)
		for q in range(s1, e1):
			lst.append(keys[q] & 0xFFFFF)
		i = j
		var ax := (key & 7) >> 1
		var sd := key & 1
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		# 많으면 u로 줄 세워 겹치는 것끼리만
		var big := lst.size() > 16
		if big:
			lst.sort_custom(func(p: int, q: int) -> bool: return bbs[p].position[u] < bbs[q].position[u])
		for p in lst.size():
			var ia: int = lst[p]
			var a: AABB = bbs[ia]
			for q in range(p + 1, lst.size()):
				var ic: int = lst[q]
				var c: AABB = bbs[ic]
				if big and c.position[u] >= a.end[u] - 0.004:
					break
				if ic == ia:
					continue
				if minf(a.end[u], c.end[u]) - maxf(a.position[u], c.position[u]) <= 0.004 or minf(a.end[w], c.end[w]) - maxf(a.position[w], c.position[w]) <= 0.004:
					continue
				var fa: float = a.end[ax] if sd == 1 else a.position[ax]
				var fc: float = c.end[ax] if sd == 1 else c.position[ax]
				if absf(fa - fc) >= 0.0006:
					continue
				var ma: Material = mats[ia]
				var mb: Material = mats[ic]
				if ma == mb:
					continue
				var sa := ma as StandardMaterial3D
				var sb := mb as StandardMaterial3D
				if sa != null and sb != null and sa.albedo_color.is_equal_approx(sb.albedo_color) and sa.albedo_texture == sb.albedo_texture:
					continue
				# 두꺼운 쪽 (같으면 면이 넓은 쪽)을 들인다
				var ta := a.size[ax]
				var tc := c.size[ax]
				var pick_a := ta > tc + 0.0001 or (absf(ta - tc) <= 0.0001 and a.size[u] * a.size[w] >= c.size[u] * c.size[w])
				if (ta if pick_a else tc) < FIGHT_D * 4.0:
					continue
				cut[Vector2i(who[ia] if pick_a else who[ic], ax * 2 + sd)] = true
	for key: Vector2i in cut:
		var k: Array = kids[key.x]
		var mi: MeshInstance3D = k[0]
		var t: Transform3D = k[1]
		var ax := key.y / 2
		var sd := key.y % 2
		var la := mi.get_aabb()
		# 이 세계 축을 맡은 상자의 축
		var j := 0
		var best := 0.0
		for q in 3:
			var col: Vector3 = t.basis[q]
			if absf(col[ax]) > best:
				best = absf(col[ax])
				j = q
		var len_w := la.size[j] * best
		if len_w <= FIGHT_D * 2.0:
			continue
		var f := (len_w - FIGHT_D) / len_w
		# 상자는 가운데가 원점이라 늘리면 양쪽이 같이 줄어든다: 남길 쪽으로 반만큼 민다
		var mid_l := la.get_center()[j]
		t.basis[j] = t.basis[j] * f
		var shift := Vector3.ZERO
		shift[ax] = (FIGHT_D / 2.0) * (-1.0 if sd == 1 else 1.0)
		t.origin += shift + (t.basis[j] / f - t.basis[j]) * mid_l
		k[1] = t
		unfight_n += 1


## A node's world transform from its parents, in the tree or not.
static func world_of(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


static func _collect(n: Node3D, xf: Transform3D, out: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override != null:
			out.append([c, xf * (c as Node3D).transform])
		elif c is Node3D and not (c is Label3D):
			_collect(c, xf * (c as Node3D).transform, out)


## Checker tiles with grout lines.
static func tiles(a: Color, b: Color, grout: Color, px := 256) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var cell := int(px / 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in px:
		for x in px:
			var cx := int(x / float(cell))
			var cy := int(y / float(cell))
			var col := a if (cx + cy) % 2 == 0 else b
			var gx := x % cell
			var gy := y % cell
			if gx < 2 or gy < 2:
				col = grout
			else:
				col = col.lightened(rng.randf_range(-0.02, 0.02))
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Plain colour with round dots, used for the back panel inside a machine.
static func dots(base: Color, dot: Color, px := 256) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	img.fill(base)
	var step := 64
	for row in 5:
		for col in 5:
			var cx := col * step + (32 if row % 2 == 1 else 0)
			var cy := row * step
			for y in range(cy - 9, cy + 10):
				for x in range(cx - 9, cx + 10):
					if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= 72:
						img.set_pixel(posmod(x, px), posmod(y, px), dot)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
