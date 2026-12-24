class_name Traffic
extends Node3D
## 1.23.0: 큰길의 차들. 앞차와 정지선을 보고 달리고 서고, 신호는 시계로 정해서 같이 노는 친구에게도 똑같이 보인다.

const LANES := [-17.45, -13.95]
const CYCLE := 34.0
const GREEN := 19.0
const YELLOW := 22.0
const LIST := [["sedan", "#c9cdd1", 0, -52.0, "38거 4172"], ["taxi", "#d9722a", 0, 2.0, "31사 8026"], ["truck", "#2f5f9f", 0, 46.0, "82배 3391"], ["suv", "#f1f0ea", 0, -24.0, "157허 2208"],
	["bus", "#2f7f5a", 1, 64.0, "70자 1206"], ["sedan", "#24272c", 1, 30.0, "64너 9315"], ["suv", "#7a2430", 1, -8.0, "211루 5047"], ["sedan", "#3a5a86", 1, -40.0, "19더 6630"]]
const CarBody := preload("res://scripts/carbody.gd")

var st: Street
var cars: Array = []  # {n, lane, z, v, len, wait, snd, top}
var _sig := -1
var _live := false
var _pool: StandardMaterial3D


func build() -> void:
	for q: Array in LIST:
		var n := Node3D.new()
		add_child(n)
		var ln := _car(n, str(q[0]), Color(str(q[1])), str(q[4]))
		n.position = Vector3(LANES[int(q[2])], 0, float(q[3]))
		n.rotation_degrees.y = 0.0 if int(q[2]) == 0 else 180.0
		var snd := AudioStreamPlayer3D.new()
		snd.bus = "Env"
		snd.unit_size = 3.2 if str(q[0]) != "bus" else 4.5
		snd.max_distance = 26.0
		snd.pitch_scale = float({"bus": 0.62, "truck": 0.78, "suv": 0.94}.get(q[0], 1.0))
		snd.position.y = 0.5
		n.add_child(snd)
		cars.append({"n": n, "lane": int(q[2]), "z": float(q[3]), "v": 8.0, "len": ln, "snd": snd, "wait": 0.0, "top": 8.6 + randf() * 1.8})


## 차 한 대. 앞이 +z, 바퀴가 땅에 닿는다. 길이를 돌려준다.
func _car(root: Node3D, kind: String, col: Color, plate := "") -> float:
	var fl := st.fl
	var b := Street.at_node(root, Vector3.ZERO)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = col
	paint.metallic = 0.35
	paint.roughness = 0.28
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.7
	paint.clearcoat_roughness = 0.08
	var glass := Mk.mat(Color("#10151b"), 0.06, 0.4)
	var blk := Mk.mat(Color("#15171a"), 0.7)
	var rim := Mk.mat(Color("#b6bbc0"), 0.3, 0.8)
	var head := st.night_glow(Color("#fff6e2"), 5.0)
	var tail := Mk.glow(Color("#ff2a1e"), 1.6)
	var hw := 0.9
	var axles: Array = [-1.36, 1.4]
	var ln := 4.52
	var wr := 0.325
	var ny := 0.62
	match kind:
		"sedan", "taxi", "suv":
			# 1.24: 옆에서 본 선을 따라 만든 몸통 (carbody.gd)
			var info := CarBody.build(st, root, b, kind, paint, plate)
			ln = float(info.L)
			hw = float(info.hw)
			wr = float(info.wr)
			axles = info.axles
			if kind == "taxi":
				var ty: float = float(info.top) + 0.085
				Mk.soft(b, Vector3(0.5, 0.13, 0.2), Vector3(0, ty, -0.45), st.night_glow(Color("#fff3c4"), 1.6), 0.03)
				Mk.box(b, Vector3(0.36, 0.03, 0.12), Vector3(0, ty - 0.075, -0.45), blk)
				for q: float in [0.0, 180.0]:
					fl._text(root, "택시", Vector3(0, ty, -0.344 if q == 0.0 else -0.556), 90, Color("#1a1a1a"), Mk.font_b, 0.0011, q, false)
				for q: float in [-1.0, 1.0]:
					fl._text(root, "개인", Vector3(q * 0.885, 0.72, 0.15), 120, Color("#fff3c4"), Mk.font_b, 0.0011, 90.0 * q)
			_car_wheels(b, hw, wr, axles, float(info.arch), rim)
		"truck":
			ln = 5.1
			hw = 0.87
			axles = [-1.5, 1.72]
			# 1.24: 앞머리는 유리 너머로 안이 보이고 (carbody.gd), 뒤는 짐 상자
			CarBody.build(st, root, b, "cab", paint, plate)
			_truck(b, root, plate, rim)
		"bus":
			ln = 10.4
			hw = 1.24
			wr = 0.46
			axles = [-2.9, 3.5]
			_bus(b, root, paint, plate, rim)
	var fz := ln / 2.0
	if kind != "bus":
		Mk.merge(b)
		_light_pool(root, fz)
		return ln
	# 버스 바퀴: 옆면의 검은 바퀴 집, 타이어, 휠과 너트
	for z: float in axles:
		for q: float in [-1.0, 1.0]:
			Mk.cyl(b, wr + 0.07, 0.03, Vector3(q * (hw - 0.006), wr + 0.02, z), blk, Vector3(0, 0, 90), -1.0, 28)
			Mk.cyl(b, wr, 0.2, Vector3(q * (hw - 0.08), wr, z), blk, Vector3(0, 0, 90), -1.0, 28)
			Mk.cyl(b, wr * 0.64, 0.012, Vector3(q * (hw + 0.022), wr, z), rim, Vector3(0, 0, 90), -1.0, 24)
			Mk.cyl(b, wr * 0.2, 0.03, Vector3(q * (hw + 0.03), wr, z), Mk.mat(Color("#3a3d41"), 0.4, 0.6), Vector3(0, 0, 90), -1.0, 16)
			for k in 8:
				var a := k * TAU / 8.0
				Mk.cyl(b, 0.014, 0.03, Vector3(q * (hw + 0.03), wr + cos(a) * wr * 0.3, z + sin(a) * wr * 0.3), rim, Vector3(0, 0, 90), -1.0, 8)
	Mk.merge(b)
	_light_pool(root, fz)
	return ln


