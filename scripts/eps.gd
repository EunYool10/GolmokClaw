class_name EpsRoom
extends Node3D
## The parts of EPS실 that work (1.8.1). The lighting and power panel's breakers cut real circuits
## in the building, the kWh meter counts what is switched on, the fire alarm push button rings the
## bell and flashes the lamp (and puts a warning on the 3층 sign), the hydrant cabinet opens, and
## the alarm valve's test drain runs water until the valve trips the bell.
## Floors builds it (floors.eps) from _eps_room; main.gd forwards the keys while you look at the
## panel. Breaker positions are not saved: every visit starts with everything on.

signal note(msg: String)
## 발신기가 눌리거나(on) 복구됐다. at: 누른 곳 (FireSys.CABINETS의 번호, -1: EPS실), remote: 상황실에서 원격으로.
signal pulled(on: bool, at: int, remote: bool)
## A circuit that main.gd looks after (1, 2: the 1층 lights) changed.
signal power(k: int, on: bool)

const CIRCUITS := ["주 차단기", "1층 천장 조명", "1층 스포트 조명", "1층 에어컨", "2층 · 놀이방 조명", "2층 에어컨",
	"3층 상황실 조명", "CCTV · 영상 벽", "직원 통로 조명", "지하 창고 조명", "3층 에어컨 · 환풍기"]
## Panel geometry, from _panel_guts with ducts: row 0 rail height, main breaker x, first branch x.
const ROW_Y := 0.27
const MAIN_X := -0.218
const BR_X := -0.163
const BR_W := 0.036

var fl: Floors
var on: Array = []
var sel := 0
var ins := false
var alarm_btn := false
var alarm_valve := false
## Where the alarm was pressed: -1 here (or the remote panel), otherwise a FireSys cabinet.
var alarm_at := -1
var hyd_open := false
var pd_open := true
var _pd: Node3D
var _pd_o := Vector3.ZERO
var valve_open := false
var kwh := 4821.7
## 1.26.1: 위쪽 전원 (저압 배전반 ACB · 비상 발전기, Eps2). 끊기면 차단기가 올라가 있어도 전기가 들어오지 않는다.
var feed := true

var _levers: Array = []
var _hi: MeshInstance3D
var _hyd: Node3D
var _lamp: StandardMaterial3D
var _btn: Node3D
var _bell: AudioStreamPlayer3D
var _water: AudioStreamPlayer3D
var _needle: Node3D
var _handle: Node3D
var _meter_l: Label3D
var _pulse: StandardMaterial3D
var _t := 0.0
var _sec := 1.0
var _trip := -1.0


func build(o: Vector3) -> void:
	for k in CIRCUITS.size():
		on.append(true)
	_panel(o)
	_meter(o)
	_hydrant(o + Vector3(4.4, 0, 2.11))
	_valve(o + Vector3(4.6, 0, -1.95))


func set_feed(v: bool) -> void:
	if feed == v:
		return
	feed = v
	for c in range(1, CIRCUITS.size()):
		_apply(c)


## The breakers that are down (0: the main one).
func down() -> Array:
	var out: Array = []
	for k in on.size():
		if not bool(on[k]):
			out.append(k)
	return out


## Puts up every breaker that is down (only those in which, if given): somebody was asked to on the phone.
func raise(which: Array = []) -> int:
	var n := 0
	for k in down():
		if which.is_empty() or k in which:
			_flip(k, true, true)
			n += 1
	return n


func powered(k: int) -> bool:
	if on.is_empty():
		return true
	return feed and bool(on[0]) and (k == 0 or bool(on[k]))


# --- lighting and power panel ---------------------------------------------------------------

