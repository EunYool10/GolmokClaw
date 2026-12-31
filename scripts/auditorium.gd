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
const APRON := -2.1
const PROS := -4.2
const BN := 6
const BH := 0.3
const BF := 6.5          # 발코니 앞
const B0 := 12.2         # 발코니 맨 뒤 줄 뒤
const SX := Vector2(-10.0, -8.4)  # 1.24.2: 계단이 서쪽 벽에 붙는다
const SZ := Vector2(23.5, 17.8)
# 1.24.2: ㄱ자 계단 (남쪽 벽을 따라 서쪽으로 7단 → 참 → 서쪽 벽을 따라 북쪽으로 18단)
const ST_R := (M - L) / 26.0
const ST_X0 := -6.37
const ST_T1 := 0.29
const ST_Z1 := 22.5
const ST_T2 := 4.7 / 17.0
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
var bk  # 1.24.2: 무대 뒤 (backstage.gd): 재료와 작은 부품을 로비 · 강당 · 부조종실에서도 쓴다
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
var crew: Node3D          # 1.26.4: 카메라 기사 · 부조종실 직원 · 효과 조명 (aud_crew.gd)
var desk: Node            # 1.26.4: 안내 데스크 컴퓨터 (aud_desk.gd)
var _rr := 0              # 1.26.4: 멀티뷰 화면을 돌아가며 새로 찍는 차례
var _warm_left := 0
var _cam_near := false
var _sel_m: StandardMaterial3D  # 1.26.4: 모니터 벽의 "고른 카메라"
var _small_l: Array = []  # 1.24.1: 소강당 등 [등, 밝기]: 영화 · 인형극 때 어두워진다
var _info_m: StandardMaterial3D

# --- 부조종실 장비 (콘솔 화면이 바꾸고, 여기서 무대와 화면에 그대로 보인다) ------------------------------
## 1.27.0: 기존 41대 + 건물 외벽·정문 카메라 네 대. 소스 = 카메라 + 안내 화면 + 검정
const SRC := ["CAM 1","CAM 2","CAM 3","CAM 4","CAM 5","CAM 6","CAM 7","CAM 8","CAM 9","CAM 10","CAM 11","CAM 12","CAM 13","CAM 14","CAM 15","CAM 16","CAM 17","CAM 18","CAM 19","CAM 20","CAM 21","CAM 22","CAM 23","CAM 24","CAM 25","CAM 26","CAM 27","CAM 28","CAM 29","CAM 30","CAM 31","CAM 32","CAM 33","CAM 34","CAM 35","CAM 36","CAM 37","CAM 38","CAM 39","CAM 40","CAM 41","CAM 42","CAM 43","CAM 44","CAM 45","안내 화면","검정"]
const SRC_S := ["1","2","3","4","5","6","7","8","9","10","11","12","13","14","15","16","17","18","19","20","21","22","23","24","25","26","27","28","29","30","31","32","33","34","35","36","37","38","39","40","41","42","43","44","45","안내","검정"]
const CAM_AT := ["2층 천장","2층 오른쪽","무대 왼쪽","무대 앞 왼쪽","무대 앞 오른쪽","1층 뒤 왼쪽","1층 뒤 오른쪽","2층 왼쪽 끝","2층 왼쪽","2층 오른쪽","2층 오른쪽 끝","원격 1","원격 2","원격 3","원격 4","원격 5","원격 6","원격 7","원격 8","원격 9","원격 10","원격 11","원격 12","원격 13","원격 14","원격 15","고정 1","고정 2","고정 3","고정 4","고정 5","고정 6","고정 7","고정 8","고정 9","고정 10","고정 11","고정 12","고정 13","고정 14","고정 15","외부 왼쪽 외벽","외부 오른쪽 외벽","정문 바깥 왼쪽","정문 바깥 오른쪽"]
const CAM_NAME := ["CAM 1 · 2층 천장","CAM 2 · 2층 오른쪽","CAM 3 · 무대 왼쪽","CAM 4 · 무대 앞 왼쪽","CAM 5 · 무대 앞 오른쪽","CAM 6 · 1층 뒤 왼쪽","CAM 7 · 1층 뒤 오른쪽","CAM 8 · 2층 왼쪽 끝","CAM 9 · 2층 왼쪽","CAM 10 · 2층 오른쪽","CAM 11 · 2층 오른쪽 끝","CAM 12 · 원격 1","CAM 13 · 원격 2","CAM 14 · 원격 3","CAM 15 · 원격 4","CAM 16 · 원격 5","CAM 17 · 원격 6","CAM 18 · 원격 7","CAM 19 · 원격 8","CAM 20 · 원격 9","CAM 21 · 원격 10","CAM 22 · 원격 11","CAM 23 · 원격 12","CAM 24 · 원격 13","CAM 25 · 원격 14","CAM 26 · 원격 15","CAM 27 · 고정 1","CAM 28 · 고정 2","CAM 29 · 고정 3","CAM 30 · 고정 4","CAM 31 · 고정 5","CAM 32 · 고정 6","CAM 33 · 고정 7","CAM 34 · 고정 8","CAM 35 · 고정 9","CAM 36 · 고정 10","CAM 37 · 고정 11","CAM 38 · 고정 12","CAM 39 · 고정 13","CAM 40 · 고정 14","CAM 41 · 고정 15","CAM 42 · 외부 왼쪽 외벽","CAM 43 · 외부 오른쪽 외벽","CAM 44 · 정문 바깥 왼쪽","CAM 45 · 정문 바깥 오른쪽"]
const Crew := preload("res://scripts/aud_crew.gd")
const Desk := preload("res://scripts/aud_desk.gd")
const Venue := preload("res://scripts/venue_controls.gd")
## 카메라마다 처음 저장해 둔 앵글: [이름, 바라보는 곳, 화면에 담는 너비(m)]
const PRESETS := [["무대 전체", Vector3(0, 3.8, -7.0), 17.0], ["가운데", Vector3(0, 2.1, -6.5), 5.0], ["왼쪽", Vector3(-4.5, 2.1, -6.5), 5.0],
	["오른쪽", Vector3(4.5, 2.1, -6.5), 5.0], ["무대 앞", Vector3(0, 1.7, -2.8), 4.0], ["객석", Vector3(0, 1.2, 5.0), 20.0]]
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
const BOOTH_EQ := ["오토 전환", "카메라 오토", "PGM 전환", "PVW 전환", "로비 TV", "검게 하기", "배경 음악", "다음 곡",
	"안내 음량", "메인 출력", "객석 조명", "앞 조명", "공연 표시", "막 제어", "효과 조명", "전체 인터컴"]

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
var _nums: Array = []  # 1.24.2: 번호판 1..25 (QuadMesh, 그림 한 장의 칸)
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


## 2층 바닥: 앞 유리까지 한 높이 (1.27.1: 옛 계단식 객석 높이가 남아 앞으로 가면 바닥 아래로 꺼졌다)
static func balcony(_z: float) -> float:
	return M


## 1.24.2: ㄱ자 계단의 발 높이 (계단 밖이면 -1)
static func _stair2(x: float, z: float) -> float:
	if z < SZ.y or z > 24.0 or x < SX.x or x > ST_X0:
		return -1.0
	if x <= SX.y:
		if z >= ST_Z1:
			return L + 8.0 * ST_R
		return L + (8.0 + clampf(ceilf((ST_Z1 - z) / ST_T2 - 0.001), 1.0, 17.0)) * ST_R
	if z >= ST_Z1:
		return L + clampf(ceilf((ST_X0 - x) / ST_T1 - 0.001), 0.0, 7.0) * ST_R
	return -1.0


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
	var st := _stair2(x, z)
	if st >= 0.0:
		return st
	if z >= 16.2:
		return L
	if z < APRON:
		return STAGE
	# 1.27.1: 무대 옆 계단도 앞으로 나온 무대 끝(APRON)에 맞춘다. 앞 통로에서 오르는 디딤판 하나
	if absf(x) >= 8.0 and z < APRON + 1.2:
		return ceilf(clampf((APRON + 1.2 - z) / 1.2, 0.0, 1.0) * 4.0 - 0.001) * 0.25
	if absf(x) >= 7.68 and z < APRON + 1.1 and z > APRON + 0.45:
		return 0.25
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
	if x > -9.9 and x < 9.9 and z > BF - 0.12 and z < 16.3 and p.y > 5.0:
		return M + 0.6
	if z >= 16.2 and z <= 17.85:
		return CEIL - 1.9 if p.y > M - 0.6 else M - 2.25
	if z > 24.0:
		return L + 0.6
	if z >= BF - 0.05 and z < 16.2 and p.y < balcony(z) - 0.6:
		return M - 0.3 - 1.85
	return CEIL - 1.9


static func in_booth(p: Vector3) -> bool:
	var q := p - O
	return q.x > -9.8 and q.x < 9.8 and q.z > BF - 0.12 and q.z < 16.2 and q.y > 5.0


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
	cam.far = 120.0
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
	bk = Back.new()
	bk.a = self
	bk.fl = fl
	add_child(bk)
	bk.prep()
	desk = Desk.new()
	desk.a = self
	desk.fl = fl
	add_child(desk)
	_lobby()
	_hall()
	_cameras()
	crew = Crew.new()
	crew.a = self
	crew.fl = fl
	add_child(crew)
	crew.build_cams()
	_outside_cams()
	_src = []
	for c: Dictionary in cams:
		_src.append((c.vp as SubViewport).get_texture())
	_src.append(_info_tex)
	_src.append(null)
	_booth()
	_stage()
	_corridor()
	_small_hall()
	bk.build()
	_music = AudioStreamPlayer3D.new()
	_music.bus = "Music"
	# 강당 음악은 멀리 있는 좌석과 무대에서도 들리도록 완만하게 줄인다.
	# 3D 위치에 따른 좌우 방향은 유지한다.
	_music.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_music.max_distance = 0.0
	_music.position = Vector3(0, 6.0, -3.6)
	add_child(_music)
	set_piece("")
	_route()
	_lights()
	_curtain_set()
	shows = Show.new()
	shows.a = self
	shows.fl = fl
	add_child(shows)
	shows.build()
	crew.build_rest()
	var venue := Venue.new()
	venue.a = self
	venue.fl = fl
	add_child(venue)
	venue.build()


## 문화회관 안에 들어오고 나갈 때 (main)
## 문화회관 안에 들어오고 나갈 때 (main)
func show_in(on: bool) -> void:
	if on and not visible:
		_fresh = true
		_cam_t = 0.0
	# 1.26.3: 문화회관 안에서는 골목 배경 음악을 멈춘다 (공연장 소리만 들린다)
	if on != visible:
		Sfx.hall(on)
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
	_tick_hall_doors()
	# 카메라 영상: 부조종실이나 콘솔에서는 셋 다, 밖에서는 로비 TV에 나가는 것만 1초에 다섯 번. 돌리는 중인 카메라는 매번
	var pl := fl.get_parent().get("player") as Node3D
	var near := pl != null and in_booth(pl.global_position)
	var open := desk_t > 0.0
	if (near or open) and not _cam_near:
		_warm_left = cams.size()
	_cam_near = near or open
	_cam_t -= dt
	_move_t = maxf(0.0, _move_t - dt)
	if _cam_t <= 0.0 or _fresh:
		_cam_t = 0.2
		var need: Array = []
		if _fresh:
			_warm_left = cams.size()
		if near or open:
			# 1.26.4: 카메라가 열한 대라 나가는 것 · 다음 것 · 고른 것 · 움직이는 것은 매번, 나머지는 두 대씩 돌아가며
			need = [pgm, pvw, sel_cam]
			for k in 2:
				_rr = (_rr + 1) % cams.size()
				need.append(_rr)
			for k in mini(4, _warm_left):
				_rr = (_rr + 1) % cams.size()
				need.append(_rr)
				_warm_left -= 1
			for i in cams.size():
				if (cams[i] as Dictionary).has("to") and i == pvw:
					need.append(i)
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

## 1.26.4: 멀티뷰 (모니터 벽): 소스 여섯을 3 × 2로, 나가는 것은 빨간 테, 다음 것은 초록 테, 아래에 이름과 기사가 잡는 앵글
func _pg_mv(cv: Control, i0: int) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#050506"))
	var w := cv.size.x / 3.0
	var h := cv.size.y / 2.0
	for k in 6:
		var i := i0 + k
		if i >= SRC.size() - 1:
			break
		var r := Rect2((k % 3) * w + 3.0, int(k / 3.0) * h + 3.0, w - 6.0, h - 6.0)
		var tex := src_tex(i)
		if tex != null:
			cv.draw_texture_rect(tex, r, false)
		else:
			cv.draw_rect(r, Color.BLACK)
		var on := i == pgm or (mix > 0.0 and i == pvw)
		var col := Color("#ff3b30") if on else (Color("#3ddc6a") if i == pvw else Color(1, 1, 1, 0.22))
		cv.draw_rect(r.grow(-1.0), col, false, 4.0 if (on or i == pvw) else 1.0)
		var shot := str(crew.call("shot_of", i)) if crew != null else ""
		var lb := str(SRC[i]) + (" · " + shot if shot != "" else "")
		cv.draw_rect(Rect2(r.position.x, r.end.y - 22.0, r.size.x, 22.0), Color(0, 0, 0, 0.6))
		cv.draw_string(Mk.font_b, Vector2(r.position.x + 8.0, r.end.y - 6.0), lb, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12.0, 15, Color.WHITE if not on else Color("#ffb3ad"))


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
	if _sel_m != null:
		_sel_m.albedo_texture = src_tex(i)
	store = false
	_move_t = 0.3


func goto_home() -> void:
	var c: Dictionary = cams[sel_cam]
	if bool(c.get("fixed", false)):
		return
	c.to = c.home


func goto_preset(k: int) -> void:
	var c: Dictionary = cams[sel_cam]
	if bool(c.get("fixed", false)):
		return
	if store:
		(c.pre as Array)[k] = angle(sel_cam)
		store = false
		return
	c.to = (c.pre as Array)[k]


func _tick_ptz(dt: float) -> void:
	for i in cams.size():
		var c: Dictionary = cams[i]
		if i == sel_cam and ptz != Vector3.ZERO and not bool(c.get("fixed", false)):
			c.erase("to")
			var sp: float = [0.22, 0.55, 1.2][ptz_speed] * clampf(float(c.fov) / 40.0, 0.1, 1.0)
			c.yaw = float(c.yaw) - ptz.x * sp * dt
			c.pitch = float(c.pitch) + ptz.y * sp * dt
			c.fov = float(c.fov) * exp(-ptz.z * [0.45, 0.9, 1.6][ptz_speed] * dt)
			_apply(i)
			_move_t = 0.3
		elif c.has("to"):
			var to: Array = c.to
			var k := 1.0 - exp(-float(c.get("spd", 3.5)) * dt)
			c.yaw = lerp_angle(float(c.yaw), float(to[0]), k)
			c.pitch = lerpf(float(c.pitch), float(to[1]), k)
			c.fov = lerpf(float(c.fov), float(to[2]), k)
			if absf(angle_difference(float(c.yaw), float(to[0]))) < 0.002 and absf(float(c.pitch) - float(to[1])) < 0.002 and absf(float(c.fov) - float(to[2])) < 0.05:
				c.erase("to")
				c.erase("spd")
				set_angle(i, to)
			else:
				_apply(i)
			if i == sel_cam:
				_move_t = 0.3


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
	var g := 0.0 if bo else float(lv.gm)
	# 공연 중 무대에서 객석을 볼 때 손님 윤곽이 보일 만큼의 간접광을 남긴다.
	# 객석 등 재질은 콘솔의 객석 밝기를 그대로 따른다.
	var house_fill := maxf(h, float(lv.stage) * g * 0.24)
	for l: Array in _house:
		(l[0] as Light3D).light_energy = float(l[1]) * house_fill
		(l[0] as Light3D).visible = house_fill > 0.005
	_dim(_glow_h, h)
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
		lf.scale = Vector3(lerpf(1.15, 7.7, t), 7.6, lerpf(0.22, 0.07, t))


func set_air(on: bool) -> void:
	on_air = on
	for n: Object in _air_m:
		if n is StandardMaterial3D:
			_lamp(n as StandardMaterial3D, on, Color("#e0262f"))
		elif n is Label3D:
			var lb := n as Label3D
			if lb.has_meta("red"):
				lb.modulate = Color(1.0, 0.3, 0.24) if on else Color(0.34, 0.17, 0.17, 0.9)
			else:
				lb.modulate = Color.WHITE if on else Color(1, 1, 1, 0.35)


## 1.26.3: "공연 중" 표시등: 검은 틀 상자 안의 짙은 유리 면. 켜지면 빨간 글씨와 위아래 빛 띠가 켜지고, 꺼지면 글씨만 어둡게 비친다
## (전에는 분홍빛 판 위 흰 글씨라 켜져도 글이 흐려 보였다)
func _air_sign(at: Vector3, n: Vector3, w: float, h: float) -> void:
	var k: Node3D = bk._on(self, at, n)
	var d := 0.07
	Mk.box(k, Vector3(w, h, d), Vector3(0, 0, d / 2.0), Mk.mat(Color("#141517"), 0.35, 0.4))
	Mk.box(k, Vector3(w - 0.05, h - 0.05, 0.004), Vector3(0, 0, d + 0.002), Mk.mat(Color("#0b0708"), 0.12))
	var lm := _lamp_m()
	_air_m.append(lm)
	for sy: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(w - 0.08, 0.008, 0.003), Vector3(0, sy * (h / 2.0 - 0.045), d + 0.0055), lm)
	var lb := _lbl(k, "공연 중", Vector3(0, 0.0, d + 0.007), w * 0.62, h * 0.46, Color.WHITE)
	lb.set_meta("red", true)
	lb.modulate = Color(0.34, 0.17, 0.17, 0.9)
	_air_m.append(lb)


## 1.26.3: 공연 곡 (악보가 오래전에 공개된 파헬벨의 캐논 D장조를 음 하나하나 합성해 만든 것). 피아노 독주 · 현악 사중주, 그 밖은 잔잔한 곡
const PIECES := {
	"piano": ["res://assets/audio/elise_sampled.wav", "엘리제를 위하여 · 피아노 독주"],
	"canon": ["res://assets/audio/canon_piano.wav", "파헬벨 캐논 · 피아노 독주"],
	"quartet": ["res://assets/audio/mozart_sampled.wav", "작은 밤의 음악 · 현악"],
	"guitar": ["res://assets/audio/stage_guitar.wav", "저녁 산책 · 일렉트릭 기타 독주"],
	"trio": ["res://assets/audio/stage_trio.wav", "오후의 빛 · 피아노와 바이올린, 비올라"],
	"orchestra": ["res://assets/audio/stage_orchestra.wav", "골목의 아침 · 실내 관현악"]
}
const PIECE_ORDER := ["piano", "canon", "quartet", "guitar", "trio", "orchestra"]
var _piece := ""
var cam_page := 0
var src_page := 0
var ic_channel := 0
var ic_log := ""
const IC_NAMES := ["무대", "조명", "음향", "전체"]
const IC_MESSAGES := ["준비 확인", "잠시 대기", "진행 요청", "종료 확인"]

func set_piece(kind: String) -> void:
	_select_piece(kind if PIECES.has(kind) else "piano")

func _select_piece(kind: String) -> void:
	var path: String = PIECES[kind][0]
	if path == _piece:
		return
	_piece = path
	var w: AudioStreamWAV = load(path)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(w.get_length() * w.mix_rate)
	var was := _music.playing
	_music.stream = w
	if was:
		_music.play()

func next_piece() -> void:
	var i := 0
	for j in PIECE_ORDER.size():
		if str(PIECES[PIECE_ORDER[j]][0]) == _piece:
			i = j
	_select_piece(PIECE_ORDER[(i + 1) % PIECE_ORDER.size()])

func intercom_call(channel: int) -> void:
	ic_channel = clampi(channel, 0, 3)
	var replies := ["무대 준비 확인했습니다.", "조명 담당 확인했습니다.", "음향 담당 확인했습니다.", "전체 채널 확인했습니다."]
	ic_log = "%s · %s" % [IC_NAMES[ic_channel], replies[ic_channel]]
	Sfx.play("pa_in", -8.0)
	var m := fl.get_parent()
	m.hud.toast_msg("[인터컴] " + ic_log, 4.0)
	if m.get("comms") != null:
		m.comms._tts(replies[ic_channel], 0.65)

func intercom_send(message: int) -> void:
	var n := clampi(message, 0, IC_MESSAGES.size() - 1)
	var replies := ["준비됐습니다.", "대기하겠습니다.", "진행 요청 확인했습니다.", "종료 확인했습니다."]
	ic_log = "%s · %s / %s" % [IC_NAMES[ic_channel], IC_MESSAGES[n], replies[n]]
	Sfx.play("pa_in", -8.0)
	var m := fl.get_parent()
	m.hud.toast_msg("[인터컴] " + ic_log, 4.0)
	if m.get("comms") != null:
		m.comms._tts(replies[n], 0.65)

func fx_prompt(id: String) -> String:
	if not id.begins_with("fx:booth:"):
		return ""
	var i := int(id.get_slice(":", 2))
	if i < 0 or i >= BOOTH_EQ.size():
		return ""
	return "%s · %s" % [BOOTH_EQ[i], _booth_do(i)]


## 1.27.2: 누르면 일어나는 일 (콘솔 · 오토 모드 · 공연이 바꾼 것까지 지금 상태에서 읽는다)
func _booth_do(i: int) -> String:
	match i:
		0:
			return "서서히 넘기기 · %s" % str(SRC[pvw])
		1:
			return "끄기" if bool(crew.get("auto_dir")) else "켜기"
		2:
			return "바로 넘기기 · %s" % str(SRC[pvw])
		3:
			return "다음 화면 %s" % str(SRC[(pvw + 1) % cams.size()])
		4:
			return str(AUX[(aux + 1) % AUX.size()])
		5:
			return "화면 다시 켜기" if ftb_on else "검게"
		6:
			return "멈추기" if bgm_on else "틀기"
		7:
			return "넘기기"
		8:
			return "끄기" if bool(ch_on.ann) else "켜기"
		9:
			return "끄기" if bool(ch_on.main) else "켜기"
		10:
			return "끄기" if float(lv.house) > 0.5 else "켜기"
		11:
			return "끄기" if float(lv.front) > 0.5 else "켜기"
		12:
			return "끄기" if on_air else "켜기"
		13:
			return "막 열기" if curtain_to > 0.5 else "막 닫기"
		14:
			var nm: Array = Crew.FX_NAMES
			return str(nm[(int(crew.get("fx_mode")) + 1) % nm.size()])
	return "호출"

func fx_use(id: String) -> String:
	if not id.begins_with("fx:booth:"):
		return ""
	var i := int(id.get_slice(":", 2))
	if i < 0 or i >= BOOTH_EQ.size():
		return ""
	var did := _booth_do(i)
	if i in [0, 2, 3]:
		crew.call("manual")
	match i:
		0:
			auto()
		1:
			crew.set_auto(not bool(crew.get("auto_dir")))
		2:
			cut()
		3:
			preview((pvw + 1) % cams.size())
		4:
			set_aux((aux + 1) % AUX.size())
		5:
			set_ftb()
		6:
			play_bgm(not bgm_on)
		7:
			next_piece()
		8:
			ch_on.ann = not bool(ch_on.ann)
		9:
			ch_on.main = not bool(ch_on.main)
		10:
			set_level("house", 0.0 if float(lv.house) > 0.5 else 1.0)
		11:
			set_level("front", 0.0 if float(lv.front) > 0.5 else 1.0)
		12:
			set_air(not on_air)
		13:
			curtain_go(0.0 if curtain_to > 0.5 else 1.0)
		14:
			crew.set_fx((int(crew.get("fx_mode")) + 1) % 5)
		15:
			intercom_call(3)
	Sfx.play("click", -10.0)
	return "%s · %s" % [BOOTH_EQ[i], did] if i != 15 else ""

func shows_on() -> bool:
	for d: Dictionary in shows.get("H"):
		if not (d.show as Dictionary).is_empty():
			return true
	return false

func piece_name() -> String:
	for k: String in PIECES:
		if str(PIECES[k][0]) == _piece:
			return str(PIECES[k][1])
	return ""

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
	if _music != null:
		if on and visible:
			_tick_sound(0.0)
		elif not on:
			_music.stop()


## 배경 음악이 어디까지 나왔는지와 길이 (초)
func bgm_pos() -> Vector2:
	return Vector2(_music.get_playback_position() if _music.playing else 0.0, _music.stream.get_length())


func _tick_sound(dt: float) -> void:
	_fx_t = maxf(0.0, _fx_t - dt)
	for c: Array in _caps:
		(c[0] as Node3D).position.z = 0.14 + (0.5 - float(ch[c[1]])) * 0.16
	var pl := fl.get_parent().get("player") as Node3D
	var level := 1.0
	if pl != null:
		var p := pl.global_position - O
		var distance := Vector2(p.x, p.z + 3.6).length()
		level = lerpf(1.0, 0.65, smoothstep(4.0, 24.0, distance))
		# 소강당으로 가면 대강당 음악이 서서히 잦아든다.
		level *= 1.0 - smoothstep(10.0, 16.0, p.x)
	_music.volume_db = linear_to_db(maxf(gain("bgm") * level, 0.0001)) - 1.0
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

## 1.24.2: 돌 타일 (n × n 장이 한 무늬, 한 장 tile m): 장마다 밝기와 결이 조금씩 다르고, 줄눈과 모서리 그늘이 있다
static func _tile_mat(key: String, n: int, base: Color, vein: Color, grout: Color, seed: int, rough: float, coat: float, tile := 0.6) -> StandardMaterial3D:
	if Back._texs.has(key):
		return Back._texs[key]
	var cell := 96
	var px := cell * n
	var nz := FastNoiseLite.new()
	nz.seed = seed
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX
	nz.frequency = 0.016
	nz.fractal_type = FastNoiseLite.FRACTAL_FBM
	nz.fractal_octaves = 4
	var ni := nz.get_seamless_image(px, px)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var tone: Array[float] = []
	for i in n * n:
		tone.append(rng.randf_range(-0.045, 0.045))
	var img := Image.create(px, px, false, Image.FORMAT_RGB8)
	for y in px:
		for x in px:
			var gx := x % cell
			var gy := y % cell
			if gx == 0 or gy == 0:
				img.set_pixel(x, y, grout)
				continue
			var tx := int(x / float(cell))
			var ty := int(y / float(cell))
			var v := ni.get_pixel((x + ty * 37) % px, (y + tx * 53) % px).r
			var vn := 1.0 - clampf(absf(v - 0.5) * 16.0, 0.0, 1.0)
			var c := base.lerp(vein, vn * 0.5 + clampf((v - 0.5) * 0.5, 0.0, 0.12))
			var t: float = tone[tx + n * ty]
			c = c.lightened(t) if t > 0.0 else c.darkened(-t)
			if gx == 1 or gy == 1:
				c = c.darkened(0.07)
			elif gx == cell - 1 or gy == cell - 1:
				c = c.lightened(0.05)
			img.set_pixel(x, y, c)
	return Back._img_mat(key, img, tile * n, rough, coat)


