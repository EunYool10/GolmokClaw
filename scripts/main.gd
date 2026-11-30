extends Node3D
## The arcade: intro, title, first-person walking, and standing at a claw machine.

const VERSION := "1.2.0"
const VERSION_URL := "https://eunyool10.github.io/GolmokClaw/version.json"
const PAGE_URL := "https://eunyool10.github.io/GolmokClaw/"
const EYE := 1.56
const WALK_SPEED := 1.5
const START_POS := Vector3(0.35, 0.0, 3.0)
const SENS := [0.0013, 0.0021, 0.0032]
const TOUCH_SENS := [0.0035, 0.0055, 0.008]
## Camera spots relative to the machine in use (side comes from the machine's theme).
const MVIEWS := {
	"front": [Vector3(0.0, 1.66, 1.62), Vector3(0.0, 1.12, 0.06)],
	"prize": [Vector3(-0.27, 0.76, 1.12), Vector3(-0.31, 0.50, 0.44)],
}
const VIEWS := {
	"shelf": [Vector3(1.74, 1.46, 0.74), Vector3(1.76, 1.44, -0.95)],
	"poster": [Vector3(0.76, 1.52, -0.42), Vector3(0.76, 1.5, -1.07)],
	"eggbook": [Vector3(1.6, 1.5, 2.75), Vector3(2.98, 1.48, 2.75)],
}
## Where each machine stands: position and turn (3번 기계 stands on the right wall, facing the room).
const MPOS := {1: [Vector3(0, 0, 0), 0.0], 2: [Vector3(-1.15, 0, -0.05), 0.0], 3: [Vector3(2.47, 0, 1.05), -90.0], 4: [Vector3(-2.22, 0, 2.75), 90.0]}
const PROMPTS := {
	"machine": [["E"], "뽑기 하기"],
	"shelf": [["E"], "선반 가까이 보기"],
	"poster": [["E"], "안내문 읽기"],
	"changer": [["E"], "동전 교환기 보기"],
	"exit": [["E"], "문 열어 보기"],
	"eggbook": [["E"], "에그 도감 보기"],
}

var machines: Array = []
var machine: Machine
var shelf: Shelf
var eggbook: EggBook
var hud: Hud
var cam: Camera3D
var env: Environment
var player: CharacterBody3D
var mode := "intro"
var view := "front"
var play_view := "front"
var inspect := "shelf"
var yaw := 0.0
var pitch := -0.06
var bob := 0.0
var cam_from := Transform3D.IDENTITY
var cam_k := 1.0
var cam_dur := 0.8
var fov_to := 70.0
var focus := ""
var joy_drag := false
var joy_o := Vector2.ZERO
var joy_v := Vector2.ZERO
var pad_mode := false
var touch_mode := false
var prize_t := 0.0
var prize_shown := false
var intro_skip := false
var intro_done := false
var intro_tweens: Array = []
var intro_coin: Node3D
var testing := false
var test_args: Dictionary = {}
var changer_lcd: Label3D
var update_page := PAGE_URL
var _time := 0.0
var _lcd_t := 0.0


func _ready() -> void:
	_inputs()
	Mk.load_fonts()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			test_args.dir = a.substr(11)
		elif a.begins_with("--"):
			var kv := a.substr(2).split("=")
			test_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	testing = test_args.has("dir") and OS.is_debug_build()
	touch_mode = Save.mobile()
	if touch_mode:
		Engine.physics_ticks_per_second = 60
		Engine.max_physics_steps_per_frame = 6
	_build_room()
	for th in [Machine.THEME_MAIN, Machine.THEME_EGG, Machine.THEME_EGGS, Machine.THEME_SEA]:
		var m := Machine.new()
		m.name = "Machine%d" % int(th.no)
		m.position = MPOS[int(th.no)][0]
		m.rotation_degrees.y = MPOS[int(th.no)][1]
		add_child(m)
		m.setup(th, false, int(th.no) == 1)
		m.won.connect(_on_won.bind(m))
		m.landed.connect(_on_landed)
		m.play_done.connect(_on_done.bind(m))
		m.set_lamps(Save.miss(m.pset()))
		machines.append(m)
	machine = machines[0]
	shelf = Shelf.new()
	shelf.position = Vector3(1.78, 0, -1.04)
	add_child(shelf)
	shelf.build()
	shelf.refresh()
	eggbook = EggBook.new()
	eggbook.position = Vector3(2.97, 0, 2.75)
	eggbook.rotation_degrees.y = -90.0
	add_child(eggbook)
	eggbook.build()
	eggbook.refresh()
	_build_player()
	_build_blockers()
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.03
	cam.far = 30.0
	add_child(cam)
	cam.current = true
	hud = Hud.new()
	add_child(hud)
	hud.act.connect(_on_act)
	if hud.touch != null:
		hud.touch.pressed.connect(_touch_btn)
		hud.touch.look.connect(_touch_look)
		hud.touch.tap.connect(_touch_tap)
	Save.changed.connect(shelf.refresh)
	Save.changed.connect(eggbook.refresh)
	_apply_settings()
	_apply_window()
	if testing:
		var at: Node = load("res://scripts/autotest.gd").new()
		add_child(at)
		at.call("run", self, test_args)
	else:
		_intro()


