extends Node3D
## The arcade: intro, title, first-person walking, and standing at a claw machine.

const VERSION := "1.28.0"
const VERSION_URL := "https://eunyool10.github.io/GolmokClaw/version.json"
const PAGE_URL := "https://eunyool10.github.io/GolmokClaw/"
const EYE := 1.56
const Aud := preload("res://scripts/auditorium.gd")
## Eyes over the seat when sitting on a stool
const SIT_EYE := 0.74
const WALK_SPEED := 1.5
## 1.24: Shift를 누르고 걸으면 이만큼 빨리 달린다 (날 때는 Shift가 아래로)
const RUN_X := 2.2
const START_POS := Vector3(0.35, 0.0, 3.0)
const Lux := preload("res://scripts/lux.gd")
const SENS := [0.0013, 0.0021, 0.0032]
const TOUCH_SENS := [0.0035, 0.0055, 0.008]
## Camera spots relative to the machine in use (side comes from the machine's theme).
const MVIEWS := {
	"front": [Vector3(0.0, 1.66, 1.62), Vector3(0.0, 1.12, 0.06)],
	"top": [Vector3(0.0, 1.58, 0.40), Vector3(0.0, 0.98, -0.12)],
	"left": [Vector3(-0.66, 1.6, 1.28), Vector3(0.0, 1.1, 0.02)],
	"right": [Vector3(0.66, 1.6, 1.28), Vector3(0.0, 1.1, 0.02)],
	"prize": [Vector3(-0.28, 0.74, 1.12), Vector3(-0.32, 0.50, 0.44)],
}
## The views C (or [시점]) goes through while playing, in order, and what the toast calls them.
const PLAY_VIEWS := ["front", "side", "top", "left", "right"]
const VIEW_NAMES := {"front": "앞에서 보기", "side": "옆에서 보기", "top": "위에서 보기", "left": "왼쪽 대각선", "right": "오른쪽 대각선"}
const VIEWS := {
	"shelf": [Vector3(-2.74, 1.44, 0.76), Vector3(-4.43, 1.37, 0.74)],
	"poster": [Vector3(-0.95, 1.5, 3.2), Vector3(-0.95, 1.5, 4.4)],
	"eggbook": [Vector3(-3.05, 1.47, 2.17), Vector3(-4.53, 1.4, 2.17)],
	"board": [Vector3(0.55, 1.56, 3.15), Vector3(0.55, 1.58, 4.43)],
	"ltdboard": [Vector3(40.8, 1.6, -1.25), Vector3(40.8, 1.62, -2.4)],
	"ltdshelf": [Vector3(39.25, 1.25, 0.6), Vector3(37.4, 1.22, 0.6)],
	"keys": [Vector3(-3.72, 1.43, 3.38), Vector3(-4.53, 1.44, 3.38)],
	"room": [Vector3(1.5, 1.45, -1.5), Vector3(1.6, 0.85, -3.95)],
	"ac": [Vector3(1.27, 1.53, 4.1), Vector3(1.27, 1.53, 4.44)],
	"punch": [Vector3(40.25, 1.6, -3.45), Vector3(42.25, 1.6, -3.45)],
	"rhythm": [Vector3(41.1, 1.62, -4.85), Vector3(42.14, 1.52, -4.85)],
	"sofa": [Vector3(41.0, 1.1, -1.9), Vector3(39.4, 1.35, 2.45)],
	"badges": [Vector3(38.45, 1.45, -5.62), Vector3(37.43, 1.42, -5.62)],
	"figures": [Vector3(41.75, 1.25, -7.0), Vector3(41.75, 1.05, -8.17)],
	"ac2": [Vector3(42.25, 1.53, 1.05), Vector3(42.6, 1.53, 1.05)],
	"ac3": [Vector3(76.25, 1.53, 3.15), Vector3(76.25, 1.53, 3.5)],
	# 1.20.0: 골목 슈퍼, 골목 세탁소, 분식 포장마차
	"ac4": [Vector3(5.53, 1.5, 3.86), Vector3(5.18, 1.5, 3.86)],
	"ac5": [Vector3(-7.73, 1.5, 4.12), Vector3(-8.08, 1.5, 4.12)],
	"ac6": [Vector3(-0.8, 1.5, 9.11), Vector3(-0.8, 1.5, 9.46)],
	"cctv": [Vector3(85.95, 1.24, -1.13), Vector3(85.95, 1.16, -2.1)],
	# the other four desks in 상황실 (chair eye → their monitors)
	"seat_a": [Vector3(85.95, 1.24, 0.92), Vector3(85.95, 1.12, -0.05)],
	"seat_b": [Vector3(87.6, 1.24, 0.92), Vector3(87.6, 1.12, -0.05)],
	"seat_c": [Vector3(80.525, 1.24, 1.02), Vector3(80.491, 1.12, 0.05)],
	"bms": [Vector3(87.6, 1.28, -0.98), Vector3(87.6, 1.13, -2.1)],
	# EPS실 lighting and power panel, at its top row of breakers
	"eps_panel": [Vector3(-35.5, 1.62, 1.22), Vector3(-34.9, 1.62, 1.22)],
	# 1.22: 상황실 홀 큰 화면 밑 세로 화면 넷 (화장실 · 운영진 · 냉난방 · 전기), 앞줄 책상 뒤에서 본다
	"hall_s0": [Vector3(84.83, 1.62, -2.32), Vector3(84.83, 1.62, -3.47)],
	"hall_s1": [Vector3(85.89, 1.62, -2.32), Vector3(85.89, 1.62, -3.47)],
	"hall_s2": [Vector3(86.95, 1.62, -2.32), Vector3(86.95, 1.62, -3.47)],
	"hall_s3": [Vector3(88.01, 1.62, -2.32), Vector3(88.01, 1.62, -3.47)],
	"section": [Vector3(91.5, 3.7, -1.0), Vector3(92.99, 3.7, -1.0)],
}
## Field of view for the close looks that need more than the default 50°.
const VIEW_FOV := {"shelf": 74.0, "ltdshelf": 62.0, "room": 64.0, "ac": 32.0, "ac2": 32.0, "ac3": 32.0, "ac4": 32.0, "ac5": 32.0, "ac6": 32.0, "cctv": 30.0, "seat_a": 56.0, "seat_b": 56.0, "seat_c": 56.0, "eps_panel": 45.0, "bms": 64.0, "punch": 62.0, "rhythm": 44.0, "sofa": 64.0, "hall_s0": 62.0, "hall_s1": 62.0, "hall_s2": 62.0, "hall_s3": 62.0, "section": 58.0}
const MILE_MSG := "도감 %d종을 넘었어요! 선물로 코인 %d개를 드려요"
## Where each machine stands: position and turn (3번 기계 stands on the right wall, facing the room).
## 5번 is the limited machine upstairs (2층 is built at x = 40).
## Machines in a row share the back wall, so 3번 and 4번 look from their left side (where the gap is).
## 1.21.0: 1 · 2 · 3번은 뒷벽에 같은 간격으로, 4번은 오른쪽 벽에 (뒷벽 오른쪽 끝은 엘리베이터)
const MSIDE := {1: Vector3(-1.12, 1.62, 0.14), 2: Vector3(0.0, 2.12, 1.02), 3: Vector3(1.12, 1.62, 0.14), 4: Vector3(-1.12, 1.62, 0.14)}
const MPOS := {1: [Vector3(0, 0, -0.52), 0.0], 2: [Vector3(1.3, 0, -0.52), 0.0], 3: [Vector3(2.6, 0, -0.52), 0.0], 4: [Vector3(4.3, 0, 3.2), -90.0], 5: [Vector3(40.8, 0, 1.85), 180.0]}
const AC_IDS := ["ac", "ac2", "ac3", "ac4", "ac5", "ac6"]
const PROMPTS := {
	"machine": [["E"], "뽑기 하기"],
	"shelf": [["E"], "선반 가까이 보기"],
	"poster": [["E"], "게시판 보기"],
	"sw_ceil": [["E"], "천장 등 켜고 끄기"],
	"sw_spot": [["E"], "스포트 조명 켜고 끄기"],
	"sw_room": [["E"], "방 불 켜고 끄기"],
	"ac": [["E"], "에어컨 조작기"],
	"frame": [["E"], "액자 사진 바꾸기"],
	"eps": [["E"], "EPS실 문 열어 보기"],
	"sw_f2": [["E"], "2층 불 켜고 끄기"],
	"sw_play": [["E"], "놀이방 불 켜고 끄기"],
	"sw_dev": [["E"], "방 불 켜고 끄기"],
	"sw_f3": [["E"], "상황실 불 켜고 끄기"],
	"ac2": [["E"], "에어컨 조작기"],
	"ac3": [["E"], "에어컨 조작기"],
	"ac4": [["E"], "에어컨 조작기"],
	"ac5": [["E"], "에어컨 조작기"],
	"ac6": [["E"], "냉온풍기 조작기"],
	"sw_super": [["E"], "슈퍼 불 켜고 끄기"],
	"sw_laundry": [["E"], "세탁소 불 켜고 끄기"],
	"sw_cart": [["E"], "포장마차 불 켜고 끄기"],
	"cctv": [["E"], "관제 콘솔 앉기"],
	"f3_up": [["E"], "3층 상황실로 올라가기"],
	"f3_down": [["E"], "2층으로 내려가기"],
	"seat_a": [["E"], "의자에 앉기"],
	"seat_b": [["E"], "의자에 앉기"],
	"seat_c": [["E"], "의자에 앉기"],
	"enter": [["E"], "가게로 들어가기"],
	"eps_panel": [["E"], "분전반 차단기 보기"],
	"bms": [["E"], "방재 · 전기 원격 제어반 앉기"],
	"hall_s0": [["E"], "화장실 현황 화면 보기"],
	"hall_s1": [["E"], "운영진 화면 보기"],
	"hall_s2": [["E"], "냉난방 · 공기 화면 보기"],
	"hall_s3": [["E"], "전기 · 문 화면 보기"],
	"section": [["E"], "건물 한눈에 보기"],
	"shut": [["E"], "문 닫기"],
	"bdoor": [["E"], "문 열기"],
	"eps_alarm": [["E"], "발신기 누르기"],
	"eps_hydrant": [["E"], "소화전 문 열고 닫기"],
	"eps_valve": [["E"], "시험 밸브 열고 잠그기"],
	"fire_btn": [["E"], "발신기 누르기"],
	"fire_cab": [["E"], "소화전 문 열고 닫기"],
	"fuse": [["E"], "전기 분전함 열고 닫기"],
	"changer": [["E"], "동전 교환기 쓰기"],
	"exit": [["E"], "밖으로 나가기"],
	"eggbook": [["E"], "에그 도감 보기"],
	"board": [["E"], "오늘의 가게 보기"],
	"ltdboard": [["E"], "한정 기계 안내 보기"],
	"ltdshelf": [["E"], "한정 인형 보기"],
	"f2_down": [["E"], "1층으로 내려가기"],
	"b1_up": [["E"], "1층으로 올라가기"],
	"monitor": [["E"], "컴퓨터 보기"],
	"note": [["E"], "쪽지 읽기"],
	"capsule": [["E"], "캡슐 뽑기 · 코인 2개"],
	"keys": [["E"], "열쇠고리 걸이 보기"],
	"card": [["E"], "도장 카드 보기"],
	"room_door": [["E"], "내 방 문 열기"],
	"myroom": [["E"], "내 방 꾸미기"],
	"myroom_bed": [["E"], "내 방 꾸미기"],
	"booth": [["E"], "골목 네컷 · 코인 2개"],
	"prize": [["E"], "경품 교환소"],
	"punch": [["E"], "펀치 세기 · 코인 1개"],
	"rhythm": [["E"], "박자 맞추기 · 코인 1개"],
	"vend": [["E"], "간식 자판기"],
	"cart": [["E"], "포장마차에서 사 먹기"],
	"noodle": [["E"], "국수 시키기"],
	"svend": [["E"], "음료 사기"],
	"su_snack": [["E"], "과자 고르기"],
	"su_fridge": [["E"], "냉장고에서 고르기"],
	"su_case": [["E"], "삼각김밥 고르기"],
	"su_ramen": [["E"], "컵라면 먹기"],
	"su_ice": [["E"], "아이스크림 고르기"],
	"lw_wash": [["E"], "빨래 돌리기"],
	"todo": [["E"], "오늘의 할 일 보기"],
	"water": [["E"], "정수기 물 마시기"],
	"pa": [["E"], "비상 방송 하기"],
	"radio": [["E"], "무전기 들기"],
	"tel": [["E"], "내선 전화 쓰기"],
	"wxctl": [["E"], "날씨 제어기 쓰기"],
	"hvac": [["E"], "냉난방 · 환기 제어기 쓰기"],
	"ops": [["E"], "운영 컴퓨터 쓰기"],
	"sofa": [["E"], "소파에 앉아 쉬기"],
	"badges": [["E"], "배지 판 보기"],
	"figures": [["E"], "피규어 진열장 보기"],
	"locker_door": [["E"], "직원 사물함 문 열기"],
	"aud_in": [["E"], "골목 문화회관 들어가기"],
	"aud_out": [["E"], "골목으로 나가기"],
}
const LOCKED := {
	"staff": ["STAFF 문 열기", "STAFF 문 · 도감 %d종 필요"],
	"down": ["지하 창고로 내려가기", "지하 창고 · 도감 %d종 필요"],
	"up": ["2층으로 올라가기", "2층 문 · STAFF 상위 키 필요"],
	"dev": ["안쪽 문 열기", "잠긴 문 · 도감 %d종 필요"],
}
const LOCKED_MSG := {
	"staff": "STAFF 문이에요. 도감 %d종을 모으면 열려요 (지금 %d종)",
	"down": "지하 창고로 가는 계단이에요. 도감 %d종부터 내려갈 수 있어요 (지금 %d종)",
	"up": "STAFF 상위 키가 있어야 열려요. 도감 %d종을 모으면 받아요 (지금 %d종)",
	"dev": "문이 잠겨 있어요. 도감 %d종을 모으면 열려요 (지금 %d종)",
}
const GATE_MSG := {
	"staff": "도감 %d종을 모았어요! 이제 STAFF 문이 열려요",
	"down": "도감 %d종! 지하 창고로 내려갈 수 있어요",
	"up": "도감 %d종! STAFF 상위 키를 받았어요. 2층 문이 열려요",
	"dev": "도감 %d종! 지하 창고 안쪽 문이 열려요",
}
const AREA_NAME := {"shop": "", "corridor": "직원 통로", "f2": "2층", "b1": "지하 창고", "dev": "개발자 방", "f3": "3층 상황실", "street": "가게 앞 골목", "super": "골목 슈퍼", "laundry": "골목 세탁소", "aud": "골목 문화회관", "bakery": "새벽 빵집", "florist": "들꽃 화원", "noodle": "모퉁이 국수"}
## How loud the street is in each place (rain, wind, thunder)
const OUT_DB := {"shop": -9.0, "corridor": -17.0, "f2": -12.0, "f3": -14.0, "street": -2.0, "super": -12.0, "laundry": -12.0, "wc": -24.0, "aud": -30.0, "bakery": -12.0, "florist": -9.0, "noodle": -12.0}
const PHASE_NAME := {"night": "밤", "dawn": "새벽", "day": "낮", "dusk": "저녁"}
## Seoul's weather now (no key needed); only fixed coordinates are sent.
## The weather where the player is: a rough place from the network address (not stored), then its weather.
## Where the weather comes from: the device's own location when it has one (Windows location service,
## the phone's network location if allowed), otherwise a rough guess from the internet connection.
## Coordinates are rounded to about 1 km before they leave the device, and nothing is kept.
const GEO_IP := "https://api.bigdatacloud.net/data/reverse-geocode-client?localityLanguage=ko"
const GEO_AT := "https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=%.2f&longitude=%.2f&localityLanguage=ko"
const WEATHER_URL := "https://api.open-meteo.com/v1/forecast?latitude=%.2f&longitude=%.2f&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code,precipitation_probability,is_day&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=2&wind_speed_unit=ms&timezone=auto"
const LOC_PERM := "android.permission.ACCESS_COARSE_LOCATION"
var place := ""
var _loc_thread: Thread
## The shop's two light circuits on the switch by the door: [천장 등, 스포트 조명].
var lights := [true, true]
var ceil_glow: StandardMaterial3D
var ceil_omni: Array = []
var spot_omni: Array = []

