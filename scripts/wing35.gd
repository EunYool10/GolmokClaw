extends Node3D
## 1.26.0: 3.5층 회의 구역을 새로 지었다. 천장을 5.4 m로 올리고 (방 높이 3.1 m) 북쪽은 z -8, 남쪽은 z 9, 동쪽은 x 52까지 넓혔다.
## 북쪽: 제1회의실 · 제2회의실 · 세미나실 · 회의실 3 · 회의실 4 · 회의실 8 · 창고. 남쪽: 프로젝트실 · 탕비실 · 대회의실 · 회의실 5 · 6 · 7.
## 문은 모두 열고 닫는다 (Floors.doors, "bdoor:w35_…"). 방마다 불 스위치, 켜면 화면이 바뀌는 TV, 제1회의실 · 세미나실은
## 프로젝터와 내리고 올리는 스크린, CCTV 한 대씩 (ControlRoom.CAMS 끝). 탕비실의 커피 머신 · 전자레인지 · 개수대 · 냉장고 · 장,
## 창고의 밀어 옮기는 사다리와 서랍도 쓴다. 쓰는 곳의 이름은 "fx:w35:<할 일>:<대상>" (Floors.fx → fx_prompt · fx_use).
## 좌표는 모두 상황실 기준 (ControlRoom.O3). 이 노드도 O3에 놓는다. 방마다 따로 합친다 (휴대폰은 한 덩어리에 불빛 8개까지).

const Lux := preload("res://scripts/lux.gd")
const LOFT := 2.3
const TOP := 5.4
const X0 := 13.1
const X1 := 52.0
const ZN := -8.0
const ZS := 9.0
const CN := 0.7
const CS := 2.4
const DH := 2.25
## 1.26.2: 층 안내도 자리 (복도 남쪽 벽)
const GUIDE_X := 14.4
const WH := TOP - LOFT + 0.02
## 방: [열쇠, 이름, x0, x1, 쪽 (북 -1 · 남 1), 문들 [[문 왼쪽 x, 폭, 종류, 경첩 (서 -1 · 동 1)]], 바닥, 벽 색, 천장]
const ROOMS := [
	["m1", "제1회의실", 13.1, 20.4, -1, [[14.0, 0.95, "wood", -1]], "herring", "#e4dccf", "cove"],
	["m2", "제2회의실", 20.5, 25.4, -1, [[21.0, 0.95, "glass", -1]], "carpet_b", "#e7e8e6", "tile"],
	["sem", "세미나실", 25.5, 34.4, -1, [[26.0, 1.0, "wood", -1], [33.2, 1.0, "wood", 1]], "carpet_c", "#e9e5dd", "tile"],
	["m3", "회의실 3", 34.5, 38.5, -1, [[37.35, 0.95, "wood", 1]], "carpet_g", "#eceae4", "tile"],
	["m4", "회의실 4", 38.6, 42.6, -1, [[38.8, 0.95, "glass", -1]], "oak", "#eef0ee", "tile"],
	["m8", "회의실 8", 42.7, 46.7, -1, [[45.55, 0.95, "wood", 1]], "carpet_s", "#e6e9e4", "tile"],
	["st", "창고", 46.8, 52.0, -1, [[47.0, 1.1, "steel", -1]], "stone", "#ddd5c8", "cove"],
	["prj", "프로젝트실", 13.1, 22.0, 1, [[20.85, 0.95, "wood", 1]], "oak", "#eceeef", "tile"],
	["pan", "탕비실", 22.1, 26.0, 1, [[22.3, 0.95, "wood", -1]], "terrazzo", "#efebe4", "plain"],
	["big", "대회의실", 26.1, 35.4, 1, [[26.3, 1.0, "wood", -1], [34.2, 1.0, "wood", 1]], "herring", "#e2d9cb", "cove"],
	["m5", "회의실 5", 35.5, 39.5, 1, [[35.7, 0.95, "wood", -1]], "oak_w", "#e8e0d3", "plain"],
	["m6", "회의실 6", 39.6, 43.1, 1, [[42.0, 0.95, "wood", 1]], "carpet_t", "#ebe5dc", "tile"],
	["m7", "회의실 7", 43.2, 52.0, 1, [[43.4, 0.95, "glass", -1]], "carpet_n", "#e5e7e9", "tile"],
]
## 회의실마다 CCTV (ControlRoom.CAMS 끝에 같은 이름으로 있다)
const CAM_ROOMS := ["m1", "m2", "sem", "m3", "m4", "m8", "big", "m5", "m6", "m7"]

var an: Annex
var cr: ControlRoom
var fl: Floors
## 열쇠 → 방 {key, name, x0, x1, z0, z1, side, n (합칠 노드), lamp (불빛 재질), lights, on, busy, sign, sign_m}
var R := {}
## 화면: 이름 → {room, pages, i (0 꺼짐), flat, live, still, led, pj}
var disp := {}
## 그림 화면 재질 (한 번 그려 둔다)
var slides := {}
## 3층 전기가 들어와 있고 상황실 스위치가 켜져 있는지
var mains := true
var live: Node3D
var cor: Array = []
var _black: StandardMaterial3D
var _t := 0.0
var _rng := RandomNumberGenerator.new()


static func P(v: Vector3) -> Vector3:
	return ControlRoom.P(v)


func build() -> void:
	cr = an.cr
	fl = an.fl
	position = ControlRoom.O3
	_rng.seed = 26035
	fl.fx["w35"] = self
	live = Node3D.new()
	add_child(live)
	_black = StandardMaterial3D.new()
	_black.albedo_color = Color("#06070a")
	_black.roughness = 0.08
	_black.metallic = 0.4
	for r: Array in ROOMS:
		_room_rec(r)
	_slides()
	for k: String in R:
		_shell(R[k])
	_corridor()
	_m1()
	_m2()
	_sem()
	_m3()
	_m4()
	_m8()
	_store()
	_prj()
	_pantry()
	_big()
	_m5()
	_m6()
	_m7()
	for k: String in R:
		var d: Dictionary = R[k]
		_switch(d)
		Mk.merge(d.n)
	for c: Node3D in cor:
		Mk.merge(c)
	for id: String in disp:
		_show(id)


# --- 방 틀 -------------------------------------------------------------------------------------------------

func _room_rec(r: Array) -> void:
	var side := int(r[4])
	var d := {"key": str(r[0]), "name": str(r[1]), "x0": float(r[2]), "x1": float(r[3]), "side": side,
		"z0": ZN if side < 0 else CS + 0.05, "z1": CN - 0.05 if side < 0 else ZS, "doors": r[5], "floor": str(r[6]),
		"wall": Color(str(r[7])), "ceil": str(r[8]), "lights": [], "on": true, "busy": false}
	var n := Node3D.new()
	add_child(n)
	d.n = n
	d.lamp = Mk.glow(Color("#fff3df"), 2.4).duplicate() as StandardMaterial3D
	R[d.key] = d


func _floor_mat(kind: String) -> Material:
	match kind:
		"herring":
			return Floors._surf("floor_herring", 0.9, 0.42, "floor_herring_n", 0.6, "floor_herring_r", Color("#cdb294"), 0.35)
		"oak":
			return Floors._surf("floor_wood", 0.625, 0.75, "floor_wood_n", 0.6, "floor_wood_r", Color("#e2c9a6"), 0.15)
		"oak_w":
			return Floors._surf("floor_wood", 0.625, 0.7, "floor_wood_n", 0.6, "floor_wood_r", Color("#b58f68"), 0.2)
		"terrazzo":
			return Floors._surf("floor_terrazzo", 1.0 / 1.2, 0.3, "floor_terrazzo_n", 0.3, "floor_terrazzo_r", Color("#f2efe9"), 0.45)
		"stone":
			return Floors._surf("marble", 0.6, 0.22, "", 1.0, "", Color("#6f6a63"), 0.35)
		"carpet_b":
			return _carpet(Color("#4f5a67"), Color("#4a5562"))
		"carpet_c":
			return _carpet(Color("#45484d"), Color("#404348"))
		"carpet_g":
			return _carpet(Color("#5d6a5c"), Color("#586557"))
		"carpet_s":
			return _carpet(Color("#56645a"), Color("#515f55"))
		"carpet_t":
			return _carpet(Color("#86624f"), Color("#7f5c4a"))
		"carpet_n":
			return _carpet(Color("#323b4d"), Color("#2e3748"))
	return Mk.mat(Color("#9a9c9a"), 0.8)


var _carpets := {}


## 카펫 타일 (50 cm 칸, 보풀 결)
func _carpet(a: Color, b: Color) -> StandardMaterial3D:
	var key := a.to_html()
	if _carpets.has(key):
		return _carpets[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = Mk.tiles(a, b, a.darkened(0.12), 128)
	m.roughness = 1.0
	m.normal_enabled = true
	m.normal_texture = Mk.fuzz()
	m.normal_scale = 0.45
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE
	_carpets[key] = m
	return m


var _ceil_tile: Material
var _plaster_ceil: Material


## 바닥판 · 바닥 · 천장판 · 천장, 바깥 벽 · 방 사이 벽 · 복도 쪽 벽 (문 자리를 비운다) · 문 위 벽, 걸레받이, 문
func _shell(d: Dictionary) -> void:
	var n: Node3D = d.n
	var x0: float = d.x0
	var x1: float = d.x1
	var z0: float = d.z0
	var z1: float = d.z1
	var side: int = d.side
	var xa := x0 if x0 <= X0 + 0.01 else x0 - 0.05
	var xb := X1 + 0.1 if x1 >= X1 - 0.01 else x1 + 0.05
	var za := ZN - 0.1 if side < 0 else CS
	var zb := CN if side < 0 else ZS + 0.1
	var slab := Mk.mat(Color("#e6e4de"), 0.8)
	var dark := Mk.mat(Color("#1b1e24"), 0.9)
	Mk.box(n, Vector3(xb - xa, 0.1, zb - za), Vector3((xa + xb) / 2.0, LOFT - 0.056, (za + zb) / 2.0), slab)
	Mk.box(n, Vector3(x1 - x0, 0.006, z1 - z0), Vector3((x0 + x1) / 2.0, LOFT - 0.003, (z0 + z1) / 2.0), _floor_mat(d.floor))
	Mk.box(n, Vector3(xb - xa, 0.06, zb - za), Vector3((xa + xb) / 2.0, TOP + 0.16, (za + zb) / 2.0), dark)
	if _ceil_tile == null:
		_ceil_tile = Mk.tex_mat(Mk.tiles(Color("#efeee9"), Color("#ebeae4"), Color("#c9cac6")), 0.85, Vector3(1, 1, 1))
		(_ceil_tile as StandardMaterial3D).uv1_triplanar = true
		(_ceil_tile as StandardMaterial3D).uv1_scale = Vector3(1.0 / 1.2, 1.0 / 1.2, 1.0 / 1.2)
		_plaster_ceil = Lux.plaster(Color("#f1eee8"))
	Mk.box(n, Vector3(x1 - x0, 0.02, z1 - z0), Vector3((x0 + x1) / 2.0, TOP, (z0 + z1) / 2.0), _ceil_tile if str(d.ceil) == "tile" else _plaster_ceil)
	var wm := Lux.plaster(d.wall)
	var yc := LOFT + WH / 2.0
	var walls: Array = []
	# 바깥 벽 (북 · 남), 서쪽 끝 벽 (상황실 홀 벽 앞뒤), 동쪽 끝 벽
	walls.append([xa, xb, ZN - 0.1, ZN] if side < 0 else [xa, xb, ZS, ZS + 0.1])
	if x0 <= X0 + 0.01:
		walls.append([13.0, 13.1, ZN - 0.1, -3.6] if side < 0 else [13.0, 13.1, 3.6, ZS + 0.1])
	if x1 >= X1 - 0.01:
		walls.append([X1, X1 + 0.1, ZN, CN + 0.05] if side < 0 else [X1, X1 + 0.1, CS - 0.05, ZS])
	else:
		walls.append([x1, x1 + 0.1, ZN, CN - 0.05] if side < 0 else [x1, x1 + 0.1, CS + 0.05, ZS])
	# 복도 쪽 벽 (제2회의실은 유리 벽이라 따로)
	var zc := CN if side < 0 else CS
	var fa := x0 if x0 <= X0 + 0.01 else x0 - 0.05
	var fb := x1 if x1 >= X1 - 0.01 else x1 + 0.05
	if str(d.key) != "m2":
		var cuts: Array = []
		for dr: Array in d.doors:
			cuts.append([float(dr[0]), float(dr[0]) + float(dr[1])])
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
		var xs := fa
		for c: Array in cuts:
			walls.append([xs, float(c[0]), zc - 0.05, zc + 0.05])
			xs = float(c[1])
		walls.append([xs, fb, zc - 0.05, zc + 0.05])
	for g: Array in walls:
		var sz := Vector3(float(g[1]) - float(g[0]), WH, float(g[3]) - float(g[2]))
		if sz.x < 0.005 or sz.z < 0.005:
			continue
		var at := Vector3((float(g[0]) + float(g[1])) / 2.0, yc, (float(g[2]) + float(g[3])) / 2.0)
		Mk.box(n, sz, at, wm)
		fl._block(sz, P(at))
	# 걸레받이 (방 안 네 벽, 문틀 앞에서 멈춘다). 판벽 방은 판벽이 대신한다
	var wain := str(d.key) in ["m1", "big", "st"]
	var base := Mk.mat(Color("#34373c"), 0.55)
	var inner := z1 if side < 0 else z0  # 복도 쪽 벽의 방 쪽 면
	var outer := z0 if side < 0 else z1
	var into := float(side)  # 복도 쪽 벽에서 방 안쪽 (z)
	var runs: Array = []  # [a, b, 방 쪽 방향]
	runs.append([Vector3(x0, LOFT, outer), Vector3(x1, LOFT, outer), Vector3(0, 0, -float(side))])
	runs.append([Vector3(x0, LOFT, z0), Vector3(x0, LOFT, z1), Vector3(1, 0, 0)])
	runs.append([Vector3(x1, LOFT, z0), Vector3(x1, LOFT, z1), Vector3(-1, 0, 0)])
	if str(d.key) != "m2":
		var xs2 := x0
		var cuts2: Array = []
		for dr: Array in d.doors:
			cuts2.append([float(dr[0]) - 0.07, float(dr[0]) + float(dr[1]) + 0.07])
		cuts2.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
		for c: Array in cuts2:
			runs.append([Vector3(xs2, LOFT, inner), Vector3(float(c[0]), LOFT, inner), Vector3(0, 0, into)])
			xs2 = float(c[1])
		runs.append([Vector3(xs2, LOFT, inner), Vector3(x1, LOFT, inner), Vector3(0, 0, into)])
	for rn: Array in runs:
		var a: Vector3 = rn[0]
		var b: Vector3 = rn[1]
		var nn: Vector3 = rn[2]
		if a.distance_to(b) < 0.05:
			continue
		# 바깥 벽을 따라가는 줄은 양 끝 벽 두께만큼 안쪽 (옆 벽 걸레받이와 겹치지 않게)
		if absf(nn.x) > 0.5:
			a.z += 0.02
			b.z -= 0.02
		if wain:
			Lux.wainscot(n, a, b, nn, 0.95, absf(nn.x) < 0.5 or b.distance_to(a) > 2.0)
		else:
			var q := Lux.frame_on(n, a, b, nn)
			Mk.box(q, Vector3(a.distance_to(b), 0.1, 0.016), Vector3(a.distance_to(b) / 2.0, 0.05, 0.008), base)
	# 천장
	match str(d.ceil):
		"cove":
			var strip := d.lamp as StandardMaterial3D
			var wash := Lux.wash_mat(Mk.glow(Color("#ffe6c4"), 0.6).duplicate() as StandardMaterial3D)
			d.wash = wash
			Lux.cove(n, live, x0, x1, z0, z1, TOP - 0.01, 0.55, strip, wash, 0.14)
	# 문
	for i in (d.doors as Array).size():
		_door(d, i)


## 방 바닥 높이의 점
func _v(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x, LOFT + y, z)


# --- 문 -------------------------------------------------------------------------------------------------

func _door(d: Dictionary, i: int) -> void:
	var dr: Array = d.doors[i]
	var n: Node3D = d.n
	var side: int = d.side
	var dx := float(dr[0])
	var w := float(dr[1])
	var kind := str(dr[2])
	var hinge := float(dr[3])
	var zc := CN if side < 0 else CS
	var c := Vector3(dx + w / 2.0, LOFT, zc)
	var o := Vector3(0, 0, float(side))
	var wm := Lux.plaster(d.wall)
	# 문 위 벽 (제2회의실은 유리 띠), 문턱
	var lh := WH - DH
	if str(d.key) == "m2":
		Mk.box(n, Vector3(w, lh - 0.05, 0.012), Vector3(c.x, LOFT + DH + (lh - 0.05) / 2.0, zc), Mk.glass(Color(0.78, 0.86, 0.9, 0.16)))
		Mk.box(n, Vector3(w, 0.05, 0.1), Vector3(c.x, TOP - 0.005, zc), Mk.mat(Color("#2b2e33"), 0.45, 0.4))
	else:
		Mk.box(n, Vector3(w, lh, 0.1), Vector3(c.x, LOFT + DH + lh / 2.0, zc), wm)
	Mk.box(n, Vector3(w - 0.07, 0.01, 0.12), Vector3(c.x, LOFT - 0.001, zc), Lux.marble_dark())
	fl._block(Vector3(w, lh, 0.1), P(Vector3(c.x, LOFT + DH + lh / 2.0, zc)))
	# 문틀: 구멍 안을 덮는 틀과 양면 문선
	var fm: Material = Lux.walnut_dark() if kind == "wood" else Mk.mat(Color("#2b2e33"), 0.45, 0.4)
	for sd: float in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.035, DH, 0.12), Vector3(c.x + sd * (w / 2.0 - 0.0175), LOFT + DH / 2.0, zc), fm)
	Mk.box(n, Vector3(w, 0.035, 0.12), Vector3(c.x, LOFT + DH - 0.0175, zc), fm)
	for fs: float in [-1.0, 1.0]:
		var fz := zc + fs * 0.068
		for sd: float in [-1.0, 1.0]:
			Mk.box(n, Vector3(0.07, DH + 0.07, 0.016), Vector3(c.x + sd * (w / 2.0 + 0.035), LOFT + (DH + 0.07) / 2.0, fz), fm)
		Mk.box(n, Vector3(w + 0.14, 0.07, 0.016), Vector3(c.x, LOFT + DH + 0.035, fz), fm)
	var lt := 0.045 if kind != "glass" else 0.012
	# 문이 닿는 턱 (문짝 바로 복도 쪽). 문짝은 방 쪽 면에서 1.2 cm 들어가 있다
	var sm := Mk.mat(Color("#1d1f22"), 0.5)
	var stz := zc + o.z * (0.05 - (0.012 + lt + 0.0125))
	for sd: float in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.014, DH - 0.036, 0.025), Vector3(c.x + sd * (w / 2.0 - 0.0425), LOFT + (DH - 0.036) / 2.0, stz), sm)
	Mk.box(n, Vector3(w - 0.084, 0.014, 0.025), Vector3(c.x, LOFT + DH - 0.0425, stz), sm)
	# 문짝: 경첩 노드 (backstage._hinge와 같은 셈)
	var t := Vector3(1, 0, 0)
	var at := c + t * (hinge * (w / 2.0 - 0.037)) + o * 0.05 + Vector3(0, 0.008, 0)
	var tl := -t * hinge
	var ry := rad_to_deg(atan2(-tl.z, tl.x))
	var swing := 90.0 if Vector3(tl.z, 0, -tl.x).dot(o) > 0.0 else -90.0
	var zl := Vector3(sin(deg_to_rad(ry)), 0, cos(deg_to_rad(ry)))
	var so := 1.0 if zl.dot(o) > 0.0 else -1.0
	var pv := Node3D.new()
	pv.position = at
	pv.rotation_degrees.y = ry
	live.add_child(pv)
	var zo := -so * (lt / 2.0 + 0.012)
	var h := DH - 0.049
	var lw := w - 0.074
	_leaf(pv, kind, lw, h, zo, so, lt)
	Mk.merge(pv)
	var id := "bdoor:w35_%s%d" % [d.key, i]
	var shut := Mk.solid(pv, Vector3(lw, h, 0.1), Vector3(lw / 2.0, h / 2.0, zo))
	shut.collision_layer = 0
	shut.set_meta("use", "shut:" + id)
	var blk := fl._block(Vector3(w, DH, 0.06), P(Vector3(c.x, LOFT + DH / 2.0, zc)))
	fl.doors[id] = {"pivot": pv, "rot": ry, "swing": swing, "open": false, "block": blk, "shut": shut, "w": lw}
	fl._usable(id, Vector3(w - 0.08, DH - 0.2, 0.16), P(Vector3(c.x, LOFT + DH / 2.0, zc)))


## 문짝 (경첩 노드 안: x 0 → lw, 높이 h, 두께 lt, z zo). so: 노드 +z가 방 쪽이면 1
func _leaf(pv: Node3D, kind: String, lw: float, h: float, zo: float, so: float, lt: float) -> void:
	var ss := Mk.mat(Color("#c9ccce"), 0.22, 0.85)
	var alu := Mk.mat(Color("#b7bcc0"), 0.3, 0.75)
	var dark := Mk.mat(Color("#202226"), 0.45, 0.3)
	var cx := lw / 2.0
	match kind:
		"glass":
			var gl := Mk.glass(Color(0.78, 0.86, 0.9, 0.18))
			Mk.box(pv, Vector3(lw - 0.01, h - 0.16, lt), Vector3(cx, 0.1 + (h - 0.16) / 2.0, zo), gl)
			Mk.box(pv, Vector3(lw, 0.1, 0.04), Vector3(cx, 0.05, zo), alu)
			Mk.box(pv, Vector3(lw, 0.06, 0.04), Vector3(cx, h - 0.03, zo), alu)
			Mk.box(pv, Vector3(lw - 0.03, 0.2, lt + 0.002), Vector3(cx, 1.4, zo), Mk.glass(Color(0.96, 0.97, 0.98, 0.62)))
			for sd: float in [-1.0, 1.0]:
				var fz := zo + sd * (lt / 2.0)
				for hy: float in [0.62, 1.42]:
					Mk.cyl(pv, 0.008, 0.05, Vector3(lw - 0.1, hy, fz + sd * 0.025), ss, Vector3(90, 0, 0), -1.0, 10)
				Mk.cyl(pv, 0.015, 1.0, Vector3(lw - 0.1, 1.02, fz + sd * 0.05), ss, Vector3.ZERO, -1.0, 14)
		_:
			var leaf: Material = Lux.walnut() if kind == "wood" else Mk.mat(Color("#8f969c"), 0.45, 0.45)
			Mk.box(pv, Vector3(lw, h, lt), Vector3(cx, h / 2.0, zo), leaf)
			if kind == "wood":
				Mk.box(pv, Vector3(0.012, h, lt + 0.002), Vector3(lw - 0.006, h / 2.0, zo), Lux.walnut_dark())
				# 손잡이 쪽 세로 유리 (양면)
				Mk.box(pv, Vector3(0.11, 1.25, lt + 0.004), Vector3(lw - 0.2, 1.2, zo), Mk.glass(Color(0.2, 0.24, 0.27, 0.55)))
				for sd: float in [-1.0, 1.0]:
					var gz := zo + sd * (lt / 2.0 + 0.003)
					for e: float in [-1.0, 1.0]:
						Mk.box(pv, Vector3(0.012, 1.27, 0.004), Vector3(lw - 0.2 + e * 0.061, 1.2, gz), ss)
						Mk.box(pv, Vector3(0.134, 0.012, 0.004), Vector3(lw - 0.2, 1.2 + e * 0.631, gz), ss)
			else:
				# 철문: 아래 바람 살 (양면)
				for sd: float in [-1.0, 1.0]:
					var gz := zo + sd * (lt / 2.0 + 0.002)
					Mk.box(pv, Vector3(0.5, 0.26, 0.004), Vector3(cx, 0.28, gz), dark)
					for k in 6:
						Mk.box(pv, Vector3(0.48, 0.012, 0.012), Vector3(cx, 0.17 + k * 0.042, gz + sd * 0.004), Mk.mat(Color("#7d848a"), 0.45, 0.45), Vector3(sd * 30.0, 0, 0))
			for sd: float in [-1.0, 1.0]:
				var fz := zo + sd * (lt / 2.0)
				# 레버 손잡이: 둥근 받침, 목, 경첩 쪽을 향한 막대, 열쇠 구멍
				var hx := lw - 0.07
				Mk.cyl(pv, 0.026, 0.01, Vector3(hx, 1.0, fz + sd * 0.005), ss, Vector3(90, 0, 0), -1.0, 18)
				Mk.cyl(pv, 0.009, 0.055, Vector3(hx, 1.0, fz + sd * 0.0375), ss, Vector3(90, 0, 0), -1.0, 10)
				Mk.box(pv, Vector3(0.13, 0.017, 0.022), Vector3(hx - 0.06, 1.0, fz + sd * 0.066), ss)
				Mk.cyl(pv, 0.016, 0.008, Vector3(hx, 0.9, fz + sd * 0.004), ss, Vector3(90, 0, 0), -1.0, 14)
				Mk.box(pv, Vector3(0.003, 0.012, 0.002), Vector3(hx, 0.9, fz + sd * 0.009), Mk.mat(Color("#0c0d0f"), 0.6))
				# 발판
				Mk.box(pv, Vector3(lw - 0.04, 0.2, 0.002), Vector3(cx, 0.11, fz + sd * 0.001), ss)
			# 경첩 셋
			for k in 3:
				var hy := 0.25 + (h - 0.5) * k / 2.0
				Mk.cyl(pv, 0.009, 0.1, Vector3(0.0, hy, zo + so * (lt / 2.0 + 0.005)), ss, Vector3.ZERO, -1.0, 10)
	# 도어 클로저 (방 쪽 위)
	var cz := zo + so * (lt / 2.0 + 0.03)
	Mk.box(pv, Vector3(0.27, 0.055, 0.05), Vector3(0.22, h - 0.07, cz), alu if kind != "steel" else dark)
	Mk.box(pv, Vector3(0.24, 0.014, 0.018), Vector3(0.42, h - 0.03, cz + so * 0.012), alu if kind != "steel" else dark)