func _inputs() -> void:
	var keys := {
		"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "fwd": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN],
		"m_left": [KEY_LEFT, KEY_A], "m_right": [KEY_RIGHT, KEY_D], "m_fwd": [KEY_UP, KEY_W], "m_back": [KEY_DOWN, KEY_S],
		"drop": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER], "coin": [KEY_E], "use": [KEY_E], "view": [KEY_C, KEY_V],
		"take": [KEY_F], "leave": [KEY_Q, KEY_BACKSPACE], "menu": [KEY_ESCAPE], "full": [KEY_F11], "photo": [KEY_P],
		"look_left": [], "look_right": [], "look_up": [], "look_down": [],
	}
	var pads := {
		"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "fwd": JOY_BUTTON_DPAD_UP, "back": JOY_BUTTON_DPAD_DOWN,
		"m_left": JOY_BUTTON_DPAD_LEFT, "m_right": JOY_BUTTON_DPAD_RIGHT, "m_fwd": JOY_BUTTON_DPAD_UP, "m_back": JOY_BUTTON_DPAD_DOWN,
		"drop": JOY_BUTTON_A, "coin": JOY_BUTTON_X, "use": JOY_BUTTON_A, "view": JOY_BUTTON_Y,
		"take": JOY_BUTTON_A, "leave": JOY_BUTTON_B, "menu": JOY_BUTTON_START, "photo": JOY_BUTTON_BACK,
	}
	var axes := {
		"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "fwd": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0],
		"m_left": [JOY_AXIS_LEFT_X, -1.0], "m_right": [JOY_AXIS_LEFT_X, 1.0], "m_fwd": [JOY_AXIS_LEFT_Y, -1.0], "m_back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0], "look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	}
	for k in keys:
		if not InputMap.has_action(k):
			InputMap.add_action(k, 0.25)
		for code in keys[k]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			InputMap.action_add_event(k, e)
		if pads.has(k):
			var jb := InputEventJoypadButton.new()
			jb.button_index = pads[k]
			InputMap.action_add_event(k, jb)
		if axes.has(k):
			var jm := InputEventJoypadMotion.new()
			jm.axis = axes[k][0]
			jm.axis_value = axes[k][1]
			InputMap.action_add_event(k, jm)


# --- room ----------------------------------------------------------------------

func _build_room() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0e1116")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8c95a8")
	env.ambient_light_energy = 0.45
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#5d6a80")
	sm.sky_horizon_color = Color("#a59d92")
	sm.ground_bottom_color = Color("#2a2622")
	sm.ground_horizon_color = Color("#6d665e")
	sm.energy_multiplier = 0.55
	sky.sky_material = sm
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.6
	env.ssao_enabled = true
	env.ssao_radius = 0.25
	env.ssao_intensity = 1.2
	we.environment = env
	add_child(we)

	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(10, 10)
	floor_mi.mesh = pm
	floor_mi.material_override = Mk.tex_mat(Mk.tiles(Color("#bab5aa"), Color("#918c82"), Color("#6f6b63")), 0.55, Vector3(20, 20, 1))
	add_child(floor_mi)

	var wall := Mk.mat(Color("#34475b"), 0.85)
	var low := Mk.mat(Color("#25313f"), 0.7)
	var rail := Mk.mat(Color("#d8d1c4"), 0.6)
	Mk.box(self, Vector3(10, 3.2, 0.1), Vector3(0, 1.6, -1.12), wall)
	Mk.box(self, Vector3(10, 0.9, 0.02), Vector3(0, 0.45, -1.06), low)
	Mk.box(self, Vector3(10, 0.03, 0.03), Vector3(0, 0.915, -1.055), rail)
	Mk.box(self, Vector3(0.1, 3.2, 8), Vector3(-2.75, 1.6, 2.9), wall)
	Mk.box(self, Vector3(0.02, 0.9, 5.6), Vector3(-2.69, 0.45, 1.7), low)
	Mk.box(self, Vector3(0.1, 3.2, 8), Vector3(3.05, 1.6, 2.9), wall)
	Mk.box(self, Vector3(0.02, 0.9, 5.6), Vector3(2.99, 0.45, 1.7), low)
	Mk.box(self, Vector3(10, 3.2, 0.1), Vector3(0, 1.6, 4.5), wall)
	Mk.box(self, Vector3(10, 0.9, 0.02), Vector3(0, 0.45, 4.44), low)
	Mk.box(self, Vector3(10, 0.1, 8), Vector3(0, 3.05, 2.9), Mk.mat(Color("#1b1e24"), 0.9))
	for p in [Vector3(0, 2.98, 0.7), Vector3(1.8, 2.98, 0.2), Vector3(-1.4, 2.98, 0.9), Vector3(0.4, 2.98, 2.9), Vector3(-1.6, 2.98, 2.8)]:
		Mk.box(self, Vector3(1.24, 0.03, 0.14), p + Vector3(0, 0.02, 0), Mk.mat(Color("#cfd2d6"), 0.5))
		Mk.box(self, Vector3(1.2, 0.03, 0.06), p, Mk.glow(Color("#f4f7ff"), 2.4))
	for l in [[Vector3(0, 2.6, 1.1), 6.0, 0.8, Color(1.0, 0.97, 0.92)], [Vector3(1.8, 2.45, 0.1), 3.2, 0.75, Color.WHITE],
			[Vector3(-2.0, 2.0, 1.6), 4.0, 0.3, Color("#86a7ff")], [Vector3(0.4, 2.6, 2.9), 5.0, 0.55, Color(1.0, 0.97, 0.92)], [Vector3(-1.5, 2.6, 2.8), 3.5, 0.5, Color(1.0, 0.97, 0.92)]]:
		var om := OmniLight3D.new()
		om.position = l[0]
		om.omni_range = l[1]
		om.light_energy = l[2]
		om.light_color = l[3]
		add_child(om)

	# painted sign above the machines, rules poster
	Mk.box(self, Vector3(1.4, 0.32, 0.03), Vector3(0.05, 2.56, -1.055), Mk.mat(Color("#2f5d50"), 0.8))
	var sg := Mk.label(self, "골목 뽑기방", Vector3(0.05, 2.56, -1.038), 180, Color("#f5efe2"), Mk.font_pen, 0.0011)
	sg.shaded = true
	Mk.box(self, Vector3(0.38, 0.52, 0.004), Vector3(0.76, 1.5, -1.066), Mk.mat(Color("#f4f2ec"), 0.95), Vector3(0, 0, 1.5))
	var pt := Mk.label(self, "이용 안내", Vector3(0.76, 1.69, -1.062), 110, Color("#c8323d"), Mk.font_pen, 0.0007)
	pt.shaded = true
	var body := "1  코인을 넣어요\n2  집게를 옮겨요\n3  내리기 버튼을 눌러요\n4  꺼내는 곳에서 가져가요\n\n코인은 30초마다 1개씩 생겨요\n한 기계를 다 모으면 코인 선물!"
	var pb := Mk.label(self, body, Vector3(0.6, 1.46, -1.062), 40, Color("#2b2723"), Mk.font_b, 0.00055)
	pb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pb.shaded = true
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.07, 0.022, 0.001), Vector3(0.76 + sx * 0.16, 1.755, -1.062), Mk.glass(Color(0.95, 0.92, 0.8, 0.75)), Vector3(0, 0, sx * -30))

	# front door (night outside)
	var frame := Mk.mat(Color("#5d6168"), 0.4, 0.6)
	Mk.box(self, Vector3(1.0, 2.2, 0.08), Vector3(1.9, 1.1, 4.43), frame)
	Mk.box(self, Vector3(0.88, 2.08, 0.02), Vector3(1.9, 1.08, 4.4), Mk.mat(Color("#0c1220"), 0.08, 0.2))
	Mk.box(self, Vector3(0.03, 0.4, 0.05), Vector3(1.55, 1.05, 4.37), Mk.chrome())
	var open := Mk.box(self, Vector3(0.36, 0.13, 0.01), Vector3(1.9, 1.55, 4.385), Mk.mat(Color("#fbfaf6"), 0.9))
	open.rotation_degrees = Vector3(0, 0, 2)
	var ol := Mk.label(self, "영업 중", Vector3(1.9, 1.553, 4.379), 120, Color("#c8323d"), Mk.font_pen, 0.0007)
	ol.rotation_degrees = Vector3(0, 180, -2)
	ol.shaded = true

	# coin changer on the left wall
	var ch := Node3D.new()
	ch.position = Vector3(-2.45, 0, 1.6)
	ch.rotation_degrees = Vector3(0, 90, 0)
	add_child(ch)
	Mk.box(ch, Vector3(0.52, 1.3, 0.36), Vector3(0, 0.65, 0), Mk.mat(Color("#d9d6cf"), 0.5))
	Mk.box(ch, Vector3(0.53, 0.1, 0.37), Vector3(0, 1.35, 0), Mk.mat(Color("#2f5d50"), 0.6))
	var cl := Mk.label(ch, "동전 교환기", Vector3(0, 1.35, 0.1865), 52, Color("#f5efe2"), Mk.dot_b, 0.0006)
	cl.shaded = true
	Mk.box(ch, Vector3(0.34, 0.16, 0.01), Vector3(0, 1.1, 0.181), Mk.mat(Color("#0a0b0d"), 0.3))
	changer_lcd = Mk.label(ch, "", Vector3(0, 1.1, 0.1875), 40, Color("#9fe07c"), Mk.dot, 0.00045)
	Mk.box(ch, Vector3(0.18, 0.014, 0.012), Vector3(0, 0.9, 0.182), Mk.mat(Color("#111214"), 0.8))
	var bl := Mk.label(ch, "지폐 넣는 곳", Vector3(0, 0.86, 0.1815), 30, Color("#4a4741"), Mk.dot, 0.0005)
	bl.shaded = true
	Mk.box(ch, Vector3(0.2, 0.11, 0.07), Vector3(0, 0.34, 0.2), Mk.chrome())
	Mk.box(ch, Vector3(0.17, 0.08, 0.05), Vector3(0, 0.35, 0.215), Mk.mat(Color("#111214"), 0.8))

	# bench by the right wall
	var wood := Mk.mat(Color("#9b6b43"), 0.7)
	Mk.box(self, Vector3(1.3, 0.05, 0.38), Vector3(-0.9, 0.44, 4.18), wood)
	for bx in [-1.45, -0.35]:
		Mk.box(self, Vector3(0.05, 0.42, 0.34), Vector3(bx, 0.21, 4.18), Mk.mat(Color("#3a3d44"), 0.5))


