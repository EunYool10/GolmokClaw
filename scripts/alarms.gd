extends RefCounted
## 1.26.2: 상황실이 아는 지금의 이상. EPS실 (ACB · 발전기 · ATS · UPS · 배수 펌프 · 누전 경보기 · 비상 조명 · 통신 단자함),
## 분전반 차단기, 화재 발신기 · 스프링클러 시험 밸브, 화장실 비상벨, 3.5층 전기, 멈춘 기계.
## 무전 · 대화 · 전화가 같은 목록을 보고 대답하고 ("EPS실 문제 있는 것 같아 확인해 줘"), 끌 수 있는 것은
## 상황실에서 원격으로 끄거나 되돌린다 ("꺼 줘", "올려 줘"). 새로 생긴 큰 이상은 무전으로 먼저 알린다 (watch).
## 이 파일은 class_name 없이 쓰는 곳에서 preload 한다.

## 이상에 대한 말인지 (곳 이름)
const PLACE := "eps|이피에스|전기실|전기|배전|acb|에이씨비|ats|에이티에스|발전기|ups|유피에스|배터리|펌프|집수정|배수|누전|비상조명|비상등|분전반|차단기|브레이커|발신기|화재|스프링클러|밸브|소화전|비상벨|정전|단자함|3.5층|회의구역"
## 이상에 대한 말인지 (일)
const TROUBLE := "문제|이상있|이상없|이상한|이상해|고장|경보|알림|알람|울려|울리|울린|삐소리|삐삐|사이렌|꺼졌|나갔|안들어|안켜|어두워|무슨일|뭔일|별일"
## 끄거나 되돌려 달라는 말
const FIX := "꺼|끄|끈|해제|멈춰|멈추|멈춰줘|정지|세워|복구|되돌|돌려|올려|올리|고쳐|고치|해결|리셋|초기화|처리|잠가|잠그|투입|넣어|켜줘|살려"
## 모두
const ALL := "전부|모두|싹다|전체|몽땅|다꺼|다끄|다해제|다멈|다복구|다처리"
## 끌까요? 하고 물은 뒤의 대답
const YES := "^(응|네|예|그래|ㅇㅇ|웅|좋아|부탁|해줘|ㅇㅋ|오케이|그렇게|당연)"

var main: Node
var _seen := {}
var _re := {}
## 끌 수 있는 이상을 말해 준 때 (그 뒤 90초 안의 "꺼 줘" · "응"은 그것을 끄라는 말)
var _asked_t := -1000.0
## 그때 말해 준 것 ("응"은 이것만 끈다)
var _last: Array = []


static func _sec() -> float:
	return Time.get_ticks_msec() / 1000.0


func _init(m: Node) -> void:
	main = m


func _has(s: String, p: String) -> bool:
	if not _re.has(p):
		var r := RegEx.new()
		r.compile(p)
		_re[p] = r
	return (_re[p] as RegEx).search(s) != null


