// Writes docs/version.json for a release. The game reads it to offer (and fetch) the new version.
// usage: node tools/version_json.mjs <version> "<one line about what changed>"
import { createHash } from "node:crypto";
import { readFileSync, statSync, writeFileSync } from "node:fs";

const [ver, notes = ""] = process.argv.slice(2);
if (!/^\d+\.\d+\.\d+$/.test(ver || "")) {
  console.error("usage: node tools/version_json.mjs 1.2.3 \"notes\"");
  process.exit(1);
}
const base = `https://github.com/EunYool10/GolmokClaw/releases/download/v${ver}/`;
const entry = (name) => {
  const p = `build/${name}`;
  return {
    url: base + name,
    sha256: createHash("sha256").update(readFileSync(p)).digest("hex"),
    size: statSync(p).size,
  };
};
const out = {
  version: ver,
  page: "https://eunyool10.github.io/GolmokClaw/",
  notes,
  files: {
    windows: entry(`GolmokClaw-${ver}-windows.zip`),
    android: entry(`GolmokClaw-${ver}.apk`),
  },
};
writeFileSync("docs/version.json", JSON.stringify(out, null, 2) + "\n");
console.log(JSON.stringify(out, null, 2));
