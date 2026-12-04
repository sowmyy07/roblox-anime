@tool
class_name PartyRoomSet
extends Node3D
## Original party-room backdrop (see docs/catalog_style_guide.md): warm yellow walls, red ceiling
## beams, white-framed windows, glossy blue floor, a glowing rainbow dance floor that cycles colours
## while running, a faceted disco ball and balloons. Built at load and in the editor.

@export var width := 24.0
@export var depth := 20.0
@export var height := 6.0
@export var with_environment := false

const GENERATED := "set_generated"
const RAINBOW := ["ff3b3b", "ff9a1f", "ffe21f", "3ad94a", "1fb7ff", "8a4dff"]

var _tiles: Array[StandardMaterial3D] = []
var _t := 0.0


func _ready() -> void:
	build()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _tiles.is_empty(): return
	_t += delta
	var step := int(_t * 2.0)
	for i in _tiles.size():
		var c := Color(RAINBOW[(i + step) % RAINBOW.size()])
		_tiles[i].albedo_color = c
		_tiles[i].emission = c


func build() -> void:
	for c in get_children():
		if c.has_meta(GENERATED): c.free()
	_tiles.clear()
	var root := Node3D.new()
	root.name = "PartyRoom"
	root.set_meta(GENERATED, true)
	add_child(root)
	K.box(root, Vector3(300, 0.2, 300), Vector3(0, -0.25, 0), K.mat("#4fae3a", 1.0))
	var room := World.room(root, {"x": 0.0, "w": width, "d": depth, "h": height, "wall": "#f2c94c", "ceil": "#fff3d6",
		"floor": K.mat("#2f6fd6", 0.12), "lamp": 2.0, "fill": 0.7,
		"windows": [{"wall": "back", "u": -7.0, "y": 1.6, "w": 2.4, "h": 2.6}, {"wall": "back", "u": 7.0, "y": 1.6, "w": 2.4, "h": 2.6},
			{"wall": "left", "u": 0.0, "y": 1.6, "w": 2.4, "h": 2.6}]})
	var g: Node3D = room.g
	var beam := K.mat("#c8281e", 0.6)
	for i in 5:
		var z := -depth / 2 + (i + 0.5) * depth / 5.0
		K.box(g, Vector3(width, 0.4, 0.5), Vector3(0, height - 0.25, z), beam).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# rainbow dance floor
	var n := 6
	var tile := 1.7
	for ix in n:
		for iz in n:
			var c := Color(RAINBOW[(ix + iz) % RAINBOW.size()])
			var m := K.mat(c, 0.25, {"emit": c, "e": 1.1})
			_tiles.append(m)
			K.box(g, Vector3(tile - 0.08, 0.06, tile - 0.08), Vector3((ix - (n - 1) * 0.5) * tile, 0.03, (iz - (n - 1) * 0.5) * tile - 2.5), m)
	K.box(g, Vector3(n * tile + 0.3, 0.04, n * tile + 0.3), Vector3(0, 0.02, -2.5), K.mat("#1b1b22", 0.4))
	# disco ball and balloons
	K.cyl(g, 0.03, 0.03, 1.2, Vector3(0, height - 0.6, -2.5), K.mat("#cccccc", 0.4))
	K.ball(g, 0.6, Vector3(0, height - 1.5, -2.5), K.mat("#e8eef5", 0.08, {"metal": 0.9}), Vector3.ONE, 10)
	var bal := ["#ff3b6b", "#1fb7ff", "#ffe21f", "#8a4dff", "#3ad94a"]
	for i in 10:
		var x := -width / 2 + 1.2 + (i % 5) * 0.8 + (0.0 if i < 5 else width - 5.6)
		var p := Vector3(x, 3.2 + sin(i * 1.7) * 0.5, -depth / 2 + 1.0 + (i % 2) * 0.5)
		K.ball(g, 0.42, p, K.mat(bal[i % bal.size()], 0.2), Vector3(1, 1.15, 1), 10)
		K.cyl(g, 0.01, 0.01, p.y - 0.45, Vector3(p.x, (p.y - 0.45) * 0.5, p.z), K.mat("#eeeeee", 0.5))
	# fourth wall and ceiling must not shade the actors
	for m in room.walls.front.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in g.get_children():
		if m is MeshInstance3D and m.position.y > height - 0.5: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if with_environment: root.add_child(BaseplateSet.make_environment())
