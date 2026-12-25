class_name TalkMore
extends RefCounted
## 1.21.1: 운영진과 나누는 구체적인 이야기. 짧은 맞장구(chat.gd)보다 먼저 살펴보고, 할 말이 있으면 그 말을 한다.
##  1) 골목의 지금 일: 코인 · 도감 · 인형과 음식 하나하나 · 가는 길 · 날씨 · 오늘의 할 일 · 기록 · 다른 운영진이 있는 곳
##  2) 운영진마다 다른 이야기: 좋아하는 것, 일, 버릇. 이유를 물으면 이유를 말하고, 되묻는다
##  3) 내 이야기: 시험 · 친구 · 일 · 반려동물 … 되묻고, 그 대답에 맞춰 이어 간다 (talk_topics.gd)
## 알려 준 이름과 좋아하는 것은 게임을 켜 둔 동안만 기억한다 (저장하지 않는다).

const KEEP := 120.0  # 묻고 나서 이만큼은 대답을 기다린다 (초)

## 같이 있을 때 먼저 건네는 말 → [대답을 기다리는 이름, "너는?"에 할 이야기]
const OPEN := [["오늘은 어떤 인형을 뽑으러 오셨어요?", "doll", "doll"], ["밥은 드셨어요?", "meal", "food"], ["오늘 하루는 어떠셨어요?", "mood", "hard"],
	["요즘 재미있게 본 거 있으세요?", "movie", "movie"], ["쉬는 날에는 뭐 하세요?", "hobby", "hobby"], ["혹시 찾는 거 있으세요?", "find", "work"]]

const FLOOR_OF := {"shop": 0, "corridor": 0, "super": 4, "laundry": 4, "street": 4, "bakery": 4, "florist": 4, "noodle": 4, "f2": 1, "f3": 2, "b1": 3, "dev": 3}

## 가는 길: [낱말, 층 (0 1층 · 1 2층 · 2 3층 · 3 지하 · 4 골목 · 9 층마다), 이름, 그 자리]
const ROAD := [
	["엘리베이터|승강기|엘베", 9, "엘리베이터", ""], ["계단", 9, "계단", ""], ["화장실|쉬마려|세면대", 9, "화장실", ""],
	["동전교환|교환기|코인교환", 0, "동전 교환기", "1층 매장 벽에 붙어 있어요. 한 시간마다 코인 선물도 줘요"],
	["진열장|선반|도감어|도감은어|도감이어", 0, "도감 진열장", "1층에 들어오면 왼쪽에 있어요"], ["내방|제방", 0, "내 방", "1층 직원 통로 안쪽에 있어요"],
	["편의점|슈퍼|마트", 4, "골목 슈퍼", "가게를 나가서 왼쪽에 있어요"], ["세탁소|빨래방", 4, "골목 세탁소", "가게를 나가서 오른쪽에 있어요"],
	["포장마차|분식|오뎅집|떡볶이집", 4, "포장마차", "가게 앞 골목 건너편에 있어요"], ["네컷|사진부스|사진찍는", 1, "골목 네컷", "2층 놀이방 안쪽에 있어요"],
	["펀치", 1, "펀치 기계", "2층 놀이방 벽 쪽에 있어요"], ["박자|리듬", 1, "박자 맞추기", "2층 놀이방, 펀치 기계 옆에 있어요"], ["캡슐", 1, "캡슐 뽑기", "2층 놀이방 들어가는 쪽에 있어요"],
	["경품|교환소", 1, "경품 교환소", "2층 놀이방 안쪽에 있어요"], ["놀이방", 1, "놀이방", "2층 홀에서 바로 이어져요"], ["쉼터|소파|쉴곳|쉬는곳", 1, "쉼터", "2층 홀 옆, 자판기와 소파가 있는 곳이에요"],
	["사물함|락커", 1, "사물함 방", "2층 안쪽에 있어요"], ["한정", 1, "한정 기계", "2층 홀에 있는 5번 기계예요"], ["인형뽑기|뽑기기계|뽑기는|뽑기를|뽑기하|뽑기할|뽑는곳|뽑는데", 0, "뽑기 기계", ""], ["자판기", 4, "자판기", "가게 앞에 하나, 2층 쉼터에 하나 있어요"],
	["상황실|관제", 2, "상황실", "3층에 올라오면 바로예요"], ["서버", 2, "서버실", "3층 상황실 홀을 지나 유리문 안이에요"], ["3층반|지도탁자|35층", 2, "3.5층", "3층 홀의 계단으로 올라가면 돼요"],
	["창고", 3, "창고", "지하로 내려오면 바로예요"], ["전기실|eps|차단기", 3, "EPS실", "지하 창고 옆이에요. 운영진만 들어가요"], ["소화전|소화기|비상벨|발신기", 9, "소화전", ""],
	["출구|나가는|밖으로|밖에어떻게", 9, "출구", ""], ["1층|일층|매장", 0, "1층 매장", "뽑기 기계들이 있는 곳이에요"], ["2층|이층", 1, "2층", "한정 기계와 놀이방이 있어요"],
	["3층|삼층", 2, "3층", "상황실과 서버실이 있어요"], ["지하", 3, "지하", "창고와 EPS실이 있어요"], ["골목", 4, "골목", "1층 앞쪽 자동문으로 나가면 돼요"],
]
## 층마다 있는 것: [1층, 2층, 3층, 지하, 골목]에서 물었을 때
const NEAR := {
	"엘리베이터": ["1층 매장 안쪽, 오른쪽 끝에 있어요.", "2층은 홀 끝에 있어요.", "3층은 서버실 쪽 로비에 있어요.", "지하는 창고 벽 쪽에 있어요.", "가게로 들어가서 안쪽 오른쪽 끝이에요."],
	"화장실": ["1층 화장실은 들어와서 왼쪽 벽에 있어요.", "2층 화장실은 홀 끝이에요. 표지판을 따라가세요.", "3층은 상황실 안쪽, 소화전 벽을 따라 끝까지 가면 나와요.", "지하 화장실은 창고 안쪽이에요.", "가게로 들어가서 왼쪽 벽이에요."],
	"출구": ["앞쪽 자동문으로 나가면 골목이에요.", "1층으로 내려가서 앞쪽 자동문으로 나가세요.", "엘리베이터로 1층에 가서 앞쪽 자동문으로 나가세요.", "1층으로 올라가서 앞쪽 자동문으로 나가세요.", "이미 밖이에요, 하하."],
}

