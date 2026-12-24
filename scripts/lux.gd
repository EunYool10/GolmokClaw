extends RefCounted
## 1.25.0: 고급 마감 도구. 1층 · 2층 · 지하 · 통로를 다시 꾸밀 때 같이 쓴다. 모두 static.
## 벽 위의 것은 벽면 위의 두 점 a → b (바닥 높이)와 방 쪽 방향 n으로 놓는다: 그 안에서 x는 벽을 따라, z는 방 쪽.
## 다 놓은 뒤 부모를 Mk.merge 하면 한 번에 그려진다.


static func walnut() -> Material:
	return Floors._surf("wood", 0.8, 0.42, "wood_n", 0.5, "", Color("#6e4c36"), 0.35)


static func walnut_dark() -> Material:
	return Floors._surf("wood", 0.8, 0.45, "wood_n", 0.5, "", Color("#4d3324"), 0.3)


static func brass() -> StandardMaterial3D:
	return Mk.mat(Color("#b8924e"), 0.26, 0.85)


static func marble_dark() -> Material:
	return Mk.mat(Color("#20302b"), 0.16, 0.05)


static func plaster(c := Color("#ddd4c5")) -> Material:
	return Mk.mat(c, 0.88)


## 벽면 위에 놓을 틀: a에 놓고, x는 a → b, z는 n.
## (x · 위 · z가 오른손 좌표가 되도록, n과 반대로 돌면 a와 b를 바꿔 놓는다: 틀은 좌우가 같다)
static func frame_on(p: Node3D, a: Vector3, b: Vector3, n: Vector3) -> Node3D:
	var d := b - a
	d.y = 0.0
	var ux := d.normalized()
	var nz := ux.cross(Vector3.UP)
	var at := a
	if nz.dot(n) < 0.0:
		ux = -ux
		nz = -nz
		at = Vector3(b.x, a.y, b.z)
	var q := Node3D.new()
	p.add_child(q)
	q.transform = Transform3D(Basis(ux, Vector3.UP, nz), at)
	return q


## 벽 아래 판벽: 짙은 대리석 걸레받이, 호두나무 판에 도드라진 틀 (0.8 m쯤에 하나), 위에 황동 띠.
## 벽면에서 가장 많이 나오는 곳: 띠의 둥근 코 4.2 cm.
static func wainscot(p: Node3D, a: Vector3, b: Vector3, n: Vector3, h := 0.95, frames := true) -> void:
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	if L < 0.03:
		return
	var q := frame_on(p, a, b, n)
	var w := walnut()
	Mk.box(q, Vector3(L, 0.13, 0.022), Vector3(L / 2.0, 0.065, 0.011), marble_dark())
	Mk.box(q, Vector3(L, h - 0.17, 0.012), Vector3(L / 2.0, 0.13 + (h - 0.17) / 2.0, 0.006), w)
	if frames and L > 0.45:
		var k := maxi(1, int(round(L / 0.8)))
		var pw := L / k
		var y0 := 0.22
		var y1 := h - 0.12
		for i in k:
			var x0 := i * pw + 0.07
			var x1 := (i + 1) * pw - 0.07
			Mk.box(q, Vector3(x1 - x0, 0.03, 0.012), Vector3((x0 + x1) / 2.0, y0, 0.018), w)
			Mk.box(q, Vector3(x1 - x0, 0.03, 0.012), Vector3((x0 + x1) / 2.0, y1, 0.018), w)
			Mk.box(q, Vector3(0.03, y1 - y0 - 0.03, 0.012), Vector3(x0 + 0.015, (y0 + y1) / 2.0, 0.018), w)
			Mk.box(q, Vector3(0.03, y1 - y0 - 0.03, 0.012), Vector3(x1 - 0.015, (y0 + y1) / 2.0, 0.018), w)
	var br := brass()
	Mk.box(q, Vector3(L, 0.04, 0.03), Vector3(L / 2.0, h - 0.02, 0.015), w)
	Mk.cyl(q, 0.012, L - 0.004, Vector3(L / 2.0, h - 0.02, 0.03), br, Vector3(0, 0, 90), -1.0, 12)


