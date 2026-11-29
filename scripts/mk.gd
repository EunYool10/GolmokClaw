class_name Mk
extends RefCounted
## Small helpers for building meshes, materials and labels in code.

static var _mats: Dictionary = {}
static var _fuzz: NoiseTexture2D
static var font_b: Font
static var font_r: Font
static var font_pen: Font
## Pixel font for the machine displays (smooth, for 3D) and for the screen UI (crisp).
static var dot: Font
static var dot_b: Font
static var ui: Font
static var ui_b: Font


static func load_fonts() -> void:
	if font_b != null:
		return
	font_b = load("res://assets/fonts/NanumGothic-Bold.ttf")
	font_r = load("res://assets/fonts/NanumGothic-Regular.ttf")
	font_pen = load("res://assets/fonts/NanumPenScript-Regular.ttf")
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
	return mi


static func box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return part(parent, b, pos, m, rot)


static func cyl(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, r2 := -1.0, seg := 28) -> MeshInstance3D:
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
	c.radial_segments = 18
	c.rings = 2
	return part(parent, c, pos, m, rot)


static func sph(parent: Node3D, r: float, pos: Vector3, m: Material, scl := Vector3.ONE, seg := 22) -> MeshInstance3D:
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
	c.radial_segments = 16
	c.rings = 6
	return part(parent, c, pos, m, rot)


## Turns a node so its local +Y points along d (keeps its scale).
static func aim_y(n: Node3D, d: Vector3) -> void:
	var s := n.scale
	n.basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(s)


## Turns a node so its local +Z points along d, then rolls it around that axis.
static func aim_z(n: Node3D, d: Vector3, roll := 0.0) -> void:
	var s := n.scale
	n.basis = Basis(Quaternion(Vector3.BACK, d.normalized())) * Basis(Vector3.BACK, deg_to_rad(roll)) * Basis.from_scale(s)


static func label(parent: Node3D, text: String, pos: Vector3, px: int, c: Color, f: Font = null, ps := 0.0005) -> Label3D:
	load_fonts()
	var l := Label3D.new()
	l.text = text
	l.font = f if f != null else font_b
	l.font_size = px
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


## Merges every MeshInstance3D under root into one mesh (one surface per material).
static func merge(root: Node3D) -> MeshInstance3D:
	var groups := {}
	var mats := {}
	var kids: Array = []
	_collect(root, Transform3D.IDENTITY, kids)
	for k in kids:
		var mi: MeshInstance3D = k[0]
		var xf: Transform3D = k[1]
		var m: Material = mi.material_override
		var id := m.get_instance_id()
		if not groups.has(id):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[id] = st
			mats[id] = m
		(groups[id] as SurfaceTool).append_from(mi.mesh, 0, xf)
	for k in kids:
		var n: Node = k[0]
		n.get_parent().remove_child(n)
		n.free()
	var am := ArrayMesh.new()
	for id in groups:
		var st: SurfaceTool = groups[id]
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mats[id])
	var out := MeshInstance3D.new()
	out.mesh = am
	root.add_child(out)
	return out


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