## 1.24.2: 운영진이 좋아하는 것 · 요즘 재미있어하는 것을 묻는 말 (무엇을 좋아하는지 콕 집지 않았을 때)
const LIKE_Q := "좋아하는거|좋아하는게|좋아하는것|좋아하는건|(뭐|뭘|무엇|뭐가|무엇을)(제일|가장|젤)?좋아|최애(가|는)?뭐"
const FUN_Q := "(뭐가|뭐|뭘|무슨|어떤거|어떤게)(제일|가장|요즘|젤)?(재밌|재미있|재미나|빠져)|재밌는(거|게)(있|뭐|없)|재미있는(거|게)(있|뭐|없)|요즘(뭐에|무슨거에)?빠진"

## 글을 받아 말할 때 쓰지 않는 낱말
const SKIP := ["오늘", "내일", "어제", "지금", "아까", "나는", "저는", "내가", "제가", "그냥", "진짜", "정말", "너무", "많이", "조금", "그거", "이거", "저거", "그게", "이게", "여기", "거기", "우리", "당신", "운영진", "근데", "그런데", "그리고", "그래서",
	"혹시", "아니", "이제", "다시", "계속", "항상", "매일", "요즘", "사실", "약간", "완전", "제일", "가장", "모두", "전부", "무슨", "어떤", "어디", "언제", "누가", "누구", "무엇", "어떻게", "얼마", "하나", "생각", "때문", "이런", "저런", "그런", "엄청", "별로", "아주", "바로", "일단", "보지", "하지", "가지", "그때", "이번", "저번", "다음", "나도", "저도"]
const NEVER := "자지|보지|좆|성기|고추|야설|콘돔|정액|젖|유두|사정|섹|마약|대마|필로폰|도박|자해|자살|담배|술집|엉덩이|가슴|벗|애무|노출|몸캠|조건"

const GUEST := [
	["어디서왔|어디살|멀리서|동네", ["옆 동네에서 왔어요. 여기 소문이 자자해요.", "버스로 세 정거장이요. 일부러 왔어요."]],
	["뭐뽑|무슨인형|뭐노|뭐하러|왜왔", ["저 안쪽에 있는 거요. 벌써 세 번째 도전이에요.", "동생 선물로 하나 뽑으려고요."]],
	["몇개뽑|많이뽑|뽑았|성공", ["아직 하나요. 그래도 하나가 어디예요!", "오늘은 두 개요. 손이 좀 풀렸어요."]],
	["자주와|단골|몇번", ["일주일에 두 번은 와요. 포장마차도 들르고요.", "처음이에요. 그런데 또 올 것 같아요."]],
	["잘하|고수|비결|팁", ["저도 배우는 중이에요. 옆유리로 보는 게 좋대요.", "천천히 하는 게 답이더라고요."]],
	["재밌|재미", ["네, 떨어질 듯 말 듯할 때가 제일 재밌어요."]],
	["누구랑|혼자", ["친구 기다리는 중이에요.", "혼자요. 혼자 하면 집중이 잘돼요."]],
]

var cr: Crew
var main: Node
var fl: Floors
var you := ""  # 알려 준 이름 (저장하지 않는다)
var likes := {}
var _m := {}  # 사람마다: 하던 이야기
var _open_t := {}


func _init(crew: Crew) -> void:
	cr = crew
	main = crew.main
	fl = crew.fl


static func _has(s: String, p: String) -> bool:
	return Chat._rx(p).search(s) != null


func _josa(w: String, a: String, b: String) -> String:
	return main._josa(w, a, b)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _mem(k: int) -> Dictionary:
	if not _m.has(k):
		_m[k] = {"ask": "", "t": -999.0, "why": "", "more": [], "self": "", "n": 0}
	return _m[k]


## 조금 전에 물어봐서 대답을 기다리는지
func waiting(k: int) -> bool:
	return _m.has(k) and str(_m[k].ask) != "" and _now() - float(_m[k].t) < KEEP


## ask: 기다리는 대답, why: "왜?"에 할 말, more: "더"에 할 말들, about: "너는?"에 할 자기 이야기
func _hold(k: int, ask: String, why := "", more: Array = [], about := "") -> void:
	var m := _mem(k)
	m.ask = ask
	m.t = _now()
	m.why = why
	m.more = more.duplicate()
	m.self = about


# --- 대답 고르기 ------------------------------------------------------------------------------

## k가 할 말. 할 말이 없으면 "" (chat.gd가 짧게 받는다)
func answer(k: int, ch: String, text: String) -> String:
	var w := Words.read(text)
	if str(w[1]) == "?" or ch in Chat.BAD or ch == "fire":
		return ""
	var s: String = w[0]
	var mi := cr.mind().first(k, text, "chat")
	if mi != "":
		return mi
	var asks := Chat.asks(text) or _has(s, "알려|가르쳐|말해줘|궁금")
	var live := _now() - float(_mem(k).t) < KEEP
	if not live:
		_hold(k, "")
	var r := _who_am_i(s, text)
	# 되물은 음식 · 인형의 이름을 말했다
	var ask := str(_mem(k).ask) if live else ""
	if r == "" and not asks and (ask == "you:food" and not _food_in(s).is_empty() or ask == "you:doll" and not _plush_in(s).is_empty()):
		_mem(k).ask = ""
		r = _yours(k, ask.substr(4), s, text)
	if r == "":
		r = facts(k, s, text, asks)
	# 인사나 부탁은 하던 이야기의 대답이 아니다
	if r == "" and live and not (ch in ["thx", "bye", "hi", "sorry", "laugh", "night", "morning", "again", "wait", "help", "stuck", "paper", "light", "ac"]):
		r = _go_on(k, s, text, asks)
	if r != "":
		return r
	if ch == "" and text.length() < 8 and cr.pick_in(text) >= 0:
		return ""  # 이름만 불렀다
	# 1.24.2: "좋아하는 거 뭐야?" "요즘 뭐가 재밌어?"는 운영진 자기 이야기로 (무엇인지 콕 집었으면 아래 ABOUT)
	if not ch.begins_with("me_") and not _about_in(s):
		var key := _like_key(k, ["food", "doll", "hobby", "music", "movie", "color", "season"]) if _has(s, LIKE_Q) else (_like_key(k, ["hobby", "movie"]) if _has(s, FUN_Q) else "")
		for e: Array in TalkTopics.ABOUT:
			if key != "" and str(e[0]) == key:
				return _about(k, e, "" if _has(s, LIKE_Q) else "요즘은 ")
	for e: Array in TalkTopics.ABOUT:
		if _has(s, e[1]) and not (e[0] in ["season", "hobby", "dream"] and not asks and s.length() > 9):
			return _about(k, e)
	for t: Array in TalkTopics.TOPICS:
		if _has(s, t[1]):
			return _topic(k, t, s)
	if ch == "" or ch in ["what", "wow", "laugh", "sad", "tired", "bored", "love", "night"]:
		mi = cr.mind().late(k, text, "chat", cr.later(k))
		if mi != "":
			return mi
	if (ch == "" and s.length() >= 3 or ch == "what" and s.length() >= 6) and not Chat.jamo(text):
		return _echo(k, text, asks)
	if you != "" and ch == "hi":
		return Chat.pick("hi_you", ["%s님, 안녕하세요! 또 오셨네요.", "어, %s님! 반가워요.", "%s님 오셨어요? 오늘도 즐겁게 놀다 가세요."]) % you
	if you != "" and ch == "bye":
		return "네, %s님 조심히 가세요. 또 이야기해요!" % you
	return ""


