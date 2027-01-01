extends Node3D
## 1.29.0: 부조종실의 벽과 천장. 모니터 벽 (3 × 3, 칸 · 이름 띠가 고르게), 벽 조작반 (큰 누름단추와 돌림 스위치),
## 아래 장비 장, 천장 (텍스 · 케이블 사다리 · 등), 문을 여닫는 분전반, 인터컴 헤드셋, 흡음판.
## 좌표는 문화회관(Auditorium.O) 기준. booth_gear.gd가 만든다 (bk · a · fl · gear).

const Aud := preload("res://scripts/auditorium.gd")
const O: Vector3 = Aud.O
const Y: float = Aud.M
const BF: float = Aud.BF
const TOP: float = Y + 2.6
const INK := Color("#e9eef2")
## 벽 조작반: 묶음 이름과 그 안의 네 가지 (Auditorium.BOOTH_EQ 번호)
const BANKS := [["화면 전환", [0, 2, 1, 3]], ["송출 · 호출", [4, 5, 12, 15]], ["소리", [6, 7, 8, 9]], ["조명 · 막", [10, 11, 14, 13]]]
const NAMES := ["오토 전환", "카메라 오토", "PGM 전환", "PVW 전환", "로비 TV", "검게 하기", "배경 음악", "다음 곡", "안내 마이크", "메인 출력", "객석 등", "앞 조명", "공연 중 등", "무대 막", "효과 조명", "전체 호출"]
## 돌림 스위치로 만드는 것 (나머지는 누름단추)
const TURN := [1, 8, 9, 13]
const CIRCUITS := ["주 차단기", "조명 콘솔", "음향 콘솔", "영상 스위처", "모니터 벽", "앞 모니터", "랙 1 · 영상", "랙 2 · 음향", "책상 콘센트", "벽 콘센트", "천장 등", "에어컨", "예비"]

var a
var fl
var bk
var dyn: Node3D
var _lamps: Array = []   # [번호, 재질, 켜진 색]
var _caps := {}          # 번호 → 움직이는 부분
var _clock_m: StandardMaterial3D
var _slow := 0.0
var pb_open := false
var _pb_door: Node3D
var _pb_k := 0.0


func build() -> void:
	dyn = Node3D.new()
	add_child(dyn)
	var r := Node3D.new()
	add_child(r)
	_monitors(r)
	_panel(r)
	_credenza(r)
	_ceiling(r)
	_absorbers(r)
	_board(r)
	_headset(r, Vector3(-1.5, Y + 1.58, 16.194))
	_headset(r, Vector3(-1.2, Y + 1.58, 16.194))
	Mk.merge(r)



# --- 모니터 벽 (동쪽) -------------------------------------------------------------------------------------

func _monitors(r: Node3D) -> void:
	_clock_m = a._page(Vector2i(640, 360), _pg_clock)
	var tiles: Array = a.tiles.duplicate()
	tiles[7] = [_clock_m, "운영 시계"]
	var k: Node3D = bk._on(r, Vector3(9.74, Y + 1.58, 14.77), Vector3(-1, 0, 0))
	var d: Node3D = bk._on(dyn, Vector3(9.74, Y + 1.58, 14.77), Vector3(-1, 0, 0))
	var back := Mk.mat(Color("#191b1f"), 0.82)
	var prof := Mk.mat(Color("#3b3f45"), 0.5, 0.6)
	var bez := Mk.mat(Color("#0b0c0e"), 0.72)
	Mk.box(k, Vector3(2.56, 1.84, 0.036), Vector3(0, 0, 0.018), back)
	# 틀: 바깥 테와 칸 사이 세로 · 가로 받침
	for sx: float in [-1.27, -0.42, 0.42, 1.27]:
		Mk.box(k, Vector3(0.022, 1.86, 0.03), Vector3(sx, 0, 0.05), prof)
	for sy: float in [-0.92, -0.3, 0.3, 0.92]:
		Mk.box(k, Vector3(2.56, 0.018, 0.022), Vector3(0, sy, 0.046), prof)
	for i in 9:
		var c := mon(i)
		Mk.soft(k, Vector3(0.806, 0.462, 0.034), Vector3(c.x, c.y, 0.06), bez, 0.006)
		a._screen(k, Vector2(0.784, 0.441), Vector3(c.x, c.y, 0.0785), tiles[i][0])
		# 이름 띠 (검은 바탕에 빛나는 글씨), PVW · PGM은 색
		var col := Color("#3ddc6a") if i == 3 else (Color("#ff5a4a") if i == 4 else Color("#f2c46a"))
		Mk.box(k, Vector3(0.806, 0.062, 0.03), Vector3(c.x, c.y - 0.266, 0.058), bez)
		bk._txt(d, str(tiles[i][1]), Vector3(c.x, c.y - 0.266, 0.0745), 0.72, 0.042, col, Mk.font_b, false)
		if i == 3 or i == 4:
			for sx: float in [-0.375, 0.375]:
				Mk.box(k, Vector3(0.022, 0.03, 0.004), Vector3(c.x + sx, c.y - 0.266, 0.075), Mk.glow(col, 1.6))
	# 벽 아래: 화면 분배기 장 (통풍 문 셋)과 위로 올라가는 배선 덮개
	Mk.soft(k, Vector3(2.5, 0.5, 0.3), Vector3(0, -1.27, 0.15), Mk.mat(Color("#34383e"), 0.55, 0.3), 0.01)
	Mk.box(k, Vector3(2.46, 0.06, 0.26), Vector3(0, -1.55, 0.13), back)
	for i in 3:
		var x := -0.82 + i * 0.82
		Mk.box(k, Vector3(0.79, 0.46, 0.012), Vector3(x, -1.27, 0.303), Mk.mat(Color("#41464d"), 0.5, 0.35))
		for j in 9:
			Mk.box(k, Vector3(0.56, 0.012, 0.004), Vector3(x, -1.41 + j * 0.034, 0.3095), Mk.mat(Color("#0e0f11"), 0.8))
		Mk.cyl(k, 0.012, 0.01, Vector3(x + 0.34, -1.27, 0.312), bk.chrome, Vector3(90, 0, 0), -1.0, 14)
	for sx: float in [-0.42, 0.42]:
		Mk.box(k, Vector3(0.09, 0.14, 0.05), Vector3(sx, -0.96, 0.03), prof)
	a._blk(Vector3(0.32, 0.58, 2.5), Vector3(9.58, Y + 0.29, 14.77))