## 1톤 이사 트럭의 뒤: 차대, 짐 상자(옆 살, 글씨), 뒷문(가운데 틈, 경첩, 잠금 막대와 손잡이), 아래 막이 범퍼,
## 뒤 등 뭉치, 노란 번호판, 옆 막이 난간, 흙받이, 옆 표시등, 앞 홑바퀴와 뒤 겹바퀴
func _truck(b: Node3D, root: Node3D, plate: String, rim: Material) -> void:
	var fl := st.fl
	var blk := Mk.mat(Color("#15171a"), 0.7)
	var steel := Mk.mat(Color("#6a6e73"), 0.45, 0.6)
	var white := Mk.mat(Color("#eef0f0"), 0.5)
	var zr := -2.52
	Mk.box(b, Vector3(1.2, 0.14, 4.6), Vector3(0, 0.55, -0.05), blk)
	Mk.soft(b, Vector3(1.76, 1.72, 3.2), Vector3(0, 1.5, -0.92), white, 0.03)
	Mk.box(b, Vector3(1.78, 0.06, 3.22), Vector3(0, 0.66, -0.92), steel)
	for q: float in [-1.0, 1.0]:
		for k in 5:
			Mk.box(b, Vector3(0.012, 1.6, 0.03), Vector3(q * 0.884, 1.5, -2.3 + k * 0.69), Mk.mat(Color("#cdd2d4"), 0.5))
		fl._text(root, "큰길 이사", Vector3(q * 0.895, 1.55, -0.92), 260, Color("#2f5f9f"), Mk.font_sign, 0.0014, 90.0 * q)
		# 옆 표시등과 옆 막이 난간, 흙받이
		for z: float in [-2.3, -0.95, 0.4]:
			Mk.box(b, Vector3(0.012, 0.04, 0.08), Vector3(q * 0.886, 0.72, z), Mk.glow(Color("#ff9a2a"), 0.8))
		for y: float in [0.38, 0.52]:
			Mk.box(b, Vector3(0.03, 0.05, 2.0), Vector3(q * 0.8, y, 0.12), steel)
		for z: float in [-0.85, 1.08]:
			Mk.box(b, Vector3(0.03, 0.22, 0.04), Vector3(q * 0.8, 0.5, z), steel)
		Mk.box(b, Vector3(0.36, 0.34, 0.012), Vector3(q * 0.64, 0.3, -2.02), blk)
	# 뒷문 두 짝: 테두리, 가운데 틈, 경첩
	var back := zr - 0.004
	for p: Array in [[Vector3(1.74, 0.05, 0.012), Vector3(0, 2.31, back)], [Vector3(1.74, 0.05, 0.012), Vector3(0, 0.69, back)], [Vector3(0.05, 1.62, 0.012), Vector3(0.855, 1.5, back)], [Vector3(0.05, 1.62, 0.012), Vector3(-0.855, 1.5, back)], [Vector3(0.012, 1.58, 0.014), Vector3(0, 1.5, back)]]:
		Mk.box(b, p[0], p[1], Mk.mat(Color("#9aa0a4"), 0.5, 0.3))
	for q: float in [-1.0, 1.0]:
		for y: float in [0.86, 1.32, 1.78, 2.2]:
			Mk.box(b, Vector3(0.1, 0.07, 0.03), Vector3(q * 0.8, y, back - 0.012), steel)
		# 잠금 막대: 위아래 고리, 가운데 손잡이
		for x: float in [0.22, 0.6]:
			var lx := q * x
			Mk.cyl(b, 0.016, 1.56, Vector3(lx, 1.5, back - 0.03), steel, Vector3.ZERO, -1.0, 10)
			for y: float in [0.74, 2.26]:
				Mk.box(b, Vector3(0.06, 0.05, 0.05), Vector3(lx, y, back - 0.022), steel)
			Mk.box(b, Vector3(0.03, 0.03, 0.2), Vector3(lx, 1.22, back - 0.06), steel, Vector3(0, 0, 0))
			Mk.box(b, Vector3(0.14, 0.03, 0.03), Vector3(lx - q * 0.07, 1.22, back - 0.155), steel)
	# 아래 막이 범퍼, 뒤 등 뭉치(빨강 · 주황 · 흰색), 반사판, 번호판
	Mk.box(b, Vector3(1.56, 0.1, 0.08), Vector3(0, 0.42, zr + 0.02), steel)
	for q: float in [-1.0, 1.0]:
		Mk.box(b, Vector3(0.05, 0.2, 0.05), Vector3(q * 0.6, 0.55, zr + 0.06), steel)
		Mk.soft(b, Vector3(0.34, 0.12, 0.06), Vector3(q * 0.64, 0.56, zr - 0.01), blk, 0.02)
		Mk.box(b, Vector3(0.12, 0.08, 0.01), Vector3(q * 0.7, 0.56, zr - 0.042), Mk.glow(Color("#ff2a1e"), 1.6))
		Mk.box(b, Vector3(0.07, 0.08, 0.01), Vector3(q * 0.58, 0.56, zr - 0.042), Mk.glow(Color("#ff9a2a"), 0.8))
		Mk.box(b, Vector3(0.06, 0.08, 0.01), Vector3(q * 0.5, 0.56, zr - 0.042), Mk.mat(Color("#e9ecef"), 0.15))
		Mk.box(b, Vector3(0.14, 0.05, 0.01), Vector3(q * 0.3, 0.42, zr - 0.024), Mk.mat(Color("#b0201a"), 0.2))
	CarBody.plate_at(root, b, Vector3(0, 0.6, zr - 0.03), false, plate, true)
	# 바퀴: 앞은 홑바퀴, 뒤는 두 겹
	var tyre := Mk.mat(Color("#1c1d1f"), 0.88)
	var dk := Mk.mat(Color("#0b0c0d"), 0.9)
	_car_wheels(b, 0.87, 0.325, [1.72], 0.4, rim)
	for q: float in [-1.0, 1.0]:
		for x: float in [0.75, 0.53]:
			Mk.cyl(b, 0.325, 0.2, Vector3(q * x, 0.325, -1.5), tyre, Vector3(0, 0, 90), -1.0, 32)
		Mk.cyl(b, 0.2, 0.012, Vector3(q * 0.855, 0.325, -1.5), dk, Vector3(0, 0, 90), -1.0, 24)
		Mk.cyl(b, 0.22, 0.01, Vector3(q * 0.85, 0.325, -1.5), rim, Vector3(0, 0, 90), -1.0, 24)
		Mk.cyl(b, 0.08, 0.05, Vector3(q * 0.86, 0.325, -1.5), steel, Vector3(0, 0, 90), -1.0, 16)
		for k in 6:
			var a := k * TAU / 6.0
			Mk.cyl(b, 0.014, 0.03, Vector3(q * 0.87, 0.325 + cos(a) * 0.12, -1.5 + sin(a) * 0.12), steel, Vector3(0, 0, 90), -1.0, 8)


