extends RefCounted
## 1.24: 큰길 가게들의 안. 가게마다 깊이가 있는 방 (인도 높이의 바닥, 양옆과 뒤의 벽, 천장)과 그 가게의 살림.
## 좌표는 집의 것: 유리 앞면이 z 0, 안쪽이 -z, 가게 폭은 x a..e (밖에서 보면 +x가 오른쪽), 깊이 dp.
## 몸이 닿는 살림은 bl에 [크기, 가운데]로 남긴다 (들어갈 수 있는 가게에서만 막는 상자가 된다).
## 저마다 자기 등을 돌려준다: 가게 안은 Floors.SU_LAYER에 있어서 그 등만 비춘다.

const UP := 0.08
const CEIL := 2.6


static func _c(c: String, r := 0.6, mt := 0.0) -> StandardMaterial3D:
	return Mk.mat(Color(c), r, mt)


static func _node(p: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	p.add_child(n)
	return n


static func _lamp(p: Node3D, at: Vector3, rng: float, e: float, col: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = rng
	l.omni_attenuation = 1.1
	l.light_energy = e
	l.light_color = col
	l.shadow_enabled = false
	p.add_child(l)
	return l


## 방: 바닥 · 천장 · 양옆과 뒤 벽 · 걸레받이
static func shell(p: Node3D, a: float, e: float, dp: float, fm: Material, wm: Material, cm: Material, sk: Material, bl: Array) -> void:
	var w := e - a
	var cx := (a + e) / 2.0
	Mk.box(p, Vector3(w, 0.04, dp - 0.04), Vector3(cx, UP - 0.02, -dp / 2.0 - 0.02), fm)
	Mk.box(p, Vector3(w, 0.03, dp - 0.06), Vector3(cx, CEIL + 0.015, -dp / 2.0 - 0.03), cm)
	for x: float in [a - 0.03, e + 0.03]:
		Mk.box(p, Vector3(0.06, CEIL, dp - 0.2), Vector3(x, CEIL / 2.0, -dp / 2.0 - 0.1), wm)
	Mk.box(p, Vector3(w + 0.12, CEIL, 0.06), Vector3(cx, CEIL / 2.0, -dp - 0.03), wm)
	for q: Array in [[a, 1.0], [e, -1.0]]:
		Mk.box(p, Vector3(0.02, 0.08, dp - 0.22), Vector3(float(q[0]) + float(q[1]) * 0.01, UP + 0.04, -dp / 2.0 - 0.11), sk)
	Mk.box(p, Vector3(w - 0.04, 0.08, 0.02), Vector3(cx, UP + 0.04, -dp + 0.01), sk)
	bl.append([Vector3(0.1, 2.6, dp), Vector3(a - 0.05, 1.3, -dp / 2.0)])
	bl.append([Vector3(0.1, 2.6, dp), Vector3(e + 0.05, 1.3, -dp / 2.0)])
	bl.append([Vector3(w, 2.6, 0.1), Vector3(cx, 1.3, -dp - 0.05)])


## 벽 아래쪽 나무 판과 그 위 띠
static func wainscot(p: Node3D, a: float, e: float, dp: float, h: float, pm: Material, cap: Material) -> void:
	for q: Array in [[a, 1.0], [e, -1.0]]:
		var x: float = q[0]
		var s: float = q[1]
		Mk.box(p, Vector3(0.012, h, dp - 0.22), Vector3(x + s * 0.006, UP + h / 2.0, -dp / 2.0 - 0.11), pm)
		Mk.box(p, Vector3(0.03, 0.03, dp - 0.22), Vector3(x + s * 0.015, UP + h + 0.015, -dp / 2.0 - 0.11), cap)
	Mk.box(p, Vector3(e - a - 0.024, h, 0.012), Vector3((a + e) / 2.0, UP + h / 2.0, -dp + 0.006), pm)
	Mk.box(p, Vector3(e - a - 0.06, 0.03, 0.03), Vector3((a + e) / 2.0, UP + h + 0.015, -dp + 0.015), cap)


## 천장에 묻힌 둥근 등 (빛나는 원판과 테)
static func downlight(p: Node3D, at: Vector3, col := Color("#fff4e0")) -> void:
	Mk.cyl(p, 0.075, 0.008, Vector3(at.x, CEIL - 0.004, at.z), _c("#e9e9e6", 0.4), Vector3.ZERO, -1.0, 18)
	Mk.cyl(p, 0.058, 0.004, Vector3(at.x, CEIL - 0.009, at.z), Mk.glow(col, 2.4), Vector3.ZERO, -1.0, 18)


## 줄에 매단 갓 등
static func pendant(p: Node3D, at: Vector3, shade: Material, drop := 0.6) -> void:
	var y := CEIL - drop
	Mk.cyl(p, 0.004, drop - 0.12, Vector3(at.x, CEIL - (drop - 0.12) / 2.0, at.z), _c("#1d1d1f", 0.5), Vector3.ZERO, -1.0, 6)
	Mk.cyl(p, 0.035, 0.03, Vector3(at.x, CEIL - 0.015, at.z), _c("#1d1d1f", 0.5), Vector3.ZERO, -1.0, 12)
	Mk.cyl(p, 0.03, 0.14, Vector3(at.x, y + 0.05, at.z), shade, Vector3.ZERO, 0.15, 20)
	Mk.sph(p, 0.042, Vector3(at.x, y - 0.01, at.z), Mk.glow(Color("#ffe2b0"), 3.0), Vector3.ONE, 12)


## 탁자: 윗판과 네 다리
static func table(p: Node3D, at: Vector3, sx: float, sz: float, h: float, top: Material, leg: Material) -> void:
	Mk.box(p, Vector3(sx, 0.03, sz), at + Vector3(0, h - 0.015, 0), top)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		Mk.box(p, Vector3(0.04, h - 0.03, 0.04), at + Vector3(q.x * (sx / 2.0 - 0.06), (h - 0.03) / 2.0, q.y * (sz / 2.0 - 0.06)), leg)


## 등받이 의자: 앉는 쪽이 -z, 등받이는 +z에서 조금 뒤로 누웠다
static func chair(p: Node3D, at: Vector3, yaw: float, wd: Material, seat: Material) -> void:
	var n := _node(p, at, yaw)
	Mk.box(n, Vector3(0.4, 0.04, 0.4), Vector3(0, 0.45, 0), seat)
	for q: Vector2 in [Vector2(-0.17, -0.17), Vector2(0.17, -0.17), Vector2(-0.17, 0.17), Vector2(0.17, 0.17)]:
		Mk.box(n, Vector3(0.03, 0.43, 0.03), Vector3(q.x, 0.215, q.y), wd)
	for x: float in [-0.17, 0.17]:
		Mk.box(n, Vector3(0.03, 0.44, 0.03), Vector3(x, 0.68, 0.19), wd, Vector3(8, 0, 0))
	Mk.box(n, Vector3(0.37, 0.12, 0.02), Vector3(0, 0.82, 0.21), wd, Vector3(8, 0, 0))


## 쟁반 · 바구니: 바닥과 네 옆
static func tray(p: Node3D, at: Vector3, sx: float, sz: float, h: float, mt: Material) -> void:
	Mk.box(p, Vector3(sx, 0.012, sz), at + Vector3(0, 0.006, 0), mt)
	for s: float in [-1.0, 1.0]:
		Mk.box(p, Vector3(sx, h, 0.012), at + Vector3(0, h / 2.0, s * (sz / 2.0 - 0.006)), mt)
		Mk.box(p, Vector3(0.012, h, sz - 0.024), at + Vector3(s * (sx / 2.0 - 0.006), h / 2.0, 0), mt)


## 벽에 붙는 선반장: 노드의 앞이 +z, 벽이 z 0. 길이 ln (x), 깊이 d, 높이 h, 칸 판의 높이들 ys
static func shelf(n: Node3D, ln: float, d: float, h: float, ys: Array, wd: Material, board: Material) -> void:
	Mk.box(n, Vector3(ln, h, 0.02), Vector3(0, h / 2.0, 0.01), wd)
	for x: float in [-ln / 2.0 + 0.015, ln / 2.0 - 0.015]:
		Mk.box(n, Vector3(0.03, h, d), Vector3(x, h / 2.0, d / 2.0), wd)
	Mk.box(n, Vector3(ln, 0.03, d), Vector3(0, h - 0.015, d / 2.0), wd)
	for y: float in ys:
		Mk.box(n, Vector3(ln - 0.06, 0.025, d - 0.02), Vector3(0, y - 0.0125, d / 2.0 + 0.01), board)


## 선반 한 칸을 채우는 물건 줄: 너비와 높이는 범위 안에서 저마다, 색은 cols에서
static func goods(n: Node3D, rng: RandomNumberGenerator, x0: float, x1: float, y: float, z0: float, z1: float, w: Vector2, h: Vector2, cols: Array, gap := 0.008, keep := 0.9) -> void:
	var x := x0
	while x < x1 - w.x:
		var bw := minf(rng.randf_range(w.x, w.y), x1 - x)
		var bh := rng.randf_range(h.x, h.y)
		if rng.randf() < keep:
			Mk.box(n, Vector3(bw - gap, bh, z1 - z0), Vector3(x + bw / 2.0, y + bh / 2.0, (z0 + z1) / 2.0), _c(str(cols[rng.randi() % cols.size()]), 0.7))
		x += bw


# --- 빵 ----------------------------------------------------------------------------------------------

static func bun(p: Node3D, at: Vector3, r: float, m: Material) -> void:
	Mk.sph(p, r, at + Vector3(0, r * 0.55, 0), m, Vector3(1, 0.62, 1), 12)


## 쟁반 위 빵: 0 둥근 빵, 1 바게트, 2 식빵, 3 크루아상, 4 소금빵, 5 데니시
static func breads(p: Node3D, rng: RandomNumberGenerator, at: Vector3, sx: float, sz: float, kind: int, crust: Array) -> void:
	var cut := _c("#e8c88e", 0.7)
	match kind:
		0, 4, 5:
			var step := 0.12 if kind != 4 else 0.1
			var nx := maxi(1, int(sx / step))
			var nz := maxi(1, int(sz / step))
			for i in nx:
				for j in nz:
					var q := at + Vector3(-sx / 2.0 + (i + 0.5) * sx / nx, 0.012, -sz / 2.0 + (j + 0.5) * sz / nz)
					var cm: Material = crust[rng.randi() % crust.size()]
					if kind == 0:
						bun(p, q, rng.randf_range(0.044, 0.052), cm)
					elif kind == 4:
						Mk.cap(p, 0.03, 0.11, q + Vector3(0, 0.024, 0), cm, Vector3(0, rng.randf_range(-20, 20), 90))
						Mk.sph(p, 0.004, q + Vector3(0.01, 0.052, 0.004), _c("#f4f2ec", 0.4), Vector3.ONE, 6)
					else:
						Mk.soft(p, Vector3(0.085, 0.03, 0.085), q + Vector3(0, 0.015, 0), cm, 0.012, Vector3(0, 45, 0))
						Mk.sph(p, 0.022, q + Vector3(0, 0.032, 0), _c("#b8283a", 0.3), Vector3(1, 0.4, 1), 10)
		1:
			var nz := maxi(1, int(sz / 0.075))
			for j in nz:
				var n := _node(p, at + Vector3(rng.randf_range(-0.02, 0.02), 0.012, -sz / 2.0 + (j + 0.5) * sz / nz), rng.randf_range(-4, 4))
				var ln := minf(sx - 0.04, 0.55)
				Mk.cap(n, 0.03, ln, Vector3(0, 0.03, 0), crust[j % crust.size()], Vector3(0, 0, 90))
				for k in 4:
					Mk.box(n, Vector3(0.05, 0.004, 0.012), Vector3(-ln * 0.3 + k * ln * 0.2, 0.058, 0), cut, Vector3(0, 32, 0))
		2:
			var nx := maxi(1, int(sx / 0.24))
			for i in nx:
				var q := at + Vector3(-sx / 2.0 + (i + 0.5) * sx / nx, 0.012, 0)
				Mk.soft(p, Vector3(0.2, 0.1, minf(sz - 0.04, 0.12)), q + Vector3(0, 0.05, 0), crust[1], 0.02)
				for s: float in [-0.05, 0.05]:
					Mk.sph(p, 0.056, q + Vector3(s, 0.1, 0), crust[0], Vector3(1, 0.5, minf(sz - 0.04, 0.12) / 0.112), 12)
		3:
			var nx := maxi(1, int(sx / 0.15))
			var nz := maxi(1, int(sz / 0.12))
			for i in nx:
				for j in nz:
					var q := at + Vector3(-sx / 2.0 + (i + 0.5) * sx / nx, 0.012, -sz / 2.0 + (j + 0.5) * sz / nz)
					var bs := Basis(Vector3.UP, deg_to_rad(rng.randf_range(-30, 30)))
					var pts: Array = []
					for k in 7:
						var ang := lerpf(-1.15, 1.15, k / 6.0)
						pts.append(q + bs * Vector3(sin(ang) * 0.06, 0.024 - absf(ang) * 0.006, cos(ang) * 0.035 - 0.018))
					Mk.tube(p, pts, 0.022, crust[(i + j) % crust.size()])


static func cake(p: Node3D, at: Vector3, r: float, h: float, body: Material, top: Material, dots: Material) -> void:
	Mk.cyl(p, r, h, at + Vector3(0, h / 2.0, 0), body, Vector3.ZERO, -1.0, 22)
	Mk.cyl(p, r * 0.98, 0.012, at + Vector3(0, h + 0.006, 0), top, Vector3.ZERO, -1.0, 22)
	for k in 8:
		var ang := TAU * k / 8.0
		Mk.sph(p, 0.012, at + Vector3(cos(ang) * r * 0.74, h + 0.018, sin(ang) * r * 0.74), dots, Vector3.ONE, 8)


# --- 꽃 · 화분 -----------------------------------------------------------------------------------------

static func bucket(p: Node3D, at: Vector3, r: float, h: float, mt: Material) -> void:
	Mk.cyl(p, r, h, at + Vector3(0, h / 2.0, 0), mt, Vector3.ZERO, r * 0.8, 16)
	Mk.cyl(p, r * 0.96, 0.008, at + Vector3(0, h - 0.03, 0), _c("#5d7f86", 0.1, 0.2), Vector3.ZERO, -1.0, 16)


static func bunch(p: Node3D, rng: RandomNumberGenerator, at: Vector3, head: Material, stem: Material, n := 7, h := 0.42) -> void:
	for k in n:
		var ang := rng.randf() * TAU
		var rr := rng.randf_range(0.01, 0.07)
		var top := at + Vector3(cos(ang) * rr, h + rng.randf_range(-0.05, 0.05), sin(ang) * rr)
		Mk.tube(p, [at + Vector3(cos(ang) * rr * 0.3, 0.0, sin(ang) * rr * 0.3), top], 0.004, stem)
		Mk.sph(p, rng.randf_range(0.026, 0.038), top, head, Vector3(1, 0.78, 1), 8)
	for k in 3:
		var ang := rng.randf() * TAU
		var lf := Mk.sph(p, 0.04, at + Vector3(cos(ang) * 0.05, h * 0.62, sin(ang) * 0.05), stem, Vector3(1, 0.18, 0.5), 8)
		lf.rotation.y = ang


## 잎이 넓은 화분 (높이 h)
static func plant(p: Node3D, rng: RandomNumberGenerator, at: Vector3, h: float, pot: Material, leaf: Material) -> void:
	Mk.cyl(p, 0.2, 0.36, at + Vector3(0, 0.18, 0), pot, Vector3.ZERO, 0.16, 18)
	Mk.cyl(p, 0.185, 0.01, at + Vector3(0, 0.352, 0), _c("#3a2d22", 1.0), Vector3.ZERO, -1.0, 18)
	var stem := _c("#4f6f3a", 0.8)
	for k in 12:
		var ang := k * 2.4 + rng.randf_range(-0.3, 0.3)
		var hh := 0.55 + rng.randf() * (h - 0.7)
		var r := rng.randf_range(0.1, 0.32)
		var tip := at + Vector3(cos(ang) * r, hh, sin(ang) * r)
		Mk.tube(p, [at + Vector3(0, 0.35, 0), at + Vector3(cos(ang) * r * 0.35, hh * 0.72, sin(ang) * r * 0.35), tip], 0.006, stem)
		var lf := Mk.sph(p, 0.12, tip, leaf, Vector3(1.0, 0.1, 0.6), 10)
		lf.rotation = Vector3(rng.randf_range(-0.45, 0.45), -ang, rng.randf_range(-0.3, 0.3))


static func pot_small(p: Node3D, rng: RandomNumberGenerator, at: Vector3, pot: Material, leaf: Material) -> void:
	Mk.cyl(p, 0.06, 0.1, at + Vector3(0, 0.05, 0), pot, Vector3.ZERO, 0.048, 14)
	for k in 6:
		var ang := k * 1.05 + rng.randf() * 0.4
		var lf := Mk.sph(p, 0.03, at + Vector3(cos(ang) * 0.025, 0.12 + (k % 2) * 0.02, sin(ang) * 0.025), leaf, Vector3(0.7, 1.0, 0.45), 8)
		lf.rotation.y = -ang


# --- 가게마다 -------------------------------------------------------------------------------------------

## 새벽 빵집: 들어갈 수 있다. 문은 앞 오른쪽 (x e-1.25..e-0.25). 창가 진열대, 왼쪽 벽 빵 선반, 가운데 섬 탁자,
## 오른쪽 케이크 진열장, 뒤쪽 계산대와 그 뒤 오븐 · 빵 식힘 선반 · 작업대, 왼쪽 안 음료 냉장고.
static func bakery(p: Node3D, a: float, e: float, dp: float, rng: RandomNumberGenerator, bl: Array, fl: Floors) -> Array:
	var cx := (a + e) / 2.0
	var floor_m := Floors._surf("floor_wood", 0.625, 0.8, "floor_wood_n", 0.6, "floor_wood_r", Color("#b48a5e"), 0.15)
	shell(p, a, e, dp, floor_m, _c("#efe2cc", 0.85), _c("#f4eee4", 0.9), _c("#4a3222", 0.6), bl)
	wainscot(p, a, e, dp, 0.95, _c("#9a6a40", 0.6), _c("#4a3222", 0.55))
	var wood := _c("#8a5a34", 0.55)
	var pale := _c("#c9a06e", 0.5)
	var crust: Array = [_c("#c98a3e", 0.55), _c("#b8742e", 0.55), _c("#d9a25a", 0.5), _c("#a8642a", 0.55)]
	var basket := _c("#b98b55", 0.8)
	var steel := _c("#c3c8cd", 0.3, 0.7)
	# 창가 진열대
	Mk.box(p, Vector3(3.36, 0.7, 0.53), Vector3(a + 1.95, UP + 0.35, -0.425), wood)
	Mk.box(p, Vector3(3.4, 0.04, 0.57), Vector3(a + 1.95, UP + 0.72, -0.425), pale)
	for k in 4:
		var t := Vector3(a + 0.6 + k * 0.78, UP + 0.74, -0.42)
		tray(p, t, 0.68, 0.4, 0.03, basket)
		breads(p, rng, t, 0.64, 0.36, [3, 1, 2, 0][k], crust)
	bl.append([Vector3(3.4, 0.9, 0.57), Vector3(a + 1.95, 0.45, -0.425)])
	# 쟁반과 집게
	Mk.box(p, Vector3(0.5, 0.82, 0.38), Vector3(e - 1.72, UP + 0.41, -0.4), _c("#f1ece2", 0.6))
	for k in 6:
		Mk.box(p, Vector3(0.34, 0.018, 0.26), Vector3(e - 1.8, UP + 0.83 + k * 0.019, -0.4), _c("#7a4a2a", 0.45))
	Mk.cyl(p, 0.05, 0.14, Vector3(e - 1.56, UP + 0.89, -0.4), steel, Vector3.ZERO, -1.0, 14)
	for k in 3:
		Mk.box(p, Vector3(0.012, 0.24, 0.02), Vector3(e - 1.58 + k * 0.02, UP + 0.98, -0.4), steel, Vector3(0, 0, -8 + k * 8))
	fl._text(p, "쟁반과 집게를 써 주세요", Vector3(e - 1.72, UP + 0.6, -0.208), 40, Color("#5a3a24"), Mk.font_b, 0.0011)
	bl.append([Vector3(0.52, 0.95, 0.4), Vector3(e - 1.72, 0.47, -0.4)])
	# 왼쪽 벽 빵 선반: 네 칸, 칸마다 바구니 셋
	var sh := _node(p, Vector3(a, UP, -2.2), 90.0)
	var ys: Array = [0.12, 0.55, 0.98, 1.41]
	shelf(sh, 2.4, 0.45, 1.85, ys, wood, pale)
	for r in 4:
		for k in 3:
			var t := Vector3(-0.78 + k * 0.78, float(ys[r]), 0.24)
			tray(sh, t, 0.7, 0.36, 0.045, basket)
			breads(sh, rng, t, 0.66, 0.32, [0, 4, 5, 3, 2, 0, 4, 5, 1, 0, 3, 4][(r * 3 + k) % 12], crust)
			Mk.box(sh, Vector3(0.07, 0.045, 0.004), Vector3(t.x + 0.26, t.y + 0.02, 0.44), _c("#f7f3ea", 0.7))
	bl.append([Vector3(0.47, 1.85, 2.4), Vector3(a + 0.235, 0.93, -2.2)])
	# 가운데 섬 탁자
	var ix := cx - 0.3
	Mk.box(p, Vector3(1.5, 0.76, 0.8), Vector3(ix, UP + 0.38, -2.0), wood)
	Mk.box(p, Vector3(1.6, 0.04, 0.9), Vector3(ix, UP + 0.78, -2.0), pale)
	for k in 2:
		var t := Vector3(ix - 0.38 + k * 0.76, UP + 0.8, -2.0)
		tray(p, t, 0.62, 0.42, 0.06, basket)
		breads(p, rng, t, 0.58, 0.38, [4, 0][k], crust)
	bl.append([Vector3(1.6, 0.9, 0.9), Vector3(ix, 0.45, -2.0)])
	# 오른쪽 케이크 진열장 (앞이 -x)
	var cz := -2.2
	Mk.box(p, Vector3(0.6, 0.85, 1.6), Vector3(e - 0.32, UP + 0.425, cz), _c("#f4f1ea", 0.5))
	Mk.box(p, Vector3(0.02, 0.6, 1.5), Vector3(e - 0.621, UP + 0.43, cz), wood)
	Mk.box(p, Vector3(0.58, 0.38, 1.58), Vector3(e - 0.32, UP + 1.04, cz), Mk.glass(Color(0.85, 0.92, 0.95, 0.16)))
	Mk.box(p, Vector3(0.03, 0.012, 1.5), Vector3(e - 0.1, UP + 1.215, cz), Mk.glow(Color("#f6f8ff"), 1.6))
	var cream := _c("#f6efe4", 0.5)
	var choco := _c("#5a3522", 0.5)
	var matcha := _c("#a8c07a", 0.6)
	var berry := _c("#d0283a", 0.3)
	for k in 4:
		var tz := cz - 0.57 + k * 0.38
		var body: Material = [cream, choco, cream, matcha][k]
		cake(p, Vector3(e - 0.32, UP + 0.851, tz), 0.1, 0.085, body, [cream, choco, _c("#f2c6cf", 0.5), matcha][k], [berry, _c("#f4f1ea", 0.4), berry, _c("#7a5a3a", 0.5)][k])
	bl.append([Vector3(0.62, 1.25, 1.6), Vector3(e - 0.32, 0.62, cz)])
	fl._text(p, "케이크 예약 받아요", Vector3(e - 0.03, 1.75, cz), 60, Color("#f4ead8"), Mk.font_sign, 0.0012, -90.0)
	Mk.box(p, Vector3(0.012, 0.36, 0.9), Vector3(e - 0.006, 1.75, cz), _c("#2f3a33", 0.8))
	# 음료 냉장고 (왼쪽 안, 앞이 +x)
	var fz := -3.9
	Mk.box(p, Vector3(0.66, 1.9, 0.7), Vector3(a + 0.35, UP + 0.95, fz), _c("#e9ecee", 0.4, 0.2))
	Mk.box(p, Vector3(0.01, 1.55, 0.6), Vector3(a + 0.685, UP + 1.0, fz), Mk.glass(Color(0.8, 0.9, 0.95, 0.18)))
	Mk.box(p, Vector3(0.012, 0.03, 0.56), Vector3(a + 0.66, UP + 1.78, fz), Mk.glow(Color("#f4f8ff"), 1.8))
	for r in 4:
		var y := UP + 0.32 + r * 0.38
		Mk.box(p, Vector3(0.55, 0.012, 0.6), Vector3(a + 0.36, y, fz), _c("#c9cdd0", 0.4, 0.5))
		for k in 6:
			var bc: String = ["#f6f6f2", "#f0a040", "#f6f6f2", "#e8d6a8"][(r + k) % 4]
			Mk.cyl(p, 0.035, 0.2, Vector3(a + 0.52, y + 0.1, fz - 0.24 + k * 0.096), _c(bc, 0.3), Vector3.ZERO, -1.0, 10)
	Mk.box(p, Vector3(0.02, 0.5, 0.03), Vector3(a + 0.7, UP + 1.0, fz + 0.27), steel)
	bl.append([Vector3(0.68, 1.9, 0.7), Vector3(a + 0.35, 0.95, fz)])
	# 계산대
	var kz := -3.875
	var k0 := a + 1.05
	var k1 := e - 1.15
	Mk.box(p, Vector3(k1 - k0, 0.96, 0.53), Vector3((k0 + k1) / 2.0, UP + 0.48, kz), _c("#efe6d6", 0.6))
	for k in int((k1 - k0) / 0.12):
		Mk.box(p, Vector3(0.05, 0.86, 0.01), Vector3(k0 + 0.08 + k * 0.12, UP + 0.47, kz + 0.27), pale)
	Mk.box(p, Vector3(k1 - k0 + 0.06, 0.04, 0.6), Vector3((k0 + k1) / 2.0, UP + 0.98, kz), wood)
	var pos := _node(p, Vector3(k1 - 0.45, UP + 1.0, kz - 0.05), 180.0)
	Mk.box(pos, Vector3(0.2, 0.05, 0.16), Vector3(0, 0.025, 0), _c("#2a2c30", 0.4))
	Mk.box(pos, Vector3(0.03, 0.18, 0.03), Vector3(0, 0.12, 0.03), _c("#2a2c30", 0.4))
	Mk.box(pos, Vector3(0.28, 0.19, 0.02), Vector3(0, 0.25, 0.0), _c("#2a2c30", 0.4), Vector3(-12, 0, 0))
	Mk.box(pos, Vector3(0.25, 0.16, 0.004), Vector3(0, 0.25, -0.011), Mk.glow(Color("#cfe4ff"), 1.2), Vector3(-12, 0, 0))
	Mk.box(p, Vector3(0.08, 0.04, 0.15), Vector3(k1 - 0.15, UP + 1.02, kz + 0.12), _c("#1d1f23", 0.4))
	for k in 5:
		Mk.box(p, Vector3(0.26, 0.012, 0.36), Vector3(k0 + 0.3, UP + 1.006 + k * 0.012, kz), _c("#c9a77a", 0.9))
	Mk.box(p, Vector3(0.3, 0.3, 0.36), Vector3(k0 + 0.95, UP + 1.15, kz - 0.05), steel)
	Mk.box(p, Vector3(0.24, 0.2, 0.004), Vector3(k0 + 0.95, UP + 1.15, kz + 0.132), Mk.glass(Color(0.8, 0.9, 0.95, 0.2)))
	bl.append([Vector3(k1 - k0 + 0.06, 1.05, 0.6), Vector3((k0 + k1) / 2.0, 0.52, kz)])
	# 계산대 옆 낮은 문
	Mk.box(p, Vector3(e - k1 - 0.06, 0.9, 0.04), Vector3((k1 + e) / 2.0 - 0.005, UP + 0.47, kz), wood)
	bl.append([Vector3(e - k1 - 0.06, 0.95, 0.06), Vector3((k1 + e) / 2.0 - 0.005, 0.47, kz)])
	# 뒤: 타일 벽, 오븐, 식힘 선반, 작업대
	var tl := Mk.tex_mat(Mk.tiles(Color("#f3f2ee"), Color("#ecebe6"), Color("#b9b6ae"), 128), 0.3, Vector3(9, 2.4, 1))
	Mk.box(p, Vector3(e - a - 0.2, 0.9, 0.01), Vector3(cx, UP + 1.45, -dp + 0.017), tl)
	var ov := _node(p, Vector3(cx + 1.15, UP, -dp + 0.27))
	Mk.box(ov, Vector3(1.5, 1.62, 0.52), Vector3(0, 0.81, 0), steel)
	for r in 3:
		var y := 0.42 + r * 0.44
		Mk.box(ov, Vector3(1.3, 0.3, 0.01), Vector3(0, y, 0.262), _c("#3a3c40", 0.3, 0.5))
		Mk.box(ov, Vector3(1.1, 0.14, 0.004), Vector3(0, y - 0.03, 0.268), Mk.glow(Color("#ff9a3a"), 2.2))
		Mk.cyl(ov, 0.012, 1.0, Vector3(0, y + 0.12, 0.29), steel, Vector3(0, 0, 90), -1.0, 10)
	Mk.box(ov, Vector3(0.012, 0.4, 0.3), Vector3(0.756, 1.2, 0.05), _c("#1d1f23", 0.4))
	for k in 3:
		Mk.sph(ov, 0.01, Vector3(0.764, 1.3 - k * 0.08, 0.05), Mk.glow(Color("#ff5a3a") if k == 0 else Color("#7ad07a"), 2.0), Vector3.ONE, 6)
	var rk := _node(p, Vector3(a + 1.7, UP, -dp + 0.27))
	for q: Vector2 in [Vector2(-0.26, -0.22), Vector2(0.26, -0.22), Vector2(-0.26, 0.22), Vector2(0.26, 0.22)]:
		Mk.box(rk, Vector3(0.025, 1.7, 0.025), Vector3(q.x, 0.85, q.y), steel)
	for k in 9:
		var y := 0.2 + k * 0.17
		Mk.box(rk, Vector3(0.5, 0.012, 0.44), Vector3(0, y, 0), _c("#8f9498", 0.4, 0.6))
		if k > 3 and k % 2 == 0:
			breads(rk, rng, Vector3(0, y, 0), 0.46, 0.4, [0, 4, 5][k % 3], crust)
	Mk.box(p, Vector3(0.9, 0.86, 0.46), Vector3(cx - 0.15, UP + 0.43, -dp + 0.25), steel)
	Mk.box(p, Vector3(0.92, 0.03, 0.48), Vector3(cx - 0.15, UP + 0.875, -dp + 0.25), _c("#d9dcdf", 0.3, 0.6))
	for k in 5:
		Mk.sph(p, 0.05, Vector3(cx - 0.45 + k * 0.13, UP + 0.91, -dp + 0.25 + (k % 2) * 0.06), _c("#f1e6cf", 0.8), Vector3(1, 0.7, 1), 10)
	Mk.soft(p, Vector3(0.3, 0.42, 0.2), Vector3(cx - 0.78, UP + 0.21, -dp + 0.2), _c("#e9e2d2", 0.95), 0.05)
	# 오늘 구운 빵 판: 계산대 위에 매달렸다
	var mb := _node(p, Vector3(cx - 0.35, 2.1, -3.95))
	Mk.box(mb, Vector3(2.2, 0.58, 0.03), Vector3.ZERO, _c("#2e2620", 0.85))
	Mk.box(mb, Vector3(2.26, 0.64, 0.02), Vector3(0, 0, -0.008), wood)
	for x: float in [-0.9, 0.9]:
		Mk.cyl(mb, 0.003, CEIL - 2.39, Vector3(x, (CEIL - 2.1) / 2.0 + 0.145, 0), steel, Vector3.ZERO, -1.0, 4)
	fl._text(mb, "오늘 구운 빵", Vector3(0, 0.19, 0.017), 64, Color("#f4ead8"), Mk.font_sign, 0.0011)
	var lines := ["식빵 07:00      소금빵 08:00", "단팥빵 09:00      바게트 10:00", "크루아상 11:00      케이크 하루 종일"]
	for k in 3:
		fl._text(mb, lines[k], Vector3(0, 0.05 - k * 0.1, 0.017), 44, Color("#e8dcc6"), Mk.font_b, 0.0011)
	# 등
	var shade := _c("#2f4a3c", 0.45, 0.3)
	for x: float in [ix - 0.4, ix + 0.4]:
		pendant(p, Vector3(x, 0, -2.0), shade, 0.7)
	for q: Vector2 in [Vector2(a + 1.0, -0.9), Vector2(e - 1.0, -1.0), Vector2(a + 1.0, -3.2), Vector2(e - 0.9, -3.1)]:
		downlight(p, Vector3(q.x, 0, q.y))
	Mk.box(p, Vector3(1.0, 0.008, 0.6), Vector3(e - 0.75, UP + 0.004, -0.42), _c("#3a3c40", 0.95))
	return [_lamp(p, Vector3(cx - 1.1, 2.25, -1.4), 3.8, 1.3, Color("#ffd9b0")), _lamp(p, Vector3(cx + 0.9, 2.25, -3.0), 3.8, 1.2, Color("#ffe2c0"))]


## 꽃집 (들꽃 화원 · 꽃집 봄날): 왼쪽 벽 계단식 꽃 진열대, 뒤 왼쪽 꽃 냉장고, 뒤 오른쪽 계산대, 가운데 작업대,
## 오른쪽 벽 다육 선반, 창가 낮은 진열대와 큰 화분, 천장에 말린 꽃. door: 들어갈 수 있는 곳이면 문 자리 (x)
static func florist(p: Node3D, a: float, e: float, dp: float, rng: RandomNumberGenerator, bl: Array, fl: Floors, door: bool) -> Array:
	var w := e - a
	var cx := (a + e) / 2.0
	var conc := Mk.tex_mat(Mk.tiles(Color("#a29f99"), Color("#9b9892"), Color("#8a8781"), 128), 0.8, Vector3(w * 0.8, dp * 0.8, 1))
	shell(p, a, e, dp, conc, _c("#f1f0ea", 0.85), _c("#f6f6f3", 0.9), _c("#8f8c86", 0.7), bl)
	var wood := _c("#a07a52", 0.6)
	var zinc := _c("#a9b0b4", 0.35, 0.6)
	var stem := _c("#4f7a3a", 0.8)
	var heads: Array = [_c("#e58aa0", 0.7), _c("#f3c95f", 0.7), _c("#f4f0e6", 0.7), _c("#b06ac0", 0.7), _c("#e8604a", 0.7), _c("#f0a8b8", 0.7), _c("#d83a4a", 0.6)]
	var leaf := _c("#3f7a3a", 0.7)
	# 왼쪽 벽 계단식 진열대 (세 단, 앞 단이 낮다)
	var ln := minf(2.4, dp - 2.0)
	var sz := -0.6 - ln / 2.0
	for t in 3:
		var x0 := a + 0.9 - t * 0.3
		Mk.box(p, Vector3(0.3, 0.35 + t * 0.35, ln), Vector3(x0 - 0.15, UP + (0.35 + t * 0.35) / 2.0, sz), wood)
		for k in int(ln / 0.32):
			var bz := sz - ln / 2.0 + 0.18 + k * 0.32
			var bt := Vector3(x0 - 0.15, UP + 0.35 + t * 0.35, bz)
			bucket(p, bt, 0.11, 0.24, zinc)
			bunch(p, rng, bt + Vector3(0, 0.05, 0), heads[(t * 5 + k) % heads.size()], stem, 7, 0.4)
	bl.append([Vector3(0.9, 1.15, ln), Vector3(a + 0.45, 0.57, sz)])
	# 뒤 왼쪽 꽃 냉장고 (유리문 세 짝)
	var cw := minf(2.2, w * 0.38)
	var cl := a + 0.1
	var fz := -dp + 0.3
	Mk.box(p, Vector3(cw, 2.1, 0.58), Vector3(cl + cw / 2.0, UP + 1.05, fz), _c("#e4e7e9", 0.4, 0.3))
	Mk.box(p, Vector3(cw - 0.06, 1.8, 0.01), Vector3(cl + cw / 2.0, UP + 1.0, fz + 0.292), Mk.glass(Color(0.82, 0.92, 0.96, 0.15)))
	for k in 4:
		Mk.box(p, Vector3(0.03, 1.84, 0.02), Vector3(cl + 0.03 + k * (cw - 0.06) / 3.0, UP + 1.0, fz + 0.3), _c("#c9cdd0", 0.35, 0.6))
	Mk.box(p, Vector3(cw - 0.08, 0.03, 0.03), Vector3(cl + cw / 2.0, UP + 1.94, fz + 0.24), Mk.glow(Color("#eef6ff"), 2.0))
	for r in 2:
		var y := UP + 0.12 + r * 0.82
		Mk.box(p, Vector3(cw - 0.1, 0.02, 0.5), Vector3(cl + cw / 2.0, y, fz), _c("#b9bec3", 0.4, 0.5))
		for k in int((cw - 0.2) / 0.26):
			var bt := Vector3(cl + 0.2 + k * 0.26, y + 0.01, fz - 0.02)
			bucket(p, bt, 0.1, 0.26, _c("#30363b", 0.5))
			bunch(p, rng, bt + Vector3(0, 0.06, 0), heads[(k + r * 3 + 6) % heads.size()], stem, 6, 0.36)
	bl.append([Vector3(cw, 2.1, 0.6), Vector3(cl + cw / 2.0, 1.05, fz)])
	# 뒤 오른쪽 계산대
	var kz := -dp + 0.65
	var k0 := e - 2.25
	var k1 := e - 0.05
	Mk.box(p, Vector3(k1 - k0, 0.92, 0.5), Vector3((k0 + k1) / 2.0, UP + 0.46, kz), wood)
	Mk.box(p, Vector3(k1 - k0 + 0.04, 0.035, 0.54), Vector3((k0 + k1) / 2.0, UP + 0.94, kz), _c("#efece4", 0.5))
	Mk.box(p, Vector3(0.22, 0.16, 0.02), Vector3(k1 - 0.5, UP + 1.06, kz - 0.1), _c("#2a2c30", 0.4), Vector3(-15, 180, 0))
	Mk.box(p, Vector3(0.36, 0.1, 0.2), Vector3(k0 + 0.4, UP + 1.0, kz), _c("#d6c7a8", 0.8))
	for k in 4:
		Mk.cyl(p, 0.05, 0.04, Vector3(k0 + 0.95 + k * 0.12, UP + 0.98, kz - 0.1), heads[k + 1], Vector3(90, 0, 0), -1.0, 14)
	Mk.box(p, Vector3(1.4, 0.03, 0.2), Vector3((k0 + k1) / 2.0, 1.55, -dp + 0.1), wood)
	for k in 6:
		Mk.cyl(p, 0.06, 0.05, Vector3((k0 + k1) / 2.0 - 0.55 + k * 0.22, 1.6, -dp + 0.1), heads[k % heads.size()], Vector3(90, 0, 0), -1.0, 16)
	bl.append([Vector3(k1 - k0 + 0.04, 1.0, 0.54), Vector3((k0 + k1) / 2.0, 0.5, kz)])
	# 가운데 작업대: 포장지, 리본, 가위, 만들던 꽃다발
	var tx := a + w * 0.45
	var tz := -dp * 0.45
	table(p, Vector3(tx, UP, tz), 1.4, 0.8, 0.88, _c("#c9a77a", 0.6), _c("#3a3c40", 0.5, 0.4))
	for k in 3:
		Mk.box(p, Vector3(0.5, 0.003, 0.4), Vector3(tx - 0.35 + k * 0.05, UP + 0.882 + k * 0.003, tz + 0.05), _c(["#f2e6d6", "#d9e8e0", "#efd6dc"][k], 0.8), Vector3(0, k * 9 - 9, 0))
	Mk.cyl(p, 0.035, 0.9, Vector3(tx + 0.1, UP + 0.92, tz - 0.3), _c("#e8dcc8", 0.8), Vector3(0, 0, 90), -1.0, 14)
	for k in 3:
		Mk.cyl(p, 0.04, 0.03, Vector3(tx + 0.45 + k * 0.1, UP + 0.9, tz + 0.15), heads[k * 2], Vector3(90, 0, 0), -1.0, 14)
	bunch(p, rng, Vector3(tx - 0.3, UP + 0.9, tz + 0.05), heads[0], stem, 9, 0.3)
	Mk.box(p, Vector3(0.16, 0.006, 0.04), Vector3(tx + 0.25, UP + 0.886, tz + 0.2), _c("#2a2c30", 0.4, 0.5), Vector3(0, 30, 0))
	bl.append([Vector3(1.4, 0.95, 0.8), Vector3(tx, 0.47, tz)])
	# 말린 꽃: 작업대 위 천장 막대에 거꾸로
	Mk.cyl(p, 0.012, 1.3, Vector3(tx, 2.32, tz), _c("#6a4a2a", 0.6), Vector3(0, 0, 90), -1.0, 8)
	for k in 5:
		var hx := tx - 0.5 + k * 0.25
		Mk.cyl(p, 0.004, 0.18, Vector3(hx, 2.22, tz), _c("#8a7a5a", 0.8), Vector3.ZERO, -1.0, 5)
		Mk.cyl(p, 0.07, 0.24, Vector3(hx, 2.0, tz), _c(["#c99a6a", "#b07a8a", "#d9c08a", "#9a8ab0", "#c98a6a"][k], 0.9), Vector3.ZERO, 0.02, 10)
	# 오른쪽 벽 다육 선반
	var s0 := -1.3
	var s1 := -dp + 1.4
	for r in 3:
		var y := 1.1 + r * 0.36
		Mk.box(p, Vector3(0.24, 0.03, s0 - s1), Vector3(e - 0.12, y, (s0 + s1) / 2.0), wood)
		for k in int((s0 - s1) / 0.2):
			pot_small(p, rng, Vector3(e - 0.12, y + 0.015, s1 + 0.12 + k * 0.2), _c(["#c66a4a", "#e9e4da", "#6a7a8a"][(k + r) % 3], 0.7), _c(["#6f9a5a", "#8ab07a", "#5a8a6a"][k % 3], 0.8))
	bl.append([Vector3(0.26, 1.85, s0 - s1), Vector3(e - 0.13, 0.93, (s0 + s1) / 2.0)])
	# 창가: 낮은 진열대와 작은 화분, 큰 화분
	var b1 := (e - 1.45) if door else (e - 0.75)
	var b0 := a + 0.3
	Mk.box(p, Vector3(b1 - b0, 0.42, 0.42), Vector3((b0 + b1) / 2.0, UP + 0.21, -0.36), wood)
	for k in int((b1 - b0) / 0.26):
		var q := Vector3(b0 + 0.14 + k * 0.26, UP + 0.42, -0.36 + (k % 2) * 0.06 - 0.03)
		if k % 3 == 1:
			bucket(p, q, 0.09, 0.2, zinc)
			bunch(p, rng, q + Vector3(0, 0.04, 0), heads[k % heads.size()], stem, 6, 0.34)
		else:
			pot_small(p, rng, q, _c(["#c66a4a", "#e9e4da"][k % 2], 0.7), leaf)
	bl.append([Vector3(b1 - b0, 0.5, 0.44), Vector3((b0 + b1) / 2.0, 0.25, -0.36)])
	var px := (e - 1.62) if door else (e - 0.4)
	plant(p, rng, Vector3(px, UP, -0.9 if door else -0.6), 1.5, _c("#d9d4ca", 0.7), leaf)
	bl.append([Vector3(0.42, 1.5, 0.42), Vector3(px, 0.75, -0.9 if door else -0.6)])
	for q: Vector2 in [Vector2(a + 1.2, -1.0), Vector2(e - 1.2, -1.2), Vector2(cx, -dp + 1.2)]:
		downlight(p, Vector3(q.x, 0, q.y), Color("#fff8ec"))
	var out: Array = [_lamp(p, Vector3(cx - w * 0.2, 2.3, -dp * 0.3), 3.6, 1.25, Color("#fff0dc"))]
	if dp > 4.0:
		out.append(_lamp(p, Vector3(cx + w * 0.2, 2.3, -dp * 0.72), 3.4, 1.1, Color("#fff4e6")))
	fl._text(p, "오늘 들어온 꽃", Vector3(a + 0.03, 1.62, sz), 60, Color("#4a5a3a"), Mk.font_sign, 0.0012, 90.0)
	return out


## 식당 (모퉁이 국수 · 은하 식당): 앞쪽에 탁자와 의자, 뒤에 주방 앞 선반 (음식을 내미는 곳)과 그 위 차림표,
## 주방 안에 화구와 큰 냄비, 후드, 그릇 선반, 냉장고. 오른쪽 벽에 정수기, 왼쪽 벽 높이 텔레비전.
static func eatery(p: Node3D, a: float, e: float, dp: float, rng: RandomNumberGenerator, bl: Array, fl: Floors, menu: Array, wall: String, cloth: String) -> Array:
	var w := e - a
	var cx := (a + e) / 2.0
	var ft := Mk.tex_mat(Mk.tiles(Color("#c4bcae"), Color("#bab2a4"), Color("#8f877b"), 128), 0.6, Vector3(w * 1.6, dp * 1.6, 1))
	shell(p, a, e, dp, ft, _c(wall, 0.85), _c("#f2efe8", 0.9), _c("#4a3222", 0.6), bl)
	wainscot(p, a, e, dp, 1.0, _c("#7a5232", 0.6), _c("#4a3222", 0.55))
	var wood := _c("#9a6a40", 0.5)
	var dark := _c("#3a2a1e", 0.55)
	var steel := _c("#c3c8cd", 0.3, 0.7)
	var pz := -dp + 1.1
	# 주방 앞 선반: 오른쪽 끝은 주방으로 드나드는 틈
	var p0 := a + 0.3
	var p1 := e - 0.9
	Mk.box(p, Vector3(p1 - p0, 1.02, 0.4), Vector3((p0 + p1) / 2.0, UP + 0.51, pz), _c("#d9cbb4", 0.7))
	Mk.box(p, Vector3(p1 - p0 + 0.04, 0.04, 0.46), Vector3((p0 + p1) / 2.0, UP + 1.04, pz), wood)
	Mk.box(p, Vector3(p1 - p0, 0.03, 0.26), Vector3((p0 + p1) / 2.0, UP + 1.24, pz - 0.05), steel)
	for x: float in [p0 + 0.05, p1 - 0.05]:
		Mk.box(p, Vector3(0.03, 0.2, 0.03), Vector3(x, UP + 1.14, pz - 0.05), steel)
	bl.append([Vector3(p1 - p0 + 0.04, 1.3, 0.46), Vector3((p0 + p1) / 2.0, 0.65, pz)])
	# 주방: 화구와 냄비, 국수 삶는 통, 후드, 그릇 선반, 냉장고
	var kz := -dp + 0.3
	Mk.box(p, Vector3(2.0, 0.86, 0.56), Vector3(a + 1.4, UP + 0.43, kz), steel)
	Mk.box(p, Vector3(2.02, 0.03, 0.58), Vector3(a + 1.4, UP + 0.875, kz), _c("#2a2c30", 0.4, 0.4))
	for k in 2:
		var q := Vector3(a + 0.75 + k * 0.55, UP + 0.89, kz)
		Mk.cyl(p, 0.19, 0.34, q + Vector3(0, 0.17, 0), steel, Vector3.ZERO, -1.0, 22)
		Mk.cyl(p, 0.185, 0.01, q + Vector3(0, 0.3, 0), _c("#e6dcc0", 0.3), Vector3.ZERO, -1.0, 22)
	Mk.box(p, Vector3(0.6, 0.28, 0.46), Vector3(a + 2.05, UP + 1.03, kz), steel)
	for k in 4:
		Mk.cyl(p, 0.008, 0.22, Vector3(a + 1.85 + k * 0.13, UP + 1.25, kz + 0.1), dark, Vector3(-40, 0, 0), -1.0, 6)
	Mk.box(p, Vector3(2.2, 0.36, 0.6), Vector3(a + 1.4, 2.18, kz), steel)
	Mk.box(p, Vector3(2.0, 0.012, 0.04), Vector3(a + 1.4, 1.995, kz + 0.22), Mk.glow(Color("#f6f4ec"), 1.4))
	var bx0 := a + 2.6
	var bx1 := e - 0.85
	if bx1 - bx0 > 0.4:
		for r in 2:
			var y := 1.35 + r * 0.32
			Mk.box(p, Vector3(bx1 - bx0, 0.025, 0.28), Vector3((bx0 + bx1) / 2.0, y, -dp + 0.14), steel)
			for k in int((bx1 - bx0) / 0.2):
				for s in 3:
					Mk.cyl(p, 0.08, 0.04, Vector3(bx0 + 0.12 + k * 0.2, y + 0.03 + s * 0.035, -dp + 0.14), _c("#f4f2ec", 0.25), Vector3.ZERO, 0.055, 18)
	Mk.box(p, Vector3(0.68, 1.85, 0.62), Vector3(e - 0.39, UP + 0.925, -dp + 0.32), steel)
	Mk.box(p, Vector3(0.004, 1.7, 0.012), Vector3(e - 0.39, UP + 0.95, -dp + 0.632), _c("#2a2c30", 0.4))
	for s: float in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.02, 0.3, 0.03), Vector3(e - 0.39 + s * 0.04, UP + 1.05, -dp + 0.65), _c("#2a2c30", 0.4))
	# 차림표: 주방 앞 선반 위에 걸렸다
	var mw := minf(3.0, w - 1.6)
	var mb := _node(p, Vector3((p0 + p1) / 2.0, 2.18, pz - 0.12))
	Mk.box(mb, Vector3(mw, 0.52, 0.03), Vector3.ZERO, _c("#f3ead6", 0.8))
	Mk.box(mb, Vector3(mw + 0.06, 0.58, 0.02), Vector3(0, 0, -0.008), dark)
	fl._text(mb, "차림표", Vector3(0, 0.18, 0.017), 60, Color("#7a2a1a"), Mk.font_sign, 0.0011)
	var half := ceili(menu.size() / 2.0)
	for k in menu.size():
		var col := 0 if k < half else 1
		fl._text(mb, str(menu[k]), Vector3((col - 0.5) * mw * 0.5, 0.06 - (k % half) * 0.1, 0.017), 46, Color("#2e2620"), Mk.font_b, 0.0011)
	# 탁자와 의자
	var top := _c(cloth, 0.45)
	var leg := _c("#2a2c30", 0.5, 0.4)
	var seat := _c("#7a2a22", 0.6)
	var rows: Array = [-1.0]
	if -2.4 - 0.75 > pz + 0.2:
		rows.append(-2.4)
	var tx := a + 0.75
	while tx < e - 0.7:
		for rz: float in rows:
			table(p, Vector3(tx, UP, rz), 0.75, 0.7, 0.74, top, leg)
			chair(p, Vector3(tx, UP, rz + 0.5), 0.0, wood, seat)
			chair(p, Vector3(tx, UP, rz - 0.5), 180.0, wood, seat)
			Mk.box(p, Vector3(0.12, 0.1, 0.08), Vector3(tx - 0.2, UP + 0.79, rz - 0.18), steel)
			Mk.box(p, Vector3(0.12, 0.07, 0.1), Vector3(tx + 0.22, UP + 0.775, rz - 0.18), _c("#f4f4f0", 0.6))
			Mk.cyl(p, 0.035, 0.22, Vector3(tx - 0.02, UP + 0.85, rz - 0.2), Mk.glass(Color(0.7, 0.85, 0.95, 0.35)), Vector3.ZERO, -1.0, 12)
			Mk.cyl(p, 0.02, 0.07, Vector3(tx + 0.05, UP + 0.775, rz - 0.22), _c("#c8323d", 0.5), Vector3.ZERO, -1.0, 10)
			bl.append([Vector3(0.79, 0.9, 1.4), Vector3(tx, 0.45, rz)])
		tx += 1.7
	# 정수기, 텔레비전, 시계
	var wz := pz + 0.55
	Mk.box(p, Vector3(0.32, 1.2, 0.34), Vector3(e - 0.18, UP + 0.6, wz), _c("#eef0f1", 0.4))
	Mk.box(p, Vector3(0.12, 0.06, 0.004), Vector3(e - 0.341, UP + 1.0, wz), _c("#2f6fd0", 0.5), Vector3(0, -90, 0))
	for k in 4:
		Mk.cyl(p, 0.03, 0.06, Vector3(e - 0.18, UP + 1.23 + k * 0.012, wz + 0.08), _c("#f4f2ec", 0.3), Vector3.ZERO, 0.026, 10)
	fl._text(p, "물은 셀프", Vector3(e - 0.03, 1.62, wz), 56, Color("#2e2620"), Mk.font_sign, 0.0012, -90.0)
	bl.append([Vector3(0.34, 1.3, 0.36), Vector3(e - 0.18, 0.65, wz)])
	var tv := _node(p, Vector3(a + 0.02, 2.05, -dp * 0.42), 90.0)
	Mk.box(tv, Vector3(0.16, 0.04, 0.1), Vector3(0, 0, 0.05), dark)
	Mk.box(tv, Vector3(0.72, 0.42, 0.04), Vector3(0, -0.02, 0.12), _c("#16181b", 0.4))
	Mk.box(tv, Vector3(0.68, 0.38, 0.004), Vector3(0, -0.02, 0.142), Mk.glow(Color("#7fa6c8"), 0.9))
	var ck := _node(p, Vector3(e - 0.01, 2.15, -1.3), -90.0)
	Mk.cyl(ck, 0.14, 0.03, Vector3(0, 0, 0.015), dark, Vector3(90, 0, 0), -1.0, 24)
	Mk.cyl(ck, 0.125, 0.005, Vector3(0, 0, 0.032), _c("#f6f4ee", 0.5), Vector3(90, 0, 0), -1.0, 24)
	Mk.box(ck, Vector3(0.008, 0.09, 0.003), Vector3(0, 0.04, 0.037), dark)
	Mk.box(ck, Vector3(0.07, 0.008, 0.003), Vector3(0.03, 0, 0.037), dark)
	# 천장 등판
	for q: Vector2 in [Vector2(cx - w * 0.25, -1.4), Vector2(cx + w * 0.25, -1.4), Vector2(cx, -dp + 1.6)]:
		Mk.box(p, Vector3(0.62, 0.02, 0.62), Vector3(q.x, CEIL - 0.01, q.y), _c("#e6e6e2", 0.5))
		Mk.box(p, Vector3(0.56, 0.006, 0.56), Vector3(q.x, CEIL - 0.022, q.y), Mk.glow(Color("#fff6ea"), 1.8))
	return [_lamp(p, Vector3(cx, 2.3, -dp * 0.45), 4.2, 1.35, Color("#fff1de"))]


