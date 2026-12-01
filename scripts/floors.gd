class_name Floors
extends Node3D
## Everything past the shop's own walls:
## the STAFF door and the staff corridor behind it (stairs up to 2층, stairs down to 지하 창고),
## the 2층 room with the limited machine, the basement storage, the developer's room inside it,
## and the street you see through the front door (weather and time of day).
## Lives at the world origin, so every position here is a world position.
## 2층 and 지하 are built far away from the shop and reached through a short fade.

const O2 := Vector3(40, 0, 0)
const OB := Vector3(-40, 0, 0)
const GATE_TEXT := {
	"staff": "도감 %d종을 모으면 열려요",
	"down": "도감 %d종부터 내려갈 수 있어요",
	"up": "STAFF 상위 키 · 도감 %d종",
	"dev": "도감 %d종을 모으면 열려요",
}

var doors := {}
var usables := {}
var leds := {}
var notes := {}
var chain: Node3D
var down_sign: Node3D
var ltd_root: Node3D
var ltd_items: Array = []
var board_l: Label3D
var ltd_board_l: Label3D
var weather := "clear"
var dawn := false
## Tests can pick the weather and the time of day.
var force_weather := ""
var force_dawn := false
var limited: Array = ["winter", "snack", 0]
var capsule: Capsule
var keys_root: Node3D
var keys_items: Array = []
## 내 방: places to put plushes, [position, scale]; and what the cursor walks over.
var room_slots: Array = []
var room_root: Node3D
var room_marks: Node3D
var room_items: Array = []
var wall_mat: StandardMaterial3D
var rug_mat: StandardMaterial3D
var lamp_mat: StandardMaterial3D
var room_light: OmniLight3D
var stars: Node3D
var card_root: Node3D
var particles: Array = []
var _rng := RandomNumberGenerator.new()
var _bulb: OmniLight3D
var _time := 0.0


func _process(dt: float) -> void:
	_time += dt
	if _bulb != null:
		_bulb.light_energy = 0.72 + 0.05 * sin(_time * 1.7) + (0.0 if fmod(_time, 9.0) > 0.12 else -0.35)


# --- helpers -----------------------------------------------------------------------

func _block(size: Vector3, pos: Vector3, rot := 0.0) -> StaticBody3D:
	var sb := Mk.solid(self, size, pos, Vector3(0, rot, 0))
	sb.collision_layer = 8
	return sb


func _usable(id: String, size: Vector3, pos: Vector3, rot := 0.0) -> void:
	var sb := Mk.solid(self, size, pos, Vector3(0, rot, 0))
	sb.collision_layer = 16
	sb.set_meta("use", id)
	usables[id] = sb


func _text(parent: Node3D, text: String, pos: Vector3, px: int, col: Color, f: Font, ps: float, rot_y := 0.0, lit := true) -> Label3D:
	var l := Mk.label(parent, text, pos, px, col, f, ps)
	l.rotation_degrees.y = rot_y
	l.shaded = lit
	return l


func _light(pos: Vector3, rng: float, e: float, col := Color(1.0, 0.92, 0.8)) -> OmniLight3D:
	var om := OmniLight3D.new()
	om.position = pos
	om.omni_range = rng
	om.light_energy = e
	om.light_color = col
	add_child(om)
	return om


## A door on a hinge. The panel runs along the pivot's +X; decorations go on the pivot.
func _door(id: String, hinge: Vector3, w: float, h: float, rot_y: float, swing: float, m: Material) -> Node3D:
	var pv := Node3D.new()
	pv.position = hinge
	pv.rotation_degrees.y = rot_y
	add_child(pv)
	Mk.box(pv, Vector3(w - 0.01, h, 0.045), Vector3(w / 2.0, h / 2.0, 0), m)
	doors[id] = {"pivot": pv, "rot": rot_y, "swing": swing, "open": false, "block": null}
	return pv


func is_open(id: String) -> bool:
	return doors.has(id) and bool(doors[id].open)


func open_door(id: String) -> void:
	if not doors.has(id) or bool(doors[id].open):
		return
	var d: Dictionary = doors[id]
	d.open = true
	var tw := create_tween()
	tw.tween_property(d.pivot, "rotation_degrees:y", float(d.rot) + float(d.swing), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if d.block != null:
		(d.block as StaticBody3D).collision_layer = 0
	if id != "up" and usables.has(id):
		(usables[id] as StaticBody3D).collision_layer = 0
	Sfx.play("door")


## A small lock box with a status light, on a door.
func _lock(pv: Node3D, gate: String, x: float, side := 1.0) -> void:
	Mk.box(pv, Vector3(0.08, 0.13, 0.02), Vector3(x, 1.24, side * 0.033), Mk.mat(Color("#1d1f24"), 0.5))
	var led := Mk.sph(pv, 0.009, Vector3(x, 1.285, side * 0.045), Mk.glow(Color("#ff4a3d"), 3.0), Vector3(1, 1, 0.6), 10)
	leds[gate] = led
	for gx in 3:
		for gy in 2:
			Mk.box(pv, Vector3(0.014, 0.012, 0.004), Vector3(x - 0.02 + gx * 0.02, 1.215 - gy * 0.022, side * 0.045), Mk.mat(Color("#8a8d93"), 0.4, 0.5))


## A taped paper note (handwritten).
func _note(parent: Node3D, gate: String, pos: Vector3, rot_y := 0.0, w := 0.3) -> void:
	var p := Mk.box(parent, Vector3(w, 0.11, 0.003), pos, Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, rot_y, 2))
	var l := _text(parent, "", pos + Basis(Vector3.UP, deg_to_rad(rot_y)) * Vector3(0, 0, 0.003), 72, Color("#2b2723"), Mk.font_pen, 0.0006, rot_y)
	l.rotation_degrees.z = 2
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = w / 0.0006 * 0.92
	notes[gate] = [l, p]


# --- build ---------------------------------------------------------------------------

func build(day: int, hour: int) -> void:
	_rng.seed = day * 7919 + 13
	var month := int(Time.get_date_dict_from_unix_time(day * 86400).month)
	var r := _rng.randf()
	var cold := month == 12 or month <= 2
	weather = "clear" if r < 0.45 else ("rain" if r < 0.75 or not cold else "snow")
	dawn = (hour >= 4 and hour < 7) or force_dawn
	if force_weather != "":
		weather = force_weather
	limited = Plush.limited_at(day)
	_staff_door()
	_corridor()
	_shop_board()
	_street()
	_second_floor()
	_storage()
	_dev_room()
	_my_room()
	_keys_board()
	_stamp_card()
	capsule = Capsule.new()
	capsule.position = Vector3(-2.3, 0, 4.18)
	capsule.rotation_degrees.y = 180.0
	add_child(capsule)
	capsule.build()
	_block(Vector3(0.56, 1.6, 0.5), Vector3(-2.3, 0.8, 4.18))
	_usable("capsule", Vector3(0.5, 0.9, 0.12), Vector3(-2.3, 0.6, 3.93))
	refresh()


## Fewer raindrops and snowflakes on the low graphics setting.
func set_quality(q: int) -> void:
	for p in particles:
		(p as GPUParticles3D).amount_ratio = 0.45 if q == 0 else 1.0


func _staff_door() -> void:
	var metal := Mk.mat(Color("#4a4f57"), 0.45, 0.4)
	for x in [-2.585, -1.815]:
		Mk.box(self, Vector3(0.07, 2.12, 0.16), Vector3(x, 1.06, -1.12), metal)
	Mk.box(self, Vector3(0.84, 0.07, 0.16), Vector3(-2.2, 2.085, -1.12), metal)
	var pv := _door("staff", Vector3(-2.55, 0, -1.12), 0.7, 2.04, 0.0, 95.0, Mk.mat(Color("#5d6b7a"), 0.5, 0.25))
	Mk.box(pv, Vector3(0.66, 0.2, 0.004), Vector3(0.35, 0.12, 0.025), Mk.chrome())
	Mk.box(pv, Vector3(0.38, 0.17, 0.006), Vector3(0.35, 1.62, 0.026), Mk.mat(Color("#fbfaf6"), 0.8))
	_text(pv, "STAFF ONLY", Vector3(0.35, 1.645, 0.03), 72, Color("#c8323d"), Mk.dot_b, 0.0006)
	_text(pv, "직원 전용", Vector3(0.35, 1.585, 0.03), 48, Color("#2b2723"), Mk.dot, 0.0006)
	for sd in [1.0, -1.0]:
		Mk.box(pv, Vector3(0.03, 0.2, 0.04), Vector3(0.62, 1.0, sd * 0.042), Mk.chrome())
	_lock(pv, "staff", 0.62)
	_note(pv, "staff", Vector3(0.33, 1.3, 0.026), 0.0, 0.34)
	var blk := _block(Vector3(0.7, 2.1, 0.2), Vector3(-2.2, 1.05, -1.16))
	doors.staff.block = blk
	_usable("staff", Vector3(0.7, 2.0, 0.12), Vector3(-2.2, 1.0, -1.08))


