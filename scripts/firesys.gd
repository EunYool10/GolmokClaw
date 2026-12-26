class_name FireSys
extends Node3D
## 소방 설비 (1.11.0). When the fire alarm rings, every floor's sirens wail and flash, the hydrant
## cabinets' lamps blink, and (for a fire, not the alarm valve test) the sprinkler heads spray.
## Floors records each sprinkler head (_sprinkler) and builds this after every room; EpsRoom._ring
## calls set_ring. Only the heads near the camera get water: a small pool of emitters moves to the
## nearest ones, so the whole building can be "on" without hundreds of particles.
## Each hydrant cabinet has a working door and a push button that rings the alarm from that floor.

const SPRAY_N := 6
const SPRAY_RANGE := 9.0
## The wall sirens' centre height; a conduit runs from each one down into its cabinet (top 1.88).
const SIREN_Y := 2.17
## Where the cabinet's push button sits (cabinet coordinates).
const BTN_AT := Vector3(-0.2, 1.705, -0.115)
## [position (the cabinet's front plane is 0.09 in front of the wall), turn, the place's name]
const CABINETS := [
	[Vector3(-3.2, 0, 4.36), 0.0, "1층 가게"],
	[Floors.O2 + Vector3(0.3, 0, -2.61), 0.0, "2층 홀"],
	[ControlRoom.O3 + Vector3(-1.5, 0, ControlRoom.FRONT - 0.09), 0.0, "3층 상황실"],
	[Floors.OB + Vector3(0.2, 0, 2.11), 0.0, "지하 창고"],
	[Vector3(150.12, 0, 4.4), -90.0, "대강당 왼쪽"],
	[Vector3(169.88, 0, 4.4), 90.0, "대강당 오른쪽"],
	[Vector3(173.16, 0.45, 6.0), -90.0, "소강당 왼쪽"],
	[Vector3(186.84, 0.45, 6.0), 90.0, "소강당 오른쪽"],
	[Vector3(168.35, 2.25, 16.46), 180.0, "문화회관 로비"],
	[Vector3(151.65, 2.25, 16.46), 180.0, "문화회관 로비 왼쪽"],
]

static var _siren_s: AudioStreamWAV

var fl: Floors
var ringing := false
var spraying := false
var cab_open: Array = []

var _sirens: Array = []
var _snd: Array = []
var _doors: Array = []
var _btns: Array = []
var _lamp: StandardMaterial3D
var _strobe: StandardMaterial3D
## The answer lamps on the cabinets' push buttons: lit while the alarm rings.
var _answer: StandardMaterial3D
var _flash: OmniLight3D
var _sprays: Array = []
var _at: Array = []
var _water: StandardMaterial3D
var _t := 0.0
var _pick := 0.0


func build() -> void:
	_lamp = Mk.glow(Color("#ff3b30"), 2.2).duplicate() as StandardMaterial3D
	_strobe = Mk.glow(Color("#ff2a1f"), 0.4).duplicate() as StandardMaterial3D
	_answer = Mk.glow(Color("#ff3b30"), 0.0).duplicate() as StandardMaterial3D
	_answer.albedo_color = Color("#7a1c1c")
	for i in CABINETS.size():
		var c: Array = CABINETS[i]
		_cabinet(i, c[0], float(c[1]))
		var n := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(float(c[1])), 0)), c[0])
		_siren(n * Vector3(0, SIREN_Y, 0.09), float(c[1]), SIREN_Y - 0.1 - 1.88)
	# EPS실: over the hydrant cabinet that was already there (on the wall, like the others)
	_siren(Floors.OB + Vector3(4.4, SIREN_Y, 1.95), 0.0, SIREN_Y - 0.1 - 1.88)
	# 상황실: on the ceiling band right over the video wall, its lamp under it
	_siren(ControlRoom.O3 + Vector3(0, 2.88, -2.74), 180.0, 0.0, true, 1.4)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.16, 0.1)
	_flash.omni_range = 5.0
	_flash.light_energy = 0.0
	_flash.shadow_enabled = false
	_flash.visible = false
	add_child(_flash)


func where(i: int) -> String:
	return str(CABINETS[clampi(i, 0, CABINETS.size() - 1)][2])