## 안경점: 양옆 벽에 테 진열장 (유리 선반 다섯 줄), 가운데 유리 진열대와 거울, 뒤에 상담 책상과 의자 둘,
## 시력표와 검안 기계.
static func optic(p: Node3D, a: float, e: float, dp: float, rng: RandomNumberGenerator, bl: Array, fl: Floors) -> Array:
	var w := e - a
	var cx := (a + e) / 2.0
	var ft := Mk.tex_mat(Mk.tiles(Color("#e6e7e8"), Color("#dfe0e2"), Color("#c4c6c9"), 128), 0.25, Vector3(w, dp, 1))
	shell(p, a, e, dp, ft, _c("#f6f7f7", 0.8), _c("#f8f8f8", 0.9), _c("#c9cdd0", 0.5), bl)
	var white := _c("#f4f5f5", 0.5)
	var gl := Mk.glass(Color(0.85, 0.93, 0.96, 0.3))
	var rims: Array = [_c("#1d1f23", 0.4), _c("#7a4a2a", 0.4), _c("#c9a24a", 0.3, 0.7), _c("#9aa2aa", 0.3, 0.7), _c("#3a5a8a", 0.4), _c("#a83a3a", 0.4)]
	for q: Array in [[a, 90.0], [e, -90.0]]:
		var n := _node(p, Vector3(float(q[0]), UP, -dp / 2.0 - 0.2), float(q[1]))
		var ln := dp - 1.4
		Mk.box(n, Vector3(ln, 2.1, 0.02), Vector3(0, 1.05, 0.01), white)
		Mk.box(n, Vector3(ln, 0.9, 0.3), Vector3(0, 0.45, 0.15), white)
		Mk.box(n, Vector3(ln - 0.04, 0.01, 0.006), Vector3(0, 2.0, 0.08), Mk.glow(Color("#f4f8ff"), 1.6))
		for r in 5:
			var y := 1.0 + r * 0.2
			Mk.box(n, Vector3(ln - 0.06, 0.008, 0.16), Vector3(0, y, 0.1), gl)
			var x := -ln / 2.0 + 0.12
			while x < ln / 2.0 - 0.1:
				var fr := _node(n, Vector3(x, y + 0.028, 0.12))
				var rm: Material = rims[rng.randi() % rims.size()]
				var sun := rng.randf() < 0.2
				for s: float in [-1.0, 1.0]:
					if sun:
						Mk.cyl(fr, 0.022, 0.004, Vector3(s * 0.029, 0, 0), _c("#2a2c30", 0.15), Vector3(90, 0, 0), -1.0, 12)
					else:
						var ring: Array = []
						for k in 12:
							ring.append(Vector3(s * 0.029 + cos(TAU * k / 12.0) * 0.021, sin(TAU * k / 12.0) * 0.018, 0))
						Mk.tube(fr, ring, 0.0025, rm, true)
					Mk.box(fr, Vector3(0.003, 0.003, 0.1), Vector3(s * 0.051, 0.008, -0.05), rm)
				Mk.box(fr, Vector3(0.012, 0.003, 0.003), Vector3(0, 0.008, 0), rm)
				x += 0.15
	# 가운데 유리 진열대와 거울
	var tz := -dp * 0.4
	Mk.box(p, Vector3(1.3, 0.85, 0.6), Vector3(cx - 0.4, UP + 0.425, tz), white)
	Mk.box(p, Vector3(1.32, 0.012, 0.62), Vector3(cx - 0.4, UP + 0.856, tz), gl)
	for k in 6:
		var fr := _node(p, Vector3(cx - 0.9 + k * 0.2, UP + 0.87, tz + rng.randf_range(-0.12, 0.12)), rng.randf_range(-25, 25))
		for s: float in [-1.0, 1.0]:
			Mk.cyl(fr, 0.022, 0.004, Vector3(s * 0.029, 0.018, 0), rims[k % rims.size()], Vector3(90, 0, 0), -1.0, 12)
	for s: float in [-1.0, 1.0]:
		var mr := _node(p, Vector3(cx - 0.4 + s * 0.5, UP + 0.862, tz - 0.18), 0.0)
		Mk.box(mr, Vector3(0.1, 0.01, 0.07), Vector3(0, 0.005, 0), white)
		Mk.box(mr, Vector3(0.16, 0.22, 0.01), Vector3(0, 0.13, 0), Mk.chrome(), Vector3(-8, 0, 0))
	# 뒤: 상담 책상, 의자, 시력표, 검안 기계
	var dz := -dp + 1.0
	Mk.box(p, Vector3(1.6, 0.74, 0.6), Vector3(cx - 0.6, UP + 0.37, dz), white)
	Mk.box(p, Vector3(1.64, 0.03, 0.64), Vector3(cx - 0.6, UP + 0.755, dz), _c("#cfc4b4", 0.5))
	for s: float in [-0.4, 0.4]:
		chair(p, Vector3(cx - 0.6 + s, UP, dz + 0.55), 0.0, _c("#9aa2aa", 0.3, 0.6), _c("#3a5a8a", 0.6))
	var ch := _node(p, Vector3(cx + 0.2, 1.45, -dp + 0.012))
	Mk.box(ch, Vector3(0.5, 0.75, 0.02), Vector3.ZERO, Mk.glow(Color("#f8fbff"), 1.2))
	for r in 6:
		fl._text(ch, ["E", "F P", "T O Z", "L P E D", "P E C F D", "E D F C Z P"][r], Vector3(0, 0.28 - r * 0.11, 0.012), 72 - r * 9, Color("#1d1f23"), Mk.font_b, 0.0011)
	var ma := _node(p, Vector3(e - 0.7, UP, -dp + 0.4))
	Mk.box(ma, Vector3(0.7, 0.72, 0.5), Vector3(0, 0.36, 0), white)
	Mk.box(ma, Vector3(0.32, 0.34, 0.4), Vector3(0, 0.89, 0), _c("#e9ecef", 0.4))
	Mk.cyl(ma, 0.05, 0.08, Vector3(0, 0.95, 0.22), _c("#2a2c30", 0.3), Vector3(90, 0, 0), -1.0, 16)
	Mk.box(ma, Vector3(0.2, 0.13, 0.004), Vector3(0, 1.0, -0.202), Mk.glow(Color("#9fd0ff"), 1.0))
	Mk.box(ma, Vector3(0.18, 0.02, 0.14), Vector3(0, 1.1, 0.14), _c("#2a2c30", 0.5))
	for q: Vector2 in [Vector2(a + 1.0, -1.0), Vector2(e - 1.0, -1.0), Vector2(cx, -dp * 0.5), Vector2(a + 1.0, -dp + 1.0), Vector2(e - 1.0, -dp + 1.0)]:
		downlight(p, Vector3(q.x, 0, q.y), Color("#f8fbff"))
	return [_lamp(p, Vector3(cx, 2.3, -dp * 0.45), 4.0, 1.3, Color("#f4f8ff"))]


