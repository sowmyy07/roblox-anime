extends SceneTree
## Plays every action on every character and checks the controller API.
## Run:  godot --headless --path . --script res://tests/test_animation_library.gd
## Exit code 0 = all checks passed. Writes output/anim_tests/report.md.

const DT := 1.0 / 30.0
const FLOOR_TOL := 0.02        # how far (character-local units) torso/limbs/head may dip below the floor; hair is not checked
const CLIP_DEPTH := 0.08       # body-local units an arm may sink into the torso before it counts
const CLIP_FRAMES := 0.10      # fraction of frames allowed over CLIP_DEPTH

var failures: Array[String] = []
var rows: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, msg: String) -> void:
	if not ok: failures.append(msg)

func _run() -> void:
	var lib := CharacterAnimator.library()
	var actions := CharacterAnimator.action_names()
	check(actions.size() == 20, "expected 20 actions, found %d" % actions.size())
	rows.append("| character | action | length | loop | finished | looped | min floor y | arm clip frames | result |")
	rows.append("|---|---|---|---|---|---|---|---|---|")
	for id in CharacterFactory.CAST:
		for action in actions:
			await _test_action(id, action, lib.get_animation(action))
	await _test_api()
	_write_report(actions.size())
	print("%d checks failed" % failures.size())
	for f in failures: print("FAIL ", f)
	quit(1 if failures.size() > 0 else 0)

func _spawn(id: String) -> Array:
	var rig := CharacterFactory.create(id)
	root.add_child(rig)
	await process_frame
	var a: CharacterAnimator = rig.get_node("Anim")
	a.auto_advance = false
	return [rig, a]

func _test_action(id: String, action: String, anim: Animation) -> void:
	var s: Array = await _spawn(id)
	var rig: Rig = s[0]; var a: CharacterAnimator = s[1]
	var counts := {"finished": 0, "looped": 0}
	a.action_finished.connect(func(n): if n == action: counts.finished += 1)
	a.action_looped.connect(func(n): if n == action: counts.looped += 1)
	var loop := anim.loop_mode != Animation.LOOP_NONE
	var speed: float = anim.get_meta("speed", 1.0)
	var duration := anim.length / speed * (1.6 if loop else 1.0) + 0.3
	a.play_action(action, {"blend": 0.0})
	var torso := _torso_box(rig)
	var min_y := INF; var clip_frames := 0; var frames := 0; var bad_num := false
	var t := 0.0
	while t < duration:
		a.step(DT); t += DT; frames += 1
		min_y = minf(min_y, _min_world_y(rig))
		if _arm_clip_depth(rig, torso) > CLIP_DEPTH: clip_frames += 1
		for n in [rig.body, rig.head] + rig.arms + rig.legs:
			if not n.transform.is_finite(): bad_num = true
	var ok_signals: bool = (counts.finished == 0 and counts.looped >= 1) if loop else (counts.finished == 1)
	var ok_floor := min_y >= -FLOOR_TOL
	var ok_clip := float(clip_frames) / frames <= CLIP_FRAMES
	check(ok_signals, "%s/%s signals finished=%d looped=%d" % [id, action, counts.finished, counts.looped])
	check(ok_floor, "%s/%s sinks %.2f below the floor" % [id, action, -min_y])
	check(ok_clip, "%s/%s arm inside torso on %d/%d frames" % [id, action, clip_frames, frames])
	check(not bad_num, "%s/%s produced a non-finite transform" % [id, action])
	rows.append("| %s | %s | %.2fs | %s | %d | %d | %.3f | %d/%d | %s |" % [id, action, anim.length, "yes" if loop else "no",
		counts.finished, counts.looped, min_y, clip_frames, frames, "ok" if ok_signals and ok_floor and ok_clip and not bad_num else "FAIL"])
	rig.queue_free()

## Torso box in Body-local space.
func _torso_box(rig: Rig) -> AABB:
	var torso: MeshInstance3D = rig.body.get_node("torso")
	return torso.transform * torso.get_aabb()

## How deep the deepest arm sample point sits inside the torso box (Body space), 0 if outside.
func _arm_clip_depth(rig: Rig, box: AABB) -> float:
	var deepest := 0.0
	for arm in rig.arms:
		for k in [0.45, 0.65, 0.85]:
			var p: Vector3 = arm.transform * Vector3(0, -rig.arm_len * k, 0)
			if box.has_point(p):
				var d := minf(minf(p.x - box.position.x, box.end.x - p.x), minf(minf(p.y - box.position.y, box.end.y - p.y), minf(p.z - box.position.z, box.end.z - p.z)))
				deepest = maxf(deepest, d)
	return deepest

## Exact lowest vertex of the core meshes in the character root's space (floor = 0).
var _verts := {}
func _min_world_y(rig: Rig) -> float:
	var inv := rig.global_transform.affine_inverse()
	var m := INF
	for mi in CharacterAnimator.core_meshes(rig):
		if not _verts.has(mi.mesh):
			var pts := PackedVector3Array()
			for sf in mi.mesh.get_surface_count(): pts.append_array(mi.mesh.surface_get_arrays(sf)[Mesh.ARRAY_VERTEX])
			_verts[mi.mesh] = pts
		var xf: Transform3D = inv * mi.global_transform
		for p in _verts[mi.mesh]: m = minf(m, (xf * p).y)
	return m

func _run_for(a: CharacterAnimator, seconds: float) -> void:
	var t := 0.0
	while t < seconds: a.step(DT); t += DT