func _corridor() -> void:
	var cw := Mk.mat(Color("#6b7480"), 0.9)
	var concrete := Mk.mat(Color("#7c7a75"), 0.85)
	var dark := Mk.mat(Color("#0b0c0e"), 1.0)
	Mk.box(self, Vector3(0.1, 2.9, 2.75), Vector3(-2.75, 1.45, -2.495), cw)
	# right wall, with the door to 내 방
	Mk.box(self, Vector3(0.1, 2.9, 0.15), Vector3(0.05, 1.45, -1.195), cw)
	Mk.box(self, Vector3(0.1, 2.9, 2.0), Vector3(0.05, 1.45, -2.87), cw)
	Mk.box(self, Vector3(0.1, 0.9, 0.6), Vector3(0.05, 2.45, -1.57), cw)
	Mk.box(self, Vector3(2.9, 2.9, 0.1), Vector3(-1.35, 1.45, -3.87), cw)
	var ceil := Mk.mat(Color("#2a2d33"), 0.9)
	Mk.box(self, Vector3(1.85, 0.06, 2.65), Vector3(-1.775, 2.93, -2.495), ceil)
	Mk.box(self, Vector3(0.85, 0.06, 1.38), Vector3(-0.425, 2.93, -1.86), ceil)
	var fl := Mk.tex_mat(Mk.tiles(Color("#8d8a84"), Color("#827f79"), Color("#5f5c57")), 0.75, Vector3(4, 2, 1))
	Mk.box(self, Vector3(2.7, 0.02, 0.78), Vector3(-1.35, -0.01, -1.56), fl)
	Mk.box(self, Vector3(1.9, 0.02, 1.87), Vector3(-0.95, -0.01, -2.885), fl)

	# stairs down to 지하 창고 (left), with a chain across until you may go down
	for i in 10:
		var top := -0.17 * (i + 1)
		var zf := -1.95 - 0.18 * i
		Mk.box(self, Vector3(0.8, 0.17, 0.18), Vector3(-2.3, top - 0.085, zf - 0.09), concrete)
		Mk.box(self, Vector3(0.8, 0.012, 0.03), Vector3(-2.3, top + 0.006, zf - 0.015), Mk.mat(Color("#d9b43a"), 0.6))
	Mk.box(self, Vector3(0.8, 0.17, 0.02), Vector3(-2.3, -0.085, -1.96), concrete)
	Mk.box(self, Vector3(0.1, 2.0, 1.9), Vector3(-2.75, -1.0, -2.885), cw)
	Mk.box(self, Vector3(0.04, 2.0, 1.87), Vector3(-1.88, -1.0, -2.885), cw)
	Mk.box(self, Vector3(0.8, 2.0, 0.1), Vector3(-2.3, -1.0, -3.87), cw)
	Mk.box(self, Vector3(0.8, 0.02, 0.3), Vector3(-2.3, -1.72, -3.7), dark)
	_light(Vector3(-2.3, -1.3, -3.4), 1.6, 0.25, Color("#8fa6c8"))
	var rail := Mk.mat(Color("#3a3d44"), 0.4, 0.5)
	for z in [-1.98, -3.78]:
		Mk.cyl(self, 0.02, 1.0, Vector3(-1.9, 0.5, z), rail)
	Mk.cyl(self, 0.018, 1.82, Vector3(-1.9, 1.0, -2.88), rail, Vector3(90, 0, 0))
	Mk.cyl(self, 0.014, 1.82, Vector3(-1.9, 0.55, -2.88), rail, Vector3(90, 0, 0))
	chain = Node3D.new()
	add_child(chain)
	var yel := Mk.mat(Color("#e0b43a"), 0.5)
	var blk := Mk.mat(Color("#1b1c1f"), 0.5)
	var n := 12
	for i in n:
		var t := (i + 0.5) / n
		var x := lerpf(-2.68, -1.92, t)
		var y := 0.86 - 0.16 * (1.0 - pow(2.0 * t - 1.0, 2))
		var lk := Mk.cap(chain, 0.009, 0.07, Vector3(x, y, -1.97), yel if i % 2 == 0 else blk, Vector3(0, 0, 90 + (t - 0.5) * 50))
		lk.name = "L%d" % i
	Mk.box(chain, Vector3(0.32, 0.15, 0.008), Vector3(-2.3, 0.63, -1.965), Mk.mat(Color("#f0c43c"), 0.6))
	_text(chain, "지하 창고", Vector3(-2.3, 0.66, -1.96), 64, Color("#1b1c1f"), Mk.dot_b, 0.0006)
	notes["down"] = [_text(chain, "", Vector3(-2.3, 0.6, -1.96), 40, Color("#1b1c1f"), Mk.dot, 0.0006), null]
	down_sign = Node3D.new()
	add_child(down_sign)
	Mk.box(self, Vector3(0.006, 0.18, 0.5), Vector3(-2.697, 1.95, -2.5), Mk.mat(Color("#fbfaf6"), 0.8))
	_text(self, "B1 지하 창고 ↓", Vector3(-2.692, 1.95, -2.5), 72, Color("#2b2723"), Mk.dot_b, 0.0006, 90.0)
	_block(Vector3(0.82, 2.0, 1.9), Vector3(-2.3, 1.0, -2.88))
	_usable("down", Vector3(0.78, 1.0, 1.8), Vector3(-2.3, 0.35, -2.87))

	# stairs up to 2층 (right), behind a door that wants the STAFF 상위 키
	Mk.box(self, Vector3(0.06, 2.9, 1.87), Vector3(-0.85, 1.45, -2.885), cw)
	Mk.box(self, Vector3(0.1, 2.9, 0.06), Vector3(-0.8, 1.45, -1.95), cw)
	Mk.box(self, Vector3(0.1, 2.9, 0.06), Vector3(-0.05, 1.45, -1.95), cw)
	Mk.box(self, Vector3(0.65, 0.88, 0.06), Vector3(-0.425, 2.46, -1.95), cw)
	for i in 9:
		var top2 := 0.2 * (i + 1)
		Mk.box(self, Vector3(0.75, top2, 0.19), Vector3(-0.425, top2 / 2.0, -2.05 - 0.19 * i - 0.095), concrete)
		Mk.box(self, Vector3(0.75, 0.012, 0.03), Vector3(-0.425, top2 + 0.006, -2.05 - 0.19 * i - 0.015), Mk.mat(Color("#d9b43a"), 0.6))
	Mk.box(self, Vector3(0.1, 1.1, 1.3), Vector3(0.05, 3.45, -3.2), cw)
	Mk.box(self, Vector3(0.06, 1.1, 1.3), Vector3(-0.85, 3.45, -3.2), cw)
	Mk.box(self, Vector3(0.9, 1.1, 0.1), Vector3(-0.425, 3.45, -3.87), cw)
	Mk.box(self, Vector3(0.9, 0.04, 1.4), Vector3(-0.425, 4.0, -3.2), ceil)
	_light(Vector3(-0.425, 3.55, -3.4), 2.2, 0.55, Color(1.0, 0.86, 0.65))
	var pv := _door("up", Vector3(-0.75, 0, -1.95), 0.65, 2.0, 0.0, 95.0, Mk.mat(Color("#6e5a48"), 0.6))
	Mk.box(pv, Vector3(0.34, 0.2, 0.006), Vector3(0.325, 1.6, 0.026), Mk.mat(Color("#fbfaf6"), 0.8))
	_text(pv, "2층", Vector3(0.325, 1.64, 0.03), 96, Color("#2b2723"), Mk.dot_b, 0.0006)
	_text(pv, "STAFF ONLY", Vector3(0.325, 1.56, 0.03), 40, Color("#c8323d"), Mk.dot_b, 0.0006)
	Mk.box(pv, Vector3(0.03, 0.2, 0.04), Vector3(0.58, 1.0, 0.042), Mk.chrome())
	_lock(pv, "up", 0.58)
	_note(pv, "up", Vector3(0.3, 1.33, 0.026), 0.0, 0.32)
	_block(Vector3(0.9, 2.0, 1.92), Vector3(-0.425, 1.0, -2.89))
	_usable("up", Vector3(0.65, 2.0, 0.12), Vector3(-0.425, 1.0, -1.92))

	# back wall: staff notices, a mop bucket, the fuse box
	Mk.box(self, Vector3(0.74, 0.54, 0.02), Vector3(-1.37, 1.45, -3.81), Mk.mat(Color("#6c4a2d"), 0.7))
	Mk.box(self, Vector3(0.68, 0.48, 0.01), Vector3(-1.37, 1.45, -3.797), Mk.mat(Color("#c49a66"), 0.95))
	Mk.box(self, Vector3(0.52, 0.4, 0.003), Vector3(-1.37, 1.44, -3.79), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, -1.5))
	_text(self, "직원 안내", Vector3(-1.37, 1.6, -3.786), 84, Color("#c8323d"), Mk.font_pen, 0.0006)
	var rules := "1  인형이 14개보다 적으면 채워 넣기\n2  동전 교환기 화면 매일 보기\n3  2층 문은 STAFF 상위 키로만\n4  지하 창고 불은 꼭 끄고 나오기\n5  창고 안쪽 문은 열지 말 것"
	var rl := _text(self, rules, Vector3(-1.37, 1.41, -3.786), 34, Color("#2b2723"), Mk.font_b, 0.0005)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Mk.sph(self, 0.012, Vector3(-1.37, 1.64, -3.785), Mk.mat(Color("#c8323d"), 0.4), Vector3(1, 1, 0.5), 10)
	Mk.cyl(self, 0.13, 0.28, Vector3(-1.05, 0.14, -3.6), Mk.mat(Color("#d9b43a"), 0.5), Vector3.ZERO, 0.11)
	Mk.cyl(self, 0.012, 1.1, Vector3(-1.12, 0.62, -3.66), Mk.mat(Color("#9b6b43"), 0.7), Vector3(-10, 0, 14))
	Mk.sph(self, 0.08, Vector3(-1.04, 0.2, -3.6), Mk.fabric(Color("#cfcac0")), Vector3(1, 0.5, 1), 12)
	_block(Vector3(0.32, 1.0, 0.32), Vector3(-1.05, 0.5, -3.6))
	Mk.box(self, Vector3(0.03, 0.36, 0.26), Vector3(-0.885, 1.6, -3.2), Mk.mat(Color("#9a9ea5"), 0.5, 0.4))
	_text(self, "전기", Vector3(-0.9, 1.72, -3.2), 40, Color("#c8323d"), Mk.dot_b, 0.0006, -90.0)

	# one bare bulb
	Mk.cyl(self, 0.006, 0.18, Vector3(-1.35, 2.81, -2.5), Mk.mat(Color("#1b1c1f"), 0.5))
	Mk.sph(self, 0.035, Vector3(-1.35, 2.69, -2.5), Mk.glow(Color("#ffe2b0"), 3.0), Vector3(1, 1.2, 1), 12)
	_bulb = _light(Vector3(-1.35, 2.55, -2.5), 3.8, 0.72, Color(1.0, 0.88, 0.7))

	_block(Vector3(0.2, 3.0, 2.8), Vector3(-2.8, 1.5, -2.5))
	_block(Vector3(0.2, 3.0, 0.17), Vector3(0.1, 1.5, -1.185))
	_block(Vector3(0.2, 3.0, 2.03), Vector3(0.1, 1.5, -2.885))
	_block(Vector3(3.0, 3.0, 0.2), Vector3(-1.35, 1.5, -3.92))


