@tool
class_name World
# Sets and props (copied from the why-godot prototype; paths point at res://sets/). Every room is built from boxes so the sun really shines through the window holes.

static func floor_mat(base: String, pw := 0.5, pl := 2.6, rough := 0.25, tiles := false, vary := 0.14) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sets/floor.gdshader")
	m.set_shader_parameter("base", Color(base)); m.set_shader_parameter("plank_w", pw); m.set_shader_parameter("plank_l", pl)
	m.set_shader_parameter("rough", rough); m.set_shader_parameter("tiles", 1.0 if tiles else 0.0); m.set_shader_parameter("vary", vary)
	return m

static func _seg(wg: Node3D, x0: float, x1: float, y0: float, y1: float, m: Material, thick: float, zc: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001: return
	K.box(wg, Vector3(x1 - x0, y1 - y0, thick), Vector3((x0 + x1) / 2, (y0 + y1) / 2, zc), m)

static func wall_boxes(wg: Node3D, length: float, h: float, holes: Array, m: Material, thick: float, zc: float) -> void:
	var hs := holes.duplicate()
	hs.sort_custom(func(a, b): return a.u < b.u)
	var x := -length / 2
	for q in hs:
		if q.y >= h: continue
		var x0: float = q.u - q.w / 2.0; var x1: float = q.u + q.w / 2.0
		_seg(wg, x, x0, 0, h, m, thick, zc); _seg(wg, x0, x1, 0, q.y, m, thick, zc); _seg(wg, x0, x1, min(h, q.y + q.h), h, m, thick, zc)
		x = x1
	_seg(wg, x, length / 2, 0, h, m, thick, zc)

static func window(wg: Node3D, q: Dictionary, white: Material) -> void:
	var w: float = q.w; var h: float = q.h; var t := 0.12
	var g := Node3D.new(); g.position = Vector3(q.u, q.y, -0.1); wg.add_child(g)
	K.box(g, Vector3(w + t * 2, t, 0.3), Vector3(0, -t / 2, 0), white); K.box(g, Vector3(w + t * 2, t, 0.3), Vector3(0, h + t / 2, 0), white)
	K.box(g, Vector3(t, h + t * 2, 0.3), Vector3(-w / 2 - t / 2, h / 2, 0), white); K.box(g, Vector3(t, h + t * 2, 0.3), Vector3(w / 2 + t / 2, h / 2, 0), white)
	if not q.get("open", false):
		K.box(g, Vector3(0.07, h, 0.08), Vector3(0, h / 2, 0), white); K.box(g, Vector3(w, 0.07, 0.08), Vector3(0, h * 0.55, 0), white)
	K.box(g, Vector3(w + 0.4, 0.08, 0.36), Vector3(0, -0.1, 0.16), white)

static func room(root: Node3D, o: Dictionary) -> Dictionary:
	var g := Node3D.new(); g.position = Vector3(o.x, 0, 0); root.add_child(g)
	var w: float = o.w; var d: float = o.d; var h: float = o.h
	var white := K.mat("#f2f0ea", 0.6)
	var wm := ShaderMaterial.new(); wm.shader = load("res://sets/wall.gdshader"); wm.set_shader_parameter("base", Color(o.wall)); wm.set_shader_parameter("h", h)
	K.box(g, Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, -0.1, 0), o.floor)
	K.box(g, Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, h + 0.1, 0), K.mat(o.get("ceil", "#f3e7cc"), 0.95, {"emit": o.get("ceil", "#f3e7cc"), "e": 0.42}))
	var walls := {}
	var defs := {"back": [0.0, -d / 2, 0.0, w], "front": [0.0, d / 2, PI, w], "left": [-w / 2, 0.0, PI / 2, d], "right": [w / 2, 0.0, -PI / 2, d]}
	for k in defs:
		var df: Array = defs[k]
		var wg := Node3D.new(); wg.position = Vector3(df[0], 0, df[1]); wg.rotation.y = df[2]; g.add_child(wg); walls[k] = wg
		var holes: Array = o.get("windows", []).filter(func(q): return q.wall == k)
		wall_boxes(wg, df[3] + 0.4, h, holes, wm, 0.2, -0.1)
		if o.has("stripe"): wall_boxes(wg, df[3], o.stripe_h, holes, K.mat(o.stripe, 0.95), 0.012, 0.006)
		K.box(wg, Vector3(df[3], 0.16, 0.05), Vector3(0, 0.08, 0.025), white)
		K.box(wg, Vector3(df[3], 0.16, 0.12), Vector3(0, h - 0.08, 0.06), white)
		for q in holes: window(wg, q, white)
	var lamp := OmniLight3D.new(); lamp.position = Vector3(0, h - 0.7, 0.5); lamp.omni_range = 16.0; lamp.light_energy = o.get("lamp", 2.2)
	lamp.light_color = Color("#fff1dc"); lamp.shadow_enabled = true; lamp.omni_attenuation = 0.7; lamp.shadow_blur = 2.5; g.add_child(lamp)
	var fill := OmniLight3D.new(); fill.position = Vector3(0, 2.2, d / 2 - 1.0); fill.omni_range = 14.0; fill.light_energy = o.get("fill", 0.7); fill.omni_attenuation = 0.6
	fill.light_color = Color("#ffe9cf"); g.add_child(fill)
	K.cyl(g, 0.5, 0.5, 0.06, Vector3(0, h - 0.03, 0.5), K.mat("#ffffff", 0.5, {"emit": "#fff6e0", "e": 0.7}))
	return {"g": g, "walls": walls}

