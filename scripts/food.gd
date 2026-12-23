class_name Food
extends RefCounted
## 음식 도감 (1.13.0): 골목 포장마차와 가게 앞 자판기에서 사 먹은 것, 2층 쉼터 자판기 음료.
## Save.data.food = {id: 먹은 횟수}. 쉼터 음료는 예전 기록(Save.data.drinks)에 있어도 먹어 본 것으로 친다.
## 전체 도감의 "음식" 칸에 나오고, 그림은 mesh() 가 Mk 부품으로 만든다.
## 1.14.0: 포장마차의 계절 메뉴(season) · 시간 메뉴(time), 골목 슈퍼(spot = 진열대마다 다른 메뉴).

const WHERE := {"cart": "골목 포장마차", "svend": "가게 앞 자판기", "lounge": "2층 쉼터 자판기", "super": "골목 슈퍼", "noodle": "모퉁이 국수"}
## 골목 슈퍼 안의 자리 → 메뉴 이름. 메뉴 쪽 이름은 "su_" + 자리.
const SPOTS := {"snack": "과자 진열대", "fridge": "음료 냉장고", "case": "삼각김밥 칸", "ramen": "컵라면 · 뜨거운 물", "ice": "아이스크림 냉동고"}
const SEASON := {"spring": [3, 4, 5], "summer": [6, 7, 8], "autumn": [9, 10, 11], "winter": [12, 1, 2]}
const SEASON_NAME := {"spring": "봄", "summer": "여름", "autumn": "가을", "winter": "겨울"}
## 시간 메뉴: [시작 시, 끝 시) — 밤은 자정을 넘어간다.
const TIME := {"morning": [6, 11], "night": [20, 4]}
const TIME_NAME := {"morning": "아침 6시~11시", "night": "밤 8시~새벽 4시"}
## 시험용: 0 / -1 이 아니면 이 달 · 이 시각으로 친다.
static var force_month := 0
static var force_hour := -1

