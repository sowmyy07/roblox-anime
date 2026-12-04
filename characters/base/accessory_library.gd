class_name AccessoryLibrary
## Geometry for every accessory, as simple primitive parts attached to body-part pivots.
## Pieces are authored against AUTHOR_BODY (a straight 2x2x1-torso body) and CharacterBase refits
## them onto the real body, so changing body proportions never needs edits here.
## Authoring coordinates, local to the slot pivot: head box centre y 0.60, top y 1.21, front z 0.59,
## sides x ±0.65. Torso (waist pivot): front z 0.50, top y 2.00. Face: eyes x ±0.21 y 0.64, brows y ~0.82.
##
## Part: {slot, size, pos, mat, rot (degrees), mirror (repeat on the R side, X flipped), shape}.
## mat: "main" (accessory colour), "dark", "gloss", "accent", "accent_gold", "gold", "lens",
## "glass", "white", "skin", or a literal Color. Boxes get rounded edges; `r` overrides the radius.

## Authoring box per slot: [size, centre from pivot].
const AUTHOR_BODY := {
	"Torso": [Vector3(2.0, 2.0, 1.0), Vector3(0, 1.0, 0)],
	"Neck": [Vector3(0.56, 0.24, 0.56), Vector3(0, 0.08, 0)],
	"Head": [Vector3(1.3, 1.22, 1.18), Vector3(0, 0.6, 0)],
	"UpperArmL": [Vector3(0.94, 0.9, 0.94), Vector3(0, -0.27, 0)],
	"UpperArmR": [Vector3(0.94, 0.9, 0.94), Vector3(0, -0.27, 0)],
	"LowerArmL": [Vector3(0.88, 0.8, 0.88), Vector3(0, -0.36, 0)],
	"LowerArmR": [Vector3(0.88, 0.8, 0.88), Vector3(0, -0.36, 0)],
	"HandL": [Vector3(0.84, 0.42, 0.84), Vector3(0, -0.19, 0)],
	"HandR": [Vector3(0.84, 0.42, 0.84), Vector3(0, -0.19, 0)],
	"UpperLegL": [Vector3(0.96, 0.95, 0.96), Vector3(0, -0.42, 0)],
	"UpperLegR": [Vector3(0.96, 0.95, 0.96), Vector3(0, -0.42, 0)],
	"LowerLegL": [Vector3(0.9, 0.84, 0.9), Vector3(0, -0.4, 0)],
	"LowerLegR": [Vector3(0.9, 0.84, 0.9), Vector3(0, -0.4, 0)],
	"FootL": [Vector3(0.96, 0.3, 1.16), Vector3(0, -0.15, 0.1)],
	"FootR": [Vector3(0.96, 0.3, 1.16), Vector3(0, -0.15, 0.1)],
}

static var _cache := {}


static func kinds() -> PackedStringArray:
	return PackedStringArray(_all().keys())


static func parts(kind: String) -> Array:
	return _all().get(kind, [])


## Garments that dress the body under them: the piece's main colour becomes the shirt (and long
## sleeves) or the trousers, so a jacket reads as a jacket rather than trim on the shirt.
const GARMENT_BODY := {
	"zip_jacket": {"shirt": true, "sleeves": 2}, "varsity_jacket": {"shirt": true, "sleeves": 2},
	"hoodie": {"shirt": true, "sleeves": 2}, "suit_front": {"shirt": true, "sleeves": 2}, "overalls": {"pants": true},
}


## Height (Head authoring coords) where each closed hat meets the head. A hat is the topmost layer:
## hair above this line is hidden, hair straddling it is trimmed, hair below it (fringe, sides) stays.
## Open-top pieces (visor, party crown, headphones) are not listed, so hair shows through them.
const HAT_LINES := {
	"cap_dome": 1.09, "hat_cap": 1.18, "hat_beanie": 1.01, "hat_bucket": 1.08, "hat_trapper": 0.96, "hat_top": 1.44,
}


## Hair parts that remain visible under a hat whose line is `line`; tall parts are cut at the line.
static func under_hat(parts_in: Array, line: float) -> Array:
	var out := []
	for p in parts_in:
		if p.slot != "Head":
			out.append(p); continue
		var half: Vector3 = p.size * 0.5
		var b := Basis.from_euler(p.rot * PI / 180.0)
		var ext := absf(b.x.y) * half.x + absf(b.y.y) * half.y + absf(b.z.y) * half.z # vertical half-extent when rotated
		var top: float = p.pos.y + ext
		var bottom: float = p.pos.y - ext
		if top <= line + 0.01:
			out.append(p)
		elif bottom < line - 0.08 and p.rot.length() < 8.0 and p.shape == "box":
			# keep the bottom, shrink the height so the tilted box tops out exactly at the line
			var ext_new := (line - 0.01 - bottom) * 0.5
			var hy := (ext_new - absf(b.x.y) * half.x - absf(b.z.y) * half.z) / maxf(absf(b.y.y), 0.001)
			if hy < 0.02: continue
			var q: Dictionary = p.duplicate()
			q.size = Vector3(p.size.x, hy * 2.0, p.size.z)
			q.pos = Vector3(p.pos.x, bottom + ext_new, p.pos.z)
			q.r = minf(p.r if p.r >= 0.0 else 0.06, hy * 0.9)
			out.append(q)
	return out


