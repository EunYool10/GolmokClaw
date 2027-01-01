class_name Plush
extends RefCounted
## Plush types, their soft-toy models and their physics bodies.
## Models face +Z. Sizes are in metres (a normal plush is about 16 cm tall).

static var TYPES: Array = [
	{"id": "bear", "name": "밤톨 곰", "s": 1.0, "w": 14, "c": Color("#8a5a3b"), "c2": Color("#e2c19c")},
	{"id": "cat", "name": "치즈 고양이", "s": 0.95, "w": 14, "c": Color("#efa04e"), "c2": Color("#fff4e4")},
	{"id": "rabbit", "name": "솜 토끼", "s": 0.95, "w": 13, "c": Color("#f3f0ec"), "c2": Color("#f4b5c2")},
	{"id": "chick", "name": "삐약 병아리", "s": 0.92, "w": 13, "c": Color("#ffd94d"), "c2": Color("#f08a2c")},
	{"id": "frog", "name": "연못 개구리", "s": 1.0, "w": 12, "c": Color("#7cc35a"), "c2": Color("#edf6cf")},
	{"id": "penguin", "name": "꼬마 펭귄", "s": 0.95, "w": 11, "c": Color("#33425f"), "c2": Color("#f7f6f1")},
	{"id": "pig", "name": "꿀꿀 돼지", "s": 1.0, "w": 11, "c": Color("#f6aab9"), "c2": Color("#e7859b")},
	{"id": "panda", "name": "대나무 판다", "s": 1.05, "w": 8, "c": Color("#f6f5f1"), "c2": Color("#2a2a2e")},
	{"id": "dino", "name": "아기 공룡", "s": 1.3, "w": 4, "c": Color("#5db389"), "c2": Color("#f2d27a")},
	{"id": "whale", "name": "큰 고래", "s": 1.45, "w": 3, "c": Color("#5b8fd6"), "c2": Color("#eef3fb")},
	{"id": "octopus", "name": "말랑 문어", "s": 0.95, "w": 14, "c": Color("#ef7b78"), "c2": Color("#ffd3cf"), "set": "sea"},
	{"id": "puffer", "name": "볼록 복어", "s": 0.95, "w": 13, "c": Color("#f3cf57"), "c2": Color("#fff6dc"), "set": "sea"},
	{"id": "turtle", "name": "느림보 거북", "s": 1.0, "w": 12, "c": Color("#93c972"), "c2": Color("#5f8a45"), "set": "sea"},
	{"id": "jelly", "name": "둥실 해파리", "s": 0.95, "w": 12, "c": Color("#c7b3f0"), "c2": Color("#f1eaff"), "set": "sea"},
	{"id": "ray", "name": "보라 가오리", "s": 1.35, "w": 4, "c": Color("#8a73c8"), "c2": Color("#f1ecfa"), "set": "sea"},
	{"id": "egg", "name": "계란이", "s": 1.0, "w": 10, "c": Color("#ffc84f"), "c2": Color("#f8f7f3"), "set": "egg", "grip_r": 0.04},
	{"id": "snowman", "name": "꼬마 눈사람", "s": 1.0, "w": 14, "c": Color("#f7f9fc"), "c2": Color("#d8453f"), "set": "winter"},
	{"id": "tangerine", "name": "새콤 귤", "s": 0.92, "w": 14, "c": Color("#f59a2e"), "c2": Color("#5f9a3c"), "set": "winter"},
	{"id": "polar", "name": "아기 북극곰", "s": 1.0, "w": 12, "c": Color("#f4f2ec"), "c2": Color("#5f8fd0"), "set": "winter"},
	{"id": "reindeer", "name": "빨간 코 사슴", "s": 1.15, "w": 4, "c": Color("#9a6a45"), "c2": Color("#ecdcc2"), "set": "winter"},
	{"id": "fishbread", "name": "붕어빵", "s": 1.05, "w": 14, "c": Color("#d9963f"), "c2": Color("#8a4f22"), "set": "snack"},
	{"id": "potato", "name": "군고구마", "s": 1.0, "w": 13, "c": Color("#8a3f5c"), "c2": Color("#f6c445"), "set": "snack"},
	{"id": "bun", "name": "호호 찐빵", "s": 0.95, "w": 13, "c": Color("#f6f0e4"), "c2": Color("#8a4a3a"), "set": "snack"},
	{"id": "skewer", "name": "떡꼬치", "s": 1.15, "w": 4, "c": Color("#d9452f"), "c2": Color("#e9d3a8"), "set": "snack"},
	{"id": "strawberry", "name": "새빨간 딸기", "s": 0.95, "w": 14, "c": Color("#e8414b"), "c2": Color("#5fa043"), "set": "spring"},
	{"id": "blossom", "name": "벚꽃 한 송이", "s": 1.0, "w": 14, "c": Color("#f7b8c8"), "c2": Color("#fff3c4"), "set": "spring"},
	{"id": "ladybug", "name": "점박이 무당벌레", "s": 1.0, "w": 12, "c": Color("#e2392f"), "c2": Color("#2b2b2e"), "set": "spring"},
	{"id": "sprout", "name": "새싹 화분", "s": 1.05, "w": 4, "c": Color("#c8714a"), "c2": Color("#7cc35a"), "set": "spring"},
	{"id": "watermelon", "name": "통통 수박", "s": 1.0, "w": 14, "c": Color("#4f9a45"), "c2": Color("#2d6a2c"), "set": "summer"},
	{"id": "icecream", "name": "딸기 아이스크림", "s": 1.0, "w": 13, "c": Color("#f6a9c1"), "c2": Color("#d9a25f"), "set": "summer"},
	{"id": "sunflower", "name": "해바라기", "s": 1.0, "w": 13, "c": Color("#f7c62f"), "c2": Color("#7a4a26"), "set": "summer"},
	{"id": "duck", "name": "튜브 오리", "s": 1.05, "w": 4, "c": Color("#ffd34d"), "c2": Color("#e8453c"), "set": "summer"},
	{"id": "k_bear", "name": "곰 열쇠고리", "s": 1.0, "w": 10, "c": Color("#8a5a3b"), "c2": Color("#e2c19c"), "set": "keys", "base": "bear"},
	{"id": "k_cat", "name": "고양이 열쇠고리", "s": 1.0, "w": 10, "c": Color("#efa04e"), "c2": Color("#fff4e4"), "set": "keys", "base": "cat"},
	{"id": "k_rabbit", "name": "토끼 열쇠고리", "s": 1.0, "w": 10, "c": Color("#f3f0ec"), "c2": Color("#f4b5c2"), "set": "keys", "base": "rabbit"},
	{"id": "k_chick", "name": "병아리 열쇠고리", "s": 1.0, "w": 10, "c": Color("#ffd94d"), "c2": Color("#f08a2c"), "set": "keys", "base": "chick"},
	{"id": "k_frog", "name": "개구리 열쇠고리", "s": 1.0, "w": 10, "c": Color("#7cc35a"), "c2": Color("#edf6cf"), "set": "keys", "base": "frog"},
	{"id": "k_penguin", "name": "펭귄 열쇠고리", "s": 1.0, "w": 10, "c": Color("#33425f"), "c2": Color("#f7f6f1"), "set": "keys", "base": "penguin"},
	{"id": "k_pig", "name": "돼지 열쇠고리", "s": 1.0, "w": 10, "c": Color("#f6aab9"), "c2": Color("#e7859b"), "set": "keys", "base": "pig"},
	{"id": "k_panda", "name": "판다 열쇠고리", "s": 1.0, "w": 10, "c": Color("#f6f5f1"), "c2": Color("#2a2a2e"), "set": "keys", "base": "panda"},
	{"id": "k_octopus", "name": "문어 열쇠고리", "s": 1.0, "w": 10, "c": Color("#ef7b78"), "c2": Color("#ffd3cf"), "set": "keys", "base": "octopus"},
	{"id": "k_egg", "name": "계란이 열쇠고리", "s": 1.0, "w": 8, "c": Color("#ffc84f"), "c2": Color("#f8f7f3"), "set": "keys", "base": "egg"},
	{"id": "k_coin", "name": "코인 열쇠고리", "s": 1.0, "w": 6, "c": Color("#c9ccd2"), "c2": Color("#8d9096"), "set": "keys"},
	{"id": "k_claw", "name": "금빛 집게 열쇠고리", "s": 1.0, "w": 3, "c": Color("#e2b84a"), "c2": Color("#8a6a1e"), "set": "keys"},
	{"id": "b_bear", "name": "곰 배지", "s": 1.0, "w": 10, "c": Color("#f6e3c8"), "c2": Color("#8a5a3b"), "set": "badges", "of": "bear"},
	{"id": "b_cat", "name": "고양이 배지", "s": 1.0, "w": 10, "c": Color("#fff1dc"), "c2": Color("#e08a3a"), "set": "badges", "of": "cat"},
	{"id": "b_rabbit", "name": "토끼 배지", "s": 1.0, "w": 10, "c": Color("#fde3ea"), "c2": Color("#e48aa0"), "set": "badges", "of": "rabbit"},
	{"id": "b_chick", "name": "병아리 배지", "s": 1.0, "w": 10, "c": Color("#e6f3ff"), "c2": Color("#f08a2c"), "set": "badges", "of": "chick"},
	{"id": "b_frog", "name": "개구리 배지", "s": 1.0, "w": 10, "c": Color("#eaf6d9"), "c2": Color("#5f9a3c"), "set": "badges", "of": "frog"},
	{"id": "b_penguin", "name": "펭귄 배지", "s": 1.0, "w": 10, "c": Color("#dfeaf7"), "c2": Color("#33425f"), "set": "badges", "of": "penguin"},
	{"id": "b_pig", "name": "돼지 배지", "s": 1.0, "w": 10, "c": Color("#fff0f3"), "c2": Color("#e7859b"), "set": "badges", "of": "pig"},
	{"id": "b_octopus", "name": "문어 배지", "s": 1.0, "w": 10, "c": Color("#e3f1fb"), "c2": Color("#ef7b78"), "set": "badges", "of": "octopus"},
	{"id": "b_panda", "name": "판다 배지", "s": 1.0, "w": 5, "c": Color("#e8f3e0"), "c2": Color("#2a2a2e"), "set": "badges", "of": "panda"},
	{"id": "b_whale", "name": "고래 배지", "s": 1.0, "w": 3, "c": Color("#fdf6e0"), "c2": Color("#5b8fd6"), "set": "badges", "of": "whale"},
	{"id": "f_turtle", "name": "거북 피규어", "s": 1.0, "w": 10, "c": Color("#93c972"), "c2": Color("#fff"), "set": "figures", "of": "turtle"},
	{"id": "f_jelly", "name": "해파리 피규어", "s": 1.0, "w": 10, "c": Color("#c7b3f0"), "c2": Color("#fff"), "set": "figures", "of": "jelly"},
	{"id": "f_puffer", "name": "복어 피규어", "s": 1.0, "w": 10, "c": Color("#f3cf57"), "c2": Color("#fff"), "set": "figures", "of": "puffer"},
	{"id": "f_snowman", "name": "눈사람 피규어", "s": 1.0, "w": 10, "c": Color("#8fd3f0"), "c2": Color("#fff"), "set": "figures", "of": "snowman"},
	{"id": "f_duck", "name": "오리 피규어", "s": 1.0, "w": 10, "c": Color("#ffd34d"), "c2": Color("#fff"), "set": "figures", "of": "duck"},
	{"id": "f_strawberry", "name": "딸기 피규어", "s": 1.0, "w": 10, "c": Color("#e8414b"), "c2": Color("#fff"), "set": "figures", "of": "strawberry"},
	{"id": "f_sunflower", "name": "해바라기 피규어", "s": 1.0, "w": 10, "c": Color("#f7c62f"), "c2": Color("#fff"), "set": "figures", "of": "sunflower"},
	{"id": "f_reindeer", "name": "사슴 피규어", "s": 1.0, "w": 5, "c": Color("#9a6a45"), "c2": Color("#fff"), "set": "figures", "of": "reindeer"},
	{"id": "f_ray", "name": "가오리 피규어", "s": 1.0, "w": 4, "c": Color("#8a73c8"), "c2": Color("#fff"), "set": "figures", "of": "ray"},
	{"id": "f_dino", "name": "공룡 피규어", "s": 1.0, "w": 3, "c": Color("#5db389"), "c2": Color("#fff"), "set": "figures", "of": "dino"},
]
const SETS := {"land": "골목 친구들", "egg": "계란이", "eggs": "계란이의 모험 계란", "sea": "바다 친구들", "winter": "겨울 친구들", "snack": "골목 간식", "spring": "봄 친구들", "summer": "여름 친구들", "keys": "열쇠고리", "badges": "배지", "figures": "작은 피규어"}
## One line about each plush, shown when you look at it closely.
const DESC := {
	"bear": "밤톨처럼 동그란 귀가 자랑이에요.",
	"cat": "치즈 색 털에 배만 하얘요.",
	"rabbit": "솜뭉치 같은 꼬리를 숨기고 있어요.",
	"chick": "주황색 부리가 귀여운 막내예요.",
	"frog": "비 오는 날이면 기분이 좋아요.",
	"penguin": "배가 하얗고 걸음이 뒤뚱뒤뚱해요.",
	"pig": "코를 누르면 꿀꿀 소리가 날 것 같아요.",
	"panda": "대나무를 좋아하고 낮잠을 더 좋아해요.",
	"dino": "작아도 공룡이에요. 등에 뿔이 있어요.",
	"whale": "기계 안에서 제일 커요. 잡기도 제일 어려워요.",
	"octopus": "다리가 여덟 개지만 아무도 세어 보지 않아요.",
	"puffer": "놀라면 더 볼록해져요.",
	"turtle": "느려도 꼭 도착해요.",
	"jelly": "둥실둥실 떠다니는 걸 좋아해요.",
	"ray": "날개처럼 넓은 지느러미로 헤엄쳐요.",
	"egg": "노른자가 반짝이는 납작한 계란 프라이예요.",
	"snowman": "녹지 않는 눈사람이에요. 목도리는 빨간색이에요.",
	"tangerine": "겨울 이불 속 단짝이에요.",
	"polar": "하얀 털에 파란 목도리를 둘렀어요.",
	"reindeer": "빨간 코가 반짝여요. 겨울에만 만날 수 있어요.",
	"fishbread": "팥이 꼬리까지 꽉 찼어요.",
	"potato": "반으로 가르면 노란 속이 보여요.",
	"bun": "김이 모락모락 날 것 같은 찐빵이에요.",
	"skewer": "달콤한 양념을 바른 떡이 네 개예요.",
	"strawberry": "씨앗이 콕콕 박힌 봄 딸기예요.",
	"blossom": "바람이 불면 꽃잎이 살랑거려요.",
	"ladybug": "등에 까만 점이 일곱 개 있어요.",
	"sprout": "물을 주면 조금씩 자랄 것 같아요.",
	"watermelon": "줄무늬 속에 빨간 속살을 숨기고 있어요.",
	"icecream": "녹기 전에 얼른 데려가요.",
	"sunflower": "언제나 밝은 쪽을 바라봐요.",
	"duck": "튜브를 끼고 둥둥 떠다녀요.",
	"k_coin": "가게 코인을 닮은 열쇠고리예요.",
	"k_claw": "캡슐 뽑기에서 가장 드물게 나와요.",
}
## The 2층 machine changes its plushes every LIMITED_DAYS days, taking turns through the sets
## that suit the month (SEASON); 골목 간식 fits any month.
const LIMITED := ["winter", "snack", "spring", "summer"]
const SEASON := {1: ["winter", "snack"], 2: ["winter", "snack"], 3: ["spring", "snack"], 4: ["spring", "snack"], 5: ["spring", "snack"],
	6: ["summer", "snack"], 7: ["summer", "snack"], 8: ["summer", "snack"], 9: ["summer", "snack", "spring"], 10: ["snack", "spring", "winter"],
	11: ["winter", "snack", "spring"], 12: ["winter", "snack"]}