## 모니터 i의 가운데 (벽 노드 안: 오른쪽이 +x)
static func mon(i: int) -> Vector2:
	return Vector2((i % 3 - 1) * 0.845, 0.645 - int(i / 3.0) * 0.61)


## 문화회관 좌표로 (전원 덮개가 쓴다)
static func mon_at(i: int) -> Vector3:
	var c := mon(i)
	return Vector3(9.74 - 0.0815, Y + 1.58 + c.y, 14.77 + c.x)


func _pg_clock(cv: Control) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#0a0d11"))
	var t := Time.get_time_dict_from_system()
	var dt := Time.get_date_dict_from_system()
	a._t(cv, Vector2(320, 62), "%d월 %d일 %s요일" % [int(dt.month), int(dt.day), ["일", "월", "화", "수", "목", "금", "토"][int(dt.weekday)]], 30, Color("#aab3bd"), 1)
	a._t(cv, Vector2(320, 200), "%02d:%02d:%02d" % [int(t.hour), int(t.minute), int(t.second)], 112, Color("#f4f6f8"), 1)
	var on: bool = a.on_air
	cv.draw_rect(Rect2(40, 254, 270, 74), Color("#8d1f1a") if on else Color("#20252b"))
	a._t(cv, Vector2(175, 303), "공연 중" if on else "공연 전", 34, Color.WHITE if on else Color("#8a929a"), 1)
	cv.draw_rect(Rect2(330, 254, 270, 74), Color("#1d5b36") if a.bgm_on else Color("#20252b"))
	a._t(cv, Vector2(465, 303), "음악 나감" if a.bgm_on else "음악 멈춤", 34, Color.WHITE if a.bgm_on else Color("#8a929a"), 1)


# --- 벽 조작반 (서쪽) -------------------------------------------------------------------------------------

func _panel(r: Node3D) -> void:
	var at := Vector3(-9.74, Y + 1.66, 10.95)
	var k: Node3D = bk._on(r, at, Vector3(1, 0, 0))
	var d: Node3D = bk._on(dyn, at, Vector3(1, 0, 0))
	var shell := Mk.mat(Color("#c3c6c4"), 0.7, 0.1)
	var face := Mk.mat(Color("#8f9599"), 0.42, 0.65)
	var plate := Mk.mat(Color("#14161a"), 0.7)
	var seam := Mk.mat(Color("#55595d"), 0.7)
	var ss: Material = bk.ss
	var w := 4.02
	# 철 함: 옆으로 이어 붙인 네 칸, 위 물끊기, 벽 고정 귀
	Mk.soft(k, Vector3(w, 1.02, 0.13), Vector3(0, 0, 0.065), shell, 0.012)
	Mk.box(k, Vector3(w + 0.04, 0.02, 0.15), Vector3(0, 0.52, 0.075), shell)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-0.42, 0.42]:
			Mk.box(k, Vector3(0.05, 0.05, 0.006), Vector3(sx * (w / 2.0 + 0.022), sy, 0.003), shell)
			Mk.cyl(k, 0.009, 0.006, Vector3(sx * (w / 2.0 + 0.026), sy, 0.008), ss, Vector3(90, 0, 0), 0.007, 6)
	# 천장으로 올라가는 전선관 셋
	for cx: float in [-1.4, -1.28, 1.34]:
		Mk.cyl(k, 0.016, TOP - at.y - 0.53, Vector3(cx, (TOP - at.y + 0.53) / 2.0, 0.045), ss, Vector3.ZERO, -1.0, 14)
		Mk.cyl(k, 0.024, 0.025, Vector3(cx, 0.545, 0.045), ss, Vector3.ZERO, -1.0, 6)
		Mk.box(k, Vector3(0.07, 0.018, 0.064), Vector3(cx, 0.74, 0.032), ss)
	for b in 4:
		var bx := -1.5 + b * 1.0
		Mk.box(k, Vector3(0.955, 0.94, 0.006), Vector3(bx, 0, 0.133), face)
		if b > 0:
			Mk.box(k, Vector3(0.006, 1.0, 0.002), Vector3(bx - 0.5, 0, 0.131), seam)
		for sx: float in [-0.455, 0.455]:
			for sy: float in [-0.445, 0.445]:
				Mk.cyl(k, 0.011, 0.005, Vector3(bx + sx, sy, 0.1385), ss, Vector3(90, 0, 0), 0.008, 12)
				Mk.box(k, Vector3(0.014, 0.002, 0.001), Vector3(bx + sx, sy, 0.1412), plate, Vector3(0, 0, 35))
		# 묶음 이름판 (검은 판에 새긴 흰 글씨)
		Mk.box(k, Vector3(0.62, 0.085, 0.004), Vector3(bx, 0.395, 0.138), plate)
		bk._txt(d, str(BANKS[b][0]), Vector3(bx, 0.395, 0.1405), 0.54, 0.055, INK, Mk.font_b, false)
		# 눌러 만든 안쪽 테
		for sy: float in [0.315, -0.075, -0.45]:
			Mk.box(k, Vector3(0.87, 0.003, 0.001), Vector3(bx, sy, 0.1365), seam)
		Mk.box(k, Vector3(0.003, 0.765, 0.001), Vector3(bx, -0.0675, 0.1365), seam)
		for j in 4:
			var i := int(BANKS[b][1][j])
			_control(k, d, i, Vector3(bx - 0.218 + (j % 2) * 0.436, 0.12 - int(j / 2.0) * 0.38, 0.136), plate)