## 지금의 이상: {id, place, what, fix (원격으로 하는 일, "" = 원격으로 못 함), keys, big (먼저 알릴 만한 것)}
func now() -> Array:
	var out: Array = []
	var fl: Floors = main.floors
	if fl == null:
		return out
	var e2: Floors.Eps2 = fl.eps2
	if e2 != null:
		if not e2.acb:
			var how := "발전기 전기로 버티는 중이에요" if e2.supplied and e2.ats == 1 else ("곧 발전기가 스스로 돌아요" if not e2.gen_run else "발전기가 돌고 있어요")
			out.append({"id": "acb", "place": "EPS실 저압 배전반", "what": "ACB가 차단돼 상용 전원이 끊겼어요. " + how, "fix": "ACB 다시 투입", "keys": "acb|에이씨비|배전|상용|정전|전원|전기", "big": true})
		if e2.gen_run and e2.acb:
			out.append({"id": "gen", "place": "EPS실 발전기 감시반", "what": "비상 발전기가 " + ("냉각 운전 중이에요" if e2._cool_t > 0.0 else "돌고 있어요"), "fix": "발전기 정지", "keys": "발전기|엔진|제너레이터", "big": false})
		if e2.ats == 1 and e2.acb:
			out.append({"id": "ats", "place": "EPS실 자동 전환 개폐기", "what": "ATS가 발전 전원 쪽에 있어요", "fix": "ATS 상용 전원으로 전환", "keys": "ats|에이티에스|전환", "big": false})
		if e2.ups_test > 0.0:
			out.append({"id": "ups", "place": "EPS실 UPS", "what": "UPS 배터리 시험 중이에요 (%d초 남음)" % ceili(e2.ups_test), "fix": "UPS 시험 멈춤", "keys": "ups|유피에스|배터리", "big": false})
		if e2.pump_on:
			out.append({"id": "pump", "place": "EPS실 집수정", "what": "배수 펌프가 돌고 있어요 · 수위 %d%%" % roundi(e2.level), "fix": "배수 펌프 정지", "keys": "펌프|집수정|배수|수위|물", "big": false})
		elif e2.level >= 80.0:
			out.append({"id": "lvl", "place": "EPS실 집수정", "what": "집수정 수위가 높아요 · %d%%%s" % [roundi(e2.level), "" if e2.supplied else " (정전이라 펌프가 못 돌아요)"], "fix": "배수 펌프 운전" if e2.supplied else "", "keys": "펌프|집수정|배수|수위|물", "big": true})
		if e2.eld_t > 0.0:
			out.append({"id": "eld", "place": "EPS실 누전 경보기", "what": "누전 경보기가 울리고 있어요", "fix": "누전 경보 멈춤", "keys": "누전|경보기|삐", "big": true})
		if e2.em_test > 0.0:
			out.append({"id": "em", "place": "EPS실 비상 조명반", "what": "비상 조명 시험 중이에요 (일반 등이 꺼져 있어요)", "fix": "비상 조명 시험 끝냄", "keys": "비상조명|비상등|조명|어두", "big": false})
		if e2.mdf_open:
			out.append({"id": "mdf", "place": "EPS실 통신 단자함", "what": "통신 단자함 문이 열려 있어요", "fix": "", "keys": "단자함|통신", "big": false})
		if e2.kvm_open:
			out.append({"id": "kvm", "place": "EPS실 통신 랙", "what": "콘솔 서랍이 나와 있어요", "fix": "", "keys": "랙|콘솔|서랍|서버", "big": false})
	var ep: EpsRoom = fl.eps
	if ep != null:
		var dn := ep.down()
		if not dn.is_empty():
			var names: Array = []
			for k: int in dn:
				names.append(ep._name(k))
			out.append({"id": "brk", "place": "EPS실 분전반", "what": "%s 차단기가 내려가 있어요" % ", ".join(names), "fix": "내려간 차단기 올림", "keys": "분전반|차단기|브레이커|회로|전등|조명|불|에어컨|냉난방|전기", "big": true})
		if ep.alarm_btn:
			out.append({"id": "fire", "place": "화재 발신기", "what": "발신기가 눌려 화재 경보가 울리고 문이 모두 열려 있어요", "fix": "화재 경보 복구", "keys": "발신기|화재|불|비상|사이렌|경보", "big": false})
		if ep.valve_open or ep.alarm_valve:
			out.append({"id": "valve", "place": "EPS실 스프링클러 알람 밸브", "what": "시험 밸브가 열려 " + ("경보가 울리고 있어요" if ep.alarm_valve else "압력이 내려가고 있어요"), "fix": "시험 밸브 잠금", "keys": "밸브|스프링클러|압력|소방", "big": true})
		if ep.hyd_open:
			out.append({"id": "hyd", "place": "EPS실 옥내 소화전", "what": "소화전 문이 열려 있어요", "fix": "", "keys": "소화전", "big": false})
	if fl.wc != null:
		var rg: Array = fl.wc.ringing()
		for r: Array in rg:
			out.append({"id": "bell:" + str(r[0]), "place": str(r[0]), "what": "%s 비상벨이 울려요" % str(r[1]), "fix": "비상벨 끔", "keys": "화장실|비상벨|벨|호출", "big": true})
	var w35: Object = fl.fx.get("w35")
	if w35 != null and not bool(w35.get("mains")):
		out.append({"id": "w35", "place": "3.5층 회의 구역", "what": "전기가 끊겨 불과 화면이 꺼져 있어요 (3층 차단기나 상황실 스위치)", "fix": "", "keys": "3.5층|회의구역|회의실", "big": false})
	var off := 0
	for m: Machine in main.machines:
		if m.off:
			off += 1
	if off > 0:
		out.append({"id": "mach", "place": "뽑기 기계", "what": "기계 %d대가 멈춰 있어요" % off, "fix": "", "keys": "기계|뽑기", "big": false})
	return out