func _pers(k: int, key: String) -> PackedStringArray:
	if k < 0 or k >= TalkTopics.PERSONA.size() or not (TalkTopics.PERSONA[k] as Dictionary).has(key):
		return PackedStringArray()
	return str(TalkTopics.PERSONA[k][key]).split("|")


func _about(k: int, e: Array, lead := "") -> String:
	var p := _pers(k, e[0])
	if p.is_empty():
		return ""
	var ask := str(e[2])
	_hold(k, ("you:" + str(e[0])) if ask != "" else "", p[1] if p.size() > 1 else "", [], str(e[0]))
	return lead + (p[0] if ask == "" or p[0].length() > 34 else p[0] + " " + ask)


func _about_in(s: String) -> bool:
	for e: Array in TalkTopics.ABOUT:
		if _has(s, e[1]):
			return true
	return false


## 좋아하는 것을 물을 때마다 다른 이야기를 꺼낸다 (그 운영진에게 있는 것만)
func _like_key(k: int, keys: Array) -> String:
	var ok: Array = []
	for x: String in keys:
		if not _pers(k, x).is_empty():
			ok.append(x)
	if ok.is_empty():
		return ""
	var m := _mem(k)
	var i := (int(m.get("li", -1)) + 1) % ok.size()
	m["li"] = i
	return ok[i]


## 짧게 알았다고만 한 말 (ㅇㅋㅇㅋ, 응응, 알겠어)
static func _ack(s: String) -> bool:
	return s.length() <= 8 and _has(s, "^((ㅇㅋ|ㅇㅇ|응|웅|엉|네|넵|넹|예|옙|어|ㅇ|오키|오케이|오케|콜|굿|ㄱㄱ)+(요)?|(알겠|알았)(어|어요|습니다|음|당)?|그래(요)?|좋아(요)?|그러자|ㅇㅋㄷㅋ)$")


func _topic(k: int, t: Array, s: String) -> String:
	# 처음부터 자세히 말했으면 거기에 맞춰 대답한다 ("내일 수학 시험이야")
	var hit := ""
	for a: Array in t[3]:
		if not str(a[0]).begins_with("응|") and _has(s, a[0]):
			hit = a[1]
			break
	_hold(k, "t:" + str(t[0]), "", t[5], t[6])
	return hit if hit != "" else Chat.pick("t_" + str(t[0]), t[2])


func _go_on(k: int, s: String, text: String, asks: bool) -> String:
	var m := _mem(k)
	if str(m.why) != "" and _has(s, "^(근데|그런데)?(왜|이유가|이유는|어째서|무슨이유)"):
		var y := str(m.why)
		m.why = ""
		return y
	if str(m.self) != "" and s.length() < 12 and _has(s, "^(너는|너도|너는요|넌|그쪽|운영진은|운영진님은|당신은|본인은|님은|님도|곰은|토끼는)"):
		var p := _pers(k, str(m.self))
		if not p.is_empty():
			m.why = p[1] if p.size() > 1 else ""
			m.ask = ""
			return p[0]
	if s.length() < 14 and _has(s, "^(더|또|그리고|계속|자세히|그래서|그다음|다른건|다른거|좋은방법|어떻게해|어떻게하면|방법|팁|조언)"):
		if not (m.more as Array).is_empty():
			m.t = _now()
			return str((m.more as Array).pop_front())
		if _has(s, "^(더|또|자세히|다른)"):
			return Chat.pick("no_more_t", ["제가 아는 건 여기까지예요. 다른 것도 물어보세요.", "음, 그 이야기는 다 한 것 같아요. 이번에는 들려주세요."])
	var ask := str(m.ask)
	if ask.begins_with("t:"):
		return _topic_on(k, ask.substr(2), s, asks)
	if ask.begins_with("you:") and not asks:
		for o: Array in TalkTopics.TOPICS:
			if _has(s, o[1]):
				return ""  # 되물은 것 말고 다른 이야기를 꺼냈다
		m.ask = ""
		return _yours(k, ask.substr(4), s, text)
	return ""


## 하던 이야기에 이어진 말
func _topic_on(k: int, id: String, s: String, asks: bool) -> String:
	var m := _mem(k)
	for t: Array in TalkTopics.TOPICS:
		if str(t[0]) != id:
			continue
		if asks and not _has(s, "^(응|네)") or _has(s, "^왜"):
			return ""
		var hit := ""
		var word := ""
		for a: Array in t[3]:
			var q := Chat._rx(a[0]).search(s)
			if q != null:
				hit = a[1]
				word = q.get_string()
				break
		# 새 이야기를 꺼냈으면 그쪽으로 (같은 낱말 때문에 걸린 것이면 하던 이야기)
		for o: Array in TalkTopics.TOPICS:
			var q2 := Chat._rx(o[1]).search(s) if str(o[0]) != id and s.length() > 6 else null
			if q2 != null and (hit == "" or not (word in q2.get_string() or q2.get_string() in word)):
				return ""
		if hit != "":
			m.t = _now()
			return hit
		m.ask = ""
		if _ack(s):  # 1.24.2: 알았다고만 하면 이야기를 억지로 잇지 않는다
			return Chat.pick("ack_t", ["네! 또 이야기해 주세요.", "알겠어요. 생각나면 언제든 말 걸어 주세요.", "네, 그럼 편하게 놀다 가세요."])
		return Chat.pick("e_" + id, t[4])
	return ""


