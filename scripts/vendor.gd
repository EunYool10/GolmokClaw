class_name Vendor
extends RefCounted
## 1.14.3: the two street-and-lounge furnishings redone after real ones: a snack and drink machine (white
## cabinet, black window with spiral racks, grey control panel, a push flap) and paired recycling bins
## (dark steel units, a sheltered throw-in shelf over a locked door).

const ICON := "<svg xmlns='http://www.w3.org/2000/svg' width='128' height='160' viewBox='0 0 64 80' fill='none' stroke='#f2f3f1' stroke-width='5' stroke-linecap='round' stroke-linejoin='round'><circle cx='44' cy='10' r='6.5' fill='#f2f3f1' stroke='none'/><path d='M44 22v26M38 76V48M50 76V48M44 24L26 33M49 24v20' stroke-width='8'/><path d='M6 46l3 28h14l3-28' /><circle cx='19' cy='33' r='2.6' fill='#f2f3f1' stroke='none'/><circle cx='14' cy='40' r='2.2' fill='#f2f3f1' stroke='none'/><circle cx='20' cy='44' r='2' fill='#f2f3f1' stroke='none'/></svg>"

static var _tex := {}


static func svg_mat(key: String, svg: String, see := true, rough := 0.5) -> StandardMaterial3D:
	if _tex.has(key):
		return _tex[key]
	var img := Image.new()
	var m := StandardMaterial3D.new()
	m.roughness = rough
	if img.load_svg_from_string(svg, 2.0) == OK:
		img.generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(img)
	else:
		m.albedo_color = Color(1, 1, 1, 0.0) if see else Color("#c9cdd0")
	if see:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tex[key] = m
	return m


## A flat front (facing +z) of w x h from its lower left corner, with rectangular holes cut out of it.
static func face(w: float, h: float, holes: Array) -> ArrayMesh:
	var xs: Array = [0.0, w]
	var ys: Array = [0.0, h]
	for r: Rect2 in holes:
		xs.append_array([r.position.x, r.end.x])
		ys.append_array([r.position.y, r.end.y])
	xs.sort()
	ys.sort()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var a := Vector2(xs[i], ys[j])
			var b := Vector2(xs[i + 1], ys[j + 1])
			if b.x - a.x < 0.0005 or b.y - a.y < 0.0005:
				continue
			var mid := (a + b) / 2.0
			if holes.any(func(r: Rect2) -> bool: return r.has_point(mid)):
				continue
			for q: Vector2 in [a, Vector2(a.x, b.y), b, a, b, Vector2(b.x, a.y)]:
				st.set_uv(Vector2(q.x / w, 1.0 - q.y / h))
				st.add_vertex(Vector3(q.x, q.y, 0))
	st.generate_tangents()
	return st.commit()


## Several little models drawn as one mesh, a surface per material. items: [mesh, transform]
static func gather(p: Node3D, items: Array) -> void:
	var sts := {}
	var mats := {}
	for it in items:
		var mesh: Mesh = it[0]
		for s in mesh.get_surface_count():
			var m := mesh.surface_get_material(s)
			var key := "%d:%d" % [m.get_instance_id() if m != null else 0, (mesh as ArrayMesh).surface_get_format(s)]
			if not sts.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				sts[key] = st
				mats[key] = m
			(sts[key] as SurfaceTool).append_from(mesh, s, it[1])
	var am := ArrayMesh.new()
	for key in sts:
		(sts[key] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mats[key])
	var mi := MeshInstance3D.new()
	mi.mesh = am
	p.add_child(mi)