## Chalkboard by the front door: 오늘의 가게.
func _shop_board() -> void:
	var wood := Mk.mat(Color("#8a5f3c"), 0.7)
	Mk.box(self, Vector3(1.12, 0.78, 0.04), Vector3(0.55, 1.58, 4.43), wood)
	Mk.box(self, Vector3(1.02, 0.68, 0.01), Vector3(0.55, 1.58, 4.405), Mk.mat(Color("#2b3f36"), 0.95))
	Mk.box(self, Vector3(1.0, 0.025, 0.05), Vector3(0.55, 1.18, 4.39), wood)
	for i in 3:
		Mk.cyl(self, 0.006, 0.06, Vector3(0.3 + i * 0.05, 1.205, 4.385), Mk.mat(Color("#f2efe6"), 0.9), Vector3(0, 0, 90))
	board_l = _text(self, "", Vector3(0.55, 1.6, 4.398), 128, Color("#f2efe6"), Mk.font_pen, 0.00062, 180.0)
	board_l.line_spacing = -14
	_usable("board", Vector3(1.1, 0.78, 0.1), Vector3(0.55, 1.58, 4.38))


func set_board(text: String) -> void:
	board_l.text = text


# --- outside ------------------------------------------------------------------------

func _sky_col() -> Color:
	return Color("#b4889e") if dawn else Color("#0d1526")


func _weather_fx(center: Vector3, ext: Vector3, fall: float) -> void:
	if weather == "clear":
		return
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(ext.x, 0.05, ext.z)
	pm.direction = Vector3(0.08, -1, 0)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if weather == "rain":
		p.amount = 320
		p.lifetime = fall / 6.5
		pm.spread = 2.0
		pm.initial_velocity_min = 6.0
		pm.initial_velocity_max = 7.0
		pm.gravity = Vector3(0, -2.0, 0)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.006, 0.2, 0.006)
		dm.albedo_color = Color(0.8, 0.86, 0.95, 0.35)
		bm.material = dm
		p.draw_pass_1 = bm
	else:
		p.amount = 220
		p.lifetime = fall / 0.55
		pm.spread = 30.0
		pm.initial_velocity_min = 0.35
		pm.initial_velocity_max = 0.6
		pm.gravity = Vector3(0, -0.15, 0)
		var sm := SphereMesh.new()
		sm.radius = 0.014
		sm.height = 0.028
		sm.radial_segments = 6
		sm.rings = 3
		dm.albedo_color = Color(1, 1, 1, 0.9)
		sm.material = dm
		p.draw_pass_1 = sm
	p.preprocess = p.lifetime
	p.process_material = pm
	p.position = center
	p.visibility_aabb = AABB(Vector3(-ext.x - 1, -fall - 1, -ext.z - 1), Vector3(ext.x * 2 + 2, fall + 2, ext.z * 2 + 2))
	add_child(p)
	particles.append(p)


