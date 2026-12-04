extends SceneTree
## Checks the original catalog-style set: body types, every accessory file on every body type,
## makeup, backgrounds, the catalog gallery and the exported .glb files.
##   godot --headless --path . --script res://tests/test_catalog.gd      (exit 0 = all pass)

var failures: PackedStringArray = []
var passed := 0
const TYPES := {"classic": 0, "rounded": 1, "mini": 2, "muscle": 3}


func check(ok: bool, what: String) -> void:
	if ok: passed += 1
	else: failures.append(what); print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _lowest(n: Node) -> float:
	var y := INF
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if m.name == "Face": continue
		y = minf(y, (m.global_transform * m.get_aabb()).position.y)
	return y


func _run() -> void:
	# --- body types ---
	for t in TYPES:
		var c := CharacterFactory.create_character("base", {"body_type": TYPES[t]})
		root.add_child(c)
		var tbl := c.body()
		check(absf(_lowest(c)) < 0.003, "%s: stands on the floor (%.3f)" % [t, _lowest(c)])
		for n in tbl:
			check(c.part(n).position.is_equal_approx(tbl[n][1]), "%s: %s at its joint" % [t, n])
		for n in ["UpperArmL", "LowerArmL", "HandL", "UpperLegL", "LowerLegL", "FootL"]:
			var top: float = tbl[n][3].y + tbl[n][2].y * 0.5
			check(top >= -0.001 and top <= 0.2, "%s: %s pivots at the top of the limb" % [t, n])
		for chain in [["UpperArmL", "HandL"], ["UpperLegR", "FootR"]]:
			var j := c.part(chain[0]); var e := c.part(chain[1])
			var r0 := e.global_position.distance_to(j.global_position)
			j.rotation.x = -PI / 2
			check(absf(e.global_position.distance_to(j.global_position) - r0) < 1e-4, "%s: %s swings around its joint" % [t, chain[0]])
			c.reset_pose()
		var fr := c.face_rect()
		var head: Array = tbl.Head
		check(fr[0].x <= head[2].x and fr[0].y <= head[2].y and fr[1].z > head[2].z * 0.5, "%s: face fits the front of the head" % t)
		var torso_half: float = tbl.Torso[2].x * 0.5
		check(tbl.UpperArmL[1].x - tbl.UpperArmL[2].x * 0.5 > torso_half - 0.001, "%s: arms clear the torso" % t)
		var body_file: CharacterBase = (load("res://characters/bodies/%s.tscn" % t) as PackedScene).instantiate()
		check(body_file.body_type == TYPES[t], "bodies/%s.tscn uses body type %s" % [t, t])
		body_file.free()
		c.free()

	# --- every accessory file on every body type ---
	var kinds := AccessoryLibrary.kinds()
	for kind in kinds:
		var path := "res://characters/accessories/%s/%s.tres" % [AccessoryLibrary.category(kind), kind]
		check(ResourceLoader.exists(path), "file %s" % path)
		if not ResourceLoader.exists(path): continue
		var a: CharacterAccessory = load(path)
		check(a.kind == kind, "%s.tres holds kind %s" % [kind, kind])
		var expect: int = AccessoryLibrary.parts(kind).reduce(func(s, p): return s + (2 if p.mirror else 1), 0)
		for t in TYPES:
			var c := CharacterFactory.create_character("base", {"body_type": TYPES[t]})
			var list: Array[CharacterAccessory] = [a]
			c.accessories = list
			root.add_child(c)
			var pieces := c.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.get_meta("accessory", "") == kind)
			check(pieces.size() == expect, "%s on %s: %d/%d pieces" % [kind, t, pieces.size(), expect])
			var ok := true
			for m in pieces:
				var gp: Vector3 = m.global_position
				if not gp.is_finite() or gp.length() > 9.0: ok = false
			check(ok, "%s on %s: pieces sit on the body" % [kind, t])
			c.free()

	# --- a closed hat is the top layer: no hair above its line ---
	for hat in AccessoryLibrary.HAT_LINES:
		for hk in kinds:
			if AccessoryLibrary.category(hk) != "hair": continue
			var c := CharacterFactory.create_character("base")
			var two: Array[CharacterAccessory] = [CharacterAccessory.make(hk, Color.BLACK), CharacterAccessory.make(hat, Color.RED)]
			c.accessories = two
			root.add_child(c)
			var head := c.part("Head")
			var k: float = c.body().Head[2].y / AccessoryLibrary.AUTHOR_BODY.Head[0].y
			var limit: float = head.global_position.y + c.body().Head[3].y + (AccessoryLibrary.HAT_LINES[hat] - AccessoryLibrary.AUTHOR_BODY.Head[1].y) * k + 0.03
			var worst := -INF
			for m in c.find_children("*", "MeshInstance3D", true, false):
				if m.get_meta("accessory", "") == hk: worst = maxf(worst, (m.global_transform * m.get_aabb()).end.y)
			check(worst <= limit, "%s under %s: hair stays below the hat line (%.2f <= %.2f)" % [hk, hat, worst, limit])
			c.free()

	# --- makeup reaches the face ---
	var mk := CharacterFactory.create_character("base", {"freckles": true, "cheek_sticker": "star", "face_paint": Color.CYAN})
	root.add_child(mk)
	check(mk.face.o.get("freckles", false) and mk.face.o.get("sticker", "") == "star" and mk.face.o.get("paint", Color()) == Color.CYAN, "makeup options reach the face")
	mk.free()

	# --- backgrounds ---
	for s in ["living_room", "baseplate", "party_room"]:
		var n: Node3D = (load("res://sets/%s.tscn" % s) as PackedScene).instantiate()
		root.add_child(n)
		var meshes := n.find_children("*", "MeshInstance3D", true, false).size()
		check(meshes > 30, "set %s builds (%d meshes)" % [s, meshes])
		n.free()

	# --- catalog gallery ---
	var g: Node3D = (load("res://previews/catalog_gallery.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await process_frame
	var cats: PackedStringArray = g.categories()
	check(cats.size() == 9, "catalog has 9 categories (%d)" % cats.size())
	var total := 0
	for i in cats.size():
		g.show_category(i)
		check(g.shown.size() > 0, "category %s shows items" % cats[i])
		total += g.shown.size()
	check(total == kinds.size() + TYPES.size() + 6 + 7, "catalog shows every item (%d)" % total)
	g.free()

	# --- exported model files ---
	var glb := 0
	for kind in kinds:
		if FileAccess.file_exists("res://exports/accessories/%s/%s.glb" % [AccessoryLibrary.category(kind), kind]): glb += 1
	for t in TYPES: if FileAccess.file_exists("res://exports/bodies/%s.glb" % t): glb += 1
	for id in CharacterFactory.ROSTER: if FileAccess.file_exists("res://exports/characters/%s.glb" % id): glb += 1
	for s in ["living_room", "baseplate", "party_room"]: if FileAccess.file_exists("res://exports/sets/%s.glb" % s): glb += 1
	check(glb == kinds.size() + TYPES.size() + 5 + 3, "every item exported as .glb (%d)" % glb)

	print("%d checks passed, %d failed" % [passed, failures.size()])
	await process_frame
	quit(failures.size())
