extends SceneTree
## Checks the blocky character factory. Exit code 0 = every check passed.
##   godot --headless --path . --script res://tests/test_characters.gd
## Writes output/character_tests/report.md.

var failures: PackedStringArray = []
var passed := 0
var lines: PackedStringArray = []


func check(ok: bool, what: String) -> void:
	if ok: passed += 1
	else: failures.append(what); print("FAIL ", what)


func near(a: Vector3, b: Vector3, eps := 1e-4) -> bool:
	return a.distance_to(b) < eps


func _initialize() -> void:
	_run.call_deferred()


func _spawn(id: String, overrides := {}) -> CharacterBase:
	var c := CharacterFactory.create_character(id, overrides)
	root.add_child(c)
	return c


## Global AABB of every generated mesh under `n`.
func _bounds(n: Node, only_body := false) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if m.name == "Face": continue
		if only_body and m.name != "Mesh": continue
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Generated accessory pieces of `kind` under `n`.
func _acc(n: Node, kind: String) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.get_meta("accessory", "") == kind)


## Base colour of a body-part material (fabric shader or plain plastic).
func _col(m: Material) -> Color:
	return m.get_shader_parameter("base_color") if m is ShaderMaterial else m.albedo_color


func _run() -> void:
	var ref_pose := {}
	var signatures := {}
	for id in CharacterFactory.ROSTER:
		var c := _spawn(id)
		check(c != null, "%s: factory returns a CharacterBase" % id)
		if c == null: continue
		# hierarchy: every pivot exists under the right parent, every box part has exactly one BoxMesh
		for n in CharacterBase.PARTS:
			var p: Array = CharacterBase.PARTS[n]
			var j := c.part(n)
			check(j != null, "%s: part %s exists" % [id, n])
			if j == null: continue
			check(j.get_parent() == (c as Node if p[0] == "" else c.part(p[0]) as Node), "%s: %s parent is %s" % [id, n, p[0]])
			if p[2] != Vector3.ZERO:
				var meshes := j.get_children().filter(func(x): return x.name == "Mesh")
				var ok: bool = meshes.size() == 1 and meshes[0].mesh is ArrayMesh
				if ok: # tapered parts are a touch narrower than the spec width just below the rounded top edge
					var sz: Vector3 = meshes[0].mesh.get_aabb().size
					ok = absf(sz.y - p[2].y) < 0.002 and absf(sz.z - p[2].z) < 0.002 and sz.x <= p[2].x + 0.002 and sz.x >= p[2].x * 0.97
				check(ok, "%s: %s has one rounded box of the spec size" % [id, n])
				if ok: check(meshes[0].mesh.surface_get_array_len(0) > 100, "%s: %s edges are rounded (smooth mesh)" % [id, n])
			# same body for everyone
			if ref_pose.has(n): check(near(j.global_position - c.global_position, ref_pose[n]), "%s: %s at the shared joint position" % [id, n])
			else: ref_pose[n] = j.global_position - c.global_position
		# limbs pivot at the top of their box (shoulder, elbow, wrist, hip, knee, ankle)
		for n in ["UpperArmL", "LowerArmL", "HandL", "UpperLegL", "LowerLegL", "FootL", "UpperArmR", "UpperLegR"]:
			var p: Array = CharacterBase.PARTS[n]
			var top: float = p[3].y + p[2].y * 0.5
			check(top >= -0.001 and top <= 0.2, "%s: %s pivot sits at the top of the limb (%.2f)" % [id, n, top])
		# rotating a pivot swings the limb around its joint
		for chain in [["UpperArmL", "HandL"], ["LowerArmL", "HandL"], ["UpperLegL", "FootL"], ["LowerLegR", "FootR"], ["Neck", "Head"]]:
			var j := c.part(chain[0]); var end := c.part(chain[1])
			var o0 := j.global_position; var r0 := end.global_position.distance_to(o0); var z0 := end.global_position.z
			j.rotation.x = -PI / 2
			check(near(j.global_position, o0) and absf(end.global_position.distance_to(o0) - r0) < 1e-4, "%s: %s rotates around its joint" % [id, chain[0]])
			if chain[0] != "Neck": check(end.global_position.z >= z0 - 1e-4, "%s: rotation.x = -90 swings %s forward" % [id, chain[0]])
			c.reset_pose()
		check(near(c.part("HandL").global_position - c.global_position, ref_pose.HandL), "%s: reset_pose restores the rest pose" % id)
		# standing on the floor, arms clear of the torso, consistent height
		var all := _bounds(c)
		check(absf(all.position.y) < 0.002, "%s: lowest point on the floor (%.3f)" % [id, all.position.y])
		var torso_x: float = CharacterBase.PARTS.Torso[2].x * 0.5
		var arm_in: float = c.part("UpperArmL").get_node("Mesh").global_position.x - CharacterBase.PARTS.UpperArmL[2].x * 0.5
		check(arm_in > torso_x, "%s: arms clear of the torso at rest" % id)
		var body := _bounds(c, true)
		check(absf(body.end.y - 5.2) < 0.01, "%s: body height 5.2 (%.2f)" % [id, body.end.y])
		check(c.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.mesh is BoxMesh).is_empty(), "%s: no sharp-edged boxes" % id)
		# accessories built, glasses in front of the face
		var kinds: Array = []
		for a in c.accessories:
			kinds.append(a.kind)
			check(AccessoryLibrary.kinds().has(a.kind), "%s: accessory %s is in the library" % [id, a.kind])
			check(_acc(c, a.kind).size() == AccessoryLibrary.parts(a.kind).reduce(func(s, p): return s + (2 if p.mirror else 1), 0), "%s: all %s parts built" % [id, a.kind])
		for g in _acc(c, "glasses_square") + _acc(c, "sunglasses"):
			if g.position.z > 0.5: check(g.position.z > CharacterBase.FACE_POS.z, "%s: eyewear in front of the face" % id)
		# face
		check(c.face != null and c.face.expr == c.expression, "%s: face shows '%s'" % [id, c.expression])
		c.set_expression("shock")
		check(c.face.expr == "shock", "%s: set_expression reaches the face" % id)
		# rebuild is idempotent
		var count := c.find_children("*", "", true, false).size()
		c.rebuild(); await process_frame
		c.rebuild(); await process_frame
		check(c.find_children("*", "", true, false).size() == count, "%s: rebuild leaves no duplicates" % id)
		kinds.sort()
		signatures[id] = [c.skin_color, c.shirt_color, c.pants_color, kinds]
		lines.append("| %s | %s | %s | %.2f | %s |" % [id, c.expression, ", ".join(kinds) if kinds.size() > 0 else "none", all.end.y, c.find_children("*", "MeshInstance3D", true, false).size()])
		c.queue_free()
	# every character looks different
	var uniq := {}
	for id in signatures: uniq[str(signatures[id])] = true
	check(uniq.size() == CharacterFactory.ROSTER.size(), "all characters have distinct appearances")

	# modular outfit: any accessory on any character, swapped at runtime
	var n := _spawn("noob")
	var list := n.accessories.duplicate()
	list.append(CharacterAccessory.make("hat_cap", Color.RED, Color.WHITE))
	n.accessories = list
	await process_frame
	check(_acc(n, "hat_cap").size() == 3, "accessory added at runtime")
	n.accessories = []
	await process_frame
	check(n.find_children("Acc_*", "", true, false).is_empty(), "accessory removed at runtime")
	n.shirt_color = Color.RED
	await process_frame
	check(_col(n.part("Torso").get_node("Mesh").material_override) == Color.RED, "colour change rebuilds the material")
	n.queue_free()

	# factory
	var o := _spawn("nerd", {"shirt_color": Color.PURPLE, "shirt_pattern": 0})
	check(_col(o.part("Torso").get_node("Mesh").material_override) == Color.PURPLE, "factory overrides apply")
	o.queue_free()
	var b := _spawn("base")
	check(b.accessories.is_empty() and b.part("FootR") != null, "base body instantiates bare")
	b.queue_free()
	check(CharacterFactory.create_character("nobody") == null, "unknown id returns null")
	check(CharacterFactory.create_roster().size() == 5, "create_roster builds five")
	var legacy := CharacterFactory.create("mom")
	check(legacy is Rig, "legacy cast factory still works")
	legacy.free()

	# scenes: one skeleton (in the base), characters only override values
	var base_state := (load(CharacterFactory.BASE_SCENE) as PackedScene).get_state()
	check(base_state.get_node_count() == CharacterBase.PARTS.size() + 1, "base scene holds just the pivot skeleton (%d nodes)" % base_state.get_node_count())
	for id in CharacterFactory.ROSTER:
		var st := (load(CharacterFactory.scene_path(id)) as PackedScene).get_state()
		check(st.get_node_count() == 1 and st.get_node_instance(0) != null, "%s.tscn inherits the base scene" % id)

	# gallery
	var g: Node = (load("res://previews/character_gallery.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	var lights := g.find_children("*", "DirectionalLight3D", true, false)
	check(g.characters.size() == 5, "gallery shows five characters")
	check(lights.size() == 3 and lights.filter(func(l): return l.shadow_enabled).size() == 1, "gallery has key/fill/rim lights, key casts shadows")
	check(g.get_node_or_null("LivingRoom") != null and g.get_node("LivingRoom").find_children("*", "MeshInstance3D", true, false).size() > 50, "gallery stands in the living-room set")
	check(g.get_node_or_null("Camera") != null and g.get_node_or_null("WorldEnvironment") != null, "gallery has camera and environment")
	check(g.get_node("Characters/Pro").find_children("Print", "Label3D", true, false).size() == 1, "shirt print is generated")
	var cm: Material = g.get_node("Characters/Noob").part("Torso").get_node("Mesh").material_override
	check(cm is ShaderMaterial and cm.get_shader_parameter("fabric_amount") > 0.0, "clothes use the knitted fabric shader")
	g.queue_free()

	_report()
	await process_frame
	quit(failures.size())


func _report() -> void:
	DirAccess.make_dir_recursive_absolute("res://output/character_tests")
	var f := FileAccess.open("res://output/character_tests/report.md", FileAccess.WRITE)
	f.store_line("# Character factory tests\n\n%d checks passed, %d failed.\n" % [passed, failures.size()])
	f.store_line("| Character | Face | Accessories | Height | Meshes |\n|---|---|---|---|---|")
	for l in lines: f.store_line(l)
	if failures.size() > 0:
		f.store_line("\n## Failures")
		for x in failures: f.store_line("- " + x)
	f.close()
	print("%d checks passed, %d failed" % [passed, failures.size()])