func _block(size: Vector3, pos: Vector3, rot := 0.0) -> void:
	var sb := Mk.solid(self, size, pos, Vector3(0, rot, 0))
	sb.collision_layer = 8


func _usable(id: String, size: Vector3, pos: Vector3, rot := 0.0) -> void:
	var sb := Mk.solid(self, size, pos, Vector3(0, rot, 0))
	sb.collision_layer = 16
	sb.set_meta("use", id)


func _build_blockers() -> void:
	_block(Vector3(10, 3, 0.2), Vector3(0, 1.5, -1.16))
	_block(Vector3(0.2, 3, 8), Vector3(-2.8, 1.5, 2.0))
	_block(Vector3(0.2, 3, 8), Vector3(3.1, 1.5, 2.0))
	_block(Vector3(10, 3, 0.2), Vector3(0, 1.5, 4.5))
	for i in machines.size():
		var mx: Transform3D = (machines[i] as Node3D).transform
		var ry: float = (machines[i] as Node3D).rotation_degrees.y
		_block(Vector3(0.98, 2.1, 1.18), mx * Vector3(0, 1.05, 0.09), ry)
		_usable("machine:%d" % i, Vector3(0.94, 1.15, 0.2), mx * Vector3(0, 1.35, 0.62), ry)
		_usable("door:%d" % i, Vector3(0.26, 0.26, 0.12), mx * Vector3(-0.31, 0.51, 0.5), ry)
	_block(Vector3(1.62, 2.4, 0.34), Vector3(1.78, 1.2, -0.87))
	_block(Vector3(0.38, 1.4, 0.54), Vector3(-2.45, 0.7, 1.6))
	_block(Vector3(1.32, 0.5, 0.42), Vector3(-0.9, 0.25, 4.18))
	_usable("eggbook", Vector3(0.1, 1.0, 1.1), Vector3(2.92, 1.45, 2.75))
	_usable("shelf", Vector3(1.55, 1.9, 0.3), Vector3(1.78, 1.4, -0.86))
	_usable("poster", Vector3(0.4, 0.55, 0.06), Vector3(0.76, 1.5, -1.04))
	_usable("changer", Vector3(0.1, 0.8, 0.5), Vector3(-2.24, 0.95, 1.6))
	_usable("exit", Vector3(0.9, 2.0, 0.1), Vector3(1.9, 1.05, 4.36))


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	player.collision_layer = 0
	player.collision_mask = 8
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.22
	cap.height = 1.6
	cs.shape = cap
	cs.position = Vector3(0, 0.8, 0)
	player.add_child(cs)
	add_child(player)
	player.global_position = START_POS


