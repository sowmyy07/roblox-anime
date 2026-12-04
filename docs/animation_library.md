# Comedy Character Animation Library

One animation interface for all five cast members (brother, narrator, mom, dad, teacher), built on Godot 4.7 `AnimationPlayer` + `AnimationLibrary`.

```gdscript
var rig := CharacterFactory.create("mom")      # Rig + CharacterAnimator child "Anim"
add_child(rig)
var anim: CharacterAnimator = rig.get_node("Anim")
anim.play_action("walk")
anim.play_action("jump", {"speed": 1.3, "blend": 0.1})
anim.queue_action("land")
anim.play_action("facepalm")
anim.play_action("shocked_reaction")
anim.play_action("fall_backward")
anim.action_finished.connect(func(a): print(a, " finished"))
```

## Files

| Path | What it is |
|---|---|
| `res://animations/animation_controller.gd` | `CharacterAnimator`: the shared API (play, queue, speed, loop, blend, pause, restart, signals, faces). |
| `res://animations/comedy_animation_library.tres` | The baked `AnimationLibrary`: 20 actions + `RESET`. **Generated, so don't hand-edit it.** |
| `res://animations/comedy_actions.gd` | Source data: pose-to-pose keyframes for every action. Edit this. |
| `res://animations/build_library.gd` | Bakes `comedy_actions.gd` into the `.tres`. |
| `res://characters/character_factory.gd` | `CharacterFactory.create(id)`: builds a cast member from `CastSpec` and attaches the controller. |
| `res://characters/{rig,face,k,cast}.gd`, `cloth.gdshader` | Character builder copied from the earlier Godot prototype (`~/Documents/ClaudeDocs/why-godot`). Asset paths point at `res://assets/characters/kit/`. `face.gd` gains `sad`, `confused`, `evil_grin`. |
| `res://assets/characters/kit/` | Body kit GLB, wig GLB, shirt and wig textures, `kit.json`. |
| `res://assets/characters/source/` | The Roblox face-mask GLB + texture you supplied (stored, not used yet; see "Character look"). |
| `res://demos/animation_gallery.tscn` | Preview gallery (main scene). |
| `res://demos/gallery_stage.gd` | Shared set: floor, lights, camera, all five characters. |
| `res://tests/test_animation_library.gd` | Plays every action on every character and checks the API. |
| `res://tools/godot/render_sheets.gd` | Renders a contact sheet per action (all five characters, 5 moments). |
| `res://tools/godot/gallery_screenshot.gd` | Opens the gallery, plays an action, saves a screenshot. |

## Commands

```bash
GD=~/Downloads/Godot.app/Contents/MacOS/Godot
cd ~/Documents/roblox-shorts-studio
$GD --headless --path . --import                                        # first run / after adding scripts
$GD --headless --path . --script res://animations/build_library.gd      # re-bake after editing comedy_actions.gd
$GD --headless --path . --script res://tests/test_animation_library.gd  # exit 0 = all checks pass
$GD --path . --script res://tools/godot/render_sheets.gd -- output/anim_sheets [action ...]
$GD --path .                                                            # opens the gallery
```

## Actions

| Action | Length | Loops | Notes |
|---|---|---|---|
| idle | 2.4 s | yes | Breathing, small head drift. |
| walk | 0.9 s | yes | Opposite arm/leg, hip twist, passing-pose bob. In place. |
| run | 0.56 s | yes | Forward lean, big arm pump, squash at each contact. In place. |
| jump | 1.15 s | no | Squash anticipation, stretch take-off, tucked apex, flail, squash landing. |
| land | 0.85 s | no | Heavy impact squash with arms thrown out, rebound. Chain it after `jump` or a fall from a height. |
| turn_left / turn_right | 0.7 s | no | Head leads, body overshoots and settles. The 90° turn moves onto the character root on finish. |
| facepalm | 2.1 s | no | Wind-up, hand slaps face, head drops, slow disappointed shake, recover. |
| shocked_reaction | 1.4 s | no | Dip, jolt up off the floor with hands up, tremble, settle. |
| laugh | 1.2 s | yes | Lean back holding belly, then forward knee slap, bouncing. |
| cry | 1.6 s | yes | Slumped, hands rubbing eyes, shoulder sobs, tears. |
| angry_stomp | 1.7 s | no | Two stomps with squash, then arms crossed, nose up (holds). |
| point_forward | 1.2 s | no | Pull back, snap to point with overshoot, jabs (holds the point). |
| shrug | 1.3 s | no | Shoulders/palms up, head tilt, confused face. |
| celebrate | 1.5 s | no | Crouch, jump with both arms up, fist pumps. |
| fall_backward | 1.6 s | no | Arms windmill, topples back, bounce, lies flat (holds). |
| fall_forward | 1.5 s | no | Reaches out, face-plants, legs kick up, lies (holds). |
| trip_and_fall | 2.0 s | no | Mid-walk catch, stumbling hops, flailing, face-plant (holds). Drifts 0.6 forward. |
| dance | 1.6 s | yes | Disco arms on the beat, hip sway, clap-turns. |
| confused_head_tilt | 1.7 s | no | Big head tilt with overshoot, scratches head, recovers. |

One-shot actions either return to a neutral pose or **hold their final pose** (falls, angry_stomp, point_forward). Use `blend` on the next `play_action` to get up smoothly.

## Facial expressions

`anim.set_expression(name)` forces a face until `anim.clear_expression()`; otherwise each action's face track picks it.

| Name | Face drawn | Name | Face drawn |
|---|---|---|---|
| happy | big smile | confused | wide eyes, one raised brow, wavy mouth |
| sad | half-lidded, sad brows, frown | evil_grin | sly eyes, angry brows, toothy grin |
| angry | angry eyes, gritted teeth, red vein | laugh | closed arcs, open mouth |
| shocked | wide eyes, "o" mouth (no blinking) | cry | sad face + tears |
| neutral | the character's own default face | dead / worried | used by falls / available |

