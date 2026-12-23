// 골목 뽑기방 같이 놀기 중계 서버.
// 방 코드로 2~4명이 모여 위치 · 짧은 인사 · 기계 차례 · 집게 움직임을 주고받는다.
// 코인과 인형은 각자 기기에 저장되고, 이 서버는 아무것도 저장하지 않는다.
"use strict";
const http = require("http");
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");
const { WebSocketServer } = require("ws");

const CFG = require("./config");
const PORT = CFG.PORT;
const VERSION = require("./package.json").version;
const STARTED = Date.now();
const STATUS_HTML = fs.readFileSync(path.join(__dirname, "status.html"), "utf8").replace(/__VERSION__/g, VERSION);
const pings = []; // 자기 깨우기 기록 { t, ok }, 최근 24시간치만
const SELF = CFG.KEEP_AWAKE_URL;
const { MAX_ROOM, MAX_TOTAL, MAX_ROOMS, MAX_CONN } = CFG; // 운영자는 MAX_ROOM에 넣지 않고, ADMIN_SLOTS만큼 더 들어올 수 있다.
const CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
const MODES = new Set(["walk", "machine", "inspect", "other"]);
// 운영자 확인: 게임 로그인과 같은 프로젝트의 로그인 토큰을 확인하고, 이메일은 게임과 같은 해시로만 비교한다.
const PROJECT = CFG.LOGIN_PROJECT;
const ADMIN_HASHES = CFG.ADMIN_HASHES;
const CERTS_URL = "https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com";
let certs = null;
let certsUntil = 0;

async function getCerts() {
  if (certs && Date.now() < certsUntil) return certs;
  const res = await fetch(CERTS_URL);
  if (!res.ok) throw new Error("certs");
  const age = /max-age=(\d+)/.exec(res.headers.get("cache-control") || "");
  certs = await res.json();
  certsUntil = Date.now() + (age ? Number(age[1]) * 1000 : 3600000);
  return certs;
}
function b64json(part) {
  return JSON.parse(Buffer.from(part, "base64url").toString("utf8"));
}
// 토큰이 맞고 운영자 계정이면 true.
async function isAdmin(tok) {
  if (typeof tok !== "string" || tok.length > 4096) return false;
  try {
    const [h, p, sig] = tok.split(".");
    const head = b64json(h);
    const body = b64json(p);
    if (head.alg !== "RS256") return false;
    const now = Date.now() / 1000;
    if (body.aud !== PROJECT || body.iss !== "https://securetoken.google.com/" + PROJECT) return false;
    if (!(body.exp > now) || !(body.iat < now + 300) || typeof body.email !== "string") return false;
    const cert = (await getCerts())[head.kid];
    if (!cert) return false;
    const ok = crypto.createVerify("RSA-SHA256").update(h + "." + p).verify(cert, Buffer.from(sig, "base64url"));
    if (!ok) return false;
    const hash = crypto.createHash("sha256").update("golmok-admin:" + body.email.toLowerCase()).digest("hex");
    return ADMIN_HASHES.has(hash);
  } catch {
    return false;
  }
}
// 캐릭터 이름. 운영진 인형("staff_")은 운영진이 만든 선물 코드로 받은 사람도 쓸 수 있다.
// [운영자] 표시는 캐릭터와 상관없이 로그인 확인으로만 붙는다.
function look(s) {
  return typeof s === "string" && /^[a-z0-9_]{1,24}$/.test(s) ? s : "cat";
}

// 채팅: 제어 문자를 빼고 80자로 자른 뒤, 욕설은 별표로 가린다 (글자 사이에 띄어쓰기 · 기호를 넣어도 잡는다).
const BAD = ["씨발", "시발", "씨빨", "시빨", "씌발", "ㅅㅂ", "ㅆㅂ", "병신", "븅신", "ㅂㅅ", "개새끼", "개새기", "개색기", "개색끼", "좆", "존나", "지랄", "ㅈㄹ",
  "미친놈", "미친년", "미친새끼", "닥쳐", "꺼져", "엠창", "느금마", "니애미", "니미럴", "fuck", "shit", "bitch", "asshole"];
