extends Node
## Coins, collection and settings. Saved to user://save.json.

signal changed

const MAX_COINS := 15
const COIN_CAP := 99
const REGEN := 20.0
const LAMPS := 5
const SET_BONUS := 10
const DAILY := 5
## 시간 선물: the coin changer gives this many coins once an hour.
const HOURLY := 5
const HOUR := 3600.0
## Coins found on the floor: silver 1, gold 3.
const FLOOR_SILVER := 1
const FLOOR_GOLD := 3
const DEV_GIFT := 20
## How many kinds you need in your collection to get past each door behind the STAFF door.
const GATES := {"staff": 8, "down": 15, "up": 25, "dev": 40}
const SETTINGS := ["sens", "sens10", "bgm", "sfx", "full", "quality", "frame", "q_user", "q_auto", "region", "mic_dev", "out_dev", "mic_gain", "voice_vol", "env", "vol_v"]
## Places one can pick in 설정 when the automatic location is wrong: name, latitude, longitude.
const REGIONS := [["서울", 37.5665, 126.978], ["부산", 35.1796, 129.0756], ["대구", 35.8714, 128.6014], ["인천", 37.4563, 126.7052],
	["광주", 35.1595, 126.8526], ["대전", 36.3504, 127.3845], ["울산", 35.5384, 129.3114], ["세종", 36.48, 127.289],
	["수원", 37.2636, 127.0286], ["고양", 37.6584, 126.832], ["성남", 37.42, 127.1265], ["용인", 37.2411, 127.1776],
	["춘천", 37.8813, 127.7298], ["원주", 37.3422, 127.9202], ["강릉", 37.7519, 128.8761], ["청주", 36.6424, 127.489],
	["천안", 36.8151, 127.1139], ["전주", 35.8242, 127.148], ["목포", 34.8118, 126.3922], ["여수", 34.7604, 127.6622],
	["포항", 36.019, 129.3435], ["경주", 35.8562, 129.2247], ["안동", 36.5684, 128.7294], ["창원", 35.228, 128.6811],
	["진주", 35.18, 128.1076], ["제주", 33.4996, 126.5312], ["서귀포", 33.2541, 126.56]]
const CODE_HEAD := "GOLMOK-"
## Only salted hashes of the staff's e-mails are kept in the game (1.19.0: 다섯 사람).
const ADMIN_HASHES := ["1594ab5b0574128363869f57dadb72c8f64e5a2b56b9232949aad3e69bd66f34", "defc5b9d4b98c0a600812193018eff1c788c5d9eaeb8d9f3e362acb282585706",
	"2ac9741796ad539f1748326eac2e279131c7c4a2442d6232c53962e666ff6207", "12b5137ea5a14f2e143f70884fae4dcab31082c3bc61b4f9a1de08cdda662792",
	"73e1955833434785d0712103f43c847cb794f6d7b4e5f8595f12013cf3b7c635"]
const GIFT_HEAD := "GOLMOKGIFT-"
const CAPSULE_PRICE := 2
const CARD_GIFT := 15
const ENDING_GIFT := 100
## 도감 milestones: [kinds, coins].
const MILES := [[50, 10], [100, 15], [150, 20], [200, 25], [250, 30], [300, 40]]
## 음식 도감 보상 (1.14.0): [먹어 본 가짓수, 코인]. 0 = 다 모았을 때.
const FOOD_MILES := [[5, 5], [10, 10], [15, 15], [20, 20], [25, 25], [30, 30], [0, 50]]
## 오늘의 할 일 (1.14.0): id → [kind, 몇 번, 글, 열려 있어야 하는 문]. 하루에 셋을 고른다.
const TODO := {
	"t_play": ["play", 3, "인형 뽑기 3판 하기", ""],
	"t_win": ["win", 1, "인형 1개 뽑기", ""],
	"t_eat": ["eat", 2, "골목에서 2번 사 먹기", ""],
	"t_super": ["super", 1, "골목 슈퍼에서 하나 사 먹기", ""],
	"t_photo": ["photo", 1, "사진 1장 찍기", ""],
	"t_capsule": ["capsule", 1, "캡슐 뽑기 1번 하기", ""],
	"t_street": ["street", 1, "골목에 나가 보기", ""],
	"t_detail": ["detail", 2, "인형 자세히 보기 2번", ""],
	"t_dex": ["dex", 1, "전체 도감 펴 보기", ""],
	"t_cctv": ["cctv", 1, "상황실 카메라 보기", "up"],
	"t_replay": ["replay", 1, "상황실 녹화 다시 보기", "up"],
	"t_punch": ["punch", 1, "2층 펀치 세기 1번", "up"],
	"t_rhythm": ["rhythm", 1, "2층 박자 맞추기 1번", "up"],
}
const TODO_GIFT := 3
const TODO_ALL := 5
## 도장 카드 goals: id → [kind, how many, text]. A card takes 10 of them.
const GOALS := {
	"win3": ["win", 3, "인형 3개 뽑기"],
	"win5": ["win", 5, "인형 5개 뽑기"],
	"play10": ["play", 10, "10판 해 보기"],
	"streak2": ["streak", 2, "연속으로 2번 뽑기"],
	"new3": ["new_kind", 3, "처음 보는 인형 3종"],
	"egg3": ["new_egg", 3, "새 계란 3종 모으기"],
	"lucky": ["lucky_win", 1, "행운 램프로 뽑기"],
	"today": ["today_win", 1, "오늘의 기계에서 뽑기"],
	"rare": ["rare_win", 1, "드문 인형 뽑기"],
	"ltd": ["ltd_win", 1, "2층 한정 인형 뽑기"],
	"machines": ["machines", 4, "1층 기계 네 대 다 해 보기"],
	"photo3": ["photo", 3, "사진 3장 찍기"],
	"capsule2": ["capsule", 2, "캡슐 뽑기 2번"],
	"detail5": ["detail", 5, "인형 자세히 보기 5번"],
	"practice": ["practice", 1, "연습 모드로 한 판"],
	"receipt": ["receipt", 1, "내 기록 영수증 뽑기"],
	"exchange": ["exchange", 1, "겹친 인형 바꾸기"],
	"room": ["room", 1, "내 방에 인형 놓기"],
	"gift": ["gift", 1, "인형 선물하기 · 받기"],
}
## 꾸미기 가게: id → [kind, name, price, value]. Price 0 is what you start with.
const SHOP := {
	"claw_silver": ["claw", "은색", 0, "#00000000"],
	"claw_pink": ["claw", "분홍", 15, "#f29ab4"],
	"claw_black": ["claw", "검정", 15, "#2a2c31"],
	"claw_gold": ["claw", "금색", 30, "#e2b84a"],
	"wall_cream": ["wall", "크림", 0, "#e9dcc6"],
	"wall_sky": ["wall", "하늘", 10, "#cfe3f2"],
	"wall_mint": ["wall", "민트", 10, "#cdebdc"],
	"wall_pink": ["wall", "분홍", 10, "#f6d6de"],
	"rug_blue": ["rug", "파랑", 0, "#6d8fa8"],
	"rug_yellow": ["rug", "노랑", 8, "#e8c45a"],
	"rug_check": ["rug", "빨강 체크", 12, "#c8323d"],
	"lamp_warm": ["lamp", "따뜻한 등", 0, "#ffe9c8"],
	"lamp_star": ["lamp", "별빛 등", 20, "#bcd2ff"],
}
const SHOP_KIND := {"claw": "집게 색", "wall": "내 방 벽지", "rug": "내 방 러그", "lamp": "내 방 조명"}