## ring: sirens and lamps. spray: the sprinklers (a fire, not the alarm valve test).
func set_ring(ring: bool, spray: bool) -> void:
	if ring and not ringing:
		for p in _snd:
			var a := p as AudioStreamPlayer3D
			if a.stream == null:
				a.stream = siren_wav()
			a.play()
	elif not ring and ringing:
		for p in _snd:
			(p as AudioStreamPlayer3D).stop()
		_strobe.emission_energy_multiplier = 0.4
		_lamp.emission_energy_multiplier = 2.2
		_flash.visible = false
	ringing = ring
	_answer.emission_energy_multiplier = 3.0 if ring else 0.0
	_answer.albedo_color = Color("#ff5a4a") if ring else Color("#7a1c1c")
	if spray != spraying:
		spraying = spray
		if spray and _sprays.is_empty():
			_make_sprays()
		if not spray:
			for k in _sprays.size():
				(_sprays[k] as CPUParticles3D).emitting = false
				(_sprays[k].get_child(0) as AudioStreamPlayer3D).stop()
				_at[k] = -1
		_pick = 0.0


func toggle_cab(i: int) -> void:
	cab_open[i] = not cab_open[i]
	var tw := create_tween()
	tw.tween_property(_doors[i], "rotation_degrees:y", 80.0 if cab_open[i] else 0.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	Sfx.play("door", -6.0, 1.3)


## The cabinet's own push button moves in or out with the alarm.
func press_btn(i: int, on: bool) -> void:
	var b: Node3D = _btns[i]
	var tw := create_tween()
	tw.tween_property(b, "position:z", 0.006 if on else 0.0, 0.08)


func _process(dt: float) -> void:
	if not ringing and not spraying:
		return
	_t += dt
	if ringing:
		var b := fmod(_t, 1.0)
		var on := b < 0.06 or (b > 0.15 and b < 0.21)
		_strobe.emission_energy_multiplier = 7.0 if on else 0.4
		_flash.light_energy = 2.6 if on else 0.0
		_lamp.emission_energy_multiplier = 3.2 if fmod(_t, 0.5) < 0.25 else 0.2
	_pick -= dt
	if _pick > 0.0:
		return
	_pick = 0.4
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var me := to_local(cam.global_position)
	if ringing:
		var best := 12.0
		var at := Vector3.ZERO
		for s in _sirens:
			var d := me.distance_to(s)
			if d < best:
				best = d
				at = s
		_flash.visible = best < 12.0
		_flash.position = at
	if spraying:
		_aim(me)


## Moves the spray pool to the heads nearest the camera, leaving alone the ones already on one.
func _aim(me: Vector3) -> void:
	var near: Array = []
	for k in fl.heads.size():
		var d := me.distance_to(fl.heads[k])
		if d < SPRAY_RANGE:
			near.append([d, k])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var want: Array = []
	for e in near.slice(0, SPRAY_N):
		want.append(int(e[1]))
	var free: Array = []
	for k in _sprays.size():
		if want.has(_at[k]):
			want.erase(_at[k])
		else:
			free.append(k)
	for k in free:
		var p := _sprays[k] as CPUParticles3D
		var s := p.get_child(0) as AudioStreamPlayer3D
		if want.is_empty():
			p.emitting = false
			s.stop()
			_at[k] = -1
			continue
		var h: int = want.pop_front()
		_at[k] = h
		p.position = fl.heads[h] + Vector3(0, -0.05, 0)
		p.emitting = true
		if not s.playing:
			s.play(randf() * 1.5)


func _make_sprays() -> void:
	_water = StandardMaterial3D.new()
	_water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water.albedo_color = Color(0.84, 0.92, 1.0, 0.42)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.005, 0.055, 0.005)
	drop.material = _water
	var hiss := EpsRoom._water_wav()
	for k in SPRAY_N:
		var p := CPUParticles3D.new()
		p.amount = 90
		p.lifetime = 0.8
		p.mesh = drop
		p.local_coords = false
		p.particle_flag_align_y = true
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.02
		p.direction = Vector3(0, -1, 0)
		p.spread = 80.0
		p.initial_velocity_min = 1.4
		p.initial_velocity_max = 3.0
		p.gravity = Vector3(0, -9.8, 0)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.emitting = false
		add_child(p)
		var s := AudioStreamPlayer3D.new()
		s.stream = hiss
		s.bus = "Sfx"
		s.pitch_scale = 1.5
		s.unit_size = 1.6
		s.max_distance = 10.0
		s.volume_db = -12.0
		p.add_child(s)
		_sprays.append(p)
		_at.append(-1)