## 이상에 대한 말이면 대답 (끄라는 말이면 끄고 나서), 아니면 "". s: 붙여 쓴 말
func answer(s: String) -> String:
	s = s.to_lower().replace(" ", "")
	var place := _has(s, PLACE)
	var all := now()
	if not place and not _has(s, TROUBLE):
		# 방금 끌까요? 하고 물었으면 "꺼 줘" · "응"은 그것을 끄라는 말
		if _sec() - _asked_t < 90.0 and (_has(s, FIX) or _has(s, YES)):
			_asked_t = -1000.0
			var ids := _last.duplicate()
			return _fix(all.filter(func(a: Dictionary) -> bool: return ids.is_empty() or ids.has(str(a.id))), false)
		return ""
	# 물은 곳에 해당하는 것만 (곳을 말하지 않았거나 EPS실 전체를 말하면 그 범위 모두)
	var eps_all := _has(s, "eps|이피에스|전기실")
	var hit: Array = []
	for a: Dictionary in all:
		if _has(s, str(a.keys)) or (eps_all and str(a.place).begins_with("EPS실")):
			hit.append(a)
	if hit.is_empty() and (not place or _has(s, ALL)):
		hit = all
	var fix := _has(s, FIX) and not _has(s, "고장났|고장난|꺼졌|나갔|왜꺼|왜멈|안켜")
	if fix:
		return _fix(hit, eps_all)
	if hit.is_empty():
		return _fine(s, eps_all)
	var lines: Array = []
	for i in hit.size():
		var a: Dictionary = hit[i]
		lines.append(("%s %s: %s" % ["①②③④⑤⑥⑦⑧⑨"[mini(i, 8)], a.place, a.what]) if hit.size() > 1 else "%s: %s" % [a.place, a.what])
	var can_l: Array = []
	for a: Dictionary in hit:
		if str(a.fix) != "":
			can_l.append(str(a.fix))
	var can := can_l.size()
	var head := "상황실 화면으로 확인했어요. 지금 %d가지예요. " % hit.size() if hit.size() > 1 else "상황실 화면으로 확인했어요. "
	var tail := ""
	if can > 0:
		tail = " 상황실에서 원격으로 할 수 있어요 (%s). \"해 줘\"라고 하면 바로 할게요." % ", ".join(can_l)
		_asked_t = _sec()
		_last = hit.map(func(a: Dictionary) -> String: return str(a.id))
	elif hit.size() > 0:
		tail = " 이건 현장에서 직접 손봐야 해요."
	return head + " / ".join(lines) + "." + tail


