// 인형 조각 도구: 거리 함수(SDF)로 이어진 몸을 만들고, 색 경계를 따라 자르고, 가벼운 단계(LOD)까지 만들어 저장한다.
// 길이 단위는 mm, 앞은 +z. 쓰는 법: node tools/plush/build.mjs [이름 ...]
import fs from 'fs';
import { pathToFileURL } from 'url';
const MO = process.env.MESHOPT || 'meshoptimizer';
const { MeshoptSimplifier } = await import(MO.includes('/') ? pathToFileURL(MO).href : MO);
await MeshoptSimplifier.ready;

const { sqrt, abs, max, min, sin, cos, PI, hypot, floor, ceil, round, exp } = Math;
export const clamp = (v, a = 0, b = 1) => (v < a ? a : v > b ? b : v);
export const sstep = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
const D2R = PI / 180;

// --- 모양 ---------------------------------------------------------------------
export function rotM([x, y, z]) { // 고도처럼 YXZ 순서 (도)
  const a = x * D2R, b = y * D2R, c = z * D2R;
  const cx = cos(a), sx = sin(a), cy = cos(b), sy = sin(b), cz = cos(c), sz = sin(c);
  return [cy * cz + sy * sx * sz, -cy * sz + sy * sx * cz, sy * cx, cx * sz, cx * cz, -sx, -sy * cz + cy * sx * sz, sy * sz + cy * sx * cz, cy * cx];
}
export const mul = (m, v) => [m[0] * v[0] + m[1] * v[1] + m[2] * v[2], m[3] * v[0] + m[4] * v[1] + m[5] * v[2], m[6] * v[0] + m[7] * v[1] + m[8] * v[2]];
/** 옮기고 돌리기 (모양은 원점 기준) */
export const xf = (f, [px, py, pz], r) => {
  if (!r) return (x, y, z) => f(x - px, y - py, z - pz);
  const m = rotM(r);
  return (x, y, z) => { x -= px; y -= py; z -= pz; return f(m[0] * x + m[3] * y + m[6] * z, m[1] * x + m[4] * y + m[7] * z, m[2] * x + m[5] * y + m[8] * z); };
};
const ell0 = (a, b, c) => { const A = 1 / a, B = 1 / b, C = 1 / c, mn = min(a, b, c); return (x, y, z) => { const u = x * A, v = y * B, w = z * C; const k0 = sqrt(u * u + v * v + w * w); const k1 = sqrt(u * u * A * A + v * v * B * B + w * w * C * C); return k1 < 1e-9 ? -mn : k0 * (k0 - 1) / k1; }; };
export const ell = (p, r, rot) => xf(ell0(...(Array.isArray(r) ? r : [r, r, r])), p, rot);
/** 둥근 막대: a에서 b로, 굵기 ra → rb */
export const cap = (a, b, ra, rb = ra) => {
  const bx = b[0] - a[0], by = b[1] - a[1], bz = b[2] - a[2], L = bx * bx + by * by + bz * bz;
  return (x, y, z) => { x -= a[0]; y -= a[1]; z -= a[2]; const h = clamp((x * bx + y * by + z * bz) / L); x -= bx * h; y -= by * h; z -= bz * h; return sqrt(x * x + y * y + z * z) - (ra + (rb - ra) * h); };
};
/** 굽은 막대: 점을 잇는다 */
export const bend = (pts, rs, k = 2) => { const fs_ = []; for (let i = 0; i + 1 < pts.length; i++) fs_.push(cap(pts[i], pts[i + 1], rs[i], rs[i + 1])); return sm(k, ...fs_); };
export const box = (p, h, r, rot) => xf((x, y, z) => { const a = abs(x) - h[0] + r, b = abs(y) - h[1] + r, c = abs(z) - h[2] + r; return hypot(max(a, 0), max(b, 0), max(c, 0)) + min(max(a, b, c), 0) - r; }, p, rot);
/** 원기둥 · 원뿔대 (y축) */
export const cyl = (p, r0, r1, h, rd = 1, rot) => xf((x, y, z) => { const t = clamp((y + h) / (2 * h)); const R = r0 + (r1 - r0) * t; const a = hypot(x, z) - R + rd, b = abs(y) - h + rd; return hypot(max(a, 0), max(b, 0)) + min(max(a, b), 0) - rd; }, p, rot);
export const torus = (p, R, r, rot) => xf((x, y, z) => hypot(hypot(x, z) - R, y) - r, p, rot);
export const smin = (a, b, k) => { const h = max(k - abs(a - b), 0) / k; return min(a, b) - h * h * k * 0.25; };
export const sm = (k, ...f) => (f.length === 1 ? f[0] : (x, y, z) => { let d = f[0](x, y, z); for (let i = 1; i < f.length; i++) d = smin(d, f[i](x, y, z), k); return d; });
export const un = (...f) => (x, y, z) => { let d = 1e9; for (const g of f) { const v = g(x, y, z); if (v < d) d = v; } return d; };
export const sub = (a, b, k = 2) => (x, y, z) => -smin(-a(x, y, z), b(x, y, z), k);
export const mir = f => (x, y, z) => f(abs(x), y, z);
export const grow = (f, e) => (x, y, z) => f(x, y, z) - e;
export const fib = (n, cb) => { for (let i = 0; i < n; i++) { const y = 1 - 2 * (i + 0.5) / n, r = sqrt(1 - y * y), a = i * 2.39996; cb([cos(a) * r, y, sin(a) * r], i); } };
export const norm = v => { const l = hypot(...v) || 1; return [v[0] / l, v[1] / l, v[2] / l]; };
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

