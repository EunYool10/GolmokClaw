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
	{"id": "egg", "name": "계란이", "s": 1.0, "w": 10, "c": Color("#ffc84f"), "c2": Color("#f8f7f3"), "set": "egg", "grip_r": 0.04},
]
const SETS := {"land": "골목 친구들", "egg": "계란이", "eggs": "계란이의 모험 계란"}
## 바다 친구들: models are ready but not in any machine for now (2번 기계 has only 계란이).
static var SPARE: Array = [
	{"id": "octopus", "name": "말랑 문어", "s": 0.95, "w": 14, "c": Color("#ef7b78"), "c2": Color("#ffd3cf"), "set": "sea"},
	{"id": "puffer", "name": "볼록 복어", "s": 0.95, "w": 13, "c": Color("#f3cf57"), "c2": Color("#fff6dc"), "set": "sea"},
	{"id": "turtle", "name": "느림보 거북", "s": 1.0, "w": 12, "c": Color("#93c972"), "c2": Color("#5f8a45"), "set": "sea"},
	{"id": "jelly", "name": "둥실 해파리", "s": 0.95, "w": 12, "c": Color("#c7b3f0"), "c2": Color("#f1eaff"), "set": "sea"},
	{"id": "ray", "name": "보라 가오리", "s": 1.35, "w": 4, "c": Color("#8a73c8"), "c2": Color("#f1ecfa"), "set": "sea"},
]


static func set_of(t: Dictionary) -> String:
	return t.get("set", "land")


static func in_set(s: String) -> Array:
	var out: Array = []
	for t in TYPES:
		if set_of(t) == s:
			out.append(t)
	return out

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


static func pick(rng: RandomNumberGenerator, s := "land") -> Dictionary:
	var pool := in_set(s)
	var total := 0
	for t in pool:
		total += int(t.w)
	var r := rng.randi_range(1, total)
	for t in pool:
		r -= int(t.w)
		if r <= 0:
			return t
	return pool[0]


## Collision spheres: [radius, centre]. The first two are the main body.
static func shapes(t: Dictionary) -> Array:
	var s: float = t.s
	if set_of(t) == "eggs":
		return [[0.053 * s, Vector3(0, -0.022 * s, 0)], [0.045 * s, Vector3(0, 0.03 * s, 0)]]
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
		"egg":
			return [[0.016 * s, Vector3(0 * s, 0.008 * s, -0.004 * s)], [0.016 * s, Vector3(0 * s, 0 * s, 0.006 * s)], [0.016 * s, Vector3(-0.072 * s, 0.001 * s, -0.03 * s)], [0.016 * s, Vector3(-0.072 * s, 0.001 * s, 0.03 * s)], [0.016 * s, Vector3(-0.036 * s, 0.001 * s, -0.03 * s)], [0.016 * s, Vector3(-0.036 * s, 0.001 * s, 0.03 * s)], [0.016 * s, Vector3(0.036 * s, 0.001 * s, -0.03 * s)], [0.016 * s, Vector3(0.036 * s, 0.001 * s, 0.03 * s)], [0.016 * s, Vector3(0.072 * s, 0.001 * s, -0.03 * s)], [0.016 * s, Vector3(0.072 * s, 0.001 * s, 0.03 * s)], [0.016 * s, Vector3(0 * s, 0.001 * s, -0.046 * s)], [0.016 * s, Vector3(0.004 * s, 0.001 * s, 0.048 * s)]]
		"octopus":
			return [[0.05 * s, Vector3(0, 0.034 * s, 0)], [0.044 * s, Vector3(0, -0.018 * s, 0)]]
		"puffer":
			return [[0.054 * s, Vector3(0, 0, 0.006 * s)], [0.048 * s, Vector3(0, 0, -0.012 * s)], [0.02 * s, Vector3(0, 0.004 * s, -0.066 * s)]]
		"turtle":
			return [[0.042 * s, Vector3.ZERO], [0.027 * s, Vector3(0, 0.008 * s, 0.062 * s)], [0.034 * s, Vector3(0.03 * s, -0.006 * s, -0.012 * s)], [0.034 * s, Vector3(-0.03 * s, -0.006 * s, -0.012 * s)]]
		"jelly":
			return [[0.05 * s, Vector3(0, 0.024 * s, 0)], [0.036 * s, Vector3(0, -0.032 * s, 0)]]
		"ray":
			return [[0.022 * s, Vector3(0.03 * s, 0, 0)], [0.022 * s, Vector3(-0.03 * s, 0, 0)], [0.022 * s, Vector3(0, 0, 0.026 * s)], [0.022 * s, Vector3(0, 0, -0.022 * s)], [0.02 * s, Vector3(0.062 * s, 0, -0.008 * s)], [0.02 * s, Vector3(-0.062 * s, 0, -0.008 * s)], [0.012 * s, Vector3(0, 0, -0.07 * s)]]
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
	if t.has("grip_r"):
		rr = float(t.grip_r) * s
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
	if set_of(t) == "eggs":
		_cache[t.id] = _skin_egg(int(t.atlas))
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
		"egg":
			_egg(root, s, c, c2)
		"octopus":
			_octopus(root, s, c, c2)
		"puffer":
			_puffer(root, s, c, c2)
		"turtle":
			_turtle(root, s, c, c2)
		"jelly":
			_jelly(root, s, c, c2)
		"ray":
			_ray(root, s, c, c2)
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


