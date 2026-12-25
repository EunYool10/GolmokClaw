class_name ControlRoom
extends Node3D
const Lux := preload("res://scripts/lux.gd")
## 3층 상황실 (1.8). CCTV cameras all round the building, a video wall that shows them live and the
## operator's console, where one camera at a time can be turned and zoomed. Each camera is a
## SubViewport with its own Camera3D. While you are on 3층 they are redrawn one per frame; the one
## on the console is redrawn every frame while you sit at it. Elsewhere none of them draw.

signal note(msg: String)

const O3 := Vector3(80, 0, 0)
const BASE_FOV := 54.0
## 1.14.2: screens that show a live feed sit on LAYER_LIVE; a still picture in the same place sits on
## LAYER_STILL. The camera in this room sees the stills, every other camera the live screens, so no feed
## is ever drawn into a picture of itself (phones refused that, and it broke the picture).
const LAYER_LIVE := 1 << 12
const LAYER_STILL := 1 << 11
const SMALL := Vector2i(320, 180)
const BIG := Vector2i(768, 432)
## [name, kind, mount point, which way the surface faces, looks at, pan range in degrees
## (0 = fixed), pendant length for ceiling mounts]
const CAMS := [
	["1층 매장 입구", "bullet", Vector3(4.6, 2.8, 4.445), Vector3(0, 0, -1), Vector3(0.6, 1.0, 1.4), 60.0],
	["1층 매장 안쪽", "dome", Vector3(-4.1, 2.72, 2.5), Vector3(0, -1, 0), Vector3(0.8, 0.9, -0.3), 170.0, 0.8],
	["직원 통로", "dome", Vector3(-1.5, 2.9, -3.55), Vector3(0, -1, 0), Vector3(-1.1, 0.9, -1.3), 170.0],
	["지하 창고", "bullet", Vector3(-42.998, 2.3, -1.95), Vector3(1, 0, 0), Vector3(-38.6, 0.6, 1.2), 60.0],
	["2층 쉼터", "turret", Vector3(42.3, 2.7, 2.1), Vector3(0, -1, 0), Vector3(39.0, 0.8, -1.6), 170.0],
	["2층 놀이방", "dome", Vector3(39.3, 2.7, -8.15), Vector3(0, -1, 0), Vector3(41.0, 0.8, -4.0), 170.0],
	["경품 카운터", "pinhole", Vector3(41.55, 2.3, -8.448), Vector3(0, 0, 1), Vector3(40.0, 1.0, -6.6), 0.0],
	["가게 앞 골목", "housing", Vector3(4.3, 2.95, 4.578), Vector3(0, 0, 1), Vector3(-2.5, 0.6, 7.2), 70.0],
	["골목 전봇대", "bullet", Vector3(-0.045, 2.95, 5.6), Vector3(-1, 0, 0), Vector3(-6.5, 0.5, 6.6), 60.0],
	["EPS실", "dome", Vector3(-35.3, 2.6, 0.0), Vector3(0, -1, 0), Vector3(-36.8, 0.8, 1.3), 170.0],
	["3층 상황실", "dome", Vector3(83.4, 3.0, 2.9), Vector3(0, -1, 0), Vector3(80.0, 1.0, -2.0), 170.0],
	["지하 계단", "dome", Vector3(-38.1, 2.6, 0.3), Vector3(0, -1, 0), Vector3(-37.4, 1.0, -1.3), 170.0],
	["지하 창고 안쪽", "bullet", Vector3(-38.0, 2.3, 2.198), Vector3(0, 0, -1), Vector3(-41.5, 0.6, -0.8), 60.0],
	["2층 계단", "dome", Vector3(41.3, 2.7, -2.1), Vector3(0, -1, 0), Vector3(42.2, 0.5, -1.4), 170.0],
	["골목 오른쪽", "bullet", Vector3(0.045, 2.95, 5.6), Vector3(1, 0, 0), Vector3(6.5, 0.5, 6.6), 60.0],
	["골목 슈퍼 앞", "housing", Vector3(8.82, 2.98, 4.86), Vector3(0, 0, 1), Vector3(4.0, 0.6, 7.6), 60.0],
	["세탁소 앞", "housing", Vector3(-8.0, 2.98, 4.86), Vector3(0, 0, 1), Vector3(-2.2, 0.6, 7.8), 60.0],
	["골목 포장마차", "bullet", Vector3(-2.4, 2.6, 11.4), Vector3(0, 0, -1), Vector3(1.0, 0.9, 9.0), 60.0],
	["골목 슈퍼 안", "dome", Vector3(5.45, 2.19, 0.62), Vector3(0, -1, 0), Vector3(7.3, 0.8, 3.9), 170.0],
	["3층 서버실", "dome", Vector3(91.0, 2.17, 1.12), Vector3(0, -1, 0), Vector3(90.8, 0.9, -2.2), 170.0],
	["3.5층", "dome", Vector3(92.6, 5.39, 2.6), Vector3(0, -1, 0), Vector3(89.6, 2.9, -0.8), 170.0],
	# 1.24.4: 골목 문화회관 (로비 · 대강당 · 무대 뒤 · 소강당). 그 화면을 그릴 때만 문화회관을 잠깐 보이게 한다 (_aud_need)
	["문화회관 로비", "dome", Vector3(151.0, 11.0, 23.0), Vector3(0, -1, 0), Vector3(162.0, 2.25, 19.0), 170.0, 1.2],
	["로비 정문 쪽", "bullet", Vector3(152.0, 4.6, 16.46), Vector3(0, 0, 1), Vector3(158.0, 2.25, 23.0), 60.0],
	["로비 안내 데스크", "bullet", Vector3(168.0, 5.0, 23.98), Vector3(0, 0, -1), Vector3(165.5, 2.6, 21.5), 60.0],
	["대강당 천장", "dome", Vector3(160.0, 11.0, 3.0), Vector3(0, -1, 0), Vector3(160.0, 0.5, 7.0), 170.0, 1.5],
	["대강당 객석 왼쪽", "bullet", Vector3(150.7, 5.0, -3.98), Vector3(0, 0, 1), Vector3(157.0, 0.8, 9.0), 60.0],
	["대강당 객석 오른쪽", "bullet", Vector3(169.3, 5.0, -3.98), Vector3(0, 0, 1), Vector3(163.0, 0.8, 9.0), 60.0],
	["대강당 발코니", "bullet", Vector3(169.94, 8.95, 14.0), Vector3(-1, 0, 0), Vector3(160.0, 6.9, 9.0), 60.0],
	["대강당 무대", "bullet", Vector3(168.5, 5.0, -4.42), Vector3(0, 0, -1), Vector3(159.0, 1.2, -9.0), 60.0],
	["서쪽 무대 뒤", "dome", Vector3(148.85, 3.8, -11.7), Vector3(0, -1, 0), Vector3(148.85, 1.6, -4.0), 170.0],
	["분장실", "dome", Vector3(147.5, 3.8, -3.4), Vector3(0, -1, 0), Vector3(143.5, 1.4, -7.5), 170.0],
	["동쪽 무대 뒤", "dome", Vector3(171.15, 3.8, -11.7), Vector3(0, -1, 0), Vector3(171.15, 1.6, -4.0), 170.0],
	["공연 준비실", "dome", Vector3(172.5, 3.8, -7.85), Vector3(0, -1, 0), Vector3(176.0, 1.4, -11.0), 170.0],
	["소강당 무대", "dome", Vector3(180.0, 6.5, 4.0), Vector3(0, -1, 0), Vector3(180.0, 0.95, 1.0), 170.0, 0.6],
	["소강당 객석", "dome", Vector3(180.0, 6.5, 10.0), Vector3(0, -1, 0), Vector3(180.0, 1.5, 6.0), 170.0, 0.6],
	["소강당 무대 뒤", "dome", Vector3(186.4, 3.75, -0.95), Vector3(0, -1, 0), Vector3(176.0, 1.4, -0.95), 170.0],
	["소강당 준비실", "dome", Vector3(178.0, 3.75, -2.2), Vector3(0, -1, 0), Vector3(181.0, 1.4, -6.5), 170.0],
	# 1.26.0: 3.5층 회의 구역 (Wing35): 복도 끝 벽과 회의실마다 하나
	["3.5층 복도", "bullet", Vector3(131.995, 5.05, 1.55), Vector3(-1, 0, 0), Vector3(100.0, 3.0, 1.55), 60.0],
	["3.5층 제1회의실", "dome", Vector3(99.6, 5.39, -0.2), Vector3(0, -1, 0), Vector3(96.6, 3.1, -4.3), 170.0],
	["3.5층 제2회의실", "dome", Vector3(104.6, 5.39, -0.2), Vector3(0, -1, 0), Vector3(102.95, 3.1, -4.4), 170.0],
	["3.5층 세미나실", "dome", Vector3(114.0, 5.39, -0.2), Vector3(0, -1, 0), Vector3(110.0, 3.1, -3.9), 170.0],
	["3.5층 회의실 3", "dome", Vector3(115.2, 5.39, -0.2), Vector3(0, -1, 0), Vector3(116.5, 3.1, -5.0), 170.0],
	["3.5층 회의실 4", "dome", Vector3(121.9, 5.39, -0.2), Vector3(0, -1, 0), Vector3(120.8, 3.1, -4.4), 170.0],
	["3.5층 회의실 8", "dome", Vector3(123.4, 5.39, -0.2), Vector3(0, -1, 0), Vector3(124.7, 3.1, -4.6), 170.0],
	["3.5층 대회의실", "dome", Vector3(108.0, 5.39, 8.3), Vector3(0, -1, 0), Vector3(110.75, 3.1, 5.7), 170.0],
	["3.5층 회의실 5", "dome", Vector3(119.0, 5.39, 7.6), Vector3(0, -1, 0), Vector3(117.5, 3.1, 5.8), 170.0],
	["3.5층 회의실 6", "dome", Vector3(120.0, 5.39, 7.4), Vector3(0, -1, 0), Vector3(121.35, 3.1, 6.0), 170.0],
	["3.5층 회의실 7", "dome", Vector3(124.0, 5.39, 8.3), Vector3(0, -1, 0), Vector3(128.0, 3.1, 5.7), 170.0],
]
## 1.24.4: 문화회관 카메라인지 (문화회관은 그 안에 있을 때만 보인다)
static func _is_aud(k: int) -> bool:
	return k >= 0 and k < CAMS.size() and (CAMS[k][2] as Vector3).x > 140.0