func _facade(center: Vector3, w: float, h: float, rows: int, cols: int, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	Mk.box(self, Vector3(w, h, 0.2), center, Mk.mat(Color("#262a33"), 0.9))
	var lit := Mk.glow(Color("#ffd79a"), 1.4)
	var lit2 := Mk.glow(Color("#9fd0ff"), 1.0)
	var off := Mk.mat(Color("#141821"), 0.3)
	for r in rows:
		for c in cols:
			var x := center.x - w / 2.0 + (c + 0.5) * w / cols
			var y := center.y - h / 2.0 + 0.9 + r * 1.3
			var roll := rng.randf()
			var m: Material = lit if roll < 0.32 else (lit2 if roll < 0.4 else off)
			Mk.box(self, Vector3(0.62, 0.8, 0.02), Vector3(x, y, center.z - 0.11), m)


## The alley in front of the shop, seen through the glass door.
func _street() -> void:
	var wet := weather == "rain"
	Mk.box(self, Vector3(9, 0.02, 5.4), Vector3(1.9, -0.01, 7.2), Mk.mat(Color("#191b20") if wet else Color("#22242a"), 0.15 if wet else 0.85, 0.2 if wet else 0.0))
	Mk.box(self, Vector3(9, 0.08, 1.3), Vector3(1.9, 0.04, 5.2), Mk.mat(Color("#4a4c52"), 0.8))
	Mk.box(self, Vector3(9, 0.1, 0.08), Vector3(1.9, 0.05, 5.86), Mk.mat(Color("#6a6c70"), 0.7))
	if weather == "snow":
		Mk.box(self, Vector3(9, 0.02, 5.4), Vector3(1.9, 0.005, 7.2), Mk.mat(Color("#e8edf4"), 0.9))
		Mk.box(self, Vector3(9, 0.02, 1.3), Vector3(1.9, 0.085, 5.2), Mk.mat(Color("#e8edf4"), 0.9))
	_facade(Vector3(1.9, 3.5, 9.7), 12.0, 7.0, 5, 9, 41)
	Mk.box(self, Vector3(2.0, 0.42, 0.1), Vector3(0.4, 3.1, 9.55), Mk.glow(Color("#d8453f"), 1.6))
	Mk.label(self, "골목 분식", Vector3(0.4, 3.1, 9.49), 120, Color("#fff6e8"), Mk.font_b, 0.0022).rotation_degrees.y = 180.0
	Mk.box(self, Vector3(0.2, 6.0, 5.0), Vector3(-2.4, 3.0, 7.2), Mk.mat(Color("#1d2028"), 0.9))
	Mk.box(self, Vector3(0.2, 6.0, 5.0), Vector3(6.4, 3.0, 7.2), Mk.mat(Color("#1d2028"), 0.9))
	Mk.box(self, Vector3(24, 14, 0.1), Vector3(1.9, 5.0, 12.0), Mk.glow(_sky_col(), 0.35 if not dawn else 0.8))
	var pole := Mk.mat(Color("#2c2f36"), 0.5, 0.4)
	Mk.cyl(self, 0.045, 3.3, Vector3(0.0, 1.65, 5.6), pole)
	Mk.cyl(self, 0.025, 0.7, Vector3(0.3, 3.25, 5.6), pole, Vector3(0, 0, 90))
	Mk.box(self, Vector3(0.28, 0.08, 0.16), Vector3(0.62, 3.2, 5.6), pole)
	Mk.box(self, Vector3(0.24, 0.02, 0.12), Vector3(0.62, 3.155, 5.6), Mk.glow(Color("#ffd9a0"), 3.0))
	_light(Vector3(0.62, 2.9, 5.6), 5.0, 1.1, Color(1.0, 0.84, 0.6))
	_weather_fx(Vector3(1.9, 4.6, 7.0), Vector3(3.6, 0, 2.4), 4.6)


# --- 2층 ------------------------------------------------------------------------------

func _second_floor() -> void:
	var wall := Mk.mat(Color("#2f4a45"), 0.85)
	var low := Mk.mat(Color("#22352f"), 0.7)
	var o := O2
	Mk.box(self, Vector3(5.3, 2.8, 0.1), o + Vector3(0, 1.4, -2.45), wall)
	Mk.box(self, Vector3(0.1, 2.8, 4.9), o + Vector3(-2.65, 1.4, 0), wall)
	Mk.box(self, Vector3(0.1, 2.8, 4.9), o + Vector3(2.65, 1.4, 0), wall)
	Mk.box(self, Vector3(1.45, 2.8, 0.1), o + Vector3(-1.925, 1.4, 2.45), wall)
	Mk.box(self, Vector3(2.65, 2.8, 0.1), o + Vector3(1.325, 1.4, 2.45), wall)
	Mk.box(self, Vector3(1.2, 0.9, 0.1), o + Vector3(-0.6, 0.45, 2.45), wall)
	Mk.box(self, Vector3(1.2, 0.9, 0.1), o + Vector3(-0.6, 2.35, 2.45), wall)
	Mk.box(self, Vector3(5.2, 0.8, 0.02), o + Vector3(0, 0.4, -2.39), low)
	Mk.box(self, Vector3(0.02, 0.8, 4.8), o + Vector3(-2.59, 0.4, 0), low)
	Mk.box(self, Vector3(0.02, 0.8, 1.6), o + Vector3(2.59, 0.4, 1.6), low)
	Mk.box(self, Vector3(5.3, 0.06, 4.9), o + Vector3(0, 2.83, 0), Mk.mat(Color("#1b1e24"), 0.9))
	var fl := Mk.tex_mat(Mk.tiles(Color("#a77b4f"), Color("#9a7047"), Color("#6f4e31")), 0.6, Vector3(6, 6, 1))
	Mk.box(self, Vector3(4.4, 0.02, 4.8), o + Vector3(-0.4, -0.01, 0), fl)
	Mk.box(self, Vector3(0.8, 0.02, 3.0), o + Vector3(2.2, -0.01, 0.9), fl)
	for p in [Vector3(-0.6, 2.78, -0.7), Vector3(1.0, 2.78, 1.0)]:
		Mk.box(self, Vector3(1.24, 0.03, 0.14), o + p + Vector3(0, 0.02, 0), Mk.mat(Color("#cfd2d6"), 0.5))
		Mk.box(self, Vector3(1.2, 0.03, 0.06), o + p, Mk.glow(Color("#f4f7ff"), 2.4))
		_light(o + p + Vector3(0, -0.3, 0), 4.5, 0.6, Color(1.0, 0.97, 0.92))

	# stairs down to the corridor
	var concrete := Mk.mat(Color("#7c7a75"), 0.85)
	for i in 10:
		var top := -0.17 * (i + 1)
		var zf := -0.6 - 0.18 * i
		Mk.box(self, Vector3(0.8, 0.17, 0.18), o + Vector3(2.2, top - 0.085, zf - 0.09), concrete)
		Mk.box(self, Vector3(0.8, 0.012, 0.03), o + Vector3(2.2, top + 0.006, zf - 0.015), Mk.mat(Color("#d9b43a"), 0.6))
	Mk.box(self, Vector3(0.04, 2.0, 1.85), o + Vector3(1.78, -1.0, -1.5), wall)
	Mk.box(self, Vector3(0.1, 2.0, 1.85), o + Vector3(2.65, -1.0, -1.5), wall)
	Mk.box(self, Vector3(0.8, 2.0, 0.1), o + Vector3(2.2, -1.0, -2.45), wall)
	Mk.box(self, Vector3(0.8, 0.02, 0.4), o + Vector3(2.2, -1.72, -2.2), Mk.mat(Color("#0b0c0e"), 1.0))
	var rail := Mk.mat(Color("#3a3d44"), 0.4, 0.5)
	for z in [-0.63, -2.37]:
		Mk.cyl(self, 0.02, 1.0, o + Vector3(1.8, 0.5, z), rail)
	Mk.cyl(self, 0.018, 1.76, o + Vector3(1.8, 1.0, -1.5), rail, Vector3(90, 0, 0))
	Mk.box(self, Vector3(0.006, 0.18, 0.4), o + Vector3(2.597, 1.9, -1.5), Mk.mat(Color("#fbfaf6"), 0.8))
	_text(self, "1층 ↓", o + Vector3(2.592, 1.9, -1.5), 80, Color("#2b2723"), Mk.dot_b, 0.0006, -90.0)
	_block(Vector3(0.86, 2.0, 1.86), o + Vector3(2.22, 1.0, -1.5))
	_usable("f2_down", Vector3(0.8, 1.0, 1.8), o + Vector3(2.2, 0.35, -1.5))

	# this turn's board
	var wood := Mk.mat(Color("#8a5f3c"), 0.7)
	Mk.box(self, Vector3(0.96, 0.76, 0.04), o + Vector3(0.8, 1.62, -2.38), wood)
	Mk.box(self, Vector3(0.86, 0.66, 0.01), o + Vector3(0.8, 1.62, -2.355), Mk.mat(Color("#2b3f36"), 0.95))
	ltd_board_l = _text(self, "", o + Vector3(0.8, 1.64, -2.348), 120, Color("#f2efe6"), Mk.font_pen, 0.00062)
	ltd_board_l.line_spacing = -14
	_usable("ltdboard", Vector3(0.96, 0.76, 0.1), o + Vector3(0.8, 1.62, -2.33))

	# display of every limited plush
	Mk.box(self, Vector3(0.02, 1.9, 1.62), o + Vector3(-2.59, 1.2, 0.6), Mk.mat(Color("#d9cdb9"), 0.92))
	for y in [0.42, 0.86, 1.3, 1.74]:
		Mk.box(self, Vector3(0.26, 0.025, 1.56), o + Vector3(-2.46, y, 0.6), wood)
	for zz in [-0.21, 1.41]:
		Mk.box(self, Vector3(0.27, 1.9, 0.03), o + Vector3(-2.46, 1.2, zz), Mk.mat(Color("#6c4a2d"), 0.75))
	Mk.box(self, Vector3(0.012, 0.11, 0.46), o + Vector3(-2.575, 2.27, 0.6), Mk.mat(Color("#fbfaf6"), 0.95))
	_text(self, "한정 인형", o + Vector3(-2.567, 2.285, 0.6), 110, Color("#2b2723"), Mk.font_pen, 0.0006, 90.0)
	ltd_root = Node3D.new()
	add_child(ltd_root)
	_block(Vector3(0.4, 2.0, 1.7), o + Vector3(-2.45, 1.0, 0.6))
	_usable("ltdshelf", Vector3(0.3, 1.9, 1.6), o + Vector3(-2.4, 1.2, 0.6))

	# window with the street below
	var frame := Mk.mat(Color("#e9e4d8"), 0.6)
	Mk.box(self, Vector3(1.26, 0.06, 0.14), o + Vector3(-0.6, 0.9, 2.42), frame)
	Mk.box(self, Vector3(1.26, 0.05, 0.12), o + Vector3(-0.6, 1.9, 2.42), frame)
	for x in [-1.2, 0.0, -0.6]:
		Mk.box(self, Vector3(0.05 if x != -0.6 else 0.03, 1.0, 0.12), o + Vector3(x, 1.4, 2.42), frame)
	Mk.box(self, Vector3(1.2, 1.0, 0.01), o + Vector3(-0.6, 1.4, 2.46), Mk.glass(Color(0.75, 0.85, 0.95, 0.12)))
	_facade(o + Vector3(-0.6, -1.0, 8.6), 12.0, 10.0, 7, 9, 77)
	Mk.box(self, Vector3(12, 0.02, 6.0), o + Vector3(-0.6, -4.0, 5.5), Mk.mat(Color("#191b20"), 0.3))
	Mk.box(self, Vector3(24, 16, 0.1), o + Vector3(-0.6, 2.0, 11.0), Mk.glow(_sky_col(), 0.35 if not dawn else 0.8))
	Mk.box(self, Vector3(0.24, 0.02, 0.12), o + Vector3(0.6, -1.0, 4.8), Mk.glow(Color("#ffd9a0"), 3.0))
	_light(o + Vector3(0.6, -1.3, 4.8), 5.0, 1.0, Color(1.0, 0.84, 0.6))
	_weather_fx(o + Vector3(-0.6, 3.4, 5.0), Vector3(3.0, 0, 2.2), 7.5)

	# bench under the window, a plant in the corner
	var bw := Mk.mat(Color("#9b6b43"), 0.7)
	Mk.box(self, Vector3(1.1, 0.05, 0.36), o + Vector3(-0.6, 0.44, 2.12), bw)
	for bx in [-1.05, -0.15]:
		Mk.box(self, Vector3(0.05, 0.42, 0.32), o + Vector3(bx, 0.21, 2.12), Mk.mat(Color("#3a3d44"), 0.5))
	_block(Vector3(1.14, 1.0, 0.44), o + Vector3(-0.6, 0.5, 2.12))
	_plant(o + Vector3(-2.25, 0, 2.05))
	_block(Vector3(0.4, 1.0, 0.4), o + Vector3(-2.25, 0.5, 2.05))

	_block(Vector3(5.4, 3.0, 0.2), o + Vector3(0, 1.5, -2.5))
	_block(Vector3(5.4, 3.0, 0.2), o + Vector3(0, 1.5, 2.5))
	_block(Vector3(0.2, 3.0, 5.0), o + Vector3(-2.7, 1.5, 0))
	_block(Vector3(0.2, 3.0, 5.0), o + Vector3(2.7, 1.5, 0))


func _plant(p: Vector3) -> void:
	Mk.cyl(self, 0.14, 0.3, p + Vector3(0, 0.15, 0), Mk.mat(Color("#b5643c"), 0.8), Vector3.ZERO, 0.11)
	var leaf := Mk.fabric(Color("#4f8a4a"))
	for i in 7:
		var a := TAU * i / 7.0
		var lf := Mk.sph(self, 0.09, p + Vector3(sin(a) * 0.07, 0.42 + (i % 3) * 0.08, cos(a) * 0.07), leaf, Vector3(0.6, 1.4, 0.3), 10)
		lf.rotation_degrees = Vector3(sin(a) * 25, rad_to_deg(a), cos(a) * 25)


# --- 지하 창고 -------------------------------------------------------------------------

func _storage() -> void:
	var o := OB
	var wall := Mk.mat(Color("#6a6d6f"), 0.95)
	Mk.box(self, Vector3(6.1, 2.6, 0.1), o + Vector3(0, 1.3, -2.25), wall)
	Mk.box(self, Vector3(6.1, 2.6, 0.1), o + Vector3(0, 1.3, 2.25), wall)
	Mk.box(self, Vector3(0.1, 2.6, 4.6), o + Vector3(3.05, 1.3, 0), wall)
	Mk.box(self, Vector3(0.1, 2.6, 1.9), o + Vector3(-3.05, 1.3, -1.3), wall)
	Mk.box(self, Vector3(0.1, 2.6, 1.9), o + Vector3(-3.05, 1.3, 1.3), wall)
	Mk.box(self, Vector3(0.1, 0.58, 0.7), o + Vector3(-3.05, 2.31, 0), wall)
	var ceil := Mk.mat(Color("#3a3c3f"), 0.95)
	Mk.box(self, Vector3(5.2, 0.06, 4.5), o + Vector3(-0.4, 2.63, 0), ceil)
	Mk.box(self, Vector3(0.8, 0.06, 2.8), o + Vector3(2.6, 2.63, 0.8), ceil)
	var fl := Mk.tex_mat(Mk.tiles(Color("#5c5e60"), Color("#56585a"), Color("#3d3f41")), 0.8, Vector3(6, 4, 1))
	Mk.box(self, Vector3(6.0, 0.02, 4.5), o + Vector3(0, -0.01, 0), fl)

	# stairs up to the corridor
	var concrete := Mk.mat(Color("#7c7a75"), 0.85)
	for i in 10:
		var top := 0.2 * (i + 1)
		Mk.box(self, Vector3(0.8, top, 0.17), o + Vector3(2.6, top / 2.0, -0.5 - 0.17 * i - 0.085), concrete)
		Mk.box(self, Vector3(0.8, 0.012, 0.03), o + Vector3(2.6, top + 0.006, -0.5 - 0.17 * i - 0.015), Mk.mat(Color("#d9b43a"), 0.6))
	Mk.box(self, Vector3(0.1, 1.2, 1.7), o + Vector3(3.05, 3.2, -1.4), wall)
	Mk.box(self, Vector3(0.06, 1.2, 1.7), o + Vector3(2.18, 3.2, -1.4), wall)
	Mk.box(self, Vector3(0.9, 0.04, 1.8), o + Vector3(2.6, 3.8, -1.4), ceil)
	_light(o + Vector3(2.6, 3.3, -1.6), 2.2, 0.5, Color(1.0, 0.86, 0.65))
	var rail := Mk.mat(Color("#3a3d44"), 0.4, 0.5)
	Mk.cyl(self, 0.02, 1.0, o + Vector3(2.2, 0.5, -0.48), rail)
	Mk.cyl(self, 0.018, 2.0, o + Vector3(2.2, 1.55, -1.3), rail, Vector3(-60, 0, 0))
	Mk.box(self, Vector3(0.4, 0.16, 0.006), o + Vector3(2.6, 2.32, -0.44), Mk.mat(Color("#fbfaf6"), 0.8))
	_text(self, "1층 ↑", o + Vector3(2.6, 2.32, -0.435), 80, Color("#2b2723"), Mk.dot_b, 0.0006)
	_block(Vector3(0.86, 2.0, 1.8), o + Vector3(2.62, 1.0, -1.35))
	_usable("b1_up", Vector3(0.8, 2.0, 1.7), o + Vector3(2.6, 1.0, -1.35))

	# racks of boxes
	var steel := Mk.mat(Color("#8b9098"), 0.45, 0.5)
	var card := Mk.mat(Color("#b98c5a"), 0.9)
	var card2 := Mk.mat(Color("#a87b4c"), 0.9)
	var names := [["골목 친구들 예비", "바다 친구들 예비", "계란이 예비", "겨울 친구들"], ["골목 간식", "계란 302종 1", "계란 302종 2", "집게 부품"]]
	for k in 2:
		var cx: float = [-1.9, -0.1][k]
		for sx in [-0.78, 0.78]:
			for sz in [-0.2, 0.2]:
				Mk.box(self, Vector3(0.035, 2.0, 0.035), o + Vector3(cx + sx, 1.0, -2.0 + sz), steel)
		for j in 4:
			var y := 0.12 + j * 0.5
			Mk.box(self, Vector3(1.6, 0.025, 0.44), o + Vector3(cx, y, -2.0), steel)
			if j == 0:
				continue
			var bw := 0.5 if j % 2 == 0 else 0.62
			Mk.box(self, Vector3(bw, 0.34, 0.38), o + Vector3(cx - 0.4, y + 0.18, -2.0), card if j % 2 == 0 else card2)
			Mk.box(self, Vector3(0.46, 0.28, 0.36), o + Vector3(cx + 0.38, y + 0.15, -1.98), card2 if j % 2 == 0 else card)
			Mk.box(self, Vector3(0.32, 0.09, 0.002), o + Vector3(cx - 0.4, y + 0.2, -1.809), Mk.mat(Color("#fbfaf6"), 0.95))
			_text(self, str(names[k][j - 1]), o + Vector3(cx - 0.4, y + 0.2, -1.806), 56, Color("#2b2723"), Mk.font_pen, 0.0005)
		_block(Vector3(1.7, 2.0, 0.6), o + Vector3(cx, 1.0, -2.0))
	var coin_box := Mk.box(self, Vector3(0.3, 0.2, 0.25), o + Vector3(-1.5, 0.24, -1.98), Mk.mat(Color("#5d6b7a"), 0.5, 0.3))
	coin_box.name = "CoinBox"
	_text(self, "코인 통", o + Vector3(-1.5, 0.27, -1.854), 40, Color("#f2efe6"), Mk.dot_b, 0.0005)

	# the old machine under a sheet, a hand truck, loose boxes
	var sheet := Mk.fabric(Color("#cfcbc2"))
	Mk.box(self, Vector3(0.94, 1.9, 0.94), o + Vector3(1.4, 0.95, 1.66), sheet)
	Mk.box(self, Vector3(1.02, 0.5, 1.02), o + Vector3(1.4, 0.25, 1.66), sheet)
	Mk.sph(self, 0.5, o + Vector3(1.4, 1.9, 1.66), sheet, Vector3(0.95, 0.12, 0.95), 18)
	Mk.box(self, Vector3(0.3, 0.12, 0.003), o + Vector3(1.4, 1.25, 1.188), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 180, -3))
	var tg := _text(self, "1호기 · 고장\n버리지 말 것", o + Vector3(1.4, 1.25, 1.185), 52, Color("#2b2723"), Mk.font_pen, 0.0005, 180.0)
	tg.rotation_degrees.z = -3
	_block(Vector3(1.04, 2.0, 1.04), o + Vector3(1.4, 1.0, 1.66))
	var dk := Mk.mat(Color("#2c2f36"), 0.5, 0.4)
	for sx in [-0.18, 0.18]:
		Mk.cyl(self, 0.07, 0.05, o + Vector3(0.2 + sx, 0.07, 1.78), Mk.mat(Color("#1b1c1f"), 0.8), Vector3(0, 0, 90))
		Mk.cyl(self, 0.014, 1.1, o + Vector3(0.2 + sx, 0.6, 1.86), dk, Vector3(-12, 0, 0))
	Mk.box(self, Vector3(0.42, 0.02, 0.22), o + Vector3(0.2, 0.04, 1.62), dk)
	Mk.box(self, Vector3(0.4, 0.3, 0.34), o + Vector3(0.2, 0.2, 1.66), card)
	Mk.box(self, Vector3(0.34, 0.26, 0.3), o + Vector3(0.2, 0.48, 1.68), card2)
	_block(Vector3(0.6, 1.0, 0.6), o + Vector3(0.2, 0.5, 1.66))
	Mk.box(self, Vector3(0.5, 0.36, 0.42), o + Vector3(-2.5, 0.18, 1.8), card)
	Mk.box(self, Vector3(0.42, 0.3, 0.38), o + Vector3(-2.45, 0.51, 1.82), card2)
	_block(Vector3(0.6, 1.0, 0.55), o + Vector3(-2.5, 0.5, 1.8))

	# pipes, one bulb
	for pz in [-1.75, -1.55]:
		Mk.cyl(self, 0.045, 6.0, o + Vector3(0, 2.45, pz), Mk.mat(Color("#8b9098") if pz < -1.6 else Color("#9a3b36"), 0.5, 0.4), Vector3(0, 0, 90))
	Mk.cyl(self, 0.006, 0.36, o + Vector3(0, 2.43, 0), Mk.mat(Color("#1b1c1f"), 0.5))
	Mk.sph(self, 0.04, o + Vector3(0, 2.22, 0), Mk.glow(Color("#ffe2b0"), 3.0), Vector3(1, 1.2, 1), 12)
	_light(o + Vector3(0, 2.05, 0), 5.5, 0.75, Color(1.0, 0.88, 0.7))
	_light(o + Vector3(-2.4, 1.9, 0), 2.5, 0.25, Color(1.0, 0.85, 0.7))

	# the inner door: 개발자 방
	var pv := _door("dev", o + Vector3(-3.05, 0, 0.35), 0.7, 2.02, 90.0, 95.0, Mk.mat(Color("#8a5a3a"), 0.6))
	Mk.box(pv, Vector3(0.3, 0.14, 0.004), Vector3(0.35, 1.6, 0.025), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, -2))
	var dl := _text(pv, "개발자 방", Vector3(0.35, 1.6, 0.028), 96, Color("#2b2723"), Mk.font_pen, 0.0006)
	dl.rotation_degrees.z = -2
	Mk.sph(pv, 0.025, Vector3(0.62, 1.0, 0.04), Mk.mat(Color("#d8b25a"), 0.3, 0.7), Vector3.ONE, 12)
	Mk.sph(pv, 0.025, Vector3(0.62, 1.0, -0.04), Mk.mat(Color("#d8b25a"), 0.3, 0.7), Vector3.ONE, 12)
	_lock(pv, "dev", 0.62)
	_note(pv, "dev", Vector3(0.33, 1.34, 0.026), 0.0, 0.32)
	var blk := _block(Vector3(0.14, 2.1, 0.72), o + Vector3(-3.05, 1.05, 0))
	doors.dev.block = blk
	_usable("dev", Vector3(0.12, 2.0, 0.7), o + Vector3(-2.98, 1.0, 0))

	_block(Vector3(6.2, 3.0, 0.2), o + Vector3(0, 1.5, -2.3))
	_block(Vector3(6.2, 3.0, 0.2), o + Vector3(0, 1.5, 2.3))
	_block(Vector3(0.2, 3.0, 4.6), o + Vector3(3.1, 1.5, 0))
	_block(Vector3(0.2, 3.0, 1.9), o + Vector3(-3.1, 1.5, -1.3))
	_block(Vector3(0.2, 3.0, 1.9), o + Vector3(-3.1, 1.5, 1.3))


