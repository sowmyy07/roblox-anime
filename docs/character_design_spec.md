# Character Design Spec: Blocky Character Factory (Phase 1)

Five original, blocky, Roblox-inspired characters built entirely in Godot 4.7 from `BoxMesh`, `PrismMesh` and a few `CylinderMesh` primitives. No Blender or external models.

```gdscript
var noob := CharacterFactory.create_character("noob")
add_child(noob)
noob.part("UpperArmL").rotation.x = deg_to_rad(-90)   # wave the arm forward around the shoulder
noob.set_expression("shock")

var red_noob := CharacterFactory.create_character("noob", {"shirt_color": Color.RED})
```

## Files

| Path | What it is |
|---|---|
| `res://characters/base/character_base.gd` | `CharacterBase` (`@tool`); `rounded_box.gd` (smooth rounded mesh); `plastic_pattern.gdshader` (shirt prints): builds meshes, face and accessories from exported appearance values. Has no character-specific code. |
| `res://characters/base/character_base.tscn` | The pivot skeleton (root + 16 joint nodes). Generated from `CharacterBase.PARTS`. |
| `res://characters/base/character_accessory.gd` | `CharacterAccessory` resource: `kind`, `color`, `accent_color`, `offset`, `scale`. |
| `res://characters/base/accessory_library.gd` | `AccessoryLibrary`: geometry for every hair, hat, eyewear, outfit and jewellery piece. |
| `res://characters/<id>/<id>.tscn` | `noob`, `pro`, `rich_guy`, `nerd`, `villain`. Each **inherits** the base scene and only overrides values. |
| `res://characters/character_factory.gd` | `CharacterFactory.create_character(id, overrides)`, `create_roster()`, `ROSTER`. The legacy `create()` / `CAST` for the animation library is unchanged. |
| `res://characters/face.gd` | `FaceCanvas` (reused from the earlier prototype): now `@tool`, adds a `brow_w` option and a `smart` face. |
| `res://previews/character_gallery.tscn` + `.gd` | Lineup with three-point lighting and orbit controls. |
| `res://tools/godot/build_character_scenes.gd` | Scaffolds the base, the five character scenes and the gallery. |
| `res://tools/godot/render_characters.gd` | Renders preview images to `output/character_previews/`. |
| `res://tests/test_characters.gd` | Automated checks (see Validation). |

## Commands

```bash
GD=~/Downloads/Godot.app/Contents/MacOS/Godot
cd ~/Documents/roblox-shorts-studio
$GD -e --path . res://previews/character_gallery.tscn                     # inspect in the editor
$GD --path . res://previews/character_gallery.tscn                        # run the gallery
$GD --headless --path . --script res://tests/test_characters.gd           # exit 0 = all checks pass
$GD --path . --script res://tools/godot/render_characters.gd              # preview images
$GD --headless --path . --script res://tools/godot/build_character_scenes.gd -- --force   # re-scaffold (overwrites editor edits)
```

The builder keeps existing scenes unless you pass `--force`. Once the scenes exist, the `.tscn` files are the source of truth: tweak a character in the Godot inspector. The body updates live, because `CharacterBase` is a tool script.

## Coordinate system and proportions

- Units: 1 unit ≈ 1 stud. Y is up. The origin sits **between the feet on the floor**. Characters **face +Z**.
- L/R are the character's own sides: **left = +X**.
- Body height is **5.2** for everyone; hats and hair add height on top. Arm span is 4.0.
- Rotations follow the right-hand rule: `rotation.x = -90°` swings an arm or leg forward. Positive `rotation.z` lifts `UpperArmL` out to the side; `UpperArmR` uses negative.

