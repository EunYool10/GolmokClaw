extends Node3D
## 1.28.0: 부조종실을 채우는 장비. 조명 · 음향 · 카메라 · 녹화 책상, 조정실 등과 블라인드, 스톱워치, 전원 순차 제어기,
## 시험 신호기, 무대 모형, 큐 판, 커피. 모두 실제로 움직인다.
## 쓰는 곳의 이름은 "fx:bgear:<할 일>:<대상>" (Floors.fx → fx_prompt · fx_use). 좌표는 문화회관(Auditorium.O) 기준.

const Aud := preload("res://scripts/auditorium.gd")
const O: Vector3 = Aud.O
const Y: float = Aud.M
const BF: float = Aud.BF
const INK := Color("#e9eef2")
const AMBER := Color("#f0a030")
const GREEN := Color("#3ddc6a")
const RED := Color("#ff4a3d")
const BLUE := Color("#4f9df0")

const ROOM_LV := [1.0, 0.55, 0.18]
const ROOM_NAMES := ["밝게", "은은하게", "공연 중 어둡게"]
const REC_DT := 0.25
const REC_MAX := 60
const BARS := [Color("#bfbfbf"), Color("#bfbf00"), Color("#00bfbf"), Color("#00bf00"), Color("#bf00bf"), Color("#bf0000"), Color("#0000bf")]

const Room := preload("res://scripts/booth_room.gd")

var a: Node3D
var fl: Node3D
var bk: Node3D
var room: Node3D

## 가까이 있을 때만 보이는 것 (단추 · 불 · 글씨)
var dyn: Node3D
## 움직이지 않는 것은 모아 한 번에 그린다
var _base: Node3D
var _leds := {}          # 이름 → 재질
var _keys := {}          # 이름 → 눌리는 키
var _bars_lv: Array = [] # [막대, 조명 이름, 가운데 z]
var _faders: Array = []  # [손잡이, 가운데 z, "lv" | "ch", 이름]
var _meters: Array = []  # [막대, 채널]
var _slow := 0.0
var _t := 0.0

var room_lv := 0
var _room_e: Array = []
var _led_e := 1.0

var blind := 0.0
var blind_to := 0.0
var _blinds: Array = []
var _rolls: Array = []

var sw_on := false
var sw_t := 0.0
var _sw_l: Label3D

var _tally_t := 0.0

## 전원: 앞 모니터, 벽 모니터, 책상 모니터
var power := [true, true, true]
var _offs := [[], [], []]
var _seq := [0, 0, 0]

var bars_t := 0.0
var _bars: Control

var rec := false
var play := false
var frames: Array[Image] = []
var stills: Array[Image] = []
var show_still := -1
var _rec_t := 0.0
var _at := 0
var _shown: ImageTexture
var _rec_m: StandardMaterial3D

const CAPS := [["곧 시작", "잠시 뒤 공연을 시작합니다"], ["휴대폰", "휴대폰을 꺼 주세요"], ["쉬는 시간", "지금은 쉬는 시간입니다"], ["인사", "함께해 주셔서 고맙습니다"], ["이름", "골목 문화회관 대강당"], ["비상구", "비상구는 양옆과 뒤에 있습니다"]]
var cap := -1
var _caps: Control
var _call_m: StandardMaterial3D

var board := 0
var _board_h: Label3D
var _board_l: Label3D

## 커피: 0 비었음, 1 내리는 중, 2 나옴
var coffee := 0
var _coffee_t := 0.0
var _cup: Node3D

var _model_l: Array = []
var _model_pin: MeshInstance3D
var _model_pm: StandardMaterial3D
var _model_floor: StandardMaterial3D


func build() -> void:
	fl.fx["bgear"] = self
	dyn = Node3D.new()
	add_child(dyn)
	var r := Node3D.new()
	add_child(r)
	_base = r
	for l: OmniLight3D in a.booth_l:
		_room_e.append(l.light_energy)
	_led_e = (a.booth_led as StandardMaterial3D).emission_energy_multiplier
	_light_desk(r)
	_sound_desk(r)
	_cam_desk(r)
	_rec_desk(r)
	_cap_desk(r)
	_call_desk(r)
	_mk_blinds(r)
	_wall_panels(r)
	_signal_cart(r)
	_stage_model(r)
	_whiteboard(r)
	_corners(r)
	room = Room.new()
	room.a = a
	room.fl = fl
	room.bk = bk
	add_child(room)
	room.build()
	_power_covers()
	for k in 4:
		var rd: Dictionary = a.crew.rigs[k]
		var at: Vector3 = (rd.at as Vector3) + Vector3(0, 0.75, float(rd.back) + 0.02)
		fl._usable("fx:bgear:op:%d" % k, Vector3(0.62, 1.2, 0.6), O + at)
	Mk.merge(r)
	_refresh()


# --- 부품 ---------------------------------------------------------------------------------------------

## 책상 하나: 상판, 서랍 둘, 가림판, 조작면, 뒤쪽 모니터, 의자. 앞이 -z (운영자는 +z 쪽). at은 책상 가운데 바닥
func _desk(r: Node3D, at: Vector3, w: float, title: String, screen: Material, sw := 0.66) -> void:
	var blk := Mk.mat(Color("#1c1e22"), 0.45)
	var steel := Mk.mat(Color("#2b2e33"), 0.45, 0.5)
	var d := 0.72
	Mk.soft(r, Vector3(w, 0.045, d), at + Vector3(0, 0.765, 0), bk.hpl, 0.01)
	Mk.soft(r, Vector3(w, 0.05, 0.07), at + Vector3(0, 0.775, d / 2.0 + 0.01), Mk.mat(Color("#1d1e21"), 0.45), 0.02)
	Mk.box(r, Vector3(w - 0.1, 0.6, 0.02), at + Vector3(0, 0.44, -d / 2.0 + 0.04), steel)
	for sx: float in [-1.0, 1.0]:
		var c := at + Vector3(sx * (w / 2.0 - 0.2), 0, 0.0)
		Mk.soft(r, Vector3(0.36, 0.7, 0.6), c + Vector3(0, 0.38, 0), Mk.mat(Color("#4a4e54"), 0.5, 0.3), 0.012)
		for k in 3:
			Mk.box(r, Vector3(0.32, 0.19, 0.012), c + Vector3(0, 0.17 + k * 0.21, 0.303), Mk.mat(Color("#5c6168"), 0.5, 0.3))
			Mk.box(r, Vector3(0.13, 0.014, 0.02), c + Vector3(0, 0.235 + k * 0.21, 0.315), bk.ss)
	_console(r, at, w, title)
	# 모니터와 받침
	var mw := sw + 0.05
	var mh := sw * 0.5625 + 0.05
	Mk.box(r, Vector3(0.22, 0.014, 0.1), at + Vector3(0, 0.794, -0.27), steel)
	Mk.cyl(r, 0.018, 0.3, at + Vector3(0, 0.94, -0.3), steel, Vector3.ZERO, -1.0, 10)
	var my := 0.98 + mh / 2.0
	Mk.soft(r, Vector3(mw, mh, 0.035), at + Vector3(0, my, -0.27), blk, 0.01)
	a._screen(dyn, Vector2(sw, sw * 0.5625), at + Vector3(0, my, -0.249), screen)
	_off_quad(2, Vector2(sw, sw * 0.5625), at + Vector3(0, my, -0.246), 0.0)
	bk._txt(dyn, title, at + Vector3(0, 0.945, -0.249), 0.3, 0.045, INK, null, false)
	a._blk(Vector3(w, 0.8, d), at + Vector3(0, 0.4, 0))
	a._task_chair(r, at + Vector3(0, 0, 1.0), 0.0)
	a._sit(at + Vector3(0, 0, 1.0), 0.0, at + Vector3(0.55, 0, 1.15))


func _off_quad(g: int, size: Vector2, at: Vector3, yaw: float, tilt := 0.0) -> void:
	var q := QuadMesh.new()
	q.size = size
	var mi := Mk.part(dyn if g == 2 else self, q, at, Mk.mat(Color("#08090a"), 0.25), Vector3(tilt, yaw, 0)) as MeshInstance3D
	mi.visible = false
	(_offs[g] as Array).append(mi)