# --- settings --------------------------------------------------------------------

func _apply_settings() -> void:
	Sfx.apply_sound()
	var q := int(Save.data.quality)
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if q >= 1 else Viewport.MSAA_DISABLED
	vp.scaling_3d_scale = 1.0 if q >= 1 else 0.75
	env.ssao_enabled = q >= 2
	env.glow_enabled = q >= 1
	for m in machines:
		(m as Machine).set_quality(q)


func _apply_window() -> void:
	if touch_mode or testing:
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(Save.data.full) else DisplayServer.WINDOW_MODE_MAXIMIZED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


func _step(key: String, d: int, lo: int, hi: int, wrap := false) -> void:
	var v := int(Save.data[key]) + d
	if wrap:
		v = lo + posmod(v - lo, hi - lo + 1)
	Save.data[key] = clampi(v, lo, hi)
	Save.save()


# --- version check ---------------------------------------------------------------

func _check_update() -> void:
	if testing:
		return
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			var j: Variant = JSON.parse_string(body.get_string_from_utf8())
			if j is Dictionary and _newer(str((j as Dictionary).get("version", "")), VERSION):
				hud.update_ver = str(j.version)
				update_page = str((j as Dictionary).get("page", PAGE_URL))
				if not update_page.begins_with("https://eunyool10.github.io/"):
					update_page = PAGE_URL
				hud.toast_msg("새 버전 %s이 나왔어요. 메뉴에서 받을 수 있어요" % hud.update_ver, 6.0)
		http.queue_free())
	if http.request(VERSION_URL) != OK:
		http.queue_free()


