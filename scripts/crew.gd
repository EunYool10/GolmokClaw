class_name Crew
extends Node3D
## 1.19.0: 운영진은 아홉 명. 3층 상황실에 셋(곰 · 토끼 · 펭귄)과 화장실 하나(병아리), 1층 · 2층에 하나씩(고양이 · 강아지),
## 지하에 둘(여우 · 너구리), 포장마차에 하나(돼지). 맡은 층의 여러 곳을 돌며 닦고 · 채우고 · 쓸고 · 살핀다.
## 길을 막으면 말로 비켜 달라고 할 수 있고, 이름을 부르면 걸어서 온다. E로 말을 걸면 이야기 칸이 열려서 계속 이야기할 수 있다 (chat.gd).
## 1층에는 손님이 가끔 한 명에서 세 명까지 놀러 오고, 2층에는 늘 두세 명이 돌아다닌다. 안 비켜 주면 상황실에 알린다.
## 내가 날고 있을 때 불러서 온 운영진만 같이 난다 (1.23.1: 그냥 곁에 있는 운영진은 걷는다). 대피 훈련을 하면 모두 골목으로 나왔다가 끝나면 제자리로 돌아간다.
## 길은 층마다 바닥을 격자로 나눠 벽(충돌 층 8)을 피해서 찾는다 (격자는 몇 프레임에 나눠 만든다).
## 문은 다가가면 열고 지나가면 닫는다. 몸은 충돌 층 64: 나는 지나갈 수 없고, 운영진끼리는 겹쳐도 된다.

const NAMES := ["운영진 곰", "운영진 토끼", "운영진 펭귄", "운영진 고양이", "운영진 강아지", "운영진 여우", "운영진 너구리",
	"운영진 돼지", "운영진 병아리"]
const LOOK := ["staff_bear", "staff_rabbit", "staff_penguin", "staff_cat", "staff_dog", "staff_fox", "staff_raccoon", "staff_pig", "staff_chick"]
const FEM := [false, true, false, true, false, true, false, false, true]
const JOB := ["desk", "desk", "desk", "f1", "f2", "b1", "store", "cart", "wc3"]
## 한 사람이 맡은 곳들과 그곳에 가는 정도
## (1.23.0: 한 층에만 있지 않고 다른 층 · 골목 · 큰길까지 돈다. 병아리는 모든 층의 화장실을 돌고, 상황실은 가끔 순찰을 나간다)
const AREAS := {"desk": [["desk", 5], ["shop", 1], ["play", 1], ["street", 2], ["eps", 1], ["store", 1]],
	"f1": [["shop", 5], ["wc1", 2], ["super", 2], ["laundry", 2], ["street", 4]],
	"f2": [["hall2", 3], ["lounge", 2], ["play", 3], ["wc2", 2], ["shop", 1], ["street", 1]], "b1": [["eps", 3], ["wcb", 2], ["store", 2], ["street", 1]],
	"store": [["store", 3], ["super", 2], ["lounge", 1], ["shop", 1]], "wc3": [["wc3", 3], ["wc2", 2], ["wc1", 2], ["wcb", 2]],
	"guest1": [], "guest2": [["g2", 1]]}
const HOME := {"desk": "3층 상황실", "f1": "1층", "f2": "2층", "b1": "지하", "store": "지하 창고", "cart": "포장마차", "wc3": "3층 화장실"}
## 부르는 이름 (한글은 띄어쓰기를 뺀 글에서, 영어는 그대로)
const CALL := ["곰|\\bbear", "토끼|rabbit|bunny", "펭귄|penguin", "고양이|냥이|\\bcat\\b|kitty", "강아지|멍멍이|댕댕이|\\bdog\\b|puppy",
	"여우|\\bfox", "너구리|raccoon", "돼지|꿀꿀이|\\bpig\\b", "병아리|삐약이|\\bchick\\b"]
const PLACE := {"desk": "3층 상황실", "shop": "1층 매장", "hall2": "2층 홀", "lounge": "2층 쉼터", "eps": "EPS실", "super": "골목 슈퍼",
	"cart": "포장마차", "laundry": "골목 세탁소", "wc1": "1층 화장실", "wc2": "2층 화장실", "wc3": "3층 화장실", "wcb": "지하 화장실", "dev": "지하",
	"store": "지하 창고", "street": "골목", "play": "2층 놀이방"}
## 맡은 곳에서 일하는 자리: [서는 곳, 바라보는 곳, 하는 일, (더 자주 고르는 정도)] 또는 ["@물건", 그쪽에서 다가갈 곳, 하는 일]
const SPOTS := {
	"desk": [[Vector3(89.2, 0, -1.0), Vector3(89.6, 1.2, -1.0), "check"], [Vector3(91.0, 0, 0.4), Vector3(91.6, 1.2, 0.4), "check"],
		[Vector3(86.4, 0, -2.7), Vector3(86.4, 1.6, -3.4), "check"], [Vector3(90.6, 2.3, -2.75), Vector3(90.6, 3.7, -3.4), "check"],
		[Vector3(77.4, 0, -0.5), Vector3(76.9, 1.0, -0.6), "check"], [Vector3(76.62, 0, 1.4), Vector3(76.0, 1.5, 1.4), "check"]],
	"shop": [[Vector3(0, 0, 0.8), Vector3(0, 1.0, -0.52), "wipe"], [Vector3(1.3, 0, 0.8), Vector3(1.3, 1.0, -0.52), "wipe"],
		[Vector3(2.6, 0, 0.8), Vector3(2.6, 1.0, -0.52), "wipe"], [Vector3(2.98, 0, 3.2), Vector3(4.3, 1.0, 3.2), "wipe"],
		["@shelf", Vector3(0, 0, 1.5), "stock"], ["@changer", Vector3(0, 0, 1.6), "check"], ["@eggbook", Vector3(0, 0, 2.2), "stock"],
		[Vector3(1.0, 0, 2.6), Vector3(1.0, 0, 3.6), "mop"], [Vector3(-2.0, 0, 2.3), Vector3(-2.0, 0, 3.3), "mop"]],
	"hall2": [[Vector3(40.8, 0, 0.62), Vector3(40.8, 1.0, 1.85), "wipe"], ["@ltdshelf", Vector3(40, 0, 0.6), "stock"],
		["@ltdboard", Vector3(40.8, 0, 0), "check"], [Vector3(39.6, 0, 0.3), Vector3(39.6, 0, 1.3), "mop"],
		[Vector3(38.9, 0, -0.9), Vector3(39.9, 0, -0.9), "mop"]],
	"lounge": [["@vend", Vector3(39.5, 0, 0), "stock"], ["@sofa", Vector3(41.0, 0, 0), "wipe"], [Vector3(40.3, 0, -0.95), Vector3(40.3, 0, 0.05), "mop"]],
	"play": [["@punch", Vector3(40, 0, -5.2), "check"], ["@rhythm", Vector3(40, 0, -5.2), "wipe"], ["@booth", Vector3(40, 0, -5.2), "check"],
		["@prize", Vector3(40, 0, -5.2), "stock"], ["@figures", Vector3(40, 0, -5.2), "wipe"], ["@badges", Vector3(40, 0, -5.2), "stock"],
		["@cap:1", Vector3(40, 0, -5.2), "wipe"]],
	"eps": [["@eps_panel", Vector3(-36.1, 0, 0.75), "check"], ["@eps_valve", Vector3(-35.45, 0, -1.4), "check"], ["@eps_hydrant", Vector3(-35.6, 0, 1.55), "check"],
		["@fx:eps2:acb", Vector3(-34.2, 0, -0.9), "check"], ["@fx:eps2:gen", Vector3(-31.9, 0, -1.0), "check"], ["@fx:eps2:kvm", Vector3(-31.9, 0, -0.6), "check"],
		["@fx:eps2:pump", Vector3(-31.3, 0, 1.3), "check"], ["@fx:eps2:pms", Vector3(-34.2, 0, 0.6), "check"]],
	"super": [[Vector3(8.45, 0, 3.9), Vector3(7.9, 1.0, 3.9), "type", 3], ["@su_fridge", Vector3(6.9, 0, 1.6), "stock"],
		["@su_snack", Vector3(6.7, 0, 2.1), "stock"], ["@su_case", Vector3(7.1, 0, 2.2), "stock"]],
	"cart": [[Vector3(0.4, 0, 11.04), Vector3(0.4, 1.0, 10.3), "stir", 2], [Vector3(-0.15, 0, 11.04), Vector3(-0.15, 1.0, 10.3), "stir"],
		[Vector3(0.85, 0, 11.04), Vector3(0.85, 1.0, 10.3), "stir"]],
	"laundry": [["@lw_wash", Vector3(-6.3, 0, 3.3), "fold", 2], [Vector3(-5.6, 0, 2.5), Vector3(-5.0, 0.9, 2.5), "fold"],
		[Vector3(-7.4, 0, 3.3), Vector3(-7.4, 0, 4.3), "mop"]],
	# 2층 손님이 구경하고 노는 곳
	"g2": [["@punch", Vector3(40, 0, -5.2), "look"], ["@rhythm", Vector3(40, 0, -5.2), "look"], ["@booth", Vector3(40, 0, -5.2), "look"],
		["@prize", Vector3(40, 0, -5.2), "look"], ["@figures", Vector3(40, 0, -5.2), "look"], ["@cap:1", Vector3(40, 0, -5.2), "look"],
		["@vend", Vector3(39.5, 0, 0), "look"], ["@ltdshelf", Vector3(40, 0, 0.6), "look"]],
	"dev": [["@monitor", Vector3(-44.0, 0, 0.3), "type", 2], ["@note", Vector3(-44.2, 0, 0.2), "check"]],
	"store": [[Vector3(-40.0, 0, 0.5), Vector3(-40.0, 1.0, 1.9), "stock"], [Vector3(-39.0, 0, -0.8), Vector3(-39.0, 1.0, -2.0), "stock"],
		[Vector3(-41.4, 0, -0.4), Vector3(-42.4, 1.0, -0.4), "check"], [Vector3(-38.6, 0, 1.0), Vector3(-38.6, 0, 2.0), "mop"]],
	"street": [[Vector3(-5.5, 0, 6.3), Vector3(-5.5, 1.0, 7.6), "check"], [Vector3(-1.6, 0, 6.5), Vector3(-1.6, 1.0, 7.6), "check"],
		[Vector3(3.3, 0, 6.5), Vector3(3.3, 1.0, 7.6), "check"], [Vector3(7.3, 0, 6.3), Vector3(8.4, 1.0, 6.3), "check"],
		[Vector3(-5.6, 0, 10.3), Vector3(-5.6, 1.0, 11.4), "check"], [Vector3(5.6, 0, 10.2), Vector3(5.6, 1.0, 11.4), "check"],
		[Vector3(-3.4, 0, 10.2), Vector3(-1.9, 1.0, 10.2), "check"], [Vector3(-11.1, 0, 3.6), Vector3(-14.0, 1.0, 3.0), "check"],
		[Vector3(-11.0, 0, 10.7), Vector3(-14.0, 1.0, 11.4), "check"], [Vector3(-11.1, 0, 0.6), Vector3(-10.35, 0.6, 1.4), "check"],
		[Vector3(-8.7, 0, 5.3), Vector3(-9.1, 1.4, 4.6), "check"]],
}
## 일마다 머무는 시간 (초)
const DUR := {"type": [30.0, 70.0], "wipe": [8.0, 14.0], "mop": [10.0, 16.0], "stock": [8.0, 14.0], "check": [6.0, 11.0],
	"stir": [16.0, 30.0], "fold": [10.0, 18.0]}
## 자리: 상황실 홀의 뒷줄 두 책상 (control.gd _consoles)과 영상 벽 앞 줄의 책상 (_desks의 0번)
const SEAT := [[Vector3(5.95, 0, 0.2), 0.0, "seat_a"], [Vector3(7.6, 0, 0.2), 0.0, "seat_b"]]
const CELL := 0.2
const SPEED := 1.35
const SCALE := 6.0
## 층과 층을 잇는 곳: [이 층, 다가가는 곳, 다음 층, 나오는 곳, 이쪽 문, 저쪽 문, 지나는 시간, (계단을 밟고 내려가는 곳)]
const PORT := [
	["f3", Vector3(77.0, 0, 3.45), "f2", Vector3(41.9, 0, 0.35), "c:b", "c:a", 2.4],
	["f2", Vector3(42.56, 0, 0.35), "f3", Vector3(77.0, 0, 2.7), "c:a", "c:b", 2.4],
	["f2", Vector3(42.2, 0, -0.33), "f1", Vector3(-0.45, 0, -1.62), "", "", 1.6, Vector3(42.2, -0.9, -1.8)],
	["f1", Vector3(-0.45, 0, -1.62), "f2", Vector3(42.2, -0.9, -1.8), "f:up", "", 2.0],
	["f1", Vector3(-2.3, 0, -1.62), "b1", Vector3(-38.1, 0, -1.35), "", "", 1.6, Vector3(-2.3, -0.9, -3.1)],
	["b1", Vector3(-38.1, 0, -1.35), "f1", Vector3(-2.3, -0.9, -3.1), "", "", 1.6],
	["f1", Vector3(1.9, 0, 4.36), "st", Vector3(1.9, 0, 5.25), "", "", 0.4],
	["st", Vector3(1.9, 0, 4.64), "f1", Vector3(1.9, 0, 3.75), "", "", 0.4],
	["f3", Vector3(85.3, 0, 2.93), "f35", Vector3(89.15, 2.3, 2.93), "", "", 0.0, Vector3(88.6, 2.3, 2.93), 2.7],
	["f35", Vector3(89.15, 2.3, 2.93), "f3", Vector3(85.05, 0, 2.93), "", "", 0.0, Vector3(85.4, 0, 2.93), 2.5],
]
## 격자를 만들 때 넘지 않는 범위 (x, z). 골목(st)에는 슈퍼 · 세탁소 안도 들어간다.
const CLIP := {"f1": Rect2(-12, -7, 24, 11.6), "st": Rect2(-16, -1.6, 34, 17.1), "f2": Rect2(26, -8, 28, 16),
	"f3": Rect2(66, -6, 28, 14), "f35": Rect2(88.7, -9.0, 43.4, 19.0), "b1": Rect2(-46, -9, 16, 15)}
## 층마다 누구나 지나다니는 자리. 여기서 걸어서 닿지 않는 칸은 길로 치지 않는다.
const HUB := {"f1": Vector3(1.0, 0, 2.6), "st": Vector3(1.0, 0, 6.5), "f2": Vector3(40.0, 0, 0.3), "f3": Vector3(77.0, 0, 2.9), "f35": Vector3(90.2, 2.3, 2.2),
	"b1": Vector3(-39.0, 0, -0.6)}