## 1.29.0: 조작 콘솔 몸통. 앞 팔걸이, 옆 나무 판, 조작면 (나사 · 통풍 · 단자), 뒤로 세운 단자 판, 목이 휘는 작은 등
func _console(r: Node3D, at: Vector3, w: float, title: String) -> void:
	var cw := w - 0.14
	var shell := Mk.mat(Color("#2a2d31"), 0.72, 0.15)
	var deck := Mk.mat(Color("#1d1f23"), 0.74, 0.1)
	var line := Mk.mat(Color("#4a4f55"), 0.8)
	var ss: Material = bk.ss
	Mk.soft(r, Vector3(cw, 0.035, 0.5), at + Vector3(0, 0.805, 0.06), shell, 0.008)
	Mk.box(r, Vector3(cw - 0.05, 0.002, 0.462), at + Vector3(0, 0.8235, 0.062), deck)
	Mk.soft(r, Vector3(cw, 0.034, 0.045), at + Vector3(0, 0.806, 0.325), Mk.mat(Color("#141517"), 0.85), 0.014)
	for sx: float in [-1.0, 1.0]:
		Mk.soft(r, Vector3(0.026, 0.068, 0.55), at + Vector3(sx * (cw / 2.0 + 0.008), 0.818, 0.07), bk.walnut, 0.008)
		for sz: float in [-0.145, 0.27]:
			Mk.cyl(r, 0.006, 0.003, at + Vector3(sx * (cw / 2.0 - 0.013), 0.8245, sz), ss, Vector3.ZERO, -1.0, 12)
			Mk.box(r, Vector3(0.009, 0.001, 0.0015), at + Vector3(sx * (cw / 2.0 - 0.013), 0.8264, sz), deck, Vector3(0, 40, 0))
	# 뒤에 세운 단자 판: 이름, 숨구멍, 단자 줄과 꽂힌 선
	var bz := -0.212
	Mk.soft(r, Vector3(cw, 0.075, 0.03), at + Vector3(0, 0.845, bz), shell, 0.006)
	Mk.box(r, Vector3(cw - 0.02, 0.004, 0.002), at + Vector3(0, 0.877, bz + 0.0155), Mk.glow(Color("#3a6ea8"), 0.9))
	for i in 7:
		var jx := -cw / 2.0 + 0.1 + i * 0.036
		Mk.cyl(r, 0.0105, 0.006, at + Vector3(jx, 0.853, bz + 0.016), ss, Vector3(90, 0, 0), -1.0, 14)
		Mk.cyl(r, 0.006, 0.007, at + Vector3(jx, 0.853, bz + 0.0165), deck, Vector3(90, 0, 0), -1.0, 10)
	for i in 14:
		Mk.box(r, Vector3(0.012, 0.026, 0.002), at + Vector3(cw / 2.0 - 0.1 - i * 0.02, 0.852, bz + 0.0155), deck)
	for e: Array in [[-0.3, 0.05], [-0.36, 0.12]]:
		Mk.tube(r, [at + Vector3(-cw / 2.0 + 0.172 + float(e[1]), 0.853, bz - 0.014), at + Vector3(-cw / 2.0 + 0.19 + float(e[1]), 0.845, bz - 0.06), at + Vector3(-cw / 2.0 + 0.2, 0.792, -0.335), at + Vector3(-cw / 2.0 + 0.2, 0.6, -0.375)], 0.005, Mk.mat(Color("#121314"), 0.7))
	# 휘는 등
	var gx := cw / 2.0 - 0.06
	Mk.cyl(r, 0.012, 0.02, at + Vector3(gx, 0.888, bz), ss, Vector3.ZERO, -1.0, 14)
	Mk.tube(r, [at + Vector3(gx, 0.89, bz), at + Vector3(gx, 1.04, bz + 0.005), at + Vector3(gx - 0.01, 1.14, bz + 0.05), at + Vector3(gx - 0.02, 1.15, bz + 0.13)], 0.0045, Mk.mat(Color("#17181a"), 0.6))
	Mk.cyl(r, 0.009, 0.1, at + Vector3(gx - 0.024, 1.142, bz + 0.17), Mk.mat(Color("#17181a"), 0.5), Vector3(82, 0, 0), -1.0, 14)
	Mk.box(r, Vector3(0.008, 0.002, 0.08), at + Vector3(gx - 0.024, 1.1325, bz + 0.17), Mk.glow(Color("#ffe3b8"), 1.3))
	# 모니터 양옆의 작은 스피커, 메모지와 펜
	if w > 2.3:
		for sx: float in [-1.0, 1.0]:
			var sp := at + Vector3(sx * 0.62, 0.79, -0.285)
			Mk.soft(r, Vector3(0.13, 0.21, 0.12), sp + Vector3(0, 0.105, 0), Mk.mat(Color("#1b1c1f"), 0.7), 0.01)
			Mk.cyl(r, 0.045, 0.004, sp + Vector3(0, 0.072, 0.0615), Mk.mat(Color("#34373b"), 0.85), Vector3(90, 0, 0), -1.0, 22)
			Mk.cyl(r, 0.018, 0.006, sp + Vector3(0, 0.072, 0.063), Mk.mat(Color("#55595e"), 0.6), Vector3(90, 0, 0), 0.012, 16)
			Mk.cyl(r, 0.018, 0.005, sp + Vector3(0, 0.157, 0.062), Mk.mat(Color("#6a6f75"), 0.5, 0.4), Vector3(90, 0, 0), -1.0, 18)
	else:
		Mk.box(r, Vector3(0.12, 0.014, 0.1), at + Vector3(0.62, 0.795, -0.3), Mk.mat(Color("#f2e6a0"), 0.9), Vector3(0, 8, 0))
		Mk.cyl(r, 0.004, 0.13, at + Vector3(0.63, 0.806, -0.3), Mk.mat(Color("#2b55a0"), 0.5), Vector3(0, 20, 90), -1.0, 8)


## 조작 칸 하나: 인쇄한 칸 테, 위에 이름, 아래에 불 들어오는 키 (검은 홈, 둥근 뚜껑). at은 칸 윗면 가운데. 키 색은 켜짐에 따라 바뀐다
func _btn(id: String, at: Vector3, s: Vector2, label: String, col: Color) -> void:
	var line := Mk.mat(Color("#474c52"), 0.8)
	var ix := s.x - 0.014
	var iz := s.y - 0.014
	for sz: float in [-1.0, 1.0]:
		Mk.box(_base, Vector3(ix, 0.001, 0.0016), at + Vector3(0, 0.0001, sz * iz / 2.0), line)
	for sx: float in [-1.0, 1.0]:
		Mk.box(_base, Vector3(0.0016, 0.001, iz), at + Vector3(sx * ix / 2.0, 0.0001, 0), line)
	var lh := clampf(s.y * 0.2, 0.026, 0.036)
	var kz := clampf(s.y - lh - 0.055, 0.044, 0.11)
	var kx := clampf(s.x - 0.09, 0.09, kz * 1.7)
	var kc := Vector3(0, 0, iz / 2.0 - 0.012 - kz / 2.0)
	Mk.soft(_base, Vector3(kx + 0.014, 0.006, kz + 0.014), at + kc + Vector3(0, 0.002, 0), Mk.mat(Color("#08090a"), 0.7), 0.003)
	var k := Node3D.new()
	k.position = at + kc + Vector3(0, 0.0085, 0)
	dyn.add_child(k)
	var m := StandardMaterial3D.new()
	m.roughness = 0.5
	m.set_meta("col", col)
	m.set_meta("key", true)
	Mk.soft(k, Vector3(kx, 0.011, kz), Vector3.ZERO, m, 0.005)
	_leds[id] = m
	_keys[id] = k
	var l: Label3D = bk._txt(dyn, label, at + Vector3(0, 0.0012, -iz / 2.0 + 0.006 + lh / 2.0), ix - 0.016, lh, INK, null, false)
	l.rotation_degrees.x = -90.0
	fl._usable("fx:bgear:" + id, Vector3(s.x - 0.005, 0.1, s.y - 0.005), O + at + Vector3(0, 0.03, 0))