# --- 부품: 의자 -------------------------------------------------------------------------------------------

## 앉을 수 있는 의자 (yaw: 앉은 사람이 보는 쪽, stand: 일어나 서는 곳). 모양: exec 가죽 회의 의자 · mesh 그물 등받이 의자 ·
## sled 썰매 다리 의자 · stool 높은 의자. 의자 안에서 앞은 -z, 등받이는 +z
func _chair(n: Node3D, at: Vector3, yaw: float, stand: Vector3, style := "mesh") -> void:
	var c := Node3D.new()
	c.position = at
	c.rotation.y = yaw
	n.add_child(c)
	match style:
		"exec":
			_ch_exec(c)
		"sled":
			_ch_sled(c)
		"stool":
			_ch_stool(c)
		_:
			_ch_mesh(c)
	var sy := 0.78 if style == "stool" else 0.51
	fl._block(Vector3(0.5, 1.0 if style != "stool" else 1.1, 0.5), P(at + Vector3(0, 0.5, 0)), rad_to_deg(yaw))
	Floors.SEATS.append([P(at + Vector3(0, sy, 0)), yaw, P(stand)])


## 다섯 갈래 받침 (바퀴 달린): 다리 · 바퀴 · 가스 실린더 · 덮개
func _star(c: Node3D, legm: Material, r := 0.31, top := 0.38) -> void:
	var wheel := Mk.mat(Color("#141518"), 0.5)
	for k in 5:
		var a := TAU * k / 5.0
		var d := Vector3(sin(a), 0, cos(a))
		var leg := Mk.box(c, Vector3(0.045, 0.028, r - 0.04), d * (r / 2.0) + Vector3(0, 0.085, 0), legm)
		leg.rotation.y = a
		Mk.box(c, Vector3(0.03, 0.03, 0.03), d * (r - 0.02) + Vector3(0, 0.068, 0), legm)
		Mk.cyl(c, 0.026, 0.022, d * (r - 0.02) + Vector3(0, 0.03, 0), wheel, Vector3(0, 0, 90), -1.0, 12)
	Mk.cyl(c, 0.04, 0.05, Vector3(0, 0.1, 0), legm, Vector3.ZERO, -1.0, 16)
	Mk.cyl(c, 0.032, 0.14, Vector3(0, 0.18, 0), Mk.mat(Color("#16171a"), 0.5), Vector3.ZERO, 0.028, 14)
	Mk.cyl(c, 0.02, top - 0.24, Vector3(0, 0.24 + (top - 0.24) / 2.0, 0), Mk.chrome(), Vector3.ZERO, -1.0, 12)


func _ch_exec(c: Node3D) -> void:
	var alu := Mk.mat(Color("#c4c8cc"), 0.18, 0.9)
	var lea := Mk.mat(Color("#2a2420"), 0.42)
	var seam := Mk.mat(Color("#1a1512"), 0.5)
	_star(c, alu, 0.33, 0.39)
	Mk.box(c, Vector3(0.28, 0.035, 0.3), Vector3(0, 0.405, 0.0), Mk.mat(Color("#1b1c1f"), 0.5, 0.3))
	Mk.soft(c, Vector3(0.52, 0.09, 0.5), Vector3(0, 0.47, -0.01), lea, 0.04, Vector3.ZERO, 0.015)
	Mk.box(c, Vector3(0.44, 0.003, 0.004), Vector3(0, 0.517, -0.12), seam)
	# 높은 등받이 (조금 기운): 겉 껍데기, 가죽 쿠션 세 칸, 목 받침
	var bk := Node3D.new()
	bk.position = Vector3(0, 0.56, 0.26)
	bk.rotation_degrees.x = 10.0
	c.add_child(bk)
	Mk.soft(bk, Vector3(0.5, 0.78, 0.06), Vector3(0, 0.39, 0.03), Mk.mat(Color("#1d1e21"), 0.4, 0.2), 0.03)
	for k in 3:
		Mk.soft(bk, Vector3(0.44, 0.23, 0.06), Vector3(0, 0.15 + k * 0.245, -0.015), lea, 0.03, Vector3.ZERO, 0.012)
	Mk.box(c, Vector3(0.05, 0.22, 0.05), Vector3(0, 0.5, 0.24), alu, Vector3(10, 0, 0))
	# 팔걸이: 알루미늄 고리, 위에 가죽
	for sx: float in [-1.0, 1.0]:
		Mk.tube(c, [Vector3(sx * 0.25, 0.43, 0.15), Vector3(sx * 0.29, 0.62, 0.12), Vector3(sx * 0.29, 0.65, -0.1), Vector3(sx * 0.26, 0.45, -0.14)], 0.012, alu)
		Mk.soft(c, Vector3(0.06, 0.025, 0.26), Vector3(sx * 0.29, 0.665, 0.01), lea, 0.01)


func _ch_mesh(c: Node3D) -> void:
	var blk := Mk.mat(Color("#1b1c1f"), 0.5, 0.2)
	var cloth := Mk.fabric(Color("#30343b"))
	var net := Mk.glass(Color(0.08, 0.09, 0.1, 0.72))
	_star(c, blk, 0.3, 0.38)
	Mk.box(c, Vector3(0.3, 0.035, 0.3), Vector3(0, 0.4, 0.0), blk)
	Mk.soft(c, Vector3(0.49, 0.075, 0.47), Vector3(0, 0.46, -0.01), cloth, 0.03, Vector3.ZERO, 0.01)
	# 그물 등받이: 테와 그물, 허리 받침
	var bk := Node3D.new()
	bk.position = Vector3(0, 0.55, 0.25)
	bk.rotation_degrees.x = 8.0
	c.add_child(bk)
	var pts: Array = []
	for k in 13:
		var t := TAU * k / 12.0
		pts.append(Vector3(cos(t) * 0.22, 0.32 + sin(t) * 0.3, 0.0))
	Mk.tube(bk, pts, 0.013, blk, true)
	Mk.box(bk, Vector3(0.42, 0.56, 0.006), Vector3(0, 0.32, 0.002), net)
	Mk.soft(bk, Vector3(0.34, 0.07, 0.03), Vector3(0, 0.16, -0.012), blk, 0.012)
	Mk.box(c, Vector3(0.05, 0.25, 0.035), Vector3(0, 0.5, 0.23), blk, Vector3(8, 0, 0))
	for sx: float in [-1.0, 1.0]:
		Mk.box(c, Vector3(0.03, 0.2, 0.03), Vector3(sx * 0.24, 0.53, 0.04), blk)
		Mk.soft(c, Vector3(0.07, 0.03, 0.24), Vector3(sx * 0.24, 0.645, 0.02), blk, 0.012)


func _ch_sled(c: Node3D) -> void:
	var chrome := Mk.chrome()
	var shell := Mk.fabric(Color("#3d4a5c"))
	# 썰매 다리: 양옆 고리 (바닥 띠 · 앞 다리 · 뒤로 올라가는 다리)
	for sx: float in [-1.0, 1.0]:
		Mk.tube(c, [Vector3(sx * 0.22, 0.44, -0.2), Vector3(sx * 0.22, 0.012, -0.24), Vector3(sx * 0.22, 0.012, 0.2), Vector3(sx * 0.22, 0.44, 0.2), Vector3(sx * 0.22, 0.82, 0.26)], 0.011, chrome)
	Mk.cyl(c, 0.009, 0.44, Vector3(0, 0.2, 0.2), chrome, Vector3(0, 0, 90), -1.0, 10)
	Mk.soft(c, Vector3(0.47, 0.07, 0.45), Vector3(0, 0.47, -0.01), shell, 0.03, Vector3.ZERO, 0.012)
	Mk.soft(c, Vector3(0.46, 0.36, 0.06), Vector3(0, 0.74, 0.24), shell, 0.03, Vector3(10, 0, 0), 0.01)


func _ch_stool(c: Node3D) -> void:
	var steel := Mk.mat(Color("#2b2e33"), 0.4, 0.5)
	Mk.cyl(c, 0.22, 0.02, Vector3(0, 0.01, 0), steel, Vector3.ZERO, -1.0, 24)
	Mk.cyl(c, 0.025, 0.68, Vector3(0, 0.36, 0), Mk.chrome(), Vector3.ZERO, -1.0, 12)
	Mk.cyl(c, 0.17, 0.012, Vector3(0, 0.3, 0), Mk.chrome(), Vector3.ZERO, 0.18, 22)
	Mk.cyl(c, 0.2, 0.065, Vector3(0, 0.74, 0), Mk.mat(Color("#6b4a36"), 0.5), Vector3.ZERO, 0.19, 24)
	Mk.soft(c, Vector3(0.34, 0.16, 0.04), Vector3(0, 0.88, 0.17), Mk.mat(Color("#6b4a36"), 0.5), 0.02, Vector3(8, 0, 0))
	Mk.cyl(c, 0.008, 0.12, Vector3(0, 0.8, 0.17), steel, Vector3.ZERO, -1.0, 8)


## 의자 여럿을 탁자 둘레에: 바라볼 곳 to, 의자 자리 at
func _ring(n: Node3D, at: Vector3, to: Vector3, style: String, back := 0.6) -> void:
	var d := Vector3(to.x - at.x, 0, to.z - at.z).normalized()
	_chair(n, at, atan2(-d.x, -d.z), at - d * back, style)


# --- 부품: 조명 · 천장 ---------------------------------------------------------------------------------------

## 방 불빛 (그 방 스위치로 켜고 끈다)
func _om(d: Dictionary, at: Vector3, rng: float, e: float, c := Color(1.0, 0.95, 0.88)) -> void:
	var om := OmniLight3D.new()
	om.position = at
	om.omni_range = rng
	om.light_energy = e
	om.light_color = c
	om.distance_fade_enabled = true
	om.distance_fade_begin = 26.0
	om.distance_fade_length = 6.0
	add_child(om)
	(d.lights as Array).append(om)


func _down(d: Dictionary, x: float, z: float, r := 0.065) -> void:
	Lux.downlight(d.n, Vector3(x, TOP - 0.01, z), d.lamp, r)


func _slot(d: Dictionary, x: float, z: float, l: float, rot := 0.0) -> void:
	Lux.slot_light(d.n, Vector3(x, TOP - 0.01, z), l, d.lamp, 0.07, rot)


## 스프링클러 · 연기 감지기
func _fire(d: Dictionary, pts: Array) -> void:
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	var white := Mk.mat(Color("#f4f4f1"), 0.45)
	for p: Array in pts:
		fl._sprinkler(P(Vector3(float(p[0]), TOP - 0.025, float(p[1]))), brass)
	var c := Vector3((float(d.x0) + float(d.x1)) / 2.0 + 0.6, TOP - 0.01, (float(d.z0) + float(d.z1)) / 2.0 + 0.4)
	Mk.cyl(d.n, 0.06, 0.035, c + Vector3(0, -0.0175, 0), white, Vector3.ZERO, 0.055, 22)
	Mk.cyl(d.n, 0.004, 0.003, c + Vector3(0.03, -0.036, 0), Mk.glow(Color("#ff3b30"), 1.2), Vector3.ZERO, -1.0, 8)


## 매단 줄 조명 (긴 막대): 가운데 c (바닥 높이 기준 y), 길이 l, x 방향 (rot_y로 돌림)
func _linear(d: Dictionary, c: Vector3, l: float, rot := 0.0) -> void:
	var q := Node3D.new()
	q.position = c
	q.rotation_degrees.y = rot
	(d.n as Node3D).add_child(q)
	var body := Mk.mat(Color("#2a2b2e"), 0.4, 0.5)
	Mk.box(q, Vector3(l, 0.05, 0.08), Vector3.ZERO, body)
	Mk.box(q, Vector3(l - 0.02, 0.004, 0.06), Vector3(0, -0.027, 0), d.lamp)
	for e: float in [-1.0, 1.0]:
		Mk.cyl(q, 0.0015, TOP - c.y - 0.03, Vector3(e * (l / 2.0 - 0.15), (TOP - c.y) / 2.0 + 0.01, 0), Mk.mat(Color("#9a9ea2"), 0.3, 0.7), Vector3.ZERO, -1.0, 6)
		Mk.cyl(q, 0.03, 0.012, Vector3(e * (l / 2.0 - 0.15), TOP - c.y - 0.006, 0), body, Vector3.ZERO, -1.0, 16)


# --- 부품: 벽 위의 것 -------------------------------------------------------------------------------------

## 벽 위의 틀: c 벽면 위 점, yaw 벽이 보는 쪽 (0: +z, 90: +x, 180: -z, -90: -x)
func _on_wall(n: Node3D, c: Vector3, yaw: float) -> Node3D:
	var q := Node3D.new()
	q.position = c
	q.rotation_degrees.y = yaw
	n.add_child(q)
	return q


## 색 면 그림 액자
func _art(n: Node3D, c: Vector3, yaw: float, w: float, h: float, cols: Array) -> void:
	var q := _on_wall(n, c, yaw)
	Mk.box(q, Vector3(w, h, 0.035), Vector3(0, 0, 0.0175), Lux.walnut_dark())
	Mk.box(q, Vector3(w - 0.08, h - 0.08, 0.004), Vector3(0, 0, 0.036), Mk.mat(Color("#f4f1ea"), 0.85))
	Mk.box(q, Vector3(w - 0.24, h - 0.24, 0.003), Vector3(0, 0, 0.039), Mk.mat(cols[0], 0.85))
	Mk.box(q, Vector3((w - 0.24) * 0.45, (h - 0.24) * 0.55, 0.002), Vector3(-(w - 0.24) * 0.18, -(h - 0.24) * 0.1, 0.0415), Mk.mat(cols[1], 0.85))
	if cols.size() > 2:
		Mk.box(q, Vector3((w - 0.24) * 0.22, (h - 0.24) * 0.22, 0.002), Vector3((w - 0.24) * 0.24, (h - 0.24) * 0.22, 0.0418), Mk.mat(cols[2], 0.85))


## 흡음판 줄: 벽면 위 a → b, 높이 y, 판 크기 s, 색 여럿
func _felt(n: Node3D, a: Vector3, b: Vector3, nn: Vector3, y: float, s: float, rows: int, cols: Array) -> void:
	var q := Lux.frame_on(n, a, b, nn)
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var k := int(floor(L / (s + 0.06)))
	var x0 := (L - k * (s + 0.06) + 0.06) / 2.0
	for r in rows:
		for i in k:
			Mk.soft(q, Vector3(s, s, 0.045), Vector3(x0 + i * (s + 0.06) + s / 2.0, y + r * (s + 0.06), 0.0225), Mk.fabric(cols[(i + r) % cols.size()]), 0.012)


## 화이트보드: 쓴 글과 지운 판을 E로 바꾼다 ("fx:w35:wb:<id>")
var wbs := {}


func _wb(d: Dictionary, id: String, c: Vector3, yaw: float, w: float, h: float, title: String, body: String) -> void:
	var q := _on_wall(d.n, c, yaw)
	var alu := Mk.mat(Color("#b7bcc0"), 0.3, 0.7)
	Mk.box(q, Vector3(w, h, 0.016), Vector3(0, 0, 0.008), Mk.mat(Color("#f7f7f4"), 0.18))
	for g: Array in [[Vector3(w + 0.04, 0.025, 0.03), Vector3(0, h / 2.0 + 0.005, 0.012)], [Vector3(w + 0.04, 0.025, 0.03), Vector3(0, -h / 2.0 - 0.005, 0.012)],
			[Vector3(0.025, h + 0.03, 0.03), Vector3(w / 2.0 + 0.008, 0, 0.012)], [Vector3(0.025, h + 0.03, 0.03), Vector3(-w / 2.0 - 0.008, 0, 0.012)],
			[Vector3(minf(0.9, w * 0.5), 0.02, 0.07), Vector3(-w * 0.15, -h / 2.0 - 0.02, 0.04)]]:
		Mk.box(q, g[0], g[1], alu)
	for k in 3:
		Mk.cyl(q, 0.009, 0.13, Vector3(-w * 0.15 - 0.2 + k * 0.05, -h / 2.0 - 0.0, 0.05), Mk.mat([Color("#1d2a6b"), Color("#c8323d"), Color("#2f8f5b")][k], 0.5), Vector3(0, 0, 90), -1.0, 10)
	Mk.box(q, Vector3(0.12, 0.045, 0.05), Vector3(-w * 0.15 + 0.22, -h / 2.0 + 0.0, 0.05), Mk.mat(Color("#2a2c30"), 0.6))
	var ink := Color("#1d2a6b")
	var g := Node3D.new()
	g.transform = q.transform
	live.add_child(g)
	var t1 := fl._text(g, title, Vector3(-w / 2.0 + 0.12, h / 2.0 - 0.14, 0.018), 84, Color("#c8323d"), Mk.font_hand, 0.0012)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var t2 := fl._text(g, body, Vector3(-w / 2.0 + 0.14, h / 2.0 - 0.26, 0.018), 62, ink, Mk.font_hand, 0.0012)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t2.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var dv := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	fl._usable("fx:w35:wb:" + id, Vector3(w, h, 0.06), P(c + dv * 0.04), yaw)
	wbs[id] = {"on": true, "g": g}


## 낮은 장 (호두나무): 열 수 있는 문 둘씩 ("fx:w35:cab:<id>"). c: 뒤 가운데 바닥, yaw 0이면 앞이 +z
var cabs := {}


func _cabinet(d: Dictionary, id: String, c: Vector3, yaw: float, l: float, hh := 0.74, dep := 0.48) -> Node3D:
	var q := _on_wall(d.n, c, yaw)
	var w := Lux.walnut()
	var dark := Lux.walnut_dark()
	var brass := Lux.brass()
	Mk.box(q, Vector3(l - 0.04, 0.08, dep - 0.06), Vector3(0, 0.04, dep / 2.0 - 0.02), Mk.mat(Color("#151618"), 0.6))
	Mk.box(q, Vector3(l, hh - 0.1, 0.02), Vector3(0, 0.08 + (hh - 0.1) / 2.0, 0.01), dark)
	for e: float in [-1.0, 1.0]:
		Mk.box(q, Vector3(0.022, hh - 0.08, dep), Vector3(e * (l / 2.0 - 0.011), 0.08 + (hh - 0.08) / 2.0, dep / 2.0), w)
	Mk.box(q, Vector3(l - 0.044, 0.02, dep - 0.03), Vector3(0, 0.09, dep / 2.0), dark)
	Mk.box(q, Vector3(l - 0.044, 0.02, dep - 0.03), Vector3(0, hh * 0.52, dep / 2.0), dark)
	Mk.box(q, Vector3(l + 0.02, 0.035, dep + 0.02), Vector3(0, hh - 0.0175 + 0.0, dep / 2.0), Mk.mat(Color("#20302b"), 0.16, 0.05))
	# 문짝 (움직인다): 둘씩 짝, 가운데에서 열린다
	var k := maxi(2, int(round(l / 0.5)))
	if k % 2 == 1:
		k += 1
	var dw := (l - 0.044) / k
	var leaves: Array = []
	var ang: Array = []
	for i in k:
		var left := i % 2 == 0
		var hx := -l / 2.0 + 0.022 + i * dw + (0.0 if left else dw)
		var pv := Node3D.new()
		pv.transform = q.transform * Transform3D(Basis.IDENTITY, Vector3(hx, 0.1, dep - 0.002))
		live.add_child(pv)
		var sx := 1.0 if left else -1.0
		Mk.box(pv, Vector3(dw - 0.004, hh - 0.14, 0.02), Vector3(sx * dw / 2.0, (hh - 0.14) / 2.0, 0.01), w)
		Mk.box(pv, Vector3(dw - 0.06, hh - 0.2, 0.004), Vector3(sx * dw / 2.0, (hh - 0.14) / 2.0, 0.0215), dark)
		Mk.box(pv, Vector3(0.012, 0.16, 0.014), Vector3(sx * (dw - 0.04), (hh - 0.14) * 0.62, 0.03), brass)
		Mk.merge(pv)
		leaves.append(pv)
		ang.append(pv.rotation_degrees.y)
	# 안에 든 것 (열면 보인다): 책 · 상자 · 물병
	for i in k:
		var bx := -l / 2.0 + 0.04 + i * dw
		Mk.box(q, Vector3(dw * 0.7, 0.24, dep * 0.6), Vector3(bx + dw * 0.45, 0.22, dep * 0.45), Mk.mat([Color("#c8a77a"), Color("#e8e3d8"), Color("#2f5f7a"), Color("#8a3a3a")][i % 4], 0.8))
		Mk.box(q, Vector3(dw * 0.6, 0.18, dep * 0.5), Vector3(bx + dw * 0.45, hh * 0.52 + 0.1, dep * 0.45), Mk.mat([Color("#3c3f46"), Color("#c49a2c"), Color("#f4f2ec"), Color("#3f6b4a")][i % 4], 0.8))
	var dv := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	fl._block(Vector3(l, hh, dep) if absf(dv.z) > 0.5 else Vector3(dep, hh, l), P(c + dv * (dep / 2.0) + Vector3(0, hh / 2.0, 0)))
	fl._usable("fx:w35:cab:" + id, Vector3(l, hh - 0.1, 0.1), P(c + dv * (dep + 0.03) + Vector3(0, hh / 2.0, 0)), yaw)
	cabs[id] = {"leaves": leaves, "ang": ang, "open": false, "name": "장"}
	return q


## 화분 (짙은 도자기, 키 큰 나무 또는 낮은 풀)
func _plant(n: Node3D, at: Vector3, tall := true) -> void:
	var pot := Mk.mat(Color("#2b2b2c"), 0.35, 0.1)
	var leaf := Mk.mat(Color("#3f6a3c"), 0.7)
	var leaf2 := Mk.mat(Color("#55824a"), 0.7)
	var ph := 0.46 if tall else 0.3
	Mk.cyl(n, 0.2, ph, at + Vector3(0, ph / 2.0, 0), pot, Vector3.ZERO, 0.17, 28)
	Mk.cyl(n, 0.185, 0.012, at + Vector3(0, ph - 0.01, 0), Mk.mat(Color("#3b2c22"), 0.95), Vector3.ZERO, -1.0, 24)
	if tall:
		Mk.tube(n, [at + Vector3(0, ph, 0), at + Vector3(0.02, ph + 0.5, 0.01), at + Vector3(-0.01, ph + 1.1, 0.0)], 0.018, Mk.mat(Color("#5a4232"), 0.8))
		for k in 16:
			var a := k * 2.4
			var y := ph + 0.45 + k * 0.055
			var r := 0.18 + 0.12 * sin(k * 0.7)
			Mk.sph(n, 0.1, at + Vector3(cos(a) * r, y, sin(a) * r), leaf if k % 2 == 0 else leaf2, Vector3(1.2, 0.35, 0.8), 10)
	else:
		for k in 9:
			var a := k * 0.7
			Mk.sph(n, 0.09, at + Vector3(cos(a) * 0.09, ph + 0.06 + (k % 3) * 0.03, sin(a) * 0.09), leaf if k % 2 == 0 else leaf2, Vector3(1, 0.7, 1), 10)
	fl._block(Vector3(0.42, 1.2 if tall else 0.5, 0.42), P(at + Vector3(0, 0.6 if tall else 0.25, 0)))


# --- 부품: 화면 -------------------------------------------------------------------------------------------

## 벽 TV: c 벽면 위 화면 가운데, yaw (벽이 보는 쪽), 크기 w × h, 화면 순서 pages
func _tv(d: Dictionary, id: String, c: Vector3, yaw: float, w: float, h: float, pages: Array) -> void:
	var q := _on_wall(d.n, c, yaw)
	var blk := Mk.mat(Color("#101114"), 0.35, 0.3)
	Mk.box(q, Vector3(0.4, 0.3, 0.02), Vector3(0, 0, 0.01), Mk.mat(Color("#2b2e33"), 0.5, 0.4))
	Mk.box(q, Vector3(w - 0.16, h - 0.16, 0.035), Vector3(0, 0, 0.0375), blk)
	Mk.box(q, Vector3(w, h, 0.012), Vector3(0, 0, 0.061), blk)
	Mk.box(q, Vector3(w, 0.012, 0.016), Vector3(0, -h / 2.0 - 0.004, 0.06), Mk.mat(Color("#2a2c30"), 0.3, 0.6))
	_screen_set(id, d, c, yaw, Vector2(w - 0.024, h - 0.024), 0.0675, pages, false)
	var led := Mk.glow(Color("#ff3b30"), 1.2).duplicate() as StandardMaterial3D
	var lq := _on_wall(live, c, yaw)
	Mk.box(lq, Vector3(0.006, 0.003, 0.002), Vector3(w / 2.0 - 0.05, -h / 2.0 - 0.006, 0.069), led)
	disp[id].led = led
	var dv := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	fl._usable("fx:w35:tv:" + id, Vector3(w, h, 0.06), P(c + dv * 0.05), yaw)


## 화면 하나 (보통 · CCTV · CCTV를 찍을 때 쓰는 정지 그림): c 벽면 위 점, off 벽에서 떨어진 거리
func _screen_set(id: String, d: Dictionary, c: Vector3, yaw: float, size: Vector2, off: float, pages: Array, pj: bool) -> void:
	var q := _on_wall(live, c, yaw)
	var qm := QuadMesh.new()
	qm.size = size
	var mis: Array = []
	for k in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.position = Vector3(0, 0, off)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.add_child(mi)
		mis.append(mi)
	(mis[1] as MeshInstance3D).layers = ControlRoom.LAYER_LIVE
	(mis[2] as MeshInstance3D).layers = ControlRoom.LAYER_STILL
	(mis[2] as MeshInstance3D).material_override = ControlRoom._still_mat()
	disp[id] = {"room": d.key, "pages": pages, "i": 0, "flat": mis[0], "live": mis[1], "still": mis[2], "q": q, "pj": pj, "off": off}