// --- 인형 하나 -------------------------------------------------------------------
export class Plush {
  constructor(o = {}) {
    this.k = o.k ?? 3; this.cell = o.cell ?? 1.9; this.tris = o.tris ?? 7000; this.floor = o.floor; this.seam = o.seam ?? 0.55;
    this.groups = []; this.paints = []; this.pal = []; this.soft = { blush: null, blushW: null, tone: null, toneW: null };
    this.add = { fab: mk(), glo: mk(), staff: mk() };
  }
  p(e) { let i = this.pal.indexOf(e); if (i < 0) { i = this.pal.length; this.pal.push(e); } return i; }
  /** 몸 조각: 같은 색끼리 한 덩이. k: 다른 덩이와 이어지는 둥근 정도 */
  part(col, f, k = this.k) { this.groups.push({ c: this.p(col), f, k }); return this; }
  /** 색 무늬: q < 0 인 곳. seam: 경계를 따라 파인 재봉선. any: 다른 덩이(주둥이 · 부리 …) 위에도 칠한다 */
  paint(col, q, seam = true, any = false) { this.paints.push({ c: this.p(col), q, seam, any }); return this; }
  blush(col, w) { this.soft.blush = this.p(col); this.soft.blushW = w; return this; }
  tone(col, w) { this.soft.tone = this.p(col); this.soft.toneW = w; return this; }
  raw(x, y, z) { const g = this.groups; let d = g[0].f(x, y, z); for (let i = 1; i < g.length; i++) { const e = g[i].f(x, y, z); d = g[i].k > 0 ? smin(d, e, g[i].k) : min(d, e); } if (this.floor !== undefined) { const b = this.floor - y; d = -smin(-d, -b, 3); } return d; }
  d(x, y, z) {
    let d = this.raw(x, y, z);
    if (this.seam > 0 && d < 3 && d > -3) { let s = 0; for (const p of this.paints) if (p.seam) { const q = p.q(x, y, z); if (q < 3 && q > -3) { const e = exp(-q * q / 1.1); if (e > s) s = e; } } d += s * this.seam; }
    return d;
  }
  n(x, y, z, e = 0.35) { const g = [this.d(x + e, y, z) - this.d(x - e, y, z), this.d(x, y + e, z) - this.d(x, y - e, z), this.d(x, y, z + e) - this.d(x, y, z - e)]; return norm(g); }
  /** 바깥에서 몸 쪽으로 쏘아 닿는 자리 */
  hit(o, dir, far = 260) { dir = norm(dir); let t = 0; for (let i = 0; i < 400; i++) { const p = [o[0] + dir[0] * t, o[1] + dir[1] * t, o[2] + dir[2] * t]; const d = this.raw(...p); if (d < 0.02) return { p, n: norm([this.raw(p[0] + .5, p[1], p[2]) - this.raw(p[0] - .5, p[1], p[2]), this.raw(p[0], p[1] + .5, p[2]) - this.raw(p[0], p[1] - .5, p[2]), this.raw(p[0], p[1], p[2] + .5) - this.raw(p[0], p[1], p[2] - .5)]) }; t += max(d * 0.7, 0.03); if (t > far) break; } return null; }
  /** 앞(+z)에서 본 x, y 자리 */
  at(x, y) { const h = this.hit([x, y, 150], [0, 0, -1]); if (!h) throw new Error(`no surface at ${x}, ${y}`); return h; }