var path := "user://save.json"
var data: Dictionary = {}
var _tick_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			path = "user://save_test.json"
	load_data()


func now() -> float:
	return Time.get_unix_time_from_system()


## Days since 1970 in local time.
func today() -> int:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	return floori((now() + bias * 60.0) / 86400.0)


func date_of(day: int) -> String:
	var d := Time.get_date_dict_from_unix_time(day * 86400)
	return "%04d.%02d.%02d" % [d.year, d.month, d.day]


func mobile() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")


func defaults() -> Dictionary:
	var miss := {}
	for k in Plush.SETS:
		miss[k] = 0
	return {
		"v": 3, "coins": MAX_COINS, "coin_t": now(), "owned": {}, "plays": 0, "wins": 0,
		"miss": miss, "done": [], "sens": 1, "bgm": 85, "sfx": 80, "env": 80, "vol_v": 1,
		"full": false, "quality": 1 if mobile() else 2, "frame": 0, "practice": false, "m_off": 0, "region": "", "sens10": 5, "hour_t": 0.0,
		"first": {}, "stats": {}, "streak": 0, "best": 0, "day": 0, "days": 0, "opened": [], "dev": false,
		"card": {}, "cards": 0, "room": {}, "bought": [], "style": {"claw": "claw_silver", "wall": "wall_cream", "rug": "rug_blue", "lamp": "lamp_warm"},
		"gifts_in": [], "staff_got": {}, "food": {}, "food_mile": [], "todo": {}, "free": false, "mile": [], "complete": false, "q_user": false, "q_auto": false, "big": [], "drinks": [], "punch": 0, "rhythm": 0, "locker": 0, "account": "", "login_asked": false, "uid": "", "rt": "", "owner": "", "login_wait": {}, "agree": {}, "t": 0.0, "intro_seen": 0, "nick": "", "look": "", "look_asked": false, "start_multi": false, "mic_dev": "Default", "out_dev": "Default", "mic_gain": 50, "voice_vol": 70, "tag_font": 0, "tag_col": 0, "rb_tag": false, "pa_voice": 0, "voice_listen": true,
	}


## 1.19.0: 운영진 이름표는 무지개색으로 시작한다 (한 번만; 설정에서 다른 색으로 바꿀 수 있다)
func rainbow_once() -> void:
	if is_admin() and not bool(data.get("rb_tag", false)):
		data.rb_tag = true
		data.tag_col = Together.TAG_COLORS.size() - 1
		save()


func _num(v: Variant, def: float) -> float:
	if v is float or v is int:
		return float(v)
	return def


func load_data() -> void:
	Plush.ensure_eggs()
	Plush.set_egg_day(today())
	data = defaults()
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if j is Dictionary:
				_read(j)
	tick()