## 페이더 줄 하나: 위에 글씨 창과 돌림 손잡이 둘, 눈금과 홈, 옆의 막대 불, 가운데가 잘록한 손잡이 (지금 값 자리로 움직인다)
func _fader(id: String, at: Vector3, label: String, kind: String, key: String, cap: Color) -> void:
	var dark := Mk.mat(Color("#050505"), 0.6)
	var tick := Mk.mat(Color("#9aa2aa"), 0.8)
	Mk.box(_base, Vector3(0.0016, 0.001, 0.42), at + Vector3(0.088, 0.0001, 0.02), Mk.mat(Color("#474c52"), 0.8))
	Mk.soft(_base, Vector3(0.018, 0.003, 0.272), at + Vector3(0, 0.0004, 0), Mk.mat(Color("#3a3e43"), 0.5, 0.5), 0.001)
	Mk.box(_base, Vector3(0.006, 0.0012, 0.262), at + Vector3(0, 0.0022, 0), dark)
	for i in 11:
		var big := i % 5 == 0
		for sx: float in [-1.0, 1.0]:
			Mk.box(_base, Vector3(0.014 if big else 0.008, 0.001, 0.0018), at + Vector3(sx * (0.021 if big else 0.018), 0.0002, 0.12 - i * 0.024), tick)
	# 글씨 창 (이름)
	Mk.box(_base, Vector3(0.15, 0.004, 0.038), at + Vector3(0, 0.001, 0.172), Mk.mat(Color("#0a0c0e"), 0.4))
	var l: Label3D = bk._txt(dyn, label, at + Vector3(0, 0.0036, 0.172), 0.13, 0.026, Color("#9fd6ff") if kind == "lv" else Color("#a9f0b8"), null, false)
	l.rotation_degrees.x = -90.0
	# 막대 불 (값만큼 켜진다)
	Mk.box(_base, Vector3(0.012, 0.002, 0.25), at + Vector3(0.052, 0.0006, 0), dark)
	if kind == "lv":
		var bar := Mk.box(dyn, Vector3(0.007, 0.002, 1.0), at + Vector3(0.052, 0.0022, 0), Mk.glow(AMBER, 1.3)) as MeshInstance3D
		_bars_lv.append([bar, key, at.z])
	var k := Node3D.new()
	k.position = at + Vector3(0, 0.014, 0)
	dyn.add_child(k)
	var cm := Mk.mat(cap, 0.6)
	Mk.box(k, Vector3(0.008, 0.02, 0.012), Vector3(0, -0.006, 0), Mk.mat(Color("#8d9297"), 0.4, 0.7))
	Mk.soft(k, Vector3(0.036, 0.009, 0.066), Vector3(0, 0.004, 0), cm, 0.003)
	for sz: float in [-1.0, 1.0]:
		Mk.soft(k, Vector3(0.033, 0.013, 0.022), Vector3(0, 0.0115, sz * 0.0205), cm, 0.005, Vector3(sz * 14.0, 0, 0))
		for q in 3:
			Mk.box(k, Vector3(0.03, 0.0008, 0.001), Vector3(0, 0.0186, sz * (0.014 + q * 0.005)), Mk.mat(cap.darkened(0.45), 0.8), Vector3(sz * 14.0, 0, 0))
	Mk.box(k, Vector3(0.0365, 0.002, 0.003), Vector3(0, 0.0095, 0), Mk.mat(Color("#101214") if cap.v > 0.5 and cap.s < 0.3 else Color("#f4f4f0"), 0.6))
	_faders.append([k, at.z, kind, key])
	fl._usable("fx:bgear:" + id, Vector3(0.17, 0.1, 0.36), O + at + Vector3(0, 0.03, 0.01))


## 벽 단추 (벽에 붙인 노드 k 안): 강철 테 안의 불 들어오는 네모 단추, 위에 이름. at은 벽면에서 앞으로 나온 자리
func _wbtn(k: Node3D, id: String, at: Vector3, s: Vector2, label: String, col: Color) -> void:
	var lh := clampf(s.y * 0.3, 0.03, 0.045)
	var kh := s.y - lh - 0.03
	var kw := minf(s.x - 0.08, kh * 2.2)
	var kc := at + Vector3(0, -s.y / 2.0 + 0.01 + kh / 2.0, 0)
	Mk.soft(k, Vector3(kw + 0.02, kh + 0.016, 0.014), kc - Vector3(0, 0, 0.004), bk.ss, 0.004)
	var c := Node3D.new()
	c.position = kc + Vector3(0, 0, 0.008)
	k.add_child(c)
	var m := StandardMaterial3D.new()
	m.roughness = 0.5
	m.set_meta("col", col)
	m.set_meta("key", true)
	Mk.soft(c, Vector3(kw, kh - 0.004, 0.016), Vector3.ZERO, m, 0.005)
	_leds[id] = m
	_keys[id] = c
	bk._txt(k, label, at + Vector3(0, s.y / 2.0 - 0.006 - lh / 2.0, -0.0035), s.x - 0.03, lh, INK, null, false)
	var w := Mk.world_of(k)
	fl._usable("fx:bgear:" + id, Vector3(s.x - 0.005, s.y - 0.005, 0.12), w * (at + Vector3(0, 0, 0.03)), rad_to_deg(w.basis.get_euler().y))


## 불 들어오는 키: 꺼지면 색이 비치는 짙은 뚜껑, 켜지면 그 색으로 빛난다
static func _key_lamp(m: StandardMaterial3D, on: bool, c: Color) -> void:
	m.albedo_color = c if on else Color("#868d94").lerp(c, 0.32)
	m.emission_enabled = on
	m.emission = c
	m.emission_energy_multiplier = 1.3


## 누르면 키가 들어갔다 나온다
func _tap(id: String) -> void:
	var k: Node3D = _keys.get(id)
	if k == null:
		return
	var wall := not (k.get_parent() == dyn)
	var p0: Vector3 = k.get_meta("p0", k.position)
	k.set_meta("p0", p0)
	k.position = p0
	var t := create_tween()
	t.tween_property(k, "position", p0 - (Vector3(0, 0, 0.007) if wall else Vector3(0, 0.007, 0)), 0.045)
	t.tween_property(k, "position", p0, 0.12)


# --- 책상 넷 ------------------------------------------------------------------------------------------

func _light_desk(r: Node3D) -> void:
	var at := Vector3(-3.0, Y, 14.15)
	_desk(r, at, 2.6, "조명", a._live[0])
	var t := at + Vector3(0, 0.825, 0.06)
	for i in 6:
		_fader("lv:%d" % i, t + Vector3(-1.1 + i * 0.19, 0, -0.02), ["객석 등", "앞 조명", "무대", "핀", "배경", "전체"][i], "lv", Aud.LV_KEYS[i], Color("#d8d8d4") if i < 5 else Color("#c8323d"))
	_btn("q:1", t + Vector3(0.35, 0, 0.1), Vector2(0.34, 0.22), "GO 다음 큐", GREEN)
	_btn("q:-1", t + Vector3(0.35, 0, -0.12), Vector2(0.34, 0.16), "앞 큐로", AMBER)
	_btn("bo:0", t + Vector3(0.68, 0, 0.1), Vector2(0.26, 0.22), "암전", RED)
	_btn("fx:0", t + Vector3(0.68, 0, -0.12), Vector2(0.26, 0.16), "효과 조명", BLUE)
	_btn("cyc:0", t + Vector3(0.98, 0, 0.1), Vector2(0.28, 0.22), "배경 색", BLUE)
	_btn("pin:0", t + Vector3(0.98, 0, -0.12), Vector2(0.28, 0.16), "핀 자리", AMBER)


func _sound_desk(r: Node3D) -> void:
	var at := Vector3(3.0, Y, 14.15)
	_desk(r, at, 2.6, "음향", a._live[1])
	var t := at + Vector3(0, 0.825, 0.06)
	for i in 4:
		var x := -1.06 + i * 0.25
		_fader("ch:%d" % i, t + Vector3(x, 0, -0.02), ["안내", "음악", "효과음", "메인"][i], "ch", Aud.CH[i], Color("#d8d8d4") if i < 3 else Color("#c8323d"))
		var bar := Mk.box(dyn, Vector3(0.007, 0.002, 1.0), t + Vector3(x + 0.052, 0.0022, 0.1), Mk.glow(GREEN, 1.4)) as MeshInstance3D
		_meters.append([bar, Aud.CH[i], t.z + 0.12])
	_btn("bgm:0", t + Vector3(0.08, 0, 0.1), Vector2(0.28, 0.2), "음악", GREEN)
	_btn("next:0", t + Vector3(0.08, 0, -0.12), Vector2(0.28, 0.18), "다음 곡", BLUE)
	var nm := ["시작 안내", "휴대폰", "쉬는 시간", "공연 끝", "소강당"]
	for i in 5:
		_btn("ann:%d" % i, t + Vector3(0.38 + (i % 3) * 0.29, 0, -0.12 + int(i / 3.0) * 0.22), Vector2(0.28, 0.18), nm[i], AMBER)
	_btn("annstop:0", t + Vector3(0.96, 0, 0.1), Vector2(0.28, 0.18), "안내 멈춤", RED)


