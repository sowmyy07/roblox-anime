extends SceneTree
## Scaffolds the character scenes from the designs below:
##   res://characters/base/character_base.tscn  (pivot skeleton from CharacterBase.PARTS)
##   res://characters/<id>/<id>.tscn            (inherit the base, set appearance + accessories)
##   res://previews/character_gallery.tscn       (lineup with three-point lighting)
## Existing files are kept; pass --force to overwrite (this discards edits made in the editor).
##   godot --headless --path . --script res://tools/godot/build_character_scenes.gd [-- --force]

const SPACING := 4.8
const LINEUP_Z := -5.0 # on the rug, a few units in front of the back wall

var force := false


func _designs() -> Dictionary:
	var S := CharacterBase.Sleeves
	return {
		"noob": {
			"skin_color": Color("f5cd30"), "shirt_color": Color("1e6fd9"), "sleeves": S.NONE,
			"pants_color": Color("4caf3e"), "shoe_color": Color("3d8c32"),
			"expression": "cheer", "brow_weight": 1.1,
			"accessories": [],
		},
		"pro": {
			"skin_color": Color("c68a5e"), "shirt_color": Color("2a2d35"), "sleeves": S.LONG,
			"pants_color": Color("16171b"), "shoe_color": Color("141414"),
			"expression": "dadsmirk", "brow_weight": 1.3,
			"shirt_print": "GG", "print_color": Color("19d3c5"),
			"accessories": [
				["hair_spiky", Color("1b1b22"), Color("19d3c5")],
				["hoodie", Color("33363f"), Color("19d3c5")],
				["headphones_neck", Color("111214"), Color("19d3c5")],
				["wristband", Color("111214"), Color("19d3c5")],
				["sneakers", Color("141414"), Color("19d3c5")],
			],
		},
		"rich_guy": {
			"skin_color": Color("f1c7a1"), "shirt_color": Color("1d2440"), "sleeves": S.LONG,
			"pants_color": Color("1d2440"), "shoe_color": Color("0d0d0d"),
			"expression": "grin", "brow_weight": 1.1,
			"accessories": [
				["hair_slick", Color("3a2414")],
				["hat_top", Color("121212"), Color("e8b923")],
				["sunglasses", Color("121212")],
				["suit_front", Color("1d2440"), Color("8e1b2c")],
				["gold_chain", Color("e8b923"), Color("d7263d")],
				["watch_gold", Color("e8b923")],
				["rings_gold", Color("e8b923")],
			],
		},
		"nerd": {
			"skin_color": Color("8d5b3c"), "shirt_color": Color("ff8a1f"), "sleeves": S.SHORT,
			"shirt_pattern": CharacterBase.Pattern.STRIPES, "pattern_color": Color("1fb5a8"),
			"pants_color": Color("c9b27c"), "shoe_color": Color("6b4226"),
			"expression": "smart", "brow_weight": 1.0,
			"accessories": [
				["hair_side_part", Color("1a1410")],
				["glasses_square", Color("2a1e16")],
				["bow_tie", Color("d7263d")],
				["pocket_protector", Color.WHITE],
				["belt", Color("5a3a22"), Color("e8b923")],
			],
		},
		"villain": {
			"skin_color": Color("cfc3d9"), "shirt_color": Color("2b1838"), "sleeves": S.LONG,
			"pants_color": Color("17101e"), "shoe_color": Color("0b0b0d"),
			"expression": "evil_grin", "brow_weight": 2.2,
			"accessories": [
				["hair_widow_peak", Color("0e0b12")],
				["cape", Color("3a1450"), Color("b3122e")],
				["emblem", Color("2b1838"), Color("b3122e")],
				["gloves", Color("111014")],
				["boots", Color("0b0b0d")],
			],
		},
	}


func _initialize() -> void:
	force = "--force" in OS.get_cmdline_user_args()
	for d in ["res://characters/base", "res://previews"]: DirAccess.make_dir_recursive_absolute(d)
	_save_base()
	var designs := _designs()
	for id in CharacterFactory.ROSTER: _save_character(id, designs[id])
	_save_gallery()
	quit()


func _skip(path: String) -> bool:
	if FileAccess.file_exists(path) and not force:
		print("keep  ", path)
		return true
	return false


func _save(node: Node, path: String) -> void:
	var ps := PackedScene.new()
	var err := ps.pack(node)
	if err == OK: err = ResourceSaver.save(ps, path)
	print("wrote " if err == OK else "FAILED ", path, "" if err == OK else " (%d)" % err)
	node.free()


func _save_base() -> void:
	if _skip(CharacterFactory.BASE_SCENE): return
	var root := CharacterBase.new()
	root.name = "CharacterBase"
	root.ensure_skeleton(root)
	_save(root, CharacterFactory.BASE_SCENE)


