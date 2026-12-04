class_name CharacterAnimator
extends Node
## Shared animation interface for every cast member.
## Lives as child "Anim" of a Rig (see CharacterFactory). Drives an AnimationPlayer that plays the
## comedy AnimationLibrary, the drawn face, and small per-body corrections.
##
##   anim.play_action("walk")
##   anim.play_action("jump", {"speed": 1.3, "blend": 0.1})
##   anim.play_action("dance", {"loop": false})
##   anim.queue_action("land")
##   anim.action_finished.connect(func(a): print(a, " done"))

signal action_started(action: StringName)
## A non-looping action reached its last frame (it then holds that pose).
signal action_finished(action: StringName)
## A looping action wrapped back to its start.
signal action_looped(action: StringName)
## A new play_action() cut in before the current action finished.
signal action_interrupted(action: StringName, by: StringName)

const LIBRARY_PATH := "res://animations/comedy_animation_library.tres"
const LIB := &"comedy"
const RUNTIME_LIB := &"runtime"   # per-character copies with the loop flag flipped

## Expression name -> [FaceCanvas key, extras]. "neutral" uses the character's own default face.
const EXPRESSIONS := {
	"neutral": ["", {}], "happy": ["happy", {}], "sad": ["sad", {}], "angry": ["angry", {}],
	"shocked": ["shock", {}], "confused": ["confused", {}], "evil_grin": ["evil_grin", {}],
	"laugh": ["laugh", {}], "cry": ["sad", {"tears": true}], "worried": ["worried", {}], "dead": ["dead", {}],
}

## Global speed multiplier applied on top of each action's own speed.
@export var playback_speed := 1.0:
	set(v): playback_speed = maxf(v, 0.0); _apply_speed()
## Cross-fade time used when play_action() gets no "blend".
@export var default_blend := 0.2
## false = the caller drives time with step(delta) (frame-exact rendering).
@export var auto_advance := true
## Turn actions rotate the Body; on finish, move that turn onto the character root.
@export var bake_root_turns := true
## Lift the Body whenever a pose would push the torso, limbs or head below the character's floor
## (one rule for every body size; hair is allowed to brush the floor).
@export var ground_clamp := true

## Face keyed by the animations' "Anim:expression" track.
var expression := "neutral"
## Face forced from code (set_expression); wins over the tracks until clear_expression().
var expression_override := ""

var rig: Rig
var player: AnimationPlayer
var current_action: StringName = &""
var _key: StringName = &""          # animation actually playing ("comedy/walk" or "runtime/walk_once")
var _action_speed := 1.0
var _loop := false
var _paused := false
var _finished := true
var _last_pos := 0.0
var _time := 0.0
var _queue: Array = []              # [[action, opts], ...]
var _arm_fix := 0.0                 # extra outward arm angle for bulky bodies
var _arm_fix_applied := 0.0
var _lift_applied := 0.0            # ground clamp offset currently added to Body.position.y
var _core: Array = []               # [[MeshInstance3D, PackedVector3Array sample points], ...]

static var _library: AnimationLibrary

static func library() -> AnimationLibrary:
	if _library == null: _library = load(LIBRARY_PATH)
	return _library

## All action names in the library (excluding RESET).
static func action_names() -> PackedStringArray:
	var out := PackedStringArray()
	for n in library().get_animation_list():
		if n != &"RESET": out.append(n)
	return out

static func expression_names() -> PackedStringArray:
	return PackedStringArray(EXPRESSIONS.keys())

