# roblox-shorts-studio

Roblox-style 3D animated shorts built with Three.js + Theatre.js, rendered frame by frame in headless Chrome and encoded with FFmpeg.

## Requirements
- Node 20.19+ (`nvm use` reads `.nvmrc`)
- FFmpeg / ffprobe on PATH
- Google Chrome (override the path with `CHROME_PATH`)

## Commands
```bash
nvm use
npm install
npm run check:env   # verify toolchain
npm run studio      # dev server: http://localhost:5173/studio.html (Theatre Studio)
npm run smoke       # headless render test -> output/smoke/smoke.mp4
```

## Layout
- `studio.html` / `src/studio.js`: authoring page with Theatre Studio.
- `render.html` / `src/render.js`: render page with no Studio. Exposes `window.renderFrame(t)`.
- `tools/`: Node scripts (environment check, render driver).
- `assets/`: characters, environments, props, audio.
- `references/`: reference material (originals are never modified).
- `output/`: rendered video (git-ignored).
- `docs/project-audit.md`: project audit and implementation plan.
