class_name Mind
extends RefCounted
## 1.23.0: 운영진과 나누는 이야기의 넓은 부분. 채팅 · 무전기 · 내선 전화가 모두 이것을 쓴다.
## 게임 안의 일 (talk_more.gd의 facts)과 정해진 이야기 (TalkTopics)를 먼저 보고, 거기서 대답이 안 나오면 여기로 온다:
## 요즘 말과 밈, 놀이 (끝말잇기 · 가위바위보 · 숫자 맞히기 · 넌센스 퀴즈 · 밸런스 게임), 계산, 남은 날, 메뉴 추천,
## 오늘의 운세, MBTI, 그리고 모르는 것은 위키백과에서 찾아서 (낱말만 보낸다) "~래요"로 전한다.
## 개발자 계정에는 운영진이 다르게 말한다 (개발자님, 운영 보고).

## 개인정보 처리방침에 적은 날부터 찾는다 (1.24.3: 12월 30일에서 12월 24일로 당김)
const LOOK_FROM := "2026-12-24"
const KEEP := 150.0  # 놀이와 되물음은 이만큼 기다린다 (초)
## 1.26.2: 게임 안의 이상을 보고 대답한다 (comms.gd와 같은 것)
const Alarms := preload("res://scripts/alarms.gd")
var _al: RefCounted
const WIKI := "https://ko.wikipedia.org"
## 찾아본 글에 이런 말이 있으면 전하지 않는다 (어린 사람도 하는 게임)
const BLOCK := "살인|살해|사망|숨진|사건|사고|참사|테러|전쟁|학살|자살|자해|성범죄|성폭|성추행|강간|매춘|성매매|마약|대마|필로폰|포르노|음란|야동|성인물|도박|카지노|범죄|폭행|납치|처형|사형|총격|총기|폭발|지진|붕괴|추락|침몰|화재|재난|감염|확진|살상|무기|폭탄|시신|유해|장례|부고|정당|선거|대통령|국회|탄핵|정치|종교|이단|혐오"
## 찾아본 글의 본문에 이런 말이 있으면 전하지 않는다 (제목은 BLOCK으로 더 넓게 본다)
const BLOCK_TEXT := "살인|살해|자살|자해|성범죄|성폭|성추행|강간|매춘|성매매|마약|필로폰|포르노|음란|야동|성인물|학살|테러|처형|시신|총격"
## 찾아보지 않는 낱말 (게임 안의 것, 사람을 가리키는 말)
const NOT_LOOK := "^(이름|성함|번호|내선|가격|값|시간|날짜|요일|날씨|메뉴|취미|꿈|직업|정답|힌트|비밀|비밀번호|코드|이유|문제|뜻|정체|할일|오늘의할일|도장|도장카드|사진|사진첩|선물|선물함|곰|토끼|펭귄|고양이|강아지|여우|너구리|돼지|병아리|너|나|저|넌|난|그거|이거|저거|뭐|무엇|누구|여기|거기|저기|그게|이게|저게|그건|이건|오늘|내일|어제|지금|너네|우리|당신|님|운영진|손님|사장|사장님|가게|기계|인형|코인|도감|골목|상황실|무전기|태블릿|엘리베이터|화장실|개발자|게임)$"

## 운영진마다 말버릇 [앞에 붙는 말, 뒤에 붙는 말, 느낌표를 좋아하는지]
const STYLE := [
	[["", "", "음, "], ["", " 하하.", ""], false],  # 곰: 느긋하고 농담
	[["", ""], ["", ""], false],  # 토끼: 차분하고 바른 말
	[["", ""], ["", ""], false],  # 펭귄: 짧고 정확하게
	[["흠, ", "", ""], ["", ""], false],  # 고양이: 시크하게
	[["", "오! "], ["", ""], true],  # 강아지: 신나서
	[["후후, ", "", ""], ["", ""], false],  # 여우: 재치 있게
	[["음… ", "", ""], ["", ""], false],  # 너구리: 느릿느릿
	[["", ""], ["", " 꿀꿀.", ""], false],  # 돼지: 먹는 이야기를 좋아함
	[["", "헉, "], ["", ""], true],  # 병아리: 막내, 요즘 말을 잘 앎
]
## 운영진의 MBTI와 한마디
const MBTI_OF := [["ENFP", "사람들이랑 떠드는 게 제일 좋아요. 계획은… 그때그때요."], ["ISFJ", "조용히 챙기는 쪽이에요. 다들 밥은 먹었는지 제가 다 알아요."],
	["ISTJ", "정해진 순서대로 하는 게 편합니다. 점검표는 꼭 끝까지 봐요."], ["INTP", "궁금한 게 생기면 끝까지 파고들어요. 대답은 좀 늦을 수 있어요."],
	["ESFP", "무조건 신나는 게 좋아요! 오늘도 2층 리듬 게임 한 판 했어요!"], ["ENTJ", "할 일은 미리 다 정해 둬요. 지하 창고 정리도 제가 짰어요."],
	["ISFP", "편한 게 좋아요… 창고 상자 사이가 제일 아늑해요."], ["ESFJ", "손님 배부른 게 제일 기뻐요. 오뎅 국물은 늘 넉넉하게!"],
	["ENFJ", "다 같이 잘 지냈으면 좋겠어요! 막내지만 분위기는 제가 맡아요."]]
const MBTI := {"INTJ": "계획을 세우고 혼자 깊게 생각하는 편이죠. 머릿속에 큰 그림이 이미 있을 것 같아요.", "INTP": "궁금한 건 끝까지 파고드는 타입! 엉뚱한 질문을 제일 잘하는 사람이에요.",
	"ENTJ": "앞장서서 정리하는 사람이죠. 같이 일하면 일이 착착 끝나요.", "ENTP": "말로는 못 이기는 타입이요. 새로운 생각을 던지는 걸 좋아하죠.",
	"INFJ": "조용하지만 사람 마음을 잘 읽는 편이죠. 한마디 한마디가 깊어요.", "INFP": "마음이 따뜻하고 상상력이 풍부한 사람이요. 좋아하는 게 생기면 진심이죠.",
	"ENFJ": "주변 사람을 잘 챙기는 분위기 메이커요. 다들 의지하게 되는 사람이에요.", "ENFP": "에너지가 넘치는 타입! 새로운 걸 보면 눈이 반짝이죠.",
	"ISTJ": "약속은 꼭 지키는 믿음직한 사람이요. 정리 정돈의 달인이죠.", "ISFJ": "말없이 챙겨 주는 다정한 사람이에요. 고마움을 잘 기억하죠.",
	"ESTJ": "일 처리가 빠르고 확실한 타입이요. 정해지면 바로 움직이죠.", "ESFJ": "사람들이 편한지 늘 살피는 따뜻한 사람이에요.",
	"ISTP": "손재주 좋고 쿨한 타입이요. 고장 난 건 일단 뜯어 보죠.", "ISFP": "자기만의 감각이 있는 사람이요. 편하고 예쁜 걸 좋아하죠.",
	"ESTP": "일단 해 보는 행동파! 순발력이 엄청나죠.", "ESFP": "어디서든 분위기를 띄우는 사람이요. 지금 이 순간을 제일 즐기죠."}