func _panel(o: Vector3) -> void:
	var pn := Node3D.new()
	pn.position = o + Vector3(5.1, 1.45, 1.25)
	pn.rotation_degrees.y = -90.0
	add_child(pn)
	var pm := Mk.mat(Color("#b5b9bd"), 0.5, 0.35)
	Mk.box(pn, Vector3(0.58, 0.82, 0.006), Vector3(0, 0, 0.003), pm)
	for sx in [-0.287, 0.287]:
		Mk.box(pn, Vector3(0.006, 0.82, 0.16), Vector3(sx, 0, 0.08), pm)
	for sy in [-0.407, 0.407]:
		Mk.box(pn, Vector3(0.568, 0.006, 0.16), Vector3(0, sy, 0.08), pm)
	fl._panel_guts(pn, 0.56, 0.8, 3, 11, true, CIRCUITS.size())
	# the door, hinged on the side away from the hydrant cabinet and standing open
	# (1.26.2: 열고 닫는다. 합치는 상자 밖에 따로 두고 pdoor()로 돌린다)
	var dq := Node3D.new()
	dq.transform = pn.transform
	add_child(dq)
	var pd := Node3D.new()
	pd.position = Vector3(-0.29, -0.41, 0.16)
	pd.rotation_degrees.y = -105.0
	dq.add_child(pd)
	_pd = pd
	Mk.box(pd, Vector3(0.58, 0.82, 0.014), Vector3(0.29, 0.41, 0.007), pm)
	for hy in [0.12, 0.7]:
		Mk.cyl(pd, 0.006, 0.06, Vector3(0.0, hy, 0.007), Mk.chrome(), Vector3.ZERO, -1.0, 8)
	Mk.box(pd, Vector3(0.36, 0.08, 0.002), Vector3(0.29, 0.68, 0.015), Mk.mat(Color("#fbfaf6"), 0.9))
	fl._text(pd, "전등·전열 분전반", Vector3(0.29, 0.68, 0.0165), 40, Color("#2b2723"), Mk.dot_b, 0.0006)
	Mk.box(pd, Vector3(0.12, 0.06, 0.002), Vector3(0.29, 0.56, 0.015), Mk.mat(Color("#f2c230"), 0.6))
	fl._text(pd, "감전 주의", Vector3(0.29, 0.56, 0.0165), 32, Color("#1c1d20"), Mk.dot_b, 0.0006)
	Mk.box(pd, Vector3(0.012, 0.06, 0.014), Vector3(0.55, 0.41, 0.021), Mk.mat(Color("#2b2d31"), 0.4, 0.4))
	# the circuit list inside the door (left-aligned text starts at the anchor and runs to the
	# label's +x, which is the door's -x once turned round)
	Mk.box(pd, Vector3(0.3, 0.36, 0.002), Vector3(0.29, 0.38, -0.001), Mk.mat(Color("#fbfaf6"), 0.95))
	var rows := "분전반 회로"
	for k in range(1, CIRCUITS.size()):
		rows += "\n%-2d %s" % [k, CIRCUITS[k]]
	var sch := fl._text(pd, rows, Vector3(0.428, 0.38, -0.0035), 32, Color("#2b2723"), Mk.dot, 0.0006, 180.0)
	sch.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Mk.merge(pd)
	Mk.merge(pn)
	# breaker levers that move, outside the merged panel
	var lv := Node3D.new()
	lv.transform = pn.transform
	add_child(lv)
	var lever := Mk.mat(Color("#2b2d31"), 0.45)
	for k in CIRCUITS.size():
		var x := MAIN_X if k == 0 else BR_X + (k - 1) * BR_W
		var sz := Vector3(0.03, 0.02, 0.016) if k == 0 else Vector3(BR_W * 0.45, 0.015, 0.012)
		var m := Mk.box(lv, sz, Vector3(x, ROW_Y + 0.008, 0.083 if k == 0 else 0.082), lever)
		_levers.append(m)
		if k > 0:
			fl._text(lv, str(k), Vector3(x, ROW_Y - 0.028, 0.0685), 14, Color("#2b2723"), Mk.dot_b, 0.0006)
	_hi = Mk.box(lv, Vector3(0.05, 0.004, 0.004), Vector3(MAIN_X, ROW_Y - 0.06, 0.072), Mk.glow(Color("#ff9a2a"), 2.4))
	_hi.visible = false
	fl._usable("eps_panel", Vector3(0.14, 0.82, 0.58), o + Vector3(4.99, 1.45, 1.25))
	# 문 (열린 채로 시작): 열린 문짝 바깥쪽 절반에서 닫고, 닫히면 손잡이 쪽에서 연다
	_pd_o = o
	fl._usable("eps_pdoor", Vector3(0.36, 0.7, 0.08), o + PD_OPEN_AT, -15.0)


func on_mode(m: String, what: String) -> void:
	ins = m == "inspect" and what == "eps_panel"
	_hi.visible = ins
	if ins:
		_select(sel)


