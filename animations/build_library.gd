extends SceneTree
## Bakes ComedyActions (pose data) into res://animations/comedy_animation_library.tres.
## Run:  godot --headless --path . --script res://animations/build_library.gd

const OUT := "res://animations/comedy_animation_library.tres"
## Follow-through: head and arms trail the body by a few frames on one-shot actions.
const LAG := {"head": 0.04, "al": 0.03, "ar": 0.03}
const PARTS := {  # channel -> [node path, side sign for "out"]
	"head": ["Body/Head", 0.0], "al": ["Body/arm_l", -1.0], "ar": ["Body/arm_r", 1.0],
	"ll": ["Body/leg_l", -1.0], "lr": ["Body/leg_r", 1.0],
}

func _initialize() -> void:
	var lib := AnimationLibrary.new()
	var actions := ComedyActions.all()
	for name in actions:
		lib.add_animation(name, _build(actions[name]))
	lib.add_animation("RESET", _build({"len": 0.001, "keys": [[0.0, {"face": "neutral"}]]}))
	var err := ResourceSaver.save(lib, OUT)
	print("saved %s with %d actions (err %d)" % [OUT, actions.size(), err])
	quit(err)

func _v(a, def := Vector3.ZERO) -> Vector3:
	return def if a == null else Vector3(a[0], a[1], a[2] if a.size() > 2 else 0.0)

func _build(spec: Dictionary) -> Animation:
	var anim := Animation.new()
	var length: float = spec.len
	var loop: bool = spec.get("loop", false)
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	anim.set_meta("speed", spec.get("speed", 1.0))
	anim.set_meta("blend", spec.get("blend", 0.2))
	if spec.has("root_turn"): anim.set_meta("root_turn", spec.root_turn)
	var keys: Array = spec.keys

	var pos := _track(anim, Animation.TYPE_POSITION_3D, "Body", loop)
	var rot := _track(anim, Animation.TYPE_ROTATION_3D, "Body", loop)
	var scl := _track(anim, Animation.TYPE_SCALE_3D, "Body", loop)
	var parts := {}
	for ch in PARTS: parts[ch] = _track(anim, Animation.TYPE_ROTATION_3D, PARTS[ch][0], loop)
	var face := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(face, "Anim:expression")
	anim.value_track_set_update_mode(face, Animation.UPDATE_DISCRETE)

	var prev := {}
	for i in keys.size():
		var t: float = keys[i][0]
		var p: Dictionary = keys[i][1]
		var interior := i > 0 and i < keys.size() - 1 and not loop
		anim.position_track_insert_key(pos, t, _v(p.get("pos")))
		anim.rotation_track_insert_key(rot, t, _quat(_v(p.get("rot")), EULER_ORDER_YXZ, prev, "body"))
		anim.scale_track_insert_key(scl, t, _v(p.get("scl"), Vector3.ONE))
		for ch in PARTS:
			var e: Vector3
			if ch == "head":
				e = _v(p.get("head"))
			else:
				var a := _v(p.get(ch, ComedyActions.REST_ARM if ch.begins_with("a") else null))
				e = Vector3(-a.x, a.z, PARTS[ch][1] * a.y)   # raise/kick -> -X, out -> side-signed Z, twist -> Y
			var tt := minf(t + LAG.get(ch, 0.0), length - 0.01) if interior else t
			anim.rotation_track_insert_key(parts[ch], tt, _quat(e, EULER_ORDER_XYZ, prev, ch))
		if p.has("face"): anim.track_insert_key(face, t, p.face)
	if anim.track_find_key(face, 0.0, Animation.FIND_MODE_EXACT) == -1:
		anim.track_insert_key(face, 0.0, "neutral")
	return anim

func _track(anim: Animation, type: int, path: String, loop: bool) -> int:
	var tr := anim.add_track(type)
	anim.track_set_path(tr, path)
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
	anim.track_set_interpolation_loop_wrap(tr, loop)
	return tr

## Euler -> quaternion, kept in the same hemisphere as the previous key so cubic interpolation never spins the long way.
func _quat(e: Vector3, order: int, prev: Dictionary, ch: String) -> Quaternion:
	var q := Quaternion(Basis.from_euler(e, order))
	if prev.has(ch) and q.dot(prev[ch]) < 0.0: q = -q
	prev[ch] = q
	return q
