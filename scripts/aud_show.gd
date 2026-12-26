extends Node3D
## 1.24.1: 문화회관의 하루 일정. 실제 시각에 맞춰 대강당에서 음악회를, 소강당에서 이야기 마당 · 영화제 · 인형극을 한다.
## 시작 30분 전부터 손님 인형이 로비 정문으로 들어와 자기 자리를 찾아 앉고, 끝나면 일어나 나간다. 문화회관 안에 있을 때만
## 걸어 다니고, 밖에 있다 들어오면 그때 있어야 할 만큼 이미 앉아 있다. 손님은 가벼운 인형 다섯 가지를 모양마다 한꺼번에 그린다.
## 조명 · 막 · 음악은 순서가 바뀔 때 한 번만 바꾼다. 그사이 부조종실에서 바꾼 것은 그대로 둔다. 좌표는 문화회관 것.

const O := Vector3(160.0, 0.0, 0.0)
const L := 2.25
const M := 6.65
const STAGE := 1.0
const FS := 0.95
const SC := Vector2(20.0, 1.6)

## hall: 0 대강당 · 1 소강당, at: 시작 (자정부터 분), len: 길이 (분), days: 요일 (0 일요일 … 6 토요일, 비면 매일), fill: 손님이 차는 정도
const SHOWS := [
	{"id": "talk_am", "hall": 1, "at": 660, "len": 60, "days": [1, 2, 3, 4, 5, 6], "title": "골목 이야기 마당", "sub": "우리 동네 오래된 가게 이야기", "fill": 0.55, "kind": "talk"},
	{"id": "puppet", "hall": 1, "at": 660, "len": 50, "days": [0], "title": "어린이 인형극", "sub": "곰 인형의 겨울 여행", "fill": 0.8, "kind": "puppet"},
	{"id": "film", "hall": 1, "at": 840, "len": 90, "days": [6], "title": "골목 영화제", "sub": "동네에서 찍은 짧은 영화", "fill": 0.7, "kind": "film"},
	{"id": "day", "hall": 0, "at": 900, "len": 60, "days": [], "title": "낮 음악회", "sub": "피아노 독주", "fill": 0.45, "kind": "piano"},
	{"id": "talk_pm", "hall": 1, "at": 1140, "len": 60, "days": [], "title": "골목 이야기 마당", "sub": "우리 동네 오래된 가게 이야기", "fill": 0.6, "kind": "talk"},
	{"id": "eve", "hall": 0, "at": 1170, "len": 90, "days": [], "title": "", "sub": "피아노와 현악 사중주", "fill": 0.85, "kind": "quartet"},
]
const DOORS := 30.0     # 문 여는 때 (시작 몇 분 전)
const OUT := 8.0        # 끝나고 다 나갈 때까지 (분)
const BOW := 0.25       # 끝나고 박수 받으며 인사하는 동안 (분)
const WEEK := ["일", "월", "화", "수", "목", "금", "토"]
const HALL_NAME := ["대강당", "소강당"]

## 손님 인형: 귀 모양이 다른 다섯 가지, 털 색은 한 명씩
const KINDS := ["bear", "rabbit", "cat", "hamster", "koala"]
const FURS := [["#8a5a3c", "#c89a62", "#5b4a3e", "#e8dcc8", "#a7a39d"], ["#f3efe8", "#e7c9c9", "#b9b2a8", "#8d7765"],
	["#33313a", "#e8964a", "#9aa0a8", "#f2ede4"], ["#e9ad62", "#d9a066", "#f2e2c4"], ["#a3a7ad", "#8d9198"]]
const S := 4.2          # 뽑기 인형보다 이만큼 크다
const RB := 0.046 * S   # 몸 반지름
const WN := 16          # 한꺼번에 걸어 다니는 손님
const SPEED := 1.25

## 1.26.3: 이야기 마당 주제 셋 (날마다 · 오전 오후마다 바뀐다). 장마다 [그림, 제목, 요점, 하는 말]. 말 하나에 LINE_T초, 장 사이 3초
const TOPICS := [
	{"title": "우리 동네 오래된 가게", "sub": "모퉁이 국수부터 들꽃 화원까지", "pages": [
		["shops", "", [], ["안녕하세요. 오늘은 우리 골목의 오래된 가게 이야기를 해 볼게요.", "편하게 앉아서 들어 주세요. 궁금한 건 끝나고 물어봐 주세요.", "먼저 골목 모퉁이부터 가 볼까요?"]],
		["card0", "모퉁이 국수", ["골목 모퉁이의 작은 국숫집", "잔치국수 · 칼국수 · 김밥", "추운 날에는 국물이 인기"], ["모퉁이 국수는 골목 모퉁이를 오래 지켜 온 국숫집이에요.", "추운 날에는 따뜻한 국물을 찾는 손님이 줄을 서요.", "잔치국수 한 그릇이면 하루 피로가 풀린다는 분도 많아요."]],
		["card1", "새벽 빵집", ["새벽부터 반죽", "아침마다 갓 구운 빵", "빵집 앞 아침 인사"], ["아침마다 빵집에서 갓 구운 빵 냄새가 골목을 채워요.", "새벽 일찍 반죽을 시작해야 아침에 빵이 나와요.", "빵집 앞에서 아침 인사를 나누는 이웃도 많아요."]],
		["card2", "들꽃 화원", ["계절마다 바뀌는 꽃", "문 앞 화분과 양동이", "선물할 꽃다발"], ["꽃집 앞 양동이에는 계절마다 다른 꽃이 꽂혀 있어요.", "봄에는 튤립, 가을에는 국화가 골목을 밝혀요.", "꽃 한 송이로 골목 분위기가 확 달라지죠."]],
		["map", "골목 지도", [], ["이제 골목 지도를 같이 볼까요?", "뽑기방, 슈퍼, 세탁소가 한 줄로 이어져 있어요.", "문화회관은 골목 끝에서 조금 더 걸어오면 있어요."]],
		["photo0", "옛날 골목 사진", [], ["이건 예전 골목 입구 사진이에요.", "눈 내린 아침에는 이웃들이 함께 눈을 치웠대요.", "복도의 골목 사진전에서 더 많은 사진을 볼 수 있어요."]],
		["town", "골목의 내일", ["오래된 가게가 오래 남으려면", "자주 들르고, 인사하고, 이야기 나누기", "우리 골목은 우리가 함께 만들어요"], ["오래된 가게가 오래 남으려면 어떻게 해야 할까요?", "자주 들르고, 인사하고, 이야기 나누는 게 시작이에요.", "우리 골목은 우리가 함께 만들어 가요."]],
		["thanks", "질문 받아요", [], ["오늘 이야기는 여기까지예요.", "들어 주셔서 고맙습니다. 궁금한 게 있으면 편하게 물어봐 주세요."]]]},
	{"title": "골목의 사계절", "sub": "봄 여름 가을 겨울, 골목의 소리와 냄새", "pages": [
		["seasons", "", [], ["오늘은 골목의 사계절 이야기를 준비했어요.", "계절마다 골목의 소리와 냄새가 달라져요.", "봄부터 차례로 걸어가 볼게요."]],
		["spring", "봄", ["꽃집 앞이 먼저 환해져요", "창문이 하나둘 열려요", "골목에서 줄넘기"], ["봄이 오면 꽃집 앞이 제일 먼저 환해져요.", "겨울 내내 닫혀 있던 창문들이 하나둘 열리죠.", "아이들은 골목에서 줄넘기를 시작해요."]],
		["summer", "여름", ["해가 길어 저녁까지 북적", "가게 앞 평상과 수박", "소나기 뒤의 시원한 냄새"], ["여름에는 해가 길어서 저녁에도 골목이 북적여요.", "가게 앞 평상에서 수박을 나눠 먹기도 하고요.", "소나기가 지나가면 골목 냄새가 시원해져요."]],
		["autumn", "가을", ["노랗게 물드는 나무", "세탁소에 맡기는 두꺼운 옷", "선선한 저녁 산책"], ["가을에는 골목 나무들이 노랗게 물들어요.", "세탁소에는 두꺼운 옷을 맡기는 손님이 늘어나요.", "저녁 바람이 선선해서 산책하기 좋은 때예요."]],
		["winter", "겨울", ["포장마차 오뎅 국물", "첫눈 오는 조용한 골목", "따뜻한 뽑기방 불빛"], ["겨울에는 포장마차 오뎅 국물이 생각나죠.", "첫눈이 오는 날에는 골목이 조용하고 하얘져요.", "뽑기방 앞 불빛이 제일 따뜻해 보이는 계절이에요."]],
		["lanterns", "연말 골목 잔치", ["가게마다 작은 등", "문화회관 음악회", "이웃과 나누는 인사"], ["해마다 연말에는 골목 작은 잔치가 열려요.", "가게마다 작은 등을 달고 손님을 맞이해요.", "문화회관에서는 음악회도 함께 열리죠."]],
		["food", "계절 음식", [], ["계절마다 생각나는 골목 음식도 있어요.", "봄에는 딸기빵, 여름에는 시원한 국수가 인기예요.", "가을에는 군고구마, 겨울에는 따끈한 오뎅이죠."]],
		["thanks", "고맙습니다", [], ["다음 계절에도 골목에서 만나요.", "들어 주셔서 고맙습니다."]]]},
	{"title": "인형 뽑기 기계 이야기", "sub": "집게는 어떻게 움직일까", "pages": [
		["claw", "", [], ["오늘은 인형 뽑기 기계가 어떻게 움직이는지 이야기해 볼게요.", "골목 뽑기방에도 여러 대가 있죠.", "기계 안을 같이 들여다볼까요?"]],
		["claw2", "집게의 움직임", ["앞뒤 · 좌우로 움직이는 집게", "줄이 내려가고 집게가 오므라들어요", "기계마다 다른 집게 힘"], ["기계 위에는 앞뒤, 좌우로 움직이는 집게가 달려 있어요.", "줄이 내려가면 집게가 벌어졌다가 오므라들어요.", "집게 힘은 기계마다 조금씩 달라요."]],
		["plush", "인형은 어떻게 만들까", ["천을 자르고 바느질", "솜을 넉넉히 채우기", "눈과 코는 단단히"], ["인형은 천을 자르고 바느질해서 모양을 만들어요.", "솜을 넉넉히 채워야 폭신해져요.", "눈과 코는 떨어지지 않게 단단히 달아요."]],
		["target", "잘 뽑는 방법", ["먼저 잘 살펴보기", "무게 가운데를 노리기", "조금씩 옮겨 보기"], ["인형을 잘 뽑으려면 먼저 잘 살펴보는 게 좋아요.", "인형 머리 쪽 무게 가운데를 노려 보세요.", "한 번에 안 되면 조금씩 옮겨 보는 방법도 있어요."]],
		["safety", "안전하게 놀기", ["기계를 흔들지 않기", "안으로 손을 넣지 않기", "문제가 생기면 직원 부르기"], ["기계를 흔들거나 안으로 손을 넣으면 위험해요.", "문제가 생기면 직원을 불러 주세요.", "모두가 즐겁게 놀 수 있도록 차례를 지켜요."]],
		["photo1", "뽑기방의 옛날", [], ["골목 뽑기방은 오래전부터 동네 아이들의 놀이터였어요.", "처음에는 기계가 몇 대뿐이었대요.", "지금은 2층과 3층까지 생겼죠."]],
		["night", "밤의 점검", ["집게와 줄 확인", "인형 채우기", "유리 닦기"], ["밤에는 직원들이 기계를 점검하고 인형을 채워요.", "집게와 줄이 잘 움직이는지 하나하나 확인해요.", "그래서 다음 날 아침 기계가 반짝반짝하죠."]],
		["thanks", "질문 받아요", [], ["오늘 이야기는 여기까지예요.", "뽑기방에 들르면 오늘 이야기를 떠올려 보세요. 고맙습니다."]]]}]
const PUPPET := [["곰", "눈이 와! 우리 썰매 타러 갈까?"], ["토끼", "좋아! 그런데 목도리를 두고 왔어."], ["곰", "내 목도리를 같이 두르자."],
	["토끼", "와, 따뜻하다. 고마워!"], ["곰", "저 언덕 너머에는 뭐가 있을까?"], ["토끼", "가 보자! 하나, 둘, 셋!"],
	["곰", "우와, 골목이 하얗게 변했어."], ["토끼", "우리 눈사람도 만들자."], ["곰", "눈사람 코는 귤로 할까?"], ["토끼", "좋아, 이제 집에 가서 코코아 마시자!"]]
const FILMS := ["골목의 겨울", "모퉁이 국수", "자판기 앞에서", "첫눈 오는 날", "골목 네컷"]

static var force_min := -1.0
static var force_wd := -1
## 1.26.3: "바로 시작하기"로 당긴 공연 (강당마다 하나): 손님이 서둘러 오고 QUICK분 뒤에 시작한다
static var forced: Array = [{}, {}]
static var _fn := 0
## 1.26.3: 소강당 조작반의 "앞 장 · 다음 장"으로 옮긴 만큼
static var pg_off := 0
const QUICK := 0.75
const LINE_T := 8.5

var a: Node3D
var fl: Floors
## 강당마다: order(앉는 순서의 SEATS 번호), v(모양), ii(그 모양 안의 번호), xf(앉은 자리), col(털 색), n(지금 앉은 수),
## hid(걸어오는 중 · 누가 앉아 있어 숨긴 차례), tk(누가 앉아 있어 숨긴 차례), show, ph, pos(SEATS 번호 -> 차례), mm, mi, vc, cap
var H: Array = []
var seated := {}          # SEATS 번호 -> true: 손님이 앉아 있는 자리
var _meshes: Array = []
var _fur: StandardMaterial3D
var _wmm: Array = []      # 걷는 손님: 모양마다
var _wuse: Array = []     # 모양마다 쓰는 칸 {칸: true}
var _wk: Array = []
var _roots: Array = []          # 강당마다 손님 · 무대를 담는 곳 (안 보이는 강당 것은 통째로 숨긴다)
var _lo := false                # 휴대폰 화질: 손님 인형을 더 거칠게
var _tick := 0.0
var _seen := false
var _fresh := true
var _day := 1.0
var _day_key := -1
var _board_m: StandardMaterial3D
var _board_t := 0.0
var _film_vp: SubViewport
var _film_cv: Control
var _film_t := 0.0
var _slide_tex: Texture2D
var _talk_pg := -1
var _clap: AudioStreamWAV
var _claps: Array = []
var _small_music: AudioStreamPlayer3D
var _small_k := 1.0
var _small_to := 1.0
var _cap: Label3D
var _cap_i := -1
var _t := 0.0
# 대강당 무대
var _piano: Node3D
var _pianist: Node3D
var _guitar: Node3D
var _quartet: Node3D
var _players: Array = []
var _bows: Array = []     # [활, 기준 자리, 방향, 빠르기, 시작]
# 소강당 무대
var _speaker: Node3D
var _sp_path: Array = []
var _sp_f := 0.0
var _sp_i := 0
var _booth: Node3D
var _puppets: Array = []
# 1.26.3: 강연자가 다니는 곳 · 목소리 · 조작반
var _sp_at := 0
var _sp_left := 0.0
var _sp_sit := false
var _hurry := [false, false]
var _tts_on := false
var _voice_off := false
var _scr_off := false
var _lit_i := 0
var _panel_m: Dictionary = {}
var _small_base := 1.0


# --- 시각과 일정 -------------------------------------------------------------------------------------

static func now_min() -> float:
	if force_min >= 0.0:
		return force_min
	var t := Time.get_datetime_dict_from_system()
	return int(t.hour) * 60.0 + int(t.minute) + int(t.second) / 60.0


static func weekday() -> int:
	return force_wd if force_wd >= 0 else int(Time.get_datetime_dict_from_system().weekday)


