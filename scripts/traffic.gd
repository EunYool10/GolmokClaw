class_name Traffic
extends Node3D
## 1.23.0: 큰길의 차들. 앞차와 정지선을 보고 달리고 서고, 신호는 시계로 정해서 같이 노는 친구에게도 똑같이 보인다.

const LANES := [-17.45, -13.95]
const CYCLE := 34.0
const GREEN := 19.0
const YELLOW := 22.0
const LIST := [["sedan", "#c9cdd1", 0, -52.0], ["taxi", "#d9722a", 0, 2.0], ["truck", "#2f5f9f", 0, 46.0], ["suv", "#f1f0ea", 0, -24.0],
	["bus", "#2f7f5a", 1, 64.0], ["sedan", "#24272c", 1, 30.0], ["suv", "#7a2430", 1, -8.0], ["sedan", "#3a5a86", 1, -40.0]]

var st: Street
var cars: Array = []  # {n, lane, z, v, len, wait, snd, top}
var _sig := -1
var _live := false
var _pool: StandardMaterial3D


func build() -> void:
	for q: Array in LIST:
		var n := Node3D.new()
		add_child(n)
		var ln := _car(n, str(q[0]), Color(str(q[1])))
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
func _car(root: Node3D, kind: String, col: Color) -> float:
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
		"sedan", "taxi":
			_loft(b, "car_s", [[1.62, 4.3, 0.28, 0.17, 0.0], [1.76, 4.46, 0.32, 0.27, 0.0], [1.8, 4.52, 0.36, 0.5, 0.0], [1.78, 4.48, 0.4, 0.7, 0.0], [1.68, 4.34, 0.42, 0.83, 0.0], [1.5, 4.08, 0.4, 0.9, 0.0], [1.1, 3.5, 0.3, 0.925, 0.0]], true, paint)
			_loft(b, "car_sg", [[1.56, 2.95, 0.34, 0.86, -0.28], [1.46, 2.42, 0.34, 1.08, -0.3], [1.3, 1.78, 0.32, 1.34, -0.34], [1.12, 1.42, 0.26, 1.42, -0.34]], true, glass)
			_loft(b, "car_sr", [[1.32, 1.76, 0.32, 1.345, -0.34], [1.28, 1.68, 0.32, 1.4, -0.34], [1.1, 1.42, 0.3, 1.44, -0.34], [0.7, 0.9, 0.2, 1.452, -0.34]], true, paint)
			_pillars(b, [[Vector3(0.74, 0.88, 1.1), Vector3(0.6, 1.36, 0.46)], [Vector3(0.76, 0.88, -0.36), Vector3(0.645, 1.36, -0.36)], [Vector3(0.7, 0.88, -1.62), Vector3(0.56, 1.36, -1.12)]], paint)
			if kind == "taxi":
				Mk.soft(b, Vector3(0.5, 0.13, 0.2), Vector3(0, 1.52, -0.34), st.night_glow(Color("#fff3c4"), 1.6), 0.03)
				for q: float in [0.0, 180.0]:
					fl._text(root, "택시", Vector3(0, 1.52, -0.236 if q == 0.0 else -0.444), 90, Color("#1a1a1a"), Mk.font_b, 0.0011, q, false)
		"suv":
			ln = 4.62
			ny = 0.78
			wr = 0.36
			hw = 0.94
			axles = [-1.4, 1.42]
			_loft(b, "car_u", [[1.66, 4.4, 0.26, 0.24, 0.0], [1.82, 4.58, 0.3, 0.36, 0.0], [1.88, 4.62, 0.32, 0.62, 0.0], [1.86, 4.58, 0.34, 0.88, 0.0], [1.76, 4.44, 0.36, 1.02, 0.0], [1.5, 4.1, 0.34, 1.08, 0.0], [1.1, 3.5, 0.3, 1.095, 0.0]], true, paint)
			_loft(b, "car_ug", [[1.64, 3.3, 0.3, 1.04, -0.52], [1.56, 2.96, 0.3, 1.3, -0.6], [1.42, 2.52, 0.28, 1.58, -0.68], [1.2, 2.2, 0.24, 1.66, -0.68]], true, glass)
			_loft(b, "car_ur", [[1.44, 2.52, 0.28, 1.585, -0.68], [1.4, 2.44, 0.28, 1.64, -0.68], [1.2, 2.1, 0.26, 1.68, -0.68], [0.7, 1.5, 0.2, 1.692, -0.68]], true, paint)
			_pillars(b, [[Vector3(0.79, 1.05, 1.04), Vector3(0.67, 1.6, 0.46)], [Vector3(0.8, 1.05, -0.32), Vector3(0.7, 1.6, -0.36)], [Vector3(0.79, 1.05, -1.28), Vector3(0.7, 1.6, -1.26)], [Vector3(0.74, 1.05, -2.08), Vector3(0.64, 1.6, -1.86)]], paint)
			for q: float in [-0.58, 0.58]:
				Mk.cyl(b, 0.014, 2.0, Vector3(q, 1.73, -0.68), rim, Vector3(90, 0, 0), -1.0, 10)
		"truck":
			ln = 5.1
			ny = 0.72
			hw = 0.87
			axles = [-1.5, 1.72]
			_loft(b, "car_t", [[1.62, 1.6, 0.2, 0.36, 1.72], [1.72, 1.66, 0.22, 0.5, 1.72], [1.74, 1.68, 0.24, 1.05, 1.71], [1.66, 1.5, 0.26, 1.62, 1.62], [1.52, 1.3, 0.26, 1.9, 1.56], [1.2, 1.0, 0.2, 1.95, 1.54]], true, paint)
			_loft(b, "car_tg", [[1.68, 1.6, 0.22, 1.12, 1.76], [1.62, 1.4, 0.24, 1.66, 1.66]], false, glass)
			Mk.box(b, Vector3(1.6, 0.12, 4.3), Vector3(0, 0.55, 0.0), blk)
			Mk.soft(b, Vector3(1.76, 1.72, 3.2), Vector3(0, 1.5, -0.92), Mk.mat(Color("#eef0f0"), 0.5), 0.03)
			for q: float in [-1.0, 1.0]:
				for k in 5:
					Mk.box(b, Vector3(0.012, 1.6, 0.03), Vector3(q * 0.884, 1.5, -2.3 + k * 0.69), Mk.mat(Color("#cdd2d4"), 0.5))
				fl._text(root, "큰길 이사", Vector3(q * 0.895, 1.55, -0.92), 260, Color("#2f5f9f"), Mk.font_sign, 0.0014, 90.0 * q)
		"bus":
			ln = 10.4
			ny = 0.7
			hw = 1.24
			wr = 0.46
			axles = [-2.9, 3.5]
			_loft(b, "car_b", [[2.38, 10.3, 0.25, 0.3, 0.0], [2.48, 10.4, 0.3, 0.42, 0.0], [2.48, 10.4, 0.3, 2.6, 0.0], [2.4, 10.3, 0.34, 2.86, 0.0], [2.1, 9.9, 0.34, 2.98, 0.0]], true, paint)
			_loft(b, "car_bg", [[2.495, 10.415, 0.31, 1.3, 0.0], [2.495, 10.415, 0.31, 2.36, 0.0]], false, glass)
			_loft(b, "car_bs", [[2.492, 10.412, 0.305, 0.95, 0.0], [2.492, 10.412, 0.305, 1.06, 0.0]], false, Mk.mat(Color("#f1f0ea"), 0.4))
			for q: float in [-1.0, 1.0]:
				for k in 7:
					Mk.box(b, Vector3(0.012, 1.06, 0.07), Vector3(q * 1.249, 1.83, -4.2 + k * 1.4), paint)
				for k in 6:
					Mk.box(b, Vector3(0.004, 0.5, 1.1), Vector3(q * 1.2495, 1.92, -3.5 + k * 1.4), st.night_glow(Color("#ffeecb"), 0.7))
			Mk.box(b, Vector3(1.5, 0.28, 0.02), Vector3(0, 2.55, 5.205), Mk.mat(Color("#0c0d0f"), 0.4))
			fl._text(root, "12  큰길 순환", Vector3(0, 2.55, 5.218), 150, Color("#ffb43a"), Mk.font_b, 0.0012, 0.0, false)
	# 바퀴와 바퀴 집
	for z: float in axles:
		for q: float in [-1.0, 1.0]:
			Mk.cyl(b, wr + 0.07, 0.03, Vector3(q * (hw - 0.006), wr + 0.02, z), blk, Vector3(0, 0, 90), -1.0, 28)
			Mk.cyl(b, wr, 0.2, Vector3(q * (hw - 0.08), wr, z), blk, Vector3(0, 0, 90), -1.0, 28)
			Mk.cyl(b, wr * 0.64, 0.012, Vector3(q * (hw + 0.022), wr, z), rim, Vector3(0, 0, 90), -1.0, 24)
			for k in 5:
				var a := k * TAU / 5.0
				Mk.box(b, Vector3(0.014, wr * 0.5, 0.035), Vector3(q * (hw + 0.024), wr + cos(a) * wr * 0.34, z + sin(a) * wr * 0.34), blk, Vector3(rad_to_deg(a), 0, 0))
	# 앞뒤의 등, 거울, 번호판, 그릴
	var fz := ln / 2.0
	var car := kind in ["sedan", "taxi", "suv"]
	for q: float in [-1.0, 1.0]:
		Mk.soft(b, Vector3(0.36, 0.13, 0.12), Vector3(q * (hw - 0.27), ny, fz - 0.07), head, 0.04)
		Mk.soft(b, Vector3(0.34, 0.12, 0.1), Vector3(q * (hw - 0.27), ny + 0.06, -fz + 0.06), tail, 0.035)
		Mk.soft(b, Vector3(0.1, 0.11, 0.17), Vector3(q * (hw + 0.06), ny + (0.34 if kind != "bus" else 1.2), 0.86 if car else fz - 0.5), paint, 0.03)
		if car:
			for z: float in [0.72, -0.36, -1.36]:
				Mk.box(b, Vector3(0.006, 0.44, 0.008), Vector3(q * (hw - 0.0015), ny, z), blk)
			for z: float in [-0.2, -1.2]:
				Mk.box(b, Vector3(0.012, 0.022, 0.13), Vector3(q * (hw + 0.002), ny + 0.12, z), rim)
	Mk.box(b, Vector3(0.8 if kind != "bus" else 1.4, 0.13, 0.03), Vector3(0, ny - 0.14, fz - 0.004), blk)
	for z: float in [fz + 0.008, -fz - 0.006]:
		Mk.box(b, Vector3(0.44, 0.1, 0.012), Vector3(0, ny - 0.28, z), Mk.mat(Color("#f4f5f3"), 0.5))
	Mk.merge(b)
	_light_pool(root, fz)
	return ln


## 위에서 본 둥근 네모를 높이마다 이어 붙인 모양. rings: [폭, 길이, 모서리, 높이, 앞뒤로 밀기]
func _loft(b: Node3D, key: String, rings: Array, closed: bool, m: Material) -> void:
	var out: Array = []
	for r: Array in rings:
		out.append([WcLook.rrect(r[0], r[1], r[2]), r[3], 1.0, Vector2(0, r[4])])
	Mk.part(b, WcLook.loft(key, out, closed, closed), Vector3.ZERO, m)


## 창 사이의 기둥
func _pillars(b: Node3D, list: Array, m: Material) -> void:
	for q: float in [-1.0, 1.0]:
		var s := Vector3(q, 1, 1)
		for p: Array in list:
			Mk.tube(b, [(p[0] as Vector3) * s, (p[1] as Vector3) * s], 0.034, m)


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
