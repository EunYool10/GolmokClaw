extends RefCounted
## 1.24: 큰길 승용차(세단 · 택시 · SUV)의 몸통. 옆에서 본 선(보닛, 창 아래 선, 트렁크)을 따라 단면을
## 앞뒤로 이어 붙이고, 바퀴 자리는 몸통 아래를 둥글게 파낸다. 창은 비쳐서 대시보드 · 운전대 · 의자가 보인다.
## 앞이 +z, 운전석은 왼쪽(+x).

## L 길이, hw 반폭, wr 바퀴 반지름, axles 앞뒤 바퀴 z, top 몸통 윗선, bot 몸통 아랫선,
## belt 창 아래 높이, gw 창의 반폭(아래, 지붕), roof 창 윗선(뒤 창 밑 → 앞 유리 밑), rz 평평한 지붕 구간,
## pillars 검은 기둥 z, seats 앞뒤 등받이 z, sh 바닥에서 의자 방석까지
const SPEC := {
	"sedan": {"L": 4.52, "hw": 0.9, "wr": 0.325, "axles": [-1.36, 1.4],
		"top": [[-2.26, 0.6], [-2.24, 0.74], [-2.19, 0.84], [-2.08, 0.92], [-1.9, 0.965], [-1.66, 0.985], [0.62, 0.985], [0.8, 0.975], [1.3, 0.945], [1.8, 0.895], [2.06, 0.845], [2.17, 0.8], [2.23, 0.74], [2.26, 0.6]],
		"bot": [[-2.26, 0.4], [-2.22, 0.3], [-2.12, 0.24], [-1.95, 0.215], [1.95, 0.215], [2.12, 0.235], [2.22, 0.28], [2.26, 0.36]],
		"belt": 0.975, "gw": [0.815, 0.64],
		"roof": [[-1.66, 0.975], [-1.5, 1.1], [-1.3, 1.25], [-1.1, 1.36], [-0.92, 1.415], [-0.7, 1.435], [-0.2, 1.44], [0.0, 1.425], [0.16, 1.375], [0.34, 1.26], [0.5, 1.13], [0.66, 0.975]],
		"rz": [-0.95, 0.04], "pillars": [-0.44], "seats": [-0.36, -1.2], "sh": 0.18},
	"suv": {"L": 4.62, "hw": 0.94, "wr": 0.36, "axles": [-1.4, 1.42],
		"top": [[-2.31, 0.78], [-2.29, 0.93], [-2.25, 1.03], [-2.18, 1.085], [-2.0, 1.095], [0.56, 1.095], [0.76, 1.085], [1.3, 1.055], [1.8, 1.01], [2.08, 0.955], [2.2, 0.9], [2.27, 0.82], [2.31, 0.68]],
		"bot": [[-2.31, 0.46], [-2.27, 0.35], [-2.16, 0.29], [-1.98, 0.27], [1.98, 0.27], [2.16, 0.29], [2.27, 0.35], [2.31, 0.44]],
		"belt": 1.085, "gw": [0.86, 0.74],
		"roof": [[-2.16, 1.085], [-2.11, 1.35], [-2.06, 1.6], [-1.98, 1.69], [-1.8, 1.72], [-0.2, 1.73], [0.04, 1.71], [0.24, 1.62], [0.44, 1.43], [0.6, 1.25], [0.72, 1.085]],
		"rz": [-1.9, -0.02], "pillars": [-0.4, -1.42], "seats": [-0.32, -1.28], "sh": 0.26},
	# 트럭 앞머리 (짐칸 앞, 바퀴 위에 앉는 캡): z0 ~ z1, 앞바퀴 하나만 몸통에 파인다
	"cab": {"L": 5.1, "z0": 0.7, "z1": 2.55, "cab": true, "hw": 0.87, "wr": 0.325, "axles": [1.72],
		"top": [[0.7, 1.3], [2.3, 1.3], [2.44, 1.28], [2.51, 1.2], [2.55, 1.02]],
		"bot": [[0.7, 0.56], [2.38, 0.56], [2.5, 0.5], [2.55, 0.52]],
		"belt": 1.29, "gw": [0.83, 0.76],
		"roof": [[0.74, 1.29], [0.76, 2.0], [2.06, 2.04], [2.26, 1.99], [2.36, 1.8], [2.46, 1.29]],
		"rz": [0.76, 2.1], "pillars": [], "seats": [1.32], "sh": 0.36},
}

static var _glass: StandardMaterial3D


## 비치는 차 유리: 양쪽 면이 다 보이고, 안이 어둡게 비친다
static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = Color(0.07, 0.09, 0.11, 0.66)
		_glass.roughness = 0.04
		_glass.metallic_specular = 1.0
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glass


## 선 위의 값: pts = [[z, v], ...] (z가 커지는 차례), 사이는 곧게 잇는다
static func _at(pts: Array, z: float) -> float:
	if z <= float(pts[0][0]):
		return float(pts[0][1])
	for i in pts.size() - 1:
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		if z <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), (z - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001))
	return float(pts[-1][1])


## 위에서 본 몸통의 폭 배율: 앞뒤 끝이 둥글다
static func _plan(c: Dictionary, z: float) -> float:
	var z0 := _z0(c)
	var z1 := _z1(c)
	if c.get("cab", false):
		return _at([[z1 - 0.15, 1.0], [z1 - 0.05, 0.97], [z1, 0.9]], z)
	return _at([[z0, 0.8], [z0 + 0.05, 0.92], [z0 + 0.15, 0.975], [z0 + 0.4, 1.0], [z1 - 0.4, 1.0], [z1 - 0.15, 0.975], [z1 - 0.05, 0.92], [z1, 0.8]], z)


## 몸통의 뒤 끝과 앞 끝
static func _z0(c: Dictionary) -> float:
	return float(c.get("z0", -float(c.L) / 2.0))


static func _z1(c: Dictionary) -> float:
	return float(c.get("z1", float(c.L) / 2.0))


## 단면 하나: 아래 yb · 위 yt, 아래 반폭 wb · 위 반폭 wt, 모서리 rb · rt
static func _sec(z: float, yb: float, yt: float, wb: float, wt: float, rb: float, rt: float, n := 4) -> PackedVector3Array:
	var h := maxf(yt - yb, 0.0)
	rb = minf(rb, minf(wb, h * 0.5))
	rt = minf(rt, minf(wt, h * 0.5))
	var out := PackedVector3Array()
	var cs: Array = [[Vector2(wb - rb, yb + rb), rb, -PI / 2.0], [Vector2(wt - rt, yt - rt), rt, 0.0], [Vector2(rt - wt, yt - rt), rt, PI / 2.0], [Vector2(rb - wb, yb + rb), rb, PI]]
	for c: Array in cs:
		var o: Vector2 = c[0]
		var r: float = c[1]
		for i in n + 1:
			var t: float = float(c[2]) + PI / 2.0 * float(i) / n
			out.append(Vector3(o.x + cos(t) * r, o.y + sin(t) * r, z))
	# Godot는 시계 방향으로 도는 면을 앞면으로 본다
	out.reverse()
	return out


