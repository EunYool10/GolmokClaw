class_name Hvac
extends Node3D
## 1.16.0: 냉난방 · 환기. 상황실에 천장 에어컨이 생겨서 에어컨은 세 곳(1층, 2층, 3층 상황실), 환풍기는 네 곳(그 셋과 지하
## 창고)이다. 상황실 벽의 제어기(Pads "hvac")와 전화로 부탁한 일이 모두 여기를 거친다.

const ZN := ["1층 매장", "2층", "3층 상황실"]
const VN := ["1층 매장", "2층", "3층 상황실", "지하 창고"]
const SPEED := ["끔", "약", "강"]
const BLOW := ["약", "중", "강", "자동"]
const SPIN := [0.0, 8.0, 17.0]
const PPM := [1280.0, 690.0, 520.0]
const PEOPLE := [60.0, 0.0, 90.0, -70.0]

signal changed

var fl: Floors
var vent: Array = [1, 1, 1, 1]
var co2: Array = [720.0, 690.0, 780.0, 640.0]
var _rotors: Array = [[], [], [], []]
var _spd: Array = [0.0, 0.0, 0.0, 0.0]
var _leds: Array = []
var _snd: Array = [null, null, null, null]
var _t := 0.0
var _ac_t := 0.0
var _sig := ""
static var _blades: ArrayMesh
static var _plates := {}


func build() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the fans keep turning, and the rooms keep changing, while the panel is open
	for k in 4:
		_leds.append(Mk.glow(Color("#3ddc84"), 2.0).duplicate())
	var cf := ConfigFile.new()
	if cf.load(fl._ac_cfg()) == OK:
		for k in 4:
			vent[k] = clampi(int(cf.get_value("vent", "v%d" % k, 1)), 0, 2)
	var o3 := ControlRoom.O3
	fl.ac_new_zone()
	fl._ac_unit(o3 + Vector3(2.0, 0, -1.0), 0.26)
	fl._ac_controller(o3 + Vector3(-3.75, 1.53, 3.5), 180.0, "ac3")
	fl.ac_zone_set(0)
	_fan(0, Vector3(-2.4, 2.99, 1.85), 0.5)
	_fan(1, Floors.O2 + Vector3(1.0, 2.8, -1.25), 0.44)
	_fan(1, Floors.O2 + Vector3(-1.2, 2.8, -6.0), 0.44)
	_fan(2, o3 + Vector3(0, 2.99, -1.0), 0.46)
	_fan(2, o3 + Vector3(0, 2.99, 1.0), 0.46)
	_fan(3, Floors.OB + Vector3(-1.15, 2.6, 0.45), 0.42)
	for k in 4:
		_spd[k] = SPIN[_run(k)]
	_leds_now()


# --- 환풍기 모양 -----------------------------------------------------------------------------------

## One exhaust fan on a ceiling: a white box, a face plate with a round mouth, the dark well behind it, five
## blades on a hub, a wire guard of rings and ribs, a lamp on the edge that is lit while it runs.
## at: on the ceiling's face.
func _fan(k: int, at: Vector3, w: float) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var white := Mk.mat(Color("#f1f1ed"), 0.42)
	var dark := Mk.mat(Color("#1a1c1f"), 0.9)
	var wire := Mk.mat(Color("#d9dcdd"), 0.35, 0.5)
	var h := 0.085
	var r := w * 0.41
	var body := Node3D.new()
	n.add_child(body)
	for s in [-1.0, 1.0]:
		Mk.box(body, Vector3(w, h, 0.012), Vector3(0, -h / 2.0, s * (w / 2.0 - 0.006)), white)
		Mk.box(body, Vector3(0.012, h, w - 0.024), Vector3(s * (w / 2.0 - 0.006), -h / 2.0, 0), white)
	Mk.box(body, Vector3(w - 0.02, 0.004, w - 0.02), Vector3(0, -0.004, 0), dark)
	Mk.part(body, _plate(w + 0.03, r), Vector3(0, -h, 0), white)
	# the rim round the mouth, the guard: rings and ribs bowed a little downwards
	Mk.tube(body, _ring(r, -h - 0.002), 0.006, white, true)
	for q in 5:
		var u := (q + 1.2) / 6.0
		Mk.tube(body, _ring(r * u, -h - 0.006 - 0.012 * (1.0 - u * u)), 0.0014, wire, true)
	for q in 8:
		var a := TAU * q / 8.0 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		Mk.tube(body, [d * r * 0.16 + Vector3(0, -h - 0.018, 0), d * r * 0.6 + Vector3(0, -h - 0.014, 0), d * r + Vector3(0, -h - 0.004, 0)], 0.0017, wire)
	Mk.cyl(body, r * 0.19, 0.008, Vector3(0, -h - 0.018, 0), white, Vector3.ZERO, r * 0.15, 24)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Mk.cyl(body, 0.005, 0.003, Vector3(sx * w * 0.455, -h - 0.0045, sz * w * 0.455), Mk.chrome(), Vector3.ZERO, -1.0, 10)
	Mk.merge(body)
	Mk.sph(n, 0.0045, Vector3(w * 0.455, -h - 0.004, w * 0.36), _leds[k], Vector3.ONE, 8)
	var rt := Node3D.new()
	rt.position = Vector3(0, -h * 0.55, 0)
	n.add_child(rt)
	if _blades == null:
		_blades = _blade_mesh()
	var bm := Mk.mat(Color("#e2e5e6"), 0.5).duplicate() as StandardMaterial3D
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	Mk.part(rt, _blades, Vector3.ZERO, bm, Vector3.ZERO, Vector3(r * 0.95, r * 0.95, r * 0.95))
	Mk.cyl(rt, r * 0.23, 0.032, Vector3.ZERO, Mk.mat(Color("#c3c8ca"), 0.4), Vector3.ZERO, -1.0, 24)
	(_rotors[k] as Array).append(rt)
	if _snd[k] == null and Sfx.streams.has("air"):
		var p := AudioStreamPlayer3D.new()
		p.stream = Sfx.streams["air"]
		p.bus = "Sfx"
		p.unit_size = 2.2
		p.max_distance = 9.0
		p.pitch_scale = 0.82
		p.position = Vector3(0, -0.1, 0)
		n.add_child(p)
		_snd[k] = p