const LIMITED_DAYS := 14
const LIMITED_EPOCH := 20787
## 한정판 에그: the 운영진 eggs take turns in 에그 뽑기, EGG_LTD_N at a time for EGG_LTD_DAYS
## days (turns start on Mondays). It goes by the date only, so nothing is updated by hand.
const EGG_LTD_DAYS := 7
const EGG_LTD_N := 8
static var egg_ltd: Array = []
static var egg_ltd_end := 0


static func desc(t: Dictionary) -> String:
	if t.has("of"):
		var nm := str(by_id(t.of).name)
		if set_of(t) == "badges":
			return "%s 얼굴을 새긴 동그란 배지예요. 2층 캡슐 뽑기에서 나와요." % nm
		return "%s 모양 작은 피규어예요. 2층 캡슐 뽑기에서 나와요." % nm
	if t.has("base"):
		return "%s 모양 작은 열쇠고리예요. 캡슐 뽑기에서 나와요." % by_id(t.base).name
	if set_of(t) == "eggs":
		if bool(t.get("admin", false)):
			return ("지금 에그 뽑기에 나오는 한정판 에그예요. " if egg_ltd.has(t.id) else "한정판 에그예요. 일주일에 8종씩 돌아가며 에그 뽑기에 나와요. ") + "계란이의 모험 옷장 %d번 계란이에요." % int(t.no)
		return "계란이의 모험 옷장 %d번 계란이에요." % int(t.no)
	return DESC.get(t.id, "")


