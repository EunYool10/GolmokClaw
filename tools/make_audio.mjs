// Renders the looping background tracks to WAV (mono, 16-bit, 22050 Hz).
// usage: node tools/make_audio.mjs   → assets/audio/bgm.wav, room.wav, rain.wav
import { writeFileSync, mkdirSync } from "node:fs";

const RATE = 22050;
const TAU = Math.PI * 2;

function wav(path, buf) {
  const n = buf.length;
  const out = Buffer.alloc(44 + n * 2);
  out.write("RIFF", 0);
  out.writeUInt32LE(36 + n * 2, 4);
  out.write("WAVE", 8);
  out.write("fmt ", 12);
  out.writeUInt32LE(16, 16);
  out.writeUInt16LE(1, 20);
  out.writeUInt16LE(1, 22);
  out.writeUInt32LE(RATE, 24);
  out.writeUInt32LE(RATE * 2, 28);
  out.writeUInt16LE(2, 32);
  out.writeUInt16LE(16, 34);
  out.write("data", 36);
  out.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) {
    const v = Math.max(-1, Math.min(1, buf[i]));
    out.writeInt16LE(Math.round(v * 32000), 44 + i * 2);
  }
  writeFileSync(path, out);
  console.log("wrote", path, (n / RATE).toFixed(2) + "s");
}

// deterministic noise
let seed = 12345;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff) * 2 - 1;
const midi = (m) => 440 * Math.pow(2, (m - 69) / 12);

// ---------------------------------------------------------------- music
const BPM = 92;
const BEAT = 60 / BPM;
const BAR = BEAT * 4;
const BARS = 16;
const N = Math.round(BAR * BARS * RATE);
const mix = new Float32Array(N);

// Adds a voice into the loop; anything past the end wraps to the start so the loop is seamless.
function add(t0, dur, fn, amp) {
  const s0 = Math.round(t0 * RATE);
  const len = Math.round(dur * RATE);
  for (let i = 0; i < len; i++) {
    const t = i / RATE;
    mix[(s0 + i) % N] += fn(t) * amp;
  }
}

const CHORDS = [
  [53, 57, 60, 64], // Fmaj7
  [52, 55, 59, 62], // Em7
  [50, 53, 57, 60], // Dm7
  [55, 59, 62, 65], // G7
  [53, 57, 60, 64], // Fmaj7
  [52, 55, 59, 62], // Em7
  [57, 60, 64, 67], // Am7
  [50, 53, 57, 60], // Dm7 (→ G7 on beat 3)
];
const ROOTS = [41, 40, 38, 43, 41, 40, 45, 38];

const ep = (f) => (t) => {
  const env = Math.min(1, t * 120) * Math.exp(-t * 1.6);
  const trem = 1 + 0.08 * Math.sin(TAU * 4.5 * t);
  return env * trem * (Math.sin(TAU * f * t) + 0.22 * Math.sin(TAU * 2 * f * t) * Math.exp(-t * 3) + 0.06 * Math.sin(TAU * 3 * f * t + 0.4));
};
const bass = (f) => (t) => {
  const env = Math.min(1, t * 200) * Math.exp(-t * 2.2);
  return Math.tanh(1.6 * env * (Math.sin(TAU * f * t) + 0.3 * Math.sin(TAU * 2 * f * t)));
};
const bell = (f) => (t) => {
  const env = Math.min(1, t * 400) * Math.exp(-t * 3.2);
  return env * (Math.sin(TAU * f * t) + 0.35 * Math.sin(TAU * 2.0 * f * t) * Math.exp(-t * 6) + 0.18 * Math.sin(TAU * 3.01 * f * t) * Math.exp(-t * 9));
};
const kick = (t) => {
  const f = 50 + 70 * Math.exp(-t * 30);
  return Math.sin(TAU * f * t) * Math.exp(-t * 9);
};
let lp = 0;
const rim = (t) => {
  lp += (rnd() - lp) * 0.5;
  return (lp * 0.7 + 0.5 * Math.sin(TAU * 820 * t)) * Math.exp(-t * 38);
};
let hp = 0;
const hat = (t) => {
  const n = rnd();
  hp += (n - hp) * 0.35;
  return (n - hp) * Math.exp(-t * 55);
};

