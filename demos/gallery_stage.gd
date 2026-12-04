class_name GalleryStage
extends Node3D
## Shared 3D set for the animation gallery and the test renders: floor, lights, camera, the five cast members.

const SPACING := 3.0

var characters: Array[Rig] = []
var animators: Array[CharacterAnimator] = []
var camera: Camera3D

static func build(parent: Node) -> GalleryStage:
	var s := GalleryStage.new()
	s.name = "Stage"
	parent.add_child(s)
	return s

func _init() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#bcd3e6")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#d9e4f0")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(30), 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(40, 40)
	floor.mesh = pm
	floor.material_override = K.mat("#9a5a32", 0.8)
	add_child(floor)

	for i in CharacterFactory.CAST.size():
		var id: String = CharacterFactory.CAST[i]
		var rig := CharacterFactory.create(id)
		rig.position = Vector3((i - 2) * SPACING, 0, 0)
		add_child(rig)
		characters.append(rig)
		animators.append(rig.get_node("Anim"))

	camera = Camera3D.new()
	camera.fov = 32
	add_child(camera)

func _ready() -> void:
	frame(-1)

## Frame the camera on one character (index) or on all of them (-1).
## distance: camera distance for "all"; shift_x moves the subject sideways (e.g. to clear a UI panel).
func frame(index: int, distance := 19.0, shift_x := 0.0) -> void:
	var target := Vector3(shift_x, 1.3, 0)
	if index >= 0:
		target = characters[index].position + Vector3(shift_x * 0.35, 1.4, 0)
		distance = 7.5
	camera.look_at_from_position(target + Vector3(0.22, 0.17, 1.0).normalized() * distance, target)