const ITEMS := [
	{"id": "food_odeng", "name": "오뎅", "where": "cart", "price": 1, "taste": "뜨끈하고 쫄깃해요",
		"desc": "꼬치에 꽂아 국물에 담가 둔 오뎅이에요. 간장을 살짝 찍어 먹어요."},
	{"id": "food_spicy", "name": "매운 오뎅", "where": "cart", "price": 1, "taste": "맵지만 자꾸 손이 가요",
		"desc": "고춧가루 국물에 담가 둔 빨간 오뎅이에요."},
	{"id": "food_tteok", "name": "떡볶이", "where": "cart", "price": 2, "taste": "달콤 매콤해요",
		"desc": "넓은 철판에서 졸인 떡볶이 한 접시예요. 오뎅 한 조각이 같이 나와요."},
	{"id": "food_sundae", "name": "순대", "where": "cart", "price": 2, "taste": "소금에 찍으니 고소해요",
		"desc": "김이 나는 찜통에서 꺼내 바로 썰어 준 순대예요."},
	{"id": "food_gimmari", "name": "김말이 튀김", "where": "cart", "price": 1, "taste": "바삭바삭해요",
		"desc": "당면을 김으로 말아 튀긴 김말이예요. 떡볶이 국물에 찍어 먹어도 맛있어요."},
	{"id": "food_soup", "name": "오뎅 국물", "where": "cart", "price": 0, "taste": "속이 따뜻해져요",
		"desc": "종이컵에 떠 주는 오뎅 국물이에요. 국물은 그냥 줘요."},
	{"id": "food_coffee", "name": "캔커피", "where": "svend", "price": 1, "taste": "달달하고 따뜻해요",
		"desc": "자판기 맨 위 칸의 따뜻한 캔커피예요."},
	{"id": "food_cola", "name": "콜라", "where": "svend", "price": 1, "taste": "톡 쏘고 달아요",
		"desc": "빨간 캔에 든 콜라예요."},
	{"id": "food_cider", "name": "사이다", "where": "svend", "price": 1, "taste": "시원하고 깔끔해요",
		"desc": "초록 캔에 든 맑은 사이다예요."},
	{"id": "food_ion", "name": "이온 음료", "where": "svend", "price": 1, "taste": "갈증이 싹 가셔요",
		"desc": "파란 띠를 두른 이온 음료 병이에요."},
	{"id": "food_orange", "name": "오렌지 주스", "where": "svend", "price": 1, "taste": "새콤하고 상큼해요",
		"desc": "작은 병에 든 오렌지 주스예요."},
	{"id": "food_banana", "name": "바나나 우유", "where": "svend", "price": 1, "taste": "달콤하고 부드러워요",
		"desc": "노란 종이팩에 든 바나나 우유예요."},
	{"id": "food_corn", "name": "옥수수 수염차", "where": "svend", "price": 1, "taste": "구수해요",
		"desc": "옥수수 수염으로 끓인 차를 병에 담았어요."},
	{"id": "food_water", "name": "생수", "where": "svend", "price": 1, "taste": "깨끗하고 시원해요",
		"desc": "투명한 병에 든 물이에요."},
	{"id": "food_barley", "name": "보리차", "where": "lounge", "price": 1, "drink": "barley",
		"desc": "2층 쉼터 자판기의 보리차예요. 구수하고 깔끔해요."},
	{"id": "food_apple", "name": "사과 주스", "where": "lounge", "price": 1, "drink": "apple",
		"desc": "2층 쉼터 자판기의 사과 주스예요. 새콤달콤해요."},
	{"id": "food_berry", "name": "딸기 우유", "where": "lounge", "price": 1, "drink": "berry",
		"desc": "2층 쉼터 자판기의 딸기 우유예요. 부드럽고 달콤해요."},
	{"id": "food_choco", "name": "초코 우유", "where": "lounge", "price": 1, "drink": "choco",
		"desc": "2층 쉼터 자판기의 초코 우유예요. 진하고 달아요."},
	{"id": "food_soda", "name": "탄산수", "where": "lounge", "price": 1, "drink": "soda",
		"desc": "2층 쉼터 자판기의 탄산수예요. 톡 쏘고 시원해요."},
	{"id": "food_rice", "name": "식혜", "where": "lounge", "price": 1, "drink": "rice",
		"desc": "2층 쉼터 자판기의 식혜예요. 밥알이 동동 떠 있어요."},
	{"id": "food_skewer", "name": "떡꼬치", "where": "cart", "price": 1, "season": "spring", "taste": "달짝지근하고 쫄깃해요",
		"desc": "봄에만 나오는 떡꼬치예요. 작은 떡을 꼬치에 꿰어 굽고 빨간 양념을 발랐어요."},
	{"id": "food_slush", "name": "슬러시", "where": "cart", "price": 1, "season": "summer", "taste": "머리가 띵할 만큼 시원해요",
		"desc": "여름에만 나오는 파란 슬러시예요. 빨대로 천천히 마셔요."},
	{"id": "food_chestnut", "name": "군밤", "where": "cart", "price": 2, "season": "autumn", "taste": "고소하고 포근해요",
		"desc": "가을에만 나오는 군밤이에요. 갈색 종이봉투에 담아 줘요."},
	{"id": "food_bungeo", "name": "붕어빵", "where": "cart", "price": 1, "season": "winter", "taste": "겉은 바삭, 속은 달콤한 팥이에요",
		"desc": "겨울에만 나오는 붕어빵이에요. 붕어 모양 틀에서 구워 팥을 넣었어요."},
	{"id": "food_hotteok", "name": "호떡", "where": "cart", "price": 1, "season": "winter", "taste": "꿀이 뜨거우니 조심해요",
		"desc": "겨울에만 나오는 호떡이에요. 속에 흑설탕 꿀이 들어 있어서 종이컵에 받쳐 줘요."},
	{"id": "food_toast", "name": "길거리 토스트", "where": "cart", "price": 2, "time": "morning", "taste": "달걀이 폭신하고 달콤해요",
		"desc": "아침에만 굽는 토스트예요. 버터에 구운 식빵 사이에 달걀부침과 양배추를 넣었어요."},
	{"id": "food_udon", "name": "우동", "where": "cart", "price": 2, "time": "night", "taste": "국물이 시원하고 면이 통통해요",
		"desc": "밤에만 끓여 주는 우동 한 그릇이에요. 어묵 한 장과 파를 올렸어요."},
	{"id": "food_chips", "name": "감자칩", "where": "super", "spot": "snack", "price": 1, "taste": "바삭하고 짭짤해요",
		"desc": "골목 슈퍼 과자 진열대의 감자칩 한 봉지예요."},
	{"id": "food_cookie", "name": "초코 과자", "where": "super", "spot": "snack", "price": 1, "taste": "달콤하고 부드러워요",
		"desc": "골목 슈퍼 과자 진열대의 초코 과자 한 상자예요. 동그란 과자가 들어 있어요."},
	{"id": "food_kimbap", "name": "삼각김밥", "where": "super", "spot": "case", "price": 1, "taste": "김이 바삭하고 밥이 든든해요",
		"desc": "골목 슈퍼 삼각김밥 칸의 참치마요 삼각김밥이에요. 비닐을 1, 2, 3 순서로 벗겨요."},
	{"id": "food_ramen", "name": "컵라면", "where": "super", "spot": "ramen", "price": 2, "taste": "후루룩, 국물까지 다 마셨어요",
		"desc": "골목 슈퍼에서 산 컵라면이에요. 계산대 옆 정수기에서 뜨거운 물을 붓고 3분 기다려요."},
	{"id": "food_yogurt", "name": "요구르트", "where": "super", "spot": "fridge", "price": 1, "taste": "새콤달콤 한 모금이에요",
		"desc": "골목 슈퍼 음료 냉장고의 작은 요구르트예요."},
	{"id": "food_milk", "name": "흰 우유", "where": "super", "spot": "fridge", "price": 1, "taste": "고소하고 시원해요",
		"desc": "골목 슈퍼 음료 냉장고의 흰 우유 한 팩이에요."},
	{"id": "food_icebar", "name": "막대 아이스크림", "where": "super", "spot": "ice", "price": 1, "taste": "사각사각 시원해요",
		"desc": "골목 슈퍼 앞 냉동고의 딸기 막대 아이스크림이에요."},
	{"id": "food_cone", "name": "콘 아이스크림", "where": "super", "spot": "ice", "price": 2, "taste": "바닐라에 초코가 듬뿍이에요",
		"desc": "골목 슈퍼 앞 냉동고의 콘 아이스크림이에요. 과자 콘 위에 초코를 뿌렸어요."},
	{"id": "food_tube", "name": "튜브 아이스크림", "where": "super", "spot": "ice", "price": 1, "taste": "쭉쭉 짜 먹어요",
		"desc": "골목 슈퍼 앞 냉동고의 포도맛 튜브 아이스크림이에요. 손으로 녹여 가며 짜 먹어요."},
	# 1.24.1: 큰길 모퉁이 국수
	{"id": "food_janchi", "name": "잔치국수", "where": "noodle", "price": 2, "taste": "국물이 시원하고 담백해요",
		"desc": "멸치 국물에 소면을 말고 애호박, 달걀 지단, 김 가루를 올렸어요."},
	{"id": "food_bibim", "name": "비빔국수", "where": "noodle", "price": 2, "taste": "새콤달콤하고 매콤해요",
		"desc": "고추장 양념에 비빈 소면 위에 오이채와 삶은 달걀 반쪽을 올렸어요."},
	{"id": "food_kal", "name": "칼국수", "where": "noodle", "price": 3, "taste": "면이 쫄깃하고 국물이 깊어요",
		"desc": "칼로 썬 굵은 면을 바지락 국물에 끓였어요. 김치 한 접시가 같이 나와요."},
	{"id": "food_kong", "name": "콩국수", "where": "noodle", "price": 3, "season": "summer", "taste": "고소하고 시원해요",
		"desc": "곱게 간 콩물에 소면을 말고 오이채를 얹었어요. 얼음을 동동 띄웠어요."},
	{"id": "food_gimbap", "name": "김밥 한 줄", "where": "noodle", "price": 1, "taste": "한 입에 쏙 들어가요",
		"desc": "단무지, 시금치, 달걀, 당근을 넣고 말아 썰었어요."},
	{"id": "food_mandu", "name": "찐만두", "where": "noodle", "price": 2, "taste": "속이 꽉 차 있어요",
		"desc": "찜기에서 막 꺼낸 고기만두 다섯 개예요. 간장에 찍어 먹어요."},
]