## [set now in the 2층 machine, next set, last day (unix day) of this turn]
static func limited_at(day: int) -> Array:
	var k := floori(float(day - LIMITED_EPOCH) / LIMITED_DAYS)
	var start := LIMITED_EPOCH + k * LIMITED_DAYS
	var cur := _turn_set(k, start)
	var nxt := _turn_set(k + 1, start + LIMITED_DAYS)
	return [cur, nxt, start + LIMITED_DAYS - 1]


static func _turn_set(k: int, start_day: int) -> String:
	var month := int(Time.get_date_dict_from_unix_time(start_day * 86400).month)
	var pool: Array = SEASON[month]
	return pool[posmod(k, pool.size())]


## [ids in 에그 뽑기 on that day, last day (unix day) of that turn]
static func egg_ltd_at(day: int) -> Array:
	var sp: Array = []
	for t in in_set("eggs"):
		if bool(t.get("admin", false)):
			sp.append(t.id)
	var k := floori(float(day - LIMITED_EPOCH) / EGG_LTD_DAYS)
	var ids: Array = []
	if not sp.is_empty():
		for i in mini(EGG_LTD_N, sp.size()):
			ids.append(sp[posmod(k * EGG_LTD_N + i, sp.size())])
	return [ids, LIMITED_EPOCH + (k + 1) * EGG_LTD_DAYS - 1]


static func set_egg_day(day: int) -> void:
	var r := egg_ltd_at(day)
	egg_ltd = r[0]
	egg_ltd_end = int(r[1])


## What a machine can drop: of the 운영진 eggs, 에그 뽑기 only has this turn's 한정판.
static func drop_pool(s: String) -> Array:
	var pool := in_set(s)
	if s != "eggs" or egg_ltd.is_empty():
		return pool
	var out: Array = []
	for t in pool:
		if not bool(t.get("admin", false)) or egg_ltd.has(t.id):
			out.append(t)
	return out


## 한정판 eggs come up a little more often than 운영진 eggs used to.
static func drop_w(t: Dictionary) -> int:
	return 4 if egg_ltd.has(t.id) else int(t.w)


static func set_of(t: Dictionary) -> String:
	return t.get("set", "land")


static func in_set(s: String) -> Array:
	var out: Array = []
	for t in TYPES:
		if set_of(t) == s:
			out.append(t)
	return out

static var _cache: Dictionary = {}
static var _pm: PhysicsMaterial