## 세로 홈 판: 짙은 판 위에 반쯤 묻힌 둥근 홈 (pitch마다), 위아래 황동 띠. 벽면에서 2.4 cm까지 나온다.
static func fluted(p: Node3D, a: Vector3, b: Vector3, n: Vector3, y0: float, y1: float, back: Material, flute: Material, pitch := 0.05) -> void:
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var q := frame_on(p, a, b, n)
	Mk.box(q, Vector3(L, y1 - y0, 0.012), Vector3(L / 2.0, (y0 + y1) / 2.0, 0.006), back)
	var k := int(floor((L - 0.04) / pitch))
	var x0 := (L - (k - 1) * pitch) / 2.0
	for i in k:
		Mk.cyl(q, pitch * 0.42, y1 - y0 - 0.07, Vector3(x0 + i * pitch, (y0 + y1) / 2.0, 0.012), flute, Vector3.ZERO, -1.0, 10)
	var br := brass()
	Mk.box(q, Vector3(L + 0.004, 0.03, 0.028), Vector3(L / 2.0, y0 + 0.016, 0.013), br)
	Mk.box(q, Vector3(L + 0.004, 0.03, 0.028), Vector3(L / 2.0, y1 - 0.014, 0.013), br)


## 벽에 등을 댄 가죽 벤치 (등은 +z, 길이 l): 호두나무 받침과 황동 발판, 두툼한 방석, 벽에 기댄 등받이와 단추.
## 앞뒤로 c.z - 0.22 … c.z + 0.23, 높이 0.86.
static func bench(p: Node3D, c: Vector3, l: float, leather := Color("#7f5236")) -> void:
	var w := walnut_dark()
	var lea := Mk.mat(leather, 0.55)
	var br := brass()
	Mk.box(p, Vector3(l - 0.06, 0.07, 0.36), c + Vector3(0, 0.035, 0.0), Mk.mat(Color("#141516"), 0.6))
	Mk.box(p, Vector3(l - 0.05, 0.012, 0.012), c + Vector3(0, 0.062, -0.176), br)
	Mk.box(p, Vector3(l, 0.25, 0.44), c + Vector3(0, 0.195, 0.0), w)
	Mk.box(p, Vector3(l + 0.004, 0.014, 0.444), c + Vector3(0, 0.315, 0.0), br)
	Mk.soft(p, Vector3(l - 0.02, 0.11, 0.43), c + Vector3(0, 0.375, -0.005), lea, 0.035, Vector3.ZERO, 0.012)
	for sx in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.002, 0.08, 0.36), c + Vector3(sx * (l / 2.0 - 0.17), 0.39, -0.01), Mk.mat(leather.darkened(0.25), 0.6))
	var bk := Node3D.new()
	bk.position = c + Vector3(0, 0.64, 0.17)
	bk.rotation_degrees.x = -6.0
	p.add_child(bk)
	Mk.soft(bk, Vector3(l - 0.04, 0.4, 0.1), Vector3.ZERO, lea, 0.04, Vector3.ZERO, 0.01)
	var cols := maxi(2, int(round(l / 0.26)))
	for r in 2:
		for i in cols:
			var x := -l / 2.0 + 0.16 + i * (l - 0.32) / float(cols - 1)
			Mk.sph(bk, 0.009, Vector3(x + (0.0 if r == 0 else 0.0), -0.08 + r * 0.16, -0.052), Mk.mat(leather.darkened(0.35), 0.4), Vector3(1, 1, 0.5), 8)