## 책방: 양옆과 뒤 벽 가득 책장, 가운데 새 책 탁자, 창가 안락의자와 스탠드, 오른쪽 작은 계산대.
static func books(p: Node3D, a: float, e: float, dp: float, rng: RandomNumberGenerator, bl: Array, fl: Floors, stationery: bool) -> Array:
	var w := e - a
	var cx := (a + e) / 2.0
	var floor_m := Floors._surf("floor_wood", 0.625, 0.8, "floor_wood_n", 0.6, "floor_wood_r", Color("#8a6a4a") if not stationery else Color("#c9b89a"), 0.12)
	shell(p, a, e, dp, floor_m, _c("#eadcc4" if not stationery else "#f3f1ea", 0.85), _c("#f2ece0", 0.9), _c("#4a3222", 0.6), bl)
	var wd := _c("#6a4a2e" if not stationery else "#e6e2d8", 0.55)
	var board := _c("#7a5636" if not stationery else "#f1eee6", 0.5)
	var bookc: Array = ["#a8412f", "#2f5f7a", "#d9b45a", "#3f6f4f", "#e2dccb", "#5a4a7a", "#c86a3a", "#2a3a4a"]
	var stat: Array = ["#f4c95a", "#e86a7a", "#5ab0e0", "#7ac06a", "#f4f1e6", "#b07ad0", "#f08a3a", "#3a6ad0"]
	var ys: Array = [0.1, 0.5, 0.9, 1.3, 1.7]
	var sides: Array = [[Vector3(a, UP, -dp / 2.0 - 0.1), 90.0, dp - 0.9], [Vector3(e, UP, -dp / 2.0 - 0.3), -90.0, dp - 1.3], [Vector3(cx, UP, -dp), 0.0, w - 0.75]]
	for q: Array in sides:
		var n := _node(p, q[0], q[1])
		var ln: float = q[2]
		shelf(n, ln, 0.32, 2.15, ys, wd, board)
		for y: float in ys:
			if stationery:
				goods(n, rng, -ln / 2.0 + 0.05, ln / 2.0 - 0.05, y, 0.06, 0.28, Vector2(0.08, 0.2), Vector2(0.06, 0.26), stat, 0.02, 0.85)
			else:
				goods(n, rng, -ln / 2.0 + 0.05, ln / 2.0 - 0.05, y, 0.08, 0.27, Vector2(0.025, 0.055), Vector2(0.2, 0.33), bookc, 0.002, 0.92)
	# 가운데 탁자 (문구점은 양면 진열대)
	var tz := -dp * 0.45
	if stationery:
		var g := _node(p, Vector3(cx - 0.3, UP, tz))
		Mk.box(g, Vector3(1.6, 1.35, 0.06), Vector3(0, 0.675, 0), wd)
		Mk.box(g, Vector3(1.6, 0.12, 0.6), Vector3(0, 0.06, 0), wd)
		for s: float in [-1.0, 1.0]:
			for y: float in [0.12, 0.5, 0.88]:
				Mk.box(g, Vector3(1.56, 0.02, 0.26), Vector3(0, y, s * 0.16), board)
				goods(g, rng, -0.76, 0.76, y + 0.01, s * 0.05, s * 0.27, Vector2(0.06, 0.14), Vector2(0.05, 0.18), stat, 0.01, 0.9)
		for k in 14:
			Mk.box(g, Vector3(0.09, 0.13, 0.02), Vector3(-0.7 + k * 0.105, 1.18, 0.045), _c(str(stat[k % stat.size()]), 0.6))
	else:
		table(p, Vector3(cx - 0.3, UP, tz), 1.3, 0.75, 0.78, _c("#8a6a4a", 0.5), _c("#3a2a1e", 0.5))
		for k in 7:
			var h := 0.0
			var bx := cx - 0.8 + k * 0.17
			for s in rng.randi_range(2, 5):
				var bh := rng.randf_range(0.025, 0.04)
				Mk.box(p, Vector3(0.15, bh, 0.22), Vector3(bx, UP + 0.78 + h + bh / 2.0, tz + rng.randf_range(-0.12, 0.12)), _c(str(bookc[rng.randi() % bookc.size()]), 0.7), Vector3(0, rng.randf_range(-6, 6), 0))
				h += bh
		var ac := _node(p, Vector3(e - 0.75, UP, -0.85), 200.0)
		var fab := _c("#5a6a4a", 0.9)
		Mk.soft(ac, Vector3(0.7, 0.4, 0.7), Vector3(0, 0.2, 0), fab, 0.06)
		Mk.soft(ac, Vector3(0.7, 0.55, 0.16), Vector3(0, 0.6, 0.28), fab, 0.06, Vector3(10, 0, 0))
		for s: float in [-1.0, 1.0]:
			Mk.soft(ac, Vector3(0.14, 0.24, 0.66), Vector3(s * 0.31, 0.5, 0), fab, 0.05)
		Mk.cyl(p, 0.012, 1.4, Vector3(e - 0.2, UP + 0.7, -0.45), _c("#2a2c30", 0.4, 0.5), Vector3.ZERO, -1.0, 8)
		Mk.cyl(p, 0.1, 0.18, Vector3(e - 0.2, UP + 1.45, -0.45), _c("#e8dcc0", 0.8), Vector3.ZERO, 0.16, 18)
	# 계산대
	var kx := e - 1.0
	Mk.box(p, Vector3(1.0, 0.95, 0.5), Vector3(kx, UP + 0.475, -dp + 0.9), wd)
	Mk.box(p, Vector3(1.04, 0.03, 0.54), Vector3(kx, UP + 0.965, -dp + 0.9), board)
	Mk.box(p, Vector3(0.22, 0.16, 0.02), Vector3(kx + 0.2, UP + 1.06, -dp + 0.82), _c("#2a2c30", 0.4), Vector3(-15, 180, 0))
	if stationery:
		for k in 5:
			Mk.cyl(p, 0.04, 0.1, Vector3(kx - 0.35 + k * 0.1, UP + 1.03, -dp + 0.95), _c("#e6e2d8", 0.6), Vector3.ZERO, -1.0, 12)
			for s in 4:
				Mk.cyl(p, 0.004, 0.15, Vector3(kx - 0.36 + k * 0.1 + s * 0.006, UP + 1.1, -dp + 0.95 + (s % 2) * 0.01), _c(str(stat[(k + s) % stat.size()]), 0.5), Vector3(0, 0, -6 + s * 4), -1.0, 6)
	var lc := Color("#ffe2b8") if not stationery else Color("#fff6ea")
	if stationery:
		for q: Vector2 in [Vector2(cx - w * 0.25, -1.2), Vector2(cx + w * 0.25, -1.2), Vector2(cx, -dp + 0.9)]:
			Mk.box(p, Vector3(1.2, 0.02, 0.2), Vector3(q.x, CEIL - 0.01, q.y), Mk.glow(lc, 1.8))
	else:
		for x: float in [cx - 0.7, cx + 0.1]:
			pendant(p, Vector3(x, 0, tz), _c("#2a2c30", 0.4, 0.4), 0.8)
	return [_lamp(p, Vector3(cx, 2.3, -dp * 0.45), 3.8, 1.25, lc)]


