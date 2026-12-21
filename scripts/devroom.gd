class_name DevRoom
extends RefCounted
## 1.22.0: 지하 안쪽 방에서 새로 만든 것들: 침구 · 커튼 · 창밖 풍경 · 의자 · 찢어진 벽지 · 문 안쪽 · 러그와 작은 물건.
## 자리는 모두 o(지하의 원점)에서 잰다. f는 Floors.


## 격자로 만든 천. at.call(u, v)가 자리를 돌려준다 (u, v는 0..1). 양쪽에서 보인다.
static func cloth(parent: Node3D, nx: int, ny: int, at: Callable, m: Material, uv := Vector2.ONE) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var v := float(j) / ny
			st.set_uv(Vector2(u, v) * uv)
			st.add_vertex(at.call(u, v))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for k in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	return Mk.part(parent, st.commit(), Vector3.ZERO, Upstairs._two_sided(m))


static func _noise(sd: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = sd
	n.frequency = freq
	return n


## 모서리가 둥근 네모 (y 높이에 누운 고리), 솔기와 테두리에 쓴다
static func _ring(hx: float, hz: float, r: float, y: float) -> Array:
	var out: Array = []
	for q in [[1.0, 1.0, 0.0], [-1.0, 1.0, 90.0], [-1.0, -1.0, 180.0], [1.0, -1.0, 270.0]]:
		for k in 5:
			var a := deg_to_rad(float(q[2]) + k * 22.5)
			out.append(Vector3(float(q[0]) * (hx - r) + cos(a) * r, y, float(q[1]) * (hz - r) + sin(a) * r))
	return out


# --- 침구 -------------------------------------------------------------------------------------------

## 바닥에 놓은 두툼한 매트리스, 개어 놓은 이불, 베개, 긴 베개, 발치에 걸쳐 둔 담요
static func bed(f: Floors, o: Vector3) -> void:
	var n := Node3D.new()
	n.position = o + Vector3(-5.575, 0, -1.3)
	f.add_child(n)
	Mk.soft(n, Vector3(1.95, 0.2, 0.95), Vector3(0, 0.1, 0), Floors._tri_mat(Floors._zigzag_tex(), 3.0), 0.045, Vector3.ZERO, 0.012)
	var pipe := Mk.fabric(Color("#4c8a59"))
	for y in [0.026, 0.176]:
		Mk.tube(n, _ring(0.973, 0.473, 0.05, y), 0.0065, pipe, true)
	f._blob(n.position, 0.975, 0.475, 0.07, 0.5)
	# 개어 놓은 이불: 접힌 쪽이 둥글고 겹마다 조금씩 어긋난다
	var q := Node3D.new()
	q.position = Vector3(-0.69, 0.208, 0.0)
	n.add_child(q)
	var tones := [Color("#7d8fa3"), Color("#8d9cb0"), Color("#8696aa")]
	for k in 3:
		Mk.soft(q, Vector3(0.46 - k * 0.012, 0.052, 0.82 - k * 0.02), Vector3(k * 0.006, 0.026 + k * 0.05, (k % 2) * 0.012), Mk.fabric(tones[k]), 0.025, Vector3(0, [0.0, 1.6, -1.2][k], 0), 0.006)
	# 베개: 가운데가 눌리고 둘레에 솔기가 있다
	var pl := Node3D.new()
	pl.position = Vector3(-0.7, 0.43, 0.0)
	pl.rotation_degrees = Vector3(-90, 94, 0)
	n.add_child(pl)
	var navy := Mk.fabric(Color("#2c3a5c"))
	Mk.part(pl, Mk.pillow_mesh(0.64, 0.42, 0.17), Vector3.ZERO, navy)
	var seam: Array = []
	for k in 12:
		seam.append(Mk.pillow_pt(0.64, 0.42, 0.17, -1.0 + k / 6.0, -1.0))
	for k in 8:
		seam.append(Mk.pillow_pt(0.64, 0.42, 0.17, 1.0, -1.0 + k / 4.0))
	for k in 12:
		seam.append(Mk.pillow_pt(0.64, 0.42, 0.17, 1.0 - k / 6.0, 1.0))
	for k in 8:
		seam.append(Mk.pillow_pt(0.64, 0.42, 0.17, -1.0, 1.0 - k / 4.0))
	Mk.tube(pl, seam, 0.004, Mk.fabric(Color("#1f2a45")), true)
	# 긴 베개: 양 끝이 오므라지고 단추가 달렸다
	var lb := Node3D.new()
	lb.position = Vector3(0.475, 0.308, -0.3)
	lb.rotation_degrees = Vector3(0, 5, 90)
	lb.scale = Vector3(0.93, 1.0, 1.03)
	n.add_child(lb)
	var green := Mk.fabric(Color("#5fae6e"))
	Upstairs._lathe(lb, [[0.004, -0.582], [0.03, -0.594], [0.07, -0.598], [0.1, -0.58], [0.112, -0.54], [0.115, -0.3], [0.112, 0.0], [0.115, 0.3], [0.112, 0.54], [0.1, 0.58], [0.07, 0.598], [0.03, 0.594], [0.004, 0.582]], green, 32)
	for s in [-1.0, 1.0]:
		var rim: Array = []
		for k in 24:
			rim.append(Vector3(cos(TAU * k / 24.0) * 0.107, s * 0.566, sin(TAU * k / 24.0) * 0.107))
		Mk.tube(lb, rim, 0.0045, Mk.fabric(Color("#3f8a52")), true)
		Mk.sph(lb, 0.012, Vector3(0, s * 0.59, 0), Mk.fabric(Color("#3f8a52")), Vector3(1, 0.5, 1), 12)
	# 담요: 구김이 있고 앞쪽으로 늘어진다
	var wr := _noise(7, 1.9)
	var fine := _noise(21, 6.0)
	var top := 0.212
	var sheet := func(u: float, v: float) -> Vector3:
		var s := v * 0.79
		var x := 0.1 + u * 0.83 + 0.022 * sin(v * 5.0 + 0.6) + 0.012 * wr.get_noise_2d(u * 2.0, v * 2.0)
		var edge := smoothstep(0.0, 0.07, u) * smoothstep(0.0, 0.07, 1.0 - u) * smoothstep(0.0, 0.08, v)
		var h := 0.006 + edge * (0.016 + 0.034 * maxf(0.0, wr.get_noise_2d(u * 1.6 + 3.0, v * 1.2)) + 0.008 * absf(fine.get_noise_2d(u, v * 0.6)) + 0.006 * sin(u * 17.0 + v * 5.0))
		var flat := 0.585
		var r := 0.055
		var arc := r * PI / 2.0
		if s < flat:
			return Vector3(x, top + h, -0.13 + s)
		if s < flat + arc:
			var a := (s - flat) / r
			return Vector3(x, top - r + cos(a) * (r + h), -0.13 + flat + sin(a) * (r + h))
		var d := s - flat - arc
		return Vector3(x, top - r - d, -0.13 + flat + r + h + 0.012 * sin(u * 21.0 + 1.0) * d / 0.12)
	var wool := Mk.fabric(Color("#d9ccb3"))
	cloth(n, 46, 34, sheet, wool, Vector2(1.4, 1.2))
	var hem: Array = []
	var hem2: Array = []
	for k in 25:
		hem.append((sheet.call(k / 24.0, 0.0) as Vector3) + Vector3(0, 0.004, 0))
		hem2.append(sheet.call(k / 24.0, 1.0))
	Mk.tube(n, hem, 0.0075, wool)
	Mk.tube(n, hem2, 0.004, wool)
	for v0 in [0.1, 0.14, 0.2]:
		var band: Array = []
		for k in 33:
			band.append((sheet.call(k / 32.0, v0) as Vector3) + Vector3(0, 0.0012, 0))
		Mk.tube(n, band, 0.0028, Mk.fabric(Color("#8c6f55")))
	f._husky(o + Vector3(-5.86, 0.2, -1.1), 70.0)
	f._hedgehog(o + Vector3(-5.9, 0.2, -1.5), 50.0)
	# 충전 중인 휴대폰과 벽 콘센트
	f._plate(o + Vector3(-4.42, 0.3, -1.797), "outlet", 180.0)
	var white := Mk.mat(Color("#f2f1ed"), 0.4)
	Mk.soft(f, Vector3(0.036, 0.036, 0.04), o + Vector3(-4.42, 0.3, -1.765), white, 0.006)
	var ph := o + Vector3(-5.66, 0.222, -1.02)
	f._cable(f, [o + Vector3(-4.42, 0.29, -1.745), o + Vector3(-4.43, 0.12, -1.73), o + Vector3(-4.5, 0.012, -1.6), o + Vector3(-4.55, 0.012, -1.5), o + Vector3(-4.585, 0.14, -1.44), o + Vector3(-4.7, 0.228, -1.46),
			o + Vector3(-5.1, 0.222, -1.46), o + Vector3(-5.5, 0.218, -1.36), o + Vector3(-5.62, 0.218, -1.2), ph + Vector3(0, 0, -0.07)], 0.0019, Floors._cable_mat(Color("#f0efeb")))
	var p := Node3D.new()
	p.position = ph
	p.rotation_degrees.y = -4.0
	f.add_child(p)
	Mk.soft(p, Vector3(0.072, 0.0085, 0.15), Vector3.ZERO, Mk.mat(Color("#3a3d45"), 0.35, 0.4), 0.004)
	Mk.box(p, Vector3(0.067, 0.0008, 0.145), Vector3(0, 0.0045, 0), Mk.mat(Color("#0b0c0f"), 0.08))


# --- 창 ---------------------------------------------------------------------------------------------

## 창 너머 이웃 지붕들. 하늘은 뒤에 있는 판이 시간과 날씨를 따라 바뀌고, 이 그림은 건물만 가린다.
static func view_tex(night: bool) -> ImageTexture:
	var w := 520
	var h := 360
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.6, 0.65, 0.7, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# 먼 건물
	var x := -10
	while x < w:
		var bw := rng.randi_range(46, 92)
		var top := rng.randi_range(150, 205)
		var c := Color("#aeb6c0").lightened(rng.randf_range(0.0, 0.12)) if not night else Color("#1d2231").lightened(rng.randf_range(0.0, 0.05))
		im.fill_rect(Rect2i(x, top, bw, h - top), c)
		for wy in range(top + 10, h, 15):
			for wx in range(x + 7, x + bw - 8, 13):
				var lit := night and rng.randf() < 0.3
				im.fill_rect(Rect2i(wx, wy, 6, 8), Color("#e8bd78") if lit else (c.darkened(0.12)))
		x += bw + rng.randi_range(-4, 10)
	# 가까운 집: 벽돌 빌라와 옥상 난간, 물탱크
	var near := [[-20, 206, 178, "#a8775f"], [150, 236, 150, "#cdc4b2"], [292, 190, 128, "#98a0a4"], [414, 222, 140, "#b58a70"]]
	for b: Array in near:
		var bx: int = b[0]
		var by: int = b[1]
		var bw2: int = b[2]
		var wall := Color(str(b[3]))
		if night:
			wall = wall.darkened(0.78).lerp(Color("#1a2033"), 0.4)
		im.fill_rect(Rect2i(bx, by, bw2, h - by), wall)
		im.fill_rect(Rect2i(bx - 3, by - 7, bw2 + 6, 8), wall.lightened(0.12))
		im.fill_rect(Rect2i(bx - 3, by + 1, bw2 + 6, 3), wall.darkened(0.25))
		for py in range(by + 4, h, 5):
			im.fill_rect(Rect2i(bx, py, bw2, 1), wall.darkened(0.05))
		for wy2 in range(by + 20, h, 52):
			for wx2 in range(bx + 16, bx + bw2 - 30, 44):
				var lit2 := night and rng.randf() < 0.45
				im.fill_rect(Rect2i(wx2 - 2, wy2 - 2, 30, 32), wall.lightened(0.28) if not night else wall.lightened(0.07))
				im.fill_rect(Rect2i(wx2, wy2, 26, 28), Color("#ffd596") if lit2 else (Color("#5f7387") if not night else Color("#10141f")))
				im.fill_rect(Rect2i(wx2 + 12, wy2, 2, 28), wall.lightened(0.2) if not night else wall)
				if not lit2 and not night:
					im.fill_rect(Rect2i(wx2 + 2, wy2 + 2, 8, 9), Color("#8ea3b5"))
	var tank := Color("#4f7fa8") if not night else Color("#172338")
	im.fill_rect(Rect2i(318, 160, 34, 30), tank)
	im.fill_rect(Rect2i(318, 160, 34, 5), tank.lightened(0.2))
	im.fill_rect(Rect2i(316, 186, 38, 4), tank.darkened(0.3))
	var pole := Color("#5a5f66") if not night else Color("#0d1018")
	im.fill_rect(Rect2i(236, 176, 2, 60), pole)
	for k in 4:
		im.fill_rect(Rect2i(228 + k, 180 + k * 7, 18 - k * 2, 1), pole)
	im.fill_rect(Rect2i(462, 96, 6, 264), pole)
	im.fill_rect(Rect2i(440, 112, 50, 3), pole)
	for k in 3:
		for px in w:
			var t := float(px) / 462.0
			var sag := 26.0 * 4.0 * t * (1.0 - t) if t < 1.0 else -(t - 1.0) * 120.0 * 0.4
			var py2 := int(112.0 + k * 9.0 + sag + (1.0 - minf(t, 1.0)) * 22.0)
			if py2 > 0 and py2 < h - 1:
				im.fill_rect(Rect2i(px, py2, 1, 2), pole)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


static func window(f: Floors, o: Vector3) -> void:
	var wx := -5.6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	var q := QuadMesh.new()
	q.size = Vector2(1.3, 0.9)
	var v := Mk.part(f, q, o + Vector3(wx, 1.45, -1.7885), m)
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.view_mat = m
	f.view_texs = [view_tex(false), view_tex(true)]
	m.albedo_texture = f.view_texs[0]
	# 커튼봉
	var wood := Mk.mat(Color("#c2a27c"), 0.55)
	var rz := -1.632
	Mk.cyl(f, 0.0115, 1.82, o + Vector3(wx, 2.1, rz), wood, Vector3(0, 0, 90), -1.0, 16)
	for s in [-1.0, 1.0]:
		Mk.sph(f, 0.021, o + Vector3(wx + s * 0.925, 2.1, rz), wood, Vector3.ONE, 14)
		Mk.cyl(f, 0.008, 0.165, o + Vector3(wx + s * 0.86, 2.1, -1.718), wood, Vector3(90, 0, 0), -1.0, 12)
		Mk.cyl(f, 0.026, 0.008, o + Vector3(wx + s * 0.86, 2.1, -1.796), wood, Vector3(90, 0, 0), -1.0, 18)
	# 양쪽으로 묶어 둔 커튼: 묶은 곳에서 좁아졌다가 다시 퍼진다
	var linen := Mk.fabric(Color("#e6dfcd")).duplicate() as StandardMaterial3D
	linen.backlight_enabled = true
	linen.backlight = Color(0.42, 0.4, 0.36)
	var ring := Mk.mat(Color("#a88a66"), 0.5)
	for s in [-1.0, 1.0]:
		var out_x: float = wx + s * 0.87
		var drape := func(u: float, k: float) -> Vector3:
			var tie := exp(-pow((k - 0.66) / 0.17, 2.0))
			var wide := 0.4 * (1.0 - 0.62 * tie) * (1.0 - 0.12 * k)
			var ph := TAU * 7.0 * u
			var amp := 0.026 * (1.0 - 0.45 * tie) * (0.75 + 0.35 * k)
			return Vector3(out_x - s * (u * wide + sin(ph * 2.0) * 0.004), 2.078 - k * 1.2 - 0.012 * sin(u * PI) * tie, rz + sin(ph + k * 0.9) * amp + 0.006 * sin(u * 9.0 + k * 4.0))
		var mi := cloth(f, 84, 26, drape, linen, Vector2(3.0, 4.0))
		mi.position = o
		var band: Array = []
		for k in 20:
			var a := TAU * k / 20.0
			band.append(o + Vector3(out_x - s * (0.07 + cos(a) * 0.085), 1.286 + 0.022 * cos(a), rz + sin(a) * 0.034))
		Mk.tube(f, band, 0.0095, Mk.fabric(Color("#b98f6a")), true)
		Mk.cyl(f, 0.005, 0.12, o + Vector3(out_x + s * 0.02, 1.31, -1.74), ring, Vector3(90, 0, 0), -1.0, 10)
		for k in 7:
			var rx: float = out_x - s * (0.018 + k * 0.058)
			var loop: Array = []
			for j in 14:
				loop.append(o + Vector3(rx, 2.1 + cos(TAU * j / 14.0) * 0.0185, rz + sin(TAU * j / 14.0) * 0.0185))
			Mk.tube(f, loop, 0.0024, ring, true)


# --- 의자 -------------------------------------------------------------------------------------------

const BACK_H := 0.64


static func _back_w(y: float) -> float:
	var r := 0.07
	var d := minf(y, BACK_H - y)
	var w := 0.205 + 0.02 * sin(PI * clampf(y / BACK_H, 0.0, 1.0))
	return w - r + sqrt(maxf(0.0, r * r - pow(maxf(0.0, r - d), 2.0)))


static func _back_z(x: float, y: float) -> float:
	return -0.04 * exp(-pow((y - 0.17) / 0.17, 2.0)) - 0.045 * pow(absf(x) / 0.225, 2.0) + 0.028 * pow(y / BACK_H, 2.0)


## 사무용 의자: 허리가 나온 그물 등받이, 머리 받침, 도톰한 앉는 자리, 높이 조절 손잡이, 바퀴 다섯 개. 앞은 -z.
static func chair(ch: Node3D) -> void:
	var wf := Mk.mat(Color("#eeeeea"), 0.42)
	var pad := Mk.fabric(Color("#1c1d21"))
	var dark := Mk.mat(Color("#26272b"), 0.5, 0.4)
	var rub := Mk.mat(Color("#121314"), 0.6)
	# 앉는 자리
	Mk.soft(ch, Vector3(0.5, 0.072, 0.48), Vector3(0, 0.48, -0.005), pad, 0.033, Vector3.ZERO, 0.012)
	Mk.soft(ch, Vector3(0.46, 0.026, 0.43), Vector3(0, 0.435, 0.0), wf, 0.011)
	Mk.tube(ch, _ring(0.2495, 0.2395, 0.034, 0.476).map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, -0.005)), 0.0028, Mk.fabric(Color("#34363c")), true)
	Mk.soft(ch, Vector3(0.2, 0.05, 0.25), Vector3(0, 0.4, 0.02), dark, 0.014)
	for s in [-1.0, 1.0]:
		Mk.tube(ch, [Vector3(s * 0.09, 0.4, -0.04), Vector3(s * 0.2, 0.402, -0.05), Vector3(s * 0.235, 0.398, -0.055)], 0.005, dark)
		Mk.soft(ch, Vector3(0.05, 0.008, 0.026), Vector3(s * 0.25, 0.397, -0.056), rub, 0.0035)
	# 등받이
	var bk := Node3D.new()
	bk.position = Vector3(0, 0.545, 0.245)
	bk.rotation_degrees.x = 10.0
	ch.add_child(bk)
	var net := StandardMaterial3D.new()
	net.albedo_color = Color(0.085, 0.088, 0.1, 0.9)
	net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net.roughness = 0.9
	net.metallic_specular = 0.2
	cloth(bk, 14, 20, func(u: float, v: float) -> Vector3:
		var y := 0.004 + v * (BACK_H - 0.008)
		var x := (u * 2.0 - 1.0) * _back_w(y)
		return Vector3(x, y, _back_z(x, y)), net)
	var rim: Array = []
	for k in 25:
		var y := BACK_H * (0.5 - 0.5 * cos(PI * k / 24.0))
		rim.append(Vector3(_back_w(y), y, _back_z(_back_w(y), y)))
	for k in range(23, 0, -1):
		var y := BACK_H * (0.5 - 0.5 * cos(PI * k / 24.0))
		rim.append(Vector3(-_back_w(y), y, _back_z(_back_w(y), y)))
	# 위아래 가장자리는 가운데를 지나가게 잇는다
	var lo: Array = []
	var hi: Array = []
	for k in 7:
		var x := (-1.0 + k / 3.0) * _back_w(0.0)
		lo.append(Vector3(x, 0.0, _back_z(x, 0.0)))
		hi.append(Vector3(-x, BACK_H, _back_z(x, BACK_H)))
	var loop: Array = lo.slice(0, 6)
	loop.append_array(rim.slice(0, 25))
	loop.append_array(hi.slice(1, 6))
	loop.append_array(rim.slice(25))
	Mk.tube(bk, loop, 0.0125, wf, true)
	Mk.soft(bk, Vector3(0.3, 0.1, 0.022), Vector3(0, 0.17, -0.016), Mk.mat(Color("#202126"), 0.7), 0.01)
	Mk.tube(bk, [Vector3(-0.2, 0.2, -0.04), Vector3(-0.11, 0.2, 0.012), Vector3(0, 0.2, 0.03), Vector3(0.11, 0.2, 0.012), Vector3(0.2, 0.2, -0.04)], 0.011, wf)
	# 등판을 받치는 기둥
	var b := bk.transform
	Mk.tube(ch, [Vector3(0, 0.4, 0.1), Vector3(0, 0.4, 0.22), Vector3(0, 0.45, 0.295), b * Vector3(0, 0.08, 0.05), b * Vector3(0, 0.2, 0.034), b * Vector3(0, 0.5, 0.052), b * Vector3(0, 0.66, 0.052)], 0.0165, wf)
	# 머리 받침
	var hd := Node3D.new()
	hd.position = Vector3(0, 0.79, 0.012)
	hd.rotation_degrees.x = -7.0
	bk.add_child(hd)
	Mk.soft(hd, Vector3(0.29, 0.135, 0.06), Vector3.ZERO, pad, 0.028, Vector3.ZERO, 0.006)
	Mk.soft(hd, Vector3(0.2, 0.07, 0.02), Vector3(0, 0, 0.034), wf, 0.008)
	Mk.tube(bk, [Vector3(0, 0.64, 0.05), Vector3(0, 0.72, 0.06), Vector3(0, 0.79, 0.052)], 0.011, wf)
	# 팔걸이
	for s in [-1.0, 1.0]:
		Mk.tube(ch, [Vector3(s * 0.12, 0.415, 0.05), Vector3(s * 0.25, 0.415, 0.05), Vector3(s * 0.286, 0.435, 0.05), Vector3(s * 0.294, 0.48, 0.05), Vector3(s * 0.294, 0.64, 0.05)], 0.0135, wf)
		Mk.soft(ch, Vector3(0.042, 0.11, 0.06), Vector3(s * 0.294, 0.565, 0.05), wf, 0.012)
		Mk.soft(ch, Vector3(0.088, 0.03, 0.27), Vector3(s * 0.29, 0.66, 0.015), rub, 0.013, Vector3.ZERO, 0.003)
	# 기둥과 다리, 바퀴
	Mk.cyl(ch, 0.0145, 0.2, Vector3(0, 0.3, 0), Mk.chrome(), Vector3.ZERO, -1.0, 20)
	Mk.cyl(ch, 0.027, 0.15, Vector3(0, 0.17, 0), dark, Vector3.ZERO, 0.025, 22)
	Upstairs._lathe(ch, [[0.028, 0.128], [0.042, 0.12], [0.05, 0.1], [0.05, 0.075], [0.036, 0.062], [0.004, 0.06]], wf, 30)
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var dir := Vector3(cos(a), 0, sin(a))
		Mk.tube(ch, [dir * 0.03 + Vector3(0, 0.1, 0), dir * 0.13 + Vector3(0, 0.097, 0), dir * 0.23 + Vector3(0, 0.086, 0), dir * 0.292 + Vector3(0, 0.074, 0)], 0.0165, wf)
		var yaw := -rad_to_deg(a)
		Mk.cyl(ch, 0.006, 0.03, dir * 0.288 + Vector3(0, 0.055, 0), Mk.chrome(), Vector3.ZERO, -1.0, 10)
		Mk.soft(ch, Vector3(0.05, 0.02, 0.03), dir * 0.294 + Vector3(0, 0.044, 0), rub, 0.009, Vector3(0, yaw, 0))
		for sw in [-1.0, 1.0]:
			var side := Vector3(-dir.z, 0, dir.x)
			Mk.cyl(ch, 0.025, 0.013, dir * 0.3 + side * (float(sw) * 0.0125) + Vector3(0, 0.025, 0), rub, Vector3(90, yaw, 0), -1.0, 18)
			Mk.cyl(ch, 0.01, 0.0145, dir * 0.3 + side * (float(sw) * 0.0125) + Vector3(0, 0.025, 0), Mk.mat(Color("#8d9196"), 0.4, 0.4), Vector3(90, yaw, 0), -1.0, 12)


