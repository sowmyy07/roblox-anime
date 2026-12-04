@tool
class_name CharacterAccessory
extends Resource
## One accessory slot on a character: which piece (`kind`, see AccessoryLibrary) and its colours.
## Any character can wear any accessory; nothing here is character-specific.

@export var kind := "":
	set(v): kind = v; emit_changed()
## Main colour of the piece (hair colour, hat colour, jacket trim...).
@export var color := Color(0.15, 0.15, 0.15):
	set(v): color = v; emit_changed()
## Second colour (hat band, tie, stripes, cape lining...).
@export var accent_color := Color("e8b923"):
	set(v): accent_color = v; emit_changed()
## Nudge the whole piece (slot-local units).
@export var offset := Vector3.ZERO:
	set(v): offset = v; emit_changed()
@export_range(0.5, 2.0, 0.01) var scale := 1.0:
	set(v): scale = v; emit_changed()


static func make(k: String, c: Color, accent := Color("e8b923")) -> CharacterAccessory:
	var a := CharacterAccessory.new()
	a.kind = k
	a.color = c
	a.accent_color = accent
	return a


func _validate_property(p: Dictionary) -> void:
	if p.name == "kind": # dropdown of every piece in the library
		p.hint = PROPERTY_HINT_ENUM
		p.hint_string = ",".join(AccessoryLibrary.kinds())