## 운영진 인형: 뽑기에서 나오지 않고, 운영진 계정에는 처음부터 있다. 도감 종 수와 기록(owned)에는 넣지 않는다.
const STAFF: Array = [
	{"id": "staff_bear", "name": "운영진 곰", "base": "bear", "s": 1.0, "w": 0, "c": Color("#3d5583"), "c2": Color("#efe3cc"), "set": "staff"},
	{"id": "staff_cat", "name": "운영진 고양이", "base": "cat", "s": 1.0, "w": 0, "c": Color("#33313a"), "c2": Color("#f6f2ea"), "set": "staff"},
	{"id": "staff_dog", "name": "운영진 강아지", "base": "dog", "s": 1.0, "w": 0, "c": Color("#f1ebe0"), "c2": Color("#fffaf2"), "set": "staff"},
	{"id": "staff_rabbit", "name": "운영진 토끼", "base": "rabbit", "s": 1.0, "w": 0, "c": Color("#e8edf4"), "c2": Color("#7d9dd4"), "set": "staff"},
	{"id": "staff_penguin", "name": "운영진 펭귄", "base": "penguin", "s": 1.0, "w": 0, "c": Color("#223152"), "c2": Color("#f7f6f1"), "set": "staff"},
	# 1.18: 가게 곳곳에서 일하는 운영진 (crew.gd)
	{"id": "staff_panda", "name": "운영진 판다", "base": "panda", "s": 1.0, "w": 0, "c": Color("#f7f5ef"), "c2": Color("#2c2b30"), "set": "staff"},
	{"id": "staff_fox", "name": "운영진 여우", "base": "fox", "s": 1.0, "w": 0, "c": Color("#e07a35"), "c2": Color("#fbf3e6"), "set": "staff"},
	{"id": "staff_hamster", "name": "운영진 햄스터", "base": "hamster", "s": 1.0, "w": 0, "c": Color("#e9ad62"), "c2": Color("#fdf4e3"), "set": "staff"},
	{"id": "staff_pig", "name": "운영진 돼지", "base": "pig", "s": 1.0, "w": 0, "c": Color("#f3b9c4"), "c2": Color("#e68da1"), "set": "staff"},
	{"id": "staff_sheep", "name": "운영진 양", "base": "sheep", "s": 1.0, "w": 0, "c": Color("#f6f1e6"), "c2": Color("#f0d8c4"), "set": "staff"},
	{"id": "staff_polar", "name": "운영진 북극곰", "base": "polar", "s": 1.0, "w": 0, "c": Color("#f4f2ec"), "c2": Color("#2f5fb3"), "set": "staff"},
	{"id": "staff_frog", "name": "운영진 개구리", "base": "frog", "s": 1.0, "w": 0, "c": Color("#6fbf5a"), "c2": Color("#eef6d2"), "set": "staff"},
	{"id": "staff_chick", "name": "운영진 병아리", "base": "chick", "s": 1.0, "w": 0, "c": Color("#ffd94d"), "c2": Color("#f08a2c"), "set": "staff"},
	{"id": "staff_raccoon", "name": "운영진 너구리", "base": "raccoon", "s": 1.0, "w": 0, "c": Color("#8e9097"), "c2": Color("#efede8"), "set": "staff"},
	{"id": "staff_reindeer", "name": "운영진 사슴", "base": "reindeer", "s": 1.0, "w": 0, "c": Color("#9a6a45"), "c2": Color("#ecdcc2"), "set": "staff"},
	{"id": "staff_tiger", "name": "운영진 호랑이", "base": "tiger", "s": 1.0, "w": 0, "c": Color("#f0a040"), "c2": Color("#fbf4e6"), "set": "staff"},
	{"id": "staff_dino", "name": "운영진 공룡", "base": "dino", "s": 1.0, "w": 0, "c": Color("#5db389"), "c2": Color("#f2d27a"), "set": "staff"},
]
## 1.18: 아주 가끔 놀러 오는 손님 인형 (뽑기 · 도감에는 없다)
const GUESTS: Array = [
	{"id": "guest_koala", "name": "코알라 손님", "base": "koala", "s": 1.0, "c": Color("#a3a7ad"), "c2": Color("#f3f1ec"), "set": "guest"},
	{"id": "guest_squirrel", "name": "다람쥐 손님", "base": "squirrel", "s": 1.0, "c": Color("#b8733d"), "c2": Color("#f7e8d0"), "set": "guest"},
	{"id": "guest_hedgehog", "name": "고슴도치 손님", "base": "hedgehog", "s": 1.0, "c": Color("#6b513e"), "c2": Color("#f2e0c8"), "set": "guest"},
	# 1.19.0: 2층을 구경하는 손님
	{"id": "guest_turtle", "name": "거북이 손님", "base": "turtle", "s": 1.0, "c": Color("#7fb069"), "c2": Color("#8a6136"), "set": "guest"},
	{"id": "guest_hamster", "name": "햄스터 손님", "base": "hamster", "s": 1.0, "c": Color("#d9a066"), "c2": Color("#fff4e2"), "set": "guest"},
	{"id": "guest_sheep", "name": "양 손님", "base": "sheep", "s": 1.0, "c": Color("#f3eee2"), "c2": Color("#8a7767"), "set": "guest"},
]


static func is_staff(id: String) -> bool:
	return id.begins_with("staff_") and not staff_by(id).is_empty()


static func staff_by(id: String) -> Dictionary:
	for t in STAFF:
		if t.id == id:
			return t
	return {}


static func guest_by(id: String) -> Dictionary:
	for t in GUESTS:
		if t.id == id:
			return t
	return {}


## 이름 (운영진 인형 · 캐릭터 전용 강아지 포함).
static func name_of(id: String) -> String:
	if id == "dog":
		return "강아지"
	if is_staff(id):
		return str(staff_by(id).name)
	return str(by_id(id).name) if has_id(id) else ""


static func has_id(id: String) -> bool:
	for t in TYPES:
		if t.id == id:
			return true
	return false


static func by_id(id: String) -> Dictionary:
	for t in TYPES:
		if t.id == id:
			return t
	return TYPES[0]


static func rare(t: Dictionary) -> bool:
	return int(t.w) <= 4


static func pick(rng: RandomNumberGenerator, s := "land") -> Dictionary:
	var pool := drop_pool(s)
	var total := 0
	for t in pool:
		total += drop_w(t)
	var r := rng.randi_range(1, total)
	for t in pool:
		r -= drop_w(t)
		if r <= 0:
			return t
	return pool[0]


## Like pick, but often (chance p) takes one you do not own yet, so a whole set can be finished.
static func pick_fresh(rng: RandomNumberGenerator, s: String, owned: Dictionary, p: float) -> Dictionary:
	if rng.randf() < p:
		var fresh: Array = []
		var total := 0
		for t in drop_pool(s):
			if int(owned.get(t.id, 0)) <= 0:
				fresh.append(t)
				total += drop_w(t) + 4
		if not fresh.is_empty():
			var r := rng.randi_range(1, total)
			for t in fresh:
				r -= drop_w(t) + 4
				if r <= 0:
					return t
	return pick(rng, s)


