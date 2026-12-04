class_name Rig
extends Node3D
# Roblox R6-style avatar: torso 2x2x1 studs, arms/legs 1x2x1, rounded cylinder head (1 stud = 0.5 units).
# The character faces +Z. Pose it every frame with place()/arm()/expr().

var s := 1.0
var o := {}
var body: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var head: Node3D
var face: FaceCanvas
var face_vp: SubViewport
var face_mat: StandardMaterial3D
var sh_y := 1.95
var arm_x := 0.75
var arm_len := 0.92
var arm_rest := 0.02
var hip_y := 1.0
var leg_half := 0.24
var seed_ := 0.0
var default_expr := "neutral"
var now := 0.0
var last_expr := ""
var t_expr := -9.0
static var bouncy := true   # set false to switch off hops, squash-and-stretch and the head pop

static func cloth(col, scale := 46.0, amt := 0.22, smooth := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://characters/cloth.gdshader")
	m.set_shader_parameter("base", col if col is Color else Color(col)); m.set_shader_parameter("scale", scale)
	m.set_shader_parameter("amt", amt); m.set_shader_parameter("smooth_mix", smooth)
	return m

func _fabric(col, kind: String) -> Material:
	match kind:
		"knit": return cloth(col, 46.0, 0.24)
		"mottled": return cloth(col, 9.0, 0.45, 1.0)
		"soft": return cloth(col, 30.0, 0.08, 1.0)
	return K.mat(col, 0.85)

func setup(p: Dictionary) -> void:
	o = p; s = p.get("scale", 1.0); scale = Vector3.ONE * s; seed_ = float(hash(name) % 100) * 0.1
	default_expr = p.get("expr", "neutral")
	var skin := K.mat(p.skin, 0.7)
	var shirt := _fabric(p.get("shirt", "#888888"), p.get("shirt_kind", "")); var pants := _fabric(p.get("pants", "#444444"), p.get("pants_kind", ""))
	body = Node3D.new(); body.name = "Body"; add_child(body)
	if p.get("kitb", false): _kitb_body(p)
	elif p.has("kit"): _kit_body(p)
	elif p.get("muscle", false): _muscle_body(p, skin, shirt, pants)
	else: _block_body(p, skin, shirt, pants)
	_head(p, skin)
	_hair(p.get("hair", ""), p.get("hair_col", "#111111"), p.get("hair_col2", p.get("hair_col", "#111111")))
	if p.has("wig"): _wig(p.wig)
	expr(default_expr)

static func _tex(path: String) -> ImageTexture:
	return ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(path)))

# Body cut from the imported figure: torso, two arms, two legs, repainted per character.
func _kit_body(p: Dictionary) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/kit/kit.json"))
	var inst: Node = load("res://assets/characters/kit/body_kit.glb").instantiate()
	var m := StandardMaterial3D.new(); m.albedo_texture = _tex("res://assets/characters/kit/tex_%s.png" % p.kit); m.roughness = 0.8; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bulk: float = p.get("bulk", 1.0); var arm_bulk: float = p.get("arm_bulk", 1.0)
	var got := {}
	for nm in ["torso", "arm_l", "arm_r", "leg_l", "leg_r"]:
		var n: Node3D = inst.find_child(nm, true, false)
		n.get_parent().remove_child(n); n.owner = null; body.add_child(n); n.rotation_order = EULER_ORDER_XYZ
		if n is MeshInstance3D: n.material_override = m
		for c in n.get_children():
			if c is MeshInstance3D: c.material_override = m
		got[nm] = n
	inst.queue_free()
	got.torso.scale = Vector3(bulk, 1.0, 1.0 + (bulk - 1.0) * 0.6)
	for nm in ["arm_l", "arm_r"]:
		got[nm].position.x *= bulk; got[nm].scale = Vector3(arm_bulk, 1.0 + (arm_bulk - 1.0) * 0.25, arm_bulk)
	for nm in ["leg_l", "leg_r"]: got[nm].scale = Vector3(1.0 + (bulk - 1.0) * 0.6, 1.0, 1.0 + (bulk - 1.0) * 0.6)
	legs.assign([got.leg_l, got.leg_r]); arms.assign([got.arm_l, got.arm_r])
	sh_y = info.sh_y; arm_x = absf(got.arm_r.position.x); arm_len = info.arm_len; arm_rest = 0.0; hip_y = info.hip_y; leg_half = 0.19
	if p.has("text"):
		K.label(body, p.text, Vector3(p.get("text_x", 0.0), p.get("text_y", 1.18), p.get("text_z", 0.3)), p.get("text_px", 0.0024), p.get("text_size", 72), p.get("text_col", "#f1f1f1"), p.get("text_font", ["Times New Roman"]))
	if p.has("collar"):
		for sx in [-1.0, 1.0]: K.ball(body, 0.14, Vector3(sx * 0.11, info.neck_y - 0.06, 0.2), K.mat(p.collar, 0.85), Vector3(1.0, 0.7, 0.35), 16)
	if p.has("bow"):
		for sx in [-1.0, 1.0]: K.ball(body, 0.08, Vector3(sx * 0.07, info.neck_y - 0.13, 0.27), K.mat(p.bow, 0.7), Vector3(1.2, 0.8, 0.4), 12)
		K.ball(body, 0.04, Vector3(0, info.neck_y - 0.13, 0.29), K.mat("#1d2440", 0.5), Vector3.ONE, 12)
	if p.get("zip", false): K.box(body, Vector3(0.02, 0.85, 0.01), Vector3(0, 1.1, 0.29), K.mat("#c9ccd2", 0.3, {"metal": 0.8}))
	if p.has("tie"):
		K.box(body, Vector3(0.11, 0.52, 0.02), Vector3(0, info.neck_y - 0.42, 0.315), K.mat(p.tie, 0.6)); K.box(body, Vector3(0.15, 0.1, 0.03), Vector3(0, info.neck_y - 0.13, 0.31), K.mat(p.tie, 0.6))
		K.prism(body, Vector3(0.11, 0.1, 0.02), Vector3(0, info.neck_y - 0.72, 0.315), K.mat(p.tie, 0.6), Vector3(0, 0, PI))
	head = Node3D.new(); head.position = Vector3(0, info.neck_y - 0.05, 0)