## 1.24.2: 네 꼭짓점(한 평면)의 판에 th만큼 두께를 준다 (비스듬한 계단 옆판 · 난간 유리)
func _plate4(p: Node3D, q: Array, th: Vector3, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := Vector3(2, 2, 2)
	var n := th.normalized()
	var b: Array = []
	var c := Vector3.ZERO
	for v: Vector3 in q:
		b.append(v + th)
		c += v / 4.0
	Mk._quad(st, [q[0], q[1], q[2], q[3]], -n, size)
	Mk._quad(st, [b[0], b[1], b[2], b[3]], n, size)
	for i in 4:
		var j := (i + 1) % 4
		var a0: Vector3 = q[i]
		var a1: Vector3 = q[j]
		var mid := (a0 + a1) / 2.0 - c
		var e := (mid - n * mid.dot(n)).normalized()
		Mk._quad(st, [a0, b[i], b[j], a1], e, size)
	st.generate_tangents()
	Mk.part(p, Mk.from_arrays(st.commit_to_arrays()), Vector3.ZERO, m)


## 1.24.2: 대강당 벽(z 16.2 강당 쪽 ~ 16.45 로비 쪽)의 문 하나. 벽 두께를 덮는 문틀과 문짝이 닿는 턱, 양쪽 면의 문선,
## 바닥과 같은 높이의 문턱, 강당 쪽 벽에 180° 젖혀 붙인 문짝 (경첩 셋 · 밀판 · 손잡이 · 발판 · 작은 유리창 · 벽의 도어 홀더)
## 1.24.4: live면 젖혀 붙인 문짝 대신 여닫는 문짝을 따로 단다 (_hall_leaves)
func _door_set(r: Node3D, x0: float, x1: float, y0: float, y1: float, single: bool, zf := 16.2, zb := 16.45, hinge_lo := false, live := false) -> void:
	var t := 0.035
	var fr: Material = bk.fire_m if live and is_equal_approx(y0, M) and is_equal_approx(x0, -0.5) else bk.walnut
	var leaf_m: Material = bk.walnut
	_span(r, x0, x0 + t, y0, y1, zf, zb, fr)
	_span(r, x1 - t, x1, y0, y1, zf, zb, fr)
	_span(r, x0, x1, y1 - t, y1, zf, zb, fr)
	for s: Array in [[x0 + t, x0 + t + 0.014, y0, y1 - t], [x1 - t - 0.014, x1 - t, y0, y1 - t], [x0 + t, x1 - t, y1 - t - 0.014, y1 - t]]:
		# 1.25.1: 문틀 안 멈춤 턱은 문틀 자리(zf)를 따라 (전에는 z 16.245에 박혀 있어서, 다른 자리 문틀의 턱이 대강당 객석에 떠 있었다)
		_span(r, float(s[0]), float(s[1]), float(s[2]), float(s[3]), zf + 0.045, zf + 0.06, fr)
	for zz: Array in [[zf - 0.015, zf], [zb, zb + 0.015]]:
		var za := float(zz[0])
		var zc := float(zz[1])
		_span(r, x0 - 0.07, x0, y0, y1 + 0.07, za, zc, fr)
		_span(r, x1, x1 + 0.07, y0, y1 + 0.07, za, zc, fr)
		_span(r, x0, x1, y1, y1 + 0.07, za, zc, fr)
	_span(r, x0, x1, y0 - 0.02, y0 + 0.003, zf - 0.015, zb + 0.015, bk.alu)
	if live:
		return
	var lw := (x1 - x0 - 2.0 * t) / (1.0 if single else 2.0)
	var hinges: Array = ([[x0 + t, -1.0]] if hinge_lo else [[x1 - t, 1.0]]) if single else [[x0 + t, -1.0], [x1 - t, 1.0]]
	for hg: Array in hinges:
		var hx := float(hg[0])
		var sd := float(hg[1])
		var a0 := hx + sd * 0.01
		var a1 := a0 + sd * lw
		var la := minf(a0, a1)
		var lb := maxf(a0, a1)
		var zl0 := zf - 0.015 - 0.046
		var zl1 := zf - 0.015 - 0.002
		_span(r, la, lb, y0 + 0.008, y1 - t - 0.004, zl0, zl1, leaf_m)
		# 작은 유리창 (경첩 반대쪽 가까이), 밀판 · 발판 (스테인리스)
		var gx := a1 - sd * 0.22
		_span(r, gx - 0.07, gx + 0.07, y0 + 1.25, y0 + 1.95, zl0 - 0.001, zl1 + 0.001, bk.glass)
		_span(r, gx - 0.09, gx + 0.09, y0 + 1.23, y0 + 1.25, zl0 - 0.002, zl0, bk.ss)
		_span(r, la + 0.02, lb - 0.02, y0 + 0.02, y0 + 0.27, zl0 - 0.002, zl0, bk.ss)
		var px := a1 - sd * 0.1
		Mk.cyl(r, 0.014, 0.42, Vector3(px, y0 + 1.05, zl0 - 0.05), bk.ss, Vector3.ZERO, -1.0, 12)
		for hy: float in [0.86, 1.24]:
			Mk.cyl(r, 0.008, 0.05, Vector3(px, y0 + hy, zl0 - 0.025), bk.ss, Vector3(90, 0, 0), -1.0, 8)
		for hy: float in [0.25, 1.15, y1 - y0 - 0.3]:
			Mk.cyl(r, 0.011, 0.11, Vector3(hx + sd * 0.004, y0 + hy, zf - 0.012), bk.ss, Vector3.ZERO, -1.0, 10)
		# 벽의 도어 홀더 (문짝 끝, 바닥 가까이)
		Mk.cyl(r, 0.022, 0.06, Vector3(a1 + sd * 0.06, y0 + 0.12, zf - 0.045), bk.ss, Vector3(90, 0, 0), -1.0, 12)


## 1.24.4: 대강당 문짝 (로비 쪽으로 열린다). 둘이면 가운데서 맞닿는다. [이름, 문 가운데]
var hall_doors: Array = []


func _hall_leaves(r: Node3D, x0: float, x1: float, y0: float, y1: float) -> void:
	var t := 0.035
	var w := x1 - x0 - 2.0 * t
	var n := 1 if w < 1.2 else 2
	var lw := w / n
	for i in n:
		var id := "bdoor:hall%d" % hall_doors.size()
		var cx := x0 + t + lw * (i + 0.5)
		var hinge := 1.0 if (n == 1 or i == 1) else -1.0
		bk._door(r, id, Vector3(cx, y0, 16.325), Vector3(1, 0, 0), Vector3(0, 0, 1), lw, y1 - y0 - t, 0.25, hinge, "fire" if is_equal_approx(y0, M) and is_equal_approx(x0, -0.5) else "wood", "", false)
		hall_doors.append([id, O + Vector3(x0 + (x1 - x0) / 2.0, y0, 16.325)])


## 1.26.3: E로 여닫은 문은 모두가 3 m (부조종실 문은 1.6 m) 밖으로 갈 때까지 저절로 여닫지 않는다
var _hand := {}


func hand_door(id: String) -> void:
	if id.begins_with("bdoor:hall"):
		_hand[id] = true


## 가까이 가면 열고, 3 m 넘게 멀어지면 닫는다 (닫히는 자리에 사람이 없을 때). 같이 노는 사람도 똑같이
## 1.26.3: 부조종실 문은 방 안에서는 문 바로 앞에서만 열리고, 1.6 m만 멀어져도 닫힌다 (방이 3 m라 콘솔 앞에서도 늘 열려 있었다)
func _tick_hall_doors() -> void:
	var main := fl.get_parent()
	var pl := main.get("player") as Node3D
	if pl == null:
		return
	var ps: Array[Vector3] = [pl.global_position]
	var tg: Variant = main.get("together")
	if tg is Object:
		var av: Variant = (tg as Object).get("avatars")
		if av is Dictionary:
			for k: Variant in av:
				var n := (av as Dictionary)[k] as Node3D
				if n != null and n.visible and n.global_position.x > O.x - 16.0:
					ps.append(n.global_position)
	for hd: Array in hall_doors:
		var id: String = hd[0]
		var c: Vector3 = hd[1]
		if not fl.doors.has(id):
			continue
		var open := bool(fl.doors[id].open)
		var booth := c.y > M - 0.5 and absf(c.x - O.x) < 0.6
		var near := false
		var far := true
		for p: Vector3 in ps:
			var dz := p.z - c.z
			if absf(p.x - c.x) < 1.3 and absf(p.y - c.y) < 1.4 and (dz > -0.7 and dz < 1.5 if booth else absf(dz) < 1.5):
				near = true
			if Vector2(p.x - c.x, p.z - c.z).length() <= (1.6 if booth else 3.0) or not fl.door_clear(id, p):
				far = false
		if _hand.has(id):
			if far:
				_hand.erase(id)
			continue
		if near and not open:
			fl.open_door(id)
		elif open and far and not fl.fire_open:
			fl.close_door(id, true)


## 1.24.2: 사무용 회전의자 (다리 다섯과 바퀴, 가스 기둥, 그물 등받이, 허리 받침, 팔걸이). 앞이 -z
func _task_chair(p: Node3D, at: Vector3, yaw: float) -> void:
	var k: Node3D = bk._put(p, at, yaw)
	var blk := Mk.mat(Color("#1d1e21"), 0.45, 0.2)
	var mesh := Mk.mat(Color("#2a2c30"), 0.85)
	var cloth := Mk.fabric(Color("#30343a"))
	for i in 5:
		var a := TAU * i / 5.0
		var d := Vector3(sin(a), 0, cos(a))
		var leg := Mk.box(k, Vector3(0.045, 0.035, 0.29), d * 0.155 + Vector3(0, 0.085, 0), blk)
		leg.rotation.y = a
		Mk.box(k, Vector3(0.03, 0.03, 0.03), d * 0.3 + Vector3(0, 0.07, 0), blk)
		Mk.cyl(k, 0.026, 0.024, d * 0.3 + Vector3(0, 0.028, 0), blk, Vector3(0, 0, 90), -1.0, 12)
	Mk.cyl(k, 0.045, 0.06, Vector3(0, 0.1, 0), blk, Vector3.ZERO, 0.05, 16)
	Mk.cyl(k, 0.026, 0.22, Vector3(0, 0.24, 0), Mk.chrome(), Vector3.ZERO, -1.0, 14)
	Mk.cyl(k, 0.034, 0.1, Vector3(0, 0.2, 0), blk, Vector3.ZERO, -1.0, 14)
	Mk.box(k, Vector3(0.26, 0.05, 0.26), Vector3(0, 0.38, 0), blk)
	Mk.soft(k, Vector3(0.5, 0.075, 0.47), Vector3(0, 0.445, -0.01), cloth, 0.03, Vector3.ZERO, 0.012)
	Mk.box(k, Vector3(0.07, 0.36, 0.03), Vector3(0, 0.56, 0.25), blk, Vector3(10, 0, 0))
	Mk.soft(k, Vector3(0.46, 0.6, 0.035), Vector3(0, 0.88, 0.28), mesh, 0.04, Vector3(10, 0, 0))
	Mk.soft(k, Vector3(0.48, 0.62, 0.025), Vector3(0, 0.88, 0.3), blk, 0.04, Vector3(10, 0, 0))
	Mk.soft(k, Vector3(0.36, 0.1, 0.05), Vector3(0, 0.72, 0.245), cloth, 0.03, Vector3(10, 0, 0))
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.03, 0.2, 0.04), Vector3(sx * 0.255, 0.52, 0.04), blk)
		Mk.soft(k, Vector3(0.07, 0.03, 0.25), Vector3(sx * 0.255, 0.635, 0.02), blk, 0.012)


## 1.24.2: 산세베리아 화분 (네모 화분, 흙, 길쭉한 잎 여럿 — 짙은 초록에 가는 노란 테)
func _plant(p: Node3D, at: Vector3, seed: int) -> void:
	var pot := Mk.mat(Color("#55534f"), 0.8)
	Mk.soft(p, Vector3(0.42, 0.56, 0.42), at + Vector3(0, 0.28, 0), pot, 0.015)
	Mk.box(p, Vector3(0.38, 0.02, 0.38), at + Vector3(0, 0.545, 0), Mk.mat(Color("#3a2a20"), 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var leaf := Mk.mat(Color("#2f4a2c"), 0.55)
	var leaf2 := Mk.mat(Color("#40613a"), 0.55)
	var rim := Mk.mat(Color("#b9b35a"), 0.6)
	for i in 16:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.0, 0.11)
		var h := rng.randf_range(0.45, 0.95)
		var w := rng.randf_range(0.05, 0.08)
		var bend := rng.randf_range(0.03, 0.12) * (h / 0.7)
		var k := Node3D.new()
		k.position = at + Vector3(cos(a) * rr, 0.55, sin(a) * rr)
		k.rotation_degrees = Vector3(rng.randf_range(-5.0, 5.0), rad_to_deg(PI / 2.0 - a) + rng.randf_range(-25.0, 25.0), rng.randf_range(-6.0, 6.0))
		p.add_child(k)
		Mk.part(k, _leaf(h, w, bend, -0.82, 0.82), Vector3.ZERO, leaf if i % 3 != 0 else leaf2)
		Mk.part(k, _leaf(h, w, bend, -1.0, -0.82), Vector3.ZERO, rim)
		Mk.part(k, _leaf(h, w, bend, 0.82, 1.0), Vector3.ZERO, rim)
	_blk(Vector3(0.44, 0.9, 0.44), at + Vector3(0, 0.45, 0))


## 1.24.2: 화분 잎 하나 (끝이 뾰족하고 바깥(+z)으로 조금 휘는 띠, 가운데가 살짝 접힘, 앞뒤 두 면). u0..u1: 너비 중 그릴 부분 (-1..1)
static func _leaf(h: float, w: float, bend: float, u0: float, u1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := 10
	var rows: Array = []
	for i in n + 1:
		var t := i / float(n)
		var hw := w * 0.5 * (1.0 - pow(t, 2.4)) * (0.8 + 0.2 * sin(t * PI))
		var row: Array = []
		for u: float in [u0, u1]:
			row.append(Vector3(u * hw, h * t, bend * t * t - absf(u) * 0.006 * (1.0 - t)))
		rows.append(row)
	for i in n:
		var a: Vector3 = rows[i][0]
		var b: Vector3 = rows[i][1]
		var c: Vector3 = rows[i + 1][0]
		var d: Vector3 = rows[i + 1][1]
		for tri: Array in [[a, c, b], [b, c, d], [a, b, c], [b, d, c]]:
			for v: Vector3 in tri:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## 1.24.2: 옥내 소화전함. 1.26.3: 다시 만듦. 벽에 반쯤 묻힌 철함: 둥근 테의 문 (철망 유리 창 너머로 접어 걸어 둔 호스 · 관창 ·
## 앵글 밸브와 빨간 손잡이), 위쪽 "소화전" 글씨와 사용 순서 그림 셋, 레버 손잡이. 위에는 발신기 함 (위치 표시등 · 경종 · 덮개 안 누름단추)
func _hydrant_box(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k: Node3D = bk._on(p, at, n)
	var red: Material = bk.red
	var deep := Mk.mat(Color("#3a0b0e"), 0.8)
	var w := 0.75
	var y0 := 0.15
	var hh := 1.55
	var d := 0.14
	var white := Color("#fbfaf6")
	# 몸통: 안쪽 (짙은 빨강), 옆 · 위 · 아래 판, 앞 테두리 (조금 넓게)
	Mk.box(k, Vector3(w, hh, 0.01), Vector3(0, y0 + hh / 2.0, 0.005), deep)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.014, hh, d), Vector3(sx * (w / 2.0 - 0.007), y0 + hh / 2.0, d / 2.0), red)
	Mk.box(k, Vector3(w, 0.014, d), Vector3(0, y0 + 0.007, d / 2.0), red)
	Mk.box(k, Vector3(w, 0.014, d), Vector3(0, y0 + hh - 0.007, d / 2.0), red)
	Mk.soft(k, Vector3(w + 0.04, hh + 0.04, 0.02), Vector3(0, y0 + hh / 2.0, d + 0.002), red, 0.012)
	# 문 (테 안쪽으로 한 단 들어간 판): 위 글씨판, 가운데 창, 아래 그림 띠
	var dz := d + 0.013
	Mk.soft(k, Vector3(w - 0.06, hh - 0.06, 0.016), Vector3(0, y0 + hh / 2.0, dz), red, 0.01)
	bk._txt(k, "소화전", Vector3(0, y0 + hh - 0.17, dz + 0.009), 0.46, 0.15, white)
	Mk.box(k, Vector3(w - 0.2, 0.006, 0.002), Vector3(0, y0 + hh - 0.27, dz + 0.009), Mk.mat(Color("#f4d0cf"), 0.5))
	# 창: 짙은 안쪽에 접은 호스 (흰 천 호스가 지그재그로 걸려 있다), 관창, 앵글 밸브와 손잡이
	var wy := y0 + 0.82
	var ww := w - 0.2
	var wh := 0.82
	var hose := Mk.fabric(Color("#ece4d2"))
	for i in 7:
		var hy := wy - wh / 2.0 + 0.12 + i * 0.075
		Mk.box(k, Vector3(ww - 0.16, 0.05, 0.05), Vector3(-0.02, hy, 0.06), hose)
		Mk.cyl(k, 0.025, 0.05, Vector3(-0.02 + (ww - 0.16) / 2.0 * (1.0 if i % 2 == 0 else -1.0), hy + 0.0375, 0.06), hose, Vector3.ZERO, -1.0, 10)
	Mk.box(k, Vector3(ww - 0.06, 0.03, 0.08), Vector3(-0.02, wy - wh / 2.0 + 0.07, 0.05), Mk.mat(Color("#8a8f96"), 0.4, 0.6))
	Mk.cyl(k, 0.022, 0.2, Vector3(ww / 2.0 - 0.05, wy + 0.18, 0.09), bk.brass, Vector3.ZERO, -1.0, 12)
	Mk.cone(k, 0.022, 0.08, Vector3(ww / 2.0 - 0.05, wy + 0.32, 0.09), bk.brass)
	Mk.cyl(k, 0.035, 0.09, Vector3(ww / 2.0 - 0.07, wy - wh / 2.0 + 0.04, 0.07), bk.brass, Vector3(0, 0, 90), -1.0, 14)
	Mk.cyl(k, 0.06, 0.014, Vector3(ww / 2.0 - 0.07, wy - wh / 2.0 + 0.1, 0.07), Mk.mat(Color("#c8202a"), 0.4), Vector3.ZERO, -1.0, 18)
	Mk.box(k, Vector3(ww, wh, 0.004), Vector3(0, wy, dz + 0.009), bk.glass)
	var wire := Mk.mat(Color("#c9ccd0"), 0.4, 0.6)
	for i in 9:
		var gx := -ww / 2.0 + ww * (i + 0.5) / 9.0
		Mk.box(k, Vector3(0.0012, wh, 0.001), Vector3(gx, wy, dz + 0.012), wire)
	for i in 10:
		Mk.box(k, Vector3(ww, 0.0012, 0.001), Vector3(0, wy - wh / 2.0 + wh * (i + 0.5) / 10.0, dz + 0.012), wire)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.014, wh + 0.028, 0.012), Vector3(sx * (ww / 2.0 + 0.007), wy, dz + 0.012), Mk.mat(Color("#2a2b2e"), 0.5))
	for sy: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(ww + 0.028, 0.014, 0.012), Vector3(0, wy + sy * (wh / 2.0 + 0.007), dz + 0.012), Mk.mat(Color("#2a2b2e"), 0.5))
	# 아래 사용 순서 그림 셋 (문 열기 · 호스 빼기 · 밸브 열기)
	for i in 3:
		var px := -0.21 + i * 0.21
		Mk.box(k, Vector3(0.18, 0.13, 0.002), Vector3(px, y0 + 0.2, dz + 0.009), Mk.mat(Color("#f6f3ee"), 0.6))
		bk._txt(k, ["1 문 열기", "2 호스 빼기", "3 밸브 열기"][i], Vector3(px, y0 + 0.165, dz + 0.0105), 0.15, 0.026, Color("#a3161d"), Mk.font_r)
		Mk.box(k, Vector3(0.05, 0.04, 0.001), Vector3(px, y0 + 0.225, dz + 0.0105), Mk.mat(Color("#c8202a"), 0.5))
	# 레버 손잡이
	Mk.box(k, Vector3(0.03, 0.12, 0.012), Vector3(w / 2.0 - 0.07, y0 + 0.82, dz + 0.014), bk.chrome)
	Mk.box(k, Vector3(0.02, 0.09, 0.03), Vector3(w / 2.0 - 0.07, y0 + 0.8, dz + 0.035), bk.chrome)
	# 위: 발신기 함
	var top := y0 + hh + 0.06
	Mk.soft(k, Vector3(0.56, 0.24, 0.06), Vector3(0, top + 0.12, 0.03), red, 0.012)
	Mk.cyl(k, 0.05, 0.03, Vector3(-0.17, top + 0.13, 0.065), Mk.mat(Color("#2a2b2e"), 0.5), Vector3(90, 0, 0), -1.0, 18)
	Mk.sph(k, 0.042, Vector3(-0.17, top + 0.13, 0.078), Mk.glow(Color("#ff3b30"), 1.8), Vector3(1, 1, 0.55), 16)
	Mk.sph(k, 0.065, Vector3(0.02, top + 0.13, 0.062), bk.chrome, Vector3(1, 1, 0.5), 20)
	Mk.cyl(k, 0.008, 0.02, Vector3(0.02, top + 0.13, 0.095), Mk.mat(Color("#2a2b2e"), 0.5), Vector3(90, 0, 0), -1.0, 8)
	Mk.box(k, Vector3(0.11, 0.11, 0.02), Vector3(0.19, top + 0.13, 0.068), Mk.mat(Color("#f3f2ee"), 0.4))
	Mk.cyl(k, 0.026, 0.022, Vector3(0.19, top + 0.13, 0.085), Mk.mat(Color("#c8202a"), 0.35), Vector3(90, 0, 0), -1.0, 16)
	Mk.box(k, Vector3(0.1, 0.1, 0.004), Vector3(0.19, top + 0.13, 0.1), bk.glass)
	bk._txt(k, "발신기", Vector3(0.19, top + 0.215, 0.0605), 0.1, 0.025, white, Mk.font_r)
	bk._txt(k, "누름", Vector3(0.19, top + 0.045, 0.0605), 0.06, 0.022, white, Mk.font_r)
	var c := at + n * (d / 2.0) + Vector3(0, y0 + hh / 2.0, 0)
	_blk(Vector3(absf(n.z), 0, absf(n.x)) * w + n.abs() * d + Vector3(0, hh, 0), c)


## 1.24.2: 벽걸이 TV (얇은 테, 벽 받침, 아래에 작은 이름 띠 없이)
func _wall_tv(p: Node3D, at: Vector3, n: Vector3, w: float, h: float, m: Material) -> void:
	var k: Node3D = bk._on(p, at, n)
	Mk.box(k, Vector3(0.5, 0.36, 0.04), Vector3(0, 0, 0.02), Mk.mat(Color("#2a2c30"), 0.5, 0.4))
	Mk.soft(k, Vector3(w + 0.03, h + 0.03, 0.04), Vector3(0, 0, 0.06), Mk.mat(Color("#0d0e10"), 0.35), 0.008)
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	Mk.part(k, q, Vector3(0, 0, 0.0805), m)
	Mk.sph(k, 0.004, Vector3(w / 2.0 - 0.03, -h / 2.0 - 0.008, 0.08), Mk.glow(Color("#43d17a"), 1.2), Vector3.ONE, 6)


## 1.24.2: 세워 두는 안내 화면 (세로 화면, 얇은 몸통, 받침)
func _kiosk(p: Node3D, at: Vector3, yaw: float, m: Material) -> void:
	var k: Node3D = bk._put(p, at, yaw)
	var body := Mk.mat(Color("#2b2d31"), 0.4, 0.5)
	Mk.box(k, Vector3(0.56, 0.02, 0.36), Vector3(0, 0.01, 0), body)
	Mk.soft(k, Vector3(0.64, 1.86, 0.08), Vector3(0, 0.95, 0.0), body, 0.012)
	var q := QuadMesh.new()
	q.size = Vector2(0.56, 1.0)
	Mk.part(k, q, Vector3(0, 1.22, -0.0405), m, Vector3(0, 180, 0))
	Mk.box(k, Vector3(0.56, 0.36, 0.004), Vector3(0, 0.48, -0.041), Mk.mat(Color("#3a3d42"), 0.5))
	bk._txt(k, "골목 문화회관", Vector3(0, 0.55, -0.044), 0.44, 0.05, Color("#e8c37a"), null, true, 180.0)
	bk._txt(k, "오늘의 공연 · 층별 안내", Vector3(0, 0.45, -0.044), 0.44, 0.032, Color("#d8dde4"), Mk.font_r, true, 180.0)
	# 1.24.4: 뒷면 (데스크 쪽에서 보인다): 점검 문의 테와 잠금, 바람 구멍 줄, 바닥으로 가는 전선, 받침 다리
	var bkm := Mk.mat(Color("#232528"), 0.5, 0.4)
	Mk.box(k, Vector3(0.48, 1.3, 0.004), Vector3(0, 1.05, 0.0405), bkm)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.006, 1.3, 0.002), Vector3(sx * 0.24, 1.05, 0.0428), Mk.mat(Color("#101113"), 0.7))
	for sy: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.48, 0.006, 0.002), Vector3(0, 1.05 + sy * 0.65, 0.0428), Mk.mat(Color("#101113"), 0.7))
	for i in 10:
		Mk.box(k, Vector3(0.3, 0.008, 0.002), Vector3(0, 1.55 + i * 0.022, 0.0432), Mk.mat(Color("#0b0c0d"), 0.9))
	Mk.cyl(k, 0.012, 0.006, Vector3(0.18, 1.05, 0.0435), bk.chrome, Vector3(90, 0, 0), -1.0, 12)
	Mk.box(k, Vector3(0.12, 0.07, 0.001), Vector3(-0.12, 0.62, 0.0432), Mk.mat(Color("#e9e6dd"), 0.6))
	Mk.tube(k, [Vector3(0, 0.3, 0.041), Vector3(0, 0.08, 0.06), Vector3(0.02, 0.012, 0.16), Vector3(0.12, 0.008, 0.3)], 0.006, Mk.mat(Color("#111214"), 0.6))
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.06, 0.03, 0.34), Vector3(sx * 0.22, 0.035, 0.0), body)
	_blk(Vector3(0.64, 1.9, 0.36), at + Vector3(0, 0.95, 0), rad_to_deg(yaw))


