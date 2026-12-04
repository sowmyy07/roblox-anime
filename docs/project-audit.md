# Project Audit — roblox-shorts-studio

Audit date: 2026-12-04 · Scope: read-only inspection. No files were deleted, moved or modified, and no dependencies were installed.

---

## 1. Summary

| Area | Status |
|---|---|
| Project code | **None yet.** `src/`, `output/`, `docs/` were empty. No `package.json`, no git repo. |
| Project assets | **`assets/` is empty** (characters, environments, props, audio all have 0 files). |
| Reference | `references/episode-01/reference_frames.zip` — 50 PNGs, 720×1280, valid and complete. |
| Runtime | macOS 26.7.3 on Apple M5 (arm64), 16 GB RAM, ~805 GB free. |
| Node | Default shell node is **v16.20.2 (too old)**; **v20.20.2 is installed via nvm** and should be used. |
| FFmpeg | 9.1 with libx264, h264_videotoolbox, ProRes, VP9 — sufficient. |
| Three.js / Theatre.js | Not installed (no project yet). |
| Usable characters | Found **outside the project** in `~/Documents/ClaudeDocs/why-godot/` (an earlier Godot prototype of the same "Why" story). They are rigid-part R6-style models, **not skinned**. |

> Note: the ZIP is named `reference_frames.zip` (underscore), not `reference-frames.zip` as in the brief. Code should reference the real name.

---

## 2. Runtime environment

| Tool | Version | Notes |
|---|---|---|
| macOS | 26.7.3 (25G342), arm64, Apple M5, 16 GB | Metal-backed WebGL/WebGPU in Chromium works well. |
| node (default) | v16.20.2 | Too old for current Vite / Three.js tooling. |
| node (nvm) | v20.20.2 | **Use this.** Pin with `.nvmrc` → `20`. |
| npm | 8.19.4 (with node 16) | npm 10.x comes with node 20. |
| pnpm / yarn / bun | missing | Not needed; npm is fine. |
| ffmpeg / ffprobe | 9.1 | Encoders: libx264, h264_videotoolbox, prores(_ks/_videotoolbox), libvpx-vp9. |
| python3 | 3.9.6 (system) | No Pillow. Not required. |
| git | 2.53.0 | Project folder is not a git repo yet. |
| Blender | missing | Only needed if we later want skinned rigs / facial blendshapes. |
| ImageMagick | missing | Not needed; ffmpeg covers frame ops. |
| gltf-transform CLI | missing | Optional (npx on demand) for inspecting/optimising GLBs. |

---

## 3. Project architecture (current)

```
roblox-shorts-studio/
├── references/episode-01/reference_frames.zip   (35.7 MB, sha256 10944589…bf50d)
├── assets/{characters,environments,props,audio}/ (all empty)
├── src/     (empty)
├── output/  (empty)
└── docs/    (this file)
```

There is no JavaScript framework, bundler, or configuration yet, so nothing can be overwritten. The architecture is chosen in §9.

---

## 4. Available dependencies vs. missing

**Available:** Node 20 (via nvm), npm, FFmpeg 9.1, git.

**Missing (needed; install only after approval):**

| Package | Purpose |
|---|---|
| `three` | 3D rendering, GLTFLoader. |
| `@theatre/core` | Runtime timeline playback (keyframes → values). |
| `@theatre/studio` | Dev-only visual timeline editor. Must not be in the render bundle. |
| `vite` | Dev server and bundling for the browser scene. |
| `puppeteer` (or `playwright`) | Headless Chromium for deterministic frame-by-frame rendering. |

**Optional / later:** `@gltf-transform/cli` (asset inspection and optimisation), Blender (only if we decide to skin rigs).

**Not recommended:** GSAP or other tween libraries on top of Theatre.js (duplicate timelines), and React/R3F (adds weight for no gain in an offline render pipeline).

---

## 5. Available 3D assets

### 5.1 Inside the project
None. `assets/` is empty.

### 5.2 Found outside the project — `~/Documents/ClaudeDocs/why-godot/`
This is an earlier **Godot 4.7** prototype of the same story ("my little brother learned a new word: why"). It contains:

**Characters (`models/`, exported from Godot 4.7.2):**

