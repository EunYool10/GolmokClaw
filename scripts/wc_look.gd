class_name WcLook
extends RefCounted
## 1.23.0: 층마다 다른 화장실의 재료와 물건 모양 (배치와 하는 일은 restroom.gd).
##  1층  하얀 타일과 초록 타일, 참나무, 놋쇠       2층  세로로 긴 파스텔 타일, 둥근 거울과 둥근 세면기
##  3층  노출 콘크리트, 검은 철, 구리 수전          지하  호두나무, 테라조, 대리석

static var _tex := {}
static var _style := {}
static var _mesh := {}


# --- 재료 -------------------------------------------------------------------------------------------

## 네모 타일을 깐 재료. rects: 그림 한 장(px × px, 실제로는 size m) 안의 타일들. cols: 타일마다 이 가운데 하나.
static func _tiled(key: String, px: int, size: float, rects: Array, cols: Array, grout: Color, gap: int, rough: float, coat: float, bump := 6.0) -> StandardMaterial3D:
	if _tex.has(key):
		return _tex[key]
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	img.fill(grout)
	var hgt := Image.create(px, px, false, Image.FORMAT_L8)
	hgt.fill(Color.BLACK)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for r: Rect2i in rects:
		var c: Color = cols[rng.randi_range(0, cols.size() - 1)]
		c = c.lightened(rng.randf_range(0.0, 0.05)) if rng.randf() < 0.5 else c.darkened(rng.randf_range(0.0, 0.05))
		var q := Rect2i(r.position + Vector2i(gap, gap), r.size - Vector2i(gap, gap))
		# 그림의 끝을 넘어가는 타일은 반대쪽에도 그린다
		for ox: int in [0, -px]:
			for oy: int in [0, -px]:
				var w := Rect2i(q.position + Vector2i(ox, oy), q.size)
				if not w.intersects(Rect2i(0, 0, px, px)):
					continue
				img.fill_rect(w, c)
				for s in 3:
					hgt.fill_rect(w.grow(-s), Color.from_hsv(0, 0, [0.55, 0.85, 1.0][s]))
	hgt.bump_map_to_normal_map(bump)
	img.generate_mipmaps()
	hgt.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(hgt)
	m.normal_scale = 0.7
	m.roughness = rough
	if coat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = coat
		m.clearcoat_roughness = 0.12
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / size
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_tex[key] = m
	return m


## 벽돌처럼 어긋나게 쌓은 가로 타일 15 × 7.5 cm
static func subway(key: String, cols: Array, grout: Color) -> StandardMaterial3D:
	var r: Array = []
	for y in 4:
		for x in 2:
			r.append(Rect2i(x * 128 + (64 if y % 2 == 1 else 0), y * 64, 128, 64))
	return _tiled("subway" + key, 256, 0.3, r, cols, grout, 3, 0.16, 0.5)


## 손가락처럼 가늘고 긴 세로 타일 3 × 15 cm
static func finger(key: String, cols: Array, grout: Color) -> StandardMaterial3D:
	var r: Array = []
	for x in 10:
		for y in 2:
			r.append(Rect2i(x * 26, y * 130 + (65 if x % 2 == 1 else 0), 26, 130))
	return _tiled("finger" + key, 260, 0.3, r, cols, grout, 3, 0.14, 0.6)


## 생선 뼈처럼 엇갈리게 깐 바닥 타일 16 × 8 cm
static func herring(key: String, cols: Array, grout: Color) -> StandardMaterial3D:
	var r: Array = []
	for y in 4:
		for x in 4:
			match posmod(x - y, 4):
				0:
					r.append(Rect2i(x * 64, y * 64, 128, 64))
				3:
					r.append(Rect2i(x * 64, y * 64, 64, 128))
	return _tiled("herring" + key, 256, 0.32, r, cols, grout, 3, 0.42, 0.15)


## 작은 네모 모자이크 2.5 cm
static func mosaic(key: String, cols: Array, grout: Color) -> StandardMaterial3D:
	var r: Array = []
	for y in 12:
		for x in 12:
			r.append(Rect2i(x * 22, y * 22, 22, 22))
	return _tiled("mosaic" + key, 264, 0.3, r, cols, grout, 3, 0.35, 0.2)


