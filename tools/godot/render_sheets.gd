extends SceneTree
## Renders a contact sheet per action: all five characters at several moments of the action.
## Run (needs a window, not --headless):
##   godot --path . --script res://tools/godot/render_sheets.gd -- [out_dir] [action ...]

const SAMPLES := 5
var out_dir := "output/anim_sheets"
var only: Array = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	if args.size() > 1: only = args.slice(1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(out_dir))
	_run.call_deferred()

func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 640)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var stage := GalleryStage.build(vp)
	stage.frame(-1, 11.5)
	var anims: Array = stage.animators
	for a in anims: a.auto_advance = false
	for action in CharacterAnimator.action_names():
		if only.size() > 0 and not only.has(action): continue
		var len := CharacterAnimator.library().get_animation(action).length
		var sheet := Image.create(800, 320 * SAMPLES, false, Image.FORMAT_RGB8)
		for a in anims:
			a.rig.rotation.y = 0.0
			a.play_action(action, {"blend": 0.0, "loop": false})
			a.step(0.0)
		var t := 0.0
		for i in SAMPLES:
			var target := len * float(i + 1) / SAMPLES - 0.001
			while t < target:
				var d := minf(1.0 / 30.0, target - t)
				for a in anims: a.step(d)
				t += d
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(800, 320, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(0, 0, 800, 320), Vector2i(0, 320 * i))
		sheet.save_png(ProjectSettings.globalize_path("res://").path_join(out_dir).path_join("%s.png" % action))
		print("sheet ", action)
	quit()