## 요즘 말 · 밈: [낱말 (띄어쓰기 없이), 뜻, 받는 말]
const SLANG := [
	["럭키비키", "안 좋은 일도 좋게 보는 긍정의 말이에요. 원영적 사고라고도 하죠.", "그렇죠, 완전 럭키비키잖아요!"],
	["원영적사고", "무슨 일이든 좋은 쪽으로 보는 생각법이에요. 럭키비키!", "저도 원영적 사고로 오늘 근무를 버티고 있어요."],
	["중꺾마|중요한건꺾이지않는마음", "'중요한 건 꺾이지 않는 마음'을 줄인 말이에요. 롤드컵에서 유명해졌죠.", "중꺾마! 열 번 놓쳐도 열한 번째에 뽑으면 되죠."],
	["알잘딱깔센", "'알아서 잘 딱 깔끔하고 센스 있게'를 줄인 말이에요.", "알잘딱깔센, 제 근무 신조예요."],
	["갓생", "부지런하고 알차게 사는 하루를 말해요.", "오늘 갓생 사셨어요? 저는 순찰 세 바퀴 돌았어요."],
	["킹받", "엄청 약 오른다는 말이에요. '킹'이 붙어서 더 세진 거죠.", "아 그거 진짜 킹받죠. 집게가 인형 코앞에서 미끄러질 때처럼요."],
	["오히려좋아", "안 좋은 일을 오히려 좋게 받아들일 때 하는 말이에요.", "오히려 좋아! 그 마음가짐 최고예요."],
	["가보자고|가자고", "자, 해 보자! 하고 힘낼 때 하는 말이에요.", "가보자고! 오늘 기계 다 털어 봐요."],
	["점메추", "'점심 메뉴 추천'을 줄인 말이에요.", ""],
	["저메추", "'저녁 메뉴 추천'을 줄인 말이에요.", ""],
	["얼죽아", "'얼어 죽어도 아이스 아메리카노'예요. 한겨울에도 아이스만 마시는 사람들이죠.", "저도 얼죽아예요. 상황실이 좀 덥거든요."],
	["뇌절", "같은 농담을 너무 오래 끌어서 재미가 없어지는 거예요.", "앗, 제 농담 뇌절이었어요? 곰 씨한테도 자주 하는 말이에요."],
	["억텐", "억지로 끌어올린 텐션이에요. 반대말은 찐텐!", "지금 제 텐션은 찐텐이에요."],
	["찐텐", "진짜로 신난 텐션이요.", "찐텐 좋죠! 저도 덩달아 신나요."],
	["어쩔티비|저쩔티비", "'어쩌라고'를 장난스럽게 하는 말이에요. 몇 년 전에 엄청 유행했죠.", "어쩔티비 저쩔냉장고~ 이거 아직 쓰는 사람 있었군요."],
	["머선129|머선일이고", "'무슨 일이고'를 재미있게 쓴 말이에요.", "머선129! 무슨 일 있어요?"],
	["도파민", "신나는 걸 할 때 나온다는 뇌 속 물질이요. 요즘은 '재밌다'는 뜻으로도 써요.", "뽑기 성공할 때 도파민 장난 아니죠."],
	["느좋", "'느낌 좋다'를 줄인 말이에요.", "오늘 골목 분위기 느좋이에요."],
	["추구미", "내가 닮고 싶은 모습, 추구하는 분위기를 말해요.", "제 추구미는 늘 침착한 상황실 사람이에요. 아직 멀었지만요."],
	["폼미쳤", "실력이나 상태가 엄청 좋다는 말이에요.", "오늘 폼 미쳤다! 한 판에 뽑으실 것 같은데요?"],
	["실화냐", "이게 진짜냐고 놀랄 때 하는 말이에요.", "실화예요! 저도 처음엔 안 믿겼어요."],
	["ㄹㅇ|레알", "'진짜'라는 뜻이에요.", "ㄹㅇ이에요. 저도 같은 생각!"],
	["ㅇㅈ|인정", "'인정'의 줄임이에요. 맞는 말이라는 뜻이죠.", "인정합니다! 반박 불가."],
	["핑프|핑거프린세스|핑거프린스", "손가락만 있으면 찾을 수 있는 걸 남에게 물어보는 사람을 말해요.", "저는 물어보는 거 환영이에요. 핑프 아니에요!"],
	["스불재", "'스스로 불러온 재앙'의 줄임이에요.", "아… 스불재군요. 그래도 수습하면 돼요."],
	["너t야|티야|t발|t냐", "MBTI에서 T처럼 공감 대신 따지기만 한다고 놀리는 말이에요.", "앗, 저 T 아니에요. 마음 아파요…"],
	["사바사", "'사람 by 사람', 사람마다 다르다는 뜻이에요.", "그건 진짜 사바사죠."],
	["케바케", "'케이스 by 케이스', 경우마다 다르다는 말이에요.", "케바케예요. 기계마다 집게 힘도 다르거든요."],
	["존맛|jmt|존맛탱", "엄청 맛있다는 말이에요.", "JMT 하면 포장마차 오뎅이죠!"],
	["tmi", "'너무 많은 정보'예요. 안 물어본 이야기까지 할 때 쓰죠.", "TMI 하나: 저 오늘 양말 짝짝이로 신었어요."],
	["국룰", "'국민 룰', 다들 당연히 그렇게 하는 거예요.", "뽑기 전에 옆유리 한 번 보기, 국룰이죠."],
	["소확행", "'작지만 확실한 행복'이에요.", "제 소확행은 근무 끝나고 먹는 컵라면이에요."],
	["꾸안꾸", "'꾸민 듯 안 꾸민 듯'한 자연스러운 멋이에요.", "오늘 꾸안꾸 느낌 좋은데요?"],
	["인싸", "무리에 잘 어울리는 사람이요. 반대는 아싸!", "같이 놀기 방 만들면 바로 인싸예요."],
	["아싸", "혼자가 편한 사람을 말해요. 요즘은 자랑처럼 쓰기도 해요.", "혼자 놀기도 충분히 재밌어요. 아싸 만세!"],
	["갑분싸", "'갑자기 분위기 싸해짐'이에요.", "어… 지금 살짝 갑분싸였나요? 하하."],
	["만반잘부", "'만나서 반가워 잘 부탁해'의 줄임이에요.", "만반잘부! 저도 잘 부탁해요."],
	["별다줄", "'별걸 다 줄인다'는 말이에요.", "별다줄이죠. 그래도 편하잖아요."],
	["할많하않", "'할 말은 많지만 하지 않겠다'예요.", "할많하않… 무슨 일인지 궁금하네요."],
	["반모", "'반말 모드'예요. 서로 말 놓자는 거죠.", "저는 근무 중이라 존댓말로 할게요. 대신 마음은 반모!"],
	["이븐하게", "요리 경연 프로그램에서 유명해진 말이에요. 고르게 잘 익었다는 뜻이죠.", "오뎅도 이븐하게 익혀야 맛있어요."],
	["킹정", "'완전 인정'이라는 말이에요.", "킹정! 백 번 맞는 말이에요."],
	["띵작", "'명작'을 글자 모양 비슷하게 바꾼 말이에요.", "골목 뽑기방은 띵작이죠. 하하."],
	["댕댕이", "'멍멍이'를 글자 모양 비슷하게 바꾼 말이에요. 강아지요!", "우리 가게 강아지 씨도 댕댕이예요."],
	["ㅇㄱㄹㅇ", "'이거 레알'의 줄임이에요.", "ㅇㄱㄹㅇ 반박 불가!"],
	["ㄱㅇㄷ", "'개이득', 크게 이득 봤다는 말이에요.", "바닥에서 금색 코인 주우면 ㄱㅇㄷ죠!"],
	["mz", "요즘 젊은 세대를 묶어 부르는 말이에요.", "병아리 씨가 우리 가게 MZ 담당이에요."],
	["탕후루", "과일에 설탕 시럽을 굳혀 바삭하게 만든 간식이에요. 한때 정말 유행했죠.", "탕후루 먹고 나면 꼭 이 닦기!"],
	["마라탕", "얼얼하고 매운 국물에 좋아하는 재료를 골라 넣는 요리예요.", "마라탕은 꼭 꿔바로우랑 먹어야죠."],
	["두바이초콜릿|두바이쫀득|두쫀쿠", "피스타치오 크림과 바삭한 면을 넣은 초콜릿 디저트예요. 줄 서서 사 먹었죠.", "두바이 디저트 저도 먹어 봤는데 바삭바삭 신기했어요."],
	["요아정", "요거트 아이스크림에 토핑을 잔뜩 올려 먹는 거예요.", "요아정에는 벌집꿀 토핑이 국룰이래요."],
	["밤티라미수", "밤을 넣은 티라미수예요. 요리 경연 프로그램에 나와서 유명해졌어요.", "밤티라미수 한 번 먹어 보고 싶어요."],
	["아파트아파트|아파트노래|apt", "로제가 부른 노래 'APT.'요. 한국 술자리 놀이에서 나온 노래죠.", "아파트, 아파트~ 그 노래 들으면 몸이 먼저 움직여요."],
	["골든|케데헌|케이팝데몬헌터스", "'케이팝 데몬 헌터스'는 케이팝 아이돌이 악귀를 물리치는 애니메이션이에요. 노래 '골든'도 엄청 유명해졌죠.", "케데헌 노래는 상황실에서도 다 따라 불러요."],
	["흑백요리사", "요리사들이 흑과 백으로 나뉘어 겨루는 요리 경연 프로그램이에요.", "그거 보고 나서 다들 요리 말투가 바뀌었어요. 이븐하게!"],
	["오징어게임", "목숨을 건 어린 시절 놀이를 다룬 드라마예요. 전 세계에서 유명해졌죠.", "무궁화 꽃이 피었습니다는 우리 가게에서는 금지예요. 하하."],
	["mbti", "성격을 네 글자로 나누는 검사예요. 예를 들어 ENFP, ISTJ처럼요.", ""],
	["숏폼|쇼츠|릴스|틱톡", "1분 안쪽의 짧은 영상이요. 한 번 보면 멈출 수가 없죠.", "숏폼 보다 보면 한 시간이 순삭이에요."],
	["챌린지", "같은 춤이나 동작을 따라 해서 올리는 놀이예요.", "펀치 기계 챌린지 해 볼래요? 2층에 있어요."],
	["순삭", "'순식간에 삭제', 시간이 훅 지나갔다는 말이에요.", "뽑기 하다 보면 시간 순삭이죠."],
	["존버", "끝까지 버틴다는 말이에요.", "존버는 승리한다! 행운 램프가 다 켜질 때까지요."],
	["플렉스|flex", "돈을 시원하게 쓰며 자랑하는 거예요.", "코인 열 개 한 번에 넣으면 플렉스죠."],
	["주접", "좋아하는 마음을 과하게 표현하는 거예요. 요즘은 칭찬처럼 써요.", "주접 환영이에요! 제 칭찬도 해 주세요. 하하."],
	["디토", "'나도 마찬가지'라는 뜻이에요. 같은 제목의 노래도 있죠.", "디토! 저도 같은 생각이에요."],
	["하이퍼리얼리즘", "너무 현실 같아서 웃긴 장면을 말해요.", "그거 완전 하이퍼리얼리즘이네요. 하하."],
	["육각형", "모든 능력이 고르게 좋은 사람을 말해요.", "토끼 씨가 우리 가게 육각형 운영진이에요."],
	["럭키", "운이 좋다는 말이에요.", "럭키! 오늘 운이 좋은 날인가 봐요."],
]