func keys(pad: bool) -> Array:
	return [[["←", "→"], "차단기 고르기", ""], [["A"] if pad else ["E"], "올리기 · 내리기", "eps_flip"], [["B"] if pad else ["Q"], "돌아가기", "back"]]


func touch_buttons() -> Array:
	return [["eps_prev", "◀"], ["eps_next", "▶"], ["eps_flip", "올리기 · 내리기"], ["back", "돌아가기"]]


func input(e: InputEvent) -> bool:
	for p in [["m_left", "prev"], ["m_right", "next"], ["use", "flip"], ["m_fwd", "up"], ["m_back", "down"]]:
		if e.is_action_pressed(p[0]):
			press(p[1])
			return true
	return false


func press(k: String) -> void:
	match k:
		"prev":
			_select(sel - 1)
		"next":
			_select(sel + 1)
		"flip":
			_flip(sel, not bool(on[sel]))
		"up":
			_flip(sel, true)
		"down":
			_flip(sel, false)


func _select(i: int) -> void:
	sel = wrapi(i, 0, CIRCUITS.size())
	_hi.position.x = MAIN_X if sel == 0 else BR_X + (sel - 1) * BR_W
	_hi.scale.x = 1.0 if sel == 0 else 0.6
	Sfx.play("tick", -8.0, 1.4)
	note.emit(_name(sel) + (" · 올라가 있어요" if bool(on[sel]) else " · 내려가 있어요"))


func _name(k: int) -> String:
	return CIRCUITS[0] if k == 0 else "%d번 %s" % [k, CIRCUITS[k]]


func _flip(k: int, up: bool, quiet := false) -> void:
	if bool(on[k]) == up:
		note.emit(_name(k) + (" · 이미 올라가 있어요" if up else " · 이미 내려가 있어요"))
		return
	on[k] = up
	var lv: Node3D = _levers[k]
	var tw := create_tween()
	tw.tween_property(lv, "position:y", ROW_Y + (0.008 if up else -0.008), 0.08)
	Sfx.play("click", 0.0, 0.7 if k == 0 else 0.9)
	if k == 0:
		for c in range(1, CIRCUITS.size()):
			_apply(c)
		if not quiet:
			note.emit("주 차단기를 " + ("올렸어요. 전기가 다시 들어와요" if up else "내렸어요. 건물 전기가 모두 끊겼어요"))
	else:
		_apply(k)
		var s := _name(k) + (" 회로를 올렸어요" if up else " 회로를 내렸어요")
		if up and not bool(on[0]):
			s += " (주 차단기가 내려가 있어요)"
		if not quiet:
			note.emit(s)


func _apply(k: int) -> void:
	var p := powered(k)
	match k:
		1, 2:
			power.emit(k, p)
		3:
			if not p:
				fl.ac_cut(0)
		5:
			if not p:
				fl.ac_cut(1)
		4:
			fl.lamp_power("f2", p)
			fl.lamp_power("play", p)
		6, 7:
			fl.ctrl.set_power(powered(6), powered(7))
		8:
			fl.lamp_power("hall", p)
		9:
			fl.lamp_power("b1", p)
		10:
			if not p:
				fl.ac_cut(2)
			if fl.hvac != null:
				fl.hvac.power_changed()


## How many circuits are drawing power, for the meter.
func _load() -> int:
	var n := 0
	for k in range(1, CIRCUITS.size()):
		if powered(k):
			n += 1
	return n


# --- kWh meter --------------------------------------------------------------------------------

