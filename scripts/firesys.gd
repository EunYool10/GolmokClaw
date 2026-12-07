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
## [position (the cabinet's front plane is 0.09 in front of the wall), turn, the place's name]
const CABINETS := [
	[Vector3(-3.2, 0, 4.36), 0.0, "1층 가게"],
	[Floors.O2 + Vector3(0.3, 0, -2.61), 0.0, "2층 홀"],
	[ControlRoom.O3 + Vector3(-1.5, 0, 3.41), 0.0, "3층 상황실"],
	[Floors.OB + Vector3(-0.8, 0, 2.11), 0.0, "지하 창고"],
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
var _flash: OmniLight3D
var _sprays: Array = []
var _at: Array = []
var _water: StandardMaterial3D
var _t := 0.0
var _pick := 0.0


func build() -> void:
	_lamp = Mk.glow(Color("#ff3b30"), 2.2).duplicate() as StandardMaterial3D
	_strobe = Mk.glow(Color("#ff2a1f"), 0.4).duplicate() as StandardMaterial3D
	for i in CABINETS.size():
		var c: Array = CABINETS[i]
		_cabinet(i, c[0], float(c[1]))
		var n := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(float(c[1])), 0)), c[0])
		_siren(n * Vector3(0, 2.04, 0.09), float(c[1]))
	# EPS실: over the hydrant cabinet that was already there
	_siren(Floors.OB + Vector3(4.4, 2.02, 1.81), 0.0)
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
## and over it the push button, lamp and bell.
func _cabinet(i: int, pos: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot
	add_child(n)
	var red := Mk.mat(Color("#c8323d"), 0.4, 0.2)
	var white := Color("#fbfaf6")
	Mk.box(n, Vector3(0.66, 1.1, 0.02), Vector3(0, 0.95, 0.08), Mk.mat(Color("#5a1d20"), 0.6))
	for sx in [-0.34, 0.34]:
		Mk.box(n, Vector3(0.02, 1.14, 0.17), Vector3(sx, 0.95, 0.005), red)
	for sy in [0.39, 1.51]:
		Mk.box(n, Vector3(0.7, 0.02, 0.17), Vector3(0, sy, 0.005), red)
	Mk.cyl(n, 0.2, 0.07, Vector3(-0.05, 0.82, 0.02), Mk.mat(Color("#e8dcc0"), 0.7), Vector3(90, 0, 0), 0.2, 24)
	for k in 4:
		var a := k * 0.5
		Mk.tube(n, [Vector3(-0.05 + 0.19 * cos(a), 0.82 + 0.19 * sin(a), -0.017), Vector3(-0.05 + 0.19 * cos(a + 0.25), 0.82 + 0.19 * sin(a + 0.25), -0.017)], 0.004, Mk.mat(Color("#cfc2a4"), 0.7))
	Mk.cyl(n, 0.08, 0.072, Vector3(-0.05, 0.82, 0.02), Mk.mat(Color("#b8322e"), 0.5), Vector3(90, 0, 0), -1.0, 18)
	Mk.cyl(n, 0.03, 0.12, Vector3(0.22, 0.7, 0.0), Mk.mat(Color("#c9a24a"), 0.3, 0.8), Vector3.ZERO, -1.0, 12)
	Mk.cyl(n, 0.016, 0.16, Vector3(0.22, 0.86, 0.0), Mk.mat(Color("#2b2d31"), 0.5), Vector3.ZERO, 0.026, 12)
	# the door
	var d := Node3D.new()
	d.position = Vector3(-0.35, 0, -0.0905)
	n.add_child(d)
	Mk.box(d, Vector3(0.7, 0.17, 0.015), Vector3(0.35, 0.485, 0.0075), red)
	Mk.box(d, Vector3(0.7, 0.43, 0.015), Vector3(0.35, 1.285, 0.0075), red)
	for sx in [0.035, 0.665]:
		Mk.box(d, Vector3(0.07, 0.5, 0.015), Vector3(sx, 0.82, 0.0075), red)
	Mk.box(d, Vector3(0.56, 0.5, 0.004), Vector3(0.35, 0.82, 0.006), Mk.glass(Color(0.8, 0.85, 0.9, 0.22))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl._text(d, "소화전", Vector3(0.35, 1.22, -0.0015), 120, white, Mk.dot_b, 0.0006, 180.0)
	fl._text(d, "옥내 소화전 · 사용 시 문을 여세요", Vector3(0.35, 1.15, -0.0015), 30, white, Mk.dot, 0.0006, 180.0)
	Mk.box(d, Vector3(0.66, 0.003, 0.002), Vector3(0.35, 1.1, -0.001), Mk.mat(white, 0.6))
	Mk.box(d, Vector3(0.02, 0.12, 0.02), Vector3(0.64, 0.82, -0.012), Mk.chrome())
	_doors.append(d)
	cab_open.append(false)
	# push button, lamp and bell on a red plate over the cabinet
	Mk.box(n, Vector3(0.7, 0.27, 0.05), Vector3(0, 1.69, 0.065), red)
	Mk.sph(n, 0.035, Vector3(0, 1.72, 0.035), _lamp, Vector3(1, 1, 0.6), 14)
	Mk.box(n, Vector3(0.11, 0.11, 0.02), Vector3(-0.2, 1.72, 0.03), Mk.mat(Color("#a92a33"), 0.4, 0.2))
	var b := Node3D.new()
	b.position = Vector3(-0.2, 1.72, 0.0)
	var bp := Node3D.new()
	bp.position = Vector3.ZERO
	b.add_child(bp)
	n.add_child(b)
	Mk.cyl(bp, 0.025, 0.012, Vector3(0, 0, 0.014), Mk.mat(Color("#f4f4f2"), 0.5), Vector3(90, 0, 0), -1.0, 16)
	_btns.append(bp)
	Mk.cyl(n, 0.07, 0.04, Vector3(0.2, 1.72, 0.02), Mk.mat(Color("#b3262f"), 0.35, 0.3), Vector3(90, 0, 0), -1.0, 20)
	Mk.sph(n, 0.012, Vector3(0.2, 1.72, -0.002), Mk.chrome(), Vector3.ONE, 8)
	for t in [["발신기", -0.2], ["표시등", 0.0], ["경종", 0.2]]:
		fl._text(n, str(t[0]), Vector3(float(t[1]), 1.6, 0.0385), 22, white, Mk.dot_b, 0.0006, 180.0)
	fl._text(n, "누르시오", Vector3(-0.2, 1.8, 0.0385), 18, white, Mk.dot, 0.0006, 180.0)
	var tf := n.transform
	fl._usable("fire_btn:%d" % i, Vector3(0.12, 0.12, 0.06), tf * Vector3(-0.2, 1.72, 0.0), rot)
	fl._usable("fire_cab:%d" % i, Vector3(0.7, 1.08, 0.05), tf * Vector3(0, 0.95, -0.12), rot)
	fl._block(Vector3(0.76, 1.9, 0.2), tf * Vector3(0, 0.95, 0.0), rot)


## A wall siren (its back on the wall, facing -z before turning): a red horn with a grille, a red
## strobe dome on top, a small plate under it.
func _siren(pos: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot
	add_child(n)
	var red := Mk.mat(Color("#c8323d"), 0.4, 0.2)
	Mk.box(n, Vector3(0.18, 0.15, 0.02), Vector3(0, 0, -0.01), Mk.mat(Color("#e9e6df"), 0.5))
	Mk.cyl(n, 0.05, 0.08, Vector3(0, 0, -0.06), red, Vector3(90, 0, 0), 0.07, 24)
	Mk.cyl(n, 0.064, 0.004, Vector3(0, 0, -0.1), Mk.mat(Color("#2a2c31"), 0.6), Vector3(90, 0, 0), -1.0, 24)
	for r in [0.05, 0.034, 0.018]:
		Mk.cyl(n, r, 0.004, Vector3(0, 0, -0.103), Mk.mat(Color("#5b5e64"), 0.5, 0.4), Vector3(90, 0, 0), r - 0.006, 24)
	Mk.cyl(n, 0.03, 0.02, Vector3(0, 0.085, -0.03), Mk.mat(Color("#e9e6df"), 0.5), Vector3.ZERO, -1.0, 18)
	Mk.sph(n, 0.03, Vector3(0, 0.1, -0.03), _strobe, Vector3(1, 1.1, 1), 16)
	fl._text(n, "사이렌", Vector3(0, -0.105, -0.001), 26, Color("#2b2723"), Mk.dot_b, 0.0006, 180.0)
	_sirens.append(n.position + n.basis * Vector3(0, 0, -0.3))
	var s := AudioStreamPlayer3D.new()
	s.position = n.position + n.basis * Vector3(0, 0, -0.1)
	s.bus = "Sfx"
	s.unit_size = 5.0
	s.max_distance = 30.0
	s.volume_db = -5.0
	add_child(s)
	_snd.append(s)


## A siren wail: the pitch sweeps up and down once every four seconds. The mean pitch times the
## length is a whole number of cycles, so the loop joins without a click.
static func siren_wav() -> AudioStreamWAV:
	if _siren_s != null:
		return _siren_s
	var rate := 22050
	var per := 4.0
	var n := int(rate * per)
	var a := PackedFloat32Array()
	a.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		ph += (975.0 - 450.0 * cos(TAU * t / per)) / rate
		var x := TAU * ph
		a[i] = 0.55 * sin(x) + 0.2 * sin(3.0 * x) + 0.1 * sin(5.0 * x)
	_siren_s = EpsRoom._wav(a, rate)
	return _siren_s