func _ready() -> void:
	rig = get_parent() as Rig
	assert(rig != null, "CharacterAnimator must be a child of a Rig")
	# Godot applies rotation tracks wrongly on nodes with a non-default rotation_order (the rig uses XYZ):
	# the result comes out mirrored front-to-back. The library stores quaternions, so the order only
	# matters for code that pokes Euler angles; switch the animated parts back to the default.
	for n in [rig.body, rig.head] + rig.arms + rig.legs:
		n.rotation_order = EULER_ORDER_YXZ
	player = AnimationPlayer.new()
	player.name = "Player"
	add_child(player)
	player.root_node = player.get_path_to(rig)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.add_animation_library(LIB, library())
	player.add_animation_library(RUNTIME_LIB, AnimationLibrary.new())
	player.animation_finished.connect(_on_player_finished)
	# Bulky bodies (dad) have wider torsos: open the arms a little so they don't sink into it.
	_arm_fix = maxf(float(rig.o.get("bulk", 1.0)) - 1.0, 0.0) * 0.3
	for mi in core_meshes(rig):
		_core.append([mi, _sample_points(mi.mesh, 160)])
	play_action(&"idle", {"blend": 0.0})
	step(0.0)

func _process(delta: float) -> void:
	if auto_advance: step(delta)

# ---------------------------------------------------------------- public API

## Play an action. opts: speed (float, default = action's own), loop (bool, default = action's own),
## blend (seconds of cross-fade from the current pose), from (start time in seconds).
func play_action(action: StringName, opts := {}) -> void:
	var anim := library().get_animation(action) if library().has_animation(action) else null
	if anim == null:
		push_error("Unknown action '%s'. Known: %s" % [action, ", ".join(action_names())])
		return
	if current_action != &"" and not _finished and current_action != action:
		action_interrupted.emit(current_action, action)
	_loop = opts.get("loop", anim.loop_mode != Animation.LOOP_NONE)
	_action_speed = float(opts.get("speed", anim.get_meta("speed", 1.0)))
	var blend := float(opts.get("blend", anim.get_meta("blend", default_blend)))
	_key = _resolve(action, _loop)
	current_action = action
	_finished = false
	_paused = false
	_apply_speed()
	if player.current_animation == String(_key): player.stop()  # restart the same action from the top
	player.play(_key, blend)
	var from := float(opts.get("from", 0.0))
	if from > 0.0: player.seek(from, true)
	_last_pos = player.current_animation_position
	action_started.emit(action)

## Play after the current action finishes (or wraps, for loops).
func queue_action(action: StringName, opts := {}) -> void:
	if _finished: play_action(action, opts)
	else: _queue.append([action, opts])

func clear_queue() -> void:
	_queue.clear()

## Change the current action's speed without restarting it.
func set_action_speed(speed: float) -> void:
	_action_speed = maxf(speed, 0.0); _apply_speed()

func pause() -> void: _paused = true
func resume() -> void: _paused = false
func is_paused() -> bool: return _paused
func is_finished() -> bool: return _finished

## Start the current action again from its first frame.
func restart(blend := 0.0) -> void:
	if current_action != &"": play_action(current_action, {"loop": _loop, "speed": _action_speed, "blend": blend})

func seek(t: float) -> void:
	if player.current_animation != "": player.seek(t, true)

func get_position() -> float: return player.current_animation_position if player.current_animation != "" else get_length()
func get_length() -> float: return library().get_animation(current_action).length if current_action != &"" else 0.0
func is_looping() -> bool: return _loop

## Force a face (see EXPRESSIONS) until clear_expression().
func set_expression(face: String) -> void:
	if not EXPRESSIONS.has(face) and not FaceCanvas.EX.has(face): push_warning("Unknown expression '%s'" % face)
	expression_override = face

func clear_expression() -> void:
	expression_override = ""

## Advance time. Called from _process when auto_advance, or by a renderer with a fixed step.
func step(delta: float) -> void:
	_time += delta
	_unfix_arms()
	rig.body.position.y -= _lift_applied; _lift_applied = 0.0
	if not _paused and player.current_animation != "":
		player.advance(delta)
		_check_loop()
	_fix_arms()
	if ground_clamp: _clamp_to_ground()
	_update_face()

