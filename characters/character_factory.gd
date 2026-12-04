class_name CharacterFactory
## Builds characters.
##
## Blocky roster (Phase 1): jointed BoxMesh characters, one scene each under res://characters/<id>/,
## all inheriting res://characters/base/character_base.tscn.
##   var noob := CharacterFactory.create_character("noob")
##   var red_noob := CharacterFactory.create_character("noob", {"shirt_color": Color.RED})
##
## Legacy cast: the R6 rigs used by the comedy animation library (create / CAST, unchanged).

const ROSTER := ["noob", "pro", "rich_guy", "nerd", "villain"]
const BASE_SCENE := "res://characters/base/character_base.tscn"

const CAST := ["brother", "narrator", "mom", "dad", "teacher"]


static func scene_path(id: String) -> String:
	return "res://characters/%s/%s.tscn" % [id, id]


## Instantiates a roster character. `overrides` sets any exported CharacterBase property.
## Use id "base" for the plain base body. Returns null for an unknown id.
static func create_character(id: String, overrides := {}) -> CharacterBase:
	if id != "base" and not id in ROSTER:
		push_error("CharacterFactory: unknown character '%s'" % id)
		return null
	var path := BASE_SCENE if id == "base" else scene_path(id)
	var c: CharacterBase = (load(path) as PackedScene).instantiate()
	for k in overrides:
		c.set(k, overrides[k])
	return c


static func create_roster() -> Array[CharacterBase]:
	var out: Array[CharacterBase] = []
	for id in ROSTER:
		out.append(create_character(id))
	return out


## Legacy: builds a cast member (Rig) and attaches the comedy animation controller as child "Anim".
static func create(id: String, with_animator := true) -> Rig:
	var spec: Dictionary = CastSpec.all()[id]
	var rig := Rig.new()
	rig.name = id
	rig.setup(spec)
	if with_animator:
		var anim := CharacterAnimator.new()
		anim.name = "Anim"
		rig.add_child(anim)
	return rig
