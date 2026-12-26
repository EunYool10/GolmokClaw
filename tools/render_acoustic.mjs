// Render local MIDI scores with FluidSynth and a separately installed SoundFont.
import {execFileSync} from 'node:child_process';
import {readFileSync, writeFileSync, mkdtempSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';

const [synth, font] = process.argv.slice(2);
if (!synth || !font) throw Error('Usage: node tools/render_acoustic.mjs <fluidsynth> <soundfont.sf2>');
const root = fileURLToPath(new URL('../', import.meta.url));
const scores = {
  elise: 'elise_sampled', 'mozart-k525-1': 'mozart_sampled',
  stage_guitar: 'stage_guitar', stage_trio: 'stage_trio', stage_orchestra: 'stage_orchestra',
  bgm_warm: 'bgm_warm', bgm_strings: 'bgm_strings', bgm_guitar: 'bgm_guitar', bgm_winds: 'bgm_winds'
};
const temp = mkdtempSync(join(tmpdir(), 'golmok-render-'));
try {
  for (const [score, output] of Object.entries(scores)) {
    const raw = join(temp, 'render.wav');
    execFileSync(synth, ['-ni', '-F', raw, '-r', '22050', '-g', '0.8',
      font, join(root, 'tools', 'scores', score + '.mid')], {stdio: 'inherit'});
    const b = readFileSync(raw);
    let fmt, data;
    for (let p = 12; p + 8 <= b.length;) {
      const tag = b.toString('ascii', p, p + 4), size = b.readUInt32LE(p + 4);
      if (tag === 'fmt ') fmt = b.subarray(p + 8, p + 8 + size);
      if (tag === 'data') data = b.subarray(p + 8, p + 8 + size);
      p += 8 + size + (size & 1);
    }
    if (!fmt || !data || fmt.readUInt16LE(0) !== 1 || fmt.readUInt16LE(14) !== 16)
      throw Error('Expected 16-bit PCM');
    let peak = 1;
    for (let i = 0; i < data.length; i += 2) peak = Math.max(peak, Math.abs(data.readInt16LE(i)));
    const out = Buffer.alloc(44 + data.length);
    out.write('RIFF'); out.writeUInt32LE(out.length - 8, 4); out.write('WAVEfmt ', 8);
    out.writeUInt32LE(16, 16); fmt.copy(out, 20, 0, 16);
    out.write('data', 36); out.writeUInt32LE(data.length, 40);
    for (let i = 0; i < data.length; i += 2)
      out.writeInt16LE(Math.round(data.readInt16LE(i) * 0.78 * 32767 / peak), 44 + i);
    writeFileSync(join(root, 'assets', 'audio', output + '.wav'), out);
    console.log(output);
  }
} finally {
  rmSync(temp, {recursive: true, force: true});
}