## 큰길 인도에서 걸어 다닐 수 있는 끝 (z). 손님은 이 바깥, 큰길 저쪽에서 걸어 들어오고 나간다 (1.23.0).
const ENDS := Vector2(-1.0, 13.1)
const WAY_X := -11.1
const FAR_N := Vector3(WAY_X, 0, -24.0)
const FAR_S := Vector3(WAY_X, 0, 34.0)
## 화면에 띄우는 말 (assets/voice의 녹음과 같은 순서: 키 + SUF[j] + _m / _f)
const SAY := {
	"cr_here": ["저 왔어요. 무슨 일이에요?", "도착했어요. 뭘 도와드릴까요?", "많이 기다리셨죠? 저 왔어요."],
	"cr_bye": ["그럼 저는 상황실로 돌아갈게요.", "이제 괜찮죠? 먼저 올라갈게요."],
	"cr_ok": ["다행이에요. 무슨 일 있으면 또 불러 주세요."],
	"cr_work": ["지금 카메라 화면을 확인하고 있어요.", "순찰 기록을 정리하는 중이에요.", "조금만요. 이것만 마저 쓸게요.", "수고 많으세요. 오늘은 조용하네요."],
	"c_aside": ["아, 네! 비켜 드릴게요.", "앗, 죄송해요. 지나가세요.", "네, 먼저 지나가세요."],
	"c_pass": ["잠깐 지나갈게요.", "실례합니다, 지나갈게요."],
	"c_come": ["네, 지금 갈게요!", "네! 금방 가요."],
	"c_follow": ["네, 따라갈게요.", "좋아요, 같이 가요."],
	"c_hi": ["안녕하세요! 좋은 하루 보내세요.", "어서 오세요. 즐겁게 놀다 가세요.", "네, 안녕하세요!"],
	"c_thx": ["별말씀을요.", "천만에요. 언제든 말씀하세요."],
	"c_sorry": ["괜찮아요. 신경 쓰지 마세요."],
	"c_huh": ["네? 뭐라고 하셨어요?", "음, 잘 못 들었어요."],
	"c_yes": ["네? 부르셨어요?", "네, 무슨 일이세요?"],
	"c_back": ["네, 그럼 저는 일하러 갈게요.", "알겠어요. 필요하면 또 불러 주세요."],
	"c_ask": ["손님, 기다리는 분이 계세요. 양보해 주시겠어요?", "손님, 다른 분도 하실 수 있게 비켜 주세요."],
	"c_job_shop": ["기계 유리를 닦고 있어요. 반짝반짝하죠?", "인형이 적은 기계가 있나 보고 있어요."],
	"c_job_hall2": ["2층 한정 기계를 살펴보는 중이에요.", "바닥이 미끄럽지 않게 닦고 있어요."],
	"c_job_lounge": ["자판기에 음료를 채우고 있어요.", "쉼터는 늘 깨끗해야죠. 편히 쉬다 가세요."],
	"c_job_eps": ["전기 설비를 점검하고 있어요. 손대면 안 돼요!", "계량기 숫자를 적고 있어요."],
	"c_job_super": ["어서 오세요, 골목 슈퍼예요!", "진열대에 물건을 채우는 중이에요."],
	"c_job_cart": ["오뎅 국물이 아주 잘 우러났어요.", "따끈한 거 하나 드시고 가세요."],
	"c_job_laundry": ["빨래를 개고 있어요. 보송보송하죠?", "세탁기 돌아가는 소리가 참 좋아요."],
	"c_job_wc": ["화장실을 깨끗하게 청소하고 있어요.", "바닥이 젖었으니 조심하세요."],
	"c_job_dev": ["조용히 일하는 중이에요. 쉿!", "여기는 아는 사람만 오는 곳이에요."],
	"c_job_store": ["창고 물건 개수를 세고 있어요.", "상자가 무거워서 조심조심 옮기는 중이에요."],
	"c_job_street": ["골목을 한 바퀴 돌고 있어요. 이상 없어요!", "밤길 조심하세요. 제가 지키고 있을게요."],
	"c_job_play": ["놀이방 기계가 잘 돌아가나 보고 있어요.", "펀치 기계 기록, 한번 깨 보세요!"],
	"g_play": ["어, 거의 잡았는데!", "한 판만 더 해야지."],
	"g_yes": ["아, 죄송해요! 하세요.", "제가 너무 오래 했죠? 비켜 드릴게요."],
	"g_wait": ["잠깐만요, 이번 판만 하고요.", "조금만 기다려 주세요. 거의 다 했어요."],
	"g_no": ["싫은데요? 제가 먼저 왔거든요.", "기다리세요. 아직 안 끝났어요.", "흥, 다른 기계 하세요."],
	"g_go": ["알았어요, 알았어. 갈게요.", "네, 죄송해요. 이만 갈게요."],
	"g_out": ["치, 알았어요. 나갈게요."],
	"g_bye": ["오늘 재밌었어요. 안녕히 계세요!"],
}
## 말풍선으로만 하는 말 (목소리 없음)
const G_LOOK := {"punch": ["기록이 또 안 깨지네.", "이번엔 진짜 세게 칠 거야!"], "rhythm": ["박자 맞추기 어렵다.", "손가락이 안 따라가요."], "booth": ["사진 잘 나오겠다!", "표정 연습 좀 해야지."],
	"prize": ["저 상품 갖고 싶다.", "쿠폰을 더 모아야겠어요."], "figures": ["피규어가 정말 멋지네요.", "하나만 골라야 한다면… 어렵다."], "cap:1": ["뭐가 나올까? 두근두근.", "캡슐은 여는 맛이죠."],
	"vend": ["뭐 마시지?", "시원한 거 하나 마셔야겠다."], "ltdshelf": ["한정 인형이다!", "이건 꼭 뽑고 싶어요."]}
const DRILL_SAY := ["대피 훈련이에요! 밖으로 나가요!", "천천히, 뛰지 말고 나가세요!", "저를 따라오세요!", "골목으로 모여요!"]
const DRILL_IN := ["다 나왔어요!", "무사히 도착!", "저도 왔어요!", "여기 있어요!"]
const JOKER_K := 0
const SUF := ["", "_b", "_c", "_d"]
const STAY := 25.0
## 손님: 코알라는 바로 비켜 주고, 다람쥐는 한 번 더 말하면, 고슴도치는 끝까지 안 비켜 준다. 앞의 셋은 1층, 뒤의 셋은 2층 손님.
const G0 := 9
const GN := 6
const G1N := 3
const G_MOOD := ["yes", "wait", "no", "yes", "wait", "yes"]
const G_FEM := [true, true, false, true, false, true]
const G_PITCH := [1.12, 1.2, 1.08, 1.16, 1.14, 1.05]
## 운영진마다 목소리 높이가 조금씩 다르다
const PITCH := [1.0, 1.0, 1.08, 1.07, 1.12, 0.95, 0.97, 0.87, 1.2]
const G_CALL := ["코알라|koala", "다람쥐|squirrel", "고슴도치|hedgehog", "거북이|turtle", "햄스터|햄찌|hamster", "양손님|아기양|\\bsheep"]
## 1분마다 이만큼의 확률로 1층에 손님이 한 명에서 세 명 온다
const G_CHANCE := 0.1
## 대피 훈련 때 골목에 모이는 자리 (두 줄)
const MUSTER := Vector3(-3.6, 0, 6.2)

var main: Node
var fl: Floors
## 테스트에서 걷는 속도를 올린다
var fast := 1.0
var c: Array = []
var _grids := {}
var _build := {}  # 만드는 중인 격자: 층 → [G, 다음 칸 번호, 질의, 빼는 것]
var _held := {}  # 운영진이 연 문 id → 연 시각
var _t := 0.0
var _asked_grids := false
var _g_t := 0.0
var _g2_t := 0.0
var _g2_want := 2
## 대피 훈련: 시작한 시각 (아니면 -1), 모두 모였는지, 나도 나왔는지
var drill_t := -1.0
var _drill_in := false
var _drill_me := false
var _drill_end := 0.0
var _more: TalkMore
var _mind: Mind
var _bar_k := -1
var _bar_said := ""
var _bar_log: VBoxContainer
var _bar_title: Label
var _bar_head: HBoxContainer
var _bar_foot: Label
var _bar_text := ""
var _uses := {}  # "@물건" 자리 찾기용: use id → 위치
var _re := {}
var _bar: PanelContainer
var _bar_edit: HanEdit
var _pa: AudioStreamPlayer


func build() -> void:
	fl = main.floors
	_scan_uses()
	for i in NAMES.size() + Plush.GUESTS.size():
		var guest := i >= G0
		var look: Dictionary = Plush.GUESTS[i - G0] if guest else Plush.staff_by(LOOK[i])
		var a := Node3D.new()
		a.name = "crew%d" % i
		add_child(a)
		var body := Node3D.new()
		body.name = "body"
		a.add_child(body)
		var mi := MeshInstance3D.new()
		mi.mesh = Plush.mesh(look)
		var bb := mi.mesh.get_aabb()
		mi.scale = Vector3.ONE * SCALE
		mi.rotation.y = PI  # 인형은 +Z를, 사람은 -Z를 본다
		mi.position.y = -bb.position.y * SCALE
		body.add_child(mi)
		var top := bb.size.y * SCALE
		var tag := _label(nm(i), 30, Color(1, 1, 1) if not guest else Color(0.85, 0.95, 1.0))
		if not guest:
			tag.add_to_group("rainbow")
		tag.position.y = top + 0.12
		a.add_child(tag)
		var bub := _label("", 40, Color(1.0, 0.95, 0.7))
		bub.position.y = top + 0.27
		bub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		bub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bub.width = 560.0
		bub.visible = false
		a.add_child(bub)
		var use := StaticBody3D.new()
		use.collision_layer = 16
		use.collision_mask = 0
		use.set_meta("use", "crew:%d" % i)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.5, top, 0.5)
		cs.shape = bx
		cs.position.y = top / 2.0
		use.add_child(cs)
		a.add_child(use)
		# 몸: 나는 못 지나가고 (충돌 층 64), 운영진끼리 · 벽과는 부딪치지 않는다
		var col := AnimatableBody3D.new()
		col.sync_to_physics = false
		col.collision_layer = 64
		col.collision_mask = 0
		var cs2 := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.2
		cap.height = maxf(0.5, top * 0.9)
		cs2.shape = cap
		cs2.position.y = cap.height / 2.0
		col.add_child(cs2)
		a.add_child(col)
		var snd := AudioStreamPlayer3D.new()
		snd.bus = "Sfx"
		snd.unit_size = 4.0
		snd.max_distance = 18.0
		snd.position.y = top * 0.8
		snd.pitch_scale = G_PITCH[i - G0] if guest else PITCH[i]
		a.add_child(snd)
		var job: String = "guest" if guest else JOB[i]
		var spots := _spots(job if not guest else ("guest2" if i >= G0 + G1N else "guest1"))
		var acts: Array = []
		for s in spots:
			acts.append(s[2])
		c.append({"n": a, "body": body, "bub": bub, "snd": snd, "tag": tag, "use": use, "col": col, "st": "desk", "path": [], "legs": [],
			"goal": Vector3.ZERO, "me": false, "wait": 0.0, "ph": randf() * 10.0, "su": false, "yaw": 0.0, "gp": -1, "gt": 0.0,
			"follow": 0, "ok": false, "replan": 0.0, "job": job, "spots": spots, "si": -1, "act": "", "props": _props(body, acts, mi.mesh),
			"ctx": "", "ctx_t": 0.0, "bad": 0, "bad_t": -99.0, "why": "", "gs": -1, "air": 0.0,
			"prev": "", "block": 0.0, "said_t": -99.0, "need": false, "task": -1, "until": 0.0, "guest": guest, "mac": -1, "asked": 0, "top": top})
		if guest:
			a.visible = false
			c[i].st = "gone"
			col.collision_layer = 0
			use.collision_layer = 0
		elif job == "desk":
			c[i].wait = randf_range(40.0, 150.0)
			_sit(i, true)
		else:
			var si := randi() % spots.size()
			c[i].si = si
			while str(spots[si][4]) != str((AREAS.get(job, [[job]]) as Array)[0][0]):
				si = randi() % spots.size()
			c[i].si = si
			a.position = spots[si][0]
			_start_work(i, randf_range(3.0, 25.0))
			_relayer(i, fl.area_of(a.position) in Floors.SU_IN)


func nm(k: int) -> String:
	if k >= G0:
		return str(Plush.GUESTS[k - G0].name)
	return NAMES[k] if k >= 0 and k < NAMES.size() else ""


func fem(k: int) -> bool:
	return G_FEM[k - G0] if k >= G0 else bool(FEM[k])