| Part (pivot node) | Parent | Pivot (joint) in parent | Box size | Box centre from pivot | Bevel |
|---|---|---|---|---|---|
| Hips | root | (0, 2.00, 0) | none | | |
| Torso | Hips | (0, 0, 0), waist | 2.00 × 2.00 × 1.00 | (0, 1.00, 0) | 0.06 |
| Neck | Torso | (0, 2.00, 0) | none (pivot only) | | |
| Head | Neck | (0, 0, 0) | 1.25 × 1.20 × 1.20 | (0, 0.60, 0) | 0.24 |
| UpperArmL / R | Torso | (±1.51, 1.85, 0), shoulder | 1.00 × 1.00 × 1.00 | (0, -0.35, 0) | 0.06 |
| LowerArmL / R | UpperArm | (0, -0.85, 0), elbow | 0.98 × 0.72 × 0.98 | (0, -0.34, 0) | 0.05 |
| HandL / R | LowerArm | (0, -0.70, 0), wrist | 1.00 × 0.32 × 1.00 | (0, -0.15, 0) | 0.06 |
| UpperLegL / R | Hips | (±0.50, 0, 0), hip | 0.99 × 1.00 × 1.00 | (0, -0.45, 0) | 0.06 |
| LowerLegL / R | UpperLeg | (0, -0.95, 0), knee | 0.97 × 0.80 × 0.98 | (0, -0.38, 0) | 0.05 |
| FootL / R | LowerLeg | (0, -0.78, 0), ankle | 0.99 × 0.27 × 1.00 | (0, -0.135, 0) | 0.06 |

These are classic R6 block proportions, matched to the reference video frames:

- **Torso:** 2 × 2 × 1.
- **Arms and legs:** 1 unit wide. The arms touch the torso and the legs touch each other.
- **Head:** a rounded block sitting straight on the shoulders, with no visible neck. The Neck pivot is kept for animation.

Every limb is split at the joints for animation. At rest the pieces line up into one straight block, with only a faint seam. Edges carry a small bevel (`RoundedBox`, `characters/base/rounded_box.gd`), so nothing has a razor edge. The head is clearly rounded.

**Accessories refit automatically.** Pieces are authored on `AccessoryLibrary.AUTHOR_BODY`, and `CharacterBase` maps each one onto the real body box for its slot, so body changes never need accessory edits.

## Scene hierarchy

```
Noob (CharacterBase)          inherits character_base.tscn; only appearance values are saved here
└─ Hips
   ├─ Torso
   │  ├─ Neck
   │  │  └─ Head              ← face decal + head accessories are generated here
   │  ├─ UpperArmL ─ LowerArmL ─ HandL
   │  └─ UpperArmR ─ LowerArmR ─ HandR
   ├─ UpperLegL ─ LowerLegL ─ FootL
   └─ UpperLegR ─ LowerLegR ─ FootR
```

- The pivots are the only saved nodes, so the Scene dock shows a clean animation rig.
- At load (and in the editor), each pivot gets a generated `Mesh` child plus any `Acc_*` accessory pieces. These are tagged `cb_generated`, never saved into scenes, and rebuilt whenever an appearance value changes.

## Appearance system

All exported on `CharacterBase`, grouped in the inspector:

| Group | Properties |
|---|---|
| Body | `skin_color` (head, neck, hands and any bare arm or leg) |
| Outfit | `shirt_color`, `shirt_pattern` (plain / stripes / center stripe) + `pattern_color`, `sleeves` (none / short / long), `pants_color`, `legwear` (shorts / trousers), `shoe_color` |
| Face | `expression` (any `FaceCanvas` face), `brow_weight` (0.5–3), `lashes`, `blush`, `stubble`, `auto_blink` |
| Accessories | `accessories: Array[CharacterAccessory]`. Each entry picks a `kind` from a dropdown and sets its colours. |

**Materials:** matched to the reference.

- **Skin:** smooth plastic, roughness 0.42.
- **Clothes:** matte knitted fabric (`plastic_pattern.gdshader`), using the same speckle as `characters/cloth.gdshader`. Strength is set by `fabric_amount`; stripes and centre stripe wrap the bevelled edges.
- **Prints:** `shirt_print` puts a slogan on the shirt front in a serif font, like the reference's graphic tees. The Pro wears "GG".
- **Glossy pieces:** hair, boots and gold stay glossy.