## 끝말잇기 낱말
const WORDS := "가방 가위 가로등 가지 각도 간식 감자 강물 강아지 개구리 거북이 거울 건물 겨울 계단 고구마 고래 고무줄 고양이 공책 과자 구름 국수 귤 그네 그림 기차 김밥 까치 꽃게 꿀벌 나무 나비 낙엽 낙타 날개 냄비 노래 노을 놀이터 누나 눈사람 다람쥐 다리미 단추 달걀 달팽이 당근 대나무 도넛 도토리 돌고래 동전 두부 딸기 떡볶이 라면 라디오 레몬 로봇 리본 마늘 마술 만두 망치 매미 머리띠 메아리 모자 목도리 무지개 문어 물감 미끄럼틀 바나나 바다 바람 바지 반지 발가락 방석 배추 버스 별빛 보름달 봄비 부채 분수 비누 비행기 빗자루 빵집 사과 사다리 사자 산책 상자 새우 생선 선물 설탕 소풍 손수건 수박 숟가락 시계 신발 썰매 아기 악어 안경 앵무새 야구 양말 양파 어묵 얼음 엄마 여우 연필 염소 오리 오이 우산 우유 원숭이 유리 은행 의자 이불 이슬 인형 자전거 잠자리 장갑 전화 젓가락 조개 주머니 지갑 지구 지우개 지하철 참외 창문 책상 천둥 초콜릿 치약 치즈 칠판 카메라 컵라면 코끼리 콩나물 크레파스 타조 탁구 태양 토끼 토마토 튤립 파도 팽이 펭귄 포도 풍선 피아노 하늘 하마 학교 할머니 해바라기 햄버거 호두 호랑이 호박 홍시 화분 후추 휴지 흰머리 가을 감기 거미 고등어 곰돌이 공원 구두 그릇 기린 김치 나팔 낚시 너구리 노트 눈썹 다람쥐 도서관 돼지 라벤더 마당 머리카락 모래 무 문방구 미역 바구니 반딧불 밤송이 배꼽 버섯 벌레 병아리 보물 부엉이 빨래 사슴 상추 생일 소나무 송편 수건 순두부 스케이트 시금치 쌀국수 씨앗 아이스크림 앞치마 약국 양초 어린이 엽서 오징어 옥수수 요리사 우체국 운동장 유령 이야기 일기장 자두 장미 저금통 접시 제비 종이 주전자 지렁이 짜장면 참새 청소기 체리 축구 침대 캥거루 코트 콩 키위 타자기 탬버린 털모자 통조림 트럼펫 파인애플 팥빙수 편지 풀잎 피자 하모니카 한복 해적 허수아비 호떡 화가 황소 회오리 흙 가래떡 거품 고추 공룡 귀마개 기러기 나침반 냉장고 녹차 눈송이 단풍 도깨비 동굴 등대 라이터 레고 링 마녀 막대기 맷돌 목걸이 물고기 미술관 바위 밤하늘 버터 베개 보자기 부츠 비둘기 사탕 새싹 소금 손톱 수영장 스웨터 시소 쓰레기 아파트 안개 야자수 어항 여름 열쇠 오렌지 왕관 우주 유치원 이빨 잉크 자석 장난감 전구 정원 주스 지붕 짐 철새 초밥 치마 카레 커튼 코코아 쿠키 태권도 토스트 트럭 팝콘 페인트 포크 프라이팬 하품 할아버지 햇살 호수 화장지 휘파람 리듬 리코더 라일락 루비 레인코트 로켓 룰렛 르네상스 녹음기 노루 뉴스 늑대 이름 요요 유자 여행 예술 양치 연못 영화 육상 윤슬 율무 입술 일요일 실내화 사막 선풍기 손뼉 수레 술래 실 잎사귀 크리스마스 스키 키보드 보드게임 임금님 님프"
## 두음법칙: 이 글자로 끝나면 이 글자로도 시작할 수 있다
const DUEUM := {"라": "나", "래": "내", "로": "노", "뢰": "뇌", "루": "누", "르": "느", "랴": "야", "려": "여", "례": "예", "료": "요", "류": "유", "리": "이",
	"락": "낙", "란": "난", "람": "남", "랑": "낭", "략": "약", "량": "양", "력": "역", "련": "연", "렬": "열", "령": "영", "록": "녹", "론": "논", "롱": "농", "룡": "용",
	"륙": "육", "륜": "윤", "률": "율", "륭": "융", "름": "늠", "릉": "능", "린": "인", "림": "임", "립": "입", "녀": "여", "뇨": "요", "뉴": "유", "니": "이", "녕": "영", "년": "연", "념": "염"}
## 넌센스 퀴즈 [물음, 맞는 말 (낱말들), 풀이]
const QUIZ := [
	["곰을 뒤집으면 뭐가 될까요?", "문", "'곰'을 거꾸로 뒤집으면 '문'이에요. 곰 씨한테는 비밀이에요!"],
	["세상에서 가장 뜨거운 과일은?", "천도복숭아|천도", "천 도나 되는 천도복숭아예요."],
	["왕이 넘어지면?", "킹콩", "킹이 콩! 킹콩이에요."],
	["소가 웃으면?", "우하하", "소는 '우'니까 우하하!"],
	["오리가 얼면?", "언덕", "언 덕(duck), 언덕이에요."],
	["자동차를 톡 치면?", "카톡", "카(car)를 톡, 카톡!"],
	["아몬드가 죽으면?", "다이아몬드", "다이(die) 아몬드예요."],
	["물고기 중에 학교를 제일 오래 다닌 물고기는?", "고등어", "고등학교의 고등어예요."],
	["세상에서 가장 쉬운 숫자는?", "십구만|190000|19만", "십구만, '쉽구만'이에요."],
	["딸기가 직장을 잃으면?", "딸기시럽|시럽", "딸기 실업, 딸기시럽이에요."],
	["깨가 죽으면?", "주근깨", "죽은 깨, 주근깨예요."],
	["미소의 반대말은?", "당기소|당기시오", "밀소의 반대, 당기소예요."],
	["바나나가 웃으면?", "바나나킥", "바나나가 킥킥, 바나나킥!"],
	["세상에서 제일 지루한 중학교는?", "로딩중", "로딩중이에요. 기다리다 지쳐요."],
	["세상에서 가장 무서운 비는?", "사이비", "사이비예요. 조심하세요!"],
	["왕이 궁에 가기 싫을 때 하는 말은?", "궁시렁", "궁시렁궁시렁이에요."],
	["개가 사람을 가르치면?", "개인지도|개인교습", "개인지도예요."],
	["모든 사람을 일으켜 세우는 숫자는?", "다섯|5", "다 섯! 다섯이에요."],
	["화장실에서 방금 나온 사람은?", "일본사람|일본인", "일 본 사람이에요. 하하."],
	["인형뽑기 집게가 제일 좋아하는 노래는?", "잡아|잡아라|꽉", "정답은 없어요. 제가 지어낸 거예요. '잡아 잡아~' 하하!"],
]
## 밸런스 게임 [1, 2]
const BALANCE := [["평생 떡볶이만 먹기", "평생 라면만 먹기"], ["여름에 패딩 입기", "겨울에 반팔 입기"], ["말하는 고양이랑 살기", "하늘 나는 강아지랑 살기"],
	["코인 100개 지금 받기", "매일 코인 5개씩 평생 받기"], ["인형 뽑기 백발백중", "어떤 인형이든 한 번에 알아보기"], ["시간 멈추기", "순간 이동"],
	["답장 1초 만에 오는 친구", "만나면 엄청 웃긴 친구"], ["평생 아침형 인간", "평생 저녁형 인간"], ["엄청 큰 곰 인형 하나", "작은 인형 백 개"],
	["노래 엄청 잘하기", "춤 엄청 잘추기"], ["비 오는 날 집콕", "눈 오는 날 산책"], ["민트초코 평생 금지", "파인애플 피자 평생 금지"],
	["10년 전으로 가기", "10년 뒤로 가기"], ["생각이 다 들리는 능력", "미래가 1분 보이는 능력"], ["매일 같은 옷 입기", "매일 같은 음식 먹기"]]
