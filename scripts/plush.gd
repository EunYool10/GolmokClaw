class_name Plush
extends RefCounted
## Plush types, their soft-toy models and their physics bodies.
## Models face +Z. Sizes are in metres (a normal plush is about 16 cm tall).

static var TYPES: Array = [
	{"id": "bear", "name": "밤톨 곰", "s": 1.0, "w": 14, "c": Color("#8a5a3b"), "c2": Color("#e2c19c")},
	{"id": "cat", "name": "치즈 고양이", "s": 0.95, "w": 14, "c": Color("#efa04e"), "c2": Color("#fff4e4")},
	{"id": "rabbit", "name": "솜 토끼", "s": 0.95, "w": 13, "c": Color("#f3f0ec"), "c2": Color("#f4b5c2")},
	{"id": "chick", "name": "삐약 병아리", "s": 0.92, "w": 13, "c": Color("#ffd94d"), "c2": Color("#f08a2c")},
	{"id": "frog", "name": "연못 개구리", "s": 1.0, "w": 12, "c": Color("#7cc35a"), "c2": Color("#edf6cf")},
	{"id": "penguin", "name": "꼬마 펭귄", "s": 0.95, "w": 11, "c": Color("#33425f"), "c2": Color("#f7f6f1")},
	{"id": "pig", "name": "꿀꿀 돼지", "s": 1.0, "w": 11, "c": Color("#f6aab9"), "c2": Color("#e7859b")},
	{"id": "panda", "name": "대나무 판다", "s": 1.05, "w": 8, "c": Color("#f6f5f1"), "c2": Color("#2a2a2e")},
	{"id": "dino", "name": "아기 공룡", "s": 1.3, "w": 4, "c": Color("#5db389"), "c2": Color("#f2d27a")},
	{"id": "whale", "name": "큰 고래", "s": 1.45, "w": 3, "c": Color("#5b8fd6"), "c2": Color("#eef3fb")},
]

static var _cache: Dictionary = {}
static var _pm: PhysicsMaterial


static func has_id(id: String) -> bool:
	for t in TYPES:
		if t.id == id:
			return true
	return false


static func by_id(id: String) -> Dictionary:
	for t in TYPES:
		if t.id == id:
			return t
	return TYPES[0]


static func rare(t: Dictionary) -> bool:
	return int(t.w) <= 4


static func pick(rng: RandomNumberGenerator) -> Dictionary:
	var total := 0
	for t in TYPES:
		total += int(t.w)
	var r := rng.randi_range(1, total)
	for t in TYPES:
		r -= int(t.w)
		if r <= 0:
			return t
	return TYPES[0]


## Collision spheres: [radius, centre]. The first two are the main body.
static func shapes(t: Dictionary) -> Array:
	var s: float = t.s
	match t.id:
		"chick":
			return [[0.054 * s, Vector3.ZERO], [0.04 * s, Vector3(0, 0.058 * s, 0.004 * s)]]
		"penguin":
			return [[0.05 * s, Vector3.ZERO], [0.045 * s, Vector3(0, 0.06 * s, 0)]]
		"frog":
			return [[0.047 * s, Vector3.ZERO], [0.05 * s, Vector3(0, 0.056 * s, 0.004 * s)]]
		"rabbit":
			return [[0.046 * s, Vector3.ZERO], [0.05 * s, Vector3(0, 0.062 * s, 0.003 * s)], [0.02 * s, Vector3(0, 0.135 * s, -0.004 * s)]]
		"dino":
			return [[0.048 * s, Vector3.ZERO], [0.046 * s, Vector3(0, 0.062 * s, 0.012 * s)], [0.024 * s, Vector3(0, -0.016 * s, -0.075 * s)]]
		"whale":
			return [[0.052 * s, Vector3(0, 0, 0.035 * s)], [0.05 * s, Vector3(0, 0, -0.035 * s)], [0.028 * s, Vector3(0, 0.012 * s, -0.098 * s)]]
	return [[0.046 * s, Vector3.ZERO], [0.05 * s, Vector3(0, 0.062 * s, 0.003 * s)]]


static func bottom(t: Dictionary) -> float:
	var m := 0.0
	for e in shapes(t):
		m = minf(m, (e[1] as Vector3).y - float(e[0]))
	return m