**Faces:** the reference style, drawn by `FaceCanvas` into a 256×230 `SubViewport`.

- Thick black ink, white ring eyes with pupils, heavy lids and bold brows.
- The face quad is 1.22 × 1.10, covering most of the head front.
- Expressions: Noob `cheer` (new: ring eyes, raised brows, big grin), Pro `dadsmirk` (ring eyes, raised brow, smirk), Rich Guy `grin`, Nerd `smart`, Villain `evil_grin`.
- Each face is rendered Faces cover eyes, eyebrows (with weight), mouth, plus extras like tears, sweat, vein and blush.

**Accessory library** (any character can wear any piece):

| Category | Kinds |
|---|---|
| Hair | `hair_spiky`, `hair_slick`, `hair_side_part`, `hair_widow_peak` |
| Hats | `hat_top`, `hat_cap`, `hat_beanie` |
| Eyewear | `glasses_square`, `sunglasses` |
| Outfit | `suit_front`, `hoodie`, `cape`, `belt`, `bow_tie`, `pocket_protector`, `emblem` |
| Jewellery / extras | `gold_chain`, `watch_gold`, `rings_gold`, `headphones_neck`, `wristband`, `sneakers`, `boots`, `gloves` |

**Adding a piece:** add a `d["kind"] = [_p(slot, size, pos, mat, rot, mirror, shape), ...]` entry in `accessory_library.gd`.

- `slot` is any pivot name.
- `mirror` repeats the part on the R side.
- `mat` is `main`, `dark`, `gloss`, `accent`, `accent_gold`, `gold`, `lens`, `glass`, `white`, `skin` or a `Color`.

Hats sit on top of hair, so a hat on a bald head floats. Use the accessory's `offset` to seat it.

## The five characters

| | Noob | Pro | Rich Guy | Nerd | Villain |
|---|---|---|---|---|---|
| Idea | Brand-new player, cheerful and clueless | Skilled, cool, effortless | Flashy and loaded | Clever and enthusiastic | Theatrical schemer |
| Skin | Yellow `#F5CD30` | Tan `#C68A5E` | Light `#F1C7A1` | Brown `#8D5B3C` | Pale lilac `#CFC3D9` |
| Top | Blue tee `#1E6FD9`, bare yellow arms | Charcoal hoodie, long sleeves, teal drawstrings | Navy suit jacket, white shirt, burgundy tie | Orange shirt with teal stripes, short sleeves | Dark purple tunic, crimson diamond emblem |
| Bottom | Green trousers `#4CAF3E` | Black joggers, white-soled sneakers with teal stripe | Navy suit trousers, black shoes | Khaki trousers, brown belt with gold buckle | Near-black trousers, glossy boots |
| Head | Bald (classic blank block) | Swept spiky hair with teal tips | Slick brown hair, black top hat with gold band | Neat side-parted hair | Glossy hair with a widow's peak and swept-back points |
| Face | `happy`: dot eyes, open grin | `smug`: half-lidded eyes, raised brow, smirk | `grin`: toothy grin under sunglasses | `smart`: big bright eyes, raised brow, small smile | `evil_grin`: sly eyes, heavy angled brows (2.2×), toothy grin |
| Extras | none | Neck headphones, teal wristband | Gold chain + medallion, gold watch, gold rings, gold buttons, pocket square, white cuffs | Square glasses, red bow tie, pocket protector with pens | Long cape with crimson lining and high collar, gold clasps, black gloves |
| Silhouette | Plain box, shortest | Spiky top | Tallest (top hat) | Glasses line | Collar and cape behind |

All five are original combinations of generic archetypes, colours and primitive shapes. None copies a specific copyrighted character. The Noob's yellow, blue and green is the generic community "new player" palette you asked for.

## Gallery

`res://previews/character_gallery.tscn` (built by the builder) stands the lineup in the reference video's living room:

- **Set:** `res://sets/living_room_set.gd` (`LivingRoomSet`, a `@tool` node). It is built from the room helpers copied from the prototype (`res://sets/world.gd`, `floor.gdshader`, `wall.gdshader`).
- **What's in the room:**
  - pastel blue walls with white trim, a warm plank floor and a mustard knit rug
  - a red door, a blue-rimmed clock and a navy sofa
  - a TV, a table and a green notice board
  - white-framed windows onto a sunny yard with trees and houses
- **Width:** the room is 28 × 22 so all five fit.
- **Shadows:** the front wall and ceiling don't cast shadows, so the lights reach the actors.
- **Colour grade (the reference's, pushed further):**
  - blue procedural sky
  - warm ambient light
  - SSAO 2.2 and SSIL for contact shadows and bounce light
  - gentle bloom
  - saturation 1.5×, contrast 1.18×
- **Three-point lighting:**
  - **KeyLight:** warm sun from the front-left, 1.6, with shadows.
  - **FillLight:** cool, 0.35.
  - **RimLight:** from behind, 0.6.
  - The room's own ceiling lamp and fill lamp add warm interior light.
- **Camera:** 52° field of view, inside the room, framing the whole lineup. Name labels float above each character.
- **Controls when run:**
  - left-drag to orbit, wheel to zoom, right- or middle-drag to pan
  - `1`–`5` focus a character, `0` shows the lineup
  - `T` turntable, `F` reset to the front
  - `E` cycles everyone through expressions

## Validation

`tests/test_characters.gd`: **576 checks, 0 failed.** The report is in `output/character_tests/report.md`. It checks:

- **Hierarchy:** every pivot exists under the right parent, and each part has exactly one `BoxMesh` of the spec size.
- **Joints:**
  - Every limb pivot sits at the top of its limb.
  - Rotating shoulder, elbow, hip, knee or neck keeps the joint fixed and the limb length constant.
  - `rotation.x = -90°` swings limbs forward, and `reset_pose()` restores the rest pose.
- **Shape:** every body part is a smooth rounded mesh of the spec size, with no sharp-edged `BoxMesh` anywhere.
- **Consistency:** all five share identical joint positions and a 5.2 body height. The lowest point is exactly on the floor (sneaker soles and boots included), and arms clear the torso.
- **Accessories:** every kind is in the library and every piece is built (mirrored ones twice). Eyewear sits in front of the face.
- **Face:** the configured expression shows, and `set_expression` reaches the face.
- **Rebuild and swapping:**
  - Rebuilding twice leaves no duplicate nodes.
  - Accessories can be added and removed at runtime.
  - Colour changes rebuild the materials.
- **Factory:** overrides apply, the base body loads bare, unknown ids return null, `create_roster` gives five, and the legacy `create("mom")` still works.
- **Look:** clothes use the knitted fabric shader, the shirt print is generated, and the gallery stands in the living-room set.
- **Scenes:**
  - The base scene holds only the 17-node skeleton.
  - Each character `.tscn` is an inherited scene with one node.
  - The gallery has five characters, key/fill/rim lights with one shadow-casting light, a ground, a camera and an environment.

The existing animation library tests still pass: 0 failed checks.

Preview renders are in `output/character_previews/`:

- `lineup_front.png`, `lineup_34.png`, `lineup_back.png`
- `<id>_turnaround.png` (front, 3/4, side and back)
- `faces.png`

## Known limits and next steps

- **Animation:** the comedy animation library targets the legacy six-part R6 rig, which has different node names and no elbows, knees or neck. It does not drive these characters yet. The planned fix is to retarget it onto this skeleton, which uses the same +Z facing, once the look is approved.
- **Hard surfaces:** everything is rigid boxes. Capes and hair don't simulate, and the cape can clip if an arm swings far back.
- **Faces:** faces are a texture decal. Expression changes are instant swaps, with no tweened brows or mouth.
- **Reflections:** metals rely on a reflection source. The gallery provides a sky; episode sets should do the same, or gold looks flatter.