## 대강당 저녁 음악회 이름 (철마다)
static func concert_title() -> String:
	var m := int(Time.get_datetime_dict_from_system().month)
	return "골목 %s 음악회" % ["겨울", "겨울", "봄", "봄", "봄", "여름", "여름", "여름", "가을", "가을", "가을", "겨울"][m - 1]


static func title_of(s: Dictionary) -> String:
	return str(s.title) if str(s.title) != "" else concert_title()


static func on_day(s: Dictionary, wd: int) -> bool:
	var ds: Array = s.days
	return ds.is_empty() or ds.has(wd)


## 오늘 하는 것들 (시작 순서)
static func today(wd: int) -> Array:
	var out: Array = []
	for s: Dictionary in SHOWS:
		if on_day(s, wd):
			var item := s.duplicate()
			if str(s.id) == "day" and wd in [2, 5]:
				item.kind = "guitar"
				item.sub = "일렉트릭 기타 독주"
			elif str(s.id) == "day" and wd in [0, 3]:
				item.kind = "canon"
				item.sub = "파헬벨 캐논 · 피아노 독주"
			elif str(s.id) == "eve" and wd in [1, 3, 6]:
				item.kind = "trio"
				item.sub = "피아노와 바이올린, 비올라"
			elif str(s.id) == "eve" and wd in [2, 5]:
				item.kind = "orchestra"
				item.sub = "실내 관현악"
			out.append(item)
	return out


static func hhmm(m: float) -> String:
	return "%02d:%02d" % [int(m) / 60, int(m) % 60]


## 문 연 때부터 다 나갈 때까지의 순서: doors(입장) call(안내 방송) dim(객석 반) show bow(박수) out(퇴장), 그 밖은 ""
static func stage_of(s: Dictionary, t: float) -> String:
	var st := float(s.at)
	var e := st + float(s.len)
	var q := s.has("quick")
	if q and t < st - 720.0:
		t += 1440.0
	if t < st - (QUICK if q else DOORS) or t >= e + OUT:
		return ""
	if q:
		return "call" if t < st - QUICK * 0.45 else ("dim" if t < st else ("show" if t < e else ("bow" if t < e + BOW else "out")))
	if t < st - 5.0:
		return "doors"
	if t < st - 1.0:
		return "call"
	if t < st:
		return "dim"
	if t < e:
		return "show"
	if t < e + BOW:
		return "bow"
	return "out"


## 객석이 얼마나 찼나 (0..1): 문 열면 천천히 차고, 끝나면 몇 분 안에 빈다
static func fill_at(s: Dictionary, t: float) -> float:
	var st := float(s.at)
	var e := st + float(s.len)
	var q := s.has("quick")
	if q and t < st - 720.0:
		t += 1440.0
	if t < st - (QUICK if q else DOORS) or t >= e + OUT:
		return 0.0
	if t < st:
		return smoothstep(st - QUICK, st - 0.1, t) if q else smoothstep(st - DOORS, st - 2.0, t)
	if t < e + BOW:
		return 1.0
	return 1.0 - clampf((t - e - BOW) / (OUT - BOW - 1.5), 0.0, 1.0)


## 지금 그 강당에서 하는 것 (없으면 {})
static func current(h: int, t: float, wd: int) -> Dictionary:
	var f: Dictionary = forced[h]
	if not f.is_empty():
		if stage_of(f, t) != "":
			return f
		forced[h] = {}
	for s: Dictionary in today(wd):
		if int(s.hall) == h and stage_of(s, t) != "":
			return s
	return {}


## 이야기 마당의 주제 (바로 시작한 것은 정해 둔 것)
static func topic_of(s: Dictionary) -> int:
	if s.has("topic"):
		return int(s.topic) % TOPICS.size()
	var d := Time.get_date_dict_from_system()
	return (int(d.day) + int(d.month) * 3 + (0 if float(s.at) < 720.0 else 1)) % TOPICS.size()


static func sub_of(s: Dictionary) -> String:
	return str(TOPICS[topic_of(s)].title) if str(s.get("kind", "")) == "talk" else str(s.sub)


## 강연이 어디까지 왔나: Vector2i(장, 그 장의 말 번호 · 말 사이 쉬는 동안 -1). 마지막 장 뒤에는 처음부터 다시
static func talk_at(s: Dictionary, t: float) -> Vector2i:
	var pages: Array = TOPICS[topic_of(s)].pages
	var st := float(s.at)
	if s.has("quick") and t < st - 720.0:
		t += 1440.0
	var el := maxf(0.0, (t - st) * 60.0)
	var cyc := 0.0
	for p: Array in pages:
		cyc += (p[3] as Array).size() * LINE_T + 3.0
	el = fmod(el, cyc)
	var i := 0
	while i < pages.size() - 1:
		var d := (pages[i][3] as Array).size() * LINE_T + 3.0
		if el < d:
			break
		el -= d
		i += 1
	var k := int(el / LINE_T)
	var j := posmod(i + pg_off, pages.size())
	return Vector2i(j, k if k < mini((pages[i][3] as Array).size(), (pages[j][3] as Array).size()) else -1)


## 1.26.3: 바로 시작하기 (부조종실 콘솔은 두 강당, 소강당 조작반은 소강당만). 이미 하는 중인 강당은 그대로
func start_now(halls: Array) -> String:
	var t := now_min()
	var wd := weekday()
	var said: Array = []
	for h: int in halls:
		var cur := current(h, t, wd)
		if not cur.is_empty() and stage_of(cur, t) in ["dim", "show"]:
			said.append("%s은 이미 %s" % [HALL_NAME[h], "강연 중" if str(cur.kind) == "talk" else "공연 중"])
			continue
		var base := _pick(h, t, wd)
		var s: Dictionary = base.duplicate()
		_fn += 1
		s.id = "now%d_%d" % [h, _fn]
		s.at = t + QUICK
		s.len = minf(float(base.len), 30.0)
		s.fill = maxf(float(base.fill), 0.75)
		s.quick = true
		if str(s.kind) == "talk":
			s.topic = _fn % TOPICS.size()
		forced[h] = s
		said.append("%s · %s" % [HALL_NAME[h], title_of(s)])
	_tick = 0.0
	return "바로 시작해요 · 손님이 들어오고 있어요\n" + " / ".join(said) if said.size() > 0 else ""


## 오늘 그 강당에서 다음에 할 것 (다 지났으면 오늘 첫 것, 오늘 없으면 그 강당 첫 것)
static func _pick(h: int, t: float, wd: int) -> Dictionary:
	var first := {}
	for s: Dictionary in today(wd):
		if int(s.hall) != h:
			continue
		if first.is_empty():
			first = s
		if float(s.at) > t:
			return s
	if not first.is_empty():
		return first
	for s: Dictionary in SHOWS:
		if int(s.hall) == h:
			return s
	return SHOWS[0]


# --- 짓기 -------------------------------------------------------------------------------------------