func _label(t: String, px: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Mk.ui_b
	l.font_size = px
	l.pixel_size = 0.0024
	l.modulate = col
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return l


## 손에 드는 것: 대걸레, 걸레, 서류판, 상자, 국자, 수건
## front: 배가 나온 만큼 (물건이 몸에 파묻히지 않게 그 앞에 든다)
func _props(body: Node3D, acts: Array, m: ArrayMesh) -> Dictionary:
	var out := {}
	var up := m.get_aabb().position.y
	# 1.30.0: 물건을 드는 높이의 배 · 손 앞면 (주둥이가 나온 캐릭터도 손에서 떨어지지 않게)
	var reach := func(x0: float, x1: float, y0: float, y1: float) -> float:
		var b := Sculpt.span(m, Vector3(x0 / SCALE, y0 / SCALE + up, 0), Vector3(x1 / SCALE, y1 / SCALE + up, 1))
		return -maxf(0.12, b.end.z * SCALE)
	for a in acts:
		if out.has(a) or a in ["type", "look"]:
			continue
		var p := Node3D.new()
		p.visible = false
		body.add_child(p)
		match str(a):
			"mop":
				# 자루는 배 앞에서 비스듬히, 걸레 판은 바닥에 납작하게 (바닥 위 2 mm)
				p.position = Vector3(0.25, 0.0, float(reach.call(0.19, 0.31, 0.22, 0.64)) - 0.012)
				var lean := deg_to_rad(26.0)
				var top := Vector3(0, 0.62, 0.0)
				var foot := Vector3(0, 0.045, -tan(lean) * 0.575)
				var mid := (top + foot) / 2.0
				Mk.cyl(p, 0.011, top.distance_to(foot), mid, Mk.mat(Color("#c9a86a"), 0.6), Vector3(rad_to_deg(lean), 0, 0), -1.0, 10)
				Mk.box(p, Vector3(0.28, 0.026, 0.1), Vector3(0, 0.015, foot.z), Mk.fabric(Color("#5aa6d6")))
				Mk.box(p, Vector3(0.06, 0.02, 0.05), Vector3(0, 0.038, foot.z), Mk.mat(Color("#2f6f9a"), 0.6))
			"wipe":
				p.position = Vector3(0.25, 0.31, float(reach.call(0.19, 0.31, 0.24, 0.38)) - 0.014)
				Mk.box(p, Vector3(0.11, 0.08, 0.03), Vector3.ZERO, Mk.fabric(Color("#f2c94c")))
			"check":
				p.position = Vector3(0.0, 0.33, float(reach.call(-0.08, 0.08, 0.25, 0.42)) - 0.1)
				p.rotation.x = deg_to_rad(-55.0)
				Mk.box(p, Vector3(0.16, 0.22, 0.012), Vector3.ZERO, Mk.mat(Color("#8a6136"), 0.7))
				Mk.box(p, Vector3(0.14, 0.17, 0.002), Vector3(0, -0.015, 0.0075), Mk.mat(Color("#fbfaf4"), 0.9))
				Mk.box(p, Vector3(0.06, 0.02, 0.02), Vector3(0, 0.1, 0.011), Mk.mat(Color("#b8bcc2"), 0.3, 0.8))
			"stock":
				p.position = Vector3(0, 0.32, float(reach.call(-0.11, 0.11, 0.24, 0.4)) - 0.085)
				Mk.box(p, Vector3(0.22, 0.15, 0.16), Vector3.ZERO, Mk.mat(Color("#c79a5b"), 0.9))
				Mk.box(p, Vector3(0.223, 0.02, 0.05), Vector3(0, 0.0665, 0), Mk.mat(Color("#d9b97f"), 0.9))
			"stir":
				p.position = Vector3(0.24, 0.4, float(reach.call(0.18, 0.3, 0.32, 0.46)) - 0.02)
				Mk.cyl(p, 0.008, 0.2, Vector3(0, 0, -0.06), Mk.mat(Color("#c4c8cc"), 0.3, 0.8), Vector3(70, 0, 0), -1.0, 8)
				Mk.sph(p, 0.03, Vector3(0, -0.035, -0.16), Mk.mat(Color("#c4c8cc"), 0.3, 0.8), Vector3(1, 0.5, 1), 12)
			"fold":
				p.position = Vector3(0, 0.33, float(reach.call(-0.13, 0.13, 0.3, 0.37)) - 0.095)
				Mk.box(p, Vector3(0.26, 0.02, 0.18), Vector3.ZERO, Mk.fabric(Color("#f3f1ea")))
				Mk.box(p, Vector3(0.24, 0.02, 0.16), Vector3(0, 0.0205, 0), Mk.fabric(Color("#a8c8e8")))
		p.set_meta("at", p.position)
		out[a] = p
	return out


## "@물건" 자리를 실제 위치로 바꾼다
func _spots(job: String) -> Array:
	var out: Array = []
	for ar: Array in AREAS.get(job, [[job, 1]]):
		# 화장실은 층마다 배치가 달라서 일하는 자리를 Restroom에서 받는다 (1.23.0)
		var wc: int = ["wc1", "wc2", "wc3", "wcb"].find(str(ar[0]))
		for s in (Restroom.jobs(wc) if wc >= 0 else SPOTS.get(ar[0], [])):
			var e: Array = s
			var w: int = e[3] if e.size() > 3 else 1
			if e[0] is String:
				var id := str(e[0]).substr(1)
				if not _uses.has(id):
					continue
				var u: Vector3 = _uses[id]
				var d := Vector3(e[1].x - u.x, 0, e[1].z - u.z)
				d = d.normalized() if d.length() > 0.01 else Vector3.BACK
				out.append([Vector3(u.x, 0, u.z) + d * 0.62, u, e[2], w, ar[0], int(ar[1]), id])
			else:
				out.append([e[0], e[1], e[2], w, ar[0], int(ar[1]), ""])
	return out


## 지금 맡고 있는 곳 (일하는 자리의 이름)
func tag_of(k: int) -> String:
	var C: Dictionary = c[k]
	if str(C.job) == "guest" or str(C.job) == "desk" and (str(C.st) != "work" or int(C.si) < 0):
		return str(C.job)
	return str(C.spots[C.si][4]) if int(C.si) >= 0 else str(AREAS.get(C.job, [[C.job]])[0][0])


func _scan_uses() -> void:
	for id in fl.usables:
		var u: Node3D = fl.usables[id]
		if is_instance_valid(u):
			_uses[id] = u.global_position
	for sb in main.find_children("*", "StaticBody3D", true, false):
		if sb.has_meta("use") and not _uses.has(str(sb.get_meta("use"))):
			_uses[str(sb.get_meta("use"))] = (sb as Node3D).global_position


# --- 어디에 있나 ------------------------------------------------------------------------

func at_desk(i: int) -> bool:
	return i >= 0 and i < c.size() and str(c[i].st) == "desk"


## 지금 보이는 운영진 · 손님: [[자리, 이름]]
func where() -> Array:
	var out: Array = []
	for i in c.size():
		var n: Node3D = c[i].n
		if n.visible:
			out.append([n.global_position, nm(i)])
	return out


## 상황실의 둘 다 자리에 없는지 (무전 · 전화를 받을 사람이 없다)
func away() -> bool:
	return not at_desk(0) and not at_desk(1)


## 와 있는 운영진 (없으면 -1)
func here() -> int:
	for i in G0:
		if str(c[i].st) == "stay":
			return i
	return -1


func region_of(p: Vector3) -> String:
	var f := Restroom.floor_at(p)
	if f >= 0:
		return ["f1", "f2", "f3", "b1"][f]
	match fl.area_of(p):
		"f3":
			return "f35" if Annex.is_up(p) else "f3"
		"f2":
			return "f2"
		"b1", "dev":
			return "b1"
		"street", "super", "laundry":
			return "st"
	return "f1"


## 사람들이 알아듣는 자리 이름
func place_of(k: int) -> String:
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	if not n.visible:
		return "계단" if str(C.st) == "gate" else ""
	var p := n.global_position
	if Annex.is_up(p):
		return "3.5층"
	if str(C.st) in ["desk", "work"] and str(C.job) != "guest":
		return PLACE[tag_of(k)]
	var f := Restroom.floor_at(p)
	if f >= 0:
		return Restroom.FLOORS[f] + " 화장실"
	return {"shop": "1층 매장", "corridor": "1층 복도", "f2": "2층", "f3": "3층", "b1": "지하", "dev": "지하", "super": "골목 슈퍼",
		"laundry": "골목 세탁소", "street": "골목"}.get(fl.area_of(p), "")


## 하는 일을 한 마디로
func doing_of(k: int) -> String:
	match str(c[k].st):
		"desk":
			return "자리에서 일하는 중"
		"work":
			return {"wipe": "닦는 중", "mop": "청소하는 중", "stock": "채우는 중", "check": "살피는 중", "type": "일하는 중", "stir": "요리하는 중", "fold": "빨래 개는 중"}.get(str(c[k].act), "일하는 중")
		"go":
			return "오는 중"
		"stay":
			return "와 있음"
		"back", "walk", "gate":
			return "걷는 중"
		"aside", "wait":
			return "비켜 서 있음"
		"evac":
			return "대피하는 중"
		"muster":
			return "대피해 있음"
	return ""


func _seat_xf(i: int) -> Transform3D:
	if i < 2:
		var b := Basis(Vector3.UP, deg_to_rad(float(SEAT[i][1])))
		return Transform3D(b, ControlRoom.P(SEAT[i][0]) + b * Vector3(0, 0, 0.72))
	var ds: Array = fl.ctrl.desk_spots[0] if fl.ctrl != null and not fl.ctrl.desk_spots.is_empty() else [ControlRoom.P(Vector3(-2.5, 0.5, 2.34)), 0.0]
	var b2 := Basis(Vector3.UP, float(ds[1]))
	var at: Vector3 = ds[0]
	return Transform3D(b2, Vector3(at.x, 0, at.z))


## 의자 쓰는 곳 (앉아 있는 동안 막는다)
func _seat_use(i: int) -> String:
	return SEAT[i][2] if i < 2 else "sit:%d" % Floors.SEATS0.size()


## 의자 뒤 바닥: 앉으러 갈 때 · 일어날 때 서는 곳
func _seat_back(i: int) -> Vector3:
	var t := _seat_xf(i)
	return t.origin + t.basis * Vector3(0, 0, 0.5)


# --- 부르기 -------------------------------------------------------------------------------

## i번이 to로 걸어온다. 상황실의 곰(0) · 토끼(1)는 바쁘면 다른 사람이 온다. 간 사람 번호, 아무도 못 가면 -1.
## why: "bell"이면 비상벨을 듣고 온 것 (무슨 일인지 묻고, 대답에 맞게 돕는다)
func send(to: Vector3, i := 0, task := -1, why := "") -> int:
	if drill_t >= 0.0 or fl.area_of(to) == "aud":
		return -1  # 골목 문화회관까지는 오지 않는다
	var k := -1
	if i <= 1:
		if at_desk(i):
			k = i
		elif at_desk(1 - i):
			k = 1 - i
		else:
			for j in [i, 1 - i]:
				if _free(j):
					k = j
					break
	elif i < G0 and _free(i):
		k = i
	if k < 0:
		return -1
	_call(k, to, task)
	c[k].why = why
	return k


## 부를 수 있는지 (계단을 지나는 중이 아니면)
func _free(k: int) -> bool:
	return k >= 0 and k < G0 and not (str(c[k].st) in ["gate"])


func _call(k: int, to: Vector3, task := -1) -> void:
	var C: Dictionary = c[k]
	if str(C.st) in ["desk", "wait_seat"]:
		_stand(k)
	_props_off(k)
	var me := main.get("player") != null and (main.player as Node3D).global_position.distance_to(to) < 3.0 and task < 0
	C.me = me
	C.why = ""
	C.ctx = ""
	C.follow = 0
	C.ok = false
	C.task = task
	C.until = 0.0
	C.st = "go"
	_route(k, to)


## 따라오기: 한동안 내 뒤를 따라다닌다
func follow_me(k: int, sec := 90.0) -> void:
	_call(k, (main.player as Node3D).global_position)
	c[k].until = _t + sec


func _stand(k: int) -> void:
	var C: Dictionary = c[k]
	var u: StaticBody3D = fl.usables.get(_seat_use(k))
	if u != null:
		u.collision_layer = 16
	var n: Node3D = C.n
	n.position = _seat_back(k) + Vector3(0, 0.5, 0)
	(C.col as CollisionObject3D).collision_layer = 64


func _sit(k: int, now := false) -> void:
	var C: Dictionary = c[k]
	var t := _seat_xf(k)
	var n: Node3D = C.n
	C.st = "desk"
	C.path = []
	C.legs = []
	C.wait = randf_range(70.0, 160.0)
	_props_off(k)
	var to := t.origin + Vector3(0, 0.5, 0)
	var yaw := t.basis.get_euler().y
	if now:
		n.position = to
		n.rotation.y = yaw
	else:
		var tw := create_tween().set_parallel()
		tw.tween_property(n, "position", to, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_property(n, "rotation:y", n.rotation.y + wrapf(yaw - n.rotation.y, -PI, PI), 0.5)
	var u: StaticBody3D = fl.usables.get(_seat_use(k))
	if u != null:
		u.collision_layer = 0
	(C.col as CollisionObject3D).collision_layer = 0
	_relayer(k, false)


func _route(k: int, to: Vector3) -> void:
	var C: Dictionary = c[k]
	C.goal = to
	C.legs = _legs(region_of((C.n as Node3D).position), region_of(to))
	_next(k)


## 층에서 층으로 가는 순서 (PORT 번호들)
func _legs(r0: String, r1: String) -> Array:
	if r0 == r1:
		return []
	var prev := {r0: -1}
	var q: Array = [r0]
	while not q.is_empty():
		var r: String = q.pop_front()
		if r == r1:
			break
		for j in PORT.size():
			if str(PORT[j][0]) == r and not prev.has(PORT[j][2]):
				prev[PORT[j][2]] = j
				q.append(PORT[j][2])
	if not prev.has(r1):
		return []
	var out: Array = []
	var r := r1
	while int(prev[r]) >= 0:
		var j: int = prev[r]
		out.push_front(j)
		r = PORT[j][0]
	return out


## 다음 목적지까지 길을 다시 찾는다 (계단 앞, 아니면 마지막 목적지). 격자가 아직이면 기다린다.
func _next(k: int, avoid := Vector3.INF) -> void:
	var C: Dictionary = c[k]
	var to: Vector3 = C.goal
	if not (C.legs as Array).is_empty():
		to = PORT[C.legs[0]][1]
	var r := region_of((C.n as Node3D).position)
	if not _grids.has(r):
		_want(r)
		C.path = []
		C.need = true
		return
	C.need = false
	C.path = _path((C.n as Node3D).position, to, avoid)
	C.replan = 2.5


# --- 격자 길 찾기 -------------------------------------------------------------------------

## 격자를 만들기 시작한다 (_process에서 프레임마다 조금씩)
func _want(r: String) -> void:
	if _grids.has(r) or _build.has(r):
		return
	var clip: Rect2 = CLIP[r]
	var box := AABB()
	var first := true
	var skip: Array[RID] = []
	for id in fl.doors:
		var b: Variant = fl.doors[id].get("block")
		if b != null:
			skip.append((b as StaticBody3D).get_rid())
	for nm2 in ["_su_block", "_lw_block"]:
		var b2: Variant = fl.get(nm2)
		if b2 != null:
			skip.append((b2 as StaticBody3D).get_rid())
	for body in main.find_children("*", "StaticBody3D", true, false):
		var sb := body as StaticBody3D
		if sb.collision_layer & 8 == 0 and not skip.has(sb.get_rid()):
			continue
		var p := sb.global_position
		if not clip.has_point(Vector2(p.x, p.z)) or region_of(p) != r and r != "f1" and r != "st":
			continue
		for cs in sb.get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
				var sz := ((cs as CollisionShape3D).shape as BoxShape3D).size
				var ab := (sb.global_transform * (cs as CollisionShape3D).transform) * AABB(-sz / 2.0, sz)
				box = ab if first else box.merge(ab)
				first = false
	var rect := clip
	if r != "f35" and not first:
		rect = clip.intersection(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	var w := maxi(1, ceili(rect.size.x / CELL))
	var h := maxi(1, ceili(rect.size.y / CELL))
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, w, h)
	g.cell_size = Vector2(CELL, CELL)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.36, 1.4, 0.36)
	q.shape = sh
	q.collision_mask = 8
	q.exclude = skip
	_build[r] = [{"g": g, "o": rect.position, "w": w, "h": h, "y": Annex.LOFT if r == "f35" else 0.0}, 0, q]


func _grid_work(budget: int) -> void:
	if _build.is_empty():
		return
	var r: String = _build.keys()[0]
	var B: Array = _build[r]
	var G: Dictionary = B[0]
	var g: AStarGrid2D = G.g
	var q: PhysicsShapeQueryParameters3D = B[2]
	var w: int = G.w
	var n: int = w * int(G.h)
	var i: int = B[1]
	var ss := get_world_3d().direct_space_state
	var o: Vector2 = G.o
	var end := mini(n, i + budget)
	while i < end:
		var x := i % w
		var y := i / w
		var at := Vector3(o.x + (x + 0.5) * CELL, float(G.y), o.y + (y + 0.5) * CELL)
		q.transform = Transform3D(Basis(), at + Vector3(0, 0.82, 0))
		# 상황실 계단은 격자가 아니라 정해 둔 길(PORT)로 오르내린다
		if r == "f3" and Annex.ground(at) > 0.0 or not ss.intersect_shape(q, 1).is_empty():
			g.set_point_solid(Vector2i(x, y))
		i += 1
	B[1] = i
	if i >= n:
		_build.erase(r)
		_close_off(r, G)
		_grids[r] = G
		_fit_spots(r, G)


## 걸어서 닿지 않는 칸은 막힌 칸으로 (유리장 안 · 벽 뒤 · 골목 바깥)
func _close_off(r: String, G: Dictionary) -> void:
	var g: AStarGrid2D = G.g
	var w: int = G.w
	var h: int = G.h
	var start := _snap(G, _cell(G, HUB[r]))
	if g.is_point_solid(start):
		return
	var seen := PackedByteArray()
	seen.resize(w * h)
	var q: Array[Vector2i] = [start]
	seen[start.y * w + start.x] = 1
	while not q.is_empty():
		var a: Vector2i = q.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var b := a + d
			if b.x < 0 or b.y < 0 or b.x >= w or b.y >= h or seen[b.y * w + b.x] == 1 or g.is_point_solid(b):
				continue
			seen[b.y * w + b.x] = 1
			q.append(b)
	for y in h:
		for x in w:
			if seen[y * w + x] == 0:
				g.set_point_solid(Vector2i(x, y))


## 일하는 자리가 물건에 걸리면 바로 옆 빈 곳으로 옮긴다
func _fit_spots(r: String, G: Dictionary) -> void:
	for k in c.size():
		var C: Dictionary = c[k]
		for i in (C.spots as Array).size():
			var p: Vector3 = C.spots[i][0]
			if region_of(p) != r or _in_cart(p) or not _solid(G, p):
				continue
			C.spots[i][0] = _world(G, _snap(G, _cell(G, p)))
			if str(C.st) == "work" and int(C.si) == i:
				(C.n as Node3D).position = C.spots[i][0]
				_start_work(k, float(C.wait))


## 높은 수레 · 계산대 뒤에서는 발판 위에 선다
func _step_y(p: Vector3) -> float:
	if p.x > 84.0:
		return Annex.ground(p)
	if _in_cart(p) and p.x < 1.7:
		return 0.55 + Street.UP
	if p.z > 3.4 and p.z < 4.4 and p.x > 8.1 and p.x < 8.8:
		return 0.3
	return Street.ground(p)


## 포장마차 안쪽 (수레와 벽 사이)은 격자에 없는 좁은 곳이라 정해 둔 길로 드나든다
func _in_cart(p: Vector3) -> bool:
	return p.z > 10.93 and p.x > -2.6 and p.x < 3.0


## 큰길 저쪽 (격자 바깥)에 있으면 걸어 들어오는 곳, 아니면 INF
func _way_in(p: Vector3) -> Vector3:
	if p.x > -9.8 or p.z > ENDS.x - 0.5 and p.z < ENDS.y + 0.5:
		return Vector3.INF
	return Vector3(WAY_X, 0, clampf(p.z, ENDS.x, ENDS.y))


## 손님이 나타나고 사라지는 곳: 내가 큰길에 있으면 먼 쪽
func _far_off() -> Vector3:
	var me: Vector3 = (main.player as Node3D).global_position
	if me.x < -9.0 and me.x > -20.0:
		return FAR_S if me.z < 5.0 else FAR_N
	return FAR_S if randf() < 0.5 else FAR_N


## 지금 바로 필요한 격자 (다 만들 때까지 기다린다)
func _grid(r: String) -> Dictionary:
	if not _grids.has(r):
		_want(r)
		while not _grids.has(r):
			_grid_work(1 << 30)
	return _grids[r]


func _cell(G: Dictionary, p: Vector3) -> Vector2i:
	var o: Vector2 = G.o
	return Vector2i(clampi(floori((p.x - o.x) / CELL), 0, int(G.w) - 1), clampi(floori((p.z - o.y) / CELL), 0, int(G.h) - 1))


func _world(G: Dictionary, q: Vector2i) -> Vector3:
	var o: Vector2 = G.o
	return Vector3(o.x + (q.x + 0.5) * CELL, float(G.y), o.y + (q.y + 0.5) * CELL)


func _solid(G: Dictionary, p: Vector3) -> bool:
	return (G.g as AStarGrid2D).is_point_solid(_cell(G, p))


## 가장 가까운 빈 칸
func _snap(G: Dictionary, q: Vector2i) -> Vector2i:
	var g: AStarGrid2D = G.g
	if not g.is_point_solid(q):
		return q
	for r in range(1, 14):
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var t := q + Vector2i(dx, dy)
				if g.region.has_point(t) and not g.is_point_solid(t) and dx * dx + dy * dy < bd:
					bd = dx * dx + dy * dy
					best = t
		if best.x >= 0:
			return best
	return q


## avoid: 이 둘레(내가 서 있는 곳)는 막힌 것으로 보고 돌아간다
func _path(from: Vector3, to: Vector3, avoid := Vector3.INF) -> Array:
	var r := region_of(from)
	if r == "st" and region_of(to) == "st":
		var out2: Array = []
		var tail: Array = []
		if _in_cart(from) and _in_cart(to):
			return [to]
		if _in_cart(from):
			out2 = [Vector3(2.85, 0, 11.2), Vector3(2.85, 0, 10.5)]
		elif _way_in(from) != Vector3.INF:
			out2 = [_way_in(from)]
		if _in_cart(to):
			tail = [Vector3(2.85, 0, 11.2), to]
			to = Vector3(2.85, 0, 10.5)
		elif _way_in(to) != Vector3.INF:
			tail = [to]
			to = _way_in(to)
		if not out2.is_empty() or not tail.is_empty():
			return out2 + _path(from if out2.is_empty() else out2[-1], to, avoid) + tail
	var G := _grid(r)
	var g: AStarGrid2D = G.g
	var shut: Array[Vector2i] = []
	if avoid != Vector3.INF:
		var pc := _cell(G, avoid)
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var t := pc + Vector2i(dx, dy)
				if dx * dx + dy * dy <= 5 and g.region.has_point(t) and not g.is_point_solid(t):
					g.set_point_solid(t)
					shut.append(t)
	var a := _cell(G, from)
	if g.is_point_solid(a) and shut.has(a):
		g.set_point_solid(a, false)
	a = _snap(G, a)
	var b := _snap(G, _cell(G, to))
	var ids: Array[Vector2i] = g.get_id_path(a, b, true)
	var pts: Array = []
	for q in ids:
		pts.append(_world(G, q))
	var out: Array = []
	if pts.is_empty():
		out = [Vector3(to.x, 0, to.z)]
	else:
		# 끝 칸이 비어 있으면 정확히 그 자리까지
		if b == _cell(G, to) and ids[ids.size() - 1] == b:
			pts[pts.size() - 1] = Vector3(to.x, 0, to.z)
		# 줄 세우기: 막힘 없이 보이는 가장 먼 점으로 바로 간다
		var cur := Vector3(from.x, 0, from.z)
		var i := 0
		while i < pts.size():
			var j := pts.size() - 1
			while j > i and not _clear(G, cur, pts[j]):
				j -= 1
			out.append(pts[j])
			cur = pts[j]
			i = j + 1
	for t in shut:
		g.set_point_solid(t, false)
	return out


func _clear(G: Dictionary, a: Vector3, b: Vector3) -> bool:
	var n := ceili(Vector2(b.x - a.x, b.z - a.z).length() / (CELL * 0.4))
	for s in range(1, n + 1):
		if _solid(G, a.lerp(b, float(s) / n)):
			return false
	return true


# --- 일하기 -------------------------------------------------------------------------------

func _start_work(k: int, sec := -1.0) -> void:
	var C: Dictionary = c[k]
	var sp: Array = C.spots[C.si]
	C.st = "work"
	C.act = sp[2]
	var d: Array = DUR.get(str(sp[2]), [8.0, 12.0])
	C.wait = sec if sec > 0.0 else randf_range(d[0], d[1]) * (0.6 if str(sp[4]) == "street" else 1.0)
	var n: Node3D = C.n
	var look: Vector3 = sp[1]
	var v := Vector2(look.x - n.position.x, look.z - n.position.z)
	if v.length() > 0.05:
		C.yaw = atan2(-v.x, -v.y)
	_props_off(k)
	var p: Variant = (C.props as Dictionary).get(str(sp[2]))
	if p != null:
		(p as Node3D).visible = true


func _props_off(k: int) -> void:
	for p in (c[k].props as Dictionary).values():
		(p as Node3D).visible = false
		(p as Node3D).position = (p as Node3D).get_meta("at")
	var body: Node3D = c[k].body
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO


## 다음 일할 자리 (나 · 다른 사람이 서 있는 곳은 빼고)
func _next_spot(k: int) -> void:
	var C: Dictionary = c[k]
	if str(C.job) == "desk":
		if int(C.get("tour", 0)) <= 0:
			go_back(k)
			return
		C.tour = int(C.tour) - 1
	var sp: Array = C.spots
	var me: Vector3 = (main.player as Node3D).global_position
	# 먼저 맡은 곳 가운데 하나를, 그다음 그곳의 자리를 고른다. 한곳에 한동안 있다가 옮긴다.
	var by := {}
	for i in sp.size():
		if i == int(C.si) and sp.size() > 1:
			continue
		var p: Vector3 = sp[i][0]
		if Vector2(p.x - me.x, p.z - me.z).length() < 1.2 or _taken(p, k):
			continue
		if not by.has(sp[i][4]):
			by[sp[i][4]] = []
		for j in int(sp[i][3]):
			(by[sp[i][4]] as Array).append(i)
	if by.is_empty():
		C.wait = 5.0
		return
	var here_tag := str(sp[C.si][4]) if int(C.si) >= 0 else ""
	var tags: Array = []
	for t: String in by:
		for j in int(sp[by[t][0]][5]) * (2 if t == here_tag else 1):
			tags.append(t)
	var cand: Array = by[tags[randi() % tags.size()]]
	_walk_to(k, cand[randi() % cand.size()])


func _taken(p: Vector3, k: int) -> bool:
	for j in c.size():
		if j == k or not (c[j].n as Node3D).visible:
			continue
		var q: Vector3 = (c[j].n as Node3D).position
		if Vector2(p.x - q.x, p.z - q.z).length() < 0.8:
			return true
	return false


func _walk_to(k: int, si: int) -> void:
	var C: Dictionary = c[k]
	C.si = si
	C.st = "walk"
	_props_off(k)
	_route(k, C.spots[si][0])


## 상황실 사람이 잠깐 다녀오는 곳
func _errand(k: int) -> void:
	var C: Dictionary = c[k]
	var sp: Array = C.spots
	var cand: Array = []
	for i in sp.size():
		if not _taken(sp[i][0], k):
			for j in int(sp[i][5]):
				cand.append(i)
	if cand.is_empty():
		C.wait = 30.0
		return
	# 1.23.0: 한 바퀴에 두세 곳을 들러 온다
	C.tour = 1 + randi() % 2
	_stand(k)
	_walk_to(k, cand[randi() % cand.size()])


# --- 걷기 ---------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if c.is_empty() or main == null or main.get("player") == null:
		return
	_t += dt
	if not _asked_grids and _t > 1.0:
		# 시작하고 나서 층마다 길 지도를 조금씩 만들어 둔다
		_asked_grids = true
		for r in CLIP:
			_want(r)
		if not main.testing or g_test:
			_g2_want = 2 + randi() % 2
			for j in _g2_want:
				guest2_come(true)
	_grid_work(400)
	var me: Vector3 = (main.player as Node3D).global_position
	for k in c.size():
		_tick(k, dt, me)
	_bump(dt, me)
	_doors(dt)
	_guest_roll(dt)
	_drill_tick(me)
	var hue := 0
	for l in get_tree().get_nodes_in_group("rainbow"):
		(l as Label3D).modulate = rainbow(_t, hue)
		hue += 1
	if _bar_k >= 0 and _bar != null and _bar.visible:
		_bar_watch(me)


## 길이 막혀 나아가지 못하고 있으면 앞을 막은 사람이 알아서 비켜 준다. 비켜 설 자리가 없으면 잠깐 지나가게 둔다.
var _bt := 0.0
var _bat := Vector3.ZERO


func _bump(dt: float, me: Vector3) -> void:
	var v := Input.get_vector("left", "right", "fwd", "back")
	if main.hud.touch != null and main.hud.touch.move != Vector2.ZERO:
		v = main.hud.touch.move
	if str(main.get("mode")) != "walk" or v.length() < 0.5 or me.distance_to(_bat) > 0.15:
		_bt = 0.0
		_bat = me
		return
	_bt += dt
	if _bt < 0.6:
		return
	_bt = 0.0
	var go := Basis(Vector3.UP, float(main.yaw)) * Vector3(v.x, 0, v.y)
	for k in c.size():
		var n: Node3D = c[k].n
		var d := n.position - me
		if not n.visible or absf(d.y) > 1.0 or Vector2(d.x, d.z).length() > 0.85 or d.dot(go) < 0.0 or str(c[k].st) in ["aside", "desk", "gate", "gone"]:
			continue
		if aside(k):
			say(k, "c_aside")
		else:
			var C: Dictionary = c[k]
			(C.col as CollisionObject3D).collision_layer = 0
			get_tree().create_timer(2.5).timeout.connect(func() -> void:
				if not (str(C.st) in ["desk", "gate", "gone"]):
					(C.col as CollisionObject3D).collision_layer = 64)
		return


## 무지개 색으로 천천히 바뀌는 글자 (운영진 이름표)
static func rainbow(t: float, i: int) -> Color:
	return Color.from_hsv(fposmod(t * 0.16 + i * 0.13, 1.0), 0.62, 1.0)


func _tick(k: int, dt: float, me: Vector3) -> void:
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	var st: String = C.st
	if st == "gone":
		return
	var body: Node3D = C.body
	var w := 1.0 - exp(-10.0 * dt)
	var bub: Label3D = C.bub
	if bub.visible:
		var left := float(bub.get_meta("left", 0.0)) - dt
		bub.set_meta("left", left)
		bub.visible = left > 0.0
	var cam: Camera3D = main.get("cam")
	if cam != null:
		var near := Vector2(n.global_position.x - cam.global_position.x, n.global_position.z - cam.global_position.z).length() < 0.5
		body.visible = not near
		(C.tag as Label3D).visible = not near and not (str(main.mode) in ["intro", "title"]) and n.global_position.distance_to(cam.global_position) < 9.0
	match st:
		"desk":
			# 일하는 척: 자판을 치듯 살짝 들썩이고, 가끔 옆 화면을 본다
			var ph := _t * 1.1 + float(C.ph)
			body.position.y = absf(sin(_t * 9.0 + float(C.ph))) * 0.004 if fmod(ph, 7.0) < 4.5 else 0.0
			body.rotation.x = -0.07 + sin(ph * 0.5) * 0.02
			body.rotation.y = sin(ph * 0.23) * 0.28 if fmod(ph, 11.0) > 8.0 else lerpf(body.rotation.y, 0.0, w)
			body.rotation.z = 0.0
			C.wait = float(C.wait) - dt * fast
			if float(C.wait) <= 0.0:
				# 상황실의 곰 · 토끼는 한 사람이 자리에 있을 때만 다녀온다
				var mate := 1 - k if k < 2 else -1
				if (mate < 0 or at_desk(mate)) and not _seat_busy(k):
					_errand(k)
				else:
					C.wait = 20.0
			return
		"work":
			_work_anim(k, dt)
			C.wait = float(C.wait) - dt * fast
			if float(C.wait) <= 0.0:
				_next_spot(k)
			return
		"muster":
			_float(k, dt, me, w)
			n.rotation.y = lerp_angle(n.rotation.y, PI if n.position.z > me.z else 0.0, w * 0.2)
			return
		"wait":
			_float(k, dt, me, w)
			body.rotation.z = lerpf(body.rotation.z, 0.0, w)
			var d0 := Vector2(me.x - n.position.x, me.z - n.position.z)
			if d0.length() < 3.0 and d0.length() > 0.05:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-d0.x, -d0.y), w * 0.5)
			C.wait = float(C.wait) - dt * fast
			if float(C.wait) <= 0.0 and d0.length() > 1.0:
				_resume(k)
			return
		"gate":
			_gate(k, dt, me)
			return
		"play":
			_play_anim(k, dt, me)
			return
		"stay":
			_float(k, dt, me, w)
			body.rotation.z = lerpf(body.rotation.z, 0.0, w)
			var d := Vector2(me.x - n.position.x, me.z - n.position.z)
			var following := float(C.until) > _t
			var stall: bool = str(C.why) == "bell" and not Restroom.spot(me).is_empty() and int(Restroom.spot(me)[1]) >= 0
			if stall:
				# 칸 안에 있으면 문밖에서 기다린다
				if d.length() > 0.05:
					n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.y), w)
			elif (bool(C.me) or following) and region_of(me) == region_of(n.position):
				if d.length() > 0.05:
					n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.y), w)
				# 멀어지면 따라간다 (따라오라고 했으면 계속, 아니면 몇 번까지만)
				if d.length() > (2.0 if following else 3.5) and (following or int(C.follow) < 4):
					C.follow = int(C.follow) + 1
					C.st = "go"
					C.me = true
					_route(k, me)
					return
			elif following and region_of(me) != region_of(n.position) and d.length() > 2.0:
				C.st = "go"
				C.me = true
				_route(k, me)
				return
			if following:
				return
			C.wait = float(C.wait) - dt * fast
			if _bar_k == k and _bar != null and _bar.visible:
				C.wait = maxf(float(C.wait), 8.0)  # 이야기하는 동안에는 가지 않는다
			if float(C.wait) <= 0.0:
				if not bool(C.ok) and int(C.task) < 0:
					say(k, "cr_bye" if str(C.job) == "desk" else "c_back")
				go_back(k)
			return
		"wait_seat":
			C.wait = float(C.wait) - dt
			if float(C.wait) <= 0.0:
				if _seat_busy(k):
					C.wait = 1.0
				else:
					_sit(k)
			return
	# 걷는 중 ("walk", "go", "back", "aside", "gwalk", "gmove", "out")
	if bool(C.need):
		if _grids.has(region_of(n.position)):
			_next(k)
		else:
			return
	var up := _want_y(k, me)
	n.position.y = move_toward(n.position.y, up, dt * 1.6)
	var flies := n.position.y > _step_y(n.position) + 0.12
	body.rotation.x = lerpf(body.rotation.x, -0.22 if flies else 0.0, w)
	body.rotation.y = lerpf(body.rotation.y, 0.0, w)
	var path: Array = C.path
	# 불러 준 사람이 움직이면 길을 다시 찾는다
	if st == "go" and bool(C.me) and (C.legs as Array).is_empty() and region_of(me) == region_of(n.position):
		C.replan = float(C.replan) - dt
		if Vector2(me.x - n.position.x, me.z - n.position.z).length() < 1.1:
			path.clear()
		elif float(C.replan) <= 0.0 and Vector2(me.x - C.goal.x, me.z - C.goal.z).length() > 1.2:
			C.goal = me
			_next(k)
			path = C.path
	if path.is_empty():
		body.position.y = lerpf(body.position.y, 0.0, w)
		body.rotation.z = lerpf(body.rotation.z, 0.0, w)
		_arrived(k)
		return
	var to: Vector3 = path[0]
	var dd := Vector3(to.x - n.position.x, 0, to.z - n.position.z)
	# 내가 앞을 막고 있으면 멈춰서 말하고, 조금 뒤에 돌아간다
	var rel := Vector3(me.x - n.position.x, 0, me.z - n.position.z)
	var mine := not (st == "go" and bool(C.me)) and st != "aside"
	if float(C.block) >= 0.0 and mine and rel.length() < 0.75 and dd.length() > 0.01 and rel.normalized().dot(dd.normalized()) > 0.25 and absf(me.y - n.position.y) < 1.0:
		C.block = float(C.block) + dt
		body.position.y = lerpf(body.position.y, 0.0, w)
		body.rotation.z = lerpf(body.rotation.z, 0.0, w)
		if float(C.block) > 0.5 and _t - float(C.said_t) > 9.0:
			C.said_t = _t
			if bool(C.guest):
				_bubble(k, "잠깐 지나갈게요.", 3.0)
			else:
				say(k, "c_pass")
		if float(C.block) > 1.8:
			C.block = -1.5
			_next(k, me)
		return
	# 돌아가기로 한 동안 (block < 0)은 멈추지 않는다
	C.block = maxf(0.0, float(C.block) - dt) if float(C.block) >= 0.0 else minf(0.0, float(C.block) + dt)
	var step := SPEED * dt * fast * (1.45 if st == "evac" else (0.85 if bool(C.guest) else 1.0)) * (1.5 if flies else 1.0)
	if dd.length() <= step:
		n.position.x = to.x
		n.position.z = to.z
		path.pop_front()
	else:
		n.position += dd.normalized() * step
	if dd.length() > 0.02:
		C.yaw = atan2(-dd.x, -dd.z)
	n.rotation.y = lerp_angle(n.rotation.y, float(C.yaw), 1.0 - exp(-9.0 * dt))
	# 통통 튀며 좌우로 흔들린다 (같이 놀기 캐릭터와 같은 걸음)
	C.ph = float(C.ph) + dt * 11.0 * fast
	if flies:
		body.position.y = lerpf(body.position.y, sin(_t * 2.6 + float(C.ph) * 0.02) * 0.04, w)
		body.rotation.z = lerpf(body.rotation.z, sin(_t * 1.9 + k) * 0.05, w)
	else:
		body.position.y = absf(sin(float(C.ph))) * 0.06
		body.rotation.z = sin(float(C.ph)) * 0.09
	var su: bool = fl.area_of(n.position) in Floors.SU_IN
	if su != bool(C.su):
		_relayer(k, su)