func _newer(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in 3:
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false


# --- intro -----------------------------------------------------------------------

func _tw() -> Tween:
	var t := create_tween()
	intro_tweens.append(t)
	return t


func _iw(sec: float) -> bool:
	await get_tree().create_timer(sec).timeout
	return not intro_skip


func _cam_set(pos: Vector3, look: Vector3, fov: float) -> void:
	cam.global_position = pos
	cam.look_at(look)
	cam.fov = fov
	cam_from = cam.global_transform
	cam_k = 1.0


## Coin into the slot, the claw dives into the pile and lifts the maker cushion,
## and the picture fades out when the cushion reaches the middle of the screen.
func _intro() -> void:
	var m: Machine = machines[0]
	mode = "intro"
	intro_skip = false
	intro_done = false
	hud.show_layer("intro")
	hud.set_fade(1.0)
	Sfx.room.play()
	m.scripted = true
	m.car = Vector2(0.0, 0.02)
	m.cable = Machine.L_MIN
	var slot := m.coin_slot_point()
	var pb := m.panel_basis()
	var up := pb.y
	_cam_set(slot + up * 0.07 + pb.z * 0.17 + pb.x * 0.07, slot + up * 0.012, 38.0)
	intro_coin = Mk.cyl(self, 0.0125, 0.0028, slot + up * 0.085, Mk.mat(Color("#dfe2e7"), 0.35, 0.45), Vector3.ZERO, -1.0, 28)
	var coin_l := OmniLight3D.new()
	coin_l.omni_range = 0.5
	coin_l.light_energy = 0.6
	intro_coin.add_child(coin_l)
	coin_l.position = Vector3(0.0, 0.0, 0.12)
	intro_coin.basis = pb * Basis(Vector3.BACK, PI / 2.0)
	m.say("어서 오세요", 4.0)
	await _tw().tween_property(hud.fade, "color:a", 0.0, 0.7).finished
	if not await _iw(0.35):
		return
	var t := _tw()
	t.tween_property(intro_coin, "global_position", slot - up * 0.03, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	if intro_skip:
		return
	Sfx.play("coin")
	intro_coin.visible = false
	if not await _iw(0.7):
		return
	await _tw().tween_property(hud.fade, "color:a", 1.0, 0.3).finished
	if intro_skip:
		return
	_cam_set(Vector3(0.0, 1.34, 1.02), Vector3(0.0, 1.24, 0.0), 46.0)
	m.say("집게가 내려가요", 6.0)
	await _tw().tween_property(hud.fade, "color:a", 0.0, 0.35).finished
	if intro_skip:
		return
	Sfx.play("drop")
	var d := _tw().set_parallel()
	d.tween_property(m, "cable", 0.405, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	d.tween_method(m.set_all_angles, Machine.CLOSED_A, Machine.OPEN_A, 0.7)
	await d.finished
	if intro_skip:
		return
	Sfx.play("servo")
	var c := _tw()
	c.tween_method(m.set_all_angles, Machine.OPEN_A, 15.0, 0.55)
	await c.finished
	if intro_skip:
		return
	m.grab_yool()
	m.say("잡았다!", 6.0)
	if not await _iw(0.3):
		return
	var l := _tw().set_parallel()
	l.tween_property(m, "cable", Machine.L_MIN, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	l.tween_property(cam, "global_position", Vector3(0.0, 1.36, 0.9), 2.8)
	var vh := get_viewport().get_visible_rect().size.y
	while l.is_running():
		await get_tree().process_frame
		if intro_skip:
			return
		if m.yool != null and cam.unproject_position(m.yool.global_position).y <= vh * 0.5:
			break
	await _tw().tween_property(hud.fade, "color:a", 1.0, 0.9).finished
	if intro_skip:
		return
	_end_intro()


func _skip_intro() -> void:
	if intro_done or intro_skip:
		return
	intro_skip = true
	for tw in intro_tweens:
		if (tw as Tween).is_valid():
			(tw as Tween).kill()
	intro_tweens.clear()
	await hud.fade_to(1.0, 0.2).finished
	_end_intro()


func _end_intro(fast := false) -> void:
	if intro_done:
		return
	intro_done = true
	for tw in intro_tweens:
		if (tw as Tween).is_valid():
			(tw as Tween).kill()
	intro_tweens.clear()
	if is_instance_valid(intro_coin):
		intro_coin.queue_free()
	var m: Machine = machines[0]
	m.drop_yool()
	m.park()
	m.say("", 0.0)
	player.global_position = START_POS
	yaw = 0.0
	pitch = -0.06
	mode = "title"
	cam.fov = 70.0
	fov_to = 70.0
	cam.global_transform = _eye_xf()
	cam_from = cam.global_transform
	cam_k = 1.0
	hud.show_layer("title")
	if not testing:
		Sfx.start_music()
	if fast:
		hud.set_fade(0.0)
	else:
		hud.set_fade(1.0)
		hud.fade_to(0.0, 1.0)
	_check_update()


func _start_walk() -> void:
	Sfx.play("click")
	_set_mode("walk")


# --- modes and camera ------------------------------------------------------------

func _set_mode(m: String) -> void:
	mode = m
	cam_from = cam.global_transform
	cam_k = 0.0
	fov_to = 70.0 if (m == "walk" or m == "title") else (74.0 if (m == "inspect" and inspect == "shelf") else 50.0)
	joy_drag = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if not testing and not touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if m == "walk" else Input.MOUSE_MODE_VISIBLE
	hud.show_layer(m)


func _set_view(v: String) -> void:
	view = v
	cam_from = cam.global_transform
	cam_k = 0.0
	if v == "front" or v == "side":
		play_view = v


func _enter_machine(i := 0) -> void:
	machine = machines[i]
	player.global_position = machine.global_transform * Vector3(0, 0, 1.32)
	yaw = machine.rotation.y
	pitch = -0.3
	view = play_view
	prize_shown = false
	prize_t = 0.0
	hud.menu_sub.text = "골목 뽑기방 · %d번 기계" % int(machine.th.no)
	_set_mode("machine")


func _leave_machine() -> void:
	if machine.state != Machine.S.IDLE:
		machine.say("한 판이 끝난 뒤에 물러날 수 있어요", 2.5)
		return
	hud.menu_sub.text = "골목 뽑기방"
	_set_mode("walk")


func _enter_inspect(what: String) -> void:
	inspect = what
	_set_mode("inspect")


func _eye_xf() -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var p := player.global_position + Vector3(0, EYE + sin(bob) * 0.012, 0)
	if mode == "title":
		b = Basis(Vector3.UP, yaw + sin(_time * 0.3) * 0.03) * Basis(Vector3.RIGHT, pitch + sin(_time * 0.21) * 0.01)
	return Transform3D(b, p)


func _look_xf(pos: Vector3, look: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)


func _target_xf() -> Transform3D:
	match mode:
		"walk", "title":
			return _eye_xf()
		"machine":
			var o := machine.global_transform
			if view == "side":
				return _look_xf(o * (machine.th.side as Vector3), o * Vector3(0.0, 1.14, 0.0))
			var v: Array = MVIEWS[view]
			return _look_xf(o * (v[0] as Vector3), o * (v[1] as Vector3))
		"inspect":
			var w: Array = VIEWS[inspect]
			return _look_xf(w[0], w[1])
	return cam.global_transform


func _update_cam(dt: float) -> void:
	if mode == "intro":
		return
	var target := _target_xf()
	if cam_k < 1.0:
		cam_k = minf(1.0, cam_k + dt / cam_dur)
		cam.global_transform = cam_from.interpolate_with(target, smoothstep(0.0, 1.0, cam_k))
	else:
		cam.global_transform = target
	cam.fov = lerpf(cam.fov, fov_to, minf(1.0, dt * 5.0))


# --- frame -----------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if mode != "walk":
		player.velocity = Vector3.ZERO
		return
	var v := Input.get_vector("left", "right", "fwd", "back")
	if hud.touch != null and hud.touch.move != Vector2.ZERO:
		v = hud.touch.move
	var dir := Basis(Vector3.UP, yaw) * Vector3(v.x, 0, v.y)
	var target := dir * WALK_SPEED
	player.velocity.x = move_toward(player.velocity.x, target.x, 9.0 * dt)
	player.velocity.z = move_toward(player.velocity.z, target.z, 9.0 * dt)
	player.velocity.y = 0.0
	player.move_and_slide()
	var lk := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	yaw -= lk.x * 2.4 * dt
	pitch = clampf(pitch - lk.y * 1.8 * dt, -1.35, 1.35)
	bob += Vector2(player.velocity.x, player.velocity.z).length() * dt * 7.0


func _process(dt: float) -> void:
	_time += dt
	_update_cam(dt)
	if mode == "walk":
		_update_focus()
	var w := Vector2.ZERO
	if mode == "machine" and machine.state == Machine.S.PLAY and (view == "front" or view == "side"):
		var v := Input.get_vector("m_left", "m_right", "m_back", "m_fwd")
		if joy_drag:
			v = joy_v
		if hud.touch != null and hud.touch.move != Vector2.ZERO:
			v = Vector2(hud.touch.move.x, -hud.touch.move.y)
		var r := cam.global_basis.x
		r.y = 0.0
		var f := -cam.global_basis.z
		f.y = 0.0
		var m := machine.global_basis.inverse() * (r.normalized() * v.x + f.normalized() * v.y)
		w = Vector2(m.x, m.z)
	var coins := int(Save.data.coins)
	var nx := Save.next_coin()
	for mm in machines:
		var mc: Machine = mm
		mc.move_in = w if (mc == machine and mode == "machine") else Vector2.ZERO
		mc.led(coins, nx)
	if mode == "machine" and machine.bin.size() > 0 and machine.state == Machine.S.IDLE and not prize_shown:
		prize_t += dt
		if prize_t > 0.6:
			prize_shown = true
			_set_view("prize")
	hud.set_coins(coins, nx)
	hud.set_keys(_keys())
	if hud.touch != null:
		hud.touch.blocked = hud.menu_open()
		hud.touch.set_buttons(_touch_buttons())
	_lcd_t -= dt
	if _lcd_t <= 0.0:
		_lcd_t = 0.5
		changer_lcd.text = "내 코인 %d개\n%s" % [coins, "가득 찼어요" if nx <= 0.0 else "다음 코인까지 %d초" % ceili(nx)]


func _focus_machine() -> int:
	var parts := focus.split(":")
	return int(parts[1]) if parts.size() > 1 else -1


func _update_focus() -> void:
	var ss := get_world_3d().direct_space_state
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 1.9, 16)
	var hit := ss.intersect_ray(q)
	focus = ""
	if not hit.is_empty() and (hit.collider as Node).has_meta("use"):
		focus = (hit.collider as Node).get_meta("use")
	var kind := focus.split(":")[0]
	var key: Array = [] if touch_mode else (["A"] if pad_mode else ["E"])
	if kind == "door":
		var mc: Machine = machines[_focus_machine()]
		if mc.bin.size() > 0:
			hud.set_prompt(key, "인형 꺼내기")
		else:
			hud.set_prompt([], "꺼내는 곳")
	elif kind == "machine":
		var mm: Machine = machines[_focus_machine()]
		hud.set_prompt(key, "%d번 기계 · %s" % [int(mm.th.no), Plush.SETS[mm.pset()]])
	elif PROMPTS.has(kind):
		hud.set_prompt(key, PROMPTS[kind][1])
	else:
		hud.set_prompt([], "")


func _keys() -> Array:
	match mode:
		"walk":
			if pad_mode:
				return [[["L"], "걷기", ""], [["R"], "둘러보기", ""], [["A"], "사용하기", ""], [["Start"], "메뉴", "menu"]]
			return [[["W", "A", "S", "D"], "걷기", ""], [["E"], "사용하기", ""], [["P"], "사진", "photo"], [["Esc"], "메뉴", "menu"]]
		"inspect":
			if inspect == "eggbook":
				return [[["←"], "이전 쪽", "prev"], [["→"], "다음 쪽", "next"], [["B"] if pad_mode else ["Q"], "돌아가기", "back"]]
			return [[["B"] if pad_mode else ["Q"], "돌아가기", "back"], [["Select"] if pad_mode else ["P"], "사진", "photo"]]
		"machine":
			if view == "prize":
				return [[["A"] if pad_mode else ["F"], "인형 꺼내기", "take"]]
			match machine.state:
				Machine.S.IDLE:
					if pad_mode:
						return [[["X"], "코인 넣기", "coin"], [["Y"], "시점 바꾸기", "view"], [["B"], "물러나기", "leave"], [["Start"], "메뉴", "menu"]]
					return [[["E"], "코인 넣기", "coin"], [["C"], "시점 바꾸기", "view"], [["Q"], "물러나기", "leave"], [["P"], "사진", "photo"], [["Esc"], "메뉴", "menu"]]
				Machine.S.PLAY:
					if pad_mode:
						return [[["L"], "집게 옮기기", ""], [["A"], "내리기", "drop"], [["Y"], "시점 바꾸기", "view"]]
					return [[["←", "↑", "↓", "→"], "집게 옮기기", ""], [["Space"], "내리기", "drop"], [["C"], "시점 바꾸기", "view"]]
			return [[["Y"] if pad_mode else ["C"], "시점 바꾸기", "view"]]
	return []


func _touch_buttons() -> Array:
	match mode:
		"walk":
			return [["use", "사용"]]
		"inspect":
			if inspect == "eggbook":
				return [["next", "다음 쪽"], ["prev", "이전 쪽"], ["back", "돌아가기"]]
			return [["back", "돌아가기"]]
		"machine":
			if view == "prize":
				return [["take", "꺼내기"]]
			match machine.state:
				Machine.S.IDLE:
					return [["coin", "코인 넣기"], ["view", "시점"], ["leave", "물러나기"]]
				Machine.S.PLAY:
					return [["drop", "내리기"], ["view", "시점"]]
			return [["view", "시점"]]
	return []


# --- input -----------------------------------------------------------------------

func _is_press(e: InputEvent) -> bool:
	if e is InputEventKey:
		return (e as InputEventKey).pressed and not (e as InputEventKey).echo
	if e is InputEventMouseButton or e is InputEventJoypadButton:
		return e.is_pressed()
	return false


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) > 0.5):
		pad_mode = true
	elif e is InputEventKey or (e is InputEventMouseButton and not touch_mode):
		pad_mode = false
	if e.is_action_pressed("full") and not touch_mode:
		Save.data.full = not bool(Save.data.full)
		Save.save()
		_apply_window()
		return
	if hud.menu_open():
		return
	if e.is_action_pressed("photo") and (mode == "walk" or mode == "machine" or mode == "inspect"):
		_photo()
		return
	match mode:
		"intro":
			if _is_press(e):
				_skip_intro()
		"title":
			if _is_press(e):
				_start_walk()
		"walk":
			_walk_input(e)
		"inspect":
			if e.is_action_pressed("menu"):
				_pause()
			elif inspect == "eggbook" and e.is_action_pressed("m_left"):
				_turn(-1)
			elif inspect == "eggbook" and e.is_action_pressed("m_right"):
				_turn(1)
			elif e.is_action_pressed("leave") or e.is_action_pressed("use"):
				_set_mode("walk")
		"machine":
			_machine_input(e)


func _walk_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel := (e as InputEventMouseMotion).relative
		var s: float = SENS[int(Save.data.sens)]
		yaw -= rel.x * s
		pitch = clampf(pitch - rel.y * s, -1.35, 1.35)
	elif e.is_action_pressed("menu"):
		_pause()
	elif e.is_action_pressed("use"):
		_use(focus)
	elif e is InputEventMouseButton and not touch_mode and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not testing:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_use(focus)


func _machine_input(e: InputEvent) -> void:
	if e.is_action_pressed("menu"):
		_pause()
	elif view == "prize" and e.is_action_pressed("take"):
		_take()
	elif e.is_action_pressed("coin"):
		_coin()
	elif e.is_action_pressed("drop"):
		if machine.state == Machine.S.PLAY:
			machine.drop()
		elif machine.state == Machine.S.IDLE:
			_coin()
	elif e.is_action_pressed("view"):
		_toggle_view()
	elif e.is_action_pressed("leave"):
		if view == "prize":
			_set_view(play_view)
		else:
			_leave_machine()
	elif e is InputEventMouseButton and not touch_mode:
		_mouse(e as InputEventMouseButton)
	elif e is InputEventMouseMotion and joy_drag:
		var d: Vector2 = (e as InputEventMouseMotion).position - joy_o
		joy_v = (Vector2(d.x, -d.y) / 60.0).limit_length(1.0)


func _touch_btn(id: String) -> void:
	if hud.menu_open():
		return
	match id:
		"use":
			_use(focus)
		"coin":
			_coin()
		"drop":
			machine.drop()
		"view":
			_toggle_view()
		"leave":
			if view == "prize":
				_set_view(play_view)
			else:
				_leave_machine()
		"take":
			_take()
		"back":
			_set_mode("walk")
		"prev":
			_turn(-1)
		"next":
			_turn(1)
		"photo":
			_photo()
		"menu":
			_pause()


func _touch_look(rel: Vector2) -> void:
	if mode != "walk" or hud.menu_open():
		return
	var s: float = TOUCH_SENS[int(Save.data.sens)]
	yaw -= rel.x * s
	pitch = clampf(pitch - rel.y * s, -1.35, 1.35)


func _touch_tap(pos: Vector2) -> void:
	if mode != "machine" or hud.menu_open():
		return
	match _over_control(pos):
		"button":
			if machine.state == Machine.S.PLAY:
				machine.drop()
			elif machine.state == Machine.S.IDLE:
				_coin()
		"coin":
			_coin()
		"door":
			_take()


func _use(id: String) -> void:
	var kind := id.split(":")[0]
	match kind:
		"machine":
			_enter_machine(_focus_machine())
		"door":
			var mc: Machine = machines[_focus_machine()]
			if mc.bin.size() > 0:
				machine = mc
				_take()
			else:
				hud.toast_msg("꺼내는 곳이 비어 있어요")
		"shelf":
			_enter_inspect("shelf")
		"poster":
			_enter_inspect("poster")
		"eggbook":
			_enter_inspect("eggbook")
		"changer":
			hud.toast_msg("코인은 30초마다 1개씩 생겨요. 10개까지 모여요")
		"exit":
			hud.toast_msg("밖은 늦은 밤이에요. 조금 더 놀다 가요")


func _near(world_p: Vector3, screen_p: Vector2, radius: float) -> bool:
	if cam.is_position_behind(world_p):
		return false
	var c := cam.unproject_position(world_p)
	var r := (cam.unproject_position(world_p + cam.global_basis.x * radius) - c).length()
	return c.distance_to(screen_p) <= maxf(r, 18.0)


func _over_control(p: Vector2) -> String:
	if view == "prize":
		return "door" if _near(machine.door_point(), p, 0.15) else ""
	if machine.state == Machine.S.PLAY and _near(machine.joy_point(), p, 0.05):
		return "joy"
	if _near(machine.button_point(), p, 0.05):
		return "button"
	if _near(machine.coin_point(), p, 0.065):
		return "coin"
	if _near(machine.door_point(), p, 0.12):
		return "door"
	return ""


func _mouse(e: InputEventMouseButton) -> void:
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	if not e.pressed:
		joy_drag = false
		joy_v = Vector2.ZERO
		return
	match _over_control(e.position):
		"joy":
			joy_drag = true
			joy_o = e.position
			joy_v = Vector2.ZERO
		"button":
			if machine.state == Machine.S.PLAY:
				machine.drop()
			elif machine.state == Machine.S.IDLE:
				_coin()
		"coin":
			_coin()
		"door":
			_take()


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and mode == "machine" and not hud.menu_open() and not touch_mode:
		var over := _over_control((e as InputEventMouseMotion).position)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over != "" else Input.CURSOR_ARROW)