func _cam_desk(r: Node3D) -> void:
	var at := Vector3(-7.72, Y, 13.15)
	_desk(r, at, 1.9, "카메라", a._sel_m, 0.8)
	var t := at + Vector3(0, 0.825, 0.06)
	var nm := ["전체", "가운데", "왼쪽", "오른쪽", "무대 앞", "객석"]
	for i in 6:
		_btn("pre:%d" % i, t + Vector3(-0.72 + i * 0.285, 0, -0.1), Vector2(0.27, 0.18), nm[i], BLUE)
	_btn("cam:-1", t + Vector3(-0.72, 0, 0.11), Vector2(0.27, 0.2), "앞 카메라", AMBER)
	_btn("cam:1", t + Vector3(-0.435, 0, 0.11), Vector2(0.27, 0.2), "다음 카메라", AMBER)
	_btn("home:0", t + Vector3(-0.15, 0, 0.11), Vector2(0.27, 0.2), "처음 자리", BLUE)
	_btn("pvw:0", t + Vector3(0.21, 0, 0.11), Vector2(0.4, 0.2), "PVW로", GREEN)
	_btn("pgm:0", t + Vector3(0.64, 0, 0.11), Vector2(0.4, 0.2), "PGM으로", RED)


func _rec_desk(r: Node3D) -> void:
	_rec_m = a._page(Vector2i(640, 360), _pg_rec)
	var at := Vector3(7.72, Y, 13.15)
	_desk(r, at, 1.9, "녹화 · 다시 보기", _rec_m, 0.8)
	var t := at + Vector3(0, 0.825, 0.06)
	_btn("rec:0", t + Vector3(-0.62, 0, 0.0), Vector2(0.42, 0.36), "녹화", RED)
	_btn("play:0", t + Vector3(-0.19, 0, 0.0), Vector2(0.4, 0.36), "다시 보기", GREEN)
	_btn("still:0", t + Vector3(0.22, 0, 0.1), Vector2(0.38, 0.18), "사진 찍기", BLUE)
	_btn("album:0", t + Vector3(0.22, 0, -0.1), Vector2(0.38, 0.18), "찍은 사진", BLUE)
	_btn("wipe:0", t + Vector3(0.64, 0, 0.0), Vector2(0.38, 0.36), "지우기", AMBER)


## 자막 책상: 나가는 화면 아래에 글을 얹는다 (로비 TV에도 나온다)
func _cap_desk(r: Node3D) -> void:
	var at := Vector3(-2.0, Y, 9.6)
	_desk(r, at, 2.1, "자막 · 로비 TV", a._pgm_m)
	var t := at + Vector3(0, 0.825, 0.06)
	for i in CAPS.size():
		_btn("cap:%d" % i, t + Vector3(-0.72 + (i % 3) * 0.38, 0, -0.11 + int(i / 3.0) * 0.22), Vector2(0.36, 0.2), str(CAPS[i][0]), AMBER)
	for i in 3:
		_btn("aux:%d" % i, t + Vector3(0.5, 0, -0.15 + i * 0.15), Vector2(0.42, 0.14), ["로비 · PGM", "로비 · 안내", "로비 · 끄기"][i], BLUE)
	_caps = Control.new()
	_caps.size = Vector2(640, 360)
	_caps.visible = false
	_caps.draw.connect(func() -> void:
		if cap < 0:
			return
		_caps.draw_rect(Rect2(0, 272, 640, 62), Color(0.04, 0.07, 0.12, 0.82))
		_caps.draw_rect(Rect2(0, 272, 640, 3), Color("#d9a94a"))
		a._t(_caps, Vector2(320, 314), str(CAPS[cap][1]), 28, Color.WHITE, 1))
	a._pgm_vp.add_child(_caps)


## 무대 진행 책상: 인터컴 채널과 할 말, 공연 중 등, 막
func _call_desk(r: Node3D) -> void:
	_call_m = a._page(Vector2i(640, 360), _pg_call)
	var at := Vector3(2.0, Y, 9.6)
	_desk(r, at, 2.1, "무대 진행", _call_m)
	var t := at + Vector3(0, 0.825, 0.06)
	for i in 4:
		_btn("icc:%d" % i, t + Vector3(-0.78 + i * 0.28, 0, -0.11), Vector2(0.27, 0.2), str(Aud.IC_NAMES[i]), GREEN)
		_btn("icm:%d" % i, t + Vector3(-0.78 + i * 0.28, 0, 0.11), Vector2(0.27, 0.2), str(Aud.IC_MESSAGES[i]), AMBER)
	_btn("air:0", t + Vector3(0.52, 0, -0.11), Vector2(0.42, 0.2), "공연 중 등", RED)
	_btn("cur:0", t + Vector3(0.52, 0, 0.11), Vector2(0.42, 0.2), "막 열기 · 닫기", BLUE)


func _pg_call(cv: Control) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#10151b"))
	a._t(cv, Vector2(24, 44), "무대 진행", 28, Color("#eef2f6"))
	var rows := [["공연 중 등", "켜짐" if a.on_air else "꺼짐", a.on_air], ["막", "닫힘" if a.curtain > 0.95 else ("열림" if a.curtain < 0.05 else "움직이는 중"), a.curtain < 0.05], ["조명 큐", "Q%d %s" % [a.cue + 1, str(Aud.CUES[a.cue][0])] if int(a.cue) >= 0 else "시작 전", int(a.cue) >= 0], ["인터컴", str(Aud.IC_NAMES[a.ic_channel]), true]]
	for i in rows.size():
		var y := 76 + i * 52
		cv.draw_rect(Rect2(20, y, 600, 44), Color(1, 1, 1, 0.05))
		a._t(cv, Vector2(36, y + 31), str(rows[i][0]), 22, Color("#aab3bd"))
		a._t(cv, Vector2(604, y + 31), str(rows[i][1]), 22, GREEN if rows[i][2] else AMBER, 2)
	if str(a.ic_log) != "":
		a._t(cv, Vector2(24, 326), str(a.ic_log), 20, Color("#eef2f6"))


## 녹화 화면: 나가는 화면 · 다시 보기 · 찍은 사진
func _pg_rec(cv: Control) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#07080a"))
	var tex: Texture2D = a.pgm_tex()
	if (play or show_still >= 0) and _shown != null:
		tex = _shown
	if tex != null:
		cv.draw_texture_rect(tex, Rect2(Vector2.ZERO, cv.size), false)
	cv.draw_rect(Rect2(0, 318, 640, 42), Color(0, 0, 0, 0.65))
	var s := "나가는 화면"
	var c := Color("#eef2f6")
	if rec:
		s = "녹화 중  %.1f초" % (frames.size() * REC_DT)
		c = RED
	elif play:
		s = "다시 보기  %.1f / %.1f초" % [_at * REC_DT, frames.size() * REC_DT]
		c = GREEN
	elif show_still >= 0:
		s = "찍은 사진  %d / %d" % [show_still + 1, stills.size()]
		c = BLUE
	a._t(cv, Vector2(18, 347), s, 22, c)
	a._t(cv, Vector2(622, 347), "녹화 %.0f초 · 사진 %d장" % [frames.size() * REC_DT, stills.size()], 18, Color("#aab3bd"), 2)


# --- 방 -----------------------------------------------------------------------------------------------

