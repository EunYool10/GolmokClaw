class_name Talk
extends RefCounted
## 1.16.0: 근무 중인 사람과 하는 통화. 같은 말에도 대답이 여러 가지이고(방금 한 대답은 바로 다시 하지 않는다), 상황실과 EPS실에는
## 전기 · 에어컨 · 환풍기를 부탁할 수 있고, 메모지에 직접 적은 말도 알아듣는다. 걸려 오는 전화도 여기서 고른다. 소리는 모두
## assets/voice에 녹음해 둔 것 (tel_*)이고, 적은 말에는 뜻이 가장 가까운 녹음으로 답한다.

const Show := preload("res://scripts/aud_show.gd")
const SFX := ["", "_b", "_c", "_d"]
const HI := [["네, 3층 상황실입니다.", "여보세요, 3층 상황실이에요."], ["네, 1층 가게입니다.", "여보세요, 1층 가게예요."], ["네, 2층 홀입니다.", "여보세요, 2층 홀이에요."],
	["네, 지하 창고입니다.", "여보세요, 지하 창고예요."], ["네, EPS실입니다.", "여보세요, EPS실이에요."]]
const OK := [["네, 카메라로 보고 있는데 이상 없어요.", "화면 전부 확인했어요. 조용해요.", "네, 방금 한 바퀴 돌려 봤는데 괜찮아요."],
	["네, 조용하고 이상 없어요.", "네, 기계도 다 잘 돌아가고 있어요.", "네, 바닥도 깨끗하고 문제없어요."],
	["네, 2층도 이상 없어요.", "네, 놀이방 기계도 모두 괜찮아요.", "네, 여기는 아주 평화로워요."],
	["네, 창고도 이상 없어요.", "네, 상자도 그대로 잘 있어요.", "네, 조금 서늘하지만 괜찮아요."],
	["네, 전기 설비 모두 정상이에요.", "네, 전압도 안정적이에요.", "네, 소방 밸브도 이상 없어요."]]
const DOING := [["카메라 화면을 하나씩 돌려 보고 있어요.", "순찰 일지를 쓰고 있었어요.", "커피 한 잔 타서 자리에 앉은 참이에요.", "녹화된 화면을 정리하고 있어요."],
	["동전 교환기에 동전을 채우고 있어요.", "뽑기 기계 유리를 닦고 있어요.", "떨어진 인형을 다시 세워 놓고 있어요.", "바닥을 쓸고 있었어요."],
	["쉼터 자판기를 채우고 있어요.", "놀이방 의자를 제자리에 놓고 있어요.", "사진 부스를 닦고 있어요.", "창밖을 잠깐 보고 있었어요."],
	["인형 상자를 정리하고 있어요.", "새로 온 상자에 이름표를 붙이고 있어요.", "선반 먼지를 털고 있어요.", "상자 수를 세고 있었어요. 어디까지 셌더라."],
	["차단기를 하나씩 점검하고 있어요.", "계량기 숫자를 적고 있어요.", "전선 정리를 하고 있어요.", "소화전 안을 점검하고 있었어요."]]
const ACK := ["네, 확인했어요. 고마워요.", "네, 알겠어요. 다행이네요.", "네, 그렇게 적어 둘게요."]
const COME := ["네, 지금 바로 갈게요.", "네, 하던 것만 마치고 바로 갈게요.", "알겠어요. 조금만 기다려 주세요."]
const BYE := ["네, 수고하세요.", "네, 고생하세요. 또 전화 주세요.", "네, 들어가세요."]
const FIRE := "지금 화재 경보가 울리고 있어요. 어서 확인해 주세요!"
const BLIND := "여기서는 밖이 안 보여요. 1층에 물어봐 주세요."
const SKY := {"clear": ["밖은 맑아요. 걷기 좋은 날씨예요.", "구름 한 점 없이 맑아요."], "few": ["구름이 조금 있지만 맑은 편이에요.", "구름 사이로 하늘이 잘 보여요."],
	"cloudy": ["하늘이 잔뜩 흐려요.", "구름이 하늘을 다 덮었어요."], "wind": ["바람이 꽤 세게 불어요. 낙엽이 날려요.", "간판이 흔들릴 만큼 바람이 세요."],
	"fog": ["안개가 껴서 골목 끝이 잘 안 보여요.", "안개가 자욱해요. 천천히 다니세요."], "dust": ["황사가 심해요. 나갈 때 마스크 쓰세요.", "하늘이 누렇게 보여요. 황사예요."],
	"drizzle": ["이슬비가 조금씩 내려요.", "가랑비가 내려요. 모자만 써도 될 것 같아요."], "rain": ["비가 와요. 우산 챙기세요.", "빗소리 들리시죠? 꽤 많이 와요."],
	"storm": ["천둥 번개가 쳐요. 밖에 나가지 마세요.", "방금 번개가 쳤어요. 안에 계세요."], "sleet": ["진눈깨비가 내려요. 길이 질척거려요.", "비랑 눈이 섞여서 내려요."],
	"snow": ["눈이 와요. 길이 하얘졌어요.", "눈이 소복소복 쌓이고 있어요."], "blizzard": ["눈보라가 쳐요. 앞이 잘 안 보여요.", "눈보라 때문에 골목이 하얗게만 보여요."]}
## 부탁에 하는 대답 (상황실 0, EPS실 4)
const RQ := {"rq": "네, 말씀하세요.", "acq": "네, 어떻게 해 드릴까요?", "pwfix": "차단기가 내려가 있네요. 지금 올려 드릴게요.", "pwok": "차단기는 모두 올라가 있어요. 전기는 정상이에요.",
	"on": "네, 에어컨을 켜 드릴게요.", "off": "네, 에어컨을 꺼 드릴게요.", "cool": "네, 온도를 내려 드릴게요.", "warm": "네, 온도를 올려 드릴게요.", "mode": "네, 운전 모드를 바꿔 드릴게요.",
	"fan": "네, 바람 세기를 바꿔 드릴게요.", "lim": "지금이 끝이에요. 더는 안 돼요.", "was": "에어컨이 꺼져 있네요. 켜고 맞춰 드릴게요.", "brk": "에어컨 차단기가 내려가 있네요. 올리고 켜 드릴게요.",
	"von": "네, 환풍기를 켜 드릴게요.", "voff": "네, 환풍기를 꺼 드릴게요.", "set": "네, 말씀하신 온도로 맞춰 드릴게요."}
## 적은 말에 하는 대답 (누구나)
const CHAT := {"huh": "잘 못 들었어요. 한 번만 다시 말씀해 주시겠어요?", "huh_b": "음, 무슨 말씀인지 잘 모르겠어요. 조금 쉽게 말해 주세요.", "thx": "별말씀을요. 언제든 전화 주세요.",
	"hello": "네, 안녕하세요. 무슨 일이세요?", "meal": "네, 맛있게 먹었어요. 식사하셨어요?", "tired": "조금 피곤하지만 괜찮아요. 걱정해 줘서 고마워요.", "joke": "농담도 잘하시네요. 덕분에 웃었어요.",
	"bored": "저도 심심했는데 전화 잘하셨어요.", "tip": "집게를 인형 한가운데보다 조금 앞에 맞춰 보세요.", "coin": "코인은 1층 동전 교환기에서 받을 수 있어요.", "food": "밖에 포장마차와 골목 슈퍼가 있어요. 뭐라도 드세요.",
	"memo": "네, 메모에 적어 드릴게요.", "hurt": "많이 다치셨어요? 구급상자를 들고 바로 갈게요.", "lost": "분실물은 1층 카운터에서 보관하고 있어요.", "scared": "무서워하지 마세요. 전화 끊지 않고 있을게요.",
	"rude": "고운 말로 부탁드려요.", "no": "네, 알겠어요. 괜찮아요.", "love": "저도 통화해서 즐거웠어요.", "lit": "전기가 다시 들어왔어요. 고마워요!"}
