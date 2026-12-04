extends SceneTree
## Renders preview images of the character gallery (needs a window, not --headless):
##   godot --path . --script res://tools/godot/render_characters.gd -- [out_dir]
## Writes lineup_front/_34/_back.png and <id>_turnaround.png (front, 3/4, side, back).

var out_dir := "output/character_previews"
var vp: SubViewport


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(out_dir))
	_run.call_deferred()


func _shot(w: int, h: int) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() != w: img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return img


func _save(img: Image, file: String) -> void:
	img.save_png(ProjectSettings.globalize_path("res://").path_join(out_dir).path_join(file))
	print("saved ", file)


func _run() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var gallery: Node3D = (load("res://previews/character_gallery.tscn") as PackedScene).instantiate()
	vp.add_child(gallery)
	gallery._help.visible = false
	for i in 4: await RenderingServer.frame_post_draw # let the face viewports draw
	for v in [["lineup_front.png", 0.0], ["lineup_34.png", 35.0], ["lineup_back.png", 180.0]]:
		gallery.view_lineup(v[1])
		_save(await _shot(1920, 1080), v[0])
	for i in gallery.characters.size():
		var sheet := Image.create(1920, 540, false, Image.FORMAT_RGB8)
		var yaws := [0.0, 35.0, 90.0, 180.0]
		for k in yaws.size():
			gallery.characters[i].rotation_degrees.y = -yaws[k] # turn the character, so neighbours never block the view
			gallery.view_character(i)
			var img: Image = await _shot(1920, 1080)
			img = img.get_region(Rect2i(480, 0, 960, 1080)) # character is centred
			img.resize(480, 540, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(0, 0, 480, 540), Vector2i(480 * k, 0))
		gallery.characters[i].rotation.y = 0.0
		_save(sheet, "%s_turnaround.png" % CharacterFactory.ROSTER[i])
	# face close-ups
	var faces := Image.create(1920, 400, false, Image.FORMAT_RGB8)
	for i in gallery.characters.size():
		var c: CharacterBase = gallery.characters[i]
		gallery.target = c.part("Head").global_position + Vector3(0, 0.6, 0); gallery.yaw = 0.0; gallery.pitch = 0.0; gallery.distance = 2.5
		gallery._apply()
		var img: Image = await _shot(1920, 1080)
		img = img.get_region(Rect2i(560, 140, 800, 800))
		img.resize(384, 384, Image.INTERPOLATE_LANCZOS)
		faces.blit_rect(img, Rect2i(0, 0, 384, 384), Vector2i(384 * i, 8))
	_save(faces, "faces.png")
	quit()