# --- 벽 ---------------------------------------------------------------------------------------------

## 벽지가 찢어진 자리: 들쭉날쭉한 가장자리, 안쪽의 누런 초배지, 아래로 말려 내려온 조각
static func peel(f: Floors, o: Vector3) -> void:
	var torn := Mk.mat(Color("#f3eee1"), 0.95)
	var base := Floors._surf("", 1.4, 0.95, "paper_n", 0.8, "", Color("#d8ccb3"))
	var glue := Mk.mat(Color("#c9bb9d"), 0.95)
	var back := Mk.mat(Color("#f0ead9"), 0.9)
	var i := 0
	for pp in [[Vector3(-6.599, 1.98, -1.25), Vector2(0.36, 0.2), 90.0], [Vector3(-6.599, 1.42, -0.8), Vector2(0.2, 0.3), 90.0],
			[Vector3(-6.599, 2.2, -0.3), Vector2(0.26, 0.13), 90.0], [Vector3(-6.599, 0.72, -1.5), Vector2(0.2, 0.15), 90.0],
			[Vector3(-5.5, 2.14, 1.799), Vector2(0.2, 0.11), 180.0], [Vector3(-3.111, 1.95, -1.4), Vector2(0.16, 0.12), -90.0]]:
		i += 1
		var n := Node3D.new()
		n.position = o + (pp[0] as Vector3)
		n.rotation_degrees.y = float(pp[2])
		f.add_child(n)
		var sz: Vector2 = pp[1]
		var big := _noise(30 + i, 0.9)
		var small := _noise(60 + i, 5.0)
		var out: Array = [[], [], []]
		var cnt := 46
		for k in cnt:
			var a := TAU * k / cnt
			var d := Vector2(cos(a), sin(a))
			var r := 0.5 * (0.86 + 0.5 * big.get_noise_2d(d.x * 1.3, d.y * 1.3) + 0.2 * small.get_noise_2d(d.x * 1.5, d.y * 1.5))
			var jag := 0.012 + 0.012 * absf(small.get_noise_2d(d.x * 4.0 + 9.0, d.y * 4.0))
			out[0].append(d * r * sz + d * jag)
			out[1].append(d * r * sz)
			out[2].append(Vector2(0.08, -0.06) * sz + d * sz * 0.17 * (1.0 + 0.9 * small.get_noise_2d(d.x * 1.2 + 4.0, d.y * 1.2)))
		_flat(n, out[0], 0.0006, torn)
		_flat(n, out[1], 0.0012, base)
		_flat(n, out[2], 0.0018, glue)
		# 아래 가장자리에서 앞으로 말린 조각
		var low := -0.38 * sz.y
		var wide := 0.55 * sz.x
		var rr := 0.013 + 0.02 * sz.y
		cloth(n, 10, 12, func(u: float, v: float) -> Vector3:
			var th := v * deg_to_rad(235.0)
			var rad := rr * (1.0 - 0.45 * v) * (0.85 + 0.3 * u)
			return Vector3((u - 0.5) * wide * (1.0 - 0.18 * v) - 0.06 * sz.x, low + 0.01 * sin(u * 8.0) - sin(th) * rad * 0.4 + (1.0 - cos(th)) * rad * 0.5, 0.002 + (1.0 - cos(th)) * rad * 0.7 + sin(th) * rad * 0.4), back)