## 되물은 것에 대한 대답: 기억해 두고 거기에 맞춰 말한다
func _yours(k: int, key: String, s: String, text: String) -> String:
	match key:
		"meal":
			if _has(s, "아직|안먹|못먹|아니|굶"):
				return "거르면 안 돼요. %s" % _eat_tip()
			return "든든하시겠어요. 그 힘으로 한 판 하고 가세요."
		"mood":
			if _has(s, "힘들|별로|나빴|피곤|슬|우울|최악|안좋|바빴|짜증"):
				_hold(k, "t:worry", "", ["조금 앉았다 가세요. 2층 쉼터가 조용해요."], "hard")
				return "고생 많으셨어요. 무슨 일이 있었는지 말해 주셔도 돼요."
			if _has(s, "좋|괜찮|행복|즐거|재밌|최고|무난|그럭저럭"):
				return "다행이에요! 좋은 날에는 인형도 잘 잡히더라고요."
			return "그런 날도 있죠. 남은 하루는 편안했으면 좋겠어요."
		"find":
			return "알겠어요. 필요하면 어디 있는지 물어보세요. 길은 제가 다 알아요."
	if _ack(s):  # 1.24.2
		return Chat.pick("ack_y", ["네! 생각나면 알려 주세요.", "알겠어요. 다음에 꼭 들려주세요."])
	if _has(s, "^(아니|없|몰라|모르|글쎄|딱히|별로|그냥|안$|음$)"):
		return Chat.pick("y_none", ["그럴 수 있죠. 생각나면 말해 주세요.", "천천히 찾아도 돼요. 저도 한참 걸렸어요."])
	if key == "doll":
		var t := _plush_in(s)
		if not t.is_empty():
			likes["doll"] = str(t.name)
			return "좋은 선택이에요! " + _plush_say(t)
	if key == "food":
		var f := _food_in(s)
		if not f.is_empty():
			likes["food"] = str(f.name)
			return "저랑 잘 맞네요! " + _food_say(f)
	var x := _noun(text)
	if x == "" or not TalkTopics.YOURS.has(key):
		return Chat.pick("y_ok", ["그렇군요! 기억해 둘게요.", "오, 좋은데요?"])
	likes[key] = x
	var line := str(TalkTopics.YOURS[key])
	for q in [["{은}", "은", "는"], ["{이}", "이", "가"]]:
		line = line.replace(q[0], _josa(x, q[1], q[2]))
	return line.replace("{}", x)


# --- 이름 --------------------------------------------------------------------------------------

func _who_am_i(s: String, text: String) -> String:
	if _has(s, "(내|제)이름(이|은|가)?(뭐|기억|알|무엇)|^(나|내|저|제|난|전)(가|는|은)?누구|^(날|절|나를|저를|나|저)(알아|기억)"):
		var who := cr.mind().sir()  # 알려 준 이름, 개발자면 개발자님 (1.23.1)
		return "%s이잖아요. 잊을 리가 없죠!" % who if who != "" else "아직 못 들었어요. 이름을 알려 주시면 기억해 둘게요."
	var raw := text.strip_edges()
	var r := Chat._rx("(?:내|제) ?이름은? *([가-힣A-Za-z]{1,8}?)(?:이에요|예요|이야|야|입니다|이라고.*|라고.*|임|이요|요)?[.!~ ]*$").search(raw)
	if r == null:
		r = Chat._rx("^(?:나는|난|저는|전) *([가-힣A-Za-z]{1,8}?)(?:이라고|라고)(?: *(?:해|해요|합니다|불러.*|부르.*))[.!~ ]*$").search(raw)
	if r == null:
		return ""
	var nm := r.get_string(1)
	if nm == "" or Chat.bad(nm) != "" or _has(nm, NEVER):
		return "그 이름은 부르기 어려워요. 다른 이름으로 알려 주세요."
	you = nm
	return Chat.pick("you", ["%s님, 반가워요! 이름 기억해 둘게요.", "%s님이시군요. 예쁜 이름이에요!"]) % you


# --- 골목의 지금 일 -------------------------------------------------------------------------------

## 게임 안에서 벌어지는 일에 대한 대답 (무전에서도 쓴다). 모르면 "".
func facts(k: int, s: String, text: String, asks: bool) -> String:
	var who := cr.pick_in(text)
	if who >= 0 and who != k and who < Crew.G0 and not _has(s, "인형|우리|키우|산책|닮"):
		var r := _other(k, who, s)
		if r != "":
			return r
	if _has(s, "누가일해|누구있|다들어디|운영진몇|운영진은몇|몇명이일|누가있|다른운영진|직원몇|다른사람들"):
		return "모두 아홉 명이에요. %s" % _crew_now()
	if _has(s, "손님") and _has(s, "많|몇|있|없"):
		var g := cr.guests_now()
		if g.is_empty():
			return "지금은 손님이 안 보이네요. 기계를 마음껏 쓰셔도 돼요."
		return "지금 손님이 %d명 계세요. 한 분은 %s이에요." % [g.size(), str(g[0][3])]
	var inside := _floor_has(s)
	if inside != "":
		return inside
	var road := _road(s)
	if road != "":
		return road
	if _has(s, "코인|동전") and _has(s, "몇|얼마|남았|있어|있나|갖고"):
		return _coins_now()
	if _has(s, "코인|동전"):
		_hold(k, "", "", ["오늘의 할 일 하나를 끝내면 %d개, 셋을 다 끝내면 %d개를 더 받아요." % [Save.TODO_GIFT, Save.TODO_ALL], "겹친 인형은 코인으로 바꿀 수 있어요. 도감에서 바꾸면 돼요.",
			"바닥에 떨어진 코인도 있어요. 은색은 %d개, 금색은 %d개예요." % [Save.FLOOR_SILVER, Save.FLOOR_GOLD]])
		return "코인은 %d초마다 하나씩, %d개까지 저절로 차요. 1층 동전 교환기에서는 한 시간마다 %d개를 그냥 줘요." % [int(Save.REGEN), Save.MAX_COINS, Save.HOURLY]
	if _has(s, "램프"):
		return _lamp_now()
	if _has(s, "기계추천|무슨기계|어떤기계|어느기계|뭐뽑을|뭐뽑지|어디서뽑|오늘의기계|기계좋|뭘뽑|추천해") and not _has(s, "음식|먹|메뉴|간식|영화|노래"):
		return _machine_tip(k)
	if _has(s, "어떻게뽑|안뽑|못뽑겠|뽑는법|요령|잡는법|비결|잘뽑|뽑기어려|뽑기힘들|안잡히"):
		_hold(k, "", "", ["큰 인형은 머리 쪽을 잡으세요. 무게가 거기 있어요.", "옆으로 누운 인형은 몸통 가운데를 잡으면 안 미끄러져요.", "연습 모드로 하면 코인이 안 들어요. 손이 풀릴 때까지 해 보세요."], "skill")
		return "집게를 인형 한가운데보다 조금 앞에 맞추고, 옆유리로 한 번 더 확인하세요. " + _lamp_now()
	if _has(s, "도감|몇종|모은인형|몇개모|얼마나모|수집"):
		return _dex_now()
	if _has(s, "할일|미션|임무|오늘뭐해야|뭐해야"):
		return _todo_now()
	if _has(s, "내기록|몇판|승률|연속기록|전적|최고기록|내점수"):
		return _record_now()
	if _has(s, "새로운거|새로생|뭐바뀌|뭐바꼈|뭐가바뀌|업데이트|달라진"):
		_hold(k, "", "", ["상황실 책상도 안쪽 홀로 옮겼어요. 소화전 앞길이 훨씬 넓어졌어요.", "무전 카드도 새로 만들었어요. 어디에서 무엇을 확인했는지까지 같이 전해져요."])
		return "엘리베이터 안이 새로워졌어요. 문 위에 층이 크게 나오고, 옆 화면에 시계와 날씨도 나와요. 타 보셨어요?"
	if _has(s, "얼마|가격|몇코인|비싸|비용"):
		return _price(s)
	var f := _food_in(s)
	if not f.is_empty() and (asks or _has(s, "먹|맛|마시|팔|있어|사고|추천") or s.length() <= str(f.name).length() + 4) and not _has(s, "인형"):
		likes["food"] = str(f.name)
		return _food_say(f)
	if _has(s, "뭐먹|뭐마시|뭐좀먹|먹을거|배고|배가고|출출|간식|메뉴추천|맛있는거|야식|목말|목마"):
		return _eat_say(_has(s, "마시|목말|목마"))
	var t := _plush_in(s)
	if not t.is_empty() and (asks or _has(s, "인형|뽑|있어|갖고|기계") or s.length() <= str(t.name).length() + 3):
		return _plush_say(t)
	if _has(s, "한정"):
		return _limited_now()
	if _has(s, "비와|비오|눈와|눈오|우산|날씨(어때|는|가|좋|알려)|^날씨$|밖에(추|더|날)|기온|몇도"):
		return _weather_now()
	if _has(s, "영업시간|몇시까지해|몇시에닫|몇시에열|언제닫|언제열|문닫는"):
		return "이 가게는 24시간 열려 있어요. 저희가 돌아가면서 지켜요. 지금은 %s이에요." % _clock()
	if _has(s, "지금몇시|^몇시|^시간(이|좀|은)?(몇|알려|$)"):
		return "지금 %s이에요. %s" % [_clock(), _hour_say()]
	if _has(s, "엘리베이터|승강기|엘베") and fl.lift != null:
		return "엘리베이터는 지금 %s층에 서 있어요. 지하부터 3.5층까지 다 가요." % Elevator.STOPS[fl.lift.at][0]
	if _has(s, "같이놀기|멀티|친구랑같이|방만들"):
		return "메뉴에서 같이 놀기를 고르면 방을 만들 수 있어요. 방 번호를 친구에게 알려 주면 같은 골목에서 만나요."
	return ""