## Folder/category for a piece: hair, hats, eyewear, clothing, shoes or extras.
static func category(kind: String) -> String:
	if kind.begins_with("hair_"): return "hair"
	if kind.begins_with("hat_") or kind in ["cap_dome", "visor", "crown_party", "headphones_over"]: return "hats"
	if kind in ["glasses_square", "sunglasses"]: return "eyewear"
	if kind in ["sneakers", "boots", "canvas_sneakers"]: return "shoes"
	if kind in ["gold_chain", "watch_gold", "rings_gold", "chain_chunky", "headphones_neck", "wristband", "held_sign"]: return "extras"
	return "clothing"


static func _p(slot: String, size: Vector3, pos: Vector3, mat, rot := Vector3.ZERO, mirror := false, shape := "box", r := -1.0, taper := 1.0) -> Dictionary:
	return {"slot": slot, "size": size, "pos": pos, "mat": mat, "rot": rot, "mirror": mirror, "shape": shape, "r": r, "taper": taper}


## A hair lock: a flat prism pointing down (or along `rot`), the strand-hair look from the reference.
static func _lock(pos: Vector3, size: Vector3, rot: Vector3, mat := "main", mirror := false) -> Dictionary:
	return _p("Head", size, pos, mat, rot, mirror, "prism")


## Hair base shared by every hairstyle: a rounded cap hugging the head top, back and side slabs.
static func _hair_base(mat := "main", back_h := 0.8) -> Array:
	return [
		_p("Head", Vector3(1.4, 0.46, 1.3), Vector3(0, 1.21, -0.01), mat, Vector3.ZERO, false, "box", 0.22),
		_p("Head", Vector3(1.4, back_h, 0.34), Vector3(0, 1.28 - back_h * 0.5, -0.48), mat, Vector3.ZERO, false, "box", 0.15),
		_p("Head", Vector3(0.1, 0.42, 0.9), Vector3(0.67, 1.0, -0.12), mat, Vector3.ZERO, true, "box", 0.05),
	]


