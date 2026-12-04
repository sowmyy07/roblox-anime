@tool
class_name CharacterBase
extends Node3D
## Blocky, jointed character built from rounded-box parts (see RoundedBox). Same body for every
## character; the look comes only from the exported appearance values and the accessory list.
##
## Conventions: origin between the feet on the floor, faces +Z, Y up, 1 unit ~ 1 stud.
## L/R are the character's own left/right (left = +X).
## Every limb is a Node3D pivot placed at its joint (shoulder, elbow, wrist, hip, knee, ankle),
## so rotating the pivot swings the part around that joint. rotation.x = -90° lifts an arm forward.
##
## The pivot skeleton is saved in character_base.tscn. Meshes, face and accessories are
## generated at load (and in the editor) and are never saved into scenes.

enum Sleeves { NONE, SHORT, LONG }
enum Legwear { SHORTS, TROUSERS }
enum Pattern { PLAIN, STRIPES, CENTER_STRIPE, PLAID, DOTS }
enum BodyType { CLASSIC, ROUNDED, MINI, MUSCLE }

## name: [parent, pivot position in parent, box size (ZERO = no mesh), box centre from pivot, colour region,
##        corner radius, taper (width at the bottom of the box; 1 = straight)]
## Classic R6 block proportions, as in the reference video: 2 x 2 x 1 torso, 1-wide arms and legs
## touching the torso and each other, no visible neck, rounded head. Edges carry a small bevel.
## Each limb is split at the elbow/knee/wrist/ankle; the pieces line up into one straight block at rest.
const PARTS := {
	"Hips": ["", Vector3(0, 2.0, 0), Vector3.ZERO, Vector3.ZERO, "", 0.0, 1.0],
	"Torso": ["Hips", Vector3(0, 0, 0), Vector3(2.0, 2.0, 1.0), Vector3(0, 1.0, 0), "shirt", 0.06, 1.0],
	"Neck": ["Torso", Vector3(0, 2.0, 0), Vector3.ZERO, Vector3.ZERO, "skin", 0.0, 1.0],
	"Head": ["Neck", Vector3(0, 0.0, 0), Vector3(1.25, 1.2, 1.2), Vector3(0, 0.6, 0), "skin", 0.24, 1.0],
	"UpperArmL": ["Torso", Vector3(1.51, 1.85, 0), Vector3(1.0, 1.0, 1.0), Vector3(0, -0.35, 0), "sleeve_upper", 0.06, 1.0],
	"LowerArmL": ["UpperArmL", Vector3(0, -0.85, 0), Vector3(0.98, 0.72, 0.98), Vector3(0, -0.34, 0), "sleeve_lower", 0.05, 1.0],
	"HandL": ["LowerArmL", Vector3(0, -0.7, 0), Vector3(1.0, 0.32, 1.0), Vector3(0, -0.15, 0), "skin", 0.06, 1.0],
	"UpperArmR": ["Torso", Vector3(-1.51, 1.85, 0), Vector3(1.0, 1.0, 1.0), Vector3(0, -0.35, 0), "sleeve_upper", 0.06, 1.0],
	"LowerArmR": ["UpperArmR", Vector3(0, -0.85, 0), Vector3(0.98, 0.72, 0.98), Vector3(0, -0.34, 0), "sleeve_lower", 0.05, 1.0],
	"HandR": ["LowerArmR", Vector3(0, -0.7, 0), Vector3(1.0, 0.32, 1.0), Vector3(0, -0.15, 0), "skin", 0.06, 1.0],
	"UpperLegL": ["Hips", Vector3(0.5, 0, 0), Vector3(0.99, 1.0, 1.0), Vector3(0, -0.45, 0), "pants", 0.06, 1.0],
	"LowerLegL": ["UpperLegL", Vector3(0, -0.95, 0), Vector3(0.97, 0.8, 0.98), Vector3(0, -0.38, 0), "pants_lower", 0.05, 1.0],
	"FootL": ["LowerLegL", Vector3(0, -0.78, 0), Vector3(0.99, 0.27, 1.0), Vector3(0, -0.135, 0), "shoes", 0.06, 1.0],
	"UpperLegR": ["Hips", Vector3(-0.5, 0, 0), Vector3(0.99, 1.0, 1.0), Vector3(0, -0.45, 0), "pants", 0.06, 1.0],
	"LowerLegR": ["UpperLegR", Vector3(0, -0.95, 0), Vector3(0.97, 0.8, 0.98), Vector3(0, -0.38, 0), "pants_lower", 0.05, 1.0],
	"FootR": ["LowerLegR", Vector3(0, -0.78, 0), Vector3(0.99, 0.27, 1.0), Vector3(0, -0.135, 0), "shoes", 0.06, 1.0],
}
## Other body types (see docs/catalog_style_guide.md). Same part names and table layout as PARTS.
const ROUNDED_PARTS := {
	"Hips": ["", Vector3(0, 1.58, 0), Vector3.ZERO, Vector3.ZERO, "", 0.0, 1.0],
	"Torso": ["Hips", Vector3(0, 0, 0), Vector3(2.0, 1.75, 0.95), Vector3(0, 0.875, 0), "shirt", 0.17, 0.72],
	"Neck": ["Torso", Vector3(0, 1.75, 0), Vector3(0.5, 0.16, 0.5), Vector3(0, 0.06, 0), "skin", 0.07, 1.0],
	"Head": ["Neck", Vector3(0, 0.12, 0), Vector3(1.24, 1.2, 1.16), Vector3(0, 0.6, 0), "skin", 0.27, 1.0],
	"UpperArmL": ["Torso", Vector3(1.3, 1.55, 0), Vector3(0.56, 0.98, 0.6), Vector3(0, -0.34, 0), "sleeve_upper", 0.15, 1.0],
	"LowerArmL": ["UpperArmL", Vector3(0, -0.7, 0), Vector3(0.58, 0.74, 0.62), Vector3(0, -0.34, 0), "sleeve_lower", 0.15, 1.0],
	"HandL": ["LowerArmL", Vector3(0, -0.68, 0), Vector3(0.5, 0.36, 0.52), Vector3(0, -0.17, 0), "skin", 0.14, 1.0],
	"UpperArmR": ["Torso", Vector3(-1.3, 1.55, 0), Vector3(0.56, 0.98, 0.6), Vector3(0, -0.34, 0), "sleeve_upper", 0.15, 1.0],
	"LowerArmR": ["UpperArmR", Vector3(0, -0.7, 0), Vector3(0.58, 0.74, 0.62), Vector3(0, -0.34, 0), "sleeve_lower", 0.15, 1.0],
	"HandR": ["LowerArmR", Vector3(0, -0.68, 0), Vector3(0.5, 0.36, 0.52), Vector3(0, -0.17, 0), "skin", 0.14, 1.0],
	"UpperLegL": ["Hips", Vector3(0.36, 0, 0), Vector3(0.6, 0.84, 0.64), Vector3(0, -0.38, 0), "pants", 0.15, 0.95],
	"LowerLegL": ["UpperLegL", Vector3(0, -0.66, 0), Vector3(0.61, 0.72, 0.66), Vector3(0, -0.34, 0), "pants_lower", 0.15, 0.94],
	"FootL": ["LowerLegL", Vector3(0, -0.66, 0), Vector3(0.6, 0.26, 0.74), Vector3(0, -0.13, 0.06), "shoes", 0.11, 1.0],
	"UpperLegR": ["Hips", Vector3(-0.36, 0, 0), Vector3(0.6, 0.84, 0.64), Vector3(0, -0.38, 0), "pants", 0.15, 0.95],
	"LowerLegR": ["UpperLegR", Vector3(0, -0.66, 0), Vector3(0.61, 0.72, 0.66), Vector3(0, -0.34, 0), "pants_lower", 0.15, 0.94],
	"FootR": ["LowerLegR", Vector3(0, -0.66, 0), Vector3(0.6, 0.26, 0.74), Vector3(0, -0.13, 0.06), "shoes", 0.11, 1.0],
}
## Chibi: huge soft head (~45% of the height), short soft limbs.
const MINI_PARTS := {
	"Hips": ["", Vector3(0, 1.0, 0), Vector3.ZERO, Vector3.ZERO, "", 0.0, 1.0],
	"Torso": ["Hips", Vector3(0, 0, 0), Vector3(1.3, 1.1, 0.8), Vector3(0, 0.55, 0), "shirt", 0.2, 0.9],
	"Neck": ["Torso", Vector3(0, 1.1, 0), Vector3.ZERO, Vector3.ZERO, "skin", 0.0, 1.0],
	"Head": ["Neck", Vector3(0, -0.02, 0), Vector3(1.75, 1.6, 1.6), Vector3(0, 0.8, 0), "skin", 0.5, 1.0],
	"UpperArmL": ["Torso", Vector3(0.89, 0.98, 0), Vector3(0.46, 0.52, 0.5), Vector3(0, -0.2, 0), "sleeve_upper", 0.18, 1.0],
	"LowerArmL": ["UpperArmL", Vector3(0, -0.42, 0), Vector3(0.48, 0.42, 0.52), Vector3(0, -0.18, 0), "sleeve_lower", 0.18, 1.0],
	"HandL": ["LowerArmL", Vector3(0, -0.36, 0), Vector3(0.44, 0.22, 0.48), Vector3(0, -0.1, 0), "skin", 0.1, 1.0],
	"UpperArmR": ["Torso", Vector3(-0.89, 0.98, 0), Vector3(0.46, 0.52, 0.5), Vector3(0, -0.2, 0), "sleeve_upper", 0.18, 1.0],
	"LowerArmR": ["UpperArmR", Vector3(0, -0.42, 0), Vector3(0.48, 0.42, 0.52), Vector3(0, -0.18, 0), "sleeve_lower", 0.18, 1.0],
	"HandR": ["LowerArmR", Vector3(0, -0.36, 0), Vector3(0.44, 0.22, 0.48), Vector3(0, -0.1, 0), "skin", 0.1, 1.0],
	"UpperLegL": ["Hips", Vector3(0.34, 0, 0), Vector3(0.6, 0.52, 0.62), Vector3(0, -0.23, 0), "pants", 0.2, 1.0],
	"LowerLegL": ["UpperLegL", Vector3(0, -0.48, 0), Vector3(0.62, 0.42, 0.64), Vector3(0, -0.19, 0), "pants_lower", 0.2, 1.0],
	"FootL": ["LowerLegL", Vector3(0, -0.38, 0), Vector3(0.62, 0.14, 0.66), Vector3(0, -0.07, 0.02), "shoes", 0.06, 1.0],
	"UpperLegR": ["Hips", Vector3(-0.34, 0, 0), Vector3(0.6, 0.52, 0.62), Vector3(0, -0.23, 0), "pants", 0.2, 1.0],
	"LowerLegR": ["UpperLegR", Vector3(0, -0.48, 0), Vector3(0.62, 0.42, 0.64), Vector3(0, -0.19, 0), "pants_lower", 0.2, 1.0],
	"FootR": ["LowerLegR", Vector3(0, -0.38, 0), Vector3(0.62, 0.14, 0.66), Vector3(0, -0.07, 0.02), "shoes", 0.06, 1.0],
}
## Muscular: wide tapered chest, thick arms, wider stance.
const MUSCLE_PARTS := {
	"Hips": ["", Vector3(0, 2.1, 0), Vector3.ZERO, Vector3.ZERO, "", 0.0, 1.0],
	"Torso": ["Hips", Vector3(0, 0, 0), Vector3(2.7, 2.1, 1.25), Vector3(0, 1.05, 0), "shirt", 0.14, 0.7],
	"Neck": ["Torso", Vector3(0, 2.1, 0), Vector3.ZERO, Vector3.ZERO, "skin", 0.0, 1.0],
	"Head": ["Neck", Vector3(0, 0.0, 0), Vector3(1.25, 1.2, 1.2), Vector3(0, 0.6, 0), "skin", 0.24, 1.0],
	"UpperArmL": ["Torso", Vector3(1.97, 1.9, 0), Vector3(1.2, 1.05, 1.2), Vector3(0, -0.38, 0), "sleeve_upper", 0.16, 1.0],
	"LowerArmL": ["UpperArmL", Vector3(0, -0.9, 0), Vector3(1.1, 0.85, 1.1), Vector3(0, -0.38, 0), "sleeve_lower", 0.14, 1.0],
	"HandL": ["LowerArmL", Vector3(0, -0.78, 0), Vector3(1.0, 0.4, 1.0), Vector3(0, -0.18, 0), "skin", 0.12, 1.0],
	"UpperArmR": ["Torso", Vector3(-1.97, 1.9, 0), Vector3(1.2, 1.05, 1.2), Vector3(0, -0.38, 0), "sleeve_upper", 0.16, 1.0],
	"LowerArmR": ["UpperArmR", Vector3(0, -0.9, 0), Vector3(1.1, 0.85, 1.1), Vector3(0, -0.38, 0), "sleeve_lower", 0.14, 1.0],
	"HandR": ["LowerArmR", Vector3(0, -0.78, 0), Vector3(1.0, 0.4, 1.0), Vector3(0, -0.18, 0), "skin", 0.12, 1.0],
	"UpperLegL": ["Hips", Vector3(0.6, 0, 0), Vector3(1.1, 1.05, 1.1), Vector3(0, -0.47, 0), "pants", 0.12, 1.0],
	"LowerLegL": ["UpperLegL", Vector3(0, -1.0, 0), Vector3(1.0, 0.85, 1.05), Vector3(0, -0.4, 0), "pants_lower", 0.1, 1.0],
	"FootL": ["LowerLegL", Vector3(0, -0.82, 0), Vector3(1.08, 0.28, 1.15), Vector3(0, -0.14, 0.04), "shoes", 0.08, 1.0],
	"UpperLegR": ["Hips", Vector3(-0.6, 0, 0), Vector3(1.1, 1.05, 1.1), Vector3(0, -0.47, 0), "pants", 0.12, 1.0],
	"LowerLegR": ["UpperLegR", Vector3(0, -1.0, 0), Vector3(1.0, 0.85, 1.05), Vector3(0, -0.4, 0), "pants_lower", 0.1, 1.0],
	"FootR": ["LowerLegR", Vector3(0, -0.82, 0), Vector3(1.08, 0.28, 1.15), Vector3(0, -0.14, 0.04), "shoes", 0.08, 1.0],
}
## Extra skin-coloured detail meshes per body: [part, size, centre, radius]. Thumbs for the mitten hands.
const DETAILS := {
	BodyType.ROUNDED: [
		["HandL", Vector3(0.18, 0.24, 0.2), Vector3(-0.2, -0.14, 0.2), 0.08],
		["HandR", Vector3(0.18, 0.24, 0.2), Vector3(0.2, -0.14, 0.2), 0.08],
	],
}
## Face decal on the front of the classic head (relative to the Head pivot). FaceCanvas aspect is 256:230.
## Other heads scale it with their box (see face_rect()).
const FACE_SIZE := Vector2(1.22, 1.1)
const FACE_POS := Vector3(0, 0.6, 0.606)
## Surface finish: smooth plastic skin, matte knitted fabric clothes (as in the reference).
const SKIN_ROUGHNESS := 0.42
const CLOTH_ROUGHNESS := 0.85
const PATTERN_SHADER := preload("res://characters/base/plastic_pattern.gdshader")
const HAIR_SHADER := preload("res://characters/base/hair.gdshader")
const GENERATED := "cb_generated"