## 1.24.2: 안내 데스크 (손님 쪽 높은 받침판 + 직원 쪽 낮은 작업대, 앞면은 참나무 살, 걸레받이 자리는 들어가 있다).
## 1.24.4: 실제 안내 데스크처럼 다시 꾸몄다. 손님 쪽: 받침판 밑 등 띠, 앞면의 이름 글자, 이름판 · 호출 벨 · 카드 단말기 ·
## 예매 안내 꽂이 · 손 소독제 · 사탕 그릇 · 안내 책자 꽂이. 직원 쪽: 뒤 모서리에 물린 모니터 팔과 모니터 둘(목은 화면 뒤),
## 키보드 · 마우스, 전화, 표 인쇄기와 나온 표, 바코드 읽개, 무전기 충전대, 서류 받침 두 칸, 스탠드, 펜꽂이 · 컵,
## 선 구멍, 밑의 컴퓨터 본체와 서랍장, 직원 의자
func _info_desk(r: Node3D, at: Vector3) -> void:
	var k: Node3D = bk._put(r, at, 0.0)
	var top_m: Material = bk.quartz
	var hpl: Material = bk.hpl
	var dark := Mk.mat(Color("#23211f"), 0.8)
	var blk := Mk.mat(Color("#141518"), 0.4, 0.2)
	var plast := Mk.mat(Color("#2a2c30"), 0.45, 0.2)
	var alu: Material = bk.alu
	var hw := 2.0
	var hd := 0.4
	var ws := 0.75  # 직원 작업대 윗면
	# --- 몸체 (1.26.2: 다시 지었다) ---
	# 손님 쪽: 들어간 받침 (밑에 바닥을 비추는 등), 참나무 살 앞면과 놋쇠 밑줄, 받침판 밑의 빛나는 오닉스 띠,
	# 두꺼운 돌 받침판 (앞 모서리 놋쇠), 양 끝은 받침판 돌이 바닥까지 내려온다.
	# 직원 쪽: 받침판 밑 수납칸 (칸막이 · 선반, 표 묶음 · 서류철 · 상자), 참나무 작업대와 둥근 앞 모서리,
	# 밑에 컴퓨터 장 (바람 구멍 문) 과 호두나무 서랍장 (놋쇠 손잡이), 발 받침 봉, 선 바구니
	var brass: Material = bk.brass
	var L2 := hw * 2.0 - 0.1  # 양 끝 돌판 사이
	Mk.box(k, Vector3(L2 - 0.02, 0.1, 0.27), Vector3(0, 0.05, -0.135), dark)
	Mk.box(k, Vector3(L2 - 0.06, 0.006, 0.014), Vector3(0, 0.097, -hd + 0.09), Mk.glow(Color("#ffd9a0"), 1.2))
	Mk.box(k, Vector3(L2, 0.86, 0.02), Vector3(0, 0.53, -hd + 0.02), bk.walnut)
	var x := -L2 / 2.0 + 0.035
	while x < L2 / 2.0 - 0.02:
		Mk.box(k, Vector3(0.034, 0.86, 0.022), Vector3(x, 0.53, -hd - 0.001), bk.oak)
		x += 0.058
	Mk.box(k, Vector3(L2, 0.012, 0.03), Vector3(0, 0.106, -hd - 0.003), brass)
	var onyx := Mk.glow(Color("#f1d3a6"), 0.9)
	Mk.box(k, Vector3(L2, 0.1, 0.016), Vector3(0, 1.01, -hd + 0.006), onyx)
	Mk.box(k, Vector3(L2, 0.006, 0.03), Vector3(0, 0.957, -hd + 0.002), brass)
	Mk.box(k, Vector3(L2, 0.05, 0.42), Vector3(0, 1.085, -0.25), top_m)
	Mk.box(k, Vector3(L2, 0.014, 0.006), Vector3(0, 1.085, -0.463), brass)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.05, 1.11, hd * 2.0 + 0.06), Vector3(sx * (hw - 0.025), 0.555, -0.03), top_m)
		Mk.box(k, Vector3(0.006, 1.11, 0.014), Vector3(sx * (hw - 0.025), 0.555, -0.463), brass)
	# 1.26.4: 받침판 밑은 닫힌 수납장 (호두나무 미닫이 여섯, 놋쇠 손잡이 홈, 문 사이 금), 위 턱 밑의 작업 등 띠가 작업대를 비춘다.
	# 가운데 한 칸만 열린 표 칸 (표 묶음)
	Mk.box(k, Vector3(L2, 0.03, 0.34), Vector3(0, ws - 0.015, -0.208), bk.oak)
	Mk.box(k, Vector3(L2, 0.29, 0.02), Vector3(0, 0.9, -0.37), bk.walnut)
	var dw := (L2 - 0.02) / 6.0
	for i in 6:
		var dx := -L2 / 2.0 + 0.01 + dw * (i + 0.5)
		if i == 3:
			Mk.box(k, Vector3(dw - 0.006, 0.012, 0.3), Vector3(dx, 0.892, -0.21), bk.walnut)
			for j in 3:
				Mk.box(k, Vector3(0.2, 0.024, 0.09), Vector3(dx - 0.2 + j * 0.2, 0.916, -0.2), Mk.mat(Color("#f7f5ef"), 0.7))
				Mk.box(k, Vector3(0.022, 0.025, 0.092), Vector3(dx - 0.2 + j * 0.2, 0.916, -0.2), Mk.mat(Color("#c8a24a"), 0.6))
			for j in 4:
				Mk.cyl(k, 0.045, 0.06, Vector3(dx - 0.25 + j * 0.16, ws + 0.045, -0.2), Mk.mat(Color("#f2efe6"), 0.6), Vector3(90, 0, 0), -1.0, 18)
				Mk.cyl(k, 0.015, 0.062, Vector3(dx - 0.25 + j * 0.16, ws + 0.045, -0.2), Mk.mat(Color("#8c1622"), 0.5), Vector3(90, 0, 0), -1.0, 10)
			continue
		var ov := 0.006 if i % 2 == 0 else 0.0
		Mk.box(k, Vector3(dw - 0.004, 0.27, 0.018), Vector3(dx, ws + 0.145, -0.045 + ov), bk.walnut)
		Mk.box(k, Vector3(dw - 0.04, 0.004, 0.002), Vector3(dx, ws + 0.27, -0.035 + ov), Mk.mat(Color("#2a1f18"), 0.7))
		Mk.box(k, Vector3(0.016, 0.09, 0.008), Vector3(dx + (dw / 2.0 - 0.05) * (1.0 if i % 2 == 0 else -1.0), ws + 0.16, -0.033 + ov), brass)
	Mk.box(k, Vector3(L2, 0.024, 0.02), Vector3(0, 1.048, -0.05), bk.walnut)
	Mk.box(k, Vector3(L2 - 0.1, 0.006, 0.014), Vector3(0, 1.032, -0.04), Mk.glow(Color("#fff1d6"), 1.4))
	# 참나무 작업대 (둥근 앞 모서리)
	Mk.box(k, Vector3(L2, 0.03, 0.38), Vector3(0, ws - 0.015, 0.17), bk.oak)
	Mk.soft(k, Vector3(L2, 0.04, 0.04), Vector3(0, ws - 0.02, hd - 0.02), bk.walnut, 0.015)
	# 밑: 컴퓨터 장 (왼쪽, 바람 구멍 문, 파란 불)과 서랍장 (오른쪽, 호두나무 앞 · 놋쇠 손잡이 · 맨 위 열쇠)
	var pc := Vector3(-1.62, 0.0, 0.08)
	Mk.box(k, Vector3(0.5, 0.66, 0.6), pc + Vector3(0, 0.39, 0), bk.walnut)
	Mk.box(k, Vector3(0.46, 0.06, 0.54), pc + Vector3(0, 0.03, -0.02), dark)
	Mk.box(k, Vector3(0.46, 0.56, 0.006), pc + Vector3(0, 0.41, 0.303), Mk.mat(Color("#2a2725"), 0.6))
	for i in 14:
		Mk.box(k, Vector3(0.38, 0.008, 0.002), pc + Vector3(0, 0.2 + i * 0.03, 0.3065), blk)
	Mk.box(k, Vector3(0.012, 0.12, 0.016), pc + Vector3(0.2, 0.45, 0.313), brass)
	Mk.cyl(k, 0.006, 0.003, pc + Vector3(-0.19, 0.66, 0.3065), Mk.glow(Color("#4aa3ff"), 2.0), Vector3(90, 0, 0), -1.0, 10)
	var dc := Vector3(1.3, 0.0, 0.08)
	Mk.box(k, Vector3(0.48, 0.66, 0.6), dc + Vector3(0, 0.39, 0), bk.walnut)
	Mk.box(k, Vector3(0.44, 0.06, 0.54), dc + Vector3(0, 0.03, -0.02), dark)
	for i in 3:
		var dy := 0.13 + i * 0.19
		Mk.box(k, Vector3(0.46, 0.175, 0.016), dc + Vector3(0, dy + 0.09, 0.308), bk.walnut)
		Mk.box(k, Vector3(0.14, 0.012, 0.012), dc + Vector3(0, dy + 0.15, 0.322), brass)
		for e: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(0.01, 0.012, 0.02), dc + Vector3(e * 0.065, dy + 0.15, 0.314), brass)
	Mk.cyl(k, 0.008, 0.004, dc + Vector3(0.17, 0.62, 0.318), brass, Vector3(90, 0, 0), -1.0, 12)
	# 발 받침 봉과 선 바구니 (작업대 밑 안쪽)
	Mk.cyl(k, 0.012, 2.42, Vector3(-0.16, 0.15, 0.03), brass, Vector3(0, 0, 90), -1.0, 12)
	for bx2: float in [-1.0, 0.7]:
		Mk.box(k, Vector3(0.024, 0.15, 0.024), Vector3(bx2, 0.075, 0.03), brass)
	Mk.box(k, Vector3(1.6, 0.06, 0.12), Vector3(-0.1, ws - 0.07, -0.3), blk)
	for i in 3:
		Mk.cyl(k, 0.006, 1.55, Vector3(-0.1, ws - 0.055, -0.33 + i * 0.03), Mk.mat([Color("#1d1e21"), Color("#2f4f8a"), Color("#7d8187")][i], 0.6), Vector3(0, 0, 90), -1.0, 8)
	# 앞면의 금속 이름 글자 판
	var plate := Vector3(-0.9, 0.68, -hd - 0.026)
	Mk.box(k, Vector3(1.3, 0.2, 0.012), plate, Mk.mat(Color("#1f1d1b"), 0.5, 0.3))
	bk._txt(k, "골목 문화회관 안내", plate + Vector3(0, 0.01, -0.0065), 1.16, 0.1, Color("#d9b77a"), null, false, 180.0)
	bk._txt(k, "공연 안내 · 분실물 · 휠체어 빌리기", plate + Vector3(0, -0.06, -0.0065), 1.1, 0.034, Color("#b9b2a5"), Mk.font_r, false, 180.0)
	# 선 구멍 (작업대 뒤쪽) 둘
	for gx: float in [-1.0, 0.75]:
		Mk.cyl(k, 0.032, 0.006, Vector3(gx, ws + 0.001, 0.06), blk, Vector3.ZERO, -1.0, 20)
		Mk.cyl(k, 0.022, 0.007, Vector3(gx, ws + 0.002, 0.06), Mk.mat(Color("#070708"), 0.9), Vector3.ZERO, -1.0, 16)
	# --- 손님 쪽 받침판 위 ---
	var tt := 1.11
	Mk.box(k, Vector3(0.36, 0.11, 0.008), Vector3(-0.2, tt + 0.055, -0.37), Mk.glass(Color(0.95, 0.97, 1.0, 0.35)), Vector3(-12, 0, 0))
	bk._txt(k, "안내", Vector3(-0.2, tt + 0.055, -0.376), 0.24, 0.06, Color("#2b2d31"), null, true, 180.0)
	Mk.cyl(k, 0.045, 0.012, Vector3(0.55, tt + 0.006, -0.32), dark, Vector3.ZERO, -1.0, 18)
	Mk.sph(k, 0.04, Vector3(0.55, tt + 0.012, -0.32), bk.chrome, Vector3(1, 0.7, 1), 16)
	Mk.cyl(k, 0.006, 0.012, Vector3(0.55, tt + 0.045, -0.32), bk.chrome, Vector3.ZERO, -1.0, 8)
	# 카드 단말기 (돌아가는 받침 위, 손님 쪽을 본다): 화면 · 단추 · 카드 꽂는 틈
	var ct := Node3D.new()
	ct.position = Vector3(0.2, tt, -0.28)
	ct.rotation_degrees = Vector3(0, 180.0, 0)
	k.add_child(ct)
	Mk.cyl(ct, 0.045, 0.015, Vector3(0, 0.0075, 0), blk, Vector3.ZERO, -1.0, 18)
	Mk.box(ct, Vector3(0.018, 0.05, 0.018), Vector3(0, 0.035, 0), blk)
	var tm := Node3D.new()
	tm.position = Vector3(0, 0.07, 0)
	tm.rotation_degrees.x = -30.0
	ct.add_child(tm)
	Mk.soft(tm, Vector3(0.085, 0.022, 0.17), Vector3.ZERO, plast, 0.008)
	Mk.box(tm, Vector3(0.062, 0.002, 0.05), Vector3(0, 0.0115, -0.045), Mk.glow(Color("#8fd0ff"), 0.5))
	for i in 12:
		Mk.box(tm, Vector3(0.014, 0.003, 0.01), Vector3(-0.02 + (i % 3) * 0.02, 0.0115, 0.0 + floori(i / 3.0) * 0.016), Mk.mat(Color("#d8d8d4"), 0.4))
	Mk.box(tm, Vector3(0.06, 0.004, 0.003), Vector3(0, 0.006, 0.086), Mk.mat(Color("#070708"), 0.9))
	# 예매 안내 꽂이 (기운 아크릴판, QR 무늬)
	var qa := Vector3(-0.85, tt, -0.3)
	Mk.box(k, Vector3(0.14, 0.01, 0.08), qa + Vector3(0, 0.005, 0), Mk.glass(Color(0.95, 0.97, 1.0, 0.35)))
	Mk.box(k, Vector3(0.13, 0.19, 0.004), qa + Vector3(0, 0.1, 0.01), Mk.mat(Color("#f6f3ea"), 0.6), Vector3(-10, 0, 0))
	Mk.box(k, Vector3(0.07, 0.07, 0.001), qa + Vector3(0, 0.08, 0.006), _qr(), Vector3(-10, 0, 0))
	bk._txt(k, "공연 예매 · 좌석 안내", qa + Vector3(0, 0.165, -0.004), 0.12, 0.02, Color("#2b2d31"), null, false, 170.0)
	# 손 소독제 (펌프 병), 사탕 그릇
	var hs := Vector3(-1.45, tt, -0.3)
	Mk.cyl(k, 0.032, 0.14, hs + Vector3(0, 0.07, 0), Mk.glass(Color(0.85, 0.95, 1.0, 0.45)), Vector3.ZERO, -1.0, 16)
	Mk.cyl(k, 0.026, 0.1, hs + Vector3(0, 0.055, 0), Mk.mat(Color("#cfe8f2"), 0.2), Vector3.ZERO, -1.0, 14)
	Mk.cyl(k, 0.014, 0.04, hs + Vector3(0, 0.16, 0), Mk.mat(Color("#f2f2ee"), 0.4), Vector3.ZERO, -1.0, 10)
	Mk.box(k, Vector3(0.05, 0.012, 0.014), hs + Vector3(0, 0.18, -0.018), Mk.mat(Color("#f2f2ee"), 0.4))
	var cb := Vector3(-1.15, tt, -0.32)
	Mk.cyl(k, 0.075, 0.045, cb + Vector3(0, 0.0225, 0), Mk.glass(Color(0.95, 0.97, 1.0, 0.4)), Vector3.ZERO, 0.05, 20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1244
	for i in 9:
		var a := TAU * i / 9.0
		Mk.sph(k, 0.012, cb + Vector3(cos(a) * 0.035 * (0.4 + (i % 3) * 0.3), 0.03 + (i % 2) * 0.008, sin(a) * 0.035), Mk.mat([Color("#c8323d"), Color("#e2a531"), Color("#2f9e55"), Color("#f2f2ee")][i % 4], 0.3), Vector3(1.4, 0.8, 1.0), 8)
	# 안내 책자 꽂이 (1.26.2: 기운 아크릴 세 칸, 칸마다 다른 책자)
	var bq := Vector3(1.53, tt, -0.3)
	Mk.box(k, Vector3(0.56, 0.008, 0.16), bq + Vector3(0, 0.004, 0), Mk.glass(Color(0.95, 0.97, 1.0, 0.4)))
	for i in 3:
		var bx := bq + Vector3(-0.18 + i * 0.18, 0.0, 0.0)
		var pq := Node3D.new()
		pq.position = bx + Vector3(0, 0.008, 0.03)
		pq.rotation_degrees.x = 14.0
		k.add_child(pq)
		Mk.box(pq, Vector3(0.16, 0.22, 0.004), Vector3(0, 0.11, 0.022), Mk.glass(Color(0.95, 0.97, 1.0, 0.35)))
		Mk.box(pq, Vector3(0.16, 0.08, 0.004), Vector3(0, 0.04, -0.012), Mk.glass(Color(0.95, 0.97, 1.0, 0.35)))
		Mk.box(pq, Vector3(0.16, 0.006, 0.034), Vector3(0, 0.003, 0.005), Mk.glass(Color(0.95, 0.97, 1.0, 0.35)))
		Mk.box(pq, Vector3(0.145, 0.2, 0.012), Vector3(0, 0.106, 0.008), Mk.mat([Color("#16285e"), Color("#8c1622"), Color("#2f5a3a")][i], 0.6))
		Mk.box(pq, Vector3(0.12, 0.035, 0.001), Vector3(0, 0.165, 0.0015), Mk.mat(Color("#f3ece0"), 0.6))
		Mk.box(pq, Vector3(0.09, 0.05, 0.001), Vector3(0, 0.09, 0.0015), Mk.mat([Color("#c9b48a"), Color("#e9c7a0"), Color("#b8c9a8")][i], 0.7))
		bk._txt(pq, ["공연 안내", "겨울 음악회", "골목 지도"][i], Vector3(0, 0.165, 0.0008), 0.11, 0.018, Color("#2b2723"), null, true, 180.0)
	# --- 직원 쪽 작업대 ---
	# 1.26.4: 받침대에 선 모니터 둘 (직원 의자 쪽으로 조금씩 돌렸다). 화면은 실제 컴퓨터처럼 움직인다 (aud_desk.gd)
	desk.desk_at = at
	desk.monitor(k, Vector3(-0.62, ws, 0.12), deg_to_rad(10.0), 0)
	desk.monitor(k, Vector3(0.02, ws, 0.12), deg_to_rad(-10.0), 1)
	# 화면 모서리의 붙임쪽지 둘
	Mk.box(k, Vector3(0.06, 0.06, 0.002), Vector3(-1.0, ws + 0.002, 0.36), Mk.mat(Color("#f5d76e"), 0.8), Vector3(-90, 0, 6))
	Mk.box(k, Vector3(0.06, 0.06, 0.002), Vector3(0.32, ws + 0.002, 0.36), Mk.mat(Color("#f2a7b8"), 0.8), Vector3(-90, 0, -4))
	# 모니터 뒤 작은 화분
	Mk.cyl(k, 0.04, 0.07, Vector3(0.42, ws + 0.035, 0.03), Mk.mat(Color("#e8e2d4"), 0.6), Vector3.ZERO, 0.034, 14)
	for i in 5:
		var an := TAU * i / 5.0
		Mk.sph(k, 0.028, Vector3(0.42 + cos(an) * 0.02, ws + 0.1 + (i % 2) * 0.015, 0.03 + sin(an) * 0.02), Mk.mat(Color("#4f8a4a"), 0.7), Vector3(1, 0.7, 1), 8)
	# 키보드 · 마우스와 깔개
	var kb := Vector3(-0.3, ws, 0.27)
	Mk.box(k, Vector3(0.44, 0.018, 0.14), kb + Vector3(0, 0.009, 0), Mk.mat(Color("#1d1e21"), 0.5))
	for row in 4:
		for c in 13:
			Mk.box(k, Vector3(0.026, 0.008, 0.024), kb + Vector3(-0.18 + c * 0.03, 0.022, -0.045 + row * 0.03), Mk.mat(Color("#2e3034"), 0.45))
	Mk.box(k, Vector3(0.22, 0.003, 0.18), Vector3(0.1, ws + 0.0015, 0.27), Mk.mat(Color("#2b2f36"), 0.9))
	Mk.sph(k, 0.032, Vector3(0.1, ws + 0.012, 0.27), Mk.mat(Color("#1d1e21"), 0.35), Vector3(0.9, 0.5, 1.4), 12)
	# 전화기 (받침 · 수화기 · 단추 · 작은 화면)
	var ph := Vector3(0.55, ws, 0.18)
	Mk.box(k, Vector3(0.2, 0.05, 0.2), ph + Vector3(0, 0.025, 0), plast, Vector3(-10, 0, 0))
	Mk.soft(k, Vector3(0.05, 0.04, 0.2), ph + Vector3(-0.07, 0.065, 0.0), plast, 0.015)
	for i in 12:
		Mk.box(k, Vector3(0.018, 0.006, 0.014), ph + Vector3(0.0 + (i % 3) * 0.026, 0.054 + int(i / 3.0) * 0.0035, 0.02 + int(i / 3.0) * 0.02), Mk.mat(Color("#d8d8d4"), 0.4), Vector3(-10, 0, 0))
	Mk.box(k, Vector3(0.08, 0.004, 0.035), ph + Vector3(0.03, 0.052, -0.06), Mk.glow(Color("#9fc6a8"), 0.6), Vector3(-10, 0, 0))
	Mk.tube(k, [ph + Vector3(-0.07, 0.05, 0.1), ph + Vector3(-0.09, 0.02, 0.13), ph + Vector3(-0.05, 0.004, 0.16), ph + Vector3(0.02, 0.004, 0.12)], 0.004, blk)
	# 표 인쇄기: 몸통, 뚜껑 금, 앞 위의 종이 틈과 나온 표, 불
	var tp := Vector3(1.0, ws, 0.12)
	Mk.soft(k, Vector3(0.18, 0.13, 0.22), tp + Vector3(0, 0.065, 0), Mk.mat(Color("#3a3d42"), 0.5), 0.015)
	Mk.box(k, Vector3(0.182, 0.003, 0.15), tp + Vector3(0, 0.1, -0.02), blk)
	Mk.box(k, Vector3(0.1, 0.004, 0.01), tp + Vector3(0, 0.131, 0.06), Mk.mat(Color("#070708"), 0.9))
	Mk.box(k, Vector3(0.08, 0.002, 0.13), tp + Vector3(0, 0.15, 0.115), Mk.mat(Color("#f7f5ef"), 0.7), Vector3(-25, 0, 0))
	Mk.box(k, Vector3(0.06, 0.0005, 0.02), tp + Vector3(0, 0.152, 0.12), Mk.mat(Color("#8c1622"), 0.6), Vector3(-25, 0, 0))
	Mk.sph(k, 0.004, tp + Vector3(0.07, 0.11, 0.111), Mk.glow(Color("#3ddc84"), 2.0), Vector3.ONE, 6)
	# 바코드 읽개 (받침에 꽂혀 있다)
	var sc := Vector3(1.32, ws, 0.25)
	Mk.cyl(k, 0.04, 0.02, sc + Vector3(0, 0.01, 0), blk, Vector3.ZERO, -1.0, 16)
	var gun := Node3D.new()
	gun.position = sc + Vector3(0, 0.09, 0)
	gun.rotation_degrees.x = -35.0
	k.add_child(gun)
	Mk.soft(gun, Vector3(0.04, 0.12, 0.045), Vector3(0, -0.03, 0), blk, 0.012)
	Mk.soft(gun, Vector3(0.06, 0.045, 0.09), Vector3(0, 0.04, -0.03), blk, 0.012)
	Mk.box(gun, Vector3(0.05, 0.03, 0.002), Vector3(0, 0.04, -0.076), Mk.glow(Color("#ff3a2a"), 0.8))
	Mk.tube(k, [sc + Vector3(0, 0.03, 0.03), sc + Vector3(0.03, 0.004, 0.08), sc + Vector3(-0.08, 0.004, 0.14)], 0.004, blk)
	# 무전기 충전대 (무전기 둘, 불)
	var rc := Vector3(1.62, ws, 0.12)
	Mk.box(k, Vector3(0.14, 0.04, 0.1), rc + Vector3(0, 0.02, 0), plast)
	for i in 2:
		var wx := rc + Vector3(-0.035 + i * 0.07, 0.04, 0)
		Mk.soft(k, Vector3(0.05, 0.15, 0.035), wx + Vector3(0, 0.075, 0), Mk.mat(Color("#1a1b1e"), 0.5), 0.008)
		Mk.box(k, Vector3(0.036, 0.03, 0.002), wx + Vector3(0, 0.11, 0.0185), Mk.glow(Color("#79efdd"), 0.4))
		Mk.cyl(k, 0.006, 0.09, wx + Vector3(0.012, 0.195, -0.005), blk, Vector3.ZERO, -1.0, 8)
		Mk.sph(k, 0.005, wx + Vector3(0, -0.012, 0.051), Mk.glow(Color("#3ddc84"), 2.0), Vector3.ONE, 6)
	# 1.24.4: 이 무전기도 들고 다닐 수 있다 (상황실 충전기와 같은 무전기)
	var kw := Mk.world_of(k)
	fl._usable("radio:aud_desk", Vector3(0.22, 0.3, 0.18), kw * (rc + Vector3(0, 0.12, 0)), rad_to_deg(kw.basis.get_euler().y))
	# 서류 받침 두 칸 (검은 철망), 위 칸 서류
	var dt := Vector3(-1.2, ws, 0.14)
	for lv in 2:
		var ly := 0.012 + lv * 0.09
		Mk.box(k, Vector3(0.26, 0.006, 0.34), dt + Vector3(0, ly, 0), blk)
		for sx: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(0.006, 0.05, 0.34), dt + Vector3(sx * 0.13, ly + 0.025, 0), blk)
		Mk.box(k, Vector3(0.26, 0.03, 0.006), dt + Vector3(0, ly + 0.018, 0.17), blk)
		for i in 3:
			Mk.box(k, Vector3(0.21, 0.003, 0.297), dt + Vector3(0, ly + 0.006 + i * 0.004, -0.01), Mk.mat(Color("#f5f3ee"), 0.8), Vector3(0, i * 3.0 - 3.0, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Mk.box(k, Vector3(0.008, 0.1, 0.008), dt + Vector3(sx * 0.125, 0.06, sz * 0.165), blk)
	# 스탠드 (받침 · 접힌 팔 · 납작한 등머리)
	var lp := Vector3(-1.72, ws, 0.06)
	Mk.cyl(k, 0.06, 0.015, lp + Vector3(0, 0.0075, 0), blk, Vector3.ZERO, -1.0, 20)
	Mk.tube(k, [lp + Vector3(0, 0.015, 0), lp + Vector3(0.02, 0.3, -0.03), lp + Vector3(0.2, 0.42, 0.06)], 0.008, blk)
	var lh := Node3D.new()
	lh.position = lp + Vector3(0.26, 0.41, 0.09)
	lh.rotation_degrees = Vector3(-8, -30, 0)
	k.add_child(lh)
	Mk.soft(lh, Vector3(0.18, 0.018, 0.045), Vector3.ZERO, blk, 0.006)
	Mk.box(lh, Vector3(0.16, 0.002, 0.03), Vector3(0, -0.0095, 0), Mk.glow(Color("#fff4dc"), 1.4))
	var task_light := OmniLight3D.new()
	k.add_child(task_light)
	task_light.position = lp + Vector3(0.2, 0.38, 0.08)
	task_light.light_color = Color("#ffe7c1")
	task_light.omni_range = 2.0
	task_light.light_energy = 0.65
	task_light.visible = false
	desk.task_lamp = task_light
	# 펜꽂이 · 컵
	Mk.cyl(k, 0.035, 0.1, Vector3(-0.95, ws + 0.05, 0.05), Mk.mat(Color("#2b2d31"), 0.5), Vector3.ZERO, -1.0, 14)
	for i in 3:
		Mk.cyl(k, 0.004, 0.14, Vector3(-0.95 + (i - 1) * 0.012, ws + 0.11, 0.05), Mk.mat([Color("#1d1e21"), Color("#2a4a8a"), Color("#c8323d")][i], 0.5), Vector3(0, 0, (i - 1) * 6.0), -1.0, 6)
	bk._cup(k, Vector3(0.82, ws, 0.32))
	var props := [qa + Vector3(0, 0.1, 0), hs + Vector3(0, 0.1, 0), cb + Vector3(0, 0.04, 0),
		Vector3(0.2, tt + 0.08, -0.28), tp + Vector3(0, 0.1, 0), sc + Vector3(0, 0.1, 0),
		lp + Vector3(0, 0.2, 0), dt + Vector3(0, 0.1, 0), kb + Vector3(0, 0.02, 0),
		bq + Vector3(0, 0.12, 0), ph + Vector3(0, 0.08, 0), Vector3(0.82, ws + 0.07, 0.32)]
	for j in props.size():
		fl._usable("fx:idesk:prop:%d" % j, Vector3(0.13, 0.15, 0.13), kw * (props[j] as Vector3), rad_to_deg(kw.basis.get_euler().y))
	# 발밑 휴지통
	Mk.cyl(k, 0.12, 0.3, Vector3(0.75, 0.15, 0.25), bk.walnut, Vector3.ZERO, 0.11, 18)
	Mk.part(k, Annex.ring_mesh(0.123, 0.123, 0.008, 0.03, 18), Vector3(0.75, 0.29, 0.25), Mk.mat(Color("#1a1b1e"), 0.5))
	Mk.cyl(k, 0.108, 0.004, Vector3(0.75, 0.3, 0.25), Mk.mat(Color("#1a1b1e"), 0.5), Vector3.ZERO, -1.0, 18)
	_blk(Vector3(hw * 2.0 + 0.06, 1.12, 0.88), at + Vector3(0, 0.56, -0.04))
	_task_chair(r, at + Vector3(-0.3, 0, 0.85), 0.0)
	_sit(at + Vector3(-0.3, 0, 0.85), 0.0, at + Vector3(-0.3, 0, 1.45))


## 1.24.4: QR 무늬 (안내 꽂이의 예매 안내)
func _qr() -> StandardMaterial3D:
	var img := Image.create(29, 29, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2412
	for y in 29:
		for x in 29:
			var fin := (x < 7 and y < 7) or (x > 21 and y < 7) or (x < 7 and y > 21)
			if fin:
				var cx := x % 22 if x > 21 else x
				var cy := y % 22 if y > 21 else y
				var ring := cx == 0 or cx == 6 or cy == 0 or cy == 6 or (cx >= 2 and cx <= 4 and cy >= 2 and cy <= 4)
				if ring:
					img.set_pixel(x, y, Color.BLACK)
			elif rng.randf() < 0.48:
				img.set_pixel(x, y, Color.BLACK)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.7
	return m


## 1.24.4: 안내 데스크 둘째 모니터: 대강당 1층 좌석 (팔린 자리 · 빈자리)
func _pg_desk_seats(cv: Control) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#f4f5f7"))
	cv.draw_rect(Rect2(0, 0, cv.size.x, 34), Color("#16285e"))
	_t(cv, Vector2(14, 24), "좌석 현황 · 대강당 1층", 16, Color("#f3ece0"))
	_t(cv, Vector2(cv.size.x - 150, 24), "남은 자리 96", 15, Color("#e8c37a"))
	cv.draw_rect(Rect2(cv.size.x / 2.0 - 120, 48, 240, 14), Color("#c9ccd0"))
	_t(cv, Vector2(cv.size.x / 2.0 - 18, 60), "무대", 12, Color("#3a3d42"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for row in 9:
		for c in 24:
			if c == 5 or c == 18:
				continue
			var p := Vector2(40 + c * 19.5, 80 + row * 22)
			var sold := rng.randf() < 0.55 - row * 0.03
			cv.draw_rect(Rect2(p, Vector2(15, 15)), Color("#c8323d") if sold else Color("#7fb48f"))
	cv.draw_rect(Rect2(40, cv.size.y - 22, 12, 12), Color("#c8323d"))
	_t(cv, Vector2(58, cv.size.y - 12), "예매됨", 12, Color("#3a3d42"))
	cv.draw_rect(Rect2(120, cv.size.y - 22, 12, 12), Color("#7fb48f"))
	_t(cv, Vector2(138, cv.size.y - 12), "빈자리", 12, Color("#3a3d42"))


## 1.24.2: 벽에서 띄워 다는 세로 현수막 (위 · 아래 봉, 벽 받침 둘)
func _banner(p: Node3D, at: Vector3, n: Vector3, w: float, h: float, col: Color, title: String, sub: String) -> void:
	var k: Node3D = bk._on(p, at, n)
	var steel := Mk.mat(Color("#2b2e33"), 0.45, 0.5)
	Mk.box(k, Vector3(w, h, 0.006), Vector3(0, 0, 0.16), Mk.fabric(col))
	for sy: float in [-1.0, 1.0]:
		Mk.cyl(k, 0.016, w + 0.08, Vector3(0, sy * (h / 2.0 + 0.01), 0.16), steel, Vector3(0, 0, 90), -1.0, 10)
		for sx: float in [-1.0, 1.0]:
			Mk.cyl(k, 0.01, 0.16, Vector3(sx * (w / 2.0 - 0.06), sy * (h / 2.0 + 0.01), 0.08), steel, Vector3(90, 0, 0), -1.0, 8)
			Mk.cyl(k, 0.03, 0.01, Vector3(sx * (w / 2.0 - 0.06), sy * (h / 2.0 + 0.01), 0.005), steel, Vector3(90, 0, 0), -1.0, 12)
	bk._txt(k, title.replace(" ", "\n"), Vector3(0, h * 0.18, 0.164), w * 0.75, h * 0.5, Color("#f3ece0"), null, true)
	bk._txt(k, sub, Vector3(0, -h * 0.32, 0.164), w * 0.8, 0.16, Color("#e8c37a"), null, true)


## 1.24.2: 층별 안내판 (위: 층마다 있는 곳, 아래: 1층 · 2층 안내도)
func _pg_dir(cv: Control) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#1f2430"))
	cv.draw_rect(Rect2(0, 0, cv.size.x, 70), Color("#2b3344"))
	_t(cv, Vector2(30, 48), "층별 안내", 34, Color("#f3ece0"))
	_t(cv, Vector2(cv.size.x - 30, 48), "골목 문화회관", 20, Color("#e8c37a"), 2)
	var rows := [["2F", "관계자 전용 · 대기실 · 의상실 · 준비실 · 회의실", "부조종실 (관계자)"], ["1F", "로비 · 안내 데스크", "대강당 1층 (가 · 나 · 다 · 라 · 마 구역)"], ["1F", "소강당 (로비 오른쪽 복도)", "무대 뒤 · 분장실 (공연자 전용)"]]
	for i in rows.size():
		var y := 110.0 + i * 92.0
		cv.draw_rect(Rect2(30, y - 34, 70, 70), Color("#e8c37a") if i == 0 else Color("#7fa3c8"))
		_t(cv, Vector2(65, y + 12), str(rows[i][0]), 30, Color("#1f2430"), 1)
		_t(cv, Vector2(120, y - 4), str(rows[i][1]), 22, Color("#f3ece0"))
		_t(cv, Vector2(120, y + 26), str(rows[i][2]), 18, Color("#aab8cc"))
	# 안내도: 위가 북쪽 (무대), 아래가 정문
	var o := Vector2(40, 420)
	var s := 26.0
	var line := Color("#d8dde4")
	cv.draw_rect(Rect2(o, Vector2(20 * s, 8 * s)), Color("#2b3344"))
	cv.draw_rect(Rect2(o, Vector2(20 * s, 8 * s)), line, false, 2.0)
	cv.draw_rect(Rect2(o + Vector2(0, -6 * s), Vector2(20 * s, 6 * s)), Color("#3a2f3a"))
	cv.draw_rect(Rect2(o + Vector2(0, -6 * s), Vector2(20 * s, 6 * s)), line, false, 2.0)
	_t(cv, o + Vector2(10 * s, -3 * s), "대강당", 22, Color("#f3ece0"), 1)
	cv.draw_rect(Rect2(o + Vector2(20.4 * s, -4 * s), Vector2(2.6 * s, 12 * s)), Color("#2b3344"))
	_t(cv, o + Vector2(21.7 * s, -1 * s), "복도", 16, Color("#f3ece0"), 1)
	_t(cv, o + Vector2(10 * s, 4.6 * s), "로비", 22, Color("#f3ece0"), 1)
	cv.draw_rect(Rect2(o + Vector2(14.4 * s, 5.4 * s), Vector2(4 * s, 0.8 * s)), Color("#e8c37a"))
	_t(cv, o + Vector2(16.4 * s, 7.4 * s), "안내", 14, Color("#e8c37a"), 1)
	cv.draw_rect(Rect2(o + Vector2(0.0, 1.3 * s), Vector2(1.6 * s, 6.7 * s)), Color("#55607a"))
	_t(cv, o + Vector2(2.2 * s, 3.4 * s), "계단", 14, Color("#d8dde4"))
	cv.draw_rect(Rect2(o + Vector2(8 * s, 7.8 * s), Vector2(4 * s, 0.4 * s)), Color("#7fd18a"))
	_t(cv, o + Vector2(10 * s, 9.3 * s), "정문 (지금 계신 곳 가까이)", 16, Color("#7fd18a"), 1)
	for dx: float in [4.5, 14.5]:
		cv.draw_rect(Rect2(o + Vector2(dx * s, -0.3 * s), Vector2(1.8 * s, 0.6 * s)), Color("#e8c37a"))
	_t(cv, o + Vector2(20.8 * s, 1.8 * s), "→ 소강당", 14, Color("#d8dde4"))


## 1.24.2: 세워 둔 안내 화면: 공연 시간표 (aud_show의 일정)
func _pg_kiosk(cv: Control) -> void:
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#15213a"))
	cv.draw_rect(Rect2(0, 0, cv.size.x, 8), Color("#e8c37a"))
	_t(cv, Vector2(30, 70), "골목 문화회관", 22, Color("#e8c37a"))
	_t(cv, Vector2(30, 122), "공연 시간표", 40, Color("#f3ece0"))
	var y := 190.0
	for sh: Dictionary in Show.SHOWS:
		var at := int(sh.at)
		var days: Array = sh.days
		var when := "매일"
		if days.size() == 1:
			when = "%s요일" % str(Show.WEEK[int(days[0])])
		elif days.size() > 1:
			when = "월 ~ 토"
		var title := str(sh.title) if str(sh.title) != "" else Show.concert_title()
		cv.draw_line(Vector2(30, y - 34), Vector2(cv.size.x - 30, y - 34), Color("#34476a"), 1.5)
		_t(cv, Vector2(30, y), "%02d:%02d" % [int(at / 60.0), at % 60], 26, Color("#f3ece0"))
		_t(cv, Vector2(130, y - 4), title, 22, Color("#f3ece0"))
		_t(cv, Vector2(130, y + 22), "%s · %s" % [str(Show.HALL_NAME[int(sh.hall)]), when], 16, Color("#aab8cc"))
		y += 74.0
	_t(cv, Vector2(30, cv.size.y - 40), "문은 시작 30분 전에 열려요", 18, Color("#aab8cc"))


func _lobby() -> void:
	var r := _room()
	var stone := _tile_mat("aud_lobby", 3, Color("#ddd7cd"), Color("#aea495"), Color("#958e84"), 11, 0.3, 0.3)
	var granite: Material = Back._speckle("aud_granite", Color("#4a4643"), [Color("#2c2a28"), Color("#6c6661"), Color("#8f8880")])
	var paint: Material = bk.paint_w
	var walnut := Mk.mat(Color("#4a3426"), 0.55)
	var oak: Material = bk.oak
	var wal: Material = bk.walnut
	var ss: Material = bk.ss
	var alu: Material = bk.alu
	var gl := Mk.glass(Color(0.75, 0.85, 0.92, 0.18))
	var fr := Mk.mat(Color("#3a3d41"), 0.4, 0.6)
	var felt := Mk.mat(Color("#171615"), 0.95)
	var ink := Color("#f3ece0")
	# 바닥: 가운데 돌 타일 (60 cm), 벽을 따라 30 cm 짙은 화강석 띠, 문마다 문턱
	_span(r, -9.7, 9.7, L - 0.1, L, 16.75, 23.7, stone)
	for b: Array in [[-10.0, 10.0, 16.45, 16.75], [-10.0, 10.0, 23.7, 24.0], [-10.0, -9.7, 16.75, 23.7], [9.7, 10.0, 16.75, 23.7]]:
		_span(r, float(b[0]), float(b[1]), L - 0.1, L, float(b[2]), float(b[3]), granite)
	_span(r, 10.0, 10.3, L - 0.1, L + 0.003, 18.0, 19.6, granite)
	_span(r, -2.0, 2.0, L - 0.1, L + 0.003, 24.0, 24.3, alu)
	# 정문 앞 매트 (바닥에 묻힌 틀)
	_span(r, -1.8, 1.8, L - 0.01, L + 0.004, 22.4, 23.94, Mk.mat(Color("#2b2724"), 1.0))
	for zz: float in [22.39, 23.94]:
		_span(r, -1.81, 1.81, L - 0.01, L + 0.005, zz, zz + 0.012, alu)
	# 천장 (칠한 석고판)과 벽
	_span(r, -10.3, 10.3, CEIL, CEIL + 0.2, 16.2, 24.3, bk.ceil_w)
	_holed(r, "x", 24.0, 24.3, -10.3, 10.3, L, CEIL, [[-2.0, 2.0, L, L + 3.0]], paint)
	_holed(r, "z", 10.0, 10.3, 16.45, 24.0, L, CEIL, [[18.0, 19.6, L, L + 2.4]], paint)
	_span(r, -10.3, -10.0, L, CEIL, 16.45, 24.0, paint, true)
	var doors := [[-6.4, -4.6, L, L + 2.4], [4.6, 6.4, L, L + 2.4], [-6.4, -4.6, M, M + 2.4], [4.6, 6.4, M, M + 2.4], [-0.5, 0.5, M, M + 2.3]]
	_holed(r, "x", 16.2, 16.45, -10.0, 10.0, 0.0, CEIL, doors, walnut)
	_holed(r, "x", 16.45, 16.454, -10.0, 10.0, L, CEIL, doors, paint, false)
	# 1.24.4: 문은 닫혀 있다 (무대에서 보면 열린 문 너머 밝은 로비가 흰 판처럼 보였다). 가까이 가면 열리고 E로도 여닫는다
	for d: Array in doors:
		_door_set(r, float(d[0]), float(d[1]), float(d[2]), float(d[3]), float(d[1]) - float(d[0]) < 1.2, 16.2, 16.45, false, true)
		_hall_leaves(r, float(d[0]), float(d[1]), float(d[2]), float(d[3]))
	# 1층 북쪽 벽: 검은 펠트 위 참나무 살 (문선 사이, 소화전 · 소화기 자리는 비운다), 위 마감대, 돌 걸레받이
	for zn: Array in [[-10.0, -6.47], [-4.53, 4.53], [6.47, 10.0]]:
		var a0 := float(zn[0])
		var a1 := float(zn[1])
		_span(r, a0, a1, L + 0.1, L + 2.55, 16.454, 16.46, felt)
		var x := a0 + 0.045
		while x < a1 - 0.03:
			if absf(x - 8.35) > 0.42 and absf(x + 6.85) > 0.24:
				_span(r, x - 0.02, x + 0.02, L + 0.1, L + 2.55, 16.46, 16.485, oak)
			x += 0.07
		_span(r, a0, a1, L + 2.55, L + 2.61, 16.454, 16.5, wal)
		_span(r, a0, a1, L, L + 0.1, 16.454, 16.47, granite)
	for e: Array in [[7.93, 8.77], [-7.09, -6.61]]:
		for ex: float in [float(e[0]), float(e[1])]:
			_span(r, ex - 0.01, ex + 0.01, L + 0.1, L + 2.55, 16.46, 16.49, wal)
	# The lobby hydrant is built by FireSys. Keep the extinguisher cabinet clear of it and the door trim.
	bk._ext_cab(r, Vector3(-6.85, L, 16.46), Vector3(0, 0, 1))
	# 나머지 벽의 돌 걸레받이 (문 · 계단 자리는 끊는다)
	for s: Array in [[-6.37, -2.0, 23.984, 24.0], [2.0, 10.0, 23.984, 24.0]]:
		_span(r, float(s[0]), float(s[1]), L, L + 0.1, float(s[2]), float(s[3]), granite)
	for s: Array in [[16.45, 17.93], [19.67, 24.0]]:
		_span(r, 9.984, 10.0, L, L + 0.1, float(s[0]), float(s[1]), granite)
	_span(r, -10.0, -9.984, L, L + 0.1, 16.45, 17.785, granite)
	# 소강당 복도 문 (로비 쪽 문선)
	for s: Array in [[17.93, 18.0], [19.6, 19.67]]:
		_span(r, 9.985, 10.0, L, L + 2.47, float(s[0]), float(s[1]), fr)
	_span(r, 9.985, 10.0, L + 2.4, L + 2.47, 17.93, 19.67, fr)
	_span(r, 10.0, 10.3, L + 2.36, L + 2.4, 18.0, 19.6, fr)
	for s: Array in [[18.0, 18.04], [19.56, 19.6]]:
		_span(r, 10.0, 10.3, L, L + 2.4, float(s[0]), float(s[1]), fr)
	# --- 2층 복도: 슬래브 (아래는 흰 천장, 앞은 참나무 띠), 돌 바닥, 걸레받이, 유리 난간 ---
	_span(r, -10.0, 10.0, M - 0.36, M - 0.012, 16.45, 17.8, bk.ceil_w)
	_span(r, -10.0, 10.0, M - 0.012, M, 16.45, 17.8, stone)
	_span(r, SX.y, 10.0, M - 0.38, M + 0.002, 17.8, 17.83, oak)
	for s: Array in [[-10.0, -6.47], [-4.53, -0.57], [0.57, 4.53], [6.47, 10.0]]:
		_span(r, float(s[0]), float(s[1]), M, M + 0.1, 16.454, 16.47, granite)
	_span(r, -10.0, -9.984, M, M + 0.1, 16.45, 17.8, granite)
	_span(r, 9.984, 10.0, M, M + 0.1, 16.45, 17.8, granite)
	_span(r, SX.y, 10.0, M, M + 0.1, 17.7, 17.8, alu)
	var gx := SX.y + 0.02
	while gx < 9.98:
		var gx1 := minf(gx + 1.58, 9.98)
		_span(r, gx, gx1, M + 0.06, M + 1.0, 17.744, 17.756, gl)
		gx = gx1 + 0.02
	Mk.tube(r, [Vector3(SX.y, M + 1.02, 17.75), Vector3(10.0, M + 1.02, 17.75)], 0.025, ss)
	_blk(Vector3(10.0 - SX.y, 1.1, 0.1), Vector3((SX.y + 10.0) / 2.0, M + 0.55, 17.77))
	for x: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		bk._down(r, x, 17.12, M - 0.36, bk.led_w)
	for x: float in [-5.25, -1.75, 1.75, 5.25]:
		bk._sprk(r, x, 17.12, M - 0.36)
	bk._smoke(r, -8.8, 17.12, M - 0.36)
	bk._smoke(r, 8.8, 17.12, M - 0.36)
	bk._cctv(r, 9.2, 17.4, M - 0.36)
	for x: float in [-2.6, 2.6]:
		Mk.cyl(r, 0.1, 0.012, Vector3(x, M - 0.366, 17.12), Mk.mat(Color("#eeeeea"), 0.5), Vector3.ZERO, -1.0, 22)
		Mk.cyl(r, 0.085, 0.004, Vector3(x, M - 0.373, 17.12), Mk.mat(Color("#c9c8c3"), 0.7), Vector3.ZERO, -1.0, 22)
	# --- ㄱ자 계단: 남쪽 벽을 따라 서쪽으로 7단 → 서남쪽 참 → 서쪽 벽을 따라 북쪽으로 18단 (한 단 16.9 cm) ---
	var nose := Mk.mat(Color("#3a3835"), 0.85)
	for i in range(1, 8):
		var xa := ST_X0 - (i - 1) * ST_T1
		var xb := ST_X0 - i * ST_T1
		var h := L + i * ST_R
		_span(r, xb, xa, L, h, ST_Z1, 24.0, stone)
		_span(r, xa - 0.05, xa + 0.001, h - 0.002, h + 0.002, ST_Z1 + 0.02, 23.98, nose)
	_span(r, SX.x, SX.y, L, L + 8.0 * ST_R, ST_Z1, 24.0, stone)
	_span(r, SX.y - 0.05, SX.y + 0.001, L + 8.0 * ST_R - 0.002, L + 8.0 * ST_R + 0.002, ST_Z1 + 0.02, 23.98, nose)
	for j in range(1, 18):
		var za := ST_Z1 - (j - 1) * ST_T2
		var zc := ST_Z1 - j * ST_T2
		var h := L + (8 + j) * ST_R
		_span(r, SX.x, SX.y, L, h, zc, za, stone)
		_span(r, SX.x + 0.02, SX.y - 0.02, h - 0.002, h + 0.002, za - 0.05, za + 0.001, nose)
	# 계단 옆판 (칠), 그 위 참나무 띠, 옆에 붙인 유리 난간과 손잡이
	var yl := func(x: float) -> float: return L + ST_R + (ST_X0 - x) / ST_T1 * ST_R
	var yu := func(z: float) -> float: return L + 9.0 * ST_R + (ST_Z1 - z) / ST_T2 * ST_R
	var xs := ST_X0 + 0.03
	_plate4(r, [Vector3(xs, L, ST_Z1), Vector3(xs, float(yl.call(xs)) + 0.06, ST_Z1), Vector3(SX.y, float(yl.call(SX.y)) + 0.06, ST_Z1), Vector3(SX.y, L, ST_Z1)], Vector3(0, 0, -0.015), paint)
	_plate4(r, [Vector3(xs, float(yl.call(xs)) - 0.05, ST_Z1 - 0.015), Vector3(xs, float(yl.call(xs)) + 0.07, ST_Z1 - 0.015), Vector3(SX.y - 0.015, float(yl.call(SX.y)) + 0.07, ST_Z1 - 0.015), Vector3(SX.y - 0.015, float(yl.call(SX.y)) - 0.05, ST_Z1 - 0.015)], Vector3(0, 0, -0.01), oak)
	_plate4(r, [Vector3(SX.y, L, ST_Z1), Vector3(SX.y, float(yu.call(ST_Z1)) + 0.06, ST_Z1), Vector3(SX.y, M + 0.06, 17.8), Vector3(SX.y, L, 17.8)], Vector3(0.015, 0, 0), paint)
	_plate4(r, [Vector3(SX.y + 0.015, float(yu.call(ST_Z1)) - 0.05, ST_Z1 - 0.015), Vector3(SX.y + 0.015, float(yu.call(ST_Z1)) + 0.07, ST_Z1 - 0.015), Vector3(SX.y + 0.015, M + 0.07, 17.8), Vector3(SX.y + 0.015, M - 0.05, 17.8)], Vector3(0.01, 0, 0), oak)
	_span(r, SX.y - 0.015, SX.y + 0.015, L, L + 0.1, ST_Z1 - 0.03, ST_Z1, granite)
	_span(r, ST_X0 + 0.03, SX.y, L, L + 0.1, ST_Z1 - 0.03, ST_Z1 - 0.015, granite)
	_span(r, SX.y + 0.015, SX.y + 0.03, L, L + 0.1, 17.8, ST_Z1, granite)
	# 계단 밑 막음벽 (2층 복도 아래, 북쪽을 본다)
	_span(r, SX.x, SX.y, L, M - 0.36, 17.785, 17.8, paint, true)
	_span(r, SX.x + 0.016, SX.y + 0.015, L, L + 0.1, 17.769, 17.785, granite)
	for gp: Array in [[ST_X0 - 0.02, -7.4], [-7.38, SX.y + 0.02]]:
		var g0 := float(gp[0])
		var g1 := float(gp[1])
		_plate4(r, [Vector3(g0, float(yl.call(g0)) + 0.1, ST_Z1 - 0.03), Vector3(g0, float(yl.call(g0)) + 0.95, ST_Z1 - 0.03), Vector3(g1, float(yl.call(g1)) + 0.95, ST_Z1 - 0.03), Vector3(g1, float(yl.call(g1)) + 0.1, ST_Z1 - 0.03)], Vector3(0, 0, -0.012), gl)
	var zz0 := ST_Z1 - 0.02
	while zz0 > 17.85:
		var zz1 := maxf(zz0 - 1.16, 17.82)
		_plate4(r, [Vector3(SX.y + 0.03, float(yu.call(zz0)) + 0.1, zz0), Vector3(SX.y + 0.03, float(yu.call(zz0)) + 0.95, zz0), Vector3(SX.y + 0.03, float(yu.call(zz1)) + 0.95, zz1), Vector3(SX.y + 0.03, float(yu.call(zz1)) + 0.1, zz1)], Vector3(0.012, 0, 0), gl)
		for t2: float in [0.2, 0.8]:
			var cz := lerpf(zz0, zz1, t2)
			for dy: float in [0.25, 0.75]:
				Mk.cyl(r, 0.018, 0.03, Vector3(SX.y + 0.03, float(yu.call(cz)) + dy, cz), ss, Vector3(0, 0, 90), -1.0, 12)
		zz0 = zz1 - 0.02
	Mk.tube(r, [Vector3(ST_X0 + 0.08, float(yl.call(ST_X0)) + 1.0, ST_Z1 - 0.036), Vector3(SX.y + 0.036, float(yl.call(SX.y)) + 1.0, ST_Z1 - 0.036),
		Vector3(SX.y + 0.036, float(yu.call(ST_Z1)) + 1.0, ST_Z1 - 0.1), Vector3(SX.y + 0.036, M + 1.0, 17.82), Vector3(SX.y + 0.036, M + 1.02, 17.75)], 0.024, ss)
	# 벽 손잡이 (남쪽 벽 → 참 → 서쪽 벽, 아래 · 위로 30 cm 더)
	var wr := [Vector3(ST_X0 + 0.3, float(yl.call(ST_X0)) + 0.9, 23.93), Vector3(ST_X0, float(yl.call(ST_X0)) + 0.9, 23.93), Vector3(SX.y, float(yl.call(SX.y)) + 0.9, 23.93),
		Vector3(-9.93, L + 8.0 * ST_R + 0.9, 23.93), Vector3(-9.93, L + 8.0 * ST_R + 0.9, ST_Z1 + 0.2), Vector3(-9.93, float(yu.call(ST_Z1)) + 0.9, ST_Z1), Vector3(-9.93, M + 0.9, 17.8), Vector3(-9.93, M + 0.9, 17.5)]
	Mk.tube(r, wr, 0.022, ss)
	for i in wr.size() - 1:
		var a: Vector3 = wr[i]
		var b2: Vector3 = wr[i + 1]
		var steps := int(a.distance_to(b2) / 1.2)
		for s in range(0, steps + 1):
			var pt := a.lerp(b2, (s + 0.5) / (steps + 1.0))
			var out := Vector3(0, 0, 1) if pt.z > 23.5 else Vector3(-1, 0, 0)
			Mk.cyl(r, 0.009, 0.06, pt + out * 0.03 - Vector3(0, 0.02, 0), ss, Vector3(90, 0, 0) if out.z != 0.0 else Vector3(0, 0, 90), -1.0, 8)
	_blk(Vector3(0.1, M + 1.1 - L, ST_Z1 - 17.8), Vector3(SX.y + 0.03, (L + M + 1.1) / 2.0, (ST_Z1 + 17.8) / 2.0))
	_blk(Vector3(ST_X0 - SX.y + 0.05, 8.0 * ST_R + 1.1, 0.1), Vector3((ST_X0 + SX.y) / 2.0, L + (8.0 * ST_R + 1.1) / 2.0, ST_Z1 - 0.04))
	# --- 정문: 알루미늄 틀 (양 기둥 · 가운데 기둥 · 문 위 가로대 · 채광창), 닫힌 유리문 넷 (테, 당김 손잡이, 바닥 힌지 판) ---
	for s: Array in [[-2.0, -1.92], [-0.04, 0.04], [1.92, 2.0]]:
		_span(r, float(s[0]), float(s[1]), L, L + 3.0, 24.04, 24.26, fr)
	_span(r, -2.0, 2.0, L + 2.36, L + 2.46, 24.04, 24.26, fr)
	_span(r, -2.0, 2.0, L + 2.92, L + 3.0, 24.04, 24.26, fr)
	_span(r, -1.92, 1.92, L + 2.46, L + 2.92, 24.146, 24.154, gl)
	for lf: Array in [[-1.92, -0.985], [-0.975, -0.04], [0.04, 0.975], [0.985, 1.92]]:
		var a0 := float(lf[0])
		var a1 := float(lf[1])
		_span(r, a0, a0 + 0.07, L + 0.006, L + 2.355, 24.125, 24.175, fr)
		_span(r, a1 - 0.07, a1, L + 0.006, L + 2.355, 24.125, 24.175, fr)
		_span(r, a0 + 0.07, a1 - 0.07, L + 0.006, L + 0.17, 24.125, 24.175, fr)
		_span(r, a0 + 0.07, a1 - 0.07, L + 2.28, L + 2.355, 24.125, 24.175, fr)
		_span(r, a0 + 0.07, a1 - 0.07, L + 0.17, L + 2.28, 24.146, 24.154, gl)
		var meet := a1 if absf(a1) > 0.5 and absf(a1) < 1.0 else a0
		var hx := meet - 0.1 * signf(meet - (a0 + a1) / 2.0) * -1.0
		hx = meet + (0.11 if meet < (a0 + a1) / 2.0 else -0.11)
		Mk.cyl(r, 0.016, 0.7, Vector3(hx, L + 1.05, 24.06), ss, Vector3.ZERO, -1.0, 12)
		for hy: float in [0.75, 1.35]:
			Mk.cyl(r, 0.008, 0.06, Vector3(hx, L + hy, 24.095), ss, Vector3(90, 0, 0), -1.0, 8)
		var pv := a0 if absf(a0) > 1.5 or absf(a0) < 0.1 else a1
		_span(r, pv - 0.06 if pv > 0.0 else pv, pv if pv > 0.0 else pv + 0.06, L, L + 0.003, 24.06, 24.24, ss)
	_blk(Vector3(4.0, 3.0, 0.2), Vector3(0, L + 1.5, 24.15))
	fl._usable("aud_out", Vector3(3.8, 2.4, 0.12), O + Vector3(0, L + 1.2, 23.92))
	bk._exit_sign(r, Vector3(0, L + 3.25, 24.0), Vector3(0, 0, -1))
	# 바람막이 방: 화강석 바닥과 묻힌 매트, 흰 천장의 등 둘, 칠한 옆벽, 바깥 유리문, 그 너머 밤거리
	_span(r, -2.4, 2.4, L - 0.1, L, 24.3, 26.0, granite)
	_span(r, -1.7, 1.7, L - 0.01, L + 0.004, 24.45, 25.8, Mk.mat(Color("#2b2724"), 1.0))
	_span(r, -2.4, 2.4, L + 3.0, L + 3.1, 24.3, 26.0, bk.ceil_w)
	_span(r, -2.5, -2.4, L, L + 3.1, 24.3, 26.0, paint)
	_span(r, 2.4, 2.5, L, L + 3.1, 24.3, 26.0, paint)
	for x: float in [-1.0, 1.0]:
		bk._down(r, x, 25.15, L + 3.0, bk.led_w)
	for s: Array in [[-2.4, -2.32], [-0.04, 0.04], [2.32, 2.4]]:
		_span(r, float(s[0]), float(s[1]), L, L + 3.0, 25.93, 26.03, fr)
	_span(r, -2.4, 2.4, L + 2.36, L + 2.44, 25.93, 26.03, fr)
	_span(r, -2.4, 2.4, L + 2.92, L + 3.0, 25.93, 26.03, fr)
	_span(r, -2.32, 2.32, L, L + 3.0, 25.977, 25.983, gl)
	for s: Array in [[-1.18, -1.16], [1.16, 1.18]]:
		_span(r, float(s[0]), float(s[1]), L, L + 2.36, 25.95, 26.01, fr)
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
	# --- 안내 데스크, 뒤 벽의 "안내", 세워 둔 안내 화면, 층별 안내판 ---
	_info_desk(r, Vector3(6.4, L, 22.3))
	_span(r, 5.1, 8.1, L + 2.15, L + 2.75, 23.96, 24.0, wal)
	_lbl(r, "안내", Vector3(6.6, L + 2.45, 23.955), 2.4, 0.36, ink, 180.0)
	_kiosk(r, Vector3(3.3, L, 22.6), PI / 2.0, _page(Vector2i(360, 640), _pg_kiosk))
	var dir := _page(Vector2i(640, 760), _pg_dir)
	var dk: Node3D = bk._on(r, Vector3(10.0, L + 1.55, 17.2), Vector3(-1, 0, 0))
	Mk.box(dk, Vector3(1.24, 1.46, 0.03), Vector3(0, 0, 0.015), Mk.mat(Color("#2b2e33"), 0.45, 0.5))
	var dq := QuadMesh.new()
	dq.size = Vector2(1.18, 1.4)
	Mk.part(dk, dq, Vector3(0, 0, 0.031), dir)
	# 로비 TV (남쪽 벽, 부조종실 스위처가 내보내는 화면)
	_wall_tv(r, Vector3(-4.3, L + 2.65, 24.0), Vector3(0, 0, -1), 3.1, 1.74, _lobby_m)
	# 동쪽 벽의 포스터 셋 (빛나는 알루미늄 틀)과 그 위 세로 현수막 둘
	var posters := [_page(Vector2i(500, 700), _pg_concert), _page(Vector2i(500, 700), _pg_film), _page(Vector2i(500, 700), _pg_puppet)]
	for k in 3:
		var z := 20.6 + k * 1.3
		_span(r, 9.93, 10.0, L + 0.95, L + 2.45, z - 0.55, z + 0.55, alu)
		_span(r, 9.925, 9.93, L + 0.99, L + 2.41, z - 0.51, z + 0.51, Mk.glow(Color("#f6f1e6"), 0.8))
		_screen(r, Vector2(1.0, 1.4), Vector3(9.922, L + 1.7, z), posters[k], -90.0)
	_banner(r, Vector3(10.0, 7.4, 20.6), Vector3(-1, 0, 0), 1.4, 4.0, Color("#16285e"), "겨울 음악회", "대강당 · 12월")
	_banner(r, Vector3(10.0, 7.4, 22.9), Vector3(-1, 0, 0), 1.4, 4.0, Color("#8c1622"), "골목 영화제", "소강당 · 토요일")
	# 소파 둘 (문 쪽을 본다, 앉는다)과 양 끝 화분
	var cloth := Mk.fabric(Color("#3f4b53"))
	var pillow := Mk.fabric(Color("#c9a66b"))
	for sx: float in [-3.0, 3.0]:
		bk._sofa(r, Vector3(sx, L, 20.35), 0.0, 3, cloth, pillow)
		_plant(r, Vector3(sx * 1.6, L, 20.35), int(sx * 10.0) + 40)
	# 둥근 펜던트 등 셋과 줄
	var steel := Mk.mat(Color("#2b2e33"), 0.45, 0.5)
	for k in 3:
		var at := Vector3(-5.0 + k * 5.0, 8.7, 20.6)
		Mk.part(r, Annex.ring_mesh(1.0, 1.0, 0.09, 0.07), at, Mk.glow(Color("#fff0d6"), 1.6))
		for a in 3:
			var d := Vector3(sin(a * TAU / 3.0), 0, cos(a * TAU / 3.0)) * 0.95
			Mk.cyl(r, 0.004, CEIL - at.y, at + d + Vector3(0, (CEIL - at.y) / 2.0, 0), steel, Vector3.ZERO, -1.0, 4)
		Mk.cyl(r, 0.12, 0.03, Vector3(at.x, CEIL - 0.015, at.z), Mk.mat(Color("#eeeeea"), 0.5), Vector3.ZERO, -1.0, 20)
	# 천장: 매입 등, 스프링클러, 감지기, 점검구, 줄 모양 급기구
	for x: float in [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]:
		for z: float in [18.6, 23.2]:
			bk._down(r, x, z, CEIL, bk.led_w)
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		for z: float in [19.4, 22.4]:
			bk._sprk(r, x, z, CEIL)
	bk._smoke(r, -3.2, 21.0, CEIL)
	bk._smoke(r, 3.2, 21.0, CEIL)
	bk._hatch(r, 8.6, 21.0, CEIL, 0.6)
	_span(r, -8.0, 8.0, CEIL - 0.012, CEIL, 23.78, 23.86, Mk.mat(Color("#1e1f21"), 0.8))
	for k in 40:
		_span(r, -8.0 + k * 0.4 + 0.19, -8.0 + k * 0.4 + 0.21, CEIL - 0.014, CEIL - 0.012, 23.78, 23.86, Mk.mat(Color("#d8d8d4"), 0.5))
	# 큰 이름과 문 위의 안내판
	_lbl(r, "골목 문화회관", Vector3(0, 10.0, 16.47), 7.6, 0.72, ink)
	for s: Array in [[-5.5, L, "대강당 1층", "가 · 나 · 다"], [5.5, L, "대강당 1층", "다 · 라 · 마"], [-5.5, M, "2층 부조정실", "관계자 전용"], [5.5, M, "2층 부조정실", "관계자 전용"]]:
		var x := float(s[0])
		var y := float(s[1])
		var staff_sign := is_equal_approx(y, M)
		var sw := 2.7 if staff_sign else 1.8
		_span(r, x - sw / 2.0, x + sw / 2.0, y + 2.62, y + 3.12, 16.45, 16.5, Mk.mat(Color("#1d1e21"), 0.4))
		if staff_sign:
			_lbl(r, str(s[2]), Vector3(x, y + 2.97, 16.505), 2.4, 0.17, ink)
			_lbl(r, str(s[3]), Vector3(x, y + 2.73, 16.505), 1.7, 0.14, Color("#e8c37a"))
		else:
			_lbl(r, str(s[2]), Vector3(x - 0.3, y + 2.87, 16.505), 0.95, 0.24, ink)
			_lbl(r, str(s[3]), Vector3(x + 0.5, y + 2.87, 16.505), 0.6, 0.17, Color("#e8c37a"))
		var sign_side := 1.0 if x > 0.0 else -1.0
		_air_sign(Vector3(x + sign_side * (2.05 if staff_sign else 1.37), y + 2.87, 16.454), Vector3(0, 0, 1), 0.8, 0.34)
	_span(r, -0.7, 0.7, M + 2.45, M + 2.85, 16.45, 16.5, Mk.mat(Color("#1d1e21"), 0.4))
	_lbl(r, "부조종실", Vector3(0, M + 2.65, 16.505), 1.1, 0.24, ink)
	bk._plaque(r, Vector3(-1.4, M + 1.5, 16.47), Vector3(0, 0, 1), "통제구역", "관계자 외 출입 금지")
	_span(r, 9.95, 10.0, L + 2.6, L + 3.0, 18.0, 19.6, Mk.mat(Color("#1d1e21"), 0.4))
	_lbl(r, "소강당  →", Vector3(9.945, L + 2.8, 18.8), 1.3, 0.24, ink, -90.0)
	Mk.merge(r)
	_om(Vector3(-4.0, 8.0, 20.6), 10.0, 1.1)
	_om(Vector3(4.5, 8.0, 20.6), 10.0, 1.1)
	_om(Vector3(0.0, M - 0.8, 17.2), 6.0, 0.35)


# --- 대강당 -----------------------------------------------------------------------------------------

func _hall() -> void:
	var r := _room()
	var carpet := Back._speckle("aud_hall_carpet", Color("#58232a"), [Color("#3b151a"), Color("#6c2b33"), Color("#7a4a2c"), Color("#2c1215")])
	var dark := Mk.mat(Color("#231f1d"), 0.9)
	var felt := Mk.fabric(Color("#2a2524"))
	var nose := Mk.mat(Color("#8f8a82"), 0.35, 0.7)
	var nose_l := _gm(Color("#ffc46e"), 1.0, _glow_h)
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
	# 1.24.2: 통로 계단 끝마다 알루미늄 논슬립과 작은 발밑 띠 등 (통로에만)
	var aisles: Array = [[-10.0, sec_x0(0)]]
	for i in 4:
		aisles.append([sec_x0(i) + SEC_W, sec_x0(i + 1)])
	aisles.append([sec_x0(4) + SEC_W, 10.0])
	for k in range(1, RN + 1):
		var zr := R0 + k * RD
		var yr := k * RH if k < RN else L
		if k == RN:
			continue
		for ai: Array in aisles:
			var ax0 := float(ai[0]) + (0.03 if float(ai[0]) <= -10.0 else 0.0)
			var ax1 := float(ai[1]) - (0.03 if float(ai[1]) >= 10.0 else 0.0)
			_span(r, ax0, ax1, yr - 0.004, yr + 0.003, zr, zr + 0.05, nose)
			_span(r, ax0 + 0.05, ax1 - 0.05, yr - 0.03, yr - 0.012, zr - 0.003, zr, nose_l)
	# 옆 벽: 아래는 어두운 벽, 위는 나무판, 벽등 (객석 등과 함께 밝기가 바뀐다)
	var sconce := _gm(Color("#ffdcae"), 2.0, _glow_h)
	var down := _gm(Color("#fff0d8"), 2.2, _glow_h)
	for sx: float in [-1.0, 1.0]:
		var wx := 10.15 * sx
		_holed(r, "z", wx - 0.15, wx + 0.15, -12.3, 16.2, 0.0, CEIL, [[-10.55, -9.45, STAGE, STAGE + 2.25]], dark)
		# 1.24.2: 아래 벽은 짙은 흡음 천 (비상구 자리는 비운다), 위는 나무판: 무대 가까이는 깊이가 다른 나무 살로 된 확산판,
		# 나머지는 무늬목 판 (가로 홈 둘)과 벽등
		_holed(r, "z", minf(9.99 * sx, 10.0 * sx), maxf(9.99 * sx, 10.0 * sx), APRON, 16.2, 0.0, 2.5, [[-1.78, -0.72, 0.0, 2.27]], felt, false)
		var n := 0
		var z := APRON
		var depths := [0.04, 0.1, 0.07, 0.12, 0.05, 0.09, 0.12, 0.06, 0.1, 0.04, 0.08]
		while z < 16.0:
			var x := 9.98 * sx
			var z1 := minf(z + 1.57, 16.17)
			if n % 2 == 0 and z1 < 6.4:
				_span(r, x - 0.02, x + 0.02, 2.6, 9.6, z + 0.03, z1, Mk.mat(Color("#1d1917"), 0.9))
				for q in 11:
					var dq: float = depths[q]
					var qz := z + 0.08 + q * 0.13
					_span(r, minf(9.96 * sx, (9.96 - dq) * sx), maxf(9.96 * sx, (9.96 - dq) * sx), 2.62, 9.58, qz, qz + 0.1, wood_a if q % 2 == 0 else wood_b)
			else:
				_span(r, x - 0.02, x + 0.02, 2.6, 9.6, z + 0.03, z1, bk.veneer)
				for ry: float in [4.9, 7.3]:
					_span(r, minf(9.959 * sx, 9.962 * sx), maxf(9.959 * sx, 9.962 * sx), ry, ry + 0.012, z + 0.03, z1, Mk.mat(Color("#2a1f18"), 0.8))
			if n % 2 == 1 and z < 5.5:
				_span(r, x - 0.06 * sx - 0.04, x - 0.06 * sx + 0.04, 3.9, 4.25, z + 0.7, z + 0.88, sconce)
			n += 1
			z += 1.6
		_span(r, 9.96 * sx - 0.04, 9.96 * sx + 0.04, 2.5, 2.6, APRON, 16.2, walnut)
		# 무대 옆 비상구: 철문 (문틀, 밀어 여는 막대 손잡이, 문 닫힘 장치, 발판, 경첩), 위에 비상구 유도등
		_fire_door(r, Vector3(10.0 * sx, 0.0, -1.25), Vector3(-sx, 0, 0))
		bk._exit_sign(r, Vector3(9.99 * sx, 2.42, -1.25), Vector3(-sx, 0, 0))
		# 옆 통로 벽 손잡이 (계단 기울기를 따라, 받침 다섯)
		var hx := 9.92 * sx
		var hp: Array = []
		for hz: float in [-0.6, 13.6]:
			hp.append(Vector3(hx, 0.9 + maxf(0.0, (hz - R0) / RD) * RH, hz))
		Mk.tube(r, hp, 0.02, bk.ss)
		for b in 5:
			var bz := lerpf(-0.3, 13.3, b / 4.0)
			var by := 0.9 + maxf(0.0, (bz - R0) / RD) * RH
			var wx2 := 9.99 if by < 2.45 else 9.96
			Mk.tube(r, [Vector3(hx, by - 0.02, bz), Vector3(hx, by - 0.07, bz), Vector3(wx2 * sx, by - 0.07, bz)], 0.008, bk.ss)
			Mk.cyl(r, 0.03, 0.01, Vector3((wx2 - 0.005) * sx, by - 0.07, bz), bk.ss, Vector3(0, 0, 90), -1.0, 14)
	# 무대 뒤 벽과 천장, 음향판, 조명 다리
	_span(r, -10.3, 10.3, 0.0, CEIL, -12.3, -12.0, dark, true)
	_span(r, -10.3, 10.3, CEIL, CEIL + 0.2, -12.3, 16.2, Mk.mat(Color("#1e1b19"), 0.95))
	for k in 4:
		var cz := 1.0 + k * 4.0
		Mk.box(r, Vector3(15.0, 0.1, 3.0), Vector3(0, 10.25, cz), wood_b, Vector3(6, 0, 0))
		for x: float in [-5.0, -1.7, 1.7, 5.0]:
			Mk.cyl(r, 0.09, 0.012, Vector3(x, 10.19 - 0.0, cz), down, Vector3(6, 0, 0), -1.0, 20)
	# 1.24.2: 객석 앞 조명 다리: 철 트러스 (위 · 아래 줄과 빗살), 바닥 그레이팅, 천장에 매단 봉. 프로파일 조명 아홉이 무대를 비춘다
	var truss := Mk.mat(Color("#1c1d20"), 0.45, 0.6)
	for ty: float in [9.9, 10.4]:
		for tz: float in [-2.25, -1.75]:
			Mk.tube(r, [Vector3(-8.0, ty, tz), Vector3(8.0, ty, tz)], 0.025, truss)
	var tx := -8.0
	var flip := false
	while tx < 7.99:
		for tz: float in [-2.25, -1.75]:
			Mk.tube(r, [Vector3(tx, 9.9 if flip else 10.4, tz), Vector3(tx + 0.5, 10.4 if flip else 9.9, tz)], 0.012, truss)
		Mk.tube(r, [Vector3(tx, 9.9, -2.25), Vector3(tx, 9.9, -1.75)], 0.012, truss)
		flip = not flip
		tx += 0.5
	_span(r, -8.0, 8.0, 9.925, 9.945, -2.22, -1.78, Mk.mat(Color("#2a2b2e"), 0.6, 0.5))
	for hx2: float in [-7.5, -2.5, 2.5, 7.5]:
		for tz: float in [-2.25, -1.75]:
			Mk.cyl(r, 0.01, CEIL - 10.4, Vector3(hx2, (CEIL + 10.4) / 2.0, tz), truss, Vector3.ZERO, -1.0, 6)
	var foh := _gm(Color("#fff2d6"), 1.8, _glow_f)
	for k in 9:
		var lx := -6.4 + k * 1.6
		_profile_spot(r, Vector3(lx, 9.86, -2.25), Vector3(lx * 0.55, STAGE + 1.0, -6.5), foh)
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
	_many(_seat_mesh, seats)
	_many_fold()
	_many(_arm_mesh, arms)
	_many(_mesh_of(_cover_parts), covers)
	_num_plates(covers)
	# 구역마다 의자 줄 전체를 막는 비스듬한 상자 (통로만 걸어 다닌다)
	var a1 := atan(RH / RD)
	var len1 := RN * RD - 0.02
	for i in 5:
		var cx := sec_x0(i) + SEC_W / 2.0
		var zc := R0 + 0.02 + len1 / 2.0
		_tblk(Vector3(SEC_W - 0.06, 1.1, len1 / cos(a1)), Vector3(cx, (zc - R0) / RD * RH - RH * 0.5 + 0.55 / cos(a1), zc), Vector3(-rad_to_deg(a1), 0, 0))
	Mk.merge(r)
	_house = [[_om(Vector3(0, 9.0, 3.5), 15.0, 1.15), 1.15], [_om(Vector3(0, 3.9, 12.0), 8.0, 0.75), 0.75]]
	_front = [[_spot(Vector3(-5.0, 9.6, 2.5), Vector3(-1.5, 1.6, -7.0), 26.0, 24.0, 9.0), 9.0], [_spot(Vector3(5.0, 9.6, 2.5), Vector3(1.5, 1.6, -7.0), 26.0, 24.0, 9.0), 9.0]]
	# 핀 조명: 발코니 뒤 천장 가까이에서 무대의 한 곳만 동그랗게
	_pin = _spot(Vector3(-1.2, 9.4, 12.0), Vector3(0, STAGE, -6.5), 34.0, 5.0, 40.0, Color(1.0, 0.97, 0.9))
	Mk.cyl(self, 0.14, 0.6, Vector3(-1.2, 9.5, 12.3), Mk.mat(Color("#1a1a1a"), 0.5, 0.3), Vector3(-72, 0, 0), -1.0, 14)
	Mk.box(self, Vector3(0.3, 0.5, 0.08), Vector3(-1.2, 9.9, 12.5), Mk.mat(Color("#1a1a1a"), 0.5, 0.3))


## 1.26.9: 대강당 2층 발코니 객석을 네 개의 관계자 전용 공간으로 바꾼다.
func _staff_floor(r: Node3D, walnut: Material, carpet: Material, brass: Material, steel: Material, ink: Color) -> void:
	var floor_m := Mk.mat(Color("#62584d"), 0.88)
	var wall_m := Mk.mat(Color("#302b28"), 0.86)
	var trim_m := Mk.mat(Color("#805638"), 0.58)
	var names := ["공연자 대기실", "의상 · 소품실", "스태프 준비실", "연출 회의실"]
	var bounds := [-9.8, -5.0, 0.0, 5.0, 9.8]
	_span(r, -9.95, 9.95, M - 0.12, M, BF - 0.24, B0, floor_m)
	_span(r, -9.8, 9.8, M + 0.004, M + 0.014, BF - 0.2, B0 - 0.02, carpet)
	# Room fronts and side partitions. Stop before the existing control booth at z 13.2.
	_span(r, -9.8, 9.8, M, M + 2.55, BF - 0.12, BF + 0.06, wall_m)
	_blk(Vector3(19.6, 2.55, 0.18), Vector3(0.0, M + 1.275, BF - 0.03))
	for i in range(1, 4):
		var x := float(bounds[i])
		_span(r, x - 0.045, x + 0.045, M, M + 2.55, BF, B0 - 0.18, wall_m)
		_blk(Vector3(0.09, 2.55, B0 - 0.18 - BF), Vector3(x, M + 1.275, (B0 - 0.18 + BF) / 2.0))
	# A partition wall behind the rooms, with a wide clear doorway for each room.
	var door_w := 1.22
	for i in 4:
		var x0 := float(bounds[i])
		var x1 := float(bounds[i + 1])
		var cx := (x0 + x1) * 0.5
		var d0 := cx - door_w * 0.5
		var d1 := cx + door_w * 0.5
		for seg: Array in [[x0, d0], [d1, x1]]:
			_span(r, float(seg[0]), float(seg[1]), M, M + 2.55, B0 - 0.2, B0 - 0.02, wall_m)
			_blk(Vector3(float(seg[1]) - float(seg[0]), 2.55, 0.18), Vector3((float(seg[0]) + float(seg[1])) * 0.5, M + 1.275, B0 - 0.11))
		for sx: float in [d0, d1]:
			_span(r, sx - 0.035, sx + 0.035, M, M + 2.35, B0 - 0.21, B0 - 0.01, trim_m)
		_span(r, d0 - 0.035, d1 + 0.035, M + 2.32, M + 2.39, B0 - 0.21, B0 - 0.01, trim_m)
		# Labels face the existing upper hall aisle; the booth behind it stays untouched.
		_lbl(r, str(names[i]), Vector3(cx, M + 2.12, B0 + 0.015), 2.2, 0.25, ink)
		_span(r, cx - 1.15, cx + 1.15, M + 2.32, M + 2.62, B0 + 0.005, B0 + 0.02, Mk.mat(Color("#1d1e21"), 0.45))
	# Lounge: a pair of upholstered seats and a low table.
	for x: float in [-8.5, -6.4]:
		Mk.soft(r, Vector3(1.3, 0.35, 0.52), Vector3(x, M + 0.2, 9.2), Mk.fabric(Color("#66535a")), 0.07)
		Mk.soft(r, Vector3(1.3, 0.48, 0.16), Vector3(x, M + 0.54, 9.42), Mk.fabric(Color("#66535a")), 0.06)
		_blk(Vector3(1.3, 0.8, 0.55), Vector3(x, M + 0.4, 9.25))
	Mk.soft(r, Vector3(1.0, 0.08, 0.62), Vector3(-7.45, M + 0.38, 10.25), walnut, 0.025)
	# Costume and prop room: storage cabinets with readable brass handles.
	for x: float in [-8.9, -7.6, -6.3, -5.5]:
		Mk.soft(r, Vector3(0.72, 1.75, 0.52), Vector3(x, M + 0.875, 8.05), Mk.mat(Color("#57463a"), 0.55), 0.025)
		Mk.box(r, Vector3(0.025, 0.1, 0.025), Vector3(x + 0.24, M + 0.9, 7.78), brass)
		_blk(Vector3(0.72, 1.75, 0.52), Vector3(x, M + 0.875, 8.05))
	var rail := Mk.mat(Color("#44494e"), 0.42, 0.45)
	Mk.cyl(r, 0.024, 3.0, Vector3(-2.5, M + 1.95, 10.0), rail, Vector3(0, 0, 90), -1.0, 10)
	for i in 8:
		var hx := -3.82 + i * 0.38
		Mk.tube(r, [Vector3(hx, M + 1.89, 10.0), Vector3(hx + 0.13, M + 1.74, 10.0), Vector3(hx + 0.26, M + 1.89, 10.0)], 0.009, steel)
		Mk.box(r, Vector3(0.28, 0.55, 0.04), Vector3(hx + 0.13, M + 1.42, 10.0), Mk.fabric(Color.from_hsv(0.04 + i * 0.09, 0.38, 0.62)))
	# Staff prep room: a shared desk, equipment lockers, and stools.
	Mk.soft(r, Vector3(2.9, 0.08, 0.82), Vector3(2.5, M + 0.82, 9.0), walnut, 0.02)
	_blk(Vector3(2.9, 0.84, 0.82), Vector3(2.5, M + 0.42, 9.0))
	for x: float in [1.45, 2.5, 3.55]:
		Mk.cyl(r, 0.19, 0.35, Vector3(x, M + 0.18, 9.9), Mk.mat(Color("#383b3e"), 0.56), Vector3.ZERO, -1.0, 14)
		_blk(Vector3(0.38, 0.36, 0.38), Vector3(x, M + 0.18, 9.9))
	for x: float in [4.0, 4.55]:
		Mk.soft(r, Vector3(0.42, 1.75, 0.55), Vector3(x, M + 0.875, 7.65), steel, 0.035)
		_blk(Vector3(0.42, 1.75, 0.55), Vector3(x, M + 0.875, 7.65))
	# Briefing room: meeting table with six chairs and a wall display.
	Mk.soft(r, Vector3(3.3, 0.09, 1.2), Vector3(7.4, M + 0.82, 10.0), walnut, 0.025)
	_blk(Vector3(3.3, 0.84, 1.2), Vector3(7.4, M + 0.42, 10.0))
	for x: float in [6.1, 7.4, 8.7]:
		for z: float in [8.9, 11.1]:
			Mk.soft(r, Vector3(0.48, 0.46, 0.48), Vector3(x, M + 0.23, z), Mk.mat(Color("#3d4248"), 0.65), 0.035)
			_blk(Vector3(0.48, 0.5, 0.48), Vector3(x, M + 0.25, z))
	Mk.soft(r, Vector3(2.0, 1.15, 0.07), Vector3(7.4, M + 1.65, 7.0), Mk.mat(Color("#20262c"), 0.45, 0.25), 0.025)
	var screen := QuadMesh.new()
	screen.size = Vector2(1.82, 0.97)
	var screen_m := Mk.mat(Color("#24384b"), 0.25)
	Mk.part(r, screen, Vector3(7.4, M + 1.65, 6.955), screen_m)
	_blk(Vector3(2.0, 1.15, 0.08), Vector3(7.4, M + 1.65, 7.0))
	for x: float in [-7.4, -2.5, 2.5, 7.4]:
		Mk.box(r, Vector3(1.6, 0.035, 0.12), Vector3(x, M + 2.5, 11.8), Mk.glow(Color("#f1d9ae"), 0.5))
		_om(Vector3(x, M + 2.3, 11.8), 3.4, 0.42)
	_blk(Vector3(0.2, 2.4, 0.2), Vector3(-9.86, M + 1.2, 10.8))
	_blk(Vector3(0.2, 2.4, 0.2), Vector3(9.86, M + 1.2, 10.8))


## 1.24.2: 좌석 번호판 (등받이 뒤 위쪽, 한 줄에 1..25번)과 줄 번호판 (구역 양 끝 팔걸이 바깥 면, 1층 1..16열 · 발코니 1..6열).
## 숫자 25개를 그림 한 장에 그리고, 번호마다 그 칸만 보이는 재질과 MultiMesh 하나로 그린다. 덮개 씌운 유보석은 등받이 번호를 뺀다
func _num_plates(covers: Array) -> void:
	var covered := {}
	for c: Transform3D in covers:
		covered[c.origin.snapped(Vector3.ONE * 0.01)] = true
	var xfs: Array = []
	for i in 25:
		xfs.append([])
	var back := Basis(Vector3.RIGHT, deg_to_rad(11.0))
	var rows: Array = []
	for k in RN:
		rows.append([k, k * RH, R0 + (k + 1) * RD - 0.42])
	for rw: Array in rows:
		var no: int = rw[0]
		var y: float = rw[1]
		var zc: float = rw[2]
		for i in 5:
			var x0 := sec_x0(i)
			for s in 5:
				var at := Vector3(x0 + (s + 0.5) * SEAT_W, y, zc)
				if not covered.has(at.snapped(Vector3.ONE * 0.01)):
					(xfs[i * 5 + s] as Array).append(Transform3D(back, at + Vector3(0, 1.0325, 0.302)))
			(xfs[no] as Array).append(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x0 - 0.0235, y + 0.5, zc - 0.12)))
			(xfs[no] as Array).append(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x0 + SEC_W + 0.0235, y + 0.5, zc - 0.12)))
	_plates_draw(xfs)


## 번호판 1..25를 그린다 (xfs[n]: 번호 n+1 판들의 자리). 처음 부를 때 숫자 그림과 번호마다의 판을 만든다
func _plates_draw(xfs: Array) -> void:
	if _nums.is_empty():
		var atlas := _page(Vector2i(1600, 48), _pg_nums)
		var tex: Texture2D = atlas.albedo_texture
		for n in 25:
			var m := StandardMaterial3D.new()
			m.albedo_texture = tex
			m.roughness = 0.35
			m.metallic = 0.45
			m.uv1_scale = Vector3(1.0 / 25.0, 1.0, 1.0)
			m.uv1_offset = Vector3(n / 25.0, 0.0, 0.0)
			var q := QuadMesh.new()
			q.size = Vector2(0.05, 0.035)
			q.material = m
			_nums.append(q)
	for n in mini(25, xfs.size()):
		_many(_nums[n], xfs[n])


## 번호판 글자: 놋쇠 바탕에 짙은 숫자 1..25 (한 칸 64 × 48)
func _pg_nums(cv: Control) -> void:
	for i in 25:
		var x := i * 64.0
		cv.draw_rect(Rect2(x, 0, 64, 48), Color("#b8a06a"))
		cv.draw_rect(Rect2(x + 3, 3, 58, 42), Color("#8a7444"), false, 2.0)
		_t(cv, Vector2(x + 32, 37), str(i + 1), 30, Color("#2a1f14"), 1)


## 1.24.2: 닫힌 방화문 하나 (칠한 철 문틀, 문짝, 밀어 여는 막대 손잡이, 위의 문 닫힘 장치, 발판, 경첩 셋, 표시).
## at: 벽 면 바닥 가운데, n: 방 쪽
func _fire_door(p: Node3D, at: Vector3, n: Vector3) -> void:
	var k: Node3D = bk._on(p, at, n)
	var fr := Mk.mat(Color("#3a3d42"), 0.45, 0.5)
	var leaf := Mk.mat(Color("#5a4a3e"), 0.5, 0.25)
	var bar := Mk.mat(Color("#d8dadc"), 0.3, 0.8)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.05, 2.25, 0.06), Vector3(sx * 0.505, 1.125, 0.03), fr)
	Mk.box(k, Vector3(1.06, 0.05, 0.06), Vector3(0, 2.225, 0.03), fr)
	Mk.box(k, Vector3(0.94, 2.18, 0.045), Vector3(0, 1.095, 0.0225), leaf)
	Mk.box(k, Vector3(0.9, 0.25, 0.002), Vector3(0, 0.14, 0.046), bk.ss)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.07, 0.1, 0.06), Vector3(sx * 0.37, 0.95, 0.075), Mk.mat(Color("#c8cacc"), 0.35, 0.7))
	Mk.box(k, Vector3(0.68, 0.05, 0.05), Vector3(0, 0.95, 0.09), bar)
	Mk.box(k, Vector3(0.28, 0.06, 0.06), Vector3(0.2, 2.06, 0.075), Mk.mat(Color("#b9bbbd"), 0.4, 0.6))
	Mk.box(k, Vector3(0.24, 0.02, 0.02), Vector3(0.3, 2.19, 0.07), Mk.mat(Color("#b9bbbd"), 0.4, 0.6), Vector3(0, 0, 12))
	for hy: float in [0.3, 1.1, 1.9]:
		Mk.cyl(k, 0.01, 0.1, Vector3(-0.473, hy, 0.048), bk.ss, Vector3.ZERO, -1.0, 8)
	Mk.box(k, Vector3(0.16, 0.06, 0.002), Vector3(0, 1.55, 0.046), Mk.mat(Color("#f4f3ef"), 0.5))
	bk._txt(k, "방화문", Vector3(0, 1.55, 0.0475), 0.13, 0.03, Color("#b0242a"), null, false)