## 천장에 묻힌 줄 조명: 검은 테 안의 빛나는 판. 천장 아래면 높이 y, 가운데 c, 길이 l (x 방향, rot_y로 돌림).
static func slot_light(p: Node3D, c: Vector3, l: float, glow: Material, w := 0.07, rot_y := 0.0) -> void:
	var q := Node3D.new()
	q.position = c
	q.rotation_degrees.y = rot_y
	p.add_child(q)
	Mk.box(q, Vector3(l + 0.04, 0.014, w + 0.05), Vector3(0, -0.007, 0), Mk.mat(Color("#2a2a2a"), 0.5, 0.3))
	Mk.box(q, Vector3(l, 0.004, w), Vector3(0, -0.016, 0), glow)


## 천장에 묻힌 둥근 등: 황동 테, 안쪽 반사갓, 빛나는 면.
static func downlight(p: Node3D, c: Vector3, glow: Material, r := 0.06) -> void:
	Mk.cyl(p, r + 0.018, 0.008, c + Vector3(0, -0.004, 0), brass(), Vector3.ZERO, -1.0, 24)
	Mk.cyl(p, r, 0.004, c + Vector3(0, -0.009, 0), glow, Vector3.ZERO, -1.0, 24)


## 천장 보 (위에서 내려온 회벽 보): 아래면 y_top - d, 양 옆 위에 몰딩, 아래면 가운데에 황동 줄.
static func beam(p: Node3D, a: Vector3, b: Vector3, y_top: float, wd := 0.18, d := 0.12, col := Color("#ece7dd")) -> void:
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var q := frame_on(p, a, b, Vector3(-(b.z - a.z), 0, b.x - a.x))
	var pl := Mk.mat(col, 0.85)
	Mk.box(q, Vector3(L, d, wd), Vector3(L / 2.0, y_top - d / 2.0, 0), pl)
	for sz in [-1.0, 1.0]:
		Mk.box(q, Vector3(L, 0.03, 0.03), Vector3(L / 2.0, y_top - 0.016, sz * (wd / 2.0 + 0.015)), pl)
	Mk.box(q, Vector3(L - 0.02, 0.003, 0.012), Vector3(L / 2.0, y_top - d - 0.0015, 0), brass())