static func _bands(base, amt: float, base2, split: float, base3 = null, split3 := -100.0) -> ShaderMaterial:
	var m := cloth(base, 46.0, amt)
	m.set_shader_parameter("base2", Color(base2)); m.set_shader_parameter("split", split)
	if base3 != null:
		m.set_shader_parameter("base3", Color(base3)); m.set_shader_parameter("split3", split3)
	return m

# Body from the imported "Woman Body" mesh: separate torso, arms with hands, legs; coloured in bands.
func _kitb_body(p: Dictionary) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/kit/kit_b.json"))
	var inst: Node = load("res://assets/characters/kit/body_b.glb").instantiate()
	var knit := 0.26 if p.get("knit", false) else 0.05
	var sl: float = {"long": -0.8, "short": -0.32, "none": 100.0}[p.get("sleeve", "short")]
	var mt := _bands(p.shirt, knit, p.get("hem", p.shirt), 1.26 if p.has("hem") else -100.0)
	var ma := _bands(p.shirt, knit, p.skin, sl)
	var ml := _bands(p.pants, 0.3 if p.get("pants_mottled", false) else 0.04, p.get("leg_skin", p.pants), p.get("shorts", -100.0), p.get("shoes", "#111111"), p.get("shoe_y", -1.17))
	if p.get("pants_mottled", false):
		ml.set_shader_parameter("scale", 9.0); ml.set_shader_parameter("smooth_mix", 1.0)
	var bulk: float = p.get("bulk", 1.0); var arm_bulk: float = p.get("arm_bulk", 1.0)
	var got := {}
	for nm in ["torso", "arm_l", "arm_r", "leg_l", "leg_r"]:
		var n: Node3D = inst.find_child(nm, true, false)
		n.get_parent().remove_child(n); n.owner = null; body.add_child(n); n.rotation_order = EULER_ORDER_XYZ
		var mm: Material = mt if nm == "torso" else (ma if nm.begins_with("arm") else ml)
		if n is MeshInstance3D: n.material_override = mm
		got[nm] = n
	inst.queue_free()
	got.torso.scale = Vector3(bulk, 1.0, 1.0 + (bulk - 1.0) * 0.7)
	for nm in ["arm_l", "arm_r"]:
		got[nm].position.x *= bulk * (1.0 + (arm_bulk - 1.0) * 0.3); got[nm].scale = Vector3(arm_bulk, 1.0, arm_bulk)
	for nm in ["leg_l", "leg_r"]: got[nm].scale = Vector3(1.0 + (bulk - 1.0) * 0.5, 1.0, 1.0 + (bulk - 1.0) * 0.5)
	legs.assign([got.leg_l, got.leg_r]); arms.assign([got.arm_l, got.arm_r])
	sh_y = info.sh_y; arm_x = absf(got.arm_r.position.x); arm_len = info.arm_len; arm_rest = 0.0; hip_y = info.hip_y; leg_half = 0.17
	var tz: float = info.torso_z * (1.0 + (bulk - 1.0) * 0.7)
	if p.has("text"): K.label(body, p.text, Vector3(p.get("text_x", 0.0), p.get("text_y", 1.78), tz + 0.006), p.get("text_px", 0.0022), p.get("text_size", 72), p.get("text_col", "#f1f1f1"), p.get("text_font", ["Times New Roman"]))
	if p.has("badge"): K.cyl(body, 0.045, 0.045, 0.004, Vector3(p.badge[0], p.badge[1], tz + 0.004), K.mat(p.badge[2], 0.7), Vector3(PI / 2, 0, 0), 20)
	if p.has("collar"):
		for sx in [-1.0, 1.0]: K.ball(body, 0.13, Vector3(sx * 0.1, info.neck_y - 0.04, tz - 0.05), K.mat(p.collar, 0.85), Vector3(1.0, 0.7, 0.3), 16)
	if p.has("bow"):
		for sx in [-1.0, 1.0]: K.ball(body, 0.075, Vector3(sx * 0.065, info.neck_y - 0.13, tz + 0.01), K.mat(p.bow, 0.7), Vector3(1.2, 0.8, 0.4), 12)
		K.ball(body, 0.038, Vector3(0, info.neck_y - 0.13, tz + 0.03), K.mat("#1d2440", 0.5), Vector3.ONE, 12)
	if p.get("zip", false): K.box(body, Vector3(0.02, 0.86, 0.008), Vector3(0, 1.7, tz + 0.004), K.mat("#c9ccd2", 0.3, {"metal": 0.8}))
	head = Node3D.new(); head.position = Vector3(0, info.neck_y - 0.07, 0)