## 서 있는 높이: 내가 날고 있을 때 불러서 오는 · 곁에 와 있는 · 따라오는 운영진만 내 높이까지 떠오른다 (1.23.1)
func _want_y(k: int, me: Vector3) -> float:
	var C: Dictionary = c[k]
	var p := (C.n as Node3D).position
	var base := _step_y(p)
	var called := bool(C.me) and str(C.st) in ["go", "stay", "wait"] or float(C.until) > _t
	if not bool(main.get("flying")) or bool(C.guest) or not called:
		return base
	if region_of(me) != region_of(p) or Vector2(p.x - me.x, p.z - me.z).length() > 9.0:
		return base
	return clampf(me.y + 0.12 * sin(_t * 0.8 + k), base, maxf(base, float(main._fly_top(p)) - 0.1))


## 서 있는 동안의 높이와 몸짓 (떠 있으면 둥실둥실)
func _float(k: int, dt: float, me: Vector3, w: float) -> void:
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	var body: Node3D = C.body
	n.position.y = move_toward(n.position.y, _want_y(k, me), dt * 1.6)
	var flies := n.position.y > _step_y(n.position) + 0.12
	body.position.y = lerpf(body.position.y, sin(_t * 2.2 + k) * 0.045 if flies else 0.0, w)
	body.rotation.x = lerpf(body.rotation.x, -0.08 if flies else 0.0, w)
	body.rotation.z = lerpf(body.rotation.z, sin(_t * 1.5 + k) * 0.06 if flies else 0.0, w)