## Meshes that must stay above the floor: body parts and the bare head (not hair, wigs or the face decal).
static func core_meshes(r: Rig) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for part in [r.body.get_node("torso")] + r.arms + r.legs:
		for mi in [part] + part.find_children("*", "MeshInstance3D", true, false):
			if mi is MeshInstance3D: out.append(mi)
	for i in mini(2, r.head.get_child_count()):   # neck + head shell, built first by Rig._head
		if r.head.get_child(i) is MeshInstance3D: out.append(r.head.get_child(i))
	return out

## Lowest point of the core meshes, in the character root's local space (floor = 0).
func lowest_point() -> float:
	var inv := rig.global_transform.affine_inverse()
	var m := INF
	for c in _core:
		var xf: Transform3D = inv * (c[0] as MeshInstance3D).global_transform
		for p in c[1]: m = minf(m, (xf * p).y)
	return m

# ---------------------------------------------------------------- internals

func _apply_speed() -> void:
	if player: player.speed_scale = playback_speed * _action_speed

## Use the shared animation when its loop flag matches; otherwise a per-character copy with it flipped.
func _resolve(action: StringName, loop: bool) -> StringName:
	var anim := library().get_animation(action)
	if (anim.loop_mode != Animation.LOOP_NONE) == loop: return StringName("%s/%s" % [LIB, action])
	var name := StringName("%s_%s" % [action, "loop" if loop else "once"])
	var rt := player.get_animation_library(RUNTIME_LIB)
	if not rt.has_animation(name):
		var copy: Animation = anim.duplicate()
		copy.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
		rt.add_animation(name, copy)
	return StringName("%s/%s" % [RUNTIME_LIB, name])

func _check_loop() -> void:
	var pos := player.current_animation_position
	if _loop and pos + 1e-4 < _last_pos:
		action_looped.emit(current_action)
		if not _queue.is_empty():
			var next: Array = _queue.pop_front(); play_action(next[0], next[1])
	_last_pos = player.current_animation_position

func _on_player_finished(anim_name: StringName) -> void:
	if anim_name != _key: return
	_finished = true
	var anim := library().get_animation(current_action)
	if bake_root_turns and anim.has_meta("root_turn"):
		rig.rotation.y += float(anim.get_meta("root_turn"))
		rig.body.rotation.y = 0.0
	action_finished.emit(current_action)
	if not _queue.is_empty():
		var next: Array = _queue.pop_front(); play_action(next[0], next[1])

func _clamp_to_ground() -> void:
	var low := lowest_point()
	if low < 0.0:
		_lift_applied = -low
		rig.body.position.y += _lift_applied

static func _sample_points(mesh: Mesh, max_points: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for s in mesh.get_surface_count():
		pts.append_array(mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	if pts.size() <= max_points: return pts
	var out := PackedVector3Array()
	var stride := float(pts.size()) / max_points
	for i in max_points: out.append(pts[int(i * stride)])
	return out

func _unfix_arms() -> void:
	if _arm_fix_applied == 0.0: return
	rig.arms[0].rotation.z += _arm_fix_applied
	rig.arms[1].rotation.z -= _arm_fix_applied
	_arm_fix_applied = 0.0

func _fix_arms() -> void:
	if _arm_fix == 0.0: return
	rig.arms[0].rotation.z -= _arm_fix   # arm_l sits at -X: outward is -Z rotation
	rig.arms[1].rotation.z += _arm_fix
	_arm_fix_applied = _arm_fix

func _update_face() -> void:
	var face := expression_override if expression_override != "" else expression
	var key := ""; var extra := {}
	if EXPRESSIONS.has(face):
		key = EXPRESSIONS[face][0]; extra = EXPRESSIONS[face][1]
	elif FaceCanvas.EX.has(face):
		key = face
	if key == "": key = rig.default_expr
	rig.now = _time
	rig.expr(key, extra, 0.0, _time if face != "shocked" else -1.0)  # no blinking while shocked