## 바퀴 집의 반지름
static func arch_r(c: Dictionary) -> float:
	return float(c.wr) + 0.075


## 몸통 아랫선: 바퀴 위에서는 둥글게 올라간다
static func _yb(c: Dictionary, z: float) -> float:
	var yb := _at(c.bot, z)
	var wr: float = c.wr
	var r := arch_r(c)
	for ax: float in c.axles:
		var dz := z - ax
		if absf(dz) <= r:
			yb = maxf(yb, wr + sqrt(maxf(r * r - dz * dz, 0.0)))
	return yb


## 옆면의 x (높이 y에서): 아래가 조금 넓고 위로 갈수록 안으로 든다
static func side_x(c: Dictionary, z: float, y: float) -> float:
	var w: float = float(c.hw) * _plan(c, z)
	var yb := _yb(c, z)
	var yt := _at(c.top, z)
	var t := clampf((y - (yb + 0.06)) / maxf(yt - 0.07 - (yb + 0.06), 0.01), 0.0, 1.0)
	return lerpf(w - 0.02, w - 0.05, t)


static func _zs(c: Dictionary, lists: Array, extra: Array) -> Array:
	var z0 := _z0(c)
	var z1 := _z1(c)
	var zs: Array = extra.duplicate()
	for pts: Array in lists:
		for p: Array in pts:
			zs.append(float(p[0]))
	zs.sort()
	var out: Array = []
	for z: float in zs:
		if z < z0 - 0.0001 or z > z1 + 0.0001:
			continue
		if out.is_empty() or z - float(out[-1]) > 0.006:
			out.append(z)
	return out


## 차 한 대의 몸통 · 창 · 안 · 등 · 번호판 · 거울. 바퀴는 traffic.gd가 단다.
static func build(st: Street, root: Node3D, b: Node3D, kind: String, paint: StandardMaterial3D, plate: String) -> Dictionary:
	var c: Dictionary = SPEC[kind if SPEC.has(kind) else "sedan"]
	var hw: float = c.hw
	var cab: bool = c.get("cab", false)
	var blk := Mk.mat(Color("#15171a"), 0.7)
	var trim := Mk.mat(Color("#1d1f22"), 0.45)
	var chrome := Mk.mat(Color("#c3c8cc"), 0.22, 0.9)
	# 몸통: 단면을 앞뒤로 잇고, 바퀴 집의 가장자리는 각을 세운다
	var r := arch_r(c)
	var extra: Array = []
	var edges: Array = []
	for ax: float in c.axles:
		for k in 15:
			extra.append(ax - r + 2.0 * r * k / 14.0)
		for e: float in [ax - r - 0.01, ax + r + 0.01]:
			extra.append(e)
		edges.append_array([ax - r - 0.01, ax - r, ax + r, ax + r + 0.01])
	for k in 19:
		extra.append(lerpf(_z0(c), _z1(c), k / 18.0))
	var tb := _tub(c)
	for k in 13:
		extra.append(lerpf(tb.x, tb.y, k / 12.0))
	extra.append_array([tb.x - 0.008, tb.y + 0.008])
	var zs := _zs(c, [c.top, c.bot], extra)
	var rings: Array = []
	var sharp: Array = []
	for z: float in zs:
		var yb := _yb(c, z)
		var yt := _at(c.top, z)
		var ring := _body_sec(c, z, z >= tb.x - 0.0001 and z <= tb.y + 0.0001)
		if rings.is_empty():
			rings.append(Loft.pt(Vector3(0, (yb + yt) / 2.0, z - 0.004), ring.size()))
		for e: float in edges:
			if absf(z - e) < 0.003:
				sharp.append(rings.size() - 1)
				sharp.append(rings.size())
		rings.append(ring)
	var zl: float = zs[-1]
	rings.append(Loft.pt(Vector3(0, (_yb(c, zl) + _at(c.top, zl)) / 2.0, zl + 0.004), (rings[-1] as PackedVector3Array).size()))
	Mk.part(b, Loft.skin(rings, sharp), Vector3.ZERO, paint)
	_liner(b, c, zs)
	_cabin(b, c, paint, trim, chrome, kind)
	_inside(b, c, plate)
	_doors(b, c, chrome, kind, paint)
	_lamps(st, root, b, c, blk, chrome, plate, kind)
	if cab:
		return {"top": _top(c)}
	# 바닥 아래: 어두운 차대가 바퀴 사이에 보인다
	var ax0: float = c.axles[0]
	var ax1: float = c.axles[1]
	Mk.box(b, Vector3(hw * 2.0 - 0.3, 0.1, ax1 - ax0 - r * 2.0 + 0.1), Vector3(0, 0.2, (ax0 + ax1) / 2.0), blk)
	# 옆 문턱의 검은 띠
	for q: float in [-1.0, 1.0]:
		var za := ax0 + r + 0.03
		var zb := ax1 - r - 0.03
		var pts: Array = []
		for k in 6:
			var z := lerpf(za, zb, k / 5.0)
			pts.append(Vector3(q * (side_x(c, z, 0.27) + 0.004), 0.27, z))
		Mk.tube(b, pts, 0.028, trim)
	return {"L": c.L, "hw": hw, "wr": c.wr, "axles": c.axles, "arch": r, "top": _top(c)}


## 지붕의 가장 높은 곳
static func _top(c: Dictionary) -> float:
	var t := 0.0
	for p: Array in c.roof:
		t = maxf(t, float(p[1]))
	return t


## 창의 반폭 (높이 y에서)
static func _gw(c: Dictionary, y: float) -> float:
	var g0: float = c.gw[0]
	var g1: float = c.gw[1]
	return g0 - (g0 - g1) * clampf((y - float(c.belt)) / (_top(c) - float(c.belt)), 0.0, 1.0)