static func _flat(n: Node3D, pts: Array, z: float, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector2.ZERO
	for p: Vector2 in pts:
		c += p / pts.size()
	for k in pts.size():
		for p: Vector2 in [c, pts[(k + 1) % pts.size()], pts[k]]:
			st.set_normal(Vector3.BACK)
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, p.y, z))
	st.generate_tangents()
	var mi := Mk.part(n, st.commit(), Vector3.ZERO, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 방 안쪽에서 보이는 문: 두 칸 몰딩과 손잡이 받침, 경첩. pv는 문짝의 축.
static func door(pv: Node3D) -> void:
	var wood := Mk.mat(Color("#7d5034"), 0.55)
	var deep := Mk.mat(Color("#84563a"), 0.6)
	for r in [[0.17, 0.86], [1.06, 1.86]]:
		var y0: float = r[0]
		var y1: float = r[1]
		var h := y1 - y0
		for x in [0.11, 0.59]:
			Mk.box(pv, Vector3(0.024, h + 0.024, 0.012), Vector3(x, (y0 + y1) / 2.0, -0.026), wood)
		for y in [y0, y1]:
			Mk.box(pv, Vector3(0.456, 0.024, 0.012), Vector3(0.35, y, -0.026), wood)
		Mk.box(pv, Vector3(0.36, h - 0.1, 0.008), Vector3(0.35, (y0 + y1) / 2.0, -0.025), deep)
	var brass := Mk.mat(Color("#d8b25a"), 0.3, 0.7)
	for z in [-0.026, 0.026]:
		Mk.cyl(pv, 0.031, 0.006, Vector3(0.62, 1.0, z), brass, Vector3(90, 0, 0), -1.0, 26)
		Mk.cyl(pv, 0.011, 0.02, Vector3(0.62, 1.0, z * 1.2), brass, Vector3(90, 0, 0), -1.0, 14)
	for y in [0.22, 1.0, 1.8]:
		Mk.cyl(pv, 0.007, 0.09, Vector3(-0.002, y, -0.027), brass, Vector3.ZERO, -1.0, 12)


# --- 바닥에 놓인 것 ---------------------------------------------------------------------------------

static func things(f: Floors, o: Vector3) -> void:
	# 러그: 짜임이 보이는 두꺼운 천, 줄무늬와 술
	var rg := Node3D.new()
	rg.position = o + Vector3(-4.98, 0.0, -0.12)
	rg.rotation_degrees.y = 2.0
	f.add_child(rg)
	Mk.soft(rg, Vector3(1.5, 0.012, 0.92), Vector3(0, 0.007, 0), Mk.fabric(Color("#cfc5ae")), 0.0055)
	for x in [-0.66, -0.62, -0.5, 0.5, 0.62, 0.66]:
		Mk.box(rg, Vector3(0.016 if absf(x) != 0.5 else 0.05, 0.002, 0.915), Vector3(x, 0.0135, 0), Mk.fabric(Color("#7c8f86") if absf(x) != 0.5 else Color("#a9b3a0")))
	var fr := Node3D.new()
	rg.add_child(fr)
	var yarn := Mk.fabric(Color("#ddd4bf"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for s in [-1.0, 1.0]:
		for k in 44:
			Mk.box(fr, Vector3(0.052, 0.005, 0.008), Vector3(s * 0.774, 0.005, -0.45 + k * 0.0209), yarn, Vector3(0, rng.randf_range(-14, 14), 0))
	Mk.merge(fr)
	f._blob(rg.position, 0.75, 0.46, 0.02, 0.8, 2.0)
	# 슬리퍼
	for k in 2:
		var s2 := Node3D.new()
		s2.position = o + Vector3(-3.36 - k * 0.125, 0, 0.78 + k * 0.03)
		s2.rotation_degrees.y = 96.0 - k * 13.0
		f.add_child(s2)
		var sole := Mk.mat(Color("#34373e"), 0.85)
		var inner := Mk.fabric(Color("#b9b2a4"))
		for q in [[0.0, 0.018, sole, 0.0], [0.019, 0.007, inner, 0.004]]:
			var y := float(q[0]) + float(q[1]) / 2.0
			Mk.cyl(s2, 0.049 - float(q[3]), float(q[1]), Vector3(0, y, -0.077), q[2], Vector3.ZERO, -1.0, 26)
			Mk.cyl(s2, 0.04 - float(q[3]), float(q[1]), Vector3(0, y, 0.087), q[2], Vector3.ZERO, -1.0, 26)
			for j in 8:
				var z := -0.077 + (j + 0.5) * 0.0205
				Mk.box(s2, Vector3(2.0 * (lerpf(0.049, 0.04, (j + 0.5) / 8.0) - float(q[3])) * 0.985, float(q[1]), 0.0215), Vector3(0, y, z), q[2])
		var felt := Mk.fabric(Color("#5d6673"))
		cloth(s2, 18, 12, func(u: float, v: float) -> Vector3:
			var a := PI * u
			var z := 0.022 - v * 0.142
			var toe := clampf((0.126 + z) / 0.049, 0.0, 1.0)
			var w := 0.052 * sqrt(clampf(1.0 - pow(1.0 - toe, 2.0), 0.0, 1.0))
			return Vector3(-cos(a) * w, 0.012 + sin(a) * (0.03 + 0.028 * toe) * (0.35 + 0.65 * toe), z), felt)
		var lip: Array = []
		for j in 13:
			var a := PI * j / 12.0
			lip.append(Vector3(-cos(a) * 0.0525, 0.012 + sin(a) * 0.059, 0.022))
		Mk.tube(s2, lip, 0.004, Mk.fabric(Color("#454c57")))
	# 휴지통과 구긴 종이
	var b := o + Vector3(-4.2, 0, -1.6)
	var tin := Node3D.new()
	tin.position = b
	f.add_child(tin)
	Upstairs._lathe(tin, [[0.004, 0.004], [0.088, 0.004], [0.094, 0.012], [0.117, 0.268], [0.121, 0.272], [0.117, 0.276], [0.112, 0.268], [0.09, 0.016], [0.004, 0.014]], Mk.mat(Color("#8f9aa0"), 0.45, 0.35), 34)
	var paper := Mk.mat(Color("#f1eee4"), 0.95)
	for q in [[Vector3(-0.03, 0.17, 0.02), 0.045], [Vector3(0.045, 0.18, -0.02), 0.04], [Vector3(0.0, 0.21, 0.04), 0.036], [Vector3(-0.02, 0.2, -0.05), 0.038]]:
		_crumple(tin, q[0], q[1], paper, int((q[0] as Vector3).x * 1000.0))
	_crumple(f, b + Vector3(0.2, 0.026, 0.12), 0.03, paper, 77)
	f._blob(b, 0.07, 0.07, 0.06, 0.62)
	f._block(Vector3(0.24, 0.8, 0.24), b + Vector3(0, 0.4, 0))
	# 포스터 네 귀퉁이의 종이테이프
	for q in [[-0.145, 1.725, 42.0], [0.145, 1.72, -40.0], [-0.142, 1.318, -38.0], [0.146, 1.316, 44.0]]:
		Mk.box(f, Vector3(0.062, 0.017, 0.0012), o + Vector3(-3.45 + float(q[0]), float(q[1]), -1.7935), Mk.mat(Color("#e7d6a6"), 0.8), Vector3(0, 0, float(q[2])))


## 구긴 종이 뭉치
static func _crumple(parent: Node3D, at: Vector3, r: float, m: Material, sd: int) -> void:
	var n := _noise(sd + 100, 3.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var pt := func(i: int, j: int) -> Vector3:
		var a := TAU * (i % 9) / 9.0
		var b := PI * j / 6.0
		var d := Vector3(cos(a) * sin(b), cos(b), sin(a) * sin(b))
		return d * r * (1.0 + 0.75 * n.get_noise_3dv(d * 1.4))
	for j in 6:
		for i in 9:
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.add_vertex(pt.call(c[0], c[1]))
	st.generate_normals()
	Mk.part(parent, st.commit(), at, Upstairs._two_sided(m))


# --- 1.22: 모니터에 띄운 코드 편집기 -----------------------------------------------------------------

## 큰 모니터의 그림: 파일 목록, 색이 들어간 코드 (벽 메모의 "곰 귀 더 동그랗게", "고래는 더 크게"를 고치는 중),
## 아래 출력 창, 맨 아래 상태 줄. f: 그 위에 그리는 1024 × 576 Control.
static func draw_code(cv: Control) -> void:
	var mono: Font = Mk.dot if Mk.dot != null else Mk.font_r
	var ui: Font = Mk.font_r
	var bg := Color("#1e2023")
	cv.draw_rect(Rect2(0, 0, 1024, 576), bg)
	# title bar
	cv.draw_rect(Rect2(0, 0, 1024, 28), Color("#2a2c30"))
	for i in 3:
		cv.draw_circle(Vector2(16 + i * 20, 14), 5.5, [Color("#e2685f"), Color("#e8b44f"), Color("#6cbf5a")][i])
	_s(cv, ui, Vector2(512, 19), "plush.gd  ·  골목 뽑기방", 14, Color("#a9b0b8"), 1)
	# files
	cv.draw_rect(Rect2(0, 28, 196, 520), Color("#25272b"))
	_s(cv, ui, Vector2(16, 54), "파일", 14, Color("#7f8790"))
	var files := [["▾ scripts", 0], ["main.gd", 1], ["floors.gd", 1], ["machine.gd", 1], ["plush.gd", 1], ["shelf.gd", 1], ["restroom.gd", 1],
		["▾ assets", 0], ["fonts", 1], ["sounds", 1], ["▸ docs", 0]]
	for i in files.size():
		var y := 82.0 + i * 25.0
		if files[i][0] == "plush.gd":
			cv.draw_rect(Rect2(0, y - 17, 196, 24), Color("#34373d"))
		_s(cv, mono, Vector2(16 + int(files[i][1]) * 16, y), str(files[i][0]), 16, Color("#d0d5db") if files[i][0] == "plush.gd" else Color("#aab1b9"))
	# tabs
	cv.draw_rect(Rect2(196, 28, 828, 32), Color("#2a2c30"))
	cv.draw_rect(Rect2(196, 28, 132, 32), bg)
	cv.draw_rect(Rect2(196, 28, 132, 2), Color("#e8a33d"))
	_s(cv, mono, Vector2(212, 50), "plush.gd  ×", 15, Color("#d8dde3"))
	_s(cv, mono, Vector2(344, 50), "floors.gd", 15, Color("#7f8790"))
	# code
	const KW := Color("#d08ad6")
	const FN := Color("#e3d18a")
	const TY := Color("#6fc8b5")
	const NU := Color("#b9d6a3")
	const CM := Color("#7b8f74")
	const TX := Color("#d6dbe0")
	var lines := [
		[[CM, "## 곰: 동그란 귀 두 개, 짧은 팔"]],
		[[KW, "static func "], [FN, "_bear"], [TX, "(r: "], [TY, "Node3D"], [TX, ", s: "], [TY, "float"], [TX, ", c: "], [TY, "Color"], [TX, ") -> "], [TY, "void"], [TX, ":"]],
		[[TX, "    "], [KW, "var "], [TX, "body := Mk.sph(r, "], [NU, "0.11"], [TX, " * s, "], [TY, "Vector3"], [TX, "("], [NU, "0"], [TX, ", "], [NU, "0.1"], [TX, ", "], [NU, "0"], [TX, "), mat(c))"]],
		[[TX, "    "], [KW, "var "], [TX, "head := Mk.sph(r, "], [NU, "0.09"], [TX, " * s, "], [TY, "Vector3"], [TX, "("], [NU, "0"], [TX, ", "], [NU, "0.24"], [TX, ", "], [NU, "0"], [TX, "), mat(c))"]],
		[[TX, "    "], [CM, "# 귀를 더 동그랗게 (벽에 붙인 메모)"]],
		[[TX, "    "], [KW, "for "], [TX, "sx "], [KW, "in "], [TX, "["], [NU, "-1.0"], [TX, ", "], [NU, "1.0"], [TX, "]:"]],
		[[TX, "        "], [KW, "var "], [TX, "ear := Mk.sph(r, "], [NU, "0.04"], [TX, " * s, "], [TY, "Vector3"], [TX, "(sx * "], [NU, "0.07"], [TX, ", "], [NU, "0.31"], [TX, ", "], [NU, "0"], [TX, "))"]],
		[[TX, "        "], [TX, "ear.scale = "], [TY, "Vector3"], [TX, "("], [NU, "1"], [TX, ", "], [NU, "1"], [TX, ", "], [NU, "0.7"], [TX, ")"]],
		[[TX, "    "], [FN, "_face"], [TX, "(r, s, "], [TY, "Vector3"], [TX, "("], [NU, "0"], [TX, ", "], [NU, "0.24"], [TX, ", "], [NU, "0.085"], [TX, "))"]],
		[],
		[[CM, "## 고래: 더 크게, 꼬리는 위로"]],
		[[KW, "static func "], [FN, "_whale"], [TX, "(r: "], [TY, "Node3D"], [TX, ", s: "], [TY, "float"], [TX, ", c: "], [TY, "Color"], [TX, ") -> "], [TY, "void"], [TX, ":"]],
		[[TX, "    "], [KW, "var "], [TX, "w := "], [NU, "1.4"], [TX, " * s  "], [CM, "# 1.2 → 1.4"]],
		[[TX, "    "], [TX, "Mk.sph(r, "], [NU, "0.16"], [TX, " * w, "], [TY, "Vector3"], [TX, "("], [NU, "0"], [TX, ", "], [NU, "0.12"], [TX, ", "], [NU, "0"], [TX, "), mat(c))"]],
		[[TX, "    "], [FN, "_tail"], [TX, "(r, w, c)"]],
	]
	for i in lines.size():
		var y := 88.0 + i * 22.0
		_s(cv, mono, Vector2(244, y), str(120 + i), 15, Color("#5d646c"), 2)
		var x := 262.0
		for seg in lines[i]:
			_s(cv, mono, Vector2(x, y), str(seg[1]), 16, seg[0])
			x += mono.get_string_size(str(seg[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		if i == 4:
			cv.draw_rect(Rect2(x + 2, y - 15, 2, 19), Color("#e8e8e8"))
	cv.draw_rect(Rect2(196, 88 + 4 * 22 - 17, 828, 22), Color(1, 1, 1, 0.04))
	# output
	cv.draw_rect(Rect2(196, 432, 828, 1), Color("#3a3d43"))
	cv.draw_rect(Rect2(196, 433, 828, 115), Color("#1a1c1f"))
	_s(cv, ui, Vector2(212, 456), "출력", 14, Color("#d8dde3"))
	_s(cv, ui, Vector2(262, 456), "문제 0", 14, Color("#7f8790"))
	var out := [["인형 302종을 불러왔어요", Color("#9fd29a")], ["곰 귀 모양을 바꿨어요 · 다시 그리는 중…", Color("#c9ced4")], ["집게 시험 5대 모두 통과", Color("#9fd29a")]]
	for i in out.size():
		_s(cv, mono, Vector2(212, 486 + i * 22), str(out[i][0]), 15, out[i][1])
	# status bar
	cv.draw_rect(Rect2(0, 548, 1024, 28), Color("#2a2c30"))
	_s(cv, ui, Vector2(14, 567), "main", 13, Color("#a9b0b8"))
	_s(cv, ui, Vector2(1010, 567), "줄 124 · 칸 21   UTF-8   탭 4", 13, Color("#a9b0b8"), 2)


static func _s(cv: Control, f: Font, at: Vector2, t: String, px: int, c: Color, al := 0) -> void:
	var w := 0.0 if al == 0 else f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	cv.draw_string(f, at - Vector2(w if al == 2 else w / 2.0, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