## 1.24.2: 프로파일 조명 하나 (트러스 줄 at에 C자 고리로 매달림): 고리와 볼트, 요크(옆으로만 돈다), 등 몸통 (요크 안에서 숙인다),
## 칼날 자리, 긴 렌즈 통, 색판 틀, 손잡이, 안전 줄. 렌즈 빛은 lens_m (콘솔 밝기를 따른다)
func _profile_spot(p: Node3D, at: Vector3, target: Vector3, lens_m: Material) -> void:
	var body := Mk.mat(Color("#18191b"), 0.5, 0.35)
	var knob := Mk.mat(Color("#2c2d30"), 0.5)
	Mk.box(p, Vector3(0.05, 0.07, 0.07), at + Vector3(0, -0.01, 0), body)
	Mk.cyl(p, 0.01, 0.08, at + Vector3(0, -0.08, 0), Mk.chrome(), Vector3.ZERO, -1.0, 8)
	var piv := at + Vector3(0, -0.12, 0)
	var d := (target - (piv + Vector3(0, -0.18, 0))).normalized()
	var yk := Node3D.new()
	yk.position = piv
	yk.rotation.y = atan2(-d.x, -d.z)
	p.add_child(yk)
	Mk.box(yk, Vector3(0.36, 0.025, 0.05), Vector3.ZERO, body)
	for sx: float in [-1.0, 1.0]:
		Mk.box(yk, Vector3(0.02, 0.2, 0.05), Vector3(sx * 0.17, -0.1, 0), body)
		Mk.cyl(yk, 0.028, 0.025, Vector3(sx * 0.19, -0.18, 0), knob, Vector3(0, 0, 90), -1.0, 12)
	var bd := Node3D.new()
	bd.position = Vector3(0, -0.18, 0)
	bd.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	yk.add_child(bd)
	Mk.cyl(bd, 0.12, 0.26, Vector3(0, 0, 0.06), body, Vector3(90, 0, 0), -1.0, 18)
	Mk.cyl(bd, 0.075, 0.07, Vector3(0, 0, 0.225), body, Vector3(90, 0, 0), -1.0, 14)
	Mk.box(bd, Vector3(0.21, 0.21, 0.07), Vector3(0, 0, -0.105), body)
	for sx: float in [-1.0, 1.0]:
		Mk.box(bd, Vector3(0.05, 0.012, 0.012), Vector3(sx * 0.13, 0.05, -0.105), knob)
	Mk.cyl(bd, 0.085, 0.3, Vector3(0, 0, -0.29), body, Vector3(90, 0, 0), -1.0, 18)
	Mk.box(bd, Vector3(0.22, 0.22, 0.015), Vector3(0, 0, -0.448), body)
	Mk.cyl(bd, 0.072, 0.008, Vector3(0, 0, -0.452), lens_m, Vector3(90, 0, 0), -1.0, 18)
	Mk.tube(bd, [Vector3(0, 0.12, 0.12), Vector3(0, 0.17, 0.08), Vector3(0, 0.17, -0.02), Vector3(0, 0.12, -0.06)], 0.01, knob)
	Mk.tube(p, [at + Vector3(0.03, 0.02, 0.0), at + Vector3(0.05, -0.1, 0.03), piv + Vector3(0.1, -0.02, 0.02)], 0.004, Mk.chrome())