## 창(앞 유리, 옆 창, 뒤 유리)과 지붕, 기둥
static func _cabin(b: Node3D, c: Dictionary, paint: Material, trim: Material, chrome: Material, kind: String) -> void:
	var roof: Array = c.roof
	var belt: float = c.belt
	var za: float = roof[0][0]
	var zb: float = roof[-1][0]
	var top := _top(c)
	var ex: Array = []
	for k in 29:
		ex.append(lerpf(za, zb, k / 28.0))
	var zs := _zs(c, [roof], ex)
	var rings: Array = []
	for z: float in zs:
		var y := maxf(_at(roof, z), belt - 0.026)
		var ring := _sec(z, belt - 0.03, y, float(c.gw[0]), _gw(c, y), 0.0, 0.06, 3)
		if rings.is_empty():
			rings.append(Loft.pt(Vector3(0, belt - 0.015, z - 0.002), ring.size()))
		rings.append(ring)
	rings.append(Loft.pt(Vector3(0, belt - 0.015, zb + 0.002), (rings[-1] as PackedVector3Array).size()))
	Mk.part(b, Loft.skin(rings, [], false), Vector3.ZERO, glass())
	# 지붕 판: 유리 위를 덮는다
	var rz: Array = c.rz
	var rr: Array = []
	for k in 13:
		var z := lerpf(float(rz[0]), float(rz[1]), k / 12.0)
		var y := _at(roof, z)
		var w := _gw(c, y)
		var ring := _sec(z, y - 0.035, y + 0.012, w + 0.008, w - 0.03, 0.01, 0.04, 3)
		if rr.is_empty():
			rr.append(Loft.pt(Vector3(0, y - 0.01, z - 0.002), ring.size()))
		rr.append(ring)
	var zl: float = rz[1]
	rr.append(Loft.pt(Vector3(0, _at(roof, zl) - 0.01, zl + 0.002), (rr[-1] as PackedVector3Array).size()))
	Mk.part(b, Loft.skin(rr), Vector3.ZERO, paint)
	# 앞 기둥과 뒤 기둥은 차 색, 가운데 기둥은 검다
	for q: float in [-1.0, 1.0]:
		for seg: Array in [[zb, float(rz[1]), 0.03], [za, float(rz[0]), 0.05 if kind != "suv" else 0.04]]:
			var pts: Array = []
			for k in 7:
				var z := lerpf(float(seg[0]), float(seg[1]), k / 6.0)
				var y := maxf(_at(roof, z), belt)
				pts.append(Vector3(q * (_gw(c, y) - float(seg[2]) * 0.4), y - float(seg[2]) * 0.3, z))
			Mk.tube(b, pts, float(seg[2]), paint)
		for z: float in c.pillars:
			Mk.tube(b, [Vector3(q * (float(c.gw[0]) + 0.004), belt - 0.01, z), Vector3(q * (_gw(c, top) + 0.004), top - 0.03, z)], 0.032, trim)
		# 창 아래 띠
		var pts2: Array = []
		for k in 5:
			pts2.append(Vector3(q * (float(c.gw[0]) + 0.006), belt - 0.006, lerpf(za + 0.12, zb - 0.06, k / 4.0)))
		Mk.tube(b, pts2, 0.008, chrome)
	# 와이퍼 두 개: 앞 유리 아래에 누워 있다
	var wz := zb - 0.07
	var wy := _at(roof, wz) + 0.012
	for p: Array in [[-0.62, 0.02], [-0.04, 0.6]]:
		Mk.tube(b, [Vector3(float(p[0]), wy, wz), Vector3(float(p[1]), wy + 0.012, wz - 0.012)], 0.009, trim)
	# 지붕 안테나 (상어 지느러미)
	if not c.get("cab", false):
		Mk.soft(b, Vector3(0.06, 0.06, 0.2), Vector3(0, top + 0.035, float(rz[0]) + 0.16), trim, 0.025)
	if kind == "suv":
		for q: float in [-1.0, 1.0]:
			var x := q * (_gw(c, top) - 0.1)
			Mk.tube(b, [Vector3(x, top + 0.055, float(rz[0]) + 0.08), Vector3(x, top + 0.055, float(rz[1]) - 0.1)], 0.016, chrome)
			for z: float in [float(rz[0]) + 0.1, float(rz[1]) - 0.12]:
				Mk.box(b, Vector3(0.03, 0.06, 0.08), Vector3(x, top + 0.03, z), trim)


## 1.24.4: 실내로 파인 구간 (뒤 창 밑 조금 앞 ~ 앞 유리 밑 조금 뒤)
static func _tub(c: Dictionary) -> Vector2:
	var roof: Array = c.roof
	return Vector2(float(roof[0][0]) + 0.15, float(roof[-1][0]) - 0.1)


## 문 안쪽 벽의 x (폭 w인 단면에서)
static func _inner_x(c: Dictionary, w: float) -> float:
	return minf(float(c.gw[0]) - 0.035, w - 0.124)


## 바퀴 집 안쪽 벽의 x
static func _well_x(c: Dictionary) -> float:
	return float(c.hw) - 0.32


## 실내 바닥 높이
static func floor_y(c: Dictionary, z: float) -> float:
	return _at(c.bot, z) + 0.15


## 1.24.4: 몸통 단면: 바깥 둥근 네모에 (1) 위에서 실내로 파인 자리 (문 안쪽 벽 → 바퀴 집 위 → 바닥), (2) 아래 가운데가
## 바퀴 사이로 내려온 차대 (바퀴 집은 양옆만 판다). 실내 밖에서는 파인 자리가 납작해진다 (점 수는 늘 같다)
static func _body_sec(c: Dictionary, z: float, inside: bool) -> PackedVector3Array:
	var yb := _yb(c, z)
	var yt := _at(c.top, z)
	var w := float(c.hw) * _plan(c, z)
	var wb := w - 0.02
	var wt := w - 0.05
	var h := maxf(yt - yb, 0.0)
	var rb := minf(0.06, minf(wb, h * 0.5))
	var rt := minf(0.07, minf(wt, h * 0.5))
	var x1 := minf(_inner_x(c, w), wt - rt - 0.004)
	var xa := _well_x(c)
	var xw := xa - 0.03
	var ybf := _at(c.bot, z)
	var fy := yt
	var yw := yt
	if inside:
		fy = floor_y(c, z)
		yw = maxf(yb + 0.05, fy)
	var out := PackedVector3Array()
	var cs: Array = [[Vector2(wb - rb, yb + rb), rb, -PI / 2.0], [Vector2(wt - rt, yt - rt), rt, 0.0], [Vector2(rt - wt, yt - rt), rt, PI / 2.0], [Vector2(rb - wb, yb + rb), rb, PI]]
	for ci in 4:
		var cc: Array = cs[ci]
		var o: Vector2 = cc[0]
		var r: float = cc[1]
		for i in 5:
			var t: float = float(cc[2]) + PI / 2.0 * float(i) / 4.0
			out.append(Vector3(o.x + cos(t) * r, o.y + sin(t) * r, z))
		if ci == 1:
			for p: Vector2 in [Vector2(x1, yt), Vector2(x1, yw), Vector2(xw, yw), Vector2(xw, fy), Vector2(-xw, fy), Vector2(-xw, yw), Vector2(-x1, yw), Vector2(-x1, yt)]:
				out.append(Vector3(p.x, p.y, z))
	for p: Vector2 in [Vector2(-xa, yb), Vector2(-xa, ybf), Vector2(xa, ybf), Vector2(xa, yb)]:
		out.append(Vector3(p.x, p.y, z))
	out.reverse()
	return out