| File(s) | Character | Size | Meshes | Materials / textures |
|---|---|---|---|---|
| `brother.glb` = `A_brother.glb` (identical) | Older brother: spiky black hair, black zip hoodie | 1.0 MB | 16 | 5 mats / 2 imgs |
| `narrator.glb` = `A_narrator.glb` | Kid in black tee with "ask me why" print and glasses-style eyes | 1.2 MB | 10 | 6 / 3 |
| `mom.glb` = `A_mom.glb` | Silver long hair, mint knit top, white pants | 2.1 MB | 11 | 7 / 3 |
| `dad.glb` = `A_dad.glb` | Bodybuilder, red tank, ginger hair, sphere-built muscles | 1.1 MB | 23 | 6 / 2 |
| `teacher.glb` = `A_teacher.glb` | Red hair, glasses, green top (not in first 10 s) | 2.0 MB | 14 | 10 / 3 |
| `B_*.glb` (5 files) | Lighter variants (≈340–760 KB) of the same five | — | same | alternate albedo |

**Body kit (`kit/`):** `body_kit.glb` (torso, arm_l/r, leg_l/r, 1 texture), `body_b.glb` (untextured), `wig_long.glb`, `faces.png` (face atlas), 15+ shirt textures (`tex_*.png`), 9 wig colours (`wig_*.png`), `kit.json` (body dimensions: height 2.33, neck_y 1.566, hip_y 0.466, shoulder x ±0.61 / y 1.456, arm length 0.955).

**Static props (`assets/`, `assets2/`):** three trimesh-generated GLBs (`o3odgss9`, `xn6hgwcd` ≈5 MB each, `zecvp` 0.6 MB, contents unnamed and to be checked visually), and `facemask.glb` (Blender, 10 meshes).

**Environments:** none as GLB. The Godot prototype builds rooms procedurally in `world.gd` with shaders (`wall`, `floor`, `cloth`). Rooms must be built or sourced for Three.js.

**Audio:** none found in either location (the prototype generates voices via `gen_voices.py`).

**Textures/materials:** standard glTF PBR materials, mostly flat albedo maps. No normal or roughness maps were observed.

---

## 6. Character rig & compatibility

Every GLB was parsed directly (JSON chunk), with these results:

| Check | Result |
|---|---|
| Skins / bones | **0 skins in every file.** No skeletal rig. |
| Animation clips | **0** in every file. |
| Morph targets (blendshapes) | **0** in every file. |
| Hierarchy | R6-style rigid parts: `Body → torso, arm_l, arm_r, leg_l, leg_r, Head → (head mesh, Face, wig, accessories)`. |
| Pivots | **Correct for animation.** Arm nodes sit at the shoulder (0.61, 1.46) with geometry hanging down (y −0.94…0.11). Leg nodes sit at the hip (0.23, 0.47). `Head` sits at the neck (1.52). Rotating the node swings the limb naturally. |
| Faces | `Face` is a separate quad-like mesh → expressions are done by **texture/UV swap** (atlas `kit/faces.png`), not morphs. |
| Proportions | All five characters share identical torso/limb bounds, so one pose library fits all, **except dad**, whose extra sphere "muscle" meshes need wider arm clearance and adjusted poses. |

**Compatibility conclusions:**
- Mixamo or any skeletal animation clip is **not** compatible as-is, because there are no bones to retarget onto.
- This matches Roblox R6 style exactly: animation is rotation of five rigid parts and the head. We drive node rotations from the timeline. No retargeting is needed.
- Facial animation = swap a face texture per keyframe (smile, worried, annoyed, angry, shocked, blink), which is also how the reference does it.
- **Naming caveat:** in the reference, the little brother who asks "why" wears a **"don't make me mad"** shirt with glasses. The closest model is `narrator.glb`, which says "ask me why". `brother.glb` (spiky hair, zip hoodie) matches the **narrator / older brother** on the left of frames 1–10. Shirt prints differ from the reference, so the decal textures need replacing.
- Exports from Godot may carry engine-specific quirks such as unnamed nodes (`_MeshInstance3D_22`) and scale. Load-test every model in Three.js before committing to it.

---

## 7. Reference ZIP details

Inspected read-only. The archive was extracted to a temp scratch folder, never into the project.

| Property | Value |
|---|---|
| File | `references/episode-01/reference_frames.zip`, 35,665,591 bytes |
| SHA-256 | `10944589913e6586c8f41fddee9c77ec199fd027848aa79dd8b50f02bcdf950d` |
| Entries | **50**, all PNG, no folders or extra files |
| Naming | `ezgif-frame-001.png` … `ezgif-frame-050.png` (zero-padded, 3 digits, no gaps, no duplicates) |
| Ordering | Lexical order = numeric order |
| Dimensions | **720 × 1280** (9:16 vertical), RGB24, 8-bit, non-interlaced, all identical |
| Source | ezgif.com video-to-frames export |