## 시내버스: 아래 몸통과 지붕 사이가 비치는 창 띠라서 안의 좌석, 손잡이 기둥과 끈, 승객, 운전자가 보인다.
## 오른쪽(-x)에 앞문과 가운데 문, 앞에는 토끼 귀 거울과 와이퍼, 뒤에는 엔진 덮개와 세로 등.
func _bus(b: Node3D, root: Node3D, paint: Material, plate: String, rim: Material) -> void:
	var fl := st.fl
	var blk := Mk.mat(Color("#15171a"), 0.7)
	var arm := Mk.mat(Color("#25282c"), 0.5, 0.3)
	var pole := Mk.mat(Color("#d9b53a"), 0.35, 0.5)
	var seat := Mk.mat(Color("#2f4f7f"), 0.85)
	var fz := 5.2
	_loft(b, "car_b1", [[2.38, 10.3, 0.25, 0.3, 0.0], [2.48, 10.4, 0.3, 0.42, 0.0], [2.48, 10.4, 0.3, 1.3, 0.0]], false, paint)
	_loft(b, "car_b2", [[2.48, 10.4, 0.3, 2.36, 0.0], [2.48, 10.4, 0.3, 2.6, 0.0], [2.4, 10.3, 0.34, 2.86, 0.0], [2.1, 9.9, 0.34, 2.98, 0.0]], true, paint)
	_loft(b, "car_bg2", [[2.47, 10.39, 0.3, 1.3, 0.0], [2.47, 10.39, 0.3, 2.36, 0.0]], false, CarBody.glass())
	_loft(b, "car_bs", [[2.492, 10.412, 0.305, 0.95, 0.0], [2.492, 10.412, 0.305, 1.06, 0.0]], false, Mk.mat(Color("#f1f0ea"), 0.4))
	# 창 사이 기둥 (문 자리는 비운다)
	for q: float in [-1.0, 1.0]:
		for k in 7:
			var z := -4.2 + k * 1.4
			if q < 0.0 and absf(z) < 0.3:
				continue
			Mk.box(b, Vector3(0.012, 1.06, 0.07), Vector3(q * 1.249, 1.83, z), paint)
	# 1.24.4: 안 (낮은 바닥 버스): 밑판, 바닥과 문 앞 노란 띠, 안쪽 벽 (문 자리는 비운다), 앞 · 뒤 벽, 천장, 천장 등,
	# 바퀴 집, 뒤쪽 높은 단과 계단 끝 띠
	var FLOOR := 0.56
	var wall := Mk.mat(Color("#cfd2d6"), 0.7)
	var deck := Mk.mat(Color("#4a4d52"), 0.95)
	var yel := Mk.mat(Color("#e8b923"), 0.7)
	Mk.box(b, Vector3(2.3, 0.03, 10.0), Vector3(0, 0.27, 0), blk)
	Mk.box(b, Vector3(2.42, 0.02, 9.8), Vector3(0, FLOOR - 0.01, 0), deck)
	Mk.box(b, Vector3(1.88, 0.02, 0.3), Vector3(0, FLOOR - 0.01, 5.03), deck)
	for dz: float in [4.45, 0.0]:
		Mk.box(b, Vector3(0.06, 0.004, 1.0), Vector3(-1.18, FLOOR + 0.002, dz), yel)
	var spans: Array = [[-1.0, [[-4.9, -0.5], [0.5, 3.95]]], [1.0, [[-4.9, 4.9]]]]
	for sp: Array in spans:
		var q: float = sp[0]
		for zr: Array in sp[1]:
			var z0: float = zr[0]
			var z1: float = zr[1]
			Mk.box(b, Vector3(0.02, 1.3 - FLOOR, z1 - z0), Vector3(q * 1.215, (1.3 + FLOOR) / 2.0, (z0 + z1) / 2.0), wall)
			Mk.box(b, Vector3(0.05, 0.03, z1 - z0), Vector3(q * 1.2, 1.29, (z0 + z1) / 2.0), Mk.mat(Color("#8c9096"), 0.5))
	for e: float in [-1.0, 1.0]:
		Mk.box(b, Vector3(1.88, 1.3 - FLOOR, 0.02), Vector3(0, (1.3 + FLOOR) / 2.0, e * 5.17), wall)
		for q: float in [-1.0, 1.0]:
			Mk.box(b, Vector3(0.43, 1.3 - FLOOR, 0.02), Vector3(q * 1.078, (1.3 + FLOOR) / 2.0, e * 5.038), wall, Vector3(0, -45.0 * q * e, 0))
	Mk.box(b, Vector3(2.36, 0.01, 10.0), Vector3(0, 2.355, 0), Mk.mat(Color("#dcdcd6"), 0.7))
	for x: float in [-0.62, 0.62]:
		Mk.box(b, Vector3(0.1, 0.015, 8.8), Vector3(x, 2.34, -0.2), st.night_glow(Color("#fff1d6"), 1.2))
	var RISE := 0.28
	Mk.box(b, Vector3(2.42, RISE, 2.7), Vector3(0, FLOOR + RISE / 2.0, -3.55), deck)
	Mk.box(b, Vector3(1.88, RISE, 0.3), Vector3(0, FLOOR + RISE / 2.0, -5.03), deck)
	Mk.box(b, Vector3(2.4, 0.004, 0.06), Vector3(0, FLOOR + RISE + 0.002, -2.23), yel)
	for q: float in [-1.0, 1.0]:
		Mk.box(b, Vector3(0.5, 1.0 - FLOOR, 1.16), Vector3(q * 0.965, (1.0 + FLOOR) / 2.0, -2.9), wall)
	Mk.box(b, Vector3(0.5, 0.98 - FLOOR, 0.92), Vector3(-0.965, (0.98 + FLOOR) / 2.0, 3.46), wall)
	# 의자: 가운데 통로 양쪽으로 두 자리씩 (문 자리는 비운다). 벽 받침과 다리, 방석, 플라스틱 등판, 등받이 위 손잡이.
	# 앞쪽 두 줄은 분홍 교통약자석. 뒤쪽 세 줄은 높은 단 위
	var rng := RandomNumberGenerator.new()
	rng.seed = plate.hash()
	var shell := Mk.mat(Color("#2a3a55"), 0.5)
	var frame := Mk.mat(Color("#9aa0a6"), 0.35, 0.7)
	var pink := Mk.fabric(Color("#c25a7c"))
	var rows: Array = []
	for k in 9:
		rows.append(-4.5 + k * 0.82)
	for z: float in rows:
		var fy := FLOOR + (RISE if z < -2.2 else 0.0)
		var cy := fy + 0.44
		for q: float in [-1.0, 1.0]:
			if q < 0.0 and z > -0.9 and z < 0.8:
				continue
			var sm: Material = pink if z > 1.0 else seat
			for x: float in [0.82, 0.38]:
				var sx := q * x
				Mk.soft(b, Vector3(0.42, 0.1, 0.4), Vector3(sx, cy - 0.05, z + 0.24), sm, 0.04, Vector3(-3, 0, 0))
				Mk.soft(b, Vector3(0.42, 0.56, 0.05), Vector3(sx, cy + 0.3, z + 0.02), sm, 0.04, Vector3(-8, 0, 0))
				Mk.soft(b, Vector3(0.44, 0.6, 0.03), Vector3(sx, cy + 0.3, z - 0.025), shell, 0.03, Vector3(-8, 0, 0))
				Mk.box(b, Vector3(0.36, 0.035, 0.34), Vector3(sx, cy - 0.115, z + 0.24), frame)
				if rng.randf() < 0.22:
					_rider(b, Vector3(sx, cy + 0.11, z + 0.16), rng, fy)
			# 통로 쪽 다리 하나와 벽 받침, 통로 쪽 등받이 위 손잡이
			Mk.cyl(b, 0.02, cy - 0.13 - fy, Vector3(q * 0.24, (cy - 0.13 + fy) / 2.0, z + 0.3), frame, Vector3.ZERO, -1.0, 10)
			Mk.box(b, Vector3(0.1, 0.01, 0.12), Vector3(q * 0.24, fy + 0.005, z + 0.3), frame)
			Mk.box(b, Vector3(0.12, 0.08, 0.3), Vector3(q * 1.15, cy - 0.12, z + 0.24), frame)
			Mk.tube(b, [Vector3(q * 0.2, cy + 0.56, z - 0.01), Vector3(q * 0.2, cy + 0.66, z - 0.03), Vector3(q * 0.34, cy + 0.66, z - 0.03), Vector3(q * 0.34, cy + 0.6, z - 0.02)], 0.012, frame)
	# 손잡이 기둥(노랑)은 바닥에서 천장까지, 기둥마다 빨간 하차 벨. 천장 난간과 손잡이 끈
	for z: float in [-1.3, 1.1, 3.0]:
		for q: float in [-1.0, 1.0]:
			Mk.cyl(b, 0.018, 2.355 - FLOOR, Vector3(q * 0.15, (2.355 + FLOOR) / 2.0, z), pole, Vector3.ZERO, -1.0, 10)
			Mk.box(b, Vector3(0.05, 0.08, 0.035), Vector3(q * 0.15, 1.35, z + 0.02), Mk.mat(Color("#b8221c"), 0.5))
			Mk.cyl(b, 0.013, 0.006, Vector3(q * 0.15, 1.36, z + 0.039), st.night_glow(Color("#ff4a3a"), 1.0), Vector3(90, 0, 0), -1.0, 12)
	for z: float in [-3.7, -2.4]:
		for q: float in [-1.0, 1.0]:
			Mk.cyl(b, 0.018, 2.355 - FLOOR - RISE, Vector3(q * 0.15, (2.355 + FLOOR + RISE) / 2.0, z), pole, Vector3.ZERO, -1.0, 10)
	for q: float in [-1.0, 1.0]:
		Mk.tube(b, [Vector3(q * 0.32, 2.22, -4.6), Vector3(q * 0.32, 2.22, 3.6)], 0.014, pole)
		for k in 14:
			var z := -4.4 + k * 0.6
			Mk.box(b, Vector3(0.012, 0.16, 0.012), Vector3(q * 0.32, 2.13, z), blk)
			Mk.box(b, Vector3(0.012, 0.012, 0.08), Vector3(q * 0.32, 2.05, z), blk)
	# 문 옆 카드 단말기 (기둥에 달린 상자와 초록 화면) 둘
	for p: Vector3 in [Vector3(-0.62, 0, 3.85), Vector3(-0.86, 0, 0.62)]:
		Mk.cyl(b, 0.02, 1.25 - FLOOR, Vector3(p.x, (1.25 + FLOOR) / 2.0, p.z), pole, Vector3.ZERO, -1.0, 10)
		Mk.soft(b, Vector3(0.13, 0.18, 0.07), Vector3(p.x, 1.32, p.z), Mk.mat(Color("#2b2d31"), 0.5), 0.015, Vector3(0, -90, 0))
		Mk.box(b, Vector3(0.004, 0.06, 0.08), Vector3(p.x - 0.037, 1.36, p.z), st.night_glow(Color("#4adf8a"), 0.9))
		Mk.box(b, Vector3(0.004, 0.05, 0.09), Vector3(p.x - 0.037, 1.27, p.z), Mk.mat(Color("#3a3d42"), 0.4))
	# 앞 안내 화면 (다음 정류장)
	Mk.box(b, Vector3(1.0, 0.13, 0.05), Vector3(0, 2.25, 4.8), Mk.mat(Color("#0c0d0f"), 0.4))
	fl._text(root, "다음 정류장  골목 시장", Vector3(0, 2.25, 4.772), 80, Color("#ff9a2a"), Mk.font_b, 0.0011, 180.0, false)
	# 운전석: 높은 단, 칸막이 (유리와 테), 요금함, 의자 (방석 · 등받이), 눕힌 운전대, 계기판, 운전자
	var dk := FLOOR + 0.38
	Mk.box(b, Vector3(0.95, dk - FLOOR, 1.9), Vector3(0.74, (dk + FLOOR) / 2.0, 4.05), wall)
	Mk.box(b, Vector3(0.95, 0.004, 0.05), Vector3(0.74, dk + 0.002, 3.12), yel)
	Mk.box(b, Vector3(0.03, 1.2, 0.03), Vector3(0.28, 1.25, 3.12), frame)
	Mk.box(b, Vector3(0.9, 0.03, 0.03), Vector3(0.73, 1.85, 3.12), frame)
	Mk.box(b, Vector3(0.88, 0.85, 0.008), Vector3(0.73, 1.42, 3.12), CarBody.glass())
	Mk.box(b, Vector3(0.9, 0.38, 0.02), Vector3(0.73, FLOOR + 0.6, 3.12), frame)
	Mk.box(b, Vector3(0.22, 0.6, 0.22), Vector3(0.12, FLOOR + 0.3, 4.55), Mk.mat(Color("#33363b"), 0.45, 0.4))
	Mk.box(b, Vector3(0.12, 0.05, 0.004), Vector3(0.12, FLOOR + 0.55, 4.438), st.night_glow(Color("#4adf8a"), 0.8))
	Mk.box(b, Vector3(0.14, 0.012, 0.06), Vector3(0.12, FLOOR + 0.61, 4.53), blk)
	var sw := Vector3(0.68, dk + 0.62, 4.5)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(62.0))
	var dseat := Mk.mat(Color("#2a2c30"), 0.85)
	Mk.cyl(b, 0.05, 0.22, Vector3(0.68, dk + 0.11, 4.0), frame, Vector3.ZERO, -1.0, 12)
	Mk.soft(b, Vector3(0.5, 0.12, 0.48), Vector3(0.68, dk + 0.27, 4.02), dseat, 0.05, Vector3(-3, 0, 0))
	Mk.soft(b, Vector3(0.5, 0.64, 0.12), Vector3(0.68, dk + 0.64, 3.78), dseat, 0.05, Vector3(-10, 0, 0))
	Mk.soft(b, Vector3(0.28, 0.16, 0.1), Vector3(0.68, dk + 1.04, 3.72), dseat, 0.04, Vector3(-8, 0, 0))
	var ring: Array = []
	for k in 16:
		var a := TAU * k / 16.0
		ring.append(sw + tilt * Vector3(cos(a) * 0.22, sin(a) * 0.22, 0))
	Mk.tube(b, ring, 0.018, blk, true)
	Mk.tube(b, [sw, sw + tilt * Vector3(0, 0, 0.3)], 0.035, blk)
	Mk.tube(b, [sw + tilt * Vector3(-0.2, 0, 0), sw + tilt * Vector3(0.2, 0, 0)], 0.014, blk)
	Mk.soft(b, Vector3(2.3, 0.16, 0.42), Vector3(0, 1.36, 4.98), Mk.mat(Color("#2a2c30"), 0.85), 0.05)
	Mk.box(b, Vector3(0.5, 0.14, 0.01), Vector3(0.68, 1.47, 4.76), Mk.mat(Color("#0c0e10"), 0.2), Vector3(-25, 0, 0))
	for gx: float in [0.56, 0.8]:
		Mk.cyl(b, 0.04, 0.004, Vector3(gx, 1.47, 4.753), Mk.glow(Color("#e6eef5"), 0.35), Vector3(65, 0, 0), -1.0, 16)
	CarBody.driver(b, Vector3(0.68, dk + 0.33 + 0.17, 3.97), sw, tilt, plate.hash() + 7, dk + 0.33, dk)
	# 오른쪽(-x) 문 두 곳: 검은 테 안의 유리 두 짝
	for dz: float in [4.45, 0.0]:
		for p: Array in [[Vector3(0.016, 2.0, 0.05), Vector3(-1.252, 1.36, dz - 0.5)], [Vector3(0.016, 2.0, 0.05), Vector3(-1.252, 1.36, dz + 0.5)], [Vector3(0.016, 2.0, 0.03), Vector3(-1.253, 1.36, dz)], [Vector3(0.016, 0.06, 1.0), Vector3(-1.252, 2.33, dz)], [Vector3(0.016, 0.3, 1.0), Vector3(-1.252, 0.5, dz)]]:
			Mk.box(b, p[0], p[1], blk)
		for s: float in [-0.25, 0.25]:
			Mk.box(b, Vector3(0.008, 1.62, 0.44), Vector3(-1.254, 1.46, dz + s), CarBody.glass())
	fl._text(root, "12", Vector3(-1.262, 2.15, 3.6), 160, Color("#ffb43a"), Mk.font_b, 0.0012, -90.0, false)
	# 앞: 행선지 판, 토끼 귀 거울, 와이퍼, 전조등, 범퍼, 번호판
	Mk.box(b, Vector3(1.5, 0.28, 0.02), Vector3(0, 2.55, fz + 0.005), Mk.mat(Color("#0c0d0f"), 0.4))
	fl._text(root, "12  큰길 순환", Vector3(0, 2.55, fz + 0.018), 150, Color("#ffb43a"), Mk.font_b, 0.0012, 0.0, false)
	for q: float in [-1.0, 1.0]:
		Mk.tube(b, [Vector3(q * 1.08, 2.78, fz - 0.1), Vector3(q * 1.3, 2.84, fz + 0.25), Vector3(q * 1.42, 2.62, fz + 0.42), Vector3(q * 1.44, 2.3, fz + 0.4)], 0.022, arm)
		Mk.soft(b, Vector3(0.1, 0.4, 0.22), Vector3(q * 1.44, 2.1, fz + 0.38), arm, 0.03, Vector3(0, q * -12.0, 0))
		Mk.box(b, Vector3(0.006, 0.36, 0.18), Vector3(q * 1.385, 2.1, fz + 0.36), Mk.mat(Color("#8fa0ad"), 0.05, 0.8), Vector3(0, q * -12.0, 0))
		Mk.tube(b, [Vector3(q * 0.1, 1.36, fz + 0.012), Vector3(q * 0.75, 1.9, fz + 0.012)], 0.012, blk)
		Mk.soft(b, Vector3(0.36, 0.13, 0.08), Vector3(q * 0.97, 0.7, fz - 0.03), st.night_glow(Color("#fff6e2"), 5.0), 0.04)
		Mk.box(b, Vector3(0.1, 0.12, 0.02), Vector3(q * 0.72, 0.7, fz + 0.002), Mk.glow(Color("#ff9a2a"), 0.8))
		# 뒤: 세로 등, 엔진 덮개 살
		Mk.soft(b, Vector3(0.14, 0.62, 0.06), Vector3(q * 1.1, 0.95, -fz + 0.01), Mk.glow(Color("#ff2a1e"), 1.6), 0.03)
		Mk.box(b, Vector3(0.1, 0.12, 0.02), Vector3(q * 1.1, 0.52, -fz - 0.012), Mk.glow(Color("#ff9a2a"), 0.8))
	Mk.soft(b, Vector3(2.44, 0.2, 0.12), Vector3(0, 0.46, fz - 0.02), blk, 0.04)
	Mk.box(b, Vector3(1.4, 0.13, 0.03), Vector3(0, 0.56, fz - 0.004), blk)
	CarBody.plate_at(root, b, Vector3(0, 0.44, fz + 0.045), true, plate, true)
	for k in 6:
		Mk.box(b, Vector3(1.5, 0.025, 0.02), Vector3(0, 0.62 + k * 0.07, -fz - 0.006), Mk.mat(Color("#1b4a33"), 0.6))
	Mk.soft(b, Vector3(2.44, 0.2, 0.12), Vector3(0, 0.38, -fz + 0.02), blk, 0.04)
	CarBody.plate_at(root, b, Vector3(0, 0.5, -fz - 0.045), false, plate, true)
	Mk.box(b, Vector3(0.6, 0.2, 0.02), Vector3(0, 2.55, -fz - 0.004), Mk.mat(Color("#0c0d0f"), 0.4))
	var t := Mk.label(root, "12", Vector3(0, 2.55, -fz - 0.016), 150, Color("#ffb43a"), Mk.font_b, 0.0012)
	t.rotation_degrees.y = 180.0