## The remote panel at the fifth desk: rows 0-10 are the breakers of EPS실, then the fire alarm and the
## alarm valve test, then (1.11.0) open every door / shut every door.
const BMS_ROWS := 15
## Doors the panel opens and shuts together. Only doors you could open yourself open (도감 gates,
## EPS실 permission); a door with you standing in its swing stays open.
const REMOTE_DOORS := ["staff", "room", "up", "locker_door", "eps", "dev"]
const TICKER := "골목 뽑기방 통합 관제 상황실   ·   카메라 %d대 실시간 녹화 중   ·   이상 없음   ·   오늘도 안전한 하루 되세요"
const FEED_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D feed : source_color, filter_linear;
uniform float seed = 0.0;
uniform float lit = 1.15;
void fragment() {
	vec3 c = texture(feed, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 0.82);
	vec2 g = floor(UV * vec2(320.0, 180.0));
	float n = fract(sin(dot(g + vec2(floor(TIME * 20.0) * 3.17, seed), vec2(12.9898, 78.233))) * 43758.5453);
	c *= 1.0 + (n - 0.5) * 0.08;
	vec2 d = UV - 0.5;
	c *= 1.0 - dot(d, d) * 0.4;
	ALBEDO = c * lit;
}
"""

var fl: Floors
var feeds: Array = []
var sel := 0
var active := false
var ins := false
var lights_on := true
var _pw_lights := true
var _seat := 0
var sel_mat: ShaderMaterial
var _panel_mats: Array = []
var _panels: Array = []
var _lamps: Array = []
var _lamp_mat: StandardMaterial3D
var _rockers: Array = []
var _ticker_vp: SubViewport
var _ticker_l: Label
var _clock_l: Label3D
## 큰 화면의 비상벨 알림 (1.19.0)
var _bell_vp: SubViewport
var _bell_cv: Control
var _bell_mi: MeshInstance3D
var _bell_sg := ""
var _fire_sign := false
var _blink: Array = []
var _doors: Dictionary = {}
var _bars: Array = []
var _rng := RandomNumberGenerator.new()
var _next := 0
var _frame := 0
var _sec := 0.0
var _blink_t := 0.0
var bsel := -1  # 1.23.1: 큰 제어 화면(Tablet 책상 "bms")에서 누르므로 고른 줄이 없다. 시험이 고를 때만 쓴다
## 녹화 다시 보기 (1.14.0): 재생 중인지, 녹화 속 내 모습을 카메라가 따라가는지.
var rp := false
var follow := true
var _follow_t := 0.0
# 앞 벽 모니터: 같이 놀기 서버의 실제 상태 (서버 상태 화면과 같은 내용)
var _srv_vp: SubViewport
var _srv_cv: Control
var _srv_http: HTTPRequest
var _srv: Dictionary = {}
var _srv_got := 0
var _srv_fail := 0
var _srv_t := 0.0
var _srv_d := 0.0
# 그 옆 모니터 (1.12.1): 지금 있는 곳의 날씨
var _wx_vp: SubViewport
var _wx_cv: Control
var _wx_d := 0.0
var _wx_seen := -1.0
static var _sh: Shader
## The feeds' own look (1.14.2): the shop's sky, light and colour, without the screen-space shading
## (ambient occlusion, bounced light) and glow. At 320 × 180, drawn now and then with nothing to smooth
## it over frames, that shading came out as white and black dots all over the picture.
var _feed_env: Environment
# 1.14.2 새 단장: the event log, the power line and the room's numbers on the new tiles
const LOG_LINES := ["순찰 완료 · 이상 없음", "녹화 상태 확인", "UPS 배터리 점검 · 정상", "정수기 필터 상태 정상",
	"냉방 24°C 운전 중", "비상 방송 시험 · 정상", "출입 기록 정리", "저장 공간 정리 · 63%"]
const DOOR_NAMES := {"staff": "1층 STAFF 문", "room": "1층 안쪽 방", "up": "2층 문", "locker_door": "사물함 방", "eps": "EPS실"}
var _log: Array = []
var _log_t := 20.0
var _kw: Array = []
var _temp := 23.4
var _hum := 45.0
var _stand_l: Label3D
var _pa := 0.4
## 방송 (1.14.2): until when each zone's speakers are busy, the charger's first radio (gone while you
## carry it)
var _pa_until: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var radio_slot: Node3D
## 1.20.0: 넓힌 홀 · 서버실 · 3.5층과 그 화면들
var annex: Annex
var map_mat: Material


static func P(v: Vector3) -> Vector3:
	return O3 + v


func build() -> void:
	Mk.load_fonts()
	_rng.seed = 1808
	for i in CAMS.size():
		_camera(i)
		_bars.append(_rng.randf_range(0.3, 0.9))
	sel_mat = _feed_mat((feeds[0].vp as SubViewport).get_texture(), 99.0)
	for k in ["status", "map", "rec", "bms_e", "bms_m", "bms_f", "log", "env", "doors", "pa", "wc"]:
		_panel_mats.append(_panel(k))
	var now: float = Time.get_unix_time_from_system() + float(Time.get_time_zone_from_system().bias) * 60.0
	for k in 6:
		var t := Time.get_datetime_dict_from_unix_time(int(now) - (6 - k) * 517)
		_log.push_front(["%02d:%02d" % [t.hour, t.minute], "CAM %02d 움직임 감지" % (k * 3 + 2) if k % 2 == 0 else LOG_LINES[k]])
	for k in 40:
		_kw.append(clampf(5.2 + sin(k * 0.4) * 0.8 + _rng.randf_range(-0.3, 0.3), 3.4, 7.6))
	_room()
	_wall()
	_wings()
	_consoles()
	_desks()
	annex = Annex.new()
	annex.cr = self
	annex.fl = fl
	add_child(annex)
	annex.build()
	_server_tv()
	_weather_tv()
	_weather_ctl()
	_hvac_ctl()
	_credits_tv()
	_machines()
	_stair_doors()
	_pole_box()


# --- cameras ------------------------------------------------------------------------------

static func _surface(nrm: Vector3) -> Basis:
	var z := nrm.normalized()
	var y := Vector3.UP if absf(z.y) < 0.9 else Vector3(0, 0, -1)
	var x := y.cross(z).normalized()
	return Basis(x, z.cross(x), z)


func _camera(i: int) -> void:
	var c: Array = CAMS[i]
	var kind: String = c[1]
	var at: Vector3 = c[2]
	var nrm: Vector3 = c[3]
	var white := Mk.mat(Color("#eceeef"), 0.4)
	var grey := Mk.mat(Color("#b9bdc2"), 0.4, 0.3)
	var black := Mk.mat(Color("#141518"), 0.35, 0.2)
	var lens := Mk.mat(Color("#0b1020"), 0.05, 0.6)
	var ir := Mk.mat(Color("#3a0d10"), 0.2)
	var root := Node3D.new()
	add_child(root)
	var mn := Node3D.new()
	mn.position = at
	mn.basis = _surface(nrm)
	root.add_child(mn)
	var head := Node3D.new()
	root.add_child(head)
	var lens_off := Vector3(0, 0, -0.07)
	var tmin := -60.0
	var tmax := 10.0
	match kind:
		"dome":
			var drop: float = c[6] if c.size() > 6 else 0.0
			if drop > 0.0:
				Mk.cyl(mn, 0.018, drop, Vector3(0, 0, -drop / 2.0), white, Vector3(90, 0, 0), -1.0, 12)
				Mk.cyl(mn, 0.076, 0.02, Vector3(0, 0, -0.01), white, Vector3(90, 0, 0), -1.0, 28)
			Mk.cyl(mn, 0.078, 0.045, Vector3(0, 0, 0.0225), white, Vector3(90, 0, 0), -1.0, 32)
			Mk.cyl(mn, 0.07, 0.006, Vector3(0, 0, 0.046), grey, Vector3(90, 0, 0), -1.0, 32)
			Mk.sph(mn, 0.062, Vector3(0, 0, 0.045), Mk.glass(Color(0.06, 0.06, 0.08, 0.62)), Vector3.ONE, 24)
			head.position = at + mn.basis * Vector3(0, 0, 0.06)
			Mk.sph(head, 0.03, Vector3.ZERO, black, Vector3.ONE, 16)
			Mk.cyl(head, 0.016, 0.022, Vector3(0, 0, -0.028), black, Vector3(90, 0, 0), -1.0, 16)
			Mk.cyl(head, 0.011, 0.002, Vector3(0, 0, -0.04), lens, Vector3(90, 0, 0), -1.0, 16)
			lens_off = Vector3(0, 0, -0.08)
			tmin = -88.0
			tmax = -3.0
		"turret":
			Mk.cyl(mn, 0.072, 0.022, Vector3(0, 0, 0.011), white, Vector3(90, 0, 0), -1.0, 32)
			Mk.cyl(mn, 0.066, 0.03, Vector3(0, 0, 0.037), white, Vector3(90, 0, 0), -1.0, 32)
			head.position = at + mn.basis * Vector3(0, 0, 0.068)
			Mk.sph(head, 0.046, Vector3.ZERO, Mk.mat(Color("#e4e6e8"), 0.35), Vector3.ONE, 22)
			Mk.cyl(head, 0.033, 0.014, Vector3(0, 0, -0.04), black, Vector3(90, 0, 0), -1.0, 22)
			Mk.cyl(head, 0.017, 0.003, Vector3(0, 0, -0.048), lens, Vector3(90, 0, 0), -1.0, 18)
			for k in 6:
				var a := TAU * k / 6.0
				Mk.sph(head, 0.0035, Vector3(cos(a) * 0.025, sin(a) * 0.025, -0.0475), ir, Vector3.ONE, 6)
			lens_off = Vector3(0, 0, -0.065)
			tmin = -88.0
			tmax = 0.0
		"bullet":
			Mk.cyl(mn, 0.042, 0.012, Vector3(0, 0, 0.006), white, Vector3(90, 0, 0), -1.0, 24)
			Mk.cyl(mn, 0.012, 0.12, Vector3(0, 0, 0.07), white, Vector3(90, 0, 0), -1.0, 12)
			Mk.sph(mn, 0.018, Vector3(0, 0, 0.135), grey, Vector3.ONE, 12)
			head.position = at + mn.basis * Vector3(0, 0, 0.135)
			Mk.box(head, Vector3(0.02, 0.03, 0.02), Vector3(0, 0.02, 0), white)
			Mk.cyl(head, 0.034, 0.21, Vector3(0, 0.052, -0.05), white, Vector3(90, 0, 0), -1.0, 24)
			Mk.box(head, Vector3(0.082, 0.005, 0.25), Vector3(0, 0.09, -0.065), white)
			Mk.cyl(head, 0.031, 0.008, Vector3(0, 0.052, -0.156), black, Vector3(90, 0, 0), -1.0, 24)
			Mk.cyl(head, 0.013, 0.003, Vector3(0, 0.052, -0.161), lens, Vector3(90, 0, 0), -1.0, 18)
			for k in 6:
				var a := TAU * k / 6.0 + 0.5
				Mk.sph(head, 0.003, Vector3(cos(a) * 0.022, 0.052 + sin(a) * 0.022, -0.1605), ir, Vector3.ONE, 6)
			lens_off = Vector3(0, 0.052, -0.17)
			tmin = -70.0
		"housing":
			Mk.box(mn, Vector3(0.07, 0.12, 0.012), Vector3(0, 0, 0.006), grey)
			Mk.box(mn, Vector3(0.03, 0.03, 0.24), Vector3(0, -0.02, 0.13), grey)
			Mk.box(mn, Vector3(0.026, 0.06, 0.026), Vector3(0, 0.0, 0.24), grey)
			Mk.sph(mn, 0.016, Vector3(0, 0.035, 0.24), grey, Vector3.ONE, 12)
			head.position = at + mn.basis * Vector3(0, 0.035, 0.24)
			Mk.box(head, Vector3(0.03, 0.025, 0.05), Vector3(0, 0.018, 0), grey)
			Mk.box(head, Vector3(0.1, 0.09, 0.3), Vector3(0, 0.075, -0.06), Mk.mat(Color("#d9dcdf"), 0.45))
			Mk.box(head, Vector3(0.13, 0.008, 0.36), Vector3(0, 0.124, -0.08), white)
			Mk.box(head, Vector3(0.084, 0.072, 0.004), Vector3(0, 0.075, -0.211), black)
			Mk.cyl(head, 0.022, 0.004, Vector3(0, 0.075, -0.213), lens, Vector3(90, 0, 0), -1.0, 20)
			Mk.cyl(head, 0.007, 0.03, Vector3(0, 0.06, 0.1), black, Vector3(90, 0, 0), -1.0, 10)
			lens_off = Vector3(0, 0.075, -0.225)
		"pinhole":
			Mk.box(mn, Vector3(0.034, 0.034, 0.004), Vector3(0, 0, 0.002), Mk.mat(Color("#2b2c30"), 0.5))
			Mk.cyl(mn, 0.0045, 0.006, Vector3(0, 0, 0.007), black, Vector3(90, 0, 0), -1.0, 12)
			Mk.sph(mn, 0.0028, Vector3(0, 0, 0.0095), lens, Vector3.ONE, 8)
			head.position = at + mn.basis * Vector3(0, 0, 0.012)
			lens_off = Vector3(0, 0, -0.01)
			tmin = -45.0
			tmax = 5.0
	if at.z > 4.5 and absf(at.x) < 20.0:
		fl._layer_all(root)
	elif fl.area_of(at) == "super":
		fl._set_layer(root, Floors.SU_LAYER)
	var dir := ((c[4] as Vector3) - head.position).normalized()
	# the feed
	var vp := SubViewport.new()
	vp.size = SMALL
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.mesh_lod_threshold = 4.0
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var cam := Camera3D.new()
	cam.cull_mask = _mask(at, false)
	cam.near = 0.02
	cam.far = 30.0
	vp.add_child(cam)
	cam.current = true
	var ov := Control.new()
	ov.size = Vector2(SMALL)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp.add_child(ov)
	_osd(ov, "CAM %02d  %s" % [i + 1, c[0]], Vector2(8, 5), HORIZONTAL_ALIGNMENT_LEFT, Color.WHITE)
	var tl := _osd(ov, "", Vector2(8, 5), HORIZONTAL_ALIGNMENT_RIGHT, Color.WHITE)
	var rec := _osd(ov, "● REC", Vector2(8, 156), HORIZONTAL_ALIGNMENT_LEFT, Color("#ff5a4a"))
	var pz := _osd(ov, "", Vector2(8, 156), HORIZONTAL_ALIGNMENT_RIGHT, Color("#ffd65a"))
	var ev := _osd(ov, "", Vector2(8, 134), HORIZONTAL_ALIGNMENT_CENTER, Color("#7dff9a"))
	var f := {"vp": vp, "cam": cam, "ov": ov, "head": head, "at": at, "lens": lens_off, "tl": tl, "rec": rec, "pz": pz, "ev": ev,
		"yaw0": atan2(-dir.x, -dir.z), "pan": 0.0, "tilt0": rad_to_deg(asin(clampf(dir.y, -1.0, 1.0))), "zoom": 1,
		"tmin": tmin, "tmax": tmax, "range": float(c[5])}
	f.tilt = f.tilt0
	f.mat = _feed_mat(vp.get_texture(), float(i) * 7.3)
	feeds.append(f)
	_aim(i)


## What a feed camera at `at` draws: never your own name tag or held food; the replay figures only while
## replaying (and then not you); in this room the stills in place of the live screens.
static func _mask(at: Vector3, replay: bool) -> int:
	var m := 0xFFFFF & ~(Mirror.LAYER_SELF_TAG | Mirror.LAYER_FP | (Mirror.LAYER_SELF if replay else Mirror.LAYER_REC))
	return m & ~LAYER_LIVE if at.x > 60.0 else m & ~LAYER_STILL


func _osd(par: Control, text: String, pos: Vector2, al: HorizontalAlignment, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(304, 18)
	l.horizontal_alignment = al
	l.add_theme_font_override("font", Mk.dot_b if Mk.dot_b != null else Mk.ui)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 4)
	par.add_child(l)
	return l


func _feed_mat(tex: Texture2D, seed: float) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = FEED_SHADER
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("feed", tex)
	m.set_shader_parameter("seed", seed)
	return m


## Points camera i where its pan and tilt say, and its feed with it.
func _aim(i: int) -> void:
	var f: Dictionary = feeds[i]
	var b := Basis.from_euler(Vector3(deg_to_rad(float(f.tilt)), float(f.yaw0) + deg_to_rad(float(f.pan)), 0.0))
	var head: Node3D = f.head
	head.basis = b
	var cam: Camera3D = f.cam
	cam.global_transform = Transform3D(b, head.position + b * (f.lens as Vector3))
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(BASE_FOV) / 2.0) / float(f.zoom)))
	var pz: Label = f.pz
	if rp:
		return
	if (ins or tab_on) and i == sel:
		if float(f.range) <= 0.0:
			pz.text = "고정 카메라  ×%d" % int(f.zoom)
		else:
			pz.text = "좌우 %+d°  상하 %d°  ×%d" % [roundi(float(f.pan)), roundi(float(f.tilt)), int(f.zoom)]
	else:
		pz.text = ""


func _turn(dp: float, dt: float) -> bool:
	var f: Dictionary = feeds[sel]
	var r: float = f.range
	if r <= 0.0:
		return false
	f.pan = clampf(float(f.pan) + dp, -r, r)
	f.tilt = clampf(float(f.tilt) + dt, float(f.tmin), float(f.tmax))
	_aim(sel)
	return true


func select(i: int) -> void:
	var old := sel
	sel = posmod(i, feeds.size())
	sel_mat.set_shader_parameter("feed", (feeds[sel].vp as SubViewport).get_texture())
	_size(old)
	_size(sel)
	_aim(old)
	_aim(sel)
	Sfx.play("click")
	_redraw_panels()


var tab_on := false
var _tab_was := false


func on_tablet(on: bool) -> void:
	if on == tab_on:
		return
	tab_on = on
	if on:
		_tab_was = active
		_feed_look()
		active = true
	elif not _tab_was:
		active = false
	_size(sel)
	_aim(sel)


## 1.24.4: 문화회관 카메라 화면을 그리는 동안만 문화회관을 보이게 한다 (안 움직이게: 소리 · 막 · 조명은 그대로)
var _aud_hold := 0
var _aud_peeked := false


func _aud_need() -> void:
	var a: Node3D = fl.get("aud")
	if a == null:
		return
	_aud_hold = 2
	if not a.visible:
		a.visible = true
		a.set_process(false)
		_aud_peeked = true


func _aud_tick() -> void:
	if not _aud_peeked:
		return
	if _aud_hold > 0:
		_aud_hold -= 1
		return
	_aud_peeked = false
	var a: Node3D = fl.get("aud")
	if a == null:
		return
	a.set_process(true)
	if str(fl.get_parent().get("area")) != "aud":
		a.visible = false


func _size(i: int) -> void:
	var f: Dictionary = feeds[i]
	var vp: SubViewport = f.vp
	var ov: Control = f.ov
	if (ins or tab_on) and i == sel:
		vp.size = BIG
		ov.scale = Vector2.ONE * (float(BIG.x) / SMALL.x)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		vp.size = SMALL
		ov.scale = Vector2.ONE
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE if active else SubViewport.UPDATE_DISABLED


# --- what main.gd calls ---------------------------------------------------------------------

## The shop's environment as it is now (after the intro), less the effects that turn to noise in the feeds.
func _feed_look() -> void:
	if _feed_env != null:
		return
	var e: Environment = fl.get_parent().get("env")
	if e == null:
		return
	_feed_env = e.duplicate()
	_feed_env.ssao_enabled = false
	_feed_env.ssil_enabled = false
	_feed_env.glow_enabled = false
	_feed_env.ssr_enabled = false
	_feed_env.sdfgi_enabled = false
	_feed_env.tonemap_exposure = maxf(e.tonemap_exposure, 1.15)
	for f in feeds:
		(f.cam as Camera3D).environment = _feed_env


## You came up to 3층 or left it: the feeds only draw while you are here.
func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	if on:
		_feed_look()
		_aud_need()
	for f in feeds:
		(f.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE if on else SubViewport.UPDATE_DISABLED
	_ticker_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if on:
		_tick_second()
		if annex != null:
			annex.wake()


func on_mode(m: String, what: String) -> void:
	var was := ins
	ins = m == "inspect" and what == "cctv"
	if not ins and rp:
		_replay(false)
	if ins != was:
		_size(sel)
		_aim(sel)


func keys(pad: bool) -> Array:
	if rp:
		var rk: Array = [[["←", "→"], "15초 앞 · 뒤로", ""], [["↑", "↓"], "빠르게 · 멈춤", ""], [["A"] if pad else ["E"], "다음 카메라", "cc_next"],
			[["RB"] if pad else ["F"], "따라가기 " + ("끄기" if follow else "켜기"), "cc_follow"], [["X"] if pad else ["R"], "실시간으로", "cc_rec"], [["B"] if pad else ["Q"], "돌아가기", "back"]]
		return rk
	var out: Array = [[["X"] if pad else ["R"], "녹화 다시 보기", "cc_rec"], [["←", "↑", "↓", "→"], "방향 돌리기", ""], [["A"] if pad else ["E"], "다음 카메라", "cc_next"], [["LB"] if pad else ["PgUp"], "이전 카메라", "cc_prev"], [["Y"] if pad else ["C"], "확대", "cc_zoom"]]
	if not pad:
		out.append([["F"], "처음 방향", "cc_home"])
	out.append([["B"] if pad else ["Q"], "돌아가기", "back"])
	return out


func touch_buttons() -> Array:
	if rp:
		return [["cc_b15", "◀ 15초"], ["cc_f15", "15초 ▶"], ["cc_slow", "느리게"], ["cc_fast", "빠르게"], ["cc_next", "카메라 ▶"], ["cc_follow", "따라가기"], ["cc_rec", "실시간"], ["back", "돌아가기"]]
	return [["cc_rec", "녹화"], ["cc_prev", "◀ 카메라"], ["cc_next", "카메라 ▶"], ["cc_l", "←"], ["cc_r", "→"], ["cc_u", "↑"], ["cc_d", "↓"], ["cc_zoom", "확대"], ["back", "돌아가기"]]


## Keys at the console. True when the key was used here.
func input(e: InputEvent) -> bool:
	if (e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo and (e as InputEventKey).physical_keycode == KEY_R) \
			or (e is InputEventJoypadButton and e.is_action_pressed("coin")):
		press("rec")
		return true
	if rp:
		for p in [["m_left", "b15"], ["m_right", "f15"], ["m_fwd", "fast"], ["m_back", "slow"], ["take", "follow"], ["page_next", "follow"]]:
			if e.is_action_pressed(p[0], true):
				press(p[1])
				return true
			if e.is_action_released(p[0]):
				return true
	for p in [["use", "next"], ["page_next", "next"], ["page_prev", "prev"], ["view", "zoom"], ["take", "home"]]:
		if e.is_action_pressed(p[0]):
			press(p[1])
			return true
	for a in ["m_left", "m_right", "m_fwd", "m_back"]:
		if e.is_action_pressed(a):
			if float(feeds[sel].range) <= 0.0:
				note.emit("이 카메라는 방향을 바꿀 수 없어요")
			return true
		if e.is_action_released(a):
			return true
	return false


func press(k: String) -> void:
	var f: Dictionary = feeds[sel]
	var rec: Recorder = fl.get_parent().rec
	match k:
		"rec":
			_replay(not rp)
		"b15", "f15":
			if rp:
				rec.seek(-15.0 if k == "b15" else 15.0)
				Sfx.play("click", -8.0, 1.2 if k == "f15" else 0.9)
				_rp_osd()
		"fast", "slow":
			if rp:
				rec.faster(1 if k == "fast" else -1)
				Sfx.play("click", -8.0)
				_rp_osd()
		"follow":
			follow = not follow
			note.emit("녹화 속 내 모습을 카메라가 " + ("따라가요" if follow else "따라가지 않아요"))
			Sfx.play("click", -6.0)
		"next":
			select(sel + 1)
		"prev":
			select(sel - 1)
		"zoom":
			f.zoom = int(f.zoom) % 4 + 1
			_aim(sel)
			Sfx.play("click", -6.0, 1.3)
		"home":
			f.pan = 0.0
			f.tilt = f.tilt0
			f.zoom = 1
			_aim(sel)
			Sfx.play("click", -6.0, 0.9)
		"l", "r", "u", "d":
			var dp := {"l": 10.0, "r": -10.0}.get(k, 0.0) as float
			var dt := {"u": 6.0, "d": -6.0}.get(k, 0.0) as float
			if not _turn(dp / float(f.zoom), dt / float(f.zoom)):
				note.emit("이 카메라는 방향을 바꿀 수 없어요")


func toggle_lights() -> bool:
	lights_on = not lights_on
	_apply_lights()
	for r in _rockers:
		(r as Node3D).rotation_degrees.x = 0.0 if lights_on else 5.0
	Sfx.play("click")
	return lights_on


## Lights are on when the switch is on and the 3층 breaker in EPS실 is up.
func _apply_lights() -> void:
	var on := lights_on and _pw_lights
	_lamp_mat.emission_enabled = on
	_lamp_mat.albedo_color = Color("#fff6e6") if on else Color("#bdbab2")
	for l in _lamps:
		(l as Light3D).visible = on
	if annex != null and annex.w35 != null:
		annex.w35.set_mains(on)


## Breakers in EPS실: the room's lights, and the cameras with the video wall and monitors.
func set_power(lights_ok: bool, cams_ok: bool) -> void:
	_pw_lights = lights_ok
	_apply_lights()
	var lit := 1.15 if cams_ok else 0.0
	for f in feeds:
		(f.mat as ShaderMaterial).set_shader_parameter("lit", lit)
		(f.ov as Control).visible = cams_ok
	sel_mat.set_shader_parameter("lit", lit)
	annex.big.set_shader_parameter("lit", lit)
	for m in _panel_mats:
		if m is BaseMaterial3D:
			(m as BaseMaterial3D).albedo_color = Color.WHITE if cams_ok else Color.BLACK


## A fire alarm somewhere in the building: the scrolling sign says where, in red.
func set_alarm(on: bool, msg := "") -> void:
	_fire_sign = on
	_ticker_set(msg if on else TICKER % CAMS.size(), Color("#ff3b30") if on else Color("#ff9a2a"))
	_bell_sg = "-"
	if on:
		_log_add("경보 · " + msg.get_slice("   ", 0))
	if on and active:
		note.emit("상황실 전광판: " + msg.get_slice("   ", 0))


var _hold := false


## 화재 때는 상황실 계단 문 두 개가 열린 채로 있다.
func doors_hold(on: bool) -> void:
	if on == _hold:
		return
	_hold = on
	for id in _doors:
		var r: float = _doors[id][1]
		var tw := create_tween()
		tw.tween_property(_doors[id][0], "rotation_degrees:y", r + (80.0 if on else 0.0), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Opens a stair door, and closes it again once you have gone through.
func door_go(id: String) -> void:
	var d: Array = _doors[id]
	var pv: Node3D = d[0]
	var r: float = d[1]
	Sfx.play("door")
	if _hold:
		return
	var tw := create_tween()
	tw.tween_property(pv, "rotation_degrees:y", r + 80.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(1.5)
	tw.tween_property(pv, "rotation_degrees:y", r, 0.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


## 녹화 다시 보기 켜기 · 끄기. 재생 중에는 카메라가 녹화 속 사람만 보고(지금의 나는 안 보임), 화면 글자가 바뀐다.
func _replay(on: bool) -> void:
	var main = fl.get_parent()
	var rec: Recorder = main.rec
	if on and rec.length() < 2.0:
		note.emit("아직 녹화된 게 없어요. 조금 돌아다닌 뒤에 다시 보세요")
		Sfx.play("fail")
		return
	rp = on
	if on:
		rec.start(90.0)
		main._todo("replay")
		note.emit("녹화 다시 보기: 1분 30초 전부터 재생해요 (녹화는 최근 30분까지)")
	else:
		rec.stop()
		note.emit("실시간 화면으로 돌아왔어요")
	for f in feeds:
		(f.cam as Camera3D).cull_mask = _mask(f.at, on)
		(f.ev as Label).text = ""
		(f.rec as Label).text = "● REC"
		(f.rec as Label).add_theme_color_override("font_color", Color("#ff5a4a"))
	Sfx.play("click")
	_rp_osd()
	_tick_second()
	for i in feeds.size():
		_aim(i)


## Replay captions on the feeds: recorded time, ▶ speed, what happened.
func _rp_osd() -> void:
	if not rp:
		return
	var rec: Recorder = fl.get_parent().rec
	var d := Time.get_datetime_dict_from_unix_time(int(rec.at + float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0))
	var ts := "녹화 %02d:%02d:%02d" % [d.hour, d.minute, d.second]
	var sp := "❚❚ 멈춤" if rec.speed == 0 else "▶ 재생 ×%d" % rec.speed
	var left := int(rec.span_end() - rec.at)
	var cap := rec.caption()
	for f in feeds:
		(f.tl as Label).text = ts
		(f.rec as Label).text = sp
		(f.rec as Label).add_theme_color_override("font_color", Color("#7dd3ff"))
		(f.rec as Label).visible = true
		(f.pz as Label).text = ("따라가기 · " if follow else "") + ("지금까지 %d:%02d" % [left / 60, left % 60])
		(f.ev as Label).text = cap


## Picks the camera that sees the recorded me best: same place, in front of the lens, nearest.
func _follow_cam() -> void:
	var rec: Recorder = fl.get_parent().rec
	var mp: Variant = rec.me_at()
	if mp == null:
		return
	var p: Vector3 = mp
	var where := fl.area_of(p)
	var best := -1
	var best_s := 1e9
	for i in feeds.size():
		var f: Dictionary = feeds[i]
		var cam: Camera3D = f.cam
		var cp := cam.global_position
		if fl.area_of(Vector3(cp.x, 0.0, cp.z)) != where:
			continue
		var to := p + Vector3(0, 0.4, 0) - cp
		var dist := to.length()
		var fwd := -cam.global_transform.basis.z
		var ang := rad_to_deg(fwd.angle_to(to.normalized()))
		var s := dist + (0.0 if ang < 32.0 else 20.0 + ang * 0.1)
		if s < best_s:
			best_s = s
			best = i
	if best >= 0 and best != sel:
		var old := sel
		sel = best
		sel_mat.set_shader_parameter("feed", (feeds[sel].vp as SubViewport).get_texture())
		_size(old)
		_size(sel)
		_redraw_panels()


func _process(dt: float) -> void:
	_aud_tick()
	if (ins or tab_on) and _is_aud(sel):
		_aud_need()
	if not active:
		return
	if rp:
		var rec: Recorder = fl.get_parent().rec
		if rec.at_end() and rec.speed > 0:
			_replay(false)
		else:
			_rp_osd()
			_follow_t -= dt
			if follow and _follow_t <= 0.0:
				_follow_t = 0.5
				_follow_cam()
	_srv_tick(dt)
	_wx_tick(dt)
	annex.tick(dt)
	_frame += 1
	if (not ins or _frame % 2 == 0) and not (tab_on and not _tab_was):
		var k := _next % feeds.size()
		_next += 1
		if not ((ins or tab_on) and k == sel):
			if _is_aud(k):
				_aud_need()
			(feeds[k].vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	if ins and not rp:
		var h := Input.get_axis("m_left", "m_right")
		var v := Input.get_axis("m_back", "m_fwd")
		if absf(h) > 0.15 or absf(v) > 0.15:
			var z := float(feeds[sel].zoom)
			_turn(-h * 40.0 * dt / z, v * 28.0 * dt / z)
	_bell_tick()
	_ticker_l.position.x -= dt * 110.0
	if _ticker_l.position.x < -_ticker_l.size.x:
		_ticker_l.position.x = 1024.0
	_sec -= dt
	if _sec <= 0.0:
		_sec = 1.0
		_tick_second()
	_blink_t -= dt
	if _blink_t <= 0.0:
		_blink_t = 0.12
		for m in _blink:
			(m as StandardMaterial3D).emission_energy_multiplier = 2.6 if _rng.randf() > 0.35 else 0.15


static func _now() -> String:
	var d := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d %02d:%02d:%02d" % [d.year, d.month, d.day, d.hour, d.minute, d.second]


func _tick_second() -> void:
	var t := _now()
	var on := int(Time.get_ticks_msec() / 1000) % 2 == 0
	for f in feeds:
		if rp:
			continue
		(f.tl as Label).text = t
		(f.rec as Label).visible = on
	if _clock_l != null:
		_clock_l.text = t.substr(11)
	for i in _bars.size():
		_bars[i] = clampf(float(_bars[i]) + _rng.randf_range(-0.08, 0.08), 0.2, 0.95)
	_kw.append(clampf((float(_kw[-1]) if _kw.size() > 0 else 5.2) + _rng.randf_range(-0.35, 0.35), 3.4, 7.6))
	if _kw.size() > 40:
		_kw.pop_front()
	if fl.hvac != null:
		var hv: Dictionary = fl.hvac.info(2)
		_temp = float(hv.room)
		_stand_l.text = ("%d°" % int(hv.set)) if bool(hv.on) else "--"
	_hum = clampf(_hum + _rng.randf_range(-0.4, 0.4), 41.0, 49.0)
	_pa = clampf(_pa + _rng.randf_range(-0.2, 0.2), 0.15, 0.75)
	_log_t -= 1.0
	if _log_t <= 0.0:
		_log_t = _rng.randf_range(25.0, 60.0)
		_log_add("CAM %02d 움직임 감지" % _rng.randi_range(1, CAMS.size()) if _rng.randf() < 0.5 else LOG_LINES[_rng.randi() % LOG_LINES.size()])
	_redraw_panels()


func _log_add(text: String) -> void:
	_log.push_front([_now().substr(11, 5), text])
	if _log.size() > 8:
		_log.resize(8)
	var cm: Comms = fl.get_parent().get("comms")
	if cm != null:
		cm.ctrl_event(text)


## A zone's speakers are busy for secs (0: free again); zone 0 is all of them.
func pa_on(z: int, secs := 8.0) -> void:
	var until := Time.get_ticks_msec() / 1000.0 + secs
	for k in _pa_until.size():
		if z == 0 or k == z:
			_pa_until[k] = until


func _redraw_panels() -> void:
	for p in _panels:
		(p[1] as Control).queue_redraw()
		(p[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


# --- the info tiles on the wall ---------------------------------------------------------------

func _panel(kind: String) -> Material:
	var vp := SubViewport.new()
	vp.size = SMALL
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var cv := Control.new()
	cv.size = Vector2(SMALL)
	vp.add_child(cv)
	cv.draw.connect(_draw_panel.bind(cv, kind))
	_panels.append([vp, cv])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	return m


func _draw_panel(cv: Control, kind: String) -> void:
	var f: Font = Mk.dot_b if Mk.dot_b != null else Mk.ui
	var txt := Color("#d6e2ee")
	var ok := Color("#3ddc84")
	var hi := Color("#ffd65a")
	cv.draw_rect(Rect2(0, 0, 320, 180), Color("#0c1520"))
	cv.draw_rect(Rect2(0, 0, 320, 20), Color("#17324a"))
	var title: String = {"status": "관제 현황", "map": "건물 배치도", "rec": "녹화 · 저장 공간", "bms_e": "전기 · 분전반 원격 제어", "bms_m": "통합 감시", "bms_f": "소방 · 방재 원격 제어", "log": "이벤트 기록", "env": "전력 · 온도", "doors": "출입문 상태", "pa": "비상 방송", "wc": "화장실 현황"}[kind]
	cv.draw_string(f, Vector2(8, 15), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#e8f1fa"))
	cv.draw_string(f, Vector2(8, 15), _now().substr(11), HORIZONTAL_ALIGNMENT_RIGHT, 304, 12, Color("#9cc3e6"))
	match kind:
		"status":
			# 1.24.4: 카메라가 많으면 세 줄로
			var cols := 3 if CAMS.size() > 24 else 2
			var per := ceili(CAMS.size() / float(cols))
			var dy := minf(18.0, 146.0 / per)
			var cw := 312.0 / cols
			var fs := 11 if dy >= 12.0 else 9
			for i in CAMS.size():
				var x0 := 8.0 + int(i / per) * cw
				var y := 33.0 + (i % per) * dy
				cv.draw_circle(Vector2(x0 + 4, y - 3), 2.5, ok)
				cv.draw_string(f, Vector2(x0 + 10, y), "%02d %s" % [i + 1, CAMS[i][0]], HORIZONTAL_ALIGNMENT_LEFT, cw - 12.0, fs, hi if i == sel else txt)
		"bms_e", "bms_m", "bms_f":
			_draw_bms(cv, kind, f)
		"map":
			# floors one above another and the alley under 1층; dots on the same spot go side by side, and
			# each number goes where it covers no other number or dot
			var names := ["3층", "2층", "1층", "골목", "지하", "문화회관"]
			for b in 6:
				var by := 24.0 + b * 26.0
				cv.draw_rect(Rect2(40, by, 272, 23), Color("#3c6a38") if b == 3 else (Color("#6a4a80") if b == 5 else Color("#2a5a80")), false, 1.0)
				cv.draw_string(f, Vector2(8, by + 18), names[b], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9cc3e6"))
			var dots: Array = []
			for i in CAMS.size():
				var p: Vector3 = CAMS[i][2]
				var b := 4
				if p.x > 140.0:
					b = 5
				elif p.x > 60.0:
					b = 0
				elif p.x > 20.0:
					b = 1
				elif p.x > -20.0:
					b = 3 if p.z > 4.5 or p.x < -9.8 else 2
				var by := 24.0 + b * 26.0
				var pt: Vector2
				if b == 5:
					pt = Vector2(46.0 + clampf((p.x - 141.5) / 46.5, 0.0, 1.0) * 260.0, by + 5.0 + clampf((p.z + 13.0) / 38.0, 0.0, 1.0) * 13.0)
				elif b == 3:
					pt = Vector2(46.0 + clampf((p.x + 12.0) / 22.0, 0.0, 1.0) * 260.0, by + 5.0 + clampf((p.z - 4.5) / 7.0, 0.0, 1.0) * 13.0)
				else:
					var lx: float = p.x - [80.0, 40.0, 0.0, 0.0, -40.0][b]
					pt = Vector2(46.0 + clampf((p.z + 9.0) / 14.5, 0.0, 1.0) * 260.0, by + 5.0 + clampf((lx + 5.0) / 11.0, 0.0, 1.0) * 13.0)
				var moved := true
				while moved:
					moved = false
					for d in dots:
						if pt.distance_to(d) < 9.0:
							pt.x += 9.0
							moved = true
				dots.append(pt)
			var tags: Array = []
			for i in dots.size():
				var pt: Vector2 = dots[i]
				var t := str(i + 1)
				var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
				var spot := pt + Vector2(5, 4)
				for o in [Vector2(5, 4), Vector2(-5.0 - w, 4), Vector2(-w / 2.0, -5), Vector2(-w / 2.0, 13)]:
					var rc := Rect2(pt + o - Vector2(0, 8), Vector2(w, 9))
					var free := true
					for q in tags:
						if rc.intersects(q):
							free = false
					for j in dots.size():
						if j != i and rc.intersects(Rect2(dots[j] - Vector2(3, 3), Vector2(6, 6))):
							free = false
					if free:
						spot = pt + o
						break
				tags.append(Rect2(spot - Vector2(0, 8), Vector2(w, 9)))
				cv.draw_circle(pt, 4.0 if i == sel else 3.0, hi if i == sel else ok)
				cv.draw_string(f, spot, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, hi if i == sel else txt)
		"log":
			for i in _log.size():
				var y := 38.0 + i * 17.5
				cv.draw_string(f, Vector2(8, y), str(_log[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9cc3e6"))
				cv.draw_string(f, Vector2(52, y), str(_log[i][1]), HORIZONTAL_ALIGNMENT_LEFT, 260, 11, hi if i == 0 else txt)
		"env":
			# the power used over the last forty seconds, then the room's numbers
			cv.draw_rect(Rect2(8, 26, 304, 72), Color("#10202e"))
			for g in 3:
				cv.draw_line(Vector2(8, 38 + g * 24), Vector2(312, 38 + g * 24), Color("#1d3a55"), 1.0)
			if _kw.size() > 1:
				var pts := PackedVector2Array()
				for i in _kw.size():
					pts.append(Vector2(8.0 + i * 304.0 / 39.0, 94.0 - (float(_kw[i]) - 3.0) / 5.0 * 64.0))
				cv.draw_polyline(pts, Color("#4aa3ff"), 1.5)
			var kw: float = float(_kw[-1]) if _kw.size() > 0 else 5.2
			var rows := [["사용 전력", "%.1f kW" % kw], ["상황실 온도", "%.1f°C" % _temp], ["습도", "%d%%" % int(_hum)],
				["UPS 4대", "정상"], ["냉방", "24°C"], ["서버 랙", "17대 정상"]]
			for i in rows.size():
				var x0 := 8.0 + int(i / 3) * 156.0
				var y := 118.0 + (i % 3) * 21.0
				cv.draw_string(f, Vector2(x0, y), str(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, txt)
				cv.draw_string(f, Vector2(x0, y), str(rows[i][1]), HORIZONTAL_ALIGNMENT_RIGHT, 146, 11, ok)
		"doors":
			var i := 0
			for id in DOOR_NAMES:
				var y := 40.0 + i * 25.0
				var open := fl.is_open(id)
				cv.draw_rect(Rect2(8, y - 15, 304, 21), Color("#10202e"))
				cv.draw_circle(Vector2(18, y - 4), 4.0, hi if open else ok)
				cv.draw_string(f, Vector2(30, y), str(DOOR_NAMES[id]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, txt)
				cv.draw_string(f, Vector2(8, y), "열림" if open else "닫힘", HORIZONTAL_ALIGNMENT_RIGHT, 296, 12, hi if open else ok)
				i += 1
			cv.draw_string(f, Vector2(8, 172), "원격 열기 · 닫기: 방재 · 전기 책상", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9cc3e6"))
		"pa":
			var now := Time.get_ticks_msec() / 1000.0
			for i in 6:
				var x0 := 8.0 + (i % 2) * 156.0
				var y := 42.0 + int(i / 2) * 26.0
				var on: bool = float(_pa_until[i + 1]) > now
				cv.draw_rect(Rect2(x0, y - 15, 148, 21), Color("#3a2a10") if on else Color("#10202e"))
				cv.draw_string(f, Vector2(x0 + 6, y), Comms.ZONES[i + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, txt)
				cv.draw_string(f, Vector2(x0, y), "방송 중" if on else "대기", HORIZONTAL_ALIGNMENT_RIGHT, 142, 11, hi if on else ok)
			cv.draw_string(f, Vector2(8, 136), "배경 음악", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, txt)
			for k in 20:
				var col := ok if k < 12 else (hi if k < 17 else Color("#ff5a4e"))
				cv.draw_rect(Rect2(70 + k * 12, 126, 10, 12), col if k < int(_pa * 20.0) else Color("#1d3a55"))
			var cm: Comms = fl.get_parent().get("comms")
			var live := cm != null and cm.pa_mic
			cv.draw_string(f, Vector2(8, 170), "마이크 켜짐 · 직접 방송 중" if live else "마이크 꺼짐 · 왼쪽 벽 비상 방송 랙", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hi if live else Color("#9cc3e6"))
		"wc":
			var wc: Restroom = fl.wc
			if wc != null and wc.rooms.size() >= 8:
				for i in 8:
					var y := 38.0 + i * 17.5
					var ring := int(wc.rooms[i].bell) >= 0
					var v := wc.vacant(i)
					cv.draw_string(f, Vector2(8, y), "%s %s" % [Restroom.FLOORS[i / 2], Restroom.KIND[i % 2]], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, txt)
					cv.draw_string(f, Vector2(110, y), "휴지 %d%%" % int(wc.rooms[i].paper), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9cc3e6"))
					cv.draw_string(f, Vector2(8, y), "비상벨" if ring else ("빈 칸 %d" % v if v > 0 else "모두 사용 중"), HORIZONTAL_ALIGNMENT_RIGHT, 304, 11, Color("#ff5a4e") if ring else (ok if v > 0 else hi))
		"rec":
			var step := 296.0 / maxf(_bars.size(), 1.0)
			for i in _bars.size():
				var x := 14.0 + i * step
				var h := float(_bars[i]) * 92.0
				cv.draw_rect(Rect2(x, 128.0 - h, minf(16.0, step - 4.0), h), hi if i == sel else Color("#e0b84a"))
				cv.draw_string(f, Vector2(x, 142), "%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, txt)
			cv.draw_rect(Rect2(10, 152, 300, 12), Color("#1d3a55"))
			cv.draw_rect(Rect2(10, 152, 300 * 0.63, 12), Color("#4aa3ff"))
			cv.draw_string(f, Vector2(10, 176), "저장 공간 63%  ·  30일 보관", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, txt)


## The remote fire and power panel (three monitors at the fifth desk).
func _draw_bms(cv: Control, kind: String, f: Font) -> void:
	var e: EpsRoom = fl.eps
	var txt := Color("#d6e2ee")
	var ok := Color("#3ddc84")
	var off := Color("#ff5a4e")
	var hi := Color("#ffd65a")
	match kind:
		"bms_e":
			for i in EpsRoom.CIRCUITS.size():
				var y := 34.0 + i * 13.4
				if i == bsel:
					cv.draw_rect(Rect2(4, y - 11, 312, 13), Color("#23415e"))
				var up := bool(e.on[i])
				cv.draw_circle(Vector2(12, y - 4), 3.0, ok if up else off)
				cv.draw_string(f, Vector2(20, y), EpsRoom.CIRCUITS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hi if i == bsel else txt)
				var st := "켜짐" if up else "꺼짐"
				if up and i > 0 and not e.powered(i):
					st = "주 차단기 꺼짐"
				cv.draw_string(f, Vector2(8, y), st, HORIZONTAL_ALIGNMENT_RIGHT, 304, 11, ok if e.powered(i) or (i == 0 and up) else off)
		"bms_f":
			var ring := e.alarm_btn or e.alarm_valve
			var rows := [["화재 경보", "울리는 중" if ring else "정상", ring], ["알람 밸브 시험", "열림" if e.valve_open else "닫힘", e.valve_open]]
			for r in 2:
				var y := 40.0 + r * 22.0
				if bsel == 11 + r:
					cv.draw_rect(Rect2(4, y - 15, 312, 20), Color("#23415e"))
				cv.draw_string(f, Vector2(12, y), rows[r][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, hi if bsel == 11 + r else txt)
				cv.draw_string(f, Vector2(8, y), rows[r][1], HORIZONTAL_ALIGNMENT_RIGHT, 300, 13, off if rows[r][2] else ok)
			cv.draw_line(Vector2(8, 92), Vector2(312, 92), Color("#2a5a80"), 1.0)
			var info := [["발신기", "작동" if e.alarm_btn else "정상"], ["경종", "울림" if ring else "꺼짐"], ["압력계", "내려감" if e.valve_open else "정상"],
				["소화전 문", "열림" if e.hyd_open else "닫힘"], ["감지기", "정상"]]
			for i in info.size():
				var y2 := 108.0 + i * 14.0
				cv.draw_string(f, Vector2(12, y2), info[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, txt)
				cv.draw_string(f, Vector2(8, y2), info[i][1], HORIZONTAL_ALIGNMENT_RIGHT, 300, 11, Color("#9cc3e6"))
		"bms_m":
			cv.draw_string(f, Vector2(12, 30), "전력량계", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9cc3e6"))
			cv.draw_string(f, Vector2(12, 54), "%07.1f kWh" % e.kwh, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ff9a2a"))
			var load := e._load()
			cv.draw_string(f, Vector2(8, 54), "켜진 회로 %d개" % load, HORIZONTAL_ALIGNMENT_RIGHT, 300, 11, txt)
			cv.draw_rect(Rect2(12, 62, 296, 6), Color("#1d3a55"))
			cv.draw_rect(Rect2(12, 62, 296.0 * load / 10.0, 6), Color("#4aa3ff"))
			cv.draw_line(Vector2(8, 80), Vector2(312, 80), Color("#2a5a80"), 1.0)
			var opened := 0
			var all := 0
			for id in REMOTE_DOORS:
				if fl.doors.has(id):
					all += 1
					if fl.is_open(id):
						opened += 1
			cv.draw_string(f, Vector2(12, 96), "출입문", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9cc3e6"))
			cv.draw_string(f, Vector2(8, 96), "열린 문 %d / %d" % [opened, all], HORIZONTAL_ALIGNMENT_RIGHT, 300, 11, off if opened > 0 else ok)
			var drows := ["모든 문 열기", "모든 문 닫기"]
			for r in 2:
				var y := 118.0 + r * 22.0
				if bsel == 13 + r:
					cv.draw_rect(Rect2(4, y - 15, 312, 20), Color("#23415e"))
				cv.draw_string(f, Vector2(12, y), drows[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, hi if bsel == 13 + r else txt)
			cv.draw_string(f, Vector2(12, 172), "앉으면 큰 제어 화면이 열려요   ·   잠긴 문은 열리지 않아요", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#9cc3e6"))


## 1.23.1: 앉으면 큰 제어 화면이 바로 열린다 (차단기 · 화재 경보 · 밸브 시험 · 문을 단추로). 닫은 뒤에는 E로 다시 연다.
func bms_keys(pad: bool) -> Array:
	return [[["A"] if pad else ["E"], "제어 화면 열기", "bm_open"], [["B"] if pad else ["Q"], "돌아가기", "back"]]


func bms_touch() -> Array:
	return [["bm_open", "제어 화면"], ["back", "돌아가기"]]


func bms_input(e: InputEvent) -> bool:
	if e.is_action_pressed("use"):
		bms_press("open")
		return true
	return false


func bms_press(k: String) -> void:
	var e: EpsRoom = fl.eps
	if k == "open":
		fl.get_parent().call("open_desk", "bms")
		return
	if k == "flip" and bsel < 0:
		return
	match k:
		"prev":
			bsel = wrapi(bsel - 1, 0, BMS_ROWS)
			Sfx.play("click", -8.0, 1.3)
		"next":
			bsel = wrapi(bsel + 1, 0, BMS_ROWS)
			Sfx.play("click", -8.0, 1.3)
		"flip":
			if bsel < EpsRoom.CIRCUITS.size():
				e._flip(bsel, not bool(e.on[bsel]))
			elif bsel == 11:
				if e.alarm_btn or e.alarm_valve:
					if e.alarm_btn:
						e.alarm_press(true)
					if e.alarm_valve:
						e.alarm_valve = false
						e._ring()
						note.emit("원격으로 경보를 멈췄어요")
				else:
					e.alarm_press(true)
			elif bsel == 12:
				e.valve(true)
			else:
				doors_all(bsel == 13)
	_redraw_panels()


## 내가 직접 열 수 있는 문인지 (도감 문 · EPS실 출입 허가)
func may_open(id: String) -> bool:
	var m: Node = fl.get_parent()
	if id in ["staff", "up", "dev"]:
		return bool(m.call("_gate", id)) or fl.unlocked(id)
	if id == "eps":
		return Save.is_admin() or bool(m.get("together").call("has_pass")) or fl.unlocked("eps")
	return true


## 모든 문 열기 · 닫기. 내가 직접 열 수 있는 문만 열고, 내가 서 있는 자리로 닫히는 문은 그대로 둔다.
func doors_all(open: bool) -> void:
	if fl.fire_open and not open:
		Sfx.play("fail", -6.0)
		note.emit("화재 경보가 울리는 동안에는 문이 닫히지 않아요")
		return
	var m: Node = fl.get_parent()
	var me: Vector3 = (m.get("player") as Node3D).global_position
	var done := 0
	var left := 0
	for id in REMOTE_DOORS:
		if not fl.doors.has(id) or fl.is_open(id) == open:
			continue
		if open:
			if not may_open(id):
				left += 1
				continue
			if id == "eps":
				fl.eps_open(true)
			else:
				fl.open_door(id, true)
		else:
			if not fl.door_clear(id, me):
				left += 1
				continue
			fl.close_door(id, true)
		done += 1
	Sfx.play("click", 0.0, 0.8)
	if done > 0:
		Sfx.play("door", -4.0, 1.0 if open else 0.85)
		_log_add(("원격으로 문 %d곳 열림" if open else "원격으로 문 %d곳 닫힘") % done)
	var msg := ""
	if open:
		msg = ("원격으로 문 %d곳을 열었어요" % done) if done > 0 else "열 수 있는 문은 모두 열려 있어요"
		if left > 0:
			msg += " (잠긴 문 %d곳은 그대로예요)" % left
	else:
		msg = ("원격으로 문 %d곳을 닫았어요" % done) if done > 0 else "닫을 문이 없어요"
		if left > 0:
			msg += " (문 앞에 서 있어서 %d곳은 그대로예요)" % left
	note.emit(msg)


func _mat_for(k: int) -> Material:
	if k >= 0:
		return feeds[k].mat
	if k == -1:
		return sel_mat
	return _panel_mats[-k - 2]


## 앞 벽(문 오른쪽)의 큰 모니터. 3층에 있는 동안 15초마다 서버 상태를 받아 그린다.
func _server_tv() -> void:
	var n := Node3D.new()
	n.position = P(Vector3(1.25, 1.66, FRONT - 0.03))
	n.rotation_degrees.y = 180.0
	add_child(n)
	var blk := Mk.mat(Color("#141518"), 0.4, 0.2)
	Mk.box(n, Vector3(1.02, 0.6, 0.035), Vector3.ZERO, blk)
	Mk.box(n, Vector3(0.3, 0.2, 0.012), Vector3(0, 0, -0.022), Mk.mat(Color("#2a2c30"), 0.5, 0.4))
	_srv_vp = SubViewport.new()
	_srv_vp.size = Vector2i(960, 540)
	_srv_vp.disable_3d = true
	_srv_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_srv_vp)
	_srv_cv = Control.new()
	_srv_cv.size = Vector2(960, 540)
	_srv_vp.add_child(_srv_cv)
	_srv_cv.draw.connect(_draw_server)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _srv_vp.get_texture()
	_panel_mats.append(m)
	_screen(n, Vector2(0.98, 0.555), Vector3(0, 0.004, 0.0181), m)
	Mk.sph(n, 0.004, Vector3(0.47, -0.282, 0.018), Mk.glow(Color("#4aa3ff"), 2.0), Vector3.ONE, 6)
	Mk.box(self, Vector3(0.42, 0.075, 0.004), P(Vector3(1.25, 1.25, FRONT - 0.002)), Mk.mat(Color("#2a2d33"), 0.5))
	var lb := Mk.label(self, "같이 놀기 서버", P(Vector3(1.25, 1.25, FRONT - 0.0045)), 46, Color("#eef2f6"), Mk.font_b, 0.0007)
	lb.rotation_degrees.y = 180.0
	_srv_http = HTTPRequest.new()
	_srv_http.timeout = 12.0
	add_child(_srv_http)
	_srv_http.request_completed.connect(_srv_done)


## 1.14.2: 앞 벽, 같이 놀기 서버 화면 왼쪽의 만든 사람들 화면 (제작 · QA · 투자). 한 번 그려 둔다.
const CREDITS := [["제작", [["은율", "Yool"]]], ["QA", [["지우", "J.W"], ["한나", "Gu"]]], ["투자", [["TDS", ""], ["YDS", ""]]]]


func _credits_tv() -> void:
	var n := Node3D.new()
	n.position = P(Vector3(-0.15, 1.66, FRONT - 0.03))
	n.rotation_degrees.y = 180.0
	add_child(n)
	Mk.box(n, Vector3(1.02, 0.6, 0.035), Vector3.ZERO, Mk.mat(Color("#141518"), 0.4, 0.2))
	Mk.box(n, Vector3(0.3, 0.2, 0.012), Vector3(0, 0, -0.022), Mk.mat(Color("#2a2c30"), 0.5, 0.4))
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var cv := Control.new()
	cv.size = Vector2(960, 540)
	vp.add_child(cv)
	cv.draw.connect(_draw_credits.bind(cv))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	_screen(n, Vector2(0.98, 0.555), Vector3(0, 0.004, 0.0181), m)
	Mk.sph(n, 0.004, Vector3(0.47, -0.282, 0.018), Mk.glow(Color("#4aa3ff"), 2.0), Vector3.ONE, 6)
	Mk.box(self, Vector3(0.36, 0.075, 0.004), P(Vector3(-0.15, 1.25, FRONT - 0.002)), Mk.mat(Color("#2a2d33"), 0.5))
	var lb := Mk.label(self, "만든 사람들", P(Vector3(-0.15, 1.25, FRONT - 0.0045)), 46, Color("#eef2f6"), Mk.font_b, 0.0007)
	lb.rotation_degrees.y = 180.0
	_bake_tv.call_deferred(vp, m)


## Copies a drawn-once screen into a plain texture and lets its SubViewport go.
func _bake_tv(vp: SubViewport, m: StandardMaterial3D) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img != null and not img.is_empty():
		m.albedo_texture = ImageTexture.create_from_image(img)
		vp.queue_free()


func _draw_credits(cv: Control) -> void:
	var f: Font = Mk.dot_b if Mk.dot_b != null else Mk.ui
	var line := Color("#2a5a80")
	cv.draw_rect(Rect2(0, 0, 960, 540), Color("#0c1520"))
	cv.draw_rect(Rect2(0, 0, 960, 70), Color("#17324a"))
	cv.draw_string(f, Vector2(36, 48), "골목 뽑기방  만든 사람들", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#e8f1fa"))
	for r in CREDITS.size():
		var y0 := 96.0 + r * 140.0
		if r > 0:
			cv.draw_line(Vector2(36, y0 - 14), Vector2(924, y0 - 14), line, 2.0)
		var row: Array = CREDITS[r]
		cv.draw_string(f, Vector2(40, y0 + 74), str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("#ffd65a"))
		var people: Array = row[1]
		var x := 250.0
		for k in people.size():
			var p: Array = people[k]
			if k > 0:
				cv.draw_string(f, Vector2(x, y0 + 76), "/", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color("#5f86a8"))
				x += 56.0
			cv.draw_string(f, Vector2(x, y0 + 78), str(p[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 60, Color("#f2f6fa"))
			x += f.get_string_size(str(p[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x + 16.0
			if str(p[1]) != "":
				cv.draw_string(f, Vector2(x, y0 + 76), str(p[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#9cc3e6"))
				x += f.get_string_size(str(p[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			x += 34.0


## 같이 놀기 서버 화면 오른쪽의 날씨 화면 (1.12.1). 가게 밖 날씨와 같은 자료(기기 위치나 설정의
## 지역)로 지금 날씨, 오늘 최고 · 최저, 앞으로 12시간을 보여 준다.
func _weather_tv() -> void:
	var n := Node3D.new()
	n.position = P(Vector3(2.45, 1.66, FRONT - 0.03))
	n.rotation_degrees.y = 180.0
	add_child(n)
	Mk.box(n, Vector3(1.02, 0.6, 0.035), Vector3.ZERO, Mk.mat(Color("#141518"), 0.4, 0.2))
	Mk.box(n, Vector3(0.3, 0.2, 0.012), Vector3(0, 0, -0.022), Mk.mat(Color("#2a2c30"), 0.5, 0.4))
	_wx_vp = SubViewport.new()
	_wx_vp.size = Vector2i(960, 540)
	_wx_vp.disable_3d = true
	_wx_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_wx_vp)
	_wx_cv = Control.new()
	_wx_cv.size = Vector2(960, 540)
	_wx_vp.add_child(_wx_cv)
	_wx_cv.draw.connect(_draw_weather)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _wx_vp.get_texture()
	_panel_mats.append(m)
	_screen(n, Vector2(0.98, 0.555), Vector3(0, 0.004, 0.0181), m)
	Mk.sph(n, 0.004, Vector3(0.47, -0.282, 0.018), Mk.glow(Color("#4aa3ff"), 2.0), Vector3.ONE, 6)
	Mk.box(self, Vector3(0.3, 0.075, 0.004), P(Vector3(2.45, 1.25, FRONT - 0.002)), Mk.mat(Color("#2a2d33"), 0.5))
	var lb := Mk.label(self, "현재 날씨", P(Vector3(2.45, 1.25, FRONT - 0.0045)), 46, Color("#eef2f6"), Mk.font_b, 0.0007)
	lb.rotation_degrees.y = 180.0


## 1.15: 날씨 화면 옆의 날씨 제어기. 벽에 달린 화면도 Pads 하나가 그린다 (지금 날씨와 고른 칸).
func _weather_ctl() -> void:
	var n := Node3D.new()
	n.position = P(Vector3(3.3, 1.6, FRONT))
	n.rotation_degrees.y = 180.0
	add_child(n)
	Mk.soft(n, Vector3(0.5, 0.35, 0.034), Vector3(0, 0, 0.017), Mk.mat(Color("#eeece5"), 0.5), 0.012)
	Mk.box(n, Vector3(0.462, 0.27, 0.004), Vector3(0, 0.022, 0.0345), Mk.mat(Color("#2a2d30"), 0.45))
	var vp := SubViewport.new()
	vp.size = Vector2i(1064, 610)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var pd := Pads.new()
	pd.wall = true
	pd.fl = fl
	pd.kind = "wxctl"
	vp.add_child(pd)
	pd.visible = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	_panel_mats.append(m)
	_screen(n, Vector2(0.448, 0.257), Vector3(0, 0.022, 0.0372), m)
	Mk.label(n, "날씨 제어기", Vector3(-0.15, -0.142, 0.0346), 44, Color("#2a2c2e"), Mk.font_b, 0.0006)
	Mk.sph(n, 0.004, Vector3(0.2, -0.142, 0.034), Mk.glow(Color("#3ddc84"), 2.0), Vector3.ONE, 8)
	fl._usable("wxctl", Vector3(0.52, 0.38, 0.08), P(Vector3(3.3, 1.6, FRONT - 0.05)))
	fl.outside_changed.connect(func() -> void:
		pd.queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE)


## 1.16.0: 왼쪽 벽, 프린터 위의 냉난방 · 환기 제어기. 세 곳의 에어컨과 네 곳의 환풍기를 여기서 다 켜고 끈다. 벽의 화면은 날씨 제어기처럼
## Pads 하나가 그리고, 무언가 바뀌었을 때 상황실에 사람이 있으면 다시 그린다.
func _hvac_ctl() -> void:
	var at := Vector3(-4.0, 1.6, 0.3)
	var n := Node3D.new()
	n.position = P(at)
	n.rotation_degrees.y = 90.0
	add_child(n)
	Mk.soft(n, Vector3(0.66, 0.45, 0.034), Vector3(0, 0, 0.017), Mk.mat(Color("#eeece5"), 0.5), 0.012)
	Mk.box(n, Vector3(0.618, 0.356, 0.004), Vector3(0, 0.026, 0.0345), Mk.mat(Color("#2a2d30"), 0.45))
	_hv_vp = SubViewport.new()
	_hv_vp.size = Vector2i(1064, 610)
	_hv_vp.disable_3d = true
	_hv_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_hv_vp)
	_hv_pd = Pads.new()
	_hv_pd.wall = true
	_hv_pd.fl = fl
	_hv_pd.kind = "hvac"
	_hv_vp.add_child(_hv_pd)
	_hv_pd.visible = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _hv_vp.get_texture()
	_panel_mats.append(m)
	_screen(n, Vector2(0.602, 0.345), Vector3(0, 0.026, 0.0372), m)
	Mk.label(n, "냉난방 · 환기", Vector3(-0.2, -0.186, 0.0346), 44, Color("#2a2c2e"), Mk.font_b, 0.0007)
	Mk.sph(n, 0.004, Vector3(0.28, -0.186, 0.034), Mk.glow(Color("#3ddc84"), 2.0), Vector3.ONE, 8)
	fl._usable("hvac", Vector3(0.08, 0.48, 0.7), P(at + Vector3(0.05, 0, 0)))
	_hv_dirty.call_deferred()


var _hv_vp: SubViewport
var _hv_pd: Pads
var _hv_wait := false


func _hv_dirty() -> void:
	if fl.hvac != null and not fl.hvac.changed.is_connected(_hv_dirty):
		fl.hvac.changed.connect(_hv_dirty)
	_hv_wait = true


var _wx_pk := ""


func _wx_tick(dt: float) -> void:
	if _hv_wait and (ins or _hv_pd.get_meta("first", true)):
		_hv_wait = false
		_hv_pd.set_meta("first", false)
		_hv_pd.queue_redraw()
		_hv_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_wx_d -= dt
	if _wx_d <= 0.0 or fl.wx_at != _wx_seen or fl.wx_pick != _wx_pk:
		_wx_pk = fl.wx_pick
		_wx_d = 30.0
		_wx_seen = fl.wx_at
		_wx_cv.queue_redraw()
		_wx_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


const WX_NAME := {0: "맑음", 1: "대체로 맑음", 2: "구름 조금", 3: "흐림", 45: "안개", 48: "안개", 51: "약한 이슬비", 53: "이슬비",
	55: "짙은 이슬비", 56: "어는 이슬비", 57: "어는 이슬비", 61: "약한 비", 63: "비", 65: "강한 비", 66: "어는 비", 67: "어는 비",
	71: "약한 눈", 73: "눈", 75: "많은 눈", 77: "싸락눈", 80: "소나기", 81: "소나기", 82: "강한 소나기", 85: "눈 소나기",
	86: "많은 눈 소나기", 95: "뇌우", 96: "우박 뇌우", 99: "우박 뇌우"}


static func _arr(d: Dictionary, k: String) -> Array:
	return d.get(k) if d.get(k) is Array else []


## 흰 바탕 표 화면 (서버 화면과 같은 모양): 왼쪽에 그림 · 기온 · 날씨, 오른쪽에 습도 · 바람 · 강수 ·
## 최고 최저 · 비 올 확률, 아래에 2시간 간격 여섯 칸.
func _draw_weather() -> void:
	var cv := _wx_cv
	var f: Font = Mk.font_b if Mk.font_b != null else Mk.ui
	var fr: Font = Mk.font_r if Mk.font_r != null else f
	var ink := Color("#16202a")
	var muted := Color("#6b7682")
	var line := Color("#e3e7eb")
	var blue := Color("#2f6fd0")
	cv.draw_rect(Rect2(0, 0, 960, 540), Color.WHITE)
	var wx: Dictionary = fl.wx
	var cur: Dictionary = wx.get("current") if wx.get("current") is Dictionary else {}
	var place := fl.wx_place if fl.wx_place != "" else "우리 동네"
	cv.draw_string(fr, Vector2(48, 50), "%s · 현재 날씨" % place, HORIZONTAL_ALIGNMENT_LEFT, 600, 20, muted)
	if fl.wx_pick != "":
		cv.draw_string(f, Vector2(0, 50), "골목은 제어기로 '%s'" % Wx.title(fl.wx_pick), HORIZONTAL_ALIGNMENT_CENTER, 960, 20, blue)
	if cur.is_empty():
		cv.draw_string(f, Vector2(0, 250), "날씨를 아직 받지 못했어요", HORIZONTAL_ALIGNMENT_CENTER, 960, 40, ink)
		cv.draw_string(fr, Vector2(0, 300), "인터넷에 연결되면 10분 안에 다시 받아 와요", HORIZONTAL_ALIGNMENT_CENTER, 960, 22, muted)
		return
	var got := Time.get_datetime_dict_from_unix_time(int(fl.wx_at) + 9 * 3600)
	cv.draw_string(fr, Vector2(48, 50), "%02d:%02d 기준" % [got.hour, got.minute], HORIZONTAL_ALIGNMENT_RIGHT, 864, 20, muted)
	var code := int(cur.get("weather_code", 0))
	_wx_icon(cv, Vector2(150, 176), 70.0, code, int(cur.get("is_day", 1)) == 1)
	cv.draw_string(f, Vector2(252, 214), "%d°" % roundi(float(cur.get("temperature_2m", 0.0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 112, ink)
	cv.draw_string(f, Vector2(256, 262), str(WX_NAME.get(code, "")), HORIZONTAL_ALIGNMENT_LEFT, 300, 32, ink)
	cv.draw_string(fr, Vector2(256, 298), "체감 %d°" % roundi(float(cur.get("apparent_temperature", 0.0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, muted)
	var daily: Dictionary = wx.get("daily") if wx.get("daily") is Dictionary else {}
	var hi := _arr(daily, "temperature_2m_max")
	var lo := _arr(daily, "temperature_2m_min")
	var pp := _arr(daily, "precipitation_probability_max")
	var rows: Array = [
		["습도", "%d%%" % roundi(float(cur.get("relative_humidity_2m", 0)))],
		["바람", "%.1f m/s" % float(cur.get("wind_speed_10m", 0.0))],
		["지금 강수", "%.1f mm" % float(cur.get("precipitation", 0.0))],
		["오늘 최고 · 최저", ("%d° · %d°" % [roundi(float(hi[0])), roundi(float(lo[0]))]) if hi.size() > 0 and lo.size() > 0 and hi[0] != null and lo[0] != null else "-"],
		["오늘 비 올 확률", ("%d%%" % roundi(float(pp[0]))) if pp.size() > 0 and pp[0] != null else "-"],
	]
	for k in rows.size():
		var y := 92.0 + k * 44.0
		cv.draw_line(Vector2(584, y), Vector2(912, y), line, 1.0)
		cv.draw_string(fr, Vector2(584, y + 30), str(rows[k][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, muted)
		cv.draw_string(f, Vector2(584, y + 30), str(rows[k][1]), HORIZONTAL_ALIGNMENT_RIGHT, 328, 22, ink)
	cv.draw_line(Vector2(584, 312), Vector2(912, 312), line, 1.0)
	cv.draw_line(Vector2(48, 334), Vector2(912, 334), line, 2.0)
	cv.draw_string(f, Vector2(48, 368), "앞으로 12시간", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	var hourly: Dictionary = wx.get("hourly") if wx.get("hourly") is Dictionary else {}
	var times := _arr(hourly, "time")
	var now := str(cur.get("time", ""))
	var i0 := times.size()
	for i in times.size():
		if str(times[i]) > now:
			i0 = i
			break
	for s in 6:
		var i := i0 + s * 2
		if i >= times.size():
			break
		var x0 := 48.0 + s * 144.0
		var cx := x0 + 72.0
		if s > 0:
			cv.draw_line(Vector2(x0, 388), Vector2(x0, 524), line, 1.0)
		var hh := int(str(times[i]).substr(11, 2))
		cv.draw_string(fr, Vector2(x0, 406), "%d시" % hh, HORIZONTAL_ALIGNMENT_CENTER, 144, 20, muted)
		var hc := _arr(hourly, "weather_code")
		var hd := _arr(hourly, "is_day")
		_wx_icon(cv, Vector2(cx, 444), 24.0, int(hc[i]) if i < hc.size() and hc[i] != null else 0, int(hd[i]) == 1 if i < hd.size() and hd[i] != null else true)
		var ht := _arr(hourly, "temperature_2m")
		if i < ht.size() and ht[i] != null:
			cv.draw_string(f, Vector2(x0, 494), "%d°" % roundi(float(ht[i])), HORIZONTAL_ALIGNMENT_CENTER, 144, 26, ink)
		var hp := _arr(hourly, "precipitation_probability")
		if i < hp.size() and hp[i] != null:
			cv.draw_string(fr, Vector2(x0, 520), "비 %d%%" % roundi(float(hp[i])), HORIZONTAL_ALIGNMENT_CENTER, 144, 17, blue if float(hp[i]) >= 40.0 else muted)
	cv.draw_line(Vector2(48, 530), Vector2(912, 530), line, 1.0)


## 날씨 그림 (Wx.icon): 해(밤엔 달), 구름 아래 비 · 눈 · 번개 · 안개.
func _wx_icon(cv: Control, c: Vector2, r: float, code: int, day: bool) -> void:
	Wx.icon(cv, c, r, Wx.of_code(code), day)


func _srv_tick(dt: float) -> void:
	_srv_t -= dt
	if _srv_t <= 0.0:
		_srv_t = 15.0
		if _srv_http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
			if _srv_http.request(Together.cur_url + "/status.json") != OK:
				_srv_fail += 1
	_srv_d -= dt
	if _srv_d <= 0.0:
		_srv_d = 1.0
		_srv_cv.queue_redraw()
		_srv_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _srv_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var j: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if j is Dictionary:
		_srv = j
		_srv_got = Time.get_ticks_msec()
		_srv_fail = 0
	else:
		_srv_fail += 1
	_srv_d = 0.0


static func _dur(s: float) -> String:
	var t := maxi(0, int(s))
	var d := t / 86400
	var h := (t % 86400) / 3600
	var m := (t % 3600) / 60
	var p: Array = []
	if d > 0:
		p.append("%d일" % d)
	if d > 0 or h > 0:
		p.append("%d시간" % h)
	if d > 0 or h > 0 or m > 0:
		p.append("%d분" % m)
	p.append("%d초" % (t % 60))
	return " ".join(p)


## 서버 상태 화면과 같은 모양: 색 점 · 켜진 시간 · 최근 24시간 막대 · 표.
func _draw_server() -> void:
	var cv := _srv_cv
	var f: Font = Mk.font_b if Mk.font_b != null else Mk.ui
	var fr: Font = Mk.font_r if Mk.font_r != null else f
	var ink := Color("#16202a")
	var muted := Color("#6b7682")
	var line := Color("#e3e7eb")
	var on := Color("#1f9d55")
	var off := Color("#d64545")
	var none := Color("#e6eaee")
	cv.draw_rect(Rect2(0, 0, 960, 540), Color.WHITE)
	cv.draw_string(fr, Vector2(48, 50), "골목 뽑기방 · 같이 놀기 서버", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, muted)
	cv.draw_string(fr, Vector2(48, 50), _now().substr(11), HORIZONTAL_ALIGNMENT_RIGHT, 864, 20, muted)
	var skew := (Time.get_ticks_msec() - _srv_got) / 1000.0
	var up := float(_srv.get("up", 0)) + skew
	var lamp := Color("#b8c1ca")
	var title := "확인하는 중…"
	var sub := ""
	if _srv_fail >= 2 or (_srv.is_empty() and _srv_fail > 0):
		lamp = off
		title = "응답이 없어요"
		sub = "잠들었거나 다시 켜지는 중일 수 있어요"
	elif not _srv.is_empty():
		lamp = Color("#d9a21b") if up < 120.0 else on
		title = "방금 깨어났어요" if up < 120.0 else "깨어 있어요"
		sub = "%s째 켜져 있어요" % _dur(up)
	var pulse := 0.25 + 0.15 * sin(Time.get_ticks_msec() / 400.0)
	cv.draw_arc(Vector2(96, 128), 40, 0, TAU, 48, Color(lamp, pulse), 8.0)
	cv.draw_circle(Vector2(96, 128), 29, lamp)
	cv.draw_string(f, Vector2(162, 126), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, ink)
	cv.draw_string(fr, Vector2(164, 162), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, muted)
	cv.draw_line(Vector2(48, 196), Vector2(912, 196), line, 2.0)
	cv.draw_string(f, Vector2(48, 232), "최근 24시간", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	var started := float(_srv.get("started", 0))
	var now := float(_srv.get("now", 0)) + skew * 1000.0
	var pings: Array = _srv.get("pings", []) if _srv.get("pings") is Array else []
	for i in 144:
		var a := now - (144 - i) * 600000.0
		var b := a + 600000.0
		var c := on
		if _srv.is_empty() or b <= started:
			c = none
		else:
			for pg in pings:
				if pg is Dictionary and not bool(pg.get("ok", true)) and float(pg.get("t", 0)) >= a and float(pg.get("t", 0)) < b:
					c = off
		cv.draw_rect(Rect2(48 + i * 6.0, 246, 5.0, 44), c)
	cv.draw_string(fr, Vector2(48, 312), "24시간 전", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, muted)
	cv.draw_string(fr, Vector2(48, 312), "지금", HORIZONTAL_ALIGNMENT_RIGHT, 864, 16, muted)
	var rows: Array = [
		["지금 열린 방", ("%d개" % int(_srv.get("rooms", 0))) if not _srv.is_empty() else "-"],
		["같이 노는 사람", ("%d명" % int(_srv.get("players", 0))) if not _srv.is_empty() else "-"],
		["채팅 · 음성 채팅", ("채팅 %s · 음성 %s" % ["켜짐" if _srv.get("chat", true) != false else "꺼짐", "켜짐" if _srv.get("voice", true) != false else "꺼짐"]) if not _srv.is_empty() else "-"],
		["서버 버전", str(_srv.get("version", "-"))],
		["마지막 확인", ("%d초 전" % int(skew)) if not _srv.is_empty() else "-"],
	]
	for k in rows.size():
		var y := 336.0 + k * 38.0
		cv.draw_line(Vector2(48, y), Vector2(912, y), line, 1.0)
		cv.draw_string(fr, Vector2(48, y + 27), str(rows[k][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, muted)
		cv.draw_string(fr, Vector2(400, y + 27), str(rows[k][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	cv.draw_line(Vector2(48, 526), Vector2(912, 526), line, 1.0)


func _screen(par: Node3D, size: Vector2, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	par.add_child(mi)
	if m is ShaderMaterial:
		mi.layers = LAYER_LIVE
		var st := MeshInstance3D.new()
		st.mesh = q
		st.material_override = _still_mat()
		st.position = pos
		st.rotation_degrees = rot
		st.layers = LAYER_STILL
		par.add_child(st)
	return mi


static var _still: StandardMaterial3D


## A dim picture for the stills: a dark screen with a faint lighter floor, like a camera at night.
static func _still_mat() -> StandardMaterial3D:
	if _still == null:
		var img := Image.create(32, 18, false, Image.FORMAT_RGB8)
		for y in 18:
			for x in 32:
				img.set_pixel(x, y, Color("#1b2836") if y < 10 else Color("#33414e").lerp(Color("#1b2836"), float(abs(x - 16)) / 20.0))
		_still = StandardMaterial3D.new()
		_still.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_still.albedo_texture = ImageTexture.create_from_image(img)
	return _still


# --- the room ---------------------------------------------------------------------------------

func _room() -> void:
	var wall := Mk.mat(Color("#d9d5cc"), 0.85)
	var back := Mk.mat(Color("#b9ad97"), 0.8)
	var base := Mk.mat(Color("#3a3d42"), 0.6)
	var white := Mk.mat(Color("#f0efea"), 0.7)
	var trim := Mk.mat(Color("#e9e4d8"), 0.6)
	var flm := Mk.tex_mat(Mk.tiles(Color("#3d434b"), Color("#383d45"), Color("#2c3036")), 0.95, Vector3(8, 7, 1))
	Mk.box(self, Vector3(8.0, 0.02, 7.0), P(Vector3(0, -0.01, 0)), flm)
	# 1.17.0: the way to the 화장실 in the left wall (z 2.27..3.13)
	Mk.box(self, Vector3(0.1, 3.2, 5.77), P(Vector3(-4.05, 1.6, -0.615)), wall)
	Mk.box(self, Vector3(0.1, 3.2, 0.47), P(Vector3(-4.05, 1.6, 3.365)), wall)
	Mk.box(self, Vector3(0.1, 1.07, 0.86), P(Vector3(-4.05, 2.665, 2.7)), wall)
	Mk.box(self, Vector3(8.2, 3.2, 0.1), P(Vector3(0, 1.6, -3.55)), back)
	Mk.box(self, Vector3(6.0, 2.3, 0.02), P(Vector3(0, 1.55, -3.49)), Mk.mat(Color("#1d2024"), 0.8))
	# front wall with the stair door (x -3.45..-2.55)
	Mk.box(self, Vector3(0.65, 3.2, 0.1), P(Vector3(-3.775, 1.6, 3.55)), wall)
	# 1.23.1: 문 오른쪽에는 짧은 기둥만 남고 그 너머가 업무 구역이다 (_front_room)
	Mk.box(self, Vector3(0.25, 3.2, 0.1), P(Vector3(-2.425, 1.6, 3.55)), wall)
	Mk.box(self, Vector3(0.9, 1.1, 0.1), P(Vector3(-3.0, 2.65, 3.55)), wall)
	for x in [-3.425, -2.575]:
		Mk.box(self, Vector3(0.05, 2.1, 0.1), P(Vector3(x, 1.05, 3.55)), trim)
	for x in [-3.485, -2.515]:
		Mk.box(self, Vector3(0.07, 2.17, 0.02), P(Vector3(x, 1.085, 3.49)), trim)
	Mk.box(self, Vector3(1.04, 0.07, 0.02), P(Vector3(-3.0, 2.135, 3.49)), trim)
	for p in [[Vector3(0.02, 0.1, 5.75), Vector3(-3.99, 0.05, -0.625)], [Vector3(0.02, 0.1, 0.35), Vector3(-3.99, 0.05, 3.325)], [Vector3(0.47, 0.1, 0.02), Vector3(-3.765, 0.05, 3.49)], [Vector3(0.18, 0.1, 0.02), Vector3(-2.39, 0.05, 3.49)]]:
		Mk.box(self, p[0], P(p[1]), base)
	# ceiling: slab, a dropped grid with downlights, and a lower band over the wall with a green cove
	Mk.box(self, Vector3(8.08, 0.06, 7.2), P(Vector3(-0.05, 3.23, 0)), Mk.mat(Color("#1b1e24"), 0.9))
	var ct := Mk.tex_mat(Mk.tiles(Color("#efeee9"), Color("#ebeae4"), Color("#c3c4c0")), 0.85, Vector3(13, 10, 1))
	Mk.box(self, Vector3(8.0, 0.02, 6.12), P(Vector3(0, 3.0, 0.44)), ct)
	Mk.box(self, Vector3(8.0, 0.02, 0.75), P(Vector3(0, 2.86, -3.125)), white)
	Mk.box(self, Vector3(8.0, 0.16, 0.02), P(Vector3(0, 2.93, -2.75)), white)
	Mk.box(self, Vector3(0.02, 0.16, 0.75), P(Vector3(3.99, 2.93, -3.125)), white)
	Mk.box(self, Vector3(7.8, 0.02, 0.04), P(Vector3(0, 3.06, -2.69)), Mk.glow(Color("#5fe08e"), 2.2))
	for x in [-2.4, 0.0, 2.4]:
		var g := OmniLight3D.new()
		g.position = P(Vector3(x, 3.08, -2.68))
		g.omni_range = 1.4
		g.light_energy = 0.5
		g.light_color = Color("#6be38f")
		add_child(g)
	_lamp_mat = Mk.glow(Color("#fff6e6"), 3.0).duplicate()
	var rim := Mk.mat(Color("#f4f4f2"), 0.4)
	for x in [-3.0, -1.0, 1.0, 3.0]:
		for z in [-2.0, 0.0, 2.0]:
			Mk.cyl(self, 0.085, 0.01, P(Vector3(x, 2.988, z)), rim, Vector3.ZERO, -1.0, 24)
			Mk.cyl(self, 0.066, 0.004, P(Vector3(x, 2.982, z)), _lamp_mat, Vector3.ZERO, -1.0, 24)
	for x in [-3.0, -1.0, 1.0, 3.0]:
		Mk.cyl(self, 0.06, 0.004, P(Vector3(x, 2.856, -3.15)), _lamp_mat, Vector3.ZERO, -1.0, 20)
	for p in [Vector3(-2.0, 2.7, -1.0), Vector3(2.0, 2.7, -1.0), Vector3(-2.0, 2.7, 2.0), Vector3(2.0, 2.7, 2.0)]:
		var om := OmniLight3D.new()
		om.position = P(p)
		om.omni_range = 4.8
		om.light_energy = 0.6
		om.light_color = Color(1.0, 0.95, 0.88)
		add_child(om)
		_lamps.append(om)
	# (the two exhaust fans and the cassette air conditioner in the ceiling: hvac.gd)
	Mk.cyl(self, 0.055, 0.03, P(Vector3(-2.0, 2.975, 1.0)), white, Vector3.ZERO, -1.0, 24)
	Mk.sph(self, 0.004, P(Vector3(-1.97, 2.958, 1.0)), Mk.glow(Color("#ff3b30"), 2.0), Vector3.ONE, 6)
	Mk.cyl(self, 0.1, 0.008, P(Vector3(2.0, 2.985, 1.0)), Mk.tex_mat(Mk.dots(Color("#ececea"), Color("#8b8d90")), 0.6, Vector3(3, 3, 1)), Vector3.ZERO, -1.0, 28)
	var brass := Mk.mat(Color("#c9a24a"), 0.3, 0.8)
	for p in [Vector3(-2.0, 2.99, -1.0), Vector3(2.0, 2.99, 0.0), Vector3(-1.0, 2.99, 2.6), Vector3(1.2, 2.99, 2.6)]:
		fl._sprinkler(P(p), brass)
	Mk.probe(self, P(Vector3(0, 1.5, 0)), Vector3(8.0, 3.0, 7.0))
	# left wall: duty board; right wall: a map of the alley; the light switch by the door
	var frame := Mk.mat(Color("#b8bcc0"), 0.3, 0.7)
	Mk.box(self, Vector3(0.02, 0.9, 1.3), P(Vector3(-3.985, 1.5, 1.4)), Mk.mat(Color("#f7f7f4"), 0.25))
	for y in [1.05, 1.95]:
		Mk.box(self, Vector3(0.03, 0.025, 1.34), P(Vector3(-3.98, y, 1.4)), frame)
	for z in [0.75, 2.05]:
		Mk.box(self, Vector3(0.03, 0.92, 0.025), P(Vector3(-3.98, 1.5, z)), frame)
	Mk.box(self, Vector3(0.07, 0.02, 0.6), P(Vector3(-3.95, 1.03, 1.4)), frame)
	for k in 3:
		Mk.cyl(self, 0.008, 0.12, P(Vector3(-3.95, 1.05, 1.2 + k * 0.08)), Mk.mat([Color("#1d4fd6"), Color("#d6331d"), Color("#1d1f23")][k], 0.5), Vector3(90, 0, 0), -1.0, 10)
	var ink := Color("#1d2a6b")
	fl._text(self, "근무 일지", P(Vector3(-3.972, 1.84, 1.4)), 72, ink, Mk.font_hand, 0.0011, 90.0)
	fl._text(self, "주간  1조   ·   야간  2조\n카메라 %d대 녹화 확인\n매월 첫째 주 정기 점검\n이상 있으면 바로 무전" % CAMS.size(), P(Vector3(-3.972, 1.48, 1.4)), 52, ink, Mk.font_hand, 0.0011, 90.0)
	_map_board(frame, Vector3(3.4, 1.72, -3.486), 0.0)
	_rockers = fl._plate(P(Vector3(-3.75, 1.25, 3.5)), "switch1", 0.0)
	fl._usable("sw_f3", Vector3(0.1, 0.14, 0.06), P(Vector3(-3.75, 1.25, 3.47)))
	fl._extinguisher(P(Vector3(-3.8, 0, 3.32)), P(Vector3(-3.8, 1.75, 3.444)), 180.0)
	fl._block(Vector3(0.3, 1.0, 0.3), P(Vector3(-3.8, 0.5, 3.32)))
	for b in [[Vector3(0.2, 3.2, 6.0), Vector3(-4.05, 1.6, -0.7)], [Vector3(0.2, 3.2, 0.6), Vector3(-4.05, 1.6, 3.4)], [Vector3(8.4, 3.2, 0.2), Vector3(0, 1.6, -3.55)], [Vector3(1.85, 3.2, 0.2), Vector3(-3.225, 1.6, 3.55)]]:
		fl._block(b[0], P(b[1]))
	_front_room(wall, base, white)


## 1.23.1: 앞 벽을 3.5 m 물려서 넓힌 업무 구역 (x -2.3..4.0, z 3.5..7.0). 예전 벽 자리에는 천장 보와 바닥 줄눈만 남았다.
## 앞 벽의 화면 넷 · 소화전 · 전화는 새 앞 벽(FRONT)으로 옮겼고, 업무 책상 셋이 여기서 영상 벽을 보고 앉는다 (_desks).
const FRONT := 7.0


func _front_room(wall: Material, base: Material, white: Material) -> void:
	var w := 6.3
	var cx := 0.85
	var zc := (3.5 + FRONT) / 2.0
	var d := FRONT - 3.5
	Mk.box(self, Vector3(w, 0.02, d + 0.06), P(Vector3(cx, -0.01, zc + 0.03)), Mk.tex_mat(Mk.tiles(Color("#3d434b"), Color("#383d45"), Color("#2c3036")), 0.95, Vector3(w, d, 1)))
	Mk.box(self, Vector3(w, 0.006, 0.1), P(Vector3(cx, 0.002, 3.55)), Mk.mat(Color("#2a2d31"), 0.5, 0.4))
	# walls: the stairwell side, the new front wall, the side by the hall
	Mk.box(self, Vector3(0.1, 3.2, FRONT - 3.55), P(Vector3(-2.35, 1.6, (3.6 + FRONT + 0.05) / 2.0)), wall)
	Mk.box(self, Vector3(w + 0.2, 3.2, 0.1), P(Vector3(cx, 1.6, FRONT + 0.05)), wall)
	Mk.box(self, Vector3(0.1, 3.2, d + 0.05), P(Vector3(4.05, 1.6, zc + 0.025)), wall)
	for p in [[Vector3(0.02, 0.1, FRONT - 3.6), Vector3(-2.29, 0.05, (3.6 + FRONT) / 2.0)], [Vector3(w, 0.1, 0.02), Vector3(cx, 0.05, FRONT - 0.01)], [Vector3(0.02, 0.1, d), Vector3(3.99, 0.05, zc)]]:
		Mk.box(self, p[0], P(p[1]), base)
	# ceiling: slab, tiles, the beam where the old wall stood, downlights
	Mk.box(self, Vector3(w + 0.2, 0.06, d + 0.1), P(Vector3(cx, 3.23, zc + 0.05)), Mk.mat(Color("#1b1e24"), 0.9))
	Mk.box(self, Vector3(w, 0.02, d), P(Vector3(cx, 3.0, zc)), Mk.tex_mat(Mk.tiles(Color("#efeee9"), Color("#ebeae4"), Color("#c3c4c0")), 0.85, Vector3(w * 13.0 / 8.0, d * 10.0 / 6.12, 1)))
	Mk.box(self, Vector3(w, 0.2, 0.24), P(Vector3(cx, 2.9, 3.55)), white)
	var rim := Mk.mat(Color("#f4f4f2"), 0.4)
	for x in [-1.25, 0.85, 2.95]:
		for z in [4.6, 6.2]:
			Mk.cyl(self, 0.085, 0.01, P(Vector3(x, 2.988, z)), rim, Vector3.ZERO, -1.0, 24)
			Mk.cyl(self, 0.066, 0.004, P(Vector3(x, 2.982, z)), _lamp_mat, Vector3.ZERO, -1.0, 24)
	for x in [-0.6, 2.3]:
		var om := OmniLight3D.new()
		om.position = P(Vector3(x, 2.7, zc + 0.2))
		om.omni_range = 4.2
		om.light_energy = 0.55
		om.light_color = Color(1.0, 0.95, 0.88)
		add_child(om)
		_lamps.append(om)
	fl._sprinkler(P(Vector3(0.85, 2.99, 5.4)), Mk.mat(Color("#c9a24a"), 0.3, 0.8))
	Mk.probe(self, P(Vector3(cx, 1.5, zc)), Vector3(w, 3.0, d))
	fl._plant(P(Vector3(3.62, 0, 6.62)))
	fl._block(Vector3(0.4, 1.2, 0.4), P(Vector3(3.62, 0.6, 6.62)))
	_front_props()
	for b in [[Vector3(0.2, 3.2, d + 0.1), Vector3(-2.35, 1.6, zc)], [Vector3(w + 0.4, 3.2, 0.2), Vector3(cx, 1.6, FRONT + 0.05)], [Vector3(0.2, 3.2, d + 0.1), Vector3(4.05, 1.6, zc)]]:
		fl._block(b[0], P(b[1]))


## 1.23.1: 업무 구역과 영상 벽 앞의 살림. 왼쪽 벽에 서류철 선반과 교대 메모 판, 오른쪽 벽에 무전기 충전대를 올린 낮은 장과
## 큰 현황 화면, 앞 벽 화면들 밑에 낮은 장, 영상 벽 앞 빈 자리에 건물 지도를 유리 밑에 깐 상황 테이블.
func _front_props() -> void:
	var grey := Mk.mat(Color("#c3c7cc"), 0.6, 0.1)
	var top := Mk.mat(Color("#34373d"), 0.55)
	var blk := Mk.mat(Color("#16171a"), 0.45, 0.2)
	var alu := Mk.mat(Color("#8d9196"), 0.35, 0.6)
	var paper := Mk.mat(Color("#f6f4ee"), 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2312
	var cols := [Color("#2d5d8a"), Color("#8a3a3a"), Color("#3f6b4a"), Color("#c49a2c"), Color("#3c3f46"), Color("#5a6f86")]
	# 서류철 선반: 왼쪽 벽, 의자 뒤 (네 칸에 서류철)
	var sh := Node3D.new()
	sh.position = P(Vector3(-2.1, 0, 6.0))
	sh.rotation_degrees.y = 90.0
	add_child(sh)
	Mk.box(sh, Vector3(1.2, 1.9, 0.012), Vector3(0, 0.95, -0.184), grey)
	for x in [-0.59, 0.59]:
		Mk.box(sh, Vector3(0.022, 1.9, 0.38), Vector3(x, 0.95, 0), grey)
	for k in 5:
		Mk.box(sh, Vector3(1.16, 0.022, 0.37), Vector3(0, 0.06 + k * 0.455, 0), grey)
	for row in 4:
		var y0 := 0.071 + row * 0.455
		var x := -0.56
		while x < 0.5:
			var bw := rng.randf_range(0.055, 0.08)
			if x + bw > 0.57:
				break
			var bh := rng.randf_range(0.29, 0.32)
			var c: Color = cols[rng.randi() % cols.size()]
			Mk.box(sh, Vector3(bw - 0.004, bh, 0.28), Vector3(x + bw / 2.0, y0 + bh / 2.0, 0.02), Mk.mat(c, 0.6))
			Mk.box(sh, Vector3(bw * 0.55, 0.09, 0.004), Vector3(x + bw / 2.0, y0 + bh * 0.62, 0.162), paper)
			x += bw
			if rng.randf() < 0.12:
				x += rng.randf_range(0.06, 0.12)
	Mk.merge(sh)
	fl._block(Vector3(0.42, 1.9, 1.22), P(Vector3(-2.1, 0.95, 6.0)))
	# 교대 메모 판: 왼쪽 벽, 책상 옆
	var wb := Vector3(-2.288, 1.55, 4.45)
	Mk.box(self, Vector3(0.02, 0.9, 1.3), P(wb), Mk.mat(Color("#f7f7f4"), 0.25))
	for y in [-0.46, 0.46]:
		Mk.box(self, Vector3(0.03, 0.025, 1.34), P(wb + Vector3(0.005, y, 0)), alu)
	for z in [-0.66, 0.66]:
		Mk.box(self, Vector3(0.03, 0.92, 0.025), P(wb + Vector3(0.005, 0, z)), alu)
	Mk.box(self, Vector3(0.07, 0.02, 0.6), P(wb + Vector3(0.03, -0.47, 0)), alu)
	var ink := Color("#1d2a6b")
	fl._text(self, "교대 메모", P(wb + Vector3(0.013, 0.32, 0)), 72, Color("#c8323d"), Mk.font_hand, 0.0011, 90.0)
	fl._text(self, "무전기 충전 확인하고 교대\n화장실 휴지 채움 · 3층 끝\n비상벨 시험은 금요일 오후\n영상 벽 오른쪽 화면 밝기 낮춤", P(wb + Vector3(0.013, -0.08, 0)), 50, ink, Mk.font_hand, 0.0011, 90.0)
	# 오른쪽 벽: 낮은 장 위에 무전기 충전대, 그 위에 큰 현황 화면
	var rc := Node3D.new()
	rc.position = P(Vector3(3.77, 0, 5.65))
	rc.rotation_degrees.y = -90.0
	add_child(rc)
	Mk.box(rc, Vector3(1.4, 0.76, 0.44), Vector3(0, 0.38, 0), grey)
	Mk.box(rc, Vector3(1.44, 0.03, 0.47), Vector3(0, 0.775, 0.01), top)
	for k in 3:
		Mk.box(rc, Vector3(0.45, 0.66, 0.006), Vector3(-0.465 + k * 0.465, 0.39, 0.223), Mk.mat(Color("#b3b8bd"), 0.5, 0.15))
		Mk.box(rc, Vector3(0.012, 0.12, 0.014), Vector3(-0.465 + k * 0.465 + 0.17, 0.52, 0.232), alu)
	Mk.box(rc, Vector3(0.9, 0.07, 0.18), Vector3(-0.2, 0.825, 0.02), blk)
	for k in 6:
		var bx := -0.575 + k * 0.15
		Mk.box(rc, Vector3(0.062, 0.2, 0.04), Vector3(bx, 0.95, 0.02), Mk.mat(Color("#25272b"), 0.45, 0.2))
		Mk.cyl(rc, 0.007, 0.12, Vector3(bx + 0.018, 1.1, 0.02), blk, Vector3.ZERO, -1.0, 8)
		Mk.box(rc, Vector3(0.04, 0.03, 0.002), Vector3(bx, 0.99, 0.041), Mk.glow(Color("#79efdd"), 0.6))
		Mk.sph(rc, 0.006, Vector3(bx, 0.843, 0.112), Mk.glow(Color("#3ddc84") if k != 3 else Color("#ffb020"), 2.0), Vector3.ONE, 6)
	Mk.box(rc, Vector3(0.24, 0.3, 0.2), Vector3(0.46, 0.94, 0.0), Mk.mat(Color("#e6e3da"), 0.6))
	Mk.box(rc, Vector3(0.2, 0.06, 0.004), Vector3(0.46, 1.0, 0.101), Mk.mat(Color("#c8323d"), 0.5))
	Mk.label(rc, "구급함", Vector3(0.46, 1.0, 0.104), 40, Color.WHITE, Mk.font_b, 0.0007)
	var sn := Node3D.new()
	sn.position = Vector3(0, 1.72, -0.2)
	rc.add_child(sn)
	Mk.box(sn, Vector3(1.24, 0.72, 0.04), Vector3.ZERO, blk)
	_screen(sn, Vector2(1.2, 0.675), Vector3(0, 0.004, 0.021), _mat_for(-2))
	Mk.box(rc, Vector3(0.36, 0.075, 0.004), Vector3(0, 1.3, -0.218), Mk.mat(Color("#2a2d33"), 0.5))
	Mk.label(rc, "관제 현황", Vector3(0, 1.3, -0.2155), 46, Color("#eef2f6"), Mk.font_b, 0.0007)
	fl._block(Vector3(0.46, 1.1, 1.42), P(Vector3(3.77, 0.55, 5.65)))
	# 앞 벽 화면들 밑의 낮은 장: 서류철 몇 권, 서류함, 탁상 달력
	var cz := FRONT - 0.23
	Mk.box(self, Vector3(3.4, 0.74, 0.44), P(Vector3(1.2, 0.37, cz)), grey)
	Mk.box(self, Vector3(3.44, 0.03, 0.47), P(Vector3(1.2, 0.755, cz - 0.01)), top)
	for k in 7:
		Mk.box(self, Vector3(0.47, 0.64, 0.006), P(Vector3(-0.29 + k * 0.49, 0.38, cz - 0.223)), Mk.mat(Color("#b3b8bd"), 0.5, 0.15))
		Mk.box(self, Vector3(0.12, 0.014, 0.014), P(Vector3(-0.29 + k * 0.49, 0.6, cz - 0.232)), alu)
	var bx2 := -0.3
	for k in 9:
		var c2: Color = cols[(k * 5 + 1) % cols.size()]
		Mk.box(self, Vector3(0.06, 0.3, 0.27), P(Vector3(bx2 + k * 0.064, 0.92, cz + 0.02)), Mk.mat(c2, 0.6))
	Mk.box(self, Vector3(0.11, 0.25, 0.27), P(Vector3(0.36, 0.895, cz + 0.02)), blk, Vector3(0, 0, -16))
	for k in 3:
		Mk.box(self, Vector3(0.34, 0.012, 0.26), P(Vector3(1.9, 0.79 + k * 0.07, cz)), alu)
		Mk.box(self, Vector3(0.3, 0.02, 0.22), P(Vector3(1.9, 0.8 + k * 0.07, cz)), paper)
	Mk.box(self, Vector3(0.16, 0.12, 0.004), P(Vector3(2.6, 0.84, cz)), paper, Vector3(-20, 0, 0))
	Mk.box(self, Vector3(0.16, 0.025, 0.004), P(Vector3(2.6, 0.89, cz + 0.02)), Mk.mat(Color("#c8323d"), 0.5), Vector3(-20, 0, 0))
	fl._block(Vector3(3.44, 1.0, 0.5), P(Vector3(1.2, 0.5, cz)))
	# 상황 테이블: 영상 벽 앞, 서서 보는 높이. 유리 밑에 관할 구역 지도, 위에 무전기 둘과 점검표
	var tc := Vector3(0.35, 0, 2.45)
	Mk.soft(self, Vector3(1.86, 0.05, 1.0), P(tc + Vector3(0, 0.925, 0)), Mk.mat(Color("#34373d"), 0.5), 0.02)
	_screen(self, Vector2(1.66, 0.84), P(tc + Vector3(0, 0.951, 0)), map_mat, Vector3(-90, 0, 0))
	Mk.box(self, Vector3(1.68, 0.004, 0.86), P(tc + Vector3(0, 0.953, 0)), Mk.glass(Color(0.8, 0.88, 0.95, 0.12)))
	for sx in [-0.78, 0.78]:
		Mk.box(self, Vector3(0.08, 0.9, 0.08), P(tc + Vector3(sx, 0.45, 0)), Mk.mat(Color("#2b2e33"), 0.5, 0.4))
		Mk.box(self, Vector3(0.1, 0.03, 0.8), P(tc + Vector3(sx, 0.015, 0)), Mk.mat(Color("#2b2e33"), 0.5, 0.4))
	Mk.box(self, Vector3(1.5, 0.06, 0.06), P(tc + Vector3(0, 0.3, 0)), Mk.mat(Color("#2b2e33"), 0.5, 0.4))
	for k in 2:
		var rp := tc + Vector3(-0.62 + k * 0.12, 0.975, 0.36)
		Mk.box(self, Vector3(0.06, 0.035, 0.18), P(rp), Mk.mat(Color("#25272b"), 0.45, 0.2), Vector3(0, 12 - k * 20, 0))
	Mk.box(self, Vector3(0.23, 0.012, 0.31), P(tc + Vector3(0.62, 0.962, 0.24)), Mk.mat(Color("#8a6a45"), 0.6), Vector3(0, -8, 0))
	Mk.box(self, Vector3(0.21, 0.004, 0.28), P(tc + Vector3(0.62, 0.97, 0.245)), paper, Vector3(0, -8, 0))
	Mk.cyl(self, 0.04, 0.1, P(tc + Vector3(0.8, 1.0, -0.3)), Mk.mat(Color("#eae6dc"), 0.4), Vector3.ZERO, -1.0, 18)
	fl._block(Vector3(1.9, 1.0, 1.04), P(tc + Vector3(0, 0.5, 0)))


## 오른쪽 벽의 관할 구역 안내도 (1.12.1): 얇은 알루미늄 테 안에 인쇄한 지도 한 장
## (Forms.area_map: 골목 · 이웃 · 카메라 위치와 보는 쪽 · 소화전 · 카메라 설치 현황 표 · 범례).
func _map_board(frame: Material, at: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = P(at)
	n.rotation_degrees.y = rot
	add_child(n)
	var w := 1.3
	var h := 0.9
	map_mat = Forms.area_map(self)
	Mk.box(n, Vector3(w, h, 0.012), Vector3.ZERO, Mk.mat(Color("#fbfaf5"), 0.85))
	_screen(n, Vector2(w - 0.012, h - 0.012), Vector3(0, 0, 0.0065), map_mat)
	for s in [-1.0, 1.0]:
		Mk.box(n, Vector3(w + 0.052, 0.026, 0.03), Vector3(0, s * (h * 0.5 + 0.013), 0.005), frame)
		Mk.box(n, Vector3(0.026, h, 0.03), Vector3(s * (w * 0.5 + 0.013), 0, 0.005), frame)


## The video wall: three panels of 2 × 3 screens, the side ones turned in, the middle top four
## one big picture of the camera on the console, a scrolling sign above.
func _wall() -> void:
	var W := 0.88
	var H := 0.495
	var bez := Mk.mat(Color("#0b0c0e"), 0.5, 0.2)
	var frame := Mk.mat(Color("#2b2e33"), 0.6, 0.3)
	var cab := Mk.mat(Color("#25282d"), 0.7)
	var segs: Array = []
	for s in 3:
		var n := Node3D.new()
		n.position = P(Vector3([-0.88, 0.0, 0.88][s], 0, -3.3))
		n.rotation_degrees.y = [14.0, 0.0, -14.0][s]
		add_child(n)
		segs.append(n)
		var cx: float = [-0.88, 0.0, 0.88][s]
		Mk.box(n, Vector3(1.76, 0.94, 0.42), Vector3(cx, 0.47, -0.12), cab)
		Mk.box(n, Vector3(1.78, 0.02, 0.44), Vector3(cx, 0.95, -0.12), frame)
		Mk.box(n, Vector3(1.78, H * 3.0 + 0.03, 0.12), Vector3(cx, 0.95 + H * 1.5, -0.08), frame)
		for k in 6:
			Mk.box(n, Vector3(0.2, 0.012, 0.004), Vector3(cx - 0.6 + k * 0.24, 0.72, 0.092), Mk.mat(Color("#121316"), 0.8))
		Mk.box(n, Vector3(1.78, 0.17, 0.08), Vector3(cx, 2.56, -0.04), bez if s == 1 else frame)
	var lx := [-1.32, -0.44, -0.44, 0.44, 0.44, 1.32]
	var order := [0, 1, 4, 5, 2, 3, 7, 8, 9, -2, -3, 10, 6, -4]
	var slot := 0
	for r in 3:
		for col in 6:
			if r < 2 and (col == 2 or col == 3):
				continue
			var s := 0 if col < 2 else (1 if col < 4 else 2)
			var y := 0.95 + H * (2.5 - r)
			Mk.box(segs[s], Vector3(W - 0.003, H - 0.003, 0.05), Vector3(lx[col], y, -0.025), bez)
			_screen(segs[s], Vector2(W - 0.014, H - 0.014), Vector3(lx[col], y, 0.0015), _mat_for(order[slot]))
			slot += 1
	Mk.box(segs[1], Vector3(W * 2.0 - 0.003, H * 2.0 - 0.003, 0.05), Vector3(0, 0.95 + H * 2.0, -0.025), bez)
	_screen(segs[1], Vector2(W * 2.0 - 0.014, H * 2.0 - 0.014), Vector3(0, 0.95 + H * 2.0, 0.0015), sel_mat)
	_bell_sign(segs[1], Vector2(W * 2.0 - 0.014, H * 2.0 - 0.014), Vector3(0, 0.95 + H * 2.0, 0.0045))
	# the scrolling sign
	_ticker_vp = SubViewport.new()
	_ticker_vp.size = Vector2i(1024, 68)
	_ticker_vp.disable_3d = true
	_ticker_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_ticker_vp)
	var bg := ColorRect.new()
	bg.color = Color("#050505")
	bg.size = Vector2(1024, 68)
	_ticker_vp.add_child(bg)
	_ticker_l = Label.new()
	_ticker_l.text = TICKER % CAMS.size()
	_ticker_l.position = Vector2(40, 6)
	_ticker_l.add_theme_font_override("font", Mk.dot_b if Mk.dot_b != null else Mk.ui)
	_ticker_l.add_theme_font_size_override("font_size", 46)
	_ticker_l.add_theme_color_override("font_color", Color("#ff9a2a"))
	_ticker_vp.add_child(_ticker_l)
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.albedo_texture = _ticker_vp.get_texture()
	_screen(segs[1], Vector2(1.74, 0.115), Vector3(0, 2.56, 0.0015), tm)
	Mk.label(segs[0], "골목 뽑기방 상황실", Vector3(-0.88, 2.56, 0.002), 64, Color("#e8ecef"), Mk.font_b, 0.0012)
	_clock_l = Mk.label(segs[2], "00:00:00", Vector3(0.88, 2.56, 0.002), 90, Color("#ff5a3a"), Mk.dot_b, 0.0012)
	_clock_l.shaded = false
	fl._block(Vector3(5.6, 2.7, 0.75), P(Vector3(0, 1.35, -3.12)))


## 1.19.0: 화장실 비상벨이 울리면 가운데 큰 화면에 어느 화장실 몇 번 칸인지 빨갛게 깜빡이며 뜬다. 위아래로는 카메라
## 화면이 그대로 보인다.
func _bell_sign(par: Node3D, size: Vector2, at: Vector3) -> void:
	_bell_vp = SubViewport.new()
	_bell_vp.size = Vector2i(1280, 716)
	_bell_vp.disable_3d = true
	_bell_vp.transparent_bg = true
	_bell_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_bell_vp)
	_bell_cv = Control.new()
	_bell_cv.size = Vector2(1280, 716)
	_bell_vp.add_child(_bell_cv)
	_bell_cv.draw.connect(_draw_bell)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _bell_vp.get_texture()
	var q := QuadMesh.new()
	q.size = size
	_bell_mi = MeshInstance3D.new()
	_bell_mi.mesh = q
	_bell_mi.material_override = m
	_bell_mi.position = at
	_bell_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bell_mi.visible = false
	par.add_child(_bell_mi)


func _draw_bell() -> void:
	var on := fl.wc.bell_on()
	var rows: Array = fl.wc.ringing()
	var n := mini(rows.size(), 4)
	var h := 250.0 + n * 92.0
	var y := (716.0 - h) / 2.0
	var bg := Color("#d4161a") if on else Color("#5a0a0c")
	_bell_cv.draw_rect(Rect2(0, 0, 1280, 716), bg, false, 44.0)
	_bell_cv.draw_rect(Rect2(0, y, 1280, h), bg)
	_bell_cv.draw_rect(Rect2(0, y, 1280, 6), Color.WHITE)
	_bell_cv.draw_rect(Rect2(0, y + h - 6, 1280, 6), Color.WHITE)
	_bell_t2(y + 98, "비상벨 울림", 74, Color.WHITE)
	for k in n:
		var t := "%s %s" % rows[k]
		if k == 3 and rows.size() > 4:
			t += " 밖에 %d곳" % (rows.size() - 4)
		_bell_t2(y + 188 + k * 92, t, 66, Color("#ffe45c"))
	_bell_t2(y + h - 40, "출동 바랍니다", 60, Color.WHITE)


func _bell_t2(y: float, t: String, px: int, c: Color) -> void:
	while px > 20 and Mk.font_b.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 1180.0:
		px -= 2
	var w := Mk.font_b.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_bell_cv.draw_string(Mk.font_b, Vector2((1280.0 - w) / 2.0, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


## 울리는 곳이 바뀌거나 깜빡일 때만 다시 그린다. 전광판에도 같은 말이 흐른다 (화재 경보가 먼저).
func _bell_tick() -> void:
	if fl.wc == null or _bell_mi == null:
		return
	var rows: Array = fl.wc.ringing()
	var sg := "" if rows.is_empty() else str(rows) + str(fl.wc.bell_on())
	if sg == _bell_sg:
		return
	var was := _bell_sg != ""
	_bell_sg = sg
	_bell_mi.visible = sg != ""
	if sg != "":
		_bell_cv.queue_redraw()
		_bell_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _fire_sign:
		return
	if sg != "":
		var w: Array = []
		for r: Array in rows:
			w.append("%s %s" % r)
		var msg := "비상벨 울림 · %s · 출동 바랍니다" % ", ".join(w)
		if _ticker_l.text != msg:
			_ticker_set(msg, Color("#ff3b30"))
	elif was:
		_ticker_set(TICKER % CAMS.size(), Color("#ff9a2a"))


func _ticker_set(t: String, c: Color) -> void:
	_ticker_l.text = t
	_ticker_l.add_theme_color_override("font_color", c)
	_ticker_l.position.x = 40.0


## 1.14.2: a wing of 2 × 3 screens at each end of the wall, turned further in: the eight cameras that
## had no screen on the wall, and four new tiles (이벤트 기록, 전력 · 온도, 출입문 상태, 비상 방송).
func _wings() -> void:
	var W := 0.88
	var H := 0.495
	var bez := Mk.mat(Color("#0b0c0e"), 0.5, 0.2)
	var frame := Mk.mat(Color("#2b2e33"), 0.6, 0.3)
	var cab := Mk.mat(Color("#25282d"), 0.7)
	var tiles := [[-8, 11, 12, 13, 14, 15], [16, -9, 17, 18, -10, -11]]
	var heads := ["카메라 12 – 16 · 이벤트", "카메라 17 – 19 · 설비"]
	for s in 2:
		var sg := -1.0 if s == 0 else 1.0
		var rot := 50.0 * -sg
		# hinged at the front outer edge of the wall's side panel
		var e := Vector3(sg * 0.88, 0, -3.3) + Basis(Vector3.UP, deg_to_rad(14.0 * -sg)) * Vector3(sg * 1.76, 0, 0)
		var n := Node3D.new()
		n.position = P(e)
		n.rotation_degrees.y = rot
		add_child(n)
		var cx := sg * 0.88
		Mk.box(n, Vector3(1.76, 0.94, 0.3), Vector3(cx, 0.47, -0.06), cab)
		Mk.box(n, Vector3(1.78, 0.02, 0.32), Vector3(cx, 0.95, -0.06), frame)
		Mk.box(n, Vector3(1.78, H * 3.0 + 0.03, 0.12), Vector3(cx, 0.95 + H * 1.5, -0.08), frame)
		for k in 6:
			Mk.box(n, Vector3(0.2, 0.012, 0.004), Vector3(cx - 0.6 + k * 0.24, 0.72, 0.092), Mk.mat(Color("#121316"), 0.8))
		Mk.box(n, Vector3(1.78, 0.17, 0.08), Vector3(cx, 2.56, -0.04), frame)
		Mk.label(n, heads[s], Vector3(cx, 2.56, 0.002), 48, Color("#c9d3dc"), Mk.font_b, 0.0012)
		var slot := 0
		for r in 3:
			for col in 2:
				var lx := cx - 0.44 + col * 0.88
				var y := 0.95 + H * (2.5 - r)
				Mk.box(n, Vector3(W - 0.003, H - 0.003, 0.05), Vector3(lx, y, -0.025), bez)
				_screen(n, Vector2(W - 0.014, H - 0.014), Vector3(lx, y, 0.0015), _mat_for(tiles[s][slot]))
				slot += 1
		fl._block(Vector3(1.8, 2.7, 0.36), n.position + Basis(Vector3.UP, deg_to_rad(rot)) * Vector3(cx, 1.35, -0.05), rot)


const HALL_CCTV := Vector3(5.95, 0, -1.85)


func _consoles() -> void:
	# 1.21.1: 작동하는 네 자리는 홀의 큰 화면을 보고 두 줄로 (앞줄 관제 콘솔 · 방재 제어반, 뒷줄 곰 · 토끼), 하나는 영상 벽 앞 줄에
	# 1.22: 오른쪽 줄을 10 cm 옮겼다 (두 책상 사이에서 옆 모니터끼리 8 cm 겹쳤다)
	# 1.23.1: 자리마다 맡은 일 (Tablet.DESKS): 손님 관리 · 운영진 호출 · 방송 · 무전 · 방재 · 전기
	for c in [[Vector3(5.95, 0, 0.2), 0.0, [3, 4, 5], false, false, "guest"], [HALL_CCTV, 0.0, [0, -1, 1], true, false, ""],
			[Vector3(7.6, 0, 0.2), 0.0, [7, 8, 9], false, false, "staff"], [Vector3(0.5, 0, 0.3), 2.0, [10, 2, 6], false, false, "pa"],
			[Vector3(7.6, 0, -1.85), 0.0, [-5, -6, -7], false, true, "bms"]]:
		_console(c[0], c[1], c[2], c[3], c[4], c[5])
	fl._usable("cctv", Vector3(1.0, 0.5, 0.4), P(HALL_CCTV + Vector3(0, 1.12, -0.26)))


## 1.21.1: three small desks in one row with the console in front of the video wall (the corner and the way by the
## hydrant stay free), and the 실장 desk with the 운영 컴퓨터 up on 3.5층.
## desk_spots: [chair seat, facing yaw, where you stand up] in world space, also where the staff sit.
var desk_spots: Array = []


func _desks() -> void:
	# 1.23.1: 업무 책상 셋은 넓힌 앞쪽 업무 구역으로 옮겼다. 책상마다 맡은 일이 있고, 모니터를 보고 E로 쓴다 (Tablet.DESKS)
	for d in [[Vector3(-1.15, 0, 4.3), 0.0, 1.2, [-12, -8], false, "wc"], [Vector3(0.85, 0, 4.3), 0.0, 1.2, [-9, 19], false, "air"],
			[Vector3(2.85, 0, 4.3), 0.0, 1.2, [-3, 15], false, "light"], [Vector3(9.5, Annex.LOFT, 0.35), 90.0, 1.2, [17, 18], true, ""]]:
		var q := Basis(Vector3.UP, deg_to_rad(d[1]))
		var at: Vector3 = d[0]
		var up := at + q * Vector3(0, 0, 1.05)
		_desk2(at, d[1], d[2], d[3], d[4], d[5])
		desk_spots.append([P(at + q * Vector3(0, 0.51, 0.6)), deg_to_rad(d[1]), P(up)])
	for s in desk_spots:
		Floors.SEATS.append(s)


func _desk2(pos: Vector3, rot: float, w: float, mons: Array, chief: bool, job := "") -> void:
	var n := Node3D.new()
	n.position = P(pos)
	n.rotation_degrees.y = rot
	add_child(n)
	var top := Mk.mat(Color("#34373d"), 0.55)
	var side := Mk.mat(Color("#c3c7cc"), 0.6, 0.1)
	var blk := Mk.mat(Color("#141518"), 0.4, 0.2)
	var alu := Mk.mat(Color("#8d9196"), 0.35, 0.6)
	Mk.box(n, Vector3(w, 0.035, 0.6), Vector3(0, 0.7425, 0), top)
	Mk.cyl(n, 0.019, w, Vector3(0, 0.742, 0.3), Mk.mat(Color("#1d1e21"), 0.7), Vector3(0, 0, 90), -1.0, 12)
	for sx in [-1.0, 1.0]:
		Mk.box(n, Vector3(0.035, 0.725, 0.58), Vector3(sx * (w / 2.0 - 0.02), 0.3625, -0.01), side)
	Mk.box(n, Vector3(w - 0.07, 0.5, 0.02), Vector3(0, 0.47, -0.27), side)
	var nm := mons.size()
	for k in nm:
		var mx := 0.0 if nm == 1 else (k - (nm - 1) / 2.0) * 0.5
		var s := Node3D.new()
		s.position = Vector3(mx, 1.02, -0.17 + absf(mx) * 0.12)
		s.rotation_degrees.y = -signf(mx) * 14.0
		n.add_child(s)
		Mk.box(s, Vector3(0.48, 0.29, 0.026), Vector3.ZERO, blk)
		_screen(s, Vector2(0.464, 0.264), Vector3(0, 0.004, 0.0135), _mat_for(mons[k]))
		Mk.sph(s, 0.003, Vector3(0.22, -0.138, 0.014), Mk.glow(Color("#4aa3ff"), 2.0), Vector3.ONE, 6)
		Mk.box(s, Vector3(0.05, 0.16, 0.02), Vector3(0, -0.18, -0.03), alu)
		Mk.box(s, Vector3(0.18, 0.01, 0.13), Vector3(0, -0.255, -0.03), alu)
	var keys := Mk.tex_mat(Mk.tiles(Color("#2a2b2f"), Color("#26272b"), Color("#0e0f11"), 128), 0.7, Vector3(16, 5, 1))
	Mk.box(n, Vector3(0.42, 0.02, 0.14), Vector3(-0.04, 0.77, 0.12), blk)
	Mk.box(n, Vector3(0.4, 0.004, 0.12), Vector3(-0.04, 0.781, 0.12), keys)
	Mk.box(n, Vector3(0.22, 0.003, 0.19), Vector3(0.3, 0.7615, 0.12), Mk.mat(Color("#1f2a3a"), 0.9))
	Mk.sph(n, 0.03, Vector3(0.3, 0.772, 0.13), blk, Vector3(0.62, 0.4, 1.0), 12)
	if chief:
		# a desk phone and a name plate; the monitors are the 운영 컴퓨터
		Mk.box(n, Vector3(0.2, 0.05, 0.2), Vector3(-0.44, 0.775, 0.02), Mk.mat(Color("#2a2c30"), 0.5), Vector3(-10, 0, 0))
		Mk.cap(n, 0.022, 0.2, Vector3(-0.525, 0.81, 0.02), blk, Vector3(90, 0, 0))
		var pl := Node3D.new()
		pl.position = Vector3(0, 0.79, -0.29)
		n.add_child(pl)
		Mk.box(pl, Vector3(0.3, 0.06, 0.012), Vector3.ZERO, Mk.mat(Color("#2b2e33"), 0.4, 0.3))
		Mk.label(pl, "운영 관리", Vector3(0, 0, -0.0065), 44, Color("#e8ecef"), Mk.font_b, 0.0007).rotation_degrees.y = 180.0
		var q2 := Basis(Vector3.UP, deg_to_rad(rot))
		fl._usable("ops", Vector3(1.0, 0.36, 0.12), n.position + q2 * Vector3(0, 1.02, -0.12), rot)
	else:
		Mk.cyl(n, 0.04, 0.1, Vector3(-0.42, 0.81, -0.05), Mk.mat(Color("#eae6dc"), 0.4), Vector3.ZERO, -1.0, 18)
	if job != "":
		# 하는 일을 적은 이름표가 모니터 위에 (앉은 사람 쪽으로)
		Mk.box(n, Vector3(0.56, 0.06, 0.012), Vector3(0, 1.2, -0.166), Mk.mat(Color("#2b2e33"), 0.4, 0.3))
		Mk.label(n, str(Tablet.DESKS[job][0]), Vector3(0, 1.2, -0.1595), 44, Color("#eef2f6"), Mk.font_b, 0.0007)
		fl._usable("desk:" + job, Vector3(w * 0.85, 0.36, 0.12), n.position + Basis(Vector3.UP, deg_to_rad(rot)) * Vector3(0, 1.02, -0.15), rot)
	_chair(n, Vector3(0, 0, 0.6))
	var q := Basis(Vector3.UP, deg_to_rad(rot))
	fl._block(Vector3(w + 0.04, 1.2, 0.62), n.position + q * Vector3(0, 0.6, -0.01), rot)
	fl._block(Vector3(0.48, 1.0, 0.48), n.position + q * Vector3(0, 0.5, 0.62), rot)


func _console(pos: Vector3, rot: float, mons: Array, main_desk: bool, bms := false, job := "") -> void:
	var n := Node3D.new()
	n.position = P(pos)
	n.rotation_degrees.y = rot
	add_child(n)
	var top := Mk.mat(Color("#34373d"), 0.55)
	var side := Mk.mat(Color("#c3c7cc"), 0.6, 0.1)
	var blk := Mk.mat(Color("#141518"), 0.4, 0.2)
	var alu := Mk.mat(Color("#8d9196"), 0.35, 0.6)
	Mk.box(n, Vector3(1.5, 0.035, 0.8), Vector3(0, 0.7425, 0), top)
	Mk.cyl(n, 0.019, 1.5, Vector3(0, 0.742, 0.4), Mk.mat(Color("#1d1e21"), 0.7), Vector3(0, 0, 90), -1.0, 12)
	for sx in [-0.73, 0.73]:
		Mk.box(n, Vector3(0.035, 0.725, 0.78), Vector3(sx, 0.3625, -0.01), side)
	Mk.box(n, Vector3(1.43, 0.6, 0.02), Vector3(0, 0.42, -0.37), side)
	Mk.box(n, Vector3(0.3, 0.42, 0.5), Vector3(-0.5, 0.21, -0.1), side)
	Mk.box(n, Vector3(0.004, 0.36, 0.12), Vector3(-0.348, 0.21, 0.152), Mk.mat(Color("#111214"), 0.5))
	for k in 3:
		Mk.sph(n, 0.004, Vector3(-0.346, 0.34 - k * 0.012, 0.13), Mk.glow(Color("#3ddc84"), 2.2), Vector3.ONE, 6)
	# monitors on one arm bar
	Mk.cyl(n, 0.022, 0.42, Vector3(0, 0.97, -0.33), alu, Vector3.ZERO, -1.0, 16)
	Mk.box(n, Vector3(0.14, 0.012, 0.1), Vector3(0, 0.766, -0.33), alu)
	Mk.box(n, Vector3(1.14, 0.035, 0.035), Vector3(0, 1.17, -0.33), alu)
	# (1.22: 조금 작게, 옆 둘은 더 안으로 돌려서 책상 폭 안에 든다. 전에는 책상 밖으로 7 cm 나갔다)
	for k in 3:
		var mx: float = [-0.52, 0.0, 0.52][k]
		var m := Node3D.new()
		m.position = Vector3(mx, 1.17, -0.29 + absf(mx) * 0.21)
		m.rotation_degrees.y = -signf(mx) * 22.0
		n.add_child(m)
		Mk.box(m, Vector3(0.5, 0.306, 0.028), Vector3.ZERO, blk)
		Mk.box(m, Vector3(0.1, 0.1, 0.03), Vector3(0, 0, -0.028), blk)
		_screen(m, Vector2(0.484, 0.28), Vector3(0, 0.005, 0.0145), _mat_for(mons[k]))
		Mk.sph(m, 0.003, Vector3(0.22, -0.146, 0.015), Mk.glow(Color("#4aa3ff"), 2.0), Vector3.ONE, 6)
	# keyboard, mouse, the rest
	var keys := Mk.tex_mat(Mk.tiles(Color("#2a2b2f"), Color("#26272b"), Color("#0e0f11"), 128), 0.7, Vector3(16, 5, 1))
	Mk.box(n, Vector3(0.44, 0.02, 0.15), Vector3(0, 0.77, 0.14), blk)
	Mk.box(n, Vector3(0.42, 0.004, 0.13), Vector3(0, 0.781, 0.14), keys)
	Mk.box(n, Vector3(0.24, 0.003, 0.2), Vector3(0.34, 0.7615, 0.14), Mk.mat(Color("#1f2a3a"), 0.9))
	Mk.sph(n, 0.03, Vector3(0.34, 0.772, 0.15), blk, Vector3(0.62, 0.4, 1.0), 12)
	if main_desk:
		# the camera controller: joystick, keys, a small screen
		Mk.box(n, Vector3(0.32, 0.045, 0.17), Vector3(-0.45, 0.7625, 0.14), blk, Vector3(-4, 0, 0))
		Mk.cyl(n, 0.024, 0.014, Vector3(-0.37, 0.792, 0.14), Mk.mat(Color("#222326"), 0.9), Vector3.ZERO, -1.0, 16)
		Mk.cyl(n, 0.008, 0.06, Vector3(-0.37, 0.82, 0.14), blk, Vector3.ZERO, -1.0, 10)
		Mk.sph(n, 0.022, Vector3(-0.37, 0.856, 0.14), Mk.mat(Color("#2a2b2f"), 0.8), Vector3(1, 1.2, 1), 14)
		for bx in 4:
			for bz in 2:
				Mk.cyl(n, 0.009, 0.006, Vector3(-0.585 + bx * 0.028, 0.788, 0.17 + bz * 0.03), Mk.mat(Color("#3a3c41"), 0.5), Vector3.ZERO, -1.0, 10)
		Mk.box(n, Vector3(0.1, 0.003, 0.035), Vector3(-0.54, 0.789, 0.1), Mk.glow(Color("#7fd0ff"), 1.4))
		Mk.cyl(n, 0.04, 0.012, Vector3(0.6, 0.766, -0.2), blk, Vector3.ZERO, -1.0, 16)
		Mk.tube(n, [Vector3(0.6, 0.77, -0.2), Vector3(0.6, 0.92, -0.2), Vector3(0.55, 1.0, -0.1), Vector3(0.5, 1.0, -0.02)], 0.006, blk)
		Mk.cyl(n, 0.012, 0.06, Vector3(0.49, 0.995, 0.0), blk, Vector3(90, 30, 0), -1.0, 10)
		Mk.cyl(n, 0.0125, 0.008, Vector3(0.476, 0.995, 0.024), Mk.glow(Color("#ff3b30"), 1.6), Vector3(90, 30, 0), -1.0, 10)
	else:
		Mk.box(n, Vector3(0.2, 0.05, 0.2), Vector3(-0.5, 0.775, 0.0), Mk.mat(Color("#2a2c30"), 0.5), Vector3(-10, 0, 0))
		Mk.cap(n, 0.022, 0.2, Vector3(-0.585, 0.81, 0.0), blk, Vector3(90, 0, 0))
		Mk.box(n, Vector3(0.06, 0.002, 0.03), Vector3(-0.46, 0.805, -0.05), Mk.glow(Color("#9fe0b0"), 1.0))
		Mk.cyl(n, 0.04, 0.1, Vector3(0.6, 0.81, -0.05), Mk.mat(Color("#eae6dc"), 0.4), Vector3.ZERO, -1.0, 18)
		Mk.box(n, Vector3(0.21, 0.004, 0.3), Vector3(0.2, 0.762, -0.1), Mk.mat(Color("#f6f4ee"), 0.9), Vector3(0, 8, 0))
	_chair(n, Vector3(0, 0, 0.72))
	var q := Basis(Vector3.UP, deg_to_rad(rot))
	# every chair can be sat in: the main desk's is the camera console, the others look at their monitors
	var cp := n.position + q * Vector3(0, 0.55, 0.72)
	if main_desk:
		fl._usable("cctv", Vector3(0.6, 1.1, 0.6), cp, rot)
	elif bms:
		fl._usable("bms", Vector3(0.6, 1.1, 0.6), cp, rot)
		Mk.box(n, Vector3(0.46, 0.06, 0.012), Vector3(0, 1.37, -0.29), Mk.mat(Color("#b8322e"), 0.5))
		Mk.label(n, "방재 · 전기 원격 제어", Vector3(0, 1.37, -0.2835), 48, Color("#ffffff"), Mk.font_b, 0.0007)
	else:
		fl._usable("seat_" + "abcd"[_seat], Vector3(0.6, 1.1, 0.6), cp, rot)
		_seat += 1
	# 1.23.1: 자리마다 하는 일을 적은 이름표, 모니터를 보고 E를 누르면 그 일을 하는 화면이 열린다
	if not bms and (job != "" or main_desk):
		Mk.box(n, Vector3(0.46, 0.06, 0.012), Vector3(0, 1.37, -0.29), Mk.mat(Color("#2b2e33"), 0.4, 0.3))
		Mk.label(n, "CCTV 관제" if main_desk else str(Tablet.DESKS[job][0]), Vector3(0, 1.37, -0.2835), 48, Color("#eef2f6"), Mk.font_b, 0.0007)
	if job != "":
		fl._usable("desk:" + job, Vector3(1.2, 0.36, 0.12), n.position + q * Vector3(0, 1.17, -0.26), rot)
	fl._block(Vector3(1.55, 1.2, 0.85), n.position + q * Vector3(0, 0.6, -0.02), rot)
	fl._block(Vector3(0.5, 1.0, 0.5), n.position + q * Vector3(0, 0.5, 0.74), rot)


func _chair(par: Node3D, pos: Vector3) -> void:
	var c := Node3D.new()
	c.position = pos
	par.add_child(c)
	var blk := Mk.mat(Color("#1b1c1f"), 0.5, 0.3)
	var cloth := Mk.fabric(Color("#2d3036"))
	for k in 5:
		var a := TAU * k / 5.0
		var d := Vector3(sin(a), 0, cos(a))
		var leg := Mk.box(c, Vector3(0.04, 0.03, 0.3), d * 0.15 + Vector3(0, 0.075, 0), blk)
		leg.rotation.y = a
		Mk.sph(c, 0.025, d * 0.29 + Vector3(0, 0.028, 0), blk, Vector3(1, 1, 0.7), 10)
	Mk.cyl(c, 0.03, 0.06, Vector3(0, 0.09, 0), blk, Vector3.ZERO, -1.0, 14)
	Mk.cyl(c, 0.022, 0.3, Vector3(0, 0.25, 0), Mk.chrome(), Vector3.ZERO, -1.0, 14)
	Mk.box(c, Vector3(0.3, 0.04, 0.3), Vector3(0, 0.41, 0), blk)
	Mk.soft(c, Vector3(0.5, 0.08, 0.48), Vector3(0, 0.47, 0), cloth, 0.03, Vector3.ZERO, 0.01)
	Mk.box(c, Vector3(0.06, 0.34, 0.03), Vector3(0, 0.62, 0.26), blk, Vector3(8, 0, 0))
	Mk.soft(c, Vector3(0.46, 0.56, 0.07), Vector3(0, 0.9, 0.29), cloth, 0.03, Vector3(8, 0, 0), 0.012)
	for sx in [-0.27, 0.27]:
		Mk.box(c, Vector3(0.03, 0.18, 0.03), Vector3(sx, 0.56, 0.05), blk)
		Mk.soft(c, Vector3(0.06, 0.03, 0.24), Vector3(sx, 0.665, 0.02), blk, 0.012)


## What stands in the four kinds of rack: recorders and network, two of servers, one of storage.
const RACKS := [
	[[1.82, 0.044, "patch"], [1.765, 0.044, "switch"], [1.64, 0.088, "nvr"], [1.53, 0.088, "nvr"], [1.42, 0.088, "nvr"], [1.2, 0.04, "drawer"], [0.34, 0.26, "ups"]],
	[[1.82, 0.044, "patch"], [1.765, 0.044, "switch"], [1.7, 0.044, "srv1"], [1.65, 0.044, "srv1"], [1.56, 0.088, "srv2"], [1.46, 0.088, "srv2"], [1.36, 0.088, "srv2"], [1.2, 0.044, "kvm"], [1.06, 0.088, "srv2"], [0.96, 0.088, "srv2"], [0.86, 0.088, "srv2"], [0.34, 0.26, "ups"]],
	[[1.82, 0.044, "switch"], [1.75, 0.044, "srv1"], [1.7, 0.044, "srv1"], [1.65, 0.044, "srv1"], [1.56, 0.088, "srv2"], [1.46, 0.088, "srv2"], [1.36, 0.088, "srv2"], [1.26, 0.088, "srv2"], [1.06, 0.088, "srv2"], [0.96, 0.088, "srv2"], [0.34, 0.26, "ups"]],
	[[1.82, 0.044, "switch"], [1.72, 0.088, "disk"], [1.62, 0.088, "disk"], [1.52, 0.088, "disk"], [1.42, 0.088, "disk"], [1.3, 0.044, "srv1"], [1.25, 0.044, "srv1"], [1.06, 0.088, "disk"], [0.96, 0.088, "disk"], [0.86, 0.088, "disk"], [0.34, 0.26, "ups"]],
]
var _pool := {}
var _pool_n := 0


## A rack on its own against a wall.
func _rack_at(z: float, label: String, units: Array, x: float, rot: float) -> void:
	var n := Node3D.new()
	n.position = P(Vector3(x, 0, z))
	n.rotation_degrees.y = rot
	add_child(n)
	_rack_build(n, units)
	Mk.merge(n)
	Mk.label(n, label, Vector3(-0.1, 1.88, 0.413), 40, Color("#2b2723"), Mk.font_b, 0.0008)
	fl._block(Vector3(0.82, 2.0, 0.62), P(Vector3(x, 1.0, z)))


## The blinking lights share a few materials, so a whole rack can be one mesh.
func _bl(c: Color) -> StandardMaterial3D:
	if not _pool.has(c):
		var l: Array = []
		for k in 5:
			var m: StandardMaterial3D = Mk.glow(c, 2.5).duplicate()
			l.append(m)
			_blink.append(m)
		_pool[c] = l
	_pool_n += 1
	return _pool[c][(_pool_n * 7) % 5]


func _rack_build(n: Node3D, units: Array) -> void:
	var blk := Mk.mat(Color("#16171a"), 0.5, 0.4)
	var silver := Mk.mat(Color("#a7abb0"), 0.35, 0.6)
	var dk := Mk.mat(Color("#232529"), 0.5, 0.3)
	var hole := Mk.mat(Color("#0b0c0e"), 0.8)
	Mk.box(n, Vector3(0.6, 0.04, 0.8), Vector3(0, 1.98, 0), blk)
	Mk.box(n, Vector3(0.6, 0.08, 0.8), Vector3(0, 0.04, 0), blk)
	for sx in [-0.285, 0.285]:
		Mk.box(n, Vector3(0.03, 2.0, 0.8), Vector3(sx, 1.0, 0), blk)
	Mk.box(n, Vector3(0.54, 1.9, 0.02), Vector3(0, 1.0, -0.39), dk)
	for sx in [-0.235, 0.235]:
		Mk.box(n, Vector3(0.02, 1.86, 0.02), Vector3(sx, 1.0, 0.33), Mk.mat(Color("#55585d"), 0.4, 0.5))
	var fz := 0.337
	for u in units:
		var y: float = u[0]
		var h: float = u[1]
		var kind: String = u[2]
		Mk.box(n, Vector3(0.46, h - 0.004, 0.55), Vector3(0, y, 0.06), silver if kind in ["nvr", "srv2", "amp"] else dk)
		match kind:
			"patch", "switch":
				for k in 24:
					var px := -0.2 + (k % 12) * 0.031
					var py := y + (0.009 if k < 12 else -0.009)
					Mk.box(n, Vector3(0.02, 0.012, 0.004), Vector3(px, py, fz), hole)
					if kind == "switch":
						Mk.box(n, Vector3(0.004, 0.003, 0.002), Vector3(px + 0.007, py + 0.006, fz + 0.002), _bl(Color("#3ddc84")))
					elif k % 3 != 2:
						Mk.tube(n, [Vector3(px, py, fz + 0.004), Vector3(px, py - 0.01, fz + 0.04), Vector3(px + 0.01, y - 0.05, fz + 0.06)], 0.0025, Mk.mat([Color("#2f6fd6"), Color("#e0b84a"), Color("#d6331d")][int(k / 4.0) % 3], 0.6))
			"nvr":
				for k in 4:
					Mk.box(n, Vector3(0.075, 0.05, 0.003), Vector3(-0.08 + k * 0.085, y, fz), Mk.mat(Color("#7d8187"), 0.4, 0.5))
				Mk.sph(n, 0.004, Vector3(-0.2, y + 0.015, fz), Mk.glow(Color("#3ddc84"), 2.6), Vector3.ONE, 6)
				Mk.sph(n, 0.004, Vector3(-0.2, y - 0.008, fz), _bl(Color("#4aa3ff")), Vector3.ONE, 6)
				Mk.box(n, Vector3(0.08, 0.004, 0.002), Vector3(-0.13, y + 0.025, fz), Mk.mat(Color("#2a2c30"), 0.5))
			"srv1", "srv2":
				# a server: drive bays with a light each, a vent strip, the power light and pull handles
				var bays := 8 if kind == "srv1" else 12
				var rows := 1 if kind == "srv1" else 2
				for k in bays:
					var r := int(k / (bays / rows))
					var cix := k % (bays / rows)
					var bxp := -0.17 + cix * (0.3 / (bays / rows - 1))
					var byp := y + (0.0 if rows == 1 else (0.019 if r == 0 else -0.019))
					Mk.box(n, Vector3(0.034, 0.03, 0.003), Vector3(bxp, byp, fz), Mk.mat(Color("#2c2e33"), 0.5))
					var lc := Color("#3ddc84") if k % 5 != 3 else Color("#4aa3ff")
					var lg := _bl(lc) if k % 3 == 0 else Mk.glow(lc, 2.4)
					Mk.box(n, Vector3(0.005, 0.003, 0.002), Vector3(bxp + 0.011, byp - 0.01, fz + 0.002), lg)
				Mk.box(n, Vector3(0.012, h - 0.016, 0.006), Vector3(-0.212, y, fz + 0.002), Mk.chrome())
				Mk.box(n, Vector3(0.012, h - 0.016, 0.006), Vector3(0.212, y, fz + 0.002), Mk.chrome())
				Mk.sph(n, 0.004, Vector3(0.19, y + h / 2.0 - 0.012, fz), Mk.glow(Color("#7fd0ff"), 2.4), Vector3.ONE, 6)
			"disk":
				# a storage shelf: twelve upright drive trays with lights
				for k in 12:
					var dxp := -0.185 + k * 0.0336
					Mk.box(n, Vector3(0.028, h - 0.02, 0.003), Vector3(dxp, y, fz), Mk.mat(Color("#34373d"), 0.5))
					Mk.box(n, Vector3(0.016, 0.003, 0.002), Vector3(dxp, y - h / 2.0 + 0.018, fz + 0.002), Mk.mat(Color("#8d9196"), 0.4, 0.5))
					var dc := Color("#4aa3ff") if k % 4 else Color("#3ddc84")
					var dg := _bl(dc) if k % 2 == 0 else Mk.glow(dc, 2.4)
					Mk.box(n, Vector3(0.004, 0.004, 0.002), Vector3(dxp, y + h / 2.0 - 0.016, fz + 0.002), dg)
			"kvm":
				Mk.box(n, Vector3(0.3, 0.012, 0.01), Vector3(0, y - 0.01, fz + 0.004), silver)
				Mk.box(n, Vector3(0.08, 0.01, 0.006), Vector3(0, y + 0.01, fz + 0.002), Mk.mat(Color("#2a2c30"), 0.5))
			"drawer":
				Mk.box(n, Vector3(0.1, 0.012, 0.01), Vector3(0, y, fz + 0.004), silver)
			"amp":
				# a power amplifier: two lit level meters, the volume knob, the power switch and lamp
				for k in 2:
					Mk.box(n, Vector3(0.07, 0.035, 0.003), Vector3(-0.17 + k * 0.085, y + 0.005, fz), Mk.glow(Color("#ffb347"), 1.1))
					Mk.box(n, Vector3(0.002, 0.028, 0.002), Vector3(-0.18 + k * 0.095, y + 0.003, fz + 0.0025), hole, Vector3(0, 0, 25.0 - k * 40.0))
				Mk.cyl(n, 0.03, 0.02, Vector3(0.1, y, fz + 0.008), Mk.mat(Color("#2a2c30"), 0.4, 0.3), Vector3(90, 0, 0), -1.0, 20)
				Mk.box(n, Vector3(0.02, 0.03, 0.006), Vector3(0.19, y - 0.01, fz + 0.002), Mk.mat(Color("#c8323d"), 0.5))
				Mk.sph(n, 0.004, Vector3(0.19, y + 0.022, fz), Mk.glow(Color("#3ddc84"), 2.6), Vector3.ONE, 6)
			"zone":
				# the zone keys: one per floor, and all at once in red
				var zs := ["1층", "2층", "3층", "지하", "골목", "슈퍼", "전체"]
				for k in zs.size():
					var bx := -0.19 + k * 0.063
					Mk.box(n, Vector3(0.04, 0.018, 0.006), Vector3(bx, y - 0.007, fz + 0.002), Mk.mat(Color("#c8323d") if k == 6 else Color("#e9e6dc"), 0.5))
					Mk.label(n, zs[k], Vector3(bx, y + 0.012, fz + 0.001), 22, Color("#e8ecef"), Mk.font_b, 0.0006)
			"player":
				# a disc and memory player: the slot, the lit display, five keys
				Mk.box(n, Vector3(0.16, 0.006, 0.003), Vector3(-0.1, y + 0.012, fz), hole)
				Mk.box(n, Vector3(0.09, 0.03, 0.003), Vector3(0.1, y + 0.008, fz), Mk.glow(Color("#7fd0ff"), 0.9))
				for k in 5:
					Mk.cyl(n, 0.007, 0.006, Vector3(-0.16 + k * 0.03, y - 0.02, fz + 0.002), Mk.mat(Color("#3a3c41"), 0.5), Vector3(90, 0, 0), -1.0, 10)
			"ups":
				Mk.box(n, Vector3(0.09, 0.05, 0.003), Vector3(0.12, y + 0.06, fz), Mk.glow(Color("#6fd08a"), 1.2))
				Mk.cyl(n, 0.012, 0.006, Vector3(0.12, y - 0.02, fz), Mk.mat(Color("#3a3c41"), 0.5), Vector3(90, 0, 0), -1.0, 12)
				for k in 8:
					Mk.box(n, Vector3(0.3, 0.006, 0.003), Vector3(-0.08, y - 0.1 + k * 0.025, fz), hole)
	Mk.box(n, Vector3(0.56, 1.92, 0.01), Vector3(0, 1.0, 0.405), Mk.glass(Color(0.12, 0.14, 0.16, 0.35)))
	Mk.box(n, Vector3(0.02, 0.2, 0.02), Vector3(0.24, 1.1, 0.42), Mk.chrome())
	Mk.box(n, Vector3(0.24, 0.07, 0.002), Vector3(-0.1, 1.88, 0.411), Mk.mat(Color("#f4f1e6"), 0.6))


## 1.14.2: the rest of the new equipment. Left wall: the 비상 방송 rack, a low cabinet with the printer
## and the radio charger; the stand air conditioner at the end of the right wall by the monitor wing, the
## water purifier and the alley's map on the wall behind that wing (1.22.0).
func _machines() -> void:
	_rack_at(-0.6, "비상 방송", [[1.8, 0.088, "amp"], [1.69, 0.088, "amp"], [1.58, 0.044, "zone"], [1.51, 0.044, "zone"], [1.4, 0.088, "player"], [1.2, 0.04, "drawer"], [0.34, 0.26, "ups"]], -3.55, 90.0)
	# the low cabinet
	var grey := Mk.mat(Color("#c3c7cc"), 0.6, 0.1)
	var dk := Mk.mat(Color("#2a2c30"), 0.5)
	var blk := Mk.mat(Color("#16171a"), 0.45, 0.2)
	Mk.box(self, Vector3(0.5, 0.73, 0.84), P(Vector3(-3.74, 0.365, 0.2)), grey)
	Mk.box(self, Vector3(0.52, 0.025, 0.86), P(Vector3(-3.74, 0.7425, 0.2)), Mk.mat(Color("#34373d"), 0.55))
	for z in [-0.01, 0.41]:
		Mk.box(self, Vector3(0.004, 0.6, 0.4), P(Vector3(-3.488, 0.37, z)), Mk.mat(Color("#b3b8bd"), 0.6, 0.1))
		Mk.box(self, Vector3(0.012, 0.1, 0.012), P(Vector3(-3.48, 0.5, z + (0.17 if z < 0.2 else -0.17))), Mk.chrome())
	# the printer: body, scanner lid, paper in the tray, the small lit panel
	var pn := Node3D.new()
	pn.position = P(Vector3(-3.72, 0.755, 0.0))
	pn.rotation_degrees.y = 90.0
	add_child(pn)
	var pw := Mk.mat(Color("#e4e5e3"), 0.5)
	Mk.soft(pn, Vector3(0.42, 0.2, 0.36), Vector3(0, 0.1, 0), pw, 0.015)
	Mk.soft(pn, Vector3(0.42, 0.05, 0.36), Vector3(0, 0.226, 0), Mk.mat(Color("#cfd1d0"), 0.45), 0.012)
	Mk.box(pn, Vector3(0.3, 0.03, 0.004), Vector3(0, 0.13, 0.181), dk)
	Mk.box(pn, Vector3(0.21, 0.004, 0.2), Vector3(0, 0.12, 0.088), Mk.mat(Color("#fbfaf6"), 0.9))
	Mk.box(pn, Vector3(0.34, 0.004, 0.002), Vector3(0, 0.04, 0.181), Mk.mat(Color("#b8bbbd"), 0.5))
	Mk.box(pn, Vector3(0.1, 0.03, 0.06), Vector3(0.14, 0.23, 0.17), dk, Vector3(-20, 0, 0))
	Mk.box(pn, Vector3(0.05, 0.022, 0.002), Vector3(0.13, 0.236, 0.2), Mk.glow(Color("#7fd0ff"), 0.9), Vector3(-20, 0, 0))
	# the radio charger: six radios standing in their slots, a green lamp under each
	var cn := Node3D.new()
	cn.position = P(Vector3(-3.76, 0.755, 0.44))
	cn.rotation_degrees.y = 90.0
	add_child(cn)
	Mk.box(cn, Vector3(0.36, 0.05, 0.12), Vector3(0, 0.025, 0), blk)
	radio_slot = Node3D.new()
	cn.add_child(radio_slot)
	for k in 6:
		var rx := -0.15 + k * 0.06
		var rn: Node3D = radio_slot if k == 0 else cn
		Mk.box(rn, Vector3(0.046, 0.12, 0.032), Vector3(rx, 0.105, -0.005), blk)
		Mk.box(rn, Vector3(0.03, 0.04, 0.002), Vector3(rx, 0.12, 0.0115), Mk.mat(Color("#3a3c41"), 0.4))
		Mk.cyl(rn, 0.005, 0.08, Vector3(rx + 0.012, 0.205, -0.01), blk, Vector3.ZERO, -1.0, 8)
		Mk.box(cn, Vector3(0.01, 0.006, 0.002), Vector3(rx, 0.03, 0.061), Mk.glow(Color("#3ddc84") if k != 4 else Color("#ffb347"), 2.0))
	fl._block(Vector3(0.56, 1.0, 0.9), P(Vector3(-3.74, 0.5, 0.2)))
	fl._usable("radio", Vector3(0.36, 0.42, 0.44), P(Vector3(-3.6, 1.0, 0.44)))
	fl._usable("pa", Vector3(0.06, 0.7, 0.56), P(Vector3(-3.12, 1.5, -0.6)))
	# 1.22.0: with the wall to the hall gone, the purifier and the map stand on the wall behind the right wing
	fl.purifier(self, P(Vector3(3.82, 0, -3.31)), 0.0)
	fl._block(Vector3(0.32, 1.2, 0.4), P(Vector3(3.82, 0.6, -3.31)))
	fl._usable("water", Vector3(0.3, 0.6, 0.12), P(Vector3(3.82, 0.85, -3.09)))
	# the stand air conditioner: a slim white tower, louvres over the outlet, the set temperature, the intake
	var an := Node3D.new()
	an.position = P(Vector3(3.84, 0, -1.27))
	an.rotation_degrees.y = -90.0
	add_child(an)
	var aw := Mk.mat(Color("#f3f4f2"), 0.35)
	Mk.box(an, Vector3(0.34, 0.02, 0.28), Vector3(0, 0.01, 0), Mk.mat(Color("#8c9196"), 0.5))
	Mk.soft(an, Vector3(0.36, 1.72, 0.3), Vector3(0, 0.88, 0), aw, 0.04)
	Mk.box(an, Vector3(0.24, 0.62, 0.006), Vector3(0, 1.32, 0.151), Mk.mat(Color("#2b2e33"), 0.5))
	for k in 8:
		Mk.box(an, Vector3(0.24, 0.008, 0.024), Vector3(0, 1.05 + k * 0.077, 0.163), Mk.mat(Color("#d6d9db"), 0.4), Vector3(-25, 0, 0))
	Mk.cyl(an, 0.05, 0.006, Vector3(0, 0.86, 0.151), Mk.mat(Color("#1b1d21"), 0.3), Vector3(90, 0, 0), -1.0, 24)
	_stand_l = Mk.label(an, "24°", Vector3(0, 0.865, 0.1545), 60, Color("#7fd6ff"), Mk.dot_b, 0.0007)
	_stand_l.shaded = false
	for k in 6:
		Mk.box(an, Vector3(0.26, 0.01, 0.004), Vector3(0, 0.2 + k * 0.04, 0.151), Mk.mat(Color("#c9ccce"), 0.5))
	fl._block(Vector3(0.3, 1.8, 0.36), P(Vector3(3.84, 0.9, -1.27)))


# --- the stairs between 2층 and 3층 ------------------------------------------------------------

func _leaf(hinge: Vector3, rot_y: float, w: float, h: float, m: Material, sign_text: String) -> Node3D:
	var pv := Node3D.new()
	pv.position = hinge
	pv.rotation_degrees.y = rot_y
	add_child(pv)
	# the pivot is the hinge edge of the room-side face, so the leaf never swings into its frame
	Mk.box(pv, Vector3(w - 0.01, h, 0.045), Vector3(w / 2.0, h / 2.0, 0.0225), m)
	var chr := Mk.chrome()
	for zs in [-1.0, 1.0]:
		var z0: float = 0.0 if zs < 0.0 else 0.045
		Mk.box(pv, Vector3(0.04, 0.2, 0.008), Vector3(w - 0.09, 1.0, z0 + zs * 0.004), chr)
		Mk.cyl(pv, 0.009, 0.05, Vector3(w - 0.09, 1.04, z0 + zs * 0.025), chr, Vector3(90, 0, 0), -1.0, 12)
		Mk.box(pv, Vector3(0.12, 0.016, 0.016), Vector3(w - 0.14, 1.04, z0 + zs * 0.05), chr)
	for y in [0.25, 1.0, 1.8]:
		Mk.cyl(pv, 0.008, 0.1, Vector3(0.0, y, 0.0), chr, Vector3.ZERO, -1.0, 10)
	Mk.box(pv, Vector3(w - 0.06, 0.2, 0.004), Vector3(w / 2.0, 0.12, -0.002), Mk.mat(Color("#b8bdc2"), 0.3, 0.8))
	Mk.box(pv, Vector3(0.3, 0.1, 0.003), Vector3(w / 2.0, 1.55, -0.0015), Mk.mat(Color("#f4f1e6"), 0.6))
	var l := Mk.label(pv, sign_text, Vector3(w / 2.0, 1.55, -0.0035), 48, Color("#2b2723"), Mk.font_b, 0.0008)
	l.rotation_degrees.y = 180.0
	return pv


func _stair_doors() -> void:
	var steel := Mk.mat(Color("#8e979d"), 0.45, 0.35)
	var trim: Material = Mk.mat(Color("#e9e4d8"), 0.6)
	var o2 := Floors.O2
	# 2층: in the right wall by the stairs down, opening into the room (1.25.0: 호두나무 문과 문틀)
	trim = Floors._surf("wood", 0.8, 0.45, "wood_n", 0.5, "", Color("#4d3324"), 0.3)
	for z in [-0.075, 0.775]:
		Mk.box(self, Vector3(0.1, 2.1, 0.05), o2 + Vector3(2.65, 1.05, z), trim)
	for z in [-0.085, 0.785]:
		Mk.box(self, Vector3(0.02, 2.17, 0.07), o2 + Vector3(2.59, 1.085, z), trim)
	Mk.box(self, Vector3(0.02, 0.07, 1.04), o2 + Vector3(2.59, 2.135, 0.35), trim)
	_doors["a"] = [_leaf(o2 + Vector3(2.6, 0, 0.75), 90.0, 0.8, 2.08, Floors._surf("wood", 0.8, 0.42, "wood_n", 0.5, "", Color("#6e4c36"), 0.35), "3층 상황실"), 90.0]
	Mk.box(self, Vector3(0.006, 0.17, 0.56), o2 + Vector3(2.597, 2.4, 0.35), Mk.mat(Color("#fbfaf6"), 0.8))
	fl._text(self, "3층 상황실 ↑", o2 + Vector3(2.592, 2.4, 0.35), 76, Color("#2b2723"), Mk.dot_b, 0.0006, -90.0)
	stairwell(fl, o2 + Vector3(2.7, 0, 0.35), 0.0, true)
	fl._usable("f3_up", Vector3(0.1, 2.0, 0.8), o2 + Vector3(2.56, 1.0, 0.35))
	# 3층: in the front wall, opening into the room
	_doors["b"] = [_leaf(P(Vector3(-3.4, 0, 3.5)), 0.0, 0.8, 2.08, steel, "2층 ↓"), 0.0]
	stairwell(fl, P(Vector3(-3.0, 0, 3.6)), -90.0, false)
	fl._usable("f3_down", Vector3(0.8, 2.0, 0.1), P(Vector3(-3.0, 1.0, 3.45)))


## 1.15.0: a whole flight behind each of the two doors (there were three steps and a wall): a landing, 15 steps
## with yellow nosings, two-tone walls, rails on brackets on both sides, a ceiling that follows the steps and a
## second door on the far landing. Local +x runs away from the door, its sill at the origin; 1 m wide.
static func stairwell(fl: Node3D, at: Vector3, rot: float, up: bool, w := 1.0, X0 := 0.5, names: Array = []) -> void:
	const N := 15
	const RISE := 0.19
	const RUN := 0.25
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = rot
	fl.add_child(n)
	if names.is_empty():
		names = ["3층 상황실", "2", "3"] if up else ["2층 홀", "3", "2"]
	var hw := w / 2.0
	# 1.25.0: 밝은 돌 계단에 황동 코, 크림색 회벽에 호두나무 띠와 황동 줄, 호두나무 손잡이
	var conc := Mk.mat(Color("#c9c1b2"), 0.55)
	var tread := Mk.mat(Color("#d6cfc2"), 0.45)
	var cream := Lux.plaster(Color("#e6dfd2"))
	var green := Lux.walnut_dark()
	var nose := Lux.brass()
	var rail := Lux.walnut()
	var sg := 1.0 if up else -1.0
	var top := sg * RISE * N
	var x1 := X0 + RUN * (N - 1)
	var x2 := x1 + 1.0
	var lo := minf(0.0, top)
	var hi := maxf(0.0, top)
	# the near landing, the steps, the far landing
	Mk.box(n, Vector3(X0, 0.1, w), Vector3(X0 / 2.0, -0.05, 0), tread)
	for i in N - 1:
		var y := sg * RISE * (i + 1)
		var x := X0 + RUN * (i + 0.5)
		Mk.box(n, Vector3(RUN, 0.34, w), Vector3(x, y - 0.17, 0), conc)
		Mk.box(n, Vector3(RUN - 0.03, 0.004, w - 0.02), Vector3(x + 0.013 * sg, y + 0.001, 0), tread)
		Mk.box(n, Vector3(0.035, 0.008, w - 0.02), Vector3(x - sg * (RUN / 2.0 - 0.018), y + 0.003, 0), nose)
	Mk.box(n, Vector3(x2 - x1, 0.34, w), Vector3((x1 + x2) / 2.0, top - 0.17, 0), tread)
	Mk.box(n, Vector3(0.035, 0.008, w - 0.02), Vector3(x1 + 0.018 if up else X0 - 0.018, (top if up else 0.0) + 0.003, 0), nose)
	# walls: cream, with a darker band 1.1 m high that climbs with the steps
	var line := func(h: float) -> Array:
		return [Vector2(0, h), Vector2(X0, h), Vector2(x1, top + h), Vector2(x2, top + h)]
	for z: float in [-hw - 0.05, hw + 0.05]:
		Mk.box(n, Vector3(x2 + 0.1, hi - lo + 2.8, 0.1), Vector3((x2 + 0.1) / 2.0, (hi + lo + 2.4) / 2.0, z), cream)
		var side := -signf(z)
		var zi: float = z + side * 0.0515
		var band: Array = line.call(1.1)
		var foot: Array = line.call(-0.3)
		for k in 3:
			Mk.part(n, _sheet([Vector3(band[k].x, band[k].y, zi), Vector3(band[k + 1].x, band[k + 1].y, zi), Vector3(foot[k + 1].x, foot[k + 1].y, zi), Vector3(foot[k].x, foot[k].y, zi)], Vector3(0, 0, side)), Vector3.ZERO, green)
			var stripe: Array = line.call(1.13)
			Mk.part(n, _sheet([Vector3(stripe[k].x, stripe[k].y, zi), Vector3(stripe[k + 1].x, stripe[k + 1].y, zi), Vector3(band[k + 1].x, band[k + 1].y, zi), Vector3(band[k].x, band[k].y, zi)], Vector3(0, 0, side)), Vector3.ZERO, Lux.brass())
		# the rail, 6 cm off the wall
		var zr: float = z + side * 0.115
		var rl: Array = line.call(0.88)
		# (1.19.0: behind 1층's door, which opens in against this wall, the rail starts past the open leaf)
		var r0 := 0.67 if X0 > 0.6 and z < 0.0 else 0.12
		Mk.tube(n, [Vector3(r0, rl[0].y, zr), Vector3(rl[1].x - 0.02, rl[1].y, zr), Vector3(rl[1].x + 0.06, rl[1].y + sg * 0.03, zr), Vector3(rl[2].x - 0.06, rl[2].y - sg * 0.03, zr), Vector3(rl[2].x + 0.02, rl[2].y, zr), Vector3(x2 - 0.1, rl[3].y, zr)], 0.019, rail)
		for k in 6:
			var t := (k + 0.5) / 6.0
			var bx := maxf(lerpf(0.25, x2 - 0.2, t), r0 + 0.05)
			var by := 0.88 + (0.0 if bx < X0 else (top if bx > x1 else sg * RISE * N * (bx - X0) / (x1 - X0)))
			Mk.cyl(n, 0.006, 0.06, Vector3(bx, by - 0.03, zr - side * 0.028), Lux.brass(), Vector3(62.0 * side, 0, 0), -1.0, 8)
			Mk.cyl(n, 0.02, 0.005, Vector3(bx, by - 0.045, zi + side * 0.0025), Lux.brass(), Vector3(90, 0, 0), -1.0, 12)
	# the ceiling follows the steps
	var h0 := 2.5
	var cl: Array = [Vector2(-0.02, h0), Vector2(X0 + (0.0 if up else 0.5), h0), Vector2(x1 + (-0.3 if up else 0.0), top + h0), Vector2(x2 + 0.1, top + h0)]
	for k in 3:
		Mk.part(n, _sheet([Vector3(cl[k].x, cl[k].y, -hw), Vector3(cl[k + 1].x, cl[k + 1].y, -hw), Vector3(cl[k + 1].x, cl[k + 1].y, hw), Vector3(cl[k].x, cl[k].y, hw)], Vector3.DOWN), Vector3.ZERO, Mk.mat(Color("#e4e1d7"), 0.9))
	# a lamp over each landing
	for lp: Vector3 in [Vector3(0.36, h0 - 0.02, 0), Vector3(x1 + 0.45, top + h0 - 0.02, 0)]:
		Mk.box(n, Vector3(0.14, 0.03, w * 0.6), lp, Mk.mat(Color("#f4f4f0"), 0.5))
		Mk.box(n, Vector3(0.1, 0.012, w * 0.6 - 0.04), lp - Vector3(0, 0.018, 0), Mk.glow(Color("#fff4dc"), 2.2))
	# the far landing's end wall with the other floor's door
	var ex := Vector3(x2, top, 0)
	Mk.box(n, Vector3(0.1, 3.0, w + 0.2), ex + Vector3(0.05, 1.3, 0), cream)
	var steel := Lux.walnut()
	var trim := Lux.walnut_dark()
	var dw := minf(0.79, w - 0.16)
	for z: float in [-dw / 2.0 - 0.035, dw / 2.0 + 0.035]:
		Mk.box(n, Vector3(0.05, 2.1, 0.06), ex + Vector3(-0.025, 1.05, z), trim)
	Mk.box(n, Vector3(0.05, 0.06, dw + 0.13), ex + Vector3(-0.025, 2.11, 0), trim)
	Mk.box(n, Vector3(0.03, 2.06, dw), ex + Vector3(-0.015, 1.04, 0), steel)
	Mk.box(n, Vector3(0.006, 0.2, dw - 0.07), ex + Vector3(-0.033, 0.14, 0), Lux.brass())
	Mk.box(n, Vector3(0.008, 0.2, 0.045), ex + Vector3(-0.034, 1.0, dw / 2.0 - 0.095), Lux.brass())
	Mk.cyl(n, 0.009, 0.05, ex + Vector3(-0.06, 1.04, dw / 2.0 - 0.095), Lux.brass(), Vector3(0, 0, 90), -1.0, 12)
	Mk.box(n, Vector3(0.016, 0.016, 0.12), ex + Vector3(-0.085, 1.04, dw / 2.0 - 0.145), Lux.brass())
	Mk.box(n, Vector3(0.004, 0.12, 0.36), ex + Vector3(-0.032, 1.55, 0), Mk.mat(Color("#c9a663"), 0.4, 0.5))
	(fl as Floors)._text(n, str(names[0]), ex + Vector3(-0.0345, 1.55, 0), 60, Color("#2b2723"), Mk.font_b, 0.0009, -90.0)
	# the floor's number, painted large on the wall of each landing
	for e: Array in [[names[1], Vector3(0.25, 1.62, -hw + 0.0065) if X0 < 0.6 else Vector3(X0 - 0.3, 1.62, hw - 0.0065), 0.0 if X0 < 0.6 else 180.0], [names[2], Vector3(x1 + 0.5, top + 1.62, -hw + 0.0065), 0.0]]:
		(fl as Floors)._text(n, str(e[0]) + "층", e[1], 120, Color("#8a6a3a"), Mk.font_sign, 0.0014, float(e[2]))
	for lp: Vector3 in [Vector3(0.5, h0 - 0.25, 0), Vector3(x1 + 0.2, top + h0 - 0.3, 0)]:
		var l := OmniLight3D.new()
		l.position = lp
		l.omni_range = 3.4
		l.light_energy = 0.55
		l.light_color = Color("#fff1dc")
		n.add_child(l)
	Mk.merge(n)


## Four corners in order → a flat sheet seen from the side n points to.
static func _sheet(q: Array, nm: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flip: bool = (Vector3(q[1]) - Vector3(q[0])).cross(Vector3(q[2]) - Vector3(q[0])).dot(nm) > 0.0
	for k in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
		st.set_normal(nm)
		st.add_vertex(q[k])
	return st.commit()


## 가로등 기둥의 분배함과 안내판. 1.16.0: 기둥 앞뒤에 하나씩 있어서 어느 쪽에서 봐도 문과 글씨가 보인다. 글씨는 판에 맞춰
## 크기를 잡는다 (전에는 문과 판 밖으로 넘쳤다).
func _pole_box() -> void:
	var root := Node3D.new()
	add_child(root)
	var dk := Mk.mat(Color("#3a3d42"), 0.5, 0.4)
	for s in 2:
		var n := Node3D.new()
		n.position = Vector3(0, 0, 5.6)
		n.rotation_degrees.y = 180.0 if s == 0 else 0.0
		root.add_child(n)
		_pole_side(n, s == 0)
	# bands that hold the two boxes and the two signs together round the pole
	for y in [2.0, 2.3, 2.6, 2.8]:
		Mk.cyl(root, 0.052, 0.024, Vector3(0, y, 5.6), dk, Vector3.ZERO, -1.0, 20)
	# the conduit from the ground, the cable up to the cameras
	Mk.cyl(root, 0.014, 1.94, Vector3(-0.07, 0.97, 5.5), dk, Vector3.ZERO, -1.0, 10)
	Mk.tube(root, [Vector3(0.1, 2.36, 5.48), Vector3(0.1, 2.44, 5.5), Vector3(0.07, 2.5, 5.6), Vector3(0.06, 2.82, 5.6), Vector3(0.0, 2.92, 5.655), Vector3(-0.05, 2.95, 5.64)], 0.011, dk)
	fl._layer_all(root)


## One side of the pole, its front toward local +z: a steel cabinet with its door, and the sign over it.
func _pole_side(n: Node3D, meter: bool) -> void:
	var grey := Mk.mat(Color("#a9afb3"), 0.5, 0.35)
	var lite := Mk.mat(Color("#c4c9cc"), 0.5, 0.3)
	var dk := Mk.mat(Color("#33363b"), 0.5, 0.3)
	var chr := Mk.chrome()
	var b := Vector3(0, 2.15, 0.13)
	# the cabinet: body, a rain lid that runs out over the door, the door with its gasket line
	Mk.box(n, Vector3(0.07, 0.34, 0.04), Vector3(0, 2.15, 0.065), dk)
	Mk.box(n, Vector3(0.34, 0.42, 0.11), b, grey)
	Mk.box(n, Vector3(0.38, 0.012, 0.16), b + Vector3(0, 0.222, 0.012), lite, Vector3(5, 0, 0))
	Mk.box(n, Vector3(0.316, 0.396, 0.003), b + Vector3(0, 0, 0.0555), dk)
	Mk.box(n, Vector3(0.308, 0.388, 0.01), b + Vector3(0, 0, 0.0605), lite)
	for y in [-0.13, 0.13]:
		Mk.cyl(n, 0.006, 0.05, b + Vector3(-0.163, y, 0.06), dk, Vector3.ZERO, -1.0, 12)
	var f := b + Vector3(0, 0, 0.0655)
	# name plate, warning plate with its triangle, handle with a keyhole, louvres at the bottom
	Mk.box(n, Vector3(0.26, 0.082, 0.003), f + Vector3(0, 0.126, 0.0015), Mk.mat(Color("#24425f"), 0.5))
	Loft.text(n, "CCTV · 가로등", f + Vector3(0, 0.1515, 0.0035), 0.2, 0.023, Color("#dbe7f1"), Mk.font_b)
	Loft.text(n, "분배함", f + Vector3(0, 0.115, 0.0035), 0.2, 0.04, Color.WHITE, Mk.font_b)
	Mk.box(n, Vector3(0.19, 0.066, 0.003), f + Vector3(-0.03, 0.028, 0.0015), Mk.mat(Color("#f2c230"), 0.6))
	_warn_tri(n, f + Vector3(-0.092, 0.028, 0.0033), 0.05)
	Loft.text(n, "감전 주의", f + Vector3(0.0, 0.037, 0.0035), 0.11, 0.032, Color("#1d1f23"), Mk.font_b)
	Loft.text(n, "열지 마세요", f + Vector3(0.0, 0.012, 0.0035), 0.1, 0.018, Color("#1d1f23"), Mk.font_b)
	Mk.box(n, Vector3(0.024, 0.09, 0.006), f + Vector3(0.122, 0.02, 0.003), dk)
	Mk.box(n, Vector3(0.012, 0.06, 0.012), f + Vector3(0.122, 0.03, 0.011), chr)
	Mk.cyl(n, 0.005, 0.004, f + Vector3(0.122, -0.012, 0.007), chr, Vector3(90, 0, 0), -1.0, 12)
	for k in 5:
		Mk.box(n, Vector3(0.16, 0.005, 0.008), f + Vector3(0, -0.145 + k * 0.017, 0.003), dk, Vector3(-28, 0, 0))
	Loft.text(n, "관리  3층 상황실 · 내선 001", f + Vector3(0, -0.045, 0.001), 0.2, 0.02, Color("#3a3f45"), Mk.font_b)
	if meter:
		Mk.sph(n, 0.005, f + Vector3(-0.13, 0.178, 0.001), Mk.glow(Color("#3ddc84"), 2.4), Vector3(1, 1, 0.5), 10)
	# the sign: a white board in a blue frame held off the pole
	var g := Vector3(0, 2.7, 0.07)
	Mk.box(n, Vector3(0.06, 0.2, 0.02), g + Vector3(0, 0, -0.012), dk)
	Mk.box(n, Vector3(0.46, 0.3, 0.006), g, Mk.mat(Color("#1f4f8f"), 0.45))
	Mk.box(n, Vector3(0.444, 0.284, 0.002), g + Vector3(0, 0, 0.0035), Mk.mat(Color("#fbfaf6"), 0.5))
	Mk.box(n, Vector3(0.444, 0.088, 0.002), g + Vector3(0, 0.098, 0.0045), Mk.mat(Color("#1f4f8f"), 0.45))
	var p := g + Vector3(0, 0, 0.0062)
	# a little camera
	Mk.box(n, Vector3(0.052, 0.026, 0.0015), p + Vector3(-0.176, 0.102, 0), Mk.mat(Color.WHITE, 0.5), Vector3(0, 0, -12))
	Mk.box(n, Vector3(0.012, 0.018, 0.0015), p + Vector3(-0.146, 0.0955, 0), Mk.mat(Color.WHITE, 0.5), Vector3(0, 0, -12))
	Mk.box(n, Vector3(0.006, 0.03, 0.0015), p + Vector3(-0.19, 0.08, -0.0002), Mk.mat(Color.WHITE, 0.5))
	Loft.text(n, "CCTV 촬영 중", p + Vector3(0.032, 0.098, 0.0004), 0.31, 0.062, Color.WHITE, Mk.font_b)
	Loft.text(n, "24시간 녹화", p + Vector3(0, 0.018, 0), 0.34, 0.058, Color("#c8323d"), Mk.font_b)
	Loft.text(n, "사고 예방 · 시설 안전", p + Vector3(0, -0.044, 0), 0.34, 0.034, Color("#1d1f23"), Mk.font_b)
	Mk.box(n, Vector3(0.38, 0.0016, 0.001), p + Vector3(0, -0.072, 0), Mk.mat(Color("#c5ccd3"), 0.6))
	Loft.text(n, "관리  골목 뽑기방 3층 상황실 (내선 001)", p + Vector3(0, -0.102, 0), 0.38, 0.026, Color("#4a525b"), Mk.font_b)


## 노란 바탕에 검은 번개가 든 세모.
func _warn_tri(n: Node3D, at: Vector3, w: float) -> void:
	var h := w * 0.88
	var tri := func(k: float) -> PackedVector2Array: return PackedVector2Array([Vector2(-w / 2.0, -h * 0.34) * k, Vector2(w / 2.0, -h * 0.34) * k, Vector2(0, h * 0.66) * k])
	Mk.part(n, Goods.extrude(tri.call(1.0), 0.0006), at, Mk.mat(Color("#1d1f23"), 0.6))
	Mk.part(n, Goods.extrude(tri.call(0.8), 0.0006), at + Vector3(0, 0, 0.0004), Mk.mat(Color("#f2c230"), 0.6))
	for q in [[Vector3(0.0018, 0.0085, 0.0009), 24.0], [Vector3(-0.0018, -0.0025, 0.0009), 24.0]]:
		Mk.box(n, Vector3(0.0042, 0.013, 0.0006), at + (q[0] as Vector3) * (w / 0.05), Mk.mat(Color("#1d1f23"), 0.6), Vector3(0, 0, -float(q[1])))