func _wig(w: Dictionary) -> void:
	var inst: Node = load("res://assets/characters/kit/wig_long.glb").instantiate()
	var m := StandardMaterial3D.new(); m.albedo_texture = _tex("res://assets/characters/kit/wig_%s.png" % w.tex); m.roughness = 0.85; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n: Node3D = inst.find_child("wig", true, false)
	n.get_parent().remove_child(n); n.owner = null; head.add_child(n)
	if n is MeshInstance3D: n.material_override = m
	for c in n.get_children():
		if c is MeshInstance3D: c.material_override = m
	var sc: Array = w.get("scale", [1.0, 0.86, 1.0]); n.scale = Vector3(sc[0], sc[1], sc[2]); n.position = Vector3(0, w.get("y", 0.0), w.get("z", 0.0))
	# solid filler behind the head so small gaps in the lifted hair never show skin
	var cols := {"silver": "#b9b4aa", "red": "#c0220c", "black": "#121212", "brown": "#4e2c14", "blonde": "#d2b04e"}
	var fm := K.mat(cols.get(w.tex, "#333333"), 0.9)
	K.ball(n, 0.33, Vector3(0, 0.34, -0.07), fm, Vector3(1.0, 1.05, 0.9), 16); K.ball(n, 0.3, Vector3(0, 0.02, -0.16), fm, Vector3(1.2, 1.25, 0.75), 14)
	inst.queue_free()

func _block_body(p: Dictionary, skin: Material, shirt: Material, pants: Material) -> void:
	var buff: bool = p.get("buff", false)
	var tw := 1.4 if buff else 1.0; var th := 1.08 if buff else 1.0; var td := 0.66 if buff else 0.5
	var aw := 0.6 if buff else 0.5; var lw := 0.6 if buff else 0.5
	for sd in [-1.0, 1.0]:
		var lp := Node3D.new(); lp.position = Vector3(sd * (tw / 2 - lw / 2), 1.0, 0); body.add_child(lp)
		K.box(lp, Vector3(lw, 1.0, lw), Vector3(0, -0.5, 0), pants)
		for b in p.get("leg_bands", []): # [from_top, to_top, colour] down the leg (0..1)
			K.box(lp, Vector3(lw + 0.006, b[1] - b[0], lw + 0.006), Vector3(0, -(b[0] + b[1]) / 2.0, 0), K.mat(b[2], 0.85))
		if p.has("socks"): K.box(lp, Vector3(lw + 0.004, 0.3, lw + 0.004), Vector3(0, -0.7, 0), K.mat(p.socks, 0.85))
		if p.has("shoes"):
			K.box(lp, Vector3(lw + 0.008, 0.17, lw + 0.03), Vector3(0, -0.915, 0.012), K.mat(p.shoes, 0.6))
			if p.get("laces", false):
				for i in 3: K.box(lp, Vector3(0.2, 0.012, 0.012), Vector3(0, -0.845, lw / 2 + 0.02 - i * 0.05), K.mat("#d8d4cc"))
		legs.append(lp)
	K.box(body, Vector3(tw, th, td), Vector3(0, 1 + th / 2, 0), shirt)
	if p.has("hem"): K.box(body, Vector3(tw + 0.012, 0.1, td + 0.012), Vector3(0, 1.03, 0), K.mat(p.hem, 0.85))
	if p.has("text"):
		K.label(body, p.text, Vector3(p.get("text_x", 0.0), 1 + th * p.get("text_y", 0.55), td / 2 + 0.004), p.get("text_px", 0.0032), p.get("text_size", 180), p.get("text_col", "#111111"), p.get("text_font", ["Arial Black"]))
	if p.has("badge"): # small round print next to the shirt text
		var bd: Array = p.badge
		K.cyl(body, 0.055, 0.055, 0.004, Vector3(bd[0], bd[1], td / 2 + 0.003), K.mat(bd[2], 0.7), Vector3(PI / 2, 0, 0), 20)
		for sx in [-1.0, 1.0]: K.box(body, Vector3(0.03, 0.008, 0.002), Vector3(bd[0] + sx * 0.02, bd[1] + 0.012, td / 2 + 0.006), K.mat("#1a1a1a"), Vector3(0, 0, sx * -0.5))
		K.box(body, Vector3(0.04, 0.008, 0.002), Vector3(bd[0], bd[1] - 0.022, td / 2 + 0.006), K.mat("#1a1a1a"))
	if p.has("back_print"):
		var bp: Dictionary = p.back_print
		K.box(body, Vector3(0.62, 0.72, 0.004), Vector3(0, 1.5, -td / 2 - 0.003), K.mat("#e9e9e6", 0.8))
		K.label(body, bp.text, Vector3(0, 1.78, -td / 2 - 0.007), 0.0016, 60, "#222222", ["Arial"], Vector3(0, PI, 0))
		K.ball(body, 0.17, Vector3(0, 1.42, -td / 2 - 0.004), K.mat("#b9b3aa", 0.9), Vector3(1.2, 1, 0.08)); K.ball(body, 0.07, Vector3(0, 1.4, -td / 2 - 0.012), K.mat("#3a3632", 0.9), Vector3(1.3, 1, 0.1))
	if p.get("zip", false):
		K.box(body, Vector3(0.022, th - 0.08, 0.006), Vector3(0, 1 + th / 2 - 0.02, td / 2 + 0.003), K.mat("#c9ccd2", 0.3, {"metal": 0.8}))
		K.box(body, Vector3(0.04, 0.07, 0.012), Vector3(0, 1.86, td / 2 + 0.008), K.mat("#e1e3e8", 0.3, {"metal": 0.8}))
	if p.get("kind", "") == "hoodie":
		for sx in [-0.09, 0.09]: K.box(body, Vector3(0.02, 0.3, 0.01), Vector3(sx, 1.78, td / 2 + 0.006), K.mat("#dddddd"))
		K.box(body, Vector3(0.015, 0.9, 0.006), Vector3(0, 1.5, td / 2 + 0.003), K.mat("#3a3a40"))
		K.box(body, Vector3(0.6, 0.28, 0.02), Vector3(0, 1.22, td / 2 + 0.005), K.mat(Color(p.shirt).darkened(0.25)))
	if p.get("kind", "") == "collar": K.prism(body, Vector3(0.36, 0.2, 0.01), Vector3(0, 1.9, td / 2 + 0.006), K.mat("#ffffff"), Vector3(0, 0, PI))
	if p.has("collar"): # rounded collar: two flat lobes
		var cm := K.mat(p.collar, 0.85)
		for sx in [-1.0, 1.0]: K.ball(body, 0.15, Vector3(sx * 0.12, 1.92, td / 2 - 0.005), cm, Vector3(1.0, 0.7, 0.1), 16)
		K.box(body, Vector3(0.62, 0.05, td + 0.02), Vector3(0, 1.985, 0), cm)
	if p.has("bow"):
		var bm := K.mat(p.bow, 0.7)
		for sx in [-1.0, 1.0]: K.ball(body, 0.09, Vector3(sx * 0.08, 1.84, td / 2 + 0.03), bm, Vector3(1.2, 0.8, 0.4), 12)
		K.ball(body, 0.045, Vector3(0, 1.84, td / 2 + 0.05), K.mat("#1d2440", 0.5), Vector3.ONE, 12)
	if p.has("button"): K.cyl(body, 0.04, 0.04, 0.02, Vector3(0.0, 1.48, td / 2 + 0.01), K.mat(p.button, 0.5), Vector3(PI / 2, 0, 0), 14)
	if buff:
		for sx in [-0.3, 0.3]: K.ball(body, 0.32, Vector3(sx, 1.72, td / 2 - 0.12), shirt, Vector3(1, 0.75, 0.6))
	sh_y = 1 + th - 0.05; arm_x = tw / 2 + aw / 2
	var sl: float = p.get("sleeve", 0.4)
	for sd in [-1.0, 1.0]:
		var ap := Node3D.new(); ap.rotation_order = EULER_ORDER_XYZ; ap.position = Vector3(sd * arm_x, sh_y, 0); body.add_child(ap)
		if sl > 0: K.box(ap, Vector3(aw, sl, aw), Vector3(0, 0.05 - sl / 2, 0), shirt)
		if sl < 1: K.box(ap, Vector3(aw - 0.002, 1.0 - sl, aw - 0.002), Vector3(0, 0.05 - sl - (1.0 - sl) / 2, 0), skin)
		if buff:
			K.ball(ap, 0.42, Vector3(0, 0.02, 0), skin, Vector3(1, 0.85, 1)); K.ball(ap, 0.36, Vector3(0, -0.36, 0.05), skin, Vector3(1, 1.15, 1.05)); K.ball(ap, 0.32, Vector3(0, -0.72, 0.02), skin, Vector3(1, 1.1, 1))
		arms.append(ap)
	head = Node3D.new(); head.position = Vector3(0, 1 + th, 0)

