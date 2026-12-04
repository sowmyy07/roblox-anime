# roblox-shorts-studio

> **Engine:** production moved to **Godot 4.7** (`project.godot`, main scene `res://demos/animation_gallery.tscn`).
> See `docs/animation_library.md` for the character animation library, gallery and tests.
> Phase 1 blocky characters (noob, pro, rich_guy, nerd, villain): `docs/character_design_spec.md`, gallery `res://previews/character_gallery.tscn`.
> Catalog-style original set (bodies, hair, hats, clothing, makeup, backgrounds, .glb exports): `docs/catalog_style_guide.md`, browser `res://previews/catalog_gallery.tscn`.
> The Three.js/Vite files from Phase 0 are kept unchanged below for reference.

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