static func _ring(r: float, y: float) -> Array:
	var out: Array = []
	for i in 40:
		var a := TAU * i / 40.0
		out.append(Vector3(cos(a) * r, y, sin(a) * r))
	return out


## A square plate with a round hole, facing down.
static func _plate(w: float, r: float) -> ArrayMesh:
	var key := "%.3f_%.3f" % [w, r]
	if _plates.has(key):
		return _plates[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := w / 2.0
	var n := 48
	for i in n:
		var q: Array = []
		for j in 2:
			var a := TAU * (i + j) / n
			var d := Vector3(cos(a), 0, sin(a))
			q.append(d * r)
			q.append(d * (hw / maxf(absf(d.x), absf(d.z))))
		for v in [q[0], q[3], q[1], q[0], q[2], q[3]]:
			st.set_normal(Vector3.DOWN)
			st.add_vertex((v as Vector3) + Vector3(0, -0.003, 0))
		# the well's wall going up from the hole
		for v in [[q[0], 0.0], [q[2], 0.07], [q[2], 0.0], [q[0], 0.0], [q[0], 0.07], [q[2], 0.07]]:
			st.set_normal(-(v[0] as Vector3).normalized())
			st.add_vertex((v[0] as Vector3) + Vector3(0, -0.003 + float(v[1]), 0))
	# the plate's outer edge
	for s in 4:
		var b := Basis(Vector3.UP, s * PI / 2.0)
		var e := [b * Vector3(-hw, 0.003, hw), b * Vector3(hw, 0.003, hw), b * Vector3(hw, -0.003, hw), b * Vector3(-hw, -0.003, hw)]
		for v in [e[0], e[2], e[1], e[0], e[3], e[2]]:
			st.set_normal(b * Vector3(0, 0, 1))
			st.add_vertex(v)
	var m := st.commit()
	_plates[key] = m
	return m


## Five twisted blades, 1.0 = the tip's radius.
static func _blade_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 5:
		var a0 := TAU * b / 5.0
		var pt := func(i: int, j: int) -> Vector3:
			var u := i / 6.0
			var v := j / 5.0 - 0.5
			var rr := lerpf(0.2, 0.97 - 0.07 * absf(v) * 2.0, u)
			var wide := lerpf(0.75, 0.95, sin(u * PI * 0.9))
			var tilt := lerpf(0.24, 0.13, u)
			return Vector3(cos(a0 + v * wide + u * 0.25) * rr, v * tilt * 1.3, sin(a0 + v * wide + u * 0.25) * rr)
		for i in 6:
			for j in 5:
				var p := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
				for q in [0, 1, 2, 0, 2, 3]:
					st.set_smooth_group(0)
					st.add_vertex(p[q])
	st.index()
	st.generate_normals()
	return st.commit()


# --- 환풍기 ----------------------------------------------------------------------------------------

func powered() -> bool:
	return fl.eps == null or fl.eps.powered(10)


## The speed it really runs at (0 while its breaker is down).
func _run(k: int) -> int:
	return int(vent[k]) if powered() else 0


## k: which fan, -1 for all. false: the breaker is down.
func vent_do(k: int, s: int) -> bool:
	if not powered():
		return false
	for i in 4:
		if k < 0 or k == i:
			vent[i] = clampi(s, 0, 2)
	var cf := ConfigFile.new()
	cf.load(fl._ac_cfg())
	for i in 4:
		cf.set_value("vent", "v%d" % i, vent[i])
	cf.save(fl._ac_cfg())
	_leds_now()
	changed.emit()
	return true


func power_changed() -> void:
	_leds_now()
	changed.emit()


func _leds_now() -> void:
	for k in 4:
		var m: StandardMaterial3D = _leds[k]
		var on := _run(k) > 0
		m.emission_enabled = on
		m.albedo_color = Color("#3ddc84") if on else Color("#39413c")


static func air_word(ppm: float) -> String:
	return "좋음" if ppm < 800.0 else ("보통" if ppm < 1000.0 else "나쁨")


# --- 에어컨 ----------------------------------------------------------------------------------------

func info(z: int) -> Dictionary:
	var was := fl.ac_zone
	fl.ac_zone_set(z)
	var d := {"on": fl.ac_on, "mode": fl.ac_mode, "set": fl.ac_set, "fan": fl.ac_fan, "room": fl.ac_room, "hum": fl.ac_hum,
		"pw": fl.eps == null or fl.eps.powered(Floors.AC_BREAKER[z])}
	fl.ac_zone_set(was)
	return d


## what: on · off · toggle · mode · set · step · fan. z -1: all three. false: no power there (with -1, anywhere).
func ac_do(z: int, what: String, v := 0) -> bool:
	if z < 0:
		var any := false
		if what == "toggle":
			what = "off" if any_on() else "on"
		for i in 3:
			any = ac_do(i, what, v) or any
		return any
	if not bool(info(z).pw):
		return false
	var was := fl.ac_zone
	fl.ac_zone_set(z)
	fl.ac_used = true
	match what:
		"on":
			fl.ac_on = true
		"off":
			fl.ac_on = false
		"toggle":
			fl.ac_on = not fl.ac_on
		"mode":
			fl.ac_mode = clampi(v, 0, 3)
			fl.ac_on = true
		"set":
			fl.ac_set = clampi(v, 18, 30)
		"step":
			fl.ac_set = clampi(fl.ac_set + v, 18, 30)
		"fan":
			fl.ac_fan = clampi(v, 0, 3)
	if not fl.ac_on:
		fl.ac_timer = 0
		fl.ac_off_at = 0.0
	fl._ac_save()
	fl._ac_show()
	fl.ac_zone_set(was)
	changed.emit()
	return true


func any_on() -> bool:
	for z in 3:
		if bool(info(z).on):
			return true
	return false


# --- 제어기 화면의 단추 -------------------------------------------------------------------------------

## ac:<구역>:<할 일>:<값>, v:<환풍기>:<세기>. 구역 -1은 전체.
func press(id: String) -> void:
	var p := id.split(":")
	var ok := true
	if p[0] == "ac":
		ok = ac_do(int(p[1]), p[2], int(p[3]) if p.size() > 3 else 0)
	elif p[0] == "v":
		ok = vent_do(int(p[1]), int(p[2]))
	if ok:
		Sfx.play("tick", -3.0, 1.5)
	else:
		Sfx.play("fail", -6.0)
		fl.eps.note.emit("차단기가 내려가 있어서 켜지지 않아요. EPS실에서 올려 주세요")


# --- 매 순간 ----------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	for k in 4:
		var run := _run(k)
		_spd[k] = move_toward(float(_spd[k]), SPIN[run], dt * (9.0 if run > 0 else 5.0))
		if float(_spd[k]) > 0.01:
			for r in _rotors[k]:
				(r as Node3D).rotation.y = fmod((r as Node3D).rotation.y + float(_spd[k]) * dt, TAU)
		var p: AudioStreamPlayer3D = _snd[k]
		if p != null:
			if run > 0:
				p.volume_db = move_toward(p.volume_db, -19.0 if run == 2 else -27.0, dt * 12.0)
				if not p.playing:
					p.volume_db = -40.0
					p.play()
			elif p.playing and float(_spd[k]) < 0.2:
				p.stop()
	if get_tree().paused:
		_ac_t -= dt
		if _ac_t <= 0.0:
			_ac_t = 0.25
			var was := fl.ac_zone
			for z in 3:
				fl.ac_zone_set(z)
				fl._ac_tick()
			fl.ac_zone_set(was)
	_t -= dt
	if _t > 0.0:
		return
	_t = 1.0
	var sig := ""
	for k in 4:
		var run := _run(k)
		co2[k] = clampf(move_toward(float(co2[k]), PPM[run] + PEOPLE[k], 6.0 if run == 2 else 3.0) + randf_range(-1.5, 1.5), 430.0, 1500.0)
		sig += "%d%d" % [int(float(co2[k]) / 10.0), run]
	for z in 3:
		var d := info(z)
		sig += str([d.on, d.mode, d.set, d.fan, snappedf(float(d.room), 0.5), d.pw])
	if sig != _sig:
		_sig = sig
		changed.emit()
