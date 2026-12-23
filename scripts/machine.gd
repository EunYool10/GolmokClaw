class_name Machine
extends Node3D
## One claw machine. The real one runs physics; a decor copy is visuals only.
## Machine space: floor at y=0, front faces +Z, play area x/z in [-0.44, 0.44].

signal won(body: RigidBody3D)
signal landed(body: RigidBody3D)
signal play_done(win: bool)

enum S { IDLE, PLAY, DROP, CLOSE, LIFT, RETURN, RELEASE }

const FLOOR_Y := 1.0
const RAIL_Y := 1.62
const CAR_Y := 1.585
const L_MIN := 0.075
const L_MAX := 0.42
const LIM := 0.355
const HOME := Vector2(-0.315, 0.315)
const CX := -0.20
const CZ := 0.20
const SPEED := 0.2
const OPEN_A := 40.0
const CLOSED_A := 2.0
const PRONG_R := 0.033
const PIVOT_Y := -0.028
const PLAY_TIME := 20.0
const PANEL_C := Vector3(0, 0.862, 0.56)
const TILT := 12.0
const DOOR := Vector3(-0.32, 0.52, 0.47)

static var PTS: Array = [Vector3(0, 0, 0), Vector3(0, -0.085, 0.014), Vector3(0, -0.132, -0.018), Vector3(0, -0.136, -0.034)]

static var THEME_MAIN: Dictionary = {
	"body": Color("#c8323d"), "panel": Color("#f1ede6"), "trim": Color("#1e2330"),
	"sign": Color("#fff2d8"), "sign_text": Color("#c8323d"), "back": Color("#f5c3cf"),
	"dots": Color("#fff7f9"), "mat": Color("#e4ddf0"), "button": Color("#ffc83a"), "ball": Color("#e23b3b"),
	"set": "land", "title": "인형뽑기", "no": 1, "side": Vector3(1.58, 1.62, 0.14),
}
static var THEME_EGG: Dictionary = {
	"body": Color("#f7c935"), "panel": Color("#fbf6e8"), "trim": Color("#3b2a1a"),
	"sign": Color("#fffaf0"), "sign_text": Color("#7a4a14"), "back": Color("#fff0c2"),
	"dots": Color("#fffaf0"), "mat": Color("#f3ead8"), "button": Color("#e2553b"), "ball": Color("#e2553b"),
	"set": "egg", "title": "계란이", "no": 2, "side": Vector3(-1.12, 1.62, 0.14),
	"logo": "res://assets/egg_logo.png",
}
static var THEME_EGGS: Dictionary = {
	"body": Color("#9d83d8"), "panel": Color("#f6f2fb"), "trim": Color("#2c2340"),
	"sign": Color("#fbf8ff"), "sign_text": Color("#6a4bb0"), "back": Color("#e9e0fb"),
	"dots": Color("#fbf8ff"), "mat": Color("#f1ecf8"), "button": Color("#ffcf3f"), "ball": Color("#7b3fc0"),
	"set": "eggs", "title": "에그 뽑기", "no": 3, "side": Vector3(1.58, 1.62, 0.14),
	"logo": "res://assets/eggs/logo.png", "logo_w": 0.42,
}
static var THEME_SEA: Dictionary = {
	"body": Color("#2a86a6"), "panel": Color("#eef6f8"), "trim": Color("#17303a"),
	"sign": Color("#effafd"), "sign_text": Color("#1d6e8a"), "back": Color("#bfe5ef"),
	"dots": Color("#effafd"), "mat": Color("#efe6d2"), "button": Color("#ff8a3d"), "ball": Color("#ff6a4a"),
	"set": "sea", "title": "바다 친구들", "no": 4, "side": Vector3(1.58, 1.62, 0.14), "mascot": "octopus",
}
static var THEME_WINTER: Dictionary = {
	"body": Color("#e9eef5"), "panel": Color("#f7f9fc"), "trim": Color("#27405e"),
	"sign": Color("#ffffff"), "sign_text": Color("#2f5f9e"), "back": Color("#d7e6f6"),
	"dots": Color("#ffffff"), "mat": Color("#eef2f7"), "button": Color("#e2453b"), "ball": Color("#e2453b"),
	"set": "winter", "title": "겨울 친구들", "no": 5, "side": Vector3(1.58, 1.62, 0.14), "mascot": "snowman",
}
static var THEME_SNACK: Dictionary = {
	"body": Color("#e0843a"), "panel": Color("#fbf3e6"), "trim": Color("#4a2a17"),
	"sign": Color("#fff8ec"), "sign_text": Color("#a4481e"), "back": Color("#fbe2bf"),
	"dots": Color("#fff8ec"), "mat": Color("#f5ead6"), "button": Color("#ffd23f"), "ball": Color("#c8323d"),
	"set": "snack", "title": "골목 간식", "no": 5, "side": Vector3(1.58, 1.62, 0.14), "mascot": "fishbread",
}
static var THEME_SPRING: Dictionary = {
	"body": Color("#f4a7bb"), "panel": Color("#fff6f8"), "trim": Color("#5b2a3a"),
	"sign": Color("#fffafb"), "sign_text": Color("#c2456a"), "back": Color("#ffe3ea"),
	"dots": Color("#fffafb"), "mat": Color("#f6eee6"), "button": Color("#8fd16a"), "ball": Color("#e8414b"),
	"set": "spring", "title": "봄 친구들", "no": 5, "side": Vector3(1.58, 1.62, 0.14), "mascot": "strawberry",
}
static var THEME_SUMMER: Dictionary = {
	"body": Color("#3fa7d6"), "panel": Color("#f2fbff"), "trim": Color("#173a4c"),
	"sign": Color("#f7fdff"), "sign_text": Color("#1f7fae"), "back": Color("#c9ecfa"),
	"dots": Color("#f7fdff"), "mat": Color("#f6efd8"), "button": Color("#ffd34d"), "ball": Color("#e8453c"),
	"set": "summer", "title": "여름 친구들", "no": 5, "side": Vector3(1.58, 1.62, 0.14), "mascot": "watermelon",
}
static func theme_for(s: String) -> Dictionary:
	match s:
		"snack":
			return THEME_SNACK
		"spring":
			return THEME_SPRING
		"summer":
			return THEME_SUMMER
	return THEME_WINTER

var decor := false
var th: Dictionary = {}
var rng := RandomNumberGenerator.new()

var state := S.IDLE
var st_t := 0.0
var car := HOME
var car_v := Vector2.ZERO
var move_in := Vector2.ZERO
var cable := L_MIN
var swing := Vector2.ZERO
var swing_v := Vector2.ZERO
var angles: Array = [CLOSED_A, CLOSED_A, CLOSED_A]
var loose_to: Array = [CLOSED_A, CLOSED_A, CLOSED_A]
var stopped: Array = [false, false, false]
var touch: Array = [null, null, null]
var time_left := 0.0
var strength := 0.5
var lucky := false
## 오늘의 기계: the claw is a little stronger all day.
var today := false
## Practice: no coin, and whatever you win goes back into the machine.
var practice := false
var won_this := false
var held: RigidBody3D
var held_rel := Transform3D.IDENTITY
var plan_lift := -1.0
var plan_top := false
var plan_tr := -1.0
var lift_from := 0.0
var trip0 := -1.0
var last: Dictionary = {}
var plushes: Array = []
var bin: Array = []

var claw_xf := Transform3D.IDENTITY
var claw_prev := Vector3.ZERO
var claw_vel := Vector3.ZERO

var claw_node: Node3D
## Every chrome part of the claw, so the claw colour can be changed (꾸미기 가게).
var claw_parts: Array = []
var prong_pivots: Array = []
var prong_base: Array = []
var prong_pos: Array = []
var prong_dir: Array = []
var prong_segs: Array = []
var car_node: Node3D
var beam_node: Node3D
var cable_mi: MeshInstance3D
var plush_root: Node3D
var led_msg: Label3D
var led_info: Label3D
var lamps: Array = []
var bulbs: Array = []
var joy_stick: Node3D
var joy_ball: Node3D
var btn_cap: MeshInstance3D
var coin_node: Node3D
var coin_led: MeshInstance3D
var flap: Node3D
var spot: SpotLight3D


func set_quality(q: int) -> void:
	if spot != null:
		# 기계 속 조명 그림자는 인형을 한 번 더 그린다 (보통에서는 끈다, 1.24.1)
		spot.shadow_enabled = q >= 2 and not decor