// melody: [beat, midi, length in beats]; two passes of eight bars, the second a little busier
const MEL_A = [
  [[0, 76, 1], [1, 79, 1], [2, 81, 2]],
  [[0.5, 79, 1], [2, 76, 1], [3, 74, 1]],
  [[0, 77, 1], [1, 76, 1], [2, 74, 1], [3, 72, 1]],
  [[0, 74, 2], [2.5, 71, 1.5]],
  [[0, 76, 1], [1, 79, 1], [2, 84, 2]],
  [[0.5, 83, 1], [1.5, 81, 1], [3, 79, 1]],
  [[0, 81, 1.5], [1.5, 79, 0.5], [2, 76, 2]],
  [[0, 77, 1], [1, 74, 1], [2.5, 74, 1.5]],
];
const MEL_B = [
  [[0, 72, 0.5], [0.5, 76, 0.5], [1, 79, 1], [2.5, 81, 1.5]],
  [[0, 79, 1], [1, 76, 0.5], [1.5, 74, 0.5], [2, 76, 2]],
  [[0, 77, 0.5], [0.5, 81, 0.5], [1, 84, 1], [2, 81, 1], [3, 77, 1]],
  [[0, 79, 1.5], [2, 74, 1], [3, 71, 1]],
  [[0, 76, 1], [1.5, 79, 0.5], [2, 81, 1], [3, 84, 1]],
  [[0, 83, 2], [2, 79, 1], [3, 76, 1]],
  [[0, 76, 0.5], [0.5, 79, 0.5], [1, 81, 2], [3, 79, 1]],
  [[0, 77, 1], [1, 76, 1], [2, 74, 1], [3, 72, 1]],
];

for (let bar = 0; bar < BARS; bar++) {
  const t = bar * BAR;
  const ci = bar % 8;
  const chord = CHORDS[ci];
  // electric piano: beat 1 and the "and" of beat 3
  for (const at of [0, 2.5]) {
    chord.forEach((m, k) => add(t + at * BEAT + k * 0.012, BEAT * 3.5, ep(midi(m)), 0.05));
  }
  if (ci === 7) [55, 59, 62, 65].forEach((m, k) => add(t + 3 * BEAT + k * 0.01, BEAT * 2, ep(midi(m)), 0.04));
  // bass
  const root = midi(ROOTS[ci]);
  add(t, BEAT * 1.6, bass(root), 0.16);
  add(t + 2 * BEAT, BEAT * 1.0, bass(root), 0.13);
  add(t + 3.5 * BEAT, BEAT * 0.5, bass(root * 1.5), 0.1);
  // drums (light swing on the off-beats)
  add(t, 0.5, kick, 0.28);
  add(t + 2 * BEAT, 0.5, kick, 0.22);
  if (bar % 2 === 1) add(t + 2.75 * BEAT, 0.4, kick, 0.12);
  add(t + 1 * BEAT, 0.2, rim, 0.06);
  add(t + 3 * BEAT, 0.2, rim, 0.06);
  for (let e = 0; e < 8; e++) {
    const sw = e % 2 === 1 ? 0.08 * BEAT : 0;
    add(t + e * 0.5 * BEAT + sw, 0.1, hat, e % 2 === 0 ? 0.035 : 0.022);
  }
  // music box melody (rests in bars 1–2 so the loop opens softly)
  if (bar >= 2) {
    const mel = (bar < 8 ? MEL_A : MEL_B)[ci];
    for (const [b, m, l] of mel) add(t + b * BEAT, Math.max(l * BEAT, 0.9), bell(midi(m)), 0.075);
  }
}

// gentle low-pass and soft limiting
let y = 0;
let peak = 0;
for (let i = 0; i < N * 2; i++) {
  const k = i % N;
  y += (mix[k] - y) * 0.55;
  if (i >= N) mix[k] = Math.tanh(y * 1.4) * 0.8;
}
for (const v of mix) peak = Math.max(peak, Math.abs(v));
for (let i = 0; i < N; i++) mix[i] *= 0.7 / peak;

mkdirSync("assets/audio", { recursive: true });
wav("assets/audio/bgm.wav", mix);

// ---------------------------------------------------------------- room tone
const RN = 12 * RATE;
const FADE = RATE;
const room = new Float32Array(RN + FADE);
const rainBuf = new Float32Array(RN + FADE);
let brown = 0;
let rainLp = 0;
for (let i = 0; i < room.length; i++) {
  const t = i / RATE;
  brown = (brown + rnd() * 0.02) * 0.995;
  const n = rnd();
  rainLp += (n - rainLp) * 0.25;
  const rain = (n - rainLp) * 0.05 * (0.8 + 0.2 * Math.sin(TAU * 0.13 * t));
  const hum = 0.018 * Math.sin(TAU * 120 * t) + 0.008 * Math.sin(TAU * 240 * t) + 0.004 * Math.sin(TAU * 360 * t);
  room[i] = brown * 0.9 + hum;
  rainBuf[i] = rain;
}
// the rain is its own loop: the game only plays it on rainy days
function looped(src, peak) {
  const out = new Float32Array(RN);
  for (let i = 0; i < RN; i++) out[i] = src[i];
  for (let i = 0; i < FADE; i++) {
    const a = i / FADE;
    out[i] = src[i] * a + src[RN + i] * (1 - a);
  }
  let rp = 0;
  for (const v of out) rp = Math.max(rp, Math.abs(v));
  for (let i = 0; i < RN; i++) out[i] *= peak / rp;
  return out;
}
wav("assets/audio/room.wav", looped(room, 0.5));
wav("assets/audio/rain.wav", looped(rainBuf, 0.6));
// Keep the quieter ambience and radio signals used in the game.
await import("./make_ambience.mjs");
