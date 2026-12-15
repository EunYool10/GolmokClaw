class_name Words
extends RefCounted
## 1.17.0: 내선 전화 · 무전기에 적은 말을 한국어 낱말로 바꾼다.
## - 한글은 그대로 (띄어쓰기와 부호만 뺀다)
## - 한/영 키를 안 누르고 친 한글 (dkssudgktpdy → 안녕하세요)은 두벌식 자판대로 다시 조합한다
## - 영어 문장은 뜻이 같은 한국어 낱말들로 바꿔서, 같은 규칙으로 알아듣게 한다

## 두벌식 자판: 영문 키 → 자모 (Shift는 쌍자음 · ㅒ · ㅖ)
const KEY := {"q": "ㅂ", "w": "ㅈ", "e": "ㄷ", "r": "ㄱ", "t": "ㅅ", "y": "ㅛ", "u": "ㅕ", "i": "ㅑ", "o": "ㅐ", "p": "ㅔ",
	"a": "ㅁ", "s": "ㄴ", "d": "ㅇ", "f": "ㄹ", "g": "ㅎ", "h": "ㅗ", "j": "ㅓ", "k": "ㅏ", "l": "ㅣ",
	"z": "ㅋ", "x": "ㅌ", "c": "ㅊ", "v": "ㅍ", "b": "ㅠ", "n": "ㅜ", "m": "ㅡ",
	"Q": "ㅃ", "W": "ㅉ", "E": "ㄸ", "R": "ㄲ", "T": "ㅆ", "O": "ㅒ", "P": "ㅖ"}