var msg_text := ""
var msg_t := 0.0
var celebrate_t := 0.0
var btn_press := 0.0
var lamp_n := 0
var _bulb_t := 0.0
var _bulb_i := 0
var _time := 0.0
var _last_sec := -1
var _settle := -1.0
var _servo_on := false
var _released := false
## Intro: the script drives the claw directly and the claw can carry the maker cushion.
var scripted := false
## 같이 놀기: 다른 사람이 하는 판을 따라 보여 줄 때 켠다 (집게 위치는 Together가 정한다).
var remote := false
var yool: AnimatableBody3D
var yool_rel := Transform3D.IDENTITY
var yool_held := false


func setup(theme: Dictionary, is_decor: bool, intro := false) -> void:
	th = theme
	decor = is_decor
	if decor:
		rng.seed = 2207
	else:
		rng.randomize()
	_build_cabinet()
	_extras()
	_build_gantry()
	_build_claw()
	if decor:
		car = Vector2(0.05, -0.12)
		_decor_fill()
	else:
		_build_colliders()
		plush_root = Node3D.new()
		add_child(plush_root)
		if intro:
			_make_yool()
		fill(26)
	_update_claw()
	set_lamps(0)
	_bulbs_update()


# --- building ------------------------------------------------------------------

func _pb() -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(TILT))


## Point on the slanted control panel: x across, d toward the player.
func _pp(x: float, d: float, h := 0.0) -> Vector3:
	return PANEL_C + _pb() * Vector3(x, 0.0175 + h, d)


func _panel_label(text: String, x: float, d: float) -> void:
	var l := Mk.label(self, text, _pp(x, d, 0.0012), 38, Color("#e9e5dc"), Mk.font_b, 0.0005)
	l.basis = _pb() * Basis(Vector3.RIGHT, deg_to_rad(-90))


## Small parts that make the cabinet look built: feet, kick plate, vents, side decal, speaker, key lock.
func _extras() -> void:
	var dark := Mk.mat(Color("#141518"), 0.85)
	var chrome := Mk.chrome()
	var trim := Mk.mat(th.trim, 0.5)
	for sx in [-0.42, 0.42]:
		for sz in [-0.42, 0.42]:
			Mk.cyl(self, 0.028, 0.02, Vector3(sx, 0.01, sz), dark, Vector3.ZERO, -1.0, 12)
	Mk.box(self, Vector3(0.9, 0.05, 0.006), Vector3(0, 0.05, 0.463), chrome)
	for side in [-1.0, 1.0]:
		for i in 6:
			Mk.box(self, Vector3(0.006, 0.011, 0.26), Vector3(side * 0.463, 0.16 + i * 0.026, -0.18), dark)
		Mk.box(self, Vector3(0.004, 0.13, 0.62), Vector3(side * 0.463, 0.64, -0.02), Mk.mat(th.panel, 0.5))
		Mk.box(self, Vector3(0.005, 0.02, 0.62), Vector3(side * 0.4635, 0.715, -0.02), trim)
		var l := Mk.label(self, str(th.title), Vector3(side * 0.4662, 0.635, -0.02), 120, th.sign_text, Mk.font_b, 0.0007)
		l.rotation_degrees.y = 90.0 * side
		l.shaded = true
	# speaker grille and the service door's key lock on the front of the cabinet
	for gx in 5:
		for gy in 3:
			Mk.sph(self, 0.005, Vector3(0.24 + gx * 0.022, 0.6 + gy * 0.022, 0.462), dark, Vector3(1, 1, 0.3), 6)
	Mk.cyl(self, 0.012, 0.008, Vector3(0.34, 0.42, 0.463), chrome, Vector3(90, 0, 0), -1.0, 12)
	Mk.box(self, Vector3(0.003, 0.012, 0.002), Vector3(0.34, 0.42, 0.468), dark)


