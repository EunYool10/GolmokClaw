class_name Floors
extends Node3D
## Everything past the shop's own walls:
## the STAFF door and the staff corridor behind it (stairs up to 2층, stairs down to 지하 창고),
## the 2층 room with the limited machine, the basement storage, the developer's room inside it,
## and the street you see through the front door (weather and time of day).
## Lives at the world origin, so every position here is a world position.
## 2층 and 지하 are built far away from the shop and reached through a short fade.

const O2 := Vector3(40, 0, 0)
## 1.23.1: 골목 문화회관 (대강당 · 소강당 · 부조종실, x 160에 따로)
const Aud := preload("res://scripts/auditorium.gd")
const OB := Vector3(-40, 0, 0)
const Lux := preload("res://scripts/lux.gd")
const Eps2 := preload("res://scripts/eps2.gd")
const GATE_TEXT := {
	"staff": "도감 %d종을 모으면 열려요",
	"down": "도감 %d종부터 내려갈 수 있어요",
	"up": "STAFF 상위 키 · 도감 %d종",
	"dev": "도감 %d종을 모으면 열려요",
}

var doors := {}
var usables := {}
## 1.26.0: 다른 곳이 맡는 쓰는 곳 ("fx:<이름>:…" → fx[이름].fx_prompt · fx_use). 3.5층 회의 구역이 "w35"
var fx := {}
var leds := {}
var notes := {}
var chain: Node3D
var down_sign: Node3D
var ltd_root: Node3D
var ltd_items: Array = []
var board_l: Label3D
var ltd_board_l: Label3D
var weather := "clear"
## 1.15: what it really is outside, and what the controller in 상황실 was set to ("" = follow the real one)
var real_weather := "clear"
var wx_pick := ""
var wxfx: Wx
var dawn := false
## Time of day in Seoul: night, dawn, day, dusk. Changes while the game runs.
var phase := "night"
## Seoul weather from the internet (true once it arrived), and the temperature then.
var live := false
var temp := 0.0
## The whole forecast answer (current, hourly, daily) for the 상황실 weather screen (1.12.1), the
## place name it is for, and when it came (unix seconds).
var wx: Dictionary = {}
var wx_place := ""
var wx_at := 0.0
var street_ground: MeshInstance3D
var street_ends: Array = []
var street: Street  # 1.23: 큰길과 건너편 인도
var aud: Aud  # 1.23.1: 골목 문화회관
var snow_cover: Array = []
var puddles: Array = []
var skies: Array = []
var view_mat: StandardMaterial3D  # 지하 안쪽 방 창밖의 건물들 [낮, 밤]
var view_texs: Array = []
var stage_phase := ""  # 인트로와 제목 화면에서는 시계와 상관없이 밤
var fx_rain: Array = []
var fx_snow: Array = []
var night_lights: Array = []
var sun: DirectionalLight3D
signal outside_changed
## Tests can pick the weather and the time of day.
var force_weather := ""
var force_dawn := false
var limited: Array = ["winter", "snack", 0]
var capsule: Capsule
var up: Upstairs
var lift: Elevator  # 1.21.0
var ctrl: ControlRoom
var hvac: Hvac
## 1.17.0: 네 층의 화장실
var wc: Restroom
## Light groups on wall switches (1.8): id → {on, items (lights, glow materials), rockers, glow}.
var lamp_groups: Dictionary = {}
var fuse_pv: Node3D
var fuse_open := false
var eps_led: StandardMaterial3D
## The working parts of EPS실 (1.8.1): breakers, meter, fire alarm, hydrant door, test valve.
var eps: EpsRoom
## 1.26.1: 넓힌 EPS실의 새 장비 14가지
var eps2: Eps2
## 소방 설비 (1.11.0): sirens, sprinkler spray, hydrant cabinets. heads: every sprinkler head.
var fire: FireSys
var heads: Array = []
var _ac_cutting := false
var keys_root: Node3D
var keys_items: Array = []
## 내 방: places to put plushes, [position, scale]; and what the cursor walks over.
var room_slots: Array = []
var room_root: Node3D
var room_marks: Node3D
var room_items: Array = []
var room_print: Node3D
var room_photo: MeshInstance3D
var wall_mat: StandardMaterial3D
var rug_mat: StandardMaterial3D
var lamp_mat: StandardMaterial3D
var room_light: OmniLight3D
var stars: Node3D
var card_root: Node3D
## 1.14.0: 골목 슈퍼 안 (render layer SU_LAYER), 자동문, 오늘의 할 일 종이, 포장마차 계절 메뉴 판.
const SU_LAYER := 4
## Other players while they are inside 골목 슈퍼: lit by its lamps and by nothing outside.
const SU_LIT := 1 << 13
## 안에 들어온 사람을 그곳의 조명만 비추는 곳 (1.19.0: 세탁소가 빠져 있어 운영진이 새까맣게 보였다)
const SU_IN := ["super", "wc", "laundry", "bakery", "florist", "noodle"]
var _su_in: Node3D
var _su_lights: Array = []
## 1.24: 큰길 가게들의 안 (street.gd): 이것도 SU_LAYER, 저마다의 등만 비춘다
var su_more: Array = []
var _su_leaves: Array = []
var _su_open := 0.0
var _su_hold := 0.0
## 1.14.3: 골목 세탁소 inside, its washer drum and automatic door
var _lw_in: Node3D
var _lw_drum: Node3D
var _lw_leaf: Node3D
var _lw_block: StaticBody3D
var _lw_spin := 0.0
var _lw_open := 0.0
var _lw_hold := 0.0
var _su_block: StaticBody3D
var todo_root: Node3D
var _todo_day := -1
var _special_l: Label3D
var _special_h := -1
var particles: Array = []
var clock_h: Node3D
var clock_m: Node3D
## Coins lying on the floor: [node, spot index, value]. Spots where one can turn up.
var floor_coins: Array = []
const COIN_SPOTS := [Vector3(-0.35, 0.0, 2.1), Vector3(-1.95, 0.0, 1.05), Vector3(1.15, 0.0, 3.85), Vector3(2.45, 0.0, 2.05),
	Vector3(-0.85, 0.0, 3.7), Vector3(0.6, 0.0, 0.95), Vector3(-1.4, 0.0, -3.2), Vector3(1.0, 0.0, -2.2),
	Vector3(40.4, 0.0, 1.3), Vector3(-40.5, 0.0, 0.5), Vector3(-3.3, 0.0, 0.2), Vector3(3.5, 0.0, 3.2)]
var _coin_t := 0.0
var _rng := RandomNumberGenerator.new()
var _bulb: OmniLight3D
var _time := 0.0
var _clk_t := 0.0
var clock_l: Label3D
var clock_d: Label3D
var keys_node: Node3D
## Light switch rockers (shop: 천장 등, 스포트 조명; my room) and the spotlight lenses, for main.gd.
var sw_keys: Array = []
var room_sw: Array = []
var spot_glow: StandardMaterial3D
## The four-way cassette air conditioner and its wall controller.
const AC_MODES := ["냉방", "난방", "송풍", "제습"]
const AC_LED := [Color("#5fc4ff"), Color("#ff9a4a"), Color("#9dff9a"), Color("#7fe6d8")]
var ac_on := false
var ac_mode := 0
var ac_set := 24
var ac_fan := 1
var ac_room := 21.0
var ac_used := false
var ac_vanes: Array = []
var ac_led: StandardMaterial3D
var _ac_pwr: StandardMaterial3D
var _ac_scr: StandardMaterial3D
var _ac_hi: MeshInstance3D
var _ac_l: Dictionary = {}
var _ac_t := 0.0
## Air colours by mode, off-timer steps in minutes, and the rest of what the controller does.
const AC_AIR := [Color(0.62, 0.86, 1.0), Color(1.0, 0.72, 0.48), Color(0.95, 0.96, 0.97), Color(0.72, 0.95, 0.9)]
const AC_TIMERS := [0, 30, 60, 120, 240]
const AC_CFG := "user://ac.cfg"
## Which breaker in EPS실 feeds each zone's unit (1층, 2층, 3층).
const AC_BREAKER := [3, 5, 10, -1, -1, -1]
var ac_swing := true
var ac_timer := 0
var ac_off_at := 0.0
var ac_hum := 55.0
var _ac_air: Array = []
var _ac_snd: AudioStreamPlayer3D
## Air conditioner zones (1.8): 0 = 1층, 1 = 2층. The ac_* vars hold the zone in focus; ac_zone_set
## swaps them in and out.
const AC_ZV := ["ac_on", "ac_mode", "ac_set", "ac_fan", "ac_room", "ac_used", "ac_swing", "ac_timer", "ac_off_at", "ac_hum", "ac_vanes", "ac_led", "_ac_pwr", "_ac_scr", "_ac_hi", "_ac_l", "_ac_air", "_ac_snd", "_ac_t"]
var ac_zone := 0
## 1.22: each wall controller by its usable id, so a click on its keys can be found on screen.
var ac_ctl := {}
var _ac_zones: Array = [{}]
## Something the controller wants said on screen (the off-timer ran out, a timer was set).
signal ac_note(msg: String)
const WEEK := ["일", "월", "화", "수", "목", "금", "토"]


func _process(dt: float) -> void:
	_time += dt
	for fc in floor_coins:
		var n: Node3D = fc[0]
		n.rotation.y += dt * 1.2
		(n.get_child(0) as Node3D).scale = Vector3.ONE * (0.6 + 0.4 * absf(sin(_time * 2.4 + float(fc[1]))))
	var z0 := ac_zone
	var running := false
	for z in _ac_zones.size():
		ac_zone_set(z)
		running = running or ac_on
		_ac_t += dt
		var open := 0.0
		if ac_on:
			open = 28.0 + ac_fan_now() * 7.0 + (sin(_ac_t * 0.7) * 14.0 if ac_swing else 0.0)
		for v in ac_vanes:
			(v as Node3D).rotation_degrees.x = move_toward((v as Node3D).rotation_degrees.x, -open, dt * 40.0)
	ac_zone_set(z0)
	if _out_fan != null:
		_out_spd = move_toward(_out_spd, 14.0 if running else 0.0, dt * 5.0)
		_out_fan.rotation.z += _out_spd * dt
	_fire_tick(dt)
	_clk_t -= dt
	if _clk_t <= 0.0:
		_clk_t = 0.25
		_tick_clock()
		for z in _ac_zones.size():
			ac_zone_set(z)
			_ac_tick()
		ac_zone_set(z0)
	_coin_t -= dt
	if _coin_t <= 0.0:
		_coin_t = 30.0
		_tick_clock()
		if force_dawn == false and force_weather == "":
			tick_phase()
		if floor_coins.size() < 3:
			spawn_floor_coin()
		refresh_special()
		if Save.today() != _todo_day:
			refresh_todo()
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


func fx_prompt(id: String) -> String:
	var p := id.split(":")
	var o: Object = fx.get(p[1] if p.size() > 1 else "")
	return str(o.call("fx_prompt", id)) if o != null else ""


func fx_use(id: String) -> String:
	var p := id.split(":")
	var o: Object = fx.get(p[1] if p.size() > 1 else "")
	return str(o.call("fx_use", id)) if o != null else ""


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
func _door(id: String, hinge: Vector3, w: float, h: float, rot_y: float, swing: float, m: Material, zoff := 0.0) -> Node3D:
	var pv := Node3D.new()
	pv.position = hinge
	pv.rotation_degrees.y = rot_y
	add_child(pv)
	Mk.box(pv, Vector3(w - 0.01, h, 0.045), Vector3(w / 2.0, h / 2.0, zoff), m)
	# while the door stands open its leaf can be used to shut it again
	var shut := Mk.solid(pv, Vector3(w, h, 0.1), Vector3(w / 2.0, h / 2.0, zoff))
	shut.collision_layer = 0
	shut.set_meta("use", "shut:" + id)
	doors[id] = {"pivot": pv, "rot": rot_y, "swing": swing, "open": false, "block": null, "shut": shut, "w": w}
	return pv


func is_open(id: String) -> bool:
	return doors.has(id) and bool(doors[id].open)


func open_door(id: String, quiet := false) -> void:
	if not doors.has(id) or bool(doors[id].open):
		return
	var d: Dictionary = doors[id]
	d.open = true
	d.was = true
	var tw := create_tween()
	tw.tween_property(d.pivot, "rotation_degrees:y", float(d.rot) + float(d.swing), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if d.block != null:
		d.block_layer = (d.block as StaticBody3D).collision_layer
		(d.block as StaticBody3D).collision_layer = 0
	if id != "up" and usables.has(id):
		d.use_layer = (usables[id] as StaticBody3D).collision_layer
		(usables[id] as StaticBody3D).collision_layer = 0
	(d.shut as StaticBody3D).collision_layer = 16
	if not quiet:
		Sfx.play("door")


## True once the door has been opened this time round (it can be opened again after shutting it).
func unlocked(id: String) -> bool:
	return doors.has(id) and bool(doors[id].get("was", false))


## Swings an open door shut and makes it solid again.
func close_door(id: String, quiet := false) -> void:
	if not doors.has(id) or not bool(doors[id].open):
		return
	var d: Dictionary = doors[id]
	d.open = false
	var tw := create_tween()
	tw.tween_property(d.pivot, "rotation_degrees:y", float(d.rot), 0.7).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	if d.block != null:
		(d.block as StaticBody3D).collision_layer = int(d.get("block_layer", 8))
	if usables.has(id) and d.has("use_layer"):
		(usables[id] as StaticBody3D).collision_layer = int(d.use_layer)
	(d.shut as StaticBody3D).collision_layer = 0
	if id == "eps":
		eps_led.albedo_color = Color("#ff4a3d")
		eps_led.emission = Color("#ff4a3d")
	if not quiet:
		Sfx.play("door", -2.0, 0.85)


## False while someone stands where the shut door would swing to.
func door_clear(id: String, p: Vector3) -> bool:
	if not doors.has(id):
		return true
	var d: Dictionary = doors[id]
	var pv: Node3D = d.pivot
	var a := Vector2(pv.global_position.x, pv.global_position.z)
	var dir := Basis(Vector3.UP, deg_to_rad(float(d.rot))) * Vector3.RIGHT
	var b := a + Vector2(dir.x, dir.z) * float(d.w)
	var q := Vector2(p.x, p.z)
	var t := clampf((q - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
	return q.distance_to(a.lerp(b, t)) > 0.34


## 1.16.0: 화재 발신기를 누르면 문이 모두 열린다 (EPS실, 상황실, 자동문까지). 복구하면 닫히고, 원래 못 열던 문은 다시
## 잠긴다. 그 문 안쪽에 사람이 있으면 나올 때까지 열어 둔다.
var fire_open := false
var _fire_doors: Array = []  # [문, 그 전에 열어 본 적이 있었는지]
var _fire_t := 0.0


func fire_doors(on: bool) -> void:
	if on == fire_open:
		return
	fire_open = on
	if on:
		for id in doors:
			if id == "dev" or is_open(id):
				continue
			var had := unlocked(id)
			var again := false
			for e in _fire_doors:
				again = again or e[0] == id
			if not again:
				_fire_doors.append([id, had])
			if id == "eps":
				eps_open(true)
			else:
				open_door(id, true)
		Sfx.play("door", 2.0, 0.8)
	_fire_t = 1.5
	if ctrl != null:
		ctrl.doors_hold(on)


func _fire_tick(dt: float) -> void:
	if fire_open or _fire_doors.is_empty():
		return
	_fire_t -= dt
	if _fire_t > 0.0:
		return
	_fire_t = 0.5
	var m: Node = get_parent()
	if m.get("player") == null:
		return
	var me: Vector3 = (m.get("player") as Node3D).global_position
	var zone := Comms.zone_of(me)
	# in the shop, in the street or in one of the shops there: no locked door between you and the way out
	var outside: bool = zone in [5, 6] or (zone == 1 and me.z > -1.0 and me.x > -4.5)
	for e in _fire_doors.duplicate():
		var id: String = e[0]
		var had: bool = e[1]
		if not is_open(id):
			_fire_doors.erase(e)
			continue
		var may: bool = had or id in ["room", "locker_door"] or bool(m.call("may_open", id))
		if door_clear(id, me) and (may or outside):
			close_door(id, true)
			doors[id].was = had
			_fire_doors.erase(e)
			Sfx.play("door", -10.0, 0.85)


## A small lock box with a status light, on a door.
func _lock(pv: Node3D, gate: String, x: float, side := 1.0, zc := 0.0) -> void:
	Mk.box(pv, Vector3(0.08, 0.13, 0.02), Vector3(x, 1.24, zc + side * 0.033), Mk.mat(Color("#1d1f24"), 0.5))
	var led := Mk.sph(pv, 0.009, Vector3(x, 1.285, zc + side * 0.045), Mk.glow(Color("#ff4a3d"), 3.0), Vector3(1, 1, 0.6), 10)
	leds[gate] = led
	for gx in 3:
		for gy in 2:
			Mk.box(pv, Vector3(0.014, 0.012, 0.004), Vector3(x - 0.02 + gx * 0.02, 1.215 - gy * 0.022, zc + side * 0.045), Mk.mat(Color("#8a8d93"), 0.4, 0.5))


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
	phase = phase_now()
	if force_dawn:
		phase = "dawn"
	dawn = phase == "dawn"
	if force_weather != "":
		weather = force_weather
	real_weather = weather
	limited = Plush.limited_at(day)
	_staff_door()
	_corridor()
	_shop_board()
	var first_out := get_child_count()
	_street()
	_facade_front()
	_outside_only(first_out)
	_super_layers()
	_shop_details()
	_second_floor()
	up = Upstairs.new()
	up.fl = self
	add_child(up)
	up.build()
	SEATS = SEATS0.duplicate()
	ctrl = ControlRoom.new()
	ctrl.fl = self
	add_child(ctrl)
	ctrl.build()
	lift = Elevator.new()
	lift.fl = self
	lift.main = get_parent()
	add_child(lift)
	lift.build()
	hvac = Hvac.new()
	hvac.fl = self
	add_child(hvac)
	hvac.build()
	wc = Restroom.new()
	wc.fl = self
	add_child(wc)
	var wc_at := [Mk.rec.size(), get_child_count()]
	wc.build()
	set_meta("wc_built", wc_at + [Mk.rec.size(), get_child_count()])
	aud = Aud.new()
	aud.fl = self
	add_child(aud)
	aud.build()
	_storage()
	_dev_room()
	_my_room()
	_keys_board()
	_stamp_card()
	_todo_paper()
	fire = FireSys.new()
	fire.fl = self
	add_child(fire)
	fire.build()
	capsule = Capsule.new()
	capsule.position = Vector3(-3.1, 0, -0.79)
	capsule.rotation_degrees.y = 0.0
	add_child(capsule)
	capsule.build()
	for k in 2:
		spawn_floor_coin()
	_coin_t = 240.0
	_block(Vector3(0.56, 1.6, 0.5), Vector3(-3.1, 0.8, -0.79))
	_usable("capsule", Vector3(0.5, 0.9, 0.12), Vector3(-3.1, 0.6, -0.57))
	SEATS.append_array(wc.seats)
	for k in SEATS.size():
		_usable("sit:%d" % k, Vector3(0.36, 0.14, 0.36), (SEATS[k][0] as Vector3) - Vector3(0, 0.05, 0))
	wxfx = Wx.new()
	wxfx.fl = self
	add_child(wxfx)
	wxfx.build()
	apply_weather()
	refresh()


## Street lights light only the street: the shop's floor and walls already have 8 lights on them,
## the most one object takes on the mobile renderer.
func _outside_only(from: int) -> void:
	for i in range(from, get_child_count()):
		var c := get_child(i)
		if c is Light3D:
			(c as Light3D).light_cull_mask = 2
		_layer_all(c)


func _layer_all(n: Node) -> void:
	if n is VisualInstance3D and not (n is Light3D):
		preload("res://scripts/render_layers.gd").set_mask(n as VisualInstance3D, 3)
	for c in n.get_children():
		_layer_all(c)


## Fewer raindrops and snowflakes on the low graphics setting.
var shadow_lights: Array = []
## Light that comes in through the dev room window: [light, energy per time of day].
var window_lights: Array = []


func set_quality(q: int) -> void:
	for l in shadow_lights:
		(l as Light3D).shadow_enabled = q >= 2
	for p in particles:
		(p as GPUParticles3D).amount_ratio = 0.45 if q == 0 else 1.0
	_fx_q = 0.45 if q == 0 else 1.0
	_weather_tune()


var _fx_q := 1.0


func _staff_door() -> void:
	# 1.25.0: 호두나무 문틀과 문, 황동 손잡이 · 발판 · 이름판
	var metal := Lux.walnut_dark()
	for x in [-2.585, -1.815]:
		Mk.box(self, Vector3(0.07, 2.12, 0.16), Vector3(x, 1.06, -1.12), metal)
	Mk.box(self, Vector3(0.84, 0.07, 0.16), Vector3(-2.2, 2.085, -1.12), metal)
	# the leaf turns on the corridor face of the frame, so it never swings through the jamb (1.8)
	var pv := _door("staff", Vector3(-2.55, 0, -1.2), 0.7, 2.04, 0.0, 90.0, Lux.walnut(), 0.0225)
	Mk.box(pv, Vector3(0.66, 0.2, 0.004), Vector3(0.35, 0.12, 0.0475), Lux.brass())
	for sd in [1.0, -1.0]:
		for r: Array in [[Vector3(0.5, 0.02, 0.006), Vector3(0.35, 1.84, 0.0475)], [Vector3(0.5, 0.02, 0.006), Vector3(0.35, 0.36, 0.0475)],
				[Vector3(0.02, 1.46, 0.006), Vector3(0.11, 1.1, 0.0475)], [Vector3(0.02, 1.46, 0.006), Vector3(0.59, 1.1, 0.0475)]]:
			Mk.box(pv, r[0], Vector3((r[1] as Vector3).x, (r[1] as Vector3).y, 0.0225 + sd * ((r[1] as Vector3).z - 0.0225)), Lux.walnut_dark())
	Mk.box(pv, Vector3(0.36, 0.13, 0.005), Vector3(0.35, 1.62, 0.0525), Mk.mat(Color("#c9a663"), 0.28, 0.85))
	_text(pv, "STAFF ONLY", Vector3(0.35, 1.64, 0.0555), 64, Color("#2b1f12"), Mk.font_b, 0.0006)
	_text(pv, "직원 전용", Vector3(0.35, 1.595, 0.0555), 44, Color("#3d2c1a"), Mk.font_b, 0.0006)
	for sd in [1.0, -1.0]:
		Mk.box(pv, Vector3(0.03, 0.2, 0.04), Vector3(0.62, 1.0, 0.0225 + sd * 0.042), Lux.brass())
	_lock(pv, "staff", 0.62, 1.0, 0.0225)
	_note(pv, "staff", Vector3(0.33, 1.3, 0.0485), 0.0, 0.34)
	var blk := _block(Vector3(0.7, 2.1, 0.2), Vector3(-2.2, 1.05, -1.16))
	doors.staff.block = blk
	_usable("staff", Vector3(0.7, 2.0, 0.12), Vector3(-2.2, 1.0, -1.08))


func _corridor() -> void:
	# 1.25.0: 따뜻한 회벽, 가게와 같은 돌 바닥, 호두나무 판벽, 크림색 천장에 묻힌 등
	var cw := Lux.plaster(Color("#cdc3b2"))
	var concrete := Mk.mat(Color("#7c7a75"), 0.85)
	var dark := Mk.mat(Color("#0b0c0e"), 1.0)
	Mk.box(self, Vector3(0.1, 2.9, 2.75), Vector3(-2.75, 1.45, -2.495), cw)
	# right wall, with the door to 내 방 (1.22: 문을 0.575 → 0.655 m로 넓혔다. 가게 벽과 2층 계단 벽 사이가 그만큼뿐이다)
	Mk.box(self, Vector3(0.1, 2.9, 0.085), Vector3(0.05, 1.45, -1.1625), cw)
	Mk.box(self, Vector3(0.1, 2.9, 2.0), Vector3(0.05, 1.45, -2.87), cw)
	Mk.box(self, Vector3(0.1, 0.9, 0.665), Vector3(0.05, 2.45, -1.5375), cw)
	Mk.box(self, Vector3(1.94, 2.9, 0.1), Vector3(-1.83, 1.45, -3.87), cw)
	var ceil := Lux.plaster(Color("#efebe3"))
	Mk.box(self, Vector3(1.82, 0.06, 2.65), Vector3(-1.79, 2.93, -2.495), ceil)
	Mk.box(self, Vector3(0.85, 0.06, 1.38), Vector3(-0.425, 2.93, -1.86), ceil)
	var fl := _surf("floor_terrazzo", 1.0 / 1.2, 0.3, "floor_terrazzo_n", 0.3, "floor_terrazzo_r", Color.WHITE, 0.45)
	var lx := Node3D.new()
	add_child(lx)
	for w: Array in [[Vector3(-1.76, 0, -1.17), Vector3(-0.045, 0, -1.17), Vector3.FORWARD], [Vector3(-2.7, 0, -1.17), Vector3(-2.7, 0, -1.62), Vector3.RIGHT],
			[Vector3(-1.86, 0, -3.82), Vector3(-0.9, 0, -3.82), Vector3.BACK], [Vector3(-0.9, 0, -1.99), Vector3(-0.9, 0, -3.778), Vector3.LEFT]]:
		Lux.wainscot(lx, w[0], w[1], w[2], 0.9, (w[0] as Vector3).distance_to(w[1]) > 0.5)
	Mk.merge(lx)
	Mk.box(self, Vector3(2.7, 0.02, 0.78), Vector3(-1.35, -0.01, -1.56), fl)
	Mk.box(self, Vector3(1.9, 0.02, 1.87), Vector3(-0.95, -0.01, -2.885), fl)

	# 1.17.0: the stairs down to 지하 창고 (left) are a whole flight like the one in 2층, with a chain across until you
	# may go down
	_flight_down(Vector3.ZERO, -2.3, -1.0, -1.95, -3.82, "hall", ["지하 창고", "B1"], null)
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
	_brass_sign(Vector3(-2.7, 1.95, -2.5), 90.0, 0.52, 0.16)
	_text(self, "B1 지하 창고 ↓", Vector3(-2.681, 1.95, -2.5), 72, Color("#d9b36a"), Mk.font_b, 0.0006, 90.0)
	_block(Vector3(0.82, 2.0, 1.9), Vector3(-2.3, 1.0, -2.88))
	_usable("down", Vector3(0.78, 1.0, 1.8), Vector3(-2.3, 0.35, -2.87))

	# stairs up to 2층 (right), behind a door that wants the STAFF 상위 키
	# (1.19.0: 2 cm in front of the stairwell's own wall, the two faces were in one plane)
	Mk.box(self, Vector3(0.08, 2.9, 1.87), Vector3(-0.86, 1.45, -2.885), cw)
	Mk.box(self, Vector3(0.1, 2.9, 0.06), Vector3(-0.8, 1.45, -1.95), cw)
	Mk.box(self, Vector3(0.1, 2.9, 0.06), Vector3(-0.05, 1.45, -1.95), cw)
	Mk.box(self, Vector3(0.65, 0.88, 0.06), Vector3(-0.425, 2.46, -1.95), cw)
	# 1.17.0: a whole flight up behind it, to 2층's own door (there were nine steps and a wall)
	ControlRoom.stairwell(self, Vector3(-0.41, 0, -1.98), 90.0, true, 0.74, 0.74, ["2층 홀", "1", "2"])
	# (it opens to 88°: at 95° the leaf went 3 cm into the stairwell's wall)
	var pv := _door("up", Vector3(-0.75, 0, -1.95), 0.65, 2.0, 0.0, 88.0, Lux.walnut())
	Mk.box(pv, Vector3(0.34, 0.2, 0.006), Vector3(0.325, 1.6, 0.026), Mk.mat(Color("#c9a663"), 0.4, 0.5))
	_text(pv, "2층", Vector3(0.325, 1.64, 0.03), 96, Color("#2b2117"), Mk.font_b, 0.0006)
	_text(pv, "STAFF ONLY", Vector3(0.325, 1.56, 0.03), 40, Color("#2b2117"), Mk.font_b, 0.0006)
	Mk.box(pv, Vector3(0.03, 0.2, 0.04), Vector3(0.58, 1.0, 0.042), Lux.brass())
	_lock(pv, "up", 0.58)
	_note(pv, "up", Vector3(0.3, 1.33, 0.026), 0.0, 0.32)
	_block(Vector3(0.86, 2.0, 1.92), Vector3(-0.45, 1.0, -2.89))
	_usable("up", Vector3(0.65, 2.0, 0.12), Vector3(-0.425, 1.0, -1.92))

	# back wall: staff notices, a mop bucket with its wringer, a string mop, the fuse box
	Mk.box(self, Vector3(0.56, 0.42, 0.02), Vector3(-1.37, 1.45, -3.81), Lux.walnut_dark())
	Mk.box(self, Vector3(0.5, 0.36, 0.01), Vector3(-1.37, 1.45, -3.797), Mk.mat(Color("#c49a66"), 0.95))
	Mk.box(self, Vector3(0.4, 0.28, 0.003), Vector3(-1.37, 1.45, -3.79), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, -1.5))
	_text(self, "직원 안내", Vector3(-1.37, 1.535, -3.786), 84, Color("#c8323d"), Mk.font_pen, 0.0006)
	var rules := "1  인형이 적으면 채워 넣기\n2  교환기 화면 매일 보기\n3  2층 문은 STAFF 상위 키로\n4  창고 불은 끄고 나오기\n5  창고 안쪽 문은 열지 말 것"
	var rl := _text(self, rules, Vector3(-1.535, 1.425, -3.786), 54, Color("#2b2723"), Mk.font_b, 0.0005)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rl.line_spacing = 4
	Mk.sph(self, 0.012, Vector3(-1.37, 1.575, -3.785), Mk.mat(Color("#c8323d"), 0.4), Vector3(1, 1, 0.5), 10)
	_mop_bucket(Vector3(-1.1, 0, -3.57), dark)
	# 1.22: 대걸레는 양동이 물 칸에 꽂아 둔다 (바닥에 펼쳐 두었을 때 가닥이 계단 난간 밑으로 들어갔다)
	_mop(Vector3(-1.19, 0.25, -3.57), Vector3(-0.99, 1.26, -3.79), true)
	_block(Vector3(0.42, 1.0, 0.32), Vector3(-1.1, 0.5, -3.57))
	_fuse_box()

	# 1.25.0: 맨 전구 대신 천장에 묻힌 둥근 등 셋 (불빛은 전과 같은 자리)
	var hg := lamp_glow("hall", Color("#fff0d8"), 2.6)
	for p in [Vector3(-1.35, 2.9, -1.56), Vector3(-1.35, 2.9, -2.9), Vector3(-0.42, 2.9, -1.56)]:
		Lux.downlight(self, p, hg, 0.05)
	_bulb = _light(Vector3(-1.35, 2.55, -2.5), 3.8, 0.72, Color(1.0, 0.88, 0.7))
	lamp_add("hall", _bulb)

	_block(Vector3(0.2, 3.0, 2.8), Vector3(-2.8, 1.5, -2.5))
	_block(Vector3(0.2, 3.0, 0.1), Vector3(0.1, 1.5, -1.155))
	_block(Vector3(0.2, 3.0, 2.03), Vector3(0.1, 1.5, -2.885))
	_block(Vector3(3.0, 3.0, 0.2), Vector3(-1.35, 1.5, -3.92))


## Chalkboard by the front door: 오늘의 가게.
func _shop_board() -> void:
	board_l = _chalkboard(Vector3(0.55, 1.58, 4.435), 180.0, 1.12, 0.78, 118)
	_usable("board", Vector3(1.1, 0.78, 0.1), Vector3(0.55, 1.58, 4.38))


## A wall chalkboard: wooden frame with screws, smudged slate, a chalk tray with chalk and an eraser.
## Returns the chalk writing (left-aligned from the frame's inner edge, wraps inside the board).
func _chalkboard(pos: Vector3, rot_y: float, w: float, h: float, px: int) -> Label3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	add_child(n)
	var fw := 0.045
	var wood := _surf("wood", 0.8, 0.62, "wood_n", 0.6, "", Color("#a06d45"))
	Mk.box(n, Vector3(w - 0.02, h - 0.02, 0.012), Vector3(0, 0, -0.014), Mk.mat(Color("#3b2a1c"), 0.9))
	Mk.box(n, Vector3(w - fw * 2.0 + 0.012, h - fw * 2.0 + 0.012, 0.006), Vector3(0, 0, -0.005), _slate_mat())
	var screw := Mk.mat(Color("#b9b4aa"), 0.35, 0.8)
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(w, fw, 0.03), Vector3(0, sg * (h - fw) / 2.0, 0.0), wood)
		Mk.box(n, Vector3(fw, h - fw * 2.0, 0.03), Vector3(sg * (w - fw) / 2.0, 0, 0.0), wood)
		for tg in [-1.0, 1.0]:
			Mk.cyl(n, 0.0055, 0.004, Vector3(sg * (w - fw) / 2.0, tg * (h - fw) / 2.0, 0.016), screw, Vector3(90, 0, 0), -1.0, 12)
	# chalk tray along the bottom rail, a little chalk dust, four sticks and an eraser
	var ty := -h / 2.0 + 0.002
	Mk.box(n, Vector3(w * 0.9, 0.012, 0.075), Vector3(0, ty - 0.006, 0.02), wood)
	Mk.box(n, Vector3(w * 0.9, 0.024, 0.008), Vector3(0, ty, 0.054), wood)
	Mk.box(n, Vector3(w * 0.8, 0.002, 0.05), Vector3(0, ty + 0.001, 0.018), Mk.mat(Color("#cfd1ca"), 0.98))
	var cols := [Color("#f4f2ea"), Color("#f4f2ea"), Color("#f3d35b"), Color("#f2a7b8")]
	for i in cols.size():
		Mk.cyl(n, 0.0055, 0.07 - i * 0.008, Vector3(-w * 0.32 + i * 0.085, ty + 0.0075, 0.022 + (i % 2) * 0.012), Mk.mat(cols[i], 0.95), Vector3(0, 8.0 - i * 7.0, 90), -1.0, 10)
	Mk.box(n, Vector3(0.12, 0.02, 0.045), Vector3(w * 0.26, ty + 0.01, 0.024), Mk.fabric(Color("#4a4f5c")))
	Mk.box(n, Vector3(0.12, 0.014, 0.045), Vector3(w * 0.26, ty + 0.027, 0.024), wood)
	var l := Mk.label(n, "", Vector3(-w / 2.0 + fw + 0.045, 0.01, 0.001), px, Color(0.96, 0.95, 0.9, 0.93), Mk.font_hand, 0.00062)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.line_spacing = 4
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = (w - fw * 2.0 - 0.09) / 0.00062
	return l


static var _slate: StandardMaterial3D


## Dark green slate with the cloudy marks old chalk leaves behind.
static func _slate_mat() -> StandardMaterial3D:
	if _slate != null:
		return _slate
	var nz := FastNoiseLite.new()
	nz.frequency = 0.012
	nz.fractal_octaves = 4
	var g := Gradient.new()
	g.set_color(0, Color("#1f2f28"))
	g.set_color(1, Color("#41554b"))
	g.add_point(0.62, Color("#293b33"))
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 384
	t.seamless = true
	t.noise = nz
	t.color_ramp = g
	_slate = StandardMaterial3D.new()
	_slate.albedo_texture = t
	_slate.roughness = 0.93
	_slate.uv1_scale = Vector3(3, 2, 1)
	return _slate


func set_board(text: String) -> void:
	board_l.text = text.replace("\n\n", "\n \n")


# --- outside ------------------------------------------------------------------------

func _sky_col() -> Color:
	return Wx.sky(weather, phase)


## Time of day in Seoul (UTC+9), whatever the device's own time zone is.
static func phase_now() -> String:
	var h := fmod(Time.get_unix_time_from_system() / 3600.0 + 9.0, 24.0)
	if h >= 5.0 and h < 7.0:
		return "dawn"
	if h >= 7.0 and h < 17.5:
		return "day"
	if h >= 17.5 and h < 19.5:
		return "dusk"
	return "night"


## The controller in 상황실: one kind, or "" to follow the real weather again.
func pick_weather(k: String) -> void:
	wx_pick = k if Wx.T.has(k) else ""
	weather = wx_pick if wx_pick != "" else real_weather
	apply_weather()


var _asph := {}

## 1.22: the road's asphalt: fine grey grit (a noise texture) instead of one flat colour; wet, darker and shining.
func _asphalt(wet: bool) -> StandardMaterial3D:
	if _asph.has(wet):
		return _asph[wet]
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.09
	fn.fractal_octaves = 4
	fn.seed = 7
	nt.noise = fn
	var g := Gradient.new()
	g.set_color(0, Color("#1b1d22"))
	g.set_color(1, Color("#3c3e44"))
	nt.color_ramp = g
	var m := StandardMaterial3D.new()
	m.albedo_texture = nt
	m.albedo_color = Color(0.7, 0.7, 0.72) if wet else Color.WHITE
	m.roughness = 0.15 if wet else 0.9
	m.metallic = 0.2 if wet else 0.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.8, 0.8, 0.8)
	_asph[wet] = m
	return m


## Shows the current weather and time of day outside.
func apply_weather() -> void:
	dawn = phase == "dawn"
	var wet := Wx.has(weather, "wet")
	var white := Wx.has(weather, "white")
	_weather_tune()
	for n in snow_cover:
		(n as Node3D).visible = white
	for n in puddles:
		(n as Node3D).visible = wet
	for g in [street_ground] + street_ends:
		(g as MeshInstance3D).material_override = _asphalt(wet)
	var lamp_on := phase == "night" or phase == "dusk" or weather in ["storm", "fog"] or (phase == "dawn" and Wx.num(weather, "grey") > 0.5)
	for nl in night_lights:
		(nl[0] as OmniLight3D).light_energy = float(nl[1]) if lamp_on else 0.0
	if street != null:
		street.night(lamp_on)
	light_now(0.0)
	if wxfx != null:
		wxfx.refresh()
	outside_changed.emit()


## The sky, the sun and the light through the windows; flash 0..1 is lightning on top of it.
func light_now(flash: float) -> void:
	var bright: float = {"night": 0.35, "dawn": 0.8, "day": 1.3, "dusk": 0.9}[phase]
	var sky := Wx.sky_mat()
	Wx.paint_sky(sky, weather, phase, _sky_col(), bright + 0.4, flash)
	for sk in skies:
		(sk as MeshInstance3D).material_override = sky
	if view_mat != null:
		view_mat.albedo_texture = view_texs[1 if phase == "night" else 0]
		var vc: Color = {"night": Color.WHITE, "dawn": Color("#b9a3a0"), "day": Color("#f4f6f8"), "dusk": Color("#b0877a")}[phase]
		view_mat.albedo_color = vc.lerp(Color("#8e959d"), 0.45 * Wx.num(weather, "grey") if phase == "day" else 0.0).lerp(Color.WHITE, flash * 0.5)
	var wk := Wx.num(weather, "win")
	var wcol: Color = {"night": Color("#9fb4e0"), "dawn": Color("#ffd9c8"), "day": Color("#eef4ff"), "dusk": Color("#ffc09a")}[phase]
	for wl in window_lights:
		(wl[0] as Light3D).light_energy = float((wl[1] as Dictionary)[phase]) * (wk if phase != "night" else 1.0) + flash * 1.6
		(wl[0] as Light3D).light_color = wcol if flash <= 0.0 else Color("#cfdcff")
	sun.visible = phase != "night" or flash > 0.0
	sun.light_energy = float({"night": 0.0, "dawn": 0.5, "day": 1.1, "dusk": 0.6}[phase]) * Wx.num(weather, "sun") + flash * 2.2
	sun.light_color = {"night": Color.WHITE, "dawn": Color("#ffd2c0"), "day": Color("#fff6e8"), "dusk": Color("#ffb07a")}[phase] if flash <= 0.0 else Color("#d3deff")


## Called now and then: the time of day moves on. Returns true when it changed.
func tick_phase() -> bool:
	var p := stage_phase if stage_phase != "" else phase_now()
	if p == phase:
		return false
	phase = p
	apply_weather()
	return true


func _weather_fx(center: Vector3, ext: Vector3, fall: float) -> void:
	for kind in ["rain", "snow"]:
		var p := _weather_one(kind, center, ext, fall)
		(fx_rain if kind == "rain" else fx_snow).append(p)


func _weather_one(kind: String, center: Vector3, ext: Vector3, fall: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(ext.x, 0.05, ext.z)
	# not indoors, not under the stall's tarp or the 슈퍼's awning, and not right before your eyes
	var dm := Wx.fall_mat(center.z - ext.z + (0.02 if center.x < 15.0 else -0.35))
	# as many to the square metre whatever the size of the place
	var area := ext.x * ext.z * 4.0 / 34.6
	if kind == "rain":
		p.amount = int(540 * area)
		pm.spread = 2.0
		pm.gravity = Vector3(0, -2.0, 0)
		p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
		var bm := BoxMesh.new()
		bm.size = Vector3(0.006, 0.2, 0.006)
		dm.set_shader_parameter("col", Color(0.8, 0.86, 0.95, 0.35))
		bm.material = dm
		p.draw_pass_1 = bm
	else:
		p.amount = int(440 * area)
		pm.spread = 30.0
		var sm := SphereMesh.new()
		sm.radius = 0.014
		sm.height = 0.028
		sm.radial_segments = 6
		sm.rings = 3
		dm.set_shader_parameter("col", Color(1, 1, 1, 0.9))
		sm.material = dm
		p.draw_pass_1 = sm
	p.process_material = pm
	p.position = center
	p.visibility_aabb = AABB(Vector3(-ext.x - 6, -fall - 1, -ext.z - 2), Vector3(ext.x * 2 + 12, fall + 2, ext.z * 2 + 4))
	p.emitting = false
	p.visible = false
	p.set_meta("at", center)
	p.set_meta("ext", ext)
	p.set_meta("fall", fall)
	add_child(p)
	return p


## How much rain and snow falls now, how fast, and how far the wind carries it sideways.
func _weather_tune() -> void:
	var wind := Wx.num(weather, "wind")
	for kind in ["rain", "snow"]:
		var much := Wx.num(weather, kind)
		for q in (fx_rain if kind == "rain" else fx_snow):
			var p: GPUParticles3D = q
			p.emitting = much > 0.0
			p.visible = much > 0.0
			if much <= 0.0:
				continue
			var pm: ParticleProcessMaterial = p.process_material
			var fall: float = p.get_meta("fall")
			var side := 0.0
			if kind == "rain":
				# drizzle falls slower and finer than a downpour
				var v := lerpf(3.6, 7.2, clampf(much * 1.6, 0.0, 1.0))
				side = wind * 3.4
				pm.direction = Vector3(0.08 + side / v, -1, 0)
				pm.initial_velocity_min = v * 0.92
				pm.initial_velocity_max = v * 1.06
				p.lifetime = fall / v
				(p.draw_pass_1 as BoxMesh).size.y = lerpf(0.07, 0.24, clampf(much * 1.4, 0.0, 1.0))
			else:
				var v := lerpf(0.55, 1.7, wind)
				side = 0.04 + wind * 3.2
				pm.direction = Vector3(side / v, -1, 0)
				pm.spread = lerpf(30.0, 12.0, wind)
				pm.initial_velocity_min = v * 0.8 * Vector2(side / v, 1).length()
				pm.initial_velocity_max = v * 1.15 * Vector2(side / v, 1).length()
				pm.gravity = Vector3(wind * 0.8, -0.15, 0)
				p.lifetime = fall / v
			p.preprocess = p.lifetime
			p.amount_ratio = clampf(much * _fx_q, 0.02, 1.0)
			# started upwind, so the middle of the street gets its share
			p.position = (p.get_meta("at") as Vector3) - Vector3(side * p.lifetime * 0.5, 0, 0)
			p.restart()


## The buildings across the alley (1.14.3, made over): three of them side by side, each its own wall
## (red brick, beige tiles, painted render) and height. Shops at street level (골목 문화회관's entrance
## down, the 철물점 behind the 포장마차, an empty shop to let with its insides showing), flats above:
## windows with a surround, a stone sill and two aluminium sashes, some with a security grille or an
## outdoor unit on a bracket; yellow gas pipes along every floor, drain pipes, parapets, a water tank.
## w, h: the whole row; seed 41 is the alley, other seeds a backdrop out of a window.
func _facade(center: Vector3, w: float, h: float, _rows: int, _cols: int, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var fc := Node3D.new()
	add_child(fc)
	var zf := center.z - 0.1
	var x0 := center.x - w / 2.0
	var y0 := center.y - h / 2.0
	var gh := 2.9
	var fh := 2.7
	var stone := Mk.mat(Color("#55524d"), 0.75)
	var gas := Mk.mat(Color("#e2b326"), 0.45, 0.2)
	var pipe := Mk.mat(Color("#9a958d"), 0.6)
	var conc := Mk.mat(Color("#8d8880"), 0.85)
	# [left x, width, floors, wall, window w, h, per floor, surround]
	var plan := [
		[0.0, w * 0.35, 3, Mk.tex_mat(_wall_tex("brick"), 0.9, Vector3(w * 0.35, 3.0 * fh + 0.6, 1)), 0.9, 1.2, 4, Mk.mat(Color("#d9d3c6"), 0.7)],
		[w * 0.35, w * 0.32, 2, Mk.tex_mat(_wall_tex("tile"), 0.6, Vector3(w * 0.32 / 0.45, (2.0 * fh + 0.6) / 0.45, 1)), 1.4, 1.3, 3, Mk.mat(Color("#8f8a82"), 0.6)],
		[w * 0.67, w * 0.33, 3, Mk.tex_mat(_wall_tex("render"), 0.85, Vector3(w * 0.33 / 1.5, (3.0 * fh + 0.6) / 1.5, 1)), 1.1, 1.35, 3, Mk.mat(Color("#cfcbc2"), 0.7)],
	]
	for bi in plan.size():
		var b: Array = plan[bi]
		var bx: float = x0 + float(b[0])
		var bw: float = b[1]
		var nf: int = b[2]
		var cx := bx + bw / 2.0
		var top := gh + nf * fh + 0.6
		# the wall over the shops, the shops' stone, a band at each floor, the parapet with its coping
		Mk.box(fc, Vector3(bw - 0.02, top - gh, 0.2), Vector3(cx, y0 + gh + (top - gh) / 2.0, center.z), b[3])
		if seed_n != 41 or bi == 1:
			Mk.box(fc, Vector3(bw - 0.02, gh, 0.2), Vector3(cx, y0 + gh / 2.0, center.z), stone)
		Mk.box(fc, Vector3(bw, 0.3, 0.3), Vector3(cx, y0 + gh, zf - 0.05), conc)
		for f in range(1, nf):
			Mk.box(fc, Vector3(bw, 0.1, 0.06), Vector3(cx, y0 + gh + f * fh, zf - 0.03), conc)
		Mk.box(fc, Vector3(bw, 0.08, 0.3), Vector3(cx, y0 + top + 0.04, zf + 0.05), conc)
		if seed_n == 41:
			# 1.24.4: 집마다 옆벽과 지붕. 밑에서 올려다봐도 앞면만 선 판처럼 보이지 않게, 뒤의 하늘 벽(z 14.2) 앞까지
			var dp := 14.05 - (center.z + 0.1)
			var u: float = [1.0, 0.45, 1.5][bi]
			var sm := Mk.tex_mat(_wall_tex(["brick", "tile", "render"][bi]), [0.9, 0.6, 0.85][bi], Vector3(dp / u, (top - gh) / u, 1))
			for sx: float in [bx + 0.1, bx + bw - 0.1]:
				Mk.box(fc, Vector3(0.2, top - gh + 0.08, dp), Vector3(sx, y0 + gh + (top - gh + 0.08) / 2.0, center.z + 0.1 + dp / 2.0), sm)
			var r0 := center.z + (2.0 if bi == 1 else 0.1)
			Mk.box(fc, Vector3(bw - 0.06, 0.2, 14.05 - r0), Vector3(cx, y0 + top - 0.1, (r0 + 14.05) / 2.0), conc)
			Mk.box(fc, Vector3(bw - 0.02, 0.5, 0.2), Vector3(cx, y0 + top + 0.15, 13.95), conc)
		if bi == 1:
			# the lower roof: a railing and a water tank on it
			for k in int(bw / 0.6) + 1:
				Mk.cyl(fc, 0.012, 0.9, Vector3(bx + 0.1 + k * (bw - 0.2) / int(bw / 0.6), y0 + top + 0.53, zf + 0.1), pipe, Vector3.ZERO, -1.0, 6)
			Mk.cyl(fc, 0.02, bw - 0.1, Vector3(cx, y0 + top + 0.98, zf + 0.1), pipe, Vector3(0, 0, 90), -1.0, 8)
			Mk.cyl(fc, 0.55, 1.1, Vector3(cx + 1.2, y0 + top + 0.63, center.z + 1.2), Mk.mat(Color("#2f6f8f"), 0.5), Vector3.ZERO, -1.0, 24)
			Mk.sph(fc, 0.55, Vector3(cx + 1.2, y0 + top + 1.18, center.z + 1.2), Mk.mat(Color("#2f6f8f"), 0.5), Vector3(1, 0.25, 1), 20)
			Mk.box(fc, Vector3(bw - 0.06, 0.2, 2.0), Vector3(cx, y0 + top - 0.1, center.z + 1.0), conc)
		# drain pipe at the right edge, gas riser at the left with a meter on each floor
		Mk.cyl(fc, 0.045, top - 0.2, Vector3(bx + bw - 0.18, y0 + (top - 0.2) / 2.0, zf - 0.07), pipe, Vector3.ZERO, -1.0, 10)
		Mk.cyl(fc, 0.02, top - 1.0, Vector3(bx + 0.16, y0 + 0.5 + (top - 1.0) / 2.0, zf - 0.05), gas, Vector3.ZERO, -1.0, 8)
		for f in nf:
			var yb := y0 + gh + f * fh
			var gy := yb + 0.32
			Mk.cyl(fc, 0.016, bw - 0.4, Vector3(cx + 0.04, gy, zf - 0.05), gas, Vector3(0, 0, 90), -1.0, 8)
			for k in int((bw - 0.4) / 1.2) + 1:
				Mk.box(fc, Vector3(0.03, 0.05, 0.05), Vector3(bx + 0.3 + k * 1.2, gy, zf - 0.025), pipe)
			Mk.box(fc, Vector3(0.22, 0.26, 0.14), Vector3(bx + 0.42, gy + 0.315, zf - 0.07), Mk.mat(Color("#c9c8c2"), 0.5, 0.2))
			Mk.box(fc, Vector3(0.12, 0.06, 0.004), Vector3(bx + 0.42, gy + 0.355, zf - 0.141), Mk.mat(Color("#1d1f23"), 0.3))
			# as many windows as fit with their surrounds (on the narrow street they stood in each other)
			var per: int = clampi(int((bw - 0.7) / (float(b[4]) + 0.34)), 1, int(b[6]))
			for c in per:
				var wx := bx + 0.45 + (c + 0.5) * (bw - 0.7) / per
				var roll := rng.randf()
				var opt := {
					"lit": 1 if roll < 0.32 else (2 if roll < 0.42 else 0),
					"curtain": rng.randf() < 0.6,
					"grille": (bi == 0 and f == 0) or rng.randf() < 0.15,
					"ac": f > 0 and rng.randf() < 0.35,
					"trim": b[7],
					"seed": seed_n * 100 + bi * 20 + f * 5 + c,
				}
				_win(fc, Vector3(wx, yb + 1.35, zf), float(b[4]), float(b[5]), -1.0, opt)
	# street level: what each shop is
	var sx0 := x0 + w * 0.175
	var sx1 := x0 + w * 0.505
	var sx2 := x0 + w * 0.835
	# left: a stationery shop, shutter down for the night, its sign over it
	# 1.14.4: the gas riser of each building comes up out of the pavement in a sleeve, with its valve
	for b in plan:
		var gx: float = x0 + float(b[0]) + 0.16
		# 1.24.4: 문화회관 앞 돌 걸레받이(3 cm) 앞으로 나와서 땅에 들어간다
		var gz := zf - (0.075 if seed_n == 41 and float(b[0]) == 0.0 else 0.05)
		Mk.cyl(fc, 0.02, 0.5, Vector3(gx, y0 + 0.25, gz), gas, Vector3.ZERO, -1.0, 8)
		Mk.cyl(fc, 0.034, 0.16, Vector3(gx, y0 + 0.08, gz), pipe, Vector3.ZERO, -1.0, 12)
		if gz < zf - 0.06:
			Mk.cyl(fc, 0.02, 0.06, Vector3(gx, y0 + 0.5, zf - 0.0625), gas, Vector3(90, 0, 0), -1.0, 8)
		Mk.cyl(fc, 0.032, 0.05, Vector3(gx, y0 + 0.95, zf - 0.05), Mk.mat(Color("#b98a1a"), 0.45, 0.4), Vector3.ZERO, -1.0, 10)
		Mk.box(fc, Vector3(0.1, 0.018, 0.014), Vector3(gx + 0.03, y0 + 0.95, zf - 0.094), Mk.mat(Color("#c8323d"), 0.5))
		for by in [0.6, 1.5, 2.3]:
			Mk.box(fc, Vector3(0.06, 0.02, 0.05), Vector3(gx, y0 + by, zf - 0.025), pipe)
	if seed_n == 41:
		# 1.23.1: 문구점이 있던 자리는 골목 문화회관 입구 (누구나 들어간다)
		Aud.front(fc, y0, zf, center.z)
	else:
		_shutter(fc, Vector3(sx0, y0, zf), 3.2, 2.0, -1.0)
		_signboard(fc, Vector3(sx0, y0 + 2.55, zf), 3.4, "골목 문구", Color("#2f6f4f"), -1.0, Mk.font_pen, 250, Color("#ffe58a"))
	# middle: the 철물점 behind the 포장마차, shutter down
	_shutter(fc, Vector3(sx1, y0, zf), 3.3, 2.0, -1.0)
	_signboard(fc, Vector3(sx1, y0 + 2.55, zf), 3.5, "골목 철물", Color("#2d4a6a"), -1.0, Mk.font_paint, 215)
	# right: the empty shop to let
	if seed_n == 41:
		_to_let(fc, Vector3(sx2, y0, zf), center.z, x0 + w * 0.67, x0 + w)
	else:
		_shutter(fc, Vector3(sx2, y0, zf), 3.0, 2.0, -1.0)
	Mk.merge(fc)


## 1.14.3: wall textures for the buildings (cached): "brick" red bricks in stretcher bond (1 m × 1.07 m a
## tile), "tile" beige facing tiles, "render" painted render with faint trowel marks.
func _wall_tex(kind: String) -> ImageTexture:
	if _wall_cache.has(kind):
		return _wall_cache[kind]
	var px := 256
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	match kind:
		"brick", "brick_b":
			var mortar := Color("#8f877c") if kind == "brick" else Color("#7d766c")
			img.fill(mortar)
			for row in 16:
				var off := 32 if row % 2 == 1 else 0
				for k in 5:
					var c := (Color("#8a4434") if kind == "brick" else Color("#6e5646")).lightened(rng.randf_range(-0.08, 0.1))
					c = c.lerp(Color("#5e2e24") if kind == "brick" else Color("#4a3a30"), rng.randf_range(0.0, 0.35))
					for y in range(row * 16 + 2, row * 16 + 16):
						for x in range(k * 64 - off + 2, k * 64 - off + 64):
							var xx := posmod(x, px)
							var dv := rng.randf_range(-0.025, 0.025)
							img.set_pixel(xx, y, c.lightened(dv))
		"tile":
			var grout := Color("#9b9284")
			img.fill(grout)
			for ty in 2:
				for tx in 2:
					var c := Color("#cdbd9f").lightened(rng.randf_range(-0.05, 0.05))
					for y in range(ty * 128 + 3, ty * 128 + 128):
						for x in range(tx * 128 + 3, tx * 128 + 128):
							img.set_pixel(x, y, c.lightened(rng.randf_range(-0.015, 0.015) + (0.04 if y - ty * 128 < 12 else 0.0)))
		_:
			var base := Color("#bdb8ae")
			for y in px:
				for x in px:
					var t := sin(x * 0.05 + sin(y * 0.03) * 2.0) * 0.012 + rng.randf_range(-0.012, 0.012)
					img.set_pixel(x, y, base.lightened(t))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_wall_cache[kind] = tex
	return tex


## 1.14.3: a window on a wall. c: its centre on the wall face; s: +1 if the wall faces +z, -1 if -z.
## A surround and a stone sill, the frame, two sliding sashes (one in front of the other), behind them a
## lit room (with curtains) or the dark; opt.grille: a security grille; opt.ac: an outdoor unit on a
## bracket under the sill, its pipe running into the wall.
func _win(p: Node3D, c: Vector3, w: float, h: float, s: float, opt: Dictionary) -> void:
	var n := Node3D.new()
	n.position = c
	n.rotation_degrees.y = 0.0 if s > 0.0 else 180.0
	p.add_child(n)
	var trim: Material = opt.get("trim", Mk.mat(Color("#d9d3c6"), 0.7))
	var alu := Mk.mat(Color("#b9bec3"), 0.35, 0.6)
	var sill := Mk.mat(Color("#a8a39a"), 0.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opt.get("seed", 1))
	var lit: int = opt.get("lit", 0)
	# the room behind: lit warm or cool, or dark; curtains drawn part way
	var room: Material = Mk.glow(Color("#ffd79a"), 1.1) if lit == 1 else (Mk.glow(Color("#cfe3ff"), 0.8) if lit == 2 else Mk.mat(Color("#12161d"), 0.3, 0.2))
	Mk.box(n, Vector3(w, h, 0.005), Vector3(0, 0, 0.0035), room)
	if lit > 0 and bool(opt.get("curtain", false)):
		var cw := w * rng.randf_range(0.25, 0.45)
		var cur := Mk.mat([Color("#e3d6bd"), Color("#c9d3c4"), Color("#e6c9c0")][rng.randi() % 3], 0.9)
		Mk.box(n, Vector3(cw, h - 0.04, 0.004), Vector3(-w / 2.0 + cw / 2.0, 0, 0.009), cur)
		if rng.randf() < 0.5:
			Mk.box(n, Vector3(cw * 0.8, h - 0.04, 0.004), Vector3(w / 2.0 - cw * 0.4, 0, 0.009), cur)
	elif lit == 0 and rng.randf() < 0.4:
		for k in 8:
			Mk.box(n, Vector3(w - 0.04, 0.012, 0.003), Vector3(0, h / 2.0 - 0.08 - k * 0.07, 0.009), Mk.mat(Color("#3a3f47"), 0.6))
	# surround and sill
	Mk.box(n, Vector3(w + 0.2, 0.1, 0.05), Vector3(0, h / 2.0 + 0.05, 0.025), trim)
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.1, h, 0.05), Vector3(sg * (w / 2.0 + 0.05), 0, 0.025), trim)
	Mk.box(n, Vector3(w + 0.28, 0.06, 0.13), Vector3(0, -h / 2.0 - 0.03, 0.065), sill)
	# the frame and the two sashes
	Mk.box(n, Vector3(w, 0.035, 0.045), Vector3(0, h / 2.0 - 0.0175, 0.0225), alu)
	Mk.box(n, Vector3(w, 0.035, 0.045), Vector3(0, -h / 2.0 + 0.0175, 0.0225), alu)
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.035, h, 0.045), Vector3(sg * (w / 2.0 - 0.0175), 0, 0.0225), alu)
	var sw := w / 2.0 + 0.02
	var glass := Mk.glass(Color(0.62, 0.72, 0.82, 0.16))
	for k in 2:
		var sx := (-1.0 if k == 0 else 1.0) * (w / 4.0 - 0.01) + (rng.randf_range(-0.05, 0.12) if k == 0 else 0.0)
		var sz := 0.018 if k == 0 else 0.032
		Mk.box(n, Vector3(sw - 0.06, h - 0.1, 0.003), Vector3(sx, 0, sz), glass)
		Mk.box(n, Vector3(sw, 0.03, 0.014), Vector3(sx, h / 2.0 - 0.05, sz), alu)
		Mk.box(n, Vector3(sw, 0.04, 0.014), Vector3(sx, -h / 2.0 + 0.055, sz), alu)
		for sg in [-1.0, 1.0]:
			Mk.box(n, Vector3(0.03, h - 0.07, 0.014), Vector3(sx + sg * (sw / 2.0 - 0.015), 0, sz), alu)
	if bool(opt.get("grille", false)):
		var gr := Mk.mat(Color("#e9e8e3"), 0.5, 0.3)
		var nb := int(w / 0.11)
		for k in nb + 1:
			Mk.cyl(n, 0.007, h + 0.04, Vector3(-w / 2.0 + k * w / nb, 0, 0.1), gr, Vector3.ZERO, -1.0, 6)
		for gy in [-h / 2.0 + 0.04, 0.0, h / 2.0 - 0.04]:
			Mk.box(n, Vector3(w + 0.04, 0.025, 0.008), Vector3(0, gy, 0.1), gr)
		for gx in [-w / 2.0 - 0.02, w / 2.0 + 0.02]:
			for gy in [-h / 2.0 + 0.04, h / 2.0 - 0.04]:
				Mk.box(n, Vector3(0.02, 0.02, 0.1), Vector3(gx, gy, 0.05), gr)
	if bool(opt.get("ac", false)):
		var ux: float = opt.get("ac_dx", rng.randf_range(-0.12, 0.12))
		var uy: float = opt.get("ac_dy", -h / 2.0 - 0.5)
		# 1.23: 아파트 실외기 (Street.condenser)
		Street.condenser(n, Vector3(ux, uy, 0.24), 0.24, int(opt.get("seed", 1)))


## 1.14.3: a shop's rolling shutter, down: slats, a heavy bottom bar with a lock, guide rails, the box on top.
func _shutter(p: Node3D, at: Vector3, w: float, h: float, s: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = 0.0 if s > 0.0 else 180.0
	p.add_child(n)
	var sh := Mk.mat(Color("#9aa0a6"), 0.45, 0.55)
	var dk := Mk.mat(Color("#5d636b"), 0.5, 0.5)
	var ns := int(h / 0.1)
	for i in ns:
		Mk.box(n, Vector3(w, 0.092, 0.02), Vector3(0, 0.16 + i * 0.1, 0.03), sh)
		Mk.box(n, Vector3(w, 0.008, 0.024), Vector3(0, 0.205 + i * 0.1, 0.03), dk)
	Mk.box(n, Vector3(w, 0.1, 0.05), Vector3(0, 0.08, 0.04), dk)
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.08, h + 0.1, 0.08), Vector3(sg * (w / 2.0 + 0.04), (h + 0.1) / 2.0, 0.04), dk)
		Mk.box(n, Vector3(0.05, 0.07, 0.03), Vector3(sg * (w / 2.0 - 0.3), 0.09, 0.075), Mk.mat(Color("#3a3d42"), 0.4, 0.6))
	Mk.box(n, Vector3(w + 0.2, 0.32, 0.26), Vector3(0, h + 0.18, 0.13), dk)


## 1.14.3: a shop sign over a front: a frame, a lit face (just a little, it is late), the name.
## 1.14.3: the 자동문 sticker on a sliding door: a blue band with a pale edge, the word, an arrow either side.
func _auto_door(lf: Node3D, w: float) -> void:
	Mk.box(lf, Vector3(w, 0.1, 0.002), Vector3(0, 1.2, 0.0052), Mk.mat(Color("#f4f6f8"), 0.5))
	Mk.box(lf, Vector3(w - 0.012, 0.088, 0.002), Vector3(0, 1.2, 0.0062), Mk.mat(Color("#1f5fc4"), 0.45))
	_text(lf, "자동문", Vector3(0, 1.2, 0.0085), 84, Color.WHITE, Mk.font_sign, 0.0009)
	var wh := Mk.mat(Color("#f4f6f8"), 0.5)
	for sg in [-1.0, 1.0]:
		for r in [-1.0, 1.0]:
			Mk.box(lf, Vector3(0.026, 0.006, 0.0012), Vector3(sg * (w / 2.0 - 0.034), 1.2 + r * 0.0085, 0.0074), wh, Vector3(0, 0, -sg * r * 45.0))


func _signboard(p: Node3D, at: Vector3, w: float, txt: String, col: Color, s: float, f: Font = null, px := 170, ink := Color("#f4f3ea")) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = 0.0 if s > 0.0 else 180.0
	p.add_child(n)
	Mk.box(n, Vector3(w, 0.38, 0.16), Vector3(0, 0, 0.08), Mk.mat(Color("#3c4047"), 0.5, 0.4))
	Mk.box(n, Vector3(w - 0.08, 0.31, 0.01), Vector3(0, 0, 0.162), Mk.mat(col, 0.6))
	_text(n, txt, Vector3(0, 0, 0.17), px, ink, f if f != null else Mk.font_sign, 0.0011)


## 1.14.3: the empty shop to let (x xl..xr of its building): the stone piers and the fascia, an aluminium
## front (three panes and a glass door with a push bar, a transom over them, kick plates), the empty
## sign frame with its bolts, two 임대 sheets taped on the glass; inside, a bare room: concrete floor,
## stained walls, a dead tube light, a stacked chair and some boxes left behind.
func _to_let(p: Node3D, at: Vector3, cz: float, xl: float, xr: float) -> void:
	var stone := Mk.mat(Color("#55524d"), 0.75)
	var alu := Mk.mat(Color("#a9aeb3"), 0.35, 0.6)
	var zf := at.z
	var ow := 3.0
	var ox0 := at.x - ow / 2.0
	var ox1 := at.x + ow / 2.0
	var y0 := at.y
	Mk.box(p, Vector3(ox0 - xl, 2.9, 0.2), Vector3((xl + ox0) / 2.0, y0 + 1.45, cz), stone)
	Mk.box(p, Vector3(xr - ox1, 2.9, 0.2), Vector3((ox1 + xr) / 2.0, y0 + 1.45, cz), stone)
	Mk.box(p, Vector3(ow, 0.6, 0.2), Vector3(at.x, y0 + 2.6, cz), stone)
	# the room behind
	var rd := 1.4
	var rz := zf + rd / 2.0 + 0.1
	# 1.26.2: 앞면 틀이 보도보다 8 cm 떠 있어 밑 틈으로 검은 속과 바닥 모서리가 비쳤다 → 보도부터 바닥 높이까지
	# 돌 문턱 (앞으로 12 cm 나온 한 단, 앞 모서리 줄눈), 가게 바닥은 문턱 뒤에서 땅까지 채운다
	var sill := Mk.mat(Color("#3f3c39"), 0.5)
	Mk.box(p, Vector3(ow + 0.04, y0 + 0.08, 0.2), Vector3(at.x, (y0 + 0.08) / 2.0, zf - 0.02), sill)
	Mk.box(p, Vector3(ow + 0.04, 0.006, 0.004), Vector3(at.x, y0 + 0.074, zf - 0.1215), Mk.mat(Color("#2a2826"), 0.7))
	Mk.box(p, Vector3(ow, y0 + 0.08, rd + 0.02), Vector3(at.x, (y0 + 0.08) / 2.0, zf + 0.08 + (rd + 0.02) / 2.0), Mk.mat(Color("#7a7770"), 0.9))
	Mk.box(p, Vector3(ow, 0.02, rd + 0.1), Vector3(at.x, y0 + 2.304, rz - 0.05), Mk.mat(Color("#8d8a84"), 0.9))
	var wallm := Mk.mat(Color("#b7b0a2"), 0.95)
	Mk.box(p, Vector3(ow, 2.3, 0.02), Vector3(at.x, y0 + 1.16, zf + rd + 0.1), wallm)
	for sg in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.02, 2.3, rd), Vector3(at.x + sg * ow / 2.0, y0 + 1.16, rz), wallm)
	for k in 3:
		Mk.box(p, Vector3(0.3 + k * 0.2, 0.5 + k * 0.1, 0.004), Vector3(at.x - 0.8 + k * 0.9, y0 + 1.4 - k * 0.2, zf + rd + 0.088), Mk.mat(Color("#cfc8b8"), 0.95))
	Mk.box(p, Vector3(1.2, 0.05, 0.08), Vector3(at.x, y0 + 2.27, rz), Mk.mat(Color("#d9d7d0"), 0.6))
	Mk.box(p, Vector3(1.12, 0.026, 0.03), Vector3(at.x, y0 + 2.235, rz), Mk.mat(Color("#bfc3c6"), 0.4))
	# left behind: a stack of chairs, boxes, a rolled mat
	var chair := Mk.mat(Color("#c8323d"), 0.55)
	for k in 3:
		var cy := y0 + 0.08 + k * 0.05
		Mk.box(p, Vector3(0.4, 0.03, 0.4), Vector3(at.x - 0.9, cy + 0.42, zf + 1.1), chair)
		Mk.box(p, Vector3(0.4, 0.35, 0.03), Vector3(at.x - 0.9, cy + 0.62, zf + 1.3), chair)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Mk.cyl(p, 0.012, 0.5, Vector3(at.x - 0.9 + sx * 0.17, y0 + 0.33, zf + 1.1 + sz * 0.17), Mk.mat(Color("#9aa0a6"), 0.4, 0.6), Vector3.ZERO, -1.0, 6)
	var card := Mk.mat(Color("#b08a5a"), 0.85)
	Mk.box(p, Vector3(0.5, 0.36, 0.4), Vector3(at.x + 0.7, y0 + 0.26, zf + 1.15), card)
	Mk.box(p, Vector3(0.4, 0.3, 0.34), Vector3(at.x + 0.75, y0 + 0.59, zf + 1.18), card, Vector3(0, 12, 0))
	Mk.box(p, Vector3(0.36, 0.25, 0.3), Vector3(at.x + 1.15, y0 + 0.205, zf + 0.75), card, Vector3(0, -20, 0))
	Mk.cyl(p, 0.08, 0.9, Vector3(at.x + 0.2, y0 + 0.16, zf + 1.3), Mk.mat(Color("#4a5d6e"), 0.8), Vector3(0, 0, 90), -1.0, 12)
	# the front: frame, transom, three panes and the door on the right
	var n := Node3D.new()
	n.position = Vector3(at.x, y0, zf)
	n.rotation_degrees.y = 180.0
	p.add_child(n)
	Shopfront.to_let(n, ow)
	# the sheets on the glass, a little crooked, taped at the top
	var paper := Mk.mat(Color("#f4f2ea"), 0.9)
	var tape := Mk.mat(Color("#e6e0c8"), 0.6)
	var sheets := [[Vector3(-0.98, 1.46, 0.006), 0.42, 0.3, 1.5, "임대", 110], [Vector3(0.0, 1.4, 0.006), 0.4, 0.28, -1.5, "상가 임대\n문의는 골목 철물", 34]]
	for sh in sheets:
		var pp := Node3D.new()
		pp.position = sh[0]
		pp.rotation_degrees.z = sh[3]
		n.add_child(pp)
		Mk.box(pp, Vector3(sh[1], sh[2], 0.002), Vector3.ZERO, paper)
		Loft.text(pp, str(sh[4]), Vector3(0, -0.008, 0.0015), float(sh[1]) - 0.07, float(sh[2]) - 0.07, Color("#c8323d"), Mk.font_pen if int(sh[5]) > 100 else Mk.font_b)
		for sg in [-1.0, 1.0]:
			Mk.box(pp, Vector3(0.05, 0.018, 0.001), Vector3(sg * (float(sh[1]) / 2.0 - 0.015), float(sh[2]) / 2.0 - 0.006, 0.0015), tape, Vector3(0, 0, -sg * 30.0))
	# the empty sign frame over the front: a grey frame, the face gone, its rails and bolts showing
	Mk.box(n, Vector3(ow + 0.2, 0.08, 0.16), Vector3(0, 2.86, 0.08), alu)
	Mk.box(n, Vector3(ow + 0.2, 0.08, 0.16), Vector3(0, 2.36, 0.08), alu)
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.08, 0.58, 0.16), Vector3(sg * (ow / 2.0 + 0.06), 2.61, 0.08), alu)
	for k in 3:
		Mk.box(n, Vector3(ow, 0.03, 0.02), Vector3(0, 2.48 + k * 0.13, 0.03), Mk.mat(Color("#7d8288"), 0.5, 0.5))
	for k in 6:
		Mk.cyl(n, 0.012, 0.02, Vector3(-1.3 + k * 0.52, 2.61, 0.03), Mk.mat(Color("#6a6f75"), 0.4, 0.6), Vector3(90, 0, 0), -1.0, 6)


## The alley in front of the shop, seen through the glass door.
func _street() -> void:
	# 1.14.4: one sheet with the two rain drains' holes cut out (Road)
	# 1.23: the road is the 3 m between two kerbs; pavements on both sides, and at the west end the alley
	# opens onto the main road (Street builds everything out there)
	street_ground = Road.sheet(self, -10.0, 9.3, 4.5, 8.9, 0.0, _asphalt(false))
	# 1.22: a white edge line on the far side too, a stop line where the alley meets each cross street, and a
	# few patches where the road was dug up and filled again
	var line_w := Mk.mat(Color("#e8e6df"), 0.7)
	Mk.box(self, Vector3(17.6, 0.003, 0.1), Vector3(-0.3, 0.0025, 8.55), line_w)
	for sx in [-9.6, 9.0]:
		Mk.box(self, Vector3(0.3, 0.003, 2.2), Vector3(sx, 0.0025, 7.4), line_w)
	var patch := _asphalt(false).duplicate() as StandardMaterial3D
	patch.albedo_color = Color(1.22, 1.2, 1.18)
	for pt in [[Vector3(-5.4, 0.0015, 7.9), Vector2(1.3, 0.8)], [Vector3(6.6, 0.0015, 7.7), Vector2(0.9, 1.0)], [Vector3(0.4, 0.0015, 6.9), Vector2(0.8, 0.55)]]:
		Mk.box(self, Vector3(pt[1].x, 0.003, pt[1].y), pt[0], patch)
	# the pavement: 1.14.3, it stops at the shop fronts of 골목 슈퍼 (z 4.8) so it does not run in under
	# the shop's floor
	var pave := Street.pave("old")
	Mk.box(self, Vector3(15.05, 0.08, 1.3), Vector3(-2.475, 0.04, 5.2), pave)
	Mk.box(self, Vector3(3.8, 0.08, 1.05), Vector3(6.95, 0.04, 5.325), pave)
	Mk.box(self, Vector3(0.45, 0.08, 1.3), Vector3(9.075, 0.04, 5.2), pave)
	snow_cover.append(Road.sheet(self, -10.0, 9.3, 5.87, 8.87, 0.015, Mk.mat(Color("#e8edf4"), 0.9), true))
	for sw in [[15.05, 1.3, -2.475, 5.2], [3.8, 1.05, 6.95, 5.325], [0.45, 1.3, 9.075, 5.2]]:
		snow_cover.append(Mk.box(self, Vector3(sw[0], 0.02, sw[1]), Vector3(sw[2], 0.085, sw[3]), Mk.mat(Color("#e8edf4"), 0.9)))
	_facade(Vector3(0.3, 5.0 + Street.UP, Street.WALL + 0.1), 18.0, 10.0, 2, 9, 41)
	_cart()
	_neighbours()
	_street_props()
	# 1.24: the main road first: the houses at the east end put their shops into it
	street = Street.new()
	street.fl = self
	add_child(street)
	street.build()
	# 1.14.4: both ends of the alley run into a cross street with houses on its far side
	var far := Node3D.new()
	add_child(far)
	street_ends = Poles.ends(self, far, _asphalt(false))
	for g in street_ends:
		(g as MeshInstance3D).reparent(self)
	Mk.merge(far)
	snow_cover.append(Mk.box(self, Vector3(Street.EK1 - 9.3, 0.02, 12.0), Vector3((Street.EK1 + 9.3) / 2.0, 0.005, 6.0), Mk.mat(Color("#e8edf4"), 0.9)))
	# 1.23: the main road at the west end (its asphalt here, so that it gets wet like the alley's)
	for r: Rect2 in [Rect2(Street.KERB2, Street.Z0, Street.KERB - Street.KERB2, Street.Z1 - Street.Z0), Rect2(Street.KERB, Street.NEAR_K - 0.02, Street.CORNER - Street.KERB, 3.04)]:
		street_ends.append(Mk.part(self, Vendor.face(r.size.x, r.size.y, []), Vector3(r.position.x, 0, r.end.y), _asphalt(false), Vector3(-90, 0, 0)))
	var pole := Mk.mat(Color("#2c2f36"), 0.5, 0.4)
	Mk.cyl(self, 0.045, 3.3, Vector3(0.0, 1.65, 5.6), pole)
	Mk.cyl(self, 0.025, 0.7, Vector3(0.3, 3.25, 5.6), pole, Vector3(0, 0, 90))
	Mk.box(self, Vector3(0.28, 0.08, 0.16), Vector3(0.62, 3.2, 5.6), pole)
	Mk.box(self, Vector3(0.24, 0.02, 0.12), Vector3(0.62, 3.155, 5.6), lamp_glow("street", Color("#ffd9a0"), 3.0))
	night_lights.append([_light(Vector3(0.62, 2.9, 5.6), 5.0, 1.1, Color(1.0, 0.84, 0.6)), 1.1])
	lamp_add("street", night_lights[-1][0])
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.light_cull_mask = 2
	sun.shadow_enabled = false
	sun.visible = false
	add_child(sun)
	_weather_fx(Vector3(0.6, 4.6, 8.0), Vector3(9.4, 0, 3.4), 4.6)
	_weather_fx(Vector3(-15.0, 4.6, 7.0), Vector3(4.4, 0, 10.0), 4.6)
	street.wx_fx = [fx_rain[-1], fx_snow[-1]]
	street.weather_setup()


# --- 2층 ------------------------------------------------------------------------------

## 1.16.0: the whole flight down to 1층 (there were ten grey steps into the dark): 13 steps with yellow nosings
## between two-tone walls, a rail on the wall, a guard rail with balusters round the opening, a ceiling that
## follows the steps under the 놀이방, a lamp, and the corridor's door on the landing. It runs toward -z.
## A whole flight down: the opening in the floor with its rail, 13 steps with yellow nosings, two-tone walls, a hand
## rail on the wall, a ceiling that follows the steps and the next floor's door on the landing. X: the middle of the
## opening, s: which side the room's wall is on (1 right, -1 left), Z0: the first edge, ZB: the room's back wall.
func _flight_down(o: Vector3, X: float, s: float, Z0: float, ZB: float, lamp: String, names: Array, low: Material) -> void:
	const N := 14
	const RISE := 0.2
	const RUN := 0.21
	var n := Node3D.new()
	n.position = o
	add_child(n)
	# 1.25.0: 밝은 돌 계단에 황동 코, 크림색 회벽에 호두나무 띠와 황동 줄, 호두나무 손잡이
	var conc := Mk.mat(Color("#c9c1b2"), 0.55)
	var tread := Mk.mat(Color("#d6cfc2"), 0.45)
	var cream := Lux.plaster(Color("#e6dfd2"))
	var green := Lux.walnut_dark()
	var line := Lux.brass()
	var nose := Lux.brass()
	var wood := Lux.walnut()
	var iron := Mk.mat(Color("#3b3026"), 0.35, 0.6)
	var z1 := Z0 - RUN * (N - 1)
	var z2 := z1 - 0.98
	var bot := -RISE * N
	for i in N - 1:
		var y := -RISE * (i + 1)
		var z := Z0 - RUN * (i + 0.5)
		Mk.box(n, Vector3(0.8, 0.34, RUN), Vector3(X, y - 0.17, z), conc)
		Mk.box(n, Vector3(0.78, 0.004, RUN - 0.03), Vector3(X, y + 0.001, z + 0.013), tread)
		Mk.box(n, Vector3(0.78, 0.008, 0.034), Vector3(X, y + 0.003, z - RUN / 2.0 + 0.018), nose)
	Mk.box(n, Vector3(0.8, 0.3, z1 - z2), Vector3(X, bot - 0.15, (z1 + z2) / 2.0), tread)
	# the floor's own edge: a metal strip with a yellow one behind it
	Mk.box(n, Vector3(0.8, 0.3, 0.012), Vector3(X, -0.155, Z0 - 0.004), conc)
	Mk.box(n, Vector3(0.8, 0.008, 0.04), Vector3(X, 0.002, Z0 + 0.0185), nose)
	# walls under the floor, and what they are painted with: green up to 1.1 m over the steps, a line, cream
	var deep := bot - 0.3
	var mid := (Z0 + 0.025 + z2) / 2.0
	var long := Z0 + 0.025 - z2
	Mk.box(n, Vector3(0.1, -deep, long), Vector3(X + s * 0.45, deep / 2.0 - 0.001, mid), cream)
	Mk.box(n, Vector3(0.04, -deep, long), Vector3(X - s * 0.421, deep / 2.0 - 0.001, mid), cream)
	var zc := Z0 - 1.1 / RISE * RUN
	for side in [-1.0, 1.0]:
		var xw: float = X + side * 0.3985
		var nm := Vector3(-side, 0, 0)
		for q in [[Z0 + 0.02, 0.0, zc, 0.0], [zc, 0.0, z1, bot + 1.1], [z1, bot + 1.1, z2, bot + 1.1]]:
			Mk.part(n, ControlRoom._sheet([Vector3(xw, q[1] - 0.002, q[0]), Vector3(xw, q[3] - 0.002, q[2]), Vector3(xw, deep, q[2]), Vector3(xw, deep, q[0])], nm), Vector3.ZERO, green)
			if q[0] != Z0 + 0.02:
				Mk.part(n, ControlRoom._sheet([Vector3(xw, minf(q[1] + 0.03, -0.002), q[0]), Vector3(xw, q[3] + 0.03, q[2]), Vector3(xw, q[3] - 0.002, q[2]), Vector3(xw, q[1] - 0.002, q[0])], nm), Vector3.ZERO, line)
	# the room's dark wainscot goes on round the opening
	if low != null:
		Mk.box(n, Vector3(0.02, 0.8, 1.83), Vector3(X + s * 0.39, 0.4, -1.475), low)
		Mk.box(n, Vector3(0.8, 0.8, 0.02), Vector3(X, 0.4, -2.39), low)
	# the ceiling behind the room's back wall: level, then down with the steps, level over the landing
	Mk.box(n, Vector3(0.8, 0.03, 0.1), Vector3(X, -0.016, ZB - 0.05), cream)
	var cl: Array = [Vector2(ZB, -0.032), Vector2(ZB - 0.3, -0.032), Vector2(ZB - 1.0, -0.72), Vector2(z2 - 0.02, -0.72)]
	for k in 3:
		Mk.part(n, ControlRoom._sheet([Vector3(X - 0.41, cl[k].y, cl[k].x), Vector3(X + 0.41, cl[k].y, cl[k].x), Vector3(X + 0.41, cl[k + 1].y, cl[k + 1].x), Vector3(X - 0.41, cl[k + 1].y, cl[k + 1].x)], Vector3.DOWN), Vector3.ZERO, Mk.mat(Color("#e4e1d7"), 0.9))
	# the rail on the wall, on brackets
	var slope := RISE / RUN
	var ry := func(z: float) -> float: return 0.9 if z > Z0 else maxf(0.9 - (Z0 - z) * slope, bot + 0.9)
	var rx := X + s * 0.32
	Mk.tube(n, [Vector3(rx, 0.9, Z0 + 0.24), Vector3(rx, 0.9, Z0 + 0.03), Vector3(rx, float(ry.call(Z0 - 0.08)), Z0 - 0.08), Vector3(rx, bot + 0.94, z1 + 0.04), Vector3(rx, bot + 0.9, z1 - 0.05), Vector3(rx, bot + 0.9, z2 + 0.12)], 0.019, wood)
	for k in 6:
		var bz := lerpf(Z0 + 0.15, z2 + 0.25, k / 5.0)
		var by: float = ry.call(bz)
		Mk.cyl(n, 0.006, 0.07, Vector3(X + s * 0.352, by - 0.032, bz), Lux.brass(), Vector3(0, 0, -62 * s), -1.0, 8)
		Mk.cyl(n, 0.02, 0.005, Vector3(X + s * (0.378 if by > 0.0 and low != null else 0.3965), by - 0.05, bz), Lux.brass(), Vector3(0, 0, 90), -1.0, 12)
	# round the opening: two posts, a wooden hand rail, a bottom rail and balusters between them
	Mk.box(n, Vector3(0.04, 0.02, Z0 - ZB + 0.046), Vector3(X - s * 0.394, 0.006, (Z0 + ZB) / 2.0), Mk.mat(Color("#5a5d62"), 0.4, 0.6))
	var za := Z0 - 0.03
	var zb := ZB + 0.04
	for z in [za, zb]:
		Mk.cyl(n, 0.021, 1.0, Vector3(X - s * 0.4, 0.51, z), iron)
		Mk.cyl(n, 0.036, 0.012, Vector3(X - s * 0.4, 0.022, z), iron, Vector3.ZERO, -1.0, 20)
		Mk.sph(n, 0.027, Vector3(X - s * 0.4, 1.025, z), iron, Vector3(1, 0.8, 1), 14)
	Mk.cyl(n, 0.021, za - zb - 0.04, Vector3(X - s * 0.4, 0.985, (za + zb) / 2.0), wood, Vector3(90, 0, 0))
	Mk.cyl(n, 0.01, za - zb - 0.04, Vector3(X - s * 0.4, 0.09, (za + zb) / 2.0), iron, Vector3(90, 0, 0), -1.0, 12)
	for k in 12:
		Mk.cyl(n, 0.0075, 0.88, Vector3(X - s * 0.4, 0.53, lerpf(za, zb, (k + 1) / 13.0)), iron, Vector3.ZERO, -1.0, 10)
	# the landing's end: the corridor's steel door in its frame, a sign over it, the floor's name on the wall
	var ex := Vector3(X, bot, z2)
	Mk.box(n, Vector3(0.9, 2.4, 0.1), ex + Vector3(0, 1.05, -0.05), cream)
	var trim := Lux.walnut_dark()
	for sx in [-0.365, 0.365]:
		Mk.box(n, Vector3(0.05, 1.86, 0.05), ex + Vector3(sx, 0.93, 0.025), trim)
	Mk.box(n, Vector3(0.78, 0.05, 0.05), ex + Vector3(0, 1.875, 0.025), trim)
	Mk.box(n, Vector3(0.68, 1.84, 0.03), ex + Vector3(0, 0.925, 0.015), Lux.walnut())
	Mk.box(n, Vector3(0.62, 0.18, 0.005), ex + Vector3(0, 0.13, 0.0325), Lux.brass())
	Mk.box(n, Vector3(0.045, 0.2, 0.008), ex + Vector3(0.27, 1.0, 0.034), Lux.brass())
	Mk.cyl(n, 0.009, 0.05, ex + Vector3(0.27, 1.04, 0.06), Lux.brass(), Vector3(90, 0, 0), -1.0, 12)
	Mk.box(n, Vector3(0.12, 0.016, 0.016), ex + Vector3(0.22, 1.04, 0.085), Lux.brass())
	Mk.box(n, Vector3(0.4, 0.14, 0.005), ex + Vector3(0, 1.5, 0.033), Mk.mat(Color("#c9a663"), 0.4, 0.5))
	Loft.text(n, str(names[0]), ex + Vector3(0, 1.5, 0.0365), 0.34, 0.09, Color("#2b2723"), Mk.font_b)
	_text(n, str(names[1]), Vector3(X + s * 0.3965, bot + 1.55, z1 - 0.42), 120, Color("#8a6a3a"), Mk.font_sign, 0.0014, -90.0 * s)
	# a lamp on the ceiling over the landing; it goes out with the room's lights
	Mk.box(n, Vector3(0.5, 0.03, 0.13), Vector3(X, -0.737, z2 + 0.46), Mk.mat(Color("#f4f4f0"), 0.5))
	Mk.box(n, Vector3(0.46, 0.012, 0.09), Vector3(X, -0.756, z2 + 0.46), lamp_glow(lamp, Color("#fff4dc"), 2.2))
	for lp in [[Vector3(X, -1.1, z2 + 0.71), 2.6, 0.75], [Vector3(X, 0.35, Z0 - 1.1), 2.0, 0.35]]:
		var l := OmniLight3D.new()
		l.position = lp[0]
		l.omni_range = lp[1]
		l.light_energy = lp[2]
		l.light_color = Color("#fff1dc")
		n.add_child(l)
		lamp_add(lamp, l)
	Mk.merge(n)


func _second_floor() -> void:
	var wall := Lux.plaster(Color("#2f4a45"))
	var o := O2
	# back wall with the way into the 놀이방 (x -2.45..-1.35)
	Mk.box(self, Vector3(0.2, 2.8, 0.1), o + Vector3(-2.55, 1.4, -2.45), wall)
	Mk.box(self, Vector3(4.0, 2.8, 0.1), o + Vector3(0.65, 1.4, -2.45), wall)
	Mk.box(self, Vector3(1.1, 0.7, 0.1), o + Vector3(-1.9, 2.45, -2.45), wall)
	# 1.25.0: 짙은 호두나무 문틀, 황동 테를 두른 나무 간판에 황동 글씨
	var trim := Lux.walnut_dark()
	for x in [-2.43, -1.37]:
		Mk.box(self, Vector3(0.04, 2.08, 0.15), o + Vector3(x, 1.04, -2.45), trim)
	Mk.box(self, Vector3(1.14, 0.04, 0.15), o + Vector3(-1.9, 2.1, -2.45), trim)
	_brass_sign(o + Vector3(-1.9, 2.36, -2.4), 0.0, 0.96, 0.24)
	_text(self, "놀이방", o + Vector3(-1.9, 2.39, -2.381), 150, Color("#d9b36a"), Mk.font_b, 0.0006)
	_text(self, "캡슐 · 사진 · 경품 · 게임", o + Vector3(-1.9, 2.29, -2.381), 56, Color("#cdb17a"), Mk.font_b, 0.0005)
	# 1.17.0: the way to the 화장실 (z -1.83..-0.97)
	Mk.box(self, Vector3(0.1, 2.8, 0.62), o + Vector3(-2.65, 1.4, -2.14), wall)
	Mk.box(self, Vector3(0.1, 2.8, 3.42), o + Vector3(-2.65, 1.4, 0.74), wall)
	Mk.box(self, Vector3(0.1, 0.67, 0.86), o + Vector3(-2.65, 2.465, -1.4), wall)
	# the 3층 door's jambs (z -0.1..-0.05, 0.75..0.8) hide the wall's ends
	Mk.box(self, Vector3(0.1, 2.8, 2.375), o + Vector3(2.65, 1.4, -1.2625), wall)
	# 1.21.0: the elevator's doorway (z 1.25..2.11)
	Mk.box(self, Vector3(0.1, 2.8, 0.475), o + Vector3(2.65, 1.4, 1.0125), wall)
	Mk.box(self, Vector3(0.1, 2.8, 0.34), o + Vector3(2.65, 1.4, 2.28), wall)
	Mk.box(self, Vector3(0.1, 0.72, 0.86), o + Vector3(2.65, 2.44, 1.68), wall)
	Mk.box(self, Vector3(0.1, 0.7, 0.85), o + Vector3(2.65, 2.45, 0.35), wall)
	Mk.box(self, Vector3(1.45, 2.8, 0.1), o + Vector3(-1.925, 1.4, 2.45), wall)
	Mk.box(self, Vector3(2.65, 2.8, 0.1), o + Vector3(1.325, 1.4, 2.45), wall)
	Mk.box(self, Vector3(1.2, 0.9, 0.1), o + Vector3(-0.6, 0.45, 2.45), wall)
	Mk.box(self, Vector3(1.2, 0.9, 0.1), o + Vector3(-0.6, 2.35, 2.45), wall)
	# 1.25.0: 호두나무 판벽 (문 · 계단 · 진열장 · 자판기 · 정수기 뒤는 비운다), 흰 우물 천장, 참나무 헤링본 바닥
	var lx := Node3D.new()
	add_child(lx)
	for w: Array in [[Vector3(-2.6, 0, -2.4), Vector3(-2.46, 0, -2.4), Vector3.BACK], [Vector3(0.37, 0, -2.4), Vector3(1.75, 0, -2.4), Vector3.BACK],
			[Vector3(-2.6, 0, 2.4), Vector3(2.6, 0, 2.4), Vector3.FORWARD],
			[Vector3(-2.6, 0, -2.355), Vector3(-2.6, 0, -1.88), Vector3.RIGHT], [Vector3(-2.6, 0, -0.92), Vector3(-2.6, 0, -0.26), Vector3.RIGHT],
			[Vector3(-2.6, 0, 1.46), Vector3(-2.6, 0, 2.355), Vector3.RIGHT],
			[Vector3(2.6, 0, 0.84), Vector3(2.6, 0, 1.19), Vector3.LEFT], [Vector3(2.6, 0, 2.17), Vector3(2.6, 0, 2.355), Vector3.LEFT]]:
		Lux.wainscot(lx, o + (w[0] as Vector3), o + (w[1] as Vector3), w[2], 0.86, (w[0] as Vector3).distance_to(w[1]) > 0.5)
	Mk.box(self, Vector3(5.3, 0.06, 4.9), o + Vector3(0, 2.83, 0), Lux.plaster(Color("#efebe3")))
	Lux.cove(lx, self, o.x - 2.6, o.x + 2.6, -2.4, 2.4, 2.8, 0.4, lamp_glow("f2", Color("#ffe6c4"), 2.2), Lux.wash_mat(lamp_glow("f2", Color("#ffe2bc"), 0.55)))
	Mk.merge(lx)
	var fl := _surf("floor_herring", 0.9, 0.42, "floor_herring_n", 0.6, "floor_herring_r", Color("#d6c0a4"), 0.35)
	Mk.box(self, Vector3(4.4, 0.02, 4.8), o + Vector3(-0.4, -0.01, 0), fl)
	Mk.probe(self, o + Vector3(-0.4, 1.45, 0), Vector3(4.4, 2.9, 4.8))
	Mk.box(self, Vector3(0.8, 0.02, 3.0), o + Vector3(2.2, -0.01, 0.9), fl)

	_flight_down(o, 2.2, 1.0, -0.6, -2.4, "f2", ["1층 직원 통로", "1층"], null)
	_brass_sign(o + Vector3(2.6, 1.9, -1.5), -90.0, 0.42, 0.18)
	_text(self, "1층 ↓", o + Vector3(2.581, 1.9, -1.5), 80, Color("#d9b36a"), Mk.font_b, 0.0006, -90.0)
	_block(Vector3(0.86, 2.0, 1.86), o + Vector3(2.22, 1.0, -1.5))
	_usable("f2_down", Vector3(0.8, 1.0, 1.8), o + Vector3(2.2, 0.35, -1.5))

	# this turn's board
	var wood := Lux.walnut()
	ltd_board_l = _chalkboard(o + Vector3(0.8, 1.62, -2.385), 0.0, 0.96, 0.76, 100)
	ltd_board_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ltd_board_l.position.x = 0.0
	_usable("ltdboard", Vector3(0.96, 0.6, 0.5), o + Vector3(0.8, 1.62, -2.13))

	# display of every limited plush (1.22: 다시 만듦): a cupboard base with two doors, four shelves with deep
	# front rails that carry the name cards, a light under each shelf, side boards to the floor, a crown
	var dkw := Lux.walnut_dark()
	Mk.box(self, Vector3(0.012, 1.8, 1.6), o + Vector3(-2.574, 1.33, 0.6), Mk.mat(Color("#efe6d6"), 0.9))
	for zz in [-0.215, 1.415]:
		Mk.box(self, Vector3(0.28, 2.22, 0.03), o + Vector3(-2.45, 1.11, zz), dkw)
	Mk.box(self, Vector3(0.25, 0.37, 1.6), o + Vector3(-2.465, 0.225, 0.6), wood)
	Mk.box(self, Vector3(0.012, 0.04, 1.6), o + Vector3(-2.35, 0.02, 0.6), dkw)
	for dz in [0.2, 1.0]:
		Mk.box(self, Vector3(0.012, 0.26, 0.78), o + Vector3(-2.334, 0.215, dz), Lux.walnut())
		Mk.box(self, Vector3(0.016, 0.012, 0.12), o + Vector3(-2.322, 0.3, dz + (0.3 if dz < 0.6 else -0.3)), Lux.brass())
	for y in [0.42, 0.86, 1.3, 1.74]:
		Mk.box(self, Vector3(0.26, 0.025, 1.6), o + Vector3(-2.46, y, 0.6), wood)
		Mk.box(self, Vector3(0.012, 0.07, 1.6), o + Vector3(-2.341, y - 0.0225, 0.6), dkw)
		if y > 0.5:
			Mk.box(self, Vector3(0.012, 0.005, 1.54), o + Vector3(-2.37, y - 0.0155, 0.6), Mk.glow(Color("#fff0d0"), 1.2))
	Mk.box(self, Vector3(0.012, 0.005, 1.54), o + Vector3(-2.37, 2.2175, 0.6), Mk.glow(Color("#fff0d0"), 1.2))
	Mk.box(self, Vector3(0.3, 0.035, 1.68), o + Vector3(-2.45, 2.2375, 0.6), dkw)
	_brass_sign(o + Vector3(-2.6, 2.42, 0.6), 90.0, 0.6, 0.16)
	_text(self, "한정 인형", o + Vector3(-2.581, 2.42, 0.6), 110, Color("#d9b36a"), Mk.font_b, 0.0006, 90.0)
	ltd_root = Node3D.new()
	add_child(ltd_root)
	_block(Vector3(0.4, 2.0, 1.7), o + Vector3(-2.45, 1.0, 0.6))
	_usable("ltdshelf", Vector3(0.3, 1.9, 1.6), o + Vector3(-2.4, 1.2, 0.6))

	# window with the street below
	var frame := Lux.walnut_dark()
	Mk.box(self, Vector3(1.26, 0.06, 0.14), o + Vector3(-0.6, 0.9, 2.42), frame)
	Mk.box(self, Vector3(1.26, 0.05, 0.12), o + Vector3(-0.6, 1.9, 2.42), frame)
	for x in [-1.2, 0.0, -0.6]:
		Mk.box(self, Vector3(0.05 if x != -0.6 else 0.03, 1.0, 0.12), o + Vector3(x, 1.4, 2.42), frame)
	Mk.box(self, Vector3(1.2, 1.0, 0.01), o + Vector3(-0.6, 1.4, 2.46), Mk.glass(Color(0.75, 0.85, 0.95, 0.12)))
	var out2 := get_child_count()
	_facade(o + Vector3(-0.6, -1.0, 8.6), 12.0, 10.0, 7, 9, 77)
	Mk.box(self, Vector3(12, 0.02, 6.0), o + Vector3(-0.6, -4.0, 5.5), Mk.mat(Color("#191b20"), 0.3))
	skies.append(Mk.box(self, Vector3(24, 16, 0.1), o + Vector3(-0.6, 2.0, 11.0), Mk.glow(_sky_col(), 0.35)))
	Mk.box(self, Vector3(0.24, 0.02, 0.12), o + Vector3(0.6, -1.0, 4.8), Mk.glow(Color("#ffd9a0"), 3.0))
	night_lights.append([_light(o + Vector3(0.6, -1.3, 4.8), 5.0, 1.0, Color(1.0, 0.84, 0.6)), 1.0])
	_weather_fx(o + Vector3(-0.6, 3.4, 5.0), Vector3(3.0, 0, 2.2), 7.5)
	_outside_only(out2)

	# bench under the window, a plant in the corner
	Lux.bench(self, o + Vector3(-0.6, 0, 2.1), 1.1)
	_block(Vector3(1.14, 1.0, 0.44), o + Vector3(-0.6, 0.5, 2.12))
	_plant(o + Vector3(-2.25, 0, 2.05))
	_block(Vector3(0.4, 1.0, 0.4), o + Vector3(-2.25, 0.5, 2.05))

	_block(Vector3(0.25, 3.0, 0.2), o + Vector3(-2.575, 1.5, -2.5))
	_block(Vector3(4.05, 3.0, 0.2), o + Vector3(0.675, 1.5, -2.5))
	_block(Vector3(5.4, 3.0, 0.2), o + Vector3(0, 1.5, 2.5))
	_block(Vector3(0.2, 3.0, 0.7), o + Vector3(-2.7, 1.5, -2.15))
	_block(Vector3(0.2, 3.0, 3.5), o + Vector3(-2.7, 1.5, 0.75))
	_block(Vector3(0.2, 3.0, 3.76), o + Vector3(2.7, 1.5, -0.62))
	_block(Vector3(0.2, 3.0, 0.4), o + Vector3(2.7, 1.5, 2.3))
	_block(Vector3(0.2, 0.9, 0.84), o + Vector3(2.7, 2.55, 1.68))


## 1.25.0: 짙은 호두나무 판에 황동 테를 두른 간판 (글씨는 따로). p는 벽면 위 가운데, rot_y 0이면 +z를 본다.
func _brass_sign(p: Vector3, rot_y: float, w: float, h: float) -> void:
	var q := Node3D.new()
	q.position = p
	q.rotation_degrees.y = rot_y
	add_child(q)
	Mk.box(q, Vector3(w, h, 0.016), Vector3(0, 0, 0.008), Lux.walnut_dark())
	var br := Lux.brass()
	for sy in [-1.0, 1.0]:
		Mk.box(q, Vector3(w + 0.012, 0.008, 0.02), Vector3(0, sy * (h / 2.0 + 0.002), 0.01), br)
	for sx in [-1.0, 1.0]:
		Mk.box(q, Vector3(0.008, h + 0.004, 0.02), Vector3(sx * (w / 2.0 + 0.002), 0, 0.01), br)


## A rubber plant in a terracotta pot: saucer, rolled rim, soil, five stems with glossy oval leaves.
func _plant(p: Vector3) -> void:
	var clay := Mk.mat(Color("#b4643c"), 0.85)
	Mk.cyl(self, 0.175, 0.022, p + Vector3(0, 0.011, 0), Mk.mat(Color("#9c5532"), 0.8), Vector3.ZERO, 0.16, 28)
	Mk.cyl(self, 0.135, 0.26, p + Vector3(0, 0.155, 0), clay, Vector3.ZERO, 0.105, 28)
	Mk.cyl(self, 0.152, 0.05, p + Vector3(0, 0.305, 0), clay, Vector3.ZERO, 0.14, 28)
	Mk.cyl(self, 0.128, 0.01, p + Vector3(0, 0.318, 0), Mk.mat(Color("#3b2a1f"), 1.0), Vector3.ZERO, -1.0, 24)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(p.x * 100.0 + p.z * 37.0)) + 3
	for k in 7:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.03, 0.11)
		Mk.sph(self, 0.012, p + Vector3(cos(a) * r, 0.324, sin(a) * r), Mk.mat(Color("#d9d2c4"), 0.8), Vector3(1, 0.6, 1), 8)
	# 1.22: a full, bushy plant instead of five bare sticks: eleven stems leaning out at different heights,
	# each with real leaf shapes (pointed, folded along the middle, drooping at the tip) along it
	var stem := Mk.mat(Color("#5d6b3a"), 0.7)
	var leaves: Array = []
	for c in [Color("#2f6b35"), Color("#3f8442"), Color("#4f9a4c")]:
		var lm := Mk.mat(c, 0.42)
		lm.cull_mode = BaseMaterial3D.CULL_DISABLED
		leaves.append(lm)
	for i in 11:
		var a := TAU * i / 11.0 + rng.randf_range(-0.25, 0.25)
		var lean := deg_to_rad(rng.randf_range(4.0, 30.0))
		var h := rng.randf_range(0.3, 0.72)
		var base := p + Vector3(sin(a) * 0.035, 0.31, cos(a) * 0.035)
		var dir := Vector3(sin(a) * sin(lean), cos(lean), cos(a) * sin(lean))
		var sm := Mk.cyl(self, 0.006, h, base + dir * h / 2.0, stem, Vector3.ZERO, 0.009, 8)
		sm.quaternion = Quaternion(Vector3.UP, dir)
		var n := rng.randi_range(4, 6)
		for k in n:
			var f := 0.35 + 0.65 * float(k) / float(n - 1)
			var lf := MeshInstance3D.new()
			lf.mesh = _leaf_mesh()
			lf.material_override = leaves[(i + k) % 3]
			add_child(lf)
			lf.position = base + dir * h * f
			var side := 1.0 if k % 2 == 0 else -1.0
			var yaw := a + side * rng.randf_range(0.5, 1.2) if k < n - 1 else a
			var pitch := deg_to_rad(rng.randf_range(-38.0, 6.0) if k < n - 1 else -55.0)
			lf.rotation = Vector3(pitch, yaw, rng.randf_range(-0.25, 0.25))
			lf.scale = Vector3.ONE * rng.randf_range(0.17, 0.26) * (0.85 if k == n - 1 else 1.0)


var _leaf: ArrayMesh

## One leaf, 1 long along +z from its stalk end: pointed at both ends, folded up a little along the
## middle rib, the tip drooping. Shared by every potted plant.
func _leaf_mesh() -> ArrayMesh:
	if _leaf != null:
		return _leaf
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NL := 12
	const NW := 4
	for j in NL + 1:
		var t := float(j) / NL
		var w := pow(sin(PI * clampf(t, 0.0, 1.0)), 0.7) * 0.3
		var droop := -0.22 * t * t
		for i in NW * 2 + 1:
			var u := float(i) / NW - 1.0
			st.set_uv(Vector2(u * 0.5 + 0.5, t))
			st.add_vertex(Vector3(u * w, droop + absf(u) * w * 0.32, t))
	for j in NL:
		for i in NW * 2:
			var a0 := j * (NW * 2 + 1) + i
			var b0 := a0 + NW * 2 + 1
			for q in [a0, b0, a0 + 1, a0 + 1, b0, b0 + 1]:
				st.add_index(q)
	st.generate_normals()
	_leaf = st.commit()
	return _leaf


# --- 지하 창고 -------------------------------------------------------------------------

func _storage() -> void:
	var o := OB
	# 1.25.0: 새로 지음. 짙은 남색 회벽, 호두나무 판벽과 보관장, 짙은 돌 바닥, 크림색 격자 천장에 묻힌 등
	var wall := Lux.plaster(Color("#2a3440"))
	# 1.17.0: the way to the 화장실 (x 0.97..1.83)
	Mk.box(self, Vector3(4.02, 2.6, 0.1), o + Vector3(-1.04, 1.3, -2.25), wall)
	Mk.box(self, Vector3(1.22, 2.6, 0.1), o + Vector3(2.44, 1.3, -2.25), wall)
	Mk.box(self, Vector3(0.86, 0.47, 0.1), o + Vector3(1.4, 2.365, -2.25), wall)
	# 1.21.0: the elevator's doorway (x -1.53..-0.67)
	Mk.box(self, Vector3(1.52, 2.6, 0.1), o + Vector3(-2.29, 1.3, 2.25), wall)
	Mk.box(self, Vector3(3.72, 2.6, 0.1), o + Vector3(1.19, 1.3, 2.25), wall)
	Mk.box(self, Vector3(0.86, 0.52, 0.1), o + Vector3(-1.1, 2.34, 2.25), wall)
	Mk.box(self, Vector3(0.1, 2.6, 2.63), o + Vector3(3.05, 1.3, -0.985), wall)
	Mk.box(self, Vector3(0.1, 2.6, 1.13), o + Vector3(3.05, 1.3, 1.735), wall)
	Mk.box(self, Vector3(0.1, 0.6, 0.84), o + Vector3(3.05, 2.3, 0.75), wall)
	Mk.box(self, Vector3(0.1, 2.6, 1.9), o + Vector3(-3.05, 1.3, -1.3), wall)
	Mk.box(self, Vector3(0.1, 2.6, 1.9), o + Vector3(-3.05, 1.3, 1.3), wall)
	Mk.box(self, Vector3(0.1, 0.58, 0.7), o + Vector3(-3.05, 2.31, 0), wall)
	var ceil := Lux.plaster(Color("#ece7dd"))
	Mk.box(self, Vector3(5.2, 0.06, 4.5), o + Vector3(-0.4, 2.63, 0), ceil)
	Mk.box(self, Vector3(0.8, 0.06, 2.8), o + Vector3(2.6, 2.63, 0.8), ceil)
	var fl := _surf("floor_terrazzo", 1.0 / 1.2, 0.22, "floor_terrazzo_n", 0.3, "floor_terrazzo_r", Color("#7b766f"), 0.6)
	Mk.box(self, Vector3(6.0, 0.02, 4.5), o + Vector3(0, -0.01, 0), fl)
	_b1_lux(o)

	# stairs up to the corridor (1.25.0: 밝은 돌 계단에 황동 코, 호두나무 손잡이)
	var concrete := Mk.mat(Color("#cfc7b8"), 0.5)
	for i in 10:
		var top := 0.2 * (i + 1)
		Mk.box(self, Vector3(0.8, top, 0.17), o + Vector3(2.6, top / 2.0, -0.5 - 0.17 * i - 0.085), concrete)
		Mk.box(self, Vector3(0.8, 0.008, 0.024), o + Vector3(2.6, top + 0.004, -0.5 - 0.17 * i - 0.014), Lux.brass())
		# 방 쪽 옆면은 호두나무로 감싼다
		Mk.box(self, Vector3(0.012, top, 0.17), o + Vector3(2.194, top / 2.0, -0.5 - 0.17 * i - 0.085), Lux.walnut_dark())
	Mk.box(self, Vector3(0.1, 1.5, 1.7), o + Vector3(3.05, 3.35, -1.4), wall)
	Mk.box(self, Vector3(0.06, 1.485, 1.7), o + Vector3(2.18, 3.3575, -1.4), wall)
	Mk.box(self, Vector3(0.88, 0.04, 1.78), o + Vector3(2.6, 4.1, -1.4), ceil)
	# the stairwell is closed: a wall over the opening, and at the top the steel door to the corridor
	Mk.box(self, Vector3(0.92, 1.44, 0.04), o + Vector3(2.6, 3.38, -0.53), wall)
	Mk.box(self, Vector3(0.92, 1.5, 0.06), o + Vector3(2.6, 3.35, -2.27), wall)
	Mk.box(self, Vector3(0.82, 2.06, 0.03), o + Vector3(2.6, 3.03, -2.205), Lux.walnut_dark())
	Mk.box(self, Vector3(0.72, 1.98, 0.035), o + Vector3(2.6, 2.99, -2.19), Lux.walnut())
	Mk.cyl(self, 0.025, 0.012, o + Vector3(2.88, 3.0, -2.168), Lux.brass(), Vector3(90, 0, 0), -1.0, 14)
	Mk.box(self, Vector3(0.11, 0.018, 0.016), o + Vector3(2.835, 3.0, -2.156), Lux.brass())
	_brass_sign(o + Vector3(2.6, 3.55, -2.1725), 0.0, 0.3, 0.1)
	_text(self, "1층 통로", o + Vector3(2.6, 3.55, -2.154), 60, Color("#d9b36a"), Mk.font_b, 0.0006)
	_light(o + Vector3(2.6, 3.3, -1.6), 2.2, 0.5, Color(1.0, 0.86, 0.65))
	# handrails that follow the pitch of the nosings (0.2 up for every 0.17 along): on the open side a
	# newel post at the foot, posts on the treads, a top rail and a knee rail; on the wall a rail on
	# brackets
	var rail := Mk.mat(Color("#3b3026"), 0.35, 0.6)
	var hand := Lux.walnut()
	var pitch := func(z: float) -> float: return 0.2 + (-0.5 - z) / 0.17 * 0.2
	var za := -0.42
	var zb := -2.03
	var ya: float = pitch.call(za) + 0.9
	var yb: float = pitch.call(zb) + 0.9
	var rx := 2.245
	Mk.box(self, Vector3(0.05, ya, 0.05), o + Vector3(rx, ya / 2.0, za), Lux.walnut_dark())
	Mk.box(self, Vector3(0.06, 0.02, 0.06), o + Vector3(rx, ya + 0.01, za), Lux.brass())
	Mk.cyl(self, 0.02, 0.9, o + Vector3(rx, 2.0 + 0.45, zb), rail, Vector3.ZERO, -1.0, 12)
	for i in [3, 6]:
		var zc: float = -0.5 - 0.17 * i - 0.085
		var y0: float = 0.2 * (i + 1)
		var y1: float = pitch.call(zc) + 0.9
		Mk.cyl(self, 0.016, y1 - y0, o + Vector3(rx, (y0 + y1) / 2.0, zc), rail, Vector3.ZERO, -1.0, 12)
	Mk.tube(self, [o + Vector3(rx, ya + 0.02, za), o + Vector3(rx, yb, zb)], 0.021, hand)
	Mk.tube(self, [o + Vector3(rx, ya - 0.45, za), o + Vector3(rx, yb - 0.45, zb)], 0.013, rail)
	Mk.sph(self, 0.021, o + Vector3(rx, yb, zb), hand, Vector3.ONE, 12)
	var wx := 2.93
	Mk.tube(self, [o + Vector3(wx, ya - 0.05, za - 0.05), o + Vector3(wx, yb - 0.05, zb)], 0.018, hand)
	for k in 4:
		var bz := lerpf(za - 0.15, zb + 0.1, k / 3.0)
		var by: float = pitch.call(bz) + 0.85
		Mk.cyl(self, 0.007, 0.07, o + Vector3(wx + 0.035, by - 0.03, bz), Lux.brass(), Vector3(0, 0, 90), -1.0, 8)
		Mk.cyl(self, 0.022, 0.008, o + Vector3(2.996, by - 0.03, bz), Lux.brass(), Vector3(0, 0, 90), -1.0, 14)
	_brass_sign(o + Vector3(2.6, 2.32, -0.448), 0.0, 0.4, 0.15)
	_text(self, "1층 ↑", o + Vector3(2.6, 2.32, -0.429), 80, Color("#d9b36a"), Mk.font_b, 0.0006)
	for sx in [-0.16, 0.16]:
		Mk.cyl(self, 0.003, 0.2, o + Vector3(2.6 + sx, 2.5, -0.44), Lux.brass(), Vector3.ZERO, -1.0, 6)
	_block(Vector3(0.86, 2.0, 1.8), o + Vector3(2.62, 1.0, -1.35))
	_usable("b1_up", Vector3(0.8, 2.0, 1.7), o + Vector3(2.6, 1.0, -1.35))

	# 1.25.0: 철제 선반 대신 호두나무 보관장 둘 (자리 · 크기 그대로). 아래는 닫힌 문, 위는 불이 들어오는 칸에 보관 상자
	var names := [["골목 친구들 예비", "바다 친구들 예비", "계란이 예비", "겨울 친구들"], ["골목 간식", "계란 302종 1", "계란 302종 2", "집게 부품"]]
	for k in 2:
		_b1_cabinet(o + Vector3([-1.9, -0.1][k], 0, -2.0), k, names[k])
		_block(Vector3(1.7, 2.0, 0.6), o + Vector3([-1.9, -0.1][k], 1.0, -2.0))
	var coin_box := Mk.box(self, Vector3(0.3, 0.2, 0.25), o + Vector3(-1.35, 0.978, -1.98), Mk.mat(Color("#3e4652"), 0.35, 0.6))
	coin_box.name = "CoinBox"
	Mk.box(self, Vector3(0.12, 0.012, 0.03), o + Vector3(-1.35, 1.084, -1.98), Lux.brass())
	_text(self, "코인 통", o + Vector3(-1.35, 1.0, -1.854), 40, Color("#e9dcc0"), Mk.font_b, 0.0005)

	# the old machine under a sheet, a hand truck, loose boxes
	var card := Mk.mat(Color("#b98c5a"), 0.9)
	var card2 := Mk.mat(Color("#a87b4c"), 0.9)
	var sheet := Mk.fabric(Color("#e2dccf"))
	var cm := o + Vector3(1.4, 0, 1.63)
	Mk.box(self, Vector3(0.96, 1.62, 0.92), cm + Vector3(0, 0.83, 0), sheet)
	Mk.box(self, Vector3(1.04, 0.1, 0.98), cm + Vector3(0, 1.66, 0), sheet)
	Mk.box(self, Vector3(0.98, 0.28, 0.66), cm + Vector3(0, 1.84, 0.08), sheet)
	Mk.box(self, Vector3(1.06, 0.12, 1.0), cm + Vector3(0, 0.06, 0), sheet)
	for f in [[-0.49, -0.2], [-0.49, 0.22], [0.49, -0.16], [0.49, 0.25]]:
		Mk.cyl(self, 0.03, 1.5, cm + Vector3(f[0], 0.85, f[1]), sheet, Vector3.ZERO, 0.045, 10)
	for fx in [-0.36, 0.34]:
		Mk.cyl(self, 0.03, 1.45, cm + Vector3(fx, 0.86, -0.46), sheet, Vector3.ZERO, 0.045, 10)
	Mk.box(self, Vector3(0.3, 0.12, 0.003), o + Vector3(1.4, 1.25, 1.188), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 180, -3))
	var tg := _text(self, "1호기 · 고장\n버리지 말 것", o + Vector3(1.4, 1.25, 1.185), 52, Color("#2b2723"), Mk.font_pen, 0.0005, 180.0)
	tg.rotation_degrees.z = -3
	_block(Vector3(1.04, 2.0, 1.04), o + Vector3(1.4, 1.0, 1.66))
	# a hand truck with two boxes on its toe plate, leaning back against the wall a little
	var htf := Mk.mat(Color("#2c2f36"), 0.5, 0.4)
	var ht := Node3D.new()
	ht.position = o + Vector3(2.45, 0, 1.92)
	ht.rotation_degrees.x = 6.0
	add_child(ht)
	for sx in [-0.17, 0.17]:
		Mk.cyl(ht, 0.013, 1.12, Vector3(sx, 0.62, 0), htf)
		Mk.sph(ht, 0.016, Vector3(sx, 1.18, 0), htf, Vector3.ONE, 8)
	for y in [0.32, 0.64, 0.96]:
		Mk.cyl(ht, 0.009, 0.34, Vector3(0, y, 0), htf, Vector3(0, 0, 90))
	Mk.cyl(ht, 0.016, 0.36, Vector3(0, 1.18, 0), Mk.mat(Color("#1b1c1f"), 0.8), Vector3(0, 0, 90))
	Mk.box(ht, Vector3(0.4, 0.012, 0.22), Vector3(0, 0.03, -0.11), htf)
	Mk.cyl(ht, 0.008, 0.5, Vector3(0, 0.09, 0.05), htf, Vector3(0, 0, 90))
	for sx in [-0.22, 0.22]:
		Mk.cyl(ht, 0.09, 0.05, Vector3(sx, 0.09, 0.05), Mk.mat(Color("#1b1c1f"), 0.8), Vector3(0, 0, 90), -1.0, 20)
		Mk.cyl(ht, 0.04, 0.052, Vector3(sx, 0.09, 0.05), Mk.mat(Color("#9aa0a6"), 0.4, 0.6), Vector3(0, 0, 90), -1.0, 14)
	Mk.box(ht, Vector3(0.38, 0.3, 0.3), Vector3(0, 0.186, -0.16), card)
	Mk.box(ht, Vector3(0.33, 0.26, 0.27), Vector3(0, 0.468, -0.15), card2)
	_block(Vector3(0.6, 1.2, 0.5), o + Vector3(2.45, 0.6, 1.86))
	_b1_box(self, o + Vector3(-2.5, 0, 1.8), Vector3(0.5, 0.34, 0.4), 2.0, Color("#d9d0bf"), "")
	_b1_box(self, o + Vector3(-2.46, 0.34, 1.82), Vector3(0.42, 0.3, 0.36), -4.0, Color("#3b3b3d"), "")
	_block(Vector3(0.6, 1.0, 0.55), o + Vector3(-2.5, 0.5, 1.8))

	lamp_add("b1", _light(o + Vector3(0, 2.05, 0), 5.5, 0.75, Color(1.0, 0.88, 0.7)))
	Mk.probe(self, o + Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 4.5))
	lamp_add("b1", _light(o + Vector3(-2.4, 1.9, 0), 2.5, 0.25, Color(1.0, 0.85, 0.7)))

	# EPS실 (1.8): a steel door with a card reader; only the admin account opens it (main.gd)
	_eps_door(o)
	_eps_room(o)

	# the inner door: 개발자 방
	var pv := _door("dev", o + Vector3(-3.05, 0, 0.35), 0.7, 2.02, 90.0, 95.0, Mk.mat(Color("#8a5a3a"), 0.6))
	Mk.box(pv, Vector3(0.3, 0.14, 0.004), Vector3(0.35, 1.6, 0.025), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, -2))
	var dl := _text(pv, "개발자 방", Vector3(0.35, 1.6, 0.028), 96, Color("#2b2723"), Mk.font_hand, 0.0006)
	dl.rotation_degrees.z = -2
	Mk.sph(pv, 0.025, Vector3(0.62, 1.0, 0.04), Mk.mat(Color("#d8b25a"), 0.3, 0.7), Vector3.ONE, 12)
	Mk.sph(pv, 0.025, Vector3(0.62, 1.0, -0.04), Mk.mat(Color("#d8b25a"), 0.3, 0.7), Vector3.ONE, 12)
	_lock(pv, "dev", 0.62)
	DevRoom.door(pv)
	_note(pv, "dev", Vector3(0.33, 1.34, 0.026), 0.0, 0.32)
	var blk := _block(Vector3(0.14, 2.1, 0.69), o + Vector3(-3.05, 1.05, 0))
	doors.dev.block = blk
	_usable("dev", Vector3(0.12, 2.0, 0.7), o + Vector3(-2.98, 1.0, 0))
	# 1.22: 창고 쪽에도 문틀을 두른다 (벽이 뚫린 자리가 그대로 보여 문이 벽 속에 파묻힌 것처럼 보였다)
	var dtrim := Lux.walnut_dark()
	for jz in [-0.38, 0.38]:
		Mk.box(self, Vector3(0.022, 2.07, 0.07), o + Vector3(-2.988, 1.035, jz), dtrim)
	Mk.box(self, Vector3(0.022, 0.07, 0.83), o + Vector3(-2.988, 2.055, 0.0), dtrim)
	for jz in [-0.35, 0.35]:
		Mk.box(self, Vector3(0.1, 2.02, 0.004), o + Vector3(-3.05, 1.01, jz - signf(jz) * 0.002), dtrim)
	Mk.box(self, Vector3(0.1, 0.004, 0.7), o + Vector3(-3.05, 2.018, 0.0), dtrim)

	_block(Vector3(4.1, 3.0, 0.2), o + Vector3(-1.1, 1.5, -2.3))
	_block(Vector3(1.3, 3.0, 0.2), o + Vector3(2.5, 1.5, -2.3))
	_block(Vector3(1.58, 3.0, 0.2), o + Vector3(-2.31, 1.5, 2.3))
	_block(Vector3(3.78, 3.0, 0.2), o + Vector3(1.21, 1.5, 2.3))
	_block(Vector3(0.84, 0.9, 0.2), o + Vector3(-1.1, 2.55, 2.3))
	_block(Vector3(0.2, 3.0, 2.63), o + Vector3(3.1, 1.5, -0.985))
	_block(Vector3(0.2, 3.0, 1.13), o + Vector3(3.1, 1.5, 1.735))
	_block(Vector3(0.2, 3.0, 1.9), o + Vector3(-3.1, 1.5, -1.3))
	_block(Vector3(0.2, 3.0, 1.9), o + Vector3(-3.1, 1.5, 1.3))


## 1.25.0: 지하 창고의 판벽 · 격자 천장 · 묻힌 등. 방 벽 안쪽 x -3 … 3, z -2.2 … 2.2, 천장 아래면 2.6.
func _b1_lux(o: Vector3) -> void:
	var lx := Node3D.new()
	add_child(lx)
	var C := 2.6
	# 판벽: 엘리베이터 · 소화전함 · 문 · 계단 · 보관장 뒤는 비운다
	for w: Array in [[Vector3(-3.0, 0, 2.2), Vector3(-1.6, 0, 2.2), Vector3.FORWARD], [Vector3(-0.6, 0, 2.2), Vector3(-0.24, 0, 2.2), Vector3.FORWARD],
			[Vector3(0.64, 0, 2.2), Vector3(3.0, 0, 2.2), Vector3.FORWARD],
			[Vector3(3.0, 0, -0.45), Vector3(3.0, 0, 0.28), Vector3.LEFT], [Vector3(3.0, 0, 1.22), Vector3(3.0, 0, 2.155), Vector3.LEFT],
			[Vector3(-3.0, 0, -2.2), Vector3(-3.0, 0, -0.43), Vector3.RIGHT], [Vector3(-3.0, 0, 0.43), Vector3(-3.0, 0, 2.155), Vector3.RIGHT]]:
		Lux.wainscot(lx, o + (w[0] as Vector3), o + (w[1] as Vector3), w[2], 0.9, (w[0] as Vector3).distance_to(w[1]) > 0.5)
	# 격자 천장: 앞뒤로 두 줄, 옆으로 한 줄 (가운데에서 끊어 붙인다), 둘레 몰딩
	for x in [-1.0, 1.0]:
		Lux.beam(lx, o + Vector3(x, 0, -2.2), o + Vector3(x, 0, 2.2), C, 0.16, 0.1)
	for r: Array in [[-3.0, -1.08], [-0.92, 0.92], [1.08, 3.0]]:
		Lux.beam(lx, o + Vector3(r[0], 0, 0), o + Vector3(r[1], 0, 0), C, 0.16, 0.1)
	var pl := Lux.plaster(Color("#ece7dd"))
	Mk.box(lx, Vector3(6.0, 0.05, 0.05), o + Vector3(0, C - 0.025, 2.175), pl)
	Mk.box(lx, Vector3(5.2, 0.05, 0.05), o + Vector3(-0.4, C - 0.025, -2.175), pl)
	Mk.box(lx, Vector3(0.05, 0.05, 4.3), o + Vector3(-2.975, C - 0.025, 0), pl)
	Mk.box(lx, Vector3(0.05, 0.05, 1.55), o + Vector3(2.975, C - 0.025, 1.375), pl)
	Mk.merge(lx)
	# 칸마다 하나씩 묻힌 둥근 등 (지하 스위치)
	var g := lamp_glow("b1", Color("#fff0d8"), 2.6)
	for x in [-2.0, 0.0, 2.0]:
		for z in [-1.1, 1.1]:
			Lux.downlight(self, o + Vector3(x, C, z), g, 0.055)
	lamp_add("b1", _light(o + Vector3(-2.0, 2.1, 1.1), 3.2, 0.35, Color(1.0, 0.9, 0.76)))
	lamp_add("b1", _light(o + Vector3(2.0, 2.1, 1.1), 3.2, 0.35, Color(1.0, 0.9, 0.76)))


## 1.25.0: 지하 보관장 하나 (가운데 아래 c, 등은 -z 벽 쪽). 폭 1.64, 높이 2.02, 깊이 z -0.195 … 0.24.
## 아래는 두 문짝의 닫힌 장, 가운데 선반 위로 두 칸이 열려 있고 칸마다 숨은 등. 칸에는 보관 상자와 이름표.
func _b1_cabinet(c: Vector3, k: int, names: Array) -> void:
	var r := Node3D.new()
	r.position = c
	add_child(r)
	var w := Lux.walnut()
	var wd := Lux.walnut_dark()
	var br := Lux.brass()
	var W := 1.64
	var z0 := -0.195
	var z1 := 0.22
	var D := z1 - z0
	var zc := (z0 + z1) / 2.0
	Mk.box(r, Vector3(W - 0.06, 0.08, D - 0.04), Vector3(0, 0.04, zc - 0.02), Mk.mat(Color("#141516"), 0.6))
	for sx in [-1.0, 1.0]:
		Mk.box(r, Vector3(0.03, 1.9, D), Vector3(sx * (W / 2.0 - 0.015), 1.03, zc), w)
	Mk.box(r, Vector3(W + 0.03, 0.04, D + 0.03), Vector3(0, 2.0, zc + 0.015), wd)
	Mk.box(r, Vector3(W + 0.034, 0.008, 0.008), Vector3(0, 1.984, z1 + 0.034), br)
	Mk.box(r, Vector3(W - 0.06, 1.9, 0.012), Vector3(0, 1.03, z0 + 0.006), wd)
	Mk.box(r, Vector3(W - 0.06, 0.02, D), Vector3(0, 0.09, zc), w)
	# 아래 문 두 짝: 틀을 두른 판, 가운데 쪽에 황동 손잡이
	var dw := (W - 0.06) / 2.0 - 0.004
	for sx in [-1.0, 1.0]:
		var dx: float = sx * (dw / 2.0 + 0.002)
		Mk.box(r, Vector3(dw, 0.74, 0.02), Vector3(dx, 0.47, z1 + 0.01), w)
		for e: Array in [[Vector3(dw - 0.1, 0.025, 0.008), Vector3(dx, 0.79, z1 + 0.024)], [Vector3(dw - 0.1, 0.025, 0.008), Vector3(dx, 0.15, z1 + 0.024)],
				[Vector3(0.025, 0.615, 0.008), Vector3(dx - (dw / 2.0 - 0.0625), 0.47, z1 + 0.024)], [Vector3(0.025, 0.615, 0.008), Vector3(dx + (dw / 2.0 - 0.0625), 0.47, z1 + 0.024)]]:
			Mk.box(r, e[0], e[1], wd)
		Mk.cyl(r, 0.007, 0.16, Vector3(sx * 0.05, 0.62, z1 + 0.042), br, Vector3.ZERO, -1.0, 10)
		for ey in [0.55, 0.69]:
			Mk.cyl(r, 0.005, 0.022, Vector3(sx * 0.05, ey, z1 + 0.031), br, Vector3(90, 0, 0), -1.0, 8)
	# 가운데 선반 (앞에 황동 띠), 위 선반, 칸마다 숨은 등
	Mk.box(r, Vector3(W - 0.06, 0.035, D + 0.035), Vector3(0, 0.86, zc + 0.0175), wd)
	Mk.box(r, Vector3(W - 0.06, 0.006, 0.004), Vector3(0, 0.86, z1 + 0.037), br)
	var levels := [0.8775, 1.3425]
	for y in [1.33]:
		Mk.box(r, Vector3(W - 0.06, 0.025, D - 0.01), Vector3(0, y, zc - 0.005), w)
		Mk.box(r, Vector3(W - 0.06, 0.012, 0.004), Vector3(0, y, z1 - 0.008), br)
	var g := lamp_glow("b1", Color("#ffe8c8"), 1.6)
	for y in [1.3175 - 0.002, 1.98 - 0.002]:
		Mk.box(r, Vector3(W - 0.12, 0.004, 0.012), Vector3(0, y, z1 - 0.05), g)
	# 보관 상자: [칸, x, 크기, 돌림, 색, 이름표 번호 (-1 없음)]
	var cols := [Color("#d9d0bf"), Color("#3b3b3d"), Color("#8b927d"), Color("#2d3a4a")]
	var stock := [[0, -0.44, Vector3(0.5, 0.3, 0.34), -1.5, 0, 0], [0, 0.16, Vector3(0.4, 0.26, 0.32), 2.0, 1 + k, -1], [0, 0.56, Vector3(0.3, 0.2, 0.3), -3.0, 2, -1],
		[1, -0.4, Vector3(0.52, 0.3, 0.34), 1.0, 3 - k, 1], [1, 0.3, Vector3(0.46, 0.28, 0.34), -2.0, 0, 2], [1, 0.3, Vector3(0.38, 0.16, 0.3), 4.0, 2, -1]]
	var labels: Array = []
	for i in stock.size():
		if k == 0 and i == 2:
			continue  # 코인 통 자리
		var q: Array = stock[i]
		var base: float = levels[int(q[0])]
		if i == 5:
			base += 0.28
		var col: Color = cols[int(q[4]) % 4]
		var lb := "" if int(q[5]) < 0 else str(names[int(q[5])])
		var at := Vector3(float(q[1]), base, 0.0)
		labels.append(_b1_box(r, at, q[2], float(q[3]), col, lb, true))
	var placed: Array = []
	for l: Array in labels:
		if l.is_empty():
			continue
		placed.append([r.transform * (l[0] as Vector3), l[1], l[2]])
	# 문의 이름판
	Mk.box(r, Vector3(0.36, 0.07, 0.004), Vector3(-(dw / 2.0 + 0.002), 0.7, z1 + 0.0225), br)
	placed.append([r.transform * Vector3(-(dw / 2.0 + 0.002), 0.7, z1 + 0.026), 0.0, str(names[3])])
	Mk.merge(r)
	for l: Array in placed:
		_text(self, str(l[2]), l[0], 48, Color("#2b2723"), Mk.font_b, 0.0005, float(l[1]))


## 1.25.0: 뚜껑이 있는 천 보관 상자 (바닥 가운데 at, 크기 sz, 돌림 yaw). 이름이 있으면 앞에 황동 이름표 틀.
## in_node면 글씨 자리를 [위치 (부모 안), 돌림, 글]로 돌려준다 (글씨는 합치지 않으므로); 아니면 바로 단다.
func _b1_box(p: Node3D, at: Vector3, sz: Vector3, yaw: float, col: Color, label: String, in_node := false) -> Array:
	var it := Node3D.new()
	it.position = at
	it.rotation_degrees.y = yaw
	p.add_child(it)
	var m := Mk.mat(col, 0.85)
	Mk.box(it, sz - Vector3(0.006, 0.03, 0.006), Vector3(0, (sz.y - 0.03) / 2.0, 0), m)
	Mk.box(it, Vector3(sz.x, 0.034, sz.z), Vector3(0, sz.y - 0.017, 0), Mk.mat(col.darkened(0.12), 0.8))
	if label == "":
		return []
	var fz := sz.z / 2.0 - 0.003
	var ly := sz.y * 0.5
	Mk.box(it, Vector3(0.2, 0.07, 0.004), Vector3(0, ly, fz + 0.002), Lux.brass())
	Mk.box(it, Vector3(0.18, 0.054, 0.002), Vector3(0, ly, fz + 0.004), Mk.mat(Color("#f4efe4"), 0.9))
	var tp := it.transform * Vector3(0, ly, fz + 0.0058)
	if in_node:
		return [tp, yaw, label]
	_text(self, label, p.transform * tp, 40, Color("#2b2723"), Mk.font_b, 0.0005, yaw)
	return []


# --- 개발자 방 ---------------------------------------------------------------------------

func _dev_room() -> void:
	var o := OB
	# walls: cream striped paper, worn in places; the window wall has blue and green dots
	var paper := DevRoom.linen_wall()  # 1.23: 리넨 벽지 (전에는 줄무늬와 물방울)
	var dotted := paper
	Mk.box(self, Vector3(0.1, 2.5, 3.7), o + Vector3(-6.65, 1.25, 0), paper)
	Mk.box(self, Vector3(3.6, 2.5, 0.1), o + Vector3(-4.85, 1.25, -1.85), dotted)
	Mk.box(self, Vector3(3.6, 2.5, 0.1), o + Vector3(-4.85, 1.25, 1.85), paper)
	for zs in [-1.075, 1.075]:
		Mk.box(self, Vector3(0.01, 2.5, 1.45), o + Vector3(-3.105, 1.25, zs), paper)
	Mk.box(self, Vector3(0.01, 0.48, 0.7), o + Vector3(-3.105, 2.26, 0), paper)
	# skirting boards with a rounded top bead, all the way round (not across the doors)
	_skirting(o + Vector3(-6.6, 0, -1.8), o + Vector3(-6.6, 0, 0.52), Vector3.RIGHT)
	_skirting(o + Vector3(-6.6, 0, 1.38), o + Vector3(-6.6, 0, 1.8), Vector3.RIGHT)
	_skirting(o + Vector3(-6.6, 0, -1.8), o + Vector3(-3.11, 0, -1.8), Vector3.BACK)
	_skirting(o + Vector3(-6.6, 0, 1.8), o + Vector3(-3.11, 0, 1.8), Vector3.FORWARD)
	for zz in [[-1.8, -0.4], [0.4, 1.8]]:
		_skirting(o + Vector3(-3.11, 0, zz[0]), o + Vector3(-3.11, 0, zz[1]), Vector3.LEFT)
	# wood floor, light ceiling with a square fluorescent panel
	# oak boards with real grain, a thin lacquer and some wear; painted ceiling with a cove moulding
	Mk.box(self, Vector3(3.6, 0.02, 3.7), o + Vector3(-4.85, -0.01, 0), _surf("floor_wood", 0.625, 1.0, "floor_wood_n", 0.7, "floor_wood_r", Color.WHITE, 0.22))
	Mk.box(self, Vector3(3.6, 0.06, 3.7), o + Vector3(-4.85, 2.53, 0), _surf("", 1.0, 0.95, "paper_n", 0.22, "", Color("#ebe8e0")))
	var cove := Mk.mat(Color("#f1eee7"), 0.7)
	for w in [[Vector3(-6.6, 0, -1.8), Vector3(-6.6, 0, 1.8), Vector3.RIGHT], [Vector3(-3.11, 0, -1.8), Vector3(-3.11, 0, 1.8), Vector3.LEFT],
			[Vector3(-6.6, 0, -1.8), Vector3(-3.11, 0, -1.8), Vector3.BACK], [Vector3(-6.6, 0, 1.8), Vector3(-3.11, 0, 1.8), Vector3.FORWARD]]:
		var a: Vector3 = o + (w[0] as Vector3)
		var b: Vector3 = o + (w[1] as Vector3)
		var n: Vector3 = w[2]
		var along := (b - a).abs()
		var len := along.length()
		var mid := (a + b) * 0.5
		var sz := Vector3(len, 0, 0) if along.x > 0.1 else Vector3(0, 0, len)
		Mk.box(self, sz + Vector3(0, 0.035, 0) + n.abs() * 0.01, mid + Vector3(0, 2.4825, 0) + n * 0.005, cove)
		Mk.box(self, sz + Vector3(0, 0.01, 0) + n.abs() * 0.04, mid + Vector3(0, 2.495, 0) + n * 0.02, cove)
		Mk.cyl(self, 0.017, len, mid + Vector3(0, 2.475, 0) + n * 0.013, cove, Vector3(0, 0, 90) if along.x > 0.1 else Vector3(90, 0, 0), -1.0, 12)
	# 1.23: 둥근 천장등: 황동 테에 우윳빛 유리, 가운데 작은 황동 꼭지
	var brass_c := Mk.mat(Color("#c8a964"), 0.28, 0.85)
	Mk.cyl(self, 0.25, 0.024, o + Vector3(-4.85, 2.488, 0), brass_c, Vector3.ZERO, -1.0, 48)
	Mk.sph(self, 0.225, o + Vector3(-4.85, 2.47, 0), lamp_glow("dev", Color("#fff3df"), 2.0), Vector3(1, 0.3, 1), 36)
	Mk.sph(self, 0.014, o + Vector3(-4.85, 2.4, 0), brass_c, Vector3.ONE, 12)
	var panel_l := _light(o + Vector3(-4.85, 2.1, 0), 4.8, 0.85, Color(1.0, 0.94, 0.84))
	panel_l.light_size = 0.2
	panel_l.light_specular = 0.0  # 큰 등은 반사 상자에 이미 비친다
	panel_l.shadow_opacity = 0.85
	panel_l.shadow_bias = 0.04
	shadow_lights.append(panel_l)
	lamp_add("dev", panel_l)
	# light bounced off the floor onto the ceiling and the upper walls
	var up := SpotLight3D.new()
	up.position = o + Vector3(-4.85, 0.35, 0.1)
	up.rotation_degrees.x = 90.0
	up.spot_range = 3.2
	up.spot_angle = 80.0
	up.spot_attenuation = 0.6
	up.light_energy = 0.28
	up.light_color = Color("#ffdcb8")
	up.light_specular = 0.0
	add_child(up)
	lamp_add("dev", up)
	# daylight from the window, softer when it is cloudy, almost nothing at night
	var win := SpotLight3D.new()
	var wp := o + Vector3(-5.6, 1.75, -1.62)
	win.position = wp
	win.basis = Basis.looking_at(o + Vector3(-5.45, 0.0, 0.6) - wp, Vector3.UP)
	win.spot_range = 4.2
	win.spot_angle = 62.0
	win.spot_attenuation = 0.8
	win.spot_angle_attenuation = 1.6
	win.light_specular = 0.35
	add_child(win)
	window_lights.append([win, {"night": 0.05, "dawn": 0.55, "day": 1.35, "dusk": 0.7}])
	var sky_l := _light(o + Vector3(-5.6, 1.45, -1.45), 2.6, 0.3)
	sky_l.light_specular = 0.1
	window_lights.append([sky_l, {"night": 0.03, "dawn": 0.2, "day": 0.4, "dusk": 0.25}])
	Mk.probe(self, o + Vector3(-4.85, 1.25, 0), Vector3(3.6, 2.5, 3.7))
	_room_ao(o)
	var dsw: Array = _plate(o + Vector3(-3.1, 1.25, -0.62), "switch1", 90.0, "dev")
	lamp_rocker("dev", dsw[0])
	_usable("sw_dev", Vector3(0.06, 0.14, 0.1), o + Vector3(-3.13, 1.25, -0.62))

	# door casing on the corridor side
	var trim := Mk.mat(Color("#ddd5c6"), 0.6)
	for jz in [-0.375, 0.375]:
		Mk.box(self, Vector3(0.02, 2.06, 0.05), o + Vector3(-3.12, 1.03, jz), trim)
	Mk.box(self, Vector3(0.02, 0.05, 0.8), o + Vector3(-3.12, 2.045, 0.0), trim)
	# laid out like the photo: desk on the left wall, bed under the window on the right,
	# closet with clothes on the far wall, laptop table by the door
	_dev_desk(o)
	_dev_shelf(o)
	_dev_closet(o)
	_dev_window(o)
	_dev_bed(o)
	_dev_corner(o)
	DevRoom.things(self, o)
	_block(Vector3(0.2, 3.0, 3.8), o + Vector3(-6.7, 1.5, 0))
	_block(Vector3(3.7, 3.0, 0.2), o + Vector3(-4.85, 1.5, -1.9))
	_block(Vector3(3.7, 3.0, 0.2), o + Vector3(-4.85, 1.5, 1.9))


## The desk along the left wall: oak top on a white steel frame, a 32-inch monitor turned toward
## the chair, an RGB keyboard on a black mat, a white mouse, a row of books, a tablet, a drink,
## a power strip with chargers and the cables you would really find there. The chair, the PC
## and a drawer unit under the desk.
func _dev_desk(o: Vector3) -> void:
	var desk := _surf("wood", 1.25, 0.45, "wood_n", 0.4, "", Color("#8a5a3c"), 0.3)  # 1.23: 호두나무 상판, 검은 다리
	var steel := Mk.mat(Color("#25272b"), 0.45, 0.35)
	var metal := Mk.mat(Color("#c4c4c2"), 0.35, 0.85)
	var black := Mk.mat(Color("#1a1b1e"), 0.7)
	var cab := _cable_mat(Color("#141416"))
	var cab_w := _cable_mat(Color("#e9e7e2"))
	var white := _surf("", 1.0, 0.4, "", 1.0, "grime", Color("#f2f1ee"), 0.18)
	# desk 1.45 × 0.66, top at 0.76 (local x along the wall, local +z toward the room)
	var dk := Node3D.new()
	dk.position = o + Vector3(-3.975, 0, 1.47)
	dk.rotation_degrees.y = 180.0
	add_child(dk)
	Mk.box(dk, Vector3(1.45, 0.028, 0.66), Vector3(0, 0.746, 0), desk)
	for sz in [-1.0, 1.0]:
		Mk.box(dk, Vector3(1.37, 0.04, 0.02), Vector3(0, 0.712, sz * 0.29), steel)
	for sx in [-1.0, 1.0]:
		Mk.box(dk, Vector3(0.02, 0.04, 0.56), Vector3(sx * 0.695, 0.712, 0), steel)
		Mk.box(dk, Vector3(0.03, 0.03, 0.54), Vector3(sx * 0.695, 0.075, 0), steel)
		for sz in [-1.0, 1.0]:
			Mk.box(dk, Vector3(0.04, 0.686, 0.04), Vector3(sx * 0.695, 0.351, sz * 0.29), steel)
			Mk.box(dk, Vector3(0.044, 0.008, 0.044), Vector3(sx * 0.695, 0.004, sz * 0.29), black)
			Mk.cyl(dk, 0.0055, 0.004, Vector3(sx * 0.706, 0.712, sz * 0.24), metal, Vector3(0, 0, 90), -1.0, 6)
	Mk.cyl(dk, 0.03, 0.003, Vector3(-0.42, 0.7605, -0.25), Mk.mat(Color("#2a2b2e"), 0.6), Vector3.ZERO, -1.0, 20)
	Mk.cyl(dk, 0.022, 0.004, Vector3(-0.42, 0.7605, -0.25), Mk.mat(Color("#0c0c0d"), 0.9), Vector3.ZERO, -1.0, 20)
	Mk.box(dk, Vector3(1.0, 0.003, 0.44), Vector3(0.125, 0.7615, 0.11), Mk.mat(Color("#141517"), 0.92))
	_blob(o + Vector3(-3.975, 0, 1.47), 0.66, 0.27, 0.16, 0.84)
	for lx in [-3.28, -4.67]:
		for lz in [1.18, 1.76]:
			_blob(o + Vector3(lx, 0, lz), 0.022, 0.022, 0.05, 0.5)
	_ring(o + Vector3(-4.66, 0.7605, 1.22), 0.033)

	# 32-inch monitor on a slim stand, turned toward the chair
	var chair_p := o + Vector3(-4.12, 0, 0.82)
	var mn := Node3D.new()
	mn.position = o + Vector3(-3.6, 0.76, 1.5)
	var away := mn.position - chair_p
	away.y = 0.0
	mn.basis = Basis.looking_at(away, Vector3.UP)
	add_child(mn)
	var dmetal := Mk.mat(Color("#232428"), 0.4, 0.6)
	Mk.box(mn, Vector3(0.25, 0.012, 0.19), Vector3(0, 0.006, -0.03), dmetal)
	Mk.box(mn, Vector3(0.042, 0.3, 0.02), Vector3(0, 0.16, -0.08), dmetal, Vector3(-6, 0, 0))
	Mk.box(mn, Vector3(0.1, 0.05, 0.03), Vector3(0, 0.31, -0.06), dmetal)
	Mk.box(mn, Vector3(0.46, 0.27, 0.03), Vector3(0, 0.355, -0.036), Mk.mat(Color("#111214"), 0.68))
	Mk.box(mn, Vector3(0.724, 0.424, 0.014), Vector3(0, 0.355, -0.012), Mk.mat(Color("#0e0f11"), 0.5))
	Mk.box(mn, Vector3(0.708, 0.398, 0.001), Vector3(0, 0.362, -0.0045), Mk.glow(Color("#0f1d28"), 0.6))
	Mk.box(mn, Vector3(0.712, 0.402, 0.001), Vector3(0, 0.362, -0.0036), _screen_glass())
	Mk.sph(mn, 0.0022, Vector3(0.31, 0.15, -0.0045), Mk.glow(Color("#8fd0ff"), 2.0), Vector3.ONE, 6)
	# 1.22: 화면에는 코드 편집기 (전에는 거의 검은 화면에 작은 초록 글씨 몇 줄)
	var svp := SubViewport.new()
	svp.size = Vector2i(1024, 576)
	svp.disable_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(svp)
	var scv := Control.new()
	scv.size = Vector2(1024, 576)
	svp.add_child(scv)
	scv.draw.connect(DevRoom.draw_code.bind(scv))
	var sq := QuadMesh.new()
	sq.size = Vector2(0.704, 0.396)
	var smi := MeshInstance3D.new()
	smi.mesh = sq
	smi.position = Vector3(0, 0.362, -0.0035)
	var ssm := StandardMaterial3D.new()
	ssm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ssm.albedo_texture = svp.get_texture()
	ssm.albedo_color = Color(0.92, 0.92, 0.92)
	smi.material_override = ssm
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mn.add_child(smi)
	_light(mn.transform * Vector3(0, 0.36, 0.3), 1.3, 0.25, Color(0.62, 0.78, 1.0))
	_usable("monitor", Vector3(0.74, 0.46, 0.1), mn.transform * Vector3(0, 0.36, -0.01), rad_to_deg(mn.basis.get_euler().y))

	# keyboard (1.22: 밑에 깔린 무지개 판과 회색 유리 받침을 없앴다): a low dark case on two back feet so it tilts a
	# little, its keycaps; a black wrist pad in front of it with a little chick
	var kb := Node3D.new()
	kb.position = o + Vector3(-3.93, 0.7645, 1.31)
	var ka := kb.position - chair_p
	ka.y = 0.0
	kb.basis = Basis.looking_at(ka, Vector3.UP)
	add_child(kb)
	var kcase := Node3D.new()
	kcase.position = Vector3(0, 0.004, -0.02)
	kcase.rotation_degrees.x = 3.0
	kb.add_child(kcase)
	Mk.box(kcase, Vector3(0.44, 0.02, 0.145), Vector3(0, 0.01, 0), Mk.mat(Color("#1d1e22"), 0.45, 0.4))
	Mk.box(kcase, Vector3(0.42, 0.002, 0.13), Vector3(0, 0.0205, 0.0), Mk.mat(Color("#0c0d0f"), 0.8))
	for fx in [-0.19, 0.19]:
		Mk.box(kb, Vector3(0.03, 0.008, 0.012), Vector3(fx, 0.004, -0.085), Mk.mat(Color("#141518"), 0.7))
	_keys(kcase, [[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2], [1.5, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.5], [1.75, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2.25],
		[2.25, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2.75], [1.25, 1.25, 1.25, 6.25, 1.25, 1.25, 1.25, 1.25]], 0.0285, 0.02, 0.009, 0.0285, -0.05, 0.025, Mk.mat(Color("#2b2d32"), 0.72))
	Mk.soft(kb, Vector3(0.4, 0.016, 0.075), Vector3(0, 0.008, 0.1), Mk.fabric(Color("#1b1c1f")), 0.008)
	var chick := Mk.fabric(Color("#ffd84d"))
	Mk.sph(kb, 0.02, Vector3(0.17, 0.035, 0.1), chick, Vector3(1, 0.9, 1), 12)
	Mk.sph(kb, 0.014, Vector3(0.17, 0.06, 0.103), chick, Vector3.ONE, 12)
	Mk.cone(kb, 0.005, 0.01, Vector3(0.17, 0.058, 0.118), Mk.mat(Color("#f08a2c"), 0.6), Vector3(90, 0, 0))
	for sx in [-1.0, 1.0]:
		Mk.sph(kb, 0.0025, Vector3(0.17 + sx * 0.007, 0.064, 0.115), Mk.mat(Color("#141414"), 0.4), Vector3.ONE, 6)
	# white mouse: two buttons, a wheel, its cable
	var ms := Node3D.new()
	ms.position = o + Vector3(-4.3, 0.7645, 1.3)
	ms.basis = kb.basis
	add_child(ms)
	Mk.sph(ms, 0.04, Vector3(0, 0.0165, 0), Mk.mat(Color("#eceae6"), 0.45), Vector3(0.62, 0.42, 1.0), 16)
	Mk.box(ms, Vector3(0.0015, 0.002, 0.028), Vector3(0, 0.0325, -0.02), Mk.mat(Color("#bdbab3"), 0.6))
	Mk.cyl(ms, 0.0055, 0.005, Vector3(0, 0.032, -0.022), Mk.mat(Color("#2a2b2e"), 0.6), Vector3(0, 0, 90), -1.0, 12)

	# cables: monitor, keyboard and mouse into the grommet, a loose tangle behind the monitor,
	# a bundle under the desk tied to the frame, then into the PC
	var gm := o + Vector3(-3.555, 0.752, 1.72)
	_cable(self, [mn.transform * Vector3(0.05, 0.3, -0.055), mn.transform * Vector3(0.05, 0.12, -0.1), mn.transform * Vector3(0.06, 0.006, -0.14), o + Vector3(-3.6, 0.765, 1.68), gm], 0.0035, cab)
	_cable(self, [mn.transform * Vector3(-0.05, 0.3, -0.055), mn.transform * Vector3(-0.07, 0.1, -0.1), o + Vector3(-3.78, 0.764, 1.66), o + Vector3(-3.86, 0.764, 1.58), o + Vector3(-3.76, 0.764, 1.53), o + Vector3(-3.66, 0.764, 1.6), o + Vector3(-3.6, 0.764, 1.7), gm], 0.003, cab)
	_cable(self, [kb.transform * Vector3(0.0, 0.012, -0.096), kb.transform * Vector3(0.02, 0.004, -0.2), o + Vector3(-3.72, 0.764, 1.62), o + Vector3(-3.6, 0.764, 1.7), gm], 0.003, cab)
	_cable(self, [ms.transform * Vector3(0, 0.008, -0.042), ms.transform * Vector3(0.01, 0.003, -0.12), o + Vector3(-4.2, 0.763, 1.6), o + Vector3(-3.95, 0.763, 1.66), o + Vector3(-3.7, 0.763, 1.7), gm], 0.0022, cab_w)
	_cable(self, [gm, o + Vector3(-3.57, 0.62, 1.75), o + Vector3(-3.8, 0.5, 1.77), o + Vector3(-4.1, 0.46, 1.77), o + Vector3(-4.45, 0.42, 1.75), o + Vector3(-4.6, 0.4, 1.66), o + Vector3(-4.62, 0.38, 1.56)], 0.006, cab)
	Mk.box(self, Vector3(0.014, 0.016, 0.022), o + Vector3(-3.8, 0.5, 1.77), Mk.mat(Color("#2b2d31"), 0.8))
	Mk.box(self, Vector3(0.014, 0.016, 0.022), o + Vector3(-4.1, 0.46, 1.77), Mk.mat(Color("#2b2d31"), 0.8))

	# books against the wall: different sizes, hard covers, page edges; a yellow box, pen cup, sticky notes
	var books := [["#e2c34a", 0.235, 0.024, 0.16], ["#3c5a8a", 0.21, 0.03, 0.15], ["#f2efe6", 0.2, 0.02, 0.14], ["#4f7a4a", 0.225, 0.034, 0.16],
		["#c8323d", 0.18, 0.022, 0.13], ["#2f6db3", 0.24, 0.028, 0.17], ["#e8e2d0", 0.19, 0.04, 0.14], ["#5a8f6a", 0.215, 0.026, 0.15],
		["#f0d36a", 0.2, 0.03, 0.15], ["#2b2723", 0.17, 0.018, 0.12], ["#7aa7d6", 0.225, 0.024, 0.16], ["#d9d3c4", 0.205, 0.036, 0.15]]
	var pages := _surf("", 2.0, 0.95, "paper_n", 0.4, "", Color("#efe6d0"))
	var bx := -3.99
	for b in books:
		var t: float = b[2]
		var dp: float = b[3]
		_book(o + Vector3(bx - t / 2.0, 0.76, 1.785 - dp / 2.0), Vector3(t, float(b[1]), dp), Color(b[0]), pages)
		bx -= t + 0.002
	Mk.box(self, Vector3(0.1, 0.08, 0.12), o + Vector3(-4.42, 0.8, 1.72), Mk.mat(Color("#f2c94c"), 0.6))
	var pen_c := o + Vector3(-4.04, 0.76, 1.56)
	Mk.cyl(self, 0.036, 0.1, pen_c + Vector3(0, 0.05, 0), Mk.mat(Color("#3a3c40"), 0.45, 0.6), Vector3.ZERO, -1.0, 20)
	Mk.cyl(self, 0.032, 0.002, pen_c + Vector3(0, 0.0995, 0), Mk.mat(Color("#0d0d0e"), 0.9), Vector3.ZERO, -1.0, 20)
	for pn in [[Vector3(0.01, 0, 0.008), Color("#2a5bd7"), Vector3(8, 0, 6)], [Vector3(-0.012, 0, -0.004), Color("#1c1c1e"), Vector3(-6, 0, -9)], [Vector3(0.0, 0, -0.012), Color("#c8323d"), Vector3(-10, 0, 4)]]:
		var pen := Node3D.new()
		pen.position = pen_c + (pn[0] as Vector3) + Vector3(0, 0.11, 0)
		pen.rotation_degrees = pn[2]
		add_child(pen)
		Mk.cyl(pen, 0.0045, 0.13, Vector3.ZERO, Mk.mat(Color("#f2f1ec"), 0.45), Vector3.ZERO, -1.0, 10)
		Mk.cyl(pen, 0.005, 0.035, Vector3(0, 0.075, 0), Mk.mat(pn[1], 0.45), Vector3.ZERO, -1.0, 10)
		Mk.box(pen, Vector3(0.002, 0.03, 0.004), Vector3(0.006, 0.072, 0), metal)
	Mk.box(self, Vector3(0.076, 0.012, 0.076), o + Vector3(-4.2, 0.766, 1.6), _surf("", 2.0, 0.95, "paper_n", 0.6, "", Color("#f7e27a")), Vector3(0, -7, 0))
	Mk.box(self, Vector3(0.076, 0.0008, 0.076), o + Vector3(-4.198, 0.7724, 1.598), _surf("", 2.0, 0.95, "paper_n", 0.6, "", Color("#fbe98a")), Vector3(2, 3, 0))

	# tablet on a silver stand
	var tb := Node3D.new()
	tb.position = o + Vector3(-4.56, 0.76, 1.6)
	var ta := tb.position - chair_p
	ta.y = 0.0
	tb.basis = Basis.looking_at(ta, Vector3.UP)
	add_child(tb)
	var silver := Mk.mat(Color("#b9bcc2"), 0.35, 0.8)
	Mk.box(tb, Vector3(0.14, 0.01, 0.12), Vector3(0, 0.005, -0.01), silver)
	Mk.box(tb, Vector3(0.03, 0.12, 0.012), Vector3(0, 0.06, -0.05), silver, Vector3(-20, 0, 0))
	var slab := Node3D.new()
	slab.position = Vector3(0, 0.13, -0.03)
	slab.rotation_degrees.x = -18.0
	tb.add_child(slab)
	Mk.box(slab, Vector3(0.25, 0.175, 0.008), Vector3.ZERO, Mk.mat(Color("#1b1c1f"), 0.4, 0.3))
	Mk.box(slab, Vector3(0.232, 0.157, 0.001), Vector3(0, 0, 0.0042), Mk.glow(Color("#24364a"), 0.35))
	Mk.box(slab, Vector3(0.236, 0.161, 0.001), Vector3(0, 0, 0.0049), _screen_glass())

	# iced drink with a straw on a coaster
	Mk.box(self, Vector3(0.095, 0.004, 0.095), o + Vector3(-4.6, 0.762, 1.34), Mk.mat(Color("#33415c"), 0.85), Vector3(0, 12, 0))
	Mk.cyl(self, 0.031, 0.055, o + Vector3(-4.6, 0.7915, 1.34), Mk.mat(Color("#e0973f"), 0.25), Vector3.ZERO, 0.03)
	Mk.cyl(self, 0.045, 0.125, o + Vector3(-4.6, 0.8265, 1.34), Mk.glass(Color(0.92, 0.95, 1.0, 0.25)), Vector3.ZERO, 0.033)
	Mk.cyl(self, 0.046, 0.01, o + Vector3(-4.6, 0.892, 1.34), Mk.glass(Color(0.92, 0.95, 1.0, 0.4)))
	Mk.cyl(self, 0.0055, 0.2, o + Vector3(-4.593, 0.9, 1.346), Mk.mat(Color("#e9d9a0"), 0.35), Vector3(5, 0, -8))

	# the note
	var note_p := o + Vector3(-4.5, 0.7645, 1.2)
	Mk.box(self, Vector3(0.16, 0.003, 0.12), note_p, _surf("", 2.0, 0.95, "paper_n", 0.5, "", Color("#fbf3c8")), Vector3(0, 8, 0))
	var nl := _text(self, "읽어 주세요", note_p + Vector3(0, 0.003, 0), 56, Color("#2b2723"), Mk.font_hand, 0.0005)
	nl.rotation_degrees = Vector3(-90, 188, 0)
	_usable("note", Vector3(0.3, 0.3, 0.3), note_p + Vector3(0, 0.035, 0))

	# white power strip on the desk with a blue charger and a black adapter, an air-con remote
	var ps := o + Vector3(-3.47, 0.76, 1.22)
	Mk.box(self, Vector3(0.34, 0.035, 0.06), ps + Vector3(0, 0.0175, 0), Mk.mat(Color("#f0efeb"), 0.5))
	for i in 4:
		Mk.box(self, Vector3(0.035, 0.002, 0.03), ps + Vector3(-0.1 + i * 0.07, 0.0355, 0), Mk.mat(Color("#2a2c30"), 0.6))
	Mk.box(self, Vector3(0.02, 0.006, 0.02), ps + Vector3(0.15, 0.037, 0), Mk.glow(Color("#ff7a3d"), 1.6))
	Mk.box(self, Vector3(0.032, 0.036, 0.032), ps + Vector3(-0.03, 0.053, 0), Mk.mat(Color("#5aa3e0"), 0.4))
	Mk.box(self, Vector3(0.045, 0.03, 0.05), ps + Vector3(0.04, 0.05, 0.004), Mk.mat(Color("#161719"), 0.55))
	_cable(self, [ps + Vector3(0.17, 0.0175, 0), o + Vector3(-3.27, 0.77, 1.16), o + Vector3(-3.255, 0.6, 1.14), o + Vector3(-3.25, 0.2, 1.16), o + Vector3(-3.27, 0.012, 1.3), o + Vector3(-3.3, 0.02, 1.62), o + Vector3(-3.35, 0.2, 1.77), o + Vector3(-3.36, 0.3, 1.785)], 0.0035, cab_w)
	_cable(self, [ps + Vector3(-0.03, 0.06, -0.018), o + Vector3(-3.52, 0.766, 1.15), o + Vector3(-3.53, 0.6, 1.13), o + Vector3(-3.55, 0.35, 1.13), o + Vector3(-3.6, 0.22, 1.15)], 0.0022, cab_w)
	_cable(self, [ps + Vector3(0.04, 0.05, 0.03), o + Vector3(-3.42, 0.765, 1.35), o + Vector3(-3.45, 0.7625, 1.5), o + Vector3(-3.52, 0.7625, 1.62), gm], 0.003, cab)
	# (1.22: 손목 받침과 겹치지 않게 키보드 오른쪽 옆으로)
	var rc := o + Vector3(-3.675, 0.772, 1.31)
	Mk.box(self, Vector3(0.16, 0.015, 0.05), rc, Mk.mat(Color("#f3f2ee"), 0.45), Vector3(0, 86, 0))
	Mk.box(self, Vector3(0.045, 0.001, 0.028), rc + Vector3(0.002, 0.008, -0.03), Mk.mat(Color("#2b2f2a"), 0.3), Vector3(0, 86, 0))
	_plate(o + Vector3(-3.36, 0.3, 1.8), "outlet")

	# 1.23: the memos are pinned to a linen board in a walnut frame above the desk, each with a brass pin
	var pbc := o + Vector3(-4.105, 1.53, 1.794)
	Mk.box(self, Vector3(0.98, 0.5, 0.012), pbc, Mk.fabric(Color("#c9c2b1")))
	var pbw := _surf("wood", 0.9, 0.45, "wood_n", 0.4, "", Color("#8a5a3c"), 0.25)
	for s in [-1.0, 1.0]:
		Mk.box(self, Vector3(1.02, 0.025, 0.022), pbc + Vector3(0, s * 0.2625, -0.004), pbw)
		Mk.box(self, Vector3(0.025, 0.5, 0.022), pbc + Vector3(s * 0.4975, 0, -0.004), pbw)
	var pin := Mk.mat(Color("#c8a964"), 0.28, 0.85)
	var memo := ["곰 귀 더 동그랗게", "고래는 더 크게", "집게 흔들림 줄이기", "2층 열쇠 어디 뒀지?", "다음 한정: 골목 간식", "계란 302종 다 넣기!"]
	var memo_c := ["#f6efd2", "#f3dfe0", "#dfe8f2", "#f6efd2", "#e3eedb", "#f3dfe0"]
	for i in memo.size():
		var px := -3.78 - (i % 3) * 0.3 - (0.05 if i >= 3 else 0.0)
		var py := 1.62 - int(i / 3.0) * 0.2
		var tilt: float = [-3.0, 2.0, -1.0, 3.0, -2.0, 1.5][i]
		Mk.box(self, Vector3(0.14, 0.14, 0.003), o + Vector3(px, py, 1.7855), _surf("", 2.0, 0.95, "paper_n", 0.6, "", Color(memo_c[i])), Vector3(-3, 0, -tilt))
		Mk.sph(self, 0.007, o + Vector3(px, py + 0.055, 1.781), pin, Vector3.ONE, 10)
		var ml := _text(self, str(memo[i]), o + Vector3(px, py, 1.7815), 40, Color("#2b2723"), Mk.font_hand, 0.0005, 180.0)
		ml.rotation_degrees.z = tilt
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.width = 250

	# PC under the far end of the desk (1.22: 다시 만듦 — 위에 길게 튀어나온 판을 없애고, 유리 옆판 안에 메인보드 · 그래픽카드 ·
	# 쿨러 · 램 · 파워 덮개가 보이는 보통 미들 타워로). Local +x: the glass side toward the room, local +z: the front.
	var pc := Node3D.new()
	pc.position = o + Vector3(-4.42, 0, 1.55)
	pc.rotation_degrees.y = 90.0
	add_child(pc)
	var case_m := Mk.mat(Color("#16171a"), 0.55, 0.35)
	var dark_m := Mk.mat(Color("#0c0d0f"), 0.7)
	var pcb := Mk.mat(Color("#1d2421"), 0.6)
	var alu := Mk.mat(Color("#8e9298"), 0.35, 0.8)
	const PW := 0.2
	const PH := 0.44
	const PD := 0.42
	const FY := 0.018
	for fz in [-0.17, 0.17]:
		for fx in [-0.07, 0.07]:
			Mk.cyl(pc, 0.016, FY, Vector3(fx, FY / 2.0, fz), dark_m, Vector3.ZERO, -1.0, 12)
	var y0 := FY
	# shell: back side panel, top, bottom, rear, the front with a mesh panel
	Mk.box(pc, Vector3(0.006, PH, PD), Vector3(-PW / 2.0 + 0.003, y0 + PH / 2.0, 0), case_m)
	Mk.box(pc, Vector3(PW, 0.008, PD), Vector3(0, y0 + PH - 0.004, 0), case_m)
	Mk.box(pc, Vector3(PW, 0.008, PD), Vector3(0, y0 + 0.004, 0), case_m)
	Mk.box(pc, Vector3(PW, PH, 0.006), Vector3(0, y0 + PH / 2.0, -PD / 2.0 + 0.003), case_m)
	Mk.box(pc, Vector3(PW, PH, 0.012), Vector3(0, y0 + PH / 2.0, PD / 2.0 - 0.006), case_m)
	Mk.box(pc, Vector3(PW - 0.03, PH - 0.05, 0.002), Vector3(0, y0 + PH / 2.0 - 0.01, PD / 2.0 + 0.0005), Mk.tex_mat(Mk.tiles(Color("#26282c"), Color("#232529"), Color("#0b0c0e"), 64), 0.8, Vector3(14, 30, 1)))
	# front fans glowing softly through the mesh
	for fy in [0.14, 0.3]:
		Mk.cyl(pc, 0.06, 0.004, Vector3(0, y0 + fy, PD / 2.0 - 0.016), Mk.glow(Color("#7fb6ff"), 0.9), Vector3(90, 0, 0), 0.052, 28)
	# top: a dust filter, power button and two USB ports at the front edge
	Mk.box(pc, Vector3(PW - 0.04, 0.002, PD - 0.12), Vector3(0, y0 + PH + 0.001, -0.03), Mk.tex_mat(Mk.tiles(Color("#2a2c30"), Color("#26282c"), Color("#0b0c0e"), 64), 0.8, Vector3(10, 22, 1)))
	Mk.cyl(pc, 0.009, 0.004, Vector3(0.045, y0 + PH + 0.002, PD / 2.0 - 0.03), Mk.mat(Color("#2a2b2e"), 0.4, 0.5), Vector3.ZERO, -1.0, 16)
	Mk.cyl(pc, 0.0105, 0.002, Vector3(0.045, y0 + PH + 0.0015, PD / 2.0 - 0.03), Mk.glow(Color("#6fb8ff"), 1.6), Vector3.ZERO, 0.009, 16)
	for ux in [-0.01, -0.035]:
		Mk.box(pc, Vector3(0.014, 0.002, 0.006), Vector3(ux, y0 + PH + 0.001, PD / 2.0 - 0.03), Mk.mat(Color("#050506"), 0.9))
	# inside, seen through the glass: the board on the far side, the power-supply cover along the bottom,
	# the CPU cooler with its fan, four memory sticks, the graphics card, a rear fan
	var inner := Node3D.new()
	pc.add_child(inner)
	Mk.box(inner, Vector3(0.004, 0.3, 0.26), Vector3(-PW / 2.0 + 0.012, y0 + 0.28, -0.05), pcb)
	Mk.box(inner, Vector3(PW - 0.012, 0.1, PD - 0.02), Vector3(0, y0 + 0.058, 0), Mk.mat(Color("#1b1c20"), 0.6, 0.3))
	Mk.box(inner, Vector3(0.002, 0.012, 0.2), Vector3(PW / 2.0 - 0.008, y0 + 0.1, 0.02), Mk.mat(Color("#d9dde3"), 0.5))
	var cool := Vector3(-0.03, y0 + 0.31, -0.06)
	Mk.box(inner, Vector3(0.1, 0.11, 0.05), cool, alu)
	Mk.cyl(inner, 0.05, 0.022, cool + Vector3(0, 0, 0.037), Mk.mat(Color("#202226"), 0.5), Vector3(90, 0, 0), -1.0, 24)
	Mk.cyl(inner, 0.05, 0.002, cool + Vector3(0.0, 0, 0.049), Mk.glow(Color("#9fd0ff"), 1.0), Vector3(90, 0, 0), 0.044, 24)
	for k in 4:
		Mk.box(inner, Vector3(0.03, 0.1, 0.006), Vector3(-0.06, y0 + 0.31, 0.03 + k * 0.012), Mk.mat(Color("#2b2d33"), 0.5, 0.3))
		Mk.box(inner, Vector3(0.006, 0.1, 0.006), Vector3(-0.044, y0 + 0.31, 0.03 + k * 0.012), Mk.glow(Color(["#ff6a8a", "#ffb04d", "#6fe0a0", "#6fb8ff"][k]), 1.4))
	Mk.box(inner, Vector3(0.12, 0.045, 0.27), Vector3(0.01, y0 + 0.165, -0.02), Mk.mat(Color("#2a2c31"), 0.4, 0.6))
	Mk.box(inner, Vector3(0.002, 0.01, 0.25), Vector3(0.071, y0 + 0.165, -0.02), Mk.glow(Color("#7fb6ff"), 1.6))
	Mk.cyl(inner, 0.045, 0.012, Vector3(-0.02, y0 + 0.31, -PD / 2.0 + 0.014), Mk.mat(Color("#202226"), 0.5), Vector3(90, 0, 0), -1.0, 24)
	# the tinted glass side with its four thumb screws
	Mk.box(pc, Vector3(0.004, PH - 0.01, PD - 0.01), Vector3(PW / 2.0 - 0.002, y0 + PH / 2.0, 0), Mk.glass(Color(0.55, 0.6, 0.68, 0.22))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sy in [0.02, PH - 0.02]:
		for sz in [-PD / 2.0 + 0.02, PD / 2.0 - 0.02]:
			Mk.cyl(pc, 0.006, 0.006, Vector3(PW / 2.0 + 0.002, y0 + sy, sz), alu, Vector3(0, 0, 90), -1.0, 10)
	# a USB stick in the top port
	Mk.box(pc, Vector3(0.012, 0.014, 0.0045), Vector3(-0.01, y0 + PH + 0.008, PD / 2.0 - 0.03), metal)
	Mk.box(pc, Vector3(0.016, 0.036, 0.008), Vector3(-0.01, y0 + PH + 0.032, PD / 2.0 - 0.03), Mk.mat(Color("#3a6fd8"), 0.45))
	_blob(o + Vector3(-4.42, 0, 1.55), 0.21, 0.105, 0.06, 0.6)
	# white drawer unit on casters under the near end
	_drawers(o + Vector3(-3.52, 0, 1.52), 180.0, Vector3(0.42, 0.62, 0.4), [0.052, 0.27, 0.45, 0.598], -1, 0.0, true, white)
	_blob(o + Vector3(-3.52, 0, 1.52), 0.19, 0.18, 0.07, 0.72)

	# chair: white frame, black mesh back with a headrest, padded seat, white arms and base
	var ch := Node3D.new()
	ch.position = chair_p
	var cf := kb.position - chair_p
	cf.y = 0.0
	ch.basis = Basis.looking_at(cf, Vector3.UP)
	add_child(ch)
	DevRoom.chair(ch)
	_blob(chair_p, 0.18, 0.18, 0.16, 0.72)
	_block(Vector3(1.44, 1.0, 0.72), o + Vector3(-3.95, 0.5, 1.47))
	_block(Vector3(0.52, 1.0, 0.52), chair_p + Vector3(0, 0.5, 0))


## A book standing at c (bottom centre), spine toward the room (-z): hard covers and spine in col,
## the page block a little inset so the paper shows at the top and the fore-edge.
func _book(c: Vector3, s: Vector3, col: Color, pages: Material) -> void:
	var cov := Mk.mat(col, 0.7)
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.0025, s.y, s.z), c + Vector3(sx * (s.x / 2.0 - 0.00125), s.y / 2.0, 0), cov)
	Mk.box(self, Vector3(s.x, s.y, 0.003), c + Vector3(0, s.y / 2.0, -s.z / 2.0 + 0.0015), cov)
	Mk.box(self, Vector3(s.x - 0.005, s.y - 0.008, s.z - 0.006), c + Vector3(0, s.y / 2.0, 0.0015), pages)


## The white open shelf at the far end of the desk: a box and folders inside, the calendar,
## a water bottle and two small figures on top.
func _dev_shelf(o: Vector3) -> void:
	var white := _surf("wood", 0.9, 0.45, "wood_n", 0.4, "", Color("#8a5a3c"), 0.25)  # 1.23: 호두나무
	var sh := Node3D.new()
	sh.position = o + Vector3(-4.92, 0, 1.625)
	sh.rotation_degrees.y = 180.0
	add_child(sh)
	for sx in [-1.0, 1.0]:
		Mk.box(sh, Vector3(0.018, 0.932, 0.35), Vector3(sx * 0.191, 0.466, 0), white)
	Mk.box(sh, Vector3(0.4, 0.018, 0.352), Vector3(0, 0.941, 0), white)
	Mk.box(sh, Vector3(0.364, 0.018, 0.33), Vector3(0, 0.05, -0.01), white)
	Mk.box(sh, Vector3(0.364, 0.041, 0.016), Vector3(0, 0.0205, 0.15), Mk.mat(Color("#e4e2dd"), 0.6))
	Mk.box(sh, Vector3(0.364, 0.016, 0.32), Vector3(0, 0.49, -0.01), white)
	Mk.box(sh, Vector3(0.366, 0.9, 0.006), Vector3(0, 0.47, -0.172), Mk.mat(Color("#e9e7e2"), 0.7))
	Mk.box(sh, Vector3(0.22, 0.2, 0.24), Vector3(-0.05, 0.159, -0.02), Mk.mat(Color("#c8463d"), 0.7))
	Mk.box(sh, Vector3(0.12, 0.1, 0.002), Vector3(-0.05, 0.17, 0.1), Mk.mat(Color("#4f9a63"), 0.6))
	Mk.box(sh, Vector3(0.035, 0.24, 0.26), Vector3(0.13, 0.179, -0.02), Mk.mat(Color("#2f5d8a"), 0.6))
	Mk.box(sh, Vector3(0.21, 0.04, 0.29), Vector3(-0.06, 0.518, -0.01), Mk.mat(Color("#f4f2ea"), 0.95))
	for fx in [0.075, 0.14]:
		Mk.box(sh, Vector3(0.06, 0.26, 0.25), Vector3(fx, 0.628, -0.02), Mk.mat(Color("#b48a5f"), 0.85))
	# on top: a flip calendar showing today, a water bottle, two little figures
	var cal := Node3D.new()
	cal.position = o + Vector3(-4.86, 1.01, 1.6)
	cal.rotation_degrees.x = 12.0
	add_child(cal)
	Mk.box(cal, Vector3(0.14, 0.11, 0.004), Vector3.ZERO, Mk.mat(Color("#fbfaf6"), 0.9))
	Mk.box(cal, Vector3(0.14, 0.02, 0.006), Vector3(0, 0.05, 0), Mk.mat(Color("#3f8f8a"), 0.6))
	for i in 7:
		Mk.cyl(cal, 0.004, 0.006, Vector3(-0.06 + i * 0.02, 0.062, 0), Mk.mat(Color("#c4c4c2"), 0.35, 0.85), Vector3(0, 0, 90), -1.0, 8)
	var dd := Time.get_date_dict_from_system()
	var cl := _text(cal, "%d월\n%d" % [int(dd.month), int(dd.day)], Vector3(0, -0.012, -0.003), 64, Color("#2b2723"), Mk.font_b, 0.0005, 180.0)
	cl.line_spacing = -6.0
	Mk.box(self, Vector3(0.14, 0.11, 0.004), o + Vector3(-4.86, 1.01, 1.655), Mk.mat(Color("#e9e6df"), 0.9), Vector3(-14, 0, 0))
	Mk.cyl(self, 0.034, 0.22, o + Vector3(-5.04, 1.06, 1.7), Mk.mat(Color("#3f9a5c"), 0.35))
	Mk.cyl(self, 0.028, 0.035, o + Vector3(-5.04, 1.187, 1.7), Mk.mat(Color("#25603a"), 0.5))
	var fp := o + Vector3(-5.04, 0.95, 1.53)
	Mk.cap(self, 0.017, 0.06, fp + Vector3(0, 0.03, 0), Mk.mat(Color("#4a6fa8"), 0.5))
	Mk.sph(self, 0.017, fp + Vector3(0, 0.075, 0), Mk.mat(Color("#f1d7bd"), 0.6), Vector3.ONE, 10)
	Mk.sph(self, 0.018, fp + Vector3(0, 0.083, 0), Mk.mat(Color("#7fb8e6"), 0.6), Vector3(1, 0.6, 1), 10)
	var yp := o + Vector3(-4.76, 0.95, 1.52)
	Mk.cyl(self, 0.022, 0.006, yp + Vector3(0, 0.003, 0), Mk.mat(Color("#5fae6e"), 0.6), Vector3.ZERO, -1.0, 16)
	Mk.sph(self, 0.022, yp + Vector3(0, 0.028, 0), Mk.mat(Color("#ffd84d"), 0.55), Vector3(1, 0.95, 1), 14)
	Mk.cone(self, 0.005, 0.01, yp + Vector3(0, 0.03, -0.024), Mk.mat(Color("#f08a2c"), 0.6), Vector3(-90, 0, 0))
	_blob(o + Vector3(-4.92, 0, 1.625), 0.2, 0.175, 0.06, 0.65)
	_block(Vector3(0.44, 1.2, 0.4), o + Vector3(-4.92, 0.6, 1.62))
	# black backpack leaning on the wall next to it, the pocket organizer with the first plushes above
	_backpack(o + Vector3(-5.38, 0, 1.66))
	_blob(o + Vector3(-5.38, 0, 1.64), 0.15, 0.09, 0.08, 0.6)
	_block(Vector3(0.4, 1.0, 0.35), o + Vector3(-5.38, 0.5, 1.62))
	# 1.22: 벽에 거는 나무 수납장 (전에는 천 주머니 걸이라 납작한 판에 상자가 붙어 보였다): 원목 옆판과 칸막이,
	# 둥글린 앞 모서리, 뒤판, 아래 두 개의 받침 레일. 여섯 칸에 처음 만든 인형이 하나씩 앉아 있다
	var oak := _surf("wood", 0.9, 0.45, "wood_n", 0.4, "", Color("#8a5a3c"), 0.25)
	var oak_d := Mk.mat(Color("#5e3c28"), 0.5)
	var back := Mk.mat(Color("#efe6d6"), 0.85)
	const CW := 0.68
	const CH := 0.88
	const CD := 0.21
	const T := 0.018
	var cb := Node3D.new()
	cb.position = o + Vector3(-5.95, 1.0, 1.79)
	cb.rotation_degrees.y = 180.0
	add_child(cb)
	# (cb: local +z toward the room, local y up from the bottom of the cabinet, local x to the right as seen from the room)
	Mk.box(cb, Vector3(CW - 2.0 * T, CH - 2.0 * T, 0.006), Vector3(0, CH / 2.0, 0.004), back)
	for sx in [-1.0, 1.0]:
		Mk.box(cb, Vector3(T, CH, CD), Vector3(sx * (CW - T) / 2.0, CH / 2.0, CD / 2.0), oak)
		Mk.cyl(cb, T / 2.0, CH, Vector3(sx * (CW - T) / 2.0, CH / 2.0, CD), oak, Vector3.ZERO, -1.0, 10)
	for k in 4:
		var y := T / 2.0 + k * (CH - T) / 3.0
		Mk.box(cb, Vector3(CW - 2.0 * T, T, CD - 0.004), Vector3(0, y, CD / 2.0 - 0.002), oak)
		Mk.cyl(cb, T / 2.0, CW - 2.0 * T, Vector3(0, y, CD - 0.004), oak, Vector3(0, 0, 90), -1.0, 10)
	Mk.box(cb, Vector3(T, CH - 2.0 * T, CD - 0.012), Vector3(0, CH / 2.0, CD / 2.0 - 0.006), oak)
	# a hanging rail at the top of the back, two screws on it, a narrow lip on the top
	Mk.box(cb, Vector3(CW - 2.0 * T, 0.05, 0.012), Vector3(0, CH - T - 0.03, 0.013), oak_d)
	for sx in [-0.24, 0.24]:
		Mk.cyl(cb, 0.006, 0.003, Vector3(sx, CH - T - 0.03, 0.0205), Mk.chrome(), Vector3(90, 0, 0), -1.0, 10)
	var firsts := ["bear", "cat", "rabbit", "chick", "frog", "penguin"]
	var cell_w := (CW - 3.0 * T) / 2.0
	var cell_h := (CH - 4.0 * T) / 3.0
	for i in 6:
		var col := i % 2
		var row := 2 - int(i / 2.0)
		var cx := (-1.0 if col == 0 else 1.0) * (cell_w + T) / 2.0
		var floor_y := T + row * (cell_h + T)
		var tp := Plush.by_id(firsts[i])
		var v := Plush.visual(tp)
		v.rotation_degrees.y = [-8.0, 10.0][col]
		cb.add_child(v)
		_fit_on_shelf(v, Vector3(cx, floor_y, CD * 0.5), Vector3(cell_w - 0.05, cell_h - 0.04, CD - 0.05))
		# a little card on the front edge under each one
		Mk.box(cb, Vector3(0.11, 0.026, 0.002), Vector3(cx, floor_y - T / 2.0 - 0.001, CD + 0.0095), Mk.mat(Color("#fbfaf6"), 0.95))
		var nl := Mk.label(cb, str(tp.name), Vector3(cx, floor_y - T / 2.0 - 0.001, CD + 0.011), 30, Color("#2b2723"), Mk.font_hand, 0.0005)
		nl.shaded = true
	Mk.box(cb, Vector3(0.34, 0.07, 0.004), Vector3(0, CH + 0.06, 0.006), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, -1.5))
	var pl := Mk.label(cb, "처음 만든 인형들", Vector3(0, CH + 0.06, 0.0085), 90, Color("#2b2723"), Mk.font_hand, 0.0006)
	pl.rotation_degrees.z = -1.5
	pl.shaded = true
	for sx in [-0.15, 0.15]:
		Mk.box(cb, Vector3(0.05, 0.016, 0.001), Vector3(sx, CH + 0.092, 0.0085), Mk.glass(Color(0.95, 0.92, 0.8, 0.75)), Vector3(0, 0, sx * 120.0))


## Closet door on the far wall: painted deep green, a brass-framed full-length mirror, a brass lever (1.23).
## Built facing local -x from the wall face, then turned to face the room.
func _dev_closet(o: Vector3) -> void:
	var cl := Node3D.new()
	cl.position = o + Vector3(-6.6, 0, 0.95)
	cl.rotation_degrees.y = 180.0
	add_child(cl)
	Mk.box(cl, Vector3(0.035, 2.0, 0.8), Vector3(-0.015, 1.0, 0), Mk.mat(Color("#2f4b40"), 0.5))
	var casing := Mk.mat(Color("#ddd5c6"), 0.6)
	for fz in [-0.41, 0.41]:
		Mk.box(cl, Vector3(0.02, 2.05, 0.03), Vector3(-0.025, 1.025, fz), casing)
	Mk.box(cl, Vector3(0.02, 0.04, 0.86), Vector3(-0.025, 2.03, 0), casing)
	var brass := Mk.mat(Color("#c8a964"), 0.28, 0.85)
	var mould := Mk.mat(Color("#28433a"), 0.5)
	for yy in [0.16, 1.9]:
		Mk.box(cl, Vector3(0.006, 0.014, 0.66), Vector3(-0.035, yy, 0), mould)
	for zz in [-0.33, 0.33]:
		Mk.box(cl, Vector3(0.006, 1.74, 0.014), Vector3(-0.035, 1.03, zz), mould)
	var hinge := Mk.mat(Color("#b9a477"), 0.3, 0.85)
	for hy in [0.25, 1.0, 1.75]:
		Mk.box(cl, Vector3(0.004, 0.08, 0.022), Vector3(-0.034, hy, -0.388), hinge)
		Mk.cyl(cl, 0.004, 0.09, Vector3(-0.036, hy, -0.399), hinge)
	# 전신 거울: 뒤판, 거울, 황동 테
	var mc := Vector3(-0.04, 1.05, -0.05)
	Mk.box(cl, Vector3(0.006, 1.5, 0.5), mc + Vector3(0.002, 0, 0), Mk.mat(Color("#c3ced6"), 0.12, 0.45))
	Mirror.make(cl, Vector2(0.47, 1.47), mc + Vector3(-0.003, 0, 0), -90.0).reach = 5.0
	for s in [-1.0, 1.0]:
		Mk.box(cl, Vector3(0.016, 1.52, 0.016), mc + Vector3(-0.004, 0, s * 0.25), brass)
		Mk.box(cl, Vector3(0.016, 0.016, 0.516), mc + Vector3(-0.004, s * 0.752, 0), brass)
	# 레버 손잡이와 열쇠 구멍
	Mk.box(cl, Vector3(0.008, 0.14, 0.035), Vector3(-0.036, 1.0, 0.33), brass)
	Mk.cyl(cl, 0.009, 0.04, Vector3(-0.055, 1.03, 0.33), brass, Vector3(0, 0, 90), -1.0, 10)
	Mk.box(cl, Vector3(0.014, 0.014, 0.11), Vector3(-0.075, 1.03, 0.285), brass)
	Mk.cyl(cl, 0.006, 0.01, Vector3(-0.04, 0.96, 0.33), Mk.mat(Color("#2a2420"), 0.5), Vector3(0, 0, 90), -1.0, 10)
	_block(Vector3(0.12, 2.0, 0.92), o + Vector3(-6.54, 1.0, 0.95))


## White sliding window above the head of the bed; the sky outside follows Seoul's time and weather.
func _dev_window(o: Vector3) -> void:
	var wx := -5.6
	var sky := Mk.box(self, Vector3(1.3, 0.9, 0.01), o + Vector3(wx, 1.45, -1.795), Mk.glow(_sky_col(), 0.35))
	skies.append(sky)
	var wf := Mk.mat(Color("#f6f6f3"), 0.4)
	Mk.box(self, Vector3(1.4, 0.06, 0.07), o + Vector3(wx, 1.93, -1.765), wf)
	Mk.box(self, Vector3(1.46, 0.05, 0.13), o + Vector3(wx, 0.975, -1.735), wf)
	for ex in [-0.67, 0.67]:
		Mk.box(self, Vector3(0.06, 0.96, 0.07), o + Vector3(wx + ex, 1.45, -1.765), wf)
	for ex in [-0.735, 0.735]:
		Mk.box(self, Vector3(0.07, 1.1, 0.012), o + Vector3(wx + ex, 1.45, -1.794), wf)
	Mk.box(self, Vector3(1.54, 0.07, 0.012), o + Vector3(wx, 2.0, -1.794), wf)
	# window glass reflects only a little (about 4 %), so lamps show as soft faint shapes in it
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.75, 0.82, 0.9, 0.12)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.16
	pane.metallic_specular = 0.18
	for k in 2:
		var cx := wx - 0.32 + k * 0.64
		var cz := -1.778 + k * 0.022
		Mk.box(self, Vector3(0.66, 0.035, 0.025), o + Vector3(cx, 1.88, cz), wf)
		Mk.box(self, Vector3(0.66, 0.035, 0.025), o + Vector3(cx, 1.02, cz), wf)
		for ex in [-0.31, 0.31]:
			Mk.box(self, Vector3(0.035, 0.86, 0.025), o + Vector3(cx + ex, 1.45, cz), wf)
		Mk.box(self, Vector3(0.6, 0.83, 0.004), o + Vector3(cx, 1.45, cz), pane).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Mk.box(self, Vector3(0.018, 0.09, 0.02), o + Vector3(wx - 0.03, 1.45, -1.745), Mk.mat(Color("#d9d9d6"), 0.4))
	DevRoom.window(self, o)


## 1.23: the bed under the window (DevRoom.bed) and the little "YOOL 제작" cushion on it.
func _dev_bed(o: Vector3) -> void:
	DevRoom.bed(self, o)
	# 1.23: YOOL 인형: 아이보리 부클레 천에 초록 벨벳 테두리, 수놓은 YOOL 글씨, 네 귀의 술,
	# 옆 솔기에 꿰맨 금빛 테의 천 상표
	var cushion := Node3D.new()
	cushion.position = o + Vector3(-5.62, 0.69, -1.2)
	cushion.rotation_degrees = Vector3(-14, 75, 0)
	add_child(cushion)
	const CW := 0.34
	const CH := 0.24
	const CT := 0.11
	Mk.part(cushion, Mk.pillow_mesh(CW, CH, CT), Vector3.ZERO, Mk.fabric(Color("#f3eee3")))
	var seam: Array = []
	for k in 12:
		seam.append(Mk.pillow_pt(CW, CH, CT, -1.0 + k / 6.0, -1.0))
	for k in 8:
		seam.append(Mk.pillow_pt(CW, CH, CT, 1.0, -1.0 + k / 4.0))
	for k in 12:
		seam.append(Mk.pillow_pt(CW, CH, CT, 1.0 - k / 6.0, 1.0))
	for k in 8:
		seam.append(Mk.pillow_pt(CW, CH, CT, -1.0, 1.0 - k / 4.0))
	Mk.tube(cushion, seam, 0.007, Mk.fabric(Color("#2f4b40")), true)
	var gold := Mk.mat(Color("#b8975a"), 0.45, 0.5)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var cp := Mk.pillow_pt(CW, CH, CT, sx, sy)
			var tas := Node3D.new()
			tas.position = cp + Vector3(sx * 0.008, sy * 0.008, 0)
			tas.rotation_degrees.z = rad_to_deg(atan2(sy, sx)) - 90.0
			cushion.add_child(tas)
			Mk.sph(tas, 0.007, Vector3.ZERO, gold, Vector3.ONE, 8)
			Mk.cone(tas, 0.009, 0.03, Vector3(0, 0.017, 0), gold)
	var serif := load("res://assets/fonts/tag/SongMyung.ttf") as Font
	var yl := Mk.label(cushion, "YOOL", Vector3(0, 0.016, CT / 2.0 + 0.004), 120, Color("#8e2b33"), serif if serif != null else Mk.font_b, 0.0005)
	yl.shaded = true
	var yl2 := Mk.label(cushion, "제작", Vector3(0, -0.042, Mk.pillow_pt(CW, CH, CT, 0.0, -0.39).z + 0.004), 56, Color("#2f4b40"), serif if serif != null else Mk.font_b, 0.0005)
	yl2.shaded = true
	var tag := Node3D.new()
	tag.position = Vector3(CW / 2.0 + 0.012, -0.05, 0)
	cushion.add_child(tag)
	Mk.box(tag, Vector3(0.03, 0.04, 0.003), Vector3.ZERO, Mk.mat(Color("#f7f1e3"), 0.35))
	for s in [-1.0, 1.0]:
		Mk.box(tag, Vector3(0.03, 0.003, 0.0035), Vector3(0, s * 0.0185, 0), gold)
	var tl := Mk.label(tag, "YOOL", Vector3(0, 0, 0.002), 24, Color("#8e2b33"), Mk.font_b, 0.0005)
	tl.rotation_degrees.z = 90.0
	tl.shaded = true


## By the door (1.23): a walnut console on brass legs with a brass lamp, books and a little tray, a woven
## basket underneath, and the round yellow bear framed in walnut above.
func _dev_corner(o: Vector3) -> void:
	var walnut := _surf("wood", 0.9, 0.45, "wood_n", 0.4, "", Color("#8a5a3c"), 0.25)
	var brass := Mk.mat(Color("#c8a964"), 0.28, 0.85)
	var tc := o + Vector3(-3.65, 0, -1.56)
	Mk.soft(self, Vector3(0.6, 0.035, 0.38), tc + Vector3(0, 0.66, 0), walnut, 0.008)
	Mk.soft(self, Vector3(0.54, 0.022, 0.32), tc + Vector3(0, 0.2, 0), walnut, 0.006)
	for lx in [-0.27, 0.27]:
		for lz in [-0.16, 0.16]:
			Mk.cyl(self, 0.011, 0.645, tc + Vector3(lx, 0.3225, lz), brass, Vector3.ZERO, 0.009, 12)
			_blob(tc + Vector3(lx, 0, lz), 0.016, 0.016, 0.04, 0.55)
	_block(Vector3(0.64, 1.0, 0.42), tc + Vector3(0, 0.5, 0))
	var top := 0.6775
	# brass lamp with a linen drum shade (follows the room switch)
	var lp := tc + Vector3(0.15, top, -0.05)
	Mk.cyl(self, 0.06, 0.016, lp + Vector3(0, 0.008, 0), brass, Vector3.ZERO, -1.0, 28)
	Mk.cyl(self, 0.007, 0.3, lp + Vector3(0, 0.16, 0), brass, Vector3.ZERO, -1.0, 10)
	Mk.cyl(self, 0.085, 0.15, lp + Vector3(0, 0.36, 0), Mk.fabric(Color("#efe6d2")), Vector3.ZERO, 0.11, 32)
	Mk.box(self, Vector3(0.1, 0.004, 0.1), lp + Vector3(0, 0.29, 0), lamp_glow("dev", Color("#ffe2b0"), 1.6))
	var ll := _light(lp + Vector3(0, 0.33, 0.08), 1.6, 0.4, Color(1.0, 0.84, 0.62))
	ll.light_specular = 0.15
	lamp_add("dev", ll)
	# books lying in a stack, a ceramic tray with a brass key
	var by := top
	for b in [[Color("#2f4b40"), 0.034, 0.0], [Color("#e3d9c6"), 0.03, 7.0], [Color("#7a2f35"), 0.026, -5.0]]:
		var bk := Node3D.new()
		bk.position = tc + Vector3(-0.16, by + float(b[1]) / 2.0, -0.04)
		bk.rotation_degrees.y = float(b[2])
		add_child(bk)
		Mk.box(bk, Vector3(0.22, float(b[1]), 0.16), Vector3.ZERO, Mk.mat(b[0], 0.65))
		Mk.box(bk, Vector3(0.21, float(b[1]) - 0.006, 0.004), Vector3(0, 0, 0.079), Mk.mat(Color("#f4efe2"), 0.9))
		by += float(b[1])
	var tray := Node3D.new()
	tray.position = tc + Vector3(0.0, top, 0.11)
	add_child(tray)
	Upstairs._lathe(tray, [[0.003, 0.0], [0.05, 0.002], [0.056, 0.012], [0.052, 0.014], [0.046, 0.006], [0.003, 0.006]], Mk.mat(Color("#ece7dd"), 0.25), 28)
	Mk.box(tray, Vector3(0.05, 0.003, 0.012), Vector3(0.0, 0.009, 0.0), brass, Vector3(0, 25, 0))
	Mk.cyl(tray, 0.011, 0.003, Vector3(-0.026, 0.009, 0.012), brass, Vector3.ZERO, -1.0, 14)
	# woven basket on the lower shelf
	var bs := Node3D.new()
	bs.position = tc + Vector3(0.02, 0.211, 0)
	add_child(bs)
	Upstairs._lathe(bs, [[0.004, 0.0], [0.15, 0.002], [0.17, 0.05], [0.175, 0.15], [0.168, 0.15], [0.16, 0.06], [0.004, 0.01]], Mk.mat(Color("#b89b72"), 0.9), 32)
	for k in 5:
		var ring: Array = []
		var rr := lerpf(0.152, 0.174, k / 4.0)
		for j in 33:
			var a := TAU * j / 32.0
			ring.append(Vector3(cos(a) * rr, 0.02 + k * 0.03, sin(a) * rr))
		Mk.tube(bs, ring, 0.004, Mk.mat(Color("#a88a62"), 0.9), true)
	# the round yellow bear, now framed: walnut frame, ivory mat
	var pz := -1.7775
	var pc := o + Vector3(-3.45, 0, pz)
	for s in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.4, 0.028, 0.026), o + Vector3(-3.45, 1.52 + s * 0.256, -1.787), walnut)
		Mk.box(self, Vector3(0.028, 0.54, 0.026), o + Vector3(-3.45 + s * 0.186, 1.52, -1.787), walnut)
	Mk.box(self, Vector3(0.344, 0.484, 0.003), o + Vector3(-3.45, 1.52, -1.781), Mk.mat(Color("#f6f1e6"), 0.9))
	Mk.box(self, Vector3(0.25, 0.36, 0.002), pc + Vector3(0, 1.52, -0.0005), _surf("", 2.0, 0.95, "paper_n", 0.5, "", Color("#fbf6e6")))
	var ye := Mk.mat(Color("#f2c14e"), 0.8)
	Mk.cyl(self, 0.075, 0.002, pc + Vector3(0, 1.58, 0.002), ye, Vector3(90, 0, 0), -1.0, 24)
	for ex in [-1.0, 1.0]:
		Mk.cyl(self, 0.028, 0.002, pc + Vector3(ex * 0.06, 1.65, 0.0015), ye, Vector3(90, 0, 0), -1.0, 16)
		Mk.cyl(self, 0.006, 0.002, pc + Vector3(ex * 0.026, 1.6, 0.003), Mk.mat(Color("#2b2320"), 0.6), Vector3(90, 0, 0), -1.0, 10)
	Mk.cyl(self, 0.032, 0.002, pc + Vector3(0, 1.56, 0.003), Mk.mat(Color("#f8dc8e"), 0.8), Vector3(90, 0, 0), -1.0, 16)
	Mk.cyl(self, 0.009, 0.002, pc + Vector3(0, 1.57, 0.0038), Mk.mat(Color("#2b2320"), 0.6), Vector3(90, 0, 0), -1.0, 10)
	Mk.box(self, Vector3(0.15, 0.1, 0.002), pc + Vector3(0, 1.44, 0.002), Mk.mat(Color("#c8323d"), 0.8))


## Key caps as one multimesh (one draw call): rows of key widths (in units of u) laid along local x,
## row r at z0 + r * dz; each cap depth deep and h high with its centre at height y.
func _keys(parent: Node3D, rows: Array, u: float, depth: float, h: float, y: float, z0: float, dz: float, m: Material) -> void:
	var xfs: Array = []
	for r in rows.size():
		var row: Array = rows[r]
		var total := 0.0
		for wv in row:
			total += float(wv)
		var x := -total * u / 2.0
		for wv in row:
			var w := float(wv) * u
			xfs.append(Transform3D(Basis.from_scale(Vector3((w - u * 0.12) / (u * 0.88), 1, 1)), Vector3(x + w / 2.0, y, z0 + r * dz)))
			x += w
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Mk.bevel_box(Vector3(u * 0.88, h, depth), minf(h, depth) * 0.3)
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	parent.add_child(mmi)


## A cable or wire through pts (in par's space), smoothed, r thick: a single tube mesh.
func _cable(par: Node3D, pts: Array, r: float, m: Material) -> void:
	var sm: Array = []
	var n := pts.size()
	for i in n - 1:
		var q0: Vector3 = pts[maxi(i - 1, 0)]
		var q1: Vector3 = pts[i]
		var q2: Vector3 = pts[i + 1]
		var q3: Vector3 = pts[mini(i + 2, n - 1)]
		for k in 4:
			var t := k / 4.0
			sm.append(0.5 * (2.0 * q1 + (q2 - q0) * t + (2.0 * q0 - 5.0 * q1 + 4.0 * q2 - q3) * t * t + (3.0 * q1 - q0 - 3.0 * q2 + q3) * t * t * t))
	sm.append(pts[n - 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := Vector3.ZERO
	var tan := Vector3.FORWARD
	for i in sm.size():
		var a: Vector3 = sm[maxi(i - 1, 0)]
		var b: Vector3 = sm[mini(i + 1, sm.size() - 1)]
		if (b - a).length() > 0.00001:
			tan = (b - a).normalized()
		if side == Vector3.ZERO:
			side = tan.cross(Vector3.UP if absf(tan.y) < 0.9 else Vector3.RIGHT).normalized()
		side = (side - tan * side.dot(tan)).normalized()
		var up := tan.cross(side)
		for k in 6:
			var an := TAU * k / 6.0
			st.add_vertex((sm[i] as Vector3) + (side * cos(an) + up * sin(an)) * r)
	for i in sm.size() - 1:
		for k in 6:
			var a := i * 6 + k
			var b := i * 6 + (k + 1) % 6
			st.add_index(a)
			st.add_index(b)
			st.add_index(b + 6)
			st.add_index(a)
			st.add_index(b + 6)
			st.add_index(a + 6)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	if r < 0.003:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(mi)


## Cable plastic (drawn from both sides, so the tube's winding never matters).
static func _cable_mat(c: Color) -> StandardMaterial3D:
	var key := "cable|" + c.to_html()
	if _tex_cache.has(key):
		return _tex_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tex_cache[key] = m
	return m


## Glass over a screen: almost clear, but lamps and the window show in it as soft reflections.
static func _screen_glass() -> StandardMaterial3D:
	if _tex_cache.has("screen_glass"):
		return _tex_cache.screen_glass
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.06, 0.08, 0.12)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic_specular = 0.6
	_tex_cache.screen_glass = m
	return m


## Cloth hanging from top (middle of its upper edge) in par's space, front toward local -x: a closed
## tube w wide, d thick and h long whose shoulders follow a hanger (slope) and whose vertical folds
## (amp) deepen toward an uneven hem. Returns points down the middle of the front.
func _drape(par: Node3D, top: Vector3, w: float, h: float, d: float, amp: float, slope: float, m: Material, seed_n: int, shoulders: bool, tilt := 0.0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var p0 := rng.randf() * TAU
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	var nr := 18
	var nl := 12
	var tb := Basis(Vector3.RIGHT, deg_to_rad(tilt))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fronts: Array = []
	for li in nl + 1:
		var v := float(li) / nl
		var ww := w * ((0.86 + 0.14 * minf(v * 4.0, 1.0)) * (1.0 + 0.04 * v) if shoulders else (0.82 + 0.18 * v))
		var dd := d * (0.3 + 0.7 * minf(v * 3.0, 1.0))
		for k in nr:
			var th := TAU * k / nr
			var cz := cos(th)
			var zn := signf(cz) * pow(absf(cz), 0.55)
			var z := zn * ww * 0.5
			var fold := amp * pow(v, 1.1) * (sin(z / ww * 3.0 * TAU + p0) * 0.7 + sin(z / ww * 5.0 * TAU + p1) * 0.3)
			var x := sin(th) * dd * 0.5 + fold * (0.6 + 0.4 * absf(sin(th)))
			var y := -v * h + 0.008 * sin(z * 40.0 + p2) * v * v
			if shoulders:
				y -= slope * pow(absf(zn), 1.6) * (1.0 - v)
			st.set_uv(Vector2(float(k) / nr * w * 6.0, v * h * 6.0))
			st.add_vertex(top + tb * Vector3(x, y, z))
		if li > 0 and li % 2 == 0 and li < nl:
			var f0 := amp * pow(v, 1.1) * (sin(p0) * 0.7 + sin(p1) * 0.3)
			fronts.append(top + tb * Vector3(-dd * 0.5 + f0, -v * h, 0.0))
	for li in nl:
		for k in nr:
			var a := li * nr + k
			var b := li * nr + (k + 1) % nr
			st.add_index(a)
			st.add_index(b)
			st.add_index(b + nr)
			st.add_index(a)
			st.add_index(b + nr)
			st.add_index(a + nr)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	par.add_child(mi)
	return fronts


## A husky plush (made from scratch; not one of the machine plushes).
func _husky(p: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = yaw
	add_child(n)
	var grey := Mk.fabric(Color("#8d939c"))
	var white := Mk.fabric(Color("#f3f2ee"))
	var dark := Mk.mat(Color("#1b1c1f"), 0.4)
	Mk.sph(n, 0.12, Vector3(0, 0.1, -0.03), grey, Vector3(1.0, 0.85, 1.15), 16)
	Mk.sph(n, 0.085, Vector3(0, 0.1, 0.07), white, Vector3(0.8, 0.8, 0.55), 14)
	Mk.sph(n, 0.1, Vector3(0, 0.25, 0.06), grey, Vector3(1.0, 0.92, 0.95), 16)
	Mk.sph(n, 0.072, Vector3(0, 0.225, 0.11), white, Vector3(1.0, 0.75, 0.62), 14)
	Mk.sph(n, 0.036, Vector3(0, 0.2, 0.155), white, Vector3(1.0, 0.8, 1.1), 12)
	Mk.sph(n, 0.012, Vector3(0, 0.212, 0.195), dark, Vector3.ONE, 8)
	for sx in [-1.0, 1.0]:
		Mk.sph(n, 0.011, Vector3(sx * 0.037, 0.262, 0.147), dark, Vector3.ONE, 8)
		Mk.cone(n, 0.036, 0.075, Vector3(sx * 0.058, 0.35, 0.04), grey, Vector3(0, 0, -sx * 14.0))
		Mk.sph(n, 0.036, Vector3(sx * 0.07, 0.03, 0.07), white, Vector3(0.8, 0.6, 1.2), 10)
	Mk.sph(n, 0.04, Vector3(0, 0.13, -0.17), grey, Vector3(0.8, 0.8, 1.4), 10)


## A hedgehog plush.
func _hedgehog(p: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = yaw
	add_child(n)
	var spine := Mk.fabric(Color("#7a5a3e"))
	var face := Mk.fabric(Color("#efdcc0"))
	var dark := Mk.mat(Color("#1b1c1f"), 0.4)
	var c := Vector3(0, 0.1, -0.02)
	var rad := Vector3(0.13, 0.104, 0.143)
	Mk.sph(n, 0.13, c, spine, Vector3(1.0, 0.8, 1.1), 18)
	Mk.sph(n, 0.08, Vector3(0, 0.09, 0.09), face, Vector3(0.95, 0.85, 0.8), 14)
	Mk.sph(n, 0.026, Vector3(0, 0.085, 0.16), face, Vector3.ONE, 10)
	Mk.sph(n, 0.012, Vector3(0, 0.09, 0.185), dark, Vector3.ONE, 8)
	for sx in [-1.0, 1.0]:
		Mk.sph(n, 0.01, Vector3(sx * 0.032, 0.12, 0.143), dark, Vector3.ONE, 8)
		Mk.sph(n, 0.022, Vector3(sx * 0.062, 0.16, 0.06), face, Vector3(1, 1, 0.6), 8)
	var tip := Mk.fabric(Color("#5e4430"))
	for row in 2:
		for k in 6:
			var ang := (k - 2.5) * 0.42
			var elev := 0.55 + row * 0.5
			var dir := Vector3(sin(ang) * cos(elev), sin(elev), -cos(ang) * cos(elev)).normalized()
			var sp := Mk.cone(n, 0.022, 0.06, c + dir * rad * 0.92, tip)
			Mk.aim_y(sp, dir)


static var _tex_cache: Dictionary = {}
const TEX := "res://assets/tex/"
static var _ao_m: StandardMaterial3D


## A room surface from assets/tex, mapped by position (no stretching on any box):
## albedo (or "" for tint only), size s (repeats per metre), roughness, normal map, roughness map.
static func _surf(albedo: String, s: float, rough := 0.9, normal := "", nscale := 1.0, rtex := "", tint := Color.WHITE, coat := 0.0) -> StandardMaterial3D:
	var key := "surf|%s|%s|%s|%.3f|%.2f|%.2f|%s|%.2f" % [albedo, normal, rtex, s, rough, nscale, tint.to_html(), coat]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	if albedo != "":
		m.albedo_texture = load(TEX + albedo + ".png")
	m.roughness = rough
	if rtex != "":
		m.roughness_texture = load(TEX + rtex + ".png")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	if normal != "":
		m.normal_enabled = true
		m.normal_texture = load(TEX + normal + ".png")
		m.normal_scale = nscale
	if coat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = coat
		m.clearcoat_roughness = 0.3
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(s, s, s)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_tex_cache[key] = m
	return m


## Soft darkening along a seam (stands in for ambient occlusion on every renderer):
## from the line p0–p1 it fades out along out over width.
func _ao(p0: Vector3, p1: Vector3, out: Vector3, width: float, dark := 0.8) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[0.0, dark], [0.3, lerpf(dark, 1.0, 0.6)], [1.0, 1.0]]
	for r in 2:
		_ao_row(st, p0, p1, out, width, rows[r], rows[r + 1])
	_ao_add(st)


func _ao_row(st: SurfaceTool, p0: Vector3, p1: Vector3, out: Vector3, width: float, ra: Array, rb: Array) -> void:
	var a0: Vector3 = p0 + out * width * float(ra[0])
	var a1: Vector3 = p1 + out * width * float(ra[0])
	var b0: Vector3 = p0 + out * width * float(rb[0])
	var b1: Vector3 = p1 + out * width * float(rb[0])
	var ca := Color(ra[1], ra[1], ra[1])
	var cb := Color(rb[1], rb[1], rb[1])
	for v in [[a0, ca], [a1, ca], [b1, cb], [a0, ca], [b1, cb], [b0, cb]]:
		st.set_color(v[1])
		st.add_vertex(v[0])


func _ao_add(st: SurfaceTool) -> void:
	if _ao_m == null:
		_ao_m = StandardMaterial3D.new()
		_ao_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ao_m.vertex_color_use_as_albedo = true
		_ao_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ao_m.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		_ao_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _ao_m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Soft contact shadow under something standing on the floor: dark over the footprint
## (half sizes hx, hz around c), fading out over m.
func _blob(c: Vector3, hx: float, hz: float, m: float, dark := 0.62, yaw := 0.0) -> void:
	var xs := [-hx - m, -hx, hx, hx + m]
	var zs := [-hz - m, -hz, hz, hz + m]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for i in 3:
		for j in 3:
			var q := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]
			for k in q:
				var inner: bool = k[0] in [1, 2] and k[1] in [1, 2]
				var v := dark if inner else 1.0
				st.set_color(Color(v, v, v))
				st.add_vertex(c + b * Vector3(xs[k[0]], 0.0, zs[k[1]]) + Vector3(0, 0.003, 0))
	_ao_add(st)


## Faint ring a wet cup left on a table (radius r), flat on the surface at c.
func _ring(c: Vector3, r: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rs := [[r - 0.005, 1.0], [r, 0.84], [r + 0.0025, 1.0]]
	for i in 28:
		var a0 := TAU * i / 28.0
		var a1 := TAU * (i + 1) / 28.0
		for k in 2:
			for q in [[k, a0], [k, a1], [k + 1, a1], [k, a0], [k + 1, a1], [k + 1, a0]]:
				var rr: Array = rs[q[0]]
				var v: float = rr[1]
				st.set_color(Color(v, v, v))
				st.add_vertex(c + Vector3(cos(q[1]) * float(rr[0]), 0.0, sin(q[1]) * float(rr[0])))
	_ao_add(st)


## White drawer furniture, pivot at the floor centre, front toward local +z: carcass with a separate
## top, a plinth or casters, drawer fronts with real gaps and metal bar pulls; drawer open_i can stand
## open_d out so its sides and runners show.
func _drawers(p: Vector3, yaw: float, size: Vector3, cuts: Array, open_i: int, open_d: float, casters: bool, m: Material) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = yaw
	add_child(n)
	var w := size.x
	var d := size.z
	var base := 0.045 if casters else 0.03
	var dark := Mk.mat(Color("#2b2b2c"), 0.85)
	var steel := Mk.mat(Color("#c4c4c2"), 0.35, 0.85)
	var body_h := size.y - base - 0.016
	Mk.box(n, Vector3(w, body_h, d - 0.018), Vector3(0, base + body_h / 2.0, -0.009), m)
	Mk.box(n, Vector3(w + 0.006, 0.018, d + 0.004), Vector3(0, size.y - 0.009, 0), m)
	if casters:
		for cx in [-1.0, 1.0]:
			for cz in [-1.0, 1.0]:
				var cp := Vector3(cx * (w / 2.0 - 0.045), 0, cz * (d / 2.0 - 0.06))
				Mk.cyl(n, 0.012, 0.012, cp + Vector3(0, 0.039, 0), steel, Vector3.ZERO, -1.0, 10)
				Mk.cyl(n, 0.02, 0.016, cp + Vector3(0, 0.02, 0.008), Mk.mat(Color("#1d1e20"), 0.55), Vector3(0, 0, 90), -1.0, 14)
	else:
		Mk.box(n, Vector3(w - 0.03, base, d - 0.05), Vector3(0, base / 2.0, -0.02), dark)
	var fz := d / 2.0 - 0.018
	Mk.box(n, Vector3(w - 0.012, float(cuts[-1]) - float(cuts[0]), 0.002), Vector3(0, (float(cuts[0]) + float(cuts[-1])) / 2.0, fz + 0.001), dark)
	for i in cuts.size() - 1:
		var y0: float = float(cuts[i]) + 0.002
		var y1: float = float(cuts[i + 1]) - 0.002
		var out := open_d if i == open_i else 0.0
		var f := Node3D.new()
		f.position = Vector3(0, (y0 + y1) / 2.0, fz + 0.009 + out)
		n.add_child(f)
		Mk.box(f, Vector3(w - 0.006, y1 - y0, 0.018), Vector3.ZERO, m)
		var py := (y1 - y0) * 0.22
		Mk.cyl(f, 0.0055, 0.11, Vector3(0, py, 0.034), steel, Vector3(0, 0, 90), -1.0, 12)
		for px in [-0.045, 0.045]:
			Mk.cyl(f, 0.004, 0.026, Vector3(px, py, 0.021), steel, Vector3(90, 0, 0), -1.0, 8)
		if out > 0.0:
			for sx in [-1.0, 1.0]:
				Mk.box(n, Vector3(0.012, y1 - y0 - 0.05, out + 0.01), Vector3(sx * (w / 2.0 - 0.03), (y0 + y1) / 2.0 - 0.01, fz + out / 2.0), Mk.mat(Color("#e9e7e2"), 0.6))
				Mk.box(n, Vector3(0.008, 0.014, out + 0.012), Vector3(sx * (w / 2.0 - 0.02), y0 + 0.03, fz + out / 2.0), steel)


## Painted skirting board with a rounded bead on top, on the wall line a–b; n points into the room.
func _skirting(a: Vector3, b: Vector3, n: Vector3) -> void:
	var m := Mk.mat(Color("#e6dfd2"), 0.5)
	var along := (b - a).abs()
	var len := along.length()
	var mid := (a + b) * 0.5
	var sz := Vector3(len, 0, 0) if along.x > 0.1 else Vector3(0, 0, len)
	Mk.box(self, sz + Vector3(0, 0.082, 0) + n.abs() * 0.014, mid + Vector3(0, 0.041, 0) + n * 0.007, m)
	Mk.cyl(self, 0.0075, len, mid + Vector3(0, 0.083, 0) + n * 0.0075, m, Vector3(0, 0, 90) if along.x > 0.1 else Vector3(90, 0, 0), -1.0, 10)
	Mk.box(self, sz + Vector3(0, 0.006, 0) + n.abs() * 0.016, mid + Vector3(0, 0.003, 0) + n * 0.008, Mk.mat(Color("#d2cabb"), 0.6))


## Seams of the dev room: floor and ceiling edges and the four upright corners.
func _room_ao(o: Vector3) -> void:
	var x0 := -6.6
	var x1 := -3.11
	var z0 := -1.8
	var z1 := 1.8
	# floor along the skirting, wall just above it
	_ao(o + Vector3(x0 + 0.016, 0.003, z0), o + Vector3(x0 + 0.016, 0.003, z1), Vector3.RIGHT, 0.22, 0.7)
	_ao(o + Vector3(x0, 0.003, z0 + 0.016), o + Vector3(x1, 0.003, z0 + 0.016), Vector3.BACK, 0.22, 0.7)
	_ao(o + Vector3(x0, 0.003, z1 - 0.016), o + Vector3(x1, 0.003, z1 - 0.016), Vector3.FORWARD, 0.22, 0.7)
	for zz in [[z0, -0.4], [0.4, z1]]:
		_ao(o + Vector3(x1 - 0.016, 0.003, zz[0]), o + Vector3(x1 - 0.016, 0.003, zz[1]), Vector3.LEFT, 0.22, 0.7)
	_ao(o + Vector3(x0 + 0.003, 0.09, z0), o + Vector3(x0 + 0.003, 0.09, z1), Vector3.UP, 0.25, 0.86)
	_ao(o + Vector3(x0, 0.09, z0 + 0.003), o + Vector3(x1, 0.09, z0 + 0.003), Vector3.UP, 0.25, 0.86)
	_ao(o + Vector3(x0, 0.09, z1 - 0.003), o + Vector3(x1, 0.09, z1 - 0.003), Vector3.UP, 0.25, 0.86)
	# under the ceiling moulding and on the ceiling next to it
	for w in [[Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3.RIGHT], [Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3.LEFT],
			[Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3.BACK], [Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3.FORWARD]]:
		var a: Vector3 = o + (w[0] as Vector3)
		var b: Vector3 = o + (w[1] as Vector3)
		var n: Vector3 = w[2]
		_ao(a + Vector3(0, 2.465, 0) + n * 0.003, b + Vector3(0, 2.465, 0) + n * 0.003, Vector3.DOWN, 0.3, 0.88)
		_ao(a + Vector3(0, 2.497, 0) + n * 0.04, b + Vector3(0, 2.497, 0) + n * 0.04, n, 0.3, 0.86)
	# upright corners
	for c in [[x0, z0, 1.0, 1.0], [x1, z0, -1.0, 1.0], [x0, z1, 1.0, -1.0], [x1, z1, -1.0, -1.0]]:
		var cx: float = c[0]
		var cz: float = c[1]
		var sx: float = c[2]
		var sz: float = c[3]
		_ao(o + Vector3(cx + sx * 0.003, 0.09, cz), o + Vector3(cx + sx * 0.003, 2.465, cz), Vector3(0, 0, sz), 0.2, 0.86)
		_ao(o + Vector3(cx, 0.09, cz + sz * 0.003), o + Vector3(cx, 2.465, cz + sz * 0.003), Vector3(sx, 0, 0), 0.2, 0.86)


## A new (not shared) material with a texture laid on by world direction, s repeats per metre.
static func _tri_mat(t: Texture2D, s: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(s, s, s)
	return m


## Cream wallpaper with thin stripes.
static func _paper_tex() -> ImageTexture:
	if _tex_cache.has("paper"):
		return _tex_cache.paper
	var px := 128
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for y in px:
		for x in px:
			var c := Color("#e2d6bc") if (x % 16) < 3 else Color("#ede4d0")
			if x % 16 == 9:
				c = c.darkened(0.025)
			img.set_pixel(x, y, c.lightened(rng.randf_range(-0.012, 0.012)))
	img.generate_mipmaps()
	_tex_cache.paper = ImageTexture.create_from_image(img)
	return _tex_cache.paper


## Off-white wallpaper with blue and green dots.
static func _dot_paper_tex() -> ImageTexture:
	if _tex_cache.has("dots"):
		return _tex_cache.dots
	var px := 128
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	img.fill(Color("#f1f1ea"))
	var cols := [Color("#7fb2dc"), Color("#8ccaa0")]
	for row in 4:
		for col in 4:
			var cx := col * 32 + (16 if row % 2 == 1 else 0) + 8
			var cy := row * 32 + 8
			var dc: Color = cols[(row + col) % 2]
			for y in range(cy - 6, cy + 7):
				for x in range(cx - 6, cx + 7):
					if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= 30:
						img.set_pixel(posmod(x, px), posmod(y, px), dc)
	img.generate_mipmaps()
	_tex_cache.dots = ImageTexture.create_from_image(img)
	return _tex_cache.dots


# --- state --------------------------------------------------------------------------

func in_dev_room(p: Vector3) -> bool:
	return p.x < OB.x - 3.2 and p.x > OB.x - 7.0


func area_of(p: Vector3) -> String:
	if Restroom.floor_at(p) >= 0:
		return "wc"
	if p.x > 140.0:
		return "aud"  # 1.23.1: 골목 문화회관
	if p.x > 60.0:
		return "f3"
	if p.x > 20.0:
		return "f2"
	if p.x < -20.0:
		return "dev" if in_dev_room(p) else "b1"
	var room := Street.room_at(p)
	if room != "":
		return room  # 1.24: 큰길의 새벽 빵집 · 들꽃 화원 안
	if p.x < -9.8:
		return "street"  # 1.23: 큰길의 인도
	if p.z < -1.17 and p.x > 3.3:
		return "shop"  # 1층 엘리베이터 안
	if p.x > 5.1 and p.x < 8.8 and p.z > -1.45 and p.z < 4.72:
		return "super"
	if p.x > -8.2 and p.x < -4.75 and p.z > 1.3 and p.z < 4.6:
		return "laundry"
	if p.z > 4.5:
		return "street"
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
	if up != null:
		up.refresh()
	apply_style()


# --- 내 방 (behind the corridor's right wall) ------------------------------------------------

## 내 방 (1.24.4 새 단장). 아래는 칠한 판벽과 몰딩, 위는 벽지(꾸미기 색), 쪽매 마루, 가장자리를 내린 우물 천장에
## 숨은 줄 조명과 둥근 샹들리에. 왼쪽 벽에 벨벳 2인 소파와 그 위 큰 액자, 뒷벽에 대리석 상판 장식장 + 유리 선반
## 진열장과 협탁, 오른쪽 구석 창 밑에 천 머리판 침대, 앞벽에 전신 거울과 호두나무 책상.
## 인형 자리 18곳은 차례(진열장 12 · 소파 3 · 침대 3)가 예전과 같아서, 저장된 자리가 그대로 이어진다.
func _my_room() -> void:
	wall_mat = StandardMaterial3D.new()
	wall_mat.roughness = 0.95
	var wp := load("res://assets/tex/wall_paper.png") as Texture2D
	if wp != null:
		wall_mat.albedo_texture = wp
		wall_mat.uv1_triplanar = true
		wall_mat.uv1_world_triplanar = true
		wall_mat.uv1_scale = Vector3(0.625, 0.625, 0.625)
	rug_mat = StandardMaterial3D.new()
	rug_mat.roughness = 1.0
	rug_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.emission_enabled = true
	lamp_mat.emission_energy_multiplier = 1.6
	Mk.box(self, Vector3(3.0, 2.6, 0.1), Vector3(1.55, 1.3, -4.05), wall_mat)
	Mk.box(self, Vector3(0.1, 2.6, 1.18), Vector3(3.05, 1.3, -1.76), wall_mat)
	Mk.box(self, Vector3(0.1, 2.6, 0.72), Vector3(3.05, 1.3, -3.71), wall_mat)
	Mk.box(self, Vector3(0.1, 1.2, 1.0), Vector3(3.05, 0.6, -2.85), wall_mat)
	Mk.box(self, Vector3(0.1, 0.5, 1.0), Vector3(3.05, 2.35, -2.85), wall_mat)
	Mk.box(self, Vector3(2.9, 2.6, 0.01), Vector3(1.55, 1.3, -1.185), wall_mat)
	Mk.box(self, Vector3(0.01, 2.6, 2.13), Vector3(0.105, 1.3, -2.935), wall_mat)
	Mk.box(self, Vector3(0.01, 0.6, 0.665), Vector3(0.105, 2.3, -1.5375), wall_mat)
	var trim := Mk.mat(Color("#f4f1ea"), 0.6)
	var paint := Mk.mat(Color("#ede6d9"), 0.5)
	var ceil := Mk.mat(Color("#f4f0e8"), 0.9)
	var wood := _surf("wood", 0.8, 0.42, "wood_n", 0.5, "", Color("#73503a"), 0.25)
	var stone := _surf("marble", 0.834, 0.18, "", 1.0, "", Color("#f1eee8"), 0.3)
	var bronze := Mk.mat(Color("#9c7a52"), 0.3, 0.85)
	var nickel := Mk.mat(Color("#c9cbcf"), 0.28, 0.85)
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	var dark := Mk.mat(Color("#2a2622"), 0.8)
	var boucle := Mk.fabric(Color("#ddd5c7"))
	var velvet := Mk.fabric(Color("#55685e"))
	var linen := Mk.fabric(Color("#f6f4ee"))
	Mk.box(self, Vector3(2.95, 0.05, 2.85), Vector3(1.55, 2.625, -2.62), ceil)
	Mk.box(self, Vector3(2.95, 0.02, 2.85), Vector3(1.55, -0.01, -2.62), _surf("floor_herring", 0.7071, 0.45, "floor_herring_n", 0.6, "floor_herring_r", Color("#f4e2c8"), 0.3))
	Mk.probe(self, Vector3(1.55, 1.35, -2.62), Vector3(2.95, 2.7, 2.85))
	var rm := Node3D.new()
	rm.name = "MyRoom"
	add_child(rm)
	# 판벽: 네 벽 아래 0.95 m (문 열리는 앞벽 왼쪽 끝은 얇은 걸레받이만)
	_wainscot(rm, Vector3(0, 0, -4.0), 0.0, 0.11, 3.0, paint)
	_wainscot(rm, Vector3(0, 0, -1.19), 180.0, -3.0, -0.78, paint)
	_wainscot(rm, Vector3(0.11, 0, 0), 90.0, 1.94, 4.0, paint)
	_wainscot(rm, Vector3(3.0, 0, 0), -90.0, -4.0, -1.19, paint)
	Mk.box(rm, Vector3(0.67, 0.1, 0.012), Vector3(0.445, 0.05, -1.196), paint)
	# 우물 천장: 벽 둘레를 0.14 m 내린 띠, 띠 안쪽 가장자리 위에 숨은 줄 조명, 벽과 만나는 곳에 몰딩
	for sf in [[Vector3(2.89, 0.08, 0.34), Vector3(1.555, 2.5, -3.83)], [Vector3(2.89, 0.08, 0.34), Vector3(1.555, 2.5, -1.36)],
			[Vector3(0.34, 0.08, 2.13), Vector3(0.28, 2.5, -2.595)], [Vector3(0.34, 0.08, 2.13), Vector3(2.83, 2.5, -2.595)]]:
		Mk.box(rm, sf[0], sf[1], ceil)
	for sf in [[Vector3(2.89, 0.06, 0.012), Vector3(1.555, 2.57, -4.0 + 0.006)], [Vector3(2.89, 0.06, 0.012), Vector3(1.555, 2.57, -1.196)],
			[Vector3(0.012, 0.06, 2.81), Vector3(0.116, 2.57, -2.595)], [Vector3(0.012, 0.06, 2.81), Vector3(2.994, 2.57, -2.595)]]:
		Mk.box(rm, sf[0], sf[1], ceil)
	for lz in [[Vector3(2.15, 0.012, 0.025), Vector3(1.555, 2.546, -3.645)], [Vector3(2.15, 0.012, 0.025), Vector3(1.555, 2.546, -1.545)],
			[Vector3(0.025, 0.012, 2.05), Vector3(0.465, 2.546, -2.595)], [Vector3(0.025, 0.012, 2.05), Vector3(2.645, 2.546, -2.595)]]:
		Mk.box(rm, lz[0], lz[1], lamp_mat)
	for cm in [[Vector3(2.89, 0.03, 0.03), Vector3(1.555, 2.445, -3.985)], [Vector3(2.89, 0.03, 0.03), Vector3(1.555, 2.445, -1.205)],
			[Vector3(0.03, 0.03, 2.81), Vector3(0.125, 2.445, -2.595)], [Vector3(0.03, 0.03, 2.81), Vector3(2.985, 2.445, -2.595)]]:
		Mk.box(rm, cm[0], cm[1], paint)
	# 둥근 샹들리에: 천장 받침에서 가는 줄, 청동 고리 두 개, 고리마다 밑에 빛나는 띠
	var cc := Vector3(1.55, 0, -2.6)
	Mk.cyl(rm, 0.075, 0.025, Vector3(cc.x, 2.5875, cc.z), bronze, Vector3.ZERO, -1.0, 28)
	for ring in [[0.36, 2.2, 0.0], [0.24, 2.1, PI / 3.0]]:
		var rr: float = ring[0]
		var ry: float = ring[1]
		var pts: Array = []
		var low: Array = []
		for k in 48:
			var a := TAU * k / 48.0
			pts.append(Vector3(cc.x + cos(a) * rr, ry, cc.z + sin(a) * rr))
			low.append(Vector3(cc.x + cos(a) * rr, ry - 0.017, cc.z + sin(a) * rr))
		Mk.tube(rm, pts, 0.016, bronze, true)
		Mk.tube(rm, low, 0.009, lamp_mat, true)
		for k in 3:
			var a: float = TAU * k / 3.0 + float(ring[2])
			Mk.tube(rm, [Vector3(cc.x + cos(a) * 0.05, 2.575, cc.z + sin(a) * 0.05), Vector3(cc.x + cos(a) * rr, ry + 0.015, cc.z + sin(a) * rr)], 0.0016, bronze)
	room_light = _light(Vector3(1.55, 2.12, -2.6), 3.6, 0.7)
	stars = Node3D.new()
	add_child(stars)
	var srng := RandomNumberGenerator.new()
	srng.seed = 9
	for i in 26:
		Mk.sph(stars, 0.012, Vector3(srng.randf_range(0.55, 2.55), 2.595, srng.randf_range(-3.55, -1.65)), Mk.glow(Color("#dfe8ff"), 3.0), Vector3(1, 0.4, 1), 6)
	# 창 (침대 위): 창틀과 바깥 골목 밤 풍경은 그대로, 천장 띠 밑에 숨은 커튼 레일과 주름 커튼 두 폭
	var wz := -2.85
	_room_window(wz)
	Mk.box(rm, Vector3(0.03, 0.006, 2.0), Vector3(2.88, 2.457, wz), dark)
	var drape := Mk.fabric(Color("#c9b9a1"))
	for side in [[-3.64, -3.28], [-2.42, -2.06]]:
		var z0: float = side[0]
		var z1: float = side[1]
		for k in 7:
			var z := lerpf(z0, z1, (k + 0.5) / 7.0)
			Mk.cyl(rm, 0.03, 1.38, Vector3(2.86 + (k % 2) * 0.02, 1.765, z), drape, Vector3.ZERO, 0.036, 12)
		Mk.box(rm, Vector3(0.05, 0.07, z1 - z0 + 0.02), Vector3(2.87, 2.42, (z0 + z1) / 2.0), drape)
	# 침대 · 협탁 · 장식장 · 소파 · 책상
	_room_bed(rm, 2.435, wood, boucle, linen, velvet)
	_block(Vector3(1.08, 1.0, 1.92), Vector3(2.435, 0.5, -2.99))
	_room_nightstand(rm, wood, stone, bronze)
	_block(Vector3(0.36, 0.9, 0.4), Vector3(1.705, 0.45, -3.77))
	_room_cabinet(rm, wood, stone, bronze, dark)
	_block(Vector3(1.38, 2.3, 0.44), Vector3(0.82, 1.15, -3.77))
	_room_sofa(rm, Vector3(0.13, 0, -2.85), velvet, bronze)
	_block(Vector3(0.82, 0.8, 1.32), Vector3(0.57, 0.4, -2.85))
	_room_table(rm, Vector3(1.33, 0, -2.85), stone, bronze)
	_block(Vector3(0.42, 0.5, 0.42), Vector3(1.33, 0.25, -2.85))
	_room_desk(rm, wood, bronze, boucle)
	_block(Vector3(1.0, 0.8, 0.5), Vector3(2.45, 0.4, -1.475))
	_block(Vector3(0.48, 0.9, 0.44), Vector3(2.4, 0.45, -1.79))
	# 바닥 깔개: 테두리 띠 안에 꾸미기 색 (소파 앞다리와 침대 옆이 올라온다)
	Mk.box(rm, Vector3(1.5, 0.008, 1.66), Vector3(1.28, 0.004, -2.8), Mk.fabric(Color("#e7dcc8")))
	Mk.box(rm, Vector3(1.36, 0.01, 1.52), Vector3(1.28, 0.006, -2.8), rug_mat)
	# 전신 거울 (앞벽, 문 옆): 가는 청동 테
	var mx := 1.08
	Mk.box(rm, Vector3(0.52, 1.74, 0.02), Vector3(mx, 0.97, -1.235), bronze)
	Mk.box(rm, Vector3(0.47, 1.69, 0.004), Vector3(mx, 0.97, -1.2465), Mk.mat(Color("#c3ced6"), 0.12, 0.45))
	Mirror.make(self, Vector2(0.47, 1.69), Vector3(mx, 0.97, -1.249), 180.0)
	_block(Vector3(0.54, 1.8, 0.06), Vector3(mx, 0.9, -1.23))
	# 소파 위 큰 액자: 호두나무 테, 흰 여백, 그림 (또는 내 사진, E로 바꾼다), 위에 청동 그림 등
	var fm := Node3D.new()
	fm.position = Vector3(0.122, 1.52, -2.85)
	fm.rotation_degrees.y = 90.0
	rm.add_child(fm)
	for b in [[Vector3(0.86, 0.04, 0.035), Vector3(0, 0.29, 0.0175)], [Vector3(0.86, 0.04, 0.035), Vector3(0, -0.29, 0.0175)],
			[Vector3(0.04, 0.54, 0.035), Vector3(-0.41, 0, 0.0175)], [Vector3(0.04, 0.54, 0.035), Vector3(0.41, 0, 0.0175)]]:
		Mk.box(fm, b[0], b[1], wood)
	Mk.box(fm, Vector3(0.78, 0.54, 0.008), Vector3(0, 0, 0.006), Mk.mat(Color("#f7f5ef"), 0.9))
	Mk.box(fm, Vector3(0.62, 0.42, 0.003), Vector3(0, 0, 0.0115), Mk.mat(Color("#d9d3c6"), 0.9))
	Mk.box(fm, Vector3(0.05, 0.03, 0.012), Vector3(0, 0.39, 0.006), bronze)
	Mk.cyl(fm, 0.005, 0.08, Vector3(0, 0.39, 0.05), bronze, Vector3(90, 0, 0), -1.0, 8)
	Mk.cyl(fm, 0.014, 0.4, Vector3(0, 0.39, 0.09), bronze, Vector3(0, 0, 90), -1.0, 16)
	Mk.box(fm, Vector3(0.36, 0.006, 0.012), Vector3(0, 0.375, 0.09), lamp_mat)
	var fr := Node3D.new()
	fr.position = fm.position
	fr.rotation_degrees.y = 90.0
	add_child(fr)
	room_print = Node3D.new()
	fr.add_child(room_print)
	var art := MeshInstance3D.new()
	art.mesh = QuadMesh.new()
	(art.mesh as QuadMesh).size = Vector2(0.6, 0.4)
	var am := StandardMaterial3D.new()
	am.albedo_texture = _room_art()
	am.roughness = 0.85
	art.material_override = am
	art.position = Vector3(0, 0, 0.0135)
	room_print.add_child(art)
	room_photo = MeshInstance3D.new()
	room_photo.mesh = QuadMesh.new()
	room_photo.position = Vector3(0, 0, 0.0138)
	room_photo.visible = false
	fr.add_child(room_photo)
	_usable("frame", Vector3(0.86, 0.62, 0.08), Vector3(0.16, 1.52, -2.85), 90.0)
	# 인형 자리 [위치, 크기, 바라보는 쪽]: 진열장 3 × 4 (대리석 상판, 유리 선반 둘), 소파 셋, 침대 셋
	for y in [0.78, 1.26, 1.74]:
		for i in 4:
			room_slots.append([Vector3(0.32 + i * 0.33, y, -3.8), 1.0, 0.0])
	for i in 3:
		room_slots.append([Vector3(0.63, 0.44, -2.51 - i * 0.34), 1.5, 90.0])
	for i in 3:
		room_slots.append([Vector3(2.175 + i * 0.26, 0.5, -3.42 - absf(i - 1) * 0.04), 1.3, 0.0])
	room_root = Node3D.new()
	add_child(room_root)
	room_marks = Node3D.new()
	room_marks.visible = false
	add_child(room_marks)
	for sl in room_slots:
		var mk := Mk.label(room_marks, "+", (sl[0] as Vector3) + Vector3(0, 0.05, 0.02), 90, Color(1, 1, 1, 0.55), Mk.dot_b, 0.0007)
		mk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# door from the corridor: a panelled wooden door with lever handles, hinges, casing and a name plate
	var dmat := _surf("wood", 0.8, 0.55, "wood_n", 0.45, "", Color("#d6b087"))
	# (1.22: 문짝 0.655 m. 판 두 개, 손잡이, 경첩, 이름판이 그 폭에 맞춰 옮겨졌다)
	const DW := 0.655
	var pv := _door("room", Vector3(0.05, 0, -1.211), DW, 2.0, 90.0, -90.0, dmat)
	for sd in [1.0, -1.0]:
		Mk.box(pv, Vector3(0.46, 0.9, 0.01), Vector3(DW / 2.0, 1.42, sd * 0.026), dmat)
		Mk.box(pv, Vector3(0.46, 0.62, 0.01), Vector3(DW / 2.0, 0.5, sd * 0.026), dmat)
		Mk.cyl(pv, 0.03, 0.01, Vector3(DW - 0.075, 1.0, sd * 0.0275), nickel, Vector3(90, 0, 0), -1.0, 18)
		Mk.cyl(pv, 0.008, 0.035, Vector3(DW - 0.075, 1.0, sd * 0.045), nickel, Vector3(90, 0, 0), -1.0, 12)
		Mk.box(pv, Vector3(0.12, 0.018, 0.016), Vector3(DW - 0.125, 1.0, sd * 0.06), nickel)
	for hy in [0.25, 1.0, 1.75]:
		Mk.cyl(pv, 0.009, 0.09, Vector3(0.0, hy, 0.0), nickel, Vector3.ZERO, -1.0, 10)
	Mk.box(pv, Vector3(0.26, 0.12, 0.01), Vector3(DW / 2.0, 1.62, -0.036), Mk.mat(Color("#f3e6cf"), 0.6))
	for sx in [-0.11, 0.11]:
		Mk.sph(pv, 0.005, Vector3(DW / 2.0 + sx, 1.62, -0.041), brass, Vector3.ONE, 6)
	var dl := _text(pv, "내 방", Vector3(DW / 2.0, 1.62, -0.0415), 130, Color("#5b3a29"), Mk.font_hand, 0.0006, 180.0)
	dl.rotation_degrees.z = 0.0
	# casing on both faces: narrow on the hinge side (the corner is right there), wider on the other
	const Z_A := -1.205
	const Z_B := -1.87
	for fx in [-0.009, 0.119]:
		var near_w := 0.03 if fx < 0.0 else 0.015
		var far_w := 0.05 if fx < 0.0 else 0.07
		Mk.box(self, Vector3(0.018, 2.06, near_w), Vector3(fx, 1.03, Z_A + near_w / 2.0), trim)
		Mk.box(self, Vector3(0.018, 2.06, far_w), Vector3(fx, 1.03, Z_B - far_w / 2.0), trim)
		Mk.box(self, Vector3(0.018, 0.07, Z_A - Z_B + near_w + far_w), Vector3(fx, 2.035, (Z_A + near_w + Z_B - far_w) / 2.0), trim)
	Mk.box(self, Vector3(0.11, 0.012, Z_A - Z_B), Vector3(0.055, 1.994, (Z_A + Z_B) / 2.0), trim)
	for lz in [Z_A - 0.006, Z_B + 0.006]:
		Mk.box(self, Vector3(0.11, 1.988, 0.012), Vector3(0.055, 0.994, lz), trim)
	Mk.box(self, Vector3(0.12, 0.012, Z_A - Z_B), Vector3(0.055, 0.006, (Z_A + Z_B) / 2.0), Mk.mat(Color("#8a6a4a"), 0.6))
	doors.room.block = _block(Vector3(0.12, 2.1, Z_A - Z_B), Vector3(0.05, 1.05, (Z_A + Z_B) / 2.0))
	_usable("room_door", Vector3(0.12, 2.0, Z_A - Z_B), Vector3(-0.02, 1.0, (Z_A + Z_B) / 2.0))
	usables["room"] = usables["room_door"]
	_usable("myroom", Vector3(1.36, 1.45, 0.12), Vector3(0.82, 1.5, -3.62))
	room_sw = _plate(Vector3(0.11, 1.25, -2.03), "switch1", -90.0)
	_usable("sw_room", Vector3(0.06, 0.1, 0.06), Vector3(0.13, 1.25, -2.03))
	_plate(Vector3(1.72, 0.66, -3.988), "outlet", 180.0)
	_plate(Vector3(0.122, 0.3, -2.06), "outlet", -90.0)
	_plate(Vector3(1.75, 0.3, -1.202), "outlet")
	_usable("myroom_bed", Vector3(0.95, 0.5, 1.8), Vector3(2.435, 0.55, -2.99))
	_block(Vector3(3.1, 3.0, 0.2), Vector3(1.55, 1.5, -4.12))
	_block(Vector3(0.2, 3.0, 3.0), Vector3(3.12, 1.5, -2.62))
	Mk.merge(rm)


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
			v.rotation_degrees.y = (float(sl[2]) if sl.size() > 2 else 0.0) + [-10.0, 0.0, 10.0][i % 3]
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
	keys_node = Node3D.new()
	keys_node.position = Vector3(-4.55, 0, 3.38)
	keys_node.rotation_degrees.y = 90.0
	add_child(keys_node)
	var c := Vector3(0, 1.45, 0.02)
	Mk.box(keys_node, Vector3(1.04, 0.6, 0.03), c, Mk.mat(Color("#6c4a2d"), 0.75))
	Mk.box(keys_node, Vector3(0.98, 0.54, 0.01), c + Vector3(0, 0, 0.02), Mk.tex_mat(Mk.dots(Color("#d9c39a"), Color("#a88d63"), 128), 0.9, Vector3(4, 2, 1)))
	Mk.box(keys_node, Vector3(0.34, 0.1, 0.004), c + Vector3(0, 0.36, 0.017), Mk.mat(Color("#fbfaf6"), 0.95), Vector3(0, 0, -1.5))
	var t := _text(keys_node, "열쇠고리", c + Vector3(0, 0.365, 0.02), 100, Color("#2b2723"), Mk.font_pen, 0.0006)
	t.rotation_degrees.z = -1.5
	keys_root = Node3D.new()
	keys_node.add_child(keys_root)
	_usable("keys", Vector3(1.04, 0.6, 0.1), keys_node.transform * (c + Vector3(0, 0, 0.06)), 90.0)


func _refresh_keys() -> void:
	for ch in keys_root.get_children():
		keys_root.remove_child(ch)
		ch.queue_free()
	keys_items.clear()
	var list := Plush.in_set("keys")
	var hook := Mk.mat(Color("#8d9096"), 0.3, 0.8)
	for i in list.size():
		var tp: Dictionary = list[i]
		var hp := Vector3(-0.4 + (i % 6) * 0.16, 1.66 - int(i / 6.0) * 0.27, 0.05)
		Mk.cyl(keys_root, 0.004, 0.022, hp + Vector3(0, 0, 0.011), hook, Vector3(90, 0, 0), -1.0, 6)
		var v := Plush.visual(tp)
		keys_root.add_child(v)
		v.position = hp + Vector3(0, -0.13, 0.045)
		if int(Save.data.owned.get(tp.id, 0)) <= 0:
			Plush.silhouette(v)
		keys_items.append([tp, keys_node.transform * (hp + Vector3(0, -0.08, 0.045))])


## 벽에 붙인 종이 한 장. 종이에 적히는 것은 모두 이 노드 아래에 종이 크기(폭 · 높이)로 놓는다: +x가 보는 사람의 오른쪽,
## +z가 앞이다. (1.23: 종이만 옮기고 글씨 자리는 그대로여서 내용이 오른쪽으로 삐져나와 있었다)
func _wall_paper(c: Vector3, sz: Vector2, col: Color, tilt: float) -> Node3D:
	var n := Node3D.new()
	n.position = c
	n.rotation_degrees = Vector3(0, -90, 0)
	add_child(n)
	var p := Node3D.new()
	p.rotation_degrees.z = tilt
	n.add_child(p)
	Mk.box(p, Vector3(sz.x, sz.y, 0.003), Vector3.ZERO, Mk.mat(col, 0.95))
	return p


func _paper_text(p: Node3D, t: String, at: Vector2, px: int, col: Color, f: Font, width := 0.0, al := 1) -> Label3D:
	var ps := 0.0005
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	# 자리가 모자라면 글씨를 줄인다
	if width > 0.0 and w * ps > width:
		px = maxi(8, int(floor(px * width / (w * ps))))
	var l := _text(p, t, Vector3(at.x, at.y, 0.0024), px, col, f, ps, 0.0)
	l.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][al]
	return l


func _stamp_card() -> void:
	var c := Vector3(4.8455, 1.45, 2.24)
	var red := Color("#c8323d")
	var p := _wall_paper(c, Vector2(0.38, 0.27), Color("#fbf3c8"), -1.5)
	# 안쪽 테두리 두 줄
	for q: Array in [[0.36, 0.25, 0.0016], [0.35, 0.24, 0.0008]]:
		for s: float in [-1.0, 1.0]:
			Mk.box(p, Vector3(q[0], q[2], 0.0004), Vector3(0, s * float(q[1]) / 2.0, 0.0017), Mk.mat(Color("#d98a7a"), 0.9))
			Mk.box(p, Vector3(q[2], q[1], 0.0004), Vector3(s * float(q[0]) / 2.0, 0, 0.0017), Mk.mat(Color("#d98a7a"), 0.9))
	_paper_text(p, "도장 카드", Vector2(-0.158, 0.082), 104, red, Mk.font_pen, 0.2, 0)
	card_root = Node3D.new()
	p.add_child(card_root)
	Mk.cyl(p, 0.009, 0.006, Vector3(0, 0.127, 0.004), Mk.mat(red, 0.35), Vector3(90, 0, 0), 0.0075, 18)
	_usable("card", Vector3(0.06, 0.3, 0.42), c + Vector3(-0.03, 0, 0))


func _refresh_card() -> void:
	for ch in card_root.get_children():
		card_root.remove_child(ch)
		ch.queue_free()
	var cd := Save.card()
	var line := Mk.mat(Color("#cdbf95"), 0.9)
	var cell := Mk.mat(Color("#fffbe6"), 0.95)
	var ink := Mk.mat(Color("#cf3a3a"), 0.85)
	var got := 0
	for i in 10:
		var at := Vector2(-0.128 + (i % 5) * 0.064, 0.02 - int(i / 5.0) * 0.073)
		Mk.box(card_root, Vector3(0.056, 0.062, 0.0004), Vector3(at.x, at.y, 0.0017), line)
		Mk.box(card_root, Vector3(0.053, 0.059, 0.0004), Vector3(at.x, at.y, 0.0021), cell)
		if not Save.goal_done(cd.goals[i]):
			_paper_text(card_root, str(i + 1), at, 46, Color("#cdbf95"), Mk.font_b)
			continue
		got += 1
		# 도장 자국: 붉은 동그라미 테 안에 "참 잘했어요"의 "참"
		var st := Node3D.new()
		st.position = Vector3(at.x, at.y, 0.0026)
		st.rotation_degrees.z = -14.0 + float((i * 37) % 29)
		card_root.add_child(st)
		Mk.cyl(st, 0.0235, 0.0006, Vector3.ZERO, ink, Vector3(90, 0, 0), -1.0, 36)
		Mk.cyl(st, 0.0205, 0.0006, Vector3(0, 0, 0.0003), cell, Vector3(90, 0, 0), -1.0, 36)
		Mk.cyl(st, 0.0188, 0.0006, Vector3(0, 0, 0.0006), ink, Vector3(90, 0, 0), -1.0, 36)
		var l := _paper_text(st, "참", Vector2.ZERO, 56, Color("#fff7e6"), Mk.font_b)
		l.position.z = 0.0013
	_paper_text(card_root, "%d / 10" % got, Vector2(0.158, 0.082), 60, Color("#6b5d3a"), Mk.font_b, 0.1, 2)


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
			v.rotation_degrees.y = 90.0 + (-8.0 + i * 5.0)
			_fit_on_shelf(v, p, Vector3(0.21, 0.33, 0.31))
			var n := int(Save.data.owned.get(tp.id, 0))
			if n <= 0:
				Plush.silhouette(v)
			Mk.box(ltd_root, Vector3(0.003, 0.062, 0.3), p + Vector3(0.137, -0.035, 0), Mk.mat(Color("#fbfaf6"), 0.95))
			var l := _text(ltd_root, (tp.name if n > 0 else "???") + "\n" + (("%d개" % n) if n > 0 else ("드문 인형" if Plush.rare(tp) else "아직 없어요")), p + Vector3(0.1395, -0.035, 0), 38, Color("#2b2723") if n > 0 else Color("#766c5e"), Mk.font_b, 0.0005, 90.0)
			l.line_spacing = -3
			ltd_items.append([tp, p + Vector3(0, 0.06, 0)])
		# the row's name on the wall beside the shelf, level with its plushes
		var tagp := o + Vector3(-2.597, y + 0.15, -0.5)
		Mk.box(ltd_root, Vector3(0.003, 0.12, 0.34), tagp, Mk.mat(Color("#fbfaf6"), 0.95))
		_text(ltd_root, Plush.SETS[s], tagp + Vector3(0.003, 0.022, 0), 72, Color("#2b2723"), Mk.font_sign, 0.0005, 90.0)
		var st := PackedStringArray()
		if s == limited[0]:
			st.append("지금 기계에 있어요")
		if Save.data.done.has(s):
			st.append("다 모았어요")
		if not st.is_empty():
			_text(ltd_root, " · ".join(st), tagp + Vector3(0.003, -0.033, 0), 36, Color("#c8323d"), Mk.font_b, 0.0005, 90.0)
	var until := Save.date_of(int(limited[2]))
	var parts := until.split(".")
	ltd_board_l.text = "이번 한정 기계\n%s\n%d월 %d일까지\n \n다음은 %s" % [Plush.SETS[limited[0]], int(parts[1]), int(parts[2]), Plush.SETS[limited[1]]]


# --- detail: the shop's ceiling, walls and small things ----------------------------------------

func _shop_details() -> void:
	var white := Mk.mat(Color("#e9e6df"), 0.6)
	var dark := Mk.mat(Color("#2a2c31"), 0.5)
	# 1.25.0: 흰 천장과 보, 판벽 · 홈 판 (_shop_lux); 연기 감지기와 스피커는 천장에 붙인다
	_shop_lux()
	Mk.cyl(self, 0.06, 0.03, Vector3(0.2, 2.935, 1.2), white)
	Mk.sph(self, 0.006, Vector3(0.22, 2.918, 1.2), Mk.glow(Color("#ff4a3d"), 2.0), Vector3.ONE, 6)
	for p in [Vector3(-4.15, 2.94, 3.9), Vector3(4.45, 2.94, 0.0)]:
		Mk.cyl(self, 0.09, 0.02, p, white)
		Mk.cyl(self, 0.075, 0.004, p + Vector3(0, -0.012, 0), Mk.mat(Color("#8d9096"), 0.8))
	# exit sign over the door, a clock, a light switch
	Mk.box(self, Vector3(0.4, 0.15, 0.05), Vector3(1.9, 2.42, 4.42), Mk.mat(Color("#e9e6df"), 0.5))
	Mk.box(self, Vector3(0.36, 0.11, 0.005), Vector3(1.9, 2.42, 4.393), Mk.glow(Color("#2fbf71"), 1.6))
	var ex := Mk.label(self, "비상구", Vector3(1.9, 2.42, 4.389), 70, Color("#f4fff8"), Mk.dot_b, 0.0006)
	ex.rotation_degrees.y = 180.0
	# a digital wall clock (red LED digits, the date under them)
	var cc := Vector3(-1.85, 2.35, 4.43)
	Mk.box(self, Vector3(0.52, 0.17, 0.04), cc, Mk.mat(Color("#1d1f24"), 0.35))
	Mk.box(self, Vector3(0.48, 0.135, 0.004), cc + Vector3(0, 0, -0.021), Mk.mat(Color("#07080a"), 0.08))
	clock_l = _text(self, "", cc + Vector3(0, 0.016, -0.0235), 106, Color("#ff5a3c"), Mk.dot_b, 0.0006, 180.0, false)
	clock_d = _text(self, "", cc + Vector3(0, -0.05, -0.0235), 50, Color("#ff8a6a"), Mk.dot, 0.0006, 180.0, false)
	_tick_clock()
	_bulletin()
	_ac_controller(Vector3(1.27, 1.53, 4.45), 180.0, "ac")
	sw_keys = _plate(Vector3(1.28, 1.25, 4.45), "switch2")
	_usable("sw_ceil", Vector3(0.028, 0.1, 0.06), Vector3(1.294, 1.25, 4.43))
	_usable("sw_spot", Vector3(0.028, 0.1, 0.06), Vector3(1.266, 1.25, 4.43))
	# door mat, bin, fire extinguisher, plant, camera
	Mk.box(self, Vector3(1.0, 0.012, 0.62), Vector3(1.9, 0.006, 4.06), Mk.mat(Color("#2f2b28"), 0.95))
	# 1.25.0: 매트 둘레 황동 테
	for r: Array in [[Vector3(1.03, 0.014, 0.015), Vector3(1.9, 0.007, 3.7425)], [Vector3(1.03, 0.014, 0.015), Vector3(1.9, 0.007, 4.3775)],
			[Vector3(0.015, 0.014, 0.62), Vector3(1.3925, 0.007, 4.06)], [Vector3(0.015, 0.014, 0.62), Vector3(2.4075, 0.007, 4.06)]]:
		Mk.box(self, r[0], r[1], Lux.brass())
	var mat_l := Mk.label(self, "어서 오세요", Vector3(1.9, 0.0135, 4.06), 110, Color("#c8bfa8"), Mk.font_b, 0.0008)
	mat_l.rotation_degrees = Vector3(-90, 180, 0)
	mat_l.shaded = true
	# a brushed-steel pedal bin: black base ring, the liner folded over the rim, a domed lid, the pedal, a sticker
	var bp := Vector3(0.12, 0, 4.18)
	var brushed := Mk.mat(Color("#a8844a"), 0.3, 0.85)
	Mk.cyl(self, 0.142, 0.03, bp + Vector3(0, 0.015, 0), Mk.mat(Color("#1d1e21"), 0.7), Vector3.ZERO, 0.138, 32)
	Mk.cyl(self, 0.15, 0.42, bp + Vector3(0, 0.24, 0), brushed, Vector3.ZERO, 0.14, 32)
	Mk.cyl(self, 0.153, 0.014, bp + Vector3(0, 0.447, 0), Mk.mat(Color("#141518"), 0.8), Vector3.ZERO, -1.0, 32)
	Mk.cyl(self, 0.152, 0.02, bp + Vector3(0, 0.464, 0), brushed, Vector3.ZERO, -1.0, 32)
	Mk.sph(self, 0.15, bp + Vector3(0, 0.472, 0), brushed, Vector3(1, 0.2, 1), 28)
	Mk.box(self, Vector3(0.08, 0.02, 0.025), bp + Vector3(0, 0.47, 0.145), Mk.mat(Color("#1d1e21"), 0.6))
	Mk.box(self, Vector3(0.11, 0.016, 0.07), bp + Vector3(0, 0.035, -0.17), Mk.mat(Color("#1d1e21"), 0.6), Vector3(-8, 0, 0))
	Mk.box(self, Vector3(0.13, 0.04, 0.002), bp + Vector3(0, 0.3, -0.148), Mk.mat(Color("#3f8a5a"), 0.6))
	_text(self, "일반쓰레기", bp + Vector3(0, 0.3, -0.1505), 40, Color("#f5f2e8"), Mk.dot_b, 0.0005, 180.0)
	_block(Vector3(0.34, 1.0, 0.34), Vector3(0.12, 0.5, 4.18))
	_extinguisher(Vector3(-4.42, 0, 4.1))
	_block(Vector3(0.24, 1.0, 0.24), Vector3(-4.42, 0.5, 4.1))
	_plant(Vector3(2.72, 0, 4.12))
	_block(Vector3(0.36, 1.0, 0.36), Vector3(2.72, 0.5, 4.12))


## The notice board on the front wall, over the bench: cork in an aluminium frame, papers held by pins.
func _bulletin() -> void:
	var n := Node3D.new()
	n.position = Vector3(-0.95, 1.5, 4.4)
	n.rotation_degrees.y = 180.0
	add_child(n)
	var w := 1.25
	var h := 0.82
	var alu := Lux.walnut_dark()
	Mk.box(n, Vector3(w - 0.02, h - 0.02, 0.014), Vector3(0, 0, 0.007), _cork_mat())
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(w, 0.024, 0.026), Vector3(0, sg * (h - 0.024) / 2.0, 0.013), alu)
		Mk.box(n, Vector3(0.024, h - 0.048, 0.026), Vector3(sg * (w - 0.024) / 2.0, 0, 0.013), alu)
	var ink := Color("#2b2723")
	var red := Color("#c8323d")
	# each paper is cut to its text: title under the pin, lines from the top down
	_pinned(n, Vector2(-0.37, 0.0), Vector2(0.38, 0.36), Color("#fbfaf6"), 1.0, Color("#d8453f"))
	_board_text(n, "이용 안내", Vector2(-0.37, 0.11), 100, red, Mk.font_pen, true, 1.0)
	_board_text(n, "1  코인을 넣어요
2  집게를 옮겨요
3  내리기 버튼을 눌러요
4  꺼내는 곳에서 가져가요", Vector2(-0.528, 0.07), 56, ink, Mk.font_b, false, 1.0, true)
	_board_text(n, "코인은 20초마다 1개씩 생겨요
한 기계를 다 모으면 코인 선물", Vector2(-0.528, -0.075), 48, Color("#5a524a"), Mk.font_b, false, 1.0, true)
	_pinned(n, Vector2(0.07, 0.09), Vector2(0.31, 0.23), Color("#f6e08a"), -1.5, Color("#3b7dd8"))
	_board_text(n, "뽑기 꿀팁", Vector2(0.07, 0.14), 84, red, Mk.font_pen, true, -1.5)
	_board_text(n, "1  옆에서 보고 앞뒤를 맞춰요
2  인형 한가운데를 노려요
3  큰 인형은 머리 쪽을 잡아요
4  다섯 번 놓치면 행운 램프", Vector2(-0.06, 0.105), 42, ink, Mk.font_b, false, -1.5, true)
	_pinned(n, Vector2(0.07, -0.13), Vector2(0.26, 0.14), Color("#cfe3f2"), 1.2, Color("#3fa45a"))
	_board_text(n, "도감 8종을 모으면
STAFF 문이 열려요", Vector2(0.07, -0.145), 44, ink, Mk.font_b, true, 1.2)
	_pinned(n, Vector2(0.44, 0.0), Vector2(0.23, 0.25), Color("#f6d3d8"), 2.0, Color("#e6b325"))
	_board_text(n, "영업 시간", Vector2(0.44, 0.06), 72, red, Mk.font_pen, true, 2.0)
	_board_text(n, "24시간
연중무휴", Vector2(0.44, 0.025), 52, ink, Mk.font_b, true, 2.0, true)
	_board_text(n, "늦은 밤에는
조용히 놀아 주세요", Vector2(0.44, -0.05), 38, Color("#5a524a"), Mk.font_b, true, 2.0, true)


func _pinned(n: Node3D, c: Vector2, s: Vector2, col: Color, rz: float, pin: Color) -> void:
	Mk.box(n, Vector3(s.x, s.y, 0.002), Vector3(c.x, c.y, 0.0155), Mk.mat(col, 0.92), Vector3(0, 0, rz))
	var pp := Vector3(c.x, c.y + s.y / 2.0 - 0.025, 0.0)
	Mk.cyl(n, 0.003, 0.012, pp + Vector3(0, 0, 0.019), Mk.chrome(), Vector3(90, 0, 0), -1.0, 6)
	Mk.sph(n, 0.011, pp + Vector3(0, 0, 0.027), Mk.mat(pin, 0.35), Vector3(1, 1, 0.8), 12)


func _board_text(n: Node3D, t: String, p: Vector2, px: int, col: Color, f: Font, center: bool, rz := 0.0, top := false) -> void:
	var l := Mk.label(n, t, Vector3(p.x, p.y, 0.0175), px, col, f, 0.0005)
	l.shaded = true
	l.line_spacing = 2
	l.rotation_degrees.z = rz
	if not center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if top:
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP


static var _cork: StandardMaterial3D


static func _cork_mat() -> StandardMaterial3D:
	if _cork != null:
		return _cork
	var nz := FastNoiseLite.new()
	nz.frequency = 0.09
	nz.fractal_octaves = 2
	var g := Gradient.new()
	g.set_color(0, Color("#9c6b3f"))
	g.set_color(1, Color("#d3a26c"))
	g.add_point(0.5, Color("#b8854f"))
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = nz
	t.color_ramp = g
	_cork = StandardMaterial3D.new()
	_cork.albedo_texture = t
	_cork.roughness = 0.95
	_cork.uv1_triplanar = true
	_cork.uv1_world_triplanar = true
	_cork.uv1_scale = Vector3(3, 3, 3)
	return _cork


## A waiting bench with its back to a wall (+z): wood slats on two steel leg frames, two back slats leaning on the wall.
static func make_bench(parent: Node3D, c: Vector3, l: float) -> void:
	var wood := _surf("wood", 0.8, 0.6, "wood_n", 0.5, "", Color("#b07e4f"))
	var steel := Mk.mat(Color("#25272b"), 0.45, 0.6)
	var leg := l / 2.0 - 0.1
	# 1.22: round steel side frames bent in one line (front leg up into the armrest, back leg up into the
	# back post), rounded wooden slats, wooden arm caps, a stretcher underneath
	var post := func(y: float) -> float: return 0.15 + (y - 0.41) / 0.45 * 0.07
	for sx in [-leg, leg]:
		var p := func(y: float, z: float) -> Vector3: return c + Vector3(sx, y, z)
		Mk.tube(parent, [p.call(0.0, 0.16), p.call(0.41, 0.15), p.call(0.64, post.call(0.64)), p.call(0.86, post.call(0.86))], 0.014, steel)
		Mk.tube(parent, [p.call(0.0, -0.17), p.call(0.6, -0.17), p.call(0.635, -0.155), p.call(0.65, -0.11), p.call(0.66, post.call(0.66))], 0.014, steel)
		Mk.tube(parent, [p.call(0.415, -0.17), p.call(0.41, 0.15)], 0.012, steel)
		Mk.soft(parent, Vector3(0.055, 0.024, 0.4), c + Vector3(sx, 0.685, 0.0), wood, 0.01)
		for sz in [-0.17, 0.16]:
			Mk.cyl(parent, 0.022, 0.01, c + Vector3(sx, 0.005, sz), Mk.mat(Color("#111214"), 0.9), Vector3.ZERO, -1.0, 12)
	Mk.cyl(parent, 0.012, leg * 2.0, c + Vector3(0, 0.12, -0.005), steel, Vector3(0, 0, 90), -1.0, 10)
	for i in 5:
		Mk.soft(parent, Vector3(l, 0.03, 0.062), c + Vector3(0, 0.444, -0.14 + i * 0.072), wood, 0.01)
	for i in 3:
		var y := 0.56 + i * 0.12
		Mk.soft(parent, Vector3(l, 0.075, 0.022), c + Vector3(0, y, post.call(y) - 0.02), wood, 0.008, Vector3(8.8, 0, 0))


## 1.25.0: 1층 가게를 고급스럽게: 흰 천장을 세로 보 넷으로 나누고 (보 아래 황동 줄), 천장 둘레 몰딩,
## 숨은 스프링클러 (흰 덮개), 기계를 비추는 묻힌 스포트등, 천장에 묻은 에어컨, 앞쪽 줄 모양 급기구.
## 벽 아래는 호두나무 판벽과 황동 띠, 기계 뒤는 짙은 녹색 세로 홈 판. 다 한 번에 그린다 (Mk.merge).
func _shop_lux() -> void:
	var sh := Node3D.new()
	sh.name = "ShopLux"
	add_child(sh)
	var C := 2.95
	for x in [-2.55, -0.75, 1.05, 2.85]:
		Lux.beam(sh, Vector3(x, 0, -1.02), Vector3(x, 0, 4.40), C)
	var pl := Mk.mat(Color("#ece7dd"), 0.85)
	# 둘레 몰딩: 앞뒤 벽은 끝까지, 옆벽은 그 사이
	for r: Array in [[Vector3(0.15, C - 0.025, -1.045), Vector3(9.4, 0.05, 0.05)], [Vector3(0.15, C - 0.025, 4.425), Vector3(9.4, 0.05, 0.05)],
			[Vector3(-4.525, C - 0.025, 1.69), Vector3(0.05, 0.05, 5.42)], [Vector3(4.825, C - 0.025, 1.69), Vector3(0.05, 0.05, 5.42)]]:
		Mk.box(sh, r[1], r[0], pl)
	# 판벽 (벽면 위의 두 점, 방 쪽). 캡슐 기계 · STAFF 문 · 엘리베이터 · 선반 · 소화전함 · 출입문 뒤는 비운다
	for w: Array in [[Vector3(-4.55, 0, -1.07), Vector3(-3.45, 0, -1.07), Vector3.BACK], [Vector3(-1.78, 0, -1.07), Vector3(-0.8, 0, -1.07), Vector3.BACK],
			[Vector3(3.4, 0, -1.07), Vector3(3.7, 0, -1.07), Vector3.BACK], [Vector3(4.7, 0, -1.07), Vector3(4.85, 0, -1.07), Vector3.BACK],
			[Vector3(4.85, 0, -1.025), Vector3(4.85, 0, 4.405), Vector3.LEFT],
			[Vector3(4.85, 0, 4.45), Vector3(2.47, 0, 4.45), Vector3.FORWARD], [Vector3(1.33, 0, 4.45), Vector3(-2.78, 0, 4.45), Vector3.FORWARD],
			[Vector3(-3.62, 0, 4.45), Vector3(-4.55, 0, 4.45), Vector3.FORWARD],
			[Vector3(-4.55, 0, 3.95), Vector3(-4.55, 0, 1.6), Vector3.RIGHT]]:
		Lux.wainscot(sh, w[0], w[1], w[2], 0.95, (w[0] as Vector3).distance_to(w[1]) > 0.5)
	# 기계 뒤: 짙은 녹색 홈 판, 위에 숨은 빛
	var green := Mk.mat(Color("#25403a"), 0.4, 0.05)
	Lux.fluted(sh, Vector3(-0.8, 0, -1.07), Vector3(3.4, 0, -1.07), Vector3.BACK, 0.0, 2.8, green, Mk.mat(Color("#2b4943"), 0.35, 0.05))
	Mk.box(sh, Vector3(4.2, 0.006, 0.02), Vector3(1.3, 2.778, -1.035), Mk.glow(Color("#ffe2b0"), 1.4))
	# 숨은 스프링클러: 천장에 흰 덮개만 보인다 (불이 나면 덮개가 떨어지고 물이 나온다)
	var white := Mk.mat(Color("#f1eee8"), 0.5)
	for z in [0.62, 2.78]:
		for x in [-3.45, -1.05, 1.35, 3.75]:
			heads.append(Vector3(x, C - 0.01, z))
			Mk.cyl(sh, 0.04, 0.004, Vector3(x, C - 0.002, z), white, Vector3.ZERO, -1.0, 20)
	# 앞쪽 줄 모양 급기구 둘
	for x in [-1.65, 1.95]:
		Mk.box(sh, Vector3(1.0, 0.008, 0.09), Vector3(x, C - 0.004, 3.95), white)
		Mk.box(sh, Vector3(0.96, 0.004, 0.05), Vector3(x, C - 0.009, 3.95), Mk.mat(Color("#2a2b2d"), 0.7))
	Mk.merge(sh)
	# 기계를 비추는 묻힌 스포트등 (스위치로 켜고 끄는 빛 재질은 그대로)
	spot_glow = Mk.glow(Color("#fff2dc"), 2.0).duplicate() as StandardMaterial3D
	var black := Mk.mat(Color("#1c1d20"), 0.45, 0.5)
	for t in [[Vector3(0.15, C, 0.75), Vector3(0.0, 1.3, -0.45)], [Vector3(1.3, C, 0.75), Vector3(1.3, 1.3, -0.45)], [Vector3(2.45, C, 0.75), Vector3(2.6, 1.3, -0.45)], [Vector3(3.9, C, 2.3), Vector3(4.2, 1.3, 3.2)]]:
		var hp: Vector3 = t[0]
		Mk.cyl(self, 0.07, 0.008, hp + Vector3(0, -0.004, 0), Lux.brass(), Vector3.ZERO, -1.0, 24)
		Mk.cyl(self, 0.055, 0.004, hp + Vector3(0, -0.009, 0), black, Vector3.ZERO, -1.0, 24)
		var sp := Node3D.new()
		sp.position = hp + Vector3(0, -0.012, 0)
		add_child(sp)
		sp.basis = Basis.looking_at((t[1] as Vector3) - sp.position, Vector3.UP)
		Mk.cyl(sp, 0.032, 0.02, Vector3(0, 0, -0.004), black, Vector3(90, 0, 0), -1.0, 18)
		Mk.cyl(sp, 0.026, 0.003, Vector3(0, 0, -0.0155), spot_glow, Vector3(90, 0, 0), -1.0, 18)
	# 네 방향 에어컨: 천장에 묻어 앞면만 (보 사이 가운데로 옮김)
	_ac_unit(Vector3(0.15, 0, 1.9), 0.2225)


## (1.24 까지의 1층 천장: 드러난 배관. 이제 쓰지 않는다)
func _open_ceiling() -> void:
	var white := Mk.mat(Color("#eceae4"), 0.55)
	var galv := Mk.mat(Color("#a9adb1"), 0.38, 0.75)
	var red := Mk.mat(Color("#b8322e"), 0.45, 0.2)
	var black := Mk.mat(Color("#1c1d20"), 0.45, 0.5)
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	# supply duct along the front, seams every metre, straps, two round diffusers
	Mk.cyl(self, 0.15, 9.2, Vector3(0.2, 2.8, 3.75), galv, Vector3(0, 0, 90), -1.0, 24)
	for i in 10:
		Mk.cyl(self, 0.156, 0.025, Vector3(-4.3 + i * 1.0, 2.8, 3.75), galv, Vector3(0, 0, 90), -1.0, 24)
	for x in [-3.6, -1.2, 1.2, 3.6]:
		Mk.box(self, Vector3(0.03, 0.006, 0.32), Vector3(x, 2.647, 3.75), black)
		for sz in [-0.16, 0.16]:
			Mk.box(self, Vector3(0.01, 0.36, 0.01), Vector3(x, 2.82, 3.75 + sz), black)
	for x in [-2.0, 2.0]:
		vent_round(self, Vector3(x, 2.49, 3.75), 1.0, 0.17, galv)
	# sprinkler mains with drops and pendant heads
	# (1.21.0: the heads stand in one grid, 2.4 m apart, clear of the lamps and the air conditioner)
	for z in [0.62, 2.78]:
		Mk.cyl(self, 0.026, 9.25, Vector3(0.175, 2.9, z), red, Vector3(0, 0, 90), -1.0, 14)
		for x in [-4.2, -2.25, 0.15, 2.55, 4.5]:
			Mk.box(self, Vector3(0.012, 0.08, 0.012), Vector3(x, 2.96, z), black)
		for x in [-3.45, -1.05, 1.35, 3.75]:
			Mk.cyl(self, 0.012, 0.06, Vector3(x, 2.85, z), red, Vector3.ZERO, -1.0, 10)
			_sprinkler(Vector3(x, 2.81, z), brass)
	# cable tray over the machines with its cables
	Mk.box(self, Vector3(9.2, 0.008, 0.24), Vector3(0.2, 2.84, -0.78), galv)
	for sz in [-0.12, 0.12]:
		Mk.box(self, Vector3(9.2, 0.06, 0.006), Vector3(0.2, 2.87, -0.78 + sz), galv)
		for x in [-3.8, -1.3, 1.2, 3.7]:
			Mk.cyl(self, 0.005, 0.16, Vector3(x, 2.92, -0.78 + sz * 1.1), black, Vector3.ZERO, -1.0, 6)
	for i in 4:
		Mk.cyl(self, 0.012, 9.2, Vector3(0.2, 2.857, -0.85 + i * 0.045), Mk.mat(Color("#2a2b2e") if i % 2 == 0 else Color("#6b6f74"), 0.6), Vector3(0, 0, 90), -1.0, 8)
	# spotlight track, heads turned to the machines
	spot_glow = Mk.glow(Color("#fff2dc"), 2.0).duplicate() as StandardMaterial3D
	Mk.box(self, Vector3(5.2, 0.03, 0.035), Vector3(0, 2.982, 1.15), black)
	for t in [[-0.9, Vector3(0.0, 1.3, -0.45)], [0.5, Vector3(1.3, 1.3, -0.45)], [1.8, Vector3(2.6, 1.3, -0.45)], [2.5, Vector3(4.2, 1.3, 3.2)]]:
		var hp := Vector3(float(t[0]), 2.9, 1.15)
		Mk.box(self, Vector3(0.05, 0.03, 0.04), hp + Vector3(0, 0.067, 0), black)
		Mk.cyl(self, 0.008, 0.06, hp + Vector3(0, 0.03, 0), black)
		var sp := Node3D.new()
		sp.position = hp
		add_child(sp)
		sp.basis = Basis.looking_at((t[1] as Vector3) - hp, Vector3.UP)
		Mk.cyl(sp, 0.04, 0.13, Vector3(0, 0, -0.05), black, Vector3(90, 0, 0), 0.035, 18)
		Mk.cyl(sp, 0.032, 0.004, Vector3(0, 0, -0.117), spot_glow, Vector3(90, 0, 0), -1.0, 18)
	# four-way cassette air conditioner hung under the slab, and its pipes
	var ac := Vector3(0.9, 0, 1.9)
	_ac_unit(ac, 0.0)
	var ins := Mk.mat(Color("#f1f0ec"), 0.85)
	for pz in [1.62, 1.7]:
		Mk.cyl(self, 0.028, 3.56, Vector3(3.02, 2.94, pz), ins, Vector3(0, 0, 90), -1.0, 12)
		Mk.cyl(self, 0.028, 0.12, Vector3(1.24, 2.9, pz), ins, Vector3(0, 0, 90), -1.0, 12)
	Mk.cyl(self, 0.018, 3.56, Vector3(3.02, 2.9, 1.8), Mk.mat(Color("#9da3a8"), 0.6), Vector3(0, 0, 90), -1.0, 10)


## A pendant sprinkler head: brass body, frame arms, red glass bulb, deflector.
func _sprinkler(p: Vector3, brass: Material) -> void:
	heads.append(p)
	Mk.cyl(self, 0.011, 0.025, p, brass, Vector3.ZERO, 0.009, 10)
	for sx in [-1.0, 1.0]:
		Mk.box(self, Vector3(0.004, 0.035, 0.004), p + Vector3(sx * 0.012, -0.028, 0), brass)
	Mk.sph(self, 0.004, p + Vector3(0, -0.026, 0), Mk.glass(Color(0.9, 0.15, 0.12, 0.85)), Vector3(1, 2.2, 1), 8)
	Mk.cyl(self, 0.022, 0.003, p + Vector3(0, -0.047, 0), brass, Vector3.ZERO, -1.0, 16)


## Shrinks a plush (only when it is too big) to fit its slot (depth x, height y, width z) and stands it on p.
func _fit_on_shelf(v: MeshInstance3D, p: Vector3, room: Vector3) -> void:
	var tb := Transform3D(v.basis.orthonormalized(), Vector3.ZERO) * v.get_aabb()
	var k := minf(1.0, minf(room.x / maxf(tb.size.x, 0.001), minf(room.y / maxf(tb.size.y, 0.001), room.z / maxf(tb.size.z, 0.001))))
	v.scale = Vector3.ONE * k
	var c := tb.get_center()
	v.position = p + Vector3(-c.x * k, -tb.position.y * k + 0.001, -c.z * k)


## A charcoal wall plate: a light switch with one or two wide rockers, or a socket. It faces -z
## unless turned by rot_y; returns the rocker pivots so a switch can tip them.
## white_led: 흰 가정용 스위치. 그 이름의 불이 꺼져 있으면 작은 주황 표시등이 켜져 어둠 속에서도 찾을 수 있다.
func _plate(p: Vector3, kind: String, rot_y := 0.0, white_led := "") -> Array:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees.y = rot_y + 180.0
	add_child(n)
	if white_led != "":
		Mk.box(n, Vector3(0.082, 0.126, 0.004), Vector3(0, 0, 0.002), Mk.mat(Color("#e9e8e2"), 0.5))
		Mk.box(n, Vector3(0.074, 0.118, 0.006), Vector3(0, 0, 0.005), Mk.mat(Color("#f3f2ec"), 0.42))
		Mk.box(n, Vector3(0.05, 0.084, 0.002), Vector3(0, 0, 0.0085), Mk.mat(Color("#dcdbd4"), 0.55))
		var r0 := Node3D.new()
		r0.position = Vector3(0, 0, 0.0095)
		n.add_child(r0)
		Mk.box(r0, Vector3(0.046, 0.08, 0.006), Vector3(0, 0, 0.003), Mk.mat(Color("#f7f6f1"), 0.35))
		Mk.box(r0, Vector3(0.03, 0.0015, 0.0008), Vector3(0, 0.032, 0.0062), Mk.mat(Color("#cfcec7"), 0.6))
		var led := Mk.glow(Color("#ff9a3c"), 1.6).duplicate() as StandardMaterial3D
		Mk.cyl(r0, 0.0028, 0.0012, Vector3(0, -0.03, 0.0064), led, Vector3(90, 0, 0), -1.0, 12)
		lamp_inv(white_led, led)
		return [r0]
	Mk.box(n, Vector3(0.078, 0.122, 0.008), Vector3(0, 0, 0.004), Mk.mat(Color("#3a3b3e"), 0.55, 0.2))
	var out: Array = []
	if kind == "outlet":
		Mk.cyl(n, 0.021, 0.004, Vector3(0, 0, 0.009), Mk.mat(Color("#2e2f32"), 0.6), Vector3(90, 0, 0), -1.0, 24)
		Mk.cyl(n, 0.017, 0.002, Vector3(0, 0, 0.0115), Mk.mat(Color("#141517"), 0.8), Vector3(90, 0, 0), -1.0, 24)
		for sx in [-0.0095, 0.0095]:
			Mk.cyl(n, 0.0022, 0.002, Vector3(sx, 0, 0.0122), Mk.mat(Color("#030303"), 1.0), Vector3(90, 0, 0), -1.0, 10)
		return out
	var k := 2 if kind == "switch2" else 1
	var w := 0.056 / k
	for i in k:
		var r := Node3D.new()
		r.position = Vector3(-0.028 + w * (i + 0.5), 0, 0.008)
		n.add_child(r)
		Mk.box(r, Vector3(w - 0.002, 0.09, 0.005), Vector3(0, 0, 0.0025), Mk.mat(Color("#46474b"), 0.4, 0.2))
		Mk.box(r, Vector3(0.005, 0.0012, 0.0006), Vector3(w / 2.0 - 0.008, -0.037, 0.0053), Mk.glow(Color("#9fd8ff"), 0.6))
		out.append(r)
	return out


## The air conditioner's wall controller by the door, over the light switch. main.gd sends it key
## presses (ac_press); the room temperature on it moves toward the set one while it runs.
func _ac_controller(at: Vector3, rot: float, id: String) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = rot
	add_child(n)
	ac_ctl[id] = n
	Mk.box(n, Vector3(0.12, 0.13, 0.016), Vector3(0, 0, 0.008), Mk.mat(Color("#eceeef"), 0.4))
	Mk.box(n, Vector3(0.104, 0.074, 0.001), Vector3(0, 0.0195, 0.0165), Mk.mat(Color("#cfd3d6"), 0.4))
	_ac_scr = StandardMaterial3D.new()
	_ac_scr.emission_enabled = true
	_ac_scr.roughness = 0.3
	Mk.box(n, Vector3(0.098, 0.068, 0.001), Vector3(0, 0.0195, 0.0172), _ac_scr)
	_ac_hi = Mk.box(n, Vector3(0.022, 0.011, 0.0004), Vector3(-0.036, 0.003, 0.0178), Mk.mat(Color("#1f7fd6"), 0.5))
	var dk := Color("#25282c")
	var blue := Color("#1f7fd6")
	_ac_l.hum = _ac_text(n, "", Vector2(-0.045, 0.047), 40, 0.00012, dk, false)
	_ac_l.swing = _ac_text(n, "스윙", Vector2(-0.045, -0.008), 36, 0.00012, blue, false)
	_ac_l.tmr = _ac_text(n, "", Vector2(-0.031, -0.008), 36, 0.00012, dk, false)
	_ac_l.reach = _ac_text(n, "희망 온도 도달", Vector2(0.045, -0.008), 36, 0.00012, Color("#1f9d55"), false, true)
	_ac_l.fan = _ac_text(n, "", Vector2(0.045, 0.047), 40, 0.00012, dk, false, true)
	_ac_l.set_t = _ac_text(n, "설정온도", Vector2(-0.045, 0.038), 40, 0.00012, blue, false)
	_ac_l.set_v = _ac_text(n, "", Vector2(-0.027, 0.021), 64, 0.00032, blue, true)
	_ac_l.cur_t = _ac_text(n, "현재온도", Vector2(0.005, 0.038), 40, 0.00012, dk, false)
	_ac_l.cur_v = _ac_text(n, "", Vector2(0.025, 0.021), 64, 0.00026, dk, true)
	_ac_l.off = _ac_text(n, "운전 정지", Vector2(-0.027, 0.024), 44, 0.00016, Color("#7d858c"), true)
	var modes: Array = []
	for i in 4:
		modes.append(_ac_text(n, AC_MODES[i], Vector2(-0.036 + i * 0.024, 0.003), 40, 0.00013, dk, true))
	_ac_l.modes = modes
	# keys under the screen: power with its lamp, four arrows round OK, 취소 and 설정
	var key := Mk.mat(Color("#dfe2e4"), 0.35)
	var ink := Mk.mat(Color("#6b7177"), 0.5)
	Mk.cyl(n, 0.0075, 0.002, Vector3(-0.042, -0.036, 0.017), key, Vector3(90, 0, 0), -1.0, 18)
	Mk.cyl(n, 0.0035, 0.0008, Vector3(-0.042, -0.036, 0.0182), ink, Vector3(90, 0, 0), -1.0, 14)
	_ac_pwr = Mk.glow(Color("#3ad06a"), 1.4).duplicate() as StandardMaterial3D
	Mk.sph(n, 0.0013, Vector3(-0.042, -0.049, 0.0165), _ac_pwr, Vector3.ONE, 8)
	Mk.cyl(n, 0.019, 0.0015, Vector3(0, -0.036, 0.0168), Mk.mat(Color("#e6e8ea"), 0.35), Vector3(90, 0, 0), -1.0, 28)
	_ac_text(n, "OK", Vector2(0, -0.036), 48, 0.00014, Color("#4b5157"), true)
	for d in [[Vector2(0, 0.012), 90.0], [Vector2(0, -0.012), -90.0], [Vector2(-0.012, 0), 180.0], [Vector2(0.012, 0), 0.0]]:
		_chev(n, Vector2(0, -0.036) + (d[0] as Vector2), float(d[1]), ink)
	_ac_text(n, "스윙", Vector2(0.042, -0.029), 36, 0.00012, Color("#4b5157"), true)
	_ac_text(n, "예약", Vector2(0.042, -0.045), 36, 0.00012, Color("#4b5157"), true)
	_usable(id, Vector3(0.13, 0.14, 0.06), at + n.basis * Vector3(0, 0, 0.03), rot)
	_ac_load()
	ac_room = _ac_base()
	_ac_show()


func _ac_text(n: Node3D, t: String, p: Vector2, px: int, ps: float, col: Color, center: bool, right := false) -> Label3D:
	var l := Mk.label(n, t, Vector3(p.x, p.y, 0.0182), px, col, Mk.font_b, ps)
	if not center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	return l


func _chev(n: Node3D, c: Vector2, ang: float, m: Material) -> void:
	var h := Node3D.new()
	h.position = Vector3(c.x, c.y, 0.0182)
	h.rotation_degrees.z = ang
	n.add_child(h)
	Mk.box(h, Vector3(0.0055, 0.0011, 0.0006), Vector3(-0.0018, 0.0018, 0), m, Vector3(0, 0, -45))
	Mk.box(h, Vector3(0.0055, 0.0011, 0.0006), Vector3(-0.0018, -0.0018, 0), m, Vector3(0, 0, 45))


## 골목 가게들은 건물 분전반과 따로 전기를 쓴다 (AC_BREAKER -1).
func ac_powered(z: int) -> bool:
	var b: int = AC_BREAKER[clampi(z, 0, AC_BREAKER.size() - 1)]
	return eps == null or b < 0 or eps.powered(b)


func ac_press(what: String) -> void:
	if not _ac_cutting and not ac_powered(ac_zone):
		Sfx.play("click")
		eps.note.emit("에어컨 차단기가 내려가 있어서 켜지지 않아요")
		return
	Sfx.play("tick", -4.0, 1.7)
	ac_used = true
	match what:
		"power":
			ac_on = not ac_on
			if not ac_on:
				ac_timer = 0
				ac_off_at = 0.0
		"up":
			ac_set = mini(30, ac_set + (1 if ac_on else 0))
		"down":
			ac_set = maxi(18, ac_set - (1 if ac_on else 0))
		"mode+":
			ac_mode = (ac_mode + (1 if ac_on else 0)) % 4
		"mode-":
			ac_mode = (ac_mode + (3 if ac_on else 0)) % 4
		"fan":
			ac_fan = (ac_fan + (1 if ac_on else 0)) % 4
		"swing":
			if ac_on:
				ac_swing = not ac_swing
		"timer":
			if ac_on:
				ac_timer = (ac_timer + 1) % AC_TIMERS.size()
				var mins: int = AC_TIMERS[ac_timer]
				ac_off_at = (Time.get_unix_time_from_system() + mins * 60.0) if mins > 0 else 0.0
				ac_note.emit("꺼짐 예약을 지웠어요" if mins == 0 else "%s 뒤에 에어컨이 꺼져요" % _ac_dur(mins * 60.0))
	_ac_save()
	_ac_show()


## 1.22: 조작기를 들여다볼 때 버튼을 마우스로 눌러도 된다 (전원 · 화살표 · OK · 스윙 · 예약 · 화면의 바람).
func ac_click(id: String, cam: Camera3D, pos: Vector2) -> bool:
	var n: Node3D = ac_ctl.get(id)
	if n == null or cam == null:
		return false
	var keys := [[Vector2(-0.042, -0.036), 0.011, "power"], [Vector2(0, -0.024), 0.0065, "up"], [Vector2(0, -0.048), 0.0065, "down"],
		[Vector2(-0.012, -0.036), 0.0065, "mode-"], [Vector2(0.012, -0.036), 0.0065, "mode+"], [Vector2(0, -0.036), 0.0055, "fan"],
		[Vector2(0.042, -0.029), 0.008, "swing"], [Vector2(0.042, -0.045), 0.008, "timer"], [Vector2(0.03, 0.047), 0.014, "fan"]]
	var best := ""
	var bd := INF
	for k in keys:
		var c: Vector2 = k[0]
		var p := n.global_transform * Vector3(c.x, c.y, 0.018)
		var edge := n.global_transform * Vector3(c.x + float(k[1]), c.y, 0.018)
		var sp := cam.unproject_position(p)
		var r := maxf(sp.distance_to(cam.unproject_position(edge)), 14.0)
		var d := sp.distance_to(pos)
		if d <= r and d < bd:
			bd = d
			best = str(k[2])
	if best == "":
		return false
	ac_press(best)
	return true


## Fan speed it is blowing at: 자동 picks it from how far the room is from the set temperature.
func ac_fan_now() -> int:
	if ac_fan < 3:
		return ac_fan
	if ac_mode == 2:
		return 1
	var d := absf(ac_room - ac_set)
	return 2 if d > 2.0 else (1 if d > 0.7 else 0)


func _ac_dur(sec: float) -> String:
	var m := ceili(sec / 60.0)
	if m >= 60:
		return ("%d시간" % int(m / 60.0)) if m % 60 == 0 else ("%d시간 %d분" % [int(m / 60.0), m % 60])
	return "%d분" % m


func _ac_base() -> float:
	return clampf(20.0 + ((temp if live else 10.0) - 10.0) * 0.4, 15.0, 32.0)


## Test runs keep their own file so they never touch the player's settings.
func _ac_cfg() -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--autotest"):
			return "user://ac_test.cfg"
	return AC_CFG


## Each zone keeps its own section in the file (1층 "ac", 2층 "ac2", 3층 상황실 "ac3").
func _ac_sec() -> String:
	return "ac" if ac_zone == 0 else "ac%d" % (ac_zone + 1)


func _ac_save() -> void:
	var cf := ConfigFile.new()
	cf.load(_ac_cfg())
	for k in ["ac_on", "ac_mode", "ac_set", "ac_fan", "ac_swing"]:
		cf.set_value(_ac_sec(), k, get(k))
	cf.save(_ac_cfg())


func _ac_load() -> void:
	var cf := ConfigFile.new()
	var sec := _ac_sec()
	if cf.load(_ac_cfg()) != OK or not cf.has_section(sec):
		return
	ac_on = bool(cf.get_value(sec, "ac_on", false))
	ac_mode = clampi(int(cf.get_value(sec, "ac_mode", 0)), 0, 3)
	ac_set = clampi(int(cf.get_value(sec, "ac_set", 24)), 18, 30)
	ac_fan = clampi(int(cf.get_value(sec, "ac_fan", 1)), 0, 3)
	ac_swing = bool(cf.get_value(sec, "ac_swing", true))
	ac_used = true


## Air coming off the four louvres while it runs, tinted by the mode, and its soft hum.
func _ac_airflow(ac: Vector3) -> void:
	var outs: Array = []
	for i in 4:
		var a := i * PI / 2.0
		outs.append([ac + Vector3(sin(a), 0, cos(a)) * 0.34 + Vector3(0, 2.675, 0), a, 0.22])
	_ac_jets(outs, ac + Vector3(0, 2.7, 0))


## outs: [where, which way (yaw), half its width]
func _ac_jets(outs: Array, snd: Vector3) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 32
	gt.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = gt
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	q.material = m
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.25, Color(1, 1, 1, 0.22))
	for o in outs:
		var p := CPUParticles3D.new()
		p.position = o[0]
		p.rotation.y = o[1]
		p.mesh = q
		p.amount = 10
		p.lifetime = 1.6
		p.emitting = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(o[2], 0.004, 0.01)
		p.direction = Vector3(0, -0.7, 1)
		p.spread = 10.0
		p.gravity = Vector3.ZERO
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.6
		p.color_ramp = fade
		add_child(p)
		_ac_air.append(p)
	if _ac_snd != null:
		return
	_ac_snd = AudioStreamPlayer3D.new()
	_ac_snd.position = snd
	_ac_snd.bus = "Env"
	_ac_snd.unit_size = 2.5
	_ac_snd.max_distance = 14.0
	if Sfx.streams.has("air"):
		_ac_snd.stream = Sfx.streams["air"]
	add_child(_ac_snd)


func _ac_flow() -> void:
	var fe := ac_fan_now()
	for e in _ac_air:
		var p := e as CPUParticles3D
		p.emitting = ac_on
		p.color = AC_AIR[ac_mode]
		p.initial_velocity_min = 0.25 + fe * 0.12
		p.initial_velocity_max = 0.4 + fe * 0.15
	if _ac_snd == null or _ac_snd.stream == null:
		return
	if ac_on:
		_ac_snd.volume_db = -20.0 + fe * 3.0
		if not _ac_snd.playing:
			_ac_snd.play()
	elif _ac_snd.playing:
		_ac_snd.stop()


## Screen lines that change by themselves: humidity, fan, room temperature, swing, timer, 희망 온도 도달.
func _ac_status() -> void:
	if not _ac_l.has("hum"):
		return
	(_ac_l.hum as Label3D).visible = ac_on
	(_ac_l.hum as Label3D).text = "습도 %d%%" % roundi(ac_hum)
	(_ac_l.fan as Label3D).text = "바람 " + ["약", "중", "강", "자동"][ac_fan]
	(_ac_l.cur_v as Label3D).text = "%.1f°" % snappedf(ac_room, 0.5)
	var tl: Label3D = _ac_l.tmr
	tl.visible = ac_on and ac_off_at > 0.0
	if tl.visible:
		var m := ceili(maxf(ac_off_at - Time.get_unix_time_from_system(), 0.0) / 60.0)
		tl.text = "예약 %d:%02d" % [int(m / 60.0), m % 60]
	(_ac_l.swing as Label3D).visible = ac_on and ac_swing
	(_ac_l.reach as Label3D).visible = ac_on and ((ac_mode == 0 and ac_room <= ac_set + 0.25) or (ac_mode == 1 and ac_room >= ac_set - 0.25))


func _ac_show() -> void:
	var sc := Color("#f2f7fb") if ac_on else Color("#c9ced2")
	_ac_scr.albedo_color = sc
	_ac_scr.emission = sc
	_ac_scr.emission_energy_multiplier = 0.35 if ac_on else 0.05
	for k in ["set_t", "set_v", "fan"]:
		(_ac_l[k] as Label3D).visible = ac_on
	for i in 4:
		var l: Label3D = _ac_l.modes[i]
		l.visible = ac_on
		l.modulate = Color.WHITE if i == ac_mode else Color("#25282c")
	_ac_hi.visible = ac_on
	_ac_hi.position.x = -0.036 + ac_mode * 0.024
	(_ac_l.off as Label3D).visible = not ac_on
	(_ac_l.set_v as Label3D).text = "%d°" % ac_set
	var lc: Color = AC_LED[ac_mode] if ac_on else Color("#2a2c2f")
	ac_led.albedo_color = lc
	ac_led.emission = lc
	ac_led.emission_energy_multiplier = 1.6 if ac_on else 0.0
	_ac_pwr.emission_energy_multiplier = 1.4 if ac_on else 0.0
	_ac_pwr.albedo_color = Color("#3ad06a") if ac_on else Color("#2a2c2f")
	_ac_flow()
	_ac_status()


## Every quarter second: the room warms or cools toward what the air conditioner is set to,
## or back toward what the weather outside makes it.
func _ac_tick() -> void:
	if ac_on and ac_off_at > 0.0 and Time.get_unix_time_from_system() >= ac_off_at:
		ac_on = false
		ac_off_at = 0.0
		ac_timer = 0
		_ac_save()
		_ac_show()
		ac_note.emit("예약한 시간이 되어 에어컨이 꺼졌어요")
	var base := _ac_base()
	if not ac_used:
		ac_room = base
	else:
		var goal := base
		var rate := 0.004
		if ac_on:
			rate = 0.03 + ac_fan_now() * 0.015
			match ac_mode:
				0:
					goal = minf(base, ac_set)
				1:
					goal = maxf(base, ac_set)
				3:
					goal = minf(base, ac_set + 1.0)
					rate *= 0.4
				_:
					rate = 0.004
		ac_room = move_toward(ac_room, goal, rate)
	var hb := 72.0 if Wx.has(weather, "wet") else (62.0 if Wx.has(weather, "white") or weather == "fog" else 55.0)
	var hg := hb
	if ac_on:
		match ac_mode:
			0:
				hg = hb - 8.0
			1:
				hg = hb - 6.0
			3:
				hg = 42.0
	ac_hum = move_toward(ac_hum, hg, 0.05 if ac_on else 0.01)
	if ac_fan == 3 and ac_on:
		_ac_flow()
	_ac_status()


## A cylinder from a to b.
func _rod(a: Vector3, b: Vector3, r: float, m: Material, seg := 10) -> void:
	var d := b - a
	var n := Node3D.new()
	n.position = a
	n.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	add_child(n)
	Mk.cyl(n, r, d.length(), Vector3(0, d.length() / 2.0, 0), m, Vector3.ZERO, -1.0, seg)


## Yellow mop bucket on casters, grey water inside, a press wringer with its lever on one half.
func _mop_bucket(c: Vector3, dark: Material) -> void:
	var yel := Mk.mat(Color("#e8b623"), 0.45)
	var grey := Mk.mat(Color("#5b6066"), 0.5, 0.3)
	Mk.box(self, Vector3(0.38, 0.02, 0.28), c + Vector3(0, 0.05, 0), yel)
	for sz in [-0.134, 0.134]:
		Mk.box(self, Vector3(0.38, 0.26, 0.012), c + Vector3(0, 0.17, sz), yel)
	for sx in [-0.184, 0.184]:
		Mk.box(self, Vector3(0.012, 0.26, 0.256), c + Vector3(sx, 0.17, 0), yel)
	for sz in [-0.14, 0.14]:
		Mk.box(self, Vector3(0.4, 0.02, 0.022), c + Vector3(0, 0.305, sz), yel)
	for sx in [-0.19, 0.19]:
		Mk.box(self, Vector3(0.022, 0.02, 0.3), c + Vector3(sx, 0.305, 0), yel)
	Mk.box(self, Vector3(0.356, 0.004, 0.256), c + Vector3(0, 0.21, 0), Mk.mat(Color("#6b6656"), 0.12))
	for sx in [-0.15, 0.15]:
		for sz in [-0.1, 0.1]:
			Mk.box(self, Vector3(0.03, 0.02, 0.03), c + Vector3(sx, 0.03, sz), dark)
			Mk.cyl(self, 0.02, 0.014, c + Vector3(sx, 0.02, sz), dark, Vector3(0, 0, 90), -1.0, 12)
	for sz in [-0.1, 0.1]:
		Mk.box(self, Vector3(0.17, 0.14, 0.012), c + Vector3(0.09, 0.37, sz), grey)
	Mk.box(self, Vector3(0.17, 0.012, 0.21), c + Vector3(0.09, 0.32, 0), grey)
	Mk.box(self, Vector3(0.012, 0.13, 0.19), c + Vector3(0.17, 0.38, 0), grey)
	Mk.box(self, Vector3(0.012, 0.11, 0.18), c + Vector3(0.04, 0.37, 0), Mk.mat(Color("#7b8187"), 0.5, 0.3))
	_rod(c + Vector3(0.17, 0.4, 0), c + Vector3(0.02, 1.0, 0), 0.011, grey)
	_rod(c + Vector3(0.05, 0.88, 0), c + Vector3(0.02, 1.0, 0), 0.017, Mk.mat(Color("#1c1d20"), 0.7))


## A string mop leaning on the wall: its head spread on the floor, a clamp, an aluminium handle with a grip.
func _mop(bottom: Vector3, top: Vector3, in_bucket := false) -> void:
	var blue := Mk.mat(Color("#2f6fb0"), 0.5)
	_rod(bottom, top, 0.012, Mk.mat(Color("#a3a8ae"), 0.35, 0.7))
	_rod(top - (top - bottom).normalized() * 0.13, top, 0.0145, blue)
	Mk.sph(self, 0.0145, top, blue, Vector3.ONE, 10)
	_rod(bottom - (top - bottom).normalized() * 0.03, bottom + (top - bottom).normalized() * 0.04, 0.03, blue, 14)
	var strand := Mk.fabric(Color("#ddd8cc"))
	var strand2 := Mk.fabric(Color("#c6bfb0"))
	var mr := RandomNumberGenerator.new()
	mr.seed = 5
	if in_bucket:
		# wet strands hanging straight down from the clamp into the water
		for i in 22:
			var a := TAU * i / 22.0 + mr.randf_range(-0.12, 0.12)
			var d := Vector3(cos(a) * 0.32, -0.95, sin(a) * 0.32).normalized()
			var s0 := bottom + Vector3(cos(a), -0.02, sin(a)) * 0.022
			_rod(s0, s0 + d * mr.randf_range(0.11, 0.14), 0.012, strand if i % 3 else strand2, 6)
		return
	# strands falling from the clamp, then a loose heap of them on the floor, crossing each other
	for i in 18:
		var a := TAU * i / 18.0 + mr.randf_range(-0.12, 0.12)
		var d := Vector3(cos(a) * 0.75, -0.66, sin(a) * 0.75).normalized()
		var s0 := Vector3(bottom.x, 0.07, bottom.z) + Vector3(cos(a), 0, sin(a)) * 0.022
		_rod(s0, s0 + d * mr.randf_range(0.08, 0.1), 0.013, strand if i % 3 else strand2, 6)
	for i in 40:
		var a := mr.randf_range(0.0, TAU)
		var r0 := mr.randf_range(0.03, 0.1)
		var s0 := Vector3(bottom.x + cos(a) * r0, 0.012 + mr.randf_range(0.0, 0.03), bottom.z + sin(a) * r0)
		var b := a + mr.randf_range(-0.9, 0.9)
		var s1 := s0 + Vector3(cos(b), 0, sin(b)) * mr.randf_range(0.1, 0.2)
		s1.y = 0.012
		_rod(s0, s1, 0.012, strand if i % 3 else strand2, 6)
	Mk.sph(self, 0.085, Vector3(bottom.x, 0.03, bottom.z), strand, Vector3(1, 0.5, 1), 14)


## A day backpack leaning on the wall, front to the room: rounded top, front pocket with zips,
## side bottle pockets, grab handle, padded straps behind, a leather patch.
func _backpack(p: Vector3) -> void:
	var bp := Node3D.new()
	bp.position = p
	bp.rotation_degrees = Vector3(6, 4, 0)
	add_child(bp)
	var bag := Mk.fabric(Color("#2c323c"))
	var bag2 := Mk.fabric(Color("#363d49"))
	var base := Mk.fabric(Color("#1b1e23"))
	var zip := Mk.mat(Color("#121316"), 0.6)
	var pull := Mk.mat(Color("#8d9096"), 0.35, 0.6)
	Mk.box(bp, Vector3(0.3, 0.4, 0.16), Vector3(0, 0.24, 0), bag)
	Mk.cyl(bp, 0.08, 0.3, Vector3(0, 0.44, 0), bag, Vector3(0, 0, 90), -1.0, 20)
	Mk.box(bp, Vector3(0.304, 0.05, 0.164), Vector3(0, 0.025, 0), base)
	Mk.box(bp, Vector3(0.24, 0.17, 0.05), Vector3(0, 0.14, -0.1), bag2)
	Mk.cyl(bp, 0.025, 0.24, Vector3(0, 0.225, -0.1), bag2, Vector3(0, 0, 90), -1.0, 14)
	Mk.box(bp, Vector3(0.22, 0.005, 0.004), Vector3(0, 0.215, -0.1255), zip)
	for zx in [-0.05, 0.07]:
		Mk.box(bp, Vector3(0.008, 0.028, 0.004), Vector3(zx, 0.199, -0.129), pull)
	for zx in [-0.1, 0.1]:
		Mk.box(bp, Vector3(0.008, 0.03, 0.004), Vector3(zx, 0.497, -0.064), pull, Vector3(-40, 0, 0))
	for sd in [-1.0, 1.0]:
		Mk.box(bp, Vector3(0.03, 0.13, 0.11), Vector3(sd * 0.162, 0.115, 0), Mk.fabric(Color("#23272e")))
		Mk.box(bp, Vector3(0.055, 0.36, 0.022), Vector3(sd * 0.075, 0.27, 0.09), base, Vector3(-4, 0, 0))
		Mk.box(bp, Vector3(0.03, 0.02, 0.01), Vector3(sd * 0.1, 0.08, 0.098), pull)
		Mk.box(bp, Vector3(0.012, 0.02, 0.012), Vector3(sd * 0.035, 0.522, 0.02), base)
	Mk.cyl(bp, 0.008, 0.08, Vector3(0, 0.535, 0.02), base, Vector3(0, 0, 90), -1.0, 8)
	Mk.box(bp, Vector3(0.05, 0.03, 0.004), Vector3(0, 0.33, -0.081), Mk.mat(Color("#7a5a3c"), 0.7))


## A powder fire extinguisher on a floor stand: body with its label band, valve, carry handle and lever,
## safety pin, pressure gauge, hose down the side to a nozzle; a red sign on the wall above.
func _extinguisher(fe: Vector3, sign_at := Vector3(-4.547, 1.3, NAN), sign_yaw := 90.0) -> void:
	var red := Mk.mat(Color("#c8323d"), 0.3, 0.1)
	var blk := Mk.mat(Color("#18191c"), 0.6)
	var chr := Mk.chrome()
	Mk.box(self, Vector3(0.2, 0.03, 0.2), fe + Vector3(0, 0.015, 0), Mk.mat(Color("#9b2a31"), 0.5, 0.3))
	Mk.box(self, Vector3(0.012, 0.22, 0.16), fe + Vector3(-0.094, 0.14, 0), Mk.mat(Color("#9b2a31"), 0.5, 0.3))
	Mk.cyl(self, 0.077, 0.025, fe + Vector3(0, 0.0425, 0), Mk.mat(Color("#3a3c40"), 0.6), Vector3.ZERO, -1.0, 24)
	Mk.cyl(self, 0.075, 0.4, fe + Vector3(0, 0.255, 0), red, Vector3.ZERO, -1.0, 24)
	Mk.sph(self, 0.075, fe + Vector3(0, 0.455, 0), red, Vector3(1, 0.42, 1), 20)
	Mk.cyl(self, 0.0768, 0.15, fe + Vector3(0, 0.27, 0), Mk.mat(Color("#f3ead6"), 0.6), Vector3.ZERO, -1.0, 24)
	for t in [["소화기", 48, 0.3, Color("#c8323d")], ["ABC 분말", 32, 0.268, Color("#2b2723")], ["3.3kg", 30, 0.243, Color("#2b2723")]]:
		var l := Mk.label(self, str(t[0]), fe + Vector3(0.0775, float(t[2]), 0), int(t[1]), t[3], Mk.dot_b, 0.0005)
		l.rotation_degrees.y = 90.0
		l.shaded = true
	Mk.cyl(self, 0.024, 0.04, fe + Vector3(0, 0.495, 0), Mk.mat(Color("#b8923f"), 0.3, 0.8), Vector3.ZERO, -1.0, 16)
	Mk.cyl(self, 0.026, 0.045, fe + Vector3(0, 0.535, 0), chr, Vector3.ZERO, -1.0, 16)
	Mk.cyl(self, 0.01, 0.04, fe + Vector3(0, 0.53, -0.03), chr, Vector3(90, 0, 0), -1.0, 10)
	Mk.box(self, Vector3(0.13, 0.01, 0.03), fe + Vector3(0.045, 0.562, 0), blk, Vector3(0, 0, -6))
	Mk.box(self, Vector3(0.13, 0.01, 0.028), fe + Vector3(0.045, 0.592, 0), blk, Vector3(0, 0, 10))
	Mk.cyl(self, 0.011, 0.003, fe + Vector3(0.012, 0.577, 0.034), chr, Vector3(90, 0, 0), -1.0, 14)
	Mk.box(self, Vector3(0.003, 0.003, 0.04), fe + Vector3(0.012, 0.577, 0.014), chr)
	Mk.box(self, Vector3(0.015, 0.02, 0.002), fe + Vector3(0.012, 0.56, 0.037), Mk.mat(Color("#f2c230"), 0.5))
	Mk.cyl(self, 0.017, 0.008, fe + Vector3(0.03, 0.535, 0.022), chr, Vector3(0, 0, 90), -1.0, 18)
	Mk.cyl(self, 0.014, 0.002, fe + Vector3(0.0345, 0.535, 0.022), Mk.mat(Color("#fbfaf6"), 0.4), Vector3(0, 0, 90), -1.0, 18)
	Mk.box(self, Vector3(0.001, 0.005, 0.012), fe + Vector3(0.036, 0.541, 0.022), Mk.mat(Color("#3a9a4a"), 0.5))
	Mk.box(self, Vector3(0.001, 0.011, 0.0015), fe + Vector3(0.0365, 0.536, 0.024), blk, Vector3(30, 0, 0))
	_rod(fe + Vector3(0, 0.53, -0.048), fe + Vector3(0, 0.47, -0.09), 0.009, blk)
	_rod(fe + Vector3(0, 0.47, -0.09), fe + Vector3(0, 0.2, -0.09), 0.009, blk)
	Mk.cyl(self, 0.012, 0.06, fe + Vector3(0, 0.17, -0.09), blk, Vector3.ZERO, 0.016, 12)
	Mk.box(self, Vector3(0.022, 0.012, 0.014), fe + Vector3(0, 0.36, -0.082), blk)
	# 1.18.0: the sign goes on the wall next to it (it used to land on the 1층 left wall for every extinguisher)
	var sg := Node3D.new()
	sg.position = Vector3(sign_at.x, sign_at.y, fe.z) if is_nan(sign_at.z) else sign_at
	sg.rotation_degrees.y = sign_yaw
	add_child(sg)
	Mk.box(sg, Vector3(0.3, 0.13, 0.006), Vector3.ZERO, red)
	Mk.label(sg, "소화기", Vector3(0, 0, 0.0035), 72, Color("#fbfaf6"), Mk.dot_b, 0.0007)


## 1.14.3: a round ceiling diffuser after a real one: a neck down from the duct, a wide bell with a rolled
## lip, two cones nested inside it and a small dished plate in the middle, dark showing between the rings.
## at: the middle of the bell's lower edge; s: 1 = 42 cm across; neck: how far the neck goes up from there.
static func vent_round(p: Node3D, at: Vector3, s: float, neck: float, collar: Material) -> void:
	var white := Mk.mat(Color("#f3f3f0"), 0.45)
	var gap := Mk.mat(Color("#1d1f22"), 0.9)
	var v := Node3D.new()
	v.position = at
	p.add_child(v)
	var shells := [
		[Vector2(0.084, 0.056), Vector2(0.14, 0.032), Vector2(0.198, 0.002), Vector2(0.206, 0.0), Vector2(0.211, 0.004), Vector2(0.209, 0.01), Vector2(0.15, 0.04), Vector2(0.09, 0.068)],
		[Vector2(0.094, 0.034), Vector2(0.15, 0.004), Vector2(0.156, 0.003), Vector2(0.158, 0.008), Vector2(0.1, 0.04), Vector2(0.094, 0.034)],
		[Vector2(0.05, 0.028), Vector2(0.1, 0.001), Vector2(0.106, 0.0), Vector2(0.108, 0.005), Vector2(0.056, 0.034), Vector2(0.05, 0.028)],
		[Vector2(0.0, 0.0), Vector2(0.04, -0.001), Vector2(0.056, 0.001), Vector2(0.06, 0.006), Vector2(0.04, 0.014), Vector2(0.0, 0.018)],
	]
	for sh in shells:
		var prof: Array = []
		for q in sh:
			prof.append((q as Vector2) * s)
		Mk.part(v, Goods.lathe(prof, 40), Vector3.ZERO, white)
	# the dark throat, four thin spokes that carry the rings, the screw in the middle
	Mk.cyl(v, 0.083 * s, 0.004, Vector3(0, 0.054 * s, 0), gap, Vector3.ZERO, -1.0, 28)
	for k in 2:
		Mk.box(v, Vector3(0.21 * s, 0.004, 0.006), Vector3(0, 0.026 * s, 0), white, Vector3(0, 45.0 + k * 90.0, 0))
	Mk.cyl(v, 0.006 * s, 0.003, Vector3(0, -0.001, 0), Mk.mat(Color("#b9bec4"), 0.3, 0.7), Vector3.ZERO, -1.0, 10)
	# the neck, with a bead round it, and the flange where it meets the duct
	var n0 := 0.056 * s
	Mk.cyl(v, 0.09 * s, neck - n0, Vector3(0, (neck + n0) / 2.0, 0), collar, Vector3.ZERO, -1.0, 28)
	Mk.cyl(v, 0.095 * s, 0.008, Vector3(0, n0 + (neck - n0) * 0.45, 0), collar, Vector3.ZERO, -1.0, 28)
	Mk.cyl(v, 0.11 * s, 0.012, Vector3(0, neck - 0.006, 0), collar, Vector3.ZERO, -1.0, 28)


## A rounded square, w across, corner radius r, in (x, y).
static func round_square(w: float, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var h := w / 2.0 - r
	for c in 4:
		var mid := Vector2([1.0, -1.0, -1.0, 1.0][c], [1.0, 1.0, -1.0, -1.0][c]) * h
		for k in 9:
			var t := c * PI / 2.0 + k * PI / 16.0
			out.append(mid + Vector2(cos(t), sin(t)) * r)
	return out


## 1.14.3: a square exhaust vent in a ceiling, after a real one: a white frame with round corners and a soft
## edge, a dark slot all the way round, and the plain inner panel hung a little lower on four pegs.
## at: on the ceiling's face; w: how wide.
static func vent_square(p: Node3D, at: Vector3, w: float) -> void:
	var white := Mk.mat(Color("#f3f3f0"), 0.4)
	var dark := Mk.mat(Color("#1d1f22"), 0.9)
	var v := Node3D.new()
	v.position = at
	p.add_child(v)
	var flat := Vector3(90, 0, 0)
	var r := w * 0.12
	# the frame in three thin steps, each a little smaller: the edge reads round
	Mk.part(v, Goods.extrude(round_square(w, r), 0.008), Vector3(0, -0.004, 0), white, flat)
	Mk.part(v, Goods.extrude(round_square(w - 0.006, r - 0.003), 0.014), Vector3(0, -0.007, 0), white, flat)
	Mk.part(v, Goods.extrude(round_square(w - 0.018, r - 0.009), 0.016), Vector3(0, -0.009, 0), white, flat)
	# the dark opening, the pegs, the panel (two steps)
	var o := w * 0.78
	Mk.part(v, Goods.extrude(round_square(o, r * 0.8), 0.002), Vector3(0, -0.018, 0), dark, flat)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Mk.cyl(v, 0.005, 0.014, Vector3(sx * o * 0.3, -0.025, sz * o * 0.3), dark, Vector3.ZERO, -1.0, 8)
	var q := w * 0.7
	Mk.part(v, Goods.extrude(round_square(q, r * 0.7), 0.008), Vector3(0, -0.036, 0), white, flat)
	Mk.part(v, Goods.extrude(round_square(q - 0.008, r * 0.7 - 0.004), 0.003), Vector3(0, -0.0415, 0), white, flat)


## 내 방 window: the wall opening lined, a PVC frame with two sliding sashes, an insect screen,
## inside and outside sills, and outside a block wall, a street light and the buildings across the alley.
func _room_window(wz: float) -> void:
	var wf := Mk.mat(Color("#f2f0ea"), 0.5)
	var pvc := Mk.mat(Color("#f6f5f1"), 0.4)
	var glass := Mk.glass(Color(0.7, 0.8, 0.95, 0.1))
	Mk.box(self, Vector3(0.1, 0.012, 1.0), Vector3(3.05, 2.094, wz), wf)
	for sz in [-0.494, 0.494]:
		Mk.box(self, Vector3(0.1, 0.883, 0.012), Vector3(3.05, 1.6465, wz + sz), wf)
	Mk.box(self, Vector3(0.17, 0.03, 1.12), Vector3(3.015, 1.19, wz), wf)
	Mk.box(self, Vector3(0.07, 0.04, 0.976), Vector3(3.06, 2.068, wz), pvc)
	Mk.box(self, Vector3(0.07, 0.04, 0.976), Vector3(3.06, 1.225, wz), pvc)
	for sz in [-0.468, 0.468]:
		Mk.box(self, Vector3(0.07, 0.803, 0.04), Vector3(3.06, 1.6465, wz + sz), pvc)
	for k in 2:
		var sash := Node3D.new()
		sash.position = Vector3(3.04 if k == 0 else 3.075, 1.6465, wz + (0.213 if k == 0 else -0.213))
		add_child(sash)
		for ey in [-0.384, 0.384]:
			Mk.box(sash, Vector3(0.025, 0.035, 0.47), Vector3(0, ey, 0), pvc)
		for ez in [-0.2175, 0.2175]:
			Mk.box(sash, Vector3(0.025, 0.733, 0.035), Vector3(0, 0, ez), pvc)
		Mk.box(sash, Vector3(0.005, 0.735, 0.402), Vector3.ZERO, glass)
	Mk.box(self, Vector3(0.012, 0.025, 0.05), Vector3(3.022, 1.62, wz - 0.005), Mk.chrome())
	Mk.box(self, Vector3(0.01, 0.12, 0.014), Vector3(3.023, 1.6465, wz + 0.42), Mk.chrome())
	var sg := Mk.mat(Color("#7d8288"), 0.5, 0.4)
	var sc := wz + 0.213
	Mk.box(self, Vector3(0.003, 0.79, 0.46), Vector3(3.092, 1.6465, sc), Mk.glass(Color(0.16, 0.18, 0.2, 0.35)))
	for ey in [1.258, 2.035]:
		Mk.box(self, Vector3(0.006, 0.02, 0.47), Vector3(3.092, ey, sc), sg)
	for ez in [-0.225, 0.225]:
		Mk.box(self, Vector3(0.006, 0.79, 0.02), Vector3(3.092, 1.6465, sc + ez), sg)
	Mk.box(self, Vector3(0.09, 0.02, 1.1), Vector3(3.145, 1.19, wz), Mk.mat(Color("#8b8f94"), 0.4, 0.6))
	# outside: the alley floor, the neighbour's block wall, a street light, buildings, the sky and the moon
	Mk.box(self, Vector3(6.0, 0.02, 6.55), Vector3(6.1, -0.01, -4.575), Mk.mat(Color("#2b2d31"), 0.9))
	Mk.box(self, Vector3(0.15, 1.45, 3.45), Vector3(4.3, 0.725, -4.625), Mk.mat(Color("#55585c"), 0.95))
	Mk.box(self, Vector3(0.2, 0.05, 3.45), Vector3(4.3, 1.475, -4.625), Mk.mat(Color("#6a6d70"), 0.9))
	Mk.cyl(self, 0.04, 3.4, Vector3(4.6, 1.7, wz - 1.4), Mk.mat(Color("#3c3f44"), 0.5, 0.4), Vector3.ZERO, -1.0, 10)
	Mk.box(self, Vector3(0.5, 0.04, 0.08), Vector3(4.4, 3.4, wz - 1.4), Mk.mat(Color("#3c3f44"), 0.5, 0.4))
	Mk.box(self, Vector3(0.2, 0.02, 0.1), Vector3(4.25, 3.375, wz - 1.4), Mk.glow(Color("#ffe1b0"), 2.0))
	var sky := Mk.glow(Color("#141d33"), 0.35)
	Mk.box(self, Vector3(0.02, 9.0, 9.75), Vector3(9.5, 2.5, -6.125), sky)
	Mk.sph(self, 0.25, Vector3(9.4, 4.2, wz - 1.6), Mk.glow(Color("#fff3cf"), 2.0), Vector3(0.2, 1, 1), 16)
	var bmat := Mk.mat(Color("#22262e"), 0.9)
	var frame := Mk.mat(Color("#8e9297"), 0.5, 0.3)
	var dglass := Mk.mat(Color("#121822"), 0.15, 0.4)
	var grille := Mk.mat(Color("#2a2c30"), 0.5, 0.5)
	var unit := Mk.mat(Color("#d4d4cf"), 0.6)
	var plant := Mk.mat(Color("#3f6b3a"), 0.8)
	var wv := Node3D.new()
	add_child(wv)
	var lit := [Mk.glow(Color("#ffd9a0"), 0.9), Mk.glow(Color("#ffd9a0"), 1.3), Mk.glow(Color("#d6e4ff"), 1.0)]
	var brng := RandomNumberGenerator.new()
	brng.seed = 21
	# (1.14.3: the first one ends at z -1.5, behind 골목 슈퍼's eating room)
	for b in [[5.0, -1.95, 0.9, 4.0], [5.4, -3.1, 1.6, 3.2], [5.1, -4.6, 1.5, 5.0], [7.0, -2.5, 2.2, 6.5]]:
		var bx: float = b[0]
		var bz: float = b[1]
		var bw: float = b[2]
		var bh: float = b[3]
		Mk.box(self, Vector3(1.4, bh, bw), Vector3(bx + 0.7, bh / 2.0, bz), bmat)
		var fl := 0.7
		while fl < bh - 0.35:
			var cz := bz - bw / 2.0 + 0.3
			while cz < bz + bw / 2.0 - 0.2:
				# a framed window, lit or dark; some with a grille, an outdoor unit or a flower box
				Mk.box(wv, Vector3(0.02, 0.32, 0.36), Vector3(bx - 0.008, fl, cz), frame)
				Mk.box(wv, Vector3(0.012, 0.27, 0.3), Vector3(bx - 0.02, fl, cz), lit[brng.randi() % 3] if brng.randf() < 0.42 else dglass)
				Mk.box(wv, Vector3(0.016, 0.27, 0.014), Vector3(bx - 0.024, fl, cz), frame)
				Mk.box(wv, Vector3(0.06, 0.02, 0.38), Vector3(bx - 0.03, fl - 0.17, cz), frame)
				var wr := brng.randf()
				if wr < 0.3:
					for gz in 5:
						Mk.box(wv, Vector3(0.01, 0.3, 0.01), Vector3(bx - 0.05, fl, cz - 0.14 + gz * 0.07), grille)
					for gy in [-0.1, 0.1]:
						Mk.box(wv, Vector3(0.01, 0.012, 0.32), Vector3(bx - 0.05, fl + gy, cz), grille)
				elif wr < 0.45:
					Mk.box(wv, Vector3(0.18, 0.17, 0.24), Vector3(bx - 0.1, fl - 0.31, cz), unit)
					Mk.cyl(wv, 0.06, 0.006, Vector3(bx - 0.192, fl - 0.31, cz + 0.035), grille, Vector3(0, 0, 90), -1.0, 14)
					Mk.box(wv, Vector3(0.16, 0.012, 0.012), Vector3(bx - 0.09, fl - 0.4, cz - 0.09), grille)
				elif wr < 0.55:
					Mk.box(wv, Vector3(0.1, 0.08, 0.32), Vector3(bx - 0.06, fl - 0.21, cz), grille)
					for k in 4:
						Mk.sph(wv, 0.045, Vector3(bx - 0.06, fl - 0.15, cz - 0.12 + k * 0.08), plant, Vector3(1, 0.8, 1), 8)
				cz += 0.45
			fl += 0.75
	_window_view(wz, wv)
	Mk.merge(wv)


## 판벽 한 줄. at은 벽 안쪽 면 위의 점이고, 회전 ry로 그 점의 +z가 방 안을 본다. 판은 로컬 x a..b:
## 칠한 판(0.9 m), 둥근 머리 가로대, 윗선 있는 걸레받이, 그 사이 액자 몰딩
func _wainscot(par: Node3D, at: Vector3, ry: float, a: float, b: float, paint: Material) -> void:
	var pv := Node3D.new()
	pv.position = at
	pv.rotation_degrees.y = ry
	par.add_child(pv)
	var L := b - a
	var cx := (a + b) / 2.0
	Mk.box(pv, Vector3(L, 0.9, 0.012), Vector3(cx, 0.45, 0.006), paint)
	Mk.box(pv, Vector3(L, 0.04, 0.022), Vector3(cx, 0.9, 0.011), paint)
	Mk.cyl(pv, 0.013, L, Vector3(cx, 0.93, 0.02), paint, Vector3(0, 0, 90), -1.0, 10)
	Mk.box(pv, Vector3(L, 0.12, 0.02), Vector3(cx, 0.06, 0.022), paint)
	Mk.box(pv, Vector3(L, 0.012, 0.026), Vector3(cx, 0.126, 0.019), paint)
	var n := maxi(1, int(round(L / 0.62)))
	var fw := (L - 0.1 - (n - 1) * 0.08) / n
	for i in n:
		var x0 := a + 0.05 + i * (fw + 0.08)
		var x1 := x0 + fw
		for fy in [0.24, 0.8]:
			Mk.box(pv, Vector3(fw, 0.018, 0.008), Vector3((x0 + x1) / 2.0, fy, 0.016), paint)
		for fx in [x0 + 0.009, x1 - 0.009]:
			Mk.box(pv, Vector3(0.018, 0.542, 0.008), Vector3(fx, 0.52, 0.016), paint)


## 침대 (오른쪽 구석, 창 밑). 매트리스 윗면 0.5에 침대 위 인형이 앉는다.
## 벽에 붙인 천 머리판(세로 홈 여섯 줄 + 호두나무 띠), 바닥에서 띄운 천 받침, 이불과 접힌 끝, 베개 둘, 발치 덮개
func _room_bed(rm: Node3D, bx: float, wood: Material, boucle: Material, linen: Material, velvet: Material) -> void:
	var bz := -2.99
	Mk.box(rm, Vector3(1.09, 1.08, 0.026), Vector3(2.445, 0.84, -3.953), wood)
	for k in 6:
		Mk.soft(rm, Vector3(0.172, 0.98, 0.055), Vector3(1.92 + 0.088 + k * 0.1767, 0.85, -3.9125), boucle, 0.03, Vector3.ZERO, 0.012)
	Mk.box(rm, Vector3(1.11, 0.03, 0.086), Vector3(2.445, 1.395, -3.923), wood)
	Mk.box(rm, Vector3(0.9, 0.09, 1.7), Vector3(bx, 0.045, bz), Mk.mat(Color("#2a2622"), 0.8))
	Mk.soft(rm, Vector3(1.06, 0.24, 1.88), Vector3(bx, 0.21, bz), boucle, 0.03)
	Mk.soft(rm, Vector3(1.0, 0.17, 1.82), Vector3(bx, 0.415, bz), linen, 0.05)
	var duvet := Mk.fabric(Color("#f0ebe1"))
	Mk.soft(rm, Vector3(1.08, 0.06, 1.24), Vector3(bx, 0.53, -2.67), duvet, 0.03, Vector3.ZERO, 0.025)
	Mk.soft(rm, Vector3(0.03, 0.22, 1.24), Vector3(bx - 0.54, 0.43, -2.67), duvet, 0.015)
	Mk.soft(rm, Vector3(1.08, 0.22, 0.03), Vector3(bx, 0.43, -2.05), duvet, 0.015)
	Mk.cyl(rm, 0.045, 1.06, Vector3(bx, 0.55, -3.29), duvet, Vector3(0, 0, 90), -1.0, 18)
	Mk.soft(rm, Vector3(1.04, 0.015, 0.13), Vector3(bx, 0.582, -3.22), linen, 0.007)
	for sd in [-1.0, 1.0]:
		Mk.part(rm, Mk.pillow_mesh(0.47, 0.32, 0.14), Vector3(bx + sd * 0.25, 0.6, -3.74), linen, Vector3(-72, 0, 0))
	# 발치 덮개: 침대를 가로질러 왼쪽으로 늘어진다
	var runner := Mk.fabric(Color("#8f5d47"))
	Mk.soft(rm, Vector3(1.1, 0.02, 0.36), Vector3(bx, 0.575, -2.32), runner, 0.01)
	Mk.soft(rm, Vector3(0.02, 0.2, 0.36), Vector3(bx - 0.555, 0.48, -2.32), runner, 0.008)


## 협탁 (침대 왼쪽): 가는 청동 다리, 호두나무 서랍 두 칸, 대리석 상판, 도자기 등, 책 두 권
func _room_nightstand(rm: Node3D, wood: Material, stone: Material, bronze: Material) -> void:
	var nx := 1.705
	var nz := -3.77
	for sx in [-0.15, 0.15]:
		for sz in [-0.16, 0.16]:
			Mk.cyl(rm, 0.011, 0.12, Vector3(nx + sx, 0.06, nz + sz), bronze, Vector3.ZERO, 0.008, 10)
	Mk.box(rm, Vector3(0.35, 0.36, 0.38), Vector3(nx, 0.3, nz), wood)
	for dy in [0.21, 0.39]:
		Mk.box(rm, Vector3(0.33, 0.165, 0.012), Vector3(nx, dy, nz + 0.196), wood)
		Mk.box(rm, Vector3(0.09, 0.01, 0.012), Vector3(nx, dy + 0.03, nz + 0.208), bronze)
	Mk.box(rm, Vector3(0.33, 0.006, 0.004), Vector3(nx, 0.3, nz + 0.2), Mk.mat(Color("#2a2622"), 0.8))
	Mk.box(rm, Vector3(0.37, 0.025, 0.4), Vector3(nx, 0.4925, nz), stone)
	var ceramic := Mk.mat(Color("#e6dfd2"), 0.35)
	Mk.sph(rm, 0.07, Vector3(nx + 0.02, 0.6, nz - 0.03), ceramic, Vector3(1, 1.25, 1), 20)
	Mk.cyl(rm, 0.012, 0.06, Vector3(nx + 0.02, 0.72, nz - 0.03), bronze, Vector3.ZERO, -1.0, 10)
	Mk.cyl(rm, 0.095, 0.16, Vector3(nx + 0.02, 0.83, nz - 0.03), lamp_mat, Vector3.ZERO, 0.125, 28)
	Mk.box(rm, Vector3(0.15, 0.025, 0.11), Vector3(nx - 0.08, 0.518, nz + 0.1), Mk.mat(Color("#3d4a5c"), 0.7), Vector3(0, 12, 0))
	Mk.box(rm, Vector3(0.13, 0.02, 0.1), Vector3(nx - 0.08, 0.54, nz + 0.1), Mk.mat(Color("#d9cbb0"), 0.7), Vector3(0, 4, 0))


## 장식장 (뒷벽 왼쪽): 아래는 세로 홈 호두나무 문 네 짝 + 대리석 상판, 위는 천 뒤판 진열장에 유리 선반 둘.
## 선반 밑과 위판 밑에 숨은 줄 조명. 위판 앞에 '내 방' 이름판
func _room_cabinet(rm: Node3D, wood: Material, stone: Material, bronze: Material, dark: Material) -> void:
	Mk.box(rm, Vector3(1.32, 0.07, 0.38), Vector3(0.82, 0.035, -3.78), dark)
	Mk.box(rm, Vector3(1.36, 0.68, 0.42), Vector3(0.82, 0.41, -3.76), wood)
	for d in 4:
		var dx := 0.315 + d * 0.34
		Mk.box(rm, Vector3(0.334, 0.64, 0.014), Vector3(dx, 0.41, -3.543), wood)
		for r in 11:
			Mk.cyl(rm, 0.011, 0.6, Vector3(dx - 0.15 + r * 0.03, 0.41, -3.538), wood, Vector3.ZERO, -1.0, 8)
		var px := dx + (0.145 if d % 2 == 0 else -0.145)
		Mk.box(rm, Vector3(0.012, 0.2, 0.012), Vector3(px, 0.58, -3.512), bronze)
		for py in [0.5, 0.66]:
			Mk.cyl(rm, 0.004, 0.02, Vector3(px, py, -3.523), bronze, Vector3(90, 0, 0), -1.0, 6)
	Mk.box(rm, Vector3(1.38, 0.03, 0.44), Vector3(0.82, 0.765, -3.76), stone)
	for sx in [0.1525, 1.4875]:
		Mk.box(rm, Vector3(0.025, 1.44, 0.3), Vector3(sx, 1.5, -3.82), wood)
	# 뒤판: 짙은 나무에 세로 홈 (인형이 앞에서 도드라진다)
	Mk.box(rm, Vector3(1.31, 1.44, 0.012), Vector3(0.82, 1.5, -3.962), _surf("wood", 0.8, 0.5, "wood_n", 0.5, "", Color("#5a3d2b")))
	for k in 15:
		Mk.box(rm, Vector3(0.004, 1.44, 0.002), Vector3(0.26 + k * 0.08, 1.5, -3.955), dark)
	Mk.box(rm, Vector3(1.36, 0.035, 0.3), Vector3(0.82, 2.2375, -3.82), wood)
	Mk.box(rm, Vector3(1.28, 0.008, 0.02), Vector3(0.82, 2.216, -3.72), lamp_mat)
	var glass := Mk.glass(Color(0.85, 0.92, 0.95, 0.22))
	for gy in [1.255, 1.735]:
		Mk.box(rm, Vector3(1.31, 0.01, 0.266), Vector3(0.82, gy, -3.821), glass)
		Mk.box(rm, Vector3(1.31, 0.012, 0.006), Vector3(0.82, gy, -3.689), bronze)
		Mk.box(rm, Vector3(1.26, 0.005, 0.012), Vector3(0.82, gy - 0.009, -3.705), lamp_mat)
		for sx in [0.17, 1.47]:
			Mk.box(rm, Vector3(0.012, 0.012, 0.24), Vector3(sx, gy - 0.011, -3.83), bronze)
	Mk.box(rm, Vector3(0.22, 0.04, 0.004), Vector3(0.82, 2.2375, -3.668), bronze)
	_text(self, "내 방", Vector3(0.82, 2.2375, -3.6655), 90, Color("#2b2117"), Mk.font_b, 0.0005)


## 벨벳 2인 소파 (왼쪽 벽, 방 안을 본다): 청동 다리, 받침, 팔걸이, 세로 홈 등받이, 방석 둘, 한쪽 팔걸이에 담요.
## 방석 위(0.44)에 큰 인형 셋이 앉는다
func _room_sofa(rm: Node3D, at: Vector3, velvet: Material, bronze: Material) -> void:
	var s := Node3D.new()
	s.position = at
	s.rotation_degrees.y = 90.0
	rm.add_child(s)
	for lx in [-0.58, 0.58]:
		for lz in [0.12, 0.76]:
			Mk.cyl(s, 0.018, 0.1, Vector3(lx, 0.05, lz), bronze, Vector3.ZERO, 0.011, 10)
	Mk.soft(s, Vector3(1.3, 0.2, 0.8), Vector3(0, 0.2, 0.44), velvet, 0.04)
	for lx in [-0.58, 0.58]:
		Mk.soft(s, Vector3(0.14, 0.32, 0.8), Vector3(lx, 0.44, 0.44), velvet, 0.06, Vector3.ZERO, 0.01)
	Mk.soft(s, Vector3(1.3, 0.46, 0.2), Vector3(0, 0.53, 0.14), velvet, 0.06)
	for k in 5:
		Mk.soft(s, Vector3(0.2, 0.4, 0.06), Vector3(-0.4 + k * 0.2, 0.54, 0.255), velvet, 0.03, Vector3(-6, 0, 0), 0.015)
	for sx in [-0.255, 0.255]:
		Mk.soft(s, Vector3(0.5, 0.13, 0.56), Vector3(sx, 0.365, 0.56), velvet, 0.04, Vector3.ZERO, 0.02)
	# 팔걸이에 걸친 담요: 위는 두툼하게 접히고 양쪽으로 늘어진다
	var knit := Mk.fabric(Color("#cdbd9f"))
	Mk.soft(s, Vector3(0.17, 0.035, 0.3), Vector3(0.58, 0.615, 0.5), knit, 0.016, Vector3.ZERO, 0.01)
	Mk.soft(s, Vector3(0.025, 0.24, 0.3), Vector3(0.665, 0.5, 0.5), knit, 0.012, Vector3(0, 0, -4), 0.006)
	Mk.soft(s, Vector3(0.025, 0.14, 0.3), Vector3(0.497, 0.55, 0.5), knit, 0.012, Vector3(0, 0, 6), 0.006)


## 둥근 낮은 탁자 (소파 앞): 대리석 상판, 청동 기둥과 받침, 책 두 권과 작은 꽃병
func _room_table(rm: Node3D, at: Vector3, stone: Material, bronze: Material) -> void:
	Mk.cyl(rm, 0.16, 0.02, at + Vector3(0, 0.01, 0), bronze, Vector3.ZERO, -1.0, 32)
	Mk.cyl(rm, 0.035, 0.36, at + Vector3(0, 0.2, 0), bronze, Vector3.ZERO, 0.05, 16)
	Mk.cyl(rm, 0.2, 0.025, at + Vector3(0, 0.3925, 0), stone, Vector3.ZERO, -1.0, 40)
	Mk.box(rm, Vector3(0.2, 0.03, 0.15), at + Vector3(-0.03, 0.42, 0.05), Mk.mat(Color("#e9e2d4"), 0.7), Vector3(0, 18, 0))
	Mk.box(rm, Vector3(0.17, 0.025, 0.13), at + Vector3(-0.03, 0.4475, 0.05), Mk.mat(Color("#55685e"), 0.7), Vector3(0, 8, 0))
	Mk.cyl(rm, 0.03, 0.12, at + Vector3(0.08, 0.465, -0.07), Mk.mat(Color("#f1ede5"), 0.3), Vector3.ZERO, 0.04, 16)
	var stem := Mk.mat(Color("#7d8b5f"), 0.8)
	for k in 3:
		var tip := at + Vector3(0.08 + (k - 1) * 0.03, 0.66 + k * 0.02, -0.07 + (k % 2) * 0.02)
		Mk.tube(rm, [at + Vector3(0.08, 0.5, -0.07), tip], 0.002, stem)
		Mk.sph(rm, 0.018, tip, Mk.mat(Color("#e8d9b5"), 0.9), Vector3(0.7, 1.6, 0.7), 8)


## 책상 (앞벽, 창 쪽): 호두나무 상판과 서랍 두 칸, 가는 청동 다리, 가죽 받침, 닫힌 노트북, 꽂은 책과 책 받침,
## 청동 팔 등, 꽃병. 위 벽에 떠 있는 선반(화분 · 액자 · 탁상시계). 천 의자는 밀어 넣었다
func _room_desk(rm: Node3D, wood: Material, bronze: Material, boucle: Material) -> void:
	var dx := 2.45
	var dz := -1.475
	Mk.box(rm, Vector3(1.0, 0.03, 0.5), Vector3(dx, 0.745, dz), wood)
	Mk.box(rm, Vector3(0.94, 0.09, 0.46), Vector3(dx, 0.68, dz), wood)
	for sd in [-1.0, 1.0]:
		Mk.box(rm, Vector3(0.44, 0.075, 0.01), Vector3(dx + sd * 0.235, 0.68, dz - 0.235), wood)
		Mk.sph(rm, 0.011, Vector3(dx + sd * 0.235, 0.68, dz - 0.245), bronze, Vector3.ONE, 10)
	for sx in [-0.47, 0.47]:
		for sz in [-0.22, 0.22]:
			Mk.box(rm, Vector3(0.024, 0.635, 0.024), Vector3(dx + sx, 0.3175, dz + sz), bronze)
	Mk.box(rm, Vector3(0.56, 0.004, 0.29), Vector3(dx - 0.05, 0.762, dz - 0.055), Mk.mat(Color("#4a3427"), 0.6))
	Mk.box(rm, Vector3(0.32, 0.014, 0.22), Vector3(dx - 0.05, 0.771, dz - 0.04), Mk.mat(Color("#b7babe"), 0.35, 0.6))
	# 꽂은 책 (왼쪽 뒤), 청동 책 받침
	var bcols := [Color("#3d4a5c"), Color("#d9cbb0"), Color("#8f5d47"), Color("#55685e"), Color("#efe9dd"), Color("#2b2723")]
	var bx := 2.0
	for i in 6:
		var th := 0.024 + (i % 3) * 0.008
		var bh := 0.19 + ((i * 7) % 4) * 0.02
		Mk.box(rm, Vector3(th, bh, 0.15), Vector3(bx + th / 2.0, 0.76 + bh / 2.0, -1.31), Mk.mat(bcols[i], 0.7))
		bx += th + 0.002
	Mk.box(rm, Vector3(0.004, 0.14, 0.12), Vector3(bx + 0.004, 0.83, -1.31), bronze)
	Mk.box(rm, Vector3(0.06, 0.004, 0.12), Vector3(bx - 0.02, 0.762, -1.31), bronze)
	# 청동 팔 등 (오른쪽)
	var lx := dx + 0.37
	var lz := -1.32
	Mk.cyl(rm, 0.07, 0.02, Vector3(lx, 0.77, lz), bronze, Vector3.ZERO, -1.0, 28)
	var j1 := Vector3(lx, 1.12, lz + 0.02)
	var j2 := Vector3(lx - 0.18, 1.08, lz - 0.1)
	Mk.tube(rm, [Vector3(lx, 0.78, lz), j1], 0.008, bronze)
	Mk.tube(rm, [j1, j2], 0.008, bronze)
	Mk.sph(rm, 0.014, j1, bronze, Vector3.ONE, 10)
	Mk.cyl(rm, 0.025, 0.09, j2 + Vector3(0, -0.035, 0), bronze, Vector3(-15, 0, 0), 0.065, 24)
	Mk.sph(rm, 0.022, j2 + Vector3(0, -0.075, -0.01), lamp_mat, Vector3(1, 0.5, 1), 10)
	# 꽃병
	Mk.cyl(rm, 0.04, 0.18, Vector3(dx + 0.16, 0.85, -1.29), Mk.mat(Color("#d9d0c1"), 0.3), Vector3.ZERO, 0.05, 18)
	var stem := Mk.mat(Color("#a39270"), 0.8)
	for k in 5:
		var tip := Vector3(dx + 0.16 + (k - 2) * 0.035, 1.18 + (k % 3) * 0.04, -1.29 + ((k % 2) - 0.5) * 0.04)
		Mk.tube(rm, [Vector3(dx + 0.16, 0.92, -1.29), tip], 0.0025, stem)
		Mk.sph(rm, 0.02, tip + Vector3(0, 0.05, 0), Mk.mat(Color("#ebe2cf"), 0.95), Vector3(0.7, 2.4, 0.7), 8)
	# 떠 있는 선반
	Mk.box(rm, Vector3(0.9, 0.035, 0.22), Vector3(dx, 1.4, -1.31), wood)
	Mk.cyl(rm, 0.055, 0.1, Vector3(dx - 0.3, 1.468, -1.31), Mk.mat(Color("#efe9dd"), 0.4), Vector3.ZERO, 0.045, 16)
	var leaf := Mk.mat(Color("#4f6f4a"), 0.75)
	for k in 7:
		var a := TAU * k / 7.0
		Mk.sph(rm, 0.04, Vector3(dx - 0.3 + cos(a) * 0.05, 1.54 + (k % 3) * 0.02, -1.31 + sin(a) * 0.05), leaf, Vector3(1, 0.7, 1), 8)
	for k in 3:
		Mk.sph(rm, 0.03, Vector3(dx - 0.36 + k * 0.05, 1.44 - k * 0.06, -1.24), leaf, Vector3(0.8, 1.2, 0.6), 8)
	Mk.box(rm, Vector3(0.16, 0.2, 0.015), Vector3(dx, 1.52, -1.36), Mk.mat(Color("#2b2723"), 0.5), Vector3(-6, 0, 0))
	Mk.box(rm, Vector3(0.13, 0.17, 0.003), Vector3(dx, 1.52, -1.3505), Mk.mat(Color("#c9b79a"), 0.8), Vector3(-6, 0, 0))
	Mk.cyl(rm, 0.06, 0.03, Vector3(dx + 0.28, 1.478, -1.3), bronze, Vector3(90, 0, 0), -1.0, 28)
	Mk.cyl(rm, 0.052, 0.004, Vector3(dx + 0.28, 1.478, -1.2835), Mk.mat(Color("#f7f4ec"), 0.6), Vector3(90, 0, 0), -1.0, 28)
	Mk.box(rm, Vector3(0.003, 0.038, 0.002), Vector3(dx + 0.28, 1.492, -1.281), Mk.mat(Color("#2b2723"), 0.5))
	Mk.box(rm, Vector3(0.028, 0.003, 0.002), Vector3(dx + 0.292, 1.478, -1.281), Mk.mat(Color("#2b2723"), 0.5))
	# 천 의자: 청동 다리, 둥근 방석, 굽은 등받이 (책상 밑으로 밀어 넣었다)
	var cx := dx - 0.05
	var cz := -1.79
	for sx in [-0.19, 0.19]:
		for sz in [-0.17, 0.17]:
			Mk.cyl(rm, 0.014, 0.42, Vector3(cx + sx, 0.21, cz + sz), bronze, Vector3.ZERO, 0.01, 10)
	Mk.soft(rm, Vector3(0.46, 0.08, 0.42), Vector3(cx, 0.46, cz), boucle, 0.035, Vector3.ZERO, 0.015)
	Mk.soft(rm, Vector3(0.46, 0.3, 0.05), Vector3(cx, 0.72, cz - 0.2), boucle, 0.025, Vector3(-8, 0, 0), 0.01)
	for sx in [-0.19, 0.19]:
		Mk.cyl(rm, 0.012, 0.3, Vector3(cx + sx, 0.6, cz - 0.19), bronze, Vector3(-8, 0, 0), -1.0, 8)


## 액자에 처음 걸린 그림: 엷은 하늘, 해, 겹친 산 네 줄 (그려서 만든다)
func _room_art() -> ImageTexture:
	var w := 300
	var h := 200
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var sun := Color("#d39a64")
	var hills := [Color("#bcc4ae"), Color("#86998a"), Color("#557066"), Color("#33494a")]
	for y in h:
		for x in w:
			var u := float(x) / w
			var v := float(y) / h
			var c := Color("#ebe2d0").lerp(Color("#f4ece0"), v)
			if Vector2(u - 0.68, (v - 0.34) * h / w).length() < 0.085:
				c = sun
			for k in 4:
				var top := 0.44 + k * 0.12 + 0.06 * sin(u * (3.1 + k * 1.4) + k * 1.9) + 0.025 * sin(u * 11.0 + k * 2.3)
				if v > top:
					c = hills[k]
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Hangs a photo in the 내 방 frame; an empty path brings the print back.
func show_room_photo(path: String) -> void:
	var tex: Texture2D = null
	if path != "" and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			if img.get_width() > 1024:
				img.resize(1024, maxi(1, int(1024.0 * img.get_height() / img.get_width())), Image.INTERPOLATE_BILINEAR)
			tex = ImageTexture.create_from_image(img)
	room_print.visible = tex == null
	room_photo.visible = tex != null
	if tex == null:
		return
	var a := float(tex.get_width()) / float(tex.get_height())
	var w := 0.6
	var h := w / a
	if h > 0.4:
		h = 0.4
		w = h * a
	(room_photo.mesh as QuadMesh).size = Vector2(w, h)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.5
	room_photo.material_override = m


func _tick_clock() -> void:
	if clock_l == null:
		return
	var t := Time.get_datetime_dict_from_system()
	clock_l.text = "%02d:%02d:%02d" % [int(t.hour), int(t.minute), int(t.second)]
	clock_d.text = "%d.%02d (%s)" % [int(t.month), int(t.day), WEEK[int(t.weekday)]]


## The front of the shop as seen from the street: tiles, a lit sign, an awning, a lamp, a drinks machine.
func _facade_front() -> void:
	var ttex := Mk.tiles(Color("#4a4440"), Color("#423c38"), Color("#2c2826"), 128)
	for t in [[Vector3(6.05, 3.2, 0.02), Vector3(-1.625, 1.6, 4.565)], [Vector3(2.55, 3.2, 0.02), Vector3(3.675, 1.6, 4.565)], [Vector3(1.0, 1.0, 0.02), Vector3(1.9, 2.7, 4.565)]]:
		var sz: Vector3 = t[0]
		Mk.box(self, sz, t[1], Mk.tex_mat(ttex, 0.8, Vector3(16.0 * sz.x / 4.2, 8.0 * sz.y / 3.2, 1)))
	Mk.box(self, Vector3(9.6, 0.12, 0.04), Vector3(0.15, 0.06, 4.58), Mk.mat(Color("#2a2624"), 0.8))
	# lit sign board
	Mk.box(self, Vector3(2.6, 0.52, 0.16), Vector3(0.9, 2.78, 4.65), Mk.mat(Color("#2a2c31"), 0.5))
	Mk.box(self, Vector3(2.5, 0.42, 0.01), Vector3(0.9, 2.78, 4.732), Mk.glow(Color("#fff3df"), 1.3))
	var sg := Mk.label(self, "골목 뽑기방", Vector3(0.9, 2.78, 4.74), 220, Color("#c8323d"), Mk.font_pen, 0.0012)
	sg.shaded = false
	for i in 7:
		var col := Color("#c8323d") if i % 2 == 0 else Color("#f4f1ea")
		var st := Mk.box(self, Vector3(1.2 / 7.0, 0.02, 0.62), Vector3(1.39 + (i + 0.5) * 1.2 / 7.0, 2.34, 4.86), Mk.mat(col, 0.7), Vector3(28, 0, 0))
		st.name = "Awning%d" % i
	Mk.box(self, Vector3(1.24, 0.07, 0.03), Vector3(1.9, 2.19, 5.13), Mk.mat(Color("#c8323d"), 0.7))
	# wall lamp beside the door
	Mk.box(self, Vector3(0.1, 0.16, 0.08), Vector3(2.65, 2.05, 4.61), Mk.mat(Color("#2a2c31"), 0.5))
	Mk.box(self, Vector3(0.07, 0.11, 0.01), Vector3(2.65, 2.05, 4.652), lamp_glow("street", Color("#ffd9a0"), 2.6))
	night_lights.append([_light(Vector3(2.65, 2.0, 4.85), 2.6, 0.7, Color(1.0, 0.85, 0.62)), 0.7])
	lamp_add("street", night_lights[-1][0])
	# opening-hours note, the drinks machine and the air-conditioner outdoor unit (1.13)
	_notice()
	_svend()
	_outdoor_unit()
	# a pair of recycling bins between the outdoor unit and the 슈퍼 (1.14.3)
	var rb := Node3D.new()
	rb.position = Vector3(4.15, 0.08, 4.6)
	add_child(rb)
	Vendor.bins(self, rb, 0.44, 1.02, 0.4, true)
	_block(Vector3(0.92, 1.1, 0.42), Vector3(4.15, 0.6, 4.8))
	# (1.19.0: they lay across the white line and the painted word, half a millimetre apart)
	for p in [Vector3(1.6, 0.0, 6.75), Vector3(4.3, 0.0, 7.5), Vector3(0.5, 0.0, 7.45)]:
		var pd := Mk.cyl(self, 0.6, 0.004, p + Vector3(0, 0.002, 0), Mk.mat(Color("#0d1016"), 0.02, 0.6), Vector3.ZERO, -1.0, 28)
		pd.scale = Vector3(1.4, 1, 0.7)
		puddles.append(pd)


# --- coins on the floor -----------------------------------------------------------------------

func spawn_floor_coin() -> void:
	var free: Array = []
	for i in COIN_SPOTS.size():
		var used := false
		for fc in floor_coins:
			if int(fc[1]) == i:
				used = true
		if not used:
			free.append(i)
	if free.is_empty():
		return
	var i: int = free[randi() % free.size()]
	var gold := randf() < 0.18
	var n := Node3D.new()
	n.position = (COIN_SPOTS[i] as Vector3) + Vector3(randf_range(-0.15, 0.15), 0.004, randf_range(-0.15, 0.15))
	add_child(n)
	var glint := Mk.sph(n, 0.008, Vector3(0.006, 0.012, 0.004), Mk.glow(Color("#fff6d8"), 4.0), Vector3.ONE, 6)
	glint.name = "Glint"
	n.move_child(glint, 0)
	var face := Mk.mat(Color("#e2b84a") if gold else Color("#d3d6db"), 0.3, 0.7)
	Mk.cyl(n, 0.016, 0.004, Vector3.ZERO, face, Vector3(3, 0, 2), -1.0, 20)
	Mk.cyl(n, 0.011, 0.0045, Vector3.ZERO, Mk.mat(Color("#9a7a2a") if gold else Color("#9a9da3"), 0.4, 0.6), Vector3(3, 0, 2), -1.0, 16)
	floor_coins.append([n, i, Save.FLOOR_GOLD if gold else Save.FLOOR_SILVER])


## The coin at p, if one is close enough to pick up: returns its value (0 if none).
func pick_floor_coin(p: Vector3) -> int:
	for fc in floor_coins:
		var n: Node3D = fc[0]
		if Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length() < 0.42:
			floor_coins.erase(fc)
			n.queue_free()
			return int(fc[2])
	return 0


## The rest of the shop's building above it, and the buildings on either side.
func _neighbours() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	# the shop's own building: two floors of flats above the sign (1.14.3: brown brick, real windows, a
	# band between the floors, the coping, a yellow gas pipe, two outdoor units on brackets between windows)
	var up := Node3D.new()
	add_child(up)
	var conc := Mk.mat(Color("#8d8880"), 0.85)
	# 1.22: 벽 · 띠 · 지붕돌은 옆 두 건물(세탁소 x -4.65, 슈퍼 x 4.95) 사이에서 끝난다. 전에는 5~10 cm 더 나가서
	# 검은 띠의 끝이 슈퍼의 벽돌 속에 박혀 보였다
	Mk.box(up, Vector3(9.6, 3.4, 0.25), Vector3(0.15, 4.9, 4.68), Mk.tex_mat(_wall_tex("brick_b"), 0.9, Vector3(9.6, 3.4, 1)))
	Mk.box(up, Vector3(9.6, 0.12, 0.39), Vector3(0.15, 3.24, 4.755), Mk.mat(Color("#2a2624"), 0.8))
	Mk.box(up, Vector3(9.6, 0.1, 0.06), Vector3(0.15, 4.86, 4.835), conc)
	Mk.box(up, Vector3(9.6, 0.16, 0.33), Vector3(0.15, 6.68, 4.725), conc)
	Mk.cyl(up, 0.016, 9.2, Vector3(0.15, 3.42, 4.86), Mk.mat(Color("#e2b326"), 0.45, 0.2), Vector3(0, 0, 90), -1.0, 8)
	Mk.cyl(up, 0.016, 3.1, Vector3(-4.5, 4.97, 4.86), Mk.mat(Color("#e2b326"), 0.45, 0.2), Vector3.ZERO, -1.0, 8)
	var wxs := [-3.6, -1.6, 0.4, 2.4, 4.2]
	for i in 5:
		for j in 2:
			var roll := rng.randf()
			_win(up, Vector3(wxs[i], [4.05, 5.65][j], 4.805), 1.0, 0.95, 1.0, {
				"lit": 1 if roll < 0.4 else (2 if roll < 0.5 else 0), "curtain": rng.randf() < 0.6,
				"grille": j == 0 and i % 2 == 0, "ac": j == 1 and (i == 0 or i == 2), "ac_dx": 1.0, "ac_dy": -0.1,
				"trim": Mk.mat(Color("#cfc8b8"), 0.7), "seed": 700 + i * 10 + j})
	Mk.merge(up)
	# left: a shop already closed for the night (shutter down)
	# (1.14.3: open now, see _laundromat: the wall over the glass front, stone piers either side, the lit sign)
	Mk.box(self, Vector3(3.6, 4.3, 0.3), Vector3(-6.45, 4.45, 4.7), Mk.tex_mat(_wall_tex("render"), 0.85, Vector3(2.4, 2.9, 1)))
	for px in [-8.1, -4.8]:
		Mk.box(self, Vector3(0.3, 2.21, 0.3), Vector3(px, 1.195, 4.7), Mk.mat(Color("#55524d"), 0.75))
	Mk.box(self, Vector3(3.2, 0.45, 0.12), Vector3(-6.45, 2.55, 4.9), Mk.mat(Color("#1f2a3a"), 0.6))
	Mk.box(self, Vector3(3.1, 0.37, 0.006), Vector3(-6.45, 2.55, 4.962), Mk.glow(Color("#2f6fd0"), 0.9))
	var sl := Mk.label(self, "골목 세탁소", Vector3(-6.92, 2.55, 4.968), 250, Color("#f7fafc"), Mk.font_sign, 0.0011)
	sl.shaded = false
	Mk.box(self, Vector3(0.008, 0.24, 0.003), Vector3(-6.12, 2.55, 4.9665), Mk.glow(Color("#bcd4f5"), 0.9))
	var s2 := Mk.label(self, "셀프 빨래방\n24시간", Vector3(-5.52, 2.55, 4.968), 108, Color("#ffe58a"), Mk.font_sign, 0.0011)
	s2.shaded = false
	s2.line_spacing = -12.0
	for wy in [4.2, 5.6]:
		_win(self, Vector3(-6.45, wy, 4.85), 1.2, 0.95, 1.0, {"lit": 1 if wy < 5.0 else 0, "curtain": true, "grille": wy < 5.0, "seed": 811 + int(wy)})
	# right: 골목 슈퍼, open late
	_super()
	_laundromat()
	for wy in [4.2, 5.6]:
		_win(self, Vector3(6.95, wy, 4.85), 1.4, 0.95, 1.0, {"lit": 1 if wy < 5.0 else 0, "curtain": true, "ac": wy > 5.0, "ac_dx": 1.25, "ac_dy": -0.1, "seed": 822 + int(wy)})


# --- 1.13: the alley's things made over -------------------------------------------------------

const SVEND_AT := Vector3(-0.95, 0, 4.98)
## (1.19.0: 8.85 → 8.53, so that the one who cooks fits between the counter and the shutter; 1.23: up on the
## far pavement, everything 1.8 m back and 8 cm up)
const CART_AT := Vector3(0.4, 0.08, 10.33)
## 1.15: stools you really sit down on: where the seat is (its top), which way you face, where you stand
## up again. Two at the 슈퍼 table, two at its window bar, one in the 세탁소, two at the 포장마차.
const SEATS0 := [
	[Vector3(7.71, 0.547, -0.06), PI, Vector3(7.71, 0, -0.42)], [Vector3(8.33, 0.547, -0.06), PI, Vector3(8.33, 0, -0.42)],
	[Vector3(5.7, 0.8, 4.08), PI, Vector3(5.7, 0, 3.68)], [Vector3(6.08, 0.8, 4.08), PI, Vector3(6.08, 0, 3.68)],
	[Vector3(-6.14, 0.53, 4.28), 0.0, Vector3(-6.14, 0, 3.86)],
	[Vector3(1.9, 0.54, 9.98), PI / 2.0, Vector3(1.95, 0.08, 9.43)], [Vector3(-1.1, 0.54, 9.83), -PI / 2.0, Vector3(-1.15, 0.08, 9.28)],
]
## 1.18: plus the 상황실 desks' chairs (ControlRoom._desks adds them while it builds)
static var SEATS: Array = SEATS0.duplicate()
## Sample drinks in the machine's window, bottom shelf first (the top shelf is the warm one).
const SVEND_ROWS := [
	["food_orange", "food_orange", "food_banana", "food_banana", "food_water", "food_water"],
	["food_cola", "food_cola", "food_cider", "food_cider", "food_ion", "food_ion"],
	["food_coffee", "food_coffee", "food_coffee", "food_corn", "food_corn", "food_corn"],
]
var _svend_can: MeshInstance3D
var _out_fan: Node3D
var _out_spd := 0.0
var _wall_cache := {}


## The opening-hours note taped to the wall by the door: the paper is cut to fit its two lines.
func _notice() -> void:
	Mk.load_fonts()
	var txt := "인형뽑기\n늦게까지 열어요"
	var px := 72
	var ps := 0.0006
	var tsz := Mk.font_b.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, px) * ps
	var w := tsz.x + 0.08
	var h := tsz.y + 0.06
	var n := Node3D.new()
	n.position = Vector3(0.35, 1.5, 4.578)
	n.rotation_degrees.z = 1.5
	add_child(n)
	Mk.box(n, Vector3(w, h, 0.003), Vector3.ZERO, Mk.mat(Color("#fbfaf6"), 0.95))
	_text(n, txt, Vector3(0, 0, 0.0025), px, Color("#24201c"), Mk.font_b, ps)
	var tape := Mk.mat(Color("#e6e0c8"), 0.6)
	for s in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.07, 0.024, 0.002), Vector3(s * (w / 2.0 - 0.012), h / 2.0 - 0.006, 0.0025), tape, Vector3(0, 0, -s * 35.0))


## The drinks machine by the door (1.13): a blue cabinet with a white door, three shelves of sample
## drinks behind glass with a price and a lit button under each (the top shelf is the warm one),
## coin and note slots with the return lever, the change cup, a lit panel, and the outlet with a
## smoked flap.
func _svend() -> void:
	var vm := Node3D.new()
	vm.position = SVEND_AT
	add_child(vm)
	var body := Mk.mat(Color("#2f62a3"), 0.45, 0.1)
	var door := Mk.mat(Color("#eef0f1"), 0.35, 0.1)
	var dark := Mk.mat(Color("#141619"), 0.6)
	var grey := Mk.mat(Color("#3a3d42"), 0.5, 0.3)
	var steel := Mk.mat(Color("#a7acb2"), 0.3, 0.75)
	var ink := Color("#3a3d42")
	var dz := 0.33
	# the cabinet, and the door round the window, the outlet and the control column
	Mk.soft(vm, Vector3(0.9, 1.83, 0.62), Vector3(0, 0.95, -0.05), body, 0.02)
	Mk.box(vm, Vector3(0.88, 0.07, 0.66), Vector3(0, 0.035, 0), dark)
	Mk.box(vm, Vector3(0.05, 1.74, 0.13), Vector3(-0.425, 0.96, dz), door)
	Mk.box(vm, Vector3(0.25, 1.74, 0.13), Vector3(0.325, 0.96, dz), door)
	Mk.box(vm, Vector3(0.6, 0.11, 0.13), Vector3(-0.1, 1.775, dz), door)
	Mk.box(vm, Vector3(0.6, 0.56, 0.13), Vector3(-0.1, 0.64, dz), door)
	Mk.box(vm, Vector3(0.6, 0.03, 0.13), Vector3(-0.1, 0.105, dz), door)
	for sx in [-0.38, 0.18]:
		Mk.box(vm, Vector3(0.04, 0.24, 0.13), Vector3(sx, 0.24, dz), door)
	# the window: a lit back, three shelves, a price strip with a lit button under every drink
	Mk.box(vm, Vector3(0.6, 0.8, 0.005), Vector3(-0.1, 1.32, 0.268), Mk.glow(Color("#eef4ff"), 0.6))
	var strip_w := Mk.mat(Color("#f6f6f2"), 0.5)
	var strip_r := Mk.mat(Color("#c8323d"), 0.5)
	var btn := Mk.glow(Color("#7fd0ff"), 1.4)
	var btn_r := Mk.glow(Color("#ff8a6a"), 1.4)
	for r in 3:
		var sy := 0.98 + r * 0.25
		Mk.box(vm, Vector3(0.6, 0.01, 0.12), Vector3(-0.1, sy - 0.005, 0.325), steel)
		Mk.box(vm, Vector3(0.6, 0.042, 0.006), Vector3(-0.1, sy - 0.03, 0.38), strip_r if r == 2 else strip_w)
		for c in 6:
			var x := -0.1 + (c - 2.5) * 0.095
			Mk.box(vm, Vector3(0.022, 0.014, 0.008), Vector3(x + 0.026, sy - 0.03, 0.385), btn_r if r == 2 else btn)
			_text(vm, "1코인", Vector3(x - 0.012, sy - 0.03, 0.3845), 30, Color("#f6f6f2") if r == 2 else Color("#1d2430"), Mk.dot_b, 0.0006, 0.0, false)
	_text(vm, "따뜻한 음료", Vector3(-0.1, 1.69, 0.3845), 34, Color("#c8323d"), Mk.font_b, 0.0006, 0.0, false)
	Mk.box(vm, Vector3(0.6, 0.8, 0.004), Vector3(-0.1, 1.32, 0.392), Mk.glass(Color(0.85, 0.92, 1.0, 0.08)))
	# the header and the lit panel under the window
	Mk.box(vm, Vector3(0.56, 0.075, 0.004), Vector3(-0.1, 1.775, 0.397), Mk.glow(Color("#3b78c4"), 1.0))
	_text(vm, "음  료", Vector3(-0.1, 1.775, 0.4), 70, Color("#f4f8ff"), Mk.font_b, 0.0007, 0.0, false)
	Mk.box(vm, Vector3(0.56, 0.4, 0.004), Vector3(-0.1, 0.65, 0.397), Mk.glow(Color("#4d9ee0"), 0.8))
	_text(vm, "시원한 음료", Vector3(-0.1, 0.72, 0.4), 100, Color.WHITE, Mk.font_b, 0.0007, 0.0, false)
	_text(vm, "따뜻한 캔커피도 있어요", Vector3(-0.1, 0.59, 0.4), 46, Color("#eaf4ff"), Mk.font_b, 0.0007, 0.0, false)
	for k in 5:
		Mk.sph(vm, 0.012 + k * 0.003, Vector3(-0.32 + k * 0.11, 0.5 + (k % 2) * 0.02, 0.399), Mk.glow(Color("#bfe2ff"), 1.0), Vector3(1, 1, 0.2), 10)
	# the outlet: a dark bay with a smoked flap hinged at the top
	Mk.box(vm, Vector3(0.52, 0.24, 0.005), Vector3(-0.1, 0.24, 0.268), dark)
	Mk.box(vm, Vector3(0.52, 0.006, 0.13), Vector3(-0.1, 0.123, dz), Mk.mat(Color("#25272b"), 0.9))
	Mk.box(vm, Vector3(0.52, 0.006, 0.13), Vector3(-0.1, 0.357, dz), grey)
	Mk.box(vm, Vector3(0.5, 0.2, 0.005), Vector3(-0.1, 0.25, 0.385), Mk.glass(Color(0.08, 0.08, 0.1, 0.6)), Vector3(-6, 0, 0))
	Mk.box(vm, Vector3(0.5, 0.02, 0.012), Vector3(-0.1, 0.348, 0.39), steel)
	_text(vm, "꺼내는 곳", Vector3(-0.1, 0.395, 0.398), 40, ink, Mk.font_b, 0.0007)
	# the control column: coins put in, the coin slot and return lever, the note slot, a how-to card,
	# the change cup, a sticker
	Mk.box(vm, Vector3(0.17, 0.06, 0.006), Vector3(0.325, 1.62, 0.398), dark)
	_text(vm, "0", Vector3(0.385, 1.62, 0.402), 70, Color("#6dff8a"), Mk.dot_b, 0.0006, 0.0, false)
	_text(vm, "넣은 코인", Vector3(0.3, 1.62, 0.402), 26, Color("#9adfa6"), Mk.font_b, 0.0006, 0.0, false)
	Mk.box(vm, Vector3(0.075, 0.11, 0.012), Vector3(0.27, 1.45, 0.401), steel)
	Mk.box(vm, Vector3(0.007, 0.045, 0.004), Vector3(0.27, 1.465, 0.408), dark)
	Mk.box(vm, Vector3(0.04, 0.024, 0.03), Vector3(0.385, 1.45, 0.41), steel)
	_text(vm, "동전", Vector3(0.27, 1.525, 0.399), 28, ink, Mk.font_b, 0.0006)
	_text(vm, "반환", Vector3(0.385, 1.525, 0.399), 28, ink, Mk.font_b, 0.0006)
	Mk.box(vm, Vector3(0.15, 0.12, 0.016), Vector3(0.325, 1.27, 0.403), Mk.mat(Color("#2a2c30"), 0.5))
	Mk.box(vm, Vector3(0.1, 0.007, 0.004), Vector3(0.325, 1.285, 0.412), Mk.glow(Color("#5cff8a"), 1.6))
	Mk.box(vm, Vector3(0.11, 0.02, 0.01), Vector3(0.325, 1.245, 0.412), dark)
	_text(vm, "지폐", Vector3(0.325, 1.355, 0.399), 28, ink, Mk.font_b, 0.0006)
	Mk.box(vm, Vector3(0.19, 0.12, 0.003), Vector3(0.325, 1.11, 0.397), Mk.mat(Color("#fbfaf4"), 0.8))
	_text(vm, "코인을 넣고\n버튼을 누르세요", Vector3(0.325, 1.11, 0.3995), 26, Color("#2b2f36"), Mk.font_b, 0.0006)
	Mk.box(vm, Vector3(0.12, 0.08, 0.008), Vector3(0.325, 0.62, 0.399), steel)
	Mk.box(vm, Vector3(0.09, 0.05, 0.01), Vector3(0.325, 0.615, 0.401), dark)
	_text(vm, "거스름돈", Vector3(0.325, 0.68, 0.399), 28, ink, Mk.font_b, 0.0006)
	Mk.box(vm, Vector3(0.19, 0.06, 0.003), Vector3(0.325, 0.4, 0.397), Mk.mat(Color("#ffd84a"), 0.7))
	_text(vm, "고장 나면\n가게 안에 알려 주세요", Vector3(0.325, 0.4, 0.3995), 22, Color("#2b2723"), Mk.font_b, 0.0006)
	Mk.merge(vm)
	# the sample drinks are the same little models as the 음식 도감's
	var sm := Node3D.new()
	sm.position = SVEND_AT
	add_child(sm)
	for r in 3:
		for c in 6:
			var mi := MeshInstance3D.new()
			mi.mesh = Food.mesh(str(SVEND_ROWS[r][c]))
			mi.position = Vector3(-0.1 + (c - 2.5) * 0.095, 0.98 + r * 0.25, 0.32)
			sm.add_child(mi)
	_light(Vector3(-0.95, 1.3, 5.6), 2.8, 0.6, Color("#cfe2ff"))
	_block(Vector3(0.92, 1.9, 0.76), Vector3(-0.95, 0.95, 4.98))
	_usable("svend", Vector3(0.9, 1.6, 0.1), Vector3(-0.95, 1.0, 5.42))


## A drink bought from the machine by the door drops into its outlet and lies there a moment.
func svend_drop(id: String) -> void:
	if _svend_can != null and is_instance_valid(_svend_can):
		_svend_can.queue_free()
	var mi := MeshInstance3D.new()
	mi.mesh = Food.mesh(id)
	mi.layers = 3
	mi.position = SVEND_AT + Vector3(-0.02, 0.34, 0.31)
	mi.rotation_degrees = Vector3(0, 8, 90)
	add_child(mi)
	_svend_can = mi
	var tw := create_tween()
	tw.tween_property(mi, "position:y", 0.163, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(mi, "rotation_degrees:y", -6.0, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(3.0)
	tw.tween_callback(mi.queue_free)


## The shop's air-conditioner outdoor unit on the pavement (1.13): an ivory case on a galvanised
## stand, a fan guard over a fan that turns while an air conditioner inside runs, a vented service
## side with its plate, fins down the side, taped pipes going up the wall into a sealed hole, and a
## drain hose onto the pavement.
func _outdoor_unit() -> void:
	var u := Node3D.new()
	u.position = Vector3(2.8, 0.08, 4.77)
	add_child(u)
	var s := Node3D.new()
	u.add_child(s)
	var shell := Mk.mat(Color("#e4e1d9"), 0.55, 0.05)
	var steel := Mk.mat(Color("#9096a0"), 0.4, 0.6)
	var black := Mk.mat(Color("#1b1c1f"), 0.6)
	for sx in [-0.3, 0.3]:
		Mk.box(s, Vector3(0.09, 0.012, 0.36), Vector3(sx, 0.006, 0), Mk.mat(Color("#26272a"), 0.9))
		Mk.box(s, Vector3(0.05, 0.1, 0.34), Vector3(sx, 0.062, 0), steel)
	Mk.soft(s, Vector3(0.78, 0.56, 0.28), Vector3(0, 0.39, 0), shell, 0.015)
	Mk.box(s, Vector3(0.8, 0.014, 0.3), Vector3(0, 0.675, 0), shell)
	# the fan guard: a dark hole, a raised rim, rings and spokes
	var fc := Vector3(-0.1, 0.39, 0.141)
	Mk.cyl(s, 0.215, 0.003, fc, Mk.mat(Color("#0b0c0e"), 0.9), Vector3(90, 0, 0), -1.0, 40)
	for rz in [0.012, 0.03]:
		var rim: Array = []
		for k in 40:
			rim.append(fc + Vector3(cos(k * TAU / 40.0) * 0.218, sin(k * TAU / 40.0) * 0.218, rz))
		Mk.tube(s, rim, 0.011, shell, true)
	for r in [0.055, 0.095, 0.135, 0.175, 0.21]:
		var ring: Array = []
		for k in 36:
			ring.append(fc + Vector3(cos(k * TAU / 36.0) * r, sin(k * TAU / 36.0) * r, 0.036))
		Mk.tube(s, ring, 0.0022, black, true)
	for k in 8:
		Mk.box(s, Vector3(0.0035, 0.42, 0.004), fc + Vector3(0, 0, 0.036), black, Vector3(0, 0, k * 22.5))
	Mk.cyl(s, 0.032, 0.006, fc + Vector3(0, 0, 0.038), black, Vector3(90, 0, 0), -1.0, 18)
	# service side: a seam, louvres, the name plate and a heat warning; fins down the left side
	Mk.box(s, Vector3(0.004, 0.5, 0.004), Vector3(0.14, 0.39, 0.141), Mk.mat(Color("#b9b5ab"), 0.6))
	for k in 7:
		Mk.box(s, Vector3(0.19, 0.01, 0.012), Vector3(0.265, 0.19 + k * 0.03, 0.142), Mk.mat(Color("#cfcbc2"), 0.6), Vector3(-30, 0, 0))
	Mk.box(s, Vector3(0.15, 0.06, 0.003), Vector3(0.265, 0.6, 0.141), Mk.mat(Color("#c9ccd0"), 0.3, 0.6))
	_text(u, "실외기", Vector3(0.265, 0.6, 0.1435), 40, Color("#4a4d52"), Mk.font_b, 0.0006)
	Mk.box(s, Vector3(0.09, 0.045, 0.003), Vector3(0.265, 0.48, 0.141), Mk.mat(Color("#f2c230"), 0.6))
	_text(u, "뜨거워요", Vector3(0.265, 0.48, 0.1435), 30, Color("#222222"), Mk.font_b, 0.0006)
	for k in 12:
		Mk.box(s, Vector3(0.003, 0.48, 0.004), Vector3(-0.3915, 0.39, -0.12 + k * 0.022), Mk.mat(Color("#8a8d90"), 0.5, 0.4))
	# refrigerant pipes in white tape up the wall into a sealed hole, the cable beside them
	var brass := Mk.mat(Color("#b8913a"), 0.35, 0.7)
	for k in 2:
		Mk.cyl(s, 0.012, 0.05, Vector3(0.415, 0.2 + k * 0.06, 0.06), brass, Vector3(0, 0, 90), -1.0, 12)
	Mk.tube(s, [Vector3(0.44, 0.23, 0.06), Vector3(0.5, 0.25, 0.03), Vector3(0.53, 0.36, -0.1), Vector3(0.53, 0.5, -0.16), Vector3(0.53, 1.62, -0.16), Vector3(0.53, 1.7, -0.18)], 0.028, Mk.mat(Color("#ebe8df"), 0.75))
	Mk.tube(s, [Vector3(0.44, 0.17, 0.03), Vector3(0.485, 0.2, 0.0), Vector3(0.485, 0.4, -0.13), Vector3(0.485, 1.62, -0.165)], 0.006, black)
	for y in [0.75, 1.15, 1.5]:
		Mk.box(s, Vector3(0.09, 0.025, 0.012), Vector3(0.525, y, -0.125), Mk.mat(Color("#d8d6cf"), 0.6))
	Mk.cyl(s, 0.06, 0.03, Vector3(0.53, 1.7, -0.18), Mk.mat(Color("#bdb8ae"), 0.95), Vector3(90, 0, 0), -1.0, 20)
	# the drain hose, and the wet patch where it drips
	Mk.tube(s, [Vector3(0.2, 0.12, 0.05), Vector3(0.24, 0.05, 0.13), Vector3(0.3, 0.012, 0.21), Vector3(0.42, 0.008, 0.3)], 0.009, Mk.mat(Color("#cfd2d0"), 0.6))
	Mk.cyl(s, 0.07, 0.002, Vector3(0.46, 0.001, 0.33), Mk.mat(Color("#2e3136"), 0.2, 0.2), Vector3.ZERO, -1.0, 18)
	Mk.merge(s)
	# the fan
	_out_fan = Node3D.new()
	_out_fan.position = fc + Vector3(0, 0, 0.012)
	u.add_child(_out_fan)
	var blade := Mk.mat(Color("#3c3f44"), 0.5, 0.1)
	Mk.cyl(_out_fan, 0.04, 0.026, Vector3.ZERO, blade, Vector3(90, 0, 0), -1.0, 20)
	for k in 3:
		var b := Node3D.new()
		b.rotation_degrees.z = k * 120.0
		_out_fan.add_child(b)
		Mk.soft(b, Vector3(0.15, 0.085, 0.006), Vector3(0.1, 0, 0), blade, 0.003, Vector3(24, 0, -8))
	Mk.merge(_out_fan)
	_block(Vector3(0.9, 0.72, 0.4), Vector3(2.82, 0.44, 4.78))


## Rising steam (the 오뎅 broth, the 순대 steamer): soft white puffs that grow and fade.
func _steam(at: Vector3, ext: Vector3, n := 12) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 32
	gt.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = gt
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	q.material = m
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color(1, 1, 1, 0.28))
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(1.0, 1.0))
	var p := CPUParticles3D.new()
	p.position = at
	p.mesh = q
	p.amount = n
	p.lifetime = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ext
	p.direction = Vector3(0, 1, 0)
	p.spread = 14.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.2
	p.gravity = Vector3(0.02, 0.04, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.7
	p.scale_amount_curve = grow
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


## 골목 포장마차 (1.13): a stainless cart on castors under an orange tarp on a pipe frame, the menu
## on its skirt, 오뎅 standing in two trays of broth (plain and red), a big 떡볶이 pan, a 순대
## steamer with a board of cut 순대, 튀김 on a raised rack, paper cups, soy sauce, a tin to put
## coins in, a hand-written menu, two bulbs, stools and the gas bottle. It faces the shop (-z).
func _cart() -> void:
	var ct := Node3D.new()
	ct.position = CART_AT
	ct.rotation_degrees.y = 180.0
	add_child(ct)
	var s := Node3D.new()
	ct.add_child(s)
	var rng := RandomNumberGenerator.new()
	rng.seed = 913
	var inox := Mk.mat(Color("#b8bcc0"), 0.28, 0.8)
	var inox_d := Mk.mat(Color("#8e9398"), 0.35, 0.75)
	var tarp := Mk.mat(Color("#e2662a"), 0.75)
	var tarp_d := Mk.mat(Color("#c4521f"), 0.8)
	var pipe := Mk.mat(Color("#9aa0a6"), 0.4, 0.6)
	var rubber := Mk.mat(Color("#1a1b1d"), 0.9)
	var cream := Mk.mat(Color("#f4efe4"), 0.6)
	# the cart: a body on four castors, a red skirt with the menu, the counter, a ledge in front
	for wx in [-0.85, 0.85]:
		for wz in [-0.22, 0.22]:
			Mk.cyl(s, 0.09, 0.05, Vector3(wx, 0.09, wz), rubber, Vector3(0, 0, 90), -1.0, 18)
			Mk.cyl(s, 0.045, 0.056, Vector3(wx, 0.09, wz), inox_d, Vector3(0, 0, 90), -1.0, 12)
			Mk.box(s, Vector3(0.07, 0.09, 0.04), Vector3(wx, 0.19, wz), inox_d)
	Mk.box(s, Vector3(2.2, 0.7, 0.62), Vector3(0, 0.57, 0), inox)
	Mk.box(s, Vector3(2.16, 0.52, 0.006), Vector3(0, 0.55, 0.313), Mk.mat(Color("#d8452a"), 0.55))
	for y in [0.27, 0.83]:
		Mk.box(s, Vector3(2.16, 0.035, 0.008), Vector3(0, y, 0.314), cream)
	_text(ct, "오뎅 · 떡볶이 · 순대 · 튀김", Vector3(0, 0.55, 0.318), 120, Color("#fff6e8"), Mk.font_b, 0.0011)
	Mk.box(s, Vector3(2.3, 0.03, 0.72), Vector3(0, 0.935, 0), inox)
	Mk.box(s, Vector3(2.3, 0.025, 0.2), Vector3(0, 1.0, 0.45), inox)
	for lx in [-1.0, 0.0, 1.0]:
		Mk.box(s, Vector3(0.025, 0.06, 0.16), Vector3(lx, 0.965, 0.42), inox_d)
	# 오뎅: two trays of broth, plain and red, the skewers leaning toward you
	var tc := Vector3(0.35, 0.95, 0.12)
	Mk.box(s, Vector3(0.692, 0.01, 0.292), tc + Vector3(0, 0.005, 0), inox_d)
	for sz in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.7, 0.11, 0.008), tc + Vector3(0, 0.055, sz * 0.146), inox)
	for sx in [-0.346, 0.0, 0.346]:
		Mk.box(s, Vector3(0.008, 0.11, 0.3), tc + Vector3(sx, 0.055, 0), inox)
	Mk.box(s, Vector3(0.336, 0.004, 0.284), tc + Vector3(-0.173, 0.085, 0), Mk.mat(Color("#c9a061"), 0.12))
	Mk.box(s, Vector3(0.336, 0.004, 0.284), tc + Vector3(0.173, 0.085, 0), Mk.mat(Color("#c23a1c"), 0.12))
	for sec in 2:
		var col := Color("#d8a25e") if sec == 0 else Color("#cf4a2a")
		for k in 10:
			var row := 1 if k >= 5 else 0
			var sk := Node3D.new()
			sk.position = tc + Vector3((sec - 0.5) * 0.346 + (k % 5 - 2) * 0.062, 0.0, -0.075 + row * 0.095)
			sk.rotation_degrees = Vector3(30.0 + row * 8.0, rng.randf_range(-14.0, 14.0), rng.randf_range(-5.0, 5.0))
			s.add_child(sk)
			Food._skewer(sk, Vector3.ZERO, col)
	# 떡볶이: a wide black pan over the burner, red sauce, rice cakes, fish cake, eggs, spring onion
	var pc := Vector3(-0.58, 0.95, 0.08)
	var iron := Mk.mat(Color("#232426"), 0.5, 0.5)
	Mk.box(s, Vector3(0.5, 0.03, 0.34), pc + Vector3(0, 0.015, 0), iron)
	Mk.soft(s, Vector3(0.66, 0.012, 0.46), pc + Vector3(0, 0.036, 0), iron, 0.005)
	for sz in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.66, 0.05, 0.01), pc + Vector3(0, 0.06, sz * 0.225), iron)
		Mk.box(s, Vector3(0.01, 0.05, 0.46), pc + Vector3(sz * 0.325, 0.06, 0), iron)
	Mk.box(s, Vector3(0.64, 0.006, 0.44), pc + Vector3(0, 0.064, 0), Mk.mat(Color("#b8281a"), 0.18))
	var cake := Mk.mat(Color("#e2603a"), 0.25)
	for k in 46:
		var p := pc + Vector3(rng.randf_range(-0.28, 0.28), 0.072, rng.randf_range(-0.19, 0.19))
		Mk.cyl(s, 0.011, 0.065, p, cake, Vector3(90, rng.randf_range(0.0, 180.0), 0), -1.0, 10)
	var fishc := Mk.mat(Color("#c9773e"), 0.3)
	for k in 9:
		Mk.box(s, Vector3(0.06, 0.006, 0.04), pc + Vector3(rng.randf_range(-0.26, 0.26), 0.077, rng.randf_range(-0.17, 0.17)), fishc, Vector3(rng.randf_range(-8.0, 8.0), rng.randf_range(0.0, 180.0), 0))
	for k in 4:
		Mk.sph(s, 0.022, pc + Vector3(-0.2 + k * 0.13, 0.08, rng.randf_range(-0.12, 0.12)), Mk.mat(Color("#a8452a"), 0.2), Vector3(1.0, 0.85, 1.25), 12)
	var onion := Mk.mat(Color("#4f9a3a"), 0.5)
	for k in 16:
		Mk.box(s, Vector3(0.012, 0.004, 0.006), pc + Vector3(rng.randf_range(-0.27, 0.27), 0.084, rng.randf_range(-0.18, 0.18)), onion, Vector3(0, rng.randf_range(0.0, 180.0), 0))
	Mk.box(s, Vector3(0.09, 0.003, 0.11), pc + Vector3(0.24, 0.08, 0.14), inox, Vector3(0, 20, 0))
	Mk.tube(s, [pc + Vector3(0.24, 0.082, 0.08), pc + Vector3(0.22, 0.16, -0.08)], 0.007, Mk.mat(Color("#2a1d14"), 0.6))
	# 순대: an aluminium steamer, and a board with some cut and a knife
	var alu := Mk.mat(Color("#c9cdd1"), 0.3, 0.7)
	var stc := Vector3(0.93, 0.95, -0.1)
	Mk.cyl(s, 0.15, 0.2, stc + Vector3(0, 0.1, 0), alu, Vector3.ZERO, 0.14, 28)
	Mk.cyl(s, 0.158, 0.014, stc + Vector3(0, 0.13, 0), alu, Vector3.ZERO, -1.0, 28)
	Mk.cyl(s, 0.03, 0.05, stc + Vector3(0, 0.225, 0), alu, Vector3.ZERO, 0.152, 28)
	Mk.sph(s, 0.02, stc + Vector3(0, 0.255, 0), rubber, Vector3(1, 0.6, 1), 12)
	for sx in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.035, 0.016, 0.05), stc + Vector3(sx * 0.165, 0.17, 0), rubber)
	var bd := Vector3(0.93, 0.95, 0.2)
	Mk.box(s, Vector3(0.26, 0.02, 0.15), bd + Vector3(0, 0.01, 0), Mk.mat(Color("#e6d2a8"), 0.8))
	var sd := Mk.mat(Color("#3a2630"), 0.45)
	Mk.cap(s, 0.02, 0.12, bd + Vector3(0.04, 0.04, -0.035), sd, Vector3(0, 0, 90))
	for k in 6:
		Mk.cyl(s, 0.019, 0.012, bd + Vector3(-0.09 + k * 0.022, 0.03, 0.03), sd, Vector3(0, 0, 75), -1.0, 14)
	Mk.box(s, Vector3(0.11, 0.003, 0.03), bd + Vector3(0.02, 0.022, 0.055), inox, Vector3(0, -10, 0))
	Mk.box(s, Vector3(0.06, 0.014, 0.02), bd + Vector3(0.1, 0.027, 0.068), rubber, Vector3(0, -10, 0))
	# 튀김 on a raised wire rack behind the pan
	var fr := Vector3(-0.58, 1.08, -0.25)
	for lx in [-0.22, 0.22]:
		for lz in [-0.07, 0.07]:
			Mk.cyl(s, 0.006, 0.13, fr + Vector3(lx, -0.065, lz), inox_d, Vector3.ZERO, -1.0, 8)
	Mk.box(s, Vector3(0.5, 0.012, 0.18), fr, inox)
	for k in 9:
		Mk.box(s, Vector3(0.48, 0.004, 0.004), fr + Vector3(0, 0.008, -0.08 + k * 0.02), inox_d)
	var fry := Mk.mat(Color("#c98a3a"), 0.6)
	var fry2 := Mk.mat(Color("#d9a24a"), 0.6)
	for k in 6:
		Mk.cap(s, 0.017, 0.1, fr + Vector3(-0.2 + (k % 3) * 0.11, 0.027, -0.045 + (1 if k >= 3 else 0) * 0.09), fry, Vector3(0, rng.randf_range(-10.0, 10.0), 90))
	for k in 3:
		Mk.soft(s, Vector3(0.09, 0.026, 0.05), fr + Vector3(0.18, 0.03 + k * 0.024, -0.03 + k * 0.03), fry2, 0.012, Vector3(0, rng.randf_range(0.0, 180.0), rng.randf_range(-6.0, 6.0)))
	# on the ledge: paper cups, soy sauce with a brush, the coin tin
	var ly := 1.0125
	var cup := Mk.mat(Color("#f4f2ec"), 0.7)
	Mk.cyl(s, 0.042, 0.16, Vector3(0.78, ly + 0.08, 0.46), cup, Vector3.ZERO, 0.032, 18)
	for k in 5:
		var hh := 0.158 - k * 0.03
		Mk.cyl(s, 0.0335 + 0.01 * hh / 0.16, 0.004, Vector3(0.78, ly + hh, 0.46), cup, Vector3.ZERO, -1.0, 18)
	Mk.cyl(s, 0.05, 0.035, Vector3(0.35, ly + 0.0175, 0.46), Mk.mat(Color("#f2efe6"), 0.4), Vector3.ZERO, 0.04, 20)
	Mk.cyl(s, 0.044, 0.003, Vector3(0.35, ly + 0.031, 0.46), Mk.mat(Color("#3a1e10"), 0.15), Vector3.ZERO, -1.0, 20)
	Mk.tube(s, [Vector3(0.35, ly + 0.03, 0.46), Vector3(0.42, ly + 0.13, 0.43)], 0.004, Mk.mat(Color("#d9c08a"), 0.8))
	Mk.soft(s, Vector3(0.16, 0.09, 0.11), Vector3(-0.05, ly + 0.045, 0.46), Mk.mat(Color("#c9a53a"), 0.35, 0.6), 0.01)
	Mk.box(s, Vector3(0.07, 0.004, 0.01), Vector3(-0.05, ly + 0.091, 0.46), rubber)
	Mk.box(s, Vector3(0.13, 0.05, 0.002), Vector3(-0.05, ly + 0.045, 0.516), cream)
	_text(ct, "코인 넣는 곳", Vector3(-0.05, ly + 0.045, 0.518), 30, Color("#3a2a1a"), Mk.font_b, 0.0006)
	# pipe frame and the tarp: the roof slopes down toward you, the side sheets rolled up
	var fz := 0.82
	var bz := -0.45
	var fy := 2.05
	var by := 2.28
	for sx in [-1.2, 1.2]:
		Mk.cyl(s, 0.018, fy, Vector3(sx, fy / 2.0, fz), pipe, Vector3.ZERO, -1.0, 10)
		Mk.cyl(s, 0.018, by, Vector3(sx, by / 2.0, bz), pipe, Vector3.ZERO, -1.0, 10)
		for pz in [fz, bz]:
			Mk.cyl(s, 0.04, 0.015, Vector3(sx, 0.0075, pz), rubber, Vector3.ZERO, -1.0, 14)
		Mk.tube(s, [Vector3(sx, fy, fz), Vector3(sx, by, bz)], 0.016, pipe)
	Mk.tube(s, [Vector3(-1.2, fy, fz), Vector3(1.2, fy, fz)], 0.016, pipe)
	Mk.tube(s, [Vector3(-1.2, by, bz), Vector3(1.2, by, bz)], 0.016, pipe)
	var run := fz - bz
	var rise := by - fy
	var ang := rad_to_deg(atan2(rise, run))
	var rl := sqrt(run * run + rise * rise)
	var mid := Vector3(0, (fy + by) / 2.0 + 0.022, (fz + bz) / 2.0)
	Mk.box(s, Vector3(2.52, 0.012, rl + 0.14), mid, tarp, Vector3(ang, 0, 0))
	Mk.box(s, Vector3(2.52, 0.26, 0.01), Vector3(0, fy - 0.1, fz + 0.075), tarp)
	Mk.box(s, Vector3(2.52, 0.022, 0.012), Vector3(0, fy - 0.2, fz + 0.081), cream)
	_text(ct, "골목 분식", Vector3(0, fy - 0.085, fz + 0.082), 190, Color("#fff6e8"), Mk.font_paint, 0.0011)
	for sx in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.01, 0.2, rl + 0.12), Vector3(sx * 1.26, mid.y - 0.1, mid.z), tarp_d, Vector3(ang, 0, 0))
		Mk.cyl(s, 0.045, rl, Vector3(sx * 1.22, mid.y - 0.2, mid.z), Mk.glass(Color(0.88, 0.9, 0.92, 0.55)), Vector3(90.0 + ang, 0, 0), -1.0, 16)
	# two bare bulbs under the roof
	var ty := fy + (fz - 0.2) / run * rise
	for bx in [-0.55, 0.55]:
		Mk.cyl(s, 0.003, ty - 1.84, Vector3(bx, (ty + 1.84) / 2.0, 0.2), rubber, Vector3.ZERO, -1.0, 6)
		Mk.cyl(s, 0.02, 0.07, Vector3(bx, 1.82, 0.2), inox, Vector3.ZERO, 0.09, 20)
		Mk.sph(s, 0.032, Vector3(bx, 1.77, 0.2), lamp_glow("cart", Color("#ffd28a"), 4.0), Vector3(1, 1.2, 1), 14)
	# the menu, written by hand on a board hung from the back rail
	var mb := Vector3(0.0, 1.86, -0.42)
	Mk.box(s, Vector3(0.62, 0.6, 0.015), mb, Mk.mat(Color("#f7f5ee"), 0.7))
	for sg in [-1.0, 1.0]:
		Mk.box(s, Vector3(0.64, 0.02, 0.02), mb + Vector3(0, sg * 0.3, 0), inox_d)
		Mk.box(s, Vector3(0.02, 0.62, 0.02), mb + Vector3(sg * 0.32, 0, 0), inox_d)
		Mk.cyl(s, 0.002, by - mb.y - 0.3, Vector3(sg * 0.25, (by + mb.y + 0.3) / 2.0, mb.z), rubber, Vector3.ZERO, -1.0, 6)
	_text(ct, "차림표", mb + Vector3(0, 0.22, 0.01), 90, Color("#c8323d"), Mk.font_hand, 0.0011)
	_text(ct, "오뎅\n매운 오뎅\n떡볶이\n순대\n김말이 튀김", mb + Vector3(-0.09, -0.02, 0.01), 58, Color("#2b2723"), Mk.font_hand, 0.0009)
	_text(ct, "1코인\n1코인\n2코인\n2코인\n1코인", mb + Vector3(0.19, -0.02, 0.01), 58, Color("#c8323d"), Mk.font_hand, 0.0009)
	_text(ct, "국물은 그냥 드려요", mb + Vector3(0, -0.25, 0.01), 50, Color("#2f5aa0"), Mk.font_hand, 0.0009)
	# two round plastic stools by the ends, and the gas bottle behind
	var red := Mk.mat(Color("#d8352a"), 0.45)
	for st in [Vector3(-1.5, 0, 0.35), Vector3(1.5, 0, 0.5)]:
		Mk.cyl(s, 0.16, 0.03, st + Vector3(0, 0.445, 0), red, Vector3.ZERO, -1.0, 24)
		Mk.cyl(s, 0.03, 0.032, st + Vector3(0, 0.446, 0), Mk.mat(Color("#7a1a12"), 0.6), Vector3.ZERO, -1.0, 14)
		var ring: Array = []
		for k in 20:
			ring.append(st + Vector3(cos(k * TAU / 20.0) * 0.13, 0.16, sin(k * TAU / 20.0) * 0.13))
		Mk.tube(s, ring, 0.008, red, true)
		for k in 4:
			var a := k * TAU / 4.0 + PI / 4.0
			Mk.tube(s, [st + Vector3(cos(a) * 0.11, 0.44, sin(a) * 0.11), st + Vector3(cos(a) * 0.15, 0.0, sin(a) * 0.15)], 0.02, red)
	var gas := Mk.mat(Color("#8c9196"), 0.4, 0.5)
	var gp := Vector3(-1.01, 0, -0.64)
	Mk.cyl(s, 0.15, 0.46, gp + Vector3(0, 0.29, 0), gas, Vector3.ZERO, -1.0, 24)
	Mk.sph(s, 0.15, gp + Vector3(0, 0.52, 0), gas, Vector3(1, 0.45, 1), 20)
	Mk.cyl(s, 0.13, 0.06, gp + Vector3(0, 0.03, 0), gas, Vector3.ZERO, -1.0, 20)
	Mk.cyl(s, 0.07, 0.1, gp + Vector3(0, 0.64, 0), gas, Vector3.ZERO, 0.08, 16)
	Mk.cyl(s, 0.016, 0.05, gp + Vector3(0, 0.665, 0), Mk.mat(Color("#b8913a"), 0.35, 0.7), Vector3.ZERO, -1.0, 10)
	Mk.tube(s, [gp + Vector3(0, 0.69, 0), gp + Vector3(0.15, 0.72, 0.12), Vector3(-0.62, 0.62, -0.3)], 0.008, rubber)
	Mk.merge(s)
	night_lights.append([_light(CART_AT + Vector3(0, 1.7, -0.25), 3.4, 1.2, Color(1.0, 0.8, 0.55)), 1.2])
	lamp_add("cart", night_lights[-1][0])
	_steam(CART_AT + Vector3(-0.35, 1.05, -0.12), Vector3(0.3, 0.01, 0.1), 16)
	_steam(CART_AT + Vector3(-0.93, 1.23, 0.1), Vector3(0.05, 0.01, 0.05), 8)
	_block(Vector3(2.45, 1.2, 1.04), Vector3(0.4, 0.68, 10.3))
	for px in [-0.8, 1.6]:
		_block(Vector3(0.1, 2.0, 0.1), Vector3(px, 1.08, 9.51))
	for st in [Vector3(1.9, 0.33, 9.98), Vector3(-1.1, 0.33, 9.83)]:
		_block(Vector3(0.36, 0.5, 0.36), st)
	_usable("cart", Vector3(2.2, 1.0, 0.12), Vector3(0.4, 1.08, 9.72))
	_special_board()


## 1.14.0: an A-frame chalk board by the cart with what is on only now (계절 메뉴 · 시간 메뉴).
func _special_board() -> void:
	var ab := Node3D.new()
	ab.position = Vector3(-1.75, 0.08, 10.1)
	ab.rotation_degrees.y = 160.0
	add_child(ab)
	var wood := Mk.mat(Color("#8a5a32"), 0.7)
	var slate := _slate_mat()
	for sg in [1.0, -1.0]:
		var pn := Node3D.new()
		pn.position = Vector3(0, 0, sg * 0.2)
		pn.rotation_degrees.x = -sg * 14.0
		ab.add_child(pn)
		Mk.box(pn, Vector3(0.5, 0.66, 0.016), Vector3(0, 0.46, 0), slate)
		for fy in [0.12, 0.8]:
			Mk.box(pn, Vector3(0.56, 0.04, 0.03), Vector3(0, fy, 0), wood)
		for fx in [-0.27, 0.27]:
			Mk.box(pn, Vector3(0.03, 0.86, 0.03), Vector3(fx, 0.43, 0), wood)
		var face: float = sg * 0.0095
		var rot := 0.0 if sg > 0 else 180.0
		if sg > 0:
			_text(pn, "오늘의 특별 메뉴", Vector3(0, 0.72, face), 64, Color("#f6e27a"), Mk.font_hand, 0.0008, rot)
			_special_l = _text(pn, "", Vector3(0, 0.45, face), 52, Color("#f4f1ea"), Mk.font_hand, 0.0008, rot)
		else:
			_text(pn, "골목 포장마차\n \n오뎅 국물은\n그냥 드려요", Vector3(0, 0.46, face), 56, Color("#f4f1ea"), Mk.font_hand, 0.0008, rot)
	Mk.cyl(ab, 0.014, 0.58, Vector3(0, 0.84, 0), Mk.mat(Color("#5a5d62"), 0.4, 0.6), Vector3(0, 0, 90), -1.0, 10)
	Mk.merge(ab)
	_block(Vector3(0.6, 0.9, 0.5), ab.position + Vector3(0, 0.45, 0))
	refresh_special()


## The board's lines for this hour ("겨울 메뉴 / 붕어빵 · 1코인 …").
func refresh_special() -> void:
	if _special_l == null:
		return
	var h := Food.hour_now() * 100 + Food.month_now()
	if h == _special_h:
		return
	_special_h = h
	var lines: Array = []
	var head := ""
	for t in Food.special_now():
		var hd: String = (str(Food.SEASON_NAME[str(t.season)]) + " 메뉴") if t.has("season") else ("아침 메뉴" if str(t.time) == "morning" else "밤 메뉴")
		if hd != head:
			if head != "":
				lines.append(" ")
			lines.append("- " + hd + " -")
			head = hd
		lines.append("%s · %d코인" % [str(t.name), int(t.price)])
	_special_l.text = "\n".join(lines) if lines.size() > 0 else "곧 나와요"


## 오늘의 할 일 종이 (1.14.0), under the 도장 카드 on the right wall.
func _todo_paper() -> void:
	var c := Vector3(4.8455, 1.11, 2.24)
	var p := _wall_paper(c, Vector2(0.48, 0.32), Color("#f6f8fc"), 1.0)
	var rule := Mk.mat(Color("#d5deee"), 0.9)
	for k in 5:
		Mk.box(p, Vector3(0.44, 0.0009, 0.0004), Vector3(0, 0.052 - k * 0.044, 0.0017), rule)
	Mk.box(p, Vector3(0.44, 0.0045, 0.0005), Vector3(0, 0.09, 0.0018), Mk.mat(Color("#2f5fa8"), 0.8))
	_paper_text(p, "오늘의 할 일", Vector2(-0.215, 0.121), 92, Color("#2f5fa8"), Mk.font_pen, 0.28, 0)
	# 종이테이프 두 조각
	for s: float in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.075, 0.026, 0.0008), Vector3(s * 0.2, 0.158, 0.0022), Mk.mat(Color("#e6dcb4"), 0.7), Vector3(0, 0, s * -28.0))
	todo_root = Node3D.new()
	p.add_child(todo_root)
	_usable("todo", Vector3(0.06, 0.32, 0.48), c + Vector3(-0.03, 0, 0))
	refresh_todo()


func refresh_todo() -> void:
	if todo_root == null:
		return
	for ch in todo_root.get_children():
		todo_root.remove_child(ch)
		ch.queue_free()
	var td := Save.todo()
	_todo_day = int(td.day)
	var red := Color("#c8323d")
	var i := 0
	for id in td.ids:
		var gd: Array = Save.TODO[id]
		var dn := Save.todo_done(id)
		var y := 0.031 - i * 0.044
		# 네모 칸, 다 하면 붉은 체크
		for e: Array in [[0.024, 0.0018, 0.0, 0.0111], [0.024, 0.0018, 0.0, -0.0111], [0.0018, 0.024, 0.0111, 0.0], [0.0018, 0.024, -0.0111, 0.0]]:
			Mk.box(todo_root, Vector3(e[0], e[1], 0.0004), Vector3(-0.2 + float(e[2]), y + float(e[3]), 0.0019), Mk.mat(Color("#7f8aa0"), 0.8))
		if dn:
			Mk.box(todo_root, Vector3(0.0036, 0.013, 0.0004), Vector3(-0.2055, y - 0.001, 0.0024), Mk.mat(red, 0.7), Vector3(0, 0, 40))
			Mk.box(todo_root, Vector3(0.0036, 0.026, 0.0004), Vector3(-0.1945, y + 0.004, 0.0024), Mk.mat(red, 0.7), Vector3(0, 0, -32))
		_paper_text(todo_root, str(gd[2]), Vector2(-0.178, y), 60, Color("#8a8f98") if dn else Color("#23262b"), Mk.font_hand, 0.3, 0)
		_paper_text(todo_root, "끝" if dn else "%d / %d" % [int((td.prog as Dictionary).get(id, 0)), int(gd[1])], Vector2(0.215, y), 60, red if dn else Color("#2f5fa8"), Mk.font_hand, 0.08, 2)
		i += 1
	if bool(td.all):
		_paper_text(todo_root, "오늘 할 일을 다 했어요", Vector2(0, -0.138), 58, red, Mk.font_hand, 0.44)
	else:
		_paper_text(todo_root, "하나 할 때마다 코인을 받아요", Vector2(0, -0.138), 44, Color("#7f8aa0"), Mk.font_hand, 0.44)


## 골목 슈퍼 (1.13): an aluminium shop front of big panes round a two-leaf sliding door, a lit sign,
## a green awning that says what it sells, and a little shop behind the glass: shelves of snacks
## and noodles, an island, a glass-door drinks fridge, the counter with its till. Outside, an
## ice-cream chest freezer and bottle crates with a pack of water on top.
func _super() -> void:
	var su := Node3D.new()
	add_child(su)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	var wall := Mk.mat(Color("#6a4a3a"), 0.85)
	var alu := Mk.mat(Color("#c3c8cd"), 0.3, 0.7)
	var dark := Mk.mat(Color("#1d1f23"), 0.5, 0.2)
	var white := Mk.mat(Color("#f2f3f4"), 0.4)
	# the building front: the wall over the shop front, piers either side
	Mk.box(su, Vector3(4.0, 4.4, 0.3), Vector3(6.95, 4.4, 4.7), Mk.tex_mat(_wall_tex("brick"), 0.9, Vector3(4.0, 4.4, 1)))
	for px in [5.05, 8.85]:
		Mk.box(su, Vector3(0.2, 2.2, 0.3), Vector3(px, 1.1, 4.7), wall)
	_super_inside()
	# the shop front: glass in an aluminium frame, an automatic sliding door in the middle, stickers
	var gz := 4.8
	for g in [[5.175, 6.35], [7.55, 8.725]]:
		var gw: float = g[1] - g[0]
		Mk.box(su, Vector3(gw, 2.08, 0.008), Vector3((g[0] + g[1]) / 2.0, 1.14, gz - 0.01), Mk.glass(Color(0.78, 0.86, 0.92, 0.12)))
	for x in [5.175, 6.35, 7.55, 8.725]:
		Mk.box(su, Vector3(0.05, 2.12, 0.07), Vector3(x, 1.14, gz), alu)
	for y in [1.95, 2.17]:
		Mk.box(su, Vector3(3.6, 0.05, 0.07), Vector3(6.95, y, gz), alu)
	# the bottom rail stops at the door; across the doorway a low aluminium threshold (1.14.3)
	for x in [5.75, 8.15]:
		Mk.box(su, Vector3(1.2, 0.05, 0.07), Vector3(x, 0.105, gz), alu)
	Mk.box(su, Vector3(1.2, 0.014, 0.16), Vector3(6.95, 0.087, gz - 0.01), Mk.mat(Color("#b9bec4"), 0.35, 0.7))
	for k in 12:
		Mk.box(su, Vector3(1.18, 0.002, 0.004), Vector3(6.95, 0.0945, gz - 0.075 + k * 0.012), Mk.mat(Color("#8e9399"), 0.4, 0.6))
	# kick plates on the outside of the fixed glass, between the uprights
	for x in [5.7625, 8.1375]:
		Mk.box(su, Vector3(1.12, 0.3, 0.012), Vector3(x, 0.28, gz + 0.022), alu)
	# door header between the uprights and the two rails, the motion sensor on its face, the floor guide
	Mk.box(su, Vector3(1.15, 0.16, 0.12), Vector3(6.95, 2.06, gz - 0.06), alu)
	Mk.box(su, Vector3(0.16, 0.05, 0.05), Vector3(6.95, 2.06, gz + 0.025), dark)
	Mk.sph(su, 0.006, Vector3(6.99, 2.055, gz + 0.051), Mk.glow(Color("#ff4a3d"), 2.0), Vector3.ONE, 8)
	_su_leaves.clear()
	for k in 2:
		var lx := 6.65 + k * 0.6
		var lf := Node3D.new()
		lf.position = Vector3(lx, 0, gz - 0.1)
		add_child(lf)
		Mk.box(lf, Vector3(0.56, 1.72, 0.008), Vector3(0, 1.06, 0), Mk.glass(Color(0.78, 0.86, 0.92, 0.14)))
		for sx in [-0.285, 0.285]:
			Mk.box(lf, Vector3(0.03, 1.86, 0.04), Vector3(sx, 1.04, 0), alu)
		Mk.box(lf, Vector3(0.6, 0.11, 0.04), Vector3(0, 0.165, 0), alu)
		Mk.box(lf, Vector3(0.6, 0.05, 0.04), Vector3(0, 1.94, 0), alu)
		_auto_door(lf, 0.4)
		if k == 0:
			Mk.box(lf, Vector3(0.4, 0.085, 0.003), Vector3(0, 1.45, 0.0055), Mk.mat(Color("#c8323d"), 0.6))
			_text(lf, "어서 오세요", Vector3(0, 1.45, 0.0075), 76, Color.WHITE, Mk.font_sign, 0.0009)
		else:
			Mk.box(lf, Vector3(0.24, 0.1, 0.008), Vector3(0, 1.6, 0.03), Mk.mat(Color("#fbfaf4"), 0.7))
			_text(lf, "영업 중", Vector3(0, 1.6, 0.035), 83, Color("#2f7d3a"), Mk.font_sign, 0.0009)
			Mk.tube(lf, [Vector3(-0.1, 1.65, 0.03), Vector3(0, 1.76, 0.03), Vector3(0.1, 1.65, 0.03)], 0.002, Mk.mat(Color("#3a3a3a"), 0.6))
		Mk.merge(lf)
		_su_leaves.append([lf, lx, lx + (-0.58 if k == 0 else 0.58)])
	# stickers on the fixed glass, clear of where the door leaves slide to (x 5.77..6.35 and 7.55..8.13)
	Mk.box(su, Vector3(0.44, 0.26, 0.003), Vector3(8.44, 1.42, gz + 0.006), Mk.mat(Color("#fff3b0"), 0.85))
	_text(su, "얼음 · 생수\n있어요", Vector3(8.44, 1.42, gz + 0.0085), 64, Color("#2b4a8a"), Mk.font_hand, 0.0011)
	Mk.box(su, Vector3(0.5, 0.2, 0.003), Vector3(5.48, 1.5, gz + 0.006), Mk.mat(Color("#f4f1ea"), 0.85))
	_text(su, "24시간 · 언제나 열려 있어요", Vector3(5.48, 1.5, gz + 0.0085), 54, Color("#c8323d"), Mk.font_sign, 0.0009)
	# the lit sign and the awning
	Mk.box(su, Vector3(3.5, 0.6, 0.14), Vector3(6.95, 2.56, 4.92), Mk.glow(Color("#d8453f"), 1.2))
	for y in [2.245, 2.875]:
		Mk.box(su, Vector3(3.54, 0.03, 0.16), Vector3(6.95, y, 4.92), alu)
	_text(su, "골목 슈퍼", Vector3(6.95, 2.56, 4.995), 360, Color("#fff8ec"), Mk.font_heavy, 0.0011, 0.0, false)
	var green := Mk.mat(Color("#2f6b45"), 0.8)
	var aw := rad_to_deg(atan2(0.24, 0.64))
	Mk.box(su, Vector3(3.5, 0.01, 0.69), Vector3(6.95, 2.1, 5.18), green, Vector3(aw, 0, 0))
	Mk.box(su, Vector3(3.5, 0.17, 0.008), Vector3(6.95, 1.9, 5.505), green)
	Mk.box(su, Vector3(3.496, 0.014, 0.01), Vector3(6.95, 1.83, 5.508), white)
	_text(su, "음료 · 과자 · 아이스크림 · 생활용품", Vector3(6.95, 1.91, 5.51), 83, Color("#f4f1ea"), Mk.font_sign, 0.0011)
	for x in [5.3, 8.6]:
		Mk.tube(su, [Vector3(x, 1.72, 4.86), Vector3(x, 1.955, 5.46)], 0.012, Mk.chrome())
	Mk.tube(su, [Vector3(5.2, 1.962, 5.46), Vector3(8.7, 1.962, 5.46)], 0.016, Mk.chrome())
	# an ice-cream chest freezer out front (sold from: su_ice). 1.14.2: a white chest on four casters, a
	# thick grey rim, two sliding glass lids, the dial and a green lamp at the front right, a vent grille on
	# the right side and a wire basket hung inside
	var fz := Vector3(5.75, 0.08, 5.2)
	var fdk := Mk.mat(Color("#3a3d42"), 0.6)
	for cx in [-0.48, 0.48]:
		for cz in [-0.24, 0.24]:
			Mk.box(su, Vector3(0.05, 0.016, 0.05), fz + Vector3(cx, 0.054, cz), alu)
			Mk.cyl(su, 0.023, 0.02, fz + Vector3(cx, 0.023, cz), fdk, Vector3(0, 0, 90), -1.0, 14)
	# a hollow chest: the base, four walls, a pale liner floor and two dividers making three bins
	Mk.soft(su, Vector3(1.1, 0.37, 0.62), fz + Vector3(0, 0.247, 0), white, 0.03)
	for sg in [-1.0, 1.0]:
		Mk.soft(su, Vector3(1.1, 0.33, 0.05), fz + Vector3(0, 0.58, sg * 0.285), white, 0.02)
		Mk.soft(su, Vector3(0.05, 0.33, 0.52), fz + Vector3(sg * 0.525, 0.58, 0), white, 0.02)
		Mk.box(su, Vector3(0.008, 0.2, 0.52), fz + Vector3(sg * 0.17, 0.54, 0), Mk.mat(Color("#eef2f5"), 0.4))
	Mk.box(su, Vector3(1.0, 0.01, 0.52), fz + Vector3(0, 0.437, 0), Mk.mat(Color("#dfe5ea"), 0.5))
	var rim := Mk.mat(Color("#a9b0b6"), 0.45)
	for sg in [-1.0, 1.0]:
		Mk.soft(su, Vector3(1.12, 0.06, 0.07), fz + Vector3(0, 0.78, sg * 0.285), rim, 0.02)
		Mk.soft(su, Vector3(0.07, 0.06, 0.5), fz + Vector3(sg * 0.525, 0.78, 0), rim, 0.02)
	# ice creams: bars in their wrappers, cones lying head to tail, cups two high
	var flr := 0.44
	for layer in 2:
		for i in 4:
			for j in 3:
				Goods.lay(su, "ice_bar", fz + Vector3(-0.455 + i * 0.08, flr + 0.013 + layer * 0.027, -0.1715 + j * 0.1715), rng.randi_range(0, 11), rng.randf_range(-0.8, 0.8))
	for layer in 2:
		for i in 4 - layer:
			for j in 3:
				Goods.lay(su, "ice_cone", fz + Vector3(-0.12 + layer * 0.04 + i * 0.08, flr + 0.034 + layer * 0.068, -0.17 + j * 0.17), [0, 7, 1, 9][(i + j) % 4], 180.0 if (i + j + layer) % 2 == 0 else 0.0)
	for layer in 2:
		for i in 3:
			for j in 5:
				Goods.make(su, "ice_cup", fz + Vector3(0.22 + i * 0.1, flr + layer * 0.057, -0.2 + j * 0.1), [2, 7, 11, 3][(i * 5 + j) % 4], 0.0, layer == 0)
	# the wire basket hung in the left bin, with a few bars in it
	var wire := Mk.mat(Color("#e9ecef"), 0.4, 0.2)
	for k in 6:
		Mk.box(su, Vector3(0.004, 0.004, 0.44), fz + Vector3(-0.475 + k * 0.05, 0.6, 0), wire)
	for k in 5:
		Mk.box(su, Vector3(0.26, 0.004, 0.004), fz + Vector3(-0.35, 0.6, -0.2 + k * 0.1), wire)
	Mk.tube(su, [fz + Vector3(-0.48, 0.72, -0.225), fz + Vector3(-0.22, 0.72, -0.225), fz + Vector3(-0.22, 0.72, 0.225), fz + Vector3(-0.48, 0.72, 0.225)], 0.003, wire, true)
	for cx in [-0.48, -0.22]:
		for cz in [-0.225, 0.225]:
			Mk.box(su, Vector3(0.004, 0.12, 0.004), fz + Vector3(cx, 0.66, cz), wire)
	for k in 3:
		Mk.box(su, Vector3(0.004, 0.12, 0.004), fz + Vector3(-0.35, 0.66, -0.225 + k * 0.225), wire)
	for i in 3:
		for j in 2:
			Goods.lay(su, "ice_bar", fz + Vector3(-0.42 + i * 0.08, 0.615, -0.1 + j * 0.2), rng.randi_range(0, 11), rng.randf_range(-3.0, 3.0))
	# 1.14.4: two glass lids sliding on two tracks, the right one over the left (Shopfront.lid); they are
	# their own nodes, because the right one slides open while you choose (ice_lid)
	for sg in [-1.0, 1.0]:
		for tk in 2:
			Mk.box(su, Vector3(1.0, 0.006 + tk * 0.02, 0.005), fz + Vector3(0, 0.812 + tk * 0.01, sg * (0.262 + tk * 0.012)), Mk.mat(Color("#8f959b"), 0.35, 0.6))
	for s in 2:
		var ld := Node3D.new()
		ld.position = fz + Vector3(-0.24 + s * 0.48, 0.822 + s * 0.022, 0)
		add_child(ld)
		Shopfront.lid(ld, 0.52, 0.52, -1.0 if s == 0 else 1.0)
		Mk.merge(ld)
		_ice_lids.append(ld)
	_text(su, "아이스크림", fz + Vector3(-0.33, 0.64, 0.313), 72, Color("#2f7fd0"), Mk.font_pen, 0.0011)
	# the dial and its lamp at the front right; the vent grille on the right side
	Mk.cyl(su, 0.028, 0.012, fz + Vector3(0.43, 0.6, 0.316), Mk.mat(Color("#d9dde1"), 0.4), Vector3(90, 0, 0), -1.0, 20)
	Mk.box(su, Vector3(0.005, 0.024, 0.004), fz + Vector3(0.43, 0.608, 0.3235), fdk)
	Mk.box(su, Vector3(0.012, 0.012, 0.004), fz + Vector3(0.36, 0.6, 0.312), Mk.glow(Color("#3fe07a"), 2.0))
	for k in 6:
		Mk.box(su, Vector3(0.004, 0.012, 0.3), fz + Vector3(0.553, 0.13 + k * 0.035, -0.05), fdk)
	Mk.tube(su, [fz + Vector3(-0.5, 0.15, -0.31), fz + Vector3(-0.6, 0.05, -0.33), Vector3(5.2, 0.1, 4.87)], 0.006, dark)
	# grey milk crates (1.14.2), milk in the two on the ground and a pack of water on the top one
	_crate(su, Vector3(8.5, 0.08, 5.1), Mk.mat(Color("#8e969b"), 0.55))
	_crate(su, Vector3(8.5, 0.352, 5.1), Mk.mat(Color("#9aa1a6"), 0.55))
	_crate(su, Vector3(8.06, 0.08, 5.1), Mk.mat(Color("#878f94"), 0.55))
	for c in [Vector3(8.5, 0.102, 5.1), Vector3(8.06, 0.102, 5.1)]:
		for i in 3:
			for j in 3:
				Goods.make(su, "milk", c + Vector3(-0.1 + i * 0.1, 0, -0.1 + j * 0.1), (i + j * 2) % 4, 0.0, false, false)
	var wb := Mk.glass(Color(0.82, 0.92, 1.0, 0.55))
	var cap := Mk.mat(Color("#2f6fd0"), 0.4)
	for i in 3:
		for j in 2:
			var bp := Vector3(8.39 + i * 0.085, 0.624, 5.055 + j * 0.09)
			Mk.cyl(su, 0.04, 0.26, bp + Vector3(0, 0.13, 0), wb, Vector3.ZERO, -1.0, 14)
			Mk.cyl(su, 0.014, 0.05, bp + Vector3(0, 0.285, 0), wb, Vector3.ZERO, 0.04, 12)
			Mk.cyl(su, 0.015, 0.018, bp + Vector3(0, 0.318, 0), cap, Vector3.ZERO, -1.0, 10)
	# the six bottles in shrink film with a printed band
	Mk.box(su, Vector3(0.262, 0.27, 0.182), Vector3(8.475, 0.759, 5.1), Mk.glass(Color(0.9, 0.95, 1.0, 0.16)))
	var band := Mk.mat(Color("#5aa8e0"), 0.3)
	for sg in [-1.0, 1.0]:
		Mk.box(su, Vector3(0.262, 0.06, 0.002), Vector3(8.475, 0.764, 5.1 + sg * 0.0915), band)
		Mk.box(su, Vector3(0.002, 0.06, 0.183), Vector3(8.475 + sg * 0.1315, 0.764, 5.1), band)
	Goods.bake_into(su)
	Mk.merge(su)
	_block(Vector3(1.15, 0.9, 0.66), Vector3(5.75, 0.45, 5.2))
	_block(Vector3(0.95, 1.0, 0.4), Vector3(8.3, 0.5, 5.09))
	_usable("su_ice", Vector3(1.1, 0.5, 0.1), Vector3(5.75, 0.95, 5.56))
	# the front wall either side of the door, and the door itself (open while someone stands near)
	_block(Vector3(1.3, 3.0, 0.18), Vector3(5.7, 1.5, 4.77))
	_block(Vector3(1.3, 3.0, 0.18), Vector3(8.2, 1.5, 4.77))
	_su_block = _block(Vector3(1.2, 3.0, 0.2), Vector3(6.95, 1.5, 4.72))


var _ice_lids: Array = []
var _ice_tw: Tween


## 1.14.4: slides the freezer's right lid open over the left one (while the ice-cream menu is up, and when
## one is taken out) or shut again.
func ice_lid(open: bool) -> void:
	if _ice_lids.size() < 2:
		return
	var ld: Node3D = _ice_lids[1]
	var x := 5.75 + (-0.2 if open else 0.24)
	if absf(ld.position.x - x) < 0.001:
		return
	if _ice_tw != null:
		_ice_tw.kill()
	Sfx.play("door", -12.0, 1.7)
	_ice_tw = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_ice_tw.tween_property(ld, "position:x", x, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The open chilled case on the right wall: its middle and its length.
const CASE_Z := 1.75
const CASE_W := 1.18
## 1.16.0: the island in the middle (its middle in x, its back end and length in z, half its width): shorter
## and slimmer than before, so that there are 75 cm or more to walk on every side of it.
const ISLE := Vector2(6.57, 1.9)
const ISLE_L := 1.1
const ISLE_D := 0.27


## 1.14.0: 골목 슈퍼 안 (x 5.16..8.74, z 0.4..4.78). Everything in here is on render layer SU_LAYER only,
## lit by the shop's own two lamps (cull mask SU_LAYER): the street lamps and the sun do not reach in.
func _super_inside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1414
	var n := Node3D.new()
	add_child(n)
	_su_in = n
	var x0 := 5.16
	var x1 := 8.74
	var z0 := 0.4
	var z1 := 4.78
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	var w := x1 - x0
	var d := z1 - z0
	var cream := Mk.mat(Color("#ece6d8"), 0.85)
	var shelf := Mk.mat(Color("#e9e9e6"), 0.5, 0.2)
	var dark := Mk.mat(Color("#2a2c31"), 0.5, 0.2)
	var alu := Mk.mat(Color("#c3c8cd"), 0.3, 0.7)
	var wood := Mk.mat(Color("#b08a5a"), 0.7)
	# floor tiles, ceiling with lamp panels, walls with a dark skirting
	var ft := Mk.tiles(Color("#e6e3db"), Color("#dedad0"), Color("#c2bdb2"), 128)
	Mk.box(n, Vector3(w, 0.02, d), Vector3(cx, 0.07, cz), Mk.tex_mat(ft, 0.5, Vector3(w * 1.6, d * 1.6, 1)))
	Mk.box(n, Vector3(w, 0.02, d), Vector3(cx, 2.2, cz), Mk.mat(Color("#f0efea"), 0.8))
	# (1.14.4: the one by the till hangs behind the header, over the clerk, clear of it)
	var lit := lamp_glow("super", Color("#f6fbff"), 2.2)
	for lp in [Vector2(5.95, 1.45), Vector2(7.95, 1.45), Vector2(5.95, 3.6), Vector2(8.2, 3.7)]:
		Mk.box(n, Vector3(0.3, 0.025, 1.3), Vector3(lp.x, 2.18, lp.y), lit)
		Mk.box(n, Vector3(0.34, 0.02, 1.34), Vector3(lp.x, 2.188, lp.y), alu)
	for wl in [[Vector3(0.02, 2.12, d), Vector3(x0, 1.13, cz)], [Vector3(x1 - 6.41, 2.12, 0.02), Vector3((x1 + 6.41) / 2.0, 1.13, z0)], [Vector3(5.61 - x0, 2.12, 0.02), Vector3((x0 + 5.61) / 2.0, 1.13, z0)], [Vector3(0.8, 0.11, 0.02), Vector3(6.01, 2.135, z0)]]:
		Mk.box(n, wl[0], wl[1], cream)
	# the right wall has a niche let into it behind the till (1.14.4)
	var nz := Vector2(3.42, 4.18)
	var ny := Vector2(0.98, 1.62)
	Mk.part(n, Vendor.face(d, 2.12, [Rect2(nz.x - z0, ny.x - 0.07, nz.y - nz.x, ny.y - ny.x)]), Vector3(x1 - 0.01, 0.07, z0), cream, Vector3(0, -90, 0))
	Mk.box(n, Vector3(0.012, 0.08, d), Vector3(x0 + 0.016, 0.12, cz), dark)
	Mk.box(n, Vector3(0.012, 0.08, d), Vector3(x1 - 0.016, 0.12, cz), dark)
	# racks: back-left (cup noodles and boxes), along the left wall (snacks: su_snack), the island
	# shelves from the bottom up: what goes on each
	_su_rack(n, rng, [["bag", "bag_w"], ["bag", "tube"], ["bag_s", "bag"], ["box", "bag_s"], ["bag_s", "tube", "box_t"]], Vector3(x0 + 0.02, 0.08, 3.3), 90.0, 2.4, 0.34, 1.72, 5, "과자")
	_su_rack(n, rng, [["bag"], ["bag_s", "tube"], ["box", "bag_s"], ["gum", "choco", "bag_s"]], Vector3(ISLE.x, 0.08, ISLE.y), -90.0, ISLE_L, ISLE_D, 1.3, 4, "")
	_su_rack(n, rng, [["tissue"], ["shampoo", "paste"], ["paste", "tissue"], ["box", "shampoo"]], Vector3(ISLE.x, 0.08, ISLE.y + ISLE_L), 90.0, ISLE_L, ISLE_D, 1.3, 4, "")
	# 1.16.0: one board over both racks at each end and a cap along the top, so no seam shows between them
	var isle_end := ISLE.y + ISLE_L
	var isle_w := ISLE_D * 2.0 + 0.012
	for e in [[ISLE.y, -1.0], [isle_end, 1.0]]:
		Mk.box(n, Vector3(isle_w, 1.31, 0.014), Vector3(ISLE.x, 0.735, float(e[0]) + float(e[1]) * 0.007), shelf)
	Mk.box(n, Vector3(0.075, 0.014, ISLE_L), Vector3(ISLE.x, 1.386, ISLE.y + ISLE_L / 2.0), alu)
	# what is on offer: a card on the board towards the fridge (nothing on the floor there any more), and
	# towards the door a low red stand with three bags under its own card
	var offer := func(y: float, z: float, s: float) -> void:
		Mk.box(n, Vector3(0.44, 0.24, 0.005), Vector3(ISLE.x, y, z + s * 0.0025), Mk.mat(Color("#fff3b0"), 0.7))
		Mk.box(n, Vector3(0.4, 0.2, 0.002), Vector3(ISLE.x, y, z + s * 0.006), Mk.mat(Color("#ffe066"), 0.7))
		Loft.text(n, "1+1", Vector3(ISLE.x - s * 0.05, y + 0.014, z + s * 0.0078), 0.24, 0.16, Color("#d9232e"), Mk.font_pen, 0.0 if s > 0.0 else 180.0)
		Mk.box(n, Vector3(0.1, 0.046, 0.002), Vector3(ISLE.x + s * 0.135, y - 0.055, z + s * 0.0078), Mk.mat(Color("#d9232e"), 0.6))
		Loft.text(n, "행사", Vector3(ISLE.x + s * 0.135, y - 0.055, z + s * 0.0092), 0.08, 0.036, Color.WHITE, Mk.font_pen, 0.0 if s > 0.0 else 180.0)
	offer.call(1.12, ISLE.y - 0.014, -1.0)
	offer.call(1.12, isle_end + 0.014, 1.0)
	var stand := Mk.mat(Color("#d8453f"), 0.6)
	Mk.box(n, Vector3(0.5, 0.44, 0.1), Vector3(ISLE.x, 0.3, isle_end + 0.066), stand)
	Mk.box(n, Vector3(0.5, 0.05, 0.006), Vector3(ISLE.x, 0.545, isle_end + 0.113), stand)
	for k in 3:
		Goods.make(n, "bag_s", Vector3(ISLE.x - 0.155 + k * 0.155, 0.52, isle_end + 0.07), [1, 3, 0][k])
	# the drinks fridge along the back wall, glass doors, lit inside (su_fridge)
	# 1.22: 오른쪽 벽의 열린 진열대 앞을 막지 않게 왼쪽으로 옮기고 조금 좁혔다 (진열대 옆판이 마지막 문 앞에 섰다)
	# (1.23: 뒷방으로 가는 문과 겹치지 않게 오른쪽에 붙는다)
	var fx := 7.3
	var fw := 1.66
	var fz := z0 + 0.33
	Mk.box(n, Vector3(fw, 0.26, 0.62), Vector3(fx, 1.95, fz), dark)
	Mk.box(n, Vector3(fw, 0.12, 0.62), Vector3(fx, 0.14, fz), dark)
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.04, 1.62, 0.62), Vector3(fx + sg * (fw / 2.0 - 0.02), 1.01, fz), dark)
	Mk.box(n, Vector3(fw - 0.08, 1.62, 0.01), Vector3(fx, 1.01, fz - 0.3), Mk.glow(Color("#eef5ff"), 0.8))
	Mk.box(n, Vector3(fw - 0.1, 0.14, 0.004), Vector3(fx, 1.95, fz + 0.312), Mk.glow(Color("#2f62a3"), 1.2))
	_text(n, "시원한 음료 · 우유 · 요구르트", Vector3(fx, 1.95, fz + 0.316), 94, Color.WHITE, Mk.font_sign, 0.0011, 0.0, false)
	var plan := [["pet_l"], ["pet"], ["milk", "milk_s", "yakult5", "cupdrink"], ["can", "can_s"]]
	for k in 4:
		var y := 0.24 + k * 0.4
		Mk.box(n, Vector3(fw - 0.08, 0.012, 0.52), Vector3(fx, y, fz), Mk.mat(Color("#9aa0a6"), 0.4, 0.6))
		Goods.shelf(n, rng, plan[k], fx - fw / 2.0 + 0.06, fx + fw / 2.0 - 0.06, y + 0.006, fz + 0.25, 0.37, 0.45 if k < 2 else 0.2)
		Mk.box(n, Vector3(fw - 0.1, 0.035, 0.008), Vector3(fx, y - 0.005, fz + 0.27), Mk.mat(Color("#f4f3ee"), 0.6))
	for i in 4:
		Mk.box(n, Vector3(0.03, 1.62, 0.03), Vector3(fx - fw / 2.0 + 0.035 + i * (fw - 0.07) / 3.0, 1.01, fz + 0.3), alu)
	for i in 3:
		Mk.box(n, Vector3(0.016, 0.34, 0.02), Vector3(fx - fw / 2.0 + 0.62 + i * (fw - 0.07) / 3.0, 1.07, fz + 0.33), Mk.chrome())
	Mk.box(n, Vector3(fw - 0.08, 1.62, 0.006), Vector3(fx, 1.01, fz + 0.3), Mk.glass(Color(0.8, 0.88, 0.95, 0.12)))
	# an open chilled case on the right wall: 삼각김밥, sandwiches, lunch boxes (su_case)
	var cs := Node3D.new()
	cs.position = Vector3(x1 - 0.02, 0.08, CASE_Z)
	cs.rotation_degrees.y = -90.0
	n.add_child(cs)
	var cw := CASE_W
	Mk.box(cs, Vector3(cw, 0.62, 0.52), Vector3(0, 0.31, 0.26), Mk.mat(Color("#f2f3f4"), 0.4))
	Mk.box(cs, Vector3(cw, 1.2, 0.04), Vector3(0, 1.22, 0.02), Mk.mat(Color("#f2f3f4"), 0.4))
	Mk.box(cs, Vector3(cw, 0.08, 0.4), Vector3(0, 1.8, 0.2), Mk.mat(Color("#f2f3f4"), 0.4))
	Mk.box(cs, Vector3(cw - 0.1, 0.02, 0.3), Vector3(0, 1.755, 0.22), Mk.glow(Color("#f6fbff"), 1.8))
	Mk.box(cs, Vector3(cw, 0.12, 0.004), Vector3(0, 1.8, 0.402), Mk.mat(Color("#2f7d3a"), 0.5))
	Loft.text(cs, "삼각김밥 · 샌드위치 · 도시락", Vector3(0, 1.8, 0.405), cw - 0.14, 0.085, Color.WHITE, Mk.font_sign)
	for sg in [-1.0, 1.0]:
		Mk.box(cs, Vector3(0.03, 1.2, 0.5), Vector3(sg * (cw / 2.0 - 0.0125), 1.22, 0.2515), Mk.mat(Color("#dfe2e5"), 0.4))
	# flat shelves, a yellow price rail on each: lunch boxes, sandwiches, 삼각김밥 two deep
	for k in 3:
		var y := 0.66 + k * 0.36
		var sz := 0.42 - k * 0.07
		Mk.box(cs, Vector3(cw - 0.08, 0.015, sz), Vector3(0, y, 0.05 + sz / 2.0), Mk.mat(Color("#c9ced3"), 0.4, 0.5))
		Mk.box(cs, Vector3(cw - 0.08, 0.03, 0.006), Vector3(0, y + 0.0075, 0.05 + sz + 0.003), Mk.mat(Color("#f6e27a"), 0.6))
		Goods.shelf(cs, rng, [["dosirak"], ["sandwich"], ["kimbap"]][k], -cw / 2.0 + 0.06, cw / 2.0 - 0.06, y + 0.0075, 0.05 + sz - 0.012, 0.3, sz - 0.03, 0.0191)
	# the counter by the door (1.14.3, after real ones): an L. The long side runs toward the door, its
	# customer face lined with three slanted wire trays of gum, sweets and chocolate; a round corner of
	# open shelves; 1.14.4: no side back to the wall any more, you can walk round the end and stand behind it.
	# A white body on a dark plinth, a lime top. On top the
	# self-pay kiosk, the till (clerk's touch screen, the customer's screen on its back, scanner, printer,
	# the card pad facing you) and a can warmer; over it a lime header; behind it a lit display on the
	# wall and the 안전상비의약품 cabinet
	var cc := Vector3(8.1, 0.08, 3.4)
	var cr := 0.4
	var ct := Vector3(7.9, 0.08, (cc.z + 4.55) / 2.0)
	var cl := 4.55 - cc.z
	var lam := Mk.mat(Color("#f4f4f1"), 0.45)
	var lime := Mk.mat(Color("#8cc63f"), 0.32)
	var blk := Mk.mat(Color("#18191c"), 0.35, 0.2)
	var plinth := Mk.mat(Color("#26282c"), 0.6)
	var wire := Mk.mat(Color("#c3c8cd"), 0.3, 0.7)
	var whp := Mk.mat(Color("#f6f6f4"), 0.4)
	Mk.box(n, Vector3(cr - 0.06, 0.1, cl), ct + Vector3(0.03, 0.05, 0), plinth)
	Mk.box(n, Vector3(cr, 0.76, cl), ct + Vector3(0, 0.48, 0), lam)
	# the clerk's side: two drawers with a steel pull, a shelf of paper bags under them
	for k in 2:
		var dz := -0.28 + k * 0.56
		Mk.box(n, Vector3(0.006, 0.15, 0.53), ct + Vector3(cr / 2.0 + 0.003, 0.76, dz), whp)
		Mk.box(n, Vector3(0.016, 0.012, 0.16), ct + Vector3(cr / 2.0 + 0.012, 0.79, dz), Mk.chrome())
		Mk.box(n, Vector3(0.005, 0.5, 0.53), ct + Vector3(cr / 2.0 + 0.0028, 0.41, dz), Mk.mat(Color("#e6e7e6"), 0.5))
		Mk.box(n, Vector3(0.016, 0.12, 0.012), ct + Vector3(cr / 2.0 + 0.012, 0.56, dz + (0.21 if k == 0 else -0.21)), Mk.chrome())
	# one top over it all (no seams): 6 cm over the customer side, 2 cm over the clerk's
	var tr := cr + 0.06
	var top := PackedVector2Array([Vector2(-tr, 4.57 - cc.z), Vector2(0.02, 4.57 - cc.z), Vector2(0.02, -tr)])
	for k in 25:
		var t := 1.5 * PI - k * PI / 48.0
		top.append(Vector2(cos(t), sin(t)) * tr)
	_slab(n, top, cc + Vector3(0, 0.8775, 0), 0.035, lime)
	# the round corner: open quarter-round shelves with a wire rail on each
	var arc := PackedVector2Array([Vector2.ZERO])
	var arc_in := PackedVector2Array([Vector2.ZERO])
	for k in 25:
		var t := PI + k * PI / 48.0
		arc.append(Vector2(cos(t), sin(t)) * cr)
		arc_in.append(Vector2(cos(t), sin(t)) * (cr - 0.07))
	Mk.part(n, Goods.extrude(arc_in, 0.1), cc + Vector3(0, 0.05, 0), plinth, Vector3(90, 0, 0))
	for j in 4:
		var sy := 0.11 + j * 0.19
		Mk.part(n, Goods.extrude(arc, 0.02), cc + Vector3(0, sy, 0), lam, Vector3(90, 0, 0))
		if j > 0:
			var rim: Array = []
			for k in 13:
				var t := PI + k * PI / 24.0
				rim.append(cc + Vector3(cos(t) * (cr - 0.008), sy + 0.045, sin(t) * (cr - 0.008)))
			Mk.tube(n, rim, 0.003, wire, false)
			for k in 3:
				var t := PI + (k + 0.5) * PI / 6.0
				Mk.cyl(n, 0.0025, 0.035, cc + Vector3(cos(t) * (cr - 0.008), sy + 0.028, sin(t) * (cr - 0.008)), wire, Vector3.ZERO, -1.0, 6)
		# 1.16.0: as many as stand side by side along the curve (four of everything stood in each other)
		var many: int = [3, 2, 5, 4][j]
		for i in many:
			var t := PI + (i + 0.5) / many * PI / 2.0
			var g := cc + Vector3(cos(t), 0, sin(t)) * (0.305 if j != 1 else 0.29) + Vector3(0, sy + 0.01, 0)
			Goods.make(n, ["bag_s", "box", "gum", "choco"][j], g, [3, 6, 1, 8, 4][(i + j * 2) % 5], rad_to_deg(atan2(cos(t), sin(t))))
	# three slanted wire trays on the customer side: gum bottles, sweets, chocolate
	# the end panel behind the round shelves, facing the clerk's way in
	Mk.box(n, Vector3(0.014, 0.76, cr), Vector3(cc.x - 0.007, 0.56, cc.z - cr / 2.0), lam)
	var rk := ct + Vector3(-0.202, 0, 0)
	var tl := cl - 0.06
	for j in 3:
		var dz := 0.11 + j * 0.03
		var tv := Node3D.new()
		tv.position = rk + Vector3(0, 0.62 - j * 0.2, 0)
		tv.rotation_degrees.z = 14.0
		n.add_child(tv)
		Mk.box(tv, Vector3(dz, 0.006, tl), Vector3(-dz / 2.0, -0.003, 0), wire)
		for e in [-1.0, 1.0]:
			Mk.box(tv, Vector3(dz, 0.05, 0.006), Vector3(-dz / 2.0, 0.025, e * tl / 2.0), wire)
		Mk.box(tv, Vector3(0.006, 0.065, tl), Vector3(-dz, 0.0325, 0), wire)
		for k in 13:
			Mk.box(tv, Vector3(0.003, 0.06, 0.003), Vector3(-dz, 0.03, -tl / 2.0 + 0.01 + k * (tl - 0.02) / 12.0), wire)
		Mk.box(tv, Vector3(0.004, 0.022, tl - 0.12), Vector3(-dz - 0.004, 0.05, 0), Mk.mat(Color("#fff3b0"), 0.7))
		if j == 1:
			# 1.16.0: side by side by their own widths
			var row := ["bag_s", "box", "bag_s", "bag_s", "bag_s", "bag_s", "box", "bag_s"]
			var wide := -0.006
			for k in row:
				wide += (Goods.SIZE[k] as Vector3).x + 0.006
			var rz := -wide / 2.0
			for i in row.size():
				var gw: float = (Goods.SIZE[row[i]] as Vector3).x
				Goods.make(tv, row[i], Vector3(-0.075, 0, rz + gw / 2.0), [1, 4, 7, 2, 9, 0][i % 6], -90.0)
				rz += gw + 0.006
		for i in 9:
			var z := -0.468 + i * 0.117
			match j:
				0:
					Goods.make(tv, "gum", Vector3(-0.055, 0, z), [0, 2, 3, 9, 5, 7, 10][i % 7], -90.0)
				2:
					Goods.make(tv, "choco", Vector3(-0.06, 0, z - 0.02), [0, 11, 5, 8, 4, 2][i % 6], -90.0)
					Goods.make(tv, "choco", Vector3(-0.1, 0, z + 0.02), [11, 5, 8, 4, 2, 0][i % 6], -90.0)
	# the self-pay kiosk: a white stand, the tilted screen in a pivot (its face toward the customer)
	var kp := ct + Vector3(-0.06, 0.895, -0.4)
	Mk.box(n, Vector3(0.18, 0.02, 0.24), kp + Vector3(0, 0.01, 0), whp)
	Mk.soft(n, Vector3(0.12, 0.2, 0.24), kp + Vector3(0.02, 0.11, 0), whp, 0.02)
	Mk.box(n, Vector3(0.003, 0.05, 0.07), kp + Vector3(-0.0415, 0.1, 0.0), Mk.chrome())
	Mk.box(n, Vector3(0.003, 0.03, 0.006), kp + Vector3(-0.0435, 0.1, 0.0), Mk.mat(Color("#0c0d0f"), 0.6))
	_text(n, "코인", kp + Vector3(-0.0415, 0.15, 0.0), 30, Color("#3a3d42"), Mk.font_b, 0.0006, -90.0)
	var ks := Node3D.new()
	ks.position = kp + Vector3(-0.01, 0.36, 0)
	ks.rotation_degrees.y = -90.0
	n.add_child(ks)
	ks.rotate(Vector3(0, 0, 1), deg_to_rad(-16.0))
	Mk.soft(ks, Vector3(0.32, 0.26, 0.04), Vector3.ZERO, whp, 0.02)
	Mk.box(ks, Vector3(0.28, 0.22, 0.003), Vector3(0, 0, 0.0205), Mk.glow(Color("#f4f8fb"), 0.6))
	Mk.box(ks, Vector3(0.28, 0.05, 0.002), Vector3(0, 0.085, 0.0225), Mk.glow(Color("#6fae2a"), 0.8))
	_text(ks, "셀프 계산", Vector3(0, 0.085, 0.0245), 64, Color.WHITE, Mk.font_b, 0.0006, 0.0, false)
	for k in 4:
		Mk.box(ks, Vector3(0.11, 0.05, 0.002), Vector3(-0.065 + (k % 2) * 0.13, 0.025 - (k / 2) * 0.06, 0.0225), Mk.glow(Color("#dfe8ee"), 0.5))
	Mk.box(ks, Vector3(0.2, 0.035, 0.002), Vector3(0, -0.085, 0.0225), Mk.glow(Color("#2f6fd0"), 0.7))
	_text(ks, "코인으로 계산하기", Vector3(0, -0.085, 0.0245), 34, Color.WHITE, Mk.font_b, 0.0006, 0.0, false)
	# the till: white base, the clerk's touch screen toward the back, the customer's screen on its back
	var tp := ct + Vector3(0.05, 0.895, -0.09)
	Mk.box(n, Vector3(0.2, 0.06, 0.3), tp + Vector3(0.02, 0.03, 0), whp)
	Mk.box(n, Vector3(0.04, 0.14, 0.05), tp + Vector3(0.02, 0.13, 0), whp)
	var pos := Node3D.new()
	pos.position = tp + Vector3(0.04, 0.29, 0)
	pos.rotation_degrees.y = 90.0
	n.add_child(pos)
	pos.rotate(Vector3(0, 0, 1), deg_to_rad(14.0))
	Mk.box(pos, Vector3(0.34, 0.25, 0.03), Vector3.ZERO, whp)
	Mk.box(pos, Vector3(0.31, 0.21, 0.003), Vector3(0, 0, 0.0155), Mk.glow(Color("#e9f2f7"), 0.55))
	for k in 6:
		Mk.box(pos, Vector3(0.085, 0.04, 0.002), Vector3(-0.1 + (k % 3) * 0.1, 0.04 - (k / 3) * 0.06, 0.0175), Mk.glow([Color("#2f8fd0"), Color("#5fb36b"), Color("#f2a33a")][k % 3], 0.7))
	var cd := Node3D.new()
	cd.position = tp + Vector3(-0.01, 0.36, 0)
	cd.rotation_degrees.y = -90.0
	n.add_child(cd)
	cd.rotate(Vector3(0, 0, 1), deg_to_rad(-6.0))
	Mk.box(cd, Vector3(0.19, 0.12, 0.025), Vector3.ZERO, whp)
	Mk.box(cd, Vector3(0.17, 0.1, 0.003), Vector3(0, 0, 0.0135), Mk.glow(Color("#7fd6ff"), 0.6))
	_text(cd, "합계  0", Vector3(0, 0.0, 0.0155), 40, Color("#0c2a3a"), Mk.font_b, 0.0005, 0.0, false)
	# the scanner in its cradle, the receipt printer, the card pad facing the customer
	var sc := ct + Vector3(0.09, 0.895, 0.12)
	Mk.box(n, Vector3(0.08, 0.03, 0.08), sc + Vector3(0, 0.015, 0), blk)
	Mk.soft(n, Vector3(0.05, 0.13, 0.06), sc + Vector3(0, 0.1, 0), blk, 0.015, Vector3(0, 0, -12))
	Mk.soft(n, Vector3(0.06, 0.05, 0.08), sc + Vector3(-0.025, 0.175, 0), blk, 0.015, Vector3(0, 0, 30))
	Mk.box(n, Vector3(0.004, 0.03, 0.05), sc + Vector3(-0.05, 0.195, 0), Mk.glow(Color("#ff4a3d"), 1.2), Vector3(0, 0, 30))
	var pr := ct + Vector3(0.1, 0.895, 0.25)
	Mk.soft(n, Vector3(0.14, 0.11, 0.12), pr + Vector3(0, 0.055, 0), Mk.mat(Color("#2a2c31"), 0.5), 0.015)
	Mk.box(n, Vector3(0.07, 0.003, 0.09), pr + Vector3(-0.03, 0.111, 0), Mk.mat(Color("#121316"), 0.6))
	Mk.box(n, Vector3(0.03, 0.002, 0.07), pr + Vector3(-0.072, 0.1, 0), Mk.mat(Color("#fbfaf6"), 0.9), Vector3(0, 0, 70))
	var cp := ct + Vector3(-0.15, 0.895, 0.11)
	Mk.box(n, Vector3(0.12, 0.02, 0.09), cp + Vector3(0, 0.01, 0), blk)
	var cpp := Node3D.new()
	cpp.position = cp + Vector3(0, 0.05, 0)
	cpp.rotation_degrees.y = -90.0
	n.add_child(cpp)
	cpp.rotate(Vector3(0, 0, 1), deg_to_rad(-22.0))
	Mk.soft(cpp, Vector3(0.17, 0.1, 0.035), Vector3.ZERO, Mk.mat(Color("#2a2c31"), 0.45), 0.012)
	Mk.box(cpp, Vector3(0.06, 0.035, 0.002), Vector3(-0.035, 0.025, 0.0185), Mk.glow(Color("#9fd8ff"), 0.6))
	for k in 12:
		Mk.box(cpp, Vector3(0.012, 0.008, 0.002), Vector3(0.02 + (k % 3) * 0.016, 0.03 - (k / 3) * 0.016, 0.0185), Mk.mat(Color("#c9ccd0"), 0.5))
	Mk.box(cpp, Vector3(0.06, 0.004, 0.002), Vector3(-0.035, -0.03, 0.0185), Mk.mat(Color("#0c0d0f"), 0.6))
	# a can warmer at the end: a black cabinet, hollow, lit warm inside, a glass door in a silver frame,
	# two wire shelves of cans
	var wp := ct + Vector3(0.0, 0.895, 0.45)
	var wb := Mk.mat(Color("#1f2125"), 0.45)
	var sil := Mk.mat(Color("#b9bec4"), 0.3, 0.7)
	Mk.box(n, Vector3(0.3, 0.03, 0.2), wp + Vector3(0, 0.015, 0), wb)
	Mk.box(n, Vector3(0.3, 0.05, 0.2), wp + Vector3(0, 0.335, 0), wb)
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.3, 0.28, 0.014), wp + Vector3(0, 0.17, sg * 0.093), wb)
	Mk.box(n, Vector3(0.014, 0.28, 0.172), wp + Vector3(0.143, 0.17, 0), wb)
	Mk.box(n, Vector3(0.004, 0.26, 0.16), wp + Vector3(0.134, 0.17, 0), Mk.glow(Color("#ffb45a"), 0.9))
	Mk.box(n, Vector3(0.26, 0.004, 0.16), wp + Vector3(0, 0.306, 0), Mk.glow(Color("#ffd9a0"), 1.2))
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.012, 0.3, 0.012), wp + Vector3(-0.152, 0.17, sg * 0.094), sil)
		Mk.box(n, Vector3(0.012, 0.012, 0.2), wp + Vector3(-0.152, 0.17 + sg * 0.144, 0), sil)
	Mk.box(n, Vector3(0.003, 0.276, 0.176), wp + Vector3(-0.152, 0.17, 0), Mk.glass(Color(1.0, 0.88, 0.7, 0.14)))
	Mk.box(n, Vector3(0.012, 0.08, 0.012), wp + Vector3(-0.16, 0.2, 0.075), sil)
	Mk.box(n, Vector3(0.004, 0.04, 0.19), wp + Vector3(-0.152, 0.335, 0), Mk.mat(Color("#c8323d"), 0.6))
	_text(n, "따뜻한 음료", wp + Vector3(-0.155, 0.335, 0), 40, Color.WHITE, Mk.font_pen, 0.0006, -90.0, false)
	for k in 2:
		var shy := 0.03 + k * 0.14
		Mk.box(n, Vector3(0.26, 0.004, 0.17), wp + Vector3(0, shy, 0), wire)
		for i in 3:
			Goods.make(n, "can_s", wp + Vector3(-0.06, shy + 0.002, -0.056 + i * 0.056), [1, 3, 7][i] + k, -90.0)
			Goods.make(n, "can_s", wp + Vector3(0.03, shy + 0.002, -0.056 + i * 0.056), [7, 1, 3][i] + k, -90.0)
	# the lime header over the counter and a purple rail under it
	# (1.14.4: in front of the counter's edge, 25 cm clear of the lamp behind it)
	var hx := 7.74
	Mk.box(n, Vector3(0.06, 0.24, 1.62), Vector3(hx, 2.06, 3.77), lime)
	Mk.box(n, Vector3(0.07, 0.018, 1.62), Vector3(hx, 1.931, 3.77), Mk.mat(Color("#5a2d82"), 0.5))
	_text(n, "계산대", Vector3(hx - 0.032, 2.06, 3.5), 150, Color.WHITE, Mk.font_pen, 0.0009, -90.0)
	for k in 3:
		var ic := Vector3(hx - 0.032, 2.06, 4.0 + k * 0.17)
		Mk.cyl(n, 0.055, 0.003, ic, Mk.mat(Color("#f4f4f1"), 0.5), Vector3(0, 0, 90), -1.0, 20)
		Mk.cyl(n, 0.03, 0.003, ic + Vector3(-0.002, 0, 0), Mk.mat(Color("#6fae2a"), 0.5), Vector3(0, 0, 90), -1.0 if k != 1 else 0.03, 4 if k == 1 else 16)
	# behind the counter: a lit display on the wall (gum, chocolate, small things), a screen over it
	# (1.14.4: let into the wall with the goods in sight, the screen right over it, under the header)
	var dpz := (nz.x + nz.y) / 2.0
	var dpw := nz.y - nz.x
	var dph := ny.y - ny.x
	var dpy := (ny.x + ny.y) / 2.0
	var dpm := Mk.mat(Color("#2a2c31"), 0.5)
	Mk.box(n, Vector3(0.01, dph + 0.02, dpw + 0.02), Vector3(x1 + 0.125, dpy, dpz), Mk.mat(Color("#eef1f3"), 0.6))
	for sg in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.16, dph + 0.024, 0.012), Vector3(x1 + 0.05, dpy, dpz + sg * (dpw / 2.0 + 0.005)), dpm)
		Mk.box(n, Vector3(0.16, 0.012, dpw + 0.02), Vector3(x1 + 0.05, dpy + sg * (dph / 2.0 + 0.005), dpz), dpm)
		Mk.box(n, Vector3(0.016, dph + 0.06, 0.022), Vector3(x1 - 0.018, dpy, dpz + sg * (dpw / 2.0 + 0.015)), dpm)
		Mk.box(n, Vector3(0.016, 0.022, dpw + 0.05), Vector3(x1 - 0.018, dpy + sg * (dph / 2.0 + 0.015), dpz), dpm)
	for k in 3:
		var sy := ny.x + 0.004 + k * 0.212
		if k > 0:
			Mk.box(n, Vector3(0.13, 0.008, dpw), Vector3(x1 + 0.055, sy - 0.004, dpz), Mk.mat(Color("#c9ced3"), 0.4, 0.4))
		Mk.box(n, Vector3(0.006, 0.008, dpw - 0.04), Vector3(x1 + 0.002, sy + 0.198, dpz), Mk.glow(Color("#f6fbff"), 2.0))
		Mk.box(n, Vector3(0.004, 0.024, dpw - 0.01), Vector3(x1 - 0.0105, sy + 0.004, dpz), Mk.mat(Color("#fff3b0"), 0.6))
		for i in 6:
			var what: String = ["gum", "choco", "box"][(i + k) % 3]
			for b in (1 if what == "box" else 2):
				Goods.make(n, what, Vector3(x1 + 0.034 + b * 0.058, sy, dpz - 0.305 + i * 0.122), (i * 5 + k * 3) % 12, -90.0)
	var mn := Vector3(x1 - 0.035, 1.78, dpz)
	Mk.box(n, Vector3(0.04, 0.24, 0.5), mn, blk)
	Mk.box(n, Vector3(0.004, 0.21, 0.47), mn + Vector3(-0.0205, 0, 0), Mk.glow(Color("#ffcf5a"), 0.6))
	Mk.box(n, Vector3(0.002, 0.08, 0.43), mn + Vector3(-0.0235, 0.05, 0), Mk.glow(Color("#d8453f"), 0.7))
	Loft.text(n, "오늘의 행사 상품", mn + Vector3(-0.0255, 0.05, 0), 0.38, 0.065, Color.WHITE, Mk.font_pen, -90.0, false)
	Loft.text(n, "1+1 · 2+1", mn + Vector3(-0.0235, -0.048, 0), 0.34, 0.085, Color("#c8262b"), Mk.font_pen, -90.0, false)
	# the 안전상비의약품 cabinet on the wall by the window: grey steel, a glass door, a green cross on top
	var mc := Vector3(x1 - 0.1, 0.08, 4.46)
	Mk.box(n, Vector3(0.2, 0.6, 0.36), mc + Vector3(0, 1.3, 0), Mk.mat(Color("#b9bec4"), 0.35, 0.6))
	Mk.box(n, Vector3(0.004, 0.52, 0.3), mc + Vector3(-0.101, 1.3, 0), Mk.glass(Color(0.85, 0.92, 1.0, 0.18)))
	for k in 3:
		var sy := 1.08 + k * 0.17
		Mk.box(n, Vector3(0.17, 0.005, 0.32), mc + Vector3(0.0, sy, 0), Mk.mat(Color("#dfe2e5"), 0.4))
		for i in 4:
			Mk.box(n, Vector3(0.06, 0.1, 0.06), mc + Vector3(-0.01, sy + 0.05, -0.105 + i * 0.07), Mk.mat([Color("#f4f4f1"), Color("#3f8fd0"), Color("#e85a5a"), Color("#f2c04a")][(i + k) % 4], 0.6))
	Mk.box(n, Vector3(0.01, 0.06, 0.012), mc + Vector3(-0.106, 1.3, 0.13), Mk.chrome())
	Mk.box(n, Vector3(0.12, 0.12, 0.36), mc + Vector3(0, 1.67, 0), Mk.mat(Color("#f4f4f1"), 0.5))
	Mk.box(n, Vector3(0.004, 0.025, 0.07), mc + Vector3(-0.062, 1.67, -0.12), Mk.mat(Color("#2f9a52"), 0.5))
	Mk.box(n, Vector3(0.004, 0.07, 0.025), mc + Vector3(-0.062, 1.67, -0.12), Mk.mat(Color("#2f9a52"), 0.5))
	_text(n, "안전상비의약품", mc + Vector3(-0.064, 1.67, 0.04), 46, Color("#2f7d3a"), Mk.font_b, 0.0007, -90.0)
	# eat-in bar along the front glass with two stools and the ramen cooker (su_ramen; made over in 1.16.0)
	var bar := Vector3(5.73, 0.08, 4.49)
	_window_bar(n, bar)
	for k in 2:
		_bar_stool(n, Vector3((SEATS[2 + k][0] as Vector3).x, 0.08, (SEATS[2 + k][0] as Vector3).z))
	_ramen_cooker(n, bar + Vector3(-0.385, 1.0, 0.005))
	# 1.14.3: the eating room at the back (z -1.4..0.4), through an opening at the back left: white
	# panelled walls; the cup-noodle rack by the door; along the back wall a run of white cabinets with
	# the hot-water boiler, two microwaves, a sink for ramen broth and three bins built in; a white table
	# with two chairs; a cassette air conditioner and a lamp panel in the ceiling
	var ez := -1.4
	var ecz := (ez + z0) / 2.0
	var ed := z0 - ez
	var pw := Mk.mat(Color("#f2f2ef"), 0.6)
	var groove := Mk.mat(Color("#d6d6d1"), 0.7)
	Mk.box(n, Vector3(w, 0.02, ed), Vector3(cx, 0.07, ecz), Mk.tex_mat(ft, 0.5, Vector3(w * 1.6, ed * 1.6, 1)))
	Mk.box(n, Vector3(w, 0.02, ed), Vector3(cx, 2.2, ecz), Mk.mat(Color("#f0efea"), 0.8))
	Mk.box(n, Vector3(0.02, 2.12, ed), Vector3(x0, 1.13, ecz), pw)
	Mk.box(n, Vector3(0.02, 2.12, ed), Vector3(x1, 1.13, ecz), pw)
	Mk.box(n, Vector3(w, 2.12, 0.02), Vector3(cx, 1.13, ez), pw)
	Mk.box(n, Vector3(x1 - 6.42, 2.12, 0.004), Vector3((x1 + 6.42) / 2.0, 1.13, z0 - 0.012), pw)
	Mk.box(n, Vector3(5.6 - x0, 2.12, 0.004), Vector3((x0 + 5.6) / 2.0, 1.13, z0 - 0.012), pw)
	# the panels' seams: every 30 cm on the back and right walls and the wall to the shop
	for k in 11:
		Mk.box(n, Vector3(0.006, 2.1, 0.003), Vector3(x0 + 0.3 + k * 0.3, 1.13, ez + 0.012), groove)
	for k in 5:
		Mk.box(n, Vector3(0.003, 2.1, 0.006), Vector3(x1 - 0.012, 1.13, ez + 0.3 + k * 0.3), groove)
	for k in 7:
		Mk.box(n, Vector3(0.006, 2.1, 0.003), Vector3(6.6 + k * 0.3, 1.13, z0 - 0.016), groove)
	Mk.box(n, Vector3(w, 0.08, 0.012), Vector3(cx, 0.12, ez + 0.016), Mk.mat(Color("#c9c9c4"), 0.6))
	Mk.box(n, Vector3(0.012, 0.08, ed), Vector3(x1 - 0.016, 0.12, ecz), Mk.mat(Color("#c9c9c4"), 0.6))
	# the opening from the shop: white jambs and a head
	for jx in [5.62, 6.4]:
		Mk.box(n, Vector3(0.05, 2.0, 0.06), Vector3(jx, 1.07, z0), whp)
	Mk.box(n, Vector3(0.83, 0.05, 0.06), Vector3(6.01, 2.07, z0), whp)
	# (1.23: 문 위의 벽에 붙는다. 전에는 문 가운데에 걸려 있어 뒤에서 보면 파란 띠였다)
	Mk.box(n, Vector3(0.62, 0.086, 0.008), Vector3(6.01, 2.139, z0 + 0.015), Mk.mat(Color("#2f6fd0"), 0.5))
	_text(n, "먹고 가는 곳", Vector3(6.01, 2.139, z0 + 0.0205), 62, Color.WHITE, Mk.font_sign, 0.0011)
	_su_rack(n, rng, [["bag_w"], ["bowl", "cup"], ["cup"], ["rice", "tuna"], ["cup", "bowl"]], Vector3(x0 + 0.02, 0.08, 0.375), 90.0, 1.0, 0.36, 1.72, 5, "라면 · 즉석식품")
	# the cabinet run along the back wall: local +x runs right, +z is its front
	var kb := Node3D.new()
	kb.position = Vector3(5.64, 0.08, ez + 0.012)
	n.add_child(kb)
	var kl := x1 - 0.02 - kb.position.x
	var kw := Mk.mat(Color("#f7f7f5"), 0.4)
	var ktop := Mk.mat(Color("#e4e4e0"), 0.35)
	var steel := Mk.mat(Color("#c7cbd0"), 0.25, 0.75)
	var dk := Mk.mat(Color("#2a2c30"), 0.5)
	Mk.box(kb, Vector3(kl - 0.02, 0.08, 0.5), Vector3(kl / 2.0, 0.04, 0.24), Mk.mat(Color("#cfcfca"), 0.6))
	# 1.14.4: the run goes on to the left wall, where the rack used to stand; paper cups in the corner
	var lw := kb.position.x - x0 - 0.012
	Mk.box(kb, Vector3(lw, 0.8, 0.56), Vector3(-lw / 2.0, 0.48, 0.28), kw)
	Mk.box(kb, Vector3(lw, 0.08, 0.5), Vector3(-lw / 2.0, 0.04, 0.24), Mk.mat(Color("#cfcfca"), 0.6))
	Mk.box(kb, Vector3(lw - 0.006, 0.03, 0.6), Vector3(-lw / 2.0 - 0.003, 0.895, 0.3), ktop)
	Mk.box(kb, Vector3(lw - 0.02, 0.74, 0.006), Vector3(-lw / 2.0, 0.48, 0.563), kw)
	for cupst in [[-0.34, 0.2, 5], [-0.22, 0.17, 8], [-0.3, 0.33, 3]]:
		for k in int(cupst[2]):
			Mk.cyl(kb, 0.037, 0.02, Vector3(float(cupst[0]), 0.92 + k * 0.016, float(cupst[1])), Mk.mat(Color("#f7f5ef") if k % 2 == 0 else Color("#ebe8df"), 0.8), Vector3.ZERO, 0.034, 20)
	# 1.14.4: the body and the top are cut out for the sink (x SX0..SX1, z SZ0..SZ1), so its basin goes down
	var sk := Vector3(1.81, 0.91, 0.31)
	var sa := 0.2
	var sb2 := 0.15
	for pc in [[0.0, sk.x - sa - 0.03], [sk.x + sa + 0.03, kl]]:
		Mk.box(kb, Vector3(float(pc[1]) - float(pc[0]), 0.8, 0.56), Vector3((float(pc[0]) + float(pc[1])) / 2.0, 0.48, 0.28), kw)
	Mk.box(kb, Vector3(sa * 2.0 + 0.06, 0.56, 0.56), Vector3(sk.x, 0.36, 0.28), kw)
	Mk.box(kb, Vector3(sa * 2.0 + 0.06, 0.24, 0.02), Vector3(sk.x, 0.76, 0.55), kw)
	for pc in [[-0.005, sk.x - sa], [sk.x + sa, kl + 0.005]]:
		Mk.box(kb, Vector3(float(pc[1]) - float(pc[0]), 0.03, 0.6), Vector3((float(pc[0]) + float(pc[1])) / 2.0, 0.895, 0.3), ktop)
	Mk.box(kb, Vector3(sa * 2.0, 0.03, sk.z - sb2), Vector3(sk.x, 0.895, (sk.z - sb2) / 2.0), ktop)
	Mk.box(kb, Vector3(sa * 2.0, 0.03, 0.6 - sk.z - sb2), Vector3(sk.x, 0.895, (0.6 + sk.z + sb2) / 2.0), ktop)
	# doors: two under the boiler and microwaves, one under the sink, three bins with slots
	var doors := [[0.02, 0.5], [0.52, 1.0], [1.02, 1.5], [1.52, 2.1]]
	for d0 in doors:
		var dw: float = d0[1] - d0[0] - 0.012
		var dx: float = (d0[0] + d0[1]) / 2.0
		Mk.box(kb, Vector3(dw, 0.74, 0.006), Vector3(dx, 0.48, 0.563), kw)
		Mk.box(kb, Vector3(0.012, 0.16, 0.02), Vector3(dx + dw / 2.0 - 0.05, 0.7, 0.575), steel)
	var bins := [["일반쓰레기", Color("#4a4d52")], ["플라스틱", Color("#2f7fd0")], ["캔 · 병", Color("#4f9a3a")]]
	var bw := (kl - 2.12) / 3.0
	for i in 3:
		var bx := 2.12 + bw * (i + 0.5)
		Mk.box(kb, Vector3(bw - 0.012, 0.74, 0.006), Vector3(bx, 0.48, 0.563), kw)
		Mk.box(kb, Vector3(bw - 0.08, 0.09, 0.004), Vector3(bx, 0.74, 0.5665), dk)
		Mk.box(kb, Vector3(bw - 0.06, 0.012, 0.012), Vector3(bx, 0.795, 0.566), Mk.mat(bins[i][1], 0.5))
		_text(kb, str(bins[i][0]), Vector3(bx, 0.62, 0.567), 44, bins[i][1], Mk.font_b, 0.0009)
		Mk.box(kb, Vector3(0.04, 0.012, 0.02), Vector3(bx, 0.2, 0.575), steel)
	# the hot-water boiler: a steel body, a black panel with the red light, a tap, a drip tray
	var hb := Vector3(0.27, 0.91, 0.3)
	Mk.soft(kb, Vector3(0.32, 0.5, 0.34), hb + Vector3(0, 0.25, 0), steel, 0.03)
	Mk.box(kb, Vector3(0.24, 0.16, 0.004), hb + Vector3(0, 0.38, 0.172), Mk.mat(Color("#141518"), 0.2, 0.2))
	Mk.box(kb, Vector3(0.1, 0.03, 0.002), hb + Vector3(-0.05, 0.42, 0.175), Mk.mat(Color("#0e2230"), 0.3))
	_text(kb, "98℃", hb + Vector3(-0.05, 0.42, 0.177), 34, Color("#ff6a4e"), Mk.dot_b, 0.0006, 0.0, false)
	Mk.sph(kb, 0.012, hb + Vector3(0.07, 0.42, 0.175), Mk.glow(Color("#ff3b30"), 1.6), Vector3(1, 1, 0.4), 10)
	Mk.box(kb, Vector3(0.2, 0.05, 0.003), hb + Vector3(0, 0.34, 0.175), Mk.mat(Color("#c8323d"), 0.6))
	_text(kb, "뜨거운 물", hb + Vector3(0, 0.34, 0.177), 40, Color.WHITE, Mk.font_b, 0.0007, 0.0, false)
	Mk.box(kb, Vector3(0.06, 0.04, 0.06), hb + Vector3(0, 0.27, 0.19), steel)
	Mk.cyl(kb, 0.01, 0.05, hb + Vector3(0, 0.235, 0.205), Mk.chrome(), Vector3.ZERO, -1.0, 10)
	Mk.box(kb, Vector3(0.05, 0.02, 0.03), hb + Vector3(0, 0.3, 0.215), Mk.mat(Color("#2a2c30"), 0.5))
	Mk.box(kb, Vector3(0.22, 0.02, 0.12), hb + Vector3(0, 0.01, 0.2), steel)
	Mk.box(kb, Vector3(0.2, 0.004, 0.1), hb + Vector3(0, 0.021, 0.2), Mk.mat(Color("#3a3d42"), 0.4, 0.5))
	# two microwaves: white, a dark glass door, a dial panel with a display
	for i in 2:
		var mw := Vector3(0.76 + i * 0.5, 0.91, 0.26)
		Mk.soft(kb, Vector3(0.46, 0.27, 0.36), mw + Vector3(0, 0.135, 0), Mk.mat(Color("#eeeeec"), 0.4), 0.015)
		Mk.box(kb, Vector3(0.31, 0.21, 0.004), mw + Vector3(-0.06, 0.135, 0.181), Mk.mat(Color("#17191c"), 0.1, 0.2))
		Mk.box(kb, Vector3(0.26, 0.16, 0.002), mw + Vector3(-0.06, 0.135, 0.184), Mk.mat(Color("#2b2e33"), 0.25))
		Mk.box(kb, Vector3(0.012, 0.16, 0.02), mw + Vector3(0.09, 0.135, 0.192), Mk.mat(Color("#c9cbce"), 0.4, 0.5))
		Mk.box(kb, Vector3(0.09, 0.03, 0.002), mw + Vector3(0.165, 0.22, 0.181), Mk.mat(Color("#0e2230"), 0.3))
		_text(kb, "0:30", mw + Vector3(0.165, 0.22, 0.183), 30, Color("#7fd6ff"), Mk.dot_b, 0.0006, 0.0, false)
		Mk.cyl(kb, 0.028, 0.012, mw + Vector3(0.165, 0.13, 0.186), Mk.mat(Color("#d9dadc"), 0.4), Vector3(90, 0, 0), -1.0, 18)
		Mk.box(kb, Vector3(0.05, 0.02, 0.002), mw + Vector3(0.165, 0.06, 0.181), Mk.mat(Color("#2f6fd0"), 0.5))
	# the sink for the broth: a steel basin 17 cm deep with round corners, a flat rim on the top, the strainer
	# at the bottom, a gooseneck tap with its lever, a sign over it
	var deep := -0.17
	Mk.part(kb, Loft.skin([Loft.rr(sa + 0.022, sb2 + 0.022, 0.045, 0.0), Loft.rr(sa + 0.02, sb2 + 0.02, 0.043, 0.004), Loft.rr(sa - 0.008, sb2 - 0.008, 0.04, 0.004), Loft.rr(sa - 0.014, sb2 - 0.014, 0.036, -0.004),
		Loft.rr(sa - 0.022, sb2 - 0.022, 0.034, deep + 0.03), Loft.rr(sa - 0.03, sb2 - 0.03, 0.03, deep + 0.012), Loft.rr(sa - 0.05, sb2 - 0.05, 0.02, deep + 0.004), Loft.rr(0.045, 0.045, 0.045, deep), Loft.pt(Vector3(0, deep, 0), 24)], [1, 2]), sk, Mk.mat(Color("#b4b9bf"), 0.28, 0.75))
	Mk.part(kb, Goods.lathe([Vector2(0.046, 0.0005), Vector2(0.044, 0.003), Vector2(0.036, 0.003), Vector2(0.034, 0.0005)], 28), sk + Vector3(0, deep, 0), Mk.chrome())
	Mk.cyl(kb, 0.035, 0.002, sk + Vector3(0, deep + 0.001, 0), Mk.mat(Color("#17191b"), 0.7), Vector3.ZERO, -1.0, 24)
	for k in 8:
		var a := k * TAU / 8.0
		Mk.cyl(kb, 0.0035, 0.0015, sk + Vector3(cos(a) * 0.022, deep + 0.0025, sin(a) * 0.022), steel, Vector3.ZERO, -1.0, 8)
	Mk.cyl(kb, 0.008, 0.012, sk + Vector3(0, deep + 0.007, 0), Mk.chrome(), Vector3.ZERO, -1.0, 12)
	var tz := -0.215
	Mk.cyl(kb, 0.024, 0.01, sk + Vector3(0, 0.005, tz), Mk.chrome(), Vector3.ZERO, 0.027, 18)
	Mk.cyl(kb, 0.017, 0.07, sk + Vector3(0, 0.04, tz), Mk.chrome(), Vector3.ZERO, -1.0, 16)
	var neck: Array = [sk + Vector3(0, 0.06, tz)]
	for k in 10:
		var a := k * PI / 9.0
		neck.append(sk + Vector3(0, 0.23 + sin(a) * 0.085, tz + (1.0 - cos(a)) * 0.085))
	neck.append(sk + Vector3(0, 0.175, tz + 0.17))
	Mk.tube(kb, neck, 0.011, Mk.chrome(), false)
	Mk.cyl(kb, 0.0135, 0.025, sk + Vector3(0, 0.168, tz + 0.17), Mk.chrome(), Vector3.ZERO, -1.0, 14)
	Mk.cyl(kb, 0.007, 0.07, sk + Vector3(0.045, 0.062, tz), Mk.chrome(), Vector3(0, 0, 72), -1.0, 12)
	# the two notices over it, the same height, their words inside the boards
	var nt := [[sk.x, 0.6, Color("#f6e27a"), "국물은 여기에 버려 주세요", Color("#3a2a10")], [2.12 + bw * 1.5, 0.6, Color("#2f6fd0"), "다 먹은 그릇은 나눠서 버려요", Color.WHITE]]
	for t in nt:
		Mk.box(kb, Vector3(float(t[1]), 0.13, 0.006), Vector3(float(t[0]), 1.5, 0.006), Mk.mat(t[2], 0.55))
		Loft.text(kb, str(t[3]), Vector3(float(t[0]), 1.5, 0.0105), float(t[1]) - 0.08, 0.06, t[4], Mk.font_b)
	# on the bins' top: a box of napkins, a cup of chopsticks and forks
	var nb := Vector3(2.4, 0.91, 0.3)
	Mk.box(kb, Vector3(0.2, 0.08, 0.12), nb + Vector3(0, 0.04, 0), Mk.mat(Color("#f4f1ea"), 0.7))
	Mk.box(kb, Vector3(0.1, 0.004, 0.03), nb + Vector3(0, 0.082, 0), Mk.mat(Color("#2f6fd0"), 0.5))
	Mk.box(kb, Vector3(0.05, 0.03, 0.01), nb + Vector3(0, 0.095, 0), Mk.mat(Color("#fbfaf6"), 0.9), Vector3(0, 0, 8))
	Mk.cyl(kb, 0.04, 0.12, nb + Vector3(0.24, 0.06, 0), Mk.mat(Color("#c9ccd0"), 0.3, 0.6), Vector3.ZERO, -1.0, 16)
	for k in 6:
		Mk.cyl(kb, 0.003, 0.2, nb + Vector3(0.22 + (k % 3) * 0.02, 0.15, -0.015 + (k / 3) * 0.03), Mk.mat(Color("#e9d7b0"), 0.7), Vector3((k - 3) * 2.0, 0, (k % 3 - 1) * 3.0), -1.0, 5)
	# 1.14.4: a narrow table along the wall to the shop with two round stools tucked half under it, so that
	# the sink and the bins across from it can be reached (the old table and chairs stood against them)
	var tb := Vector3(8.02, 0.08, 0.19)
	Mk.soft(n, Vector3(1.34, 0.032, 0.38), tb + Vector3(0, 0.74, 0), Mk.mat(Color("#f6f6f4"), 0.35), 0.012)
	Mk.box(n, Vector3(1.26, 0.05, 0.02), tb + Vector3(0, 0.7, 0.16), Mk.mat(Color("#d9d9d5"), 0.5))
	for lx in [-0.6, 0.6]:
		Mk.box(n, Vector3(0.03, 0.72, 0.03), tb + Vector3(lx, 0.362, -0.13), Mk.mat(Color("#d9dadc"), 0.3, 0.6))
		Mk.box(n, Vector3(0.03, 0.72, 0.03), tb + Vector3(lx, 0.362, 0.15), Mk.mat(Color("#d9dadc"), 0.3, 0.6))
		Mk.box(n, Vector3(0.025, 0.025, 0.25), tb + Vector3(lx, 0.12, 0.01), Mk.mat(Color("#d9dadc"), 0.3, 0.6))
	Mk.soft(n, Vector3(0.16, 0.09, 0.1), tb + Vector3(0.0, 0.801, 0.1), Mk.mat(Color("#f4f1ea"), 0.7), 0.012)
	Mk.box(n, Vector3(0.09, 0.003, 0.02), tb + Vector3(0.0, 0.847, 0.1), Mk.mat(Color("#2f6fd0"), 0.5))
	Mk.box(n, Vector3(0.05, 0.03, 0.008), tb + Vector3(0.0, 0.858, 0.1), Mk.mat(Color("#fbfaf6"), 0.9), Vector3(0, 0, 8))
	for i in 2:
		var ch := Vector3(tb.x - 0.31 + i * 0.62, 0.08, -0.06)
		var tub := Mk.mat(Color("#c3c7cb"), 0.3, 0.7)
		Mk.part(n, Goods.lathe([Vector2(0.15, 0.425), Vector2(0.158, 0.432), Vector2(0.158, 0.452), Vector2(0.148, 0.462), Vector2(0.1, 0.466), Vector2(0, 0.467)], 30), ch, Mk.mat(Color("#f6f6f4"), 0.4))
		Mk.cyl(n, 0.15, 0.004, ch + Vector3(0, 0.425, 0), Mk.mat(Color("#8f9398"), 0.5), Vector3.ZERO, -1.0, 28)
		for k in 4:
			var a := PI / 4.0 + k * PI / 2.0
			Mk.tube(n, [ch + Vector3(cos(a) * 0.1, 0.424, sin(a) * 0.1), ch + Vector3(cos(a) * 0.158, 0.0, sin(a) * 0.158)], 0.0105, tub)
		var ring2: Array = []
		for k in 24:
			ring2.append(ch + Vector3(cos(TAU * k / 24.0) * 0.138, 0.15, sin(TAU * k / 24.0) * 0.138))
		Mk.tube(n, ring2, 0.007, tub, true)
	# the ceiling: a lamp panel and a cassette air conditioner
	Mk.box(n, Vector3(1.3, 0.025, 0.3), Vector3(6.3, 2.18, -0.5), lamp_glow("super", Color("#f6fbff"), 2.2))
	Mk.box(n, Vector3(1.34, 0.02, 0.34), Vector3(6.3, 2.188, -0.5), alu)
	vent_square(n, Vector3(6.3, 2.19, -1.1), 0.32)
	# (the two air conditioners and their controller: shop_air)
	Goods.bake_into(n)
	Mk.merge(n)
	_su_lights = [_light(Vector3(6.2, 1.95, 1.6), 3.4, 0.95, Color(1.0, 0.98, 0.95)), _light(Vector3(7.5, 1.95, 3.6), 3.4, 0.95, Color(1.0, 0.98, 0.95)), _light(Vector3(6.95, 1.95, -0.5), 2.8, 0.9, Color(1.0, 0.98, 0.95))]
	for l in _su_lights:
		lamp_add("super", l)
	# walls and fixtures you bump into, and where you buy
	_block(Vector3(0.1, 2.4, z1 + 1.4), Vector3(x0 - 0.04, 1.2, (z1 - 1.4) / 2.0))
	_block(Vector3(0.1, 2.4, z1 + 1.4), Vector3(x1 + 0.04, 1.2, (z1 - 1.4) / 2.0))
	_block(Vector3(x1 - 6.38, 2.4, 0.1), Vector3((x1 + 6.38) / 2.0, 1.2, z0 - 0.04))
	_block(Vector3(5.63 - x0, 2.4, 0.1), Vector3((x0 + 5.63) / 2.0, 1.2, z0 - 0.04))
	_block(Vector3(w, 2.4, 0.1), Vector3(cx, 1.2, -1.44))
	_block(Vector3(0.39, 1.8, 1.02), Vector3(x0 + 0.195, 0.9, -0.13))
	_block(Vector3(w, 1.1, 0.6), Vector3(cx, 0.55, -1.1))
	_block(Vector3(1.36, 0.9, 0.46), Vector3(8.03, 0.45, 0.17))
	_block(Vector3(0.37, 1.8, 2.4), Vector3(x0 + 0.185, 0.9, 2.1))
	_block(Vector3(isle_w, 1.4, ISLE_L + 0.13), Vector3(ISLE.x, 0.7, ISLE.y + ISLE_L / 2.0 + 0.051))
	_block(Vector3(fw, 2.0, 0.64), Vector3(fx, 1.0, fz))
	_block(Vector3(0.54, 1.8, CASE_W), Vector3(x1 - 0.27, 0.9, CASE_Z))
	# the counter: the straight part with its trays, the round end in two steps; behind it there is room for one
	_block(Vector3(0.5, 1.1, 1.4), Vector3(7.85, 0.55, 4.1))
	_block(Vector3(0.32, 1.1, 0.2), Vector3(7.94, 0.55, 3.3))
	_block(Vector3(0.17, 1.1, 0.16), Vector3(8.015, 0.55, 3.12))
	_block(Vector3(0.2, 1.9, 0.36), Vector3(x1 - 0.1, 0.95, 4.46))
	_block(Vector3(BAR_W, 1.0, 0.34), Vector3(bar.x, 0.5, bar.z))
	_usable("su_snack", Vector3(0.1, 1.2, 2.2), Vector3(x0 + 0.41, 1.0, 2.1))
	_usable("su_fridge", Vector3(fw - 0.1, 1.4, 0.1), Vector3(fx, 1.0, fz + 0.37))
	_usable("su_case", Vector3(0.1, 1.0, CASE_W - 0.08), Vector3(x1 - 0.57, 1.0, CASE_Z))
	_usable("su_ramen", Vector3(BAR_W, 0.5, 0.1), Vector3(bar.x, 1.15, bar.z - 0.2))


const BAR_W := 1.08


## 1.16.0: the bar by the window: a top of three oak boards between two steel frames, a brass-coloured foot
## rail, and on it napkins, chopsticks, a stack of paper bowls and two cup noodles. at: the floor under its middle.
func _window_bar(n: Node3D, at: Vector3) -> void:
	var steel := Mk.mat(Color("#33373c"), 0.45, 0.5)
	var edge := Mk.mat(Color("#8d6a40"), 0.55)
	for k in 3:
		Mk.soft(n, Vector3(BAR_W - 0.02, 0.036, 0.111), at + Vector3(0, 0.982, -0.112 + k * 0.112), Mk.mat([Color("#c39a63"), Color("#b98f58"), Color("#c8a06a")][k], 0.5), 0.006)
	for sx in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.012, 0.038, 0.338), at + Vector3(sx * (BAR_W / 2.0 - 0.005), 0.982, 0), edge)
	# two frames: front and back legs, a bar under the top and one on the floor with round feet
	for sx in [-1.0, 1.0]:
		var x: float = sx * (BAR_W / 2.0 - 0.06)
		for sz in [-1.0, 1.0]:
			Mk.box(n, Vector3(0.03, 0.9, 0.03), at + Vector3(x, 0.486, sz * 0.125), steel)
			Mk.cyl(n, 0.02, 0.012, at + Vector3(x, 0.006, sz * 0.125), Mk.mat(Color("#191b1d"), 0.7), Vector3.ZERO, -1.0, 16)
		Mk.box(n, Vector3(0.03, 0.03, 0.22), at + Vector3(x, 0.921, 0), steel)
		Mk.box(n, Vector3(0.03, 0.03, 0.22), at + Vector3(x, 0.051, 0), steel)
	for p in [Vector3(0, 0.921, 0.125), Vector3(0, 0.921, -0.125), Vector3(0, 0.42, 0.125)]:
		Mk.box(n, Vector3(BAR_W - 0.15, 0.03, 0.022), at + p, steel)
	# the foot rail on three brackets
	var brass := Mk.mat(Color("#b99a5c"), 0.3, 0.75)
	Mk.cyl(n, 0.014, BAR_W - 0.12, at + Vector3(0, 0.25, -0.165), brass, Vector3(0, 0, 90), -1.0, 18)
	for sx in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.018, 0.018, 0.04), at + Vector3(sx * (BAR_W / 2.0 - 0.06), 0.25, -0.145), steel)
	# napkins in a steel box, chopsticks in paper sleeves, the bowls one in another, two cup noodles
	var top := at + Vector3(0, 1.0, 0)
	var ss := Mk.mat(Color("#c3c7cb"), 0.28, 0.75)
	var nb := top + Vector3(0.155, 0, 0.09)
	Mk.soft(n, Vector3(0.13, 0.085, 0.085), nb + Vector3(0, 0.0435, 0), ss, 0.012)
	Mk.soft(n, Vector3(0.082, 0.05, 0.003), nb + Vector3(0, 0.045, -0.0425), Mk.mat(Color("#26292c"), 0.6), 0.001)
	Mk.soft(n, Vector3(0.076, 0.042, 0.006), nb + Vector3(0, 0.045, -0.0435), Mk.mat(Color("#fbfaf6"), 0.9), 0.002)
	Mk.part(n, _fold_mesh(0.06, 0.03), nb + Vector3(0, 0.045, -0.047), Mk.mat(Color("#f6f4ee"), 0.9))
	var ch := top + Vector3(0.275, 0, 0.1)
	Mk.part(n, Goods.lathe([Vector2(0, 0), Vector2(0.033, 0), Vector2(0.036, 0.003), Vector2(0.036, 0.1), Vector2(0.0375, 0.103), Vector2(0.034, 0.104), Vector2(0.032, 0.1), Vector2(0.032, 0.02), Vector2(0, 0.02)], 26), ch, ss)
	for k in 8:
		var a := k * TAU / 8.0
		var st := Mk.box(n, Vector3(0.011, 0.19, 0.004), ch + Vector3(cos(a) * 0.016, 0.115, sin(a) * 0.016), Mk.mat(Color("#f4efe2") if k % 3 != 0 else Color("#d9c9a4"), 0.85), Vector3(sin(a) * 6.0, rad_to_deg(-a), -cos(a) * 6.0))
		Mk.box(st, Vector3(0.0115, 0.02, 0.0045), Vector3(0, 0.05, 0), Mk.mat(Color("#c8323d"), 0.7))
	var bk := top + Vector3(-0.145, 0, 0.085)
	for k in 6:
		_paper_bowl(n, bk + Vector3(0, k * 0.0125, 0), false)
	for k in 2:
		Goods.make(n, "cup", top + Vector3(0.375 + k * 0.108, 0, 0.1 - k * 0.012), 0 if k == 0 else 1, 180.0)


## A napkin pulled half out: a small sheet with a fold.
func _fold_mesh(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := [Vector3(-w / 2.0, h / 2.0, 0), Vector3(w / 2.0, h / 2.0, 0)]
	var b := [Vector3(-w / 2.0 + 0.006, 0.002, -0.022), Vector3(w / 2.0 - 0.004, 0.004, -0.024)]
	var c := [Vector3(-w / 2.0, -h / 2.0, 0), Vector3(w / 2.0, -h / 2.0, 0)]
	for q in [[a, b], [b, c]]:
		var nn: Vector3 = ((q[0][1] as Vector3) - (q[0][0] as Vector3)).cross((q[1][0] as Vector3) - (q[0][0] as Vector3)).normalized()
		if nn.z > 0.0:
			nn = -nn
		for s in [1.0, -1.0]:
			Goods._tri(st, q[0][0], q[0][1], q[1][1], nn * s)
			Goods._tri(st, q[0][0], q[1][1], q[1][0], nn * s)
	return st.commit()


## A red paper bowl with a rolled white rim and a white band; open: you see into it (floor of the inside at y 0.05).
func _paper_bowl(n: Node3D, at: Vector3, open: bool) -> void:
	var red := Mk.mat(Color("#c5303a"), 0.55)
	var white := Mk.mat(Color("#f7f4ec"), 0.6)
	Mk.part(n, Goods.lathe([Vector2(0, 0.003), Vector2(0.04, 0.003), Vector2(0.043, 0), Vector2(0.046, 0.0015), Vector2(0.0655, 0.07)], 32), at, red)
	Mk.part(n, Goods.lathe([Vector2(0.0648, 0.0685), Vector2(0.0685, 0.0695), Vector2(0.0697, 0.0725), Vector2(0.0682, 0.0752), Vector2(0.065, 0.0752), Vector2(0.0628, 0.0715), Vector2(0.0585, 0.052 if open else 0.06), Vector2(0, 0.05 if open else 0.06)], 32), at, white)
	Mk.part(n, Goods.lathe([Vector2(0.0576, 0.0395), Vector2(0.0618, 0.0545)], 32), at, white)


## 1.16.0: the ramen cooker: a cream body (base, column, head), a steel back plate, a black glass cooking plate
## with its ring, a nozzle, and on the head one glass panel that holds everything: the menu, the time left and
## three keys with their names. A bowl of ramen is on the plate. at: the bar's top under its middle; front: -z.
func _ramen_cooker(n: Node3D, at: Vector3) -> void:
	var r := Node3D.new()
	r.position = at
	r.rotation_degrees.y = 180.0
	n.add_child(r)
	var cream := Mk.mat(Color("#f1ebdd"), 0.4)
	var steel := Mk.mat(Color("#b9bec4"), 0.3, 0.75)
	var glass := Mk.mat(Color("#121316"), 0.1, 0.2)
	var dark := Mk.mat(Color("#24272b"), 0.5)
	# the body
	for sx in [-0.11, 0.11]:
		for sz in [-0.11, 0.11]:
			Mk.cyl(r, 0.014, 0.008, Vector3(sx, 0.004, sz), dark, Vector3.ZERO, -1.0, 14)
	Mk.soft(r, Vector3(0.27, 0.044, 0.3), Vector3(0, 0.029, 0), cream, 0.018)
	Mk.soft(r, Vector3(0.25, 0.37, 0.085), Vector3(0, 0.22, -0.104), cream, 0.02)
	Mk.soft(r, Vector3(0.27, 0.13, 0.295), Vector3(0, 0.448, 0), cream, 0.03)
	# the steel plate behind the bowl, with the sign on it
	Mk.soft(r, Vector3(0.19, 0.27, 0.008), Vector3(0, 0.215, -0.061), steel, 0.004)
	for k in 5:
		Mk.box(r, Vector3(0.12, 0.004, 0.002), Vector3(0, 0.115 + k * 0.012, -0.0565), dark)
	Mk.soft(r, Vector3(0.11, 0.062, 0.004), Vector3(0, 0.298, -0.0565), Mk.mat(Color("#c5303a"), 0.5), 0.002)
	Loft.text(r, "라면", Vector3(0, 0.298, -0.0542), 0.09, 0.052, Color("#fff6e2"), Mk.font_pen)
	# the cooking plate: glass, one ring, four marks, its little lamp
	Mk.soft(r, Vector3(0.222, 0.008, 0.196), Vector3(0, 0.0535, 0.034), glass, 0.003)
	var print := Mk.mat(Color("#8a8f95"), 0.5)
	for rad in [0.078, 0.081]:
		var ring: Array = []
		for k in 40:
			ring.append(Vector3(cos(TAU * k / 40.0) * rad, 0.0576, 0.034 + sin(TAU * k / 40.0) * rad))
		Mk.tube(r, ring, 0.0006, print, true)
	for k in 4:
		var a := k * PI / 2.0
		Mk.box(r, Vector3(0.012, 0.0006, 0.0016), Vector3(cos(a) * 0.088, 0.0577, 0.034 + sin(a) * 0.088), print, Vector3(0, rad_to_deg(-a), 0))
	Mk.sph(r, 0.0028, Vector3(0.1, 0.0578, 0.122), Mk.glow(Color("#ff4a34"), 2.2), Vector3(1, 0.4, 1), 8)
	# the panel on the head: 22 cm of glass well inside the cream front
	var fz := 0.1475
	Mk.soft(r, Vector3(0.222, 0.084, 0.01), Vector3(0, 0.447, fz), glass, 0.004)
	var pz := fz + 0.0056
	Mk.box(r, Vector3(0.098, 0.042, 0.0008), Vector3(-0.051, 0.456, pz), Mk.mat(Color("#0c1d28"), 0.3))
	Loft.text(r, "3:30", Vector3(-0.051, 0.456, pz + 0.0009), 0.08, 0.036, Color("#86e0ff"), Mk.dot_b, 0.0, false)
	Loft.text(r, "남은 시간", Vector3(-0.051, 0.4205, pz + 0.0004), 0.05, 0.016, Color("#b9c0c6"), Mk.font_b, 0.0, false)
	for k in 3:
		var kx := 0.027 + k * 0.032
		Mk.cyl(r, 0.0115, 0.003, Vector3(kx, 0.457, pz + 0.001), Mk.mat(Color("#3a3e43"), 0.4), Vector3(90, 0, 0), -1.0, 22)
		Mk.cyl(r, 0.0085, 0.0035, Vector3(kx, 0.457, pz + 0.0015), Mk.glow([Color("#8fd3ff"), Color("#ff6a4e"), Color("#f0ece2")][k], 0.9), Vector3(90, 0, 0), -1.0, 20)
		Loft.text(r, ["물", "끓이기", "멈춤"][k], Vector3(kx, 0.4205, pz + 0.0004), 0.028, 0.015, Color("#d7dbdf"), Mk.font_b, 0.0, false)
	# the nozzle under the head, the slots in its side
	Mk.cyl(r, 0.021, 0.01, Vector3(0, 0.3795, 0.034), steel, Vector3.ZERO, -1.0, 20)
	Mk.part(r, Goods.lathe([Vector2(0, 0), Vector2(0.0075, 0), Vector2(0.0085, 0.002), Vector2(0.011, 0.028)], 18), Vector3(0, 0.349, 0.034), Mk.chrome())
	for sx in [-1.0, 1.0]:
		for k in 5:
			Mk.box(r, Vector3(0.002, 0.004, 0.09), Vector3(sx * 0.1352, 0.418 + k * 0.011, -0.03), dark)
	# the bowl that has just been cooked: broth, noodles in loops, half an egg, spring onion
	var b := Vector3(0, 0.058, 0.034)
	_paper_bowl(r, b, true)
	Mk.cyl(r, 0.0605, 0.002, b + Vector3(0, 0.0605, 0), Mk.mat(Color("#d2621f"), 0.18), Vector3.ZERO, -1.0, 30)
	var noodle := Mk.mat(Color("#f1d071"), 0.5)
	for k in 7:
		var loop: Array = []
		var cr := 0.012 + k * 0.0055
		for i in 30:
			var a := TAU * i / 30.0
			var rr := cr + sin(a * (5.0 + k % 3) + k) * 0.003
			loop.append(b + Vector3(cos(a) * rr + 0.004 * sin(k * 2.1), 0.0622 + sin(a * 4.0 + k * 1.7) * 0.0013, sin(a) * rr + 0.004 * cos(k * 1.3)))
		Mk.tube(r, loop, 0.0019, noodle, true)
	Mk.sph(r, 0.018, b + Vector3(-0.02, 0.0615, 0.018), Mk.mat(Color("#fbf8ef"), 0.45), Vector3(1.15, 0.42, 0.9), 18)
	Mk.sph(r, 0.0095, b + Vector3(-0.02, 0.0672, 0.018), Mk.mat(Color("#f0a42c"), 0.4), Vector3(1.0, 0.36, 1.0), 14)
	for k in 9:
		var a := k * 2.4
		var q := b + Vector3(0.018 + cos(a) * 0.015, 0.0655, -0.014 + sin(a) * 0.015)
		Mk.cyl(r, 0.0038, 0.0022, q, Mk.mat(Color("#5fa83e") if k % 3 != 0 else Color("#a9d27c"), 0.6), Vector3(12.0 * cos(a * 3.0), 0, 12.0 * sin(a * 2.0)), -1.0, 10)


## 1.16.0: a bar stool: a padded red seat with piping on a steel pan, a chromed post in a dark sleeve, a foot
## ring on three spokes and a round base that runs out flat. Its seat is at 72 cm. at: the floor under it.
func _bar_stool(n: Node3D, at: Vector3) -> void:
	var red := Mk.mat(Color("#b92f38"), 0.42)
	var dark := Mk.mat(Color("#2a2d31"), 0.45, 0.3)
	var chr := Mk.chrome()
	Mk.part(n, Goods.lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.162, 0.006), Vector2(0.168, 0.018), Vector2(0.1685, 0.032), Vector2(0.163, 0.045), Vector2(0.15, 0.053), Vector2(0.12, 0.0575), Vector2(0.06, 0.0585), Vector2(0, 0.058)], 44), at + Vector3(0, 0.662, 0), red)
	for y in [0.668, 0.7085]:
		var ring: Array = []
		var rr := 0.162 if y < 0.69 else 0.1605
		for k in 44:
			ring.append(at + Vector3(cos(TAU * k / 44.0) * rr, y, sin(TAU * k / 44.0) * rr))
		Mk.tube(n, ring, 0.0035, Mk.mat(Color("#8f2129"), 0.45), true)
	Mk.part(n, Goods.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.004), Vector2(0.14, 0.02), Vector2(0.154, 0.024), Vector2(0.154, 0.03), Vector2(0, 0.03)], 36), at + Vector3(0, 0.634, 0), chr)
	Mk.cyl(n, 0.019, 0.4, at + Vector3(0, 0.44, 0), chr, Vector3.ZERO, -1.0, 20)
	Mk.cyl(n, 0.029, 0.2, at + Vector3(0, 0.15, 0), dark, Vector3.ZERO, -1.0, 22)
	Mk.cyl(n, 0.032, 0.02, at + Vector3(0, 0.25, 0), chr, Vector3.ZERO, -1.0, 22)
	Mk.part(n, Goods.lathe([Vector2(0, 0), Vector2(0.166, 0), Vector2(0.17, 0.003), Vector2(0.168, 0.008), Vector2(0.13, 0.015), Vector2(0.07, 0.024), Vector2(0.042, 0.04), Vector2(0.034, 0.065), Vector2(0, 0.066)], 44), at, chr)
	var foot: Array = []
	for k in 40:
		foot.append(at + Vector3(cos(TAU * k / 40.0) * 0.128, 0.29, sin(TAU * k / 40.0) * 0.128))
	Mk.tube(n, foot, 0.0095, chr, true)
	for k in 3:
		var a := PI / 2.0 + k * TAU / 3.0
		Mk.tube(n, [at + Vector3(cos(a) * 0.02, 0.27, sin(a) * 0.02), at + Vector3(cos(a) * 0.07, 0.275, sin(a) * 0.07), at + Vector3(cos(a) * 0.128, 0.29, sin(a) * 0.128)], 0.0065, chr)


## A flat slab from an outline in (x, z) around at, any shape (concave too): top, bottom and sides.
func _slab(p: Node3D, poly: PackedVector2Array, at: Vector3, h: float, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ids := Geometry2D.triangulate_polygon(poly)
	for k in range(0, ids.size(), 3):
		var a := poly[ids[k]]
		var b := poly[ids[k + 1]]
		var c := poly[ids[k + 2]]
		Goods._tri(st, Vector3(a.x, h / 2.0, a.y), Vector3(b.x, h / 2.0, b.y), Vector3(c.x, h / 2.0, c.y), Vector3.UP)
		Goods._tri(st, Vector3(a.x, -h / 2.0, a.y), Vector3(b.x, -h / 2.0, b.y), Vector3(c.x, -h / 2.0, c.y), Vector3.DOWN)
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	var sg := 1.0 if area > 0.0 else -1.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var e := (b - a).normalized()
		var nn := Vector3(e.y, 0, -e.x) * sg
		var a0 := Vector3(a.x, -h / 2.0, a.y)
		var a1 := Vector3(a.x, h / 2.0, a.y)
		var b0 := Vector3(b.x, -h / 2.0, b.y)
		var b1 := Vector3(b.x, h / 2.0, b.y)
		Goods._tri(st, a0, a1, b1, nn)
		Goods._tri(st, a0, b1, b0, nn)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position = at
	p.add_child(mi)
	return mi


## 1.14.3: 골목 세탁소 open: a self-service laundry behind a glass front with an automatic sliding door
## (x -8.1..-4.8, z 1.4..4.56). Along the left wall three washers with dryers stacked on them, on the back
## wall two big washers (you can start one: lw_wash) and the detergent machine, on the right wall the
## coin changer and a folding table with baskets, a bench by the window, a notice board. Render layer
## SU_LAYER like 골목 슈퍼's inside, lit by its own lamp.
func _laundromat() -> void:
	var n := Node3D.new()
	add_child(n)
	_lw_in = n
	var x0 := -8.1
	var x1 := -4.8
	var z0 := 1.4
	var z1 := 4.55
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	var w := x1 - x0
	var d := z1 - z0
	var wall := Mk.mat(Color("#eef1f0"), 0.7)
	var blue := Mk.mat(Color("#2f6fd0"), 0.5)
	var steel := Mk.mat(Color("#c3c8cd"), 0.3, 0.7)
	var white := Mk.mat(Color("#f4f5f4"), 0.4)
	var dk := Mk.mat(Color("#1d1f23"), 0.3, 0.2)
	var ft := Mk.tiles(Color("#dcdfe0"), Color("#d4d8d9"), Color("#b5babd"), 128)
	Mk.box(n, Vector3(w, 0.02, d), Vector3(cx, 0.07, cz), Mk.tex_mat(ft, 0.5, Vector3(w * 1.6, d * 1.6, 1)))
	Mk.box(n, Vector3(w, 0.02, d - 0.01), Vector3(cx, 2.4, cz), Mk.mat(Color("#f2f2ef"), 0.8))
	Mk.box(n, Vector3(0.02, 2.32, d), Vector3(x0, 1.23, cz), wall)
	Mk.box(n, Vector3(0.02, 2.32, d), Vector3(x1, 1.23, cz), wall)
	Mk.box(n, Vector3(w, 2.32, 0.02), Vector3(cx, 1.23, z0), wall)
	for wl in [[Vector3(0.012, 0.1, d), Vector3(x0 + 0.016, 1.98, cz)], [Vector3(0.012, 0.1, d), Vector3(x1 - 0.016, 1.98, cz)], [Vector3(w, 0.1, 0.012), Vector3(cx, 1.98, z0 + 0.016)]]:
		Mk.box(n, wl[0], wl[1], blue)
	for lz in [2.2, 3.7]:
		Mk.box(n, Vector3(1.6, 0.025, 0.3), Vector3(cx, 2.38, lz), lamp_glow("laundry", Color("#f6fbff"), 2.2))
		Mk.box(n, Vector3(1.64, 0.02, 0.34), Vector3(cx, 2.388, lz), steel)
	vent_square(n, Vector3(cx - 1.0, 2.39, 2.95), 0.34)
	# the back left corner is boxed in, so that no machine's door opens against another one's side
	Mk.box(n, Vector3(0.82, 2.3, 0.89), Vector3(x0 + 0.41, 1.23, z0 + 0.445), wall)
	Mk.box(n, Vector3(0.83, 0.1, 0.9), Vector3(x0 + 0.415, 1.98, z0 + 0.45), blue)
	# two washers with dryers on top along the left wall (fronts face +x)
	for i in 2:
		var sz := 2.67 + i * 0.75
		var st := Node3D.new()
		st.position = Vector3(x0 + 0.02, 0.08, sz)
		st.rotation_degrees.y = 90.0
		n.add_child(st)
		_lw_machine(st, 0.72, 0.95, 0.72, 0.21, false, i)
		var dr := Node3D.new()
		dr.position = Vector3(0, 0.95, 0)
		st.add_child(dr)
		_lw_machine(dr, 0.72, 0.8, 0.72, 0.225, true, i)
		Mk.box(st, Vector3(0.72, 0.1, 0.72), Vector3(0, 1.8, 0.36), white)
	# two big washers on the back wall (the first one works) and the detergent machine
	for i in 2:
		var bw := Node3D.new()
		bw.position = Vector3(-6.84 + i * 0.88, 0.08, z0 + 0.02)
		n.add_child(bw)
		_lw_machine(bw, 0.86, 1.16, 0.84, 0.26, false, 5 + i)
		Mk.box(bw, Vector3(0.26, 0.06, 0.003), Vector3(0.24, 0.95, 0.8415), Mk.mat(Color("#f6e27a"), 0.6))
		_text(bw, "대형 25kg", Vector3(0.24, 0.95, 0.844), 40, Color("#3a2a10"), Mk.font_sign, 0.0009)
	# the big washer's drum turns while it runs: a ring of paddles and some clothes, outside the merge
	_lw_drum = Node3D.new()
	_lw_drum.position = Vector3(-6.84, 0.08 + 0.52, z0 + 0.02 + 0.84 + 0.0165)
	add_child(_lw_drum)
	for k in 3:
		var a := k * TAU / 3.0
		Mk.box(_lw_drum, Vector3(0.05, 0.03, 0.006), Vector3(cos(a) * 0.2, sin(a) * 0.2, 0), steel, Vector3(0, 0, rad_to_deg(a)))
	Cloth.load_in(_lw_drum, 0.25, 1, 8, 48, 22)
	Mk.merge(_lw_drum)
	# 1.14.4: the right corner made over (Washroom): the detergent machine, the coin changer on the wall,
	# the how-to board, the folding table with its baskets, the stool; a clock over the door side
	Washroom.corner(n, x1, z0, 0.08)
	Mk.cyl(n, 0.15, 0.03, Vector3(x1 - 0.02, 1.95, 4.2), white, Vector3(0, 0, 90), -1.0, 24)
	Mk.cyl(n, 0.13, 0.004, Vector3(x1 - 0.037, 1.95, 4.2), Mk.mat(Color("#fbfaf6"), 0.6), Vector3(0, 0, 90), -1.0, 24)
	Mk.box(n, Vector3(0.004, 0.09, 0.008), Vector3(x1 - 0.04, 1.97, 4.2), dk, Vector3(30, 0, 0))
	Mk.box(n, Vector3(0.004, 0.06, 0.008), Vector3(x1 - 0.041, 1.95, 4.22), dk, Vector3(-80, 0, 0))
	# the sign on the back wall over the washers
	Mk.box(n, Vector3(1.6, 0.22, 0.006), Vector3(-6.4, 1.56, z0 + 0.014), blue)
	_text(n, "골목 세탁소 · 셀프 빨래방", Vector3(-6.4, 1.56, z0 + 0.018), 71, Color.WHITE, Mk.font_sign, 0.0011)
	# a bench by the window
	var bn := Vector3(-7.0, 0.08, 4.28)
	Mk.box(n, Vector3(1.1, 0.04, 0.36), bn + Vector3(0, 0.44, 0), Mk.mat(Color("#b08a5a"), 0.7))
	for sx in [-0.5, 0.5]:
		Mk.box(n, Vector3(0.04, 0.42, 0.32), bn + Vector3(sx, 0.21, 0), steel)
	Goods.bake_into(n)
	Mk.merge(n)
	_su_lights.append(_light(Vector3(cx, 2.15, cz), 3.6, 0.9, Color(0.96, 0.98, 1.0)))
	lamp_add("laundry", _su_lights[-1])
	# the glass front with its automatic door (it slides left, inside the fixed glass)
	var gz := 4.62
	var alu := Mk.mat(Color("#c3c8cd"), 0.3, 0.7)
	var fr := Node3D.new()
	add_child(fr)
	Mk.box(fr, Vector3(2.0, 2.02, 0.008), Vector3(-6.95, 1.12, gz), Mk.glass(Color(0.78, 0.86, 0.92, 0.12)))
	for x in [-7.95, -6.95, -5.95, -5.0]:
		Mk.box(fr, Vector3(0.05, 2.2, 0.07), Vector3(x, 1.1, gz), alu)
	for y in [2.15, 2.27]:
		Mk.box(fr, Vector3(3.0, 0.05, 0.07), Vector3(-6.45, y, gz), alu)
	Mk.box(fr, Vector3(2.0, 0.05, 0.07), Vector3(-6.95, 0.105, gz), alu)
	Mk.box(fr, Vector3(0.95, 0.014, 0.14), Vector3(-5.475, 0.087, gz - 0.02), Mk.mat(Color("#b9bec4"), 0.35, 0.7))
	Mk.box(fr, Vector3(0.6, 0.2, 0.003), Vector3(-7.45, 1.45, gz + 0.006), Mk.mat(Color("#f4f1ea"), 0.85))
	_text(fr, "24시간 셀프 빨래방", Vector3(-7.45, 1.45, gz + 0.0085), 54, Color("#2f6fd0"), Mk.font_sign, 0.0009)
	_lw_leaf = Node3D.new()
	_lw_leaf.position = Vector3(-5.475, 0, gz - 0.07)
	add_child(_lw_leaf)
	Mk.box(_lw_leaf, Vector3(0.9, 1.9, 0.008), Vector3(0, 1.08, 0), Mk.glass(Color(0.78, 0.86, 0.92, 0.14)))
	for sx in [-0.44, 0.44]:
		Mk.box(_lw_leaf, Vector3(0.03, 2.0, 0.04), Vector3(sx, 1.08, 0), alu)
	Mk.box(_lw_leaf, Vector3(0.9, 0.11, 0.04), Vector3(0, 0.165, 0), alu)
	Mk.box(_lw_leaf, Vector3(0.9, 0.05, 0.04), Vector3(0, 2.05, 0), alu)
	_auto_door(_lw_leaf, 0.46)
	Mk.merge(_lw_leaf)
	_lw_block = _block(Vector3(0.95, 3.0, 0.2), Vector3(-5.475, 1.5, gz))
	# walls and fixtures you bump into, and the washer you can start
	_block(Vector3(2.15, 3.0, 0.3), Vector3(-7.0, 1.5, 4.7))
	_block(Vector3(0.3, 3.0, 0.3), Vector3(-4.85, 1.5, 4.7))
	_block(Vector3(0.1, 2.6, d), Vector3(x1 + 0.03, 1.3, cz))
	_block(Vector3(w, 2.6, 0.1), Vector3(cx, 1.3, z0 - 0.04))
	_block(Vector3(0.76, 2.0, 1.5), Vector3(x0 + 0.38, 1.0, 3.045))
	_block(Vector3(0.82, 2.4, 0.89), Vector3(x0 + 0.41, 1.2, z0 + 0.445))
	_block(Vector3(1.76, 1.3, 0.88), Vector3(-6.4, 0.65, z0 + 0.44))
	_block(Vector3(0.6, 1.8, 0.5), Vector3(x1 - 0.31, 0.9, z0 + 0.25))
	_block(Vector3(0.6, 1.0, 1.32), Vector3(x1 - 0.3, 0.5, 3.4))
	_block(Vector3(0.32, 0.5, 0.32), Vector3(-6.14, 0.25, 4.28))
	_block(Vector3(1.12, 0.5, 0.4), Vector3(-7.0, 0.25, 4.28))
	_usable("lw_wash", Vector3(0.8, 1.0, 0.1), Vector3(-6.84, 0.62, z0 + 0.92))


## A front-loading washer or dryer, local +z its front, standing on the parent's origin (back at z 0):
## a white body, a grey top panel with a display and a coin slot, the round door (chrome ring, dark glass,
## a handle), a detergent drawer on the washers, a lint flap on the dryers.
func _lw_machine(p: Node3D, w: float, h: float, dp: float, r: float, dryer: bool, k: int) -> void:
	var body := Mk.mat(Color("#eceeef"), 0.4)
	var panel := Mk.mat(Color("#3a3d42"), 0.35, 0.3)
	Mk.soft(p, Vector3(w, h - 0.01, dp), Vector3(0, h / 2.0, dp / 2.0), body, 0.02)
	var py := h - 0.1 if not dryer else h - 0.08
	Mk.box(p, Vector3(w - 0.04, 0.12 if not dryer else 0.1, 0.006), Vector3(0, py, dp + 0.003), panel)
	Mk.box(p, Vector3(0.12, 0.04, 0.003), Vector3(-w / 2.0 + 0.14, py, dp + 0.007), Mk.mat(Color("#0e2230"), 0.3))
	_text(p, ["40:00", "32:15", "00:00", "28:40", "00:00", "40:00", "40:00"][k % 7] if not dryer else ["30:00", "00:00", "12:30"][k % 3], Vector3(-w / 2.0 + 0.14, py, dp + 0.009), 30, Color("#7fd6ff"), Mk.dot_b, 0.0006, 0.0, false)
	Mk.box(p, Vector3(0.03, 0.05, 0.006), Vector3(w / 2.0 - 0.1, py, dp + 0.008), Mk.mat(Color("#121316"), 0.5))
	Mk.box(p, Vector3(0.05, 0.016, 0.004), Vector3(w / 2.0 - 0.1, py + 0.002, dp + 0.012), Mk.chrome())
	for b in 3:
		Mk.cyl(p, 0.012, 0.006, Vector3(-0.02 + b * 0.04, py, dp + 0.008), Mk.glow([Color("#5fb36b"), Color("#f2a33a"), Color("#ff5a4e")][b], 0.8), Vector3(90, 0, 0), -1.0, 10)
	var dy := (h - 0.16) / 2.0 + 0.02 if not dryer else (h - 0.12) / 2.0 + 0.03
	var ring: Array = []
	for s in 32:
		ring.append(Vector3(cos(TAU * s / 32.0) * r, dy + sin(TAU * s / 32.0) * r, dp + 0.026))
	Mk.cyl(p, r + 0.03, 0.008, Vector3(0, dy, dp + 0.004), Mk.mat(Color("#d9dcdf"), 0.3, 0.5), Vector3(90, 0, 0), -1.0, 32)
	Mk.cyl(p, r - 0.005, 0.006, Vector3(0, dy, dp + 0.011), Mk.mat(Color("#1a2128"), 0.3, 0.4), Vector3(90, 0, 0), -1.0, 32)
	Mk.tube(p, ring, 0.018, Mk.chrome(), true)
	# 1.14.3: the drum's steel back, a bulging glass, and in the machines that are running a load of clothes
	var door := Node3D.new()
	door.position = Vector3(0, dy, dp + 0.0145)
	p.add_child(door)
	Cloth.drum_back(door, r - 0.006, 0.0)
	Cloth.door_glass(door, r - 0.008, 0.013)
	if (k < 5 and k != 2) if not dryer else k != 1:
		Cloth.load_in(door, r - 0.01, (k + 2) if not dryer else (k + 6), 6, 30, 14)
	Mk.box(p, Vector3(0.03, 0.1, 0.03), Vector3(r + 0.03, dy, dp + 0.04), Mk.mat(Color("#b9bec4"), 0.3, 0.6))
	if not dryer:
		Mk.box(p, Vector3(0.2, 0.06, 0.008), Vector3(-w / 2.0 + 0.16, h - 0.21, dp + 0.004), Mk.mat(Color("#d9dcdf"), 0.4))
		Mk.box(p, Vector3(0.08, 0.008, 0.004), Vector3(-w / 2.0 + 0.16, h - 0.205, dp + 0.009), Mk.mat(Color("#8e9399"), 0.4))
	else:
		Mk.box(p, Vector3(w - 0.2, 0.04, 0.006), Vector3(0, 0.08, dp + 0.003), Mk.mat(Color("#d9dcdf"), 0.4))
	Mk.box(p, Vector3(w - 0.02, 0.06, dp - 0.04), Vector3(0, 0.03, dp / 2.0), Mk.mat(Color("#9aa0a6"), 0.5, 0.3))


## 1.14.3: start the big washer in 골목 세탁소: its drum turns for a while.
func laundry_wash() -> bool:
	if _lw_spin > 0.0:
		return false
	_lw_spin = 24.0
	return true


func laundry_tick(points: Array, dt: float) -> void:
	if _lw_drum != null and _lw_spin > 0.0:
		_lw_spin = maxf(0.0, _lw_spin - dt)
		# the turn still to go, 24 whole turns from start to stop: the clothes end up at the bottom again
		var left := 14.0 + 7.0 * (_lw_spin - 4.0) if _lw_spin > 4.0 else 0.875 * _lw_spin * _lw_spin
		_lw_drum.rotation.z = left * TAU * 24.0 / 154.0
	if _lw_leaf == null:
		return
	var near := false
	for p in points:
		var v: Vector3 = p
		if v.x > -6.4 and v.x < -4.6 and v.z > 3.7 and v.z < 5.6:
			near = true
	_lw_hold = 0.8 if near or fire_open else _lw_hold - dt
	var want := _lw_hold > 0.0
	if want and _lw_open < 0.01:
		Sfx.play("door", -14.0, 1.6)
	_lw_open = move_toward(_lw_open, 1.0 if want else 0.0, dt * 2.2)
	var e := _lw_open * _lw_open * (3.0 - 2.0 * _lw_open)
	_lw_leaf.position.x = lerpf(-5.475, -6.4, e)
	_lw_block.collision_layer = 0 if _lw_open > 0.85 else 8


## A shelf rack: back panel at local z 0, shelves out to depth, goods on each. Local +x runs along it,
## local +z is its front (rot_y turns it: 90 → the front faces +x and it runs toward -z).
func _su_rack(p: Node3D, rng: RandomNumberGenerator, plan: Array, at: Vector3, rot_y: float, length: float, depth: float, h: float, levels: int, top: String) -> void:
	var r := Node3D.new()
	r.position = at
	r.rotation_degrees.y = rot_y
	p.add_child(r)
	var shelf := Mk.mat(Color("#e9e9e6"), 0.5, 0.2)
	Mk.box(r, Vector3(length, h, 0.03), Vector3(length / 2.0, h / 2.0, 0.015), shelf)
	for sx in [0.015, length - 0.015]:
		Mk.box(r, Vector3(0.03, h, depth), Vector3(sx, h / 2.0, depth / 2.0), shelf)
	# the kick base sits a little in from the panels, so no two faces share a plane
	Mk.box(r, Vector3(length - 0.01, 0.1, depth - 0.02), Vector3(length / 2.0, 0.05, 0.005 + (depth - 0.02) / 2.0), Mk.mat(Color("#2a2c31"), 0.5))
	var gap := (h - 0.16) / float(levels)
	for k in levels:
		var y := 0.1 + k * gap
		Mk.box(r, Vector3(length - 0.04, 0.02, depth - 0.02), Vector3(length / 2.0, y, depth / 2.0), shelf)
		Mk.box(r, Vector3(length - 0.04, 0.035, 0.01), Vector3(length / 2.0, y - 0.005, depth - 0.003), Mk.mat(Color("#f6e27a"), 0.6))
		Goods.shelf(r, rng, plan[k % plan.size()], 0.04, length - 0.04, y + 0.01, depth - 0.012, gap - 0.03, depth - 0.03, 0.0161)
	if top != "":
		Mk.box(r, Vector3(minf(length, 1.2), 0.16, 0.01), Vector3(length / 2.0, h + 0.1, 0.02), Mk.mat(Color("#2f6fd0"), 0.5))
		_text(r, top, Vector3(length / 2.0, h + 0.1, 0.026), 82, Color.WHITE, Mk.font_sign, 0.0011)


## Render layer 4 for the inside of 골목 슈퍼 (after _outside_only put everything on 3), and no other
## light reaches it.
func _super_layers() -> void:
	_set_layer(_su_in, SU_LAYER)
	if _lw_in != null:
		_set_layer(_lw_in, SU_LAYER)
		_set_layer(_lw_drum, SU_LAYER)
	for nd in su_more:
		_set_layer(nd, SU_LAYER)
	for l in _su_lights:
		# the shop's lamps also light people inside, the food in your hand and the replay figures
		(l as Light3D).light_cull_mask = SU_LAYER | SU_LIT | Mirror.LAYER_FP | Mirror.LAYER_REC


func _set_layer(nd: Node, layer: int) -> void:
	if nd is VisualInstance3D and not (nd is Light3D):
		preload("res://scripts/render_layers.gd").set_mask(nd as VisualInstance3D, layer)
	for c in nd.get_children():
		_set_layer(c, layer)


## Every other light leaves layer 4 alone (the shop's and street lights would shine through the walls),
## and leaves it out of its shadows too: nothing in the shop draws itself again for a light that never reaches it.
func _lights_skip_super(nd: Node) -> void:
	if nd is Light3D and not _su_lights.has(nd):
		(nd as Light3D).light_cull_mask &= ~(SU_LAYER | SU_LIT)
		(nd as Light3D).shadow_caster_mask &= ~(SU_LAYER | SU_LIT)
	for c in nd.get_children():
		_lights_skip_super(c)


## Automatic door: open while anyone stands near it, shut a moment after.
func super_door_tick(points: Array, dt: float) -> void:
	if _su_leaves.is_empty():
		return
	var near := false
	for p in points:
		var v: Vector3 = p
		if v.x > 6.0 and v.x < 7.9 and v.z > 3.75 and v.z < 5.75:
			near = true
	if near or fire_open:
		_su_hold = 0.8
	else:
		_su_hold -= dt
	var want := _su_hold > 0.0
	if want and _su_open < 0.01:
		Sfx.play("door", -14.0, 1.6)
	_su_open = move_toward(_su_open, 1.0 if want else 0.0, dt * 2.2)
	var e := _su_open * _su_open * (3.0 - 2.0 * _su_open)
	for lv in _su_leaves:
		(lv[0] as Node3D).position.x = lerpf(float(lv[1]), float(lv[2]), e)
	_su_block.collision_layer = 0 if _su_open > 0.85 else 8


## Ding-dong as you step in.
func super_bell() -> void:
	Sfx.play("chime", -10.0, 1.25)


## A plastic bottle crate: open top, handle holes, a lattice on the long sides, dividers inside.
## 1.14.2: a grey milk crate, 36 × 36 × 27 cm: a solid top band (hand holes on two sides), a lattice of
## square openings on every side, a solid foot band, a floor.
func _crate(p: Node3D, at: Vector3, m: Material) -> void:
	var sz := 0.36
	var h := 0.27
	var t := 0.014
	var hole := Mk.mat(Color("#141518"), 0.8)
	Mk.box(p, Vector3(sz - 2.0 * t, 0.012, sz - 2.0 * t), at + Vector3(0, 0.016, 0), m)
	for side in 4:
		var yaw := side * 90.0
		var b := Basis(Vector3.UP, deg_to_rad(yaw))
		var l := sz if side % 2 == 0 else sz - 2.0 * t
		var d := sz / 2.0 - t / 2.0
		var r := Vector3(0, yaw, 0)
		Mk.box(p, Vector3(l, 0.05, t), at + b * Vector3(0, h - 0.025, d), m, r)
		Mk.box(p, Vector3(l, 0.03, t), at + b * Vector3(0, 0.015, d), m, r)
		if side % 2 == 1:
			Mk.box(p, Vector3(0.1, 0.022, t + 0.003), at + b * Vector3(0, h - 0.024, d), hole, r)
		var lh := h - 0.08
		for i in 6:
			Mk.box(p, Vector3(t, lh, t), at + b * Vector3(-l / 2.0 + t / 2.0 + i * (l - t) / 5.0, 0.03 + lh / 2.0, d), m, r)
		for k in 2:
			Mk.box(p, Vector3(l - 0.002, t, t - 0.002), at + b * Vector3(0, 0.03 + lh * (k + 1) / 3.0, d), m, r)

## 1.14.2: the water purifier (2층 쉼터, 3층 상황실): a tall slim white stand, touch keys on top, a grey
## alcove cut into the front with two paddle taps and a drip ledge, a plain lower cabinet. Built facing +z
## at `at`, turned by yaw; the returned node is merged with its parent.
func purifier(p: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	p.add_child(n)
	var w := Mk.mat(Color("#f3f4f2"), 0.35)
	var g := Mk.mat(Color("#a3a9ae"), 0.45)
	var gd := Mk.mat(Color("#7d8388"), 0.5)
	Mk.box(n, Vector3(0.25, 0.02, 0.34), Vector3(0, 0.01, 0), Mk.mat(Color("#8c9196"), 0.5))
	Mk.soft(n, Vector3(0.26, 0.6, 0.36), Vector3(0, 0.32, 0), w, 0.02)
	Mk.box(n, Vector3(0.21, 0.24, 0.2), Vector3(0, 0.74, -0.08), g)
	for sx in [-1.0, 1.0]:
		Mk.soft(n, Vector3(0.025, 0.24, 0.36), Vector3(sx * 0.1175, 0.74, 0), w, 0.008)
	Mk.soft(n, Vector3(0.26, 0.32, 0.36), Vector3(0, 1.02, 0), w, 0.02)
	Mk.box(n, Vector3(0.21, 0.006, 0.16), Vector3(0, 0.857, 0.1), g)
	Mk.box(n, Vector3(0.21, 0.02, 0.16), Vector3(0, 0.63, 0.1), gd)
	for k in 5:
		Mk.box(n, Vector3(0.17, 0.003, 0.012), Vector3(0, 0.6415, 0.045 + k * 0.03), Mk.mat(Color("#3a3d42"), 0.6))
	for sx in [-1.0, 1.0]:
		Mk.cyl(n, 0.009, 0.035, Vector3(sx * 0.04, 0.836, 0.08), Mk.chrome(), Vector3.ZERO, -1.0, 12)
		Mk.box(n, Vector3(0.032, 0.05, 0.006), Vector3(sx * 0.04, 0.82, 0.104), Mk.mat(Color("#e8eaec"), 0.4), Vector3(-12, 0, 0))
	# the touch keys (cold, cold, hot, purified) and a thin lit line under them
	for k in 4:
		Mk.box(n, Vector3(0.018, 0.018, 0.002), Vector3(-0.075 + k * 0.05, 1.125, 0.181), Mk.glow([Color("#4aa8ff"), Color("#4aa8ff"), Color("#ff5a4e"), Color("#9fe0b0")][k], 1.0))
	Mk.box(n, Vector3(0.12, 0.004, 0.002), Vector3(0, 1.095, 0.181), Mk.glow(Color("#4aa8ff"), 0.8))
	Mk.box(n, Vector3(0.22, 0.003, 0.002), Vector3(0, 0.5, 0.181), Mk.mat(Color("#d9dcdd"), 0.4))
	for sx in [-1.0, 1.0]:
		for k in 5:
			Mk.box(n, Vector3(0.002, 0.01, 0.16), Vector3(sx * 0.131, 0.12 + k * 0.03, -0.02), Mk.mat(Color("#3a3d42"), 0.6))
	return n


## A traffic cone (70 cm), all orange like the real ones: a square base with round corners, a raised ring
## at the foot, the body with two white reflective bands, a stepped neck open at the top.
func _cone(sp: Node3D, p: Vector3) -> void:
	var orange := Mk.mat(Color("#f2531b"), 0.5)
	var white := Mk.mat(Color("#f4f4ef"), 0.22, 0.2)
	# the base: one orange slab, a square with round corners
	var q := PackedVector2Array()
	for k in 4:
		var c := Vector2(0.155 if k == 0 or k == 3 else -0.155, 0.155 if k < 2 else -0.155)
		for i in 7:
			var a := deg_to_rad(k * 90.0 + i * 15.0)
			q.append(c + Vector2(cos(a), sin(a)) * 0.035)
	Mk.part(sp, Goods.extrude(q, 0.03), p + Vector3(0, 0.015, 0), orange, Vector3(90, 0, 0))
	# a raised ring round the foot of the body, then the body
	Mk.cyl(sp, 0.158, 0.02, p + Vector3(0, 0.04, 0), orange, Vector3.ZERO, 0.172, 32)
	Mk.cyl(sp, 0.146, 0.012, p + Vector3(0, 0.056, 0), orange, Vector3.ZERO, 0.156, 32)
	var y0 := 0.062
	var y1 := 0.652
	var rb := 0.142
	var rt := 0.034
	Mk.cyl(sp, rt, y1 - y0, p + Vector3(0, (y0 + y1) / 2.0, 0), orange, Vector3.ZERO, rb, 28)
	# two white reflective bands, standing a hair proud of the body
	for b in [[0.37, 0.44], [0.525, 0.59]]:
		var ra := lerpf(rb, rt, (float(b[0]) - y0) / (y1 - y0)) + 0.0025
		var rc := lerpf(rb, rt, (float(b[1]) - y0) / (y1 - y0)) + 0.0025
		Mk.cyl(sp, rc, float(b[1]) - float(b[0]), p + Vector3(0, (float(b[0]) + float(b[1])) / 2.0, 0), white, Vector3.ZERO, ra, 28)
	# the stepped neck at the top, open in the middle
	Mk.cyl(sp, 0.03, 0.016, p + Vector3(0, 0.66, 0), orange, Vector3.ZERO, 0.033, 20)
	Mk.cyl(sp, 0.031, 0.008, p + Vector3(0, 0.672, 0), orange, Vector3.ZERO, -1.0, 20)
	Mk.cyl(sp, 0.024, 0.018, p + Vector3(0, 0.685, 0), orange, Vector3.ZERO, 0.026, 20)
	Mk.cyl(sp, 0.026, 0.006, p + Vector3(0, 0.697, 0), orange, Vector3.ZERO, -1.0, 20)
	Mk.cyl(sp, 0.016, 0.002, p + Vector3(0, 0.7, 0), Mk.mat(Color("#2a1a12"), 0.8), Vector3.ZERO, -1.0, 16)


## A 110 cc delivery scooter on its side stand, facing +x: tyres on spoked rims, a front disc,
## the fork, leg shield and front fender, the floorboard, the seat over the body cover, an engine
## with its exhaust, mirrors and a headlight on the bars, a rack with a delivery box, a plate.
func _scooter(sp: Node3D, pos: Vector3, rot: float) -> void:
	var sc := Node3D.new()
	sc.position = pos
	sc.rotation_degrees = Vector3(-5.0, rot, 0)
	sp.add_child(sc)
	var tire := Mk.mat(Color("#141416"), 0.85)
	var rim := Mk.mat(Color("#a8adb3"), 0.3, 0.75)
	var dark := Mk.mat(Color("#2a2c30"), 0.6, 0.2)
	var body := Mk.mat(Color("#b8322e"), 0.3, 0.15)
	var black := Mk.mat(Color("#18191b"), 0.75)
	var chrome := Mk.chrome()
	for w in [[0.56, true], [-0.5, false]]:
		var wx: float = w[0]
		var ring: Array = []
		for k in 28:
			ring.append(Vector3(wx + cos(k * TAU / 28.0) * 0.165, 0.21 + sin(k * TAU / 28.0) * 0.165, 0))
		Mk.tube(sc, ring, 0.045, tire, true)
		Mk.cyl(sc, 0.125, 0.07, Vector3(wx, 0.21, 0), rim, Vector3(90, 0, 0), -1.0, 24)
		Mk.cyl(sc, 0.04, 0.1, Vector3(wx, 0.21, 0), dark, Vector3(90, 0, 0), -1.0, 14)
		for k in 5:
			Mk.box(sc, Vector3(0.012, 0.2, 0.076), Vector3(wx, 0.21, 0), dark, Vector3(0, 0, k * 36.0))
		if w[1]:
			Mk.cyl(sc, 0.095, 0.004, Vector3(wx, 0.21, -0.05), chrome, Vector3(90, 0, 0), -1.0, 24)
			Mk.box(sc, Vector3(0.06, 0.05, 0.03), Vector3(wx - 0.05, 0.29, -0.055), dark)
	# fork, fender, leg shield, floorboard
	for s in [-1.0, 1.0]:
		Mk.tube(sc, [Vector3(0.56, 0.21, s * 0.055), Vector3(0.44, 0.72, s * 0.055)], 0.019, chrome)
	var fender: Array = []
	for k in 11:
		var a := deg_to_rad(25.0 + k * 11.0)
		fender.append(Vector3(0.56 + cos(a) * 0.235, 0.21 + sin(a) * 0.235, 0))
	Mk.tube(sc, fender, 0.042, body)
	Mk.soft(sc, Vector3(0.1, 0.62, 0.42), Vector3(0.36, 0.66, 0), body, 0.04, Vector3(0, 0, -16))
	Mk.soft(sc, Vector3(0.06, 0.5, 0.32), Vector3(0.3, 0.64, 0), dark, 0.025, Vector3(0, 0, -16))
	Mk.soft(sc, Vector3(0.5, 0.07, 0.3), Vector3(0.04, 0.33, 0), dark, 0.02)
	Mk.box(sc, Vector3(0.44, 0.008, 0.26), Vector3(0.04, 0.368, 0), black)
	# body cover, seat, engine and exhaust, rear fender, tail light, plate
	Mk.soft(sc, Vector3(0.68, 0.36, 0.36), Vector3(-0.38, 0.55, 0), body, 0.08)
	Mk.soft(sc, Vector3(0.7, 0.1, 0.31), Vector3(-0.34, 0.77, 0), black, 0.045)
	Mk.box(sc, Vector3(0.32, 0.2, 0.2), Vector3(-0.22, 0.3, 0.05), dark)
	Mk.tube(sc, [Vector3(-0.08, 0.24, 0.1), Vector3(-0.2, 0.2, 0.17), Vector3(-0.32, 0.27, 0.19)], 0.018, chrome)
	Mk.cyl(sc, 0.05, 0.38, Vector3(-0.5, 0.3, 0.19), dark, Vector3(0, 0, 80), 0.044, 18)
	Mk.cyl(sc, 0.03, 0.03, Vector3(-0.69, 0.33, 0.19), chrome, Vector3(0, 0, 80), -1.0, 14)
	Mk.tube(sc, [Vector3(-0.5, 0.22, -0.11), Vector3(-0.38, 0.5, -0.12)], 0.016, Mk.mat(Color("#d8b03a"), 0.4, 0.3))
	Mk.soft(sc, Vector3(0.24, 0.05, 0.14), Vector3(-0.74, 0.52, 0), body, 0.02, Vector3(0, 0, 18))
	Mk.box(sc, Vector3(0.03, 0.05, 0.16), Vector3(-0.73, 0.6, 0), Mk.glow(Color("#d8261f"), 0.6))
	Mk.box(sc, Vector3(0.006, 0.11, 0.2), Vector3(-0.83, 0.44, 0), Mk.mat(Color("#f2f1ea"), 0.5), Vector3(0, 0, -10))
	var pl := Mk.label(sc, "골목 가 1234", Vector3(-0.834, 0.44, 0), 56, Color("#1d2a1d"), Mk.font_b, 0.0006)
	pl.rotation_degrees = Vector3(0, -90, -10)
	pl.shaded = true
	# steering, headlight, bars with grips and mirrors
	Mk.tube(sc, [Vector3(0.44, 0.72, 0), Vector3(0.38, 1.0, 0)], 0.022, dark)
	Mk.soft(sc, Vector3(0.2, 0.12, 0.46), Vector3(0.38, 1.04, 0), body, 0.04)
	Mk.sph(sc, 0.06, Vector3(0.48, 1.04, 0), Mk.mat(Color("#eef3f6"), 0.05, 0.4), Vector3(0.5, 0.75, 1.0), 16)
	for s in [-1.0, 1.0]:
		Mk.cyl(sc, 0.018, 0.12, Vector3(0.36, 1.05, s * 0.29), black, Vector3(90, 0, 0), -1.0, 12)
		Mk.box(sc, Vector3(0.14, 0.01, 0.02), Vector3(0.42, 1.06, s * 0.25), dark, Vector3(0, s * 18.0, 0))
		Mk.sph(sc, 0.018, Vector3(0.46, 1.02, s * 0.18), Mk.mat(Color("#f2a12c"), 0.3), Vector3(1, 0.8, 1), 10)
		Mk.tube(sc, [Vector3(0.36, 1.08, s * 0.2), Vector3(0.33, 1.24, s * 0.25)], 0.006, black)
		Mk.sph(sc, 0.04, Vector3(0.33, 1.27, s * 0.26), black, Vector3(0.35, 0.7, 1.0), 12)
		Mk.sph(sc, 0.034, Vector3(0.317, 1.27, s * 0.26), chrome, Vector3(0.1, 0.6, 0.9), 12)
	# rack and the delivery box
	for s in [-1.0, 1.0]:
		Mk.tube(sc, [Vector3(-0.5, 0.72, s * 0.14), Vector3(-0.66, 0.86, s * 0.15), Vector3(-0.9, 0.86, s * 0.15)], 0.011, dark)
	Mk.box(sc, Vector3(0.4, 0.02, 0.32), Vector3(-0.74, 0.87, 0), dark)
	Mk.soft(sc, Vector3(0.44, 0.4, 0.44), Vector3(-0.74, 1.08, 0), Mk.mat(Color("#efefea"), 0.45), 0.03)
	Mk.box(sc, Vector3(0.45, 0.012, 0.45), Vector3(-0.74, 1.2, 0), Mk.mat(Color("#c9cbcf"), 0.4, 0.3))
	Mk.box(sc, Vector3(0.012, 0.05, 0.08), Vector3(-0.965, 1.15, 0), dark)
	Mk.box(sc, Vector3(0.006, 0.06, 0.14), Vector3(-0.964, 0.98, 0), Mk.glow(Color("#d8261f"), 0.3))
	# side stand down to the ground on the -z side
	Mk.tube(sc, [Vector3(-0.02, 0.28, -0.14), Vector3(-0.12, 0.02, -0.27)], 0.012, dark)


# --- 1.8: air conditioner zones, light switches, fuse box, EPS실, more outside ----------------

## Swaps the ac_* vars to zone z (0 = 1층, 1 = 2층), so the controller code works on that zone.
func ac_zone_set(z: int) -> void:
	if z == ac_zone or z < 0 or z >= _ac_zones.size():
		return
	var cur: Dictionary = _ac_zones[ac_zone]
	for k in AC_ZV:
		cur[k] = get(k)
	var nx: Dictionary = _ac_zones[z]
	for k in AC_ZV:
		set(k, nx[k])
	ac_zone = z


## Starts a new zone with fresh settings; the _ac_unit and _ac_controller calls after it build it.
func ac_new_zone() -> void:
	var cur: Dictionary = _ac_zones[ac_zone]
	for k in AC_ZV:
		cur[k] = get(k)
	ac_on = false
	ac_mode = 0
	ac_set = 24
	ac_fan = 1
	ac_room = 21.0
	ac_used = false
	ac_swing = true
	ac_timer = 0
	ac_off_at = 0.0
	ac_hum = 55.0
	ac_vanes = []
	ac_led = null
	_ac_pwr = null
	_ac_scr = null
	_ac_hi = null
	_ac_l = {}
	_ac_air = []
	_ac_snd = null
	_ac_t = 0.0
	_ac_zones.append({})
	ac_zone = _ac_zones.size() - 1


var _ac_grille: StandardMaterial3D


## A four-way cassette air conditioner hung under the slab: body, panel, intake grille, louvres.
## dy lowers it for a lower ceiling.
func _ac_unit(ac: Vector3, dy: float) -> void:
	var white := Mk.mat(Color("#eceae4"), 0.55)
	var black := Mk.mat(Color("#1c1d20"), 0.45, 0.5)
	if _ac_grille == null:
		_ac_grille = Mk.tex_mat(Mk.dots(Color("#eeeeea"), Color("#a9acb0")), 0.6, Vector3(18, 18, 1))
	var a := ac + Vector3(0, dy, 0)
	Mk.box(self, Vector3(0.68, 0.26, 0.68), a + Vector3(0, 2.86, 0), Mk.mat(Color("#dcdcd8"), 0.6, 0.1))
	for sx in [-0.37, 0.37]:
		for sz in [-0.37, 0.37]:
			Mk.cyl(self, 0.006, 0.3, a + Vector3(sx, 2.85, sz), black, Vector3.ZERO, -1.0, 6)
	Mk.box(self, Vector3(0.84, 0.035, 0.84), a + Vector3(0, 2.71, 0), white)
	Mk.box(self, Vector3(0.48, 0.008, 0.48), a + Vector3(0, 2.689, 0), _ac_grille)
	for i in 4:
		var t := i * PI / 2.0
		var c := a + Vector3(sin(t), 0, cos(t)) * 0.31 + Vector3(0, 2.69, 0)
		Mk.box(self, Vector3(0.5, 0.008, 0.06), c, Mk.mat(Color("#2b2d31"), 0.6), Vector3(0, rad_to_deg(t), 0))
		ac_vanes.append(Mk.box(self, Vector3(0.5, 0.005, 0.05), c + Vector3(0, -0.012, 0), white, Vector3(0, rad_to_deg(t), 0)))
	if ac_led == null:
		ac_led = Mk.glow(Color("#7fd8ff"), 1.6).duplicate() as StandardMaterial3D
	_ac_airflow(a)
	for k in 3:
		Mk.sph(self, 0.005, a + Vector3(0.33 - k * 0.018, 2.69, 0.36), ac_led if k == 0 else Mk.mat(Color("#3a3d40"), 0.4), Vector3.ONE, 6)


## A slim wall unit: the body, the seam of its front, the outlet with its flap. Its back is at `at`, its front
## towards local +z.
func _ac_wall(at: Vector3, rot: float, w: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = rot
	add_child(n)
	var white := Mk.mat(Color("#f4f4f1"), 0.35)
	Mk.soft(n, Vector3(w, 0.26, 0.18), Vector3(0, 0, 0.092), white, 0.03)
	Mk.box(n, Vector3(w - 0.03, 0.003, 0.004), Vector3(0, -0.045, 0.181), Mk.mat(Color("#c9ccce"), 0.5))
	Mk.box(n, Vector3(w - 0.08, 0.02, 0.07), Vector3(0, -0.122, 0.12), Mk.mat(Color("#26282c"), 0.6))
	ac_vanes.append(Mk.box(n, Vector3(w - 0.09, 0.005, 0.06), Vector3(0, -0.137, 0.13), white))
	for k in 12:
		Mk.box(n, Vector3(w - 0.1, 0.002, 0.006), Vector3(0, 0.1305, 0.03 + k * 0.011), Mk.mat(Color("#b9bcbe"), 0.6))
	if ac_led == null:
		ac_led = Mk.glow(Color("#7fd8ff"), 1.6).duplicate() as StandardMaterial3D
	Mk.sph(n, 0.005, Vector3(w / 2.0 - 0.06, -0.075, 0.18), ac_led, Vector3.ONE, 6)
	var q := Basis(Vector3.UP, deg_to_rad(rot))
	_ac_jets([[at + q * Vector3(0, -0.15, 0.15), deg_to_rad(rot), w * 0.4]], at)


## 1.20.0: 골목 슈퍼 · 골목 세탁소 · 분식 포장마차에도 에어컨과 조작기, 전등 스위치가 있다. 상황실의 냉난방 제어기에서도 같이
## 다룬다 (구역 3 · 4 · 5).
func shop_air() -> void:
	var from := get_child_count()
	ac_new_zone()
	_ac_unit(Vector3(7.9, 0, -0.6), -0.535)
	_ac_unit(Vector3(6.95, 0, 2.5), -0.535)
	_ac_controller(Vector3(5.172, 1.5, 3.86), 90.0, "ac4")
	lamp_rocker("super", _plate(Vector3(5.171, 1.26, 3.86), "switch1", -90.0, "super")[0])
	_usable("sw_super", Vector3(0.06, 0.14, 0.1), Vector3(5.2, 1.26, 3.86))
	ac_new_zone()
	_ac_wall(Vector3(-6.0, 2.215, 1.411), 0.0, 0.84)
	_ac_controller(Vector3(-8.089, 1.5, 4.12), 90.0, "ac5")
	lamp_rocker("laundry", _plate(Vector3(-8.089, 1.26, 4.12), "switch1", -90.0, "laundry")[0])
	_usable("sw_laundry", Vector3(0.06, 0.14, 0.1), Vector3(-8.06, 1.26, 4.12))
	for i in range(from, get_child_count()):
		_set_layer(get_child(i), SU_LAYER)
	# 포장마차: 뒤쪽 가로대에 매단 작은 냉온풍기, 앞 기둥에 단 조작기와 스위치
	from = get_child_count()
	ac_new_zone()
	var pipe := Mk.mat(Color("#9aa0a6"), 0.4, 0.6)
	_ac_wall(Vector3(-0.42, 2.06, 10.75), 180.0, 0.62)
	for x in [-0.62, -0.22]:
		Mk.box(self, Vector3(0.02, 0.2, 0.012), Vector3(x, 2.26, 10.765), pipe)
	Mk.box(self, Vector3(0.17, 0.38, 0.014), Vector3(-0.8, 1.425, 9.484), Mk.mat(Color("#d9dbd8"), 0.5, 0.2))
	for y in [1.28, 1.57]:
		Mk.box(self, Vector3(0.05, 0.02, 0.05), Vector3(-0.8, y, 9.51), pipe)
	_ac_controller(Vector3(-0.8, 1.5, 9.477), 180.0, "ac6")
	lamp_rocker("cart", _plate(Vector3(-0.8, 1.32, 9.477), "switch1", 0.0, "cart")[0])
	_usable("sw_cart", Vector3(0.1, 0.14, 0.06), Vector3(-0.8, 1.32, 9.45))
	for i in range(from, get_child_count()):
		_layer_all(get_child(i))


## Light groups behind wall switches: lights hide, glowing materials go dark, rockers tip.
func _lamp(id: String) -> Dictionary:
	if not lamp_groups.has(id):
		lamp_groups[id] = {"on": true, "pw": true, "items": [], "rockers": []}
	return lamp_groups[id]


func lamp_add(id: String, item: Object) -> void:
	(_lamp(id).items as Array).append(item)


## 불이 꺼져 있을 때만 빛나는 것 (스위치 위치 표시등).
func lamp_inv(id: String, m: BaseMaterial3D) -> void:
	var g := _lamp(id)
	if not g.has("inv"):
		g["inv"] = []
	(g.inv as Array).append(m)
	m.emission_enabled = not (bool(g.on) and bool(g.pw)) and bool(g.pw)


func lamp_rocker(id: String, r: Node3D) -> void:
	(_lamp(id).rockers as Array).append(r)
	r.rotation_degrees.x = 0.0


func lamp_glow(id: String, c: Color, e: float) -> StandardMaterial3D:
	var m := Mk.glow(c, e).duplicate() as StandardMaterial3D
	lamp_add(id, m)
	return m


func lamp_toggle(id: String) -> bool:
	var g := _lamp(id)
	var on := not bool(g.on)
	g.on = on
	_lamp_apply(id)
	for r in g.rockers:
		(r as Node3D).rotation_degrees.x = 0.0 if on else 5.0
	Sfx.play("click")
	return on


## A group is lit when its switch is on and its breaker in EPS실 is up.
func _lamp_apply(id: String) -> void:
	var g := _lamp(id)
	var on := bool(g.on) and bool(g.pw)
	for it in g.items:
		if it is BaseMaterial3D:
			(it as BaseMaterial3D).emission_enabled = on
		elif it is Node3D:
			(it as Node3D).visible = on
	for m in g.get("inv", []):
		(m as BaseMaterial3D).emission_enabled = bool(g.pw) and not on


func lamp_power(id: String, pw: bool) -> void:
	_lamp(id).pw = pw
	_lamp_apply(id)


func lamp_cut(id: String) -> bool:
	return not bool(_lamp(id).pw)


## The breaker for an AC zone went down: the unit stops (and stays off when power comes back).
func ac_cut(z: int) -> void:
	var cur := ac_zone
	ac_zone_set(z)
	if ac_on:
		_ac_cutting = true
		ac_press("power")
		_ac_cutting = false
	ac_zone_set(cur)


## The corridor's electrical box: a steel enclosure on the stair wall whose door opens on the
## breakers and the wiring behind it.
func _fuse_box() -> void:
	var fb := Node3D.new()
	fb.position = Vector3(-0.886, 1.6, -3.2)
	fb.rotation_degrees.y = -90.0
	add_child(fb)
	var steel := Mk.mat(Color("#9a9ea5"), 0.5, 0.4)
	Mk.box(fb, Vector3(0.32, 0.42, 0.006), Vector3(0, 0, 0.003), steel)
	for sx in [-0.157, 0.157]:
		Mk.box(fb, Vector3(0.006, 0.42, 0.112), Vector3(sx, 0, 0.056), steel)
	for sy in [-0.207, 0.207]:
		Mk.box(fb, Vector3(0.308, 0.006, 0.112), Vector3(0, sy, 0.056), steel)
	var gut := Node3D.new()
	fb.add_child(gut)
	# 1.22: 문 안쪽 목록과 같은 여섯 회로, 전선은 위아래 배선 덕트 속으로
	_panel_guts(gut, 0.3, 0.4, 1, 7, true, 0, 0.027)
	Mk.merge(gut)
	# conduit from the top of the box up into the ceiling
	Mk.cyl(self, 0.016, 1.09, Vector3(-0.925, 2.355, -3.27), Mk.mat(Color("#8f9499"), 0.5, 0.4), Vector3.ZERO, -1.0, 12)
	Mk.cyl(self, 0.022, 0.03, Vector3(-0.925, 1.825, -3.27), Mk.mat(Color("#6d7176"), 0.4, 0.6), Vector3.ZERO, -1.0, 12)
	# the door: hinged on its right edge, opening out into the corridor
	fuse_pv = Node3D.new()
	fuse_pv.position = Vector3(0.16, -0.21, 0.112)
	fb.add_child(fuse_pv)
	Mk.box(fuse_pv, Vector3(0.32, 0.42, 0.012), Vector3(-0.16, 0.21, 0.006), steel)
	for hy in [0.06, 0.36]:
		Mk.cyl(fuse_pv, 0.006, 0.05, Vector3(0.002, hy, 0.006), Mk.chrome(), Vector3.ZERO, -1.0, 8)
	Mk.box(fuse_pv, Vector3(0.012, 0.05, 0.012), Vector3(-0.29, 0.21, 0.018), Mk.mat(Color("#2b2d31"), 0.4, 0.4))
	_text(fuse_pv, "전기 분전함", Vector3(-0.16, 0.355, 0.0125), 44, Color("#c8323d"), Mk.dot_b, 0.0006)
	Mk.box(fuse_pv, Vector3(0.11, 0.05, 0.002), Vector3(-0.16, 0.28, 0.013), Mk.mat(Color("#f2c230"), 0.6))
	_text(fuse_pv, "감전 주의", Vector3(-0.16, 0.28, 0.0145), 34, Color("#1c1d20"), Mk.dot_b, 0.0006)
	var cl := _text(fuse_pv, "1  매장 조명\n2  기계 콘센트\n3  에어컨\n4  2층\n5  창고·지하\n6  예비", Vector3(-0.08, 0.22, -0.0035), 46, Color("#2b2723"), Mk.font_pen, 0.0006, 180.0)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Mk.box(fuse_pv, Vector3(0.2, 0.2, 0.002), Vector3(-0.16, 0.22, -0.001), Mk.mat(Color("#fbfaf6"), 0.95))
	_usable("fuse", Vector3(0.06, 0.42, 0.32), Vector3(-1.02, 1.6, -3.2))


func fuse_toggle() -> void:
	fuse_open = not fuse_open
	var tw := create_tween()
	tw.tween_property(fuse_pv, "rotation_degrees:y", 100.0 if fuse_open else 0.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	Sfx.play("click")


## Breakers on a DIN rail, the coloured wires from their terminals, and the neutral and earth bars
## of an open panel. Built in n, whose back plate is at z 0 with the inside toward +z; w × h is
## the inside. Panels with ducts route the wires through slotted trunking between the rows.
## skip: leave out the levers of the main breaker and the first skip - 1 branch breakers of the top
## row (EpsRoom puts moving ones there).
func _panel_guts(n: Node3D, w: float, h: float, rows: int, sd: int, ducts: bool, skip := 0, mw_set := 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var body := Mk.mat(Color("#f1f0ea"), 0.5)
	var lever := Mk.mat(Color("#2b2d31"), 0.45)
	var trunk := Mk.mat(Color("#9aa0a6"), 0.6)
	var copper := Mk.mat(Color("#c8814a"), 0.3, 0.8)
	var wire := [Mk.mat(Color("#7a4a2a"), 0.5), Mk.mat(Color("#1c1c1e"), 0.5), Mk.mat(Color("#8c8f93"), 0.5)]
	var blue := Mk.mat(Color("#2f5fb8"), 0.5)
	var earth := Mk.mat(Color("#4f9a3a"), 0.5)
	var tag := Mk.mat(Color("#fbfaf6"), 0.9)
	var railm := Mk.mat(Color("#b7bcc0"), 0.35, 0.8)
	var trunk_f := Mk.mat(Color("#b9bec3"), 0.6)
	Mk.box(n, Vector3(w - 0.02, h - 0.02, 0.004), Vector3(0, 0, 0.008), Mk.mat(Color("#d9dbd6"), 0.6, 0.1))
	var row_h := 0.21 if ducts else (h - 0.16) / float(rows)
	var mw := mw_set if mw_set > 0.0 else (0.036 if ducts else 0.019)
	for r in rows:
		var y := h / 2.0 - (0.13 if ducts else 0.1) - r * row_h
		Mk.box(n, Vector3(w - 0.05, 0.035, 0.008), Vector3(0, y, 0.014), railm)
		var x := -w / 2.0 + 0.035
		if r == 0:
			# main breaker, wider, fed by a thick cable from the top
			Mk.box(n, Vector3(0.054, 0.09, 0.066), Vector3(x + 0.027, y, 0.043), Mk.mat(Color("#e9e8e2"), 0.5))
			if skip == 0:
				Mk.box(n, Vector3(0.03, 0.02, 0.016), Vector3(x + 0.027, y + 0.008, 0.083), lever)
			Mk.box(n, Vector3(0.01, 0.008, 0.004), Vector3(x + 0.045, y - 0.03, 0.077), Mk.mat(Color("#e0b23a"), 0.5))
			for k in 3:
				var bx := x + 0.01 + k * 0.017
				Mk.tube(n, [Vector3(bx, y + 0.045, 0.05), Vector3(bx, y + 0.075, 0.05), Vector3(bx * 0.6 - w * 0.12, h / 2.0 - 0.02, 0.04), Vector3(-w * 0.2 + k * 0.012, h / 2.0 + 0.01, 0.04)], 0.0045, wire[k])
			x += 0.064
		var cnt := int((w / 2.0 - 0.025 - x) / mw)
		for i in cnt:
			var bx := x + mw / 2.0 + i * mw
			var on := rng.randf() > 0.12
			Mk.box(n, Vector3(mw - 0.0015, 0.075, 0.056), Vector3(bx, y, 0.038), body)
			Mk.box(n, Vector3(mw - 0.0015, 0.036, 0.012), Vector3(bx, y, 0.072), body)
			if r > 0 or i >= skip - 1:
				Mk.box(n, Vector3(mw * 0.45, 0.015, 0.012), Vector3(bx, y + (0.007 if on else -0.007), 0.082), lever)
			Mk.box(n, Vector3(mw * 0.65, 0.006, 0.002), Vector3(bx, y - 0.028, 0.067), tag)
			var m: Material = wire[i % 3]
			var j := rng.randf_range(-0.004, 0.004)
			if ducts:
				# short straight runs into the trunking above and below (cylinders, so the panel merges)
				for sx in [-0.008, 0.008]:
					Mk.cyl(n, 0.003, 0.05, Vector3(bx + sx + j, y + 0.063, 0.05), m, Vector3.ZERO, -1.0, 6)
					Mk.cyl(n, 0.003, 0.05, Vector3(bx + sx - j, y - 0.063, 0.05), blue if sx > 0.0 else m, Vector3.ZERO, -1.0, 6)
			else:
				var ex := -w / 2.0 + 0.03
				Mk.tube(n, [Vector3(bx, y + 0.037, 0.05), Vector3(bx, y + 0.06, 0.05), Vector3(lerpf(bx, ex, 0.5), y + 0.1 + j, 0.035 + j), Vector3(ex + j, h / 2.0 + 0.01, 0.03)], 0.0028, m)
				Mk.tube(n, [Vector3(bx, y - 0.037, 0.05), Vector3(bx, y - 0.065, 0.05), Vector3(lerpf(bx, w / 2.0 - 0.03, 0.4), y - 0.13 + j, 0.04), Vector3(w / 2.0 - 0.035 + j, -h / 2.0 - 0.01, 0.03)], 0.0028, blue if i % 3 == 2 else m)
		if ducts:
			for dy in ([y + 0.105, y - 0.105] if r == 0 else [y - 0.105]):
				Mk.box(n, Vector3(w - 0.04, 0.05, 0.05), Vector3(0, dy, 0.035), trunk)
				Mk.box(n, Vector3(w - 0.04, 0.052, 0.004), Vector3(0, dy, 0.061), trunk_f)
	# neutral and earth bars along the bottom, with their wires
	# 1.22: the wires go straight up into the lowest duct (they used to stop in the air)
	var by := -h / 2.0 + 0.035
	var duct_lo := h / 2.0 - 0.13 - (rows - 1) * row_h - 0.128
	for k in 2:
		var bx0 := -w * 0.25 + k * w * 0.42
		Mk.box(n, Vector3(w * 0.3, 0.012, 0.01), Vector3(bx0, by, 0.03), copper)
		for t in 5:
			var tx := bx0 - w * 0.12 + t * w * 0.06
			Mk.cyl(n, 0.004, 0.012, Vector3(tx, by, 0.038), Mk.chrome(), Vector3(90, 0, 0), -1.0, 8)
			if ducts:
				var wl := duct_lo - (by + 0.004)
				Mk.cyl(n, 0.0025, wl, Vector3(tx, by + 0.004 + wl / 2.0, 0.04), blue if k == 0 else earth, Vector3.ZERO, -1.0, 6)
			else:
				Mk.tube(n, [Vector3(tx, by + 0.006, 0.04), Vector3(tx + 0.004, by + 0.03, 0.045), Vector3(tx + 0.01, by + 0.06, 0.03)], 0.0025, blue if k == 0 else earth)


## EPS실 door: a steel leaf opening into the room, a lever handle, signs, and a card reader
## beside it that turns green for the admin account.
func _eps_door(o: Vector3) -> void:
	var steel := Mk.mat(Color("#8e9497"), 0.45, 0.55)
	var frame := Mk.mat(Color("#55595e"), 0.5, 0.4)
	var nick := Mk.mat(Color("#c9cbcf"), 0.28, 0.85)
	for sz in [0.305, 1.195]:
		Mk.box(self, Vector3(0.02, 2.06, 0.05), o + Vector3(2.99, 1.03, sz), frame)
	Mk.box(self, Vector3(0.02, 0.05, 0.94), o + Vector3(2.99, 2.025, 0.75), frame)
	var pv := _door("eps", o + Vector3(3.1, 0, 1.17), 0.84, 2.0, 90.0, -90.0, steel, -0.0225)
	# storage side (pivot -z): signs, lever handle, key cylinder
	Mk.box(pv, Vector3(0.36, 0.13, 0.006), Vector3(0.42, 1.62, -0.048), Mk.mat(Color("#1f3b6e"), 0.5))
	_text(pv, "EPS실", Vector3(0.42, 1.64, -0.052), 90, Color("#f4f6fa"), Mk.dot_b, 0.0006, 180.0)
	_text(pv, "전기 배선실", Vector3(0.42, 1.585, -0.052), 40, Color("#d5dceb"), Mk.dot, 0.0006, 180.0)
	Mk.box(pv, Vector3(0.3, 0.08, 0.004), Vector3(0.42, 1.42, -0.047), Mk.mat(Color("#f2c230"), 0.6))
	_text(pv, "관계자 외 출입 금지", Vector3(0.42, 1.42, -0.05), 40, Color("#2b2723"), Mk.dot_b, 0.0006, 180.0)
	for sd in [-1.0, 1.0]:
		var zf: float = -0.0225 + sd * 0.0225
		Mk.cyl(pv, 0.03, 0.012, Vector3(0.75, 1.0, zf + sd * 0.006), nick, Vector3(90, 0, 0), -1.0, 16)
		Mk.box(pv, Vector3(0.13, 0.02, 0.018), Vector3(0.7, 1.0, zf + sd * 0.022), nick)
	Mk.cyl(pv, 0.012, 0.012, Vector3(0.75, 0.9, -0.051), Mk.mat(Color("#c9a64a"), 0.3, 0.7), Vector3(90, 0, 0), -1.0, 12)
	# room side: a door closer at the top
	Mk.box(pv, Vector3(0.26, 0.05, 0.05), Vector3(0.2, 1.93, 0.025), Mk.mat(Color("#b9bcc0"), 0.4, 0.5))
	Mk.box(pv, Vector3(0.3, 0.015, 0.015), Vector3(0.34, 1.965, 0.06), Mk.mat(Color("#3a3d44"), 0.4, 0.6))
	var blk := _block(Vector3(0.2, 2.1, 0.84), o + Vector3(3.1, 1.05, 0.75))
	doors.eps.block = blk
	# card reader on the wall beside the door
	Mk.box(self, Vector3(0.02, 0.13, 0.08), o + Vector3(2.99, 1.22, 0.14), Mk.mat(Color("#1d1f24"), 0.45))
	Mk.box(self, Vector3(0.004, 0.05, 0.05), o + Vector3(2.978, 1.2, 0.14), Mk.mat(Color("#2b2e35"), 0.3, 0.3))
	eps_led = Mk.glow(Color("#ff4a3d"), 3.0).duplicate() as StandardMaterial3D
	Mk.sph(self, 0.006, o + Vector3(2.978, 1.265, 0.14), eps_led, Vector3(0.6, 1, 1), 10)
	_text(self, "관리자 카드", o + Vector3(2.977, 1.155, 0.14), 26, Color("#c9ccd2"), Mk.dot, 0.0006, -90.0)
	_usable("eps", Vector3(0.1, 2.0, 0.84), o + Vector3(2.93, 1.0, 0.75))


func eps_open(quiet := false) -> void:
	if is_open("eps"):
		return
	eps_led.albedo_color = Color("#3ad06a")
	eps_led.emission = Color("#3ad06a")
	open_door("eps", quiet)


## Inside EPS실: the riser cable ladder, the meter box, the comms cabinet, the lighting and power
## panel (open), an indoor fire hydrant cabinet with its alarm bell, push button and lamp, the
## sprinkler riser with its alarm valve, an extinguisher, a smoke detector and the check sheet.
func _eps_room(o: Vector3) -> void:
	var c := o + Vector3(4.1, 0, 0.75)
	var paint := Mk.mat(Color("#c9ccc8"), 0.9)
	var red := Mk.mat(Color("#c8323d"), 0.4, 0.2)
	var dark := Mk.mat(Color("#1d1f24"), 0.5)
	# 1.26.1: 바닥 · 천장 · 바깥 벽 · 등은 Eps2가 넓힌 방 (x 3.1 .. 9.55, z -2.2 .. 2.2)으로 짓는다.
	# 옛 동쪽 벽은 분전반 · 계량기 · 케이블 사다리가 달린 칸막이로 남는다 (z -0.55 .. 1.6), 양 끝에 철 모서리
	Mk.box(self, Vector3(0.1, 2.6, 2.15), o + Vector3(5.15, 1.3, 0.525), paint)
	for ez in [-0.556, 1.606]:
		Mk.box(self, Vector3(0.12, 2.6, 0.012), o + Vector3(5.15, 1.3, ez), Mk.mat(Color("#8d9196"), 0.5, 0.4))
	_block(Vector3(0.2, 3.0, 2.2), o + Vector3(5.15, 1.5, 0.525))
	# riser: vertical cable ladder with its cables, fire stopping at the slab
	var galv := Mk.mat(Color("#a9adb1"), 0.38, 0.75)
	for sz in [-0.3, 0.1]:
		Mk.box(self, Vector3(0.06, 2.6, 0.02), o + Vector3(4.99, 1.3, sz), galv)
	for i in 9:
		Mk.box(self, Vector3(0.02, 0.02, 0.4), o + Vector3(5.0, 0.16 + i * 0.295, -0.1), galv)
	for i in 6:
		Mk.cyl(self, 0.012 + (i % 3) * 0.004, 2.6, o + Vector3(4.955, 1.3, -0.26 + i * 0.065), Mk.mat(Color("#2a2b2e") if i % 2 == 0 else Color("#5b5f66"), 0.6), Vector3.ZERO, -1.0, 10)
	for fy in [0.03, 2.57]:
		Mk.box(self, Vector3(0.14, 0.06, 0.48), o + Vector3(4.98, fy, -0.1), Mk.mat(Color("#b04a3a"), 0.9))
	_text(self, "내화 충전", o + Vector3(4.906, 0.09, -0.1), 30, Color("#2b2723"), Mk.dot_b, 0.0006, -90.0)
	# meter box with the kWh meter, comms cabinet, earth terminal box
	Mk.box(self, Vector3(0.1, 0.42, 0.34), o + Vector3(5.05, 0.98, 0.5), Mk.mat(Color("#d9d4c7"), 0.6))
	_text(self, "통신 단자함", o + Vector3(4.998, 1.14, 0.5), 36, Color("#2b2723"), Mk.dot_b, 0.0006, -90.0)
	for k in 3:
		Mk.tube(self, [o + Vector3(5.02, 1.19, 0.4 + k * 0.03), o + Vector3(5.0, 1.5, 0.3 + k * 0.02), o + Vector3(4.97, 1.6, 0.05 - k * 0.05), o + Vector3(4.96, 2.3, 0.0 - k * 0.05)], 0.004, Mk.mat([Color("#3a72c8"), Color("#e8e6df"), Color("#e0b23a")][k], 0.5))
	Mk.box(self, Vector3(0.06, 0.16, 0.14), o + Vector3(5.07, 0.42, 0.75), Mk.mat(Color("#b9bcc0"), 0.5, 0.3))
	_text(self, "접지 단자함", o + Vector3(5.038, 0.47, 0.75), 26, Color("#2b2723"), Mk.dot_b, 0.0006, -90.0)
	Mk.tube(self, [o + Vector3(5.06, 0.34, 0.75), o + Vector3(5.05, 0.15, 0.78), o + Vector3(5.04, 0.03, 0.9)], 0.005, Mk.mat(Color("#4f9a3a"), 0.5))
	# lighting and power panel: built by EpsRoom with working breakers
	# indoor fire hydrant cabinet with its alarm lamp, push button and bell
	var hy := o + Vector3(4.4, 0, 2.11)
	# hollow steel cabinet: back, sides, top and bottom, a front frame round the glass window
	Mk.box(self, Vector3(0.66, 1.06, 0.02), hy + Vector3(0, 0.95, 0.08), Mk.mat(Color("#5a1d20"), 0.6))
	for sx in [-0.34, 0.34]:
		Mk.box(self, Vector3(0.02, 1.1, 0.165), hy + Vector3(sx, 0.95, 0.0075), red)
	for sy in [0.41, 1.49]:
		Mk.box(self, Vector3(0.66, 0.02, 0.165), hy + Vector3(0, sy, 0.0075), red)
	Mk.cyl(self, 0.2, 0.07, hy + Vector3(-0.05, 0.82, 0.02), Mk.mat(Color("#e8dcc0"), 0.7), Vector3(90, 0, 0), 0.2, 24)
	for k in 4:
		Mk.tube(self, [hy + Vector3(-0.05 + 0.19 * cos(k * 0.5), 0.82 + 0.19 * sin(k * 0.5), -0.017), hy + Vector3(-0.05 + 0.19 * cos(k * 0.5 + 0.25), 0.82 + 0.19 * sin(k * 0.5 + 0.25), -0.017)], 0.004, Mk.mat(Color("#cfc2a4"), 0.7))
	Mk.cyl(self, 0.08, 0.072, hy + Vector3(-0.05, 0.82, 0.02), Mk.mat(Color("#b8322e"), 0.5), Vector3(90, 0, 0), -1.0, 18)
	Mk.cyl(self, 0.03, 0.12, hy + Vector3(0.22, 0.7, 0.0), Mk.mat(Color("#c9a24a"), 0.3, 0.8), Vector3.ZERO, -1.0, 12)
	Mk.cyl(self, 0.016, 0.16, hy + Vector3(0.22, 0.86, 0.0), Mk.mat(Color("#2b2d31"), 0.5), Vector3.ZERO, 0.026, 12)
	_block(Vector3(0.75, 1.7, 0.2), hy + Vector3(0, 0.85, -0.02))
	# sprinkler riser: alarm valve with gauges, gate valve with its wheel, drain
	var rp := o + Vector3(4.6, 0, -1.95)
	Mk.cyl(self, 0.05, 2.6, rp + Vector3(0, 1.3, 0), red, Vector3.ZERO, -1.0, 18)
	Mk.cyl(self, 0.09, 0.3, rp + Vector3(0, 1.1, 0), red, Vector3.ZERO, -1.0, 20)
	for fy in [0.94, 1.26]:
		Mk.cyl(self, 0.1, 0.025, rp + Vector3(0, fy, 0), red, Vector3.ZERO, -1.0, 20)
	for g in [[1.32, -0.07], [0.9, -0.07]]:
		var gp: Vector3 = rp + Vector3(-0.1, float(g[0]), float(g[1]) + 0.07)
		Mk.cyl(self, 0.008, 0.06, gp + Vector3(0.03, 0, 0), Mk.mat(Color("#c9a24a"), 0.3, 0.8), Vector3(0, 0, 90), -1.0, 8)
		Mk.cyl(self, 0.035, 0.02, gp, Mk.chrome(), Vector3(0, 0, 90), -1.0, 18)
		Mk.cyl(self, 0.03, 0.002, gp + Vector3(-0.011, 0, 0), Mk.mat(Color("#f6f5f0"), 0.5), Vector3(0, 0, 90), -1.0, 18)
		if float(g[0]) > 1.0:
			Mk.box(self, Vector3(0.002, 0.003, 0.024), gp + Vector3(-0.013, 0.005, 0.004), dark, Vector3(40, 0, 0))
	Mk.cyl(self, 0.07, 0.16, rp + Vector3(0, 0.6, 0), red, Vector3.ZERO, -1.0, 18)
	Mk.cyl(self, 0.008, 0.2, rp + Vector3(0, 0.78, 0), Mk.chrome(), Vector3.ZERO, -1.0, 8)
	var ring: Array = []
	for k in 16:
		ring.append(rp + Vector3(cos(k * TAU / 16.0) * 0.08, 0.86, sin(k * TAU / 16.0) * 0.08))
	Mk.tube(self, ring, 0.008, red, true)
	for k in 3:
		Mk.box(self, Vector3(0.16, 0.008, 0.01), rp + Vector3(0, 0.86, 0), red, Vector3(0, k * 60.0, 0))
	Mk.cyl(self, 0.022, 0.5, rp + Vector3(-0.25, 1.0, 0), red, Vector3(0, 0, 90), -1.0, 12)
	Mk.cyl(self, 0.022, 0.95, rp + Vector3(-0.5, 0.53, 0), red, Vector3.ZERO, -1.0, 12)
	Mk.box(self, Vector3(0.22, 0.008, 0.22), rp + Vector3(-0.5, 0.004, 0), Mk.mat(Color("#3a3c3f"), 0.6, 0.4))
	Mk.box(self, Vector3(0.002, 0.08, 0.14), rp + Vector3(-0.095, 1.16, 0), Mk.mat(Color("#fbfaf6"), 0.9))
	_text(self, "알람 밸브\n평상시 열림", rp + Vector3(-0.097, 1.16, 0), 26, Color("#2b2723"), Mk.dot_b, 0.0006, -90.0)
	_block(Vector3(0.3, 2.6, 0.3), rp + Vector3(0, 1.3, 0))
	_extinguisher(o + Vector3(3.35, 0, -2.0), o + Vector3(3.35, 1.45, -2.194), 0.0)
	# ceiling: smoke detector, sprinkler head; exit sign over the door; the monthly check sheet
	Mk.cyl(self, 0.06, 0.03, c + Vector3(0.4, 2.585, 0.4), Mk.mat(Color("#f2f1ec"), 0.5), Vector3.ZERO, -1.0, 20)
	Mk.sph(self, 0.004, c + Vector3(0.43, 2.568, 0.4), Mk.glow(Color("#ff4a3d"), 2.0), Vector3.ONE, 6)
	_sprinkler(c + Vector3(0.4, 2.6, -0.5), Mk.mat(Color("#c9a24a"), 0.3, 0.8))
	Mk.box(self, Vector3(0.03, 0.14, 0.34), o + Vector3(3.125, 2.25, 0.75), Mk.glow(Color("#1fbf5a"), 1.6))
	_text(self, "비상구", o + Vector3(3.142, 2.25, 0.75), 70, Color("#f4fff6"), Mk.dot_b, 0.0006, 90.0)
	# the daily fire safety check sheet: a printed form for this month, ticked in pen up to yesterday
	# 1.26.2: 왼쪽 끝이 소화기 표지 밑으로 들어가 있었다 → 표지 오른쪽으로 비켜 붙인다
	Mk.box(self, Vector3(0.38, 0.27, 0.003), o + Vector3(3.78, 1.5, -2.198), Mk.mat(Color("#fbfaf6"), 0.95))
	var sq := QuadMesh.new()
	sq.size = Vector2(0.374, 0.2644)
	var sheet := MeshInstance3D.new()
	sheet.mesh = sq
	sheet.material_override = Forms.fire_check(self)
	sheet.position = o + Vector3(3.78, 1.5, -2.1962)
	add_child(sheet)
	eps = EpsRoom.new()
	eps.fl = self
	add_child(eps)
	eps.build(o)
	eps2 = Eps2.new()
	eps2.fl = self
	eps2.position = o
	add_child(eps2)
	eps2.build()


## A sagging wire between two points.
func _sag(a: Vector3, b: Vector3, sag: float) -> Array:
	var pts: Array = []
	for i in 9:
		var t := i / 8.0
		pts.append(a.lerp(b, t) + Vector3(0, -sag * 4.0 * t * (1.0 - t), 0))
	return pts


## More of the alley behind 내 방: the pole's transformer and wires, water tanks and an antenna on
## the roofs, stars.
func _window_view(wz: float, wv: Node3D) -> void:
	var pole := Mk.mat(Color("#3c3f44"), 0.5, 0.4)
	var grey := Mk.mat(Color("#8d9196"), 0.5, 0.4)
	var ins := Mk.mat(Color("#d9d6cf"), 0.4)
	var wire := Mk.mat(Color("#141518"), 0.6)
	var pz := wz - 1.4
	Mk.box(wv, Vector3(0.05, 0.05, 0.9), Vector3(4.6, 3.2, pz), pole)
	for sz in [-0.4, 0.0, 0.4]:
		Mk.cyl(wv, 0.016, 0.06, Vector3(4.6, 3.255, pz + sz), ins, Vector3.ZERO, 0.024, 10)
		Mk.tube(self, _sag(Vector3(4.6, 3.29, pz + sz), Vector3(4.6, 3.35, pz + sz - 4.0), 0.25), 0.006, wire)
		Mk.tube(self, _sag(Vector3(4.6, 3.29, pz + sz), Vector3(4.6, 3.4, pz + sz + 3.2), 0.22), 0.006, wire)
	Mk.cyl(wv, 0.13, 0.38, Vector3(4.8, 2.75, pz), grey, Vector3.ZERO, -1.0, 18)
	Mk.cyl(wv, 0.136, 0.02, Vector3(4.8, 2.95, pz), grey, Vector3.ZERO, -1.0, 18)
	Mk.box(wv, Vector3(0.12, 0.3, 0.06), Vector3(4.69, 2.75, pz), pole)
	for k in 2:
		Mk.cyl(wv, 0.014, 0.08, Vector3(4.8 + k * 0.06 - 0.03, 3.0, pz), ins, Vector3.ZERO, 0.02, 8)
	Mk.tube(self, _sag(Vector3(4.6, 3.05, pz + 0.05), Vector3(5.0, 2.55, -1.55), 0.08), 0.005, wire)
	Mk.box(wv, Vector3(0.03, 0.4, 0.2), Vector3(4.55, 1.3, pz), Mk.mat(Color("#e8e6df"), 0.7))
	_text(self, "전주 1203", Vector3(4.533, 1.3, pz), 40, Color("#2b2723"), Mk.dot_b, 0.0006, -90.0)
	# rooftops
	var tank := Mk.mat(Color("#2f6f8f"), 0.5)
	Mk.cyl(wv, 0.32, 0.55, Vector3(5.7, 4.28, -1.8), tank, Vector3.ZERO, -1.0, 20)
	Mk.sph(wv, 0.32, Vector3(5.7, 4.55, -1.8), tank, Vector3(1, 0.3, 1), 16)
	Mk.cyl(wv, 0.3, 0.5, Vector3(5.8, 5.25, -4.4), Mk.mat(Color("#c9a23a"), 0.5), Vector3.ZERO, -1.0, 20)
	Mk.box(wv, Vector3(0.6, 0.6, 0.7), Vector3(6.0, 5.3, -4.9), Mk.mat(Color("#3a3e46"), 0.9))
	for i in 6:
		Mk.box(wv, Vector3(0.02, 0.3, 0.02), Vector3(5.42, 3.35, -3.85 + i * 0.3), grey)
	Mk.box(wv, Vector3(0.02, 0.02, 1.6), Vector3(5.42, 3.5, -3.1), grey)
	Mk.cyl(wv, 0.012, 1.2, Vector3(7.6, 7.1, -2.2), grey, Vector3.ZERO, -1.0, 8)
	for k in 3:
		Mk.box(wv, Vector3(0.02, 0.02, 0.5 - k * 0.12), Vector3(7.6, 7.3 + k * 0.2, -2.2), grey)
	Mk.sph(wv, 0.03, Vector3(7.6, 7.72, -2.2), Mk.glow(Color("#ff4a3d"), 2.0), Vector3.ONE, 8)
	# stars
	var srng := RandomNumberGenerator.new()
	srng.seed = 33
	var star := Mk.glow(Color("#f4f6ff"), 2.4)
	for i in 28:
		Mk.sph(wv, srng.randf_range(0.012, 0.022), Vector3(9.45, srng.randf_range(3.2, 6.8), srng.randf_range(-10.5, -1.6)), star, Vector3.ONE, 6)


## Things in the alley in front of the shop: a manhole, a drain grate, a speed bump and road paint,
## 1.14.3: a convex traffic mirror in the far corner of the alley, after a real one: an orange pole with a
## cap, two clamps on it holding an arm and a plate; the head has a ribbed orange back, a thick orange rim,
## the domed mirror and a hood over the top. Its face looks along yaw (local +z), tipped down a little.
func _traffic_mirror(p: Node3D, at: Vector3, yaw: float) -> void:
	# 1.23: half as big again, and a real mirror (RoadMirror) in the head
	var orange := Mk.mat(Color("#ee7a1e"), 0.45)
	var dark_or := Mk.mat(Color("#c95f12"), 0.55)
	var steel := Mk.mat(Color("#a9afb5"), 0.35, 0.7)
	var white := Mk.mat(Color("#f1efe8"), 0.5)
	const R := 0.46
	const HY := 2.62
	var pv := Node3D.new()
	pv.position = at
	pv.rotation_degrees.y = yaw
	p.add_child(pv)
	Mk.cyl(pv, 0.044, 3.0, Vector3(0, 1.5, 0), orange, Vector3.ZERO, -1.0, 18)
	Mk.sph(pv, 0.05, Vector3(0, 3.0, 0), dark_or, Vector3(1, 0.6, 1), 16)
	for y in [0.55, 0.85, 1.15]:
		Mk.cyl(pv, 0.0452, 0.14, Vector3(0, y, 0), white, Vector3.ZERO, -1.0, 18)
	Mk.cyl(pv, 0.11, 0.014, Vector3(0, 0.007, 0), Mk.mat(Color("#7d8288"), 0.6, 0.3), Vector3.ZERO, -1.0, 24)
	for k in 4:
		Mk.cyl(pv, 0.01, 0.02, Vector3(cos(k * PI / 2.0 + 0.78) * 0.085, 0.02, sin(k * PI / 2.0 + 0.78) * 0.085), steel, Vector3.ZERO, -1.0, 6)
	# two clamps round the pole with bolts, an arm forward to the plate on the head's back
	for cy in [HY - 0.16, HY + 0.16]:
		Mk.cyl(pv, 0.053, 0.04, Vector3(0, cy, 0), steel, Vector3.ZERO, -1.0, 18)
		for sx in [-1.0, 1.0]:
			Mk.cyl(pv, 0.009, 0.034, Vector3(sx * 0.056, cy, 0.034), steel, Vector3(90, 0, 0), -1.0, 6)
		Mk.box(pv, Vector3(0.05, 0.028, 0.12), Vector3(0, cy, 0.1), steel)
	Mk.box(pv, Vector3(0.12, 0.42, 0.014), Vector3(0, HY, 0.165), steel)
	var hd := Node3D.new()
	hd.position = Vector3(0, HY, 0.235)
	hd.rotation_degrees.x = 9.0
	pv.add_child(hd)
	# the ribbed back: a shallow dish, ribs running out from the middle, a ring
	Mk.cyl(hd, R + 0.012, 0.06, Vector3(0, 0, -0.03), dark_or, Vector3(90, 0, 0), R * 0.74, 44)
	for k in 8:
		var a := k * PI / 4.0
		Mk.box(hd, Vector3(0.026, 0.35, 0.02), Vector3(sin(a) * 0.21, cos(a) * 0.21, -0.054), dark_or, Vector3(0, 0, -rad_to_deg(a)))
	var ring: Array = []
	for k in 32:
		ring.append(Vector3(cos(TAU * k / 32.0) * 0.28, sin(TAU * k / 32.0) * 0.28, -0.058))
	Mk.tube(hd, ring, 0.01, dark_or, true)
	var rim: Array = []
	for k in 56:
		rim.append(Vector3(cos(TAU * k / 56.0) * (R + 0.017), sin(TAU * k / 56.0) * (R + 0.017), 0.012))
	Mk.tube(hd, rim, 0.026, orange, true)
	var hood := orange.duplicate() as StandardMaterial3D
	hood.cull_mode = BaseMaterial3D.CULL_DISABLED
	Mk.part(hd, _visor_mesh(R + 0.045, 0.17, 22.0, 158.0), Vector3.ZERO, hood)
	# the yellow plate under the head
	Mk.soft(pv, Vector3(0.62, 0.17, 0.012), Vector3(0, HY - R - 0.19, 0.07), Mk.mat(Color("#f0c52e"), 0.5), 0.02)
	Loft.text(pv, "보행자 주의", Vector3(0, HY - R - 0.19, 0.0775), 0.5, 0.1, Color("#1d1f23"), Mk.font_b)
	var rm := RoadMirror.new()
	rm.position = at + Basis(Vector3.UP, deg_to_rad(yaw)) * (hd.position + hd.basis * Vector3(0, 0, 0.004))
	rm.rotation_degrees = Vector3(9.0, yaw, 0)
	add_child(rm)
	rm.build(R, 0.075)


## A shallow dome facing +z: radius r, h high in the middle, its texture laid flat over it.
static func _dome_mesh(r: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NR := 8
	const NS := 40
	for i in NR + 1:
		var rr := r * float(i) / NR
		for j in NS + 1:
			var a := TAU * float(j) / NS
			var x := cos(a) * rr
			var y := sin(a) * rr
			st.set_normal(Vector3(2.0 * h * x / (r * r), 2.0 * h * y / (r * r), 1.0).normalized())
			st.set_uv(Vector2(0.5 + x / (2.0 * r), 0.5 - y / (2.0 * r)))
			st.add_vertex(Vector3(x, y, h * (1.0 - (rr * rr) / (r * r))))
	for i in NR:
		for j in NS:
			var a0 := i * (NS + 1) + j
			var b0 := a0 + NS + 1
			for q in [a0, a0 + 1, b0, a0 + 1, b0 + 1, b0]:
				st.add_index(q)
	st.generate_tangents()
	return st.commit()


## A curved band (a hood): radius r, from angle a0 to a1 (degrees, from +x), w deep toward +z.
static func _visor_mesh(r: float, w: float, a0: float, a1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 28
	for k in N + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(k) / N))
		var nrm := Vector3(-cos(a), -sin(a), 0)
		for z in [-0.01, w]:
			st.set_normal(nrm)
			st.set_uv(Vector2(float(k) / N, 0.0 if z < 0.0 else 1.0))
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r, z))
	for k in N:
		var i := k * 2
		for q in [i, i + 1, i + 2, i + 1, i + 3, i + 2]:
			st.add_index(q)
	return st.commit()


## a convex mirror, a parked scooter, cones, rubbish bags out for collection, overhead wires.
func _street_props() -> void:
	var sp := Node3D.new()
	add_child(sp)
	var orange := Mk.mat(Color("#e8731c"), 0.5)
	var paint := Mk.mat(Color("#e8e6df"), 0.7)
	# a concrete gutter along the curb, a rain drain set in it, a manhole in the road
	Road.sheet(sp, -10.0, 9.3, 5.86, 6.16, 0.004, Mk.mat(Color("#5d5f62"), 0.9))
	for dc in Road.DRAINS:
		Road.drain(sp, dc)
	Road.manhole(sp, Road.MANHOLE)
	# a rubber speed bump across the alley
	Road.bump(sp, -3.6, 6.2, 8.65)
	var sl := Mk.label(sp, "천천히", Vector3(-1.6, 0.004, 7.42), 270, Color("#e8e6df"), Mk.font_b, 0.0025)
	sl.rotation_degrees = Vector3(-90, 90, 0)
	sl.shaded = true
	for pl in [[0.5, 4.7], [5.5, 8.5]]:
		Mk.box(sp, Vector3(float(pl[1]) - float(pl[0]), 0.003, 0.1), Vector3((float(pl[0]) + float(pl[1])) / 2.0, 0.002, 6.23), paint)
	_traffic_mirror(sp, Vector3(-9.4, Street.UP, 9.4), 136.0)
	# a delivery scooter parked on its side stand
	_scooter(sp, Vector3(-2.75, 0.08, 5.22), 6.0)
	# traffic cones along the kerb beside the 슈퍼's crates (clear of its door), rubbish put out in front of the laundry
	for cp in [Vector3(7.9, 0.08, 5.54), Vector3(8.4, 0.08, 5.54)]:
		_cone(sp, cp)
	Sacks.cardboard(sp, Vector3(-7.6, 0.08, 4.752), 0.0, 9.5)
	Sacks.sack(sp, Vector3(-7.2, 0.08, 5.12), 18.0, 1.0, "general", 1.0)
	Sacks.sack(sp, Vector3(-6.73, 0.08, 5.06), -14.0, 0.94, "general", 2.3)
	Sacks.sack(sp, Vector3(-6.94, 0.08, 5.46), 26.0, 0.62, "food", 3.6)
	Sacks.sack(sp, Vector3(-6.24, 0.08, 5.12), 8.0, 0.98, "clear", 4.4)
	# 1.14.4: the utility poles and every line overhead, each made off on a fitting at both ends (Poles)
	Poles.build(sp)
	Mk.merge(sp)
	_layer_all(sp)
	# the alley is walkable for everyone since 1.13 (main.gd "exit"): its edges and the bigger things in it
	# 1.23.1: 골목 문화회관 입구는 안으로 들어간 자리라 그 앞에서 벽을 끊는다
	_block(Vector3(Aud.FX.x + 10.0, 3.0, 0.3), Vector3((Aud.FX.x - 10.0) / 2.0, 1.5, Street.WALL - 0.15))
	_block(Vector3(9.3 - Aud.FX.y, 3.0, 0.3), Vector3((Aud.FX.y + 9.3) / 2.0, 1.5, Street.WALL - 0.15))
	for x: float in [Aud.FX.x - 0.1, Aud.FX.y + 0.1]:
		_block(Vector3(0.2, 3.0, Aud.FZ - Street.WALL), Vector3(x, 1.5, (Aud.FZ + Street.WALL) / 2.0))
	_block(Vector3(Aud.FX.y - Aud.FX.x, 3.0, 0.2), Vector3((Aud.FX.x + Aud.FX.y) / 2.0, 1.5, Aud.FZ + 0.1))
	_usable("aud_in", Vector3(2.9, 2.2, 0.1), Vector3((Aud.FX.x + Aud.FX.y) / 2.0, 1.2, Aud.FZ - 0.07))
	for x: float in [Aud.FX.x - 0.35, Aud.FX.y + 0.35]:
		_block(Vector3(0.5, 0.9, 0.3), Vector3(x, 0.45, Street.WALL - 0.45))
	_block(Vector3(0.3, 3.0, 6.55), Vector3(8.4, 1.5, 8.125))
	for bp in [Vector3(0.0, 1.5, 5.6), Vector3(-9.4, 1.5, 9.4)]:
		_block(Vector3(0.16, 3.0, 0.16), bp)
	for bp in [Poles.A, Poles.B]:
		_block(Vector3(0.26, 3.0, 0.26), Vector3(bp.x, 1.5, bp.z))
	_block(Vector3(1.85, 1.3, 0.55), Vector3(-2.85, 0.65, 5.22))
	_block(Vector3(0.85, 0.8, 0.36), Vector3(8.15, 0.4, 5.5))
	_block(Vector3(1.4, 0.8, 0.8), Vector3(-6.72, 0.4, 5.22))
	_usable("enter", Vector3(0.9, 2.0, 0.08), Vector3(1.9, 1.05, 4.64))