## Collision spheres: [radius, centre]. The first two are the main body.
static func shapes(t: Dictionary) -> Array:
	var s: float = t.s
	if set_of(t) == "eggs":
		return [[0.049 * s, Vector3(0.012 * s, -0.022 * s, 0)], [0.049 * s, Vector3(-0.012 * s, -0.022 * s, 0)], [0.047 * s, Vector3(0, 0.028 * s, 0)], [0.04 * s, Vector3(0, -0.035 * s, 0)]]
	match t.id:
		"chick":
			return [[0.054 * s, Vector3.ZERO], [0.04 * s, Vector3(0, 0.058 * s, 0.004 * s)]]
		"penguin":
			return [[0.05 * s, Vector3.ZERO], [0.045 * s, Vector3(0, 0.06 * s, 0)]]
		"frog":
			return [[0.047 * s, Vector3.ZERO], [0.05 * s, Vector3(0, 0.056 * s, 0.004 * s)]]
		"rabbit":
			return [[0.046 * s, Vector3.ZERO], [0.05 * s, Vector3(0, 0.062 * s, 0.003 * s)], [0.02 * s, Vector3(0, 0.135 * s, -0.004 * s)]]
		"dino":
			return [[0.048 * s, Vector3.ZERO], [0.046 * s, Vector3(0, 0.062 * s, 0.012 * s)], [0.024 * s, Vector3(0, -0.016 * s, -0.075 * s)]]
		"whale":
			return [[0.052 * s, Vector3(0, 0, 0.035 * s)], [0.05 * s, Vector3(0, 0, -0.035 * s)], [0.028 * s, Vector3(0, 0.012 * s, -0.098 * s)]]
		"egg":
			return [[0.016 * s, Vector3(0 * s, 0.008 * s, -0.004 * s)], [0.016 * s, Vector3(0 * s, 0 * s, 0.006 * s)], [0.016 * s, Vector3(-0.072 * s, 0.001 * s, -0.03 * s)], [0.016 * s, Vector3(-0.072 * s, 0.001 * s, 0.03 * s)], [0.016 * s, Vector3(-0.036 * s, 0.001 * s, -0.03 * s)], [0.016 * s, Vector3(-0.036 * s, 0.001 * s, 0.03 * s)], [0.016 * s, Vector3(0.036 * s, 0.001 * s, -0.03 * s)], [0.016 * s, Vector3(0.036 * s, 0.001 * s, 0.03 * s)], [0.016 * s, Vector3(0.072 * s, 0.001 * s, -0.03 * s)], [0.016 * s, Vector3(0.072 * s, 0.001 * s, 0.03 * s)], [0.016 * s, Vector3(0 * s, 0.001 * s, -0.046 * s)], [0.016 * s, Vector3(0.004 * s, 0.001 * s, 0.048 * s)]]
		"octopus":
			return [[0.05 * s, Vector3(0, 0.034 * s, 0)], [0.044 * s, Vector3(0, -0.018 * s, 0)]]
		"puffer":
			return [[0.054 * s, Vector3(0, 0, 0.006 * s)], [0.048 * s, Vector3(0, 0, -0.012 * s)], [0.02 * s, Vector3(0, 0.004 * s, -0.066 * s)]]
		"turtle":
			return [[0.042 * s, Vector3.ZERO], [0.027 * s, Vector3(0, 0.008 * s, 0.062 * s)], [0.034 * s, Vector3(0.03 * s, -0.006 * s, -0.012 * s)], [0.034 * s, Vector3(-0.03 * s, -0.006 * s, -0.012 * s)]]
		"jelly":
			return [[0.05 * s, Vector3(0, 0.024 * s, 0)], [0.036 * s, Vector3(0, -0.032 * s, 0)]]
		"snowman":
			return [[0.05 * s, Vector3.ZERO], [0.038 * s, Vector3(0, 0.07 * s, 0.002 * s)]]
		"tangerine":
			return [[0.05 * s, Vector3(0, -0.004 * s, 0)], [0.046 * s, Vector3(0, 0.008 * s, 0)]]
		"reindeer":
			return [[0.046 * s, Vector3.ZERO], [0.05 * s, Vector3(0, 0.062 * s, 0.006 * s)]]
		"fishbread":
			return [[0.032 * s, Vector3(0.018 * s, 0, 0)], [0.032 * s, Vector3(-0.018 * s, 0, 0)], [0.024 * s, Vector3(0.052 * s, 0, 0)], [0.022 * s, Vector3(-0.058 * s, 0.002 * s, 0)]]
		"potato":
			return [[0.036 * s, Vector3(0.024 * s, 0, 0)], [0.036 * s, Vector3(-0.024 * s, 0, 0)], [0.026 * s, Vector3(0.058 * s, 0, 0)], [0.024 * s, Vector3(-0.058 * s, 0, 0)]]
		"bun":
			return [[0.05 * s, Vector3(0, -0.004 * s, 0)], [0.044 * s, Vector3(0, 0.01 * s, 0)]]
		"skewer":
			return [[0.026 * s, Vector3(0, -0.012 * s, 0)], [0.026 * s, Vector3(0, 0.02 * s, 0)], [0.026 * s, Vector3(0, -0.044 * s, 0)], [0.026 * s, Vector3(0, 0.052 * s, 0)], [0.008 * s, Vector3(0, -0.085 * s, 0)]]
		"strawberry":
			return [[0.05 * s, Vector3(0, 0.008 * s, 0)], [0.034 * s, Vector3(0, -0.03 * s, 0)]]
		"blossom", "sunflower":
			return [[0.05 * s, Vector3(0, 0.012 * s, 0)], [0.028 * s, Vector3(0, -0.045 * s, 0)]]
		"ladybug":
			return [[0.05 * s, Vector3(0, 0, -0.006 * s)], [0.026 * s, Vector3(0, 0.002 * s, 0.054 * s)]]
		"sprout":
			return [[0.04 * s, Vector3(0, -0.02 * s, 0)], [0.03 * s, Vector3(0, 0.04 * s, 0)]]
		"watermelon":
			return [[0.055 * s, Vector3.ZERO], [0.05 * s, Vector3(0, 0.006 * s, 0)]]
		"icecream":
			return [[0.042 * s, Vector3(0, 0.022 * s, 0)], [0.026 * s, Vector3(0, -0.036 * s, 0)]]
		"duck":
			return [[0.05 * s, Vector3(0, -0.006 * s, 0)], [0.032 * s, Vector3(0, 0.052 * s, 0.008 * s)], [0.06 * s, Vector3(0, -0.02 * s, 0)]]
		"ray":
			return [[0.022 * s, Vector3(0.03 * s, 0, 0)], [0.022 * s, Vector3(-0.03 * s, 0, 0)], [0.022 * s, Vector3(0, 0, 0.026 * s)], [0.022 * s, Vector3(0, 0, -0.022 * s)], [0.02 * s, Vector3(0.062 * s, 0, -0.008 * s)], [0.02 * s, Vector3(-0.062 * s, 0, -0.008 * s)], [0.012 * s, Vector3(0, 0, -0.07 * s)]]
	return [[0.046 * s, Vector3.ZERO], [0.05 * s, Vector3(0, 0.062 * s, 0.003 * s)]]