## The meter box on the riser wall: a shallow steel box with a framed glass window, the meter on
## its back plate inside with an LCD reading and a pulse lamp. Every face is apart from the next.
func _meter(o: Vector3) -> void:
	var grey := Mk.mat(Color("#b9bcc0"), 0.5, 0.3)
	var dark := Mk.mat(Color("#2a2c31"), 0.5)
	var c := o + Vector3(0, 1.75, 0.47)
	Mk.box(self, Vector3(0.07, 0.36, 0.3), c + Vector3(5.065, 0, 0), grey)
	for sy in [-0.174, 0.174]:
		Mk.box(self, Vector3(0.045, 0.012, 0.3), c + Vector3(5.0075, sy, 0), grey)
	for sz in [-0.144, 0.144]:
		Mk.box(self, Vector3(0.045, 0.336, 0.012), c + Vector3(5.0075, 0, sz), grey)
	var fr := Mk.mat(Color("#9ea2a7"), 0.45, 0.4)
	for sy in [-0.16, 0.16]:
		Mk.box(self, Vector3(0.008, 0.04, 0.3), c + Vector3(4.981, sy, 0), fr)
	for sz in [-0.13, 0.13]:
		Mk.box(self, Vector3(0.008, 0.28, 0.04), c + Vector3(4.981, 0, sz), fr)
	Mk.box(self, Vector3(0.003, 0.28, 0.22), c + Vector3(4.981, 0, 0), Mk.glass(Color(0.8, 0.85, 0.9, 0.2))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Mk.box(self, Vector3(0.004, 0.012, 0.03), c + Vector3(4.975, 0, -0.13), dark)
	fl._text(self, "전력량계", c + Vector3(4.976, 0.16, 0), 30, Color("#2b2723"), Mk.dot_b, 0.0006, -90.0)
	# the meter
	Mk.box(self, Vector3(0.03, 0.18, 0.14), c + Vector3(5.015, 0, 0), Mk.mat(Color("#e9e7e0"), 0.55))
	Mk.box(self, Vector3(0.003, 0.04, 0.1), c + Vector3(4.9985, 0.04, 0), Mk.glow(Color("#b9e6a8"), 0.5))
	_meter_l = fl._text(self, "", c + Vector3(4.9965, 0.04, 0.0), 30, Color("#16261a"), Mk.dot_b, 0.0006, -90.0, false)
	fl._text(self, "kWh", c + Vector3(4.9985, 0.004, 0.035), 18, Color("#2b2723"), Mk.dot_b, 0.0006, -90.0)
	fl._text(self, "단상 2선식 220V", c + Vector3(4.9985, -0.05, 0), 16, Color("#4a4c50"), Mk.dot, 0.0006, -90.0)
	_pulse = Mk.glow(Color("#ff4a3d"), 2.4).duplicate() as StandardMaterial3D
	Mk.sph(self, 0.004, c + Vector3(4.9995, 0.004, -0.035), _pulse, Vector3(0.5, 1, 1), 8)
	for sz in [-0.04, 0.0, 0.04]:
		Mk.cyl(self, 0.007, 0.012, c + Vector3(5.005, -0.075, sz), Mk.mat(Color("#3a3c41"), 0.5), Vector3(0, 0, 90), -1.0, 10)
	_show_kwh()


func _show_kwh() -> void:
	_meter_l.text = "%07.1f" % kwh


# --- fire: hydrant cabinet door, alarm push button, lamp and bell -----------------------------

func _hydrant(hy: Vector3) -> void:
	var red := Mk.mat(Color("#c8323d"), 0.4, 0.2)
	# the front: a framed glass door hinged on its right edge (seen from the room)
	_hyd = Node3D.new()
	_hyd.position = hy + Vector3(-0.35, 0, -0.0905)
	add_child(_hyd)
	Mk.box(_hyd, Vector3(0.7, 0.17, 0.015), Vector3(0.35, 0.485, 0.0075), red)
	Mk.box(_hyd, Vector3(0.7, 0.43, 0.015), Vector3(0.35, 1.285, 0.0075), red)
	for sx in [0.035, 0.665]:
		Mk.box(_hyd, Vector3(0.07, 0.5, 0.015), Vector3(sx, 0.82, 0.0075), red)
	Mk.box(_hyd, Vector3(0.56, 0.5, 0.004), Vector3(0.35, 0.82, 0.006), Mk.glass(Color(0.8, 0.85, 0.9, 0.22))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl._text(_hyd, "소화전", Vector3(0.35, 1.22, -0.0015), 120, Color("#fbfaf6"), Mk.dot_b, 0.0006, 180.0)
	fl._text(_hyd, "옥내 소화전 · 사용 시 문을 여세요", Vector3(0.35, 1.15, -0.0015), 30, Color("#fbfaf6"), Mk.dot, 0.0006, 180.0)
	Mk.box(_hyd, Vector3(0.66, 0.003, 0.002), Vector3(0.35, 1.1, -0.001), Mk.mat(Color("#fbfaf6"), 0.6))
	Mk.box(_hyd, Vector3(0.02, 0.12, 0.02), Vector3(0.64, 0.82, -0.012), Mk.chrome())
	fl._usable("eps_hydrant", Vector3(0.7, 1.08, 0.05), hy + Vector3(0, 0.95, -0.12))
	# the alarm set over the door, in the cabinet's frame (indicator lamp always lit), as on every floor
	_lamp = Mk.glow(Color("#ff3b30"), 2.2).duplicate() as StandardMaterial3D
	var top := Node3D.new()
	top.position = hy
	add_child(top)
	_btn = FireSys.alarm_top(fl, top, _lamp)
	fl._usable("eps_alarm", Vector3(0.14, 0.14, 0.06), hy + FireSys.BTN_AT)
	_bell = AudioStreamPlayer3D.new()
	_bell.position = hy + Vector3(0.2, 1.7, -0.1)
	_bell.bus = "Sfx"
	_bell.unit_size = 4.0
	_bell.max_distance = 40.0
	_bell.volume_db = -4.0
	_bell.stream = _bell_wav()
	add_child(_bell)


## 1.26.2: 분전반 문 열고 닫기 (닫혀 있으면 차단기를 볼 수 없다)
const PD_OPEN_AT := Vector3(4.55, 1.45, 0.86)
const PD_SHUT_AT := Vector3(4.9, 1.45, 1.44)


func pdoor() -> void:
	pd_open = not pd_open
	var tw := create_tween()
	tw.tween_property(_pd, "rotation_degrees:y", -105.0 if pd_open else 0.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	Sfx.play("door", -8.0, 1.5)
	var u: Node3D = fl.usables.get("eps_pdoor")
	if u != null:
		u.position = _pd_o + (PD_OPEN_AT if pd_open else PD_SHUT_AT)
		u.rotation_degrees.y = -15.0 if pd_open else 90.0


func hydrant() -> void:
	hyd_open = not hyd_open
	var tw := create_tween()
	tw.tween_property(_hyd, "rotation_degrees:y", 80.0 if hyd_open else 0.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	Sfx.play("door", -6.0, 1.3)
	if hyd_open:
		note.emit("소화전 문을 열었어요. 호스와 밸브가 있어요")


func alarm_press(remote := false, at := -1) -> void:
	alarm_btn = not alarm_btn
	if alarm_btn:
		alarm_at = at
	# the button that went in comes back out on reset
	if alarm_at >= 0:
		fl.fire.press_btn(alarm_at, alarm_btn)
	else:
		var tw := create_tween()
		tw.tween_property(_btn, "position:z", _btn.position.z + (0.006 if alarm_btn else -0.006), 0.08)
	Sfx.play("click", 0.0, 0.8)
	_ring()
	pulled.emit(alarm_btn, alarm_at, remote)


func _ring() -> void:
	var ring := alarm_btn or alarm_valve
	if ring and not _bell.playing:
		_bell.play()
	elif not ring:
		_bell.stop()
		_lamp.emission_energy_multiplier = 2.2
	var msg := ""
	if alarm_btn:
		msg = "화재 경보   ·   %s 발신기 작동   ·   현장을 확인하세요" % ("지하 EPS실" if alarm_at < 0 else fl.fire.where(alarm_at))
	elif alarm_valve:
		msg = "소방 설비   ·   지하 EPS실 알람 밸브 작동   ·   현장을 확인하세요"
	fl.ctrl.set_alarm(ring, msg)
	if fl.fire != null:
		fl.fire.set_ring(ring, alarm_btn)


# --- sprinkler riser: test drain valve, pressure gauge ----------------------------------------

func _valve(rp: Vector3) -> void:
	var red := Mk.mat(Color("#c8323d"), 0.4, 0.2)
	var vp := rp + Vector3(-0.3, 1.0, 0)
	Mk.cyl(self, 0.034, 0.07, vp, red, Vector3(0, 0, 90), -1.0, 16)
	Mk.cyl(self, 0.012, 0.03, vp + Vector3(0, 0.045, 0), Mk.chrome(), Vector3.ZERO, -1.0, 10)
	_handle = Node3D.new()
	_handle.position = vp + Vector3(0, 0.063, 0)
	add_child(_handle)
	Mk.box(_handle, Vector3(0.024, 0.012, 0.15), Vector3(0, 0, 0.06), Mk.mat(Color("#2f5fb8"), 0.5))
	Mk.box(self, Vector3(0.11, 0.05, 0.002), vp + Vector3(0, 0.12, 0.036), Mk.mat(Color("#fbfaf6"), 0.9))
	fl._text(self, "시험 밸브", vp + Vector3(0, 0.12, 0.0375), 26, Color("#2b2723"), Mk.dot_b, 0.0006)
	fl._usable("eps_valve", Vector3(0.18, 0.2, 0.2), vp + Vector3(0, 0.05, 0.03))
	# the lower gauge's needle (the gauge itself is in floors)
	_needle = Node3D.new()
	_needle.position = rp + Vector3(-0.113, 0.9, 0)
	_needle.rotation_degrees.x = -50.0
	add_child(_needle)
	Mk.box(_needle, Vector3(0.002, 0.003, 0.022), Vector3(0, 0, 0.009), Mk.mat(Color("#1d1f24"), 0.5))
	_water = AudioStreamPlayer3D.new()
	_water.position = rp + Vector3(-0.5, 0.2, 0)
	_water.bus = "Sfx"
	_water.unit_size = 2.0
	_water.max_distance = 12.0
	_water.volume_db = -6.0
	_water.stream = _water_wav()
	add_child(_water)


func valve(remote := false) -> void:
	valve_open = not valve_open
	var tw := create_tween()
	tw.tween_property(_handle, "rotation_degrees:y", 90.0 if valve_open else 0.0, 0.4)
	var tn := create_tween()
	tn.tween_property(_needle, "rotation_degrees:x", 35.0 if valve_open else -50.0, 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	Sfx.play("tick", 0.0, 0.6)
	if valve_open:
		_water.play()
		_trip = 1.6
		note.emit(("원격으로 " if remote else "") + "시험 밸브를 열었어요. 물이 빠지면서 압력이 내려가요")
	else:
		_water.stop()
		_trip = -1.0
		alarm_valve = false
		_ring()
		note.emit(("원격으로 " if remote else "") + "시험 밸브를 잠갔어요. 압력이 돌아와요")


func _process(dt: float) -> void:
	_t += dt
	if _trip > 0.0:
		_trip -= dt
		if _trip <= 0.0 and valve_open:
			alarm_valve = true
			_ring()
			note.emit("알람 밸브가 작동해서 경종이 울려요")
	if _bell.playing:
		_lamp.emission_energy_multiplier = 3.2 if fmod(_t, 0.5) < 0.25 else 0.2
	var load := _load()
	_pulse.emission_energy_multiplier = 2.4 if load > 0 and fmod(_t * (0.4 + load * 0.25), 1.0) < 0.12 else 0.0
	_sec -= dt
	if _sec <= 0.0:
		_sec = 1.0
		kwh += load * 0.004
		_show_kwh()


# --- sounds -----------------------------------------------------------------------------------

## A fire bell: a striker hitting a gong about 16 times a second. One second, looped; every
## partial is a whole number of cycles so the loop joins cleanly.
static func _bell_wav() -> AudioStreamWAV:
	var rate := 22050
	var per := rate / 16
	var a := PackedFloat32Array()
	a.resize(rate)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in rate:
		var t := float(i % per) / rate
		var tt := float(i) / rate
		var env := exp(-t * 26.0)
		var v := env * (0.5 * sin(TAU * 1180.0 * tt) + 0.24 * sin(TAU * 2950.0 * tt) + 0.12 * sin(TAU * 4410.0 * tt))
		v += exp(-t * 500.0) * 0.25 * rng.randf_range(-1.0, 1.0)
		a[i] = v
	return _wav(a, rate)


## Water running down a drain pipe: low-passed noise with a slow wobble.
static func _water_wav() -> AudioStreamWAV:
	var rate := 22050
	var n := rate * 2
	var a := PackedFloat32Array()
	a.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.18
		lp2 += (w - lp2) * 0.6
		var tt := float(i) / rate
		a[i] = (lp * 1.6 + (lp2 - lp) * 0.35) * (0.8 + 0.2 * sin(TAU * 1.5 * tt))
	# fade the ends into each other so the loop has no click
	var f := 600
	for i in f:
		var k := float(i) / f
		a[i] = a[i] * k + a[n - f + i] * (1.0 - k)
	a.resize(n - f)
	return _wav(a, rate)


static func _wav(a: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(a.size() * 2)
	for i in a.size():
		b.encode_s16(i * 2, int(clampf(a[i], -1.0, 1.0) * 26000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = b
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = a.size()
	return s