## 큰 돌판 30 × 60 cm
static func slab(key: String, cols: Array, grout: Color) -> StandardMaterial3D:
	return _tiled("slab" + key, 256, 0.6, [Rect2i(0, 0, 256, 128), Rect2i(128, 128, 256, 128)], cols, grout, 2, 0.5, 0.12, 3.0)


## 노출 콘크리트: 얼룩진 회색, 거푸집 이음매와 구멍 자국
static func concrete(tint: Color, seams := true) -> StandardMaterial3D:
	var key := "conc%s%s" % [tint.to_html(), seams]
	if _tex.has(key):
		return _tex[key]
	var ns := FastNoiseLite.new()
	ns.seed = 77
	ns.frequency = 0.012
	ns.fractal_octaves = 5
	var img := ns.get_seamless_image(256, 256, false, false, 0.2)
	img.convert(Image.FORMAT_RGB8)
	img.adjust_bcs(1.42, 0.18, 0.0)
	if seams:
		for q in 2:
			img.fill_rect(Rect2i(q * 128, 0, 1, 256), Color("#8f8f8d"))
			img.fill_rect(Rect2i(0, q * 128, 256, 1), Color("#969694"))
			for e in 2:
				for h: Vector2i in [Vector2i(20, 28), Vector2i(105, 28), Vector2i(20, 97), Vector2i(105, 97)]:
					img.fill_rect(Rect2i(h + Vector2i(q * 128, e * 128), Vector2i(3, 3)), Color("#6e6e6c"))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = tint
	m.roughness = 0.78
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / 2.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_tex[key] = m
	return m


static func oak() -> StandardMaterial3D:
	return Floors._surf("wood", 0.9, 0.5, "wood_n", 0.3, "", Color("#cda679"), 0.1)


## f: 층 (0 1층 · 1 2층 · 2 3층 · 3 지하), g: 0 남자 1 여자
static func style(f: int, g: int) -> Dictionary:
	var key := f * 2 + g
	if _style.has(key):
		return _style[key]
	var o := {}
	match f:
		0:
			o = {"floor": herring("1f", [Color("#d9d5ca"), Color("#cfcabd"), Color("#e2ded4")], Color("#a9a497")),
				"wall": subway("w", [Color("#f1f1ea"), Color("#eceee6"), Color("#f5f4ee")], Color("#c9c8bf")),
				"wain": subway("g", [Color("#2f6e57"), Color("#28614c"), Color("#377a61"), Color("#2b6853")], Color("#d8d6cb")), "wh": 1.2,
				"rail": oak(), "ceil": Mk.mat(Color("#f1efe8"), 0.85), "panel": oak(), "panel_d": Floors._surf("wood", 0.9, 0.55, "wood_n", 0.3, "", Color("#8d6a46"), 0.08),
				"trim": Mk.mat(Color("#1f3a30"), 0.45, 0.2), "stone": Mk.mat(Color("#f3f1ea"), 0.2), "metal": Mk.mat(Color("#c59a4c"), 0.26, 0.9), "lamp": Color("#fff2dc"), "num": Color("#5a3f24")}
		1:
			var c: Array = [Color("#8ec7cf"), Color("#7fbac4"), Color("#a3d3d8")] if g == 0 else [Color("#efb6a6"), Color("#e8a797"), Color("#f4c6b8")]
			o = {"floor": mosaic("2f", [Color("#f3ede2"), Color("#f3ede2"), Color("#f0e8dc"), Color("#f6f1e8"), Color("#efe7da"), Color("#f4eee4"), Color("#f1eadd"), Color("#f5efe6"), Color("#f0e9dd"), Color("#f3ece1"), Color("#f2ebdf"), Color("#f4eee5"), Color("#eec3b6"), Color("#b3d5d8")], Color("#d6cdbf")),
				"wall": Mk.mat(Color("#f7f0e6"), 0.82), "wain": finger("mw"[g], c, Color("#f3ede4")), "wh": 1.35,
				"rail": Mk.mat(Color("#fbf8f2"), 0.4), "ceil": Mk.mat(Color("#fbf8f2"), 0.85), "panel": Mk.mat(Color("#e4f0f0") if g == 0 else Color("#fae8e1"), 0.35),
				"panel_d": Mk.mat(Color("#6fa7b1") if g == 0 else Color("#d08f7f"), 0.45), "trim": Mk.mat(Color("#dccfb8"), 0.35, 0.3),
				"stone": Floors._surf("terrazzo", 2.6, 0.24, "", 1.0, "", Color("#fdf6f0"), 0.3), "metal": Mk.mat(Color("#cfd4d6"), 0.28, 0.6), "lamp": Color("#ffeedd"), "num": Color("#4f8a95") if g == 0 else Color("#b96f5e")}
		2:
			o = {"floor": slab("3f", [Color("#4a4d50"), Color("#434649"), Color("#515457")], Color("#2a2c2e")),
				"wall": concrete(Color("#c4c4c0")), "wain": null, "wh": 0.0, "rail": null, "ceil": Mk.mat(Color("#33363a"), 0.85),
				"panel": Mk.mat(Color("#2b2e32"), 0.42, 0.45), "panel_d": Mk.mat(Color("#1c1e21"), 0.5, 0.4), "trim": Mk.mat(Color("#17181a"), 0.45, 0.4),
				"stone": concrete(Color("#dcdcd8"), false), "metal": Mk.mat(Color("#bd7748"), 0.26, 0.92), "lamp": Color("#f0f3ff"), "num": Color("#d9956a")}
		_:
			o = {"floor": Restroom._marble(), "wall": Restroom._tile(), "wain": null, "wh": 0.0, "rail": null, "ceil": Mk.mat(Color("#ece9e2"), 0.85),
				"panel": Restroom._walnut(), "panel_d": Restroom._walnut_d(), "trim": Restroom._black(), "stone": Restroom._stone(), "metal": Mk.chrome(), "lamp": Color("#fff1da"), "num": Color("#e9ddc8")}
	o.white = Restroom._white()
	_style[key] = o
	return o