  // --- 붙이는 것들 ---
  dome(m, col, p, n, rx, ry, rz, o = {}) { // 반들거리는 눈 · 코: 표면에 박힌 둥근 뚜껑
    const seg = o.seg ?? 18, ring = o.ring ?? 7; const c = this.p(col); const z = norm(n); let x = norm(cross(o.up ?? [0, 1, 0], z)); const y = cross(z, x); if (o.roll) { const a = o.roll * D2R, cx = cos(a), sx = sin(a); const x2 = x.map((v, i) => v * cx + y[i] * sx); for (let i = 0; i < 3; i++) y[i] = y[i] * cx - x[i] * sx; x = x2; }
    const b = m.v.length / 3; const sh = o.shape ?? (() => 1);
    const put = (u, v, w) => { const P = [0, 1, 2].map(i => p[i] + x[i] * u * rx + y[i] * v * ry + z[i] * (w * rz + (o.out ?? 0))); const N = norm([0, 1, 2].map(i => x[i] * u / rx + y[i] * v / ry + z[i] * w / rz)); m.v.push(...P); m.n.push(...N); m.c.push(c, 0, o.tone ? clamp(o.tone(u, v)) * 255 : 0, 255); };
    put(0, 0, 1); const A = (o.cover ?? 100) * D2R;
    for (let i = 1; i <= ring; i++) { const f = A * i / ring; for (let j = 0; j < seg; j++) { const t = 2 * PI * j / seg, s = sin(f) * sh(t); put(cos(t) * s, sin(t) * s, cos(f)); } }
    for (let j = 0; j < seg; j++) m.i.push(b, b + 1 + (j + 1) % seg, b + 1 + j); // 고도는 시계 방향이 앞면
    for (let i = 0; i < ring - 1; i++) for (let j = 0; j < seg; j++) { const a0 = b + 1 + i * seg + j, a1 = b + 1 + i * seg + (j + 1) % seg, b0 = a0 + seg, b1 = a1 + seg; m.i.push(a0, a1, b0, a1, b1, b0); }
  }
  tube(m, col, pts, r, o = {}) { // 실 · 수염 · 가지: 점을 잇는 둥근 줄
    const seg = o.seg ?? 6, c = this.p(col), b = m.v.length / 3, n = pts.length; const R = i => (Array.isArray(r) ? r[i] : r); let up = o.up ?? [0, 0, 1];
    for (let i = 0; i < n; i++) { const a = pts[max(0, i - 1)], e = pts[min(n - 1, i + 1)]; const t = norm([e[0] - a[0], e[1] - a[1], e[2] - a[2]]); let x = cross(up, t); if (hypot(...x) < 0.05) x = cross([1, 0, 0.1], t); x = norm(x); const y = cross(t, x); up = y;
      for (let j = 0; j < seg; j++) { const g = 2 * PI * j / seg; const N = [0, 1, 2].map(k => x[k] * cos(g) + y[k] * sin(g)); m.v.push(...[0, 1, 2].map(k => pts[i][k] + N[k] * R(i))); m.n.push(...N); m.c.push(c, 0, 0, o.ao ?? 255); } }
    for (let i = 0; i < n - 1; i++) for (let j = 0; j < seg; j++) { const a0 = b + i * seg + j, a1 = b + i * seg + (j + 1) % seg; m.i.push(a0, a0 + seg, a1, a1, a0 + seg, a1 + seg); }
    for (const [e, s] of [[0, 1], [n - 1, -1]]) for (let j = 1; j < seg - 1; j++) { const q = b + e * seg; s > 0 ? m.i.push(q, q + j, q + j + 1) : m.i.push(q, q + j + 1, q + j); }
  }
  /** 표면에 놓은 자수 줄: [x, y]들, 앞에서 본다 */
  thread(col, xy, r = 0.8, o = {}) { const P = spline(xy, o.steps ?? 4).map(([x, y]) => { const h = this.at(x, y); return h.p.map((v, i) => v + h.n[i] * r * (o.lift ?? 0.25)); }); this.tube(o.mesh ?? this.add.fab, col, P, r, { seg: 5, ...o }); return this; }
  slab(m, col, p, h, rot, o = {}) { // 얇은 상자 (꼬리표 · 출입증)
    const R = typeof rot === 'function' ? rot : null, M = R ? null : rotM(rot ?? [0, 0, 0]); const c = this.p(col); const tf = v => (R ? R(v) : mul(M, v));
    for (const [ax, s] of [[0, 1], [0, -1], [1, 1], [1, -1], [2, 1], [2, -1]]) { const u = (ax + 1) % 3, w = (ax + 2) % 3; const N = [0, 0, 0]; N[ax] = s; const b = m.v.length / 3; for (const [i, j] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { const q = [0, 0, 0]; q[ax] = s * h[ax]; q[u] = i * h[u]; q[w] = j * h[w]; const t = tf(q); m.v.push(p[0] + t[0], p[1] + t[1], p[2] + t[2]); m.n.push(...tf(N)); m.c.push(c, 0, 0, 255); } s > 0 ? m.i.push(b, b + 2, b + 1, b, b + 3, b + 2) : m.i.push(b, b + 1, b + 2, b, b + 2, b + 3); }
  }
  spike(m, col, p, dir, r, h, o = {}) { // 가시 하나 (모난 뿔)
    const seg = o.seg ?? 5, c = this.p(col), c1 = this.p(o.tip ?? col), b = m.v.length / 3; const z = norm(dir), x = norm(cross(abs(z[1]) > 0.9 ? [1, 0, 0] : [0, 1, 0], z)), y = cross(z, x);
    for (let j = 0; j < seg; j++) { const g = 2 * PI * j / seg, N = [0, 1, 2].map(k => x[k] * cos(g) + y[k] * sin(g)); m.v.push(...[0, 1, 2].map(k => p[k] + N[k] * r)); m.n.push(...norm([0, 1, 2].map(k => N[k] * h + z[k] * r))); m.c.push(c, 0, 0, 150); m.v.push(...[0, 1, 2].map(k => p[k] + N[k] * r * 0.45 + z[k] * h * 0.6)); m.n.push(...norm([0, 1, 2].map(k => N[k] * h + z[k] * r))); m.c.push(c1, 0, 0, 255); }
    m.v.push(...[0, 1, 2].map(k => p[k] + z[k] * h)); m.n.push(...z); m.c.push(c1, 0, 0, 255); const t = b + seg * 2;
    for (let j = 0; j < seg; j++) { const a = b + j * 2, d = b + ((j + 1) % seg) * 2; m.i.push(a, a + 1, d, d, a + 1, d + 1, a + 1, t, d + 1); }
  }

  /** 눈: 반들거리는 단추 눈 한 쌍, 안쪽이 살짝 밝은 홍채와 반짝임 */
  eyes(x, y, r = 7, o = {}) {
    for (const s of o.one ? [o.one] : [-1, 1]) { const h = this.at(s * x, y); const n = norm([h.n[0] * (o.turn ?? 0.75), h.n[1] * 0.6, h.n[2] + 0.15]); const G = this.add.glo; const ry = r * (o.tall ?? 1.14);
      if (o.white) this.dome(G, '#fbfaf6', h.p, n, r * o.white, ry * o.white, r * 0.55, { seg: 20, ring: 5 });
      const off = o.white ? r * 0.3 : 0; const q = h.p.map((v, i) => v + n[i] * (off - r * 0.06));
      this.soft.tone ??= null; this.dome(G, o.col ?? '#17130f', q, n, r, ry, r * 0.62, { seg: 20, ring: 6 });
      const X = norm(cross([0, 1, 0], n)), Y = cross(n, X); const on = (u, v) => { const w = sqrt(max(0, 1 - u * u - v * v)); return q.map((c, i) => c + X[i] * u * r + Y[i] * v * ry + n[i] * (w * r * 0.62)); }; const nn = (u, v) => norm([0, 1, 2].map(i => X[i] * u / r + Y[i] * v / ry + n[i] * sqrt(max(0, 1 - u * u - v * v)) / (r * 0.62)));
      this.dome(G, '#ffffff', on(0.3, 0.42), nn(0.3, 0.42), r * 0.27, r * 0.3, r * 0.07, { seg: 10, ring: 2 }); this.dome(G, '#cfd8e6', on(-0.36, -0.42), nn(-0.36, -0.42), r * 0.13, r * 0.13, r * 0.05, { seg: 8, ring: 2 }); }
    return this;
  }
  nose(x, y, r, o = {}) { const h = this.at(x, y); this.dome(o.soft ? this.add.fab : this.add.glo, o.col ?? '#2a1a14', h.p, norm([0, h.n[1] + 0.25, h.n[2] + 0.5]), r * (o.w ?? 1.35), r, r * (o.deep ?? 0.8), { seg: 20, ring: 6, shape: o.shape ?? (t => 1 - 0.16 * max(0, -sin(t)) * (1 - 0.0 * abs(cos(t))) + 0.0) }); return this; }
  tag(x, y, z) { const h = this.hit([x * 4, y, z * 4], [-x, 0, -z]); const yaw = Math.atan2(h.n[0], h.n[2]) / D2R; const o = h.p.map((v, i) => v + h.n[i] * 1.6 - (i === 1 ? 3 : 0)); this.slab(this.add.fab, '#f4f3ee', o, [4.5, 7, 0.45], [10, yaw + 22, 0]); this.slab(this.add.fab, '#d8434b', [o[0], o[1] + 2.5, o[2]], [5, 2.2, 1.2], [10, yaw + 22, 0]); return this; }
  /** 운영진 목걸이와 출입증 (따로 저장해서 운영진만 붙인다) */
  staff(y0, y1, w = 15) { const S = this.add.staff; const top = y0, c = this.hit([0, y1, 150], [0, 0, -1]); let zm = c.p[2]; for (const u of [-10, 0, 10]) for (const v of [-12, -4, 6, 13]) { const h = this.hit([u, y1 + v, 150], [0, 0, -1]); if (h && v < 10) zm = max(zm, h.p[2] + min(0, c.n[1] * v) ); } const z0 = zm + 1.6;
    for (const s of [-1, 1]) { const P = []; for (let i = 0; i <= 8; i++) { const t = i / 8; const x = s * (w * (1 - t) + 1.5 * t), y = top + (y1 + 15 - top) * t; const h = this.hit([x, y, 150], [0, 0, -1]); P.push([x, y, (h ? h.p[2] : z0) + 0.9]); } this.tube(S, '#1f2d4d', P, 1.5, { seg: 6 }); }
    const tilt = Math.asin(clamp(c.n[1], -0.35, 0.35)) / D2R; const R = [-tilt, 0, 0]; const M = rotM(R); const at = v => { const q = mul(M, v); return [q[0], q[1] + y1, q[2] + z0]; };
    this.slab(S, '#c9ccd2', at([0, 16.5, 0.2]), [2.2, 2, 1], R); this.slab(S, '#fbfaf6', at([0, 0, 0]), [12, 15, 0.9], R); this.slab(S, '#2f5fb3', at([0, 10.8, 0.15]), [12.05, 4.2, 0.95], R); this.slab(S, '#c9d3df', at([-5.5, -1.5, 0.25]), [4, 5, 0.9], R); this.slab(S, '#8c95a3', at([4.5, 1, 0.25]), [4.2, 0.8, 0.9], R); this.slab(S, '#8c95a3', at([4.5, -2.5, 0.25]), [4.2, 0.8, 0.9], R); this.slab(S, '#b9c0ca', at([0, -10, 0.25]), [9, 1, 0.9], R); return this; }

  // --- 그물 만들기 ---
  build(lo, hi) {
    const c = this.cell, N = [0, 1, 2].map(i => ceil((hi[i] - lo[i]) / c) + 1); const [nx, ny, nz] = N, id = (i, j, k) => i + nx * (j + ny * k); const F = new Float32Array(nx * ny * nz).fill(1e3);
    // 성긴 칸에서 먼 곳은 건너뛴다
    const B = 4; for (let K = 0; K < nz; K += B) for (let J = 0; J < ny; J += B) for (let I = 0; I < nx; I += B) { const m = this.raw(lo[0] + (I + 1.5) * c, lo[1] + (J + 1.5) * c, lo[2] + (K + 1.5) * c); if (abs(m) > c * B * 1.9) { if (m < 0) for (let k = K; k < min(nz, K + B); k++) for (let j = J; j < min(ny, J + B); j++) for (let i = I; i < min(nx, I + B); i++) F[id(i, j, k)] = -1e3; continue; } for (let k = K; k < min(nz, K + B); k++) for (let j = J; j < min(ny, J + B); j++) for (let i = I; i < min(nx, I + B); i++) F[id(i, j, k)] = this.d(lo[0] + i * c, lo[1] + j * c, lo[2] + k * c); }
    const V = [], vi = new Int32Array(F.length).fill(-1); const E = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]];
    for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) { let m = 0; const f = []; for (let q = 0; q < 8; q++) { const v = F[id(i + (q & 1), j + (q >> 1 & 1), k + (q >> 2))]; f.push(v); if (v < 0) m++; } if (m === 0 || m === 8) continue; let s = [0, 0, 0], n = 0; for (const [a, b] of E) if (f[a] < 0 !== f[b] < 0) { const t = f[a] / (f[a] - f[b]); for (let x = 0; x < 3; x++) { const A = a >> x & 1, Bb = b >> x & 1; s[x] += A + (Bb - A) * t; } n++; } let p = [lo[0] + (i + s[0] / n) * c, lo[1] + (j + s[1] / n) * c, lo[2] + (k + s[2] / n) * c]; p = this.proj(p, c * 0.9); vi[id(i, j, k)] = V.length; V.push(p); }
    const T = []; const quad = (a, b, c_, d, f) => { if (min(a, b, c_, d) < 0) return; const A = V[a], C = V[c_], Bp = V[b], D = V[d]; const s1 = hypot(A[0] - C[0], A[1] - C[1], A[2] - C[2]), s2 = hypot(Bp[0] - D[0], Bp[1] - D[1], Bp[2] - D[2]); const t = s1 < s2 ? [[a, b, c_], [a, c_, d]] : [[b, c_, d], [b, d, a]]; for (const q of t) T.push(f ? [q[0], q[2], q[1]] : q); };
    for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) { const a = F[id(i, j, k)] < 0; if (a !== F[id(i + 1, j, k)] < 0) quad(vi[id(i, j - 1, k - 1)], vi[id(i, j, k - 1)], vi[id(i, j, k)], vi[id(i, j - 1, k)], a); if (a !== F[id(i, j + 1, k)] < 0) quad(vi[id(i - 1, j, k - 1)], vi[id(i - 1, j, k)], vi[id(i, j, k)], vi[id(i, j, k - 1)], a); if (a !== F[id(i, j, k + 1)] < 0) quad(vi[id(i - 1, j - 1, k)], vi[id(i, j - 1, k)], vi[id(i, j, k)], vi[id(i - 1, j, k)], a); }
    // 색 층: 덩이와 무늬마다 경계를 따라 자른다
    let L = T.map(() => this.groups[0].c), K = T.map(() => 0); let tr = T; const layers = []; const G = this.groups; for (let g = 1; g < G.length; g++) if (G[g].c !== G[0].c) layers.push({ part: 1, c: G[g].c, q: (x, y, z) => { let o = 1e9; for (let h = 0; h < G.length; h++) if (h !== g) o = min(o, G[h].f(x, y, z)); return G[g].f(x, y, z) - o; } }); for (const p of this.paints) layers.push(p);
    for (const ly of layers) { const Q = V.map(p => ly.q(...p)); const cut = new Map(); const snap = new Map();
      const key = (a, b) => (a < b ? a * 4194304 + b : b * 4194304 + a); const root = (a, b) => { const k = key(a, b); if (cut.has(k)) return cut.get(k); let A = V[a], Bq = V[b], qa = Q[a]; let l = 0, h = 1; for (let i = 0; i < 9; i++) { const m = (l + h) / 2; const q = ly.q(A[0] + (Bq[0] - A[0]) * m, A[1] + (Bq[1] - A[1]) * m, A[2] + (Bq[2] - A[2]) * m); if (q < 0 === qa < 0) l = m; else h = m; } const t = (l + h) / 2; const p = this.proj([0, 1, 2].map(i => A[i] + (Bq[i] - A[i]) * t), 0.6); const i = V.length; V.push(p); Q.push(0); cut.set(k, i); return i; };
      // 경계 가까운 꼭짓점은 경계로 끌어당겨 얇은 조각을 막는다
      const near = new Map(); for (const t of tr) for (let e = 0; e < 3; e++) { const a = t[e], b = t[(e + 1) % 3]; if (Q[a] < 0 === Q[b] < 0) continue; const r = Q[a] / (Q[a] - Q[b]); const w = r < 0.22 ? a : r > 0.78 ? b : -1; if (w >= 0 && !near.has(w)) near.set(w, [a, b]); } for (const [w, [a, b]] of near) { if (Q[a] === 0 || Q[b] === 0) continue; const i = root(a, b); V[w] = V[i]; Q[w] = 0; }
      cut.clear(); const nt = [], nl = [], nk = []; for (let ti = 0; ti < tr.length; ti++) { const t = tr[ti]; if (K[ti] && !ly.part && !ly.any) { nt.push(t); nl.push(L[ti]); nk.push(1); continue; } const s = t.map(v => (Q[v] === 0 ? 0 : Q[v] < 0 ? -1 : 1)); const neg = s.filter(v => v < 0).length, pos = s.filter(v => v > 0).length; if (!neg || !pos) { nt.push(t); nl.push(neg ? ly.c : L[ti]); nk.push(neg && ly.part ? 1 : K[ti]); continue; }
        const push = (a, b, c_, sg) => { if (a === b || b === c_ || a === c_) return; nt.push([a, b, c_]); nl.push(sg < 0 ? ly.c : L[ti]); nk.push(sg < 0 && ly.part ? 1 : K[ti]); }; const z = s.indexOf(0); if (z >= 0) { const a = t[z], b = t[(z + 1) % 3], e = t[(z + 2) % 3], m = root(b, e); push(a, b, m, s[(z + 1) % 3]); push(a, m, e, s[(z + 2) % 3]); } else { let o = 0; for (let i = 0; i < 3; i++) if (s[i] !== s[(i + 1) % 3] && s[i] !== s[(i + 2) % 3]) o = i; const a = t[o], b = t[(o + 1) % 3], e = t[(o + 2) % 3], m = root(a, b), n = root(e, a); push(a, m, n, s[o]); push(m, b, e, -s[o]); push(m, e, n, -s[o]); } }
      tr = nt; L = nl; K = nk; }
    // 꼭짓점 (자리 × 색)
    const m = mk(), map = new Map(); const S = this.soft; for (let ti = 0; ti < tr.length; ti++) for (const v of tr[ti]) { const k = v * 64 + L[ti]; let i = map.get(k); if (i === undefined) { i = m.v.length / 3; map.set(k, i); const p = V[v], n = this.n(...p); m.v.push(...p); m.n.push(...n); m.c.push(L[ti], S.blushW ? round(clamp(S.blushW(...p)) * 255) : 0, S.toneW ? round(clamp(S.toneW(...p, n)) * 255) : 0, round(255 * this.ao(p, n))); } m.i.push(i); }
    return m;
  }
  proj(p, lim) { let q = p; for (let i = 0; i < 4; i++) { const d = this.d(...q); if (abs(d) < 0.01) break; const n = this.n(...q); q = [0, 1, 2].map(k => q[k] - n[k] * clamp(d, -0.8, 0.8)); } const s = hypot(q[0] - p[0], q[1] - p[1], q[2] - p[2]); return s > lim ? p.map((v, i) => v + (q[i] - v) * lim / s) : q; }
  ao(p, n) { let o = 0, w = 0; for (const [h, k] of [[1.5, 1], [4, 1], [9, 0.8], [18, 0.5]]) { const d = this.raw(p[0] + n[0] * h, p[1] + n[1] * h, p[2] + n[2] * h); o += k * clamp(1 - d / h); w += k; } return clamp(1 - o / w * 1.15, 0.12, 1); }
}
export const mk = () => ({ v: [], n: [], c: [], i: [] });
export function spline(P, st) { if (P.length < 3 || st < 2) return P; const o = []; for (let i = 0; i < P.length - 1; i++) { const a = P[max(0, i - 1)], b = P[i], c = P[i + 1], d = P[min(P.length - 1, i + 2)]; for (let k = 0; k < st; k++) { const t = k / st; o.push(b.map((_, x) => 0.5 * (2 * b[x] + (c[x] - a[x]) * t + (2 * a[x] - 5 * b[x] + 4 * c[x] - d[x]) * t * t + (3 * b[x] - a[x] - 3 * c[x] + d[x]) * t * t * t))); } } o.push(P[P.length - 1]); return o; }