## 1.24.2: 프로시니엄 옆에 매단 라인 어레이 스피커: 매다는 틀과 천장까지 사슬, 앞 경첩으로 이어진 통 여덟
## (아래로 갈수록 더 숙여서 앞면이 객석 쪽으로 오목하게 휜다). at: 틀 아래 가운데, yaw: 앞(+z)이 향하는 쪽
func _line_array(p: Node3D, at: Vector3, yaw: float) -> void:
	var cab := Mk.mat(Color("#141516"), 0.6, 0.2)
	var grille := Mk.mat(Color("#232426"), 0.85, 0.3)
	var k := Node3D.new()
	k.position = at
	k.rotation.y = yaw
	p.add_child(k)
	Mk.box(k, Vector3(0.72, 0.06, 0.5), Vector3(0, 0.03, 0), Mk.mat(Color("#1c1d20"), 0.45, 0.6))
	for sx: float in [-0.3, 0.3]:
		Mk.tube(k, [Vector3(sx, 0.06, 0), Vector3(sx, CEIL - at.y, 0)], 0.008, Mk.chrome())
	var hinge := Vector3(0, 0, 0.21)
	var ang := 2.0
	for i in 8:
		var b := Basis(Vector3.RIGHT, deg_to_rad(ang))
		var c := Node3D.new()
		c.basis = b
		c.position = hinge + b * Vector3(0, -0.1, -0.21)
		k.add_child(c)
		Mk.box(c, Vector3(0.62, 0.194, 0.42), Vector3.ZERO, cab)
		Mk.box(c, Vector3(0.6, 0.17, 0.004), Vector3(0, 0, 0.211), grille)
		for sx: float in [-1.0, 1.0]:
			Mk.box(c, Vector3(0.012, 0.19, 0.06), Vector3(sx * 0.316, 0, -0.16), Mk.mat(Color("#2c2d30"), 0.5, 0.5))
		hinge = hinge + b * Vector3(0, -0.2, 0)
		ang += 1.0 + i * 0.8


# --- 부조종실 ---------------------------------------------------------------------------------------

## 1.24.2: 19인치 장비 랙 하나 (벽에서 n 쪽으로 서고 앞이 n 쪽). at: 벽 쪽 바닥 가운데. 장비는 위에서부터 U(4.45 cm) 단위로 채운다.
## 철 기둥과 옆판(통풍 구멍), 위 판의 팬, 앞 레일의 나사 구멍, 바퀴 받침
func _av_rack(p: Node3D, at: Vector3, n: Vector3, units: Array) -> void:
	var k: Node3D = bk._on(p, at, n)
	var steel := Mk.mat(Color("#1c1d20"), 0.5, 0.4)
	var rail := Mk.mat(Color("#2e3034"), 0.45, 0.6)
	var w := 0.6
	var d := 0.62
	var hh := 1.86
	var u := 0.0445
	# 바닥 받침과 바퀴
	Mk.box(k, Vector3(w, 0.07, d), Vector3(0, 0.065, d / 2.0), steel)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [0.06, d - 0.06]:
			Mk.cyl(k, 0.03, 0.025, Vector3(sx * (w / 2.0 - 0.06), 0.03, sz), Mk.mat(Color("#121314"), 0.6), Vector3(0, 0, 90), -1.0, 12)
	# 옆판 (아래 · 위 통풍 줄), 위 판과 팬 둘, 뒤판
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.018, hh - 0.1, d), Vector3(sx * (w / 2.0 - 0.009), 0.1 + (hh - 0.1) / 2.0, d / 2.0), steel)
		for vy: float in [0.3, hh - 0.25]:
			for vz in 6:
				Mk.box(k, Vector3(0.004, 0.012, 0.06), Vector3(sx * (w / 2.0 + 0.0005), vy, 0.12 + vz * 0.08), Mk.mat(Color("#090a0b"), 0.8))
	Mk.box(k, Vector3(w, 0.02, d), Vector3(0, hh + 0.01, d / 2.0), steel)
	for fz: float in [d * 0.35, d * 0.7]:
		Mk.cyl(k, 0.06, 0.004, Vector3(0, hh + 0.021, fz), Mk.mat(Color("#0b0c0d"), 0.8), Vector3.ZERO, -1.0, 20)
		Mk.cyl(k, 0.02, 0.006, Vector3(0, hh + 0.022, fz), rail, Vector3.ZERO, -1.0, 12)
	Mk.box(k, Vector3(w - 0.03, hh - 0.1, 0.012), Vector3(0, 0.1 + (hh - 0.1) / 2.0, 0.006), steel)
	# 앞 레일 (나사 구멍 줄). 앞이 방 쪽 (z = d)
	for sx: float in [-1.0, 1.0]:
		Mk.box(k, Vector3(0.022, hh - 0.12, 0.02), Vector3(sx * 0.243, 0.11 + (hh - 0.12) / 2.0, d - 0.01), rail)
		var hy := 0.13
		while hy < hh - 0.02:
			Mk.box(k, Vector3(0.008, 0.008, 0.002), Vector3(sx * 0.243, hy, d + 0.0005), Mk.mat(Color("#060607"), 0.8))
			hy += u / 3.0
	var fr := Node3D.new()
	fr.position = Vector3(0, 0, d)
	fr.rotation_degrees.y = 180.0
	k.add_child(fr)
	# 장비: [이름, U 수]. 위에서부터
	var y := hh - 0.03
	for e: Array in units:
		var kind := str(e[0])
		var nu := int(e[1])
		var h := nu * u - 0.002
		y -= nu * u
		_rack_unit(fr, kind, Vector3(0, y + h / 2.0 + 0.001, 0.0), h)
	_blk(Vector3(absf(n.z), 0, absf(n.x)) * w + n.abs() * d + Vector3(0, hh, 0), at + n * (d / 2.0) + Vector3(0, hh / 2.0, 0))


