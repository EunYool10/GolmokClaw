extends Node3D
## 1.23.1: 골목 문화회관. 골목 건너편 왼쪽 건물(예전 골목 문구 자리)의 유리문으로 누구나 들어온다.
## 로비(두 층 높이, 계단과 2층 복도), 대강당(1층 가 나 다 라 마 · 2층 발코니 바 사 아 자 차 · 유보석 · 무대),
## 2층 뒤의 부조종실(창으로 무대를 내려다보는 스위처 · 음향 콘솔 · 모니터 벽), 옆 복도로 이어진 소강당(둥글게 놓인
## 계단식 빨간 객석 · 나무 무대 · 강연대 · 프로젝터)이 있다. 다른 건물과 멀리 떨어진 곳(x 160)에 따로 지었고, 안에
## 있을 때만 보인다. 좌표는 모두 O 기준이다.
## 객석 의자에는 모두 앉는다 (Floors.SEATS). 부조종실 콘솔(desk:aud, booth_desk.gd가 화면을 그린다)로 카메라 셋을
## 돌리고 스위처로 내보낼 화면을 고르며(로비 TV에 나간다), 조명 · 막 · 안내 방송 · 배경 음악을 실제로 다룬다.

const O := Vector3(160.0, 0.0, 0.0)
const Back := preload("res://scripts/backstage.gd")
const Show := preload("res://scripts/aud_show.gd")
const L := 2.25          # 로비 · 1층 객석 뒤 통로
const M := 6.65          # 2층 복도 · 발코니 뒤 통로 · 부조종실
const CEIL := 11.0
const R0 := -1.0         # 1층 첫 줄 앞
const RN := 16
const RD := 0.95
const RH := 0.140625     # L / RN
const STAGE := 1.0
const APRON := -3.0
const PROS := -4.2
const BN := 6
const BH := 0.3
const BF := 6.5          # 발코니 앞
const B0 := 12.2         # 발코니 맨 뒤 줄 뒤
const SX := Vector2(-9.9, -8.4)
const SZ := Vector2(23.5, 17.8)
const SC := Vector2(20.0, 1.6)   # 소강당 객석이 둘러싼 가운데
const SR := 3.9
const SD := 0.9
const SN := 6
const SF := 0.45
const S_TOP := 6.5
const IN := Vector3(160.0, 2.25, 22.6)
const OUT := Vector3(-5.55, 0.0, 10.5)
const SECT1 := ["가", "나", "다", "라", "마"]
const SECT2 := ["바", "사", "아", "자", "차"]
const SEC_W := 2.88
const AISLE := 0.9
const SEAT_W := 0.576
## 골목 쪽 입구: 들어간 자리 x, 유리문 z
const FX := Vector2(-7.3, -3.8)
const FZ := 12.6

var fl: Floors
var _cams: Array = []
var _cam_t := 0.0
var _fresh := true
var _bm_cache := {}
var _seat_mesh: Mesh
var _arm_mesh: Mesh
var _cush_mesh: Mesh
## 접이식 객석: 빈 자리는 방석이 올라가 있고, 누가 앉으면 내려온다
const FOLD_HINGE := Vector3(0, 0.4, 0.0)
var _fold_q: Array = []   # [SEATS 번호, 의자 자리]: _many_fold가 한 묶음으로 만든다
var _fold := {}           # SEATS 번호 -> [MultiMesh, 번호, 의자 자리]
var _fold_a := {}         # 움직이는 방석: SEATS 번호 -> 접힌 정도 (1 = 다 올라감)
var _fold_on := {}        # 지금 누가 앉아 있는 자리
var _fold_t := 0.0
var _reserved := {}       # 1.24.1: 유보석 (손님이 앉지 않는다)
var shows: Node3D         # 1.24.1: 하루 일정 · 객석 손님 (aud_show.gd)
var _small_l: Array = []  # 1.24.1: 소강당 등 [등, 밝기]: 영화 · 인형극 때 어두워진다
var _info_m: StandardMaterial3D

# --- 부조종실 장비 (콘솔 화면이 바꾸고, 여기서 무대와 화면에 그대로 보인다) ------------------------------
const SRC := ["CAM 1", "CAM 2", "CAM 3", "안내 화면", "검정"]
const CAM_NAME := ["CAM 1 · 2층 뒤", "CAM 2 · 발코니", "CAM 3 · 무대 왼쪽"]
## 카메라마다 처음 저장해 둔 앵글: [이름, 바라보는 곳, 화면에 담는 너비(m)]
const PRESETS := [["무대 전체", Vector3(0, 3.8, -7.0), 17.0], ["가운데", Vector3(0, 2.1, -6.5), 5.0], ["왼쪽", Vector3(-4.5, 2.1, -6.5), 5.0],
	["오른쪽", Vector3(4.5, 2.1, -6.5), 5.0], ["무대 앞", Vector3(0, 1.7, -3.7), 4.0], ["객석", Vector3(0, 1.2, 5.0), 20.0]]
const SPEEDS := ["느리게", "보통", "빠르게"]
const LV_KEYS := ["house", "front", "stage", "pin", "cyc", "gm"]
const LV_NAMES := ["객석 등", "앞 조명", "무대 조명", "핀 조명", "호리존트", "그랜드 마스터"]
const CYC_COLS := [["겨울 밤", ["#0f1c4a", "#2b438f", "#86a9d8"]], ["노을", ["#3a1430", "#c0482e", "#f2b25a"]], ["숲", ["#0d2a1c", "#2f6f4f", "#9fcf8a"]],
	["보라", ["#1c0f3a", "#5a3a9a", "#c4a2e8"]], ["흰빛", ["#8a8f96", "#cfd4da", "#f6f7f8"]], ["빨강", ["#2a0608", "#8c1622", "#e0525a"]]]
const PIN_AT := [["왼쪽", Vector3(-4.0, STAGE, -6.5)], ["가운데", Vector3(0, STAGE, -6.5)], ["오른쪽", Vector3(4.0, STAGE, -6.5)], ["무대 앞", Vector3(0, STAGE, -3.7)]]
## 조명 큐: [이름, 단계 (없는 것은 그대로), 넘어가는 시간(초)]
const CUES := [["입장", {"house": 1.0, "front": 0.3, "stage": 0.4, "pin": 0.0, "cyc": 0.5}, 3.0],
	["곧 시작 · 객석 반", {"house": 0.5, "front": 0.3, "stage": 0.4, "pin": 0.0, "cyc": 0.5}, 4.0],
	["객석 끄기", {"house": 0.0, "front": 0.0, "stage": 0.1, "pin": 0.0, "cyc": 0.25}, 4.0],
	["무대 밝게", {"house": 0.0, "front": 0.85, "stage": 0.9, "pin": 0.0, "cyc": 0.8}, 3.0],
	["핀 조명", {"house": 0.0, "front": 0.15, "stage": 0.2, "pin": 1.0, "cyc": 0.3}, 2.0],
	["인사", {"house": 0.3, "front": 1.0, "stage": 1.0, "pin": 0.0, "cyc": 1.0}, 2.0],
	["퇴장", {"house": 1.0, "front": 0.3, "stage": 0.3, "pin": 0.0, "cyc": 0.4}, 5.0]]
const CH := ["ann", "bgm", "fx", "main"]
const CH_NAMES := ["안내 마이크", "배경 음악", "효과음", "메인 출력"]
const ANN := [["공연 시작 안내", "잠시 후 공연을 시작합니다. 자리에 앉아 주세요."], ["휴대폰 안내", "공연 중에는 휴대폰을 꺼 주시고, 사진과 영상은 찍지 말아 주세요."],
	["쉬는 시간", "지금부터 15분 동안 쉬는 시간입니다. 로비에서 쉬어 가세요."], ["공연 끝", "오늘 공연이 모두 끝났습니다. 두고 가시는 물건이 없는지 살펴 주세요."],
	["소강당 안내", "소강당 행사는 로비 동쪽 복도 끝에서 열립니다."]]
const AUX := ["PGM 그대로", "안내 화면", "끄기"]

## 카메라: {vp, cam, head, lens, yaw, pitch, fov, pre (저장한 앵글 여섯), tally (재질)}
var cams: Array = []
var sel_cam := 0
## 콘솔에서 누르고 있는 방향 (x 오른쪽, y 위, z 가깝게)과 그 남은 시간
var ptz := Vector3.ZERO
var ptz_t := 0.0
var ptz_speed := 1
var store := false
## 스위처: 나가는 화면(PGM), 다음 화면(PVW), 섞인 만큼(T바 · AUTO), 전환 시간, 검게 하기, 로비 TV(AUX)
var pgm := 0
var pvw := 1
var mix := 0.0
var auto_on := false
var rate := 1.0
var ftb := 0.0
var ftb_on := false
var aux := 0
## 조명 (0..1)
var lv := {"house": 1.0, "front": 0.3, "stage": 0.4, "pin": 0.0, "cyc": 0.5, "gm": 1.0}
var lv_to := lv.duplicate()
var fade := 0.0
var bo := false
var cyc_col := 0
var pin_at := 1
var cue := -1
## 무대: 주 막 (0 열림 .. 1 닫힘), 공연 중 등
var curtain := 0.0
var curtain_to := 0.0
var on_air := false
## 음향
var ch := {"ann": 0.8, "bgm": 0.6, "fx": 0.7, "main": 0.8}
var ch_on := {"ann": true, "bgm": true, "fx": true, "main": true}
var bgm_on := false
var ann := -1
var _ann_n := 0
var _fx_t := 0.0
## 콘솔이 열려 있는 동안 (booth_desk.gd가 이어서 켠다)
var desk_t := 0.0

var _src: Array = []
var _pgm_vp: SubViewport
var _pgm_a: TextureRect
var _pgm_b: TextureRect
var _pgm_k: ColorRect
var _pgm_m: StandardMaterial3D
var _slide_m: StandardMaterial3D
var _pvw_m: StandardMaterial3D
var _lobby_m: StandardMaterial3D
var _info_tex: Texture2D
var _house: Array = []
var _front: Array = []
var _stage_l: Array = []
var _glow_h: Array = []
var _glow_f: Array = []
var _glow_s: Array = []
var _pin: SpotLight3D
var _pin_pos := Vector3(0, STAGE, -6.5)
var _cyc_m: StandardMaterial3D
var _cyc_g: Gradient
var _leaves: Array = []
var _air_m: Array = []
var _keys: Array = []
var _tbar: Node3D
var _caps: Array = []
var _music: AudioStreamPlayer3D
var _live: Array = []
var _live_t := 0.0
var _move_t := 0.0


# --- 높이 -------------------------------------------------------------------------------------------

static func sec_x0(i: int) -> float:
	return -9.0 + i * (SEC_W + AISLE)


## 발코니 바닥 (z에서)
static func balcony(z: float) -> float:
	if z >= B0:
		return M
	return M - (BN - clampi(int((z - BF) / RD), 0, BN - 1)) * BH


static func _stair(z: float) -> float:
	var t := clampf((SZ.x - z) / (SZ.x - SZ.y), 0.0, 1.0)
	return L + ceilf(t * 20.0 - 0.001) / 20.0 * (M - L)


static func _small(x: float, z: float) -> float:
	if z < SC.y:
		return SF + 0.5
	var r := Vector2(x - SC.x, z - SC.y).length()
	if r < 3.0:
		return SF + 0.5
	if r < 3.35:
		return SF + 0.25
	if r < SR:
		return SF
	var k := int((r - SR) / SD)
	return L if k >= SN else SF + k * 0.3


## 발 디디는 높이. 2층 복도와 발코니는 이미 그 높이 가까이 있을 때만 바닥이다.
static func ground(p: Vector3) -> float:
	var x := p.x - O.x
	var z := p.z
	# 1.23.1: 대강당 무대 동쪽 뒤 (준비실 · 탈의실)는 무대 높이
	if x > 10.0 and x < 17.56 and z < -2.95:
		return STAGE
	if x > 12.9:
		return _small(x, z) if z < 14.0 else L
	if x > 10.0:
		return L
	if z >= 16.2 and z <= 17.85 and p.y > M - 0.6:
		return M
	if z >= BF and z < 16.2:
		var fb := balcony(z)
		if p.y > fb - 0.6:
			return fb
	if x >= SX.x and x <= SX.y and z >= SZ.y and z <= SZ.x:
		return _stair(z)
	if z >= 16.2:
		return L
	if z < APRON:
		return STAGE
	if absf(x) >= 8.0 and z < -1.8:
		return ceilf(clampf((-1.8 - z) / 1.2, 0.0, 1.0) * 4.0 - 0.001) * 0.25
	if z < R0:
		return 0.0
	if z < R0 + RN * RD:
		return int((z - R0) / RD) * RH
	return L


## 날 때 발이 올라갈 수 있는 높이
static func top(p: Vector3) -> float:
	var x := p.x - O.x
	var z := p.z
	# 1.23.1: 무대 뒤 방들은 천장이 바닥에서 2.8 m
	if z < -0.15 and absf(x) > 10.0:
		return (STAGE if (x < 17.56 and z < -2.9) or x < 0.0 else SF + 0.5) + 2.8 - 1.9
	if x > 12.9:
		return S_TOP - 1.9
	if x > 10.0:
		return L + 1.3
	if absf(x) < 2.6 and z > 13.1 and z < 16.3 and p.y > 5.0:
		return M + 0.6
	if z >= 16.2 and z <= 17.85:
		return CEIL - 1.9 if p.y > M - 0.6 else M - 2.25
	if z > 24.0:
		return L + 0.6
	if z >= BF - 0.05 and z < 16.2 and p.y < balcony(z) - 0.6:
		return minf(4.15 + (z - BF) * BH / RD, M - 0.4) - 1.85
	return CEIL - 1.9


static func in_booth(p: Vector3) -> bool:
	var q := p - O
	return absf(q.x) < 2.5 and q.z > 13.2 and q.z < 16.2 and q.y > 5.0


# --- 돕는 것 ----------------------------------------------------------------------------------------

func _room() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	return n


func _bm(size: Vector3) -> BoxMesh:
	var key := str(size)
	if not _bm_cache.has(key):
		var b := BoxMesh.new()
		b.size = size
		_bm_cache[key] = b
	return _bm_cache[key]


## 상자 하나를 x0..x1, y0..y1, z0..z1에 (solid: 부딪힘도)
func _span(p: Node3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, m: Material, solid := false) -> void:
	var size := Vector3(x1 - x0, y1 - y0, z1 - z0)
	var c := Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, (z0 + z1) / 2.0)
	Mk.box(p, size, c, m)
	if solid:
		_blk(size, c)


func _blk(size: Vector3, c: Vector3, rot_y := 0.0) -> void:
	fl._block(size, O + c, rot_y)


func _tblk(size: Vector3, c: Vector3, rot: Vector3) -> void:
	var sb := Mk.solid(fl, size, O + c, rot)
	sb.collision_layer = 8


## 문 · 창 구멍이 난 벽. along "x": z0..z1 두께, a = x 범위 / along "z": x0..x1 두께, a = z 범위.
## holes: [a0, a1, y0, y1]
func _holed(p: Node3D, along: String, t0: float, t1: float, a0: float, a1: float, y0: float, y1: float, holes: Array, m: Material, solid := true) -> void:
	var cuts: Array[float] = [a0, a1]
	for h: Array in holes:
		cuts.append(float(h[0]))
		cuts.append(float(h[1]))
	cuts.sort()
	for i in cuts.size() - 1:
		var s0 := cuts[i]
		var s1 := cuts[i + 1]
		if s1 - s0 < 0.001 or s0 < a0 or s1 > a1:
			continue
		var mid := (s0 + s1) / 2.0
		var spans: Array = [[y0, y1]]
		for h: Array in holes:
			if mid > float(h[0]) and mid < float(h[1]):
				var nxt: Array = []
				for sp: Array in spans:
					var lo := float(sp[0])
					var hi := float(sp[1])
					if float(h[2]) > lo:
						nxt.append([lo, minf(hi, float(h[2]))])
					if float(h[3]) < hi:
						nxt.append([maxf(lo, float(h[3])), hi])
				spans = nxt
		for sp: Array in spans:
			if float(sp[1]) - float(sp[0]) < 0.01:
				continue
			if along == "x":
				_span(p, s0, s1, float(sp[0]), float(sp[1]), t0, t1, m, solid)
			else:
				_span(p, t0, t1, float(sp[0]), float(sp[1]), s0, s1, m, solid)


func _om(at: Vector3, rng: float, e: float, c := Color(1.0, 0.93, 0.84)) -> OmniLight3D:
	var om := OmniLight3D.new()
	om.position = at
	om.omni_range = rng
	om.light_energy = e
	om.light_color = c
	add_child(om)
	return om


func _spot(at: Vector3, look: Vector3, rng: float, ang: float, e: float, c := Color(1.0, 0.95, 0.86)) -> SpotLight3D:
	var s := SpotLight3D.new()
	add_child(s)
	s.position = at
	s.spot_range = rng
	s.spot_angle = ang
	s.light_energy = e
	s.light_color = c
	s.look_at(O + look, Vector3.UP)
	return s