func _coin() -> void:
	if machine.state != Machine.S.IDLE:
		return
	if machine.bin.size() > 0:
		_take(false)
	if not Save.spend():
		machine.say("코인이 없어요. 잠시 뒤에 다시 생겨요", 3.0)
		Sfx.play("fail")
		return
	var lk := Save.miss(machine.pset()) >= Save.LAMPS
	machine.start_play(lk)
	Sfx.play("coin")
	if lk:
		machine.say("행운 램프가 다 켜졌어요! 이번 판은 집게 힘이 세요", 4.0)
	if view == "prize":
		_set_view(play_view)


func _take(go_back := true) -> void:
	var ids := machine.take_prizes()
	if ids.is_empty():
		return
	Sfx.play("take")
	prize_shown = false
	prize_t = 0.0
	machine.say("선반에 올려 두었어요", 3.5)
	if mode == "walk":
		hud.toast_msg("인형을 선반에 올려 두었어요")
	if go_back and mode == "machine" and view == "prize":
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			if mode == "machine" and view == "prize":
				_set_view(play_view))


func _turn(d: int) -> void:
	if mode == "inspect" and inspect == "eggbook":
		eggbook.turn(d)
		Sfx.play("rustle", -8.0, 1.6)


func _toggle_view() -> void:
	match view:
		"front":
			_set_view("side")
		"side":
			_set_view("front")
		"prize":
			_set_view(play_view)