func _build_cabinet() -> void:
	var body := Mk.mat(th.body, 0.42)
	var panel := Mk.mat(th.panel, 0.55)
	var trim := Mk.mat(th.trim, 0.5)
	var dark := Mk.mat(Color("#141518"), 0.85)
	var chrome := Mk.chrome()
	var rubber := Mk.mat(Color("#18191c"), 0.9)

	# lower cabinet, with the prize cavity at the front left
	Mk.box(self, Vector3(0.62, 0.86, 0.92), Vector3(0.15, 0.45, 0), body)
	Mk.box(self, Vector3(0.30, 0.36, 0.92), Vector3(-0.31, 0.20, 0), body)
	Mk.box(self, Vector3(0.30, 0.50, 0.60), Vector3(-0.31, 0.63, -0.16), body)
	# prize column: side walls, front plate with the door opening (x -0.43..-0.21, y 0.41..0.63)
	Mk.box(self, Vector3(0.02, 0.50, 0.32), Vector3(-0.45, 0.63, 0.30), body)
	Mk.box(self, Vector3(0.02, 0.50, 0.32), Vector3(-0.17, 0.63, 0.30), body)
	Mk.box(self, Vector3(0.30, 0.25, 0.02), Vector3(-0.31, 0.755, 0.45), body)
	Mk.box(self, Vector3(0.30, 0.03, 0.02), Vector3(-0.31, 0.395, 0.45), body)
	Mk.box(self, Vector3(0.03, 0.22, 0.02), Vector3(-0.445, 0.52, 0.45), body)
	Mk.box(self, Vector3(0.05, 0.22, 0.02), Vector3(-0.185, 0.52, 0.45), body)
	# moulded black bezel and the short tunnel behind it
	var bezel := Mk.mat(Color("#16171a"), 0.45)
	Mk.box(self, Vector3(0.256, 0.016, 0.008), Vector3(-0.32, 0.638, 0.464), bezel)
	Mk.box(self, Vector3(0.256, 0.016, 0.008), Vector3(-0.32, 0.402, 0.464), bezel)
	Mk.box(self, Vector3(0.018, 0.22, 0.008), Vector3(-0.439, 0.52, 0.464), bezel)
	Mk.box(self, Vector3(0.018, 0.22, 0.008), Vector3(-0.201, 0.52, 0.464), bezel)
	Mk.box(self, Vector3(0.004, 0.22, 0.02), Vector3(-0.428, 0.52, 0.45), bezel)
	Mk.box(self, Vector3(0.004, 0.22, 0.02), Vector3(-0.212, 0.52, 0.45), bezel)
	Mk.box(self, Vector3(0.212, 0.004, 0.02), Vector3(-0.32, 0.628, 0.45), bezel)
	Mk.box(self, Vector3(0.212, 0.004, 0.02), Vector3(-0.32, 0.412, 0.45), bezel)
	# one straight dark chute from the hole down to the prize bin
	var liner := Mk.mat(Color("#232429"), 0.9)
	Mk.box(self, Vector3(0.006, 0.59, 0.244), Vector3(-0.441, 0.69, 0.32), liner)
	Mk.box(self, Vector3(0.006, 0.59, 0.244), Vector3(-0.199, 0.69, 0.32), liner)
	Mk.box(self, Vector3(0.236, 0.59, 0.006), Vector3(-0.32, 0.69, 0.201), liner)
	Mk.box(self, Vector3(0.236, 0.345, 0.006), Vector3(-0.32, 0.8125, 0.439), liner)
	Mk.box(self, Vector3(0.236, 0.012, 0.25), Vector3(-0.32, 0.427, 0.32), Mk.mat(Color("#2e3036"), 0.8), Vector3(10, 0, 0))
	var lab := Mk.label(self, "꺼내는 곳", Vector3(-0.32, 0.661, 0.4606), 40, th.panel, Mk.font_b, 0.0005)
	lab.shaded = true
	# smoked flap, hinged at the top, swings out when the prize is taken
	flap = Node3D.new()
	flap.position = Vector3(-0.32, 0.624, 0.452)
	add_child(flap)
	Mk.box(flap, Vector3(0.208, 0.206, 0.004), Vector3(0, -0.105, 0), Mk.glass(Color(0.12, 0.13, 0.15, 0.55)))
	Mk.cyl(flap, 0.004, 0.21, Vector3.ZERO, chrome, Vector3(0, 0, 90))
	Mk.box(flap, Vector3(0.07, 0.01, 0.006), Vector3(0, -0.196, 0.004), bezel)

	# deck under the play floor (open over the chute)
	Mk.box(self, Vector3(0.66, 0.105, 0.92), Vector3(0.13, 0.9325, 0), body)
	Mk.box(self, Vector3(0.26, 0.105, 0.64), Vector3(-0.33, 0.9325, -0.14), body)
	Mk.box(self, Vector3(0.24, 0.105, 0.02), Vector3(-0.32, 0.9325, 0.19), body)
	Mk.box(self, Vector3(0.02, 0.105, 0.28), Vector3(-0.45, 0.9325, 0.32), body)
	Mk.box(self, Vector3(0.24, 0.105, 0.016), Vector3(-0.32, 0.9325, 0.45), liner)

	# bands, coin box door, kick plate, feet
	Mk.box(self, Vector3(0.924, 0.05, 0.004), Vector3(0, 0.70, 0.462), panel)
	Mk.box(self, Vector3(0.004, 0.05, 0.924), Vector3(-0.462, 0.70, 0), panel)
	Mk.box(self, Vector3(0.004, 0.05, 0.924), Vector3(0.462, 0.70, 0), panel)
	Mk.box(self, Vector3(0.26, 0.24, 0.004), Vector3(0.22, 0.32, 0.462), Mk.mat((th.body as Color).darkened(0.14), 0.5))
	Mk.cyl(self, 0.012, 0.01, Vector3(0.32, 0.32, 0.466), chrome, Vector3(90, 0, 0))
	Mk.box(self, Vector3(0.924, 0.06, 0.924), Vector3(0, 0.05, 0), trim)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Mk.cyl(self, 0.025, 0.02, Vector3(sx * 0.41, 0.01, sz * 0.41), rubber)

	# fascia: lucky lamps + display
	Mk.box(self, Vector3(0.92, 0.12, 0.012), Vector3(0, 0.94, 0.464), panel)
	Mk.box(self, Vector3(0.58, 0.074, 0.004), Vector3(0.13, 0.946, 0.472), Mk.mat(Color("#0a0b0d"), 0.3))
	led_msg = Mk.label(self, "", Vector3(-0.145, 0.963, 0.4745), 44, Color("#ffb54a"), Mk.dot, 0.0005)
	led_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	led_info = Mk.label(self, "", Vector3(-0.145, 0.931, 0.4745), 44, Color("#9fe07c"), Mk.dot, 0.00042)
	led_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for i in 5:
		Mk.cyl(self, 0.013, 0.004, Vector3(-0.405 + i * 0.04, 0.962, 0.471), chrome, Vector3(90, 0, 0))
		lamps.append(Mk.sph(self, 0.0095, Vector3(-0.405 + i * 0.04, 0.962, 0.473), Mk.mat(Color("#5a2a1e"), 0.4), Vector3(1, 1, 0.6), 14))
	var ll := Mk.label(self, "행운 램프", Vector3(-0.325, 0.93, 0.4705), 30, Color("#4d473f"), Mk.font_b, 0.0005)
	ll.shaded = true

	# control panel
	var pn := Mk.box(self, Vector3(0.92, 0.035, 0.2), PANEL_C, trim)
	pn.basis = _pb()
	var edge := Mk.cyl(self, 0.012, 0.92, PANEL_C + _pb() * Vector3(0, 0, 0.1), chrome)
	edge.basis = _pb() * Basis(Vector3.BACK, deg_to_rad(90))
	Mk.box(self, Vector3(0.9, 0.06, 0.16), Vector3(0, 0.81, 0.54), trim)

	var joy := Node3D.new()
	joy.position = _pp(-0.17, 0.02)
	joy.basis = _pb()
	add_child(joy)
	Mk.cyl(joy, 0.04, 0.003, Vector3(0, 0.0015, 0), chrome)
	Mk.cyl(joy, 0.033, 0.008, Vector3(0, 0.006, 0), rubber)
	joy_stick = Node3D.new()
	joy_stick.position = Vector3(0, 0.01, 0)
	joy.add_child(joy_stick)
	Mk.cone(joy_stick, 0.02, 0.024, Vector3(0, 0.012, 0), rubber)
	Mk.cyl(joy_stick, 0.0055, 0.07, Vector3(0, 0.035, 0), chrome)
	joy_ball = Mk.sph(joy_stick, 0.022, Vector3(0, 0.075, 0), Mk.mat(th.ball, 0.22))

	var btn := Node3D.new()
	btn.position = _pp(0.10, 0.02)
	btn.basis = _pb()
	add_child(btn)
	Mk.cyl(btn, 0.047, 0.012, Vector3(0, 0.006, 0), chrome)
	btn_cap = Mk.cyl(btn, 0.038, 0.022, Vector3(0, 0.016, 0), Mk.mat(th.button, 0.25))

	coin_node = Node3D.new()
	coin_node.position = _pp(0.33, 0.0)
	coin_node.basis = _pb()
	add_child(coin_node)
	Mk.box(coin_node, Vector3(0.08, 0.006, 0.11), Vector3(0, 0.003, 0), chrome)
	Mk.box(coin_node, Vector3(0.006, 0.004, 0.046), Vector3(0, 0.0062, -0.012), Mk.mat(Color("#050506"), 0.9))
	coin_led = Mk.sph(coin_node, 0.0055, Vector3(0.026, 0.007, 0.036), Mk.mat(Color("#1f3a1c"), 0.4), Vector3.ONE, 12)
	_panel_label("이동", -0.17, 0.083)
	_panel_label("내리기", 0.10, 0.083)
	_panel_label("코인", 0.33, 0.083)

	# glass box
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Mk.cyl(self, 0.014, 0.70, Vector3(sx * 0.448, 1.34, sz * 0.448), chrome)
	var gl := Mk.glass(Color(0.86, 0.94, 1.0, 0.07))
	Mk.box(self, Vector3(0.88, 0.68, 0.004), Vector3(0, 1.34, 0.448), gl)
	Mk.box(self, Vector3(0.004, 0.68, 0.88), Vector3(-0.448, 1.34, 0), gl)
	Mk.box(self, Vector3(0.004, 0.68, 0.88), Vector3(0.448, 1.34, 0), gl)
	var streak := Mk.glass(Color(1, 1, 1, 0.05))
	Mk.box(self, Vector3(0.035, 0.52, 0.001), Vector3(-0.2, 1.38, 0.4515), streak, Vector3(0, 0, 22))
	Mk.box(self, Vector3(0.012, 0.42, 0.001), Vector3(-0.14, 1.36, 0.4515), streak, Vector3(0, 0, 22))
	Mk.box(self, Vector3(0.88, 0.68, 0.01), Vector3(0, 1.34, -0.445), Mk.tex_mat(Mk.dots(th.back, th.dots), 0.8, Vector3(3, 2.3, 1)))
	var mat := Mk.fabric(th.mat)
	Mk.box(self, Vector3(0.64, 0.015, 0.88), Vector3(0.12, 0.9925, 0), mat)
	Mk.box(self, Vector3(0.24, 0.015, 0.64), Vector3(-0.32, 0.9925, -0.12), mat)
	# acrylic barrier around the chute
	var acr := Mk.glass(Color(0.85, 0.93, 1.0, 0.1))
	var alu := Mk.mat(Color("#b9bdc2"), 0.35, 0.8)
	Mk.box(self, Vector3(0.005, 0.15, 0.244), Vector3(-0.1975, 1.075, 0.322), acr)
	Mk.box(self, Vector3(0.245, 0.15, 0.005), Vector3(-0.3225, 1.075, 0.1975), acr)
	Mk.box(self, Vector3(0.011, 0.012, 0.247), Vector3(-0.1975, 1.156, 0.3225), trim)
	Mk.box(self, Vector3(0.2415, 0.012, 0.011), Vector3(-0.32425, 1.156, 0.1975), trim)
	Mk.box(self, Vector3(0.012, 0.012, 0.244), Vector3(-0.1975, 1.006, 0.324), alu)
	Mk.box(self, Vector3(0.2395, 0.012, 0.012), Vector3(-0.32475, 1.006, 0.1975), alu)
	Mk.box(self, Vector3(0.012, 0.138, 0.012), Vector3(-0.1975, 1.081, 0.1975), alu)

	# header, light strip, sign
	Mk.box(self, Vector3(0.92, 0.10, 0.92), Vector3(0, 1.73, 0), body)
	Mk.box(self, Vector3(0.924, 0.03, 0.004), Vector3(0, 1.71, 0.462), panel)
	Mk.box(self, Vector3(0.84, 0.014, 0.03), Vector3(0, 1.672, 0.41), Mk.glow(Color("#fff4e2"), 2.2))
	Mk.box(self, Vector3(0.92, 0.27, 0.12), Vector3(0, 1.915, 0.38), body)
	Mk.box(self, Vector3(0.86, 0.21, 0.006), Vector3(0, 1.915, 0.442), Mk.glow(th.sign, 0.9))
	var title: String = th.get("title", "인형뽑기")
	Mk.label(self, title, Vector3(0, 1.93, 0.4455), 150 if title.length() <= 4 else 118, th.sign_text, Mk.font_b, 0.001)
	if th.has("logo"):
		_topper(load(th.logo))
	if th.has("mascot"):
		# a big plush sitting on top of the sign
		var ms := Plush.visual(Plush.by_id(th.mascot))
		add_child(ms)
		ms.scale = Vector3.ONE * 2.3
		ms.position = Vector3(0, 2.05 - Plush.bottom(Plush.by_id(th.mascot)) * 2.3, 0.37)