@export_group("Body")
@export var body_type := BodyType.CLASSIC:
	set(v): body_type = v; _dirty()
@export var skin_color := Color("d9d4cc"):
	set(v): skin_color = v; _dirty()

@export_group("Outfit")
@export var shirt_color := Color("8a8f98"):
	set(v): shirt_color = v; _dirty()
@export var shirt_pattern := Pattern.PLAIN:
	set(v): shirt_pattern = v; _dirty()
@export var pattern_color := Color.WHITE:
	set(v): pattern_color = v; _dirty()
@export var sleeves := Sleeves.SHORT:
	set(v): sleeves = v; _dirty()
@export var pants_color := Color("4d525a"):
	set(v): pants_color = v; _dirty()
## Denim twill weave on the trousers.
@export var denim := false:
	set(v): denim = v; _dirty()
@export var legwear := Legwear.TROUSERS:
	set(v): legwear = v; _dirty()
@export var shoe_color := Color("2e3136"):
	set(v): shoe_color = v; _dirty()
## Knit speckle strength on the clothes (0 = flat colour).
@export_range(0.0, 0.6, 0.01) var fabric_amount := 0.22:
	set(v): fabric_amount = v; _dirty()
## Optional slogan printed on the shirt front (e.g. "don't\nmake\nme\nmad").
@export_multiline var shirt_print := "":
	set(v): shirt_print = v; _dirty()