func _seat_busy(k: int) -> bool:
	if str(main.get("view")) == _seat_use(k):
		return true
	return k == 2 and int(main.get("seat")) == Floors.SEATS0.size()


## 하는 일에 맞춘 몸짓
func _work_anim(k: int, dt: float) -> void:
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	n.position.y = move_toward(n.position.y, _step_y(n.position), dt * 1.6)
	var body: Node3D = C.body
	var w := 1.0 - exp(-8.0 * dt)
	n.rotation.y = lerp_angle(n.rotation.y, float(C.yaw), w)
	var t := _t + float(C.ph)
	var p: Node3D = (C.props as Dictionary).get(str(C.act))
	match str(C.act):
		"type":
			body.position.y = absf(sin(t * 9.0)) * 0.004 if fmod(t, 7.0) < 4.5 else 0.0
			body.rotation.x = -0.06
			body.rotation.y = sin(t * 0.23) * 0.25 if fmod(t, 11.0) > 8.0 else lerpf(body.rotation.y, 0.0, w)
		"wipe":
			body.rotation.z = sin(t * 4.0) * 0.07
			body.rotation.x = -0.08
			if p != null:
				p.position = (p.get_meta("at") as Vector3) + Vector3(sin(t * 5.0) * 0.1, 0.02 + cos(t * 5.0) * 0.05, 0)
		"mop":
			# 몸은 기울이지 않고 걸레만 좌우로 민다 (기울이면 걸레가 바닥에 파고든다)
			body.rotation.y = sin(t * 2.4) * 0.1
			body.rotation.x = 0.0
			body.rotation.z = 0.0
			if p != null:
				p.position = (p.get_meta("at") as Vector3) + Vector3(sin(t * 2.4) * 0.1, 0, cos(t * 4.8) * 0.015)
		"stock":
			body.position.y = absf(sin(t * 2.0)) * 0.07
			body.rotation.x = -0.1 - absf(sin(t * 2.0)) * 0.08
		"check":
			body.rotation.y = sin(t * 0.7) * 0.32
			body.rotation.x = -0.05
		"stir":
			body.rotation.x = -0.1
			body.rotation.z = sin(t * 1.6) * 0.04
			if p != null:
				p.rotation.y = t * 2.2
		"fold":
			body.rotation.x = -0.1 - absf(sin(t * 1.8)) * 0.14
			if p != null:
				p.position.y = (p.get_meta("at") as Vector3).y + absf(sin(t * 1.8)) * 0.04


func _arrived(k: int) -> void:
	var C: Dictionary = c[k]
	if not (C.legs as Array).is_empty():
		C.st_was = C.st
		C.st = "gate"
		C.gp = 0
		C.gt = 0.0
		return
	match str(C.st):
		"go":
			if int(C.task) >= 0:
				_task_arrive(k)
				return
			C.st = "stay"
			C.wait = STAY
			if str(C.why) == "bell":
				C.wait = 60.0
				C.ctx = "bell"
				C.ctx_t = _t + 90.0
				_reply(k, _bubble(k, Chat.line("bell_here"), 7.0))
				_bar_hint(k)
			elif float(C.until) <= _t:
				C.ctx = "ask"
				C.ctx_t = _t + 40.0
				say(k, "cr_here")
				_bar_hint(k)
		"evac":
			_mustered(k)
		"back":
			if str(C.job) == "desk":
				if _seat_busy(k):
					C.st = "wait_seat"
					C.wait = 1.0
				else:
					_sit(k)
			else:
				_start_work(k)
		"walk":
			_start_work(k)
		"aside":
			C.st = "wait"
			C.wait = 6.0
		"gwalk", "gmove":
			# 그새 내가 그 기계를 하고 있으면 다른 기계로
			var me: Vector3 = (main.player as Node3D).global_position
			if _guest_spot_ok(k) and Vector2(me.x - _g_at(k).x, me.z - _g_at(k).z).length() > 0.8:
				_guest_play(k)
			else:
				_guest_move_on(k)
		"out":
			_guest_gone(k)


## 계단 문을 지나 다른 층으로: 문을 열고 → 사라졌다가 → 다음 층 문에서 나온다.
func _gate(k: int, dt: float, me: Vector3) -> void:
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	var P: Array = PORT[C.legs[0]]
	var pass_t: float = P[6]
	C.gt = float(C.gt) + dt * fast
	var mine := region_of(me)
	match int(C.gp):
		0:
			_door_fx(str(P[4]), mine == str(P[0]))
			C.gp = 1
		1:
			if P.size() > 7:
				# 계단을 밟고 내려간다
				var s0: Vector3 = P[1]
				var s1: Vector3 = P[7]
				C.yaw = atan2(s0.x - s1.x, s0.z - s1.z)
				n.rotation.y = lerp_angle(n.rotation.y, float(C.yaw), 1.0 - exp(-9.0 * dt))
				var u := clampf(float(C.gt) / (float(P[8]) if P.size() > 8 else 1.3), 0.0, 1.0)
				n.position = s0.lerp(s1, u)
				(C.body as Node3D).position.y = absf(sin(u * (30.0 if P.size() > 8 else 14.0))) * 0.05
				if P.size() > 8:
					if u >= 1.0:
						n.position = P[3]
						C.gp = 2
						C.gt = 9.0
					return
			if float(C.gt) > (1.3 if P.size() > 7 else minf(0.55, pass_t)):
				n.visible = false
				(C.col as CollisionObject3D).collision_layer = 0
				n.position = P[3]
				C.gp = 2
				C.gt = 0.0
		2:
			# 계단을 오르내리는 시간
			if float(C.gt) > pass_t:
				_door_fx(str(P[5]), mine == str(P[2]))
				n.visible = true
				(C.col as CollisionObject3D).collision_layer = 64
				var d: Vector3 = (P[3] as Vector3) - (P[1] as Vector3)
				C.yaw = atan2(-d.x, -d.z)
				n.rotation.y = C.yaw
				(C.legs as Array).pop_front()
				C.st = C.get("st_was", "go")
				C.gp = -1
				_relayer(k, fl.area_of(n.position) in Floors.SU_IN)
				_next(k)


func _door_fx(d: String, seen: bool) -> void:
	if d == "":
		return
	if d.begins_with("c:"):
		if seen and fl.ctrl != null:
			fl.ctrl.door_go(d.substr(2))
	elif d == "f:up" and not fl.is_open("up"):
		fl.open_door("up", not seen)
		get_tree().create_timer(2.5 / fast).timeout.connect(func():
			if fl.is_open("up") and fl.door_clear("up", (main.player as Node3D).global_position):
				fl.close_door("up", true))


## 운영진이 지나가는 문 (경첩 문)은 다가가면 열고, 다 지나가면 닫는다.
func _doors(_dt: float) -> void:
	for id in ["staff", "room", "eps", "dev"]:
		if not fl.doors.has(id):
			continue
		var d: Dictionary = fl.doors[id]
		var pv: Node3D = d.pivot
		var mid := pv.global_position + Basis(Vector3.UP, deg_to_rad(float(d.rot))) * Vector3(float(d.w) / 2.0, 0, 0)
		var close := false
		var clear := true
		for C in c:
			var n: Node3D = C.n
			if not n.visible or not (str(C.st) in ["go", "back", "walk", "aside", "gwalk", "gmove", "out", "evac"]):
				continue
			var dist := Vector2(n.position.x - mid.x, n.position.z - mid.z).length()
			close = close or dist < 0.9
			clear = clear and dist > 1.3 and fl.door_clear(id, n.position)
		if close and not fl.is_open(id):
			var me: Vector3 = (main.player as Node3D).global_position
			fl.open_door(id, me.distance_to(mid) > 10.0)
			_held[id] = true
		elif _held.has(id) and clear and fl.is_open(id):
			var me2: Vector3 = (main.player as Node3D).global_position
			if fl.door_clear(id, me2) and not fl.fire_open:
				fl.close_door(id, me2.distance_to(mid) > 10.0)
				_held.erase(id)
		elif _held.has(id) and not fl.is_open(id):
			_held.erase(id)


func go_back(k: int) -> void:
	var C: Dictionary = c[k]
	C.me = false
	C.task = -1
	C.until = 0.0
	_props_off(k)
	if bool(C.guest):
		_guest_leave(k)
		return
	C.st = "back"
	if str(C.job) == "desk":
		_route(k, _seat_back(k))
		return
	# 맡은 곳의 가장 가까운 자리로
	var n: Node3D = C.n
	var best := 0
	var bd := 1e9
	for i in (C.spots as Array).size():
		var p: Vector3 = C.spots[i][0]
		var dd := p.distance_squared_to(n.position) + (0.0 if region_of(p) == region_of(n.position) else 1e4)
		if dd < bd and not _taken(p, k):
			bd = dd
			best = i
	C.si = best
	_route(k, C.spots[best][0])


## 비켜 서 있다가 하던 일로
func _resume(k: int) -> void:
	var C: Dictionary = c[k]
	match str(C.prev):
		"stay", "go":
			C.st = "stay"
			C.wait = maxf(float(C.wait), 10.0)
		"back", "desk":
			go_back(k)
		"gwalk", "gmove", "play":
			if _guest_spot_ok(k):
				_guest_play(k)
			else:
				_guest_move_on(k)
		_:
			if int(C.si) >= 0:
				_walk_to(k, C.si)
			else:
				go_back(k)


## 비켜 달라는 말: 나와 내가 보는 쪽을 피해 옆으로 한두 걸음
func aside(k: int) -> bool:
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	if not n.visible or str(C.st) in ["desk", "wait_seat", "gate", "gone"]:
		return false
	var me: Vector3 = (main.player as Node3D).global_position
	var cam: Camera3D = main.get("cam")
	var fwd := Vector3.FORWARD
	if cam != null:
		fwd = -cam.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var G := _grid(region_of(n.position))
	var best := Vector3.INF
	var bs := -1e9
	for r in [1.1, 1.5, 0.8]:
		for a in 16:
			var d := Vector3(cos(TAU * a / 16.0), 0, sin(TAU * a / 16.0))
			var p := Vector3(n.position.x, _step_y(n.position), n.position.z) + d * float(r)
			if _solid(G, p) or not _clear(G, n.position, p):
				continue
			var v := p - Vector3(me.x, p.y, me.z)
			var score := v.length() - 2.0 * maxf(0.0, fwd.dot(v.normalized()))
			if score > bs:
				bs = score
				best = p
		if best != Vector3.INF:
			break
	if best == Vector3.INF:
		return false
	var st := str(C.st)
	if st != "aside" and st != "wait":
		C.prev = st
	if st == "stay" or st == "go":
		C.prev = "stay"
	_props_off(k)
	C.st = "aside"
	C.goal = best
	C.legs = []
	C.need = false
	C.path = [best]
	return true


## 운영진 위치를 슈퍼 · 화장실 조명에 맞춘다 (together.gd _relayer와 같음)
func _relayer(k: int, su: bool) -> void:
	c[k].su = su
	_relayer_node(c[k].n, su)


func _relayer_node(nd: Node, su: bool) -> void:
	for ch in nd.get_children():
		if ch is GeometryInstance3D and not (ch is Label3D):
			var g := ch as GeometryInstance3D
			if (g.layers & ~RoadMirror.PEOPLE) in [1, Floors.SU_LIT]:
				preload("res://scripts/render_layers.gd").set_mask(g, (Floors.SU_LIT if su else 1) | RoadMirror.PEOPLE)
		_relayer_node(ch, su)


# --- 말 ---------------------------------------------------------------------------------

## 말풍선과 목소리 (남자 · 여자 목소리, 손님은 조금 높게)
func say(k: int, key: String, j := -1) -> String:
	var C: Dictionary = c[k]
	var lines: Array = SAY.get(key, [])
	if lines.is_empty():
		return ""
	if j < 0 or j >= lines.size():
		j = randi() % lines.size()
	var t: String = lines[j]
	_bubble(k, t)
	var snd: AudioStreamPlayer3D = C.snd
	var cl := Comms.clip(key + SUF[j] + ("_f" if fem(k) else "_m"))
	if cl != null:
		snd.stream = cl
		snd.volume_db = Comms.sfx_db()
		snd.play()
	return t