## 1.24.4: 실내 안쪽 면 (문 안쪽 · 바퀴 집 · 바닥): 몸통의 파인 자리 바로 안에 덮는 어두운 내장재
static func _liner(b: Node3D, c: Dictionary, zs: Array) -> void:
	var tb := _tub(c)
	var rings: Array = []
	var xa := _well_x(c)
	var xw := xa - 0.03 - 0.004
	for z: float in zs:
		if z < tb.x - 0.0001 or z > tb.y + 0.0001:
			continue
		var yt := _at(c.top, z)
		var w := float(c.hw) * _plan(c, z)
		var x1 := minf(_inner_x(c, w), w - 0.05 - 0.07 - 0.004) - 0.004
		var fy := floor_y(c, z) + 0.004
		var yw := maxf(_yb(c, z) + 0.054, fy)
		var ring := PackedVector3Array()
		for p: Vector2 in [Vector2(x1 + 0.055, yt + 0.003), Vector2(x1, yt + 0.003), Vector2(x1, yw), Vector2(xw, yw), Vector2(xw, fy),
				Vector2(-xw, fy), Vector2(-xw, yw), Vector2(-x1, yw), Vector2(-x1, yt + 0.003), Vector2(-x1 - 0.055, yt + 0.003)]:
			ring.append(Vector3(p.x, p.y, z))
		rings.append(ring)
	var m := Mk.mat(Color("#2b2c30"), 0.85).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	Mk.part(b, Loft.skin(rings, [], false), Vector3.ZERO, m)


