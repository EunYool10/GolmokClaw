extends Node3D
## 1.29.0: 문화회관의 벽 · 천장 · 무대 마감. 대강당 (무대 앞면, 무대 틀, 옆벽 · 뒤 벽, 2층 바닥 밑 천장, 천장 띠 등),
## 무대 옆 (감아 건 케이블, 사다리, 배관, 배전 단자), 로비 (나무 살 벽, 그림, 러그, 긴 의자, 안내지 꽂이, 줄 기둥), 복도 사진.
## 좌표는 Auditorium.O 기준. 강당 불빛을 따라 밝기가 바뀌는 등은 a._gm 묶음에 넣는다.

const Aud := preload("res://scripts/auditorium.gd")
const Back := preload("res://scripts/backstage.gd")
const O: Vector3 = Aud.O
const L: float = Aud.L
const M: float = Aud.M
const BF: float = Aud.BF
const F: float = Aud.STAGE
const AP: float = Aud.APRON

var a
var fl
var bk
var wal: Material
var wal2: Material
var oak: Material
var ven: Material
var felt: Material
var brass: Material
var cove: Material


func build() -> void:
	wal = bk.walnut
	wal2 = Mk.mat(Color("#3b281c"), 0.7)
	oak = bk.oak
	ven = bk.veneer
	felt = Mk.mat(Color("#15120f"), 0.95)
	brass = Mk.mat(Color("#b08f55"), 0.36, 0.7)
	cove = a._gm(Color("#ffcf8a"), 1.5, a._glow_h)
	for f: Callable in [_stage_front, _proscenium, _sides, _back_wall, _under, _ceiling, _wings, _lobby, _corridor]:
		var r := Node3D.new()
		add_child(r)
		f.call(r)
		Mk.merge(r)
	# 2층 바닥 밑 객석 등 (객석 등과 함께 어두워진다)
	for x: float in [-5.2, 5.2]:
		a._house.append([a._om(Vector3(x, 5.5, 10.6), 7.5, 0.7), 0.7])
	a._lights()


func _sp(r: Node3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, m: Material) -> void:
	a._span(r, minf(x0, x1), maxf(x0, x1), y0, y1, minf(z0, z1), maxf(z0, z1), m)


# --- 대강당 --------------------------------------------------------------------------------------------

## 무대 앞면: 호두나무 판과 세로 살 (앞 스피커 자리는 비운다), 놋쇠 띠, 턱 밑의 은은한 줄 등, 가운데 이름, 무대 끝의 낮은 발밑 조명
func _stage_front(r: Node3D) -> void:
	var holes: Array = []
	for fx: float in [-5.0, -1.7, 1.7, 5.0]:
		holes.append([fx - 0.22, fx + 0.22, 0.26, 0.74])
		for s: float in [-0.21, 0.21]:
			_sp(r, fx + s - 0.01, fx + s + 0.01, 0.27, 0.73, AP, AP + 0.045, brass)
		for y: float in [0.27, 0.73]:
			_sp(r, fx - 0.22, fx + 0.22, y - 0.01, y + 0.01, AP, AP + 0.045, brass)
		for i in 9:
			_sp(r, fx - 0.175, fx + 0.175, 0.325 + i * 0.044, 0.331 + i * 0.044, AP + 0.008, AP + 0.014, Mk.mat(Color("#4a4d52"), 0.6, 0.4))
	a._holed(r, "x", AP, AP + 0.022, -7.68, 7.68, 0.1, 0.9, holes, wal2, false)
	_sp(r, -7.68, 7.68, 0.0, 0.1, AP, AP + 0.03, felt)
	_sp(r, -7.68, 7.68, 0.1, 0.115, AP, AP + 0.04, brass)
	_sp(r, -7.68, 7.68, 0.885, 0.9, AP, AP + 0.04, brass)
	_sp(r, -7.68, 7.68, 0.915, 0.925, AP, AP + 0.012, cove)
	var x := -7.6
	while x < 7.65:
		var ok := absf(x) > 1.25 or absf(x) > 1.4
		for h: Array in holes:
			if x > float(h[0]) - 0.03 and x < float(h[1]) + 0.03:
				ok = false
		if ok:
			_sp(r, x - 0.014, x + 0.014, 0.115, 0.885, AP + 0.022, AP + 0.045, wal)
		x += 0.08
	_sp(r, -1.24, 1.24, 0.24, 0.76, AP + 0.022, AP + 0.032, wal)
	bk._txt(r, "골목 문화회관", Vector3(0, 0.5, AP + 0.0335), 2.0, 0.24, Color("#d8b677"))
	# 무대 끝 발밑 조명: 낮은 쇠 통, 기울인 렌즈
	var lens: Material = a._gm(Color("#ffe7c2"), 1.6, a._glow_f)
	var blk := Mk.mat(Color("#17181a"), 0.6, 0.3)
	for i in 9:
		var lx := -4.4 + i * 1.1
		Mk.soft(r, Vector3(0.62, 0.05, 0.11), Vector3(lx, F + 0.026, AP - 0.2), blk, 0.012)
		for q in 5:
			Mk.cyl(r, 0.022, 0.006, Vector3(lx - 0.22 + q * 0.11, F + 0.032, AP - 0.257), lens, Vector3(68, 0, 0), -1.0, 14)