## 버스 승객: 앉은 몸과 머리
func _rider(b: Node3D, at: Vector3, rng: RandomNumberGenerator, floor_y := -1.0) -> void:
	var coats := ["#2d3a4f", "#5a5f66", "#7a3b32", "#3f5a43", "#d9d4c7", "#22252a", "#8a6a45", "#b55a6a"]
	var hairs := ["#1c1814", "#2b211a", "#4a3a2c", "#8d8a86"]
	var coat := Mk.mat(Color(coats[rng.randi() % coats.size()]), 0.85)
	Mk.soft(b, Vector3(0.36, 0.42, 0.2), at + Vector3(0, 0.1, 0.0), coat, 0.07)
	Mk.sph(b, 0.095, at + Vector3(0, 0.44, 0.02), Mk.mat(Color("#e0b592"), 0.7), Vector3(0.9, 1.05, 1.0), 14)
	Mk.sph(b, 0.1, at + Vector3(0, 0.47, -0.01), Mk.mat(Color(hairs[rng.randi() % hairs.size()]), 0.9), Vector3(0.95, 0.85, 1.0), 14)
	# 1.24.4: 앉은 다리 (허벅지는 앞으로, 정강이는 바닥으로)
	if floor_y < 0.0:
		return
	var pants := Mk.mat(Color(["#2b2f38", "#3a3d44", "#4a4136", "#23262b", "#5a6a80"][rng.randi() % 5]), 0.85)
	for q: float in [-1.0, 1.0]:
		var hip := at + Vector3(q * 0.09, -0.06, 0.06)
		var knee := at + Vector3(q * 0.1, -0.03, 0.42)
		var ank := Vector3(at.x + q * 0.1, floor_y + 0.08, at.z + 0.46)
		Mk.tube(b, [hip, knee], 0.065, pants)
		Mk.tube(b, [knee, ank], 0.048, pants)
		Mk.soft(b, Vector3(0.09, 0.07, 0.22), ank + Vector3(0, -0.045, 0.04), Mk.mat(Color("#1a1b1d"), 0.6), 0.03)