static func make_body(t: Dictionary) -> RigidBody3D:
	if _pm == null:
		_pm = PhysicsMaterial.new()
		_pm.friction = 0.9
		_pm.bounce = 0.0
	var b := RigidBody3D.new()
	var s: float = t.s
	b.mass = 0.14 * s * s * s
	b.collision_layer = 2
	b.collision_mask = 1 | 2 | 4
	b.linear_damp = 0.4
	b.angular_damp = 1.6
	b.physics_material_override = _pm
	var sh := shapes(t)
	for e in sh:
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = e[0]
		cs.shape = sp
		cs.position = e[1]
		b.add_child(cs)
	var c0: Vector3 = sh[0][1]
	var c1: Vector3 = sh[1][1]
	var gc := (c0 + c1) * 0.5
	var rr: float = (float(sh[0][0]) + float(sh[1][0])) * 0.5 + c0.distance_to(c1) * 0.3
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = gc
	b.set_meta("gc", gc)
	b.set_meta("r", rr)
	b.set_meta("type", t.id)
	b.add_child(visual(t))
	return b


static func visual(t: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(t)
	return mi


static func mesh(t: Dictionary) -> ArrayMesh:
	if _cache.has(t.id):
		return _cache[t.id]
	var root := Node3D.new()
	var s: float = t.s
	var c: Color = t.c
	var c2: Color = t.c2
	match t.id:
		"bear":
			_bear(root, s, c, c2)
		"cat":
			_cat(root, s, c, c2)
		"rabbit":
			_rabbit(root, s, c, c2)
		"chick":
			_chick(root, s, c, c2)
		"frog":
			_frog(root, s, c, c2)
		"penguin":
			_penguin(root, s, c, c2)
		"pig":
			_pig(root, s, c, c2)
		"panda":
			_panda(root, s, c, c2)
		"dino":
			_dino(root, s, c, c2)
		"whale":
			_whale(root, s, c, c2)
	var mi := Mk.merge(root)
	var am: ArrayMesh = mi.mesh
	root.free()
	_cache[t.id] = am
	return am


# --- shared parts --------------------------------------------------------------

static func _ink() -> StandardMaterial3D:
	return Mk.mat(Color("#141217"), 0.32)


## Body and head spheres; returns [body radius, head radius, head centre].
static func _bh(r: Node3D, s: float, c: Color, hs := Vector3(1.04, 0.96, 0.96)) -> Array:
	var rb := 0.046 * s
	var hr := 0.05 * s
	var hc := Vector3(0, 0.062 * s, 0.003 * s)
	Mk.sph(r, rb, Vector3.ZERO, Mk.fabric(c), Vector3(1, 0.92, 0.92))
	Mk.sph(r, hr, hc, Mk.fabric(c), hs)
	return [rb, hr, hc]


static func _eyes(r: Node3D, hc: Vector3, hr: float, s: float, spread := 0.36, up := 0.1, er := 0.0068, out := 0.97) -> void:
	for sx in [-1.0, 1.0]:
		var d := Vector3(sx * spread, up, 1.0).normalized()
		var p := hc + d * (hr * out)
		var e := Mk.sph(r, er * s, p, _ink(), Vector3(1, 1.15, 0.6), 16)
		Mk.aim_z(e, d)
		Mk.sph(r, er * 0.3 * s, p + d * (er * 0.42 * s) + Vector3(0.3, 0.42, 0) * er * s, Mk.mat(Color.WHITE, 0.3), Vector3.ONE, 10)


static func _cheeks(r: Node3D, hc: Vector3, hr: float, s: float, col := Color("#f2a0a6"), spread := 0.6, up := -0.2) -> void:
	for sx in [-1.0, 1.0]:
		var d := Vector3(sx * spread, up, 0.78).normalized()
		var ch := Mk.sph(r, 0.0105 * s, hc + d * (hr * 0.95), Mk.fabric(col), Vector3(1, 0.68, 0.3), 14)
		Mk.aim_z(ch, d)


static func _belly(r: Node3D, rb: float, col: Color, size := 0.62) -> void:
	var d := Vector3(0, -0.15, 1).normalized()
	var be := Mk.sph(r, rb * size, d * (rb * 0.66), Mk.fabric(col), Vector3(1, 1.05, 0.5))
	Mk.aim_z(be, d)


static func _limbs(r: Node3D, rb: float, s: float, f: Material, pad: Material = null) -> void:
	for sx in [-1.0, 1.0]:
		var a := Mk.sph(r, 0.017 * s, Vector3(sx * rb * 0.84, 0.0, rb * 0.3), f, Vector3(0.85, 1.35, 0.9), 16)
		a.rotation_degrees = Vector3(-20, 0, sx * 28)
		Mk.sph(r, 0.019 * s, Vector3(sx * 0.022 * s, -rb * 0.72, rb * 0.5), f, Vector3(1, 0.72, 1.3), 16)
		if pad != null:
			Mk.sph(r, 0.011 * s, Vector3(sx * 0.022 * s, -rb * 0.74, rb * 0.5 + 0.021 * s), pad, Vector3(1, 0.9, 0.35), 12)


static func _tag(r: Node3D, rb: float, s: float) -> void:
	var tg := Mk.box(r, Vector3(0.016 * s, 0.022 * s, 0.0016), Vector3(rb * 0.66, -rb * 0.52, -rb * 0.6), Mk.mat(Color("#f4f3ee"), 0.8), Vector3(12, -42, 0))
	Mk.box(r, Vector3(0.016 * s, 0.005 * s, 0.0018), tg.position + Vector3(0, 0.006 * s, 0), Mk.mat(Color("#d8434b"), 0.7), Vector3(12, -42, 0))


# --- characters ----------------------------------------------------------------

static func _bear(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var b := _bh(r, s, c)
	var rb: float = b[0]
	var hr: float = b[1]
	var hc: Vector3 = b[2]
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	for sx in [-1.0, 1.0]:
		var ep := hc + Vector3(sx * hr * 0.68, hr * 0.68, -0.004 * s)
		Mk.sph(r, 0.018 * s, ep, f, Vector3(1, 1, 0.62), 16)
		Mk.sph(r, 0.011 * s, ep + Vector3(0, 0, 0.007 * s), f2, Vector3(1, 1, 0.4), 12)
	var md := Vector3(0, -0.36, 1).normalized()
	var mp := hc + md * (hr * 0.82)
	var mz := Mk.sph(r, 0.021 * s, mp, f2, Vector3(1.25, 0.88, 0.7))
	Mk.aim_z(mz, md)
	Mk.sph(r, 0.0078 * s, mp + md * (0.013 * s) + Vector3(0, 0.006 * s, 0), Mk.mat(Color("#2a1a14"), 0.3), Vector3(1.3, 0.9, 0.8), 12)
	_eyes(r, hc, hr, s, 0.36, 0.14)
	_cheeks(r, hc, hr, s)
	_belly(r, rb, c2)
	_limbs(r, rb, s, f, f2)
	Mk.sph(r, 0.012 * s, Vector3(0, -rb * 0.4, -rb * 0.9), f, Vector3.ONE, 12)
	_tag(r, rb, s)


static func _cat(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var b := _bh(r, s, c)
	var rb: float = b[0]
	var hr: float = b[1]
	var hc: Vector3 = b[2]
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	var pink := Mk.fabric(Color("#f5aaa8"))
	for sx in [-1.0, 1.0]:
		var ep := hc + Vector3(sx * hr * 0.56, hr * 0.8, -0.002 * s)
		Mk.cone(r, 0.017 * s, 0.03 * s, ep, f, Vector3(-6, 0, -sx * 22))
		Mk.cone(r, 0.0095 * s, 0.019 * s, ep + Vector3(-sx * 0.001 * s, -0.003 * s, 0.006 * s), pink, Vector3(-6, 0, -sx * 22))
		Mk.sph(r, 0.012 * s, hc + Vector3(sx * 0.009 * s, -0.017 * s, hr * 0.84), f2, Vector3(1, 0.82, 0.62), 14)
	Mk.sph(r, 0.0052 * s, hc + Vector3(0, -0.007 * s, hr * 0.95), pink, Vector3(1.3, 0.9, 0.8), 10)
	var stripe := Mk.fabric(c.darkened(0.28))
	for k in [-1.0, 0.0, 1.0]:
		var d := Vector3(k * 0.24, 0.8, 0.5).normalized()
		var st := Mk.sph(r, 0.008 * s, hc + d * (hr * 0.97), stripe, Vector3(0.55, 1.7, 0.32), 12)
		Mk.aim_z(st, d)
	_eyes(r, hc, hr, s, 0.38, 0.1)
	_cheeks(r, hc, hr, s)
	_belly(r, rb, c2, 0.58)
	_limbs(r, rb, s, f, f2)
	Mk.cap(r, 0.011 * s, 0.08 * s, Vector3(rb * 0.55, -rb * 0.4, -rb * 0.8), f, Vector3(58, 32, 0))
	Mk.sph(r, 0.0125 * s, Vector3(rb * 0.95, -rb * 0.05, -rb * 1.2), f2, Vector3.ONE, 12)
	_tag(r, rb, s)


static func _rabbit(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var b := _bh(r, s, c)
	var rb: float = b[0]
	var hr: float = b[1]
	var hc: Vector3 = b[2]
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	for sx in [-1.0, 1.0]:
		var ep := hc + Vector3(sx * 0.018 * s, hr * 0.95 + 0.026 * s, -0.004 * s)
		Mk.cap(r, 0.0115 * s, 0.07 * s, ep, f, Vector3(-6, 0, -sx * 10))
		var inner := Mk.cap(r, 0.0065 * s, 0.05 * s, ep + Vector3(sx * -0.0005 * s, 0.002 * s, 0.0072 * s), f2, Vector3(-6, 0, -sx * 10))
		inner.scale = Vector3(1, 1, 0.5)
	Mk.sph(r, 0.0058 * s, hc + Vector3(0, -0.01 * s, hr * 0.95), f2, Vector3(1.3, 0.9, 0.8), 10)
	_eyes(r, hc, hr, s, 0.36, 0.08)
	_cheeks(r, hc, hr, s, Color("#f4a7b5"))
	_limbs(r, rb, s, f, f2)
	Mk.sph(r, 0.016 * s, Vector3(0, -rb * 0.4, -rb * 0.92), f, Vector3.ONE, 14)
	_tag(r, rb, s)


static func _chick(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var rb := 0.054 * s
	var hr := 0.04 * s
	var hc := Vector3(0, 0.058 * s, 0.004 * s)
	var f := Mk.fabric(c)
	var orange := Mk.fabric(c2)
	Mk.sph(r, rb, Vector3.ZERO, f, Vector3(1, 0.95, 0.98))
	Mk.sph(r, hr, hc, f)
	var bd := Vector3(0, -0.12, 1).normalized()
	var bk := Mk.cone(r, 0.011 * s, 0.017 * s, hc + bd * (hr * 0.96), orange)
	Mk.aim_y(bk, bd)
	var wing := Mk.fabric(c.darkened(0.08))
	for sx in [-1.0, 1.0]:
		var w := Mk.sph(r, 0.024 * s, Vector3(sx * rb * 0.9, 0.0, 0.004 * s), wing, Vector3(0.42, 1.0, 0.85), 16)
		w.rotation_degrees = Vector3(0, 0, sx * -18)
		Mk.sph(r, 0.014 * s, Vector3(sx * 0.02 * s, -rb * 0.82, rb * 0.45), orange, Vector3(1.2, 0.5, 1.4), 12)
	for k in [-1.0, 0.0, 1.0]:
		Mk.cap(r, 0.005 * s, 0.026 * s, hc + Vector3(k * 0.006 * s, hr * 0.95, -0.002 * s), f, Vector3(0, 0, -k * 25))
	_eyes(r, hc, hr, s, 0.42, 0.15, 0.006)
	_cheeks(r, hc, hr, s, Color("#f6a27c"), 0.62, -0.12)
	_tag(r, rb, s)


static func _frog(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var rb := 0.047 * s
	var hr := 0.05 * s
	var hc := Vector3(0, 0.056 * s, 0.004 * s)
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	Mk.sph(r, rb, Vector3.ZERO, f, Vector3(1.05, 0.9, 0.95))
	Mk.sph(r, hr, hc, f, Vector3(1.2, 0.82, 1.0))
	for sx in [-1.0, 1.0]:
		var bp := hc + Vector3(sx * 0.03 * s, 0.033 * s, 0.01 * s)
		Mk.sph(r, 0.019 * s, bp, f, Vector3.ONE, 16)
		Mk.sph(r, 0.0135 * s, bp + Vector3(0, 0.003 * s, 0.011 * s), Mk.fabric(Color("#fbfbf6")), Vector3.ONE, 14)
		var pp := bp + Vector3(0, 0.003 * s, 0.022 * s)
		Mk.sph(r, 0.0072 * s, pp, _ink(), Vector3(1, 1.1, 0.6), 12)
		Mk.sph(r, 0.0022 * s, pp + Vector3(0.002 * s, 0.003 * s, 0.003 * s), Mk.mat(Color.WHITE, 0.3), Vector3.ONE, 8)
	Mk.cap(r, 0.0024 * s, 0.05 * s, hc + Vector3(0, -0.013 * s, 0.047 * s), Mk.mat(Color("#7a2e34"), 0.6), Vector3(0, 0, 90))
	_cheeks(r, hc, hr * 1.1, s, Color("#f3a6a0"), 0.7, -0.25)
	_belly(r, rb, c2)
	_limbs(r, rb, s, f)
	_tag(r, rb, s)


static func _penguin(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var rb := 0.05 * s
	var hr := 0.045 * s
	var hc := Vector3(0, 0.06 * s, 0)
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	var orange := Mk.fabric(Color("#f39a35"))
	Mk.sph(r, rb, Vector3.ZERO, f, Vector3(1, 1, 0.95))
	Mk.sph(r, hr, hc, f)
	var bd := Vector3(0, -0.1, 1).normalized()
	var be := Mk.sph(r, rb * 0.78, bd * (rb * 0.45), f2, Vector3(0.95, 1.05, 0.55))
	Mk.aim_z(be, bd)
	var fd := Vector3(0, -0.12, 1).normalized()
	var face := Mk.sph(r, hr * 0.72, hc + fd * (hr * 0.66), f2, Vector3(1.15, 0.9, 0.55))
	Mk.aim_z(face, fd)
	var kd := Vector3(0, -0.22, 1).normalized()
	var bk := Mk.cone(r, 0.009 * s, 0.015 * s, hc + kd * (hr * 1.04), orange)
	Mk.aim_y(bk, kd)
	for sx in [-1.0, 1.0]:
		var fl := Mk.sph(r, 0.022 * s, Vector3(sx * rb * 0.95, -0.004 * s, 0), f, Vector3(0.32, 1.15, 0.8), 16)
		fl.rotation_degrees = Vector3(0, 0, sx * 16)
		Mk.sph(r, 0.015 * s, Vector3(sx * 0.02 * s, -rb * 0.86, rb * 0.45), orange, Vector3(1.2, 0.5, 1.4), 12)
	_eyes(r, hc, hr, s, 0.33, 0.14, 0.0062, 1.04)
	_cheeks(r, hc, hr * 1.04, s, Color("#f2a3ac"), 0.55, -0.18)
	_tag(r, rb, s)


static func _pig(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var b := _bh(r, s, c)
	var rb: float = b[0]
	var hr: float = b[1]
	var hc: Vector3 = b[2]
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	var sd := Vector3(0, -0.2, 1).normalized()
	var sn := Mk.cyl(r, 0.017 * s, 0.014 * s, hc + sd * (hr * 0.97), f2)
	Mk.aim_y(sn, sd)
	for sx in [-1.0, 1.0]:
		Mk.sph(r, 0.0036 * s, hc + sd * (hr * 0.97 + 0.0072 * s) + Vector3(sx * 0.006 * s, 0, 0), Mk.mat(Color("#8f3d52"), 0.6), Vector3(1, 1.3, 0.6), 8)
		Mk.cone(r, 0.015 * s, 0.024 * s, hc + Vector3(sx * hr * 0.62, hr * 0.74, 0.004 * s), f2, Vector3(30, 0, -sx * 35))
	_eyes(r, hc, hr, s, 0.42, 0.2)
	_cheeks(r, hc, hr, s, Color("#f08ca0"))
	_limbs(r, rb, s, f, f2)
	Mk.sph(r, 0.008 * s, Vector3(0, -rb * 0.3, -rb * 0.95), f2, Vector3.ONE, 10)
	_tag(r, rb, s)


static func _panda(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var b := _bh(r, s, c)
	var rb: float = b[0]
	var hr: float = b[1]
	var hc: Vector3 = b[2]
	var blk := Mk.fabric(c2)
	Mk.sph(r, rb, Vector3(0, rb * 0.32, 0), blk, Vector3(1.03, 0.34, 0.96))
	for sx in [-1.0, 1.0]:
		Mk.sph(r, 0.018 * s, hc + Vector3(sx * hr * 0.68, hr * 0.68, -0.004 * s), blk, Vector3(1, 1, 0.62), 16)
		var d := Vector3(sx * 0.38, 0.06, 1).normalized()
		var pt := Mk.sph(r, 0.0135 * s, hc + d * (hr * 0.9), blk, Vector3(1, 1.35, 0.5), 14)
		Mk.aim_z(pt, d, sx * -28.0)
	_eyes(r, hc, hr, s, 0.38, 0.08, 0.0058, 1.03)
	Mk.sph(r, 0.0072 * s, hc + Vector3(0, -0.2, 1).normalized() * (hr * 0.98), _ink(), Vector3(1.3, 0.9, 0.8), 10)
	_cheeks(r, hc, hr, s, Color("#f4b0b6"), 0.62, -0.3)
	_limbs(r, rb, s, blk)
	_tag(r, rb, s)


static func _dino(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var rb := 0.048 * s
	var hr := 0.046 * s
	var hc := Vector3(0, 0.062 * s, 0.012 * s)
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	var spike := Mk.fabric(Color("#f0a85a"))
	Mk.sph(r, rb, Vector3.ZERO, f, Vector3(1, 0.95, 1.05))
	Mk.sph(r, hr, hc, f, Vector3(1, 0.92, 1.08))
	var sd := Vector3(0, -0.42, 1).normalized()
	var snout := hc + sd * (hr * 0.6)
	Mk.sph(r, 0.028 * s, snout, f, Vector3(1.05, 0.74, 1.0))
	for sx in [-1.0, 1.0]:
		Mk.sph(r, 0.003 * s, snout + Vector3(sx * 0.008 * s, 0.006 * s, 0.029 * s), _ink(), Vector3.ONE, 8)
	for e in [[hc, hr, Vector3(0, 1, -0.25)], [hc, hr, Vector3(0, 0.55, -1)], [Vector3.ZERO, rb, Vector3(0, 0.75, -0.75)], [Vector3.ZERO, rb, Vector3(0, 0.15, -1)]]:
		var d: Vector3 = (e[2] as Vector3).normalized()
		var sp := Mk.cone(r, 0.012 * s, 0.02 * s, (e[0] as Vector3) + d * (float(e[1]) * 0.94 + 0.007 * s), spike)
		Mk.aim_y(sp, d)
	var td := Vector3(0, -0.3, -1).normalized()
	var tl := Mk.cone(r, 0.026 * s, 0.075 * s, Vector3(0, -0.012 * s, -rb * 0.8) + td * (0.03 * s), f)
	Mk.aim_y(tl, td)
	_eyes(r, hc, hr, s, 0.44, 0.42, 0.0064, 1.0)
	_cheeks(r, hc, hr, s, Color("#f0a19a"), 0.7, 0.05)
	_belly(r, rb, c2)
	_limbs(r, rb, s, f)
	_tag(r, rb, s)


static func _whale(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	Mk.sph(r, 0.06 * s, Vector3.ZERO, f, Vector3(1.0, 0.8, 1.45), 28)
	Mk.sph(r, 0.056 * s, Vector3(0, -0.013 * s, 0.008 * s), f2, Vector3(0.9, 0.62, 1.35), 24)
	for sx in [-1.0, 1.0]:
		var p := Vector3(sx * 0.036 * s, 0.008 * s, 0.067 * s)
		var n := Vector3(sx * 0.73, 0.25, 0.64).normalized()
		var e := Mk.sph(r, 0.0072 * s, p, _ink(), Vector3(1, 1.15, 0.6), 14)
		Mk.aim_z(e, n)
		Mk.sph(r, 0.0022 * s, p + n * 0.003 * s + Vector3(0.002, 0.003, 0) * s, Mk.mat(Color.WHITE, 0.3), Vector3.ONE, 8)
		var ch := Mk.sph(r, 0.011 * s, Vector3(sx * 0.045 * s, -0.008 * s, 0.056 * s), Mk.fabric(Color("#f1a6b4")), Vector3(1, 0.68, 0.3), 12)
		Mk.aim_z(ch, Vector3(sx * 0.8, -0.1, 0.6))
		var fl := Mk.sph(r, 0.022 * s, Vector3(sx * 0.058 * s, -0.022 * s, 0.02 * s), f, Vector3(0.28, 0.55, 1.1), 14)
		fl.rotation_degrees = Vector3(0, sx * -20, sx * -35)
		var fk := Mk.sph(r, 0.022 * s, Vector3(sx * 0.019 * s, 0.032 * s, -0.106 * s), f, Vector3(1.1, 0.38, 0.75), 14)
		fk.rotation_degrees = Vector3(-14, sx * 32, sx * -10)
	Mk.cap(r, 0.0024 * s, 0.03 * s, Vector3(0, -0.012 * s, 0.08 * s), Mk.mat(Color("#2c3550"), 0.6), Vector3(0, 0, 90))
	Mk.cap(r, 0.022 * s, 0.06 * s, Vector3(0, 0.012 * s, -0.082 * s), f, Vector3(-62, 0, 0))
	_tag(r, 0.06 * s, s)