## 메뉴 추천 [이름, 한마디]
const MENU := [["떡볶이", "국물에 김말이 푹 찍어서요."], ["김치찌개", "추운 날엔 이게 최고예요."], ["돈가스", "바삭한 거 씹으면 기분이 좋아져요."], ["짜장면", "이사 안 해도 맛있잖아요."],
	["마라탕", "얼얼한 게 당기는 날 있죠."], ["국밥", "든든한 게 최고예요."], ["초밥", "가끔은 기분 내야죠."], ["치킨", "말이 필요 없죠."], ["피자", "친구랑 나눠 먹기 딱이에요."],
	["비빔밥", "채소도 먹어야죠."], ["냉면", "시원하게 한 그릇!"], ["칼국수", "따끈한 국물이 생각날 때요."], ["햄버거", "빠르고 맛있게요."], ["쌀국수", "깔끔하게 먹고 싶을 때요."],
	["김밥", "한 줄이면 간편하죠."], ["카레", "집밥 느낌 나잖아요."], ["제육볶음", "밥도둑이에요."], ["순두부찌개", "부드럽고 뜨끈해요."], ["라면", "물 끓이는 동안 설레죠."],
	["포장마차 오뎅", "가게 앞이라 금방이에요. 국물은 무한이고요!"], ["슈퍼 삼각김밥", "골목 슈퍼에 참치마요 있어요."], ["샌드위치", "가볍게 먹기 좋아요."], ["부대찌개", "라면 사리는 필수!"], ["오므라이스", "케첩으로 그림 그려 먹어요."]]
## 남은 날: [낱말, 월, 일, 이름]
const DAYS := [["크리스마스|성탄절", 12, 25, "크리스마스"], ["새해|신정|설날아닌|1월1일", 1, 1, "새해"], ["발렌타인|밸런타인", 2, 14, "밸런타인데이"], ["화이트데이", 3, 14, "화이트데이"],
	["삼일절|31절", 3, 1, "삼일절"], ["어린이날", 5, 5, "어린이날"], ["어버이날", 5, 8, "어버이날"], ["스승의날", 5, 15, "스승의 날"], ["현충일", 6, 6, "현충일"], ["광복절", 8, 15, "광복절"],
	["개천절", 10, 3, "개천절"], ["한글날", 10, 9, "한글날"], ["할로윈|핼러윈", 10, 31, "핼러윈"], ["빼빼로데이", 11, 11, "빼빼로데이"], ["만우절", 4, 1, "만우절"]]

var cr: Crew
var main: Node
## 운영진마다 하던 놀이와 되물음: k -> {g, t, ...}
var _g := {}
## 알게 된 것 (이번 판 동안만): name, bday, mbti, said
var know := {}
var _cache := {}
var _busy := false
var _http: HTTPRequest
var _trend: Array = []
var _trend_t := -9999.0
var _rng := RandomNumberGenerator.new()


func _init(crew: Crew) -> void:
	cr = crew
	main = crew.main if crew != null else null
	_rng.randomize()


static func _has(s: String, p: String) -> bool:
	return Chat._rx(p).search(s) != null


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


static func _josa(w: String, a: String, b: String) -> String:
	var c := w.unicode_at(w.length() - 1) if w != "" else 0
	return w + (a if c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0 else b)


## k와 놀이를 하는 중인지 (무전에서는 놀이 대답을 게임 안의 일보다 먼저 본다)
func playing(k: int) -> bool:
	return _g.has(k) and str(_g[k].g) != "" and _now() - float(_g[k].t) < KEEP


## 시키는 말 (비켜 · 따라와 · 돌아가)로 읽으면 안 되는 말인지: 놀이 중이거나, 요즘 말이거나, 놀이를 하자는 말
func claims(k: int, text: String) -> bool:
	if playing(k):
		return true
	var s := Words._flat(text)
	if _has(s, "끝말|가위바위보|숫자맞|업다운|넌센스|난센스|퀴즈|밸런스게임|밸게|놀자|놀아줘"):
		return true
	for e: Array in SLANG:
		if _has(s, str(e[0])):
			return true
	return false


## 운영진마다 말버릇을 조금 묻힌다 (늘 그러지는 않는다)
func voice(k: int, t: String, via := "chat") -> String:
	if k < 0 or k >= STYLE.size() or t == "" or _rng.randf() > 0.4:
		return t
	var st: Array = STYLE[k]
	var pre := str((st[0] as Array)[_rng.randi() % (st[0] as Array).size()])
	var post := str((st[1] as Array)[_rng.randi() % (st[1] as Array).size()])
	if pre != "" and not _has(t, "^(앗|헉|오|음|흠|어|와|딩동|땡|정답|네|그럼|저도|좋아요|럭키|가보자|중꺾마|후후|헤헤|ㅋ)"):
		t = pre + t
	if post != "" and t.ends_with(".") and via != "tel":
		t += post
	if bool(st[2]) and t.ends_with("요.") and _rng.randf() < 0.6:
		t = t.trim_suffix(".") + "!"
	return t


## 부르는 이름: 개발자는 "개발자님", 이름을 알면 "OO님"
func sir() -> String:
	if Save.is_dev():
		return "개발자님"
	var you := str(cr.more().you) if cr != null else ""
	return (you + "님") if you != "" else ""


# --- 대답 -----------------------------------------------------------------------------------------------

## k가 text에 할 말 (먼저 볼 것과 나중에 볼 것을 한 번에). 바로 할 말이 없으면 "".
## 찾아보는 동안에는 "찾아볼게요" 같은 말을 돌려주고, 찾은 것은 tell로 나중에 전한다. via: chat · radio · tel · guest
func reply(k: int, text: String, via: String, tell: Callable) -> String:
	var r := first(k, text, via)
	return r if r != "" else late(k, text, via, tell)


## 게임 안의 일보다 먼저 볼 것: 하던 놀이, 개발자, 놀이 시작, 계산, 남은 날, 메뉴, 운세, MBTI
func first(k: int, text: String, via: String) -> String:
	var w := Words.read(text)
	if str(w[1]) == "?" or Chat.bad(text) != "":
		return ""
	var s: String = str(w[0]).to_lower()
	var raw := text.strip_edges()
	var r := ""
	if _g.has(k) and _now() - float(_g[k].t) < KEEP:
		r = _game_turn(k, s, raw)
		if r != "":
			return voice(k, r, via)
	else:
		_g.erase(k)
	var fs: Array = [_start_game.bind(k, s), _math.bind(s, raw)]
	if via != "guest":
		fs = [_alarm.bind(s), _dev.bind(k, s)] + fs + [_days.bind(s), _menu.bind(k, s), _fortune.bind(k, s), _mbti.bind(k, s)]
	for f: Callable in fs:
		r = str(f.call())
		if r != "":
			return voice(k, r, via)
	return ""


## 게임 안의 이야기로 대답이 안 될 때: 요즘 말, 마음, 요즘 화제, 찾아보기
func late(k: int, text: String, via: String, tell: Callable) -> String:
	var w := Words.read(text)
	if str(w[1]) == "?" or Chat.bad(text) != "":
		return ""
	var s: String = str(w[0]).to_lower()
	var raw := text.strip_edges()
	var asks := Chat.asks(text) or _has(s, "알려|가르쳐|말해줘|궁금|설명")
	var r := _slang(s, asks)
	if r == "":
		r = _small(k, s, raw, asks, via == "guest")
	if r != "" or via == "guest":
		return voice(k, r, via)
	# 요즘 화제
	if _has(s, "요즘.{0,4}(유행|화제|핫|뜨는|인기|이슈)|뭐가유행|무슨유행|유행이뭐|유행하는|화제인|핫한거|핫한게|트렌드|실검|실시간검색|많이찾|뭐가핫") and not _has(s, "노래|음식|옷|춤"):
		return _trending(k, tell)
	# 모르는 것: 찾아본다
	var q := term(raw, s)
	if q != "":
		return _look(k, q, tell, via)
	return ""