func _bubble(k: int, t: String, sec := 4.5) -> String:
	var bub: Label3D = c[k].bub
	bub.text = t
	bub.visible = true
	bub.set_meta("left", sec)
	return t


func prompt(k: int) -> String:
	if bool(c[k].guest):
		return "%s · 말 걸기" % nm(k)
	match str(c[k].st):
		"go", "back", "gate", "evac":
			return nm(k)
	return "%s · 말 걸기" % nm(k)


## E로 말 걸기: 한마디 하고 이야기 칸을 연다
func talk(k: int) -> String:
	var C: Dictionary = c[k]
	var t := ""
	if bool(C.guest):
		if str(C.st) == "play" and int(C.mac) >= 0:
			t = say(k, "g_play")
		elif str(C.st) == "play":
			t = _bubble(k, Chat.pick("gl%d" % k, G_LOOK.get(str(C.spots[C.gs][6]), ["안녕하세요!"])), 3.5)
		else:
			t = _bubble(k, "안녕하세요!", 2.5)
	else:
		match str(C.st):
			"desk":
				t = say(k, "cr_work")
			"work", "wait":
				t = say(k, _job_key(k))
			"stay":
				t = say(k, "c_yes")
			"muster", "evac":
				t = _bubble(k, Chat.pick("drill", DRILL_SAY if str(C.st) == "evac" else DRILL_IN), 3.0)
			_:
				t = _bubble(k, "잠깐만요, 가는 중이에요.", 2.5)
	open_bar(k)
	_bar_line(nm(k), t)
	if not bool(C.guest) and str(C.st) in ["desk", "work", "wait", "stay"] and not (str(C.ctx) != "" and _t < float(C.ctx_t)):
		get_tree().create_timer(1.8).timeout.connect(_ask_first.bind(k))
	return t


## 인사만 하고 가만히 있으면 먼저 하나 물어본다
func _ask_first(k: int) -> void:
	if _bar == null or not _bar.visible or _bar_k != k or _bar_log.get_child_count() > 1 or _bar_edit.text != "":
		return
	var q := more().opener(k)
	if q != "":
		_bar_line(nm(k), _bubble(k, q, _read_sec(q)))


func _job_key(k: int) -> String:
	var j := tag_of(k)
	if j == "desk":
		return "cr_work"
	return "c_job_wc" if j.begins_with("wc") else "c_job_" + j


# --- 채팅으로 하는 말 (1.18) ---------------------------------------------------------------

func _rx(p: String) -> RegEx:
	if not _re.has(p):
		_re[p] = RegEx.create_from_string(p)
	return _re[p]


## 글에 나온 운영진 · 손님 (없으면 -1). 손님은 G0부터.
func pick_in(text: String) -> int:
	var s: String = Words.read(text)[0]
	var raw := " " + text.to_lower() + " "
	for k in CALL.size():
		if _rx(CALL[k]).search(s) != null or _rx(CALL[k]).search(raw) != null:
			return k
	for g in GN:
		if _rx(G_CALL[g]).search(s) != null or _rx(G_CALL[g]).search(raw) != null:
			return G0 + g
	if "손님" in s or "guest" in raw:
		var me: Vector3 = (main.player as Node3D).global_position
		var best := -1
		var bd := 1e9
		for g in GN:
			var n: Node3D = c[G0 + g].n
			if n.visible and n.position.distance_to(me) < bd:
				bd = n.position.distance_to(me)
				best = G0 + g
		return best
	return -1


## 무슨 말인지: move, follow, back, come, hi, thx, sorry, doing, who, good, ""
func intent(text: String) -> String:
	var s: String = Words.read(text)[0]
	var raw := " " + text.to_lower() + " "
	for e in [
			["move", "비켜|비키|비껴|지나갈|지나가게|길좀|길막|옆으로|저리가|저리좀|잠깐만요|실례|양보|자리좀|나와줘|나와봐|좀나와|비켜", "\\b(move|excuse me|out of (the|my) way|step aside|let me (pass|through)|get out|scoot|make way)\\b"],
			["follow", "따라와|따라오|같이가|따라다녀", "\\b(follow me|come with me)\\b"],
			["back", "돌아가|가봐|가도돼|가도되|이제됐|됐어요|됐어|들어가세요|가셔도|일하러가|안와도", "\\b(go back|you can go|that'?s all|never ?mind|dismiss)\\b"],
			["come", "이리와|일로와|이리오|와줘|와봐|와주|오세요|와줄래|와보세요|와요$|와라$|와$|와야$|와바$|컴온", "\\b(come( here| over)?|over here|need you)\\b"],
			["hi", "안녕|하이|ㅎㅇ|반가|좋은아침|헬로|방가", "\\b(hi|hello|hey|yo)\\b"],
			["thx", "고마|감사|땡큐|ㄱㅅ|땡쓰", "\\b(thanks?|thx|ty)\\b"],
			["sorry", "미안|죄송|쏘리", "\\b(sorry)\\b"],
			["doing", "뭐해|뭐하|뭐함|무슨일하|뭐하는", "\\b(what (are|r) (you|u) doing|whatcha)\\b"],
			["who", "누구|이름이뭐|이름뭐|이름이", "\\b(who are you|your name)\\b"],
			["good", "수고|고생", "\\b(good job|well done)\\b"]]:
		if _rx(str(e[1])).search(s) != null or _rx(str(e[2])).search(raw) != null:
			return e[0]
	return ""


## 가까이 있는 사람 (내가 보는 쪽을 먼저)
## gain: 손님을 이만큼 더 가까운 것으로 친다 (비켜 달라는 말은 기계를 차지한 손님에게 하는 말일 때가 많다)
func _nearest(me: Vector3, r: float, gain := 0.0) -> int:
	var cam: Camera3D = main.get("cam")
	var fwd := Vector3.ZERO
	if cam != null:
		fwd = -cam.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.ZERO
	var best := -1
	var bs := 1e9
	for k in c.size():
		var n: Node3D = c[k].n
		if not n.visible or str(c[k].st) == "gone":
			continue
		var v := Vector3(n.position.x - me.x, 0, n.position.z - me.z)
		if v.length() > r or absf(n.position.y - me.y) > 5.0:
			continue
		var score := v.length() - (0.8 * fwd.dot(v.normalized()) if v.length() > 0.01 else 0.0)
		if bool(c[k].guest) and str(c[k].st) == "play":
			score -= gain
		if score < bs:
			bs = score
			best = k
	return best


## 채팅에 적은 말을 운영진 · 손님이 알아듣는다. 대답한 말 (아무도 대답하지 않으면 "").
## force: 이야기 칸에서 이야기하고 있는 사람. 곁에 있으면 무슨 말이든 대답한다.
func hear(text: String, force := -1) -> String:
	text = text.strip_edges()
	if text == "" or c.is_empty():
		return ""
	var me: Vector3 = (main.player as Node3D).global_position
	var ch := Chat.kind(text)
	var s: String = Words.read(text)[0]
	if _rx("대피훈련|훈련시작|훈련끝|훈련그만").search(s) != null:
		return _drill_word(s)
	var what := intent(text)
	# 1.23.1: 내 이야기다 ("내가 누구야", "내 이름이 뭐야", "내가 같이 갈게"): 운영진을 부르거나 운영진 이름을 묻는 말이 아니다
	if what == "who" and _rx("^(나|내|저|제|난|전)(가|는|은)?누구|(내|제)이름|^(날|절|나를|저를|나|저)(알아|기억)").search(s) != null \
			or what in ["come", "follow", "back"] and _rx("^(내가|제가|나는|저는|난|나도|저도)").search(s) != null:
		what = ""
	# "비와?" "우와"처럼 오라는 말이 아닌 것
	if what == "come" and not (ch in ["", "help", "yes", "ready"]) and _rx("이리와|일로와|이리오|와줘|와봐|와주|오세요").search(s) == null or ch in ["weather", "wow", "paper", "hurt", "stuck"] and what == "come":
		what = ""
	if what == "back" and ch in ["no", "mistake"] and not ("돌아" in s or "가봐" in s or "가도" in s):
		what = ""
	if ch in Chat.BAD:
		what = ""
	# 이야기하는 말이지 시키는 말이 아닌 것: "쉬는 날에 뭐 해?", "시험 잘 됐어", "친구가 와", "엄마랑 같이 가"
	if what == "doing" and _rx("무슨일하|무슨일해|하는일|쉬는날|주말|퇴근|쉴때|평소|보통|내일|저녁에|끝나고").search(s) != null \
			or what == "back" and "됐" in s and s.length() > 4 and _rx("이제됐|돌아|가봐|가도|일하러|들어가|괜찮").search(s) == null \
			or what == "come" and _rx("(가|이|도|은|는|안|잠)(자주|곧|막|또)?와요?$").search(s) != null \
			or what == "follow" and _rx("친구|가족|엄마|아빠|동생|여행").search(s) != null:
		what = ""
	var k := pick_in(text)
	var named := k >= 0
	if what == "doing" and force >= 0 and named and k != force:
		what = ""  # 다른 사람이 뭐 하는지 묻는 말
	if force >= 0 and (k < 0 or not (what in ["come", "follow"])):
		k = force
	if k < 0:
		k = _nearest(me, 4.5, 9.0 if "손님" in text else (2.0 if what == "move" else 0.0))
	if k < 0:
		if what in ["come", "follow"]:
			main.hud.toast_msg("누구를 부를까요? 이름을 넣어 말해 보세요 (예: 곰아 이리 와)", 3.5)
		return ""
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	var d := n.position.distance_to(me)
	var far := d > 6.0 or not n.visible
	var close := not far and (k == force or d < 3.2 or str(C.st) == "stay")
	# "도와주세요"의 "와주"는 곁에 있는 사람에게는 오라는 말이 아니다
	if what == "come" and ch == "help" and close and _rx("이리와|일로와|이리오").search(s) == null:
		what = ""
	if _t - float(C.bad_t) > 90.0:
		C.bad = 0
	if str(C.st) == "stay":
		C.wait = maxf(float(C.wait), STAY)
	# 1.23: 놀이를 하는 중의 말이나 요즘 말 ("럭키비키"의 "비키")은 시키는 말이 아니다
	if what != "" and mind().claims(k, text):
		what = ""
	if bool(C.guest):
		return _guest_hear(k, what, ch, named, far, text)
	if ch in Chat.BAD:
		if far and not named:
			return ""
		C.bad = int(C.bad) + 1
		C.bad_t = _t
		return _reply(k, _bubble(k, Chat.refuse(ch, k, int(C.bad)), 5.0))
	var t := ""
	match what:
		"move":
			if far:
				return ""
			if str(C.st) in ["desk", "wait_seat"]:
				t = _bubble(k, "저는 자리에 앉아 있을게요.")
			elif aside(k):
				t = say(k, "c_aside")
			else:
				t = _bubble(k, "어디로 비켜 드릴까요? 자리가 좁네요.")
		"come", "follow":
			if not far and str(C.st) in ["stay"] and what == "come":
				t = say(k, "c_yes")
			elif drill_t >= 0.0:
				t = _bubble(k, "지금은 대피 훈련 중이에요. 같이 골목으로 나가요!")
			elif str(C.st) == "gate":
				t = _bubble(k, "지금 계단이에요. 금방 갈게요.")
				get_tree().create_timer(3.0).timeout.connect(func() -> void:
					if str(c[k].st) != "gate":
						_call(k, (main.player as Node3D).global_position))
			elif what == "follow":
				follow_me(k)
				t = say(k, "c_follow")
			else:
				_call(k, me)
				t = say(k, "c_come")
		"back":
			if str(C.st) in ["stay", "go"] or float(C.until) > _t:
				C.ok = true
				t = say(k, "c_back")
				go_back(k)
			elif not far:
				t = _bubble(k, "네, 열심히 할게요!")
		"doing":
			if far and not named:
				return ""
			if str(C.st) in ["desk", "work"]:
				t = say(k, _job_key(k))
			else:
				t = _bubble(k, "지금 %s." % _doing_sentence(k))
		_:
			if close or named and not far:
				t = _small_talk(k, ch, text, named)
			elif named:
				t = say(k, "c_yes")
	return _reply(k, t) if t != "" else ""


## 나누는 이야기. 조금 전에 물어본 것이 있으면 (ctx) 그 대답으로 알아듣는다.
func _small_talk(k: int, ch: String, text: String, named: bool) -> String:
	var C: Dictionary = c[k]
	var ctx := str(C.ctx) if _t < float(C.ctx_t) else ""
	C.ctx = ""
	var me: Vector3 = (main.player as Node3D).global_position
	var wf := Restroom.floor_at(me)
	if not (ctx != "" and ch in ["yes", "no", "mistake", "help", "hurt", "stuck", "paper", "ready"]):
		var r := more().answer(k, ch, text)
		if r != "":
			return _bubble(k, r, _read_sec(r))
	# 1.23.1: 내 이야기에는 내 이야기로 대답한다 (묻는 말이면 맞혀 보거나 알려 달라고 한다)
	if ch.begins_with("me_"):
		return _bubble(k, Chat.line("me_q" if Chat.asks(text) and ch != "me_do" else ch), 5.0)
	match ch:
		"no", "mistake":
			if ctx == "bell":
				_bells_off(wf)
				_leave_soon(k)
				return _bubble(k, Chat.line("no_bell"))
			if ctx in ["ask", "more"] and str(C.st) == "stay":
				_leave_soon(k)
				return _bubble(k, Chat.line("no_ask" if ctx == "ask" else "no_more"))
			return _bubble(k, Chat.line("no_meal" if ctx == "meal" and ch == "no" else ch))
		"yes":
			_ctx(k, ctx if ctx in ["ask", "bell"] else "")
			return _bubble(k, Chat.line("yes_" + ctx if Chat.has("yes_" + ctx) else "yes"))
		"help", "hurt", "stuck":
			_ctx(k, "more")
			C.wait = maxf(float(C.wait), 60.0)
			if ctx == "bell":
				_bells_off(wf)
			return _bubble(k, Chat.line("yes_bell" if ctx == "bell" and ch == "help" else ch), 6.0)
		"paper":
			if wf < 0:
				return _bubble(k, Chat.line("paper_far"), 5.0)
			fl.wc.refill(wf * 2)
			fl.wc.refill(wf * 2 + 1)
			if ctx == "bell":
				_bells_off(wf)
			_ctx(k, "more")
			return _bubble(k, Chat.line("paper"))
		"light":
			return _bubble(k, Chat.line("light_do" if _lamp_word(Words.read(text)[0], me) else "light"), 5.0)
		"hi":
			return say(k, "c_hi")
		"thx":
			return say(k, "c_thx")
		"sorry":
			return say(k, "c_sorry")
		"name":
			return _bubble(k, "저는 %s. %s에서 일해요." % [main._josa(nm(k), "이에요", "예요"), HOME[C.job]])
		"time":
			var now := Time.get_time_dict_from_system()
			return _bubble(k, "지금 %d시 %d분이에요." % [now.hour, now.minute])
		"date":
			var dt := Time.get_datetime_dict_from_system()
			return _bubble(k, "오늘은 %d월 %d일 %s요일이에요." % [dt.month, dt.day, Floors.WEEK[dt.weekday]])
		"weather":
			return _bubble(k, "지금 골목 날씨는 %s." % main._josa(Wx.title(fl.weather), "이에요", "예요"))
		"meal":
			_ctx(k, "meal")
		"ready":
			_ctx(k, "ask")
		"", "hmm":
			if ch == "":
				if named and text.length() < 8:
					return say(k, "c_yes")
				return _bubble(k, Chat.line("huh" if Chat.jamo(text) else ("q" if Chat.asks(text) else "aha")), 5.0)
	return _bubble(k, Chat.line(ch if Chat.has(ch) else "aha"), 5.0)


## 구체적인 이야기 (1.21.1)
func more() -> TalkMore:
	if _more == null:
		_more = TalkMore.new(self)
	return _more


## 요즘 말 · 놀이 · 찾아보기 (1.23)
func mind() -> Mind:
	if _mind == null:
		_mind = Mind.new(self)
	return _mind