## 위에서 본 둥근 네모를 높이마다 이어 붙인 모양. rings: [폭, 길이, 모서리, 높이, 앞뒤로 밀기]
func _loft(b: Node3D, key: String, rings: Array, closed: bool, m: Material) -> void:
	var out: Array = []
	for r: Array in rings:
		out.append([WcLook.rrect(r[0], r[1], r[2]), r[3], 1.0, Vector2(0, r[4])])
	Mk.part(b, WcLook.loft(key, out, closed, closed), Vector3.ZERO, m)


## 승용차 바퀴: 바퀴 집 안의 검은 벽, 타이어, 은색 휠(테 · 살 다섯 · 가운데 뚜껑)과 그 뒤의 브레이크 원판
func _car_wheels(b: Node3D, hw: float, wr: float, axles: Array, arch: float, rim: Material) -> void:
	var tyre := Mk.mat(Color("#1c1d1f"), 0.88)
	var dk := Mk.mat(Color("#0b0c0d"), 0.9)
	var disc := Mk.mat(Color("#6b6f73"), 0.45, 0.6)
	for z: float in axles:
		for q: float in [-1.0, 1.0]:
			Mk.cyl(b, arch - 0.012, 0.02, Vector3(q * (hw - 0.3), wr, z), dk, Vector3(0, 0, 90), -1.0, 28)
			Mk.cyl(b, wr, 0.2, Vector3(q * (hw - 0.13), wr, z), tyre, Vector3(0, 0, 90), -1.0, 32)
			Mk.cyl(b, wr * 0.93, 0.012, Vector3(q * (hw - 0.026), wr, z), tyre, Vector3(0, 0, 90), -1.0, 32)
			Mk.cyl(b, wr * 0.62, 0.01, Vector3(q * (hw - 0.03), wr, z), dk, Vector3(0, 0, 90), -1.0, 24)
			Mk.cyl(b, wr * 0.48, 0.012, Vector3(q * (hw - 0.05), wr, z), disc, Vector3(0, 0, 90), -1.0, 20)
			var lip: Array = []
			for k in 20:
				var a := TAU * k / 20.0
				lip.append(Vector3(q * (hw - 0.022), wr + cos(a) * wr * 0.63, z + sin(a) * wr * 0.63))
			Mk.tube(b, lip, 0.014, rim, true)
			for k in 5:
				var a := k * TAU / 5.0 + 0.3
				Mk.box(b, Vector3(0.016, wr * 0.52, 0.05), Vector3(q * (hw - 0.02), wr + cos(a) * wr * 0.33, z + sin(a) * wr * 0.33), rim, Vector3(rad_to_deg(-a), 0, 0))
			Mk.cyl(b, wr * 0.15, 0.03, Vector3(q * (hw - 0.012), wr, z), rim, Vector3(0, 0, 90), -1.0, 16)