const REF := "그건 상황실이나 EPS실에서 할 수 있어요. 그쪽으로 전화해 주세요."
const AF := {"oops": "다행이에요. 경보는 제가 끌게요.", "real": "바로 119에 신고할게요. 어서 밖으로 나가세요!", "drill": "네, 훈련이군요. 안내에 따라 천천히 움직여 주세요.", "look": "네, 확인하면 다시 알려 주세요. 조심하세요."}
## 화재 경보 때: 누른 곳의 전화로 (0 1층, 1 2층, 2 상황실에서 눌렀을 때 1층이, 3 지하, 4 EPS실)
const ALARM := ["상황실입니다. 방금 1층 발신기가 눌렸어요. 무슨 일이에요?", "상황실입니다. 방금 2층 발신기가 눌렸어요. 무슨 일이에요?", "1층입니다. 상황실 발신기가 눌렸다고 나와요. 무슨 일이에요?",
	"상황실입니다. 방금 지하 창고 발신기가 눌렸어요. 무슨 일이에요?", "상황실입니다. 방금 EPS실 발신기가 눌렸어요. 무슨 일이에요?"]
## 전기가 나갔을 때 (거는 곳)
const OUT := ["상황실입니다. 건물 전기가 꺼져 있어요. 차단기를 확인해 주시겠어요?", "1층인데요, 전기가 꺼져 있어요. 차단기를 올려 주시겠어요?", "2층인데요, 여기 전기가 꺼져 있어요. 차단기를 올려 주시겠어요?",
	"지하 창고예요. 전기가 꺼져서 아무것도 안 보여요. 차단기를 올려 주시겠어요?", "EPS실입니다. 그쪽 전기가 꺼져 있네요. 차단기를 올려 드릴까요?"]
## 어느 차단기가 내려가면 누가 거는지
const OUT_FROM := [0, 1, 1, 1, 2, 2, 0, 0, 3, 3, 0]
## 1.17.0: 같은 일에 하는 다른 말들 (녹음은 원래 것 다음에 _b, _c, _d). 화재 경보가 울리는 동안 하는 말도 따로 있다.
const FIRE_V := ["경보 소리 들리시죠? 저도 지금 확인하고 있어요.", "네, 여기도 경보가 울려요. 일단 밖으로 나가세요!", "사이렌이 계속 울려요. 불이 난 곳이 보이나요?"]
const FDO := [["카메라로 불이 난 곳을 찾고 있어요.", "119에 전화할 준비를 하고 있어요."], ["손님들을 밖으로 안내하고 있어요.", "출입문을 활짝 열어 두었어요."],
	["이 층 사람들을 계단으로 내려보내고 있어요.", "놀이방에 남은 사람이 없는지 보고 있어요."], ["소화기를 챙기고 있어요.", "상자를 치워서 나가는 길을 만들고 있어요."],
	["소방 밸브를 확인하고 있어요.", "전기를 내려야 하는지 살피고 있어요."]]
const FCOME := ["네, 소화기를 들고 바로 갈게요!", "지금 가고 있어요. 먼저 대피하세요!"]
const FBYE := ["네, 조심하세요. 밖에서 만나요!", "네, 어서 나가세요!"]
const FACK := ["경보가 울리는데 정말 괜찮아요? 한 번만 더 확인해 주세요.", "알겠어요. 그래도 경보가 꺼질 때까지는 조심하세요."]
const AF2 := {"oops": ["휴, 놀랐어요. 경보는 제가 끌게요.", "괜찮아요, 그럴 수 있어요. 지금 끌게요."], "real": ["알겠어요! 119에 신고했어요. 계단으로 대피하세요!", "불길이 크면 바로 나가세요. 119에 신고할게요!"],
	"drill": ["훈련이었군요. 기록해 둘게요.", "네, 다 같이 침착하게 움직여 볼게요."], "look": ["네, 저도 같이 보고 있을게요.", "알겠어요. 위험하면 바로 나오세요."]}
const AL2 := [["상황실이에요. 1층에서 화재 신호가 들어왔어요. 괜찮으세요?", "1층 경보가 떴어요. 불이 난 건가요?"], ["상황실이에요. 2층에서 화재 신호가 들어왔어요. 괜찮으세요?", "2층 경보가 떴어요. 불이 난 건가요?"],
	["1층이에요. 경보가 울려서 손님들이 놀랐어요. 무슨 일이에요?", "1층입니다. 위에서 경보가 울려요. 상황실은 괜찮아요?"], ["상황실이에요. 지하 창고에서 화재 신호가 들어왔어요. 괜찮으세요?", "지하 창고 경보가 떴어요. 불이 난 건가요?"],
	["상황실이에요. EPS실에서 화재 신호가 들어왔어요. 괜찮으세요?", "EPS실 경보가 떴어요. 불이 난 건가요?"]]
## 1.17.0: 더 많은 이야기 (tel_c_<이름>_<곳>)
const CHAT2 := {"name": "저는 여기서 일하는 사람이에요. 편하게 불러 주세요.", "sorry": "괜찮아요. 신경 쓰지 마세요.", "praise": "칭찬 고마워요. 더 열심히 할게요.",
	"congrats": "정말 축하할 일이네요. 좋은 하루 되세요.", "night": "네, 푹 쉬세요. 좋은 꿈 꾸세요.", "morning": "좋은 아침이에요. 오늘도 힘내요.",
	"sad": "많이 속상하셨겠어요. 맛있는 거 드시고 힘내세요.", "angry": "화 푸세요. 잠깐 바람이라도 쐬고 오세요.", "busy": "조금 바쁘지만 이야기할 시간은 있어요.",
	"off": "교대 시간까지 조금 남았어요. 끝나면 바로 쉬려고요.", "guest": "지금은 손님이 많지 않아서 한가해요.", "wc": "화장실은 층마다 있어요. 입구 화면에서 빈자리를 볼 수 있어요.",
	"open": "가게는 하루 종일 열려 있어요. 언제든 오세요.", "price": "필요한 코인은 기계 앞에 적혀 있어요.", "fav": "저는 고양이 인형이 제일 좋아요. 어떤 걸 좋아하세요?",
	"why": "글쎄요, 저도 이유가 궁금하네요.", "really": "네, 정말이에요.", "ext": "상황실은 001, 1층은 002, 2층은 003번이에요.", "limited": "한정 인형은 2층에서 볼 수 있어요. 때마다 바뀌어요.",
	"key": "문이 잠겨 있으면 도감을 더 채워 보세요. 열쇠를 받을 수 있어요.", "hobby": "쉬는 날에는 영화 보는 걸 좋아해요.", "music": "저는 조용한 노래를 좋아해요. 틀어 놓으면 일이 잘돼요.",
	"wait": "네, 천천히 하세요. 기다리고 있을게요.", "eng": "네, 영어로 말씀하셔도 괜찮아요.", "huh_c": "죄송해요, 소리가 끊겨서 잘 못 들었어요.", "aha": "아, 그렇군요. 더 말씀해 주세요.",
	"aha_b": "네, 듣고 있어요. 계속 말씀하세요.", "q": "음, 그건 저도 잘 모르겠네요. 알아보고 알려 드릴게요.", "q_b": "좋은 질문인데요, 저도 확인해 봐야겠어요."}