## 찾아본 대답이 나중에 왔을 때: 말풍선과 대화창에
func later(k: int) -> Callable:
	return func(t: String) -> void:
		if k < c.size() and t != "":
			_reply(k, _bubble(k, t, _read_sec(t)))


## 긴 말은 오래 띄운다
static func _read_sec(t: String) -> float:
	return clampf(2.5 + t.length() * 0.09, 4.5, 9.0)


func _ctx(k: int, what: String) -> void:
	c[k].ctx = what
	c[k].ctx_t = _t + 60.0


func _leave_soon(k: int) -> void:
	c[k].ok = true
	c[k].wait = minf(float(c[k].wait), 5.0)
	if _bar_k == k:
		close_bar()


func _bells_off(f: int) -> void:
	if f < 0:
		return
	for i in [f * 2, f * 2 + 1]:
		fl.wc.bell_off(i)


## "불 켜 줘 · 꺼 줘": 지금 있는 곳의 전등
func _lamp_word(s: String, me: Vector3) -> bool:
	var off := _rx("꺼|끄|소등").search(s) != null
	var id := str(main.lamp_here(me))
	if id == "":
		return false
	main.lamp_set(id, not off)
	return true


func _guest_hear(k: int, what: String, ch: String, named: bool, far: bool, text: String) -> String:
	var C: Dictionary = c[k]
	if far or not (C.n as Node3D).visible:
		return ""
	if ch in Chat.BAD:
		C.bad = int(C.bad) + 1
		C.bad_t = _t
		return _reply(k, _bubble(k, "그런 말 하면 상황실에 이를 거예요." if ch != "care" else Chat.line("care"), 5.0))
	if what == "move":
		var t := _guest_asked(k)
		return _reply(k, t) if t != "" else ""
	if what == "doing" or ch == "what":
		if str(C.st) == "play" and int(C.mac) >= 0:
			return _reply(k, say(k, "g_play"))
		return _reply(k, _bubble(k, "구경하고 있어요. 볼 게 많네요."))
	if ch == "thx":
		return _reply(k, _bubble(k, "네, 별말씀을요."))
	if ch in ["name", "staff", "off", "age", "home", "secret", "busy"]:
		return _reply(k, _bubble(k, "저는 그냥 놀러 온 손님이에요."))
	if ch == "hi":
		return _reply(k, _bubble(k, "안녕하세요!"))
	var r := more().guest(k, ch, text)
	if r != "":
		return _reply(k, _bubble(k, r, _read_sec(r)))
	if ch != "" and Chat.has(ch) and not (ch in ["paper", "light", "help", "ac", "guest", "fly", "robot", "mic", "meal"]):
		return _reply(k, _bubble(k, Chat.line(ch), 5.0))
	if named or what != "" or _bar_k == k or ch != "":
		return _reply(k, _bubble(k, "그런 건 운영진에게 물어보세요." if Chat.asks(text) or ch in ["help", "paper", "light", "ac"] else "아, 그렇구나."))
	return ""


func _doing_sentence(k: int) -> String:
	if _bar_k == k and _bar != null and _bar.visible and str(c[k].st) in ["stay", "wait", "aside"]:
		return "이야기 나누고 있어요"
	match str(c[k].st):
		"go":
			return "가는 중이에요"
		"stay":
			return "옆에 있어요"
		"aside", "wait":
			return "잠깐 비켜 서 있어요"
		"evac", "muster":
			return "대피 훈련을 하고 있어요"
	return "걷는 중이에요"


## 대답을 채팅 기록에 (혼자일 때는 화면 아래 알림으로)
func _reply(k: int, t: String) -> String:
	if t == "":
		return t
	if _bar != null and _bar.visible and _bar_k >= 0:
		_bar_line(nm(k), t)
		return t
	var tg: Variant = main.get("together")
	if tg != null and (tg as Together).in_room():
		(tg as Together)._log_line(nm(k), t, false)
	else:
		main.hud.toast_msg("%s: %s" % [nm(k), t], 3.5)
	return t


## 상황실 화면 · 무전에서 보는 명단: [[번호, 이름, 있는 곳, 하는 일]]
func roster() -> Array:
	var out: Array = []
	for k in G0:
		out.append([k, NAMES[k], place_of(k), doing_of(k)])
	return out


# --- 혼자 놀 때 말하기 칸 (Enter / T) -------------------------------------------------------

func typing() -> bool:
	return _bar != null and _bar.visible and _bar_edit != null and _bar_edit.focused()


## k: 이야기하는 사람 (E로 말을 걸면). -1이면 가까운 사람에게 한마디만 하는 칸.
func open_bar(k := -1) -> void:
	if _bar == null:
		_make_bar()
	if k != _bar_k or k < 0:
		for ch in _bar_log.get_children():
			ch.queue_free()
	_bar_k = k
	_bar_text = ""
	_bar_title.text = nm(k) if k >= 0 else ""
	_bar_dev(Save.is_dev() and k >= 0 and k < G0)
	if Save.is_dev() and k >= 0 and k < G0:
		_bar_line(nm(k), mind().dev_hello(k))
	_bar_head.visible = k >= 0
	_bar_log.visible = k >= 0
	_bar_foot.visible = not Save.mobile()
	_bar_foot.text = "Enter 보내기 · Esc 닫기"
	_bar_edit.placeholder_text = "하고 싶은 말을 적어 주세요" if k >= 0 else "가까운 사람에게 말하기"
	_bar.visible = true
	_bar.reset_size()
	_bar_fit()
	_bar_edit.focus()


func _make_bar() -> void:
	_bar = TalkUI.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(TalkUI.W, 0)
	_bar.add_child(col)
	_bar_head = HBoxContainer.new()
	col.add_child(_bar_head)
	_bar_title = TalkUI.text("", 22, TalkUI.INK, true)
	_bar_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_head.add_child(_bar_title)
	if Save.mobile():
		var x := TalkUI.button("닫기")
		x.pressed.connect(close_bar)
		_bar_head.add_child(x)
	_bar_log = VBoxContainer.new()
	_bar_log.add_theme_constant_override("separation", 6)
	col.add_child(_bar_log)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	_bar_edit = HanEdit.new(Save.mobile())
	_bar_edit.max_length = 60
	_bar_edit.custom_minimum_size = Vector2(0, 50)
	_bar_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_edit.bg = Color.WHITE
	_bar_edit.edge = TalkUI.LINE
	_bar_edit.edge_on = TalkUI.INK
	_bar_edit.style(Mk.ui, 21, TalkUI.INK, TalkUI.MUTED)
	_bar_edit.text_submitted.connect(_bar_send)
	row.add_child(_bar_edit)
	if Save.mobile():
		var go := TalkUI.button("보내기", true, 20)
		go.pressed.connect(_bar_send)
		row.add_child(go)
	_bar_foot = TalkUI.text("", 16, TalkUI.MUTED)
	_bar_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_bar_foot)
	_bar.anchor_left = 0.5
	_bar.anchor_right = 0.5
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.offset_bottom = -110
	if Save.mobile():
		# 휴대폰은 자판이 아래를 덮으니 위쪽에
		_bar.anchor_top = 0.0
		_bar.anchor_bottom = 0.0
		_bar.grow_vertical = Control.GROW_DIRECTION_END
		_bar.offset_bottom = 0
		_bar.offset_top = 96
	main.hud.add_child(_bar)


## 1.23: 개발자 계정과 운영진의 대화 칸은 짙은 색 칸에 "개발자 전용 대화"라고 따로 보인다
func _bar_dev(on: bool) -> void:
	if not _bar.has_meta("plain"):
		_bar.set_meta("plain", _bar.get_theme_stylebox("panel"))
	var sb: StyleBox = _bar.get_meta("plain")
	if on:
		var d := TalkUI.flat(Color("#232a32"), 10, 16, 14)
		d.border_width_top = 4
		d.border_color = Color("#c4504c")
		d.shadow_color = Color(0, 0, 0, 0.4)
		d.shadow_size = 14
		d.shadow_offset = Vector2(0, 5)
		sb = d
		_bar_title.text = "%s  ·  개발자 전용 대화" % nm(_bar_k)
	_bar.add_theme_stylebox_override("panel", sb)
	_bar_title.add_theme_color_override("font_color", Color("#eef0f2") if on else TalkUI.INK)
	_bar_foot.add_theme_color_override("font_color", Color("#9aa4ae") if on else TalkUI.MUTED)


## 이야기한 말 (마지막 다섯 줄)
func _bar_line(who: String, t: String) -> void:
	if _bar_log == null or t == "":
		return
	if who != "나":
		_bar_said = t
	var b := TalkUI.bubble(t, who == "나")
	b.set_meta("rows", ceili(t.length() / 30.0))
	_bar_log.add_child(b)
	# 긴 말이 이어져도 칸이 이야기하는 사람을 가리지 않게: 두 줄짜리는 두 개로 센다
	while _bar_log.get_child_count() > 2:
		var rows := 0
		for q in _bar_log.get_children():
			rows += int(q.get_meta("rows", 1))
		if rows <= (5 if Save.mobile() else 6):
			break
		var o := _bar_log.get_child(0)
		_bar_log.remove_child(o)
		o.queue_free()
	_bar.reset_size.call_deferred()


## 온 사람에게 말을 걸 수 있다고 알려 준다
func _bar_hint(k: int) -> void:
	if _bar == null or not _bar.visible:
		main.hud.toast_msg("%s: %s\n%s" % [nm(k), (c[k].bub as Label3D).text, "다가가서 말을 걸어 보세요" if Save.mobile() else "다가가서 E를 누르면 이야기할 수 있어요"], 5.0)


## 이야기하던 사람이 멀어지거나 사라지면 칸을 닫는다
func _bar_watch(me: Vector3) -> void:
	_bar_fit()
	# 하는 말이 칸에 다 나오니 머리 위 말풍선은 접어 둔다. 혼잣말처럼 말풍선으로만 한 말은 칸에 옮겨 적는다.
	var bub: Label3D = c[_bar_k].bub
	if bub.visible:
		bub.visible = false
		if bub.text != _bar_said:
			_bar_line(nm(_bar_k), bub.text)
	var n: Node3D = c[_bar_k].n
	if not n.visible or Vector2(n.position.x - me.x, n.position.z - me.z).length() > 7.0 or main.mode != "walk" or main.hud.menu_open():
		close_bar()


## 말이 늘면 위로 자란다 (아래의 조작법 줄을 덮지 않게). 이야기할 때는 오른쪽에 붙어서 앞에 선 사람을 가리지 않는다.
func _bar_fit() -> void:
	if Save.mobile():
		return
	var m := _bar.get_combined_minimum_size()
	var side := _bar_k >= 0
	_bar.anchor_left = 1.0 if side else 0.5
	_bar.anchor_right = _bar.anchor_left
	_bar.offset_right = -40.0 if side else m.x * 0.5
	_bar.offset_left = _bar.offset_right - m.x
	_bar.offset_bottom = -110.0
	_bar.offset_top = -110.0 - m.y


func close_bar() -> void:
	if _bar == null:
		return
	_bar.visible = false
	_bar_k = -1
	_bar_edit.unfocus()


func _bar_send(_s := "") -> void:
	_bar_edit.finish()
	var s := _bar_edit.text.strip_edges().left(60)
	_bar_edit.text = ""
	if _bar_k >= 0:
		if s == "":
			close_bar()
			return
		_bar_say(s)
		_bar_edit.focus()
		return
	close_bar()
	if s == "":
		return
	main.hud.toast_msg("나: " + s, 2.5)
	get_tree().create_timer(0.6).timeout.connect(hear.bind(s))


func _bar_say(s: String) -> void:
	var k := _bar_k
	if k < 0:
		return
	_bar_line("나", s)
	get_tree().create_timer(0.5).timeout.connect(hear.bind(s, k))


func _input(e: InputEvent) -> void:
	if _bar == null or not _bar.visible or not (e is InputEventKey) or not e.pressed:
		return
	var kc := (e as InputEventKey).physical_keycode
	if kc == KEY_ESCAPE:
		close_bar()
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or main == null:
		return
	var tg: Together = main.get("together")
	if (tg != null and tg.in_room()) or main.mode != "walk" or main.hud.menu_open() or typing():
		return
	var kc := (e as InputEventKey).physical_keycode
	if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_T:
		open_bar()
		get_viewport().set_input_as_handled()


# --- 손님 (1.18) -------------------------------------------------------------------------

func banned(g: int) -> bool:
	return bool((Save.data.get("guest_ban", {}) as Dictionary).get(str(Plush.GUESTS[g].id), false))


func set_ban(g: int, on: bool) -> void:
	var b: Dictionary = Save.data.get("guest_ban", {})
	if on:
		b[str(Plush.GUESTS[g].id)] = true
	else:
		b.erase(str(Plush.GUESTS[g].id))
	Save.data["guest_ban"] = b
	Save.save()
	if on and str(c[G0 + g].st) != "gone":
		guest_out(G0 + g)


func _guest_roll(dt: float) -> void:
	if main.testing and not g_test or main.mode == "intro" or drill_t >= 0.0:
		return
	# 2층: 늘 두세 명. 한 사람이 돌아가면 조금 뒤에 다음 사람이 올라온다.
	_g2_t -= dt
	if _g2_t <= 0.0:
		_g2_t = randf_range(12.0, 30.0)
		if _uses.is_empty():
			return
		var n2 := 0
		for g in range(G1N, GN):
			if not (str(c[G0 + g].st) in ["gone", "out"]):
				n2 += 1
		if n2 < _g2_want:
			guest2_come()
		elif n2 == _g2_want and randf() < 0.1:
			_g2_want = 2 if _g2_want == 3 else 3
	_g_t += dt
	if _g_t < 60.0:
		return
	_g_t = 0.0
	for g in G1N:
		if str(c[G0 + g].st) != "gone":
			return
	if randf() < G_CHANCE:
		# 한 명에서 세 명까지, 조금씩 사이를 두고
		var n1 := 1 + randi() % G1N
		for j in n1:
			get_tree().create_timer(0.2 + j * randf_range(2.5, 5.0)).timeout.connect(func() -> void:
				if drill_t < 0.0:
					guest_come(-1))


var g_test := false


## 2층 손님이 계단으로 올라온다 (now: 이미 와서 놀고 있는 것으로)
func guest2_come(now := false) -> int:
	var free: Array = []
	for g in range(G1N, GN):
		if not banned(g) and str(c[G0 + g].st) == "gone":
			free.append(G0 + g)
	if free.is_empty():
		return -1
	var k: int = free[randi() % free.size()]
	var C: Dictionary = c[k]
	if not _g2_pick(k):
		return -1
	var n: Node3D = C.n
	C.asked = 0
	C.task = -1
	n.visible = true
	(C.col as CollisionObject3D).collision_layer = 64
	(C.use as CollisionObject3D).collision_layer = 16
	_relayer(k, false)
	if now:
		n.position = _g_at(k)
		_guest_play(k)
	else:
		# 1.23.0: 2층 손님도 큰길에서 걸어와 1층으로 들어와서 계단으로 올라간다
		n.position = _far_off()
		C.st = "gwalk"
		_route(k, _g_at(k))
	return k


## 2층에서 갈 곳을 고른다: 뽑기 기계 (mac)나 구경할 곳 (gs)
func _g2_pick(k: int) -> bool:
	var C: Dictionary = c[k]
	var me: Vector3 = (main.player as Node3D).global_position
	var cand: Array = []
	for i in (C.spots as Array).size():
		var p: Vector3 = C.spots[i][0]
		if i != int(C.gs) and not _taken(p, k) and Vector2(p.x - me.x, p.z - me.z).length() > 1.3 and not _g_used(k, i, -1):
			cand.append([-1, i])
	var ms: Array = main.get("machines")
	for i in ms.size():
		if fl.area_of((ms[i] as Node3D).global_position) != "f2" or (ms[i] as Machine).off or int(C.mac) == i or main.mode == "machine" and main.machine == ms[i] or _g_used(k, -1, i):
			continue
		var p2 := _mac_spot(i)
		if Vector2(p2.x - me.x, p2.z - me.z).length() > 1.3:
			for j in 3:
				cand.append([i, -1])
	if cand.is_empty():
		return false
	var e: Array = cand[randi() % cand.size()]
	C.mac = e[0]
	C.gs = e[1]
	return true