## 조작 하나: 위에 이름판, 아래에 누름단추 (크롬 테, 켜지면 빛나는 뚜껑) 또는 돌림 스위치, 옆에 표시등
func _control(k: Node3D, d: Node3D, i: int, at: Vector3, plate: Material) -> void:
	var chrome: Material = bk.chrome
	var dark := Mk.mat(Color("#15171a"), 0.45)
	Mk.box(k, Vector3(0.35, 0.062, 0.004), at + Vector3(0, 0.145, 0.002), plate)
	bk._txt(d, NAMES[i], at + Vector3(0, 0.145, 0.0045), 0.31, 0.042, INK, Mk.font_b, false)
	var c := at + Vector3(-0.045, -0.035, 0)
	var on := Color("#ff4a3d") if i in [5, 12] else (Color("#f2b33a") if i in [10, 11, 14] else Color("#46e07c"))
	Mk.cyl(k, 0.083, 0.005, c + Vector3(0, 0, 0.0025), dark, Vector3(90, 0, 0), -1.0, 32)
	Mk.cyl(k, 0.072, 0.02, c + Vector3(0, 0, 0.012), chrome, Vector3(90, 0, 0), 0.064, 32)
	var cap := Node3D.new()
	cap.position = c + Vector3(0, 0, 0.022)
	d.add_child(cap)
	_caps[i] = cap
	if i in TURN:
		Mk.cyl(cap, 0.055, 0.022, Vector3(0, 0, 0.008), dark, Vector3(90, 0, 0), 0.05, 28)
		Mk.soft(cap, Vector3(0.032, 0.118, 0.034), Vector3(0, 0, 0.032), dark, 0.01)
		Mk.box(cap, Vector3(0.006, 0.045, 0.002), Vector3(0, 0.032, 0.05), Mk.mat(Color("#f4f4f0"), 0.6))
		for sx: float in [-1.0, 1.0]:
			bk._txt(d, "끔" if sx < 0 else "켬", c + Vector3(sx * 0.092, 0.07, 0.001), 0.05, 0.026, Color("#1a1c1f"), Mk.font_b, false)
	else:
		var m := StandardMaterial3D.new()
		m.roughness = 0.35
		Mk.cyl(cap, 0.054, 0.026, Vector3(0, 0, 0.01), m, Vector3(90, 0, 0), 0.05, 32)
		Mk.cyl(cap, 0.04, 0.002, Vector3(0, 0, 0.0235), m, Vector3(90, 0, 0), -1.0, 28)
		_lamps.append([i, m, on])
	# 표시등 (크롬 테의 보석 유리)
	var p := at + Vector3(0.125, -0.035, 0)
	Mk.cyl(k, 0.021, 0.01, p + Vector3(0, 0, 0.005), chrome, Vector3(90, 0, 0), 0.018, 20)
	var pm := StandardMaterial3D.new()
	pm.roughness = 0.2
	Mk.sph(d, 0.0145, p + Vector3(0, 0, 0.01), pm, Vector3(1, 1, 0.7), 14)
	_lamps.append([i, pm, on])
	var wt: Transform3D = Mk.world_of(k)
	fl._usable("fx:booth:%d" % i, Vector3(0.41, 0.35, 0.17), wt * (at + Vector3(0, 0.03, 0.04)), rad_to_deg(wt.basis.get_euler().y))


func _lit(i: int) -> bool:
	match i:
		0:
			return a.mix > 0.0
		1:
			return bool(a.crew.auto_dir)
		4:
			return a.aux != 2
		5:
			return a.ftb_on
		6:
			return a.bgm_on
		8:
			return a.ch_on.ann
		9:
			return a.ch_on.main
		10:
			return float(a.lv.house) > 0.5
		11:
			return float(a.lv.front) > 0.5
		12:
			return a.on_air
		13:
			return a.curtain_to < 0.5
		14:
			return int(a.crew.fx_mode) > 0
	return false


## 누르면 뚜껑이 들어갔다 나온다 (Auditorium.fx_use)
func pressed(i: int) -> void:
	var c: Node3D = _caps.get(i)
	if c == null or i in TURN:
		return
	var z0: float = c.get_meta("z", c.position.z)
	c.set_meta("z", z0)
	c.position.z = z0
	var t := create_tween()
	t.tween_property(c, "position:z", z0 - 0.011, 0.05)
	t.tween_property(c, "position:z", z0, 0.14)


# --- 아래 장비 장 (서쪽 벽, 조작반 밑) ------------------------------------------------------------------------