## 화장실 비상벨에 상황실이 건 전화
const BELL := {"ask": ["상황실입니다. 화장실 비상벨이 눌렸어요. 괜찮으세요?", "상황실이에요. 화장실에서 비상벨이 울렸어요. 무슨 일 있으세요?"], "ok": ["다행이에요. 비상벨은 제가 끌게요."],
	"help": ["지금 바로 갈게요. 그대로 계세요."], "paper": ["네, 휴지와 비누를 채워 둘게요."]}
## 화장실 전화로 걸려 온 부탁의 끝인사 (tel_wc_ack_0 남자, _1 여자)
const WC_ACK := "고마워요. 그럼 부탁드릴게요."
const WC_NO := "알겠어요. 나중에 꼭 부탁드려요."
## 걸려 오는 전화: [받는 곳들, 거는 곳, 녹음, 말, 부탁]
const CALLS := [
	[[1, 2, 3, 4], 0, "tel_call_0", "상황실입니다. 그쪽은 이상 없나요?", []],
	[[0], 1, "tel_call_1", "1층입니다. 지금 손님이 없어서 조용하네요. 위에는 어때요?", []],
	[[0, 4], 1, "tel_in_0", "1층인데요, 가게 안이 조금 더워요. 에어컨 온도를 내려 주시겠어요?", ["cool", 0]],
	[[0, 4], 1, "tel_in_1", "1층입니다. 손님들이 조금 춥다고 하세요. 온도를 올려 주시겠어요?", ["warm", 0]],
	[[0], 1, "tel_in_2", "1층입니다. 지금 밖에 날씨가 어떤지 봐 주시겠어요?", ["sky"]],
	[[0, 4], 1, "tel_in_3", "1층입니다. 떡볶이 냄새가 가게까지 들어와요. 환풍기를 세게 돌려 주시겠어요?", ["vent", 0, 2]],
	[[0, 4], 2, "tel_in_4", "2층입니다. 놀이방이 더워요. 2층 에어컨을 켜 주시겠어요?", ["on", 1]],
	[[0, 4], 2, "tel_in_5", "2층인데요, 이제 아무도 없어요. 에어컨은 꺼 주셔도 돼요.", ["off", 1]],
	[[0], 2, "tel_in_6", "2층입니다. 자판기를 다 채웠어요. 이제 1층으로 내려갈게요.", []],
	[[0, 4], 3, "tel_in_7", "지하 창고입니다. 먼지가 많아요. 환풍기를 세게 돌려 주시겠어요?", ["vent", 3, 2]],
	[[0], 3, "tel_in_8", "지하 창고입니다. 새 인형 상자가 들어왔어요. 정리하고 다시 연락할게요.", []],
	[[0], 4, "tel_in_9", "EPS실입니다. 차단기 점검을 마쳤어요. 모두 정상이에요.", []],
	[[0], 4, "tel_in_10", "EPS실입니다. 전압이 잠깐 흔들렸어요. 카메라 화면은 잘 나오나요?", ["say", "네, 화면은 모두 잘 나와요"]],
	[[4], 0, "tel_in_11", "상황실입니다. 화면이 잠깐 깜빡였어요. 내려간 차단기가 있는지 봐 주시겠어요?", ["power"]],
	[[4], 0, "tel_in_12", "상황실입니다. 계량기 숫자 좀 읽어 주시겠어요?", ["meter"]],
	[[0, 4], 1, "tel_in_13", "1층입니다. 조명이 조금 어두운 것 같아요. 전기는 괜찮은가요?", ["power"]],
	[[4], 2, "tel_in_14", "2층입니다. 에어컨이 안 켜져요. 차단기를 확인하고 켜 주시겠어요?", ["on", 1]],
	[[0, 4], 3, "tel_in_15", "지하 창고입니다. 환풍기가 안 도는 것 같아요. 켜 주시겠어요?", ["vent", 3, 1]],
	[[0, 4], 3, "tel_in_16", "지하 창고입니다. 소화전 앞을 치워 뒀어요. 나중에 한 번 봐 주세요.", []],
	[[0], 6, "tel_in_17", "2층 화장실인데요, 휴지가 떨어졌어요. 채워 주시겠어요?", ["wc", 1, "paper", 0]],
	[[0], 5, "tel_in_18", "1층 화장실이에요. 물비누가 안 나와요. 채워 주시겠어요?", ["wc", 0, "soap", 1]],
	[[0], 8, "tel_in_19", "지하 화장실인데요, 냄새가 조금 나요. 환풍기를 세게 돌려 주시겠어요?", ["wc", 3, "fan", 0]],
]

## Tel, or the radio's stand-in for it (RadioTalk): other, me, fl, log, out_calls, answer()
var t
## 1.17.0: 상황실에서 받는 사람이 여자 쪽(운영진 토끼)이면 f_ 녹음
var fem := false
## main · rq (부탁) · ac (zone) · vent · fire · out
var menu := "main"
var zone := 0
var ask: Array = []
var _last := {}
var _recent: Array = []
var _rng := RandomNumberGenerator.new()


func _init(tel) -> void:
	t = tel
	_rng.randomize()


func _hv() -> Hvac:
	return t.fl.hvac


func _eps() -> EpsRoom:
	return t.fl.eps


## 상황실과 EPS실만 설비를 만질 수 있다.
func can() -> bool:
	return t.other == 0 or t.other == 4


## 지금 거는 곳이 어디에 있는지 (Hvac 구역): 0 1층, 1 2층, 2 3층, 3 지하
func _here() -> int:
	return [2, 0, 1, 3, 3, 0, 1, 2, 3][clampi(int(t.me), 0, 8)]


## 화재 경보가 울리는 동안인지
func _fire_on() -> bool:
	return t.fl.fire.ringing or t.fl.eps.alarm_btn


func begin(m := "main", a: Array = []) -> void:
	menu = m
	ask = a
	if not a.is_empty() and str(a[0]) == "wc":
		menu = "wc"
		_wc_voice = int(a[3])


# --- 대답 고르기 -------------------------------------------------------------------------------------

## One of several ways to say it, never the one said last. → [clip, words]
func vary(base: String, words: Array) -> Array:
	var i := _rng.randi_range(0, words.size() - 1)
	if words.size() > 1 and int(_last.get(base, -1)) == i:
		i = (i + 1 + _rng.randi_range(0, words.size() - 2)) % words.size()
	_last[base] = i
	return [base + str(SFX[i]), words[i]]


func hi(k: int) -> Array:
	if k >= Tel.UP + 2:
		return ["", ["네, 대강당 무대 뒤입니다.", "네, 소강당 무대 뒤입니다.", "네, 문화회관 안내 데스크입니다.", "네, 부조종실입니다."][clampi(k - Tel.UP - 2, 0, 3)]]
	return vary("tel_hi_%d" % k, HI[k])


func _chat(nm: String) -> void:
	t.answer("tel_c_%s_%d" % [nm, t.other], CHAT[nm] if CHAT.has(nm) else CHAT2[nm])