## 약국: 양옆 흰 선반에 약 상자, 뒤에 계산대와 그 위 유리 칸막이, 그 뒤 조제실 서랍장, 창가 혈압계.
static func pharmacy(p: Node3D, a: float, e: float, dp: float, rng: RandomNumberGenerator, bl: Array, fl: Floors) -> Array:
	var w := e - a
	var cx := (a + e) / 2.0
	var ft := Mk.tex_mat(Mk.tiles(Color("#eceeee"), Color("#e4e7e7"), Color("#c9cdcd"), 128), 0.3, Vector3(w * 1.2, dp * 1.2, 1))
	shell(p, a, e, dp, ft, _c("#f4f6f6", 0.8), _c("#f8f9f9", 0.9), _c("#c9cdd0", 0.5), bl)
	var white := _c("#f7f8f8", 0.45)
	var boxc: Array = ["#f4f6f6", "#7fc2a2", "#e06a5a", "#6fa8d8", "#f0d27a", "#f4f6f6", "#d8e4f0", "#f6c8b8"]
	var ys: Array = [0.15, 0.5, 0.85, 1.2, 1.55]
	for q: Array in [[Vector3(a, UP, -dp / 2.0 + 0.15), 90.0], [Vector3(e, UP, -dp / 2.0 + 0.15), -90.0]]:
		var n := _node(p, q[0], q[1])
		var ln := dp - 1.6
		shelf(n, ln, 0.34, 1.9, ys, white, white)
		for y: float in ys:
			goods(n, rng, -ln / 2.0 + 0.04, ln / 2.0 - 0.04, y, 0.06, 0.3, Vector2(0.06, 0.13), Vector2(0.08, 0.2), boxc, 0.006, 0.9)
	var kz := -dp + 1.0
	Mk.box(p, Vector3(w - 1.2, 1.0, 0.5), Vector3(cx, UP + 0.5, kz), white)
	Mk.box(p, Vector3(w - 1.16, 0.03, 0.54), Vector3(cx, UP + 1.015, kz), _c("#2f8a5a", 0.5))
	Mk.box(p, Vector3(w - 1.2, 0.6, 0.012), Vector3(cx, UP + 1.33, kz - 0.2), Mk.glass(Color(0.85, 0.94, 0.96, 0.18)))
	Mk.box(p, Vector3(0.22, 0.16, 0.02), Vector3(cx + 0.6, UP + 1.11, kz + 0.05), _c("#2a2c30", 0.4), Vector3(-15, 180, 0))
	var dw := _node(p, Vector3(cx, UP, -dp))
	Mk.box(dw, Vector3(w - 0.6, 1.8, 0.4), Vector3(0, 0.9, 0.2), white)
	for r in 6:
		for k in int((w - 0.7) / 0.3):
			var dx := -(w - 0.7) / 2.0 + 0.15 + k * 0.3
			Mk.box(dw, Vector3(0.27, 0.25, 0.006), Vector3(dx, 0.2 + r * 0.28, 0.403), _c("#eef0f0", 0.4))
			Mk.box(dw, Vector3(0.06, 0.012, 0.012), Vector3(dx, 0.29 + r * 0.28, 0.41), _c("#9aa2aa", 0.3, 0.6))
	fl._text(dw, "조제실", Vector3(0, 2.1, 0.02), 80, Color("#2f8a5a"), Mk.font_sign, 0.0012)
	var bp := _node(p, Vector3(a + 0.9, UP, -0.75), 160.0)
	Mk.box(bp, Vector3(0.5, 0.45, 0.5), Vector3(0, 0.225, 0), _c("#3a6ad0", 0.5))
	Mk.box(bp, Vector3(0.5, 0.75, 0.2), Vector3(0, 0.825, -0.2), _c("#e9ecef", 0.4))
	Mk.box(bp, Vector3(0.24, 0.14, 0.004), Vector3(0, 1.0, -0.098), Mk.glow(Color("#7ad0a0"), 1.2))
	Mk.cyl(bp, 0.07, 0.24, Vector3(0.12, 0.7, 0.0), _c("#c9cdd0", 0.4), Vector3(0, 0, 90), -1.0, 16)
	for q: Vector2 in [Vector2(cx - w * 0.25, -1.0), Vector2(cx + w * 0.25, -1.0), Vector2(cx, -dp + 1.6)]:
		Mk.box(p, Vector3(1.0, 0.02, 0.3), Vector3(q.x, CEIL - 0.01, q.y), Mk.glow(Color("#f4fbff"), 2.0))
	return [_lamp(p, Vector3(cx, 2.3, -dp * 0.45), 3.8, 1.3, Color("#f2f8ff"))]