static var _cache := {}
static var _straw := true


static func has(id: String) -> bool:
	return not by_id(id).is_empty()


static func by_id(id: String) -> Dictionary:
	for t in ITEMS:
		if str(t.id) == id:
			var d: Dictionary = (t as Dictionary).duplicate()
			d["set"] = "food"
			return d
	return {}


static func items() -> Array:
	var out: Array = []
	for t in ITEMS:
		var d: Dictionary = (t as Dictionary).duplicate()
		d["set"] = "food"
		out.append(d)
	return out


## Everything sold at a place: "cart", "svend", "lounge", or a spot in the 골목 슈퍼 ("su_snack" …).
static func sold_at(where: String) -> Array:
	var out: Array = []
	for t in items():
		if where.begins_with("su_"):
			if str(t.where) == "super" and str(t.get("spot", "")) == where.substr(3):
				out.append(t)
		elif str(t.where) == where:
			out.append(t)
	return out


static func is_drink(t: Dictionary) -> bool:
	return str(t.get("where", "")) in ["svend", "lounge"] or str(t.get("spot", "")) == "fridge" or str(t.get("id", "")) in ["food_soup", "food_slush"]


static func month_now() -> int:
	return force_month if force_month > 0 else int(Time.get_datetime_dict_from_system().month)


static func hour_now() -> int:
	return force_hour if force_hour >= 0 else int(Time.get_datetime_dict_from_system().hour)


static func season_now() -> String:
	var m := month_now()
	for s in SEASON:
		if (SEASON[s] as Array).has(m):
			return str(s)
	return "winter"


static func _in_time(k: String, h: int) -> bool:
	var r: Array = TIME[k]
	if int(r[0]) < int(r[1]):
		return h >= int(r[0]) and h < int(r[1])
	return h >= int(r[0]) or h < int(r[1])


## Whether it is on sale right now (계절 메뉴 · 시간 메뉴; everything else always).
static func open_now(t: Dictionary) -> bool:
	if t.has("season"):
		return (SEASON[str(t.season)] as Array).has(month_now())
	if t.has("time"):
		return _in_time(str(t.time), hour_now())
	return true


## "겨울(12~2월)에만" / "밤 8시~새벽 4시에만" / "".
static func when(t: Dictionary) -> String:
	if t.has("season"):
		var ms: Array = SEASON[str(t.season)]
		return "%s(%d~%d월)에만" % [SEASON_NAME[str(t.season)], int(ms[0]), int(ms[2])]
	if t.has("time"):
		return str(TIME_NAME[str(t.time)]) + "에만"
	return ""


## The cart's 계절 · 시간 menu that is on now, for the little board ("겨울 메뉴\n붕어빵 1코인 …").
static func special_now() -> Array:
	var out: Array = []
	for t in sold_at("cart"):
		if (t.has("season") or t.has("time")) and open_now(t):
			out.append(t)
	return out


## How many times it was eaten (a lounge drink from before 1.13 counts once).
static func count(id: String) -> int:
	var n := int((Save.data.get("food", {}) as Dictionary).get(id, 0))
	var t := by_id(id)
	if n == 0 and t.has("drink") and (Save.data.get("drinks", []) as Array).has(str(t.drink)):
		return 1
	return n


static func tried() -> int:
	var n := 0
	for t in ITEMS:
		if count(str(t.id)) > 0:
			n += 1
	return n


## Records one more eaten; true when it was the first time.
static func eat(id: String) -> bool:
	if not has(id):
		return false
	var first := count(id) == 0
	var d: Dictionary = Save.data.get("food", {})
	d[id] = mini(int(d.get(id, 0)) + 1, 9999)
	Save.data.food = d
	Save.save()
	return first