# Muscular body (Dad): sculpted torso, round shoulders, big arms, fists.
func _muscle_body(p: Dictionary, skin: Material, shirt: Material, pants: Material) -> void:
	var dk := K.mat(Color(p.shirt).darkened(0.22), 0.85)
	for sd in [-1.0, 1.0]:
		var lp := Node3D.new(); lp.position = Vector3(sd * 0.3, 1.0, 0); body.add_child(lp)
		K.box(lp, Vector3(0.5, 0.55, 0.52), Vector3(0, -0.26, 0), pants); K.box(lp, Vector3(0.44, 0.5, 0.46), Vector3(sd * 0.02, -0.7, 0), pants)
		K.ball(lp, 0.3, Vector3(0, -0.25, 0.04), pants, Vector3(1, 1.2, 1), 14)
		K.box(lp, Vector3(0.46, 0.14, 0.6), Vector3(sd * 0.02, -0.93, 0.06), K.mat("#0c0c0e", 0.6))
		legs.append(lp)
	K.box(body, Vector3(0.98, 0.5, 0.5), Vector3(0, 1.22, 0), shirt)
	K.box(body, Vector3(1.3, 0.62, 0.62), Vector3(0, 1.74, 0), shirt)
	for sd in [-1.0, 1.0]:
		K.ball(body, 0.36, Vector3(sd * 0.33, 1.8, 0.2), shirt, Vector3(1.0, 0.78, 0.62))
		K.ball(body, 0.3, Vector3(sd * 0.56, 1.5, -0.02), shirt, Vector3(0.7, 1.3, 0.9), 14)
		K.ball(body, 0.3, Vector3(sd * 0.36, 2.05, -0.02), shirt, Vector3(1.1, 0.6, 0.9), 14)
		for r in 3: K.ball(body, 0.1, Vector3(sd * 0.115, 1.5 - r * 0.15, 0.24), dk if r % 2 else shirt, Vector3(1.0, 0.7, 0.5), 10)
	K.box(body, Vector3(0.02, 0.5, 0.02), Vector3(0, 1.4, 0.262), dk)
	K.cyl(body, 0.2, 0.26, 0.2, Vector3(0, 2.12, 0), shirt)
	sh_y = 1.98; arm_x = 0.9; arm_len = 1.22; arm_rest = 0.28
	for sd in [-1.0, 1.0]:
		var ap := Node3D.new(); ap.rotation_order = EULER_ORDER_XYZ; ap.position = Vector3(sd * arm_x, sh_y, 0); body.add_child(ap)
		K.ball(ap, 0.4, Vector3(0, 0.02, 0), skin, Vector3(1.0, 0.92, 1.0))
		K.ball(ap, 0.34, Vector3(0, -0.38, 0.04), skin, Vector3(0.95, 1.2, 1.05))
		K.ball(ap, 0.25, Vector3(0, -0.36, -0.12), skin, Vector3(0.9, 1.2, 0.9), 14)
		K.ball(ap, 0.2, Vector3(0, -0.64, 0), skin, Vector3.ONE, 12)
		K.ball(ap, 0.3, Vector3(0, -0.86, 0.02), skin, Vector3(0.95, 1.25, 1.0))
		K.box(ap, Vector3(0.32, 0.3, 0.36), Vector3(0, -1.2, 0.02), skin)
		for i in 3: K.box(ap, Vector3(0.33, 0.012, 0.37), Vector3(0, -1.13 - i * 0.07, 0.022), K.mat(Color(p.skin).darkened(0.25), 0.8))
		K.ball(ap, 0.11, Vector3(sd * -0.14, -1.14, 0.16), skin, Vector3(1, 1.3, 1), 10)
		arms.append(ap)
	head = Node3D.new(); head.position = Vector3(0, 2.2, 0)