func _credenza(r: Node3D) -> void:
	var k: Node3D = bk._on(r, Vector3(-9.74, Y, 10.95), Vector3(1, 0, 0))
	var body := Mk.mat(Color("#6c747b"), 0.72, 0.1)
	var door := Mk.mat(Color("#8b949b"), 0.68, 0.1)
	var dark := Mk.mat(Color("#17191c"), 0.8)
	var ss: Material = bk.ss
	var w := 4.0
	var dd := 0.42
	var h := 0.84
	Mk.box(k, Vector3(w - 0.06, 0.08, dd - 0.06), Vector3(0, 0.04, dd / 2.0 - 0.02), dark)
	Mk.soft(k, Vector3(w + 0.04, 0.032, dd + 0.03), Vector3(0, h - 0.016, dd / 2.0 + 0.005), bk.oak, 0.008)
	Mk.box(k, Vector3(w, h - 0.112, 0.014), Vector3(0, 0.08 + (h - 0.112) / 2.0, 0.007), body)
	for i in 5:
		Mk.box(k, Vector3(0.018, h - 0.112, dd), Vector3(-w / 2.0 + 0.009 + i * (w - 0.018) / 4.0, 0.08 + (h - 0.112) / 2.0, dd / 2.0), body)
	Mk.box(k, Vector3(w, 0.018, dd), Vector3(0, 0.089, dd / 2.0), body)
	var names := ["색지 · 필터", "케이블", "마이크", "렌즈"]
	for b in 4:
		var bx := -w / 2.0 + 0.5 + b * 1.0
		var open := b == 2 or b == 3
		if open:
			# 유리문 칸: 안의 선반과 물건이 보인다
			Mk.box(k, Vector3(0.96, 0.014, dd - 0.06), Vector3(bx, 0.44, dd / 2.0 - 0.02), body)
			if b == 2:
				for q in 5:
					Mk.soft(k, Vector3(0.13, 0.07, 0.2), Vector3(bx - 0.36 + q * 0.18, 0.485, 0.2), Mk.mat([Color("#1f2226"), Color("#33383e")][q % 2], 0.6), 0.012)
					Mk.cyl(k, 0.012, 0.15, Vector3(bx - 0.36 + q * 0.18, 0.535, 0.2), dark, Vector3(90, 0, 0), 0.009, 12)
					Mk.sph(k, 0.021, Vector3(bx - 0.36 + q * 0.18, 0.535, 0.285), Mk.mat(Color("#8d9297"), 0.45, 0.7), Vector3.ONE, 12)
				for q in 3:
					Mk.soft(k, Vector3(0.27, 0.16, 0.26), Vector3(bx - 0.3 + q * 0.3, 0.18, 0.2), Mk.mat(Color("#2a2d31"), 0.6), 0.015)
					Mk.box(k, Vector3(0.1, 0.03, 0.004), Vector3(bx - 0.3 + q * 0.3, 0.2, 0.332), Mk.mat(Color("#f0eee8"), 0.7))
			else:
				for q in 5:
					var rr: float = [0.045, 0.055, 0.04, 0.05, 0.045][q]
					var hh: float = [0.16, 0.2, 0.13, 0.18, 0.15][q]
					var lp := Vector3(bx - 0.36 + q * 0.18, 0.447, 0.21)
					Mk.cyl(k, rr, hh, lp + Vector3(0, hh / 2.0, 0), Mk.mat(Color("#1a1b1e"), 0.45), Vector3.ZERO, rr * 0.86, 22)
					Mk.cyl(k, rr * 1.03, 0.012, lp + Vector3(0, hh * 0.72, 0), Mk.mat(Color("#b8323a"), 0.5), Vector3.ZERO, -1.0, 22)
					Mk.cyl(k, rr * 1.04, 0.03, lp + Vector3(0, hh * 0.35, 0), Mk.mat(Color("#33363b"), 0.8), Vector3.ZERO, -1.0, 22)
				for q in 4:
					Mk.soft(k, Vector3(0.2, 0.2, 0.24), Vector3(bx - 0.36 + q * 0.235, 0.2, 0.2), Mk.mat([Color("#4a3a2a"), Color("#2c3138")][q % 2], 0.75), 0.02)
		for sx: float in [-1.0, 1.0]:
			var x := bx + sx * 0.2465
			if open:
				for e: Array in [[Vector3(0.48, 0.035, 0.018), Vector3(0, 0.3175, 0)], [Vector3(0.48, 0.035, 0.018), Vector3(0, -0.3175, 0)], [Vector3(0.035, 0.67, 0.018), Vector3(-0.2225, 0, 0)], [Vector3(0.035, 0.67, 0.018), Vector3(0.2225, 0, 0)]]:
					Mk.box(k, e[0], Vector3(x, 0.445, dd + 0.009) + (e[1] as Vector3), door)
				Mk.box(k, Vector3(0.42, 0.61, 0.004), Vector3(x, 0.445, dd + 0.008), Mk.glass(Color(0.8, 0.88, 0.92, 0.12)))
			else:
				Mk.soft(k, Vector3(0.484, 0.69, 0.02), Vector3(x, 0.445, dd + 0.01), door, 0.005)
				for v in 5:
					Mk.box(k, Vector3(0.2, 0.006, 0.002), Vector3(x, 0.16 + v * 0.02, dd + 0.0205), dark)
			# 긴 손잡이 (기둥 둘), 열쇠 구멍, 경첩 둘
			var hx := bx + sx * 0.035
			Mk.cyl(k, 0.006, 0.19, Vector3(hx, 0.6, dd + 0.045), ss, Vector3.ZERO, -1.0, 12)
			for sy: float in [0.53, 0.67]:
				Mk.cyl(k, 0.004, 0.026, Vector3(hx, sy, dd + 0.032), ss, Vector3(90, 0, 0), -1.0, 8)
			for sy: float in [0.2, 0.69]:
				Mk.cyl(k, 0.006, 0.05, Vector3(bx + sx * 0.49, sy, dd + 0.02), ss, Vector3.ZERO, -1.0, 10)
		Mk.cyl(k, 0.01, 0.004, Vector3(bx + 0.07, 0.47, dd + 0.021), bk.chrome, Vector3(90, 0, 0), -1.0, 14)
		# 이름표 꽂이
		Mk.box(k, Vector3(0.19, 0.055, 0.004), Vector3(bx - 0.25, 0.768, dd + 0.0215), ss)
		Mk.box(k, Vector3(0.175, 0.042, 0.002), Vector3(bx - 0.25, 0.768, dd + 0.024), Mk.mat(Color("#fbfaf6"), 0.8))
		bk._txt(k, str(names[b]), Vector3(bx - 0.25, 0.768, dd + 0.0255), 0.16, 0.03, Color("#24282d"))
	a._blk(Vector3(dd, h, w), Vector3(-9.74 + dd / 2.0, Y + h / 2.0, 10.95))
	# 위: 감아 둔 케이블, 색지 견본, 열린 마이크 상자
	for q in 3:
		var cc := Vector3(-1.68 + q * 0.34, h + 0.018, 0.22)
		for e in 4:
			Mk.part(k, _torus(0.1 + (e % 2) * 0.014, 0.0085), cc + Vector3(0, e * 0.016, 0), Mk.mat([Color("#17181a"), Color("#2b55a0"), Color("#a8322c")][q], 0.7))
		Mk.box(k, Vector3(0.018, 0.07, 0.034), cc + Vector3(0.107, 0.024, 0), Mk.mat(Color("#e8d23c"), 0.7))
	for q in 9:
		Mk.box(k, Vector3(0.07, 0.003, 0.2), Vector3(-0.5 + sin(deg_to_rad(-40.0 + q * 10.0)) * 0.1, h + 0.002 + q * 0.003, 0.24 - cos(deg_to_rad(-40.0 + q * 10.0)) * 0.08), Mk.mat(Color.from_hsv(q / 9.0, 0.65, 0.85), 0.4), Vector3(0, 40.0 - q * 10.0, 0))
	var mc := Vector3(0.45, h, 0.22)
	var case := Mk.mat(Color("#24272b"), 0.55, 0.2)
	Mk.soft(k, Vector3(0.46, 0.08, 0.3), mc + Vector3(0, 0.04, 0), case, 0.012)
	Mk.box(k, Vector3(0.42, 0.006, 0.26), mc + Vector3(0, 0.081, 0), Mk.fabric(Color("#1a1b1d")))
	Mk.soft(k, Vector3(0.46, 0.3, 0.045), mc + Vector3(0, 0.235, -0.165), case, 0.012, Vector3(-8, 0, 0))
	for q in 4:
		var mp := mc + Vector3(-0.15 + q * 0.1, 0.098, 0.01)
		Mk.cyl(k, 0.012, 0.15, mp + Vector3(0, 0, 0.04), dark, Vector3(90, 0, 0), 0.016, 14)
		Mk.sph(k, 0.022, mp + Vector3(0, 0, -0.05), Mk.mat(Color("#9a9fa4"), 0.45, 0.7), Vector3.ONE, 14)
		Mk.cyl(k, 0.0165, 0.01, mp + Vector3(0, 0, 0.08), Mk.mat([Color("#d33a34"), Color("#3a74d3"), Color("#3aa85a"), Color("#e6c33a")][q], 0.5), Vector3(90, 0, 0), -1.0, 14)
	for q in 5:
		Mk.box(k, Vector3(0.19 + (q % 2) * 0.01, 0.022, 0.27), Vector3(1.05, h + 0.011 + q * 0.022, 0.21), Mk.mat([Color("#41566b"), Color("#8a3f36"), Color("#e6e2d6"), Color("#3d5f49"), Color("#c8a24a")][q], 0.75), Vector3(0, [2.0, -4.0, 3.0, -1.0, 5.0][q], 0))