## 헤드라이트가 비추는 바닥
func _light_pool(root: Node3D, fz: float) -> void:
	if _pool == null:
		var img := Image.create(64, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 64:
				var u := absf(x - 31.5) / 31.5
				var t := y / 127.0
				var v := clampf(1.0 - u / lerpf(0.42, 1.0, t), 0.0, 1.0) * pow(1.0 - t, 1.3) * smoothstep(0.0, 0.08, t)
				img.set_pixel(x, y, Color(v, v * 0.94, v * 0.8))
		_pool = StandardMaterial3D.new()
		_pool.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_pool.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pool.albedo_texture = ImageTexture.create_from_image(img)
		_pool.albedo_color = Color(0.4, 0.4, 0.4)
	var qd := QuadMesh.new()
	qd.size = Vector2(3.6, 8.5)
	var pl := Mk.part(root, qd, Vector3(0, 0.03, fz + 4.2), _pool, Vector3(-90, 180, 0))
	pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pl.set_meta("pool", true)


func night(on: bool) -> void:
	for c: Dictionary in cars:
		for k in (c.n as Node).get_children():
			if k.has_meta("pool"):
				(k as Node3D).visible = on


## 신호: 0 초록, 1 노랑, 2 빨강 (차 기준)
static func signal_now() -> int:
	var t := fmod(Time.get_unix_time_from_system(), CYCLE)
	return 0 if t < GREEN else (1 if t < YELLOW else 2)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	var live := p.x > -25.0 and p.x < 14.0 and (p.z > 3.2 or p.x < -9.8)
	if live != _live:
		_live = live
		# 길에서는 멀리까지, 안에서는 가까운 곳만 그린다
		var mc: Variant = st.fl.get_parent().get("cam")
		if mc is Camera3D:
			(mc as Camera3D).far = 95.0 if live else 30.0
		if not live:
			for c: Dictionary in cars:
				(c.snd as AudioStreamPlayer3D).stop()
	if not live:
		return
	var sg := signal_now()
	if sg != _sig:
		_sig = sg
		for k in 3:
			_lens(st.car_l[k], [Color("#ff3b2c"), Color("#ffb62e"), Color("#35d07f")][k], k == 2 - sg)
		for k in 2:
			_lens(st.ped_l[k], [Color("#ff3b2c"), Color("#35d07f")][k], (k == 1) == (sg == 2))
	dt = minf(dt, 0.05)
	for c: Dictionary in cars:
		_drive(c, dt, sg, p)


func _lens(m: StandardMaterial3D, c: Color, on: bool) -> void:
	m.emission_energy_multiplier = 2.8 if on else 0.04
	m.albedo_color = c if on else c.darkened(0.8)


## 차 한 대를 움직인다: 앞차와 정지선을 보고 속도를 줄인다.
func _drive(c: Dictionary, dt: float, sg: int, eye: Vector3) -> void:
	var way := 1.0 if int(c.lane) == 0 else -1.0
	var n: Node3D = c.n
	var s: AudioStreamPlayer3D = c.snd
	if float(c.wait) > 0.0:
		c.wait = float(c.wait) - dt
		if float(c.wait) > 0.0:
			return
		c.z = Street.Z0 if way > 0.0 else Street.Z1
		c.v = float(c.top)
		n.visible = true
	var nose := float(c.z) + way * float(c.len) / 2.0
	var free := 99.0
	for o: Dictionary in cars:
		if is_same(o, c) or int(o.lane) != int(c.lane) or float(o.wait) > 0.0 or (float(o.z) - float(c.z)) * way <= 0.0:
			continue
		free = minf(free, maxf(0.0, (float(o.z) - way * float(o.len) / 2.0 - nose) * way - 1.8))
	if sg > 0:
		var gap := ((Street.ZEBRA.x - 1.6 if way > 0.0 else Street.ZEBRA.y + 1.6) - nose) * way
		if gap > -0.3 and (sg == 2 or gap > float(c.v) * float(c.v) / 9.0):
			free = minf(free, maxf(0.0, gap))
	var want := minf(float(c.top), sqrt(2.0 * 2.6 * free))
	c.v = move_toward(float(c.v), want, (2.0 if want > float(c.v) else 6.5) * dt)
	c.z = float(c.z) + way * float(c.v) * dt
	n.position.z = float(c.z)
	# 1.24: 터널 안 깊은 곳에서는 보이지 않는다 (어둠에서 나오고 어둠으로 들어간다)
	n.visible = float(c.z) > float(Street.TUN[0]) - 4.0 and float(c.z) < float(Street.TUN[1]) + 4.0
	if float(c.z) * way > (Street.Z1 if way > 0.0 else -Street.Z0):
		c.wait = randf_range(0.5, 5.0)
		n.visible = false
		s.stop()
		return
	var close := n.position.distance_to(eye) < 26.0
	if close and not s.playing:
		if s.stream == null:
			var w: AudioStreamWAV = load("res://assets/audio/car.wav")
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
			s.stream = w
		s.play(randf() * 1.5)
	elif not close and s.playing:
		s.stop()
	if close:
		s.volume_db = -30.0 + 16.0 * clampf(float(c.v) / 9.0, 0.0, 1.0)
