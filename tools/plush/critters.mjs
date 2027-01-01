// 네발 친구들: 머리 · 몸 · 팔다리를 가진 인형
import { Plush, ell, cap, bend, box, cyl, torus, sm, un, sub, mir, grow, xf, fib, norm, sstep, clamp, smin } from './core.mjs';
const { abs, max, min, sin, cos, PI, hypot } = Math;
export const INK = '#2a1b17', PINK = '#f09aa0';

/** 뺨의 홍조: 부드럽게 번진다 */
export const cheeks = (x, y, r = 9, k = 0.75) => (X, Y, Z) => Z < 8 ? 0 : k * (1 - sstep(r * 0.35, r, hypot(abs(X) - x, (Y - y) * 1.25)));
/** 색 경계용: 앞에서 본 타원 */
export const oval = (cx, cy, rx, ry, o = {}) => (X, Y, Z) => { const d = (hypot((X - cx) / rx, (Y - cy) / ry) - 1) * min(rx, ry); return o.back ? max(d, Z) : max(d, -Z + (o.z ?? 0)); };
export const near = (f, e) => (x, y, z) => f(x, y, z) - e;

/**
 * 몸통 틀. o: head [rx, ry, rz], cheek 볼살, body, arm/leg 색, belly, muzzle, pads ...
 */
export function critter(o) {
  const P = new Plush({ tris: o.tris ?? 6200, k: o.k ?? 4, cell: o.cell ?? 1.9, floor: -47 });
  const H = o.head ?? [51, 47, 47], hc = [0, 63, 2];
  const head = sm(14, ell(hc, H), mir(ell([H[0] * 0.44, hc[1] - 13, 13], [H[0] * 0.5 + (o.cheek ?? 0), 21 + (o.cheek ?? 0), 25])));
  const w = o.fat ?? 0;
  const body = sm(16, ell([0, 4, 0], [33 + w, 34, 31 + w * 0.7]), ell([0, -14, 2], [37 + w, 25, 34 + w * 0.8]));
  const arm = mir(sm(5, cap([30 + w, 19, 3], [43 + w, -5, 14], 11, 12.2), ell([44 + w, -9, 16], [12.8, 13.2, 12.8]), ell([36 + w, -3, 24], [5, 6.5, 5])));
  const leg = mir(sm(7, cap([19 + w * 0.4, -17, 2], [21 + w * 0.4, -34, 6], 16, 14.5), ell([22 + w * 0.4, -38, 16], [15.5, 11.5, 21])));
  const torso = sm(3, body, head);
  if (o.armC || o.legC) { P.part('c', torso); } else P.part('c', sm(3.2, torso, arm, leg));
  if (o.armC) P.part(o.armC, arm, 3); if (o.legC) P.part(o.legC, leg, 3);
  if (o.armC && !o.legC) P.groups[0].f = sm(3.2, torso, leg);
  P.H = H; P.hc = hc; P.fns = { head, body, arm, leg, torso };
  P.soft.toneW = null;
  return P;
}
/** 배: 가슴에서 아래로 넓어지는 천 */
export const belly = (P, col = 'c2', o = {}) => P.paint(col, (x, y, z) => { if (z < 0 || y > 30) return 9; const u = hypot(x / (o.w ?? 25), (y + (o.y ?? 9)) / (o.h ?? 29)); const d = (u - 1) * 24; const a = P.fns.arm(x, y, z), l = P.fns.leg(x, y, z); return max(d, 2.2 - a, 2.2 - l); });
/** 발바닥 · 손바닥 젤리 */
export const pads = (P, col = 'c2', o = {}) => { const x0 = 22 + (o.dx ?? 0); // 발 앞쪽에 큰 것 하나와 발가락 셋
  const f = mir(un(ell([x0, -41, 37], [7.2, 4.6, 7]), ell([x0 - 8.6, -33.4, 34], [3.3, 3.1, 7]), ell([x0, -31.2, 35], [3.4, 3.2, 8]), ell([x0 + 8.6, -33.4, 33], [3.3, 3.1, 7]))); return P.paint(col, f, false, true); };
/** 입: 코 밑에서 내려와 양쪽으로 둥글게 */
export const mouth = (P, y, o = {}) => { const w = o.w ?? 7.5, h = o.h ?? 3.6, d = o.drop ?? 5, c = o.col ?? '#4a2a22', r = o.r ?? 0.85; if (d > 0) P.thread(c, [[0, y], [0, y - d]], r);
  for (const s of [-1, 1]) { const q = []; for (let i = 0; i <= 7; i++) { const t = PI * (i / 7) * 0.88; q.push([s * (w / 2 - cos(t) * w / 2), y - d - sin(t) * h]); } P.thread(c, q, r, { steps: 1 }); } return P; };
