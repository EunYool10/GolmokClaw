// Render the public-domain scores listed in scores/README.md using local synthesis.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const here = (path) => fileURLToPath(new URL(path, import.meta.url));
const rate = 22050;

function readScore(path) {
  const b = readFileSync(here(path));
  if (b.toString('ascii', 0, 4) !== 'MThd') throw Error('Invalid MIDI header');
  const division = b.readUInt16BE(12);
  if (!division || division & 0x8000) throw Error('Expected ticks per quarter');
  let offset = 8 + b.readUInt32BE(4);
  const notes = [], tempos = [[0, 500000]];
  while (offset < b.length) {
    if (b.toString('ascii', offset, offset + 4) !== 'MTrk') throw Error('Invalid track');
    const end = offset + 8 + b.readUInt32BE(offset + 4);
    let p = offset + 8, tick = 0, running = 0;
    const active = new Map();
    function variable() {
      let v = 0, x;
      do { x = b[p++]; v = (v << 7) | (x & 127); } while (x & 128);
      return v;
    }
    while (p < end) {
      tick += variable();
      let status = b[p++];
      if (status < 128) { p--; status = running; }
      if (status === 0xff) {
        const type = b[p++], len = variable();
        if (type === 0x51 && len === 3) tempos.push([tick, b.readUIntBE(p, 3)]);
        p += len;
      } else if (status === 0xf0 || status === 0xf7) {
        const len = variable(); p += len; running = 0;
      } else {
        if (status < 0x80 || status >= 0xf0) throw Error('Unsupported MIDI event');
        running = status;
        const type = status >> 4, channel = status & 15;
        const a = b[p++], c = type === 0xc || type === 0xd ? 0 : b[p++];
        const key = channel * 128 + a;
        if (channel !== 9 && type === 9 && c > 0) {
          const queue = active.get(key) || [];
          queue.push([tick, c]); active.set(key, queue);
        } else if (type === 8 || (type === 9 && c === 0)) {
          const queue = active.get(key);
          if (queue?.length) {
            const [start, velocity] = queue.shift();
            if (tick > start) notes.push({ start, end: tick, pitch: a, velocity });
          }
        }
      }
    }
    offset = end;
  }
  tempos.sort((a, b) => a[0] - b[0]);
  let last = 0, seconds = 0, tempo = 500000;
  const changes = [];
  for (const [tick, value] of tempos) {
    seconds += (tick - last) * tempo / division / 1e6;
    changes.push([tick, seconds, value]); last = tick; tempo = value;
  }
  function time(tick) {
    let lo = 0, hi = changes.length;
    while (lo + 1 < hi) {
      const mid = (lo + hi) >> 1;
      if (changes[mid][0] <= tick) lo = mid; else hi = mid;
    }
    const [t, s, us] = changes[lo];
    return s + (tick - t) * us / division / 1e6;
  }
  return notes.map(n => ({ ...n, start: time(n.start), end: time(n.end) }));
}

function render(score, output, strings) {
  const notes = readScore(score);
  if (!notes.length) throw Error('Empty score');
  const duration = Math.max(...notes.map(n => n.end)) + 1.5;
  const samples = new Float32Array(Math.ceil(duration * rate));
  const harmonics = strings ? [1, .54, .34, .23, .16, .1, .07, .04] : [1, .48, .23, .14, .08, .05, .025];
  for (const n of notes) {
    const start = Math.round(n.start * rate), held = Math.max(.015, n.end - n.start);
    const release = strings ? .16 : .25;
    const count = Math.min(Math.ceil((held + release) * rate), samples.length - start);
    const omega = 2 * Math.PI * 440 * 2 ** ((n.pitch - 69) / 12);
    const amp = .15 * (n.velocity / 127) ** 1.4;
    for (let i = 0; i < count; i++) {
      const t = i / rate;
      const attack = Math.min(1, t / (strings ? .055 : .004));
      const tail = t > held ? Math.max(0, 1 - (t - held) / release) ** 2 : 1;
      const env = attack * tail * (strings ? 1 : Math.exp(-t * 1.6));
      const phase = omega * t + (strings ? .7 * Math.sin(2 * Math.PI * 5.1 * t) : 0);
      let value = 0;
      for (let h = 0; h < harmonics.length; h++) {
        const k = h + 1;
        if (omega * k > Math.PI * rate) break;
        value += harmonics[h] * Math.sin(phase * k * (strings ? 1 : 1 + .00012 * h * h));
      }
      samples[start + i] += amp * env * value;
    }
  }
  // Short room reflections, taken from the dry signal.
  const dry = samples.slice();
  for (const [delay, gain] of [[.035, .16], [.071, .10], [.113, .06], [.19, .035]]) {
    const d = Math.round(delay * rate);
    for (let i = d; i < samples.length; i++) samples[i] += dry[i - d] * gain;
  }
  let peak = 0;
  for (const v of samples) peak = Math.max(peak, Math.abs(v));
  const wav = Buffer.alloc(44 + samples.length * 2);
  wav.write('RIFF', 0); wav.writeUInt32LE(wav.length - 8, 4); wav.write('WAVEfmt ', 8);
  wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
  wav.writeUInt32LE(rate, 24); wav.writeUInt32LE(rate * 2, 28);
  wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34);
  wav.write('data', 36); wav.writeUInt32LE(samples.length * 2, 40);
  for (let i = 0; i < samples.length; i++) wav.writeInt16LE(Math.round(samples[i] * .8 / peak * 32767), 44 + i * 2);
  writeFileSync(here(output), wav);
  console.log(output, notes.length, 'notes', duration.toFixed(1), 'seconds');
}

render('./scores/elise.mid', '../assets/audio/elise_piano.wav', false);
render('./scores/mozart-k525-1.mid', '../assets/audio/mozart_strings.wav', true);