func build() -> void:
	_fur = (Mk.fabric(Color.WHITE) as StandardMaterial3D).duplicate() as StandardMaterial3D
	_fur.vertex_color_use_as_albedo = true
	_lo = int(Save.data.get("quality", 2)) < 2
	for h in 2:
		var rt := Node3D.new()
		add_child(rt)
		_roots.append(rt)
	for v in KINDS.size():
		_meshes.append(a._mesh_of(_plush.bind(v)))
	var hs: Array = [[], []]
	for k: Variant in a._fold:
		if a._reserved.has(k):
			continue
		var p: Vector3 = (Floors.SEATS[int(k)][0] as Vector3) - O
		(hs[1 if p.x > 12.9 else 0] as Array).append(int(k))
	for h in 2:
		_hall_set(h, hs[h])
	for v in KINDS.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _meshes[v]
		mm.instance_count = WN
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.set_meta("keep_distance", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_wmm.append(mm)
		_wuse.append({})
	_big_stage()
	_small_stage()
	_board()
	# 무대 뒤 방의 그림자 등이 벽 너머까지 닿아, 그림자를 드리우면 인형 하나가 수백 번 더 그려진다
	for g: Node in find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_film()
	for at: Vector3 in [Vector3(0, 5.0, 6.0), Vector3(20.0, 3.5, 7.0)]:
		var cp := AudioStreamPlayer3D.new()
		cp.position = at
		cp.bus = "Sfx"
		cp.unit_size = 16.0
		cp.max_distance = 45.0
		add_child(cp)
		_claps.append(cp)
	_small_music = AudioStreamPlayer3D.new()
	var small_score := (load("res://assets/audio/bgm_warm.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	small_score.loop_mode = AudioStreamWAV.LOOP_FORWARD
	small_score.loop_begin = 0
	small_score.loop_end = int(small_score.get_length() * small_score.mix_rate)
	_small_music.stream = small_score
	_small_music.bus = "Music"
	_small_music.unit_size = 10.0
	_small_music.max_distance = 30.0
	_small_music.volume_db = -6.0
	_small_music.position = Vector3(20.0, 4.0, 0.6)
	add_child(_small_music)
	_slide_tex = a._slide_m.albedo_texture
	_panels()
	fl.fx["shw"] = self


## 앉는 순서 (앞 가운데부터, 발코니는 나중에)와 한 명씩의 모양 · 털 색 · 크기, 모양마다 한 묶음
func _hall_set(h: int, seats: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2412 + h * 7
	var keyed: Array = []
	for k: int in seats:
		var p: Vector3 = (Floors.SEATS[k][0] as Vector3) - O
		var w := rng.randf()
		if h == 0:
			w += absf(p.x) * 0.035 + absf(p.z - 5.0) * 0.02 + (0.6 if p.y > 4.0 else 0.0)
		else:
			w += Vector2(p.x - SC.x, p.z - SC.y).length() * 0.03 + absf(p.x - SC.x) * 0.02
		keyed.append([w, k])
	keyed.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var d := {"h": h, "order": [], "v": [], "ii": [], "xf": [], "col": [], "n": 0, "hid": {}, "tk": {}, "show": {}, "ph": "", "pos": {}, "mm": [], "mi": [], "vc": [], "cap": keyed.size()}
	var per: Array = []
	per.resize(KINDS.size())
	per.fill(0)
	for q: Array in keyed:
		var k := int(q[1])
		var v := rng.randi() % KINDS.size()
		var fur: Array = FURS[v]
		var s: Array = Floors.SEATS[k]
		var sc := rng.randf_range(0.88, 1.04)
		var at: Vector3 = (s[0] as Vector3) - O + Vector3(0, RB * 0.92 * sc - 0.04, 0)
		(d.pos as Dictionary)[k] = (d.order as Array).size()
		(d.order as Array).append(k)
		(d.v as Array).append(v)
		(d.ii as Array).append(int(per[v]))
		per[v] = int(per[v]) + 1
		(d.xf as Array).append(Transform3D(Basis(Vector3.UP, float(s[1]) + rng.randf_range(-0.1, 0.1)).scaled(Vector3.ONE * sc), at))
		(d.col as Array).append(Color(str(fur[rng.randi() % fur.size()])))
	for v in KINDS.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _meshes[v]
		mm.instance_count = int(per[v])
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.set_meta("keep_distance", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		(_roots[h] as Node3D).add_child(mi)
		(d.mm as Array).append(mm)
		(d.mi as Array).append(mi)
		(d.vc as Array).append(0)
	for p in (d.order as Array).size():
		var mm: MultiMesh = d.mm[int(d.v[p])]
		mm.set_instance_transform(int(d.ii[p]), d.xf[p])
		mm.set_instance_color(int(d.ii[p]), d.col[p])
	H.append(d)


## 손님 인형 하나 (앞이 -z, 몸 가운데가 원점): 몸, 머리, 배, 팔, 발, 눈, 모양마다 귀와 코
func _plush(t: Node3D, v: int) -> void:
	var fur := _fur
	var lt := Mk.fabric(Color("#f3e6d2"))
	var pink := Mk.fabric(Color("#eeb3ba"))
	var ink := Mk.mat(Color("#141217"), 0.32)
	var hr := 0.05 * S
	var hc := Vector3(0, 0.062 * S, -0.003 * S)
	var kind: String = KINDS[v]
	Mk.sph(t, RB, Vector3.ZERO, fur, Vector3(1.1 if kind == "hamster" else 1.0, 0.92, 0.92), _sg(9))
	Mk.sph(t, hr, hc, fur, Vector3(1.04, 0.96, 0.96), _sg(10))
	Mk.sph(t, RB * 0.6, Vector3(0, -0.1 * RB, -RB * 0.64), lt, Vector3(1, 1.05, 0.5), _sg(7))
	for sx: float in [-1.0, 1.0]:
		Mk.sph(t, 0.017 * S, Vector3(sx * RB * 0.84, 0, -RB * 0.3), fur, Vector3(0.85, 1.35, 0.9), _sg(6))
		Mk.sph(t, 0.019 * S, Vector3(sx * 0.022 * S, -RB * 0.72, -RB * 0.5), fur, Vector3(1, 0.72, 1.3), _sg(6))
		var d := Vector3(sx * 0.36, 0.12, -1.0).normalized()
		Mk.sph(t, 0.0068 * S, hc + d * hr * 0.97, ink, Vector3(1, 1.15, 1), _sg(6))
		var e := Node3D.new()
		t.add_child(e)
		match kind:
			"bear":
				e.position = hc + Vector3(sx * hr * 0.68, hr * 0.68, 0.004 * S)
				Mk.sph(e, 0.018 * S, Vector3.ZERO, fur, Vector3(1, 1, 0.62), _sg(7))
				Mk.sph(e, 0.011 * S, Vector3(0, 0, -0.007 * S), lt, Vector3(1, 1, 0.4), _sg(6))
			"rabbit":
				e.position = hc + Vector3(sx * hr * 0.36, hr * 1.25, 0.006 * S)
				e.rotation_degrees.z = -sx * 10.0
				Mk.sph(e, 0.016 * S, Vector3.ZERO, fur, Vector3(0.7, 2.3, 0.45), _sg(7))
				Mk.sph(e, 0.01 * S, Vector3(0, 0, -0.004 * S), pink, Vector3(0.6, 2.1, 0.3), _sg(6))
			"cat":
				e.position = hc + Vector3(sx * hr * 0.6, hr * 0.8, 0.0)
				e.rotation_degrees.z = -sx * 18.0
				Mk.cyl(e, 0.0, 0.034 * S, Vector3.ZERO, fur, Vector3.ZERO, 0.017 * S, _sg(6))
				Mk.cyl(e, 0.0, 0.022 * S, Vector3(0, -0.004 * S, -0.005 * S), pink, Vector3.ZERO, 0.01 * S, _sg(6))
			"hamster":
				e.position = hc + Vector3(sx * hr * 0.62, hr * 0.74, 0.002 * S)
				Mk.sph(e, 0.012 * S, Vector3.ZERO, fur, Vector3(1, 1, 0.55), _sg(6))
				Mk.sph(e, 0.008 * S, Vector3(0, 0, -0.003 * S), pink, Vector3(1, 1, 0.4), _sg(6))
			"koala":
				e.position = hc + Vector3(sx * hr * 0.86, hr * 0.5, 0.004 * S)
				Mk.sph(e, 0.026 * S, Vector3.ZERO, fur, Vector3(1, 1, 0.5), _sg(8))
				Mk.sph(e, 0.018 * S, Vector3(0, 0, -0.006 * S), lt, Vector3(1, 1, 0.35), _sg(6))
	var md := Vector3(0, -0.36, -1.0).normalized()
	match kind:
		"bear", "rabbit", "cat":
			var mp := hc + md * hr * 0.82
			Mk.sph(t, (0.021 if kind == "bear" else 0.015) * S, mp, lt, Vector3(1.25, 0.88, 0.7), _sg(6))
			Mk.sph(t, 0.0078 * S, mp + md * 0.012 * S + Vector3(0, 0.006 * S, 0), ink if kind == "bear" else pink, Vector3(1.3, 0.9, 0.8), _sg(5))
		"hamster":
			Mk.sph(t, 0.006 * S, hc + Vector3(0, -0.1 * hr, -hr * 0.98), pink, Vector3.ONE, _sg(5))
		"koala":
			Mk.sph(t, 0.016 * S, hc + Vector3(0, -0.12 * hr, -hr * 0.95), ink, Vector3(0.8, 1.15, 0.6), _sg(6))


## 둥근 모양의 조각 수 (휴대폰 화질에서는 더 적게)
func _sg(n: int) -> int:
	return maxi(4, n - 2) if _lo else n


# --- 손님 -------------------------------------------------------------------------------------------

func _qmul() -> float:
	return [0.35, 0.6, 1.0][clampi(int(Save.data.get("quality", 2)), 0, 2)]


## 그날의 손님 수 차이 (날마다 조금씩)
func _day_mul() -> float:
	var d := Time.get_date_dict_from_system()
	var key := int(d.year) * 400 + int(d.month) * 32 + int(d.day)
	if key != _day_key:
		_day_key = key
		var rng := RandomNumberGenerator.new()
		rng.seed = key
		_day = rng.randf_range(0.85, 1.1)
	return _day


func want_n(h: int, s: Dictionary, t: float) -> int:
	if s.is_empty():
		return 0
	var d: Dictionary = H[h]
	return clampi(roundi(fill_at(s, t) * float(d.cap) * float(s.fill) * _day_mul() * _qmul()), 0, int(d.cap))


func _vc(d: Dictionary, v: int, dv: int) -> void:
	var vc: Array = d.vc
	vc[v] = int(vc[v]) + dv
	(d.mm[v] as MultiMesh).visible_instance_count = int(vc[v])
	(d.mi[v] as MultiMeshInstance3D).visible = int(vc[v]) > 0


func _hide(d: Dictionary, p: int, on: bool) -> void:
	var mm: MultiMesh = d.mm[int(d.v[p])]
	if on:
		(d.hid as Dictionary)[p] = true
		mm.set_instance_transform(int(d.ii[p]), Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -20.0, 0)))
	else:
		(d.hid as Dictionary).erase(p)
		mm.set_instance_transform(int(d.ii[p]), d.xf[p])


func _use_on(k: int, on: bool) -> void:
	var u: Variant = fl.usables.get("sit:%d" % k)
	if u is CollisionObject3D:
		(u as CollisionObject3D).collision_layer = 16 if on else 0


func _seat(d: Dictionary, p: int, on: bool, snap: bool) -> void:
	var k := int(d.order[p])
	if on:
		seated[k] = true
		_use_on(k, false)
		if snap:
			a.fold_snap(k)
	elif seated.has(k):
		seated.erase(k)
		_use_on(k, true)


## 앞에서부터 n명이 앉아 있게. go: 걸어 들어오고 걸어 나간다 (아니면 바로)
func _set_n(h: int, n: int, go: bool) -> void:
	var d: Dictionary = H[h]
	n = clampi(n, 0, int(d.cap))
	var tk := _taken()
	while int(d.n) < n:
		var p := int(d.n)
		d.n = p + 1
		_vc(d, int(d.v[p]), 1)
		if tk.has(int(d.order[p])):
			_hide(d, p, true)
			(d.tk as Dictionary)[p] = true
		elif go and _walk(h, p, false):
			_hide(d, p, true)
		else:
			_seat(d, p, true, not go)
	while int(d.n) > n:
		var p := int(d.n) - 1
		var walking := _drop_walk(h, p)
		if not walking and not (d.hid as Dictionary).has(p) and go:
			_walk(h, p, true)
		_seat(d, p, false, false)
		if (d.hid as Dictionary).has(p):
			_hide(d, p, false)
		(d.tk as Dictionary).erase(p)
		_vc(d, int(d.v[p]), -1)
		d.n = p


## 나나 같이 노는 사람이 앉은 자리 (손님이 앉지 않는다)
func _taken() -> Dictionary:
	var t := {}
	var main := fl.get_parent()
	var sv: Variant = main.get("seat")
	if sv is int and int(sv) >= 0:
		t[int(sv)] = true
	var tg: Variant = main.get("together")
	if tg is Object:
		var av: Variant = (tg as Object).get("avatars")
		if av is Dictionary:
			for id: Variant in av:
				var n := (av as Dictionary)[id] as Node3D
				if n != null and n.visible and n.global_position.x > O.x - 16.0:
					var sk: int = a._seat_near(n.global_position)
					if sk >= 0:
						t[sk] = true
	return t


## 두 강당의 손님은 각 메시의 시야 범위로 그린다. 부조종실 카메라는 플레이어와 다른 강당을 볼 수 있다.
func _zone() -> void:
	for root: Node3D in _roots:
		root.visible = true


## 누가 앉은 자리의 손님은 비켜 있다가 (숨겨 두고) 그 사람이 일어나면 다시 앉는다
func _check_taken() -> void:
	var tk := _taken()
	for h in 2:
		var d: Dictionary = H[h]
		for k: Variant in tk:
			var p := int((d.pos as Dictionary).get(k, -1))
			if p >= 0 and p < int(d.n) and not (d.hid as Dictionary).has(p):
				_seat(d, p, false, false)
				_hide(d, p, true)
				(d.tk as Dictionary)[p] = true
		for p: Variant in (d.tk as Dictionary).keys():
			if not tk.has(int(d.order[int(p)])):
				(d.tk as Dictionary).erase(p)
				if int(p) < int(d.n):
					_hide(d, int(p), false)
					_seat(d, int(p), true, true)


# --- 걸어 다니는 손님 --------------------------------------------------------------------------------

## 정문에서 그 자리 앞까지 (마지막은 의자 앞 빈 곳)
func _path(h: int, k: int) -> Array:
	var s: Array = Floors.SEATS[k]
	var sit: Vector3 = (s[0] as Vector3) - O
	var st: Vector3 = (s[2] as Vector3) - O
	var yaw := float(s[1])
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var lane := sit - Vector3(0, 0.51, 0) + fwd * 0.47
	var pts: Array = []
	if h == 0:
		var side := -1.0 if st.x < 0.0 else 1.0
		if sit.y > 4.0:
			# 발코니: 서쪽 계단으로 2층에 올라가 복도에서 문으로
			# 1.24.2: ㄱ자 계단 (남쪽 벽을 따라 서쪽으로 오르고, 참에서 꺾어 북쪽으로)
			pts = [Vector3(-1.0, L, 23.6), Vector3(-2.6, L, 23.25), Vector3(-9.2, L, 23.25),
				Vector3(-9.2, M, 17.5), Vector3(-8.0, M, 17.1), Vector3(5.5 * side, M, 17.1), Vector3(5.5 * side, M, 12.8), Vector3(st.x, M, 12.8)]
		else:
			pts = [Vector3(side, L, 23.6), Vector3(side, L, 19.2), Vector3(5.5 * side, L, 18.2), Vector3(5.5 * side, L, 15.3), Vector3(st.x, L, 15.3)]
		pts.append(st + fwd * 0.47)
	else:
		var ea := atan2(st.x - SC.x, st.z - SC.y)
		var top := Vector3(clampf(SC.x + sin(ea) * 9.75, 13.6, 26.4), L, SC.y + cos(ea) * 9.75)
		pts = [Vector3(1.0, L, 23.6), Vector3(1.0, L, 21.4), Vector3(4.6, L, 21.4), Vector3(8.6, L, 18.8), Vector3(11.4, L, 18.8),
			Vector3(11.4, L, 13.2), Vector3(13.7, L, 13.2), top]
		# 통로 계단을 내려와 줄 앞으로, 줄을 따라 둥글게
		var rl := Vector2(lane.x - SC.x, lane.z - SC.y).length()
		pts.append(Vector3(SC.x + sin(ea) * rl, st.y, SC.y + cos(ea) * rl))
		var a1 := atan2(lane.x - SC.x, lane.z - SC.y)
		var steps := int(absf(a1 - ea) / deg_to_rad(7.0))
		for i in range(1, steps + 1):
			var an := lerpf(ea, a1, float(i) / (steps + 1))
			pts.append(Vector3(SC.x + sin(an) * rl, st.y, SC.y + cos(an) * rl))
	pts.append(lane)
	return pts


func _walk(h: int, p: int, out: bool) -> bool:
	if not a.visible or _wk.size() >= WN:
		return false
	var d: Dictionary = H[h]
	var v := int(d.v[p])
	var used: Dictionary = _wuse[v]
	var slot := -1
	for i in WN:
		if not used.has(i):
			slot = i
			break
	if slot < 0:
		return false
	used[slot] = true
	_wcount(v)
	var path := _path(h, int(d.order[p]))
	if out:
		path.reverse()
	var mm: MultiMesh = _wmm[v]
	mm.set_instance_color(slot, d.col[p])
	var xf: Transform3D = d.xf[p]
	var w := {"h": h, "p": p, "v": v, "slot": slot, "path": path, "i": 0, "f": 0.0, "out": out, "t": randf() * 3.0,
		"hop": 0.0 if out else -1.0, "hur": 1.9 if _hurry[h] else 1.0, "sc": xf.basis.get_scale().x, "y": (path[0] as Vector3).y, "yaw": xf.basis.get_euler().y + (PI / 2.0 if out else 0.0)}
	_wk.append(w)
	if out:
		mm.set_instance_transform(slot, xf)
	else:
		_wstep(w, 0.0)
	return true


func _wcount(v: int) -> void:
	var top := 0
	for i: Variant in _wuse[v]:
		top = maxi(top, int(i) + 1)
	(_wmm[v] as MultiMesh).visible_instance_count = top


func _wfree(i: int) -> void:
	var w: Dictionary = _wk[i]
	var v := int(w.v)
	(_wmm[v] as MultiMesh).set_instance_transform(int(w.slot), Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -20.0, 0)))
	(_wuse[v] as Dictionary).erase(int(w.slot))
	_wcount(v)
	_wk.remove_at(i)


## 그 차례로 걸어가는 손님이 있으면 없앤다 (있었으면 true)
func _drop_walk(h: int, p: int) -> bool:
	for i in range(_wk.size() - 1, -1, -1):
		var w: Dictionary = _wk[i]
		if int(w.h) == h and int(w.p) == p:
			_wfree(i)
			return true
	return false


## 문화회관을 나가면 걸어가던 손님은 다 제자리로 (들어오던 손님은 앉고, 나가던 손님은 사라진다)
func _drop_all() -> void:
	for i in range(_wk.size() - 1, -1, -1):
		var w: Dictionary = _wk[i]
		var d: Dictionary = H[int(w.h)]
		var p := int(w.p)
		var out := bool(w.out)
		_wfree(i)
		if not out and p < int(d.n):
			_hide(d, p, false)
			_seat(d, p, true, true)


## 서 있는 손님: 걷는 쪽을 보고 깡충깡충, 좌우로 조금 흔들린다
func _stand_xf(at: Vector3, yaw: float, sc: float, t: float) -> Transform3D:
	var bob := absf(sin(t * 9.0)) * 0.05
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, sin(t * 9.0) * 0.07)
	return Transform3D(b.scaled(Vector3.ONE * sc), at + Vector3(0, RB * 0.92 * sc + bob, 0))


func _wstep(w: Dictionary, dt: float) -> void:
	var path: Array = w.path
	var i := int(w.i)
	w.f = float(w.f) + dt * SPEED * (1.15 if bool(w.out) else 1.0) * float(w.get("hur", 1.0))
	while i < path.size() - 1:
		var a0: Vector3 = path[i]
		var a1: Vector3 = path[i + 1]
		var seg := Vector2(a1.x - a0.x, a1.z - a0.z).length()
		if float(w.f) < seg:
			break
		w.f = float(w.f) - seg
		i += 1
	w.i = i
	var mm: MultiMesh = _wmm[int(w.v)]
	if i >= path.size() - 1:
		return
	var p0: Vector3 = path[i]
	var p1: Vector3 = path[i + 1]
	var sg := Vector2(p1.x - p0.x, p1.z - p0.z)
	var q := p0.lerp(p1, clampf(float(w.f) / maxf(sg.length(), 0.001), 0.0, 1.0))
	var y: float = a.ground(q + O + Vector3(0, float(w.y), 0) - Vector3(0, q.y, 0))
	w.y = y
	q.y = y
	if sg.length() > 0.01:
		w.yaw = atan2(-sg.x, -sg.y)
	mm.set_instance_transform(int(w.slot), _stand_xf(q, float(w.yaw), float(w.sc), float(w.t)))


func _tick_walk(dt: float) -> void:
	for i in range(_wk.size() - 1, -1, -1):
		var w: Dictionary = _wk[i]
		var d: Dictionary = H[int(w.h)]
		var p := int(w.p)
		w.t = float(w.t) + dt
		var path: Array = w.path
		if float(w.hop) >= 0.0:
			# 의자에 깡충 올라앉기 / 내려오기
			w.hop = float(w.hop) + dt / 0.45
			var k := clampf(float(w.hop), 0.0, 1.0)
			var u := 1.0 - k if bool(w.out) else k
			var lane: Vector3 = path[0] if bool(w.out) else path[path.size() - 1]
			var stand := _stand_xf(lane, float(w.yaw), float(w.sc), 0.0)
			var xf := stand.interpolate_with(d.xf[p] as Transform3D, u)
			xf.origin.y += sin(u * PI) * 0.16
			(_wmm[int(w.v)] as MultiMesh).set_instance_transform(int(w.slot), xf)
			if k >= 1.0:
				w.hop = -1.0
				if not bool(w.out):
					_wfree(i)
					if p < int(d.n) and not (d.tk as Dictionary).has(p):
						_hide(d, p, false)
						_seat(d, p, true, false)
				else:
					w.y = lane.y
			continue
		if int(w.i) >= path.size() - 1:
			if bool(w.out):
				_wfree(i)
			else:
				w.hop = 0.0
			continue
		_wstep(w, dt)


# --- 매 순간 ---------------------------------------------------------------------------------------

func entered(on: bool) -> void:
	if on:
		_fresh = true
		_tick = 0.0
	else:
		_drop_all()
		_small_music.stop()
		if _tts_on:
			_tts_on = false
			DisplayServer.tts_stop()


func _process(dt: float) -> void:
	var vis: bool = a.visible
	if vis != _seen:
		_seen = vis
		entered(vis)
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.5
		_update(vis)
	if not vis:
		return
	_t += dt
	_tick_walk(dt)
	_tick_stage(dt)
	_board_t -= dt
	if _board_t <= 0.0:
		_board_t = 30.0
		_redraw(_board_m)


func _update(vis: bool) -> void:
	var t := now_min()
	var wd := weekday()
	var live := vis and not _fresh
	for h in 2:
		var d: Dictionary = H[h]
		var s := current(h, t, wd)
		_hurry[h] = s.has("quick")
		var want := want_n(h, s, t)
		# 공연이 없는 운영 시간에도 객석의 관람객을 유지한다.
		if s.is_empty() and t >= 600.0 and t < 1260.0:
			want = mini(int(d.cap), 18 if h == 0 else 8)
		var n := int(d.n)
		if not live:
			_set_n(h, want, false)
		elif want > n:
			# 1.26.3: 바로 시작한 공연은 손님이 한꺼번에 서둘러 온다
			var step := 2 if want - n > 8 else 1
			if s.has("quick"):
				step = maxi(step, ceili((want - n) / 6.0))
			_set_n(h, n + step, true)
		elif want < n:
			_set_n(h, n - (2 if n - want > 8 else 1), true)
		var key := "" if s.is_empty() else str(s.id) + ":" + stage_of(s, t)
		if key != str(d.ph):
			var was := str(d.ph)
			d.ph = key
			d.show = s
			_apply(h, s, key.get_slice(":", 1) if key != "" else "", was, live)
	if _tts_on and not _in_small():
		_tts_on = false
		DisplayServer.tts_stop()
	if vis:
		_zone()
		_check_taken()
		_panel_lamps()
		if not H[1].show.is_empty() and str(H[1].show.kind) == "talk":
			var pg := talk_at(H[1].show, t).x
			if pg != _talk_pg:
				_talk_pg = pg
				_redraw(a._slide_m)
	_fresh = false