**Timestamps (5 fps):** frame *n* ≈ **t = (n − 1) × 0.2 s**, so frame 001 = 0.0 s and frame 050 = 9.8 s, covering 0–10 s. ezgif samples at the start of each 0.2 s interval. Treat ±0.1 s as the uncertainty. The 30 fps master spans 6 output frames per reference frame.

**Shot breakdown** (FFmpeg scene-score > 0.25 plus visual review):

| Shot | Frames | Time (s) | Content | Caption words |
|---|---|---|---|---|
| 1 | 001–010 | 0.0–1.8 | Living room. Older brother (left) and little brother. Slow push-in on the little brother from frame 009. | MY · LITTLE · BROTHER · LEARNED · NEW · WORD · WHY |
| 2 | 011–017 | 2.0–3.2 | Wide living room, camera tracking the little brother running around the coffee table. | WHY · HE · ASKS · IT · ABOUT · EVERYTHING |
| 3 | 018–035 | 3.4–6.8 | Little brother + mom two-shot (reframed tighter at 022). Mom's face goes smile → annoyed → angry. | WHY THE SKY BLUE · MOM SAID BECAUSE THE SUN · WHY · BECAUSE OF SCIENCE · WHY |
| 4 | 036–043 | 7.0–8.4 | Mom walks off to her room. Door shot. Little brother from behind as the door closes. | WHY · MOM WENT HER ROOM · LOCKED THE DOOR |
| 5 | 044–050 | 8.6–9.8 | Dad's room: muscular dad holding a banana, little brother approaches. | SO HE ASKED DAD · WHY · YOU · SO |

**Visual language observed:** one caption word at a time (white, heavy rounded font, black outline, upper third). Warm interior lighting with soft shadows, slight vignette and contrast grade. Wood floor plus yellow rug, light-blue walls, red door, wall clock, window with tree. Arm-swing gestures and walk cycles. Faces are 2D decals.

---

## 8. Potential technical challenges

1. **Deterministic rendering.** Real-time capture drops frames. Rendering must step time manually (`t = frame / 30`) and capture each frame, never use wall-clock.
2. **Theatre.js maintenance.** Releases have been slow (0.7.x line). Pin an exact version and keep the timeline data in our own JSON so we could swap the playback engine if needed.
3. **Theatre Studio in headless render.** Studio must be excluded from the render bundle. Playback should use `sequence.position = t` only.
4. **No rigs, no morphs.** All motion is hand-keyed part rotation. We need a small pose and gesture library (idle, talk-arms, point, walk, run, shrug) to keep keyframing fast.
5. **Facial expressions.** We need a face-atlas system plus a lip-flap or talk cycle. Sync it to the dialogue audio.
6. **Environments missing.** Three rooms are needed (living room, mom's door/hallway, dad's room), plus props: coffee table, rug, door, clock, window, sofa, chalkboard, banana.
7. **Godot-export quirks.** Unnamed nodes, possible scale or axis differences, sRGB/linear colour handling. Validate each model in Three.js.
8. **Look-matching Roblox.** Soft shadows (PCF/VSM), ambient light, tone mapping (ACES/AgX), and FFmpeg colour/vignette grading.
9. **Captions.** Word-level timing must come from the audio, either forced alignment or a manual cue JSON. Render the captions in FFmpeg (`drawtext`/ASS) or as a canvas overlay.
10. **Audio.** There's no voice or music track yet, and timing for everything depends on it.
11. **Memory and time.** 1080×1920 PNG frames are ~3–6 MB each. Piping raw frames straight into FFmpeg avoids filling the disk.
12. **Node 16 default shell.** Scripts must run under Node 20 (`.nvmrc` + `nvm use`).
13. **Copyright.** The reference is used for blocking, timing and style only. Characters, shirts and rooms should be our own assets, not copies of the source video's.

---

## 9. Recommended implementation architecture