func _g_used(k: int, gs: int, mac: int) -> bool:
	for g in range(G1N, GN):
		var C: Dictionary = c[G0 + g]
		if G0 + g != k and str(C.st) != "gone" and (gs >= 0 and int(C.gs) == gs or mac >= 0 and int(C.mac) == mac):
			return true
	return false


## 손님이 놀 자리
func _g_at(k: int) -> Vector3:
	var C: Dictionary = c[k]
	return C.spots[C.gs][0] if int(C.gs) >= 0 else _mac_spot(C.mac)


## 1층에 손님이 온다 (g: 0 코알라, 1 다람쥐, 2 고슴도치, -1 아무나). 온 손님 번호, 못 오면 -1.
func guest_come(g := -1) -> int:
	var free: Array = []
	for i in G1N:
		if not banned(i) and str(c[G0 + i].st) == "gone":
			free.append(i)
	if free.is_empty():
		return -1
	if g < 0 or not free.has(g):
		g = free[randi() % free.size()]
	var k := G0 + g
	var mac := _free_machine(-1)
	if mac < 0:
		return -1
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	C.mac = mac
	C.asked = 0
	C.task = -1
	n.visible = true
	n.position = _far_off()
	(C.col as CollisionObject3D).collision_layer = 64
	(C.use as CollisionObject3D).collision_layer = 16
	C.st = "gwalk"
	_relayer(k, false)
	_route(k, _mac_spot(mac))
	return k


func _machines() -> Array:
	var out: Array = []
	var ms: Array = main.get("machines")
	for i in ms.size():
		if fl.area_of((ms[i] as Node3D).global_position) == "shop":
			out.append(i)
	return out


func _mac_spot(i: int) -> Vector3:
	var m: Node3D = main.machines[i]
	var p := m.global_transform * Vector3(0, 0, 1.25)
	return Vector3(p.x, 0, p.z)


## 손님이 할 수 있는 1층 기계 (내가 하는 · 내가 앞에 서 있는 · 다른 손님이 하는 기계는 빼고)
func _free_machine(except: int) -> int:
	var me: Vector3 = (main.player as Node3D).global_position
	var cand: Array = []
	for i in _machines():
		if i == except or (main.machines[i] as Machine).off:
			continue
		if main.mode == "machine" and main.machine == main.machines[i]:
			continue
		var p := _mac_spot(i)
		if Vector2(p.x - me.x, p.z - me.z).length() < 1.3:
			continue
		var used := false
		for g in GN:
			var C: Dictionary = c[G0 + g]
			if str(C.st) != "gone" and int(C.mac) == i:
				used = true
		if not used:
			cand.append(i)
	return -1 if cand.is_empty() else cand[randi() % cand.size()]


## 이 기계 앞에서 손님이 뽑기를 하고 있는지
func guest_at(i: int) -> int:
	for g in GN:
		var C: Dictionary = c[G0 + g]
		if int(C.mac) == i and (str(C.st) == "play" or str(C.st) in ["wait", "aside"] and str(C.prev) == "play"):
			return G0 + g
	return -1


## 하던 기계가 중지되면 다른 기계로 간다
func machine_stopped(i: int) -> void:
	for g in GN:
		var C: Dictionary = c[G0 + g]
		if int(C.mac) == i and str(C.st) in ["play", "gwalk", "gmove", "wait", "aside"]:
			_guest_move_on(G0 + g)


## 지금 와 있는 손님: [[번호, 이름, 기계 번호, 하는 일]]
func guests_now() -> Array:
	var out: Array = []
	for g in GN:
		var C: Dictionary = c[G0 + g]
		if str(C.st) == "gone":
			continue
		var no := 0
		if int(C.mac) >= 0:
			no = int((main.machines[C.mac] as Machine).th.no)
		var what: String = {"gwalk": "들어오는 중", "gmove": "자리 옮기는 중", "play": "뽑기 하는 중", "out": "나가는 중", "evac": "대피하는 중", "muster": "대피해 있음"}.get(str(C.st), "서 있음")
		if str(C.st) == "play" and int(C.gs) >= 0:
			what = {"punch": "펀치 기계 앞", "rhythm": "리듬 게임 앞", "booth": "사진 부스 앞", "prize": "상품 진열장 앞", "figures": "피규어 장 앞", "cap:1": "캡슐 뽑기 앞", "vend": "자판기 앞", "ltdshelf": "한정 인형 진열장 앞"}.get(str(C.spots[C.gs][6]), "2층 구경 중")
		out.append([G0 + g, nm(G0 + g), no, what])
	return out


func _guest_play(k: int) -> void:
	var C: Dictionary = c[k]
	C.st = "play"
	C.prev = ""
	C.said_t = _t
	if int(C.gs) >= 0:
		# 2층에서 구경하는 자리
		C.wait = randf_range(25.0, 70.0)
		var look: Vector3 = C.spots[C.gs][1]
		var at: Vector3 = C.spots[C.gs][0]
		C.yaw = atan2(at.x - look.x, at.z - look.z)
		return
	C.wait = randf_range(150.0, 300.0) if k < G0 + G1N else randf_range(50.0, 130.0)
	var m: Node3D = main.machines[C.mac]
	C.yaw = m.global_rotation.y


func _guest_spot_ok(k: int) -> bool:
	var C: Dictionary = c[k]
	if int(C.gs) >= 0:
		return true
	return int(C.mac) >= 0 and not (main.mode == "machine" and main.machine == main.machines[C.mac])


func _play_anim(k: int, dt: float, me: Vector3) -> void:
	var C: Dictionary = c[k]
	var n: Node3D = C.n
	var body: Node3D = C.body
	var w := 1.0 - exp(-8.0 * dt)
	n.rotation.y = lerp_angle(n.rotation.y, float(C.yaw), w)
	var t := _t + float(C.ph)
	body.rotation.x = -0.05
	body.position.y = absf(sin(t * 3.0)) * 0.012 if fmod(t, 9.0) < 7.0 else absf(sin(t * 10.0)) * 0.08
	body.rotation.z = sin(t * 1.3) * 0.04
	if n.position.distance_to(me) < 4.0 and _t - float(C.said_t) > 45.0:
		C.said_t = _t
		if int(C.gs) >= 0:
			_bubble(k, Chat.pick("gl%d" % k, G_LOOK.get(str(C.spots[C.gs][6]), ["여기 좋다."])), 3.5)
		else:
			say(k, "g_play")
	C.wait = float(C.wait) - dt * fast
	if float(C.wait) <= 0.0:
		# 2층 손님은 다른 자리로 옮겨 다니다가 가끔 돌아간다
		if k >= G0 + G1N and randf() < 0.82 and _g2_pick(k):
			C.st = "gmove"
			_route(k, _g_at(k))
			return
		if n.position.distance_to(me) < 6.0:
			say(k, "g_bye")
		_guest_leave(k)


## 비켜 달라는 말에 손님이: 코알라는 바로, 다람쥐는 두 번째에, 고슴도치는 안 비켜 준다
func _guest_asked(k: int) -> String:
	var C: Dictionary = c[k]
	var g := k - G0
	if not (str(C.st) in ["play", "wait"]):
		return ""
	var mood: String = G_MOOD[g]
	var t := ""
	if mood == "yes" or (mood == "wait" and int(C.asked) >= 1):
		t = say(k, "g_yes")
		_guest_move_on(k)
	elif mood == "wait":
		t = say(k, "g_wait")
		C.wait = minf(float(C.wait), 25.0)
	else:
		t = say(k, "g_no", int(C.asked) % 3)
		if int(C.asked) >= 1:
			var cm: Variant = main.get("comms")
			var has: bool = cm != null and bool((cm as Comms).has_radio)
			get_tree().create_timer(3.0).timeout.connect(func() -> void:
				main.hud.toast_msg("안 비켜 주네요. %s" % ("무전기로 상황실에 알려 보세요 (손님이 안 비켜요)" if has else "상황실에 알려 보세요"), 4.0))
	C.asked = int(C.asked) + 1
	return t


## 비켜 준 손님은 다른 기계로 가거나 (없으면) 나간다
func _guest_move_on(k: int) -> void:
	var C: Dictionary = c[k]
	if k >= G0 + G1N:
		if _g2_pick(k):
			C.st = "gmove"
			_route(k, _g_at(k))
		else:
			_guest_leave(k)
		return
	var j := _free_machine(int(C.mac))
	if j < 0 or randf() < 0.35:
		_guest_leave(k)
		return
	C.mac = j
	C.st = "gmove"
	_route(k, _mac_spot(j))


func _guest_leave(k: int) -> void:
	var C: Dictionary = c[k]
	C.st = "out"
	C.prev = "out"
	C.mac = -1
	C.gs = -1
	_route(k, _far_off())


func _guest_gone(k: int) -> void:
	var C: Dictionary = c[k]
	C.st = "gone"
	C.prev = ""
	C.mac = -1
	C.gs = -1
	var n: Node3D = C.n
	n.visible = false
	(C.col as CollisionObject3D).collision_layer = 0
	(C.use as CollisionObject3D).collision_layer = 0


## 상황실에서 사람을 보낸다: 그 층을 맡은 사람, 다른 층, 상황실 곰 · 토끼 순서로 갈 수 있는 사람이.
func guest_send_staff(k: int) -> int:
	if k < G0 or str(c[k].st) == "gone" or str(c[k].st) == "out":
		return -1
	for s in ([4, 3, 0, 1] if region_of((c[k].n as Node3D).position) == "f2" else [3, 0, 1, 4]):
		if _free(s) and not (str(c[s].st) in ["go", "stay"]):
			var gp: Vector3 = (c[k].n as Node3D).position
			var side := (c[k].n as Node3D).global_basis.x * 0.75
			_call(s, gp + side, k)
			return s
	return -1


func _task_arrive(s: int) -> void:
	var C: Dictionary = c[s]
	var k := int(C.task)
	C.st = "stay"
	C.wait = 7.0
	C.ok = true
	var gn: Node3D = c[k].n
	var v := Vector2(gn.position.x - (C.n as Node3D).position.x, gn.position.z - (C.n as Node3D).position.z)
	if v.length() > 0.05:
		(C.n as Node3D).rotation.y = atan2(-v.x, -v.y)
	say(s, "c_ask")
	get_tree().create_timer(2.4).timeout.connect(func() -> void:
		if str(c[k].st) != "gone" and str(c[k].st) != "out":
			say(k, "g_go")
			_guest_leave(k))


## 상황실 방송: 기다리는 사람에게 양보해 달라고. 고슴도치는 그래도 버틴다.
func guest_warn() -> void:
	if _pa == null:
		_pa = AudioStreamPlayer.new()
		_pa.bus = "Sfx"
		add_child(_pa)
	var cl := Comms.clip("pa_guest")
	if cl != null:
		_pa.stream = cl
		_pa.volume_db = Comms.sfx_db() - 2.0
		_pa.play()
	main.hud.toast_msg("[방송] 뽑기 기계 앞의 손님께서는 기다리는 분께 양보해 주세요.", 4.0)
	for g in GN:
		var k := G0 + g
		if str(c[k].st) != "play" or int(c[k].mac) < 0:
			continue
		get_tree().create_timer(3.5 + g * 0.6).timeout.connect(func() -> void:
			if str(c[k].st) != "play":
				return
			if G_MOOD[g] == "no":
				say(k, "g_no", 2)
			else:
				say(k, "g_yes")
				_guest_leave(k))


## 내보내기
func guest_out(k: int) -> void:
	if k < G0 or str(c[k].st) in ["gone", "out"]:
		return
	say(k, "g_out")
	_guest_leave(k)


# --- 대피 훈련 (1.19.0) ---------------------------------------------------------------------

## 상황실의 '대피 훈련' 방송, 운영 컴퓨터 · 태블릿의 단추, "대피 훈련 시작"이라는 말로 시작한다.
## 모든 문이 열리고 운영진과 손님이 골목으로 나와 줄을 선다. 끝내면 제자리로 돌아간다.
func drill_start() -> void:
	if drill_t >= 0.0 or fl.eps.alarm_btn:
		return
	drill_t = _t
	_drill_in = false
	_drill_me = region_of((main.player as Node3D).global_position) == "st"
	_drill_end = 0.0
	fl.fire_doors(true)
	main.hud.toast_msg("대피 훈련을 시작해요. 골목으로 나가 보세요", 5.0)
	for k in c.size():
		get_tree().create_timer(randf_range(0.6, 3.2)).timeout.connect(_evacuate.bind(k))


func _evacuate(k: int) -> void:
	var C: Dictionary = c[k]
	if drill_t < 0.0 or str(C.st) in ["gone", "evac", "muster"]:
		return
	if str(C.st) in ["gate", "wait_seat"] or bool(C.guest) and str(C.st) == "out":
		# 계단을 지나고 나서 다시
		if str(C.st) != "out":
			get_tree().create_timer(1.0).timeout.connect(_evacuate.bind(k))
		return
	if str(C.st) == "desk":
		_stand(k)
	_props_off(k)
	C.me = false
	C.until = 0.0
	C.task = -1
	C.why = ""
	C.ctx = ""
	C.prev = ""
	C.st = "evac"
	if randf() < 0.5:
		_bubble(k, Chat.pick("drill_go", DRILL_SAY), 3.5)
	_route(k, MUSTER + Vector3((k % 8) * 0.95, 0, floori(k / 8.0) * 0.9))


func _mustered(k: int) -> void:
	c[k].st = "muster"
	if randf() < 0.6:
		_bubble(k, Chat.pick("drill_in", DRILL_IN), 3.0)


func _drill_tick(me: Vector3) -> void:
	if drill_t < 0.0:
		return
	var sec := _t - drill_t
	if not _drill_me and region_of(me) == "st":
		_drill_me = true
		Sfx.play("coin", -4.0, 1.2)
		main.hud.toast_msg("대피 완료! 골목까지 %d초 걸렸어요" % roundi(sec), 5.0)
	if not _drill_in and sec > 5.0:
		var n := 0
		for C in c:
			if str(C.st) in ["evac", "gate", "go", "walk", "back"]:
				return
			if str(C.st) == "muster":
				n += 1
		_drill_in = true
		_drill_end = _t + 45.0
		main.hud.toast_msg("모두 골목으로 대피했어요 (%d명, %d초). 훈련은 곧 끝나요" % [n, roundi(sec)], 5.0)
		fl.ctrl._log_add("대피 훈련 · 모두 대피 %d명 %d초" % [n, roundi(sec)])
	if _drill_in and _t > _drill_end or sec > 240.0:
		drill_stop()


func drill_stop() -> void:
	if drill_t < 0.0:
		return
	drill_t = -1.0
	if not fl.eps.alarm_btn:
		fl.fire_doors(false)
	main.hud.toast_msg("대피 훈련이 끝났어요. 모두 제자리로 돌아가요", 4.5)
	for k in c.size():
		var C: Dictionary = c[k]
		if not (str(C.st) in ["muster", "evac"]):
			continue
		get_tree().create_timer(randf_range(0.3, 4.0)).timeout.connect(func() -> void:
			if drill_t >= 0.0 or not (str(c[k].st) in ["muster", "evac"]):
				return
			if not bool(c[k].guest):
				go_back(k)
			elif k < G0 + G1N and int(c[k].mac) >= 0 and not (main.machines[c[k].mac] as Machine).off:
				c[k].st = "gmove"
				_route(k, _mac_spot(c[k].mac))
			elif k >= G0 + G1N and _g2_pick(k):
				c[k].st = "gmove"
				_route(k, _g_at(k))
			else:
				_guest_leave(k))


## "대피 훈련 시작 · 끝"이라고 말하거나 적었을 때
func _drill_word(s: String) -> String:
	if _rx("끝|그만|종료|중지|멈춰|취소").search(s) != null:
		if drill_t < 0.0:
			return ""
		main.comms.drill(false)
		return "네, 훈련을 끝낼게요."
	if drill_t >= 0.0:
		return ""
	main.comms.drill(true)
	return "네, 대피 훈련을 시작할게요."