## 다른 운영진 이야기: 어디 있는지, 어떤 사람인지
func _other(k: int, who: int, s: String) -> String:
	var n := Crew.NAMES[who].trim_prefix("운영진 ") as String
	if _has(s, "어디|어딨|뭐해|뭐하|있어|있나|있니|바빠|보여"):
		var p := cr.place_of(who)
		if p == "":
			return "%s 씨는 지금 안 보이네요. 조금 있다가 다시 볼게요." % n
		var d := cr.doing_of(who)
		return "%s 씨는 지금 %s에 있어요." % [n, p] + (" %s이에요." % d if d.ends_with("중") else "")
	if _has(s, "어때|어떤사람|어떤분|친해|성격|사이"):
		var c0 := _pers(who, "char")
		var f0 := _pers(who, "funny")
		if c0.is_empty():
			return ""
		_hold(k, "", "", ["들은 이야기가 하나 있어요. \"%s\"래요, 하하." % f0[0].trim_suffix(".")] if not f0.is_empty() else [], "friend")
		return "%s 씨요? 자기 말로는 \"%s\"래요." % [n, c0[0].trim_suffix(".")]
	return ""


func _clock() -> String:
	var t := Time.get_time_dict_from_system()
	var h := int(t.hour)
	var m := int(t.minute)
	var part := "새벽" if h < 6 else ("오전" if h < 12 else ("오후" if h < 18 else "밤"))
	return "%s %d시%s" % [part, 12 if h % 12 == 0 else h % 12, (" %d분" % m) if m > 0 else ""]


func _hour_say() -> String:
	var h := int(Time.get_time_dict_from_system().hour)
	if h < 5:
		return "많이 늦었어요. 조금만 놀고 주무세요."
	if h < 10:
		return "아침부터 부지런하시네요."
	if h < 14:
		return "점심은 드셨어요?"
	if h < 18:
		return "출출할 시간이네요."
	if h < 22:
		return "골목 불빛이 예쁠 때예요."
	return "슬슬 하루를 마무리할 시간이네요."


func _crew_now() -> String:
	var by := {}
	for k in Crew.G0:
		var p := cr.place_of(k)
		if p != "":
			var f := p.split(" ")[0]
			by[f] = int(by.get(f, 0)) + 1
	var out: Array = []
	for f: String in by:
		out.append("%s %d명" % [f, by[f]])
	return "지금은 %s이에요." % ", ".join(out.slice(0, 5)) if not out.is_empty() else ""


func _coins_now() -> String:
	var n := int(Save.data.coins)
	if bool(Save.data.get("free", false)):
		return "지금은 코인 걱정 없이 하실 수 있는 상태예요. 마음껏 하세요!"
	var t := "지금 코인이 %d개 있어요." % n
	if n < Save.MAX_COINS:
		t += " %d초 뒤에 하나 더 들어와요." % maxi(1, ceili(Save.next_coin()))
	if Save.hour_left() <= 0.0:
		return t + " 동전 교환기 선물도 받을 수 있어요!"
	return t + " 교환기 선물은 %d분 남았어요." % maxi(1, ceili(Save.hour_left() / 60.0))


func _lamp_now() -> String:
	var best: Machine = null
	for m: Machine in main.machines:
		if best == null or Save.miss(str(m.th.set)) > Save.miss(str(best.th.set)):
			best = m
	var n := Save.miss(str(best.th.set)) if best != null else 0
	if n >= Save.LAMPS:
		return "%d번 기계 행운 램프가 다 켜졌어요. 지금 하면 집게 힘이 세요!" % int(best.th.no)
	if n > 0:
		return "%d번 기계 행운 램프가 %d개 켜져 있어요. %d개가 다 켜지면 집게 힘이 세져요." % [int(best.th.no), n, Save.LAMPS]
	return "한 기계에서 %d번 놓치면 행운 램프가 다 켜지고 집게 힘이 세져요." % Save.LAMPS


