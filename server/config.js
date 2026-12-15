// 서버 설정을 한곳에 모은다. 모두 환경 변수로 바꿀 수 있고, 없거나 범위를 벗어나면 기본값을 쓴다.
// 이름과 설명은 .env.example에 있다. 내 컴퓨터에서 돌릴 때는 server/.env를 읽는다 (.env는 저장소에 올리지 않는다).
"use strict";
const path = require("path");

try {
  process.loadEnvFile(path.join(__dirname, ".env"));
} catch {
  // .env가 없으면 서버 환경 변수와 기본값만 쓴다.
}

const env = process.env;

function num(key, def, min, max) {
  const raw = (env[key] || "").trim();
  if (raw === "") return def;
  const v = Number(raw);
  if (Number.isInteger(v) && v >= min && v <= max) return v;
  console.warn(`설정 ${key}=${raw} 은(는) ${min}~${max} 사이 정수가 아니라 기본값 ${def}을(를) 씁니다.`);
  return def;
}

function text(key, def, re) {
  const raw = (env[key] || "").trim();
  if (raw === "") return def;
  if (re.test(raw)) return raw;
  console.warn(`설정 ${key} 형식이 맞지 않아 기본값을 씁니다.`);
  return def;
}

function flag(key, def) {
  const raw = (env[key] || "").trim().toLowerCase();
  if (raw === "") return def;
  if (["1", "true", "on", "yes"].includes(raw)) return true;
  if (["0", "false", "off", "no"].includes(raw)) return false;
  console.warn(`설정 ${key}=${raw} 은(는) 1/0 이 아니라 기본값을 씁니다.`);
  return def;
}

const MAX_ROOM = num("MAX_ROOM", 4, 2, 4);
const ADMIN_SLOTS = num("ADMIN_SLOTS", 1, 0, 4);

module.exports = Object.freeze({
  // 서버 주소와 포트는 호스팅이 넣어 준다.
  PORT: num("PORT", 8080, 1, 65535),

  // 방
  MAX_ROOM, // 한 방의 일반 인원. 게임 화면이 4명 기준이라 4가 최대.
  ADMIN_SLOTS, // 운영자가 모니터링하러 더 들어올 수 있는 자리.
  MAX_TOTAL: MAX_ROOM + ADMIN_SLOTS,
  MAX_ROOMS: num("MAX_ROOMS", 300, 1, 5000),
  MAX_CONN: num("MAX_CONN", 800, 10, 20000),

  // 방 안에서 쓸 수 있는 것
  CHAT: flag("CHAT", true), // 글자 채팅
  VOICE: flag("VOICE", true), // 음성 채팅 (서버는 소리를 넘겨주기만 하고 저장하지 않는다)

  // 도배 막기
  RATE_PER_SEC: num("RATE_PER_SEC", 40, 5, 200), // 한 사람이 1초에 보낼 수 있는 메시지 수
  RATE_BURST: num("RATE_BURST", 60, 5, 400), // 한꺼번에 몰아 보낼 수 있는 수
  PING_SEC: num("PING_SEC", 25, 5, 300), // 끊긴 연결을 확인하는 간격(초)

  // 운영자 확인: 게임 로그인과 같은 프로젝트의 토큰만 받고, 이메일은 해시로만 비교한다.
  LOGIN_PROJECT: text("LOGIN_PROJECT", "egggame-eunyool", /^[a-z0-9-]{4,40}$/),
  // 운영진 이메일의 해시. 기본 명단은 늘 들어 있고, ADMIN_HASH에 쉼표로 이어 적으면 더해진다 (1.8.0).
  ADMIN_HASHES: new Set([
    "1594ab5b0574128363869f57dadb72c8f64e5a2b56b9232949aad3e69bd66f34",
    "defc5b9d4b98c0a600812193018eff1c788c5d9eaeb8d9f3e362acb282585706",
    "2ac9741796ad539f1748326eac2e279131c7c4a2442d6232c53962e666ff6207",
    "12b5137ea5a14f2e143f70884fae4dcab31082c3bc61b4f9a1de08cdda662792",
    "73e1955833434785d0712103f43c847cb794f6d7b4e5f8595f12013cf3b7c635",
    ...text("ADMIN_HASH", "", /^[0-9a-f]{64}(\s*,\s*[0-9a-f]{64})*$/).split(",").map((s) => s.trim()).filter(Boolean),
  ]),

  // 늘 깨어 있기: 무료 서버는 15분 동안 요청이 없으면 잠든다.
  KEEP_AWAKE_MIN: num("KEEP_AWAKE_MIN", 10, 0, 14), // 0이면 끔
  KEEP_AWAKE_URL: text("KEEP_AWAKE_URL", env.RENDER_EXTERNAL_URL || "", /^https?:\/\/[^\s]+$/).replace(/\/+$/, ""),
});