## 무대 틀: 겹친 몰딩과 놋쇠 선, 양옆 벽의 나무 판, 위 막의 금색 술
func _proscenium(r: Node3D) -> void:
	var z := Aud.PROS + 0.2
	for s: float in [-1.0, 1.0]:
		_sp(r, s * 7.25, s * 7.55, F, 9.05, z, z + 0.1, wal)
		_sp(r, s * 7.255, s * 7.29, F, 8.79, z + 0.1, z + 0.115, brass)
		_sp(r, s * 7.5, s * 7.53, F, 9.03, z + 0.1, z + 0.112, brass)
		_sp(r, s * 7.25, s * 7.55, F, F + 0.25, z, z + 0.14, wal2)
		# 양옆: 테를 두른 무늬목 판 셋
		for p: Array in [[1.2, 4.55], [5.45, 8.2], [8.45, 10.7]]:
			var y0 := float(p[0])
			var y1 := float(p[1])
			_sp(r, s * 7.72, s * 9.84, y0, y1, z, z + 0.02, ven)
			for e: Array in [[7.72, 7.8, y0, y1], [9.76, 9.84, y0, y1], [7.8, 9.76, y0, y0 + 0.08], [7.8, 9.76, y1 - 0.08, y1]]:
				_sp(r, s * float(e[0]), s * float(e[1]), float(e[2]), float(e[3]), z, z + 0.05, wal)
			_sp(r, s * 7.84, s * 9.72, y0 + 0.11, y0 + 0.125, z + 0.02, z + 0.028, brass)
			_sp(r, s * 7.84, s * 9.72, y1 - 0.125, y1 - 0.11, z + 0.02, z + 0.028, brass)
	_sp(r, -7.55, 7.55, 8.75, 9.05, z, z + 0.1, wal)
	_sp(r, -7.29, 7.29, 8.755, 8.79, z + 0.1, z + 0.115, brass)
	_sp(r, -7.53, 7.53, 9.0, 9.03, z + 0.1, z + 0.112, brass)
	_sp(r, -7.5, 7.5, 9.06, 9.08, z + 0.02, z + 0.08, cove)
	for i in 6:
		var x0 := -7.35 + i * 2.46
		_sp(r, x0, x0 + 2.4, 9.3, 10.7, z, z + 0.02, ven)
		_sp(r, x0, x0 + 2.4, 9.3, 9.36, z, z + 0.045, wal)
		_sp(r, x0, x0 + 2.4, 10.64, 10.7, z, z + 0.045, wal)
	var gold := Mk.mat(Color("#c39a4a"), 0.6, 0.3)
	_sp(r, -7.55, 7.55, 7.5, 7.535, Aud.PROS - 0.43, Aud.PROS - 0.19, gold)
	for i in 150:
		Mk.cyl(r, 0.011, 0.1, Vector3(-7.45 + i * 0.1, 7.455, Aud.PROS - 0.2), gold, Vector3.ZERO, 0.016, 6)


static func _floor_y(z: float) -> float:
	return clampf(floorf((z - Aud.R0) / Aud.RD), 0.0, Aud.RN) * Aud.RH


## 옆벽 아래: 천 흡음판과 호두나무 세로 살, 통로를 비추는 낮은 벽 등, 위 띠의 줄 등
func _sides(r: Node3D) -> void:
	var cl := [Mk.fabric(Color("#7a5648")), Mk.fabric(Color("#6b4a40"))]
	for s: float in [-1.0, 1.0]:
		var i := 0
		var z := -0.55
		while z < 16.0:
			var z1 := minf(z + 1.1, 16.12)
			if z1 > 3.85 and z < 4.95:
				z = 4.96
				continue
			if z < 3.85 and z1 > 3.3:
				z1 = 3.84
			var y0 := _floor_y(z1 - 0.01) + 0.14
			_sp(r, s * 9.972, s * 9.99, y0, 2.44, z + 0.045, z1 - 0.005, cl[i % 2])
			_sp(r, s * 9.952, s * 9.99, _floor_y(z + 0.02) + 0.005, 2.5, z, z + 0.04, wal)
			_sp(r, s * 9.965, s * 9.99, y0 - 0.13, y0, z + 0.04, z1, wal2)
			if i % 2 == 0 and y0 < 2.1:
				var zc := (z + z1) / 2.0
				Mk.soft(r, Vector3(0.014, 0.07, 0.2), Vector3(s * 9.966, y0 + 0.22, zc), bk.ss, 0.004)
				_sp(r, s * 9.9575, s * 9.96, y0 + 0.2, y0 + 0.222, zc - 0.08, zc + 0.08, cove)
			i += 1
			z = z1
		# 나무 판 위 끝: 마감 띠와 천장으로 비추는 줄 등
		_sp(r, s * 9.8, s * 9.99, 9.6, 9.78, AP, 6.3, wal)
		_sp(r, s * 9.84, s * 9.95, 9.781, 9.79, AP + 0.05, 6.25, cove)
		_sp(r, s * 9.88, s * 9.92, 2.601, 2.612, AP + 0.05, 16.1, cove)


