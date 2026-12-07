class_name Capsule
extends Node3D
## 캡슐 뽑기: put in coins, turn the big handle, a capsule rolls out of the chute.
## Each capsule holds one thing of its series (열쇠고리 downstairs; 배지 and 작은 피규어 on 2층 too). Faces +Z.

const COLORS := ["#f2a0b4", "#8fd3f0", "#ffd65a", "#a8e07c", "#c9b3f0", "#ff9a6a"]

var series := "keys"
var title := "열쇠고리"
var price := 2
var body := Color("#d8453f")
var handle: Node3D
var out_cap: Node3D
var busy := false
var _rng := RandomNumberGenerator.new()


func build() -> void:
	_rng.seed = 404 + series.length()
	var red := Mk.mat(body, 0.45)
	var white := Mk.mat(Color("#f4f1ea"), 0.6)
	var dark := Mk.mat(Color("#1d1f24"), 0.5)
	var chrome := Mk.chrome()
	Mk.box(self, Vector3(0.5, 0.78, 0.44), Vector3(0, 0.39, 0), red)
	Mk.box(self, Vector3(0.52, 0.04, 0.46), Vector3(0, 0.8, 0), chrome)
	Mk.box(self, Vector3(0.42, 0.5, 0.012), Vector3(0, 0.46, 0.226), white)
	var t := Mk.label(self, "캡슐 뽑기", Vector3(0, 0.64, 0.233), 120, body, Mk.dot_b, 0.0006)
	t.shaded = true
	var p := Mk.label(self, "%s · 코인 %d개" % [title, price], Vector3(0, 0.585, 0.233), 52, Color("#2b2723"), Mk.dot, 0.0006)
	p.shaded = true
	# coin slot and the big handle
	Mk.box(self, Vector3(0.07, 0.1, 0.02), Vector3(0.13, 0.46, 0.238), chrome)
	Mk.box(self, Vector3(0.008, 0.05, 0.004), Vector3(0.13, 0.465, 0.249), dark)
	handle = Node3D.new()
	handle.position = Vector3(-0.07, 0.46, 0.24)
	add_child(handle)
	Mk.cyl(handle, 0.07, 0.03, Vector3(0, 0, 0.015), chrome, Vector3(90, 0, 0), -1.0, 32)
	Mk.box(handle, Vector3(0.13, 0.03, 0.035), Vector3(0, 0, 0.045), Mk.mat(Color("#f4f1ea"), 0.4))
	Mk.sph(handle, 0.016, Vector3(0, 0, 0.065), red, Vector3.ONE, 12)
	# chute
	Mk.box(self, Vector3(0.16, 0.13, 0.03), Vector3(0, 0.15, 0.225), chrome)
	Mk.box(self, Vector3(0.13, 0.1, 0.03), Vector3(0, 0.15, 0.232), dark)
	# globe full of capsules
	Mk.box(self, Vector3(0.44, 0.04, 0.4), Vector3(0, 0.84, 0), chrome)
	Mk.box(self, Vector3(0.44, 0.04, 0.4), Vector3(0, 1.33, 0), red)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Mk.box(self, Vector3(0.025, 0.46, 0.025), Vector3(sx * 0.205, 1.085, sz * 0.185), chrome)
	Mk.box(self, Vector3(0.41, 0.45, 0.37), Vector3(0, 1.085, 0), Mk.glass(Color(0.85, 0.92, 1.0, 0.16)))
	var balls := Node3D.new()
	add_child(balls)
	var n := 0
	for layer in 4:
		for gx in 5:
			for gz in 4:
				if layer == 3 and _rng.randf() < 0.55:
					continue
				var x := -0.15 + gx * 0.075 + (0.035 if layer % 2 == 1 else 0.0) + _rng.randf_range(-0.01, 0.01)
				var z := -0.12 + gz * 0.08 + _rng.randf_range(-0.01, 0.01)
				if absf(x) > 0.17:
					continue
				_capsule_mesh(balls, Vector3(x, 0.9 + layer * 0.066, z), Color(COLORS[n % COLORS.size()]))
				n += 1
	Mk.merge(balls)
	# little sign on top
	Mk.box(self, Vector3(0.36, 0.12, 0.02), Vector3(0, 1.43, 0.02), white)
	var tl := Mk.label(self, title, Vector3(0, 1.43, 0.032), 90 if title.length() <= 4 else 70, body, Mk.font_pen, 0.0006)
	tl.shaded = true


func _capsule_mesh(parent: Node3D, pos: Vector3, col: Color) -> Node3D:
	var c := Node3D.new()
	c.position = pos
	c.rotation_degrees = Vector3(_rng.randf_range(-60, 60), _rng.randf_range(0, 360), _rng.randf_range(-60, 60))
	parent.add_child(c)
	Mk.sph(c, 0.032, Vector3(0, 0.002, 0), Mk.mat(col, 0.35), Vector3(1, 0.62, 1), 16).position.y = -0.008
	Mk.sph(c, 0.032, Vector3(0, 0.008, 0), Mk.glass(Color(1, 1, 1, 0.55)), Vector3(1, 0.62, 1), 16)
	Mk.cyl(c, 0.0325, 0.004, Vector3(0, 0.0, 0), Mk.mat(col.darkened(0.2), 0.4), Vector3.ZERO, -1.0, 16)
	return c


func use_point() -> Vector3:
	return global_transform * Vector3(0, 0.6, 0.3)


## Turns the handle and drops one capsule into the chute. Returns the capsule colour.
func play() -> Color:
	busy = true
	if out_cap != null:
		out_cap.queue_free()
		out_cap = null
	Sfx.play("coin")
	await get_tree().create_timer(0.35).timeout
	var tw := create_tween()
	tw.tween_property(handle, "rotation_degrees:z", handle.rotation_degrees.z - 360.0, 1.4).set_trans(Tween.TRANS_SINE)
	for i in 4:
		get_tree().create_timer(0.2 + i * 0.3).timeout.connect(func() -> void: Sfx.play("tick", -4.0, 0.7))
	await tw.finished
	var col := Color(COLORS[_rng.randi() % COLORS.size()])
	out_cap = Node3D.new()
	add_child(out_cap)
	_capsule_mesh(out_cap, Vector3.ZERO, col)
	out_cap.position = Vector3(0, 0.32, 0.12)
	var tc := create_tween()
	tc.tween_property(out_cap, "position", Vector3(0, 0.13, 0.2), 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tc.tween_property(out_cap, "position", Vector3(0, 0.15, 0.245), 0.15).set_ease(Tween.EASE_OUT)
	await tc.finished
	Sfx.play("thud", -6.0, 1.6)
	busy = false
	return col
