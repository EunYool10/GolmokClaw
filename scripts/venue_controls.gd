extends Node3D
## Independent stage and hall controls. Coordinates are local to the auditorium.
var a
var fl: Floors
var devices: Array = []
var _nodes: Array = []
var _bank_lights: Array = []
const STAGE_NAMES := ["앞 무대 왼쪽 워시", "앞 무대 오른쪽 워시", "뒤 무대 왼쪽 워시", "뒤 무대 오른쪽 워시",
	"왼쪽 연주등", "오른쪽 연주등", "중앙 연주등", "보면대 등", "핀 조명 왼쪽", "핀 조명 오른쪽",
	"주 막 열기", "주 막 닫기", "무대 음악", "다음 연주곡", "공연 중 표시", "효과 조명"]
const HALL_NAMES := ["통로등", "벽등", "좌석 안내", "출입 안내", "층 안내", "무대 표시", "좌석 번호",
	"대기 표시", "영상 표시", "시간 표시", "천장등", "벽면 표시"]
const SECTIONS := ["가", "나", "다", "라", "마", "바", "사"]

func build() -> void:
	fl.fx["venue"] = self
	# Two independently controlled units of each stage type.
	for k in 32:
		var side := -1.0 if k % 2 == 0 else 1.0
		var at := Vector3(side * 8.25, 1.45 + int(k / 16.0) * 0.48, -10.6 + int((k % 16) / 2.0) * 0.88)
		_unit(k, at, Vector3(-side, 0, 0), str(STAGE_NAMES[int(k / 2.0)]) + (" A" if k % 2 == 0 else " B"), true)
	# Fourteen wall panels, each containing twelve independently usable fixtures.
	for bank in 14:
		var at: Vector3
		var normal: Vector3
		if bank < 6:
			var side := -1.0 if bank % 2 == 0 else 1.0
			var z := 1.0 + int(bank / 2.0) * 4.4
			at = Vector3(side * 9.88, (4.85 if z < 6.5 else 6.65) + 1.45, z)
			normal = Vector3(-side, 0, 0)
		elif bank < 12:
			var side := -1.0 if bank % 2 == 0 else 1.0
			var z := 3.0 + int((bank - 6) / 2.0) * 3.4
			at = Vector3(20.0 + side * 6.75, 2.8, z)
			normal = Vector3(-side, 0, 0)
		else:
			at = Vector3(-6.4 if bank == 12 else 6.4, 3.7, 16.48)
			normal = Vector3(0, 0, 1)
		# 1.26.9: 복도 벽의 2×6 돌출 조작판은 제거한다. 같은 168개
		# 조명 회로는 콘솔의 멀티페이지 조작 목록에서 계속 쓴다.
		var light := OmniLight3D.new()
		add_child(light)
		light.position = at + Vector3(0.0, 1.3, 0.0)
		light.omni_range = 3.5
		light.light_color = Color("#ffe1af")
		light.visible = false
		_bank_lights.append(light)
		for j in 12:
			var n := 32 + bank * 12 + j
			var title := "%s구역 %s %s" % [SECTIONS[bank % 7], "대강당" if bank < 6 else ("소강당" if bank < 12 else "로비"), HALL_NAMES[j]]
			devices.append({"name": title, "on": false, "mat": null, "spot": null, "stage": false})

func _unit(i: int, at: Vector3, normal: Vector3, title: String, stage: bool) -> void:
	var w := 0.32 if stage else 0.22
	var col := Color.from_hsv(fmod(0.11 + (i % 12) * 0.055, 1.0), 0.55, 1.0)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("#303740")
	lamp.emission_enabled = true
	lamp.emission = col
	lamp.emission_energy_multiplier = 0.0
	if not stage:
		var root := Node3D.new()
		root.position = at
		root.basis = Basis.looking_at(-normal, Vector3.UP)
		add_child(root)
		var mat := Mk.mat(Color("#48505a"), 0.42, 0.45)
		Mk.soft(root, Vector3(w, 0.17, 0.055), Vector3.ZERO, mat, 0.012)
		Mk.box(root, Vector3(w * 0.76, 0.07, 0.008), Vector3(0, 0.025, 0.031), lamp)
		Mk.cyl(root, 0.023, 0.018, Vector3(0, -0.055, 0.037), Mk.chrome(), Vector3(90, 0, 0), -1.0, 12)
	var spot: SpotLight3D
	if stage and i < 16:
		spot = SpotLight3D.new()
		add_child(spot)
		spot.position = at + normal * 0.12
		spot.light_color = col
		spot.spot_range = 12.0
		spot.spot_angle = 32.0
		spot.light_energy = 0.0
		spot.look_at(to_global(Vector3(0, 2.0, -6.5)), Vector3.UP)
		spot.visible = false
	devices.append({"name": title, "on": false, "mat": lamp, "spot": spot, "stage": stage})
	if not stage:
		var rot := rad_to_deg(Basis.looking_at(-normal, Vector3.UP).get_euler().y)
		fl._usable("fx:venue:%d" % i, Vector3(w, 0.19, 0.12), to_global(at + normal * 0.05), rot)