func _rq(nm: String, job := Callable()) -> void:
	t.answer("tel_rq_%s_%d" % [nm, t.other], RQ[nm], false, job)


func _ack(job := Callable()) -> void:
	var v := vary("tel_ack_%d" % t.other, ACK)
	t.answer(v[0], v[1], false, job)


## The six old lines.
func line(i: int) -> void:
	if t.other >= Tel.UP + 2:
		t.answer("", _hall_line(clampi(t.other - Tel.UP - 2, 0, 3), i), i == 5)
		return
	var k := clampi(int(t.other), 0, 4)
	var v: Array = []
	var fire := _fire_on()
	match i:
		0:
			v = vary("tel_fire_%d" % k, [FIRE] + FIRE_V) if fire else vary("tel_ok_%d" % k, OK[k])
		1:
			v = vary("tel_fack_%d" % k, FACK) if fire else vary("tel_ack_%d" % k, ACK)
		2:
			v = vary("tel_fdo_%d" % k, FDO[k]) if fire else vary("tel_do_%d" % k, DOING[k])
		3:
			var w: String = t.fl.weather if SKY.has(t.fl.weather) else "clear"
			v = vary("tel_wx_%s_%d" % [w, k], SKY[w]) if k <= 1 else ["tel_blind_%d" % k, BLIND]
		4:
			v = vary("tel_fcome_%d" % k, FCOME) if fire else vary("tel_come_%d" % k, COME)
			if k == 0 and t.has_method("come"):
				t.come()
		5:
			v = vary("tel_fbye_%d" % k, FBYE) if fire else vary("tel_bye_%d" % k, BYE)
	t.answer(v[0], v[1], i == 5)


## 1.27.2: 문화회관 네 곳 (대강당 무대 뒤 · 소강당 무대 뒤 · 안내 데스크 · 부조종실)의 대답. 지금 공연과 오늘 일정을 본다
func _hall_line(p: int, i: int) -> String:
	var au = t.fl.aud
	var h := 1 if p == 1 else 0
	var s: Dictionary = au.shows.H[h].show if au != null and au.shows != null else {}
	var nm := Show.title_of(s) if not s.is_empty() else ""
	match i:
		0:
			if nm != "":
				return ["무대는 이상 없어요. 지금 %s 순서예요.", "소강당은 이상 없어요. 지금 %s 순서예요.", "로비는 이상 없어요. 대강당은 지금 %s 순서예요.", "화면도 소리도 모두 정상이에요. 지금 %s 순서예요."][p] % nm
			return ["네, 무대와 막 모두 이상 없어요.", "네, 소강당은 조용해요. 이상 없어요.", "네, 로비는 이상 없어요.", "네, 카메라 %d대 모두 정상이에요." % (au.cams.size() if au != null else 0)][p]
		1:
			return ["네, 무대 감독님께도 전할게요.", "네, 확인했어요.", "네, 근무 일지에 적어 둘게요.", "네, 인터컴으로 모두에게 알릴게요."][p]
		2:
			if nm != "":
				return ["막 옆에서 %s 진행을 보고 있어요.", "%s 순서를 챙기고 있어요.", "%s 표를 확인하고 있어요.", "%s 화면을 고르고 있어요."][p] % nm
			return ["무대 바닥 표시 테이프를 살펴보고 있어요.", "의자 줄을 맞추고 있어요.", "분실물 목록을 정리하고 있어요.", "카메라 앵글을 하나씩 맞춰 보고 있어요."][p]
		3:
			if p == 2 and SKY.has(t.fl.weather):
				return str(vary("hall_sky", SKY[t.fl.weather])[1])
			return ["무대 뒤에는 창문이 없어요. 안내 데스크에 물어봐 주세요.", "여기서는 밖이 안 보여요. 안내 데스크에 물어봐 주세요.", "문이 닫혀 있어서 밖이 잘 안 보여요.", "외부 카메라로 보니 바닥이 젖어 있어요." if t.fl.weather in ["rain", "drizzle", "storm"] else "외부 카메라로 보니 골목이 잘 보여요."][p]
		4:
			return "지금은 자리를 비울 수 없어요. 상황실에 전해 둘게요."
	return ["네, 수고하세요.", "네, 들어가세요.", "네, 좋은 하루 보내세요.", "네, 수고하세요."][p]


## 받침에 맞는 조사를 붙인다
static func _josa(w: String, a: String, b: String) -> String:
	var u := w.unicode_at(w.length() - 1) if w != "" else 0
	return w + (a if u >= 0xAC00 and u <= 0xD7A3 and (u - 0xAC00) % 28 > 0 else b)


## 오늘 공연: 지금 하는 것, 없으면 다음에 할 것
func _shows_say(s: String) -> String:
	if _has(s, "어디") and not _has(s, "언제|몇시"):
		return "골목의 문화회관에서 해요. 로비에 안내 데스크가 있어요."
	var now := Show.now_min()
	var hall := 1 if _has(s, "소강당|이야기마당|인형극|영화") else (0 if _has(s, "대강당|음악회|연주") else -1)
	var out: Array = []
	for sh: Dictionary in Show.today(Show.weekday()):
		if hall >= 0 and int(sh.hall) != hall:
			continue
		var at := float(sh.at)
		if now >= at and now < at + float(sh.len):
			out.append("지금 %s에서 %s 하고 있어요." % [str(Show.HALL_NAME[int(sh.hall)]), _josa(Show.title_of(sh), "을", "를")])
		elif at > now:
			out.append("%s에 %s에서 %s 있어요." % [Show.hhmm(at), str(Show.HALL_NAME[int(sh.hall)]), _josa(Show.title_of(sh), "이", "가")])
		if out.size() >= 2:
			break
	return " ".join(out) if not out.is_empty() else "오늘 공연은 모두 끝났어요. 내일 또 있어요."


# --- 고를 수 있는 말 ----------------------------------------------------------------------------------

