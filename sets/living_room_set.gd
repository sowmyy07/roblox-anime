@tool
class_name LivingRoomSet
extends Node3D
## The reference video's living room, widened so a whole lineup fits: pastel blue walls with white
## trim, warm plank floor, mustard knit rug, red door, white-framed windows onto a sunny yard,
## blue-rimmed wall clock, navy sofa, wooden table, TV, notice board, bookshelf.
## Built from the World prop helpers at load (and in the editor); nothing is saved into scenes.
## The front wall and ceiling cast no shadows, so key/fill/rim lights reach the actors.

@export var width := 28.0
@export var depth := 22.0
@export var height := 6.5

const GENERATED := "set_generated"


func _ready() -> void:
	build()


func build() -> void:
	for c in get_children():
		if c.has_meta(GENERATED): c.free()
	var root := Node3D.new()
	root.name = "Room"
	root.set_meta(GENERATED, true)
	add_child(root)
	_compose(root)


func _compose(root: Node3D) -> void:
	K.box(root, Vector3(400, 0.2, 400), Vector3(0, -0.25, 0), K.mat("#4fae3a", 1.0)) # yard grass
	var dwood := World.floor_mat("#5e2412", 0.35, 3.0, 0.3)
	var liv := World.room(root, {"x": 0.0, "w": width, "d": depth, "h": height, "wall": "#a4c9ea",
		"floor": World.floor_mat("#6b3a1f", 0.5, 2.6, 0.38, false, 0.18), "lamp": 2.4, "fill": 0.8,
		"windows": [{"wall": "back", "u": -8.5, "y": 1.2, "w": 3.4, "h": 2.6}, {"wall": "back", "u": 8.5, "y": 1.2, "w": 3.4, "h": 2.6}]})
	var g: Node3D = liv.g
	var back: Node3D = liv.walls.back
	# mustard knit rug under the actors
	K.box(g, Vector3(24.0, 0.02, 7.0), Vector3(0, 0.01, -5.0), Rig.cloth("#6e4a12", 60.0, 0.3))
	K.box(g, Vector3(23.4, 0.03, 6.4), Vector3(0, 0.015, -5.0), Rig.cloth("#c48f24", 70.0, 0.34))
	World.door(liv.walls.left, -3.0, "#d3140f")
	World.clock(back, Vector3(0.0, 4.9, 0.05), "#24406e")
	# navy sofa against the back wall (left), TV unit (right)
	var sofa := Node3D.new(); sofa.position = Vector3(-3.6, 0, -depth / 2 + 0.75); g.add_child(sofa)
	var sm := K.mat("#1d2a52", 0.95); var sm2 := K.mat("#26366a", 0.95)
	K.box(sofa, Vector3(3.3, 0.5, 1.1), Vector3(0, 0.3, 0), sm); K.box(sofa, Vector3(3.3, 1.1, 0.35), Vector3(0, 0.85, -0.42), sm)
	for sx in [-1.66, 1.66]: K.box(sofa, Vector3(0.38, 0.85, 1.15), Vector3(sx, 0.48, 0), sm)
	for sx in [-0.74, 0.74]: K.box(sofa, Vector3(1.45, 0.2, 0.95), Vector3(sx, 0.63, 0.05), sm2)
	K.box(g, Vector3(3.0, 0.75, 0.8), Vector3(3.8, 0.375, -depth / 2 + 0.5), dwood)
	K.box(g, Vector3(2.6, 1.5, 0.12), Vector3(3.8, 1.75, -depth / 2 + 0.35), K.mat("#0d0d0f", 0.2))
	World.table(g, 10.5, 2.0, 2.4, 1.2, 0.6, dwood)
	K.box(g, Vector3(0.5, 0.05, 0.35), Vector3(10.8, 0.63, 2.1), K.mat("#3d8fd6"))
	# green notice board, potted plant
	K.box(back, Vector3(1.9, 1.2, 0.06), Vector3(11.8, 3.4, 0.03), K.mat("#1c1c1c"))
	K.box(back, Vector3(1.7, 1.0, 0.03), Vector3(11.8, 3.4, 0.06), K.mat("#2fbf3a", 0.9))
	K.box(back, Vector3(0.3, 0.3, 0.02), Vector3(12.2, 3.6, 0.08), K.mat("#f2d13a"))
	K.cyl(g, 0.32, 0.24, 0.6, Vector3(-width / 2 + 0.8, 0.3, -depth / 2 + 0.8), K.mat("#b85a32", 0.8))
	for i in 9:
		K.box(g, Vector3(0.16, 1.3, 0.04), Vector3(-width / 2 + 0.8 + sin(i * 2.1) * 0.25, 1.15, -depth / 2 + 0.8 + cos(i * 1.7) * 0.25),
			K.mat("#2f8a3a", 0.8), Vector3(sin(i * 2.1) * 0.5, i * 0.7, cos(i * 1.7) * 0.5))
	# yard seen through the windows
	for q in [[-10.0, -depth / 2 - 5.0, 1.1], [-5.0, -depth / 2 - 8.0, 1.2], [6.5, -depth / 2 - 5.5, 1.0], [11.0, -depth / 2 - 9.0, 1.2]]:
		World.tree(root, q[0], q[1], q[2])
	World.house(root, 9.0, -depth / 2 - 18.0, 0.0, "#d9e3ee")
	World.house(root, -12.0, -depth / 2 - 20.0, 0.0, "#efe7d6")
	# fourth wall and ceiling: visible, but they must not shade the actors
	_no_shadow(liv.walls.front)
	for m in g.get_children():
		if m is MeshInstance3D and m.position.y > height - 0.5: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _no_shadow(n: Node) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