func fx_prompt(id: String) -> String:
	var i := int(id.get_slice(":", 2))
	if i < 0 or i >= devices.size():
		return ""
	return "%s %s" % [devices[i].name, "끄기" if devices[i].on else "켜기"]

func fx_use(id: String) -> String:
	var i := int(id.get_slice(":", 2))
	if i < 0 or i >= devices.size():
		return ""
	var d: Dictionary = devices[i]
	d.on = not bool(d.on)
	# 1.27.2: 막 열기 · 막 닫기 · 다음 연주곡은 켜고 끄는 것이 아니라 누를 때마다 한 번씩 한다
	var once := bool(d.stage) and int(i / 2.0) in [10, 11, 13]
	if once:
		d.on = true
	var m: StandardMaterial3D = d.mat
	if m != null:
		m.albedo_color = Color("#b0c9d2") if d.on else Color("#303740")
		m.emission_energy_multiplier = 1.8 if d.on else 0.0
	if d.spot != null:
		(d.spot as SpotLight3D).visible = d.on and not a.bo
		(d.spot as SpotLight3D).light_energy = 1.8 if d.on else 0.0
	if i >= 32:
		var bank := int((i - 32) / 12.0)
		var enabled := false
		for j in [0, 1, 10]:
			enabled = enabled or bool(devices[32 + bank * 12 + j].on)
		if bank < _bank_lights.size():
			(_bank_lights[bank] as OmniLight3D).visible = enabled
	# Stage equipment also controls the corresponding stage system.
	if bool(d.stage):
		match int(i / 2.0):
			8, 9:
				if d.on:
					a.set_pin(0 if int(i / 2.0) == 8 else 2)
				a.set_level("pin", 1.0 if d.on else 0.0)
			10:
				if d.on:
					a.curtain_go(0.0)
			11:
				if d.on:
					a.curtain_go(1.0)
			12:
				a.play_bgm(d.on)
			13:
				if d.on:
					a.next_piece()
			14:
				a.set_air(d.on)
			15:
				a.crew.set_fx(1 if d.on else 0)
	Sfx.play("click", -9.0)
	_sync()
	if once:
		return str(d.name)
	return "%s %s" % [d.name, "켜짐" if d.on else "꺼짐"]

## 1.27.2: 콘솔이나 공연이 바꾼 막 · 음악 · 표시등 · 효과 조명 · 핀 조명을 그대로 보여 준다
func _sync() -> void:
	for i in range(16, 32):
		var on := false
		match int(i / 2.0):
			8, 9:
				on = float(a.lv_to.pin) > 0.05 and int(a.pin_at) == (0 if int(i / 2.0) == 8 else 2)
			10:
				on = float(a.curtain_to) < 0.5
			11:
				on = float(a.curtain_to) > 0.5
			12:
				on = bool(a.bgm_on)
			14:
				on = bool(a.on_air)
			15:
				on = int(a.crew.get("fx_mode")) > 0
		devices[i].on = on


func _process(_dt: float) -> void:
	if a == null or a.crew == null:
		return
	_sync()
	for i in mini(16, devices.size()):
		var d: Dictionary = devices[i]
		if d.spot != null:
			(d.spot as SpotLight3D).visible = bool(d.on) and not a.bo and float(a.lv.gm) > 0.0
			(d.spot as SpotLight3D).light_energy = 1.8 * float(a.lv.gm)