## A cut-out logo board standing on top of the sign (front shows the logo, back is plain).
func _topper(tex: Texture2D) -> void:
	var w: float = th.get("logo_w", 0.7)
	var h := w * tex.get_height() / tex.get_width()
	var front := StandardMaterial3D.new()
	front.albedo_texture = tex
	front.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	front.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	front.alpha_scissor_threshold = 0.5
	front.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var back := front.duplicate() as StandardMaterial3D
	back.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	back.albedo_color = Color(0.32, 0.3, 0.28)
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var y := 2.05 + h / 2.0 - 0.035
	Mk.part(self, q, Vector3(0, y, 0.405), front)
	Mk.part(self, q, Vector3(0, y, 0.4), back, Vector3(0, 180, 0))
	Mk.box(self, Vector3(0.03, 0.06, 0.02), Vector3(-0.16, 2.06, 0.39), Mk.chrome())
	Mk.box(self, Vector3(0.03, 0.06, 0.02), Vector3(0.16, 2.06, 0.39), Mk.chrome())
	Mk.label(self, "%d번 기계 · 한 판에 코인 1개" % int(th.get("no", 1)), Vector3(0, 1.838, 0.4455), 34, (th.sign_text as Color).darkened(0.2), Mk.font_b, 0.001)
	for i in 15:
		var x := -0.42 + i * 0.06
		bulbs.append(Mk.sph(self, 0.0085, Vector3(x, 2.035, 0.447), Mk.mat(Color("#6f6352")), Vector3.ONE, 12))
	for i in 3:
		bulbs.append(Mk.sph(self, 0.0085, Vector3(0.445, 1.98 - i * 0.065, 0.447), Mk.mat(Color("#6f6352")), Vector3.ONE, 12))
	for i in 15:
		var x2 := 0.42 - i * 0.06
		bulbs.append(Mk.sph(self, 0.0085, Vector3(x2, 1.795, 0.447), Mk.mat(Color("#6f6352")), Vector3.ONE, 12))
	for i in 3:
		bulbs.append(Mk.sph(self, 0.0085, Vector3(-0.445, 1.85 + i * 0.065, 0.447), Mk.mat(Color("#6f6352")), Vector3.ONE, 12))

	spot = SpotLight3D.new()
	spot.position = Vector3(0, 1.665, 0.02)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.spot_range = 1.0
	spot.spot_angle = 66.0
	spot.light_energy = 0.75 if not decor else 0.55
	spot.spot_attenuation = 0.45
	spot.light_color = Color(1.0, 0.95, 0.88)
	spot.shadow_enabled = not decor
	add_child(spot)
	var fill_l := OmniLight3D.new()
	fill_l.position = Vector3(0, 1.45, 0.32)
	fill_l.omni_range = 0.8
	fill_l.light_energy = 0.12
	add_child(fill_l)
	if not decor:
		var bin_l := OmniLight3D.new()
		bin_l.position = Vector3(-0.32, 0.56, 0.32)
		bin_l.omni_range = 0.4
		bin_l.light_energy = 0.5
		bin_l.light_color = Color(1.0, 0.94, 0.86)
		add_child(bin_l)


func _build_gantry() -> void:
	var chrome := Mk.chrome()
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.02, 0.02, 0.86), Vector3(sx * 0.42, RAIL_Y, 0), chrome)
	beam_node = Node3D.new()
	add_child(beam_node)
	Mk.box(beam_node, Vector3(0.86, 0.018, 0.03), Vector3.ZERO, Mk.mat(Color("#2a2d33"), 0.5))
	car_node = Node3D.new()
	add_child(car_node)
	Mk.box(car_node, Vector3(0.07, 0.036, 0.07), Vector3.ZERO, Mk.mat(Color("#3a3e46"), 0.5))
	Mk.cyl(car_node, 0.012, 0.05, Vector3(0, -0.012, 0), chrome, Vector3(0, 0, 90))
	cable_mi = Mk.cyl(self, 0.0022, 1.0, Vector3.ZERO, Mk.mat(Color("#1d1e22"), 0.6), Vector3.ZERO, -1.0, 8)


func _build_claw() -> void:
	var chrome := Mk.chrome()
	var dark := Mk.mat(Color("#2a2c31"), 0.5)
	claw_node = Node3D.new()
	add_child(claw_node)
	Mk.cyl(claw_node, 0.04, 0.05, Vector3.ZERO, chrome)
	Mk.cyl(claw_node, 0.03, 0.032, Vector3(0, 0.041, 0), dark)
	Mk.cyl(claw_node, 0.014, 0.012, Vector3(0, 0.062, 0), chrome)
	Mk.cyl(claw_node, 0.041, 0.006, Vector3(0, -0.026, 0), dark)
	if not decor:
		var hub := AnimatableBody3D.new()
		hub.sync_to_physics = false
		hub.collision_layer = 4
		hub.collision_mask = 0
		var hs := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.04
		cs.height = 0.075
		hs.shape = cs
		hs.position = Vector3(0, 0.012, 0)
		hub.add_child(hs)
		claw_node.add_child(hub)
	for i in 3:
		var phi := deg_to_rad(180.0 + i * 120.0)
		var dir := Vector3(sin(phi), 0, cos(phi))
		var base := Basis(Vector3.UP.cross(dir), Vector3.UP, dir)
		var pos := dir * PRONG_R + Vector3(0, PIVOT_Y, 0)
		Mk.box(claw_node, Vector3(0.018, 0.012, 0.012), pos + Vector3(0, 0.004, 0), dark).basis = base
		var pv := Node3D.new()
		claw_node.add_child(pv)
		var holder: Node3D
		if decor:
			holder = Node3D.new()
		else:
			var ab := AnimatableBody3D.new()
			ab.sync_to_physics = false
			ab.collision_layer = 4
			ab.collision_mask = 0
			holder = ab
		pv.add_child(holder)
		var segs: Array = []
		for k in 3:
			var a: Vector3 = PTS[k]
			var b: Vector3 = PTS[k + 1]
			var d := b - a
			var ln := d.length()
			var xf := Transform3D(Basis(Quaternion(Vector3.UP, d / ln)), (a + b) * 0.5)
			var w := 0.017 if k == 0 else 0.015
			var mi := Mk.box(holder, Vector3(w, ln + 0.006, 0.006), Vector3.ZERO, chrome)
			mi.transform = xf
			if not decor:
				var cap := CapsuleShape3D.new()
				cap.radius = 0.0065
				cap.height = ln + 0.013
				var csh := CollisionShape3D.new()
				csh.shape = cap
				csh.transform = xf
				holder.add_child(csh)
				segs.append([cap, xf])
		Mk.sph(holder, 0.0075, PTS[1], chrome, Vector3.ONE, 12)
		Mk.sph(holder, 0.0055, PTS[3], chrome, Vector3.ONE, 10)
		prong_pivots.append(pv)
		prong_base.append(base)
		prong_pos.append(pos)
		prong_dir.append(dir)
		prong_segs.append(segs)
	_collect_claw(claw_node, chrome)


func _collect_claw(n: Node, chrome: Material) -> void:
	for ch in n.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).material_override == chrome:
			claw_parts.append(ch)
		_collect_claw(ch, chrome)


func set_claw_color(c: Color) -> void:
	var m: Material = Mk.chrome() if c.a == 0.0 else Mk.mat(c, 0.25, 0.85)
	for p in claw_parts:
		(p as MeshInstance3D).material_override = m