## 1층 뒤 벽: 문 사이의 참나무 살, 허리 띠, 위쪽 무늬목 판, 벽 등과 비상구 표시
func _back_wall(r: Node3D) -> void:
	var z := 16.2
	for n: Array in [[-9.9, -6.52], [-4.48, 4.48], [6.52, 9.9]]:
		var a0 := float(n[0])
		var a1 := float(n[1])
		_sp(r, a0, a1, L, L + 0.12, z - 0.03, z, wal2)
		_sp(r, a0, a1, L + 0.12, L + 2.44, z - 0.012, z, felt)
		_sp(r, a0, a1, L + 2.44, L + 2.52, z - 0.06, z, wal)
		_sp(r, a0, a1, L + 2.53, L + 2.54, z - 0.045, z - 0.015, cove)
		var x := a0 + 0.04
		while x < a1 - 0.02:
			_sp(r, x - 0.02, x + 0.02, L + 0.12, L + 2.44, z - 0.042, z - 0.012, oak)
			x += 0.085
	for i in 12:
		var x0 := -9.9 + i * 1.65
		_sp(r, x0 + 0.015, x0 + 1.635, L + 3.0, 6.3, z - 0.022, z, ven)
		_sp(r, x0 + 0.015, x0 + 1.635, L + 3.0, L + 3.02, z - 0.028, z, brass)
	for s: float in [-1.0, 1.0]:
		bk._exit_sign(r, Vector3(s * 5.5, L + 2.72, z), Vector3(0, 0, -1))
		for x: float in [4.2, 6.8]:
			var c := Vector3(s * x, L + 1.95, z - 0.042)
			Mk.soft(r, Vector3(0.1, 0.2, 0.02), c + Vector3(0, 0, -0.01), brass, 0.006)
			Mk.cyl(r, 0.045, 0.3, c + Vector3(0, 0, -0.085), brass, Vector3.ZERO, -1.0, 20)
			for sy: float in [-1.0, 1.0]:
				Mk.cyl(r, 0.038, 0.004, c + Vector3(0, sy * 0.151, -0.085), cove, Vector3.ZERO, -1.0, 18)


## 2층 바닥 밑: 떠 있는 무늬목 천장판 (가운데는 원격 카메라 자리로 비운다), 매입 등, 앞 끝의 나무 띠와 줄 등
func _under(r: Node3D) -> void:
	var y := M - 0.262
	var down: Material = a._gm(Color("#fff0d8"), 2.0, a._glow_h)
	for ix in 4:
		var cx: float = [-7.3, -2.55, 2.55, 7.3][ix]
		for iz in 3:
			var cz := 8.15 + iz * 3.05
			var hx := 2.28
			_sp(r, cx - hx, cx + hx, y - 0.07, y - 0.045, cz - 1.42, cz + 1.42, ven)
			_sp(r, cx - hx + 0.25, cx + hx - 0.25, y - 0.045, y, cz - 1.17, cz + 1.17, felt)
			for e: Array in [[cx - hx, cx + hx, cz - 1.42, cz - 1.39], [cx - hx, cx + hx, cz + 1.39, cz + 1.42], [cx - hx, cx - hx + 0.03, cz - 1.39, cz + 1.39], [cx + hx - 0.03, cx + hx, cz - 1.39, cz + 1.39]]:
				_sp(r, float(e[0]), float(e[1]), y - 0.085, y - 0.03, float(e[2]), float(e[3]), wal)
			for dx: float in [-1.15, 1.15]:
				Mk.cyl(r, 0.085, 0.01, Vector3(cx + dx, y - 0.074, cz), brass, Vector3.ZERO, -1.0, 24)
				Mk.cyl(r, 0.066, 0.004, Vector3(cx + dx, y - 0.081, cz), down, Vector3.ZERO, -1.0, 22)
			bk._sprk(r, cx, cz, y - 0.07)
	# 조정실 앞 끝: 나무 띠, 아래의 줄 등
	_sp(r, -9.96, 9.96, M - 0.33, M - 0.262, BF - 0.14, BF + 0.06, wal)
	_sp(r, -9.8, 9.8, M - 0.337, M - 0.331, BF - 0.06, BF - 0.03, cove)


## 천장: 반사판 둘레의 나무 보와 줄 등, 조정실 위를 막는 벽
func _ceiling(r: Node3D) -> void:
	for s: float in [-1.0, 1.0]:
		_sp(r, s * 8.0, s * 8.5, 10.35, 10.55, -1.2, 7.0, wal)
		_sp(r, s * 7.99, s * 7.96, 10.4, 10.5, -1.15, 6.95, cove)
		_sp(r, s * 8.51, s * 8.54, 10.4, 10.5, -1.15, 6.95, cove)
		for q in 4:
			Mk.cyl(r, 0.012, 0.45, Vector3(s * 8.25, 10.775, 0.0 + q * 2.1), Mk.mat(Color("#2b2e33"), 0.5, 0.5), Vector3.ZERO, -1.0, 8)
	var z := 7.1
	_sp(r, -10.0, 10.0, 9.37, 11.0, z, z + 0.08, wal2)
	for i in 8:
		var x0 := -9.9 + i * 2.475
		_sp(r, x0 + 0.02, x0 + 2.455, 9.5, 10.9, z - 0.022, z, ven)
	_sp(r, -9.9, 9.9, 9.4, 9.48, z - 0.05, z, wal)