static func _doodles() -> String:
	var cup := "<path d='M0 0h34l-5 46h-24zM-4 0h42M17 0l6-20'/>"
	var donut := "<circle cx='0' cy='0' r='24'/><circle cx='0' cy='0' r='9'/><path d='M-14-8l5 4M10-15l-3 6M13 9l-6-2M-8 15l2-6'/>"
	var bottle := "<path d='M0 0h12v14l8 14v44h-28v-44l8-14zM-8 40h28M-8 56h28'/>"
	var candy := "<circle cx='0' cy='0' r='13'/><path d='M12-5l16-8v26l-16-8M-12-5l-16-8v26l16-8M-6-6q8 6 4 14'/>"
	var cone := "<path d='M-14 0l14 40l14-40zM-14 0a14 14 0 0 1 28 0M-8 12l14 10M8 12l-12 10'/>"
	var bag := "<path d='M0 0q20 7 40 0v54q-20-7-40 0zM4 12h32M14 30a7 7 0 1 0 12 0'/>"
	var out := "<svg xmlns='http://www.w3.org/2000/svg' width='560' height='650' viewBox='0 0 560 650'><rect width='560' height='650' fill='#c3c8cb'/><g fill='none' stroke='#ffffff' stroke-opacity='0.85' stroke-width='4' stroke-linecap='round' stroke-linejoin='round'>"
	for it in [[cup, 60, 70, -8, 1.2], [donut, 178, 78, 0, 1.25], [bottle, 270, 40, 10, 1.1], [bag, 350, 60, -6, 1.2], [cone, 474, 62, 12, 1.3],
			[candy, 88, 208, -18, 1.1], [bag, 168, 178, 8, 1.1], [cone, 290, 190, -8, 1.2], [cup, 372, 196, 6, 1.15], [donut, 486, 216, 0, 1.2],
			[donut, 70, 590, 0, 1.0], [candy, 190, 596, 12, 1.0], [bottle, 290, 562, 84, 0.8], [cone, 388, 572, 70, 0.9], [donut, 490, 592, 0, 0.9],
			[candy, 30, 300, 70, 0.7], [candy, 532, 320, 110, 0.7], [candy, 532, 460, 80, 0.7], [candy, 28, 470, 96, 0.7]]:
		out += "<g transform='translate(%d %d) rotate(%d) scale(%s)'>%s</g>" % [it[1], it[2], it[3], str(it[4]), it[0]]
	return out + "</g></svg>"