## 랙 장비 하나 (앞판 너비 48 cm, 손잡이 귀, 종류마다 다른 앞면). c: 앞판 가운데 (z가 앞)
func _rack_unit(k: Node3D, kind: String, c: Vector3, h: float) -> void:
	var face := Mk.mat(Color("#25272b"), 0.4, 0.5)
	var dark := Mk.mat(Color("#0e0f11"), 0.5)
	var w := 0.482
	var col := {"amp": Color("#2a2c31"), "ups": Color("#1f2124"), "rx": Color("#2b2e33"), "patch": Color("#1b1c1f"), "blank": Color("#1d1e21")}
	Mk.box(k, Vector3(w, h, 0.02), c + Vector3(0, 0, -0.01), Mk.mat(col.get(kind, Color("#25272b")), 0.4, 0.5))
	for sx: float in [-1.0, 1.0]:
		Mk.cyl(k, 0.004, 0.003, c + Vector3(sx * 0.232, 0, -0.021), Mk.chrome(), Vector3(90, 0, 0), -1.0, 8)
	var led_g := Mk.glow(Color("#3ddc6a"), 2.0)
	var led_a := Mk.glow(Color("#f0c040"), 2.0)
	var lcd := Mk.glow(Color("#7fb6e8"), 0.9)
	match kind:
		"patch":
			for row in 2:
				for i in 24:
					Mk.cyl(k, 0.0045, 0.004, c + Vector3(-0.2 + i * 0.0174, -0.011 + row * 0.022, -0.022), dark, Vector3(90, 0, 0), -1.0, 8)
			Mk.box(k, Vector3(0.42, 0.006, 0.002), c + Vector3(0, 0.0, -0.0205), Mk.mat(Color("#e9e6df"), 0.7))
		"switch":
			for row in 2:
				for i in 12:
					var px := -0.17 + i * 0.026
					Mk.box(k, Vector3(0.014, 0.011, 0.004), c + Vector3(px, -0.009 + row * 0.018, -0.021), dark)
					Mk.box(k, Vector3(0.003, 0.002, 0.001), c + Vector3(px - 0.004, -0.002 + row * 0.018, -0.0225), led_g if (i + row) % 3 != 0 else led_a)
			Mk.box(k, Vector3(0.05, 0.012, 0.002), c + Vector3(0.19, 0, -0.021), lcd)
		"router":
			for row in 2:
				for i in 16:
					Mk.box(k, Vector3(0.018, 0.018, 0.006), c + Vector3(-0.17 + i * 0.022, -0.016 + row * 0.034, -0.023), Mk.mat(Color("#d8d8d4") if (i + row * 3) % 7 != 0 else Color("#e0a030"), 0.4))
			Mk.box(k, Vector3(0.07, 0.03, 0.002), c + Vector3(0.2, 0, -0.021), lcd)
		"rx":
			for ch in 2:
				var cx := -0.11 + ch * 0.22
				Mk.box(k, Vector3(0.08, 0.022, 0.002), c + Vector3(cx - 0.03, 0.002, -0.021), lcd)
				for b in 5:
					Mk.box(k, Vector3(0.004, 0.003 + b * 0.002, 0.001), c + Vector3(cx + 0.03 + b * 0.007, -0.006 + b * 0.001, -0.0215), led_g)
				Mk.cyl(k, 0.007, 0.006, c + Vector3(cx + 0.08, 0, -0.022), Mk.chrome(), Vector3(90, 0, 0), -1.0, 10)
			for sx: float in [-1.0, 1.0]:
				Mk.cyl(k, 0.004, 0.2, c + Vector3(sx * 0.215, 0.1, -0.03), dark, Vector3(0, 0, sx * -12.0), -1.0, 6)
		"amp":
			for i in 22:
				Mk.box(k, Vector3(0.012, h * 0.55, 0.002), c + Vector3(-0.2 + i * 0.0125, 0.005, -0.0205), dark)
			for ch in 2:
				for b in 6:
					Mk.box(k, Vector3(0.008, 0.004, 0.001), c + Vector3(0.12 + ch * 0.04, -0.03 + b * 0.008, -0.021), led_g if b < 4 else led_a)
				Mk.cyl(k, 0.012, 0.012, c + Vector3(0.14 + ch * 0.05, 0.028, -0.026), Mk.mat(Color("#c9ccd0"), 0.35, 0.7), Vector3(90, 0, 0), -1.0, 14)
			Mk.box(k, Vector3(0.025, 0.018, 0.006), c + Vector3(0.21, -0.025, -0.023), Mk.mat(Color("#c8323d"), 0.4))
		"rec":
			Mk.box(k, Vector3(0.11, 0.024, 0.002), c + Vector3(-0.12, 0, -0.021), lcd)
			Mk.box(k, Vector3(0.09, 0.005, 0.01), c + Vector3(0.0, 0.0, -0.022), dark)
			for b in 4:
				Mk.cyl(k, 0.007, 0.006, c + Vector3(0.09 + b * 0.025, 0, -0.023), Mk.mat(Color("#c8323d") if b == 0 else Color("#d8d8d4"), 0.4), Vector3(90, 0, 0), -1.0, 10)
		"pdu":
			for i in 8:
				Mk.box(k, Vector3(0.022, 0.018, 0.006), c + Vector3(-0.18 + i * 0.04, 0, -0.023), dark)
				Mk.box(k, Vector3(0.006, 0.006, 0.001), c + Vector3(-0.18 + i * 0.04, 0.0, -0.0265), Mk.glow(Color("#ff6a3d"), 1.6))
			Mk.box(k, Vector3(0.05, 0.02, 0.002), c + Vector3(0.2, 0, -0.021), Mk.glow(Color("#e04a3a"), 1.2))
		"ups":
			for i in 14:
				Mk.box(k, Vector3(0.01, h * 0.7, 0.002), c + Vector3(-0.21 + i * 0.016, 0, -0.0205), dark)
			Mk.box(k, Vector3(0.09, 0.04, 0.002), c + Vector3(0.12, 0.01, -0.021), lcd)
			for b in 3:
				Mk.cyl(k, 0.006, 0.005, c + Vector3(0.09 + b * 0.025, -0.03, -0.022), Mk.mat(Color("#d8d8d4"), 0.4), Vector3(90, 0, 0), -1.0, 10)
			Mk.box(k, Vector3(0.006, 0.006, 0.001), c + Vector3(0.2, 0.02, -0.0215), led_g)
		"ic":
			for b in 4:
				Mk.box(k, Vector3(0.03, 0.016, 0.008), c + Vector3(-0.16 + b * 0.045, 0, -0.024), Mk.mat(Color("#d8d8d4"), 0.4))
				Mk.box(k, Vector3(0.006, 0.004, 0.001), c + Vector3(-0.16 + b * 0.045, 0.014, -0.0215), led_g if b != 2 else led_a)
			Mk.box(k, Vector3(0.07, 0.022, 0.002), c + Vector3(0.08, 0, -0.021), lcd)
			Mk.cyl(k, 0.009, 0.012, c + Vector3(0.19, 0, -0.026), Mk.mat(Color("#c9ccd0"), 0.35, 0.7), Vector3(90, 0, 0), -1.0, 14)
		"dmx":
			for i in 4:
				Mk.cyl(k, 0.009, 0.006, c + Vector3(-0.15 + i * 0.05, 0, -0.023), Mk.mat(Color("#9a9ea4"), 0.4, 0.6), Vector3(90, 0, 0), -1.0, 12)
				Mk.box(k, Vector3(0.004, 0.004, 0.001), c + Vector3(-0.15 + i * 0.05, 0.015, -0.0215), led_g)
			Mk.box(k, Vector3(0.06, 0.018, 0.002), c + Vector3(0.15, 0, -0.021), lcd)
		"brush":
			Mk.box(k, Vector3(0.4, 0.008, 0.004), c + Vector3(0, 0, -0.022), Mk.mat(Color("#050506"), 0.95))
		"blank":
			for gy: float in [-0.3, 0.3]:
				Mk.box(k, Vector3(0.44, 0.002, 0.001), c + Vector3(0, gy * h, -0.0205), Mk.mat(Color("#34363b"), 0.5, 0.4))
		"drawer":
			Mk.box(k, Vector3(0.44, h - 0.012, 0.004), c + Vector3(0, 0, -0.022), Mk.mat(Color("#2a2c30"), 0.45, 0.5))
			Mk.box(k, Vector3(0.12, 0.012, 0.02), c + Vector3(0, 0, -0.034), Mk.chrome())
			for sx: float in [-1.0, 1.0]:
				Mk.box(k, Vector3(0.01, 0.012, 0.012), c + Vector3(sx * 0.055, 0, -0.027), Mk.chrome())
		"cond":
			Mk.box(k, Vector3(0.06, 0.022, 0.002), c + Vector3(-0.17, 0, -0.021), Mk.glow(Color("#ffb257"), 1.0))
			for i in 9:
				Mk.box(k, Vector3(0.008, 0.008, 0.001), c + Vector3(-0.1 + i * 0.03, 0, -0.0212), led_g if i < 7 else led_a)
			Mk.box(k, Vector3(0.03, 0.02, 0.008), c + Vector3(0.2, 0, -0.024), Mk.mat(Color("#c8323d"), 0.4))
		_:
			pass


func _booth() -> void:
	fl.fx["booth"] = self
	var r := _room()
	var wall := Mk.mat(Color("#2c2b2d"), 0.85)
	var steel := Mk.mat(Color("#2b2e33"), 0.45, 0.5)
	var blk := Mk.mat(Color("#141518"), 0.4, 0.2)
	var gl := Mk.glass(Color(0.7, 0.8, 0.9, 0.12))
	var ink := Color("#eef2f6")
	var felt := Mk.fabric(Color("#34363b"))
	var felt2 := Mk.fabric(Color("#2a2c30"))
	var front_z := BF
	var z0 := 11.35 # widened control room's rebuilt main console row
	var y0 := M
	var top := y0 + 2.6
	# 2층 전체를 하나의 조정실로 재구성한다. 바닥 · 천장 · 옆 벽을 전면 유리까지 연장한다.
	_span(r, -9.8, 9.8, y0 - 0.01, y0 + 0.004, front_z, 16.2, bk.carpet)
	# 1.27.1: 바닥판. 1층에서 올려다보면 조정실 카펫 무늬가 비쳐 보였다 → 아래는 짙은 천장, 앞은 나무 띠
	_span(r, -9.96, 9.96, y0 - 0.26, y0 - 0.012, front_z - 0.1, 16.18, Mk.mat(Color("#2b2623"), 0.9))
	_span(r, -9.96, 9.96, y0 - 0.3, y0 + 0.0, front_z - 0.14, front_z - 0.1, Mk.mat(Color("#4a3426"), 0.55))
	# 앞 유리와 모니터 받침은 지나갈 수 없다
	_blk(Vector3(19.6, 2.6, 0.16), Vector3(0, y0 + 1.3, front_z - 0.02))
	for mx0: float in [-6.0, -2.0, 2.0, 6.0]:
		_blk(Vector3(3.4, 2.45, 0.2), Vector3(mx0, y0 + 1.225, front_z + 0.6))
	# 텍스 무늬 이음매가 T자 틀(x ±0.3 · z 13.75 …)에 오도록 무늬를 옮긴다
	var ct := bk.ceil_t.duplicate() as StandardMaterial3D
	ct.uv1_offset = Vector3(0.5, 0.0, 0.4833)
	_span(r, -9.92, 9.92, top, top + 0.12, front_z - 0.12, 16.2, ct)
	var grid := Mk.mat(Color("#e9e8e3"), 0.5)
	for gi in range(-16, 17):
		var gx := (float(gi) + 0.5) * 0.6
		_span(r, gx - 0.006, gx + 0.006, top - 0.006, top, front_z, 16.2, grid)
	for gi in 17:
		var gz := 6.55 + gi * 0.6
		_span(r, -9.74, 9.74, top - 0.006, top, gz - 0.006, gz + 0.006, grid)
	for wx: float in [-9.8, 9.8]:
		_span(r, wx - 0.06, wx + 0.06, y0, top, front_z - 0.12, 16.2, wall, true)
	_holed(r, "x", 16.194, 16.2, -9.74, 9.74, y0, top, [[-0.5, 0.5, y0, y0 + 2.3]], wall, false)
	bk._band(r, -9.74, 9.74, front_z, 16.2, y0, y0 + 0.08, 0.012, bk.rubber, [["s", -0.57, 0.57]], "swe")
	# 천 흡음판: 서쪽 벽 (랙 위), 뒤 벽 (문 왼쪽 위 · 오른쪽 위). 동쪽 벽은 모니터 벽
	for z: float in [13.85, 14.5, 15.15]:
		bk._absorber(r, Vector3(-9.74, y0 + 2.18, z), Vector3(1, 0, 0), 0.6, 0.6, felt if z != 14.5 else felt2)
	for x: float in [-2.05, -1.4]:
		bk._absorber(r, Vector3(x, y0 + 2.05, 16.2), Vector3(0, 0, -1), 0.6, 0.7, felt)
	bk._absorber(r, Vector3(1.95, y0 + 2.2, 16.2), Vector3(0, 0, -1), 0.5, 0.5, felt2)
	for x: float in [-8.6, -7.3, -6.0, -4.7, -3.4, 3.1, 6.3, 7.6, 8.9]:
		bk._absorber(r, Vector3(x, y0 + 2.05, 16.2), Vector3(0, 0, -1), 1.15, 0.72, felt if x < 0 else felt2)
	var floor_mark := Mk.mat(Color("#65717a"), 0.75)
	for x: float in [-8.0, -4.8, 4.8, 8.0]:
		_span(r, x - 0.012, x + 0.012, y0 + 0.005, y0 + 0.007, 14.3, 15.65, floor_mark)
	for x: float in [-0.65, 0.65]:
		_span(r, x - 0.015, x + 0.015, y0 + 0.005, y0 + 0.007, 15.4, 16.15, floor_mark)
	# 전면 접합유리: 얇은 프레임과 기울인 안쪽 판으로 객석에서 무대를 넓게 볼 수 있다.
	var win_bottom := y0 + 0.48
	var win_top := y0 + 2.52
	_span(r, -9.5, 9.5, win_bottom, win_top, front_z - 0.105, front_z - 0.097, gl)
	var g1 := Node3D.new()
	g1.position = Vector3(0, win_bottom, front_z - 0.012)
	g1.rotation_degrees.x = -4.0
	r.add_child(g1)
	Mk.box(g1, Vector3(19.0, win_top - win_bottom - 0.02, 0.008), Vector3(0, (win_top - win_bottom - 0.02) * 0.5, 0), gl)
	var wf := Mk.mat(Color("#2a2c30"), 0.4, 0.6)
	_span(r, -9.5, 9.5, win_bottom - 0.04, win_bottom, front_z - 0.12, front_z + 0.12, wf)
	_span(r, -9.5, 9.5, win_top, win_top + 0.04, front_z - 0.12, front_z + 0.02, wf)
	for wx: float in [-9.5, -6.3, -3.15, 0.0, 3.15, 6.3, 9.5]:
		_span(r, wx - 0.03, wx + 0.03, win_bottom, win_top, front_z - 0.12, front_z + 0.02, wf)
	_lbl(r, "대강당 통합 부조정실", Vector3(0, y0 + 0.25, front_z - 0.125), 2.4, 0.16, ink, 180.0)
	# 콘솔 책상 (동쪽 끝은 스피커 자리만큼 더 길다): 상판, 앞 모서리 가죽 팔걸이, 옆판, 가림판, 아래 장비 선반과 케이블
	var desk_m: Material = bk.hpl
	var leather := Mk.mat(Color("#1d1e21"), 0.45)
	_span(r, -2.35, 2.3, y0 + 0.74, y0 + 0.78, z0 + 0.1, z0 + 0.92, Mk.mat(Color("#34373c"), 0.5))
	Mk.soft(r, Vector3(4.6, 0.06, 0.1), Vector3(-0.025, y0 + 0.79, z0 + 0.94), leather, 0.025)
	for sx: float in [-2.33, 2.28]:
		_span(r, sx - 0.02, sx + 0.02, y0, y0 + 0.74, z0 + 0.1, z0 + 0.92, desk_m)
	_span(r, -2.31, 2.26, y0 + 0.12, y0 + 0.74, z0 + 0.12, z0 + 0.15, blk)
	_span(r, -2.3, 2.25, y0 + 0.55, y0 + 0.56, z0 + 0.16, z0 + 0.45, Mk.mat(Color("#3a3d42"), 0.5, 0.4))
	for cx: float in [-1.6, -0.6, 0.5, 1.5]:
		Mk.tube(r, [Vector3(cx, y0 + 0.56, z0 + 0.3), Vector3(cx + 0.05, y0 + 0.3, z0 + 0.32), Vector3(cx + 0.1, y0 + 0.01, z0 + 0.4)], 0.02, Mk.mat(Color("#121314"), 0.7))
	_blk(Vector3(4.4, 0.8, 0.82), Vector3(-0.15, y0 + 0.4, z0 + 0.51))
	_blk(Vector3(0.25, 0.8, 0.82), Vector3(2.175, y0 + 0.4, z0 + 0.51))
	fl._usable("desk:aud", Vector3(4.3, 0.16, 0.78), O + Vector3(-0.15, y0 + 0.86, z0 + 0.51))
	var sw := Node3D.new()
	sw.position = Vector3(-1.3, y0 + 0.81, z0 + 0.5)
	sw.rotation_degrees.x = 8.0
	r.add_child(sw)
	var swd := Node3D.new()
	swd.transform = sw.transform
	add_child(swd)
	Mk.box(sw, Vector3(1.62, 0.05, 0.56), Vector3(0.04, 0, 0), Mk.mat(Color("#1c1e22"), 0.45))
	_keys = [[], []]
	# 1.26.4: 소스가 열셋이라 한 줄에 열세 개 (PGM · PVW 줄), 맨 아랫줄은 키 · 매크로
	for row in 3:
		for c in 13:
			var at := Vector3(-0.62 + c * 0.095, 0.035, -0.16 + row * 0.12)
			if row < 2:
				var km := _lamp_m()
				(_keys[row] as Array).append(km)
				Mk.box(swd, Vector3(0.07, 0.022, 0.07), at, km)
			else:
				Mk.box(sw, Vector3(0.07, 0.022, 0.07), at, Mk.mat(Color("#3a3d42"), 0.5))
	Mk.box(sw, Vector3(0.1, 0.03, 0.3), Vector3(0.74, 0.04, 0.02), Mk.mat(Color("#0d0e10"), 0.4))
	_tbar = Node3D.new()
	_tbar.position = Vector3(0.74, 0.05, 0.02)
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
	# 콘솔 위: 키보드 · 대본 · 헤드셋. 두 콘솔 뒤 모서리에 팔로 세운 모니터 둘 (PGM · PVW, 창 아래쪽),
	# 책상 양 끝 받침 위의 작은 스피커 둘 (운영자 쪽으로 돌림), 가운데 거위목 등
	Mk.box(r, Vector3(0.44, 0.02, 0.14), Vector3(-0.3, y0 + 0.795, z0 + 0.78), Mk.mat(Color("#1a1b1e"), 0.5))
	for row in 4:
		Mk.box(r, Vector3(0.4, 0.006, 0.022), Vector3(-0.3, y0 + 0.808, z0 + 0.73 + row * 0.03), Mk.mat(Color("#2e3034"), 0.45))
	Mk.box(r, Vector3(0.2, 0.012, 0.28), Vector3(-0.3, y0 + 0.786, z0 + 0.43), Mk.mat(Color("#f3f1ea"), 0.8), Vector3(0, 8, 0))
	Mk.tube(r, [Vector3(-0.42, y0 + 0.8, z0 + 0.64), Vector3(-0.42, y0 + 0.92, z0 + 0.64), Vector3(-0.18, y0 + 0.92, z0 + 0.64), Vector3(-0.18, y0 + 0.8, z0 + 0.64)], 0.012, Mk.mat(Color("#18191c"), 0.5))
	for sp: Array in [[-1.3, _pgm_m, "PGM"], [1.0, _pvw_m, "PVW"]]:
		var mxp := float(sp[0])
		var mon := Node3D.new()
		mon.position = Vector3(mxp, y0 + 1.13, z0 + 0.2)
		mon.rotation_degrees.x = -6.0
		r.add_child(mon)
		Mk.soft(mon, Vector3(0.62, 0.38, 0.035), Vector3.ZERO, Mk.mat(Color("#111214"), 0.35), 0.006)
		var q := QuadMesh.new()
		q.size = Vector2(0.58, 0.33)
		Mk.part(mon, q, Vector3(0, 0.005, 0.0185), sp[1])
		Mk.box(mon, Vector3(0.07, 0.022, 0.003), Vector3(0.24, -0.172, 0.0185), Mk.glow(Color("#ff4a3d") if str(sp[2]) == "PGM" else Color("#3ddc6a"), 1.6))
		Mk.box(mon, Vector3(0.12, 0.1, 0.03), Vector3(0, 0, -0.03), Mk.mat(Color("#1b1c1f"), 0.5))
		Mk.cyl(r, 0.018, 0.36, Vector3(mxp, y0 + 0.96, z0 + 0.13), steel, Vector3.ZERO, -1.0, 10)
		Mk.box(r, Vector3(0.07, 0.05, 0.06), Vector3(mxp, y0 + 0.76, z0 + 0.12), steel)
		Mk.box(r, Vector3(0.05, 0.03, 0.06), Vector3(mxp, y0 + 1.13, z0 + 0.155), steel)
	for sp2: Array in [[-2.2, 20.0], [2.18, -20.0]]:
		var sk: Node3D = bk._put(r, Vector3(float(sp2[0]), y0 + 0.78, z0 + 0.32), PI + deg_to_rad(float(sp2[1])))
		Mk.box(sk, Vector3(0.17, 0.05, 0.19), Vector3(0, 0.025, 0), Mk.mat(Color("#3a3d42"), 0.6))
		Mk.soft(sk, Vector3(0.15, 0.24, 0.18), Vector3(0, 0.172, 0), Mk.mat(Color("#1d1e21"), 0.5), 0.01)
		Mk.cyl(sk, 0.05, 0.006, Vector3(0, 0.15, -0.091), Mk.mat(Color("#2a2b2e"), 0.8), Vector3(90, 0, 0), -1.0, 20)
		Mk.cyl(sk, 0.018, 0.008, Vector3(0, 0.245, -0.091), Mk.mat(Color("#55585e"), 0.4, 0.5), Vector3(90, 0, 0), -1.0, 14)
		Mk.sph(sk, 0.004, Vector3(0.05, 0.07, -0.091), Mk.glow(Color("#3d8cff"), 1.4), Vector3.ONE, 6)
	Mk.cyl(r, 0.035, 0.02, Vector3(-0.15, y0 + 0.79, z0 + 0.16), steel, Vector3.ZERO, -1.0, 14)
	Mk.tube(r, [Vector3(-0.15, y0 + 0.8, z0 + 0.16), Vector3(-0.15, y0 + 1.08, z0 + 0.2), Vector3(-0.15, y0 + 1.17, z0 + 0.34)], 0.007, steel)
	Mk.cone(r, 0.04, 0.07, Vector3(-0.15, y0 + 1.15, z0 + 0.36), Mk.mat(Color("#18191c"), 0.5))
	Mk.cyl(r, 0.03, 0.004, Vector3(-0.15, y0 + 1.114, z0 + 0.36), Mk.glow(Color("#ffe2b8"), 1.4), Vector3.ZERO, -1.0, 12)
	# 모니터 벽 (동쪽 벽, 3 × 3): 카메라 셋 · PVW · PGM · 안내 화면 · 조명 큐 · 음향 · 객석
	var cue_p := _page(Vector2i(640, 360), _pg_cue)
	var aud_p := _page(Vector2i(640, 360), _pg_audio)
	_live = [cue_p, aud_p]
	# 1.26.4: 윗줄은 멀티뷰 둘 (CAM 1~6 · CAM 7~11과 안내 화면, 탤리 테두리)과 콘솔에서 고른 카메라
	var mv1 := _page(Vector2i(640, 360), _pg_mv.bind(0))
	var mv2 := _page(Vector2i(640, 360), _pg_mv.bind(6))
	_sel_m = _flat(src_tex(0))
	# 메인 음향 컴퓨터 화면은 믹서 위에 놓고 아래의 PVW 화면과 분리한다.
	var main_mon := Node3D.new()
	main_mon.position = Vector3(1.0, y0 + 1.68, z0 + 0.24)
	main_mon.rotation_degrees.x = -6.0
	r.add_child(main_mon)
	Mk.soft(main_mon, Vector3(0.88, 0.51, 0.045), Vector3.ZERO, blk, 0.012)
	var main_q := QuadMesh.new()
	main_q.size = Vector2(0.83, 0.46)
	Mk.part(main_mon, main_q, Vector3(0, 0.005, 0.023), aud_p)
	Mk.cyl(r, 0.025, 0.83, Vector3(1.0, y0 + 1.19, z0 + 0.11), steel, Vector3.ZERO, -1.0, 12)
	Mk.box(r, Vector3(0.14, 0.09, 0.12), Vector3(1.0, y0 + 1.65, z0 + 0.16), steel)
	_live.append_array([mv1, mv2])
	var tiles := [[mv1, "멀티뷰 CAM 1~6"], [mv2, "멀티뷰 CAM 7~11 · 안내"], [_sel_m, "고른 카메라"],
		[_pvw_m, "PVW 다음 화면"], [_pgm_m, "PGM 나가는 화면"], [_flat(_info_tex), "안내 화면"],
		[cue_p, "조명 큐"], [aud_p, "음향"], [_page(Vector2i(640, 360), _pg_seats), "객석 현황"]]
	# 새 유리 전면 안쪽의 4면 모니터 월: 멀티뷰 · PGM · PVW · 조명 큐를 크게 띄운다.
	var front_displays: Array = [mv1, _pgm_m, _pvw_m, cue_p]
	var front_labels := ["멀티뷰", "PGM · 송출", "PVW · 다음", "조명 큐"]
	var display_z := front_z + 0.62
	var display_frame := Mk.mat(Color("#11151b"), 0.42, 0.55)
	for i in 4:
		var dx := -6.0 + i * 4.0
		var dy := y0 + 1.5
		Mk.box(r, Vector3(3.35, 1.93, 0.065), Vector3(dx, dy, display_z - 0.025), display_frame)
		_screen(r, Vector2(3.25, 1.83), Vector3(dx, dy, display_z + 0.01), front_displays[i])
		for sx: float in [-1.0, 1.0]:
			Mk.box(r, Vector3(0.035, 1.9, 0.025), Vector3(dx + sx * 1.66, dy, display_z + 0.03), steel)
		for sy: float in [-1.0, 1.0]:
			Mk.box(r, Vector3(3.35, 0.035, 0.025), Vector3(dx, dy + sy * 0.95, display_z + 0.03), steel)
		for sx: float in [-1.1, 1.1]:
			Mk.box(r, Vector3(0.045, 0.42, 0.045), Vector3(dx + sx, y0 + 0.34, display_z - 0.02), steel)
		Mk.box(r, Vector3(3.4, 0.055, 0.22), Vector3(dx, y0 + 0.085, display_z - 0.02), blk)
		_lbl(r, str(front_labels[i]), Vector3(dx, y0 + 0.39, display_z + 0.06), 0.74, 0.09, ink)
	_span(r, 9.70, 9.74, y0 + 0.72, y0 + 2.5, 13.5, 16.0, blk)
	for k in 9:
		# 1.26.9: 음향 화면은 벽에서 치우고 음향 컴퓨터 앞 모니터로 옮겼다.
		if k == 7:
			continue
		var cz := 13.95 + (k % 3) * 0.82
		var cy := y0 + 2.12 - int(k / 3.0) * 0.6
		_span(r, 9.66, 9.70, cy - 0.21, cy + 0.21, cz - 0.38, cz + 0.38, Mk.mat(Color("#0b0c0e"), 0.4))
		_screen(r, Vector2(0.72, 0.405), Vector3(9.655, cy, cz), tiles[k][0], -90.0)
		_lbl(r, str(tiles[k][1]), Vector3(9.65, cy - 0.255, cz), 0.6, 0.05, Color("#c8d0d8"), -90.0)
		var tm: Material = null
		if k < 3:
			tm = null
		elif k == 3:
			tm = Mk.glow(Color("#3ddc6a"), 2.0)
		elif k == 4:
			tm = Mk.glow(Color("#ff4a3d"), 2.0)
		if tm != null:
			_span(self, 9.65, 9.66, cy + 0.215, cy + 0.235, cz + 0.22, cz + 0.36, tm)
	# 서쪽 벽: 장비 랙 둘 (앞이 동쪽, 벽에서 10 cm 띄워 뒤로 손이 들어간다)
	_av_rack(r, Vector3(-9.64, y0, 14.55), Vector3(1, 0, 0), [["patch", 1], ["switch", 1], ["router", 2], ["blank", 1], ["rec", 1], ["rec", 1], ["brush", 1], ["ic", 1], ["dmx", 1], ["dmx", 1], ["blank", 1], ["drawer", 2], ["blank", 2], ["cond", 1], ["pdu", 1], ["blank", 2], ["blank", 2], ["blank", 2], ["blank", 2], ["blank", 1], ["drawer", 3], ["blank", 2], ["ups", 3]])
	_av_rack(r, Vector3(-9.64, y0, 15.3), Vector3(1, 0, 0), [["patch", 1], ["patch", 1], ["rx", 1], ["rx", 1], ["rx", 1], ["brush", 1], ["amp", 2], ["blank", 1], ["amp", 2], ["blank", 1], ["amp", 2], ["blank", 1], ["switch", 1], ["cond", 1], ["pdu", 1], ["blank", 2], ["blank", 2], ["blank", 2], ["drawer", 2], ["blank", 2], ["blank", 2], ["blank", 2], ["ups", 3]])
	# 벽면 장비 조작반: 16개 스위치는 모두 실제 부조종실 기능에 연결한다.
	var eq: Node3D = bk._on(r, Vector3(-4.55, y0 + 1.72, 16.18), Vector3(0, 0, -1))
	Mk.box(eq, Vector3(5.35, 1.08, 0.07), Vector3(0, 0, 0.025), Mk.mat(Color("#20252b"), 0.48, 0.4))
	Mk.box(eq, Vector3(5.18, 0.91, 0.012), Vector3(0, -0.015, 0.067), Mk.mat(Color("#30363d"), 0.52, 0.3))
	bk._txt(eq, "부조종실 장비 조작", Vector3(0, 0.39, 0.076), 2.7, 0.12, Color("#e5edf5"), Mk.font_b, false)
	var labels := ["AUTO", "기사", "PGM", "PVW", "로비 TV", "검게", "음악", "다음 곡", "안내", "메인", "객석 등", "앞 조명", "공연 등", "막", "효과", "인터컴"]
	for i in BOOTH_EQ.size():
		var col := i % 8
		var row := int(i / 8.0)
		var bx := -2.25 + col * 0.64
		var by := 0.14 - row * 0.35
		Mk.box(eq, Vector3(0.53, 0.25, 0.035), Vector3(bx, by, 0.082), Mk.mat(Color("#171a1e"), 0.4, 0.4))
		var led := Mk.glow(Color("#55d88a"), 1.0)
		Mk.box(eq, Vector3(0.44, 0.15, 0.012), Vector3(bx, by + 0.015, 0.106), Mk.mat(Color("#38434a"), 0.5))
		Mk.sph(eq, 0.012, Vector3(bx + 0.19, by + 0.08, 0.118), led, Vector3.ONE, 8)
		bk._txt(eq, labels[i], Vector3(bx, by - 0.035, 0.119), 0.4, 0.07, Color("#eaf0f4"), Mk.font_b, false)
		var use_at: Vector3 = eq.global_transform * Vector3(bx, by, 0.14)
		fl._usable("fx:booth:%d" % i, Vector3(0.53, 0.25, 0.17), use_at, rad_to_deg(eq.global_transform.basis.get_euler().y))
	# 천장의 케이블 사다리 (랙 위에서 책상 위로), 책상에서 랙으로 가는 바닥 케이블 덮개
	# 장비 랙 옆에 컴퓨터 본체를 한 줄로 모은다.
	for z: float in [13.55, 13.86]:
		var pc: Node3D = bk._on(r, Vector3(-9.35, y0, z), Vector3(1, 0, 0))
		Mk.soft(pc, Vector3(0.23, 0.48, 0.48), Vector3(0, 0.25, 0.25), blk, 0.015)
		Mk.box(pc, Vector3(0.2, 0.44, 0.012), Vector3(0, 0.25, 0.495), steel)
		for j in 8:
			Mk.box(pc, Vector3(0.15, 0.008, 0.003), Vector3(0, 0.12 + j * 0.026, 0.503), blk)
		Mk.sph(pc, 0.008, Vector3(0.065, 0.43, 0.505), Mk.glow(Color("#64baff"), 1.2), Vector3.ONE, 8)
		_blk(Vector3(0.48, 0.49, 0.23), Vector3(-9.35, y0 + 0.245, z))
	var tray := Mk.mat(Color("#8d9196"), 0.45, 0.6)
	for zz: float in [14.2, 14.5]:
		_span(r, -9.6, 1.9, top - 0.22, top - 0.2, zz - 0.01, zz + 0.01, tray)
	var tx := -9.55
	while tx < 1.9:
		_span(r, tx, tx + 0.02, top - 0.22, top - 0.205, 14.2, 14.5, tray)
		tx += 0.3
	for zz: float in [14.25, 14.33, 14.42]:
		Mk.tube(r, [Vector3(-2.4, top - 0.18, zz), Vector3(1.9, top - 0.18, zz)], 0.012, Mk.mat(Color("#111214"), 0.7))
	for sx: float in [-1.0, 1.0]:
		Mk.cyl(r, 0.006, 0.2, Vector3(-1.0 + sx * 1.2, top - 0.1, 14.35), tray, Vector3.ZERO, -1.0, 6)
	Mk.tube(r, [Vector3(-2.0, top - 0.18, 14.42), Vector3(-2.0, y0 + 1.9, 14.42)], 0.02, Mk.mat(Color("#111214"), 0.7))
	_span(r, -1.8, -0.2, y0, y0 + 0.012, 14.2, 14.32, Mk.mat(Color("#2a2b2e"), 0.7))
	# 인터컴 벽 국 (뒤 벽 서쪽: 채널 키 넷, 작은 화면, 볼륨 손잡이, 스피커, 거위목 마이크)과 헤드셋 걸이
	var ic: Node3D = bk._on(r, Vector3(4.8, y0 + 1.35, 16.2), Vector3(0, 0, -1))
	Mk.box(ic, Vector3(0.36, 0.24, 0.07), Vector3(0, 0, 0.035), Mk.mat(Color("#2b2d31"), 0.45, 0.4))
	Mk.box(ic, Vector3(0.12, 0.05, 0.002), Vector3(-0.09, 0.07, 0.071), Mk.glow(Color("#7fb6e8"), 0.9))
	bk._txt(ic, "인터컴 1  무대", Vector3(-0.09, 0.07, 0.0725), 0.11, 0.02, Color("#0d1a2a"), Mk.font_r, false)
	for b in 4:
		Mk.box(ic, Vector3(0.055, 0.035, 0.012), Vector3(-0.13 + b * 0.065, -0.03, 0.076), Mk.mat(Color("#d8d8d4"), 0.4))
		Mk.box(ic, Vector3(0.012, 0.006, 0.002), Vector3(-0.13 + b * 0.065, -0.005, 0.071), Mk.glow(Color("#3ddc6a") if b != 1 else Color("#f0c040"), 1.6))
		bk._txt(ic, ["무대", "조명", "음향", "전체"][b], Vector3(-0.13 + b * 0.065, -0.07, 0.0715), 0.05, 0.016, Color("#e9ecef"), Mk.font_r, false)
	Mk.cyl(ic, 0.022, 0.02, Vector3(0.12, 0.06, 0.08), Mk.mat(Color("#c9ccd0"), 0.35, 0.7), Vector3(90, 0, 0), -1.0, 16)
	for i in 5:
		Mk.box(ic, Vector3(0.06, 0.003, 0.002), Vector3(0.12, -0.0 - i * 0.01, 0.0705), Mk.mat(Color("#0b0c0d"), 0.8))
	Mk.tube(ic, [Vector3(0.0, 0.12, 0.05), Vector3(0.0, 0.22, 0.09), Vector3(0.04, 0.27, 0.2)], 0.006, Mk.mat(Color("#18191c"), 0.5))
	Mk.cyl(ic, 0.012, 0.05, Vector3(0.045, 0.275, 0.22), Mk.mat(Color("#18191c"), 0.5), Vector3(70, 0, 0), -1.0, 10)
	Mk.sph(ic, 0.004, Vector3(0.05, 0.285, 0.245), Mk.glow(Color("#ff3b30"), 1.2), Vector3.ONE, 6)
	var hk: Node3D = bk._on(r, Vector3(-1.5, y0 + 1.5, 16.2), Vector3(0, 0, -1))
	Mk.cyl(hk, 0.008, 0.06, Vector3(0, 0, 0.03), steel, Vector3(90, 0, 0), -1.0, 8)
	Mk.tube(hk, [Vector3(-0.09, -0.02, 0.06), Vector3(-0.09, 0.08, 0.06), Vector3(0.0, 0.13, 0.06), Vector3(0.09, 0.08, 0.06), Vector3(0.09, -0.02, 0.06)], 0.009, Mk.mat(Color("#18191c"), 0.5))
	for sx: float in [-1.0, 1.0]:
		Mk.cyl(hk, 0.04, 0.03, Vector3(sx * 0.09, -0.03, 0.06), Mk.mat(Color("#2a2b2e"), 0.6), Vector3(0, 0, 90), -1.0, 16)
	Mk.tube(hk, [Vector3(-0.09, -0.05, 0.07), Vector3(-0.06, -0.08, 0.1), Vector3(0.02, -0.07, 0.12)], 0.005, Mk.mat(Color("#18191c"), 0.5))
	# 무전기 충전대 (뒤 벽 선반, 여섯 칸에 무전기 넷)
	var rs: Node3D = bk._on(r, Vector3(-1.95, y0 + 0.95, 16.2), Vector3(0, 0, -1))
	Mk.box(rs, Vector3(0.5, 0.02, 0.18), Vector3(0, 0, 0.09), bk.oak)
	for sx: float in [-0.2, 0.2]:
		Mk.box(rs, Vector3(0.02, 0.1, 0.12), Vector3(sx, -0.06, 0.06), steel)
	Mk.box(rs, Vector3(0.44, 0.05, 0.12), Vector3(0, 0.035, 0.09), Mk.mat(Color("#232427"), 0.5))
	for i in 6:
		var rx := -0.18 + i * 0.072
		Mk.box(rs, Vector3(0.006, 0.005, 0.001), Vector3(rx, 0.05, 0.151), Mk.glow(Color("#3ddc6a") if i < 4 else Color("#ff6a3d"), 1.6))
		if i < 4:
			Mk.soft(rs, Vector3(0.055, 0.12, 0.035), Vector3(rx, 0.12, 0.09), Mk.mat(Color("#1b1c1f"), 0.5), 0.008)
			Mk.cyl(rs, 0.006, 0.08, Vector3(rx + 0.015, 0.22, 0.085), Mk.mat(Color("#1b1c1f"), 0.5), Vector3.ZERO, -1.0, 8)
			Mk.box(rs, Vector3(0.035, 0.022, 0.002), Vector3(rx, 0.13, 0.1085), Mk.mat(Color("#3a4a3a"), 0.4))
	fl._usable("intercom:aud", Vector3(0.4, 0.3, 0.2), O + Vector3(4.8, y0 + 1.35, 16.08))
	var rw := Mk.world_of(rs)
	fl._usable("radio:aud_booth", Vector3(0.5, 0.3, 0.22), rw * Vector3(0, 0.12, 0.09), rad_to_deg(rw.basis.get_euler().y))
	# 분전반 (뒤 벽 동쪽 끝, 문짝이 닿지 않는 자리): 철문, 손잡이, 이름표
	var pb: Node3D = bk._on(r, Vector3(1.95, y0 + 1.55, 16.2), Vector3(0, 0, -1))
	Mk.box(pb, Vector3(0.42, 0.6, 0.1), Vector3(0, 0, 0.05), Mk.mat(Color("#d9d9d4"), 0.5, 0.2))
	Mk.box(pb, Vector3(0.39, 0.57, 0.004), Vector3(0, 0, 0.102), Mk.mat(Color("#e3e3de"), 0.45, 0.2))
	Mk.box(pb, Vector3(0.014, 0.08, 0.02), Vector3(0.16, 0, 0.11), Mk.mat(Color("#3a3d42"), 0.5))
	Mk.box(pb, Vector3(0.16, 0.04, 0.002), Vector3(0, 0.22, 0.105), Mk.mat(Color("#f7f6f2"), 0.6))
	bk._txt(pb, "부조종실 분전반", Vector3(0, 0.22, 0.107), 0.14, 0.022, Color("#24282d"), Mk.font_r, false)
	Mk.box(pb, Vector3(0.06, 0.06, 0.002), Vector3(-0.13, -0.2, 0.105), Mk.mat(Color("#f0c040"), 0.5))
	# 객석 등 단추판 (문 옆), 시계 (서쪽 벽 랙 위)
	var lp: Node3D = bk._on(r, Vector3(-0.95, y0 + 1.25, 16.2), Vector3(0, 0, -1))
	Mk.box(lp, Vector3(0.14, 0.22, 0.012), Vector3(0, 0, 0.006), Mk.mat(Color("#f3f2ee"), 0.4))
	for i in 6:
		Mk.box(lp, Vector3(0.09, 0.022, 0.008), Vector3(0, 0.07 - i * 0.028, 0.014), Mk.mat(Color("#e9e8e3"), 0.3))
		Mk.box(lp, Vector3(0.008, 0.008, 0.002), Vector3(-0.035, 0.07 - i * 0.028, 0.0185), Mk.glow(Color("#ffb257") if i == 1 else Color("#7a7d82"), 1.0 if i == 1 else 0.2))
	bk._txt(lp, "객석 등", Vector3(0, 0.1, 0.013), 0.1, 0.018, Color("#24282d"), Mk.font_r, false)
	bk._clock(r, Vector3(-9.74, y0 + 2.2, 15.98), Vector3(1, 0, 0))
	# 문 위 "공연 중" 등 (콘솔에서 켠다. 로비의 문 위 등도 함께)
	_air_sign(Vector3(0, y0 + 2.49, 16.194), Vector3(0, 0, -1), 0.8, 0.18)
	# 천장 (모두 텍스 칸 가운데): LED 평판 둘, 책상 위 은은한 줄 등, 스프링클러 둘, 감지기, 급기구, 환기구, 점검구
	for x: float in [-1.2, 1.2]:
		bk._panel(r, x, 15.25, top, bk.led)
	for x: float in [-8.4, -6.0, -3.6, 3.6, 6.0, 8.4]:
		bk._panel(r, x, 15.25, top, bk.led)
		_om(Vector3(x, top - 0.2, 15.25), 2.5, 0.45)
	for x: float in [-6.0, -1.8, 1.8, 6.0]:
		for z: float in [8.65, 11.05]:
			bk._panel(r, x, z, top, bk.led)
	# 좌우 운영 콘솔은 전면 모니터 월을 향해 재배치한다.
	var side_z := 9.55
	for x: float in [-6.4, 6.4]:
		_span(r, x - 1.25, x + 1.25, y0 + 0.74, y0 + 0.79, side_z, side_z + 0.75, desk_m)
		_blk(Vector3(2.5, 0.79, 0.75), Vector3(x, y0 + 0.395, side_z + 0.375))
		# 작업면, 케이블 덮개, 키보드와 마우스
		Mk.soft(r, Vector3(2.4, 0.016, 0.69), Vector3(x, y0 + 0.798, side_z + 0.38), Mk.mat(Color("#272c33"), 0.6), 0.012)
		Mk.soft(r, Vector3(0.54, 0.023, 0.17), Vector3(x - 0.28, y0 + 0.817, side_z + 0.61), blk, 0.012)
		for row in 3:
			for col in 12:
				Mk.box(r, Vector3(0.032, 0.008, 0.034), Vector3(x - 0.515 + col * 0.041, y0 + 0.833, side_z + 0.405 + row * 0.048), steel)
		Mk.soft(r, Vector3(0.075, 0.032, 0.12), Vector3(x + 0.12, y0 + 0.824, side_z + 0.45), blk, 0.025)
		Mk.box(r, Vector3(2.35, 0.05, 0.055), Vector3(x, y0 + 0.81, side_z + 0.06), steel)
		for dx: float in [-1.03, 1.03]:
			Mk.soft(r, Vector3(0.36, 0.67, 0.62), Vector3(x + dx, y0 + 0.38, side_z + 0.36), steel, 0.018)
			Mk.box(r, Vector3(0.32, 0.06, 0.57), Vector3(x + dx, y0 + 0.035, side_z + 0.36), blk)
			for drawer in 3:
				var dy := y0 + 0.19 + drawer * 0.2
				Mk.box(r, Vector3(0.32, 0.18, 0.018), Vector3(x + dx, dy, side_z + 0.528), blk)
				Mk.box(r, Vector3(0.15, 0.018, 0.025), Vector3(x + dx, dy + 0.035, side_z + 0.545), steel)
		for dx: float in [-0.65, 0.05]:
			Mk.cyl(r, 0.025, 0.3, Vector3(x + dx, y0 + 0.94, side_z + 0.22), steel, Vector3.ZERO, -1.0, 10)
			Mk.soft(r, Vector3(0.635, 0.375, 0.035), Vector3(x + dx, y0 + 1.13, side_z + 0.225), blk, 0.012)
			_screen(r, Vector2(0.6, 0.34), Vector3(x + dx, y0 + 1.13, side_z + 0.25), _pgm_m if dx < 0 else _pvw_m)
		var station: Node3D = bk._on(r, Vector3(x + 0.85, y0 + 0.91, side_z + 0.3), Vector3(0, 0, 1))
		Mk.box(station, Vector3(0.25, 0.16, 0.09), Vector3.ZERO, steel)
		Mk.box(station, Vector3(0.14, 0.05, 0.005), Vector3(0, 0.03, 0.05), Mk.glow(Color("#75b9ed"), 1.0))
		fl._usable("intercom:aud:%s" % str(x), Vector3(0.28, 0.2, 0.16), O + Vector3(x + 0.85, y0 + 0.91, side_z + 0.3))
		_task_chair(r, Vector3(x, y0, side_z + 1.25), 0.0)
	_span(r, -2.0, 1.7, top - 0.03, top, 13.5, 13.6, Mk.mat(Color("#2a2c30"), 0.5, 0.4))
	_span(r, -1.98, 1.68, top - 0.034, top - 0.03, 13.51, 13.59, Mk.glow(Color("#ffe6c4"), 0.9))
	bk._sprk(r, -0.6, 14.05, top)
	bk._sprk(r, 0.6, 15.25, top)
	bk._diffuser(r, 1.8, 15.25, top)
	Floors.vent_square(r, Vector3(-1.8, top - 0.02, 15.25), 0.3)
	bk._hatch(r, -1.8, 15.85, top, 0.45)
	# 운영 의자 둘 (앉아서 콘솔을 쓴다)
	for x: float in [-1.1, 1.1]:
		_task_chair(r, Vector3(x, y0, z0 + 1.55), 0.0)
		# 1.26.4: 서쪽 의자에는 부조종실 직원이 앉는다 (aud_crew)
		if x > 0.0:
			_sit(Vector3(x, y0, z0 + 1.55), 0.0, Vector3(x, y0, z0 + 2.2))
	Mk.merge(r)
	_om(Vector3(0, y0 + 2.3, 14.9), 4.2, 1.1)
	# 1.27.1: 앞쪽 절반의 천장 등 (유리에 비치지 않게 뒤쪽보다 어둡게)
	for x: float in [-6.0, 0.0, 6.0]:
		_om(Vector3(x, top - 0.35, 9.85), 5.0, 0.75)