func _read(d: Dictionary) -> void:
	data.coins = clampi(int(_num(d.get("coins"), MAX_COINS)), 0, COIN_CAP)
	data.free = d.get("free", false) == true
	data.intro_seen = clampi(int(_num(d.get("intro_seen"), 0)), 0, 99)
	data.nick = Together.clean_nick(str(d.get("nick", "")))
	var lk := str(d.get("look", ""))
	data.look = lk if (lk == "dog" or Plush.has_id(lk) or Plush.is_staff(lk)) else ""
	data.voice_listen = d.get("voice_listen", true) != false
	data.look_asked = d.get("look_asked", false) == true
	data.start_multi = d.get("start_multi", false) == true
	data.mic_dev = str(d.get("mic_dev", "Default")).left(160)
	data.out_dev = str(d.get("out_dev", "Default")).left(160)
	# 1.23.0: 소리 크기는 0–100 (전에는 0–10이라 예전 기록은 열 배로)
	var vk := 1 if int(_num(d.get("vol_v"), 0)) >= 1 else 10
	for q: Array in [["mic_gain", 5], ["voice_vol", 7], ["bgm", 6], ["sfx", 8]]:
		data[q[0]] = clampi(int(_num(d.get(q[0]), q[1] * (10 if vk == 1 else 1))) * vk, 0, 100)
	data.env = clampi(int(_num(d.get("env"), int(data.sfx))), 0, 100)
	data.vol_v = 1
	data.tag_font = clampi(int(_num(d.get("tag_font"), 0)), 0, Together.TAG_FONTS.size() - 1)
	data.tag_col = clampi(int(_num(d.get("tag_col"), 0)), 0, Together.TAG_COLORS.size() - 1)
	data.rb_tag = d.get("rb_tag", false) == true
	data.pa_voice = clampi(int(_num(d.get("pa_voice"), 0)), 0, 40)
	data.coin_t = _num(d.get("coin_t"), now())
	data.plays = maxi(0, int(_num(d.get("plays"), 0)))
	data.wins = maxi(0, int(_num(d.get("wins"), 0)))
	var m: Variant = d.get("miss", 0)
	if m is Dictionary:
		for k in Plush.SETS:
			data.miss[k] = clampi(int(_num((m as Dictionary).get(k), 0)), 0, LAMPS)
	else:
		data.miss.land = clampi(int(_num(m, 0)), 0, LAMPS)
	var dn: Variant = d.get("done", [])
	if dn is Array:
		for k in (dn as Array):
			if k is String and Plush.SETS.has(k) and not data.done.has(k):
				data.done.append(k)
	data.sens = clampi(int(_num(d.get("sens"), 1)), 0, 2)
	data.sens10 = clampi(int(_num(d.get("sens10"), [3, 5, 8][data.sens])), 1, 10)
	data.hour_t = _num(d.get("hour_t"), 0.0)
	data.full = bool(d.get("full", false))
	data.quality = clampi(int(_num(d.get("quality"), data.quality)), 0, 2)
	data.frame = clampi(int(_num(d.get("frame"), 0)), 0, 3)
	data.practice = bool(d.get("practice", false))
	data.region = str(d.get("region", ""))
	if data.region != "" and not REGIONS.any(func(r: Array) -> bool: return str(r[0]) == data.region):
		data.region = ""
	var o: Variant = d.get("owned", {})
	if o is Dictionary:
		for k in (o as Dictionary):
			if k is String and Plush.has_id(k):
				data.owned[k] = clampi(int(_num(o[k], 0)), 0, 99999)
	var fs: Variant = d.get("first", {})
	if fs is Dictionary:
		var re := RegEx.create_from_string("^\\d{4}\\.\\d{2}\\.\\d{2}$")
		for k in (fs as Dictionary):
			if k is String and Plush.has_id(k) and fs[k] is String and re.search(str(fs[k])) != null:
				data.first[k] = str(fs[k])
	var st: Variant = d.get("stats", {})
	if st is Dictionary:
		for k in (st as Dictionary):
			var v: Variant = st[k]
			if k is String and Plush.SETS.has(k) and v is Array and (v as Array).size() == 2:
				data.stats[k] = [maxi(0, int(_num(v[0], 0))), maxi(0, int(_num(v[1], 0)))]
	data.streak = maxi(0, int(_num(d.get("streak"), 0)))
	data.best = maxi(int(data.streak), int(_num(d.get("best"), 0)))
	data.day = maxi(0, int(_num(d.get("day"), 0)))
	data.days = maxi(0, int(_num(d.get("days"), 0)))
	var op: Variant = d.get("opened", [])
	if op is Array:
		for k in (op as Array):
			if k is String and GATES.has(k) and not data.opened.has(k):
				data.opened.append(k)
	data.dev = bool(d.get("dev", false))
	var acc := str(d.get("account", "")).strip_edges().to_lower()
	data.account = acc if acc.length() <= 120 and acc.contains("@") else ""
	data.login_asked = bool(d.get("login_asked", false))
	var uid := str(d.get("uid", ""))
	data.uid = uid if uid.length() <= 128 and RegEx.create_from_string("^[A-Za-z0-9]*$").search(uid) != null else ""
	var rt := str(d.get("rt", ""))
	data.rt = rt if rt.length() <= 4096 and data.uid != "" else ""
	# 1.28.0: 이 기록이 어느 계정의 것인지 (다른 계정이나 게스트의 기록이면 로그인할 때 계정 기록을 바탕으로 합친다)
	var ow := str(d.get("owner", data.uid))
	data.owner = ow if ow.length() <= 128 and RegEx.create_from_string("^[A-Za-z0-9]*$").search(ow) != null else ""
	var ag: Variant = d.get("agree", {})
	if ag is Dictionary and str((ag as Dictionary).get("v", "")).length() in range(1, 21):
		data.agree = {"v": str(ag.v), "t": _num(ag.get("t"), 0.0)}
	data.t = _num(d.get("t"), 0.0)
	data.q_user = bool(d.get("q_user", false))
	data.q_auto = bool(d.get("q_auto", false))
	data.complete = bool(d.get("complete", false))
	data.cards = maxi(0, int(_num(d.get("cards"), 0)))
	var cd: Variant = d.get("card", {})
	if cd is Dictionary and (cd as Dictionary).get("goals") is Array:
		var goals: Array = []
		for g in (cd.goals as Array):
			if g is String and GOALS.has(g) and not goals.has(g):
				goals.append(g)
		if goals.size() == 10:
			var prog := {}
			var pg: Variant = cd.get("prog", {})
			if pg is Dictionary:
				for k in (pg as Dictionary):
					if k is String and GOALS.has(k):
						prog[k] = clampi(int(_num(pg[k], 0)), 0, int(GOALS[k][1]))
			var seen: Array = []
			var sn: Variant = cd.get("seen", [])
			if sn is Array:
				for v in (sn as Array):
					if (v is int or v is float) and int(v) >= 1 and int(v) <= 4 and not seen.has(int(v)):
						seen.append(int(v))
			data.card = {"no": maxi(1, int(_num(cd.get("no"), 1))), "goals": goals, "prog": prog, "seen": seen}
	var rm: Variant = d.get("room", {})
	if rm is Dictionary:
		for k in (rm as Dictionary):
			if str(k).is_valid_int() and int(str(k)) >= 0 and int(str(k)) < 40 and rm[k] is String and Plush.has_id(rm[k]):
				data.room[str(int(str(k)))] = rm[k]
	var bt: Variant = d.get("bought", [])
	if bt is Array:
		for k in (bt as Array):
			if k is String and SHOP.has(k) and not data.bought.has(k):
				data.bought.append(k)
	var sty: Variant = d.get("style", {})
	if sty is Dictionary:
		for kind in data.style:
			var v2: Variant = (sty as Dictionary).get(kind)
			if v2 is String and SHOP.has(v2) and SHOP[v2][0] == kind and (int(SHOP[v2][2]) == 0 or data.bought.has(v2)):
				data.style[kind] = v2
	var gi: Variant = d.get("gifts_in", [])
	if gi is Array:
		for k in (gi as Array):
			if k is String and k.length() <= 16:
				data.gifts_in.append(k)
	var sg: Variant = d.get("staff_got", {})
	if sg is Dictionary:
		for k in (sg as Dictionary):
			if k is String and Plush.is_staff(k):
				data.staff_got[k] = clampi(int(_num(sg[k], 0)), 0, 999)
	var fd: Variant = d.get("food", {})
	if fd is Dictionary:
		for k in (fd as Dictionary):
			if k is String and Food.has(k):
				data.food[k] = clampi(int(_num(fd[k], 0)), 0, 9999)
	for k in ["big", "drinks"]:
		var bl: Variant = d.get(k, [])
		if bl is Array:
			for v in (bl as Array):
				if v is String and str(v).length() <= 32 and not (data[k] as Array).has(v) and (k == "drinks" or Plush.has_id(v)):
					(data[k] as Array).append(v)
	data.punch = clampi(int(_num(d.get("punch"), 0)), 0, 999)
	data.rhythm = clampi(int(_num(d.get("rhythm"), 0)), 0, 100)
	data.locker = maxi(0, int(_num(d.get("locker"), 0)))
	var ml: Variant = d.get("mile", [])
	if ml is Array:
		for k in (ml as Array):
			if (k is int or k is float) and not data.mile.has(int(k)):
				data.mile.append(int(k))
	var fm: Variant = d.get("food_mile", [])
	if fm is Array:
		for k in (fm as Array):
			if (k is int or k is float) and not data.food_mile.has(int(k)):
				data.food_mile.append(int(k))
	var td: Variant = d.get("todo", {})
	if td is Dictionary and td.get("ids") is Array and td.get("prog") is Dictionary:
		var ids: Array = []
		for k in (td.ids as Array):
			if k is String and TODO.has(k) and not ids.has(k):
				ids.append(k)
		if ids.size() == 3:
			var prog := {}
			for k in (td.prog as Dictionary):
				if k is String and TODO.has(k):
					prog[k] = clampi(int(_num(td.prog[k], 0)), 0, 99)
			data.todo = {"day": int(_num(td.get("day"), 0)), "ids": ids, "prog": prog, "all": td.get("all", false) == true}