func _build_colliders() -> void:
	# glass walls and ceiling
	Mk.solid(self, Vector3(0.02, 0.8, 0.92), Vector3(-0.45, 1.35, 0))
	Mk.solid(self, Vector3(0.02, 0.8, 0.92), Vector3(0.45, 1.35, 0))
	Mk.solid(self, Vector3(0.92, 0.8, 0.02), Vector3(0, 1.35, 0.45))
	Mk.solid(self, Vector3(0.92, 0.8, 0.02), Vector3(0, 1.35, -0.45))
	Mk.solid(self, Vector3(0.92, 0.02, 0.92), Vector3(0, 1.69, 0))
	# floor with the chute hole
	Mk.solid(self, Vector3(0.64, 0.04, 0.88), Vector3(0.12, 0.98, 0))
	Mk.solid(self, Vector3(0.24, 0.04, 0.64), Vector3(-0.32, 0.98, -0.12))
	# barrier
	Mk.solid(self, Vector3(0.03, 0.16, 0.27), Vector3(-0.185, 1.08, 0.325))
	Mk.solid(self, Vector3(0.27, 0.16, 0.03), Vector3(-0.322, 1.08, 0.185))
	# chute shaft and prize bin
	Mk.solid(self, Vector3(0.01, 0.62, 0.33), Vector3(-0.445, 0.69, 0.30))
	Mk.solid(self, Vector3(0.01, 0.62, 0.33), Vector3(-0.195, 0.69, 0.30))
	Mk.solid(self, Vector3(0.26, 0.62, 0.01), Vector3(-0.32, 0.69, 0.195))
	Mk.solid(self, Vector3(0.26, 0.36, 0.01), Vector3(-0.32, 0.82, 0.445))
	Mk.solid(self, Vector3(0.26, 0.02, 0.30), Vector3(-0.32, 0.423, 0.32), Vector3(10, 0, 0))
	Mk.solid(self, Vector3(0.26, 0.24, 0.01), Vector3(-0.32, 0.52, 0.456))
	var ch := _sensor(Vector3(0.22, 0.12, 0.22), Vector3(-0.32, 0.88, 0.32))
	ch.body_entered.connect(_on_chute)
	var bn := _sensor(Vector3(0.22, 0.18, 0.22), Vector3(-0.32, 0.52, 0.32))
	bn.body_entered.connect(_on_bin)


func _sensor(size: Vector3, pos: Vector3) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	a.monitorable = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	a.add_child(cs)
	a.position = pos
	add_child(a)
	return a


func _spots() -> Array:
	var out: Array = []
	for layer in 2:
		for gx in 5:
			for gz in 5:
				var off := 0.08 if layer == 1 else 0.0
				var x := -0.33 + gx * 0.165 + off
				var z := -0.33 + gz * 0.165 + off
				if absf(x) > 0.36 or absf(z) > 0.36:
					continue
				if (x < CX + 0.1 and z > CZ - 0.1) or (yool != null and layer == 0 and absf(x) < 0.15 and absf(z) < 0.12):
					continue
				out.append(Vector3(x + rng.randf_range(-0.02, 0.02), FLOOR_Y + 0.07 + layer * 0.2, z + rng.randf_range(-0.02, 0.02)))
	return out


func _yaw() -> float:
	var y := rng.randf_range(-1.3, 1.3)
	if rng.randf() < 0.2:
		y += PI
	return y


func fill(n: int) -> void:
	if pset() == "egg":
		_fill_flat(20)
		return
	var sp := _spots()
	var bottom := sp.slice(0, 21)
	var top := sp.slice(21)
	bottom.shuffle()
	top.shuffle()
	var order := bottom + top
	var pool := Plush.drop_pool(pset())
	var rares: Array = pool.filter(func(x: Dictionary) -> bool: return Plush.rare(x))
	var commons: Array = pool.filter(func(x: Dictionary) -> bool: return not Plush.rare(x))
	var eggs := pset() == "eggs"
	for i in mini(n, order.size()):
		var t := Plush.pick_fresh(rng, pset(), Save.data.owned, fresh_p())
		if (i == 22 or i == 23) and rares.size() > 0:
			if eggs:
				# a different 한정판 egg on top each time, one you do not have yet when there is one
				var fresh: Array = rares.filter(func(x: Dictionary) -> bool: return int(Save.data.owned.get(x.id, 0)) <= 0)
				var from: Array = fresh if not fresh.is_empty() else rares
				t = from[rng.randi() % from.size()]
			else:
				t = rares[0] if i == 22 else rares[rares.size() - 1]
		elif i >= 21 and Plush.rare(t) and not commons.is_empty():
			for k in 6:
				t = Plush.pick_fresh(rng, pset(), Save.data.owned, fresh_p())
				if not Plush.rare(t):
					break
			if Plush.rare(t):
				t = commons[rng.randi() % commons.size()]
		spawn(t, order[i], _yaw())


## Flat plushes (계란이) lie in low staggered layers with wider spacing.
func _fill_flat(n: int) -> void:
	var spots: Array = []
	for layer in 3:
		for gx in 4:
			for gz in 4:
				var x := -0.3 + gx * 0.2 + (0.1 if layer == 1 else 0.0)
				var z := -0.3 + gz * 0.2 + (0.1 if layer == 1 else 0.0)
				if absf(x) > 0.34 or absf(z) > 0.34 or (x < CX + 0.1 and z > CZ - 0.1):
					continue
				spots.append(Vector3(x + rng.randf_range(-0.015, 0.015), FLOOR_Y + 0.04 + layer * 0.075, z + rng.randf_range(-0.015, 0.015)))
	var t := Plush.in_set(pset())[0] as Dictionary
	for i in mini(n, spots.size()):
		var b := spawn(t, spots[i], rng.randf_range(-PI, PI))
		b.rotation.x = rng.randf_range(-0.12, 0.12)
		b.rotation.z = rng.randf_range(-0.12, 0.12)


## How often a refill brings plushes you do not have yet (the 302 eggs need it most).
func fresh_p() -> float:
	return 0.75 if pset() == "eggs" else 0.5


func pset() -> String:
	return th.get("set", "land")


func spawn(t: Dictionary, pos: Vector3, yaw: float) -> RigidBody3D:
	var b := Plush.make_body(t)
	plush_root.add_child(b)
	b.position = pos
	b.rotation = Vector3(rng.randf_range(-0.25, 0.25), yaw, rng.randf_range(-0.25, 0.25))
	plushes.append(b)
	return b


func restock() -> void:
	var need := 24 - plushes.size()
	if need <= 0:
		return
	say("점원이 인형을 채워 넣었어요", 3.5)
	Sfx.play("rustle")
	for i in need:
		var x := rng.randf_range(-0.3, 0.33)
		var z := rng.randf_range(-0.33, 0.3)
		if x < CX + 0.1 and z > CZ - 0.1:
			x = rng.randf_range(0.0, 0.33)
		spawn(Plush.pick_fresh(rng, pset(), Save.data.owned, fresh_p()), Vector3(x, 1.42 + (i % 3) * 0.06, z), _yaw())
		await get_tree().create_timer(0.18, false, true).timeout


func _decor_fill() -> void:
	var sp := _spots()
	for i in mini(20, sp.size()):
		var p: Vector3 = sp[i]
		if p.y > FLOOR_Y + 0.1:
			continue
		var t := Plush.pick(rng)
		var v := Plush.visual(t)
		add_child(v)
		v.position = Vector3(p.x, FLOOR_Y - Plush.bottom(t) + 0.002, p.z)
		v.rotation = Vector3(0, _yaw(), 0)
	var paper := Mk.box(self, Vector3(0.27, 0.19, 0.002), Vector3(0.06, 1.36, 0.4515), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, -3))
	paper.name = "Note"
	var l1 := Mk.label(self, "점검 중이에요", Vector3(0.06, 1.385, 0.453), 96, Color("#2b2723"), Mk.font_pen, 0.0006)
	l1.rotation_degrees = Vector3(0, 0, -3)
	l1.shaded = true
	var l2 := Mk.label(self, "옆 기계를 이용해 주세요", Vector3(0.06, 1.318, 0.453), 64, Color("#4a443d"), Mk.font_pen, 0.0006)
	l2.rotation_degrees = Vector3(0, 0, -3)
	l2.shaded = true
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.05, 0.018, 0.001), Vector3(0.06 + sx * 0.12, 1.45, 0.4535), Mk.glass(Color(0.95, 0.92, 0.8, 0.7)), Vector3(0, 0, sx * 30 - 3))
	led_msg.text = "점검 중"
	led_info.text = ""


# --- control -------------------------------------------------------------------