static func door(wg: Node3D, u: float, col: String) -> void:
	var g := Node3D.new(); g.position = Vector3(u, 0, 0); wg.add_child(g)
	var white := K.mat("#f2f0ea", 0.6); var dm := K.mat(col, 0.5); var dk := K.mat(Color(col).darkened(0.18), 0.5)
	K.box(g, Vector3(1.75, 2.95, 0.1), Vector3(0, 1.47, 0.05), white); K.box(g, Vector3(1.45, 2.75, 0.1), Vector3(0, 1.38, 0.09), dm)
	K.box(g, Vector3(1.0, 0.9, 0.04), Vector3(0, 2.15, 0.14), dk); K.box(g, Vector3(1.0, 1.0, 0.04), Vector3(0, 0.85, 0.14), dk)
	K.ball(g, 0.07, Vector3(0.55, 1.35, 0.2), K.mat("#e6b93c", 0.3, {"metal": 0.8}))

static func clock(parent: Node3D, pos: Vector3, rim: String) -> void:
	var g := Node3D.new(); g.position = pos; parent.add_child(g)
	K.cyl(g, 0.42, 0.42, 0.08, Vector3.ZERO, K.mat(rim, 0.4), Vector3(PI / 2, 0, 0), 40)
	K.cyl(g, 0.36, 0.36, 0.02, Vector3(0, 0, 0.04), K.mat("#ffffff", 0.5), Vector3(PI / 2, 0, 0), 40)
	var ink := K.mat("#222222")
	for i in 12:
		var a := i / 12.0 * TAU
		K.box(g, Vector3(0.015, 0.06 if i % 3 == 0 else 0.035, 0.01), Vector3(sin(a) * 0.3, cos(a) * 0.3, 0.055), ink, Vector3(0, 0, -a))
	K.box(g, Vector3(0.03, 0.2, 0.01), Vector3(0.05, 0.07, 0.06), ink, Vector3(0, 0, -0.6)); K.box(g, Vector3(0.02, 0.3, 0.01), Vector3(-0.09, 0.1, 0.065), ink, Vector3(0, 0, 0.75))
	K.cyl(g, 0.025, 0.025, 0.03, Vector3(0, 0, 0.07), K.mat("#cc2222"), Vector3(PI / 2, 0, 0), 12)

static func poster(wg: Node3D, u: float, y: float, w: float, h: float, bg: String, lines: Array) -> Node3D:
	var g := Node3D.new(); g.position = Vector3(u, y, 0.02); wg.add_child(g)
	K.box(g, Vector3(w, h, 0.03), Vector3.ZERO, K.mat(bg, 0.8))
	for l in lines: K.label(g, l[0], Vector3(l[4] if l.size() > 4 else 0.0, l[1], 0.02), 0.004, l[2], l[3], l[5] if l.size() > 5 else ["Arial Black"])
	return g