static func bottom(t: Dictionary) -> float:
	var m := 0.0
	for e in shapes(t):
		m = minf(m, (e[1] as Vector3).y - float(e[0]))
	return m


static func make_body(t: Dictionary) -> RigidBody3D:
	if _pm == null:
		_pm = PhysicsMaterial.new()
		_pm.friction = 0.9
		_pm.bounce = 0.0
	var b := RigidBody3D.new()
	var s: float = t.s
	b.mass = 0.14 * s * s * s
	b.collision_layer = 2
	b.collision_mask = 1 | 2 | 4
	b.linear_damp = 0.4
	b.angular_damp = 1.6
	b.physics_material_override = _pm
	var sh := shapes(t)
	for e in sh:
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = e[0]
		cs.shape = sp
		cs.position = e[1]
		b.add_child(cs)
	var c0: Vector3 = sh[0][1]
	var c1: Vector3 = sh[1][1]
	var gc := (c0 + c1) * 0.5
	var rr: float = (float(sh[0][0]) + float(sh[1][0])) * 0.5 + c0.distance_to(c1) * 0.3
	if t.has("grip_r"):
		rr = float(t.grip_r) * s
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = gc
	b.set_meta("gc", gc)
	b.set_meta("r", rr)
	b.set_meta("type", t.id)
	b.add_child(visual(t))
	return b