/** 웃는 입 한 줄 */
export const smile = (P, x, y, w, h, o = {}) => { const q = []; for (let i = 0; i <= 10; i++) { const t = i / 5 - 1; q.push([x + t * w, y - h * (1 - t * t)]); } return P.thread(o.col ?? '#4a2a22', q, o.r ?? 0.9, { steps: 1 }); };
export const brows = (P, x, y, o = {}) => { for (const s of [-1, 1]) { const q = []; for (let i = 0; i <= 6; i++) { const t = i / 3 - 1; q.push([s * (x + t * (o.w ?? 4)), y + (o.h ?? 1.6) * (1 - t * t) + t * (o.tilt ?? 0)]); } P.thread(o.col ?? '#4a2f24', q, o.r ?? 0.9, { steps: 1 }); } return P; };
/** 주둥이: 볼록한 덩이 (색이 다르면 저절로 경계가 생긴다) */
export const muzzle = (P, col, y, z, r, o = {}) => P.part(col, o.pair ? sm(3, mir(ell([r[0] * 0.48, y, z], [r[0] * 0.62, r[1], r[2]])), ell([0, y + r[1] * 0.3, z], [r[0] * 0.6, r[1] * 0.9, r[2]])) : ell([0, y, z], r), o.k ?? 3);
/** 둥근 귀 (속이 오목하다) */
export const earR = (P, x, y, r, o = {}) => { const z = o.z ?? -3, t = o.t ?? 7, tilt = o.tilt ?? 24; const R = [o.fwd ?? 6, o.yaw ?? 10, -tilt];
  const e = mir(sub(ell([x, y, z], [r, r, t], R), ell([x + 0.4, y - r * 0.02, z + t * 1.02], [r * 0.68, r * 0.68, t * 0.72], R), 1.5)); P.groups[0].f = sm(5, P.groups[0].f, e);
  return P.paint(o.in ?? 'c2', mir((X, Y, Z) => max(ell([x + 0.4, y - r * 0.02, z + t * 1.0], [r * 0.71, r * 0.71, t * 0.95], R)(X, Y, Z), P.fns.head(X, Y, Z) < 1 ? 3 : -9)), false); };
/** 뾰족 귀 */
export const earT = (P, x, y, w, h, o = {}) => { const t = o.t ?? 6, z = o.z ?? -2, R = [o.fwd ?? 4, o.yaw ?? 14, -(o.tilt ?? 20)];
  const tri = (W, HH, T, rd) => (X, Y, Z) => { const v = clamp((Y + HH * 0.35) / (HH * 1.35)); const ww = W * (1 - v) ** 0.82; const dx = abs(X) - ww + rd, dy = max(Y - HH, -Y - HH * 0.5) + rd; const tt = T * (1 - v * 0.55); const a = hypot(max(dx * 0.86, 0), max(dy, 0), max(abs(Z) - tt + rd, 0)) + min(max(dx * 0.86, dy, abs(Z) - tt + rd), 0) - rd; return a * 0.85; };
  const e = mir(xf(sub(tri(w, h, t, 2.6), xf(tri(w * 0.66, h * 0.74, t * 0.8, 1.6), [0, -0.5, t * 1.05]), 1.5), [x, y, z], R)); P.groups[0].f = sm(5, P.groups[0].f, e);
  P.paint(o.in ?? 'c2', (X, Y, Z) => (P.fns.head(X, Y, Z) < 1.5 ? 3 : mir(xf(tri(w * 0.7, h * 0.78, t, 1.6), [0, -0.5, t * 1.05], null))(0, 99, 0) * 0 + mir(xf(xf(tri(w * 0.7, h * 0.78, t, 1.6), [0, -0.5, t * 1.05]), [x, y, z], R))(X, Y, Z)), false);
  if (o.tip) { const M = mir(xf((X, Y, Z) => (h * (o.tipAt ?? 0.42)) - Y, [x, y, z], R)); P.paint(o.tip, (X, Y, Z) => max(M(X, Y, Z), 2 - P.fns.head(X, Y, Z) * 0.6, e(X, Y, Z) - 3), false); } return P; };
export const grad = (c0, c1) => (x, y, z) => sstep(c0, c1, y);