const CHO := "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
const JUNG := "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ"
const JONG := ["", "ㄱ", "ㄲ", "ㄳ", "ㄴ", "ㄵ", "ㄶ", "ㄷ", "ㄹ", "ㄺ", "ㄻ", "ㄼ", "ㄽ", "ㄾ", "ㄿ", "ㅀ", "ㅁ", "ㅂ", "ㅄ", "ㅅ", "ㅆ",
	"ㅇ", "ㅈ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]
const V2 := {"ㅗㅏ": "ㅘ", "ㅗㅐ": "ㅙ", "ㅗㅣ": "ㅚ", "ㅜㅓ": "ㅝ", "ㅜㅔ": "ㅞ", "ㅜㅣ": "ㅟ", "ㅡㅣ": "ㅢ"}
const F2 := {"ㄱㅅ": "ㄳ", "ㄴㅈ": "ㄵ", "ㄴㅎ": "ㄶ", "ㄹㄱ": "ㄺ", "ㄹㅁ": "ㄻ", "ㄹㅂ": "ㄼ", "ㄹㅅ": "ㄽ", "ㄹㅌ": "ㄾ", "ㄹㅍ": "ㄿ",
	"ㄹㅎ": "ㅀ", "ㅂㅅ": "ㅄ"}

## 영어 → 한국어 낱말 (talk.gd가 알아듣는 말). 위에서부터 모두 찾아 이어 붙인다.
const EN := [
	["\\b(hi|hello|hey|hiya|yo|good (afternoon|evening))\\b", "안녕"],
	["\\b(good ?morning|morning)\\b", "좋은아침"],
	["\\b(good ?night|sleep well|nighty)\\b", "잘자"],
	["\\b(thanks?|thx|ty|appreciate)", "고마"],
	["\\b(sorry|apologi[sz]e|my apologies)\\b", "미안"],
	["\\b(bye|goodbye|see (you|ya)|later|gotta go|hang up|talk (to you )?later)\\b", "수고"],
	["\\b(fire|burning|smoke|flames?|911|119)\\b", "불이났"],
	["\\b(drill|practice)\\b", "훈련"],
	["\\b(alarms?|sirens?|sprinklers?)\\b", "경보"],
	["\\b(mistake|accident(ally)?|oops|my bad|wrong button|by accident|prank)\\b", "실수"],
	["\\b(turn (it |that |them )?off|switch (it )?off|shut (it )?(off|down)|stop)\\b", "꺼"],
	["\\b(turn (it |that |them )?on|switch (it )?on)\\b", "켜"],
	["\\b(weather|rain(ing|y)?|snow(ing|y)?|sunny|cloudy|foggy|windy|outside|umbrella)\\b", "날씨"],
	["\\b(power|electricity|breakers?|blackout|power ?out(age)?|lights? (are |is )?(out|off)|no lights?|dark)\\b", "전기"],
	["\\b(air ?con(ditioner|ditioning)?|aircon|ac|a/c|temperature|thermostat)\\b", "에어컨"],
	["\\b(hot|too warm|sweating|boiling)\\b", "더워"],
	["\\b(cold|freezing|chilly)\\b", "추워"],
	["\\b(heat(er|ing)?)\\b", "난방"],
	["\\b(cool(er|ing)?|lower( it)?|turn (it )?down)\\b", "내려"],
	["\\b(raise( it)?|higher|warmer|turn (it )?up)\\b", "올려"],
	["\\b(fans?|vents?|ventilat\\w*|fresh air|smells?|smelly|stinks?|stinky|stuffy|dust(y)?)\\b", "환풍"],
	["\\b(strong(er)?|max(imum)?|full|faster)\\b", "세게"],
	["\\b(weak(er)?|low|slower|gentl[ey])\\b", "약하게"],
	["\\b(first floor|1st floor|1f|ground floor|shop|store)\\b", "1층"],
	["\\b(second floor|2nd floor|2f|upstairs|play ?room|lounge)\\b", "2층"],
	["\\b(third floor|3rd floor|3f|control room|security room|cctv room)\\b", "3층"],
	["\\b(basement|b1|storage|warehouse|downstairs)\\b", "지하"],
	["\\b(all of them|every(thing| floor)?|whole building|all floors)\\b", "전체"],
	["\\b(help|come (here|over|down|up)|need you|over here|please come|send someone)\\b", "와주"],
	["\\b(hurt|injur\\w*|bleeding|pain|fell( down)?)\\b", "다쳤"],
	["\\b(stuck|locked in|trapped)\\b", "갇혔"],
	["\\b(toilet paper|tissues?|paper towels?|soap|towels?|no paper)\\b", "휴지"],
	["\\b(restrooms?|bathrooms?|toilets?|washrooms?|wc|loo)\\b", "화장실"],
	["\\b(what time|time is it|the time|clock)\\b", "몇시"],
	["\\b(date|what day|today'?s date)\\b", "날짜"],
	["\\b(what are you doing|wyd|what'?s up|sup|what are you up to)\\b", "뭐해"],
	["\\b(who are you|who is this|who'?s this|where is this|who is it)\\b", "누구"],
	["\\b(your name|name)\\b", "이름"],
	["\\b(did you eat|have you eaten|lunch|dinner|breakfast)\\b", "밥먹었"],
	["\\b(hungry|food|snacks?|eat|drinks?|thirsty)\\b", "배고"],
	["\\b(coins?|money|cash)\\b", "코인"],
	["\\b(tired|sleepy|exhausted)\\b", "피곤"],
	["\\b(bored|boring)\\b", "심심"],
	["\\b(scared|afraid|ghosts?|spooky|creepy|scary)\\b", "무서"],
	["\\b(lost|missing|left my|lost and found)\\b", "분실"],
	["\\b(claw|grab|tips?|how to win|plush(ie)?s?|dolls?)\\b", "요령"],
	["\\b(love you|like you|fun|enjoy(ed)?|friends?)\\b", "좋아해"],
	["\\b(lol|lmao|haha+|hehe+|jokes?|funny)\\b", "ㅋㅋ"],
	["\\b(stupid|idiot|dumb|shut up|fuck\\w*|shit|loser)\\b", "바보"],
	["\\b(great job|good job|well done|awesome|amazing|you'?re the best|nice work)\\b", "최고"],
	["\\b(congrat\\w*|birthday|passed)\\b", "축하"],
	["\\b(sad|upset|depressed|crying|lonely)\\b", "슬퍼"],
	["\\b(angry|mad|annoyed|pissed)\\b", "화나"],
	["\\b(busy)\\b", "바빠"],
	["\\b(off work|your shift|when do you (finish|get off)|go(ing)? home)\\b", "퇴근"],
	["\\b(customers?|guests?|crowded)\\b", "손님"],
	["\\b(opening hours|open (today|now|late)|when do you (open|close)|closing time|business hours)\\b", "영업"],
	["\\b(price|cost|how much|expensive|cheap)\\b", "얼마"],
	["\\b(favou?rite)\\b", "최애"],
	["\\bwhy\\b", "왜"],
	["\\b(really|seriously|for real|no way)\\b", "진짜"],
	["\\b(phone number|number|extension|ext)\\b", "번호"],
	["\\b(limited|special edition|rare)\\b", "한정"],
	["\\b(keys?|locked|door won'?t open|can'?t open)\\b", "열쇠"],
	["\\b(hobby|hobbies|free time|weekends?)\\b", "취미"],
	["\\b(music|songs?)\\b", "노래"],
	["\\b(wait|hold on|one sec(ond)?|just a sec|a moment)\\b", "잠깐"],
	["\\b(english|speak english)\\b", "영어"],
	["\\b(please|could you|can you|would you)\\b", "부탁"],
	["\\b(are you ok(ay)?|everything ok(ay)?|any problems?|all good|everything fine|how are you|how'?s it going)\\b", "괜찮"],
	["\\b(note|write (it )?down|memo)\\b", "메모"],
	["\\b(yes|yeah|yep|yup|ok(ay)?|sure|alright|got it|fine)\\b", "네"],
	["\\b(no|nope|nah|never ?mind|cancel)\\b", "아니"],
]

static var _re: Array = []


## 적은 말 → [알아들을 낱말 (띄어쓰기 없이), 무엇이었나]: "ko" 한글, "keys" 영문 자판으로 친 한글, "en" 영어, "?" 모르는 글자
static func read(text: String) -> Array:
	if not _latin(text):
		return [_flat(text), "ko"]
	var k := from_keys(text)
	var en := english(text)
	if en == "" and _syllables(k) >= 0.75:
		return [_flat(k), "keys"]
	if en != "":
		return [en, "en"]
	return [_flat(text), "?"]


static func _flat(s: String) -> String:
	var o := ""
	for ch in s.to_lower():
		if not (ch in " .,!~?'\"·…-:;()[]"):
			o += ch
	return o


## 한글이 하나도 없고 영문 글자가 있는지
static func _latin(s: String) -> bool:
	var lat := false
	for ch in s:
		var u := ch.unicode_at(0)
		if (u >= 0xAC00 and u <= 0xD7A3) or (u >= 0x3131 and u <= 0x318E):
			return false
		lat = lat or (u >= 65 and u <= 90) or (u >= 97 and u <= 122)
	return lat


## 완성된 글자의 비율 (자모가 낱으로 남으면 영어일 가능성이 크다)
static func _syllables(s: String) -> float:
	var n := 0
	var ok := 0
	for ch in s:
		var u := ch.unicode_at(0)
		if u == 32 or (u >= 48 and u <= 57) or ch in ".,!?~'\"":
			continue
		n += 1
		if u >= 0xAC00 and u <= 0xD7A3:
			ok += 1
	return float(ok) / n if n >= 2 else 0.0


## 두벌식 자판으로 친 영문을 한글로 조합한다.
static func from_keys(text: String, strict := false) -> String:
	# 휴대폰이 첫 글자를 대문자로 바꾼 것은 소문자로 본다 (strict: 글 쓰는 칸이 Shift까지 그대로 넘겨 줄 때는 그대로)
	var s := text
	if not strict and s.length() > 1 and s[0] == s[0].to_upper() and s.substr(1) == s.substr(1).to_lower():
		s = s[0].to_lower() + s.substr(1)
	var out := ""
	var c := ""
	var v := ""
	var f := ""
	for ch in s:
		var key: String = ch if KEY.has(ch) else ch.to_lower()
		if not KEY.has(key):
			out += _syl(c, v, f) + ch
			c = ""
			v = ""
			f = ""
			continue
		var j: String = KEY[key]
		if JUNG.contains(j):
			if v == "":
				v = j
			elif f == "":
				if V2.has(v + j):
					v = V2[v + j]
				else:
					out += _syl(c, v, "")
					c = ""
					v = j
			else:
				# 받침이 다음 글자의 첫소리로 넘어간다 (겹받침이면 뒤의 것만)
				var keep := ""
				var move := f
				for pair in F2:
					if F2[pair] == f:
						keep = pair[0]
						move = pair[1]
				out += _syl(c, v, keep)
				c = move
				v = j
				f = ""
		else:
			if v == "":
				if c != "":
					out += c
				c = j
			elif c == "":
				out += v
				v = ""
				c = j
			elif f == "":
				if j in ["ㄸ", "ㅃ", "ㅉ"]:
					out += _syl(c, v, "")
					c = j
					v = ""
				else:
					f = j
			elif F2.has(f + j):
				f = F2[f + j]
			else:
				out += _syl(c, v, f)
				c = j
				v = ""
				f = ""
	return out + _syl(c, v, f)


static func _syl(c: String, v: String, f: String) -> String:
	if v == "":
		return c
	if c == "":
		return v + f
	var ci := CHO.find(c)
	var vi := JUNG.find(v)
	var fi := JONG.find(f)
	if ci < 0 or vi < 0 or fi < 0:
		return c + v + f
	return String.chr(0xAC00 + (ci * 21 + vi) * 28 + fi)


## 영어 문장에서 아는 말을 찾아 한국어 낱말로. 모르면 "".
static func english(text: String) -> String:
	if _re.is_empty():
		for e in EN:
			_re.append([RegEx.create_from_string("(?i)" + str(e[0])), e[1]])
	var s := " " + text.to_lower().replace("’", "'") + " "
	var out := ""
	for e in _re:
		if (e[0] as RegEx).search(s) != null:
			out += str(e[1])
	# 온도: 24 degrees, set it to 24
	var m := RegEx.create_from_string("(\\d{2})\\s*(degrees?|deg|°c?|celsius|c\\b)").search(s)
	if m == null:
		m = RegEx.create_from_string("(set|make|put)\\s+(it\\s+)?(to\\s+)?(\\d{2})").search(s)
		if m != null:
			out += m.get_string(4) + "도"
	else:
		out += m.get_string(1) + "도"
	return out