func _head(p: Dictionary, skin: Material) -> void:
	head.name = "Head"; head.rotation_order = EULER_ORDER_XYZ; body.add_child(head)
	K.cyl(head, 0.16, 0.18, 0.08, Vector3(0, 0.02, 0), skin)
	var r := 0.315; var hh := 0.62; var bv := 0.1
	var prof := PackedVector2Array([Vector2(0.001, 0)])
	for i in 7: prof.append(Vector2(r - bv + cos(-PI / 2 + i / 6.0 * PI / 2) * bv, bv + sin(-PI / 2 + i / 6.0 * PI / 2) * bv))
	for i in 7: prof.append(Vector2(r - bv + cos(i / 6.0 * PI / 2) * bv, hh - bv + sin(i / 6.0 * PI / 2) * bv))
	prof.append(Vector2(0.001, hh))
	var hm := MeshInstance3D.new(); hm.mesh = K.lathe(prof, 36); hm.position = Vector3(0, 0.04, 0)
	var hs := K.mat(p.skin, 0.7); hs.cull_mode = BaseMaterial3D.CULL_DISABLED; hm.material_override = hs; head.add_child(hm)
	face_vp = SubViewport.new(); face_vp.size = Vector2i(256, 230); face_vp.transparent_bg = true; face_vp.disable_3d = true
	face_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(face_vp)
	face = FaceCanvas.new(); face_vp.add_child(face)
	face_mat = StandardMaterial3D.new(); face_mat.albedo_texture = face_vp.get_texture(); face_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	face_mat.roughness = 0.8; face_mat.cull_mode = BaseMaterial3D.CULL_DISABLED; face_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var fmesh := MeshInstance3D.new(); fmesh.name = "Face"; fmesh.mesh = K.lathe(PackedVector2Array([Vector2(r + 0.004, 0.1), Vector2(r + 0.004, 0.6)]), 24, -1.05, 1.05)
	fmesh.material_override = face_mat; fmesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; head.add_child(fmesh)

func _lock(top: Vector3, length: float, w: float, d: float, rot: Vector3, mm: Material) -> void:
	var pv := Node3D.new(); pv.position = top; pv.rotation = rot; head.add_child(pv)
	var mi := K.cyl(pv, 0.5, 0.16, length, Vector3(0, -length / 2, 0), mm, Vector3.ZERO, 6)
	mi.scale = Vector3(w, 1, d)