func _test_api() -> void:
	var s: Array = await _spawn("brother")
	var rig: Rig = s[0]; var a: CharacterAnimator = s[1]
	var log: Array = []
	a.action_started.connect(func(n): log.append("start:" + n))
	a.action_finished.connect(func(n): log.append("finish:" + n))
	a.action_interrupted.connect(func(n, by): log.append("interrupt:%s>%s" % [n, by]))

	# interruption
	a.play_action("facepalm"); _run_for(a, 0.3); a.play_action("walk")
	check(log.has("interrupt:facepalm>walk"), "interrupt signal missing: %s" % [log])
	check(a.current_action == &"walk", "walk should be current after interrupt")

	# speed: jump at 2x finishes in about half its length
	log.clear(); a.play_action("jump", {"speed": 2.0, "blend": 0.0})
	var len := CharacterAnimator.library().get_animation("jump").length
	_run_for(a, len / 2.0 - 0.1); check(not log.has("finish:jump"), "2x jump finished too early")
	_run_for(a, 0.2); check(log.has("finish:jump"), "2x jump did not finish at half length")

	# global playback speed
	log.clear(); a.playback_speed = 0.5; a.play_action("land", {"blend": 0.0})
	_run_for(a, 0.85 + 0.1); check(not log.has("finish:land"), "playback_speed 0.5 ignored")
	_run_for(a, 0.85); check(log.has("finish:land"), "land at half speed never finished")
	a.playback_speed = 1.0

	# loop override both ways
	log.clear(); a.play_action("dance", {"loop": false, "blend": 0.0}); _run_for(a, 1.8)
	check(log.has("finish:dance"), "dance with loop=false should finish")
	var looped := [0]; a.action_looped.connect(func(n): looped[0] += 1)
	log.clear(); a.play_action("facepalm", {"loop": true, "blend": 0.0}); _run_for(a, 4.5)
	check(not log.has("finish:facepalm") and looped[0] >= 2, "facepalm with loop=true should loop (looped %d)" % looped[0])

	# queue: jump then land
	log.clear(); a.play_action("jump", {"blend": 0.0}); a.queue_action("land"); _run_for(a, len + 0.1)
	check(log.has("finish:jump") and log.has("start:land") and a.current_action == &"land", "queued land did not follow jump: %s" % [log])

	# pause / resume / restart
	a.play_action("walk", {"blend": 0.0}); _run_for(a, 0.2)
	var p0 := a.get_position(); a.pause(); _run_for(a, 1.0)
	check(is_equal_approx(a.get_position(), p0), "pause did not hold the playhead")
	a.resume(); _run_for(a, 0.1); check(a.get_position() > p0, "resume did not advance")
	a.restart(); check(a.get_position() < 0.01, "restart did not rewind")

	# blending: a 0.4s cross-fade gives an in-between pose
	a.play_action("idle", {"blend": 0.0}); _run_for(a, 0.5)
	var arm := rig.arms[1]
	var q_idle := arm.quaternion
	a.play_action("point_forward", {"blend": 0.4}); _run_for(a, 0.6)
	var q_target := arm.quaternion
	a.play_action("idle", {"blend": 0.0}); _run_for(a, 0.5)
	a.play_action("point_forward", {"blend": 0.4}); _run_for(a, 0.1)
	var q_mid := arm.quaternion
	check(q_mid.angle_to(q_idle) > 0.05 and q_mid.angle_to(q_target) > 0.05, "blend did not produce an in-between pose")

	# root turns are baked onto the character on finish
	rig.rotation.y = 0.0; a.play_action("turn_left", {"blend": 0.0}); _run_for(a, 0.8)
	check(absf(rig.rotation.y - PI / 2) < 0.01 and absf(rig.body.rotation.y) < 0.01, "turn_left not baked (root %.2f body %.2f)" % [rig.rotation.y, rig.body.rotation.y])
	a.play_action("turn_right", {"blend": 0.0}); _run_for(a, 0.8)
	check(absf(rig.rotation.y) < 0.01, "turn_right did not return to 0 (%.2f)" % rig.rotation.y)

	# expressions reach the drawn face
	for e in ["happy", "sad", "angry", "shocked", "confused", "evil_grin", "cry", "neutral"]:
		a.set_expression(e); a.step(DT)
		var want: String = CharacterAnimator.EXPRESSIONS[e][0] if CharacterAnimator.EXPRESSIONS[e][0] != "" else rig.default_expr
		check(rig.face.expr == want, "expression %s -> face %s (want %s)" % [e, rig.face.expr, want])
	check(rig.face.o.get("tears", false) == false, "tears should clear after cry")
	a.clear_expression(); a.play_action("angry_stomp", {"blend": 0.0}); _run_for(a, 0.3)
	check(rig.face.expr == "angry", "angry_stomp track should drive the angry face (got %s)" % rig.face.expr)

	# unknown action is rejected without changing the current one
	a.play_action("walk", {"blend": 0.0}); a.play_action("moonwalk")
	check(a.current_action == &"walk", "unknown action changed the current action")
	rig.queue_free()

func _write_report(n: int) -> void:
	var dir := ProjectSettings.globalize_path("res://output/anim_tests")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("report.md"), FileAccess.WRITE)
	f.store_line("# Animation library test report\n")
	f.store_line("%d actions x %d characters. %d failed checks.\n" % [n, CharacterFactory.CAST.size(), failures.size()])
	for fl in failures: f.store_line("- FAIL " + fl)
	f.store_line("")
	for r in rows: f.store_line(r)