@export var print_color := Color.WHITE:
	set(v): print_color = v; _dirty()
## Collar, hems, sleeve cuffs, trouser seams and cuffs, pocket lines and shoe soles.
@export var garment_details := true:
	set(v): garment_details = v; _dirty()

@export_group("Face")
## Any FaceCanvas expression (neutral, happy, smug, grin, smart, evil_grin, shock, sad, angry...).
@export var expression := "neutral":
	set(v): expression = v; _dirty_face()
@export_range(0.5, 3.0, 0.05) var brow_weight := 1.0:
	set(v): brow_weight = v; _dirty_face()
@export var lashes := false:
	set(v): lashes = v; _dirty_face()
@export var blush := false:
	set(v): blush = v; _dirty_face()
@export var stubble := false:
	set(v): stubble = v; _dirty_face()
@export_subgroup("Makeup")
@export var freckles := false:
	set(v): freckles = v; _dirty_face()
@export_enum("none", "star", "heart", "smile") var cheek_sticker := "none":
	set(v): cheek_sticker = v; _dirty_face()
## Cheek-stripe face paint; alpha 0 = none.
@export var face_paint := Color(0, 0, 0, 0):
	set(v): face_paint = v; _dirty_face()
@export var auto_blink := true

@export_group("Accessories")
@export var accessories: Array[CharacterAccessory] = []:
	set(v):
		for a in accessories:
			if a and a.changed.is_connected(_dirty): a.changed.disconnect(_dirty)
		accessories = v
		for a in accessories:
			if a and not a.changed.is_connected(_dirty): a.changed.connect(_dirty)
		_dirty()