static func visual(t: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(t)
	if set_of(t) in ["staff", "guest"]:
		mi.set_meta("keep_distance", true)
	return mi


static func mesh(t: Dictionary) -> ArrayMesh:
	if _cache.has(t.id):
		return _cache[t.id]
	if set_of(t) == "eggs":
		_cache[t.id] = _skin_egg(int(t.atlas))
		return _cache[t.id]
	var sid := str(t.base) if set_of(t) in ["staff", "guest"] else str(t.id)
	if Sculpt.has(sid) and set_of(t) not in ["keys", "badges", "figures"]:
		var sm := Sculpt.mesh(sid, float(t.s), t.c, t.c2, set_of(t) == "staff")
		if set_of(t) in ["staff", "guest"]:
			sm.set_meta("character", true)
		_cache[t.id] = sm
		return sm
	var root := Node3D.new()
	if t.has("of"):
		if set_of(t) == "badges":
			_badge(root, t)
		else:
			_figure(root, t)
	elif t.has("base") or t.id == "k_coin" or t.id == "k_claw":
		_keyring(root, t)
	else:
		_build_into(root, t)
	var mi := Mk.merge(root)
	var am: ArrayMesh = mi.mesh
	root.free()
	_cache[t.id] = am
	return am


static func _build_into(root: Node3D, t: Dictionary) -> void:
	var s: float = t.s
	var c: Color = t.c
	var c2: Color = t.c2
	if Sculpt.has(str(t.id)):
		Sculpt.into(root, str(t.id), s, c, c2)
		return
	if t.id == "egg":
		_egg(root, s, c, c2)


static func _tag(r: Node3D, rb: float, s: float) -> void:
	var tg := Mk.box(r, Vector3(0.016 * s, 0.022 * s, 0.0016), Vector3(rb * 0.66, -rb * 0.52, -rb * 0.6), Mk.mat(Color("#f4f3ee"), 0.8), Vector3(12, -42, 0))
	Mk.box(r, Vector3(0.016 * s, 0.005 * s, 0.0018), tg.position + Vector3(0, 0.006 * s, 0), Mk.mat(Color("#d8434b"), 0.7), Vector3(12, -42, 0))


## 같이 놀기 캐릭터 모양. "dog"는 캐릭터 전용, 나머지는 인형 그대로.
static func avatar_mesh(id: String) -> ArrayMesh:
	if is_staff(id):
		return mesh(staff_by(id))
	if id == "dog":
		if not _cache.has("@dog"):
			_cache["@dog"] = Sculpt.mesh("dog", 1.0, Color("#d9a66b"), Color("#fff4e4"))
			_cache["@dog"].set_meta("character", true)
		return _cache["@dog"]
	return mesh(by_id(id) if has_id(id) else by_id("cat"))


## 캐릭터로 고를 수 있는 인형인지 (배지 · 열쇠고리는 뺀다).
static func avatar_ok(t: Dictionary) -> bool:
	return not (set_of(t) in ["badges", "keys"])


## A small plush on a chain with a metal ring, or the coin / golden claw keyrings.
static func _keyring(r: Node3D, t: Dictionary) -> void:
	var metal := Mk.mat(Color("#c9ccd2"), 0.25, 0.9)
	var top := 0.075
	if t.has("base"):
		var holder := Node3D.new()
		holder.scale = Vector3.ONE * 0.6
		r.add_child(holder)
		_build_into(holder, by_id(t.base))
		top = 0.063 if t.base != "egg" else 0.02
		if t.base == "egg":
			holder.rotation_degrees = Vector3(70, 0, 0)
			holder.position = Vector3(0, 0.0, 0)
	elif t.id == "k_coin":
		var face := Mk.mat(Color("#d3d6db"), 0.35, 0.6)
		var rim := Mk.mat(Color("#8d9096"), 0.35, 0.6)
		Mk.cyl(r, 0.034, 0.008, Vector3(0, 0.02, 0), rim, Vector3(90, 0, 0), -1.0, 32)
		Mk.cyl(r, 0.029, 0.0095, Vector3(0, 0.02, 0), face, Vector3(90, 0, 0), -1.0, 32)
		Mk.cyl(r, 0.02, 0.01, Vector3(0, 0.02, 0), rim, Vector3(90, 0, 0), -1.0, 28)
		Mk.cyl(r, 0.016, 0.0105, Vector3(0, 0.02, 0), face, Vector3(90, 0, 0), -1.0, 28)
		Mk.box(r, Vector3(0.008, 0.008, 0.011), Vector3(0, 0.02, 0), rim)
		top = 0.055
	else:
		var gold := Mk.mat(Color("#e2b84a"), 0.22, 0.95)
		Mk.cyl(r, 0.016, 0.02, Vector3(0, 0.045, 0), gold)
		Mk.cyl(r, 0.011, 0.012, Vector3(0, 0.06, 0), Mk.mat(Color("#8a6a1e"), 0.4, 0.6))
		for i in 3:
			var a := TAU * i / 3.0
			var d := Vector3(sin(a), 0, cos(a))
			var p1 := Mk.cap(r, 0.0035, 0.034, Vector3(0, 0.03, 0) + d * 0.016, gold)
			Mk.aim_y(p1, -(d * 0.5 + Vector3(0, -1, 0)).normalized() * -1.0)
			var p2 := Mk.cap(r, 0.003, 0.026, Vector3(0, 0.006, 0) + d * 0.02, gold)
			Mk.aim_y(p2, (Vector3(0, 1, 0) + d * 0.6).normalized())
		top = 0.068
	for k in 3:
		var lk := Mk.cap(r, 0.0022, 0.012, Vector3(0, top + 0.005 + k * 0.009, 0), metal, Vector3(0, 90.0 * k, 0 if k % 2 == 0 else 90))
		lk.name = "chain%d" % k
	var tm := TorusMesh.new()
	tm.inner_radius = 0.012
	tm.outer_radius = 0.0155
	tm.rings = 24
	tm.ring_segments = 8
	Mk.part(r, tm, Vector3(0, top + 0.044, 0), metal, Vector3(90, 0, 0))


# --- 계란이 ---------------------------------------------------------------------

## A round tin badge: coloured face in a metal rim, a flattened little plush on it, a pin behind.
static func _badge(r: Node3D, t: Dictionary) -> void:
	Mk.cyl(r, 0.037, 0.007, Vector3(0, 0.04, 0), Mk.mat(t.c2, 0.3, 0.5), Vector3(90, 0, 0), -1.0, 36)
	Mk.cyl(r, 0.033, 0.0076, Vector3(0, 0.04, 0.0002), Mk.mat(t.c, 0.4), Vector3(90, 0, 0), -1.0, 36)
	var b := by_id(t.of)
	var k := 0.34 / maxf(1.0, float(b.s))
	var holder := Node3D.new()
	holder.scale = Vector3(k, k, k * 0.42)
	holder.position = Vector3(0, 0.034, 0.004)
	r.add_child(holder)
	_build_into(holder, b)
	Mk.box(r, Vector3(0.03, 0.004, 0.004), Vector3(0, 0.05, -0.0058), Mk.mat(Color("#c9ccd2"), 0.25, 0.9))


## A small figure of a plush standing on a clear round base with a coloured rim.
static func _figure(r: Node3D, t: Dictionary) -> void:
	Mk.cyl(r, 0.034, 0.006, Vector3(0, -0.047, 0), Mk.glass(Color(0.9, 0.95, 1.0, 0.45)), Vector3.ZERO, -1.0, 32)
	Mk.cyl(r, 0.035, 0.002, Vector3(0, -0.051, 0), Mk.mat(t.c, 0.4), Vector3.ZERO, -1.0, 32)
	var b := by_id(t.of)
	var k := 0.55 / maxf(1.0, float(b.s))
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * k
	holder.position = Vector3(0, -0.044 - bottom(b) * k, 0)
	r.add_child(holder)
	_build_into(holder, b)


## A point on the yolk (an ellipsoid) and its outward normal, for direction d.
static func _on_ell(c: Vector3, a: Vector3, d: Vector3) -> Array:
	var u := d.normalized()
	return [c + Vector3(u.x * a.x, u.y * a.y, u.z * a.z), Vector3(u.x / a.x, u.y / a.y, u.z / a.z).normalized()]


## Fried-egg white: a soft slab with a wavy outline, flat on top and rounded at the rim.
static func _puddle(r: Node3D, s: float, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 56
	var rings: Array = [0.0, 0.25, 0.5, 0.7, 0.84, 0.93, 0.98, 1.0]
	var top_h := 0.017 * s
	var bot_h := 0.011 * s
	var verts: Array = []
	for side in 2:
		for ri in rings.size():
			var f: float = rings[ri]
			var y: float = top_h * pow(maxf(0.0, 1.0 - pow(f, 5.0)), 0.35) if side == 0 else -bot_h * pow(maxf(0.0, 1.0 - pow(f, 7.0)), 0.3)
			for k in seg:
				var th := TAU * k / seg
				var rad := 1.0 + 0.1 * sin(2.0 * th + 0.7) + 0.07 * sin(3.0 * th + 2.1) + 0.04 * sin(5.0 * th + 0.4)
				var v := Vector3(cos(th) * rad * f * 0.093 * s, y, sin(th) * rad * f * 0.072 * s)
				st.set_uv(Vector2(v.x, v.z) * 6.0)
				st.add_vertex(v)
				verts.append(v)
	var nr := rings.size()
	for side in 2:
		var base := side * nr * seg
		for ri in nr - 1:
			for k in seg:
				var k2 := (k + 1) % seg
				var a0 := base + ri * seg + k
				var a1 := base + ri * seg + k2
				var b0 := base + (ri + 1) * seg + k
				var b1 := base + (ri + 1) * seg + k2
				if side == 0:
					st.add_index(a0); st.add_index(b1); st.add_index(b0)
					st.add_index(a0); st.add_index(a1); st.add_index(b1)
				else:
					st.add_index(a0); st.add_index(b0); st.add_index(b1)
					st.add_index(a0); st.add_index(b1); st.add_index(a1)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	r.add_child(mi)


## A smooth stitched line through points on the surface (n = outward normal near them).
static func _line(r: Node3D, pts: Array, n: Vector3, th: float, m: Material) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var y := (b - a).normalized()
		var x := y.cross(n).normalized()
		var z := x.cross(y).normalized()
		var mi := Mk.cap(r, th, a.distance_to(b) + th * 2.0, (a + b) * 0.5 + n * th * 0.35, m)
		mi.basis = Basis(x, y, z)


static func _egg(r: Node3D, s: float, c: Color, c2: Color) -> void:
	_puddle(r, s, Mk.fabric(c2))
	# yolk with a slightly darker rim at its base, like the drawing
	var yc := Vector3(-0.006, 0.012, -0.004) * s
	var ya := Vector3(0.0483, 0.0155, 0.042) * s
	Mk.sph(r, 0.042 * s, yc - Vector3(0, 0.003 * s, 0), Mk.fabric(c.darkened(0.1)), Vector3(1.165, 0.33, 1.01), 28)
	Mk.sph(r, 0.042 * s, yc, Mk.fabric(c), Vector3(1.15, 0.37, 1.0), 28)
	# face: two long closed-eye lines (the right one droops at its end) and a small "c" mouth
	var ink := Mk.mat(Color("#2a2320"), 0.55)
	for e in [[Vector3(-0.55, 0.55, 0.62), 5.0], [Vector3(0.48, 0.55, 0.66), -18.0]]:
		var on := _on_ell(yc, ya, e[0])
		var p: Vector3 = on[0]
		var n: Vector3 = on[1]
		var side := (Vector3.RIGHT - n * Vector3.RIGHT.dot(n)).normalized().rotated(n, deg_to_rad(float(e[1])))
		var pts: Array = []
		for k in 5:
			var t := -1.0 + k * 0.5
			var q := p + side * t * 0.016 * s
			var oq := _on_ell(yc, ya, q - yc)
			pts.append(oq[0])
		_line(r, pts, n, 0.0023 * s, ink)
	var mo := _on_ell(yc, ya, Vector3(-0.05, 0.12, 1.0))
	var mp: Vector3 = mo[0]
	var mn: Vector3 = mo[1]
	var u := (Vector3.RIGHT - mn * Vector3.RIGHT.dot(mn)).normalized()
	var v := mn.cross(u).normalized()
	var arc: Array = []
	for i in 11:
		var ang := deg_to_rad(50.0 + i * 26.0)
		arc.append(mp + (u * cos(ang) + v * sin(ang)) * 0.0062 * s)
	_line(r, arc, mn, 0.0022 * s, ink)
	_tag(r, 0.07 * s, s)


# --- 에그 (계란이의 모험 계란 302종) ------------------------------------------------
# assets/eggs/body.png and hat.png are rendered from that game's own drawings by tools/egg_atlas.html:
# 18 columns of 132 x 154 px cells, each cell = SVG viewBox -24 -44 168 196, egg path inside x 8..112, y 6..136.

const ATLAS_COLS := 18
const ATLAS_ROWS := 17
const VB := Rect2(-24, -44, 168, 196)
const EGG_K := 0.15 / 130.0
const EGG_DEPTH := 0.82

static var _eggs_ready := false
static var _egg_body_mat: StandardMaterial3D
static var _egg_hat_mat: StandardMaterial3D


## Adds the 302 eggs as plush types (set "eggs"). Admin-only eggs are rarer.
static func ensure_eggs() -> void:
	if _eggs_ready:
		return
	_eggs_ready = true
	var f := FileAccess.open("res://assets/eggs/skins.json", FileAccess.READ)
	if f == null:
		return
	var list: Variant = JSON.parse_string(f.get_as_text())
	if not (list is Array):
		return
	for k in (list as Array):
		var d: Dictionary = k
		var col := Color(str(d.shell))
		TYPES.append({"id": "e_" + str(d.id), "name": str(d.name), "s": 1.0, "w": 2 if bool(d.admin) else 8,
			"c": col, "c2": col, "set": "eggs", "atlas": int(d.i), "admin": bool(d.admin), "no": int(d.i) + 1})


static func _egg_mats() -> void:
	if _egg_body_mat != null:
		return
	_egg_body_mat = StandardMaterial3D.new()
	_egg_body_mat.albedo_texture = load("res://assets/eggs/body.png")
	_egg_body_mat.roughness = 0.8
	_egg_body_mat.rim_enabled = true
	_egg_body_mat.rim = 0.15
	_egg_body_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_egg_back_mat = _egg_body_mat.duplicate() as StandardMaterial3D
	_egg_back_mat.albedo_texture = load("res://assets/eggs/back.png")
	_egg_hat_mat = StandardMaterial3D.new()
	_egg_hat_mat.albedo_texture = load("res://assets/eggs/hat.png")
	_egg_hat_mat.roughness = 0.8
	_egg_hat_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_egg_hat_mat.alpha_scissor_threshold = 0.5
	_egg_hat_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_egg_hat_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Atlas UV for a viewBox point in cell i.
static func _cell_uv(i: int, vx: float, vy: float) -> Vector2:
	var col := i % ATLAS_COLS
	var row := int(i / float(ATLAS_COLS))
	var lu := (vx - VB.position.x) / VB.size.x
	var lv := (vy - VB.position.y) / VB.size.y
	return Vector2((col + lu) / ATLAS_COLS, (row + lv) / ATLAS_ROWS)


static func _bez(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t


## A soft egg turned on a lathe from the drawing's own outline. The front half wears the drawing
## (face included), the back half wears it without the face, and a cut-out card through the middle
## shows whatever sticks out of the shell. The print is pulled slightly inward so the drawing's
## black outline doesn't smear along the sides.
static func _skin_egg(i: int) -> ArrayMesh:
	_egg_mats()
	var prof: Array = []
	for k in 25:
		prof.append(_bez(Vector2(60, 6), Vector2(90, 6), Vector2(112, 56), Vector2(112, 88), k / 24.0))
	for k in range(1, 25):
		prof.append(_bez(Vector2(112, 88), Vector2(112, 118), Vector2(89, 136), Vector2(60, 136), k / 24.0))
	var am := ArrayMesh.new()
	var cols := 19
	for half in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pr in prof:
			var pv: Vector2 = pr
			var rad := (pv.x - 60.0) * EGG_K
			var y := (71.0 - pv.y) * EGG_K
			for c in cols:
				var ang := -PI / 2.0 + PI * c / (cols - 1) + (PI if half == 1 else 0.0)
				var x := sin(ang) * rad
				var z := cos(ang) * rad * EGG_DEPTH
				st.set_uv(_cell_uv(i, 60.0 + (x / EGG_K) * 0.93, 71.0 + (pv.y - 71.0) * 0.955))
				st.add_vertex(Vector3(x, y, z))
		for r in prof.size() - 1:
			for c in cols - 1:
				var i0 := r * cols + c
				var i1 := i0 + 1
				var j0 := (r + 1) * cols + c
				var j1 := j0 + 1
				st.add_index(i0); st.add_index(j1); st.add_index(j0)
				st.add_index(i0); st.add_index(i1); st.add_index(j1)
		st.generate_normals()
		st.set_material(_egg_body_mat if half == 0 else _egg_back_mat)
		st.commit(am)
	var hq := SurfaceTool.new()
	hq.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := (VB.position.x - 60.0) * EGG_K
	var x1 := (VB.end.x - 60.0) * EGG_K
	var y0 := (71.0 - VB.position.y) * EGG_K
	var y1 := (71.0 - VB.end.y) * EGG_K
	var corners := [[Vector3(x0, y0, 0), Vector2(VB.position.x, VB.position.y)], [Vector3(x1, y0, 0), Vector2(VB.end.x, VB.position.y)],
		[Vector3(x1, y1, 0), Vector2(VB.end.x, VB.end.y)], [Vector3(x0, y1, 0), Vector2(VB.position.x, VB.end.y)]]
	hq.set_normal(Vector3.BACK)
	for c in corners:
		hq.set_uv(_cell_uv(i, (c[1] as Vector2).x, (c[1] as Vector2).y))
		hq.add_vertex(c[0])
	for idx in [0, 1, 2, 0, 2, 3]:
		hq.add_index(idx)
	hq.set_material(_egg_hat_mat)
	hq.commit(am)
	return am


static var _egg_back_mat: StandardMaterial3D
static var _shade: StandardMaterial3D
static var _hat_shade: StandardMaterial3D


## Paints a plush as a dark shape (for ones you haven't won yet). Cut-out cards keep their outline.
static func silhouette(mi: MeshInstance3D) -> void:
	if _shade == null:
		_shade = Mk.mat(Color("#4a4540"), 0.95)
	for k in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(k) as BaseMaterial3D
		if m != null and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			if _hat_shade == null:
				_hat_shade = m.duplicate() as StandardMaterial3D
				_hat_shade.albedo_color = Color("#4a4540")
				_hat_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.set_surface_override_material(k, _hat_shade)
		else:
			mi.set_surface_override_material(k, _shade)