# --- photos ----------------------------------------------------------------------

var _shooting := false


func _photo_dir() -> String:
	if testing:
		return str(test_args.dir).path_join("photos")
	var base := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES, false) if OS.has_feature("android") else OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if base == "":
		base = OS.get_user_data_dir()
	return base.path_join("골목 뽑기방")


func _photo_where() -> String:
	if OS.has_feature("android"):
		return "휴대폰 내 파일 › Android › data › io.github.eunyool10.golmokclaw › files › Pictures › 골목 뽑기방"
	return _photo_dir()


## Newest photos first.
func _photo_list(limit := 6) -> Array:
	var dir := _photo_dir()
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".png"):
			out.append(dir.path_join(f))
	out.sort()
	out.reverse()
	return out.slice(0, limit)


## Takes a picture of what you see, with a small date stamp, and saves it as a PNG.
func _photo() -> void:
	if _shooting or hud.menu_open():
		return
	_shooting = true
	hud.photo_prepare(true)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	hud.photo_prepare(false)
	var dir := _photo_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var t := Time.get_datetime_dict_from_system()
	var fname := "골목뽑기방_%04d%02d%02d_%02d%02d%02d.png" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	var err := img.save_png(dir.path_join(fname))
	Sfx.play("shutter")
	hud.photo_flash(img)
	if err == OK:
		hud.toast_msg("사진을 저장했어요. 메뉴의 사진첩에서 볼 수 있어요", 3.5)
	else:
		hud.toast_msg("사진을 저장하지 못했어요", 3.0)
	_shooting = false