## 앞 모니터 뒤의 롤 블라인드 넷 (객석 쪽 빛이 화면에 비치지 않게). 카메라 앞은 비어 있다
func _mk_blinds(r: Node3D) -> void:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("#6d7278")
	cloth.roughness = 0.95
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in Aud.GLASS_X.size() - 1:
		var x := (float(Aud.GLASS_X[i]) + float(Aud.GLASS_X[i + 1])) / 2.0
		var w := float(Aud.GLASS_X[i + 1]) - float(Aud.GLASS_X[i]) - 0.08
		Mk.soft(r, Vector3(w, 0.085, 0.085), Vector3(x, Y + 2.545, BF + 0.13), bk.alu, 0.012)
		var k := Node3D.new()
		k.position = Vector3(x, Y + 2.51, BF + 0.13)
		add_child(k)
		Mk.box(k, Vector3(w - 0.06, 1.0, 0.004), Vector3(0, -0.5, 0), cloth)
		_blinds.append(k)
		var bar := Mk.box(self, Vector3(w - 0.05, 0.03, 0.03), Vector3(x, Y + 2.48, BF + 0.13), bk.alu) as MeshInstance3D
		_rolls.append(bar)
	_blind_set()


func _blind_set() -> void:
	var l := 0.03 + blind * 2.38
	for k: Node3D in _blinds:
		k.scale.y = l
	for b: MeshInstance3D in _rolls:
		b.position.y = Y + 2.51 - l


func _wall_panels(r: Node3D) -> void:
	# 가운데 문 옆: 조정실 등 · 블라인드
	var k: Node3D = bk._on(dyn, Vector3(0.96, Y + 1.24, 16.19), Vector3(0, 0, -1))
	Mk.soft(k, Vector3(0.4, 0.36, 0.014), Vector3(0, 0, 0.007), Mk.mat(Color("#23272c"), 0.7, 0.2), 0.005)
	_wbtn(k, "room:0", Vector3(0, 0.08, 0.02), Vector2(0.36, 0.15), "조정실 등", AMBER)
	_wbtn(k, "blind:0", Vector3(0, -0.08, 0.02), Vector2(0.36, 0.15), "블라인드", BLUE)
	# 스톱워치 (왼쪽 뒤 벽)
	var s: Node3D = bk._on(dyn, Vector3(-3.3, Y + 1.42, 16.19), Vector3(0, 0, -1))
	Mk.box(s, Vector3(1.0, 0.5, 0.04), Vector3(0, 0, 0.02), Mk.mat(Color("#1b1d21"), 0.4, 0.3))
	Mk.box(s, Vector3(0.9, 0.22, 0.004), Vector3(0, 0.1, 0.042), Mk.mat(Color("#050607"), 0.2))
	_sw_l = bk._txt(s, "00:00.0", Vector3(0, 0.1, 0.046), 0.7, 0.19, Color("#ff5a48"), Mk.font_b, false)
	_wbtn(s, "sw:0", Vector3(-0.22, -0.13, 0.05), Vector2(0.42, 0.16), "시작 · 멈춤", GREEN)
	_wbtn(s, "sw:1", Vector3(0.22, -0.13, 0.05), Vector2(0.42, 0.16), "0으로", AMBER)
	# 전원 순차 제어기 · 탤리 시험 (동쪽 벽)
	var p: Node3D = bk._on(dyn, Vector3(9.73, Y + 1.42, 11.3), Vector3(-1, 0, 0))
	Mk.box(p, Vector3(1.3, 0.66, 0.04), Vector3(0, 0, 0.02), Mk.mat(Color("#20252b"), 0.48, 0.4))
	bk._txt(p, "전원 · 시험", Vector3(0, 0.25, 0.042), 0.7, 0.07, INK, null, false)
	_wbtn(p, "pow:0", Vector3(-0.31, 0.09, 0.05), Vector2(0.58, 0.2), "앞 모니터", GREEN)
	_wbtn(p, "pow:1", Vector3(0.31, 0.09, 0.05), Vector2(0.58, 0.2), "벽 모니터", GREEN)
	_wbtn(p, "pow:2", Vector3(-0.31, -0.16, 0.05), Vector2(0.58, 0.2), "책상 모니터", GREEN)
	_wbtn(p, "tally:0", Vector3(0.31, -0.16, 0.05), Vector2(0.58, 0.2), "카메라 불 시험", RED)


func _power_covers() -> void:
	for x: float in Aud.FRONT_X:
		var t := deg_to_rad(Aud.FRONT_TILT)
		_off_quad(0, Aud.FRONT_S, Vector3(x, Y + 0.58, BF + 0.52) + Vector3(0, 0.012 * cos(t) - 0.003 * sin(t), 0.012 * sin(t) + 0.003 * cos(t)), 0.0, Aud.FRONT_TILT)
	for k in 9:
		_off_quad(1, Vector2(0.784, 0.441), Room.mon_at(k) - Vector3(0.002, 0, 0), -90.0)


## 시험 신호기 수레: 누르면 나가는 화면(PGM · 로비 TV)에 색 막대가 20초 나온다
func _signal_cart(r: Node3D) -> void:
	var at := Vector3(-3.75, Y, 11.3)
	var steel := Mk.mat(Color("#3a3d42"), 0.45, 0.5)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.box(r, Vector3(0.03, 0.82, 0.03), at + Vector3(sx * 0.4, 0.5, sz * 0.24), steel)
			Mk.cyl(r, 0.04, 0.03, at + Vector3(sx * 0.4, 0.045, sz * 0.24), bk.rubber, Vector3(0, 0, 90), -1.0, 12)
	for yy: float in [0.16, 0.5, 0.9]:
		Mk.soft(r, Vector3(0.86, 0.025, 0.54), at + Vector3(0, yy, 0), bk.oak if yy > 0.8 else steel, 0.006)
	Mk.soft(r, Vector3(0.6, 0.2, 0.42), at + Vector3(0, 0.62, 0), Mk.mat(Color("#25282d"), 0.4, 0.4), 0.01)
	Mk.soft(r, Vector3(0.5, 0.22, 0.4), at + Vector3(0.05, 0.285, 0), Mk.mat(Color("#8a6a42"), 0.8), 0.01)
	for i in 6:
		Mk.cyl(r, 0.014, 0.02, at + Vector3(-0.22 + i * 0.088, 0.62, 0.215), bk.ss, Vector3(90, 0, 0), -1.0, 12)
	Mk.soft(r, Vector3(0.6, 0.37, 0.05), at + Vector3(-0.1, 1.15, -0.14), Mk.mat(Color("#141518"), 0.4), 0.01)
	Mk.box(r, Vector3(0.2, 0.07, 0.12), at + Vector3(-0.1, 0.945, -0.14), steel)
	a._screen(dyn, Vector2(0.55, 0.31), at + Vector3(-0.1, 1.15, -0.112), a._pgm_m)
	Mk.soft(r, Vector3(0.4, 0.022, 0.23), at + Vector3(0.08, 0.9235, 0.14), Mk.mat(Color("#1d1f23"), 0.74, 0.1), 0.005)
	_btn("bars:0", at + Vector3(0.08, 0.935, 0.14), Vector2(0.36, 0.2), "시험 신호", AMBER)
	a._blk(Vector3(0.86, 1.3, 0.54), at + Vector3(0, 0.65, 0))
	_bars = Control.new()
	_bars.size = Vector2(640, 360)
	_bars.visible = false
	_bars.draw.connect(func() -> void:
		for i in 7:
			_bars.draw_rect(Rect2(i * 640.0 / 7.0, 0, 640.0 / 7.0 + 1.0, 270), BARS[i])
		for i in 8:
			var v := i / 7.0
			_bars.draw_rect(Rect2(i * 80, 270, 81, 90), Color(v, v, v))
		_bars.draw_rect(Rect2(190, 140, 260, 50), Color(0, 0, 0, 0.75))
		a._t(_bars, Vector2(320, 174), "골목 문화회관", 28, Color.WHITE, 1))
	a._pgm_vp.add_child(_bars)