## The snack and drink machine, its feet at p's origin, front towards +z (0.88 x 1.87 x 0.69).
## rows: food ids from the top shelf down, six or four to a shelf. Returns the push flap (turn its
## rotation.x up to open it inwards).
static func combo(fl: Floors, vn: Node3D, rows: Array) -> Node3D:
	var white := Mk.mat(Color("#f1f2f2"), 0.32, 0.05)
	var black := Mk.mat(Color("#141517"), 0.45)
	var inner := Mk.mat(Color("#1b1d20"), 0.7)
	var rail := Mk.mat(Color("#2b2e32"), 0.4, 0.5)
	var steel := Mk.mat(Color("#a7acb2"), 0.3, 0.75)
	var zf := 0.335
	var win := Rect2(0.045, 0.7, 0.56, 1.07)
	var out := Rect2(0.105, 0.17, 0.44, 0.2)
	# the cabinet: a body, the hollow front part round the window and the outlet, one smooth door sheet
	for sx in [-0.4, 0.4]:
		for sz in [-0.3, 0.26]:
			Mk.cyl(vn, 0.024, 0.03, Vector3(sx, 0.015, sz), rail, Vector3.ZERO, -1.0, 12)
	Mk.box(vn, Vector3(0.88, 1.84, 0.4), Vector3(0, 0.95, -0.15), white)
	Mk.box(vn, Vector3(0.045, 1.84, 0.283), Vector3(-0.4175, 0.95, 0.192), white)
	Mk.box(vn, Vector3(0.275, 1.84, 0.283), Vector3(0.3025, 0.95, 0.192), white)
	Mk.box(vn, Vector3(0.56, 0.07, 0.283), Vector3(-0.115, 1.835, 0.192), white)
	Mk.box(vn, Vector3(0.56, 0.33, 0.283), Vector3(-0.115, 0.565, 0.192), white)
	Mk.box(vn, Vector3(0.56, 0.17, 0.283), Vector3(-0.115, 0.115, 0.192), white)
	for sx in [-0.365, 0.135]:
		Mk.box(vn, Vector3(0.06, 0.2, 0.283), Vector3(sx, 0.3, 0.192), white)
	Mk.part(vn, face(0.88, 1.84, [win, out]), Vector3(-0.44, 0.03, zf), white)
	for sx in [-0.4385, 0.4385]:
		Mk.cyl(vn, 0.0035, 1.838, Vector3(sx, 0.95, zf - 0.0025), white, Vector3.ZERO, -1.0, 8)
	# the gap where the door meets the cabinet, louvres low on the sides, hinges
	for sx in [-1.0, 1.0]:
		Mk.box(vn, Vector3(0.002, 1.82, 0.004), Vector3(sx * 0.4396, 0.95, 0.262), black)
		for k in 7:
			Mk.box(vn, Vector3(0.002, 0.007, 0.26), Vector3(sx * 0.4396, 0.16 + k * 0.02, -0.12), black)
	for y in [0.3, 1.6]:
		Mk.cyl(vn, 0.007, 0.07, Vector3(-0.443, y, 0.262), steel, Vector3.ZERO, -1.0, 10)
	# inside the window: dark walls, a lit strip up each side, racks
	var wx := -0.115
	Mk.box(vn, Vector3(0.56, 1.07, 0.003), Vector3(wx, 1.265, 0.052), inner)
	for sx in [-1.0, 1.0]:
		Mk.box(vn, Vector3(0.003, 1.07, 0.27), Vector3(wx + sx * 0.2785, 1.265, 0.19), inner)
		Mk.box(vn, Vector3(0.006, 1.02, 0.008), Vector3(wx + sx * 0.273, 1.265, 0.312), Mk.glow(Color("#f3f7ff"), 1.8))
	Mk.box(vn, Vector3(0.56, 0.003, 0.27), Vector3(wx, 1.7985, 0.19), inner)
	var tag := Mk.mat(Color("#f2c53a"), 0.6)
	var gap := 1.07 / rows.size()
	var wire := Mk.mat(Color("#4a4e54"), 0.35, 0.7).duplicate() as StandardMaterial3D
	wire.cull_mode = BaseMaterial3D.CULL_DISABLED
	var coils := {}
	var goods: Array = []
	for r in rows.size():
		var y := 1.8 - gap * (r + 1) + 0.034
		var ids: Array = rows[r]
		var pitch := 0.546 / ids.size()
		Mk.box(vn, Vector3(0.554, 0.005, 0.255), Vector3(wx, y - 0.0025, 0.183), rail)
		Mk.box(vn, Vector3(0.554, 0.03, 0.008), Vector3(wx, y - 0.012, 0.314), black)
		# a spiral per column: it passes under each product and over the space between two
		var rad := 0.036 if ids.size() > 4 else 0.05
		if not coils.has(rad):
			var pts: Array = []
			for k in 46:
				var d := -0.172 + k * 0.00555
				var t := TAU * d / 0.09
				pts.append(Vector3(sin(t) * rad, rad * (1.0 - cos(t)), d))
			var tmp := Node3D.new()
			coils[rad] = Mk.tube(tmp, pts, 0.0019, wire).mesh
			tmp.free()
		for c in ids.size():
			var x := wx + (c - (ids.size() - 1) / 2.0) * pitch
			Mk.part(vn, coils[rad], Vector3(x, y + 0.002, 0.23), wire)
			Mk.box(vn, Vector3(0.04, 0.017, 0.003), Vector3(x, y - 0.012, 0.3192), tag)
			var num := fl._text(vn, "%d%d" % [r + 1, c + 1], Vector3(x, y - 0.012, 0.321), 34, Color("#1d2024"), Mk.font_b, 0.0005, 0.0, false)
			num.visibility_range_end = 3.0
			var id: String = str(ids[c])
			var sc := 1.0
			match id:
				"food_chips":
					sc = 0.72
				"food_cookie":
					sc = 0.8
				"food_kimbap":
					sc = 1.25
			for row in 2:
				var tf := Transform3D(Basis.from_scale(Vector3.ONE * sc).rotated(Vector3.UP, deg_to_rad([-5.0, 4.0, 0.0, 7.0, -3.0][(r * 2 + c + row) % 5])), Vector3(x, y + 0.004, 0.23 - row * 0.09))
				goods.append([Food.mesh(id + "_shelf"), tf])
	gather(vn, goods)
	# the window's black trim and its glass
	for sy in [0.737, 1.793]:
		Mk.box(vn, Vector3(0.56, 0.014, 0.014), Vector3(wx, sy, zf - 0.003), black)
	for sx in [-0.388, 0.158]:
		Mk.box(vn, Vector3(0.014, 1.07, 0.014), Vector3(sx, 1.265, zf - 0.003), black)
	Mk.box(vn, Vector3(0.54, 1.05, 0.003), Vector3(wx, 1.265, zf - 0.004), Mk.glass(Color(0.85, 0.92, 1.0, 0.06)))
	# the grey sheet with line drawings round the outlet
	Mk.part(vn, face(0.56, 0.64, [Rect2(0.06, 0.12, 0.44, 0.2)]), Vector3(-0.395, 0.08, zf + 0.0012), svg_mat("doodle", _doodles(), false))
	# the outlet: a dark bay, a black bezel, the push flap hung from its top edge
	Mk.box(vn, Vector3(0.44, 0.2, 0.003), Vector3(wx, 0.3, 0.052), inner)
	Mk.box(vn, Vector3(0.44, 0.004, 0.27), Vector3(wx, 0.2025, 0.19), inner)
	for sx in [-0.335, 0.105]:
		Mk.box(vn, Vector3(0.004, 0.2, 0.27), Vector3(sx, 0.3, 0.19), inner)
	for sy in [0.193, 0.407]:
		Mk.soft(vn, Vector3(0.478, 0.026, 0.02), Vector3(wx, sy, zf + 0.004), black, 0.008)
	for sx in [-0.342, 0.112]:
		Mk.soft(vn, Vector3(0.026, 0.238, 0.02), Vector3(sx, 0.3, zf + 0.004), black, 0.008)
	# the control panel
	var px := 0.3
	var panel := Mk.mat(Color("#565d5b"), 0.45, 0.2)
	Mk.soft(vn, Vector3(0.212, 1.072, 0.008), Vector3(px, 1.265, zf + 0.002), Mk.mat(Color("#3d4241"), 0.5, 0.2), 0.006)
	Mk.box(vn, Vector3(0.2, 0.74, 0.006), Vector3(px, 1.107, zf + 0.0055), panel)
	Mk.box(vn, Vector3(0.2, 0.308, 0.006), Vector3(px, 1.639, zf + 0.0055), Mk.mat(Color("#858c8a"), 0.4, 0.3))
	var pz := zf + 0.0085
	Mk.cyl(vn, 0.006, 0.002, Vector3(0.228, 1.755, pz), Mk.mat(Color("#f2c53a"), 0.5), Vector3(90, 0, 0), -1.0, 14)
	fl._text(vn, "골목 자판기", Vector3(0.302, 1.755, pz + 0.0012), 34, Color("#f3f5f4"), Mk.font_b, 0.0005)
	# coins: a steel plate with the slot, a red light, the return lever
	Mk.soft(vn, Vector3(0.056, 0.036, 0.006), Vector3(0.352, 1.45, pz), steel, 0.003)
	Mk.box(vn, Vector3(0.03, 0.004, 0.002), Vector3(0.352, 1.45, pz + 0.0035), black)
	Mk.box(vn, Vector3(0.012, 0.006, 0.002), Vector3(0.3, 1.45, pz), Mk.glow(Color("#ff5a4a"), 1.6))
	fl._text(vn, "코인 넣는 곳", Vector3(0.25, 1.45, pz + 0.001), 24, Color("#e8ebea"), Mk.font_b, 0.0005).visibility_range_end = 3.0
	# notes: a moulded mouth with a green light
	Mk.soft(vn, Vector3(0.098, 0.075, 0.018), Vector3(0.274, 1.365, pz + 0.004), Mk.mat(Color("#9aa19f"), 0.45, 0.2), 0.006)
	Mk.box(vn, Vector3(0.072, 0.034, 0.004), Vector3(0.274, 1.372, pz + 0.013), black)
	Mk.box(vn, Vector3(0.066, 0.005, 0.002), Vector3(0.274, 1.372, pz + 0.0155), Mk.glow(Color("#5cff8a"), 1.6))
	Mk.box(vn, Vector3(0.05, 0.005, 0.003), Vector3(0.274, 1.343, pz + 0.0135), steel)
	# the amber price display
	Mk.box(vn, Vector3(0.094, 0.036, 0.004), Vector3(0.262, 1.272, pz), black)
	fl._text(vn, "1코인", Vector3(0.262, 1.272, pz + 0.0026), 54, Color("#ffb03a"), Mk.dot_b, 0.0005, 0.0, false)
	# the keypad
	Mk.box(vn, Vector3(0.094, 0.132, 0.004), Vector3(0.262, 1.178, pz), black)
	var key_m := Mk.mat(Color("#8a3a34"), 0.5)
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "E"]
	for k in 12:
		var kp := Vector3(0.262 + (k % 3 - 1) * 0.028, 1.224 - floorf(k / 3.0) * 0.031, pz + 0.003)
		Mk.soft(vn, Vector3(0.021, 0.022, 0.005), kp, key_m, 0.002)
		fl._text(vn, keys[k], kp + Vector3(0, 0, 0.0028), 26, Color("#ffe9e4"), Mk.font_b, 0.0005, 0.0, false).visibility_range_end = 2.5
	# the card reader's tall slot, the tap pad in its yellow guard
	Mk.soft(vn, Vector3(0.044, 0.17, 0.014), Vector3(0.366, 1.197, pz + 0.003), black, 0.005)
	Mk.box(vn, Vector3(0.006, 0.12, 0.003), Vector3(0.366, 1.2, pz + 0.0105), Mk.mat(Color("#5d6366"), 0.4, 0.5))
	Mk.cyl(vn, 0.003, 0.002, Vector3(0.366, 1.272, pz + 0.0105), Mk.glow(Color("#5cff8a"), 2.0), Vector3(90, 0, 0), -1.0, 8)
	Mk.soft(vn, Vector3(0.06, 0.02, 0.018), Vector3(0.25, 1.03, pz + 0.008), Mk.mat(Color("#e07a2a"), 0.45), 0.006, Vector3(0, 0, 6))
	fl._text(vn, "코인 돌려받기", Vector3(0.25, 1.06, pz + 0.001), 22, Color("#e8ebea"), Mk.font_b, 0.0005).visibility_range_end = 3.0
	Mk.soft(vn, Vector3(0.122, 0.09, 0.026), Vector3(0.318, 0.9, pz + 0.009), Mk.mat(Color("#f0c02e"), 0.45), 0.01)
	Mk.box(vn, Vector3(0.09, 0.058, 0.003), Vector3(0.318, 0.9, pz + 0.0225), black)
	Mk.box(vn, Vector3(0.074, 0.02, 0.001), Vector3(0.318, 0.913, pz + 0.0243), Mk.glow(Color("#5aa7e8"), 0.9))
	fl._text(vn, "카드", Vector3(0.318, 0.888, pz + 0.0244), 34, Color("#f3f5f4"), Mk.font_b, 0.0005, 0.0, false)
	# below the panel: the change cup, the how-to note, the door lock
	Mk.soft(vn, Vector3(0.088, 0.062, 0.014), Vector3(0.318, 0.53, zf + 0.003), black, 0.006)
	Mk.box(vn, Vector3(0.066, 0.036, 0.003), Vector3(0.318, 0.526, zf + 0.0105), Mk.mat(Color("#2d3034"), 0.3, 0.4))
	Mk.box(vn, Vector3(0.15, 0.072, 0.0015), Vector3(0.3, 0.645, zf + 0.001), Mk.mat(Color("#fbfaf4"), 0.8))
	fl._text(vn, "번호를 누르고\n문을 밀어 꺼내세요", Vector3(0.3, 0.645, zf + 0.0025), 26, Color("#2b2f36"), Mk.font_b, 0.0005)
	Mk.cyl(vn, 0.013, 0.01, Vector3(0.424, 1.12, zf + 0.003), steel, Vector3(90, 0, 0), -1.0, 16)
	Mk.box(vn, Vector3(0.003, 0.011, 0.002), Vector3(0.424, 1.12, zf + 0.0085), black)
	Mk.merge(vn)
	# the flap
	var flap := Node3D.new()
	flap.position = Vector3(wx, 0.394, zf - 0.004)
	vn.add_child(flap)
	var fm := Mk.mat(Color("#1a1b1e"), 0.35)
	Mk.box(flap, Vector3(0.426, 0.186, 0.007), Vector3(0, -0.093, 0), fm)
	Mk.box(flap, Vector3(0.4, 0.012, 0.006), Vector3(0, -0.022, 0.005), Mk.mat(Color("#26282c"), 0.35))
	Mk.soft(flap, Vector3(0.36, 0.09, 0.005), Vector3(0, -0.095, 0.0042), Mk.mat(Color("#222428"), 0.4), 0.01)
	fl._text(flap, "PUSH", Vector3(0, -0.095, 0.0074), 80, Color("#6a6f76"), Mk.font_b, 0.0005)
	# a soft light on the samples
	var om := OmniLight3D.new()
	om.position = Vector3(wx, 1.3, 0.62)
	om.omni_range = 1.1
	om.light_energy = 0.55
	om.light_color = Color("#f3f7ff")
	om.light_specular = 0.2
	vn.add_child(om)
	return flap