func _apply(h: int, s: Dictionary, ph: String, was: String, live: bool) -> void:
	if h == 0:
		_apply_big(s, ph, was, live)
	else:
		_apply_small(s, ph, live)
	_redraw(_board_m)
	if h == 0:
		_redraw_info()


## 조명 값 (live면 천천히, 아니면 바로)
func _lv(cue: int, live: bool) -> void:
	var to: Dictionary = a.CUES[cue][1]
	for k: String in to:
		a.lv_to[k] = float(to[k])
		if not live:
			a.lv[k] = float(to[k])
	a.fade = float(a.CUES[cue][2])
	a.bo = false
	a.cue = cue
	a._lights()


func _curtain(c: float, live: bool) -> void:
	if live:
		a.curtain_go(c)
	else:
		a.curtain = c
		a.curtain_to = c
		a._curtain_set()


func _applause(h: int) -> void:
	if not a.visible:
		return
	var cp: AudioStreamPlayer3D = _claps[h]
	cp.stream = _clap_wav()
	cp.volume_db = linear_to_db(maxf(float(a.gain("fx")) if h == 0 else 0.8, 0.0001)) + 2.0
	cp.play()


func _apply_big(s: Dictionary, ph: String, was: String, live: bool) -> void:
	var kind := str(s.get("kind", ""))
	_piano.visible = ph != "" and kind != "guitar"
	_guitar.visible = ph != "" and kind == "guitar"
	_quartet.visible = ph != "" and kind in ["quartet", "trio", "orchestra"]
	_piano.position = Vector3(-4.3, STAGE, -6.9) if kind in ["quartet", "trio", "orchestra"] else Vector3(-1.05, STAGE, -6.7)
	var play := ph in ["show", "bow", "out"]
	_pianist.visible = play and kind != "guitar"
	for i in _players.size():
		(_players[i] as Node3D).visible = play and (kind in ["quartet", "orchestra"] or (kind == "trio" and i in [0, 2]))
	match ph:
		"":
			if was != "":
				_lv(0, live)
				_curtain(0.0, live)
				a.play_bgm(false)
				a.set_air(false)
				a.set_piece("")
		"doors", "call":
			a.set_piece("")
			_lv(0, live)
			_curtain(1.0, live)
			a.play_bgm(false)
			a.set_air(false)
			if ph == "call" and live:
				a.announce(0)
		"dim":
			_lv(1, live)
			_curtain(1.0, live)
		"show":
			_lv(3, live)
			_curtain(0.0, live)
			a.set_cyc(0 if kind in ["quartet", "trio", "orchestra"] else 2)
			a.set_piece(kind)
			a.play_bgm(true)
			a.set_air(true)
		"bow":
			_lv(5, live)
			_curtain(0.0, live)
			a.play_bgm(false)
			if live:
				_applause(0)
		"out":
			_lv(6, live)
			_curtain(1.0, live)
			a.play_bgm(false)
			a.set_air(false)
			# "오늘 공연이 모두 끝났습니다"는 그날 마지막 공연 (저녁 음악회) 뒤에만
			if live and kind == "quartet" and (was.ends_with("bow") or was.ends_with("show")):
				a.announce(3)


func _apply_small(s: Dictionary, ph: String, live: bool) -> void:
	var kind := str(s.get("kind", ""))
	_booth.visible = kind == "puppet" and ph != ""
	for n: Node3D in _puppets:
		n.visible = kind == "puppet" and ph in ["show", "bow"]
	# 강연자: 시작하면 무대 옆문으로 들어와 강연대로, 끝나면 나간다
	# 1.26.3: 옆문으로 들어와 무대 가운데에서 말하고, 왼쪽 · 오른쪽 앞, 소파, 강연대를 오가며 말한다. 끝나면 옆문으로
	if ph in ["", "doors", "call"]:
		pg_off = 0
	var talk := kind == "talk" and ph in ["show", "bow", "out"]
	if talk and not _speaker.visible:
		_speaker.visible = true
		_sp_at = 0
		_sp_sit = false
		if live:
			_sp_go([Vector3(26.4, FS, 2.25), Vector3(24.2, FS, 2.78), Vector3(21.0, FS, 2.6), SPOTS[0][0]])
		else:
			_sp_arrive()
	elif kind == "talk" and ph == "bow" and live and (_sp_at != 0 or _sp_sit):
		_sp_to(0)
	elif kind == "talk" and ph == "out" and live and not bool(_speaker.get_meta("out", false)):
		var from := _sp_ground()
		_sp_sit = false
		_sp_go([from, Vector3(21.0, FS, 2.6), Vector3(24.2, FS, 2.78), Vector3(26.4, FS, 2.25)], true)
	elif not talk:
		_speaker.visible = false
		_speaker.set_meta("out", false)
		_sp_path = []
		_sp_sit = false
	# 불빛 · 화면 · 음악
	var lit := 1.0
	match kind:
		"film":
			lit = {"dim": 0.5, "show": 0.06, "bow": 0.5}.get(ph, 1.0)
		"puppet":
			lit = {"dim": 0.6, "show": 0.4, "bow": 0.6}.get(ph, 1.0)
		"talk":
			lit = {"show": 0.75}.get(ph, 1.0)
	_small_base = lit
	_small_to = lit * [1.0, 0.5, 0.15][_lit_i]
	if not live:
		_small_k = _small_to
		_small_lights()
	var film := kind == "film" and ph == "show"
	a._slide_m.albedo_texture = _film_vp.get_texture() if film else _slide_tex
	_film_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var music := ph == "show" and kind in ["film", "puppet"]
	if music and a.visible and not _small_music.playing:
		_small_music.play()
	elif not music and _small_music.playing:
		_small_music.stop()
	if ph == "bow" and live:
		_applause(1)
	_cap_i = -1
	_cap.visible = false
	_talk_pg = talk_at(s, now_min()).x if kind == "talk" else -1
	_redraw(a._slide_m)


func _small_lights() -> void:
	for l: Array in a._small_l:
		(l[0] as Light3D).light_energy = float(l[1]) * _small_k


# --- 무대 움직임 ------------------------------------------------------------------------------------

func _tick_stage(dt: float) -> void:
	if _small_k != _small_to:
		_small_k = move_toward(_small_k, _small_to, dt / 2.5)
		_small_lights()
	var big := str(H[0].ph).get_slice(":", 1)
	if _pianist.visible:
		var bow := big == "bow"
		_pianist.rotation = Vector3(-0.35 * maxf(0.0, sin(_t * 2.4)) if bow else 0.0, PI / 2.0, 0.0 if bow else sin(_t * 1.3) * 0.05)
		for n: Node3D in _players:
			if n.visible:
				n.rotation.x = -0.3 * maxf(0.0, sin(_t * 2.4)) if bow else sin(_t * 1.1 + n.position.x) * 0.03
		if big == "show":
			for b: Array in _bows:
				(b[0] as Node3D).position = (b[1] as Vector3) + (b[2] as Vector3) * sin(_t * float(b[3]) + float(b[4])) * 0.13
	# 강연자 걷기
	if not _sp_path.is_empty():
		_sp_f += dt * 0.9
		while _sp_i < _sp_path.size() - 1:
			var seg := (_sp_path[_sp_i + 1] as Vector3).distance_to(_sp_path[_sp_i])
			if _sp_f < seg:
				break
			_sp_f -= seg
			_sp_i += 1
		if _sp_i >= _sp_path.size() - 1:
			var back := bool(_speaker.get_meta("out", false))
			_sp_path = []
			if back:
				_speaker.visible = false
			else:
				_sp_arrive()
		else:
			var p0: Vector3 = _sp_path[_sp_i]
			var p1: Vector3 = _sp_path[_sp_i + 1]
			var q := p0.lerp(p1, _sp_f / maxf(p0.distance_to(p1), 0.001))
			var dd := p1 - p0
			_speaker.position = q + Vector3(0, absf(sin(_t * 8.0)) * 0.05 + float(_speaker.get_meta("lift")), 0)
			_speaker.rotation = Vector3(0, atan2(dd.x, dd.z), sin(_t * 8.0) * 0.06)
	var small := H[1].show as Dictionary
	var sph := str(H[1].ph).get_slice(":", 1)
	var t := now_min()
	if small.is_empty():
		return
	var kind := str(small.kind)
	var el := (t - float(small.at)) * 60.0
	if kind == "talk" and sph in ["show", "bow"] and _speaker.visible:
		var bow := sph == "bow"
		var ta := talk_at(small, t)
		if _sp_path.is_empty():
			var base := deg_to_rad(float(SPOTS[_sp_at][1]))
			var talking := ta.y >= 0 and not bow
			if _sp_sit:
				_speaker.rotation = Vector3(-0.2 * maxf(0.0, sin(_t * 2.4)) if bow else 0.0, base + sin(_t * 0.5) * 0.1, 0.0)
			else:
				# 객석이 둥글게 둘러 있어 천천히 이쪽저쪽을 보며 말한다
				_speaker.rotation = Vector3(-0.35 * maxf(0.0, sin(_t * 2.4)) if bow else 0.0, base + sin(_t * 0.37) * 0.5, sin(_t * 2.2) * 0.04 if talking else 0.0)
				_speaker.position.y = FS + float(_speaker.get_meta("lift")) + (absf(sin(_t * 3.0)) * 0.012 if talking else 0.0)
			if not bow:
				_sp_left -= dt
				if _sp_left <= 0.0:
					_sp_next()
		_caption(ta.y if sph == "show" else -2, ta.x, Vector3(_speaker.position.x, FS + 0.1, _speaker.position.z + 0.85))
	elif kind == "puppet" and sph == "show":
		var i := int(el / 5.0) % PUPPET.size()
		for j in 2:
			var pn: Node3D = _puppets[j]
			var talking: bool = (PUPPET[i][0] == "곰") == (j == 0)
			var base: Vector3 = pn.get_meta("at")
			pn.position = base + Vector3(sin(el * 0.4 + j * 2.0) * 0.18, (absf(sin(_t * 7.0)) * 0.08 if talking else 0.0), 0)
			pn.rotation.y = (0.5 if j == 0 else -0.5) if talking else 0.0
		_caption(i, 0, Vector3(20.0, FS + 2.2, 2.8))
	elif kind == "puppet" and sph == "bow":
		for j in 2:
			var pn: Node3D = _puppets[j]
			pn.position = pn.get_meta("at")
			pn.rotation = Vector3(-0.4 * maxf(0.0, sin(_t * 2.4)), 0, 0)
		_caption(-1, 0, Vector3.ZERO)
	elif kind == "film" and sph == "show":
		var pl := fl.get_parent().get("player") as Node3D
		if pl != null and pl.global_position.x - O.x > 12.9:
			_film_t -= dt
			if _film_t <= 0.0:
				_film_t = 1.0 / 12.0
				_film_cv.queue_redraw()
				_film_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## 강연 · 인형극 말 (i < 0이면 숨긴다, -2: 인사). pg: 강연의 장. 새 말이면 기기 목소리로도 읽는다
## 1.26.3: 강연 자막은 강연자 앞 무대 바닥 위 (전에는 머리 위라 뒤의 스크린 글과 겹쳤다)
func _caption(i: int, pg: int, at: Vector3) -> void:
	var key := i * 100 + pg
	if key == _cap_i and (i < 0 or _cap.position.distance_to(at) < 0.3):
		return
	var fresh := key != _cap_i
	_cap_i = key
	_cap.visible = i >= 0 or i == -2
	_cap.position = at
	var small := H[1].show as Dictionary
	var line := ""
	var pitch := 0.92
	if i == -2:
		_cap.text = "고맙습니다!"
	elif i >= 0:
		if str(small.get("kind", "")) == "puppet":
			_cap.text = "%s: %s" % [PUPPET[i][0], PUPPET[i][1]]
			line = str(PUPPET[i][1])
			pitch = 1.05 if str(PUPPET[i][0]) == "곰" else 1.5
		else:
			line = str((TOPICS[topic_of(small)].pages[pg][3] as Array)[i])
			_cap.text = line
	if fresh and line != "":
		_say(line, pitch)


## 1.26.3: 소강당 안에 있으면 강연자 · 인형의 말을 기기의 한국어 목소리로 읽는다 (목소리가 없으면 자막만)
func _say(line: String, pitch: float) -> void:
	if _voice_off or Comms.tts_off or not _in_small() or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	var cm: Variant = fl.get_parent().get("comms")
	if cm == null:
		return
	var vs: Array = (cm as Object).call("pa_voices")
	if vs.size() < 2:
		return
	var e: Array = vs[1]
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(line, str(e[1]), int(clampf(0.85 * db_to_linear(Comms.sfx_db()), 0.0, 1.0) * 100.0), pitch, 0.96)
	_tts_on = true


func _in_small() -> bool:
	var pl := fl.get_parent().get("player") as Node3D
	if pl == null or not a.visible:
		return false
	var p := pl.global_position - O
	return p.x > 13.1 and p.x < 26.9 and p.z > -0.3 and p.z < 14.2


## 1.26.3: 강연자가 가는 곳 [바닥 자리, 보는 쪽 (도), 앉기, 머무는 때 (초)]. 소파는 앞에 와서 앉는다
const SPOTS := [[Vector3(20.0, FS, 2.5), 0.0, false, 16.0], [Vector3(19.2, FS, 3.05), -26.0, false, 11.0], [Vector3(20.85, FS, 3.1), 28.0, false, 11.0],
	[Vector3(21.72, FS, 2.45), 25.0, true, 24.0], [Vector3(18.17, FS, 2.24), -14.0, false, 12.0]]
const SOFA := Vector3(21.47, FS + 0.4, 1.95)


## 강연자가 선 바닥 자리 (앉아 있으면 소파 앞)
func _sp_ground() -> Vector3:
	if _sp_sit:
		return SPOTS[3][0]
	return Vector3(_speaker.position.x, FS, _speaker.position.z)


## 다음 자리 (지금 자리 말고, 가운데를 더 자주)
func _sp_next() -> void:
	var w := [4, 2, 2, 2, 1]
	var tot := 0
	for k in w.size():
		if k != _sp_at:
			tot += int(w[k])
	var r := randi() % tot
	for k in w.size():
		if k == _sp_at:
			continue
		r -= int(w[k])
		if r < 0:
			_sp_to(k)
			return


func _sp_to(k: int) -> void:
	var pts: Array = [_sp_ground()]
	# 강연대는 뒤쪽으로 돌아 들어간다 (앞판에 부딪히지 않게)
	if _sp_at == 4 or k == 4:
		pts.append(Vector3(18.9, FS, 2.3))
	pts.append(SPOTS[k][0])
	_sp_at = k
	_sp_sit = false
	_sp_go(pts)


func _sp_arrive() -> void:
	var sp: Array = SPOTS[_sp_at]
	_sp_sit = bool(sp[2])
	_sp_place(SOFA if _sp_sit else (sp[0] as Vector3), deg_to_rad(float(sp[1])))
	_sp_left = float(sp[3]) * randf_range(0.8, 1.3)


func _sp_place(at: Vector3, yaw: float) -> void:
	_speaker.position = at + Vector3(0, float(_speaker.get_meta("lift")), 0)
	_speaker.rotation = Vector3(0, yaw, 0)


func _sp_go(pts: Array, out := false) -> void:
	_sp_path = pts
	_sp_i = 0
	_sp_f = 0.0
	_speaker.set_meta("out", out)
	_speaker.visible = true