static func _all() -> Dictionary:
	if not _cache.is_empty(): return _cache
	var d := {}

	# --- hair ---
	d["hair_spiky"] = _hair_base() + [
		_p("Head", Vector3(0.42, 0.5, 0.5), Vector3(0.45, 1.46, 0.36), "main", Vector3(22, 0, 28), false, "prism"),
		_p("Head", Vector3(0.42, 0.56, 0.5), Vector3(0.15, 1.5, 0.36), "main", Vector3(22, 0, 28), false, "prism"),
		_p("Head", Vector3(0.42, 0.52, 0.5), Vector3(-0.15, 1.48, 0.36), "main", Vector3(22, 0, 28), false, "prism"),
		_p("Head", Vector3(0.42, 0.44, 0.5), Vector3(-0.45, 1.44, 0.36), "main", Vector3(22, 0, 28), false, "prism"),
		_p("Head", Vector3(0.46, 0.55, 0.55), Vector3(0.3, 1.5, -0.18), "dark", Vector3(-12, 0, 24), false, "prism"),
		_p("Head", Vector3(0.46, 0.5, 0.55), Vector3(-0.22, 1.48, -0.2), "dark", Vector3(-12, 0, 24), false, "prism"),
	]
	d["hair_slick"] = _hair_base("gloss") + [
		_p("Head", Vector3(1.36, 0.08, 0.3), Vector3(0, 1.2, 0.5), "dark"),
	]
	d["hair_side_part"] = _hair_base() + [
		_p("Head", Vector3(0.8, 0.2, 0.24), Vector3(0.22, 1.13, 0.58), "main", Vector3(0, 0, -10)),
		_p("Head", Vector3(0.36, 0.16, 0.22), Vector3(-0.44, 1.17, 0.58), "main"),
		_p("Head", Vector3(0.05, 0.03, 0.9), Vector3(-0.22, 1.44, 0.0), "dark"),
	]
	d["hair_widow_peak"] = _hair_base("gloss", 0.95) + [
		_p("Head", Vector3(0.46, 0.32, 0.06), Vector3(0, 1.06, 0.615), "gloss", Vector3(0, 0, 180), false, "prism"),
		_p("Head", Vector3(0.24, 0.5, 0.8), Vector3(0.48, 1.36, -0.3), "gloss", Vector3(-62, 0, -12), true, "prism"),
		_p("Head", Vector3(0.26, 0.4, 0.06), Vector3(0.68, 0.78, 0.05), "gloss", Vector3(0, 90, 180), true, "prism"),
	]

	# --- hats ---
	d["hat_top"] = [
		_p("Head", Vector3(1.56, 0.07, 1.44), Vector3(0, 1.48, -0.02), "main"),
		_p("Head", Vector3(0.98, 0.95, 0.92), Vector3(0, 1.98, -0.02), "main"),
		_p("Head", Vector3(1.0, 0.16, 0.94), Vector3(0, 1.6, -0.02), "accent_gold"),
	]
	d["hat_cap"] = [
		_p("Head", Vector3(1.42, 0.4, 1.32), Vector3(0, 1.38, -0.02), "main"),
		_p("Head", Vector3(1.1, 0.06, 0.6), Vector3(0, 1.22, 0.86), "accent"),
		_p("Head", Vector3(0.16, 0.06, 0.16), Vector3(0, 1.61, -0.02), "accent"),
	]
	d["hat_beanie"] = [
		_p("Head", Vector3(1.42, 0.5, 1.32), Vector3(0, 1.32, -0.01), "main"),
		_p("Head", Vector3(1.46, 0.18, 1.36), Vector3(0, 1.1, -0.01), "dark"),
		_p("Head", Vector3(0.3, 0.3, 0.3), Vector3(0, 1.7, 0), "accent"),
	]

	# --- eyewear ---
	d["glasses_square"] = [
		_p("Head", Vector3(0.36, 0.06, 0.05), Vector3(0.21, 0.77, 0.625), "main", Vector3.ZERO, true),
		_p("Head", Vector3(0.36, 0.06, 0.05), Vector3(0.21, 0.47, 0.625), "main", Vector3.ZERO, true),
		_p("Head", Vector3(0.06, 0.36, 0.05), Vector3(0.38, 0.62, 0.625), "main", Vector3.ZERO, true),
		_p("Head", Vector3(0.06, 0.36, 0.05), Vector3(0.04, 0.62, 0.625), "main", Vector3.ZERO, true),
		_p("Head", Vector3(0.3, 0.26, 0.01), Vector3(0.21, 0.62, 0.615), "glass", Vector3.ZERO, true),
		_p("Head", Vector3(0.3, 0.05, 0.05), Vector3(0.52, 0.74, 0.625), "main", Vector3.ZERO, true),
		_p("Head", Vector3(0.05, 0.05, 0.62), Vector3(0.67, 0.74, 0.32), "main", Vector3.ZERO, true),
	]
	d["sunglasses"] = [
		_p("Head", Vector3(0.38, 0.24, 0.04), Vector3(0.22, 0.64, 0.62), "lens", Vector3.ZERO, true),
		_p("Head", Vector3(1.0, 0.05, 0.05), Vector3(0, 0.77, 0.625), "gold"),
		_p("Head", Vector3(0.26, 0.04, 0.04), Vector3(0.53, 0.74, 0.625), "gold", Vector3.ZERO, true),
		_p("Head", Vector3(0.04, 0.04, 0.62), Vector3(0.67, 0.74, 0.32), "gold", Vector3.ZERO, true),
	]

	# --- outfit pieces ---
	d["suit_front"] = [ # open jacket over a white shirt and tie (shirt_color = jacket)
		_p("Torso", Vector3(0.56, 0.95, 0.02), Vector3(0, 1.5, 0.505), "white"),
		_p("Torso", Vector3(0.18, 0.82, 0.03), Vector3(0, 1.42, 0.52), "accent"),
		_p("Torso", Vector3(0.26, 0.16, 0.04), Vector3(0, 1.88, 0.525), "accent"),
		_p("Torso", Vector3(0.2, 1.0, 0.03), Vector3(0.34, 1.48, 0.515), "dark", Vector3(0, 0, -18), true),
		_p("Torso", Vector3(0.09, 0.09, 0.03), Vector3(0, 0.72, 0.51), "gold"),
		_p("Torso", Vector3(0.09, 0.09, 0.03), Vector3(0, 0.42, 0.51), "gold"),
		_p("Torso", Vector3(0.26, 0.1, 0.03), Vector3(0.6, 1.55, 0.512), "gold"),
		_p("Torso", Vector3(0.4, 0.03, 0.02), Vector3(0.6, 1.49, 0.508), "dark"),
		_p("LowerArmL", Vector3(0.9, 0.1, 0.9), Vector3(0, -0.74, 0), "white", Vector3.ZERO, true),
	]
	d["hoodie"] = [ # hood, pocket, drawstrings, cuffs (shirt_color = hoodie)
		_p("Torso", Vector3(1.5, 0.5, 0.55), Vector3(0, 2.12, -0.32), "main"),
		_p("Torso", Vector3(1.1, 0.14, 0.2), Vector3(0, 2.05, 0.32), "dark"),
		_p("Torso", Vector3(1.1, 0.5, 0.03), Vector3(0, 0.55, 0.51), "dark"),
		_p("Torso", Vector3(0.06, 0.5, 0.02), Vector3(0.2, 1.7, 0.515), "accent", Vector3.ZERO, true),
		_p("Torso", Vector3(0.09, 0.09, 0.04), Vector3(0.2, 1.43, 0.52), "accent", Vector3.ZERO, true),
		_p("Torso", Vector3(2.02, 0.16, 1.02), Vector3(0, 0.08, 0), "dark"),
		_p("LowerArmL", Vector3(0.92, 0.14, 0.92), Vector3(0, -0.7, 0), "dark", Vector3.ZERO, true),
	]
	d["cape"] = [ # back panel with lining, shoulder drape, high collar, gold clasps
		_p("Torso", Vector3(2.3, 3.0, 0.06), Vector3(0, 0.62, -0.62), "main", Vector3(6, 0, 0)),
		_p("Torso", Vector3(2.2, 2.9, 0.02), Vector3(0, 0.64, -0.58), "accent", Vector3(6, 0, 0)),
		_p("Torso", Vector3(2.3, 0.08, 0.66), Vector3(0, 2.04, -0.28), "main"),
		_p("Torso", Vector3(1.9, 0.9, 0.06), Vector3(0, 2.35, -0.7), "main", Vector3(-15, 0, 0)),
		_p("Torso", Vector3(1.84, 0.84, 0.02), Vector3(0, 2.35, -0.665), "accent", Vector3(-15, 0, 0)),
		_p("Torso", Vector3(0.2, 0.2, 0.05), Vector3(0.78, 1.86, 0.53), "gold", Vector3.ZERO, true),
		_p("Torso", Vector3(1.36, 0.04, 0.03), Vector3(0, 1.86, 0.53), "gold"),
	]
	d["belt"] = [
		_p("Torso", Vector3(2.03, 0.16, 1.03), Vector3(0, 0.1, 0), "main"),
		_p("Torso", Vector3(0.26, 0.2, 0.05), Vector3(0, 0.1, 0.53), "accent_gold"),
	]
	d["bow_tie"] = [
		_p("Torso", Vector3(0.3, 0.14, 0.03), Vector3(0.2, 1.93, 0.508), "white", Vector3(0, 0, -20), true),
		_p("Torso", Vector3(0.2, 0.2, 0.06), Vector3(0.13, 1.86, 0.53), "main", Vector3.ZERO, true),
		_p("Torso", Vector3(0.1, 0.13, 0.07), Vector3(0, 1.86, 0.54), "dark"),
	]
	d["pocket_protector"] = [
		_p("Torso", Vector3(0.44, 0.42, 0.03), Vector3(0.55, 1.3, 0.51), "white"),
		_p("Torso", Vector3(0.07, 0.26, 0.05), Vector3(0.44, 1.56, 0.52), Color("d7263d")),
		_p("Torso", Vector3(0.07, 0.3, 0.05), Vector3(0.55, 1.58, 0.52), Color("1f6fd9")),
		_p("Torso", Vector3(0.07, 0.24, 0.05), Vector3(0.66, 1.55, 0.52), Color("2e9e57")),
	]
	d["emblem"] = [ # diamond badge on the chest
		_p("Torso", Vector3(0.42, 0.42, 0.03), Vector3(0, 1.25, 0.51), "accent", Vector3(0, 0, 45)),
		_p("Torso", Vector3(0.2, 0.2, 0.04), Vector3(0, 1.25, 0.515), "main", Vector3(0, 0, 45)),
	]

	# --- jewellery & extras ---
	d["gold_chain"] = [
		_p("Torso", Vector3(0.08, 0.06, 0.6), Vector3(0.4, 2.02, 0.15), "gold", Vector3.ZERO, true),
		_p("Torso", Vector3(0.88, 0.06, 0.08), Vector3(0, 2.02, -0.18), "gold"),
		_p("Torso", Vector3(0.09, 0.09, 0.06), Vector3(0.4, 1.94, 0.53), "gold", Vector3.ZERO, true),
		_p("Torso", Vector3(0.09, 0.09, 0.06), Vector3(0.36, 1.8, 0.53), "gold", Vector3.ZERO, true),
		_p("Torso", Vector3(0.09, 0.09, 0.06), Vector3(0.3, 1.65, 0.53), "gold", Vector3.ZERO, true),
		_p("Torso", Vector3(0.09, 0.09, 0.06), Vector3(0.22, 1.51, 0.53), "gold", Vector3.ZERO, true),
		_p("Torso", Vector3(0.09, 0.09, 0.06), Vector3(0.12, 1.41, 0.53), "gold", Vector3.ZERO, true),
		_p("Torso", Vector3(0.32, 0.32, 0.06), Vector3(0, 1.24, 0.54), "gold", Vector3(0, 0, 45)),
		_p("Torso", Vector3(0.13, 0.13, 0.07), Vector3(0, 1.24, 0.545), "accent", Vector3(0, 0, 45)),
	]
	d["watch_gold"] = [
		_p("LowerArmL", Vector3(0.92, 0.14, 0.92), Vector3(0, -0.6, 0), "gold"),
		_p("LowerArmL", Vector3(0.3, 0.22, 0.04), Vector3(0, -0.6, 0.47), Color("1b2a4a")),
	]
	d["rings_gold"] = [
		_p("HandL", Vector3(0.3, 0.1, 0.06), Vector3(0.12, -0.3, 0.43), "gold", Vector3.ZERO, true),
	]
	d["headphones_neck"] = [
		_p("Torso", Vector3(0.3, 0.38, 0.38), Vector3(0.5, 2.12, 0.18), "main", Vector3.ZERO, true),
		_p("Torso", Vector3(0.04, 0.26, 0.26), Vector3(0.66, 2.12, 0.18), "accent", Vector3.ZERO, true),
		_p("Torso", Vector3(1.06, 0.1, 0.12), Vector3(0, 2.18, -0.28), "main"),
	]
	d["wristband"] = [
		_p("LowerArmR", Vector3(0.94, 0.18, 0.94), Vector3(0, -0.55, 0), "accent"),
	]
	d["sneakers"] = [
		_p("FootL", Vector3(1.0, 0.1, 1.2), Vector3(0, -0.25, 0.1), "white", Vector3.ZERO, true),
		_p("FootL", Vector3(0.98, 0.12, 0.22), Vector3(0, -0.18, 0.6), "white", Vector3.ZERO, true),
		_p("FootL", Vector3(0.02, 0.1, 0.5), Vector3(0.49, -0.12, 0.08), "accent", Vector3.ZERO, true),
	]
	d["boots"] = [
		_p("FootL", Vector3(1.0, 0.34, 1.2), Vector3(0, -0.13, 0.1), "gloss", Vector3.ZERO, true),
		_p("LowerLegL", Vector3(0.96, 0.3, 0.96), Vector3(0, -0.62, 0), "gloss", Vector3.ZERO, true),
	]
	d["gloves"] = [
		_p("HandL", Vector3(0.88, 0.46, 0.88), Vector3(0, -0.19, 0), "main", Vector3.ZERO, true),
		_p("HandL", Vector3(0.94, 0.14, 0.94), Vector3(0, 0.0, 0), "main", Vector3.ZERO, true),
	]
	# ================= catalog-style set (original designs; see docs/catalog_style_guide.md) =================
	# --- hair: strand locks over a rounded cap ---
	d["hair_messy_locks"] = _hair_base() + [
		_lock(Vector3(-0.42, 1.02, 0.62), Vector3(0.32, 0.46, 0.1), Vector3(0, 0, 196)),
		_lock(Vector3(-0.14, 1.0, 0.63), Vector3(0.34, 0.5, 0.1), Vector3(0, 0, 172)),
		_lock(Vector3(0.14, 1.03, 0.63), Vector3(0.32, 0.42, 0.1), Vector3(0, 0, 190)),
		_lock(Vector3(0.42, 1.04, 0.62), Vector3(0.3, 0.44, 0.1), Vector3(0, 0, 166)),
		_lock(Vector3(0.69, 0.86, 0.12), Vector3(0.42, 0.56, 0.08), Vector3(0, 90, 180), "main", true),
		_lock(Vector3(0.3, 1.5, 0.12), Vector3(0.36, 0.42, 0.34), Vector3(18, 0, -38), "main", true),
		_lock(Vector3(0.0, 1.55, -0.16), Vector3(0.4, 0.44, 0.36), Vector3(-34, 0, 6)),
		_lock(Vector3(-0.36, 0.86, -0.66), Vector3(0.42, 0.6, 0.1), Vector3(0, 0, 186)),
		_lock(Vector3(0.06, 0.82, -0.67), Vector3(0.44, 0.66, 0.1), Vector3(0, 0, 176)),
		_lock(Vector3(0.44, 0.86, -0.66), Vector3(0.4, 0.58, 0.1), Vector3(0, 0, 190)),
	]
	d["hair_long_straight"] = _hair_base("main", 1.0) + [
		_p("Head", Vector3(1.34, 0.22, 0.12), Vector3(0, 1.1, 0.62), "main", Vector3.ZERO, false, "box", 0.05),
		_p("Head", Vector3(0.16, 1.2, 0.95), Vector3(0.71, 0.62, -0.05), "main", Vector3.ZERO, true, "box", 0.06),
		_p("Head", Vector3(1.42, 2.1, 0.2), Vector3(0, 0.25, -0.66), "main", Vector3(4, 0, 0), false, "box", 0.08),
		_lock(Vector3(0.71, -0.12, 0.25), Vector3(0.4, 0.34, 0.12), Vector3(0, 90, 180), "main", true),
		_lock(Vector3(-0.45, -0.92, -0.7), Vector3(0.46, 0.32, 0.12), Vector3(0, 0, 180)),
		_lock(Vector3(0.0, -0.95, -0.7), Vector3(0.46, 0.36, 0.12), Vector3(0, 0, 180)),
		_lock(Vector3(0.45, -0.92, -0.7), Vector3(0.46, 0.32, 0.12), Vector3(0, 0, 180)),
	]
	d["hair_bun"] = _hair_base() + [
		_p("Head", Vector3(0.8, 0.74, 0.8), Vector3(0, 1.62, -0.3), "main", Vector3.ZERO, false, "sphere"),
		_p("Head", Vector3(0.64, 0.12, 0.64), Vector3(0, 1.36, -0.3), "accent", Vector3(-18, 0, 0), false, "cone"),
		_p("Head", Vector3(1.34, 0.2, 0.12), Vector3(0, 1.12, 0.62), "main", Vector3(0, 0, -6), false, "box", 0.05),
	]
	d["hair_curly"] = [ # cloud of low-poly curls
		_p("Head", Vector3(1.42, 0.46, 1.32), Vector3(0, 1.21, -0.01), "main", Vector3.ZERO, false, "box", 0.22),
	]
	for q in [[-0.5, 1.4, 0.3], [0.0, 1.5, 0.38], [0.5, 1.4, 0.3], [-0.55, 1.5, -0.2], [0.0, 1.62, -0.1], [0.55, 1.5, -0.2],
			[-0.4, 1.35, -0.55], [0.4, 1.35, -0.55], [0.0, 1.3, -0.68], [-0.7, 1.1, 0.0], [0.7, 1.1, 0.0]]:
		d["hair_curly"].append(_p("Head", Vector3(0.58, 0.52, 0.58), Vector3(q[0], q[1], q[2]), "main", Vector3.ZERO, false, "sphere"))
	d["hair_ponytail"] = _hair_base() + [
		_p("Head", Vector3(0.3, 0.3, 0.2), Vector3(0, 1.1, -0.72), "accent", Vector3.ZERO, false, "box", 0.08),
		_p("Head", Vector3(0.42, 1.3, 0.34), Vector3(0, 0.45, -0.86), "main", Vector3(-12, 0, 0), false, "box", 0.15, 0.55),
		_p("Head", Vector3(1.34, 0.2, 0.12), Vector3(0, 1.12, 0.62), "main", Vector3.ZERO, false, "box", 0.05),
	]

	# --- hats: low-poly, faceted ---
	d["cap_dome"] = [ # 12-sided crown, curved brim, top button
		_p("Head", Vector3(1.5, 0.5, 0.95), Vector3(0, 1.34, -0.02), "main", Vector3.ZERO, false, "cone"),
		_p("Head", Vector3(0.95, 0.12, 0.6), Vector3(0, 1.64, -0.02), "main", Vector3.ZERO, false, "cone"),
		_p("Head", Vector3(1.2, 0.08, 0.7), Vector3(0, 1.14, 0.88), "accent", Vector3(-8, 0, 0), false, "box", 0.04),
		_p("Head", Vector3(0.18, 0.08, 0.18), Vector3(0, 1.73, -0.02), "accent", Vector3.ZERO, false, "cyl"),
		_p("Head", Vector3(0.44, 0.34, 0.06), Vector3(0, 1.38, 0.7), "white", Vector3(-20, 0, 0), false, "box", 0.03),
	]
	d["visor"] = [
		_p("Head", Vector3(1.38, 0.2, 1.28), Vector3(0, 1.02, -0.01), "main", Vector3.ZERO, false, "box", 0.2),
		_p("Head", Vector3(1.24, 0.07, 0.62), Vector3(0, 0.96, 0.86), "main", Vector3(-6, 0, 0), false, "box", 0.03),
		_p("Head", Vector3(1.4, 0.06, 1.3), Vector3(0, 1.1, -0.01), "accent", Vector3.ZERO, false, "box", 0.2),
	]
	d["hat_bucket"] = [
		_p("Head", Vector3(1.55, 0.55, 1.25), Vector3(0, 1.38, -0.01), "main", Vector3.ZERO, false, "cone"),
		_p("Head", Vector3(2.1, 0.12, 1.5), Vector3(0, 1.14, -0.01), "main", Vector3.ZERO, false, "cone"),
		_p("Head", Vector3(1.57, 0.12, 1.52), Vector3(0, 1.22, -0.01), "accent", Vector3.ZERO, false, "cone"),
	]
	d["hat_trapper"] = [
		_p("Head", Vector3(1.46, 0.62, 1.36), Vector3(0, 1.3, -0.01), "main", Vector3.ZERO, false, "box", 0.3),
		_p("Head", Vector3(1.52, 0.2, 1.42), Vector3(0, 1.06, -0.01), "white", Vector3.ZERO, false, "box", 0.1),
		_p("Head", Vector3(0.16, 0.66, 0.6), Vector3(0.74, 0.66, -0.08), "main", Vector3.ZERO, true, "box", 0.07),
		_p("Head", Vector3(0.2, 0.18, 0.64), Vector3(0.75, 0.36, -0.08), "white", Vector3.ZERO, true, "box", 0.08),
		_p("Head", Vector3(0.34, 0.34, 0.08), Vector3(0, 1.38, 0.69), "accent", Vector3(0, 0, 45), false, "box", 0.03),
	]
	d["crown_party"] = [
		_p("Head", Vector3(1.2, 0.26, 1.2), Vector3(0, 1.32, 0), "gold", Vector3.ZERO, false, "cone"),
	]
	for i in 6:
		var a := i * TAU / 6.0
		d["crown_party"].append(_p("Head", Vector3(0.3, 0.34, 0.12), Vector3(sin(a) * 0.55, 1.6, cos(a) * 0.55), "gold", Vector3(0, rad_to_deg(a), 0), false, "prism"))
		d["crown_party"].append(_p("Head", Vector3(0.12, 0.12, 0.12), Vector3(sin(a) * 0.6, 1.33, cos(a) * 0.6), "accent", Vector3(0, rad_to_deg(a), 45), false, "box", 0.02))
	d["headphones_over"] = [
		_p("Head", Vector3(1.52, 0.12, 0.2), Vector3(0, 1.3, 0), "main", Vector3.ZERO, false, "box", 0.05),
		_p("Head", Vector3(0.12, 0.6, 0.2), Vector3(0.74, 1.0, 0), "main", Vector3.ZERO, true, "box", 0.05),
		_p("Head", Vector3(0.22, 0.5, 0.5), Vector3(0.75, 0.62, 0.0), "accent", Vector3.ZERO, true, "box", 0.1),
	]

	# --- clothing pieces ---
	d["zip_jacket"] = [ # zip, collar, contrast shoulder yokes, chest pockets, ribbed hem and cuffs, sleeve stripes
		_p("Torso", Vector3(0.05, 1.92, 0.03), Vector3(0, 0.98, 0.51), "gold"),
		_p("Torso", Vector3(0.1, 0.18, 0.04), Vector3(0, 1.72, 0.53), "gold", Vector3.ZERO, false, "box", 0.02),
		_p("Torso", Vector3(0.5, 0.34, 0.12), Vector3(0.3, 2.02, 0.42), "dark", Vector3(-10, 0, -12), true, "box", 0.04),
		_p("Torso", Vector3(0.95, 0.42, 0.03), Vector3(0.5, 1.8, 0.508), "accent", Vector3.ZERO, true, "box", 0.02),
		_p("Torso", Vector3(0.52, 0.04, 0.03), Vector3(0.55, 1.3, 0.512), "dark", Vector3.ZERO, true, "box", 0.01),
		_p("Torso", Vector3(0.04, 0.34, 0.03), Vector3(0.82, 1.14, 0.512), "dark", Vector3.ZERO, true, "box", 0.01),
		_p("Torso", Vector3(2.03, 0.2, 1.03), Vector3(0, 0.1, 0), "dark", Vector3.ZERO, false, "box", 0.05),
		_p("UpperArmL", Vector3(0.96, 0.9, 0.06), Vector3(0, -0.3, 0.46), "accent", Vector3(0, 90, 0), true, "box", 0.02),
		_p("LowerArmL", Vector3(0.92, 0.16, 0.92), Vector3(0, -0.72, 0), "dark", Vector3.ZERO, true, "box", 0.04),
	]
	d["varsity_jacket"] = [ # contrast sleeves, letter patch, striped ribbed collar/hem/cuffs, snap buttons
		_p("UpperArmL", Vector3(0.96, 0.92, 0.96), Vector3(0, -0.27, 0), "accent", Vector3.ZERO, true, "box", 0.06),
		_p("LowerArmL", Vector3(0.9, 0.62, 0.9), Vector3(0, -0.3, 0), "accent", Vector3.ZERO, true, "box", 0.05),
		_p("LowerArmL", Vector3(0.93, 0.16, 0.93), Vector3(0, -0.7, 0), "dark", Vector3.ZERO, true, "box", 0.04),
		_p("LowerArmL", Vector3(0.94, 0.04, 0.94), Vector3(0, -0.66, 0), "white", Vector3.ZERO, true, "box", 0.02),
		_p("Torso", Vector3(2.04, 0.22, 1.04), Vector3(0, 0.11, 0), "dark", Vector3.ZERO, false, "box", 0.05),
		_p("Torso", Vector3(2.05, 0.04, 1.05), Vector3(0, 0.16, 0), "white", Vector3.ZERO, false, "box", 0.02),
		_p("Torso", Vector3(1.0, 0.16, 0.7), Vector3(0, 2.02, 0.05), "dark", Vector3.ZERO, false, "box", 0.07),
		_p("Torso", Vector3(0.44, 0.5, 0.04), Vector3(0.56, 1.45, 0.515), "white", Vector3.ZERO, false, "box", 0.05),
		_p("Torso", Vector3(0.3, 0.36, 0.05), Vector3(0.56, 1.45, 0.53), "accent", Vector3.ZERO, false, "box", 0.04),
		_p("Torso", Vector3(0.08, 0.08, 0.04), Vector3(0, 1.6, 0.52), "white", Vector3.ZERO, false, "box", 0.03),
		_p("Torso", Vector3(0.08, 0.08, 0.04), Vector3(0, 1.2, 0.52), "white", Vector3.ZERO, false, "box", 0.03),
		_p("Torso", Vector3(0.08, 0.08, 0.04), Vector3(0, 0.8, 0.52), "white", Vector3.ZERO, false, "box", 0.03),
	]
	d["overalls"] = [ # bib, straps, buttons, bib pocket, belt line; set pants_color to match
		_p("Torso", Vector3(1.3, 1.05, 0.04), Vector3(0, 0.6, 0.51), "main", Vector3.ZERO, false, "box", 0.04),
		_p("Torso", Vector3(0.62, 0.36, 0.03), Vector3(0, 0.82, 0.535), "dark", Vector3.ZERO, false, "box", 0.03),
		_p("Torso", Vector3(0.22, 1.0, 0.04), Vector3(0.5, 1.55, 0.51), "main", Vector3(0, 0, -6), true, "box", 0.03),
		_p("Torso", Vector3(0.22, 0.06, 1.04), Vector3(0.52, 2.02, 0.0), "main", Vector3.ZERO, true, "box", 0.02),
		_p("Torso", Vector3(0.16, 0.16, 0.05), Vector3(0.5, 1.1, 0.54), "gold", Vector3.ZERO, true, "box", 0.06),
		_p("Torso", Vector3(2.03, 0.2, 1.03), Vector3(0, 0.1, 0), "main", Vector3.ZERO, false, "box", 0.05),
	]
	d["skirt"] = [ # flared, pleated, waistband with a bow
		_p("Torso", Vector3(2.06, 0.95, 1.08), Vector3(0, -0.3, 0), "main", Vector3.ZERO, false, "box", 0.08, 1.18),
		_p("Torso", Vector3(2.08, 0.14, 1.1), Vector3(0, 0.12, 0), "accent", Vector3.ZERO, false, "box", 0.05),
		_p("Torso", Vector3(0.24, 0.18, 0.08), Vector3(0.2, 0.12, 0.57), "accent", Vector3(0, 0, 20), true, "box", 0.04),
		_p("Torso", Vector3(0.1, 0.12, 0.09), Vector3(0, 0.12, 0.58), "dark", Vector3.ZERO, false, "box", 0.03),
	]
	for i in 7: # pleats round the front and sides
		var x := -0.9 + i * 0.3
		d["skirt"].append(_p("Torso", Vector3(0.05, 0.85, 0.03), Vector3(x * 1.08, -0.32, 0.565), "dark", Vector3(4, 0, -x * 6), false, "box", 0.015))
	d["backpack"] = [ # body, front pocket with zip, side pockets, straps, keychain
		_p("Torso", Vector3(1.4, 1.5, 0.5), Vector3(0, 1.05, -0.76), "main", Vector3.ZERO, false, "box", 0.18),
		_p("Torso", Vector3(1.0, 0.6, 0.2), Vector3(0, 0.62, -1.06), "accent", Vector3.ZERO, false, "box", 0.1),
		_p("Torso", Vector3(0.86, 0.04, 0.04), Vector3(0, 0.84, -1.17), "dark", Vector3.ZERO, false, "box", 0.01),
		_p("Torso", Vector3(1.2, 0.04, 0.04), Vector3(0, 1.72, -1.02), "dark", Vector3(-12, 0, 0), false, "box", 0.01),
		_p("Torso", Vector3(0.2, 0.6, 0.36), Vector3(0.78, 0.75, -0.76), "accent", Vector3.ZERO, true, "box", 0.08),
		_p("Torso", Vector3(0.18, 1.2, 0.05), Vector3(0.52, 1.4, 0.52), "dark", Vector3.ZERO, true, "box", 0.02),
		_p("Torso", Vector3(0.18, 0.06, 1.1), Vector3(0.52, 2.02, 0.0), "dark", Vector3.ZERO, true, "box", 0.02),
		_p("Torso", Vector3(0.12, 0.12, 0.12), Vector3(0.36, 0.5, -1.2), "gold", Vector3(0, 0, 45), false, "box", 0.04),
	]
	d["scarf"] = [ # wrap with striped hanging end and fringe
		_p("Torso", Vector3(1.5, 0.3, 1.2), Vector3(0, 2.05, 0.0), "main", Vector3.ZERO, false, "box", 0.14),
		_p("Torso", Vector3(1.52, 0.07, 1.22), Vector3(0, 2.05, 0.0), "accent", Vector3.ZERO, false, "box", 0.035),
		_p("Torso", Vector3(0.42, 0.9, 0.14), Vector3(0.42, 1.55, 0.58), "main", Vector3(0, 0, 6), false, "box", 0.06),
		_p("Torso", Vector3(0.44, 0.08, 0.16), Vector3(0.43, 1.75, 0.59), "accent", Vector3(0, 0, 6), false, "box", 0.03),
		_p("Torso", Vector3(0.44, 0.08, 0.16), Vector3(0.44, 1.5, 0.59), "accent", Vector3(0, 0, 6), false, "box", 0.03),
		_p("Torso", Vector3(0.44, 0.08, 0.16), Vector3(0.45, 1.25, 0.59), "accent", Vector3(0, 0, 6), false, "box", 0.03),
	]
	for i in 5:
		d["scarf"].append(_p("Torso", Vector3(0.05, 0.14, 0.05), Vector3(0.28 + i * 0.075, 1.04, 0.6), "main", Vector3.ZERO, false, "box", 0.02))
	d["canvas_sneakers"] = [ # layered-shoe look: canvas upper running forward of the leg, rubber sole + stripe, toe cap, laces
		_p("FootL", Vector3(1.02, 0.12, 1.62), Vector3(0, -0.24, 0.32), "white", Vector3.ZERO, true, "box", 0.05),
		_p("FootL", Vector3(1.04, 0.03, 1.64), Vector3(0, -0.25, 0.32), Color("1d1f24"), Vector3.ZERO, true, "box", 0.01),
		_p("FootL", Vector3(0.98, 0.26, 0.62), Vector3(0, -0.07, 0.78), "main", Vector3.ZERO, true, "box", 0.1),
		_p("FootL", Vector3(0.94, 0.16, 0.24), Vector3(0, -0.12, 1.02), "white", Vector3.ZERO, true, "box", 0.07),
		_p("FootL", Vector3(0.5, 0.05, 0.07), Vector3(0, 0.07, 0.6), "white", Vector3.ZERO, true, "box", 0.02),
		_p("FootL", Vector3(0.5, 0.05, 0.07), Vector3(0, 0.07, 0.74), "white", Vector3.ZERO, true, "box", 0.02),
		_p("FootL", Vector3(0.5, 0.05, 0.07), Vector3(0, 0.06, 0.88), "white", Vector3.ZERO, true, "box", 0.02),
		_p("FootL", Vector3(0.14, 0.14, 0.03), Vector3(0.5, -0.08, 0.4), "accent", Vector3(0, 90, 0), true, "box", 0.02),
	]

	# --- jewellery & held items ---
	d["chain_chunky"] = []
	for i in 9:
		var t := (i - 4) / 4.0
		d["chain_chunky"].append(_p("Torso", Vector3(0.2, 0.14, 0.08), Vector3(t * 0.55, 1.95 - (1.0 - t * t) * 0.55, 0.54),
			"gold", Vector3(0, 90 if i % 2 == 0 else 0, -t * 40), false, "box", 0.04))
	d["chain_chunky"].append(_p("Torso", Vector3(0.46, 0.46, 0.08), Vector3(0, 1.16, 0.56), "gold", Vector3(0, 0, 45), false, "box", 0.05))
	d["chain_chunky"].append(_p("Torso", Vector3(0.2, 0.2, 0.1), Vector3(0, 1.16, 0.58), "accent", Vector3(0, 0, 45), false, "box", 0.03))
	d["held_sign"] = [
		_p("HandR", Vector3(0.12, 2.6, 0.12), Vector3(0, 0.9, 0.0), Color("7a4a22"), Vector3.ZERO, false, "box", 0.03),
		_p("HandR", Vector3(2.0, 1.2, 0.1), Vector3(-0.6, 2.4, 0.08), "main", Vector3.ZERO, false, "box", 0.04),
		_p("HandR", Vector3(2.1, 1.3, 0.06), Vector3(-0.6, 2.4, 0.04), "accent", Vector3.ZERO, false, "box", 0.04),
	]
	_cache = d
	return d