## 프로젝터와 내리는 스크린. wc: 스크린 뒤 벽면 가운데 (바닥 높이), yaw: 벽이 보는 쪽, sw: 스크린 폭, pj: 천장 프로젝터 자리,
## panel: 조작판 자리 (벽면 위). 화면 이름은 방 열쇠와 같다
var pjs := {}


func _projector(d: Dictionary, wc: Vector3, yaw: float, sw: float, pj: Vector3, panel: Vector3, pages: Array) -> void:
	var key: String = d.key
	var dv := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	var ph := sw * 9.0 / 16.0
	var sh := ph + 0.34
	# 천장 (빛 홈이 있는 방은 벽가가 16 cm 내려와 있다)
	var ct := TOP - 0.16 if str(d.ceil) == "cove" else TOP
	var ytop := ct - 0.17
	# 스크린 통 (천장 밑, 벽에서 12 cm)
	var q := _on_wall(d.n, Vector3(wc.x, 0, wc.z), yaw)
	var white := Mk.mat(Color("#eeeeea"), 0.45)
	Mk.box(q, Vector3(sw + 0.24, 0.13, 0.14), Vector3(0, ct - 0.075, 0.12), white)
	for e: float in [-1.0, 1.0]:
		Mk.box(q, Vector3(0.02, 0.15, 0.16), Vector3(e * (sw / 2.0 + 0.13), ct - 0.075, 0.12), Mk.mat(Color("#2a2c30"), 0.5))
		Mk.box(q, Vector3(0.04, 0.008, 0.06), Vector3(e * (sw / 2.0 - 0.1), ct - 0.006, 0.07), Mk.mat(Color("#2a2c30"), 0.5))
	Mk.box(q, Vector3(sw + 0.1, 0.004, 0.02), Vector3(0, ct - 0.142, 0.12), Mk.mat(Color("#141518"), 0.6))
	# 천 (말려 올라간다)
	var root := _on_wall(live, Vector3(wc.x, 0, wc.z), yaw)
	var roll := Node3D.new()
	roll.position = Vector3(0, ytop, 0.12)
	root.add_child(roll)
	var fab := Mk.mat(Color("#f4f4f1"), 0.92)
	var dark := Mk.mat(Color("#121315"), 0.9)
	Mk.box(roll, Vector3(sw, 1.0, 0.003), Vector3(0, -0.5, 0), fab)
	Mk.box(roll, Vector3(sw, 0.28 / sh, 0.002), Vector3(0, -0.14 / sh, 0.0025), dark)
	for e: float in [-1.0, 1.0]:
		Mk.box(roll, Vector3(0.05, 1.0, 0.002), Vector3(e * (sw / 2.0 - 0.025), -0.5, 0.0025), dark)
	var hem := Node3D.new()
	root.add_child(hem)
	Mk.box(hem, Vector3(sw + 0.02, 0.035, 0.03), Vector3.ZERO, Mk.mat(Color("#cfd2d4"), 0.3, 0.7))
	Mk.box(hem, Vector3(0.08, 0.06, 0.006), Vector3(0, -0.04, 0.0), dark)
	# 화면 (스크린이 다 내려오면 스크린에, 올라가 있으면 벽에)
	var pc := Vector3(wc.x, ytop - 0.3 - ph / 2.0, wc.z)
	_screen_set(key, d, pc, yaw, Vector2(sw - 0.12, ph - 0.07), 0.1245, pages, true)
	# 천장 프로젝터: 내린 관, 받침, 몸통, 렌즈 (스크린 쪽), 바람 구멍, 불
	var to := pc + dv * 0.124
	var dir := Vector3(to.x - pj.x, 0, to.z - pj.z).normalized()
	var body := Node3D.new()
	body.position = Vector3(pj.x, TOP - 0.52, pj.z)
	(d.n as Node3D).add_child(body)
	Mk.aim_z(body, -dir)
	var steel := Mk.mat(Color("#2b2e33"), 0.45, 0.45)
	Mk.cyl(d.n, 0.022, 0.32, Vector3(pj.x, TOP - 0.17, pj.z), steel, Vector3.ZERO, -1.0, 12)
	Mk.cyl(d.n, 0.07, 0.012, Vector3(pj.x, TOP - 0.016, pj.z), steel, Vector3.ZERO, -1.0, 18)
	Mk.box(d.n, Vector3(0.28, 0.04, 0.28), Vector3(pj.x, TOP - 0.35, pj.z), steel)
	Mk.soft(body, Vector3(0.46, 0.15, 0.38), Vector3(0, 0.0, 0), Mk.mat(Color("#f0f0ec"), 0.4), 0.035)
	Mk.cyl(body, 0.055, 0.05, Vector3(0.11, 0.0, -0.205), Mk.mat(Color("#18191c"), 0.4), Vector3(90, 0, 0), -1.0, 20)
	for k in 6:
		Mk.box(body, Vector3(0.004, 0.08, 0.16), Vector3(-0.232, 0, -0.05 + k * 0.028), Mk.mat(Color("#2a2c30"), 0.6))
	var lens := Mk.mat(Color("#20262e"), 0.05, 0.3).duplicate() as StandardMaterial3D
	var lq := Node3D.new()
	lq.transform = body.transform
	live.add_child(lq)
	Mk.cyl(lq, 0.042, 0.004, Vector3(0.11, 0.0, -0.232), lens, Vector3(90, 0, 0), -1.0, 20)
	var pled := Mk.glow(Color("#ff8a2a"), 1.2).duplicate() as StandardMaterial3D
	Mk.box(lq, Vector3(0.012, 0.006, 0.003), Vector3(-0.12, 0.05, -0.192), pled)
	var lens_at := body.transform * Vector3(0.11, 0.0, -0.235)
	# 빛줄기 (얇은 사각뿔) 와 스포트 빛
	var corners: Array = []
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(Vector3(pc.x, pc.y, pc.z) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(e.x * (sw - 0.12) / 2.0, e.y * (ph - 0.07) / 2.0, 0.124))
	var beam := _beam(lens_at, corners)
	live.add_child(beam)
	var sp := SpotLight3D.new()
	sp.transform = Transform3D(Basis.looking_at(to - lens_at, Vector3.UP), lens_at)
	live.add_child(sp)
	var dist := lens_at.distance_to(to)
	sp.spot_range = dist + 1.2
	sp.spot_angle = rad_to_deg(atan(sqrt(sw * sw + ph * ph) / 2.0 / dist)) + 2.0
	sp.light_energy = 2.2
	sp.light_color = Color(0.9, 0.94, 1.0)
	sp.shadow_enabled = false
	pjs[key] = {"s": 0.03, "to": 0.03, "roll": roll, "hem": hem, "sh": sh, "ytop": ytop, "beam": beam, "spot": sp, "lens": lens, "led": pled}
	disp[key].led = pled
	_pj_apply(key)
	# 조작판: 위 버튼 프로젝터, 아래 버튼 스크린
	var pq := _on_wall(d.n, panel, yaw)
	Mk.box(pq, Vector3(0.16, 0.3, 0.012), Vector3(0, 0, 0.006), Mk.mat(Color("#f2f2ef"), 0.4))
	Mk.box(pq, Vector3(0.12, 0.1, 0.004), Vector3(0, 0.065, 0.013), Mk.mat(Color("#0d0f12"), 0.1, 0.3))
	for k in 2:
		Mk.box(pq, Vector3(0.1, 0.05, 0.008), Vector3(0, -0.035 - k * 0.065, 0.015), Mk.mat(Color("#dcdcd8"), 0.4))
	var tq := _on_wall(live, panel, yaw)
	fl._text(tq, "프로젝터", Vector3(0, 0.08, 0.0156), 32, Color("#cfe3ff"), Mk.font_b, 0.0007)
	fl._text(tq, "▲ ▼", Vector3(0, 0.045, 0.0156), 32, Color("#cfe3ff"), Mk.font_b, 0.0007)
	fl._text(tq, "켜기 · 화면", Vector3(0, -0.035, 0.0201), 28, Color("#2b2e33"), Mk.font_b, 0.0007)
	fl._text(tq, "스크린", Vector3(0, -0.1, 0.0201), 28, Color("#2b2e33"), Mk.font_b, 0.0007)
	fl._usable("fx:w35:pj:" + key, Vector3(0.16, 0.12, 0.06), P(panel + dv * 0.03 + Vector3(0, 0.06, 0)), yaw)
	fl._usable("fx:w35:scr:" + key, Vector3(0.16, 0.12, 0.06), P(panel + dv * 0.03 + Vector3(0, -0.08, 0)), yaw)


## 프로젝터 빛줄기: 렌즈에서 화면 네 귀까지의 얇은 사각뿔 (더해지는 빛)
func _beam(a: Vector3, cs: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var b: Vector3 = cs[i]
		var c: Vector3 = cs[(i + 1) % 4]
		for v: Array in [[a, 0.0], [b, 1.0], [c, 1.0]]:
			st.set_uv(Vector2(0, float(v[1])))
			st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.55, 0.62, 0.75, 0.035)
	m.no_depth_test = false
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# --- 복도 -----------------------------------------------------------------------------------------------

var _cor_lamp: StandardMaterial3D
var _cor_lights: Array = []


func _corridor() -> void:
	var wood := Floors._surf("floor_wood", 0.625, 0.7, "floor_wood_n", 0.6, "floor_wood_r", Color("#bf9a72"), 0.2)
	var border := Lux.marble_dark()
	var slab := Mk.mat(Color("#e6e4de"), 0.8)
	var dark := Mk.mat(Color("#1b1e24"), 0.9)
	var base := Mk.mat(Color("#34373c"), 0.55)
	_cor_lamp = Mk.glow(Color("#fff3df"), 2.4).duplicate() as StandardMaterial3D
	var segs := [[X0, 26.0], [26.0, 39.0], [39.0, X1]]
	var ns: Array = []
	for g: Array in segs:
		var n := Node3D.new()
		add_child(n)
		cor.append(n)
		ns.append(n)
		var a: float = g[0]
		var b: float = g[1]
		var cx := (a + b) / 2.0
		var L := b - a
		Mk.box(n, Vector3(L, 0.1, CS - CN), Vector3(cx, LOFT - 0.056, (CN + CS) / 2.0), slab)
		Mk.box(n, Vector3(L, 0.006, 1.36), Vector3(cx, LOFT - 0.003, 1.55), wood)
		for z: float in [0.81, 2.29]:
			Mk.box(n, Vector3(L, 0.006, 0.12), Vector3(cx, LOFT - 0.003, z), border)
		Mk.box(n, Vector3(L, 0.06, CS - CN), Vector3(cx, TOP + 0.16, (CN + CS) / 2.0), dark)
		Mk.box(n, Vector3(L, 0.02, 1.6), Vector3(cx, TOP, 1.55), _plaster_ceil)
		# 천장 가운데 줄 조명, 양쪽 벽을 비추는 작은 등
		var k := int(floor(L / 2.6))
		for i in k:
			var x := a + (L - k * 2.6) / 2.0 + 1.3 + i * 2.6
			Lux.slot_light(n, Vector3(x, TOP - 0.01, 1.55), 1.7, _cor_lamp, 0.06)
			# 1.26.2: 복도 동쪽 끝 벽(x 52)에 걸리는 마지막 짝은 뺀다 (반쯤 벽에 묻혀 보였다)
			if x + 1.3 > X1 - 0.4:
				continue
			for z: float in [0.98, 2.12]:
				Lux.downlight(n, Vector3(x + 1.3, TOP - 0.01, z), _cor_lamp, 0.045)
		for i in int(ceil(L / 6.5)):
			var om := OmniLight3D.new()
			om.position = Vector3(a + (i + 0.5) * L / ceil(L / 6.5), TOP - 0.55, 1.55)
			om.omni_range = 4.6
			om.light_energy = 0.55
			om.light_color = Color(1.0, 0.95, 0.88)
			om.distance_fade_enabled = true
			om.distance_fade_begin = 26.0
			om.distance_fade_length = 6.0
			add_child(om)
			_cor_lights.append(om)
	var last: Node3D = ns[2]
	var wm := Lux.plaster(Color("#e9e5de"))
	Mk.box(last, Vector3(0.1, WH, CS - CN - 0.1), Vector3(X1 + 0.05, LOFT + WH / 2.0, 1.55), wm)
	fl._block(Vector3(0.1, WH, CS - CN - 0.1), P(Vector3(X1 + 0.05, LOFT + WH / 2.0, 1.55)))
	# 걸레받이 (복도 쪽 벽면, 문틀 앞에서 멈춘다. 제2회의실은 유리 벽)
	for side: int in [-1, 1]:
		var zf := CN + 0.05 if side < 0 else CS - 0.05
		var nn := Vector3(0, 0, 1.0 if side < 0 else -1.0)
		var cuts: Array = []
		for r: Array in ROOMS:
			if int(r[4]) != side:
				continue
			if str(r[0]) == "m2":
				cuts.append([float(r[2]) - 0.05, float(r[3]) + 0.05])
				continue
			for dr: Array in r[5]:
				cuts.append([float(dr[0]) - 0.07, float(dr[0]) + float(dr[1]) + 0.07])
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
		var xs := X0
		var runs: Array = []
		for c: Array in cuts:
			runs.append([xs, float(c[0])])
			xs = float(c[1])
		runs.append([xs, X1])
		for rr: Array in runs:
			var a: float = rr[0]
			var b: float = rr[1]
			if b - a < 0.05:
				continue
			var n: Node3D = ns[0] if a < 26.0 else (ns[1] if a < 39.0 else ns[2])
			Mk.box(n, Vector3(b - a, 0.1, 0.016), Vector3((a + b) / 2.0, LOFT + 0.05, zf + nn.z * 0.008), base)
	# 방 이름판 (황동) 과 예약 화면, 문 옆 손잡이 쪽
	for r: Array in ROOMS:
		var d: Dictionary = R[str(r[0])]
		var side: int = d.side
		var dr: Array = (r[5] as Array)[0]
		var hx := float(dr[0]) + float(dr[1]) + 0.32 if float(dr[3]) < 0.0 else float(dr[0]) - 0.32
		var zf := CN + 0.05 if side < 0 else CS - 0.05
		var yaw := 0.0 if side < 0 else 180.0
		var n: Node3D = ns[0] if hx < 26.0 else (ns[1] if hx < 39.0 else ns[2])
		# 예약 화면 가운데 높이 (1.26.2: 제2회의실도 유리 벽에 붙인 화면을 단다. 이름은 젖빛 띠 위에 있다)
		var sy := LOFT + 1.35
		if str(d.key) == "m2":
			zf = CN + 0.006
			sy = LOFT + 1.12
		else:
			var q := _on_wall(n, Vector3(hx, LOFT + 1.55, zf), yaw)
			Mk.box(q, Vector3(0.38, 0.13, 0.012), Vector3(0, 0, 0.006), Lux.walnut_dark())
			Mk.box(q, Vector3(0.35, 0.1, 0.004), Vector3(0, 0, 0.014), Lux.brass())
			var tq := _on_wall(live, Vector3(hx, LOFT + 1.55, zf), yaw)
			fl._text(tq, str(d.name), Vector3(0, 0, 0.0165), 64, Color("#2a2118"), Mk.font_b, 0.001)
		# 예약 화면: 짙은 유리, 위에 색 띠, 글
		var q2 := _on_wall(n, Vector3(hx, sy, zf), yaw)
		Mk.box(q2, Vector3(0.22, 0.13, 0.014), Vector3(0, 0, 0.007), Mk.mat(Color("#0d0f12"), 0.12, 0.3))
		var tq2 := _on_wall(live, Vector3(hx, sy, zf), yaw)
		var sm := Mk.glow(Color("#2fbf71"), 1.4).duplicate() as StandardMaterial3D
		Mk.box(tq2, Vector3(0.2, 0.008, 0.002), Vector3(0, 0.055, 0.0152), sm)
		var sl := fl._text(tq2, "비어 있음", Vector3(0, 0, 0.0152), 40, Color("#dff5e8"), Mk.font_b, 0.0008)
		sl.shaded = false
		d.sign = sl
		d.sign_m = sm
	# 액자 (문 사이 벽): [x, 쪽, 색]
	var arts := [[17.2, -1, [Color("#d8c9a8"), Color("#2f5f7a"), Color("#c8523d")]], [29.6, -1, [Color("#e3e0d6"), Color("#4b7a55")]],
		[43.9, -1, [Color("#d6dde3"), Color("#8a3a3a"), Color("#2b2e33")]], [17.0, 1, [Color("#e6dccb"), Color("#3f6f9a")]],
		[24.6, 1, [Color("#ece4d4"), Color("#a8573a"), Color("#2b3a4a")]], [30.8, 1, [Color("#d9d3c6"), Color("#56645a")]],
		[38.0, 1, [Color("#e8e2d6"), Color("#c49a2c"), Color("#2f4b40")]], [48.0, 1, [Color("#dde2e6"), Color("#3a4250")]]]
	for a: Array in arts:
		var x := float(a[0])
		var sd := int(a[1])
		var n: Node3D = ns[0] if x < 26.0 else (ns[1] if x < 39.0 else ns[2])
		_art(n, Vector3(x, LOFT + 1.6, CN + 0.05 if sd < 0 else CS - 0.05), 0.0 if sd < 0 else 180.0, 0.9, 0.66, a[2])
	# 안내판 (들어오자마자 남쪽 벽). 1.26.2: 글 목록 대신 실제 배치를 그린 층 안내도 (_sl_guide). 보는 쪽(남쪽)이 위,
	# 지금 서 있는 곳 · 문 · 소화기 · 정수기 · 나가는 문, 방마다 지금 회의 중인지 (방 안 제어기 · 화면에 따라 다시 그린다)
	var gq := _on_wall(ns[0], Vector3(GUIDE_X, LOFT + 1.5, CS - 0.05), 180.0)
	Mk.box(gq, Vector3(1.62, 1.0, 0.03), Vector3(0, 0, 0.015), Lux.walnut_dark())
	Mk.box(gq, Vector3(1.56, 0.94, 0.004), Vector3(0, 0, 0.031), Mk.mat(Color("#15171a"), 0.3))
	Mk.box(gq, Vector3(0.3, 0.012, 0.012), Vector3(0, -0.506, 0.024), Lux.brass())
	var gt := _on_wall(live, Vector3(GUIDE_X, LOFT + 1.5, CS - 0.05), 180.0)
	_slide("guide", _sl_guide)
	var gqm := QuadMesh.new()
	gqm.size = Vector2(1.52, 0.855)
	Mk.part(gt, gqm, Vector3(0, 0, 0.0345), slides["guide"])
	# 3.5층 홀에서 들어오는 문 (x 13.05, z 0.9–2.2): 문틀과 문턱
	an._dframe(ns[0], Vector3(13.05, LOFT, 1.55), true, 1.3, 2.05, 0.1, Mk.mat(Color("#2b2e33"), 0.45, 0.4))
	Mk.box(ns[0], Vector3(0.12, 0.01, 1.3), Vector3(13.05, LOFT - 0.001, 1.55), border)
	# 소화기함 둘, 끝의 정수기
	an._ext_box(ns[1], Vector3(30.0, LOFT, CN + 0.05))
	an._ext_box(ns[2], Vector3(43.9 - 1.1, LOFT, CN + 0.05))
	var wd := Vector3(X1 - 0.22, LOFT, 1.55)
	an._cooler(ns[2], wd)
	fl._block(Vector3(0.46, 1.15, 0.9), P(wd + Vector3(0, 0.575, 0.06)))
	fl._usable("water:f35", Vector3(0.14, 0.5, 0.3), P(wd + Vector3(-0.27, 0.85, 0)))
	# 비상구 표시 (서쪽 문 위), 스피커, 스프링클러
	var eq := _on_wall(live, Vector3(13.1, LOFT + 2.45, 1.55), 90.0)
	Mk.box(eq, Vector3(0.36, 0.16, 0.03), Vector3(0, 0, 0.015), Mk.glow(Color("#1fa356"), 1.4))
	fl._text(eq, "비상구 ←", Vector3(0, 0, 0.032), 64, Color("#ffffff"), Mk.font_b, 0.0011).shaded = false
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	var x := 15.0
	while x < X1 - 0.5:
		fl._sprinkler(P(Vector3(x, TOP - 0.025, 1.55)), brass)
		Mk.cyl(ns[0] if x < 26.0 else (ns[1] if x < 39.0 else ns[2]), 0.09, 0.012, Vector3(x + 1.3, TOP - 0.016, 1.55), Mk.mat(Color("#f2f2ef"), 0.5), Vector3.ZERO, -1.0, 24)
		x += 5.2
	Mk.probe(self, Vector3((X0 + X1) / 2.0, LOFT + 1.55, 1.55), Vector3(X1 - X0, TOP - LOFT, 1.6))


# --- 그림 화면 -------------------------------------------------------------------------------------------

const SW := 1024
const SH := 576
const S_INK := Color("#16202a")
const S_MUTED := Color("#5d6873")
const S_LINE := Color("#dde1e5")
const S_ACC := Color("#2f6fd0")


func _slide(key: String, draw: Callable) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(SW, SH)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var cv := Control.new()
	cv.size = Vector2(SW, SH)
	vp.add_child(cv)
	cv.draw.connect(draw.bind(cv))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	m.set_meta("vp", vp)
	m.set_meta("cv", cv)
	slides[key] = m