/** 수염 */
export const whisk = (P, x, y, col = '#fffdf6', o = {}) => { for (const s of [-1, 1]) for (const e of [1, -1]) { const h = P.at(s * x, y + e * 3); const q = []; const L = o.len ?? 15; for (let i = 0; i <= 4; i++) { const t = i / 4; q.push([h.p[0] + s * L * t, h.p[1] + e * 2.6 * t - 1.5 * t * t, h.p[2] + 0.5 - 5 * t * t + 2 * t]); } P.tube(P.add.fab, col, q, [0.6, 0.55, 0.5, 0.42, 0.28], { seg: 4 }); } return P; };
/** 머리 · 등의 줄무늬: mer는 앞뒤로(이마), lat은 옆으로(볼 · 등) 도는 끝이 가는 띠 */
const tap = (d, w, a, a0, a1, r) => { const u = (a - (a0 + a1) / 2) / ((a1 - a0) / 2); return abs(u) < 1 ? d - w * Math.sqrt(1 - u * u) : hypot(d, (abs(u) - 1) * (a1 - a0) / 2 * r / 57) ; };
const mer = (x0, w, a0, a1, cy = 63) => (x, y, z) => y < cy - 8 ? 9 : tap(abs(x - x0 * (0.75 + 0.25 * clamp((y - cy) / 45))), w, Math.atan2(y - cy, z) * 57.3, a0, a1, 47);
const lat = (y0, w, a0, a1, o = {}) => (x, y, z) => { const a = Math.atan2(abs(x), z) * 57.3; return tap(abs(y - y0 - (o.s ?? 0) * (a - a0) * 0.1), w, a, a0, a1, 45); };
const C = {};
const base = (P, o = {}) => { P.blush(o.blush ?? PINK, cheeks(o.cx ?? 33, o.cy ?? 50, o.cr ?? 10, o.ck ?? 0.7)); return P; };
/** 곰: 둥근 귀, 볼록한 주둥이, 동그란 꼬리 */
const bear = (c2 = 'c2') => { const P = critter({}); earR(P, 34, 97, 18, { tilt: 30, in: c2 }); muzzle(P, c2, 49, 41, [20, 14.5, 15]); belly(P, c2); pads(P, c2); P.part('c', ell([0, -14, -36], 11), 5); base(P); P.nose(0, 57, 6.6, { w: 1.4 }); mouth(P, 51.5); P.eyes(18.5, 68, 7); brows(P, 19, 81.5, { col: 'c:-0.45' }); return P; };
C.bear = () => { const P = bear(); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
C.polar = () => { const P = bear('#e6dfd2'); scarf(P, 'c2'); P.staff(30, 2); return P; };
/** 목도리: 목을 감고 한쪽이 늘어진다 */
export function scarf(P, col, o = {}) { const y = o.y ?? 27, R = o.R ?? 35, r = o.r ?? 7; const ring = (X, Y, Z) => { const d = hypot(X, Z * 1.06) - R; return (hypot(d * 1.0, (Y - y) * 0.95) - r) * 0.95; }; const fl = (X, Y, Z) => box([13, y - 19, o.fz ?? R + 3], [7.5, 17, 3], 2.5, [-4, 12, 6])(X, Y, Z); P.part(col, sm(3, ring, fl), 0); P.paint(o.band ?? '#f7f6f1', (X, Y, Z) => max(fl(X, Y, Z) - 1, abs(Y - (y - 30)) - 2), false, true); return P; }
/** 고양이: 뾰족 귀, 이마 줄무늬, 수염, 끝이 흰 꼬리 */
C.cat = () => { const P = critter({ cheek: 1 }); earT(P, 31, 103, 17, 25, { in: '#f5aaa8', tilt: 22 }); muzzle(P, 'c2', 48, 41, [17, 11, 12], { pair: 1 });
  const tl = bend([[0, -22, -32], [10, -26, -50], [26, -14, -60], [33, 6, -56]], [8, 7.5, 7, 7], 4); P.part('c', tl, 5); P.part('c2', (x, y, z) => max(ell([33, 7, -56], [8.4, 11, 8.4])(x, y, z), 2 - y), 0); belly(P); pads(P, '#f5aaa8');
  P.paint('c:-0.28', un(mer(0, 3.4, 42, 105), mer(11, 2.9, 48, 98), mer(-11, 2.9, 48, 98), lat(62, 2.8, 62, 118), lat(50, 2.6, 62, 112), lat(20, 3.2, 128, 232), lat(6, 3.2, 128, 232), lat(-8, 3, 132, 228)));
  base(P, { cx: 34, cy: 53 }); P.nose(0, 54.5, 3.9, { col: '#e8848c', soft: 1, w: 1.45 }); mouth(P, 52, { drop: 2.6, w: 9 }); P.eyes(19.5, 66, 7.2); whisk(P, 33, 49); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
/** 토끼: 긴 귀, 솜 꼬리 */
C.rabbit = () => { const P = critter({ cheek: 2 }); const R = [-7, 8, -11]; const e = mir(sm(4, sub(xf(ell([0, 0, 0], [13, 42, 6.5]), [20, 133, -6], R), xf(ell([0, -2, 7], [8, 34, 5]), [20, 133, -6], R), 1.5)));
  P.groups[0].f = sm(6, P.groups[0].f, e); P.paint('c2', mir(xf((x, y, z) => max(ell([0, -2, 7], [8.3, 34.5, 6.4])(x, y, z), 112 - 133 - y), [20, 133, -6], R)), false);
  P.part('c', un(ell([0, -12, -38], 13), ell([5, -7, -44], 7), ell([-5, -14, -46], 7)), 3); muzzle(P, 'c', 48, 41, [14, 9, 10], { pair: 1 }); pads(P); base(P, { cx: 33, cy: 51, blush: '#f4a7b5' });
  P.nose(0, 54.5, 3.6, { col: '#ec8fa2', soft: 1, w: 1.4 }); mouth(P, 52, { drop: 2.4, w: 7 }); P.eyes(19.5, 66, 7.2); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
/** 강아지: 늘어진 귀, 눈 얼룩, 방울 목걸이 */
C.dog = () => { const P = critter({}); const ear = 'c:-0.32'; P.part(ear, mir(sm(6, xf(ell([0, 0, 0], [8, 24, 15]), [51, 66, -2], [6, 8, 9]), ell([41, 86, -3], [14, 9, 12]))), 3);
  P.paint(ear, (x, y, z) => max(oval(-18.5, 69, 13.5, 15.5)(x, y, z), 5 - z)); muzzle(P, 'c2', 49, 42, [19.5, 13.5, 16]); belly(P); pads(P, '#e9a7a0');
  P.part('c', bend([[0, -16, -30], [0, -4, -46], [0, 14, -52]], [8, 7, 5], 4), 5); const cy = 24; P.part('#d8434b', (x, y, z) => hypot(hypot(x, z * 1.05) - 33.5, (y - cy) * 0.75) - 4.2, 0);
  base(P, { cx: 34, cy: 51 }); P.nose(0, 57.5, 7, { w: 1.4 }); mouth(P, 51, { w: 8.5 }); P.part('#ef7f86', ell([0, 37.5, 52.5], [4.2, 5, 3]), 0); P.eyes(18.5, 69, 7); brows(P, 19, 83, { col: 'c:-0.5' }); const b = P.at(0, cy); P.dome(P.add.glo, '#f2c64a', [0, cy - 3, b.p[2] + 1], [0, 0, 1], 5, 5, 5, { cover: 140 }); P.tag(-30, -22, -22); P.staff(31, 2); return P; };
/** 여우: 큰 뾰족 귀, 흰 볼, 풍성한 꼬리 */
C.fox = () => { const dark = '#3b2b25'; const P = critter({ head: [51, 45, 46], armC: dark, legC: dark }); earT(P, 31, 104, 18, 30, { tilt: 17, tip: dark, tipAt: 0.5 });
  P.part('c', ell([0, 52, 42], [13, 10, 17]), 9); P.paint('c2', (x, y, z) => { const a = abs(x); const top = 57 - 13 * clamp((18 - a) / 18) * 0.5 + 6 * clamp((a - 12) / 30); return z < 4 ? 9 : max((y - top) * 0.9, P.fns.head(x, y, z) < 20 ? -9 : 9, 27 - y); });
  const tl = bend([[6, -22, -26], [18, -24, -52], [34, -6, -74], [38, 22, -80]], [9, 17, 18, 9], 10); P.part('c', tl, 4); P.paint('c2', (x, y, z) => max(-(y - 2 - 2.2 * sin(x * 0.28 + 1)), z + 50)); belly(P);
  base(P, { cx: 35, cy: 47, ck: 0.45 }); P.nose(0, 56.5, 5, { w: 1.3 }); mouth(P, 51, { drop: 3, w: 7 }); P.eyes(20, 69, 6.6, { tall: 1.2 }); brows(P, 20, 82, { col: 'c:-0.5' }); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
/** 햄스터: 불룩한 볼, 작은 귀 */
C.hamster = () => { const P = critter({ head: [55, 45, 47], cheek: 5, fat: 2 }); earR(P, 36, 99, 13, { in: '#f3a9ad', tilt: 26, t: 5 });
  P.paint('c2', (x, y, z) => { const a = abs(x); return z < 0 ? 9 : max((y - (52 + 5 * clamp((a - 8) / 22) - 5 * clamp((a - 34) / 14))) * 0.9, 26 - y); }); P.paint('c2', (x, y, z) => max(oval(0, 84, 5.5, 22)(x, y, z), 48 - y)); muzzle(P, 'c2', 50, 43, [13, 8.5, 9], { pair: 1 }); belly(P, 'c2', { w: 29 }); pads(P, '#f3a9ad', { dx: 1 });
  P.part('c', ell([0, -18, -36], 7), 4); base(P, { cx: 37, cy: 49, cr: 11 }); P.nose(0, 55.5, 3.2, { col: '#e88f98', soft: 1, w: 1.4 }); mouth(P, 53, { drop: 2.2, w: 6 }); P.eyes(20.5, 68, 7); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
/** 너구리: 눈가의 검은 띠, 줄무늬 꼬리 */
C.raccoon = () => { const dark = '#2e2d31'; const P = critter({ armC: dark, legC: dark }); earT(P, 34, 100, 16, 19, { tilt: 28 }); P.paint('c2', (x, y, z) => z < 4 ? 9 : mir((a, b) => (hypot((a - 20) / 21, (b - 74) / 16) - 1) * 15)(x, y, z)); P.paint(dark, (x, y, z) => z < 4 ? 9 : min(mir((a, b) => { const u = a - 22, v = b - 66; const X = u * 0.93 - v * -0.36, Y = v * 0.93 + u * 0.36; return (hypot(X / 17.5, Y / 11.5) - 1) * 11; })(x, y, z), 9));
  muzzle(P, 'c2', 49, 42, [18, 12.5, 15]); P.paint(dark, (x, y, z) => max(abs(x) - 3.4 + 0.02 * (100 - y), 70 - y, 8 - z), false); belly(P); const tl = bend([[4, -22, -28], [14, -26, -50], [26, -12, -68], [30, 12, -76]], [9, 14, 14, 8], 9); P.part('c', tl, 4); for (const [a, b, c, n] of [[16, -24, -52, [0.5, 0.3, -0.8]], [25, -14, -66, [0.45, 0.6, -0.65]], [30, 6, -75, [0.2, 0.9, -0.35]]]) { const N = norm(n); P.paint(dark, (x, y, z) => max(abs((x - a) * N[0] + (y - b) * N[1] + (z - c) * N[2]) - 4, tl(x, y, z) - 2, z + 38)); }
  P.nose(0, 56.5, 5.6, { w: 1.35 }); mouth(P, 51, { drop: 3.5 }); P.eyes(18.5, 67, 6.4, { col: '#0e0c0c', white: 1.22 }); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
/** 호랑이 */
C.tiger = () => { const dark = '#2c2422'; const P = critter({}); earR(P, 35, 96, 16.5, { tilt: 30 }); muzzle(P, 'c2', 48.5, 41, [19, 12.5, 14], { pair: 1 }); P.paint('c2', (x, y, z) => z < 10 ? 9 : mir((a, b) => (hypot((a - 19) / 8, (b - 83) / 6) - 1) * 6)(x, y, z)); belly(P); pads(P, '#e9a7a0'); const tl = bend([[0, -22, -32], [10, -26, -50], [24, -14, -60], [30, 6, -58]], [8, 7.5, 7.5, 7.5], 4); P.part('c', tl, 5); P.paint(dark, (x, y, z) => max(min(-(y - 4), max(abs(y + 11) - 2.4, 22 - x)), z + 44, tl(x, y, z) - 2));
  P.paint(dark, un(mer(0, 3.6, 40, 118), mer(12, 3.2, 52, 108), mer(-12, 3.2, 52, 108), lat(74, 3, 62, 120), lat(62, 3.2, 58, 124), lat(50, 3, 62, 118), lat(84, 3.4, 140, 220), lat(22, 3.6, 105, 255), lat(8, 3.6, 108, 252), lat(-7, 3.4, 112, 248)));
  base(P, { cx: 34, cy: 51, ck: 0.5 }); P.nose(0, 55.5, 5.4, { col: '#d9757f', w: 1.45 }); mouth(P, 51.5, { drop: 3.5, w: 9 }); P.eyes(19, 67.5, 7); whisk(P, 33, 48, '#fffdf6', { len: 12 }); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
/** 코알라: 크고 복슬한 귀, 큰 코 */
C.koala = () => { const P = critter({ head: [53, 46, 46], cheek: 2 }); const E = []; for (let i = 0; i < 9; i++) { const a = i / 9 * 2 * PI; E.push(ell([52 + cos(a) * 15, 87 + sin(a) * 15, -2], [9, 9, 7])); } const ear = mir(sub(sm(5, ell([52, 87, -2], [21, 21, 8]), ...E), ell([52, 85, 9], [15, 15, 7]), 3)); P.groups[0].f = sm(6, P.groups[0].f, ear); P.paint('c2', mir((x, y, z) => max(ell([52, 85, 8], [16, 16.5, 9])(x, y, z), P.fns.head(x, y, z) < 1 ? 3 : -9)), false);
  belly(P); pads(P, '#55565c'); base(P, { cx: 33, cy: 48, blush: '#f1b2b6' }); P.dome(P.add.glo, '#2a2a2e', P.at(0, 59).p, [0, 0.1, 1], 9.2, 13.5, 9, { seg: 22, ring: 7 }); smile(P, 0, 43, 6, 2.4); P.eyes(23.5, 68, 6.2); P.tag(-30, -22, -22); return P; };
/** 다람쥐: 등까지 말린 큰 꼬리, 도토리 */
C.squirrel = () => { const P = critter({ cheek: 2 }); earT(P, 27, 105, 11.5, 22, { tilt: 12, t: 5 }); P.paint('c2', (x, y, z) => z < 2 ? 9 : max((y - (55 - 3 * clamp((14 - abs(x)) / 14) + 3 * clamp((abs(x) - 24) / 16))) * 0.9, 26 - y)); muzzle(P, 'c2', 49.5, 42, [15, 10, 12], { pair: 1 }); belly(P); pads(P, 'c:-0.35');
  const tl = bend([[0, -28, -30], [0, -24, -56], [0, 14, -72], [0, 58, -70], [0, 82, -56], [0, 76, -42]], [10, 20, 25, 23, 17, 9], 14); P.part('c', tl, 2.5); P.paint('c:-0.35', (x, y, z) => max(abs(x) - 5 + 0.0 * y, tl(x, y, z) - 2, z + 52)); P.paint('c:-0.35', (x, y, z) => max(mir((a) => abs(a - 9) - 3)(x, y, z), z + 8, y - 30, tl(x, y, z) < 1 ? 9 : -9, -y - 20));
  base(P, { cx: 35, cy: 49 }); P.nose(0, 56, 4.2, { w: 1.3 }); mouth(P, 52, { drop: 2.8, w: 7 }); P.eyes(20, 68.5, 7); P.part('#a8703a', ell([0, -5, 46], [9, 10, 9]), 0); P.part('#6b4526', sm(2, (x, y, z) => max(ell([0, -2, 46], [11, 11, 11])(x, y, z), -1 - y), cap([0, 8, 46], [0, 12, 46], 1.8)), 0); P.tag(-30, -22, -22); return P; };
/** 고슴도치: 앞은 부드럽고 등은 촘촘한 가시 */
C.hedgehog = () => { const P = new Plush({ tris: 4600, k: 4, floor: -46 }); const head = sm(12, ell([0, 56, 6], [45, 41, 41]), ell([0, 48, 40], [13, 11, 20])); const body = ell([0, 2, 0], [44, 44, 41]); const arm = mir(sm(4, cap([30, 16, 8], [42, -4, 20], 10, 10.5), ell([42, -6, 22], 11))); const leg = mir(ell([20, -38, 15], [14.5, 11, 20])); P.fns = { head, body, arm, leg };
  P.part('c2', sm(4, sm(5, body, head), arm, leg)); const coat = sm(10, ell([0, 60, -9], [51, 46, 42]), ell([0, 6, -10], [50, 46, 40])); P.part('c', (x, y, z) => max(coat(x, y, z), z - 14 - 6 * sin(y * 0.55) * 0.4 + 0.18 * max(0, 60 - y) * 0 + (y > 80 ? -(y - 80) * 0.9 : 0), -38 - y), 1.5);
  const inC = (p) => max(coat(...p)); fib(420, (d, i) => { const hd = i % 2; const c = hd ? [0, 60, -9] : [0, 8, -10]; const h = P.hit([c[0] + d[0] * 130, c[1] + d[1] * 130, c[2] + d[2] * 130], [-d[0], -d[1], -d[2]]); if (!h || h.p[2] > 12 + (h.p[1] > 80 ? (h.p[1] - 80) * 0.9 : 0) || h.p[1] < -34) return; if (abs(inC(h.p)) > 2) return; if (hd ? h.p[1] < 32 : h.p[1] > 30) return; const n = h.n; P.spike(P.add.fab, i % 5 ? 'c' : 'c:-0.2', h.p.map((v, k) => v - n[k] * 1.5), [n[0], n[1] + 0.25, n[2] - 0.45], 3.6, 17, { tip: 'c:0.38', seg: 4 }); });
  P.part('c2', mir(sub(ell([34, 88, 14], [11, 11, 5]), ell([34, 87, 19], [7, 7, 4]), 1)), 2); P.blush('#f1a7a7', cheeks(30, 47, 10)); P.dome(P.add.glo, '#1b1512', [0, 52, 59.5], [0, 0.25, 1], 6, 5.4, 5.4, { cover: 120 }); smile(P, 0, 41, 6, 2.6); P.eyes(18, 64, 6.4); return P; };
/** 양: 곱슬 털, 늘어진 귀 */
C.sheep = () => { const P = new Plush({ tris: 7600, k: 2, floor: -48, cell: 1.9 }); const face = sm(10, ell([0, 62, 10], [37, 39, 37]), ell([0, 50, 26], [24, 19, 22])); const curls = []; const c0 = [0, 1, -1]; fib(58, (d) => { if (d[2] > 0.72 && d[1] > -0.2 && d[1] < 0.5 && false) return; curls.push(ell([c0[0] + d[0] * 41, c0[1] + d[1] * 37, c0[2] + d[2] * 38], 11.5)); }); const wool = sm(3.5, ell(c0, [42, 39, 40]), ...curls); const cap_ = []; fib(64, (d) => { if (d[1] < (d[2] < -0.15 ? -0.75 : 0.18) || (d[2] > 0.45 && d[1] < 0.72)) return; cap_.push(ell([d[0] * 32, 65 + d[1] * 35, 5 + d[2] * 33], 10.5)); }); cap_.push((x, y, z) => max(ell([0, 64, 2], [36, 38, 36])(x, y, z), z + 6));
  P.fns = { head: face, body: wool, arm: () => 9, leg: () => 9 }; P.part('c', sm(3, wool, ...cap_)); P.part('c2', sm(4, face, mir(sub(ell([48, 72, 2], [19, 8, 11], [0, 10, -20]), ell([49, 70, 10], [13, 5, 6], [0, 10, -20]), 2))), 1); P.part('c2', mir(ell([21, -40, 16], [13, 10, 17])), 2); P.part('c2', mir(ell([43, -2, 20], [9.5, 11, 10])), 2); P.part('c', ell([0, -8, -46], 11), 3);
  P.paint('#f2a7ad', mir((x, y, z) => max(ell([49, 70, 10], [13, 5, 7], [0, 10, -20])(x, y, z), 41 - x)), false, true); P.blush('#f4aab3', cheeks(25, 50, 9)); P.nose(0, 56, 4, { col: '#c98a8f', soft: 1, w: 1.5 }); mouth(P, 53, { drop: 3, w: 6.5 }); P.eyes(16, 67, 6.4); P.staff(26, 2); return P; };
/** 병아리: 달걀 몸, 작은 날개, 세 발가락 */
C.chick = () => { const P = new Plush({ tris: 4600, k: 4, floor: -46.5 }); const body = sm(16, ell([0, -2, 0], [51, 43, 48]), ell([0, 56, 4], [41, 40, 40])); P.fns = { head: body, body, arm: () => 9, leg: () => 9 }; P.part('c', sm(4, body, bend([[0, 90, 0], [1, 101, -2], [6, 108, -2]], [6, 4.5, 2.5]), bend([[-3, 92, 0], [-8, 101, -1], [-13, 103, -2]], [5, 3.6, 2]), sm(5, ell([0, -2, -48], [13, 8, 14], [30, 0, 0]), ell([0, 4, -52], [9, 6, 12], [40, 0, 0])))); P.part('c:-0.07', mir(sm(4, ell([50, 2, 2], [7, 24, 19], [0, 0, 16]), ell([57, -14, -4], [5, 9, 9], [0, 0, 20]))), 2);
  for (const s of [1]) P.part('c2', mir(sm(2, ell([20, -42, 18], [8, 5, 9]), cap([18, -43, 20], [12, -44, 33], 4, 3.2), cap([20, -43, 20], [21, -44, 36], 4, 3.2), cap([22, -43, 20], [30, -44, 32], 4, 3.2))), 1.5); P.paint('c:0.45', (x, y, z) => z < 0 ? 9 : (hypot(x / 29, (y + 10) / 27) - 1) * 25, true); P.part('c2', sm(1.5, ell([0, 55.5, 46], [9.5, 4.6, 9], [12, 0, 0]), ell([0, 51, 44], [7, 3, 7], [-8, 0, 0])), 0.8); P.blush('#f6a27c', cheeks(25, 50, 9, 0.8)); P.eyes(17, 64, 6.2); P.tag(-36, -14, -28); P.staff(28, 0); return P; };
/** 펭귄: 이마가 뾰족한 하얀 얼굴, 지느러미 날개 */
C.penguin = () => { const P = new Plush({ tris: 4800, k: 4, floor: -47 }); const body = sm(14, ell([0, -2, 0], [47, 46, 43]), ell([0, 59, 2], [46, 43, 43])); P.fns = { head: body, body, arm: () => 9, leg: () => 9 }; P.part('c', sm(4, body, ell([0, -30, -38], [10, 8, 14]), cap([0, 98, 2], [4, 107, -3], 4, 2))); P.part('c', mir(sm(4, ell([50, 4, 2], [6.5, 27, 16], [0, 0, 17]), ell([57, -18, 2], [5, 10, 10], [0, 0, 22]))), 2); P.part('#f39a35', mir(sm(2, ell([20, -42, 18], [12, 5.5, 14]), cap([14, -43, 24], [11, -44, 33], 4.5, 4), cap([20, -43, 24], [20, -44, 36], 4.5, 4), cap([26, -43, 24], [29, -44, 32], 4.5, 4))), 1.5);
  P.paint('c2', (x, y, z) => z < 4 ? 9 : min((hypot((abs(x) - 15) / 20, (y - 62) / 20) - 1) * 18, (hypot(x / 26, (y - 50) / 17) - 1) * 17)); P.paint('c2', (x, y, z) => z < 4 ? 9 : (hypot(x / 34, (y + 10) / 38) - 1) * 33); P.part('#f39a35', sm(1.5, ell([0, 56, 46], [9, 4.6, 9], [10, 0, 0]), ell([0, 51.8, 44.5], [6.6, 3, 7], [-6, 0, 0])), 0.8); P.blush('#f2a3ac', cheeks(25, 50, 8, 0.8)); P.eyes(16.5, 66, 6.5); P.tag(-32, -18, -26); P.staff(29, 2); return P; };
/** 개구리: 머리 위로 솟은 눈, 긴 입 */
C.frog = () => { const P = critter({ head: [57, 39, 46], cheek: 1 }); P.groups[0].f = sm(8, P.groups[0].f, mir(ell([30, 92, 8], [20, 20, 19]))); belly(P, 'c2', { w: 28 }); P.paint('c2', (x, y, z) => max((y - (48.2 - 3.2 * (1 - (x / 40) ** 2))) * 0.9, 27 - y, 12 - z)); P.paint('c:-0.2', un(ell([16, 101, -12], 7), ell([-10, 104, -6], 5), ell([-30, 78, -32], 8), ell([12, 84, -40], 9), ell([30, 62, -38], 6), ell([-14, 56, -46], 6), ell([20, 18, -32], 8), ell([-16, 8, -38], 7), ell([6, -10, -38], 6)));
  for (const s of [-1, 1]) for (const e of [-8, 0, 8]) P.groups[0].f = sm(2, P.groups[0].f, ell([s * 22 + e * 1.15, -41.5, 36 - abs(e) * 0.35], [4.6, 4.4, 5])); P.blush('#f3a6a0', cheeks(40, 55, 9, 0.8)); const q = []; for (let i = 0; i <= 16; i++) { const t = i / 8 - 1; q.push([t * 32, 51 - 6 * (1 - t * t)]); } P.thread('#6b2f33', q, 1.1, { steps: 1 }); for (const s of [-1, 1]) { const h = P.at(s * 5, 62); P.dome(P.add.fab, 'c:-0.55', h.p, h.n, 1.5, 1.1, 0.7, { seg: 8, ring: 2 }); } P.eyes(30, 95, 7.6, { white: 1.75, turn: 0.35, tall: 1.06 }); P.staff(28, 3); return P; };
/** 돼지: 둥근 코, 접힌 귀, 말린 꼬리 */
C.pig = () => { const P = critter({ cheek: 3, fat: 2 }); const R = [38, 4, -28]; P.part('c2', mir(xf(sm(4, ell([0, 0, 0], [13, 17, 5]), ell([0, 12, 3], [7, 10, 4])), [35, 99, 8], R)), 3); P.part('c2', sub(sm(2, cyl([0, 55, 50], 16, 15, 7, 4, [84, 0, 0]), ell([0, 55, 49], [18, 14, 7])), mir(ell([5.8, 55.5, 59], [2.6, 4, 5])), 1), 1.5); const t = []; const rs = []; for (let i = 0; i <= 9; i++) { const a = i / 9 * 2.6 * PI; t.push([cos(a) * 7, -8 + i * 1.2 + sin(a) * 7, -38 - i * 1.7]); rs.push(3.4 - i * 0.12); } P.part('c2', bend(t, rs, 1), 2); pads(P, 'c2', { dx: 1 }); P.paint('c:0.3', (x, y, z) => (z < 0 || y > 30 ? 9 : (hypot(x / 26, (y + 9) / 28) - 1) * 24), true); base(P, { cx: 36, cy: 53, blush: '#f08ca0' }); smile(P, 0, 36.5, 7, 2.6, { col: '#8f3d52' }); P.eyes(21, 73, 6.8); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
/** 판다 */
C.panda = () => { const P = critter({ cheek: 2, armC: 'c2', legC: 'c2' }); P.part('c2', mir(sub(ell([35, 97, -3], [17.5, 17.5, 8], [6, 10, -30]), ell([35, 96, 6], [11, 11, 6], [6, 10, -30]), 2)), 3); P.paint('c2', (x, y, z) => P.fns.head(x, y, z) < 1.5 ? 9 : max(abs(y - 15 - 0.0015 * z * z) - 9.5, -P.fns.head(x, y, z) + 1)); P.paint('c2', (x, y, z) => z < 6 ? 9 : mir((a, b) => { const u = a - 20.5, v = b - 65; const X = u * 0.87 + v * 0.5, Y = v * 0.87 - u * 0.5; return (hypot(X / 11.5, Y / 15.5) - 1) * 11; })(x, y, z)); P.part('c', ell([0, -14, -36], 11), 5); muzzle(P, 'c', 49, 42, [16, 11, 11]); base(P, { cx: 36, cy: 47 }); P.nose(0, 56, 5.8, { w: 1.4 }); mouth(P, 51, { drop: 4 }); P.eyes(19, 67, 6.2, { col: '#0c0b0c' }); pads(P, '#8c8288'); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
/** 공룡: 둥근 주둥이, 등줄기 돌기, 굵은 꼬리 */
C.dino = () => { const P = critter({ head: [47, 43, 46] }); P.groups[0].f = sm(12, P.groups[0].f, ell([0, 49, 38], [30, 20, 27])); const tl = bend([[0, -16, -24], [0, -26, -48], [0, -32, -74], [0, -24, -98]], [24, 18, 11, 4], 16); P.groups[0].f = sm(12, P.groups[0].f, tl); const sp = []; for (const [y, z, r, a] of [[112, 0, 9, 0], [103, -24, 11, -35], [82, -43, 11, -70], [34, -33, 9, -75], [14, -38, 10, -80], [-6, -48, 10, -60], [-16, -68, 8, -50], [-20, -86, 6, -35]]) sp.push(xf(sm(2, ell([0, 0, 0], [3.8, r, r]), cap([0, 0, 0], [0, r * 1.25, 0], 4, 1.8)), [0, y, z], [a, 0, 0])); P.part('#f0a85a', un(...sp), 1.5); belly(P, 'c2', { w: 27 }); P.paint('c:-0.16', un(mir(ell([36, 88, -22], 7)), mir(ell([46, 70, -18], 5)), mir(ell([30, 72, -38], 6)), mir(ell([30, 14, -28], 7)), mir(ell([38, -8, -24], 6)), mir(ell([22, -10, -44], 5)), mir(ell([16, -28, -60], 5)))); P.blush('#f0a19a', cheeks(36, 60, 8.5, 0.75)); for (const s of [-1, 1]) { const h = P.at(s * 7, 59); P.dome(P.add.glo, '#1d2b25', h.p, h.n, 1.9, 2.4, 1, { seg: 10, ring: 3 }); } smile(P, 0, 46, 15, 5, { col: '#2f5a47', r: 1 }); for (const s of [-1, 1]) for (const e of [-7.5, 0, 7.5]) P.part('#f6ecd0', ell([s * 22 + e, -42, 37 - abs(e) * 0.3], [3, 3.4, 3.4]), 0.8); P.eyes(23, 76, 7); P.tag(-32, -20, -20); P.staff(28, 3); return P; };
/** 사슴: 갈라진 뿔, 빨간 코 */
C.reindeer = () => { const P = critter({ legC: '#4a3426' }); P.fns.leg; const E = mir(sub(ell([53, 79, -3], [19, 9, 6], [0, 14, 22]), ell([55, 79, 4], [13, 5.5, 5], [0, 14, 22]), 2)); P.groups[0].f = sm(5, P.groups[0].f, E); P.paint('c2', mir((x, y, z) => max(ell([55, 79, 4], [13.4, 5.9, 6], [0, 14, 22])(x, y, z), 46 - x)), false); P.part('#e9d7b0', mir(sm(3, bend([[20, 103, -5], [25, 122, -7], [36, 141, -6], [37, 156, -3]], [5, 4.4, 4, 3], 2), cap([26, 125, -7], [45, 133, -4], 4, 2.8), cap([29, 131, -7], [17, 148, -5], 3.8, 2.8))), 2); muzzle(P, 'c2', 50, 42, [20.5, 14, 16]); P.paint('c2', (x, y, z) => z < 10 ? 9 : mir((a, b) => (hypot((a - 19) / 6, (b - 86) / 4) - 1) * 4)(x, y, z)); P.paint('c2', un(mir(ell([26, 20, -28], 4)), mir(ell([30, 4, -30], 4)), mir(ell([14, 10, -38], 4)), mir(ell([34, 92, -24], 4)), mir(ell([18, 98, -28], 4.5)))); belly(P); P.part('c2', ell([0, -8, -37], [8, 11, 9], [-20, 0, 0]), 4); base(P, { cx: 36, cy: 52 }); const h = P.at(0, 58); P.dome(P.add.glo, '#e2362f', h.p.map((v, i) => v + [0, 0, 4][i]), [0, 0.2, 1], 10, 9.4, 9.4, { cover: 130, seg: 22, ring: 8 }); mouth(P, 48, { drop: 0, w: 9 }); P.eyes(19.5, 70, 7); P.tag(-30, -22, -22); P.staff(33, 6); return P; };
export default C;