static func table(parent: Node3D, x: float, z: float, w: float, d: float, h: float, m: Material, leg: Material = null) -> Node3D:
	var g := Node3D.new(); g.position = Vector3(x, 0, z); parent.add_child(g)
	K.box(g, Vector3(w, 0.1, d), Vector3(0, h - 0.05, 0), m)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]: K.box(g, Vector3(0.1, h - 0.1, 0.1), Vector3(sx * (w / 2 - 0.12), (h - 0.1) / 2, sz * (d / 2 - 0.12)), leg if leg else m)
	return g

static func chair(parent: Node3D, x: float, z: float, rot: float, m: Material, leg: Material = null, seat := 0.62) -> void:
	var g := Node3D.new(); g.position = Vector3(x, 0, z); g.rotation.y = rot; parent.add_child(g)
	K.box(g, Vector3(0.85, 0.08, 0.8), Vector3(0, seat, 0), m); K.box(g, Vector3(0.85, 0.75, 0.08), Vector3(0, seat + 0.42, -0.38), m)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]: K.box(g, Vector3(0.07, seat, 0.07), Vector3(sx * 0.36, seat / 2, sz * 0.34), leg if leg else m)

static func tree(root: Node3D, x: float, z: float, sc := 1.0) -> void:
	var g := Node3D.new(); g.position = Vector3(x, -0.05, z); g.scale = Vector3.ONE * sc; root.add_child(g)
	K.box(g, Vector3(0.5, 3.0, 0.5), Vector3(0, 1.5, 0), K.mat("#3d2a1c", 0.95))
	var lf := K.mat("#2f9a35", 0.95); var lf2 := K.mat("#3db845", 0.95)
	K.ball(g, 1.9, Vector3(0, 4.0, 0), lf, Vector3(1, 0.75, 1), 7); K.ball(g, 1.3, Vector3(0.8, 5.0, 0.3), lf2, Vector3(1, 0.8, 1), 6); K.ball(g, 1.2, Vector3(-0.9, 4.6, -0.4), lf2, Vector3(1, 0.8, 1), 6)

static func house(root: Node3D, x: float, z: float, rot := 0.0, body := "#efe7d6") -> void:
	var g := Node3D.new(); g.position = Vector3(x, -0.05, z); g.rotation.y = rot; root.add_child(g)
	K.box(g, Vector3(9, 4.4, 7), Vector3(0, 2.2, 0), K.mat(body, 0.95))
	K.prism(g, Vector3(10.2, 2.8, 8.0), Vector3(0, 5.8, 0), K.mat("#b3261e", 0.9))
	K.box(g, Vector3(1.5, 2.7, 0.1), Vector3(0, 1.35, 3.52), K.mat("#7a1f1a", 0.6))
	var win := K.mat("#ffe36b", 0.5, {"emit": "#ffd84a", "e": 0.6})
	for wx in [-2.9, 2.9]:
		K.box(g, Vector3(1.6, 1.5, 0.1), Vector3(wx, 2.4, 3.52), win); K.box(g, Vector3(1.8, 0.1, 0.16), Vector3(wx, 2.4, 3.54), K.mat("#ffffff")); K.box(g, Vector3(0.1, 1.7, 0.16), Vector3(wx, 2.4, 3.54), K.mat("#ffffff"))
	K.box(g, Vector3(2.4, 0.06, 6.0), Vector3(0, 0.03, 6.5), K.mat("#c9c5bb", 0.95))

static func make_sign(text: String, w := 1.6, h := 0.95, back := "") -> Node3D:
	var g := Node3D.new()
	var bm := K.mat("#a06a38", 0.9)
	K.box(g, Vector3(w, h, 0.07), Vector3(0, 0.75 + h / 2, 0), bm); K.box(g, Vector3(0.09, 1.15, 0.06), Vector3(0, 0.2, -0.02), K.mat("#6e3f1f", 0.8))
	var f := ["Marker Felt", "Chalkboard SE", "Comic Sans MS"]
	var l := K.label(g, text, Vector3(0, 0.75 + h / 2, 0.04), 0.0042, 100, "#22130a", f, Vector3(0, 0, -0.04))
	l.width = w / 0.0042 * 0.92; l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.line_spacing = -18
	g.set_meta("label", l)
	if back != "":
		var l2 := K.label(g, back, Vector3(0, 0.75 + h / 2, -0.04), 0.0042, 84, "#22130a", f, Vector3(0, PI, 0.04))
		l2.width = w / 0.0042 * 0.92; l2.autowrap_mode = TextServer.AUTOWRAP_WORD; l2.line_spacing = -18
	return g