# --- 대강당 무대: 그랜드 피아노, 현악 사중주 ---------------------------------------------------------

func _performer(base: String, c: Color, c2: Color, scl: float) -> Dictionary:
	var t := {"id": "aud_" + base + c.to_html(false), "set": "guest", "base": base, "s": 1.0, "c": c, "c2": c2}
	var m: ArrayMesh = Plush.mesh(t)
	return {"mesh": m, "lift": -m.get_aabb().position.y * scl}


func _big_stage() -> void:
	var R0: Node3D = _roots[0]
	_piano = Node3D.new()
	R0.add_child(_piano)
	var r := Node3D.new()
	_piano.add_child(r)
	_grand(r)
	Mk.merge(r)
	# 피아노 치는 고양이 (의자 위, 건반 쪽을 본다)
	var pf := _performer("cat", Color("#33313a"), Color("#f6f2ea"), 6.0)
	_pianist = Node3D.new()
	_piano.add_child(_pianist)
	var pm := MeshInstance3D.new()
	pm.mesh = pf.mesh
	pm.scale = Vector3.ONE * 6.0
	pm.position.y = float(pf.lift)
	_pianist.add_child(pm)
	_pianist.position = Vector3(-0.64, 0.53, 0.0)
	_pianist.rotation.y = PI / 2.0
	_quartet = Node3D.new()
	R0.add_child(_quartet)
	var q := Node3D.new()
	_quartet.add_child(q)
	var who := [["rabbit", Color("#f3efe8"), Color("#f2b8c0"), "violin"], ["fox", Color("#e07a35"), Color("#fbf3e6"), "violin"],
		["bear", Color("#9a6a45"), Color("#ecdcc2"), "viola"], ["raccoon", Color("#8e9097"), Color("#efede8"), "cello"]]
	for i in 4:
		var x := 0.55 + i * 1.1
		var at := Vector3(x, STAGE, -6.55 + absf(i - 1.5) * 0.22)
		var yaw := atan2(2.2 - x, -2.5 - at.z)
		_chair(q, at, yaw)
		_stand(q, at + Vector3(sin(yaw), 0, cos(yaw)) * 0.72, yaw + PI)
		var w: Array = who[i]
		var f := _performer(str(w[0]), w[1], w[2], 6.0)
		var n := Node3D.new()
		n.position = at + Vector3(0, 0.48, 0) - Vector3(sin(yaw), 0, cos(yaw)) * 0.03
		n.rotation.y = yaw
		R0.add_child(n)
		var mi := MeshInstance3D.new()
		mi.mesh = f.mesh
		mi.scale = Vector3.ONE * 6.0
		mi.position.y = float(f.lift)
		n.add_child(mi)
		_instrument(n, str(w[3]), float(f.lift))
		_players.append(n)
	Mk.merge(q)
	_guitar = Node3D.new()
	R0.add_child(_guitar)
	_guitar.position = Vector3(0, STAGE, -6.7)
	var gf := _performer("fox", Color("#c5753b"), Color("#f6e9d5"), 6.0)
	var body := MeshInstance3D.new()
	body.mesh = gf.mesh
	body.scale = Vector3.ONE * 6.0
	body.position.y = float(gf.lift)
	body.rotation.y = PI
	_guitar.add_child(body)
	var g := Node3D.new()
	_guitar.add_child(g)
	g.position = Vector3(0, 0.85, 0.2)
	g.rotation_degrees.z = -25
	var paint := Mk.mat(Color("#973b27"), 0.24, 0.3)
	var neck := Mk.mat(Color("#a77b50"), 0.5)
	Mk.sph(g, 0.18, Vector3(0, 0, 0), paint, Vector3(1.0, 1.35, 0.3), 16)
	Mk.sph(g, 0.13, Vector3(0.04, 0.13, 0), paint, Vector3(1.0, 1.0, 0.4), 14)
	Mk.box(g, Vector3(0.055, 0.52, 0.035), Vector3(0, 0.43, 0), neck)
	Mk.box(g, Vector3(0.075, 0.13, 0.035), Vector3(0, 0.73, 0), neck)
	for py: float in [-0.08, 0.03]:
		Mk.box(g, Vector3(0.11, 0.025, 0.02), Vector3(0, py, 0.055), Mk.chrome())
	for st in 6:
		Mk.box(g, Vector3(0.001, 0.78, 0.001), Vector3(-0.018 + st * 0.007, 0.32, 0.065), Mk.chrome())
	_guitar.visible = false
	_piano.visible = false
	_quartet.visible = false
	for n: Node3D in _players:
		n.visible = false


## 그랜드 피아노 (건반이 -x 쪽, 몸통은 +x로, 곧은 옆판이 무대 뒤 -z, 뚜껑은 객석 쪽으로 열린다)와 의자
func _grand(p: Node3D) -> void:
	var black := Mk.mat(Color("#0e0e10"), 0.18)
	var spruce := Mk.mat(Color("#c9a06a"), 0.6)
	var gold := Mk.mat(Color("#b8935a"), 0.35, 0.6)
	var ivory := Mk.mat(Color("#f4f1e8"), 0.35)
	var felt := Mk.fabric(Color("#7a1c22"))
	var pts := PackedVector2Array([Vector2(0.0, -0.74), Vector2(2.0, -0.74), Vector2(2.12, -0.6), Vector2(2.1, -0.4), Vector2(1.9, -0.18), Vector2(1.5, 0.02),
		Vector2(1.1, 0.2), Vector2(0.75, 0.45), Vector2(0.45, 0.68), Vector2(0.2, 0.74), Vector2(0.0, 0.74)])
	Mk.part(p, a.prism(pts, 0.3), Vector3(0, 0.63, 0), black)
	var c := Vector2(0.95, 0.0)
	var inner := PackedVector2Array()
	var plate := PackedVector2Array()
	for v: Vector2 in pts:
		inner.append(c + (v - c) * 0.93)
		plate.append(c + (v - c) * 0.8)
	Mk.part(p, a.prism(inner, 0.004), Vector3(0, 0.928, 0), spruce)
	Mk.part(p, a.prism(plate, 0.004), Vector3(0, 0.933, 0), gold)
	var rim: Array = []
	for v: Vector2 in pts:
		rim.append(Vector3(v.x, 0.935, v.y))
	Mk.tube(p, rim, 0.028, black, true)
	# 뚜껑: 곧은 옆판에 경첩, 객석 쪽이 들린다. 받침대
	var hinge := Node3D.new()
	hinge.position = Vector3(0.18, 0.96, -0.74)
	hinge.rotation_degrees.x = -36.0
	p.add_child(hinge)
	var lid := PackedVector2Array()
	for v: Vector2 in pts:
		if v.x >= 0.18:
			lid.append(Vector2(v.x - 0.18, v.y + 0.74))
	lid.append(Vector2(0.0, 1.48))
	Mk.part(hinge, a.prism(lid, 0.022), Vector3.ZERO, black)
	Mk.tube(p, [Vector3(1.05, 0.95, 0.15), Vector3(1.05, 1.52, -0.03)], 0.011, black)
	# 다리 셋 (바퀴), 페달 받침과 금빛 페달 셋
	for lg: Vector2 in [Vector2(0.28, -0.56), Vector2(0.28, 0.56), Vector2(1.86, -0.52)]:
		Mk.cyl(p, 0.05, 0.6, Vector3(lg.x, 0.33, lg.y), black, Vector3.ZERO, 0.04, 12)
		Mk.sph(p, 0.035, Vector3(lg.x, 0.035, lg.y), gold, Vector3.ONE, 8)
	Mk.box(p, Vector3(0.07, 0.56, 0.2), Vector3(0.38, 0.34, 0.0), black)
	Mk.box(p, Vector3(0.12, 0.05, 0.34), Vector3(0.34, 0.06, 0.0), black)
	for k in 3:
		Mk.box(p, Vector3(0.12, 0.018, 0.035), Vector3(0.26, 0.09, -0.08 + k * 0.08), gold)
	# 건반: 앞판, 흰 건반 줄, 검은 건반, 건반 뒤 덮개 판, 악보대와 악보
	Mk.box(p, Vector3(0.34, 0.12, 1.5), Vector3(-0.15, 0.68, 0.0), black)
	Mk.box(p, Vector3(0.16, 0.024, 1.38), Vector3(-0.2, 0.752, 0.0), ivory)
	Mk.box(p, Vector3(0.012, 0.01, 1.38), Vector3(-0.122, 0.762, 0.0), felt)
	var ww := 1.38 / 52.0
	var names := ["A", "B", "C", "D", "E", "F", "G"]
	for i in 51:
		if names[i % 7] in ["A", "C", "D", "F", "G"]:
			Mk.box(p, Vector3(0.095, 0.022, 0.013), Vector3(-0.17, 0.772, -0.69 + (i + 1) * ww), black)
	Mk.box(p, Vector3(0.05, 0.12, 1.46), Vector3(-0.08, 0.82, 0.0), black)
	var desk := Mk.box(p, Vector3(0.02, 0.3, 0.78), Vector3(0.12, 1.08, 0.0), black)
	desk.rotation_degrees.z = -16.0
	var sheet := Mk.box(p, Vector3(0.004, 0.26, 0.42), Vector3(0.105, 1.09, 0.0), Mk.mat(Color("#f6f3ea"), 0.8))
	sheet.rotation_degrees.z = -16.0
	# 피아노 의자 (가죽 방석, 다리 넷)
	Mk.soft(p, Vector3(0.36, 0.08, 0.78), Vector3(-0.64, 0.49, 0.0), Mk.mat(Color("#2a2422"), 0.5), 0.02)
	for lx: float in [-0.78, -0.5]:
		for lz: float in [-0.34, 0.34]:
			Mk.cyl(p, 0.022, 0.46, Vector3(lx, 0.23, lz), black, Vector3.ZERO, -1.0, 8)


## 연주자 의자 (앞이 yaw 쪽)
func _chair(p: Node3D, at: Vector3, yaw: float) -> void:
	var k := Node3D.new()
	k.position = at
	k.rotation.y = yaw
	p.add_child(k)
	var blk := Mk.mat(Color("#1b1b1e"), 0.5)
	Mk.soft(k, Vector3(0.44, 0.05, 0.42), Vector3(0, 0.455, 0), blk, 0.015)
	Mk.soft(k, Vector3(0.42, 0.26, 0.03), Vector3(0, 0.74, -0.2), blk, 0.012, Vector3(-8, 0, 0))
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.18, 0.18]:
			Mk.cyl(k, 0.014, 0.44, Vector3(lx, 0.22, lz), Mk.chrome(), Vector3.ZERO, -1.0, 6)
		Mk.cyl(k, 0.012, 0.32, Vector3(lx, 0.6, -0.19), Mk.chrome(), Vector3(-8, 0, 0), -1.0, 6)


## 보면대 (악보가 yaw 쪽을 본다)
func _stand(p: Node3D, at: Vector3, yaw: float) -> void:
	var k := Node3D.new()
	k.position = at
	k.rotation.y = yaw
	p.add_child(k)
	var metal := Mk.mat(Color("#202328"), 0.42, 0.55)
	var foot := Mk.mat(Color("#34383d"), 0.38, 0.68)
	var paper := Mk.mat(Color("#e9e4d8"), 0.9)
	var ink := Mk.mat(Color("#34363a"), 0.85)
	# 접이식 삼각 받침과 높이 조절 기둥
	Mk.cyl(k, 0.17, 0.026, Vector3(0, 0.025, 0), foot, Vector3.ZERO, -1.0, 16)
	for i in 3:
		var a := TAU * i / 3.0 + 0.35
		var d := Vector3(cos(a), 0, sin(a))
		Mk.tube(k, [Vector3(0, 0.07, 0), d * 0.3 + Vector3(0, 0.018, 0)], 0.018, metal)
		Mk.cyl(k, 0.028, 0.018, d * 0.3 + Vector3(0, 0.015, 0), foot, Vector3.ZERO, -1.0, 10)
	Mk.cyl(k, 0.018, 0.58, Vector3(0, 0.33, 0), metal, Vector3.ZERO, -1.0, 10)
	Mk.cyl(k, 0.012, 0.37, Vector3(0, 0.805, 0), foot, Vector3.ZERO, -1.0, 8)
	# 악보 받침은 얇은 테두리와 접힌 아래 턱이 있는 기울어진 금속판이다
	var tray := Node3D.new()
	tray.position = Vector3(0, 1.02, 0.025)
	tray.rotation_degrees.x = 16.0
	k.add_child(tray)
	Mk.box(tray, Vector3(0.48, 0.32, 0.018), Vector3(0, 0, 0), metal)
	Mk.box(tray, Vector3(0.424, 0.263, 0.004), Vector3(0, 0.004, 0.011), paper)
	for x: float in [-0.218, 0.218]:
		Mk.box(tray, Vector3(0.014, 0.29, 0.012), Vector3(x, 0.005, 0.014), foot)
	Mk.box(tray, Vector3(0.45, 0.018, 0.035), Vector3(0, -0.15, 0.022), metal)
	Mk.box(tray, Vector3(0.12, 0.018, 0.027), Vector3(0, 0.153, 0.021), metal)
	# 악보의 오선과 단순한 음표 표시는 양쪽에서 읽힌다
	for side: float in [-1.0, 1.0]:
		var z := 0.014 + side * 0.0025
		for line in 5:
			Mk.box(tray, Vector3(0.32, 0.0025, 0.001), Vector3(0, 0.038 - line * 0.025, z), ink)
		for note in 4:
			var nx := -0.12 + note * 0.075
			var ny := 0.026 - (note % 3) * 0.025
			Mk.sph(tray, 0.008, Vector3(nx, ny, z + side * 0.001), ink, Vector3(1.45, 0.72, 0.3), 8)
			Mk.box(tray, Vector3(0.0025, 0.045, 0.001), Vector3(nx + 0.009, ny + 0.021, z + side * 0.001), ink)
		# 용지 가장자리 클립
		Mk.box(tray, Vector3(0.038, 0.009, 0.006), Vector3(0.155, 0.133, z + side * 0.001), foot)


## 악기와 활 (n: 연주자, 앞이 +z, 몸 가운데 높이가 lift)
func _instrument(n: Node3D, kind: String, lift: float) -> void:
	var wood := Mk.mat(Color("#8a4a22"), 0.35)
	var dark := Mk.mat(Color("#1a1414"), 0.4)
	var stick := Mk.mat(Color("#3a2418"), 0.4)
	var hair := Mk.mat(Color("#ece6d8"), 0.7)
	var cy := lift
	var ins := Node3D.new()
	n.add_child(ins)
	var bow := Node3D.new()
	n.add_child(bow)
	var axis := Vector3.RIGHT
	if kind == "cello":
		ins.position = Vector3(0.0, cy - 0.34, 0.42)
		ins.rotation_degrees.x = -14.0
		Mk.soft(ins, Vector3(0.38, 0.3, 0.15), Vector3(0, -0.12, 0), wood, 0.06)
		Mk.soft(ins, Vector3(0.3, 0.24, 0.14), Vector3(0, 0.15, 0), wood, 0.05)
		Mk.box(ins, Vector3(0.05, 0.62, 0.03), Vector3(0, 0.45, 0.08), dark)
		Mk.sph(ins, 0.035, Vector3(0, 0.78, 0.07), wood, Vector3.ONE, 8)
		Mk.cyl(ins, 0.008, 0.3, Vector3(0, -0.42, 0), Mk.chrome(), Vector3.ZERO, -1.0, 6)
		bow.position = Vector3(-0.05, cy - 0.4, 0.55)
		Mk.cyl(bow, 0.008, 0.7, Vector3.ZERO, stick, Vector3(0, 0, 90), -1.0, 6)
		Mk.box(bow, Vector3(0.66, 0.008, 0.01), Vector3(0, -0.025, 0), hair)
	else:
		var big := 1.12 if kind == "viola" else 1.0
		ins.position = Vector3(0.2, cy + 0.2, 0.22)
		Mk.aim_z(ins, Vector3(0.35, -0.3, 1.0), -25.0)
		ins.scale = Vector3.ONE * big
		Mk.soft(ins, Vector3(0.2, 0.05, 0.14), Vector3(0, 0, -0.06), wood, 0.025)
		Mk.soft(ins, Vector3(0.17, 0.05, 0.12), Vector3(0, 0, 0.08), wood, 0.022)
		Mk.box(ins, Vector3(0.035, 0.02, 0.26), Vector3(0, 0.03, 0.2), dark)
		Mk.sph(ins, 0.02, Vector3(0, 0.03, 0.34), wood, Vector3.ONE, 8)
		bow.position = Vector3(0.05, cy + 0.2, 0.3)
		bow.rotation_degrees = Vector3(0, -20, 10)
		Mk.cyl(bow, 0.006, 0.6, Vector3.ZERO, stick, Vector3(0, 0, 90), -1.0, 6)
		Mk.box(bow, Vector3(0.56, 0.006, 0.008), Vector3(0, -0.02, 0), hair)
		axis = bow.basis * Vector3.RIGHT
	_bows.append([bow, bow.position, axis, 2.2 + randf() * 0.6, randf() * TAU])