## 무대 옆: 벽의 케이블 걸이, 알루미늄 사다리, 냉난방 덕트와 배관, 무대 전원 단자함, 벽 보호 나무
func _wings(r: Node3D) -> void:
	var gal := Mk.mat(Color("#8d9398"), 0.5, 0.6)
	var steel := Mk.mat(Color("#33363b"), 0.5, 0.5)
	var red := Mk.mat(Color("#a8322c"), 0.55, 0.1)
	for s: float in [-1.0, 1.0]:
		# 벽 보호 나무 두 줄 (문과 소화기 자리는 비운다)
		for z: Array in ([[-8.6, -4.6], [-11.9, -10.7]] if s < 0.0 else [[-9.35, -9.0], [-10.95, -10.7]]):
			for y: float in [F + 0.35, F + 1.0]:
				_sp(r, s * 9.965, s * 10.0, y, y + 0.14, float(z[0]), float(z[1]), wal2)
		# 덕트: 둥근 관과 이음 테, 매단 띠, 바람 나오는 곳
		var dx := s * 9.35
		Mk.cyl(r, 0.24, 7.0, Vector3(dx, 9.9, -8.1), gal, Vector3(90, 0, 0), -1.0, 28)
		for q in 7:
			Mk.cyl(r, 0.25, 0.035, Vector3(dx, 9.9, -11.3 + q * 1.1), gal, Vector3(90, 0, 0), -1.0, 28)
			Mk.box(r, Vector3(0.02, 0.9, 0.025), Vector3(dx - 0.245, 10.5, -11.3 + q * 1.1), steel)
			Mk.box(r, Vector3(0.02, 0.9, 0.025), Vector3(dx + 0.245, 10.5, -11.3 + q * 1.1), steel)
		for q in 3:
			Mk.box(r, Vector3(0.3, 0.03, 0.5), Vector3(dx, 9.66, -10.4 + q * 2.2), steel)
		# 소방 배관 (빨강)과 전선관
		Mk.cyl(r, 0.035, 7.4, Vector3(s * 8.85, 9.9, -8.1), red, Vector3(90, 0, 0), -1.0, 16)
		for q in 3:
			Mk.cyl(r, 0.012, 6.5, Vector3(s * 9.975, 7.0, -11.6 + q * 0.06), gal, Vector3.ZERO, -1.0, 10)
	# 서쪽 벽: 케이블 걸이 여덟 (감은 케이블, 색 띠)
	_sp(r, -10.0, -9.95, F + 2.0, F + 2.1, -8.5, -6.3, wal2)
	for q in 8:
		var z := -8.36 + q * 0.28
		Mk.cyl(r, 0.009, 0.14, Vector3(-9.88, F + 2.06, z), gal, Vector3(0, 0, 90), -1.0, 8)
		Mk.sph(r, 0.014, Vector3(-9.81, F + 2.06, z), red, Vector3.ONE, 8)
		for e in 4:
			Mk.part(r, _ring(0.16 + (q % 3) * 0.018), Vector3(-9.935 + e * 0.021, F + 1.885 - (q % 3) * 0.018, z), Mk.mat([Color("#1a1b1d"), Color("#1a1b1d"), Color("#27508f"), Color("#c0531f")][q % 4], 0.75), Vector3(0, 0, 90))
		_sp(r, -9.95, -9.85, F + 1.69 - (q % 3) * 0.036, F + 1.74 - (q % 3) * 0.036, z - 0.02, z + 0.02, Mk.mat([Color("#e8d23c"), Color("#d33a34"), Color("#3aa85a"), Color("#e9e6de")][q % 4], 0.7))
	# 동쪽 벽: 걸어 둔 알루미늄 사다리 (긴 쪽이 가로)
	for y: float in [F + 2.75, F + 3.1]:
		_sp(r, 9.9, 9.96, y, y + 0.07, -11.9, -9.2, bk.alu)
	for q in 9:
		Mk.cyl(r, 0.014, 0.35, Vector3(9.93, F + 2.96, -11.75 + q * 0.3), bk.alu, Vector3.ZERO, -1.0, 10)
	# 무대 전원 단자함 (양쪽): 쇠 함, 색 단자, 계기, 표시등
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 10.0, F + 1.55, -11.5 if s < 0.0 else -9.18)
		var k: Node3D = bk._on(r, at, Vector3(-s, 0, 0))
		Mk.soft(k, Vector3(0.44, 0.6, 0.16), Vector3(0, 0, 0.08), Mk.mat(Color("#3b4046"), 0.6, 0.2), 0.01)
		Mk.box(k, Vector3(0.3, 0.07, 0.003), Vector3(0, 0.23, 0.1615), felt)
		bk._txt(k, "무대 전원", Vector3(0, 0.23, 0.1635), 0.24, 0.042, Color("#f0eee8"))
		for q in 5:
			var col: Color = [Color("#6b4a2a"), Color("#17181a"), Color("#8d9398"), Color("#2b55a0"), Color("#3aa85a")][q]
			Mk.cyl(k, 0.026, 0.05, Vector3(-0.15 + q * 0.075, 0.1, 0.18), Mk.mat(col, 0.5), Vector3(90, 0, 0), 0.022, 18)
		for q in 2:
			for j in 2:
				var c := Vector3(-0.1 + q * 0.2, -0.05 - j * 0.14, 0.17)
				Mk.cyl(k, 0.048, 0.04, c, Mk.mat(Color("#c23a32"), 0.5), Vector3(90, 0, 0), -1.0, 22)
				Mk.cyl(k, 0.038, 0.006, c + Vector3(0, 0, 0.021), felt, Vector3(90, 0, 0), -1.0, 20)
		for q in 3:
			Mk.sph(k, 0.007, Vector3(-0.02 + q * 0.02, 0.17, 0.162), Mk.glow([Color("#ff4a3d"), Color("#f2c84b"), Color("#46e07c")][q], 1.5), Vector3.ONE, 8)
		Mk.cyl(k, 0.02, 2.6, Vector3(0, 1.6, 0.05), gal, Vector3.ZERO, -1.0, 12)