## 무대 모형: 막 · 배경 색 · 핀 조명이 실제 무대와 똑같이 움직인다. 누르면 막을 여닫는다
func _stage_model(r: Node3D) -> void:
	var at := Vector3(3.75, Y, 11.3)
	bk._table(r, at, 1.15, 0.72, 0.76)
	var t := at + Vector3(0, 0.76, 0)
	var wood := Mk.mat(Color("#6b4a32"), 0.6)
	Mk.box(r, Vector3(1.0, 0.04, 0.6), t + Vector3(0, 0.02, 0), wood)
	Mk.box(r, Vector3(1.0, 0.46, 0.02), t + Vector3(0, 0.25, -0.29), Mk.mat(Color("#2a211c"), 0.7))
	for sx: float in [-1.0, 1.0]:
		Mk.box(r, Vector3(0.08, 0.5, 0.03), t + Vector3(sx * 0.46, 0.27, 0.12), wood)
	Mk.box(r, Vector3(1.0, 0.08, 0.03), t + Vector3(0, 0.5, 0.12), wood)
	# 그랜드 피아노
	Mk.soft(r, Vector3(0.1, 0.03, 0.12), t + Vector3(-0.08, 0.1, -0.08), Mk.mat(Color("#0e0f11"), 0.2), 0.01)
	for p: Vector3 in [Vector3(-0.12, 0.065, -0.03), Vector3(-0.04, 0.065, -0.03), Vector3(-0.08, 0.065, -0.13)]:
		Mk.cyl(r, 0.005, 0.05, t + p, Mk.mat(Color("#0e0f11"), 0.3), Vector3.ZERO, -1.0, 6)
	_model_floor = StandardMaterial3D.new()
	_model_floor.albedo_color = Color("#b07c4c")
	Mk.box(dyn, Vector3(0.84, 0.004, 0.52), t + Vector3(0, 0.043, -0.02), _model_floor)
	a._screen(dyn, Vector2(0.84, 0.4), t + Vector3(0, 0.25, -0.278), a._cyc_m)
	_model_pm = StandardMaterial3D.new()
	_model_pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_model_pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_model_pin = Mk.cyl(dyn, 0.06, 0.002, t + Vector3(0, 0.048, 0), _model_pm, Vector3.ZERO, -1.0, 24) as MeshInstance3D
	_model_pin.set_meta("at", t + Vector3(0, 0.048, 0))
	var velvet := Mk.fabric(Color("#7c1620"))
	for sx: float in [-1.0, 1.0]:
		var k := Node3D.new()
		k.position = t + Vector3(sx * 0.42, 0.25, 0.1)
		dyn.add_child(k)
		Mk.box(k, Vector3(0.42, 0.42, 0.012), Vector3(-sx * 0.21, 0, 0), velvet)
		_model_l.append(k)
	bk._txt(dyn, "무대 모형", t + Vector3(0, 0.0, 0.365), 0.3, 0.035, INK, null, false)
	fl._usable("fx:bgear:model:0", Vector3(1.0, 0.56, 0.5), O + t + Vector3(0, 0.28, 0))


func _whiteboard(r: Node3D) -> void:
	var at := Vector3(3.13, Y + 1.5, 16.19)
	var k: Node3D = bk._on(r, at, Vector3(0, 0, -1))
	Mk.box(k, Vector3(1.3, 0.95, 0.014), Vector3(0, 0, 0.008), Mk.mat(Color("#f6f7f6"), 0.15))
	for s: float in [-1.0, 1.0]:
		Mk.soft(k, Vector3(1.35, 0.025, 0.028), Vector3(0, s * 0.4875, 0.014), bk.alu, 0.008)
		Mk.soft(k, Vector3(0.025, 1.0, 0.028), Vector3(s * 0.6625, 0, 0.014), bk.alu, 0.008)
	Mk.box(k, Vector3(0.7, 0.02, 0.07), Vector3(0, -0.5, 0.045), bk.alu)
	for i in 3:
		Mk.cyl(k, 0.009, 0.12, Vector3(-0.16 + i * 0.14, -0.482, 0.05), Mk.mat([Color("#1b1c1f"), Color("#1f4fa8"), Color("#c62a2a")][i], 0.4), Vector3(0, 0, 90), -1.0, 10)
	var d: Node3D = bk._on(dyn, at, Vector3(0, 0, -1))
	_board_h = bk._txt(d, "조명 큐 순서", Vector3(0, 0.39, 0.0165), 0.8, 0.1, Color("#1f4fa8"), Mk.font_hand, false)
	_board_l = bk._txt(d, "가\n가\n가\n가\n가\n가\n가", Vector3(0, -0.05, 0.0165), 1.2, 0.72, Color("#1b1c1f"), Mk.font_hand, false)
	fl._usable("fx:bgear:board:0", Vector3(1.3, 0.95, 0.12), O + at + Vector3(0, 0, -0.05))


func _board_text() -> void:
	var h := ""
	var ls := PackedStringArray()
	match board:
		0:
			h = "조명 큐 순서"
			for i in Aud.CUES.size():
				ls.append("%s%d. %s" % ["▶ " if i == int(a.cue) else "", i + 1, str(Aud.CUES[i][0])])
		1:
			h = "카메라 자리"
			for i in 8:
				ls.append("CAM %d  %s" % [i + 4, str(Aud.Crew.RIGS[i][0])])
		2:
			h = "공연 순서"
			ls = PackedStringArray(["관객 입장", "휴대폰 안내", "객석 등 끄기", "막 열기", "공연", "인사", "막 닫기 · 퇴장"])
	_board_h.text = h
	var t := "\n".join(ls)
	if _board_l.text != t:
		_board_l.text = t


## 벽과 구석: 쉬는 자리, 커피, 선반, 상자, 화분, 소화기
func _corners(r: Node3D) -> void:
	bk._sofa(r, Vector3(-7.75, Y, 15.72), 0.0, 2, Mk.fabric(Color("#4f5f6a")), Mk.fabric(Color("#d9b27a")), 0.35)
	bk._purifier(r, Vector3(6.9, Y, 15.94), 0.0, "booth")
	bk._fridge(r, Vector3(7.42, Y, 15.92), 0.0, "bdoor:booth_fridge")
	bk._pantry(r, Vector3(8.35, Y, 15.94), 0.0, 1.2)
	# 커피 기계 (찬장 위)
	var c := Vector3(8.2, Y + 0.87, 15.98)
	Mk.soft(r, Vector3(0.26, 0.34, 0.26), c + Vector3(0, 0.17, 0.03), Mk.mat(Color("#2a2c30"), 0.35, 0.3), 0.02)
	Mk.soft(r, Vector3(0.24, 0.1, 0.14), c + Vector3(0, 0.29, -0.14), Mk.mat(Color("#b8bcc0"), 0.3, 0.7), 0.015)
	Mk.cyl(r, 0.016, 0.04, c + Vector3(0, 0.225, -0.15), bk.chrome, Vector3.ZERO, -1.0, 12)
	Mk.box(r, Vector3(0.22, 0.02, 0.14), c + Vector3(0, 0.01, -0.14), bk.ss)
	_cup = Node3D.new()
	_cup.position = c + Vector3(0, 0.02, -0.15)
	dyn.add_child(_cup)
	bk._cup(_cup, Vector3.ZERO)
	_cup.visible = false
	var m: StandardMaterial3D = Aud._lamp_m()
	m.set_meta("col", GREEN)
	Mk.box(dyn, Vector3(0.05, 0.02, 0.004), c + Vector3(0.07, 0.3, -0.212), m)
	_leds["coffee:0"] = m
	fl._usable("fx:bgear:coffee:0", Vector3(0.3, 0.4, 0.34), O + c + Vector3(0, 0.2, -0.05))
	# 서쪽 벽 앞쪽 · 동쪽 벽: 선반, 서랍장, 장비 상자
	bk._wire_shelf(r, Vector3(9.42, Y, 9.15), PI / 2.0, 1.3, 0.45, 1.75, 41)
	bk._cab(r, Vector3(9.46, Y, 10.25), PI / 2.0, 0.6, 0.42, 1.1, Mk.mat(Color("#7b858e"), 0.45, 0.2), "대본")
	bk._cab(r, Vector3(9.46, Y, 12.35), PI / 2.0, 0.6, 0.42, 1.1, Mk.mat(Color("#7b858e"), 0.45, 0.2), "녹화 자료")
	bk._road_case(r, Vector3(-3.65, Y, 9.6), 0.0, Vector3(0.8, 0.5, 0.5), "카메라 렌즈")
	bk._road_case(r, Vector3(3.65, Y, 9.6), 0.0, Vector3(0.8, 0.5, 0.5), "무선 마이크")
	bk._road_case(r, Vector3(-3.75, Y, 12.45), 0.0, Vector3(0.7, 0.45, 0.5), "케이블")
	bk._road_case(r, Vector3(3.75, Y, 12.45), 0.0, Vector3(0.7, 0.45, 0.5), "예비 조명")
	bk._ext_cab(r, Vector3(-4.0, Y, 16.19), Vector3(0, 0, -1))
	bk._clipboard(r, Vector3(-2.55, Y + 1.45, 16.19), Vector3(0, 0, -1))
	bk._bin(r, Vector3(-6.72, Y, 15.95))
	bk._bin(r, Vector3(4.2, Y, 15.95))
	a._plant(r, Vector3(-9.4, Y, 7.95), 71)
	a._plant(r, Vector3(-1.1, Y, 8.75), 73)
	a._plant(r, Vector3(1.1, Y, 8.75), 74)