static var _tori := {}
static func _torus(rr: float, th: float) -> TorusMesh:
	var key := "%.3f_%.3f" % [rr, th]
	if not _tori.has(key):
		var t := TorusMesh.new()
		t.inner_radius = rr - th
		t.outer_radius = rr + th
		t.rings = 28
		t.ring_segments = 8
		_tori[key] = t
	return _tori[key]


# --- 천장 ---------------------------------------------------------------------------------------------

static var _tile_m: StandardMaterial3D
## 줄 없는 흡음 텍스 (줄은 진짜 T자 틀로 만든다)
static func _tile() -> StandardMaterial3D:
	if _tile_m != null:
		return _tile_m
	var px := 256
	var base := Color("#e9e7e1")
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	img.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	for k in 3600:
		img.set_pixel(rng.randi() % px, rng.randi() % px, Color("#bdb9b0").lerp(base, rng.randf() * 0.6))
	for k in 110:
		var x := rng.randf() * px
		var y := rng.randf() * px
		var ang := rng.randf() * TAU
		for s in rng.randi_range(3, 9):
			x += cos(ang)
			y += sin(ang)
			ang += rng.randf_range(-0.6, 0.6)
			img.set_pixel(posmod(int(x), px), posmod(int(y), px), Color("#c4c0b7"))
	img.generate_mipmaps()
	_tile_m = StandardMaterial3D.new()
	_tile_m.albedo_texture = ImageTexture.create_from_image(img)
	_tile_m.roughness = 0.95
	_tile_m.uv1_triplanar = true
	_tile_m.uv1_scale = Vector3.ONE / 0.6
	_tile_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _tile_m


## 칸 가운데: x = 0.6 n, z = 6.85 + 0.6 n. 등 · 급기구 · 감지기는 모두 칸 안에 둔다
func _ceiling(r: Node3D) -> void:
	var t := TOP
	a._span(r, -9.92, 9.92, t, t + 0.12, BF - 0.12, 16.2, _tile())
	var bar := Mk.mat(Color("#f1f1ee"), 0.55)
	for gi in range(-17, 17):
		var gx := (float(gi) + 0.5) * 0.6
		if absf(gx) < 9.74:
			a._span(r, gx - 0.011, gx + 0.011, t - 0.007, t, BF, 16.194, bar)
	for gi in 17:
		var gz := 6.55 + gi * 0.6
		a._span(r, -9.74, 9.74, t - 0.007, t, gz - 0.011, gz + 0.011, bar)
	# 벽을 따라 두른 ㄱ자 마감
	a._span(r, -9.74, 9.74, t - 0.022, t, 16.176, 16.194, bar)
	for sx: float in [-9.731, 9.731]:
		a._span(r, sx - 0.009, sx + 0.009, t - 0.022, t, BF, 16.194, bar)
	# LED 평판 (모두 칸에 맞춤)
	var led: StandardMaterial3D = a.booth_led
	for x: float in [-8.4, -6.0, -3.6, -1.2, 1.2, 3.6, 6.0, 8.4]:
		bk._panel(r, x, 15.25, t, led)
	for x: float in [-8.4, -4.8, -1.2, 1.2, 4.8, 8.4]:
		bk._panel(r, x, 12.85, t, led)
	for x: float in [-6.0, -1.8, 1.8, 6.0]:
		for z: float in [8.65, 11.05]:
			bk._panel(r, x, z, t, led)
	# 스프링클러, 감지기, 급기구, 환기구, 스피커, 점검구, 비상등
	for x: float in [-7.2, -2.4, 2.4, 7.2]:
		for z: float in [7.45, 10.45, 13.45]:
			bk._sprk(r, x, z, t)
	for p: Vector2 in [Vector2(-4.2, 9.25), Vector2(4.2, 9.25), Vector2(-4.8, 15.85), Vector2(4.8, 15.85)]:
		bk._smoke(r, p.x, p.y, t)
	for p: Vector2 in [Vector2(-7.2, 9.85), Vector2(0.0, 9.85), Vector2(7.2, 9.85), Vector2(-6.0, 13.45), Vector2(6.0, 13.45)]:
		_air4(r, p)
	for p: Vector2 in [Vector2(-3.6, 11.65), Vector2(3.6, 11.65)]:
		_grille(r, p)
	for p: Vector2 in [Vector2(-3.0, 7.45), Vector2(3.0, 7.45), Vector2(0.0, 13.45)]:
		Mk.cyl(r, 0.105, 0.01, Vector3(p.x, t - 0.005, p.y), bar, Vector3.ZERO, -1.0, 28)
		Mk.cyl(r, 0.088, 0.003, Vector3(p.x, t - 0.0115, p.y), Mk.mat(Color("#b9b8b3"), 0.85), Vector3.ZERO, -1.0, 28)
	bk._hatch(r, -2.4, 15.85, t, 0.5)
	_tray(r)