static var _rings := {}
static func _ring(rr: float) -> TorusMesh:
	var key := "%.3f" % rr
	if not _rings.has(key):
		var t := TorusMesh.new()
		t.inner_radius = rr - 0.011
		t.outer_radius = rr + 0.011
		t.rings = 26
		t.ring_segments = 8
		_rings[key] = t
	return _rings[key]


# --- 로비 ---------------------------------------------------------------------------------------------

func _lobby(r: Node3D) -> void:
	var stone: Material = Back._speckle("aud_granite", Color("#4a4643"), [Color("#2c2a28"), Color("#6c6661"), Color("#8f8880")])
	var warm := Mk.glow(Color("#ffdca8"), 1.2)
	var ss: Material = bk.ss
	# 남쪽 벽: 정문 양옆 돌기둥, 위쪽 전체의 참나무 세로 살 (은은한 줄 등)
	for s: float in [-1.0, 1.0]:
		_sp(r, s * 2.06, s * 2.62, L, L + 3.62, 23.94, 24.0, stone)
		_sp(r, s * 2.63, s * 2.65, L + 0.1, L + 3.62, 23.955, 23.965, warm)
	_sp(r, -9.95, 9.95, 6.16, 6.24, 23.9, 24.0, wal)
	_sp(r, -9.95, 9.95, 10.5, 10.58, 23.9, 24.0, wal)
	_sp(r, -9.95, 9.95, 6.24, 10.5, 23.985, 24.0, Mk.mat(Color("#d9cdb9"), 0.9))
	_sp(r, -9.9, 9.9, 6.245, 6.255, 23.93, 23.97, warm)
	var x := -9.85
	while x < 9.9:
		_sp(r, x - 0.02, x + 0.02, 6.24, 10.5, 23.9, 23.985, oak)
		x += 0.16
	# 천장의 참나무 늘어뜨림 판 (매입 등 · 스프링클러 줄은 비운다)
	for i in 31:
		var bx := -9.0 + i * 0.6
		var ok := true
		for c: float in [1.5, 4.5, 7.5, 2.0, 6.0, 3.2, 8.6, 0.0, 5.0]:
			if absf(absf(bx) - c) < 0.14:
				ok = false
		if ok:
			_sp(r, bx - 0.02, bx + 0.02, 10.72, 10.9, 18.0, 23.5, oak)
			for cz: float in [18.6, 20.7, 22.9]:
				Mk.cyl(r, 0.004, 0.1, Vector3(bx, 10.95, cz), ss, Vector3.ZERO, -1.0, 6)
	# 서쪽 벽 (계단 위): 큰 그림 셋
	for k in 3:
		_art(r, Vector3(-10.0, [6.1, 7.5, 9.3][k], [21.9, 20.0, 18.0][k]), Vector3(1, 0, 0), 1.35, 1.0, k)
	# 2층 복도 벽: 사진 액자 넷
	for k in 4:
		_art(r, Vector3([-8.6, -3.1, 2.6, 3.75][k], M + 1.6, 16.454), Vector3(0, 0, 1), 0.9, 0.66, k + 3)
	# 소파 앞 러그, 옆 둥근 탁자 (책 · 꽃병)
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 3.0, L, 20.2)
		Mk.box(r, Vector3(3.2, 0.008, 2.0), c + Vector3(0, 0.005, 0), Mk.fabric(Color("#8d8474")))
		for e: float in [-1.0, 1.0]:
			Mk.box(r, Vector3(3.0, 0.002, 0.03), c + Vector3(0, 0.0098, e * 0.9), Mk.fabric(Color("#4a5a63")))
			Mk.box(r, Vector3(0.03, 0.002, 1.8), c + Vector3(e * 1.485, 0.0098, 0), Mk.fabric(Color("#4a5a63")))
		var t := Vector3(s * 1.62, L, 20.4)
		Mk.cyl(r, 0.15, 0.015, t + Vector3(0, 0.0165, 0), Mk.mat(Color("#2b2e33"), 0.5, 0.5), Vector3.ZERO, -1.0, 28)
		Mk.cyl(r, 0.016, 0.5, t + Vector3(0, 0.27, 0), Mk.mat(Color("#2b2e33"), 0.5, 0.5), Vector3.ZERO, -1.0, 14)
		Mk.cyl(r, 0.22, 0.024, t + Vector3(0, 0.53, 0), wal, Vector3.ZERO, -1.0, 36)
		Mk.box(r, Vector3(0.15, 0.018, 0.21), t + Vector3(0.05, 0.551, 0.05), Mk.mat(Color("#33566b"), 0.8), Vector3(0, 20, 0))
		Mk.box(r, Vector3(0.14, 0.014, 0.2), t + Vector3(0.05, 0.567, 0.05), Mk.mat(Color("#d8c49a"), 0.8), Vector3(0, 8, 0))
		Mk.cyl(r, 0.032, 0.13, t + Vector3(-0.09, 0.607, -0.06), Mk.mat(Color("#dcd6ca"), 0.35), Vector3.ZERO, 0.022, 20)
		for q in 7:
			var d := Vector3(sin(q * 2.4), 0, cos(q * 2.4)) * (0.03 + (q % 3) * 0.02)
			var tip := t + Vector3(-0.09, 0.83 + (q % 3) * 0.04, -0.06) + d
			Mk.tube(r, [t + Vector3(-0.09, 0.66, -0.06), (t + Vector3(-0.09, 0.66, -0.06)).lerp(tip, 0.5) + d * 0.3, tip], 0.0025, Mk.mat(Color("#54703f"), 0.8))
			Mk.sph(r, 0.018, tip, Mk.mat([Color("#e7a13c"), Color("#f1ece0"), Color("#d9684e")][q % 3], 0.8), Vector3(1, 0.8, 1), 10)
		a._blk(Vector3(0.4, 0.6, 0.4), t + Vector3(0, 0.3, 0))
	# TV 아래 긴 의자
	bk._bench(r, Vector3(-4.35, L, 23.66), 0.0, 2.0)
	# 안내지 꽂이
	_rack(r, Vector3(-2.95, L, 23.86))
	# 대강당 문 앞의 줄 기둥 (놋쇠 기둥, 늘어진 빨간 줄)
	var velvet := Mk.fabric(Color("#8c1622"))
	for s: float in [-1.0, 1.0]:
		for px: float in [4.28, 6.72]:
			var p0 := Vector3(s * px, L, 17.25)
			var p1 := Vector3(s * px, L, 18.45)
			for p: Vector3 in [p0, p1]:
				Mk.cyl(r, 0.15, 0.02, p + Vector3(0, 0.01, 0), brass, Vector3.ZERO, 0.14, 30)
				Mk.cyl(r, 0.05, 0.03, p + Vector3(0, 0.033, 0), brass, Vector3.ZERO, 0.024, 22)
				Mk.cyl(r, 0.021, 0.9, p + Vector3(0, 0.47, 0), brass, Vector3.ZERO, -1.0, 18)
				Mk.cyl(r, 0.032, 0.04, p + Vector3(0, 0.89, 0), brass, Vector3.ZERO, -1.0, 20)
				Mk.sph(r, 0.036, p + Vector3(0, 0.945, 0), brass, Vector3.ONE, 16)
				a._blk(Vector3(0.16, 0.95, 0.16), p + Vector3(0, 0.475, 0))
			var pts: Array = []
			for q in 13:
				var t := q / 12.0
				pts.append(p0.lerp(p1, t) + Vector3(0, 0.87 - sin(t * PI) * 0.2, 0))
			Mk.tube(r, pts, 0.018, velvet)
			for e: float in [0.05, 0.95]:
				Mk.sph(r, 0.026, p0.lerp(p1, e) + Vector3(0, 0.87 - sin(e * PI) * 0.2, 0), brass, Vector3.ONE, 12)