```
roblox-shorts-studio/
├── .nvmrc                         # 20
├── package.json                   # three, @theatre/core, vite; dev: @theatre/studio, puppeteer
├── vite.config.js
├── assets/
│   ├── characters/                # COPIES of the chosen GLBs + face atlas (originals untouched)
│   ├── environments/              # room GLBs or procedural room definitions
│   ├── props/
│   └── audio/                     # vo/, music/, sfx/
├── references/episode-01/         # untouched ZIP + generated reference/ (extracted, git-ignored)
├── episodes/episode-01/
│   ├── script.json                # lines, speakers
│   ├── cues.json                  # word timings → captions, faces, lip-flap
│   └── theatre-state.json         # exported Theatre.js keyframes
├── src/
│   ├── engine/
│   │   ├── scene.js               # renderer, camera, lights, tone mapping
│   │   ├── loader.js              # GLTF loading + validation (pivots, part names)
│   │   ├── character.js           # R6 rig wrapper: parts, poses, face swap
│   │   ├── poses.js               # pose/gesture library
│   │   ├── environment.js         # room builder
│   │   └── timeline.js            # Theatre project/sheet binding
│   ├── studio.js                  # dev entry: Vite + Theatre Studio + reference overlay
│   └── render.js                  # render entry: no Studio, exposes window.renderFrame(t)
├── tools/
│   ├── extract-reference.mjs      # unzip to references/episode-01/reference/ (read-only on ZIP)
│   ├── render.mjs                 # Puppeteer: step frames → pipe PNG to ffmpeg
│   └── compose.mjs                # ffmpeg: video + audio + captions + grade → output/
└── output/episode-01/             # final .mp4 (1080×1920, 30 fps, H.264, yuv420p)
```

**Pipeline:**
1. **Author:** `npm run studio` (Vite) opens the scene with Theatre Studio and an onion-skin overlay of the reference frame at the playhead. Keyframes are saved to `theatre-state.json`.
2. **Render:** `npm run render` runs Puppeteer, which loads `render.js` and, for each frame (0…299 for 10 s at 30 fps), calls `renderFrame(t)`, reads the canvas and pipes the result to `ffmpeg -f image2pipe` → lossless intermediate.
3. **Compose:** FFmpeg muxes VO/music/SFX, burns word captions from `cues.json` (ASS subtitles), applies grade/vignette and encodes H.264 `-crf 18 -pix_fmt yuv420p -movflags +faststart`.
4. **QA:** `tools/compare` builds a side-by-side contact sheet of reference vs. render at matching timestamps.

---

## 10. Technical assessment

- **Greenfield project.** There's no code or config to preserve beyond the folder layout, and that layout already fits the plan.
- **Toolchain is ready** except the npm packages. Node 20 and FFmpeg 9.1 are present, and the only fix needed is selecting Node 20.
- **The reference is clean:** 50 frames, 720×1280, 0.0–9.8 s, 5 shots, 4 characters (older brother, little brother, mom, dad).
- **Usable characters exist** but live outside the project, are unskinned R6-style part hierarchies with correct pivots, and have no morphs or clips. That suits Roblox-style animation by part rotation and texture face swaps. Skeletal clips (Mixamo etc.) will not work without re-rigging.
- **Main gaps:** environments/props, audio/voice track, the little brother's "don't make me mad" shirt decal, and face expression set.

## 11. Recommended implementation plan (awaiting approval)

| Phase | Deliverable |
|---|---|
| 0. Setup | `.nvmrc`, `package.json`, Vite, Three.js, Theatre.js (pinned), Puppeteer, `git init`, `.gitignore`. |
| 1. Reference tooling | Extract frames to a git-ignored folder, timestamp index, reference overlay in studio. |
| 2. Assets | **Copy** selected GLBs (brother, narrator, mom, dad) and face atlas into `assets/characters/`. Load-test them in Three.js and write a validation report. |
| 3. Character system | R6 rig wrapper, pose library, face-swap, walk/run/talk cycles. |
| 4. Environments | Living room, hallway/door, dad's room. Props: table, rug, clock, window, door, banana. |
| 5. Timeline | Theatre.js sheet per shot, camera moves, blocking matched to the 5 shots. |
| 6. Render pipeline | Deterministic Puppeteer → FFmpeg render of a 10 s test at 1080×1920/30 fps. |
| 7. Audio & captions | VO/music placeholders, `cues.json`, word-by-word captions, grade. |
| 8. QA | Side-by-side comparison vs. reference, then iterate. |

**Decisions needed before Phase 0:**
1. Approve copying characters from `~/Documents/ClaudeDocs/why-godot/models/` into `assets/characters/` (copies only), or supply other models.
2. Output spec: 1080×1920 @ 30 fps (recommended), or match the 720×1280 reference.
3. Audio source: existing voice files, TTS, or silent animatic first.