# --- 개발자 방 ---------------------------------------------------------------------------

func _dev_room() -> void:
	var o := OB
	var paper := Mk.mat(Color("#e9dcc6"), 0.95)
	Mk.box(self, Vector3(0.1, 2.5, 3.7), o + Vector3(-6.65, 1.25, 0), paper)
	Mk.box(self, Vector3(3.6, 2.5, 0.1), o + Vector3(-4.85, 1.25, -1.85), paper)
	Mk.box(self, Vector3(3.6, 2.5, 0.1), o + Vector3(-4.85, 1.25, 1.85), paper)
	for zs in [-1.075, 1.075]:
		Mk.box(self, Vector3(0.01, 2.5, 1.45), o + Vector3(-3.105, 1.25, zs), paper)
	Mk.box(self, Vector3(0.01, 0.48, 0.7), o + Vector3(-3.105, 2.26, 0), paper)
	var low := Mk.mat(Color("#7a5a3e"), 0.7)
	Mk.box(self, Vector3(0.02, 0.12, 3.6), o + Vector3(-6.59, 0.06, 0), low)
	Mk.box(self, Vector3(3.5, 0.12, 0.02), o + Vector3(-4.85, 0.06, -1.79), low)
	Mk.box(self, Vector3(3.5, 0.12, 0.02), o + Vector3(-4.85, 0.06, 1.79), low)
	Mk.box(self, Vector3(3.6, 0.02, 3.7), o + Vector3(-4.85, -0.01, 0), Mk.mat(Color("#9a6b45"), 0.65))
	for i in 9:
		Mk.box(self, Vector3(3.6, 0.002, 0.006), o + Vector3(-4.85, 0.001, -1.8 + i * 0.4 + 0.2), Mk.mat(Color("#7d5535"), 0.7))
	Mk.box(self, Vector3(3.6, 0.06, 3.7), o + Vector3(-4.85, 2.53, 0), Mk.mat(Color("#d8cdb8"), 0.9))
	var rug := Mk.cyl(self, 0.9, 0.01, o + Vector3(-4.7, 0.005, 0.1), Mk.fabric(Color("#6d8fa8")))
	rug.scale = Vector3(1, 1, 0.8)

	# desk, computer, lamp, mug, the note
	var desk := Mk.mat(Color("#b08356"), 0.6)
	Mk.box(self, Vector3(0.62, 0.04, 1.5), o + Vector3(-6.28, 0.74, 0), desk)
	for lx in [-6.53, -6.03]:
		for lz in [-0.7, 0.7]:
			Mk.box(self, Vector3(0.04, 0.72, 0.04), o + Vector3(lx, 0.36, lz), desk)
	Mk.box(self, Vector3(0.5, 0.6, 0.4), o + Vector3(-6.3, 0.36, 0.48), desk)
	var black := Mk.mat(Color("#1a1b1e"), 0.4)
	Mk.cyl(self, 0.012, 0.16, o + Vector3(-6.48, 0.84, -0.05), black)
	Mk.box(self, Vector3(0.14, 0.012, 0.2), o + Vector3(-6.48, 0.766, -0.05), black)
	Mk.box(self, Vector3(0.03, 0.4, 0.64), o + Vector3(-6.48, 1.08, -0.05), black)
	Mk.box(self, Vector3(0.004, 0.35, 0.59), o + Vector3(-6.463, 1.08, -0.05), Mk.glow(Color("#0f1d28"), 0.6))
	var scr := _text(self, "골목 뽑기방 1.3.0\n\n> 2층 한정 기계 점검\n> 계란 302종 확인\n> 다음 인형 그리는 중_", o + Vector3(-6.459, 1.08, -0.05), 30, Color("#9fe07c"), Mk.dot, 0.00045, 90.0, false)
	scr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Mk.box(self, Vector3(0.16, 0.015, 0.42), o + Vector3(-6.15, 0.768, -0.05), Mk.mat(Color("#e9e6df"), 0.6))
	Mk.sph(self, 0.03, o + Vector3(-6.13, 0.775, 0.3), Mk.mat(Color("#e9e6df"), 0.5), Vector3(0.7, 0.45, 1), 12)
	Mk.cyl(self, 0.04, 0.09, o + Vector3(-6.3, 0.805, -0.58), Mk.mat(Color("#f4f1ea"), 0.4))
	Mk.cyl(self, 0.036, 0.005, o + Vector3(-6.3, 0.848, -0.58), Mk.mat(Color("#4a2c1a"), 0.2))
	Mk.box(self, Vector3(0.12, 0.003, 0.16), o + Vector3(-6.05, 0.763, 0.45), Mk.mat(Color("#fbf3c8"), 0.95), Vector3(0, 12, 0))
	var nl := _text(self, "읽어 주세요", o + Vector3(-6.05, 0.766, 0.45), 56, Color("#2b2723"), Mk.font_pen, 0.0005)
	nl.rotation_degrees = Vector3(-90, 102, 0)
	Mk.cyl(self, 0.06, 0.02, o + Vector3(-6.42, 0.77, -0.6), black)
	Mk.cap(self, 0.01, 0.34, o + Vector3(-6.4, 0.95, -0.6), black, Vector3(0, 0, -15))
	var shade := Mk.cone(self, 0.06, 0.09, o + Vector3(-6.32, 1.12, -0.58), Mk.mat(Color("#c8323d"), 0.5))
	Mk.aim_y(shade, Vector3(0.5, 1, 0.1))
	_light(o + Vector3(-6.25, 1.05, -0.52), 1.8, 0.55, Color(1.0, 0.82, 0.55))
	var seat := Mk.fabric(Color("#3d4a5c"))
	Mk.box(self, Vector3(0.45, 0.07, 0.45), o + Vector3(-5.72, 0.46, -0.05), seat)
	Mk.box(self, Vector3(0.07, 0.5, 0.45), o + Vector3(-5.48, 0.75, -0.05), seat)
	Mk.cyl(self, 0.025, 0.4, o + Vector3(-5.72, 0.22, -0.05), black)
	Mk.cyl(self, 0.22, 0.03, o + Vector3(-5.72, 0.03, -0.05), black)
	_block(Vector3(0.72, 1.0, 1.56), o + Vector3(-6.28, 0.5, 0))
	_block(Vector3(0.52, 1.0, 0.52), o + Vector3(-5.68, 0.5, -0.05))
	_usable("monitor", Vector3(0.1, 0.42, 0.64), o + Vector3(-6.44, 1.08, -0.05))
	_usable("note", Vector3(0.3, 0.3, 0.3), o + Vector3(-6.05, 0.8, 0.45))

	# poster above the desk
	Mk.box(self, Vector3(0.006, 0.56, 0.74), o + Vector3(-6.597, 1.82, -0.05), Mk.mat(Color("#fbfaf6"), 0.95))
	_text(self, "YOOL", o + Vector3(-6.592, 1.9, -0.05), 220, Color("#c8323d"), Mk.font_pen, 0.0008, 90.0)
	_text(self, "골목 뽑기방 만드는 방", o + Vector3(-6.592, 1.66, -0.05), 56, Color("#2b2723"), Mk.font_pen, 0.0006, 90.0)

	# corkboard of notes
	Mk.box(self, Vector3(1.26, 0.76, 0.03), o + Vector3(-4.9, 1.55, -1.79), Mk.mat(Color("#6c4a2d"), 0.7))
	Mk.box(self, Vector3(1.18, 0.68, 0.01), o + Vector3(-4.9, 1.55, -1.772), Mk.mat(Color("#c49a66"), 0.95))
	var memo := ["곰 귀 더 동그랗게", "고래는 더 크게", "집게 흔들림 줄이기", "2층 열쇠 어디 뒀지?", "다음 한정: 골목 간식", "계란 302종 다 넣기!"]
	for i in memo.size():
		var px := -5.3 + (i % 3) * 0.4
		var py := 1.7 - int(i / 3.0) * 0.3
		var tilt: float = [-3.0, 2.0, -1.0, 3.0, -2.0, 1.5][i]
		Mk.box(self, Vector3(0.32, 0.2, 0.003), o + Vector3(px, py, -1.765), Mk.mat(Color("#fbfaf6") if i % 2 == 0 else Color("#fbf3c8"), 0.95), Vector3(0, 0, tilt))
		var ml := _text(self, str(memo[i]), o + Vector3(px, py, -1.762), 48, Color("#2b2723"), Mk.font_pen, 0.0005)
		ml.rotation_degrees.z = tilt
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.width = 560
		Mk.sph(self, 0.01, o + Vector3(px, py + 0.085, -1.758), Mk.mat(Color("#c8323d"), 0.4), Vector3(1, 1, 0.6), 8)

	# shelf of first prototypes, and the maker cushion on a beanbag
	var wood := Mk.mat(Color("#9b6b43"), 0.7)
	for y in [1.05, 1.5]:
		Mk.box(self, Vector3(1.7, 0.025, 0.22), o + Vector3(-4.9, y, 1.68), wood)
	var protos: Array = Plush.in_set("land") + Plush.in_set("sea")
	for i in protos.size():
		var tp: Dictionary = protos[i]
		var row := int(i / 8.0)
		var col := i % 8
		var v := Plush.visual(tp)
		add_child(v)
		v.scale = Vector3.ONE * 0.75
		v.position = o + Vector3(-5.6 + col * 0.2, [1.05, 1.5][row] + 0.0125 - Plush.bottom(tp) * 0.75, 1.68)
		v.rotation_degrees.y = 180.0
	Mk.box(self, Vector3(0.5, 0.1, 0.003), o + Vector3(-4.9, 1.8, 1.795), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, 1.5))
	var pl := _text(self, "처음 만든 인형들", o + Vector3(-4.9, 1.8, 1.792), 110, Color("#2b2723"), Mk.font_pen, 0.0006, 180.0)
	pl.rotation_degrees.z = 1.5
	Mk.sph(self, 0.4, o + Vector3(-3.72, 0.2, 1.2), Mk.fabric(Color("#c8323d")), Vector3(1, 0.55, 1), 22)
	var cushion := Node3D.new()
	cushion.position = o + Vector3(-3.74, 0.5, 1.18)
	cushion.rotation_degrees = Vector3(-18, -136, 0)
	add_child(cushion)
	Mk.sph(cushion, 0.11, Vector3.ZERO, Mk.fabric(Color("#f5f1e8")), Vector3(1.0, 0.44, 0.4), 28)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			Mk.sph(cushion, 0.012, Vector3(sx * 0.098, sy * 0.034, 0), Mk.fabric(Color("#e9e2d4")), Vector3(1, 1, 0.8), 10)
	var cl := Mk.label(cushion, "YOOL 제작", Vector3(0, 0.002, 0.0452), 64, Color("#c8323d"), Mk.dot_b, 0.0005)
	cl.shaded = true
	_block(Vector3(0.82, 1.0, 0.82), o + Vector3(-3.72, 0.5, 1.2))
	_plant(o + Vector3(-6.3, 0, 1.5))
	_block(Vector3(0.36, 1.0, 0.36), o + Vector3(-6.3, 0.5, 1.5))

	Mk.cyl(self, 0.2, 0.05, o + Vector3(-4.8, 2.48, 0), Mk.mat(Color("#f4f1ea"), 0.5))
	Mk.sph(self, 0.17, o + Vector3(-4.8, 2.45, 0), Mk.glow(Color("#fff1d6"), 1.4), Vector3(1, 0.3, 1), 16)
	_light(o + Vector3(-4.8, 2.15, 0), 4.6, 0.75, Color(1.0, 0.9, 0.75))

	_block(Vector3(0.2, 3.0, 3.8), o + Vector3(-6.7, 1.5, 0))
	_block(Vector3(3.7, 3.0, 0.2), o + Vector3(-4.85, 1.5, -1.9))
	_block(Vector3(3.7, 3.0, 0.2), o + Vector3(-4.85, 1.5, 1.9))


