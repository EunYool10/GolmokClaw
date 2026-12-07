class_name Food
extends RefCounted
## 음식 도감 (1.13.0): 골목 포장마차와 가게 앞 자판기에서 사 먹은 것, 2층 쉼터 자판기 음료.
## Save.data.food = {id: 먹은 횟수}. 쉼터 음료는 예전 기록(Save.data.drinks)에 있어도 먹어 본 것으로 친다.
## 전체 도감의 "음식" 칸에 나오고, 그림은 mesh() 가 Mk 부품으로 만든다.

const WHERE := {"cart": "골목 포장마차", "svend": "가게 앞 자판기", "lounge": "2층 쉼터 자판기"}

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
]

static var _cache := {}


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


static func sold_at(where: String) -> Array:
	var out: Array = []
	for t in items():
		if str(t.where) == where:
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
	var price := int(t.get("price", 0))
	return p + (" · 코인 %d개" % price if price > 0 else " · 그냥 줘요")


# --- 그림 ---------------------------------------------------------------------------------------

## The food's own little model, merged into one mesh (dex icons). Faces +z, sits on y 0.
static func mesh(id: String) -> ArrayMesh:
	if _cache.has(id):
		return _cache[id]
	var root := Node3D.new()
	match id:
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


static func _carton(n: Node3D, body: Color, face: Color) -> void:
	Mk.box(n, Vector3(0.05, 0.09, 0.05), Vector3(0, 0.045, 0), Mk.mat(body, 0.6))
	Mk.box(n, Vector3(0.051, 0.04, 0.03), Vector3(0, 0.05, 0.0105), Mk.mat(face, 0.6))
	Mk.box(n, Vector3(0.05, 0.022, 0.03), Vector3(0, 0.1, 0.0), Mk.mat(body, 0.6), Vector3(0, 0, 0))
	Mk.box(n, Vector3(0.05, 0.012, 0.004), Vector3(0, 0.116, 0), Mk.mat(body, 0.6))
	Mk.cyl(n, 0.003, 0.08, Vector3(0.015, 0.13, 0.0), Mk.mat(Color("#f2f2f2"), 0.4), Vector3(0, 0, -12), -1.0, 6)