## What you can say now: [말, 더 고를 것이 있는지, 하면 일어나는 일]
func options() -> Array:
	var o: Array = []
	match menu:
		"rq":
			o.append(["전기가 나갔어요. 올려 주세요", false, _power])
			for z in 3:
				o.append(["%s 에어컨" % Hvac.ZN[z], true, _open_ac.bind(z)])
			o.append(["환풍기", true, _open_vent])
			if _eps().alarm_btn:
				o.append(["화재 경보를 꺼 주세요", false, _alarm_off])
			o.append(["아니에요, 괜찮아요", false, _back.bind("main")])
		"ac":
			var d: Dictionary = _hv().info(zone)
			o.append(["에어컨을 꺼 주세요" if bool(d.on) else "에어컨을 켜 주세요", false, _ac.bind("off" if bool(d.on) else "on", 0)])
			o.append(["더워요. 온도를 내려 주세요", false, _ac.bind("cool", 0)])
			o.append(["추워요. 온도를 올려 주세요", false, _ac.bind("warm", 0)])
			for m in [0, 1, 2]:
				if not bool(d.on) or int(d.mode) != m:
					o.append(["%s으로 바꿔 주세요" % Floors.AC_MODES[m], false, _ac.bind("mode", m)])
			o.append(["바람을 약하게 해 주세요" if int(d.fan) >= 2 else "바람을 세게 해 주세요", false, _ac.bind("fan", 0 if int(d.fan) >= 2 else 2)])
			if o.size() < 8:
				o.append(["다른 부탁이 있어요", false, _back.bind("rq")])
		"vent":
			o.append(["환풍기를 모두 세게 돌려 주세요", false, _vent.bind(-1, 2)])
			for k in 4:
				var fast: bool = int(_hv().vent[k]) == 2 and _hv().powered()
				o.append(["%s %s" % [Hvac.VN[k], "약하게" if fast else "세게"], false, _vent.bind(k, 1 if fast else 2)])
			o.append(["모두 꺼 주세요", false, _vent.bind(-1, 0)])
			o.append(["다른 부탁이 있어요", false, _back.bind("rq")])
		"fire":
			o.append(["실수로 눌렀어요", false, _fire.bind("oops")])
			o.append(["진짜 불이 났어요!", false, _fire.bind("real")])
			o.append(["대피 훈련이에요", false, _fire.bind("drill")])
			o.append(["지금 확인하고 있어요", false, _fire.bind("look")])
		"bell":
			o.append(["괜찮아요, 잘못 눌렀어요", false, _bell.bind("ok")])
			o.append(["도와주세요", false, _bell.bind("help")])
			o.append(["휴지가 없어요", false, _bell.bind("paper")])
		"wc":
			o.append([_ask_label(), false, _ask_do])
			o.append(["지금은 어려워요", false, _refuse])
		"out":
			if t.other == 4:
				o.append(["네, 올려 주세요", false, _out_yes])
				o.append(["아니요, 제가 가서 볼게요", false, _refuse])
			else:
				o.append(["네, 지금 올려 드릴게요" if t.me in [0, 4, 9, 10] else "EPS실에 올려 달라고 할게요", false, _out_yes])
				o.append(["조금만 기다려 주세요", false, _refuse])
			o.append(["잠깐 일부러 껐어요", false, _out_meant])
		_:
			if not ask.is_empty():
				o.append([_ask_label(), false, _ask_do])
				if not (ask[0] in ["sky", "meter", "say"]):
					o.append(["지금은 어려워요", false, _refuse])
			for i in Tel.LINES.size():
				if i == 1 and not ask.is_empty():
					continue
				o.append([Tel.LINES[i], false, line.bind(i)])
			if can() and o.size() < 8:
				o.append(["부탁할 게 있어요", true, _open_rq])
	return o


func pick(i: int) -> void:
	var o := options()
	if i < 0 or i >= o.size():
		return
	t.log.append([1, o[i][0]])
	(o[i][2] as Callable).call()


func _open_rq() -> void:
	menu = "rq"
	_rq("rq")


func _open_ac(z: int) -> void:
	menu = "ac"
	zone = z
	_rq("acq")


func _open_vent() -> void:
	menu = "vent"
	_rq("acq")


func _back(m: String) -> void:
	menu = m
	if m == "main":
		_chat("no")
	else:
		_rq("rq")


func _refuse() -> void:
	ask = []
	if menu == "wc":
		t.answer("tel_wc_no_%d" % int(_wc_voice), WC_NO, true)
		return
	menu = "main"
	_chat("no")


var _wc_voice := 0


## 화장실 비상벨 전화: 괜찮다 · 와 달라 · 휴지가 없다
func _bell(how: String) -> void:
	menu = "main"
	var wc: Restroom = t.fl.wc
	var f := clampi(int(t.me) - 5, 0, 3)
	var at: Array = t.get("bell_at") if t.get("bell_at") != null else [-1, -1]
	var job := Callable()
	# 전화로 물어본 그 칸의 벨만 끈다
	var off := func() -> void:
		if int(at[0]) >= 0:
			wc.bell_off(int(at[0]), int(at[1]))
		else:
			wc.bell_off(f * 2)
			wc.bell_off(f * 2 + 1)
	match how:
		"ok":
			job = func() -> String:
				off.call()
				return "비상벨 끔"
		"help":
			if t.has_method("bell_come"):
				t.bell_come(at if int(at[0]) >= 0 else [f * 2 + 1, 0], fem)
			elif t.has_method("come"):
				t.come(Restroom.xf(f) * Vector3(0.7, 0, 0.0))
		"paper":
			job = func() -> String:
				wc.refill(f * 2)
				wc.refill(f * 2 + 1)
				off.call()
				return "%s 화장실 비품을 채웠어요" % Restroom.FLOORS[f]
	t.answer("bell_%s_%s" % [how, "f" if fem else "m"], str(BELL[how][0]), false, job)


# --- 부탁 --------------------------------------------------------------------------------------------

func _power() -> void:
	if _eps().down().is_empty():
		_rq("pwok")
	else:
		_rq("pwfix", _raise)


func _raise() -> String:
	var d := _eps().down()
	_eps().raise()
	if d.size() == 1:
		return "차단기를 올렸어요 · %s" % EpsRoom.CIRCUITS[d[0]]
	return "차단기 %d개를 올렸어요" % d.size() if d.size() > 1 else ""


func _ac_note(z: int) -> String:
	var d: Dictionary = _hv().info(z)
	if not bool(d.on):
		return "%s 에어컨 끔" % Hvac.ZN[z]
	return "%s 에어컨 · %s %d° · 바람 %s" % [Hvac.ZN[z], Floors.AC_MODES[int(d.mode)], int(d.set), Hvac.BLOW[int(d.fan)]]


## what: on · off · cool · warm · mode · fan · set
func _ac(what: String, v: int) -> void:
	var z := zone
	var d: Dictionary = _hv().info(z)
	var nm := what
	if what != "off" and not bool(d.pw):
		nm = "brk"
	elif what in ["cool", "warm", "fan", "set"] and not bool(d.on):
		nm = "was"
	elif (what == "cool" and int(d.set) <= 18 and int(d.mode) == 0) or (what == "warm" and int(d.set) >= 30 and int(d.mode) == 1):
		_rq("lim")
		return
	_rq(nm, _ac_job.bind(z, what, v))


func _ac_job(z: int, what: String, v: int) -> String:
	var h := _hv()
	if what == "off":
		h.ac_do(z, "off")
		return _ac_note(z)
	if not bool(h.info(z).pw):
		_eps().raise([0, maxi(0, Floors.AC_BREAKER[z])])
	h.ac_do(z, "on")
	var d: Dictionary = h.info(z)
	match what:
		"cool":
			# two degrees down, and below what the room is now, or nobody would feel it
			h.ac_do(z, "mode", 0)
			h.ac_do(z, "set", mini(int(d.set) - 2, floori(float(d.room)) - 2))
		"warm":
			h.ac_do(z, "mode", 1)
			h.ac_do(z, "set", maxi(int(d.set) + 2, ceili(float(d.room)) + 2))
		"mode":
			h.ac_do(z, "mode", v)
		"fan":
			h.ac_do(z, "fan", v)
		"set":
			if int(d.mode) > 1:
				h.ac_do(z, "mode", 0 if v < float(d.room) else 1)
			h.ac_do(z, "set", v)
	return _ac_note(z)


func _vent(k: int, s: int) -> void:
	if s > 0 and not _hv().powered():
		_rq("brk", _vent_job.bind(k, s))
	else:
		_rq("von" if s > 0 else "voff", _vent_job.bind(k, s))


func _vent_job(k: int, s: int) -> String:
	if not _hv().powered():
		_eps().raise([0, 10])
	_hv().vent_do(k, s)
	return "%s 환풍기 %s" % ["모든" if k < 0 else str(Hvac.VN[k]), Hvac.SPEED[s]]