## 끌 수 있는 것을 끈다
func _fix(hit: Array, eps_all: bool) -> String:
	var done: Array = []
	var left: Array = []
	var fl: Floors = main.floors
	for a: Dictionary in hit:
		if str(a.fix) == "":
			left.append(str(a.place))
			continue
		_do(str(a.id))
		done.append(str(a.fix))
		if fl.ctrl != null:
			fl.ctrl._log_add("원격 · " + str(a.fix))
	if done.is_empty():
		if left.is_empty():
			return "지금은 꺼야 할 게 없어요. %s 모두 정상이에요." % ("EPS실 장비" if eps_all else "상황실 화면에 뜬 경보는")
		return "그건 여기서 원격으로는 못 해요. %s은 현장에서 직접 봐 주세요." % ", ".join(left)
	var s := "네, 상황실에서 원격으로 처리했어요: " + ", ".join(done) + "."
	if not left.is_empty():
		s += " %s은 현장에서 직접 봐 주세요." % ", ".join(left)
	return s


## 원격으로 하는 일
func _do(id: String) -> void:
	var fl: Floors = main.floors
	var e2: Floors.Eps2 = fl.eps2
	var ep: EpsRoom = fl.eps
	match id:
		"acb":
			if not e2.acb and not e2._acb_busy:
				e2._acb_use()
		"gen":
			if e2.gen_run:
				e2._gen_use()
		"ats":
			if e2.ats == 1:
				e2._ats_use()
		"ups":
			e2.ups_test = 0.0
		"pump":
			e2.pump_on = false
		"lvl":
			if e2.supplied:
				e2.pump_on = true
				e2._event("배수 펌프 원격 운전")
		"eld":
			e2.eld_t = 0.001
		"em":
			e2.em_test = 0.001
		"brk":
			ep.raise()
		"fire":
			if ep.alarm_btn:
				ep.alarm_press(true, ep.alarm_at)
		"valve":
			if ep.valve_open:
				ep.valve(true)
			else:
				ep.alarm_valve = false
				ep._ring()
		_:
			if id.begins_with("bell:"):
				var nm := id.substr(5)
				for i in fl.wc.rooms.size():
					if fl.wc.title(i) == nm:
						fl.wc.bell_off(i)
	if e2 != null:
		e2._vis()
		e2._displays()


## 이상이 없을 때: 물은 곳의 지금 상태를 짧게
func _fine(s: String, eps_all: bool) -> String:
	var fl: Floors = main.floors
	var e2: Floors.Eps2 = fl.eps2
	if (eps_all or _has(s, "acb|배전|발전기|ups|펌프|집수정|누전|정전|전기")) and e2 != null:
		return "방금 상황실 화면으로 봤는데 EPS실은 이상 없어요. ACB 투입, ATS 상용, 발전기 대기, UPS 배터리 %d%%, 집수정 수위 %d%%예요." % [roundi(e2.ups_batt), roundi(e2.level)]
	if _has(s, "화장실|비상벨"):
		return "화장실 비상벨은 지금 울리는 곳이 없어요."
	if _has(s, "화재|불|발신기|스프링클러|밸브|경보"):
		return "화재 경보는 조용해요. 발신기와 스프링클러 밸브 모두 정상이에요."
	return "상황실 화면에는 지금 이상이 없어요. 카메라, EPS실, 화장실 비상벨 모두 조용해요."


## 새로 생긴 큰 이상을 한 번씩 알린다 ("" = 없음). Comms가 몇 초마다 부른다.
func watch() -> String:
	var cur := {}
	var news: Array = []
	for a: Dictionary in now():
		cur[str(a.id)] = true
		if bool(a.big) and not _seen.has(str(a.id)):
			news.append(a)
	_seen = cur
	if news.is_empty():
		return ""
	var a: Dictionary = news[0]
	var s := "경보 · %s: %s." % [a.place, a.what]
	if str(a.fix) != "":
		s += " 원격으로 처리할까요? (%s) \"해 줘\"라고 하면 바로 할게요." % str(a.fix)
		_asked_t = _sec()
		_last = [str(a.id)]
	return s
