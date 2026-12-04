extends Node3D
## Browse the original catalog-style set on mannequins, on the baseplate backdrop.
##   Left/Right: previous/next category · drag: orbit · wheel: zoom · T: turntable
## Categories: bodies (one mannequin per body type), then one per accessory folder,
## then makeup (face options). Each item is loaded from its saved file.

const SPACING := 4.6
const MANNEQUIN := {"skin_color": Color("d9d6d0"), "shirt_color": Color("8fa9d6"), "pants_color": Color("4d6fb0"),
	"shoe_color": Color("3a4f80"), "expression": "bro"}
const MAKEUP := [
	["freckles", {"freckles": true}], ["star sticker", {"cheek_sticker": "star"}], ["heart sticker", {"cheek_sticker": "heart"}],
	["smile sticker", {"cheek_sticker": "smile"}], ["face paint", {"face_paint": Color("1fb7ff")}], ["blush + lashes", {"blush": true, "lashes": true}],
]

## Complete looks (original), using the reference video's costume styles: printed tees, knit sweater
## with collar and bow tie, creased khakis, a gym tank on the muscle body, plus plaid, dots, denim.
const A := "res://characters/accessories/"
const OUTFITS := [
	["graphic tee", {"skin_color": Color("f2c48d"), "shirt_color": Color("141416"), "sleeves": 1, "pants_color": Color("141416"),
		"shoe_color": Color("141416"), "shirt_print": "why\nthough?", "expression": "bro", "_acc": [[A + "hair/hair_messy_locks.tres", Color("15151a")]]}],
	["knit teacher", {"skin_color": Color("f2c48d"), "shirt_color": Color("5cc9a7"), "sleeves": 2, "fabric_amount": 0.42, "pants_color": Color("a98a5c"),
		"shoe_color": Color("2a1d14"), "expression": "tired", "_acc": [[A + "hair/hair_long_straight.tres", Color("d8401c")],
		[A + "eyewear/glasses_square.tres", Color("141414")], [A + "clothing/bow_tie.tres", Color("2f7fe0")]]}],
	["gym tank", {"body_type": 3, "skin_color": Color("e8a865"), "shirt_color": Color("6e1414"), "sleeves": 0, "pants_color": Color("121214"),
		"shoe_color": Color("121214"), "expression": "dadsmirk", "_acc": [[A + "hair/hair_messy_locks.tres", Color("5a1e12")]]}],
	["varsity", {"skin_color": Color("c68a5e"), "shirt_color": Color("1d3fa0"), "sleeves": 2, "pants_color": Color("2a2f3a"), "denim": true,
		"shoe_color": Color("f2f2f2"), "expression": "cheer", "_acc": [[A + "clothing/varsity_jacket.tres", Color("1d3fa0"), Color("f2f2f2")],
		[A + "hats/cap_dome.tres", Color("1d3fa0"), Color("f2f2f2")], [A + "shoes/canvas_sneakers.tres", Color("f2f2f2"), Color("1d3fa0")]]}],
	["overalls", {"skin_color": Color("8d5b3c"), "shirt_color": Color("ffd21f"), "sleeves": 1, "pants_color": Color("3a6fd0"), "denim": true,
		"shoe_color": Color("7a4a22"), "expression": "happy", "_acc": [[A + "clothing/overalls.tres", Color("3a6fd0")], [A + "hair/hair_curly.tres", Color("1a120c")]]}],
	["plaid + denim", {"skin_color": Color("f1c7a1"), "shirt_color": Color("c62828"), "shirt_pattern": 3, "pattern_color": Color("1a1a1a"), "sleeves": 2,
		"pants_color": Color("2f5fb0"), "denim": true, "shoe_color": Color("6b4226"), "expression": "smug",
		"_acc": [[A + "hats/hat_beanie.tres", Color("2b2b2b"), Color("c62828")], [A + "clothing/belt.tres", Color("4a2c18")]]}],
	["dots + skirt", {"skin_color": Color("f2c48d"), "shirt_color": Color("ff7ab6"), "shirt_pattern": 4, "pattern_color": Color("ffffff"), "sleeves": 1,
		"pants_color": Color("f2c48d"), "legwear": 0, "shoe_color": Color("ffffff"), "expression": "happy", "lashes": true, "blush": true,
		"_acc": [[A + "hair/hair_ponytail.tres", Color("e0b43c"), Color("ff4f8b")], [A + "clothing/skirt.tres", Color("7a3fd0"), Color("ffffff")]]}],
]

