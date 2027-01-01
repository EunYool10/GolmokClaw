// 모든 인형을 조각해 assets/plush/*.plush 로 저장한다. node tools/plush/build.mjs [이름 ...]
import fs from 'fs';
import { fileURLToPath } from 'url';
import { save } from './core.mjs';
const here = fileURLToPath(new URL('.', import.meta.url)); const out = here + '../../assets/plush'; fs.mkdirSync(out, { recursive: true });
const all = {}; for (const f of ['critters', 'things']) if (fs.existsSync(here + f + '.mjs')) Object.assign(all, (await import(`./${f}.mjs`)).default);
const want = process.argv.slice(2); for (const [k, f] of Object.entries(all)) if (!want.length || want.includes(k)) { const t = Date.now(); console.log(save(f(), k, out), ((Date.now() - t) / 1000).toFixed(1) + 's'); }