static func place(t: Dictionary) -> String:
	var p := str(WHERE.get(str(t.get("where", "")), ""))
	if t.has("spot"):
		p += " " + str(SPOTS.get(str(t.spot), ""))
	var w := when(t)
	if w != "":
		p += " · " + w
	var price := int(t.get("price", 0))
	return p + (" · 코인 %d개" % price if price > 0 else " · 그냥 줘요")


# --- 그림 ---------------------------------------------------------------------------------------

## The food's own little model, merged into one mesh (dex icons). Faces +z, sits on y 0.
## "…_shelf": as it stands for sale (a carton without its straw yet).
static func mesh(id: String) -> ArrayMesh:
	if _cache.has(id):
		return _cache[id]
	var root := Node3D.new()
	_straw = not id.ends_with("_shelf")
	match id.trim_suffix("_shelf"):
		"food_odeng", "food_spicy":
			_skewer(root, Vector3.ZERO, Color("#d8a25e") if id == "food_odeng" else Color("#d2462a"))
		"food_tteok":
			_plate(root)
			var sauce := Mk.mat(Color("#c8321f"), 0.35)
			Mk.cyl(root, 0.075, 0.008, Vector3(0, 0.018, 0), sauce, Vector3.ZERO, -1.0, 24)
			for k in 7:
				var a := k * 0.9
				Mk.cyl(root, 0.011, 0.06, Vector3(cos(a) * 0.04, 0.03, sin(a) * 0.04), Mk.mat(Color("#e0532f"), 0.3), Vector3(90, rad_to_deg(a) + 30.0, 0), -1.0, 12)
			Mk.box(root, Vector3(0.05, 0.006, 0.035), Vector3(0.02, 0.042, -0.01), Mk.mat(Color("#d9a862"), 0.6), Vector3(0, 30, 8))
		"food_sundae":
			_plate(root)
			for k in 8:
				var a := k * 0.78
				Mk.cyl(root, 0.017, 0.012, Vector3(cos(a) * 0.045, 0.024, sin(a) * 0.045), Mk.mat(Color("#3a2630"), 0.5), Vector3(70, rad_to_deg(a), 0), -1.0, 14)
			Mk.cyl(root, 0.014, 0.008, Vector3(0.0, 0.02, 0.0), Mk.mat(Color("#efe9dc"), 0.7), Vector3.ZERO, -1.0, 12)
		"food_gimmari":
			Mk.box(root, Vector3(0.14, 0.003, 0.12), Vector3(0, 0.0015, 0), Mk.mat(Color("#f3ecd9"), 0.9))
			for k in 3:
				Mk.cap(root, 0.016, 0.1, Vector3(-0.035 + k * 0.035, 0.018, 0), Mk.mat(Color("#c98a3a"), 0.6), Vector3(90, 15.0 - k * 15.0, 0))
		"food_soup":
			_cup(root, Color("#f4f2ec"), Color("#c9a36a"))
		"food_coffee":
			_can(root, Color("#7a4a2a"), Color("#efe2c8"), 0.1)
		"food_cola":
			_can(root, Color("#c8262b"), Color("#f3f1ea"), 0.12)
		"food_cider":
			_can(root, Color("#3f9a52"), Color("#eef6ec"), 0.12)
		"food_ion":
			_bottle(root, Color("#d9ecf6"), Color("#2f6fd0"), Color("#2f6fd0"))
		"food_orange":
			_bottle(root, Color("#f29a2a"), Color("#f7f0e0"), Color("#e8742a"), 0.13)
		"food_banana":
			_carton(root, Color("#f3d34a"), Color("#fff6cc"))
		"food_corn":
			_bottle(root, Color("#c99a4f"), Color("#e5d36a"), Color("#3d7d3a"))
		"food_water":
			_bottle(root, Color(0.85, 0.93, 1.0, 0.6), Color("#d8ecfa"), Color("#2f6fd0"))
		"food_barley":
			_bottle(root, Color("#b9874a"), Color("#f2e6c8"), Color("#8a5a2a"))
		"food_apple":
			_carton(root, Color("#e5483f"), Color("#fbf3ea"))
		"food_berry":
			_carton(root, Color("#f39ab4"), Color("#fff1f5"))
		"food_choco":
			_carton(root, Color("#7a4a2f"), Color("#f4e8de"))
		"food_soda":
			_can(root, Color("#7fc8e8"), Color("#f3fbff"), 0.12)
		"food_rice":
			_can(root, Color("#e9d7a6"), Color("#7a5a2a"), 0.11)
		"food_skewer":
			Mk.cyl(root, 0.0028, 0.25, Vector3(0, 0.125, 0), Mk.mat(Color("#d9c08a"), 0.8), Vector3.ZERO, -1.0, 6)
			var sauce2 := Mk.mat(Color("#c42f1c"), 0.25)
			for k in 6:
				Mk.cyl(root, 0.0105, 0.05, Vector3(0, 0.045 + k * 0.022, 0), sauce2, Vector3(0, k * 30.0, 90), -1.0, 12)
			for k in 10:
				Mk.sph(root, 0.0022, Vector3((k % 3 - 1) * 0.012, 0.05 + k * 0.012, 0.0105), Mk.mat(Color("#f2e3b8"), 0.6), Vector3(1, 0.6, 0.6), 6)
		"food_slush":
			var cup := Mk.glass(Color(0.92, 0.95, 1.0, 0.35))
			Mk.cyl(root, 0.04, 0.12, Vector3(0, 0.06, 0), cup, Vector3.ZERO, 0.03, 22)
			Mk.cyl(root, 0.036, 0.1, Vector3(0, 0.054, 0), Mk.mat(Color("#2f7fe0"), 0.3), Vector3.ZERO, 0.027, 22)
			Mk.sph(root, 0.04, Vector3(0, 0.12, 0), Mk.glass(Color(0.92, 0.95, 1.0, 0.3)), Vector3(1, 0.55, 1), 18)
			Mk.cyl(root, 0.004, 0.17, Vector3(0.008, 0.16, 0), Mk.mat(Color("#e8453f"), 0.4), Vector3(0, 0, -8), -1.0, 8)
		"food_chestnut":
			var kraft := Mk.mat(Color("#b48a5a"), 0.9)
			Mk.box(root, Vector3(0.09, 0.08, 0.06), Vector3(0, 0.04, 0), kraft)
			Mk.box(root, Vector3(0.092, 0.012, 0.062), Vector3(0, 0.074, 0), Mk.mat(Color("#a27a4c"), 0.9))
			for k in 7:
				var cp := Vector3(-0.03 + (k % 4) * 0.02, 0.085 + int(k / 4.0) * 0.012, -0.012 + (k % 2) * 0.022)
				Mk.sph(root, 0.014, cp, Mk.mat(Color("#5a3320"), 0.45), Vector3(1, 0.85, 0.9), 12)
				Mk.sph(root, 0.008, cp + Vector3(0, 0.008, 0.004), Mk.mat(Color("#e9cf96"), 0.7), Vector3(1, 0.5, 0.8), 8)
		"food_bungeo":
			Mk.box(root, Vector3(0.15, 0.003, 0.1), Vector3(0, 0.0015, 0), Mk.mat(Color("#f3ecd9"), 0.9))
			var crust := Mk.mat(Color("#c8843a"), 0.55)
			Mk.sph(root, 0.045, Vector3(-0.012, 0.016, 0), crust, Vector3(1.0, 0.34, 0.62), 18)
			Mk.box(root, Vector3(0.035, 0.012, 0.045), Vector3(0.045, 0.012, 0), crust, Vector3(0, 0, 0))
			for k in 3:
				Mk.box(root, Vector3(0.002, 0.003, 0.03), Vector3(-0.03 + k * 0.014, 0.031, 0), Mk.mat(Color("#9a5a24"), 0.6), Vector3(0, 0, 0))
			Mk.sph(root, 0.004, Vector3(-0.045, 0.024, 0.012), Mk.mat(Color("#5a3010"), 0.4), Vector3.ONE, 8)
		"food_hotteok":
			Mk.cyl(root, 0.045, 0.06, Vector3(0, 0.03, 0), Mk.mat(Color("#f4f2ec"), 0.8), Vector3.ZERO, 0.035, 22)
			Mk.cyl(root, 0.052, 0.014, Vector3(0, 0.07, 0.006), Mk.mat(Color("#c98a3a"), 0.5), Vector3(62, 0, 0), -1.0, 24)
			Mk.cyl(root, 0.03, 0.002, Vector3(0, 0.076, 0.012), Mk.mat(Color("#8a4a1c"), 0.3), Vector3(62, 0, 0), -1.0, 18)
		"food_toast":
			Mk.box(root, Vector3(0.14, 0.003, 0.12), Vector3(0, 0.0015, 0), Mk.mat(Color("#f3ecd9"), 0.9))
			var bread := Mk.mat(Color("#e9c98a"), 0.8)
			Mk.soft(root, Vector3(0.1, 0.016, 0.1), Vector3(0, 0.01, 0), bread, 0.006)
			Mk.box(root, Vector3(0.096, 0.012, 0.096), Vector3(0, 0.024, 0), Mk.mat(Color("#f2c84a"), 0.5))
			Mk.box(root, Vector3(0.09, 0.008, 0.09), Vector3(0.004, 0.033, 0), Mk.mat(Color("#a9d16b"), 0.6))
			Mk.soft(root, Vector3(0.1, 0.016, 0.1), Vector3(0, 0.045, 0), bread, 0.006)
			Mk.box(root, Vector3(0.1, 0.002, 0.1), Vector3(0, 0.0535, 0), Mk.mat(Color("#c98a3a"), 0.6))
		"food_udon":
			Mk.cyl(root, 0.075, 0.05, Vector3(0, 0.025, 0), Mk.mat(Color("#2b2b30"), 0.4), Vector3.ZERO, 0.045, 28)
			Mk.cyl(root, 0.07, 0.004, Vector3(0, 0.046, 0), Mk.mat(Color("#c99a5a"), 0.2), Vector3.ZERO, -1.0, 28)
			for k in 9:
				Mk.cyl(root, 0.006, 0.08, Vector3(-0.03 + k * 0.007, 0.05, 0), Mk.mat(Color("#f3ecd9"), 0.5), Vector3(90, k * 17.0, 0), -1.0, 8)
			Mk.cyl(root, 0.022, 0.005, Vector3(0.02, 0.054, 0.02), Mk.mat(Color("#f3e9e6"), 0.6), Vector3(8, 0, 0), -1.0, 16)
			Mk.cyl(root, 0.012, 0.0055, Vector3(0.02, 0.0545, 0.02), Mk.mat(Color("#e87a96"), 0.6), Vector3(8, 0, 0), -1.0, 16)
			for k in 6:
				Mk.cyl(root, 0.004, 0.004, Vector3(-0.025 + k * 0.009, 0.053, -0.02 + (k % 2) * 0.01), Mk.mat(Color("#4f9a3a"), 0.6), Vector3.ZERO, -1.0, 8)
			for k in 2:
				Mk.cyl(root, 0.003, 0.2, Vector3(0.06, 0.06, -0.01 + k * 0.012), Mk.mat(Color("#c8a46a"), 0.7), Vector3(0, 0, 70), -1.0, 6)
		"food_chips":
			Goods.make(root, "bag", Vector3.ZERO, 1)
		"food_cookie":
			Goods.make(root, "box", Vector3.ZERO, 11)
			# the lid torn open, a few cookies on top
			for k in 3:
				Mk.cyl(root, 0.02, 0.01, Vector3(-0.04 + k * 0.04, 0.105, 0.0), Mk.mat(Color("#5a3320"), 0.55), Vector3(0, 0, 4.0 - k * 4.0), -1.0, 18)
		"food_kimbap":
			Goods.make(root, "kimbap", Vector3.ZERO, 0)
		"food_ramen":
			_cup(root, Color("#d8453f"), Color("#c9852f"))
			Mk.box(root, Vector3(0.05, 0.002, 0.045), Vector3(0.012, 0.094, -0.03), Mk.mat(Color("#e9e6dc"), 0.4, 0.5), Vector3(-55, 0, 0))
			for k in 2:
				Mk.cyl(root, 0.0028, 0.18, Vector3(0.0, 0.1, -0.006 + k * 0.012), Mk.mat(Color("#e8dcc0"), 0.7), Vector3(0, 0, 78), -1.0, 6)
		"food_yogurt":
			Mk.part(root, Goods.lathe(Goods.YAKULT, 18), Vector3.ZERO, Mk.mat(Color("#f3e4d2"), 0.3))
			Mk.cyl(root, 0.0155, 0.002, Vector3(0, 0.0755, 0), Mk.mat(Color("#d8453f"), 0.3, 0.6), Vector3.ZERO, -1.0, 18)
			Mk.part(root, Goods.lathe([Vector2(0.0198, 0.008), Vector2(0.0198, 0.022)], 18), Vector3.ZERO, Mk.mat(Color("#e8453f"), 0.5))
		"food_milk":
			Goods.make(root, "milk_s", Vector3.ZERO, 0)
			Mk.cyl(root, 0.003, 0.08, Vector3(0.012, 0.14, 0.014), Mk.mat(Color("#f2f2f2"), 0.4), Vector3(0, 0, -12), -1.0, 6)
		"food_icebar":
			Mk.box(root, Vector3(0.014, 0.06, 0.004), Vector3(0, 0.03, 0), Mk.mat(Color("#d9c08a"), 0.8))
			Mk.soft(root, Vector3(0.05, 0.1, 0.022), Vector3(0, 0.1, 0), Mk.mat(Color("#f08aa8"), 0.4), 0.01)
			Mk.soft(root, Vector3(0.052, 0.03, 0.024), Vector3(0, 0.135, 0), Mk.mat(Color("#f6d6de"), 0.4), 0.01)
		"food_cone":
			Mk.cyl(root, 0.03, 0.11, Vector3(0, 0.055, 0), Mk.mat(Color("#c98a3a"), 0.7), Vector3.ZERO, 0.004, 18)
			Mk.cyl(root, 0.031, 0.05, Vector3(0, 0.085, 0), Mk.mat(Color("#2f4f9a"), 0.5), Vector3.ZERO, 0.022, 18)
			Mk.sph(root, 0.032, Vector3(0, 0.118, 0), Mk.mat(Color("#f6efdc"), 0.5), Vector3(1, 0.8, 1), 18)
			Mk.sph(root, 0.03, Vector3(0, 0.128, 0), Mk.mat(Color("#5a3320"), 0.4), Vector3(1, 0.45, 1), 18)
		"food_tube":
			Mk.cap(root, 0.022, 0.13, Vector3(0, 0.065, 0), Mk.mat(Color("#7a4aa8"), 0.35))
			Mk.cyl(root, 0.012, 0.025, Vector3(0, 0.14, 0), Mk.mat(Color("#7a4aa8"), 0.35), Vector3.ZERO, 0.02, 12)
			Mk.box(root, Vector3(0.046, 0.03, 0.003), Vector3(0, 0.07, 0.022), Mk.mat(Color("#f4f1ea"), 0.5))
		"food_janchi":
			_bowl(root, Color("#f4f1ea"), Color("#d9b77a"))
			_noodles(root, Color("#f6f0e0"), 0.0035, 0.05)
			for k in 5:
				var a := k * 1.25
				Mk.box(root, Vector3(0.045, 0.004, 0.006), Vector3(cos(a) * 0.03, 0.062, sin(a) * 0.03), Mk.mat(Color("#5e9a3a"), 0.6), Vector3(0, rad_to_deg(a) + 90.0, 0))
				Mk.box(root, Vector3(0.04, 0.004, 0.006), Vector3(cos(a + 0.6) * 0.022, 0.064, sin(a + 0.6) * 0.022), Mk.mat(Color("#f2c838"), 0.6), Vector3(0, rad_to_deg(a), 0))
			Mk.box(root, Vector3(0.03, 0.003, 0.012), Vector3(0.0, 0.067, 0.0), Mk.mat(Color("#1f2a1f"), 0.7), Vector3(0, 30, 0))
		"food_bibim":
			_bowl(root, Color("#f4f1ea"), Color("#c8402a"))
			_noodles(root, Color("#e7a07a"), 0.0035, 0.05)
			Mk.sph(root, 0.03, Vector3(-0.006, 0.062, 0.0), Mk.mat(Color("#c8321f"), 0.35), Vector3(1, 0.45, 1), 16)
			for k in 6:
				Mk.box(root, Vector3(0.04, 0.005, 0.005), Vector3(0.025, 0.07, -0.02 + k * 0.007), Mk.mat(Color("#8fbf5a"), 0.5), Vector3(0, 20.0 + k * 6.0, 0))
			Mk.sph(root, 0.018, Vector3(-0.025, 0.072, 0.018), Mk.mat(Color("#f6f4ee"), 0.4), Vector3(1, 0.55, 1.2), 14)
			Mk.sph(root, 0.009, Vector3(-0.025, 0.079, 0.018), Mk.mat(Color("#f2b632"), 0.4), Vector3(1, 0.5, 1), 12)
		"food_kal":
			_bowl(root, Color("#3a3f44"), Color("#e2d6bc"))
			_noodles(root, Color("#efe6cf"), 0.006, 0.05)
			for k in 4:
				var a := k * 1.6 + 0.3
				Mk.sph(root, 0.012, Vector3(cos(a) * 0.04, 0.062, sin(a) * 0.04), Mk.mat(Color("#5a5048"), 0.5), Vector3(1.2, 0.5, 1), 10)
				Mk.sph(root, 0.007, Vector3(cos(a) * 0.04, 0.066, sin(a) * 0.04), Mk.mat(Color("#e8b08a"), 0.5), Vector3(1, 0.5, 1), 8)
			for k in 6:
				Mk.cyl(root, 0.004, 0.004, Vector3(-0.02 + k * 0.008, 0.066, 0.01 - (k % 2) * 0.012), Mk.mat(Color("#4f9a3a"), 0.5), Vector3.ZERO, -1.0, 8)
		"food_kong":
			_bowl(root, Color("#eef3f4"), Color("#efe4c8"))
			_noodles(root, Color("#f6f0e0"), 0.0035, 0.045)
			for k in 5:
				Mk.box(root, Vector3(0.04, 0.005, 0.005), Vector3(0.0, 0.066, -0.014 + k * 0.007), Mk.mat(Color("#8fbf5a"), 0.5), Vector3(0, k * 8.0, 0))
			for k in 2:
				Mk.box(root, Vector3(0.018, 0.016, 0.018), Vector3(-0.035 + k * 0.06, 0.06, 0.025 - k * 0.04), Mk.glass(Color(0.9, 0.96, 1.0, 0.55)), Vector3(0, 25.0 * k, 10))
		"food_gimbap":
			Mk.box(root, Vector3(0.17, 0.006, 0.07), Vector3(0, 0.003, 0), Mk.mat(Color("#f4f2ec"), 0.4))
			for k in 6:
				var q := Vector3(-0.065 + k * 0.026, 0.017, 0.0)
				Mk.cyl(root, 0.012, 0.022, q, Mk.mat(Color("#1d2a1f"), 0.7), Vector3(0, 0, 90 if k == 0 else 75), -1.0, 18)
				Mk.cyl(root, 0.0105, 0.0225, q, Mk.mat(Color("#f4f1ea"), 0.8), Vector3(0, 0, 90 if k == 0 else 75), -1.0, 18)
				for f in 4:
					var o := Vector3(0, cos(f * 1.57) * 0.004, sin(f * 1.57) * 0.004)
					Mk.cyl(root, 0.0025, 0.023, q + o, Mk.mat([Color("#f2c838"), Color("#3f8a3a"), Color("#e8742a"), Color("#f6e27a")][f], 0.6), Vector3(0, 0, 90 if k == 0 else 75), -1.0, 8)
		"food_mandu":
			Mk.cyl(root, 0.085, 0.03, Vector3(0, 0.015, 0), Mk.mat(Color("#c8a46a"), 0.8), Vector3.ZERO, -1.0, 28)
			Mk.cyl(root, 0.08, 0.002, Vector3(0, 0.031, 0), Mk.mat(Color("#efe6cc"), 0.8), Vector3.ZERO, -1.0, 28)
			for k in 5:
				var a := k * 1.2566
				Mk.sph(root, 0.024, Vector3(cos(a) * 0.045, 0.046, sin(a) * 0.045), Mk.mat(Color("#f6f1e4"), 0.55), Vector3(1.15, 0.75, 0.95), 16)
				Mk.sph(root, 0.006, Vector3(cos(a) * 0.045, 0.064, sin(a) * 0.045), Mk.mat(Color("#efe8d6"), 0.55), Vector3(1.6, 0.8, 1), 8)
		_:
			Mk.sph(root, 0.04, Vector3(0, 0.04, 0), Mk.mat(Color("#cccccc"), 0.5))
	var m: ArrayMesh = Mk.merge(root).mesh
	root.free()
	_cache[id] = m
	return m


