// Phase 0 end-to-end check: Vite -> headless Chrome -> Three/Theatre frame -> FFmpeg -> output/smoke/smoke.mp4
import { createServer } from 'vite';
import puppeteer from 'puppeteer-core';
import { spawn } from 'node:child_process';
import { mkdirSync } from 'node:fs';

const CHROME = process.env.CHROME_PATH || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const SECONDS = 1;
const OUT_DIR = 'output/smoke';
mkdirSync(OUT_DIR, { recursive: true });

const server = await createServer({ logLevel: 'error' });
await server.listen();
const url = `${server.resolvedUrls.local[0]}render.html`;

const browser = await puppeteer.launch({ executablePath: CHROME, headless: true, args: ['--use-angle=metal'] });
try {
  const page = await browser.newPage();
  page.on('pageerror', (e) => console.error('page error:', e.message));
  await page.goto(url);
  await page.waitForFunction('window.renderReady === true');
  const { width, height, fps } = await page.evaluate('window.renderInfo');
  console.log('WebGL:', await page.evaluate(() => {
    const gl = document.createElement('canvas').getContext('webgl2');
    const ext = gl?.getExtension('WEBGL_debug_renderer_info');
    return ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : 'unavailable';
  }));

  // Pipe PNG frames straight into FFmpeg; no intermediate files.
  const ffmpeg = spawn('ffmpeg', ['-y', '-v', 'error', '-f', 'image2pipe', '-framerate', String(fps), '-i', '-',
    '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '18', '-movflags', '+faststart', `${OUT_DIR}/smoke.mp4`],
    { stdio: ['pipe', 'inherit', 'inherit'] });
  const done = new Promise((res, rej) => ffmpeg.on('close', (c) => (c === 0 ? res() : rej(new Error(`ffmpeg exited ${c}`)))));

  const frames = SECONDS * fps;
  for (let i = 0; i < frames; i++) {
    const dataUrl = await page.evaluate((t) => window.renderFrame(t), i / fps);
    const png = Buffer.from(dataUrl.split(',')[1], 'base64');
    if (!ffmpeg.stdin.write(png)) await new Promise((r) => ffmpeg.stdin.once('drain', r));
  }
  ffmpeg.stdin.end();
  await done;
  console.log(`ok  rendered ${frames} frames at ${width}x${height}@${fps} -> ${OUT_DIR}/smoke.mp4`);
} finally {
  await browser.close();
  await server.close();
}