func _hair(style: String, col, col2) -> void:
	var m := K.mat(col, 0.9); var m2 := K.mat(col2, 0.9)
	var hb := func(sz: Vector3, pos: Vector3, rot := Vector3.ZERO, mm: Material = m): K.box(head, sz, pos, mm, rot)
	var spike := func(pos: Vector3, rot: Vector3, h := 0.36, r := 0.14, mm: Material = m): K.cyl(head, 0.0, r, h, pos, mm, rot, 4)
	var cap := func(sx: float, sy: float, sz: float, y := 0.5): K.ball(head, 1.0, Vector3(0, y, -0.01), m, Vector3(sx, sy, sz), 24)
	match style:
		"bro_short": # neat short hair, side-swept quiff
			cap.call(0.365, 0.2, 0.375, 0.6)
			hb.call(Vector3(0.7, 0.2, 0.3), Vector3(0, 0.48, -0.2)); hb.call(Vector3(0.08, 0.26, 0.3), Vector3(-0.325, 0.42, -0.02)); hb.call(Vector3(0.08, 0.26, 0.3), Vector3(0.325, 0.42, -0.02))
			K.ball(head, 0.2, Vector3(0.08, 0.66, 0.2), m, Vector3(1.5, 0.75, 0.9), 14); K.ball(head, 0.14, Vector3(-0.17, 0.62, 0.27), m, Vector3(1.2, 0.7, 0.8), 12)
			spike.call(Vector3(0.27, 0.6, 0.3), Vector3(PI - 0.5, 0, 1.0), 0.2, 0.08); spike.call(Vector3(-0.05, 0.63, 0.34), Vector3(PI - 0.35, 0, -0.5), 0.14, 0.07)
		"nar_messy": # medium messy hair, long fringe strands, flyaway tuft at the back
			cap.call(0.375, 0.21, 0.385, 0.6)
			hb.call(Vector3(0.72, 0.5, 0.14), Vector3(0, 0.36, -0.29))
			for sd in [-1.0, 1.0]:
				_lock(Vector3(sd * 0.34, 0.62, 0.05), 0.62, 0.2, 0.36, Vector3(0, 0, sd * 0.06), m); _lock(Vector3(sd * 0.31, 0.6, 0.2), 0.5, 0.14, 0.2, Vector3(0.1, 0, sd * 0.1), m)
			for q in [[-0.24, 0.2, -0.25], [-0.12, 0.24, -0.1], [0.0, 0.19, 0.12], [0.12, 0.26, 0.22], [0.24, 0.22, 0.3], [0.06, 0.16, -0.4]]:
				spike.call(Vector3(q[0], 0.67 - q[1] / 2.0, 0.33), Vector3(PI - 0.18, 0, q[2]), q[1], 0.075)
			for q in [[0.18, 0.86, -0.22, -0.9, -0.5, 0.34], [0.3, 0.8, -0.3, -1.1, -1.0, 0.3], [0.05, 0.9, -0.28, -0.7, 0.2, 0.3], [0.34, 0.7, -0.26, -1.4, -1.3, 0.36], [-0.12, 0.86, -0.1, -0.2, 0.5, 0.2], [0.1, 0.88, 0.05, 0.3, -0.3, 0.18]]:
				spike.call(Vector3(q[0], q[1], q[2]), Vector3(q[3], 0.4, q[4]), q[5], 0.05)
		"mom_long": # long straight platinum hair, centre part, one long lock in front
			cap.call(0.38, 0.21, 0.39, 0.6)
			hb.call(Vector3(0.74, 1.3, 0.16), Vector3(0, 0.0, -0.3))
			_lock(Vector3(-0.33, 0.7, 0.02), 1.0, 0.2, 0.42, Vector3(0, 0, -0.04), m); _lock(Vector3(-0.3, 0.68, 0.2), 0.62, 0.14, 0.2, Vector3(0.12, 0, -0.1), m2)
			_lock(Vector3(0.33, 0.7, 0.0), 1.1, 0.22, 0.46, Vector3(0, 0, 0.04), m); _lock(Vector3(0.27, 0.7, 0.24), 1.45, 0.36, 0.2, Vector3(0.1, 0, 0.03), m); _lock(Vector3(0.2, 0.68, 0.3), 1.3, 0.14, 0.12, Vector3(0.12, 0, -0.02), m2)
			hb.call(Vector3(0.3, 0.12, 0.06), Vector3(-0.17, 0.64, 0.325), Vector3(0, 0, -0.35)); hb.call(Vector3(0.3, 0.12, 0.06), Vector3(0.17, 0.64, 0.325), Vector3(0, 0, 0.35))
			for i in 5: K.box(head, Vector3(0.012, 1.15, 0.01), Vector3(-0.24 + i * 0.12, -0.02, -0.385), m2)
		"teach_red": # big red hair, two long front strands, long back
			cap.call(0.4, 0.25, 0.4, 0.62); K.ball(head, 0.24, Vector3(0.1, 0.8, 0.02), m, Vector3(1.3, 0.7, 1.2), 14)
			hb.call(Vector3(0.78, 1.25, 0.18), Vector3(0, 0.02, -0.29))
			for sd in [-1.0, 1.0]:
				_lock(Vector3(sd * 0.36, 0.72, 0.0), 1.0, 0.22, 0.44, Vector3(0, 0, sd * 0.03), m); _lock(Vector3(sd * 0.3, 0.68, 0.22), 1.36, 0.17, 0.2, Vector3(0.08, 0, sd * 0.03), m2)
			hb.call(Vector3(0.34, 0.14, 0.07), Vector3(-0.16, 0.66, 0.33), Vector3(0, 0, -0.4)); hb.call(Vector3(0.34, 0.14, 0.07), Vector3(0.17, 0.66, 0.33), Vector3(0, 0, 0.4))
		"dad_messy": # chunky auburn tufts
			cap.call(0.385, 0.21, 0.39, 0.61)
			var tufts := [[-0.2, 0.74, 0.12, 0.22], [0.02, 0.8, 0.08, 0.24], [0.22, 0.74, 0.1, 0.22], [-0.1, 0.78, -0.14, 0.22], [0.14, 0.76, -0.16, 0.22], [0.3, 0.6, -0.1, 0.18], [-0.3, 0.6, -0.1, 0.18]]
			for i in tufts.size():
				var q: Array = tufts[i]
				K.ball(head, q[3], Vector3(q[0], q[1], q[2]), m2 if i % 2 else m, Vector3(1.1, 0.8, 1.1), 10)
			var fr := [[-0.22, 0.17, -0.5], [-0.08, 0.2, -0.15], [0.07, 0.18, 0.2], [0.22, 0.2, 0.55], [0.32, 0.16, 0.9], [-0.32, 0.16, -0.9]]
			for i in fr.size():
				var q2: Array = fr[i]
				spike.call(Vector3(q2[0], 0.68 - q2[1] / 2.0, 0.32), Vector3(PI - 0.2, 0, q2[2]), q2[1], 0.1, m2 if i % 2 else m)
			hb.call(Vector3(0.72, 0.3, 0.12), Vector3(0, 0.44, -0.3))
		"spiky":
			hb.call(Vector3(0.74, 0.24, 0.74), Vector3(0, 0.64, -0.01)); hb.call(Vector3(0.12, 0.34, 0.64), Vector3(-0.35, 0.5, -0.04)); hb.call(Vector3(0.12, 0.34, 0.64), Vector3(0.35, 0.5, -0.04))
			hb.call(Vector3(0.7, 0.46, 0.14), Vector3(0, 0.46, -0.32))
			for i in 5: spike.call(Vector3(-0.28 + i * 0.14, 0.56, 0.3), Vector3(PI - 0.25, 0, (i - 2) * 0.16), 0.3, 0.1)
			for q in [[0.0, 0.84, 0.05, 0.25, 0.0], [0.2, 0.82, -0.05, 0.1, -0.5], [-0.2, 0.82, -0.05, 0.1, 0.5], [0.0, 0.8, -0.28, -0.7, 0.0], [0.13, 0.84, 0.18, 0.5, -0.3], [-0.14, 0.83, 0.18, 0.5, 0.3], [0.3, 0.74, -0.2, -0.4, -0.8], [-0.3, 0.74, -0.2, -0.4, 0.8]]:
				spike.call(Vector3(q[0], q[1] + 0.04, q[2]), Vector3(q[3], 0.78, q[4]))
		"messy":
			hb.call(Vector3(0.76, 0.3, 0.76), Vector3(0, 0.64, -0.01)); hb.call(Vector3(0.13, 0.52, 0.66), Vector3(-0.36, 0.44, -0.05)); hb.call(Vector3(0.13, 0.52, 0.66), Vector3(0.36, 0.44, -0.05))
			hb.call(Vector3(0.72, 0.62, 0.16), Vector3(0, 0.4, -0.32))
			spike.call(Vector3(0.12, 0.6, 0.33), Vector3(PI - 0.25, 0, 0.45), 0.26, 0.11); spike.call(Vector3(-0.16, 0.62, 0.33), Vector3(PI - 0.25, 0, -0.3), 0.22, 0.1); spike.call(Vector3(0.29, 0.58, 0.3), Vector3(PI - 0.15, 0, 0.2), 0.3, 0.09); spike.call(Vector3(-0.3, 0.6, 0.3), Vector3(PI - 0.15, 0, -0.5), 0.24, 0.09)
			for q in [[0.1, 0.86, 0.0, 0.2, -0.4], [-0.15, 0.85, -0.1, -0.2, 0.5], [0.0, 0.82, -0.3, -0.8, 0.0], [0.28, 0.8, -0.1, 0.0, -0.9]]:
				spike.call(Vector3(q[0], q[1], q[2]), Vector3(q[3], 0.5, q[4]), 0.3, 0.13)
		"long":
			hb.call(Vector3(0.76, 0.26, 0.76), Vector3(0, 0.64, -0.01)); hb.call(Vector3(0.8, 1.2, 0.2), Vector3(0, 0.1, -0.3))
			hb.call(Vector3(0.15, 1.0, 0.36), Vector3(-0.37, 0.18, -0.02)); hb.call(Vector3(0.15, 1.0, 0.36), Vector3(0.37, 0.18, -0.02))
			hb.call(Vector3(0.4, 0.13, 0.1), Vector3(-0.17, 0.7, 0.33), Vector3(0.15, 0, -0.25)); hb.call(Vector3(0.36, 0.12, 0.1), Vector3(0.2, 0.71, 0.33), Vector3(0.15, 0, 0.2))
		"bun":
			hb.call(Vector3(0.76, 0.24, 0.76), Vector3(0, 0.64, -0.01)); hb.call(Vector3(0.8, 0.8, 0.2), Vector3(0, 0.32, -0.3))
			hb.call(Vector3(0.14, 1.1, 0.3), Vector3(-0.38, 0.12, 0.02)); hb.call(Vector3(0.14, 1.1, 0.3), Vector3(0.38, 0.12, 0.02))
			hb.call(Vector3(0.7, 0.14, 0.1), Vector3(0, 0.66, 0.33), Vector3(0.2, 0, 0)); K.ball(head, 0.21, Vector3(0, 0.88, -0.18), m)
		"dad":
			hb.call(Vector3(0.76, 0.28, 0.76), Vector3(0, 0.64, -0.01)); hb.call(Vector3(0.56, 0.2, 0.32), Vector3(0.06, 0.8, 0.2), Vector3(-0.35, 0, -0.1))
			hb.call(Vector3(0.11, 0.3, 0.3), Vector3(-0.36, 0.44, 0.05)); hb.call(Vector3(0.11, 0.3, 0.3), Vector3(0.36, 0.44, 0.05)); hb.call(Vector3(0.7, 0.38, 0.14), Vector3(0, 0.48, -0.32))
			for i in 4: spike.call(Vector3(-0.2 + i * 0.14, 0.62, 0.34), Vector3(PI - 0.3, 0, (i - 1.5) * 0.2), 0.22, 0.09)