## 안내지 꽂이: 나무 옆판, 비스듬한 칸 넷, 접은 안내지
func _rack(r: Node3D, at: Vector3) -> void:
	var k: Node3D = bk._on(r, at, Vector3(0, 0, -1))
	for s: float in [-1.0, 1.0]:
		Mk.soft(k, Vector3(0.022, 1.45, 0.26), Vector3(s * 0.28, 0.725, 0), oak, 0.006)
	Mk.box(k, Vector3(0.54, 1.38, 0.012), Vector3(0, 0.74, -0.1), oak)
	Mk.box(k, Vector3(0.54, 0.1, 0.02), Vector3(0, 1.38, 0.0), wal)
	bk._txt(k, "공연 안내", Vector3(0, 1.38, 0.0115), 0.4, 0.055, Color("#f3ece0"))
	var cols := [Color("#16285e"), Color("#8c1622"), Color("#2f6b4a"), Color("#c98a2e"), Color("#4a5a8a"), Color("#a8554a")]
	for i in 4:
		var y := 0.2 + i * 0.29
		Mk.box(k, Vector3(0.54, 0.014, 0.13), Vector3(0, y, -0.01), oak, Vector3(-14, 0, 0))
		Mk.box(k, Vector3(0.54, 0.07, 0.008), Vector3(0, y + 0.045, 0.058), Mk.glass(Color(0.85, 0.92, 0.95, 0.3)))
		for q in 4:
			var c: Color = cols[(i * 2 + q) % 6]
			Mk.box(k, Vector3(0.1, 0.21, 0.02), Vector3(-0.19 + q * 0.127, y + 0.115, 0.012), Mk.mat(c, 0.6), Vector3(-14, 0, 0))
			Mk.box(k, Vector3(0.075, 0.03, 0.002), Vector3(-0.19 + q * 0.127, y + 0.17, 0.0105), Mk.mat(Color("#f4efe2"), 0.7), Vector3(-14, 0, 0))
	a._blk(Vector3(0.6, 1.45, 0.3), at + Vector3(0, 0.725, 0))