# --- 소강당 무대: 강연자, 인형극 무대 ---------------------------------------------------------------

func _small_stage() -> void:
	var sf := _performer("raccoon", Color("#8e9097"), Color("#efede8"), 7.0)
	_speaker = Node3D.new()
	_speaker.set_meta("lift", float(sf.lift))
	var sm := MeshInstance3D.new()
	sm.mesh = sf.mesh
	sm.scale = Vector3.ONE * 7.0
	_speaker.add_child(sm)
	var R1: Node3D = _roots[1]
	_speaker.visible = false
	R1.add_child(_speaker)
	_booth = Node3D.new()
	R1.add_child(_booth)
	var r := Node3D.new()
	_booth.add_child(r)
	var green := Mk.mat(Color("#2f5a3a"), 0.7)
	var cream := Mk.mat(Color("#f6f4e8"), 0.7)
	var red := Mk.fabric(Color("#b32a32"))
	var z := 2.55
	Mk.box(r, Vector3(1.9, 1.1, 0.06), Vector3(20.0, FS + 0.55, z), green)
	Mk.box(r, Vector3(1.96, 0.05, 0.1), Vector3(20.0, FS + 1.12, z), cream)
	for sx: float in [-1.0, 1.0]:
		Mk.box(r, Vector3(0.07, 1.95, 0.07), Vector3(20.0 + sx * 0.93, FS + 0.975, z), cream)
		Mk.box(r, Vector3(0.06, 1.9, 0.5), Vector3(20.0 + sx * 0.93, FS + 0.95, z - 0.25), green)
	Mk.box(r, Vector3(1.96, 0.24, 0.08), Vector3(20.0, FS + 1.86, z), green)
	for k in 9:
		Mk.cyl(r, 0.1, 0.03, Vector3(19.2 + k * 0.2, FS + 1.72, z + 0.03), red, Vector3(90, 0, 0), -1.0, 12)
	var bg: StandardMaterial3D = a._page(Vector2i(512, 220), _pg_snow)
	a._screen(r, Vector2(1.8, 0.78), Vector3(20.0, FS + 1.5, z - 0.48), bg)
	Mk.merge(r)
	var tl := Mk.label(_booth, "곰 인형의 겨울 여행", Vector3(20.0, FS + 0.62, z + 0.035), 64, Color("#f6f4e8"), Mk.font_pen, 0.0026)
	tl.shaded = false
	var who := [["bear", Color("#9a6a45"), Color("#ecdcc2"), 19.55], ["rabbit", Color("#f3efe8"), Color("#f2b8c0"), 20.45]]
	for w: Array in who:
		var f := _performer(str(w[0]), w[1], w[2], 3.2)
		var n := Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = f.mesh
		mi.scale = Vector3.ONE * 3.2
		n.add_child(mi)
		n.set_meta("at", Vector3(float(w[3]), FS + 1.12 + float(f.lift) * 0.55, z - 0.22))
		n.position = n.get_meta("at")
		n.visible = false
		R1.add_child(n)
		_puppets.append(n)
	_booth.visible = false
	_cap = Label3D.new()
	_cap.font = Mk.ui_b
	_cap.font_size = 44
	_cap.pixel_size = 0.0036
	_cap.outline_size = 12
	_cap.outline_modulate = Color(0, 0, 0, 0.85)
	_cap.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cap.width = 900.0
	_cap.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cap.visible = false
	R1.add_child(_cap)