## Fish cake folded like a ribbon onto a long skewer (꼬치 오뎅): the stick runs through the folds.
static func _skewer(n: Node3D, at: Vector3, col: Color) -> void:
	Mk.cyl(n, 0.0028, 0.25, at + Vector3(0, 0.125, 0), Mk.mat(Color("#d9c08a"), 0.8), Vector3.ZERO, -1.0, 6)
	var cake := Mk.mat(col, 0.55)
	for k in 6:
		var s := 1.0 if k % 2 == 0 else -1.0
		Mk.soft(n, Vector3(0.008, 0.04, 0.055), at + Vector3(0, 0.04 + k * 0.0229, 0), cake, 0.0035, Vector3(0, 0, s * 55.0))


## A green plastic plate under a vinyl sheet (분식집 style).
static func _plate(n: Node3D) -> void:
	Mk.cyl(n, 0.08, 0.012, Vector3(0, 0.006, 0), Mk.mat(Color("#3f8f5a"), 0.4), Vector3.ZERO, 0.075, 28)
	Mk.cyl(n, 0.074, 0.002, Vector3(0, 0.013, 0), Mk.mat(Color("#f4f2ec"), 0.3), Vector3.ZERO, -1.0, 28)


## 국수 그릇: 넓은 사발과 국물 (국물 색이 그릇 테두리 아래에 찬다)
static func _bowl(n: Node3D, wall: Color, soup: Color) -> void:
	Mk.cyl(n, 0.03, 0.008, Vector3(0, 0.004, 0), Mk.mat(wall, 0.35), Vector3.ZERO, -1.0, 24)
	Mk.cyl(n, 0.08, 0.05, Vector3(0, 0.033, 0), Mk.mat(wall, 0.35), Vector3.ZERO, 0.045, 32)
	Mk.cyl(n, 0.074, 0.003, Vector3(0, 0.054, 0), Mk.mat(soup, 0.2), Vector3.ZERO, -1.0, 32)