func _pause() -> void:
	get_tree().paused = true
	Sfx.stop_loops()
	joy_drag = false
	if hud.touch != null:
		hud.touch.reset()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if not testing and not touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_menu("main", mode)


func _unpause() -> void:
	hud.hide_menu()
	get_tree().paused = false
	if mode == "walk" and not testing and not touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not machines.is_empty() and hud != null and not testing:
		if (mode == "walk" or (mode == "machine" and machine.state == Machine.S.PLAY)) and not hud.menu_open():
			_pause()


func _on_act(a: String) -> void:
	match a:
		"view":
			_toggle_view()
		"menu":
			if not hud.menu_open():
				_pause()
		"coin":
			_coin()
		"drop":
			machine.drop()
		"take":
			_take()
		"leave":
			if hud.menu_open():
				_unpause()
			_leave_machine()
		"back":
			if hud.menu_open():
				hud.show_menu("main")
			elif mode == "inspect":
				_set_mode("walk")
		"resume":
			_unpause()
		"prev":
			_turn(-1)
		"next":
			_turn(1)
		"settings":
			hud.show_menu("settings")
		"bgm+", "bgm-":
			_step("bgm", 1 if a.ends_with("+") else -1, 0, 10, a.ends_with("+"))
			Sfx.apply_sound()
			hud.show_menu("settings", "", "bgm")
		"sfx+", "sfx-":
			_step("sfx", 1 if a.ends_with("+") else -1, 0, 10, a.ends_with("+"))
			Sfx.apply_sound()
			Sfx.play("click")
			hud.show_menu("settings", "", "sfx")
		"full+", "full-":
			Save.data.full = not bool(Save.data.full)
			Save.save()
			_apply_window()
			hud.show_menu("settings", "", "full")
		"quality+", "quality-":
			_step("quality", 1 if a.ends_with("+") else -1, 0, 2, true)
			_apply_settings()
			hud.show_menu("settings", "", "quality")
		"sens+", "sens-":
			_step("sens", 1 if a.ends_with("+") else -1, 0, 2, true)
			hud.show_menu("settings", "", "sens")
		"help":
			hud.show_menu("help")
		"album":
			hud.show_album(_photo_list(), _photo_where())
		"photos_open":
			OS.shell_open(_photo_dir())
		"photo":
			if not hud.menu_open():
				_photo()
		"update":
			OS.shell_open(update_page)
		"reset":
			hud.show_menu("reset")
		"reset_yes":
			Save.reset()
			for m in machines:
				(m as Machine).set_lamps(0)
			_unpause()
			hud.toast_msg("기록을 지웠어요")
		"quit":
			get_tree().quit()


# --- machine events ----------------------------------------------------------------

func _josa(word: String, a := "을", b := "를") -> String:
	var c := word.unicode_at(word.length() - 1)
	if c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0:
		return word + a
	return word + b


func _on_won(b: RigidBody3D, m: Machine) -> void:
	var t := Plush.by_id(b.get_meta("type"))
	var first := int(Save.data.owned.get(t.id, 0)) == 0
	var done := Save.add_win(t.id)
	m.set_lamps(0)
	m.celebrate()
	Sfx.play("win")
	var msg: String = ("처음 보는 인형! %s 뽑았어요" if first else "%s 또 뽑았어요") % _josa(t.name)
	m.say(msg, 5.0)
	hud.toast_msg(msg, 3.5)
	if done != "":
		var gift := "%s 다 모았어요! 선물로 코인 %d개를 드려요" % [_josa(Plush.SETS[done]), Save.SET_BONUS]
		get_tree().create_timer(2.2).timeout.connect(func() -> void:
			Sfx.play("coin")
			m.say(gift, 6.0)
			hud.toast_msg(gift, 6.0))


func _on_landed(_b: RigidBody3D) -> void:
	Sfx.play("thud", -2.0)


func _on_done(win: bool, m: Machine) -> void:
	var s := m.pset()
	if m.lucky and not win:
		Save.clear_miss(s)
	elif not win:
		Save.add_miss(s)
		Sfx.play("lamp")
		if Save.miss(s) >= Save.LAMPS:
			m.say("행운 램프가 다 켜졌어요. 다음 판은 집게 힘이 세요", 4.0)
		else:
			m.say("아깝다! 행운 램프가 하나 켜졌어요", 3.0)
	m.set_lamps(Save.miss(s))