# --- 매 프레임 -----------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if not a.visible:
		return
	_t += dt
	var pl := fl.get_parent().get("player") as Node3D
	var near: bool = pl != null and Aud.in_booth(pl.global_position)
	room.tick(dt, near)
	if sw_on:
		sw_t += dt
	if blind != blind_to:
		blind = move_toward(blind, blind_to, dt / 3.0)
		_blind_set()
	if _tally_t > 0.0:
		_tally_t -= dt
		var on := fmod(_t, 0.5) < 0.25
		for c: Dictionary in a.cams:
			Aud._lamp(c.tally, on and _tally_t > 0.0, Color("#ff3b30"))
		if _tally_t <= 0.0:
			a._route()
	if bars_t > 0.0:
		bars_t -= dt
		if bars_t <= 0.0:
			_bars.visible = false
	if coffee == 1:
		_coffee_t -= dt
		if _coffee_t <= 0.0:
			coffee = 2
			_cup.visible = true
			if near:
				Sfx.play("click", -8.0)
	_tick_rec(dt, near)
	dyn.visible = near
	if not near:
		return
	for f: Array in _faders:
		var v: float = float((a.lv if f[2] == "lv" else a.ch)[f[3]])
		if f[2] == "ch" and not bool(a.ch_on[f[3]]):
			v = 0.0
		(f[0] as Node3D).position.z = float(f[1]) + 0.12 - v * 0.24
	for m: Array in _bars_lv:
		var l := maxf(0.003, float(a.lv[m[1]]) * 0.24)
		(m[0] as MeshInstance3D).scale.z = l
		(m[0] as MeshInstance3D).position.z = float(m[2]) + 0.12 - l / 2.0
	for m: Array in _meters:
		var l := maxf(0.004, float(a.meter(m[1])) * 0.24)
		var b: MeshInstance3D = m[0]
		b.scale.z = l
		b.position.z = float(m[2]) - 0.02 - l / 2.0
	_sw_l.text = "%02d:%04.1f" % [int(sw_t / 60.0) % 100, fmod(sw_t, 60.0)]
	for i in 2:
		(_model_l[i] as Node3D).scale.x = lerpf(0.16, 1.0, float(a.curtain))
	var pin: Vector3 = a._pin_pos
	_model_pin.position = (_model_pin.get_meta("at") as Vector3) + Vector3(pin.x * 0.058, 0, (pin.z + 6.5) * 0.058 - 0.02)
	_model_pm.albedo_color = Color(1.0, 0.94, 0.75, 0.9 * float(a.lv.pin) * (0.0 if a.bo else 1.0))
	_model_floor.albedo_color = Color("#b07c4c").darkened(0.75 * (1.0 - float(a.lv.stage) * float(a.lv.gm) * (0.0 if a.bo else 1.0)))
	_slow -= dt
	if _slow <= 0.0:
		_slow = 0.2
		_refresh()


func _tick_rec(dt: float, near: bool) -> void:
	if not near:
		rec = false
		play = false
		return
	if not (rec or play):
		return
	_rec_t -= dt
	if _rec_t > 0.0:
		return
	_rec_t = REC_DT
	if rec:
		var img := _grab()
		if img != null:
			frames.append(img)
		if frames.size() >= REC_MAX:
			rec = false
			fl.get_parent().hud.toast_msg("녹화가 끝났어요. 다시 보기를 눌러 보세요.", 3.0)
	elif play:
		if frames.is_empty():
			play = false
			return
		_at = (_at + 1) % frames.size()
		_show(frames[_at])


## 나가는 화면 한 장 (작게)
func _grab() -> Image:
	var img: Image = a.pgm_tex().get_image()
	if img == null or img.is_empty():
		return null
	img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGB8)
	return img


func _show(img: Image) -> void:
	if _shown == null:
		_shown = ImageTexture.create_from_image(img)
	else:
		_shown.update(img)