## 그릇 가운데에 둥글게 감아 올린 면: 가는 고리를 겹겹이
static func _noodles(n: Node3D, col: Color, th: float, r: float) -> void:
	var m := Mk.mat(col, 0.5)
	for k in 7:
		var rr := r * (0.35 + 0.1 * k)
		var a := k * 0.9
		Mk.cyl(n, th, rr * 1.6, Vector3(cos(a) * rr * 0.4, 0.058, sin(a) * rr * 0.4), m, Vector3(0, rad_to_deg(a), 86), -1.0, 6)
		Mk.cyl(n, th, rr * 1.4, Vector3(sin(a) * rr * 0.35, 0.06, cos(a) * rr * 0.35), m, Vector3(0, rad_to_deg(a) + 60.0, 88), -1.0, 6)


static func _cup(n: Node3D, wall: Color, top: Color) -> void:
	Mk.cyl(n, 0.04, 0.09, Vector3(0, 0.045, 0), Mk.mat(wall, 0.7), Vector3.ZERO, 0.03, 24)
	Mk.cyl(n, 0.038, 0.004, Vector3(0, 0.084, 0), Mk.mat(top, 0.2), Vector3.ZERO, -1.0, 24)
	Mk.cyl(n, 0.041, 0.006, Vector3(0, 0.088, 0), Mk.mat(wall, 0.6), Vector3.ZERO, -1.0, 24)