func start_play(lk: bool) -> void:
	if state != S.IDLE:
		return
	lucky = lk
	strength = 1.0 if lk else (rng.randf_range(0.42, 0.82) if today else rng.randf_range(0.25, 0.7))
	won_this = false
	time_left = PLAY_TIME
	_last_sec = -1
	last = {}
	_enter(S.PLAY)


func drop() -> void:
	if state != S.PLAY:
		return
	btn_press = 0.18
	Sfx.play("drop")
	_enter(S.DROP)


## 1.19.0: 운영진 태블릿에서 중지한 기계. 유리에 '점검 중' 판이 걸리고 코인을 넣을 수 없다.
var off := false
var _off_sign: Node3D


func set_off(v: bool) -> void:
	off = v
	if v and _off_sign == null:
		_off_sign = Node3D.new()
		_off_sign.position = Vector3(0, 1.28, 0.475)
		add_child(_off_sign)
		Mk.box(_off_sign, Vector3(0.36, 0.17, 0.006), Vector3.ZERO, Mk.mat(Color("#f4f2ea"), 0.6))
		Mk.box(_off_sign, Vector3(0.36, 0.03, 0.007), Vector3(0, 0.07, 0.0002), Mk.mat(Color("#c8372d"), 0.6))
		for sx in [-1.0, 1.0]:
			Mk.cyl(_off_sign, 0.016, 0.008, Vector3(sx * 0.15, 0.07, 0.004), Mk.mat(Color("#d7dade"), 0.3, 0.4), Vector3(90, 0, 0), -1.0, 14)
		var l := Mk.label(_off_sign, "점검 중", Vector3(0, -0.018, 0.0045), 90, Color("#2a2c2e"), Mk.font_b, 0.0009)
		l.shaded = true
	if _off_sign != null:
		_off_sign.visible = v


func say(text: String, dur := 3.0) -> void:
	msg_text = text
	msg_t = dur


func set_lamps(n: int) -> void:
	lamp_n = n
	var on := Mk.glow(Color("#ff7a3d"), 2.6)
	var off := Mk.mat(Color("#5a2a1e"), 0.4)
	for i in lamps.size():
		(lamps[i] as MeshInstance3D).material_override = on if i < n else off


func celebrate() -> void:
	celebrate_t = 3.0