const BAD_RE = new RegExp(BAD.map((w) => [...w].map((ch) => ch.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("[\\s._\\-*~!^1]*")).join("|"), "gi");
const CTRL_RE = new RegExp("[" + [[0x00, 0x1f], [0x7f, 0x7f], [0x200b, 0x200f], [0x2028, 0x202e], [0x2060, 0x206f], [0xfeff, 0xfeff]].map(([a, b]) => String.fromCharCode(a) + "-" + String.fromCharCode(b)).join("") + "]", "g");
function cleanChat(s) {
  if (typeof s !== "string") return "";
  const t = s.replace(CTRL_RE, "").replace(/\s+/g, " ").trim();
  return [...t].slice(0, 80).join("").replace(BAD_RE, (w) => "*".repeat([...w].length));
}

// 음성: [1][조각...]을 받아 [1][보낸 사람 id 4바이트][조각...]으로 방 사람들에게 넘긴다. 서버는 듣지도 저장하지도 않는다.
function voice(peer, data) {
  const room = peer.room;
  if (!CFG.VOICE || !room) return;
  const buf = Buffer.isBuffer(data) ? data : Buffer.concat(Array.isArray(data) ? data : [Buffer.from(data)]);
  // 1: 가까운 사람에게, 2: 무전기로, 3: 한 구역 스피커로 (1.5.0). 받는 쪽이 무전기 · 구역을 보고 고른다.
  // 4: 내선 전화 (1.6.0). [4][받는 사람 id 4바이트][조각...]으로 오고, 통화하는 그 사람에게만 간다.
  if (buf.length < 4 || buf.length > 1024 || ![1, 2, 3, 4].includes(buf[0])) return;
  if (buf[0] === 4 && buf.length < 9) return;
  const now = Date.now();
  peer.vTokens = Math.min(20, (peer.vTokens ?? 20) + ((now - (peer.vLast || now)) / 1000) * 14);
  peer.vLast = now;
  if (peer.vTokens < 1) return;
  peer.vTokens -= 1;
  if (buf[0] === 4) {
    const to = room.players.get(buf.readUInt32LE(1));
    if (!to || to === peer || to.ws.readyState !== 1) return;
    const one = Buffer.from(buf);
    one.writeUInt32LE(peer.id, 1);
    to.ws.send(one, { binary: true });
    return;
  }
  const out = Buffer.allocUnsafe(buf.length + 4);
  out[0] = buf[0];
  out.writeUInt32LE(peer.id, 1);
  buf.copy(out, 5, 1);
  for (const p of room.players.values()) if (p !== peer && p.ws.readyState === 1) p.ws.send(out, { binary: true });
}
// 방송 · 무전은 한 사람이 2초에 한 번꼴까지 (한꺼번에 3번)
function calm(peer) {
  const now = Date.now();
  peer.pTokens = Math.min(3, (peer.pTokens ?? 3) + (now - (peer.pLast || now)) / 2000);
  peer.pLast = now;
  if (peer.pTokens < 1) return false;
  peer.pTokens -= 1;
  return true;
}
function int(v, lo, hi, def) {
  return Number.isInteger(v) && v >= lo && v <= hi ? v : def;
}
function info(p) {
  return { id: p.id, n: p.name, col: p.col, a: p.look, adm: p.adm, tf: p.tf, tc: p.tc, ps: p.pass, st: p.st };
}

const rooms = new Map(); // code -> { code, players: Map(id -> peer), locks: Map(k -> id) }
let nextId = 1;

function cleanName(s, max, fallback) {
  if (typeof s !== "string") return fallback;
  const t = s.replace(/[^0-9A-Za-z가-힣 ]/g, "").replace(/\s+/g, " ").trim().slice(0, max);
  return t || fallback;
}
function num(v, lim) {
  return typeof v === "number" && Number.isFinite(v) && Math.abs(v) <= lim;
}
function newCode() {
  for (let n = 0; n < 50; n++) {
    let c = "";
    for (let i = 0; i < 4; i++) c += CODE_CHARS[Math.floor(Math.random() * CODE_CHARS.length)];
    if (!rooms.has(c)) return c;
  }
  return null;
}
function send(peer, o) {
  if (peer.ws.readyState === 1) peer.ws.send(JSON.stringify(o));
}
function cast(room, o, except) {
  const s = JSON.stringify(o);
  for (const p of room.players.values()) if (p !== except && p.ws.readyState === 1) p.ws.send(s);
}
function freeColor(room) {
  const used = new Set([...room.players.values()].map((p) => p.col));
  for (let i = 0; i < MAX_TOTAL; i++) if (!used.has(i)) return i;
  return 0;
}

function profile(peer, m) {
  peer.name = cleanName(m.n, 12, "손님");
  peer.look = look(m.a);
  peer.tf = int(m.tf, 0, 31, 0);
  peer.tc = int(m.tc, 0, 15, 0);
}

function enter(peer, room) {
  peer.room = room;
  peer.col = freeColor(room);
  peer.pass = peer.adm; // 운영자는 늘 잠긴 곳에 들어갈 수 있고, 반장이 거둘 수 없다
  room.players.set(peer.id, peer);
  if (!room.leader) room.leader = peer.id;
  const ps = [...room.players.values()].filter((p) => p !== peer).map(info);
  const lk = {};
  for (const [k, id] of room.locks) lk[k] = id;
  send(peer, { t: "joined", c: room.code, id: peer.id, col: peer.col, adm: peer.adm, ps, lk, ld: room.leader, rc: room.closed, ch: CFG.CHAT, vo: CFG.VOICE, ea: true, tl: true, tx: true, wx: room.wx, mo: room.mo });
  cast(room, { t: "pj", ...info(peer) }, peer);
}

function leave(peer) {
  const room = peer.room;
  if (!room) return;
  peer.room = null;
  room.players.delete(peer.id);
  for (const [k, id] of [...room.locks]) {
    if (id === peer.id) {
      room.locks.delete(k);
      cast(room, { t: "lk", k: Number(k), id: 0 });
    }
  }
  cast(room, { t: "pl", id: peer.id });
  if (room.players.size === 0) {
    rooms.delete(room.code);
    return;
  }
  if (room.leader === peer.id) {
    room.leader = room.players.keys().next().value;
    cast(room, { t: "ld", id: room.leader });
  }
}

async function handle(peer, m) {
  const room = peer.room;
  switch (m.t) {
    case "create":
    case "join": {
      if (room || peer.busy) return;
      peer.busy = true;
      peer.adm = m.tok ? await isAdmin(m.tok) : false;
      peer.busy = false;
      if (peer.room || peer.ws.readyState !== 1) return;
      profile(peer, m);
      if (m.t === "create") return create(peer);
      return join(peer, m);
    }
    case "leave":
      leave(peer);
      return;
  }
  if (!room) return;
  const lead = room.leader === peer.id;
  switch (m.t) {
    case "me":
      peer.look = look(m.a);
      peer.tf = int(m.tf, 0, 31, 0);
      peer.tc = int(m.tc, 0, 15, 0);
      cast(room, { t: "pf", id: peer.id, a: peer.look, tf: peer.tf, tc: peer.tc }, peer);
      return;
    case "kick": {
      const p = room.players.get(m.id);
      if (!lead || !p || p === peer || p.adm) return;
      send(p, { t: "kicked" });
      leave(p);
      return;
    }
    case "give": {
      const p = room.players.get(m.id);
      if (!lead || !p || p === peer) return;
      room.leader = p.id;
      cast(room, { t: "ld", id: p.id });
      return;
    }
    case "perm": {
      const p = room.players.get(m.id);
      if (!lead || !p || p === peer || p.adm) return;
      p.pass = m.on === true;
      cast(room, { t: "pm", id: p.id, on: p.pass });
      return;
    }
    case "chat": {
      if (!CFG.CHAT) return;
      const now = Date.now();
      peer.cTokens = Math.min(3, (peer.cTokens ?? 3) + (now - (peer.cLast || now)) / 1500);
      peer.cLast = now;
      if (peer.cTokens < 1) return send(peer, { t: "chatwait" });
      const text = cleanChat(m.s);
      if (!text) return;
      peer.cTokens -= 1;
      cast(room, { t: "chat", id: peer.id, s: text });
      return;
    }
    case "close":
      if (!lead) return;
      room.closed = m.on === true;
      cast(room, { t: "rc", on: room.closed });
      return;
  }
  return relay(peer, room, m);
}

function create(peer) {
  if (rooms.size >= MAX_ROOMS) return send(peer, { t: "err", e: "busy" });
  const code = newCode();
  if (!code) return send(peer, { t: "err", e: "busy" });
  const r = { code, players: new Map(), locks: new Map(), leader: 0, closed: false, wx: null, mo: 0 };
  rooms.set(code, r);
  enter(peer, r);
}

function join(peer, m) {
  const code = typeof m.c === "string" ? m.c.toUpperCase().trim() : "";
  const r = rooms.get(code);
  if (!r) return send(peer, { t: "err", e: "no_room" });
  if (r.closed && !peer.adm) return send(peer, { t: "err", e: "closed" });
  const normal = [...r.players.values()].filter((p) => !p.adm).length;
  if (r.players.size >= MAX_TOTAL || (!peer.adm && normal >= MAX_ROOM)) return send(peer, { t: "err", e: "full" });
  enter(peer, r);
}

function relay(peer, room, m) {
  switch (m.t) {
    case "st": {
      if (!Array.isArray(m.p) || m.p.length !== 3 || !m.p.every((v) => num(v, 500))) return;
      if (!num(m.y, 1000)) return;
      const mode = MODES.has(m.m) ? m.m : "other";
      const k = Number.isInteger(m.k) && m.k >= -1 && m.k < 32 ? m.k : -1;
      peer.st = { p: m.p.map((v) => Math.round(v * 1000) / 1000), y: Math.round(m.y * 1000) / 1000, m: mode, k };
      cast(room, { t: "st", id: peer.id, ...peer.st }, peer);
      return;
    }
    case "em":
      if (!Number.isInteger(m.i) || m.i < 0 || m.i > 7) return;
      cast(room, { t: "em", id: peer.id, i: m.i }, peer);
      return;
    case "lock": {
      if (!Number.isInteger(m.k) || m.k < 0 || m.k >= 32) return;
      const cur = room.locks.get(m.k);
      if (cur && cur !== peer.id) return send(peer, { t: "lockfail", k: m.k, id: cur });
      for (const [k, id] of [...room.locks]) {
        if (id === peer.id && k !== m.k) {
          room.locks.delete(k);
          cast(room, { t: "lk", k, id: 0 });
        }
      }
      if (cur !== peer.id) {
        room.locks.set(m.k, peer.id);
        cast(room, { t: "lk", k: m.k, id: peer.id });
      }
      return;
    }
    case "unlock":
      if (room.locks.get(m.k) === peer.id) {
        room.locks.delete(m.k);
        cast(room, { t: "lk", k: m.k, id: 0 });
      }
      return;
    case "cl":
      if (room.locks.get(m.k) !== peer.id) return;
      if (!Array.isArray(m.c) || m.c.length !== 5 || !m.c.every((v) => num(v, 200))) return;
      cast(room, { t: "cl", id: peer.id, k: m.k, c: m.c }, peer);
      return;
    case "win":
      if (!Number.isInteger(m.k) || m.k < 0 || m.k >= 32) return;
      cast(room, { t: "win", id: peer.id, k: m.k, n: cleanName(m.n, 16, "인형") }, peer);
      return;
    case "pa":
      // 비상 방송 (1.5.0): 구역 0~6, 정해 둔 방송 0~9. 1.7.0: i가 -1이면 직접 쓴 글 s (채팅처럼 걸러서)
      if (!calm(peer)) return;
      if (!Number.isInteger(m.z) || m.z < 0 || m.z > 6 || !Number.isInteger(m.i) || m.i < -1 || m.i > 9) return;
      if (m.i === -1) {
        const s = cleanChat(m.s);
        if (!s) return;
        return cast(room, { t: "pa", id: peer.id, z: m.z, i: -1, s }, peer);
      }
      cast(room, { t: "pa", id: peer.id, z: m.z, i: m.i }, peer);
      return;
    case "rd":
      // 무전 (1.5.0): 짧은 말 0~9, 있는 구역 0~6. 1.7.0: i가 -1이면 직접 쓴 글 s (채팅처럼 걸러서)
      if (!calm(peer)) return;
      if (!Number.isInteger(m.i) || m.i < -1 || m.i > 9 || !Number.isInteger(m.z) || m.z < 0 || m.z > 6) return;
      if (m.i === -1) {
        const s = cleanChat(m.s);
        if (!s) return;
        return cast(room, { t: "rd", id: peer.id, i: -1, z: m.z, s }, peer);
      }
      cast(room, { t: "rd", id: peer.id, i: m.i, z: m.z }, peer);
      return;
    case "tel":
      // 내선 전화 (1.6.0): 걸기 · 그만 걸기 · 받기 · 끊기 · 정해 둔 말 · 통화 중. 정해 둔 말은 상대에게만 간다.
      return tel(peer, room, m);
    case "wx":
      // 상황실 날씨 제어기 (1.6.0): 방 사람 모두가 같은 날씨를 본다. 빈 글자는 실제 날씨 따르기.
      if (!calm(peer)) return;
      if (typeof m.k !== "string" || !/^[a-z]{0,10}$/.test(m.k)) return;
      room.wx = m.k;
      cast(room, { t: "wx", id: peer.id, k: m.k }, peer);
      return;
    case "mo":
      // 운영진 태블릿 (1.8.0): 멈춘 뽑기 기계 (비트마다 한 대). 운영진만 바꿀 수 있다.
      if (!peer.adm || !calm(peer)) return;
      if (!Number.isInteger(m.m) || m.m < 0 || m.m > 65535) return;
      room.mo = m.m;
      cast(room, { t: "mo", id: peer.id, m: m.m }, peer);
      return;
    case "eat":
      // 같이 먹기 (1.4.0): 무엇을 먹는지, 한턱이면 방 사람 모두에게
      if (typeof m.f !== "string" || !/^food_[a-z]{2,16}$/.test(m.f)) return;
      cast(room, { t: "eat", id: peer.id, f: m.f, tr: m.tr === true }, peer);
      return;
  }
}

function tel(peer, room, m) {
  const now = Date.now();
  peer.tTokens = Math.min(8, (peer.tTokens ?? 8) + (now - (peer.tLast || now)) / 600);
  peer.tLast = now;
  if (peer.tTokens < 1) return;
  peer.tTokens -= 1;
  const out = { t: "tel", id: peer.id, op: m.op };
  switch (m.op) {
    case "ring":
      // 1.7.0: 화장실 전화 006~009까지 (0~8)
      out.a = int(m.a, 0, 8, -1);
      out.b = int(m.b, 0, 8, -1);
      if (out.a < 0 || out.b < 0 || out.a === out.b) return;
      return cast(room, out, peer);
    case "stop":
      return cast(room, out, peer);
    case "pick":
    case "end":
    case "busy":
    case "say": {
      const to = room.players.get(m.to);
      if (!to || to === peer) return;
      out.to = to.id;
      if (m.op !== "say") return cast(room, out, peer);
      out.i = int(m.i, 0, 9, -1);
      if (out.i >= 0) send(to, out);
    }
  }
}

function status() {
  let players = 0;
  for (const r of rooms.values()) players += r.players.size;
  return { ok: true, up: Math.floor(process.uptime()), started: STARTED, now: Date.now(), version: VERSION, rooms: rooms.size, players, pings, chat: CFG.CHAT, voice: CFG.VOICE, awake: SELF && CFG.KEEP_AWAKE_MIN ? CFG.KEEP_AWAKE_MIN : 0 };
}

// 로그인 맡기기 (1.9.0): 로그인 페이지가 잠근 로그인 정보를 잠깐 맡기고, 게임이 찾아간다.
// 잠금 열쇠는 게임과 로그인 페이지만 알고 이 서버에는 오지 않는다. 자리 이름도 열쇠에서 만든 해시라 거꾸로 알 수 없다.
// 게임이 찾아가면 바로, 찾아가지 않아도 HANDOFF_MS가 지나면 지운다. 메모리에만 두고 파일에 쓰지 않는다.
const handoff = new Map(); // 자리 -> { m, at }
const HANDOFF_MS = 10 * 60 * 1000;
const HANDOFF_MAX = 500;
function handoffSweep() {
  const now = Date.now();
  for (const [k, v] of handoff) if (now - v.at > HANDOFF_MS) handoff.delete(k);
}
setInterval(handoffSweep, 60 * 1000).unref();

function handoffRoute(req, res, slot, head) {
  if (req.method === "OPTIONS") {
    res.writeHead(204, { ...head, "Access-Control-Allow-Methods": "GET, POST", "Access-Control-Allow-Headers": "Content-Type", "Access-Control-Max-Age": "600" });
    res.end();
    return;
  }
  if (req.method === "GET") {
    handoffSweep();
    const v = handoff.get(slot);
    if (!v) {
      res.writeHead(204, head);
      res.end();
      return;
    }
    handoff.delete(slot);
    res.writeHead(200, { ...head, "Content-Type": "text/plain; charset=utf-8" });
    res.end(v.m);
    return;
  }
  if (req.method !== "POST") {
    res.writeHead(405, head);
    res.end();
    return;
  }
  let body = "";
  let over = false;
  req.on("error", () => {});
  req.on("data", (c) => {
    if (over) return;
    body += c;
    if (body.length > 12000) {
      over = true;
      res.writeHead(413, head);
      res.end();
      req.destroy();
    }
  });
  req.on("end", () => {
    if (over) return;
    handoffSweep();
    if (!/^[A-Za-z0-9+/=]{64,12000}$/.test(body) || (handoff.size >= HANDOFF_MAX && !handoff.has(slot))) {
      res.writeHead(400, head);
      res.end();
      return;
    }
    if (!handoff.has(slot)) handoff.set(slot, { m: body, at: Date.now() });
    res.writeHead(204, head);
    res.end();
  });
}

// 브라우저로 열면 그림으로 된 상태 화면, 게임과 다른 프로그램에는 짧은 글자를 돌려준다.
const server = http.createServer((req, res) => {
  const url = (req.url || "/").split("?")[0];
  const head = { "Access-Control-Allow-Origin": "*", "Cache-Control": "no-store" };
  const lm = /^\/login\/([0-9a-f]{64})$/.exec(url);
  if (lm) {
    handoffRoute(req, res, lm[1], head);
    return;
  }
  if (url === "/status.json") {
    res.writeHead(200, { ...head, "Content-Type": "application/json; charset=utf-8" });
    res.end(JSON.stringify(status()));
    return;
  }
  if (url === "/" && /text\/html/.test(req.headers.accept || "")) {
    res.writeHead(200, { ...head, "Content-Type": "text/html; charset=utf-8" });
    res.end(STATUS_HTML);
    return;
  }
  res.writeHead(200, { ...head, "Content-Type": "text/plain; charset=utf-8" });
  res.end(["ok", "up " + Math.floor(process.uptime()), "version " + VERSION].join("\n"));
});

const wss = new WebSocketServer({ server, maxPayload: 8192 });

wss.on("connection", (ws) => {
  if (wss.clients.size > MAX_CONN) {
    ws.close(1013, "busy");
    return;
  }
  const peer = { id: nextId++, ws, room: null, name: "", col: 0, look: "cat", adm: false, tf: 0, tc: 0, pass: false, busy: false, st: null, tokens: CFG.RATE_BURST, last: Date.now(), over: 0 };
  ws._dead = false;
  ws.on("pong", () => (ws._dead = false));
  ws.on("message", (data, isBinary) => {
    if (isBinary) return voice(peer, data);
    const now = Date.now();
    peer.tokens = Math.min(CFG.RATE_BURST, peer.tokens + ((now - peer.last) / 1000) * CFG.RATE_PER_SEC);
    peer.last = now;
    if (peer.tokens < 1) {
      if (++peer.over > 200 && !peer.adm) ws.terminate(); // 운영자는 자동으로 끊지 않는다
      return;
    }
    peer.tokens -= 1;
    let m;
    try {
      m = JSON.parse(data.toString());
    } catch {
      return;
    }
    if (m && typeof m === "object" && typeof m.t === "string") handle(peer, m).catch(() => {});
  });
  ws.on("close", () => leave(peer));
  ws.on("error", () => {});
});

setInterval(() => {
  for (const ws of wss.clients) {
    if (ws._dead) {
      ws.terminate();
      continue;
    }
    ws._dead = true;
    ws.ping();
  }
}, CFG.PING_SEC * 1000);

server.listen(PORT, () => console.log("listening on " + PORT));

// 무료 서버는 15분 동안 요청이 없으면 잠든다. 이 계정은 이 게임 전용이라(한 달 750시간 안),
// KEEP_AWAKE_MIN분마다(기본 10분) 자기 주소를 불러 늘 깨어 있게 한다.
if (SELF && CFG.KEEP_AWAKE_MIN) {
  const note = (ok) => {
    pings.push({ t: Date.now(), ok });
    while (pings.length && pings[0].t < Date.now() - 24 * 3600 * 1000) pings.shift();
  };
  setInterval(() => {
    fetch(SELF + "/")
      .then((r) => note(r.ok))
      .catch(() => note(false));
  }, CFG.KEEP_AWAKE_MIN * 60 * 1000);
}