func _left_in(st: String) -> int:
	return maxi(0, Plush.in_set(st).size() - Save.kinds(st))


func _machine_tip(k: int) -> String:
	var td: Machine = main.machines[main.today_idx]
	var most := td
	for m: Machine in main.machines:
		if _left_in(str(m.th.set)) > _left_in(str(most.th.set)):
			most = m
	var more := "새 인형을 모으려면 %d번 %s 기계가 좋아요. 아직 안 모은 게 %d종 있어요." % [int(most.th.no), str(most.th.title), _left_in(str(most.th.set))]
	if _left_in(str(most.th.set)) == 0:
		more = "이제는 연속으로 몇 번 뽑는지 도전해 보세요. 지금 최고 기록은 %d번이에요." % int(Save.data.best)
	_hold(k, "", "집게 힘이 다른 기계보다 조금 세거든요. 매일 바뀌어요.", [more, _lamp_now()], "doll")
	var left := _left_in(str(td.th.set))
	var t := "오늘의 기계는 %d번 %s." % [int(td.th.no), _josa(str(td.th.title), "이에요", "예요")]
	return t + (" 거기 아직 안 모은 인형이 %d종 있어요." % left if left > 0 else " 거기는 이미 다 모으셨네요! " + more)


func _dex_now() -> String:
	var n := Save.kinds()
	if n >= Save.total():
		return "전부 모으셨어요! 이 골목에서 제일 대단한 분이에요."
	var t := "지금 %d종 모으셨어요. 전체는 %d종이에요." % [n, Save.total()]
	for g in [["staff", "직원 통로가"], ["down", "지하가"], ["up", "2층과 3층이"]]:
		var need := int(Save.GATES[g[0]])
		if n < need:
			return t + " %d종만 더 모으면 %s 열려요." % [need - n, g[1]]
	var best := ""
	for st: String in Plush.SETS:
		if st != "eggs" and _left_in(st) > 0 and (best == "" or _left_in(st) < _left_in(best)):
			best = st
	return t + (" '%s'은 %d종만 더 모으면 완성이에요!" % [Plush.SETS[best], _left_in(best)] if best != "" else "")


func _todo_now() -> String:
	var rest: Array = []
	for id: String in Save.todo().ids:
		if not Save.todo_done(id):
			rest.append("'%s'" % str(Save.TODO[id][2]))
	if rest.is_empty():
		return "오늘 할 일은 다 하셨어요! 내일 새로 나와요."
	return "오늘 남은 할 일은 %s예요. 하나에 코인 %d개씩 드려요." % [", ".join(rest), Save.TODO_GIFT]


func _record_now() -> String:
	var d: Dictionary = Save.data
	if int(d.plays) == 0:
		return "아직 첫 판을 안 하셨네요. 1번 기계부터 해 보세요!"
	var t := "지금까지 %d판 해서 %d개 뽑으셨어요." % [int(d.plays), int(d.wins)]
	if int(d.best) >= 2:
		t += " 연속 기록은 %d번이에요." % int(d.best)
	if int(d.get("punch", 0)) > 0:
		t += " 펀치 최고 점수는 %d점이고요." % int(d.punch)
	return t


func _limited_now() -> String:
	var l := Plush.limited_at(Save.today())
	var left := int(l[2]) - Save.today()
	return "지금 한정은 '%s'이에요. %s 다음은 '%s' 차례예요." % [Plush.SETS[l[0]], ("%d일 남았어요." % left) if left > 0 else "오늘이 마지막 날이에요!", Plush.SETS[l[1]]]


func _weather_now() -> String:
	var t := "지금 골목은 %s." % _josa(Wx.title(fl.weather), "이에요", "예요")
	var real := fl.live and fl.wx_pick == ""
	if real:
		t = "지금 골목은 %d도, %s." % [roundi(fl.temp), _josa(Wx.title(fl.weather), "이에요", "예요")]
	match fl.weather:
		"drizzle", "rain", "storm", "sleet":
			return t + " 우산 챙기시고, 바닥이 미끄러우니 천천히 걸으세요."
		"snow", "blizzard":
			return t + " 눈길 조심하세요. 포장마차 국물이 제일 맛있는 날이에요."
		"dust":
			return t + " 공기가 안 좋으니 안에서 노는 게 좋겠어요."
		"fog":
			return t + " 앞이 잘 안 보이니 가로등 밑으로 다니세요."
	if real and fl.temp <= 3.0:
		return t + " 추우니까 따뜻하게 입고 다니세요."
	if real and fl.temp >= 28.0:
		return t + " 더우니까 물 자주 드세요."
	return t + " 골목 한 바퀴 돌기 좋겠어요."


# --- 길 --------------------------------------------------------------------------------------------

## 지금 있는 층: 0 1층 · 1 2층 · 2 3층 · 3 지하 · 4 골목
func floor_here() -> int:
	var me: Vector3 = (main.player as Node3D).global_position
	var f := Restroom.floor_at(me)
	return f if f >= 0 else int(FLOOR_OF.get(fl.area_of(me), 0))


## 1.24.2: "2층에 뭐 있어?" 그 층에 있는 것들
func _floor_has(s: String) -> String:
	var q := Chat._rx("(지하|1층|일층|2층|이층|3층반|35층|3층|삼층|골목|밖)(에|엔|에는|은|는|쪽에|쪽엔|쪽은)?(뭐|무엇|뭣|뭐가|무엇이|어떤게|어떤거|뭐뭐)(가|이)?(있|들어있)").search(s)
	if q == null:
		return ""
	var w := q.get_string(1)
	var f := 3 if w == "지하" else (0 if w in ["1층", "일층"] else (1 if w in ["2층", "이층"] else (2 if w in ["3층", "삼층", "3층반", "35층"] else 4)))
	var t: String = [
		"1층은 인형 뽑기 기계가 쭉 놓인 매장이에요. 동전 교환기와 도감 진열장이 있고, 직원 통로 안쪽에 내 방이 있어요.",
		"2층에는 한정 기계가 있는 홀, 펀치 기계와 골목 네컷이 있는 놀이방, 자판기와 소파가 있는 쉼터, 사물함 방이 있어요. 화장실도 있고요.",
		"3층은 저희 상황실이에요. 화면이 가득한 홀을 지나면 유리문 안에 서버실이 있고, 계단으로 올라가면 3.5층이에요.",
		"지하에는 창고가 있어요. 옆의 EPS실은 전기를 다루는 곳이라 운영진만 들어가요.",
		"골목에는 골목 슈퍼, 세탁소, 포장마차, 자판기가 있어요. 큰길로 나가면 빵집, 꽃집, 모퉁이 국수, 골목 문화회관도 있고요."][f]
	if w in ["3층반", "35층"]:
		t = "3.5층은 3층 홀의 계단이나 엘리베이터로 올라가요. 복도를 따라 회의실 여러 곳과 세미나실, 대회의실, 프로젝트실, 탕비실, 창고가 있어요."
	if f in [1, 2, 3]:
		var g := "down" if f == 3 else "up"
		if not Save.gate_open(g) and not main.may_open(g):
			t += " 도감 %d종부터 갈 수 있는데, %d종 남았어요." % [int(Save.GATES[g]), int(Save.GATES[g]) - Save.kinds()]
	return t