var face: FaceCanvas
# Outfit as actually worn: garments (jackets, hoodies, overalls) recolour the body under them.
var _shirt := Color.WHITE
var _pants := Color.WHITE
var _sleeves := 0
var _face_vp: SubViewport
var _parts := {}
var _mats := {}
var _pending := false
var _face_extra := {}
var _blink_seed := 0.0


func _ready() -> void:
	_blink_seed = randf() * 3.0
	rebuild()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not auto_blink or face == null: return
	var t := Time.get_ticks_msec() / 1000.0 + _blink_seed
	face.set_state(expression, "", fmod(t, 3.6) < 0.12, _face_options())


## Pivot node for a body part ("Head", "UpperArmL", "FootR"...).
func part(part_name: String) -> Node3D:
	if not _parts.has(part_name) or not is_instance_valid(_parts[part_name]):
		_parts[part_name] = find_child(part_name, true, false)
	return _parts[part_name]


static func part_names() -> Array:
	return PARTS.keys()


## The proportions table for a body type (PARTS layout).
static func body_table(t: int) -> Dictionary:
	match t:
		BodyType.ROUNDED: return ROUNDED_PARTS
		BodyType.MINI: return MINI_PARTS
		BodyType.MUSCLE: return MUSCLE_PARTS
	return PARTS