## 카페: 뒤에 긴 계산대 (에스프레소 기계, 분쇄기, 케이크 진열장, 컵), 그 위 검은 차림판, 둥근 탁자 둘,
## 왼쪽 벽 긴 의자와 작은 탁자, 매단 등, 화분.
static func cafe(p: Node3D, a: float, e: float, dp: float, rng: RandomNumberGenerator, bl: Array, fl: Floors) -> Array:
	var w := e - a
	var cx := (a + e) / 2.0
	var floor_m := Floors._surf("floor_wood", 0.625, 0.8, "floor_wood_n", 0.6, "floor_wood_r", Color("#5a4232"), 0.15)
	shell(p, a, e, dp, floor_m, _c("#d9c3a5", 0.85), _c("#3a3430", 0.9), _c("#2e2620", 0.6), bl)
	var brick := Mk.tex_mat(Mk.tiles(Color("#9a5a3e"), Color("#8a4e36"), Color("#d9cfc0"), 128), 0.85, Vector3(6, 4, 1))
	Mk.box(p, Vector3(w - 0.04, CEIL - 0.1, 0.012), Vector3(cx, (CEIL - 0.1) / 2.0 + UP, -dp + 0.006), brick)
	var dark := _c("#3a2a20", 0.5)
	var steel := _c("#c3c8cd", 0.25, 0.8)
	var kz := -dp + 0.55
	Mk.box(p, Vector3(w - 1.0, 1.0, 0.55), Vector3(cx + 0.3, UP + 0.5, kz), dark)
	Mk.box(p, Vector3(w - 0.96, 0.04, 0.6), Vector3(cx + 0.3, UP + 1.02, kz), _c("#e9e4da", 0.3))
	var em := _node(p, Vector3(cx + 0.9, UP + 1.04, kz - 0.05))
	Mk.box(em, Vector3(0.7, 0.4, 0.45), Vector3(0, 0.2, 0), steel)
	Mk.box(em, Vector3(0.72, 0.03, 0.47), Vector3(0, 0.415, 0), _c("#2a2c30", 0.4))
	for s: float in [-0.18, 0.18]:
		Mk.cyl(em, 0.03, 0.06, Vector3(s, 0.12, 0.24), _c("#2a2c30", 0.4), Vector3.ZERO, -1.0, 12)
		Mk.cyl(em, 0.035, 0.07, Vector3(s, 0.035, 0.24), _c("#f4f1e8", 0.3), Vector3.ZERO, 0.03, 12)
	Mk.cyl(p, 0.07, 0.3, Vector3(cx + 0.3, UP + 1.19, kz - 0.1), _c("#2a2c30", 0.4, 0.4), Vector3.ZERO, -1.0, 14)
	Mk.cyl(p, 0.09, 0.16, Vector3(cx + 0.3, UP + 1.42, kz - 0.1), Mk.glass(Color(0.5, 0.35, 0.25, 0.5)), Vector3.ZERO, 0.03, 14)
	Mk.box(p, Vector3(0.9, 0.36, 0.45), Vector3(a + 1.15, UP + 1.22, kz), Mk.glass(Color(0.85, 0.92, 0.95, 0.15)))
	for k in 3:
		cake(p, Vector3(a + 0.85 + k * 0.3, UP + 1.04, kz), 0.08, 0.07, _c(["#f6efe4", "#5a3522", "#e8c8a8"][k], 0.5), _c(["#f6efe4", "#4a2a18", "#f6efe4"][k], 0.5), _c("#d0283a", 0.3))
	for k in 6:
		Mk.cyl(p, 0.04, 0.09, Vector3(cx - 0.3 + k * 0.012, UP + 1.085 + k * 0.03, kz + 0.1), _c("#f4f1e8", 0.3), Vector3.ZERO, 0.032, 12)
	bl.append([Vector3(w - 0.96, 1.05, 0.6), Vector3(cx + 0.3, 0.52, kz)])
	var mb := _node(p, Vector3(cx + 0.3, 1.95, -dp + 0.02))
	Mk.box(mb, Vector3(1.8, 0.6, 0.025), Vector3(0, 0, 0.012), _c("#1f1f1f", 0.9))
	fl._text(mb, "커피", Vector3(-0.5, 0.2, 0.03), 56, Color("#f4ead8"), Mk.font_sign, 0.0011)
	fl._text(mb, "차 · 음료", Vector3(0.45, 0.2, 0.03), 56, Color("#f4ead8"), Mk.font_sign, 0.0011)
	var items := [["아메리카노 4,000", "카페라테 4,500", "바닐라라테 5,000"], ["유자차 5,000", "레몬에이드 5,500", "딸기라테 5,500"]]
	for c in 2:
		for k in 3:
			fl._text(mb, str(items[c][k]), Vector3(-0.5 + c * 0.95, 0.07 - k * 0.1, 0.03), 40, Color("#e0d6c4"), Mk.font_b, 0.0011)
	var wd := _c("#8a5a34", 0.5)
	var seat := _c("#2f4a3c", 0.7)
	var fz := -1.0
	for k in 2:
		var t := Vector3(cx + 0.1 + k * 1.25, UP, fz - (k % 2) * 0.35)
		Mk.cyl(p, 0.32, 0.03, t + Vector3(0, 0.74, 0), wd, Vector3.ZERO, -1.0, 24)
		Mk.cyl(p, 0.03, 0.72, t + Vector3(0, 0.37, 0), dark, Vector3.ZERO, -1.0, 10)
		Mk.cyl(p, 0.2, 0.02, t + Vector3(0, 0.01, 0), dark, Vector3.ZERO, -1.0, 18)
		chair(p, t + Vector3(-0.48, 0, 0), -90.0, wd, seat)
		chair(p, t + Vector3(0.48, 0, 0), 90.0, wd, seat)
		Mk.cyl(p, 0.04, 0.09, t + Vector3(0.08, 0.8, 0.05), _c("#f4f1e8", 0.3), Vector3.ZERO, 0.03, 12)
	var bn := _node(p, Vector3(a, UP, -dp * 0.42), 90.0)
	var bl2 := dp - 1.8
	Mk.box(bn, Vector3(bl2, 0.44, 0.45), Vector3(0, 0.22, 0.225), dark)
	Mk.soft(bn, Vector3(bl2, 0.08, 0.45), Vector3(0, 0.48, 0.225), seat, 0.03)
	Mk.soft(bn, Vector3(bl2, 0.5, 0.1), Vector3(0, 0.78, 0.06), seat, 0.04, Vector3(-8, 0, 0))
	for k in 2:
		var t := Vector3(a + 0.85, UP, -dp * 0.42 - bl2 / 2.0 + 0.45 + k * (bl2 - 0.9))
		table(p, t, 0.55, 0.55, 0.72, wd, dark)
		chair(p, t + Vector3(0.45, 0, 0), 90.0, wd, seat)
	for x: float in [cx - 0.3, cx + 0.5, cx + 1.3]:
		pendant(p, Vector3(x, 0, kz + 0.1), _c("#c9a24a", 0.3, 0.7), 0.8)
	plant(p, rng, Vector3(e - 0.35, UP, -0.5), 1.3, _c("#2a2c30", 0.6), _c("#3f7a3a", 0.7))
	return [_lamp(p, Vector3(cx, 2.3, -dp * 0.45), 3.8, 1.2, Color("#ffd6a8"))]