## 액자: 얇은 검은 테, 흰 매트, 그림, 아래 이름표, 위 그림 등
func _art(r: Node3D, at: Vector3, n: Vector3, w: float, h: float, k: int) -> void:
	var q: Node3D = bk._on(r, at, n)
	var blk := Mk.mat(Color("#1d1d1f"), 0.5)
	for s: float in [-1.0, 1.0]:
		Mk.box(q, Vector3(0.025, h + 0.05, 0.04), Vector3(s * (w / 2.0 + 0.0125), 0, 0.02), blk)
		Mk.box(q, Vector3(w, 0.025, 0.04), Vector3(0, s * (h / 2.0 + 0.0125), 0.02), blk)
	Mk.box(q, Vector3(w, h, 0.02), Vector3(0, 0, 0.01), Mk.mat(Color("#f5f2ea"), 0.9))
	a._screen(q, Vector2(w * 0.8, h * 0.76), Vector3(0, 0.01, 0.0215), _art_m(k % 7))
	Mk.box(q, Vector3(0.18, 0.06, 0.004), Vector3(0, -h / 2.0 - 0.1, 0.002), Mk.mat(Color("#f4f3ef"), 0.6))
	bk._txt(q, ART[k % 7], Vector3(0, -h / 2.0 - 0.1, 0.0045), 0.16, 0.024, Color("#2b2d31"), Mk.font_r)
	Mk.cyl(q, 0.008, 0.16, Vector3(0, h / 2.0 + 0.09, 0.08), brass, Vector3(90, 0, 0), -1.0, 10)
	Mk.cyl(q, 0.02, w * 0.5, Vector3(0, h / 2.0 + 0.085, 0.165), brass, Vector3(0, 0, 90), -1.0, 16)
	Mk.box(q, Vector3(w * 0.44, 0.003, 0.018), Vector3(0, h / 2.0 + 0.0655, 0.162), Mk.glow(Color("#ffe3b4"), 1.3))


const ART := ["골목의 저녁", "비 온 뒤", "강가의 마을", "첫눈", "쌀집 앞", "이발소", "연습실"]
var _arts := {}

func _art_m(k: int) -> StandardMaterial3D:
	if not _arts.has(k):
		var pg: StandardMaterial3D = a._page(Vector2i(384, 288), _pg_art.bind(k))
		var m := StandardMaterial3D.new()
		m.albedo_texture = pg.albedo_texture
		m.roughness = 0.9
		_arts[k] = m
	return _arts[k]