# --- 모양 -------------------------------------------------------------------------------------------

## 모서리가 둥근 네모의 테두리 (n: 모서리 하나의 점 수)
static func rrect(w: float, h: float, r: float, n := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in 4:
		var c := Vector2((w / 2.0 - r) * [1.0, -1.0, -1.0, 1.0][q], (h / 2.0 - r) * [1.0, 1.0, -1.0, -1.0][q])
		for i in n + 1:
			out.append(c + Vector2.from_angle((q + float(i) / n) * PI / 2.0) * r)
	return out


## 변기 시트의 테두리: 앞(−y)은 달걀처럼 둥글고 뒤(+y)는 넓적하다. w 폭, l 길이. 가운데가 (0,0).
static func seat_line(w: float, l: float, n := 44) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var c := cos(a)
		var s := sin(a)
		if s > 0.0:
			out.append(Vector2(signf(c) * pow(absf(c), 0.42) * w / 2.0, pow(s, 0.42) * l * 0.42))
		else:
			out.append(Vector2(c * w / 2.0, s * l * 0.58))
	return out


## 같은 점 수의 테두리들을 차례로 이어 붙인 매끈한 모양. rings: [테두리, 높이, 크기 배율, 밀기]. (x, y)는 (x, z)로 눕는다.
static func loft(key: String, rings: Array, close_top := false, close_bottom := false) -> ArrayMesh:
	if _mesh.has(key):
		return _mesh[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := (rings[0][0] as PackedVector2Array).size()
	var vs: Array = []
	for r: Array in rings:
		var row: Array = []
		var k: float = r[2] if r.size() > 2 else 1.0
		var mv: Vector2 = r[3] if r.size() > 3 else Vector2.ZERO
		for p in r[0]:
			row.append(Vector3(p.x * k + mv.x, float(r[1]), p.y * k + mv.y))
		vs.append(row)
	# 바깥으로 도는 방향을 맞춘다
	var area := 0.0
	var a0: PackedVector2Array = rings[0][0]
	for i in n:
		area += a0[i].cross(a0[(i + 1) % n])
	for q in vs.size() - 1:
		for i in n:
			var j := (i + 1) % n
			var a: Vector3 = vs[q][i]
			var b: Vector3 = vs[q][j]
			var c: Vector3 = vs[q + 1][i]
			var d: Vector3 = vs[q + 1][j]
			for t: Array in ([[a, b, c], [b, d, c]] if area > 0.0 else [[b, a, c], [b, c, d]]):
				for v: Vector3 in t:
					st.set_uv(Vector2(v.x + v.z, v.y) * 4.0)
					st.add_vertex(v)
	for e: Array in [[close_top, vs.size() - 1, 1.0], [close_bottom, 0, -1.0]]:
		if not bool(e[0]):
			continue
		var c := Vector3.ZERO
		for v: Vector3 in vs[e[1]]:
			c += v
		c /= n
		for i in n:
			var a: Vector3 = vs[e[1]][i]
			var b: Vector3 = vs[e[1]][(i + 1) % n]
			var up := (b - a).cross(c - a).y < 0.0
			for v: Vector3 in ([a, b, c] if up == (float(e[2]) > 0.0) else [b, a, c]):
				st.set_uv(Vector2(v.x + v.z, v.y) * 4.0)
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	_mesh[key] = m
	return m


## 속이 파인 세면기. w · d 크기, h 높이, r 모서리. 바닥이 y 0.
static func basin(w: float, d: float, h: float, r: float) -> ArrayMesh:
	var o := rrect(w, d, r)
	var i := rrect(w - 0.036, d - 0.036, maxf(0.01, r - 0.018))
	return loft("basin%.3f%.3f%.3f%.3f" % [w, d, h, r], [[o, 0.0, 0.62], [o, 0.006, 0.7], [o, h * 0.35, 0.88], [o, h * 0.8, 0.985], [o, h - 0.006, 1.0], [o, h, 0.992], [i, h, 1.0], [i, h - 0.008, 0.99],
		[i, h * 0.55, 0.93], [i, 0.035, 0.74], [i, 0.026, 0.3]], true, true)


## 비데가 달린 변기 (칸 하나). c: 가운데 x, s: 벽 쪽 부호, 등이 붙는 벽은 |z| 2.93.
static func toilet(b: Node3D, c: float, s: float, white: Material, metal: Material) -> void:
	var n := Node3D.new()
	n.position = Vector3(c, 0, s * 2.93)
	n.rotation_degrees.y = 0.0 if s > 0.0 else 180.0  # 앞이 -z
	b.add_child(n)
	var ot := seat_line(0.37, 0.5)
	var inn := seat_line(0.235, 0.3)
	# 몸통: 옆이 막힌 한 덩어리, 아래로 갈수록 좁아지고 굽이 있다
	var mv := Vector2(0, -0.3)
	Mk.part(n, loft("wcbody", [[ot, 0.0, 0.66, mv + Vector2(0, 0.055)], [ot, 0.012, 0.69, mv + Vector2(0, 0.052)], [ot, 0.05, 0.68, mv + Vector2(0, 0.05)], [ot, 0.17, 0.72, mv + Vector2(0, 0.04)], [ot, 0.28, 0.86, mv + Vector2(0, 0.02)],
		[ot, 0.355, 0.965, mv], [ot, 0.392, 1.0, mv], [ot, 0.402, 0.99, mv], [inn, 0.402, 1.0, mv + Vector2(0, -0.012)], [inn, 0.385, 0.97, mv + Vector2(0, -0.012)], [inn, 0.31, 0.84, mv + Vector2(0, -0.01)], [inn, 0.24, 0.55, mv], [inn, 0.215, 0.25, mv]], true), Vector3.ZERO, white)
	Mk.soft(n, Vector3(0.27, 0.385, 0.2), Vector3(0, 0.1925, -0.1), white, 0.03)
	# 고인 물
	Mk.part(n, loft("wcwater", [[inn, 0.0, 0.62], [inn, 0.001, 0.62]], true), Vector3(0, 0.262, -0.302), Mk.mat(Color("#cfe3ec"), 0.04))
	# 바닥에 고정한 나사 덮개
	for q: float in [-1.0, 1.0]:
		Mk.cyl(n, 0.011, 0.008, Vector3(q * 0.1, 0.05, -0.2), Mk.mat(Color("#e9ebec"), 0.3), Vector3(0, 0, 90), -1.0, 12)
	# 비데 본체: 뒤쪽이 두툼하고 앞으로 흘러내리는 상자, 오른쪽에 조작부
	var soft_w := Mk.mat(Color("#f4f5f4"), 0.28)
	var grey := Mk.mat(Color("#c4cacd"), 0.35)
	var hs := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.158, 0.0), Vector2(0.158, 0.03), Vector2(0.1, 0.082), Vector2(0.078, 0.09), Vector2(0.012, 0.09), Vector2(0.0, 0.078)])
	Mk.part(n, Goods.extrude(hs, 0.37), Vector3(0, 0.404, 0.0), soft_w, Vector3(0, 90, 0))
	for q: float in [-1.0, 1.0]:
		Mk.part(n, Goods.extrude(hs, 0.012), Vector3(q * 0.191, 0.4035, 0.0), grey, Vector3(0, 90, 0), Vector3(0.985, 0.985, 1))
	Mk.box(n, Vector3(0.3, 0.0012, 0.003), Vector3(0, 0.4945, -0.06), grey)
	# 노즐이 나오는 덮개
	Mk.soft(n, Vector3(0.07, 0.022, 0.012), Vector3(-0.02, 0.414, -0.162), grey, 0.004)
	# 물 호스와 전기 선
	Mk.tube(n, [Vector3(-0.17, 0.42, -0.02), Vector3(-0.215, 0.38, -0.018), Vector3(-0.225, 0.26, -0.018), Vector3(-0.225, 0.19, -0.01), Vector3(-0.225, 0.17, 0.0)], 0.0065, metal)
	Mk.cyl(n, 0.017, 0.03, Vector3(-0.225, 0.17, -0.012), metal, Vector3(90, 0, 0), -1.0, 16)
	Mk.box(n, Vector3(0.03, 0.008, 0.008), Vector3(-0.225, 0.17, -0.034), metal)
	Mk.tube(n, [Vector3(0.17, 0.42, -0.02), Vector3(0.21, 0.35, -0.012), Vector3(0.216, 0.2, -0.008), Vector3(0.216, 0.12, -0.006)], 0.0035, Mk.mat(Color("#e4e6e7"), 0.5))
	Mk.soft(n, Vector3(0.07, 0.07, 0.01), Vector3(0.216, 0.1, -0.005), white, 0.003)
	# 앉는 자리: 안팎이 둥글게 말린 도톰한 고리
	var so := seat_line(0.375, 0.475)
	var si := seat_line(0.215, 0.285)
	var sv := Vector2(0, -0.325)
	Mk.part(n, loft("wcseat", [[so, 0.0, 0.985, sv], [so, 0.012, 1.0, sv], [so, 0.022, 0.985, sv], [so, 0.028, 0.95, sv], [si, 0.027, 1.12, sv], [si, 0.02, 1.03, sv], [si, 0.008, 1.0, sv], [si, 0.0, 1.02, sv]]), Vector3(0, 0.406, 0), soft_w)


