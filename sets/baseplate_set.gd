@tool
class_name BaseplateSet
extends Node3D
## Original "classic baseplate world" backdrop (see docs/catalog_style_guide.md): grey studded
## baseplate with tile seams, low-poly lollipop trees, low grey block walls, chunky block clouds,
## bright blue sky. Built at load and in the editor; nothing generated is saved into scenes.

@export var size := 80.0
## Adds its own sky/grade, so the scene looks right when opened on its own.
@export var with_environment := false

const GENERATED := "set_generated"


func _ready() -> void:
	build()


func build() -> void:
	for c in get_children():
		if c.has_meta(GENERATED): c.free()
	var root := Node3D.new()
	root.name = "Baseplate"
	root.set_meta(GENERATED, true)
	add_child(root)
	var plate := ShaderMaterial.new()
	plate.shader = load("res://sets/studs.gdshader")
	K.box(root, Vector3(size, 0.4, size), Vector3(0, -0.2, 0), plate)
	var wall := K.mat("#8d939b", 0.6)
	var cap := K.mat("#a3a9b1", 0.6)
	for i in 4: # low block wall around the plate, with a gap on the camera side
		var a := i * PI / 2.0
		var n := Vector3(sin(a), 0, cos(a))
		var along := Vector3(cos(a), 0, -sin(a))
		for k in range(-6, 7):
			if i == 0 and absi(k) <= 2: continue
			var p := n * (size * 0.5 - 1.0) + along * k * 6.0
			K.box(root, Vector3(5.8 if i % 2 == 0 else 1.2, 2.0, 1.2 if i % 2 == 0 else 5.8), p + Vector3(0, 1.0, 0), wall)
			K.box(root, Vector3(6.0 if i % 2 == 0 else 1.4, 0.3, 1.4 if i % 2 == 0 else 6.0), p + Vector3(0, 2.15, 0), cap)
	var trunk := K.mat("#7a4a26", 0.8)
	var leaf := [K.mat("#3fae3a", 0.7), K.mat("#2f9a35", 0.7), K.mat("#4cbf45", 0.7)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for q in [[-14, -16], [-7, -22], [6, -20], [15, -14], [-22, -6], [22, -4], [-26, -14], [26, -12], [0, -28]]:
		var sc := rng.randf_range(0.8, 1.25)
		var base := Vector3(q[0], 0, q[1])
		K.box(root, Vector3(0.7, 2.6, 0.7) * sc, base + Vector3(0, 1.3 * sc, 0), trunk)
		K.ball(root, 1.8 * sc, base + Vector3(0, 3.6 * sc, 0), leaf[rng.randi() % 3], Vector3.ONE, 10)
	var cloud := K.mat("#ffffff", 0.9, {"emit": "#ffffff", "e": 0.25})
	for q in [[-30, 34, -60], [10, 40, -70], [40, 32, -55], [-55, 38, -40], [60, 36, -30]]:
		var c := Vector3(q[0], q[1], q[2])
		K.box(root, Vector3(14, 3, 6), c, cloud)
		K.box(root, Vector3(8, 3, 5), c + Vector3(-2, 2.5, 0.5), cloud)
		K.box(root, Vector3(6, 2.5, 5), c + Vector3(5, 1.5, -0.5), cloud)
	if with_environment: root.add_child(make_environment())


## Bright blue-sky grade matching the catalog backdrops.
static func make_environment() -> WorldEnvironment:
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("2f7fe0")
	sm.sky_horizon_color = Color("9fd2ff")
	sm.ground_horizon_color = Color("9fd2ff")
	sm.ground_bottom_color = Color("6c7178")
	var sky := Sky.new()
	sky.sky_material = sm
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("e8ebef")
	e.ambient_light_energy = 0.55
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	e.ssao_intensity = 1.6
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.35
	e.adjustment_contrast = 1.12
	var we := WorldEnvironment.new()
	we.name = "SetEnvironment"
	we.environment = e
	var sun := DirectionalLight3D.new()
	sun.name = "SetSun"
	sun.light_color = Color("fff3e0")
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	sun.transform = Transform3D(Basis(), Vector3(-8, 14, 10)).looking_at(Vector3.ZERO)
	we.add_child(sun)
	return we