## 물음에서 찾아볼 낱말 ("고흐가 누구야" → "고흐"). 없으면 "".
static func term(raw: String, s: String) -> String:
	var t := raw.strip_edges().trim_suffix("?").trim_suffix("?").trim_suffix("!").trim_suffix(".").strip_edges()
	var pats := [
		"^(.+?)(?:이|가|은|는|란|이란|라는 ?게|라는 ?건|라는 ?거|가 ?뭔지|이 ?뭔지)? ?(?:뭐야|뭐예요|뭐에요|뭔가요|뭐임|뭐지|뭘까|뭔데|뭐냐|무엇인가요|무엇이에요|뭐니)$",
		"^(.+?)(?:이|가|은|는)? ?(?:누구야|누구예요|누구에요|누구임|누구지|누군가요|누구냐|누구니|누군데)$",
		"^(.+?)(?:을|를)? ?(?:알아|아세요|알아요|아니|알고 ?있어|알고 ?있어요|들어 ?봤어|들어 ?봤어요)$",
		"^(.+?)(?:에 ?대해|에 ?대해서|이야기|얘기)(?:서)? ?(?:알려 ?줘|알려 ?주세요|해 ?줘|해 ?주세요|좀 ?해 ?줘|설명해 ?줘|설명해 ?주세요)$",
		"^(.+?)(?:이|가)? ?(?:어떤 ?거야|어떤 ?거예요|어떤 ?사람이야|어떤 ?사람이에요|뭐 ?하는 ?사람이야|뭐 ?하는 ?거야)$",
		"^(.+?)(?:을|를)? ?(?:알려 ?줘|알려 ?주세요|설명해 ?줘|설명해 ?주세요)$",
		"^(?:what ?is|who ?is|what's|who's) (.+)$",
	]
	for p: String in pats:
		var m := Chat._rx(p).search(t)
		if m == null:
			continue
		var x := m.get_string(1).strip_edges()
		for tail in ["에 대해서", "에 대해", "이라는", "라는", "이란", "란"]:
			x = x.trim_suffix(tail).strip_edges()
		x = x.trim_prefix("혹시 ").trim_prefix("그럼 ").trim_prefix("근데 ").trim_prefix("너 ").trim_prefix("너는 ").strip_edges()
		if x.length() < 1 or x.length() > 24 or _has(Words._flat(x), NOT_LOOK) or Chat.bad(x) != "":
			return ""
		if _has(x, "[ㄱ-ㅎㅏ-ㅣ]") or _has(x, "^(오늘|지금|내일|여기|이거|그거|저거|거기|이건|그건)"):
			return ""
		return x
	return ""


## 1.26.2: EPS실 · 분전반 · 소방 · 비상벨 같은 게임 안의 이상 (물으면 대답, 끄라면 원격으로)
func _alarm(s: String) -> String:
	if _al == null:
		# 무전과 같은 목록 (방금 알린 것을 "해 줘"로 이어서 처리)
		_al = main.comms.alarms() if main.get("comms") != null else Alarms.new(main)
	return str(_al.call("answer", s))


# --- 개발자 -----------------------------------------------------------------------------------------------

func _dev(k: int, s: String) -> String:
	if not Save.is_dev():
		return ""
	if _has(s, "^(안녕|하이|ㅎㅇ|반가|좋은(아침|저녁|밤)|왔어|나왔)"):
		return Chat.pick("dev_hi", ["개발자님 오셨어요? 오늘은 뭐 고치러 오셨어요?", "개발자님! 마침 보고드릴 게 있었어요.", "어, 개발자님이다! 다들 개발자님 오셨대요!"]) + " " + report()
	if _has(s, "보고해|보고좀|보고할|상황어때|상황은|현황|이상있|이상없|별일없|별일있|가게어때|가게는|문제있|문제없|고장난|오늘어때"):
		return report()
	if _has(s, "다음업데이트|다음버전|뭐만들|뭐넣|추가해줄|넣어줄|만들어줄|원하는거|바라는거|소원"):
		var wish: Array = ["상황실 커피 머신이요. 진짜 작동하는 걸로요.", "창고에 의자 하나만 더요. 서서 정리하면 허리가 아파요.", "포장마차에 붕어빵 틀이요! 겨울엔 그게 최고예요.",
			"2층 쉼터에 담요 몇 장이요. 손님들이 춥대요.", "화장실 거울 옆에 작은 화분이요.", "옥상이요. 별 보러 가고 싶어요.", "지하에 작은 탁구대요. 쉬는 시간에 치게요.", "골목에 벤치 하나 더요.", "제 이름표요. 반짝이는 걸로요.", "그냥 지금처럼만 해 주세요. 충분히 좋아요."]
		return "제가 바라는 건… " + wish[k % wish.size()]
	if _has(s, "고생|수고|고마|감사"):
		return Chat.pick("dev_thx", ["저희야말로요. 이 골목 만들어 주셔서 고마워요.", "개발자님이 더 고생하시죠. 오늘은 일찍 쉬세요.", "에이, 저희 일인걸요. 개발자님 덕분에 일할 맛 나요."])
	return ""


## 개발자가 이 사람과 대화 칸을 처음 열 때 하는 말 (그 뒤로는 "")
var _dev_met := {}
func dev_hello(k: int) -> String:
	if _dev_met.has(k):
		return ""
	_dev_met[k] = true
	var hi: Array = [["개발자님, 오셨어요? 가게는 오늘도 잘 돌아가고 있어요.", "개발자님! 마침 보고드릴 게 있었어요."], ["개발자님, 안녕하세요. 필요한 거 있으면 말씀만 하세요."],
		["개발자님. 점검 결과부터 말씀드릴게요."], ["아, 개발자님. 오늘은 뭘 고치러 오셨어요?"], ["개발자님이다! 오늘 뭐 새로 만들어요?"], ["개발자님, 지하 창고는 오늘도 정리 끝났어요."],
		["음… 개발자님 오셨어요? 천천히 둘러보세요."], ["개발자님! 포장마차 오뎅 하나 드릴까요? 꿀꿀."], ["헉, 개발자님! 저 막내 병아리예요. 잘 부탁드려요!"]]
	var l: Array = hi[clampi(k, 0, hi.size() - 1)]
	return str(l[_rng.randi() % l.size()]) + " " + report()


## 지금 가게의 상태를 짧게 (개발자에게)
func report() -> String:
	var bits: Array = []
	var ms: Array = main.machines
	var off := ms.filter(func(m: Machine) -> bool: return m.off).size()
	bits.append("기계 %d대 중 %s" % [ms.size(), "모두 돌아가요" if off == 0 else "%d대가 멈춰 있어요" % off])
	var g: Array = cr.guests_now()
	bits.append("손님 %d명" % g.size())
	var fl: Floors = main.floors
	# 1.26.2: 상황실이 아는 이상 모두 (EPS실 · 분전반 · 소방 · 비상벨 …)
	if _al == null:
		# 무전과 같은 목록 (방금 알린 것을 "해 줘"로 이어서 처리)
		_al = main.comms.alarms() if main.get("comms") != null else Alarms.new(main)
	for a: Dictionary in _al.call("now"):
		if str(a.id) != "mach":
			bits.append("%s %s" % [a.place, a.what])
	bits.append("골목 날씨 %s" % Wx.title(fl.weather))
	return "오늘 보고: " + ", ".join(bits) + "."


# --- 놀이 --------------------------------------------------------------------------------------------------

func _start_game(k: int, s: String) -> String:
	if _has(s, "끝말잇기|끝말이기|끝말잇|끝말"):
		var first: String = (WORDS.split(" ", false) as PackedStringArray)[_rng.randi() % 40]
		_g[k] = {"g": "word", "t": _now(), "used": {first: true}, "last": first, "n": 0}
		return "좋아요, 끝말잇기! 제가 먼저 할게요. '%s'! %s 자로 시작하는 말을 해 주세요." % [first, first.right(1)]
	if _has(s, "가위바위보|가위 바위 보|묵찌빠|rps"):
		_g[k] = {"g": "rps", "t": _now(), "win": 0, "lose": 0}
		return "가위바위보 좋아요! 가위, 바위, 보 중에 하나 내세요. 하나, 둘, 셋!"
	if _has(s, "숫자맞히기|숫자맞추기|숫자게임|업다운|업앤다운|updown"):
		_g[k] = {"g": "num", "t": _now(), "n": _rng.randi_range(1, 100), "tries": 0}
		return "1부터 100 사이에서 숫자 하나 생각했어요. 맞혀 보세요! 제가 업, 다운 알려 드릴게요."
	if _has(s, "넌센스|난센스|퀴즈|수수께끼|문제내|문제하나|문제줘"):
		var i := _rng.randi() % QUIZ.size()
		_g[k] = {"g": "quiz", "t": _now(), "i": i, "tries": 0}
		return "넌센스 퀴즈! " + str(QUIZ[i][0])
	if _has(s, "밸런스게임|벨런스게임|밸게|둘중하나|둘중에하나|뭐가나아|양자택일"):
		var i := _rng.randi() % BALANCE.size()
		_g[k] = {"g": "bal", "t": _now(), "i": i}
		return "밸런스 게임! %s 대 %s. 둘 중에 고르세요!" % [BALANCE[i][0], BALANCE[i][1]]
	if _has(s, "놀자|놀아줘|놀아주|심심해|심심하|뭐하고놀|게임하자|게임할래|놀이하자"):
		return Chat.pick("play", ["좋아요! 끝말잇기, 가위바위보, 숫자 맞히기, 넌센스 퀴즈, 밸런스 게임 중에 뭐 할래요?", "심심할 땐 놀아야죠. 끝말잇기 할래요, 넌센스 퀴즈 할래요? 밸런스 게임도 있어요."])
	return ""