func save() -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(tmp, path)


func _keep_settings() -> Dictionary:
	var keep := {}
	for k in SETTINGS:
		keep[k] = data.get(k)
	return keep


## Clears the game record but keeps the player's settings.
func reset() -> void:
	var keep := _keep_settings()
	data = defaults()
	for k in keep:
		if keep[k] != null:
			data[k] = keep[k]
	save()
	changed.emit()


func _process(delta: float) -> void:
	_tick_t += delta
	if _tick_t >= 1.0:
		_tick_t = 0.0
		tick()


## Adds the coins that grew back while time passed. Bonus coins above 10 are kept.
func tick() -> void:
	var t := now()
	if int(data.coins) >= MAX_COINS:
		data.coin_t = t
		return
	var el: float = t - float(data.coin_t)
	if el < 0.0:
		data.coin_t = t
		return
	var n := int(el / REGEN)
	if n > 0:
		data.coins = mini(MAX_COINS, int(data.coins) + n)
		data.coin_t = float(data.coin_t) + n * REGEN
		if int(data.coins) >= MAX_COINS:
			data.coin_t = t
		save()
		changed.emit()


func next_coin() -> float:
	if int(data.coins) >= MAX_COINS:
		return 0.0
	return maxf(0.0, REGEN - (now() - float(data.coin_t)))


func spend() -> bool:
	tick()
	if bool(data.free):
		data.coins = COIN_CAP
		data.plays = int(data.plays) + 1
		save()
		changed.emit()
		return true
	if int(data.coins) <= 0:
		return false
	if int(data.coins) == MAX_COINS:
		data.coin_t = now()
	data.coins = int(data.coins) - 1
	data.plays = int(data.plays) + 1
	save()
	changed.emit()
	return true


func give_coins(n: int) -> void:
	data.coins = mini(COIN_CAP, int(data.coins) + n)
	save()
	changed.emit()