## This character's proportions table.
func body() -> Dictionary:
	return body_table(body_type)


## [size, position] of the face decal for this head.
func face_rect() -> Array:
	var h: Array = body().Head
	var k: float = h[2].x / PARTS.Head[2].x
	return [FACE_SIZE * k, Vector3(0, h[3].y, h[2].z * 0.5 + 0.006)]


## Creates any missing pivot nodes. With `owner_node`, the new nodes are owned (saved) by it.
func ensure_skeleton(owner_node: Node = null) -> void:
	for n in PARTS:
		if part(n) != null: continue
		var p: Array = PARTS[n]
		var pivot := Node3D.new()
		pivot.name = n
		pivot.position = p[1]
		(self if p[0] == "" else part(p[0])).add_child(pivot)
		if owner_node: pivot.owner = owner_node
		_parts[n] = pivot


## Puts every pivot back to its rest pose.
func reset_pose() -> void:
	for n in PARTS:
		var j := part(n)
		if j: j.transform = Transform3D(Basis.IDENTITY, body()[n][1])


## Changes the face; `extra` passes one-off FaceCanvas options (tears, sweat, vein...).
func set_expression(e: String, extra := {}) -> void:
	_face_extra = extra
	expression = e


## Rebuilds meshes, face and accessories from the current appearance values.
func rebuild() -> void:
	_pending = false
	ensure_skeleton()
	_clear_generated(self)
	_mats.clear()
	_shirt = shirt_color; _pants = pants_color; _sleeves = sleeves
	for a in accessories:
		var gb: Dictionary = AccessoryLibrary.GARMENT_BODY.get(a.kind if a else "", {})
		if gb.has("shirt"): _shirt = a.color
		if gb.has("pants"): _pants = a.color
		if gb.has("sleeves"): _sleeves = maxi(_sleeves, gb.sleeves)
	var tbl := body()
	for n in tbl:
		var p: Array = tbl[n]
		part(n).position = p[1] # rest joint positions for this body type
		if p[2] != Vector3.ZERO:
			_add_box(part(n), "Mesh", p[2], p[3], _region_material(n, p[4]), p[5], p[6])
	for d in DETAILS.get(body_type, []):
		_add_box(part(d[0]), "Detail", d[1], d[2], material(skin_color, SKIN_ROUGHNESS), d[3])
	if garment_details: _add_garment_details()
	_add_print()
	_add_face()
	var hat_line := INF # a closed hat is the top layer: hair above its line is not drawn
	for a in accessories:
		if a and AccessoryLibrary.HAT_LINES.has(a.kind): hat_line = minf(hat_line, AccessoryLibrary.HAT_LINES[a.kind])
	for a in accessories:
		if a: _add_accessory(a, hat_line)


func _dirty() -> void:
	if not is_inside_tree() or _pending: return
	_pending = true
	rebuild.call_deferred()


func _dirty_face() -> void:
	if face: face.set_state(expression, "", false, _face_options())


func _face_options() -> Dictionary:
	var o := {"skin": skin_color, "brow_w": brow_weight, "lash": lashes, "blush": blush, "stubble": stubble,
		"freckles": freckles, "sticker": cheek_sticker, "paint": face_paint}
	o.merge(_face_extra, true)
	return o


func _clear_generated(node: Node) -> void:
	for c in node.get_children():
		if c.has_meta(GENERATED):
			node.remove_child(c)
			c.queue_free()
		else:
			_clear_generated(c)


func _mark(n: Node) -> Node:
	n.set_meta(GENERATED, true)
	return n


func _region_material(part_name: String, region: String) -> Material:
	var c := skin_color
	match region:
		"shirt": c = _shirt
		"sleeve_upper": c = _shirt if _sleeves != Sleeves.NONE else skin_color
		"sleeve_lower": c = _shirt if _sleeves == Sleeves.LONG else skin_color
		"pants": c = _pants
		"pants_lower": c = _pants if legwear == Legwear.TROUSERS else skin_color
		"shoes": c = shoe_color
	if c == skin_color and region != "shirt": return material(c, SKIN_ROUGHNESS)
	return _fabric_material(part_name, region, c)