func _game_turn(k: int, s: String, raw: String) -> String:
	var G: Dictionary = _g[k]
	G.t = _now()
	if _has(s, "^(그만|됐어|안해|끝|항복|졌다|졌어|포기|그만할래|그만하자)"):
		var g0 := str(G.g)
		_g.erase(k)
		if g0 == "word":
			return "제가 이겼다! 하하, 재밌었어요. 다음에 또 해요."
		if g0 == "num":
			return "정답은 %d였어요! 다음엔 꼭 맞혀 보세요." % int(G.n)
		if g0 == "quiz":
			return "정답은 '%s'! %s" % [str(QUIZ[G.i][1]).get_slice("|", 0), str(QUIZ[G.i][2])]
		return "네, 그만할게요. 재밌었어요!"
	match str(G.g):
		"word":
			return _word_turn(k, G, raw)
		"rps":
			var me := -1
			for i in 3:
				if _has(s, ["가위|찌|✌", "바위|주먹|묵", "^보$|^보자기|보!|빠|^보요|^보야|손바닥"][i]):
					me = i
					break
			if me < 0:
				return ""
			var you := _rng.randi() % 3
			var nm := ["가위", "바위", "보"]
			if me == you:
				return "%s! 비겼어요. 한 번 더!" % nm[you]
			if (me - you + 3) % 3 == 1:
				G.win = int(G.win) + 1
				return "저는 %s… 졌다! %d승 %d패예요. 한 판 더 할래요?" % [nm[you], int(G.lose), int(G.win)]
			G.lose = int(G.lose) + 1
			return "저는 %s! 제가 이겼어요. %d승 %d패. 다시 내세요!" % [nm[you], int(G.lose), int(G.win)]
		"num":
			var m := Chat._rx("\\d+").search(s)
			if m == null:
				return ""
			var v := int(m.get_string())
			G.tries = int(G.tries) + 1
			if v == int(G.n):
				_g.erase(k)
				return "정답! %d번 만에 맞히셨어요. %s" % [int(G.tries), "천재 아니에요?" if int(G.tries) <= 5 else "대단해요!"]
			return ("%d보다 커요. 업!" if v < int(G.n) else "%d보다 작아요. 다운!") % v
		"quiz":
			var q: Array = QUIZ[G.i]
			if _has(s, str(q[1])):
				_g.erase(k)
				return "딩동댕! 정답이에요. %s" % str(q[2])
			if _has(s, "모르|몰라|정답|힌트|알려|뭔데"):
				if _has(s, "힌트") and int(G.tries) < 1:
					G.tries = 1
					return "힌트! 정답은 %d글자예요." % str(q[1]).get_slice("|", 0).length()
				_g.erase(k)
				return "정답은 '%s'! %s 한 문제 더 할래요?" % [str(q[1]).get_slice("|", 0), str(q[2])]
			G.tries = int(G.tries) + 1
			return "땡! 다시 생각해 보세요." if int(G.tries) < 3 else "아쉬워요! '힌트'라고 하거나 '정답'이라고 하면 알려 드릴게요."
		"bal":
			var b: Array = BALANCE[G.i]
			var pick := -1
			if _has(s, "^(1|일|첫|앞|왼)") or _has(s, Words._flat(str(b[0])).left(3)):
				pick = 0
			elif _has(s, "^(2|이번|두|뒤|오른)") or _has(s, Words._flat(str(b[1])).left(3)):
				pick = 1
			if pick < 0:
				return ""
			_g.erase(k)
			var mine := (k + int(G.i)) % 2
			return ("오, 저도 '%s'요! 우리 잘 맞네요." % b[mine]) if mine == pick else ("저는 '%s' 골랐어요. 의견이 갈렸네요. 하하." % b[mine])
	return ""


func _word_turn(k: int, G: Dictionary, raw: String) -> String:
	var wd := Words._flat(raw).trim_suffix("요").trim_suffix("!")
	if not _has(wd, "^[가-힣]{2,6}$"):
		return ""
	var last := str(G.last).right(1)
	var ok := [last]
	if DUEUM.has(last):
		ok.append(DUEUM[last])
	if not (wd.left(1) in ok):
		return "앗, '%s' 자로 시작해야 해요! 다시 해 보세요." % "' 이나 '".join(ok)
	if (G.used as Dictionary).has(wd):
		return "'%s'는 벌써 나왔어요! 다른 말로 해 주세요." % wd
	G.used[wd] = true
	G.n = int(G.n) + 1
	var end := wd.right(1)
	var can := [end]
	if DUEUM.has(end):
		can.append(DUEUM[end])
	var pool: Array = []
	for x in WORDS.split(" ", false):
		if x.left(1) in can and not (G.used as Dictionary).has(x):
			pool.append(x)
	if pool.is_empty():
		_g.erase(k)
		return "음… '%s' 자로 시작하는 말이 생각이 안 나요. 제가 졌어요! %d번 이어 갔네요." % [end, int(G.n)]
	var mine: String = pool[_rng.randi() % pool.size()]
	G.used[mine] = true
	G.last = mine
	return "%s! 다음은 '%s' 자예요." % [mine, mine.right(1)]


# --- 계산 · 날 ---------------------------------------------------------------------------------------------

func _math(s: String, raw: String) -> String:
	var t := raw.to_lower().replace("더하기", "+").replace("플러스", "+").replace("빼기", "-").replace("마이너스", "-").replace("곱하기", "*") \
		.replace("나누기", "/").replace("×", "*").replace("÷", "/").replace(",", "")
	t = Chat._rx("(\\d)\\s*x\\s*(\\d)").sub(t, "$1*$2", true)
	var m := Chat._rx("(\\(?-?\\d+(?:\\.\\d+)?\\)?(?:\\s*[-+*/%]\\s*\\(?-?\\d+(?:\\.\\d+)?\\)?)+)").search(t)
	if m == null or not _has(s, "[0-9]"):
		return ""
	var ex := m.get_string(1)
	if ex.length() > 40 or not _has(ex, "^[0-9+\\-*/%(). ]+$") or _has(ex, "^\\d{1,2}-\\d{1,2}$") and not _has(s, "빼기|얼마|계산|=|몇이"):
		return ""  # 3-1 같은 것은 날짜나 번호일 수 있다
	if _has(ex, "/\\s*0(?![.\\d])"):
		return "0으로는 못 나눠요. 수학 선생님이 그러셨어요."
	# 나눗셈이 정수로 잘리지 않게 수를 실수로
	ex = Chat._rx("(?<![\\d.])(\\d+)(?![\\d.])").sub(ex, "$1.0", true)
	var e := Expression.new()
	if e.parse(ex) != OK:
		return ""
	var v: Variant = e.execute()
	if e.has_execute_failed() or not (v is int or v is float):
		return ""
	var f := float(v)
	var out := str(int(f)) if is_equal_approx(f, roundf(f)) and absf(f) < 1e15 else str(snappedf(f, 0.0001))
	return Chat.pick("math", ["%s! 계산기 안 쓰고 했어요.", "음… %s이요.", "정답은 %s예요."]) % _with_commas(out)


static func _with_commas(n: String) -> String:
	if "." in n or n.length() <= 4:
		return n
	var neg := n.begins_with("-")
	var d := n.trim_prefix("-")
	var out := ""
	while d.length() > 3:
		out = "," + d.right(3) + out
		d = d.left(d.length() - 3)
	return ("-" if neg else "") + d + out


func _days(s: String) -> String:
	if not _has(s, "며칠|몇일|디데이|d-day|dday|남았|언제야|언제에요|언제예요|무슨날") :
		return ""
	var now := Time.get_date_dict_from_system()
	var today := Time.get_unix_time_from_datetime_dict({"year": now.year, "month": now.month, "day": now.day})
	if _has(s, "오늘무슨날|오늘은무슨날"):
		for d: Array in DAYS:
			if int(d[1]) == now.month and int(d[2]) == now.day:
				return "오늘은 %s이에요!" % d[3]
		return "오늘은 특별한 날은 아니지만, 골목 뽑기방에 온 날이죠!"
	if _has(s, "생일") and know.has("bday"):
		var b: Array = know.bday
		return _left_to(today, now.year, int(b[0]), int(b[1]), "생일")
	for d: Array in DAYS:
		if _has(s, str(d[0])):
			return _left_to(today, now.year, int(d[1]), int(d[2]), str(d[3]))
	if _has(s, "주말|토요일"):
		var wd := int(now.weekday)
		var left := (6 - wd + 7) % 7
		return "오늘이 토요일이에요!" if left == 0 else "토요일까지 %d일 남았어요." % left
	return ""