/** 가볍게: 목표 삼각형 수까지 줄이고, 더 가벼운 두 단계를 더 만든다 */
function slim(m, target) {
  const nv = m.v.length / 3, pos = new Float32Array(m.v), at = new Float32Array(nv * 5); for (let i = 0; i < nv; i++) { at[i * 5] = m.n[i * 3]; at[i * 5 + 1] = m.n[i * 3 + 1]; at[i * 5 + 2] = m.n[i * 3 + 2]; at[i * 5 + 3] = m.c[i * 4 + 1] / 255; at[i * 5 + 4] = m.c[i * 4 + 3] / 255; }
  const W = [1.1, 1.1, 1.1, 1.2, 0.5]; const src = new Uint32Array(m.i); const sc = MeshoptSimplifier.getScale(pos, 3); const go = (t, e) => MeshoptSimplifier.simplifyWithAttributes(src, pos, 3, at, 5, W, null, t * 3, e, []);
  const out = []; let [a] = go(target, 1); out.push([0, a]); for (const [k, e] of [[0.34, 1], [0.1, 1]]) { const [b, err] = go(round(target * k), e); if (b.length < out[out.length - 1][1].length * 0.75) out.push([max(err * sc * 1.5, 0.15), b]); }
  // 쓰는 꼭짓점만
  const re = new Map(), o = mk(); const mapI = ix => Array.from(ix, v => { let i = re.get(v); if (i === undefined) { i = re.size; re.set(v, i); for (let k = 0; k < 3; k++) { o.v.push(m.v[v * 3 + k]); o.n.push(m.n[v * 3 + k]); } for (let k = 0; k < 4; k++) o.c.push(m.c[v * 4 + k]); } return i; }); o.lods = out.map(([e, ix]) => [e, mapI(ix)]); return o;
}
export function save(pl, name, dir) {
  const R = 320, lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9]; for (let x = -R; x <= R; x += 8) for (let y = -R; y <= R; y += 8) for (let z = -R; z <= R; z += 8) if (pl.raw(x, y, z) < 9) { const p = [x, y, z]; for (let i = 0; i < 3; i++) { lo[i] = min(lo[i], p[i] - 10); hi[i] = max(hi[i], p[i] + 10); } }
  const full = pl.build(lo, hi); const body = slim(full, pl.tris); const A = pl.add.fab, b = body.v.length / 3; body.v.push(...A.v); body.n.push(...A.n); body.c.push(...A.c); for (const l of body.lods) for (const i of A.i) l[1].push(i + b);
  const S = [body]; for (const e of [pl.add.glo, pl.add.staff]) { e.lods = [[0, e.i]]; S.push(e); }
  const head = { pal: pl.pal, blush: pl.soft.blush ?? 0, tone: pl.soft.tone ?? 0, s: [] }; const buf = []; for (const m of S) { const n = m.v.length / 3; const h = { n, lods: [] }; const P = Buffer.alloc(n * 14); for (let i = 0; i < n; i++) { for (let k = 0; k < 3; k++) { P.writeInt16LE(clamp(round(m.v[i * 3 + k] * 100), -32767, 32767), i * 14 + k * 2); P.writeInt8(clamp(round(m.n[i * 3 + k] * 127), -127, 127), i * 14 + 6 + k); } for (let k = 0; k < 4; k++) P.writeUInt8(clamp(round(m.c[i * 4 + k]), 0, 255), i * 14 + 9 + k); } buf.push(P); for (const [e, ix] of m.lods) { h.lods.push([+(e / 1000).toFixed(6), ix.length]); const I = Buffer.alloc(ix.length * 2); ix.forEach((v, i) => I.writeUInt16LE(v, i * 2)); buf.push(I); } head.s.push(h); }
  const H = Buffer.from(JSON.stringify(head)); const L = Buffer.alloc(4); L.writeUInt32LE(H.length); fs.writeFileSync(`${dir}/${name}.plush`, Buffer.concat([L, H, ...buf])); return `${name}: 원본 ${full.i.length / 3} → ${body.lods.map(l => l[1].length / 3).join(' / ')} · 눈 ${pl.add.glo.i.length / 3} · 점 ${body.v.length / 3}`;
}