## Writes an inherited scene (instance of the base) so the skeleton stays in one place.
## PackedScene.pack() would flatten the base into every character, so the text is written directly.
func _save_character(id: String, d: Dictionary) -> void:
	var path := CharacterFactory.scene_path(id)
	if _skip(path): return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var t := "[gd_scene format=3]\n\n"
	t += '[ext_resource type="PackedScene" path="%s" id="1_base"]\n' % CharacterFactory.BASE_SCENE
	t += '[ext_resource type="Script" path="res://characters/base/character_accessory.gd" id="2_acc"]\n\n'
	var refs: PackedStringArray = []
	for i in d.accessories.size():
		var a: Array = d.accessories[i]
		t += '[sub_resource type="Resource" id="acc_%d"]\nscript = ExtResource("2_acc")\n' % i
		t += 'kind = "%s"\ncolor = %s\n' % [a[0], var_to_str(a[1])]
		if a.size() > 2: t += "accent_color = %s\n" % var_to_str(a[2])
		t += "\n"
		refs.append('SubResource("acc_%d")' % i)
	t += '[node name="%s" instance=ExtResource("1_base")]\n' % id.to_pascal_case()
	for k in d:
		if k != "accessories": t += "%s = %s\n" % [k, var_to_str(d[k])]
	t += 'accessories = Array[ExtResource("2_acc")]([%s])\n' % ", ".join(refs)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(t)
	f.close()
	print("wrote ", path)


func _save_gallery() -> void:
	var path := "res://previews/character_gallery.tscn"
	if _skip(path): return
	var root := Node3D.new()
	root.name = "CharacterGallery"
	root.set_script(load("res://previews/character_gallery.gd"))

	# The reference video's grade, pushed a little further: warm sun, strong contact shadows (SSAO),
	# bounce light (SSIL), gentle bloom, and boosted saturation/contrast for catchy toy colours.
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("2f86e6")
	sky_mat.sky_horizon_color = Color("a9dcff")
	sky_mat.ground_horizon_color = Color("a9dcff")
	sky_mat.ground_bottom_color = Color("5fa04c")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e9e4dc")
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_intensity = 2.2
	env.ssao_radius = 0.7
	env.ssil_enabled = true
	env.ssil_intensity = 0.8
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.5
	env.adjustment_contrast = 1.18
	env.adjustment_brightness = 0.97
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	_own(root, we)

	_light(root, "KeyLight", Vector3(-6, 10, 9), 1.6, Color("fff0d6"), true)
	_light(root, "FillLight", Vector3(8, 4, 8), 0.35, Color(0.9, 0.94, 1.0), false)
	_light(root, "RimLight", Vector3(2, 8, -12), 0.6, Color(1.0, 0.98, 0.94), false)

	var set_node := LivingRoomSet.new()
	set_node.name = "LivingRoom"
	_own(root, set_node)

	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.fov = 52.0
	_own(root, cam)
	cam.transform = Transform3D(Basis(), Vector3(0, 4.3, 9.4)).looking_at(Vector3(0, 2.8, LINEUP_Z))

	var chars := Node3D.new()
	chars.name = "Characters"
	_own(root, chars)
	var n := CharacterFactory.ROSTER.size()
	for i in n:
		var id: String = CharacterFactory.ROSTER[i]
		var inst := (load(CharacterFactory.scene_path(id)) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		inst.name = id.to_pascal_case()
		inst.position = Vector3((i - (n - 1) * 0.5) * SPACING, 0, LINEUP_Z)
		_own(chars, inst, root)
		var label := Label3D.new()
		label.name = "Label"
		label.text = id.replace("_", " ").to_upper()
		label.font_size = 56
		label.outline_size = 14
		label.modulate = Color("3a3f4a")
		label.outline_modulate = Color(1, 1, 1, 0.9)
		label.pixel_size = 0.006
		label.position = Vector3(inst.position.x, 6.9, LINEUP_Z)
		_own(chars, label, root)
	_save(root, path)


func _light(root: Node, light_name: String, from: Vector3, energy: float, col: Color, shadow: bool) -> void:
	var l := DirectionalLight3D.new()
	l.name = light_name
	l.light_energy = energy
	l.light_color = col
	l.shadow_enabled = shadow
	if shadow:
		l.shadow_blur = 2.0
		l.shadow_opacity = 0.75
		l.light_angular_distance = 1.5 # soft penumbra
		l.directional_shadow_max_distance = 60.0
	_own(root, l)
	l.transform = Transform3D(Basis(), from).looking_at(Vector3.ZERO)


func _own(parent: Node, n: Node, owner_node: Node = null) -> void:
	parent.add_child(n)
	n.owner = owner_node if owner_node else (parent if parent.owner == null else parent.owner)