@onready var camera: Camera3D = $Camera
var index := 0
var turntable := false
var shown: Array[CharacterBase] = []
var _yaw := 0.0
var _dist := 22.0
var _label: Label


func _ready() -> void:
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	var layer := CanvasLayer.new()
	layer.add_child(_label)
	add_child(layer)
	show_category(0)


static func categories() -> PackedStringArray:
	var out := PackedStringArray(["bodies"])
	for d in DirAccess.get_directories_at("res://characters/accessories"): out.append(d)
	out.append("makeup")
	out.append("outfits")
	return out


## Item files in a category: [label, path or overrides].
static func items(cat: String) -> Array:
	var out := []
	match cat:
		"bodies":
			for f in DirAccess.get_files_at("res://characters/bodies"):
				if f.ends_with(".tscn"): out.append([f.get_basename(), "res://characters/bodies/" + f])
		"makeup":
			out = MAKEUP.duplicate()
		"outfits":
			out = OUTFITS.duplicate()
		_:
			var dir := "res://characters/accessories/" + cat
			for f in DirAccess.get_files_at(dir):
				if f.ends_with(".tres"): out.append([f.get_basename(), dir + "/" + f])
	return out


func show_category(i: int) -> void:
	var cats := categories()
	index = posmod(i, cats.size())
	for c in shown: c.queue_free()
	shown.clear()
	for n in get_children():
		if n is Label3D: n.queue_free()
	var list := items(cats[index])
	for k in list.size():
		var c: CharacterBase
		var item = list[k][1]
		if item is String and item.ends_with(".tscn"):
			c = (load(item) as PackedScene).instantiate()
		else:
			c = CharacterFactory.create_character("base", MANNEQUIN)
			if item is Dictionary:
				for key in item:
					if key != "_acc": c.set(key, item[key])
				var worn: Array[CharacterAccessory] = []
				for w in item.get("_acc", []): # [file, colour, accent?]: a copy recoloured for this look
					var acc0: CharacterAccessory = (load(w[0]) as CharacterAccessory).duplicate()
					acc0.color = w[1]
					if w.size() > 2: acc0.accent_color = w[2]
					worn.append(acc0)
				c.accessories = worn
			else:
				var acc: Array[CharacterAccessory] = [load(item)]
				if cats[index] == "hats": acc.insert(0, load("res://characters/accessories/hair/hair_side_part.tres")) # hats sit on hair
				c.accessories = acc
		c.position = Vector3((k - (list.size() - 1) * 0.5) * SPACING, 0, 0)
		add_child(c)
		shown.append(c)
		var l := Label3D.new()
		l.text = String(list[k][0]).replace("_", " ")
		l.font_size = 40
		l.outline_size = 10
		l.pixel_size = 0.006
		l.position = c.position + Vector3(0, -0.5, 1.6)
		l.rotation.x = -0.5
		add_child(l)
	_dist = clampf(list.size() * SPACING * 1.05, 9.0, 60.0)
	_yaw = 0.0
	_apply()
	if _label: _label.text = "%s  (%d items)   ←/→ category · drag orbit · wheel zoom · T turntable" % [cats[index], list.size()]


func _apply() -> void:
	var y := deg_to_rad(_yaw)
	var target := Vector3(0, 2.6, 0)
	camera.position = target + Vector3(sin(y), 0.18, cos(y)).normalized() * _dist
	camera.look_at(target)


func _process(delta: float) -> void:
	if turntable:
		for c in shown: c.rotation.y += delta * 0.8


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw -= e.relative.x * 0.3; _apply()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: _dist = maxf(4.0, _dist * 0.9); _apply()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _dist = minf(80.0, _dist * 1.1); _apply()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_RIGHT: show_category(index + 1)
			KEY_LEFT: show_category(index - 1)
			KEY_T: turntable = not turntable