func take_prizes() -> Array:
	var ids: Array = []
	for b in bin:
		if not is_instance_valid(b):
			continue
		var rb: RigidBody3D = b
		ids.append(rb.get_meta("type"))
		rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		rb.freeze = true
		rb.collision_layer = 0
		rb.collision_mask = 0
		var tw := create_tween()
		tw.tween_property(rb, "global_position", rb.global_position + global_basis.y * 0.05 + global_basis.z * 0.42, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(rb.queue_free)
	bin.clear()
	if ids.size() > 0:
		var fw := create_tween()
		fw.tween_property(flap, "rotation_degrees:x", -70.0, 0.15)
		fw.tween_interval(0.25)
		fw.tween_property(flap, "rotation_degrees:x", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return ids


## Practice prizes go back into the pile instead of out of the machine.
func return_prizes() -> Array:
	var ids: Array = []
	for b in bin:
		if not is_instance_valid(b):
			continue
		var rb: RigidBody3D = b
		ids.append(rb.get_meta("type"))
		rb.queue_free()
	bin.clear()
	if ids.size() > 0:
		Sfx.play("rustle")
		for i in ids.size():
			var x := rng.randf_range(0.0, 0.3)
			var z := rng.randf_range(-0.3, 0.1)
			spawn(Plush.by_id(ids[i]), Vector3(x, 1.42 + i * 0.06, z), _yaw())
	return ids


func pick_target() -> Vector3:
	var best := Vector3(0.05, 1.1, -0.05)
	var cands: Array = []
	for b in plushes:
		var c := to_local(_center(b))
		if absf(c.x) < 0.33 and absf(c.z) < 0.33 and not (c.x < CX + 0.05 and c.z > CZ - 0.05):
			cands.append(c)
	if cands.size() > 0:
		best = cands[rng.randi() % cands.size()]
	return best


func joy_point() -> Vector3:
	return joy_ball.global_position


func button_point() -> Vector3:
	return btn_cap.global_position


func coin_point() -> Vector3:
	return coin_node.global_position


func door_point() -> Vector3:
	return global_transform * DOOR


func coin_slot_point() -> Vector3:
	return coin_node.global_transform * Vector3(0, 0.0062, -0.012)


func panel_basis() -> Basis:
	return global_transform.basis * _pb()


# --- per frame -----------------------------------------------------------------

func led(coins: int, next_s: float) -> void:
	if decor:
		return
	var info := "연습 중 · 코인 안 써요" if practice else ("코인 ∞" if bool(Save.data.get("free", false)) else "코인 %d" % coins)
	if state == S.PLAY:
		info += "    남은 시간 %d초" % maxi(0, ceili(time_left))
	elif coins <= 0 and not practice:
		info += "    다음 코인까지 %d초" % ceili(next_s)
	if led_info.text != info:
		led_info.text = info
	var m := msg_text if msg_t > 0.0 else _idle_msg(coins)
	if led_msg.text != m:
		led_msg.text = m


func _idle_msg(coins: int) -> String:
	match state:
		S.IDLE:
			if practice:
				return "연습 모드예요. 코인 없이 해 봐요"
			if pset() == "eggs" and not Plush.egg_ltd.is_empty() and fmod(_time, 9.0) > 4.5:
				var d := Time.get_date_dict_from_unix_time(Plush.egg_ltd_end * 86400)
				return "한정판 에그 %d종 · %d월 %d일까지" % [Plush.egg_ltd.size(), int(d.month), int(d.day)]
			if today and coins > 0:
				return "오늘의 기계예요! 집게 힘이 조금 세요"
			return "코인을 넣어 주세요" if coins > 0 else "코인이 다시 생길 때까지 기다려요"
		S.PLAY:
			if practice:
				return "연습 중이에요. 뽑으면 기계에 돌려놓아요"
			return "행운 램프 덕분에 집게 힘이 세요" if lucky else "집게를 옮기고 내리기 버튼을 눌러요"
		S.DROP, S.CLOSE:
			return "집게가 내려가요"
		S.LIFT, S.RETURN:
			return "잡았다! 조금만 더" if held != null else "집게가 돌아가요"
	return ""


func _process(delta: float) -> void:
	_time += delta
	_bulb_t += delta
	var period := 0.07 if celebrate_t > 0.0 else 0.16
	if _bulb_t > period:
		_bulb_t = 0.0
		_bulb_i += 1
		_bulbs_update()
	if decor:
		return
	msg_t = maxf(0.0, msg_t - delta)
	celebrate_t = maxf(0.0, celebrate_t - delta)
	var tilt := Vector3(move_in.y * 0.35, 0, -move_in.x * 0.35)
	if state != S.PLAY:
		tilt = Vector3.ZERO
	joy_stick.rotation = joy_stick.rotation.lerp(tilt, minf(1.0, delta * 14.0))
	btn_press = maxf(0.0, btn_press - delta)
	btn_cap.position.y = 0.010 if btn_press > 0.0 else 0.016
	var blink := state == S.IDLE and fmod(_time, 1.0) < 0.5
	coin_led.material_override = Mk.glow(Color("#6cff5a"), 2.0) if blink else Mk.mat(Color("#1f3a1c"), 0.4)
	if lamp_n >= lamps.size():
		var lit := fmod(_time, 0.5) < 0.3 or state != S.IDLE
		for l in lamps:
			(l as MeshInstance3D).material_override = Mk.glow(Color("#ff7a3d"), 2.6) if lit else Mk.mat(Color("#5a2a1e"), 0.4)


func _bulbs_update() -> void:
	var on := Mk.glow(Color("#ffe2a8"), 3.0)
	var off := Mk.mat(Color("#6f6352"), 0.5)
	for i in bulbs.size():
		var lit := false
		if decor:
			lit = false
		elif celebrate_t > 0.0:
			lit = _bulb_i % 2 == 0
		elif state == S.IDLE:
			lit = (i + _bulb_i) % 3 == 0
		else:
			lit = (i + _bulb_i) % 6 != 0
		(bulbs[i] as MeshInstance3D).material_override = on if lit else off


func _enter(s: S) -> void:
	state = s
	st_t = 0.0
	match s:
		S.CLOSE:
			stopped = [false, false, false]
			touch = [null, null, null]
			_settle = -1.0
			_servo_on = false
		S.LIFT:
			lift_from = cable
			loose_to = angles.duplicate()
		S.RETURN:
			trip0 = -1.0
		S.RELEASE:
			_released = false


func _physics_process(dt: float) -> void:
	if decor:
		return
	st_t += dt
	if remote:
		_update_claw()
		return
	if scripted:
		_swing_step(Vector2.ZERO, dt)
		_update_claw()
		_carry()
		_sounds_scripted()
		return
	var prev_v := car_v
	match state:
		S.IDLE:
			_go(HOME, dt)
			_angles_to(CLOSED_A, 90.0, dt)
		S.PLAY:
			time_left -= dt
			car_v = car_v.move_toward(move_in.limit_length(1.0) * SPEED, 1.2 * dt)
			car += car_v * dt
			_clamp_car()
			var sec := ceili(time_left)
			if sec != _last_sec and sec <= 5 and sec > 0:
				_last_sec = sec
				Sfx.play("tick")
			if time_left <= 0.0:
				drop()
		S.DROP:
			car_v = car_v.move_toward(Vector2.ZERO, 1.5 * dt)
			car += car_v * dt
			_clamp_car()
			_angles_to(OPEN_A, 110.0, dt)
			cable = minf(L_MAX, cable + 0.2 * dt)
			if st_t > 0.25 and _landed():
				_enter(S.CLOSE)
		S.CLOSE:
			if st_t > 0.15:
				if not _servo_on:
					_servo_on = true
					Sfx.play("servo")
				var done := _close_step(dt)
				if done or st_t > 1.6:
					if _settle < 0.0:
						_settle = st_t
					if st_t - _settle > 0.25:
						_grab_eval()
						_enter(S.LIFT)
		S.LIFT:
			cable -= 0.16 * dt
			_loosen(dt)
			if held != null and plan_lift > 0.0 and lift_from - cable >= plan_lift:
				last.slip_at = "lift"
				_slip()
			if cable <= L_MIN:
				cable = L_MIN
				_top()
				_enter(S.RETURN)
		S.RETURN:
			_loosen(dt)
			if st_t > 0.35:
				if trip0 < 0.0:
					trip0 = car.distance_to(HOME)
				_go(HOME, dt)
				var prog := 1.0 - car.distance_to(HOME) / maxf(trip0, 0.001)
				if held != null and plan_tr >= 0.0 and prog >= plan_tr:
					last.slip_at = "trip"
					_slip()
				if car.distance_to(HOME) < 0.004 and car_v.length() < 0.01:
					_enter(S.RELEASE)
		S.RELEASE:
			if not _released:
				_released = true
				_drop_held()
			if st_t < 1.4:
				_angles_to(OPEN_A, 90.0, dt)
			else:
				_finish()
	_swing_step((car_v - prev_v) / dt, dt)
	_update_claw()
	_carry()
	_safety()
	_sounds()


func _clamp_car() -> void:
	if absf(car.x) > LIM:
		car.x = clampf(car.x, -LIM, LIM)
		car_v.x = 0.0
	if absf(car.y) > LIM:
		car.y = clampf(car.y, -LIM, LIM)
		car_v.y = 0.0


func _go(target: Vector2, dt: float) -> void:
	var d := target - car
	var dist := d.length()
	var want := Vector2.ZERO
	if dist > 0.0005:
		want = d / dist * minf(SPEED, dist * 2.2)
	car_v = car_v.move_toward(want, 0.8 * dt)
	car += car_v * dt
	if dist < 0.002 and car_v.length() < 0.02:
		car = target
		car_v = Vector2.ZERO
	_clamp_car()


func _angles_to(a: float, speed: float, dt: float) -> void:
	for i in 3:
		angles[i] = move_toward(angles[i], a, speed * dt)


func _loosen(dt: float) -> void:
	for i in 3:
		angles[i] = move_toward(angles[i], loose_to[i], 70.0 * dt)


func _swing_step(acc: Vector2, dt: float) -> void:
	var w2 := 9.8 / cable
	var damp := 6.0 if (state == S.DROP or state == S.CLOSE) else 1.6
	swing_v += (-w2 * swing - acc) * dt
	swing_v *= exp(-damp * dt)
	swing += swing_v * dt
	var lim := cable * 0.3
	if swing.length() > lim:
		swing = swing.normalized() * lim
		swing_v *= 0.5


func _pivot_local(i: int, a: float) -> Transform3D:
	return Transform3D((prong_base[i] as Basis) * Basis(Vector3.RIGHT, -deg_to_rad(a)), prong_pos[i])


func _update_claw() -> void:
	var top := Vector3(car.x, CAR_Y, car.y)
	var off := Vector3(swing.x, 0, swing.y)
	var hub := top + off - Vector3(0, sqrt(maxf(cable * cable - off.length_squared(), 0.000001)), 0)
	var up := (top - hub).normalized()
	var rot := Basis(Quaternion(Vector3.UP, up))
	claw_xf = Transform3D(rot, hub)
	claw_node.transform = claw_xf
	for i in 3:
		(prong_pivots[i] as Node3D).transform = _pivot_local(i, angles[i])
	var cb := hub + up * 0.055
	var cl := maxf(top.distance_to(cb), 0.001)
	cable_mi.transform = Transform3D(rot * Basis.from_scale(Vector3(1, cl, 1)), (top + cb) * 0.5)
	car_node.position = Vector3(car.x, CAR_Y + 0.018, car.y)
	beam_node.position = Vector3(0, RAIL_Y, car.y)
	var g := global_transform * hub
	claw_vel = (g - claw_prev) * float(Engine.physics_ticks_per_second)
	claw_prev = g


func _center(b: RigidBody3D) -> Vector3:
	return b.global_transform * (b.get_meta("gc") as Vector3)


func _landed() -> bool:
	if cable >= L_MAX:
		return true
	var ss := get_world_3d().direct_space_state
	var gxf := global_transform * claw_xf
	var up := gxf.basis.y.normalized()
	var o := gxf.origin
	var q := PhysicsRayQueryParameters3D.create(o, o - up * 0.045, 3)
	if not ss.intersect_ray(q).is_empty():
		return true
	var tips := 0
	for i in 3:
		var tp := gxf * (_pivot_local(i, angles[i]) * (PTS[3] as Vector3))
		var q2 := PhysicsRayQueryParameters3D.create(tp + Vector3(0, 0.01, 0), tp - Vector3(0, 0.006, 0), 2)
		if not ss.intersect_ray(q2).is_empty():
			tips += 1
	return tips >= 2


func _prong_hit(i: int, a: float) -> RigidBody3D:
	var ss := get_world_3d().direct_space_state
	var gxf := global_transform * claw_xf
	var pxf := gxf * _pivot_local(i, a)
	var axis_o := gxf.origin
	var dirw := (gxf.basis * (prong_dir[i] as Vector3)).normalized()
	for seg in prong_segs[i]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = seg[0]
		q.transform = pxf * (seg[1] as Transform3D)
		q.collision_mask = 2
		var hits := ss.intersect_shape(q, 6)
		var sp := q.transform.origin
		for h in hits:
			var b := h.collider as RigidBody3D
			if b == null or b == held or not plushes.has(b):
				continue
			if (_center(b) - axis_o).dot(dirw) < (sp - axis_o).dot(dirw) + 0.004:
				return b
	return null


func _close_step(dt: float) -> bool:
	var done := true
	for i in 3:
		if stopped[i]:
			continue
		var na: float = angles[i] - 60.0 * dt
		if na <= CLOSED_A:
			angles[i] = CLOSED_A
			stopped[i] = true
			continue
		var hit := _prong_hit(i, na)
		if hit != null:
			stopped[i] = true
			touch[i] = hit
		else:
			angles[i] = na
			done = false
	return done


func _grab_eval() -> void:
	var inv := (global_transform * claw_xf).affine_inverse()
	var tip_y := 0.0
	var tip_r := 0.0
	for i in 3:
		var tp: Vector3 = _pivot_local(i, angles[i]) * (PTS[3] as Vector3)
		tip_y += tp.y / 3.0
		tip_r += Vector2(tp.x, tp.z).length() / 3.0
	var best: RigidBody3D = null
	var bq := 0.0
	for b in plushes:
		var rb: RigidBody3D = b
		var lc: Vector3 = inv * _center(rb)
		var r: float = rb.get_meta("r")
		var d := Vector2(lc.x, lc.z).length()
		if d > 0.17:
			continue
		var n := 0
		for i in 3:
			if touch[i] == rb:
				n += 1
		var enclosed := d < tip_r + r * 0.4 and lc.y < 0.0 and lc.y > tip_y - r * 0.2
		var nf: float = [0.0, 0.4, 0.8, 1.0][n]
		if enclosed and n < 2:
			nf = maxf(nf, 0.55)
		if nf <= 0.0:
			continue
		var qc := clampf(1.0 - d / (r * 0.9 + 0.015), 0.0, 1.0)
		var qu := clampf(0.5 + (lc.y - tip_y) / r, 0.0, 1.0)
		var qq := (0.45 * qc + 0.55 * qu) * nf
		if qq > bq:
			bq = qq
			best = rb
	last = {"q": snappedf(bq, 0.01), "grab": false, "hold": 0.0, "slip": "", "lucky": lucky, "str": snappedf(strength, 0.01)}
	if best != null and bq >= 0.22:
		_attach(best, bq)


func _attach(b: RigidBody3D, q: float) -> void:
	held = b
	b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	b.sleeping = false
	b.can_sleep = false
	b.freeze = true
	held_rel = (global_transform * claw_xf).affine_inverse() * b.global_transform
	var mf := sqrt(b.mass / 0.14)
	var hold := clampf(strength * (0.35 + 0.8 * q) / mf, 0.0, 1.0)
	plan_lift = -1.0
	plan_top = false
	plan_tr = -1.0
	last.grab = true
	last.hold = snappedf(hold, 0.01)
	last.type = b.get_meta("type")
	if lucky and q >= 0.3:
		return
	if hold < 0.18:
		plan_lift = rng.randf_range(0.02, 0.07)
		last.slip = "lift"
	elif rng.randf() > clampf(0.2 + hold, 0.0, 0.97):
		plan_top = true
		last.slip = "top"
	elif rng.randf() > clampf(0.45 + hold * 0.7, 0.0, 0.99):
		plan_tr = rng.randf_range(0.15, 0.9)
		last.slip = "trip"


## The cushion that says who made the game. It hides under the plush pile until the intro lifts it.
func _make_yool() -> void:
	yool = AnimatableBody3D.new()
	yool.sync_to_physics = false
	yool.collision_layer = 1
	yool.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.2, 0.09, 0.08)
	cs.shape = bs
	yool.add_child(cs)
	var vis := Node3D.new()
	yool.add_child(vis)
	# a small pillow plush: two puffed faces sewn together with piping all round, pointed corners,
	# a cloth tag in the side seam and the maker's name stitched on the front
	var pw := 0.21
	var ph := 0.1
	var pt := 0.084
	Mk.part(vis, Mk.pillow_mesh(pw, ph, pt), Vector3.ZERO, Mk.fabric(Color("#f7f0e3")))
	var seam: Array = []
	for k in 48:
		var a := k / 48.0 * 4.0
		var u := 0.0
		var v := 0.0
		if a < 1.0:
			u = -1.0 + 2.0 * a
			v = -1.0
		elif a < 2.0:
			u = 1.0
			v = -1.0 + 2.0 * (a - 1.0)
		elif a < 3.0:
			u = 1.0 - 2.0 * (a - 2.0)
			v = 1.0
		else:
			u = -1.0
			v = 1.0 - 2.0 * (a - 3.0)
		seam.append(Mk.pillow_pt(pw, ph, pt, u * 0.985, v * 0.97, 0.0))
	Mk.tube(vis, seam, 0.0042, Mk.fabric(Color("#dcc8a8")), true)
	Mk.box(vis, Vector3(0.024, 0.03, 0.0016), Vector3(0.113, -0.022, 0), Mk.mat(Color("#f4f3ee"), 0.8), Vector3(0, 0, -12))
	Mk.box(vis, Vector3(0.012, 0.003, 0.0018), Vector3(0.115, -0.018, 0), Mk.mat(Color("#c8323d"), 0.7), Vector3(0, 0, -12))
	for sx in [-1.0, 1.0]:
		Mk.sph(vis, 0.006, Vector3(sx * 0.055, -0.026, pt * 0.5 - 0.002), Mk.fabric(Color("#f2b8c0")), Vector3(1.3, 0.8, 0.3), 10)
	Mk.merge(vis)
	var l := Mk.label(yool, "YOOL 제작", Vector3(0, 0.006, pt * 0.5 + 0.0012), 60, Color("#c8323d"), Mk.dot_b, 0.0005)
	l.shaded = true
	plush_root.add_child(yool)
	yool.position = Vector3(0, FLOOR_Y + 0.047, 0.02)


func set_all_angles(a: float) -> void:
	for i in 3:
		angles[i] = a


func grab_yool() -> void:
	if yool == null:
		return
	yool_held = true
	yool_rel = (global_transform * claw_xf).affine_inverse() * yool.global_transform


func drop_yool() -> void:
	if yool != null:
		yool.queue_free()
	yool = null
	yool_held = false


## Puts the claw back in its parking spot after the intro.
func park() -> void:
	scripted = false
	car = HOME
	car_v = Vector2.ZERO
	cable = L_MIN
	swing = Vector2.ZERO
	swing_v = Vector2.ZERO
	set_all_angles(CLOSED_A)
	_enter(S.IDLE)
	_update_claw()


func _sounds_scripted() -> void:
	Sfx.loop("motor", 0.0)
	Sfx.loop("whir", 0.4 if absf(cable - _cable_prev) > 0.0002 else 0.0, 1.15 if cable < _cable_prev else 1.0)
	_cable_prev = cable


var _cable_prev := L_MIN


func _carry() -> void:
	if yool_held and yool != null:
		yool.global_transform = global_transform * claw_xf * yool_rel
	if held == null:
		return
	if not is_instance_valid(held):
		held = null
		return
	held.global_transform = global_transform * claw_xf * held_rel


func _slip() -> void:
	if held == null:
		return
	var b := held
	held = null
	b.freeze = false
	b.can_sleep = true
	b.sleeping = false
	b.linear_velocity = claw_vel + Vector3(rng.randf_range(-0.04, 0.04), -0.05, rng.randf_range(-0.04, 0.04))
	b.angular_velocity = Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-2.0, 2.0))
	for i in 3:
		loose_to[i] = minf(OPEN_A, float(angles[i]) + 16.0)
	Sfx.play("rustle", -4.0)