## 변기 뚜껑 (경첩이 y 0, z 0에 있고 앞으로 눕는다)
static func lid_mesh() -> ArrayMesh:
	var o := seat_line(0.378, 0.44)
	var v := Vector2(0, -0.185)
	return loft("wclid", [[o, 0.0, 0.97, v], [o, 0.0, 1.0, v], [o, 0.012, 1.0, v], [o, 0.021, 0.975, v], [o, 0.026, 0.9, v], [o, 0.029, 0.6, v], [o, 0.03, 0.2, v]], true, true)


## 벽에 붙는 비데 조작판. 자리: 벽에 붙인 노드 (x 옆, y 위, z 앞).
static func remote(n: Node3D, fl: Floors, lab: Node3D) -> void:
	var white := Mk.mat(Color("#f7f8f7"), 0.25)
	Mk.soft(n, Vector3(0.236, 0.122, 0.006), Vector3(0, 0, 0.003), Mk.mat(Color("#b9bec1"), 0.4), 0.003)
	Mk.soft(n, Vector3(0.226, 0.112, 0.016), Vector3(0, 0, 0.012), white, 0.007)
	# 작은 화면: 물 온도와 시트 온도
	Mk.box(n, Vector3(0.078, 0.028, 0.001), Vector3(-0.062, 0.034, 0.0202), Mk.mat(Color("#20303a"), 0.12))
	fl._text(lab, "물 38°  시트 36°", Vector3(-0.062, 0.034, 0.0212), 30, Color("#9fe3f0"), Mk.font_b, 0.00031, 0.0, false)
	fl._text(lab, "비데", Vector3(0.076, 0.034, 0.0206), 40, Color("#5b6468"), Mk.font_b, 0.0004)
	var names := [["정지", "#d2483c"], ["세정", "#3f82bd"], ["비데", "#d0709a"], ["건조", "#dc9434"]]
	for q in 4:
		var x := -0.078 + q * 0.052
		var c := Color(names[q][1])
		Mk.cyl(n, 0.0185, 0.004, Vector3(x, -0.003, 0.0215), Mk.mat(Color("#dfe3e5"), 0.35), Vector3(90, 0, 0), 0.0175, 28)
		Mk.cyl(n, 0.0155, 0.005, Vector3(x, -0.003, 0.0235), Mk.mat(c, 0.3), Vector3(90, 0, 0), 0.0145, 28)
		fl._text(lab, names[q][0], Vector3(x, -0.034, 0.0206), 30, Color("#3c4347"), Mk.font_b, 0.0004)
	# 아래줄: 수압 막대 다섯
	for q in 5:
		Mk.box(n, Vector3(0.012, 0.004, 0.001), Vector3(-0.032 + q * 0.016, -0.0485, 0.0203), Mk.mat(Color("#3f82bd") if q < 3 else Color("#cdd3d6"), 0.5))


