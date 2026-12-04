class_name K
# Small mesh/material helpers shared by the rig and the sets.

static func mat(col, rough := 0.75, extra := {}) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col if col is Color else Color(col)
	m.roughness = rough
	if extra.has("emit"):
		m.emission_enabled = true; m.emission = Color(extra.emit); m.emission_energy_multiplier = extra.get("e", 1.0)
	if extra.has("metal"): m.metallic = extra.metal
	if extra.has("alpha"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = extra.alpha
	if extra.has("unshaded"): m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

static func _mi(parent: Node, mesh: Mesh, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh; mi.material_override = m; mi.position = pos; mi.rotation = rot
	parent.add_child(mi)
	return mi

static func box(parent: Node, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size
	return _mi(parent, b, pos, m, rot)

static func cyl(parent: Node, r_top: float, r_bot: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, segs := 24) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius = r_top; c.bottom_radius = r_bot; c.height = h; c.radial_segments = segs
	return _mi(parent, c, pos, m, rot)

static func ball(parent: Node, r: float, pos: Vector3, m: Material, scl := Vector3.ONE, segs := 20) -> MeshInstance3D:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0; s.radial_segments = segs; s.rings = max(4, segs / 2)
	var mi := _mi(parent, s, pos, m)
	mi.scale = scl
	return mi

static func prism(parent: Node, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var p := PrismMesh.new(); p.size = size
	return _mi(parent, p, pos, m, rot)

static func font(names: Array) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	return f

static func label(parent: Node, text: String, pos: Vector3, px: float, size: int, col, names := ["Arial Black"], rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = text; l.font = font(names); l.font_size = size; l.pixel_size = px
	l.modulate = col if col is Color else Color(col); l.outline_size = 0
	l.position = pos; l.rotation = rot; l.shaded = false; l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(l)
	return l

# Surface of revolution around Y. profile: (radius, y) pairs from bottom to top.
static func lathe(profile: PackedVector2Array, segs: int, th0 := 0.0, th1 := TAU) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := profile.size()
	for i in segs:
		var a0: float = lerp(th0, th1, float(i) / segs)
		var a1: float = lerp(th0, th1, float(i + 1) / segs)
		for j in n - 1:
			var p0 := profile[j]; var p1 := profile[j + 1]
			var d := (p1 - p0).normalized(); var nx := d.y; var ny := -d.x
			var v0: float = 1.0 - float(j) / (n - 1); var v1: float = 1.0 - float(j + 1) / (n - 1)
			var u0 := float(i) / segs; var u1 := float(i + 1) / segs
			var q := [[a0, p0, u0, v0], [a1, p0, u1, v0], [a1, p1, u1, v1], [a0, p1, u0, v1]]
			for k in [0, 2, 1, 0, 3, 2]:
				var a: float = q[k][0]; var p: Vector2 = q[k][1]
				st.set_normal(Vector3(sin(a) * nx, ny, cos(a) * nx).normalized())
				st.set_uv(Vector2(q[k][2], q[k][3]))
				st.add_vertex(Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
	return st.commit()