## Shared material per colour/roughness/metal: satin plastic with a soft rim sheen.
func material(c: Color, rough := CLOTH_ROUGHNESS, metal := 0.0) -> StandardMaterial3D:
	var k := "%s|%s|%s" % [c.to_html(), rough, metal]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		m.metallic_specular = 0.5
		m.rim_enabled = true
		m.rim = 0.12
		m.rim_tint = 0.8 # sheen in the surface colour, so it does not bleach edges
		if c.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[k] = m
	return _mats[k]


## Knitted fabric, with the shirt pattern (stripes / centre stripe) where it applies.
func _fabric_material(part_name: String, region: String, c: Color) -> ShaderMaterial:
	var printed := shirt_pattern != Pattern.PLAIN and (region == "shirt" or (region == "sleeve_upper" and _sleeves != Sleeves.NONE))
	var twill := denim and region.begins_with("pants") and c == _pants
	var k := "fabric|%s|%s|%s|%s" % [part_name, c.to_html(), printed, twill]
	if _mats.has(k): return _mats[k]
	var m := ShaderMaterial.new()
	m.shader = PATTERN_SHADER
	m.set_shader_parameter("base_color", c)
	m.set_shader_parameter("pattern_color", pattern_color)
	var modes := {Pattern.STRIPES: 1, Pattern.CENTER_STRIPE: 2, Pattern.PLAID: 3, Pattern.DOTS: 4}
	m.set_shader_parameter("mode", modes[shirt_pattern] if printed else (5 if twill else 0))
	m.set_shader_parameter("half_height", body()[part_name][2].y * 0.5)
	m.set_shader_parameter("stripes", 3.0 if part_name == "Torso" else 1.0)
	m.set_shader_parameter("fabric_amount", fabric_amount)
	m.set_shader_parameter("roughness_value", CLOTH_ROUGHNESS)
	# painted shading, as on the reference clothing: creases on trousers and sleeves, muscle grooves
	m.set_shader_parameter("half_size", body()[part_name][2] * 0.5)
	m.set_shader_parameter("wrinkles", 1.0 if region.begins_with("pants") else (0.6 if region.begins_with("sleeve") else 0.35))
	m.set_shader_parameter("muscle", 1.0 if body_type == BodyType.MUSCLE and region == "shirt" else 0.0)
	_mats[k] = m
	return m


## Same painted fabric for an accessory piece of `size` (jackets, skirts, scarves...).
func fabric(c: Color, size: Vector3, wrinkle := 0.35) -> ShaderMaterial:
	var k := "accfabric|%s|%s|%s" % [c.to_html(), size, wrinkle]
	if _mats.has(k): return _mats[k]
	var m := ShaderMaterial.new()
	m.shader = PATTERN_SHADER
	m.set_shader_parameter("base_color", c)
	m.set_shader_parameter("half_size", size * 0.5)
	m.set_shader_parameter("wrinkles", wrinkle)
	m.set_shader_parameter("fabric_amount", fabric_amount)
	m.set_shader_parameter("shade_edges", 0.25)
	_mats[k] = m
	return m


## Gradient hair with streaks, for a hair piece of `size`.
func hair_material(c: Color, size: Vector3, rough := 0.35) -> ShaderMaterial:
	var k := "hair|%s|%s|%s" % [c.to_html(), size, rough]
	if _mats.has(k): return _mats[k]
	var m := ShaderMaterial.new()
	m.shader = HAIR_SHADER
	m.set_shader_parameter("base_color", c)
	m.set_shader_parameter("half_size", size * 0.5)
	m.set_shader_parameter("roughness_value", rough)
	_mats[k] = m
	return m