Faces are drawn line art (`FaceCanvas`), matching the simple Roblox faces in the reference frames. Each character keeps its own eye colour, lashes, glasses, stubble and blush. Blinks are automatic, and there's a small head pop on each expression change.

## Controller API (`CharacterAnimator`)

| Member | Purpose |
|---|---|
| `play_action(name, opts := {})` | `opts`: `speed` (float), `loop` (bool, overrides the action's default), `blend` (cross-fade seconds, default 0.2), `from` (start time). Interrupts the current action. |
| `queue_action(name, opts := {})` | Plays when the current action finishes (or next wraps, for loops). `clear_queue()` empties it. |
| `set_action_speed(s)` / `playback_speed` | Per-action speed, and a global multiplier on top of it. |
| `pause()`, `resume()`, `restart(blend := 0)`, `seek(t)` | Playback control. |
| `get_position()`, `get_length()`, `is_looping()`, `is_paused()`, `is_finished()`, `current_action` | State. |
| `set_expression(face)`, `clear_expression()` | Face override. |
| `step(delta)` + `auto_advance = false` | Drive time yourself for frame-exact rendering (e.g. 1/30 s per frame). |
| `action_names()`, `expression_names()`, `library()` | Static helpers. |
| `bake_root_turns` (default on) | Moves the turn onto the root when `turn_left` / `turn_right` finish. |
| `ground_clamp` (default on) | Lifts the Body when a pose would push torso, limbs or head below the floor. |

**Signals:** `action_started(action)`, `action_finished(action)` (one-shots, once, at the last frame), `action_looped(action)` (each wrap), `action_interrupted(action, by)`.

## How it works

- **One rig, one library.** `CharacterFactory` builds every cast member from the same body kit, so the node paths are identical: `Body`, `Body/Head`, `Body/arm_l`, `Body/arm_r`, `Body/leg_l`, `Body/leg_r`, plus `Anim:expression` for the face. Every action keys all of them, so actions never leave stale poses behind.
- **Pose-to-pose authoring.** `comedy_actions.gd` lists key poses in readable units (raise/out for arms, kick for legs, lean/turn/tilt for the body, nod/look/tilt for the head). The builder converts them to quaternion rotation tracks with cubic interpolation, plus Body position and scale tracks. Quaternions are kept in one hemisphere so nothing spins the long way.
- **Quality rules in the data.**
  - Anticipation keys come before big moves (crouch before jumps, wind-up before the facepalm, pull-back before the point).
  - Overshoot and settle keys follow them.
  - Squash and stretch happen on the Body around the feet.
  - Speeds differ per action.
- **Follow-through.** On one-shot actions the builder delays head keys by 0.04 s and arm keys by 0.03 s, so they trail the body. Loops have that overlap keyed by hand.
- **Per-body corrections at runtime.**
  - Dad's wider torso opens his arms slightly (`bulk`).
  - The ground clamp keeps every body size on the floor, so one lying pose fits a 1.14× brother and a 1.38× dad.
- **Godot quirk handled.** Rotation tracks are applied mirrored front-to-back on nodes whose `rotation_order` isn't the default. The rig uses XYZ, so the controller sets the animated parts back to YXZ on `_ready`.

## Test results

`tests/test_animation_library.gd` plays each of the 20 actions on each of the 5 characters at 30 fps. It checks:

- **Signals:** one-shots finish exactly once; loops wrap and never "finish".
- **Floor:** the torso, limbs and head never go below the floor, using exact vertices with a 0.02 tolerance.
- **Clipping:** arm sample points never sink more than 0.08 into the torso box on more than 10% of frames.
- **Numbers:** no non-finite transforms.

It also checks the API:

- interruption signal
- 2× speed finishing at half length
- global `playback_speed`
- loop overrides in both directions
- `queue_action` chaining jump → land
- pause holding the playhead, resume, restart
- cross-fade giving an in-between pose
- turns baked onto the root
- every expression reaching the face
- face tracks driving the face
- unknown action rejected

Latest run: **100 / 100 character-action runs pass, 0 failed checks, 0 arm-clip frames.** The full table is in `output/anim_tests/report.md`, and contact sheets are in `output/anim_sheets/`.

## Gallery

Open the project (`$GD --path .`). The left panel has:

- **Character:** all five, or one with the camera framing it.
- **Action list:** click to play.
- **Play / Pause / Restart.**
- **Speed** and **Blend** sliders.
- **Loop:** default, on or off.
- **Face:** auto or a forced expression.
- **Reset positions:** after turns.
- **Status line and event log:** shows the started, finished, looped and interrupted signals.

Keys: Space pause/resume, R restart, Up/Down change action.

## Character look

The cast is the R6-style block body with drawn faces from the earlier Godot prototype, modelled on the reference video's characters. The face-mask GLB you supplied (`assets/characters/source/roblox_facemask_v2.glb`) has a slimmer "Woman Body" and nine heads sharing one sheet of glossy anime-style eyes. That's a different style from the reference's simple Roblox faces, so it's stored but not wired in. The rig can already render sheet faces (`"sheet": n` in a cast entry) if you want it later.

## Known limits

- Walk, run and dance are in place. Moving the root across the set is the episode's job (tween `rig.position` while walk plays).
- Arms and legs are rigid R6 parts (no elbows or knees), which is the Roblox look.
- Hair and wigs may brush through the floor in lying poses; the ground clamp ignores hair on purpose so long hair doesn't make bodies float.
- Characters standing 3 units apart touch fingertips when arms go wide (gallery spacing only).
