extends SceneTree
## Loads exported .glb files back from disk (as any other tool would) and renders them side by side:
##   godot --path . --script res://tools/godot/preview_glb.gd -- out.png file1.glb file2.glb ...

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var w := Node3D.new()
	vp.add_child(w)
	w.add_child(BaseplateSet.make_environment())
	var files := args.slice(1)
	for i in files.size():
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(files[i]), st) != OK:
			push_error("cannot load " + files[i]); continue
		var n: Node3D = doc.generate_scene(st)
		n.position.x = (i - (files.size() - 1) * 0.5) * 4.6
		w.add_child(n)
	var cam := Camera3D.new()
	cam.fov = 40
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 4.5, 16 + files.size() * 1.5), Vector3(0, 2.6, 0))
	for i in 6: await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(args[0]))
	print("saved ", args[0])
	quit()