func _road(s: String) -> String:
	if not _has(s, "어디|어딨|어떻게가|어떻게올라|어떻게내려|어떻게나가|가는길|나가는길|위치|길알려|길좀알|가고싶|가려면|가려고|올라가려|마려|못찾겠"):
		return ""
	var here := floor_here()
	for r: Array in ROAD:
		if not _has(s, r[0]):
			continue
		var f := int(r[1])
		var nm: String = r[2]
		if nm == "계단":
			return "계단은 1층 직원 통로 안쪽에 있어요. 왼쪽으로 내려가면 지하, 올라가면 2층이에요."
		if nm == "뽑기 기계":  # 1.24.2
			var td: Machine = main.machines[main.today_idx]
			var up: bool = Save.gate_open("up") or main.may_open("up")
			return "인형 뽑기 기계는 1층 매장에 쭉 놓여 있어요. 오늘의 기계는 %d번이에요." % int(td.th.no) + (" 2층 홀에는 한정 기계도 있어요." if up else "")
		if nm == "소화전":
			return "빨간 소화전함은 층마다 벽에 있어요. 위쪽 동그란 발신기를 누르면 상황실로 바로 알려져요."
		if NEAR.has(nm):
			var t0: String = NEAR[nm][here]
			if nm == "엘리베이터" and fl.lift != null:
				t0 += " 지금은 %s층에 서 있고요." % Elevator.STOPS[fl.lift.at][0]
			elif nm == "화장실":
				t0 += " 입구 화면에 빈 칸이 나와요."
			return t0
		var t := "%s %s." % [_josa(nm, "은", "는"), r[3]]
		if f in [1, 2, 3]:
			var g := "down" if f == 3 else "up"
			if not Save.gate_open(g) and not main.may_open(g):
				return "%s 도감 %d종부터 갈 수 있는데, %d종 남았어요." % [t, int(Save.GATES[g]), int(Save.GATES[g]) - Save.kinds()]
			if here != f:
				t += " 엘리베이터나 계단으로 %s." % ("내려가세요" if f == 3 or here == 2 else "올라가세요")
		return t
	return ""


func _price(s: String) -> String:
	if _has(s, "캡슐"):
		return "캡슐 뽑기는 한 번에 코인 %d개예요." % Save.CAPSULE_PRICE
	if _has(s, "네컷|사진"):
		return "골목 네컷은 한 번에 코인 %d개예요. 네 장이 한 줄로 나와요." % Arcade.BOOTH_PRICE
	if _has(s, "펀치|박자|리듬"):
		return "펀치 기계랑 박자 맞추기는 한 번에 코인 %d개씩이에요." % Arcade.PUNCH_PRICE
	var f := _food_in(s)
	if not f.is_empty():
		return _food_say(f)
	return "뽑기는 한 판에 코인 1개예요. 캡슐과 골목 네컷은 %d개, 펀치와 박자 맞추기는 %d개씩이고요." % [Save.CAPSULE_PRICE, Arcade.PUNCH_PRICE]


# --- 인형 · 음식 하나하나 ------------------------------------------------------------------------------

## 글에 들어 있는 인형 (이름 전체, 없으면 "토끼 인형"처럼 이름의 끝 낱말 + 인형)
func _plush_in(s: String) -> Dictionary:
	var best := {}
	var n := 0
	for t: Dictionary in Plush.TYPES:
		var nm := Words._flat(str(t.name))
		if nm.length() >= 2 and nm.length() > n and nm in s:
			best = t
			n = nm.length()
	if n > 0:
		return best
	for t: Dictionary in Plush.TYPES:
		if not (Plush.set_of(t) in ["eggs", "keys", "badges", "figures"]) and (str(t.name).split(" ")[-1] + "인형") in s:
			return t
	return {}


func _plush_say(t: Dictionary) -> String:
	var id := str(t.id)
	var st := Plush.set_of(t)
	var n := int(Save.data.owned.get(id, 0))
	var out := _josa(str(t.name), "은", "는") + " "
	if st in ["keys", "badges", "figures"]:
		out += "2층 캡슐 뽑기에서 나와요."
	else:
		var at: Machine = null
		for m: Machine in main.machines:
			if str(m.th.set) == st:
				at = m
		if at == null:
			out += "'%s' 차례가 되면 2층 한정 기계에 나와요. 지금은 없어요." % Plush.SETS[st]
		else:
			out += "%d번 %s 기계에 있어요." % [int(at.th.no), str(at.th.title)]
			if st in Plush.LIMITED:
				var left := int(Plush.limited_at(Save.today())[2]) - Save.today()
				out += (" 한정이라 %d일 남았어요." % left) if left > 0 else " 한정이라 오늘까지예요!"
	if n > 0:
		return out + " 벌써 %d개 갖고 계시네요!" % n
	return out + (" " + str(Plush.DESC[id]) if Plush.DESC.has(id) and out.length() < 44 else " 아직 안 모으셨어요.")


func _food_in(s: String) -> Dictionary:
	var best := {}
	var n := 0
	for t: Dictionary in Food.items():
		var nm := Words._flat(str(t.name))
		if nm.length() >= 2 and nm.length() > n and nm in s:
			best = t
			n = nm.length()
	if best.is_empty():
		for q in [["라면", "컵라면"], ["커피", "캔커피"], ["김밥", "삼각김밥"], ["튀김", "김말이"], ["국물", "오뎅국물"], ["우유", "바나나우유"]]:
			if q[0] in s:
				for t: Dictionary in Food.items():
					if q[1] in Words._flat(str(t.name)):
						return t
	return best