var machines: Array = []
var together: Together
## 1.17.0: 상황실 운영진 두 명
var crew: Crew
var comms: Comms
var tel: Tel
## 1.15: the stool you sit on (Floors.SEATS), -1 when standing; _sit_free: the walking keys were let go since
var seat := -1
var _sit_free := false
var dex: Dex
var rec: Recorder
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
## The intro can't be skipped until it has been seen to the end once (again when INTRO_REV goes up).
const INTRO_REV := 3
## Where the camera goes in the intro and behind the name of the game: [place, what it looks at, angle]
const INTRO_ALLEY := [[Vector3(-8.1, 4.3, 7.0), Vector3(3.4, 1.5, 6.4), 50.0], [Vector3(-6.2, 2.9, 7.0), Vector3(2.8, 1.7, 5.9), 48.0], [Vector3(-4.1, 1.85, 6.8), Vector3(1.3, 2.1, 5.0), 46.0]]
const INTRO_SIGN := [[Vector3(2.35, 1.45, 8.4), Vector3(1.3, 2.0, 4.6), 50.0], [Vector3(2.15, 1.45, 7.0), Vector3(1.55, 1.85, 4.5), 48.0], [Vector3(1.9, 1.48, 5.5), Vector3(1.9, 1.42, 3.0), 50.0]]
const INTRO_SHOP := [[Vector3(1.95, 1.5, 4.0), Vector3(1.2, 1.35, 0.0), 58.0], [Vector3(1.5, 1.42, 3.0), Vector3(1.0, 1.3, -0.4), 54.0]]
const INTRO_PLUSH := [[Vector3(3.1, 1.18, 0.82), Vector3(2.3, 1.08, -0.6), 44.0], [Vector3(1.3, 1.2, 0.86), Vector3(0.9, 1.08, -0.6), 44.0], [Vector3(0.25, 1.24, 0.95), Vector3(0.0, 1.12, -0.5), 44.0]]
## Behind the title: one place after another
const TITLE_SHOTS := [
	[[Vector3(-7.2, 1.7, 7.3), Vector3(2.0, 1.9, 5.6), 48.0], [Vector3(-5.6, 1.6, 7.2), Vector3(2.0, 1.9, 5.4), 48.0]],
	[[Vector3(3.4, 1.35, 2.7), Vector3(0.9, 1.2, -0.5), 50.0], [Vector3(2.2, 1.3, 2.5), Vector3(0.4, 1.2, -0.5), 50.0]],
	[[Vector3(1.4, 1.6, 6.6), Vector3(1.7, 1.45, 10.6), 56.0], [Vector3(0.5, 1.5, 6.5), Vector3(1.3, 1.4, 10.6), 56.0]],
	[[Vector3(-5.2, 1.7, 7.5), Vector3(-15.0, 1.9, 9.5), 52.0], [Vector3(-7.0, 1.65, 7.4), Vector3(-16.5, 1.9, 9.0), 52.0]],
]
const TITLE_DUR := 11.0
var intro_lock := false
var _lock_said := false
var intro_done := false
var intro_tweens: Array = []
var intro_coin: Node3D
var title_i := 0
var title_t := 0.0
var testing := false
var test_args: Dictionary = {}
var changer_lcd: Label3D
var update_page := PAGE_URL
var updater: Updater
## Tests: a version.json on a local server, and a file the restarted game writes.
var update_test := ""
var update_marker := ""
var floors: Floors
var arcade: Arcade
var area := "shop"
var today_day := 0
var today_idx := 0
var cursor := 0
var cursor_mark: Label3D
var _detail_list: Array = []
var _detail_i := 0
var _moving := false
var _held: MeshInstance3D
var _welcomed := false
var _time := 0.0
# 운영자 비행 (1.14.4)
var flying := false
var fly_test := false  # 자동 시험에서만 켠다
var _space_at := -9.0
var _fly_v := 0.0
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
	updater = Updater.new()
	updater.current = VERSION
	add_child(updater)
	var ut := str(test_args.get("update-test", ""))
	if ut.begins_with("http://127.0.0.1:") or ut.begins_with("http://10.0.2.2:"):
		update_test = ut
		updater.test_base = ut.substr(0, ut.find("/", 7) + 1)
		update_marker = str(test_args.get("update-marker", OS.get_user_data_dir().path_join("update_test.txt")))
	if test_args.has("update-test-done"):
		_update_done_check(str(test_args["update-test-done"]))
		return
	# 1.24.1: 그래픽 보통 · 낮음이면 둥근 모양을 덜 잘게 (휴대폰 기본은 보통). 시험할 때는 --q=0..2
	if testing and test_args.has("q"):
		Save.data.quality = clampi(int(test_args.q), 0, 2)
	Mk.lod = [0.55, 0.7, 1.0][clampi(int(Save.data.quality), 0, 2)]
	touch_mode = Save.mobile()
	if touch_mode:
		Engine.physics_ticks_per_second = 60
		Engine.max_physics_steps_per_frame = 6
	_build_room()
	today_day = Save.today()
	today_idx = posmod(today_day, 4)
	floors = Floors.new()
	add_child(floors)
	if testing:
		floors.force_weather = str(test_args.get("weather", ""))
		floors.force_dawn = test_args.has("dawn")
	floors.build(today_day, int(Time.get_time_dict_from_system().hour))
	if not testing and str(Save.data.get("wx_pick", "")) != "":
		floors.pick_weather(str(Save.data.wx_pick))
	var lset: String = str(test_args.get("ltd", floors.limited[0])) if testing else str(floors.limited[0])
	var ltd: Dictionary = Machine.theme_for(lset)
	for th in [Machine.THEME_MAIN, Machine.THEME_EGG, Machine.THEME_EGGS, Machine.THEME_SEA, ltd]:
		var m := Machine.new()
		m.name = "Machine%d" % int(th.no)
		m.position = MPOS[int(th.no)][0]
		m.rotation_degrees.y = MPOS[int(th.no)][1]
		add_child(m)
		var mt: Dictionary = th
		if MSIDE.has(int(th.no)):
			mt = th.duplicate()
			mt.side = MSIDE[int(th.no)]
		m.setup(mt, false, int(th.no) == 1)
		m.won.connect(_on_won.bind(m))
		m.landed.connect(_on_landed)
		m.play_done.connect(_on_done.bind(m))
		m.set_lamps(Save.miss(m.pset()))
		m.today = machines.size() == today_idx
		m.practice = bool(Save.data.practice)
		machines.append(m)
	machine = machines[0]
	shelf = Shelf.new()
	shelf.position = Vector3(-4.52, 0, 0.72)
	shelf.rotation_degrees.y = 90.0
	add_child(shelf)
	shelf.build()
	shelf.refresh()
	eggbook = EggBook.new()
	eggbook.position = Vector3(-4.52, 0.08, 2.17)
	eggbook.rotation_degrees.y = 90.0
	add_child(eggbook)
	eggbook.build()
	eggbook.refresh()
	floors.ac_note.connect(func(m: String) -> void: hud.toast_msg(m, 3.5))
	floors.ctrl.note.connect(func(m: String) -> void: hud.toast_msg(m, 2.5))
	floors.eps.note.connect(func(m: String) -> void: hud.toast_msg(m, 2.5))
	floors.eps.power.connect(func(k: int, _on: bool) -> void: _apply_light(k - 1))
	floors.eps.pulled.connect(_on_pulled)
	floors.wc.said_bell.connect(func(ring: bool, where: String, stall: int) -> void: hud.alert.show_bell(ring, where, stall))
	_frame_load()
	_build_player()
	_build_blockers()
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.03
	cam.far = 120.0
	cam.cull_mask = 0xFFFFF & ~(Mirror.LAYER_SELF | Mirror.LAYER_SELF_TAG | Mirror.LAYER_REC | ControlRoom.LAYER_STILL)  # 내 캐릭터와 이름표는 거울에만, 녹화 속 사람은 상황실 화면에만 보인다
	add_child(cam)
	cam.current = true
	hud = Hud.new()
	add_child(hud)
	arcade = Arcade.new()
	arcade.main = self
	arcade.up = floors.up
	add_child(arcade)
	hud.act.connect(_on_act)
	together = Together.new()
	together.main = self
	add_child(together)
	comms = Comms.new()
	comms.main = self
	add_child(comms)
	tel = Tel.new()
	tel.main = self
	tel.fl = floors
	add_child(tel)
	tel.build()
	crew = Crew.new()
	crew.main = self
	add_child(crew)
	crew.build()
	Save.rainbow_once()
	dex = Dex.new()
	dex.main = self
	hud.add_child(dex)
	rec = Recorder.new()
	rec.main = self
	add_child(rec)
	if hud.touch != null:
		hud.touch.pressed.connect(_touch_btn)
		hud.touch.look.connect(_touch_look)
		hud.touch.tap.connect(_touch_tap)
	Save.changed.connect(shelf.refresh)
	Save.changed.connect(eggbook.refresh)
	Save.changed.connect(floors.refresh)
	hud.viewer.step.connect(_detail_step)
	hud.viewer.step_set.connect(_pick_set_step)
	hud.viewer.action.connect(_pick_action)
	hud.viewer.closed.connect(_viewer_closed)
	hud.paper.closed.connect(_unpause)
	hud.ending_closed.connect(_unpause)
	Save.changed.connect(_apply_style)
	_apply_style()
	cursor_mark = Mk.label(self, "▼", Vector3.ZERO, 64, Color("#ffb54a"), Mk.dot_b, 0.0006)
	cursor_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cursor_mark.no_depth_test = true
	cursor_mark.outline_size = 8
	cursor_mark.outline_modulate = Color(0.1, 0.08, 0.05, 0.9)
	cursor_mark.visible = false
	_set_board()
	_zone_layers(floors)
	for m in machines:
		_zone_layers(m, true)
	RenderingServer.frame_pre_draw.connect(_zone_mask)
	_apply_settings()
	_apply_window()
	updater.changed.connect(_update_changed)
	_after_update()
	floors.outside_changed.connect(_outside_changed)
	hud.login_choice.connect(_login_choice)
	google = GoogleLogin.new()
	add_child(google)
	google.finished.connect(_google_done)
	cloud = Cloud.new()
	cloud.version = VERSION
	add_child(cloud)
	cloud.pulled.connect(_cloud_pulled)
	if not testing:
		cloud.pull()
	get_tree().set_auto_accept_quit(false)
	_fetch_weather()
	var wt := Timer.new()
	wt.wait_time = 600.0
	wt.autostart = true
	wt.timeout.connect(_fetch_weather)
	add_child(wt)
	floors._lights_skip_super(self)
	Mk.drop_arrays()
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
		"page_prev": [KEY_PAGEUP], "page_next": [KEY_PAGEDOWN],
		"look_left": [], "look_right": [], "look_up": [], "look_down": [],
	}
	var pads := {
		"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "fwd": JOY_BUTTON_DPAD_UP, "back": JOY_BUTTON_DPAD_DOWN,
		"m_left": JOY_BUTTON_DPAD_LEFT, "m_right": JOY_BUTTON_DPAD_RIGHT, "m_fwd": JOY_BUTTON_DPAD_UP, "m_back": JOY_BUTTON_DPAD_DOWN,
		"drop": JOY_BUTTON_A, "coin": JOY_BUTTON_X, "use": JOY_BUTTON_A, "view": JOY_BUTTON_Y,
		"take": JOY_BUTTON_A, "leave": JOY_BUTTON_B, "menu": JOY_BUTTON_START, "photo": JOY_BUTTON_BACK,
		"page_prev": JOY_BUTTON_LEFT_SHOULDER, "page_next": JOY_BUTTON_RIGHT_SHOULDER,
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
	env.ssil_radius = 2.5
	env.ssil_intensity = 0.75
	we.environment = env
	add_child(we)

	# the shop floor only (the staff corridor behind the back wall has its own, with a stairwell)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	# (1.23: 왼쪽 끝은 화장실 문턱 밑에서 멈춘다. 5 cm 더 나가서 화장실 바닥과 한 면으로 겹쳤다)
	pm.size = Vector2(9.6, 5.7)
	floor_mi.mesh = pm
	floor_mi.position = Vector3(0.2, 0, 1.69)
	# 1.25.0: 윤이 나는 테라조, 1.2 m 판마다 황동 줄눈 (assets/tex/floor_terrazzo*, tools/make_textures.gd --terrazzo)
	floor_mi.material_override = Floors._surf("floor_terrazzo", 1.0 / 1.2, 0.3, "floor_terrazzo_n", 0.3, "floor_terrazzo_r", Color.WHITE, 0.45)
	add_child(floor_mi)
	Mk.probe(self, Vector3(0.15, 1.55, 1.69), Vector3(9.5, 3.1, 5.62))

	# 1.25.0: 따뜻한 회벽. 아래쪽은 호두나무 판벽 (_shop_lux)
	var wall := Lux.plaster(Color("#d3c8b6"))
	# back wall, with the STAFF door's opening at x -2.55 … -1.85
	# (the wall's ends stop inside the steel frame, so their faces never meet the frame's inner faces)
	Mk.box(self, Vector3(2.43, 3.2, 0.1), Vector3(-3.785, 1.6, -1.12), wall)
	# 1.21.0: the elevator's doorway (x 3.77..4.63, 2.08 high) near the right end
	Mk.box(self, Vector3(5.6, 3.2, 0.1), Vector3(0.97, 1.6, -1.12), wall)
	Mk.box(self, Vector3(0.37, 3.2, 0.1), Vector3(4.815, 1.6, -1.12), wall)
	Mk.box(self, Vector3(0.86, 1.12, 0.1), Vector3(4.2, 2.64, -1.12), wall)
	Mk.box(self, Vector3(0.74, 1.13, 0.1), Vector3(-2.2, 2.635, -1.12), wall)
	# 1.17.0: the way to the 화장실 (z -1.03..-0.17)
	Mk.box(self, Vector3(0.1, 3.2, 0.09), Vector3(-4.6, 1.6, -1.075), wall)
	Mk.box(self, Vector3(0.1, 3.2, 4.72), Vector3(-4.6, 1.6, 2.19), wall)
	Mk.box(self, Vector3(0.1, 1.07, 0.86), Vector3(-4.6, 2.665, -0.6), wall)
	Mk.box(self, Vector3(0.1, 3.2, 5.67), Vector3(4.9, 1.6, 1.715), wall)
	Mk.box(self, Vector3(6.4, 3.2, 0.1), Vector3(-1.8, 1.6, 4.5), wall)
	Mk.box(self, Vector3(2.6, 3.2, 0.1), Vector3(3.7, 1.6, 4.5), wall)
	Mk.box(self, Vector3(1.0, 1.0, 0.1), Vector3(1.9, 2.7, 4.5), wall)
	# 1.25.0: 배관이 드러난 검은 천장 대신 흰 회벽 천장 (아래면 2.95). 보 · 조명 · 몰딩은 _shop_lux
	Mk.box(self, Vector3(9.5, 0.1, 5.67), Vector3(0.15, 3.0, 1.715), Lux.plaster(Color("#efebe3")))
	ceil_glow = Mk.glow(Color("#fff6ea"), 2.4).duplicate() as StandardMaterial3D
	# 1.21.0: 두 줄로 반듯하게, 같은 간격으로
	for p in [Vector3(-3.45, 2.98, 0.18), Vector3(-1.65, 2.98, 0.18), Vector3(0.15, 2.98, 0.18), Vector3(1.95, 2.98, 0.18), Vector3(3.75, 2.98, 0.18),
			Vector3(-3.45, 2.98, 3.2), Vector3(-1.65, 2.98, 3.2), Vector3(0.15, 2.98, 3.2), Vector3(1.95, 2.98, 3.2), Vector3(3.75, 2.98, 3.2)]:
		# 1.25.0: 천장에 묻힌 줄 조명 (전에는 두 줄에 매단 LED 등)
		Lux.slot_light(self, Vector3(p.x, 2.95, p.z), 1.16, ceil_glow, 0.06)
	for l in [[Vector3(0, 2.6, 1.1), 6.0, 0.8, Color(1.0, 0.97, 0.92)], [Vector3(1.3, 2.45, 0.1), 3.2, 0.75, Color.WHITE],
			[Vector3(-2.0, 2.0, 1.6), 4.0, 0.3, Color("#86a7ff")], [Vector3(0.4, 2.6, 2.9), 5.0, 0.55, Color(1.0, 0.97, 0.92)], [Vector3(-1.5, 2.6, 2.8), 3.5, 0.5, Color(1.0, 0.97, 0.92)]]:
		var om := OmniLight3D.new()
		om.position = l[0]
		if (l[0] as Vector3).is_equal_approx(Vector3(1.3, 2.45, 0.1)):
			spot_omni.append(om)
		elif (l[3] as Color) != Color("#86a7ff"):
			ceil_omni.append(om)
		om.omni_range = l[1]
		om.light_energy = l[2]
		om.light_color = l[3]
		add_child(om)
		if shop_light == null:
			shop_light = om
	# the wider side bays and the elevator door: a downlight each (spot lights, so phones keep their 8 omni lights per mesh)
	for dl: Vector2 in [Vector2(-3.3, 2.0), Vector2(3.6, 2.0), Vector2(4.2, -0.4)]:
		Lux.downlight(self, Vector3(dl.x, 2.95, dl.y), Mk.glow(Color("#fff4e2"), 2.2), 0.065)
		var sp := SpotLight3D.new()
		sp.position = Vector3(dl.x, 2.92, dl.y)
		sp.rotation_degrees = Vector3(-90, 0, 0)
		sp.spot_range = 4.4
		sp.spot_angle = 64.0
		sp.spot_attenuation = 0.8
		sp.light_energy = 1.1
		sp.light_color = Color(1.0, 0.97, 0.92)
		add_child(sp)

	# painted sign above the machines, rules poster
	# 1.25.0: 기계 뒤 짙은 녹색 홈 판 위의 황동 글자, 뒤로 은은한 빛
	var halo := Mk.label(self, "골목 뽑기방", Vector3(1.3, 2.52, -1.041), 190, Color(1.0, 0.86, 0.6, 0.22), Mk.font_b, 0.0011)
	halo.outline_size = 40
	halo.outline_modulate = Color(1.0, 0.8, 0.5, 0.12)
	var sg := Mk.label(self, "골목 뽑기방", Vector3(1.3, 2.52, -1.036), 190, Color("#d2ad62"), Mk.font_b, 0.0011)
	sg.shaded = true
	sg.outline_size = 6
	sg.outline_modulate = Color("#6b5228")

	# front door (night outside)
	var frame := Mk.mat(Color("#5a4632"), 0.32, 0.7)
	# the door's frame is a ring, so the street outside shows through its glass
	Mk.box(self, Vector3(0.06, 2.2, 0.12), Vector3(1.43, 1.1, 4.45), frame)
	Mk.box(self, Vector3(0.06, 2.2, 0.12), Vector3(2.37, 1.1, 4.45), frame)
	Mk.box(self, Vector3(1.0, 0.08, 0.12), Vector3(1.9, 2.16, 4.45), frame)
	Mk.box(self, Vector3(1.0, 0.06, 0.12), Vector3(1.9, 0.03, 4.45), frame)
	Mk.box(self, Vector3(0.88, 0.04, 0.05), Vector3(1.9, 1.02, 4.42), frame)
	Mk.box(self, Vector3(0.88, 2.08, 0.01), Vector3(1.9, 1.08, 4.42), Mk.glass(Color(0.62, 0.72, 0.85, 0.16)))
	Mk.box(self, Vector3(0.03, 0.4, 0.05), Vector3(1.55, 1.05, 4.37), Mk.chrome())
	var open := Mk.box(self, Vector3(0.36, 0.13, 0.01), Vector3(1.9, 1.55, 4.385), Mk.mat(Color("#fbfaf6"), 0.9))
	open.rotation_degrees = Vector3(0, 0, 2)
	var ol := Mk.label(self, "영업 중", Vector3(1.9, 1.553, 4.379), 120, Color("#c8323d"), Mk.font_pen, 0.0007)
	ol.rotation_degrees = Vector3(0, 180, -2)
	ol.shaded = true
	# the same words on the street side
	var ol2 := Mk.label(self, "영업 중", Vector3(1.9, 1.553, 4.391), 120, Color("#c8323d"), Mk.font_pen, 0.0007)
	ol2.rotation_degrees = Vector3(0, 0, 2)
	ol2.shaded = true

	# coin changer on the right wall: a steel cabinet on a plinth, lit header, screen, bill acceptor, coin cup
	var ch := Node3D.new()
	ch.position = Vector3(4.6, 0, 1.6)
	ch.rotation_degrees = Vector3(0, -90, 0)
	add_child(ch)
	var csteel := Mk.mat(Color("#cfd2d5"), 0.3, 0.5)
	var ctrim := Mk.mat(Color("#2a2c31"), 0.5, 0.3)
	var cblack := Mk.mat(Color("#0d0e10"), 0.35)
	Mk.box(ch, Vector3(0.5, 0.07, 0.34), Vector3(0, 0.035, 0), ctrim)
	Mk.box(ch, Vector3(0.52, 1.2, 0.36), Vector3(0, 0.67, 0), csteel)
	# the front door: a lighter panel with a seam round it, a key lock, side vents
	Mk.box(ch, Vector3(0.47, 0.98, 0.012), Vector3(0, 0.66, 0.184), Mk.mat(Color("#e6e7e5"), 0.38, 0.25))
	Mk.cyl(ch, 0.014, 0.012, Vector3(0.19, 0.78, 0.192), Mk.chrome(), Vector3(90, 0, 0), -1.0, 14)
	Mk.box(ch, Vector3(0.003, 0.014, 0.004), Vector3(0.19, 0.78, 0.199), ctrim)
	for i in 6:
		Mk.box(ch, Vector3(0.004, 0.008, 0.18), Vector3(0.261, 0.22 + i * 0.03, 0), cblack)
	# lit header
	Mk.box(ch, Vector3(0.53, 0.2, 0.37), Vector3(0, 1.37, 0), Mk.mat(Color("#2f5d50"), 0.5))
	Mk.box(ch, Vector3(0.47, 0.15, 0.006), Vector3(0, 1.37, 0.185), Mk.glow(Color("#eef5ea"), 0.8))
	var cl := Mk.label(ch, "동전 교환기", Vector3(0, 1.39, 0.1895), 60, Color("#1f4d40"), Mk.dot_b, 0.0006)
	cl.shaded = true
	var cl2 := Mk.label(ch, "지폐 → 500원 동전", Vector3(0, 1.335, 0.1895), 30, Color("#3d6b5d"), Mk.dot, 0.0006)
	cl2.shaded = true
	# screen in a bezel
	Mk.box(ch, Vector3(0.37, 0.19, 0.012), Vector3(0, 1.1, 0.192), ctrim)
	Mk.box(ch, Vector3(0.33, 0.15, 0.004), Vector3(0, 1.1, 0.199), Mk.mat(Color("#07080a"), 0.08))
	changer_lcd = Mk.label(ch, "", Vector3(0, 1.1, 0.2015), 40, Color("#9fe07c"), Mk.dot, 0.00045)
	# bill acceptor: black bezel, slot with a green light, what it takes
	Mk.box(ch, Vector3(0.2, 0.12, 0.05), Vector3(0, 0.88, 0.21), cblack)
	Mk.box(ch, Vector3(0.15, 0.01, 0.006), Vector3(0, 0.885, 0.236), Mk.mat(Color("#020203"), 0.9))
	Mk.box(ch, Vector3(0.15, 0.004, 0.004), Vector3(0, 0.898, 0.236), Mk.glow(Color("#4be07c"), 2.0))
	var bl := Mk.label(ch, "지폐 넣는 곳", Vector3(0, 0.8, 0.197), 32, Color("#3a3833"), Mk.dot_b, 0.0005)
	bl.shaded = true
	var bl2 := Mk.label(ch, "1,000 · 5,000 · 10,000원", Vector3(0, 0.775, 0.197), 26, Color("#5a5750"), Mk.dot, 0.0005)
	bl2.shaded = true
	# return button
	Mk.cyl(ch, 0.022, 0.012, Vector3(0.16, 0.88, 0.196), Mk.chrome(), Vector3(90, 0, 0), -1.0, 16)
	Mk.cyl(ch, 0.017, 0.012, Vector3(0.16, 0.88, 0.203), Mk.mat(Color("#c8323d"), 0.35), Vector3(90, 0, 0), -1.0, 16)
	var rl := Mk.label(ch, "반환", Vector3(0.16, 0.84, 0.197), 26, Color("#3a3833"), Mk.dot_b, 0.0005)
	rl.shaded = true
	# coin cup: chrome surround, dark hollow, a lip to catch the coins
	Mk.box(ch, Vector3(0.22, 0.15, 0.03), Vector3(0, 0.36, 0.198), Mk.chrome())
	Mk.box(ch, Vector3(0.18, 0.11, 0.02), Vector3(0, 0.365, 0.207), Mk.mat(Color("#141518"), 0.8))
	Mk.box(ch, Vector3(0.19, 0.014, 0.06), Vector3(0, 0.29, 0.225), Mk.chrome())
	Mk.box(ch, Vector3(0.19, 0.03, 0.006), Vector3(0, 0.302, 0.253), Mk.chrome())
	var cu := Mk.label(ch, "동전 나오는 곳", Vector3(0, 0.455, 0.197), 28, Color("#3a3833"), Mk.dot_b, 0.0005)
	cu.shaded = true
	# 1.25.0: 교환기를 감싸는 호두나무 틀 (옆판 둘과 머리판, 머리판 아래 숨은 빛)
	var nw := Lux.walnut_dark()
	for sz in [-0.335, 0.335]:
		Mk.box(self, Vector3(0.4, 1.86, 0.05), Vector3(4.65, 0.93, 1.6 + sz), nw)
		Mk.box(self, Vector3(0.012, 1.86, 0.054), Vector3(4.444, 0.93, 1.6 + sz), Lux.brass())
	Mk.box(self, Vector3(0.4, 0.1, 0.72), Vector3(4.65, 1.81, 1.6), nw)
	Mk.box(self, Vector3(0.012, 0.1, 0.724), Vector3(4.444, 1.81, 1.6), Lux.brass())
	Mk.box(self, Vector3(0.3, 0.004, 0.6), Vector3(4.66, 1.758, 1.6), Mk.glow(Color("#ffe2b0"), 1.2))

	# 1.25.0: 가죽 벤치 둘 (앞벽에 등을 댄다)
	for cx in [-0.9, 3.85]:
		Lux.bench(self, Vector3(cx, 0, 4.2), 1.3)


func _block(size: Vector3, pos: Vector3, rot := 0.0) -> void:
	var sb := Mk.solid(self, size, pos, Vector3(0, rot, 0))
	sb.collision_layer = 8


func _usable(id: String, size: Vector3, pos: Vector3, rot := 0.0) -> void:
	var sb := Mk.solid(self, size, pos, Vector3(0, rot, 0))
	sb.collision_layer = 16
	sb.set_meta("use", id)


func _build_blockers() -> void:
	_block(Vector3(2.45, 3, 0.2), Vector3(-3.775, 1.5, -1.16))
	_block(Vector3(5.62, 3, 0.2), Vector3(0.96, 1.5, -1.16))
	_block(Vector3(0.38, 3, 0.2), Vector3(4.81, 1.5, -1.16))
	_block(Vector3(0.84, 0.9, 0.2), Vector3(4.2, 2.55, -1.16))
	# 1.14.4: they stop at the shop front; they used to run 1.3 m on into the alley as walls nobody could see
	_block(Vector3(0.2, 3, 0.97), Vector3(-4.65, 1.5, -1.515))
	_block(Vector3(0.2, 3, 4.82), Vector3(-4.65, 1.5, 2.24))
	_block(Vector3(0.2, 3, 6.65), Vector3(4.95, 1.5, 1.325))
	_block(Vector3(10, 3, 0.2), Vector3(0, 1.5, 4.5))
	for i in machines.size():
		var mx: Transform3D = (machines[i] as Node3D).transform
		var ry: float = (machines[i] as Node3D).rotation_degrees.y
		_block(Vector3(0.98, 2.1, 1.18), mx * Vector3(0, 1.05, 0.09), ry)
		_usable("machine:%d" % i, Vector3(0.94, 1.15, 0.2), mx * Vector3(0, 1.35, 0.62), ry)
		_usable("door:%d" % i, Vector3(0.26, 0.26, 0.12), mx * Vector3(-0.31, 0.51, 0.5), ry)
	_block(Vector3(0.34, 2.4, 1.62), Vector3(-4.35, 1.2, 0.72))
	_block(Vector3(0.38, 1.4, 0.54), Vector3(4.6, 0.7, 1.6))
	for sz in [-0.335, 0.335]:
		_block(Vector3(0.4, 1.86, 0.06), Vector3(4.65, 0.93, 1.6 + sz))
	_block(Vector3(1.32, 0.5, 0.42), Vector3(-0.9, 0.25, 4.18))
	_block(Vector3(1.32, 0.5, 0.42), Vector3(3.85, 0.25, 4.18))
	_usable("eggbook", Vector3(0.1, 1.0, 1.1), Vector3(-4.47, 1.45, 2.17))
	_usable("shelf", Vector3(0.3, 1.9, 1.55), Vector3(-4.34, 1.4, 0.72))
	_usable("poster", Vector3(1.25, 0.82, 0.1), Vector3(-0.95, 1.5, 4.34))
	_usable("changer", Vector3(0.1, 0.8, 0.5), Vector3(4.39, 0.95, 1.6))
	_usable("exit", Vector3(0.9, 2.0, 0.1), Vector3(1.9, 1.05, 4.36))


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	# 1.14.4: always slide along what you walk into, even nearly head-on
	player.wall_min_slide_angle = 0.0
	player.collision_layer = 0
	# 1.18: 운영진 · 손님의 몸(64)도 지나갈 수 없다
	player.collision_mask = 8 | 64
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

# --- 따로 지어진 층은 그 층에서만 그린다 (1.24.1) ----------------------------------------
# 지하·2층·3층·문화회관은 골목에서 멀리 떨어진 곳에 따로 지어져 있다. 벽 너머라 안 보이는데도 화면은 다 그렸다.
# 움직이지 않는 물건마다 자기 층 레이어를 주고, 지금 화면을 찍는 카메라가 있는 층만 켠다.
# 거울·상황실 화면·태블릿 지도 카메라는 레이어를 다 보니 그대로다.
const ZONE_BITS := [1 << 3, 1 << 4, 1 << 5, 1 << 6, 1 << 7]  # 골목·1층, 지하, 2층, 3층, 문화회관
const ZONE_ALL := (1 << 3) | (1 << 4) | (1 << 5) | (1 << 6) | (1 << 7)
const ZONE_X := [-29.5, 20.0, 60.0, 140.0]  # 1.26.1: 넓힌 EPS실이 x -30.35까지라 지하 경계를 -29.5로


static func zone_of(x: float) -> int:
	if x > ZONE_X[3]:
		return 4
	if x > ZONE_X[2]:
		return 3
	if x > ZONE_X[1]:
		return 2
	if x < ZONE_X[0]:
		return 1
	return 0


## 상자가 한 층 안에 다 들어가면 그 층, 걸치면 -1
static func zone_box(b: AABB) -> int:
	var z := zone_of(b.position.x)
	return z if zone_of(b.end.x) == z else -1


## 레이어를 바꾼 수를 돌려준다. 움직여서 층을 옮겨 다니는 것(사람·차·경품)은 건드리지 않는다
func _zone_layers(root: Node, bodies := false) -> int:
	var n := 0
	var st: Array[Node] = [root]
	while not st.is_empty():
		var nd: Node = st.pop_back()
		if nd is SubViewport or nd is CanvasItem or nd is CanvasLayer or (not bodies and nd is PhysicsBody3D and not (nd is StaticBody3D)):
			continue
		st.append_array(nd.get_children())
		if not (nd is VisualInstance3D) or nd is GPUParticles3D or nd is CPUParticles3D:
			continue
		var vi := nd as VisualInstance3D
		if vi.layers != 1:
			continue
		var z := zone_box(vi.global_transform * vi.get_aabb())
		if z < 0:
			continue
		preload("res://scripts/render_layers.gd").set_mask(vi, ZONE_BITS[z])
		n += 1
	return n


func _zone_mask() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var want: int = (c.cull_mask & ~ZONE_ALL) | int(ZONE_BITS[zone_of(c.global_position.x)])
	if c.cull_mask != want:
		c.cull_mask = want


func _apply_settings() -> void:
	Sfx.apply_sound()
	var q := int(Save.data.quality)
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if q >= 1 else Viewport.MSAA_DISABLED
	vp.scaling_3d_scale = 1.0 if q >= 1 else 0.75
	env.ssao_enabled = q >= 2
	# bounced light between nearby surfaces (desktop renderer only; phones skip it)
	env.ssil_enabled = q >= 2
	env.glow_enabled = q >= 1
	if shop_light != null:
		shop_light.shadow_enabled = q >= 2
	for m in machines:
		(m as Machine).set_quality(q)
	floors.set_quality(q)
	Mk.far_cull(self, q)
	if hud != null:
		hud.viewer.sv.msaa_3d = Viewport.MSAA_4X if q >= 2 else Viewport.MSAA_2X


## Look speed for mouse or touch, from the 1–10 setting.
func _sens(touch: bool) -> float:
	var k := (int(Save.data.sens10) - 1) / 9.0
	return lerpf(0.0025, 0.011, k) if touch else lerpf(0.0008, 0.0042, k)


## Claw colour from the 꾸미기 가게 (the room's own colours are applied by Floors).
func _apply_style() -> void:
	var c := Save.style_color("claw")
	for m in machines:
		(m as Machine).set_claw_color(c)


# --- 그래픽 자동 맞춤: if walking around is slow, lower the graphics a step (twice at most) ----

var _fps_t := 0.0
var _fps_n := 0
var _fps_steps := 0


func _watch_fps(dt: float) -> void:
	if testing or bool(Save.data.q_user) or _fps_steps >= 2 or int(Save.data.quality) <= 0 or mode != "walk" or hud.menu_open():
		_fps_t = 0.0
		_fps_n = 0
		return
	_fps_t += dt
	_fps_n += 1
	if _fps_t < 8.0:
		return
	var fps := _fps_n / _fps_t
	_fps_t = 0.0
	_fps_n = 0
	if fps >= 38.0:
		_fps_steps = 2
		return
	_fps_steps += 1
	Save.data.quality = int(Save.data.quality) - 1
	Save.data.q_auto = true
	Save.save()
	_apply_settings()
	hud.toast_msg("화면이 조금 느려서 그래픽을 '%s'(으)로 낮췄어요. 설정에서 바꿀 수 있어요" % ["낮음", "보통", "높음"][int(Save.data.quality)], 5.0)


func _apply_window() -> void:
	if touch_mode or testing:
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(Save.data.full) else DisplayServer.WINDOW_MODE_MAXIMIZED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


## 1.23.0: 소리 크기 0–100 (설정의 미끄럼 막대). key: bgm, sfx, env, voice_vol, mic_gain
func set_volume(key: String, v: int, keep := true) -> void:
	Save.data[key] = clampi(v, 0, 100)
	if keep:
		Save.save()
	if key in ["voice_vol", "mic_gain"]:
		together.apply_audio()
	else:
		Sfx.apply_sound()


func _step(key: String, d: int, lo: int, hi: int, wrap := false) -> void:
	var v := int(Save.data[key]) + d
	if wrap:
		v = lo + posmod(v - lo, hi - lo + 1)
	Save.data[key] = clampi(v, lo, hi)
	Save.save()


# --- version check ---------------------------------------------------------------

func _check_update() -> void:
	if testing and update_test == "":
		return
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			var j: Variant = JSON.parse_string(body.get_string_from_utf8())
			if j is Dictionary:
				together.set_url(str((j as Dictionary).get("net", "")))
			if j is Dictionary and _newer(str((j as Dictionary).get("version", "")), VERSION):
				hud.update_ver = str(j.version)
				update_page = str((j as Dictionary).get("page", PAGE_URL))
				if not update_page.begins_with("https://eunyool10.github.io/"):
					update_page = PAGE_URL
				updater.offer(j)
				if updater.can_self_update():
					hud.toast_msg("새 버전 %s이 나왔어요. 메뉴의 '새 버전 받기'에서 바로 업데이트할 수 있어요" % hud.update_ver, 6.0)
				else:
					hud.toast_msg("새 버전 %s이 나왔어요. 메뉴에서 받을 수 있어요" % hud.update_ver, 6.0)
				if update_test != "":
					updater.start()
		http.queue_free())
	if http.request(update_test if update_test != "" else VERSION_URL) != OK:
		http.queue_free()