## 우물 천장 (둘레가 낮고 가운데가 높은 천장): 방 벽 안쪽 x0..x1, z0..z1, 가운데 천장 아래면 C.
## 둘레 띠는 폭 w, 아래면이 C - drop. 띠 안쪽 끝에 턱이 있고 그 뒤에 숨은 줄 빛(strip),
## 가운데 천장 가장자리에는 빛이 번진 듯한 무늬(wash: 밝은 가장자리에서 안쪽으로 흐려짐). 띠 아래면에 황동 줄.
## strip · wash는 스위치로 켜고 끄는 재질 (Floors.lamp_glow). 띠 · 턱 · 황동 줄은 p에, 무늬는 wp에 (합치지 않는 곳).
static func cove(p: Node3D, wp: Node3D, x0: float, x1: float, z0: float, z1: float, C: float, w: float, strip: Material, wash: Material, drop := 0.1) -> void:
	var pl := plaster(Color("#efebe3"))
	var yu := C - drop
	var t := 0.025
	var xi0 := x0 + w
	var xi1 := x1 - w
	var zi0 := z0 + w
	var zi1 := z1 - w
	var mx := (x0 + x1) / 2.0
	var mz := (z0 + z1) / 2.0
	Mk.box(p, Vector3(x1 - x0, t, w), Vector3(mx, yu + t / 2.0, z0 + w / 2.0), pl)
	Mk.box(p, Vector3(x1 - x0, t, w), Vector3(mx, yu + t / 2.0, z1 - w / 2.0), pl)
	Mk.box(p, Vector3(w, t, zi1 - zi0), Vector3(x0 + w / 2.0, yu + t / 2.0, mz), pl)
	Mk.box(p, Vector3(w, t, zi1 - zi0), Vector3(x1 - w / 2.0, yu + t / 2.0, mz), pl)
	# 턱
	var lh := 0.055
	Mk.box(p, Vector3(xi1 - xi0 + 0.04, lh, 0.02), Vector3(mx, yu + lh / 2.0, zi0 - 0.01), pl)
	Mk.box(p, Vector3(xi1 - xi0 + 0.04, lh, 0.02), Vector3(mx, yu + lh / 2.0, zi1 + 0.01), pl)
	Mk.box(p, Vector3(0.02, lh, zi1 - zi0), Vector3(xi0 - 0.01, yu + lh / 2.0, mz), pl)
	Mk.box(p, Vector3(0.02, lh, zi1 - zi0), Vector3(xi1 + 0.01, yu + lh / 2.0, mz), pl)
	# 숨은 줄 빛
	var sy := yu + t + 0.004
	Mk.box(p, Vector3(xi1 - xi0 + 0.14, 0.008, 0.02), Vector3(mx, sy, zi0 - 0.06), strip)
	Mk.box(p, Vector3(xi1 - xi0 + 0.14, 0.008, 0.02), Vector3(mx, sy, zi1 + 0.06), strip)
	Mk.box(p, Vector3(0.02, 0.008, zi1 - zi0 + 0.1), Vector3(xi0 - 0.06, sy, mz), strip)
	Mk.box(p, Vector3(0.02, 0.008, zi1 - zi0 + 0.1), Vector3(xi1 + 0.06, sy, mz), strip)
	# 띠 아래면의 황동 줄
	var br := brass()
	var by := yu - 0.0015
	Mk.box(p, Vector3(xi1 - xi0 + 0.112, 0.003, 0.012), Vector3(mx, by, zi0 - 0.05), br)
	Mk.box(p, Vector3(xi1 - xi0 + 0.112, 0.003, 0.012), Vector3(mx, by, zi1 + 0.05), br)
	Mk.box(p, Vector3(0.012, 0.003, zi1 - zi0 + 0.088), Vector3(xi0 - 0.05, by, mz), br)
	Mk.box(p, Vector3(0.012, 0.003, zi1 - zi0 + 0.088), Vector3(xi1 + 0.05, by, mz), br)
	# 가운데 천장 가장자리의 빛 번짐 (네 귀는 비스듬히 맞붙는다)
	var d := minf(0.42, minf(xi1 - xi0, zi1 - zi0) / 2.0 - 0.01)
	var y := C - 0.002
	var A := Vector3(xi0, y, zi0)
	var B := Vector3(xi1, y, zi0)
	var Cc := Vector3(xi1, y, zi1)
	var D := Vector3(xi0, y, zi1)
	var ia := A + Vector3(d, 0, d)
	var ib := B + Vector3(-d, 0, d)
	var ic := Cc + Vector3(-d, 0, -d)
	var id := D + Vector3(d, 0, -d)
	for q in [[A, B, ib, ia], [B, Cc, ic, ib], [Cc, D, id, ic], [D, A, ia, id]]:
		_quad(wp, q, wash)


## 아래를 보는 네모 한 장: 앞의 두 점이 v 0 (밝은 쪽), 뒤의 두 점이 v 1.
static func _quad(p: Node3D, q: Array, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.DOWN)
		st.set_uv(uv[i])
		st.add_vertex(q[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


static var _wash_tex: GradientTexture2D

## 빛 번짐 재질로 만든다: 평소에는 천장 색, 켜지면 가장자리에서 안쪽으로 흐려지는 빛.
static func wash_mat(m: StandardMaterial3D) -> StandardMaterial3D:
	if _wash_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.55, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1), Color(0.62, 0.62, 0.62), Color(0.16, 0.16, 0.16), Color(0, 0, 0)])
		_wash_tex = GradientTexture2D.new()
		_wash_tex.gradient = g
		_wash_tex.width = 4
		_wash_tex.height = 128
		_wash_tex.fill_from = Vector2(0, 0)
		_wash_tex.fill_to = Vector2(0, 1)
	m.albedo_color = Color("#efebe3")
	m.roughness = 0.88
	m.emission_texture = _wash_tex
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