## 콘솔로 밝기를 바꾸는 빛나는 재질 (group에 [재질, 색, 세기]로 남긴다)
func _gm(c: Color, e: float, group: Array) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	group.append([m, c, e])
	return m


static func _dim(group: Array, v: float) -> void:
	for g: Array in group:
		var m: StandardMaterial3D = g[0]
		var c: Color = g[1]
		m.emission_energy_multiplier = float(g[2]) * v
		m.albedo_color = Color("#3a3833").lerp(c, clampf(v * 1.5, 0.0, 1.0))


func _lbl(p: Node3D, text: String, at: Vector3, w: float, h: float, c: Color, yaw := 0.0, f: Font = null) -> Label3D:
	return Loft.text(p, text, at, w, h, c, f if f != null else Mk.font_b, yaw, false)


func _screen(p: Node3D, size: Vector2, at: Vector3, m: Material, yaw := 0.0) -> void:
	var q := QuadMesh.new()
	q.size = size
	Mk.part(p, q, at, m, Vector3(0, yaw, 0))


static var _planks_c := {}


static func planks(base: Color) -> ImageTexture:
	var key := base.to_html()
	if _planks_c.has(key):
		return _planks_c[key]
	var px := 256
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for r in 8:
		var c0 := rng.randi_range(0, px - 1)
		var c1 := (c0 + 128) % px
		var c := base.lightened(rng.randf_range(-0.07, 0.07))
		for y in range(r * 32, r * 32 + 32):
			for x in px:
				var v := c.lightened(sin(x * 0.11 + r * 3.0 + sin(y * 0.4) * 0.6) * 0.025 + rng.randf_range(-0.01, 0.01))
				if y == r * 32 or x == c0 or x == c1:
					v = base.darkened(0.35)
				img.set_pixel(x, y, v)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_planks_c[key] = t
	return t


## 한 번 그려 두는 화면 (포스터, 모니터)
func _page(size: Vector2i, draw: Callable) -> StandardMaterial3D:
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var cv := Control.new()
	cv.size = Vector2(size)
	vp.add_child(cv)
	cv.draw.connect(draw.bind(cv))
	var m := StandardMaterial3D.new()
	m.set_meta("vp", vp)
	m.set_meta("cv", cv)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	return m


## 부조종실 화면에 나오는 무대 카메라 (부조종실에 있을 때만 1초에 다섯 번 새로 찍는다)
## 원격으로 돌리는 카메라 (팬 · 틸트 · 줌). head는 받침 위에서 함께 돌고, lens는 머리 안에서 렌즈 앞 자리.
## 영상은 필요할 때만 찍는다 (_process)
func _add_cam(pivot: Vector3, head: Node3D, lens: Vector3, tally: StandardMaterial3D) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(384, 216)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.positional_shadow_atlas_size = 0
	add_child(vp)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 45.0
	cam.cull_mask = ControlRoom._mask(O + pivot, false)
	vp.add_child(cam)
	cam.current = true
	head.position = pivot
	var c := {"vp": vp, "cam": cam, "head": head, "lens": lens, "yaw": 0.0, "pitch": 0.0, "fov": 30.0, "pre": [], "tally": tally}
	cams.append(c)
	var i := cams.size() - 1
	for p: Array in PRESETS:
		(c.pre as Array).append(aim_at(i, p[1], p[2]))
	c.home = c.pre[0]
	set_angle(i, c.home)


## 카메라 i가 to를 보고 너비 w(m)를 화면에 담는 앵글 [yaw, pitch, fov]
func aim_at(i: int, to: Vector3, w: float) -> Array:
	var d := to - ((cams[i] as Dictionary).head as Node3D).position
	var flat := Vector2(d.x, d.z).length()
	var fov := rad_to_deg(2.0 * atan(w * 0.5 * 0.5625 / maxf(d.length(), 0.5)))
	return [atan2(-d.x, -d.z), atan2(d.y, flat), clampf(fov, 3.0, 64.0)]


func set_angle(i: int, a: Array) -> void:
	var c: Dictionary = cams[i]
	c.yaw = float(a[0])
	c.pitch = float(a[1])
	c.fov = float(a[2])
	_apply(i)


func angle(i: int) -> Array:
	var c: Dictionary = cams[i]
	return [c.yaw, c.pitch, c.fov]


func _apply(i: int) -> void:
	var c: Dictionary = cams[i]
	c.pitch = clampf(float(c.pitch), -1.1, 0.5)
	c.fov = clampf(float(c.fov), 3.0, 64.0)
	var b := Basis.from_euler(Vector3(float(c.pitch), float(c.yaw), 0.0))
	var h: Node3D = c.head
	h.basis = b
	var cam: Camera3D = c.cam
	cam.global_transform = Transform3D(b, O + h.position + b * (c.lens as Vector3))
	cam.fov = float(c.fov)


## 줌 배율 (가장 넓을 때가 1배)
func zoom_x(i: int) -> float:
	return tan(deg_to_rad(32.0)) / tan(deg_to_rad(float((cams[i] as Dictionary).fov) / 2.0))


func _mesh_of(make: Callable) -> Mesh:
	var t := Node3D.new()
	var was := Mk.recording
	Mk.recording = false
	make.call(t)
	var mi := Mk.merge(t)
	Mk.recording = was
	var m := mi.mesh
	t.free()
	return m


func _many(mesh: Mesh, xfs: Array) -> void:
	if mesh == null or xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## 객석 의자 하나를 앉는 자리로 (at: 의자 바닥, stand: 일어나면 설 곳). 의자 방석 위가 0.5
## xf: 접이식 객석이면 그 의자 자리 (방석이 접혔다 내려온다)
func _sit(at: Vector3, yaw: float, stand: Vector3, xf: Variant = null) -> void:
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	Floors.SEATS.append([O + at + Vector3(0, 0.51, 0) + fwd * 0.05, yaw, O + stand])
	if xf != null:
		_fold_q.append([Floors.SEATS.size() - 1, xf])


## 방석의 경첩 자리 (k: 1이면 다 접혀 올라감)
static func _hinge_xf(k: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(80.0) * k), FOLD_HINGE)


## 모아 둔 접이식 의자들의 방석을 한 묶음으로 (처음엔 다 접혀 있다)
func _many_fold() -> void:
	if _fold_q.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _cush_mesh
	mm.instance_count = _fold_q.size()
	for i in _fold_q.size():
		var q: Array = _fold_q[i]
		var xf: Transform3D = q[1]
		mm.set_instance_transform(i, xf * _hinge_xf(1.0))
		_fold[int(q[0])] = [mm, i, xf]
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_fold_q.clear()


## 누가 앉은 자리는 방석이 내려오고, 일어나면 천천히 올라간다 (나와 같이 노는 사람들)
func _tick_fold(dt: float) -> void:
	_fold_t -= dt
	if _fold_t <= 0.0:
		_fold_t = 0.2
		var on := {}
		var main := fl.get_parent()
		var sv: Variant = main.get("seat")
		if sv is int and _fold.has(sv):
			on[sv] = true
		var tg: Variant = main.get("together")
		if tg is Object:
			var av: Variant = (tg as Object).get("avatars")
			if av is Dictionary:
				for id: Variant in av:
					var n := (av as Dictionary)[id] as Node3D
					if n != null and n.visible and n.global_position.x > O.x - 16.0:
						var sk := _seat_near(n.global_position)
						if sk >= 0:
							on[sk] = true
		if shows != null:
			for k: Variant in shows.seated:
				on[k] = true
		_fold_on = on
		for k: Variant in on:
			if not _fold_a.has(k):
				_fold_a[k] = 1.0
	for k: Variant in _fold_a.keys():
		var to := 0.0 if _fold_on.has(k) else 1.0
		if float(_fold_a[k]) == to:
			if to >= 1.0:
				_fold_a.erase(k)
			continue
		var v := move_toward(float(_fold_a[k]), to, dt * 3.5)
		var f: Array = _fold[k]
		(f[0] as MultiMesh).set_instance_transform(int(f[1]), (f[2] as Transform3D) * _hinge_xf(v))
		if v >= 1.0 and to >= 1.0:
			_fold_a.erase(k)
		else:
			_fold_a[k] = v


## 1.24.1: 바로 방석을 내린다 (들어와 보니 이미 앉아 있는 손님)
func fold_snap(k: int) -> void:
	if not _fold.has(k):
		return
	_fold_a[k] = 0.0
	var f: Array = _fold[k]
	(f[0] as MultiMesh).set_instance_transform(int(f[1]), (f[2] as Transform3D) * _hinge_xf(0.0))


func _seat_near(p: Vector3) -> int:
	for k: Variant in _fold:
		var s: Vector3 = Floors.SEATS[int(k)][0]
		if absf(s.y - p.y) < 0.4 and absf(s.x - p.x) < 0.22 and absf(s.z - p.z) < 0.22:
			return int(k)
	return -1


## 객석 의자 하나 (앞이 -z, 바닥이 0): 뒤로 기운 등 쿠션, 나무 뒤판, 옆 기둥에 거는 쇠 받침과 경첩.
## 방석은 따로 (_cush_parts) 접혔다 내려온다. 몇백 개라 모서리는 적게 깎는다
func _seat_parts(t: Node3D) -> void:
	var red := Mk.fabric(Color("#8e1b26"))
	var shell := Mk.mat(Color("#3b2a20"), 0.45)
	var steel := Mk.mat(Color("#232427"), 0.4, 0.6)
	Mk.part(t, Mk.soft_mesh(Vector3(0.5, 0.56, 0.09), 0.035, 0.018, 2, 1), Vector3(0, 0.8, 0.18), red, Vector3(11, 0, 0))
	Mk.part(t, Mk.soft_mesh(Vector3(0.53, 0.62, 0.03), 0.012, 0.0, 2, 0), Vector3(0, 0.8, 0.24), shell, Vector3(11, 0, 0))
	for sx: float in [-0.258, 0.258]:
		Mk.part(t, _bm(Vector3(0.014, 0.24, 0.06)), Vector3(sx, 0.56, 0.2), steel, Vector3(11, 0, 0))
		Mk.part(t, _bm(Vector3(0.014, 0.07, 0.07)), Vector3(sx, FOLD_HINGE.y, FOLD_HINGE.z), steel)


## 접히는 방석 (경첩이 원점, 앞이 -z): 위는 천, 아래는 어두운 받침판
func _cush_parts(t: Node3D) -> void:
	Mk.part(t, Mk.soft_mesh(Vector3(0.5, 0.09, 0.44), 0.035, 0.015, 2, 1), Vector3(0, 0.05, -0.21), Mk.fabric(Color("#8e1b26")))
	Mk.part(t, _bm(Vector3(0.48, 0.028, 0.42)), Vector3(0, -0.004, -0.2), Mk.mat(Color("#2a1f1a"), 0.55))


## 의자 사이 팔걸이 · 옆판 (아래는 바닥에 박은 쇠 기둥과 발판)
func _arm_parts(t: Node3D) -> void:
	var steel := Mk.mat(Color("#232427"), 0.4, 0.6)
	Mk.part(t, Mk.soft_mesh(Vector3(0.045, 0.3, 0.44), 0.012, 0.0, 2, 0), Vector3(0, 0.47, -0.02), Mk.mat(Color("#2a2420"), 0.6))
	Mk.part(t, _bm(Vector3(0.05, 0.33, 0.14)), Vector3(0, 0.165, 0.06), steel)
	Mk.part(t, _bm(Vector3(0.1, 0.012, 0.24)), Vector3(0, 0.006, 0.06), steel)
	Mk.part(t, Mk.soft_mesh(Vector3(0.065, 0.035, 0.5), 0.015, 0.0, 2, 0), Vector3(0, 0.64, -0.04), Mk.mat(Color("#6b4a30"), 0.4))


## 유보석에 씌운 흰 덮개
func _cover_parts(t: Node3D) -> void:
	Mk.box(t, Vector3(0.54, 0.3, 0.15), Vector3(0, 0.99, 0.215), Mk.fabric(Color("#f1efe8")), Vector3(11, 0, 0))


# --- 짓기 -------------------------------------------------------------------------------------------

func build() -> void:
	Mk.load_fonts()
	position = O
	_seat_mesh = _mesh_of(_seat_parts)
	_arm_mesh = _mesh_of(_arm_parts)
	_cush_mesh = _mesh_of(_cush_parts)
	visible = false
	_info_m = _page(Vector2i(640, 360), _pg_info)
	_info_tex = _info_m.albedo_texture
	_mk_pgm()
	_lobby()
	_hall()
	_cameras()
	_src = [(cams[0].vp as SubViewport).get_texture(), (cams[1].vp as SubViewport).get_texture(), (cams[2].vp as SubViewport).get_texture(), _info_tex, null]
	_booth()
	_stage()
	_corridor()
	_small_hall()
	var bs := Back.new()
	bs.a = self
	bs.fl = fl
	add_child(bs)
	bs.build()
	_music = AudioStreamPlayer3D.new()
	var w: AudioStreamWAV = load("res://assets/audio/calm.wav")
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(w.get_length() * w.mix_rate)
	_music.stream = w
	_music.bus = "Music"
	_music.unit_size = 14.0
	_music.max_distance = 45.0
	_music.position = Vector3(0, 6.0, -3.6)
	add_child(_music)
	_route()
	_lights()
	_curtain_set()
	shows = Show.new()
	shows.a = self
	shows.fl = fl
	add_child(shows)
	shows.build()


## 문화회관 안에 들어오고 나갈 때 (main)
## 문화회관 안에 들어오고 나갈 때 (main)
func show_in(on: bool) -> void:
	if on and not visible:
		_fresh = true
		_cam_t = 0.0
	visible = on
	_pgm_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on and _music.playing:
		_music.stop()