## 1.24.4: 안: 대시보드 (계기판 · 송풍구 · 가운데 화면 · 글러브 박스), 운전대와 기둥, 가운데 콘솔 (기어 · 컵 홀더 · 팔걸이),
## 앞 의자 둘 (받침 · 방석 · 등받이 · 머리 받침), 뒤 긴 의자, 문 안쪽 (팔걸이 · 손잡이 · 스피커 · 창 단추), 안전띠,
## 천장 내장재 · 햇빛 가리개 · 룸미러, 뒤 선반 (승용) · 짐칸 바닥 (SUV), 운전하는 사람 (다리까지)
static func _inside(b: Node3D, c: Dictionary, plate: String) -> void:
	var belt: float = c.belt
	var roof: Array = c.roof
	var za: float = roof[0][0]
	var zb: float = roof[-1][0]
	var g0: float = c.gw[0]
	var cab: bool = c.get("cab", false)
	var tb := _tub(c)
	var x1 := _inner_x(c, float(c.hw)) - 0.008
	var sh: float = c.get("sh", 0.2)
	var dark := Mk.mat(Color("#2a2c30"), 0.85)
	var trim := Mk.mat(Color("#1f2023"), 0.6)
	var seat := Mk.fabric(Color("#3b3d42"))
	var chrome := Mk.mat(Color("#b9bec3"), 0.25, 0.9)
	var head_m := Mk.mat(Color("#c9c5bc"), 0.92)
	var yt_f := _at(c.top, zb - 0.1)
	var yt_r := _at(c.top, za + 0.1)
	# 앞 유리 밑 덮개, 대시보드 위 · 아래, 가운데 기둥, 송풍구, 글러브 박스 선
	Mk.box(b, Vector3(x1 * 2.0, 0.008, zb - (tb.y - 0.12)), Vector3(0, yt_f + 0.006, (zb + tb.y - 0.12) / 2.0), trim)
	# 대시보드 아래는 발 놓는 자리 (앞 벽은 덮개로)
	var fyd := floor_y(c, tb.y - 0.2)
	var fz: float = c.seats[0]
	var fy := floor_y(c, fz + 0.25)
	var ys := fy + sh
	var dy := minf(ys + 0.2, belt - 0.12)
	Mk.box(b, Vector3(x1 * 2.0, belt - 0.01 - dy, tb.y - (zb - 0.45)), Vector3(0, (belt - 0.01 + dy) / 2.0, (tb.y + zb - 0.45) / 2.0 - 0.002), dark)
	Mk.box(b, Vector3(x1 * 2.0, dy - fyd, 0.012), Vector3(0, (dy + fyd) / 2.0, tb.y - 0.008), dark)
	Mk.box(b, Vector3(x1 * 2.0 - 0.02, 0.006, tb.y - (zb - 0.6)), Vector3(0, fyd + 0.008, (tb.y + zb - 0.6) / 2.0), Mk.mat(Color("#1b1c1f"), 0.95))
	Mk.soft(b, Vector3((g0 - 0.06) * 2.0, 0.12, 0.3), Vector3(0, belt + 0.05, zb - 0.32), dark, 0.04)
	Mk.box(b, Vector3(0.24, belt - 0.05 - (fyd + 0.2), 0.1), Vector3(0, (belt - 0.05 + fyd + 0.2) / 2.0, zb - 0.5), dark)
	Mk.box(b, Vector3(0.22, 0.13, 0.012), Vector3(0, belt + 0.14, zb - 0.4), Mk.mat(Color("#0d1013"), 0.15), Vector3(-12, 0, 0))
	Mk.box(b, Vector3(0.2, 0.11, 0.004), Vector3(0, belt + 0.141, zb - 0.407), Mk.glow(Color("#3a5a78"), 0.5), Vector3(-12, 0, 0))
	for vx: float in [-0.56, -0.09, 0.09, 0.56]:
		Mk.box(b, Vector3(0.12, 0.04, 0.012), Vector3(vx, belt + 0.03, zb - 0.474), trim)
		for k in 3:
			Mk.box(b, Vector3(0.11, 0.003, 0.004), Vector3(vx, belt + 0.018 + k * 0.012, zb - 0.481), Mk.mat(Color("#3c3e42"), 0.5))
	Mk.box(b, Vector3(0.36, 0.004, 0.004), Vector3(-0.37, belt - 0.12, zb - 0.452), trim)
	Mk.box(b, Vector3(0.05, 0.016, 0.01), Vector3(-0.37, belt - 0.15, zb - 0.456), chrome)
	# 운전대 (운전석은 왼쪽, +x). 트럭은 눕혀 있다. 뒤에 계기판 덮개와 바늘 둘
	var sw := Vector3(0.37, belt + (0.17 if cab else 0.02), zb - (0.52 if cab else 0.56))
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(50.0 if cab else 24.0))
	var ring: Array = []
	for k in 14:
		var a := TAU * k / 14.0
		ring.append(sw + tilt * Vector3(cos(a) * 0.17, sin(a) * 0.17, 0))
	Mk.tube(b, ring, 0.016, dark, true)
	Mk.tube(b, [sw, sw + tilt * Vector3(0, 0, 0.3)], 0.03, dark)
	Mk.tube(b, [sw + tilt * Vector3(-0.16, 0, 0), sw + tilt * Vector3(0.16, 0, 0)], 0.012, dark)
	Mk.cyl(b, 0.05, 0.03, sw + tilt * Vector3(0, 0, 0.01), trim, Vector3(rad_to_deg(tilt.get_euler().x) + 90.0, 0, 0), -1.0, 14)
	Mk.soft(b, Vector3(0.36, 0.07, 0.14), Vector3(0.37, belt + 0.12, zb - 0.47), dark, 0.03)
	Mk.box(b, Vector3(0.32, 0.08, 0.008), Vector3(0.37, belt + 0.06, zb - 0.478), Mk.mat(Color("#0c0e10"), 0.2))
	for gx: float in [0.29, 0.45]:
		Mk.cyl(b, 0.032, 0.004, Vector3(gx, belt + 0.06, zb - 0.483), Mk.glow(Color("#e6eef5"), 0.35), Vector3(90, 0, 0), -1.0, 16)
		Mk.cyl(b, 0.026, 0.005, Vector3(gx, belt + 0.06, zb - 0.485), Mk.mat(Color("#101316"), 0.3), Vector3(90, 0, 0), -1.0, 16)
		Mk.box(b, Vector3(0.003, 0.024, 0.003), Vector3(gx + 0.006, belt + 0.068, zb - 0.489), Mk.glow(Color("#ff6a3a"), 0.8), Vector3(0, 0, -30))
	# 앞 의자
	for q: float in [-1.0, 1.0]:
		var sx := q * 0.37
		Mk.box(b, Vector3(0.36, ys - 0.1 - fy, 0.36), Vector3(sx, (ys - 0.1 + fy) / 2.0, fz + 0.26), trim)
		for rx: float in [-0.15, 0.15]:
			Mk.box(b, Vector3(0.03, 0.025, 0.56), Vector3(sx + rx, fy + 0.012, fz + 0.24), Mk.mat(Color("#4a4d52"), 0.4, 0.6))
		Mk.soft(b, Vector3(0.5, 0.13, 0.5), Vector3(sx, ys - 0.065, fz + 0.25), seat, 0.05, Vector3(-4, 0, 0))
		for bx: float in [-0.22, 0.22]:
			Mk.soft(b, Vector3(0.08, 0.06, 0.46), Vector3(sx + bx, ys + 0.0, fz + 0.25), seat, 0.03, Vector3(-4, 0, 0))
		Mk.soft(b, Vector3(0.5, 0.58, 0.13), Vector3(sx, ys + 0.29, fz), seat, 0.05, Vector3(-12, 0, 0))
		for bx: float in [-0.21, 0.21]:
			Mk.soft(b, Vector3(0.08, 0.46, 0.08), Vector3(sx + bx, ys + 0.26, fz + 0.04), seat, 0.03, Vector3(-12, 0, 0))
		var hy := ys + 0.66
		for px: float in [-0.06, 0.06]:
			Mk.cyl(b, 0.007, 0.08, Vector3(sx + px, hy - 0.08, fz - 0.07), chrome, Vector3.ZERO, -1.0, 8)
		Mk.soft(b, Vector3(0.26, 0.16, 0.1), Vector3(sx, hy, fz - 0.08), seat, 0.04, Vector3(-8, 0, 0))
	# 가운데 콘솔: 기어 손잡이, 컵 홀더 둘, 팔걸이 (앞 의자 사이)
	var cz0 := fz - 0.05
	var cz1 := zb - 0.45
	var cy := fy + sh + 0.06
	Mk.box(b, Vector3(0.22, cy - fy, cz1 - cz0), Vector3(0, (cy + fy) / 2.0, (cz0 + cz1) / 2.0), dark)
	Mk.soft(b, Vector3(0.22, 0.07, 0.3), Vector3(0, cy + 0.03, fz + 0.1), seat, 0.03)
	for k in 2:
		Mk.cyl(b, 0.035, 0.006, Vector3(-0.05 + k * 0.1, cy + 0.001, fz + 0.36), Mk.mat(Color("#0e0f11"), 0.5), Vector3.ZERO, -1.0, 14)
	var gz := fz + 0.5
	Mk.box(b, Vector3(0.1, 0.006, 0.14), Vector3(0, cy + 0.003, gz), trim)
	Mk.cyl(b, 0.008, 0.1, Vector3(0, cy + 0.05, gz), chrome, Vector3(-10, 0, 0), -1.0, 8)
	Mk.sph(b, 0.028, Vector3(0, cy + 0.1, gz - 0.01), trim, Vector3(1.0, 1.25, 1.0), 12)
	# 뒤 긴 의자 (바퀴 집 사이)
	if (c.seats as Array).size() > 1:
		var rz: float = c.seats[1]
		var fyr := floor_y(c, rz + 0.25)
		var ysr := fyr + sh + 0.05
		var bw := (_well_x(c) - 0.05) * 2.0
		Mk.box(b, Vector3(bw, ysr - 0.12 - fyr, 0.36), Vector3(0, (ysr - 0.12 + fyr) / 2.0, rz + 0.24), trim)
		Mk.soft(b, Vector3(bw, 0.14, 0.46), Vector3(0, ysr - 0.07, rz + 0.25), seat, 0.05, Vector3(-5, 0, 0))
		for k in 2:
			Mk.box(b, Vector3(0.004, 0.01, 0.42), Vector3(-bw / 6.0 + k * bw / 3.0, ysr - 0.001, rz + 0.25), dark)
		var rh := minf(0.54, _at(roof, rz - 0.06) - 0.2 - ysr)
		Mk.soft(b, Vector3(bw, rh, 0.13), Vector3(0, ysr + rh / 2.0, rz), seat, 0.05, Vector3(-14, 0, 0))
		for q: float in [-1.0, 1.0]:
			Mk.soft(b, Vector3(0.24, 0.1, 0.09), Vector3(q * 0.36, ysr + rh + 0.03, rz - 0.07), seat, 0.04, Vector3(-10, 0, 0))
		if float(c.belt) < 1.0:
			# 승용: 뒤 창 밑 선반 (스피커 둘)
			Mk.box(b, Vector3(x1 * 2.0, 0.012, rz - 0.08 - za), Vector3(0, yt_r + 0.006, (rz - 0.08 + za) / 2.0), trim)
			for q: float in [-1.0, 1.0]:
				Mk.cyl(b, 0.06, 0.004, Vector3(q * 0.45, yt_r + 0.014, (rz + za) / 2.0), Mk.mat(Color("#121315"), 0.7), Vector3.ZERO, -1.0, 16)
		else:
			# SUV: 짐칸 바닥 (바퀴 집 위), 뒤 벽 덮개
			var cy2 := floor_y(c, rz) + 0.42
			Mk.box(b, Vector3(x1 * 2.0, 0.02, rz - 0.1 - tb.x), Vector3(0, cy2, (rz - 0.1 + tb.x) / 2.0), Mk.mat(Color("#232427"), 0.95))
			Mk.box(b, Vector3(x1 * 2.0, yt_r - cy2, 0.012), Vector3(0, (yt_r + cy2) / 2.0, tb.x + 0.008), dark)
			Mk.box(b, Vector3(x1 * 2.0, 0.008, tb.x - za), Vector3(0, yt_r + 0.006, (tb.x + za) / 2.0), trim)
	else:
		# 트럭 앞머리: 뒤 벽 덮개
		Mk.box(b, Vector3(x1 * 2.0, belt - floor_y(c, tb.x), 0.012), Vector3(0, (belt + floor_y(c, tb.x)) / 2.0, tb.x + 0.008), dark)
		Mk.box(b, Vector3(x1 * 2.0, 0.008, tb.x - za + 0.02), Vector3(0, yt_r + 0.006, (tb.x + za) / 2.0), trim)
	# 문 안쪽: 팔걸이, 당기는 손잡이, 스피커, 창 단추 (앞문 · 뒷문)
	var doors: Array = [[fz - 0.1, zb - 0.5]]
	if (c.seats as Array).size() > 1:
		doors.append([float(c.seats[1]) + 0.3, fz - 0.16])
	for q: float in [-1.0, 1.0]:
		var wx := q * (x1 - 0.02)
		for dr: Array in doors:
			var d0: float = dr[0]
			var d1: float = dr[1]
			var ay := fy + sh + 0.2
			Mk.soft(b, Vector3(0.07, 0.05, d1 - d0), Vector3(wx, ay, (d0 + d1) / 2.0), dark, 0.02)
			Mk.box(b, Vector3(0.012, 0.004, d1 - d0 + 0.02), Vector3(q * (x1 - 0.004), ay + 0.12, (d0 + d1) / 2.0), chrome)
			Mk.box(b, Vector3(0.02, 0.03, 0.1), Vector3(q * (x1 - 0.012), ay + 0.2, d1 - 0.12), chrome)
			Mk.cyl(b, 0.065, 0.008, Vector3(q * (x1 - 0.002), fy + 0.14, d1 - 0.12), Mk.mat(Color("#121315"), 0.7), Vector3(0, 0, 90), -1.0, 18)
			Mk.box(b, Vector3(0.05, 0.008, 0.09), Vector3(wx - q * 0.005, ay + 0.03, d1 - 0.1), trim)
	# 안전띠: 운전석은 어깨에서 허리로, 옆자리는 기둥을 따라 늘어진다
	var pz: float = (c.pillars as Array)[0] if not (c.pillars as Array).is_empty() else za + 0.08
	var at := Vector3(0.37, ys + 0.17, fz + 0.15)
	var belt_m := Mk.mat(Color("#2e3034"), 0.8)
	Mk.tube(b, [Vector3(x1 - 0.03, belt + 0.3, pz), at + Vector3(0.14, 0.27, -0.06), at + Vector3(0.0, 0.12, 0.13), at + Vector3(-0.18, -0.1, 0.12)], 0.01, belt_m)
	Mk.tube(b, [Vector3(-x1 + 0.03, belt + 0.3, pz), Vector3(-x1 + 0.05, ys + 0.05, pz + 0.03)], 0.01, belt_m)
	# 천장 내장재, 햇빛 가리개 둘, 룸미러
	var rz0: float = c.rz[0]
	var rz1: float = c.rz[1]
	var ry := minf(_at(roof, rz0), _at(roof, rz1))
	Mk.box(b, Vector3((_gw(c, ry) - 0.05) * 2.0, 0.012, rz1 - rz0 + 0.1), Vector3(0, ry - 0.045, (rz0 + rz1) / 2.0), head_m)
	for q: float in [-1.0, 1.0]:
		Mk.box(b, Vector3(0.34, 0.016, 0.15), Vector3(q * 0.37, ry - 0.06, rz1 - 0.02), head_m, Vector3(6, 0, 0))
	Mk.cyl(b, 0.008, 0.07, Vector3(0, ry - 0.07, rz1 + 0.06), trim, Vector3.ZERO, -1.0, 8)
	Mk.soft(b, Vector3(0.24, 0.07, 0.03), Vector3(0, ry - 0.12, rz1 + 0.05), trim, 0.012)
	Mk.box(b, Vector3(0.22, 0.055, 0.003), Vector3(0, ry - 0.12, rz1 + 0.034), Mk.mat(Color("#9aa7b1"), 0.05, 0.85))
	driver(b, at, sw, tilt, plate.hash(), ys, fy)