func _alarm_job() -> String:
	if _eps().alarm_btn:
		_eps().alarm_press(true)
	return "화재 경보를 껐어요"


func _alarm_off() -> void:
	menu = "main"
	if t.other <= 1:
		t.answer("tel_af_oops_%d" % t.other, AF.oops, false, _alarm_job)
	else:
		_ack(_alarm_job)


# --- 걸려 온 전화 --------------------------------------------------------------------------------------

func _ask_label() -> String:
	match str(ask[0]):
		"cool":
			return "네, 온도를 내려 드릴게요"
		"warm":
			return "네, 온도를 올려 드릴게요"
		"on":
			return "네, 에어컨을 켜 드릴게요"
		"off":
			return "네, 에어컨을 꺼 드릴게요"
		"vent":
			return "네, 세게 돌려 드릴게요" if int(ask[2]) == 2 else "네, 켜 드릴게요"
		"sky":
			return str(SKY.get(t.fl.weather, SKY.clear)[0])
		"power":
			return "내려간 차단기가 있네요. 올릴게요" if not _eps().down().is_empty() else "차단기는 모두 올라가 있어요"
		"meter":
			return "지금 %.1f kWh예요" % _eps().kwh
		"say":
			return str(ask[1])
		"wc":
			return "네, 세게 돌려 드릴게요" if str(ask[2]) == "fan" else "네, 지금 채워 드릴게요"
	return "네, 알겠어요"


func _ask_do() -> void:
	var a := ask
	ask = []
	var job := Callable()
	match str(a[0]):
		"cool", "warm", "on", "off":
			job = _ac_job.bind(int(a[1]), str(a[0]), 0)
		"vent":
			job = _vent_job.bind(int(a[1]), int(a[2]))
		"power":
			if not _eps().down().is_empty():
				job = _raise
		"wc":
			var f := int(a[1])
			var wc: Restroom = t.fl.wc
			if str(a[2]) == "fan":
				wc.set_fan(f * 2, 2)
				wc.set_fan(f * 2 + 1, 2)
				t.log.append([2, "%s 화장실 환풍기 강" % Restroom.FLOORS[f]])
			else:
				wc.refill(f * 2)
				wc.refill(f * 2 + 1)
				t.log.append([2, "%s 화장실 비품을 채웠어요" % Restroom.FLOORS[f]])
			t.answer("tel_wc_ack_%d" % int(a[3]), WC_ACK, true)
			return
	# the thing is done first, then they answer
	if job.is_valid():
		t.log.append([2, job.call()])
	_ack()


func _fire(how: String) -> void:
	menu = "main"
	var job := Callable()
	if how == "oops" and _eps().alarm_btn:
		job = _alarm_job
	var v := vary("tel_af_%s_%d" % [how, clampi(int(t.other), 0, 1)], [AF[how]] + AF2[how])
	t.answer(v[0], v[1], false, job)


func _out_yes() -> void:
	menu = "main"
	if t.other == 4:
		_rq("pwfix", _raise)
		return
	t.log.append([2, _raise()])
	_chat("lit")


func _out_meant() -> void:
	menu = "main"
	t.out_calls = 9
	_chat("no")


## A call for the phone k that makes sense now: an index into CALLS, -1 when there is none.
func next_call(k: int) -> int:
	var fit: Array = []
	for i in CALLS.size():
		var c: Array = CALLS[i]
		if not (k in c[0]) or int(c[1]) == k or i in _recent:
			continue
		if int(c[1]) >= Tel.EXT.size():
			continue
		var a: Array = c[4]
		if not a.is_empty():
			match str(a[0]):
				"on":
					if bool(_hv().info(int(a[1])).on):
						continue
				"off":
					if not bool(_hv().info(int(a[1])).on):
						continue
				"cool":
					if float(_hv().info(0).room) < 21.0:
						continue
				"warm":
					if float(_hv().info(0).room) > 25.0:
						continue
				"vent":
					if _hv()._run(int(a[1])) >= int(a[2]):
						continue
		fit.append(i)
	if fit.is_empty():
		_recent.clear()
		return -1
	var r: int = fit[_rng.randi_range(0, fit.size() - 1)]
	_recent.append(r)
	if _recent.size() > 5:
		_recent.pop_front()
	return r


# --- 적은 말 알아듣기 ------------------------------------------------------------------------------------

static func _has(s: String, words: String) -> bool:
	for w in words.split("|"):
		if w in s:
			return true
	return false


static func flat(s: String) -> String:
	var o := ""
	for c in s.to_lower():
		if not (c in " .,!~?'\"·…-:;()[]"):
			o += c
	return o


## A temperature in the words: 24도, 이십사 도. 0: none.
static func degrees(s: String) -> int:
	var m := RegEx.create_from_string("(\\d{2})도").search(s)
	if m != null:
		return int(m.get_string(1))
	var tens := {"삼십": 30, "서른": 30, "이십": 20, "스물": 20, "십": 10}
	var ones := ["", "일", "이", "삼", "사", "오", "육", "칠", "팔", "구"]
	for tn in tens:
		for i in range(9, -1, -1):
			if str(tn) + str(ones[i]) + "도" in s:
				return int(tens[tn]) + i
	return 0


## 0 1층, 1 2층, 2 3층, 3 지하, -1 전체, -2 말하지 않음
static func place(s: String) -> int:
	if _has(s, "전체|모든|모두|전부|건물|다꺼|다켜|다돌"):
		return -1
	if _has(s, "1층|일층|매장|가게|아래층"):
		return 0
	if _has(s, "2층|이층|놀이방|쉼터"):
		return 1
	if _has(s, "3층|삼층|상황실"):
		return 2
	if _has(s, "지하|창고|eps"):
		return 3
	return -2