func _left_to(today: float, y: int, mo: int, d: int, nm: String) -> String:
	var t := Time.get_unix_time_from_datetime_dict({"year": y, "month": mo, "day": d})
	if t < today:
		t = Time.get_unix_time_from_datetime_dict({"year": y + 1, "month": mo, "day": d})
	var n := roundi((t - today) / 86400.0)
	if n == 0:
		return "오늘이 바로 %s이에요!" % nm
	return "%s까지 %d일 남았어요. %s" % [nm, n, "얼마 안 남았네요!" if n <= 7 else ("곧이에요." if n <= 30 else "")]


# --- 메뉴 · 운세 · MBTI ----------------------------------------------------------------------------------------

func _menu(k: int, s: String) -> String:
	if not _has(s, "점메추|저메추|아메추|야메추|메뉴추천|뭐먹지|뭐먹을까|뭐먹어|먹을거추천|음식추천|점심추천|저녁추천|오늘뭐먹|밥추천"):
		return ""
	var a: Array = MENU[_rng.randi() % MENU.size()]
	var b: Array = MENU[(_rng.randi() % (MENU.size() - 1) + MENU.find(a) + 1) % MENU.size()]
	if k == 7:
		return "%s 어때요? %s 아니면 %s도 좋고요. 꿀꿀." % [a[0], a[1], b[0]]
	return "%s 어때요? %s 아니면 %s도 좋아요." % [a[0], a[1], b[0]]


func _fortune(k: int, s: String) -> String:
	if not _has(s, "운세|오늘의운|오늘운|행운의|럭키아이템|오늘나어때|점쳐|점봐"):
		return ""
	var d := Time.get_date_dict_from_system()
	var who := str(cr.more().you) + str(Save.data.get("nick", ""))
	var h := absi(hash("%d-%d-%d-%s" % [d.year, d.month, d.day, who]))
	var score := 60 + h % 41
	var col: String = ["빨간색", "노란색", "하늘색", "초록색", "보라색", "흰색", "분홍색", "주황색"][h % 8]
	var thing: String = ["오뎅 꼬치", "삼각김밥", "우산", "동전 하나", "곰 인형", "손수건", "초콜릿", "음료수 캔"][(h / 8) % 8]
	var mc := 1 + (h / 64) % maxi(1, (main.machines as Array).size())
	var line: String = ["뭘 해도 술술 풀리는 날이에요.", "생각지 못한 선물이 올지도 몰라요.", "천천히 가면 더 멀리 가는 날이에요.", "오늘은 말 한마디가 행운을 불러요.", "작은 일에 크게 웃게 되는 날이에요.",
		"미뤄 둔 걸 시작하기 딱 좋아요.", "친구에게 먼저 연락해 보세요. 좋은 일이 생겨요.", "오늘은 쉬어 가도 괜찮은 날이에요."][(h / 512) % 8]
	return "오늘의 운세 %d점! %s 행운의 색은 %s, 행운의 물건은 %s. 뽑기는 %d번 기계를 노려 보세요." % [score, line, col, thing, mc]


func _mbti(k: int, s: String) -> String:
	var m := Chat._rx("(?<![a-z])([ei][ns][tf][jp])(?![a-z])").search(s)
	if m != null:
		var t := m.get_string(1).to_upper()
		know["mbti"] = t
		var mine: String = MBTI_OF[k][0] if k < MBTI_OF.size() else ""
		var tail := ""
		if mine == t:
			tail = " 어, 저도 %s예요! 반가워요." % mine
		elif mine != "" and [0, 1, 2, 3].filter(func(i: int) -> bool: return mine[i] == t[i]).size() >= 3:
			tail = " 저는 %s라서 우리 꽤 잘 맞을 것 같아요." % mine
		elif mine != "":
			tail = " 저는 %s예요. 다르니까 오히려 재밌겠네요." % mine
		return "%s시군요! %s%s" % [t, str(MBTI.get(t, "")), tail]
	if _has(s, "mbti|엠비티아이") and k < MBTI_OF.size():
		return "저는 %s예요. %s 그쪽은요?" % [MBTI_OF[k][0], MBTI_OF[k][1]]
	return ""


func _slang(s: String, asks: bool) -> String:
	for e: Array in SLANG:
		if not _has(s, str(e[0])):
			continue
		if str(e[2]) == "" or _has(s, "뜻|무슨말|뭔말|무슨뜻|의미|뭐야|뭐예요|뭐에요|뭔데|뭐임|뭔가요|이란|란뭐|가뭐|이뭐|는뭐|은뭐"):
			return str(e[1])
		if _has(s, "알아|아세요|알아요|들어봤|아니\\?|알고있"):
			return "그럼요! " + str(e[1])
		return str(e[2])
	return ""


## 마음 · 기분 · 짧은 말에 사람처럼 받는다
func _small(k: int, s: String, raw: String, asks: bool, guest: bool) -> String:
	var who := sir()
	# 생일을 알려 줌: "내 생일은 3월 5일"
	var b := Chat._rx("(\\d{1,2})월(\\d{1,2})일").search(s)
	if b != null and _has(s, "생일"):
		know["bday"] = [int(b.get_string(1)), int(b.get_string(2))]
		return "%s월 %s일이요! 기억해 둘게요. 그날 오시면 축하 노래 불러 드릴게요." % [b.get_string(1), b.get_string(2)]
	if _has(s, "^(ㅋ{2,}|ㅎ{2,}|하하|크크|키키|lol)+$"):
		return Chat.pick("lol", ["뭐가 그렇게 웃겨요? 저도 같이 웃어요. 하하.", "웃으시니까 저도 기분 좋아요.", "ㅋㅋ 저도 웃음 터졌어요."])
	if _has(s, "^(ㅠ|ㅜ){2,}$|흑흑|엉엉"):
		return "무슨 일 있어요? 천천히 말해 줘요. 들을게요."
	if _has(s, "^(헐|대박|와|우와|오|헉|에|엥|흠|음)+[!.~]*$"):
		return Chat.pick("wow", ["그쵸? 저도 놀랐어요.", "왜요, 뭐 봤어요?", "헉, 무슨 일이에요?"])
	if _has(s, "사랑해|좋아해|최고야|짱이야|귀여워|귀엽다|멋있어") and not asks:
		return Chat.pick("love", ["헤헤, 부끄럽게… 고마워요!", "저도요! 오늘 근무할 힘이 나네요.", "그런 말 들으면 하루 종일 웃게 돼요."])
	if _has(s, "보고싶었|오랜만|오랫만"):
		return "%s 오랜만이에요! 그동안 잘 지냈어요?" % (who if who != "" else "정말")
	if _has(s, "잘자|굿나잇|자러갈|잘께|잘게"):
		return "%s 좋은 꿈 꾸세요. 골목은 제가 지킬게요." % who if who != "" else "좋은 꿈 꾸세요. 골목은 제가 지킬게요."
	if _has(s, "추워|추운|춥다|춥네"):
		return "오늘 쌀쌀하죠. 포장마차 오뎅 국물 한 컵 드세요. 몸이 금방 녹아요."
	if _has(s, "더워|덥다|덥네|더운"):
		return "덥죠? 슈퍼 냉동고에 아이스크림 있어요. 에어컨도 세게 틀어 드릴까요?"
	if _has(s, "졸려|졸리|피곤해|피곤하|잠와|잠온"):
		return "많이 피곤하시구나. 2층 쉼터 소파에 잠깐 앉았다 가세요."
	if _has(s, "배불러|배부르|잘먹었"):
		return "배부르면 행복하죠. 이제 한 판 하실 힘이 나겠네요!"
	if _has(s, "행복해|기분좋|신나|설레"):
		return Chat.pick("happy", ["좋은 일 있었어요? 저도 듣고 싶어요!", "그 기분 오래 가면 좋겠어요."])
	if _has(s, "외로|혼자야|혼자에요|친구없"):
		return "여기 있으면 혼자 아니에요. 저랑 이야기해요. 같이 놀기에서 친구를 만날 수도 있고요."
	if _has(s, "힘내|화이팅|파이팅"):
		return Chat.pick("fight", ["고마워요! 같이 힘내요!", "파이팅! 오늘도 무사히!"])
	if _has(s, "너는누구|넌누구|너누구|정체가|사람이야|진짜사람|ai야|로봇이야|봇이야"):
		return "저는 이 골목 뽑기방에서 일하는 운영진이에요. 솜으로 만들었지만 마음은 진짜예요."
	if _has(s, "몇살|나이가|나이는"):
		return "비밀이에요. 대신 이 가게에서는 고참이에요!" if not guest else "그건 비밀이에요. 하하."
	if guest:
		return ""
	if _has(s, "재밌는얘기|재미있는얘기|웃긴얘기|웃긴거|농담해|아재개그|드립") :
		var q: Array = QUIZ[_rng.randi() % (QUIZ.size() - 1)]
		return "%s … %s! %s" % [q[0], str(q[1]).get_slice("|", 0), "하하, 썰렁했나요?"]
	if _has(s, "노래추천|노래좀|들을노래|음악추천"):
		return Chat.pick("song", ["요즘은 비 오는 날 듣는 잔잔한 노래가 좋더라고요. 상황실에서는 '아파트' 나오면 다 같이 흥얼거려요.", "신나는 거 좋아하면 케이팝 데몬 헌터스 노래 어때요? 조용한 걸 원하면 피아노 연주곡도 좋아요."])
	if _has(s, "영화추천|드라마추천|볼거추천|뭐볼까|볼만한"):
		return "가볍게 보려면 애니메이션 어때요? 케이팝 데몬 헌터스 재밌대요. 긴장감 있는 걸 원하면 오징어 게임도 있고요."
	if _has(s, "공부하기싫|공부싫|일하기싫|출근하기싫|학교가기싫"):
		return "그런 날 있죠. 딱 25분만 하고 5분 쉬어 보세요. 쉬는 시간에 한 판, 어때요?"
	if _has(s, "심심") :
		return "심심하면 저랑 놀아요! 끝말잇기 할래요, 넌센스 퀴즈 할래요?"
	return ""