## Small sewn details that make every outfit read as clothing, sized from the body table.
func _add_garment_details() -> void:
	var t := body()
	var torso: Array = t.Torso
	var ts: Vector3 = torso[2]
	var shirt_dark := material(_shirt.darkened(0.28), CLOTH_ROUGHNESS)
	var shirt_hem := material(_shirt.darkened(0.16), CLOTH_ROUGHNESS)
	# collar band round the neck and a hem at the bottom of the shirt
	_add_box(part("Torso"), "Collar", Vector3(minf(ts.x * 0.45, 0.95), 0.08, ts.z * 0.62), Vector3(0, ts.y + 0.02, 0), shirt_dark, 0.035)
	_add_box(part("Torso"), "Hem", Vector3(ts.x * torso[6] + 0.03, 0.12, ts.z + 0.03), Vector3(0, 0.06, 0), shirt_hem, 0.05)
	# sleeve cuffs at the end of the sleeve
	if _sleeves != Sleeves.NONE:
		for side in ["L", "R"]:
			var seg: String = ("LowerArm" if _sleeves == Sleeves.LONG else "UpperArm") + side
			var a: Array = t[seg]
			var bottom: float = a[3].y - a[2].y * 0.5
			_add_box(part(seg), "Cuff", a[2] + Vector3(0.03, -a[2].y + 0.1, 0.03), Vector3(0, bottom + 0.05, 0), shirt_hem, 0.04)
	# trousers: outer side seams, pocket lines, cuffs
	var pants_dark := material(_pants.darkened(0.3), CLOTH_ROUGHNESS)
	for side in ["L", "R"]:
		var sx := 1.0 if side == "L" else -1.0
		var ul: Array = t["UpperLeg" + side]
		var us: Vector3 = ul[2]
		_add_box(part("UpperLeg" + side), "Seam", Vector3(0.025, us.y * 0.9, 0.03), Vector3(sx * (us.x * 0.5 + 0.004), ul[3].y, 0), pants_dark, 0.01)
		var pocket := _add_box(part("UpperLeg" + side), "Pocket", Vector3(us.x * 0.42, 0.03, 0.02), Vector3(sx * us.x * 0.22, ul[3].y + us.y * 0.32, us.z * 0.5 + 0.004), pants_dark, 0.01)
		pocket.rotation.z = sx * deg_to_rad(-35)
		if legwear == Legwear.TROUSERS:
			var ll: Array = t["LowerLeg" + side]
			_add_box(part("LowerLeg" + side), "Seam", Vector3(0.025, ll[2].y * 0.9, 0.03), Vector3(sx * (ll[2].x * 0.5 + 0.004), ll[3].y, 0), pants_dark, 0.01)
			_add_box(part("LowerLeg" + side), "Cuff", Vector3(ll[2].x + 0.03, 0.1, ll[2].z + 0.03), Vector3(0, ll[3].y - ll[2].y * 0.5 + 0.06, 0), material(_pants.darkened(0.15), CLOTH_ROUGHNESS), 0.04)
		# shoe sole: a lighter rubber band at the bottom of the foot
		var f: Array = t["Foot" + side]
		var sole := material(shoe_color.lightened(0.55) if shoe_color.get_luminance() < 0.5 else shoe_color.darkened(0.35), 0.35)
		_add_box(part("Foot" + side), "Sole", Vector3(f[2].x + 0.03, minf(0.09, f[2].y * 0.4), f[2].z + 0.03), Vector3(f[3].x, f[3].y - f[2].y * 0.5 + minf(0.045, f[2].y * 0.2), f[3].z), sole, 0.03)


## Slogan printed on the shirt front, like the reference's graphic tees.
func _add_print() -> void:
	if shirt_print.strip_edges() == "": return
	var t: Array = body().Torso
	var l := Label3D.new()
	l.name = "Print"
	l.text = shirt_print
	l.font = K.font(["Georgia", "Times New Roman", "Baskerville"])
	l.font_size = 96
	l.pixel_size = 0.0042
	l.line_spacing = -26.0
	l.modulate = print_color
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = Vector3(0, t[3].y + 0.15, t[2].z * 0.5 + 0.004)
	part("Torso").add_child(_mark(l))


func _add_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat: Material, radius := 0.05, taper := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = RoundedBox.mesh(size, radius, taper)
	mi.position = pos
	mi.material_override = mat
	parent.add_child(_mark(mi))
	return mi


func _add_face() -> void:
	_face_vp = SubViewport.new()
	_face_vp.name = "FaceViewport"
	_face_vp.size = Vector2i(256, 230)
	_face_vp.transparent_bg = true
	_face_vp.disable_3d = true
	_face_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_mark(_face_vp))
	face = FaceCanvas.new()
	_face_vp.add_child(face)
	face.set_state(expression, "", false, _face_options())
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = _face_vp.get_texture()
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.roughness = SKIN_ROUGHNESS
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := MeshInstance3D.new()
	quad.name = "Face"
	var qm := QuadMesh.new()
	var fr := face_rect()
	qm.size = fr[0]
	quad.mesh = qm
	quad.position = fr[1]
	quad.material_override = fm
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part("Head").add_child(_mark(quad))