## 네 방향으로 바람이 나오는 네모 급기구
func _air4(r: Node3D, p: Vector2) -> void:
	var w := Mk.mat(Color("#ecebe7"), 0.55)
	var t := TOP
	Mk.box(r, Vector3(0.574, 0.012, 0.574), Vector3(p.x, t - 0.006, p.y), w)
	Mk.box(r, Vector3(0.5, 0.004, 0.5), Vector3(p.x, t - 0.013, p.y), Mk.mat(Color("#54565a"), 0.9))
	for e in 4:
		var s := 0.5 - e * 0.115
		for q in 4:
			var ang := q * PI / 2.0
			var o := Vector3(sin(ang), 0, cos(ang)) * (s / 2.0 - 0.014)
			Mk.box(r, Vector3(s, 0.006, 0.045), Vector3(p.x, t - 0.022, p.y) + o, w, Vector3(28, rad_to_deg(ang), 0))
	Mk.box(r, Vector3(0.1, 0.006, 0.1), Vector3(p.x, t - 0.026, p.y), w)


func _grille(r: Node3D, p: Vector2) -> void:
	var w := Mk.mat(Color("#ecebe7"), 0.55)
	Mk.box(r, Vector3(0.574, 0.012, 0.574), Vector3(p.x, TOP - 0.006, p.y), w)
	Mk.box(r, Vector3(0.51, 0.004, 0.51), Vector3(p.x, TOP - 0.013, p.y), Mk.mat(Color("#3a3c40"), 0.9))
	for i in 15:
		Mk.box(r, Vector3(0.51, 0.003, 0.02), Vector3(p.x, TOP - 0.02, p.y - 0.238 + i * 0.034), w, Vector3(40, 0, 0))


## 케이블 사다리: 서쪽 벽의 랙에서 동쪽 모니터 벽까지 한 줄. 가로대 받침과 매단 봉, 색색의 케이블 다발, 양 끝에서 내려간다
func _tray(r: Node3D) -> void:
	var m := Mk.mat(Color("#a7abb0"), 0.5, 0.6)
	var y := TOP - 0.27
	for zz: float in [14.19, 14.51]:
		Mk.box(r, Vector3(19.44, 0.05, 0.012), Vector3(0, y + 0.02, zz), m)
	var x := -9.6
	while x < 9.7:
		Mk.box(r, Vector3(0.024, 0.014, 0.31), Vector3(x, y, 14.35), m)
		x += 0.3
	for i in 12:
		var hx := -9.15 + i * 1.66
		Mk.box(r, Vector3(0.04, 0.025, 0.46), Vector3(hx, y - 0.0185, 14.35), m)
		for zz: float in [14.15, 14.55]:
			Mk.cyl(r, 0.005, TOP - y + 0.03, Vector3(hx, (TOP + y - 0.03) / 2.0, zz), m, Vector3.ZERO, -1.0, 8)
			Mk.cyl(r, 0.011, 0.008, Vector3(hx, y - 0.035, zz), m, Vector3.ZERO, -1.0, 6)
			Mk.cyl(r, 0.018, 0.008, Vector3(hx, TOP - 0.01, zz), m, Vector3.ZERO, -1.0, 12)
	var cols := [Color("#17181a"), Color("#1e2023"), Color("#27508f"), Color("#17181a"), Color("#77797c"), Color("#c99a2e")]
	var rad := [0.019, 0.015, 0.013, 0.018, 0.012, 0.01]
	for i in 6:
		var z := 14.235 + i * 0.045
		var ra: float = rad[i]
		var py := y + 0.008 + ra
		var mat := Mk.mat(cols[i], 0.75)
		# 서쪽: 랙 위로 (앞의 셋은 영상 랙, 뒤의 셋은 음향 랙)
		var rz := 14.47 + i * 0.04 if i < 3 else 15.22 + (i - 3) * 0.04
		var rx := -9.28 + (i % 3) * 0.05
		var w: Array = [Vector3(rx, Y + 1.87, rz), Vector3(rx, y - 0.02, rz), Vector3(rx + 0.03, y + 0.06, rz - 0.03)]
		if i >= 3:
			w.append(Vector3(rx + 0.05, py, 14.72))
		w.append(Vector3(rx + 0.2, py, z))
		w.append(Vector3(-4.0, py, z + 0.004))
		w.append(Vector3(0.0, py, z - 0.004))
		w.append(Vector3(4.0, py, z + 0.003))
		w.append(Vector3(9.5, py, z))
		w.append(Vector3(9.64, y - 0.03, z))
		w.append(Vector3(9.66, Y + 2.3, z))
		Mk.tube(r, w, ra, mat)
	# 음향 랙으로 가는 짧은 사다리
	for xx: float in [-9.36, -9.08]:
		Mk.box(r, Vector3(0.012, 0.05, 0.9), Vector3(xx, y + 0.02, 14.96), m)
	for i in 4:
		Mk.box(r, Vector3(0.28, 0.014, 0.024), Vector3(-9.22, y, 14.66 + i * 0.22), m)
	# 케이블 묶는 띠
	for i in 11:
		Mk.box(r, Vector3(0.008, 0.05, 0.27), Vector3(-8.3 + i * 1.66, y + 0.026, 14.347), Mk.mat(Color("#2a2c2f"), 0.7))


# --- 뒤 벽 --------------------------------------------------------------------------------------------

## 천 흡음판: 한 줄로 고르게 (뒤 벽 문 사이, 서쪽 벽 랙 위)
func _absorbers(r: Node3D) -> void:
	var f1 := Mk.fabric(Color("#4a4e55"))
	var f2 := Mk.fabric(Color("#3d5261"))
	var al: Material = bk.alu
	var list: Array = []
	for s: float in [-1.0, 1.0]:
		for i in 5:
			list.append([Vector3(s * (1.05 + i * 0.76), Y + 2.3, 16.194), Vector3(0, 0, -1)])
		for i in 4:
			list.append([Vector3(s * (6.98 + i * 0.76), Y + 2.3, 16.194), Vector3(0, 0, -1)])
	for i in 3:
		list.append([Vector3(-9.74, Y + 2.2, 13.55 + i * 0.76), Vector3(1, 0, 0)])
	for i in list.size():
		var k: Node3D = bk._on(r, list[i][0], list[i][1])
		Mk.box(k, Vector3(0.72, 0.46, 0.022), Vector3(0, 0, 0.011), al)
		Mk.soft(k, Vector3(0.7, 0.44, 0.045), Vector3(0, 0, 0.0265), f2 if i % 2 == 1 else f1, 0.014)