## 원격 카메라 셋: CAM 1 (2층 천장), CAM 2 (2층 오른쪽 벽), CAM 3 (무대 왼쪽 벽). 머리가 실제로 돈다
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
	# 1.27.1: 뒤 가운데에 굵은 봉으로 서서 콘솔만 찍었다 → 앞 유리 바로 뒤, 모니터 사이 틈의 천장
	var cam1_at := Vector3(0.2, M + 2.12, BF + 0.55)
	Mk.cyl(self, 0.022, 0.3, Vector3(cam1_at.x, M + 2.45, cam1_at.z), dark, Vector3.ZERO, -1.0, 12)
	Mk.cyl(self, 0.07, 0.02, Vector3(cam1_at.x, M + 2.585, cam1_at.z), dark, Vector3.ZERO, -1.0, 16)
	_add_cam(cam1_at, h1, Vector3(0, 0.07, -0.45), t1)
	var h2 := Node3D.new()
	add_child(h2)
	var t2 := _lamp_m()
	Mk.sph(h2, 0.13, Vector3.ZERO, Mk.mat(Color("#e8e8e6"), 0.35), Vector3.ONE, 16)
	Mk.cyl(h2, 0.05, 0.06, Vector3(0, -0.02, -0.12), lens, Vector3(90, 0, 0), -1.0, 12)
	Mk.box(h2, Vector3(0.03, 0.02, 0.02), Vector3(0, 0.1, -0.08), t2)
	var cam2_at := Vector3(9.2, M + 1.72, BF + 0.65)
	Mk.box(self, Vector3(0.45, 0.08, 0.08), Vector3(9.48, cam2_at.y, cam2_at.z), dark)
	_add_cam(cam2_at, h2, Vector3(0, -0.02, -0.2), t2)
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


## 외부 카메라 넷 [자리, 보는 곳, 화면 너비]: 골목에 있는 문화회관 앞벽 좌우와 정문 차양 위 (세계 좌표).
## 1.27.1: 안쪽 공간(x 160) 바깥 허공에 달려 있어 화면이 까맣게 나왔다. 몸체는 front()가 골목에 만든다.
const WALL_Z := 11.4  # Street.WALL (상수끼리 서로 불러 멈추지 않게 숫자로)
const OUT_CAMS := [
	[Vector3(-8.15, 3.05, WALL_Z - 0.34), Vector3(-13.5, 0.6, 7.4), 9.0],
	[Vector3(-2.75, 3.05, WALL_Z - 0.34), Vector3(1.0, 0.8, 5.2), 7.0],
	[Vector3(-7.2, 3.05, WALL_Z - 1.0), Vector3(-5.2, 0.7, WALL_Z - 4.2), 6.0],
	[Vector3(-3.9, 3.05, WALL_Z - 1.0), Vector3(-4.7, 0.3, 7.7), 4.0]]


func _outside_cams() -> void:
	for rig: Array in OUT_CAMS:
		var h := Node3D.new()
		add_child(h)
		_add_cam((rig[0] as Vector3) - O, h, Vector3(0, 0.0, -0.27), _lamp_m())
		var ci := cams.size() - 1
		var c: Dictionary = cams[ci]
		var home := aim_at(ci, (rig[1] as Vector3) - O, float(rig[2]))
		(c.pre as Array)[0] = home
		c.home = home
		set_angle(ci, home)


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
	# 1.24.2: 무대 끝 흰 안전선, 앞면에 박은 앞쪽 보조 스피커 넷 (망), 앞 모니터 스피커 둘, 프로시니엄 양옆에 매단 라인 어레이
	_span(r, -10.0, 10.0, STAGE, STAGE + 0.002, APRON - 0.12, APRON - 0.07, Mk.mat(Color("#e8e6df"), 0.6))
	for fx: float in [-5.0, -1.7, 1.7, 5.0]:
		_span(r, fx - 0.18, fx + 0.18, 0.3, 0.7, APRON, APRON + 0.006, Mk.mat(Color("#1d1e20"), 0.85, 0.3))
		_span(r, fx - 0.18, fx + 0.18, 0.3, 0.31, APRON, APRON + 0.008, Mk.mat(Color("#3a3b3e"), 0.5, 0.5))
	for wx: float in [-5.5, 5.5]:
		bk._wedge(r, Vector3(wx, STAGE, APRON - 0.45), 0.0, false)
	for sx: float in [-1.0, 1.0]:
		_line_array(r, Vector3(7.7 * sx, 8.6, -3.5), deg_to_rad(-8.0 * sx))
	_blk(Vector3(16.0, 1.2, 0.2), Vector3(0, 0.6, APRON - 0.1))
	for sx: float in [-1.0, 1.0]:
		for i in range(1, 5):
			var za := APRON + 1.2 - i * 0.3
			# 1.26.2: 맨 위 단이 무대 앞 턱 밑으로 1 cm 들어가 윗면이 같은 자리에서 깜빡였다 → 턱 앞에서 끊는다
			_span(r, minf(8.0 * sx, 9.97 * sx), maxf(8.0 * sx, 9.97 * sx), 0.0, i * 0.25, maxf(za, APRON + 0.01) if i == 4 else za, za + 0.3, Mk.mat(Color("#2a2523"), 0.8))
			_span(r, minf(8.0 * sx, 9.97 * sx), maxf(8.0 * sx, 9.97 * sx), i * 0.25 - 0.015, i * 0.25 + 0.002, za + 0.25, za + 0.3, Mk.mat(Color("#8a7a60"), 0.6))
		# 1.24.4: 손잡이가 기둥 없이 떠 있었다: 바닥 · 단 · 무대에 세운 기둥 넷 (둥근 받침판), 아래 끝을 꺾어 내린 손잡이, 중간 가로대
		var rl := Mk.chrome()
		# 1.27.1: 난간 아래쪽 절반은 비워 앞 통로에서 계단으로 들어선다 (전에는 통로 끝이 막혔다)
		Mk.tube(r, [Vector3(8.05 * sx, 1.48, APRON + 0.44), Vector3(8.05 * sx, 1.6, APRON + 0.42), Vector3(8.05 * sx, 1.95, APRON), Vector3(8.05 * sx, 1.95, APRON - 0.3)], 0.022, rl)
		Mk.tube(r, [Vector3(8.05 * sx, 1.17, APRON + 0.4), Vector3(8.05 * sx, 1.5, APRON), Vector3(8.05 * sx, 1.5, APRON - 0.26)], 0.012, rl)
		_span(r, minf(7.7 * sx, 7.99 * sx), maxf(7.7 * sx, 7.99 * sx), 0.0, 0.25, APRON + 0.45, APRON + 1.08, Mk.mat(Color("#2a2523"), 0.8))
		_span(r, minf(7.7 * sx, 7.75 * sx), maxf(7.7 * sx, 7.75 * sx), 0.235, 0.253, APRON + 0.45, APRON + 1.08, Mk.mat(Color("#8a7a60"), 0.6))
		for pz: float in [APRON + 0.4, APRON - 0.26]:
			var climb := (APRON + 1.2 - pz) / 1.2
			var fy := STAGE if pz <= APRON else ceilf(clampf(climb, 0.0, 1.0) * 4.0 - 0.001) * 0.25
			var ry := clampf(0.95 + climb, 0.95, 1.95) - 0.02
			Mk.cyl(r, 0.017, ry - fy, Vector3(8.05 * sx, (fy + ry) / 2.0, pz), rl, Vector3.ZERO, -1.0, 10)
			Mk.cyl(r, 0.038, 0.012, Vector3(8.05 * sx, fy + 0.006, pz), rl, Vector3.ZERO, -1.0, 14)
		_blk(Vector3(0.08, 1.95, 0.4), Vector3(7.98 * sx, 0.975, APRON + 0.22))
	# 프로시니엄 벽 (열린 곳 x -7..7, 높이 8.5까지)과 가장자리 나무 띠
	_holed(r, "x", PROS - 0.2, PROS + 0.2, -10.0, 10.0, 0.0, CEIL, [[-7.6, 7.6, STAGE - 0.03, 8.5]], Mk.mat(Color("#2a211c"), 0.7))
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
		lf.position = Vector3(-7.65 * sx, STAGE, PROS - 0.4)
		lf.rotation_degrees.y = 0.0 if sx > 0.0 else 180.0
		add_child(lf)
		_leaves.append(lf)
	for k in 48:
		Mk.cyl(r, 0.09, 0.95, Vector3(-6.9 + k * 0.294, 8.02, PROS - 0.3 - (k % 2) * 0.06), velvet, Vector3.ZERO, -1.0, 8)
	_span(r, -7.6, 7.6, 7.53, 7.56, PROS - 0.42, PROS - 0.2, Mk.mat(Color("#b08d4a"), 0.5, 0.3))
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