## The first visit of the day gives a few coins. Returns true when it did.
func daily() -> bool:
	var t := today()
	if int(data.day) == t:
		return false
	data.day = t
	data.days = int(data.days) + 1
	data.coins = mini(COIN_CAP, int(data.coins) + DAILY)
	save()
	changed.emit()
	return true


func _stat(s: String) -> Array:
	if not data.stats.has(s):
		data.stats[s] = [0, 0]
	return data.stats[s]


## One real (not practice) play on a machine of set s has finished.
func add_result(s: String, win: bool) -> void:
	var st := _stat(s)
	st[0] = int(st[0]) + 1
	if win:
		data.streak = int(data.streak) + 1
		data.best = maxi(int(data.best), int(data.streak))
	else:
		data.streak = 0
	save()


## Returns the set id when this win completes a set for the first time, else "".
func add_win(id: String) -> String:
	data.owned[id] = int(data.owned.get(id, 0)) + 1
	data.wins = int(data.wins) + 1
	if not data.first.has(id):
		data.first[id] = date_of(today())
	var s := Plush.set_of(Plush.by_id(id))
	var st := _stat(s)
	st[1] = int(st[1]) + 1
	data.miss[s] = 0
	var done := ""
	if not data.done.has(s) and kinds(s) == Plush.in_set(s).size():
		data.done.append(s)
		data.coins = mini(COIN_CAP, int(data.coins) + SET_BONUS)
		done = s
	save()
	changed.emit()
	return done


func miss(s: String) -> int:
	return int(data.miss.get(s, 0))


func add_miss(s: String) -> void:
	data.miss[s] = mini(LAMPS, miss(s) + 1)
	save()
	changed.emit()


func clear_miss(s: String) -> void:
	data.miss[s] = 0
	save()
	changed.emit()


func kinds(s := "") -> int:
	var n := 0
	for k in data.owned:
		if int(data.owned[k]) > 0 and (s == "" or Plush.set_of(Plush.by_id(k)) == s):
			n += 1
	return n


func gate_open(g: String) -> bool:
	return kinds() >= int(GATES[g])


## Doors that opened since we last looked; each is reported once.
func new_gates() -> Array:
	var out: Array = []
	for g in GATES:
		if gate_open(g) and not data.opened.has(g):
			data.opened.append(g)
			out.append(g)
	if out.size() > 0:
		save()
	return out


# --- duplicates ------------------------------------------------------------------

## [extra plushes, coins they are worth]. A rare one is worth 5 coins, the rest 2.
func dupes() -> Array:
	var n := 0
	var c := 0
	for k in data.owned:
		var extra := int(data.owned[k]) - 1
		if extra > 0:
			n += extra
			c += extra * (5 if Plush.rare(Plush.by_id(k)) else 2)
	return [n, c]


## Trades every duplicate for coins and keeps one of each. Returns [plushes, coins given].
func exchange() -> Array:
	var d := dupes()
	if int(d[0]) <= 0:
		return [0, 0]
	for k in data.owned:
		if int(data.owned[k]) > 1:
			data.owned[k] = 1
	var before := int(data.coins)
	data.coins = mini(COIN_CAP, before + int(d[1]))
	save()
	changed.emit()
	return [d[0], int(data.coins) - before]


## 경품 교환소: takes n duplicates, always from the plush you have most of. False when there are too few.
func spend_dupes(n: int) -> bool:
	if int(dupes()[0]) < n:
		return false
	for i in n:
		var best := ""
		var bn := 1
		for k in data.owned:
			if int(data.owned[k]) > bn:
				bn = int(data.owned[k])
				best = k
		data.owned[best] = bn - 1
	save()
	changed.emit()
	return true


# --- moving a record between devices ---------------------------------------------------

func export_code() -> String:
	var d := data.duplicate(true)
	for k in SETTINGS:
		d.erase(k)
	d.erase("account")
	d.erase("login_asked")
	d.erase("uid")
	d.erase("rt")
	d.erase("owner")
	d.erase("login_wait")
	d.erase("practice")
	var raw := JSON.stringify(d).to_utf8_buffer()
	var z := raw.compress(FileAccess.COMPRESSION_GZIP)
	var b := Marshalls.raw_to_base64(z)
	return CODE_HEAD + b + "-" + b.sha256_text().substr(0, 8)


## Reads a code made by export_code. Returns the record it holds, or {} when the code is broken.
func parse_code(code: String) -> Dictionary:
	var c := code.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	if not c.begins_with(CODE_HEAD):
		return {}
	c = c.substr(CODE_HEAD.length())
	var cut := c.rfind("-")
	if cut <= 0:
		return {}
	var b := c.substr(0, cut)
	if b.sha256_text().substr(0, 8) != c.substr(cut + 1):
		return {}
	var z := Marshalls.base64_to_raw(b)
	if z.is_empty():
		return {}
	var raw := z.decompress_dynamic(4 * 1024 * 1024, FileAccess.COMPRESSION_GZIP)
	if raw.is_empty():
		return {}
	var j: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if not (j is Dictionary):
		return {}
	var keep := data
	data = defaults()
	_read(j)
	var out := data
	data = keep
	return out


## Replaces the record with one read by parse_code, keeping this device's settings.
func apply_record(rec: Dictionary) -> void:
	var keep := _keep_settings()
	var me := [data.get("account", ""), data.get("login_asked", false), data.get("uid", ""), data.get("rt", ""), data.get("agree", {}), data.get("owner", "")]
	data = rec.duplicate(true)
	data.account = me[0]
	data.login_asked = me[1]
	data.uid = me[2]
	data.rt = me[3]
	data.owner = me[5]
	data.agree = me[4]  # 동의는 이 기기에서 한 것만 (다른 기기의 동의로 대신하지 않는다)
	for k in keep:
		if keep[k] != null:
			data[k] = keep[k]
	data.practice = false
	save()
	changed.emit()