## 분전반: 철 함, 경첩 문 (E로 여닫는다), 안에 주 차단기와 가지 차단기 열둘, 배선 덕트, 접지 막대, 문 안쪽 회로표
func _board(r: Node3D) -> void:
	var at := Vector3(1.98, Y + 1.5, 16.194)
	var k: Node3D = bk._on(r, at, Vector3(0, 0, -1))
	var ivory := Mk.mat(Color("#dcdcd4"), 0.66, 0.1)
	var inner := Mk.mat(Color("#c9cac5"), 0.72, 0.1)
	var blk := Mk.mat(Color("#1a1c1f"), 0.6)
	var ss: Material = bk.ss
	var w := 0.52
	var h := 0.74
	var d := 0.14
	Mk.box(k, Vector3(w, h, 0.006), Vector3(0, 0, 0.003), ivory)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.012, h, d), Vector3(sx * (w / 2.0 - 0.006), 0, d / 2.0), ivory)
	for sy: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(w, 0.012, d), Vector3(0, sy * (h / 2.0 - 0.006), d / 2.0), ivory)
	# 안판과 차단기
	Mk.box(k, Vector3(w - 0.03, h - 0.03, 0.006), Vector3(0, 0, 0.06), inner)
	Mk.box(k, Vector3(0.12, 0.13, 0.05), Vector3(0, 0.25, 0.088), blk)
	Mk.box(k, Vector3(0.03, 0.04, 0.022), Vector3(0, 0.262, 0.12), Mk.mat(Color("#e8e6de"), 0.5))
	Mk.box(k, Vector3(0.1, 0.02, 0.002), Vector3(0, 0.205, 0.114), Mk.mat(Color("#e8e6de"), 0.6))
	for i in 3:
		Mk.box(k, Vector3(0.012, 0.44, 0.012), Vector3(-0.022 + i * 0.022, -0.05, 0.07), Mk.mat(Color("#b87440"), 0.35, 0.8))
	for i in 12:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var y := 0.125 - int(i / 2.0) * 0.066
		Mk.box(k, Vector3(0.086, 0.056, 0.045), Vector3(sx * 0.082, y, 0.0855), blk)
		Mk.box(k, Vector3(0.03, 0.016, 0.018), Vector3(sx * 0.072 + (0.0 if i != 11 else 0.02), y, 0.114), Mk.mat(Color("#e8e6de") if i != 11 else Color("#c8443a"), 0.5))
		Mk.sph(k, 0.0035, Vector3(sx * 0.112, y + 0.016, 0.109), Mk.glow(Color("#46e07c"), 1.4) if i != 11 else blk, Vector3.ONE, 6)
		Mk.box(k, Vector3(0.088, 0.03, 0.002), Vector3(sx * 0.182, y, 0.064), Mk.mat(Color("#f6f5f0"), 0.8))
		bk._txt(dyn, CIRCUITS[i + 1], at + Vector3(-sx * 0.182, y, -0.0655), 0.08, 0.017, Color("#24282d"), Mk.font_r, true, 180.0)
		Mk.tube(k, [Vector3(sx * 0.125, y, 0.085), Vector3(sx * 0.237, y - 0.004, 0.075)], 0.0035, Mk.mat([Color("#a8322c"), Color("#2b2d30"), Color("#2b55a0")][i % 3], 0.7))
	Mk.box(k, Vector3(0.36, 0.014, 0.014), Vector3(0, -0.315, 0.07), Mk.mat(Color("#c9a24a"), 0.35, 0.8))
	for i in 9:
		Mk.cyl(k, 0.004, 0.006, Vector3(-0.16 + i * 0.04, -0.315, 0.08), ss, Vector3(90, 0, 0), -1.0, 8)
	# 천장으로 가는 전선관 둘
	for cx: float in [-0.14, 0.0]:
		Mk.cyl(k, 0.014, 0.18, Vector3(cx, h / 2.0 + 0.09, 0.075), ss, Vector3.ZERO, -1.0, 14)
		Mk.cyl(k, 0.021, 0.02, Vector3(cx, h / 2.0 + 0.01, 0.075), ss, Vector3.ZERO, -1.0, 6)
	# 문 (왼쪽 경첩)
	_pb_door = Node3D.new()
	var f: Node3D = bk._on(dyn, at, Vector3(0, 0, -1))
	_pb_door.position = Vector3(-w / 2.0, 0, d)
	f.add_child(_pb_door)
	var dw := w
	Mk.soft(_pb_door, Vector3(dw, h, 0.018), Vector3(dw / 2.0, 0, 0.009), ivory, 0.005)
	Mk.soft(_pb_door, Vector3(dw - 0.08, h - 0.08, 0.005), Vector3(dw / 2.0, 0, 0.0195), ivory, 0.004)
	Mk.box(_pb_door, Vector3(0.03, 0.12, 0.006), Vector3(dw - 0.035, 0, 0.025), ss)
	Mk.soft(_pb_door, Vector3(0.018, 0.085, 0.016), Vector3(dw - 0.035, 0.0, 0.034), bk.chrome, 0.005)
	Mk.cyl(_pb_door, 0.007, 0.004, Vector3(dw - 0.035, -0.05, 0.03), blk, Vector3(90, 0, 0), -1.0, 12)
	for sy: float in [-0.27, 0.27]:
		Mk.cyl(_pb_door, 0.007, 0.06, Vector3(0.0, sy, 0.014), ss, Vector3.ZERO, -1.0, 12)
	Mk.box(_pb_door, Vector3(0.27, 0.075, 0.003), Vector3(dw / 2.0, 0.24, 0.0235), blk)
	bk._txt(_pb_door, "부조종실 분전반", Vector3(dw / 2.0, 0.252, 0.0255), 0.24, 0.028, INK)
	bk._txt(_pb_door, "L-1   단상 220V", Vector3(dw / 2.0, 0.222, 0.0255), 0.2, 0.018, Color("#b9c0c6"))
	# 감전 주의 세모
	var tri := PrismMesh.new()
	tri.size = Vector3(0.12, 0.104, 0.002)
	Mk.part(_pb_door, tri, Vector3(dw / 2.0, 0.04, 0.0235), Mk.mat(Color("#15161a"), 0.6))
	var tri2 := PrismMesh.new()
	tri2.size = Vector3(0.1, 0.086, 0.002)
	Mk.part(_pb_door, tri2, Vector3(dw / 2.0, 0.037, 0.0248), Mk.mat(Color("#f3c62c"), 0.6))
	for e: Array in [[Vector3(0.004, 0.026, 0.001), Vector3(0.006, 0.05, 0), -24.0], [Vector3(0.02, 0.004, 0.001), Vector3(0.0, 0.038, 0), -14.0], [Vector3(0.004, 0.026, 0.001), Vector3(-0.006, 0.026, 0), -24.0]]:
		Mk.box(_pb_door, e[0], Vector3(dw / 2.0, 0, 0.0265) + (e[1] as Vector3), Mk.mat(Color("#15161a"), 0.6), Vector3(0, 0, e[2]))
	bk._txt(_pb_door, "감전 주의", Vector3(dw / 2.0, -0.04, 0.0235), 0.12, 0.022, Color("#24282d"))
	for v in 5:
		Mk.box(_pb_door, Vector3(0.2, 0.005, 0.002), Vector3(dw / 2.0, -0.24 - v * 0.016, 0.0225), blk)
	Mk.box(_pb_door, Vector3(0.3, 0.4, 0.002), Vector3(dw / 2.0, 0.03, -0.001), Mk.mat(Color("#fbfaf6"), 0.85))
	var ls := PackedStringArray()
	for i in CIRCUITS.size():
		ls.append("%d  %s" % [i, CIRCUITS[i]])
	var cl: Label3D = bk._txt(_pb_door, "\n".join(ls), Vector3(dw / 2.0, 0.03, -0.0025), 0.24, 0.36, Color("#24282d"), Mk.font_r, true, 180.0)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fl._usable("fx:bgear:pb:0", Vector3(w, h, 0.18), O + at + Vector3(0, 0, -0.09))