func _add_accessory(a: CharacterAccessory, hat_line := INF) -> void:
	var parts := AccessoryLibrary.parts(a.kind)
	if parts.is_empty():
		push_warning("CharacterBase: unknown accessory '%s'" % a.kind)
		return
	if hat_line < INF and AccessoryLibrary.category(a.kind) == "hair":
		parts = AccessoryLibrary.under_hat(parts, hat_line)
	for pi in parts.size():
		var p: Dictionary = parts[pi]
		var slot_name: String = p.slot
		var sides: Array = [[slot_name, 1.0]]
		if p.get("mirror", false): # same part on the other side, mirrored in X
			sides.append([slot_name.left(-1) + "R" if slot_name.ends_with("L") else slot_name, -1.0])
		for s in sides:
			var slot := part(s[0])
			if slot == null: continue
			var f: float = s[1]
			var fit := _refit(s[0], Vector3(p.pos.x * f, p.pos.y, p.pos.z), p.size)
			var mi := MeshInstance3D.new()
			mi.name = "Acc_%s_%d%s" % [a.kind, pi, "R" if f < 0.0 else ""]
			mi.set_meta("accessory", a.kind)
			mi.mesh = _shape_mesh(p.get("shape", "box"), fit[1] * a.scale, p.get("r", -1.0), p.get("taper", 1.0))
			mi.position = (fit[0] + a.offset) * a.scale
			var r: Vector3 = p.get("rot", Vector3.ZERO)
			mi.rotation_degrees = Vector3(r.x, r.y * f, r.z * f)
			mi.material_override = _accessory_material(p.mat, a, AccessoryLibrary.category(a.kind), fit[1] * a.scale, p.get("shape", "box"))
			slot.add_child(_mark(mi))


## Accessories are authored on AccessoryLibrary.AUTHOR_BODY. Map a piece's position and size onto
## this body's box for the slot (per-axis scale, plus the taper at that height). Returns [pos, size].
func _refit(slot: String, pos: Vector3, size: Vector3) -> Array:
	var src: Array = AccessoryLibrary.AUTHOR_BODY.get(slot, [])
	if src.is_empty() or not body().has(slot): return [pos, size]
	var dst: Array = body()[slot]
	var k: Vector3 = dst[2] / src[0]
	var out: Vector3 = dst[3] + (pos - src[1]) * k
	if dst[6] != 1.0: # narrower toward the bottom of a tapered part
		var v := clampf((out.y - (dst[3].y - dst[2].y * 0.5)) / dst[2].y, 0.0, 1.0)
		var w := lerpf(dst[6], 1.0, v)
		out.x *= w
		k.x *= w
	return [out, size * k]


## Accessory shapes. Boxes are rounded; spheres and cones are low-poly (faceted), the catalog hat style.
##   sphere: size = diameters · cone: size.x bottom diameter, size.z top diameter, size.y height
func _shape_mesh(shape: String, size: Vector3, radius := -1.0, taper := 1.0) -> Mesh:
	match shape:
		"prism":
			var pm := PrismMesh.new(); pm.size = size; return pm
		"cyl":
			var cm := CylinderMesh.new(); cm.top_radius = size.x * 0.5; cm.bottom_radius = size.x * 0.5; cm.height = size.y; cm.radial_segments = 24; return cm
		"cone":
			var co := CylinderMesh.new(); co.bottom_radius = size.x * 0.5; co.top_radius = size.z * 0.5; co.height = size.y; co.radial_segments = 12; co.rings = 1; return co
		"sphere":
			var sm := SphereMesh.new(); sm.radius = size.x * 0.5; sm.height = size.y; sm.radial_segments = 12; sm.rings = 6; return sm
	var r := radius if radius >= 0.0 else minf(0.06, minf(size.x, minf(size.y, size.z)) * 0.45)
	return RoundedBox.mesh(size, r, taper)


func _accessory_material(m, a: CharacterAccessory, cat := "", size := Vector3.ONE, shape := "box") -> Material:
	# hair pieces get the gradient hair shader; soft clothing pieces get the painted fabric
	if cat == "hair" and m is String and m in ["main", "dark", "gloss", "accent"]:
		var hc: Color = {"main": a.color, "dark": a.color.darkened(0.25), "gloss": a.color, "accent": a.accent_color}[m]
		return hair_material(hc, size, 0.6 if shape == "prism" else (0.22 if m == "gloss" else 0.35)) # flat-faced locks: no glare
	if cat == "clothing" and m is String and m in ["main", "dark", "accent"] and shape == "box" and minf(size.x, minf(size.y, size.z)) > 0.05:
		var cc: Color = {"main": a.color, "dark": a.color.darkened(0.25), "accent": a.accent_color}[m]
		return fabric(cc, size, 0.4)
	if m is Color: return material(m, 0.45)
	match m:
		"accent": return material(a.accent_color, 0.45)
		"accent_gold": return material(a.accent_color, 0.25, 0.7)
		"gold": return material(Color("f0c030"), 0.25, 0.7)
		"gloss": return material(a.color, 0.22)
		"dark": return material(a.color.darkened(0.25), CLOTH_ROUGHNESS)
		"lens": return material(Color(0.03, 0.03, 0.05), 0.06, 0.3)
		"glass": return material(Color(0.75, 0.9, 1.0, 0.22), 0.05)
		"white": return material(Color("f4f4f0"), 0.45)
		"skin": return material(skin_color, SKIN_ROUGHNESS)
	return material(a.color, CLOTH_ROUGHNESS)