func _refresh() -> void:
	if dyn.visible:
		for m: StandardMaterial3D in [_rec_m, _call_m]:
			(m.get_meta("cv") as Control).queue_redraw()
			(m.get_meta("vp") as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	_board_text()
	for id: String in _leds:
		var m: StandardMaterial3D = _leds[id]
		var on := _lit(id)
		if not m.has_meta("on") or on != bool(m.get_meta("on")):
			m.set_meta("on", on)
			if m.has_meta("key"):
				_key_lamp(m, on, m.get_meta("col"))
			else:
				Aud._lamp(m, on, m.get_meta("col"))


func _lit(id: String) -> bool:
	var i := int(id.get_slice(":", 1))
	match id.get_slice(":", 0):
		"bo":
			return a.bo
		"fx":
			return int(a.crew.fx_mode) > 0
		"bgm":
			return a.bgm_on
		"ann":
			return int(a.ann) == i
		"pvw":
			return int(a.pvw) == int(a.sel_cam)
		"pgm":
			return int(a.pgm) == int(a.sel_cam)
		"rec":
			return rec and fmod(_t, 1.0) < 0.6
		"play":
			return play
		"album":
			return show_still >= 0
		"room":
			return room_lv == 0
		"cap":
			return cap == i
		"aux":
			return int(a.aux) == i
		"icc":
			return int(a.ic_channel) == i
		"air":
			return a.on_air
		"cur":
			return a.curtain_to > 0.5
		"blind":
			return blind_to > 0.5
		"sw":
			return i == 0 and sw_on
		"pow":
			return power[i]
		"tally":
			return _tally_t > 0.0
		"bars":
			return bars_t > 0.0
		"coffee":
			return coffee == 2 or (coffee == 1 and fmod(_t, 0.6) < 0.3)
	return false


# --- 쓰기 ---------------------------------------------------------------------------------------------

static func _up(v: float) -> float:
	return 0.0 if v > 0.99 else minf(1.0, (floorf(v * 4.0 + 0.01) + 1.0) / 4.0)


func fx_prompt(id: String) -> String:
	var i := int(id.get_slice(":", 3))
	match id.get_slice(":", 2):
		"lv":
			var v: float = a.lv[Aud.LV_KEYS[i]]
			return "%s %d%% · %d%%로" % [Aud.LV_NAMES[i], roundi(v * 100.0), roundi(_up(v) * 100.0)]
		"q":
			var n: int = (0 if a.cue >= Aud.CUES.size() - 1 else a.cue + 1) if i > 0 else maxi(0, a.cue - 1)
			return "조명 큐 %d · %s" % [n + 1, str(Aud.CUES[n][0])]
		"bo":
			return "암전 풀기" if a.bo else "무대 모두 끄기 (암전)"
		"fx":
			var nm: Array = Aud.Crew.FX_NAMES
			return "효과 조명 · %s" % str(nm[(int(a.crew.fx_mode) + 1) % nm.size()])
		"cyc":
			return "배경 색 · %s" % str(Aud.CYC_COLS[(int(a.cyc_col) + 1) % Aud.CYC_COLS.size()][0])
		"pin":
			return "핀 조명 자리 · %s" % str(Aud.PIN_AT[(int(a.pin_at) + 1) % Aud.PIN_AT.size()][0])
		"ch":
			var v: float = a.ch[Aud.CH[i]] if a.ch_on[Aud.CH[i]] else 0.0
			return "%s %d%% · %d%%로" % [Aud.CH_NAMES[i], roundi(v * 100.0), roundi(_up(v) * 100.0)]
		"bgm":
			return "음악 멈추기" if a.bgm_on else "음악 틀기 · %s" % a.piece_name()
		"next":
			return "다음 곡으로"
		"ann":
			return "안내 방송 · %s" % str(Aud.ANN[i][0])
		"annstop":
			return "안내 방송 멈추기"
		"cam":
			return "%s 고르기" % str(Aud.SRC[_cam_to(i)])
		"pre":
			return "%s · %s 잡기" % [str(Aud.SRC[a.sel_cam]), str(Aud.PRESETS[i][0])]
		"home":
			return "%s 처음 자리로" % str(Aud.SRC[a.sel_cam])
		"pvw":
			return "다음 화면에 걸기 · %s" % str(Aud.SRC[a.sel_cam])
		"pgm":
			return "바로 내보내기 · %s" % str(Aud.SRC[a.sel_cam])
		"rec":
			return "녹화 멈추기" if rec else "나가는 화면 녹화하기 (15초까지)"
		"play":
			return "다시 보기 멈추기" if play else "녹화한 것 다시 보기"
		"still":
			return "나가는 화면 사진 찍기"
		"album":
			return "찍은 사진 넘겨 보기"
		"wipe":
			return "녹화와 사진 지우기"
		"room":
			return "조정실 등 · %s" % ROOM_NAMES[(room_lv + 1) % 3]
		"blind":
			return "블라인드 올리기" if blind_to > 0.5 else "블라인드 내리기"
		"sw":
			return ("스톱워치 멈추기" if sw_on else "스톱워치 시작") if i == 0 else "스톱워치 0으로"
		"pow":
			return "%s %s" % [["앞 모니터", "벽 모니터", "책상 모니터"][i], "끄기" if power[i] else "켜기"]
		"tally":
			return "카메라마다 빨간 불 깜빡여 보기"
		"bars":
			return "시험 신호 끄기" if bars_t > 0.0 else "시험 신호 내보내기 (PGM · 로비 TV)"
		"model":
			return "무대 막 %s" % ("열기" if a.curtain_to > 0.5 else "닫기")
		"board":
			return "판 넘기기"
		"pb":
			return "분전반 문 %s" % ("닫기" if room.pb_open else "열기")
		"coffee":
			return ["커피 내리기", "커피 내리는 중", "커피 마시기"][coffee]
		"cap":
			return "자막 내리기" if cap == i else "자막 · %s" % str(CAPS[i][1])
		"aux":
			return "로비 TV · %s" % str(Aud.AUX[i])
		"icc":
			return "인터컴 · %s 부르기" % str(Aud.IC_NAMES[i])
		"icm":
			return "%s에 말하기 · %s" % [str(Aud.IC_NAMES[a.ic_channel]), str(Aud.IC_MESSAGES[i])]
		"air":
			return "공연 중 등 %s" % ("끄기" if a.on_air else "켜기")
		"cur":
			return "무대 막 %s" % ("열기" if a.curtain_to > 0.5 else "닫기")
		"op":
			return "카메라 기사 · 다음 장면 부탁하기"
	return ""


func _cam_to(d: int) -> int:
	return posmod(int(a.sel_cam) + d, a.cams.size())


func fx_use(id: String) -> String:
	var i := int(id.get_slice(":", 3))
	var did := fx_prompt(id)
	var out := did
	match id.get_slice(":", 2):
		"lv":
			a.set_level(Aud.LV_KEYS[i], _up(float(a.lv[Aud.LV_KEYS[i]])))
			out = "%s %d%%" % [Aud.LV_NAMES[i], roundi(float(a.lv[Aud.LV_KEYS[i]]) * 100.0)]
		"q":
			a.go_cue(i)
		"bo":
			a.set_bo()
		"fx":
			a.crew.set_fx((int(a.crew.fx_mode) + 1) % Aud.Crew.FX_NAMES.size())
		"cyc":
			a.set_cyc((int(a.cyc_col) + 1) % Aud.CYC_COLS.size())
		"pin":
			a.set_pin((int(a.pin_at) + 1) % Aud.PIN_AT.size())
			if float(a.lv.pin) < 0.2:
				a.set_level("pin", 0.8)
		"ch":
			var k: String = Aud.CH[i]
			var v := _up(float(a.ch[k]) if a.ch_on[k] else 0.0)
			a.ch[k] = v
			a.ch_on[k] = v > 0.0
			out = "%s %d%%" % [Aud.CH_NAMES[i], roundi(v * 100.0)]
		"bgm":
			a.play_bgm(not a.bgm_on)
		"next":
			a.next_piece()
			out = "다음 곡 · %s" % a.piece_name()
		"ann":
			a.announce(i)
		"annstop":
			a.ann_stop()
		"cam":
			a.pick_cam(_cam_to(i))
			out = "%s" % str(Aud.SRC[a.sel_cam])
		"pre", "home":
			var c: Dictionary = a.cams[a.sel_cam]
			if bool(c.get("fixed", false)):
				out = "%s · 고정된 카메라예요." % str(Aud.SRC[a.sel_cam])
			else:
				if id.get_slice(":", 2) == "home":
					a.goto_home()
				else:
					a.store = false
					a.goto_preset(i)
				c.hold = 20.0
		"pvw":
			a.crew.manual()
			a.preview(a.sel_cam)
		"pgm":
			a.crew.manual()
			a.cut_to(a.sel_cam)
		"rec":
			if not rec:
				frames.clear()
				play = false
				show_still = -1
				_rec_t = 0.0
			rec = not rec
		"play":
			if frames.is_empty():
				out = "아직 녹화한 것이 없어요."
			else:
				rec = false
				show_still = -1
				play = not play
				_at = 0
				_show(frames[0])
		"still":
			var img := _grab()
			if img != null:
				stills.append(img)
				if stills.size() > 12:
					stills.pop_front()
				play = false
				show_still = stills.size() - 1
				_show(img)
				Sfx.play("shutter" if Sfx.streams.has("shutter") else "click", -8.0)
				out = "사진을 찍었어요. (%d장)" % stills.size()
		"album":
			if stills.is_empty():
				out = "아직 찍은 사진이 없어요."
			else:
				play = false
				show_still = show_still + 1 if show_still < stills.size() - 1 else -1
				if show_still >= 0:
					_show(stills[show_still])
				out = "사진 %d" % (show_still + 1) if show_still >= 0 else "나가는 화면으로"
		"wipe":
			frames.clear()
			stills.clear()
			rec = false
			play = false
			show_still = -1
			out = "녹화와 사진을 지웠어요."
		"room":
			room_lv = (room_lv + 1) % 3
			for n in a.booth_l.size():
				(a.booth_l[n] as Light3D).light_energy = float(_room_e[n]) * ROOM_LV[room_lv]
			(a.booth_led as StandardMaterial3D).emission_energy_multiplier = _led_e * ROOM_LV[room_lv]
			(a.booth_led as StandardMaterial3D).albedo_color = Color.WHITE * lerpf(0.3, 0.95, ROOM_LV[room_lv])
		"blind":
			blind_to = 0.0 if blind_to > 0.5 else 1.0
			Sfx.play("rustle", -12.0, 1.2)
		"sw":
			if i == 0:
				sw_on = not sw_on
			else:
				sw_t = 0.0
		"pow":
			_power(i)
		"tally":
			_tally_t = 4.0
		"bars":
			bars_t = 0.0 if bars_t > 0.0 else 20.0
			_bars.visible = bars_t > 0.0
		"cap":
			cap = -1 if cap == i else i
			_caps.visible = cap >= 0
			_caps.queue_redraw()
		"aux":
			a.set_aux(i)
		"icc":
			a.intercom_call(i)
			out = ""
		"icm":
			a.intercom_send(i)
			out = ""
		"air":
			a.set_air(not a.on_air)
		"model", "cur":
			a.curtain_go(0.0 if a.curtain_to > 0.5 else 1.0)
		"board":
			board = (board + 1) % 3
			out = ""
		"pb":
			out = room.board_use()
		"coffee":
			match coffee:
				0:
					coffee = 1
					_coffee_t = 5.0
					out = "커피를 내리고 있어요."
				1:
					out = "조금만 기다려 주세요."
				2:
					coffee = 0
					_cup.visible = false
					out = "따뜻한 커피를 마셨어요."
		"op":
			out = a.crew.ask_shot(i)
		_:
			return ""
	Sfx.play("click", -10.0)
	_tap(id.substr(9))
	_refresh()
	return out


## 모니터를 하나씩 차례로 켜고 끈다
func _power(g: int) -> void:
	power[g] = not power[g]
	_seq[g] += 1
	var n: int = _seq[g]
	var off: bool = not power[g]
	for q: MeshInstance3D in _offs[g]:
		if n != _seq[g]:
			return
		q.visible = off
		Sfx.play("click", -18.0)
		await get_tree().create_timer(0.25).timeout
