// Prints the toolchain versions the pipeline depends on; exits 1 if a required one is missing.
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';

const CHROME = process.env.CHROME_PATH || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

const run = (cmd, args) => {
  try { return execFileSync(cmd, args, { encoding: 'utf8' }).split('\n')[0].trim(); } catch { return null; }
};
// Read node_modules directly: some packages (three) don't export their package.json.
const pkg = (name) => { try { return JSON.parse(readFileSync(`node_modules/${name}/package.json`, 'utf8')).version; } catch { return null; } };

const [major, minor] = process.versions.node.split('.').map(Number);
const checks = [
  ['node >= 20.19', process.versions.node, major > 20 || (major === 20 && minor >= 19)],
  ['ffmpeg', run('ffmpeg', ['-version']), true],
  ['ffprobe', run('ffprobe', ['-version']), true],
  ['chrome', existsSync(CHROME) ? run(CHROME, ['--version']) : null, true],
  ['three', pkg('three'), true],
  ['@theatre/core', pkg('@theatre/core'), true],
  ['@theatre/studio', pkg('@theatre/studio'), true],
  ['vite', pkg('vite'), true],
  ['puppeteer-core', pkg('puppeteer-core'), true],
];

let ok = true;
for (const [name, version, valid] of checks) {
  const pass = Boolean(version) && valid;
  ok &&= pass;
  console.log(`${pass ? 'ok  ' : 'FAIL'}  ${name.padEnd(16)} ${version ?? 'missing'}`);
}
process.exit(ok ? 0 : 1);