# --- state --------------------------------------------------------------------------

func in_dev_room(p: Vector3) -> bool:
	return p.x < OB.x - 3.2 and p.x > OB.x - 7.0


func area_of(p: Vector3) -> String:
	if p.x > 20.0:
		return "f2"
	if p.x < -20.0:
		return "dev" if in_dev_room(p) else "b1"
	if p.z < -1.17:
		return "corridor"
	return "shop"


func refresh() -> void:
	for g in Save.GATES:
		var open := Save.gate_open(g)
		if leds.has(g):
			(leds[g] as MeshInstance3D).material_override = Mk.glow(Color("#4ade6a"), 3.0) if open else Mk.glow(Color("#ff4a3d"), 3.0)
		if notes.has(g):
			var l: Label3D = notes[g][0]
			l.text = ("들어와도 좋아요" if g != "down" else "") if open else (GATE_TEXT[g] % int(Save.GATES[g]))
			if notes[g][1] != null:
				(notes[g][1] as Node3D).visible = not open
				l.visible = not open
	chain.visible = not Save.gate_open("down")
	_refresh_limited()
	_refresh_room()
	_refresh_keys()
	_refresh_card()
	apply_style()


# --- 내 방 (behind the corridor's right wall) ------------------------------------------------

func _my_room() -> void:
	wall_mat = StandardMaterial3D.new()
	wall_mat.roughness = 0.95
	rug_mat = StandardMaterial3D.new()
	rug_mat.roughness = 1.0
	rug_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.emission_enabled = true
	lamp_mat.emission_energy_multiplier = 1.6
	Mk.box(self, Vector3(3.0, 2.6, 0.1), Vector3(1.55, 1.3, -4.05), wall_mat)
	Mk.box(self, Vector3(0.1, 2.6, 2.9), Vector3(3.05, 1.3, -2.62), wall_mat)
	Mk.box(self, Vector3(2.9, 2.6, 0.01), Vector3(1.55, 1.3, -1.185), wall_mat)
	Mk.box(self, Vector3(0.01, 2.6, 2.13), Vector3(0.105, 1.3, -2.935), wall_mat)
	Mk.box(self, Vector3(0.01, 0.6, 0.6), Vector3(0.105, 2.3, -1.57), wall_mat)
	var base := Mk.mat(Color("#f4f1ea"), 0.7)
	Mk.box(self, Vector3(2.9, 0.1, 0.02), Vector3(1.55, 0.05, -3.995), base)
	Mk.box(self, Vector3(0.02, 0.1, 2.75), Vector3(2.995, 0.05, -2.62), base)
	Mk.box(self, Vector3(2.95, 0.05, 2.85), Vector3(1.55, 2.625, -2.62), Mk.mat(Color("#efe9df"), 0.9))
	Mk.box(self, Vector3(2.95, 0.02, 2.85), Vector3(1.55, -0.01, -2.62), Mk.mat(Color("#a87a50"), 0.65))
	for i in 7:
		Mk.box(self, Vector3(2.95, 0.002, 0.006), Vector3(1.55, 0.001, -1.3 - i * 0.4), Mk.mat(Color("#8a6040"), 0.7))
	var rug := Mk.cyl(self, 0.78, 0.01, Vector3(1.15, 0.006, -2.55), rug_mat, Vector3.ZERO, -1.0, 40)
	rug.scale = Vector3(1, 1, 0.72)
	# bed
	var wood := Mk.mat(Color("#9b6b43"), 0.7)
	Mk.box(self, Vector3(0.96, 0.3, 1.96), Vector3(2.5, 0.15, -2.98), wood)
	Mk.box(self, Vector3(0.96, 0.72, 0.06), Vector3(2.5, 0.56, -3.97), wood)
	Mk.box(self, Vector3(0.9, 0.14, 1.88), Vector3(2.5, 0.37, -2.98), Mk.fabric(Color("#f7f6f1")))
	Mk.box(self, Vector3(0.93, 0.07, 1.2), Vector3(2.5, 0.465, -2.62), Mk.fabric(Color("#8fb3d9")))
	Mk.sph(self, 0.3, Vector3(2.5, 0.5, -3.74), Mk.fabric(Color("#fbfaf6")), Vector3(1.0, 0.2, 0.42), 18)
	_block(Vector3(1.0, 1.0, 2.0), Vector3(2.5, 0.5, -2.98))
	# nightstand and lamp
	Mk.box(self, Vector3(0.32, 0.46, 0.32), Vector3(1.86, 0.23, -3.8), wood)
	Mk.cyl(self, 0.05, 0.02, Vector3(1.86, 0.47, -3.8), Mk.mat(Color("#3a3d44"), 0.5))
	Mk.cyl(self, 0.008, 0.18, Vector3(1.86, 0.57, -3.8), Mk.mat(Color("#3a3d44"), 0.5))
	Mk.cyl(self, 0.09, 0.1, Vector3(1.86, 0.69, -3.8), lamp_mat, Vector3.ZERO, 0.06)
	_block(Vector3(0.34, 1.0, 0.34), Vector3(1.86, 0.5, -3.8))
	# wall shelf
	for y in [0.95, 1.38, 1.81]:
		Mk.box(self, Vector3(1.45, 0.025, 0.24), Vector3(1.05, y, -3.88), wood)
	for sx in [0.32, 1.78]:
		Mk.box(self, Vector3(0.03, 0.95, 0.24), Vector3(sx, 1.38, -3.88), Mk.mat(Color("#6c4a2d"), 0.75))
	Mk.box(self, Vector3(0.5, 0.11, 0.01), Vector3(1.05, 2.12, -3.995), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, -1.5))
	var t := _text(self, "내 방", Vector3(1.05, 2.13, -3.988), 120, Color("#2b2723"), Mk.font_pen, 0.0006)
	t.rotation_degrees.z = -1.5
	_block(Vector3(1.5, 2.2, 0.3), Vector3(1.05, 1.1, -3.88))
	# where plushes can go: shelf 3 × 4, three big ones on the floor, three on the bed
	for y in [0.95, 1.38, 1.81]:
		for i in 4:
			room_slots.append([Vector3(0.525 + i * 0.35, y + 0.0125, -3.86), 1.0])
	for i in 3:
		room_slots.append([Vector3(0.5 + i * 0.5, 0.0, -3.42), 1.9])
	for i in 3:
		room_slots.append([Vector3(2.24 + i * 0.26, 0.44, -3.42 - absf(i - 1) * 0.04), 1.3])
	room_root = Node3D.new()
	add_child(room_root)
	room_marks = Node3D.new()
	room_marks.visible = false
	add_child(room_marks)
	for sl in room_slots:
		var mk := Mk.label(room_marks, "+", (sl[0] as Vector3) + Vector3(0, 0.05, 0.02), 90, Color(1, 1, 1, 0.55), Mk.dot_b, 0.0007)
		mk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# light and the star lamp
	room_light = _light(Vector3(1.55, 2.25, -2.6), 3.4, 0.6)
	Mk.cyl(self, 0.18, 0.04, Vector3(1.55, 2.58, -2.6), lamp_mat)
	stars = Node3D.new()
	add_child(stars)
	var srng := RandomNumberGenerator.new()
	srng.seed = 9
	for i in 26:
		Mk.sph(stars, 0.012, Vector3(srng.randf_range(0.3, 2.8), 2.595, srng.randf_range(-3.9, -1.4)), Mk.glow(Color("#dfe8ff"), 3.0), Vector3(1, 0.4, 1), 6)
	# door from the corridor
	var pv := _door("room", Vector3(0.05, 0, -1.27), 0.6, 2.0, 90.0, -90.0, Mk.mat(Color("#c49a66"), 0.6))
	Mk.box(pv, Vector3(0.26, 0.13, 0.004), Vector3(0.3, 1.58, -0.025), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, 2))
	var dl := _text(pv, "내 방", Vector3(0.3, 1.585, -0.028), 96, Color("#2b2723"), Mk.font_pen, 0.0006, 180.0)
	dl.rotation_degrees.z = 2
	for sd in [1.0, -1.0]:
		Mk.sph(pv, 0.024, Vector3(0.52, 1.0, sd * 0.04), Mk.mat(Color("#d8b25a"), 0.3, 0.7), Vector3.ONE, 12)
	doors.room.block = _block(Vector3(0.12, 2.1, 0.6), Vector3(0.05, 1.05, -1.57))
	_usable("room_door", Vector3(0.12, 2.0, 0.6), Vector3(-0.02, 1.0, -1.57))
	usables["room"] = usables["room_door"]
	_usable("myroom", Vector3(1.45, 1.4, 0.12), Vector3(1.05, 1.2, -3.72))
	_usable("myroom_bed", Vector3(0.95, 0.5, 1.9), Vector3(2.5, 0.5, -2.98))
	_block(Vector3(3.1, 3.0, 0.2), Vector3(1.55, 1.5, -4.12))
	_block(Vector3(0.2, 3.0, 3.0), Vector3(3.12, 1.5, -2.62))