## A pair of recycling bins side by side, front towards +z, the middle of their back edge's floor line at
## p's origin. w: one unit's width. litter: cups someone left on top.
static func bins(fl: Floors, n: Node3D, w: float, h: float, d: float, litter := false) -> void:
	var frame := Mk.mat(Color("#7a7f82"), 0.45, 0.15)
	var body := Mk.mat(Color("#5f6467"), 0.5, 0.1)
	var dark := Mk.mat(Color("#4a4f52"), 0.6, 0.05)
	var hole := Mk.mat(Color("#08090a"), 0.95)
	var steel := Mk.mat(Color("#b6bbc0"), 0.3, 0.75)
	var ink := Color("#f2f3f1")
	for u in 2:
		var c := Node3D.new()
		c.position = Vector3((u - 0.5) * (w + 0.006), 0, d / 2.0)
		n.add_child(c)
		var t := 0.024 if w > 0.3 else 0.014
		var y0 := 0.05
		var shelf := h * 0.72
		var lip := h - 0.065 if w > 0.3 else h - 0.05
		var zf := d / 2.0
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				Mk.cyl(c, 0.016, 0.05, Vector3(sx * (w / 2.0 - 0.035), 0.025, sz * (d / 2.0 - 0.04)), hole, Vector3.ZERO, -1.0, 10)
			# the two side sheets with a rounded front edge
			Mk.box(c, Vector3(t, h - y0 - 0.02, d - 0.02), Vector3(sx * (w / 2.0 - t / 2.0), (h + y0 - 0.02) / 2.0, -0.01), frame)
			Mk.cyl(c, t / 2.0, h - y0 - 0.02, Vector3(sx * (w / 2.0 - t / 2.0), (h + y0 - 0.02) / 2.0, zf - 0.02), frame, Vector3.ZERO, -1.0, 12)
		var iw := w - t * 2.0
		# the lower body with its door, the recess above it, the cap
		Mk.box(c, Vector3(iw, shelf - y0, d - 0.05), Vector3(0, (shelf + y0) / 2.0, -0.02), dark)
		Mk.box(c, Vector3(iw - 0.006, shelf - y0 - 0.05, 0.02), Vector3(0, (shelf + y0) / 2.0 + 0.012, zf - 0.03), body)
		Mk.box(c, Vector3(iw, 0.026, 0.03), Vector3(0, y0 + 0.013, zf - 0.033), frame)
		Mk.box(c, Vector3(iw, 0.012, d * 0.42), Vector3(0, shelf - 0.002, zf - d * 0.21 - 0.02), frame, Vector3(5, 0, 0))
		Mk.box(c, Vector3(iw, lip - shelf, d * 0.5), Vector3(0, (lip + shelf) / 2.0, -d * 0.2), dark)
		Mk.box(c, Vector3(iw, h - lip, d - 0.03), Vector3(0, (h + lip) / 2.0 - 0.006, -0.012), body)
		Mk.soft(c, Vector3(w, 0.03, d), Vector3(0, h - 0.015, 0), frame, 0.012)
		# the openings, each in a pressed rim
		var bz := d * 0.05
		var my := (lip + shelf) / 2.0 + 0.012
		if u == 0:
			var ow := iw * 0.36
			var oh := (lip - shelf) * 0.6
			var rim := Goods.extrude(Vendor.round_rect(ow + 0.018, oh + 0.018, 0.02), 0.006)
			Mk.part(c, rim, Vector3(0, my, bz + 0.002), body)
			Mk.part(c, Goods.extrude(Vendor.round_rect(ow, oh, 0.014), 0.003), Vector3(0, my, bz + 0.0052), hole)
		else:
			var rr := minf((lip - shelf) * 0.34, iw * 0.17)
			for sx in [-1.0, 1.0]:
				Mk.cyl(c, rr + 0.011, 0.007, Vector3(sx * iw * 0.24, my, bz + 0.002), body, Vector3(90, 0, 0), -1.0, 28)
				Mk.cyl(c, rr, 0.003, Vector3(sx * iw * 0.24, my, bz + 0.0055), hole, Vector3(90, 0, 0), -1.0, 28)
		# lock, print, a small notice on the lip
		var dz := zf - 0.0195
		Mk.cyl(c, 0.011, 0.006, Vector3(-iw * 0.36, shelf * 0.5, dz), steel, Vector3(90, 0, 0), -1.0, 16)
		Mk.cyl(c, 0.004, 0.002, Vector3(-iw * 0.36, shelf * 0.5, dz + 0.0035), hole, Vector3(90, 0, 0), -1.0, 10)
		var ps := 0.0006 * clampf(iw / 0.38, 0.42, 1.0)
		var ty := shelf - (0.1 if w > 0.3 else 0.085)
		if u == 0:
			var ih := 0.115 if w > 0.3 else 0.062
			var q := QuadMesh.new()
			q.size = Vector2(ih * 0.8, ih)
			Mk.part(c, q, Vector3(-iw * 0.28, ty - ih * 0.16, dz + 0.001), svg_mat("bin", ICON))
			fl._text(c, "일반쓰레기", Vector3(iw * 0.13, ty, dz + 0.001), 66, ink, Mk.font_b, ps)
			fl._text(c, "Waste", Vector3(iw * 0.13, ty - 58.0 * ps, dz + 0.001), 44, ink, Mk.font_b, ps)
		else:
			fl._text(c, "캔 · 병 · 플라스틱 · 종이", Vector3(0, ty, dz + 0.001), 58, ink, Mk.font_b, ps)
			fl._text(c, "Can · Bottle · Plastic · Paper", Vector3(0, ty - 54.0 * ps, dz + 0.001), 36, ink, Mk.font_b, ps)
			if w > 0.3:
				Mk.box(c, Vector3(0.085, 0.03, 0.0012), Vector3(iw * 0.06, h - 0.052, d / 2.0 - 0.0265), Mk.mat(Color("#f4f3ee"), 0.8))
				fl._text(c, "음료는 비우고 넣어 주세요", Vector3(iw * 0.06, h - 0.052, d / 2.0 - 0.0255), 14, Color("#2b2f36"), Mk.font_b, 0.0005)
	if litter:
		var top := Vector3(-w * 0.62, h, d * 0.42)
		var clear := Mk.glass(Color(0.92, 0.95, 0.97, 0.45))
		Mk.cyl(n, 0.032, 0.1, top + Vector3(0, 0.05, 0), clear, Vector3.ZERO, 0.042, 20)
		Mk.cyl(n, 0.036, 0.045, top + Vector3(0, 0.045, 0), Mk.mat(Color("#e0742a"), 0.6), Vector3.ZERO, 0.0395, 20)
		Mk.sph(n, 0.043, top + Vector3(0, 0.1, 0), clear, Vector3(1, 0.7, 1), 18)
		Mk.cyl(n, 0.003, 0.15, top + Vector3(0.008, 0.13, 0), Mk.mat(Color("#26282c"), 0.5), Vector3(0, 0, 10), -1.0, 6)
		Mk.cyl(n, 0.024, 0.085, top + Vector3(0.17, 0.03, 0.0), Mk.mat(Color("#f2efe6"), 0.7), Vector3(86, 0, 24), 0.033, 18)
	Mk.merge(n)


static func round_rect(w: float, h: float, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c in 4:
		var mid := Vector2([1.0, -1.0, -1.0, 1.0][c] * (w / 2.0 - r), [1.0, 1.0, -1.0, -1.0][c] * (h / 2.0 - r))
		for k in 6:
			var t := c * PI / 2.0 + k * PI / 10.0
			out.append(mid + Vector2(cos(t), sin(t)) * r)
	return out