## Somebody wrote a line of their own: find what it is about and answer it.
func understand(text: String) -> void:
	# 1.17.0: 영어로 적어도, 한/영 키를 안 바꾸고 쳐도 알아듣는다
	var w := Words.read(text)
	var s: String = w[0]
	var q := "?" in text or _has(s, "나요|까요|인가|뭐예|뭐에|어디|언제|누가|무슨|어떻게")
	if str(w[1]) == "en":
		q = q or _has(" " + text.to_lower(), " what| where| when| how| who| which| do you| are you| can you| is it| is there")
	t.log.append([1, text])
	if str(w[1]) == "?":
		if _reply_to(s):
			return
		_chat(["huh_c", "huh", "huh_b"][_rng.randi_range(0, 2)])
		return
	if _reply_to(s):
		return
	# 하면 안 되는 말: 전화에서는 모두 점잖게 거절한다
	var bad := Chat.bad(text)
	if bad in ["adult", "violent"]:
		t.answer("", Chat.line(bad))
		return
	if bad == "rude" or _has(s, "바보|멍청|닥쳐|시발|씨발|병신|새끼|미친|ㅅㅂ|ㅂㅅ|존나|죽어") or s in ["꺼져", "꺼져라", "시끄러", "시끄러워"]:
		_chat("rude")
		return
	if _has(s, "다쳤|아파|아프|피가나|구급|넘어졌"):
		_chat("hurt")
		return
	if _has(s, "공연|음악회|연주회|인형극|영화제|이야기마당") and (q or _has(s, "일정|시간|몇시|오늘|알려")):
		t.answer("", _shows_say(s))
		return
	# 1.23: 하던 놀이 · 개발자 · 놀이 · 계산 · 남은 날 · 메뉴 · 운세 · MBTI
	var mi := _mind_say(text, true)
	if mi != "":
		t.answer("", mi)
		return
	if _has(s, "경보|사이렌|발신기|스프링클러|스프링쿨러") and _has(s, "꺼|끄|멈|복구|실수|잘못|시끄"):
		if not _eps().alarm_btn:
			line(0)
		else:
			_alarm_off()
		return
	if _has(s, "불이났|불났|불이야|불이나고|불나고|화재|연기가|119"):
		if _has(s, "훈련|연습") and t.other <= 1:
			_fire("drill")
		else:
			t.answer("tel_af_real_%d" % t.other, AF.real)
		return
	if _has(s, "날씨|비와|비오|비가|눈와|눈오|눈이와|우산|밖은|밖에어때|바깥"):
		line(3)
		return
	if _restroom(s):
		return
	if _things(s):
		return
	if _has(s, "퇴근|교대|언제끝|몇시까지|집에가"):
		_chat("off")
		return
	if _has(s, "몇시|시간|시계|며칠|날짜|요일|계량기|전력|몇키로|몇킬로"):
		_read_out(s)
		return
	# 1.23: 요즘 말 · 마음 · 요즘 화제 · 찾아보기
	mi = _mind_say(text, false)
	if mi != "":
		t.answer("", mi)
		return
	for e in [["fav", "좋아하는|최애|제일좋|가장좋"], ["sorry", "미안|죄송|쏘리|잘못했"], ["praise", "잘했|최고|멋지|멋있|대단|짱|훌륭|천재"],
			["congrats", "축하|생일|합격"], ["night", "잘자|굿나잇|좋은밤|주무세요|자러"], ["morning", "좋은아침|굿모닝|일어났"], ["sad", "슬퍼|슬프|우울|속상|눈물|울고|울었"],
			["angry", "화나|화났|짜증|열받|빡쳐|빡치"], ["guest", "손님|사람많|붐벼|붐비"], ["open", "영업|가게열|언제열어|문닫|몇시에닫|몇시에열"], ["price", "가격|얼마|비싸|비용"],
			["ext", "번호|내선|몇번"], ["limited", "한정"], ["key", "열쇠|잠겼|잠겨|안열려|안열리"], ["hobby", "취미|쉬는날|주말"], ["music", "노래|음악"],
			["wait", "잠깐|잠시만|기다려|기다리"], ["eng", "영어|english"], ["name", "이름|성함"], ["busy", "바빠|바쁘|바쁜"]]:
		if _has(s, e[1]):
			_chat(e[0])
			return
	for e in [["scared", "무서|무섭|귀신|떨려"], ["lost", "분실|잃어|잃었|두고왔|놓고왔|놓고간"], ["meal", "밥먹었|밥은|식사|점심|저녁먹|아침먹|밥드"], ["food", "배고|배가고|먹을|간식|떡볶이|어묵|라면|목말|음료|마실"],
			["tip", "어떻게뽑|안뽑|못뽑|뽑는|뽑기|집게|요령|잡는법|팁|비결|인형"], ["coin", "코인|동전|돈이"], ["thx", "고마|감사|땡큐|고맙"], ["tired", "피곤|힘들|졸려|졸리|쉬어"], ["bored", "심심|놀아|지루"],
			["love", "좋아해|좋아요|사랑|보고싶|재밌|재미있|즐거|친구"], ["joke", "ㅋㅋ|ㅎㅎ|하하|농담|개그|웃"]]:
		if _has(s, e[1]):
			_chat(e[0])
			return
	if _has(s, "뭐해|뭐하|뭘하|무엇을|모해"):
		line(2)
	elif _has(s, "누구|어디예요|어디세요|거기어디"):
		var h := hi(t.other)
		t.answer(h[0], h[1])
	elif _has(s, "와주|와줘|와봐|이리와|올라와|내려와|여기로|도와"):
		line(4)
	elif _has(s, "수고|끊을|끊어|바이|들어가|나중에|다음에|안녕히|잘있어"):
		line(5)
	elif _has(s, "부탁|해줄수|해주실"):
		if can():
			_open_rq()
		else:
			t.answer("tel_c_ref_%d" % t.other, REF)
	elif _has(s, "안녕|여보세요|하이|반가|헬로"):
		_chat("hello")
	elif _has(s, "이상|괜찮|별일|문제|어때|잘지내|잘있"):
		line(0 if q or _has(s, "어때|잘") else 1)
	elif _has(s, "아니|됐어|아냐|취소"):
		_chat("no")
	elif _has(s, "네|응|예|알겠|확인|그래|좋아|오케이|ok"):
		line(1)
	elif _has(s, "왜"):
		_chat("why")
	elif _has(s, "진짜|정말|레알|참말"):
		_chat("really")
	elif Chat.has(Chat.kind(text)) and not (Chat.kind(text) in ["ac", "light", "paper"]):
		t.answer("", Chat.line(Chat.kind(text)))
	elif s.length() < 4 or _jamo(s):
		_chat("huh" if _rng.randf() < 0.5 else "huh_b")
	elif q:
		_chat("q" if _rng.randf() < 0.5 else "q_b")
	else:
		_chat("aha" if _rng.randf() < 0.5 else "aha_b")


## 1.23: Mind에게 묻는다. early면 게임 안의 일보다 먼저 볼 것만. 찾아본 대답은 나중에 같은 사람이 전한다.
func _mind_say(text: String, early: bool) -> String:
	var cr: Crew = t.main.get("crew")
	if cr == null:
		return ""
	var k := 1 if fem else 0
	var via := "radio" if t is RadioTalk else "tel"
	if early:
		return cr.mind().first(k, text, via)
	var who = t
	return cr.mind().late(k, text, via, func(x: String) -> void:
		if who is Tel and str(who.st) == "off":
			return
		who.answer("", x))


## 자모만 늘어놓은 말 (ㅁㄴㅇㄹ)
static func _jamo(s: String) -> bool:
	var n := 0
	for ch in s:
		var u := ch.unicode_at(0)
		if u >= 0x3131 and u <= 0x318E:
			n += 1
	return n * 2 >= s.length()


## 화장실 이야기: 비품이 없다 · 냄새가 난다 · 어디 있냐
func _restroom(s: String) -> bool:
	var stuff := _has(s, "휴지|비누|타월|두루마리|화장지")
	if not (stuff or "화장실" in s):
		return false
	var air := _has(s, "냄새|환풍|환기|공기|답답")
	if not (stuff or air or _has(s, "없어|떨어|모자|채워")):
		_chat("wc")
		return true
	if not can():
		t.answer("tel_c_ref_%d" % t.other, REF)
		return true
	var f := place(s)
	if f < 0:
		f = _here()
	var wc: Restroom = t.fl.wc
	if air and not stuff:
		var job := func() -> String:
			wc.set_fan(f * 2, 2)
			wc.set_fan(f * 2 + 1, 2)
			return "%s 화장실 환풍기 강" % Restroom.FLOORS[f]
		_ack(job)
		return true
	var job2 := func() -> String:
		wc.refill(f * 2)
		wc.refill(f * 2 + 1)
		return "%s 화장실 비품을 채웠어요" % Restroom.FLOORS[f]
	if t.other == 0:
		t.answer("bell_paper_%s" % ("f" if fem else "m"), str(BELL.paper[0]), false, job2)
	else:
		_ack(job2)
	return true