func _process(dt: float) -> void:
	if not visible or cams.is_empty():
		return
	desk_t = maxf(0.0, desk_t - dt)
	ptz_t -= dt
	if ptz_t <= 0.0:
		ptz = Vector3.ZERO
	_tick_ptz(dt)
	_tick_switch(dt)
	_tick_lights(dt)
	_tick_curtain(dt)
	_tick_sound(dt)
	_tick_fold(dt)
	# 카메라 영상: 부조종실이나 콘솔에서는 셋 다, 밖에서는 로비 TV에 나가는 것만 1초에 다섯 번. 돌리는 중인 카메라는 매번
	var pl := fl.get_parent().get("player") as Node3D
	var near := pl != null and in_booth(pl.global_position)
	var open := desk_t > 0.0
	_cam_t -= dt
	_move_t = maxf(0.0, _move_t - dt)
	if _cam_t <= 0.0 or _fresh:
		_cam_t = 0.2
		var need: Array = []
		if _fresh or near or open:
			need = [0, 1, 2]
		elif aux == 0:
			need = [pgm, pvw] if mix > 0.0 else [pgm]
		_fresh = false
		for i: int in need:
			if i < cams.size():
				(cams[i].vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	elif open and _move_t > 0.0:
		(cams[sel_cam].vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	_live_t -= dt
	if (near or open) and _live_t <= 0.0:
		_live_t = 0.25
		for m: StandardMaterial3D in _live:
			(m.get_meta("cv") as Control).queue_redraw()
			(m.get_meta("vp") as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


# --- 부조종실 장비 -------------------------------------------------------------------------------------

## 스위처의 출력: PGM 소스 위에 PVW 소스를 mix만큼 겹치고, 검게 하기를 얹는다. 부조종실의 PGM 모니터와 로비 TV가 본다
func _mk_pgm() -> void:
	_pgm_vp = SubViewport.new()
	_pgm_vp.size = Vector2i(640, 360)
	_pgm_vp.disable_3d = true
	_pgm_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_pgm_vp)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(640, 360)
	_pgm_vp.add_child(bg)
	_pgm_a = _tex_rect()
	_pgm_b = _tex_rect()
	_pgm_k = ColorRect.new()
	_pgm_k.size = Vector2(640, 360)
	_pgm_k.color = Color(0, 0, 0, 0)
	_pgm_vp.add_child(_pgm_k)
	_pgm_m = _flat(_pgm_vp.get_texture())
	_pvw_m = _flat(null)
	_lobby_m = _flat(_pgm_vp.get_texture())


func _tex_rect() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = Vector2(640, 360)
	_pgm_vp.add_child(t)
	return t


static func _flat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	return m


## 소스 i의 화면 (검정이면 null)
func src_tex(i: int) -> Texture2D:
	return _src[i] if i >= 0 and i < _src.size() else null


func pgm_tex() -> Texture2D:
	return _pgm_vp.get_texture()


## 스위처 상태를 화면 · 탤리 · 콘솔 버튼에 옮긴다
func _route() -> void:
	_pgm_a.texture = src_tex(pgm)
	_pgm_b.texture = src_tex(pvw)
	_pgm_b.modulate = Color(1, 1, 1, mix)
	_pgm_k.color = Color(0, 0, 0, ftb)
	var pv := src_tex(pvw)
	_pvw_m.albedo_texture = pv
	_pvw_m.albedo_color = Color.WHITE if pv != null else Color.BLACK
	var lt: Texture2D = [_pgm_vp.get_texture(), _info_tex, null][aux]
	_lobby_m.albedo_texture = lt
	_lobby_m.albedo_color = Color.WHITE if lt != null else Color("#050506")
	for i in cams.size():
		_lamp(cams[i].tally, i == pgm or (mix > 0.0 and i == pvw), Color("#ff3b30"))
	for i in _keys.size():
		var row: Array = _keys[i]
		for s in row.size():
			_lamp(row[s], s == (pgm if i == 0 else pvw), Color("#ff4a3d") if i == 0 else Color("#3ddc6a"))
	if _tbar != null:
		_tbar.rotation_degrees.x = -28.0 + mix * 56.0


static func _lamp(m: StandardMaterial3D, on: bool, c: Color) -> void:
	m.albedo_color = c if on else Color("#3a3d42")
	m.emission_enabled = on
	m.emission = c
	m.emission_energy_multiplier = 2.0


static func _lamp_m() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	_lamp(m, false, Color.RED)
	return m


## PGM 줄 버튼: 그 소스를 바로 내보낸다
func cut_to(i: int) -> void:
	pgm = i
	mix = 0.0
	auto_on = false
	_route()


func preview(i: int) -> void:
	pvw = i
	_route()


## CUT: PGM과 PVW를 맞바꾼다
func cut() -> void:
	auto_on = false
	_finish()


## AUTO: 전환 시간 동안 PVW가 서서히 나간다
func auto() -> void:
	if pgm != pvw:
		auto_on = true


## T바 (0..1): 끝까지 밀면 전환이 끝난다 (끝났으면 true)
func tbar(v: float) -> bool:
	auto_on = false
	mix = clampf(v, 0.0, 1.0)
	if mix >= 0.995:
		_finish()
		return true
	_route()
	return false


func _finish() -> void:
	var p := pgm
	pgm = pvw
	pvw = p
	mix = 0.0
	auto_on = false
	_route()


func set_ftb() -> void:
	ftb_on = not ftb_on


func set_aux(k: int) -> void:
	aux = k
	_fresh = true
	_route()


func _tick_switch(dt: float) -> void:
	if auto_on:
		mix = minf(1.0, mix + dt / rate)
		if mix >= 1.0:
			_finish()
		else:
			_route()
	var want := 1.0 if ftb_on else 0.0
	if ftb != want:
		ftb = move_toward(ftb, want, dt / rate)
		_route()


## 카메라 고르기 · 누르고 있는 방향으로 돌리기 · 저장한 앵글로 천천히 가기
func pick_cam(i: int) -> void:
	sel_cam = i
	store = false
	_move_t = 0.3


func goto_home() -> void:
	var c: Dictionary = cams[sel_cam]
	c.to = c.home


func goto_preset(k: int) -> void:
	var c: Dictionary = cams[sel_cam]
	if store:
		(c.pre as Array)[k] = angle(sel_cam)
		store = false
		return
	c.to = (c.pre as Array)[k]


func _tick_ptz(dt: float) -> void:
	for i in cams.size():
		var c: Dictionary = cams[i]
		if i == sel_cam and ptz != Vector3.ZERO:
			c.erase("to")
			var sp: float = [0.22, 0.55, 1.2][ptz_speed] * clampf(float(c.fov) / 40.0, 0.1, 1.0)
			c.yaw = float(c.yaw) - ptz.x * sp * dt
			c.pitch = float(c.pitch) + ptz.y * sp * dt
			c.fov = float(c.fov) * exp(-ptz.z * [0.45, 0.9, 1.6][ptz_speed] * dt)
			_apply(i)
			_move_t = 0.3
		elif c.has("to"):
			var to: Array = c.to
			var k := 1.0 - exp(-3.5 * dt)
			c.yaw = lerp_angle(float(c.yaw), float(to[0]), k)
			c.pitch = lerpf(float(c.pitch), float(to[1]), k)
			c.fov = lerpf(float(c.fov), float(to[2]), k)
			if absf(angle_difference(float(c.yaw), float(to[0]))) < 0.002 and absf(float(c.pitch) - float(to[1])) < 0.002 and absf(float(c.fov) - float(to[2])) < 0.05:
				c.erase("to")
				set_angle(i, to)
			else:
				_apply(i)
			if i == sel_cam:
				_move_t = 0.3
			else:
				_fresh = true


## 조명: 페이더 하나를 바로, 큐는 정해진 시간 동안 천천히
func set_level(k: String, v: float) -> void:
	lv[k] = clampf(v, 0.0, 1.0)
	lv_to[k] = lv[k]
	_lights()


func go_cue(d: int) -> void:
	if d > 0:
		cue = 0 if cue >= CUES.size() - 1 else cue + 1
	else:
		cue = maxi(0, cue - 1)
	var q: Array = CUES[cue]
	var to: Dictionary = q[1]
	for k: String in to:
		lv_to[k] = float(to[k])
	fade = float(q[2]) if d > 0 else 1.0
	bo = false
	_lights()


func set_bo() -> void:
	bo = not bo
	_lights()


func set_cyc(i: int) -> void:
	cyc_col = i
	var cs: Array = CYC_COLS[i][1]
	_cyc_g.colors = PackedColorArray([Color(str(cs[0])), Color(str(cs[1])), Color(str(cs[2]))])


func set_pin(i: int) -> void:
	pin_at = i


func _tick_lights(dt: float) -> void:
	var moved := false
	for k: String in LV_KEYS:
		var a := float(lv[k])
		var b := float(lv_to[k])
		if a != b:
			lv[k] = move_toward(a, b, dt / maxf(fade, 0.05))
			moved = true
	var want: Vector3 = PIN_AT[pin_at][1]
	if _pin_pos != want:
		_pin_pos = _pin_pos.move_toward(want, dt * 3.0)
		moved = true
	if moved:
		_lights()


func _lights() -> void:
	var h := float(lv.house)
	for l: Array in _house:
		(l[0] as Light3D).light_energy = float(l[1]) * h
		(l[0] as Light3D).visible = h > 0.005
	_dim(_glow_h, h)
	var g := 0.0 if bo else float(lv.gm)
	var f := float(lv.front) * g
	for l: Array in _front:
		(l[0] as Light3D).light_energy = float(l[1]) * f
		(l[0] as Light3D).visible = f > 0.005
	_dim(_glow_f, f)
	var s := float(lv.stage) * g
	for l: Array in _stage_l:
		(l[0] as Light3D).light_energy = float(l[1]) * s
		(l[0] as Light3D).visible = s > 0.005
	_dim(_glow_s, s)
	var p := float(lv.pin) * g
	_pin.light_energy = 40.0 * p
	_pin.visible = p > 0.005
	_pin.look_at(O + _pin_pos, Vector3.UP)
	var c := float(lv.cyc) * g
	_cyc_m.albedo_color = Color(c, c, c)


## 주 막: 양쪽에서 가운데로 닫히고 열린다 (끝까지 6초)
func curtain_go(to: float) -> void:
	if curtain_to != to:
		Sfx.play("rustle", -8.0, 0.6)
	curtain_to = to


func _tick_curtain(dt: float) -> void:
	if curtain != curtain_to:
		curtain = move_toward(curtain, curtain_to, dt / 6.0)
		_curtain_set()
		if curtain == curtain_to:
			Sfx.play("clunk", -16.0, 0.7)


func _curtain_set() -> void:
	var t := ease(curtain, -1.8)
	for lf: Node3D in _leaves:
		lf.scale = Vector3(lerpf(1.15, 7.1, t), 7.6, lerpf(0.22, 0.07, t))


func set_air(on: bool) -> void:
	on_air = on
	for n: Object in _air_m:
		if n is StandardMaterial3D:
			_lamp(n as StandardMaterial3D, on, Color("#e0262f"))
		elif n is Label3D:
			(n as Label3D).modulate = Color.WHITE if on else Color(1, 1, 1, 0.35)


## 음향: 채널마다 크기와 켜짐, 메인 출력이 곱해진다
func gain(k: String) -> float:
	if not ch_on[k] or not ch_on.main:
		return 0.0
	return float(ch[k]) * float(ch.main)


## 콘솔의 소리 크기 표시 (0..1)
func meter(k: String) -> float:
	var t := Time.get_ticks_msec() / 1000.0
	match k:
		"ann":
			return (0.5 + 0.35 * absf(sin(t * 9.0)) * absf(sin(t * 2.3))) * gain("ann") / maxf(float(ch.main), 0.01) if ann >= 0 and _fx_t <= 0.0 else 0.0
		"bgm":
			return (0.45 + 0.25 * absf(sin(t * 3.1)) + 0.08 * sin(t * 11.0)) * gain("bgm") / maxf(float(ch.main), 0.01) if bgm_on else 0.0
		"fx":
			return _fx_t / 1.6 * gain("fx") / maxf(float(ch.main), 0.01)
	var m := 0.0
	for c: String in ["ann", "bgm", "fx"]:
		m = maxf(m, meter(c))
	return m * float(ch.main) if ch_on.main else 0.0


func play_bgm(on: bool) -> void:
	bgm_on = on


## 배경 음악이 어디까지 나왔는지와 길이 (초)
func bgm_pos() -> Vector2:
	return Vector2(_music.get_playback_position() if _music.playing else 0.0, _music.stream.get_length())


func _tick_sound(dt: float) -> void:
	_fx_t = maxf(0.0, _fx_t - dt)
	for c: Array in _caps:
		(c[0] as Node3D).position.z = 0.14 + (0.5 - float(ch[c[1]])) * 0.16
	_music.volume_db = linear_to_db(maxf(gain("bgm"), 0.0001)) - 3.0
	if bgm_on and not _music.playing:
		_music.play()
	elif not bgm_on and _music.playing:
		_music.stop()


## 안내 방송: 띵동 뒤에 말하고 (문화회관 안에 있으면 들리고 글로도 뜬다), 끝나면 댕동
func announce(i: int) -> void:
	_ann_n += 1
	var n := _ann_n
	var m := fl.get_parent()
	ann = i
	_fx_t = 1.6
	if visible and gain("fx") > 0.01:
		Sfx.play("pa_in", linear_to_db(gain("fx")))
	await get_tree().create_timer(1.6).timeout
	if n != _ann_n:
		return
	var line := str(ANN[i][1])
	var est := 1.0 + line.length() * 0.17
	if visible and gain("ann") > 0.01:
		m.hud.toast_msg("[문화회관 안내 방송] " + line, est + 2.0)
		if m.get("comms") != null:
			est = maxf(est, float(m.comms._tts(line, gain("ann"))))
	await get_tree().create_timer(est + 0.4).timeout
	if n != _ann_n:
		return
	_fx_t = 1.6
	if visible and gain("fx") > 0.01:
		Sfx.play("pa_out", linear_to_db(gain("fx")) - 4.0)
	ann = -1


func ann_stop() -> void:
	if ann < 0:
		return
	_ann_n += 1
	ann = -1
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()


# --- 로비 -------------------------------------------------------------------------------------------

func _lobby() -> void:
	var r := _room()
	var stone := Mk.tex_mat(Mk.tiles(Color("#e4ded3"), Color("#ddd6ca"), Color("#beb6a9")), 0.35, Vector3(10, 4, 1))
	var plaster := Mk.mat(Color("#ece6dc"), 0.85)
	var walnut := Mk.mat(Color("#4a3426"), 0.55)
	var oak := Mk.mat(Color("#b98a5e"), 0.5)
	var steel := Mk.mat(Color("#2b2e33"), 0.45, 0.5)
	var chrome := Mk.chrome()
	var gl := Mk.glass(Color(0.75, 0.85, 0.92, 0.18))
	var ink := Color("#f3ece0")
	# 바닥, 천장
	_span(r, -10.0, 10.0, L - 0.1, L, 16.45, 24.0, stone)
	_span(r, -10.3, 10.3, CEIL, CEIL + 0.2, 16.2, 24.3, Mk.mat(Color("#e9e4db"), 0.9))
	# 벽: 남쪽(유리 출입문), 동쪽(소강당 복도 문), 서쪽, 북쪽(대강당 벽: 1층 문 둘, 2층 문 둘, 부조종실 문)
	_holed(r, "x", 24.0, 24.3, -10.3, 10.3, L, CEIL, [[-2.0, 2.0, L, L + 3.0]], plaster)
	_holed(r, "z", 10.0, 10.3, 16.45, 24.0, L, CEIL, [[18.0, 19.6, L, L + 2.4]], plaster)
	_span(r, -10.3, -10.0, L, CEIL, 16.45, 24.0, plaster, true)
	var doors := [[-6.4, -4.6, L, L + 2.4], [4.6, 6.4, L, L + 2.4], [-6.4, -4.6, M, M + 2.4], [4.6, 6.4, M, M + 2.4], [-0.5, 0.5, M, M + 2.3]]
	_holed(r, "x", 16.2, 16.45, -10.0, 10.0, 0.0, CEIL, doors, walnut)
	# 로비 쪽 벽에 밝은 나무 띠 (1층 문 높이까지)
	for b: Array in [[-10.0, -6.55], [-4.45, 4.45], [6.55, 10.0]]:
		_span(r, float(b[0]), float(b[1]), L, L + 0.12, 16.45, 16.5, oak)
		_span(r, float(b[0]), float(b[1]), L + 2.55, L + 2.62, 16.45, 16.49, oak)
	for b: Array in [[-10.0, -6.55], [-4.45, 4.45], [6.55, 10.0]]:
		var b0 := float(b[0])
		var b1 := float(b[1])
		_span(r, b0, b1, L + 0.12, L + 2.55, 16.45, 16.47, oak)
		var sx := b0 + 0.3
		while sx < b1 - 0.1:
			_span(r, sx - 0.01, sx + 0.01, L + 0.12, L + 2.55, 16.47, 16.475, walnut)
			sx += 0.3
	for w: Array in [[-10.0, -10.0, 16.45, 24.0], [10.0, 10.0, 16.45, 18.0], [10.0, 10.0, 19.6, 24.0]]:
		var wx := float(w[0])
		var d := 0.03 if wx < 0.0 else -0.03
		_span(r, minf(wx, wx + d), maxf(wx, wx + d), L + 2.55, L + 2.62, float(w[2]), float(w[3]), oak)
	for w: Array in [[-10.0, -2.1], [2.1, 10.0]]:
		_span(r, float(w[0]), float(w[1]), L + 2.55, L + 2.62, 23.97, 24.0, oak)
	for bn: Array in [[-6.8, Color("#16285e"), "겨울 음악회", "대강당 · 12월"], [6.8, Color("#8c1622"), "골목 영화제", "소강당 · 토요일"]]:
		var bx := float(bn[0])
		_span(r, bx - 0.75, bx + 0.75, 6.2, 10.2, 21.98, 22.02, Mk.fabric(bn[1]))
		Mk.cyl(r, 0.02, 1.7, Vector3(bx, 10.22, 22.0), Mk.mat(Color("#2b2e33"), 0.45, 0.5), Vector3(0, 0, 90), -1.0, 8)
		for s: float in [-1.0, 1.0]:
			var lz := 22.0 + s * 0.025
			var yw := 0.0 if s > 0.0 else 180.0
			_lbl(r, str(bn[2]).replace(" ", "\n"), Vector3(bx, 8.6, lz), 1.1, 2.2, Color("#f3ece0"), yw)
			_lbl(r, str(bn[3]), Vector3(bx, 6.75, lz), 1.1, 0.16, Color("#e8c37a"), yw)
		Mk.cyl(r, 0.003, CEIL - 10.22, Vector3(bx - 0.7, (CEIL + 10.22) / 2.0, 22.0), Mk.mat(Color("#2b2e33"), 0.45, 0.5), Vector3.ZERO, -1.0, 4)
		Mk.cyl(r, 0.003, CEIL - 10.22, Vector3(bx + 0.7, (CEIL + 10.22) / 2.0, 22.0), Mk.mat(Color("#2b2e33"), 0.45, 0.5), Vector3.ZERO, -1.0, 4)
	_span(r, -1.8, 1.8, L, L + 0.008, 22.2, 23.9, Mk.mat(Color("#3a2f2a"), 1.0))
	# 문틀과 활짝 열어 대강당 쪽 벽에 붙인 문짝
	for d: Array in doors:
		var x0 := float(d[0])
		var x1 := float(d[1])
		var y0 := float(d[2])
		var y1 := float(d[3])
		for x: float in [x0 - 0.04, x1 + 0.04]:
			_span(r, x - 0.04, x + 0.04, y0, y1 + 0.08, 16.15, 16.5, oak)
		_span(r, x0 - 0.08, x1 + 0.08, y1, y1 + 0.08, 16.15, 16.5, oak)
		var leaves: Array = [[x0 - 0.92, x0 - 0.1], [x1 + 0.1, x1 + 0.92]] if x1 - x0 > 1.2 else [[x1 + 0.1, x1 + 1.05]]
		for lf: Array in leaves:
			_span(r, float(lf[0]), float(lf[1]), y0 + 0.01, y1 - 0.04, 16.1, 16.15, Mk.mat(Color("#6b4a32"), 0.5))
			_span(r, float(lf[0]) + 0.25, float(lf[1]) - 0.25, y0 + 1.4, y0 + 1.75, 16.095, 16.1, gl)
	# 2층 복도: 바닥판, 아래 천장의 등, 유리 난간
	_span(r, -10.0, 10.0, M - 0.35, M, 16.45, 17.8, walnut)
	_span(r, -10.0, 10.0, M - 0.01, M + 0.002, 16.45, 17.8, stone)
	for x: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		Mk.cyl(r, 0.09, 0.01, Vector3(x, M - 0.356, 17.1), Mk.glow(Color("#fff2dc"), 2.2), Vector3.ZERO, -1.0, 20)
	_span(r, SX.y, 10.0, M, M + 1.0, 17.76, 17.78, gl)
	_span(r, SX.y, 10.0, M + 1.0, M + 1.06, 17.72, 17.82, oak)
	_span(r, SX.y, 10.0, M - 0.06, M + 0.04, 17.74, 17.8, steel)
	_blk(Vector3(10.0 - SX.y, 1.1, 0.1), Vector3((SX.y + 10.0) / 2.0, M + 0.55, 17.77))
	# 계단: 서쪽 벽을 따라 2층으로 (단마다 앞 모서리에 어두운 띠)
	var run := (SZ.x - SZ.y) / 20.0
	var rise := (M - L) / 20.0
	for i in range(1, 21):
		var z1 := SZ.x - (i - 1) * run
		var z0 := SZ.x - i * run
		_span(r, SX.x, SX.y, L, L + i * rise, z0, z1, stone)
		_span(r, SX.x, SX.y, L + i * rise - 0.02, L + i * rise + 0.004, z1 - 0.05, z1, Mk.mat(Color("#3a3a3a"), 0.7))
	var ang := rad_to_deg(atan((M - L) / (SZ.x - SZ.y)))
	var slope := Vector2(SZ.x - SZ.y, M - L).length()
	var mid := Vector3(SX.y - 0.03, (L + M) / 2.0 + 0.55, (SZ.x + SZ.y) / 2.0)
	Mk.box(r, Vector3(0.02, 0.95, slope), mid, gl, Vector3(ang, 0, 0))
	Mk.tube(r, [Vector3(SX.y - 0.03, L + 1.05, SZ.x + 0.1), Vector3(SX.y - 0.03, M + 1.05, SZ.y)], 0.03, oak)
	Mk.tube(r, [Vector3(-9.95, L + 0.95, SZ.x), Vector3(-9.95, M + 0.95, SZ.y - 0.3)], 0.025, chrome)
	_blk(Vector3(0.12, M + 1.2 - L, 5.2), Vector3(SX.y + 0.03, (L + M + 1.2) / 2.0, 20.4))
	# 출입문: 유리문 넷, 밀대, 바깥 바람막이 방과 그 너머 밤거리
	for k in 5:
		_span(r, -2.0 + k - 0.03, -2.0 + k + 0.03, L, L + 3.0, 24.08, 24.18, steel)
	_span(r, -2.0, 2.0, L + 2.35, L + 2.43, 24.08, 24.18, steel)
	_span(r, -2.0, 2.0, L, L + 3.0, 24.12, 24.14, gl)
	for k in 4:
		Mk.cyl(r, 0.018, 0.7, Vector3(-1.5 + k, L + 1.05, 24.04), chrome, Vector3(0, 0, 90), -1.0, 10)
	_blk(Vector3(4.0, 3.0, 0.2), Vector3(0, L + 1.5, 24.15))
	fl._usable("aud_out", Vector3(3.8, 2.4, 0.12), O + Vector3(0, L + 1.2, 23.92))
	_span(r, -2.4, 2.4, L - 0.1, L, 24.3, 26.0, Mk.mat(Color("#5a5652"), 0.8))
	_span(r, -2.4, 2.4, L + 3.0, L + 3.1, 24.3, 26.0, Mk.mat(Color("#d8d2c8"), 0.9))
	_span(r, -2.5, -2.4, L, L + 3.1, 24.3, 26.0, plaster)
	_span(r, 2.4, 2.5, L, L + 3.1, 24.3, 26.0, plaster)
	_span(r, -1.6, 1.6, L, L + 0.01, 24.5, 25.6, Mk.mat(Color("#2d2b29"), 1.0))
	_span(r, -1.2, 1.2, L + 3.0 - 0.02, L + 3.0, 24.8, 25.5, Mk.glow(Color("#fff1d8"), 1.4))
	for k in 3:
		_span(r, -1.5 + k * 1.5 - 0.03, -1.5 + k * 1.5 + 0.03, L, L + 3.0, 25.95, 26.0, steel)
	_span(r, -2.4, 2.4, L, L + 3.0, 25.97, 25.98, gl)
	var night := StandardMaterial3D.new()
	night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.colors = PackedColorArray([Color("#0b1020"), Color("#1c2233"), Color("#3a3630")])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	night.albedo_texture = gt
	_screen(r, Vector2(6.0, 4.0), Vector3(0, L + 1.6, 26.6), night, 180.0)
	for k in 3:
		Mk.sph(r, 0.06, Vector3(-2.2 + k * 2.3, L + 2.6 - k * 0.15, 26.55), Mk.glow(Color("#ffd9a0"), 3.0), Vector3.ONE, 10)
	# 안내 데스크와 뒤 벽의 "안내", 오늘의 공연 화면
	_span(r, 4.6, 8.6, L, L + 1.05, 22.6, 22.68, oak)
	_span(r, 4.6, 8.6, L, L + 1.05, 23.3, 23.38, walnut)
	_span(r, 4.55, 8.65, L + 1.05, L + 1.1, 22.55, 23.4, Mk.mat(Color("#2f2d2b"), 0.3))
	_span(r, 4.6, 8.6, L + 0.08, L + 0.11, 22.56, 22.6, Mk.glow(Color("#ffe0b0"), 1.2))
	_blk(Vector3(4.0, 1.1, 0.8), Vector3(6.6, L + 0.55, 23.0))
	Mk.box(r, Vector3(0.42, 0.28, 0.03), Vector3(5.4, L + 1.32, 23.0), Mk.mat(Color("#141518"), 0.4), Vector3(-12, 180, 0))
	Mk.box(r, Vector3(0.36, 0.16, 0.28), Vector3(7.6, L + 1.19, 23.0), Mk.mat(Color("#c9c4ba"), 0.6))
	for k in 4:
		Mk.box(r, Vector3(0.1, 0.16, 0.01), Vector3(7.47 + k * 0.09, L + 1.3, 23.0), Mk.mat([Color("#2a4a8a"), Color("#c8323d"), Color("#2f7a4a"), Color("#e0a030")][k], 0.7), Vector3(-10, 0, 0))
	_span(r, 5.1, 8.1, L + 2.15, L + 2.75, 23.96, 24.0, walnut)
	_lbl(r, "안내", Vector3(6.6, L + 2.45, 23.955), 2.4, 0.36, ink, 180.0)
	# 로비 TV: 부조종실 스위처가 내보내는 화면 (콘솔의 로비 TV 줄에서 고른다)
	_span(r, -6.6, -3.4, L + 1.7, L + 3.5, 23.94, 24.0, Mk.mat(Color("#121316"), 0.4))
	_screen(r, Vector2(3.1, 1.74), Vector3(-5.0, L + 2.6, 23.935), _lobby_m, 180.0)
	# 동쪽 벽의 포스터 셋 (빛나는 틀)
	var posters := [_page(Vector2i(500, 700), _pg_concert), _page(Vector2i(500, 700), _pg_film), _page(Vector2i(500, 700), _pg_puppet)]
	for k in 3:
		var z := 20.6 + k * 1.3
		_span(r, 9.93, 10.0, L + 0.95, L + 2.45, z - 0.55, z + 0.55, Mk.glow(Color("#f6f1e6"), 0.8))
		_screen(r, Vector2(1.0, 1.4), Vector3(9.925, L + 1.7, z), posters[k], -90.0)
	# 긴 의자 둘, 큰 화분 둘
	for sx: float in [-3.0, 3.0]:
		_span(r, sx - 1.2, sx + 1.2, L + 0.4, L + 0.46, 19.95, 20.55, oak)
		for ex: float in [-1.0, 1.0]:
			_span(r, sx + ex - 0.04, sx + ex + 0.04, L, L + 0.4, 20.0, 20.5, steel)
		_blk(Vector3(2.4, 0.5, 0.6), Vector3(sx, L + 0.25, 20.25))
	for sx: float in [-3.1, 3.1]:
		Mk.cyl(r, 0.3, 0.6, Vector3(sx, L + 0.3, 23.35), Mk.mat(Color("#3a3835"), 0.6), Vector3.ZERO, 0.24, 24)
		for k in 5:
			Mk.sph(r, 0.34 - k * 0.04, Vector3(sx + sin(k * 2.1) * 0.12, L + 0.85 + k * 0.28, 23.35 + cos(k * 2.1) * 0.1), Mk.mat(Color("#2f5a32").lightened(k * 0.04), 0.8), Vector3(1, 0.8, 1), 14)
		_blk(Vector3(0.62, 1.0, 0.62), Vector3(sx, L + 0.5, 23.35))
	# 둥근 펜던트 등 셋과 줄
	for k in 3:
		var at := Vector3(-5.0 + k * 5.0, 8.7, 20.6)
		Mk.part(r, Annex.ring_mesh(1.0, 1.0, 0.09, 0.07), at, Mk.glow(Color("#fff0d6"), 1.6))
		for a in 3:
			var d := Vector3(sin(a * TAU / 3.0), 0, cos(a * TAU / 3.0)) * 0.95
			Mk.cyl(r, 0.004, CEIL - at.y, at + d + Vector3(0, (CEIL - at.y) / 2.0, 0), steel, Vector3.ZERO, -1.0, 4)
	# 큰 이름과 문 위의 안내판
	_lbl(r, "골목 문화회관", Vector3(0, 10.0, 16.47), 7.6, 0.72, ink)
	for s: Array in [[-5.5, L, "대강당 1층", "가 · 나 · 다"], [5.5, L, "대강당 1층", "다 · 라 · 마"], [-5.5, M, "대강당 2층", "바 · 사 · 아"], [5.5, M, "대강당 2층", "아 · 자 · 차"]]:
		var x := float(s[0])
		var y := float(s[1])
		_span(r, x - 0.9, x + 0.9, y + 2.62, y + 3.12, 16.45, 16.5, Mk.mat(Color("#1d1e21"), 0.4))
		_lbl(r, str(s[2]), Vector3(x - 0.3, y + 2.87, 16.505), 0.95, 0.24, ink)
		_lbl(r, str(s[3]), Vector3(x + 0.5, y + 2.87, 16.505), 0.6, 0.17, Color("#e8c37a"))
		var am := _lamp_m()
		_air_m.append(am)
		var ax := x + (1.35 if x > 0.0 else -1.35)
		_span(self, ax - 0.38, ax + 0.38, y + 2.7, y + 3.04, 16.45, 16.5, am)
		_air_m.append(_lbl(self, "공연 중", Vector3(ax, y + 2.87, 16.505), 0.6, 0.17, Color.WHITE))
	_span(r, -0.7, 0.7, M + 2.45, M + 2.85, 16.45, 16.5, Mk.mat(Color("#1d1e21"), 0.4))
	_lbl(r, "부조종실", Vector3(0, M + 2.65, 16.505), 1.1, 0.24, ink)
	_span(r, 9.95, 10.0, L + 2.5, L + 2.9, 18.0, 19.6, Mk.mat(Color("#1d1e21"), 0.4))
	_lbl(r, "소강당  →", Vector3(9.945, L + 2.7, 18.8), 1.3, 0.24, ink, -90.0)
	Mk.merge(r)
	_om(Vector3(-4.0, 8.0, 20.6), 10.0, 1.1)
	_om(Vector3(4.5, 8.0, 20.6), 10.0, 1.1)


# --- 대강당 -----------------------------------------------------------------------------------------

func _hall() -> void:
	var r := _room()
	var carpet := Mk.tex_mat(Mk.tiles(Color("#5c2a2d"), Color("#592a2c"), Color("#4f2427")), 0.95, Vector3(30, 2, 1))
	var dark := Mk.mat(Color("#231f1d"), 0.9)
	var walnut := Mk.mat(Color("#4a3426"), 0.55)
	var wood_a := Mk.mat(Color("#8e5d3b"), 0.5)
	var wood_b := Mk.mat(Color("#a06a43"), 0.5)
	var steel := Mk.mat(Color("#2b2e33"), 0.45, 0.5)
	var brass := Mk.mat(Color("#a88a5a"), 0.35, 0.6)
	var ink := Color("#f3ece0")
	# 바닥: 앞 통로부터 맨 뒤 통로까지, 줄마다 한 단씩
	_span(r, -10.0, 10.0, -0.1, 0.0, APRON, 16.2, carpet)
	for k in range(1, RN):
		_span(r, -10.0, 10.0, 0.0, k * RH, R0 + k * RD, R0 + (k + 1) * RD, carpet)
	_span(r, -10.0, 10.0, 0.0, L, R0 + RN * RD, 16.2, carpet)
	# 옆 벽: 아래는 어두운 벽, 위는 나무판, 벽등 (객석 등과 함께 밝기가 바뀐다)
	var sconce := _gm(Color("#ffdcae"), 2.0, _glow_h)
	var down := _gm(Color("#fff0d8"), 2.2, _glow_h)
	for sx: float in [-1.0, 1.0]:
		var wx := 10.15 * sx
		_holed(r, "z", wx - 0.15, wx + 0.15, -12.3, 16.2, 0.0, CEIL, [[-10.55, -9.45, STAGE, STAGE + 2.25]], dark)
		var n := 0
		var z := APRON
		while z < 16.0:
			var x := 9.98 * sx
			_span(r, x - 0.02, x + 0.02, 2.6, 9.6, z + 0.03, minf(z + 1.57, 16.17), wood_a if n % 2 == 0 else wood_b)
			if n % 2 == 1 and z < 5.5:
				_span(r, x - 0.06 * sx - 0.04, x - 0.06 * sx + 0.04, 3.9, 4.25, z + 0.7, z + 0.88, sconce)
			n += 1
			z += 1.6
		_span(r, 9.96 * sx - 0.04, 9.96 * sx + 0.04, 2.5, 2.6, APRON, 16.2, walnut)
		# 무대 옆 비상구 문과 초록 표시
		_span(r, 9.97 * sx - 0.03, 9.97 * sx + 0.03, 0.0, 2.2, -2.6, -1.6, Mk.mat(Color("#5d4636"), 0.5))
		_span(r, 9.95 * sx - 0.02, 9.95 * sx + 0.02, 2.35, 2.6, -2.45, -1.75, Mk.glow(Color("#2fa35a"), 1.6))
		_lbl(r, "비상구", Vector3(9.93 * sx, 2.475, -2.1), 0.5, 0.14, Color.WHITE, -90.0 * sx)
	# 무대 뒤 벽과 천장, 음향판, 조명 다리
	_span(r, -10.3, 10.3, 0.0, CEIL, -12.3, -12.0, dark, true)
	_span(r, -10.3, 10.3, CEIL, CEIL + 0.2, -12.3, 16.2, Mk.mat(Color("#1e1b19"), 0.95))
	for k in 4:
		var cz := 1.0 + k * 4.0
		Mk.box(r, Vector3(15.0, 0.1, 3.0), Vector3(0, 10.25, cz), wood_b, Vector3(6, 0, 0))
		for x: float in [-5.0, -1.7, 1.7, 5.0]:
			Mk.cyl(r, 0.09, 0.012, Vector3(x, 10.19 - 0.0, cz), down, Vector3(6, 0, 0), -1.0, 20)
	_span(r, -8.0, 8.0, 9.9, 10.5, -2.4, -1.6, Mk.mat(Color("#141414"), 0.7))
	var foh := _gm(Color("#fff2d6"), 1.8, _glow_f)
	for k in 9:
		var lx := -6.4 + k * 1.6
		var lamp := Mk.cyl(r, 0.11, 0.34, Vector3(lx, 9.75, -2.0), Mk.mat(Color("#1a1a1a"), 0.5, 0.3), Vector3(-55, 0, 0), -1.0, 14)
		lamp.rotation_degrees = Vector3(-55, 0, 0)
		Mk.cyl(r, 0.085, 0.01, Vector3(lx, 9.65, -2.12), foh, Vector3(-55, 0, 0), -1.0, 14)
	# 1층: 구역마다 앞판(구역 이름)과 맨 뒤 칸막이(구역 이름), 통로 쪽 발밑 등
	for i in 5:
		var x0 := sec_x0(i)
		var cx := x0 + SEC_W / 2.0
		_span(r, x0, x0 + SEC_W, 0.0, 0.7, -0.96, -0.9, walnut)
		_span(r, x0, x0 + SEC_W, 0.7, 0.74, -0.98, -0.88, brass)
		_lbl(r, SECT1[i] + " 구역", Vector3(cx, 0.42, -0.965), 1.1, 0.2, ink, 180.0)
		var yb := L
		_span(r, x0, x0 + SEC_W, yb, yb + 0.9, R0 + RN * RD, R0 + RN * RD + 0.06, walnut)
		_span(r, x0, x0 + SEC_W, yb + 0.9, yb + 0.94, R0 + RN * RD - 0.02, R0 + RN * RD + 0.08, brass)
		_lbl(r, SECT1[i] + " 구역", Vector3(cx, yb + 0.55, R0 + RN * RD + 0.065), 1.1, 0.24, ink)
		for k in RN:
			for ex: float in [x0, x0 + SEC_W]:
				var side := -1.0 if ex == x0 else 1.0
				_span(r, ex + side * 0.025, ex + side * 0.03, k * RH + 0.12, k * RH + 0.18, R0 + (k + 1) * RD - 0.41, R0 + (k + 1) * RD - 0.31, Mk.glow(Color("#ffc46e"), 1.4))
	# 유보석 안내 (다 구역 10 · 11번째 줄)
	for k: int in [9, 10]:
		var y := k * RH
		var zc := R0 + (k + 1) * RD - 0.42
		Mk.box(r, Vector3(0.26, 0.14, 0.02), Vector3(0, y + 0.6, zc - 0.12), Mk.mat(Color("#fbfaf6"), 0.4), Vector3(-15, 0, 0))
		var yb2 := _lbl(r, "유보석", Vector3(0, y + 0.6, zc - 0.135), 0.2, 0.07, Color("#8a1d26"), 180.0)
		yb2.rotation_degrees.x = 15.0
	# 1층 의자 · 발코니 의자 (한꺼번에 그린다)
	var seats: Array = []
	var arms: Array = []
	var covers: Array = []
	for k in RN:
		var y := k * RH
		var zc := R0 + (k + 1) * RD - 0.42
		for i in 5:
			var x0 := sec_x0(i)
			for s in 5:
				var at := Vector3(x0 + (s + 0.5) * SEAT_W, y, zc)
				seats.append(Transform3D(Basis.IDENTITY, at))
				_sit(at, 0.0, Vector3(x0 - AISLE / 2.0 if s < 2 or (s == 2 and i > 2) else x0 + SEC_W + AISLE / 2.0, y, zc), Transform3D(Basis.IDENTITY, at))
				if i == 2 and (k == 9 or k == 10) and s != 2:
					covers.append(Transform3D(Basis.IDENTITY, at))
					_reserved[Floors.SEATS.size() - 1] = true
			for s in 6:
				arms.append(Transform3D(Basis.IDENTITY, Vector3(x0 + s * SEAT_W, y, zc)))
	for j in BN:
		var y := M - (BN - j) * BH
		var zc := BF + (j + 1) * RD - 0.42
		for i in 5:
			var x0 := sec_x0(i)
			for s in 5:
				var at := Vector3(x0 + (s + 0.5) * SEAT_W, y, zc)
				seats.append(Transform3D(Basis.IDENTITY, at))
				_sit(at, 0.0, Vector3(x0 - AISLE / 2.0 if s < 2 or (s == 2 and i > 2) else x0 + SEC_W + AISLE / 2.0, y, zc), Transform3D(Basis.IDENTITY, at))
			for s in 6:
				arms.append(Transform3D(Basis.IDENTITY, Vector3(x0 + s * SEAT_W, y, zc)))
	_many(_seat_mesh, seats)
	_many_fold()
	_many(_arm_mesh, arms)
	_many(_mesh_of(_cover_parts), covers)
	# 구역마다 의자 줄 전체를 막는 비스듬한 상자 (통로만 걸어 다닌다)
	var a1 := atan(RH / RD)
	var len1 := RN * RD - 0.02
	var a2 := atan(BH / RD)
	var len2 := BN * RD - 0.15
	for i in 5:
		var cx := sec_x0(i) + SEC_W / 2.0
		var zc := R0 + 0.02 + len1 / 2.0
		_tblk(Vector3(SEC_W - 0.06, 1.1, len1 / cos(a1)), Vector3(cx, (zc - R0) / RD * RH - RH * 0.5 + 0.55 / cos(a1), zc), Vector3(-rad_to_deg(a1), 0, 0))
		var zb := BF + 0.15 + len2 / 2.0
		_tblk(Vector3(SEC_W - 0.06, 1.1, len2 / cos(a2)), Vector3(cx, (M - BN * BH) + (zb - BF) / RD * BH - BH * 0.5 + 0.55 / cos(a2), zb), Vector3(-rad_to_deg(a2), 0, 0))
	# 발코니: 줄마다 단, 맨 뒤 통로, 비스듬한 아래 천장과 등, 앞 난간(구역 이름 · 조명), 뒤 칸막이
	for j in BN:
		var y := M - (BN - j) * BH
		_span(r, -10.0, 10.0, y - 0.4, y, BF + j * RD, BF + (j + 1) * RD, carpet)
	_span(r, -10.0, 10.0, M - 0.4, M, B0, 16.2, carpet)
	var sa := rad_to_deg(atan(1.8 / (B0 - BF)))
	Mk.box(r, Vector3(20.0, 0.06, Vector2(B0 - BF, 1.8).length()), Vector3(0, 5.05 - 0.03, (BF + B0) / 2.0), Mk.mat(Color("#2f2a27"), 0.9), Vector3(-sa, 0, 0))
	_span(r, -10.0, 10.0, M - 0.46, M - 0.4, B0, 16.2, Mk.mat(Color("#2f2a27"), 0.9))
	_span(r, -10.0, 10.0, 5.92, M - 0.4, B0 - 0.03, B0, Mk.mat(Color("#2f2a27"), 0.9))
	for x: float in [-7.5, -2.5, 2.5, 7.5]:
		for z: float in [8.0, 10.5]:
			Mk.cyl(r, 0.08, 0.01, Vector3(x, 4.15 + (z - BF) * 1.8 / (B0 - BF) - 0.04, z), down, Vector3(-sa, 0, 0), -1.0, 18)
		Mk.cyl(r, 0.08, 0.01, Vector3(x, M - 0.465, 14.6), down, Vector3.ZERO, -1.0, 18)
	var yf := M - BN * BH
	_span(r, -10.0, 10.0, yf, yf + 1.0, BF - 0.12, BF, walnut)
	_span(r, -10.0, 10.0, yf + 1.0, yf + 1.06, BF - 0.16, BF + 0.04, Mk.mat(Color("#6b4a30"), 0.4))
	_span(r, -10.0, 10.0, yf - 0.74, yf, BF - 0.14, BF - 0.12, Mk.mat(Color("#3a2a20"), 0.5))
	_span(r, -10.0, 10.0, yf - 0.74, yf - 0.72, BF - 0.14, BF + 0.2, Mk.mat(Color("#3a2a20"), 0.5))
	_blk(Vector3(20.0, 1.1, 0.14), Vector3(0, yf + 0.55, BF - 0.06))
	for i in 5:
		var cx := sec_x0(i) + SEC_W / 2.0
		_lbl(r, SECT2[i], Vector3(cx, yf + 0.5, BF - 0.125), 0.8, 0.6, ink, 180.0)
		_span(r, sec_x0(i), sec_x0(i) + SEC_W, M, M + 0.9, B0 - 0.03, B0 + 0.03, walnut)
		_lbl(r, SECT2[i] + " 구역", Vector3(cx, M + 0.55, B0 + 0.035), 1.1, 0.24, ink)
	for k in 8:
		var lx := -8.4 + k * 2.4
		if absf(lx - 3.5) < 0.6:
			continue
		_span(r, lx - 0.1, lx + 0.1, yf + 0.6, yf + 0.66, BF - 0.4, BF - 0.12, steel)
		var ln := Mk.cyl(r, 0.08, 0.26, Vector3(lx, yf + 0.5, BF - 0.36), Mk.mat(Color("#1a1a1a"), 0.5, 0.3), Vector3(70, 0, 0), -1.0, 12)
		ln.rotation_degrees = Vector3(70, 0, 0)
	# 무대를 비추는 원격 카메라(CAM 2)의 받침 (발코니 앞)
	_span(r, 3.4, 3.6, yf + 0.66, yf + 0.72, BF - 0.45, BF - 0.12, steel)
	Mk.cyl(r, 0.025, 0.1, Vector3(3.5, yf + 0.62, BF - 0.36), steel, Vector3.ZERO, -1.0, 8)
	Mk.merge(r)
	_house = [[_om(Vector3(0, 9.0, 3.5), 15.0, 1.15), 1.15], [_om(Vector3(0, 3.9, 12.0), 8.0, 0.75), 0.75]]
	_front = [[_spot(Vector3(-5.0, 9.6, 2.5), Vector3(-1.5, 1.6, -7.0), 26.0, 24.0, 9.0), 9.0], [_spot(Vector3(5.0, 9.6, 2.5), Vector3(1.5, 1.6, -7.0), 26.0, 24.0, 9.0), 9.0]]
	# 핀 조명: 발코니 뒤 천장 가까이에서 무대의 한 곳만 동그랗게
	_pin = _spot(Vector3(-1.2, 9.4, 12.0), Vector3(0, STAGE, -6.5), 34.0, 5.0, 40.0, Color(1.0, 0.97, 0.9))
	Mk.cyl(self, 0.14, 0.6, Vector3(-1.2, 9.5, 12.3), Mk.mat(Color("#1a1a1a"), 0.5, 0.3), Vector3(-72, 0, 0), -1.0, 14)
	Mk.box(self, Vector3(0.3, 0.5, 0.08), Vector3(-1.2, 9.9, 12.5), Mk.mat(Color("#1a1a1a"), 0.5, 0.3))


# --- 부조종실 ---------------------------------------------------------------------------------------

func _booth() -> void:
	var r := _room()
	var wall := Mk.mat(Color("#2c2b2d"), 0.85)
	var steel := Mk.mat(Color("#2b2e33"), 0.45, 0.5)
	var blk := Mk.mat(Color("#141518"), 0.4, 0.2)
	var gl := Mk.glass(Color(0.7, 0.8, 0.9, 0.16))
	var ink := Color("#eef2f6")
	var z0 := 13.2
	var y0 := M
	# 바닥 · 천장 · 옆 벽 · 앞 벽(무대 쪽 창)
	_span(r, -2.5, 2.5, y0 - 0.01, y0 + 0.004, z0, 16.2, Mk.tex_mat(Mk.tiles(Color("#3a3d42"), Color("#373a3f"), Color("#2c2f33")), 0.9, Vector3(10, 6, 1)))
	_span(r, -2.62, 2.62, y0 + 2.6, y0 + 2.72, z0 - 0.12, 16.2, wall)
	for sx: float in [-1.0, 1.0]:
		_span(r, 2.5 * sx - 0.06, 2.5 * sx + 0.06, y0, y0 + 2.6, z0 - 0.12, 16.2, wall, true)
	_holed(r, "x", z0 - 0.12, z0, -2.44, 2.44, y0, y0 + 2.6, [[-2.3, 2.3, y0 + 1.0, y0 + 2.2]], wall)
	_span(r, -2.3, 2.3, y0 + 1.0, y0 + 2.2, z0 - 0.07, z0 - 0.05, gl)
	_span(r, -2.3, 2.3, y0 + 0.97, y0 + 1.0, z0 - 0.12, z0 + 0.1, Mk.mat(Color("#3a3d42"), 0.6))
	_lbl(r, "부조종실", Vector3(0, y0 + 0.6, z0 - 0.125), 1.2, 0.22, ink, 180.0)
	# 콘솔: 왼쪽 영상 스위처(PGM · PVW 줄은 실제로 불이 바뀐다, T바), 오른쪽 음향 콘솔(채널 페이더가 실제 크기를 따라간다)
	_span(r, -2.35, 2.05, y0 + 0.74, y0 + 0.78, z0 + 0.1, z0 + 0.92, Mk.mat(Color("#34373c"), 0.5))
	_span(r, -2.35, 2.05, y0, y0 + 0.74, z0 + 0.12, z0 + 0.18, blk)
	_blk(Vector3(4.4, 0.8, 0.82), Vector3(-0.15, y0 + 0.4, z0 + 0.51))
	fl._usable("desk:aud", Vector3(4.3, 0.16, 0.78), O + Vector3(-0.15, y0 + 0.86, z0 + 0.51))
	var sw := Node3D.new()
	sw.position = Vector3(-1.3, y0 + 0.81, z0 + 0.5)
	sw.rotation_degrees.x = 8.0
	r.add_child(sw)
	var swd := Node3D.new()
	swd.transform = sw.transform
	add_child(swd)
	Mk.box(sw, Vector3(1.5, 0.05, 0.56), Vector3.ZERO, Mk.mat(Color("#1c1e22"), 0.45))
	_keys = [[], []]
	for row in 3:
		for c in 10:
			var at := Vector3(-0.62 + c * 0.1, 0.035, -0.16 + row * 0.12)
			if row < 2 and c < 5:
				var km := _lamp_m()
				(_keys[row] as Array).append(km)
				Mk.box(swd, Vector3(0.075, 0.022, 0.075), at, km)
			else:
				Mk.box(sw, Vector3(0.075, 0.022, 0.075), at, Mk.mat(Color("#3a3d42"), 0.5))
	Mk.box(sw, Vector3(0.1, 0.03, 0.3), Vector3(0.66, 0.04, 0.02), Mk.mat(Color("#0d0e10"), 0.4))
	_tbar = Node3D.new()
	_tbar.position = Vector3(0.66, 0.05, 0.02)
	swd.add_child(_tbar)
	Mk.cyl(_tbar, 0.012, 0.2, Vector3(0, 0.1, 0), Mk.chrome(), Vector3.ZERO, -1.0, 8)
	Mk.box(_tbar, Vector3(0.12, 0.03, 0.04), Vector3(0, 0.2, 0), Mk.mat(Color("#d8d8d4"), 0.4))
	var mx := Node3D.new()
	mx.position = Vector3(1.0, y0 + 0.81, z0 + 0.52)
	mx.rotation_degrees.x = 10.0
	r.add_child(mx)
	var mxd := Node3D.new()
	mxd.transform = mx.transform
	add_child(mxd)
	Mk.box(mx, Vector3(1.9, 0.06, 0.62), Vector3.ZERO, Mk.mat(Color("#25272b"), 0.45))
	var live := {0: "ann", 1: "bgm", 2: "fx", 15: "main"}
	for c in 16:
		var cx := -0.86 + c * 0.108
		Mk.box(mx, Vector3(0.012, 0.004, 0.2), Vector3(cx, 0.032, 0.14), Mk.mat(Color("#050505"), 0.5))
		if live.has(c):
			var cap := Node3D.new()
			cap.position = Vector3(cx, 0.045, 0.14)
			mxd.add_child(cap)
			Mk.box(cap, Vector3(0.05, 0.025, 0.03), Vector3.ZERO, Mk.mat(Color("#d8d8d4") if c < 15 else Color("#c8323d"), 0.4))
			_caps.append([cap, live[c]])
		else:
			Mk.box(mx, Vector3(0.05, 0.025, 0.03), Vector3(cx, 0.045, 0.14 + sin(c * 1.7) * 0.07), Mk.mat(Color("#d8d8d4"), 0.4))
		for k in 3:
			Mk.cyl(mx, 0.016, 0.03, Vector3(cx, 0.045, -0.2 + k * 0.08), Mk.mat([Color("#2f6fd0"), Color("#d8d8d4"), Color("#e0a030")][k], 0.4), Vector3.ZERO, -1.0, 10)
		Mk.box(mx, Vector3(0.02, 0.004, 0.05), Vector3(cx + 0.03, 0.034, 0.03), Mk.glow(Color("#3ddc6a") if c % 5 != 4 else Color("#f0c040"), 1.6))
	# 콘솔 위 키보드 · 대본 · 헤드셋 · 스탠드
	Mk.box(r, Vector3(0.44, 0.02, 0.14), Vector3(-0.3, y0 + 0.795, z0 + 0.78), Mk.mat(Color("#1a1b1e"), 0.5))
	Mk.box(r, Vector3(0.22, 0.02, 0.3), Vector3(-0.3, y0 + 0.795, z0 + 0.4), Mk.mat(Color("#f3f1ea"), 0.8), Vector3(0, 8, 0))
	Mk.tube(r, [Vector3(-0.42, y0 + 0.8, z0 + 0.62), Vector3(-0.42, y0 + 0.92, z0 + 0.62), Vector3(-0.18, y0 + 0.92, z0 + 0.62), Vector3(-0.18, y0 + 0.8, z0 + 0.62)], 0.012, Mk.mat(Color("#18191c"), 0.5))
	Mk.tube(r, [Vector3(-2.2, y0 + 0.78, z0 + 0.2), Vector3(-2.2, y0 + 1.1, z0 + 0.25), Vector3(-2.05, y0 + 1.2, z0 + 0.35)], 0.008, steel)
	Mk.cone(r, 0.05, 0.08, Vector3(-2.05, y0 + 1.17, z0 + 0.35), Mk.mat(Color("#18191c"), 0.5))
	# 모니터 벽 (동쪽 벽, 3 × 3): 카메라 셋 · PVW · PGM · 안내 화면 · 조명 큐 · 음향 · 객석
	var cue_p := _page(Vector2i(640, 360), _pg_cue)
	var aud_p := _page(Vector2i(640, 360), _pg_audio)
	_live = [cue_p, aud_p]
	var tiles := [[_flat(src_tex(0)), CAM_NAME[0]], [_flat(src_tex(1)), CAM_NAME[1]], [_flat(src_tex(2)), CAM_NAME[2]],
		[_pvw_m, "PVW 다음 화면"], [_pgm_m, "PGM 나가는 화면"], [_flat(_info_tex), "안내 화면"],
		[cue_p, "조명 큐"], [aud_p, "음향"], [_page(Vector2i(640, 360), _pg_seats), "객석 현황"]]
	_span(r, 2.4, 2.44, y0 + 0.72, y0 + 2.5, 13.5, 16.0, blk)
	for k in 9:
		var cz := 13.95 + (k % 3) * 0.82
		var cy := y0 + 2.12 - int(k / 3.0) * 0.6
		_span(r, 2.36, 2.4, cy - 0.21, cy + 0.21, cz - 0.38, cz + 0.38, Mk.mat(Color("#0b0c0e"), 0.4))
		_screen(r, Vector2(0.72, 0.405), Vector3(2.355, cy, cz), tiles[k][0], -90.0)
		_lbl(r, str(tiles[k][1]), Vector3(2.35, cy - 0.255, cz), 0.6, 0.05, Color("#c8d0d8"), -90.0)
		var tm: Material = null
		if k < 3:
			tm = cams[k].tally
		elif k == 3:
			tm = Mk.glow(Color("#3ddc6a"), 2.0)
		elif k == 4:
			tm = Mk.glow(Color("#ff4a3d"), 2.0)
		if tm != null:
			_span(self, 2.35, 2.36, cy + 0.215, cy + 0.235, cz + 0.22, cz + 0.36, tm)
	# 서쪽 벽: 장비 랙 둘 (깜빡이는 불), 인터컴, 시계
	for k in 2:
		var cz := 14.6 + k * 0.75
		_span(r, -2.44, -1.84, y0, y0 + 1.9, cz - 0.33, cz + 0.33, blk, true)
		for u in 9:
			var uy := y0 + 0.25 + u * 0.18
			_span(r, -1.85, -1.83, uy, uy + 0.14, cz - 0.3, cz + 0.3, Mk.mat(Color("#25272b") if u % 3 != 1 else Color("#3a3d42"), 0.45))
			for d in 4:
				_span(r, -1.83, -1.825, uy + 0.05, uy + 0.07, cz - 0.24 + d * 0.06, cz - 0.22 + d * 0.06, Mk.glow(Color("#3ddc6a") if (u + d + k) % 4 != 0 else Color("#f0c040"), 2.0))
	_span(r, -2.44, -2.4, y0 + 1.3, y0 + 1.7, 15.74, 16.12, Mk.mat(Color("#d8d8d4"), 0.5))
	_lbl(r, "인터컴", Vector3(-2.395, y0 + 1.62, 15.93), 0.3, 0.06, Color("#2a2d33"), 90.0)
	for k in 6:
		_span(r, -2.4, -2.39, y0 + 1.36 + int(k / 3.0) * 0.1, y0 + 1.42 + int(k / 3.0) * 0.1, 15.8 + (k % 3) * 0.1, 15.87 + (k % 3) * 0.1, Mk.mat(Color("#2a2d33"), 0.4))
	# 문 위 "공연 중" 등 (콘솔에서 켠다. 로비의 문 위 등도 함께)
	var am := _lamp_m()
	_air_m.append(am)
	_span(self, -0.4, 0.4, y0 + 2.41, y0 + 2.58, 16.12, 16.18, am)
	_air_m.append(_lbl(self, "공연 중", Vector3(0, y0 + 2.495, 16.115), 0.62, 0.15, Color.WHITE, 180.0))
	# 운영 의자 둘 (앉아서 콘솔을 쓴다)
	for x: float in [-1.1, 1.1]:
		fl.ctrl._chair(r, Vector3(x, y0, 14.75))
		_sit(Vector3(x, y0, 14.75), 0.0, Vector3(x, y0, 15.45))
	Mk.merge(r)
	_om(Vector3(0, y0 + 2.3, 14.9), 4.2, 1.1)
	Mk.box(self, Vector3(1.6, 0.02, 0.5), Vector3(0, M + 2.59, 15.2), Mk.glow(Color("#fff2dc"), 1.2))
	# 2층 뒤의 카메라 삼각대 (CAM 1의 머리는 _cameras)
	var t := _room()
	for a in 3:
		var d := Vector3(sin(a * TAU / 3.0), 0, cos(a * TAU / 3.0))
		Mk.tube(t, [Vector3(1.7, M, 12.75) + d * 0.32, Vector3(1.7, M + 1.35, 12.75)], 0.014, Mk.mat(Color("#18191c"), 0.5))
	Mk.cyl(t, 0.05, 0.08, Vector3(1.7, M + 1.39, 12.75), Mk.mat(Color("#18191c"), 0.5), Vector3.ZERO, -1.0, 12)
	_blk(Vector3(0.6, 1.6, 0.6), Vector3(1.7, M + 0.8, 12.75))
	Mk.merge(t)


## 원격 카메라 셋: CAM 1 (2층 뒤 삼각대), CAM 2 (발코니 앞 둥근 카메라), CAM 3 (무대 왼쪽 벽). 머리가 실제로 돈다
func _cameras() -> void:
	var dark := Mk.mat(Color("#1c1d20"), 0.45)
	var lens := Mk.mat(Color("#0d0d0f"), 0.2)
	var h1 := Node3D.new()
	add_child(h1)
	var t1 := _lamp_m()
	Mk.box(h1, Vector3(0.2, 0.22, 0.42), Vector3(0, 0.05, -0.05), dark)
	Mk.cyl(h1, 0.06, 0.16, Vector3(0, 0.07, -0.33), lens, Vector3(90, 0, 0), -1.0, 14)
	Mk.box(h1, Vector3(0.16, 0.1, 0.01), Vector3(0, 0.08, 0.175), Mk.glow(Color("#7aa8ff"), 1.0))
	Mk.box(h1, Vector3(0.05, 0.025, 0.03), Vector3(0, 0.175, -0.2), t1)
	Mk.tube(h1, [Vector3(0.04, 0.0, 0.12), Vector3(0.12, -0.12, 0.42)], 0.01, dark)
	_add_cam(Vector3(1.7, M + 1.45, 12.75), h1, Vector3(0, 0.07, -0.45), t1)
	var yf := M - BN * BH
	var h2 := Node3D.new()
	add_child(h2)
	var t2 := _lamp_m()
	Mk.sph(h2, 0.13, Vector3.ZERO, Mk.mat(Color("#e8e8e6"), 0.35), Vector3.ONE, 16)
	Mk.cyl(h2, 0.05, 0.06, Vector3(0, -0.02, -0.12), lens, Vector3(90, 0, 0), -1.0, 12)
	Mk.box(h2, Vector3(0.03, 0.02, 0.02), Vector3(0, 0.1, -0.08), t2)
	_add_cam(Vector3(3.5, yf + 0.48, BF - 0.36), h2, Vector3(0, -0.02, -0.2), t2)
	var r := _room()
	var grey := Mk.mat(Color("#d8d8d4"), 0.4)
	_span(r, -9.97, -9.93, 5.3, 5.7, -1.12, -0.88, grey)
	_span(r, -9.93, -9.5, 5.62, 5.68, -1.03, -0.97, grey)
	Mk.cyl(r, 0.03, 0.1, Vector3(-9.5, 5.57, -1.0), grey, Vector3.ZERO, -1.0, 8)
	Mk.merge(r)
	var h3 := Node3D.new()
	add_child(h3)
	var t3 := _lamp_m()
	Mk.box(h3, Vector3(0.18, 0.16, 0.3), Vector3(0, 0, 0.02), grey)
	Mk.cyl(h3, 0.055, 0.06, Vector3(0, 0, -0.15), lens, Vector3(90, 0, 0), -1.0, 12)
	Mk.box(h3, Vector3(0.04, 0.02, 0.02), Vector3(0, 0.09, -0.1), t3)
	_add_cam(Vector3(-9.5, 5.44, -1.0), h3, Vector3(0, 0, -0.22), t3)


# --- 무대 -------------------------------------------------------------------------------------------

func _stage() -> void:
	var r := _room()
	var floor_m := Floors._surf("floor_wood", 0.625, 0.8, "floor_wood_n", 0.6, "floor_wood_r", Color("#6a5040"), 0.12)
	var black := Mk.mat(Color("#121212"), 0.9)
	var velvet := Mk.fabric(Color("#8c1622"))
	var walnut := Mk.mat(Color("#3a2a20"), 0.5)
	# 무대 바닥과 앞면, 양옆 계단
	_span(r, -10.0, 10.0, 0.0, STAGE - 0.02, -12.0, APRON, black)
	_span(r, -10.0, 10.0, STAGE - 0.02, STAGE, -12.0, APRON, floor_m)
	_span(r, -10.0, 10.0, STAGE - 0.06, STAGE, APRON - 0.06, APRON + 0.01, walnut)
	_blk(Vector3(16.0, 1.2, 0.2), Vector3(0, 0.6, APRON - 0.1))
	for sx: float in [-1.0, 1.0]:
		for i in range(1, 5):
			var za := -1.8 - i * 0.3
			_span(r, minf(8.0 * sx, 9.97 * sx), maxf(8.0 * sx, 9.97 * sx), 0.0, i * 0.25, za, za + 0.3, Mk.mat(Color("#2a2523"), 0.8))
			_span(r, minf(8.0 * sx, 9.97 * sx), maxf(8.0 * sx, 9.97 * sx), i * 0.25 - 0.015, i * 0.25 + 0.002, za + 0.25, za + 0.3, Mk.mat(Color("#8a7a60"), 0.6))
		Mk.tube(r, [Vector3(8.05 * sx, 0.95, -1.8), Vector3(8.05 * sx, 1.95, -3.0), Vector3(8.05 * sx, 1.95, -3.3)], 0.022, Mk.chrome())
		_blk(Vector3(0.08, 1.2, 1.1), Vector3(7.98 * sx, 0.6, -2.4))
	# 프로시니엄 벽 (열린 곳 x -7..7, 높이 8.5까지)과 가장자리 나무 띠
	_holed(r, "x", PROS - 0.2, PROS + 0.2, -10.0, 10.0, 0.0, CEIL, [[-7.0, 7.0, STAGE - 0.03, 8.5]], Mk.mat(Color("#2a211c"), 0.7))
	for sx: float in [-1.0, 1.0]:
		_span(r, 7.0 * sx - (0.25 if sx > 0 else 0.0), 7.0 * sx + (0.25 if sx < 0 else 0.0), STAGE, 8.75, PROS + 0.19, PROS + 0.24, walnut)
	_span(r, -7.25, 7.25, 8.5, 8.75, PROS + 0.19, PROS + 0.24, walnut)
	# 막: 주 막 두 쪽(콘솔에서 열고 닫는다), 위의 주름 막 (뒤쪽 검은 막 · 조명 봉 · 장비는 backstage.gd)
	var cm := (Mk.fabric(Color("#8c1622")) as StandardMaterial3D).duplicate() as StandardMaterial3D
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fold := _folds(14)
	for sx: float in [-1.0, 1.0]:
		var lf := MeshInstance3D.new()
		lf.mesh = fold
		lf.material_override = cm
		lf.position = Vector3(-7.05 * sx, STAGE, PROS - 0.4)
		lf.rotation_degrees.y = 0.0 if sx > 0.0 else 180.0
		add_child(lf)
		_leaves.append(lf)
	for k in 48:
		Mk.cyl(r, 0.09, 0.95, Vector3(-6.9 + k * 0.294, 8.02, PROS - 0.3 - (k % 2) * 0.06), velvet, Vector3.ZERO, -1.0, 8)
	_span(r, -7.0, 7.0, 7.53, 7.56, PROS - 0.42, PROS - 0.2, Mk.mat(Color("#b08d4a"), 0.5, 0.3))
	# 호리존트 막: 아무것도 없는 빈 무대 뒤의 빛 (색과 밝기는 콘솔에서)
	_cyc_g = Gradient.new()
	_cyc_g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	_cyc_g.colors = PackedColorArray([Color("#0f1c4a"), Color("#2b438f"), Color("#86a9d8")])
	var gt := GradientTexture2D.new()
	gt.gradient = _cyc_g
	gt.fill_to = Vector2(0, 1)
	_cyc_m = StandardMaterial3D.new()
	_cyc_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cyc_m.albedo_texture = gt
	_screen(r, Vector2(17.0, 8.5), Vector3(0, STAGE + 4.25, -11.7), _cyc_m)
	Mk.merge(r)
	_stage_l = [[_om(Vector3(0, 6.5, -7.5), 11.0, 2.0, Color(1.0, 0.95, 0.88)), 2.0]]


## 주 막 한 쪽: x 0..1, 높이 0..1, 주름 n개 (z는 -0.5..0.5). 열고 닫을 때 너비와 주름 깊이만 바꾼다
static func _folds(n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := n * 8
	for i in seg:
		var xa := float(i) / seg
		var xb := float(i + 1) / seg
		var za := 0.5 * sin(TAU * n * xa)
		var zb := 0.5 * sin(TAU * n * xb)
		var na := Vector3(-0.5 * TAU * n * cos(TAU * n * xa), 0, 1).normalized()
		var nb := Vector3(-0.5 * TAU * n * cos(TAU * n * xb), 0, 1).normalized()
		for v: Array in [[xa, 0.0, za, na], [xb, 0.0, zb, nb], [xb, 1.0, zb, nb], [xa, 0.0, za, na], [xb, 1.0, zb, nb], [xa, 1.0, za, na]]:
			st.set_normal(v[3])
			st.set_uv(Vector2(float(v[0]) * n, 1.0 - float(v[1])))
			st.add_vertex(Vector3(float(v[0]), float(v[1]), float(v[2])))
	return st.commit()


## 바닥 모양(pts: x, z)을 h만큼 세운 판
static func prism(pts: PackedVector2Array, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := Vector3(2, maxf(h, 0.01), 2)
	var tri := Geometry2D.triangulate_polygon(pts)
	for i in range(0, tri.size(), 3):
		var a := pts[tri[i]]
		var b := pts[tri[i + 1]]
		var c := pts[tri[i + 2]]
		Mk._tri(st, Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(c.x, h, c.y), Vector3.UP, size)
		Mk._tri(st, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(c.x, 0, c.y), Vector3.DOWN, size)
	var n := pts.size()
	var area := 0.0
	for i in n:
		area += pts[i].x * pts[(i + 1) % n].y - pts[(i + 1) % n].x * pts[i].y
	for i in n:
		var p := pts[i]
		var q := pts[(i + 1) % n]
		var d := (q - p).normalized()
		var nn := Vector3(d.y, 0, -d.x) if area > 0.0 else Vector3(-d.y, 0, d.x)
		Mk._quad(st, [Vector3(p.x, 0, p.y), Vector3(q.x, 0, q.y), Vector3(q.x, h, q.y), Vector3(p.x, h, p.y)], nn, size)
	st.generate_tangents()
	return Mk.from_arrays(st.commit_to_arrays())


# --- 소강당 가는 복도 ---------------------------------------------------------------------------------

func _corridor() -> void:
	var r := _room()
	var wall := Mk.mat(Color("#e6e0d6"), 0.85)
	var oak := Mk.mat(Color("#b98a5e"), 0.5)
	var top := L + 3.2
	_span(r, 10.3, 12.9, L - 0.1, L, 12.0, 21.0, Mk.tex_mat(Mk.tiles(Color("#e4ded3"), Color("#ddd6ca"), Color("#beb6a9")), 0.35, Vector3(2, 6, 1)))
	_span(r, 10.3, 12.9, top, top + 0.1, 12.0, 21.0, Mk.mat(Color("#e9e4db"), 0.9))
	_span(r, 10.3, 12.9, L, top, 11.8, 12.0, wall, true)
	_span(r, 10.3, 12.9, L, top, 21.0, 21.2, wall, true)
	_span(r, 12.9, 13.1, L, top, 14.0, 21.2, wall, true)
	_span(r, 10.3, 10.34, L, L + 0.1, 12.0, 21.0, oak)
	_span(r, 12.86, 12.9, L, L + 0.1, 14.0, 21.0, oak)
	# 열어 둔 유리문 둘 (로비 쪽)
	_span(r, 10.3, 10.31, L, top, 12.0, 16.45, wall)
	var gl := Mk.glass(Color(0.75, 0.85, 0.92, 0.2))
	for lf: Array in [[17.15, 17.95], [19.65, 20.45]]:
		_span(r, 10.31, 10.35, L + 0.02, L + 2.36, float(lf[0]), float(lf[1]), gl)
		_span(r, 10.31, 10.36, L + 0.02, L + 0.1, float(lf[0]), float(lf[1]), Mk.mat(Color("#2b2e33"), 0.45, 0.5))
	# 골목 사진전: 서쪽 벽의 액자 여섯
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var cols := [Color("#7a8fa8"), Color("#a8865a"), Color("#5f7a5a"), Color("#b0605a"), Color("#8a7aa8"), Color("#c4a46a")]
	for k in 3:
		var z := 12.95 + k * 1.3
		_span(r, 10.3, 10.34, L + 1.15, L + 1.85, z - 0.38, z + 0.38, Mk.mat(Color("#1f1f21"), 0.4))
		_span(r, 10.34, 10.345, L + 1.21, L + 1.79, z - 0.32, z + 0.32, Mk.mat(cols[k], 0.8))
		for b in 3:
			var bh := rng.randf_range(0.15, 0.38)
			_span(r, 10.345, 10.35, L + 1.21, L + 1.21 + bh, z - 0.3 + b * 0.2, z - 0.14 + b * 0.2, Mk.mat(Color(cols[k]).darkened(0.35 + b * 0.1), 0.8))
	_span(r, 10.34, 10.36, L + 2.05, L + 2.35, 13.2, 15.4, Mk.mat(Color("#1d1e21"), 0.4))
	_lbl(r, "골목 사진전 · 우리 동네 오래된 가게", Vector3(10.365, L + 2.2, 14.3), 2.0, 0.16, Color("#f3ece0"), 90.0)
	# 소강당 문 위 표시
	_span(r, 12.85, 12.9, L + 2.5, L + 2.85, 12.6, 13.8, Mk.mat(Color("#1d1e21"), 0.4))
	_lbl(r, "소강당", Vector3(12.845, L + 2.675, 13.2), 0.9, 0.22, Color("#f3ece0"), -90.0)
	for z: float in [13.5, 16.5, 19.5]:
		Mk.cyl(r, 0.09, 0.01, Vector3(11.6, top - 0.006, z), Mk.glow(Color("#fff2dc"), 2.2), Vector3.ZERO, -1.0, 20)
	# 긴 의자
	_span(r, 12.4, 12.85, L + 0.42, L + 0.47, 15.0, 17.0, oak)
	for z: float in [15.2, 16.8]:
		_span(r, 12.45, 12.8, L, L + 0.42, z - 0.04, z + 0.04, Mk.mat(Color("#2b2e33"), 0.45, 0.5))
	_blk(Vector3(0.45, 0.5, 2.0), Vector3(12.625, L + 0.25, 16.0))
	Mk.merge(r)
	_om(Vector3(11.6, L + 2.6, 16.0), 5.0, 0.8)


# --- 소강당 -----------------------------------------------------------------------------------------

## 소강당 가운데에서 a 쪽으로 벽까지
static func _rmax(a: float) -> float:
	var d := Vector2(sin(a), cos(a))
	var t := 99.0
	if d.x > 0.001:
		t = minf(t, (26.9 - SC.x) / d.x)
	elif d.x < -0.001:
		t = minf(t, (SC.x - 13.1) / -d.x)
	if d.y > 0.001:
		t = minf(t, (13.9 - SC.y) / d.y)
	return t + 0.04


## 둥근 단 하나: 반지름 r0..r1 (벽에서 자른다)의 윗면, 안쪽 r0의 세운 면(lo부터), 양 끝(z = SC.y)의 옆면
func _ring(p: Node3D, r0: float, r1: float, y: float, lo: float, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 72
	var size := Vector3(28, 2, 28)
	for i in seg:
		var a0 := -PI / 2.0 + PI * i / seg
		var a1 := -PI / 2.0 + PI * (i + 1) / seg
		var m0 := _rmax(a0)
		var m1 := _rmax(a1)
		if r0 >= m0 and r0 >= m1:
			continue
		var o0 := minf(r1, m0)
		var o1 := minf(r1, m1)
		var u0 := Vector3(sin(a0), 0, cos(a0))
		var u1 := Vector3(sin(a1), 0, cos(a1))
		var c := Vector3(SC.x, 0, SC.y)
		var top0 := c + u0 * r0 + Vector3(0, y, 0)
		var top1 := c + u1 * r0 + Vector3(0, y, 0)
		Mk._quad(st, [top0, top1, c + u1 * o1 + Vector3(0, y, 0), c + u0 * o0 + Vector3(0, y, 0)], Vector3.UP, size)
		if y - lo > 0.001:
			var nrm := -(u0 + u1).normalized()
			Mk._quad(st, [c + u0 * r0 + Vector3(0, lo, 0), c + u1 * r0 + Vector3(0, lo, 0), top1, top0], nrm, size)
		if i == 0 or i == seg - 1:
			var ue := u0 if i == 0 else u1
			var oe := o0 if i == 0 else o1
			var sd := Vector3(0, 0, 1)
			Mk._quad(st, [c + ue * r0 + Vector3(0, SF - 0.01, 0), c + ue * oe + Vector3(0, SF - 0.01, 0), c + ue * oe + Vector3(0, y, 0), c + ue * r0 + Vector3(0, y, 0)], -sd, size)
	st.generate_tangents()
	Mk.part(p, Mk.from_arrays(st.commit_to_arrays()), Vector3.ZERO, m)


## 둥근 단의 바깥쪽 세운 면 (밖을 본다): 반지름 rad, 높이 lo..hi
func _arc_rise(p: Node3D, rad: float, lo: float, hi: float, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(SC.x, 0, SC.y)
	var seg := 72
	for i in seg:
		var a0 := -PI / 2.0 + PI * i / seg
		var a1 := -PI / 2.0 + PI * (i + 1) / seg
		var u0 := Vector3(sin(a0), 0, cos(a0))
		var u1 := Vector3(sin(a1), 0, cos(a1))
		Mk._quad(st, [c + u0 * rad + Vector3(0, lo, 0), c + u1 * rad + Vector3(0, lo, 0), c + u1 * rad + Vector3(0, hi, 0), c + u0 * rad + Vector3(0, hi, 0)], (u0 + u1).normalized(), Vector3(28, 2, 28))
	st.generate_tangents()
	Mk.part(p, Mk.from_arrays(st.commit_to_arrays()), Vector3.ZERO, m)


func _small_hall() -> void:
	var r := _room()
	var carpet := Mk.mat(Color("#3b3a42"), 0.95)
	var stage_m := Floors._surf("floor_wood", 0.625, 0.8, "floor_wood_n", 0.6, "floor_wood_r", Color("#a87850"), 0.2)
	var wall := Mk.mat(Color("#d9d2c6"), 0.85)
	var wood_a := Mk.mat(Color("#9c6a44"), 0.5)
	var wood_b := Mk.mat(Color("#b27c50"), 0.5)
	var black := Mk.mat(Color("#141414"), 0.8)
	var ink := Color("#f3ece0")
	# 바닥: 무대(뒤쪽 띠 + 반원), 한 단 낮은 둘레, 앞 바닥, 객석 여섯 단, 뒤 통로
	_span(r, 13.1, 26.9, SF - 0.1, SF, 0.0, 14.0, carpet)
	_span(r, 13.1, 26.9, SF, SF + 0.5, 0.0, SC.y, stage_m)
	_ring(r, 0.0, 3.0, SF + 0.5, SF + 0.25, stage_m)
	_ring(r, 3.0, 3.35, SF + 0.25, SF, stage_m)
	# 무대 둘레의 검은 세운 면, 앞 계단 끝을 따라 작은 발밑 등
	_arc_rise(r, 3.0, SF + 0.25, SF + 0.5, black)
	_arc_rise(r, 3.35, SF, SF + 0.25, black)
	_span(r, 13.1, 17.0, SF, SF + 0.5, SC.y, SC.y + 0.006, black)
	_span(r, 23.0, 26.9, SF, SF + 0.5, SC.y, SC.y + 0.006, black)
	var nose: Array = []
	for i in 49:
		var an := -PI / 2.0 + PI * i / 48.0
		nose.append(Vector3(SC.x + sin(an) * 3.353, SF + 0.235, SC.y + cos(an) * 3.353))
	Mk.tube(r, nose, 0.005, Mk.glow(Color("#ffd9a0"), 0.9))
	for k in range(1, SN + 1):
		var r0 := SR + k * SD
		var r1 := 99.0 if k == SN else r0 + SD
		var y := L if k == SN else SF + k * 0.3
		_ring(r, r0, r1, y, y - 0.3, carpet)
	# 벽: 서쪽(복도 문), 동쪽, 무대 뒤, 뒤 벽 / 나무판 / 천장과 등
	_holed(r, "z", 12.9, 13.1, 0.0, 14.0, 0.0, S_TOP, [[12.6, 13.8, L, L + 2.4]], wall)
	_span(r, 26.9, 27.1, 0.0, S_TOP, 0.0, 14.0, wall, true)
	_holed(r, "x", -0.2, 0.0, 12.9, 27.1, 0.0, S_TOP, [[14.2, 15.1, SF + 0.5, SF + 2.6], [24.9, 25.8, SF + 0.5, SF + 2.6]], Mk.mat(Color("#2a2523"), 0.85))
	_span(r, 12.9, 27.1, 0.0, S_TOP, 14.0, 14.2, wall, true)
	_span(r, 12.9, 27.1, S_TOP, S_TOP + 0.1, -0.2, 14.2, Mk.mat(Color("#e9e4db"), 0.9))
	for sx: float in [13.12, 26.88]:
		var n := 0
		var z := 1.8
		while z < 13.0:
			var x := sx + (0.02 if sx < 20.0 else -0.02)
			if not (sx < 20.0 and z > 11.8):
				_span(r, x - 0.02, x + 0.02, 2.5, 5.9, z + 0.03, z + 1.17, wood_a if n % 2 == 0 else wood_b)
			n += 1
			z += 1.2
	_span(r, 13.1, 13.14, L, L + 2.4, 11.4, 12.6, Mk.mat(Color("#6b4a32"), 0.5))
	for x: float in [16.0, 20.0, 24.0]:
		for z: float in [3.0, 6.5, 10.0]:
			Mk.cyl(r, 0.09, 0.01, Vector3(x, S_TOP - 0.006, z), Mk.glow(Color("#fff2dc"), 2.2), Vector3.ZERO, -1.0, 20)
	_span(r, 13.14, 13.18, L + 2.5, L + 2.75, 12.9, 13.5, Mk.glow(Color("#2fa35a"), 1.6))
	_span(r, 26.82, 26.86, SF + 2.7, SF + 2.95, 1.9, 2.6, Mk.glow(Color("#2fa35a"), 1.6))
	_span(r, 26.85, 26.9, SF + 0.5, SF + 2.6, 1.7, 2.8, Mk.mat(Color("#5d4636"), 0.5))
	# 스크린과 프로젝터
	var slide := _page(Vector2i(1280, 720), _pg_slide)
	_slide_m = slide
	_span(r, 16.3, 23.7, 1.65, 5.9, 0.0, 0.04, black)
	_screen(r, Vector2(7.2, 4.05), Vector3(20.0, 3.775, 0.045), slide)
	var pj := Vector3(20.0, S_TOP - 0.5, 7.6)
	Mk.cyl(r, 0.02, 0.4, pj + Vector3(0, 0.3, 0), Mk.mat(Color("#cfd2d6"), 0.4, 0.5), Vector3.ZERO, -1.0, 8)
	Mk.box(r, Vector3(0.46, 0.16, 0.42), pj, Mk.mat(Color("#e8e8e4"), 0.45))
	Mk.cyl(r, 0.06, 0.06, pj + Vector3(0.1, 0, -0.23), Mk.mat(Color("#101012"), 0.2), Vector3(90, 0, 0), -1.0, 14)
	Mk.cyl(r, 0.045, 0.004, pj + Vector3(0.1, 0, -0.262), Mk.glow(Color("#f4f8ff"), 2.5), Vector3(90, 0, 0), -1.0, 14)
	# 객석 통로 계단의 발밑 등 (세운 면에 작게)
	for k in range(1, SN + 1):
		var r0 := SR + k * SD
		var ty := L if k == SN else SF + k * 0.3
		for g: float in [-16.0, 16.0]:
			var an := deg_to_rad(g)
			Mk.box(r, Vector3(0.16, 0.035, 0.012), Vector3(SC.x + sin(an) * (r0 - 0.005), ty - 0.12, SC.y + cos(an) * (r0 - 0.005)), Mk.glow(Color("#ffd9a0"), 1.2), Vector3(0, g, 0))
	# 둥글게 놓인 빨간 객석 (가운데를 본다), 두 자리씩 막는 상자
	var seats: Array = []
	var arms: Array = []
	for k in SN:
		var y := SF + k * 0.3
		var rho := SR + (k + 1) * SD - 0.38
		var w := 0.45 / rho
		var gap := deg_to_rad(16.0)
		var blocks := [[-deg_to_rad(45.0), -gap - w], [-gap + w, gap - w], [gap + w, deg_to_rad(45.0)]]
		for bl: Array in blocks:
			var b0 := float(bl[0])
			var b1 := float(bl[1])
			var n := int((b1 - b0) * rho / SEAT_W)
			if n < 1:
				continue
			var step := SEAT_W / rho
			var start := (b0 + b1) / 2.0 - step * (n - 1) / 2.0
			for s in n:
				var a := start + s * step
				seats.append(Transform3D(Basis(Vector3.UP, a), Vector3(SC.x + sin(a) * rho, y, SC.y + cos(a) * rho)))
				# 일어나면 이 묶음의 가까운 끝 (통로)으로. 벽에 너무 붙으면 안쪽 통로로
				var ea := b0 - w if absf(a - (b0 - w)) < absf(a - (b1 + w)) else b1 + w
				var ex := SC.x + sin(ea) * rho
				if ex < 13.8 or ex > 26.2:
					ea = b1 + w if ea < b0 else b0 - w
				_sit(Vector3(SC.x + sin(a) * rho, y, SC.y + cos(a) * rho), a, Vector3(SC.x + sin(ea) * rho, y, SC.y + cos(ea) * rho), seats[seats.size() - 1])
			for s in n + 1:
				var a := start + (s - 0.5) * step
				arms.append(Transform3D(Basis(Vector3.UP, a), Vector3(SC.x + sin(a) * rho, y, SC.y + cos(a) * rho)))
			var s2 := 0
			while s2 < n:
				var cnt := mini(2, n - s2)
				var am := start + (s2 + (cnt - 1) / 2.0) * step
				var ch := rho * cos(step * (cnt - 1) / 2.0)
				_blk(Vector3(cnt * SEAT_W - 0.06, 1.0, 0.55), Vector3(SC.x + sin(am) * ch, y + 0.5, SC.y + cos(am) * ch), rad_to_deg(am))
				s2 += cnt
	_many(_seat_mesh, seats)
	_many_fold()
	_many(_arm_mesh, arms)
	Mk.merge(r)
	_small_l = [[_om(Vector3(20.0, 5.8, 8.5), 9.0, 1.1), 1.1], [_om(Vector3(20.0, 4.6, 2.6), 6.0, 1.0), 1.0]]


# --- 화면에 그리는 것 -------------------------------------------------------------------------------

func _t(cv: Control, at: Vector2, s: String, px: int, c: Color, al := 0, f: Font = null) -> void:
	var ff: Font = f if f != null else Mk.font_b
	var w := ff.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := at.x - (w / 2.0 if al == 1 else (w if al == 2 else 0.0))
	cv.draw_string(ff, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


## 스위처의 "안내 화면" 소스 (로비 TV에도 고를 수 있다)
func _pg_info(cv: Control) -> void:
	if shows != null and shows.info(cv):
		return
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#15213a"))
	cv.draw_rect(Rect2(0, 0, 640, 10), Color("#e8c37a"))
	_t(cv, Vector2(40, 84), "골목 문화회관", 28, Color("#e8c37a"))
	_t(cv, Vector2(40, 160), "대강당", 64, Color("#f3ece0"))
	_t(cv, Vector2(40, 222), "잠시 후 시작합니다", 34, Color("#f3ece0"))
	cv.draw_line(Vector2(40, 262), Vector2(600, 262), Color("#34476a"), 2.0)
	_t(cv, Vector2(40, 304), "공연 중에는 휴대폰 소리를 꺼 주세요", 22, Color("#aab8cc"))


func _poster(cv: Control, bg: Color, fg: Color, title: String, sub: String, foot: String) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), bg)
	_t(cv, Vector2(250, 470), title, 50, fg, 1)
	_t(cv, Vector2(250, 530), sub, 28, Color(fg, 0.85), 1)
	cv.draw_line(Vector2(60, 570), Vector2(440, 570), Color(fg, 0.5), 2.0)
	_t(cv, Vector2(250, 620), foot, 24, Color(fg, 0.8), 1)


func _pg_concert(cv: Control) -> void:
	_poster(cv, Color("#16285e"), Color("#f2f4f8"), Show.concert_title(), "피아노와 현악 사중주", "대강당 · 저녁 7시 30분")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 40:
		cv.draw_circle(Vector2(rng.randf_range(20, 480), rng.randf_range(20, 400)), rng.randf_range(2, 7), Color(1, 1, 1, rng.randf_range(0.4, 0.9)))
	cv.draw_rect(Rect2(150, 170, 200, 130), Color("#0c0c10"))
	cv.draw_rect(Rect2(160, 290, 180, 26), Color("#f4f2ec"))
	for k in 12:
		cv.draw_rect(Rect2(165 + k * 15, 290, 7, 15), Color("#0c0c10"))


func _pg_film(cv: Control) -> void:
	_poster(cv, Color("#2a1a12"), Color("#f6e4c4"), "골목 영화제", "동네에서 찍은 짧은 영화", "소강당 · 토요일 오후 2시")
	for k in 7:
		cv.draw_rect(Rect2(40 + k * 62, 90, 50, 260), Color("#e0a030", 0.15 + (k % 3) * 0.1))
		for h in 8:
			cv.draw_rect(Rect2(46 + k * 62, 96 + h * 32, 10, 14), Color("#14100c"))


func _pg_puppet(cv: Control) -> void:
	_poster(cv, Color("#2f5a3a"), Color("#f6f4e8"), "어린이 인형극", "곰 인형의 겨울 여행", "소강당 · 일요일 오전 11시")
	cv.draw_circle(Vector2(250, 220), 90, Color("#c8925a"))
	cv.draw_circle(Vector2(180, 145), 34, Color("#c8925a"))
	cv.draw_circle(Vector2(320, 145), 34, Color("#c8925a"))
	cv.draw_circle(Vector2(220, 200), 10, Color("#1a1210"))
	cv.draw_circle(Vector2(280, 200), 10, Color("#1a1210"))
	cv.draw_circle(Vector2(250, 245), 26, Color("#e8c8a0"))
	cv.draw_circle(Vector2(250, 236), 9, Color("#1a1210"))


func _pg_seats(cv: Control) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#101215"))
	_t(cv, Vector2(20, 34), "객석 현황", 26, Color("#eef2f6"))
	_t(cv, Vector2(620, 34), "1층 400 · 2층 150", 20, Color("#8a939d"), 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for fl2 in 2:
		var rows := RN if fl2 == 0 else BN
		var y0 := 60 if fl2 == 0 else 268
		for k in rows:
			for i in 5:
				for s in 5:
					var x := 40 + i * 116 + s * 20
					var y := y0 + k * 12
					var c := Color("#c8323d") if rng.randf() < 0.72 else Color("#3a3f47")
					if fl2 == 0 and i == 2 and (k == 9 or k == 10):
						c = Color("#f1efe8")
					cv.draw_rect(Rect2(x, y, 16, 9), c)
		for i in 5:
			_t(cv, Vector2(90 + i * 116, y0 - 4 + rows * 12 + 18), (SECT1 if fl2 == 0 else SECT2)[i], 16, Color("#aab3bd"), 1)
	cv.draw_rect(Rect2(470, 330, 16, 9), Color("#f1efe8"))
	_t(cv, Vector2(492, 340), "유보석", 14, Color("#aab3bd"))


## 조명 큐 (부조종실 모니터, 콘솔과 같다)
func _pg_cue(cv: Control) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#f4f4f1"))
	_t(cv, Vector2(20, 36), "조명 큐", 26, Color("#16202a"))
	_t(cv, Vector2(620, 36), "블랙아웃" if bo else "", 20, Color("#c8323d"), 2)
	for k in CUES.size():
		var y := 50 + k * 43
		if k == cue:
			cv.draw_rect(Rect2(10, y, 620, 40), Color("#fde9c8"))
		_t(cv, Vector2(24, y + 28), "Q%d" % (k + 1), 20, Color("#55606b"))
		_t(cv, Vector2(90, y + 28), str(CUES[k][0]), 22, Color("#16202a"))
		var note := "지금" if k == cue else ("다음" if k == (cue + 1) % CUES.size() else "%.0f초" % float(CUES[k][2]))
		_t(cv, Vector2(616, y + 28), note, 18, Color("#a87412") if k == cue else Color("#55606b"), 2)


## 음향 (부조종실 모니터): 채널마다 지금 소리 크기
func _pg_audio(cv: Control) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#0c0f13"))
	_t(cv, Vector2(20, 34), "음향", 24, Color("#eef2f6"))
	_t(cv, Vector2(620, 34), "배경 음악 재생 중" if bgm_on else "", 18, Color("#7dff9a"), 2)
	for k in CH.size():
		var x := 70 + k * 140
		var lvl := meter(str(CH[k]))
		for s in 20:
			var on := s < int(lvl * 20.0)
			var c := Color("#3ddc6a") if s < 13 else (Color("#f0c040") if s < 17 else Color("#ff4a3d"))
			cv.draw_rect(Rect2(x, 300 - s * 12, 60, 9), c if on else Color(c, 0.12))
		_t(cv, Vector2(x + 30, 334), str(CH_NAMES[k]), 16, Color("#aab3bd") if ch_on[CH[k]] else Color("#ff6a5d"), 1)





func _pg_slide(cv: Control) -> void:
	if shows != null and shows.slide(cv):
		return
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#f6f3ec"))
	cv.draw_rect(Rect2(0, 0, 1280, 18), Color("#8c1622"))
	_t(cv, Vector2(90, 150), "골목 이야기 마당", 84, Color("#2a1d16"))
	_t(cv, Vector2(94, 220), "우리 동네 오래된 가게 이야기", 40, Color("#6b5a4a"))
	var shops := [[Color("#c8323d"), "국수"], [Color("#2f6f4f"), "빵집"], [Color("#2a4a8a"), "철물"], [Color("#e0a030"), "세탁"]]
	for k in 4:
		var x := 110 + k * 270
		cv.draw_rect(Rect2(x, 330, 230, 250), Color("#d9cdb8"))
		cv.draw_rect(Rect2(x, 330, 230, 60), shops[k][0])
		for st in 6:
			cv.draw_rect(Rect2(x + st * 40, 390, 20, 26), Color(shops[k][0]).darkened(0.25))
		cv.draw_rect(Rect2(x + 30, 440, 80, 140), Color("#6b5a4a"))
		cv.draw_rect(Rect2(x + 130, 440, 70, 70), Color("#a9c4d8"))
		_t(cv, Vector2(x + 115, 372), str(shops[k][1]), 34, Color.WHITE, 1)
	_t(cv, Vector2(90, 660), "소강당 · 저녁 7시", 30, Color("#6b5a4a"))
	_t(cv, Vector2(1190, 660), "1 / 24", 28, Color("#9a8a7a"), 2)


# --- 골목 쪽 입구 -----------------------------------------------------------------------------------

## 골목 건너편 왼쪽 건물 1층 (예전 골목 문구 자리): 들어간 유리문, 차양과 이름, 세로 간판, 포스터 둘, 화분 둘.
## floors._facade가 그 건물 1층 돌벽 대신 부른다 (부딪힘 · 들어가기는 floors).
static func front(p: Node3D, y0: float, zf: float, cz: float) -> void:
	var granite := Mk.mat(Color("#77716a"), 0.45)
	var base := Mk.mat(Color("#3d3935"), 0.4)
	var steel := Mk.mat(Color("#2b2e33"), 0.45, 0.5)
	var wood := Mk.mat(Color("#9a6a44"), 0.5)
	var gl := StandardMaterial3D.new()
	gl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gl.albedo_color = Color(0.85, 0.9, 0.95, 0.1)
	gl.roughness = 0.1
	gl.metallic_specular = 0.2
	var ink := Color("#f3ece0")
	var x0 := -8.69
	var x1 := -2.41
	var cx := (FX.x + FX.y) / 2.0
	var ow := FX.y - FX.x
	var oh := 2.5
	var zb := FZ
	# 돌 벽: 들어간 자리 양옆과 위, 아래 어두운 띠
	Mk.box(p, Vector3(FX.x - x0, 2.9, 0.2), Vector3((x0 + FX.x) / 2.0, y0 + 1.45, cz), granite)
	Mk.box(p, Vector3(x1 - FX.y, 2.9, 0.2), Vector3((FX.y + x1) / 2.0, y0 + 1.45, cz), granite)
	Mk.box(p, Vector3(ow, 2.9 - oh, 0.2), Vector3(cx, y0 + (oh + 2.9) / 2.0, cz), granite)
	for b: Array in [[x0, FX.x], [FX.y, x1]]:
		Mk.box(p, Vector3(float(b[1]) - float(b[0]), 0.3, 0.03), Vector3((float(b[0]) + float(b[1])) / 2.0, y0 + 0.15, zf - 0.015), base)
	# 들어간 자리: 바닥, 천장(등 셋), 나무 옆벽과 포스터 둘
	Mk.box(p, Vector3(ow, 0.03, zb - zf), Vector3(cx, y0 + 0.005, (zf + zb) / 2.0), Mk.mat(Color("#4a4744"), 0.5))
	Mk.box(p, Vector3(ow, 0.04, zb - zf), Vector3(cx, y0 + oh + 0.02, (zf + zb) / 2.0), Mk.mat(Color("#e9e4db"), 0.8))
	for k in 3:
		Mk.cyl(p, 0.07, 0.01, Vector3(cx - 1.1 + k * 1.1, y0 + oh - 0.004, (zf + zb) / 2.0), Mk.glow(Color("#fff0d6"), 2.4), Vector3.ZERO, -1.0, 16)
	for s: float in [-1.0, 1.0]:
		var wx := (FX.x + 0.03) if s < 0.0 else (FX.y - 0.03)
		Mk.box(p, Vector3(0.06, oh, zb - zf), Vector3(wx, y0 + oh / 2.0, (zf + zb) / 2.0), wood)
		var px := wx - s * 0.05
		var bg := Color("#1c2f6e") if s < 0.0 else Color("#2f5a3a")
		Mk.box(p, Vector3(0.04, 1.3, 0.86), Vector3(px, y0 + 1.35, (zf + zb) / 2.0), Mk.glow(Color("#f6f1e6"), 0.7))
		Mk.box(p, Vector3(0.01, 1.2, 0.76), Vector3(px - s * 0.021, y0 + 1.35, (zf + zb) / 2.0), Mk.glow(bg, 0.6))
		var yaw := 90.0 if s < 0.0 else -90.0
		var fx := px - s * 0.027
		Loft.text(p, "골목 겨울 음악회" if s < 0.0 else "골목 이야기 마당", Vector3(fx, y0 + 1.62, (zf + zb) / 2.0), 0.66, 0.1, ink, Mk.font_b, yaw, false)
		Loft.text(p, "대강당 · 저녁 7시 30분" if s < 0.0 else "소강당 · 저녁 7시", Vector3(fx, y0 + 1.45, (zf + zb) / 2.0), 0.6, 0.06, Color(ink, 0.85), Mk.font_b, yaw, false)
		Loft.text(p, "피아노와 현악 사중주" if s < 0.0 else "우리 동네 오래된 가게 이야기", Vector3(fx, y0 + 1.0, (zf + zb) / 2.0), 0.6, 0.05, Color(ink, 0.75), Mk.font_b, yaw, false)
	# 유리문 넷 (가운데 둘에 밀대), 위 채광창, 옆 나무판
	for k in 5:
		Mk.box(p, Vector3(0.05, oh, 0.08), Vector3(-7.0 + k * 0.725, y0 + oh / 2.0, zb), steel)
	Mk.box(p, Vector3(2.95, 0.06, 0.08), Vector3(cx, y0 + 2.2, zb), steel)
	Mk.box(p, Vector3(2.9, oh, 0.012), Vector3(cx, y0 + oh / 2.0, zb), gl)
	for x: float in [-6.0, -5.1]:
		Mk.cyl(p, 0.016, 0.5, Vector3(x, y0 + 1.05, zb - 0.06), Mk.chrome(), Vector3(0, 0, 90), -1.0, 10)
	for b: Array in [[FX.x + 0.06, -7.025], [-4.075, FX.y - 0.06]]:
		Mk.box(p, Vector3(float(b[1]) - float(b[0]), oh, 0.06), Vector3((float(b[0]) + float(b[1])) / 2.0, y0 + oh / 2.0, zb), wood)
	# 유리 너머 밝은 로비 한쪽: 빨간 바닥, 따뜻한 벽의 안내 글, 천장 등
	var zr := zb + 1.3  # 하늘 벽(z 14.2) 앞
	Mk.box(p, Vector3(ow, 0.02, zr - zb), Vector3(cx, y0 + 0.01, (zb + zr) / 2.0), Mk.mat(Color("#6a2a2e"), 0.9))
	Mk.box(p, Vector3(ow, 0.02, zr - zb), Vector3(cx, y0 + oh + 0.3, (zb + zr) / 2.0), Mk.mat(Color("#e9e4db"), 0.8))
	Mk.box(p, Vector3(ow, oh + 0.3, 0.04), Vector3(cx, y0 + (oh + 0.3) / 2.0, zr), Mk.glow(Color("#efe0c4"), 1.0))
	for s: float in [-1.0, 1.0]:
		Mk.box(p, Vector3(0.04, oh + 0.3, zr - zb), Vector3(cx + s * ow / 2.0, y0 + (oh + 0.3) / 2.0, (zb + zr) / 2.0), Mk.mat(Color("#d8c7a8"), 0.8))
	Mk.box(p, Vector3(1.8, 0.02, 0.6), Vector3(cx, y0 + oh + 0.28, (zb + zr) / 2.0), Mk.glow(Color("#fff2dc"), 1.6))
	Loft.text(p, "대강당 · 소강당", Vector3(cx, y0 + 1.9, zr - 0.025), 1.6, 0.2, Color("#5a3a24"), Mk.font_b, 180.0, false)
	Mk.box(p, Vector3(0.6, 1.0, 0.04), Vector3(cx + 0.9, y0 + 0.9, zr - 0.5), Mk.mat(Color("#16285e"), 0.6), Vector3(0, 20, 0))
	# 차양: 길 쪽으로 1 m, 앞면에 이름, 밑에 등 셋, 벽에서 당기는 쇠줄
	var cy := y0 + 2.68
	Mk.box(p, Vector3(ow + 0.7, 0.14, 1.0), Vector3(cx, cy, zf - 0.5), steel)
	Mk.box(p, Vector3(ow + 0.6, 0.01, 0.9), Vector3(cx, cy - 0.072, zf - 0.5), Mk.mat(Color("#e9e4db"), 0.7))
	Loft.text(p, "골목 문화회관", Vector3(cx, cy, zf - 1.004), 2.6, 0.1, ink, Mk.font_b, 180.0, false)
	for k in 3:
		Mk.cyl(p, 0.06, 0.01, Vector3(cx - 1.2 + k * 1.2, cy - 0.078, zf - 0.5), Mk.glow(Color("#fff0d6"), 2.4), Vector3.ZERO, -1.0, 16)
	for s: float in [-1.0, 1.0]:
		Mk.tube(p, [Vector3(cx + s * (ow / 2.0 + 0.2), y0 + 3.5, zf - 0.02), Vector3(cx + s * (ow / 2.0 + 0.2), cy + 0.07, zf - 0.95)], 0.012, steel)
	# 세로 간판 (두 창 사이), 벽에 붙인 쇠 받침 둘
	var bx := -5.45
	var bz := zf - 0.45
	Mk.box(p, Vector3(0.12, 2.62, 0.72), Vector3(bx, y0 + 4.6, bz), steel)
	Mk.box(p, Vector3(0.14, 2.5, 0.62), Vector3(bx, y0 + 4.6, bz), Mk.glow(Color("#f3efe6"), 0.9))
	for s: float in [-1.0, 1.0]:
		Loft.text(p, "문\n화\n회\n관", Vector3(bx + s * 0.073, y0 + 4.6, bz), 0.42, 2.1, Color("#8c1622"), Mk.font_b, 90.0 * s, false)
	for y: float in [3.8, 5.4]:
		Mk.box(p, Vector3(0.06, 0.06, 0.12), Vector3(bx, y0 + y, zf - 0.06), steel)
	# 화분 둘 (작은 측백)
	for x: float in [FX.x - 0.35, FX.y + 0.35]:
		Mk.cyl(p, 0.25, 0.5, Vector3(x, y0 + 0.25, zf - 0.3), Mk.mat(Color("#3a3835"), 0.6), Vector3.ZERO, 0.2, 20)
		Mk.cone(p, 0.22, 0.9, Vector3(x, y0 + 0.95, zf - 0.3), Mk.mat(Color("#2f5a32"), 0.85))
		Mk.cone(p, 0.17, 0.6, Vector3(x, y0 + 1.25, zf - 0.3), Mk.mat(Color("#3a6a3a"), 0.85))