## 운전하는 사람: 몸, 목, 머리와 머리카락, 운전대를 잡은 두 팔
static func driver(b: Node3D, at: Vector3, sw: Vector3, tilt: Basis, seed: int, seat_y := -1.0, floor_y := -1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var coats := ["#2d3a4f", "#5a5f66", "#7a3b32", "#3f5a43", "#d9d4c7", "#22252a", "#8a6a45"]
	var hairs := ["#1c1814", "#2b211a", "#4a3a2c", "#8d8a86", "#1c1814"]
	var coat := Mk.mat(Color(coats[rng.randi() % coats.size()]), 0.85)
	var hair := Mk.mat(Color(hairs[rng.randi() % hairs.size()]), 0.9)
	var skin := Mk.mat(Color("#e0b592"), 0.7)
	Mk.soft(b, Vector3(0.4, 0.5, 0.22), at + Vector3(0, 0.08, 0.0), coat, 0.08, Vector3(-10, 0, 0))
	Mk.cyl(b, 0.045, 0.08, at + Vector3(0, 0.37, 0.02), skin, Vector3.ZERO, -1.0, 12)
	Mk.sph(b, 0.1, at + Vector3(0, 0.48, 0.03), skin, Vector3(0.9, 1.05, 1.0), 16)
	Mk.sph(b, 0.104, at + Vector3(0, 0.51, 0.0), hair, Vector3(0.95, 0.85, 1.0), 16)
	for q: float in [-1.0, 1.0]:
		var sh := at + Vector3(q * 0.19, 0.27, 0.0)
		var hand := sw + tilt * Vector3(-q * 0.15, 0.03, 0)
		var el := Vector3(at.x + q * 0.21, at.y + 0.08, lerpf(sh.z, hand.z, 0.55))
		Mk.tube(b, [sh, el, hand], 0.042, coat)
		Mk.sph(b, 0.035, hand, skin, Vector3.ONE, 10)
	# 1.24.4: 앉은 다리 (의자와 바닥을 알면): 엉덩이, 허벅지, 정강이, 신발
	if seat_y < 0.0:
		return
	var pants := Mk.mat(Color(["#2b2f38", "#3a3d44", "#4a4136", "#23262b"][rng.randi() % 4]), 0.85)
	var shoe := Mk.mat(Color("#1a1b1d"), 0.6)
	Mk.soft(b, Vector3(0.38, 0.15, 0.32), Vector3(at.x, seat_y + 0.07, at.z + 0.08), pants, 0.06)
	for q: float in [-1.0, 1.0]:
		var hip := Vector3(at.x + q * 0.1, seat_y + 0.08, at.z + 0.12)
		var knee := Vector3(at.x + q * 0.11, seat_y + 0.13, at.z + 0.48)
		var ank := Vector3(at.x + q * 0.11, floor_y + 0.09, at.z + 0.6)
		Mk.tube(b, [hip, knee], 0.07, pants)
		Mk.tube(b, [knee, ank], 0.05, pants)
		Mk.soft(b, Vector3(0.1, 0.08, 0.24), ank + Vector3(0, -0.05, 0.07), shoe, 0.03)


## 문틈, 손잡이, 옆 거울
static func _doors(b: Node3D, c: Dictionary, chrome: Material, kind: String, paint: Material) -> void:
	var seam := Mk.mat(Color("#0b0c0e"), 0.8)
	var roof: Array = c.roof
	var zb: float = roof[-1][0]
	var belt: float = c.belt
	var g0: float = c.gw[0]
	if c.get("cab", false):
		# 트럭 문: 앞바퀴 위, 손잡이, 발판, 다리를 뻗은 큰 거울
		for q: float in [-1.0, 1.0]:
			for z: float in [0.98, 2.34]:
				Mk.tube(b, [Vector3(q * (side_x(c, z, 0.8) + 0.001), 0.8, z), Vector3(q * (side_x(c, z, belt - 0.02) + 0.001), belt - 0.02, z)], 0.004, seam)
			Mk.tube(b, [Vector3(q * (side_x(c, 1.0, 0.8) + 0.001), 0.8, 0.98), Vector3(q * (side_x(c, 2.3, 0.8) + 0.001), 0.8, 2.34)], 0.004, seam)
			Mk.soft(b, Vector3(0.026, 0.03, 0.2), Vector3(q * (side_x(c, 1.15, belt - 0.1) + 0.012), belt - 0.1, 1.15), chrome, 0.012)
			Mk.box(b, Vector3(0.14, 0.035, 0.32), Vector3(q * (float(c.hw) - 0.03), 0.5, 1.12), seam)
			var arm := Mk.mat(Color("#2a2d31"), 0.5, 0.4)
			Mk.tube(b, [Vector3(q * (g0 + 0.01), belt + 0.12, 2.3), Vector3(q * (g0 + 0.25), belt + 0.2, 2.36), Vector3(q * (g0 + 0.27), belt + 0.3, 2.37)], 0.014, arm)
			Mk.tube(b, [Vector3(q * (g0 - 0.02), belt + 0.6, 2.2), Vector3(q * (g0 + 0.25), belt + 0.6, 2.36)], 0.014, arm)
			Mk.soft(b, Vector3(0.1, 0.34, 0.07), Vector3(q * (g0 + 0.28), belt + 0.45, 2.37), arm, 0.02)
			Mk.box(b, Vector3(0.08, 0.3, 0.006), Vector3(q * (g0 + 0.28), belt + 0.45, 2.333), Mk.mat(Color("#8fa0ad"), 0.05, 0.8))
		return
	var ax0: float = c.axles[0]
	var r := arch_r(c)
	var cuts: Array = [zb - 0.04, float(c.pillars[0])]
	var back := ax0 + r + 0.02
	for q: float in [-1.0, 1.0]:
		for z: float in cuts:
			var y0 := _yb(c, z) + 0.05
			var y1 := belt - 0.02
			Mk.tube(b, [Vector3(q * (side_x(c, z, y0) + 0.001), y0, z), Vector3(q * (side_x(c, z, y1) + 0.001), y1, z)], 0.004, seam)
		# 뒷문 끝은 바퀴 집을 돌아 내려간다
		var pts: Array = []
		for k in 7:
			var a := PI * 0.5 * k / 6.0
			var z := ax0 + cos(a) * (r + 0.05)
			var y := 0.325 + sin(a) * (r + 0.05)
			if k == 6:
				y = belt - 0.02
				z = ax0 + 0.06
			pts.append(Vector3(q * (side_x(c, z, y) + 0.001), y, z))
		Mk.tube(b, pts, 0.004, seam)
		Mk.tube(b, [Vector3(q * (side_x(c, back, 0.3) + 0.001), _yb(c, back) + 0.03, back), pts[0]], 0.004, seam)
		# 손잡이
		for z: float in [zb - 0.5, float(c.pillars[0]) - 0.42]:
			var y := belt - 0.1
			Mk.soft(b, Vector3(0.026, 0.03, 0.2), Vector3(q * (side_x(c, z, y) + 0.012), y, z), chrome, 0.012)
		# 거울: 차 색 덮개, 검은 다리, 뒤를 보는 거울면
		var mz := zb - 0.14
		var mx := g0 + 0.1
		Mk.box(b, Vector3(0.12, 0.05, 0.08), Vector3(q * (g0 + 0.03), belt + 0.03, mz), seam)
		Mk.soft(b, Vector3(0.2, 0.13, 0.1), Vector3(q * mx, belt + 0.09, mz), paint, 0.035)
		Mk.box(b, Vector3(0.17, 0.1, 0.006), Vector3(q * mx, belt + 0.09, mz - 0.051), Mk.mat(Color("#8fa0ad"), 0.05, 0.8))
		# 앞 펜더의 방향 지시등
		var tz: float = float(c.axles[1]) + r + 0.12
		var ty := belt - 0.14
		Mk.soft(b, Vector3(0.012, 0.03, 0.08), Vector3(q * (side_x(c, tz, ty) + 0.004), ty, tz), Mk.glow(Color("#ff9a2a"), 0.6), 0.008)


## 번호판: 흰 판(영업용은 노란 판)에 글자, 검은 테
static func plate_at(root: Node3D, b: Node3D, at: Vector3, front: bool, txt: String, yellow: bool) -> void:
	var s := 1.0 if front else -1.0
	Mk.box(b, Vector3(0.52, 0.11, 0.012), at, Mk.mat(Color("#f0c23a") if yellow else Color("#f4f5f3"), 0.5))
	Mk.box(b, Vector3(0.54, 0.13, 0.008), at - Vector3(0, 0, s * 0.006), Mk.mat(Color("#15171a"), 0.7))
	var t := Mk.label(root, txt, at + Vector3(0, 0, s * 0.0075), 64, Color("#16181b"), Mk.font_b, 0.0011)
	t.rotation_degrees.y = 0.0 if front else 180.0
	t.shaded = true


## 앞뒤: 전조등, 주간등, 그릴, 안개등, 번호판, 미등, 후진등, 머플러
static func _lamps(st: Street, root: Node3D, b: Node3D, c: Dictionary, blk: Material, chrome: Material, plate: String, kind: String) -> void:
	var z1 := _z1(c)
	var z0 := _z0(c)
	var hw: float = c.hw
	var head := st.night_glow(Color("#fff6e2"), 5.0)
	var tail := Mk.glow(Color("#ff2a1e"), 1.6)
	var drl := Mk.glow(Color("#f4f8ff"), 2.4)
	var amber := Mk.glow(Color("#ff9a2a"), 0.8)
	var lens := Mk.glass(Color(0.85, 0.9, 0.95, 0.25))
	if c.get("cab", false):
		# 트럭 앞: 회색 쇠 범퍼, 범퍼 위 네모난 전조등과 방향 지시등, 검은 그릴
		var steel := Mk.mat(Color("#5a5e63"), 0.45, 0.5)
		Mk.soft(b, Vector3(hw * 2.0 - 0.02, 0.18, 0.12), Vector3(0, 0.6, z1 - 0.02), steel, 0.03)
		for q: float in [-1.0, 1.0]:
			Mk.soft(b, Vector3(0.32, 0.17, 0.06), Vector3(q * (hw - 0.25), 0.86, z1 - 0.01), blk, 0.025)
			Mk.box(b, Vector3(0.2, 0.11, 0.012), Vector3(q * (hw - 0.28), 0.865, z1 + 0.022), head)
			Mk.box(b, Vector3(0.07, 0.11, 0.012), Vector3(q * (hw - 0.115), 0.865, z1 + 0.022), amber)
			Mk.soft(b, Vector3(0.3, 0.15, 0.03), Vector3(q * (hw - 0.25), 0.865, z1 + 0.02), lens, 0.02)
		Mk.soft(b, Vector3(0.86, 0.26, 0.04), Vector3(0, 1.08, z1 - 0.004), blk, 0.02)
		for k in 4:
			Mk.box(b, Vector3(0.8, 0.012, 0.012), Vector3(0, 0.99 + k * 0.06, z1 + 0.018), chrome)
		plate_at(root, b, Vector3(0, 0.6, z1 + 0.047), true, plate, true)
		return
	var fy := _at(c.top, z1 - 0.1) - 0.065
	var ry := _at(c.top, z0 + 0.07) - 0.05
	var bot_f := _at(c.bot, z1)
	var bot_r := _at(c.bot, z0)
	for q: float in [-1.0, 1.0]:
		var hx := q * (hw - 0.3)
		# 전조등: 검은 집 안에 반사판과 등, 위에 맑은 덮개, 아래로 주간등 띠
		Mk.soft(b, Vector3(0.44, 0.11, 0.18), Vector3(hx, fy, z1 - 0.13), blk, 0.035, Vector3(0, q * 9.0, 0))
		Mk.soft(b, Vector3(0.38, 0.085, 0.05), Vector3(hx, fy + 0.006, z1 - 0.05), chrome, 0.025, Vector3(0, q * 9.0, 0))
		for k in 2:
			Mk.cyl(b, 0.032, 0.02, Vector3(hx + q * (-0.08 + k * 0.15), fy + 0.008, z1 - 0.03 - k * 0.022), head, Vector3(90, 0, 0), -1.0, 16)
		Mk.box(b, Vector3(0.34, 0.012, 0.02), Vector3(hx, fy - 0.042, z1 - 0.045), drl, Vector3(0, q * 9.0, 0))
		Mk.soft(b, Vector3(0.43, 0.1, 0.04), Vector3(hx, fy + 0.004, z1 - 0.035), lens, 0.03, Vector3(0, q * 9.0, 0))
		# 안개등
		Mk.cyl(b, 0.035, 0.02, Vector3(q * (hw - 0.22), bot_f + 0.07, z1 - 0.03), Mk.mat(Color("#dfe4e8"), 0.1, 0.5), Vector3(90, 0, 0), -1.0, 14)
		# 미등: 차 옆까지 감싸는 빨간 등, 안쪽에 후진등
		Mk.soft(b, Vector3(0.44, 0.1, 0.14), Vector3(q * (hw - 0.27), ry, z0 + 0.12), blk, 0.035, Vector3(0, -q * 9.0, 0))
		Mk.soft(b, Vector3(0.42, 0.08, 0.04), Vector3(q * (hw - 0.27), ry + 0.004, z0 + 0.06), tail, 0.03, Vector3(0, -q * 9.0, 0))
		Mk.box(b, Vector3(0.1, 0.05, 0.02), Vector3(q * (hw - 0.52), ry, z0 + 0.055), Mk.mat(Color("#e9ecef"), 0.15))
	# 그릴: 검은 망에 가로 살, 아래 공기 구멍
	Mk.soft(b, Vector3(0.66, 0.14, 0.06), Vector3(0, fy - 0.05, z1 - 0.03), blk, 0.03)
	for k in 3:
		Mk.box(b, Vector3(0.6, 0.01, 0.012), Vector3(0, fy - 0.09 + k * 0.04, z1), chrome)
	Mk.soft(b, Vector3(0.9, 0.06, 0.03), Vector3(0, bot_f + 0.03, z1 - 0.01), blk, 0.02)
	# 번호판 (앞뒤)
	var yellow := kind == "taxi"
	plate_at(root, b, Vector3(0, bot_f + 0.13, z1 + 0.004), true, plate, yellow)
	plate_at(root, b, Vector3(0, bot_r + 0.11, z0 - 0.004), false, plate, yellow)
	# 뒤 아래의 검은 범퍼 띠와 머플러
	Mk.soft(b, Vector3(1.2, 0.07, 0.05), Vector3(0, bot_r - 0.02, z0 + 0.03), blk, 0.025)
	Mk.cyl(b, 0.032, 0.1, Vector3(0.5, bot_r - 0.08, z0 + 0.06), Mk.mat(Color("#5d6166"), 0.4, 0.7), Vector3(90, 0, 0), -1.0, 12)