## The update finished downloading, or failed.
func _update_changed() -> void:
	if hud.menu.visible and hud.page == "update":
		hud.show_menu("update")
	match updater.state:
		"ready":
			if update_test != "":
				_update_apply()
			elif not (hud.menu.visible and hud.page == "update"):
				Sfx.play("chime")
				hud.toast_msg("새 버전 %s을 다 받았어요. 메뉴의 '새 버전 받기'에서 마무리해 주세요" % updater.ver, 6.0)
		"error":
			if update_test != "":
				var mf := FileAccess.open(update_marker, FileAccess.WRITE)
				if mf != null:
					mf.store_string(JSON.stringify({"version": VERSION, "error": updater.error}))
					mf.close()
				get_tree().quit()
			elif not (hud.menu.visible and hud.page == "update"):
				hud.toast_msg("새 버전을 받지 못했어요. " + updater.error, 5.0)


func _update_apply() -> void:
	Save.save()
	var args := PackedStringArray()
	if DisplayServer.get_name() == "headless":
		args.append("--headless")
	args.append("--")
	args.append("--updated=" + updater.ver)
	if update_test != "":
		args.append("--update-test-done=" + update_marker)
	var err := updater.apply(args)
	if err != "":
		Sfx.play("fail")
		hud.page_note = err
		if hud.menu.visible:
			hud.show_menu("update")
		else:
			hud.toast_msg(err, 5.0)
		return
	if updater.platform() == "windows":
		get_tree().quit()
	else:
		hud.page_note = "설치 화면에서 '업데이트'를 눌러 주세요. 처음이라면 '이 출처 허용'을 켠 뒤 돌아와서 '설치하기'를 한 번 더 눌러 주세요."
		if hud.menu.visible:
			hud.show_menu("update")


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


func _cam_set(pos: Vector3, look: Vector3, fov: float) -> void:
	cam.global_position = pos
	cam.look_at(look)
	cam.fov = fov
	cam_from = cam.global_transform
	cam_k = 1.0