func _refresh_room() -> void:
	for c in room_root.get_children():
		room_root.remove_child(c)
		c.queue_free()
	room_items.clear()
	for i in room_slots.size():
		var sl: Array = room_slots[i]
		var p: Vector3 = sl[0]
		var sc: float = sl[1]
		var id: String = str(Save.data.room.get(str(i), ""))
		var tp: Dictionary = Plush.by_id(id) if id != "" else {}
		if id != "":
			var v := Plush.visual(tp)
			room_root.add_child(v)
			v.scale = Vector3.ONE * sc
			v.position = p + Vector3(0, -Plush.bottom(tp) * sc + 0.001, 0)
			v.rotation_degrees.y = [-10.0, 0.0, 10.0][i % 3]
			if id == "egg" or Plush.set_of(tp) == "keys":
				v.rotation_degrees.x = 60.0 if id == "egg" else 0.0
		room_items.append([tp, p + Vector3(0, 0.065 * sc, 0)])


func apply_style() -> void:
	wall_mat.albedo_color = Save.style_color("wall")
	var rug := str(Save.data.style.rug)
	rug_mat.albedo_texture = Mk.tiles(Color("#c8323d"), Color("#f4e6dc"), Color("#c8323d"), 64) if rug == "rug_check" else null
	rug_mat.uv1_scale = Vector3(6, 6, 1)
	rug_mat.albedo_color = Color.WHITE if rug == "rug_check" else Save.style_color("rug")
	var lc := Save.style_color("lamp")
	lamp_mat.albedo_color = lc
	lamp_mat.emission = lc
	room_light.light_color = lc
	stars.visible = str(Save.data.style.lamp) == "lamp_star"