## 붓으로 그린 듯한 그림 (하늘 번짐, 겹친 산, 집과 불 켜진 창, 골목, 비나 눈)
func _pg_art(cv: Control, k: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + k
	var sky: Array = [[Color("#31406b"), Color("#f0a565")], [Color("#5f7f96"), Color("#dfe3d8")], [Color("#7fb2c9"), Color("#f4e6c6")], [Color("#8593a8"), Color("#e6ebef")], [Color("#c98d5a"), Color("#f3dcb0")], [Color("#567a8c"), Color("#f1d9b2")], [Color("#3a2f46"), Color("#c77f5c")]][k]
	for i in 72:
		cv.draw_rect(Rect2(0, i * 4, 384, 5), (sky[0] as Color).lerp(sky[1], i / 52.0 if i < 52 else 1.0))
	for i in 240:
		var y := rng.randf() * 190.0
		var c := (sky[0] as Color).lerp(sky[1], clampf(y / 200.0 + rng.randf_range(-0.16, 0.16), 0.0, 1.0))
		c.a = 0.3
		cv.draw_line(Vector2(rng.randf() * 384.0, y), Vector2(rng.randf() * 384.0, y + rng.randf_range(-6, 6)), c, rng.randf_range(2.0, 6.0))
	if k != 1 and k != 3:
		cv.draw_circle(Vector2(290, 74), 20, Color(1.0, 0.93, 0.76, 0.9))
	for h in 3:
		var pts := PackedVector2Array([Vector2(0, 288)])
		for i in 33:
			pts.append(Vector2(i * 12, 138 + h * 24 + sin(i * (0.24 + h * 0.07) + k * 1.7 + h * 2.0) * (20 - h * 4) + rng.randf_range(-2, 2)))
		pts.append(Vector2(384, 288))
		cv.draw_colored_polygon(pts, (sky[1] as Color).lerp(Color("#33453f") if k != 3 else Color("#aab4bd"), 0.35 + h * 0.22))
	# 집들: 벽, 기와 지붕, 창
	var x := -10.0
	while x < 384.0:
		var w := rng.randf_range(44, 78)
		var hh := rng.randf_range(44, 86)
		var y0 := 246.0 - hh
		var wall := Color.from_hsv(rng.randf_range(0.04, 0.12), rng.randf_range(0.18, 0.45), rng.randf_range(0.5, 0.85))
		cv.draw_rect(Rect2(x, y0, w, hh), wall)
		cv.draw_rect(Rect2(x + w * 0.72, y0, w * 0.28, hh), Color(wall.darkened(0.28), 0.8))
		var roof := Color("#f2f5f7") if k == 3 else Color.from_hsv(rng.randf_range(0.0, 0.07), 0.45, rng.randf_range(0.28, 0.46))
		cv.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, y0 + 3), Vector2(x + w * 0.2, y0 - 17), Vector2(x + w * 0.84, y0 - 17), Vector2(x + w + 6, y0 + 3)]), roof)
		for q in 3:
			cv.draw_line(Vector2(x + w * (0.2 + q * 0.24), y0 - 16), Vector2(x + w * (0.1 + q * 0.32), y0 + 2), roof.darkened(0.2), 1.5)
		for q in 2:
			var lit := rng.randf() < (0.75 if k in [0, 6, 3] else 0.3)
			var wr := Rect2(x + 8 + q * (w * 0.42), y0 + 14, w * 0.24, 17)
			cv.draw_rect(wr, Color("#ffdd8c") if lit else Color("#4b5a63"))
			cv.draw_rect(wr, Color("#3a2c22"), false, 1.5)
			cv.draw_line(wr.position + Vector2(wr.size.x / 2.0, 0), wr.position + Vector2(wr.size.x / 2.0, 17), Color("#3a2c22"), 1.0)
		cv.draw_rect(Rect2(x + w * 0.38, 246 - 27, 15, 27), wall.darkened(0.5))
		x += w + rng.randf_range(-4, 12)
	var road := Color("#eef1f3") if k == 3 else (Color("#6f9aa8") if k == 2 else Color("#7c6a58"))
	cv.draw_rect(Rect2(0, 246, 384, 42), road)
	for i in 70:
		cv.draw_line(Vector2(rng.randf() * 384.0, 247 + rng.randf() * 40.0), Vector2(rng.randf() * 384.0, 247 + rng.randf() * 40.0), Color(road.lightened(rng.randf() * 0.25) if i % 2 == 0 else road.darkened(rng.randf() * 0.2), 0.16), 3.0)
	for i in 2:
		var px := 86.0 + i * 196.0
		cv.draw_line(Vector2(px, 264), Vector2(px, 150), Color("#2a2622"), 3.0)
		cv.draw_line(Vector2(px - 15, 164), Vector2(px + 15, 164), Color("#2a2622"), 2.0)
		cv.draw_circle(Vector2(px + 15, 171), 15, Color(1.0, 0.86, 0.5, 0.18))
		cv.draw_circle(Vector2(px + 15, 171), 4, Color("#ffe6a6"))
	cv.draw_line(Vector2(0, 148), Vector2(86, 164), Color("#2a2622"), 1.0)
	cv.draw_polyline(PackedVector2Array([Vector2(86, 164), Vector2(135, 175), Vector2(184, 179), Vector2(233, 175), Vector2(282, 164), Vector2(384, 156)]), Color("#2a2622"), 1.0)
	if k == 1:
		for i in 130:
			var p := Vector2(rng.randf() * 384.0, rng.randf() * 288.0)
			cv.draw_line(p, p + Vector2(-2, 11), Color(0.92, 0.95, 1.0, 0.35), 1.0)
	elif k == 3:
		for i in 190:
			cv.draw_circle(Vector2(rng.randf() * 384.0, rng.randf() * 288.0), rng.randf_range(0.8, 2.3), Color(1, 1, 1, 0.85))


# --- 복도 ---------------------------------------------------------------------------------------------

## 골목 사진전 액자 셋에 그림을 넣고, 동쪽 벽에 액자 둘과 나무 허리 벽
func _corridor(r: Node3D) -> void:
	for k in 3:
		a._screen(r, Vector2(0.52, 0.46), Vector3(10.3535, L + 1.5, 12.95 + k * 1.3), _art_m([4, 5, 0][k]), 90.0)
	for k in 2:
		_art(r, Vector3(12.9, L + 1.65, 18.3 + k * 1.5), Vector3(-1, 0, 0), 0.95, 0.7, k + 1)
