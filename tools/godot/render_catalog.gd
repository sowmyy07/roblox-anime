extends SceneTree
## Renders the catalog-style set (needs a window, not --headless):
##   godot --path . --script res://tools/godot/render_catalog.gd
## Writes output/catalog_previews/<category>.png and set_<name>.png.

const OUT := "output/catalog_previews"
var vp: SubViewport


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(OUT))
	_run.call_deferred()


func _save(file: String) -> void:
	for i in 3: await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(ProjectSettings.globalize_path("res://").path_join(OUT).path_join(file))
	print("saved ", file)


## One close-up tile per item (head shot for head pieces, full body otherwise), 4 per row.
func _tiles(g: Node3D, cat: String) -> void:
	var shown: Array = g.shown
	var cols := 4
	var rows := int(ceil(shown.size() / float(cols)))
	var sheet := Image.create(cols * 480, rows * 540, false, Image.FORMAT_RGB8)
	sheet.fill(Color("dfe3e8"))
	var head_shot := cat in ["hair", "hats", "eyewear", "makeup"]
	var cam: Camera3D = g.camera
	for k in shown.size():
		var c: CharacterBase = shown[k]
		c.rotation.y = deg_to_rad(-25.0)
		var target := c.part("Head").global_position + Vector3(0, 0.7, 0) if head_shot else c.global_position + Vector3(0, 2.9, 0)
		var dist := 4.2 if head_shot else 9.5
		if cat == "shoes": # feet close-up
			target = c.global_position + Vector3(0, 0.5, 0); dist = 4.0
		cam.look_at_from_position(target + Vector3(0, 0.6 if head_shot or cat == "shoes" else 1.2, dist), target)
		for i in 3: await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img = img.get_region(Rect2i(480, 0, 960, 1080))
		img.resize(480, 540, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, 480, 540), Vector2i((k % cols) * 480, (k / cols) * 540))
		c.rotation.y = 0.0
	sheet.save_png(ProjectSettings.globalize_path("res://").path_join(OUT).path_join("%s.png" % cat))
	print("saved ", cat, " tiles")


func _run() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var g: Node3D = (load("res://previews/catalog_gallery.tscn") as PackedScene).instantiate()
	vp.add_child(g)
	g._label.visible = false
	for i in 4: await RenderingServer.frame_post_draw
	var cats: PackedStringArray = g.categories()
	for i in cats.size():
		g.show_category(i)
		await _save("%s_lineup.png" % cats[i])
		await _tiles(g, cats[i])
	g.queue_free()
	await RenderingServer.frame_post_draw
	# backgrounds, each with a camera inside / in front
	for s in [["living_room", Vector3(0, 3.6, 9.0), Vector3(0, 2.4, -6)], ["party_room", Vector3(0, 3.4, 8.0), Vector3(0, 1.8, -4)],
			["baseplate", Vector3(0, 5.0, 20.0), Vector3(0, 3.0, -10)]]:
		var set_scene: Node3D = (load("res://sets/%s.tscn" % s[0]) as PackedScene).instantiate()
		vp.add_child(set_scene)
		if s[0] == "living_room": set_scene.add_child(BaseplateSet.make_environment())
		var cam := Camera3D.new()
		cam.fov = 60.0
		set_scene.add_child(cam)
		cam.look_at_from_position(s[1], s[2])
		cam.current = true
		for i in 4: await RenderingServer.frame_post_draw
		await _save("set_%s.png" % s[0])
		set_scene.queue_free()
		await RenderingServer.frame_post_draw
	quit()