## 미용실: 왼쪽 벽에 거울 자리 둘 (거울, 선반, 미용 의자), 뒤에 머리 감는 자리, 오른쪽에 기다리는 소파와
## 잡지 탁자, 제품 선반.
static func salon(p: Node3D, a: float, e: float, dp: float, rng: RandomNumberGenerator, bl: Array, fl: Floors) -> Array:
	var w := e - a
	var cx := (a + e) / 2.0
	var ft := Mk.tex_mat(Mk.tiles(Color("#e9e6e2"), Color("#e2dfda"), Color("#c9c4bd"), 128), 0.3, Vector3(w * 1.2, dp * 1.2, 1))
	shell(p, a, e, dp, ft, _c("#f4ece8", 0.8), _c("#f8f6f4", 0.9), _c("#c9c4bd", 0.5), bl)
	var blk := _c("#1d1f23", 0.35, 0.3)
	var leather := _c("#2a2c30", 0.45)
	var steel := _c("#c3c8cd", 0.25, 0.8)
	var wd := _c("#c9a77a", 0.5)
	# 거울 자리 둘 (왼쪽 벽, 앞이 +x)
	for k in 2:
		var z := -0.9 - k * 1.2
		Mk.box(p, Vector3(0.02, 1.0, 0.75), Vector3(a + 0.012, 1.45, z), Mk.chrome())
		Mk.box(p, Vector3(0.03, 1.06, 0.81), Vector3(a + 0.006, 1.45, z), blk)
		Mk.box(p, Vector3(0.22, 0.03, 0.75), Vector3(a + 0.11, 0.9, z), wd)
		for q in 4:
			Mk.cyl(p, 0.025, rng.randf_range(0.12, 0.2), Vector3(a + 0.08, 0.98, z - 0.25 + q * 0.16), _c(["#f4f1e8", "#3a6ad0", "#e86a7a", "#2a2c30"][q], 0.3), Vector3.ZERO, -1.0, 10)
		var ch := _node(p, Vector3(a + 0.85, UP, z), 90.0)
		Mk.cyl(ch, 0.24, 0.03, Vector3(0, 0.015, 0), steel, Vector3.ZERO, -1.0, 22)
		Mk.cyl(ch, 0.05, 0.4, Vector3(0, 0.22, 0), steel, Vector3.ZERO, -1.0, 12)
		Mk.soft(ch, Vector3(0.5, 0.12, 0.5), Vector3(0, 0.48, 0), leather, 0.04)
		Mk.soft(ch, Vector3(0.48, 0.6, 0.1), Vector3(0, 0.84, 0.24), leather, 0.04, Vector3(8, 0, 0))
		for s: float in [-1.0, 1.0]:
			Mk.soft(ch, Vector3(0.07, 0.06, 0.42), Vector3(s * 0.26, 0.66, 0.02), leather, 0.02)
		Mk.box(ch, Vector3(0.36, 0.03, 0.12), Vector3(0, 0.2, -0.34), steel)
	# 뒤: 머리 감는 자리 (검은 세면기와 누운 의자)
	var sz := -dp + 0.35
	Mk.box(p, Vector3(0.6, 0.8, 0.5), Vector3(cx - 0.4, UP + 0.4, sz), _c("#f4f2ee", 0.5))
	Mk.soft(p, Vector3(0.52, 0.2, 0.42), Vector3(cx - 0.4, UP + 0.86, sz), blk, 0.08)
	Mk.cyl(p, 0.012, 0.2, Vector3(cx - 0.4, UP + 1.05, sz - 0.16), steel, Vector3(40, 0, 0), -1.0, 8)
	var rc := _node(p, Vector3(cx - 0.4, UP, sz + 0.75))
	Mk.box(rc, Vector3(0.5, 0.4, 0.7), Vector3(0, 0.2, 0.1), leather)
	Mk.soft(rc, Vector3(0.52, 0.12, 0.6), Vector3(0, 0.46, 0.15), leather, 0.04)
	Mk.soft(rc, Vector3(0.5, 0.1, 0.55), Vector3(0, 0.6, -0.3), leather, 0.04, Vector3(-28, 0, 0))
	# 오른쪽: 소파, 잡지 탁자, 제품 선반, 계산대
	var so := _node(p, Vector3(e, UP, -dp * 0.55), -90.0)
	Mk.soft(so, Vector3(1.3, 0.42, 0.6), Vector3(0, 0.21, 0.3), _c("#c98a8a", 0.8), 0.06)
	Mk.soft(so, Vector3(1.3, 0.5, 0.16), Vector3(0, 0.6, 0.08), _c("#c98a8a", 0.8), 0.06, Vector3(-8, 0, 0))
	table(p, Vector3(e - 0.95, UP, -dp * 0.55), 0.45, 0.45, 0.45, wd, blk)
	for k in 3:
		Mk.box(p, Vector3(0.21, 0.008, 0.28), Vector3(e - 0.95, UP + 0.454 + k * 0.009, -dp * 0.55), _c(["#e86a7a", "#f4f1e6", "#5ab0e0"][k], 0.6), Vector3(0, k * 12 - 10, 0))
	var sh := _node(p, Vector3(cx + 0.7, UP, -dp))
	shelf(sh, 1.2, 0.28, 1.8, [0.4, 0.8, 1.2, 1.6], wd, wd)
	for y: float in [0.4, 0.8, 1.2, 1.6]:
		goods(sh, rng, -0.55, 0.55, y, 0.08, 0.2, Vector2(0.05, 0.08), Vector2(0.12, 0.22), ["#f4f1e8", "#2a2c30", "#e8b4c0", "#9ad0c0", "#f0d27a"], 0.012, 0.95)
	Mk.box(p, Vector3(0.9, 0.95, 0.45), Vector3(e - 0.55, UP + 0.475, -0.55), wd)
	Mk.box(p, Vector3(0.94, 0.03, 0.49), Vector3(e - 0.55, UP + 0.965, -0.55), _c("#f4f2ee", 0.4))
	Mk.box(p, Vector3(0.2, 0.15, 0.02), Vector3(e - 0.5, UP + 1.06, -0.6), _c("#2a2c30", 0.4), Vector3(-15, 180, 0))
	for q: Vector2 in [Vector2(a + 0.7, -0.9), Vector2(a + 0.7, -2.1), Vector2(cx + 0.4, -dp + 0.9), Vector2(e - 0.8, -1.2)]:
		downlight(p, Vector3(q.x, 0, q.y), Color("#fffaf2"))
	return [_lamp(p, Vector3(cx, 2.3, -dp * 0.45), 3.6, 1.3, Color("#fff6ec"))]