func _food_say(t: Dictionary) -> String:
	var out := "%s %s에서 " % [_josa(str(t.name), "은", "는"), Food.WHERE[str(t.where)]]
	out += "그냥 드려요." if int(t.price) == 0 else "코인 %d개예요." % int(t.price)
	if not Food.open_now(t):
		return out + " 지금은 안 팔아요. %s에 나와요." % Food.when(t)
	var taste := str(t.get("taste", ""))
	if taste != "":
		out += " %s." % taste
	var n := Food.count(str(t.id))
	if n >= 3:
		return out + " %d번이나 드셨네요, 단골이세요!" % n
	return out + (" 아직 안 드셔 보셨죠?" if n == 0 and out.length() < 44 else "")


func _eat_tip() -> String:
	var pool := Food.items().filter(func(t: Dictionary) -> bool: return Food.open_now(t) and not Food.is_drink(t) and str(t.where) in ["cart", "super"])
	if pool.is_empty():
		return "가게 앞 포장마차에 따뜻한 게 많아요."
	return "%s 어때요?" % str(pool[randi() % pool.size()].name)


func _eat_say(drink: bool) -> String:
	var pool := Food.items().filter(func(t: Dictionary) -> bool: return Food.open_now(t) and Food.is_drink(t) == drink)
	if pool.is_empty():
		return ""
	# 안 먹어 본 것을 먼저
	var fresh := pool.filter(func(t: Dictionary) -> bool: return Food.count(str(t.id)) == 0)
	var use := fresh if not fresh.is_empty() else pool
	var f: Dictionary = use[randi() % use.size()]
	var cold: bool = fl.live and fl.temp <= 10.0 and not drink and randi() % 2 == 0
	if cold:
		f = Food.by_id("food_odeng")
	var out := ("추운 날이니까 " if cold else "") + "%s 어떠세요? %s에 있고 코인 %d개예요." % [str(f.name), Food.WHERE[str(f.where)], int(f.price)]
	var taste := str(f.get("taste", ""))
	return out + (" %s." % taste if taste != "" and out.length() < 44 else "")


# --- 모르는 말 -------------------------------------------------------------------------------------

## 글에서 이름이 될 만한 낱말 하나 (조사를 뗀다)
func _noun(text: String) -> String:
	if str(Words.read(text)[1]) != "ko":
		return ""
	for w0 in text.split(" ", false):
		var w := Words._flat(w0)
		if w.length() < 2 or w in SKIP or _has(w, NEVER):
			continue
		for p: String in ["이라고", "라고", "에서는", "에서", "에게", "한테", "이랑", "이나", "으로", "까지", "부터", "처럼", "보다", "하고", "이에요", "예요", "이요", "이야", "은", "는", "이", "가", "을", "를", "도", "만", "랑", "에", "로", "의", "요", "야"]:
			if w.ends_with(p) and w.length() - p.length() >= 2:
				w = w.left(w.length() - p.length())
				break
		if w in SKIP or w.length() < 2 or w.length() > 8 or _has(w, "(다|요|해|했|어|아|네|까|지|죠|래|서|고|면|니|게|던|는|은|을|할|한|된|될|간|갈)$|[ㄱ-ㅎㅏ-ㅣ]"):
			continue
		return w
	return ""


func _echo(k: int, text: String, asks: bool) -> String:
	var x := _noun(text)
	var m := _mem(k)
	m.n = int(m.n) + 1
	if asks:
		if x == "":
			return Chat.pick("ec_q0", ["그건 저도 잘 모르겠어요. 뽑기나 길 찾기, 먹을 거라면 뭐든 물어보세요!", "음, 어려운 질문이네요. 혹시 알게 되면 저한테도 알려 주세요."])
		return _josa(x, "은", "는") + Chat.pick("ec_q", [" 저도 잘 몰라요. 골목 일이라면 자신 있는데요! 왜 궁금하세요?", " 글쎄요, 저보다 더 잘 아는 분이 있을 거예요. 상황실에 무전으로 물어볼까요?"])
	var f := Words._flat(text)
	if _has(f, "(안|못)(먹었|마셨)"):
		return Chat.pick("ec_e0", ["조금이라도 드세요. 가게 앞 포장마차가 금방이에요.", "그럼 출출하시겠어요. 골목 슈퍼에 삼각김밥 있어요."])
	if _has(f, "먹었|마셨"):
		return Chat.pick("ec_e1", ["맛있었겠어요! 든든하게 드셨어요?", "오, 잘 드셨네요. 맛은 어땠어요?", "부러워요. 저는 아직인데 듣기만 해도 배고파지네요."])
	if x == "" or int(m.n) % 3 == 0:
		return Chat.pick("ec_0", ["그렇군요. 그때 기분이 어떠셨어요?", "아, 그랬군요. 그래서 어떻게 됐어요?", "네, 듣고 있어요. 조금 더 들려주세요.", "그런 일이 있었군요. 지금은 어떠세요?"])
	return Chat.pick("ec_n", ["%s 이야기군요. 조금 더 들려주세요!", "오, %s! 자주 그러세요?", "%s 말이죠? 저는 잘 몰라서 더 궁금하네요.", "%s 이야기는 처음 들어요. 언제부터 그러셨어요?"]) % x


# --- 먼저 말 걸기 -------------------------------------------------------------------------------------

## E로 말을 걸었을 때 인사 다음에 묻는 말. 자주 묻지 않는다.
func opener(k: int) -> String:
	if _now() - float(_open_t.get(k, -999.0)) < 150.0 or waiting(k):
		return ""
	_open_t[k] = _now()
	var q: Array = OPEN[(k + randi()) % OPEN.size()]
	if str(q[1]) == "meal" and not (int(Time.get_time_dict_from_system().hour) in [8, 9, 11, 12, 13, 14, 18, 19, 20]):
		q = OPEN[2]
	_hold(k, "you:" + str(q[1]), "", [], q[2])
	return ("%s님, " % you if you != "" else "") + str(q[0])


# --- 손님 ---------------------------------------------------------------------------------------------

func guest(k: int, ch: String, text: String) -> String:
	var w := Words.read(text)
	if str(w[1]) == "?":
		return ""
	var s: String = w[0]
	var mi := cr.mind().first(k, text, "guest")
	if mi != "":
		return mi
	for e: Array in GUEST:
		if _has(s, e[0]):
			return Chat.pick("g_" + str(e[0]).left(4), e[1])
	var r := _road(s)
	if r != "":
		return r
	if _now() - float(_mem(k).t) < KEEP:
		r = _go_on(k, s, text, Chat.asks(text))
		if r != "":
			return r
	for t: Array in TalkTopics.TOPICS:
		if _has(s, t[1]):
			return _topic(k, t, s)
	mi = cr.mind().late(k, text, "guest", Callable())
	if mi != "":
		return mi
	if ch == "" and not Chat.jamo(text) and not Chat.asks(text) and s.length() >= 3:
		return _echo(k, text, false)
	return ""
