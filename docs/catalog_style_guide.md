# Catalog Style Guide (style study, not copies)

On 2026-12-04 I sampled the Roblox Marketplace in Chrome (search "roblox", all six types). For several items per type I opened the item and rotated its 3D viewer. This guide records the **shared conventions**: proportions, edges, finish, colour and lighting. No individual item is reproduced. Everything in `res://characters/accessories/`, the body types and `res://sets/` is an original design that follows these rules.

## Viewer lighting (how every item is presented)

- Backdrop: flat pale grey-blue (#EEF0F4) with no floor and no visible shadow.
- Soft, bright, almost shadowless key light from the upper front-left, plus strong ambient.
- Gentle shading gradients, and a mild specular highlight on plastic or rubber parts.
- Colours read clean and saturated. Darks stay detailed and are never crushed.

## Bodies

| Type seen | Proportions | Edges | Our original version |
|---|---|---|---|
| Classic blocky (R6) | Torso 2×2×1, limbs 1×2×1 touching, rounded-block head | Small bevel | `CLASSIC` (default) |
| Rounded "2.0" style | Head about 27% of height, torso narrowing to the waist, slim limbs, mitten hands | Large radii, smooth | `ROUNDED` |
| Mini / chibi | Head about 45% of height, very rounded; short soft limbs; small torso with a belt line | Very soft | `MINI` |
| Muscular | Wide tapered chest, thick arms, wider stance | Medium radii | `MUSCLE` |
| Flat-panel blocky | Limbs built from offset slabs | Sharp | not built: reads as a glitch effect |

Base skin in the viewer is a neutral light grey or white, and the head carries the default face: two vertical oval eyes and a short line mouth.

## Clothing

- **Classic shirts and pants** are textures wrapped on the block body. Typical looks are a black tee with a big logo print, or a white tee with a small chest badge.
- **3D layered items** (shoes especially) are detailed, soft-edged meshes:
  - matte canvas uppers with a stitch texture
  - semi-gloss white rubber soles with a dark stripe
  - white laces and a toe cap
- Fabric is always **matte with a fine weave or noise**. Rubber and plastic parts are **semi-gloss**.

## Accessories

- Hats: caps, visors, a trapper hat. Necklaces: a chunky chain with a pendant. Held items: a sign on a stick. Also badges and logos.
- Geometry is **low-poly with visible facets**. A cap dome is roughly 12-sided, with a curved brim and a top button. Pieces are slightly chunky, never thin.
- Surfaces are matte fabric with noise. Logos are raised, outlined badges.
- Colour comes from strong primaries (red, black, white) with high contrast.

## Backgrounds

These are flat images behind the avatar. Two looks recur:

- **Classic baseplate world:**
  - a grey studded baseplate with a tile texture
  - lollipop trees (a ball canopy on a block trunk)
  - low grey block walls
  - a bright blue sky with chunky block clouds
- **Party room:** warm yellow walls, red ceiling beams, arched windows, a glossy blue floor and a glowing rainbow dance floor.

## Animations

- R6 animation packs and emotes: rigid limbs, poses built from whole-limb rotations, exaggerated silhouettes.
- These map onto the existing joint pivots. **They are not built here**, because animation work waits for your approval of the look.

## Makeup

- Decals layered on the face: lip colour, cheek stickers (a small smiley or star), sticker clusters and stud-pattern face paint.
- Our version: `freckles`, `cheek_sticker` (star / heart / smile) and `face_paint` (cheek stripes) options on the drawn face.

## Rules we build to

1. **Chunky and readable:** no part thinner than about 0.05 units, and silhouettes that read at phone size.
2. **Edges:**
   - bodies get a small bevel (classic) or large radii (rounded, mini);
   - hats and hair are low-poly faceted;
   - rubber and plastic have soft bevels.
3. **Finish:**
   - fabric: roughness 0.85 with weave noise;
   - skin and plastic: roughness about 0.4;
   - rubber: about 0.35;
   - gold and metal: metallic 0.7.
4. **Colour:** saturated primaries with high contrast between garment pieces; one accent colour per item.
5. **Fit:** every accessory refits onto any body type through `AccessoryLibrary.AUTHOR_BODY`.

## What was built (all original)

| Type | Items | Saved as |
|---|---|---|
| Bodies | classic, rounded, mini, muscle (`CharacterBase.body_type`) | `res://characters/bodies/<type>.tscn` |
| Hair | bun, curly, long_straight, messy_locks, ponytail (+ side_part, slick, spiky, widow_peak) | `res://characters/accessories/hair/*.tres` |
| Hats | cap_dome, visor, hat_bucket, hat_trapper, crown_party, headphones_over (+ hat_top, hat_cap, hat_beanie) | `.../hats/*.tres` |
| Eyewear | glasses_square, sunglasses | `.../eyewear/*.tres` |
| Clothing | zip_jacket, skirt, backpack, scarf (+ hoodie, suit_front, cape, belt, bow_tie, pocket_protector, emblem, gloves) | `.../clothing/*.tres` |
| Shoes | canvas_sneakers (+ sneakers, boots) | `.../shoes/*.tres` |
| Extras | chain_chunky, held_sign (+ gold_chain, watch_gold, rings_gold, headphones_neck, wristband) | `.../extras/*.tres` |
| Makeup | freckles, cheek_sticker (star / heart / smile), face_paint | options on `CharacterBase` |
| Backgrounds | living room, baseplate world, party room | `res://sets/*.tscn` (`LivingRoomSet`, `BaseplateSet`, `PartyRoomSet`) |

Every item is also exported as a glTF model in `res://exports/`:

- `accessories/<category>/<kind>.glb`
- `bodies/<type>.glb`
- `characters/<id>.glb`
- `sets/<name>.glb`

Shaders become plain colours in the export, and faces are baked into textures.

**Using a piece:** drag a `.tres` into any character's `accessories` list in the inspector, or load it in code:

```gdscript
c.accessories = [load("res://characters/accessories/hats/cap_dome.tres")]
```

Pieces refit to the character's body type automatically.

**Commands:**

```bash
GD=~/Downloads/Godot.app/Contents/MacOS/Godot
$GD --headless --path . --script res://tools/godot/build_catalog.gd [-- --force]   # (re)write the item, body and set files
$GD --path . res://previews/catalog_gallery.tscn                                   # browse: ←/→ category, drag orbit, T turntable
$GD --path . --script res://tools/godot/render_catalog.gd                          # output/catalog_previews/*.png
$GD --path . --script res://tools/godot/export_glb.gd                              # res://exports/**/*.glb
$GD --headless --path . --script res://tests/test_catalog.gd                       # 547 checks
```

**Tests:** `tests/test_catalog.gd` checks:

- **Body types:** each one stands on the floor, its joints sit and swing correctly, the face fits the head, and the arms clear the torso.
- **Accessories:** every piece's file loads and builds fully on all four body types.
- **Makeup:** the options reach the face.
- **Backgrounds:** all three build.
- **Catalog gallery:** it shows all 8 categories and every item.
- **Exports:** every item has a `.glb`.

## Costume rules from the second reference clip (84 frames: living room and classroom)

- **Painted shading on every garment** (`plastic_pattern.gdshader`):
  - each part darkens toward its edges and bottom and is lighter at the top;
  - trousers carry soft, irregular creases, and sleeves carry lighter ones;
  - the muscle body's shirt gets chest-split and ab grooves.
- **Knit, prints and fabrics:**
  - `fabric_amount` controls the knit;
  - `shirt_print` puts a slogan on the shirt;
  - fabrics: plaid, polka dots and denim twill (`denim`).
- **Garment details** on every outfit (`garment_details`): collar, shirt hem, sleeve cuffs, trouser side seams, pocket lines, trouser cuffs and shoe soles.
- **Garments dress the body** (`AccessoryLibrary.GARMENT_BODY`): jackets, hoodies and the suit colour the torso and make the sleeves long; overalls colour the trousers.
- **Hair** uses `hair.gdshader`: darker underneath, lighter streaks down each lock, and less gloss on pointed locks.
- **Hats are the top layer** (`AccessoryLibrary.HAT_LINES`): hair above a closed hat's line is hidden or trimmed, while fringe and side locks below it stay. Open-top pieces (visor, party crown, headphones) let hair show.
- **New pieces:** `varsity_jacket` and `overalls`. Richer `zip_jacket`, `skirt` (pleats and bow), `backpack` and `scarf`.
- **New catalog category:** `outfits`, with seven complete original looks.