# --- models -----------------------------------------------------------------------------------

## An indoor hydrant cabinet on the wall (its front faces -z before turning): a hollow steel box
## with a hose reel and an angle valve, a glass door hinged on its right edge (seen from the room),
## and over the door, in the same frame, the alarm set (alarm_top).
func _cabinet(i: int, pos: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot
	add_child(n)
	var red := Mk.mat(Color("#c8323d"), 0.4, 0.2)
	var white := Color("#fbfaf6")
	Mk.box(n, Vector3(0.66, 1.1, 0.03), Vector3(0, 0.95, 0.073), Mk.mat(Color("#5a1d20"), 0.6))
	for sx in [-0.34, 0.34]:
		Mk.box(n, Vector3(0.02, 1.14, 0.17), Vector3(sx, 0.95, 0.005), red)
	Mk.box(n, Vector3(0.7, 0.02, 0.17), Vector3(0, 0.39, 0.005), red)
	# hose reel (1.22: 납작한 원판 대신 진짜 감개): a red back flange and hub, the flat canvas hose wound round
	# in rings, the front rim, the hose running round to a nozzle hanging in its clip; the angle valve with
	# its red handwheel underneath
	var rc := Vector3(-0.07, 0.84, 0.0)
	var dkred := Mk.mat(Color("#9e2630"), 0.45, 0.2)
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	Mk.cyl(n, 0.2, 0.008, rc + Vector3(0, 0, 0.05), dkred, Vector3(90, 0, 0), -1.0, 40)
	Mk.cyl(n, 0.07, 0.1, rc, red, Vector3(90, 0, 0), -1.0, 24)
	Mk.cyl(n, 0.025, 0.104, rc, Mk.chrome(), Vector3(90, 0, 0), -1.0, 16)
	var hose := [Mk.fabric(Color("#ece2cc")), Mk.fabric(Color("#ddd1b6"))]
	for k in 6:
		var rr := 0.082 + k * 0.019
		var pts: Array = []
		for j in 36:
			var a := j * TAU / 36.0
			pts.append(Vector3(cos(a) * rr, sin(a) * rr, 0))
		var ring := Mk.tube(n, pts, 0.0095, hose[k % 2], true)
		ring.position = rc + Vector3(0, 0, 0.012)
		ring.scale = Vector3(1, 1, 2.6)
	var rim: Array = []
	for j in 48:
		var a := j * TAU / 48.0
		rim.append(Vector3(cos(a) * 0.2, sin(a) * 0.2, 0))
	var rm := Mk.tube(n, rim, 0.006, red, true)
	rm.position = rc + Vector3(0, 0, -0.03)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		Mk.box(n, Vector3(0.01, 0.13, 0.006), rc + Vector3(cos(a) * 0.135, sin(a) * 0.135, -0.03), red, Vector3(0, 0, rad_to_deg(a) - 90.0))
	Mk.tube(n, [rc + Vector3(0.18, 0.03, 0.0), Vector3(0.15, 1.02, -0.01), Vector3(0.2, 1.03, -0.03), Vector3(0.215, 0.99, -0.035)], 0.012, hose[0])
	Mk.box(n, Vector3(0.05, 0.018, 0.07), Vector3(0.215, 0.9, 0.022), Mk.chrome())
	Mk.cyl(n, 0.018, 0.035, Vector3(0.215, 0.97, -0.035), brass, Vector3.ZERO, -1.0, 16)
	Mk.cyl(n, 0.019, 0.09, Vector3(0.215, 0.91, -0.035), Mk.mat(Color("#1d1f24"), 0.7), Vector3.ZERO, 0.016, 16)
	Mk.cyl(n, 0.014, 0.07, Vector3(0.215, 0.83, -0.035), brass, Vector3.ZERO, 0.008, 16)
	Mk.cyl(n, 0.02, 0.14, Vector3(0.2, 0.48, 0.03), red, Vector3.ZERO, -1.0, 14)
	Mk.sph(n, 0.028, Vector3(0.2, 0.57, 0.02), brass, Vector3.ONE, 14)
	Mk.cyl(n, 0.022, 0.07, Vector3(0.2, 0.6, 0.02), brass, Vector3(90, 0, 0), -1.0, 14)
	Mk.cyl(n, 0.006, 0.05, Vector3(0.2, 0.62, -0.03), brass, Vector3(90, 0, 0), -1.0, 8)
	var wheel: Array = []
	for j in 28:
		var a := j * TAU / 28.0
		wheel.append(Vector3(0.2 + cos(a) * 0.042, 0.62 + sin(a) * 0.042, -0.055))
	Mk.tube(n, wheel, 0.006, red, true)
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		Mk.box(n, Vector3(0.006, 0.042, 0.006), Vector3(0.2 + cos(a) * 0.021, 0.62 + sin(a) * 0.021, -0.055), red, Vector3(0, 0, rad_to_deg(a) - 90.0))
	Mk.cyl(n, 0.012, 0.014, Vector3(0.2, 0.62, -0.055), red, Vector3(90, 0, 0), -1.0, 12)
	# 1.23: 소화전 글씨가 있는 윗판은 붙박이고, 그 아래 유리문만 열린다 (전에는 윗판까지 함께 열렸다)
	var up := Node3D.new()
	up.position = Vector3(-0.35, 0, -0.0905)
	n.add_child(up)
	Mk.box(up, Vector3(0.7, 0.413, 0.015), Vector3(0.35, 1.2935, 0.0075), red)
	Mk.box(n, Vector3(0.66, 0.012, 0.14), Vector3(0, 1.093, -0.002), red)
	fl._text(up, "소화전", Vector3(0.35, 1.31, -0.0015), 190, white, Mk.dot_b, 0.0006, 180.0)
	fl._text(up, "옥내 소화전 · 사용 시 아래 문을 여세요", Vector3(0.35, 1.19, -0.0015), 34, white, Mk.dot, 0.0006, 180.0)
	Mk.box(up, Vector3(0.6, 0.003, 0.002), Vector3(0.35, 1.225, -0.001), Mk.mat(white, 0.6))
	# the door
	var d := Node3D.new()
	d.position = Vector3(-0.35, 0, -0.0905)
	n.add_child(d)
	Mk.box(d, Vector3(0.7, 0.15, 0.015), Vector3(0.35, 0.475, 0.0075), red)
	Mk.box(d, Vector3(0.7, 0.012, 0.015), Vector3(0.35, 1.076, 0.0075), red)
	for sx in [0.035, 0.665]:
		Mk.box(d, Vector3(0.07, 0.52, 0.015), Vector3(sx, 0.81, 0.0075), red)
	for hy in [0.46, 1.02]:
		Mk.cyl(d, 0.006, 0.06, Vector3(0.004, hy, -0.001), Mk.chrome(), Vector3.ZERO, -1.0, 10)
	Mk.box(d, Vector3(0.56, 0.52, 0.004), Vector3(0.35, 0.81, 0.006), Mk.glass(Color(0.8, 0.85, 0.9, 0.22))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Mk.box(d, Vector3(0.02, 0.12, 0.02), Vector3(0.64, 0.82, -0.012), Mk.chrome())
	_doors.append(d)
	cab_open.append(false)
	_btns.append(alarm_top(fl, n, _lamp, _answer))
	var tf := n.transform
	fl._usable("fire_btn:%d" % i, Vector3(0.12, 0.12, 0.06), tf * BTN_AT, rot)
	fl._usable("fire_cab:%d" % i, Vector3(0.7, 0.68, 0.05), tf * Vector3(0, 0.74, -0.12), rot)
	fl._block(Vector3(0.76, 1.9, 0.2), tf * Vector3(0, 0.95, 0.0), rot)


## The top of a hydrant cabinet (1.12.1): one flush red panel inside the cabinet's own frame with
## the alarm set built into it, as on real cabinets: the push button (발신기) under a clear cover
## with its answer lamp and phone jack, the red position lamp (표시등) and the bell (경종).
## n is the cabinet (front faces -z, door front at z -0.09, wall at z 0.09). Returns the button,
## which moves along +z when pressed.
static func alarm_top(f: Floors, n: Node3D, lamp: Material, answer: Material = null) -> Node3D:
	var red := Mk.mat(Color("#c8323d"), 0.4, 0.2)
	var white := Color("#fbfaf6")
	var zf := -0.0905
	for sx in [-0.34, 0.34]:
		Mk.box(n, Vector3(0.02, 0.36, 0.17), Vector3(sx, 1.7, 0.005), red)
	for sy in [1.51, 1.87]:
		Mk.box(n, Vector3(0.7, 0.02, 0.17), Vector3(0, sy, 0.005), red)
	Mk.box(n, Vector3(0.656, 0.34, 0.012), Vector3(0, 1.69, zf + 0.006), red)
	for sx in [-0.31, 0.31]:
		for sy in [1.545, 1.835]:
			Mk.cyl(n, 0.006, 0.003, Vector3(sx, sy, zf - 0.0015), Mk.chrome(), Vector3(90, 0, 0), -1.0, 8)
	for t in [["발신기", -0.2], ["표시등", 0.0], ["경종", 0.2]]:
		f._text(n, str(t[0]), Vector3(float(t[1]), 1.82, zf - 0.001), 22, white, Mk.dot_b, 0.0006, 180.0)
	f._text(n, "불이 나면 발신기를 세게 누르세요", Vector3(0, 1.548, zf - 0.001), 17, white, Mk.dot, 0.0006, 180.0)
	# 발신기: a raised box with a recess, the button in it under a clear cover, answer lamp and jack
	var hx := -0.2
	var hz := zf - 0.018
	Mk.box(n, Vector3(0.15, 0.2, 0.018), Vector3(hx, 1.69, zf - 0.009), Mk.mat(Color("#b52a34"), 0.35, 0.2))
	Mk.box(n, Vector3(0.1, 0.1, 0.004), Vector3(hx, 1.705, hz - 0.002), Mk.mat(Color("#7d1a22"), 0.5))
	var b := Node3D.new()
	b.position = Vector3(hx, 1.705, hz - 0.004)
	n.add_child(b)
	var bp := Node3D.new()
	b.add_child(bp)
	Mk.cyl(bp, 0.03, 0.014, Vector3(0, 0, -0.007), Mk.mat(Color("#e23a3f"), 0.35, 0.1), Vector3(90, 0, 0), -1.0, 24)
	f._text(bp, "누름", Vector3(0, 0, -0.0145), 20, white, Mk.dot_b, 0.0006, 180.0)
	var cover := Mk.box(n, Vector3(0.092, 0.092, 0.024), Vector3(hx, 1.705, hz - 0.012), Mk.glass(Color(0.92, 0.96, 1.0, 0.14)))
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Mk.sph(n, 0.007, Vector3(hx - 0.035, 1.627, hz), answer if answer != null else Mk.mat(Color("#7a1c1c"), 0.3), Vector3(1, 1, 0.6), 10)
	Mk.cyl(n, 0.009, 0.006, Vector3(hx + 0.035, 1.627, hz - 0.002), Mk.mat(Color("#1d1f24"), 0.5), Vector3(90, 0, 0), -1.0, 12)
	Mk.cyl(n, 0.004, 0.007, Vector3(hx + 0.035, 1.627, hz - 0.0025), Mk.mat(Color("#050506"), 0.8), Vector3(90, 0, 0), -1.0, 8)
	f._text(n, "응답", Vector3(hx - 0.035, 1.604, hz - 0.0005), 13, white, Mk.dot, 0.0006, 180.0)
	f._text(n, "전화", Vector3(hx + 0.035, 1.604, hz - 0.0005), 13, white, Mk.dot, 0.0006, 180.0)
	# 표시등: a red lens in a chrome ring
	Mk.cyl(n, 0.046, 0.01, Vector3(0, 1.7, zf - 0.005), Mk.chrome(), Vector3(90, 0, 0), -1.0, 28)
	Mk.sph(n, 0.038, Vector3(0, 1.7, zf - 0.0095), lamp, Vector3(1, 1, 0.5), 18)
	# 경종: a red gong on a dark base with the nut in the middle
	Mk.cyl(n, 0.074, 0.008, Vector3(0.2, 1.7, zf - 0.004), Mk.mat(Color("#2b2d31"), 0.5), Vector3(90, 0, 0), -1.0, 28)
	Mk.sph(n, 0.068, Vector3(0.2, 1.7, zf - 0.008), Mk.mat(Color("#cf2f38"), 0.22, 0.65), Vector3(1, 1, 0.4), 28)
	Mk.cyl(n, 0.016, 0.01, Vector3(0.2, 1.7, zf - 0.033), Mk.chrome(), Vector3(90, 0, 0), -1.0, 12)
	return bp


## A wall siren (its back on the wall, facing -z before turning): a white back box screwed to the
## wall, a red drum with a black grille in a chrome rim, a red strobe lens on top of the drum (under
## it when lamp_below). drop: a conduit from the back box down into the cabinet under it.
func _siren(pos: Vector3, rot: float, drop := 0.0, lamp_below := false, scl := 1.0) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot
	n.scale = Vector3.ONE * scl
	add_child(n)
	var red := Mk.mat(Color("#c8323d"), 0.35, 0.25)
	var base := Mk.mat(Color("#eceae4"), 0.5)
	var grille := Mk.mat(Color("#3d4046"), 0.5, 0.4)
	Mk.box(n, Vector3(0.17, 0.2, 0.035), Vector3(0, 0, -0.0175), base)
	for sx in [-0.068, 0.068]:
		for sy in [-0.082, 0.082]:
			Mk.cyl(n, 0.006, 0.003, Vector3(sx, sy, -0.0365), Mk.chrome(), Vector3(90, 0, 0), -1.0, 8)
	Mk.cyl(n, 0.062, 0.07, Vector3(0, 0, -0.07), red, Vector3(90, 0, 0), 0.074, 28)
	Mk.cyl(n, 0.078, 0.008, Vector3(0, 0, -0.108), Mk.chrome(), Vector3(90, 0, 0), -1.0, 28)
	Mk.cyl(n, 0.07, 0.004, Vector3(0, 0, -0.112), Mk.mat(Color("#1c1d21"), 0.7), Vector3(90, 0, 0), -1.0, 28)
	for r in [0.058, 0.045, 0.032, 0.019]:
		var ring: Array = []
		for k in 24:
			ring.append(Vector3(cos(k * TAU / 24.0) * r, sin(k * TAU / 24.0) * r, -0.1145))
		Mk.tube(n, ring, 0.0022, grille, true)
	for a in [0.0, 90.0]:
		Mk.box(n, Vector3(0.12, 0.004, 0.003), Vector3(0, 0, -0.1145), grille, Vector3(0, 0, a))
	Mk.sph(n, 0.012, Vector3(0, 0, -0.115), Mk.chrome(), Vector3(1, 1, 0.5), 12)
	var up := -1.0 if lamp_below else 1.0
	Mk.cyl(n, 0.028, 0.016, Vector3(0, up * 0.074, -0.07), base, Vector3.ZERO, -1.0, 20)
	Mk.sph(n, 0.028, Vector3(0, up * 0.088, -0.07), _strobe, Vector3(1, 1.15, 1), 16)
	fl._text(n, "사이렌", Vector3(0, -0.087 * up, -0.0355), 20, Color("#2b2723"), Mk.dot_b, 0.0006, 180.0)
	if drop > 0.0:
		var pipe := Mk.mat(Color("#d9d7d0"), 0.55)
		Mk.cyl(n, 0.009, drop + 0.01, Vector3(0, -0.1 - drop * 0.5 + 0.005, -0.014), pipe, Vector3.ZERO, -1.0, 12)
		Mk.box(n, Vector3(0.034, 0.012, 0.024), Vector3(0, -0.1 - drop * 0.5, -0.012), pipe)
		Mk.cyl(n, 0.013, 0.012, Vector3(0, -0.094 - drop, -0.014), Mk.mat(Color("#b9b7b0"), 0.5, 0.3), Vector3.ZERO, -1.0, 12)
	_sirens.append(n.position + n.basis * Vector3(0, 0, -0.3))
	var s := AudioStreamPlayer3D.new()
	s.position = n.position + n.basis * Vector3(0, 0, -0.1)
	s.bus = "Sfx"
	s.unit_size = 5.0
	s.max_distance = 30.0
	s.volume_db = -5.0
	add_child(s)
	_snd.append(s)


## 1.15.0: a real motor siren: one rise and fall of a village fire siren's alarm, cut so that the end runs into
## the start (from "Motorsirene - Feuerwehralarm" by Nallchen, Wikimedia Commons, public domain).
static func siren_wav() -> AudioStreamWAV:
	if _siren_s != null:
		return _siren_s
	_siren_s = load("res://assets/audio/siren.wav")
	_siren_s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_siren_s.loop_begin = 0
	_siren_s.loop_end = int(_siren_s.get_length() * _siren_s.mix_rate)
	return _siren_s