# ---- posing ----
func reset(t: float) -> void:
	now = t
	visible = false; position = Vector3.ZERO; rotation = Vector3.ZERO; scale = Vector3.ONE * s
	body.position = Vector3(0, 0.01 * sin(t * 2.2 + seed_), 0); body.rotation = Vector3(0, 0, 0.012 * sin(t * 1.4 + seed_))
	head.scale = Vector3.ONE
	for l in legs: l.rotation = Vector3.ZERO
	for i in 2: arms[i].rotation = Vector3(0.06 * sin(t * 1.7 + i * 2.0 + seed_), 0, (1 if i else -1) * (arm_rest + 0.02 + 0.015 * sin(t * 1.3 + seed_)))
	head.rotation = Vector3(0.02 * sin(t * 1.9 + seed_), 0.04 * sin(t * 0.8 + seed_ * 2.0), 0)

func place(x: float, z: float, rot := 0.0, y := 0.0) -> void:
	visible = true; position = Vector3(x, y, z); rotation.y = rot

func sit(x: float, z: float, rot := 0.0, seat := 0.66) -> void:
	place(x, z, rot, seat - (hip_y - leg_half) * s)
	for l in legs: l.rotation.x = -PI / 2

func arm(i: int, x: float, z := 0.0) -> void:
	arms[i].rotation = Vector3(x, 0, (1 if i else -1) * (z + (arm_rest if arm_rest > 0.1 else 0.0)))