func board_use() -> String:
	pb_open = not pb_open
	Sfx.play("click", -12.0, 0.7)
	return ""


## 인터컴 헤드셋: 벽 걸이, 머리띠와 안쪽 쿠션, 귀덮개 둘, 입 앞 마이크, 꼬인 선
func _headset(r: Node3D, at: Vector3) -> void:
	var k: Node3D = bk._on(r, at, Vector3(0, 0, -1))
	var blk := Mk.mat(Color("#1b1c1f"), 0.5)
	var pad := Mk.fabric(Color("#303338"))
	var ss: Material = bk.ss
	Mk.soft(k, Vector3(0.06, 0.1, 0.01), Vector3(0, 0.0, 0.005), ss, 0.004)
	Mk.tube(k, [Vector3(0, 0.0, 0.01), Vector3(0, 0.0, 0.085), Vector3(0, 0.022, 0.1)], 0.006, ss)
	var c := Vector3(0, -0.085, 0.055)
	var pts: Array = []
	var pin: Array = []
	for i in 13:
		var an := PI * i / 12.0
		pts.append(c + Vector3(cos(an) * 0.084, sin(an) * 0.084, 0))
		if i > 2 and i < 10:
			pin.append(c + Vector3(cos(an) * 0.076, sin(an) * 0.076, 0))
	Mk.tube(k, pts, 0.0065, blk)
	Mk.tube(k, pin, 0.011, pad)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.007, 0.05, 0.016), c + Vector3(sx * 0.085, -0.015, 0), ss)
		Mk.cyl(k, 0.041, 0.022, c + Vector3(sx * 0.084, -0.05, 0), blk, Vector3(0, 0, 90), 0.036 if sx < 0 else -1.0, 24)
		Mk.cyl(k, 0.042, 0.02, c + Vector3(sx * 0.064, -0.05, 0), pad, Vector3(0, 0, 90), -1.0, 24)
		Mk.cyl(k, 0.02, 0.004, c + Vector3(sx * 0.097, -0.05, 0), ss, Vector3(0, 0, 90), -1.0, 18)
	Mk.tube(k, [c + Vector3(0.098, -0.05, 0), c + Vector3(0.105, -0.07, 0.03), c + Vector3(0.08, -0.105, 0.075), c + Vector3(0.03, -0.118, 0.095)], 0.0038, blk)
	Mk.sph(k, 0.0115, c + Vector3(0.022, -0.119, 0.097), pad, Vector3(1.4, 1, 1), 12)
	var coil: Array = []
	for i in 90:
		var an := i * TAU / 6.0
		coil.append(c + Vector3(-0.092 + cos(an) * 0.006, -0.09 - i * 0.0026, sin(an) * 0.006 - 0.02))
	Mk.tube(k, coil, 0.0018, blk)


# --- 매 프레임 -----------------------------------------------------------------------------------------

func tick(dt: float, near: bool) -> void:
	dyn.visible = near
	var to := 1.0 if pb_open else 0.0
	if _pb_k != to:
		_pb_k = move_toward(_pb_k, to, dt * 2.2)
		_pb_door.rotation.y = -smoothstep(0.0, 1.0, _pb_k) * deg_to_rad(112.0)
	if not near:
		return
	for i: int in TURN:
		var c: Node3D = _caps[i]
		c.rotation.z = lerp_angle(c.rotation.z, deg_to_rad(-45.0 if _lit(i) else 45.0), minf(1.0, dt * 14.0))
	_slow -= dt
	if _slow > 0.0:
		return
	_slow = 0.25
	(_clock_m.get_meta("cv") as Control).queue_redraw()
	(_clock_m.get_meta("vp") as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	for l: Array in _lamps:
		var on := _lit(int(l[0]))
		var m: StandardMaterial3D = l[1]
		if m.has_meta("on") and m.get_meta("on") == on:
			continue
		m.set_meta("on", on)
		var col: Color = l[2]
		m.albedo_color = col if on else col.darkened(0.62).lerp(Color("#5a5f64"), 0.25)
		m.emission_enabled = on
		m.emission = col
		m.emission_energy_multiplier = 1.5