static func make_dog(root: Node3D) -> Dictionary:
	var r := Node3D.new(); root.add_child(r)
	var fur := K.mat("#c98642", 0.85); var dark := K.mat("#7a4a22", 0.85); var light := K.mat("#f1d9b5", 0.85)
	var body := Node3D.new(); r.add_child(body)
	K.box(body, Vector3(0.55, 0.5, 1.0), Vector3(0, 0.62, 0), fur); K.box(body, Vector3(0.4, 0.06, 0.7), Vector3(0, 0.36, 0.05), light)
	var legs := []
	for q in [[-0.17, 0.3], [0.17, 0.3], [-0.17, -0.3], [0.17, -0.3]]:
		var p := Node3D.new(); p.position = Vector3(q[0], 0.45, q[1]); body.add_child(p)
		K.box(p, Vector3(0.17, 0.45, 0.17), Vector3(0, -0.22, 0), fur); K.box(p, Vector3(0.19, 0.08, 0.22), Vector3(0, -0.42, 0.02), light); legs.append(p)
	var tail := Node3D.new(); tail.position = Vector3(0, 0.8, -0.5); body.add_child(tail)
	K.box(tail, Vector3(0.09, 0.09, 0.42), Vector3(0, 0.12, -0.18), fur, Vector3(0.7, 0, 0))
	K.box(body, Vector3(0.46, 0.08, 0.32), Vector3(0, 0.86, 0.36), K.mat("#e03b3b", 0.6)); K.ball(body, 0.05, Vector3(0, 0.8, 0.53), K.mat("#f2c230", 0.3, {"metal": 0.6}))
	var head := Node3D.new(); head.rotation_order = EULER_ORDER_XYZ; head.position = Vector3(0, 0.95, 0.45); body.add_child(head)
	K.box(head, Vector3(0.52, 0.48, 0.48), Vector3(0, 0.15, 0.05), fur); K.box(head, Vector3(0.3, 0.16, 0.26), Vector3(0, 0.06, 0.38), light)
	var jaw := Node3D.new(); jaw.position = Vector3(0, 0, 0.25); head.add_child(jaw)
	K.box(jaw, Vector3(0.26, 0.08, 0.24), Vector3(0, -0.03, 0.12), light); K.box(jaw, Vector3(0.12, 0.03, 0.12), Vector3(0, 0.015, 0.12), K.mat("#d6455a"))
	K.box(head, Vector3(0.12, 0.08, 0.06), Vector3(0, 0.13, 0.52), K.mat("#111111", 0.3))
	var ears := []
	for sd in [-1.0, 1.0]:
		var e := Node3D.new(); e.position = Vector3(sd * 0.27, 0.36, 0.05); head.add_child(e); K.box(e, Vector3(0.1, 0.34, 0.24), Vector3(0, -0.15, 0), dark); ears.append(e)
		K.ball(head, 0.065, Vector3(sd * 0.12, 0.25, 0.29), K.mat("#ffffff", 0.3)); K.ball(head, 0.038, Vector3(sd * 0.12, 0.25, 0.345), K.mat("#111111", 0.2))
	return {"root": r, "body": body, "legs": legs, "tail": tail, "head": head, "jaw": jaw, "ears": ears}