## 인형극 무대 뒤 그림: 겨울 밤 언덕과 눈
func _pg_snow(cv: Control) -> void:
	var g := [Color("#13224f"), Color("#24407f"), Color("#4b6fae")]
	for i in 11:
		cv.draw_rect(Rect2(0, i * 20, 512, 21), g[0].lerp(g[2], i / 10.0))
	cv.draw_circle(Vector2(420, 52), 26.0, Color("#f8f1d8"))
	var hill := PackedVector2Array([Vector2(0, 160), Vector2(120, 128), Vector2(260, 150), Vector2(400, 120), Vector2(512, 142), Vector2(512, 220), Vector2(0, 220)])
	cv.draw_colored_polygon(hill, Color("#eef3fb"))
	for k in 3:
		var x := 70.0 + k * 150.0
		cv.draw_colored_polygon(PackedVector2Array([Vector2(x, 150 - k * 6), Vector2(x - 22, 196), Vector2(x + 22, 196)]), Color("#2f5a3a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for k in 60:
		cv.draw_circle(Vector2(rng.randf() * 512, rng.randf() * 150), rng.randf_range(1.5, 3.2), Color(1, 1, 1, 0.9))


# --- 로비 "오늘의 공연" 판과 안내 화면 -------------------------------------------------------------

func _board() -> void:
	var r := Node3D.new()
	add_child(r)
	Mk.box(r, Vector3(2.84, 1.36, 0.05), Vector3(0, L + 1.5, 16.5), Mk.mat(Color("#2b2118"), 0.5))
	_board_m = a._page(Vector2i(960, 440), _pg_board)
	a._screen(r, Vector2(2.7, 1.2375), Vector3(0, L + 1.5, 16.53), _board_m)
	Mk.merge(r)


func _redraw(m: StandardMaterial3D) -> void:
	if m == null:
		return
	(m.get_meta("cv") as Control).queue_redraw()
	(m.get_meta("vp") as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


func _redraw_info() -> void:
	if a.get("_info_m") != null:
		_redraw(a._info_m)


static func _state_word(s: Dictionary, ph: String, t: float) -> Array:
	var kind := str(s.kind)
	match ph:
		"doors", "call", "dim":
			return ["입장 중", Color("#7fd39a")]
		"show":
			return ["강연 중" if kind == "talk" else ("상영 중" if kind == "film" else "공연 중"), Color("#ff8a7a")]
		"bow", "out":
			return ["끝났어요", Color("#8d8f96")]
	if t >= float(s.at) + float(s.len):
		return ["끝났어요", Color("#8d8f96")]
	return ["", Color.WHITE]


func _pg_board(cv: Control) -> void:
	var t := now_min()
	var wd := weekday()
	var dd := Time.get_date_dict_from_system()
	var cream := Color("#f3ece0")
	var gold := Color("#e8c37a")
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#1d1e21"))
	cv.draw_rect(Rect2(0, 0, 960, 8), gold)
	a._t(cv, Vector2(44, 76), "오늘의 공연", 44, cream)
	a._t(cv, Vector2(916, 74), "%d월 %d일 %s요일" % [int(dd.month), int(dd.day), WEEK[wd]], 28, gold, 2)
	var y := 112.0
	for s: Dictionary in today(wd):
		cv.draw_line(Vector2(44, y), Vector2(916, y), Color("#3a3b40"), 2.0)
		var st := _state_word(s, stage_of(s, t), t)
		var done := str(st[0]) == "끝났어요"
		var ink := Color("#8d8f96") if done else cream
		a._t(cv, Vector2(44, y + 50), hhmm(float(s.at)), 36, gold if not done else ink)
		a._t(cv, Vector2(190, y + 38), title_of(s), 30, ink)
		a._t(cv, Vector2(190, y + 66), "%s · %s" % [HALL_NAME[int(s.hall)], sub_of(s)], 20, Color("#a9abb2"))
		a._t(cv, Vector2(916, y + 50), str(st[0]), 28, st[1], 2)
		y += 64.0 if today(wd).size() > 4 else 76.0


## 부조종실 스위처의 "안내 화면" (로비 TV에도): 대강당에서 지금 하거나 다음에 할 것
func info(cv: Control) -> bool:
	var t := now_min()
	var wd := weekday()
	var s := current(0, t, wd)
	var line := ""
	if not s.is_empty():
		var ph := stage_of(s, t)
		line = "잠시 후 시작합니다" if ph in ["doors", "call", "dim"] else ("공연 중입니다" if ph == "show" else "오늘 공연이 끝났습니다")
	else:
		for q: Dictionary in today(wd):
			if int(q.hall) == 0 and float(q.at) > t:
				s = q
				line = "%s에 시작합니다" % hhmm(float(q.at))
				break
	if s.is_empty():
		return false
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#15213a"))
	cv.draw_rect(Rect2(0, 0, 640, 10), Color("#e8c37a"))
	a._t(cv, Vector2(40, 78), "골목 문화회관 · 대강당", 26, Color("#e8c37a"))
	a._t(cv, Vector2(40, 150), title_of(s), 52, Color("#f3ece0"))
	a._t(cv, Vector2(40, 196), str(s.sub), 28, Color("#aab8cc"))
	a._t(cv, Vector2(40, 252), line, 32, Color("#f3ece0"))
	cv.draw_line(Vector2(40, 284), Vector2(600, 284), Color("#34476a"), 2.0)
	a._t(cv, Vector2(40, 322), "공연 중에는 휴대폰 소리를 꺼 주세요", 22, Color("#aab8cc"))
	return true


# --- 소강당 스크린 -----------------------------------------------------------------------------------

## 소강당 스크린 (그릴 게 없으면 false: 문화회관이 원래 화면을 그린다)
func slide(cv: Control) -> bool:
	if H.size() < 2:
		return false
	var s := H[1].show as Dictionary
	if s.is_empty():
		return false
	var ph := str(H[1].ph).get_slice(":", 1)
	var kind := str(s.kind)
	var ink := Color("#2a1d16")
	var soft := Color("#6b5a4a")
	if kind == "puppet":
		cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#2f5a3a"))
		cv.draw_rect(Rect2(0, 0, 1280, 18), Color("#f6f4e8"))
		a._t(cv, Vector2(640, 300), "어린이 인형극", 96, Color("#f6f4e8"), 1)
		a._t(cv, Vector2(640, 390), "곰 인형의 겨울 여행", 52, Color("#e9e2c4"), 1)
		a._t(cv, Vector2(640, 600), "끝났어요. 와 주셔서 고마워요!" if ph in ["bow", "out"] else "소강당 · 일요일 오전 11시", 34, Color("#e9e2c4"), 1)
		return true
	if kind == "film":
		cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#2a1a12"))
		a._t(cv, Vector2(640, 290), "골목 영화제", 100, Color("#f6e4c4"), 1)
		a._t(cv, Vector2(640, 380), "동네에서 찍은 짧은 영화", 44, Color("#d9c3a0"), 1)
		var msg := "오늘 상영이 끝났어요. 다음 주 토요일 오후 2시에 만나요" if ph in ["bow", "out"] else "곧 시작해요 · 휴대폰 소리를 꺼 주세요"
		a._t(cv, Vector2(640, 600), msg, 32, Color("#d9c3a0"), 1)
		return true
	# 1.26.3: 이야기 마당 (주제 셋): 장마다 그림 · 제목 · 요점. 말이 끝나면 다음 장, 마지막 장 뒤에는 처음부터
	var at := talk_at(s, now_min()) if ph in ["show", "bow", "out"] else Vector2i(0, -1)
	var ti := topic_of(s)
	var tp: Dictionary = TOPICS[ti]
	var pages: Array = tp.pages
	var pg: Array = pages[at.x]
	var art := str(pg[0])
	var pts: Array = pg[2]
	var acc: Color = [Color("#8c1622"), Color("#2f6f4f"), Color("#2a4a8a")][ti]
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#f6f3ec"))
	cv.draw_rect(Rect2(0, 0, 1280, 18), acc)
	if _scr_off:
		cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color("#050506"))
		return true
	a._t(cv, Vector2(1190, 690), "%d / %d" % [at.x + 1, pages.size()], 26, Color("#9a8a7a"), 2)
	a._t(cv, Vector2(90, 690), "골목 이야기 마당 · " + str(tp.title), 22, Color("#b0a090"))
	if at.x == 0:
		a._t(cv, Vector2(90, 120), "골목 이야기 마당", 36, acc)
		a._t(cv, Vector2(90, 214), str(tp.title), 78, ink)
		a._t(cv, Vector2(94, 272), str(tp.sub), 36, soft)
		a._t(cv, Vector2(1190, 120), "소강당 · %s" % hhmm(float(s.at)), 28, soft, 2)
		_art(cv, art, Rect2(90, 310, 1100, 330), acc)
	elif art == "thanks":
		_art(cv, "town", Rect2(240, 80, 800, 300), acc)
		a._t(cv, Vector2(640, 500), str(pg[1]), 100, ink, 1)
		a._t(cv, Vector2(640, 590), "들어 주셔서 고맙습니다", 42, soft, 1)
	else:
		a._t(cv, Vector2(90, 112), str(pg[1]), 58, ink)
		cv.draw_rect(Rect2(90, 134, 140, 6), acc)
		if pts.is_empty():
			_art(cv, art, Rect2(150, 170, 980, 480), acc)
		else:
			_art(cv, art, Rect2(90, 170, 540, 480), acc)
			for i in pts.size():
				cv.draw_circle(Vector2(690, 300 + i * 112), 9.0, acc)
				a._t(cv, Vector2(716, 314 + i * 112), str(pts[i]), 36, ink)
	return true


## 1.26.3: 슬라이드 그림 (r 안에). 단순한 도형으로 그린다
func _art(cv: Control, art: String, r: Rect2, acc: Color) -> void:
	var o := r.position
	var w := r.size.x
	var h := r.size.y
	var soft := Color("#6b5a4a")
	match art:
		"shops":
			var shops := [[Color("#c8323d"), "국수"], [Color("#2f6f4f"), "빵집"], [Color("#8a5a9a"), "화원"], [Color("#e0a030"), "세탁"]]
			var bw := (w - 30.0 * 3.0) / 4.0
			for k in 4:
				var x := o.x + k * (bw + 30.0)
				var c: Color = shops[k][0]
				cv.draw_rect(Rect2(x, o.y, bw, h), Color("#d9cdb8"))
				cv.draw_rect(Rect2(x, o.y, bw, h * 0.22), c)
				for sti in 6:
					cv.draw_rect(Rect2(x + sti * bw / 6.0, o.y + h * 0.22, bw / 12.0, h * 0.1), c.darkened(0.25))
				cv.draw_rect(Rect2(x + bw * 0.12, o.y + h * 0.45, bw * 0.32, h * 0.55), Color("#6b5a4a"))
				cv.draw_rect(Rect2(x + bw * 0.55, o.y + h * 0.45, bw * 0.33, h * 0.28), Color("#a9c4d8"))
				a._t(cv, Vector2(x + bw / 2.0, o.y + h * 0.15), str(shops[k][1]), 34, Color.WHITE, 1)
		"card0", "card1", "card2":
			var c: Color = [Color("#c8323d"), Color("#2f6f4f"), Color("#8a5a9a")][int(art.right(1))]
			cv.draw_rect(r, Color("#d9cdb8"))
			cv.draw_rect(Rect2(o, Vector2(w, h * 0.2)), c)
			for sti in 8:
				cv.draw_rect(Rect2(o.x + sti * w / 8.0, o.y + h * 0.2, w / 16.0, h * 0.08), c.darkened(0.25))
			cv.draw_rect(Rect2(o.x + w * 0.1, o.y + h * 0.45, w * 0.3, h * 0.55), Color("#6b5a4a"))
			cv.draw_rect(Rect2(o.x + w * 0.5, o.y + h * 0.45, w * 0.38, h * 0.3), Color("#a9c4d8"))
			match art:
				"card0":
					for k in 3:
						cv.draw_circle(Vector2(o.x + w * (0.58 + k * 0.11), o.y + h * 0.66), 20.0, Color("#f3efe6"))
						cv.draw_arc(Vector2(o.x + w * (0.58 + k * 0.11), o.y + h * 0.66), 20.0, 0.0, PI, 12, c, 3.0)
				"card1":
					for k in 4:
						cv.draw_circle(Vector2(o.x + w * (0.56 + k * 0.085), o.y + h * 0.68), 16.0, Color("#c8925a"))
				"card2":
					for k in 5:
						cv.draw_circle(Vector2(o.x + w * (0.55 + k * 0.07), o.y + h * 0.6 + (k % 2) * 14.0), 12.0, [Color("#e8647a"), Color("#f2c84b"), Color("#f3efe6")][k % 3])
		"map":
			cv.draw_rect(r, Color("#ece5d8"))
			cv.draw_rect(Rect2(o.x, o.y + h * 0.42, w, h * 0.16), Color("#c9c2b4"))
			a._t(cv, Vector2(o.x + w / 2.0, o.y + h * 0.53), "골목길", 26, soft, 1)
			var spots := [["뽑기방", 0.04, 0.08, Color("#c8323d")], ["슈퍼", 0.28, 0.08, Color("#2a4a8a")], ["세탁소", 0.52, 0.08, Color("#e0a030")],
				["모퉁이 국수", 0.76, 0.08, Color("#c8323d")], ["문화회관", 0.1, 0.66, Color("#8c1622")], ["새벽 빵집", 0.42, 0.66, Color("#2f6f4f")], ["들꽃 화원", 0.72, 0.66, Color("#8a5a9a")]]
			for sp: Array in spots:
				var rc := Rect2(o.x + w * float(sp[1]), o.y + h * float(sp[2]), w * 0.2, h * 0.28)
				cv.draw_rect(rc, sp[3])
				a._t(cv, rc.get_center() + Vector2(0, 10), str(sp[0]), 26, Color.WHITE, 1)
		"photo0", "photo1":
			cv.draw_rect(r, Color("#4a3a2a"))
			var ir := r.grow(-18.0)
			cv.draw_rect(ir, Color("#cdb38c"))
			if art == "photo0":
				for k in 4:
					var x := ir.position.x + 20.0 + k * (ir.size.x - 40.0) / 4.0
					var bw := (ir.size.x - 40.0) / 4.0 - 24.0
					cv.draw_rect(Rect2(x, ir.position.y + ir.size.y * (0.28 - (k % 2) * 0.08), bw, ir.size.y * (0.72 + (k % 2) * 0.08)), Color("#a8875e"))
					cv.draw_rect(Rect2(x + bw * 0.15, ir.position.y + ir.size.y * 0.5, bw * 0.3, ir.size.y * 0.22), Color("#7d6244"))
				for k in 46:
					cv.draw_circle(Vector2(ir.position.x + fmod(k * 137.0, ir.size.x), ir.position.y + fmod(k * 71.0, ir.size.y)), 4.0, Color(1, 1, 1, 0.8))
			else:
				for k in 2:
					var x := ir.position.x + ir.size.x * (0.2 + k * 0.38)
					cv.draw_rect(Rect2(x, ir.position.y + ir.size.y * 0.15, ir.size.x * 0.22, ir.size.y * 0.8), Color("#8a6a48"))
					cv.draw_rect(Rect2(x + 12.0, ir.position.y + ir.size.y * 0.22, ir.size.x * 0.22 - 24.0, ir.size.y * 0.4), Color("#e3d2b0"))
					cv.draw_line(Vector2(x + ir.size.x * 0.11, ir.position.y + ir.size.y * 0.22), Vector2(x + ir.size.x * 0.11, ir.position.y + ir.size.y * 0.4), Color("#5a4230"), 3.0)
					cv.draw_circle(Vector2(x + ir.size.x * 0.11, ir.position.y + ir.size.y * 0.55), 18.0, Color("#a8875e"))
		"town", "seasons":
			if art == "seasons":
				var cs := [[Color("#f2b8c6"), "봄"], [Color("#5aa86a"), "여름"], [Color("#d98a3a"), "가을"], [Color("#cfe0ee"), "겨울"]]
				var bw := (w - 3.0 * 24.0) / 4.0
				for k in 4:
					var rc := Rect2(o.x + k * (bw + 24.0), o.y, bw, h)
					cv.draw_rect(rc, cs[k][0])
					cv.draw_rect(Rect2(rc.position.x, rc.end.y - h * 0.22, bw, h * 0.22), Color(cs[k][0]).darkened(0.25))
					a._t(cv, rc.get_center() + Vector2(0, 16), str(cs[k][1]), 52, Color.WHITE, 1)
			else:
				cv.draw_rect(r, Color("#dfe9f2"))
				cv.draw_circle(Vector2(o.x + w * 0.86, o.y + h * 0.22), h * 0.1, Color("#f2c84b"))
				for k in 6:
					var x := o.x + w * (0.04 + k * 0.16)
					var bh := h * (0.42 + (k % 3) * 0.1)
					cv.draw_rect(Rect2(x, o.y + h - bh, w * 0.13, bh), [Color("#c8323d"), Color("#2f6f4f"), Color("#8a5a9a"), Color("#e0a030"), Color("#2a4a8a"), Color("#8c1622")][k])
					cv.draw_rect(Rect2(x + w * 0.035, o.y + h - bh * 0.45, w * 0.05, bh * 0.45), Color("#f3efe6", 0.85))
		"spring", "summer", "autumn", "winter":
			var sky: Color = {"spring": Color("#cfe6f5"), "summer": Color("#8ec9f0"), "autumn": Color("#f3d9b0"), "winter": Color("#c7cfda")}[art]
			var leaf: Color = {"spring": Color("#f2b8c6"), "summer": Color("#3f8f4f"), "autumn": Color("#e08a2e"), "winter": Color("#e9edf2")}[art]
			cv.draw_rect(r, sky)
			cv.draw_rect(Rect2(o.x, o.y + h * 0.72, w, h * 0.28), Color("#efefef") if art == "winter" else Color("#b9a88a"))
			cv.draw_rect(Rect2(o.x + w * 0.62, o.y + h * 0.3, w * 0.3, h * 0.42), Color("#c8323d"))
			cv.draw_rect(Rect2(o.x + w * 0.62, o.y + h * 0.3, w * 0.3, h * 0.08), Color("#8c1622"))
			cv.draw_rect(Rect2(o.x + w * 0.66, o.y + h * 0.48, w * 0.08, h * 0.24), Color("#6b5a4a"))
			cv.draw_rect(Rect2(o.x + w * 0.27, o.y + h * 0.42, w * 0.04, h * 0.32), Color("#6b4a32"))
			for k in 5:
				cv.draw_circle(Vector2(o.x + w * (0.22 + (k % 3) * 0.07), o.y + h * (0.3 + int(k / 3.0) * 0.1)), h * 0.12, leaf)
			if art == "summer":
				cv.draw_circle(Vector2(o.x + w * 0.1, o.y + h * 0.14), h * 0.08, Color("#f6d24a"))
			if art == "winter":
				for k in 60:
					cv.draw_circle(Vector2(o.x + fmod(k * 131.0, w), o.y + fmod(k * 67.0, h * 0.72)), 3.5, Color(1, 1, 1, 0.9))
			if art == "autumn":
				for k in 14:
					cv.draw_circle(Vector2(o.x + w * 0.1 + fmod(k * 53.0, w * 0.5), o.y + h * 0.76 + fmod(k * 29.0, h * 0.18)), 6.0, leaf)
		"lanterns":
			cv.draw_rect(r, Color("#1a2340"))
			var pts := PackedVector2Array()
			for k in 21:
				var u := k / 20.0
				pts.append(Vector2(o.x + w * u, o.y + h * 0.18 + sin(u * PI) * h * 0.12))
			cv.draw_polyline(pts, Color("#3a3f4a"), 3.0)
			for k in 9:
				var u := (k + 0.5) / 9.0
				var p := Vector2(o.x + w * u, o.y + h * 0.18 + sin(u * PI) * h * 0.12 + 26.0)
				cv.draw_circle(p, 22.0, [Color("#e8464f"), Color("#f2c84b")][k % 2])
				cv.draw_circle(p, 34.0, Color([Color("#e8464f"), Color("#f2c84b")][k % 2], 0.18))
			for k in 5:
				var x := o.x + w * (0.02 + k * 0.2)
				cv.draw_rect(Rect2(x, o.y + h * 0.6, w * 0.17, h * 0.4), Color("#2c2a33"))
				cv.draw_rect(Rect2(x + w * 0.03, o.y + h * 0.7, w * 0.06, h * 0.12), Color("#f5d48a"))
		"food":
			var fs := [[Color("#f2b8c6"), "딸기빵", Color("#e8647a")], [Color("#f3efe6"), "국수", Color("#e9d8a6")], [Color("#c8925a"), "군고구마", Color("#8a4a2a")], [Color("#e9d8a6"), "오뎅", Color("#c8925a")]]
			var bw := w / 4.0
			for k in 4:
				var c := Vector2(o.x + bw * (k + 0.5), o.y + h * 0.42)
				cv.draw_circle(c, bw * 0.36, Color("#ffffff"))
				cv.draw_circle(c, bw * 0.36, Color("#d8d2c6"), false, 4.0)
				cv.draw_circle(c, bw * 0.24, fs[k][0])
				cv.draw_circle(c + Vector2(-bw * 0.06, -bw * 0.05), bw * 0.08, fs[k][2])
				a._t(cv, Vector2(c.x, o.y + h * 0.92), str(fs[k][1]), 34, soft, 1)
		"claw", "claw2":
			var mr := Rect2(o.x + w * 0.5 - h * 0.36, o.y, h * 0.72, h)
			cv.draw_rect(mr, Color("#c8323d"))
			var gr := Rect2(mr.position.x + 20.0, mr.position.y + h * 0.14, mr.size.x - 40.0, h * 0.56)
			cv.draw_rect(gr, Color("#cfe6f5"))
			var cx := gr.position.x + gr.size.x * (0.6 if art == "claw2" else 0.45)
			var cy := gr.position.y + gr.size.y * (0.55 if art == "claw2" else 0.35)
			cv.draw_line(Vector2(cx, gr.position.y), Vector2(cx, cy), Color("#5a5f66"), 3.0)
			cv.draw_rect(Rect2(cx - 16.0, cy - 6.0, 32.0, 14.0), Color("#8a9098"))
			for sd: float in [-1.0, 1.0]:
				cv.draw_polyline(PackedVector2Array([Vector2(cx + sd * 10.0, cy + 6.0), Vector2(cx + sd * 34.0, cy + 34.0), Vector2(cx + sd * 18.0, cy + 58.0)]), Color("#8a9098"), 6.0)
			for k in 7:
				cv.draw_circle(Vector2(gr.position.x + 30.0 + k * (gr.size.x - 60.0) / 6.0, gr.end.y - 26.0 - (k % 2) * 16.0), 24.0, [Color("#c89a62"), Color("#f3efe8"), Color("#e8964a"), Color("#a7a39d")][k % 4])
			cv.draw_rect(Rect2(mr.position.x, mr.position.y + h * 0.74, mr.size.x, h * 0.26), Color("#a0222c"))
			cv.draw_circle(Vector2(mr.position.x + mr.size.x * 0.3, mr.position.y + h * 0.84), 16.0, Color("#2a2a2e"))
			cv.draw_circle(Vector2(mr.position.x + mr.size.x * 0.7, mr.position.y + h * 0.84), 14.0, Color("#f2c84b"))
			if art == "claw2":
				for d: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
					var p := Vector2(cx, gr.position.y + 30.0) + d * 50.0
					cv.draw_line(Vector2(cx, gr.position.y + 30.0) + d * 22.0, p, acc, 4.0)
		"plush", "target":
			var c := Vector2(o.x + w / 2.0, o.y + h * 0.52)
			var rr := minf(w, h) * 0.3
			cv.draw_circle(c + Vector2(-rr * 0.78, -rr * 0.82), rr * 0.36, Color("#c8925a"))
			cv.draw_circle(c + Vector2(rr * 0.78, -rr * 0.82), rr * 0.36, Color("#c8925a"))
			cv.draw_circle(c, rr, Color("#c8925a"))
			cv.draw_circle(c + Vector2(-rr * 0.34, -rr * 0.12), rr * 0.1, Color("#1a1210"))
			cv.draw_circle(c + Vector2(rr * 0.34, -rr * 0.12), rr * 0.1, Color("#1a1210"))
			cv.draw_circle(c + Vector2(0, rr * 0.3), rr * 0.3, Color("#e8c8a0"))
			cv.draw_circle(c + Vector2(0, rr * 0.2), rr * 0.1, Color("#1a1210"))
			if art == "plush":
				for k in 8:
					var an := k * TAU / 8.0
					cv.draw_line(c + Vector2(cos(an), sin(an)) * rr * 1.02, c + Vector2(cos(an + 0.3), sin(an + 0.3)) * rr * 1.02, Color("#8a5a3a"), 3.0)
			else:
				var tc := c + Vector2(0, -rr * 0.55)
				cv.draw_arc(tc, rr * 0.5, 0.0, TAU, 40, acc, 5.0)
				cv.draw_line(tc - Vector2(rr * 0.7, 0), tc + Vector2(rr * 0.7, 0), acc, 4.0)
				cv.draw_line(tc - Vector2(0, rr * 0.7), tc + Vector2(0, rr * 0.7), acc, 4.0)
		"safety":
			var c := Vector2(o.x + w / 2.0, o.y + h * 0.48)
			var rr := minf(w, h) * 0.36
			cv.draw_circle(c, rr, Color("#ffffff"))
			cv.draw_rect(Rect2(c.x - rr * 0.22, c.y - rr * 0.5, rr * 0.44, rr * 0.9), Color("#e8c8a0"))
			for k in 4:
				cv.draw_rect(Rect2(c.x - rr * 0.22 + k * rr * 0.11, c.y - rr * 0.72, rr * 0.09, rr * 0.3), Color("#e8c8a0"))
			cv.draw_arc(c, rr, 0.0, TAU, 48, Color("#d4252f"), 16.0)
			cv.draw_line(c + Vector2(-rr, -rr).normalized() * rr * 0.92, c + Vector2(rr, rr).normalized() * rr * 0.92, Color("#d4252f"), 16.0)
			a._t(cv, Vector2(c.x, o.y + h * 0.98), "기계 안으로 손 넣지 않기", 30, soft, 1)
		"night":
			cv.draw_rect(r, Color("#151a2a"))
			for k in 30:
				cv.draw_circle(Vector2(o.x + fmod(k * 97.0, w), o.y + fmod(k * 41.0, h * 0.4)), 2.0, Color(1, 1, 1, 0.7))
			for k in 3:
				var x := o.x + w * (0.12 + k * 0.28)
				cv.draw_rect(Rect2(x, o.y + h * 0.3, w * 0.2, h * 0.7), Color("#3a2a30"))
				cv.draw_rect(Rect2(x + 10.0, o.y + h * 0.36, w * 0.2 - 20.0, h * 0.34), Color("#f5d48a", 0.85 if k == 1 else 0.35))
			cv.draw_circle(Vector2(o.x + w * 0.88, o.y + h * 0.16), h * 0.07, Color("#f3efd0"))


## 1.26.3: 무대의 조작반 둘. 대강당 무대 오른쪽 (프로시니엄 벽 뒤): 주 막 열기 · 멈춤 · 닫기.
## 소강당 무대 뒤 벽 왼쪽: 바로 시작 · 객석 등 · 앞 장 · 다음 장 · 스크린 · 강연 목소리. 쓰는 곳 "fx:shw:<할 일>:<대상>"
func _panels() -> void:
	var box := Mk.mat(Color("#2b2d31"), 0.45, 0.4)
	var face := Mk.mat(Color("#17181b"), 0.5)
	var ink := Color("#e9ecef")
	var p := Node3D.new()
	add_child(p)
	# 대강당: 벽 (z -4.4) 앞에 붙은 상자, 앞이 -z (무대 뒤쪽)
	var c := Vector3(7.78, STAGE + 1.38, -4.432)
	Mk.box(p, Vector3(0.34, 0.5, 0.064), c, box)
	Mk.box(p, Vector3(0.3, 0.46, 0.004), c + Vector3(0, 0, -0.033), face)
	_plabel(p, "주 막 조작", c + Vector3(0, 0.19, -0.036), 0.26, 0.05, ink, 180.0)
	var keys := [["open", "열기", Color("#2fa65a")], ["stop", "멈춤", Color("#e0a030")], ["close", "닫기", Color("#d4352f")]]
	for i in keys.size():
		var k: Array = keys[i]
		var at := c + Vector3(0.05, 0.08 - i * 0.12, -0.035)
		var m := Mk.glow(k[2], 0.4).duplicate() as StandardMaterial3D
		m.set_meta("c", k[2])
		Mk.cyl(p, 0.035, 0.012, at + Vector3(0, 0, -0.004), Mk.mat(Color("#3a3c40"), 0.4, 0.5), Vector3(90, 0, 0), -1.0, 16)
		Mk.cyl(p, 0.027, 0.02, at + Vector3(0, 0, -0.014), m, Vector3(90, 0, 0), -1.0, 16)
		_plabel(p, str(k[1]), at + Vector3(-0.1, 0, -0.002), 0.08, 0.035, ink, 180.0)
		_panel_m["cur:" + str(k[0])] = m
		fl._usable("fx:shw:cur:" + str(k[0]), Vector3(0.26, 0.1, 0.1), O + at + Vector3(-0.04, 0, -0.03))
	# 소강당: 무대 뒤 벽 (z 0) 앞, 앞이 +z
	var c2 := Vector3(13.56, FS + 1.32, 0.032)
	Mk.box(p, Vector3(0.44, 0.58, 0.064), c2, box)
	Mk.box(p, Vector3(0.4, 0.54, 0.004), c2 + Vector3(0, 0, 0.033), face)
	_plabel(p, "소강당 무대 조작", c2 + Vector3(0, 0.235, 0.036), 0.34, 0.045, ink, 0.0)
	var k2 := [["start", "바로 시작", Color("#2fa65a")], ["lit", "객석 등", Color("#f2c84b")], ["prev", "앞 장", Color("#7aa8ff")],
		["next", "다음 장", Color("#7aa8ff")], ["scr", "스크린", Color("#e9ecef")], ["voice", "목소리", Color("#e8647a")]]
	for i in k2.size():
		var k: Array = k2[i]
		var at := c2 + Vector3(-0.1 + (i % 2) * 0.2, 0.12 - int(i / 2.0) * 0.15, 0.035)
		var m := Mk.glow(k[2], 0.4).duplicate() as StandardMaterial3D
		m.set_meta("c", k[2])
		Mk.box(p, Vector3(0.16, 0.075, 0.012), at + Vector3(0, 0.012, 0.006), Mk.mat(Color("#3a3c40"), 0.4, 0.5))
		Mk.box(p, Vector3(0.14, 0.055, 0.008), at + Vector3(0, 0.012, 0.014), m)
		_plabel(p, str(k[1]), at + Vector3(0, -0.04, 0.002), 0.14, 0.03, ink, 0.0)
		_panel_m["sh:" + str(k[0])] = m
		fl._usable("fx:shw:sh:" + str(k[0]), Vector3(0.17, 0.12, 0.1), O + at + Vector3(0, 0, 0.04))
	_panel_lamps()


func _plabel(p: Node3D, t: String, at: Vector3, w: float, h: float, c: Color, yaw: float) -> void:
	var l := Mk.label(p, t, at, 48, c, Mk.ui_b, 0.0016)
	l.rotation_degrees.y = yaw
	l.width = w / 0.0016
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var sz := Mk.ui_b.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 48)
	l.pixel_size = minf(w / maxf(sz.x, 1.0), h / 48.0)
	l.width = sz.x + 8.0


## 조작반 단추 불 (지금 상태)
func _panel_lamps() -> void:
	if _panel_m.is_empty():
		return
	var cur_on := {"open": a.curtain_to == 0.0 and a.curtain > 0.001, "stop": a.curtain_to != 0.0 and a.curtain_to != 1.0, "close": a.curtain_to == 1.0 and a.curtain < 0.999}
	for k: String in ["open", "stop", "close"]:
		_plamp(_panel_m["cur:" + k], bool(cur_on[k]) or (k == "open" and a.curtain <= 0.001) or (k == "close" and a.curtain >= 0.999))
	var sh := H[1].show as Dictionary
	_plamp(_panel_m["sh:start"], not sh.is_empty())
	_plamp(_panel_m["sh:lit"], _lit_i > 0)
	_plamp(_panel_m["sh:prev"], pg_off != 0)
	_plamp(_panel_m["sh:next"], pg_off != 0)
	_plamp(_panel_m["sh:scr"], not _scr_off)
	_plamp(_panel_m["sh:voice"], not _voice_off)


static func _plamp(m: StandardMaterial3D, on: bool) -> void:
	var c: Color = m.get_meta("c", m.albedo_color)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6 if on else 0.08
	m.albedo_color = c if on else c.darkened(0.6)


func fx_prompt(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := p[3] if p.size() > 3 else ""
	if act == "cur":
		return {"open": "주 막 열기", "stop": "주 막 멈추기", "close": "주 막 닫기"}.get(arg, "")
	match arg:
		"start":
			return "바로 시작하기 · 소강당 손님 부르기"
		"lit":
			return "객석 등 · " + ["반쯤 어둡게", "어둡게", "밝게"][_lit_i]
		"prev":
			return "슬라이드 앞 장"
		"next":
			return "슬라이드 다음 장"
		"scr":
			return "스크린 켜기" if _scr_off else "스크린 끄기"
		"voice":
			return "강연 목소리 켜기" if _voice_off else "강연 목소리 끄기"
	return ""


func fx_use(id: String) -> String:
	var p := id.split(":")
	var act := p[2] if p.size() > 2 else ""
	var arg := p[3] if p.size() > 3 else ""
	var said := ""
	if act == "cur":
		match arg:
			"open":
				a.curtain_go(0.0)
				said = "주 막을 열어요"
			"stop":
				a.curtain_to = a.curtain
				said = "주 막을 멈췄어요"
			"close":
				a.curtain_go(1.0)
				said = "주 막을 닫아요"
	else:
		match arg:
			"start":
				said = start_now([1])
			"lit":
				_lit_i = (_lit_i + 1) % 3
				_small_to = _small_base * [1.0, 0.5, 0.15][_lit_i]
				said = "객석 등 " + ["밝게", "반쯤", "어둡게"][_lit_i]
			"prev", "next":
				pg_off += -1 if arg == "prev" else 1
				_talk_pg = -1
				_redraw(a._slide_m)
				said = "슬라이드 " + ("앞 장" if arg == "prev" else "다음 장")
			"scr":
				_scr_off = not _scr_off
				_redraw(a._slide_m)
				said = "스크린을 껐어요" if _scr_off else "스크린을 켰어요"
			"voice":
				_voice_off = not _voice_off
				if _voice_off and _tts_on:
					_tts_on = false
					DisplayServer.tts_stop()
				said = "강연 목소리를 껐어요 (자막은 나와요)" if _voice_off else "강연 목소리를 켰어요"
	Sfx.play("click", -6.0)
	_panel_lamps()
	return said


# --- 골목 영화제 ---------------------------------------------------------------------------------

func _film() -> void:
	_film_vp = SubViewport.new()
	_film_vp.size = Vector2i(640, 360)
	_film_vp.disable_3d = true
	_film_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_film_vp)
	_film_cv = Control.new()
	_film_cv.size = Vector2(640, 360)
	_film_vp.add_child(_film_cv)
	_film_cv.draw.connect(_film_draw)


## 짧은 영화 한 편 (84초): 제목, 눈 오는 밤 골목, 국수 한 그릇, 아침, 끝
func _film_draw() -> void:
	var cv := _film_cv
	var s := H[1].show as Dictionary
	var el := (now_min() - float(s.get("at", 0.0))) * 60.0
	var u := fmod(maxf(el, 0.0), 84.0)
	var no := int(maxf(el, 0.0) / 84.0) % FILMS.size()
	var f := Mk.font_b
	cv.draw_rect(Rect2(0, 0, 640, 360), Color.BLACK)
	if u < 6.0:
		a._t(cv, Vector2(320, 140), "골목 영화제", 22, Color("#e8c37a"), 1)
		a._t(cv, Vector2(320, 200), "「%s」" % FILMS[no], 44, Color("#f3ece0"), 1)
		a._t(cv, Vector2(320, 244), "%d번째 영화" % (no + 1), 20, Color("#a9abb2"), 1)
	elif u < 34.0:
		var k := u - 6.0
		for i in 9:
			cv.draw_rect(Rect2(0, 40 + i * 22, 640, 23), Color("#0c1330").lerp(Color("#2a3566"), i / 8.0))
		var xs := [0, 90, 170, 280, 360, 470, 560]
		for i in xs.size():
			var h := 120.0 + (i * 53) % 70
			cv.draw_rect(Rect2(xs[i], 320 - h, 92, h), Color("#14141c"))
			for wi in 4:
				var on := (int(k * 0.5) + i * 3 + wi) % 7 != 0
				cv.draw_rect(Rect2(xs[i] + 12 + (wi % 2) * 40, 320 - h + 20 + (wi / 2) * 40, 22, 22), Color("#f2c46a") if on else Color("#2a2a36"))
		cv.draw_rect(Rect2(0, 300, 640, 20), Color("#d8dde8"))
		cv.draw_circle(Vector2(500, 200), 34.0, Color(1.0, 0.85, 0.55, 0.18))
		cv.draw_rect(Rect2(497, 200, 6, 100), Color("#2a2a32"))
		var px := fmod(k * 26.0, 720.0) - 40.0
		cv.draw_circle(Vector2(px, 278), 12.0, Color("#3a3036"))
		cv.draw_circle(Vector2(px, 300 - 2.0 * absf(sin(k * 8.0))), 15.0, Color("#3a3036"))
		for i in 70:
			var sx := fmod(i * 97.0 + sin(k + i) * 12.0, 640.0)
			var sy := fmod(i * 53.0 + k * 38.0, 300.0) + 40.0
			cv.draw_circle(Vector2(sx, sy), 2.0, Color(1, 1, 1, 0.85))
		_subtitle(cv, "눈 오는 밤, 골목에 불이 하나둘 켜져요" if k < 14.0 else "오늘도 누군가 집으로 돌아가요", f)
	elif u < 54.0:
		var k := u - 34.0
		cv.draw_rect(Rect2(0, 40, 640, 280), Color("#5a3424"))
		cv.draw_rect(Rect2(0, 230, 640, 90), Color("#8a5a3a"))
		cv.draw_colored_polygon(PackedVector2Array([Vector2(200, 200), Vector2(440, 200), Vector2(410, 280), Vector2(230, 280)]), Color("#f4efe4"))
		cv.draw_rect(Rect2(212, 196, 216, 12), Color("#c8323d"))
		for i in 4:
			var pts := PackedVector2Array()
			for j in 12:
				var yy := 190.0 - j * 10.0
				pts.append(Vector2(260 + i * 40 + sin(k * 2.0 + j * 0.6 + i) * 8.0, yy))
			cv.draw_polyline(pts, Color(1, 1, 1, 0.35), 3.0)
		_subtitle(cv, "따뜻한 국수 한 그릇" if k < 10.0 else "추운 날엔 이게 최고예요", f)
	elif u < 76.0:
		var k := u - 54.0
		for i in 9:
			cv.draw_rect(Rect2(0, 40 + i * 22, 640, 23), Color("#7fb0e0").lerp(Color("#f6c89a"), i / 8.0))
		cv.draw_circle(Vector2(470, 250 - k * 4.0), 30.0, Color("#fff1c0"))
		for i in 6:
			var x := i * 110.0
			cv.draw_colored_polygon(PackedVector2Array([Vector2(x, 240), Vector2(x + 55, 205), Vector2(x + 110, 240)]), Color("#f5f7fb"))
			cv.draw_rect(Rect2(x + 8, 240, 94, 80), Color("#8a6a52"))
		for i in 3:
			var bx := fmod(k * 30.0 + i * 70.0, 700.0) - 30.0
			cv.draw_polyline(PackedVector2Array([Vector2(bx - 8, 110 + i * 14), Vector2(bx, 116 + i * 14), Vector2(bx + 8, 110 + i * 14)]), Color("#2a2a32"), 2.0)
		_subtitle(cv, "눈 그친 아침, 골목이 반짝여요", f)
	else:
		a._t(cv, Vector2(320, 180), "끝", 48, Color("#f3ece0"), 1)
		a._t(cv, Vector2(320, 230), "다음 영화는 잠시 후에", 20, Color("#a9abb2"), 1)
	cv.draw_rect(Rect2(0, 0, 640, 40), Color.BLACK)
	cv.draw_rect(Rect2(0, 320, 640, 40), Color.BLACK)


func _subtitle(cv: Control, s: String, f: Font) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	cv.draw_string(f, Vector2(320 - w / 2.0 + 1, 343), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0, 0, 0, 0.8))
	cv.draw_string(f, Vector2(320 - w / 2.0, 342), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#f3ece0"))


# --- 박수 소리 ------------------------------------------------------------------------------------

## 수백 번의 짧은 손뼉: 빠르게 커졌다가 천천히 잦아든다 (처음 쓸 때 한 번 만든다)
func _clap_wav() -> AudioStreamWAV:
	if _clap != null:
		return _clap
	var rate := 22050
	var n := int(rate * 5.0)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var ln := int(rate * 0.012)
	for c in 560:
		var t0 := rng.randf() * 4.7
		var env := smoothstep(0.0, 0.35, t0) * (1.0 - smoothstep(2.6, 4.7, t0))
		var amp := rng.randf_range(0.2, 0.55) * env
		var i0 := int(t0 * rate)
		var lp := 0.0
		for i in ln:
			if i0 + i >= n:
				break
			var w := rng.randf_range(-1.0, 1.0)
			lp += (w - lp) * 0.5
			buf[i0 + i] += (w - lp * 0.7) * amp * exp(-float(i) / (ln * 0.28))
	var peak := 0.001
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		b.encode_s16(i * 2, int(clampf(buf[i] / peak * 0.8, -1.0, 1.0) * 30000.0))
	_clap = AudioStreamWAV.new()
	_clap.format = AudioStreamWAV.FORMAT_16_BITS
	_clap.mix_rate = rate
	_clap.data = b
	return _clap
