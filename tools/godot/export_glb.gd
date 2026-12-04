extends SceneTree
## Exports the catalog-style set as glTF binary model files (open in Blender or any engine):
##   res://exports/accessories/<category>/<kind>.glb   each piece on its own (positioned as worn on the classic body)
##   res://exports/bodies/<type>.glb                    each body type, face baked into a texture
##   res://exports/characters/<id>.glb                  the five roster characters
##   res://exports/sets/<name>.glb                      the backgrounds
## Needs a window (faces are drawn by a viewport):  godot --path . --script res://tools/godot/export_glb.gd

const OUT := "res://exports"
var count := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for i in 3: await process_frame
	# accessories
	for kind in AccessoryLibrary.kinds():
		var cat := AccessoryLibrary.category(kind)
		var c := CharacterFactory.create_character("base")
		var acc: Array[CharacterAccessory] = [load("res://characters/accessories/%s/%s.tres" % [cat, kind])]
		c.accessories = acc
		holder.add_child(c)
		await process_frame
		_export(c, "%s/accessories/%s/%s.glb" % [OUT, cat, kind], func(m): return m.has_meta("accessory"))
		c.free()
	# bodies and roster characters (faces drawn, then baked)
	var people := []
	for f in DirAccess.get_files_at("res://characters/bodies"):
		if f.ends_with(".tscn"): people.append(["bodies/" + f.get_basename(), "res://characters/bodies/" + f])
	for id in CharacterFactory.ROSTER: people.append(["characters/" + id, CharacterFactory.scene_path(id)])
	for p in people:
		var c: CharacterBase = (load(p[1]) as PackedScene).instantiate()
		c.auto_blink = false
		holder.add_child(c)
		for i in 4: await RenderingServer.frame_post_draw
		_export(c, "%s/%s.glb" % [OUT, p[0]], func(m): return true)
		c.free()
	# backgrounds
	for s in ["living_room", "baseplate", "party_room"]:
		var n: Node3D = (load("res://sets/%s.tscn" % s) as PackedScene).instantiate()
		holder.add_child(n)
		await process_frame
		_export(n, "%s/sets/%s.glb" % [OUT, s], func(m): return true)
		n.free()
	print("exported %d glb files" % count)
	quit()


## Copies the visible meshes of `src` into a clean scene (no scripts, plain materials) and writes a .glb.
func _export(src: Node3D, path: String, keep: Callable) -> void:
	var out := Node3D.new()
	out.name = path.get_file().get_basename()
	var inv := src.global_transform.affine_inverse()
	for m in src.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree() or m.mesh == null or not keep.call(m): continue
		var mi := MeshInstance3D.new()
		mi.name = m.name
		mi.mesh = m.mesh
		mi.transform = inv * m.global_transform
		mi.material_override = _plain(m.material_override)
		out.add_child(mi)
		mi.owner = out
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(out, state)
	if err == OK: err = doc.write_to_filesystem(state, ProjectSettings.globalize_path(path))
	if err == OK: count += 1
	else: push_error("export failed %s (%d)" % [path, err])
	out.free()


## glTF can't carry Godot shaders or viewport textures: shaders become their base colour,
## the face viewport becomes a baked image.
func _plain(m: Material) -> Material:
	if m is ShaderMaterial:
		var s := StandardMaterial3D.new()
		for key in ["base_color", "base"]:
			var v = m.get_shader_parameter(key)
			if v != null: s.albedo_color = v if v is Color else Color(v.x, v.y, v.z)
		s.roughness = 0.85
		return s
	if m is StandardMaterial3D and m.albedo_texture is ViewportTexture:
		var s2: StandardMaterial3D = m.duplicate()
		s2.albedo_texture = ImageTexture.create_from_image(m.albedo_texture.get_image())
		return s2
	return m