func walk(t: float, sp := 9.0, amp := 0.6) -> void:
	var w := sin(t * sp)
	legs[0].rotation.x = w * amp; legs[1].rotation.x = -w * amp
	arms[0].rotation.x = -w * amp * 0.8; arms[1].rotation.x = w * amp * 0.8
	body.position.y = absf(cos(t * sp)) * 0.05; body.rotation.x = 0.08

func talk(t: float, amt := 1.0) -> void:
	head.rotation.x += sin(t * 8.5) * 0.05 * amt; head.rotation.y += sin(t * 2.3) * 0.1 * amt

func squash(t: float, t0: float, amt := 0.15) -> void:
	if t < t0 or not bouncy: return
	var x := t - t0; var v := exp(-x * 6.0) * sin(x * 24.0) * amt
	scale = Vector3(s * (1 - v * 0.5), s * (1 + v), s * (1 - v * 0.5))

func expr(e: String, extra := {}, env := 0.0, t := 0.0) -> void:
	var ex := {}
	for k in ["blush", "beard", "glasses", "stubble", "sheet", "iris", "lash"]:
		if o.has(k): ex[k] = o[k]
	ex["skin"] = Color(o.skin)
	ex.merge(extra, true)
	# little head pop whenever the expression changes
	if e != last_expr:
		last_expr = e; t_expr = now
	var dx := now - t_expr
	if bouncy and dx >= 0.0 and dx < 0.45: head.scale = Vector3.ONE * (1.0 + 0.1 * exp(-dx * 9.0) * cos(dx * 22.0))
	var m := "open" if env > 0.4 else ("small" if env > 0.12 else "")
	face.set_state(e, m, t >= 0.0 and fmod(t + seed_ * 1.3, 3.4) < 0.11, ex)
	if env > 0.12: talk(t, 0.7)

# Hold a sign in hand i; u = 0 (down) .. 1 (raised).
func hold(sg: Node3D, i: int, u: float) -> void:
	var e := 1.0 - pow(1.0 - clampf(u, 0, 1), 3.0)
	var a: float = lerp(-0.2, -2.5, e)
	arms[i].rotation = Vector3(a, 0, (1 if i else -1) * 0.05)
	var sd := 1.0 if i else -1.0
	if sg.get_parent() != self:
		if sg.get_parent(): sg.get_parent().remove_child(sg)
		add_child(sg)
	sg.visible = true; sg.scale = Vector3.ONE / s; sg.rotation = Vector3.ZERO
	sg.position = Vector3(sd * (arm_x - 0.05), sh_y - arm_len * cos(a) + body.position.y, -arm_len * sin(a) + 0.06)

# ---- acting ----
func hop(t: float, t0: float, h := 0.3, dur := 0.34) -> void:
	var x := (t - t0) / dur
	if x < 0.0 or x > 1.0 or not bouncy: return
	position.y += sin(x * PI) * h
	var sq := 1.0 + 0.12 * sin(x * PI) - 0.1 * exp(-pow((x - 1.0) * 6.0, 2.0))
	scale = Vector3(s * (2.0 - sq), s * sq, s * (2.0 - sq))

func lean(angle: float) -> void:
	body.rotation.x += angle

func shake(t: float, amt := 0.28, sp := 17.0) -> void:
	head.rotation.y += sin(t * sp) * amt

func nod(t: float, amt := 0.16, sp := 11.0) -> void:
	head.rotation.x += sin(t * sp) * amt