func total() -> int:
	return Plush.TYPES.size()


## Pays for something that isn't a play (캡슐 뽑기).
func pay(n: int) -> bool:
	tick()
	if bool(data.free):
		return true
	if int(data.coins) < n:
		return false
	if int(data.coins) >= MAX_COINS and int(data.coins) - n < MAX_COINS:
		data.coin_t = now()
	data.coins = int(data.coins) - n
	save()
	changed.emit()
	return true


## Adds a plush that did not come out of a claw machine (capsule, gift). Returns a completed set or "".
func add_item(id: String) -> String:
	data.owned[id] = int(data.owned.get(id, 0)) + 1
	if not data.first.has(id):
		data.first[id] = date_of(today())
	var s := Plush.set_of(Plush.by_id(id))
	var done := ""
	if not data.done.has(s) and kinds(s) == Plush.in_set(s).size():
		data.done.append(s)
		data.coins = mini(COIN_CAP, int(data.coins) + SET_BONUS)
		done = s
	save()
	changed.emit()
	return done


## 도감 milestones reached since we last looked: [[kinds, coins], ...]; their coins are given here.
func new_miles() -> Array:
	var out: Array = []
	var k := kinds()
	for m in MILES:
		if k >= int(m[0]) and not data.mile.has(int(m[0])):
			data.mile.append(int(m[0]))
			data.coins = mini(COIN_CAP, int(data.coins) + int(m[1]))
			out.append(m)
	if out.size() > 0:
		save()
		changed.emit()
	return out


## 음식 도감 보상이 새로 생긴 것: [[가짓수, 코인], ...]. 코인은 여기서 준다.
func food_miles() -> Array:
	var out: Array = []
	var k := Food.tried()
	var total := Food.ITEMS.size()
	for m in FOOD_MILES:
		var need := int(m[0]) if int(m[0]) > 0 else total
		if k >= need and not data.food_mile.has(int(m[0])):
			data.food_mile.append(int(m[0]))
			data.coins = mini(COIN_CAP, int(data.coins) + int(m[1]))
			out.append([need, int(m[1])])
	if out.size() > 0:
		save()
		changed.emit()
	return out


## 다음 음식 도감 보상: [가짓수, 코인], 다 받았으면 [].
func food_next() -> Array:
	for m in FOOD_MILES:
		if not data.food_mile.has(int(m[0])):
			return [int(m[0]) if int(m[0]) > 0 else Food.ITEMS.size(), int(m[1])]
	return []


# --- 오늘의 할 일 (1.14.0) -------------------------------------------------------------------