## 비상벨: 붉은 머리띠가 있는 흰 판, 둥근 크롬 테 안의 큰 단추, 말소리 구멍, 작은 불.
static func bell(n: Node3D, fl: Floors, lab: Node3D) -> void:
	var red := Mk.mat(Color("#cf2a22"), 0.35)
	Mk.soft(n, Vector3(0.128, 0.2, 0.006), Vector3(0, 0, 0.003), Mk.mat(Color("#a9aeb1"), 0.4, 0.3), 0.003)
	Mk.soft(n, Vector3(0.12, 0.192, 0.02), Vector3(0, 0, 0.013), Mk.mat(Color("#f6f5f0"), 0.3), 0.008)
	Mk.box(n, Vector3(0.1, 0.036, 0.0014), Vector3(0, 0.068, 0.0234), red)
	fl._text(lab, "비상벨", Vector3(0, 0.0675, 0.0248), 58, Color.WHITE, Mk.font_b, 0.00042)
	# 단추
	Mk.part(n, Goods.lathe([Vector2(0.041, 0.0), Vector2(0.041, 0.006), Vector2(0.038, 0.01), Vector2(0.0335, 0.01), Vector2(0.032, 0.006), Vector2(0.032, 0.0)], 40), Vector3(0, 0.002, 0.0228), Mk.chrome(), Vector3(90, 0, 0))
	Mk.part(n, Goods.lathe([Vector2(0.03, 0.0), Vector2(0.03, 0.012), Vector2(0.0285, 0.017), Vector2(0.024, 0.02), Vector2(0.012, 0.0215), Vector2(0.0, 0.022)], 40), Vector3(0, 0.002, 0.0228), red, Vector3(90, 0, 0))
	fl._text(lab, "누르세요", Vector3(0, -0.0545, 0.0236), 34, Color("#8b1a14"), Mk.font_b, 0.0004)
	for q in 9:
		Mk.cyl(n, 0.0022, 0.002, Vector3(-0.024 + q * 0.006, -0.0755, 0.0228), Mk.mat(Color("#3b3f42"), 0.6), Vector3(90, 0, 0), -1.0, 8)
	Mk.sph(n, 0.0032, Vector3(0.046, -0.0755, 0.023), Mk.glow(Color("#46d37a"), 1.8), Vector3.ONE, 8)
	for q: Vector2 in [Vector2(-0.05, 0.088), Vector2(0.05, 0.088), Vector2(-0.05, -0.088), Vector2(0.05, -0.088)]:
		Mk.cyl(n, 0.0032, 0.001, Vector3(q.x, q.y, 0.0232), Mk.chrome(), Vector3(90, 0, 0), -1.0, 10)


# --- 거울 모양 (Mirror.shapes: 거울 가운데가 (0,0)) -----------------------------------------------------------

static func arch(w: float, h: float, x: float) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(x + w / 2.0, -h / 2.0)])
	for i in 25:
		p.append(Vector2(x, h / 2.0 - w / 2.0) + Vector2.from_angle(PI * i / 24.0) * w / 2.0)
	p.append(Vector2(x - w / 2.0, -h / 2.0))
	return p


static func pill(w: float, h: float, x: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in rrect(w, h, w / 2.0 - 0.001, 16):
		p.append(q + Vector2(x, 0))
	return p


## 거울 테를 두르는 관
static func rim(n: Node3D, line: PackedVector2Array, r: float, m: Material, z := 0.0) -> void:
	var pts: Array = []
	for p in line:
		pts.append(Vector3(p.x, p.y, z))
	Mk.tube(n, pts, r, m, true)