## 1.24.2: 로비와 소강당 사이 복도. 돌 타일 바닥과 돌 걸레받이, 칠한 벽과 벽 보호대, 흡음 텍스 천장 (매입 등 · 스프링클러 · 감지기 ·
## 급기구 · 환기구 · 점검구 · CCTV), 열어 둔 유리문 둘 (알루미늄 틀 · 손잡이 · 바닥 회전축 · 문 멈춤), 소화기함, 비상구 유도등과 통로 유도등,
## 골목 사진전 액자, 긴 의자, 소강당 문패
func _corridor() -> void:
	var r := _room()
	var top := L + 3.2
	var paint: Material = bk.paint_w
	var stone := _tile_mat("aud_lobby", 3, Color("#ddd7cd"), Color("#aea495"), Color("#958e84"), 11, 0.3, 0.3)
	var granite: Material = Back._speckle("aud_granite", Color("#4a4643"), [Color("#2c2a28"), Color("#6c6661"), Color("#8f8880")])
	var alu: Material = bk.alu
	_span(r, 10.3, 12.9, L - 0.1, L, 12.0, 21.0, stone)
	_span(r, 10.3, 12.9, top, top + 0.1, 12.0, 21.0, bk.ceil_t)
	var grid := Mk.mat(Color("#e9e8e3"), 0.5)
	for gx: float in [10.7, 11.3, 11.9, 12.5]:
		_span(r, gx - 0.006, gx + 0.006, top - 0.006, top, 12.0, 21.0, grid)
	for k in range(1, 15):
		var gz := 12.0 + k * 0.6
		_span(r, 10.3, 12.9, top - 0.006, top, gz - 0.006, gz + 0.006, grid)
	_span(r, 10.3, 12.9, L, top, 11.8, 12.0, paint, true)
	_span(r, 10.3, 12.9, L, top, 21.0, 21.2, paint, true)
	_span(r, 12.9, 13.1, L, top, 14.0, 21.2, paint, true)
	_span(r, 10.3, 10.31, L, top, 12.0, 16.45, paint)
	# 돌 걸레받이 (로비 문 · 소강당 문 자리는 끊는다), 벽 보호대 (문, 열어 둔 유리문, 소화기함 자리는 끊는다)
	bk._band(r, 10.3, 12.9, 12.0, 21.0, L, L + 0.1, 0.016, granite, [["w", 17.93, 19.67], ["e", 12.53, 13.87]], "nswe")
	bk._rail(r, 10.31, 12.9, 12.0, 21.0, L, [["w", 17.05, 21.0], ["e", 12.45, 13.95], ["n", 10.55, 11.05]], "nswe")
	# 로비 문의 복도 쪽 문선
	for s: Array in [[17.93, 18.0], [19.6, 19.67]]:
		_span(r, 10.3, 10.315, L, L + 2.47, float(s[0]), float(s[1]), bk.walnut)
	_span(r, 10.3, 10.315, L + 2.4, L + 2.47, 17.93, 19.67, bk.walnut)
	# 열어 둔 유리문 둘: 강화 유리, 알루미늄 선틀 · 윗막이 · 아랫막이, 바깥쪽 세운 손잡이, 경첩 쪽 바닥 회전축과 위 회전축, 벽의 문 멈춤
	var gl := Mk.glass(Color(0.75, 0.85, 0.92, 0.18))
	var dark_alu := Mk.mat(Color("#3a3d42"), 0.35, 0.7)
	for lf: Array in [[17.15, 17.95, 17.95], [19.65, 20.45, 19.65]]:
		var a := float(lf[0])
		var b := float(lf[1])
		var hz := float(lf[2])
		var fz := a if hz == b else b
		_span(r, 10.368, 10.378, L + 0.14, L + 2.3, a + 0.05, b - 0.05, gl)
		for sz: Array in [[a, a + 0.05], [b - 0.05, b]]:
			_span(r, 10.355, 10.39, L + 0.02, L + 2.36, float(sz[0]), float(sz[1]), dark_alu)
		_span(r, 10.355, 10.39, L + 2.3, L + 2.36, a, b, dark_alu)
		_span(r, 10.355, 10.39, L + 0.02, L + 0.14, a, b, dark_alu)
		var pz := fz + (0.09 if fz == a else -0.09)
		Mk.cyl(r, 0.014, 0.7, Vector3(10.435, L + 1.05, pz), bk.ss, Vector3.ZERO, -1.0, 12)
		for hy: float in [0.75, 1.35]:
			Mk.cyl(r, 0.008, 0.045, Vector3(10.413, L + hy, pz), bk.ss, Vector3(0, 0, 90), -1.0, 8)
		Mk.cyl(r, 0.03, 0.006, Vector3(10.372, L + 0.003, hz + (0.035 if hz == a else -0.035)), alu, Vector3.ZERO, -1.0, 14)
		var sz2 := fz + (0.1 if fz == a else -0.1)
		Mk.cyl(r, 0.018, 0.035, Vector3(10.3275, L + 0.08, sz2), bk.ss, Vector3(0, 0, 90), -1.0, 12)
		Mk.cyl(r, 0.02, 0.01, Vector3(10.35, L + 0.08, sz2), bk.rubber, Vector3(0, 0, 90), -1.0, 12)
	# 천장: 매입 등 셋, 스프링클러 둘, 감지기, 급기구 둘, 환기구, 점검구, CCTV (모두 텍스 칸 가운데)
	for z: float in [13.5, 16.5, 19.5]:
		bk._down(r, 11.6, z, top, bk.led_w)
	for z: float in [15.3, 18.3]:
		bk._sprk(r, 11.6, z, top)
	bk._smoke(r, 11.6, 17.1, top)
	for z: float in [14.1, 20.1]:
		bk._diffuser(r, 11.6, z, top)
	Floors.vent_square(r, Vector3(11.0, top - 0.02, 17.7), 0.3)
	bk._hatch(r, 12.2, 12.9, top, 0.45)
	bk._cctv(r, 12.2, 20.7, top)
	# 비상구 유도등 (로비 문 위 복도 쪽), 통로 유도등 (동쪽 벽 아래, 로비 쪽 화살표), 소화기함 (북쪽 벽)
	bk._exit_sign(r, Vector3(10.315, L + 2.62, 18.8), Vector3(1, 0, 0))
	bk._guide(r, Vector3(12.9, L + 0.45, 14.5), Vector3(-1, 0, 0), "→")
	bk._ext_cab(r, Vector3(10.8, L, 12.0), Vector3(0, 0, 1))
	# 골목 사진전: 서쪽 벽의 액자 셋 (검은 틀, 흰 매트, 사진, 아래 작은 설명판), 위 제목 띠와 액자 등
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var cols := [Color("#7a8fa8"), Color("#a8865a"), Color("#5f7a5a")]
	var names := ["1987 · 골목 쌀집", "1994 · 모퉁이 이발소", "2003 · 문화회관 짓던 해"]
	for k in 3:
		var z := 12.95 + k * 1.3
		_span(r, 10.31, 10.345, L + 1.15, L + 1.85, z - 0.38, z + 0.38, Mk.mat(Color("#1f1f21"), 0.4))
		_span(r, 10.345, 10.348, L + 1.19, L + 1.81, z - 0.34, z + 0.34, Mk.mat(Color("#f4f1ea"), 0.9))
		_span(r, 10.348, 10.35, L + 1.27, L + 1.73, z - 0.26, z + 0.26, Mk.mat(cols[k], 0.8))
		for bb in 3:
			var bh := rng.randf_range(0.12, 0.3)
			_span(r, 10.35, 10.352, L + 1.27, L + 1.27 + bh, z - 0.24 + bb * 0.17, z - 0.1 + bb * 0.17, Mk.mat(Color(cols[k]).darkened(0.35 + bb * 0.1), 0.8))
		_span(r, 10.31, 10.318, L + 0.99, L + 1.07, z - 0.16, z + 0.16, Mk.mat(Color("#f4f3ef"), 0.4))
		_lbl(r, names[k], Vector3(10.32, L + 1.03, z), 0.3, 0.035, Color("#2b2d31"), 90.0, Mk.font_r)
		Mk.cyl(r, 0.012, 0.13, Vector3(10.375, L + 2.0, z), Mk.mat(Color("#2b2d31"), 0.4, 0.6), Vector3(0, 0, 90), -1.0, 10)
		Mk.box(r, Vector3(0.05, 0.04, 0.4), Vector3(10.47, L + 1.99, z), Mk.mat(Color("#2b2d31"), 0.4, 0.6))
		Mk.box(r, Vector3(0.01, 0.006, 0.36), Vector3(10.47, L + 1.967, z), Mk.glow(Color("#fff0da"), 1.2))
	_span(r, 10.31, 10.36, L + 2.12, L + 2.4, 13.2, 15.4, Mk.mat(Color("#1d1e21"), 0.4))
	_lbl(r, "골목 사진전 · 우리 동네 오래된 가게", Vector3(10.365, L + 2.26, 14.3), 2.0, 0.14, Color("#f3ece0"), 90.0)
	# 소강당 문 위 표시 (돌출 판), 문 옆 문패
	_span(r, 12.85, 12.9, L + 2.52, L + 2.85, 12.6, 13.8, Mk.mat(Color("#1d1e21"), 0.4))
	_lbl(r, "소강당", Vector3(12.845, L + 2.685, 13.2), 0.9, 0.22, Color("#f3ece0"), -90.0)
	bk._plaque(r, Vector3(12.9, L + 1.5, 14.25), Vector3(-1, 0, 0), "소강당", "관객 출입구")
	# 긴 의자 (동쪽 벽, 셋이 앉는다)
	bk._bench(r, Vector3(12.6, L, 16.0), PI / 2.0, 2.0)
	for dz: float in [-0.65, 0.0, 0.65]:
		bk._sit_at(Vector3(12.6, L, 16.0 + dz), 0.44, PI / 2.0, Vector3(12.0, L, 16.0 + dz))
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
	var carpet := Back._speckle("aud_small_carpet", Color("#33343c"), [Color("#22232a"), Color("#4a4b56"), Color("#5c4b3a")])
	var stage_m := Floors._surf("floor_wood", 0.625, 0.8, "floor_wood_n", 0.6, "floor_wood_r", Color("#a87850"), 0.2)
	var wall: Material = bk.paint_w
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
	# 1.24.2: 천장은 흡음 텍스와 T자 틀 (등 · 스프링클러 · 감지기 · 급기구 · 점검구는 칸 가운데)
	_span(r, 12.9, 27.1, S_TOP, S_TOP + 0.1, -0.2, 14.2, bk.ceil_t)
	var grid := Mk.mat(Color("#e9e8e3"), 0.5)
	for k in range(-11, 11):
		var gx := 20.3 + k * 0.6
		_span(r, gx - 0.006, gx + 0.006, S_TOP - 0.006, S_TOP, 0.0, 14.0, grid)
	for k in 23:
		var gz := 0.3 + k * 0.6
		_span(r, 13.1, 26.9, S_TOP - 0.006, S_TOP, gz - 0.006, gz + 0.006, grid)
	for x: float in [17.6, 22.4]:
		for z: float in [4.8, 8.4]:
			bk._sprk(r, x, z, S_TOP)
	for z: float in [4.8, 12.0]:
		bk._smoke(r, 20.0, z, S_TOP)
	for x: float in [15.8, 24.2]:
		bk._diffuser(r, x, 12.0, S_TOP)
	bk._hatch(r, 24.2, 1.2, S_TOP, 0.45)
	# 옆 벽 위: 검은 펠트 위 참나무 살 판 (대강당의 확산판과 다르게 촘촘한 세로 살). 동쪽 비상구 위와 서쪽 문 옆은 비운다
	var felt := Mk.fabric(Color("#1c1b1a"))
	for sx: float in [13.12, 26.88]:
		var n := 0
		var z := 1.8
		while z < 13.0:
			var x := sx + (0.02 if sx < 20.0 else -0.02)
			if not (sx < 20.0 and z > 10.5) and not (sx > 20.0 and z < 3.0):
				_span(r, x - 0.02, x + 0.02, 2.5, 5.9, z + 0.03, z + 1.17, felt)
				var face := sx + (0.04 if sx < 20.0 else -0.04)
				var q := 0
				var qz := z + 0.06
				while qz < z + 1.12:
					_span(r, minf(face, face + (0.025 if sx < 20.0 else -0.025)), maxf(face, face + (0.025 if sx < 20.0 else -0.025)), 2.52, 5.88, qz, qz + 0.032, wood_a if (q + n) % 3 != 0 else wood_b)
					qz += 0.065
					q += 1
				_span(r, minf(face, face + (0.03 if sx < 20.0 else -0.03)), maxf(face, face + (0.03 if sx < 20.0 else -0.03)), 5.88, 5.92, z + 0.03, z + 1.17, bk.walnut)
			n += 1
			z += 1.2
	# 1.24.2: 복도 쪽 문 (문틀 · 문선 · 문턱, 한 짝 문은 강당 안쪽 벽에 붙여 열어 둔다)
	var dn := Node3D.new()
	dn.position = Vector3(13.1, 0, 0)
	dn.rotation_degrees.y = -90.0
	r.add_child(dn)
	_door_set(dn, 12.6, 13.8, L, L + 2.4, true, 0.0, 0.2, true)
	for x: float in [15.8, 20.0, 24.2]:
		for z: float in [3.0, 6.6, 10.2]:
			bk._down(r, x, z, S_TOP, bk.led_w)
	bk._exit_sign(r, Vector3(13.1, L + 2.62, 13.2), Vector3(1, 0, 0))
	# 동쪽 비상구 (객석 셋째 단 높이에 선 방화문)
	_fire_door(r, Vector3(26.9, SF + 0.9, 2.3), Vector3(-1, 0, 0))
	bk._exit_sign(r, Vector3(26.9, SF + 0.9 + 2.42, 2.3), Vector3(-1, 0, 0))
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
	var pl: Array = []
	for i in 25:
		pl.append([])
	var back := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(11.0)), Vector3(0, 1.0325, 0.302))
	for k in SN:
		var no := 0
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
				if no < 25:
					(pl[no] as Array).append(seats[seats.size() - 1] * back)
				no += 1
				# 일어나면 이 묶음의 가까운 끝 (통로)으로. 벽에 너무 붙으면 안쪽 통로로
				var ea := b0 - w if absf(a - (b0 - w)) < absf(a - (b1 + w)) else b1 + w
				var ex := SC.x + sin(ea) * rho
				if ex < 13.8 or ex > 26.2:
					ea = b1 + w if ea < b0 else b0 - w
				_sit(Vector3(SC.x + sin(a) * rho, y, SC.y + cos(a) * rho), a, Vector3(SC.x + sin(ea) * rho, y, SC.y + cos(ea) * rho), seats[seats.size() - 1])
			for s in n + 1:
				var a := start + (s - 0.5) * step
				arms.append(Transform3D(Basis(Vector3.UP, a), Vector3(SC.x + sin(a) * rho, y, SC.y + cos(a) * rho)))
				if s == 0 or s == n:
					var sd := -1.0 if s == 0 else 1.0
					(pl[k] as Array).append(arms[arms.size() - 1] * Transform3D(Basis(Vector3.UP, sd * PI / 2.0), Vector3(sd * 0.0235, 0.5, -0.12)))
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
	_plates_draw(pl)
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
	var eve := "피아노와 현악 사중주"
	for sh: Dictionary in Show.today(Show.weekday()):
		if str(sh.id) == "eve":
			eve = str(sh.sub)
	_poster(cv, Color("#16285e"), Color("#f2f4f8"), Show.concert_title(), eve, "대강당 · 저녁 7시 30분")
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

## 전실 너머 로비 벽: 따뜻하게 밝힌 나무 판 (안쪽 등 없이도 밝아 보이게 조금 빛낸다)
static func _surf_wood() -> StandardMaterial3D:
	var m := Floors._surf("wood", 0.8, 0.6, "wood_n", 0.5, "", Color("#c79a6e")).duplicate() as StandardMaterial3D
	m.emission_enabled = true
	m.emission = Color("#5a3a20")
	m.emission_energy_multiplier = 0.6
	return m


## 골목 건너편 왼쪽 건물 1층 (예전 골목 문구 자리): 들어간 유리문, 차양과 이름, 세로 간판, 포스터 둘, 화분 둘.
## floors._facade가 그 건물 1층 돌벽 대신 부른다 (부딪힘 · 들어가기는 floors).
static func front(p: Node3D, y0: float, zf: float, cz: float) -> void:
	var granite: Material = Back._speckle("aud_front_granite", Color("#7a746c"), [Color("#5c5650"), Color("#9a948b"), Color("#45403b"), Color("#b3aca2")])
	var joint := Mk.mat(Color("#4a4540"), 0.8)
	var base: Material = Back._speckle("aud_front_base", Color("#2e2b29"), [Color("#1c1a19"), Color("#4a4642"), Color("#6a645d")])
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
	# 1.24.2: 돌판 이음매 (가로 60 cm · 세로 120 cm 판, 줄눈은 1 mm 나온 짙은 줄)
	var fz := cz - 0.101
	for b: Array in [[x0, FX.x, 0.3, 2.9], [FX.y, x1, 0.3, 2.9], [FX.x, FX.y, oh, 2.9]]:
		var a0 := float(b[0])
		var a1 := float(b[1])
		var hy := float(b[2]) + 0.6
		while hy < float(b[3]) - 0.05:
			Mk.box(p, Vector3(a1 - a0, 0.006, 0.002), Vector3((a0 + a1) / 2.0, y0 + hy, fz), joint)
			hy += 0.6
		var vx := a0 + 1.2
		while vx < a1 - 0.1:
			Mk.box(p, Vector3(0.006, float(b[3]) - float(b[2]), 0.002), Vector3(vx, y0 + (float(b[2]) + float(b[3])) / 2.0, fz), joint)
			vx += 1.2
	# 들어간 자리: 돌 타일 바닥과 길 쪽 돌 턱 (인도와 높이를 맞춘 짙은 돌), 매트, 천장(등 셋), 나무 옆벽과 포스터 둘
	var stone := _tile_mat("aud_lobby", 3, Color("#ddd7cd"), Color("#aea495"), Color("#958e84"), 11, 0.3, 0.3)
	Mk.box(p, Vector3(ow, 0.03, zb - zf - 0.1), Vector3(cx, y0 + 0.005, (zf + 0.1 + zb) / 2.0), stone)
	Mk.box(p, Vector3(ow + 0.2, 0.03, 0.1), Vector3(cx, y0 + 0.005, zf + 0.05), base)
	Mk.box(p, Vector3(2.4, 0.012, 0.9), Vector3(cx, y0 + 0.026, zb - 0.55), Mk.mat(Color("#1d1c1b"), 0.95))
	for ez: float in [zb - 1.0, zb - 0.1]:
		Mk.box(p, Vector3(2.4, 0.014, 0.012), Vector3(cx, y0 + 0.027, ez), Mk.mat(Color("#b9bbbd"), 0.4, 0.7))
	# 1.26.2: 천장은 돌 띠(z cz ± 0.1) 뒤에서 시작한다. 전에는 띠 밑면과 같은 높이로 겹쳐 점무늬가 깜빡였다
	Mk.box(p, Vector3(ow, 0.04, zb - cz - 0.1), Vector3(cx, y0 + oh + 0.02, (cz + 0.1 + zb) / 2.0), Mk.mat(Color("#e9e4db"), 0.8))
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
	# 유리문 넷 (문짝마다 알루미늄 선틀 · 윗막이 · 아랫막이, 가운데 둘에 세운 손잡이, 바닥 회전축), 위 채광창과 문 닫힘 장치, 옆 나무판
	for k in 5:
		Mk.box(p, Vector3(0.05, oh, 0.08), Vector3(-7.0 + k * 0.725, y0 + oh / 2.0, zb), steel)
	Mk.box(p, Vector3(2.95, 0.06, 0.08), Vector3(cx, y0 + 2.2, zb), steel)
	Mk.box(p, Vector3(2.9, oh, 0.012), Vector3(cx, y0 + oh / 2.0, zb), gl)
	for k in 4:
		var lx := -7.0 + (k + 0.5) * 0.725
		Mk.box(p, Vector3(0.675, 0.11, 0.05), Vector3(lx, y0 + 0.075, zb), steel)
		Mk.box(p, Vector3(0.675, 0.05, 0.05), Vector3(lx, y0 + 2.145, zb), steel)
		Mk.box(p, Vector3(0.12, 0.004, 0.08), Vector3(lx + (0.27 if k % 2 == 0 else -0.27), y0 + 0.022, zb), Mk.chrome())
		Mk.box(p, Vector3(0.3, 0.05, 0.06), Vector3(lx + (0.15 if k % 2 == 0 else -0.15), y0 + 2.23, zb + 0.07), Mk.mat(Color("#3a3d42"), 0.45, 0.5))
	for x: float in [-5.7, -5.4]:
		for sz: float in [-1.0, 1.0]:
			Mk.cyl(p, 0.015, 0.7, Vector3(x, y0 + 1.1, zb + sz * 0.065), Mk.chrome(), Vector3.ZERO, -1.0, 10)
			for hy: float in [0.8, 1.4]:
				Mk.cyl(p, 0.007, 0.04, Vector3(x, y0 + hy, zb + sz * 0.045), Mk.chrome(), Vector3(90, 0, 0), -1.0, 8)
	for b: Array in [[FX.x + 0.06, -7.025], [-4.075, FX.y - 0.06]]:
		Mk.box(p, Vector3(float(b[1]) - float(b[0]), oh, 0.06), Vector3((float(b[0]) + float(b[1])) / 2.0, y0 + oh / 2.0, zb), wood)
	# 1.24.4: 유리문 안은 바람막이 전실. 바닥 매트(알루미늄 테), 아래는 돌 위는 칠한 옆벽, 문 위 에어커튼, 천장 등 둘,
	# 왼쪽 벽에 오늘의 공연 판, 오른쪽에 우산 비닐 포장기, 안쪽 자동문 두 짝(문틀 · 위 구동 상자 · 감지기 · 띠 무늬),
	# 그 너머 로비 한쪽 (빨간 바닥, 나무 벽에 놋쇠 글자, 포스터, 따뜻한 등). 하늘 벽(z 14.2) 앞에서 끝난다
	var zi := zb + 1.1
	var zr := 14.15
	var top := y0 + oh + 0.3
	# 전실 칠한 벽 · 천장: 안쪽 등에 밝혀진 듯 조금 빛낸다 (골목 쪽 밤에도 안이 밝아 보이게)
	var plaster := StandardMaterial3D.new()
	plaster.albedo_color = Color("#ece7de")
	plaster.roughness = 0.85
	plaster.emission_enabled = true
	plaster.emission = Color("#6b6152")
	plaster.emission_energy_multiplier = 0.55
	var alu := Mk.mat(Color("#a9adb2"), 0.35, 0.7)
	Mk.box(p, Vector3(ow, 0.02, zi - zb), Vector3(cx, y0 + 0.01, (zb + zi) / 2.0), stone)
	Mk.box(p, Vector3(ow - 0.4, 0.012, zi - zb - 0.3), Vector3(cx, y0 + 0.026, (zb + zi) / 2.0), Back._speckle("aud_vest_mat", Color("#2c2b2a"), [Color("#1c1b1a"), Color("#3d3b39"), Color("#4a4744")]))
	for k in 9:
		Mk.box(p, Vector3(ow - 0.42, 0.004, 0.012), Vector3(cx, y0 + 0.033, zb + 0.18 + k * 0.09), Mk.mat(Color("#5a5855"), 0.6, 0.3))
	for e: Array in [[Vector3(ow - 0.36, 0.014, 0.02), Vector3(cx, y0 + 0.027, zb + 0.14)], [Vector3(ow - 0.36, 0.014, 0.02), Vector3(cx, y0 + 0.027, zi - 0.14)],
			[Vector3(0.02, 0.014, zi - zb - 0.28), Vector3(cx - (ow - 0.38) / 2.0, y0 + 0.027, (zb + zi) / 2.0)], [Vector3(0.02, 0.014, zi - zb - 0.28), Vector3(cx + (ow - 0.38) / 2.0, y0 + 0.027, (zb + zi) / 2.0)]]:
		Mk.box(p, e[0], e[1], alu)
	for sd: float in [-1.0, 1.0]:
		var wx := cx + sd * (ow / 2.0 - 0.02)
		Mk.box(p, Vector3(0.04, 1.0, zr - zb), Vector3(wx, y0 + 0.5, (zb + zr) / 2.0), granite)
		Mk.box(p, Vector3(0.04, top - y0 - 1.0, zr - zb), Vector3(wx, (y0 + 1.0 + top) / 2.0, (zb + zr) / 2.0), plaster)
		Mk.box(p, Vector3(0.05, 0.02, zr - zb), Vector3(wx - sd * 0.005, y0 + 1.0, (zb + zr) / 2.0), alu)
	Mk.box(p, Vector3(ow, 0.02, zr - zb), Vector3(cx, top, (zb + zr) / 2.0), plaster)
	for k in 2:
		Mk.cyl(p, 0.06, 0.01, Vector3(cx - 0.8 + k * 1.6, top - 0.012, (zb + zi) / 2.0 + 0.1), Mk.glow(Color("#fff0d6"), 2.2), Vector3.ZERO, -1.0, 16)
	Mk.box(p, Vector3(2.4, 0.18, 0.22), Vector3(cx, y0 + 2.45, zb + 0.15), Mk.mat(Color("#e9e9e6"), 0.5))
	Mk.box(p, Vector3(2.3, 0.012, 0.13), Vector3(cx, y0 + 2.359, zb + 0.16), Mk.mat(Color("#3a3d42"), 0.5))
	Mk.box(p, Vector3(0.06, 0.03, 0.004), Vector3(cx + 1.05, y0 + 2.48, zb + 0.262), Mk.glow(Color("#7fd18a"), 1.2))
	Mk.box(p, Vector3(ow, top - y0 - 2.42, 0.06), Vector3(cx, (y0 + 2.42 + top) / 2.0, zb + 0.03), plaster)
	# 오늘의 공연 판 (왼쪽 벽)
	var bxl := cx - ow / 2.0 + 0.045
	var bzm := (zb + zi) / 2.0
	Mk.box(p, Vector3(0.025, 0.86, 0.62), Vector3(bxl, y0 + 1.55, bzm), alu)
	Mk.box(p, Vector3(0.006, 0.8, 0.56), Vector3(bxl + 0.015, y0 + 1.55, bzm), Mk.mat(Color("#f6f2ea"), 0.8))
	Mk.box(p, Vector3(0.004, 0.13, 0.56), Vector3(bxl + 0.019, y0 + 1.885, bzm), Mk.mat(Color("#2b3a55"), 0.6))
	Loft.text(p, "오늘의 공연", Vector3(bxl + 0.022, y0 + 1.885, bzm), 0.46, 0.08, Color("#f6f2ea"), Mk.font_b, 90.0, false)
	var rows := [["대강당", "골목 겨울 음악회", "저녁 7시 30분"], ["소강당", "골목 이야기 마당", "저녁 7시"]]
	for i in rows.size():
		var ry := y0 + 1.68 - i * 0.3
		Loft.text(p, str(rows[i][0]), Vector3(bxl + 0.02, ry + 0.07, bzm), 0.46, 0.05, Color("#7a7268"), Mk.font_b, 90.0, false)
		Loft.text(p, str(rows[i][1]), Vector3(bxl + 0.02, ry, bzm), 0.46, 0.065, Color("#2b2723"), Mk.font_b, 90.0, false)
		Loft.text(p, str(rows[i][2]), Vector3(bxl + 0.02, ry - 0.07, bzm), 0.46, 0.05, Color("#2b2723"), Mk.font_b, 90.0, false)
		Mk.box(p, Vector3(0.003, 0.004, 0.5), Vector3(bxl + 0.019, ry - 0.13, bzm), Mk.mat(Color("#d9d2c5"), 0.8))
	# 우산 비닐 포장기 (오른쪽, 안쪽 문 앞)
	var ux := cx + ow / 2.0 - 0.22
	var uz := zi - 0.32
	Mk.box(p, Vector3(0.3, 0.92, 0.36), Vector3(ux, y0 + 0.46, uz), Mk.mat(Color("#c9ccd0"), 0.3, 0.75))
	Mk.box(p, Vector3(0.24, 0.02, 0.1), Vector3(ux - 0.02, y0 + 0.925, uz), Mk.mat(Color("#2a2c30"), 0.5))
	Mk.box(p, Vector3(0.004, 0.3, 0.26), Vector3(ux - 0.152, y0 + 0.6, uz), Mk.mat(Color("#2f6fb0"), 0.6))
	Loft.text(p, "우산 비닐", Vector3(ux - 0.155, y0 + 0.66, uz), 0.22, 0.06, Color("#fbfaf6"), Mk.font_b, -90.0, false)
	Loft.text(p, "우산을 넣고 당기세요", Vector3(ux - 0.155, y0 + 0.55, uz), 0.22, 0.03, Color("#fbfaf6"), Mk.font_b, -90.0, false)
	Mk.box(p, Vector3(0.24, 0.22, 0.004), Vector3(ux, y0 + 1.07, uz - 0.17), Mk.mat(Color("#f2f2ee"), 0.5))
	Mk.cyl(p, 0.035, 0.24, Vector3(ux, y0 + 1.0, uz), Mk.mat(Color("#dfe9ef"), 0.3), Vector3(0, 0, 90), -1.0, 12)
	# 안쪽 자동문: 양옆 고정 유리, 가운데 두 짝 (닫힘), 위 구동 상자와 감지기, 유리 띠 무늬와 '자동문'
	Mk.box(p, Vector3(ow, 0.24, 0.16), Vector3(cx, y0 + 2.3, zi), Mk.mat(Color("#2b2e33"), 0.45, 0.5))
	Mk.box(p, Vector3(0.14, 0.035, 0.05), Vector3(cx, y0 + 2.163, zi - 0.09), Mk.mat(Color("#1d1f22"), 0.4))
	Mk.sph(p, 0.008, Vector3(cx + 0.04, y0 + 2.155, zi - 0.115), Mk.glow(Color("#ff5a4a"), 1.5), Vector3.ONE, 6)
	Mk.box(p, Vector3(ow, top - y0 - 2.42, 0.04), Vector3(cx, (y0 + 2.42 + top) / 2.0, zi), plaster)
	for jx: float in [cx - 1.04, cx + 1.04]:
		Mk.box(p, Vector3(0.05, 2.18, 0.08), Vector3(jx, y0 + 1.09, zi), steel)
	Mk.box(p, Vector3(ow, 0.024, 0.1), Vector3(cx, y0 + 0.012, zi), alu)
	var gl2 := StandardMaterial3D.new()
	gl2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gl2.albedo_color = Color(0.85, 0.9, 0.95, 0.08)
	gl2.roughness = 0.08
	gl2.metallic_specular = 0.25
	for sp: Array in [[cx - ow / 2.0 + 0.04, cx - 1.065], [cx + 1.065, cx + ow / 2.0 - 0.04]]:
		Mk.box(p, Vector3(float(sp[1]) - float(sp[0]), 2.16, 0.01), Vector3((float(sp[0]) + float(sp[1])) / 2.0, y0 + 1.09, zi + 0.02), gl2)
	for k in 2:
		var lx := cx + (k - 0.5) * 1.0
		var lz := zi - 0.04
		Mk.box(p, Vector3(0.98, 2.13, 0.008), Vector3(lx, y0 + 1.085, lz), gl2)
		for ey: float in [0.04, 2.13]:
			Mk.box(p, Vector3(1.0, 0.045, 0.035), Vector3(lx, y0 + ey, lz), alu)
		for ex: float in [-0.48, 0.48]:
			Mk.box(p, Vector3(0.035, 2.13, 0.035), Vector3(lx + ex, y0 + 1.085, lz), alu)
		for d in 12:
			Mk.box(p, Vector3(0.045, 0.045, 0.002), Vector3(lx - 0.385 + d * 0.07, y0 + 1.2, lz - 0.006), Mk.mat(Color("#f4f4f2"), 0.6))
	Loft.text(p, "자동문", Vector3(cx - 0.5, y0 + 1.36, zi - 0.048), 0.3, 0.05, Color("#f4f4f2"), Mk.font_b, 180.0, false)
	# 그 너머 로비 한쪽
	Mk.box(p, Vector3(ow, 0.02, zr - zi), Vector3(cx, y0 + 0.01, (zi + zr) / 2.0), Mk.mat(Color("#6a2a2e"), 0.9))
	Mk.box(p, Vector3(ow, oh + 0.3, 0.04), Vector3(cx, y0 + (oh + 0.3) / 2.0, zr), _surf_wood())
	Mk.box(p, Vector3(1.8, 0.02, 0.2), Vector3(cx, top - 0.02, zr - 0.15), Mk.glow(Color("#fff2dc"), 1.6))
	Loft.text(p, "대강당 · 소강당", Vector3(cx, y0 + 1.95, zr - 0.025), 1.5, 0.18, Color("#b08d4a"), Mk.font_b, 180.0, true)
	Mk.box(p, Vector3(0.5, 0.72, 0.02), Vector3(cx + 1.05, y0 + 1.15, zr - 0.03), Mk.mat(Color("#2b2e33"), 0.5))
	Mk.box(p, Vector3(0.44, 0.66, 0.006), Vector3(cx + 1.05, y0 + 1.15, zr - 0.042), Mk.glow(Color("#1c2f6e"), 0.5))
	Loft.text(p, "골목 겨울 음악회", Vector3(cx + 1.05, y0 + 1.3, zr - 0.047), 0.38, 0.06, Color("#f3ece0"), Mk.font_b, 180.0, false)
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
	# 송수구 (왼쪽 돌벽 아래: 놋쇠 쌍구와 뚜껑, 빨간 표지)와 전기 계량함 (오른쪽 돌벽: 회색 함, 계량기 창, 잠금)
	var brass := Mk.mat(Color("#b08d4a"), 0.35, 0.7)
	# 1.24.4: 옆 건물 가스관(x0 + 0.15)과 그 밸브에서 떨어지게 오른쪽으로 비켰다
	var sx0 := x0 + 0.9
	Mk.box(p, Vector3(0.42, 0.26, 0.02), Vector3(sx0, y0 + 0.75, zf - 0.01), Mk.mat(Color("#c8c4bd"), 0.4, 0.5))
	for dx: float in [-0.1, 0.1]:
		Mk.cyl(p, 0.045, 0.1, Vector3(sx0 + dx, y0 + 0.75, zf - 0.07), brass, Vector3(90, 0, 0), -1.0, 16)
		Mk.cyl(p, 0.05, 0.025, Vector3(sx0 + dx, y0 + 0.75, zf - 0.13), brass, Vector3(90, 0, 0), -1.0, 6)
	Mk.box(p, Vector3(0.36, 0.1, 0.006), Vector3(sx0, y0 + 1.0, zf - 0.003), Mk.mat(Color("#c4242c"), 0.5))
	Loft.text(p, "송수구", Vector3(sx0, y0 + 1.0, zf - 0.007), 0.28, 0.06, Color("#fbfaf6"), Mk.font_b, 180.0, false)
	var mx := x1 - 0.5
	Mk.box(p, Vector3(0.45, 0.6, 0.16), Vector3(mx, y0 + 1.45, zf - 0.08), Mk.mat(Color("#c9cac6"), 0.5, 0.3))
	Mk.box(p, Vector3(0.18, 0.12, 0.004), Vector3(mx, y0 + 1.55, zf - 0.162), Mk.glass(Color(0.8, 0.9, 1.0, 0.3)))
	Mk.box(p, Vector3(0.14, 0.08, 0.004), Vector3(mx, y0 + 1.55, zf - 0.158), Mk.mat(Color("#2a2c30"), 0.5))
	Mk.box(p, Vector3(0.02, 0.06, 0.02), Vector3(mx + 0.18, y0 + 1.4, zf - 0.17), Mk.mat(Color("#3a3d42"), 0.5))
	Mk.cyl(p, 0.025, y0 + 1.15 - (y0 + 0.3), Vector3(mx, (y0 + 1.15 + y0 + 0.3) / 2.0, zf - 0.04), Mk.mat(Color("#8d9196"), 0.5, 0.4), Vector3.ZERO, -1.0, 10)
	# 1.27.1: 대강당 외부 카메라 넷 (CAM 42~45): 벽 받침 · 차양 위 기둥, 보는 쪽으로 돌린 몸체와 렌즈
	var cam_m := Mk.mat(Color("#e4e4e0"), 0.4)
	var cam_d := Mk.mat(Color("#14161a"), 0.2, 0.4)
	for k in OUT_CAMS.size():
		var at: Vector3 = OUT_CAMS[k][0]
		if k < 2:
			Mk.box(p, Vector3(0.12, 0.16, 0.02), Vector3(at.x, at.y + 0.16, zf - 0.01), cam_m)
			Mk.tube(p, [Vector3(at.x, at.y + 0.16, zf - 0.01), Vector3(at.x, at.y + 0.16, at.z), Vector3(at.x, at.y + 0.08, at.z)], 0.018, cam_m)
		else:
			Mk.cyl(p, 0.018, at.y - 0.05 - (cy + 0.07), Vector3(at.x, (at.y - 0.05 + cy + 0.07) / 2.0, at.z), cam_m, Vector3.ZERO, -1.0, 12)
		var cb := Node3D.new()
		p.add_child(cb)
		cb.position = at
		cb.basis = Basis.looking_at((OUT_CAMS[k][1] as Vector3) - at, Vector3.UP)
		Mk.soft(cb, Vector3(0.13, 0.12, 0.34), Vector3(0, 0, 0), cam_m, 0.025)
		Mk.box(cb, Vector3(0.15, 0.012, 0.4), Vector3(0, 0.068, -0.02), cam_m)
		Mk.cyl(cb, 0.046, 0.03, Vector3(0, 0, -0.18), cam_d, Vector3(90, 0, 0), -1.0, 16)
	# 화분 둘 (작은 측백)
	for x: float in [FX.x - 0.35, FX.y + 0.35]:
		Mk.cyl(p, 0.25, 0.5, Vector3(x, y0 + 0.25, zf - 0.3), Mk.mat(Color("#3a3835"), 0.6), Vector3.ZERO, 0.2, 20)
		Mk.cone(p, 0.22, 0.9, Vector3(x, y0 + 0.95, zf - 0.3), Mk.mat(Color("#2f5a32"), 0.85))
		Mk.cone(p, 0.17, 0.6, Vector3(x, y0 + 1.25, zf - 0.3), Mk.mat(Color("#3a6a3a"), 0.85))