## The camera runs smoothly through [place, what it looks at, angle] points (a curve, not straight lines), with the
## small sway of a camera held by hand.
func _path_at(pts: Array, k: float) -> void:
	var n := pts.size() - 1
	var f := clampf(k, 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	var t := f - i
	var a: Array = pts[i]
	var b: Array = pts[i + 1]
	var pre: Array = pts[maxi(0, i - 1)]
	var post: Array = pts[mini(n, i + 2)]
	var pos := (a[0] as Vector3).cubic_interpolate(b[0], pre[0], post[0], t)
	var look := (a[1] as Vector3).cubic_interpolate(b[1], pre[1], post[1], t)
	pos += Vector3(sin(_time * 0.83), sin(_time * 1.21 + 1.0), 0.0) * 0.006
	cam.global_position = pos
	cam.look_at(look)
	cam.fov = lerpf(float(a[2]), float(b[2]), t)
	cam_from = cam.global_transform
	cam_k = 1.0


## Plays one shot; false when the intro was skipped meanwhile. mix: seconds the last picture takes to melt into this one.
func _cut(pts: Array, dur: float, mix := 0.7) -> bool:
	if intro_skip:
		return false
	if mix > 0.0:
		hud.dissolve(mix)
	_path_at(pts, 0.0)
	var t := _tw()
	t.tween_method(func(k: float) -> void: _path_at(pts, k), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	return not intro_skip


func _focus(near: float, far: float, soft: float) -> void:
	var d := cam.attributes as CameraAttributesPractical
	if d == null:
		return
	d.dof_blur_near_enabled = near > 0.0
	d.dof_blur_near_distance = near
	d.dof_blur_near_transition = soft * 0.5
	d.dof_blur_far_enabled = far > 0.0
	d.dof_blur_far_distance = far
	d.dof_blur_far_transition = soft


## 1.22.0: one evening in pictures that melt into each other. High over the alley and down to the lit sign, along the
## shop front to the door, the lamps coming on inside, past the machines, a coin into the slot, the claw lifting the
## maker's cushion, and out to the alley again where the name of the game stands.
func _intro() -> void:
	var m: Machine = machines[0]
	mode = "intro"
	intro_skip = false
	intro_done = false
	intro_lock = int(Save.data.get("intro_seen", 0)) < INTRO_REV
	hud.show_layer("intro")
	hud.set_fade(1.0)
	hud.film(true, 0.01)
	floors.stage_phase = "night"
	floors.tick_phase()
	Sfx.room.play()
	_outdoors(-6.0)
	m.scripted = true
	m.car = Vector2(0.0, 0.02)
	m.cable = Machine.L_MIN
	var dof := CameraAttributesPractical.new()
	dof.dof_blur_amount = 0.07
	cam.attributes = dof
	# 1. over the roofs, down into the alley
	_focus(0.0, 12.0, 8.0)
	_path_at(INTRO_ALLEY, 0.0)
	_tw().tween_property(hud.fade, "color:a", 0.0, 1.6)
	hud.show_caption("늦은 밤, 골목 끝 작은 가게", 4.6)
	if not await _cut(INTRO_ALLEY, 6.4, 0.0):
		return
	# 2. the sign, then past the window to the door
	_focus(0.0, 3.2, 3.0)
	if not await _cut(INTRO_SIGN, 3.8, 0.9):
		return
	# 3. inside it is still dark: the lamps come on one after another
	_focus(0.0, 0.0, 1.0)
	env.tonemap_exposure = 0.16
	var lamps := _tw()
	lamps.tween_interval(0.5)
	for k in [0.5, 0.24, 0.78, 0.5, 1.15]:
		lamps.tween_callback(func() -> void: Sfx.play("tick", -9.0, 0.6))
		lamps.tween_property(env, "tonemap_exposure", k, 0.13)
		lamps.tween_interval(0.12)
	lamps.tween_callback(func() -> void: m.say("어서 오세요", 4.0))
	if not await _cut(INTRO_SHOP, 4.2, 0.8):
		return
	# 4. close past the plushes behind the glass
	_focus(0.35, 1.5, 1.2)
	if not await _cut(INTRO_PLUSH, 3.4, 0.8):
		return
	# 5. a coin into the slot
	var slot := m.coin_slot_point()
	var pb := m.panel_basis()
	var up := pb.y
	_focus(0.0, 0.35, 0.4)
	intro_coin = Mk.cyl(self, 0.0125, 0.0028, slot + up * 0.085, Mk.mat(Color("#dfe2e7"), 0.35, 0.45), Vector3.ZERO, -1.0, 28)
	var coin_l := OmniLight3D.new()
	coin_l.omni_range = 0.5
	coin_l.light_energy = 0.2
	coin_l.light_specular = 0.0
	# both faces of the coin: a raised rim and a paw print
	var relief := Mk.mat(Color("#c3c8cf"), 0.3, 0.55)
	for s in [-1.0, 1.0]:
		var rim: Array = []
		for k in 32:
			rim.append(Vector3(cos(TAU * k / 32.0) * 0.0113, s * 0.00145, sin(TAU * k / 32.0) * 0.0113))
		Mk.tube(intro_coin, rim, 0.00055, relief, true)
		Mk.cyl(intro_coin, 0.0036, 0.0008, Vector3(0, s * 0.0014, 0.0022), relief, Vector3.ZERO, -1.0, 20)
		for q in [[-0.0052, -0.0012], [-0.0021, -0.0043], [0.0021, -0.0043], [0.0052, -0.0012]]:
			Mk.cyl(intro_coin, 0.0016, 0.0008, Vector3(q[0], s * 0.0014, q[1]), relief, Vector3.ZERO, -1.0, 14)
	intro_coin.add_child(coin_l)
	coin_l.position = Vector3(0.0, 0.0, 0.12)
	intro_coin.basis = pb * Basis(Vector3.BACK, PI / 2.0)
	var t := _tw()
	t.tween_interval(0.75)
	t.tween_property(intro_coin, "global_position", slot - up * 0.03, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(intro_coin, "rotation:z", intro_coin.rotation.z + 0.6, 0.5)
	t.tween_callback(func() -> void:
		Sfx.play("coin")
		intro_coin.visible = false)
	if not await _cut([[slot + up * 0.075 + pb.z * 0.27 + pb.x * 0.13, slot + up * 0.05, 38.0], [slot + up * 0.06 + pb.z * 0.21 + pb.x * 0.07, slot + up * 0.026, 36.0]], 1.9, 0.6):
		return
	# 6. the claw goes down for something hidden in the pile
	_focus(0.0, 1.6, 1.2)
	m.say("집게가 내려가요", 6.0)
	Sfx.play("drop")
	var d := _tw().set_parallel()
	d.tween_property(m, "cable", 0.405, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	d.tween_method(m.set_all_angles, Machine.CLOSED_A, Machine.OPEN_A, 0.7)
	if not await _cut([[Vector3(0.24, 1.42, 1.08), Vector3(0.0, 1.3, 0.0), 46.0], [Vector3(0.05, 1.3, 0.92), Vector3(0.0, 1.22, 0.0), 45.0]], 2.0, 0.6):
		return
	Sfx.play("servo")
	await _tw().tween_method(m.set_all_angles, Machine.OPEN_A, 15.0, 0.55).finished
	if intro_skip:
		return
	m.grab_yool()
	Sfx.play("clunk", -3.0)
	var base := cam.global_position
	var sh := _tw()
	for i in 6:
		sh.tween_property(cam, "global_position", base + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.004 * (6 - i), 0.04)
	sh.tween_property(cam, "global_position", base, 0.05)
	await sh.finished
	if intro_skip:
		return
	m.say("잡았다!", 6.0)
	var l := _tw().set_parallel()
	l.tween_property(m, "cable", Machine.L_MIN, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	l.tween_property(cam, "global_position", Vector3(0.0, 1.36, 0.86), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	l.tween_property(hud.fade, "color:a", 1.0, 0.8).set_delay(2.35)
	await l.finished
	if intro_skip:
		return
	_end_intro()


func _skip_intro() -> void:
	if intro_done or intro_skip:
		return
	if intro_lock:
		if not _lock_said:
			_lock_said = true
			hud.toast_msg("처음 한 번은 끝까지 봐 주세요", 2.5)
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
	intro_lock = false
	if int(Save.data.get("intro_seen", 0)) < INTRO_REV:
		Save.data.intro_seen = INTRO_REV
		Save.save()
	for tw in intro_tweens:
		if (tw as Tween).is_valid():
			(tw as Tween).kill()
	intro_tweens.clear()
	if is_instance_valid(intro_coin):
		intro_coin.queue_free()
	var m: Machine = machines[0]
	cam.attributes = null
	env.tonemap_exposure = 1.15
	hud.film(false, 0.6)
	hud.caption.modulate.a = 0.0
	_outdoors(-9.0)
	m.drop_yool()
	m.park()
	m.say("", 0.0)
	player.global_position = START_POS
	yaw = 0.0
	pitch = -0.06
	mode = "title"
	fov_to = 70.0
	title_i = 0
	title_t = 0.0
	_path_at(TITLE_SHOTS[0], 0.0)
	hud.show_layer("title")
	if not testing:
		Sfx.start_music()
		if str(Save.data.account) == "":
			if _resume_login():
				hud.login_ctx = "title"
				hud.login_wait()
			else:
				hud.show_login("title")
		elif not Save.agreed():
			hud.show_consent("title")  # 1.19.0 전에 로그인한 사람에게도 한 번 묻는다
		elif _resume_login():
			hud.login_ctx = "title"
			hud.login_wait()
		elif str(Save.data.uid) == "" or str(Save.data.rt) == "":
			hud.show_login("title")  # 1.28.0: 로그인 유지가 끝난 계정
	if fast:
		hud.set_fade(0.0)
	else:
		hud.set_fade(1.0)
		hud.fade_to(0.0, 1.0)
	_check_update()


## 제목 화면에서 들어갈 때: 혼자 놀기(일반)와 같이 놀기(멀티) 중에서 고른다.
func _title_go() -> void:
	Sfx.play("click")
	_pause("start")


## multi: 가게에 들어서자마자 같이 놀기 화면을 연다 (캐릭터는 방에 들어갈 때 고른다).
func _start_walk(multi := false) -> void:
	Sfx.play("click")
	var from_title := mode == "title"
	if from_title:
		hud.dissolve(1.0)
		floors.stage_phase = ""
		floors.tick_phase()
	_set_mode("walk")
	if from_title:
		# the last picture melts into what you see standing in the shop
		cam_k = 1.0
		cam.fov = 70.0
		cam.global_transform = _eye_xf()
		_outdoors(float(OUT_DB.get(area, -80.0)))
	if multi:
		hud.page_note = ""
		_pause("together")
	elif not testing and not bool(Save.data.get("look_asked", false)):
		get_tree().create_timer(0.5).timeout.connect(_ask_look)
	if _welcomed:
		return
	_welcomed = true
	var msgs: Array = []
	if Save.daily():
		msgs.append("오늘 처음 오셨네요! 선물로 코인 %d개를 드려요" % Save.DAILY)
	if Save.new_gates().size() > 0:
		msgs.append("도감이 %d종이라 STAFF 문 너머로 갈 수 있어요" % Save.kinds())
	for i in msgs.size():
		var m: String = msgs[i]
		get_tree().create_timer(0.6 + i * 4.2).timeout.connect(func() -> void:
			Sfx.play("coin" if i == 0 and m.begins_with("오늘") else "chime")
			hud.toast_msg(m, 4.0))


## 처음 걸을 때 한 번 내 캐릭터(고양이 · 강아지 · 뽑은 인형)를 고른다. 같이 놀기에서 이미 골랐던
## 사람도 1.11.0에서 한 번 보여 준다. 거울에 비치고, 같이 놀기에서 이 모습으로 보인다.
func _ask_look() -> void:
	if mode != "walk" or hud.menu_open() or bool(Save.data.get("look_asked", false)):
		return
	Save.data.look_asked = true
	Save.save()
	hud.looks_back = "close"
	_pause("tg_looks")


## 오늘의 가게 chalkboard by the door.
func _set_board() -> void:
	var d := Time.get_date_dict_from_system()
	var mm: Machine = machines[today_idx]
	var lim: String = Plush.SETS[floors.limited[0]]
	floors.set_board("오늘의 가게    %d월 %d일\n\n오늘의 기계  %d번 %s\n집게 힘이 조금 세요\n\n바깥 날씨  %s\n2층 한정  %s" % [d.month, d.day, int(mm.th.no), str(mm.th.title), _outside_text(), lim])


func _outside_text() -> String:
	var t := Wx.title(floors.weather)
	if floors.wx_pick != "":
		t += " · 상황실에서 고름"
	elif floors.live:
		t += " %d° · %s" % [roundi(floors.temp), place]
	return t + " · " + str(PHASE_NAME[floors.phase])


func _fetch_weather() -> void:
	if testing:
		return
	var pick := str(Save.data.get("region", ""))
	for r in Save.REGIONS:
		if str(r[0]) == pick:
			_weather_at(float(r[1]), float(r[2]), pick)
			return
	if OS.get_name() == "Windows":
		if _loc_thread == null:
			_loc_thread = Thread.new()
			_loc_thread.start(_windows_location)
		return
	if OS.get_name() == "Android" and _android_location_ok():
		var p := _android_location()
		if p != Vector2.INF:
			_place_at(p.x, p.y)
			return
	_place_by_ip()


## Windows' own location service (Wi-Fi based when the player allows apps to use location). Runs on a thread.
func _windows_location() -> void:
	var ps := "Add-Type -AssemblyName System.Device; $w = New-Object System.Device.Location.GeoCoordinateWatcher; $null = $w.TryStart($false, [TimeSpan]::FromSeconds(6)); $i = 0; while ($w.Status -ne 'Ready' -and $i -lt 30) { Start-Sleep -Milliseconds 200; $i++ }; $l = $w.Position.Location; if (-not $l.IsUnknown) { [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:F3} {1:F3}', $l.Latitude, $l.Longitude) }; $w.Stop()"
	var out := []
	OS.execute("powershell.exe", ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-Command", ps], out)
	call_deferred("_windows_location_done", (str(out[0]) if out.size() > 0 else "").strip_edges())


func _windows_location_done(s: String) -> void:
	if _loc_thread != null:
		_loc_thread.wait_to_finish()
		_loc_thread = null
	var parts := s.split(" ", false)
	if parts.size() == 2 and parts[0].is_valid_float() and parts[1].is_valid_float():
		_place_at(parts[0].to_float(), parts[1].to_float())
	else:
		_place_by_ip()


## On a phone the location permission is asked once; the answer comes back through _on_loc_perm.
func _android_location_ok() -> bool:
	if OS.get_granted_permissions().has(LOC_PERM):
		return true
	var cf := ConfigFile.new()
	cf.load("user://device.cfg")
	if not bool(cf.get_value("loc", "asked", false)):
		cf.set_value("loc", "asked", true)
		cf.save("user://device.cfg")
		if not get_tree().on_request_permissions_result.is_connected(_on_loc_perm):
			get_tree().on_request_permissions_result.connect(_on_loc_perm)
		OS.request_permission(LOC_PERM)
	return false


func _on_loc_perm(perm: String, granted: bool) -> void:
	if perm == LOC_PERM and granted:
		_fetch_weather()


## The phone's last known network location, through the Android runtime. Vector2.INF when there is none.
func _android_location() -> Vector2:
	if not Engine.has_singleton("AndroidRuntime"):
		return Vector2.INF
	var rt: Object = Engine.get_singleton("AndroidRuntime")
	var ctx: Variant = rt.call("getApplicationContext")
	if not (ctx is Object):
		ctx = rt.call("getActivity")
	if not (ctx is Object):
		return Vector2.INF
	var lm: Variant = (ctx as Object).call("getSystemService", "location")
	if not (lm is Object):
		return Vector2.INF
	for prov in ["network", "passive", "gps"]:
		var l: Variant = (lm as Object).call("getLastKnownLocation", prov)
		if l is Object:
			return Vector2(float((l as Object).call("getLatitude")), float((l as Object).call("getLongitude")))
	return Vector2.INF


func _place_at(lat: float, lon: float) -> void:
	_get_json(GEO_AT % [lat, lon], func(g: Variant) -> void:
		_weather_at(lat, lon, _short_place(g)))


func _place_by_ip() -> void:
	_get_json(GEO_IP, func(g: Variant) -> void:
		if g is Dictionary and (g as Dictionary).has("latitude") and (g as Dictionary).has("longitude"):
			_weather_at(float(g.latitude), float(g.longitude), _short_place(g))
		else:
			_weather_at(37.5665, 126.978, "서울"))


func _weather_at(lat: float, lon: float, nm: String) -> void:
	_get_json(WEATHER_URL % [lat, lon], func(j: Variant) -> void:
		if not (j is Dictionary) or not ((j as Dictionary).get("current") is Dictionary):
			return
		var cur: Dictionary = j.current
		place = nm if nm != "" else "우리 동네"
		floors.real_weather = Wx.of_code(int(cur.get("weather_code", 0)))
		if floors.wx_pick == "":
			floors.weather = floors.real_weather
		floors.temp = float(cur.get("temperature_2m", 0.0))
		floors.live = true
		floors.wx = j
		floors.wx_place = place
		floors.wx_at = Time.get_unix_time_from_system()
		floors.apply_weather())


func _get_json(url: String, cb: Callable) -> void:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		var j: Variant = null
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			j = JSON.parse_string(body.get_string_from_utf8())
		cb.call(j))
	if http.request(url) != OK:
		http.queue_free()
		cb.call(null)


## "서울특별시" + "관악구" → "서울 관악구", "춘천시" → "춘천"; the province when there is no city.
static func _short_place(g: Variant) -> String:
	if not (g is Dictionary):
		return ""
	var d: Dictionary = g
	var city := str(d.get("city", ""))
	if city == "":
		city = str(d.get("principalSubdivision", ""))
	for suf in ["특별자치시", "특별자치도", "특별시", "광역시", "시", "군"]:
		if city.ends_with(suf) and city.length() > suf.length() + 1:
			city = city.substr(0, city.length() - suf.length())
			break
	var gu := ""
	var info: Variant = d.get("localityInfo")
	if info is Dictionary and (info as Dictionary).get("administrative") is Array:
		for a in (info as Dictionary).administrative:
			if a is Dictionary and int(a.get("adminLevel", 0)) in [6, 7]:
				var n := str(a.get("name", ""))
				if n.ends_with("구") and gu == "":
					gu = n
	return (city + " " + gu).strip_edges()

func _outside_changed() -> void:
	_set_board()
	_outdoors(-7.0 if mode in ["intro", "title"] else float(OUT_DB.get(area, -80.0)))


## The weather as it looks and sounds from where the player is.
func _outdoors(db: float) -> void:
	var w := floors.wxfx
	if w == null:
		return
	w.area = "intro" if mode in ["intro", "title"] else area
	w.look()
	w.fog_env(env)
	w.sound(db)


## 날씨 제어기 (상황실): "" follows the real weather. In a room everyone gets the same sky.
func set_weather(k: String) -> void:
	floors.pick_weather(k)
	Save.data["wx_pick"] = floors.wx_pick
	if not testing:
		Save.save()
	hud.toast_msg("날씨를 바꿨어요: %s" % Wx.title(k) if k != "" else "실제 날씨를 따라가요 (지금 %s)" % Wx.title(floors.weather), 3.0)
	together.send_msg({"t": "wx", "k": floors.wx_pick})


# --- modes and camera ------------------------------------------------------------

func _set_mode(m: String) -> void:
	if m != "walk":
		stand_up()
	mode = m
	cam_from = cam.global_transform
	cam_k = 0.0
	fov_to = 70.0 if (m == "walk" or m == "title") else (float(VIEW_FOV.get(inspect, 50.0)) if m == "inspect" else 50.0)
	cursor_mark.visible = false
	floors.room_marks.visible = m == "inspect" and inspect == "room"
	if m == "inspect" and not _items().is_empty():
		cursor = clampi(cursor, 0, _items().size() - 1)
		get_tree().create_timer(cam_dur).timeout.connect(_place_mark)
	joy_drag = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if not testing and not touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if m == "walk" else Input.MOUSE_MODE_VISIBLE
	hud.show_layer(m)
	if arcade != null:
		arcade.on_mode(m)
	if floors != null and floors.ctrl != null:
		floors.ctrl.on_mode(m, inspect)
		floors.eps.on_mode(m, inspect)


func _set_view(v: String) -> void:
	view = v
	cam_from = cam.global_transform
	cam_k = 0.0
	if v in PLAY_VIEWS:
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
	together.on_enter(machine)


func _leave_machine() -> void:
	if machine.state != Machine.S.IDLE:
		machine.say("한 판이 끝난 뒤에 물러날 수 있어요", 2.5)
		return
	together.on_leave(machine)
	hud.menu_sub.text = "골목 뽑기방"
	_set_mode("walk")


func _enter_inspect(what: String) -> void:
	inspect = what
	if what == "cctv":
		_todo("cctv")
	_set_mode("inspect")


func _eye_xf() -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var p := player.global_position + Vector3(0, SIT_EYE if seat >= 0 else EYE + sin(bob) * 0.012, 0)
	return Transform3D(b, p)


func _look_xf(pos: Vector3, look: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)


## Behind the name of the game the camera drifts on, and every now and then the picture melts into another place.
func _title_cam(dt: float) -> void:
	title_t += dt
	if title_t >= TITLE_DUR:
		title_t = 0.0
		title_i = (title_i + 1) % TITLE_SHOTS.size()
		hud.dissolve(1.6)
	_path_at(TITLE_SHOTS[title_i], smoothstep(0.0, 1.0, title_t / TITLE_DUR) * 0.6 + title_t / TITLE_DUR * 0.4)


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


# --- 관전 (1.23.0, 운영진) ---------------------------------------------------------------------
# Shift + P: 내 캐릭터는 그 자리에 가만히 있고, 보는 눈만 벽을 지나 자유롭게 날아다닌다.

var ghost := false
var _gh_at := Vector3.ZERO
var _gh_yaw := 0.0
var _gh_pitch := 0.0
var _gh_v := Vector3.ZERO
var _gh_speed := 3.0


func set_ghost(on: bool) -> void:
	if on == ghost or on and (mode != "walk" or not (Save.is_admin() or testing)):
		return
	ghost = on
	var own := Mirror.LAYER_SELF | Mirror.LAYER_SELF_TAG
	cam.cull_mask = (cam.cull_mask | own) & ~Mirror.LAYER_FP if on else (cam.cull_mask & ~own) | Mirror.LAYER_FP
	Sfx.play("click", -6.0, 1.5 if on else 0.9)
	if on:
		player.velocity = Vector3.ZERO
		_gh_yaw = yaw
		_gh_pitch = pitch
		_gh_v = Vector3.ZERO
		# 내 캐릭터가 보이게 조금 뒤에서 시작한다
		_gh_at = cam.global_position + Basis(Vector3.UP, yaw) * Vector3(0, 0.25, 1.1)
		focus = ""
		hud.set_prompt([], "")
		cam_from = cam.global_transform
		cam_k = 0.0
		hud.toast_msg("관전을 시작했어요. 내 캐릭터는 이 자리에 있어요", 3.0)
	else:
		cam_from = cam.global_transform
		cam_k = 0.6 if cam.global_position.distance_to(player.global_position) > 6.0 else 0.0
		hud.toast_msg("관전을 끝냈어요", 2.0)
	hud.show_layer("walk")


func _ghost_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := _sens(false)
		_gh_yaw -= (e as InputEventMouseMotion).relative.x * s
		_gh_pitch = clampf(_gh_pitch - (e as InputEventMouseMotion).relative.y * s, -1.5, 1.5)
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		match (e as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_gh_speed = minf(_gh_speed * 1.25, 18.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				_gh_speed = maxf(_gh_speed / 1.25, 0.6)
			MOUSE_BUTTON_LEFT:
				if not testing:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("menu") or e.is_action_pressed("leave"):
		set_ghost(false)


func _ghost_step(dt: float) -> void:
	var v := Input.get_vector("left", "right", "fwd", "back")
	var up := (1.0 if Input.is_physical_key_pressed(KEY_SPACE) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 0.0)
	var b := Basis(Vector3.UP, _gh_yaw) * Basis(Vector3.RIGHT, _gh_pitch)
	_gh_v = _gh_v.lerp((b * Vector3(v.x, 0, v.y) + Vector3.UP * up).limit_length(1.0) * _gh_speed, 1.0 - exp(-10.0 * dt))
	_gh_at += _gh_v * dt
	_gh_at.y = clampf(_gh_at.y, -4.0, 24.0)
	var lk := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_gh_yaw -= lk.x * 2.4 * dt
	_gh_pitch = clampf(_gh_pitch - lk.y * 1.8 * dt, -1.5, 1.5)


func _update_cam(dt: float) -> void:
	if mode == "intro":
		return
	if ghost and mode != "walk":
		set_ghost(false)
	if ghost:
		if not hud.menu_open() and not together.typing():
			_ghost_step(dt)
		var gx := Transform3D(Basis(Vector3.UP, _gh_yaw) * Basis(Vector3.RIGHT, _gh_pitch), _gh_at)
		cam_k = minf(1.0, cam_k + dt / 0.35)
		cam.global_transform = cam_from.interpolate_with(gx, smoothstep(0.0, 1.0, cam_k)) if cam_k < 1.0 else gx
		cam.fov = lerpf(cam.fov, 70.0, minf(1.0, dt * 5.0))
		return
	if mode == "title":
		_title_cam(dt)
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
	if mode != "walk" or _moving or ghost or hud.menu_open() or together.typing():
		player.velocity = Vector3.ZERO
		return
	var v := Input.get_vector("left", "right", "fwd", "back")
	if hud.touch != null and hud.touch.move != Vector2.ZERO:
		v = hud.touch.move
	if seat >= 0:
		player.velocity = Vector3.ZERO
		if v.length() < 0.2:
			_sit_free = true
		elif _sit_free and v.length() > 0.5:
			stand_up()
		var sl := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		yaw -= sl.x * 2.4 * dt
		pitch = clampf(pitch - sl.y * 1.8 * dt, -1.35, 1.35)
		return
	var dir := Basis(Vector3.UP, yaw) * Vector3(v.x, 0, v.y)
	var target := dir * WALK_SPEED
	if flying:
		target *= 1.9
	elif Input.is_physical_key_pressed(KEY_SHIFT) and not pad_mode:
		target *= RUN_X
	player.velocity.x = move_toward(player.velocity.x, target.x, 9.0 * dt)
	player.velocity.z = move_toward(player.velocity.z, target.z, 9.0 * dt)
	player.velocity.y = 0.0
	if flying or player.global_position.y > 0.001 or Annex.ground(player.global_position) > 0.0:
		_fly_step(dt)
	else:
		player.move_and_slide()
	# 1.23: 큰길 인도의 끝이나 찻길 쪽으로 계속 걸으면 알려 준다
	if v.length() > 0.5 and _time - _edge_at > 8.0:
		var ew := Street.edge_word(player.global_position + dir * 0.2)
		if ew != "":
			_edge_at = _time
			hud.toast_msg(ew, 2.5)
	var lk := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	yaw -= lk.x * 2.4 * dt
	pitch = clampf(pitch - lk.y * 1.8 * dt, -1.35, 1.35)
	if not flying:
		bob += Vector2(player.velocity.x, player.velocity.z).length() * dt * 7.0


## Sit on a stool: you look around freely, eat and buy from there, and get up by walking or with E.
func sit_down(k: int) -> void:
	var s: Array = Floors.SEATS[k]
	var at: Vector3 = s[0]
	for id in together.avatars:
		var a: Node3D = together.avatars[id]
		if a.visible and Vector2(a.position.x - at.x, a.position.z - at.z).length() < 0.28:
			hud.toast_msg("%s님이 앉아 있는 자리예요" % together.who(int(id)), 2.5)
			Sfx.play("fail", -6.0)
			return
	if flying:
		set_flying(false)
	cam_from = cam.global_transform
	cam_k = 0.0
	seat = k
	_sit_free = false
	player.velocity = Vector3.ZERO
	player.global_position = at
	# turn the short way round to the table
	yaw += wrapf(float(s[1]) - yaw, -PI, PI)
	pitch = -0.12
	Sfx.play("rustle", -10.0, 0.8)
	hud.show_layer("walk")


func stand_up() -> void:
	if seat < 0:
		return
	cam_from = cam.global_transform
	cam_k = 0.0
	player.global_position = Floors.SEATS[seat][2]
	seat = -1
	Sfx.play("rustle", -12.0, 1.0)
	if mode == "walk":
		hud.show_layer("walk")


## 1.14.4: 운영자 계정은 스페이스바를 두 번 눌러 난다. 스페이스로 위로, 쉬프트로 아래로, 다시 두 번이면 내려온다.
func _can_fly() -> bool:
	return Save.is_admin() or (testing and fly_test)


func _space_tap() -> void:
	if not _can_fly():
		return
	if _time - _space_at < 0.35:
		_space_at = -9.0
		set_flying(not flying)
	else:
		_space_at = _time


func set_flying(on: bool) -> void:
	if on:
		stand_up()
	flying = on
	_fly_v = 0.9 if on else 0.0
	Sfx.play("click", -6.0, 1.5 if on else 0.9)
	if on and not touch_mode:
		hud.toast_msg("날기를 켰어요. 스페이스로 위로, 쉬프트로 아래로 움직여요", 3.0)


## How high the feet may go where p is: under the ceilings indoors, below the roofs outside.
func _fly_top(p: Vector3) -> float:
	var cab := Elevator.cab_at(p)
	if cab >= 0:
		return float(Elevator.STOPS[cab][2].y) + 0.35
	if p.x > 60.0 and Restroom.floor_at(p) < 0:
		return Annex.top(p)
	return {"street": 4.4, "super": 0.42, "laundry": 0.6, "shop": 0.95, "corridor": 0.7, "f2": 0.85, "f3": 0.7}.get(floors.area_of(p), 0.6)


func _btn_held(id: String) -> bool:
	if hud.touch != null:
		for k in hud.touch.down:
			if str(hud.touch.down[k].id) == id:
				return true
	return false


var _edge_at := -9.0


func _fly_step(dt: float) -> void:
	if flying and not _can_fly():
		flying = false
	if flying:
		var up := 1.0 if Input.is_physical_key_pressed(KEY_SPACE) or Input.is_action_pressed("drop") and not pad_mode or _btn_held("fly_up") else 0.0
		var dn := 1.0 if Input.is_physical_key_pressed(KEY_SHIFT) or _btn_held("fly_down") else 0.0
		_fly_v = move_toward(_fly_v, (up - dn) * 2.4, 9.0 * dt)
	else:
		_fly_v = maxf(_fly_v - 9.8 * dt, -9.0)
	var was := player.global_position
	player.velocity.y = _fly_v
	player.move_and_slide()
	var p := player.global_position
	var out := floors.area_of(p) == "street"
	if out and p.y > 0.3:
		# clear of the shop fronts, the lines' brackets and the far houses; never past the alley's ends
		# (1.23: the far pavement and the main road's pavement as well)
		p.x = clampf(p.x, -11.9, 8.0)
		var near := lerpf(4.9, 5.45, clampf((p.y - 0.3) / 1.2, 0.0, 1.0))
		if was.x < Street.CORNER - 0.1 and (p.z < near or p.z > 10.95):
			p.x = minf(p.x, Street.CORNER - 0.2)
			p.z = clampf(p.z, -1.4, 13.4)
		else:
			p.z = clampf(p.z, near, 10.95)
	var top := _fly_top(p)
	if p.y > top + 0.02 and floors.area_of(was) != floors.area_of(p):
		# too high for the doorway: stay this side of it
		p.x = was.x
		p.z = was.z
		top = _fly_top(p)
	if p.y >= top:
		p.y = move_toward(p.y, top, 3.0 * dt) if p.y > top + 0.05 else top
		_fly_v = minf(_fly_v, 0.0)
	# 1.20.0: 상황실의 계단과 3.5층은 바닥이 높다. 걸을 때는 계단을 그대로 밟고 오르내린다
	var low := Annex.ground(p)
	if not flying and was.y <= Annex.ground(was) + 0.03:
		p.y = low
	if p.y <= low + 0.001:  # 1.24.2: 6.65 같은 높이는 float32로 바꾸면 조금 위라 늘 떨어지는 중이 됐다 (2층 문에 걸림)
		p.y = low
		if flying and _fly_v < -0.5:
			flying = false
			Sfx.play("click", -6.0, 0.9)
		_fly_v = 0.0
	player.global_position = p


func _process(dt: float) -> void:
	_time += dt
	_update_cam(dt)
	_watch_fps(dt)
	if mode == "walk" and not _moving and not ghost:
		_update_focus()
	if mode == "walk" and not _moving:
		var got := floors.pick_floor_coin(player.global_position)
		if got > 0:
			Save.give_coins(got)
			Sfx.play("coin", 0.0, 1.15 if got == 1 else 0.9)
			hud.toast_msg("바닥에 떨어진 %s 코인 %d개를 주웠어요" % ["금빛" if got > 1 else "", got] if got > 1 else "바닥에 떨어진 코인을 주웠어요", 2.5)
	var pts: Array = [player.global_position]
	for a in together.avatars.values():
		if (a as Node3D).visible:
			pts.append((a as Node3D).global_position)
	for w2 in crew.where():
		pts.append(w2[0])
	floors.super_door_tick(pts, dt)
	floors.laundry_tick(pts, dt)
	floors.street.door_tick(pts, dt)
	floors.street.weather_follow(player.global_position)
	floors.wc.tick(dt)
	var ar := floors.area_of(player.global_position)
	if ar != area:
		area = ar
		_area_changed()
	var w := Vector2.ZERO
	if mode == "machine" and machine.state == Machine.S.PLAY and view in PLAY_VIEWS and not together.typing():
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


## True when the block is the thing's own body (the point sits in or on its box), not a wall
## standing between the eye and it.
func _block_holds(body: Object, p: Vector3) -> bool:
	var b := body as Node
	if b == null:
		return true
	for c in b.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			var cs := c as CollisionShape3D
			var lp := cs.global_transform.affine_inverse() * p
			var hs := (cs.shape as BoxShape3D).size / 2.0 + Vector3.ONE * 0.12
			return absf(lp.x) <= hs.x and absf(lp.y) <= hs.y and absf(lp.z) <= hs.z
	return true


func _update_focus() -> void:
	var ss := get_world_3d().direct_space_state
	var from := cam.global_position
	# 1.23.1: 문화회관 객석은 통로에서 줄 가운데 의자까지 닿게 조금 더 멀리 본다 (의자만)
	var hall := from.x > 140.0 and seat < 0
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * (3.0 if hall else 1.9), 16)
	var hit := ss.intersect_ray(q)
	focus = ""
	if not hit.is_empty() and (hit.collider as Node).has_meta("use"):
		focus = (hit.collider as Node).get_meta("use")
		var hp: Vector3 = hit.position
		var d := from.distance_to(hp)
		if hall and d > 1.9 and not focus.begins_with("sit:"):
			focus = ""
		elif hall and focus.begins_with("sit:"):
			pass  # 옆자리 의자를 막는 상자는 건너 본다
		elif d > 0.12:
			var q2 := PhysicsRayQueryParameters3D.create(from, from + (hp - from) / d * (d - 0.05), 8)
			var h2 := ss.intersect_ray(q2)
			if not h2.is_empty() and not _block_holds(h2.collider, hp):
				focus = ""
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
		hud.set_prompt(key, "%d번 기계 · %s" % [int(mm.th.no), Plush.SETS[mm.pset()]] + ("  (오늘의 기계)" if mm.today else ""))
	elif LOCKED.has(kind):
		if _gate(kind):
			hud.set_prompt(key, LOCKED[kind][0])
		else:
			var lt: String = LOCKED[kind][1]
			hud.set_prompt(key, lt % int(Save.GATES[kind]) if lt.contains("%d") else lt)
	elif kind == "cap":
		var cp: Capsule = floors.up.caps[_focus_machine()]
		hud.set_prompt(key, "캡슐 뽑기 · %s · 코인 %d개" % [cp.title, cp.price])
	elif kind == "locker":
		var li := _focus_machine()
		hud.set_prompt(key, ("%s 사물함 닫기" if arcade.locker_open(li) else "%s 사물함 열기") % Upstairs.LOCKER_WHO[li])
	elif kind == "intercom":
		hud.set_prompt(key, "부조종실 인터컴 사용")
	elif kind == "radio":
		hud.set_prompt(key, "무전기 충전기에 꽂기" if comms.has_radio else "무전기 들기")
	elif seat >= 0 and (kind == "sit" or kind == ""):
		hud.set_prompt(key, "일어나기")
	elif kind == "sit":
		hud.set_prompt(key, "의자에 앉기")
	elif kind == "tel":
		var tk := _focus_machine()
		hud.set_prompt(key, "전화 받기" if tel.ringing(tk) else "내선 전화 쓰기 · %s" % Tel.EXT[tk][0])
	elif kind.begins_with("wc_"):
		hud.set_prompt(key, floors.wc.prompt(focus))
	elif kind == "crew":
		hud.set_prompt(key, crew.prompt(_focus_machine()))
	elif kind == "ev":
		hud.set_prompt(key, floors.lift.prompt(focus))
	elif kind == "desk":
		hud.set_prompt(key, "부조종실 콘솔 쓰기" if focus == "desk:aud" else "%s 컴퓨터 쓰기" % Tablet.DESKS.get(focus.substr(5), ["책상"])[0])
	elif kind == "bdoor" and focus.ends_with("fridge"):
		hud.set_prompt(key, "냉장고 열기")
	elif kind == "fx":
		hud.set_prompt(key, floors.fx_prompt(focus))
	elif kind == "eps_pdoor" or (kind == "eps_panel" and not floors.eps.pd_open):
		hud.set_prompt(key, "분전반 문 닫기" if floors.eps.pd_open else "분전반 문 열기")
	elif PROMPTS.has(kind):
		hud.set_prompt(key, PROMPTS[kind][1])
	else:
		hud.set_prompt([], "")


func _keys() -> Array:
	match mode:
		"walk":
			if ghost:
				return [[["W", "A", "S", "D"], "날아다니기", ""], [["Space"], "위로", ""], [["Shift"], "아래로", ""], [["휠"], "빠르기", ""], [["P"], "사진", "photo"], [["Esc"], "관전 끝내기", ""]]
			if seat >= 0 and not pad_mode:
				return [[["W", "A", "S", "D"], "일어나기", ""], [["E"], "사용하기", ""], [["P"], "사진", "photo"], [["Esc"], "메뉴", "menu"]]
			if pad_mode:
				return [[["L"], "일어나기" if seat >= 0 else "걷기", ""], [["R"], "둘러보기", ""], [["A"], "사용하기", ""], [["Start"], "메뉴", "menu"]]
			if flying:
				return [[["W", "A", "S", "D"], "날기", ""], [["Space"], "위로", ""], [["Shift"], "아래로", ""], [["Space", "Space"], "내려오기", ""], [["E"], "사용하기", ""], [["Esc"], "메뉴", "menu"]]
			if together.in_room():
				return [[["W", "A", "S", "D"], "걷기", ""], [["Shift"], "달리기", ""], [["E"], "사용하기", ""], [["T"], "말", ""], [["P"], "사진", "photo"], [["Esc"], "메뉴", "menu"]]
			var hk: Array = [[["W", "A", "S", "D"], "걷기", ""], [["Shift"], "달리기", ""], [["E"], "사용하기", ""], [["P"], "사진", "photo"], [["Esc"], "메뉴", "menu"]]
			if may_tablet():
				hk.insert(3, [["G"], "태블릿", ""])
			return hk
		"inspect":
			var bk: Array = [["B"] if pad_mode else ["Q"], "돌아가기", "back"]
			if arcade.is_game(inspect):
				return arcade.keys(pad_mode)
			if inspect == "eggbook":
				return [[["←", "↑", "↓", "→"], "고르기", ""], [["A"] if pad_mode else ["E"], "자세히 보기", "detail"], [["LB"] if pad_mode else ["PgUp"], "이전 쪽", "prev"], [["RB"] if pad_mode else ["PgDn"], "다음 쪽", "next"], bk]
			if inspect == "cctv":
				return floors.ctrl.keys(pad_mode)
			if inspect == "eps_panel":
				return floors.eps.keys(pad_mode)
			if inspect == "bms":
				return floors.ctrl.bms_keys(pad_mode)
			if SEAT_DESK.has(inspect):
				return [[["A"] if pad_mode else ["E"], str(Tablet.DESKS[SEAT_DESK[inspect]][0]), "desk"], bk, [["Select"] if pad_mode else ["P"], "사진", "photo"]]
			if inspect in AC_IDS:
				return [[["A"] if pad_mode else ["E"], "전원", "ac_power"], [["↑", "↓"], "온도", ""], [["←", "→"], "운전 모드", ""], [["Y"] if pad_mode else ["C"], "바람", "ac_fan"], [["LB"] if pad_mode else ["Space"], "스윙", "ac_swing"], [["RB"] if pad_mode else ["F"], "예약", "ac_timer"], bk]
			if inspect == "room":
				return [[["←", "↑", "↓", "→"], "자리 고르기", ""], [["A"] if pad_mode else ["E"], "인형 놓기", "detail"], bk, [["Select"] if pad_mode else ["P"], "사진", "photo"]]
			if inspect in ["shelf", "ltdshelf", "keys", "badges", "figures"]:
				return [[["←", "↑", "↓", "→"], "고르기", ""], [["A"] if pad_mode else ["E"], "자세히 보기", "detail"], bk, [["Select"] if pad_mode else ["P"], "사진", "photo"]]
			return [bk, [["Select"] if pad_mode else ["P"], "사진", "photo"]]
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
			if flying:
				return [["use", "사용"], ["fly_up", "위로"], ["fly", "내려오기"], ["fly_down", "아래로"]]
			var tb: Array = [["use", "사용"]]
			tb.append(["emote", "말"])
			if may_tablet():
				tb.append(["tablet", "태블릿"])
			if _can_fly():
				tb.append(["fly", "날기"])
			return tb
		"inspect":
			if inspect == "eggbook":
				return [["next", "다음 쪽"], ["prev", "이전 쪽"], ["back", "돌아가기"]]
			if inspect == "cctv":
				return floors.ctrl.touch_buttons()
			if inspect == "eps_panel":
				return floors.eps.touch_buttons()
			if inspect == "bms":
				return floors.ctrl.bms_touch()
			if SEAT_DESK.has(inspect):
				return [["desk", str(Tablet.DESKS[SEAT_DESK[inspect]][0])], ["back", "돌아가기"]]
			if inspect in AC_IDS:
				return [["ac_power", "전원"], ["ac_up", "온도 +"], ["ac_down", "온도 -"], ["ac_mode", "모드"], ["ac_fan", "바람"], ["ac_swing", "스윙"], ["ac_timer", "예약"], ["back", "돌아가기"]]
			if inspect == "room":
				return [["detail", "놓기"], ["back", "돌아가기"]]
			if arcade.is_game(inspect):
				return arcade.touch_buttons()
			if inspect in ["shelf", "ltdshelf", "keys", "badges", "figures"]:
				return [["detail", "자세히"], ["back", "돌아가기"]]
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
	if e is InputEventKey and together != null and together.typing():
		return
	if e.is_action_pressed("full") and not touch_mode:
		Save.data.full = not bool(Save.data.full)
		Save.save()
		_apply_window()
		return
	if hud.menu_open() or _moving:
		return
	if e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo and (e as InputEventKey).physical_keycode == KEY_P and (e as InputEventKey).shift_pressed and mode == "walk" and Save.is_admin():
		set_ghost(not ghost)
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
				_title_go()
		"walk":
			if ghost:
				_ghost_input(e)
			else:
				_walk_input(e)
		"inspect":
			if arcade.input(e):
				return
			if inspect in AC_IDS and _ac_key(e):
				return
			if inspect in AC_IDS and _tap_at(e) != Vector2.INF and floors.ac_click(inspect, cam, _tap_at(e)):
				return
			if inspect == "cctv" and floors.ctrl.input(e):
				return
			if inspect == "eps_panel" and floors.eps.input(e):
				return
			if inspect == "bms" and floors.ctrl.bms_input(e):
				return
			if SEAT_DESK.has(inspect) and e.is_action_pressed("use"):
				open_desk(SEAT_DESK[inspect])
				return
			var pick := not _items().is_empty()
			if e.is_action_pressed("menu"):
				_pause()
			elif e.is_action_pressed("leave"):
				_set_mode("walk")
			elif pick and e.is_action_pressed("use"):
				_detail()
			elif pick and e.is_action_pressed("m_left"):
				_nav(-1, 0)
			elif pick and e.is_action_pressed("m_right"):
				_nav(1, 0)
			elif pick and e.is_action_pressed("m_fwd"):
				_nav(0, -1)
			elif pick and e.is_action_pressed("m_back"):
				_nav(0, 1)
			elif inspect == "eggbook" and e.is_action_pressed("page_prev"):
				_turn(-1)
			elif inspect == "eggbook" and e.is_action_pressed("page_next"):
				_turn(1)
			elif pick and e is InputEventMouseButton and not touch_mode and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_tap_item((e as InputEventMouseButton).position)
			elif e.is_action_pressed("use"):
				_set_mode("walk")
		"machine":
			_machine_input(e)


func _walk_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel := (e as InputEventMouseMotion).relative
		var s := _sens(false)
		yaw -= rel.x * s
		pitch = clampf(pitch - rel.y * s, -1.35, 1.35)
	elif e.is_action_pressed("menu"):
		_pause()
	elif e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo and (e as InputEventKey).physical_keycode == KEY_G:
		open_tablet()
	elif e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo and ((e as InputEventKey).physical_keycode == KEY_SPACE or (e as InputEventKey).keycode == KEY_SPACE):
		_space_tap()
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
		"tablet":
			open_tablet()
		"emote":
			if together.in_room():
				together.toggle_box()
			elif crew.typing():
				crew.close_bar()
			else:
				crew.open_bar()
		"fly":
			set_flying(not flying)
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
		"detail":
			_detail()
		"hit":
			arcade.hit()
		"lane0", "lane1", "lane2":
			arcade.lane(int(id.substr(4)))
		"ac_power", "ac_up", "ac_down", "ac_fan", "ac_swing", "ac_timer":
			floors.ac_press(id.substr(3))
		"ac_mode":
			floors.ac_press("mode+")
		"cc_prev", "cc_next", "cc_l", "cc_r", "cc_u", "cc_d", "cc_zoom", "cc_home", "cc_rec", "cc_b15", "cc_f15", "cc_fast", "cc_slow", "cc_follow":
			floors.ctrl.press(id.substr(3))
		"eps_prev", "eps_next", "eps_flip":
			floors.eps.press(id.substr(4))
		"bm_prev", "bm_next", "bm_flip", "bm_open":
			floors.ctrl.bms_press(id.substr(3))
		"desk":
			open_desk(SEAT_DESK.get(inspect, ""))


func _touch_look(rel: Vector2) -> void:
	if mode != "walk" or hud.menu_open():
		return
	var s := _sens(true)
	yaw -= rel.x * s
	pitch = clampf(pitch - rel.y * s, -1.35, 1.35)


func _touch_tap(pos: Vector2) -> void:
	if mode == "inspect" and not hud.menu_open():
		_tap_item(pos)
		return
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
	if seat >= 0 and (kind == "sit" or kind == ""):
		stand_up()
		return
	if kind == "crew":
		crew.talk(_focus_machine())
		return
	if kind.begins_with("wc_"):
		var said := floors.wc.use(id)
		if said != "":
			hud.toast_msg(said, 3.0)
		return
	if id.begins_with("fx:idesk:mon:"):
		floors.aud.desk.ui_page = int(floors.aud.desk.prog[0]) if id.ends_with("0") else 3 + int(floors.aud.desk.prog[1])
		floors.aud.desk.ui_row = 0
		open_desk("idesk")
		return
	if id.begins_with("fx:idesk:prop:"):
		var prop := int(id.get_slice(":", 3))
		if prop in [0, 3, 5, 7, 8, 9]:
			floors.aud.desk.ui_page = {0: 1, 3: 0, 5: 0, 7: 2, 8: 0, 9: 1}[prop]
			floors.aud.desk.ui_row = 0
			open_desk("idesk")
			return
		if prop == 10:
			tel.use(13)
			return
	if kind == "intercom":
		open_desk("aud")
		hud.tablet.tab = 17
		return
	if kind == "fx":
		var said := floors.fx_use(id)
		if said != "":
			hud.toast_msg(said, 2.5)
		return
	# 1.26.2: 분전반 문 (닫혀 있으면 차단기를 보기 전에 먼저 연다)
	if kind == "eps_pdoor" or (kind == "eps_panel" and not floors.eps.pd_open):
		floors.eps.pdoor()
		return
	match kind:
		"sit":
			sit_down(_focus_machine())
		"machine":
			if (machines[_focus_machine()] as Machine).off:
				hud.toast_msg("점검 중인 기계예요. 다른 기계를 이용해 주세요", 3.0)
				Sfx.play("fail", -6.0)
				return
			var gk := crew.guest_at(_focus_machine())
			if gk >= 0:
				hud.toast_msg("%s이 하고 있어요. 비켜 달라고 말해 보세요 (Enter)" % crew.nm(gk) if not Save.mobile() else "%s이 하고 있어요" % crew.nm(gk), 3.0)
				Sfx.play("fail", -6.0)
				return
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
		"sw_ceil":
			_switch(0)
		"sw_spot":
			_switch(1)
		"sw_room":
			var on := not floors.room_light.visible
			floors.room_light.visible = on
			floors.lamp_mat.emission_enabled = on
			(floors.room_sw[0] as Node3D).rotation_degrees.x = 0.0 if on else 5.0
			Sfx.play("click")
		"ac":
			floors.ac_zone_set(0)
			_enter_inspect("ac")
		"ac2":
			floors.ac_zone_set(1)
			_enter_inspect("ac2")
		"ac3", "ac4", "ac5", "ac6":
			floors.ac_zone_set(AC_IDS.find(kind))
			_enter_inspect(kind)
		"sw_f2", "sw_play", "sw_dev", "sw_super", "sw_laundry", "sw_cart":
			var gid: String = kind.substr(3)
			if floors.lamp_toggle(gid) and floors.lamp_cut(gid):
				hud.toast_msg("스위치를 켰지만 차단기가 내려가 있어요", 1.6)
		"sw_f3":
			if floors.ctrl.toggle_lights() and not floors.eps.powered(6):
				hud.toast_msg("스위치를 켰지만 차단기가 내려가 있어요", 1.6)
		"cctv":
			_enter_inspect("cctv")
		"seat_a", "seat_b", "seat_c", "eps_panel", "bms", "hall_s0", "hall_s1", "hall_s2", "hall_s3", "section":
			_enter_inspect(kind)
			if kind == "bms":
				open_desk("bms")
		"desk":
			open_desk(id.substr(5))
		"bdoor":
			floors.open_door(id)
			floors.aud.hand_door(id)
		"shut":
			var did := id.substr(5)
			if floors.fire_open and did != "dev":
				hud.toast_msg("화재 경보가 울리는 동안에는 문이 닫히지 않아요", 2.5)
			elif not floors.door_clear(did, player.global_position):
				hud.toast_msg("문이 닫히는 자리에서 조금 비켜 주세요", 2.5)
			else:
				floors.close_door(did)
				floors.aud.hand_door(did)
		"eps_alarm":
			floors.eps.alarm_press()
		"eps_hydrant":
			floors.eps.hydrant()
		"eps_valve":
			floors.eps.valve()
		"fire_btn":
			floors.eps.alarm_press(false, int(id.split(":")[1]))
		"fire_cab":
			floors.fire.toggle_cab(int(id.split(":")[1]))
		"enter":
			Sfx.play("door")
			_go("shop_in")
		"fuse":
			floors.fuse_toggle()
		"f3_up":
			floors.ctrl.door_go("a")
			get_tree().create_timer(0.6).timeout.connect(_go.bind("f3"))
		"f3_down":
			floors.ctrl.door_go("b")
			get_tree().create_timer(0.6).timeout.connect(_go.bind("f2_3"))
		"frame":
			_frame_next()
		"eps":
			if Save.is_admin() or together.has_pass() or floors.unlocked("eps"):
				var again := floors.unlocked("eps") and not Save.is_admin()
				floors.eps_open()
				hud.toast_msg("EPS실 문을 다시 열었어요" if again else ("운영진 계정이라 EPS실 문이 열렸어요" if Save.is_admin() else _pass_why() + " EPS실 문이 열렸어요"), 3.0)
			else:
				Sfx.play("click")
				hud.toast_msg("잠겨 있어요. 운영진 계정만 들어갈 수 있어요")
		"eggbook":
			_enter_inspect("eggbook")
		"changer":
			Sfx.play("click")
			_pause("changer")
		"aud_in":
			Sfx.play("door")
			warp(Aud.IN, 0.0)
		"aud_out":
			Sfx.play("door")
			warp(Aud.OUT, 0.0)
		"exit":
			# 1.13: everyone may go out (the 포장마차 and the drinks machine are out there)
			var out := "밖은 늦은 밤이에요"
			if floors.phase == "dawn":
				out = "벌써 새벽이에요"
			elif floors.phase == "day":
				out = "밖은 환한 낮이에요"
			elif floors.phase == "dusk":
				out = "밖에 해가 지고 있어요"
			var wo := str(Wx.T[floors.weather].o)
			if wo != "":
				out = wo
			Sfx.play("door")
			hud.toast_msg(out + ". 포장마차와 자판기에서 사 먹을 수 있어요", 3.0)
			_go("street")
		"board", "ltdboard", "ltdshelf", "keys":
			_enter_inspect(kind)
		"myroom", "myroom_bed":
			_enter_inspect("room")
		"room_door":
			floors.open_door("room")
		"card":
			Sfx.play("rustle", -6.0)
			_show_card()
		"capsule":
			_capsule()
		"cap":
			_capsule(floors.up.caps[_focus_machine()])
		"booth":
			arcade.booth_use()
		"prize", "vend", "cart", "noodle", "svend", "su_snack", "su_fridge", "su_case", "su_ramen", "su_ice", "todo":
			Sfx.play("click" if kind != "todo" else "rustle")
			_pause(kind)
		"lw_wash":
			if floors.laundry_wash():
				Sfx.play("door", -6.0, 0.8)
				hud.toast_msg("빨래가 돌아가기 시작했어요", 2.5)
			else:
				hud.toast_msg("벌써 돌아가고 있어요", 1.6)
		"punch", "rhythm":
			_enter_inspect(kind)
		"water":
			arcade.water()
		"ev":
			floors.lift.press(id)
		"tel":
			tel.use(_focus_machine())
		"wxctl", "hvac", "ops":
			Sfx.play("click")
			_pause(kind)
		"pa":
			Sfx.play("click")
			_pause("pa")
		"radio":
			comms.take_toggle()
		"sofa":
			_enter_inspect("sofa")
			hud.toast_msg("소파에 앉았어요. 창밖을 보며 쉬어 가요", 3.0)
		"badges", "figures":
			_enter_inspect(kind)
		"locker":
			arcade.locker(_focus_machine())
		"locker_door":
			floors.open_door("locker_door")
		"staff", "dev":
			if not _gate(kind) and not floors.unlocked(kind):
				_locked(kind)
			else:
				floors.open_door(kind)
		"down":
			if not _gate(kind):
				_locked(kind)
			else:
				_go("b1")
		"up":
			if not _gate(kind):
				_locked(kind)
			elif floors.is_open("up"):
				_go("f2")
			else:
				floors.open_door("up")
				get_tree().create_timer(0.6).timeout.connect(_go.bind("f2"))
		"f2_down":
			_go("corridor_up")
		"b1_up":
			_go("corridor_down")
		"monitor":
			Sfx.play("click")
			_pause("devnote")
		"note":
			Sfx.play("rustle", -6.0)
			_pause("note")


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
	if machine.off:
		machine.say("점검 중이에요. 다른 기계를 이용해 주세요", 3.0)
		Sfx.play("fail", -6.0)
		return
	if not together.may_play(machine):
		return
	if machine.bin.size() > 0:
		_take(false)
	machine.practice = bool(Save.data.practice)
	if machine.practice:
		machine.start_play(false)
		Sfx.play("coin", -4.0, 1.2)
		if view == "prize":
			_set_view(play_view)
		return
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
	var ids := machine.return_prizes() if machine.practice else machine.take_prizes()
	if ids.is_empty():
		return
	Sfx.play("take")
	prize_shown = false
	prize_t = 0.0
	var where := "2층 선반에" if Plush.LIMITED.has(machine.pset()) else ("에그 도감에" if machine.pset() == "eggs" else "선반에")
	machine.say("연습 판이라 기계에 다시 넣었어요" if machine.practice else where + " 올려 두었어요", 3.5)
	if mode == "walk":
		hud.toast_msg("연습 판이라 기계에 다시 넣었어요" if machine.practice else "인형을 " + where + " 올려 두었어요")
	if go_back and mode == "machine" and view == "prize":
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			if mode == "machine" and view == "prize":
				_set_view(play_view))


func _turn(d: int) -> void:
	if mode == "inspect" and inspect == "eggbook":
		eggbook.turn(d)
		Sfx.play("rustle", -8.0, 1.6)
		cursor = clampi(cursor, 0, maxi(0, eggbook.items.size() - 1))
		_place_mark()


# --- looking closely: a cursor over the shelf / 도감, and the close-up viewer ---------------

func _items() -> Array:
	if mode != "inspect":
		return []
	match inspect:
		"shelf":
			return shelf.items
		"ltdshelf":
			return floors.ltd_items
		"eggbook":
			return eggbook.items
		"keys":
			return floors.keys_items
		"badges":
			return floors.up.badge_items
		"figures":
			return floors.up.fig_items
		"room":
			return floors.room_items
	return []


func _place_mark() -> void:
	var items := _items()
	if items.is_empty() or mode != "inspect":
		cursor_mark.visible = false
		return
	cursor = clampi(cursor, 0, items.size() - 1)
	cursor_mark.global_position = (items[cursor][1] as Vector3) + Vector3(0, 0.11 if inspect != "eggbook" else 0.064, 0)
	cursor_mark.font_size = 64 if inspect != "eggbook" else 44
	cursor_mark.visible = true


## Moves the cursor to the nearest plush on screen in the direction (dx, dy).
func _nav(dx: int, dy: int) -> void:
	var items := _items()
	if items.is_empty():
		return
	cursor = clampi(cursor, 0, items.size() - 1)
	var cur := cam.unproject_position(items[cursor][1])
	var dir := Vector2(dx, dy)
	var best := -1
	var bd := INF
	for i in items.size():
		if i == cursor:
			continue
		var v := cam.unproject_position(items[i][1]) - cur
		var along := v.dot(dir)
		if along <= 6.0:
			continue
		var score := along + absf(v.dot(Vector2(-dir.y, dir.x))) * 2.5
		if score < bd:
			bd = score
			best = i
	if best >= 0:
		cursor = best
	elif inspect == "eggbook" and dx != 0:
		var row := int(cursor / float(EggBook.COLS))
		eggbook.turn(dx)
		Sfx.play("rustle", -8.0, 1.6)
		cursor = clampi(row * EggBook.COLS + (0 if dx > 0 else EggBook.COLS - 1), 0, maxi(0, eggbook.items.size() - 1))
	Sfx.play("tick", -14.0, 1.3)
	_place_mark()


func _tap_item(pos: Vector2) -> void:
	var items := _items()
	var best := -1
	var bd := 70.0 * get_viewport().get_visible_rect().size.y / 1080.0
	for i in items.size():
		var p: Vector3 = items[i][1]
		if cam.is_position_behind(p):
			continue
		var d := cam.unproject_position(p).distance_to(pos)
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		cursor = best
		_place_mark()
		_detail()


func _detail() -> void:
	var items := _items()
	if items.is_empty():
		return
	cursor = clampi(cursor, 0, items.size() - 1)
	if inspect == "room":
		_pick_open("room", (items[cursor][0] as Dictionary).get("id", ""))
		return
	_card("detail")
	if inspect == "eggbook":
		_detail_list = Plush.in_set("eggs")
		_detail_i = eggbook.page * EggBook.PER + cursor
	else:
		_detail_list = items.map(func(x: Array) -> Dictionary: return x[0])
		_detail_i = cursor
	_show_detail()


func _show_detail() -> void:
	var t: Dictionary = _detail_list[_detail_i]
	var acts: Array = [["선물 코드 만들기", "admin_gift"]] if Save.is_admin() else []
	hud.viewer.show_plush(t, int(Save.data.owned.get(t.id, 0)), str(Save.data.first.get(t.id, "")), _detail_i, _detail_list.size(), "운영진" if Save.is_admin() else "", acts)
	Sfx.play("click")


func _detail_step(d: int) -> void:
	if _pick != "":
		_pick_step(d)
		return
	if _detail_list.is_empty():
		return
	_detail_i = posmod(_detail_i + d, _detail_list.size())
	if mode != "inspect":
		_show_detail()
		return
	if inspect == "eggbook":
		var pg := int(_detail_i / float(EggBook.PER))
		if pg != eggbook.page:
			eggbook.page = pg
			eggbook.refresh()
		cursor = _detail_i % EggBook.PER
	else:
		cursor = _detail_i
	_place_mark()
	_show_detail()


# --- picking one of your plushes: for a place in 내 방, or to give away --------------------

var _pick := ""
var _pick_sets: Array = []
var _pick_si := 0
var _pick_i := 0


## Sets you have plushes in, each with the plushes (only spares when giving).
func _pick_lists(what: String) -> Array:
	var out: Array = []
	var big: Array = Save.data.get("big", [])
	for s in Plush.SETS:
		var l: Array = []
		if what == "big" and s in ["keys", "badges", "figures", "eggs"]:
			continue
		for t in Plush.in_set(s):
			var n := int(Save.data.owned.get(t.id, 0))
			if n >= (2 if what == "gift" else 1) and not (what == "big" and big.has(t.id)):
				l.append(t)
		if not l.is_empty():
			out.append([s, l])
	return out


func _pick_open(what: String, current := "") -> void:
	_pick_sets = _pick_lists(what)
	if _pick_sets.is_empty():
		hud.toast_msg(str({"gift": "겹친 인형이 없어요. 같은 인형을 두 개 넘게 모으면 선물할 수 있어요", "big": "큰 인형으로 받을 수 있는 인형이 없어요"}.get(what, "아직 놓을 인형이 없어요")), 3.5)
		return
	_pick = what
	_pick_si = 0
	_pick_i = 0
	for si in _pick_sets.size():
		for i in (_pick_sets[si][1] as Array).size():
			if _pick_sets[si][1][i].id == current:
				_pick_si = si
				_pick_i = i
	_pick_show()


func _pick_show() -> void:
	var l: Array = _pick_sets[_pick_si][1]
	var t: Dictionary = l[_pick_i]
	var acts: Array = [["이 인형 선물하기", "give"]]
	var head := "선물할 인형 고르기 · ↑↓ 묶음 %d / %d" % [_pick_si + 1, _pick_sets.size()]
	if _pick == "room":
		acts = [["여기에 놓기", "place"], ["비우기", "clear"]]
		head = "내 방에 놓을 인형 · ↑↓ 묶음 %d / %d" % [_pick_si + 1, _pick_sets.size()]
	elif _pick == "big":
		acts = [["큰 인형으로 받기 · 겹친 인형 %d개" % Arcade.BIG_COST, "big"]]
		head = "큰 인형으로 받을 인형 · ↑↓ 묶음 %d / %d" % [_pick_si + 1, _pick_sets.size()]
	if Save.mobile():
		head = head.split(" · ")[0]
		acts.append(["다른 묶음", "nextset"])
	hud.viewer.show_plush(t, int(Save.data.owned.get(t.id, 0)), str(Save.data.first.get(t.id, "")), _pick_i, l.size(), head, acts)


func _pick_step(d: int) -> void:
	var l: Array = _pick_sets[_pick_si][1]
	_pick_i = posmod(_pick_i + d, l.size())
	_pick_show()


func _pick_set_step(d: int) -> void:
	if _pick == "":
		return
	_pick_si = posmod(_pick_si + d, _pick_sets.size())
	_pick_i = 0
	_pick_show()


func _pick_action(a: String) -> void:
	if a == "admin_gift":
		var at: Dictionary = _detail_list[_detail_i]
		var ac := Save.gift_code_admin(at.id)
		if ac != "":
			DisplayServer.clipboard_set(ac)
			Sfx.play("chime")
			hud.toast_msg("%s 선물 코드를 복사했어요 (운영진 · 횟수 제한 없음)" % str(at.name), 3.5)
		return
	var t: Dictionary = _pick_sets[_pick_si][1][_pick_i]
	match a:
		"nextset":
			_pick_set_step(1)
		"big":
			_pick = ""
			hud.viewer.close()
			arcade.make_big(t)
			return
		"place":
			Save.data.room[str(cursor)] = t.id
			Save.save()
			_pick = ""
			hud.viewer.close()
			floors.refresh()
			Sfx.play("rustle")
			hud.toast_msg("%s 내 방에 놓았어요" % _josa(t.name), 2.5)
			_card("room")
		"clear":
			Save.data.room.erase(str(cursor))
			Save.save()
			_pick = ""
			hud.viewer.close()
			floors.refresh()
			Sfx.play("take")
		"give":
			var code := Save.gift_code(t.id)
			_pick = ""
			hud.viewer.close()
			if code == "":
				return
			DisplayServer.clipboard_set(code)
			Sfx.play("chime")
			_card("gift")
			hud.page_note = "%s 선물 코드를 복사했어요. 메신저나 메모에 붙여 넣어 친구에게 보내 주세요. (내 기록에서 하나 빠졌어요)" % str(t.name)
			_pause("gift")
	_place_mark()


func _viewer_closed() -> void:
	_pick = ""
	if get_tree().paused and not hud.menu.visible and not hud.paper.visible and not hud.ending.visible:
		hud.show_menu("gift")
	elif mode == "walk" and not testing and not touch_mode and not hud.menu_open():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- 캡슐 뽑기 ------------------------------------------------------------------------------

func _capsule(cp: Capsule = null) -> void:
	if cp == null:
		cp = floors.capsule
	if cp.busy:
		return
	if not Save.pay(cp.price):
		Sfx.play("fail")
		hud.toast_msg("캡슐 뽑기는 코인 %d개가 필요해요" % cp.price, 3.0)
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var t := Plush.pick_fresh(rng, cp.series, Save.data.owned, 0.6)
	var first := int(Save.data.owned.get(t.id, 0)) == 0
	await cp.play()
	var done := Save.add_item(t.id)
	Sfx.play("win")
	_detail_list = Plush.in_set(cp.series)
	_detail_i = _detail_list.find(t)
	if not testing and not touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.viewer.show_plush(t, int(Save.data.owned.get(t.id, 0)), str(Save.data.first.get(t.id, "")), _detail_list.find(t), _detail_list.size(), "캡슐에서 나왔어요!" + ((" 처음 보는 %s예요" % cp.title) if first else ""))
	_card("capsule")
	if first:
		_card("new_kind")
	_after_gain(done)


# --- 도장 카드, 도감 보상, 엔딩 ------------------------------------------------------------

func _show_card() -> void:
	get_tree().paused = true
	if not testing and not touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide_menu()
	hud.paper.show_card(Save.card(), int(Save.data.cards))


## 오늘의 할 일 (1.14.0): 끝난 일과 코인을 알려 준다.
func _todo(kind: String, n := 1) -> void:
	var r := Save.todo_event(kind, n)
	var dn: Array = r.done
	for i in dn.size():
		var msg := "오늘의 할 일 끝! %s · 코인 %d개" % [dn[i], Save.TODO_GIFT]
		get_tree().create_timer(2.0 + i * 2.6, true).timeout.connect(func() -> void:
			Sfx.play("stamp")
			hud.toast_msg(msg, 2.8))
	if bool(r.all):
		get_tree().create_timer(2.2 + dn.size() * 2.6, true).timeout.connect(func() -> void:
			Sfx.play("chime")
			hud.toast_msg("오늘의 할 일을 다 했어요! 코인 %d개를 더 드려요" % Save.TODO_ALL, 4.0))
	if dn.size() > 0:
		floors.refresh_todo()


## Counts something for the 도장 카드 and shows any stamp it earned.
func _card(kind: String, n := 1, value := -1) -> void:
	_todo(kind, n)
	var r := Save.card_event(kind, n, value)
	var st: Array = r.stamped
	for i in st.size():
		var msg := "도장 쾅! " + str(st[i])
		get_tree().create_timer(1.2 + i * 2.2, true).timeout.connect(func() -> void:
			Sfx.play("stamp")
			hud.toast_msg(msg, 2.6))
	if bool(r.full):
		get_tree().create_timer(1.4 + st.size() * 2.2, true).timeout.connect(func() -> void:
			Sfx.play("chime")
			hud.toast_msg("도장 카드를 다 채웠어요! 코인 %d개를 드려요. 새 카드가 나왔어요" % Save.CARD_GIFT, 5.0))


## After any new plush: set gift, doors that opened, 도감 milestones, and the ending.
func _after_gain(done: String, delay := 4.0) -> void:
	var msgs: Array = []
	if done != "":
		msgs.append("%s 다 모았어요! 선물로 코인 %d개를 드려요" % [_josa(Plush.SETS[done]), Save.SET_BONUS])
	for g in Save.new_gates():
		msgs.append(GATE_MSG[g] % int(Save.GATES[g]))
	for m in Save.new_miles():
		msgs.append(MILE_MSG % [int(m[0]), int(m[1])])
	if Save.just_completed():
		# the ending says it all; the coins above were still given
		get_tree().create_timer(delay + 0.5, true).timeout.connect(_ending)
		return
	for i in msgs.size():
		var msg: String = msgs[i]
		get_tree().create_timer(delay + i * 4.0, true).timeout.connect(func() -> void:
			Sfx.play("chime")
			hud.toast_msg(msg, 4.5))


func _ending() -> void:
	if hud.menu_open():
		hud.hide_menu()
		hud.viewer.visible = false
		hud.paper.visible = false
	get_tree().paused = true
	Sfx.play("win")
	hud.show_ending([
		["골목 뽑기방", 88],
		["모든 인형 %d종을 다 모았어요" % Save.total(), 44],
		["늦은 밤 골목을 지켜 줘서 고마워요", 33],
		["제작  은율   ·   QA  지우 / 한나   ·   투자  TDS / YDS", 33],
		["선물로 코인 %d개와 도감 완성 트로피를 드려요. 트로피는 1층 선반 위에 있어요" % Save.ENDING_GIFT, 22],
	])


# --- behind the STAFF door ----------------------------------------------------------------

## 화재 발신기: 빨간 시스템 경고를 띄우고 모든 문을 연다. 복구하면 다시 닫는다.
func _on_pulled(on: bool, _at: int, remote: bool) -> void:
	floors.fire_doors(on)
	if hud == null:
		return
	if on:
		hud.alert.show_it(true, "[시스템] 원격으로 경보를 울렸어요" if remote else "[시스템] 발신기를 눌렀어요", "알림과 스프링클러가 작동돼요", "모든 문이 열렸어요. 한 번 더 누르면 복구돼요")
	else:
		hud.alert.show_it(false, "[시스템] 발신기를 복구했어요", "알림과 스프링클러가 멈췄어요", "열렸던 문은 곧 닫혀요", 4.5)


## 도감으로 여는 문: 같이 놀기의 반장 · 권한 받은 사람은 그냥 지나간다.
func _gate(g: String) -> bool:
	return may_open(g) or (floors.fire_open and g != "dev")


## 경보가 울려서 열려 있는 것 말고, 원래 열 수 있는 문인지.
func may_open(g: String) -> bool:
	if g == "eps":
		return Save.is_admin() or together.has_pass()
	return Save.GATES.has(g) and (Save.gate_open(g) or together.has_pass())


func _pass_why() -> String:
	return "반장이라" if together.is_leader() else "반장에게 권한을 받아서"


func _locked(g: String) -> void:
	Sfx.play("lock")
	hud.toast_msg(LOCKED_MSG[g] % [int(Save.GATES[g]), Save.kinds()], 3.5)


func _spot(dest: String) -> Array:
	match dest:
		"f2":
			var p := Floors.O2 + Vector3(1.3, 0, 0.2)
			var t: Vector3 = (machines[4] as Node3D).global_position
			return [p, atan2(-(t.x - p.x), -(t.z - p.z))]
		"corridor_up":
			return [Vector3(-0.45, 0, -1.5), PI]
		"f3":
			var p3 := ControlRoom.O3 + Vector3(-3.0, 0, 2.7)
			var t3 := ControlRoom.O3 + Vector3(0, 0, -3.1)
			return [p3, atan2(-(t3.x - p3.x), -(t3.z - p3.z))]
		"street":
			return [Vector3(1.9, 0.0, 5.25), PI]
		"shop_in":
			return [Vector3(1.9, 0.0, 3.75), 0.0]
		"f2_3":
			return [Floors.O2 + Vector3(1.9, 0, 0.35), PI / 2.0]
		"corridor_down":
			return [Vector3(-2.2, 0, -1.55), PI]
		"b1":
			return [Floors.OB + Vector3(1.9, 0, 0.4), PI / 2.0]
	return [START_POS, 0.0]


## Stairs: a short fade, and you are on the other floor.
func _go(dest: String) -> void:
	if _moving or mode != "walk":
		return
	_moving = true
	Sfx.play("steps")
	await hud.fade_to(1.0, 0.35).finished
	seat = -1
	var sp := _spot(dest)
	player.global_position = sp[0]
	yaw = float(sp[1])
	pitch = -0.05
	cam_k = 1.0
	cam.global_transform = _eye_xf()
	await get_tree().create_timer(0.2).timeout
	hud.fade_to(0.0, 0.4)
	_moving = false


func _area_changed() -> void:
	var nm: String = AREA_NAME.get(area, "") if area != "wc" else "%s 화장실" % Restroom.FLOORS[maxi(0, Restroom.floor_at(player.global_position))]
	if mode != "machine":
		hud.menu_sub.text = "골목 뽑기방" + ((" · " + nm) if nm != "" else "")
	_outdoors(float(OUT_DB.get(area, -80.0)))
	floors.ctrl.set_active(area == "f3")
	if floors.aud != null:
		floors.aud.show_in(area == "aud")
	if area == "street":
		_todo("street")
	if area == "super" or area == "bakery" or area == "noodle":
		floors.super_bell()
	if area == "dev" and not bool(Save.data.dev):
		Save.data.dev = true
		Save.give_coins(Save.DEV_GIFT)
		Sfx.play("chime")
		hud.toast_msg("개발자 방을 찾았어요! 선물로 코인 %d개를 드려요" % Save.DEV_GIFT, 5.0)
	elif area != "shop" and nm != "":
		hud.toast_msg(nm, 2.0)


# --- coin changer: receipt ----------------------------------------------------------------

func _receipt() -> void:
	var d: Dictionary = Save.data
	var t := Time.get_datetime_dict_from_system()
	var plays := int(d.plays)
	var wins := int(d.wins)
	var rows: Array = ["골목 뽑기방", "내 기록 영수증", "%04d.%02d.%02d  %02d:%02d" % [t.year, t.month, t.day, t.hour, t.minute], "-"]
	rows.append(["해 본 횟수", "%d번" % plays])
	rows.append(["뽑은 인형", "%d개" % wins])
	rows.append(["성공률", "%d%%" % (mini(100, roundi(wins * 100.0 / plays)) if plays > 0 else 0)])
	rows.append(["가장 길게 연속으로", "%d번" % int(d.best)])
	rows.append(["가게에 온 날", "%d일" % int(d.days)])
	rows.append("-")
	for m in machines:
		var mc: Machine = m
		var st: Array = d.stats.get(mc.pset(), [0, 0])
		rows.append(["%d번 %s" % [int(mc.th.no), str(mc.th.title)], "%d판 · %d개" % [int(st[0]), int(st[1])]])
	var top_id := ""
	var top_n := 0
	for k in d.owned:
		if int(d.owned[k]) > top_n:
			top_n = int(d.owned[k])
			top_id = k
	rows.append("-")
	if top_id != "":
		rows.append(["제일 많이 뽑은 인형", "%s %d개" % [Plush.by_id(top_id).name, top_n]])
	rows.append(["도감", "%d / %d종" % [Save.kinds(), Plush.TYPES.size()]])
	rows.append(["코인", "%d개" % int(d.coins)])
	rows.append("-")
	rows.append("또 오세요!")
	hud.hide_menu()
	Sfx.play("print")
	hud.paper.show_slip(rows)


func _toggle_view() -> void:
	if view == "prize":
		_set_view(play_view)
		return
	var nv: String = PLAY_VIEWS[(PLAY_VIEWS.find(view) + 1) % PLAY_VIEWS.size()]
	_set_view(nv)
	hud.toast_msg(VIEW_NAMES[nv], 1.2)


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


## 내 방 frame: E steps through your photos, newest first, then back to the print.
func _frame_cfg() -> String:
	return "user://frame_test.cfg" if testing else "user://frame.cfg"


func _frame_next() -> void:
	var list := _photo_list(40)
	if list.is_empty():
		hud.toast_msg("아직 찍은 사진이 없어요. %s 사진을 찍으면 여기에 걸 수 있어요" % ("오른쪽 위 [사진]으로" if Save.mobile() else "P를 눌러"), 4.0)
		return
	var cf := ConfigFile.new()
	cf.load(_frame_cfg())
	var i := list.find(str(cf.get_value("frame", "photo", "")))
	var nxt := "" if i == list.size() - 1 else str(list[i + 1])
	cf.set_value("frame", "photo", nxt)
	cf.save(_frame_cfg())
	floors.show_room_photo(nxt)
	Sfx.play("rustle", -6.0)
	hud.toast_msg("액자에 원래 그림을 걸었어요" if nxt == "" else "액자에 사진을 걸었어요 (%d / %d)" % [i + 2, list.size()], 2.5)


func _frame_load() -> void:
	if testing:
		return
	var cf := ConfigFile.new()
	if cf.load(_frame_cfg()) == OK:
		floors.show_room_photo(str(cf.get_value("frame", "photo", "")))


## 선물함: a coin code or a plush code, typed or pasted.
func _redeem(code: String, from: String) -> void:
	if Save.owner_code(code):
		Sfx.play("win")
		hud.page_note = "코인이 무한으로 바뀌고 전체 도감(인형 · 운영진 · 음식)이 모두 채워졌어요."
		hud.toast_msg("코인 무한 · 전체 도감 모두 채움", 3.5)
		hud.show_menu("giftbox", "", from)
		return
	var cg := Save.parse_coin_gift(code)
	if cg.has("used"):
		hud.page_note = "이미 받은 선물이에요."
		hud.show_menu("giftbox", "", from)
		return
	if cg.has("coins"):
		if not Save.take_coin_gift(cg):
			hud.page_note = "코인은 %d개까지만 모여요. 코인을 조금 쓰고 다시 받아 주세요." % Save.COIN_CAP
			hud.show_menu("giftbox", "", from)
			return
		Sfx.play("coin")
		hud.page_note = "선물로 코인 %d개를 받았어요." % int(cg.coins)
		hud.toast_msg("선물로 코인 %d개를 받았어요" % int(cg.coins), 3.5)
		hud.show_menu("giftbox", "", from)
		_card("gift")
		return
	var g := Save.parse_gift(code)
	if g.is_empty():
		hud.page_note = "선물 코드를 읽지 못했어요. 코드를 처음부터 끝까지 넣었는지 확인해 주세요."
		hud.show_menu("giftbox", "", from)
	elif g.has("used"):
		hud.page_note = "이미 받은 선물이에요."
		hud.show_menu("giftbox", "", from)
	else:
		var sg := Plush.is_staff(str(g.id))
		var gt := Plush.staff_by(g.id) if sg else Plush.by_id(g.id)
		var first := int(Save.data.owned.get(gt.id, 0)) == 0
		var done := Save.take_gift(g)
		hud.hide_menu()
		Sfx.play("win")
		_detail_list = [gt]
		_detail_i = 0
		if sg:
			hud.viewer.show_plush(gt, int(Save.data.staff_got.get(gt.id, 0)), "", 0, 1, "운영진 인형을 선물로 받았어요! 도감 운영진 묶음에 들어갔고, 내 캐릭터로도 쓸 수 있어요")
		else:
			hud.viewer.show_plush(gt, int(Save.data.owned.get(gt.id, 0)), str(Save.data.first.get(gt.id, "")), 0, 1, "선물로 받았어요!" + (" 처음 보는 인형이에요" if first else ""))
		_card("gift")
		if first and not sg:
			_card("new_kind")
		_after_gain(done, 1.0)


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
		_card("photo")
	else:
		hud.toast_msg("사진을 저장하지 못했어요", 3.0)
	_shooting = false


# --- 운영진 태블릿 (1.19.0) -----------------------------------------------------------------

## 태블릿에서 켜고 끄는 조명: [id, 이름, EPS실 차단기 번호(없으면 -1)]
const LAMPS := [["ceil", "1층 천장 등", 1], ["spot", "1층 스포트 조명", 2], ["hall", "직원 통로", 8], ["room", "내 방", -1], ["super", "골목 슈퍼", -1],
	["laundry", "골목 세탁소", -1], ["cart", "포장마차", -1], ["street", "골목 가로등", -1], ["wc:0", "1층 화장실", -1],
	["f2", "2층 홀 · 쉼터", 4], ["play", "2층 놀이방", 4], ["wc:1", "2층 화장실", -1], ["f3", "3층 상황실", 6], ["wc:2", "3층 화장실", -1],
	["b1", "지하 창고 · 계단", 9], ["eps", "EPS실", -1], ["wc:3", "지하 화장실", -1], ["dev", "창고 안쪽 방", -1]]
var tablet_test := false


func may_tablet() -> bool:
	return Save.is_admin() or (testing and tablet_test)


## 1.23.1: 상황실 책상의 컴퓨터 (태블릿 화면 가운데 그 책상이 맡은 것만, 누구나)
func open_desk(job: String) -> void:
	if not Tablet.DESKS.has(job):
		return
	Sfx.play("click")
	hud.tablet.desk = job
	_pause("desk")


## 앉으면 E로 그 자리의 컴퓨터를 연다
const SEAT_DESK := {"seat_a": "guest", "seat_b": "staff", "seat_c": "pa"}


func open_tablet() -> void:
	if not may_tablet():
		hud.toast_msg("운영진 태블릿은 운영진 계정으로 로그인해야 열려요", 3.0)
		return
	if mode != "walk" or _moving or hud.menu_open():
		return
	Sfx.play("click")
	_pause("tablet")


func lamp_on(id: String) -> bool:
	match id.get_slice(":", 0):
		"ceil":
			return lights[0]
		"spot":
			return lights[1]
		"room":
			return floors.room_light.visible
		"f3":
			return floors.ctrl.lights_on
		"wc":
			return int(floors.wc.rooms[int(id.substr(3)) * 2].get("lt", -1)) != 0
	return bool(floors._lamp(id).on)


## 이 자리를 비추는 전등 (없으면 "")
func lamp_here(p: Vector3) -> String:
	var f := Restroom.floor_at(p)
	if f >= 0:
		return "wc:%d" % f
	match floors.area_of(p):
		"shop":
			return "ceil"
		"corridor":
			return "hall"
		"super", "laundry", "street", "f3", "dev":
			return floors.area_of(p)
		"f2":
			return "play" if p.z < -2.9 else "f2"
		"b1":
			return "eps" if p.x - Floors.OB.x > 3.1 else "b1"
	return ""


## [[id, 이름, 켜짐, 차단기가 올라가 있는지]]
func lamp_list() -> Array:
	var out: Array = []
	for l: Array in LAMPS:
		if l[0] == "dev" and not bool(Save.data.dev):
			continue
		out.append([l[0], l[1], lamp_on(l[0]), int(l[2]) < 0 or floors.eps.powered(int(l[2]))])
	return out


func lamp_set(id: String, on: bool) -> void:
	if id == "all":
		for l: Array in LAMPS:
			lamp_set(l[0], on)
		return
	if lamp_on(id) == on:
		return
	match id.get_slice(":", 0):
		"ceil", "spot":
			var i := 0 if id == "ceil" else 1
			lights[i] = on
			_apply_light(i)
			(floors.sw_keys[i] as Node3D).rotation_degrees.x = 0.0 if on else 5.0
		"room":
			floors.room_light.visible = on
			floors.lamp_mat.emission_enabled = on
			(floors.room_sw[0] as Node3D).rotation_degrees.x = 0.0 if on else 5.0
		"f3":
			floors.ctrl.toggle_lights()
		"wc":
			var k := int(id.substr(3)) * 2
			for j in 2:
				floors.wc.rooms[k + j]["lt"] = -1 if on else 0
		_:
			floors.lamp_toggle(id)


## 뽑기 기계를 멈추거나 다시 켠다 (i -1: 모두). 같이 노는 방에서는 방 사람 모두에게.
func machine_off(i: int, off: bool) -> void:
	var mask := 0
	for k in machines.size():
		if (machines[k] as Machine).off if i >= 0 and k != i else off:
			mask |= 1 << k
	machines_mask(mask)
	Save.data["m_off"] = mask
	if not testing:
		Save.save()
	together.send_msg({"t": "mo", "m": mask})


func machines_mask(mask: int) -> void:
	for k in machines.size():
		var m: Machine = machines[k]
		var off := mask & (1 << k) != 0
		if m.off == off:
			continue
		m.set_off(off)
		if off and crew != null:
			crew.machine_stopped(k)


func machine_state(i: int) -> String:
	var m: Machine = machines[i]
	if m.off:
		return "중지됨 · 점검 중 표시"
	var g := crew.guest_at(i)
	if g >= 0:
		return "%s 하는 중" % _josa(crew.nm(g), "이", "가")
	var who := int(together.locks.get(i, 0)) if together.in_room() else 0
	if who != 0 and who != together.my_id:
		return "%s님이 하는 중" % together.who(who)
	return "비어 있음"


## 태블릿에서 고른 곳으로 바로 간다 (막힌 자리면 가장 가까운 빈 곳).
func warp(p: Vector3, yw: float) -> void:
	if _moving:
		return
	_unpause()
	_moving = true
	if flying:
		set_flying(false)
	stand_up()
	var to := Vector3(p.x, Annex.LOFT if Annex.is_up(p) else 0.0, p.z)
	if p.x > 140.0:
		to.y = Aud.ground(p)  # 1.23.1: 골목 문화회관 (운영진 길 찾기 밖)
	else:
		var G := crew._grid(crew.region_of(to))
		if crew._solid(G, to):
			var q := crew._world(G, crew._snap(G, crew._cell(G, to)))
			to = Vector3(q.x, to.y, q.z)
	Sfx.play("chime", -8.0, 1.5)
	await hud.fade_to(1.0, 0.22).finished
	player.global_position = to
	player.velocity = Vector3.ZERO
	yaw = yw
	pitch = -0.05
	cam_k = 1.0
	cam.global_transform = _eye_xf()
	await get_tree().create_timer(0.12).timeout
	hud.fade_to(0.0, 0.3)
	_moving = false


func _pause(page := "main") -> void:
	get_tree().paused = page != "tablet" and page != "desk"  # 태블릿 · 상황실 책상 컴퓨터를 보는 동안에는 가게가 계속 움직인다
	Sfx.stop_loops()
	joy_drag = false
	if hud.touch != null:
		hud.touch.reset()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if not testing and not touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.page_note = ""
	if page == "su_ice":
		floors.ice_lid(true)
	hud.show_menu(page, mode)


func _unpause() -> void:
	hud.hide_menu()
	hud.paper.visible = false
	floors.ice_lid(false)
	get_tree().paused = false
	if mode == "walk" and not testing and not touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if _loc_thread != null and _loc_thread.is_started():
		_loc_thread.wait_to_finish()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if cloud != null:
			cloud.flush_then(get_tree().quit)
		else:
			get_tree().quit()
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not machines.is_empty() and hud != null and not testing:
		if (mode == "walk" or (mode == "machine" and machine.state == Machine.S.PLAY)) and not hud.menu_open():
			_pause()


func _on_act(a: String) -> void:
	if a.begins_with("tg_"):
		together.act(a)
		return
	if a.begins_with("pa_") or a.begins_with("rd_") or a == "radio":
		comms.act(a)
		return
	if a.begins_with("coin_gift:"):
		var cn := int(a.substr(10))
		var code := Save.coin_gift_code(cn)
		if code == "":
			Sfx.play("fail")
			hud.page_note = "코인이 모자라요. 코인 %d개가 있어야 해요." % cn
		else:
			Sfx.play("coin")
			DisplayServer.clipboard_set(code)
			hud.page_note = "코드  %s\n복사해 두었어요. 친구가 선물함에 넣으면 코인 %d개를 받아요. 코드 하나는 한 번만 받을 수 있어요." % [code, cn]
		hud.show_menu("coin_gift", "", a)
		return
	if a.begins_with("buy:"):
		var item := a.substr(4)
		var price := int(Save.SHOP[item][2])
		var had := Save.owns(item)
		var err := Save.use_item(item)
		if err != "":
			Sfx.play("fail")
			hud.page_note = err + " (코인 %d개 필요)" % price
		else:
			Sfx.play("coin" if not had else "click")
			hud.page_note = ("%s 샀어요. 바로 쓰고 있어요" if not had else "%s 쓰고 있어요") % _josa("%s %s" % [Save.SHOP_KIND[Save.SHOP[item][0]], Save.SHOP[item][1]])
		hud.show_menu("shop", "", a)
		return
	if a.begins_with("drink:"):
		arcade.drink(int(a.substr(6)))
		return
	if a.begins_with("snack:"):
		arcade.snack(a.substr(6))
		return
	if a.begins_with("eat:"):
		_eat(a.substr(4))
		return
	if a.begins_with("treat:"):
		_eat(a.substr(6), true)
		return
	if a == "food_treat":
		hud.treat_all = not hud.treat_all
		hud.show_menu(hud.page, "", "food_treat")
		return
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
				hud.show_menu(hud.back_page())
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
		"records":
			hud.show_menu("records")
		"region+", "region-":
			var names: Array = [""]
			for r in Save.REGIONS:
				names.append(str(r[0]))
			var ri := names.find(str(Save.data.region))
			ri = posmod(ri + (1 if a.ends_with("+") else -1), names.size())
			Save.data.region = names[ri]
			Save.save()
			floors.live = false
			_set_board()
			_fetch_weather()
			hud.show_menu("settings", "", "region")
		"bgm+", "bgm-", "sfx+", "sfx-", "env+", "env-":
			var vn := a.left(-1)
			set_volume(vn, int(Save.data[vn]) + (5 if a.ends_with("+") else -5))
			hud.show_menu("settings", "", vn)
		"full+", "full-":
			Save.data.full = not bool(Save.data.full)
			Save.save()
			_apply_window()
			hud.show_menu("settings", "", "full")
		"quality+", "quality-":
			Save.data.q_user = true
			_step("quality", 1 if a.ends_with("+") else -1, 0, 2, true)
			_apply_settings()
			hud.show_menu("settings", "", "quality")
		"sens+", "sens-":
			_step("sens10", 1 if a.ends_with("+") else -1, 1, 10)
			hud.show_menu("settings", "", "sens")
		"settings_reset":
			Save.reset_settings()
			_apply_settings()
			_apply_window()
			Sfx.apply_sound()
			hud.page_note = "설정을 처음 상태로 되돌렸어요"
			hud.show_menu("settings", "", "settings_reset")
		"hourly":
			var got := Save.take_hourly()
			if got > 0:
				Sfx.play("coin")
				hud.toast_msg("시간 선물로 코인 %d개를 받았어요" % got, 3.0)
			else:
				hud.toast_msg("다음 시간 선물까지 %d분 남았어요" % maxi(1, ceili(Save.hour_left() / 60.0)), 3.0)
			hud.show_menu("changer", "", "hourly")
		"frame+", "frame-":
			_step("frame", 1 if a.ends_with("+") else -1, 0, 3, true)
			hud.show_menu("settings", "", "frame")
		"practice+", "practice-":
			Save.data.practice = not bool(Save.data.practice)
			Save.save()
			for m in machines:
				var mc: Machine = m
				if mc.state == Machine.S.IDLE:
					mc.practice = bool(Save.data.practice)
			hud.show_menu("settings", "", "practice")
		"detail":
			_detail()
		"exchange":
			if int(Save.dupes()[0]) <= 0:
				hud.toast_msg("겹친 인형이 없어요. 한 종류에 하나씩은 남겨 둬요", 3.0)
				return
			var ex := Save.exchange()
			Sfx.play("coin")
			var full := " (코인은 %d개까지 모여요)" % Save.COIN_CAP if int(ex[1]) < int(Save.dupes()[1]) else ""
			hud.toast_msg("겹친 인형 %d개를 코인 %d개로 바꿨어요" % [ex[0], ex[1]] + full, 4.0)
			hud.show_menu("changer")
			_card("exchange")
		"prize_new":
			arcade.prize_new()
		"prize_big":
			arcade.prize_big()
		"receipt":
			_receipt()
			_card("receipt")
		"card":
			_show_card()
		"shop":
			hud.page_note = ""
			hud.show_menu("shop")
		"ending":
			hud.hide_menu()
			_ending()
		"together":
			hud.page_note = ""
			hud.show_menu("together")
		"start_solo", "start_multi":
			Save.data["start_multi"] = a == "start_multi"
			Save.save()
			_unpause()
			_start_walk(a == "start_multi")
		"dex":
			hud.hide_menu()
			dex.open(true)
		"todo":
			hud.show_menu("todo")
		"my_look":
			hud.page_note = ""
			hud.looks_back = "main"
			hud.show_menu("tg_looks")
		"gift", "coin_gift", "giftbox":
			hud.page_note = ""
			hud.show_menu(a)
		"gift_redeem":
			_redeem(hud.gift_edit.text if hud.gift_edit != null and is_instance_valid(hud.gift_edit) else "", "gift_redeem")
		"gift_pick":
			hud.hide_menu()
			_pick_open("gift")
			if _pick == "":
				hud.show_menu("gift")
		"gift_take":
			_redeem(DisplayServer.clipboard_get(), "gift_take")
		"transfer":
			hud.page_note = ""
			hud.show_menu("transfer")
		"copy_code":
			var code := Save.export_code()
			DisplayServer.clipboard_set(code)
			hud.page_note = "코드를 복사했어요 (%d글자). 다른 기기에서 '복사한 코드로 가져오기'를 눌러 주세요." % code.length()
			hud.show_menu("transfer", "", "paste_code")
		"paste_code":
			var rec := Save.parse_code(DisplayServer.clipboard_get())
			if rec.is_empty():
				hud.page_note = "코드를 읽지 못했어요. 코드를 처음부터 끝까지 복사했는지 확인해 주세요."
				hud.show_menu("transfer", "", "paste_code")
			else:
				hud.pending = rec
				var kinds := 0
				var dolls := 0
				for k in rec.owned:
					if int(rec.owned[k]) > 0:
						kinds += 1
						dolls += int(rec.owned[k])
				hud.page_note = "가져올 기록: 도감 %d종 · 인형 %d개 · 코인 %d개\n\n지금 이 기기의 기록은 지워지고 가져온 기록으로 바뀌어요. 되돌릴 수 없어요." % [kinds, dolls, int(rec.coins)]
				hud.show_menu("transfer_check")
		"import_yes":
			Save.apply_record(hud.pending)
			hud.pending = {}
			Save.new_gates()
			for m in machines:
				var mc2: Machine = m
				mc2.set_lamps(Save.miss(mc2.pset()))
				mc2.practice = false
			_unpause()
			Sfx.play("chime")
			hud.toast_msg("기록을 가져왔어요. 도감 %d종이에요" % Save.kinds(), 4.0)
		"help":
			hud.show_menu("help")
		"tag_page":
			hud.show_menu("tag")
		"web_look+", "web_look-":
			Save.data.web_look = not Mind.wanted()
			Save.save()
			hud.show_menu("settings", "", "web_look")
		"album":
			hud.show_album(_photo_list(), _photo_where())
		"photos_open":
			OS.shell_open(_photo_dir())
		"photo":
			if not hud.menu_open():
				_photo()
		"desk":
			if not hud.menu_open():
				open_desk(SEAT_DESK.get(inspect, ""))
		"bm_open":
			if not hud.menu_open():
				floors.ctrl.bms_press("open")
		"update":
			OS.shell_open(update_page)
		"account":
			hud.hide_menu()
			if str(Save.data.account) != "" and not Save.agreed():
				hud.show_consent("menu")
			else:
				hud.show_login("menu")
		"update_page":
			hud.page_note = ""
			hud.show_menu("update")
		"update_go":
			hud.page_note = ""
			updater.start()
			hud.show_menu("update")
		"update_cancel":
			updater.cancel()
			hud.show_menu("update")
		"update_apply":
			_update_apply()
		"reset":
			hud.show_menu("reset")
		"reset_yes":
			Save.reset()
			for m in machines:
				(m as Machine).set_lamps(0)
			_unpause()
			hud.toast_msg("기록을 지웠어요")
		"quit":
			cloud.flush_then(get_tree().quit)


# --- machine events ----------------------------------------------------------------

## The light switch by the door: 0 = 천장 등 (pendants and their lamps), 1 = 스포트 조명.
func _switch(i: int) -> void:
	lights[i] = not lights[i]
	var on: bool = lights[i]
	Sfx.play("click")
	_apply_light(i)
	(floors.sw_keys[i] as Node3D).rotation_degrees.x = 0.0 if on else 5.0
	var s := ("천장 등을 " if i == 0 else "스포트 조명을 ") + ("켰어요" if on else "껐어요")
	if on and not floors.eps.powered(i + 1):
		s = "스위치를 켰지만 차단기가 내려가 있어요"
	hud.toast_msg(s, 1.6)


## 1층 lights are on when their switch is on and their breaker in EPS실 is up.
func _apply_light(i: int) -> void:
	if i < 0 or i > 1:
		return
	var on: bool = lights[i] and floors.eps.powered(i + 1)
	var m: StandardMaterial3D = ceil_glow if i == 0 else floors.spot_glow
	m.emission_energy_multiplier = (2.4 if i == 0 else 2.0) if on else 0.0
	m.albedo_color = (Color("#f4f7ff") if i == 0 else Color("#fff2dc")) if on else Color("#5d6066")
	for om in (ceil_omni if i == 0 else spot_omni):
		(om as OmniLight3D).visible = on


## Where a left click or a finger went down on the screen; Vector2.INF for anything else.
func _tap_at(e: InputEvent) -> Vector2:
	if e is InputEventMouseButton and not touch_mode and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		return (e as InputEventMouseButton).position
	if e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed:
		return (e as InputEventScreenTouch).position
	return Vector2.INF


## Keys while looking at the air conditioner's controller.
func _ac_key(e: InputEvent) -> bool:
	for p in [["use", "power"], ["m_fwd", "up"], ["m_back", "down"], ["m_left", "mode-"], ["m_right", "mode+"], ["view", "fan"], ["drop", "swing"], ["page_prev", "swing"], ["take", "timer"], ["page_next", "timer"]]:
		if e.is_action_pressed(p[0]):
			floors.ac_press(p[1])
			return true
	return false


## 골목 포장마차 · 가게 앞 자판기 (1.13.0), 골목 슈퍼 (1.14.0): 코인을 내고 먹으면 음식 도감에 들어간다.
## treat: 같이 놀기 방 사람 모두에게 하나씩 (한턱 쏘기) — 값은 사람 수만큼.
func _eat(id: String, treat := false) -> void:
	var t := Food.by_id(id)
	if t.is_empty():
		return
	var where := str(t.where)
	var page := where if where != "super" else "su_" + str(t.get("spot", ""))
	if not Food.open_now(t):
		Sfx.play("fail")
		hud.page_note = "%s 지금은 안 팔아요. %s 나와요." % [_josa(str(t.name), "은", "는"), Food.when(t)]
		hud.show_menu(page, "", "eat:" + id)
		return
	var friends := together.eat_friends() if treat else 0
	var price := int(t.price) * (1 + friends)
	if price > 0 and not Save.pay(price):
		Sfx.play("fail")
		hud.page_note = "코인이 모자라요. (코인 %d개 필요)" % price
		hud.show_menu(page, "", ("treat:" if treat else "eat:") + id)
		return
	_unpause()
	Sfx.play("coin" if price > 0 else "click")
	if where == "svend":
		floors.svend_drop(id)
		await get_tree().create_timer(0.35).timeout
		Sfx.play("clunk", -4.0, 1.3)
	var first := Food.eat(id)
	var msg := "%s %s. %s" % [_josa(str(t.name)), "마셨어요" if Food.is_drink(t) else "먹었어요", str(t.get("taste", ""))]
	if friends > 0:
		msg = "같이 있는 %d명에게 한턱 쐈어요! " % friends + msg
	if first:
		msg += " · 음식 도감에 새로 들어갔어요 (%d / %d)" % [Food.tried(), Food.ITEMS.size()]
		if Food.tried() == Food.ITEMS.size():
			msg += " · 음식 도감을 다 채웠어요!"
			Sfx.play("chime")
	hud.toast_msg(msg, 4.0)
	_after_eat(id, friends > 0)


## After eating or drinking anything: it is in your hand for a moment, friends see it, the 녹화 notes
## it, 음식 도감 보상 and 오늘의 할 일.
func _after_eat(id: String, treat := false) -> void:
	var t := Food.by_id(id)
	_hold_food(id)
	together.on_eat(id, treat)
	rec.event("%s %s" % [_josa(str(t.get("name", "")), "을", "를"), "마셨어요" if Food.is_drink(t) else "먹었어요"])
	var fm := Save.food_miles()
	for i in fm.size():
		var m: Array = fm[i]
		var full := int(m[0]) == Food.ITEMS.size()
		var line := ("음식 도감을 다 채웠어요! 골목 단골 보상으로 코인 %d개를 드려요" % int(m[1])) if full else ("음식 도감 %d가지 달성! 코인 %d개를 드려요" % [int(m[0]), int(m[1])])
		get_tree().create_timer(4.2 + i * 2.8, true).timeout.connect(func() -> void:
			Sfx.play("chime")
			hud.toast_msg(line, 3.6))
	_todo("eat")
	if str(t.get("where", "")) == "super":
		_todo("super")


## The food in your hand for a moment: up to your mouth, then gone (only your own eyes see it).
func _hold_food(id: String) -> void:
	if is_instance_valid(_held):
		_held.queue_free()
	var mi := MeshInstance3D.new()
	mi.mesh = Food.mesh(id)
	mi.layers = Mirror.LAYER_FP
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sz := mi.mesh.get_aabb().size
	var s := clampf(0.1 / maxf(maxf(sz.x, sz.y), 0.04), 0.5, 1.2)
	var h := sz.y * s
	mi.scale = Vector3.ONE * s
	mi.position = Vector3(0.16, -0.36, -0.45)
	mi.rotation_degrees = Vector3(10, -18, 0)
	cam.add_child(mi)
	_held = mi
	var tw := mi.create_tween()
	tw.tween_property(mi, "position", Vector3(0.12, -0.12 - h * 0.5, -0.4), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(mi, "position", Vector3(0.04, -0.06 - h * 0.5, -0.24), 0.35).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(mi, "scale", Vector3.ONE * s * 0.2, 0.35)
	tw.tween_callback(mi.queue_free)


func _josa(word: String, a := "을", b := "를") -> String:
	var c := word.unicode_at(word.length() - 1)
	if c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0:
		return word + a
	return word + b


func _on_won(b: RigidBody3D, m: Machine) -> void:
	var t := Plush.by_id(b.get_meta("type"))
	if m.practice:
		m.celebrate()
		Sfx.play("win")
		var pm := "연습 판 성공! %s 집었어요. 인형은 기계에 돌려놓을게요" % _josa(t.name)
		m.say(pm, 5.0)
		hud.toast_msg(pm, 3.5)
		return
	together.on_win(m, t.name)
	var first := int(Save.data.owned.get(t.id, 0)) == 0
	var done := Save.add_win(t.id)
	m.set_lamps(0)
	m.celebrate()
	Sfx.play("win")
	var msg: String = ("처음 보는 인형! %s 뽑았어요" if first else "%s 또 뽑았어요") % _josa(t.name)
	m.say(msg, 5.0)
	hud.toast_msg(msg, 3.5)
	if done != "":
		m.say("%s 다 모았어요!" % _josa(Plush.SETS[done]), 6.0)
	_card("win")
	if first:
		_card("new_kind")
		if Plush.set_of(t) == "eggs":
			_card("new_egg")
	if m.lucky:
		_card("lucky_win")
	if m.today:
		_card("today_win")
	if Plush.rare(t):
		_card("rare_win")
	if Plush.LIMITED.has(Plush.set_of(t)):
		_card("ltd_win")
	_after_gain(done, 2.4)


func _on_landed(_b: RigidBody3D) -> void:
	Sfx.play("thud", -2.0)


func _on_done(win: bool, m: Machine) -> void:
	var s := m.pset()
	if m.practice:
		if not win:
			m.say("아깝다! 연습이니까 다시 해 봐요", 3.0)
		_card("practice")
		return
	Save.add_result(s, win)
	_card("play")
	if win:
		_card("streak", 1, int(Save.data.streak))
	if int(m.th.no) <= 4:
		_card("machines", 1, int(m.th.no))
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


## After the game restarted into a new version: tidy up and say so.
func _after_update() -> void:
	var gone := updater.cleanup()
	if not str(test_args.get("updated", "")).is_empty():
		if not gone:
			get_tree().create_timer(3.0).timeout.connect(func() -> void: updater.cleanup())
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			Sfx.play("chime")
			hud.toast_msg("골목 뽑기방 %s으로 업데이트했어요. 기록은 그대로예요" % VERSION, 5.0))


## Tests only: the restarted game checks that the old exe is gone, writes a marker and quits.
func _update_done_check(marker: String) -> void:
	var gone := false
	for i in 20:
		gone = updater.cleanup()
		if gone:
			break
		await get_tree().create_timer(0.5).timeout
	var f := FileAccess.open(marker, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"version": VERSION, "old_removed": gone, "exe": OS.get_executable_path(), "args": OS.get_cmdline_user_args()}))
		f.close()
	get_tree().quit()


var google: GoogleLogin
var shop_light: OmniLight3D
var cloud: Cloud


## Another device's record arrived: show it.
func _cloud_pulled() -> void:
	Save.new_gates()
	for m in machines:
		(m as Machine).set_lamps(Save.miss((m as Machine).pset()))
	floors.refresh()
	hud.toast_msg("다른 기기의 기록과 맞췄어요. 도감 %d종이에요" % Save.kinds(), 3.5)


## 이번 로그인에서 동의를 마쳤다 (로그인이 끝나야 저장한다)
var _agree_now := false


func _login_choice(kind: String) -> void:
	match kind:
		"google":
			_agree_now = false
			hud.show_consent(hud.login_ctx)
		"google_re":
			_agree_now = false
			if not Save.agreed():
				hud.show_consent(hud.login_ctx)
			elif google.start(false):
				hud.login_wait()
			else:
				hud.show_login(hud.login_ctx, "로그인 창을 열지 못했어요. 잠시 뒤 다시 해 주세요")
		"agree_no":
			if str(Save.data.account) != "":
				Save.logout()
				cloud.forget()
			hud.show_login(hud.login_ctx)
		"agree_go":
			if str(Save.data.account) != "" and str(Save.data.rt) != "":
				Save.agree()
				cloud.pull()
				_login_done()
				return
			_agree_now = true
			if google.start(true):
				hud.login_wait()
			else:
				hud.show_login(hud.login_ctx, "로그인 창을 열지 못했어요. 잠시 뒤 다시 해 주세요")
		"reopen":
			google.reopen()
		"cancel":
			google.cancel()
			hud.show_login(hud.login_ctx)
		"guest", "start":
			hud.hide_login()
			if mode == "title":
				_title_go()
		"logout":
			Save.logout()
			cloud.forget()
			hud.show_login(hud.login_ctx)
		"back":
			hud.show_login(hud.login_ctx)
		"leave":
			hud.show_leave()
		"leave_ok":
			hud.show_leave(true)
			cloud.erase(func(err: String) -> void:
				if err != "":
					hud.show_leave(false, err)
					return
				Save.logout()
				cloud.forget()
				hud.show_login(hud.login_ctx, "", "온라인에 저장된 기록을 지우고 로그아웃했어요."))
		"terms", "privacy":
			OS.shell_open(PAGE_URL + kind + ".html")
		"close":
			_login_done()


## 1.24.1: 로그인하러 브라우저에 간 사이 게임이 꺼졌다 켜졌으면 (휴대폰), 적어 둔 로그인을 서버에서 이어서 찾는다.
func _resume_login() -> bool:
	var w: Variant = Save.data.get("login_wait", {})
	if not (w is Dictionary) or (w as Dictionary).is_empty():
		return false
	if google.resume(str((w as Dictionary).get("s", "")), float((w as Dictionary).get("u", 0.0))):
		_agree_now = bool((w as Dictionary).get("a", false))
		return true
	Save.data.login_wait = {}
	Save.save()
	return false


## 로그인 카드를 닫은 뒤: 제목에서는 놀이 고르기로, 게임 안에서는 멈춤을 풀고 하던 곳으로 (1.19.0 수정).
func _login_done() -> void:
	hud.hide_login()
	if mode == "title":
		_title_go()
	else:
		_unpause()


## 브라우저에 가려진 게임 창을 다시 앞으로 가져온다.
func _to_front() -> void:
	if testing or touch_mode:
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		_apply_window()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_move_to_foreground()
	DisplayServer.window_request_attention()
	await get_tree().create_timer(0.5, true, false, true).timeout
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)


## Google answered (after the browser sign-in and Google's own check of the token).
func _google_done(ok: bool, email: String, err: String) -> void:
	_to_front()
	if not ok:
		if hud.login.visible:
			hud.show_login(hud.login_ctx, err)
		return
	var was := str(Save.data.account)
	if Save.login(email) != "":
		hud.show_login(hud.login_ctx, "이 계정으로는 로그인할 수 없어요")
		return
	Save.data.uid = google.last_uid
	Save.data.rt = google.last_rt
	if _agree_now:
		Save.agree()
	elif was != str(Save.data.account):
		Save.data.agree = {}  # 동의는 계정마다
	Save.save()
	cloud.forget()
	cloud.pull()
	var admin := Save.is_admin()
	if admin:
		for mm in machines:
			(mm as Machine).set_lamps(Save.miss((mm as Machine).pset()))
	Sfx.play("chime")
	if not Save.agreed():
		hud.show_consent(hud.login_ctx)
		return
	_login_done()
	Save.rainbow_once()
	hud.toast_msg("운영진 계정으로 로그인했어요. 모든 인형을 도감에 넣었어요" if admin else "%s 계정으로 로그인했어요" % email.get_slice("@", 0), 4.5)