# --- 열쇠고리 걸이 (front wall, above the bench) and the 도장 카드 (left wall) ----------------

func _keys_board() -> void:
	var c := Vector3(-1.15, 1.45, 4.43)
	Mk.box(self, Vector3(1.04, 0.6, 0.03), c, Mk.mat(Color("#6c4a2d"), 0.75))
	Mk.box(self, Vector3(0.98, 0.54, 0.01), c + Vector3(0, 0, -0.02), Mk.tex_mat(Mk.dots(Color("#d9c39a"), Color("#a88d63"), 128), 0.9, Vector3(4, 2, 1)))
	Mk.box(self, Vector3(0.34, 0.1, 0.004), c + Vector3(0, 0.36, -0.017), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, 1.5))
	var t := _text(self, "열쇠고리", c + Vector3(0, 0.365, -0.02), 100, Color("#2b2723"), Mk.font_pen, 0.0006, 180.0)
	t.rotation_degrees.z = 1.5
	keys_root = Node3D.new()
	add_child(keys_root)
	_usable("keys", Vector3(1.04, 0.6, 0.1), c + Vector3(0, 0, -0.06))


func _refresh_keys() -> void:
	for ch in keys_root.get_children():
		keys_root.remove_child(ch)
		ch.queue_free()
	keys_items.clear()
	var list := Plush.in_set("keys")
	var hook := Mk.mat(Color("#8d9096"), 0.3, 0.8)
	for i in list.size():
		var tp: Dictionary = list[i]
		var hp := Vector3(-1.55 + (i % 6) * 0.16, 1.66 - int(i / 6.0) * 0.27, 4.4)
		Mk.cyl(keys_root, 0.004, 0.04, hp + Vector3(0, 0, -0.02), hook, Vector3(90, 0, 0), -1.0, 6)
		var v := Plush.visual(tp)
		keys_root.add_child(v)
		v.rotation_degrees.y = 180.0
		v.position = hp + Vector3(0, -0.13, -0.045)
		if int(Save.data.owned.get(tp.id, 0)) <= 0:
			Plush.silhouette(v)
		keys_items.append([tp, hp + Vector3(0, -0.08, -0.045)])


func _stamp_card() -> void:
	var c := Vector3(-2.692, 1.45, 0.95)
	Mk.box(self, Vector3(0.004, 0.25, 0.36), c, Mk.mat(Color("#fbf3c8"), 0.95), Vector3(2, 0, 0))
	var t := _text(self, "도장 카드", c + Vector3(0.004, 0.085, 0), 80, Color("#c8323d"), Mk.font_pen, 0.0006, 90.0)
	t.rotation_degrees.x = 2
	Mk.sph(self, 0.01, c + Vector3(0.006, 0.12, 0), Mk.mat(Color("#c8323d"), 0.4), Vector3(0.6, 1, 1), 8)
	card_root = Node3D.new()
	add_child(card_root)
	_usable("card", Vector3(0.06, 0.3, 0.42), c + Vector3(0.03, 0, 0))


func _refresh_card() -> void:
	for ch in card_root.get_children():
		card_root.remove_child(ch)
		ch.queue_free()
	var cd := Save.card()
	var box := Mk.mat(Color("#c9bfa2"), 0.9)
	var ink := Mk.mat(Color("#d8453f"), 0.6)
	for i in 10:
		var p := Vector3(-2.688, 1.43 - int(i / 5.0) * 0.07, 0.95 - 0.12 + (i % 5) * 0.06)
		Mk.box(card_root, Vector3(0.002, 0.05, 0.05), p, box)
		if Save.goal_done(cd.goals[i]):
			Mk.sph(card_root, 0.02, p + Vector3(0.002, 0, 0), ink, Vector3(0.15, 1, 1), 12)


func _refresh_limited() -> void:
	for c in ltd_root.get_children():
		ltd_root.remove_child(c)
		c.queue_free()
	ltd_items.clear()
	var o := O2
	var rows := [["winter", 0.42], ["snack", 0.86], ["spring", 1.3], ["summer", 1.74]]
	for rw in rows:
		var s: String = rw[0]
		var y: float = rw[1]
		var list := Plush.in_set(s)
		for i in list.size():
			var tp: Dictionary = list[i]
			var p := o + Vector3(-2.47, y + 0.0125, 0.6 + (-0.54 + i * 0.36))
			var v := Plush.visual(tp)
			ltd_root.add_child(v)
			v.position = p + Vector3(0, -Plush.bottom(tp) + 0.001, 0)
			v.rotation_degrees.y = 90.0 + (-8.0 + i * 5.0)
			var n := int(Save.data.owned.get(tp.id, 0))
			if n <= 0:
				Plush.silhouette(v)
			var card := Mk.box(ltd_root, Vector3(0.003, 0.05, 0.24), p + Vector3(0.137, -0.06, 0), Mk.mat(Color("#fbfaf6"), 0.95))
			card.rotation_degrees.x = (i - 1.5) * 0.6
			var l := _text(ltd_root, (tp.name if n > 0 else "???") + "\n" + (("%d개" % n) if n > 0 else ("드문 인형" if Plush.rare(tp) else "아직 없어요")), p + Vector3(0.1395, -0.06, 0), 34, Color("#2b2723"), Mk.font_b, 0.0005, 90.0)
			l.line_spacing = -2
			ltd_items.append([tp, p + Vector3(0, 0.06, 0)])
		var tagp := o + Vector3(-2.575, y + 0.33, 0.6 - 0.62)
		Mk.box(ltd_root, Vector3(0.002, 0.05, 0.22), tagp, Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, 0))
		_text(ltd_root, Plush.SETS[s], tagp + Vector3(0.003, 0.002, 0), 64, Color("#2b2723"), Mk.font_pen, 0.0005, 90.0)
		if s == limited[0]:
			_text(ltd_root, "지금 기계에 있어요", tagp + Vector3(0.004, -0.045, 0.0), 36, Color("#c8323d"), Mk.dot_b, 0.0005, 90.0)
		if Save.data.done.has(s):
			_text(ltd_root, "다 모았어요", tagp + Vector3(0.004, -0.04, 0.0), 40, Color("#c8323d"), Mk.dot_b, 0.0005, 90.0)
	var until := Save.date_of(int(limited[2]))
	var parts := until.split(".")
	ltd_board_l.text = "이번 한정 기계\n%s\n%d월 %d일까지\n\n다음은 %s" % [Plush.SETS[limited[0]], int(parts[1]), int(parts[2]), Plush.SETS[limited[1]]]
