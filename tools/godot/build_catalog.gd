extends SceneTree
## Saves the original catalog-style set as files:
##   res://characters/accessories/<category>/<kind>.tres  one CharacterAccessory per piece (drag into any character)
##   res://characters/bodies/<type>.tscn                  a mannequin per body type (inherits the base scene)
##   res://sets/{living_room,baseplate,party_room}.tscn   the backgrounds as scenes
##   res://previews/catalog_gallery.tscn                   browse everything on mannequins
## Existing files are kept; pass --force to overwrite.
##   godot --headless --path . --script res://tools/godot/build_catalog.gd [-- --force]

var force := false

## Default colours [main, accent] for each piece's saved file.
const COLORS := {
	"hair_spiky": ["1b1b22", "19d3c5"], "hair_slick": ["3a2414", "e8b923"], "hair_side_part": ["1a1410", "e8b923"],
	"hair_widow_peak": ["0e0b12", "e8b923"], "hair_messy_locks": ["15151a", "e8b923"], "hair_long_straight": ["d9d6d0", "e8b923"],
	"hair_bun": ["6b3a1f", "ff4f8b"], "hair_curly": ["2a1a12", "e8b923"], "hair_ponytail": ["e0b43c", "ff4f8b"],
	"hat_top": ["121212", "e8b923"], "hat_cap": ["d7263d", "ffffff"], "hat_beanie": ["1f6fd9", "ffe21f"],
	"cap_dome": ["151515", "d7263d"], "visor": ["ffffff", "d7263d"], "hat_bucket": ["3a9e5c", "f2f0ea"],
	"hat_trapper": ["1d2a52", "d7263d"], "crown_party": ["f0c030", "d7263d"], "headphones_over": ["202228", "19d3c5"],
	"glasses_square": ["2a1e16", "e8b923"], "sunglasses": ["121212", "e8b923"],
	"suit_front": ["1d2440", "8e1b2c"], "hoodie": ["33363f", "19d3c5"], "cape": ["3a1450", "b3122e"], "belt": ["5a3a22", "e8b923"],
	"bow_tie": ["d7263d", "e8b923"], "pocket_protector": ["ffffff", "e8b923"], "emblem": ["2b1838", "b3122e"],
	"zip_jacket": ["d7263d", "e8b923"], "skirt": ["ff7ab6", "ffffff"], "backpack": ["1f6fd9", "ffe21f"], "scarf": ["d7263d", "ffffff"],
	"sneakers": ["141414", "19d3c5"], "boots": ["0b0b0d", "e8b923"], "canvas_sneakers": ["34363b", "d7263d"], "gloves": ["111014", "e8b923"],
	"gold_chain": ["e8b923", "d7263d"], "watch_gold": ["e8b923", "e8b923"], "rings_gold": ["e8b923", "e8b923"],
	"chain_chunky": ["e8b923", "1fb7ff"], "headphones_neck": ["111214", "19d3c5"], "wristband": ["111214", "ff3b3b"],
	"held_sign": ["f4f4f0", "d7263d"],
	"varsity_jacket": ["7a1420", "f2f2f2"], "overalls": ["3a6fd0", "e8b923"],
}
## Mannequin per body type: neutral like the catalog viewer.
const BODIES := {"classic": 0, "rounded": 1, "mini": 2, "muscle": 3}


func _initialize() -> void:
	force = "--force" in OS.get_cmdline_user_args()
	var n := 0
	for kind in AccessoryLibrary.kinds():
		var dir := "res://characters/accessories/%s" % AccessoryLibrary.category(kind)
		DirAccess.make_dir_recursive_absolute(dir)
		var path := "%s/%s.tres" % [dir, kind]
		if _skip(path): continue
		var c: Array = COLORS.get(kind, ["34363b", "d7263d"])
		var a := CharacterAccessory.make(kind, Color(c[0]), Color(c[1]))
		ResourceSaver.save(a, path)
		n += 1
	print("accessories written: ", n)
	DirAccess.make_dir_recursive_absolute("res://characters/bodies")
	for b in BODIES: _save_body(b, BODIES[b])
	_save_set("res://sets/living_room.tscn", LivingRoomSet.new(), "LivingRoom")
	var bp := BaseplateSet.new(); bp.with_environment = true
	_save_set("res://sets/baseplate.tscn", bp, "Baseplate")
	var pr := PartyRoomSet.new(); pr.with_environment = true
	_save_set("res://sets/party_room.tscn", pr, "PartyRoom")
	_save_catalog_gallery()
	quit()


func _skip(path: String) -> bool:
	if FileAccess.file_exists(path) and not force:
		print("keep  ", path)
		return true
	return false


## Inherited scene, written as text so the skeleton stays only in the base scene.
func _save_body(id: String, t: int) -> void:
	var path := "res://characters/bodies/%s.tscn" % id
	if _skip(path): return
	var txt := '[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="%s" id="1_base"]\n\n' % CharacterFactory.BASE_SCENE
	txt += '[node name="%sBody" instance=ExtResource("1_base")]\nbody_type = %d\n' % [id.to_pascal_case(), t]
	txt += "skin_color = %s\nshirt_color = %s\npants_color = %s\nshoe_color = %s\n" % [
		var_to_str(Color("d9d6d0")), var_to_str(Color("8fa9d6")), var_to_str(Color("4d6fb0")), var_to_str(Color("3a4f80"))]
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(txt)
	f.close()
	print("wrote ", path)


func _save_set(path: String, node: Node3D, node_name: String) -> void:
	if _skip(path):
		node.free()
		return
	node.name = node_name
	var ps := PackedScene.new()
	ps.pack(node)
	print("wrote " if ResourceSaver.save(ps, path) == OK else "FAILED ", path)
	node.free()


func _save_catalog_gallery() -> void:
	var path := "res://previews/catalog_gallery.tscn"
	if _skip(path): return
	var root := Node3D.new()
	root.name = "CatalogGallery"
	root.set_script(load("res://previews/catalog_gallery.gd"))
	var bp := BaseplateSet.new()
	bp.name = "Baseplate"
	bp.with_environment = true
	root.add_child(bp); bp.owner = root
	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.fov = 40.0
	root.add_child(cam); cam.owner = root
	cam.transform = Transform3D(Basis(), Vector3(0, 5, 22)).looking_at(Vector3(0, 2.6, 0))
	var ps := PackedScene.new()
	ps.pack(root)
	print("wrote " if ResourceSaver.save(ps, path) == OK else "FAILED ", path)
	root.free()