## An answer to what they called for: true when the words were one.
func _reply_to(s: String) -> bool:
	if menu == "wc":
		if _has(s, "안돼|안되|어려|못해|나중|싫|바빠|아니"):
			_refuse()
		else:
			_ask_do()
		return true
	if menu == "bell":
		for e in [["help", "도와|와주|와줘|아파|다쳤|갇혔|살려|못나가|문이안"], ["paper", "휴지|비누|타월|없어|떨어졌"], ["ok", "괜찮|실수|잘못|아니|장난|모르고"]]:
			if _has(s, e[1]):
				_bell(e[0])
				return true
		return false
	if menu == "fire":
		for e in [["oops", "실수|잘못|장난|아무일"], ["drill", "훈련|연습"], ["look", "확인|보고있|가볼|모르"], ["real", "불|연기|진짜|타고"]]:
			if _has(s, e[1]):
				_fire(e[0])
				return true
	elif menu == "out":
		if _has(s, "일부러|제가껐|내가껐"):
			_out_meant()
			return true
		if _has(s, "올려|올릴|네|응|예|부탁|알겠|그래|해주"):
			_out_yes()
			return true
		if _has(s, "아니|나중|기다|괜찮"):
			_refuse()
			return true
	elif not ask.is_empty() and menu == "main":
		if _has(s, "안돼|안되|어려|못해|나중|싫|바빠"):
			_refuse()
			return true
		var topic: String = {"cool": "내려|내릴|낮", "warm": "올려|올릴|높", "on": "켜|켤|틀", "off": "꺼|끌|끄", "vent": "돌려|돌릴|켜|켤|세게", "power": "차단기|정상|괜찮|올", "sky": "맑|흐|비|눈|바람|안개|황사",
			"meter": "kwh|킬로", "say": "나와|괜찮|잘"}.get(str(ask[0]), "~")
		if _has(s, topic) or s in ["네", "예", "응", "넵", "넹"] or _has(s, "알겠|그럴게|해드릴|바로할|해줄"):
			_ask_do()
			return true
	return false


## Electricity, air conditioners, fans: true when the words were about them.
func _things(s: String) -> bool:
	var dark := _has(s, "전기|정전|차단기|두꺼비집|불이안|불꺼졌|불이꺼|불켜|불좀|불이나갔|어두|조명|전등|캄캄|깜깜")
	var cond := _has(s, "에어컨|온도|냉방|난방|송풍|제습|더워|더운|덥|추워|추운|춥|시원|따뜻|바람") or degrees(s) >= 10
	var air := _has(s, "환풍|환기|공기|냄새|먼지|답답") and not "에어컨" in s
	if not (dark or cond or air):
		return false
	if not can():
		t.answer("tel_c_ref_%d" % t.other, REF)
		return true
	var z := place(s)
	if dark and not air and not "에어컨" in s:
		menu = "rq"
		_power()
		return true
	if z == -2:
		z = [2, 0, 1, 3, 3][clampi(Tel.role(t.me), 0, 4)]
	# 1.20.0: 골목 가게 세 곳의 에어컨
	var shop := 3 if _has(s, "슈퍼|편의점|마트") else (4 if _has(s, "세탁|빨래") else (5 if _has(s, "분식|포장마차") else -1))
	if cond and not air and shop > 0:
		menu = "ac"
		zone = shop
		_ac_words(s)
	elif air:
		menu = "vent"
		var sp := 1 if _has(s, "약하|약으로|줄여") else (2 if _has(s, "세게|강|최대|냄새|먼지|답답|올려") else 1)
		if _has(s, "꺼|끄|멈|중지") and not _has(s, "꺼져|꺼졌"):
			sp = 0
		elif sp == 1 and z >= 0 and _hv()._run(z) == 1 and not _has(s, "약"):
			sp = 2
		_vent(z, sp)
	elif z == 3:
		# no air conditioner down there: the fan then
		menu = "vent"
		_vent(3, 2)
	elif z == -1:
		_ac_all(s)
	else:
		menu = "ac"
		zone = z
		_ac_words(s)
	return true


## 시각 · 날짜 · 계량기: the number goes on the memo.
func _read_out(s: String) -> void:
	var d := Time.get_datetime_dict_from_system()
	var note := "지금 %02d시 %02d분" % [d.hour, d.minute]
	if _has(s, "계량|전력|킬로|키로"):
		note = "계량기 %.1f kWh" % _eps().kwh
	elif _has(s, "며칠|날짜|요일"):
		note = "오늘은 %d월 %d일 %s요일" % [d.month, d.day, Floors.WEEK[d.weekday]]
	t.answer("tel_c_memo_%d" % t.other, CHAT.memo, false, func() -> String: return note)


func _ac_words(s: String) -> void:
	var n := degrees(s)
	if _has(s, "몇도|온도는|온도가|온도어때") and n == 0 and not _has(s, "내려|올려|낮|높"):
		var note := "%s 지금 %.1f°" % [Hvac.ZN[zone], snappedf(float(_hv().info(zone).room), 0.5)]
		t.answer("tel_c_memo_%d" % t.other, CHAT.memo, false, func() -> String: return note)
	elif n > 0:
		if n < 18 or n > 30:
			_rq("lim")
		else:
			_ac("set", n)
	elif _has(s, "꺼|끄|멈|중지") and not _has(s, "꺼져|꺼졌"):
		_ac("off", 0)
	elif _has(s, "난방|히터"):
		_ac("mode", 1)
	elif "송풍" in s:
		_ac("mode", 2)
	elif _has(s, "제습|습해|꿉꿉"):
		_ac("mode", 3)
	elif "바람" in s:
		_ac("fan", 0 if _has(s, "약|줄|살살") else (3 if "자동" in s else 2))
	elif _has(s, "더워|더운|덥|시원|내려|낮|줄여"):
		_ac("cool", 0)
	elif _has(s, "추워|추운|춥|따뜻|올려|높"):
		_ac("warm", 0)
	elif "냉방" in s:
		_ac("mode", 0)
	elif _has(s, "켜|틀|꺼져|꺼졌|돌려"):
		_ac("on", 0)
	else:
		_rq("acq")


## 건물 전체.
func _ac_all(s: String) -> void:
	menu = "rq"
	var n := degrees(s)
	var what := "on"
	var v := 0
	if _has(s, "꺼|끄|멈") and not _has(s, "꺼져|꺼졌"):
		what = "off"
	elif n >= 18 and n <= 30:
		what = "set"
		v = n
	elif _has(s, "난방|히터"):
		what = "mode"
		v = 1
	elif "송풍" in s:
		what = "mode"
		v = 2
	elif "제습" in s:
		what = "mode"
		v = 3
	elif "냉방" in s:
		what = "mode"
	elif _has(s, "더워|덥|시원|내려|낮"):
		what = "cool"
	elif _has(s, "추워|춥|따뜻|올려|높"):
		what = "warm"
	_rq(what, _all_job.bind(what, v))


func _all_job(what: String, v: int) -> String:
	for z in Hvac.ZN.size():
		_ac_job(z, what, v)
	if what == "off":
		return "에어컨 여섯 곳 모두 끔"
	var d: Dictionary = _hv().info(0)
	return "에어컨 여섯 곳 모두 · %s %d°" % [Floors.AC_MODES[int(d.mode)], int(d.set)]