# --- 바다 친구들 ------------------------------------------------------------------

static func _octopus(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	var hc := Vector3(0, 0.036 * s, 0)
	var hr := 0.05 * s
	Mk.sph(r, hr, hc, f, Vector3(1.0, 1.12, 0.98))
	Mk.sph(r, 0.044 * s, Vector3(0, -0.008 * s, 0), f, Vector3(1.05, 0.7, 1.0))
	for i in 6:
		var a := deg_to_rad(30.0 + i * 60.0)
		var d := Vector3(sin(a) * 0.8, -0.62, cos(a) * 0.8).normalized()
		var p := Vector3(sin(a) * 0.034 * s, -0.026 * s, cos(a) * 0.034 * s)
		var leg := Mk.cap(r, 0.011 * s, 0.05 * s, p + d * 0.012 * s, f)
		Mk.aim_y(leg, d)
		Mk.sph(r, 0.0085 * s, p + d * 0.033 * s, f2, Vector3(1, 0.8, 1), 10)
	for e in [Vector3(0.3, 0.9, -0.3), Vector3(-0.45, 0.7, -0.55), Vector3(0.55, 0.55, -0.6)]:
		var d2: Vector3 = (e as Vector3).normalized()
		var sp := Mk.sph(r, 0.009 * s, hc + Vector3(d2.x, d2.y * 1.12, d2.z) * hr * 0.97, f2, Vector3(1, 1, 0.35), 12)
		Mk.aim_z(sp, d2)
	var md := Vector3(0, -0.42, 1).normalized()
	var mouth := Mk.cyl(r, 0.0065 * s, 0.012 * s, hc + md * hr * 0.98, Mk.fabric(c.darkened(0.18)))
	Mk.aim_y(mouth, md)
	_eyes(r, hc, hr, s, 0.36, -0.08)
	_cheeks(r, hc, hr, s, Color("#f6a0a8"), 0.62, -0.3)
	_tag(r, 0.046 * s, s)


static func _puffer(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	var bc := Vector3(0, 0, 0.006 * s)
	var br := 0.055 * s
	Mk.sph(r, br, bc, f, Vector3(1, 0.96, 1), 26)
	Mk.sph(r, 0.046 * s, Vector3(0, -0.016 * s, 0.012 * s), f2, Vector3(1, 0.7, 0.95))
	var spike := Mk.fabric(c.darkened(0.12))
	var n := 22
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var rad := sqrt(1.0 - y * y)
		var th := i * 2.39996
		var d := Vector3(cos(th) * rad, y, sin(th) * rad)
		if d.z > 0.62 or d.y < -0.45:
			continue
		var sp := Mk.cone(r, 0.0062 * s, 0.013 * s, bc + d * (br * 0.98 + 0.004 * s), spike)
		Mk.aim_y(sp, d)
	for sx in [-1.0, 1.0]:
		var fin := Mk.sph(r, 0.018 * s, Vector3(sx * 0.054 * s, -0.004 * s, 0.012 * s), f, Vector3(0.25, 0.65, 0.9), 12)
		fin.rotation_degrees = Vector3(0, sx * 25, sx * -15)
	Mk.sph(r, 0.022 * s, Vector3(0, 0.004 * s, -0.064 * s), f, Vector3(0.25, 0.9, 0.75), 14)
	Mk.sph(r, 0.0075 * s, bc + Vector3(0, -0.2, 1).normalized() * br * 1.0, Mk.mat(Color("#d96f78"), 0.6), Vector3(1.2, 0.9, 0.6), 12)
	_eyes(r, bc, br, s, 0.42, 0.22, 0.0085)
	_cheeks(r, bc, br, s, Color("#f39a86"), 0.66, -0.05)
	_tag(r, br, s)


static func _turtle(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var skin := Mk.fabric(c)
	var shell := Mk.fabric(c2)
	var sc := Vector3(0, 0.006 * s, -0.004 * s)
	Mk.sph(r, 0.058 * s, sc, shell, Vector3(1, 0.62, 1.08), 26)
	Mk.sph(r, 0.06 * s, Vector3(0, -0.004 * s, -0.004 * s), Mk.fabric(c2.lightened(0.18)), Vector3(1.03, 0.25, 1.1))
	Mk.sph(r, 0.05 * s, Vector3(0, -0.022 * s, 0), Mk.fabric(Color("#ebe3bd")), Vector3(1, 0.28, 1.05))
	var patch := Mk.fabric(c2.lightened(0.28))
	for e in [Vector3(0, 1, 0), Vector3(0.55, 0.75, 0.3), Vector3(-0.55, 0.75, 0.3), Vector3(0.5, 0.75, -0.4), Vector3(-0.5, 0.75, -0.4), Vector3(0, 0.75, 0.6), Vector3(0, 0.75, -0.62)]:
		var d: Vector3 = (e as Vector3).normalized()
		var p := sc + Vector3(d.x * 0.058, d.y * 0.036, d.z * 0.062) * s * 0.99
		var nrm := Vector3(d.x / 0.058, d.y / 0.036, d.z / 0.062)
		var pt := Mk.sph(r, 0.013 * s, p, patch, Vector3(1, 1, 0.25), 12)
		Mk.aim_z(pt, nrm)
	var hc := Vector3(0, 0.01 * s, 0.066 * s)
	var hr := 0.026 * s
	Mk.sph(r, hr, hc, skin, Vector3(1, 0.95, 1.1))
	_eyes(r, hc, hr, s, 0.5, 0.25, 0.0058)
	_cheeks(r, hc, hr * 1.05, s, Color("#f29a96"), 0.7, -0.3)
	for e in [[Vector3(0.05, -0.018, 0.035), 0.018], [Vector3(-0.05, -0.018, 0.035), 0.018], [Vector3(0.045, -0.02, -0.045), 0.016], [Vector3(-0.045, -0.02, -0.045), 0.016]]:
		var lp: Vector3 = (e[0] as Vector3) * s
		var leg := Mk.sph(r, float(e[1]) * s, lp, skin, Vector3(1.2, 0.5, 0.85), 14)
		leg.rotation_degrees = Vector3(0, 30.0 * signf(lp.x) * signf(lp.z), 0)
	var tl := Mk.cone(r, 0.009 * s, 0.018 * s, Vector3(0, -0.008 * s, -0.072 * s), skin)
	Mk.aim_y(tl, Vector3(0, -0.2, -1))
	_tag(r, 0.05 * s, s)


static func _jelly(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	var hc := Vector3(0, 0.024 * s, 0)
	var hr := 0.05 * s
	Mk.sph(r, hr, hc, f, Vector3(1, 0.85, 1), 26)
	Mk.sph(r, 0.046 * s, Vector3(0, 0.004 * s, 0), f2, Vector3(1, 0.3, 1))
	var frill := Mk.fabric(c.lightened(0.15))
	for i in 12:
		var a := TAU * i / 12.0
		Mk.sph(r, 0.011 * s, Vector3(sin(a) * 0.047 * s, 0.004 * s, cos(a) * 0.047 * s), frill, Vector3(1, 0.8, 1), 10)
	for i in 7:
		var a2 := TAU * i / 7.0 + 0.3
		var ln := (0.07 if i % 3 == 0 else 0.055) * s
		var top := Vector3(sin(a2) * 0.024 * s, -0.004 * s, cos(a2) * 0.024 * s)
		var d := Vector3(sin(a2) * 0.18, -1.0, cos(a2) * 0.18).normalized()
		var t := Mk.cap(r, 0.0062 * s, ln, top + d * ln * 0.5, f2)
		Mk.aim_y(t, d)
	_eyes(r, hc, hr, s, 0.36, -0.06)
	_cheeks(r, hc, hr, s, Color("#f3a3c0"), 0.62, -0.2)
	_tag(r, 0.046 * s, s)


static func _ray(r: Node3D, s: float, c: Color, c2: Color) -> void:
	var f := Mk.fabric(c)
	var f2 := Mk.fabric(c2)
	Mk.sph(r, 0.055 * s, Vector3(0, 0, 0.004 * s), f, Vector3(1.65, 0.34, 1.1), 28)
	for sx in [-1.0, 1.0]:
		var w := Mk.sph(r, 0.03 * s, Vector3(sx * 0.075 * s, 0, -0.008 * s), f, Vector3(1.1, 0.28, 0.75), 16)
		w.rotation_degrees = Vector3(0, sx * 25, 0)
		Mk.sph(r, 0.012 * s, Vector3(sx * 0.022 * s, 0.012 * s, 0.03 * s), f, Vector3(1, 0.8, 1), 12)
		var ep := Vector3(sx * 0.022 * s, 0.019 * s, 0.033 * s)
		Mk.sph(r, 0.0062 * s, ep, _ink(), Vector3(1, 1.1, 1), 12)
		Mk.sph(r, 0.0019 * s, ep + Vector3(0.0018, 0.004, 0.003) * s, Mk.mat(Color.WHITE, 0.3), Vector3.ONE, 8)
		var ch := Mk.sph(r, 0.009 * s, Vector3(sx * 0.04 * s, 0.012 * s, 0.042 * s), Mk.fabric(Color("#f0a3bf")), Vector3(1, 0.4, 0.8), 10)
		ch.rotation_degrees = Vector3(-20, 0, 0)
	Mk.sph(r, 0.05 * s, Vector3(0, -0.006 * s, 0.004 * s), f2, Vector3(1.5, 0.25, 1.0))
	for e in [Vector3(0.03, 0.017, -0.02), Vector3(-0.035, 0.016, -0.012), Vector3(0.0, 0.018, -0.03), Vector3(0.055, 0.01, 0.0), Vector3(-0.058, 0.01, -0.02)]:
		Mk.sph(r, 0.006 * s, (e as Vector3) * s, f2, Vector3(1, 0.35, 1), 10)
	Mk.cap(r, 0.0024 * s, 0.024 * s, Vector3(0, -0.002 * s, 0.062 * s), Mk.mat(Color("#3a2c55"), 0.6), Vector3(0, 0, 90))
	Mk.cap(r, 0.0042 * s, 0.09 * s, Vector3(0, 0.002 * s, -0.1 * s), f, Vector3(90, 0, 0))
	_tag(r, 0.05 * s, s)


# --- 계란이 ---------------------------------------------------------------------

## A point on the yolk (an ellipsoid) and its outward normal, for direction d.
static func _on_ell(c: Vector3, a: Vector3, d: Vector3) -> Array:
	var u := d.normalized()
	return [c + Vector3(u.x * a.x, u.y * a.y, u.z * a.z), Vector3(u.x / a.x, u.y / a.y, u.z / a.z).normalized()]


## A short stitched line lying on the surface: centre p, normal n, sideways tilt in degrees.
static func _stitch(r: Node3D, p: Vector3, n: Vector3, tilt: float, ln: float, th: float, m: Material) -> void:
	var side := Vector3.RIGHT - n * Vector3.RIGHT.dot(n)
	side = side.normalized().rotated(n, deg_to_rad(tilt))
	var mi := Mk.cap(r, th, ln, p + n * th * 0.4, m)
	var y := side
	var z := n
	var x := y.cross(z).normalized()
	mi.basis = Basis(x, y, z)


## Fried-egg white: a soft slab with a wavy outline, flat on top and rounded at the rim.
static func _puddle(r: Node3D, s: float, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 56
	var rings: Array = [0.0, 0.25, 0.5, 0.7, 0.84, 0.93, 0.98, 1.0]
	var top_h := 0.017 * s
	var bot_h := 0.011 * s
	var verts: Array = []
	for side in 2:
		for ri in rings.size():
			var f: float = rings[ri]
			var y: float = top_h * pow(maxf(0.0, 1.0 - pow(f, 5.0)), 0.35) if side == 0 else -bot_h * pow(maxf(0.0, 1.0 - pow(f, 7.0)), 0.3)
			for k in seg:
				var th := TAU * k / seg
				var rad := 1.0 + 0.1 * sin(2.0 * th + 0.7) + 0.07 * sin(3.0 * th + 2.1) + 0.04 * sin(5.0 * th + 0.4)
				var v := Vector3(cos(th) * rad * f * 0.093 * s, y, sin(th) * rad * f * 0.072 * s)
				st.set_uv(Vector2(v.x, v.z) * 6.0)
				st.add_vertex(v)
				verts.append(v)
	var nr := rings.size()
	for side in 2:
		var base := side * nr * seg
		for ri in nr - 1:
			for k in seg:
				var k2 := (k + 1) % seg
				var a0 := base + ri * seg + k
				var a1 := base + ri * seg + k2
				var b0 := base + (ri + 1) * seg + k
				var b1 := base + (ri + 1) * seg + k2
				if side == 0:
					st.add_index(a0); st.add_index(b1); st.add_index(b0)
					st.add_index(a0); st.add_index(a1); st.add_index(b1)
				else:
					st.add_index(a0); st.add_index(b0); st.add_index(b1)
					st.add_index(a0); st.add_index(b1); st.add_index(a1)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	r.add_child(mi)


## A smooth stitched line through points on the surface (n = outward normal near them).
static func _line(r: Node3D, pts: Array, n: Vector3, th: float, m: Material) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var y := (b - a).normalized()
		var x := y.cross(n).normalized()
		var z := x.cross(y).normalized()
		var mi := Mk.cap(r, th, a.distance_to(b) + th * 2.0, (a + b) * 0.5 + n * th * 0.35, m)
		mi.basis = Basis(x, y, z)


static func _egg(r: Node3D, s: float, c: Color, c2: Color) -> void:
	_puddle(r, s, Mk.fabric(c2))
	# yolk with a slightly darker rim at its base, like the drawing
	var yc := Vector3(-0.006, 0.012, -0.004) * s
	var ya := Vector3(0.0483, 0.0155, 0.042) * s
	Mk.sph(r, 0.042 * s, yc - Vector3(0, 0.003 * s, 0), Mk.fabric(c.darkened(0.1)), Vector3(1.165, 0.33, 1.01), 28)
	Mk.sph(r, 0.042 * s, yc, Mk.fabric(c), Vector3(1.15, 0.37, 1.0), 28)
	# face: two long closed-eye lines (the right one droops at its end) and a small "c" mouth
	var ink := Mk.mat(Color("#2a2320"), 0.55)
	for e in [[Vector3(-0.55, 0.55, 0.62), 5.0], [Vector3(0.48, 0.55, 0.66), -18.0]]:
		var on := _on_ell(yc, ya, e[0])
		var p: Vector3 = on[0]
		var n: Vector3 = on[1]
		var side := (Vector3.RIGHT - n * Vector3.RIGHT.dot(n)).normalized().rotated(n, deg_to_rad(float(e[1])))
		var pts: Array = []
		for k in 5:
			var t := -1.0 + k * 0.5
			var q := p + side * t * 0.016 * s
			var oq := _on_ell(yc, ya, q - yc)
			pts.append(oq[0])
		_line(r, pts, n, 0.0023 * s, ink)
	var mo := _on_ell(yc, ya, Vector3(-0.05, 0.12, 1.0))
	var mp: Vector3 = mo[0]
	var mn: Vector3 = mo[1]
	var u := (Vector3.RIGHT - mn * Vector3.RIGHT.dot(mn)).normalized()
	var v := mn.cross(u).normalized()
	var arc: Array = []
	for i in 11:
		var ang := deg_to_rad(50.0 + i * 26.0)
		arc.append(mp + (u * cos(ang) + v * sin(ang)) * 0.0062 * s)
	_line(r, arc, mn, 0.0022 * s, ink)
	_tag(r, 0.07 * s, s)


# --- 에그 (계란이의 모험 계란 302종) ------------------------------------------------
# assets/eggs/body.png and hat.png are rendered from that game's own drawings by tools/egg_atlas.html:
# 18 columns of 132 x 154 px cells, each cell = SVG viewBox -24 -44 168 196, egg path inside x 8..112, y 6..136.

const ATLAS_COLS := 18
const ATLAS_ROWS := 17
const VB := Rect2(-24, -44, 168, 196)
const EGG_K := 0.15 / 130.0
const EGG_DEPTH := 0.82

static var _eggs_ready := false
static var _egg_body_mat: StandardMaterial3D
static var _egg_hat_mat: StandardMaterial3D


## Adds the 302 eggs as plush types (set "eggs"). Admin-only eggs are rarer.
static func ensure_eggs() -> void:
	if _eggs_ready:
		return
	_eggs_ready = true
	var f := FileAccess.open("res://assets/eggs/skins.json", FileAccess.READ)
	if f == null:
		return
	var list: Variant = JSON.parse_string(f.get_as_text())
	if not (list is Array):
		return
	for k in (list as Array):
		var d: Dictionary = k
		var col := Color(str(d.shell))
		TYPES.append({"id": "e_" + str(d.id), "name": str(d.name), "s": 1.0, "w": 2 if bool(d.admin) else 8,
			"c": col, "c2": col, "set": "eggs", "atlas": int(d.i), "admin": bool(d.admin), "no": int(d.i) + 1})


static func _egg_mats() -> void:
	if _egg_body_mat != null:
		return
	_egg_body_mat = StandardMaterial3D.new()
	_egg_body_mat.albedo_texture = load("res://assets/eggs/body.png")
	_egg_body_mat.roughness = 0.8
	_egg_body_mat.rim_enabled = true
	_egg_body_mat.rim = 0.15
	_egg_body_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_egg_back_mat = _egg_body_mat.duplicate() as StandardMaterial3D
	_egg_back_mat.albedo_texture = load("res://assets/eggs/back.png")
	_egg_hat_mat = StandardMaterial3D.new()
	_egg_hat_mat.albedo_texture = load("res://assets/eggs/hat.png")
	_egg_hat_mat.roughness = 0.8
	_egg_hat_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_egg_hat_mat.alpha_scissor_threshold = 0.5
	_egg_hat_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_egg_hat_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Atlas UV for a viewBox point in cell i.
static func _cell_uv(i: int, vx: float, vy: float) -> Vector2:
	var col := i % ATLAS_COLS
	var row := int(i / float(ATLAS_COLS))
	var lu := (vx - VB.position.x) / VB.size.x
	var lv := (vy - VB.position.y) / VB.size.y
	return Vector2((col + lu) / ATLAS_COLS, (row + lv) / ATLAS_ROWS)


static func _bez(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t


## A soft egg turned on a lathe from the drawing's own outline. The front half wears the drawing
## (face included), the back half wears it without the face, and a cut-out card through the middle
## shows whatever sticks out of the shell. The print is pulled slightly inward so the drawing's
## black outline doesn't smear along the sides.
static func _skin_egg(i: int) -> ArrayMesh:
	_egg_mats()
	var prof: Array = []
	for k in 25:
		prof.append(_bez(Vector2(60, 6), Vector2(90, 6), Vector2(112, 56), Vector2(112, 88), k / 24.0))
	for k in range(1, 25):
		prof.append(_bez(Vector2(112, 88), Vector2(112, 118), Vector2(89, 136), Vector2(60, 136), k / 24.0))
	var am := ArrayMesh.new()
	var cols := 19
	for half in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pr in prof:
			var pv: Vector2 = pr
			var rad := (pv.x - 60.0) * EGG_K
			var y := (71.0 - pv.y) * EGG_K
			for c in cols:
				var ang := -PI / 2.0 + PI * c / (cols - 1) + (PI if half == 1 else 0.0)
				var x := sin(ang) * rad
				var z := cos(ang) * rad * EGG_DEPTH
				st.set_uv(_cell_uv(i, 60.0 + (x / EGG_K) * 0.93, 71.0 + (pv.y - 71.0) * 0.955))
				st.add_vertex(Vector3(x, y, z))
		for r in prof.size() - 1:
			for c in cols - 1:
				var i0 := r * cols + c
				var i1 := i0 + 1
				var j0 := (r + 1) * cols + c
				var j1 := j0 + 1
				st.add_index(i0); st.add_index(j1); st.add_index(j0)
				st.add_index(i0); st.add_index(i1); st.add_index(j1)
		st.generate_normals()
		st.set_material(_egg_body_mat if half == 0 else _egg_back_mat)
		st.commit(am)
	var hq := SurfaceTool.new()
	hq.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := (VB.position.x - 60.0) * EGG_K
	var x1 := (VB.end.x - 60.0) * EGG_K
	var y0 := (71.0 - VB.position.y) * EGG_K
	var y1 := (71.0 - VB.end.y) * EGG_K
	var corners := [[Vector3(x0, y0, 0), Vector2(VB.position.x, VB.position.y)], [Vector3(x1, y0, 0), Vector2(VB.end.x, VB.position.y)],
		[Vector3(x1, y1, 0), Vector2(VB.end.x, VB.end.y)], [Vector3(x0, y1, 0), Vector2(VB.position.x, VB.end.y)]]
	hq.set_normal(Vector3.BACK)
	for c in corners:
		hq.set_uv(_cell_uv(i, (c[1] as Vector2).x, (c[1] as Vector2).y))
		hq.add_vertex(c[0])
	for idx in [0, 1, 2, 0, 2, 3]:
		hq.add_index(idx)
	hq.set_material(_egg_hat_mat)
	hq.commit(am)
	return am


static var _egg_back_mat: StandardMaterial3D
static var _shade: StandardMaterial3D
static var _hat_shade: StandardMaterial3D


## Paints a plush as a dark shape (for ones you haven't won yet). Cut-out cards keep their outline.
static func silhouette(mi: MeshInstance3D) -> void:
	if _shade == null:
		_shade = Mk.mat(Color("#4a4540"), 0.95)
	for k in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(k) as BaseMaterial3D
		if m != null and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			if _hat_shade == null:
				_hat_shade = m.duplicate() as StandardMaterial3D
				_hat_shade.albedo_color = Color("#4a4540")
				_hat_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.set_surface_override_material(k, _hat_shade)
		else:
			mi.set_surface_override_material(k, _shade)