## 1.26.2: 그림 화면을 다시 그린다 (안내도의 방 표시가 바뀔 때)
func _redraw(key: String) -> void:
	var m: StandardMaterial3D = slides.get(key)
	if m == null:
		return
	(m.get_meta("cv") as Control).queue_redraw()
	(m.get_meta("vp") as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


func _slides() -> void:
	_slide("a_m1", _sl_list.bind("주간 운영 회의", "제1회의실 · 매주 월요일 10시", ["지난주 신고 정리", "카메라 점검 결과", "대피 훈련 날짜 정하기", "새 회의실 쓰는 법", "다음 주 당번"]))
	_slide("a_sem", _sl_list.bind("새 운영진 안전 교육", "세미나실 · 1시간", ["불이 났을 때 · 비상벨과 대피 길", "차단기와 EPS실", "무전기 쓰는 법", "손님이 다쳤을 때", "질문과 답"]))
	_slide("a_m3", _sl_list.bind("손님 맞이 회의", "회의실 3", ["자주 묻는 말 정리", "경품 바꿔 주는 순서", "줄 설 때 안내", "다음 달 행사"]))
	_slide("a_m4", _sl_list.bind("아이디어 모으기", "회의실 4 · 서서 15분", ["새 기계 자리", "계절 메뉴", "골목 행사", "붙임쪽지에 하나씩"]))
	_slide("a_m8", _sl_list.bind("기계 점검 회의", "회의실 8", ["집게 힘 맞추기", "인형 채우는 날", "고장 난 기계 목록", "부품 주문"]))
	_slide("a_m5", _sl_list.bind("편하게 이야기해요", "회의실 5", ["요즘 힘든 일", "바꾸고 싶은 것", "고마운 사람"]))
	_slide("a_m6", _sl_list.bind("1:1 면담", "회의실 6 · 30분", ["지난 면담 뒤로", "하고 싶은 일", "도움이 필요한 일"]))
	_slide("a_big", _sl_list.bind("분기 운영 회의", "대회의실 · 분기마다", ["지난 분기 돌아보기", "손님 수와 뽑기", "고친 신고와 남은 일", "다음 분기 계획", "정리"]))
	_slide("rep", _sl_report)
	_slide("vc2", _sl_vc.bind("본사 연결 · 4명", ["본사 운영팀", "골목 지점", "물류 담당", "디자인 팀"]))
	_slide("vc7", _sl_vc.bind("지점 회의 · 4명", ["강촌 지점", "본사 운영팀", "골목 지점", "기계 정비"]))
	_slide("vc7b", _sl_vc.bind("자료 함께 보기 · 2명", ["본사 대표", "골목 지점"]))
	_slide("share", _sl_share)
	_slide("board", _sl_board)
	_slide("sched", _sl_sched)
	_slide("floor", _sl_floor)
	_slide("pan", _sl_list.bind("탕비실 이용 안내", "탕비실", ["컵은 씻어서 제자리에", "냉장고는 금요일에 비워요", "커피 원두는 아래 장에", "전자레인지는 덮개를 덮고"]))


func _sl_head(cv: Control, title: String, sub: String) -> void:
	cv.draw_rect(Rect2(0, 0, SW, SH), Color("#f8f7f3"))
	cv.draw_rect(Rect2(0, 0, 14, SH), S_ACC)
	cv.draw_string(Mk.font_b, Vector2(64, 104), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 50, S_INK)
	cv.draw_string(Mk.font_b, Vector2(66, 146), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, S_MUTED)
	cv.draw_line(Vector2(64, 172), Vector2(SW - 64, 172), S_LINE, 3.0)
	cv.draw_string(Mk.font_b, Vector2(64, SH - 34), "골목 뽑기방 운영팀", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, S_MUTED)
	cv.draw_string(Mk.font_b, Vector2(SW - 64 - 200, SH - 34), "3.5층 회의 구역", HORIZONTAL_ALIGNMENT_RIGHT, 200, 18, S_MUTED)


func _sl_list(cv: Control, title: String, sub: String, items: Array) -> void:
	_sl_head(cv, title, sub)
	var y := 228.0
	var step := minf(62.0, 300.0 / items.size())
	for i in items.size():
		cv.draw_circle(Vector2(84, y - 10), 17, S_ACC if i == 0 else Color("#e4e9f0"))
		cv.draw_string(Mk.font_b, Vector2(70, y - 1), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 28, 22, Color.WHITE if i == 0 else S_ACC)
		cv.draw_string(Mk.font_b, Vector2(118, y), str(items[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, S_INK)
		y += step


func _sl_report(cv: Control) -> void:
	_sl_head(cv, "분기 운영 보고", "손님 수 · 뽑기 · 고친 신고")
	var vals := [62.0, 74.0, 81.0, 96.0]
	var names := ["1분기", "2분기", "3분기", "4분기"]
	var bx := 96.0
	var base := 470.0
	cv.draw_line(Vector2(80, base), Vector2(560, base), S_INK, 2.0)
	for i in 4:
		var h := float(vals[i]) * 2.6
		cv.draw_rect(Rect2(bx + i * 116, base - h, 70, h), S_ACC if i == 3 else Color("#9fb9e0"))
		cv.draw_string(Mk.font_b, Vector2(bx + i * 116 - 10, base - h - 12), "%d" % int(vals[i] * 10), HORIZONTAL_ALIGNMENT_CENTER, 90, 22, S_INK)
		cv.draw_string(Mk.font_b, Vector2(bx + i * 116 - 10, base + 30), str(names[i]), HORIZONTAL_ALIGNMENT_CENTER, 90, 20, S_MUTED)
	var kp := [["이번 분기 손님", "960명", S_INK], ["뽑기 성공", "31%", Color("#2f8f5b")], ["고친 신고", "42건", Color("#c07a10")]]
	for i in 3:
		var r := Rect2(620, 200 + i * 96, 340, 80)
		cv.draw_rect(r, Color("#ffffff"))
		cv.draw_rect(r, S_LINE, false, 2.0)
		cv.draw_string(Mk.font_b, r.position + Vector2(20, 32), str(kp[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, S_MUTED)
		cv.draw_string(Mk.font_b, r.position + Vector2(20, 68), str(kp[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, kp[i][2])


func _sl_vc(cv: Control, title: String, names: Array) -> void:
	cv.draw_rect(Rect2(0, 0, SW, SH), Color("#0f1317"))
	cv.draw_string(Mk.font_b, Vector2(32, 44), "화상 회의 · " + title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#d7dee5"))
	cv.draw_circle(Vector2(SW - 140, 36), 7, Color("#e5484d"))
	cv.draw_string(Mk.font_b, Vector2(SW - 126, 44), "녹화 중  12:40", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#d7dee5"))
	var n := names.size()
	var cols := 2
	var rows := ceili(n / 2.0)
	var tw := (SW - 32 * 3) / 2.0
	var th := (SH - 80 - 32 * (rows + 1) - 50) / float(rows)
	var bg := [Color("#3a4656"), Color("#4a3f3a"), Color("#3c4a40"), Color("#463c4e")]
	var skin := [Color("#e0b899"), Color("#c99a78"), Color("#ecc7a8"), Color("#b98663")]
	var hair := [Color("#2a2420"), Color("#4a3426"), Color("#1c1c1e"), Color("#6b4a2e")]
	for i in n:
		var r := Rect2(32 + (i % cols) * (tw + 32), 72 + int(i / 2.0) * (th + 32), tw, th)
		cv.draw_rect(r, bg[i % 4])
		var c := r.get_center() + Vector2(0, th * 0.1)
		cv.draw_circle(c + Vector2(0, th * 0.42), th * 0.36, Color("#2b3138"))
		cv.draw_rect(Rect2(c.x - th * 0.36, c.y + th * 0.3, th * 0.72, th * 0.2), Color("#2b3138"))
		cv.draw_circle(c - Vector2(0, th * 0.04), th * 0.19, skin[i % 4])
		cv.draw_rect(Rect2(c.x - th * 0.19, c.y - th * 0.24, th * 0.38, th * 0.1), hair[i % 4])
		cv.draw_rect(Rect2(r.position.x, r.end.y - 34, r.size.x, 34), Color(0, 0, 0, 0.45))
		cv.draw_string(Mk.font_b, Vector2(r.position.x + 14, r.end.y - 10), str(names[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#f1f4f7"))
		if i == 0:
			cv.draw_rect(r, Color("#3ecf8e"), false, 4.0)
	var by := SH - 46.0
	for k in 4:
		cv.draw_circle(Vector2(SW / 2.0 - 96 + k * 64, by + 18), 20, Color("#e5484d") if k == 3 else Color("#2a3038"))
	cv.draw_string(Mk.font_b, Vector2(SW / 2.0 + 96 - 20, by + 26), "끝", HORIZONTAL_ALIGNMENT_CENTER, 40, 18, Color.WHITE)


func _sl_share(cv: Control) -> void:
	cv.draw_rect(Rect2(0, 0, SW, SH), Color("#2b3036"))
	cv.draw_rect(Rect2(0, 0, SW, 40), Color("#1d2126"))
	cv.draw_string(Mk.font_b, Vector2(20, 28), "화면 공유 · 운영 계획.문서", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#c9d1d8"))
	var page := Rect2(212, 58, 600, 500)
	cv.draw_rect(page, Color("#ffffff"))
	cv.draw_string(Mk.font_b, page.position + Vector2(48, 70), "다음 달 운영 계획", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, S_INK)
	var lines := ["1. 겨울 계절 메뉴 (오뎅 · 붕어빵)", "2. 2층 놀이방 기계 두 대 바꾸기", "3. 문화회관 공연 날 손님 안내", "4. 3.5층 회의실 예약 방법 알리기"]
	for i in lines.size():
		cv.draw_string(Mk.font_b, page.position + Vector2(48, 140 + i * 50), str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, S_INK)
	for i in 5:
		cv.draw_rect(Rect2(page.position.x + 48, page.position.y + 360 + i * 22, 500 - (i % 3) * 90, 8), Color("#e3e6ea"))


func _sl_board(cv: Control) -> void:
	_sl_head(cv, "할 일 판", "프로젝트실 · 이번 주")
	var cols := [["할 일", ["새 기계 배선", "인형 주문", "간판 등 교체"]], ["하는 중", ["3.5층 회의실 정리", "카메라 더 달기"]], ["끝", ["문화회관 공연", "골목 눈 치우기", "냉장고 청소"]]]
	var cc := [Color("#f5d76e"), Color("#9fd3e8"), Color("#b9e0a5")]
	for i in 3:
		var x := 64.0 + i * 310
		cv.draw_string(Mk.font_b, Vector2(x, 222), str(cols[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, S_INK)
		var items: Array = cols[i][1]
		for j in items.size():
			var r := Rect2(x, 244 + j * 86, 280, 70)
			cv.draw_rect(r, cc[i])
			cv.draw_string(Mk.font_b, r.position + Vector2(16, 44), str(items[j]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, S_INK)


func _sl_sched(cv: Control) -> void:
	_sl_head(cv, "오늘 회의실 예약", "3.5층 · 시간 · 방 · 회의")
	var rows := [["09:30", "제1회의실", "주간 운영 회의"], ["10:00", "세미나실", "새 운영진 안전 교육"], ["11:00", "회의실 3", "손님 맞이 회의"], ["13:30", "대회의실", "분기 운영 회의"],
		["14:00", "회의실 7", "지점 화상 회의"], ["15:30", "회의실 4", "아이디어 모으기"], ["16:00", "회의실 6", "1:1 면담"]]
	for i in rows.size():
		var y := 214.0 + i * 44
		if i % 2 == 0:
			cv.draw_rect(Rect2(64, y - 30, SW - 128, 44), Color("#eef0f2"))
		cv.draw_string(Mk.font_b, Vector2(84, y), str(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, S_ACC)
		cv.draw_string(Mk.font_b, Vector2(220, y), str(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, S_INK)
		cv.draw_string(Mk.font_b, Vector2(430, y), str(rows[i][2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, S_MUTED)


func _sl_floor(cv: Control) -> void:
	_sl_head(cv, "3.5층 도면", "회의 구역 · 위쪽이 북쪽")
	var ox := 72.0
	var oy := 196.0
	var k := (SW - 144.0) / (X1 - X0)
	var kz := 300.0 / (ZS - ZN)
	cv.draw_rect(Rect2(ox, oy + (CN - ZN) * kz, (X1 - X0) * k, (CS - CN) * kz), Color("#e9e2d6"))
	for r: Array in ROOMS:
		var z0 := ZN if int(r[4]) < 0 else CS
		var z1 := CN if int(r[4]) < 0 else ZS
		var rr := Rect2(ox + (float(r[2]) - X0) * k, oy + (z0 - ZN) * kz, (float(r[3]) - float(r[2])) * k, (z1 - z0) * kz)
		cv.draw_rect(rr, Color("#ffffff"))
		cv.draw_rect(rr, S_INK, false, 2.0)
		cv.draw_string(Mk.font_b, Vector2(rr.position.x, rr.get_center().y + 7), str(r[1]), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 15 if rr.size.x < 70 else 18, S_INK)
	cv.draw_string(Mk.font_b, Vector2(ox + 6, oy + (1.55 - ZN) * kz + 6), "← 상황실", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, S_MUTED)


## 1.26.2: 층 안내도 (복도 남쪽 벽, GUIDE_X). 보는 사람이 남쪽을 보고 서므로 남쪽이 위, 동쪽이 왼쪽 (실제 자리와 같은 비율).
## 방마다 지금 회의 중인지, 문과 여는 쪽, 지금 있는 곳, 소화기 · 정수기, 3.5층 홀로 나가는 문.
const GK := 19.0
const GOX := 92.0
const GOY := 108.0


func _gu(x: float) -> float:
	return GOX + (X1 - x) * GK


func _gv(z: float) -> float:
	return GOY + (ZS - z) * GK


func _sl_guide(cv: Control) -> void:
	var ink := Color("#23262b")
	var red := Color("#d63a3a")
	var green := Color("#2a9d5c")
	var cor := Color("#e9e2d6")
	cv.draw_rect(Rect2(0, 0, SW, SH), Color("#f6f4ef"))
	cv.draw_rect(Rect2(0, 0, SW, 84), ink)
	cv.draw_rect(Rect2(0, 84, SW, 4), Color("#b08d4a"))
	cv.draw_string(Mk.font_b, Vector2(40, 57), "3.5층 회의 구역", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("#f1e6cf"))
	cv.draw_string(Mk.font_b, Vector2(SW - 440, 55), "층 안내 · 지금 보는 쪽이 위 (남쪽)", HORIZONTAL_ALIGNMENT_RIGHT, 400, 20, Color("#c9c3b6"))
	var mw := (X1 - X0) * GK
	var mh := (ZS - ZN) * GK
	cv.draw_rect(Rect2(GOX, GOY, mw, mh), Color("#ffffff"))
	# 복도
	cv.draw_rect(Rect2(GOX, _gv(CS), mw, (CS - CN) * GK), cor)
	# 방: 바탕 (회의 중이면 붉게), 테두리, 이름과 지금 상태
	for r: Array in ROOMS:
		var key := str(r[0])
		var d: Dictionary = R[key]
		var side := int(r[4])
		var z0 := ZN if side < 0 else CS
		var z1 := CN if side < 0 else ZS
		var rr := Rect2(_gu(float(r[3])), _gv(z1), (float(r[3]) - float(r[2])) * GK, (z1 - z0) * GK)
		var busy := bool(d.get("busy", false))
		var fill := Color("#fde3e1") if busy else (Color("#ebe8e2") if key == "st" else (Color("#eaf1e6") if key == "pan" else Color("#ffffff")))
		cv.draw_rect(rr, fill)
		cv.draw_rect(rr, ink, false, 2.0)
		var narrow := rr.size.x < 90.0
		var cy := rr.get_center().y
		cv.draw_string(Mk.font_b, Vector2(rr.position.x, cy - 2), str(r[1]), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 15 if narrow else 18, ink)
		var st := "회의 중" if busy else "비어 있음"
		cv.draw_circle(Vector2(rr.get_center().x - (24.0 if narrow else 30.0), cy + 17), 4.5, red if busy else green)
		cv.draw_string(Mk.font_b, Vector2(rr.position.x + 10, cy + 22), st, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x - 4, 13 if narrow else 14, red if busy else green)
		# 복도 쪽 벽: 제2회의실은 유리 (파란 두 줄)
		var vw := _gv(CN) if side < 0 else _gv(CS)
		if key == "m2":
			cv.draw_line(Vector2(rr.position.x, vw - 2), Vector2(rr.end.x, vw - 2), Color("#8fb3cf"), 2.0)
			cv.draw_line(Vector2(rr.position.x, vw + 2), Vector2(rr.end.x, vw + 2), Color("#8fb3cf"), 2.0)
		# 문: 벽을 끊고, 문짝과 여는 쪽 (방 안으로)
		for dr: Array in r[5]:
			var dx := float(dr[0])
			var w := float(dr[1])
			var hinge := dx if float(dr[3]) < 0.0 else dx + w
			cv.draw_rect(Rect2(_gu(dx + w), vw - 3, w * GK, 6), cor)
			var su := -1.0 if float(dr[3]) < 0.0 else 1.0
			var dv := 1.0 if side < 0 else -1.0
			var c := Vector2(_gu(hinge), vw)
			var aw := 0.0 if su > 0.0 else PI
			var ar := PI / 2.0 * dv
			if su < 0.0 and dv < 0.0:
				ar = 1.5 * PI
			cv.draw_arc(c, w * GK, minf(aw, ar), maxf(aw, ar), 12, S_MUTED, 1.2)
			cv.draw_line(c, c + Vector2(0, dv * w * GK), ink, 2.0)
	cv.draw_rect(Rect2(GOX, GOY, mw, mh), ink, false, 3.0)
	# 3.5층 홀로 나가는 문 (서쪽 끝 = 오른쪽)
	var ev := _gv(1.55)
	cv.draw_rect(Rect2(GOX + mw - 2, _gv(2.2), 5, 1.3 * GK), cor)
	cv.draw_rect(Rect2(GOX + mw + 10, ev - 16, 150, 32), Color("#1fa356"))
	cv.draw_string(Mk.font_b, Vector2(GOX + mw + 10, ev + 6), "3.5층 홀 · 나가는 곳 →", HORIZONTAL_ALIGNMENT_CENTER, 150, 14, Color("#ffffff"))
	# 소화기 · 정수기
	for x: float in [30.0, 42.8]:
		cv.draw_rect(Rect2(_gu(x) - 5, _gv(CN + 0.05) - 11, 10, 10), red)
	cv.draw_circle(Vector2(_gu(X1 - 0.22), ev), 6.0, Color("#2f6fd0"))
	# 지금 있는 곳
	var me := Vector2(_gu(GUIDE_X), _gv(CS - 0.35))
	cv.draw_circle(me, 10.0, Color("#ffffff"))
	cv.draw_circle(me, 7.5, red)
	cv.draw_string(Mk.font_b, me + Vector2(-130, 26), "지금 있는 곳", HORIZONTAL_ALIGNMENT_RIGHT, 118, 15, red)
	# 방위 (북쪽이 아래)
	var np := Vector2(GOX + mw + 85, GOY + mh - 40)
	cv.draw_circle(np, 22.0, Color("#ffffff"))
	cv.draw_arc(np, 22.0, 0.0, TAU, 32, ink, 1.5)
	cv.draw_colored_polygon(PackedVector2Array([np + Vector2(-7, -6), np + Vector2(7, -6), np + Vector2(0, 14)]), ink)
	cv.draw_string(Mk.font_b, np + Vector2(-20, 42), "북", HORIZONTAL_ALIGNMENT_CENTER, 40, 15, ink)
	# 보기
	var ly := GOY + mh + 40.0
	var lx := GOX
	cv.draw_circle(Vector2(lx + 7, ly - 6), 7.0, red)
	cv.draw_string(Mk.font_b, Vector2(lx + 20, ly), "지금 있는 곳", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	lx += 140.0
	cv.draw_rect(Rect2(lx, ly - 18, 22, 16), Color("#fde3e1"))
	cv.draw_rect(Rect2(lx, ly - 18, 22, 16), ink, false, 1.5)
	cv.draw_string(Mk.font_b, Vector2(lx + 30, ly), "회의 중", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	lx += 110.0
	cv.draw_rect(Rect2(lx, ly - 18, 22, 16), Color("#ffffff"))
	cv.draw_rect(Rect2(lx, ly - 18, 22, 16), ink, false, 1.5)
	cv.draw_string(Mk.font_b, Vector2(lx + 30, ly), "비어 있음", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	lx += 125.0
	cv.draw_rect(Rect2(lx, ly - 16, 12, 12), red)
	cv.draw_string(Mk.font_b, Vector2(lx + 20, ly), "소화기", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	lx += 95.0
	cv.draw_circle(Vector2(lx + 6, ly - 6), 6.0, Color("#2f6fd0"))
	cv.draw_string(Mk.font_b, Vector2(lx + 20, ly), "정수기", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	cv.draw_string(Mk.font_b, Vector2(SW - 440, ly), "나갈 때 불과 화면을 꺼 주세요", HORIZONTAL_ALIGNMENT_RIGHT, 400, 16, S_MUTED)
	cv.draw_string(Mk.font_b, Vector2(SW - 440, ly + 28), "방 안 스위치 옆 '회의 표시'로 바꿀 수 있어요", HORIZONTAL_ALIGNMENT_RIGHT, 400, 14, S_MUTED)


# --- 쓰기 (fx) ----------------------------------------------------------------------------------------------

## 방 불 스위치 (첫 문 손잡이 쪽, 방 안 벽)
func _switch(d: Dictionary) -> void:
	var dr: Array = (d.doors as Array)[0]
	var side: int = d.side
	var hx := float(dr[0]) + float(dr[1]) + 0.24 if float(dr[3]) < 0.0 else float(dr[0]) - 0.24
	var zf := CN - 0.05 if side < 0 else CS + 0.05
	var yaw := 180.0 if side < 0 else 0.0
	var at := Vector3(hx, LOFT + 1.15, zf)
	if str(d.key) == "m2":
		at = Vector3(20.5, LOFT + 1.15, 0.3)
		yaw = 90.0
	var q := _on_wall(d.n, at, yaw)
	Mk.box(q, Vector3(0.09, 0.13, 0.01), Vector3(0, 0, 0.005), Mk.mat(Color("#f3f2ee"), 0.4))
	for k in 2:
		Mk.box(q, Vector3(0.032, 0.07, 0.008), Vector3(-0.019 + k * 0.038, 0, 0.012), Mk.mat(Color("#e8e7e2"), 0.35))
	var dv := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	fl._usable("fx:w35:lt:" + str(d.key), Vector3(0.12, 0.16, 0.05), P(at + dv * 0.025), yaw)
	# 1.26.2: 스위치 옆 '회의 중 · 비어 있음' 제어기 (문에서 먼 쪽). 누를 때마다 문 밖 예약 화면과 층 안내도의 이 방 표시가 바뀐다
	var off := Vector3(0, 0, -0.16) if str(d.key) == "m2" else Vector3((1.0 if float(dr[3]) < 0.0 else -1.0) * 0.16, 0, 0)
	var ca := at + off
	var cq := _on_wall(d.n, ca, yaw)
	Mk.box(cq, Vector3(0.12, 0.14, 0.01), Vector3(0, 0, 0.005), Mk.mat(Color("#f3f2ee"), 0.4))
	Mk.box(cq, Vector3(0.1, 0.048, 0.004), Vector3(0, 0.03, 0.012), Mk.mat(Color("#0d0f12"), 0.12, 0.3))
	Mk.cyl(cq, 0.017, 0.008, Vector3(0, -0.033, 0.014), Mk.mat(Color("#e8e7e2"), 0.35), Vector3(90, 0, 0), -1.0, 18)
	var ct := _on_wall(live, ca, yaw)
	var cm := Mk.glow(Color("#2fbf71"), 1.4).duplicate() as StandardMaterial3D
	Mk.box(ct, Vector3(0.09, 0.004, 0.002), Vector3(0, 0.047, 0.0151), cm)
	var cl := fl._text(ct, "비어 있음", Vector3(0, 0.026, 0.0145), 24, Color("#dff5e8"), Mk.font_b, 0.0006)
	cl.shaded = false
	Mk.cyl(ct, 0.006, 0.002, Vector3(0, -0.033, 0.0185), cm, Vector3(90, 0, 0), -1.0, 12)
	fl._text(ct, "회의 표시", Vector3(0, -0.06, 0.0105), 20, Color("#6b6f75"), Mk.font_b, 0.0006)
	d.ctl = cl
	d.ctl_m = cm
	fl._usable("fx:w35:occ:" + str(d.key), Vector3(0.13, 0.16, 0.05), P(ca + dv * 0.025), yaw)
	_apply(d)


func _apply(d: Dictionary) -> void:
	var on: bool = bool(d.on) and mains
	var lm: StandardMaterial3D = d.lamp
	lm.emission_enabled = on
	lm.albedo_color = Color("#fff6e6") if on else Color("#bdbab2")
	if d.has("wash"):
		(d.wash as StandardMaterial3D).emission_enabled = on
	for l: Light3D in d.lights:
		l.visible = on


## 상황실 스위치나 EPS실 차단기 (control._apply_lights가 부른다)
func set_mains(on: bool) -> void:
	if on == mains:
		return
	mains = on
	_cor_lamp.emission_enabled = on
	for l: Light3D in _cor_lights:
		l.visible = on
	for k: String in R:
		_apply(R[k])
	for id: String in disp:
		_show(id)


func _cam(cname: String) -> int:
	for i in ControlRoom.CAMS.size():
		if str(ControlRoom.CAMS[i][0]) == cname:
			return i
	return 0


var _wx_m: StandardMaterial3D


func _page_mat(pg: String) -> Material:
	if pg.begins_with("s:"):
		return slides.get(pg.substr(2), _black)
	if pg == "w":
		if _wx_m == null:
			var vp: SubViewport = cr._wx_vp
			_wx_m = StandardMaterial3D.new()
			_wx_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			if vp != null:
				_wx_m.albedo_texture = vp.get_texture()
		return _wx_m
	return _black


func _page_name(pg: String) -> String:
	if pg.begins_with("c:"):
		return "CCTV · " + str(ControlRoom.CAMS[int(pg.substr(2))][0])
	match pg:
		"w":
			return "날씨"
		"s:rep":
			return "운영 보고"
		"s:share":
			return "공유 화면"
		"s:board":
			return "할 일 판"
		"s:sched":
			return "오늘 예약"
		"s:floor":
			return "3.5층 도면"
		"s:pan":
			return "탕비실 안내"
	if pg.begins_with("s:vc"):
		return "화상 회의"
	return "회의 자료"


## 화면을 지금 상태대로: 꺼짐 · 그림 · CCTV. 프로젝터는 스크린이 다 내려오면 스크린에, 올라가 있으면 벽에 비친다
func _show(id: String) -> void:
	var s: Dictionary = disp[id]
	var i: int = s.i
	var on := i > 0 and mains
	var flat: MeshInstance3D = s.flat
	var lv: MeshInstance3D = s.live
	var st: MeshInstance3D = s.still
	var pg := str((s.pages as Array)[i - 1]) if i > 0 else ""
	if bool(s.pj):
		var p: Dictionary = pjs[id]
		var down := float(p.s) > 0.985
		for m: MeshInstance3D in [flat, lv, st]:
			m.position.z = 0.1245 if down else 0.046
		(p.beam as Node3D).visible = on
		(p.spot as Light3D).visible = on
		var lens: StandardMaterial3D = p.lens
		lens.emission_enabled = on
		lens.emission = Color(0.85, 0.9, 1.0)
		lens.emission_energy_multiplier = 2.5
	var feed := on and pg.begins_with("c:")
	flat.visible = (on and not feed) or (not bool(s.pj) and not feed)
	flat.material_override = _page_mat(pg) if on else _black
	lv.visible = feed
	st.visible = feed
	if feed:
		lv.material_override = cr._mat_for(int(pg.substr(2)))
	if s.has("led"):
		var led: StandardMaterial3D = s.led
		var c := Color("#7fe3a0") if on else Color("#ff3b30")
		led.albedo_color = c
		led.emission = c
	_busy(str(s.room))


## 방이 회의 중인지: 방 안 제어기로 정한 것(manual 0 · 1)이 있으면 그것, 아니면 켜 둔 화면이 있는지.
## 화면이 바뀌면 (manual -1) 제어기로 정한 것은 지우고 화면을 따른다. 문 밖 예약 화면 · 제어기 화면 · 층 안내도를 함께 바꾼다.
func _busy(key: String, manual := -1) -> void:
	var d: Dictionary = R[key]
	if manual >= 0:
		d.manual = manual == 1
	else:
		d.erase("manual")
	var b := false
	if d.has("manual"):
		b = bool(d.manual)
	else:
		for id: String in disp:
			if str(disp[id].room) == key and int(disp[id].i) > 0:
				b = true
	d.busy = b
	var c := Color("#e5484d") if b else Color("#2fbf71")
	for pr: Array in [[d.get("sign"), d.get("sign_m")], [d.get("ctl"), d.get("ctl_m")]]:
		var sl: Label3D = pr[0]
		if sl == null:
			continue
		sl.text = "회의 중" if b else "비어 있음"
		sl.modulate = Color("#ffe3e3") if b else Color("#dff5e8")
		var sm: StandardMaterial3D = pr[1]
		sm.albedo_color = c
		sm.emission = c
	_redraw("guide")


func fx_prompt(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := p[3] if p.size() > 3 else ""
	match act:
		"lt":
			return ("%s 불 끄기" if bool(R[arg].on) else "%s 불 켜기") % str(R[arg].name)
		"occ":
			return "문 밖 표시를 '비어 있음'으로 바꾸기" if bool(R[arg].busy) else "문 밖 표시를 '회의 중'으로 바꾸기"
		"tv", "pj":
			var s: Dictionary = disp[arg]
			var i: int = s.i
			var pages: Array = s.pages
			var what := "프로젝터" if bool(s.pj) else "화면"
			if not mains:
				return "전기가 끊겨 있어요"
			if i == 0:
				return "%s 켜기 · %s" % [what, _page_name(str(pages[0]))]
			if i >= pages.size():
				return "%s 끄기" % what
			return "다음 화면 · %s" % _page_name(str(pages[i]))
		"scr":
			return "스크린 올리기" if float(pjs[arg].to) > 0.5 else "스크린 내리기"
		"wb":
			return "화이트보드 지우기" if bool(wbs[arg].on) else "화이트보드에 회의 내용 쓰기"
		"cab":
			var c: Dictionary = cabs[arg]
			return ("%s 닫기" if bool(c.open) else "%s 열기") % str(c.name)
		"lamp":
			return "스탠드 끄기" if bool(lamps2[arg].on) else "스탠드 켜기"
		"mic":
			return "탁자 마이크 끄기" if bool(mics.on) else "탁자 마이크 켜기"
		"coffee":
			return "커피 내리는 중…" if _coffee_t > 0.0 else "커피 내리기"
		"micro":
			return "데우는 중… %d초" % ceili(_micro_t) if _micro_t > 0.0 else "전자레인지 돌리기 (20초)"
		"sink":
			return "물 잠그기" if _sink_on else "물 틀기"
		"kettle":
			return "물 끓는 중…" if _kettle_t > 0.0 else "전기 주전자 켜기"
		"ladder":
			return "사다리 옆 칸으로 밀기"
		"dr":
			return "서랍 닫기" if bool(drawers[int(arg)].open) else "서랍 열기 · %s" % str(drawers[int(arg)].name)
	return ""


func fx_use(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := p[3] if p.size() > 3 else ""
	match act:
		"occ":
			var od: Dictionary = R[arg]
			_busy(arg, 0 if bool(od.busy) else 1)
			Sfx.play("tap", -4.0, 1.25 if bool(od.busy) else 0.9)
			return "%s 문 밖에 '회의 중'을 띄웠어요" % str(od.name) if bool(od.busy) else "%s 문 밖 표시를 '비어 있음'으로 바꿨어요" % str(od.name)
		"lt":
			var d: Dictionary = R[arg]
			d.on = not bool(d.on)
			_apply(d)
			Sfx.play("click")
			if not mains:
				return "스위치를 켰지만 3층 전기가 끊겨 있어요"
		"tv", "pj":
			if not mains:
				Sfx.play("click", -6.0)
				return "3층 전기가 끊겨 있어요. EPS실 차단기를 확인해 주세요"
			var s: Dictionary = disp[arg]
			s.i = (int(s.i) + 1) % ((s.pages as Array).size() + 1)
			Sfx.play("tap", -4.0, 0.9 if int(s.i) == 0 else 1.1)
			_show(arg)
			if bool(s.pj) and int(s.i) == 1 and float(pjs[arg].to) < 0.5:
				return "프로젝터를 켰어요. 스크린을 내리면 스크린에 비쳐요"
		"scr":
			var pj: Dictionary = pjs[arg]
			pj.to = 0.03 if float(pj.to) > 0.5 else 1.0
			Sfx.play("dryer", -16.0, 1.45)
			Sfx.play("servo", -10.0, 0.5)
		"wb":
			var w: Dictionary = wbs[arg]
			w.on = not bool(w.on)
			(w.g as Node3D).visible = bool(w.on)
			Sfx.play("rustle", -6.0, 1.3)
		"cab":
			_cab_toggle(arg)
		"lamp":
			var l: Dictionary = lamps2[arg]
			l.on = not bool(l.on)
			(l.mat as StandardMaterial3D).emission_enabled = bool(l.on)
			(l.light as Light3D).visible = bool(l.on)
			Sfx.play("lamp")
		"mic":
			mics.on = not bool(mics.on)
			var mm: StandardMaterial3D = mics.mat
			var c := Color("#ff3b30") if bool(mics.on) else Color("#3a3d42")
			mm.albedo_color = c
			mm.emission_enabled = bool(mics.on)
			mm.emission = c
			Sfx.play("tap", -2.0, 1.4)
			return "탁자 마이크를 켰어요. 말하는 자리에 빨간 불이 들어와요" if bool(mics.on) else ""
		"coffee":
			return _coffee()
		"micro":
			return _micro()
		"sink":
			_sink_on = not _sink_on
			(_sink_n as Node3D).visible = _sink_on
			Sfx.play("flush" if _sink_on else "tap", -14.0, 1.6)
		"kettle":
			return _kettle()
		"ladder":
			_ladder_next()
		"dr":
			_drawer(int(arg))
	return ""


func _cab_toggle(id: String) -> void:
	var c: Dictionary = cabs[id]
	c.open = not bool(c.open)
	var leaves: Array = c.leaves
	var ang: Array = c.ang
	var tw := create_tween().set_parallel(true)
	for i in leaves.size():
		var to: float = float(ang[i]) + ((float(c.get("swing", 100.0)) * (-1.0 if i % 2 == 0 else 1.0)) if bool(c.open) else 0.0)
		if c.has("sides"):
			to = float(ang[i]) + (float((c.sides as Array)[i]) * float(c.get("swing", 100.0)) if bool(c.open) else 0.0)
		tw.tween_property(leaves[i], "rotation_degrees:y", to, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	Sfx.play("door" if bool(c.open) else "clunk", -10.0, 1.6 if bool(c.open) else 1.2)


# --- 움직이는 것 ------------------------------------------------------------------------------------------

var lamps2 := {}
var mics := {"on": false}
var drawers: Array = []
var _coffee_t := 0.0
var _cf := {}
var _micro_t := 0.0
var _mw := {}
var _sink_on := false
var _sink_n: Node3D
var _kettle_t := 0.0
var _kt := {}
var _lad := {}


func _pj_apply(key: String) -> void:
	var p: Dictionary = pjs[key]
	var s: float = p.s
	var sh: float = p.sh
	var roll: Node3D = p.roll
	roll.scale = Vector3(1, maxf(0.001, s * sh), 1)
	(p.hem as Node3D).position = Vector3(0, float(p.ytop) - s * sh - 0.0175, 0.12)


func tick(dt: float) -> void:
	_t += dt
	for key: String in pjs:
		var p: Dictionary = pjs[key]
		var s: float = p.s
		var to: float = p.to
		if absf(s - to) > 0.0001:
			var was_down := s > 0.985
			s = move_toward(s, to, dt * 0.4)
			p.s = s
			_pj_apply(key)
			if (s > 0.985) != was_down or absf(s - to) < 0.0001:
				_show(key)
				if absf(s - to) < 0.0001:
					Sfx.play("clunk", -14.0, 1.4)
	if _coffee_t > 0.0:
		_coffee_t -= dt
		_coffee_tick()
	if _micro_t > 0.0:
		_micro_t -= dt
		(_mw.plate as Node3D).rotation.y += dt * 1.2
		if _micro_t <= 0.0:
			(_mw.light as StandardMaterial3D).emission_enabled = false
			Sfx.play("lift_ding", -4.0, 1.3)
	if _kettle_t > 0.0:
		_kettle_t -= dt
		(_kt.steam as Node3D).visible = _kettle_t < 3.0
		if _kettle_t <= 0.0:
			(_kt.steam as Node3D).visible = false
			(_kt.led as StandardMaterial3D).emission_enabled = false
			Sfx.play("tick", -2.0, 0.7)
	if _sink_on and _sink_n != null:
		_sink_n.scale.x = 1.0 + 0.06 * sin(_t * 31.0)


# --- 부품: 탁자 · 책 · 매단 등 -----------------------------------------------------------------------------

## 탁자: c 가운데 (바닥), l (x) × w (z), 상판 재질, 다리 ("post" 네 기둥 · "panel" 양 끝 판 · "pedestal" 가운데 받침), 높이 h, 돌림 rot (도)
func _table(n: Node3D, c: Vector3, l: float, w: float, top: Material, legs := "post", h := 0.74, rot := 0.0) -> Node3D:
	var q := Node3D.new()
	q.position = c
	q.rotation_degrees.y = rot
	n.add_child(q)
	var metal := Mk.mat(Color("#2b2e33"), 0.4, 0.5)
	Mk.soft(q, Vector3(l, 0.04, w), Vector3(0, h - 0.02, 0), top, 0.008)
	Mk.box(q, Vector3(l - 0.14, 0.05, w - 0.14), Vector3(0, h - 0.065, 0), metal)
	match legs:
		"panel":
			for e: float in [-1.0, 1.0]:
				Mk.box(q, Vector3(0.05, h - 0.04, w - 0.16), Vector3(e * (l / 2.0 - 0.16), (h - 0.04) / 2.0, 0), top)
				Mk.box(q, Vector3(0.09, 0.015, w - 0.1), Vector3(e * (l / 2.0 - 0.16), 0.0075, 0), metal)
		"pedestal":
			Mk.cyl(q, 0.055, h - 0.06, Vector3(0, (h - 0.06) / 2.0 + 0.02, 0), metal, Vector3.ZERO, -1.0, 18)
			Mk.cyl(q, minf(l, w) * 0.34, 0.025, Vector3(0, 0.0125, 0), metal, Vector3.ZERO, minf(l, w) * 0.3, 32)
		_:
			for ex: float in [-1.0, 1.0]:
				for ez: float in [-1.0, 1.0]:
					Mk.box(q, Vector3(0.045, h - 0.04, 0.045), Vector3(ex * (l / 2.0 - 0.09), (h - 0.04) / 2.0, ez * (w / 2.0 - 0.09)), metal)
	fl._block(Vector3(l, h, w), P(c + Vector3(0, h / 2.0, 0)), rot)
	return q


## 책 한 칸: 왼쪽 아래 앞 점 a에서 x로 L만큼, 깊이 dep (뒤는 -z), 높이 hh까지. 가끔 비우거나 눕히거나 장식을 둔다
func _books(n: Node3D, a: Vector3, L: float, dep: float, hh: float) -> void:
	var cols := [Color("#6b2f2a"), Color("#2f4b6e"), Color("#3f5f45"), Color("#c9b48a"), Color("#262a30"), Color("#8a6a3a"), Color("#e8e2d4"), Color("#7a3d52"), Color("#4c5a68")]
	var x := 0.03
	var mode := _rng.randi() % 7
	if mode == 0:
		Mk.cyl(n, 0.07, 0.22, a + Vector3(L * 0.3, 0.11, -dep / 2.0), Mk.mat(Color("#d8d2c4"), 0.3), Vector3.ZERO, 0.05, 18)
		Mk.box(n, Vector3(0.24, 0.07, 0.2), a + Vector3(L * 0.7, 0.035, -dep / 2.0), Mk.mat(Color("#3a3d42"), 0.5))
		Mk.box(n, Vector3(0.22, 0.05, 0.18), a + Vector3(L * 0.7, 0.095, -dep / 2.0), Mk.mat(Color("#8b2f2a"), 0.5))
		return
	while x < L - 0.06:
		if mode == 1 and x > L * 0.55:
			for k in 4:
				Mk.box(n, Vector3(0.22, 0.035, 0.16), a + Vector3(x + 0.12, 0.0175 + k * 0.036, -dep / 2.0), Mk.mat(cols[_rng.randi() % cols.size()], 0.75))
			return
		var bw := _rng.randf_range(0.022, 0.05)
		var bh := minf(hh - 0.02, _rng.randf_range(0.2, 0.3))
		var bd := minf(dep - 0.04, _rng.randf_range(0.15, 0.22))
		var col: Color = cols[_rng.randi() % cols.size()]
		Mk.box(n, Vector3(bw, bh, bd), a + Vector3(x + bw / 2.0, bh / 2.0, -0.02 - bd / 2.0), Mk.mat(col, 0.78))
		x += bw + 0.002
		if _rng.randf() < 0.05:
			x += 0.06


## 둥근 갓 매단 등: c 갓 아래 가운데 (방 높이), 반지름 r
func _drum(d: Dictionary, c: Vector3, r := 0.3) -> void:
	var n: Node3D = d.n
	var shade := Mk.fabric(Color("#e9e1d2"))
	# 1.26.2: 갓은 속이 빈 천 띠, 위아래 황동 테는 고리, 밑은 빛나는 확산판 (전에는 갓 · 테가 꽉 찬 원판이라 밑면이 한 높이에서 겹쳐 부채꼴로 깜빡였다)
	Mk.part(n, Annex.ring_mesh(r, r, 0.006, 0.216, 36), c + Vector3(0, 0.12, 0), shade)
	Mk.cyl(n, r - 0.01, 0.004, c + Vector3(0, 0.004, 0), d.lamp, Vector3.ZERO, -1.0, 36)
	Mk.part(n, Annex.ring_mesh(r + 0.004, r + 0.004, 0.012, 0.012, 36), c + Vector3(0, 0.006, 0), Lux.brass())
	Mk.part(n, Annex.ring_mesh(r + 0.004, r + 0.004, 0.012, 0.012, 36), c + Vector3(0, 0.234, 0), Lux.brass())
	# 위 안쪽: 전구 받침 십자 (위에서 들여다봐도 빈 통이 아니게)
	for k in 2:
		Mk.box(n, Vector3(2.0 * r - 0.02, 0.008, 0.012), c + Vector3(0, 0.226, 0), Lux.brass(), Vector3(0, 90.0 * k, 0))
	Mk.cyl(n, 0.03, 0.05, c + Vector3(0, 0.2, 0), Mk.mat(Color("#2a2b2e"), 0.4), Vector3.ZERO, -1.0, 14)
	Mk.cyl(n, 0.002, TOP - c.y - 0.24, c + Vector3(0, 0.24 + (TOP - c.y - 0.24) / 2.0, 0), Mk.mat(Color("#2a2b2e"), 0.4), Vector3.ZERO, -1.0, 6)
	Mk.cyl(n, 0.05, 0.02, Vector3(c.x, TOP - 0.01, c.z), Lux.brass(), Vector3.ZERO, -1.0, 18)


## 벽 시계 (벽면 위 c, yaw)
func _clock(n: Node3D, c: Vector3, yaw: float) -> void:
	var q := _on_wall(n, c, yaw)
	Mk.cyl(q, 0.17, 0.04, Vector3(0, 0, 0.02), Lux.walnut_dark(), Vector3(90, 0, 0), -1.0, 36)
	Mk.cyl(q, 0.15, 0.004, Vector3(0, 0, 0.041), Mk.mat(Color("#f4f1ea"), 0.6), Vector3(90, 0, 0), -1.0, 36)
	for k in 12:
		var a := TAU * k / 12.0
		Mk.box(q, Vector3(0.008, 0.024 if k % 3 == 0 else 0.012, 0.002), Vector3(sin(a) * 0.13, cos(a) * 0.13, 0.044), Mk.mat(Color("#1d1e21"), 0.5), Vector3(0, 0, -rad_to_deg(a)))
	Mk.box(q, Vector3(0.008, 0.08, 0.002), Vector3(0.02, 0.03, 0.046), Mk.mat(Color("#1d1e21"), 0.5), Vector3(0, 0, -40))
	Mk.box(q, Vector3(0.005, 0.11, 0.002), Vector3(-0.045, -0.02, 0.048), Mk.mat(Color("#1d1e21"), 0.5), Vector3(0, 0, -112))


## 그 방 CCTV를 보는 화면 이름
func _cam_pg(room_name: String) -> String:
	return "c:%d" % _cam("3.5층 " + room_name)


## 회의용 물병과 잔 (쟁반 위). c: 쟁반 가운데 (위 면)
func _carafe(n: Node3D, c: Vector3) -> void:
	Mk.box(n, Vector3(0.38, 0.012, 0.24), c + Vector3(0, 0.006, 0), Lux.walnut_dark())
	var gl := Mk.glass(Color(0.85, 0.92, 0.95, 0.3))
	Mk.cyl(n, 0.045, 0.24, c + Vector3(-0.11, 0.132, 0), gl, Vector3.ZERO, 0.035, 18)
	Mk.cyl(n, 0.04, 0.14, c + Vector3(-0.11, 0.08, 0), Mk.glass(Color(0.75, 0.88, 0.95, 0.45)), Vector3.ZERO, -1.0, 18)
	for k in 4:
		Mk.cyl(n, 0.03, 0.1, c + Vector3(0.0 + (k % 2) * 0.08, 0.062, -0.05 + int(k / 2.0) * 0.1), gl, Vector3.ZERO, 0.026, 14)


# --- 북쪽 방 --------------------------------------------------------------------------------------------

func _m1() -> void:
	var d: Dictionary = R["m1"]
	var n: Node3D = d.n
	var c := _v(16.6, -4.3)
	var a := 2.0
	var b := 1.25
	var top := Lux.walnut()
	# 고리 탁자: 호두나무 상판, 짙은 아래 띠, 판 다리 여섯, 가운데 빈 곳의 낮은 화단
	Mk.part(n, Annex.ring_mesh(a, b, 0.72, 0.045), c + Vector3(0, 0.7175, 0), top)
	Mk.part(n, Annex.ring_mesh(a - 0.07, b - 0.07, 0.58, 0.06), c + Vector3(0, 0.665, 0), Mk.mat(Color("#1d1e21"), 0.5, 0.3))
	for k in 6:
		var t := deg_to_rad(30.0 + k * 60.0)
		var p := Vector3(cos(t) * (a - 0.36), 0, sin(t) * (b - 0.36))
		var nn := Vector3(cos(t) / a, 0, sin(t) / b).normalized()
		Mk.box(n, Vector3(0.04, 0.64, 0.46), c + p + Vector3(0, 0.32, 0), top, Vector3(0, rad_to_deg(atan2(nn.x, nn.z)), 0))
	Mk.box(n, Vector3(2.0, 0.42, 0.5), c + Vector3(0, 0.21, 0), Lux.walnut_dark())
	Mk.box(n, Vector3(1.94, 0.02, 0.44), c + Vector3(0, 0.42, 0), Mk.mat(Color("#3b2c22"), 0.95))
	for k in 9:
		Mk.sph(n, 0.11, c + Vector3(-0.85 + k * 0.21, 0.5 + (k % 2) * 0.04, (k % 3 - 1) * 0.08), Mk.mat(Color("#3f6a3c") if k % 2 == 0 else Color("#55824a"), 0.7), Vector3(1.1, 0.6, 0.9), 10)
	fl._block(Vector3(2.0 * a, 0.75, 2.0 * b * 0.72), P(c + Vector3(0, 0.375, 0)))
	fl._block(Vector3(2.0 * a * 0.72, 0.75, 2.0 * b), P(c + Vector3(0, 0.375, 0)))
	for td: float in [0.0, 32.0, 62.0, 90.0, 118.0, 148.0, 180.0, 212.0, 242.0, 270.0, 298.0, 328.0]:
		var t := deg_to_rad(td)
		var e := Vector3(cos(t) * a, 0, sin(t) * b)
		var nn := Vector3(cos(t) / a, 0, sin(t) / b).normalized()
		_ring(n, c + e + nn * 0.5, c + e, "exec", 0.6)
	# 자리마다 메모장, 가운데 물병
	for td: float in [0.0, 90.0, 180.0, 270.0]:
		var t := deg_to_rad(td)
		var e := Vector3(cos(t) * (a - 0.3), 0.742, sin(t) * (b - 0.3))
		Mk.box(n, Vector3(0.21, 0.006, 0.28), c + e, Mk.mat(Color("#f4f1ea"), 0.8), Vector3(0, -td, 0))
	_carafe(n, c + Vector3(0, 0.74, b - 0.36))
	_carafe(n, c + Vector3(0, 0.74, -b + 0.36))
	# 프로젝터 · 스크린 (북쪽 벽)
	_projector(d, Vector3(16.6, 0, ZN), 0.0, 3.2, Vector3(16.6, 0, -2.4), Vector3(19.2, LOFT + 1.35, ZN),
		["s:a_m1", "s:rep", "s:sched", "w", _cam_pg("제1회의실")])
	# 서쪽 벽 화이트보드, 동쪽 벽 장과 그림, 화분, 옷걸이, 시계
	_wb(d, "m1", Vector3(X0, LOFT + 1.75, -4.3), 90.0, 2.4, 1.1, "이번 주 할 일", "1. 카메라 두 대 각도 다시\n2. 3층 냉난방 점검\n3. 대피 훈련 안내문\n4. 회의실 예약 정리")
	_cabinet(d, "m1", Vector3(20.4 - 0.045, LOFT, -4.3), -90.0, 2.4)
	cabs["m1"].name = "장"
	_carafe(n, Vector3(20.4 - 0.3, LOFT + 0.74, -3.6))
	Mk.cyl(n, 0.09, 0.3, Vector3(20.4 - 0.27, LOFT + 0.89, -5.0), Mk.mat(Color("#d8d2c4"), 0.3), Vector3.ZERO, 0.06, 22)
	_art(n, Vector3(20.4, LOFT + 1.8, -4.3), -90.0, 1.5, 0.95, [Color("#e3dccd"), Color("#2f4b6e"), Color("#c49a2c")])
	_plant(n, _v(13.55, -7.55))
	_plant(n, _v(19.95, -7.55))
	var cs := Node3D.new()
	cs.position = _v(13.5, 0.2)
	n.add_child(cs)
	Mk.cyl(cs, 0.2, 0.02, Vector3(0, 0.01, 0), Mk.mat(Color("#1d1e21"), 0.4, 0.4), Vector3.ZERO, -1.0, 24)
	Mk.cyl(cs, 0.018, 1.72, Vector3(0, 0.88, 0), Lux.walnut_dark(), Vector3.ZERO, -1.0, 12)
	for k in 4:
		var t := TAU * k / 4.0
		Mk.tube(cs, [Vector3(0, 1.6, 0), Vector3(cos(t) * 0.14, 1.66, sin(t) * 0.14), Vector3(cos(t) * 0.17, 1.72, sin(t) * 0.17)], 0.008, Lux.brass())
	Mk.soft(cs, Vector3(0.36, 0.7, 0.14), Vector3(0.05, 1.3, 0.12), Mk.fabric(Color("#4a4f57")), 0.04)
	fl._block(Vector3(0.4, 1.8, 0.4), P(_v(13.5, 0.2, 0.9)))
	_clock(n, Vector3(18.2, LOFT + 2.35, CN - 0.05), 180.0)
	# 매단 줄 등 둘 (프로젝터 빛을 가리지 않게 양옆), 천장 등, 불빛
	_linear(d, _v(15.0, -4.3, 1.95), 2.2, 90.0)
	_linear(d, _v(18.2, -4.3, 1.95), 2.2, 90.0)
	for x: float in [14.4, 16.6, 18.8]:
		for z: float in [-6.9, -1.2]:
			_down(d, x, z)
	_om(d, Vector3(15.0, TOP - 0.8, -4.3), 6.5, 0.55)
	_om(d, Vector3(18.2, TOP - 0.8, -4.3), 6.5, 0.55)
	_fire(d, [[15.0, -6.0], [18.3, -6.0], [15.0, -2.0], [18.3, -2.0]])


## 제2회의실 복도 쪽 유리 벽: 아래 · 위 틀, 문 높이 가로대, 세로대, 눈높이 젖빛 띠, 위 유리 띠
func _m2_glass(d: Dictionary) -> void:
	var n: Node3D = d.n
	var gl := Mk.glass(Color(0.78, 0.86, 0.9, 0.16))
	var fro := Mk.glass(Color(0.96, 0.97, 0.98, 0.6))
	var alu := Mk.mat(Color("#2b2e33"), 0.45, 0.4)
	var lh := WH - DH
	for g: Array in [[20.45, 21.0], [21.95, 25.45]]:
		var a: float = g[0]
		var b: float = g[1]
		var L := b - a
		var cx := (a + b) / 2.0
		Mk.box(n, Vector3(L, 0.05, 0.1), Vector3(cx, LOFT + 0.025, CN), alu)
		Mk.box(n, Vector3(L, DH - 0.1, 0.012), Vector3(cx, LOFT + 0.05 + (DH - 0.1) / 2.0, CN), gl)
		Mk.box(n, Vector3(L, 0.05, 0.1), Vector3(cx, LOFT + DH - 0.025, CN), alu)
		Mk.box(n, Vector3(L, lh - 0.05, 0.012), Vector3(cx, LOFT + DH + (lh - 0.05) / 2.0, CN), gl)
		Mk.box(n, Vector3(L, 0.05, 0.1), Vector3(cx, TOP - 0.005, CN), alu)
		Mk.box(n, Vector3(L, 0.16, 0.016), Vector3(cx, LOFT + 1.4, CN), fro)
		fl._block(Vector3(L, WH, 0.1), P(Vector3(cx, LOFT + WH / 2.0, CN)))
	for x: float in [20.475, 23.7, 25.425]:
		Mk.box(n, Vector3(0.05, WH, 0.1), Vector3(x, LOFT + WH / 2.0, CN), alu)
	for x: float in [21.0, 21.95]:
		Mk.box(n, Vector3(0.04, lh, 0.1), Vector3(x, LOFT + DH + lh / 2.0, CN), alu)
	var tq := _on_wall(live, Vector3(22.8, LOFT + 1.4, CN + 0.009), 0.0)
	fl._text(tq, "제2회의실", Vector3.ZERO, 56, Color("#3a4250"), Mk.font_b, 0.0011)


func _m2() -> void:
	var d: Dictionary = R["m2"]
	var n: Node3D = d.n
	_m2_glass(d)
	# 긴 탁자 (z를 따라), 그물 의자 여덟
	var c := _v(22.95, -4.4)
	_table(n, c, 3.6, 1.2, Lux.walnut(), "panel", 0.74, 90.0)
	Mk.box(n, Vector3(0.18, 0.012, 0.12), c + Vector3(0, 0.746, -1.2), Mk.mat(Color("#1d1e21"), 0.4, 0.4))
	Mk.cyl(n, 0.07, 0.02, c + Vector3(0, 0.75, 0.2), Mk.mat(Color("#1d1e21"), 0.35, 0.3), Vector3.ZERO, 0.08, 3)
	for z: float in [-5.6, -4.8, -4.0, -3.2]:
		_ring(n, _v(21.85, z), _v(22.95, z), "mesh", 0.55)
		_ring(n, _v(24.05, z), _v(22.95, z), "mesh", 0.55)
	# 화상 회의 화면 (북쪽 벽), 위 카메라 막대, 아래 장
	var tvc := Vector3(22.95, LOFT + 1.45, ZN)
	_tv(d, "m2", tvc, 0.0, 1.68, 0.95, ["s:vc2", "s:share", "s:sched", "w", _cam_pg("제2회의실")])
	var cq := _on_wall(n, tvc + Vector3(0, 0.56, 0), 0.0)
	Mk.box(cq, Vector3(0.62, 0.06, 0.07), Vector3(0, 0, 0.09), Mk.mat(Color("#1d1e21"), 0.35, 0.3))
	Mk.box(cq, Vector3(0.58, 0.04, 0.004), Vector3(0, 0, 0.126), Mk.mat(Color("#0b0c0e"), 0.08, 0.3))
	Mk.cyl(cq, 0.016, 0.006, Vector3(0, 0, 0.129), Mk.mat(Color("#202a3a"), 0.05, 0.5), Vector3(90, 0, 0), -1.0, 16)
	Mk.box(cq, Vector3(0.06, 0.06, 0.05), Vector3(0, -0.04, 0.035), Mk.mat(Color("#2a2c30"), 0.4))
	_cabinet(d, "m2", Vector3(22.95, LOFT, ZN), 0.0, 1.8, 0.6)
	cabs["m2"].name = "장"
	# 서쪽 벽 흡음판, 동쪽 벽 화이트보드, 화분
	_felt(n, Vector3(20.5, LOFT, -7.2), Vector3(20.5, LOFT, -1.6), Vector3(1, 0, 0), 0.95, 0.5, 3, [Color("#5d6b78"), Color("#7c8a95"), Color("#4a5662")])
	_wb(d, "m2", Vector3(25.4, LOFT + 1.5, -4.4), -90.0, 2.4, 1.2, "본사 회의 메모", "- 겨울 계절 메뉴 확정\n- 경품 주문 다음 주 화요일\n- 2층 기계 바꾸는 날 정하기")
	_plant(n, _v(24.95, -0.15))
	_linear(d, _v(22.95, -4.4, 2.05), 2.6, 90.0)
	for z: float in [-7.0, -4.4, -1.8]:
		_down(d, 21.4, z)
		_down(d, 24.5, z)
	_om(d, Vector3(22.95, TOP - 0.8, -5.2), 6.0, 0.6)
	_fire(d, [[22.95, -6.2], [22.95, -2.2]])


## 강연대: c 바닥 가운데, yaw (앞이 보는 쪽). 위에 터치 화면 (프로젝터를 켜고 화면을 넘긴다), 목 긴 마이크
func _lectern(d: Dictionary, c: Vector3, yaw: float) -> void:
	var q := _on_wall(d.n, c, yaw)
	var w := Lux.walnut()
	var dk := Lux.walnut_dark()
	Mk.box(q, Vector3(0.6, 0.06, 0.46), Vector3(0, 0.03, 0), Mk.mat(Color("#1d1e21"), 0.5))
	Mk.box(q, Vector3(0.56, 0.96, 0.42), Vector3(0, 0.54, 0), w)
	Mk.box(q, Vector3(0.44, 0.7, 0.006), Vector3(0, 0.56, 0.213), dk)
	Mk.box(q, Vector3(0.3, 0.05, 0.004), Vector3(0, 0.78, 0.217), Lux.brass())
	var tp := Node3D.new()
	tp.position = Vector3(0, 1.04, -0.02)
	tp.rotation_degrees.x = 14.0
	q.add_child(tp)
	Mk.soft(tp, Vector3(0.64, 0.035, 0.5), Vector3.ZERO, dk, 0.008)
	Mk.box(tp, Vector3(0.6, 0.02, 0.02), Vector3(0, 0.025, -0.24), dk)
	Mk.box(tp, Vector3(0.24, 0.006, 0.16), Vector3(0.12, 0.021, 0.04), Mk.mat(Color("#0d0f12"), 0.1, 0.3))
	Mk.box(tp, Vector3(0.22, 0.002, 0.14), Vector3(0.12, 0.0245, 0.04), Mk.glow(Color("#2f6fd0"), 0.6))
	Mk.tube(q, [Vector3(-0.18, 1.08, 0.12), Vector3(-0.18, 1.2, 0.1), Vector3(-0.15, 1.33, 0.0), Vector3(-0.12, 1.37, -0.08)], 0.005, Mk.mat(Color("#1d1e21"), 0.4, 0.5))
	Mk.cap(q, 0.011, 0.05, Vector3(-0.11, 1.375, -0.11), Mk.mat(Color("#1d1e21"), 0.4, 0.5), Vector3(70, 0, 0))
	var dv := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	fl._block(Vector3(0.62, 1.1, 0.5), P(c + Vector3(0, 0.55, 0)), yaw)
	fl._usable("fx:w35:pj:%s:lec" % str(d.key), Vector3(0.5, 0.1, 0.4), P(c + Vector3(0, 1.1, 0) - dv * 0.05), yaw)


func _sem() -> void:
	var d: Dictionary = R["sem"]
	var n: Node3D = d.n
	# 스크린은 서쪽 벽, 자리는 모두 서쪽을 본다
	_projector(d, Vector3(25.5, 0, -3.9), 90.0, 3.4, Vector3(30.6, 0, -3.9), Vector3(25.5, LOFT + 1.3, -1.25),
		["s:a_sem", "s:floor", "s:sched", "w", _cam_pg("세미나실")])
	_lectern(d, _v(26.45, -6.8), 90.0)
	var top := Lux.walnut()
	var metal := Mk.mat(Color("#2b2e33"), 0.4, 0.5)
	for x: float in [27.9, 29.4, 30.9, 32.4]:
		for zc: float in [-5.95, -1.95]:
			var t := _table(n, _v(x, zc), 2.4, 0.5, top, "panel", 0.74, 90.0)
			Mk.box(t, Vector3(2.2, 0.36, 0.015), Vector3(0, 0.46, -0.2), metal)
			for k in 3:
				var z := zc - 0.8 + k * 0.8
				_chair(n, _v(x + 0.6, z), PI / 2.0, _v(x + 1.05, z + (0.35 if k < 2 else -0.35)), "sled")
				# 자리마다 콘센트 덮개, 몇 자리에 공책
				Mk.box(n, Vector3(0.08, 0.006, 0.12), _v(x - 0.1, z, 0.743), Mk.mat(Color("#1d1e21"), 0.4, 0.4))
				if _rng.randf() < 0.45:
					Mk.box(n, Vector3(0.21, 0.01, 0.15), _v(x + 0.05, z + 0.1, 0.745), Mk.mat([Color("#f4f1ea"), Color("#2f4b6e"), Color("#8a3a3a")][_rng.randi() % 3], 0.8), Vector3(0, _rng.randf_range(-12, 12), 0))
	# 동쪽 벽 세로 홈 판, 시계, 스피커 둘
	Lux.fluted(n, Vector3(34.4, LOFT, ZN + 0.02), Vector3(34.4, LOFT, CN - 0.07), Vector3(-1, 0, 0), 0.0, 2.6, Lux.walnut_dark(), Lux.walnut(), 0.06)
	_clock(n, Vector3(34.4, LOFT + 2.85, -3.9), -90.0)
	for z: float in [-6.6, -1.2]:
		var sq := _on_wall(n, Vector3(25.5, LOFT + 2.45, z), 90.0)
		Mk.soft(sq, Vector3(0.22, 0.34, 0.18), Vector3(0, 0, 0.1), Mk.mat(Color("#1d1e21"), 0.5), 0.02)
		Mk.box(sq, Vector3(0.2, 0.32, 0.004), Vector3(0, 0, 0.191), Mk.fabric(Color("#2a2c30")))
		Mk.box(sq, Vector3(0.06, 0.04, 0.06), Vector3(0, 0.12, 0.02), Mk.mat(Color("#2a2c30"), 0.4))
	_plant(n, _v(33.95, -7.55))
	for x: float in [27.2, 29.4, 31.6, 33.6]:
		for z: float in [-7.0, -3.9, -0.8]:
			_down(d, x, z)
	_om(d, Vector3(28.6, TOP - 0.8, -3.9), 7.0, 0.6)
	_om(d, Vector3(32.4, TOP - 0.8, -3.9), 7.0, 0.6)
	_fire(d, [[27.5, -6.0], [31.0, -6.0], [27.5, -1.8], [31.0, -1.8], [33.6, -3.9]])


func _m3() -> void:
	var d: Dictionary = R["m3"]
	var n: Node3D = d.n
	var c := _v(36.5, -5.0)
	var metal := Mk.mat(Color("#2b2e33"), 0.4, 0.5)
	Mk.cyl(n, 0.65, 0.04, c + Vector3(0, 0.72, 0), Lux.walnut(), Vector3.ZERO, -1.0, 48)
	Mk.cyl(n, 0.5, 0.04, c + Vector3(0, 0.68, 0), metal, Vector3.ZERO, -1.0, 36)
	Mk.cyl(n, 0.06, 0.64, c + Vector3(0, 0.34, 0), metal, Vector3.ZERO, -1.0, 18)
	Mk.cyl(n, 0.36, 0.025, c + Vector3(0, 0.0125, 0), metal, Vector3.ZERO, 0.32, 32)
	fl._block(Vector3(1.2, 0.75, 1.2), P(c + Vector3(0, 0.375, 0)))
	for k in 5:
		var t := TAU * k / 5.0 + 0.3
		var at := c + Vector3(cos(t), 0, sin(t)) * 1.0
		_ring(n, at, c, "mesh", 0.55)
	_drum(d, c + Vector3(0, 1.95, 0), 0.38)
	_tv(d, "m3", Vector3(36.5, LOFT + 1.4, ZN), 0.0, 1.45, 0.82, ["s:a_m3", "s:sched", "w", _cam_pg("회의실 3")])
	_cabinet(d, "m3", Vector3(36.5, LOFT, ZN), 0.0, 1.6, 0.6)
	# 서쪽 벽 쪽 편한 의자 둘과 작은 탁자, 그 위 그림
	var cloth := Mk.fabric(Color("#7d6a55"))
	an._sofa(n, _v(34.55, -2.7), -PI / 2.0, 1, cloth)
	an._sofa(n, _v(34.55, -1.1), -PI / 2.0, 1, cloth)
	Mk.cyl(n, 0.22, 0.5, _v(34.85, -1.9, 0.25), Lux.walnut_dark(), Vector3.ZERO, 0.18, 24)
	Mk.cyl(n, 0.24, 0.02, _v(34.85, -1.9, 0.51), Lux.marble_dark(), Vector3.ZERO, -1.0, 28)
	fl._block(Vector3(0.48, 0.55, 0.48), P(_v(34.85, -1.9, 0.27)))
	_art(n, Vector3(34.5, LOFT + 1.65, -1.9), 90.0, 1.1, 0.75, [Color("#ece4d4"), Color("#5d6a5c"), Color("#c8523d")])
	_art(n, Vector3(38.5, LOFT + 1.6, -4.6), -90.0, 1.0, 1.3, [Color("#e6e1d6"), Color("#2b3a4a")])
	_plant(n, _v(38.05, -7.55))
	for x: float in [35.4, 37.6]:
		for z: float in [-7.0, -3.4, -0.9]:
			_down(d, x, z)
	_om(d, Vector3(36.5, TOP - 0.8, -4.2), 6.0, 0.6)
	_fire(d, [[36.5, -6.0], [36.5, -2.0]])


## 붙임쪽지 판 (코르크): 벽면 위 c, yaw
func _pinboard(n: Node3D, c: Vector3, yaw: float, w: float, h: float) -> void:
	var q := _on_wall(n, c, yaw)
	Mk.box(q, Vector3(w, h, 0.02), Vector3(0, 0, 0.01), Mk.mat(Color("#b48a5a"), 0.95))
	for g: Array in [[Vector3(w + 0.04, 0.03, 0.03), Vector3(0, h / 2.0 + 0.005, 0.012)], [Vector3(w + 0.04, 0.03, 0.03), Vector3(0, -h / 2.0 - 0.005, 0.012)],
			[Vector3(0.03, h, 0.03), Vector3(w / 2.0 + 0.005, 0, 0.012)], [Vector3(0.03, h, 0.03), Vector3(-w / 2.0 - 0.005, 0, 0.012)]]:
		Mk.box(q, g[0], g[1], Lux.walnut_dark())
	var cols := [Color("#f5d76e"), Color("#f2a7a0"), Color("#9fd3e8"), Color("#b9e0a5"), Color("#f7f4ec")]
	for k in 18:
		var x := _rng.randf_range(-w / 2.0 + 0.12, w / 2.0 - 0.12)
		var y := _rng.randf_range(-h / 2.0 + 0.12, h / 2.0 - 0.12)
		Mk.box(q, Vector3(0.1, 0.1, 0.002), Vector3(x, y, 0.021 + k * 0.0002), Mk.mat(cols[k % cols.size()], 0.85), Vector3(0, 0, _rng.randf_range(-8, 8)))


func _m4() -> void:
	var d: Dictionary = R["m4"]
	var n: Node3D = d.n
	var c := _v(40.8, -4.4)
	_table(n, c, 1.8, 0.8, Lux.walnut(), "post", 1.05, 90.0)
	for z: float in [-5.0, -4.4, -3.8]:
		_ring(n, _v(40.05, z), _v(40.8, z), "stool", 0.5)
		_ring(n, _v(41.55, z), _v(40.8, z), "stool", 0.5)
	_wb(d, "m4", Vector3(38.6, LOFT + 1.45, -4.4), 90.0, 5.6, 1.4, "아이디어 모으기", "새 기계 자리: 2층 창가?            계절 메뉴: 군고구마 · 유자차\n골목 행사: 눈사람 만들기 대회       경품: 인형 열쇠고리 더 많이\n손님 의견함 놓기                    문화회관 공연 날 할인")
	_pinboard(n, Vector3(42.6, LOFT + 1.5, -4.4), -90.0, 2.4, 1.2)
	_tv(d, "m4", Vector3(40.6, LOFT + 1.45, ZN), 0.0, 1.45, 0.82, ["s:a_m4", "s:board", "w", _cam_pg("회의실 4")])
	for z: float in [-5.0, -3.8]:
		_drum(d, Vector3(40.8, LOFT + 2.05, z), 0.26)
	_plant(n, _v(42.15, -7.55))
	_plant(n, _v(42.15, -0.2), false)
	for x: float in [39.5, 41.7]:
		for z: float in [-7.0, -3.0, -0.9]:
			_down(d, x, z)
	_om(d, Vector3(40.6, TOP - 0.8, -4.2), 6.0, 0.6)
	_fire(d, [[40.6, -6.0], [40.6, -2.0]])


func _m8() -> void:
	var d: Dictionary = R["m8"]
	var n: Node3D = d.n
	var c := _v(44.7, -4.6)
	var metal := Mk.mat(Color("#2b2e33"), 0.4, 0.5)
	Mk.cyl(n, 0.86, 0.04, c + Vector3(0, 0.72, 0), Lux.walnut(), Vector3.ZERO, -1.0, 6)
	Mk.cyl(n, 0.7, 0.05, c + Vector3(0, 0.675, 0), metal, Vector3.ZERO, -1.0, 6)
	Mk.cyl(n, 0.07, 0.66, c + Vector3(0, 0.34, 0), metal, Vector3.ZERO, -1.0, 18)
	Mk.cyl(n, 0.36, 0.025, c + Vector3(0, 0.0125, 0), metal, Vector3.ZERO, 0.32, 6)
	fl._block(Vector3(1.5, 0.75, 1.5), P(c + Vector3(0, 0.375, 0)))
	for k in 6:
		var t := TAU * k / 6.0 + PI / 6.0
		_ring(n, c + Vector3(cos(t), 0, sin(t)) * 1.3, c, "mesh", 0.5)
	_drum(d, c + Vector3(0, 1.95, 0), 0.42)
	_tv(d, "m8", Vector3(44.7, LOFT + 1.45, ZN), 0.0, 1.45, 0.82, ["s:a_m8", "s:board", "w", _cam_pg("회의실 8")])
	_felt(n, Vector3(46.7, LOFT, -7.6), Vector3(46.7, LOFT, -1.4), Vector3(-1, 0, 0), 0.85, 0.55, 3, [Color("#56645a"), Color("#7a8a72"), Color("#3f4b42")])
	_cabinet(d, "m8", Vector3(42.7, LOFT, -4.6), 90.0, 1.8)
	cabs["m8"].name = "장"
	_carafe(n, _v(42.95, -4.1, 0.74))
	_plant(n, _v(43.15, -7.55))
	for x: float in [43.6, 45.8]:
		for z: float in [-7.0, -3.2, -0.9]:
			_down(d, x, z)
	_om(d, Vector3(44.7, TOP - 0.8, -4.4), 6.0, 0.6)
	_fire(d, [[44.7, -6.0], [44.7, -2.0]])


## 창고 진열장 (키 큰 호두나무 틀, 유리문 둘, 안에 선반 · 불빛 · 상패와 기념품). c: 뒤 가운데 바닥, yaw 0이면 앞이 +z
func _vitrine(d: Dictionary, id: String, c: Vector3, yaw: float, l: float, k: int) -> void:
	var q := _on_wall(d.n, c, yaw)
	var w := Lux.walnut()
	var dk := Lux.walnut_dark()
	var hh := 2.3
	var dep := 0.45
	Mk.box(q, Vector3(l - 0.04, 0.1, dep - 0.04), Vector3(0, 0.05, dep / 2.0), Mk.mat(Color("#151618"), 0.6))
	Mk.box(q, Vector3(l, hh - 0.1, 0.02), Vector3(0, 0.1 + (hh - 0.1) / 2.0, 0.01), dk)
	for e: float in [-1.0, 1.0]:
		Mk.box(q, Vector3(0.03, hh - 0.1, dep), Vector3(e * (l / 2.0 - 0.015), 0.1 + (hh - 0.1) / 2.0, dep / 2.0), w)
	Mk.box(q, Vector3(l + 0.02, 0.05, dep + 0.02), Vector3(0, hh - 0.025, dep / 2.0), w)
	Mk.box(q, Vector3(l - 0.06, 0.004, 0.012), Vector3(0, hh - 0.055, dep - 0.04), d.lamp)
	var gold := Mk.mat(Color("#c9a24a"), 0.25, 0.85)
	for s in 4:
		var y := 0.12 + s * 0.52
		Mk.box(q, Vector3(l - 0.06, 0.02 if s == 0 else 0.012, dep - 0.04), Vector3(0, y, dep / 2.0), dk if s == 0 else Mk.glass(Color(0.85, 0.92, 0.95, 0.35)))
		if s == 3:
			continue
		# 칸마다 다른 것: 상패 · 인형 뽑기 기계 모형 · 서류 상자 · 사진 액자
		match (s + k) % 4:
			0:
				for j in 3:
					var x := -l / 2.0 + 0.2 + j * (l - 0.4) / 2.0
					Mk.cyl(q, 0.05, 0.04, Vector3(x, y + 0.03, 0.22), Mk.mat(Color("#1d1e21"), 0.4), Vector3.ZERO, -1.0, 16)
					Mk.cyl(q, 0.012, 0.14, Vector3(x, y + 0.12, 0.22), gold, Vector3.ZERO, -1.0, 10)
					Mk.cyl(q, 0.07, 0.11, Vector3(x, y + 0.24, 0.22), gold, Vector3.ZERO, 0.035, 20)
			1:
				Mk.box(q, Vector3(0.2, 0.34, 0.2), Vector3(-0.15, y + 0.17, 0.22), Mk.mat(Color("#c8323d"), 0.4))
				Mk.box(q, Vector3(0.17, 0.16, 0.17), Vector3(-0.15, y + 0.25, 0.225), Mk.glass(Color(0.85, 0.92, 0.95, 0.3)))
				Mk.sph(q, 0.035, Vector3(-0.17, y + 0.21, 0.22), Mk.mat(Color("#f5d76e"), 0.7))
				Mk.box(q, Vector3(0.26, 0.2, 0.02), Vector3(0.2, y + 0.12, 0.12), dk, Vector3(-8, 0, 0))
				Mk.box(q, Vector3(0.2, 0.06, 0.004), Vector3(0.2, y + 0.14, 0.132), gold, Vector3(-8, 0, 0))
			2:
				for j in 4:
					Mk.box(q, Vector3(0.12, 0.3, 0.32), Vector3(-l / 2.0 + 0.15 + j * 0.14, y + 0.15, 0.22), Mk.mat([Color("#e8e2d4"), Color("#c9b48a"), Color("#e8e2d4"), Color("#3a4250")][j], 0.8))
			_:
				for j in 2:
					var x := -0.2 + j * 0.4
					Mk.box(q, Vector3(0.24, 0.3, 0.02), Vector3(x, y + 0.16, 0.14), dk, Vector3(-10, 0, 0))
					Mk.box(q, Vector3(0.19, 0.24, 0.004), Vector3(x, y + 0.165, 0.152), Mk.mat([Color("#a7b4bf"), Color("#c8b9a0")][j], 0.7), Vector3(-10, 0, 0))
	# 유리문 둘 (움직인다)
	var leaves: Array = []
	var ang: Array = []
	var dw := (l - 0.06) / 2.0
	for i in 2:
		var left := i == 0
		var hx := -l / 2.0 + 0.03 + (0.0 if left else 2.0 * dw)
		var pv := Node3D.new()
		pv.transform = q.transform * Transform3D(Basis.IDENTITY, Vector3(hx, 0.1, dep + 0.012))
		live.add_child(pv)
		var sx := 1.0 if left else -1.0
		var fh := hh - 0.17
		for g: Array in [[Vector3(dw - 0.004, 0.05, 0.022), Vector3(sx * dw / 2.0, 0.025, 0)], [Vector3(dw - 0.004, 0.05, 0.022), Vector3(sx * dw / 2.0, fh - 0.025, 0)],
				[Vector3(0.05, fh, 0.022), Vector3(sx * 0.025, fh / 2.0, 0)], [Vector3(0.05, fh, 0.022), Vector3(sx * (dw - 0.029), fh / 2.0, 0)]]:
			Mk.box(pv, g[0], g[1], w)
		Mk.box(pv, Vector3(dw - 0.1, fh - 0.1, 0.006), Vector3(sx * dw / 2.0, fh / 2.0, 0), Mk.glass(Color(0.85, 0.92, 0.95, 0.14)))
		Mk.box(pv, Vector3(0.012, 0.2, 0.016), Vector3(sx * (dw - 0.03), fh * 0.5, 0.02), Lux.brass())
		Mk.merge(pv)
		leaves.append(pv)
		ang.append(pv.rotation_degrees.y)
	var dv := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	fl._block(Vector3(l, hh, dep) if absf(dv.z) > 0.5 else Vector3(dep, hh, l), P(c + dv * (dep / 2.0) + Vector3(0, hh / 2.0, 0)))
	fl._usable("fx:w35:cab:" + id, Vector3(l, 1.6, 0.1), P(c + dv * (dep + 0.05) + Vector3(0, 1.1, 0)), yaw)
	cabs[id] = {"leaves": leaves, "ang": ang, "open": false, "name": "진열장", "swing": 95.0}


func _store() -> void:
	var d: Dictionary = R["st"]
	var n: Node3D = d.n
	var w := Lux.walnut()
	var dk := Lux.walnut_dark()
	var br := Lux.brass()
	# 북쪽 벽 서가: 0.8 m 칸 다섯, 일곱 단, 칸마다 아래 불빛, 위 황동 난간
	# (1.26.2: 여섯 칸이던 것을 다섯 칸으로. 동쪽 벽 진열장과 끝 칸 · 사다리가 겹쳤다)
	var bx0 := 47.0
	var bays := 5
	var bw := 0.8
	var H := 2.72
	var zb := ZN
	var dep := 0.38
	Mk.box(n, Vector3(bays * bw, 0.1, dep - 0.03), Vector3(bx0 + bays * bw / 2.0, LOFT + 0.05, zb + dep / 2.0 - 0.015), Mk.mat(Color("#151618"), 0.6))
	Mk.box(n, Vector3(bays * bw, H, 0.02), Vector3(bx0 + bays * bw / 2.0, LOFT + H / 2.0, zb + 0.01), dk)
	for i in bays + 1:
		Mk.box(n, Vector3(0.03, H, dep), Vector3(bx0 + i * bw, LOFT + H / 2.0, zb + dep / 2.0), w)
	Mk.box(n, Vector3(bays * bw + 0.06, 0.06, dep + 0.03), Vector3(bx0 + bays * bw / 2.0, LOFT + H + 0.03, zb + dep / 2.0 + 0.015), w)
	for s in 7:
		var y := 0.1 + s * 0.375
		Mk.box(n, Vector3(bays * bw, 0.025, dep - 0.02), Vector3(bx0 + bays * bw / 2.0, LOFT + y, zb + dep / 2.0), w)
		for i in bays:
			if s < 6:
				_books(n, Vector3(bx0 + i * bw + 0.015, LOFT + y + 0.0125, zb + dep), bw - 0.03, dep - 0.02, 0.34)
			if s > 0:
				# 1.26.2: 4mm 띠가 멀리서 점선처럼 보였다 → 알루미늄 홈에 1cm 빛 띠
				Mk.box(n, Vector3(bw - 0.06, 0.012, 0.022), Vector3(bx0 + i * bw + bw / 2.0, LOFT + y - 0.019, zb + dep - 0.045), Mk.mat(Color("#9aa0a6"), 0.35, 0.8))
				Mk.box(n, Vector3(bw - 0.07, 0.008, 0.004), Vector3(bx0 + i * bw + bw / 2.0, LOFT + y - 0.019, zb + dep - 0.032), d.lamp)
	Mk.cyl(n, 0.012, bays * bw, Vector3(bx0 + bays * bw / 2.0, LOFT + 2.5, zb + dep + 0.13), br, Vector3(0, 0, 90), -1.0, 12)
	for i in bays + 1:
		Mk.box(n, Vector3(0.02, 0.02, 0.14), Vector3(bx0 + i * bw, LOFT + 2.5, zb + dep + 0.07), br)
	fl._block(Vector3(bays * bw, H, dep), P(Vector3(bx0 + bays * bw / 2.0, LOFT + H / 2.0, zb + dep / 2.0)))
	# 밀어 옮기는 사다리
	var lq := Node3D.new()
	lq.position = _v(50.6, zb + dep + 0.4)
	live.add_child(lq)
	for e: float in [-1.0, 1.0]:
		Mk.tube(lq, [Vector3(e * 0.21, 0.04, 0.3), Vector3(e * 0.21, 2.52, -0.25)], 0.022, w)
		Mk.cyl(lq, 0.03, 0.03, Vector3(e * 0.21, 0.03, 0.31), Mk.mat(Color("#1d1e21"), 0.5), Vector3(0, 0, 90), -1.0, 14)
		Mk.tube(lq, [Vector3(e * 0.21, 2.52, -0.25), Vector3(e * 0.21, 2.6, -0.3), Vector3(e * 0.21, 2.54, -0.4)], 0.01, br)
	for k in 8:
		var t := (k + 1) / 9.0
		Mk.cyl(lq, 0.016, 0.42, Vector3(0, 0.04 + t * 2.48, 0.3 - t * 0.55), br, Vector3(0, 0, 90), -1.0, 10)
	Mk.merge(lq)
	var lb := fl._block(Vector3(0.5, 2.5, 0.5), P(Vector3(50.6, LOFT + 1.25, zb + dep + 0.3)))
	fl._usable("fx:w35:ladder:st", Vector3(0.5, 1.1, 0.25), P(Vector3(50.6, LOFT + 0.9, zb + dep + 0.68)))
	_lad = {"n": lq, "blk": lb, "i": 4, "xs": [47.4, 48.2, 49.0, 49.8, 50.6]}
	# 동쪽 벽 진열장 셋
	for k in 3:
		_vitrine(d, "st%d" % (k + 1), Vector3(X1, LOFT, -6.9 + k * 1.6), -90.0, 1.5, k)
	# 서쪽 벽 키 큰 장 (잠그는 서류장)
	_cabinet(d, "st4", Vector3(46.8, LOFT, -5.2), 90.0, 2.4, 2.1, 0.5)
	cabs["st4"].name = "서류장"
	# 가운데 도면 서랍장: 대리석 상판, 서랍 셋 (앞으로 당긴다), 은행원 스탠드
	var ic := _v(49.4, -4.2)
	Mk.box(n, Vector3(3.0, 0.008, 2.2), ic + Vector3(0, 0.004, 0.2), Mk.fabric(Color("#5a3c32")))
	Mk.box(n, Vector3(2.8, 0.012, 2.0), ic + Vector3(0, 0.006, 0.2), Mk.fabric(Color("#7a5444")))
	Mk.box(n, Vector3(1.44, 0.1, 0.84), ic + Vector3(0, 0.05, 0), Mk.mat(Color("#151618"), 0.6))
	for e: float in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.03, 0.8, 0.9), ic + Vector3(e * 0.735, 0.5, 0), w)
	Mk.box(n, Vector3(1.44, 0.8, 0.02), ic + Vector3(0, 0.5, -0.44), w)
	Mk.box(n, Vector3(1.44, 0.02, 0.88), ic + Vector3(0, 0.11, 0), dk)
	Mk.box(n, Vector3(1.56, 0.04, 1.0), ic + Vector3(0, 0.92, 0), Lux.marble_dark())
	fl._block(Vector3(1.56, 0.95, 1.0), P(ic + Vector3(0, 0.475, 0)))
	var names := ["옛 도면", "사진 원본", "계약서 묶음"]
	for i in 3:
		var dn := Node3D.new()
		dn.position = ic + Vector3(0, 0.125 + i * 0.255, 0.45)
		live.add_child(dn)
		Mk.box(dn, Vector3(1.4, 0.24, 0.025), Vector3(0, 0.12, -0.0125), w)
		Mk.box(dn, Vector3(1.3, 0.18, 0.004), Vector3(0, 0.12, 0.001), dk)
		Mk.box(dn, Vector3(0.32, 0.018, 0.02), Vector3(0, 0.15, 0.02), br)
		for e: float in [-1.0, 1.0]:
			Mk.box(dn, Vector3(0.014, 0.018, 0.02), Vector3(e * 0.15, 0.15, 0.008), br)
		Mk.box(dn, Vector3(0.1, 0.05, 0.004), Vector3(0, 0.08, 0.003), br)
		Mk.box(dn, Vector3(0.085, 0.036, 0.002), Vector3(0, 0.08, 0.0055), Mk.mat(Color("#f4f1ea"), 0.8))
		Mk.box(dn, Vector3(1.36, 0.012, 0.8), Vector3(0, 0.02, -0.43), dk)
		for e: float in [-1.0, 1.0]:
			Mk.box(dn, Vector3(0.012, 0.12, 0.8), Vector3(e * 0.67, 0.08, -0.43), dk)
		Mk.box(dn, Vector3(1.36, 0.12, 0.012), Vector3(0, 0.08, -0.83), dk)
		Mk.box(dn, Vector3(1.1, 0.03, 0.7), Vector3(0, 0.04, -0.42), Mk.mat([Color("#e9e4d6"), Color("#d8d2c4"), Color("#f1ece0")][i], 0.85))
		Mk.box(dn, Vector3(0.5, 0.004, 0.35), Vector3(-0.2, 0.057, -0.35), Mk.mat([Color("#2f4b6e"), Color("#8a6a3a"), Color("#6b2f2a")][i], 0.8), Vector3(0, 8, 0))
		Mk.merge(dn)
		drawers.append({"n": dn, "open": false, "name": names[i], "z": dn.position.z})
		fl._usable("fx:w35:dr:%d" % i, Vector3(1.3, 0.2, 0.08), P(ic + Vector3(0, 0.245 + i * 0.255, 0.48)))
	_bankers(d, "st", ic + Vector3(0.48, 0.94, -0.25))
	Mk.box(n, Vector3(0.42, 0.01, 0.3), ic + Vector3(-0.3, 0.945, -0.05), Mk.mat(Color("#e9e4d6"), 0.85), Vector3(0, 6, 0))
	Mk.cyl(n, 0.006, 0.14, ic + Vector3(-0.05, 0.954, 0.05), Mk.mat(Color("#1d1e21"), 0.4), Vector3(0, 30, 90), -1.0, 8)
	# 동남쪽 읽는 자리
	an._sofa(n, _v(X1 - 0.05, -1.3), PI / 2.0, 1, Mk.fabric(Color("#5a3c32")))
	Mk.cyl(n, 0.2, 0.52, _v(51.6, -2.25, 0.26), dk, Vector3.ZERO, 0.17, 24)
	Mk.cyl(n, 0.22, 0.02, _v(51.6, -2.25, 0.53), Lux.marble_dark(), Vector3.ZERO, -1.0, 28)
	fl._block(Vector3(0.44, 0.55, 0.44), P(_v(51.6, -2.25, 0.27)))
	_art(n, Vector3(X1, LOFT + 1.7, -1.3), -90.0, 0.9, 0.7, [Color("#e3dccd"), Color("#6b2f2a")])
	for x: float in [48.2, 50.6]:
		for z: float in [-6.4, -2.4]:
			_down(d, x, z, 0.055)
	_om(d, Vector3(49.4, TOP - 0.8, -5.6), 6.0, 0.55)
	_om(d, Vector3(49.4, TOP - 0.8, -1.6), 5.0, 0.45)
	_fire(d, [[48.4, -5.6], [50.6, -5.6], [48.4, -1.8], [50.6, -1.8]])


## 은행원 스탠드 (황동 받침, 초록 유리 갓): 켜고 끈다 ("fx:w35:lamp:<id>")
func _bankers(d: Dictionary, id: String, c: Vector3) -> void:
	var lq := Node3D.new()
	lq.position = c
	(d.n as Node3D).add_child(lq)
	var br := Lux.brass()
	Mk.box(lq, Vector3(0.2, 0.02, 0.12), Vector3(0, 0.01, 0), br)
	Mk.cyl(lq, 0.009, 0.3, Vector3(0, 0.17, -0.03), br, Vector3.ZERO, -1.0, 10)
	Mk.cyl(lq, 0.12, 0.004, Vector3(0, 0.31, 0.02), br, Vector3(0, 0, 90), -1.0, 12)
	var shade := Node3D.new()
	shade.position = Vector3(0, 0.32, 0.02)
	shade.rotation_degrees.x = -12.0
	lq.add_child(shade)
	Mk.cyl(shade, 0.07, 0.3, Vector3(0, 0, 0), Mk.glass(Color(0.1, 0.42, 0.25, 0.85)), Vector3(0, 0, 90), -1.0, 18)
	Mk.box(shade, Vector3(0.28, 0.01, 0.08), Vector3(0, -0.06, 0), Mk.mat(Color("#f2efe6"), 0.5))
	var lm := Mk.glow(Color("#ffd9a0"), 1.8).duplicate() as StandardMaterial3D
	lm.emission_enabled = false
	var gq := Node3D.new()
	gq.transform = lq.transform * shade.transform
	live.add_child(gq)
	Mk.box(gq, Vector3(0.24, 0.004, 0.06), Vector3(0, -0.066, 0), lm)
	Mk.cyl(lq, 0.004, 0.08, Vector3(0.06, 0.2, -0.03), br, Vector3.ZERO, -1.0, 6)
	var om := OmniLight3D.new()
	om.position = c + Vector3(0, 0.22, 0.04)
	om.omni_range = 2.2
	om.light_energy = 0.7
	om.light_color = Color(1.0, 0.86, 0.66)
	om.visible = false
	add_child(om)
	lamps2[id] = {"on": false, "mat": lm, "light": om}
	fl._usable("fx:w35:lamp:" + id, Vector3(0.32, 0.4, 0.22), P(c + Vector3(0, 0.2, 0)))


func _ladder_next() -> void:
	var xs: Array = _lad.xs
	_lad.i = (int(_lad.i) + 1) % xs.size()
	var x: float = xs[_lad.i]
	var tw := create_tween()
	tw.tween_property(_lad.n, "position:x", x, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	(_lad.blk as Node3D).position.x = ControlRoom.O3.x + x
	var u: Node3D = fl.usables.get("fx:w35:ladder:st")
	if u != null:
		u.position.x = ControlRoom.O3.x + x
	Sfx.play("slide", -6.0, 0.8)


func _drawer(i: int) -> void:
	var dw: Dictionary = drawers[i]
	dw.open = not bool(dw.open)
	var tw := create_tween()
	tw.tween_property(dw.n, "position:z", float(dw.z) + (0.45 if bool(dw.open) else 0.0), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Sfx.play("slide", -6.0, 1.1 if bool(dw.open) else 0.95)


# --- 남쪽 방 --------------------------------------------------------------------------------------------

## 책상 위 모니터 (팔 받침): c 책상 위 면, 보는 쪽 yaw (모니터 앞이 보는 쪽)
func _monitor(n: Node3D, c: Vector3, yaw: float, on_m: Material) -> void:
	var q := _on_wall(n, c, yaw)
	var blk := Mk.mat(Color("#18191c"), 0.4, 0.3)
	Mk.box(q, Vector3(0.2, 0.012, 0.16), Vector3(0, 0.006, -0.06), blk)
	Mk.box(q, Vector3(0.035, 0.32, 0.03), Vector3(0, 0.17, -0.1), Mk.mat(Color("#b7bcc0"), 0.3, 0.7))
	Mk.box(q, Vector3(0.62, 0.37, 0.025), Vector3(0, 0.4, -0.07), blk)
	Mk.box(q, Vector3(0.6, 0.34, 0.002), Vector3(0, 0.405, -0.0565), on_m)
	Mk.box(q, Vector3(0.42, 0.012, 0.13), Vector3(0, 0.006, 0.22), Mk.mat(Color("#2a2c30"), 0.5))
	Mk.box(q, Vector3(0.06, 0.02, 0.1), Vector3(0.3, 0.01, 0.22), Mk.mat(Color("#2a2c30"), 0.45))


func _prj() -> void:
	var d: Dictionary = R["prj"]
	var n: Node3D = d.n
	var oak := Floors._surf("floor_wood", 0.625, 0.6, "floor_wood_n", 0.4, "floor_wood_r", Color("#d9bf98"), 0.2)
	var metal := Mk.mat(Color("#2b2e33"), 0.4, 0.5)
	var scr := Mk.mat(Color("#20303f"), 0.2, 0.2)
	# 마주 보는 긴 책상 (가운데 칸막이), 자리 여섯
	var bc := _v(16.8, 6.3)
	_table(n, bc, 4.8, 1.5, oak, "panel")
	Mk.soft(n, Vector3(4.6, 0.42, 0.04), bc + Vector3(0, 0.95, 0), Mk.fabric(Color("#5d6b78")), 0.015)
	Mk.box(n, Vector3(4.6, 0.04, 0.12), bc + Vector3(0, 0.74, 0), metal)
	for i in 3:
		var x := 15.2 + i * 1.6
		for sd: float in [-1.0, 1.0]:
			var face := 180.0 if sd < 0.0 else 0.0
			_monitor(n, Vector3(x, LOFT + 0.742, 6.3 + sd * 0.2), face, scr)
			_chair(n, _v(x, 6.3 + sd * 1.3), 0.0 if sd > 0.0 else PI, _v(x + 0.55, 6.3 + sd * 1.85), "mesh")
			if _rng.randf() < 0.6:
				Mk.cyl(n, 0.04, 0.1, _v(x - 0.4, 6.3 + sd * 0.45, 0.79), Mk.mat([Color("#f4f1ea"), Color("#2f4b6e"), Color("#c8523d")][i], 0.4), Vector3.ZERO, 0.036, 16)
	# 모형 탁자 (가게 건물 모형)
	var mc := _v(20.4, 6.4)
	_table(n, mc, 1.0, 1.6, Lux.walnut(), "post", 0.86, 0.0)
	var wm := Mk.mat(Color("#f1eee6"), 0.7)
	Mk.box(n, Vector3(0.8, 0.012, 1.3), mc + Vector3(0, 0.866, 0), Mk.mat(Color("#bfc6b0"), 0.9))
	Mk.box(n, Vector3(0.36, 0.24, 0.5), mc + Vector3(-0.1, 0.99, -0.2), wm)
	Mk.box(n, Vector3(0.36, 0.08, 0.5), mc + Vector3(-0.1, 1.15, -0.2), Mk.mat(Color("#c8523d"), 0.6))
	Mk.box(n, Vector3(0.22, 0.34, 0.3), mc + Vector3(0.18, 1.04, 0.35), wm)
	Mk.box(n, Vector3(0.6, 0.004, 0.1), mc + Vector3(0, 0.874, 0.15), Mk.mat(Color("#3a3d42"), 0.8))
	for k in 5:
		Mk.cyl(n, 0.025, 0.1, mc + Vector3(0.3, 0.92, -0.5 + k * 0.12), Mk.mat(Color("#55824a"), 0.7), Vector3.ZERO, 0.0, 8)
	# 서쪽 벽 선반 (서류철 · 상자), 북쪽 벽 할 일 판, 동쪽 벽 화면
	var sq := _on_wall(n, Vector3(X0, LOFT, 6.6), 90.0)
	for s in 5:
		var y := 0.3 + s * 0.4
		Mk.box(sq, Vector3(2.4, 0.025, 0.34), Vector3(0, y, 0.17), oak)
		if s < 4:
			_books(sq, Vector3(-1.18, y + 0.0125, 0.34), 2.36, 0.32, 0.36)
	for e: float in [-1.0, 1.0]:
		Mk.box(sq, Vector3(0.025, 1.95, 0.34), Vector3(e * 1.2, 0.3 + 0.975, 0.17), metal)
	fl._block(Vector3(0.36, 2.0, 2.44), P(Vector3(X0 + 0.18, LOFT + 1.0, 6.6)))
	_pinboard(n, Vector3(16.8, LOFT + 1.5, CS + 0.05), 0.0, 3.0, 1.1)
	_tv(d, "prj", Vector3(22.0, LOFT + 1.5, 5.8), -90.0, 1.45, 0.82, ["s:board", "s:share", "s:floor", "w"])
	# 큰 출력기 (남서쪽 구석)
	var pc := _v(14.2, 8.55)
	Mk.soft(n, Vector3(1.3, 0.3, 0.45), pc + Vector3(0, 0.95, 0), Mk.mat(Color("#2a2c30"), 0.4), 0.03)
	Mk.box(n, Vector3(1.2, 0.04, 0.02), pc + Vector3(0, 0.95, -0.23), Mk.mat(Color("#0d0f12"), 0.3))
	for e: float in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.05, 0.8, 0.3), pc + Vector3(e * 0.55, 0.4, 0), metal)
	Mk.box(n, Vector3(1.0, 0.004, 0.6), pc + Vector3(0, 0.6, -0.3), Mk.mat(Color("#f4f1ea"), 0.8), Vector3(-30, 0, 0))
	Mk.box(n, Vector3(0.12, 0.06, 0.002), pc + Vector3(0.45, 1.05, -0.226), Mk.glow(Color("#2f6fd0"), 0.6))
	fl._block(Vector3(1.3, 1.1, 0.6), P(pc + Vector3(0, 0.55, 0)))
	_plant(n, _v(21.55, 8.55))
	_slot(d, 16.8, 5.6, 4.2)
	_slot(d, 16.8, 7.0, 4.2)
	for x: float in [13.9, 20.5]:
		for z: float in [3.4, 6.0, 8.3]:
			_down(d, x, z)
	_om(d, Vector3(15.6, TOP - 0.8, 6.0), 6.5, 0.6)
	_om(d, Vector3(19.8, TOP - 0.8, 6.0), 6.0, 0.5)
	_fire(d, [[15.0, 4.3], [18.6, 4.3], [15.0, 7.6], [18.6, 7.6], [21.0, 6.0]])


func _pantry() -> void:
	var d: Dictionary = R["pan"]
	var n: Node3D = d.n
	var white := Mk.mat(Color("#f2f0ea"), 0.3)
	var oak := Floors._surf("floor_wood", 0.625, 0.55, "floor_wood_n", 0.4, "floor_wood_r", Color("#d9bf98"), 0.25)
	var quartz := Mk.mat(Color("#e9e6df"), 0.18)
	var ss := Mk.mat(Color("#c3c7cb"), 0.25, 0.8)
	var blk := Mk.mat(Color("#18191c"), 0.35, 0.3)
	# 남쪽 벽 아래 장 (흰 문, 참나무 걸레받이), 돌 상판
	var x0 := 22.1
	var x1 := 25.3
	var zb := ZS
	var cd := 0.62
	Mk.box(n, Vector3(x1 - x0, 0.1, cd - 0.06), Vector3((x0 + x1) / 2.0, LOFT + 0.05, zb - cd / 2.0 + 0.03), Mk.mat(Color("#2a2c30"), 0.6))
	Mk.box(n, Vector3(x1 - x0, 0.76, cd - 0.02), Vector3((x0 + x1) / 2.0, LOFT + 0.1 + 0.38, zb - cd / 2.0 + 0.01), white)
	var k := 6
	for i in k:
		var dx := x0 + (x1 - x0) * (i + 0.5) / k
		Mk.box(n, Vector3((x1 - x0) / k - 0.006, 0.72, 0.006), Vector3(dx, LOFT + 0.48, zb - cd - 0.003), white)
		Mk.box(n, Vector3(0.16, 0.012, 0.016), Vector3(dx, LOFT + 0.8, zb - cd - 0.014), ss)
	Mk.box(n, Vector3(x1 - x0 + 0.02, 0.03, cd + 0.02), Vector3((x0 + x1) / 2.0, LOFT + 0.875, zb - cd / 2.0), quartz)
	fl._block(Vector3(x1 - x0, 0.9, cd), P(Vector3((x0 + x1) / 2.0, LOFT + 0.45, zb - cd / 2.0)))
	# 뒤벽 타일 (상판과 위 장 사이)
	var tile := Mk.tex_mat(Mk.tiles(Color("#f4f2ec"), Color("#efece5"), Color("#cfcac0"), 128), 0.15)
	tile.uv1_triplanar = true
	tile.uv1_scale = Vector3(6.0, 6.0, 6.0)
	Mk.box(n, Vector3(x1 - x0, 0.62, 0.012), Vector3((x0 + x1) / 2.0, LOFT + 0.89 + 0.31, zb - 0.006), tile)
	# 위 장 (문 여섯) 과 그 아래 불빛 줄
	_cabinet(d, "pan", Vector3((x0 + x1) / 2.0, LOFT + 1.52, zb), 180.0, x1 - x0, 0.72, 0.34)
	cabs["pan"].name = "찬장"
	Mk.box(n, Vector3(x1 - x0 - 0.1, 0.004, 0.02), Vector3((x0 + x1) / 2.0, LOFT + 1.516, zb - 0.28), d.lamp)
	# 개수대 (상판 아래로 들어간 통, 꺾인 수전), 물줄기
	var sc := Vector3(23.2, LOFT + 0.89, zb - 0.32)
	Mk.box(n, Vector3(0.56, 0.004, 0.4), sc + Vector3(0, 0.001, 0), Mk.mat(Color("#3a3d42"), 0.2, 0.7))
	Mk.box(n, Vector3(0.52, 0.18, 0.36), sc + Vector3(0, -0.09, 0), Mk.mat(Color("#9aa0a5"), 0.25, 0.8))
	Mk.cyl(n, 0.025, 0.004, sc + Vector3(0, 0.004, 0), Mk.mat(Color("#2a2c30"), 0.3, 0.6), Vector3.ZERO, -1.0, 14)
	Mk.cyl(n, 0.022, 0.06, sc + Vector3(0, 0.03, 0.25), ss, Vector3.ZERO, -1.0, 14)
	Mk.tube(n, [sc + Vector3(0, 0.06, 0.25), sc + Vector3(0, 0.36, 0.25), sc + Vector3(0, 0.4, 0.17), sc + Vector3(0, 0.33, 0.06)], 0.012, ss)
	Mk.box(n, Vector3(0.02, 0.016, 0.1), sc + Vector3(0.04, 0.2, 0.25), ss, Vector3(0, 0, -20))
	_sink_n = Node3D.new()
	_sink_n.position = sc + Vector3(0, 0.17, 0.06)
	live.add_child(_sink_n)
	Mk.cyl(_sink_n, 0.006, 0.32, Vector3.ZERO, Mk.glass(Color(0.8, 0.9, 1.0, 0.55)), Vector3.ZERO, -1.0, 10)
	_sink_n.visible = false
	fl._usable("fx:w35:sink:pan", Vector3(0.5, 0.3, 0.4), P(sc + Vector3(0, 0.15, 0)))
	Mk.box(n, Vector3(0.12, 0.1, 0.04), sc + Vector3(0.38, 0.05, 0.22), Mk.mat(Color("#f4f1ea"), 0.4))
	# 전기 주전자 · 컵 받침
	var kc := Vector3(22.45, LOFT + 0.89, zb - 0.3)
	Mk.cyl(n, 0.08, 0.02, kc + Vector3(0, 0.01, 0), blk, Vector3.ZERO, -1.0, 20)
	Mk.cyl(n, 0.075, 0.2, kc + Vector3(0, 0.12, 0), ss, Vector3.ZERO, 0.065, 22)
	Mk.tube(n, [kc + Vector3(0, 0.2, 0.075), kc + Vector3(0, 0.24, 0.12), kc + Vector3(0, 0.08, 0.11), kc + Vector3(0, 0.04, 0.075)], 0.012, blk)
	Mk.box(n, Vector3(0.03, 0.03, 0.05), kc + Vector3(0, 0.2, -0.09), ss, Vector3(30, 0, 0))
	var kled := Mk.glow(Color("#3a8bff"), 1.6).duplicate() as StandardMaterial3D
	kled.emission_enabled = false
	Mk.box(n, Vector3(0.012, 0.006, 0.004), kc + Vector3(0.0, 0.035, -0.078), kled)
	var steam := _steam(kc + Vector3(0, 0.26, -0.1))
	_kt = {"steam": steam, "led": kled}
	fl._usable("fx:w35:kettle:pan", Vector3(0.22, 0.28, 0.22), P(kc + Vector3(0, 0.12, 0)))
	for j in 4:
		Mk.cyl(n, 0.04, 0.09, kc + Vector3(0.22 + (j % 2) * 0.1, 0.045, -0.05 + int(j / 2.0) * 0.1), Mk.mat([Color("#f4f1ea"), Color("#2f4b6e")][j % 2], 0.3), Vector3.ZERO, 0.035, 16)
	# 커피 머신 (원두 통, 화면, 추출구, 잔 받침, 컵)
	var cc := Vector3(24.0, LOFT + 0.89, zb - 0.32)
	Mk.soft(n, Vector3(0.32, 0.42, 0.42), cc + Vector3(0, 0.21, 0), Mk.mat(Color("#2b2e33"), 0.3, 0.5), 0.03)
	Mk.box(n, Vector3(0.3, 0.12, 0.38), cc + Vector3(0, 0.06, -0.02), ss)
	Mk.box(n, Vector3(0.22, 0.012, 0.16), cc + Vector3(0, 0.03, -0.15), Mk.mat(Color("#1d1e21"), 0.4, 0.6))
	Mk.cyl(n, 0.1, 0.12, cc + Vector3(0, 0.48, 0.06), Mk.glass(Color(0.3, 0.22, 0.15, 0.6)), Vector3.ZERO, 0.08, 18)
	Mk.box(n, Vector3(0.14, 0.08, 0.004), cc + Vector3(0, 0.33, -0.212), Mk.mat(Color("#0d0f12"), 0.1, 0.3))
	var cled := Mk.glow(Color("#ffb347"), 1.0).duplicate() as StandardMaterial3D
	Mk.box(n, Vector3(0.12, 0.06, 0.002), cc + Vector3(0, 0.33, -0.2145), cled)
	Mk.box(n, Vector3(0.08, 0.04, 0.06), cc + Vector3(0, 0.2, -0.17), ss)
	var cup := Node3D.new()
	cup.position = cc + Vector3(0, 0.036, -0.15)
	live.add_child(cup)
	Mk.cyl(cup, 0.04, 0.08, Vector3(0, 0.04, 0), Mk.mat(Color("#f4f1ea"), 0.3), Vector3.ZERO, 0.032, 18)
	Mk.cyl(cup, 0.036, 0.004, Vector3(0, 0.075, 0), Mk.mat(Color("#4a2c1a"), 0.3), Vector3.ZERO, -1.0, 16)
	cup.visible = false
	var stream := Node3D.new()
	stream.position = cc + Vector3(0, 0.15, -0.17)
	live.add_child(stream)
	Mk.cyl(stream, 0.004, 0.09, Vector3.ZERO, Mk.mat(Color("#3a2114"), 0.2), Vector3.ZERO, -1.0, 8)
	stream.visible = false
	_cf = {"cup": cup, "stream": stream, "led": cled, "steam": _steam(cc + Vector3(0, 0.13, -0.15))}
	fl._usable("fx:w35:coffee:pan", Vector3(0.32, 0.42, 0.3), P(cc + Vector3(0, 0.21, -0.1)))
	# 전자레인지 (문, 손잡이, 조작판, 돌아가는 접시, 안의 불)
	var mc := Vector3(24.8, LOFT + 0.89, zb - 0.3)
	Mk.soft(n, Vector3(0.5, 0.3, 0.38), mc + Vector3(0, 0.15, 0), Mk.mat(Color("#2b2e33"), 0.35, 0.4), 0.015)
	Mk.box(n, Vector3(0.34, 0.24, 0.004), mc + Vector3(-0.06, 0.15, -0.191), Mk.glass(Color(0.05, 0.06, 0.07, 0.75)))
	Mk.box(n, Vector3(0.1, 0.24, 0.004), mc + Vector3(0.18, 0.15, -0.191), Mk.mat(Color("#1d1e21"), 0.35))
	Mk.box(n, Vector3(0.06, 0.03, 0.002), mc + Vector3(0.18, 0.24, -0.1935), Mk.glow(Color("#7fe3a0"), 0.8))
	Mk.box(n, Vector3(0.016, 0.2, 0.02), mc + Vector3(0.115, 0.15, -0.2), ss)
	var mlight := Mk.glow(Color("#ffe3a0"), 0.9).duplicate() as StandardMaterial3D
	mlight.emission_enabled = false
	Mk.box(n, Vector3(0.32, 0.005, 0.3), mc + Vector3(-0.06, 0.28, 0.0), mlight)
	var plate := Node3D.new()
	plate.position = mc + Vector3(-0.06, 0.03, 0.0)
	live.add_child(plate)
	Mk.cyl(plate, 0.13, 0.006, Vector3.ZERO, Mk.glass(Color(0.85, 0.92, 0.95, 0.5)), Vector3.ZERO, -1.0, 24)
	Mk.box(plate, Vector3(0.12, 0.05, 0.09), Vector3(0.02, 0.03, 0.0), Mk.mat(Color("#c8523d"), 0.5))
	_mw = {"plate": plate, "light": mlight}
	fl._usable("fx:w35:micro:pan", Vector3(0.5, 0.3, 0.3), P(mc + Vector3(0, 0.15, -0.08)))
	# 냉장고 (남동쪽 구석, 앞이 -z): 문 하나가 열린다
	var fc := Vector3(25.65, LOFT, zb)
	var fw := 0.68
	var fh := 1.85
	var fdp := 0.68
	Mk.box(n, Vector3(fw, fh, fdp - 0.04), fc + Vector3(0, fh / 2.0, -fdp / 2.0), Mk.mat(Color("#d9dcdf"), 0.3, 0.6))
	Mk.box(n, Vector3(fw - 0.06, fh - 0.12, 0.02), fc + Vector3(0, fh / 2.0, -fdp + 0.07), Mk.mat(Color("#f2f2ef"), 0.5))
	for s in 4:
		Mk.box(n, Vector3(fw - 0.08, 0.008, fdp - 0.12), fc + Vector3(0, 0.3 + s * 0.38, -fdp / 2.0), Mk.glass(Color(0.85, 0.92, 0.95, 0.4)))
		for j in 3:
			Mk.cyl(n, 0.035, 0.22, fc + Vector3(-0.2 + j * 0.16, 0.42 + s * 0.38, -fdp / 2.0 - 0.05), Mk.mat([Color("#3f8f5b"), Color("#f4f1ea"), Color("#c8523d"), Color("#2f6fd0")][(s + j) % 4], 0.3), Vector3.ZERO, 0.03, 14)
	var fp := Node3D.new()
	fp.position = fc + Vector3(fw / 2.0 - 0.005, 0.02, -fdp + 0.02)
	live.add_child(fp)
	Mk.soft(fp, Vector3(fw - 0.01, fh - 0.04, 0.05), Vector3(-(fw - 0.01) / 2.0, (fh - 0.04) / 2.0, -0.025), Mk.mat(Color("#c3c7cb"), 0.25, 0.8), 0.01)
	Mk.box(fp, Vector3(0.02, 0.6, 0.03), Vector3(-fw + 0.06, 1.05, -0.07), Mk.mat(Color("#9aa0a5"), 0.25, 0.85))
	for s in 3:
		Mk.box(fp, Vector3(fw - 0.12, 0.08, 0.08), Vector3(-(fw - 0.01) / 2.0, 0.4 + s * 0.45, 0.04), Mk.mat(Color("#eef0f0"), 0.4))
	Mk.merge(fp)
	fl._block(Vector3(fw, fh, fdp), P(fc + Vector3(0, fh / 2.0, -fdp / 2.0)))
	fl._usable("fx:w35:cab:fridge", Vector3(fw - 0.1, 1.2, 0.1), P(fc + Vector3(0, 1.0, -fdp - 0.06)))
	cabs["fridge"] = {"leaves": [fp], "ang": [0.0], "open": false, "name": "냉장고", "sides": [-1.0], "swing": 105.0}
	# 동쪽 벽 분리수거함 셋, 서쪽 벽 간식 선반, 알림판
	for j in 3:
		var bz := 4.6 + j * 0.5
		Mk.box(n, Vector3(0.4, 0.62, 0.44), _v(25.78, bz, 0.31), Mk.mat(Color("#d9d6cf"), 0.5))
		Mk.box(n, Vector3(0.42, 0.04, 0.46), _v(25.78, bz, 0.64), Mk.mat([Color("#2f6fd0"), Color("#3f8f5b"), Color("#8a8f94")][j], 0.4))
		Mk.box(n, Vector3(0.004, 0.08, 0.2), _v(25.577, bz, 0.5), Mk.mat(Color("#2a2c30"), 0.5))
	fl._block(Vector3(0.44, 0.66, 1.5), P(_v(25.78, 5.1, 0.33)))
	var sq := _on_wall(n, Vector3(22.1, LOFT, 6.4), 90.0)
	for s in 4:
		var y := 0.9 + s * 0.36
		Mk.box(sq, Vector3(1.4, 0.025, 0.3), Vector3(0, y, 0.15), oak)
		for j in 6:
			Mk.box(sq, Vector3(0.16, 0.22, 0.12), Vector3(-0.58 + j * 0.23, y + 0.12, 0.15), Mk.mat([Color("#c8523d"), Color("#f5d76e"), Color("#2f6fd0"), Color("#3f8f5b"), Color("#8a6a3a"), Color("#e8e2d4")][(s * 2 + j) % 6], 0.5))
	for e: float in [-1.0, 1.0]:
		Mk.box(sq, Vector3(0.02, 1.4, 0.3), Vector3(e * 0.71, 0.9 + 0.68, 0.15), metal_of())
	fl._block(Vector3(0.32, 1.5, 1.44), P(Vector3(22.26, LOFT + 1.6, 6.4)))
	_pinboard(n, Vector3(22.1, LOFT + 1.55, 4.3), 90.0, 1.0, 0.7)
	_tv(d, "pan", Vector3(25.0, LOFT + 1.75, CS + 0.05), 0.0, 1.0, 0.58, ["s:pan", "w", "s:sched"])
	# 둥근 카페 탁자와 의자 셋
	var tc := _v(24.0, 5.5)
	Mk.cyl(n, 0.42, 0.03, tc + Vector3(0, 0.735, 0), Lux.marble_dark(), Vector3.ZERO, -1.0, 36)
	Mk.cyl(n, 0.04, 0.7, tc + Vector3(0, 0.37, 0), Lux.brass(), Vector3.ZERO, -1.0, 16)
	Mk.cyl(n, 0.24, 0.02, tc + Vector3(0, 0.01, 0), Lux.brass(), Vector3.ZERO, -1.0, 28)
	fl._block(Vector3(0.84, 0.75, 0.84), P(tc + Vector3(0, 0.375, 0)))
	for j in 3:
		var t := TAU * j / 3.0 + 0.5
		_ring(n, tc + Vector3(cos(t), 0, sin(t)) * 0.72, tc, "sled", 0.5)
	_drum(d, tc + Vector3(0, 1.75, 0), 0.3)
	for x: float in [22.8, 25.2]:
		for z: float in [3.4, 7.6]:
			_down(d, x, z)
	_om(d, Vector3(24.0, TOP - 0.8, 6.2), 5.5, 0.6)
	_fire(d, [[24.0, 4.2], [24.0, 7.6]])


func metal_of() -> Material:
	return Mk.mat(Color("#2b2e33"), 0.4, 0.5)


## 김 (가는 흰 기둥 셋, 처음엔 숨김)
func _steam(c: Vector3) -> Node3D:
	var s := Node3D.new()
	s.position = c
	live.add_child(s)
	var m := Mk.glass(Color(1, 1, 1, 0.16))
	for k in 3:
		Mk.cyl(s, 0.02 + k * 0.006, 0.12, Vector3((k - 1) * 0.015, 0.06 + k * 0.05, 0), m, Vector3(0, 0, (k - 1) * 12.0), 0.01, 10)
	s.visible = false
	return s


func _coffee() -> String:
	if _coffee_t > 0.0:
		return "커피를 내리고 있어요"
	_coffee_t = 6.0
	(_cf.cup as Node3D).visible = true
	(_cf.stream as Node3D).visible = false
	Sfx.play("click", -4.0, 1.2)
	Sfx.play("dryer", -12.0, 0.75)
	return "커피를 내려요. 잠깐 기다려 주세요"


func _coffee_tick() -> void:
	(_cf.stream as Node3D).visible = _coffee_t > 0.6 and _coffee_t < 4.6
	(_cf.led as StandardMaterial3D).emission = Color("#7fe3a0") if _coffee_t <= 0.0 else Color("#ffb347")
	if _coffee_t <= 0.0:
		(_cf.stream as Node3D).visible = false
		(_cf.steam as Node3D).visible = true
		get_tree().create_timer(6.0).timeout.connect(func() -> void: (_cf.steam as Node3D).visible = false)
		Sfx.play("chime", -8.0, 1.3)


func _micro() -> String:
	if _micro_t > 0.0:
		return ""
	_micro_t = 20.0
	(_mw.light as StandardMaterial3D).emission_enabled = true
	Sfx.play("click", -4.0, 0.9)
	Sfx.play("dryer", -16.0, 0.6)
	return "20초 동안 데워요"


func _kettle() -> String:
	if _kettle_t > 0.0:
		return ""
	_kettle_t = 9.0
	(_kt.led as StandardMaterial3D).emission_enabled = true
	Sfx.play("click", -4.0, 1.4)
	Sfx.play("dryer", -18.0, 0.5)
	return "물을 끓여요"


func _big() -> void:
	var d: Dictionary = R["big"]
	var n: Node3D = d.n
	var c := _v(30.75, 5.7)
	var t := _table(n, c, 6.0, 1.4, Lux.walnut(), "panel")
	Mk.box(t, Vector3(5.6, 0.006, 0.36), Vector3(0, 0.742, 0), Lux.marble_dark())
	Mk.box(t, Vector3(0.5, 0.012, 0.18), Vector3(0, 0.75, 0), Mk.mat(Color("#1d1e21"), 0.4, 0.4))
	var micm := Mk.glow(Color("#3a3d42"), 1.4).duplicate() as StandardMaterial3D
	micm.albedo_color = Color("#3a3d42")
	micm.emission_enabled = false
	mics.mat = micm
	for i in 7:
		var x := 28.29 + i * 0.82
		for sd: float in [-1.0, 1.0]:
			var z := 5.7 + sd * 1.25
			_chair(n, _v(x, z), 0.0 if sd > 0.0 else PI, _v(x, z + sd * 0.6), "exec")
			# 자리 마이크: 받침, 버튼, 목, 끝, 빨간 고리
			var mz := 5.7 + sd * 0.48
			Mk.box(n, Vector3(0.09, 0.025, 0.12), _v(x + 0.22, mz, 0.7525), Mk.mat(Color("#1d1e21"), 0.4, 0.4))
			Mk.tube(n, [_v(x + 0.22, mz, 0.765), _v(x + 0.22, mz, 0.95), _v(x + 0.22, mz + sd * 0.1, 1.06)], 0.004, Mk.mat(Color("#2a2c30"), 0.35, 0.5))
			Mk.cyl(n, 0.009, 0.012, _v(x + 0.22, mz + sd * 0.11, 1.07), micm, Vector3(90, 0, 0), -1.0, 12)
			Mk.box(n, Vector3(0.21, 0.006, 0.28), _v(x, 5.7 + sd * 0.42, 0.743), Mk.mat(Color("#f4f1ea"), 0.8))
	_chair(n, _v(27.2, 5.7), -PI / 2.0, _v(26.6, 5.7), "exec")
	_chair(n, _v(34.3, 5.7), PI / 2.0, _v(34.3, 6.4), "exec")
	fl._usable("fx:w35:mic:big", Vector3(0.5, 0.1, 0.3), P(c + Vector3(-2.8, 0.78, 0)))
	_carafe(n, c + Vector3(-1.2, 0.74, 0))
	_carafe(n, c + Vector3(1.2, 0.74, 0))
	# 동쪽 벽 화면 둘과 아래 장, 서쪽 벽 그림, 북쪽 벽 시계
	_tv(d, "big", Vector3(35.4, LOFT + 1.6, 4.78), -90.0, 1.68, 0.95, ["s:a_big", "s:rep", "w", _cam_pg("대회의실")])
	_tv(d, "big2", Vector3(35.4, LOFT + 1.6, 6.62), -90.0, 1.68, 0.95, ["s:rep", "s:share", "s:sched", "s:floor"])
	_cabinet(d, "big", Vector3(35.4 - 0.045, LOFT, 5.7), -90.0, 2.6)
	cabs["big"].name = "장"
	_art(n, Vector3(26.1, LOFT + 1.75, 5.9), 90.0, 1.9, 1.15, [Color("#e3dccd"), Color("#2f4b6e"), Color("#c8523d")])
	_clock(n, Vector3(30.75, LOFT + 2.4, CS + 0.05), 0.0)
	_plant(n, _v(26.6, 8.5))
	_plant(n, _v(34.9, 8.5))
	_linear(d, _v(29.25, 5.7, 2.0), 2.6)
	_linear(d, _v(32.25, 5.7, 2.0), 2.6)
	for x: float in [27.2, 29.25, 32.25, 34.3]:
		for z: float in [3.2, 8.2]:
			_down(d, x, z)
	_om(d, Vector3(28.6, TOP - 0.8, 5.7), 6.5, 0.6)
	_om(d, Vector3(32.9, TOP - 0.8, 5.7), 6.5, 0.6)
	_fire(d, [[27.8, 4.0], [30.75, 4.0], [33.7, 4.0], [27.8, 7.6], [30.75, 7.6], [33.7, 7.6]])


## 아치 스탠드 (대리석 받침, 휜 대, 둥근 갓): 켜고 끈다
func _floor_lamp(d: Dictionary, id: String, c: Vector3, reach: Vector3) -> void:
	var n: Node3D = d.n
	var br := Lux.brass()
	Mk.cyl(n, 0.16, 0.06, c + Vector3(0, 0.03, 0), Lux.marble_dark(), Vector3.ZERO, -1.0, 24)
	var top := c + Vector3(reach.x * 0.4, 1.75, reach.z * 0.4)
	var tip := c + Vector3(reach.x, 1.45, reach.z)
	Mk.tube(n, [c + Vector3(0, 0.06, 0), c + Vector3(0, 1.2, 0), top, tip], 0.012, br)
	Mk.cyl(n, 0.17, 0.16, tip + Vector3(0, -0.08, 0), Mk.mat(Color("#2a2c30"), 0.4, 0.4), Vector3.ZERO, 0.06, 28)
	var lm := Mk.glow(Color("#ffe0b0"), 1.8).duplicate() as StandardMaterial3D
	Mk.cyl(n, 0.16, 0.004, tip + Vector3(0, -0.158, 0), lm, Vector3.ZERO, -1.0, 24)
	var om := OmniLight3D.new()
	om.position = tip + Vector3(0, -0.35, 0)
	om.omni_range = 2.6
	om.light_energy = 0.6
	om.light_color = Color(1.0, 0.88, 0.7)
	add_child(om)
	lamps2[id] = {"on": true, "mat": lm, "light": om}
	fl._block(Vector3(0.34, 1.8, 0.34), P(c + Vector3(0, 0.9, 0)))
	fl._usable("fx:w35:lamp:" + id, Vector3(0.3, 0.5, 0.3), P(c + Vector3(0, 0.9, 0)))


func _m5() -> void:
	var d: Dictionary = R["m5"]
	var n: Node3D = d.n
	# 문 앞 (x 35.5–37.0, z 2.45–3.9)은 비워 둔다. 남쪽 벽 세 자리 소파, 마주 보는 안락의자 둘, 낮은 탁자, 깔개
	var cloth := Mk.fabric(Color("#6f7d6a"))
	Mk.box(n, Vector3(2.8, 0.008, 3.2), _v(37.6, 6.7, 0.004), Mk.fabric(Color("#c9bba4")))
	Mk.box(n, Vector3(2.6, 0.012, 3.0), _v(37.6, 6.7, 0.006), Mk.fabric(Color("#ddd2bf")))
	an._sofa(n, _v(37.6, ZS - 0.05), 0.0, 3, cloth)
	an._sofa(n, _v(36.75, 4.5), PI, 1, Mk.fabric(Color("#8a6a4a")))
	an._sofa(n, _v(38.45, 4.5), PI, 1, Mk.fabric(Color("#8a6a4a")))
	var tc := _v(37.6, 6.6)
	Mk.soft(n, Vector3(1.1, 0.04, 0.6), tc + Vector3(0, 0.4, 0), Lux.walnut(), 0.01)
	Mk.box(n, Vector3(1.0, 0.02, 0.5), tc + Vector3(0, 0.15, 0), Lux.walnut_dark())
	for ex: float in [-1.0, 1.0]:
		for ez: float in [-1.0, 1.0]:
			Mk.cyl(n, 0.018, 0.38, tc + Vector3(ex * 0.48, 0.19, ez * 0.24), Lux.brass(), Vector3.ZERO, 0.014, 10)
	Mk.box(n, Vector3(0.3, 0.04, 0.22), tc + Vector3(-0.2, 0.44, 0.05), Mk.mat(Color("#2f4b6e"), 0.7), Vector3(0, 12, 0))
	Mk.cyl(n, 0.08, 0.06, tc + Vector3(0.25, 0.45, -0.05), Mk.mat(Color("#e9e1d2"), 0.4), Vector3.ZERO, 0.06, 18)
	fl._block(Vector3(1.1, 0.45, 0.6), P(tc + Vector3(0, 0.22, 0)))
	_tv(d, "m5", Vector3(39.5, LOFT + 1.45, 6.6), -90.0, 1.45, 0.82, ["s:a_m5", "w", _cam_pg("회의실 5")])
	_floor_lamp(d, "m5", _v(39.1, 8.6), Vector3(-0.55, 0, -0.35))
	_art(n, Vector3(35.5, LOFT + 1.6, 6.6), 90.0, 1.2, 0.9, [Color("#ece4d4"), Color("#a8573a"), Color("#2b3a4a")])
	_plant(n, _v(35.95, 8.55))
	_drum(d, tc + Vector3(0, 2.0, 0), 0.45)
	for x: float in [36.3, 38.8]:
		for z: float in [3.3, 8.3]:
			_down(d, x, z)
	_om(d, Vector3(37.5, TOP - 0.8, 5.8), 6.0, 0.55)
	_fire(d, [[37.5, 4.2], [37.5, 7.6]])


func _m6() -> void:
	var d: Dictionary = R["m6"]
	var n: Node3D = d.n
	# 문 앞 (x 41.8–43.1, z 2.45–3.9)은 비워 둔다
	var c := _v(41.35, 6.2)
	_table(n, c, 1.0, 1.0, Lux.walnut(), "pedestal")
	_ring(n, _v(41.35, 5.45), c, "mesh", 0.5)
	_ring(n, _v(41.35, 6.95), c, "mesh", 0.5)
	an._sofa(n, _v(39.65, 4.9), -PI / 2.0, 2, Mk.fabric(Color("#86624f")))
	_tv(d, "m6", Vector3(41.35, LOFT + 1.45, ZS), 180.0, 1.2, 0.68, ["s:a_m6", "w", _cam_pg("회의실 6")])
	_felt(n, Vector3(43.1, LOFT, 4.3), Vector3(43.1, LOFT, 8.6), Vector3(-1, 0, 0), 0.9, 0.5, 3, [Color("#a07a5a"), Color("#c9a77c"), Color("#7f5c4a")])
	Mk.box(n, Vector3(0.21, 0.006, 0.28), c + Vector3(0.1, 0.742, -0.2), Mk.mat(Color("#f4f1ea"), 0.8), Vector3(0, -8, 0))
	Mk.cyl(n, 0.04, 0.1, c + Vector3(-0.25, 0.79, 0.15), Mk.mat(Color("#f4f1ea"), 0.3), Vector3.ZERO, 0.036, 16)
	_plant(n, _v(42.65, 8.55))
	_drum(d, c + Vector3(0, 1.95, 0), 0.32)
	for x: float in [40.3, 42.4]:
		for z: float in [4.6, 8.3]:
			_down(d, x, z)
	_om(d, Vector3(41.3, TOP - 0.8, 6.0), 5.5, 0.55)
	_fire(d, [[41.3, 4.4], [41.3, 7.6]])


func _m7() -> void:
	var d: Dictionary = R["m7"]
	var n: Node3D = d.n
	var c := _v(48.0, 5.7)
	_table(n, c, 5.0, 1.3, Lux.walnut(), "panel")
	Mk.box(n, Vector3(0.5, 0.012, 0.18), c + Vector3(1.6, 0.746, 0), Mk.mat(Color("#1d1e21"), 0.4, 0.4))
	for i in 5:
		var x := 46.0 + i * 1.0
		_ring(n, _v(x, 4.5), _v(x, 5.7), "mesh", 0.6)
		_ring(n, _v(x, 6.9), _v(x, 5.7), "mesh", 0.6)
	_tv(d, "m7", Vector3(X1, LOFT + 1.55, 4.75), -90.0, 1.68, 0.95, ["s:vc7", "s:share", "w", _cam_pg("회의실 7")])
	_tv(d, "m7b", Vector3(X1, LOFT + 1.55, 6.65), -90.0, 1.68, 0.95, ["s:vc7b", "s:rep", "s:sched", "s:floor"])
	var cq := _on_wall(n, Vector3(X1, LOFT + 2.15, 5.7), -90.0)
	Mk.box(cq, Vector3(0.62, 0.06, 0.07), Vector3(0, 0, 0.09), Mk.mat(Color("#1d1e21"), 0.35, 0.3))
	Mk.box(cq, Vector3(0.58, 0.04, 0.004), Vector3(0, 0, 0.126), Mk.mat(Color("#0b0c0e"), 0.08, 0.3))
	Mk.box(cq, Vector3(0.06, 0.08, 0.06), Vector3(0, -0.06, 0.04), Mk.mat(Color("#2a2c30"), 0.4))
	_cabinet(d, "m7", Vector3(X1, LOFT, 5.7), -90.0, 2.4, 0.6)
	cabs["m7"].name = "장"
	_felt(n, Vector3(44.0, LOFT, ZS), Vector3(51.5, LOFT, ZS), Vector3(0, 0, -1), 0.95, 0.5, 3, [Color("#323b4d"), Color("#4a5568"), Color("#5d6b78")])
	_wb(d, "m7", Vector3(43.2, LOFT + 1.5, 6.0), 90.0, 2.4, 1.2, "지점 회의", "강촌 지점: 겨울 손님 늘어남\n본사: 새 인형 다음 달\n정비: 집게 부품 열 개 주문")
	_plant(n, _v(51.55, 8.55))
	_plant(n, _v(43.65, 8.55))
	_linear(d, _v(46.75, 5.7, 2.0), 2.2)
	_linear(d, _v(49.25, 5.7, 2.0), 2.2)
	for x: float in [44.6, 47.2, 49.8]:
		for z: float in [3.3, 8.3]:
			_down(d, x, z)
	_om(d, Vector3(46.3, TOP - 0.8, 5.7), 6.0, 0.55)
	_om(d, Vector3(50.0, TOP - 0.8, 5.7), 6.0, 0.55)
	_fire(d, [[45.2, 4.2], [48.0, 4.2], [50.8, 4.2], [45.2, 7.6], [48.0, 7.6], [50.8, 7.6]])


# --- END ---