func _top() -> void:
	Sfx.play("clunk", -3.0)
	if plan_top:
		last.slip_at = "top"
		_slip()
	elif held == null:
		for i in 3:
			loose_to[i] = minf(OPEN_A, float(angles[i]) + (1.0 - strength) * 12.0)


func _drop_held() -> void:
	if held == null:
		return
	var b := held
	held = null
	b.freeze = false
	b.can_sleep = true
	b.sleeping = false
	b.linear_velocity = Vector3(0, -0.15, 0) + claw_vel * 0.3


func _finish() -> void:
	_enter(S.IDLE)
	var w := won_this
	won_this = false
	last.win = w
	play_done.emit(w)
	if plushes.size() < 14:
		restock()


func _safety() -> void:
	for b in plushes:
		var rb: RigidBody3D = b
		if rb.freeze:
			continue
		var v := rb.linear_velocity
		if v.length() > 2.2:
			rb.linear_velocity = v.normalized() * 2.2
		var p := to_local(rb.global_position)
		if p.y < 0.6 or p.y > 1.75 or absf(p.x) > 0.5 or absf(p.z) > 0.5:
			rb.global_position = global_position + Vector3(0.1, 1.45, -0.1)
			rb.linear_velocity = Vector3.ZERO


func _sounds() -> void:
	var mv := clampf(car_v.length() / SPEED, 0.0, 1.0)
	Sfx.loop("motor", mv * 0.35, 0.9 + mv * 0.2)
	var wh := 0.0
	if state == S.DROP:
		wh = 0.4
	elif state == S.LIFT:
		wh = 0.45
	Sfx.loop("whir", wh, 1.15 if state == S.LIFT else 1.0)


func _on_chute(body: Node) -> void:
	if not (body is RigidBody3D) or not body.has_meta("type"):
		return
	if body.get_meta("won", false):
		return
	body.set_meta("won", true)
	plushes.erase(body)
	if body == held:
		held = null
	if state != S.IDLE:
		won_this = true
	celebrate_t = 3.0
	won.emit(body)


func _on_bin(body: Node) -> void:
	if not (body is RigidBody3D) or not body.has_meta("type"):
		return
	if not body.get_meta("won", false):
		_on_chute(body)
	if not bin.has(body):
		bin.append(body)
		landed.emit(body)