# --- 위키백과 -----------------------------------------------------------------------------------------------

## 사람이 찾아보는 것을 켜 두었는지 (설정)
static func online() -> bool:
	return bool(Save.data.get("web_look", true)) and Time.get_date_string_from_system() >= LOOK_FROM


## 설정에 보이는 값 (날짜와 상관없이)
static func wanted() -> bool:
	return bool(Save.data.get("web_look", true))


func _look(k: int, q: String, tell: Callable, via: String) -> String:
	if _cache.has(q):
		return voice(k, str(_cache[q]), via)
	if not online():
		return voice(k, Chat.pick("nolook", ["%s… 저도 잘 몰라요. 같이 알아봐요!" % _josa(q, "은", "는"), "그건 제가 잘 몰라요. 골목 일이라면 뭐든 아는데요!"]), via)
	if _busy:
		return "잠깐만요, 하나 찾아보고 있어요."
	_busy = true
	_fetch(WIKI + "/api/rest_v1/page/summary/" + q.replace(" ", "_").uri_encode(), func(code: int, j: Variant) -> void:
		if code == 200 and j is Dictionary and str((j as Dictionary).get("type", "")) != "disambiguation":
			_said(k, q, j, tell, via)
			return
		# 제목이 아니거나 뜻이 여럿이면 찾기로: 가장 잘 맞는 글 (뜻 모음 글은 건너뛴다)
		_fetch(WIKI + "/w/api.php?action=query&list=search&format=json&origin=*&srlimit=4&srsearch=" + q.uri_encode(), func(c2: int, j2: Variant) -> void:
			var hits: Array = (j2 as Dictionary).get("query", {}).get("search", []) if c2 == 200 and j2 is Dictionary else []
			var title := ""
			for h: Dictionary in hits:
				var ht := str(h.get("title", ""))
				if not ("동음이의" in ht or "(동음" in ht or ht == q and code == 200):
					title = ht
					break
			if title == "":
				_done(k, q, "%s… 뜻이 여러 가지라서 어떤 건지 모르겠어요. 조금 더 자세히 말해 줄래요?" % _josa(q, "은", "는") if code == 200 else "", tell, via)
				return
			_fetch(WIKI + "/api/rest_v1/page/summary/" + title.replace(" ", "_").uri_encode(), func(c3: int, j3: Variant) -> void:
				if c3 == 200 and j3 is Dictionary:
					_said(k, q, j3, tell, via)
				else:
					_done(k, q, "", tell, via))))
	return Chat.pick("seek", ["%s요? 잠깐만요, 찾아볼게요." % q, "음, 제가 한번 찾아볼게요.", "잠시만요, 알아보고 올게요."])


func _said(k: int, q: String, j: Dictionary, tell: Callable, via: String) -> void:
	var title := str(j.get("title", q))
	if str(j.get("type", "")) == "disambiguation":
		_done(k, q, "%s… 뜻이 여러 가지라서 어떤 건지 모르겠어요. 조금 더 자세히 말해 줄래요?" % _josa(q, "은", "는"), tell, via)
		return
	var ex := str(j.get("extract", ""))
	var say := plain(ex)
	if ex == "" or _has(title, BLOCK) or _has(say, BLOCK_TEXT):
		_done(k, q, "" if ex == "" else "그건 제가 말씀드리기 어려운 이야기예요. 다른 걸 물어봐 주세요.", tell, via)
		return
	_done(k, q, "위키백과를 보니, " + say, tell, via)


func _done(k: int, q: String, t: String, tell: Callable, via: String) -> void:
	_busy = false
	if t == "":
		t = Chat.pick("nofind", ["찾아봤는데 잘 안 나와요. 다른 이름으로 불리는 걸까요?", "음, 저도 처음 듣는 거예요. 알게 되면 저한테도 알려 주세요!"])
	else:
		_cache[q] = t
	if tell.is_valid():
		tell.call(voice(k, t, via))


## 위키백과 첫 문장을 말하듯이: 괄호를 빼고, "~이다."를 "~이래요."로
static func plain(ex: String) -> String:
	var t := Chat._rx("\\s*[\\(（][^\\)）]*[\\)）]").sub(ex, "", true)
	t = t.replace("  ", " ").strip_edges()
	var end := t.find("다. ")
	if end < 0:
		end = t.find("다.")
	if end >= 0:
		t = t.left(end + 2)
	if t.length() > 120:
		var cut := t.left(120)
		var at := maxi(cut.rfind(", "), maxi(cut.rfind("며 "), cut.rfind("고 ")))
		t = (cut.left(at) if at > 40 else cut) + "… 라고 해요."
		return t
	if t.ends_with("이다."):
		return t.trim_suffix("이다.") + "이래요."
	if t.ends_with("다."):
		return t.trim_suffix("다.") + "대요."
	return t


func _trending(k: int, tell: Callable) -> String:
	if not online():
		return "요즘은 다들 짧은 영상이랑 케이팝 이야기만 하더라고요. 저는 뽑기가 제일 재밌지만요!"
	if not _trend.is_empty() and _now() - _trend_t < 1800.0:
		return _trend_line(k)
	var d := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) - 86400 * 2)
	_fetch("https://wikimedia.org/api/rest_v1/metrics/pageviews/top/ko.wikipedia/all-access/%04d/%02d/%02d" % [d.year, d.month, d.day], func(code: int, j: Variant) -> void:
		_trend = []
		if code == 200 and j is Dictionary:
			var items: Array = ((j as Dictionary).get("items", [{}]) as Array)[0].get("articles", [])
			for a: Dictionary in items:
				var t := str(a.get("article", "")).replace("_", " ")
				if t.contains(":") or t in ["대문", "-", "한국방송공사", "문화방송", "서울방송", "대한민국", "위키백과", "한국교육방송공사", "JTBC", "tvN", "넷플릭스", "유튜브", "쿠팡플레이", "티빙", "디즈니+"] or _has(t, BLOCK) or Chat.bad(t) != "" or t.length() > 20:
					continue
				_trend.append(t)
				if _trend.size() >= 5:
					break
		_trend_t = _now()
		if tell.is_valid():
			tell.call(_trend_line(k) if not _trend.is_empty() else "지금은 잘 안 찾아지네요. 나중에 다시 물어봐 주세요."))
	return "요즘 사람들이 뭘 많이 찾아보는지 볼게요. 잠깐만요."


func _trend_line(k: int) -> String:
	if _trend.is_empty():
		return ""
	var top := _trend.slice(0, 3)
	if cr != null:
		cr.more()._hold(k, "", "", ["궁금한 게 있으면 '%s 뭐야?' 하고 물어보세요. 찾아봐 드릴게요." % top[0]])
	return "요 며칠 위키백과에서 사람들이 많이 본 건 %s래요. 궁금한 거 있으면 물어보세요!" % _josa(", ".join(top), "이", "")


func _fetch(url: String, done: Callable) -> void:
	if _http == null:
		_http = HTTPRequest.new()
		_http.timeout = 8.0
		main.add_child(_http)
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_http.cancel_request()
	for c in _http.request_completed.get_connections():
		_http.request_completed.disconnect(c.callable)
	_http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		var j: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
		done.call.call_deferred(code if result == HTTPRequest.RESULT_SUCCESS else 0, j), CONNECT_ONE_SHOT)
	var hd := PackedStringArray() if OS.has_feature("web") else PackedStringArray(["Api-User-Agent: GolmokClaw/1.23 (game)"])
	if _http.request(url, hd) != OK:
		done.call.call_deferred(0, null)
