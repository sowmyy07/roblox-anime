class_name RoundedBox
## Box with smoothly rounded edges and corners (smooth normals), optionally tapered:
## `taper` scales the width (X) at the bottom face, 1.0 at the top. Meshes are cached.

const BAND_STEPS := 4 # samples across each rounded edge

static var _cache := {}


static func mesh(size: Vector3, radius: float, taper := 1.0) -> ArrayMesh:
	var r := clampf(radius, 0.0, minf(size.x, minf(size.y, size.z)) * 0.5 - 0.0005)
	var key := "%s|%.4f|%.3f" % [size, r, taper]
	if _cache.has(key): return _cache[key]
	var h := size * 0.5
	var inner := h - Vector3(r, r, r)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			var b := (axis + 1) % 3
			var c := (axis + 2) % 3
			var cb := _coords(h[b], inner[b])
			var cc := _coords(h[c], inner[c])
			var base := verts.size()
			for i in cb.size():
				for j in cc.size():
					var p := Vector3.ZERO
					p[axis] = sgn * h[axis]; p[b] = cb[i]; p[c] = cc[j]
					var q := p.clamp(-inner, inner)
					var n := (p - q).normalized() if r > 0.0 else Vector3.ZERO
					if n == Vector3.ZERO: n[axis] = sgn
					var v := q + n * r
					var k := lerpf(taper, 1.0, (v.y + h.y) / size.y) # tapering width
					v.x *= k
					verts.append(v)
					norms.append(Vector3(n.x / k, n.y, n.z).normalized())
			var w := cc.size()
			for i in cb.size() - 1:
				for j in w - 1:
					var a0 := base + i * w + j
					var quad := [a0, a0 + w, a0 + w + 1, a0 + 1]
					var outward: Vector3 = norms[a0] + norms[a0 + w + 1]
					for tri in [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]]:
						var e := (verts[tri[1]] - verts[tri[0]]).cross(verts[tri[2]] - verts[tri[0]])
						if e.length_squared() < 1e-12: continue
						if e.dot(outward) > 0.0: tri = [tri[0], tri[2], tri[1]] # Godot front faces wind clockwise
						idx.append_array(PackedInt32Array(tri))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_cache[key] = m
	return m


## Grid coordinates along one axis: dense across the rounded bands, one span across the flat middle.
static func _coords(h: float, inner: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for s in BAND_STEPS + 1: out.append(lerpf(-h, -inner, float(s) / BAND_STEPS))
	for s in range(1, BAND_STEPS + 1): out.append(lerpf(inner, h, float(s) / BAND_STEPS))
	return out
