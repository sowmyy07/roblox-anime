extends SceneTree
## Opens the gallery, plays one action, and saves a screenshot. Usage: -- out.png [action] [seconds]
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var scene: Node = load("res://demos/animation_gallery.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var action: String = args[1] if args.size() > 1 else "dance"
	var idx := Array(CharacterAnimator.action_names()).find(action)
	scene.action_list.select(idx); scene._play()
	var secs := float(args[2]) if args.size() > 2 else 0.6
	var t := 0.0
	while t < secs:
		await process_frame; t += 1.0 / 60.0
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0] if args.size() > 0 else "/tmp/gallery.png")
	quit()