static func _can(n: Node3D, body: Color, band: Color, h: float) -> void:
	var r := 0.026 if h < 0.11 else 0.033
	Mk.cyl(n, r, h, Vector3(0, h * 0.5, 0), Mk.mat(body, 0.3, 0.4), Vector3.ZERO, -1.0, 24)
	Mk.cyl(n, r + 0.0005, h * 0.28, Vector3(0, h * 0.55, 0), Mk.mat(band, 0.35, 0.2), Vector3.ZERO, -1.0, 24)
	Mk.cyl(n, r * 0.82, 0.006, Vector3(0, h + 0.003, 0), Mk.mat(Color("#c9ccd0"), 0.25, 0.8), Vector3.ZERO, r, 24)


static func _bottle(n: Node3D, liquid: Color, label: Color, cap: Color, h := 0.16) -> void:
	var glass := Mk.glass(Color(liquid.r, liquid.g, liquid.b, 0.75))
	Mk.cyl(n, 0.028, h * 0.66, Vector3(0, h * 0.33, 0), glass, Vector3.ZERO, -1.0, 22)
	Mk.cyl(n, 0.011, h * 0.2, Vector3(0, h * 0.76, 0), glass, Vector3.ZERO, 0.028, 22)
	Mk.cyl(n, 0.0285, h * 0.3, Vector3(0, h * 0.36, 0), Mk.mat(label, 0.5), Vector3.ZERO, -1.0, 22)
	Mk.cyl(n, 0.012, h * 0.1, Vector3(0, h * 0.9, 0), Mk.mat(cap, 0.4), Vector3.ZERO, -1.0, 16)


## A small gable-top carton (the roof ridge runs side to side, a sealed fin on top), its label, a straw.
static func _carton(n: Node3D, body: Color, face: Color) -> void:
	var w := 0.05
	Mk.part(n, Goods.extrude(PackedVector2Array([Vector2(-w / 2.0, 0), Vector2(w / 2.0, 0), Vector2(w / 2.0, 0.09), Vector2(0, 0.112), Vector2(-w / 2.0, 0.09)]), w), Vector3.ZERO, Mk.mat(body, 0.6), Vector3(0, 90, 0))
	Mk.box(n, Vector3(w, 0.01, 0.004), Vector3(0, 0.117, 0), Mk.mat(body, 0.6))
	Mk.box(n, Vector3(0.044, 0.04, 0.002), Vector3(0, 0.048, w / 2.0 + 0.0011), Mk.mat(face, 0.6))
	if _straw:
		Mk.cyl(n, 0.003, 0.08, Vector3(0.012, 0.13, 0.014), Mk.mat(Color("#f2f2f2"), 0.4), Vector3(0, 0, -12), -1.0, 6)