## 오늘의 할 일 셋. 날이 바뀌면 새로 고른다 (같은 날에는 어느 기기에서나 같은 셋).
func todo() -> Dictionary:
	var t := today()
	var td: Dictionary = data.todo
	if int(td.get("day", -1)) != t or (td.get("ids", []) as Array).size() != 3:
		var pool: Array = []
		for k in TODO:
			var g := str(TODO[k][3])
			if g == "" or gate_open(g):
				pool.append(k)
		var rng := RandomNumberGenerator.new()
		rng.seed = t * 92821 + 7
		for i in range(pool.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var tmp: Variant = pool[i]
			pool[i] = pool[j]
			pool[j] = tmp
		data.todo = {"day": t, "ids": pool.slice(0, 3), "prog": {}, "all": false}
		save()
	return data.todo


func todo_done(id: String) -> bool:
	return int((todo().prog as Dictionary).get(id, 0)) >= int(TODO[id][1])


func todo_left() -> int:
	var n := 0
	for id in todo().ids:
		if not todo_done(id):
			n += 1
	return n


## Something happened that a 할 일 may count. Returns {"done": [글], "all": bool}; coins given here.
func todo_event(kind: String, n := 1) -> Dictionary:
	var td := todo()
	var done: Array = []
	for id in td.ids:
		if str(TODO[id][0]) != kind or todo_done(id):
			continue
		td.prog[id] = mini(int(td.prog.get(id, 0)) + n, int(TODO[id][1]))
		if todo_done(id):
			done.append(str(TODO[id][2]))
			data.coins = mini(COIN_CAP, int(data.coins) + TODO_GIFT)
	var all := false
	if done.size() > 0 and not bool(td.all) and todo_left() == 0:
		all = true
		td.all = true
		data.coins = mini(COIN_CAP, int(data.coins) + TODO_ALL)
	if done.size() > 0:
		save()
		changed.emit()
	return {"done": done, "all": all}


## True once, the first time every plush in the game has been collected.
func just_completed() -> bool:
	if bool(data.complete) or kinds() < total():
		return false
	data.complete = true
	data.coins = mini(COIN_CAP, int(data.coins) + ENDING_GIFT)
	save()
	changed.emit()
	return true


# --- 도장 카드 ---------------------------------------------------------------------

func card() -> Dictionary:
	if (data.card as Dictionary).is_empty():
		_new_card(1)
	return data.card


func _new_card(no: int) -> void:
	var pool: Array = GOALS.keys()
	if not gate_open("up"):
		pool.erase("ltd")
	if not gate_open("staff"):
		pool.erase("room")
	var rng := RandomNumberGenerator.new()
	rng.seed = no * 7717 + 3
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var goals: Array = pool.slice(0, 10)
	var order: Array = GOALS.keys()
	goals.sort_custom(func(a: String, b: String) -> bool: return order.find(a) < order.find(b))
	data.card = {"no": no, "goals": goals, "prog": {}, "seen": []}


func goal_done(g: String) -> bool:
	return int(card().prog.get(g, 0)) >= int(GOALS[g][1])


## Something happened that a goal may count. Returns {"stamped": [goal texts], "full": bool}.
## value: for "streak" the current streak, for "machines" the machine number.
func card_event(kind: String, n := 1, value := -1) -> Dictionary:
	var c := card()
	var stamped: Array = []
	for g in c.goals:
		var gd: Array = GOALS[g]
		if gd[0] != kind or goal_done(g):
			continue
		var p := int(c.prog.get(g, 0))
		match kind:
			"streak":
				p = maxi(p, value)
			"machines":
				if value >= 1 and value <= 4 and not (c.seen as Array).has(value):
					(c.seen as Array).append(value)
				p = (c.seen as Array).size()
			_:
				p += n
		c.prog[g] = mini(p, int(gd[1]))
		if goal_done(g):
			stamped.append(gd[2])
	var full := false
	if stamped.size() > 0:
		full = true
		for g in c.goals:
			if not goal_done(g):
				full = false
		if full:
			data.cards = int(data.cards) + 1
			data.coins = mini(COIN_CAP, int(data.coins) + CARD_GIFT)
			_new_card(int(c.no) + 1)
	save()
	if stamped.size() > 0:
		changed.emit()
	return {"stamped": stamped, "full": full}


# --- 꾸미기 가게 -----------------------------------------------------------------------

func owns(item: String) -> bool:
	return int(SHOP[item][2]) == 0 or data.bought.has(item)


## Buys (if needed) and uses an item. Returns "" or why it failed.
func use_item(item: String) -> String:
	if not owns(item):
		if not pay(int(SHOP[item][2])):
			return "코인이 모자라요"
		data.bought.append(item)
	data.style[SHOP[item][0]] = item
	save()
	changed.emit()
	return ""


func style_color(kind: String) -> Color:
	return Color(str(SHOP[data.style[kind]][3]))


# --- 인형 선물 ---------------------------------------------------------------------------

## Makes a gift code for one spare plush and takes that plush out of the collection.
func gift_code(id: String) -> String:
	if int(data.owned.get(id, 0)) < 2:
		return ""
	var nonce := "%08x" % (randi() & 0x7fffffff)
	var body := Marshalls.utf8_to_base64(JSON.stringify({"id": id, "n": nonce, "d": today()}))
	data.owned[id] = int(data.owned[id]) - 1
	save()
	changed.emit()
	return GIFT_HEAD + body + "-" + (body + "golmok").sha256_text().substr(0, 8)


## Reads a gift code. Returns {"id", "n"}, {"used": true} when already received here, or {} when broken.
func parse_gift(code: String) -> Dictionary:
	var c := code.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	if not c.begins_with(GIFT_HEAD):
		return {}
	c = c.substr(GIFT_HEAD.length())
	var cut := c.rfind("-")
	if cut <= 0:
		return {}
	var body := c.substr(0, cut)
	if (body + "golmok").sha256_text().substr(0, 8) != c.substr(cut + 1):
		return {}
	var j: Variant = JSON.parse_string(Marshalls.base64_to_utf8(body))
	if not (j is Dictionary) or not (j.get("id") is String) or not (Plush.has_id(j.id) or Plush.is_staff(j.id)) or not (j.get("n") is String):
		return {}
	if (data.gifts_in as Array).has(j.n):
		return {"used": true}
	return {"id": j.id, "n": j.n}


func take_gift(g: Dictionary) -> String:
	data.gifts_in.append(g.n)
	if (data.gifts_in as Array).size() > 300:
		data.gifts_in = (data.gifts_in as Array).slice(-300)
	if Plush.is_staff(g.id):
		data.staff_got[g.id] = int(data.staff_got.get(g.id, 0)) + 1
		save()
		changed.emit()
		return ""
	return add_item(g.id)


## 운영진 인형을 가졌는지: 운영진 계정이거나 운영진 선물 코드로 받았을 때.
func staff_has(id: String) -> bool:
	return is_admin() or int(data.staff_got.get(id, 0)) > 0


## Seconds until the coin changer's hourly gift is ready (0 = ready now).
func hour_left() -> float:
	return maxf(0.0, float(data.hour_t) + HOUR - now())


func take_hourly() -> int:
	if hour_left() > 0.0:
		return 0
	data.hour_t = now()
	var before := int(data.coins)
	data.coins = mini(COIN_CAP, before + HOURLY)
	save()
	changed.emit()
	return int(data.coins) - before


## Back to the default settings (the record is not touched).
func reset_settings() -> void:
	data.bgm = 85
	data.sfx = 80
	data.env = 80
	data.sens10 = 5
	data.frame = 0
	data.full = false
	data.quality = 1 if mobile() else 2
	data.q_user = false
	save()


# --- 로그인 · 관리자 ----------------------------------------------------------------------

static func valid_email(e: String) -> bool:
	var re := RegEx.create_from_string("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")
	return e.length() <= 120 and re.search(e) != null


func is_admin() -> bool:
	return dev_view or str(data.account) != "" and ("golmok-admin:" + str(data.account)).sha256_text() in ADMIN_HASHES


## 1.23: 이 게임을 만든 사람의 계정인지 (첫 번째 해시). 운영진이 다르게 말을 건다.
var dev_view := false  # 자동 점검에서만 켠다


func is_dev() -> bool:
	return dev_view or str(data.account) != "" and ("golmok-admin:" + str(data.account)).sha256_text() == ADMIN_HASHES[0]


## Signs in on this device. Returns "" or why not.
func login(email: String) -> String:
	var e := email.strip_edges().to_lower()
	if not valid_email(e):
		return "이메일 주소를 다시 확인해 주세요"
	data.account = e
	data.login_asked = true
	if is_admin():
		admin_grant()
	save()
	changed.emit()
	return ""


## 이용약관과 개인정보 안내의 판. 내용이 바뀌면 날짜를 올린다: 로그인한 사람에게 다시 묻는다.
const POLICY := "2026-12-16"


## 지금 판의 약관 · 개인정보 안내에 동의했는지 (1.19.0). 동의하기 전에는 기록을 온라인에 보내지 않는다.
func agreed() -> bool:
	return str((data.agree as Dictionary).get("v", "")) == POLICY


func agree() -> void:
	data.agree = {"v": POLICY, "t": floorf(Time.get_unix_time_from_system())}
	save()


func logout() -> void:
	data.agree = {}
	data.account = ""
	data.uid = ""
	data.rt = ""
	save()
	changed.emit()


## Admin: every plush in the collection at once (no rewards or ending for it).
func admin_grant() -> void:
	var day := date_of(today())
	for t in Plush.TYPES:
		if int(data.owned.get(t.id, 0)) <= 0:
			data.owned[t.id] = 1
		if not data.first.has(t.id):
			data.first[t.id] = day
	for s in Plush.SETS:
		if not data.done.has(s):
			data.done.append(s)
	for m in MILES:
		if not data.mile.has(int(m[0])):
			data.mile.append(int(m[0]))
	for g in GATES:
		if not data.opened.has(g):
			data.opened.append(g)
	data.complete = true
	save()
	changed.emit()


# --- 코인 선물 -------------------------------------------------------------------------

const CODE_ABC := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"


## A short coin gift code like CN-10-K3M9QZ-1A2B3C. The coins leave this account
## (admins: any amount, nothing leaves). "" when there are not enough coins.
func coin_gift_code(n: int) -> String:
	if n <= 0 or n > COIN_CAP:
		return ""
	var admin := is_admin() or bool(data.free)
	if not admin:
		tick()
		if int(data.coins) < n:
			return ""
	var nonce := ""
	for i in 6:
		nonce += CODE_ABC[randi() % CODE_ABC.length()]
	var body := "%d-%s" % [n, nonce]
	if not admin:
		if int(data.coins) >= MAX_COINS and int(data.coins) - n < MAX_COINS:
			data.coin_t = now()
		data.coins = int(data.coins) - n
		save()
		changed.emit()
	return "CN-" + body + "-" + (body + "golmok-coin").sha256_text().substr(0, 6).to_upper()


## Reads a coin gift code. {"coins", "n"}, {"used": true}, or {} when it is not one.
func parse_coin_gift(code: String) -> Dictionary:
	var c := code.strip_edges().to_upper().replace(" ", "").replace("\n", "").replace("\r", "")
	var parts := c.split("-")
	if parts.size() != 4 or parts[0] != "CN" or not parts[1].is_valid_int():
		return {}
	var body := parts[1] + "-" + parts[2]
	if (body + "golmok-coin").sha256_text().substr(0, 6).to_upper() != parts[3]:
		return {}
	var n := int(parts[1])
	if n <= 0 or n > COIN_CAP:
		return {}
	if (data.gifts_in as Array).has("c" + parts[2]):
		return {"used": true}
	return {"coins": n, "n": "c" + parts[2]}


## The owner's code (only its hash is kept here): coins never run out, and every plush is in the 도감.
## 1.24.2: 운영진 인형과 음식까지 전체 도감을 모두 채운다.
const OWNER_CODE := "2a69a025f678000276e6a69186836774d5f2dcdf0fb814d4448ec6b788fe70d1"


func owner_code(code: String) -> bool:
	var c := code.strip_edges().replace(" ", "").to_upper()
	if (c + "golmok-owner").sha256_text() != OWNER_CODE:
		return false
	data.free = true
	data.coins = COIN_CAP
	for s in Plush.SETS:
		for t in Plush.in_set(s):
			if int(data.owned.get(t.id, 0)) <= 0:
				data.owned[t.id] = 1
			if not data.first.has(t.id):
				data.first[t.id] = date_of(today())
		if not data.done.has(s):
			data.done.append(s)
	for t in Plush.STAFF:
		if int(data.staff_got.get(t.id, 0)) <= 0:
			data.staff_got[t.id] = 1
	for t in Food.ITEMS:
		if int(data.food.get(t.id, 0)) <= 0:
			data.food[t.id] = 1
	for m in FOOD_MILES:  # 코인은 이미 무한이라 음식 도감 보상은 받은 것으로
		if not data.food_mile.has(int(m[0])):
			data.food_mile.append(int(m[0]))
	save()
	changed.emit()
	return true


## False when the coins would go over the cap; the code stays unused then.
func take_coin_gift(g: Dictionary) -> bool:
	if int(data.coins) + int(g.coins) > COIN_CAP:
		return false
	data.gifts_in.append(g.n)
	if (data.gifts_in as Array).size() > 300:
		data.gifts_in = (data.gifts_in as Array).slice(-300)
	give_coins(int(g.coins))
	return true


## Admin: a gift code for any plush, as many as wanted; nothing leaves the collection.
func gift_code_admin(id: String) -> String:
	if not is_admin() or not (Plush.has_id(id) or Plush.is_staff(id)):
		return ""
	var nonce := "%08x%04x" % [randi() & 0x7fffffff, randi() & 0xffff]
	var body := Marshalls.utf8_to_base64(JSON.stringify({"id": id, "n": nonce, "d": today()}))
	return GIFT_HEAD + body + "-" + (body + "golmok").sha256_text().substr(0, 8)