# ------------------------------------------------------------------ sets
static func build(root: Node3D) -> Dictionary:
	var W := {}
	K.box(root, Vector3(700, 0.2, 700), Vector3(0, -0.15, 0), K.mat("#4fae3a", 1.0))
	var white := K.mat("#f2f0ea", 0.6)
	var dwood := floor_mat("#5e2412", 0.35, 3.0, 0.3)

	# ---------- living room (x = 0) ----------
	var liv := room(root, {"x": 0.0, "w": 12.0, "d": 10.0, "h": 4.8, "wall": "#a4c9ea", "floor": floor_mat("#7a3214", 0.5, 2.6, 0.2, false, 0.2),
		"windows": [{"wall": "back", "u": -2.3, "y": 1.1, "w": 2.5, "h": 1.9}, {"wall": "back", "u": 4.6, "y": 1.6, "w": 1.6, "h": 1.4}]})
	var g: Node3D = liv.g
	K.box(g, Vector3(5.4, 0.02, 3.8), Vector3(0.2, 0.01, 0.6), Rig.cloth("#8a5a0c", 60.0, 0.3)); K.box(g, Vector3(5.1, 0.03, 3.5), Vector3(0.2, 0.015, 0.6), Rig.cloth("#dba516", 70.0, 0.34))
	door(liv.walls.left, -1.6, "#d3140f")
	clock(liv.walls.back, Vector3(1.0, 3.55, 0.05), "#24406e")
	var sofa := Node3D.new(); sofa.position = Vector3(2.4, 0, -4.3); g.add_child(sofa); var sm := K.mat("#1d2a52", 0.95); var sm2 := K.mat("#26366a", 0.95)
	K.box(sofa, Vector3(3.3, 0.5, 1.1), Vector3(0, 0.3, 0), sm); K.box(sofa, Vector3(3.3, 1.1, 0.35), Vector3(0, 0.85, -0.42), sm)
	for sx in [-1.66, 1.66]: K.box(sofa, Vector3(0.38, 0.85, 1.15), Vector3(sx, 0.48, 0), sm)
	for sx in [-0.74, 0.74]: K.box(sofa, Vector3(1.45, 0.2, 0.95), Vector3(sx, 0.63, 0.05), sm2)
	table(g, 2.6, -2.4, 2.0, 1.0, 0.6, dwood); K.box(g, Vector3(0.5, 0.05, 0.35), Vector3(3.0, 0.63, -2.3), K.mat("#3d8fd6"))
	K.box(g, Vector3(0.7, 0.75, 2.6), Vector3(5.6, 0.375, 1.4), dwood); K.box(g, Vector3(0.12, 1.2, 2.1), Vector3(5.7, 1.4, 1.4), K.mat("#0d0d0f", 0.2))
	K.cyl(g, 0.32, 0.24, 0.6, Vector3(-5.3, 0.3, -4.3), K.mat("#b85a32", 0.8))
	for i in 9: K.box(g, Vector3(0.16, 1.3, 0.04), Vector3(-5.3 + sin(i * 2.1) * 0.25, 1.15, -4.3 + cos(i * 1.7) * 0.25), K.mat("#2f8a3a", 0.8), Vector3(sin(i * 2.1) * 0.5, i * 0.7, cos(i * 1.7) * 0.5))
	# green notice board in Dad's corner (right wall)
	var rw: Node3D = liv.walls.right
	K.box(rw, Vector3(1.9, 1.2, 0.06), Vector3(-2.0, 2.3, 0.03), K.mat("#1c1c1c")); K.box(rw, Vector3(1.7, 1.0, 0.03), Vector3(-2.0, 2.3, 0.06), K.mat("#2fbf3a", 0.9)); K.box(rw, Vector3(0.3, 0.3, 0.02), Vector3(-1.6, 2.5, 0.08), K.mat("#f2d13a"))
	# bookshelf on left wall
	var sh := Node3D.new(); sh.position = Vector3(2.6, 0, 0.27); liv.walls.left.add_child(sh)
	K.box(sh, Vector3(2.0, 2.6, 0.04), Vector3(0, 1.3, -0.23), dwood); K.box(sh, Vector3(2.0, 0.08, 0.5), Vector3(0, 2.6, 0), dwood)
	for sx in [-0.96, 0.96]: K.box(sh, Vector3(0.08, 2.6, 0.5), Vector3(sx, 1.3, 0), dwood)
	var cols := ["#c0392b", "#2e86de", "#27ae60", "#f1c40f", "#8e44ad", "#e67e22", "#16a085", "#ecf0f1"]
	var rng := RandomNumberGenerator.new(); rng.seed = 21
	for srow in 4:
		var y := 0.08 + srow * 0.64; K.box(sh, Vector3(1.9, 0.06, 0.48), Vector3(0, y, 0), dwood)
		var x := -0.88
		while x < 0.78:
			var bw := 0.07 + rng.randf() * 0.08; var bh := 0.32 + rng.randf() * 0.2
			K.box(sh, Vector3(bw, bh, 0.34), Vector3(x + bw / 2, y + 0.03 + bh / 2, 0.02), K.mat(cols[rng.randi() % 8], 0.8)); x += bw + 0.012
	K.box(liv.walls.right, Vector3(1.5, 1.1, 0.05), Vector3(2.6, 2.8, 0.03), K.mat("#2b1d14")); K.box(liv.walls.right, Vector3(1.3, 0.9, 0.03), Vector3(2.6, 2.8, 0.05), K.mat("#f1e0bf"))
	for q in [[-3.0, -13.0, 1.0], [1.5, -16.0, 1.2], [6.5, -12.0, 0.9], [-9.0, -15.0, 1.1]]: tree(root, q[0], q[1], q[2])
	house(root, -6.0, -26.0, 0.0, "#d9e3ee")
	W.liv = liv

	# ---------- classroom (x = 40) ----------
	var cx := 40.0
	var cls := room(root, {"x": cx, "w": 12.0, "d": 12.0, "h": 4.6, "wall": "#f1ecdc", "ceil": "#f4efe2", "stripe": "#1b8a44", "stripe_h": 1.15, "floor": floor_mat("#c79c5c", 0.7, 3.2, 0.3, false, 0.1), "lamp": 2.6,
		"windows": [{"wall": "left", "u": 1.0, "y": 1.25, "w": 2.3, "h": 2.0, "open": true}, {"wall": "right", "u": 2.0, "y": 1.25, "w": 2.3, "h": 2.0}]})
	g = cls.g
	var bw2: Node3D = cls.walls.back
	K.box(bw2, Vector3(5.7, 2.7, 0.08), Vector3(0, 2.45, 0.04), K.mat("#b3261e", 0.7)); K.box(bw2, Vector3(5.4, 2.4, 0.04), Vector3(0, 2.45, 0.08), K.mat("#17502c", 0.95))
	var chalk := ["Chalkboard SE", "Marker Felt"]
	W.board_q = K.label(bw2, "2 + 2 = ?", Vector3(-0.8, 3.05, 0.105), 0.006, 150, "#f4e65a", chalk)
	K.label(bw2, "Easy Math!", Vector3(-1.3, 2.2, 0.105), 0.005, 90, "#ffffff", chalk); K.label(bw2, "- Ms. Ray", Vector3(-0.9, 1.72, 0.105), 0.004, 80, "#ffffff", chalk); K.label(bw2, "Room 12", Vector3(1.9, 1.6, 0.105), 0.004, 70, "#ffffff", chalk)
	W.board_tally = K.label(bw2, "", Vector3(0.9, 2.5, 0.106), 0.005, 80, "#ffffff", chalk)
	W.board_tally.width = 500; W.board_tally.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	K.box(bw2, Vector3(5.4, 0.06, 0.18), Vector3(0, 1.2, 0.14), K.mat("#b3261e", 0.7))
	poster(cls.walls.front, 2.6, 2.7, 1.9, 1.1, "#ffffff", [["ASK", 0.22, 110, "#1b3f9a"], ["QUESTIONS!", -0.2, 80, "#1b3f9a"]])
	poster(cls.walls.right, -3.2, 2.7, 1.5, 1.3, "#ffffff", [["MATH", 0.25, 100, "#c62828"], ["IS FUN", -0.2, 100, "#c62828"]])
	door(cls.walls.right, 4.4, "#6a1028")
	var lw := floor_mat("#d6b176", 1.5, 3.0, 0.4, false, 0.05); var metal := K.mat("#9aa3ab", 0.35, {"metal": 0.6})
	table(g, -2.9, -3.6, 2.4, 1.1, 1.1, dwood); K.ball(g, 0.12, Vector3(-3.5, 1.22, -3.5), K.mat("#d62a2a", 0.3))
	W.desks = []
	for x in [-2.6, 0.0, 2.6]:
		for z in [-1.2, 0.9, 3.0]:
			table(g, x, z, 1.4, 0.85, 1.0, lw, metal); chair(g, x, z + 0.7, PI, K.mat("#b98a52", 0.7), metal, 0.62)
			K.box(g, Vector3(0.5, 0.012, 0.36), Vector3(x - 0.15, 1.007, z + 0.03), K.mat("#ffffff", 0.9)); W.desks.append([x, z])
	for z in [-2.5, 2.5]: K.box(g, Vector3(1.6, 0.06, 0.2), Vector3(0, 4.56, z), K.mat("#ffffff", 0.5, {"emit": "#ffffff", "e": 1.6}))
	for q in [[cx - 12.0, -3.0, 1.0], [cx - 14.0, 5.0, 1.2], [cx + 13.0, 4.0, 1.0]]: tree(root, q[0], q[1], q[2])
	house(root, cx - 22.0, 0.0, PI / 2, "#efe7d6")
	W.cls = cls

	# ---------- kitchen (x = 80) ----------
	var kx := 80.0
	var kit := room(root, {"x": kx, "w": 11.0, "d": 10.0, "h": 4.6, "wall": "#cbe6d6", "floor": floor_mat("#ece6d8", 0.8, 0.8, 0.22, true), "lamp": 2.4,
		"windows": [{"wall": "back", "u": 2.4, "y": 1.5, "w": 2.1, "h": 1.5}]})
	g = kit.g
	var cherry := floor_mat("#5a1410", 0.4, 3.0, 0.25)
	table(g, 0, -1.2, 3.6, 2.0, 1.05, cherry)
	W.seats = {"far": [0.0, -2.45, 0.0], "left": [-2.15, -1.2, PI / 2], "right": [2.15, -1.2, -PI / 2], "near": [0.2, 0.05, PI]}
	for k in W.seats: chair(g, W.seats[k][0], W.seats[k][1], W.seats[k][2], cherry, cherry, 0.66)
	for q in [[0.0, -1.85], [-1.35, -1.2], [1.35, -1.2], [0.2, -0.55]]:
		K.cyl(g, 0.3, 0.22, 0.04, Vector3(q[0], 1.07, q[1]), K.mat("#fbfbfb", 0.25), Vector3.ZERO, 32)
	K.cyl(g, 0.42, 0.42, 0.04, Vector3(-0.25, 1.08, -1.15), K.mat("#e9b23c", 0.7), Vector3.ZERO, 32)
	for i in 7: K.cyl(g, 0.06, 0.06, 0.02, Vector3(-0.25 + cos(i * 0.9) * 0.24 * (1 + i % 2) * 0.6, 1.105, -1.15 + sin(i * 0.9) * 0.24 * (1 + i % 2) * 0.6), K.mat("#b8321f"), Vector3.ZERO, 12)
	var fr: Node3D = kit.walls.back
	K.box(fr, Vector3(1.4, 3.1, 1.0), Vector3(-3.9, 1.55, 0.55), K.mat("#f4f4f4", 0.3))
	K.box(fr, Vector3(0.06, 0.8, 0.06), Vector3(-3.4, 2.4, 1.08), metal); K.box(fr, Vector3(0.06, 1.0, 0.06), Vector3(-3.4, 1.0, 1.08), metal)
	K.box(fr, Vector3(3.2, 1.05, 0.9), Vector3(-1.0, 0.53, 0.45), K.mat("#234f9c", 0.6)); K.box(fr, Vector3(3.3, 0.08, 0.95), Vector3(-1.0, 1.09, 0.45), K.mat("#eeeeee", 0.25))
	K.box(fr, Vector3(3.2, 1.0, 0.5), Vector3(-1.0, 3.2, 0.25), K.mat("#234f9c", 0.6))
	clock(fr, Vector3(4.4, 3.4, 0.05), "#c62f2f")
	K.cyl(g, 0.15, 0.5, 0.4, Vector3(0, 3.75, -1.2), K.mat("#2d5d4a", 0.5)); K.ball(g, 0.1, Vector3(0, 3.6, -1.2), K.mat("#ffffff", 0.5, {"emit": "#ffe3a8", "e": 3.0}))
	poster(kit.walls.left, 1.0, 2.6, 1.6, 0.9, "#f4c84a", [["HOME", 0.22, 70, "#7a2a1a"], ["SWEET HOME", -0.18, 56, "#7a2a1a"]])
	for q in [[kx + 3.0, -12.0, 1.0], [kx - 4.0, -15.0, 1.1]]: tree(root, q[0], q[1], q[2])
	house(root, kx + 10.0, -24.0, 0.0, "#f2d8c2")
	W.kit = kit

	# ---------- yard (x = -60) ----------
	house(root, -60.0, -9.0, 0.0, "#efe7d6")
	for q in [[-68.0, -6.0, 1.2], [-53.0, -4.0, 1.0], [-49.0, -12.0, 1.3], [-72.0, 2.0, 1.0], [-56.0, -20.0, 1.2], [-45.0, 3.0, 0.9]]: tree(root, q[0], q[1], q[2])
	K.box(root, Vector3(60, 0.06, 2.2), Vector3(-60, -0.03, 3.4), K.mat("#bdb9ae", 0.95))
	return W
